# Architecture technique — prototype D3

Propriétaire : lead-luau-developer · Relecteur : qa-engineer · Dernière mise à jour : 2026-12-06 · Statut : **v2.1 (D1–D8, D11 appliquées) ; jalon 1 vérifié en Studio ; jalon 2 (socle économique D11, schéma v2) codé, non exécuté en Studio** (voir §8 et §8 bis). Ce document décrit la cible ; §8 dit ce qu'on garde.

## 0. Chaîne d'outils et conventions (inchangé)
- Studio + Rojo 7.7.1 + StyLua 2.6.0 + Git. Luau `--!strict`, format `stylua.toml`. Selene inutilisable et `luau-analyze` absent : **aucune vérification de types automatique** (seul l'éditeur de Studio contrôle `--!strict`).
- Rojo : `src/shared` → `ReplicatedStorage.Shared`, `src/server` → `ServerScriptService.Server`, `src/client` → `StarterPlayer.StarterPlayerScripts.Client`, `tests/unit` → `ServerStorage.UnitTests` (seulement via `test.project.json`). Rojo ne gère **pas** `Workspace` : la carte vit dans le fichier de la place.
- Cycle de vie (`Shared/Utilities/Lifecycle.luau`) : un Script par côté ; tout ModuleScript enfant direct de `Server/Services` ou `Client/Controllers` est chargé (ordre alphabétique), `Init()` de tous (sans yield), puis `Start()` de tous (`task.spawn`, sous `pcall`). Échec d'un module = journalisé, les autres continuent. Côté serveur, `Net.CreateRemotes()` passe avant tout `Init`.
- Dépendances : `require` explicite du service frère, appels à partir de `Start` ; jamais de cycle (passer par un `Signal` exposé par le service amont). Chaque service tolère qu'un joueur soit déjà présent à son `Start`.
- Contrats d'abord : tout type partagé est écrit dans `src/shared/Types` avant le code qui l'utilise.

## 1. Modèle serveur (D1)
- **Serveur partagé de 4 à 6 joueurs** (`Max Players = 6` dans les paramètres du jeu : action manuelle). Monde = **massif commun** au centre (explorable, skiable, non constructible) + **6 vallées**, une par joueur présent.
- **Attribution** (`ValleyService`, socle) : à `PlayerAdded`, première vallée libre (1..6) → état `Reserved` ; profil chargé → `Occupied`, station reconstruite ; départ → nettoyage immédiat puis `Free` (la sauvegarde ne dépend pas de la vallée). Aucune vallée libre : Kick « Ce serveur est complet ». `Players.CharacterAutoLoads = false` ; apparition au `Spawn` de sa vallée après le chargement.
- **Vallées vides** : chaque vallée contient un décor `Dressing_Abandoned` (station abandonnée) visible tant qu'elle est `Free`, rangé dans `ServerStorage` quand elle est occupée, remis au départ. Le massif ne paraît jamais vide.
- **Gabarit unique** : la sauvegarde est en coordonnées **locales à la vallée** (repère `Origin`), et un joueur peut recevoir n'importe quelle vallée. Les 6 vallées doivent donc avoir **le même relief** (copies d'un gabarit). Point à vérifier avant de faire la carte : `Terrain:CopyRegion/PasteRegion` ne permet a priori qu'une translation (pas de rotation) ; sinon, vallées en terrain maillé (MeshPart), qu'on peut tourner. Décision à prendre avec l'Art avant la greybox.
- **Autres joueurs** : ils peuvent visiter et skier dans toutes les vallées, jamais y construire. Pas de collision joueur-joueur (groupe de collision `Players`). Aucune fonctionnalité n'exige un autre joueur.
- **« Jouer seul » (alpha, pas au prototype)** : un serveur réservé pour un seul joueur (`TeleportService:ReserveServer` + `TeleportOptions.ReservedServerAccessCode`, noms à vérifier à l'implémentation). Même clé de sauvegarde : sauvegarde avec libération du verrou **avant** la téléportation, le serveur d'arrivée attend le verrou (§5).
- Collaborateur (D8) et visites encadrées : alpha. Le module unique de permissions `src/server/Permissions` arrivera à ce moment-là. Au prototype, une seule règle : on ne modifie que sa propre vallée.

## 2. Terrain fixe et zones constructibles (D2)
- Carte faite à la main dans Studio, enregistrée dans la place (pas dans Rojo) : `Workspace.MET_Map.Massif`, `Workspace.MET_Map.Valleys.Valley_<i>` (Model, attribut `ValleyIndex`). Le terrain n'est **jamais** modifié en jeu ni sauvegardé.
- Contenu d'une vallée : `Origin` (Part ancrée invisible, repère local), `Spawn`, `Dressing_Abandoned`, `Station` (dossier vide où le serveur reconstruit la station), `Zones`.
- **Zones constructibles** = Parts ancrées, `Transparency = 1`, `CanCollide = false`, `CanTouch = false`, `CanQuery = false`, taguées `MET_BuildZone` (CollectionService), avec attributs `ZoneKind` (`"Building" | "Slope" | "Lift"`) et `ValleyIndex`. Le serveur indexe les zones au `Init` (`CollectionService:GetTagged`) et teste « point dans la boîte orientée » en local, sans lancer de rayon. Une zone peut être faite de plusieurs Parts.
- Hauteur : jamais envoyée par le client. Le serveur la calcule par lancer de rayon vertical sur `Workspace.Terrain` (et la carte), filtre `Include`.
- Si `MET_Map` manque, `ValleyService` journalise une erreur explicite et expulse les joueurs (pas de génération de secours). Action manuelle : greybox de la carte dans Studio.

## 3. Services du prototype
Socle (gardé du brouillon) : `Lifecycle`, `Net`, `Guard`, `RateLimiter`, `Signal`, `Format`, `Config/Deployment`. Ajouts du jalon 1 : `Config/Limits` (plafonds techniques), `Utilities/StationCodec`, `Config/InputActions`, `DebugService` (serveur) et `DebugController` (client), tous deux **inactifs hors Studio**. Ajouts du jalon 2 : `Config/Economy` (valeurs GDD v1.1 §6 en centimes), `Types/Economy` (raisons de mouvement, `ObjectiveId`), `Utilities/EconomyRules` (règles pures, testées), `EconomyService`, `ObjectiveService`. Nouveau socle : `ValleyService` (D1, aucun gameplay). Services D3 : PlayerData, Economy (+ Objective), Construction, Slope, Lift, Visitor. Rien d'autre au prototype.

**Monnaie (D11, DEC-012)** : tous les montants (solde, prix, primes, prix payé, statistiques) sont des **centimes entiers** (5,00 € = 500), affichés par `Format.Money` (« 148,00 € »). Aucun revenu continu sans clients, aucune aide de la commune, gains hors ligne = 0 jusqu'à l'alpha (DEC-013, vérifié au chargement de la Config), aucun bonus vendu en Robux.

Types communs (`Types/Station.luau`, en mémoire ; codage sur disque en §5) :
```luau
export type BuildingKind = "Rental" | "Cafe" | "Tree" | "Bench" | "Lamp" -- prix : Config/Economy ; décorations = bâtiments niv. 1
-- level 1..Limits.MaxLevel ; paid = centimes payés (améliorations comprises, base du remboursement) ; gifted = offert (remboursement 0)
export type BuildingRecord = { id: number, kind: BuildingKind, x: number, z: number, rot: number, level: number, paid: number, gifted: boolean } -- rot 0..23 (15°)
export type SlopeRecord = { id: number, width: number, paid: number, points: { Vector2 } } -- repère local, plan XZ
export type LiftRecord = { id: number, kind: "TBar", bottom: Vector2, top: Vector2, level: number, paid: number }
export type StationData = { nextId: number, buildings: { BuildingRecord }, slopes: { SlopeRecord }, lifts: { LiftRecord } }
export type ActionError = "NotLoaded" | "NotOwner" | "OutOfZone" | "Overlap" | "Cap" | "Funds" | "Invalid"
```

**ValleyService (socle)** — attribution et repères. `GetValleyIndex(player): number?`, `GetOwner(index): Player?`, `ToLocal(index, world: Vector3): Vector2`, `ToWorld(index, p: Vector2): Vector3?` (hauteur par rayon, `nil` si hors terrain), `IsInZone(index, kind: ZoneKind, p: Vector2): boolean`, `GetStationFolder(index): Folder`, `ValleyAssigned: Signal<(Player, number)>`, `ValleyReleased: Signal<(Player, number)>`. Pas de Remote. Rien de sauvegardé.

**PlayerDataService** — charger, verrouiller, sauvegarder le profil ; seul à écrire dans le DataStore (§5). `ProfileLoaded: Signal<(Player, Profile)>` (écouteurs exécutés **avant** `DataState = "Loaded"`), `GetProfile(player): Profile?`, `MarkDirty(player)` (sauvegarde groupée sous 10 s), `SaveAsync(player): boolean`, `GetStoreName(): string`, `GetAnomalies()` (`stationDropped`, `encodedSize`, `sanitized`). **Aucune Remote** (`TutorialAdvance` supprimée au jalon 2). Ne modifie plus le solde. Profil migré : une ligne `[PlayerData] Profil <id> migré du schéma v1 au v2` dans la sortie. Sauvegarde : tout le profil. Propriété des champs (mutation synchrone par le seul propriétaire, puis `MarkDirty`) : `cents`, `startingBalanceGranted`, `stats.totalEarned/totalSpent` → EconomyService ; `objectivesCompleted` → ObjectiveService ; `station` → Construction/Slope/Lift ; `stats.skiersWelcomed/chocolatesServed` → VisitorService ; le reste → PlayerDataService.

**EconomyService** (jalon 2) — **seule porte d'entrée de l'argent**. `Credit(player, cents, reason: CreditReason): boolean`, `TryDebit(player, cents, reason: DebitReason): boolean` (vérification et débit sans yield ; refus si solde insuffisant, sans débit partiel), `GetBalance(player): number?`, `CanAfford(player, cents): boolean`, `GetAnomalies()`, `BalanceChanged: Signal<(Player, newCents, delta, MoneyReason)>`. Raisons (`Types/Economy`) : crédit `Starting | Customer | Objective | Refund | Debug`, débit `Slope | Lift | Building | Decor | Upgrade | Debug` ; `Debug` refusée hors Studio. Montants : entiers > 0 ≤ `Limits.MaxCents` (`EconomyRules`). Solde de départ (`Economy.StartingBalance`, 180,00 €) versé **une fois** par sauvegarde au chargement (`startingBalanceGranted`), y compris pour un profil migré. `stats.totalEarned` = clients + primes ; `stats.totalSpent` = débits hors debug. Anomalies journalisées (un `warn` par joueur et par type, crédit non bloqué) : `largeCredit` (> `Guards.LargeCreditCents`, 300 €), `earnRate` (clients + primes > 600 € sur 60 s), `balanceCap` (crédit refusé), `debugOutsideStudio`. Attribut `Cents` (répliqué) à chaque mouvement. Aucune boucle de revenu, aucune Remote. À venir : `GetCost`/prix de piste, revenus des visiteurs (`Customer`), remboursements (`Refund`).

**ObjectiveService** (jalon 2) — objectifs guidés (GDD §5). Service séparé d'EconomyService : responsabilité distincte (état d'un ensemble, branchement futur sur les signaux de construction et de visiteurs), propriétaire du champ `objectivesCompleted`, dépendance à sens unique vers EconomyService (pas de cycle). `Complete(player, objectiveId): (boolean, ObjectiveRefusal?)` appelé **uniquement par le serveur** : vérifie que l'objectif existe et n'est pas réussi, verse la prime de la Config par `EconomyService.Credit(..., "Objective")`, l'ajoute à l'ensemble (horodatage), `MarkDirty`, le tout dans le même pas synchrone (impossible de payer deux fois). Refus : `NotLoaded | Unknown | AlreadyCompleted | PaymentFailed`. Ordre libre ; un objectif réussi le reste (démolir puis reconstruire ne repaie pas). `IsCompleted`, `GetCompleted` (copie), `GetCurrent` (premier non réussi dans l'ordre de la Config), `ObjectiveCompleted: Signal<(Player, ObjectiveId, rewardCents)>`. Attributs `CurrentObjective` (`""` si tous réussis) et `ObjectivesCompleted` (nombre). **Aucune Remote** : un client ne peut pas réclamer de prime (critère 16). Le déclenchement réel des conditions arrive avec Construction / Slope / Lift / Visitor.

**ConstructionService** — poser et retirer location et café (construction de base). Aperçu côté client, décision côté serveur. `Place(player, kind: BuildingKind, p: Vector2, rot: number): (boolean, ActionError?)`, `Remove(player, id: number): boolean` (remboursement partiel, taux en Config), `GetBuildings(player): { BuildingRecord }`, `BuildingsChanged: Signal<(Player)>`. Contrôles de `Place` : vallée du joueur, zone `Building`, chevauchement (`GetPartBoundsInBox` limité au dossier `Station`), plafond, fonds. Remotes : `BuildPlace`, `BuildRemove`. Sauvegarde : `station.buildings`.

**SlopeService** — piste tracée par points de contrôle sur le terrain fixe ; longueur et pentes calculées par rayons ; rendu en ruban de Parts fines posées sur la neige (pas de peinture du terrain, qu'il faudrait restaurer). `Commit(player, points: { Vector2 }): (boolean, ActionError?)` (remplace la piste existante au prototype), `Remove(player, id: number): boolean`, `GetSlopes(player): { SlopeInfo }` où `SlopeInfo = { id, length, maxGradient, difficulty: "Green" | "Blue" | "Red" | "Black", startWorld: Vector3, endWorld: Vector3 }`, `SlopesChanged: Signal<(Player)>`. Remotes : `SlopeCommit`, `SlopeRemove`. Sauvegarde : `station.slopes` (tracé seul ; métriques recalculées).

**LiftService** — téléski généré à partir de 2 gares : pylônes espacés automatiquement, câble en `Beam`, perches animées **côté client** sur l'horloge serveur (`workspace:GetServerTimeNow()`). `Place(player, bottom: Vector2, top: Vector2): (boolean, ActionError?)`, `Remove(player, id: number): boolean`, `GetLifts(player): { LiftInfo }` où `LiftInfo = { id, length, rideSeconds, capacityPerMinute, bottomWorld: Vector3, topWorld: Vector3 }`, `LiftsChanged: Signal<(Player)>`. Remotes : `LiftPlace`, `LiftRemove`. Sauvegarde : `station.lifts`. Joueur à bord : proposé pour l'alpha (attaché, pas simulé), à confirmer par Game & Economy.

**VisitorService** — simulation **agrégée** par vallée sur un graphe (arrivée → location → café → bas du téléski → haut → départ de piste → bas), tic serveur 1 Hz : arrivées selon l'attractivité, file d'attente selon la capacité du téléski, satisfaction agrégée 0..1, paiements versés par lot via `EconomyService.Credit`. Graphe reconstruit à chaque `*Changed`. **Aucun PNJ côté serveur** : l'état est publié en attributs du Model de vallée, les clients animent ~15 figurants recyclés (sans Humanoid) le long du graphe. `GetSnapshot(index): VisitorSnapshot` (`{ total, liftQueue, satisfaction, arrivalsPerMinute, atNode: { [string]: number } }`), `SnapshotChanged: Signal<(number, VisitorSnapshot)>`. Pas de Remote. Sauvegarde : seulement `stats.visitorsServed` ; tout le reste est recalculé.

Ordre de reconstruction au chargement : ValleyService (vallée) → Construction, Slope, Lift (revalident chaque objet sauvegardé : hors zone ou en chevauchement = retiré, remboursé au prix payé, journalisé) → Visitor (graphe). Economy : solde de départ si jamais versé ; gain hors ligne = 0 jusqu'à l'alpha (DEC-013).

## 4. Autorité serveur et Remotes
- Le client n'envoie que des **intentions**. Le serveur recalcule hauteurs, coûts, longueurs, difficultés. Aucun prix ni résultat venant du client.
- Catalogue unique `Types/Network.luau` (`kind`, `direction`, `rateLimit`, `description`) ; seul le serveur crée les Remotes (`ReplicatedStorage.Remotes`). Pas d'`InvokeClient`. Aucune `RemoteFunction` au prototype.
- `Net.OnServerEvent(name, validate, handler)` impose : (1) `RateLimiter` par joueur et par Remote (seau à jetons), (2) `validate` sous `pcall` avec les prédicats de `Guard` (types, NaN/infini, bornes, longueur), (3) handler sous `xpcall` qui vérifie **propriété** (vallée du joueur) et **faisabilité** (zone, chevauchement, plafond, fonds) ; une erreur du handler est comptée (`error`) et journalisée avec sa pile à chaque fois en Studio, une fois par Remote hors Studio (J1-08). Les Remotes `ToClient` reçoivent un écouteur serveur qui ignore et compte (`direction`) tout `FireServer` client (J1-05). Rejet silencieux + compteur `Net.GetRejections()` (`<remote>:<rate|invalid|error|direction>`) ; le client reçoit un `ActionResult` seulement pour les refus utiles (fonds, zone).
- État durable répliqué par attributs (`Player` et Model de vallée) et par les objets de `Station` ; événements ponctuels par `ActionResult`.

| Remote | Sens | Arguments (validés par Guard) | Débit (capacité / recharge par s) |
|---|---|---|---|
| `BuildPlace` | ToServer | `kind` ∈ catalogue, `x`, `z` finis dans ±4 096, `rot` entier 0..23 | 5 / 2 |
| `BuildRemove` | ToServer | `id` entier 1..2^31 | 5 / 2 |
| `SlopeCommit` | ToServer | tableau plat `{x1, z1, …}` de nombres finis, 4 à 64 éléments, pair | 2 / 0,2 |
| `SlopeRemove` | ToServer | `id` entier | 2 / 0,5 |
| `LiftPlace` | ToServer | `bx`, `bz`, `tx`, `tz` finis dans ±4 096 | 2 / 0,2 |
| `LiftRemove` | ToServer | `id` entier | 2 / 0,5 |
| `ActionResult` | ToClient | `{ action, ok, error?: ActionError, cost?: number (centimes) }` | ≤ 1 par intention |

Catalogue réel au jalon 2 : **`ActionResult` seule** (aucune Remote ToServer). `TutorialAdvance` (jalon 1) est supprimée : aucune Remote ne permet de créditer, de débiter ni de réclamer un objectif. Les Remotes ToServer ci-dessus arrivent avec leurs services. L'ancien `EconomyFeedback` est remplacé par `ActionResult`. L'achat par `ProximityPrompt` (brouillon) disparaît avec les éléments hérités. Toute nouvelle Remote passe par une relecture sécurité (checklist du QA).

## 5. Sauvegarde (R5)
- **Une clé par joueur** `player_<UserId>` dans un store standard, `UpdateAsync` seulement (avec `UserId` pour le RGPD). Enveloppe : `{ data: EncodedPlayerData, session: { jobId, sessionId, lockedAt }? }`.
- **Store** (« fermé par défaut », gardé du brouillon, `Config/Deployment`) : Studio → `MET_PlayerData_DEV` ; place listée en `TestPlaceIds` → `MET_PlayerData_DEV` ; place listée en `ProductionPlaceIds` → `MET_PlayerData` ; toute autre place → aucun store, Kick explicite, aucune lecture ni écriture. Nouveau nom (au lieu de `PlayerData_v1`) : rupture nette avec le schéma brouillon, et la version vit dans les données, pas dans le nom. Studio sans accès API : store en mémoire, avec avertissement (rien n'est persisté).
- **Schéma v2** (`Types/PlayerData.luau`, jalon 2, économie D11) :
```luau
export type PlayerData = {
	schemaVersion: number, -- 2
	cents: number, -- solde en CENTIMES, entier 0..Limits.MaxCents (1e14)
	startingBalanceGranted: boolean, -- solde de départ déjà versé (EconomyService)
	station: Station.StationData, -- objets avec level, paid (centimes), gifted (bâtiments)
	stats: { totalEarned: number, totalSpent: number, -- centimes
		playTimeSeconds: number, sessionCount: number, skiersWelcomed: number, chocolatesServed: number },
	objectivesCompleted: { [string]: number }, -- ensemble des objectifs réussis : id -> os.time() de réussite
	createdAt: number, lastSavedAt: number, lastLogoutAt: number, -- os.time() serveur
	processedPurchases: { [string]: number }, -- réservé à la boutique (hors prototype), vide
}
```
Pas encore dans le schéma (ajout par migration v3 avec VisitorService) : réputation et étoiles.
- **Codage compact** (`Utilities/StationCodec.luau`, pur, testé, format v2) : coordonnées locales quantifiées au **demi-stud** (entiers), hauteur jamais stockée (recalculée sur le terrain fixe). Bâtiment = `{id, kind, x2, z2, rot, level, paid, gifted (0|1)}` ; piste = `{id, width2, paid, x2, z2, x2, z2, …}` ; téléski = `{id, "TBar", bx2, bz2, tx2, tz2, level, paid}`. Niveau 1..`SchemaMaxLevel` (8), prix payé entier 0..`MaxCents`. Estimation : 60 bâtiments + 1 piste de 32 points + 1 téléski ≈ 4 Ko, très loin des 4 194 304 caractères par clé.
- **Plafonds par vallée** (`Config/Limits.luau`, techniques ; valeurs de jeu à confirmer par Game & Economy) : 60 bâtiments, 1 piste au prototype (schéma prévu pour 8), 32 points par piste, 1 téléski (schéma prévu pour 4). Vérifiés à chaque action ; taille codée > 32 Ko = anomalie journalisée. Les chalets (D9) auront leur propre plafond, ajouté par migration.
- **Migrations** : `PlayerData.Migrate(raw, now)` pure ; `nil` → profil neuf ; version inférieure → `MIGRATIONS[v]` chaînées et testées ; version **plus récente** ou illisible → échec de chargement (Kick, aucune écriture) ; puis assainissement : champ absent → défaut ; nombre fini hors bornes ou non entier → **borné** (`math.clamp(math.floor(v), min, max)`) ; valeur non numérique, NaN ou infinie → défaut ; objets invalides écartés. Chaque champ présent et corrigé est renvoyé par `Migrate` (`PlayerData.Correction`) et compté comme anomalie `sanitized` par PlayerDataService, avec la valeur d'origine dans un `warn` (un par joueur) pour restauration via l'historique des versions (J1-01). `objectivesCompleted` : seules les clés au format d'identifiant (lettre puis lettres/chiffres/`_`, ≤ 32 caractères) avec un horodatage entier ≥ 0 sont gardées, au plus `SchemaMaxObjectives` (64) ; un identifiant retiré de la Config est **conservé** (jamais repayé) et ne compte pas dans l'affichage. `startingBalanceGranted` non booléen → `false` (corrigé et journalisé). `Migrate` renvoie aussi la version d'origine d'un profil migré (journal).
- **Migration v1 → v2** (`MIGRATIONS[1]`, pure, testée, ne modifie pas la table lue) : `euros` → `cents` = euros × 100 ; `stats.totalEarned/totalSpent` × 100 ; `stats.visitorsServed` → `stats.skiersWelcomed` (même sens, jamais incrémenté en v1) ; `stats.chocolatesServed` = 0 ; `startingBalanceGranted` = `false` (aucun profil v1 n'a reçu de solde de départ : `Default` v1 = 0 €, pas d'EconomyService) ; **`tutorial.step` → ensemble vide** : en v1 l'étape n'était qu'un compteur de test (F7 / `MET_Debug`) sans condition de jeu ni prime ; la convertir déclarerait réussis des objectifs jamais remplis et priverait le joueur de leurs primes. Station : objets v1 → niveau 1, non offerts, prix payé = prix de niveau 1 de la Config (piste : prix minimal, 150 m = 55 €), aucune perte au remboursement (en pratique aucun profil v1 n'a d'objet). Le profil migré est réécrit par l'`UpdateAsync` même du chargement : **un profil v2 ne peut plus être chargé par le code du jalon 1** (`NewerVersion`, Kick, aucune écriture).
- **Verrou de session** (gardé du brouillon) : le chargement est une seule écriture `UpdateAsync` qui pose `{ jobId, sessionId, lockedAt }` et refuse si un autre `JobId` tient un verrou de moins de **10 min** (`LOCK_EXPIRY_SECONDS`, J1-02 : 5 rafraîchissements de 120 s manqués ; la vérification du `sessionId` à chaque écriture empêche toujours la duplication) ; nouvel essai toutes les 5 s pendant 30 s, puis Kick avec un message qui invite à réessayer dans quelques minutes (`KICK_LOCKED`). Après un crash de serveur, ses joueurs attendent donc au plus 10 min. Plus tard (alpha) : demande de libération au serveur détenteur par `MessagingService`. Chaque sauvegarde vérifie que `sessionId` est toujours le nôtre, sinon Kick `KICK_LOCK_LOST`. Retour sur le même serveur : on attend la fin de la libération précédente (correctif S1-01). **Limite Studio (S1-05)** : `JobId == ""` en Studio, le verrou entre serveurs ne se valide que sur une place de test publiée avec deux serveurs.
- **Quand** : toutes les 120 s (rafraîchit `lockedAt`), sous 10 s après une action de construction (`MarkDirty`, regroupé), à `PlayerRemoving` (libère le verrou) et à `BindToClose` (≤ 25 s, tentatives réduites). Une seule écriture à la fois par joueur. Retries : 4 tentatives, backoff 1/2/4 s, attente de budget (`GetRequestBudgetForRequestType`).
- **Quotas** (documentation Roblox consultée le 2026-12-06) : par serveur, lecture et écriture standard 60 + 40 × joueurs par minute, et `UpdateAsync` compte dans les deux. À 6 joueurs : 300/min ; notre usage visé ≤ 12/min (autosave 3/min + actions regroupées). Studio Run a ses propres limites, plus basses.
- **Secours** : en cas de corruption, restauration manuelle via l'historique des versions des data stores standard (pas de code au prototype).

## 6. Budgets de performance (provisoires, à mesurer)
| Budget | PC | PS5 | Mobile (entrée de gamme) |
|---|---|---|---|
| Images par seconde visées | 60 | 60 | 30 minimum |
| Figurants visibles, sa vallée | 15 | 15 | 15 (10 en qualité basse) |
| Figurants visibles, total (autres vallées comprises) | 30 | 30 | 15 |
| Triangles par figurant / bâtiment / pylône | 2 000 / 10 000 / 1 500 | idem | idem (variantes basses si mesure défavorable) |
| Instances par station (`Station` d'une vallée) | ≤ 2 000 | ≤ 2 000 | ≤ 2 000 |
| Mémoire client | à mesurer | à mesurer | cible ≤ 800 Mo |

- Serveur : aucun PNJ ; `VisitorService` ≤ 1 ms par tic pour 6 vallées ; aucune boucle `Heartbeat` par objet ; perches animées côté client.
- Réseau : débit des Remotes ToServer borné par le tableau §4 ; attributs de vallée mis à jour ≤ 1 fois/s ; cible < 5 Ko/s par client en régime normal. `UnreliableRemoteEvent` réservé au cosmétique fréquent (aucun au prototype).
- `StreamingEnabled` activé ; bâtiments en `ModelStreamingMode = Atomic` ; figurants des autres vallées masqués au-delà d'une distance (valeur à mesurer). Plafond triangles par MeshPart importée : ~20 000 (vérifier au premier import).
- Mesures : microprofiler et console (F9) sur PC, téléphone d'entrée de gamme chaque semaine, PS5 à chaque porte (D6). Rapports dans `docs/reports/perf-*` (QA).

## 7. Entrées : Input Action System (D6)
API vérifiée le 2026-12-06 sur create.roblox.com (guide « Input action system » et pages de référence) :
- `InputContext` : `Enabled`, `Priority`, `Sink` (bloque les entrées liées pour les contextes de priorité inférieure). `InputAction` : `Type` (`Enum.InputActionType` : `Bool`, `Direction1D`, `Direction2D`, `Direction3D`, `ViewportPosition`), `Enabled`, `DisplayName`, `PreferredBinding` (lecture, suit l'appareil du joueur), `GetState()`, événements `Pressed`, `Released` (type `Bool`), `StateChanged(value)` (tous types). `Fire` est déprécié sur `InputAction`. `InputBinding` : `KeyCode`, `UIButton` (bouton tactile), `PrimaryModifier`, `PressedThreshold` / `ReleasedThreshold` (gâchettes), `Up/Down/Left/Right`, `Scale`, `ResponseCurve`, `DisplayName`, `DisplayImage`.
- `Workspace.PlayerScriptsUseInputActionSystem` (activé par défaut) fait passer les contrôles de personnage et de caméra Roblox par ce système. Entrées réservées non modifiables : Échap / `ButtonStart` (menu Roblox), F9, F11, F12, Impr. écran. `InputActionLabel` (affichage automatique des touches) est **en bêta** : pas utilisé au prototype.
- **À vérifier en Studio** : contextes créés à l'exécution par un LocalScript (plutôt que posés dans Studio) ; réassignation de touches en changeant `InputBinding.KeyCode` en jeu ; liaison de la molette de souris ; prise en charge de ces classes par Rojo 7.7.1 en `.model.json`.

Organisation : la définition des actions est **déclarative** dans `src/shared/Config/InputActions.luau` (table typée et gelée). `src/client/Controllers/InputController.luau` crée au démarrage le dossier `ReplicatedStorage.Inputs` **local au client** (contextes, actions, liaisons clavier-souris, manette, tactile) et expose `GetAction(name: ActionName): InputAction` et `SetContext(name: ContextName, enabled: boolean)`. Les autres contrôleurs s'abonnent à `Pressed` / `StateChanged` ; aucun n'utilise `UserInputService` ou `ContextActionService` pour le gameplay. Les boutons tactiles (`UIButton`) sont fournis par l'interface.

| Contexte (priorité) | Action (type) | Clavier-souris | Manette | Tactile |
|---|---|---|---|---|
| `Explore` (1 000) | `ToggleBuild` (Bool) | B | `ButtonY` | bouton |
| `Build` (2 000, Sink) | `Confirm` (Bool) | clic gauche | `ButtonA` | toucher / bouton |
| `Build` | `Cancel` (Bool) | X | `ButtonB` | bouton |
| `Build` | `RotateLeft` / `RotateRight` (Bool) | Q / E | `ButtonL1` / `ButtonR1` | boutons |
| `Build` | `Pointer` (ViewportPosition) | souris | — (curseur au centre de l'écran) | toucher |
| `Build` | `CameraPan` (Direction2D) | ZQSD/WASD | `Thumbstick1` | glisser (à prototyper) |
| `Build` | `CameraZoom` (Direction1D) | molette (à vérifier) | `ButtonL2` / `ButtonR2` | pincer (à prototyper) |
| `Build` | `Remove` (Bool) | Suppr | `ButtonX` | bouton |
| `Debug` (Studio seulement) | `DebugShowEconomy` (Bool) : affiche le solde et l'objectif **vus par le client** (attributs), n'envoie rien | F7 | — | — |

Les touches sont provisoires (Q sert à la fois de rotation et de déplacement en AZERTY : à trancher avec la skill d'interface en phase 2). Le mode construction à la manette est le point délicat : il est prototypé dès la phase 2.

## 8. Premier jalon (Prompt 3 de l'audit)
Objectif : PlayerDataService fonctionnel (charger, sauvegarder, verrou, schéma v1) + **un RemoteEvent validé de bout en bout** : `TutorialAdvance`. Il modifie une donnée sauvegardée sans effet sur l'argent : `step` doit valoir `tutorial.step + 1`, sinon rejet. Chaîne : `DebugTutorialAdvance` (InputController, Studio seulement) → `Net.FireServer` → rate limit → `Guard.Integer` → profil chargé et séquence respectée → mutation synchrone → attribut `TutorialStep` → `ActionResult` → `MarkDirty`.

Étapes : (1) contrats `Types/Station`, `Types/PlayerData` v1, `Types/Network` (`TutorialAdvance`, `ActionResult`), `Types/ClientContract` ; (2) `StationCodec` + tests unitaires ; (3) adaptation de PlayerDataService ; (4) `Config/InputActions` + `InputController` (contexte `Debug` seul) ; (5) playtest MCP : charger → avancer le tutoriel → `SaveAsync` → arrêter → relancer → `TutorialStep` relu identique.

| Fichier du brouillon | Sort |
|---|---|
| `Shared/Utilities/Lifecycle`, `Signal`, `Guard`, `RateLimiter`, `Format` ; `Shared/Net` ; `server/main.server`, `client/main.client` ; `tests/unit/TestKit`, `RunAll` | **Garder** tels quels |
| `Shared/Config/Deployment` | Garder (noms de store mis à jour, §5) |
| `Server/Services/PlayerDataService` | **Adapter** : schéma v1, `MarkDirty`, nouveau store, suppression de la dépendance à `Config.Economy`, attributs (`IncomePerMinute`, `PlotIndex` retirés) |
| `Shared/Types/PlayerData`, `Types/Network`, `Types/ClientContract` ; `tests/unit/PlayerData.spec` | **Adapter** au schéma et au catalogue D3 |
| `Server/Services/PlotService`, `EconomyService` ; `Shared/Utilities/EconomyMath` + `tests/unit/EconomyMath.spec` ; `Client/Controllers/PlotPromptController`, `HudController` ; `Client/UI/*` | **Mettre de côté** |
| `Shared/Config/Economy` | Mettre de côté ; contenu à réécrire par Game & Economy pour D3 |
| `docs/design/PHASE1_SPEC.md`, `tests/manual/PHASE1_TESTS.md` | Déjà en pause : non applicables au prototype D3 |

« Mettre de côté » = déplacer avec `git mv` vers `archive/phase1-brouillon/` (hors arbre Rojo, sinon `Lifecycle` chargerait encore ces services), sans rien supprimer ; le tout reste aussi sur la branche `phase1-brouillon`. Ce déplacement demande l'accord du Studio Director.

**État au 2026-12-06 (étapes 1 à 4 codées, statut « généré »)** : brouillon mis de côté par `git mv` dans `archive/phase1-brouillon/` ; contrats `Types/Station`, `Types/PlayerData` v1 (station codée sur disque, `RunMigrations` testable avec des migrations factices, `IsNextTutorialStep`), `Types/Network` (`TutorialAdvance`, `ActionResult`, `Names`), `Types/ClientContract` (`ActionResult`, attributs `DataState`, `Euros`, `TutorialStep`, `ValleyIndex`) ; `Config/Limits` ; `StationCodec` ; PlayerDataService (store `MET_PlayerData` / `MET_PlayerData_DEV`, `MarkDirty` à 10 s, `GetAnomalies`, profil > 32 Ko journalisé) ; `InputController` + `DebugController` (F7, Studio). Specs : `Guard.spec` (Guard + RateLimiter), `PlayerData.spec`, `StationCodec.spec` ; `RunAll` signale une spec attendue absente. `rojo build` et `stylua --check` passent ; **rien n'a été exécuté** (ni tests unitaires, ni Studio). Solde de départ = 0 dans `PlayerData.Default` : le montant de départ sera versé par EconomyService (valeur Game & Economy).

**Outil de playtest (Studio seulement)** : `ServerScriptService.MET_Debug` (BindableFunction créée par `DebugService` si `RunService:IsStudio()`), à appeler depuis le contexte serveur d'une partie lancée. Commandes à jour : §8 bis. BindableFunction plutôt que `require`, car la barre de commande et `execute_luau` tournent dans un autre contexte Luau (un `require` y donnerait une autre copie des services). `Net.DebugDispatch` (Studio seulement) reste disponible pour rejouer une future Remote ToServer sur la chaîne réelle.

Critères de fin du jalon 1 : `rojo build` OK, `stylua --check` OK, tests unitaires exécutés dans Studio (sortie consignée), playtest MCP vert sur une place de test **publiée** avec « Enable Studio Access to API Services » (sinon le store en mémoire ne prouve pas la persistance), relecture sécurité de `TutorialAdvance` par le QA. Le verrou entre serveurs reste à valider sur une place de test publiée avec deux serveurs.

Tests : modules purs (`StationCodec`, `PlayerData.Migrate`, géométrie de zone, métriques de piste avec rayon injecté) dans `tests/unit` ; services en Studio (Test → « Clients et serveur », 2 à 6 joueurs), scénarios du QA dans `tests/manual/`. Runner hors Studio (Lune) : décision en attente.

## 8 bis. Jalon 2 : socle économique D11 (2026-12-06)
Périmètre : Config, schéma v2, EconomyService, ObjectiveService, outil de debug, tests. **Sans** construction ni visiteurs (jalons suivants).

Fichiers : `Config/Economy` (valeurs GDD §6 en centimes, gelée, cohérence vérifiée au chargement), `Types/Economy`, `Utilities/EconomyRules`, `Utilities/Format.Money`, `Types/PlayerData` v2 + migration, `Types/Station` et `StationCodec` v2, `Types/Network` (sans `TutorialAdvance`), `Types/ClientContract` (attributs `Cents`, `CurrentObjective`, `ObjectivesCompleted` ; `Euros` et `TutorialStep` retirés), `EconomyService`, `ObjectiveService`, `DebugService`, `DebugController` (F7), `Config/Limits` (`MaxCents`, `MaxLevel`, `SchemaMaxLevel`, `SchemaMaxObjectives`, `ObjectiveIdMaxLength` ; `MaxEuros` et `*TutorialStep` retirés). Specs : `Economy.spec` (nouvelle), `PlayerData.spec` et `StationCodec.spec` (v2).

`MET_Debug` (contexte Server, montants en **centimes**, **cible toujours en dernier** : UserId, nom, Player ou rien = premier joueur) :

| Commande | Effet |
|---|---|
| `Invoke("Help")`, `Invoke("Players")` | Liste des commandes ; joueurs avec `dataState`, `cents`, `currentObjective`, `objectivesCompleted` |
| `Invoke("GetProfile", cible?)` | Profil codé (forme disque v2) |
| `Invoke("Cents", cible?)` | `{ cents, text = "180,00 €", attribute }` |
| `Invoke("Credit", centimes, cible?)` / `Invoke("Debit", centimes, cible?)` | `EconomyService.Credit` / `TryDebit` avec la raison `Debug` (refusée hors Studio) : `{ ok, before, after, text }` |
| `Invoke("CompleteObjective", id, cible?)` | `ObjectiveService.Complete` (prime réelle, une seule fois) : `{ ok, refusal, before, after, currentObjective, objectivesCompleted }` |
| `Invoke("Objectives", cible?)` | Les 10 objectifs dans l'ordre (`id`, `reward`, `done`, `completedAt`), `current`, ensemble sauvegardé |
| `Invoke("Save", cible?)`, `Invoke("Rejections")`, `Invoke("Anomalies")`, `Invoke("StoreName")` | Sauvegarde immédiate ; rejets réseau ; anomalies `playerData` et `economy` ; store |

État : **généré** (`stylua --check` et `rojo build` OK) ; tests unitaires et playtest à exécuter dans Studio ; relecture sécurité du QA (aucune Remote ToServer, critère 16) à faire.

## 9. Hors périmètre
- **Hors prototype (D3), prévu pour l'alpha** : « Jouer seul », visites encadrées et collaborateur (D8), joueur à bord du téléski, télésiège, hôtel, employés, météo et nuit, Mountain Pulse, chalets (D9), annuler/rétablir (20 actions), boutique (DEC-009).
- **Hors périmètre du lancement** (versions complètes reportées, audit « Fonctionnalités à simplifier ou reporter ») : sculpture du terrain par le joueur, routes en tracé libre (pièces modulaires seulement), téléphérique, mémoire individuelle des visiteurs (seulement 10 à 20 habitués), gestion de stocks, permissions fines et rôle de gestionnaire, traces de neige persistantes, tempête et aurores comme systèmes complets, 3 spécialisations sur 5, reportage cinématique, musée complet, défis entre amis, Mountain Creator avancé, historique d'annulation illimité.

## 10. Décisions techniques et points ouverts
| Décision | Alternative écartée | Raison |
|---|---|---|
| Bootstrap maison `Lifecycle`, `Net` + catalogue, `Signal` maison | Knit, Flamework, Red/ByteNet, BindableEvent | Aucune dépendance tierce non décidée ; validation impossible à oublier |
| Verrou `UpdateAsync` maison (expiration 10 min, J1-02) | ProfileStore | Pas de dépendance ; à réévaluer si la complexité augmente |
| Simulation agrégée + figurants côté client | PNJ serveur avec Humanoid et PathfindingService | Coût CPU et réseau (mobile) |
| Tracé de piste sauvegardé, hauteur recalculée | Sauvegarde du terrain ou des positions 3D | D2 ; données compactes |
| Ruban de Parts pour la piste | Peinture des matériaux du terrain | Rien à restaurer au départ du joueur |

Points ouverts : gabarit de vallée identique (translation seule ou terrain maillé, §1) ; Lune pour les tests hors Studio ; `luau-lsp` ou `luau-analyze` et réparation de Selene ; libération du verrou par `MessagingService` (alpha) ; points « à vérifier » de §7.
