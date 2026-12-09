# Revue de sécurité : boules de neige, motoneige du joueur, animaux, sac et annonces

QA Engineer, 2026-12-09 · Pour : Studio Director · Branche `prototype-d3` (HEAD `ca52ef2`) · Skills : `roblox-security-review`, `relecture-code-ia`, `qa-testing-workflow`, `roblox-performance-review`.
Procédure de Play associée : `tests/manual/BOULES_MOTONEIGE_2_JOUEURS.md` (non exécutée).

## Périmètre et statut des preuves

Fichiers lus **en entier** : `SnowballService`, `SnowballController`, `Config/Snowball`, `Utilities/SnowballRules`, `Types/Gadget`, `SnowmobileService`, `SnowmobileController`, `Config/Snowmobile`, `Utilities/SnowmobileRules`, `Types/Ride`, `WildlifeController`, `Config/Wildlife`, `Utilities/WildlifeRules`, `UI/ServerBanner`, `UI/ServerBannerRules`. Lus en partie : `UI/GadgetBag` (en-tête, entrées, intentions, démarrage), `UI/Refonte` (branchement), `Net`, `Types/Network` (7 Remotes), `GroomerService` (`SetStartGuard`), `DebugService` (5 commandes motoneige, `Skis`, `Players`), `SettingsService.SnowballHits`, `MovementService` (en-tête), `ValleyService.ToWorld`, specs `Snowball`, `Snowmobile`.

- **Aucun Play, aucun test exécuté par le QA.** Aucune trace d'exécution de `Snowball.spec`, `Snowmobile.spec` ou `Wildlife.spec` dans `docs/reports/` ni dans les messages de commit : statut maximal de ces lots : **généré**.
- Les constats ci-dessous viennent de la lecture du code et de recherches (`grep`) dont la commande est citée. Les effets marqués « hypothèse » sont à confirmer par la procédure de Play.

## Synthèse

| Gravité | Nombre | Points |
|---|---|---|
| Critique | 0 | Aucun chemin vers l'argent, l'XP ou la réputation. Aucune Remote sans débit ni schéma. Aucune téléportation horizontale. |
| Majeur | 5 | M1 lancer refusé en mouvement ; M2 égalité en course non branchée ; M3 passager impossible (aucun appelant de `SetRideStats`) ; M4 zones sans boules à moitié actives ; M5 téléportation verticale à l'appel de la motoneige |
| Mineur | 14 | m1 à m14 |

**Voie B (DEC-097 point 14) : conforme dans le code relu.** Commande : `grep -n "Credit\|Award\|AddXp\|Grant\|Reputation\|\.Data\.\|Cents\|Money\|Xp"` sur les deux services, les deux contrôleurs et `WildlifeController` : **aucune occurrence**. Services requis : `GroomerService`, `MovementService`, `PlayerDataService` (présence du profil), `ProgressService.GetLevel` (lecture seule, `ProgressService.luau:280-283`), `ValleyService`, `SettingsService.SnowballHits` (lecture seule). La zone de conduite exclut le sommet, où l'on peut acheter (`Snowmobile.spec` « pas le sommet ni au-delà », non exécuté).

**Remotes : conformes au catalogue.** Les 7 Remotes passent par `Net` (débit par joueur, puis validation sous `pcall`, refus silencieux comptés). Schémas exacts : `SnowballRules.IsThrowRequest` (2 Vector3 finis, au plus 1e6, direction ≥ 0,5), `IsBusyFlags` (entier 0..15), `SnowmobileRules.IsValidDrive` (2 nombres finis dans -1..1), `IsValidBoard` (entier de 1 à 2^53), `validateNoArgs`. `SnowballFlight` est `UnreliableRemoteEvent` ToClient, avec un puits côté serveur (`Net.luau:127-136`). Aucun `InvokeClient`.

**Téléportation horizontale et vitesse : conformes.** Un pas avance d'au plus `HardMaxSpeed × MaxStepSeconds` = 80 × 0,25 = **20 studs** (`SnowmobileRules.luau:241`, `:303-306`), sur l'horloge du serveur. Une intention ne tient que 0,5 s. La position est bornée à la zone de SA vallée (`InArea`) et au terrain. La vitesse est bornée à `HardMaxSpeed` (`:264`). Le serveur ne lit jamais de position du client. Avatar ancré, posé par le serveur.

