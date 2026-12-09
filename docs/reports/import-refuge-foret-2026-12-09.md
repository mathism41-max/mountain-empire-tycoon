# Import — Chalet 2 « Refuge de la forêt » (DEC-092) — 2026-12-09

Statut : **importé dans Studio** le 2026-12-09 (MET_Sandbox, version 355, voir « Résultat de l'import » en fin de fiche) ; pas vérifié en jeu. Préparation : généré, exporté, FBX relu dans Blender.

Chalet 2 de la liste validée (DEC-092, `docs/design/sources/apres-chalet-achats-v3.html`) : **7 morceaux** (fondations, murs en rondins, toit et cheminée, salle commune, relais des raquettes, chenil, poteau du sentier rapide), **3 styles extérieurs** (Rondins bruts gratuit, Cabane de trappeur, Grand lodge) et **3 styles intérieurs** (Salle commune gratuit, Coin du poêle, Scandinave clair) composés avec les kits intérieurs existants.
Taille : boîte commune 72 × 58 × 56 studs (grand chalet : 64 × 48 × 48) ; corps 52 × 34 (grand chalet 44 × 30) ; faîte de la cheminée à 46 studs en style de base (grand chalet : 48 aux cheminées), **56 en Grand lodge**. Le refuge est plus grand en emprise et en volume ; en hauteur, il n'égale le grand chalet qu'en Grand lodge.
Planches : `refuge_etapes.png` (7 états cumulés + emprise comparée), `refuge_styles_ext.png`, `refuge_styles_int.png`, `refuge_sheet.png` (chaque modèle seul, silhouette d'avatar de 5 studs).

## Fichiers

- Script : `tools/blender/model_refuge_foret.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_refuge_foret.py -- . [--no-render]`
- Source : `assets/blender/chalet_refuge/refuge_foret.blend`
- Export : `assets/models/chalet_refuge/refuge_01_foundation.fbx` (74 Ko) → `MET_Refuge_01_Foundation`
- Export : `assets/models/chalet_refuge/refuge_02_logwalls.fbx` (299 Ko) → `MET_Refuge_02_LogWalls`
- Export : `assets/models/chalet_refuge/refuge_03_roof.fbx` (87 Ko) → `MET_Refuge_03_Roof`
- Export : `assets/models/chalet_refuge/refuge_04_commonroom.fbx` (85 Ko) → `MET_Refuge_04_CommonRoom`
- Export : `assets/models/chalet_refuge/refuge_05_snowshoerelay.fbx` (104 Ko) → `MET_Refuge_05_SnowshoeRelay`
- Export : `assets/models/chalet_refuge/refuge_06_kennel.fbx` (134 Ko) → `MET_Refuge_06_Kennel`
- Export : `assets/models/chalet_refuge/chalet_trailpost.fbx` (57 Ko) → `MET_Chalet_TrailPost`
- Export : `assets/models/chalet_refuge/refuge_logpile.fbx` (33 Ko) → `MET_Refuge_LogPile`
- Export : `assets/models/chalet_refuge/refuge_style_trapper.fbx` (112 Ko) → `MET_Refuge_Style_Trapper`
- Export : `assets/models/chalet_refuge/refuge_style_grandlodge.fbx` (231 Ko) → `MET_Refuge_Style_GrandLodge`
- Image de contrôle : `assets/models/chalet_refuge/refuge_etapes.png`
- Image de contrôle : `assets/models/chalet_refuge/refuge_styles_ext.png`
- Image de contrôle : `assets/models/chalet_refuge/refuge_styles_int.png`
- Image de contrôle : `assets/models/chalet_refuge/refuge_sheet.png`
- Finition Studio : `tools/blender/finish_refuge_foret_studio.luau` (généré, non exécuté)

## `MET_Refuge_01_Foundation`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1308** (budget 6000) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_01_Foundation_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_01_Foundation_Concrete` | 48 | Concrete | #9A9A96 | — |
| `MET_Refuge_01_Foundation_Floor_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_01_Foundation_Iron` | 96 | Metal | #2A2D33 | — |
| `MET_Refuge_01_Foundation_Snow` | 352 | Snow | #F4F7FB | — |
| `MET_Refuge_01_Foundation_SnowShade` | 200 | Snow | #C9D6EA | — |
| `MET_Refuge_01_Foundation_Stone` | 304 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Refuge_01_Foundation_Timber` | 204 | Wood | #4A3020 | — |
| `MET_Refuge_01_Foundation_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `Floor` : plancher du rez (bois sombre texturé), teinté par le style intérieur « Scandinave clair ».
- Repères du chantier (le code y pose les copies, puis les retire à l'achat du morceau 3) : `Scaffold_1` à `Scaffold_4` = `MET_SummitChalet_Scaffold_A` (réemploi, LookVector = côté mur du module), `Piles_1` = `MET_Refuge_LogPile`, `Piles_2` = `MET_SummitChalet_Piles_B` (réemploi).
- `Plate_1` (gros œuvre) et `Plate_2` (aménagements) : places proposées des plaques d'achat ; `TrailPost` : poteau du sentier rapide (morceau 7, `MET_Chalet_TrailPost`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Scaffold_1` | (-14,00 ; 0,00 ; 23,40) | LookVector (0 ; 0 ; -1) |
| `Scaffold_2` | (12,00 ; 0,00 ; 23,40) | LookVector (0 ; 0 ; -1) |
| `Scaffold_3` | (-28,40 ; 0,00 ; 8,00) | LookVector (1 ; 0 ; 0) |
| `Scaffold_4` | (19,00 ; 0,00 ; -15,40) | LookVector (0 ; 0 ; 1) |
| `Piles_1` | (-20,00 ; 0,00 ; -21,00) | LookVector (0 ; 0 ; -1) |
| `Piles_2` | (20,50 ; 0,00 ; -21,50) | LookVector (0 ; 0 ; -1) |
| `Plate_1` | (-8,00 ; 0,00 ; -25,00) | LookVector (0 ; 0 ; -1) |
| `Plate_2` | (8,00 ; 0,00 ; -25,00) | LookVector (0 ; 0 ; -1) |
| `TrailPost` | (-30,00 ; 0,00 ; -20,00) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,00 ; 0,00 ; -21,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 7 Parts invisibles (Base, Porch, Step_1, Step_2, Step_3, Cheek_L, Cheek_R) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 1.

## `MET_Refuge_02_LogWalls`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **9048** (budget 10000) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_02_LogWalls_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_02_LogWalls_Fir` | 84 | Grass | #1F3B2D | — |
| `MET_Refuge_02_LogWalls_Glass` | 300 | SmoothPlastic | #FFB65C | — |
| `MET_Refuge_02_LogWalls_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_Refuge_02_LogWalls_Light` | 24 | Neon | #FFB65C | — |
| `MET_Refuge_02_LogWalls_Logs_WoodLight` | 4344 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Refuge_02_LogWalls_Shutters_Timber` | 576 | Wood | #4A3020 | — |
| `MET_Refuge_02_LogWalls_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Refuge_02_LogWalls_Snow` | 832 | Snow | #F4F7FB | — |
| `MET_Refuge_02_LogWalls_SnowShade` | 64 | Snow | #C9D6EA | — |
| `MET_Refuge_02_LogWalls_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Refuge_02_LogWalls_Timber` | 528 | Wood | #4A3020 | — |
| `MET_Refuge_02_LogWalls_WoodDark` | 120 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_02_LogWalls_WoodLight` | 1860 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `Logs` : rondins des murs (bois clair texturé, fil le long du rondin), teintés par les styles extérieurs.
- `Shutters` : volets de la façade (clé `Timber`), recolorés par les styles.
- `Sign` : enseigne VIERGE du porche (SurfaceGui posé par le jeu, DEC-050).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-3,90 ; 6,80 ; -14,05) | — |
| `Lights_2` | (3,90 ; 6,80 ; -14,05) | — |
| `Door_1` | (0,00 ; 3,60 ; -14,20) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 16,00 ; -19,30) | LookVector (0 ; 0 ; -1) |
| `Inside` | (0,00 ; 3,60 ; -9,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 12 Parts invisibles (Wall_F_L, Wall_F_R, Wall_F_Top, Wall_B, Wall_L, Wall_R, Loft_A, Loft_B, PorchPost_L, PorchPost_R, PorchRoof_L, PorchRoof_R) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 2.

## `MET_Refuge_03_Roof`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1660** (budget 10000) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_03_Roof_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_03_Roof_Concrete` | 80 | Concrete | #9A9A96 | — |
| `MET_Refuge_03_Roof_Glass` | 72 | SmoothPlastic | #FFB65C | — |
| `MET_Refuge_03_Roof_Snow` | 364 | Snow | #F4F7FB | — |
| `MET_Refuge_03_Roof_SnowShade` | 416 | Snow | #C9D6EA | — |
| `MET_Refuge_03_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Refuge_03_Roof_Timber` | 276 | Wood | #4A3020 | — |
| `MET_Refuge_03_Roof_WoodDark` | 60 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_03_Roof_WoodLight` | 372 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Tout le morceau est soulevé de `RoofLift` (9,6 studs) par le code quand le style « Grand lodge » est choisi (l'habillage du lodge pose l'étage de rondins en dessous) ; la fumée (`Smoke_1`) suit.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (5,00 ; 45,20 ; 4,00) | LookVector (0 ; 1 ; 0) |
| `RoofTop` | (0,00 ; 40,86 ; 4,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (Roof_B, Roof_F, Chimney) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 3.

## `MET_Refuge_04_CommonRoom`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1502** (budget 6000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_04_CommonRoom_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_04_CommonRoom_Brass` | 168 | Metal | #B08D57 | — |
| `MET_Refuge_04_CommonRoom_Cream` | 212 | SmoothPlastic | #E6DCC3 | — |
| `MET_Refuge_04_CommonRoom_GlassDark` | 168 | Glass | #2B3A4F | — |
| `MET_Refuge_04_CommonRoom_Hearth_Fire` | 12 | Neon | #FF8A3A | — |
| `MET_Refuge_04_CommonRoom_Iron` | 282 | Metal | #2A2D33 | — |
| `MET_Refuge_04_CommonRoom_Light` | 36 | Neon | #FFB65C | — |
| `MET_Refuge_04_CommonRoom_Stone` | 100 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Refuge_04_CommonRoom_Timber` | 72 | Wood | #4A3020 | — |
| `MET_Refuge_04_CommonRoom_WoodDark` | 228 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_04_CommonRoom_WoodLight` | 216 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Aménagement fixe, commun aux 3 styles intérieurs : grand poêle de faïence crème (braises `Hearth_Fire` en Neon, repère `Hearth` pour la lueur et le son), conduit jusqu'aux combles, comptoir et étagères de l'accueil, escalier, 3 lanternes.
- Le mobilier (tables, bancs, fauteuils…) vient des kits intérieurs B et C selon le style : `refuge_styles.json` → `interior`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-14,00 ; 8,85 ; -2,00) | — |
| `Lights_2` | (-14,00 ; 8,85 ; 8,00) | — |
| `Lights_3` | (16,00 ; 8,85 ; -3,00) | — |
| `Hearth` | (5,00 ; 5,70 ; 1,40) | LookVector (0 ; 0 ; -1) |
| `Host` | (-16,00 ; 3,60 ; 18,40) | LookVector (0 ; 0 ; -1) |
| `Counter` | (-16,00 ; 3,60 ; 13,90) | LookVector (0 ; 0 ; 1) |
| `StairTop` | (21,60 ; 13,60 ; 17,90) | LookVector (1 ; 0 ; 0) |
| `Spawn_Inside` | (0,00 ; 3,60 ; -6,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 6 Parts invisibles (Stove, StoveBench_L, StoveBench_R, Flue, Counter, Stairs) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 4.

## `MET_Refuge_05_SnowshoeRelay`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1932** (budget 5000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_05_SnowshoeRelay_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_05_SnowshoeRelay_Arrow_WoodLight` | 32 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Refuge_05_SnowshoeRelay_Bark` | 56 | Wood | #4A3222 | — |
| `MET_Refuge_05_SnowshoeRelay_Iron` | 234 | Metal | #2A2D33 | — |
| `MET_Refuge_05_SnowshoeRelay_Light` | 12 | Neon | #FFB65C | — |
| `MET_Refuge_05_SnowshoeRelay_Rope` | 360 | Fabric | #9C8560 | — |
| `MET_Refuge_05_SnowshoeRelay_Sign_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Refuge_05_SnowshoeRelay_Snow` | 102 | Snow | #F4F7FB | — |
| `MET_Refuge_05_SnowshoeRelay_SnowShade` | 72 | Snow | #C9D6EA | — |
| `MET_Refuge_05_SnowshoeRelay_Timber` | 672 | Wood | #4A3020 | — |
| `MET_Refuge_05_SnowshoeRelay_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_05_SnowshoeRelay_WoodLight` | 360 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `Sign` (enseigne suspendue) et `Arrow` (2 planches fléchées) : VIERGES, textes posés par le jeu.
- Raquettes de bois tressé (cadre `Timber`, tressage `Rope`) : 7 au râtelier mural, 3 sur le comptoir. Repères `Clerk` (loueur), `Queue` (file des randonneurs), `Trailhead` (départ du sentier en raquettes).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Clerk` | (-30,00 ; 0,80 ; 7,80) | LookVector (-1 ; 0 ; 0) |
| `Queue` | (-35,20 ; 0,00 ; 7,80) | LookVector (1 ; 0 ; 0) |
| `Trailhead` | (-34,00 ; 0,00 ; -13,00) | LookVector (-1 ; 0 ; -1) |
| `Sign` | (-35,20 ; 6,80 ; 4,00) | LookVector (-1 ; 0 ; 0) |
| `Lights_1` | (-35,30 ; 7,60 ; -5,40) | — |
| `Rack` | (-26,65 ; 5,00 ; -1,40) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 7 Parts invisibles (Deck, Post_1, Post_2, Post_3, Counter, Bench, Roof) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 5.

## `MET_Refuge_06_Kennel`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2894** (budget 6000) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_06_Kennel_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_06_Kennel_Fabric` | 24 | Fabric | #C8282E | — |
| `MET_Refuge_06_Kennel_Iron` | 72 | Metal | #2A2D33 | — |
| `MET_Refuge_06_Kennel_Rope` | 192 | Fabric | #9C8560 | — |
| `MET_Refuge_06_Kennel_Rubber` | 144 | Rubber | #1C1C1E | — |
| `MET_Refuge_06_Kennel_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Refuge_06_Kennel_Snow` | 634 | Snow | #F4F7FB | — |
| `MET_Refuge_06_Kennel_SnowShade` | 192 | Snow | #C9D6EA | — |
| `MET_Refuge_06_Kennel_Steel` | 112 | Metal | #8E959C | — |
| `MET_Refuge_06_Kennel_Straw` | 220 | Fabric | #C9A45E | — |
| `MET_Refuge_06_Kennel_Timber` | 576 | Wood | #4A3020 | — |
| `MET_Refuge_06_Kennel_WoodDark` | 36 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_06_Kennel_WoodLight` | 640 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chiens : modèles `MET_Animal_SledDog_{Lying,Sitting,Standing}` (fiche `import-sled-dogs-2026-12-09.md`), posés par le code aux repères `Dog_1` à `Dog_8` (`PivotTo` du repère) : 4 devant les portes (assis, couché, assis, couché), 4 entre la ligne d'attache et les niches, tournés vers le traîneau (debout, assis, debout, couché).
- `Sign` : panneau VIERGE des balades (planche 41 : « Balades en traîneau » et prix posés par SurfaceGui).
- Repères `Sled` (traîneau de balade), `RideStart` (départ vers le village), `Musher` (meneur).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Dog_1` | (30,50 ; 0,00 ; 23,30) | LookVector (-1 ; 0 ; 0) |
| `Dog_2` | (29,95 ; 0,00 ; 15,60) | LookVector (-1 ; 0 ; 0) |
| `Dog_3` | (30,50 ; 0,00 ; 10,30) | LookVector (-1 ; 0 ; 0) |
| `Dog_4` | (29,95 ; 0,00 ; 3,80) | LookVector (-1 ; 0 ; 0) |
| `Dog_5` | (30,40 ; 0,00 ; 19,50) | LookVector (0 ; 0 ; -1) |
| `Dog_6` | (30,40 ; 0,00 ; 13,00) | LookVector (0 ; 0 ; -1) |
| `Dog_7` | (30,40 ; 0,00 ; 6,75) | LookVector (0 ; 0 ; -1) |
| `Dog_8` | (30,40 ; 0,00 ; -0,75) | LookVector (0 ; 0 ; -1) |
| `Sled` | (31,20 ; 0,00 ; -6,40) | LookVector (0 ; 0 ; -1) |
| `RideStart` | (31,20 ; 0,00 ; -14,00) | LookVector (0 ; 0 ; -1) |
| `Musher` | (33,60 ; 0,00 ; -3,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (33,60 ; 3,60 ; -9,85) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 13 Parts invisibles (Niche_1, Niche_2, Niche_3, Niche_4, Sled, Sign, Barrel, Straw, Stake_1, Stake_2, Stake_3, Stake_4, Stake_5) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 6.

## `MET_Chalet_TrailPost`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **578** (budget 1500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **8,40 × 9,90 × 5,00 studs** (2,35 × 2,77 × 1,40 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Chalet_TrailPost_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Chalet_TrailPost_Glow_Glow` | 76 | Neon | #6FD0FF | — |
| `MET_Chalet_TrailPost_Iron` | 102 | Metal | #2A2D33 | — |
| `MET_Chalet_TrailPost_Light` | 12 | Neon | #FFB65C | — |
| `MET_Chalet_TrailPost_Sign_WoodLight` | 16 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Chalet_TrailPost_Snow` | 94 | Snow | #F4F7FB | — |
| `MET_Chalet_TrailPost_Stone` | 112 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Chalet_TrailPost_Timber` | 122 | Wood | #4A3020 | — |
| `MET_Chalet_TrailPost_WoodLight` | 36 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Morceau 7 = **deux copies** de ce modèle : une au repère `TrailPost` du refuge (morceau 1), une près du grand chalet (place à choisir par le Lead) ; le chalet du lac gelé en ajoute une 3e (son morceau 6).
- `Glow_Glow` : anneau de Lueur au sol (Neon #6FD0FF, la couleur de guidage) ; repère `Teleport` = où l'avatar arrive ; `Sign` : planche fléchée VIERGE (nom de la destination posé par le jeu).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Teleport` | (0,00 ; 0,00 ; -3,20) | LookVector (0 ; 0 ; -1) |
| `Light` | (-1,60 ; 6,20 ; 0,00) | — |
| `Sign` | (2,00 ; 6,90 ; -0,12) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Post, Base) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Piece` = 7.

## `MET_Refuge_LogPile`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **292** (budget 1500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **14,28 × 3,35 × 4,00 studs** (4,00 × 0,94 × 1,12 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_LogPile_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_LogPile_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Refuge_LogPile_Timber` | 24 | Wood | #4A3020 | — |
| `MET_Refuge_LogPile_WoodLight` | 216 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pose au repère `Piles_1` du morceau 1, retiré avec les échafaudages à l'achat du morceau 3.

Collisions : dossier `Colliders`, 1 Parts invisibles (Pile) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge".

## `MET_Refuge_Style_Trapper`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2120** (budget 6000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_Style_Trapper_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_Style_Trapper_Bark` | 600 | Wood | #4A3222 | — |
| `MET_Refuge_Style_Trapper_Bone` | 156 | SmoothPlastic | #D8CBB0 | — |
| `MET_Refuge_Style_Trapper_Fur` | 136 | Fabric | #6E5A46 | — |
| `MET_Refuge_Style_Trapper_Hide` | 156 | Leather | #B48A5E | — |
| `MET_Refuge_Style_Trapper_Iron` | 624 | Metal | #2A2D33 | — |
| `MET_Refuge_Style_Trapper_Lamp_Light` | 112 | Neon | #FFB65C | — |
| `MET_Refuge_Style_Trapper_Rope` | 72 | Fabric | #9C8560 | — |
| `MET_Refuge_Style_Trapper_Snow` | 88 | Snow | #F4F7FB | — |
| `MET_Refuge_Style_Trapper_Timber` | 96 | Wood | #4A3020 | — |
| `MET_Refuge_Style_Trapper_WoodDark` | 36 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Refuge_Style_Trapper_WoodLight` | 36 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Habillage du style « Cabane de trappeur » : 3 peaux tendues sur cadres de perches (`Hide`), 4 peaux suspendues au porche et 2 jetées (`Fur`), bois de cerf sur le pignon du porche (`Bone`), 4 lanternes à pétrole (verre `Lamp_Light`, repères `Lamp_1` à `Lamp_4`), raquettes anciennes croisées, banc en rondin, tonneau, 2 piles de bois.
- Se combine avec la palette « Trapper » (rondins grisés, bois brut sombre, volets presque noirs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lamp_1` | (-10,40 ; 9,90 ; -19,20) | — |
| `Lamp_2` | (10,40 ; 9,90 ; -19,20) | — |
| `Lamp_3` | (-25,20 ; 9,30 ; -14,00) | — |
| `Lamp_4` | (25,20 ; 9,30 ; -14,00) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (Bench, Barrel, Wood_L, Wood_R) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Style` = "Trapper".

## `MET_Refuge_Style_GrandLodge`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **8816** (budget 10000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **72,00 × 58,00 × 56,00 studs** (20,16 × 16,24 × 15,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Refuge_Style_GrandLodge_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Refuge_Style_GrandLodge_Glass` | 156 | SmoothPlastic | #FFB65C | — |
| `MET_Refuge_Style_GrandLodge_Logs_WoodLight` | 2252 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Refuge_Style_GrandLodge_Snow` | 472 | Snow | #F4F7FB | — |
| `MET_Refuge_Style_GrandLodge_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Refuge_Style_GrandLodge_Timber` | 1020 | Wood | #4A3020 | — |
| `MET_Refuge_Style_GrandLodge_WoodLight` | 4896 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Habillage du style « Grand lodge » : 8 rangs de rondins de plus (2e étage, même entailles que le morceau 2), **grande baie** de 16,8 × 8,4 en façade, balcon de 3,2 tout autour à 24 studs (planches découpées en façade et sur les côtés, lisses à l'arrière), consoles, conduit de cheminée de l'étage ajouté.
- Attribut `RoofLift` = 9.6 : le code soulève le morceau 3 (toit, lucarne, cheminée, `Smoke_1`) d'autant ; il revient à 0 avec les deux autres styles.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `BayGlow` | (0,00 ; 28,40 ; -12,40) | LookVector (0 ; 0 ; -1) |
| `Balcony_F` | (0,00 ; 24,00 ; -14,60) | LookVector (0 ; 0 ; -1) |
| `Balcony_L` | (-27,60 ; 24,00 ; 4,00) | LookVector (-1 ; 0 ; 0) |
| `Balcony_R` | (27,60 ; 24,00 ; 4,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 13 Parts invisibles (Wall_F, Wall_B, Wall_L, Wall_R, Floor_Up, Bal_F, Bal_B, Bal_L, Bal_R, Rail_F, Rail_B, Rail_L, Rail_R) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChaletId` = "Refuge", `Style` = "GrandLodge", `RoofLift` = 9.6.

## Contrat d'assemblage

- Tous les morceaux et habillages du refuge ont **le même pivot** : leur repère `_Anchor` (2 micro-tétraèdres, MeshPart `<Modèle>_Anchor`, à rendre invisible et non collisionnable) force une boîte commune de 72,00 × 58,00 × 56,00 studs (Roblox, de (-36,00 ; 0,00 ; 28,00) à (36,00 ; 58,00 ; -28,00) autour du pivot). Le code pose donc **chaque** modèle avec le même `PivotTo(cfChalet)` : aucun décalage à calculer.
- Ordre d'achat : `MET_Refuge_01_Foundation` → `MET_Refuge_02_LogWalls` → `MET_Refuge_03_Roof` → `MET_Refuge_04_CommonRoom` → `MET_Refuge_05_SnowshoeRelay` → `MET_Refuge_06_Kennel` → `MET_Chalet_TrailPost`.
- Contrat lisible par le code : `assets/models/chalet_refuge/refuge_styles.json` (pièces, boîte, chantier, styles, listes de meubles).
- Façade (LookVector du pivot) = −Z Roblox ; positions des repères et des meubles dans le repère du pivot, en studs.
- Chantier (morceau 1) : 4 `MET_SummitChalet_Scaffold_A` aux repères `Scaffold_1` à `_4`, `MET_Refuge_LogPile` et `MET_SummitChalet_Piles_B` aux repères `Piles_1`, `Piles_2` ; **retirés à l'achat du morceau 3**.
- « Grand lodge » : poser l'habillage `MET_Refuge_Style_GrandLodge` (étage de rondins, baie, balcon) et **soulever `MET_Refuge_03_Roof` de 9,6 studs** (attribut `RoofLift` sur l'habillage) ; sa collision suit (même Model).
- Morceau 7 : `MET_Chalet_TrailPost` est un modèle autonome (pivot au pied, repère `Teleport`), posé au repère `TrailPost` du morceau 1 ; il resservira pour le chalet du lac (repère `TrailPost` et `TrailPost_Lake`).
- Chiens de traîneau : modèles à part `MET_Animal_SledDog_{Lying,Sitting,Standing}` (fiche `import-sled-dogs-2026-12-09.md`), posés aux repères `Dog_1` à `_8` ; repères `Sled`, `RideStart`, `Musher` du chenil.

## Styles extérieurs

Un style extérieur = une **palette** (règles appliquées aux MeshParts des morceaux posés) + un **habillage** facultatif (Model posé au même CFrame) + d'éventuels morceaux cachés ou soulevés.
Règles de palette, dans l'ordre, **la 1re qui correspond gagne** : `match` est cherché (recherche simple, `string.find(nom .. "_", match, 1, true)`) dans le nom de la MeshPart suivi de `_` :
- `tint` : `SurfaceAppearance.Color` (multiplie la texture) pour une pièce texturée ; **non vérifié dans Studio** (à contrôler en qualité haute et basse, sinon repli sur `Part.Color` + matière Wood) ;
- `maps` : reprendre les images d'une autre clé (ex. `WoodLight` = rough_wood, bois clair) avant la teinte, pour éclaircir un bois sombre ;
- `color` : `Part.Color` d'une pièce unie ; `hide` : `Transparency = 1`, `CanCollide`/`CanQuery` faux.

| Style | Gratuit | Habillage | Morceaux cachés | Toit soulevé (studs) | Règles de palette |
|---|---|---|---|---|---|
| Rondins bruts (`RusticLogs`) | oui | — | — | 0,00 | — |
| Cabane de trappeur (`Trapper`) | non | `MET_Refuge_Style_Trapper` | — | 0,00 | `_Logs_WoodLight` → tint 7C6A58<br>`_Shutters_Timber` → color 2E241C<br>`_Stone_` → tint 8C8780<br>`_WoodLight_` → tint 9A8A78<br>`_WoodDark_` → tint 8A7A6A |
| Grand lodge (`GrandLodge`) | non | `MET_Refuge_Style_GrandLodge` | — | 9,60 | `_Logs_WoodLight` → tint F4CB94<br>`_Shutters_Timber` → color 3C6B4E<br>`_Stone_` → tint E8E2D6<br>`_Timber_` → color 5A3A24 |

## Styles intérieurs

Un style intérieur = une liste de pièces du **kit intérieur existant** (lots B et C, `MET_KitIn_*`, déjà exportées) posées dans le repère du pivot (`pos` en studs Roblox, `rotY` en degrés autour de Y), avec recoloration par clé (`recolor` : pour une clé texturée, images de `WoodLight` + `SurfaceAppearance.Color` ; sinon `Part.Color`) et une palette facultative du plancher. Changer de style = détruire la liste précédente, poser la nouvelle.

- **Salle commune** (`CommonRoom`, gratuit, 18 pièces) : 3 × `MET_KitIn_TableLong`, 6 × `MET_KitIn_BenchLong`, 2 × `MET_KitIn_Chandelier_Antler`, 1 × `MET_KitIn_Lantern_Storm`, 2 × `MET_KitIn_BootRack`, 2 × `MET_KitIn_Skis_Wall`, 1 × `MET_KitIn_Bookcase`, 1 × `MET_KitIn_Buffet`.
- **Coin du poêle** (`StoveCorner`, payant, 27 pièces) : 2 × `MET_KitIn_BenchLong`, 3 × `MET_KitIn_Sheepskin`, 3 × `MET_KitIn_Armchair_Club`, 1 × `MET_KitV_Plaid`, 1 × `MET_KitIn_Rug_8`, 1 × `MET_KitIn_CoffeeTable`, 1 × `MET_KitIn_Sofa_Plaid`, 3 × `MET_KitV_Woodpile_4`, 3 × `MET_KitIn_Lantern_Storm`, 1 × `MET_KitIn_Skis_Wall`, 1 × `MET_KitIn_TableLong`, 6 × `MET_KitIn_Chair_Inn`, 1 × `MET_KitIn_Buffet`.
- **Scandinave clair** (`Scandi`, payant, 23 pièces; palette : `_Floor_WoodDark` → F2DEC0) : 1 × `MET_KitIn_Rug_8`, 2 × `MET_KitIn_Sofa_Plaid`, 1 × `MET_KitIn_CoffeeTable`, 1 × `MET_KitIn_Armchair_Club`, 2 × `MET_KitIn_Sheepskin`, 2 × `MET_KitIn_FloorLamp`, 3 × `MET_KitIn_Plant_Pot`, 1 × `MET_KitIn_Bookcase`, 2 × `MET_KitIn_Frame_L`, 1 × `MET_KitIn_TableLong`, 6 × `MET_KitIn_Chair_Inn`, 1 × `MET_KitIn_Lantern_Storm`.

## Économie PS5

Base complète (6 morceaux + poteau) : 18 922 triangles, 77 MeshParts ; habillages : trappeur 2 120, lodge 8 816. Textures : uniquement les 3 scans CC0 déjà envoyés (wood_plank_wall, rough_wood, rustic_stone_wall_02) ; aucune nouvelle image. Les styles intérieurs réemploient les MeshParts du kit (mêmes MeshId : instances partagées).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Buildings`) :
   - `FinishImport { name = "MET_Refuge_01_Foundation", folder = "Buildings", x = 72, y = 58, z = 56, parts = 9 }`
   - `FinishImport { name = "MET_Refuge_02_LogWalls", folder = "Buildings", x = 72, y = 58, z = 56, parts = 14 }`
   - `FinishImport { name = "MET_Refuge_03_Roof", folder = "Buildings", x = 72, y = 58, z = 56, parts = 9 }`
   - `FinishImport { name = "MET_Refuge_04_CommonRoom", folder = "Buildings", x = 72, y = 58, z = 56, parts = 11 }`
   - `FinishImport { name = "MET_Refuge_05_SnowshoeRelay", folder = "Buildings", x = 72, y = 58, z = 56, parts = 12 }`
   - `FinishImport { name = "MET_Refuge_06_Kennel", folder = "Buildings", x = 72, y = 58, z = 56, parts = 13 }`
   - `FinishImport { name = "MET_Chalet_TrailPost", folder = "Buildings", x = 8.4, y = 9.9, z = 5, parts = 9 }`
   - `FinishImport { name = "MET_Refuge_LogPile", folder = "Buildings", x = 14.28, y = 3.35, z = 4, parts = 4 }`
   - `FinishImport { name = "MET_Refuge_Style_Trapper", folder = "Buildings", x = 72, y = 58, z = 56, parts = 12 }`
   - `FinishImport { name = "MET_Refuge_Style_GrandLodge", folder = "Buildings", x = 72, y = 58, z = 56, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_refuge_foret_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `Hide`, `Fur`, `Bone`, `Brass`, `Straw`, `Fire` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé dans Studio ni vérifié en jeu ; aucun code de pose des styles n'existe encore (Lead Luau).
- `SurfaceAppearance.Color` (teintes des styles) : rendu Blender par multiplication, **non vérifié dans Studio**.
- Chiens : modélisés par l'Art dans un lot à part (fiche `import-sled-dogs-2026-12-09.md`), statiques ; repères `Dog_*` déplacés le 2026-12-09 pour ces modèles.
- Hauteur du style de base (46) un peu sous les cheminées du grand chalet (48) : si le créateur veut un refuge plus haut dès la base, monter la pente du toit (42° → 48°) ou une rangée de rondins de plus.

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur du 2026-12-09 09:28 UTC, « Ouiii », pour le lot chalets 2 et 3 + objets Rare)

### Envoi Open Cloud
Statut : **10 envoyés, 10 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image pour ce chalet. Aucun refus, aucun renvoi. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_Refuge_01_Foundation` | 80513813558829 |
| `MET_Refuge_02_LogWalls` | 134918270971222 |
| `MET_Refuge_03_Roof` | 114054890956859 |
| `MET_Refuge_04_CommonRoom` | 135916174900468 |
| `MET_Refuge_05_SnowshoeRelay` | 73954251042226 |
| `MET_Refuge_06_Kennel` | 124481654638813 |
| `MET_Chalet_TrailPost` | 129273291775488 |
| `MET_Refuge_LogPile` | 102870377405259 |
| `MET_Refuge_Style_Trapper` | 96403877530718 |
| `MET_Refuge_Style_GrandLodge` | 96044999047050 |

`tools/blender/finish_refuge_foret_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 355). **Pas vérifié en jeu** (pas de Play) : pose des morceaux, styles et chantier = code (Lead).
- Les 10 modèles sont rangés dans `ReplicatedStorage.MET_Assets.Buildings` (dossier existant, 25 → 43 modèles avec le chalet du lac). `FinishImport` : **10 tailles exactes au centième** (boîte commune 72,00 × 58,00 × 56,00 ; `TrailPost` 8,40 × 9,90 × 5,00 ; `LogPile` 14,28 × 3,35 × 4,00), facteur 3,5714 pour les 10, **MeshParts conformes pour les 10** (100 au total), aucun quart de tour, aucune MeshPart sans clé, rotation d'insertion 0. Lien de package : aucun (voir mode d'insertion).
- Finition (`finish_refuge_foret_studio.luau`, sur les 10) : sortie `[MET] refuge de la forêt (chalet 2) : 10 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **30 SurfaceAppearance**, **68 Parts de collision**, **54 repères**, 0 pièce cachée, 0 vitre éteinte, attributs `ChaletId`, `Piece`, `Style`, `RoofLift` posés. Aucune SurfaceAppearance refusée, aucun avertissement. Aucune MeshPart ne collisionne (contrôle sur les 211 MeshParts du lot). Couleurs et matières relues par clé dans Studio : conformes au tableau de la fiche.
- Contrôle visuel : `docs/reports/import-refuge-foret-studio-2026-12-09.jpg` (copies sur un sol de neige temporaire, caméra côté −Z ; de gauche à droite à l'écran : Grand lodge (habillage + toit soulevé de 9,6), Cabane de trappeur, Rondins bruts avec poteau du sentier rapide et pile de bûches). Façades (porche, portes, enseigne) vers −Z, rien à l'envers, textures de bois visibles, toit soulevé bien posé sur l'étage du lodge. Copies et sol supprimés après. Une seule capture (qualité d'édition par défaut, pas de paire haute/basse : je n'ai pas changé le réglage de qualité de Studio). Teintes de styles (`SurfaceAppearance.Color`) non testées : aucun code de style n'existe encore.
- Mode d'insertion : `InsertService:LoadAsset` dans `execute_luau` (Édition), comme les lots F à K (contrôle d'équivalence avec `insert_asset` déjà fait sur `Lamp_Classic`), dans `Workspace.MET_ImportStaging`. `FinishImport` (copie Studio identique à `tools/studio/FinishImport.luau`, 5973 octets) appliqué tel quel, demi-tour de façade compris.
- Mode d'exécution de la finition : la boucle de finition (identique ligne à ligne dans les 3 scripts de ce lot) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS`, `EXTRA` et `MAPS` du script (mêmes valeurs, écriture compacte) et la liste des 10 modèles au lieu de la sélection. Même résultat que le collage du fichier entier.
- Aucun objet existant supprimé, renommé ni remplacé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
- Pas fait : chiens de traîneau (non modélisés), code de pose des morceaux, styles extérieurs et intérieurs (Lead).
