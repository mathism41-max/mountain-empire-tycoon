# Fiche d'import : animations R15 de base (DEC-115, DEC-117), 2026-12-10

Auteur : art-blender-artist. Statut de chaque clip : **généré, exporté** (Blender 5.3 headless puis `rojo build`, relecture FK du `.model.json`). **Rien n'est publié ni importé** : la publication Open Cloud (type Animation, un envoi par `.rbxm`) et le remplissage de `Clips` dans `src/shared/Config/CharacterRigs.luau` sont faits par le Studio Director.

Chaîne : la même que Run_R15 et EmileYoung_TightenBolt (`docs/reports/anim-r15-pipeline-2026-12-10.md`) : rig `tools/blender/r15_rig.py`, outils `tools/blender/r15_anim.py`, clips `tools/blender/anim_r15_basics.py`, export `tools/blender/export_r15_animation.py`. Add-on RBXMonkey non utilisé (ni OAuth, ni plugin).

## 1. Clips à publier

| Clé `Clips` | Fichier à envoyer | KeyframeSequence | Durée | Boucle | Priorité (fichier) | Keyframes | `.rbxm` | Aperçu |
|---|---|---|---|---|---|---|---|---|
| Ski | `assets/animations/r15/Ski_R15.rbxm` | Ski_R15 | 2,000 s (60 images) | oui | Movement | 61 | 28 039 o | `preview/Ski_R15.mp4`, `_planche.png` |
| Queue | `assets/animations/r15/Queue_R15.rbxm` | Queue_R15 | 3,000 s (90 images) | oui | Idle | 91 | 29 887 o | `preview/Queue_R15.mp4`, `_planche.png` |
| Idle | `assets/animations/r15/Idle_R15.rbxm` | Idle_R15 | 4,000 s (120 images) | oui | Idle | 121 | 55 324 o | `preview/Idle_R15.mp4`, `_planche.png` |
| Walk | `assets/animations/r15/Walk_R15.rbxm` | Walk_R15 | 0,867 s (26 images) | oui | Movement | 27 | 11 062 o | `preview/Walk_R15.mp4` (3 boucles), `_planche.png` |
| Wave | `assets/animations/r15/Wave_R15.rbxm` | Wave_R15 | 2,000 s (60 images) | **non** | Action | 61 | 29 125 o | `preview/Wave_R15.mp4`, `_planche.png` |
| Sit | `assets/animations/r15/Sit_R15.rbxm` | Sit_R15 | 4,000 s (120 images) | oui | Idle | 121 | 27 232 o | `preview/Sit_R15.mp4`, `_planche.png` |

### Gestes des personnages nommés (point 5, pour les cinématiques et le début ; pas de clé dans `Clips`)

| Geste | Fichier à envoyer | KeyframeSequence | Durée | Boucle | Priorité | Keyframes | `.rbxm` | Aperçu |
|---|---|---|---|---|---|---|---|---|
| Marcel montre une direction | `assets/animations/r15/Marcel_Point.rbxm` | Marcel_Point | 2,400 s (72 images) | non | Action | 73 | 34 640 o | `preview/Marcel_Point.mp4`, `_planche.png` |
| Marcel tend un coffre | `assets/animations/r15/Marcel_OfferChest.rbxm` | Marcel_OfferChest | 3,000 s (90 images) | non | Action | 91 | 28 353 o | `preview/Marcel_OfferChest.mp4`, `_planche.png` |
| Marcel applaudit | `assets/animations/r15/Marcel_Clap.rbxm` | Marcel_Clap | 0,667 s (20 images) | oui | Action | 21 | 4 389 o | `preview/Marcel_Clap.mp4`, `_planche.png` |
| Steve se penche puis regarde la ligne | `assets/animations/r15/EmileYoung_LeanRiseLookLine.rbxm` | EmileYoung_LeanRiseLookLine | 4,000 s (120 images) | non | Action | 121 | 53 678 o | `preview/EmileYoung_LeanRiseLookLine.mp4`, `_planche.png` |

