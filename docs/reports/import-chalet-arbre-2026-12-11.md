# Import — Chalet dans l'arbre (`MET_TreeChalet_*`) — 2026-12-11

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande du créateur (2026-12-11, 04:30) : la cabane dans les arbres actuelle est **enfoncée dans la roche** ; on la remplace par un nouveau modèle : un grand sapin, un escalier en bois en spirale autour du tronc, un palier, un chalet perché. Références **validées par le créateur** : `assets/references/canva/217_chalet-dans-arbre.jpg`, `218_chalet-arbre-vues-techniques.jpg` (**exemplaire A**) et `219_chalet-arbre-2-plateformes.jpg` (**exemplaire B**, de l'autre côté de la vallée, côté Lac). L'ancien modèle (`MET_Treehouse_1/_2`, `docs/reports/import-v1-treehouse-2026-12-08.md`) est **gardé** et désactivé par le code (rien n'est supprimé).

**6 modèles** : pour chaque exemplaire, l'étape 1 (`…_Tree` : sapin, escaliers, plates-formes, balustrades, consoles, objets du pied) et l'étape 2 en **deux variantes au choix** (`…_Cabin_Light` rondins clairs, `…_Cabin_Dark` rondins sombres), sur le même pivot. Les modèles d'un exemplaire partagent la boîte `_Anchor` (A : **47 × 58 × 47 studs**, de −2 à +56 ; B : **47 × 66 × 47 studs**, de −2 à +64). **Pivot = pied du tronc** (centre X/Z de la boîte), au niveau du sol : `groundOffset = -2` remonte le pivot de 2 studs au-dessus du bas des racines. B réutilise les mêmes pièces que A (sapin, spirale, palier, balustrades, objets du pied, murs de rondins).

Planches de contrôle (silhouettes rouges = avatar de 5 studs, au sol, sur la spirale, sur les balcons) : `chalet_arbre_reference.png` (A : plan coupé sous l'égout et élévation cotée), `chalet_arbre_sheet.png` (A : face, côté, caméra de construction 55°, variante sombre), `chalet_arbre_details.png` (A : arrivée dans l'angle rentrant, pied de l'arbre, racines sous le sol), `chalet_arbre_b_sheet.png` (B : face, dos, caméra 55°, variante sombre). Vue de face, la disposition suit les planches (A : palier, marches et lampadaire à gauche, banc et râtelier à droite ; B : chalet principal en bas à gauche, petit chalet en haut à droite). Aucun texte, aucune marque.

## Fichiers

- Script : `tools/blender/model_chalet_arbre.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_chalet_arbre.py -- . [--no-render]`
- Source : `assets/blender/tree_chalet/chalet_arbre.blend`
- Export : `assets/models/tree_chalet/tree_chalet_a_tree.fbx` (239 Ko) → `MET_TreeChalet_A_Tree`
- Export : `assets/models/tree_chalet/tree_chalet_a_cabin_light.fbx` (165 Ko) → `MET_TreeChalet_A_Cabin_Light`
- Export : `assets/models/tree_chalet/tree_chalet_a_cabin_dark.fbx` (153 Ko) → `MET_TreeChalet_A_Cabin_Dark`
- Export : `assets/models/tree_chalet/tree_chalet_b_tree.fbx` (247 Ko) → `MET_TreeChalet_B_Tree`
- Export : `assets/models/tree_chalet/tree_chalet_b_cabin_light.fbx` (130 Ko) → `MET_TreeChalet_B_Cabin_Light`
- Export : `assets/models/tree_chalet/tree_chalet_b_cabin_dark.fbx` (122 Ko) → `MET_TreeChalet_B_Cabin_Dark`
- Image de contrôle : `assets/models/tree_chalet/chalet_arbre_sheet.png`
- Image de contrôle : `assets/models/tree_chalet/chalet_arbre_details.png`
- Image de contrôle : `assets/models/tree_chalet/chalet_arbre_reference.png`
- Image de contrôle : `assets/models/tree_chalet/chalet_arbre_b_sheet.png`
- Finition Studio : `tools/blender/finish_chalet_arbre_studio.luau` (généré, non exécuté)

## `MET_TreeChalet_A_Tree`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **5842** (budget 6200) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **47,00 × 58,07 × 47,00 studs** (13,16 × 16,26 × 13,16 m à 0,28 m/stud) |
| Sous le sol | racines et pied jusqu'à **2,0 studs** sous l'origine (voulu, pente) ; rien plus bas |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_TreeChalet_A_Tree_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_TreeChalet_A_Tree_Bark` | 484 | Wood | #4A3222 | — |
| `MET_TreeChalet_A_Tree_Fir` | 352 | Grass | #1F3B2D | — |
| `MET_TreeChalet_A_Tree_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_TreeChalet_A_Tree_Light` | 24 | Neon | #FFB65C | — |
| `MET_TreeChalet_A_Tree_Red` | 48 | SmoothPlastic | #C8282E | — |
| `MET_TreeChalet_A_Tree_Snow` | 974 | Snow | #F4F7FB | — |
| `MET_TreeChalet_A_Tree_Timber` | 1660 | Wood | #4A3020 | — |
| `MET_TreeChalet_A_Tree_WoodLight` | 2052 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Grand sapin** : tronc massif à sillons (Ø 9,6 studs au pied, 5,4 studs à mi-hauteur), **8 contreforts** et pied du tronc enfoncés jusqu'à **−2 studs**, couronne de 7 étages dentelés enneigés de 31 à 56 studs (Ø 18 studs à la base : elle sort du toit au-dessus de l'angle rentrant, planche 218), 4 branches basses enneigées sous la plate-forme (planche 217).
- **Escalier en spirale** collé au tronc (rayon 3,8 à 7,6 studs) : palier carré au pied à 2.7 studs + 3 marches, puis 21 contremarches de **0.92 stud** sur 412° jusqu'au plancher à 22 studs (6.2 m) ; balustrade à balustres côté extérieur, main courante côté tronc, limons, poteaux puis consoles. Il **débouche dans l'angle rentrant** (encoche à ciel ouvert), sur une langue de plancher au bout de l'aile longue (vue de face : à gauche).
- **Plate-forme en L posée en diagonale** (planche 218) : deux bras de 12 studs de large (plancher de ≈ 27 × 27 studs sur les diagonales), poutres maîtresses, solives, rives, **6 consoles** du tronc vers les bras ; **balcon à balustrade sur tout le tour**, ouvert à l'arrivée de l'escalier.
- Au pied : **lampadaire de bois** à potence (`Lights_1`), **banc**, **râtelier** avec 2 paires de skis rouges, **souche** enneigée ; lanterne à l'angle du balcon (`Lights_2`).
- Collisions : 16 rampes `Ramp_*` (≈ 25°) + `Steps` + `Landing` + `Arrival`, garde-corps `RailOut_*`, `RailIn_*`, `LandRail_*`, `Balcony_*` ; plancher `Deck_1/2` ; tronc en octogone ; objets du pied.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `CrownSnow` | (0,00 ; 33,00 ; 0,00) | — |
| `StairBottom` | (6,10 ; 0,00 ; -13,70) | LookVector (-0 ; 0 ; 1) |
| `StairTop` | (5,69 ; 22,00 ; -0,40) | LookVector (0 ; 0 ; 1) |
| `Lights_1` | (7,06 ; 5,88 ; -8,91) | — |
| `Lights_2` | (16,19 ; 26,20 ; 6,65) | — |
| `Platform` | (4,67 ; 22,00 ; 3,25) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 73 Parts invisibles (LandRail_1, LandRail_2, LandRail_3, LandRail_4, Landing, Steps, Ramp_1, RailOut_1, Ramp_2, RailOut_2, Ramp_3, RailOut_3, RailIn_3, Ramp_4, RailOut_4, RailIn_4, Ramp_5, RailOut_5, RailIn_5, Ramp_6, RailOut_6, RailIn_6, Ramp_7, RailOut_7, RailIn_7, Ramp_8, RailOut_8, RailIn_8, Ramp_9, RailOut_9, RailIn_9, Ramp_10, RailOut_10, RailIn_10, Ramp_11, RailOut_11, RailIn_11, Ramp_12, RailOut_12, RailIn_12, Ramp_13, RailOut_13, RailIn_13, Ramp_14, RailOut_14, RailIn_14, Ramp_15, RailOut_15, RailIn_15, Ramp_16, RailOut_16, RailIn_16, Arrival, ArrivalRail_1, ArrivalRail_2, ArrivalRail_3, Balcony_1, Balcony_2, Balcony_3, Balcony_4, Balcony_5, Balcony_6, Balcony_7, Deck_1, Deck_2, Trunk_1, Trunk_1b, Trunk_2, Trunk_2b, LampPost, Bench, SkiRack, Stump) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_TreeChalet_A_Cabin_Light`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3692** (budget 3800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **47,00 × 58,00 × 47,00 studs** (13,16 × 16,24 × 13,16 m à 0,28 m/stud) |
| Sous le sol | racines et pied jusqu'à **2,0 studs** sous l'origine (voulu, pente) ; rien plus bas |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_TreeChalet_A_Cabin_Light_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_TreeChalet_A_Cabin_Light_Glass` | 180 | SmoothPlastic | #FFB65C | — |
| `MET_TreeChalet_A_Cabin_Light_Iron` | 296 | Metal | #2A2D33 | — |
| `MET_TreeChalet_A_Cabin_Light_Snow` | 528 | Snow | #F4F7FB | — |
| `MET_TreeChalet_A_Cabin_Light_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_TreeChalet_A_Cabin_Light_Timber` | 1324 | Wood | #4A3020 | — |
| `MET_TreeChalet_A_Cabin_Light_WoodLight` | 1320 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Chalet en L** en rondins clairs (`rough_wood`) (planche 218) : aile longue 19 × 7 studs (vue de face : à gauche) et aile courte 12 × 7 studs accolées, **deux pignons vers l'avant** à colombage (poinçon, contrefiches, lucarne éclairée), rives épaisses ; **toit en L** à 38°, neige épaisse, glaçons ; la couronne du sapin passe au-dessus de l'angle rentrant du toit.
- Rondins horizontaux (Ø 0,9 stud), poteaux d'angle ; **cheminée de pierre** sur l'aile courte (à droite) près de l'angle (`Smoke_1`), foyer de pierre à braises dedans ; 7 fenêtres chaudes et 3 lucarnes ; **porte ouverte** sur le balcon intérieur, là où arrive l'escalier.
- Intérieur creux et visitable : **coffre** cerclé de fer (`Chest`), table du **chocolat de Steve** (`Cocoa`) ; lanternes à la porte (`Lights_3`) et à l'angle du pignon de l'aile longue (`Lights_4`) ; bois de chauffage sur le balcon.
- `Spawn` sur le balcon intérieur (regard vers la vallée), `Door`, `InsideZone` (Attachment **orienté** le long de l'aile longue) + attribut `InsideSize`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (-5,30 ; 35,53 ; 11,81) | — |
| `Chest` | (2,55 ; 23,30 ; 12,87) | LookVector (-1 ; 0 ; -1) |
| `Cocoa` | (8,91 ; 25,20 ; 7,07) | LookVector (-1 ; 0 ; -1) |
| `Lights_3` | (7,00 ; 26,77 ; 1,91) | — |
| `Lights_4` | (8,49 ; 27,35 ; 0,92) | — |
| `Spawn` | (5,16 ; 22,00 ; 2,90) | LookVector (0 ; 0 ; -1) |
| `Door` | (5,30 ; 22,00 ; 3,61) | LookVector (-1 ; 0 ; -1) |
| `InsideZone` | (4,24 ; 25,80 ; 10,89) | LookVector (1 ; 0 ; -1) |

Collisions : dossier `Colliders`, 19 Parts invisibles (A1N_1, A1E_1, A1W_1, A1S_1, A1S_2, A1S_3, A1S_L3, A1S_L3, A1Roof_S, A1Roof_N, A2N_1, A2S_1, A2E_1, A2Roof_S, A2Roof_N, Hearth, Chest, Table, Firewood) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2, `Variant` = "Light", `InsideSize` = Vector3.new(17.80, 7.40, 5.80).

## `MET_TreeChalet_A_Cabin_Dark`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3692** (budget 3800) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **47,00 × 58,00 × 47,00 studs** (13,16 × 16,24 × 13,16 m à 0,28 m/stud) |
| Sous le sol | racines et pied jusqu'à **2,0 studs** sous l'origine (voulu, pente) ; rien plus bas |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_TreeChalet_A_Cabin_Dark_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_TreeChalet_A_Cabin_Dark_Glass` | 180 | SmoothPlastic | #FFB65C | — |
| `MET_TreeChalet_A_Cabin_Dark_Iron` | 296 | Metal | #2A2D33 | — |
| `MET_TreeChalet_A_Cabin_Dark_Snow` | 528 | Snow | #F4F7FB | — |
| `MET_TreeChalet_A_Cabin_Dark_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_TreeChalet_A_Cabin_Dark_Timber` | 2644 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- **Chalet en L** en rondins sombres (bois Roblox `Timber`) (planche 218) : aile longue 19 × 7 studs (vue de face : à gauche) et aile courte 12 × 7 studs accolées, **deux pignons vers l'avant** à colombage (poinçon, contrefiches, lucarne éclairée), rives épaisses ; **toit en L** à 38°, neige épaisse, glaçons ; la couronne du sapin passe au-dessus de l'angle rentrant du toit.
- Rondins horizontaux (Ø 0,9 stud), poteaux d'angle ; **cheminée de pierre** sur l'aile courte (à droite) près de l'angle (`Smoke_1`), foyer de pierre à braises dedans ; 7 fenêtres chaudes et 3 lucarnes ; **porte ouverte** sur le balcon intérieur, là où arrive l'escalier.
- Intérieur creux et visitable : **coffre** cerclé de fer (`Chest`), table du **chocolat de Steve** (`Cocoa`) ; lanternes à la porte (`Lights_3`) et à l'angle du pignon de l'aile longue (`Lights_4`) ; bois de chauffage sur le balcon.
- `Spawn` sur le balcon intérieur (regard vers la vallée), `Door`, `InsideZone` (Attachment **orienté** le long de l'aile longue) + attribut `InsideSize`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (-5,30 ; 35,53 ; 11,81) | — |
| `Chest` | (2,55 ; 23,30 ; 12,87) | LookVector (-1 ; 0 ; -1) |
| `Cocoa` | (8,91 ; 25,20 ; 7,07) | LookVector (-1 ; 0 ; -1) |
| `Lights_3` | (7,00 ; 26,77 ; 1,91) | — |
| `Lights_4` | (8,49 ; 27,35 ; 0,92) | — |
| `Spawn` | (5,16 ; 22,00 ; 2,90) | LookVector (0 ; 0 ; -1) |
| `Door` | (5,30 ; 22,00 ; 3,61) | LookVector (-1 ; 0 ; -1) |
| `InsideZone` | (4,24 ; 25,80 ; 10,89) | LookVector (1 ; 0 ; -1) |

Collisions : dossier `Colliders`, 19 Parts invisibles (A1N_1, A1E_1, A1W_1, A1S_1, A1S_2, A1S_3, A1S_L3, A1S_L3, A1Roof_S, A1Roof_N, A2N_1, A2S_1, A2E_1, A2Roof_S, A2Roof_N, Hearth, Chest, Table, Firewood) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2, `Variant` = "Dark", `InsideSize` = Vector3.new(17.80, 7.40, 5.80).

## `MET_TreeChalet_B_Tree`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **6486** (budget 6800) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **47,00 × 66,07 × 47,00 studs** (13,16 × 18,50 × 13,16 m à 0,28 m/stud) |
| Sous le sol | racines et pied jusqu'à **2,0 studs** sous l'origine (voulu, pente) ; rien plus bas |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_TreeChalet_B_Tree_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_TreeChalet_B_Tree_Bark` | 512 | Wood | #4A3222 | — |
| `MET_TreeChalet_B_Tree_Fir` | 316 | Grass | #1F3B2D | — |
| `MET_TreeChalet_B_Tree_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_TreeChalet_B_Tree_Light` | 24 | Neon | #FFB65C | — |
| `MET_TreeChalet_B_Tree_Red` | 48 | SmoothPlastic | #C8282E | — |
| `MET_TreeChalet_B_Tree_Snow` | 938 | Snow | #F4F7FB | — |
| `MET_TreeChalet_B_Tree_Timber` | 1900 | Wood | #4A3020 | — |
| `MET_TreeChalet_B_Tree_WoodLight` | 2500 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Même sapin** (couronne relevée de 43 à 64 studs, au-dessus du 2e chalet), **même spirale**, même palier, mêmes objets du pied (lampadaire `Lights_1`, banc, râtelier, souche).
- **Plate-forme basse** à gauche du tronc (18.6 × 13.6 studs, 22 studs), langue d'arrivée de la spirale, 3 consoles, balcon à balustrade ; lanterne d'angle `Lights_2`.
- **Escalier droit** derrière le tronc : 10 contremarches de 0.9 stud (giron 1,5), balustrades des deux côtés, 2 poteaux ; rampe `StairUp` ; repères `StairUpBottom`, `StairUpTop`.
- **Plate-forme haute** à droite (18.4 × 16 studs, 31 studs, encoche pour l'arrivée), 3 consoles, balcon à balustrade ; repère `PlatformHigh`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `CrownSnow` | (0,00 ; 45,00 ; 0,00) | — |
| `StairBottom` | (6,10 ; 0,00 ; -13,70) | LookVector (-0 ; 0 ; 1) |
| `StairTop` | (5,69 ; 22,00 ; -0,40) | LookVector (0 ; 0 ; 1) |
| `StairUpBottom` | (4,90 ; 22,00 ; 10,90) | LookVector (-1 ; 0 ; 0) |
| `StairUpTop` | (-11,10 ; 31,00 ; 10,90) | LookVector (-1 ; 0 ; 0) |
| `Lights_1` | (7,06 ; 5,88 ; -8,91) | — |
| `Lights_2` | (21,75 ; 26,20 ; -0,35) | — |
| `Platform` | (8,70 ; 22,00 ; 1,40) | LookVector (0 ; 0 ; -1) |
| `PlatformHigh` | (-8,00 ; 31,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 80 Parts invisibles (LandRail_1, LandRail_2, LandRail_3, LandRail_4, Landing, Steps, Ramp_1, RailOut_1, Ramp_2, RailOut_2, Ramp_3, RailOut_3, RailIn_3, Ramp_4, RailOut_4, RailIn_4, Ramp_5, RailOut_5, RailIn_5, Ramp_6, RailOut_6, RailIn_6, Ramp_7, RailOut_7, RailIn_7, Ramp_8, RailOut_8, RailIn_8, Ramp_9, RailOut_9, RailIn_9, Ramp_10, RailOut_10, RailIn_10, Ramp_11, RailOut_11, RailIn_11, Ramp_12, RailOut_12, RailIn_12, Ramp_13, RailOut_13, RailIn_13, Ramp_14, RailOut_14, RailIn_14, Ramp_15, RailOut_15, RailIn_15, Ramp_16, RailOut_16, RailIn_16, Arrival, DeckLow, ArrivalRail_1, ArrivalRail_2, BalconyLow_1, BalconyLow_2, BalconyLow_3, BalconyLow_6, StairUpRail_O, StairUpRail_I, StairUp, StairUpPost_O, StairUpPost_I, DeckHigh_1, DeckHigh_2, BalconyHigh_2, BalconyHigh_3, BalconyHigh_4, BalconyHigh_5, BalconyHigh_6, Trunk_1, Trunk_1b, Trunk_2, Trunk_2b, LampPost, Bench, SkiRack, Stump) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_TreeChalet_B_Cabin_Light`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3344** (budget 3600) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **47,00 × 66,00 × 47,00 studs** (13,16 × 18,48 × 13,16 m à 0,28 m/stud) |
| Sous le sol | racines et pied jusqu'à **2,0 studs** sous l'origine (voulu, pente) ; rien plus bas |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_TreeChalet_B_Cabin_Light_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_TreeChalet_B_Cabin_Light_Glass` | 156 | SmoothPlastic | #FFB65C | — |
| `MET_TreeChalet_B_Cabin_Light_Iron` | 264 | Metal | #2A2D33 | — |
| `MET_TreeChalet_B_Cabin_Light_Snow` | 444 | Snow | #F4F7FB | — |
| `MET_TreeChalet_B_Cabin_Light_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_TreeChalet_B_Cabin_Light_Timber` | 1240 | Wood | #4A3020 | — |
| `MET_TreeChalet_B_Cabin_Light_WoodLight` | 1196 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Chalet principal** en rondins clairs (`rough_wood`) sur la plate-forme basse (10 × 9 studs, pignon vers l'avant à colombage et lucarne, cheminée de pierre `Smoke_1`, foyer, table du **chocolat de Steve** `Cocoa`, porte côté tronc avec lanterne `Lights_3`).
- **Petit chalet** sur la plate-forme haute (8 × 7,5 studs, murs de 6,6 studs, porte au pignon avant, lanterne `Lights_4`, **coffre** `Chest` : la récompense est en haut).
- `Spawn` sur le balcon avant de la plate-forme basse, `Door`, `DoorHigh`, `InsideZone` (chalet principal, orienté le long du faîtage) + `InsideSize`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (16,90 ; 36,71 ; 10,10) | — |
| `Cocoa` | (12,90 ; 25,20 ; 6,50) | LookVector (-1 ; 0 ; 0) |
| `Lights_3` | (8,60 ; 26,77 ; 3,10) | — |
| `Chest` | (-16,50 ; 32,30 ; 8,65) | LookVector (0 ; 0 ; 1) |
| `Lights_4` | (-17,30 ; 35,25 ; 3,60) | — |
| `Spawn` | (9,00 ; 22,00 ; 1,20) | LookVector (0 ; 0 ; -1) |
| `Door` | (8,60 ; 22,00 ; 5,50) | LookVector (-1 ; 0 ; 0) |
| `DoorHigh` | (-15,10 ; 31,00 ; 3,60) | LookVector (-0 ; 0 ; -1) |
| `InsideZone` | (14,50 ; 25,70 ; 7,70) | LookVector (-0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 19 Parts invisibles (BLE_1, BLN_1, BLS_1, BLS_2, BLS_L2, BLW_1, BLRoof_S, BLRoof_N, Hearth, Table, BUE_1, BUE_2, BUE_L2, BUN_1, BUS_1, BUW_1, BURoof_S, BURoof_N, Chest) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2, `Variant` = "Light", `InsideSize` = Vector3.new(7.80, 7.40, 8.80).

## `MET_TreeChalet_B_Cabin_Dark`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3344** (budget 3600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **47,00 × 66,00 × 47,00 studs** (13,16 × 18,48 × 13,16 m à 0,28 m/stud) |
| Sous le sol | racines et pied jusqu'à **2,0 studs** sous l'origine (voulu, pente) ; rien plus bas |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_TreeChalet_B_Cabin_Dark_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_TreeChalet_B_Cabin_Dark_Glass` | 156 | SmoothPlastic | #FFB65C | — |
| `MET_TreeChalet_B_Cabin_Dark_Iron` | 264 | Metal | #2A2D33 | — |
| `MET_TreeChalet_B_Cabin_Dark_Snow` | 444 | Snow | #F4F7FB | — |
| `MET_TreeChalet_B_Cabin_Dark_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_TreeChalet_B_Cabin_Dark_Timber` | 2436 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- **Chalet principal** en rondins sombres (bois Roblox `Timber`) sur la plate-forme basse (10 × 9 studs, pignon vers l'avant à colombage et lucarne, cheminée de pierre `Smoke_1`, foyer, table du **chocolat de Steve** `Cocoa`, porte côté tronc avec lanterne `Lights_3`).
- **Petit chalet** sur la plate-forme haute (8 × 7,5 studs, murs de 6,6 studs, porte au pignon avant, lanterne `Lights_4`, **coffre** `Chest` : la récompense est en haut).
- `Spawn` sur le balcon avant de la plate-forme basse, `Door`, `DoorHigh`, `InsideZone` (chalet principal, orienté le long du faîtage) + `InsideSize`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (16,90 ; 36,71 ; 10,10) | — |
| `Cocoa` | (12,90 ; 25,20 ; 6,50) | LookVector (-1 ; 0 ; 0) |
| `Lights_3` | (8,60 ; 26,77 ; 3,10) | — |
| `Chest` | (-16,50 ; 32,30 ; 8,65) | LookVector (0 ; 0 ; 1) |
| `Lights_4` | (-17,30 ; 35,25 ; 3,60) | — |
| `Spawn` | (9,00 ; 22,00 ; 1,20) | LookVector (0 ; 0 ; -1) |
| `Door` | (8,60 ; 22,00 ; 5,50) | LookVector (-1 ; 0 ; 0) |
| `DoorHigh` | (-15,10 ; 31,00 ; 3,60) | LookVector (-0 ; 0 ; -1) |
| `InsideZone` | (14,50 ; 25,70 ; 7,70) | LookVector (-0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 19 Parts invisibles (BLE_1, BLN_1, BLS_1, BLS_2, BLS_L2, BLW_1, BLRoof_S, BLRoof_N, Hearth, Table, BUE_1, BUE_2, BUE_L2, BUN_1, BUS_1, BUW_1, BURoof_S, BURoof_N, Chest) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2, `Variant` = "Dark", `InsideSize` = Vector3.new(7.80, 7.40, 8.80).

## Pourquoi l'ancienne cabane rentrait dans la roche

- **Pivot** : `MET_Treehouse_1/_2` a son origine au sol au centre de l'emprise 24 × 24 studs, et **rien sous 0** (troncs, poteau et échelle partent de 0 ; la fiche du 2026-12-08 le disait : « le modèle suppose un sol plat »).
- **Hauteur** : `VillageService.GroundY` lance **un seul rayon, au centre** de l'emprise, et pose le pivot à ce point.
- **Terrain** : les 3 emplacements `Treehouse_A` (−182 ; 90), `_B` (−182 ; 150), `_C` (150 ; 120) sont en plein dans les **crêtes latérales**, sur des « terrasses à modeler » jamais modelées. Relief du code (`py -I tools/blender/check_chalet_arbre_sites.py`, bruit non compté) : sur 24 studs, le terrain monte de **25 à 28 studs** au-dessus du centre côté amont (12 à droite) et descend d'autant côté aval, plus ±22 studs de bruit possible. Tout le côté amont (plate-forme à 11 studs comprise) est **dans la roche**, le côté aval flotte.
- **Pas de pied** : aucun élément ne descend sous 0 ; même un léger écart laisse voir un vide ou une pièce coupée.

## Pour le code (Lead) : étapes, emprise, collisions, repères

- **A** : étape 1 `TreeChalet/MET_TreeChalet_A_Tree`, étape 2 `TreeChalet/MET_TreeChalet_A_Cabin_Light` (défaut proposé, comme la planche 217) ou `_Cabin_Dark`. **B** : idem avec `MET_TreeChalet_B_*`. Le chalet arrive « Drop » ; le sapin (56 et 64 studs) ne devrait pas « sortir de la neige » : apparition directe ou fondu.
- **Emprise réelle** (repère Roblox du pivot, façade vers −Z) : **A** X de −17 à +17, Z de −15 (marches, lampadaire, banc) à +23,5 (pointe arrière de la plate-forme) ; **B** X de −22,5 à +22,5, Z de −15 à +13,5. Pour le test de chevauchement, la boîte 47 × 47 centrée sur le pivot suffit. Plaque d'achat : devant, à 15,5–23,5 studs du tronc (rien n'y est posé).
- **Escaliers sans script** : spirale = 16 rampes `Ramp_*` (≈ 25°) + `Steps` + `Landing` ; B : rampe `StairUp` (31°) de l'escalier droit ; garde-corps partout (`RailOut_*`, `RailIn_*`, `LandRail_*`, `Balcony*`, `ArrivalRail_*`, `StairUpRail_*`). L'avatar de 5 studs monte en marchant (plus de TrussPart). Marge contrôlée sous les plates-formes : sortie « CLEARANCE » du script (A : 1,09 stud au plus juste ; B : 6,99).
- **Repères** : `StairBottom`, `StairTop`, `Platform`, `CrownSnow`, `Lights_1` (lampadaire), `Lights_2` (lanterne du balcon) à l'étape 1 ; `Lights_3` (porte), `Lights_4`, `Smoke_1`, `Cocoa`, `Chest`, `Spawn`, `Door`, `InsideZone` + `InsideSize` à l'étape 2. B ajoute `StairUpBottom`, `StairUpTop`, `PlatformHigh`, `DoorHigh` (coffre dans le petit chalet du haut).
- **Chocolat de Steve** : plancher à **22 studs** (avant 11) : utiliser la boîte orientée `InsideZone` × `InsideSize` plutôt que `V1Look.Cabin` (rayon autour du pivot, faux ici : le chalet est à 5–20 studs du tronc). `spawnFallback` : CFrame du repère `Spawn`.
- **Ancien modèle** : garder `Treehouse/MET_Treehouse_1/_2` dans `MET_Assets` et dans `V1Look`, seulement plus utilisé par défaut.

## Pose sur la pente

- Pivot **au sol, au pied du tronc** (un rayon au centre suffit, comme aujourd'hui). Tolérance **±2 studs** : contreforts, bas du tronc, poteaux du palier, des marches, de la spirale, de l'escalier droit et du lampadaire descendent à −1,5 / −2 studs ; congères au pied. Les plates-formes (22 et 31 studs) passent au-dessus d'un talus de 12 studs au plus ; banc, râtelier et souche partent de 0 (ils peuvent flotter de 2 à 3 studs côté aval : à contrôler au placement).

## Décor du coin de forêt et emplacements conseillés (note pour le Lead)

Relief mesuré par `py -I tools/blender/check_chalet_arbre_sites.py` (relief naturel de `ValleyTemplate`, bruit affiché à part) :

| Emplacement (m) | Cran | Dénivelé sur l'emprise | Bruit possible |
|---|---|---|---|
| **A** : `Treehouse_A` déplacé en (−160 ; 112) | 18 (façade +X) | +4,4 / −2,5 studs (carré 38) | ±5,4 |
| A bis : `Treehouse_B` déplacé en (−160 ; 140) | 18 | +4,7 / −2,5 | ±5,4 |
| **B** côté Lac : `Treehouse_C` déplacé en (152 ; −60) | 6 (façade −X) | +0,2 / 0 (carré 46) | ±0,7 |
| B autre choix : (112 ; 120) | 6 | ±3,1 | ±9,2 |

- **A** sur la bande plate entre la marge de la piste (x = −158 m) et la crête gauche (−165 m), à la lisière de la forêt ; marches et lampadaire dans la marge plate, jamais sur la piste.
- **B** de l'autre côté, **côté Lac** : bord droit du front de neige (x = 152 m, entre la zone Building et la crête droite qui commence à 160 m), en remontant de la terrasse du lac gelé (125 ; −218). Ce secteur n'a pas de sapins aujourd'hui (aucun arbre à moins de 6 m d'une zone protégée) : le « petit bois » de la planche 219 est à **planter** (voir ci-dessous). Au sud de z = −120 m, le relief du village est sculpté et n'est pas recopié dans l'outil : rester au nord de −120 ou mesurer dans Studio.
- Les identifiants `Treehouse_A/B/C` restent (ils sont sauvegardés) ; seules leurs coordonnées et la taille d'emprise (47 × 47) changent. Proposition : A sur `Treehouse_A`, B sur `Treehouse_C`, `Treehouse_B` en réserve.
- **Clairière** : disque de 30 studs de rayon autour du pivot **sans sapin de carte** (exclusion dans le semis de `BuildMountain`, comme les zones protégées), neige lisse ; **couronne de 8 à 12 sapins** (kit `MET_Fir_*` existant) entre 32 et 48 studs, plus serrés derrière (côté crête), 2 ou 3 jeunes sapins et une souche côté chemin.
- **Chemin d'accès** : bande de neige tassée de 8 studs, du bord de la piste ou de la Grand-Rue jusqu'au repère `StairBottom`, avec traces de pas (DEC-103) ; **2 lanternes sur poteau** (même modèle que le lampadaire du pied, ou `MET_LampPost` du village) au début et au milieu du chemin, allumées le soir.
- **Vie** (DEC-103, coupée par « réduire les mouvements ») : fumée sur `Smoke_1`, petites chutes de neige des branches sur `CrownSnow` (`TreeSnowController`), lumière chaude sur `Lights_*`, vapeur du chocolat sur `Cocoa`. Budget : une lumière par étape, comme aujourd'hui.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.TreeChalet`) :
   - `FinishImport { name = "MET_TreeChalet_A_Tree", folder = "TreeChalet", x = 47, y = 58.07, z = 47, parts = 9, groundOffset = -2 }`
   - `FinishImport { name = "MET_TreeChalet_A_Cabin_Light", folder = "TreeChalet", x = 47, y = 58, z = 47, parts = 7, groundOffset = -2 }`
   - `FinishImport { name = "MET_TreeChalet_A_Cabin_Dark", folder = "TreeChalet", x = 47, y = 58, z = 47, parts = 6, groundOffset = -2 }`
   - `FinishImport { name = "MET_TreeChalet_B_Tree", folder = "TreeChalet", x = 47, y = 66.07, z = 47, parts = 9, groundOffset = -2 }`
   - `FinishImport { name = "MET_TreeChalet_B_Cabin_Light", folder = "TreeChalet", x = 47, y = 66, z = 47, parts = 7, groundOffset = -2 }`
   - `FinishImport { name = "MET_TreeChalet_B_Cabin_Dark", folder = "TreeChalet", x = 47, y = 66, z = 47, parts = 6, groundOffset = -2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_chalet_arbre_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ni envoyé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Escaliers : rampes de collision et marges calculées dans Blender ; la montée réelle d'un avatar n'est **pas vérifiée en jeu**.
- Simplifications par rapport aux planches (budget PS5 ≤ 10 000 triangles par exemplaire) : plancher à 22 studs (≈ 4 avatars ; la planche en montre plus de 6, l'escalier serait trop long), couronne du sapin en 7 étages réguliers (silhouette plus « dessinée » que les branches peintes de la planche), 3 ou 4 branches basses au lieu d'une couronne complète sous la plate-forme, rondins à 5 facettes sans bouchons (bouts cachés par les poteaux d'angle), balustres tous les 1,6 à 1,8 stud, main courante seule côté tronc sur la spirale, 7 fenêtres sur A (5 sur B) au lieu de 10 à 12, skis du râtelier en rouge uni, lucarne du pignon peinte (pas de lucarne en relief sur le toit).
- Rondins clairs et marches texturés (SurfaceAppearance déjà envoyées `rough_wood`) ; tronc, toit, sapin, pierre en matières Roblox ; occlusion ambiante non cuite.
- Fumée, neige qui tombe et vapeur du chocolat : repères seulement (`Smoke_1`, `CrownSnow`, `Cocoa`).
- Emplacements : relief naturel seulement, bruit non recopié ; le côté Lac au sud de z = −120 m n'est pas mesuré.

## Résultat de l'import (Studio Director, 2026-12-11 vers 05:50 heure de Paris, accord du créateur : « Oui, pour les 2 chalets et l'arbre, on importe ça, comme ça. »)

Statut : **importé dans Studio** (MET_Sandbox, version du place 552). Pas encore vérifié en jeu (le code du nouveau début est derrière `Features.NewStart = false`).

Envoi Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX ; tous **Approved**. Insertion par `InsertService:LoadAsset` dans `MET_ImportStaging` (vide après), `FinishImport` (± 2 %), puis finition : le corps des scripts `finish_*_studio.luau` étant identique, il est rangé une fois dans `ServerStorage.DevTools.FinishKit` et appelé avec la table SPECS du lot (Selection non utilisée).

| Modèle | Asset ID | Taille après FinishImport | MeshParts | Finition |
|---|---|---|---|---|
| `MET_TreeChalet_A_Tree` | 124835248783108 | 47,00 × 58,07 × 47,00 | 9 / 9 | 1 SA, 73 collisions, 6 repères |
| `MET_TreeChalet_A_Cabin_Light` | 78950052603407 | 47,00 × 58,00 × 47,00 | 7 / 7 | 2 SA, 19 collisions, 8 repères |
| `MET_TreeChalet_A_Cabin_Dark` | 85027735124581 | 47,00 × 58,00 × 47,00 | 6 / 6 | 1 SA, 19 collisions, 8 repères |
| `MET_TreeChalet_B_Tree` | 115148522333135 | 47,00 × 66,07 × 47,00 | 9 / 9 | 1 SA, 80 collisions, 9 repères |
| `MET_TreeChalet_B_Cabin_Light` | 106026131353283 | 47,00 × 66,00 × 47,00 | 7 / 7 | 2 SA, 19 collisions, 9 repères |
| `MET_TreeChalet_B_Cabin_Dark` | 99355026785601 | 47,00 × 66,00 × 47,00 | 6 / 6 | 1 SA, 19 collisions, 9 repères |

Dossier créé : `ReplicatedStorage.MET_Assets.TreeChalet` (rangé par FinishImport). Les collisions ont été passées en position + angles XYZ (écart mesuré ≤ 0,0001 sur deux rampes témoins) ; nombres identiques à la fiche (73, 80, 19). Capture : `import-chalet-arbre-studio-2026-12-11.jpg`. Montée de l'escalier par un avatar : **non vérifiée**. Le code (V1Look TREEHOUSE, sites, clairière) reste à faire par le Lead.
