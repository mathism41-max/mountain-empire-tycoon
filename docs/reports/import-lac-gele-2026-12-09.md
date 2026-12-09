# Import — Chalet 3 « Chalet du lac gelé » (DEC-092) — 2026-12-09

Statut : **importé dans Studio** le 2026-12-09 (MET_Sandbox, version 355, voir « Résultat de l'import » en fin de fiche) ; pas vérifié en jeu. Préparation : généré, exporté, FBX relu dans Blender.

Chalet 3 de la liste validée (DEC-092) : **6 morceaux** (pilotis, murs de pierre et de bois, toit et grande verrière, ponton et patinoire, cabanes de pêche, salon des 3 chalets), **3 styles extérieurs** (Pêcheur gratuit, Maison de verre, Manoir du lac) et **3 styles intérieurs** (Ponton gratuit, Salon panoramique, Grand salon des glaces) ; 3 pièces nouvelles pour le kit intérieur (cheminée suspendue, lustre de cristal, filet et rames).
Taille : boîte commune 84 × 60 × 64 studs (refuge 72 × 58 × 56, grand chalet 64 × 48 × 48) ; corps 56 × 34 sur pilotis ; faîte du toit 47,5 et cheminée 49,2 studs (refuge 46, grand chalet 48) : **le plus grand des trois** (planche `chalets_comparaison.png`).
Façade (−Z Roblox) = **côté lac** : verrière, terrasse, ponton, patinoire et cabanes sont sur la glace (posée par le Terrain `Ice`, non fournie) ; arrière = rive (escalier, plaques, sentier).

## Fichiers

- Script : `tools/blender/model_lac_gele.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_lac_gele.py -- . [--no-render]`
- Source : `assets/blender/chalet_lac/lac_gele.blend`
- Export : `assets/models/chalet_lac/lake_01_stilts.fbx` (126 Ko) → `MET_LakeChalet_01_Stilts`
- Export : `assets/models/chalet_lac/lake_02_walls.fbx` (169 Ko) → `MET_LakeChalet_02_Walls`
- Export : `assets/models/chalet_lac/lake_03_roof.fbx` (80 Ko) → `MET_LakeChalet_03_Roof`
- Export : `assets/models/chalet_lac/lake_04_pontoon.fbx` (107 Ko) → `MET_LakeChalet_04_Pontoon`
- Export : `assets/models/chalet_lac/lake_05_fishinghuts.fbx` (104 Ko) → `MET_LakeChalet_05_FishingHuts`
- Export : `assets/models/chalet_lac/lake_06_salon.fbx` (84 Ko) → `MET_LakeChalet_06_Salon`
- Export : `assets/models/chalet_lac/lake_style_glasshouse.fbx` (69 Ko) → `MET_LakeChalet_Style_GlassHouse`
- Export : `assets/models/chalet_lac/lake_style_manor.fbx` (91 Ko) → `MET_LakeChalet_Style_Manor`
- Export : `assets/models/chalet_lac/kitin_fireplace_hanging.fbx` (40 Ko) → `MET_KitIn_Fireplace_Hanging`
- Export : `assets/models/chalet_lac/kitin_chandelier_crystal.fbx` (64 Ko) → `MET_KitIn_Chandelier_Crystal`
- Export : `assets/models/chalet_lac/kitin_oars_net.fbx` (46 Ko) → `MET_KitIn_Oars_Net`
- Image de contrôle : `assets/models/chalet_lac/lac_etapes.png`
- Image de contrôle : `assets/models/chalet_lac/lac_styles_ext.png`
- Image de contrôle : `assets/models/chalet_lac/lac_styles_int.png`
- Image de contrôle : `assets/models/chalet_lac/lac_sheet.png`
- Image de contrôle : `assets/models/chalet_lac/chalets_comparaison.png`
- Finition Studio : `tools/blender/finish_lac_gele_studio.luau` (généré, non exécuté)

## `MET_LakeChalet_01_Stilts`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3741** (budget 8000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_01_Stilts_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_01_Stilts_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_LakeChalet_01_Stilts_Floor_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_LakeChalet_01_Stilts_Snow` | 84 | Snow | #F4F7FB | — |
| `MET_LakeChalet_01_Stilts_SnowShade` | 160 | Snow | #C9D6EA | — |
| `MET_LakeChalet_01_Stilts_Stone` | 1772 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_LakeChalet_01_Stilts_Timber` | 393 | Wood | #4A3020 | — |
| `MET_LakeChalet_01_Stilts_WoodLight` | 1300 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Plancher du rez à 6,4 studs sur 40 pilotis en rondins (semelles de pierre posées sur la glace), terrasse côté lac jusqu'à Y = 20,5 (repère Blender), mur de rive en pierre et escalier de 7 marches vers la rive (arrière).
- `Floor` : plancher du rez (bois sombre texturé), éclairci par le style intérieur « Grand salon des glaces ».
- Chantier : `Scaffold_1` à `_4` = `MET_SummitChalet_Scaffold_A`, `Piles_1` = `MET_Refuge_LogPile`, `Piles_2` = `MET_SummitChalet_Piles_A` (réemplois), retirés à l'achat du morceau 3. `Plate_1`, `Plate_2` : plaques côté rive.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Scaffold_1` | (-14,00 ; 0,00 ; 23,60) | LookVector (0 ; 0 ; -1) |
| `Scaffold_2` | (14,00 ; 0,00 ; 23,60) | LookVector (0 ; 0 ; -1) |
| `Scaffold_3` | (-30,40 ; 0,00 ; 6,00) | LookVector (1 ; 0 ; 0) |
| `Scaffold_4` | (30,40 ; 0,00 ; -6,00) | LookVector (-1 ; 0 ; 0) |
| `Piles_1` | (-22,00 ; 0,00 ; 27,50) | LookVector (0 ; 0 ; -1) |
| `Piles_2` | (22,00 ; 0,00 ; 27,50) | LookVector (0 ; 0 ; -1) |
| `Plate_1` | (-9,00 ; 0,00 ; 29,00) | LookVector (0 ; 0 ; 1) |
| `Plate_2` | (9,00 ; 0,00 ; 29,00) | LookVector (0 ; 0 ; 1) |
| `TrailPost` | (-36,00 ; 0,00 ; 24,00) | LookVector (0 ; 0 ; 1) |
| `Arrive` | (0,00 ; 0,00 ; 29,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 9 Parts invisibles (Platform, ShoreWall, Step_1, Step_2, Step_3, Step_4, Step_5, Step_6, Step_7) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Piece` = 1.

## `MET_LakeChalet_02_Walls`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **6402** (budget 10000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_02_Walls_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_02_Walls_Concrete` | 92 | Concrete | #9A9A96 | — |
| `MET_LakeChalet_02_Walls_Glass` | 300 | SmoothPlastic | #FFB65C | — |
| `MET_LakeChalet_02_Walls_Iron` | 342 | Metal | #2A2D33 | — |
| `MET_LakeChalet_02_Walls_Light` | 36 | Neon | #FFB65C | — |
| `MET_LakeChalet_02_Walls_Shutters_Timber` | 96 | Wood | #4A3020 | — |
| `MET_LakeChalet_02_Walls_Snow` | 680 | Snow | #F4F7FB | — |
| `MET_LakeChalet_02_Walls_Stone` | 372 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_LakeChalet_02_Walls_Timber` | 948 | Wood | #4A3020 | — |
| `MET_LakeChalet_02_Walls_WoodDark` | 636 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_LakeChalet_02_Walls_WoodLight` | 2892 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Rez : pierre (rustic_stone_wall_02) à l'arrière et sur les côtés, bois côté lac (4 portes-fenêtres vitrées) ; étage en planches de bois sombre ; travée centrale (20 × 19,6) laissée en ossature : la grande verrière du morceau 3 la ferme.
- La cheminée de pierre du pignon gauche est dans ce morceau (elle reste avec le style « Maison de verre », qui cache le morceau 3). `Shutters` : volets de l'étage côté lac (clé `Timber`).
- Note : le garde-corps de la terrasse laisse 2 passages (X ≈ −25 et X ≈ 11 en Roblox) pour les escaliers du morceau 4 ; la collision `Rail_F` est continue tant que le morceau 4 n'est pas acheté (le code peut la remplacer ensuite).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-18,20 ; 10,80 ; -15,05) | — |
| `Lights_2` | (18,20 ; 10,80 ; -15,05) | — |
| `Lights_3` | (3,40 ; 10,40 ; 21,05) | — |
| `Smoke_1` | (-29,70 ; 48,40 ; 3,00) | LookVector (0 ; 1 ; 0) |
| `Door_Shore` | (0,00 ; 6,40 ; 21,00) | LookVector (0 ; 0 ; 1) |
| `Door_Lake` | (0,00 ; 6,40 ; -16,00) | LookVector (0 ; 0 ; -1) |
| `Inside` | (0,00 ; 6,40 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 17 Parts invisibles (Wall_B_L, Wall_B_R, Wall_B_Top, Wall_L, Wall_R, Wall_F_L, Wall_F_ML, Wall_F_MR, Wall_F_R, Wall_F_CL, Wall_F_CR, Wall_F_Up, Floor_Up_A, Floor_Up_B, Chimney, Stairs, Rail_F) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Piece` = 2.

## `MET_LakeChalet_03_Roof`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1490** (budget 10000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_03_Roof_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_03_Roof_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_LakeChalet_03_Roof_Snow` | 296 | Snow | #F4F7FB | — |
| `MET_LakeChalet_03_Roof_SnowShade` | 528 | Snow | #C9D6EA | — |
| `MET_LakeChalet_03_Roof_Timber` | 276 | Wood | #4A3020 | — |
| `MET_LakeChalet_03_Roof_Verriere_Pane` | 18 | Glass | #CFE3F0 | — |
| `MET_LakeChalet_03_Roof_WoodDark` | 16 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_LakeChalet_03_Roof_WoodLight` | 300 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `Verriere_Pane` : grande verrière (20 studs de large, du plancher du rez au sommet du pignon, vitrage clair, transparence 0,45 posée par la finition) : on voit le salon de l'intérieur choisi depuis le lac, et le lac depuis le salon.
- Ce morceau est **caché en entier** par le style « Maison de verre » (attribut `HidePieces` de son habillage), qui pose son propre toit plat.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `RoofTop` | (0,00 ; 46,66 ; 3,00) | LookVector (0 ; 0 ; -1) |
| `Verriere` | (0,00 ; 16,00 ; -13,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (Roof_B, Roof_F, Verriere) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Piece` = 3.

## `MET_LakeChalet_04_Pontoon`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2236** (budget 8000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_04_Pontoon_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_04_Pontoon_Cream` | 84 | SmoothPlastic | #E6DCC3 | — |
| `MET_LakeChalet_04_Pontoon_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_LakeChalet_04_Pontoon_Ice` | 124 | Ice | #B4D7EC | — |
| `MET_LakeChalet_04_Pontoon_Iron` | 300 | Metal | #2A2D33 | — |
| `MET_LakeChalet_04_Pontoon_Light` | 24 | Neon | #FFB65C | — |
| `MET_LakeChalet_04_Pontoon_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_LakeChalet_04_Pontoon_Snow` | 488 | Snow | #F4F7FB | — |
| `MET_LakeChalet_04_Pontoon_Timber` | 240 | Wood | #4A3020 | — |
| `MET_LakeChalet_04_Pontoon_WoodDark` | 36 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_LakeChalet_04_Pontoon_WoodLight` | 876 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Jetée sur pieux (dessus à 1,2) au bout d'un escalier de 7 marches ; kiosque à chocolat chaud et location de patins (auvent `Fabric` rouge ; enseigne VIERGE `Sign_WoodLight`, face au ponton).
- Patinoire ovale de 31 × 10 : glace déneigée `Ice` (plus lisse que la glace du lac, Terrain), bandes de bois à couvertine de neige, 2 lampadaires, 2 bancs. Repères `Skater_1` à `_3` (patineurs), `RinkEntry`, `Seat_1`, `Seat_2`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Barista` | (17,00 ; 1,20 ; -28,60) | LookVector (-1 ; 0 ; 0) |
| `Counter` | (13,00 ; 1,20 ; -28,60) | LookVector (1 ; 0 ; 0) |
| `SkateRental` | (17,60 ; 1,20 ; -28,60) | LookVector (0 ; 0 ; 1) |
| `Rink` | (-23,00 ; 0,06 ; -26,40) | LookVector (0 ; 0 ; -1) |
| `RinkEntry` | (-25,00 ; 0,06 ; -22,40) | LookVector (0 ; 0 ; -1) |
| `Sign` | (17,10 ; 6,20 ; -26,20) | LookVector (0 ; 0 ; 1) |
| `Skater_1` | (-30,00 ; 0,06 ; -26,40) | LookVector (0 ; 0 ; -1) |
| `Skater_2` | (-17,00 ; 0,06 ; -27,40) | LookVector (0 ; 0 ; 1) |
| `Skater_3` | (-23,00 ; 0,06 ; -23,40) | LookVector (1 ; 0 ; 0) |
| `Seat_1` | (-33,00 ; 1,60 ; -21,25) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-15,00 ; 1,60 ; -21,25) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 19 Parts invisibles (StairJ_1, StairR_1, StairJ_2, StairR_2, StairJ_3, StairR_3, StairJ_4, StairR_4, StairJ_5, StairR_5, StairJ_6, StairR_6, StairJ_7, StairR_7, Jetty, JettyEnd, Kiosk_Back, Kiosk_Side, Kiosk_Counter) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Piece` = 4.

## `MET_LakeChalet_05_FishingHuts`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1539** (budget 6000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_05_FishingHuts_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_05_FishingHuts_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_LakeChalet_05_FishingHuts_Iron` | 162 | Metal | #2A2D33 | — |
| `MET_LakeChalet_05_FishingHuts_Oxblood` | 14 | Wood | #7B3328 | — |
| `MET_LakeChalet_05_FishingHuts_PaintBlue` | 14 | Wood | #2F6FD6 | — |
| `MET_LakeChalet_05_FishingHuts_PaintFir` | 14 | Wood | #3C6B4E | — |
| `MET_LakeChalet_05_FishingHuts_Rubber` | 108 | Rubber | #1C1C1E | — |
| `MET_LakeChalet_05_FishingHuts_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_LakeChalet_05_FishingHuts_Snow` | 320 | Snow | #F4F7FB | — |
| `MET_LakeChalet_05_FishingHuts_SnowShade` | 108 | Snow | #C9D6EA | — |
| `MET_LakeChalet_05_FishingHuts_Timber` | 471 | Wood | #4A3020 | — |
| `MET_LakeChalet_05_FishingHuts_WoodLight` | 240 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- 3 cabanes peintes (sang-de-bœuf, vert sapin, bleu des moniteurs) sur patins, poêle à tuyau (`Smoke_1` à `_3`), trou dans la glace (`Hole_*`), tabouret et canne (`Fisher_*`), caisse de matériel et panneau VIERGE de l'activité.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (26,46 ; 7,30 ; -25,37) | LookVector (0 ; 1 ; 0) |
| `Fisher_1` | (23,37 ; 1,30 ; -19,92) | LookVector (0 ; 0 ; 1) |
| `Hole_1` | (24,79 ; 0,00 ; -19,37) | — |
| `HutDoor_1` | (24,41 ; 0,35 ; -20,65) | LookVector (0 ; 0 ; 1) |
| `Smoke_2` | (34,47 ; 7,30 ; -28,75) | LookVector (0 ; 1 ; 0) |
| `Fisher_2` | (33,21 ; 1,30 ; -22,62) | LookVector (0 ; 0 ; 1) |
| `Hole_2` | (34,73 ; 0,00 ; -22,53) | — |
| `HutDoor_2` | (33,97 ; 0,35 ; -23,63) | LookVector (0 ; 0 ; 1) |
| `Smoke_3` | (39,76 ; 7,30 ; -19,44) | LookVector (0 ; 1 ; 0) |
| `Fisher_3` | (35,37 ; 1,30 ; -14,98) | LookVector (0 ; 0 ; 1) |
| `Hole_3` | (36,60 ; 0,00 ; -14,08) | — |
| `HutDoor_3` | (36,56 ; 0,35 ; -15,42) | LookVector (0 ; 0 ; 1) |
| `Sign` | (30,00 ; 3,20 ; -21,55) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 4 Parts invisibles (Hut_1, Hut_2, Hut_3, Crate) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Piece` = 5.

## `MET_LakeChalet_06_Salon`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1198** (budget 6000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_06_Salon_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_06_Salon_Brass` | 84 | Metal | #B08D57 | — |
| `MET_LakeChalet_06_Salon_Lantern_Light` | 28 | Neon | #FFB65C | — |
| `MET_LakeChalet_06_Salon_Roof` | 28 | Slate | #3B3F46 | — |
| `MET_LakeChalet_06_Salon_RugRed` | 60 | Fabric | #7E2E28 | — |
| `MET_LakeChalet_06_Salon_Salon_Pane` | 84 | Glass | #CFE3F0 | — |
| `MET_LakeChalet_06_Salon_Sign_WoodLight` | 36 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_LakeChalet_06_Salon_Snow` | 58 | Snow | #F4F7FB | — |
| `MET_LakeChalet_06_Salon_Stone` | 96 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_LakeChalet_06_Salon_Timber` | 312 | Wood | #4A3020 | — |
| `MET_LakeChalet_06_Salon_WoodDark` | 156 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_LakeChalet_06_Salon_WoodLight` | 248 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pavillon octogonal vitré (rayon 6,2) relié au pignon droit par une passerelle couverte ; toit en pointe d'ardoise enneigé, lanterne `Lantern_Light` (s'allume quand les 3 chalets sont finis), épi de laiton.
- `Sign_WoodLight` : 3 bannières VIERGES (repères `Banner_1` à `_3`, une par chalet : emblème posé par le jeu).
- `TrailPost_Lake` : 3e copie de `MET_Chalet_TrailPost` (le sentier rapide relie aussi le lac).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Banner_1` | (40,03 ; 12,80 ; 8,00) | LookVector (-1 ; 0 ; 0) |
| `Banner_2` | (38,56 ; 12,80 ; 4,44) | LookVector (-1 ; 0 ; 1) |
| `Banner_3` | (35,00 ; 12,80 ; 2,97) | LookVector (0 ; 0 ; 1) |
| `SalonCenter` | (35,00 ; 6,40 ; 8,00) | LookVector (0 ; 0 ; -1) |
| `Lantern` | (35,00 ; 24,50 ; 8,00) | — |
| `TrailPost_Lake` | (38,00 ; 0,00 ; 22,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 10 Parts invisibles (SalonFloor, Bridge, Table, Glass_1, Glass_2, Glass_3, Glass_5, Glass_6, Glass_7, Glass_8) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Piece` = 6.

## `MET_LakeChalet_Style_GlassHouse`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1236** (budget 6000) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_Style_GlassHouse_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_Style_GlassHouse_Curtain_Pane` | 48 | Glass | #CFE3F0 | — |
| `MET_LakeChalet_Style_GlassHouse_Curtain_Steel` | 144 | Metal | #8E959C | — |
| `MET_LakeChalet_Style_GlassHouse_LakeLights_Light` | 444 | Neon | #FFB65C | — |
| `MET_LakeChalet_Style_GlassHouse_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_LakeChalet_Style_GlassHouse_SnowShade` | 176 | Snow | #C9D6EA | — |
| `MET_LakeChalet_Style_GlassHouse_Steel` | 348 | Metal | #8E959C | — |
| `MET_LakeChalet_Style_GlassHouse_Verriere_Pane` | 12 | Glass | #CFE3F0 | — |
| `MET_LakeChalet_Style_GlassHouse_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Habillage du style « Maison de verre » : **cache le morceau 3** (attribut `HidePieces` = `MET_LakeChalet_03_Roof`) et pose un toit plat enneigé (rive d'acier, glaçons), la verrière sur 2 niveaux à meneaux d'acier fins, un mur-rideau vitré (`Curtain_Pane`, transparence 0,45) à l'étage côté lac et sur les côtés.
- `LakeLights_Light` : bande lumineuse sous la terrasse et 12 galets lumineux posés sur la glace (repères `LakeLight_*` pour une lueur du code) : les « lumières dans le lac ».

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `LakeLight_1` | (-6,00 ; 0,10 ; -23,50) | — |
| `LakeLight_2` | (0,00 ; 0,10 ; -23,50) | — |
| `LakeLight_3` | (6,00 ; 0,10 ; -23,50) | — |
| `LakeLight_4` | (20,00 ; 0,10 ; -23,50) | — |
| `LakeLight_5` | (26,00 ; 0,10 ; -23,50) | — |
| `LakeLight_6` | (-4,00 ; 0,10 ; -27,50) | — |
| `LakeLight_7` | (3,00 ; 0,10 ; -27,50) | — |
| `LakeLight_8` | (22,00 ; 0,10 ; -27,50) | — |
| `LakeLight_9` | (28,00 ; 0,10 ; -27,50) | — |
| `LakeLight_10` | (-1,00 ; 0,10 ; -31,00) | — |
| `LakeLight_11` | (4,00 ; 0,10 ; -31,00) | — |
| `LakeLight_12` | (24,50 ; 0,10 ; -31,00) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (FlatRoof, Verriere) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Style` = "GlassHouse", `HidePieces` = "MET_LakeChalet_03_Roof".

## `MET_LakeChalet_Style_Manor`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1826** (budget 8000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **84,00 × 60,00 × 64,00 studs** (23,52 × 16,80 × 17,92 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_LakeChalet_Style_Manor_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_LakeChalet_Style_Manor_Brass` | 168 | Metal | #B08D57 | — |
| `MET_LakeChalet_Style_Manor_Concrete` | 296 | Concrete | #9A9A96 | — |
| `MET_LakeChalet_Style_Manor_Glass` | 96 | SmoothPlastic | #FFB65C | — |
| `MET_LakeChalet_Style_Manor_Iron` | 234 | Metal | #2A2D33 | — |
| `MET_LakeChalet_Style_Manor_Light` | 36 | Neon | #FFB65C | — |
| `MET_LakeChalet_Style_Manor_Roof` | 52 | Slate | #3B3F46 | — |
| `MET_LakeChalet_Style_Manor_Snow` | 152 | Snow | #F4F7FB | — |
| `MET_LakeChalet_Style_Manor_Stone` | 104 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_LakeChalet_Style_Manor_Timber` | 120 | Wood | #4A3020 | — |
| `MET_LakeChalet_Style_Manor_WoodLight` | 560 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Habillage du style « Manoir du lac » : 2 tourelles rondes de pierre (Ø 6,8, toits en poivrière d'ardoise à épi de laiton) aux angles côté lac, ponton à garde-corps de planches découpées et 3 lanternes, consoles sculptées sous le débord de toit ; avec la palette « Manor » (pierre claire, bois miel).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (6,20 ; 6,85 ; -31,40) | — |
| `Lights_2` | (8,20 ; 6,85 ; -27,15) | — |
| `Lights_3` | (13,80 ; 6,85 ; -27,15) | — |

Collisions : dossier `Colliders`, 5 Parts invisibles (Turret_L, Turret_R, Rail_JL, Rail_JR, Rail_End) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Lake", `Style` = "Manor".

## `MET_KitIn_Fireplace_Hanging`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **506** (budget 1200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **5,20 × 10,00 × 5,20 studs** (1,46 × 2,80 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Fireplace_Hanging_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Fireplace_Hanging_Fire_Fire` | 74 | Neon | #FF8A3A | — |
| `MET_KitIn_Fireplace_Hanging_Iron` | 364 | Metal | #2A2D33 | — |
| `MET_KitIn_Fireplace_Hanging_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Pièce du kit intérieur (`MET_KitIn_*`) : se pose au sol, conduit jusqu'à 10 studs (plafond du rez du lac).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fire` | (0,00 ; 2,90 ; 0,00) | — |
| `Mount` | (0,00 ; 10,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hearth) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Chandelier_Crystal`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1266** (budget 1500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,83 × 4,90 × 4,83 studs** (1,35 × 1,37 × 1,35 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Chandelier_Crystal_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Chandelier_Crystal_Brass` | 508 | Metal | #B08D57 | — |
| `MET_KitIn_Chandelier_Crystal_Cream` | 240 | SmoothPlastic | #E6DCC3 | — |
| `MET_KitIn_Chandelier_Crystal_Crystal` | 354 | Glass | #E4F1FA | — |
| `MET_KitIn_Chandelier_Crystal_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_KitIn_Chandelier_Crystal_Light` | 144 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- Pièce du kit intérieur : pivot au bas, accroche au repère `Mount` (plafond) ; pendeloques `Crystal` (Glass, transparence 0,3), bougies `Light` (Neon), aucune PointLight.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Mount` | (0,00 ; 4,90 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Light` | (0,00 ; 1,40 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_Oars_Net`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **492** (budget 800) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **7,69 × 6,09 × 1,11 studs** (2,15 × 1,71 × 0,31 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Oars_Net_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Oars_Net_Float` | 256 | SmoothPlastic | #C8282E | — |
| `MET_KitIn_Oars_Net_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_KitIn_Oars_Net_Rope` | 144 | Fabric | #9C8560 | — |
| `MET_KitIn_Oars_Net_Timber` | 24 | Wood | #4A3020 | — |
| `MET_KitIn_Oars_Net_WoodLight` | 48 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pièce du kit intérieur : décor mural (filet, flotteurs, 2 rames).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Contrat d'assemblage

- Tous les morceaux et habillages du chalet du lac ont **le même pivot** : leur repère `_Anchor` (2 micro-tétraèdres, MeshPart `<Modèle>_Anchor`, à rendre invisible et non collisionnable) force une boîte commune de 84,00 × 60,00 × 64,00 studs (Roblox, de (-42,00 ; 0,00 ; 32,00) à (42,00 ; 60,00 ; -32,00) autour du pivot). Le code pose donc **chaque** modèle avec le même `PivotTo(cfChalet)` : aucun décalage à calculer.
- Ordre d'achat : `MET_LakeChalet_01_Stilts` → `MET_LakeChalet_02_Walls` → `MET_LakeChalet_03_Roof` → `MET_LakeChalet_04_Pontoon` → `MET_LakeChalet_05_FishingHuts` → `MET_LakeChalet_06_Salon`.
- Contrat lisible par le code : `assets/models/chalet_lac/lac_styles.json` (pièces, boîte, chantier, styles, listes de meubles).
- Façade (LookVector du pivot) = −Z Roblox ; positions des repères et des meubles dans le repère du pivot, en studs.
- Le pivot est au niveau de la glace : le chalet se pose avec ses pilotis sur la surface gelée, la rive commence derrière le mur de pierre (repère `Arrive`).
- Chantier (morceau 1) : 4 `MET_SummitChalet_Scaffold_A`, `MET_Refuge_LogPile` et `MET_SummitChalet_Piles_A` (réemplois) ; retirés à l'achat du morceau 3.
- « Maison de verre » : poser `MET_LakeChalet_Style_GlassHouse` et **cacher `MET_LakeChalet_03_Roof`** (attribut `HidePieces` de l'habillage) ; la cheminée (morceau 2) reste. Les galets `LakeLights_Light` sont les lumières dans le lac.
- Morceau 6 : 3e `MET_Chalet_TrailPost` au repère `TrailPost_Lake` ; 3 bannières VIERGES (`Banner_1` à `_3`).
- Nouvelles pièces du kit intérieur (`MET_KitIn_Fireplace_Hanging`, `_Chandelier_Crystal`, `_Oars_Net`) : même convention que les lots B et C (pivot au sol au centre, sauf le lustre : pivot au bas, repère `Mount`).

## Styles extérieurs

Un style extérieur = une **palette** (règles appliquées aux MeshParts des morceaux posés) + un **habillage** facultatif (Model posé au même CFrame) + d'éventuels morceaux cachés ou soulevés.
Règles de palette, dans l'ordre, **la 1re qui correspond gagne** : `match` est cherché (recherche simple, `string.find(nom .. "_", match, 1, true)`) dans le nom de la MeshPart suivi de `_` :
- `tint` : `SurfaceAppearance.Color` (multiplie la texture) pour une pièce texturée ; **non vérifié dans Studio** (à contrôler en qualité haute et basse, sinon repli sur `Part.Color` + matière Wood) ;
- `maps` : reprendre les images d'une autre clé (ex. `WoodLight` = rough_wood, bois clair) avant la teinte, pour éclaircir un bois sombre ;
- `color` : `Part.Color` d'une pièce unie ; `hide` : `Transparency = 1`, `CanCollide`/`CanQuery` faux.

| Style | Gratuit | Habillage | Morceaux cachés | Toit soulevé (studs) | Règles de palette |
|---|---|---|---|---|---|
| Pêcheur (`Fisher`) | oui | — | — | 0,00 | — |
| Maison de verre (`GlassHouse`) | non | `MET_LakeChalet_Style_GlassHouse` | `MET_LakeChalet_03_Roof` | 0,00 | `_Shutters_` → hide True<br>`_WoodDark_` → tint 9C9690 |
| Manoir du lac (`Manor`) | non | `MET_LakeChalet_Style_Manor` | — | 0,00 | `_Stone_` → tint F2ECE0<br>`_Shutters_Timber` → color 2B3A55<br>`_WoodDark_` → maps WoodLight, tint E0B27C |

## Styles intérieurs

Un style intérieur = une liste de pièces du **kit intérieur existant** (lots B et C, `MET_KitIn_*`, déjà exportées) posées dans le repère du pivot (`pos` en studs Roblox, `rotY` en degrés autour de Y), avec recoloration par clé (`recolor` : pour une clé texturée, images de `WoodLight` + `SurfaceAppearance.Color` ; sinon `Part.Color`) et une palette facultative du plancher. Changer de style = détruire la liste précédente, poser la nouvelle.

- **Ponton** (`Pontoon`, gratuit, 18 pièces) : 3 × `MET_KitIn_TableLong`, 6 × `MET_KitIn_BenchLong`, 1 × `MET_KitIn_Stove_Iron`, 2 × `MET_KitIn_Oars_Net`, 3 × `MET_KitIn_Lantern_Storm`, 1 × `MET_KitIn_Buffet`, 1 × `MET_KitIn_Skis_Wall`, 1 × `MET_KitV_Woodpile_4`.
- **Salon panoramique** (`Panorama`, payant, 19 pièces) : 1 × `MET_KitIn_Fireplace_Hanging`, 1 × `MET_KitIn_Rug_8`, 2 × `MET_KitIn_Sofa_Plaid`, 1 × `MET_KitIn_CoffeeTable`, 2 × `MET_KitIn_Armchair_Club`, 2 × `MET_KitIn_Sheepskin`, 2 × `MET_KitIn_FloorLamp`, 2 × `MET_KitIn_Plant_Pot`, 2 × `MET_KitIn_Bookcase`, 1 × `MET_KitIn_TableLong`, 2 × `MET_KitIn_BenchLong`, 1 × `MET_KitIn_Lantern_Storm`.
- **Grand salon des glaces** (`IceHall`, payant, 19 pièces; palette : `_Floor_WoodDark` → EFE3CF) : 2 × `MET_KitIn_Chandelier_Crystal`, 1 × `MET_KitIn_Rug_8`, 2 × `MET_KitIn_Sofa_Plaid`, 2 × `MET_KitIn_Armchair_Club`, 1 × `MET_KitIn_CoffeeTable`, 2 × `MET_KitIn_Sheepskin`, 2 × `MET_KitIn_Plant_Pot`, 2 × `MET_KitIn_FloorLamp`, 2 × `MET_KitIn_Frame_L`, 1 × `MET_KitIn_Bookcase`, 1 × `MET_KitIn_TableLong`, 1 × `MET_KitIn_Lantern_Storm`.

## Économie PS5

Base complète (6 morceaux) : 16 606 triangles, 62 MeshParts ; habillages : maison de verre 1 236, manoir 1 826 ; kit intérieur : 2 264. Aucune nouvelle texture (3 scans CC0 déjà envoyés).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Buildings`) :
   - `FinishImport { name = "MET_LakeChalet_01_Stilts", folder = "Buildings", x = 84, y = 60, z = 64, parts = 8 }`
   - `FinishImport { name = "MET_LakeChalet_02_Walls", folder = "Buildings", x = 84, y = 60, z = 64, parts = 11 }`
   - `FinishImport { name = "MET_LakeChalet_03_Roof", folder = "Buildings", x = 84, y = 60, z = 64, parts = 8 }`
   - `FinishImport { name = "MET_LakeChalet_04_Pontoon", folder = "Buildings", x = 84, y = 60, z = 64, parts = 11 }`
   - `FinishImport { name = "MET_LakeChalet_05_FishingHuts", folder = "Buildings", x = 84, y = 60, z = 64, parts = 12 }`
   - `FinishImport { name = "MET_LakeChalet_06_Salon", folder = "Buildings", x = 84, y = 60, z = 64, parts = 12 }`
   - `FinishImport { name = "MET_LakeChalet_Style_GlassHouse", folder = "Buildings", x = 84, y = 60, z = 64, parts = 9 }`
   - `FinishImport { name = "MET_LakeChalet_Style_Manor", folder = "Buildings", x = 84, y = 60, z = 64, parts = 11 }`
   - `FinishImport { name = "MET_KitIn_Fireplace_Hanging", folder = "KitInterior", x = 5.2, y = 10, z = 5.2, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_Chandelier_Crystal", folder = "KitInterior", x = 4.83, y = 4.9, z = 4.83, parts = 6 }`
   - `FinishImport { name = "MET_KitIn_Oars_Net", folder = "KitInterior", x = 7.69, y = 6.09, z = 1.11, parts = 6 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_lac_gele_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `Pane`, `Oxblood`, `PaintFir`, `Brass`, `Fire`, `Crystal`, `RugRed`, `Float` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé dans Studio ni vérifié en jeu ; aucun code de pose des styles n'existe encore (Lead Luau).
- Glace du lac (Terrain `Ice`) non fournie : à peindre par le Studio Director devant la rive.
- Patineurs, pêcheurs et barista : repères seulement (PNJ existants du jeu à poser par le code).
- Transparence des vitrages (`Pane` 0,45, `Crystal` 0,3) et teintes des styles : non vérifiées dans Studio ; à contrôler en qualité haute et basse.
- Le grand chalet de la comparaison n'a que ses blocs 1 à 3 dans le dépôt (les autres blocs ne sont pas exportés ici) : son emprise est montrée en rouge.

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur du 2026-12-09 09:28 UTC, « Ouiii », pour le lot chalets 2 et 3 + objets Rare)

### Envoi Open Cloud
Statut : **11 envoyés, 11 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image pour ce chalet. Aucun refus, aucun renvoi. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_LakeChalet_01_Stilts` | 77719909297311 |
| `MET_LakeChalet_02_Walls` | 97024406693870 |
| `MET_LakeChalet_03_Roof` | 108060320670017 |
| `MET_LakeChalet_04_Pontoon` | 93237020139088 |
| `MET_LakeChalet_05_FishingHuts` | 131170637449616 |
| `MET_LakeChalet_06_Salon` | 80080612621006 |
| `MET_LakeChalet_Style_GlassHouse` | 123228991579821 |
| `MET_LakeChalet_Style_Manor` | 111067196131392 |
| `MET_KitIn_Fireplace_Hanging` | 117029809588298 |
| `MET_KitIn_Chandelier_Crystal` | 101447969163893 |
| `MET_KitIn_Oars_Net` | 90358779267654 |

`tools/blender/finish_lac_gele_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 355). **Pas vérifié en jeu** (pas de Play) : pose des morceaux et des styles, glace du lac (Terrain) = code et Studio Director plus tard.
- 8 modèles rangés dans `ReplicatedStorage.MET_Assets.Buildings`, 3 dans `ReplicatedStorage.MET_Assets.KitInterior` (29 → 32). `FinishImport` : **11 tailles exactes au centième** (boîte commune 84,00 × 60,00 × 64,00 ; `Fireplace_Hanging` 5,20 × 10,00 × 5,20 ; `Chandelier_Crystal` 4,83 × 4,90 × 4,83 ; `Oars_Net` 7,69 × 6,09 × 1,11), facteur 3,5711 à 3,5714, **MeshParts conformes pour les 11** (98 au total), aucun quart de tour, aucune MeshPart sans clé, rotation d'insertion 0. Lien de package : aucun.
- Finition (`finish_lac_gele_studio.luau`, sur les 11) : sortie `[MET] chalet du lac gelé (chalet 3) : 11 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **22 SurfaceAppearance**, **69 Parts de collision**, **68 repères**, 0 pièce cachée, 0 vitre éteinte ; transparences posées : `Pane` 0,45 (verrière, salon, mur-rideau), `Crystal` 0,3 ; attributs `ChaletId`, `Piece`, `Style`, `HidePieces` posés. Aucune SurfaceAppearance refusée, aucun avertissement. Aucune MeshPart ne collisionne. Couleurs et matières relues par clé : conformes à la fiche.
- **Écart trouvé dans le script de finition (non corrigé, propriétaire : Art)** : 3 collisions ont une taille Z **négative** dans `SPECS` (`-1.150`) : `MET_LakeChalet_04_Pontoon.Colliders.Jetty` (6 × 1,2 × −1,15) et `MET_LakeChalet_Style_Manor.Colliders.Rail_JL` / `Rail_JR` (0,6 × 3,2 × −1,15). Roblox les ramène à **0,001 stud** d'épaisseur : la passerelle entre l'escalier et le bout de la jetée et les 2 garde-corps de la jetée du manoir ne bloquent rien en pratique. `Wall_F_C` (morceau 2) fait 0,01 stud de haut (valeur du script, à confirmer par l'Art). À corriger dans `tools/blender/model_lac_gele.py`, puis remplacer ces 3 Parts (petite modification dans Studio, à faire sur accord).
  - **Corrigé par l'Art (2026-12-09, scripts seulement, Studio non touché)** : `village_kit.Cols.add` remet les coins dans l'ordre (l'escalier de la jetée finit à y = 27,15, après le début du bout de jetée à 26 : la « passerelle » n'existe pas, ces 3 Parts couvrent le bas de l'escalier). Valeurs régénérées dans `finish_lac_gele_studio.luau` (même CFrame, taille positive) : `Jetty` `CFrame.new(11, 0.6, -26.575)`, `Size (6, 1.2, 1.15)` ; `Rail_JL` `CFrame.new(8.2, 2.8, -26.575)`, `Size (0.6, 3.2, 1.15)` ; `Rail_JR` `CFrame.new(13.8, 2.8, -26.575)`, `Size (0.6, 3.2, 1.15)`.
  - `Wall_F_C` : **non voulu** (erreur de l'Art). Remplacé par 2 trumeaux pleins entre les portes-fenêtres centrales et la travée de la verrière : `Wall_F_CL` `CFrame.new(-11.5, 11.4, -13.4)`, `Size (3, 10, 1.2)` et `Wall_F_CR` `CFrame.new(11.5, 11.4, -13.4)`, `Size (3, 10, 1.2)` (repère du pivot du chalet, sans rotation) ; la travée de la verrière reste ouverte jusqu'au morceau 3 (Part `Verriere`). FBX inchangés.
  - **Collisions remplacées dans Studio (version 358)** (2026-12-09, Studio Director, accord du créateur du 2026-12-09 09:51 UTC, « 2. Oui ») : `Jetty` (morceau 4) et `Rail_JL`, `Rail_JR` (manoir) gardés et corrigés en place (même CFrame relatif au pivot, tailles mesurées 6,000 × 1,200 × 1,150 et 0,600 × 3,200 × 1,150) ; `Wall_F_C` supprimé, `Wall_F_CL` (−11,5 ; 11,4 ; −13,4) et `Wall_F_CR` (11,5 ; 11,4 ; −13,4) ajoutés (copies de `Wall_F_ML`, tailles mesurées 3,000 × 10,000 × 1,200, sans rotation). Autres propriétés identiques aux Colliders voisins (Transparency 1, Anchored, CanCollide, CanQuery, CanTouch false, CastShadow false, CollisionGroup Default, Plastic). Colliders : morceau 4 = 19, manoir = 5, morceau 2 = 17. Pas de Play.
- Contrôle visuel : `docs/reports/import-lac-gele-studio-2026-12-09.jpg` (copies sur un sol de glace temporaire, caméra côté −Z = côté lac ; de gauche à droite à l'écran : Manoir du lac (tourelles), Maison de verre (morceau 3 caché, toit plat), Pêcheur ; devant : filet et rames, lustre de cristal, cheminée suspendue). Verrière, ponton, patinoire, cabanes de pêche et salon octogonal du bon côté, rien à l'envers. Copies et sol supprimés après. Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion et de finition : comme le refuge (`InsertService:LoadAsset` dans `MET_ImportStaging`, `FinishImport` tel quel, boucle de finition identique appelée avec les tables du script).
- Aucun objet existant supprimé, renommé ni remplacé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
- Pas fait : glace du lac (Terrain `Ice`), PNJ aux repères, code de pose des morceaux et des styles (Lead).