Asset IDs : à noter ici après l'envoi (colonne à ajouter par le Studio Director).

## 2. Description des clips

- **Ski** : position de glisse sur place, pieds fixes, parallèles, écartés de 1,1 stud (les skis du jeu sont sous les pieds). Genoux fléchis (bassin 0,34 stud plus bas), buste penché d'environ 30°, tête relevée qui regarde loin devant, mains devant à hauteur de taille, coudes dehors (tenue des bâtons). Mouvement : balancement latéral des hanches (± 0,11 stud, période 2 s) avec prise de carres des deux pieds (± 6°), petit pompage des genoux (2 par boucle), contre-rotation des épaules, petit planter de bâton alterné. Bâtons et skis seulement dans l'aperçu. Relecture : `LEG_IK` et `ARM_IK` écart 0,000 stud ; `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00000`.
- **Queue** : piétinement dans la file, sur place. Il a froid : mains jointes devant le ventre qui se frottent (montée et descente alternées), il tape des pieds quatre fois (gauche, droite, gauche, droite : pied levé de 0,24 stud, poids qui passe sur l'autre jambe, petit tassement à chaque appui), en regardant ses pieds ; puis il relève la tête et regarde l'avant de la file (tête tournée de 22°) avant de revenir. Relecture : `ARM_IK` écart 0,058 stud (bras presque tendus, voulu), `CHECK fk_reread_max_err=0.00006 studs loop_gap_first_last=0.00002`.
- **Idle** : attente debout au style des autres : respiration (deux par boucle), transfert du poids d'une jambe à l'autre (hanches ± 0,06 stud, bassin qui bascule, épaules en contre), bras relâchés un peu écartés du corps qui suivent, coudes légèrement pliés, pointes des pieds ouvertes de 6° ; regard à droite (18°) puis un peu à gauche, et retour. Relecture : `CHECK fk_reread_max_err=0.00002 studs loop_gap_first_last=0.00001`.
- **Walk** : marche sur place au style de la course (lisible, un peu rebondie) : contact du talon (pointe relevée de 15°), pied à plat, déroulé (talon levé, pointe à −35°), genou qui passe en avant ; hanches hautes au milieu de l'appui et basses aux contacts (± 0,06 stud), poids qui passe d'un pied à l'autre, bassin et épaules en contre-rotation (7° / −11°), bras opposés aux jambes (± 24°, coude plus plié devant), tête stable. Cheville de +1,0 à −1,0 stud pendant l'appui (58 % du cycle) : **vitesse au sol 3,98 studs/s** à vitesse 1. Relecture : `LEG_IK` écart 0,000 ; `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00000`.
- **Wave** : salut de la main droite, joué une fois : petite anticipation (épaule qui recule, 0,12 s), le bras monte par le côté (arc), coude dehors et avant-bras vertical près de la tête à 0,42 s, 2,5 allers-retours de l'avant-bras (± 0,36 stud) jusqu'à 1,5 s, buste et tête tournés vers le salut, puis le bras redescend par le côté ; finit exactement à la pose de repos (enchaînement propre avec Idle). Toutes les articulations sont écrites (jambes au repos) : à jouer à l'arrêt. Relecture : `ARM_IK` 0,000 ; `CHECK fk_reread_max_err=0.00003 studs`, première et dernière image identiques (0,00001).
- **Sit** : assis (banc ou télésiège), sans translation du bassin (comme l'assise Roblox) : cuisses à l'horizontale (85°), tibias qui pendent et se balancent un peu, décalés entre les deux jambes (± 7°), pieds qui suivent ; buste légèrement en arrière qui respire ; mains posées sur le haut des cuisses, près du ventre ; regard à droite (20°, tête un peu relevée) puis à gauche (−12°). Repères : articulation de la hanche à 2,0 studs au-dessus du sol de référence du personnage debout, dessous des cuisses à ≈ 1,5 stud, pieds à ≈ 0,85 stud ; aperçu avec un banc dont l'assise est à 1,5 stud. Relecture : `ARM_IK` 0,000 ; `CHECK fk_reread_max_err=0.00041 studs loop_gap_first_last=0.00002`.
- **Marcel_Point** : Marcel montre « là-bas » du bras droit : petite anticipation (bras et épaule qui reculent), le bras monte par l'avant en léger arc, tendu à 0,5 s, tenu jusqu'à 1,85 s, puis retour au repos (dernière image = repos). Direction montrée, repère du personnage : environ 25° à droite de l'avant (−Z) et 10° au-dessus de l'horizontale (bras 14°, buste tourné de 11°) ; tête qui suit le geste. **Orienter Marcel pour que sa cible soit à ~25° sur sa droite.** Relecture : `ARM_IK` 0,000 ; `CHECK fk_reread_max_err=0.00004 studs`.
- **Marcel_OfferChest** : Marcel tend un coffre à deux mains : il le prend contre lui (mains de part et d'autre, 0 à 0,5 s), le tend vers l'avant en s'inclinant un peu et en baissant la tête (jusqu'à 1,05 s, léger dépassement), le tient tendu de 1,2 à 2,4 s (petite respiration), puis ramène les mains au repos (le coffre est donné ; dernière image = repos). Pour garder le coffre tendu : figer à **TimePosition 1,8 s** (`AdjustSpeed(0)`). Mains à 1,05 stud de l'axe, soit un coffre de **1,6 stud de large** (aperçu : 1,6 × 1,1 × 1,1 stud) ; tenue : poignets à ~1,3 stud devant le buste, ~3,0 studs du sol. Le coffre lui-même est à souder par le code (entre les deux mains, ou à la main droite). Relecture : `ARM_IK` 0,000 ; `CHECK fk_reread_max_err=0.00007 studs`.
- **Marcel_Clap** : applaudissements en boucle, deux claquements par boucle (3 par seconde), mains à hauteur de poitrine, 1,25 stud devant ; impact franc (les mains se touchent aux images 1 et 11 : écart mesuré −0,07 stud entre les blocs, donc contact), petit rebond du corps et hochement de tête à chaque claquement. Pour applaudir N fois : jouer N/2 boucles puis `Stop(0.2)`. Relecture : `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00000`.
- **EmileYoung_LeanRiseLookLine** (identifiant « EmileYoung » gardé, DEC-112 ; utilisable aussi par Steve âgé, même rig) : petite anticipation (il se grandit), il se penche (hanches en arrière et plus bas, buste plié d'environ 50°, bras qui pendent vers les genoux, il regarde le sol devant lui) de 0,25 à 1,1 s, tient jusqu'à 1,9 s, se relève (2,75 s) en tournant buste et tête vers le haut à droite : il regarde la ligne du téléski (environ 35° à droite de l'avant, 20° vers le haut), léger dépassement à 3,05 s, regard tenu jusqu'à 4,0 s. **Ne revient pas au repos** (écart première / dernière image 0,34, voulu) : garder la pose finale (`TimePosition` 4,0 s puis `AdjustSpeed(0)`, ou laisser le clip finir sur un plan coupé). Orienter Steve pour que la ligne soit sur sa droite. Relecture : `LEG_IK` 0,005 stud ; `CHECK fk_reread_max_err=0.00002 studs`.

## 3. Remarques pour le Lead (code, à transmettre)

- `src/client/Characters/R15Rig.luau` (l. 437-441) **impose la priorité** à la lecture : Action pour Wave, Movement pour Run, **Core pour tous les autres**. La priorité écrite dans le fichier est donc écrasée ; proposition : Movement pour Ski et Walk, Idle pour Idle, Queue et Sit (ou garder Core si c'est voulu pour la foule).
- **Walk** : `WalkClipSpeed` vaut 8 (réglé pour l'ancienne marche par défaut). Pour que les pieds ne glissent pas avec Walk_R15, le mettre à **4** (vitesse au sol mesurée 3,98 studs/s) ; un visiteur à 8 studs/s jouerait alors la marche à vitesse 2 (pas pressés) : au-delà de ~6 studs/s, mieux vaut passer à Run (`RunSpeedMin`).
- `ClipFallback.Ski = "Idle"` et `Queue = "Idle"` deviennent inutiles quand les ID sont remplis.

## 4. Constat sur Run_R15 (déjà publié)

Le pied de l'os R15 penche de 11,42° vers le bas au repos (`FOOT_REST_PITCH -11.42 deg`). `anim_r15_run.py` copie la rotation des cibles sans compenser ce repos : dans Run_R15, un pied « à plat » a la **pointe relevée de 11,4°** (mesuré : image 4, cheville et pointe à la même hauteur au lieu de 0,10 stud d'écart). Peu visible en course ; les nouveaux clips compensent (`foot_rot` dans `anim_r15_basics.py`). Corriger Run demanderait un nouvel envoi : à décider par le Studio Director, pas urgent.

## 5. Vérification dans Studio (Studio Director)

Comme pour Run : R15 « bloc » dans MET_Sandbox, `Animator:LoadAnimation`, contrôle visuel (regard vers −Z, buste penché vers l'avant, pas de membre retourné, boucle sans saut). Pour Ski : skis du jeu sous les pieds, vérifier qu'ils restent à plat (pieds fixes) et que le personnage ne s'enfonce pas (bassin abaissé, pieds au sol).

## 6. Ce qui reste

- Publication Open Cloud (type Animation, un envoi par `.rbxm`, 11 fichiers ci-dessus), remplissage de `Clips` (Idle, Walk, Sit, Ski, Wave, Queue) et des gestes nommés dans les configs des cinématiques : Studio Director et Lead.
- Vérification en jeu de chaque clip (section 5) ; réglage de `WalkClipSpeed` et des priorités (section 3).
- Run_R15 : pointe des pieds relevée de 11,4° (section 4), à refaire seulement si le créateur le remarque.
- Le relevé Studio du rig R15 (`docs/reports/anim-r15-pipeline-2026-12-10.md` §3) n'est toujours pas fait : les rotations n'en dépendent pas, seule la hauteur des hanches pourrait bouger de quelques centièmes de stud.

## Résultat de la publication (Studio Director, 2026-12-10 ~18h55 Paris)
Open Cloud, POST /assets/v1/assets, type Animation, créateur userId 12118595570. Les 10 envois sont « Approved » et actifs.

| Clip | Asset ID |
|---|---|
| Ski_R15 | 120861174343907 |
| Queue_R15 | 129782280033901 |
| Idle_R15 | 77464981577201 |
| Walk_R15 | 81640905982415 |
| Wave_R15 | 81336351163413 |
| Sit_R15 | 96784273433210 |
| Marcel_Point | 90148651370417 |
| Marcel_OfferChest | 70921049691564 |
| Marcel_Clap | 83298561386070 |
| EmileYoung_LeanRiseLookLine | 92360780603140 |

Statut : publiés ; pas encore branchés dans `CharacterRigs.Clips` ni vérifiés en jeu.

---

# Lot 2 : 5 animations validées par le créateur + correctif de Run_R15 (2026-12-10, soir)

Auteur : art-blender-artist. Statut : **généré, exporté, relu** (Blender 5.3 headless, `rojo build`, relecture FK du `.model.json`). **Rien n'est publié** : envoi Open Cloud (type Animation, un envoi par `.rbxm`) et branchement dans le code par le Studio Director et le Lead.

Même chaîne que le lot 1 : clips dans `tools/blender/anim_r15_basics.py` (section « lot du 2026-12-10 »), export `tools/blender/export_r15_animation.py`. Commandes (racine = dépôt) :
`blender --background --factory-startup --python tools/blender/anim_r15_basics.py -- <racine> <Clip> [--preview]` avec `<Clip>` = `FallGetUp`, `TBarRide`, `ColdRubHands`, `DrinkCocoa`, `TicketHandover`, puis `blender --background --factory-startup assets/blender/characters/anim_<clip>_r15.blend --python tools/blender/export_r15_animation.py -- <racine>` (`<clip>` en minuscules). Run : `tools/blender/anim_r15_run.py -- <racine> [--preview]`.

## 1. Clips à publier

| Clé proposée (`Clips`) | Fichier à envoyer | KeyframeSequence | Durée | Boucle | Priorité (fichier) | Keyframes | `.rbxm` | Aperçu |
|---|---|---|---|---|---|---|---|---|
| FallGetUp | `assets/animations/r15/Skier_FallGetUp.rbxm` | Skier_FallGetUp | 3,200 s (96 images) | non | **Action** | 97 | 45 765 o | `preview/Skier_FallGetUp.mp4`, `_planche.png` |
| TBarRide | `assets/animations/r15/TBar_Ride.rbxm` | TBar_Ride | 4,000 s (120 images) | oui | **Movement** | 121 | 67 503 o | `preview/TBar_Ride.mp4`, `_planche.png` |
| ColdRubHands | `assets/animations/r15/Cold_RubHands.rbxm` | Cold_RubHands | 3,000 s (90 images) | non | **Action** | 91 | 42 440 o | `preview/Cold_RubHands.mp4`, `_planche.png` |
| DrinkCocoa | `assets/animations/r15/Drink_Cocoa.rbxm` | Drink_Cocoa | 4,000 s (120 images) | oui | **Idle** | 121 | 65 361 o | `preview/Drink_Cocoa.mp4`, `_planche.png` |
| TicketHandover | `assets/animations/r15/Staff_TicketHandover.rbxm` | Staff_TicketHandover | 2,500 s (75 images) | non | **Action** | 76 | 42 487 o | `preview/Staff_TicketHandover.mp4`, `_planche.png` |
| Run (version 2, **à republier**) | `assets/animations/r15/Run_R15.rbxm` | Run_R15 | 0,667 s (20 images) | oui | Movement | 21 | 8 375 o | `preview/Run_R15.mp4` (3 boucles), `_planche.png` |

Aperçus : MP4 480 × 270 (Run : 640 × 360), durée du clip. Les trois gestes (Action) commencent et finissent exactement à la pose de repos : enchaînement propre avec Idle. Toutes les articulations sont écrites (jambes comprises) : à jouer personnage à l'arrêt, sauf TBar_Ride (porté par la perche).

Rappel lot 1, § 3 : `src/client/Characters/R15Rig.luau` impose la priorité à la lecture (Core pour la plupart). Pour ces clips, garder la priorité du fichier.

## 2. Description et repères pour le code

### Skier_FallGetUp (Action, une fois)
Les skis partent devant (pieds qui glissent de 0,3 stud, à plat), bras qui moulinent (0 à 0,3 s), il tombe assis en arrière dans la neige (impact à 0,47 s : bassin 1,44 stud plus bas, buste en arrière de 34°, les deux mains posées dans la neige derrière lui), petit rebond, secoue la tête (0,7 à 1,05 s), bascule en avant mains sur les genoux (1,25 à 1,62 s), se relève (debout à 2,0 s) et s'époussette le devant des cuisses deux fois (2,15 à 2,85 s), retour au repos à 3,2 s. Skis du jeu sous les pieds : ils restent parallèles et à plat tout le long. Bâtons non gérés (à cacher pendant le clip s'ils sont tenus).
- Suggestion « monde vivant » (DEC-103) : bouffée de neige (particules, 0,3 s) au bassin à **0,47 s**, poudre aux cuisses à 2,2 s et 2,45 s ; son de chute feutré à 0,47 s. Rien si « réduire les mouvements » est actif.

### TBar_Ride (Movement, boucle) : téléski, perche entre les jambes
Debout, à peine assis sur la barre (bassin reculé de 0,12 et abaissé de 0,14 stud, genoux fléchis), buste en arrière d'environ 17° contre la traction, skis parallèles et fixes (pieds à ±0,55 stud, 0,12 devant), mains sur la perche devant la poitrine (gauche plus bas, droite plus haut). Petites bosses (une franche à 2,6 s), balancement latéral, regard à gauche (24°), vers l'amont, puis à droite (16°).

Géométrie de la perche (même pièce que `MET_Lift_TBarHanger_A_Look1` : pivot = **bas de la barre**, point du câble à **5,15 studs** le long de la tige, barre en travers en X) :
- Barre sous les fesses, derrière le haut des cuisses ; tige inclinée de **36° vers l'avant** (vers l'amont), qui passe entre les jambes et ressort devant le ventre.
- Placement à faire par le code (HumanoidRootPart = repère du personnage, LookVector = amont) :
  `hanger:PivotTo(hrp.CFrame * CFrame.new(0, -1.841, 0.633) * CFrame.Angles(math.rad(-36), 0, 0))`
  (pivot 1,841 stud sous le centre du HRP et 0,633 stud derrière).
- Avec ce placement, le point du câble est à **5,33 studs au-dessus de la neige** et **2,39 studs devant** le personnage. Le câble du téléski du jeu est bien plus haut (12 à 12,3 studs aux pylônes, 8 aux gares) : avec une tige fixe de 5 studs, le skieur flotterait. La tige doit donc s'allonger (comme un vrai enrouleur de perche) : longueur = (hauteur du câble − hauteur du pivot) / cos 36°, posée par le code sur la pièce de tige, la barre restant au pivot. Barre portée : pivot à 1,16 stud au-dessus de la neige (`HeritageLiftRules.BarHeight` = 2,6 reste juste pour les perches **vides**, rangées plus haut).
- Contrôle mesuré (image 1) : la tige traverse les cuisses (0,44 stud, entre les jambes) et le bas du bassin (0,54), et effleure le bas du buste (0,05 stud) ; rien au-dessus. Voulu : c'est ce qui fait lire « entre les jambes » sur un corps en blocs.

### Cold_RubHands (Action, une fois)
Épaules qui remontent, mains jointes devant la poitrine qui se frottent (paumes l'une contre l'autre, 4 allers-retours de 0,36 à 1,45 s), puis mains en coupe devant la bouche (yeux visibles au-dessus) : il inspire (1,8 s), souffle (1,95 à 2,3 s), petit frisson (2,3 à 2,75 s), retour au repos à 3,0 s. Pieds fixes.
- Suggestion DEC-103 : petit nuage de buée (particules blanches, 0,4 s) devant les mains à **1,95 s**.

### Drink_Cocoa (Idle, boucle) : chocolat chaud à la buvette
Gobelet dans la main droite devant la poitrine, regard à gauche puis devant ; il le porte à la bouche (1,0 à 1,38 s), boit (gobelet incliné jusqu'à 52°, tête un peu en arrière, 1,38 à 2,35 s), le redescend (2,8 s), souffle d'aise (épaules qui tombent, hochement, 3,05 s), regarde à droite, boucle. Main gauche relâchée, poids qui passe d'une jambe à l'autre, pieds fixes. Le code doit arrêter Idle_R15 pendant ce clip (même priorité Idle).

**Repère du gobelet (main droite)** : `Attachment` « CupGrip » dans `RightHand`, CFrame
`CFrame.new(-0.72, 0, -0.05) * CFrame.Angles(-math.pi / 2, 0, 0)`
(mesuré dans Blender : `CFrame.new(-0.720, 0, -0.050, 1, 0, 0, 0, 0, 1, 0, -1, 0)`, identique). Le gobelet a son pivot au **centre** et son haut vers **+Y** ; le souder par `RigidConstraint` (Attachment0 = CupGrip, Attachment1 = un Attachment au centre du gobelet, CFrame identité). Gobelet de l'aperçu : diamètre 0,55, hauteur 0,65 stud, tenu par le côté (pouce en haut). Contrôles : écart gobelet / trajet prévu 0,000 stud ; à 2,0 s le bord côté visage est sur les lèvres (0,59 devant le centre de la tête, face à 0,60 ; 0,25 sous le centre), contact de 0,024 stud au plus.
- Suggestion DEC-103 : vapeur légère au-dessus du gobelet (2 ou 3 particules lentes) quand il est devant la poitrine.

### Staff_TicketHandover (Action, une fois) : guichetier
Derrière le bureau du guichet (2,75 studs de haut, `CounterService`) : la main gauche prend l'argent du client au-dessus du bureau (0,48 à 0,6 s), le dépose sur la caisse à sa gauche (0,88 à 0,98 s) ; la main droite prend un forfait sur la pile à sa droite (**1,0 s**), le tend au client, bras presque tendu, buste incliné, hochement aimable (1,1 à 1,85 s), puis retour au repos (2,5 s). Pieds fixes. Bureau de l'aperçu : face arrière à 0,7 stud devant le personnage ; caisse (dessus à 3,25 studs) à 1,6 stud à sa gauche, pile (dessus à 2,95) à 1,45 stud à sa droite, 1,2 devant.

**Repère du forfait (main droite)** : `Attachment` « TicketGrip » dans `RightHand`, CFrame `CFrame.new(0, -0.5, 0)` (mesuré : rotation identité). Forfait = Part de **0,6 × 0,9 × 0,03** studs (X × Y × Z), pivot au centre, sans collision. **Visible de 1,0 s à 1,75 s** (`TimePosition`) : pris sur la pile à 1,0 s, pris par le client à 1,75 s. Point de remise : ~1,3 stud devant le buste, ~3,4 studs du sol (1,48 s).

## 3. Contrôles réellement faits (sorties Blender)

Nouveau contrôle `ground_check` dans `anim_r15_basics.py` : plus bas coin de toutes les pièces du corps sur toutes les images, et planéité des pieds quand ils touchent (écart entre les 4 coins du dessous).

| Clip | IK (écart max à la cible) | Sol : plus bas point | Pieds au contact | Relecture FK (`CHECK`) | Première / dernière image |
|---|---|---|---|---|---|
| Skier_FallGetUp | jambes 0,024 ; bras 0,216 / 0,316 (bras tendus pendant le moulinet, voulu) | **0,000** stud | 0,000 / 0,000 | 0,00002 stud | 0,00001 (finit au repos) |
| TBar_Ride | 0,000 partout | **0,000** | 0,000 / 0,000 | 0,00039 | 0,00001 (boucle) |
| Cold_RubHands | jambes 0 ; bras 0,009 / 0,002 | **0,000** | 0,000 / 0,000 | 0,00022 | 0,00002 (finit au repos) |
| Drink_Cocoa | 0,000 | **0,000** | 0,000 / 0,000 | 0,00011 | 0,00002 (boucle) |
| Staff_TicketHandover | jambes 0,001 ; bras 0 | **0,000** | 0,000 / 0,000 | 0,00001 | 0,00001 (finit au repos) |

`rojo build` : code 0 pour les 6 fichiers (`Built project to <nom>.rbxm`). Chute : les tibias en blocs passent sous la neige dès qu'ils penchent de plus de ~23° pieds à plat ; la chute a donc été réglée « assise sur les talons » (premier essai mesuré à −0,16 stud, corrigé à 0,000).

## 4. Run_R15 version 2 (à republier ; version publiée : 139197620090947)

- Corrigé : la pointe relevée de 11,4° (l'os du pied penche de 11,42° au repos, non compensé en version 1). Les cibles des pieds portent maintenant « bascule × repos du pied ». Mesuré aux images d'appui à plat 4 et 6 : talon 0,000, pointe 0,000, **bascule du dessous 0,00°** (version 1 : 11,4°, talon ~0,09 stud sous le sol).
- Corrigé aussi : à l'attaque du talon (pointe à +10°) et à la poussée (−25° à −70°), le coin le plus bas du pied passait sous le sol ; la cheville est relevée juste assez (0,5 |sin| + 0,252 cos − 0,252).
- Inchangé : rythme, rebond, bras, vitesse au sol (9 studs/s). `CHECK fk_reread_max_err=0.00001 studs loop_gap_first_last=0.00000`.
- **Reste (déjà présent en version 1, non corrigé)** : à l'amorti (images 4 et 14, bassin 0,36 stud plus bas), l'arête avant-basse du tibia en bloc passe **0,134 stud** sous le sol, devant le pied (`GROUND min_z=-0.134 studs (LeftLowerLeg image 14)`). Le corriger changerait le rebond validé (amorti de −0,36 à environ −0,22) : à décider ; sur la neige, c'est dans l'épaisseur de la couche.
- À faire : envoyer le nouveau `Run_R15.rbxm` (nouvel Asset ID, Studio Director), puis remplacer `Run = 139197620090947` dans `src/shared/Config/CharacterRigs.luau` (Lead). L'ancien ID reste valide tant que rien n'est changé.

## 5. Ce qui reste (hors Art)

- Publication Open Cloud des 6 `.rbxm` (Studio Director), Asset IDs à noter ici.
- Code (Lead) : clés `Clips`, `CupGrip` / `TicketGrip` et soudure des objets, placement et allongement de la perche (§ 2, TBar_Ride), affichage du forfait de 1,0 à 1,75 s, particules proposées (DEC-103, coupées si « réduire les mouvements »).
- Vérification en jeu (Studio Director) : R15 « bloc » dans MET_Sandbox, `Animator:LoadAnimation`, regard vers −Z, rien sous le sol, boucles sans saut ; pour TBar_Ride, tige entre les jambes avec le placement du § 2.

## Lot 2 : publication (Studio Director, 2026-12-10 soir, accord permanent du créateur pour les animations)

| Clip | Asset ID | Modération |
|---|---|---|
| Skier_FallGetUp | 81192712841358 | Approved |
| TBar_Ride | 72677962707352 | Approved |
| Cold_RubHands | 122655637224481 | Approved |
| Drink_Cocoa | 85313865656269 | Approved |
| Staff_TicketHandover | 81708244646528 | Approved |
| Run_R15 v2 (pied à plat, remplace 139197620090947) | 130293876439351 | Approved |

Statut : publiés sur Roblox ; pas encore branchés dans le code ni vus en jeu.

## Lot 3 : gestes de la boucle du début (Studio Director, 2026-12-17 ~21h35 Paris, oui du créateur pour ce lot)

Open Cloud, POST /assets/v1/assets, type Animation, créateur userId 12118595570. Les 5 envois sont « Approved » et actifs.

| Clip | Nom Roblox | Asset ID | Boucle |
|---|---|---|---|
| Player_StampPass | MET_Anim_Player_StampPass | 126185202917453 | non |
| Player_CarrySkis | MET_Anim_Player_CarrySkis | 127109769065328 | oui |
| Player_GiveSkis | MET_Anim_Player_GiveSkis | 128030395029313 | non |
| Customer_HappyThumb | MET_Anim_Customer_HappyThumb | 71793251811309 | non |
| Customer_TapFoot | MET_Anim_Customer_TapFoot | 134811880697621 | oui |

Branchés dans `src/shared/Config/HandsOnStart.luau` (`Animations`). Vu en jeu (Play Studio, profil d'essai) : les 5 pistes jouent (priorité Action posée par le code). La première fois, le tampon et la remise jouent encore le geste par code (piste pas encore chargée), puis la piste publiée.
