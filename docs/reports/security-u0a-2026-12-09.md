# Relecture sécurité et sauvegarde — lot U0-A (2026-12-09)

Auteur : qa-engineer. Règle : DEC-071 point 5 (relecture obligatoire des systèmes sensibles).
Objet : fusion `2f8f058` (commits `fdaa99a` guichet, `e5dc51f` comptes de skieurs sauvegardés, `043ade6` course et vitesse ×2 du début), branche `prototype-d3`.

## Verdict

**Non bloquant.** Aucun gain d'argent, aucune duplication de trouvaille, aucune entrée client qui influence la sauvegarde ou dépasse 40 studs/s par les Remotes. Deux points moyens (un de conception, un latent) et des points mineurs ci-dessous. **Le lot reste au statut « généré »** : aucun test Luau ni Play exécuté (voir « Preuves »).

## Preuves réellement obtenues

| Vérification | Résultat |
|---|---|
| Lecture du diff `9967437..2f8f058` (22 fichiers) et des services touchés (MovementService, StoryService, BoostService, AdminService, Net, VisitorService, BuildController) | relecture statique, ce rapport |
| `rojo build default.project.json` | `Built project to u0a.rbxlx` (attention : arbre de travail, qui contient aussi 4 fichiers non commités d'un autre chantier) |
| `git show 2f8f058:<fichier> \| stylua --check -` sur les 7 fichiers de code U0-A | OK pour les 7 (le `stylua --check` direct sur l'arbre signale des écarts dus à `core.autocrlf=true`, pas au code) |
| Tests `U0Guichet.spec`, `U0Story.spec`, `U0Speed.spec` | **non exécutés** (`lune` et `luau` absents ; runner Studio non lancé) |
| Play Studio | **non exécuté** |

## 1. Remote `EarlySpeedSet(on)` — conforme

- Catalogue : `src/shared/Types/Network.luau` 481-486, `RemoteEvent`, `ToServer`, seau 4 / 2 par s ; nom ajouté à `NAMES` (669).
- Validation : `MovementRules.IsValidEarlySpeedRequest` (`src/shared/Utilities/MovementRules.luau` 244-246) exige exactement un booléen ; `Net.admit` (`src/shared/Net.luau` 85-96) consomme le seau **avant** la validation, sous `pcall`. Un `FireServer(true, 999)` ou `FireServer("true")` est rejeté et compté.
- Autorité : le client n'envoie qu'un booléen ; `MovementService` (`src/server/Services/MovementService.luau` 169-174) refuse l'activation si `earlyAvailable` est faux et publie les attributs. Vitesse calculée par `MovementRules.WalkSpeed` : ×2 borné 1..2 (`BoostMultiplier`, 146-151) -> **40 au plus** pour un joueur ordinaire ; la course n'ajoute rien pendant un ×2.
- Boost Vitesse : `speedBoost = boosted OR early` (MovementService 99) -> pas de cumul (40, pas 80) ; `BoostService` n'est jamais appelé : aucun stock consommé, aucun plafond modifié, aucun argent (D11 respectée).
- Gel : le serveur écrit `WalkSpeed` (7 écritures de rampe au plus pour 20 -> 32) ; le `freezeWatch` de `src/client/Controllers/BuildController.luau` 1226-1233 absorbe chaque écriture répliquée. Logique correcte à la lecture, **à prouver en Play** (TC-U0A-03).
- Fuites : tables `sprinting/boosted/early/targets` vidées à `PlayerRemoving` (209-214) ; la rampe ignore un joueur parti (133).

## 2. Sauvegarde `story.gains` (`story.g`) — conforme

- Anciens profils : `StoryRules.Sanitize` part de `Empty()` (gains = {}) ; `g` absent -> 0 correction (`StoryRules.luau` 456-466, testé par `U0Story.spec` 145).
- Absent quand vide : `Encode` n'écrit `g` que si la table est non vide (`StoryRules.luau` 474-480).
- Entrées relues : seulement les missions `gainSkiers` connues, non réussies, entières 0..2^53 ; le reste est écarté et compté en correction « story » (journal seulement).
- Taille : une seule mission à compte aujourd'hui (`Ch06M2b`, `Config/Story.luau` 373-379) -> `,"g":{"Ch06M2b":<nombre>}` ≈ 25 à 35 octets, négligeable devant la marge DEC-065 (pire cas mesuré 19 926 / budget 24 576).
- Pas de double réussite ni de double trouvaille : `complete()` refuse une mission déjà dans `done` (StoryService 150) ; `done` et `finds` sont dans le même profil (écriture atomique) ; dans `evaluate`, les réussites (217-224) précèdent `SyncGains` (242), qui retire le point de départ dès la réussite dans le même passage. Une reconnexion ne peut donc ni rejouer la mission, ni retrouver un `g` orphelin (et un `g` orphelin serait écarté à la relecture).
- Réussite en jeu seulement : `ConditionsMet` exige toujours `opened` (instant vu dans la session) ; `CatchUp` ne coche jamais `Ch06M2b` en silence (`U0Story.spec` 123).
- Influence du client : aucune Remote ne touche `story.gains` ; la valeur posée est `stats.skiersWelcomed`, écrit seulement par `VisitorService` (566, simulation serveur). Le seul moyen de faire baisser le compteur est `VisitorService.ResetProfileForDebug` (Studio seulement, 871-879).

## 3. Guichet — conforme (D11)

- Recettes : le marcheur agrégé paie dans `serveFront` au même prix qu'avant (code de prix inchangé), puis quitte `visitors` (874). Un départ (patience, location absente) passe par `ghostLeaves` (462-470) : `lost` ou `counterLeft` comme avant, **aucun appel à `depart`**, donc aucun effet sur la réputation.
- Plafond : `simulatedCount` (908) exclut les marcheurs -> mêmes décisions qu'avant ; au plus `CounterWalkersMax` = 20 marcheurs (942).
- Instantané réseau : pire cas 13 + 6 × (80 + 20) = 613 octets < `VisitorCodec.MaxBytes` 900, une fois par seconde et seulement au joueur présent dans la vallée (`VisitorService` 636-650). Testé (`U0Guichet.spec` 187, non exécuté).

## 4. Course — conforme pour les Remotes

- Seul écrivain serveur de `WalkSpeed` : `MovementService` (122, 139) ; les seules autres écritures sont locales au client (`BuildController` 1222-1240, gel).
- Aucune Remote ne permet plus de 40 à un joueur ordinaire. **Limite connue de Roblox, inchangée** : un client modifié peut changer sa `WalkSpeed` ou sa position localement (personnage simulé par le client) ; aucune vérification de vitesse côté serveur. Aucun argent ni XP n'en dépend ; seule conséquence possible : arriver plus vite à un objet ramassable.

## Problèmes, par gravité

### Moyen

**U0A-01 — Le boost Vitesse et ses récompenses perdent leur intérêt** (conception, pas sécurité)
`src/shared/Config/Movement.luau` 42 (`EarlySpeedUntil = nil`) et `src/server/Services/MovementService.luau` 74-76 (`unlockedTools` renvoie toujours `{}`) : tant que les skis ne sont pas codés, le ×2 gratuit est disponible **toute la partie**. Le même ×2 est donné par le boost Vitesse en réserve, le chocolat d'Émile (`BoostService.GrantFree`) et la cabane dans les arbres (« boost Vitesse ×2 offert une fois par jour », DEC-066 point 4). Ces récompenses n'apportent alors plus rien. C'est conforme à la lettre de DEC-071 point 3 (« disponible tant que les skis ne sont pas débloqués »), mais l'effet doit être tranché.
-> game-economy-designer et Studio Director (avec le créateur si on change la règle).

**U0A-02 — Marcheur agrégé sans guichet : il deviendrait un skieur simulé** (latent)
`src/shared/Utilities/VisitorRules.luau` 1173-1183 : à la fin de sa marche, un marcheur `ghost` prend la branche sans guichet (`RentalQueue` ou `goLift(..., true)`) si `env.counter` vaut nil. Il serait alors facturé comme un client simulé, irait skier avec `lapsLeft = 0`, puis passerait par `depart` (**effet sur la réputation**) et ferait dépasser le plafond simulé (jusqu'à +20). **Non atteignable en jeu aujourd'hui** : `VisitorService.counterEnv` (204-235) renvoie toujours une table. Mais un futur retour au mode sans guichet le réveillerait.
Correctif proposé (Lead) : dans la branche `WalkIn` sans guichet, faire partir un `ghost` (`ghostLeaves(..., false)`), avec un test dans `U0Guichet.spec`.

### Mineur

**U0A-03 — Disponibilité du ×2 non republiée au déblocage d'un outil** (latent)
`MovementService.luau` 82-94 : `publishEarly` n'est appelé qu'à l'arrivée du joueur et sur `EarlySpeedSet`. Quand `EarlySpeedUntil` vaudra `"Skis"`, la vitesse redescendra bien (`targetSpeed` revérifie à la ligne 99), mais les attributs `EarlySpeedOn` / `EarlySpeedAvailable` resteront vrais jusqu'à la prochaine demande : le HUD afficherait un bouton actif sans effet. À brancher en même temps que les skis (appeler `publishEarly` + `Refresh` au déblocage) ; `unlockedTools` doit lire le profil côté serveur.

**U0A-04 — Le ×2 admin se cumule avec le ×2 du début : 80 pour le créateur**
`MovementService.luau` 102-105 : `AdminSpeed` multiplie après le ×2 (40 × 2 = 80). C'est réservé au UserId du créateur, vérifié par le serveur (`AdminService` 27-32), et déjà suivi par DEC-072 (à retirer avant le lancement). Simple information pour les tests du créateur.

**U0A-05 — Compteurs d'affichage gonflés par les marcheurs**
`VisitorService.luau` 390 (`VisitorCount = #state.visitors`, décrit comme « visiteurs simulés » dans `ClientContract`) et `VisitorRules.Present` (719) comptent maintenant jusqu'à 20 marcheurs pas encore servis. Ce n'est que de l'affichage : aucun consommateur économique ni histoire trouvé (grep `SkiersPresent`, `VisitorCount`). Ui-ux ou Lead : choisir si le HUD doit les montrer.

**U0A-06 — Point de départ abaissé par un compteur temporairement bas**
`StoryRules.luau` 272 : si `Skiers` passe sous le point de départ, celui-ci est rabaissé pour de bon. Aujourd'hui seul le reset Studio peut faire baisser `skiersWelcomed` (sain). Mais un futur reset de partie en production rabaisserait aussi le point de départ, ce qui est le comportement voulu (le compte repart). À garder en tête si `StoryFacts.count` renvoie 0 sur une valeur invalide (`StoryFacts.luau` 30-36) : le point de départ tomberait à 0 et la mission serait réussie tout de suite. Les profils étant assainis, le risque est faible.

**U0A-07 — Joueurs déjà en mission 6.2 manche 2 avant la mise à jour**
Au premier chargement après U0-A, le point de départ est posé au compteur du moment. Les skieurs déjà accueillis dans l'ancienne session ne comptent pas, une dernière fois. C'est acceptable en prototype ; à signaler si des profils de test sont dans ce cas.

### Cosmétique et documentation

- `VisitorRules.luau` 105 : « testé par Visitor.spec », alors que le test est dans `U0Guichet.spec` 187.
- `VisitorService.luau` 25 : « (<= 253 octets) » est périmé (613 au pire cas).
- `BuildController.luau` 1214 : « sprint 28 » au lieu de 32 (propriétaire : Lead, commentaire seulement).
- `SpeedController.luau` 42-78 : si le serveur refuse sans changer d'attribut, `pending` reste 2 s ; un second appui dans ce délai envoie l'état attendu de travers. C'est sans effet sur la sécurité (le serveur tranche).
- Le pire cas de `SaveV8.spec` (592-805) n'inclut pas `g` ; `U0Story.spec` 197 le mesure à part (≤ 40 octets par mission). Il suffira de l'ajouter au pire cas global quand une 2e mission à compte arrivera.

### Hors périmètre U0-A (arbre de travail non commité, autre chantier)

`src/server/Services/AdminService.luau` et `StoryService.luau` (non commités) ajoutent une commande admin « Mission » (`CompleteOpenForAdmin`), qui **verse une vraie trouvaille dans le profil de production du créateur** (DEC-072 s'applique). `src/shared/Config/InputActions.luau` (non commité) lie `AdminMission` à **L1, déjà pris par `SpeedToggle`** (Explore). Il faut vérifier que le contexte Admin bloque bien Explore quand le menu est ouvert ; sinon, un appui ferait les deux actions.

## Specs : couverture des cas limites

Les cas couverts sont bons : schéma de la Remote, disponibilité, absence de cumul, rampe, Sanitize/Encode (forme, négatif, non entier, mission réussie, inconnue), reconnexion, absence de rattrapage silencieux, budget, plafond des marcheurs, réputation, instantané.
Manquent :
1. `U0Guichet` : marcheur `ghost` quand `env.counter` vaut nil (U0A-02).
2. `U0Guichet` : location démolie pendant que des marcheurs sont **dans la file** (`handleRemovedServices`, chemin `ghostLeaves`). Seule la fin de marche est testée.
3. `U0Guichet` : recettes cumulées sur une longue durée, station pleine, **avant / après U0-A** (même total à 20 s près), pour chiffrer « recettes inchangées ».
4. `U0Story` : la réussite retire `g` **dans le même `evaluate`** (test au niveau service, ou de l'ordre `NextCompletion` puis `SyncGains`).
5. `U0Story` : aller-retour **JSON** réel (`HttpService:JSONEncode/Decode`) de `g` avec une grande valeur (2^31 - 1).
6. `U0Speed` : `WalkSpeed` avec `speedBoost` et contexte `Groomer` / `Seated` (le ×2 ignore le contexte : vérifier que c'est voulu).
7. Aucun test de service pour `onEarlySpeedSet` (refus si indisponible, attributs publiés). C'est à couvrir en Play.

## Cas Play à ajouter (Studio, store `_DEV`, Play Solo puis 2 clients)

| ID | Étapes | Attendu |
|---|---|---|
| TC-U0A-01 | Explore, G / L1 ; lire `Humanoid.WalkSpeed` **côté serveur** (barre de commande serveur) et l'attribut `EarlySpeedOn` | 20 -> 40 en rampe ; `EarlySpeedOn` = true ; second appui -> 20 |
| TC-U0A-02 | ×2 du début actif, puis activer un boost Vitesse en réserve ; attendre la fin du boost | 40 constant (pas 80) ; `BoostStock` décrémenté du seul boost activé ; 40 après la fin du boost |
| TC-U0A-03 | ×2 actif, courir puis ouvrir la construction, un menu, une cinématique ; ressortir | personnage figé à 0 pendant le gel (aucune glissade) ; 40 rendu à la sortie |
| TC-U0A-04 | Barre de commande **client** : `FireServer(true, 999)`, `FireServer("true")`, puis 20 × `FireServer(true)` en boucle | rejets « invalid » puis « rate » dans les compteurs Net (MET_Debug) ; `WalkSpeed` serveur jamais > 40 ; aucun changement de `Cents` |
| TC-U0A-05 | ×2 actif, mourir / réapparaître ; puis quitter et revenir | après réapparition : 40 (×2 gardé) ; après reconnexion : 20, `EarlySpeedOn` = false |
| TC-U0A-06 | Course : stick à fond, à moitié, relâché ; clavier maintenu < et > 0,6 s ; assis au télésiège ; dameuse | 32 / 20 / 20 ; 20 puis 32 ; pas de course assis ni en dameuse |
| TC-U0A-07 | Mission `Ch06M2b` ouverte (MET_Debug), accueillir ~40 skieurs, quitter, rejoindre ; `GetSnapshot` | « +40 skieurs » conservé ; `story.g` présent sur disque (store `_DEV`) |
| TC-U0A-08 | Suite de TC-U0A-07 jusqu'à 100 ; puis quitter / rejoindre deux fois | réussite en jeu, une seule trouvaille (`StoryFinds`) ; `g` absent après la réussite ; aucune 2e trouvaille |
| TC-U0A-09 | Charger un profil `_DEV` sauvegardé avant U0-A | aucune correction « story » au journal ; `gains` vide |
| TC-U0A-10 | Station pleine (80 simulés) + Fête ; `GetDebugState` (stages) toutes les 10 s pendant 5 min | marcheurs visibles jusqu'au guichet ; marcheurs ≤ 20 ; réputation stable quand des marcheurs partent faute de patience |
| TC-U0A-11 | Même situation que TC-U0A-10 ; journaliser `buffer.len` du `VisitorState` envoyé | ≤ 613 octets ; aucun avertissement de taille d'UnreliableRemoteEvent |
| TC-U0A-12 | Station pleine, démolir la location pendant que des marcheurs marchent **et** sont dans la file | demi-tour avec bulle ; `lost` augmente ; réputation inchangée ; aucune erreur dans la console |

## Agents à solliciter

- **lead-luau-developer** : U0A-02 (correctif + test), U0A-03 (au moment des skis), commentaires périmés, specs manquantes 1 à 5.
- **game-economy-designer** : U0A-01 (valeur du boost Vitesse et des récompenses tant que le ×2 est gratuit).
- **ui-ux** : U0A-05 (compteurs du HUD), futur bouton ×2 (attributs).
- **Studio Director** : conflit L1 dans l'arbre non commité ; commande admin « Mission » et DEC-072.
