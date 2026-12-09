# Plan — Vrais personnages Roblox R15 (DEC-115) — 2026-12-10

Auteur : lead-luau-developer. Statut du code du lot 1 (visiteurs) : **généré** (stylua et rojo build passés) ; rien n'est vérifié en jeu.

## 1. Ce que dit la décision

DEC-115 : tout personnage visible devient un vrai personnage Roblox **R15**. Ça concerne Steve jeune et âgé, Marcel, Lina, les visiteurs, les employés et les figurants des cinématiques.
- Le rig est standard. L'apparence passe par une `HumanoidDescription` ou par des pièces de corps de Roblox.
- Les animations sont faites dans Blender.
- Aucun vêtement ajouté (DEC-100).
- La performance PS5 doit être mesurée.

Cette décision remplace ART_BIBLE §9 et le lot P7. PoseRig devient un repli.

## 2. Inventaire des personnages

Légende des priorités : 1 = lot en cours, 2 à 5 = lots suivants (§5).

| Personnage | Où dans le code | Aujourd'hui | Remplacement R15 | Animations nécessaires | Prio. |
|---|---|---|---|---|---|
| **Visiteurs** (15 visibles au plus, 10 en qualité basse) | `client/Controllers/VisitorController` | Modèles P9 en MeshParts soudées, par archétype (`Characters.VisitorModels`). Jambes tournées par les soudures, bras de salut ajouté, blocs en secours | Copie locale d'un gabarit R15 (`Characters/R15Rig`) : AnimationController + Animator, pool par apparence, skis soudés aux pieds hors de l'avatar | Idle, Walk, Queue (piétinement, mains frottées), Wave, Sit (télésiège, skis pendants), Ski (chasse-neige et parallèle), virages G/D, perche (téléski), gorgée au café, assis en terrasse | **1 (fait, généré)** |
| Inspecteur du Guide des Neiges | VisitorController (`Characters.Inspector`) | Modèle P9 recoloré, ou repli : manteau et carnet | Un visiteur R15 au torse bleu nuit avec un carnet. Un gabarit propre plus tard | Comme les visiteurs, plus « prend des notes » | 1 (repli fait) |
| Élèves et moniteurs de l'école de ski | `client/Controllers/SchoolController` (`V1Look.ChildModel` / `InstructorModel`) | P9 ou 2 pièces | `R15Rig` ; enfants en échelle de taille réduite (gabarits « enfant ») | Chasse-neige, chute et relevé, moniteur qui montre, file d'enfants | 2 |
| Voyageurs du train (4 au plus) | `client/Controllers/VillageLifeController` (`buildWalker`) | Bloc corps + tête en boule | `R15Rig` | Walk, valise ou sac (accessoire hors vêtement, à valider), Idle | 2 |
| Léa au guichet | `server/Services/CounterService` (`Characters.StaffModels.Tickets`) | Modèle de l'Art posé par le serveur (répliqué) | Copie R15 **locale** sur chaque client (le serveur ne publie que la place), comme les visiteurs | Idle derrière le comptoir, Serve (tend un forfait), salut au joueur, essuie la neige du comptoir (§4 du début) | 3 |
| Personnel des compétences (lot 2 de l'arbre) | `server/Services/SkillVisualService` + `StaffOutfits` (casque, masque, bonnet en Accessory) | Figurants P9 à pied, recolorés, répliqués | Même passage en copie locale R15. Couvre-chefs : à trancher (§6, point 2) | Gestes de métier : dameur, pisteur, loueur | 3 |
| Lina dans la dameuse | `shared/Config/GroomerFx.LinaModel` (`MET_Char_Lina_Seated_A`) | Modèle assis d'un bloc | Rig R15 assis dans la cabine | Conduite (mains au volant), regard, salut | 4 |
| Steve jeune et âgé, enfant à la perche | `client/Cinematic/HeritageScene` (`MET_Char_Emile*_R15*`, `ChildPerche_R15`) | **Déjà R15** (import du 2026-12-09), posés par PoseRig ou animés | Garder. Animations Blender à la place des poses | Serrer le boulon (clé de Steve), assis sur le banc avec la respiration, tirer le levier, enfant qui monte à la perche | 4 (DEC-114 : priorité aux animations de Steve, déjà en cours ailleurs) |
| Avatar du joueur dans les cinématiques | `Cinematic/Props.AvatarCopy` | Copie du vrai personnage (déjà R15 ou R6 selon le joueur) | Garder (c'est le vrai avatar) | Serrer le boulon (plan 5), marcher | — |
| Émile (ouverture), Marcel (ouverture, carnet) | `Cinematic/OpeningScene`, `NotebookScene` (`Props.Mannequin("Emile"/"Marcel")`) | Modèles d'un bloc (`MET_Char_Emile_A`, `MET_Char_Marcel_A`) ou mannequin de Parts | Rigs R15 (Steve âgé existe déjà ; Marcel R15 à faire par l'Art ou par HumanoidDescription) | Tendre la lettre, dénouer le cordon, marcher dans la neige | 5 |
| Skieurs figurants des cinématiques (ouverture, village) | `OpeningScene`, `VillageScene` (`Props.Mannequin("Skier")`) | Modèle P9 ou mannequin de Parts | `R15Rig` (même module que les visiteurs) | Ski, Idle | 5 |
| Compagnons, chiens de l'attelage | `CompanionController` | Animaux animés | Hors DEC-115 : ce ne sont pas des personnages humains | — | — |

## 3. Bonnes pratiques Roblox (documentation officielle relue le 2026-12-10)

Pages lues dans le dépôt officiel `Roblox/creator-docs` (branche main), récupéré le 2026-12-10 :

- **Améliorer les performances, section « Humanoids »** (`performance-optimization/improve.md`) :
  - un `Humanoid` « a un coût de calcul important » ;
  - pour des PNJ qui bougent, « implémenter votre propre contrôleur de mouvement et utiliser un `AnimationController` » ;
  - « jouer les animations des PNJ sur le client » : un `Animator` créé localement n'est pas répliqué, et on peut n'animer que les PNJ proches ;
  - **réutiliser les PNJ par pool** plutôt que les détruire et les recréer ;
  - n'en faire apparaître que près des joueurs ;
  - éviter de changer la hiérarchie, la taille ou les propriétés d'un avatar déjà créé (sinon reconstruction des FastClusters) ;
  - attacher les pièces en plus (nos skis) **hors** du modèle de l'avatar ;
  - écrire `Motor6D.Transform` plutôt que `C0`/`C1` pour une animation faite par le code ;
  - repères à suivre dans le MicroProfiler : `stepAnimation`, `stepHumanoid`, `updateInvalidatedFastClusters` (plus de 4 ms = signal d'alerte).
- **Animator** (`reference/engine/classes/Animator.yaml`) :
  - `PreferLodEnabled` (vrai par défaut) : le moteur peut réduire la fréquence d'animation des personnages simulés à distance selon la distance, la place à l'écran et le budget d'image ;
  - `EvaluationThrottled` indique qu'une image a été sautée ;
  - réglage global : `Workspace.ClientAnimatorThrottlingMode` (`Workspace.yaml`).
  - Pour nos PNJ **locaux**, la doc ne dit pas si ce limiteur s'applique. On ne compte donc pas dessus : notre propre seuil de distance et notre plafond s'appliquent de toute façon. Mesure à faire par la QA.
- **AnimationController** (`AnimationController.yaml`) : il anime un modèle « à la place d'un Humanoid ». Les animations se chargent par `Animator:LoadAnimation` (la méthode du contrôleur est dépréciée).
- **Players** (`Players.yaml`) : `CreateHumanoidModelFromDescriptionAsync` remplace `CreateHumanoidModelFromDescription`, dépréciée. Le code prend la nouvelle méthode et garde l'ancienne en repli.
- **Animation** (`animation/index.md`, `animation/using.md`) :
  - les rigs R15 standard peuvent utiliser les animations de la bibliothèque de Roblox, que ce soit un joueur ou un PNJ ;
  - les animations par défaut sont celles du script `Animate`. La doc donne leurs **emplacements**, pas leurs identifiants : le code lit donc les identifiants dans le script `Animate` du personnage du joueur au lieu de les recopier.
- **Apparence** (`characters/appearance.md`) : `HumanoidDescription`, et `ApplyDescription` pour un Humanoid existant.
- **Rigging et skinning** (`art/modeling/rigging.md`) et **exigences d'export** (`art/modeling/export-requirements.md`) : rigs faits dans Blender, à suivre par l'Art.
- **SLIM** (`workspace/streaming/slim.md`) : `EnableSLIMAvatars` concerne les avatars **des joueurs**. `Model.LevelOfDetail = SLIM` vise les modèles du monde ; son effet sur des PNJ animés n'est pas documenté. Piste à tester plus tard, sans compter dessus.

## 4. Budget de performance PS5 (proposition, à mesurer par la QA)

| Poste | Valeur proposée | Où c'est réglé |
|---|---|---|
| Visiteurs R15 visibles | 15 au plus (10 en qualité basse), inchangé | `Economy.Visitors.MaxVisible`, VisitorController |
| Visiteurs animés en même temps | **12** au plus, les plus prioritaires (file, location, café, puis piste) | `CharacterRigs.MaxAnimated` |
| Distance d'animation | **140 studs** de la caméra ; au-delà, pose figée ; au-delà de `VisitorMotion.HideStuds`, rangé hors du Workspace | `CharacterRigs.AnimateStuds` |
| Coût d'un rig | 15 pièces de corps + racine, sans Humanoid, sans collision, requête, contact ni ombre ; racine ancrée seulement | `Characters/R15Rig` |
| Pool | Un pool par apparence (8 gabarits), jamais détruit pendant la partie ; un figurant rangé a `Parent = nil` | VisitorController (`artPools`) |
| Gabarits | Construits une fois par le serveur, répliqués une fois (8 modèles) | `Services/CharacterRigService` |
| Recoloration | Aucune par visiteur (couleurs cuites dans le gabarit) ; seulement l'inspecteur, rare | `CharacterRigs.Appearances` |
| Total des personnages R15 par client (cible des lots 1 à 5) | 30 au plus, dont 20 animés au plus | À tenir lot par lot |
| Mesure exigée | MicroProfiler sur PS5 ou console de dev : `stepAnimation` < 1 ms et aucun `updateInvalidatedFastClusters` > 1 ms avec 15 visiteurs devant la file | QA |

## 5. Lots

1. **Visiteurs** (ce lot, statut généré).
   - Réglage `VisitorRigs = "R15"`, repli automatique sur l'ancien système si aucun gabarit n'existe.
   - Clips par défaut de Roblox (Idle, Walk, Sit, Wave), en attendant ceux de Blender.
2. École de ski et voyageurs du train : même module `R15Rig`, gabarits « enfant ».
3. Léa et le personnel : passer en copies locales R15. Le serveur ne publie que les places, ce qui supprime la réplication des modèles.
4. Lina dans la dameuse ; animations Blender de Steve (DEC-114).
5. Figurants et Marcel des cinématiques (ouverture, carnet, village).
6. **Animations Blender** de l'Art : à mesure qu'elles sont publiées, leurs identifiants vont dans `Config/CharacterRigs.Clips`, sans changer le code.
   - Ordre conseillé : Ski, Queue, Sit (télésiège), Walk dans la neige, Wave, Serve.

## 6. Points à trancher (créateur, via le Studio Director)

1. **Sans vêtements (DEC-100)**, les visiteurs sont des corps R15 colorés : veste = torse et bras, pantalon = jambes, tête de la couleur de la peau. Le rendu reste simple. Deux questions :
   - accepter ce rendu pour l'instant ?
   - ou autoriser des Shirt / Pants **faits par nous** ? C'est une exception à DEC-100.
2. **Couvre-chefs** : casque, bonnet et masque (StaffOutfits, en Accessory) comptent-ils comme des vêtements ? Les modèles P9 en avaient.
3. **Pièces de corps** : les identifiants de pièces gratuites du catalogue restent à 0, donc pièces par défaut de Roblox. L'Art ou le créateur doit choisir les pièces, sans copier d'autres jeux.
4. **Modèles P9** des visiteurs (déjà importés) : ils ne servent plus qu'en repli (réglage `"Legacy"`).
5. **Animations par défaut** : elles sont lues dans le script `Animate` du joueur. Un joueur qui a un pack d'animations le verra copié sur les visiteurs, jusqu'à l'arrivée des clips Blender.

## 7. Fichiers du lot 1

- `src/shared/Config/CharacterRigs.luau` (réglage, apparences, clips, budget)
- `src/shared/Utilities/R15Rules.luau` (règles pures) et `tests/unit/CharacterRigs.spec.luau`
- `src/server/Services/CharacterRigService.luau` (gabarits)
- `src/client/Characters/R15Rig.luau` (copies locales, animations)
- `src/client/Controllers/VisitorController.luau` (branchement derrière le réglage)
