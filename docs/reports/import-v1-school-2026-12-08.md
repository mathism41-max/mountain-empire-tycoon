# Import — École de ski (`MET_School_Building_1`, `_2`, `_3`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.2 (école de ski, 3 plaques : « Terrain des débutants et tapis », « Chalet de l'école » : le chalet sort de la neige, casiers à skis, drapeaux ; « Enseigne, moniteurs, 1er cours » : enseigne « École de ski », 2 moniteurs, file d'enfants) et §4 (lot V1-0). Emplacements `School_A` (−75 ; −75) cran 18 et `School_B` (100 ; −85) cran 6, emprise **48 × 40 studs** (`Config/ValleyTemplate`). Règle DEC-060 : chantier visible entre deux étapes (échafaudages, tas), comme l'auberge du village. Aucun texte, aucune marque.

Les trois étapes partagent la boîte `_Anchor` (48 × 30 × 40 studs) : même `FinishImport`, même pivot ; elles s'empilent sans rien remplacer (murs posés sur la lisse à 2,8, toit sur la sablière à 13). Le terrain des débutants et le tapis sont des modèles à part (`docs/reports/import-v1-beginner-<date>.md`). La planche montre les trois états sous le même angle (étapes 1 et 2 avec les échafaudages et les tas du grand chalet aux repères, étape 3 sans), puis l'arrière ; silhouette rouge = avatar de 5 studs.

## Fichiers

- Script : `tools/blender/model_v1_school.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_school.py -- . [--no-render]`
- Source : `assets/blender/v1/school.blend`
- Export : `assets/models/v1/school_1.fbx` (75 Ko) → `MET_School_Building_1`
- Export : `assets/models/v1/school_2.fbx` (116 Ko) → `MET_School_Building_2`
- Export : `assets/models/v1/school_3.fbx` (146 Ko) → `MET_School_Building_3`
- Image de contrôle : `assets/models/v1/school_sheet.png`
- Finition Studio : `tools/blender/finish_v1_school_studio.luau` (généré, non exécuté)

