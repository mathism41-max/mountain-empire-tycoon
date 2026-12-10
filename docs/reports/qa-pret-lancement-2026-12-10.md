# Audit QA « prêt au lancement » du 26/12 — 2026-12-10

Auteur : qa-engineer. Branche `prototype-d3`, HEAD `639882e`. Décisions lues : DEC-065, DEC-107 (A à K et test de perf), DEC-108, DEC-110, DEC-115, DEC-117, DEC-118.
Périmètre : ce que DEC-118 met **au lancement (L)** et qui est déjà codé : début guidé (DEC-108/110), cinématique de l'héritage, cœur du tycoon, cadeau du jour, gains hors ligne, visiteurs R15 (DEC-115/117). La boutique Robux et les quêtes du jour sont traitées dans la checklist go/no-go (§5), car elles ne sont pas encore codées.

**Méthode** : lecture du code (skills `qa-testing-workflow`, `relecture-code-ia`, `roblox-debugging`, `roblox-performance-review`, `roblox-security-review`, `roblox-data`). **Statut de tout ce rapport : généré.** Aucun Play, aucun Studio, aucun appareil : rien ici n'est « vérifié en jeu ». Les seules commandes exécutées sont des recherches dans le dépôt (`grep`, un script Python de lecture du catalogue `Types/Network.luau`, lancé localement).

## 0. Verdict

| Gravité | Nombre | Identifiants |
|---|---|---|
| Bloquant | 3 | B1 (place de production absente), B2 (boutique Robux de L non codée), B3 (test de performance DEC-107 jamais fait) |
| Majeur | 7 | M1 à M7 |
| Mineur | 8 | m1 à m8 |

Le code déjà au lancement est **sain sur la sauvegarde et la sécurité** à la lecture : verrou de session, « état avant argent », payeurs réservés, débit et validation sur chaque Remote, drapeaux éteints sans fuite côté serveur. Aucun bloquant ne vient d'un défaut de ce code. Les bloquants sont des **manques de lancement** : une configuration (B1), une fonction de L non écrite (B2) et une mesure jamais faite (B3).

---

## 1. Sauvegarde (skill roblox-data)

### Conforme (lu dans le code, pas de défaut trouvé)
- **Verrou de session** : posé dans le même `UpdateAsync` que la lecture et la migration (`PlayerDataService.luau:314-368`). Un verrou étranger de moins de 10 min bloque (`:342-351`). Chaque écriture revérifie le `sessionId` et expulse si le verrou est perdu (`:682-708`). Aucun nouveau chargement tant que la libération locale du même joueur n'est pas finie (`:538-549`).
- **Changement de serveur** : libération rapide par MessagingService. Le serveur qui attend publie une demande (`:624-631`), le détenteur répond « Released » après sa sauvegarde de départ (`:782-785`). Repli : attente de 30 s puis expulsion « Réessaie dans quelques minutes », **sans perte** (`:632-636`). « Jouer seul » : `MarkTeleport`, puis `SaveAsync` qui doit réussir, puis `TeleportAsync` (`SoloService.luau:121-137`).
- **BindToClose** (`:789-803`, `:1048`) : départ de chaque session, attente des chargements en cours, 25 s au plus (Roblox en accorde 30), 2 tentatives pendant l'arrêt, aucune nouvelle tentative après l'échéance (`:264-297`).
- **Départ pendant le chargement** : seul le verrou est rendu, aucune donnée écrite (`:579-590`).
- **File d'écriture par joueur** : jamais deux écritures en même temps, la libération est prioritaire et une erreur ne bloque jamais la file (`:721-750`).
- **Migrations** : chaînes 17 → 24 en une passe, chaque étape doit avancer sans dépasser la cible (`PlayerData.luau:1085-1096`). Un profil plus récent que le serveur est **refusé** (expulsion, aucune écriture) : pas de rétrogradation silencieuse.
- **Écritures en Studio limitées à _DEV** : en Studio, `MET_PlayerData_DEV` toujours (`PlayerDataService.luau:1003-1004`). Une place absente des listes n'a **aucun** store (`:1016-1022`). `SerialService` suit la même règle (`SerialService.luau:150-160`). `ResetProfile`, les dérogations de drapeaux et le crédit « Debug » sont refusés hors Studio ou hors store de test (`:885-895`, `FeatureGate.luau:52-54`, `EconomyService.luau:198-201`). `MET_Debug` n'existe pas hors Studio (`DebugService.luau:3413-3416`).
- **Argent du cadeau du jour et du hors ligne** : l'état est écrit avant l'argent, dans le même pas synchrone, et les deux partent dans le même instantané. Un plantage ne double rien et ne perd rien (`DailyGiftService.luau:104-116`, `OfflineService.luau:93-109`).
- **Budget** : seuil d'anomalie de 32 Ko (`Limits.luau:188`), budget interne de 24 Ko (DEC-065), loin de la limite Roblox de 4 Mo.

