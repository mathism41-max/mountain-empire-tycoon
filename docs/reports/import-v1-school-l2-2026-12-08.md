# Import — École niv. 2, annexe (`MET_School_Annex_1`, `_2`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.6 (école niv. 2 : « 2e tapis et jardin des neiges », puis « Club des moniteurs ») et `src/shared/Config/V1Look.luau`, bloc `SCHOOL_L2` (lot V1-6) : **annexe** posée derrière l'école finie (+Z local, centre à 40 studs du pivot de l'école, 6 studs d'écart), emprise **40 × 28 studs** (16 × 11,2 m), façade vers −Z comme l'école. Noms attendus par le code : `School/MET_School_Annex_1` et `_2` (les boîtes grises de repli disparaissent dès que `ReplicatedStorage.MET_Assets.School` contient ces Models). Aucun texte, aucune marque.

Les deux étapes partagent la boîte `_Anchor` (40 × 17 × 28 studs) : même `FinishImport`, **même pivot** (centre de l'emprise, au sol) ; elles s'empilent sans rien remplacer (le club est posé sur la dalle de l'étape 1, dans une zone laissée libre). Planche `school_l2_sheet.png` : étape 1 seule, étape 2 seule, étapes empilées (même angle), vue de la caméra de construction (55°), arrière ; silhouette rouge = avatar de 5 studs. Planche `school_l2_context.png` : l'annexe derrière l'école finie (FBX de `MET_School_Building_1..3` posés à 40 studs).

## Fichiers

- Script : `tools/blender/model_v1_school_l2.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_school_l2.py -- . [--no-render]`
- Source : `assets/blender/v1/school_l2.blend`
- Export : `assets/models/v1/school_l2_1.fbx` (196 Ko) → `MET_School_Annex_1`
- Export : `assets/models/v1/school_l2_2.fbx` (132 Ko) → `MET_School_Annex_2`
- Image de contrôle : `assets/models/v1/school_l2_sheet.png`
- Image de contrôle : `assets/models/v1/school_l2_context.png`
- Finition Studio : `tools/blender/finish_v1_school_l2_studio.luau` (généré, non exécuté)

## `MET_School_Annex_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3920** (budget 4500) |
| MeshParts | 22 |
| Size dans Studio (X × Y × Z) | **40,00 × 17,00 × 28,00 studs** (11,20 × 4,76 × 7,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Annex_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Annex_1_Bark` | 24 | Wood | #4A3222 | — |
| `MET_School_Annex_1_Belt_Rubber` | 116 | Rubber | #1C1C1E | — |
| `MET_School_Annex_1_Fabric` | 48 | Fabric | #C8282E | — |
| `MET_School_Annex_1_FabricBlue` | 12 | Fabric | #2F6FD6 | — |
| `MET_School_Annex_1_Groomed_SnowShade` | 20 | Snow | #C9D6EA | — |
| `MET_School_Annex_1_Iron` | 536 | Metal | #2A2D33 | — |
| `MET_School_Annex_1_Light` | 24 | Neon | #FFB65C | — |
| `MET_School_Annex_1_Orange` | 130 | SmoothPlastic | #E8772E | — |
| `MET_School_Annex_1_PisteBlue` | 44 | SmoothPlastic | #2F6FD6 | — |
| `MET_School_Annex_1_PisteGreen` | 216 | SmoothPlastic | #2FA84F | — |
| `MET_School_Annex_1_RailLight_Light` | 232 | Neon | #FFB65C | — |
| `MET_School_Annex_1_Red` | 56 | SmoothPlastic | #C8282E | — |
| `MET_School_Annex_1_Rubber` | 12 | Rubber | #1C1C1E | — |
| `MET_School_Annex_1_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Annex_1_Snow` | 760 | Snow | #F4F7FB | — |
| `MET_School_Annex_1_SnowPack` | 254 | Snow | #EEF3FA | — |
| `MET_School_Annex_1_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_School_Annex_1_Steel` | 652 | Metal | #8E959C | — |
| `MET_School_Annex_1_Timber` | 84 | Wood | #4A3020 | — |
| `MET_School_Annex_1_White` | 252 | SmoothPlastic | #F2F2EE | — |
| `MET_School_Annex_1_Yellow` | 356 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Dalle de neige damée `MET_School_Annex_1_SnowPack` 40 × 28 studs (0,8 stud, bords arrondis) et **butte des enfants** (même pièce) : replat à 2 studs au fond à gauche, pente régulière de 13 % sur 15 studs vers la façade, talus de neige ; stries de damage `MET_School_Annex_1_Groomed_SnowShade` sur la moitié droite (le club de l'étape 2 en couvre une partie).
- **2e tapis roulant** qui monte la butte (19 studs, 3,2 de large, comme le placeholder) : bande `MET_School_Annex_1_Belt_Rubber`, bordures d'aluminium, bandeaux `MET_School_Annex_1_RailLight_Light`, carters jaunes en bas et en haut, tapis d'embarquement, pupitre à bouton d'arrêt, barre d'arrêt à hauteur d'enfant, galerie de 4 arceaux. Mêmes repères et mêmes collisions que `MET_School_Carpet_A` (`Belt_0..3`, Parts `Belt_1..3`) : `V1Service.driveBelt` peut s'y appliquer tel quel.
- **Haies de neige** taillées (3 haies, 1,6 stud de haut) : entrée libre au milieu de la façade.
- **Jardin des neiges** : bonhomme de neige (écharpe rouge, chapeau, nez carotte), 3 plots orange, 4 cubes de mousse empilés (bleu, jaune, rouge, vert), petit slalom de 4 piquets à boule, arche légère à bandeau bleu au pied de la pente ; panneau d'entrée à enseigne vierge `MET_School_Annex_1_Sign_WoodLight` (3,4 × 1,5 studs, repère `Sign`, SurfaceGui « Jardin des neiges ») et pastille verte ; 2 lanternes sur poteau à l'entrée (`Lights_1`, `Lights_2`).
- Repères : `RideStart`, `RideEnd` (LookVector = sens de montée), `Exit`, `Queue_1`, `Queue_2`, `Lights_3`, `Lights_4` (carters), `Kids_1` à `Kids_4` (enfants : butte, slalom, plots), `Instructor` (au pied du tapis), `Entrance` (entrée entre les haies).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (10,20 ; 3,90 ; -13,10) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-8,40 ; 5,97 ; -12,90) | — |
| `Lights_2` | (7,00 ; 5,97 ; -12,90) | — |
| `Belt_0` | (-4,80 ; 1,25 ; -9,20) | — |
| `Belt_1` | (-4,80 ; 1,25 ; -7,50) | — |
| `Belt_2` | (-4,80 ; 3,25 ; 7,50) | — |
| `Belt_3` | (-4,80 ; 3,25 ; 9,60) | — |
| `RideStart` | (-4,80 ; 1,25 ; -8,60) | LookVector (0 ; 0 ; 1) |
| `RideEnd` | (-4,80 ; 3,25 ; 9,10) | LookVector (0 ; 0 ; 1) |
| `Exit` | (-8,80 ; 2,80 ; 10,20) | LookVector (-1 ; 0 ; 0) |
| `Queue_1` | (-4,80 ; 0,80 ; -13,00) | LookVector (0 ; 0 ; 1) |
| `Queue_2` | (-4,80 ; 0,80 ; -14,20) | LookVector (0 ; 0 ; 1) |
| `Lights_3` | (-4,80 ; 2,60 ; -10,30) | — |
| `Lights_4` | (-4,80 ; 4,60 ; 10,60) | — |
| `Kids_1` | (-12,50 ; 1,20 ; -4,50) | LookVector (0 ; 0 ; -1) |
| `Kids_2` | (-11,00 ; 2,07 ; 2,00) | LookVector (0 ; 0 ; -1) |
| `Kids_3` | (-14,00 ; 2,80 ; 9,50) | LookVector (0 ; 0 ; -1) |
| `Kids_4` | (-11,60 ; 0,80 ; -10,00) | LookVector (0 ; 0 ; -1) |
| `Instructor` | (-7,60 ; 0,80 ; -9,40) | LookVector (-1 ; 0 ; 0) |
| `Entrance` | (-1,00 ; 0,80 ; -13,20) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 28 Parts invisibles (Hedge_1, Hedge_2, Hedge_3, Snowman, Blocks, ArchL, ArchR, SignPosts, LampPost_1, LampPost_2, Slab, MoundTop, MoundSlope, MoundBack, MoundL, MoundR, Belt_1, KerbL_1, KerbR_1, Belt_2, KerbL_2, KerbR_2, Belt_3, KerbL_3, KerbR_3, HousingBottom, HousingTop, Console) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_School_Annex_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2300** (budget 4000) |
| MeshParts | 18 |
| Size dans Studio (X × Y × Z) | **40,00 × 17,00 × 28,00 studs** (11,20 × 4,76 × 7,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Annex_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Annex_2_Concrete` | 124 | Concrete | #9A9A96 | — |
| `MET_School_Annex_2_Glass` | 108 | SmoothPlastic | #FFB65C | — |
| `MET_School_Annex_2_Iron` | 124 | Metal | #2A2D33 | — |
| `MET_School_Annex_2_Light` | 56 | Neon | #FFB65C | — |
| `MET_School_Annex_2_PaintBlue` | 212 | Wood | #2F6FD6 | — |
| `MET_School_Annex_2_Picto_White` | 52 | SmoothPlastic | #F2F2EE | — |
| `MET_School_Annex_2_PisteBlue` | 72 | SmoothPlastic | #2F6FD6 | — |
| `MET_School_Annex_2_Plaster` | 12 | Plaster | #ECE6DA | — |
| `MET_School_Annex_2_Roof` | 100 | Slate | #3B3F46 | — |
| `MET_School_Annex_2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Annex_2_Snow` | 388 | Snow | #F4F7FB | — |
| `MET_School_Annex_2_SnowShade` | 204 | Snow | #C9D6EA | — |
| `MET_School_Annex_2_Stone` | 120 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_School_Annex_2_Timber` | 132 | Wood | #4A3020 | — |
| `MET_School_Annex_2_White` | 424 | SmoothPlastic | #F2F2EE | — |
| `MET_School_Annex_2_WoodDark` | 48 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_School_Annex_2_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Club des moniteurs** : chalet bas de 16,6 × 12 studs au fond à droite (sur la dalle de l'étape 1, hors de la butte et du tapis), soubassement de pierre, murs enduits **blancs** (`Plaster`), poteaux d'angle et sablière de bois, toit d'ardoise à 30° enneigé à **pignon bleu** vers la façade (nouvelle clé `PaintBlue` #2F6FD6 Wood, bois peint aux couleurs des moniteurs, Art Bible §29), rives blanches, glaçons.
- Porte bleue de 7 studs sur une marche, fenêtres à **volets bleus** ouverts, vitres chaudes.
- **Enseigne vierge** `MET_School_Annex_2_Sign_WoodLight` (6,4 × 1,3 studs, face vers −Z) posée sur l'auvent de la porte, bandeau lumineux chaud dessous et 2 lampes col-de-cygne (`Lights_1`) : repère `Sign`, SurfaceGui « Club des moniteurs » posé par le jeu ; plafonnier de l'auvent (`Lights_2`), lumière intérieure `Lights_3`.
- Pastille `MET_School_Annex_2_Picto_White` dans le pignon (repère `Picto`), comme l'école ; cheminée (`Smoke_1`) ; banc, râtelier de 4 paires de skis des moniteurs (bleu et blanc) ; `Door`, `Instructor_1`, `Instructor_2`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (9,80 ; 10,20 ; -1,56) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (9,80 ; 10,65 ; -2,20) | — |
| `Lights_2` | (9,80 ; 8,25 ; -0,50) | — |
| `Lights_3` | (9,80 ; 5,50 ; 2,60) | — |
| `Picto` | (9,80 ; 12,30 ; 0,22) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (5,60 ; 14,37 ; 9,10) | — |
| `Door` | (9,80 ; 0,80 ; -2,40) | LookVector (0 ; 0 ; -1) |
| `Instructor_1` | (7,20 ; 0,80 ; -2,80) | LookVector (0 ; 0 ; -1) |
| `Instructor_2` | (15,20 ; 0,80 ; -2,60) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 6 Parts invisibles (Body, Roof, Step, Canopy, Bench, SkiRack) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## Écarts avec les boîtes de repli (`V1Look.SCHOOL_L2`)

- Les boîtes grises donnent l'emprise et les volumes ; le modèle les respecte (dalle 40 × 28, tapis de 3,2 × 19 studs à x = −4,8 au lieu de −8, club de 16,6 × 12 studs, 16 studs au sommet de la cheminée, au lieu de 22 × 8,4 × 16 + toit) mais **déplace la haie de neige** : la boîte `box(10, 1.5, -4, 14, 1.6, 4)` est sous le club (boîte `box(5, 5, 4, …)`), les haies sont donc sur le pourtour (devant à gauche, devant à droite, côté droit) et le club est au fond à droite (x de 1,5 à 18,1, z Roblox de 0,6 à 12,6). Aucun changement de code nécessaire : seules les pièces nommées comptent.
- Le tapis monte une **petite butte** (2 studs, 13 %) au lieu d'être à plat : un tapis d'enfants sert à remonter une pente douce. Si le code veut le faire tourner : `driveBelt(piece)` sur `MET_School_Annex_1` (Parts `Belt_1..3`, repères `Belt_0..3`, comme `MET_School_Carpet_A`).

## Emplacement

- `School_B` (cran 12) : l'annexe déborde de 1,6 m la zone Building, sur la bande plate du village (commentaire de `V1Look`). La dalle (0,8 stud) et le soubassement du club descendent jusqu'au sol du modèle (y = 0) : `Footings.TryApply` comble un éventuel vide de pente comme pour les autres bâtiments V1.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.School`) :
   - `FinishImport { name = "MET_School_Annex_1", folder = "School", x = 40, y = 17, z = 28, parts = 22 }`
   - `FinishImport { name = "MET_School_Annex_2", folder = "School", x = 40, y = 17, z = 28, parts = 18 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_school_l2_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (textures PBR déjà envoyées) ; enduit `Plaster` et bois peint `PaintBlue` sans texture ; occlusion ambiante non cuite.
- Nouvelle clé `PaintBlue` (#2F6FD6, Wood) : absente de la copie Studio d'ApplyPalette, posée par le script de finition (table `EXTRA`).
- Collisions approchées : la pente de la butte est une plaque inclinée, ses talus latéraux ne sont collisionnés que le long du replat (un avatar qui marche sur le talus le long de la pente peut s'enfoncer de quelques dixièmes de stud).
- Pas d'intérieur : le club ne se visite pas (vitres chaudes, `Lights_3`).