## `MET_School_Building_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1176** (budget 3500) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **48,00 × 30,00 × 40,00 studs** (13,44 × 8,40 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Building_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Building_1_Concrete` | 220 | Concrete | #9A9A96 | — |
| `MET_School_Building_1_Iron` | 180 | Metal | #2A2D33 | — |
| `MET_School_Building_1_Light` | 24 | Neon | #FFB65C | — |
| `MET_School_Building_1_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_School_Building_1_SnowShade` | 60 | Snow | #C9D6EA | — |
| `MET_School_Building_1_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_School_Building_1_Timber` | 264 | Wood | #4A3020 | — |
| `MET_School_Building_1_WoodLight` | 96 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Building_1_Worksite_Timber` | 36 | Wood | #4A3020 | — |
| `MET_School_Building_1_Worksite_WoodLight` | 96 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Dalle de béton, soubassement de pierre (porte ouverte au milieu de la façade), lisse basse, solives et plancher à moitié posé (neige dessus), 4 poteaux d'angle de 10 studs : le chantier démarre. 3 marches de béton devant l'entrée (plancher à 2,8 studs).
- Pile de planches et chevalet sur le plancher (cachés par les murs de l'étape 2) ; **échelle** contre le poteau avant gauche, pièces `MET_School_Building_1_Worksite_Timber` et `_WoodLight` : le code les cache à l'étape 3 avec les échafaudages ; congères.
- `Lights_1`, `Lights_2` : lanternes de chantier sur potence aux poteaux avant ; `Door` devant les marches.
- **Échafaudage et tas (aucun nouveau modèle)** : `Scaffold_1`, `Scaffold_2` contre le mur arrière, `Scaffold_3`, `Scaffold_4` contre le pignon gauche = poses de `MET_SummitChalet_Scaffold_A` (pivot du module sur le repère, LookVector du repère = vers le mur) ; `Pile_1` = `MET_SummitChalet_Piles_A` (pierres), `Pile_2` = `MET_SummitChalet_Piles_B` (rondins). Posés par le code avec l'étape 1, **gardés à l'étape 2** (rien ne les traverse : la charpente de l'étape 2 reste dans l'emprise des murs), retirés à l'étape 3.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-14,00 ; 6,47 ; -7,90) | — |
| `Lights_2` | (14,00 ; 6,47 ; -7,90) | — |
| `Scaffold_1` | (-7,00 ; 0,00 ; 17,62) | LookVector (0 ; 0 ; -1) |
| `Scaffold_2` | (7,00 ; 0,00 ; 17,62) | LookVector (0 ; 0 ; -1) |
| `Scaffold_3` | (-16,12 ; 0,00 ; 10,00) | LookVector (1 ; 0 ; 0) |
| `Scaffold_4` | (-16,12 ; 0,00 ; 2,00) | LookVector (1 ; 0 ; 0) |
| `Pile_1` | (-18,50 ; 0,00 ; -14,50) | LookVector (0 ; 0 ; -1) |
| `Pile_2` | (18,50 ; 0,00 ; -14,50) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,00 ; 0,00 ; -10,50) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 9 Parts invisibles (Base, Step_1, Step_2, Step_3, Post_1, Post_2, Post_3, Post_4, Planks) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_School_Building_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2060** (budget 4000) |
| MeshParts | 16 |
| Size dans Studio (X × Y × Z) | **48,00 × 30,00 × 40,00 studs** (13,44 × 8,40 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Building_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Building_2_Concrete` | 84 | Concrete | #9A9A96 | — |
| `MET_School_Building_2_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_School_Building_2_FabricBlue` | 12 | Fabric | #2F6FD6 | — |
| `MET_School_Building_2_FabricGreen` | 12 | Fabric | #2FA84F | — |
| `MET_School_Building_2_Glass` | 132 | SmoothPlastic | #FFB65C | — |
| `MET_School_Building_2_Iron` | 132 | Metal | #2A2D33 | — |
| `MET_School_Building_2_PisteBlue` | 60 | SmoothPlastic | #2F6FD6 | — |
| `MET_School_Building_2_Roof` | 44 | Slate | #3B3F46 | — |
| `MET_School_Building_2_Snow` | 196 | Snow | #F4F7FB | — |
| `MET_School_Building_2_SnowShade` | 96 | Snow | #C9D6EA | — |
| `MET_School_Building_2_Steel` | 96 | Metal | #8E959C | — |
| `MET_School_Building_2_Stone` | 108 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_School_Building_2_Timber` | 444 | Wood | #4A3020 | — |
| `MET_School_Building_2_WoodDark` | 192 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_School_Building_2_WoodLight` | 432 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Murs de madriers 28 × 22 studs posés sur la lisse de l'étape 1, sablière à 13 ; double porte (7,2 studs, avatar de 5), deux grandes baies chaudes de l'accueil, fenêtres à volets ouverts sur les côtés et l'arrière : « le chalet sort de la neige ».
- Plancher des combles enneigé et **charpente apparente** (5 fermes, faîtage, pannes) : la structure se lit de loin et depuis la caméra de construction ; tout est caché sous le toit de l'étape 3.
- Appentis des **casiers à skis** à droite (5 portes `PisteBlue`, toit enneigé, glaçons, banc pour chausser) ; **3 drapeaux** vert, bleu, rouge (couleurs des pistes) à gauche de la façade.
- `Lights_3` : lumière de l'accueil (derrière la porte) ; `Lights_4` : sous l'appentis.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_3` | (0,00 ; 7,00 ; -4,50) | — |
| `Lights_4` | (18,00 ; 6,00 ; 1,00) | — |

Collisions : dossier `Colliders`, 9 Parts invisibles (Body, Lockers, LeanToRoof, LeanToPostF, LeanToPostB, Bench, Flag_1, Flag_2, Flag_3) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## `MET_School_Building_3`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2309** (budget 4000) |
| MeshParts | 22 |
| Size dans Studio (X × Y × Z) | **48,00 × 30,00 × 40,00 studs** (13,44 × 8,40 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_School_Building_3_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_School_Building_3_Concrete` | 108 | Concrete | #9A9A96 | — |
| `MET_School_Building_3_FabricBlue` | 12 | Fabric | #2F6FD6 | — |
| `MET_School_Building_3_Garland_Light` | 144 | Neon | #FFB65C | — |
| `MET_School_Building_3_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_School_Building_3_Iron` | 204 | Metal | #2A2D33 | — |
| `MET_School_Building_3_Light` | 24 | Neon | #FFB65C | — |
| `MET_School_Building_3_Meet_White` | 12 | SmoothPlastic | #F2F2EE | — |
| `MET_School_Building_3_Picto_White` | 60 | SmoothPlastic | #F2F2EE | — |
| `MET_School_Building_3_PisteBlue` | 108 | SmoothPlastic | #2F6FD6 | — |
| `MET_School_Building_3_PisteGreen` | 34 | SmoothPlastic | #2FA84F | — |
| `MET_School_Building_3_Red` | 34 | SmoothPlastic | #C8282E | — |
| `MET_School_Building_3_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_School_Building_3_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Building_3_Snow` | 240 | Snow | #F4F7FB | — |
| `MET_School_Building_3_SnowShade` | 312 | Snow | #C9D6EA | — |
| `MET_School_Building_3_Steel` | 32 | Metal | #8E959C | — |
| `MET_School_Building_3_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_School_Building_3_Timber` | 276 | Wood | #4A3020 | — |
| `MET_School_Building_3_WoodDark` | 56 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_School_Building_3_WoodLight` | 408 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_School_Building_3_Yellow` | 33 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Grand toit à 38° (pignon vers la façade, débord de 1,5 stud), neige épaisse, rives, glaçons, cheminée sur le versant gauche (`Smoke_1`).
- Pignon habillé : porte-fenêtre sur un **balcon** de 20 studs (poteaux sur socles de pierre, consoles, balustres découpés), deux fenêtres à volets, aisseliers ; **pastille** `MET_School_Building_3_Picto_White` (disque de 2,4 studs cerclé de bleu, repère `Picto` à poser par le code) : le pictogramme du skieur vient d'un SurfaceGui.
- Enseigne vierge `MET_School_Building_3_Sign_WoodLight` (10,6 × 2,1 studs, face vers −Z) sur le garde-corps du balcon : repère `Sign`, SurfaceGui « École de ski » posé par le jeu.
- Guirlande `MET_School_Building_3_Garland_Light` (12 ampoules sous le balcon, une pièce : allumage d'un coup), `Lights_5` au milieu ; lanternes de la porte `Lights_6`, `Lights_7` ; `Lights_8` derrière la porte-fenêtre.
- Râtelier de 4 paires de skis d'enfants (jaune, vert, bleu, rouge), banc ; **mât du point de rassemblement** à droite de la plaque (panneau vierge `MET_School_Building_3_Meet_White`, repère `MeetPanel`, fanion bleu).
- Repères des PNJ (CONTENU_V1 §3.2 : au plus 4 élèves et 1 moniteur visibles) : `Instructor_1` au pied du mât, `Instructor_2` à gauche de la plaque, `Kids_1` à `Kids_4` en file vers le mât.
- À cette étape le code retire les 4 échafaudages et les 2 tas posés aux repères de l'étape 1, et cache les pièces `Worksite` de l'étape 1 (échelle).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 14,75 ; -9,64) | LookVector (0 ; 0 ; -1) |
| `Lights_5` | (0,00 ; 11,80 ; -9,40) | — |
| `Lights_6` | (-3,90 ; 6,75 ; -7,55) | — |
| `Lights_7` | (3,90 ; 6,75 ; -7,55) | — |
| `Lights_8` | (0,00 ; 15,60 ; -7,09) | — |
| `Smoke_1` | (-6,00 ; 26,40 ; 10,00) | — |
| `MeetPanel` | (16,00 ; 9,50 ; -13,30) | LookVector (0 ; 0 ; -1) |
| `MeetingPoint` | (14,50 ; 0,00 ; -14,50) | LookVector (0 ; 0 ; -1) |
| `Instructor_1` | (13,50 ; 0,00 ; -15,00) | LookVector (1 ; 0 ; 0) |
| `Instructor_2` | (-10,00 ; 0,00 ; -13,50) | LookVector (0 ; 0 ; -1) |
| `Kids_1` | (18,50 ; 0,00 ; -15,50) | LookVector (-1 ; 0 ; 0) |
| `Kids_2` | (20,10 ; 0,00 ; -16,10) | LookVector (-1 ; 0 ; 0) |
| `Kids_3` | (21,70 ; 0,00 ; -16,70) | LookVector (-1 ; 0 ; 0) |
| `Kids_4` | (23,30 ; 0,00 ; -17,30) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 8 Parts invisibles (Roof, BalconyDeck, BalconyRail, BalconyPostL, BalconyPostR, SkiRack, Bench, Mast) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 3.

