# Import — Maisons des quartiers de renommée (paliers 6 à 10) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, DEC-098 point 4 (quartiers de renommée, `docs/design/MODELES_STATION.md` §9 bis ; noms de la narration retenus le 2026-12-09). Variantes de `MET_Village_HouseSleeping` (même famille : rez de pierre ou d'enduit, étage en madriers, toit enneigé, volets, cheminée), allégées pour tenir le budget PS5, avec une version lointaine pour chacune.

## Fichiers

- Script : `tools/blender/model_quarter_houses.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_quarter_houses.py -- . [--no-render]`
- Source : `assets/blender/village/quarter_houses.blend`
- Export : `assets/models/village/quarter_q6_a.fbx` (70 Ko) → `MET_Village_Quarter6_A`
- Export : `assets/models/village/quarter_q6_a_far.fbx` (31 Ko) → `MET_Village_Quarter6_A_Far`
- Export : `assets/models/village/quarter_q6_b.fbx` (70 Ko) → `MET_Village_Quarter6_B`
- Export : `assets/models/village/quarter_q6_b_far.fbx` (31 Ko) → `MET_Village_Quarter6_B_Far`
- Export : `assets/models/village/quarter_q7_a.fbx` (70 Ko) → `MET_Village_Quarter7_A`
- Export : `assets/models/village/quarter_q7_a_far.fbx` (31 Ko) → `MET_Village_Quarter7_A_Far`
- Export : `assets/models/village/quarter_q7_b.fbx` (70 Ko) → `MET_Village_Quarter7_B`
- Export : `assets/models/village/quarter_q7_b_far.fbx` (31 Ko) → `MET_Village_Quarter7_B_Far`
- Export : `assets/models/village/quarter_q8_a.fbx` (74 Ko) → `MET_Village_Quarter8_A`
- Export : `assets/models/village/quarter_q8_a_far.fbx` (31 Ko) → `MET_Village_Quarter8_A_Far`
- Export : `assets/models/village/quarter_q8_b.fbx` (74 Ko) → `MET_Village_Quarter8_B`
- Export : `assets/models/village/quarter_q8_b_far.fbx` (31 Ko) → `MET_Village_Quarter8_B_Far`
- Export : `assets/models/village/quarter_q9_a.fbx` (67 Ko) → `MET_Village_Quarter9_A`
- Export : `assets/models/village/quarter_q9_a_far.fbx` (27 Ko) → `MET_Village_Quarter9_A_Far`
- Export : `assets/models/village/quarter_q9_b.fbx` (67 Ko) → `MET_Village_Quarter9_B`
- Export : `assets/models/village/quarter_q9_b_far.fbx` (27 Ko) → `MET_Village_Quarter9_B_Far`
- Export : `assets/models/village/quarter_q10_a.fbx` (68 Ko) → `MET_Village_Quarter10_A`
- Export : `assets/models/village/quarter_q10_a_far.fbx` (30 Ko) → `MET_Village_Quarter10_A_Far`
- Export : `assets/models/village/quarter_q10_b.fbx` (69 Ko) → `MET_Village_Quarter10_B`
- Export : `assets/models/village/quarter_q10_b_far.fbx` (31 Ko) → `MET_Village_Quarter10_B_Far`
- Image de contrôle : `assets/models/village/quarter_houses_sheet.png`
- Finition Studio : `tools/blender/finish_quarter_houses_studio.luau` (généré, non exécuté)

