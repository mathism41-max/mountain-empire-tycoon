# Revue de sécurité — Jalon 1 (sauvegarde + TutorialAdvance)

Auteur : qa-engineer · Date : 2026-12-06 · Branche `prototype-d3`, commit `6e78571` (aucun changement dans `src/` ni `tests/` depuis `03544c3`, vérifié par `git diff --stat 03544c3 HEAD -- src tests` : sortie vide).
Méthode : relecture statique avec la checklist `roblox-security-review`, recoupée avec le playtest du Studio Director (`docs/reports/point-jalon1-2026-12-06.md`).

**Statut des constats : relecture du code, rien n'a été exécuté par le QA.** Les seuls comportements prouvés sont ceux du playtest MCP (rafale rejetée `rate`, `99` et `"abc"` rejetés `invalid`, séquence 0 → 1 → 2 → … → 4 acceptée, store **en mémoire**). Persistance réelle, verrou entre serveurs et `BindToClose` : **non prouvés**. Procédure : `tests/manual/JALON1_TESTS.md`.

## Périmètre relu
`src/shared/Net.luau`, `src/shared/Utilities/Guard.luau`, `RateLimiter.luau`, `StationCodec.luau`, `src/shared/Types/Network.luau`, `ClientContract.luau`, `PlayerData.luau`, `Station.luau`, `src/shared/Config/Deployment.luau`, `Limits.luau`, `src/server/Services/PlayerDataService.luau`, `DebugService.luau`, `src/server/main.server.luau`, `src/client/Controllers/InputController.luau`, `DebugController.luau`, `docs/TechnicalArchitecture.md` §4, §5, §8.

## Synthèse
| Gravité | Nombre | Constats |
|---|---|---|
| Critique | 0 | — |
| Haute | 0 | — |
| Moyenne | 2 | J1-01 (assainissement destructif et silencieux), J1-02 (verrou de 30 min après un crash) |
| Basse | 8 | J1-03 à J1-10 |

À la lecture, aucun chemin ne permet à un client de créer de l'argent, de modifier le profil d'un autre joueur, de dupliquer un profil entre serveurs ou d'atteindre l'outil de débogage. Un point devient **haute** dès qu'une récompense sera liée au tutoriel (J1-04).

## Réponse à la question : `MET_Debug` et `Net.DebugDispatch` sont-ils atteignables en production ?
**Non, d'après le code, avec trois barrières indépendantes.** Preuve en jeu à obtenir (TC-J1-08, étape 3).
1. **Pas créé** : `DebugService.luau:157` sort de `Init` si `RunService:IsStudio()` est faux, ce qui est le cas sur un serveur Roblox en ligne (comportement documenté par Roblox, pas encore observé par nous en ligne). `Net.DebugDispatch` lève une erreur hors Studio (`Net.luau:208`, `assert(IS_SERVER and RunService:IsStudio())`). Côté client, `DebugController.luau:21` et `InputController.luau:57` n'activent rien hors Studio.
2. **Invisible pour les clients** : la BindableFunction est rangée dans `ServerScriptService` (`DebugService.luau:177`), qui n'est jamais répliqué.
3. **Pas d'appel réseau possible** : une `BindableFunction` ne traverse pas la frontière client/serveur. Seul du code serveur déjà présent dans la place pourrait l'appeler, et ce code a déjà tous les droits : l'outil n'ajoute aucun pouvoir.

Cas résiduels, sans risque aujourd'hui :
- Une copie de `MET_Debug` enregistrée par erreur dans le fichier de la place (synchronisation par `execute_luau`) n'aurait pas de `OnInvoke` hors Studio, donc ne répondrait rien.
- **Team Test** : la valeur de `IsStudio()` sur le serveur de Team Test n'est pas vérifiée. Voir J1-03.
- `DebugDispatch` ne passe pas par la sérialisation réseau. Un test vert via `MET_Debug` ne prouve donc pas le chemin réseau réel. Le playtest l'a complété par de vrais `FireServer` (99, "abc", 4) : bonne pratique à garder pour chaque future Remote.