## Échafaudage de l'école : réutilisation, pas de nouveau modèle

- Mêmes modules que l'auberge : `MET_SummitChalet_Scaffold_A` (déjà importé, asset 80619292838672), `MET_SummitChalet_Piles_A` (117276744028781) et `_Piles_B` (117778312502310). **Aucun envoi Open Cloud de plus.**
- Poses (repères de `MET_School_Building_1`) : `Scaffold_1`, `Scaffold_2` contre le mur arrière, `Scaffold_3`, `Scaffold_4` contre le pignon gauche ; `Pile_1` (pierres) et `Pile_2` (rondins) aux deux coins avant, hors de la bande de la plaque. Pour chaque copie : `module:PivotTo(markers.<nom>.WorldCFrame)`.
- Différence avec l'auberge : l'échafaudage reste **pendant l'étape 2** (le toit n'arrive qu'à l'étape 3 ; la charpente de l'étape 2 ne déborde pas des murs, donc rien ne le traverse).

## Écart signalé (non tranché)

- `CONTENU_V1.md` §3.2 : « 2 moniteurs **en rouge** » ; `docs/ART_BIBLE.md` §29 : moniteur en **`PisteBlue`**. Le modèle suit l'Art Bible (bleu sur les casiers, la pastille, le mât) ; la tenue des PNJ moniteurs est à trancher (le rouge est réservé au secours et aux pisteurs, Art Bible §20).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.School`) :
   - `FinishImport { name = "MET_School_Building_1", folder = "School", x = 48, y = 30, z = 40, parts = 11 }`
   - `FinishImport { name = "MET_School_Building_2", folder = "School", x = 48, y = 30, z = 40, parts = 16 }`
   - `FinishImport { name = "MET_School_Building_3", folder = "School", x = 48, y = 30, z = 40, parts = 22 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_school_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Pas d'intérieur : l'accueil éclairé est rendu par les vitres chaudes et les PointLight des repères.
- Les moniteurs et les enfants ne sont pas modélisés ici : ce sont des PNJ (Art Bible §31.2, moniteur `PisteBlue` « reste à faire »), posés par le code aux repères.
