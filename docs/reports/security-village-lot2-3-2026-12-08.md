# Revue sécurité, correction et performance : village de montagne, lots 2 et 3 (avant fusion)

- Date : 2026-12-08. Auteur : qa-engineer. Skills : roblox-security-review, roblox-performance-review, qa-testing-workflow.
- Objet : branche `worktree-agent-ab23b188041b8568f`, commits 0fdc945 (correctifs du lot 1), c99e462 et 265ea70 (interface), 325b79b (lot 2), 7cc01f7 (lot 3), 72eefc5 (alignement). `git diff 0fdc945..HEAD` : 33 fichiers, +4 328 / −92.
- Spec : `docs/design/VILLAGE.md` v1.1 (§5.3, §6, §10, §11) ; `docs/ui/VILLAGE_UI.md`.
- Statut : **revue de code et contrôles locaux seulement**. Studio non ouvert (test multijoueur du créateur), tests Luau non exécutés. « Conforme à la lecture » = rien trouvé, pas prouvé.

## Verdict
**Aucun bloquant, aucune faille d'argent.** 3 points à corriger avant de montrer le village au créateur (tous côté client, visuels mais durables jusqu'à la reconnexion), 5 mineurs. Les correctifs du lot 1 sont présents. Fusion possible ; A1 à A3 dans la foulée, puis les cas Play ci-dessous.

## Contrôles réellement exécutés
| Contrôle | Commande | Résultat |
|---|---|---|
| Emprises | `py -I -X utf8 tools/studio/check_village_footprints.py` | `OK : aucun chevauchement, ..., chemin des voyageurs, enseignes, quai de la gare` |
| Économie | `py -I -X utf8 tools/validation/economy_village_sim.py` | `TOUS LES CONTRÔLES PASSENT (28/28)` |
| Format | `git show HEAD:<f> \| stylua --check --stdin-filepath <f> -` sur les 27 fichiers Luau du diff | 27 × OK |
| Cycles de `require` | script Python (scratchpad) sur `src/` | aucun cycle touchant Village, Beauty, Cinematic, PadGuide, StationMenu (faux positifs seulement : homonymes Types/Refonte et UI/Refonte) |
| Envois réseau du client | grep `FireServer\|send(` dans VillageLifeController, VillageScene, VillageController, VillageText | aucun |

## Correctifs du lot 1 (0fdc945) : présents à la lecture
A1 (`VillageService.luau:743-752` : MarkDirty, attribut, XP, puis visuel sous `pcall`), A2 (`VillageRules.luau:384-402`, test adapté), M1 (retour arrière sur la valeur courante), M2 (`:784-789`), M3 (sortie de secours), M5 (train en cache, recalcul sur `VillageState`), M6 (`GetEnv` en cache, vidé au départ), M7 (`ejectFromLamps`), M8 (une seule constante), M9 (`:858`), M10 (`CanResetProfile`). M4 accepté. A3 : noms, icônes et effets des plaques faits (PadGuide, Icons, VillageText). **À prouver en Studio** (TC-VIL-SEC-01 à 11 du rapport du lot 1, toujours non exécutés).

## À corriger avant de montrer le village au créateur (lead-luau-developer)

**A1. « Le village renaît » : après la cinématique, les volets fermés du dernier bâtiment réapparaissent.**
`src/client/Cinematic/VillageScene.luau:137-154` (`setHidden`), appelé avec `false` à chaque image à partir de `LastBuilt` (`:584`), puis deux fois à la fin (`finish` `:657` et `cleanup` `:660`, tous deux appelés par `SequencePlayer.Stop`, `SequencePlayer.luau:457-461`). Le 1er appel rend la valeur sauvée et l'efface ; les suivants trouvent `savedModifier[part] == nil` et posent `LocalTransparencyModifier = 0`. Les pièces que VillageLifeController avait cachées à 1 (`ShuttersClosed` après l'ouverture, `setShutters`, `:365-372`) redeviennent visibles par-dessus les volets ouverts, jusqu'à la reconnexion. Invisible en greybox, visible avec les modèles de l'Art.
Correctif : dans `setHidden(parts, false)`, ne toucher que les pièces présentes dans `savedModifier` (`if before ~= nil then ... end`). Cas : TC-L23-09.