---

## Constats

### J1-01
`[GRAVITÉ: moyenne] src/shared/Types/PlayerData.luau:156, 159-165 (réécriture au chargement : src/server/Services/PlayerDataService.luau:289-291) — l'assainissement remet à 0 toute valeur hors bornes au lieu de la borner, sans journal, et le résultat est réécrit dès le chargement`

- **Problème.** `sanitizeInteger(value, min, max, fallback)` renvoie le *repli* (0) pour une valeur hors bornes ou non entière. Ça touche `euros` (borne `Limits.MaxEuros`), `tutorial.step` (borne `Limits.MaxTutorialStep`) et les `stats`. `tryAcquire` réécrit aussitôt la forme assainie dans le même `UpdateAsync` que la prise du verrou : la valeur d'origine disparaît de la version courante. Contrairement aux objets de station (`stationDropped`), aucune anomalie n'est comptée.
- **Scénario.** (a) Game & Economy fixe le vrai nombre d'étapes et `MaxTutorialStep` passe de 32 à 10. Tout joueur à l'étape 11 ou plus revient à l'étape 0 à sa connexion suivante, sans trace. (b) Un bug futur écrit un solde non entier (12 450,5 €) : solde remis à 0 et sauvegardé. On ne peut restaurer par l'historique des versions que si quelqu'un remarque le problème.
- **Correctif proposé** (lead-luau-developer). Pour les champs numériques, **borner** au lieu de remettre à 0 : `math.clamp(math.floor(v), min, max)` si `v` est fini, repli seulement si `v` n'est pas un nombre fini. Faire renvoyer par `reconcile` la liste des champs corrigés, puis appeler `recordAnomaly(userId, "sanitized", champ)` dans `loadProfile`. Ajouter à `PlayerData.spec` : euros `12.5` → 12 ; step 40 avec max 32 → 32 ; `"abc"` → 0, et vérifier le compte des corrections. Comme pour la station (`SchemaMax*`), prévoir une borne de **format** plus large que la borne de jeu pour `tutorial.step`.

### J1-02
`[GRAVITÉ: moyenne] src/server/Services/PlayerDataService.luau:83 (utilisé l. 274-283) — un verrou orphelin bloque le joueur jusqu'à 30 min`

- **Problème.** Si un serveur s'arrête brutalement (crash, `BindToClose` qui échoue ou dépasse le délai), le verrou reste en place. Il n'expire qu'après `LOCK_EXPIRY_SECONDS = 30 min`. Chaque nouvelle connexion attend 30 s puis renvoie le joueur avec « réessaie dans un instant ». Ce n'est pas exploitable : c'est un problème de disponibilité. Déjà noté comme « risque accepté » en phase 1 et comme « point ouvert » dans `TechnicalArchitecture.md` §10.
- **Scénario.** Un serveur à 6 joueurs plante. Les 6 joueurs ne peuvent plus jouer pendant 30 min, et le message les invite à réessayer tout de suite.
- **Correctif proposé** (lead-luau-developer, décision du Studio Director). Le verrou est rafraîchi toutes les 120 s par l'autosauvegarde. Une expiration de **10 min** (5 rafraîchissements manqués) suffit, car la vérification du `sessionId` à chaque écriture empêche toujours la duplication. À plus long terme (alpha), on peut demander la libération au serveur détenteur par `MessagingService`. Il faut aussi un message de renvoi qui indique le délai (« réessaie dans quelques minutes ») quand la cause est `Locked`.

