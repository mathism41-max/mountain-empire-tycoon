# Revue de sécurité et de robustesse : grand chalet, lot 1 (et DEC-061)

Auteur : qa-engineer · Date : 2026-12-07 · Branche `prototype-d3`, commit **`99799a5`**.
Checklists : `roblox-security-review`, `qa-testing-workflow`, `roblox-performance-review` (point 5).

**Statut : relecture statique du code de `99799a5` et une estimation chiffrée par un script Python (point 5). Je n'ai rien exécuté dans Studio et rien en jeu.** Les numéros de ligne renvoient à `99799a5`. Un autre agent modifiait le code pendant la revue (`src/client/UI/StoryHud.luau`, hors périmètre).

## Synthèse

| Gravité | Constats |
|---|---|
| Bloquant | **aucun** |
| Important | SUM-01 : coût du relief au démarrage, non mesuré (≈ 4,5 M de voxels estimés, une vallée entière par image). SUM-02 : les visiteurs disparaissent quand le joueur est au sommet. SUM-03 : marge de sauvegarde de 933 octets, une décision est à prendre avant le lot 2. SUM-04 : procédure de publication pour le test entre amis (schéma v11, place de test). |
| Mineur | SUM-05 à SUM-13 |

Je n'ai trouvé aucun chemin par lequel un client fixe un prix, achète deux fois un bloc, achète ou lance une soirée chez un autre joueur, se fait rembourser, ou fait une écriture dans le profil sans passer par les contrôles du serveur.

## 1. Remotes du sommet : ce qui est sain (lecture du code)

| Point | Verdict | Où |
|---|---|---|
| Catalogue et débit | Les 4 Remotes sont `ToServer`, chacune avec son seau : `SummitBuy` 2 / 0,5 par s, `SummitTravel` 2 / 0,2, `SummitMove` 1 / 0,1, `SummitParty` 1 / 0,1, `SpawnChoose` 2 / 0,2, `PadBuy` 4 / 2, `SprintSet` 6 / 4. Net applique le débit **avant** la validation, et le rejet est silencieux mais compté. | `Network.luau:324-329, 457-503`, `Net.luau:80-92` |
| Schéma | Nombre **exact** d'arguments. `Guard.Integer` refuse NaN, ±inf, les nombres non entiers et les valeurs hors bornes (bloc 1..11, site 1..2). `Guard.OneOf` sur un ensemble fermé (`Up`/`Down` ; `Base`/`Chalet`/`Summit`) : une table ou une chaîne énorme donne `nil` sans erreur. `PadBuy` : longueur ≤ 40 testée **avant** le motif `^%a[%w_]*$`. `ParsePadId` : ≤ 32 caractères, motif strict, bloc connu. Le validateur tourne sous `pcall`. | `SummitRequests.luau:24-41`, `AlphaRequests.luau:83-85`, `RefonteRequests.luau:56-73`, `SummitRules.luau:252-265`, `Guard.luau` |
| Appartenance | Achat, trajet, déplacement et soirée exigent `ValleyService.IsOccupiedBy(player)` et lisent **le profil du joueur qui appelle**. Un visiteur qui appuie sur la plaque d'un voisin achète donc dans sa propre vallée : la portée est mesurée par rapport à **son** chalet, et il reçoit `TooFar`. Côté client, les plaques sont filtrées par `OwnerUserId` et par la station du joueur. | `SummitService.luau:769-772, 854, 898, 929`, `RefonteView.luau:225-238` |
| Faisabilité | Site découvert, bloc non possédé, prérequis, plaque parmi les visibles, prix lu dans la Config, fonds. Quarantaine (`Maintenance`) contrôlée pour l'achat. Après la fondation, le site d'une plaque `PadBuy` doit être celui du chalet. | `SummitRules.luau:328-371`, `SummitService.luau:773-778, 817-828` |
| État avant débit | `Buy` est **entièrement synchrone** : aucun yield entre `CheckBuy`, l'écriture de `gc` et `TryDebit` (rayon de terrain, `Clone`, `TryDebit` et `publish` ne cèdent pas la main ; `Signal` lance les écouteurs par `task.spawn`, et aucun écouteur n'écrit `gc`, dont `SummitService` est le seul écrivain). Il n'y a donc **ni course ni double achat** : un 2e appel, même dans la même image ou par `PadBuy`, voit le bit et reçoit `Owned`. Annulation : `gc` est remis à `before` seulement si le débit échoue, et dans ce cas aucun argent n'a bougé. **Il n'existe aucun chemin de remboursement** (pas de démolition), donc pas de remboursement fantôme. Remarque : l'annulation ne peut se produire que si `cents` change entre `CheckBuy` et `TryDebit`, ce qui est impossible sans yield. C'est une protection de principe, impossible à déclencher en test. | `SummitService.luau:776-802` |
| Erreur après le débit | Si `placeBlock` ou `ProgressService.Refresh` échoue après le débit, Net capture l'erreur. `gc`, l'argent et `MarkDirty` sont déjà cohérents : le bloc est payé et possédé, et il apparaît à la prochaine reconstruction. | `SummitService.luau:802-814`, `Net.luau:166-178` |
| Portée | Distance 3D mesurée par le serveur : `HumanoidRootPart` → centre de la plaque + 3 studs, au plus 12 studs. Le client n'envoie aucune distance. | `SummitService.luau:787-791` |
| `PadBuy("Summit_…")` | Routé vers `SummitService.BuyPad`, avec les mêmes contrôles que `SummitBuy`. `skipReach` ne vient jamais du client (`onPadBuy` appelle `buy(player, padId)`). | `PadService.luau:470-474, 525-546` |
| `SpawnChoose` | `Summit` est refusé (`Locked`) sans le rez. `Chalet` reçoit la réponse « fermée » (`Unavailable`). Un seul gestionnaire existe (`AlphaGateService.WIRED_ELSEWHERE`). La valeur est revérifiée à **chaque apparition** (`spawnOverride` : rez construit, relief prêt) et au chargement (`PlayerData.luau:822-824`). | `SummitService.luau:964-993`, `AlphaGateService.luau:36-43` |
| Découverte | Pas de Remote. Boucle serveur à 1 Hz, sous `pcall`, sans yield. Conditions : sentier ouvert (décidé par le serveur à partir de `UpgradeService`), joueur dans sa propre vallée, 15 studs à plat, 14 studs en hauteur. | `SummitService.luau:718-755, 1248-1259`, `SummitRules.luau:382-389` |