**A2. Après « Déplacer », le village perd ses lumières et ses fumées.**
`src/client/Controllers/VillageLifeController.luau:267-341`. Le budget (24 lumières, 8 émetteurs par vallée) n'est rendu que par `cullTick`, une fois par seconde. `VillageMove` reconstruit **toutes** les étapes (`VillageService.luau:810` → `rebuild` `:600-618`) ; les nouvelles étapes posent leurs effets 0,1 s après (`setupPlate`, `:782-789`, `base = 0.1` hors achat récent), alors que les effets détruits comptent encore : les ajouts sont refusés, et `done[model]` empêche tout nouvel essai. Même chose après `VillageBuyAll` / `VillageReset` (Studio). Les maisons ne sont pas reconstruites (attribut inchangé) et gardent leurs lumières.
Correctif : rendre le budget à la destruction (`effect.inst.Destroying` ou `AncestryChanged` → décrément et retrait), ou, dans `addLight` / `addSmoke`, purger les effets morts avant de refuser. Cas : TC-L23-08.

**A3. Si la préparation d'une cinématique du village échoue après les masquages, les plaques restent invisibles et le vrai train reste caché.**
`VillageScene.luau:244-246` (plaques masquées), `:286-290` et `:496` (`SetTrainHidden(index, true)`), `:423-429` (dernier bâtiment masqué, enseignes coupées) sont faits **dans `Build`**. Si une ligne suivante lève une erreur (`BuildTrainCopy`, `Props.Mannequin`, ou `ShotRules.Build` juste après dans `SequencePlayer.Begin`, `SequencePlayer.luau:328-338`), `runSequence` appelle `SequencePlayer.Abort` (`CinematicController.luau:802-808`), qui ne connaît pas la scène : rien n'est rendu. Conséquence : les 3 plaques d'achat restent invisibles (localement) et le train de la vallée ne repasse plus, jusqu'à la reconnexion. Probabilité faible, effet sévère (le joueur ne voit plus où acheter).
Correctif (au choix) : (a) dans `VillageScene.Build`, entourer `buildOpen` / `buildComplete` d'un `pcall` qui défait masquages et train avant de relancer l'erreur ; (b) dans `SequencePlayer.Begin`, si une erreur survient après `sceneModule.Build`, appeler `pcall(scene.cleanup)` avant de la relancer (protège aussi SummitScene). Cas : TC-L23-04.