### J1-03
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:696-711 et src/server/Services/DebugService.luau:157 — comportement en Team Test non vérifié`

- **Problème.** Tout le cloisonnement repose sur `RunService:IsStudio()`. Si ce test renvoie `false` sur le serveur hébergé de Team Test, une session Team Test sur une place listée dans `ProductionPlaceIds` utiliserait le store de **production**. Si au contraire il renvoie `true`, `MET_Debug` existe sur un serveur hébergé par Roblox (toujours inaccessible aux clients, voir plus haut). Aucun risque aujourd'hui, car `ProductionPlaceIds` est vide.
- **Correctif proposé.** Avant d'ajouter un PlaceId de production : vérifier `print(game:GetService("RunService"):IsStudio())` côté serveur en Team Test et noter le résultat ici. Règle de procédure (Studio Director) : jamais de Team Test sur la place de production.

### J1-04
`[GRAVITÉ: basse — devient haute dès qu'une étape donne une récompense] src/server/Services/PlayerDataService.luau:573-589, src/shared/Types/Network.luau:35-40 — la progression du tutoriel est entièrement décidée par le client`

- **Problème.** Le serveur ne vérifie que la séquence (`step == actuel + 1`), jamais que l'objectif de l'étape est atteint. La Remote existe en production, même si le raccourci F7 n'est actif qu'en Studio.
- **Scénario.** Un exploiteur appelle `TutorialAdvance:FireServer(n)` une fois par seconde (seau 2 / 1 s) et arrive à l'étape 32 en environ 31 s. Effet aujourd'hui : aucun, l'étape ne donne rien. Effet futur : si une étape verse des euros ou débloque un bâtiment, on obtient une récompense sans jouer.
- **Correctif proposé** (lead-luau-developer + game-economy-designer). Avant d'attacher le moindre effet à une étape, il faut une table serveur `étape → condition vérifiable` (ex. « au moins un bâtiment `Rental` dans la station ») que le handler contrôle. `MaxTutorialStep` doit égaler le nombre réel d'étapes. Les récompenses passent par `AdjustEuros`, une seule fois par étape (l'étape ne recule jamais).

### J1-05
`[GRAVITÉ: basse] src/shared/Net.luau:109-124 — la Remote ToClient ActionResult n'a aucun écouteur serveur`

- **Problème.** Rien n'empêche un client d'appeler `ReplicatedStorage.Remotes.ActionResult:FireServer(...)`. Sans `OnServerEvent` connecté, Roblox met ces appels en file, puis journalise un avertissement du type « Remote event invocation queue exhausted… » (comportement connu, **à confirmer** en test). Ces appels échappent au rate limit et aux compteurs de `Net`.
- **Scénario.** Une boucle cliente inonde la sortie serveur d'avertissements, ce qui noie les vrais journaux pendant un test. Aucun effet sur les données.
- **Correctif proposé.** Dans `CreateRemotes`, pour toute Remote `direction == "ToClient"` de type événement, connecter `OnServerEvent` à un puits qui appelle `reject(name, player, "direction")`.

### J1-06
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:274-283, 333-342 — même compte, même serveur : un verrou au même JobId est jugé périmé alors qu'une ancienne session peut encore être active`

- **Problème.** `tryAcquire` considère comme périmé tout verrou portant le JobId courant. Ça repose sur `releasingUserIds`, qui n'est posé qu'au début de `onPlayerRemoving` ou après le retour de `tryAcquire`. Deux fenêtres restent ouvertes : (a) le nouveau `Player` du même compte arrive avant le `PlayerRemoving` de l'ancien ; (b) départ puis retour pendant un `tryAcquire` encore en vol. Dans ce cas, l'écriture de l'ancienne session peut écraser le verrou de la nouvelle.
- **Scénario.** Le joueur se reconnecte très vite sur le même serveur. Le nouveau chargement prend le verrou, puis l'ancienne session voit un `sessionId` différent (`lockLost`) : la progression depuis la dernière sauvegarde (≤ 10 s après une action, ≤ 120 s sinon) est perdue. Dans le cas (b), la nouvelle session peut aussi être expulsée avec `KICK_LOCK_LOST`. **Pas de duplication.** Probabilité faible.
- **Correctif proposé.** Tenir un index `activeByUserId[userId]` (posé au début de `loadProfile`, retiré à la fin de `onPlayerRemoving` ou en cas d'échec de chargement). Un nouveau `loadProfile` attend que l'entrée se libère, avec la même borne de 30 s que l'attente actuelle, puis Kick.

### J1-07
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:167-172, 225-226 — en Studio, bascule en mémoire possible en cours de session`

- **Problème.** Toute erreur dont le message contient `"403"` ou `"publish"` fait passer en store mémoire, même après des écritures réelles réussies.
- **Scénario.** Pendant un test de persistance sur la place publiée, une erreur transitoire contenant `403` fait basculer en mémoire. La sauvegarde suivante voit un enregistrement vide et donne `lockLost`, donc un Kick « ouverte sur un autre serveur » trompeur. Au chargement, le joueur reçoit un profil neuf marqué `Loaded`. Résultat : un faux diagnostic de QA. Studio seulement, sans effet en production.
- **Correctif proposé.** N'autoriser la bascule qu'**avant** la première opération réussie sur le vrai store (drapeau `realStoreConfirmed`). Les tests TC-J1-02 et suivants vérifient que le nom du store ne contient pas « (mémoire) ».

### J1-08
`[GRAVITÉ: basse] src/shared/Net.luau:142 — le handler d'un RemoteEvent n'est pas sous pcall (contrairement à OnServerInvoke, l. 167)`

- **Problème.** Une erreur dans un handler produit une trace complète dans la sortie serveur à chaque appel, sans compteur. Pas de fuite vers le client. Aujourd'hui sans incohérence de données, car la mutation de `onTutorialAdvance` est synchrone et faite après les contrôles.
- **Correctif proposé.** `local ok, err = pcall(handler, player, ...)` ; en cas d'échec, `reject(name, player, "error")` et un seul `warn` par Remote.

### J1-09
`[GRAVITÉ: basse] src/shared/Net.luau:75-81 — compteurs de rejet globaux, sans identité du joueur`

- **Problème.** `rejections["TutorialAdvance:invalid"]` additionne tous les joueurs, et seul le premier rejet est journalisé. On ne peut pas savoir quel client abuse.
- **Correctif proposé.** Compter aussi par `UserId` (table effacée à `PlayerRemoving`) et journaliser une fois au-delà d'un seuil (ex. 20 rejets par minute). Pas de sanction automatique au prototype.

### J1-10
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:291, 447-450 — l'enveloppe stockée n'est pas versionnée et chaque écriture efface les champs inconnus`

- **Problème.** `newRecord = { data, session }` remplace l'enveloppe entière. Si une version future ajoute un champ d'enveloppe (ex. `meta`), un serveur plus ancien encore en ligne pendant le déploiement l'effacera. Le garde-fou `NewerVersion` ne regarde que `data.schemaVersion`.
- **Correctif proposé.** Partir d'une copie de l'enregistrement lu (`table.clone(record)`) et ne remplacer que `data` et `session` ; ou ajouter `envelopeVersion` avec le même refus « plus récent ».

### Remarques (sans gravité)
- `PlayerDataService.AdjustEuros` (l. 605) est appelable par n'importe quel module serveur. La règle « EconomyService seulement » n'est qu'un commentaire. À contrôler en revue de code quand EconomyService arrivera.
- Journal client : le premier `ActionResult` affichait `TutorialStep = 2` (point du jalon). `DebugController.luau:39` lit l'attribut au moment de la réception, pas la valeur que le serveur vient d'écrire. C'est un défaut d'affichage de débogage, sans effet sur les données. Si utile, ajouter `step` à la charge d'`ActionResult`.

---

## Points vérifiés sans constat (relecture)
- **Catalogue** : une seule déclaration (`Types/Network.luau`), noms vérifiés au chargement (l. 54-56), `Net` refuse tout nom inconnu et tout sens interdit, aucune `RemoteFunction`, aucun `InvokeClient` (refusé à la création, `Net.luau:106-108`).
- **TutorialAdvance, ordre des contrôles** : rate limit (2 / 1 s, conforme au §4) **avant** la validation, validation sous `pcall`, exactement un argument (`select("#", ...) == 1`), `Guard.Integer(1..32)` (rejette NaN, ±inf, fractions, chaînes ; prouvé en jeu pour `99` et `"abc"`), puis séquence stricte `IsNextTutorialStep` (pas de saut, de retour ni de rejeu). Mutation synchrone, sans yield entre lecture et écriture.
- **Propriété** : le handler ne touche que `sessions[player]`, l'appelant authentifié par Roblox. Aucun argument ne désigne une cible.
- **ActionResult** : envoyé seulement au joueur concerné (`FireClient`), jamais si le joueur est parti, au plus un par intention admise. Charge limitée à `{action, ok, error}`, sans donnée interne.
- **Attributs** : le serveur n'en lit jamais pour décider (`DataState`, `Euros`, `TutorialStep` sont posés par le serveur, et une écriture client ne se réplique pas).
- **Verrou** : prise atomique (lecture + migration + pose du verrou dans un seul `UpdateAsync`), transformation idempotente (sorties remises à zéro à chaque appel, l. 259). Chaque sauvegarde vérifie le `sessionId` et **n'écrit rien** si le verrou est perdu (l. 443-446), puis expulse le joueur. La libération vérifie aussi le `sessionId` (l. 309).
- **Chargement en échec** (réseau, `InvalidRecord`, `MissingData`, `UnknownVersion`, `NewerVersion`, `MigrationFailed`, verrou persistant) : la transformation renvoie `nil`, aucune écriture, puis Kick. Pas de profil par défaut écrit par-dessus une donnée illisible.
- **Migrations** : chaîne pure, progression contrôlée (`result.schemaVersion == from + 1`, donc pas de boucle infinie), migrations sous `pcall`.
- **BindToClose** : enregistré (l. 740) ; délai 25 s (< 30 s accordées), tentatives et attente de budget réduites, aucune nouvelle tentative après l'échéance, attente des chargements en cours (S1-04 corrigé). `PlayerRemoving` et `BindToClose` ne font pas double emploi (`state.removing`).
- **File d'écriture** : une seule écriture à la fois par joueur, regroupement, `pcall` autour de `writeSnapshot` (S1-06 corrigé), `MarkDirty` regroupé à 10 s. Budget `GetRequestBudgetForRequestType` respecté. Usage visé ≤ 12 écritures/min contre 300/min autorisées à 6 joueurs.
- **Store fermé par défaut** (S1-02 corrigé) : Studio force `MET_PlayerData_DEV` ; une place absente des listes n'a **aucun** store (Kick sans lecture ni écriture) ; une place présente dans les deux listes est refusée.
- **Plafonds** : `AdjustEuros` refuse non entier, NaN, ±inf, solde négatif et dépassement de `MaxEuros`, et journalise un crédit > 100 000. `StationCodec.Decode` contrôle type, bornes, doublons d'identifiant et plafonds de format de chaque entrée, et ne peut pas lever d'erreur sur une donnée mal formée. Profil > 32 Ko journalisé. `UserId` transmis à chaque écriture (RGPD).
- **Rate limiter** : seaux par joueur, clés faibles et `Clear` à `PlayerRemoving`. Horloge `os.clock` côté serveur, que le client ne peut pas influencer.

## Suivi des constats de la phase 1
S1-01, S1-02, S1-04, S1-06, S1-07 : corrigés dans le code actuel (relecture). S1-05 : limite connue, couverte par les tests manuels TC-J1-09 à 14. S1-03 et S1-08 : sans objet (code mis de côté).

## À transmettre
- **lead-luau-developer** : J1-01 et J1-02 avant de clore le jalon 1 (J1-02 avec décision du Studio Director sur la durée) ; J1-05 à J1-10 quand le code est rouvert ; J1-04 avant toute récompense de tutoriel.
- **game-economy-designer** : J1-04 (conditions serveur des étapes), nombre réel d'étapes pour `MaxTutorialStep` (et J1-01).
- **Studio Director** : J1-03 (règle « pas de Team Test sur la production »), publication privée de la place de test et ajout de son PlaceId à `Deployment.TestPlaceIds` (préconditions de `tests/manual/JALON1_TESTS.md`).