### Défauts et risques
- **B1 (bloquant) : aucune place de production déclarée.** `Deployment.luau:29` : `ProductionPlaceIds = {}`. Sur toute place publiée hors de `TestPlaceIds`, chaque joueur est expulsé avant lecture (`PlayerDataService.luau:1016-1022`, `:529-532`). Si on lançait **sur MET_Sandbox** (`128183074660709`, `Deployment.luau:32`), les vrais joueurs écriraient dans `MET_PlayerData_DEV`, le store des tests et de la sauvegarde PS5 du créateur.
  - Correctif (lead-luau-developer, après décision du créateur sur la place de lancement) : ajouter `[<PlaceId de production>] = true` dans `ProductionPlaceIds`. Ne jamais mettre MET_Sandbox dans les deux listes : cela coupe les données (`:1005-1011`).
  - Preuve à fournir après publication : la ligne `[PlayerData] Store : MET_PlayerData` dans la console serveur du place publié.
- **M1 (majeur, procédure) : pas de retour arrière de version après une montée de schéma.** Un serveur ancien refuse un profil plus récent (`PlayerData.luau:70-74` et `:1093`). Si une mise à jour migre les profils (par exemple la courbe B, `EconomyRenown.luau:61` `Enabled = false`, qui ferait passer de v23 à v24) puis qu'on revient à la version d'avant, **tous les joueurs migrés sont expulsés**. Aucune donnée n'est perdue, mais le jeu est fermé pour eux. Règles proposées pour le lancement :
  1. Fixer `EconomyRenown.Enabled` **avant** le gel.
  2. Corriger un problème du 26/12 avec un drapeau, jamais en republiant une version au schéma plus ancien.
- **m1 (mineur) : recettes des clients perdues sur un plantage.** `EconomyService.luau:141-146` : les recettes « Customer » ne demandent pas de sauvegarde. Un plantage du serveur perd jusqu'à 120 s de recettes. En pratique moins, car le revenu de référence appelle `MarkDirty` toutes les 30 s quand il change (`DailyGiftService.luau:150-161`). Ce choix est voulu et documenté, à garder en tête pour le support.
- **m2 (mineur) : jusqu'à 10 min sans pouvoir jouer après un serveur planté.** Après un plantage dur (pas de BindToClose), le verrou dure 10 min (`PlayerDataService.luau:113`) et personne ne répond à la demande MessagingService. Le joueur voit « Réessaie dans quelques minutes » jusqu'à 10 min. Il n'y a aucune perte. À mettre dans la FAQ du support.
- **m3 (mineur, Studio) : bascule silencieuse en mémoire.** `isStudioAccessError` (`PlayerDataService.luau:229-234`) bascule tout le serveur Studio en mémoire dès qu'une erreur contient « publish » ou « 403 ». Une erreur passagère pendant un test de persistance le fausse sans autre signal qu'un `warn`. Proposition : ne basculer que sur `StudioAccessToApisNotAllowed`.
- **m4 (mineur) : écritures rapprochées sur la même clé.** Une sauvegarde regroupée (10 s), l'autosauvegarde (120 s) et le départ peuvent écrire la même clé à moins de 6 s d'écart. UpdateAsync les met alors en file : des avertissements apparaissent, sans perte. Non observé : à surveiller dans la console pendant B3.