## Mineurs
| # | Fichier:ligne | Constat | Correctif proposé |
|---|---|---|---|
| M1 | VillageController.luau:270, :298 | À la connexion d'un joueur qui a la gare, `VillageState` passe de nil à `vg` après la liaison du train : `watchForce` + `train.vg = 0` → « arrivée spéciale » fausse, puis train caché jusqu'au passage suivant (≤ 90 s). Vu par lui et par les clients déjà présents. | Ignorer la 1re valeur lue (drapeau `vgKnown`) : l'arrivée spéciale n'est permise que si un `vg` numérique avait déjà été lu. |
| M2 | VillageLifeController.luau:552-599, :665-697, :843-901 | Budget de lumières « premier arrivé, premier servi » : 12 maisons + 8 lampadaires + sapin + Mamie Jo = 22 lumières possibles, plus chaque repère `Lights_*` des 14 bâtiments « chauds » (souvent plusieurs par modèle de l'Art). Le plafond de 24 est respecté, mais les derniers servis (selon l'ordre d'achat ou de réplication) restent sans lumière, différemment d'une session à l'autre. Les `PointLight` éventuellement déjà présents dans les modèles de l'Art ne sont pas comptés. | Une lumière par étape au plus (1er repère `Lights_`, les autres en néon), ou des quotas (étapes 12, lampadaires 4, maisons 6, sapin 1, Mamie 1). Compter les lumières des modèles de l'Art (TC-L23-07). |
| M3 | VillageService.luau:634-636, :753-756 | Verrou de 12 s fixe, même avec cinématiques « courtes » (4 s) ou « désactivées » : les plaques apparaissent tout de suite mais un achat dans les 12 s répond « Patiente une seconde… ». Pas une faille : le verrou est un confort (une reconnexion l'efface, `:877`), il ne protège aucun argent. Il ne bloque que l'achat et le déplacement du village. | Accepté. Facultatif : la plaque affiche « Bientôt » pendant le verrou (attribut d'heure de fin publié). |
| M4 | BeautyRules.luau:145-162, BeautyService.luau:149 | La beauté du village (+25 au plus) **s'ajoute** à la beauté de la station au lieu d'être un 4e lieu moyenné (§5.3 dit « nouveau lieu ») : jusqu'à +3 de satisfaction par le terme Beauté, plus +4 direct, et elle peut valider plus tôt les objectifs de beauté (`checkObjectives`). Bornes respectées (lieu ≤ PlaceCap, station ≤ 100, terme ≤ BeautyMax, NaN ignoré), aucun argent par seconde (D11). | Faire confirmer l'interprétation par game-economy-designer (non chiffrée dans la simulation). |
| M5 | VillageLifeController.luau:79, :834-837 | Au 25e achat, la fumée du dernier bâtiment démarre à +2,6 s (`later(2)`) alors que la cinématique commence à +1,9 s (`COMPLETE_DELAY`) et cache le bâtiment jusqu'à `LastBuilt` : fumée au-dessus d'un emplacement vide. | `COMPLETE_DELAY` ≥ `AppearSeconds + 2.5`, ou VillageScene coupe les `ParticleEmitter` du conteneur pendant le masquage. |

Proposition de confort de test (lead-luau-developer) : ajouter `beauty` et `satisfaction` de `VillageRules.Effects(vg)` à `VillageService.GetDebugState` (`D:Invoke("Village")`).

## Points demandés : conformes à la lecture (à prouver en Studio)
1. **Verrou « Busy »** : serveur seul (`os.clock()`), posé à l'ouverture (`open`, aussi par `VillageOpen` en Studio) et au 25e achat ; vérifié dans `buy` **avant** `CheckBuy` et dans `onMove` après les contrôles d'identité ; effacé au départ ou à la libération de la vallée. Aucune Remote ne le lève. Il ne touche que les plaques du village et `VillageMove`. Refus lisibles : `Strings.Village.Errors.Busy`, `Strings.Errors.Busy`.
2. **Beauté et satisfaction** : `SetVillageBeauty` poussé au chargement, à l'achat et par `setVg` (recalcul seulement si la valeur change, `pcall`), dépendance inversée (pas de cycle). Satisfaction : Rink1, Bandstand, Rink2, Igloo2 = +4, ajoutée dans le plafond 0..100 (`VisitorRules.luau:197`), NaN et négatif → 0. Aucun revenu par seconde : la seule boucle serveur ajoutée reste `checkUnlock` (1 / s). Tests : `Village.spec` l. 608-622, 650, 769-771 (non exécutés).
3. **Effets vivants et train (client)** : aucun réseau ; `Heartbeat` des voyageurs seulement s'il y en a ; train sans recherche ni décodage par image ; contrôle de coupure 1 / s ; lumières sans ombre, portée 14, coupées à 300 studs ; fumée 4 / s, coupée à 600 ; voyageurs ≤ 4 par vallée, coupés à 400, détruits en fin de trajet ; chemins mis en cache par vallée et gare. Nettoyage : départ ou changement de vallée → le serveur détruit le dossier et rendort les maisons → effets locaux détruits, budget rendu à la seconde suivante (voir A2 pour la reconstruction immédiate).
4. **Cinématiques** : `Stop` appelle `finish`, `cleanup`, `Props.ClearAll`, rend la caméra (CFrame de jeu, angle de vue) ; passage (fondu noir) traité ; village non chargé → `error` dans `Build` → version désactivée (sifflet + réplique de Marcel) ; vrai train rendu par `restore` ; bulle de Léa facultative (abandon après 180 s, rien si Léa absente). Le joueur qui quitte : rien côté serveur à libérer à part le verrou (effacé).
5. **Interface** : l'onglet Village n'a que « Montrer » et « Déplacer » (aucun `PadBuy`) ; `VillageUi.Move` = intention seule, contrôle local par `CheckMove`, 10 s de délai client (= débit serveur), main rendue après 4 s sans réponse. Onglet caché tant que le village est fermé.
6. **Régressions** : CinematicController (ajouts : `sceneFor`, valeurs de débogage, repli désactivé limité aux genres Village, `SecondsSinceLastEnded`) ; SequencePlayer (groupe de textes « Village », `playCue` accepte un `rbxassetid://` et ignore l'identifiant vide, `PlayCue` exporté) ; StationMenu (onglet ajouté, sauté tant qu'il est caché) ; PadGuide (le retour anticipé sur `blocked` est conservé, `Focus` ne s'ajoute qu'après lui ; le guidage du Réveil est inchangé quand aucun `Focus` n'est actif).

## Cas à passer en Play au jalon (dans cet ordre)
Place de test seulement, store `_DEV`, jamais pendant le test du créateur. Serveur : `local D = game:GetService("ServerScriptService").MET_Debug`. Client : `local C = game.Players.LocalPlayer.PlayerScripts.Client.Controllers`. Lumières d'une vallée : `local n=0 for _,d in workspace.MET_Map.Valleys.Valley_1:GetDescendants() do if d:IsA("PointLight") or d:IsA("SpotLight") then n+=1 end end print(n)` (même chose avec `ParticleEmitter`).

| Ordre | ID | Étapes | Attendu |
|---|---|---|---|
| 0 | — | `D:Invoke("StoreName")` ; `D:Invoke("Credit", 100000000)` | nom suffixé `_DEV` ; solde crédité |
| 1 | TC-L23-01 | Place `test.project.json` : `require(game.ServerStorage.UnitTests.RunAll)()` | tout passe (dont `Village.spec` et `SaveV8.spec`) |
| 2 | TC-L23-02 | `D:Invoke("VillageReset")` ; `D:Invoke("VillageOpen")` ; pendant la cinématique (réglage « Complètes ») regarder ; dans les 12 s `D:Invoke("VillageBuy", 1)` ; noter `D:Invoke("Cents")` avant / après ; après 12 s, `D:Invoke("VillageBuy", 1)` | cinématique 8 s, 3 plaques cachées puis lueur verte, copie du train sans arrêt, vrai train caché puis rendu ; 1er achat refusé `Busy`, solde inchangé ; 2e accepté |
| 3 | TC-L23-03 | Refaire 2 en passant la cinématique à 2 s ; puis réglage « Courtes », puis « Désactivées » | caméra et angle de vue de jeu rendus, commandes rendues, plaques visibles, train visible (`require(C.VillageController).GetTrainDebug(1)`) ; courte 4 s + réplique de Marcel en bas ; désactivée : sifflet + réplique, aucune caméra |
| 4 | TC-L23-04 | (après A3) Client : `game.Players.LocalPlayer:SetAttribute("MET_DebugCinematic", "VillageOpen")` avec le modèle de train de l'Art retiré de `ReplicatedStorage.MET_Assets.Village` puis remis ; forcer une erreur (ex. renommer `MET_Assets` pendant le chargement) | en cas d'échec : version désactivée, plaques visibles, train visible |
| 5 | TC-L23-05 | Lire `StationBeauty`, `BeautyVillage` ; `D:Invoke("VillageBuyAll", 25)` ; relire | `BeautyVillage = 25`, `StationBeauty = min(100, avant + 25)` ; aucun crédit périodique dans la sortie |
| 6 | TC-L23-06 | `D:Invoke("VillageReset")`, `D:Invoke("VillageOpen")`, attendre 12 s, `D:Invoke("VillageBuy", n)` pour n = 1 à 5, puis 12 (sapin) et 22 (éclairage) après `D:Invoke("VillageBuyAll", 21)` | dans les 10 s : enseigne, volets puis fenêtres chaudes (+1 s), fumée (+2 s) ; lampadaires allumés un par un ; guirlande de bas en haut puis étoile |
| 7 | TC-L23-07 | `D:Invoke("VillageBuyAll", 25)` ; client : `require(C.VillageLifeController).GetDebug()` ; script de comptage sur `Valley_<i>` (greybox puis Art) | ≤ 24 lumières et ≤ 8 émetteurs par vallée (lumières de l'Art comprises) ; noter quels bâtiments n'en ont pas (M2) |
| 8 | TC-L23-08 | Village complet : compter lumières et émetteurs ; `D:Invoke("VillageMove", 1, 2)` ; attendre 2 s ; recompter ; un 2e client debout dans l'emprise B | même nombre qu'avant (échoue avant A2) ; avatar sorti ; aucun débit |
| 9 | TC-L23-09 | `D:Invoke("VillageReset")`, `D:Invoke("VillageBuyAll", 24)`, `D:Invoke("VillageBuy", 25)` (Art importé) ; dans les 12 s `D:Invoke("VillageMove", 1, 2)` | cinématique « Le village renaît » ≈ 1,9 s après ; dernier bâtiment monte ou descend ; à la fin : **aucun volet fermé visible** (A1), enseignes allumées, luminosité normale, train visible ; déplacement refusé `Busy` |
| 10 | TC-L23-10 | `D:Invoke("VillageBuyAll", 1)` puis `D:Invoke("VillageBuy", 2)` (gare) ; observer 2 passages ; puis se reconnecter | arrivée spéciale tout de suite, arrêt 12 s, ≤ 4 voyageurs jusqu'à la porte ; à la reconnexion, pas d'arrivée spéciale (échoue avant M1) |
| 11 | TC-L23-11 | Léa embauchée ; refaire 2 | bulle de Léa ≥ 20 s après la fin, 5 s, seulement en moment calme |
| 12 | TC-L23-12 | Ma station : onglet Village avant / après `VillageOpen` ; « Montrer » ; « Déplacer » deux fois en 10 s | onglet caché puis visible ; guidage vers la plaque la moins chère ; 2e pression « Un instant » sans envoi ; aucun bouton d'achat |
| 13 | TC-L23-13 | Clients et serveur, 2 joueurs : le 2e visite le village du 1er, appuie sur une plaque ; le 1er achète la 25e ; puis le 2e quitte | refus sans débit ; cinématique chez le propriétaire seul ; effets visibles chez les deux ; au départ, effets et lumières de son village retirés en ≤ 1 s, maisons endormies |
| 14 | TC-L23-14 | `D:Invoke("VillageOpen")` puis quitter avant 12 s et revenir | pas de verrou, cinématique non rejouée, plaques présentes |
| 15 | TC-L23-15 | MicroProfiler client, 6 villages complets (`VillageBuyAll` sur 6 profils) ; mesure PS5 (§11) | `Heartbeat` train + voyageurs sans pic ; 60 i/s sur la place, sinon repli du §10 |
| 16 | TC-VIL-SEC-01 à 11 | Cas du rapport du lot 1 | voir `security-village-lot1-2026-12-08.md` |

## Propositions de modification (hors de ma zone)
- lead-luau-developer : A1, A2, A3, M1, M2, M5 ; `beauty` et `satisfaction` dans `GetDebugState`.
- game-economy-designer : M4 (beauté du village ajoutée à la station plutôt que moyennée).
- ui-ux : facultatif, M3 (état « Bientôt » d'une plaque pendant le verrou).
