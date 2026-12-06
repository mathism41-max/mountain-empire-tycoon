# Architecture technique

Propriétaire : lead-luau-developer · Relecteurs : security-engineer, performance-engineer · Dernière mise à jour : 2026-12-06 · Statut : **phase 1 — socle + PlayerData/Plot/Economy écrits ; correctifs d'audit S1-01, 02, 04, 06, 07, 08 appliqués (docs/reports/security-phase1.md) ; build Rojo OK ; jamais exécuté en Studio**

## 1. Chaîne d'outils
Roblox Studio + Rojo 7.7.1 + StyLua 2.6.0 (via Rokit, binaires dans `%LOCALAPPDATA%\RobloxTools\bin`) + Git + Claude Code. Code en Luau `--!strict`, format `stylua.toml` (tabulations, 120 colonnes). Selene 0.33.0 est déclaré mais actuellement inutilisable ; `luau-analyze` n'est pas installé : **aucune vérification de types automatique n'existe encore** (les annotations `--!strict` ne sont contrôlées que par l'éditeur de script de Studio).

## 2. Arborescence Rojo
| Dossier | Instance Roblox | Contenu |
|---|---|---|
| src/shared | ReplicatedStorage.Shared | `Net`, `Types/`, `Utilities/`, `Config/` |
| src/server | ServerScriptService.Server | `main.server.luau`, `Services/` |
| src/client | StarterPlayer.StarterPlayerScripts.Client | `main.client.luau`, `Controllers/` |
| tests/unit | ServerStorage.UnitTests (**uniquement** via `test.project.json`) | specs + `TestKit` + `RunAll` |

Instances créées à l'exécution (hors Rojo) : `ReplicatedStorage.Remotes` (par `Net.CreateRemotes`) et `Workspace.MET_Plots` (par `PlotService.Init`). Rien d'autre ne doit être créé dans `ReplicatedStorage.Shared` à l'exécution (Rojo en est la source de vérité).

## 3. Cycle de vie et chargement des modules
- Un seul Script par côté : `src/server/main.server.luau`, `src/client/main.client.luau`.
- Convention : **tout ModuleScript enfant direct** de `Server/Services` (serveur) ou `Client/Controllers` (client) est un service/contrôleur chargé automatiquement. Les sous-modules privés d'un service vont dans un module-dossier (`Services/BuildService/init.luau` + enfants), jamais à plat.
- Contrat d'un module : table avec `Init: (() -> ())?` et `Start: (() -> ())?` (type `Lifecycle.Module`).
- Ordre (implémenté dans `src/shared/Utilities/Lifecycle.luau`) :
  1. `require` de tous les modules, ordre alphabétique (déterministe) ;
  2. `Init()` de tous, séquentiellement, sous `pcall` : références, état local, abonnements aux Remotes via `Net`. **Ne doit pas yield** ni dépendre du `Start` d'un autre module ;
  3. `Start()` de tous, chacun dans un `task.spawn` sous `pcall` : connexions `PlayerAdded`, boucles, appels réseau.
- Échec : un module dont le `require` ou l'`Init` échoue est journalisé (`warn "[Server] Échec Init X : ..."`) et **n'est pas démarré** ; les autres continuent. Bilan final : `print "[Server] n/m module(s) initialisé(s) et démarré(s)"`.
- Serveur : `Net.CreateRemotes()` est appelé **avant** tout `Init`.
- Dépendances entre services : `require` explicite du module frère (`require(script.Parent.PlotService)`), appels autorisés à partir de `Start`. Dépendance circulaire interdite : passer par un `Signal` (`src/shared/Utilities/Signal.luau`) exposé par le service amont.
- L'ordre relatif des `Start` et des événements (`PlayerAdded` vs `ProfileLoaded`) n'est **pas** garanti : chaque service traite aussi les joueurs déjà présents à son `Start` et tolère les deux ordres d'arrivée.

## 4. Couche réseau
- **Catalogue unique** : `src/shared/Types/Network.luau` (propriétaire multiplayer-engineer). Chaque entrée : `kind` (`RemoteEvent` | `UnreliableRemoteEvent` | `RemoteFunction`), `direction` (`ToServer` | `ToClient` | `Both`), `rateLimit` (seau à jetons), `description`. Phase 1 : une seule entrée, `EconomyFeedback` (ToClient).
- **Création** : seul le serveur crée les Remotes (`Net.CreateRemotes`, dossier `ReplicatedStorage.Remotes`). Le client les récupère via `WaitForChild` avec timeout de 10 s (erreur explicite sinon). Un nom absent du catalogue lève une erreur des deux côtés.
- **Pas d'`InvokeClient`** : `Net` ne l'expose pas et refuse au démarrage une `RemoteFunction` dont la direction n'est pas `ToServer`. `OnClientInvoke` n'est jamais assigné.
- **Entrées serveur** : `Net.OnServerEvent(name, validate, handler)` et `Net.OnServerInvoke(name, validate, handler)`. Le `validate` est **obligatoire** (signature). Ordre imposé : (1) rate limit par joueur et par Remote (`RateLimiter`), (2) `validate(...)` sous `pcall` (prédicats de `Guard`), (3) handler. Rejet silencieux pour le client, compteur `"<remote>:rate|invalid"` (`Net.GetRejections()`) et un `warn` au premier rejet de chaque type.
- Le handler reste responsable des vérifications **de propriété** (module `src/server/Permissions`, multiplayer-engineer, à venir) et **de faisabilité** (fonds, distance, cooldown). Aucun prix ni résultat calculé par le client n'est accepté.
- Erreur dans un handler `OnServerInvoke` : journalisée, le client reçoit `nil` (pas de fuite de message interne).
- Réplication serveur → client : attributs (état durable) + `Net.FireClient` / `Net.FireAllClients` (événements ponctuels) ; `UnreliableRemoteEvent` pour le cosmétique fréquent.
- `Guard` fournit : `FiniteNumber`, `NumberInRange`, `Integer`, `Boolean`, `String` (UTF-8 valide, longueur bornée), `OneOf`, `Vector3`, `CFrame` (composantes finies, magnitude bornée), `Instance` (classe + toujours dans le DataModel).

## 5. Données joueur (PlayerDataService — implémenté, non exécuté)
- **Nom du store — « fermé par défaut » des deux côtés** (`src/shared/Config/Deployment.luau`, correctif S1-02) :
  | Contexte | Store |
  |---|---|
  | Studio (`RunService:IsStudio()`), quelle que soit la place | `PlayerData_v1_DEV` |
  | `game.PlaceId` dans `ProductionPlaceIds` (**vide**) | `PlayerData_v1` (production) |
  | `game.PlaceId` dans `TestPlaceIds` (**vide**) | `PlayerData_v1_DEV` |
  | Toute autre place, ou PlaceId présent dans les deux listes | **aucun** : données désactivées |

  Données désactivées : `warn "[PlayerData] ERREUR : Place <id> absente de Deployment …"` au démarrage, puis chaque joueur est expulsé avec un message explicite (« Ce serveur n'est pas configuré pour enregistrer les stations… »), **sans aucune lecture ni écriture**. Ainsi, un jeu publié sans mise à jour de la liste ne partage jamais le store `_DEV` des tests. Le store choisi est journalisé au démarrage : `print "[PlayerData] Store : <nom>"` (`GetStoreName()`). Aucun test n'écrit dans le store de production.
- **Studio sans accès API** (place non publiée ou « Enable Studio Access to API Services » désactivé) : bascule automatique sur un store **en mémoire** du serveur, avec `warn` explicite ; rien n'est persisté. Cette bascule n'existe qu'en Studio ; hors Studio, un store indisponible = chargements refusés (Kick).
- **Clé** : `player_<UserId>`. **Enveloppe** (`PlayerData.StoredRecord`) : `{ data: PlayerData, session: { jobId, sessionId, lockedAt }? }`. `data.schemaVersion` porte la version. Les `UserId` sont passés à `UpdateAsync` (association RGPD).
- **Schéma v1** (`src/shared/Types/PlayerData.luau`) : `schemaVersion`, `euros` (entier ≥ 0), `stations.heritage.elements` (`elementId → niveau`), `stats.{totalEarned,totalSpent,playTimeSeconds,sessionCount}`, `createdAt`, `lastSavedAt`, `lastLogoutAt` (0 si jamais), `tutorial.step`, `processedPurchases` (`PurchaseId → os.time`, vide en phase 1).
- **Migration** : `PlayerData.Migrate(raw, config, now)` pure. `nil` → nouveau profil (`PlayerData.Default`). Version < courante → migrations chaînées `MIGRATIONS[v]` (vide en v1). Version **plus récente** ou illisible → **échec de chargement** (spec §2 : Kick, aucune écriture). Puis assainissement : champs manquants → défaut, niveaux bornés à `[0, #Levels]`, éléments inconnus conservés, `lastSavedAt` manquant → `createdAt`.
- **Chargement = une écriture atomique `UpdateAsync`** : la transformation lit, migre et pose le verrou `{ jobId = game.JobId, sessionId = GUID, lockedAt = os.time() }`. Elle refuse (renvoie `nil`, aucune écriture) si un verrou d'un **autre** `JobId` a moins de **30 min**. Verrou occupé : nouvel essai toutes les 5 s pendant 30 s, puis Kick. `lastSavedAt` n'est **pas** modifié au chargement (voir hors ligne).
- **Même joueur qui revient sur le même serveur** (correctif S1-01) : le chargement attend la fin de la libération locale de sa session précédente (`releasingUserIds`) pendant au plus 30 s. Si elle est **encore en cours** après ce délai (DataStore dégradé), le chargement est **refusé** (Kick `KICK_LOAD_FAILED`, aucune écriture) : on ne recharge jamais par-dessus une sauvegarde de départ inachevée. Conséquence : quand le chargement a lieu, la session locale précédente est terminée (libérée, verrou perdu ou abandonnée), donc un verrou portant **notre** `JobId` est forcément périmé et peut être repris.
- **Limite Studio (S1-05, non corrigée, documentée)** : en Studio, `game.JobId == ""` pour **toutes** les sessions. Deux sessions Studio (Team Create, deux fenêtres) avec le même compte chargent donc le même profil `_DEV` sans se bloquer et s'écrasent mutuellement. **Le verrou entre serveurs ne peut pas être validé en Studio** : un test réussi en Studio ne prouve rien. Il doit être testé sur une place de test publiée (`TestPlaceIds`) avec deux serveurs réels (qa-engineer).
- **Retries** : chaque appel sous `pcall`, 4 tentatives, backoff 1, 2, 4 s ; attente (≤ 10 s) si `GetRequestBudgetForRequestType(UpdateAsync)` est à 0. **Pendant l'arrêt** (`BindToClose`, correctif S1-04) : 2 tentatives au plus, attente de budget ≤ 2 s, et aucune nouvelle tentative après l'échéance d'arrêt (25 s) ; le mode réduit s'applique aussi à une sauvegarde déjà en cours au début de l'arrêt. Un échec de libération seule du verrou est journalisé.
- **Échec de chargement** (H3) : `Kick("Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant.")`. Aucune session n'est créée, donc **aucune sauvegarde n'est possible pour ce profil**.
- **Départ pendant le chargement** : si le verrou a été pris, il est rendu (`session = nil`) sans toucher aux données.
- **Sauvegardes** : toutes les **120 s** (rafraîchit aussi `lockedAt`), après chaque achat et chaque versement hors ligne, à `PlayerRemoving` (libère le verrou ; 3 essais espacés de 10 s) et à `BindToClose` (libération de toutes les sessions en parallèle ; attend aussi les **chargements en cours**, dont l'`UpdateAsync` a pu poser un verrou — un chargement pas encore verrouillé est abandonné avec Kick ; attente bornée à 25 s). Une file par session garantit une seule écriture à la fois ; les demandes pendant une écriture sont regroupées. Une erreur inattendue pendant une écriture est capturée (`pcall`, S1-06) : la file n'est jamais bloquée et les sauvegardes suivantes restent possibles.
- Chaque sauvegarde **vérifie** que `session.sessionId` est toujours le nôtre ; sinon l'écriture est abandonnée, la session marquée « verrou perdu » et le joueur expulsé (`KICK_LOCK_LOST`).
- Budget : 6 joueurs × 1 autosave / 120 s ≈ 3 requêtes/min + achats (≤ 11 par joueur sur toute la phase 1) ; très en dessous du budget `UpdateAsync` (60 + 10 × joueurs par minute).
- **Garde-fous du solde** (correctif S1-07, constantes locales de `PlayerDataService`, indépendantes de `Config.Economy`) : `MAX_EUROS = 1e12` — tout crédit qui ferait dépasser ce solde est **refusé** (reste très inférieur à 2^53 : montants entiers exacts) ; `LARGE_CREDIT_WARN = 100 000 €` — un crédit unique au-delà est accepté mais journalisé (`warn "[PlayerData] Anomalie de solde …"`, une fois par joueur et par type). Repère phase 1 : revenu max ≈ 1 075 €/min, gain hors ligne max ≈ 32 250 €. Compteurs : `GetEurosAnomalies()` (`balanceCap`, `largeCredit`). Seuils à revoir avec l'economy-designer à chaque nouvelle source de crédit (quêtes, Robux, visiteurs).
- **Achats Robux** (à venir) : `processedPurchases` permettra l'idempotence de `ProcessReceipt` (enregistré et sauvegardé avant `PurchaseGranted`).

API serveur : `ProfileLoaded: Signal<(Player, Profile)>`, `EurosChanged: Signal<(Player, newBalance, delta, reason)>`, `GetProfile(player): Profile?` (nil si non chargé ou en départ), `AdjustEuros(player, delta, reason): (ok, balance)` (**seul** moyen de modifier le solde : entier, refus si résultat < 0 ou > `MAX_EUROS`, met à jour `totalEarned`/`totalSpent`), `SaveAsync(player): boolean` (yield), `GetStoreName()` (`"AUCUN (données désactivées, PlaceId …)"` si la place n'est pas en liste blanche), `GetEurosAnomalies()`.

### Checklist de publication (données joueur)
À dérouler par le Studio Director **avant** chaque publication d'une place (publique ou de test) :
1. Le `PlaceId` de la place publiée figure dans **une seule** liste de `src/shared/Config/Deployment.luau` : `ProductionPlaceIds` pour le jeu public, `TestPlaceIds` pour une place de test. Le changement est commité, puis le build Rojo est refait et synchronisé **avant** la publication.
2. Après publication, rejoindre un serveur réel (pas Studio) et lire la console serveur (F9 → Server) : la ligne doit être exactement `[PlayerData] Store : PlayerData_v1` pour le jeu public, `[PlayerData] Store : PlayerData_v1_DEV` pour une place de test. Toute ligne `Store : AUCUN …` ou `ERREUR : Place … absente de Deployment` = publication incorrecte : corriger la liste avant d'ouvrir l'accès.
3. Ne jamais exécuter les extraits C-2 / C-4 du plan de test (`tests/manual/PHASE1_TESTS.md`) sur un univers qui a des joueurs réels.
Règle : toute mutation de `profile.Data` est **synchrone** (aucun yield entre lecture et écriture) et faite par le service propriétaire du champ.

## 6. Parcelles (PlotService — implémenté, non exécuté)
- `Init` génère `Workspace.MET_Plots` : un socle neigeux `Base` (0,5 stud plus bas) et 6 `Model` `MET_Plot_1..6` (grille 3 × 2, 200 × 200 studs, centres espacés de 220). Chaque parcelle : sol `Ground` (Snow), 6 Parts provisoires `MET_Element_<id>` (couleur/matériau par niveau : 0 ardoise brun-gris, 1 bois, 2 rouge lisse), chacune avec un `ProximityPrompt` `PurchasePrompt` (portée 14 studs, maintien 0,4 s, texte `« Remettre en état — 100 € »` / `« Rénover — 600 € »` / `« Niveau maximal »`). Le panneau d'entrée porte un `SurfaceGui` affichant le `DisplayName` du propriétaire une fois réparé. **Tout est provisoire** en attendant les modèles de l'Art Director / 3D Artist et une carte de l'Environment Designer.
- États : `Free` → `Reserved` (arrivée, première parcelle libre dans l'ordre 1..6) → `Occupied` (profil chargé, station reconstruite) → `Free` (départ : nettoyage immédiat, la sauvegarde ne dépend pas de la parcelle). Serveur plein (aucune parcelle libre) : Kick « Ce serveur est complet ».
- Apparition : `Players.CharacterAutoLoads = false` ; `LoadCharacter` après chargement du profil, puis `RespawnTime` après chaque mort ; à chaque `CharacterAdded`, le personnage est placé devant le guichet de sa parcelle (regard vers l'intérieur).
- Achats : `PlotService` ne décide rien ; `ProximityPrompt.Triggered` (serveur) → `ElementPromptTriggered: Signal<(Player, plotIndex, elementId)>` → `EconomyService`.
- API : `GetPlotIndex(player)`, `GetOwner(plotIndex)`, `IsNearElement(player, plotIndex, elementId)` (distance à la boîte de la Part ≤ 14 + 10 studs), `SetElementLevel(player, elementId, level)`.
- Côté client, `PlotPromptController` désactive **localement** les invites qui ne sont pas sur la parcelle du joueur ou dont l'élément est au niveau max (confort ; le serveur revalide tout).

## 7. Économie (EconomyService — implémenté, non exécuté)
- Formules : `src/shared/Utilities/EconomyMath.luau` (pur, testé par `tests/unit/EconomyMath.spec.luau`), règles R1–R7 de `docs/ECONOMY_DESIGN.md` §2. Tolérance d'arrondi `1e-9` avant chaque `math.floor` (évite de perdre 1 € sur `65 × 1,1 = 71,50000000000001`).
- **Revenu** : versement toutes les `IncomeIntervalSeconds` (2 s) sur une horloge cumulée (pas de dérive ; pas de rattrapage en rafale au-delà de 5 intervalles de retard), `Payout` avec report du reste en mémoire serveur (non sauvegardé).
- **Hors ligne** : au chargement, `gain = OfflineEarnings(revenu/min des niveaux sauvegardés, os.time() − lastSavedAt)` (taux 25 %, plafond 7 200 s), crédité via `AdjustEuros(…, "Offline")` puis sauvegarde immédiate. Comme le crédit et le nouveau `lastSavedAt` partent dans la **même** écriture, le gain ne peut être versé deux fois ; si le serveur tombe avant cette écriture, rien n'a été persisté et le gain sera recalculé une seule fois à la connexion suivante.
- **Achat** — choix retenu : **ProximityPrompt côté serveur uniquement, aucun Remote d'achat**. Raisons : le client n'envoie aucun argument (rien à falsifier : ni élément, ni niveau, ni prix), l'identité du joueur est fournie par le moteur, et la spec impose l'achat par invite de proximité. Validation, dans l'ordre : (1) rate limit 1 achat/s par joueur (`RateLimiter(1, 1)`) — deux déclenchements simultanés n'appliquent qu'un achat ; (2) profil chargé ; (3) le joueur possède la parcelle de l'invite ; (4) élément connu de `Config.Economy` ; (5) distance serveur (`IsNearElement`) ; (6) niveau suivant existant (niveau max = `#Levels`) ; (7) fonds suffisants, **coût lu dans la Config côté serveur**. Puis, sans yield : débit (`AdjustEuros`), nouveau niveau, revenu recalculé, aspect mis à jour, `EconomyFeedback`, sauvegarde. Refus silencieux comptés dans `EconomyService.GetRejections()` (`rate`, `notLoaded`, `notOwner`, `unknownElement`, `tooFar`, `MaxLevel`, `InvalidLevel`…) ; seul le manque de fonds est signalé au client.
- Tutoriel : `tutorial.step` est sauvegardé et répliqué (`TutorialStep`) mais **aucune logique de progression** n'existe encore (ProgressionService, à venir).

## 8. Contrat client (pour le HUD — ui-ux-designer)
Constantes de noms : `ReplicatedStorage.Shared.Types.ClientContract` (ne jamais écrire les chaînes en dur). Le client **lit** ; il n'envoie aucune intention en phase 1 (l'achat passe par l'invite de proximité standard).

**Attributs du `Player`** (posés par le serveur, répliqués ; lire avec `GetAttribute` + `GetAttributeChangedSignal`) :
| Attribut | Type | Unité / valeurs | Mis à jour |
|---|---|---|---|
| `DataState` | string | `"Loading"` puis `"Loaded"` (échec : Kick avec message, pas d'état) | arrivée, fin de chargement |
| `Euros` | number | solde, euros entiers | chaque versement (2 s), achat, gain hors ligne |
| `IncomePerMinute` | number | €/min, entier (arrondi inférieur) | chargement, chaque achat |
| `PlotIndex` | number | 1..6 | attribution de parcelle |
| `OfflineEarnings` | number | euros versés pour l'absence (0 si aucun) ; posé une fois par session | fin de chargement |
| `OfflineSeconds` | number | secondes d'absence comptées (≤ 7 200) | fin de chargement |
| `TutorialStep` | number | étape sauvegardée | fin de chargement |

Avant `DataState == "Loaded"`, les autres attributs peuvent être absents (`nil`) : afficher « Chargement de ta station… ».

**Parcelles** : `Workspace.MET_Plots.MET_Plot_<i>` (Model) — attributs `PlotIndex` (number), `OwnerUserId` (number, 0 si libre), `OwnerName` (string), `State` (`"Free"|"Reserved"|"Occupied"`). Éléments : Part `MET_Element_<id>` — `ElementId` (string), `Level` (number), `MaxLevel` (number), `NextCost` (number, euros, −1 si max). Invite : `ProximityPrompt` `PurchasePrompt` — attribut `Purchasable` (boolean). Avec le streaming activé, ces Parts peuvent apparaître/disparaître côté client : utiliser `DescendantAdded`.

**Remote `EconomyFeedback`** (RemoteEvent, ToClient ; `Net.OnClientEvent("EconomyFeedback", handler)`) — un argument, table `ClientContract.EconomyFeedback` :
- `{ kind = "Purchased", elementId: string, level: number, cost: number }` → texte flottant « −150 € », changement d'aspect déjà fait par le serveur ;
- `{ kind = "InsufficientFunds", elementId: string, cost: number, missing: number, secondsToAfford: number }` → « Il manque 200 € (≈ 1 min 26 s) ». `secondsToAfford` est toujours un nombre **fini** : entier ≥ 0, ou **−1** si l'estimation est impossible (revenu nul) — le serveur ne transmet jamais `math.huge` (S1-08).
Le client doit valider la forme (`typeof`) avant affichage, comme toute donnée réseau.

**Formatage** : `Shared.Utilities.Format.Euros(n)` → `"12 450 €"` (espace des milliers, symbole après). Temps estimé : `EconomyMath.SecondsToAfford(cost, euros, rate)` côté serveur seulement ; le client peut recalculer un affichage indicatif à partir de `NextCost`, `Euros` et `IncomePerMinute`.

## 9. Services serveur
| Service | Propriétaire | État |
|---|---|---|
| PlayerDataService, PlotService, EconomyService | lead-luau-developer | écrits ; build Rojo OK ; **non exécutés** |
| BuildService, ProgressionService, LiftService, ResortService, WeatherService | lead-luau-developer | non commencé |
| VisitorService, EmployeeService | simulation-engineer | non commencé |
| MultiplayerService, Permissions | multiplayer-engineer | non commencé (phase 1 : propriété vérifiée par `PlotService.GetPlotIndex`) |

Contrôleurs client : `PlotPromptController` (lead-luau-developer). Interface : `src/client/UI/` (ui-ux-designer).

## 10. Contrats d'interface
Écrits dans `src/shared/Types` avant toute implémentation dépendante. Existants : `Types/Network.luau` (catalogue), `Types/PlayerData.luau` (schéma, `StoredRecord`, `SessionLock`), `Types/ClientContract.luau` (attributs, `EconomyFeedback`), `Lifecycle.Module`, `Signal.Signal<T...>`, `RateLimiter.RateLimiter`, `Net.Validator`, `EconomyMath.PurchaseEvaluation`, `PlayerDataService.Profile`.

## 11. Tests
- Unitaires (modules purs) : `tests/unit/*.spec.luau`, exécution dans Studio via `test.project.json` et la barre de commande — procédure dans `tests/unit/README.md`. **Jamais exécutés à ce jour.**
- Les services (DataStore, parcelles, prompts) se testent en Studio (Test → « Clients et serveur », 2 à 6 joueurs) : scénarios à écrire par le qa-engineer dans `tests/manual/` à partir des critères 1–16 de la spec.

## 12. Budgets de performance
**À compléter par le performance-engineer** (skill `roblox-performance-review`), à confirmer par mesures :
- Remotes : débit max par joueur et par domaine, taille de charge utile : _à définir_ (phase 1 : `EconomyFeedback` ≤ 1 message/s/joueur par construction)
- Mémoire serveur / client, nombre d'instances par parcelle : _à définir_ (phase 1 : ~10 instances par parcelle)
- Coût CPU par tick des boucles serveur (Heartbeat) : _à définir_ (phase 1 : aucune boucle Heartbeat ; versement toutes les 2 s ; 6 `SetAttribute` par versement)
- Requêtes DataStore par minute et intervalle d'autosave : proposition 120 s (voir §5), _à valider_

## 13. Décisions prises et alternatives écartées
| Décision | Alternatives écartées | Raison |
|---|---|---|
| Bootstrap maison `Lifecycle` (Init/Start) | Knit, Flamework, autres frameworks | Pas de dépendance tierce non décidée ; ~70 lignes suffisent ; contrôle total des erreurs |
| `Net` + catalogue déclaratif, Remotes créées par le serveur | Remotes posées dans Studio ou synchronisées par Rojo ; bibliothèques type Red/ByteNet | Source unique, impossible d'oublier rate limit / validation ; sérialisation optimisée inutile à ce stade |
| Rate limit par seau à jetons par joueur et par Remote | Cooldown fixe | Autorise les rafales légitimes (placement rapide) tout en bornant le débit moyen |
| Session locking via `UpdateAsync` maison | ProfileStore / ProfileService | Pas de dépendance tierce ; à réévaluer si la complexité augmente |
| `Signal` maison sans Instance | `BindableEvent` | Typage des arguments, pas de copie des tables |
| Achat par `ProximityPrompt.Triggered` serveur, sans Remote | Remote `RequestPurchase(elementId)` | Aucune entrée client à valider ; conforme à la spec (pas d'achat par menu) |
| Réplication de l'état par attributs du `Player` + un Remote ToClient pour les retours ponctuels | Remote ToClient pour tout ; `ValueObjects` | Attributs lisibles à tout moment (pas de course au démarrage du HUD) ; un seul Remote pour les événements |
| Schéma plus récent = échec de chargement (Kick) | Lecture seule | Spec §2 ; évite un jeu « non sauvegardé » trompeur |
| `lastSavedAt` inchangé au chargement ; gain hors ligne persisté avec la sauvegarde suivante | Avancer `lastSavedAt` dans l'écriture de chargement | Un départ pendant le chargement ne fait pas perdre le gain ; aucun double versement possible |
| Verrou expirant après 30 min (rafraîchi toutes les 120 s) | Expiration courte (~5–10 min) | Demande du Studio Director ; un serveur planté bloque le joueur au plus 30 min — à réévaluer après les tests |
| Bascule en mémoire en Studio sans accès API | Kick systématique | Permet de tester parcelles/économie sans publier ; jamais active hors Studio |
| Choix du store « fermé par défaut » : place hors listes blanches = données désactivées (audit S1-02) | Toute place inconnue sur `_DEV` | Un jeu publié sans mise à jour de `Deployment` ne mélange jamais vrais joueurs et tests dans `_DEV` |
| Studio : verrou non distinctif (`JobId == ""`), limite documentée (S1-05) | Identifiant serveur `studio-<GUID>` | Demande du Studio Director : documenter seulement ; le verrou entre serveurs se valide sur place de test publiée |
| Tests unitaires dans Studio via `test.project.json` + `RunAll` | Lune, Jest-Lua | Aucun runner installé ; pas de dépendance ; Lune reste la cible pour la CI |

## 14. Décisions en attente
- **Runner de tests hors Studio** : Lune (recommandé pour les modules purs ; `EconomyMath` et `PlayerData` n'utilisent `script` que pour typer la Config) vs Jest-Lua. À enregistrer dans `docs/DECISIONS.md`.
- Vérification de types : installer `luau-lsp` (analyse avec sourcemap Rojo) ou `luau-analyze`, et réparer Selene.
- Modèle de serveur pour les visites (multiplayer-engineer).
- Durée d'expiration du verrou de session (30 min actuellement).
- `Max Players = 6` à régler dans les paramètres du jeu (action manuelle, lien avec H1).