## 2. Sécurité des Remotes (skill roblox-security-review)

### Conforme
- **83 Remotes client → serveur**, toutes avec une limite de débit propre dans `Types/Network.luau`. Relevé par script : aucune n'utilise la valeur par défaut, et la plus permissive (`GroomerDrive` et `SnowmobileDrive`) est à 12 en rafale, 8/s.
- **Chaîne de contrôle** : `Net` applique débit, validation sous `pcall`, puis handler sous `xpcall`, sans détail renvoyé au client (`Net.luau:84-96`, `:166-208`). Le seau est vidé au départ du joueur (`:136-140`).
- **26 Remotes sans service** (personnel, domaine, chalet, cosmétiques, coffres achetés, boutique, album, quêtes, courses, visites, collaboration) : refusées « Unavailable » par `AlphaGateService.luau:76-99`, après débit et validation du schéma. `ChestBuy` passe d'abord par PolicyService (`:85-91`).
- **Argent jamais décidé par le client** :
  - `EconomyService` n'a aucune Remote.
  - `Credit` public n'accepte que Customer, Refund et Debug (`EconomyService.luau:292-302`), et Debug est refusé hors Studio.
  - Chaque prime passe par un payeur remis une seule fois (`:304-443`).
  - Les prix viennent de la Config (`TryPay`, `:448-456`).
  - Exemples relus :
    - `CounterServe` : poste fixe, vallée occupée, distance mesurée par le serveur, prix calculé par le serveur, cadence de 2,5 s à l'horloge serveur (`CounterService.luau:488-537`).
    - `DailyGiftOpen` : sans argument, horloge serveur (`DailyGiftService.luau:91-128`).
    - `PadBuy` : identifiant seulement, prix, portée et ordre décidés par le serveur (`PadService.luau:7-10`, validateur `RefonteRequests.luau:78-80`).
    - `HeritageBolt` : sans argument, une seule réparation en cours (`HeritageCinematic.luau:56-57`).
- Le gain hors ligne n'a **aucune** Remote : rien ne se réclame (`OfflineService.luau:6-8`).
- **Aucun texte libre** du joueur (aucun `TextBox` de saisie dans `src/client`) : pas de filtrage à faire. Seul `DisplayName` est affiché (`AnnounceService.luau:42`), dans les annonces de coffre, éteintes.

### Défauts
- **m5 (mineur) : commandes d'administration actives en production.** `AdminService.luau:22-33`, `:47-53` : le compte du créateur (UserId codé en dur, contrôle **serveur**, correct) peut lancer une Fête sans plafond (`Party`) et valider une mission (`Mission`) sur le place publié. Le risque de triche est nul pour les autres joueurs, mais ses chiffres d'analyse et ses futurs classements sont faussés. Proposition au Lead : refuser `Party` et `Mission` sur la place de production (garder `Speed` et `Night`) ou les marquer dans la télémétrie.
- **m6 (mineur) : `ShopFunnel` accepté boutique éteinte.** `TelemetryService` reçoit cette Remote même si la boutique est éteinte. Elle ne déplace aucun argent, mais un client peut fausser l'entonnoir d'analyse (débit 3, puis 0,2/s). Proposition : l'ignorer tant que la boutique Robux n'est pas allumée.
- **m7 (mineur) : rejets peu visibles hors Studio.** Ils ne sont journalisés qu'une fois par clé (`Net.luau:75-81`), et aucun compteur ne remonte. Proposition : un événement d'analyse agrégé par serveur, pour voir les abus après le lancement.

## 3. Performance (skill roblox-performance-review)