## `MET_Village_Quarter6_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **632** (budget 800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter6_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter6_A_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter6_A_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter6_A_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter6_A_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter6_A_Shutters_PaintSorb` | 72 | Wood | #A8322A | — |
| `MET_Village_Quarter6_A_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter6_A_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter6_A_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter6_A_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Quarter6_A_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter6_A_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Les Sorbiers (palier 6), silhouette A : faîtage parallèle à la rue. Volets `PaintSorb` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (3,38 ; 20,20 ; 2,28) | — |
| `Door` | (-4,50 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 6, `Variant` = "A".

## `MET_Village_Quarter6_A_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter6_A_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter6_A_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter6_A_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter6_A_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter6_A_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter6_A` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 6, `Variant` = "A", `Lod` = "Far".

## `MET_Village_Quarter6_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **632** (budget 800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter6_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter6_B_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter6_B_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter6_B_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter6_B_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter6_B_Shutters_PaintSorb` | 72 | Wood | #A8322A | — |
| `MET_Village_Quarter6_B_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter6_B_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter6_B_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter6_B_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Quarter6_B_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter6_B_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Les Sorbiers (palier 6), silhouette B : pignon sur rue. Volets `PaintSorb` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (2,62 ; 20,20 ; 2,92) | — |
| `Door` | (0,00 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 6, `Variant` = "B".

## `MET_Village_Quarter6_B_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter6_B_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter6_B_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter6_B_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter6_B_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter6_B_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter6_B` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 6, `Variant` = "B", `Lod` = "Far".

## `MET_Village_Quarter7_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter7_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter7_A_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter7_A_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter7_A_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter7_A_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter7_A_Shutters_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Quarter7_A_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter7_A_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter7_A_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter7_A_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Quarter7_A_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter7_A_WoodLight` | 132 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Les Balcons (palier 7), silhouette A : faîtage parallèle à la rue. Volets `WoodLight` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (3,38 ; 20,20 ; 2,28) | — |
| `Door` | (-4,50 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 7, `Variant` = "A".

## `MET_Village_Quarter7_A_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter7_A_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter7_A_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter7_A_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter7_A_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter7_A_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter7_A` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 7, `Variant` = "A", `Lod` = "Far".

## `MET_Village_Quarter7_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter7_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter7_B_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter7_B_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter7_B_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter7_B_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter7_B_Shutters_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Quarter7_B_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter7_B_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter7_B_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter7_B_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Quarter7_B_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter7_B_WoodLight` | 132 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Les Balcons (palier 7), silhouette B : pignon sur rue. Volets `WoodLight` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (2,62 ; 20,20 ; 2,92) | — |
| `Door` | (0,00 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 7, `Variant` = "B".

## `MET_Village_Quarter7_B_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter7_B_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter7_B_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter7_B_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter7_B_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter7_B_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter7_B` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 7, `Variant` = "B", `Lod` = "Far".

## `MET_Village_Quarter8_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **632** (budget 800) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter8_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter8_A_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter8_A_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter8_A_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter8_A_Plaster` | 12 | Plaster | #ECE6DA | — |
| `MET_Village_Quarter8_A_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter8_A_Shutters_PaintBerry` | 72 | Wood | #44507E | — |
| `MET_Village_Quarter8_A_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter8_A_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter8_A_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter8_A_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Quarter8_A_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter8_A_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Les Myrtilles (palier 8), silhouette A : faîtage parallèle à la rue. Volets `PaintBerry` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (3,38 ; 20,20 ; 2,28) | — |
| `Door` | (-4,50 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 8, `Variant` = "A".

## `MET_Village_Quarter8_A_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter8_A_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter8_A_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter8_A_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter8_A_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter8_A_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter8_A` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 8, `Variant` = "A", `Lod` = "Far".

## `MET_Village_Quarter8_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **632** (budget 800) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter8_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter8_B_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter8_B_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter8_B_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter8_B_Plaster` | 12 | Plaster | #ECE6DA | — |
| `MET_Village_Quarter8_B_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter8_B_Shutters_PaintBerry` | 72 | Wood | #44507E | — |
| `MET_Village_Quarter8_B_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter8_B_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter8_B_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter8_B_Timber` | 48 | Wood | #4A3020 | — |
| `MET_Village_Quarter8_B_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter8_B_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Les Myrtilles (palier 8), silhouette B : pignon sur rue. Volets `PaintBerry` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (2,62 ; 20,20 ; 2,92) | — |
| `Door` | (0,00 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 8, `Variant` = "B".

## `MET_Village_Quarter8_B_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter8_B_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter8_B_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter8_B_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter8_B_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter8_B_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter8_B` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 8, `Variant` = "B", `Lod` = "Far".

## `MET_Village_Quarter9_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 800) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter9_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter9_A_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter9_A_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter9_A_Iron` | 36 | Metal | #2A2D33 | — |
| `MET_Village_Quarter9_A_Roof` | 100 | Slate | #3B3F46 | — |
| `MET_Village_Quarter9_A_Shutters_Timber` | 72 | Wood | #4A3020 | — |
| `MET_Village_Quarter9_A_Snow` | 176 | Snow | #F4F7FB | — |
| `MET_Village_Quarter9_A_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter9_A_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter9_A_Timber` | 68 | Wood | #4A3020 | — |
| `MET_Village_Quarter9_A_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Le Quartier du train (palier 9), silhouette A : faîtage parallèle à la rue. Volets `Timber` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (3,38 ; 20,20 ; 2,28) | — |
| `Door` | (-4,50 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 9, `Variant` = "A".

## `MET_Village_Quarter9_A_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter9_A_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter9_A_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter9_A_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter9_A_Far_Timber` | 32 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter9_A` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 9, `Variant` = "A", `Lod` = "Far".

## `MET_Village_Quarter9_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 800) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter9_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter9_B_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter9_B_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter9_B_Iron` | 36 | Metal | #2A2D33 | — |
| `MET_Village_Quarter9_B_Roof` | 100 | Slate | #3B3F46 | — |
| `MET_Village_Quarter9_B_Shutters_Timber` | 72 | Wood | #4A3020 | — |
| `MET_Village_Quarter9_B_Snow` | 176 | Snow | #F4F7FB | — |
| `MET_Village_Quarter9_B_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter9_B_Stone` | 36 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter9_B_Timber` | 68 | Wood | #4A3020 | — |
| `MET_Village_Quarter9_B_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Le Quartier du train (palier 9), silhouette B : pignon sur rue. Volets `Timber` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (2,62 ; 20,20 ; 2,92) | — |
| `Door` | (0,00 ; 0,00 ; -8,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 9, `Variant` = "B".

## `MET_Village_Quarter9_B_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **84** (budget 140) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter9_B_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter9_B_Far_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter9_B_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter9_B_Far_Timber` | 32 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter9_B` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 9, `Variant` = "B", `Lod` = "Far".

## `MET_Village_Quarter10_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **536** (budget 800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter10_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter10_A_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter10_A_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter10_A_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter10_A_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter10_A_Shutters_PaintMeadow` | 48 | Wood | #4E7347 | — |
| `MET_Village_Quarter10_A_Snow` | 152 | Snow | #F4F7FB | — |
| `MET_Village_Quarter10_A_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter10_A_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter10_A_Timber` | 36 | Wood | #4A3020 | — |
| `MET_Village_Quarter10_A_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter10_A_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Le Pré d'Émile (palier 10), silhouette A : faîtage parallèle à la rue. Volets `PaintMeadow` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (4,05 ; 14,97 ; 2,10) | — |
| `Door` | (-6,00 ; 0,00 ; -8,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 10, `Variant` = "A".

## `MET_Village_Quarter10_A_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **60** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter10_A_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter10_A_Far_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter10_A_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter10_A_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter10_A_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter10_A` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 10, `Variant` = "A", `Lod` = "Far".

## `MET_Village_Quarter10_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **572** (budget 800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter10_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter10_B_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_Village_Quarter10_B_Glass` | 48 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter10_B_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Village_Quarter10_B_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Quarter10_B_Shutters_PaintMeadow` | 48 | Wood | #4E7347 | — |
| `MET_Village_Quarter10_B_Snow` | 164 | Snow | #F4F7FB | — |
| `MET_Village_Quarter10_B_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Village_Quarter10_B_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Quarter10_B_Timber` | 36 | Wood | #4A3020 | — |
| `MET_Village_Quarter10_B_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Quarter10_B_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Le Pré d'Émile (palier 10), silhouette B : pignon sur rue. Volets `PaintMeadow` (groupe `Shutters`, fixes). `_Glass` : fenêtres et imposte, lueur chaude par la finition (aucune PointLight). `Smoke_1` : sortie de cheminée ; `Door` : devant la porte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (2,45 ; 15,55 ; 3,38) | — |
| `Door` | (0,00 ; 0,00 ; -9,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 10, `Variant` = "B".

## `MET_Village_Quarter10_B_Far`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **72** (budget 140) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **24,00 × 20,00 × 24,00 studs** (6,72 × 5,60 × 6,72 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Quarter10_B_Far_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Quarter10_B_Far_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Quarter10_B_Far_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Village_Quarter10_B_Far_Timber` | 12 | Wood | #4A3020 | — |
| `MET_Village_Quarter10_B_Far_WoodDark` | 20 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Version lointaine de `MET_Village_Quarter10_B` : mêmes boîte et pivot, aucune collision (la maison proche garde la sienne).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Quarter` = 10, `Variant` = "B", `Lod` = "Far".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|
| `MET_Village_Quarter6_A` | 24,00 × 20,00 × 24,00 | 632 / 800 | 12 |
| `MET_Village_Quarter6_A_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 5 |
| `MET_Village_Quarter6_B` | 24,00 × 20,00 × 24,00 | 632 / 800 | 12 |
| `MET_Village_Quarter6_B_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 5 |
| `MET_Village_Quarter7_A` | 24,00 × 20,00 × 24,00 | 680 / 800 | 12 |
| `MET_Village_Quarter7_A_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 5 |
| `MET_Village_Quarter7_B` | 24,00 × 20,00 × 24,00 | 680 / 800 | 12 |
| `MET_Village_Quarter7_B_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 5 |
| `MET_Village_Quarter8_A` | 24,00 × 20,00 × 24,00 | 632 / 800 | 13 |
| `MET_Village_Quarter8_A_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 5 |
| `MET_Village_Quarter8_B` | 24,00 × 20,00 × 24,00 | 632 / 800 | 13 |
| `MET_Village_Quarter8_B_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 5 |
| `MET_Village_Quarter9_A` | 24,00 × 20,00 × 24,00 | 680 / 800 | 11 |
| `MET_Village_Quarter9_A_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 4 |
| `MET_Village_Quarter9_B` | 24,00 × 20,00 × 24,00 | 680 / 800 | 11 |
| `MET_Village_Quarter9_B_Far` | 24,00 × 20,00 × 24,00 | 84 / 140 | 4 |
| `MET_Village_Quarter10_A` | 24,00 × 20,00 × 24,00 | 536 / 800 | 12 |
| `MET_Village_Quarter10_A_Far` | 24,00 × 20,00 × 24,00 | 60 / 140 | 5 |
| `MET_Village_Quarter10_B` | 24,00 × 20,00 × 24,00 | 572 / 800 | 12 |
| `MET_Village_Quarter10_B_Far` | 24,00 × 20,00 × 24,00 | 72 / 140 | 5 |

## Budget

Budget PS5 (MODELES_STATION §9 bis : village de 148 000 à 180 000 triangles au plus avec les 40 maisons) :

- moyenne d'une maison proche : 636 triangles ; 40 maisons toutes proches : 25 424 triangles  soit 173 424 au total ;
- moyenne d'une maison lointaine : 80 triangles ; avec les quartiers du bas de la vallée (paliers 8 à 10  24 maisons) en version lointaine : 12 099 triangles (conseillé : bascule à 60 m environ  à mesurer sur PS5).
- une seule MeshPart par clé et par variante : les 4 maisons de même variante d'un quartier partagent le maillage (mémoire).

## Branchement

Correspondance avec les plans (`assets/plans/station_models/plan_XX_<Id>.json`, champ `variant`) : `Q<palier>_A` → `MET_Village_Quarter<palier>_A`, `Q<palier>_B` → `MET_Village_Quarter<palier>_B` ; cran du plan = façade (porte) vers −Z Roblox au cran 0, comme toutes les maisons du village.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village/Quarters`) :
   - `FinishImport { name = "MET_Village_Quarter6_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }`
   - `FinishImport { name = "MET_Village_Quarter6_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter6_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }`
   - `FinishImport { name = "MET_Village_Quarter6_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter7_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }`
   - `FinishImport { name = "MET_Village_Quarter7_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter7_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }`
   - `FinishImport { name = "MET_Village_Quarter7_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter8_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 13 }`
   - `FinishImport { name = "MET_Village_Quarter8_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter8_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 13 }`
   - `FinishImport { name = "MET_Village_Quarter8_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter9_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 11 }`
   - `FinishImport { name = "MET_Village_Quarter9_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 4 }`
   - `FinishImport { name = "MET_Village_Quarter9_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 11 }`
   - `FinishImport { name = "MET_Village_Quarter9_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 4 }`
   - `FinishImport { name = "MET_Village_Quarter10_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }`
   - `FinishImport { name = "MET_Village_Quarter10_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
   - `FinishImport { name = "MET_Village_Quarter10_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }`
   - `FinishImport { name = "MET_Village_Quarter10_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_quarter_houses_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `PaintSorb`, `PaintBerry`, `PaintMeadow` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Bascule proche / lointaine : à coder par le Lead (distance ou `StreamingEnabled` + modèle de niveau de détail) ; la mesure du budget PS5 reste à faire (QA).
- Pas de glaçons ni de bois sous la neige (économie de triangles) ; les maisons du village gardent ces détails.

## Résultat de l'import (2026-12-09, 14:20 à 14:40 UTC, Studio Director, accord du créateur à 14:19 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version **384** du place). Pas encore vérifié en jeu.

| Objet | Asset ID | Modération |
|---|---|---|
| `MET_Village_Quarter6_A` | 99754258247574 | Approved |
| `MET_Village_Quarter6_A_Far` | 72629862483853 | Approved |
| `MET_Village_Quarter6_B` | 107249537849694 | Approved |
| `MET_Village_Quarter6_B_Far` | 122468452023889 | Approved |
| `MET_Village_Quarter7_A` | 120314084089181 | Approved |
| `MET_Village_Quarter7_A_Far` | 89657542273310 | Approved |
| `MET_Village_Quarter7_B` | 72047654168218 | Approved |
| `MET_Village_Quarter7_B_Far` | 114817207064794 | Approved |
| `MET_Village_Quarter8_A` | 134475527473746 | Approved |
| `MET_Village_Quarter8_A_Far` | 71279737923272 | Approved |
| `MET_Village_Quarter8_B` | 77050738967093 | Approved |
| `MET_Village_Quarter8_B_Far` | 129017432588261 | Approved |
| `MET_Village_Quarter9_A` | 123338734793109 | Approved |
| `MET_Village_Quarter9_A_Far` | 137571078826298 | Approved |
| `MET_Village_Quarter9_B` | 77300418244596 | Approved |
| `MET_Village_Quarter9_B_Far` | 96542040637105 | Approved |
| `MET_Village_Quarter10_A` | 95821242074571 | Approved |
| `MET_Village_Quarter10_A_Far` | 94749597273137 | Approved |
| `MET_Village_Quarter10_B` | 93982180592321 | Approved |
| `MET_Village_Quarter10_B_Far` | 125236712722437 | Approved |

- Un envoi par FBX, rien n'a été renvoyé. Insertion avec `InsertService:LoadAsset` dans `MET_ImportStaging`, sans `PackageLink`.
- Nombre de MeshParts conforme à la fiche pour les 20 modèles.
- `FinishImport` : facteur 3,5714. La taille après finition est de 24,00 × 20,00 × 24,00 pour les 20 modèles, soit 0 % d'écart. Aucune clé de palette inconnue et aucun quart de tour.
- Rangement : `ReplicatedStorage.MET_Assets.Village.Quarters`, dossier créé pour l'occasion. Comme `FinishImport` ne gère pas les sous-dossiers, les modèles ont été rangés dans `Village` puis déplacés.
- Finition (`finish_quarter_houses_studio.luau`) : 20 modèles finis.
  - Versions proches : de 2 à 4 SurfaceAppearance, 1 collision et 2 repères chacune.
  - Versions lointaines : 0 ou 1 SurfaceAppearance, ni collision ni repère.
- Captures sur une copie posée sur un sol temporaire, supprimé ensuite : `import-quartiers-studio-2026-12-09.jpg` (qualité haute) et `import-quartiers-studio-bas-2026-12-09.jpg` (qualité basse). Les façades sont vers −Z, rien n'est à l'envers, et les maisons restent lisibles en basse qualité.
- Pas fait : la mesure des 40 maisons sur PS5, et la bascule proche / lointaine à environ 60 m (Lead).