## 2. Constats importants

**SUM-01 [important] Coût du relief au démarrage du serveur : non mesuré, une vallée entière par image**
- Où : `SummitService.luau:997-1024` (`task.wait()` seulement **entre deux vallées**) ; `SummitGeometry.luau:112-129` ; `Config/Summit.luau:248-258` (`AirHeightMeters = 250`, soit 625 studs de déblai au-dessus du replat).
- Estimation (miroir Python de `ReliefOps`, boîte englobante en cellules de 4 studs, pente maximale 20 %) : **96 opérations par vallée** (le chiffre annoncé par le Lead est retrouvé), **≈ 0,75 M de voxels par vallée, ≈ 4,5 M pour les 6**. Le déblai du replat (`PlateauAir`, 420 × 625 × 100 studs) en représente à lui seul **410 000, soit 55 %**. Viennent ensuite `RampFill` (≈ 91 000) et `PlateauFill` (≈ 66 000). Ordre de grandeur connu : `BuildMountain` a écrit 10,1 M de voxels en 9,2 s (`TechnicalArchitecture.md:410`). Je m'attends donc à **une à quelques secondes de travail au total, et à un pic de quelques centaines de ms sur chaque image qui traite une vallée**. C'est une estimation : rien n'a été mesuré.
- Conséquences : (1) le premier joueur d'un nouveau serveur subit un pic au démarrage ; (2) tant que `reliefDone` est faux, `onOccupied` attend (`1058-1060`), le chalet et les plaques n'apparaissent pas, et l'apparition « Sommet » se fait au front de neige (`989`) ; (3) un bloc de 625 studs de haut est **taillé dans le massif central** (le replat est à |Z| ≈ 207-307 studs du centre, d'après la disposition de `TechnicalArchitecture.md:412`). L'effet visuel est à vérifier depuis les vallées voisines. Il n'y a pas de chevauchement entre vallées : les replats des deux rangées sont à environ 414 studs l'un de l'autre, et les vallées sont espacées de 1 000 studs en X.
- Correctifs proposés (lead-luau-developer) : (a) **mesurer** avec `os.clock()` autour de chaque vallée et du total, en imprimant le maximum par image ; (b) ajouter un `task.wait()` toutes les 8 à 12 opérations au lieu d'un par vallée ; (c) réduire `AirHeightMeters` à la hauteur utile (sommet du terrain au-dessus de l'emprise), ce qui demande l'accord de l'Art et du propriétaire car cela change la falaise ; (d) à terme, **cuire le relief dans la carte** avec un outil `tools/studio` en mode Édition (D2 : terrain fixe fait main), en gardant le modelage au démarrage comme repli derrière `Relief.Enabled`.
- Test : **TC-SUM-PERF-01** (ci-dessous).