Rien n'est mesuré. Tout ce qui suit est une **hypothèse issue de la lecture**.

### Lu dans le code
- **Serveur** : deux `Heartbeat` seulement, qui sortent tout de suite sans session (`GroomerService.luau:856-859`, `SnowmobileService.luau:601-604`). Le reste tourne à 1 Hz (visiteurs, cadeau du jour, hors ligne, guichet). `AlphaDomain = true` (`Features.luau:87`) donne **80 visiteurs simulés par vallée**, soit 480 pour 6 stations. Le budget serveur de 80 visiteurs est noté « à mesurer » depuis le jalon 5 (`TechnicalArchitecture.md:934`).
- **Client** : 34 fichiers ont un pas par image. Les connexions permanentes relues sortent tôt au repos : École, Compagnons, Motoneige, Dameuse, effets de dameuse, oiseau, vie du village. `ChairLiftController` a des paliers de distance et un `BulkMoveTo` (`:1-20`, `:654`). `VisitorController` tourne à chaque image et ne montre que les visiteurs de la vallée où est le personnage (`:1554-1560`).
- **Visiteurs R15** :
  - `VisibleMax = 30`, marqué **PROVISOIRE**, est en attente de la mesure PS5 (`CharacterRigs.luau:265-268`).
  - 12 visiteurs animés au plus, à moins de 140 studs ; pose figée au-delà ; rangés au-delà de 650 studs (`:269-276`).
  - Seuils de la mesure demandés par le plan R15 : `stepAnimation` < 1 ms, `updateInvalidatedFastClusters` < 1 ms.
- **Streaming** : il n'est **pas** dans les fichiers du projet (`default.project.json` ne règle pas Workspace), donc il vit seulement dans le place.
  - Réglages notés : `StreamingTargetRadius = 3072`, `Opportunistic`, bâtiments `Atomic` (`TechnicalArchitecture.md:161`).
  - Seule mesure connue : PC, une vallée, +37 Mo et 3 750 → 9 461 instances. **Mobile jamais mesuré** (cible ≤ 800 Mo).
- **Lumières** : quota de 24 par vallée (`Utilities/LightQuota`, rapport perf du 2026-12-09) ; les lumières des cinématiques sont hors quota.

### Défauts et risques
- **B3 (bloquant) : le test de performance exigé par DEC-107 n'a jamais été fait.** Il demande 6 stations pleines, la PS5 à 60 i/s et un téléphone d'entrée de gamme à 30 i/s. Il n'existe aucun rapport `perf-*` chiffré pour ce scénario. C'est une condition du gel : procédure au §3.1.
- **M2 (majeur, à mesurer) : mémoire et rendu sur téléphone.** Avec un rayon de 3 072 studs et des vallées de 1 000 × 1 400 studs, un téléphone peut charger plusieurs stations voisines pleines (bâtiments `Atomic`, ≈ 2 800 sapins sur la carte, `TechnicalArchitecture.md:445`). Gros risque pour la mémoire et le rendu. Si la mesure dépasse la cible, réduire le rayon est une modification du place : accord du créateur nécessaire.
- **M3 (majeur, à mesurer) : budget serveur avec 6 stations pleines.** 480 visiteurs simulés plus 6 envois `VisitorState` par seconde (Unreliable, 900 octets au plus annoncés). À mesurer avec le MicroProfiler côté serveur.

### 3.1 Procédure de mesure à exécuter par le Studio Director

Place : **MET_Sandbox uniquement**, store `_DEV`, jamais la production. Chaque mesure est notée dans `docs/reports/perf-2026-12-XX-six-stations.md` avec la date, l'appareil, la qualité graphique, le nombre de joueurs, la moyenne, le pire temps d'image et une capture.