**Fuites au départ en pleine balade : pas de fuite trouvée dans les tables du service.** `PlayerRemoving` appelle `finish`. `finish` fait descendre le passager, coupe les connexions du cavalier (`releaseRider`, `:373-376`), détruit le modèle (`:468`) et vide `stats`, `racing`, `overrides`, `lastRides` et `friends` (`:909-923`). Côté client, la copie lissée est détruite quand l'étiquette disparaît (`SnowmobileController.luau:447-451`). Boules : `forget` vide les 4 tables (`SnowballService.luau:309-317`). Reste m13 (connexions sur l'objet Player).

**Animaux (coût et sommeil) : aucun défaut trouvé à la lecture.** Une boucle à 4 Hz sur 48 entrées (8 emplacements × 6 vallées), sans travail par image. Un rayon seulement à la pose (nouvel essai 1 s plus tard si le terrain n'est pas diffusé). « Endormi » (caméra et personnage au-delà de 90 studs) : toutes les pistes sont arrêtées (`WildlifeController.luau:270-273`). Hystérésis 80 / 90 et 320 / 380. Pistes détruites au retrait (`:254-263`). Copies ancrées, sans collision ni requête, scripts retirés. Démarré dans son propre thread (`Lifecycle.luau:5`), la boucle `while true` ne bloque donc pas les autres contrôleurs. Seule réserve : coût de rendu à mesurer sur PS5, avec 8 animaux d'une vallée posés à la fois (hypothèse, non mesuré).

**Sac et annonces (client) : affichage et intentions seulement.** Aucun envoi réseau direct : `use(slot)` et `assign(id, slot)` sont des rappels que le Lead branchera. `UseSlot` borne la place (`GadgetBag.luau:704-708`). `ServerBannerRules.Valid` borne le nom (40 octets), l'objet (60) et le numéro (entier ≥ 1). `AutoLocalize` est coupé sur le nom. Le lancer et le sac sont gardés par l'état « écran plein » (`Refonte.luau:318-335`, relu 4 fois par seconde, `:1024-1029`). Restent m10 et m11.

---

## Constats majeurs

### M1 — Lancer refusé en silence quand le lanceur se déplace vite (skis, motoneige)
- **Fichiers** : `src/server/Services/SnowballService.luau:225` (`OriginOk(origin, root.Position, Snowball.OriginMaxOffset)`), `src/shared/Config/Snowball.luau:40` (`OriginMaxOffset = 6`) ; `src/client/Controllers/SnowballController.luau:167` (origine = position locale du personnage).
- **Problème** : la tolérance est fixe : 6 studs. À ski (jusqu'à 80 studs/s, `MovementService.luau:25`), la position du personnage vue par le serveur suit celle du client avec un retard (réplication plus interpolation, environ 0,1 s : 8 studs). Sur la motoneige, le client pose son propre avatar sur une copie **lissée** qui suit la pose du serveur avec retard (`SnowmobileController.luau:223-249`). Le serveur, lui, a déjà avancé (jusqu'à 75 studs/s).
- **Scénario** : un joueur descend une piste et appuie sur R1. La plupart des boules sont refusées « Origin » sans rien afficher : l'objet paraît cassé. Hypothèse, à mesurer : TC-SNB-10.
- **Correctif proposé (Lead)** :
  - à pied ou à ski : tolérance = `OriginMaxOffset + min(root.AssemblyLinearVelocity.Magnitude, 90) × OriginLagSeconds`, avec `OriginLagSeconds = 0.3` dans la Config ;
  - sur la motoneige (racine ancrée, vitesse nulle) : lire la vitesse de la balade (`SnowmobileService.IsRiding`, plus une fonction `GetSpeed`) ;
  - ou bien interdire le lancer en motoneige (choix de design) : ajouter `SnowmobileController.IsRiding()` à la porte de R1 et un état serveur.

### M2 — Égalité en course : aucun branchement, impossible à tester
- **Fichiers** : `SnowballService.luau:338-340` (`SetRaceRunning`), `SnowmobileService.luau:759-769` (`SetRacing`).
- **Preuve** : `grep -rn "SetRacing\|SetRaceRunning" src` ne trouve que les définitions. `ls src/server/Services | grep -i race` ne renvoie rien. Il n'y a pas non plus de commande `MET_Debug` pour simuler une course.
- **Problème** : deux règles sont écrites dans le code, mais rien ne les déclenche :
  - critère §16.5.6 « lancer refusé pendant une course pour tous les joueurs » ;
  - voie B « en course, la vitesse est réglée ».
  Les règles pures sont testées (`Snowmobile.spec` « voie B », non exécuté), mais pas leur effet en jeu.
- **Correctif proposé (Lead)** :
  - brancher les deux appels dans le futur `RaceService` (lot G7), en même temps que les drapeaux ;
  - ajouter `MET_Debug "RaceSim" <on> [cible]` (Studio), qui appelle `SnowballService.SetRaceRunning` et `SnowmobileService.SetRacing` ;
  - ne pas allumer `Snowballs` ni `Snowmobile` avant, si une course chronométrée existe au lancement.

### M3 — Passager, Grimpe et bonus +25 % inactifs ; passager impossible à tester en Play
- **Fichiers** :
  - `SnowmobileService.luau:746-756` (`SetRideStats`, aucun appelant) ;
  - `SnowmobileRules.luau:128-130` (`Effective(nil, …)` = vitesse de base, `passenger = false`, `climb = false`) ;
  - `SnowmobileService.luau:694-696` (`Board` renvoie toujours `"Locked"`) ;
  - `DebugService.luau:1803-1858` (5 commandes : `Snowmobile`, `SnowmobileOn`, `SnowmobileStart`, `SnowmobileDrive`, `SnowmobileExit`, mais ni `Board` ni réglage des données de glisse).
- **Preuve** : `grep -rn "SetRideStats" src` ne trouve que la définition et des commentaires.
- **Problème** :
  - drapeau allumé aujourd'hui, la motoneige Divine roule à la vitesse de base, sans Passager ni Grimpe (DEC-097 point 15 non tenu) ;
  - la procédure « passager » ne peut pas se faire ;
  - la décision « l'appelant vérifie la possession » n'a pas encore d'appelant.
- **Correctif proposé (Lead)** :
  - `MET_Debug "SnowmobileStats" <bonus> <"Passenger,Climb"> [cible]` (Studio), qui appelle `SetRideStats` ;
  - `MET_Debug "SnowmobileBoard" <conducteur> [cible]` par `Net.DebugDispatch` ;
  - écrire l'appel de `SetRideStats` par le service de la collection à l'équipement et à la connexion, avant d'allumer le drapeau.

### M4 — Zones sans boules : 4 des 7 zones de la spécification ne marchent pas
- **Fichiers** :
  - `SnowballService.luau:25-32` (l'en-tête le reconnaît : « aucun n'est étiqueté à ce jour ») ;
  - `:319-323` et `:359-367` (volumes `MET_NoSnowball`) ;
  - `:172-181` (`MET_StoryCharacter`) ;
  - `SnowballController.luau:131-140` (`SetBusy("Dialogue")`).
- **Preuve** : `grep -rn "NoSnowTag\|StoryCharacterTag\|MET_NoSnowball\|MET_StoryCharacter" src`, hors Config, service et types, ne trouve qu'un commentaire. `grep -rn '"Dialogue"' src/client | grep -i busy` ne trouve que la déclaration du type.
- **Problème** : les intérieurs et comptoirs, les files des remontées et les dialogues ne protègent personne. Les personnages de l'histoire reçoivent `World` au lieu de `Melt`. Trois critères du §16.5.6 seraient donc en échec à l'allumage : zones, personnages, dialogues. Seules les zones course (non branchée, M2), construction, cinématique, écran plein et dameuse sont actives.
- **Correctif proposé** :
  - Lead : étiqueter les volumes au moment où les services construisent ces lieux (comptoirs, files, intérieurs des chalets) et étiqueter les modèles d'Émile, Marcel et Léa ;
  - ui-ux : appeler `SetBusy("Dialogue", true/false)` à l'ouverture et à la fermeture des répliques (MarcelLine, dialogues d'histoire) ;
  - puis rejouer TC-SNB-11.