**SUM-02 [important, fonctionnel] Les visiteurs disparaissent quand le joueur est au sommet**
- Où : `ValleyService.luau:467-478` (`FindValleyAt` ne regarde que le gabarit, jusqu'à z = 440 m) ; `VisitorService.luau:586-600` (rien n'est envoyé si `FindValleyAt` renvoie nil) ; `VisitorController.luau:914` (au-delà de `SNAPSHOT_TIMEOUT` = 3 s, tous les figurants sont cachés).
- Scénario : le replat se trouve entre z = 498 et 538 m, hors du gabarit. Joueur au sommet ou sur la rampe : plus aucun paquet `VisitorState`, et sa station paraît **vide** au bout de 3 s. Cela touche la vue depuis le sommet, le belvédère et la longue-vue du lot 2 (« vue de toute la station »), ainsi que l'ami qui visite le chalet. Constat tiré de la lecture du code, **à confirmer en Play**.
- Correctif : une fonction dédiée (par exemple `ValleyService.FindViewValleyAt`) qui ajoute au gabarit le rectangle du replat et de la rampe (`Config/Summit.Relief`), utilisée par `VisitorService.replicate`. `FindValleyAt` reste inchangée pour la construction.
- Test : **TC-SUM-MP-03**.

**SUM-03 [important, décision] Marge de sauvegarde de 933 octets (5,7 %)**
- Où : `tests/unit/SaveV8.spec.luau` (budget `16 * 1024`, pire cas mesuré à 15 451 octets d'après le Lead, que je n'ai pas réexécuté) ; `Limits.luau:147` (`MaxEncodedBytes = 32 * 1024`, seuil d'anomalie).
- Analyse : le champ `gc` est bien compact (un entier, 10 chiffres au plus) et l'assainissement est correct (voir SUM-11). Le budget de 16 Ko est **interne** : la limite réelle d'une clé DataStore est de 4 Mo, et l'anomalie `encodedSize` ne se déclenche qu'à 32 Ko. La marge ne présente donc **aucun risque technique immédiat**. En revanche, elle ne permet qu'**un petit lot de plus**. Le lot 2 (suite VIP, salle des trophées) et l'intérieur de la cabane (alpha, lot 6) ajouteront des champs.
- Recommandation : (1) garder le test au pire cas comme garde bloquante (c'est déjà le cas) ; (2) lui faire **imprimer la taille de chaque champ** pour savoir où compresser ; (3) exiger de chaque lot qui ajoute un champ une estimation en octets dans sa spec ; (4) si le lot 2 dépasse 500 octets, décider (Lead et Studio Director) soit de **porter le budget à 24 Ko** (toujours sous le seuil de 32 Ko et sans effet mesurable sur `UpdateAsync`), soit de compacter les plus gros champs. 933 octets suffisent pour le lot 2 seulement si ses ajouts sont de la taille de `gc`, c'est-à-dire quelques entiers.

**SUM-04 [important, procédure] Publication pour le test entre amis**
- Où : `PlayerDataService.luau:9` (un schéma plus récent provoque un **Kick**, sans écriture) ; `Deployment.luau:25-28` (seule la place de test `128183074660709` utilise `MET_PlayerData_DEV` ; une autre place est refusée par un Kick).
- Scénario : après la publication du schéma v11, un ancien serveur v10 encore ouvert expulse tout ami dont le profil est déjà en v11. Une publication sur une autre place que la place de test expulse tout le monde.
- Procédure : publier **sur la place de test seulement**, puis « Shut Down All Servers » (ou redémarrer les serveurs pour la mise à jour) avant d'inviter les amis. Vérifier `D:Invoke("StoreName")` en Studio et, sur le serveur publié, le journal `[PlayerData]` qui doit nommer le store `_DEV`.

## 3. Constats mineurs

**SUM-05 [mineur] Position du personnage contrôlée par le client (découverte, portée, salon)**
- Où : `SummitService.luau:727-746` (découverte), `787-791` (portée de la plaque), `933-936` (salon).
- Scénario : une fois le sentier ouvert (ce que décide le serveur), un client modifié se téléporte à la pierre : il obtient la découverte sans marcher, achète sans être à 12 studs, ou lance la soirée hors du salon. **Rien de plus qu'un joueur normal** : prix, fonds, prérequis, une soirée par jour UTC et plafond de réputation restent contrôlés par le serveur. Une téléportation dans la vallée d'un voisin ne sert à rien, car les distances sont calculées dans le repère de **sa** vallée. Même nature que R5 de `security-b6-2026-12-07.md`. Accepté.
- Correctif : aucun pour l'alpha. Option plus tard : exiger qu'un tick précédent ait vu le personnage sur la rampe.

**SUM-06 [mineur] `eject` déplace aussi les visiteurs (comme R1)**
- Où : `SummitService.luau:275-301` (tous les joueurs), appelé par `Buy` (`805`, au plus 11 fois dans toute la partie) et par `SummitMove` (`909-914`, au plus une fois toutes les 10 s).
- Effet : le propriétaire peut renvoyer un ami hors de l'emprise du chalet toutes les 10 s. C'est une gêne seulement, avec un débit bien plus bas que R1 (`ConstructionService.luau:550-572`, toujours présent : la hauteur est ignorée et il peut chasser un visiteur une à deux fois par seconde).
- Correctif : rien d'urgent. R1 reste à traiter côté construction.

**SUM-07 [mineur] Réoccupation : les anciennes plaques ne sont pas retirées**
- Où : `SummitService.luau:1033-1036` : `old.folder:Destroy()` ne détruit pas `old.plates`, parce que les plaques sont dans `Station` et pas dans `Station/Summit`.
- Scénario : si `ValleyOccupied` est déclenché deux fois pour le même joueur sans `ValleyReleased` entre les deux, des `Pad_Summit_*` en double restent dans la station. Je n'ai pas trouvé de chemin qui le déclenche aujourd'hui.
- Correctif : appeler `clearPlates(old)` avant de détruire le dossier.

**SUM-08 [mineur] « Redescendre » ignore le point d'apparition libre**
- Où : `SummitService.luau:866-868` utilise `ValleyService.GetSpawnCFrame` brut, alors que `placeCharacter` passe par le résolveur R1 (`ValleyService.luau:269-289`).
- Scénario : si un bâtiment ancien recouvre le Spawn, le trajet « Redescendre » pose le personnage dedans.
- Correctif : exposer depuis ValleyService le point d'apparition résolu et le réutiliser ici.

**SUM-09 [mineur] Trajet : déplacement différé sans revérification**
- Où : `SummitService.luau:876-881`. `busy` est contrôlé à la demande, mais pas au moment de `PivotTo`, 0,5 s plus tard.
- Effet : si la dameuse est lancée dans cette demi-seconde, le personnage clignote, puis `GroomerService.update` le replace dans la cabine à chaque image. Rien de durable.
- Correctif : revérifier `GroomerService.IsDriving(player)` et l'état du `Humanoid` (vivant) dans le `task.delay`.

**SUM-10 [mineur] `SummitMove` : pas de contrôle de quarantaine, reconstruction complète**
- Où : `SummitService.luau:891-921`. `Buy` contrôle `IsInMaintenance`, `onMove` non. Chaque déplacement détruit et clone tous les blocs, les temporaires et les plaques (`rebuild`, `653-674`).
- Effet : pas d'argent en jeu (c'est gratuit et prévu par la spec). Le coût d'une reconstruction avec 11 modèles de l'Art n'est pas mesuré, et peut se répéter une fois toutes les 10 s par joueur.
- Correctif : refuser `Maintenance` comme pour l'achat, et mesurer `rebuild` (TC-SUM-PERF-02).

**SUM-11 [mineur] `gc` corrompu : remise à 0, donc perte des blocs**
- Où : `SummitRules.luau:191-224`, `PlayerData.luau:811-824`.
- Analyse : une valeur non entière, négative, NaN, ±inf, au-delà de 2^31 − 1 ou d'un autre type donne `gc = 0` et l'anomalie `type`. Un bloc sans « découvert » force la découverte. Un jour futur est remis à 0. Un orphelin est **gardé**. Il n'y a jamais de remboursement. Correct et prudent. Seul `SummitService` écrit `gc`, donc la corruption est improbable. Mais si elle arrive, jusqu'à 255 000 € de blocs disparaissent. La valeur brute est bien journalisée (`recordCorrections`, `PlayerDataService.luau:176-189`), ce qui permet une restauration à la main.
- Correctif : aucun. Ajouter dans `docs/QA_PLAN.md` la procédure de restauration à partir de l'anomalie `sanitized`.

**SUM-12 [mineur, Art et design] Le portillon fermé se contourne**
- Où : `Config/Summit.luau:244, 253-254` (portillon de 8 studs de large sur un sentier de 15 ; chaîne à 3 studs, alors qu'un saut standard monte à environ 7 studs).
- Effet : on peut passer à côté ou sauter par-dessus. Il n'y a **aucun gain**, puisque la découverte exige `trailOpen` côté serveur, mais le portillon « fermé » ne bloque pas.
- Correctif : élargir le portillon à la largeur du sentier, ou poser une barrière invisible tant qu'il est fermé (Art pour le modèle, Lead pour la collision).

**SUM-13 [mineur] Sprint (DEC-061)**
- Où : `MovementService.luau:55-84`, `Network.luau:457-461`.
- Analyse : `SprintSet` ne transporte qu'un booléen. Le serveur ne lit aucune vitesse et décide 20, 28 ou 40. Le spam est borné à 6 messages d'un coup puis 4 par s, et `WalkSpeed` n'est écrit que s'il change (au plus 4 réplications par s). Un client modifié peut de toute façon changer sa `WalkSpeed` localement, car le personnage est simulé par le client ; c'est une limite Roblox connue et écrite dans l'en-tête du service. **Aucun gain d'argent ni d'XP n'en dépend.** Les changements de `Sit` ne déclenchent pas `Refresh`, mais le client renvoie son intention quand son contexte change (`MovementController.luau:96-107`).
- Correctif : aucun.

**MET_Debug hors Studio (point 4) : inactif d'après la lecture du code, pas encore vérifié sur un serveur publié.**
- `DebugService.luau:1899-1902` : la BindableFunction n'est pas créée hors Studio.
- `Net.luau:248` : `DebugDispatch` vérifie Studio par `assert`.
- `SummitService.luau:1122-1124` : toutes les fonctions `*ForDebug` passent par `studioOnly()`.
- `DayCycleService.luau:92-94` : `SetOffsetForDebug` refuse hors Studio.
- `EconomyService.luau:223` : un débit `Debug` hors Studio est refusé et compté.
- `Types/Network` ne contient aucune Remote de débogage.
- À vérifier sur le serveur publié : TC-SUM-MP-07.

## 4. Multijoueur : cas risqués pour un test à 4-6 joueurs (serveur publié)

Le test à 2 joueurs du 2026-12-07 a validé des vallées et des sauvegardes séparées. Avant le test publié, je recommande de rejouer ces cas **en local** : Studio, onglet Test, « Clients and Servers », 4 joueurs.

| # | Cas | Risque | Gravité |
|---|---|---|---|
| MP-1 | Un ami visite la vallée et le sommet d'un voisin, appuie sur ses plaques et essaie « Y aller » | Le serveur doit refuser (`TooFar`, ou trajet vers **son propre** sommet). Il faut vérifier que l'interface ne propose pas la plaque d'un autre. | à vérifier |
| MP-2 | Le propriétaire achète un bloc ou déplace le chalet pendant qu'un ami est dedans | Éjection (SUM-06), chute, personnage coincé | mineur |
| MP-3 | Le propriétaire déplace un bâtiment sur un emplacement où se tient un ami (R1) | L'ami est poussé 1 à 2 fois par seconde, la hauteur est ignorée | mineur |
| MP-4 | Joueur au sommet, ou ami sur le sommet d'un voisin | Plus aucun visiteur affiché (SUM-02) | important |
| MP-5 | Un ami part pendant qu'un autre se trouve dans son chalet ou sur ses plaques | La station est vidée (blocs et plaques détruits) et le relief reste. Il faut vérifier qu'aucun personnage ne tombe sous le terrain. | à vérifier |
| MP-6 | Un nouveau joueur reprend une vallée libérée | Il faut vérifier qu'il ne reste ni portillon, ni jalons, ni plaques `Summit` de l'ancien occupant (`onReleased`, `1069-1076`) | à vérifier |
| MP-7 | Cinématique de l'un pendant que les autres jouent | La cinématique est locale. Son personnage, figé localement, peut être poussé par les autres. | mineur |
| MP-8 | Léa et visiteurs : 6 simulations de visiteurs sur un serveur | Coût serveur, et bande passante de `VisitorState` vers les visiteurs d'une autre vallée : à mesurer (fréquence d'images du serveur, F9 « Server Stats ») | à mesurer |
| MP-9 | Cycle jour / nuit partagé | Une seule horloge (attributs du Workspace). Le décalage de débogage n'existe qu'en Studio. Effet attendu : même heure pour tous. | sain |
| MP-10 | Fermeture du serveur avec 6 profils (`BindToClose`) | Budget `UpdateAsync` et délai de 30 s : vérifier dans le journal que les 6 profils sont sauvegardés | à vérifier |
| MP-11 | Publication alors que d'anciens serveurs tournent | Kick « schéma plus récent » (SUM-04) | important (procédure) |
| MP-12 | Démarrage du serveur au premier arrivant | Pic du relief (SUM-01) ; apparition « Sommet » repliée au front de neige pendant le relief | important (mesure) |

## 5. Cas de test (Studio, store `_DEV`, profil de test)

Préambule, dans la barre de commande en contexte serveur pendant le Play : `local D = game:GetService("ServerScriptService").MET_Debug`. Réserve : `DebugDispatch` ne fait pas passer les arguments par la sérialisation réseau. NaN et inf arrivent donc tels quels, ce qui est le cas le plus dur pour le validateur.

**TC-SUM-01 Requêtes forgées.** Préconditions : `D:Invoke("Credit", 50000000)`, puis `D:Invoke("SummitDiscover")`. Pour chacune des requêtes suivantes, noter `dispatchError` et vérifier `before == after` (solde) :
- `D:Invoke("SummitBuy", 0/0, 1)`
- `D:Invoke("SummitBuy", math.huge, 1)`
- `D:Invoke("SummitBuy", 1.5, 1)`
- `D:Invoke("SummitBuy", "1", 1)`
- `D:Invoke("SummitBuy", 1, 3)`
- `D:Invoke("SummitTravel", "up")`
- `D:Invoke("SummitTravel", string.rep("U", 100000))`
- `D:Invoke("SummitMove", 0/0)`

Attendu : `invalid` partout, et `gc` inchangé (`D:Invoke("Summit")`). Puis `D:Invoke("SpawnChoose", "Summit")` sans le rez : `Locked`.

**TC-SUM-02 Double achat.** Même préparation. Placer le personnage à 5 studs de la plaque `Summit_Found_A` (marcher, ou `PivotTo` dans la barre de commande du Play). Exécuter sur une seule ligne : `D:Invoke("SummitBuy",1,1); D:Invoke("SummitBuy",1,1)`, puis `PadBuy("Summit_Found_A")` par `Net.DebugDispatch`. Attendu : un seul débit de 300 000 c ; réponses `ok`, puis `Owned`, puis `Owned` ; `count = 1`.

**TC-SUM-03 Fonds insuffisants.** Avec un solde égal au prix moins 1 : attendu `Funds`, `gc` inchangé, solde inchangé.

**TC-SUM-04 Portée.** À 11 studs de la plaque, l'achat est accepté. À 13 studs, la réponse est `TooFar` (`D:Invoke("Summit")` donne la position, `cairnDistance` sert de repère).

**TC-SUM-05 Découverte.** Faire `D:Invoke("SummitReset")`, puis `D:Invoke("SummitTrail","on")`. Se tenir à 16 studs de la pierre pendant 3 s : pas de découverte. Se rapprocher à 14 studs : découverte en 1 s au plus, et le journal affiche `[Summit] … découvre`. Ensuite, sentier fermé (`"off"`) et `PivotTo` sur la pierre : pas de découverte. Le cas « tricheur », avec le sentier ouvert et un `PivotTo`, donne une découverte : c'est attendu et accepté (SUM-05).

**TC-SUM-06 Sauvegarde.** Faire `D:Invoke("SummitBlocks", 11, 2)`, quitter, puis revenir. Attendu : 11 blocs sur le site B, `discovered`, aucune correction dans le journal. Relancer `Summit.spec` et `SaveV8.spec`, et noter la taille imprimée au pire cas.

**TC-SUM-07 Soirée.** Faire `D:Invoke("SummitBlocks", 9)`. Hors du salon : `TooFar`. Dans le salon : `ok` et +3 de réputation. Deuxième essai le même jour : `Owned`.

**TC-SUM-PERF-01 Relief.** Démarrer le Play avec l'horodatage activé dans la sortie, et noter l'écart entre le premier message serveur et `[Summit] Relief du sommet modelé…`. Sur la place de test publiée : F9, puis MicroProfiler serveur pendant les 10 premières secondes, et relever la durée de l'image la plus longue. Seuil proposé : aucune image serveur au-delà de 100 ms. Au-delà, appliquer SUM-01 (b).

**TC-SUM-PERF-02 Reconstruction.** Faire `D:Invoke("SummitBlocks", 11)`, puis `SummitMove` vers l'autre site : noter la durée (MicroProfiler) et le nombre d'Instances créées.

**TC-SUM-MP-03 Visiteurs vus du sommet (SUM-02).** Station ouverte, avec des visiteurs. Faire « Y aller » puis regarder la station. Attendu après correction : figurants visibles. Attendu aujourd'hui : ils disparaissent au bout de 3 s.

**TC-SUM-MP-07 Debug inactif hors Studio.** Sur le serveur publié de la place de test : F9, barre de commande serveur, `print(game:GetService("ServerScriptService"):FindFirstChild("MET_Debug"))`. Attendu : `nil`, et pas de ligne `[Debug] Studio : outil de playtest prêt` dans le journal serveur.

## Vérifications réellement exécutées (Git Bash, racine du dépôt, 2026-12-07)
```
$ git rev-parse --short HEAD
99799a5
$ py -I <scratchpad>/relief.py      (miroir Python de SummitGeometry.ReliefOps, Config/Summit de 99799a5)
h0=63.0 m: 96 ops, ~0.75 M voxels par vallée, x6 = 4.52 M ; plus grosses: PlateauAir 410k, RampFill2 91k, PlateauFill 66k, RampFill3 19k
h0=80.0 m: 96 ops, ~0.71 M voxels par vallée, x6 = 4.25 M
```
Aucun runtime Luau en dehors de Studio (`luau` et `lune` absents du PATH). Rien n'a été exécuté dans Studio. Le chiffre de 15 451 octets vient du Lead : je ne l'ai pas réexécuté.