**A. Studio, 6 joueurs (repérage, pas une preuve PS5)**
1. Studio → onglet Test → Clients and Servers → **6 joueurs**. Garder la fenêtre du client mesuré **au premier plan** : un client sans le focus est bridé à environ 15 i/s, et ces captures ne comptent pas.
2. Pour chaque joueur, dans la barre de commande du **serveur** (`D = game:GetService("ServerScriptService").MET_Debug`) :
   - `D:Invoke("PadsUntil", nil, "<Nom>")` : Réveil fini, carnet d'Émile ;
   - `D:Invoke("Domain", "<Nom>")`, puis poser les pistes et remontées permises (`Slope`, `Lift`) ;
   - `D:Invoke("VillageBuyAll", nil, nil, "<Nom>")` puis `D:Invoke("VillageLots", 6, "<Nom>")` ;
   - `D:Invoke("Visitors", "<Nom>")` jusqu'à 40 skieurs ou plus par station ; `TimeScale` si besoin pour remplir plus vite.
3. Vérifier la console :
   - la ligne `[R15Rig] n animés / n visibles` du client mesuré doit indiquer 30 visibles ;
   - aucune erreur `[Net] Erreur handler` ;
   - aucune anomalie `[PlayerData]`.
4. Client mesuré au pied de sa station, caméra vers la file et la piste. **Ctrl+F6** (MicroProfiler) → **Ctrl+P** pour figer 300 images → relever :
   - le temps d'image moyen et le pire ;
   - les étiquettes `stepAnimation`, `updateInvalidatedFastClusters`, `Heartbeat` (scripts), `Render`, `Physics`.
   - Recommencer de nuit (`AdminCommand Night` ou `DayCycleSkip`) au-dessus du village, puis en vue de construction au zoom maximal.
5. **Serveur** : Ctrl+F9 → MicroProfiler → Server, ou console de développement onglet Server → Script Profiler pendant 30 s. Relever :
   - le temps des scripts par image (budget ≤ 8 ms) ;
   - le poids de `VisitorService` ;
   - le débit réseau par joueur (onglet Network, budget ≤ 50 Ko/s).
6. Mémoire du client : F9 → Memory → `PlaceMemory`, `TerrainVoxels`, `GraphicsTerrain`, `PhysicsParts`, Instances. En Studio, ce chiffre inclut l'éditeur : il ne sert qu'à comparer.