### M5 — « Prendre la motoneige » peut téléporter verticalement (toit, saut, rocher)
- **Fichier** : `SnowmobileService.luau:604-623` (contrôles de départ), `:659-668` (avatar posé sur le siège).
- **Problème** : le serveur vérifie la zone, le terrain sous le point d'apparition et l'absence d'obstacle **horizontal**. Il ne vérifie ni l'écart de hauteur entre le personnage et le sol (`root.Y - ground.Y`), ni si le personnage tombe, ni s'il est assis.
- **Scénario** : en plein saut depuis une barre rocheuse, ou debout sur un toit ou un rocher à 40 studs, le joueur appuie sur Rond. L'avatar est posé aussitôt sur la motoneige au sol, 40 studs plus bas : c'est une téléportation, contraire à « jamais de téléportation » (en-tête du service, ligne 15). L'intérêt pour tricher est faible (on reste dans SA vallée, rien ne rapporte), mais la règle est enfreinte et peut servir à sortir d'un lieu fermé. Hypothèse : TC-MOTO-05.
- **Correctif proposé (Lead)** : refuser `"Busy"` dans les cas suivants :
  - `humanoid.FloorMaterial == Enum.Material.Air` ;
  - `humanoid.Sit` ou `humanoid.SeatPart ~= nil` ;
  - `math.abs(root.Position.Y - HipHeight - ground.Y) > Snowmobile.SummonMaxDrop` (proposé : 6 studs, dans la Config).
  Appliquer la même borne verticale à `Board` (aujourd'hui une distance 3D de 14 studs, qui tolère 14 studs de chute).

---

## Constats mineurs

| # | Fichier:ligne | Problème et scénario | Correctif proposé |
|---|---|---|---|
| m1 | `SnowballService.luau:107-115`, `:144-164`, `:275-280` | **Toucher puis se cacher.** Les états déclarés par le client rendent le lanceur intouchable, et le débit de `SnowballBusy` (4 par s) permet de faire `Busy(0)`, tirer, puis `Busy(8)` dans la même image. Un joueur réglé sur « Personne » tire aussi sur les autres sans pouvoir être touché. Les victimes restent protégées par leur propre réglage (défaut « Amis seulement »). | Serveur : un lanceur reste touchable `ExposedSeconds` (3 s) après son dernier tir, quels que soient ses états déclarés. Question de design au Studio Director : faut-il la réciprocité (« Personne » empêche aussi de toucher les autres) ? |
| m2 | `SnowballService.luau:283-297` | Les amitiés ne sont lues qu'une fois, à l'arrivée. Un échec de `IsFriendsWith` n'est jamais retenté, et une amitié créée pendant la partie n'est pas vue. Deux amis peuvent rester intouchables entre eux toute la session. | Faire comme `SnowmobileService.areFriends` : cache par paire, nouvel essai à la demande (hors du chemin d'un tir : `task.spawn` à la première touche refusée). |
| m3 | `SnowballService.luau:338-340` | `SetRaceRunning` est un compteur. Une course terminée par une erreur, sans l'appel `false`, coupe les boules de tout le serveur jusqu'à son redémarrage. | Un ensemble indexé par identifiant de course (`SetRaceRunning(raceId, active)`), vidé à la fin de chaque course. |
| m4 | `SnowmobileService.luau:175-203`, `Config/Snowmobile.luau:99-100` | Deux rayons seulement, sur les flancs (±1,6 stud), à 2,5 studs du sol. Un poteau ou un lampadaire au milieu passe entre les deux. Un banc, une barrière ou un muret de moins de 2,5 studs n'est pas vu. La motoneige les traverse (visuel). | Ajouter un rayon central et un rayon bas (0,8 stud). Ou un `Workspace:Blockcast` de la largeur du véhicule (API à vérifier par le Lead). |
| m5 | `SnowmobileRules.luau:259-271`, `:283-295` | La pente est mesurée sur 6 studs devant ; le pas suivant est accepté sans comparer les hauteurs de départ et d'arrivée. Lors d'un ralentissement du serveur (pas de 20 studs), on peut franchir une marche trop raide qui commence au-delà de 6 studs. | Refuser aussi le pas si `(heightAt(nextPos) - heightAt(pos)) / distance > ClimbLimit` (arrêt « Climb »). Ajouter le cas aux tests (pas de 0,25 s). |
| m6 | `SnowmobileController.luau:315-333` | Une même touche (Rond / H) fait monter derrière un ami tout proche **avant** de sortir sa propre motoneige. Un joueur qui voulait la sienne devient passager. Il a bien appuyé lui-même, mais le choix est ambigu. | ui-ux : invite distincte « Monter derrière <nom> », visible seulement si `boardTarget ~= 0`. Sinon, priorité à sa propre motoneige quand `SnowmobileReady`. |
| m7 | `SnowmobileService.luau:319-323` | Le conducteur ne peut pas fermer sa place : n'importe quel ami proche peut monter sans son accord. Pour le faire descendre, il doit lui-même descendre. | Réglage ou touche « Place ouverte » côté conducteur (attribut serveur), lu par `Board`. Décision de design. |
| m8 | `SnowmobileService.luau:160-171`, `:187-190`, `:277-294` | À chaque Heartbeat et pour chaque balade : un nouveau `RaycastParams`, une liste de tous les personnages, environ 9 lancers de rayon (pente 2, arrivée 1, pose 3, obstacles 2 + 1). Avec 6 balades, cela fait environ 54 rayons par image sur le serveur. Hypothèse : coût faible, **non mesuré**. | Créer `RaycastParams` une fois par balade, rafraîchir la liste à `CharacterAdded` ; mesurer avec `rbx-perf-profiling` (6 motoneiges) et noter le résultat dans `docs/reports/perf-*`. |
| m9 | `SnowballRules.luau:94`, `SnowballController.luau:155` | Le client attend exactement `interval` (1 s) entre deux tirs. Avec la gigue du réseau, le serveur peut mesurer 0,97 s et refuser « Cooldown » en silence. Un joueur qui martèle R1 perd des boules au hasard. | Client : attendre `interval + 0.08` (sans toucher au serveur, le critère « au plus 11 en 10 s » reste vrai). |
| m10 | `GadgetBag.luau:1043` | `GuiService:GetPropertyChangedSignal("ReducedMotionEnabled")` est appelé **sans** `pcall`, alors que tous les autres modules lisent cette propriété sous `pcall`, et que `CinematicController.luau:9` dit « À VÉRIFIER ». Si la propriété n'existe pas, `GadgetBag.Init` lève une erreur au milieu de `Refonte.Init` (`:931`), et le reste de l'interface n'est pas initialisé. API non vérifiée par le QA. | ui-ux : `pcall(function() … end)` comme dans `WildlifeController.luau:423-425`. |
| m11 | `GadgetBag.luau:13-14`, `Refonte.luau:936-943`, `InputActions.luau:605`, `:614` | En motoneige, L2 sert à freiner et R2 à accélérer. Une fois les touches du sac liées par le Lead, freiner déplie le sac, et freiner en accélérant (L2 + R2) utiliserait la 5e place. `isHidden` ne tient pas compte de la balade. | Ajouter `SnowmobileController.IsRiding()` (et la dameuse) à `isHidden`. Lier les touches du sac dans un contexte que le contexte `Snowmobile` (Sink) recouvre. Ajouter un test de conflit à `Snowmobile.spec`. |
| m12 | `SnowballService.luau:13`, `:346-348` | L'en-tête annonce des refus « comptés (GetRefusals, MET_Debug) », mais aucune commande `MET_Debug` ne lit `GetRefusals`. Le code ne contient donc pas ce que l'en-tête affirme (skill relecture-code-ia §2). Conséquence : M1 et M4 ne peuvent se mesurer qu'indirectement. | Lead : `MET_Debug "Snowballs" [cible]`, qui renvoie `GetRefusals()`, `ThrowBlock(cible)`, l'attribut `SnowballsOn` et le lanceur tenu. Ajouter aussi une dérogation Studio `SnowballsOn`, comme `SnowmobileOn`, pour éviter de modifier `Features` pendant un Play. |
| m13 | `SnowballService.luau:301`, `SnowmobileService.luau:880` | Connexions sur l'objet `Player` (`GetAttributeChangedSignal`) jamais coupées. Si le place ne détruit pas les objets Player au départ (`Workspace.PlayerCharacterDestroyBehavior`, réglage du place non vérifié), chaque départ garde le Player en mémoire. Même schéma ailleurs dans le projet. | Garder la connexion dans une table et la couper dans `forget` / `PlayerRemoving`. Vérifier le réglage du place (Studio Director, lecture seule). |
| m14 | `SnowballService.luau:184-208`, `:246-248` ; `InputActions.luau:84-86`, `SnowmobileController.luau:11` | (a) La touche est décidée **au tir**, sur les positions du moment : une cible qui s'écarte « reçoit » quand même la boule à son ancienne place, et une pièce invisible avec `CanQuery` arrête la boule en l'air. Hypothèse à observer en Play. (b) Les commentaires disent encore « L2 » pour l'appel de la motoneige, alors que la touche est Rond (DEC-097 point 24, `InputActions.luau:285`). | (a) Noter en Play ; si c'est gênant, filtrer les pièces sans `CanCollide` qui ne sont pas des avatars. (b) Corriger les deux commentaires. |

## Points vérifiés sans défaut

- `GroomerService.SetStartGuard` : il est posé dans `SnowmobileService.Init` (`:886-890`) et lu au départ de la dameuse (`GroomerService.luau:555`). Dans l'autre sens, `StartRide` et `Board` refusent `"Busy"` si `GroomerService.IsDriving`. Il n'y a pas de require croisé.
- Commandes `MET_Debug` de la motoneige : `DebugService` n'existe qu'en Studio (en-tête, `:3`). En plus, `SetDebugOverride` et `DebugDrive` vérifient `IS_STUDIO` (`SnowmobileService.luau:809`, `:820`). `DebugDrive` passe par la vraie Remote (débit et schéma compris), dure au plus 120 s, et ses arguments sont validés.
- `areFriends` renvoie `true` en Studio (`:557-559`) : c'est voulu, pour les joueurs de test. Le refus d'un non-ami ne peut donc se tester **qu'avec de vrais comptes** sur un place de test publié.
- Réglage « Les boules de neige peuvent me toucher » :
  - défaut « Amis seulement » (`SettingsRules.luau:161`) ;
  - valeur illisible ou profil absent : « Personne » (`SettingsService.luau:86-98`) ;
  - `CanHit` ne touche jamais le lanceur lui-même ni une cible protégée (`SnowballRules.luau:178-188`).
- Plafonds de boules (`SnowballRules.CheckCadence`) : une rafale compte pour un seul tir, chaque boule compte dans les plafonds par minute, en vol et du serveur. Débit `SnowballThrow` : 3, puis 2 par seconde.
- Tests : les specs ne sont pas affaiblies à la lecture. `Snowmobile.spec` met à l'épreuve 200 pas avec des `dt` absurdes (1e6, -1, NaN) et vérifie le pas ≤ 20 studs. `Snowball.spec` couvre le critère « 100 demandes en 10 s ». Les trois specs sont inscrites dans `RunAll` (`tests/unit/RunAll.luau:40`, `:77-78`, `:106`). **Exécution non prouvée.**

## Ce qui n'a pas pu être vérifié
- Tout ce qui demande Studio : Play à 2 joueurs, ouverture du canal Remotes, mesures (M1, M5, m8, m14a), existence de `GuiService.ReducedMotionEnabled` (m10), réglage `PlayerCharacterDestroyBehavior` du place (m13).
- Le refus d'un non-ami pour la place de passager et la règle « Amis seulement » des boules : de vrais comptes sont nécessaires (Studio : `areFriends = true` pour la motoneige ; `IsFriendsWith` sans réponse utile pour les joueurs de test).
- Courses : aucun service de course n'existe (M2).
- Outils : il n'y a pas d'analyseur Luau sur la machine (`command -v luau luau-analyze lune` : rien). Selene ne fonctionne pas (CLAUDE.md). `stylua --check` signale un écart sur les 10 fichiers, très probablement les fins de ligne CRLF (`file` : « with CRLF line terminators »), sans incidence.
