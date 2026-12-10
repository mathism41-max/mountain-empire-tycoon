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