**B. Appareils réels (la preuve)**
1. Publier la build du gel sur MET_Sandbox. Le créateur sur **PS5** et 5 autres comptes (PC ou téléphone) dans le **même serveur**, chacun avec une station remplie comme en A.2 avant la mesure. Les commandes MET_Debug sont Studio seulement : les profils `_DEV` remplis en Studio servent ensuite sur le place publié.
2. PS5 : Paramètres du jeu → onglet « Geek » (compteur d'images, ping, mémoire : `SettingsScreen.luau:1421-1443`). Relever les i/s pendant 2 min dans chacune des 4 positions de A.4 et pendant la cinématique de l'héritage (`HeritageCinematic`, à revoir depuis le journal). **Critère : 60 i/s tenus, aucun creux visible sous 50.**
3. Téléphone d'entrée de gamme (nommer le modèle) : même relevé par le mode « Geek », plus le MicroProfiler du téléphone (Paramètres Roblox → MicroProfiler On, puis `<ip:port>` depuis un navigateur sur le même réseau). **Critères : 30 i/s, mémoire ≤ 800 Mo, aucune fermeture forcée en 15 min.**
4. Si la PS5 tient avec de la marge (`stepAnimation` < 1 ms), essayer `VisibleMax = 40` (DEC-117) **dans une nouvelle mesure**, une seule chose changée à la fois.

## 4. Drapeaux de `Config/Features.luau` éteints

Vérification serveur par drapeau : pas de Remote qui agisse, pas d'écran, pas de gain.

| Drapeau (valeur) | Remotes | Gain / effet | Preuve |
|---|---|---|---|
| Chests (false) | `ChestOpenKind` refusée « Unavailable » ; `ChestBuy`, `ChestOpen`, `ShardCraft` refusées par la barrière | aucun numéro de série | `ChestService.luau:68,330-337` ; `AlphaGateService.luau:36-38` ; `SerialService.luau:171,336` |
| Shop (false) | `ShopBuy`, `AlbumCollect` refusées | aucun | `AlphaGateService.luau:36-38` ; aucun ShopService |
| Quests (false) | `QuestCollect` refusée | événements comptés sans effet | `AlphaGateService.luau` ; `PlayEvents.luau:7` ; aucun QuestService |
| Legends, Leaderboards (false) | aucune Remote | payeur `Vip` jamais remis | `EconomyService.luau:404-410` ; aucun service |
| Races (false) | `RaceCancel` refusée | `BeginRun` refuse | `RaceService.luau:54` |
| Snowballs (false) | `SnowballThrow` refusée « Disabled » ; amis jamais lus | aucun pourboire | `SnowballService.luau:123,305-309,407` |
| Snowmobile (false) | Start, Board → « Unavailable » ; Drive et Seat exigent une balade en cours | aucun | `SnowmobileService.luau:147,647-649,749-756,945-951` |
| Bag (false) | `BagUse`, `BagAssign` → « Unavailable » | aucun | `BagService.luau:120,264-282` |
| StationModels (false) | 6 Remotes enveloppées dans `guarded` | aucun décor posé | `StationModelService.luau:95,766-788` |
| Companions (false) | aucune Remote | aucun attribut | `CompanionService.luau:46` |
| ItemsV7 (false) | aucune Remote | dépense ×1, aucun pourboire, aucune touche de visiteur | `CustomerSpend.luau:31,40` ; `TipService.luau:66` ; `VisitorHitService.luau:150` ; `ItemsV7Service.luau:77-89` |
| Evenings (false) | aucune Remote | ciel inchangé, aucun bonus | `EveningService.luau:58,66,86` ; `CustomerSpend.luau:55` |
| Wildlife (**true**) | aucune Remote, client seulement | aucun | `WildlifeController` |

- **Dérogations** : en Studio et sur le store de test seulement, jamais sur un place publié (`FeatureGate.luau:52-86`). Motoneige et boules de neige ont leur propre dérogation gardée par `IS_STUDIO` (`SnowmobileService.luau:147`, `SnowballService.luau:123`).
- **Écrans** : aucun module d'interface de boutique, de quêtes ou de classements dans `src/client/UI`. Les contrôleurs de coffres, sac, motoneige et boules lisent le drapeau ou un attribut posé seulement par le serveur. **Non vérifié en Play** : à confirmer en ouvrant chaque menu, drapeaux éteints (checklist §5, G-10).
- **Verdict drapeaux : aucune fuite trouvée côté serveur.**
- **m8 (mineur) : contenu de A ouvert sans drapeau.** `Config/Story.luau:112` `CurrentChapter = 7` ouvre les missions des chapitres 2 à 7, alors que DEC-118 range leurs **cinématiques** en A. À vérifier en Play : aucune mission ne doit attendre une cinématique absente.

**Écarts entre les drapeaux et DEC-118** (décisions, pas des défauts de code) :
- **M4 (majeur) : motoneige.** DEC-118 la veut **allumée**, car le pack Pionnier la contient. Or `Features.Snowmobile = false` (`Features.luau:96`) et son déblocage est PROVISOIRE (`Config/Snowmobile.luau:10-12`). À faire avant de l'allumer :
  - fixer le déblocage ;
  - faire les textes et l'écran (ui-ux) ;
  - relire les points ouverts de `security-snowball-snowmobile-2026-12-09.md` ;
  - faire un Play à 2 joueurs.
- **M5 (majeur) : quêtes du jour.** Elles sont en L selon DEC-118 « après correction de M1 à M3 du rapport G1 ». Pourtant il n'existe **aucun** `QuestService` et `QuestCollect` est refusée. M1 à M3 de `qa-lot-g1-2026-12-09.md` sont toujours ouverts. Il faut un service complet, sa relecture (argent) et un Play avant le gel, sinon les quêtes passent en A.

**Autres écarts avec les décisions dans le périmètre L :**
- **M6 (majeur) : hors ligne de 2 h à 8 h (DEC-107 J) non fait.** `EconomyAlpha.luau:403` `MaxSeconds = 2 h`, plus 30 min avec le grand chalet et 15 min par chalet 2 ou 3 (`OfflineService.luau:94-95`), soit environ 3 h au plus. À trancher par game-economy-designer avec simulation, puis code par le Lead.
- **M7 (majeur) : cadeau du jour 1 = bonnet de Steve (DEC-110 A) non donné.** `DailyGiftService.luau:17-21` dit « contradiction DEC-100 à trancher ». Les 20 € sont bien retenus jusqu'à la fin de l'accueil. Le Studio Director doit arbitrer avec le créateur, d'autant que les bonnets viennent d'être retirés des visiteurs (`c0bb306`).

## 5. Checklist go/no-go du 26/12

Chaque ligne doit être **cochée avec une preuve** (log, capture, rapport). Une ligne « NO-GO » non levée bloque le lancement, ou fait retirer la fonction par son drapeau quand c'est permis.

| N° | Contrôle | Preuve attendue | Qui | Statut au 10/12 |
|---|---|---|---|---|
| G-01 | B1 : PlaceId de production dans `Deployment.ProductionPlaceIds`, absent de `TestPlaceIds` | console du serveur publié : `Store : MET_PlayerData` | Lead + créateur | **NO-GO** |
| G-02 | Persistance et verrou sur 2 serveurs réels publiés (MET_Sandbox) : quitter et rejoindre un autre serveur en < 10 s, rien de perdu ni doublé | procédure de `tests/manual/PHASE1_TESTS.md` (verrou S1-05) et `tests/manual/V1_JOUER_SEUL.md`, logs `[PlayerData]` | QA + Studio Director | non exécuté |
| G-03 | BindToClose : « Shut down all servers » sur MET_Sandbox avec 2 joueurs ; leur argent de la dernière minute est relu au retour | logs + soldes avant / après | Studio Director | non exécuté |
| G-04 | M1 : `EconomyRenown.Enabled` fixé avant le gel ; règle « pas de retour arrière au-delà d'une montée de schéma » écrite dans la checklist de publication | Decisions.md | Studio Director | ouvert |
| G-05 | B3 : 6 stations pleines, PS5 ≥ 60 i/s, téléphone d'entrée de gamme ≥ 30 i/s et ≤ 800 Mo (§3.1) | `docs/reports/perf-…-six-stations.md` | Studio Director + créateur | **NO-GO** |
| G-06 | B2 : boutique de L (pack Pionnier, VIP, ×2). Code ProcessReceipt idempotent (journal des achats, aucun crédit doublé), relecture QA du 2e agent, tests A à F de `point-boutique-robux-lancement-2026-12-09.md` §5, achats réels sur PC, téléphone et PS5. **Sinon : règle de secours (passes seulement, ou boutique éteinte), décidée par le créateur** | rapport `security-boutique-…`, reçus de test | Lead, QA, créateur | **NO-GO** (aucun code) |
| G-07 | Produits Robux créés **hors vente** pour les essais, prix lus par `GetProductInfo`, accord du créateur pour chaque produit (DEC-107) | capture du Creator Hub | créateur | non fait |
| G-08 | M4 motoneige (si le pack la garde) et M5 quêtes : allumées seulement après relecture et Play, sinon reportées en A | Play + rapport QA | Lead, QA | ouvert |
| G-09 | M6 hors ligne et M7 bonnet : décision notée dans Decisions.md | DEC-xxx | Studio Director + créateur | ouvert |
| G-10 | Drapeaux éteints : Play, chaque menu ouvert, aucune entrée coffres, sac, boutique, quêtes, courses ; `MET_Debug "AlphaGate"` montre les refus | captures + sortie | Studio Director | non exécuté |
| G-11 | DEC-107 I : **3 tests chronométrés avec des inconnus** du 13 au 15/12, dont **2 sur téléphone**, profils NEUFS (pas la sauvegarde `_DEV` du créateur, que MET_Debug modifie aussi : `OfflineService.luau:215-217`). Mesurer : 1er geste < 15 s, Léa vers 2:30, **≥ 5 achats en 3 min**, grande réparation vers 8:20, part qui passe la cinématique (seuil de 40 %, DEC-107 K) | fiche chronométrée par testeur (minute, action, blocage, citation) | Studio Director + créateur | non exécuté |
| G-12 | Début guidé (procédure `tests/manual/PS5_PREMIERES_10_MINUTES.md`) : projecteur passable au tactile, à la manette et au PC, une fois par notion (DEC-108) ; cinématique de l'héritage passable ; « déjà vu » gardé après une déconnexion pendant la cinématique | Play + reconnexion | QA (procédure), créateur | non exécuté |
| G-13 | Cadeau du jour : 1er cadeau retenu jusqu'à la fin de l'accueil puis prêt ; 2e ouverture refusée avant 20 h ; horloge du serveur | Play, `D:Invoke("Refonte")` | Studio Director | non exécuté |
| G-14 | Hors ligne : `OfflineSimulate` sur un profil de test, puis un vrai départ de plus de 5 min sur le place publié : carte « Bon retour » et montant borné | logs `[Offline]` | Studio Director | non exécuté |
| G-15 | Questionnaire de maturité du contenu rempli (violence aucune, langage, etc.) ; déclaration des **objets aléatoires payants** si les coffres en € et les produits qui donnent des € coexistent (DEC-107 E), à refaire quand les coffres s'allument | capture du questionnaire | créateur | non fait |
| G-16 | PolicyService : `ArePaidRandomItemsRestricted` lu côté serveur ; refus « RegionRestricted » testé avec la dérogation Studio (`MET_Debug "Policy"`) ; inutile tant que Chests est éteint, obligatoire à son allumage | sortie MET_Debug | QA, Studio Director | codé (`RegionPolicyService.luau:65,101-113`), non exécuté |
| G-17 | Chat : chat Roblox par défaut (TextChatService), aucun texte libre du jeu ; `DisplayName` seul affiché ; vérifier que la saisie du chat ne déclenche aucune touche du jeu (`EquipController.luau:191-195`) | Play PC + téléphone | Studio Director | non exécuté |
| G-18 | Aucun contenu copié, aucune marque réelle (DEC-050), sons et musiques de la bibliothèque Roblox sous licence | relevé des assets | Art + Studio Director | non vérifié |
| G-19 | RunAll complet vert sur la build du gel, sortie collée dans le rapport (dernier connu : 1604/1604 selon le commit `c0bb306`, non relancé par le QA) | sortie Studio | Studio Director | à relancer au gel |
| G-20 | Analyse : entonnoir Roblox actif (DEC-107 G), événements reçus sur le place publié ; m6 (`ShopFunnel`) traité | tableau de bord Creator Hub | analyste-statistiques | non vérifié |
| G-21 | m5 : commandes admin `Party` et `Mission` refusées sur le place de production, ou acceptées en connaissance de cause par le créateur | décision | Studio Director | ouvert |

## 6. Ce qui n'a pas pu être vérifié
- Tout comportement en jeu : aucun Play, aucun Studio, aucun appareil. Statut maximal du rapport : **généré**.
- Les réglages du place (StreamingEnabled, rayons, `PlayerCharacterDestroyBehavior`, Lighting) : ils ne sont pas dans les fichiers du dépôt.
- Le verrou entre deux serveurs réels (limite connue S1-05 : `JobId` vide en Studio).
- Les validateurs n'ont été relus en entier que pour les Remotes du lancement. Les autres sont couverts par les rapports `security-*` précédents, qui n'ont pas été relus ici.
