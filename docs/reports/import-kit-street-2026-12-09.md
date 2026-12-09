# Import — Kit de la rue du village (lot F) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot F de `docs/reports/art-inventaire-planches-2026-12-09.md` ; priorité du créateur : agrandir et améliorer le village (DEC-084).

Planches suivies (`assets/references/objets/`) : **17** (3 lampadaires), **18** (bac à fleurs, banc, poubelle), **51** (dalles, bordure, muret, escalier de pierre, lampadaire bas), **82** (pont de pierre, torrent gelé), **81** (boîte aux lettres, bûcher). Le nom et le logo de station des planches sont remplacés par des surfaces vierges (DEC-050).

Planches de contrôle : `assets/models/kit_street/kit_street_sheet.png` (objets étiquetés, avatar de 5 studs) et `kit_street_rue.png` (rue composée avec deux maisons du kit n° 1, rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_street.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_street.py -- . [--no-render]`
- Source : `assets/blender/kit_street/kit_street.blend`
- Export : `assets/models/kit_street/lamp_classic.fbx` (58 Ko) → `MET_KitStreet_Lamp_Classic`
- Export : `assets/models/kit_street/lamp_double.fbx` (80 Ko) → `MET_KitStreet_Lamp_Double`
- Export : `assets/models/kit_street/lamp_alpine.fbx` (65 Ko) → `MET_KitStreet_Lamp_Alpine`
- Export : `assets/models/kit_street/lamp_low.fbx` (43 Ko) → `MET_KitStreet_Lamp_Low`
- Export : `assets/models/kit_street/planter_long.fbx` (68 Ko) → `MET_KitStreet_Planter_Long`
- Export : `assets/models/kit_street/planter_square.fbx` (51 Ko) → `MET_KitStreet_Planter_Square`
- Export : `assets/models/kit_street/bench_cast.fbx` (62 Ko) → `MET_KitStreet_Bench_Cast`
- Export : `assets/models/kit_street/bin_wood.fbx` (35 Ko) → `MET_KitStreet_Bin_Wood`
- Export : `assets/models/kit_street/path_straight_8.fbx` (32 Ko) → `MET_KitStreet_Path_Straight_8`
- Export : `assets/models/kit_street/path_paved_8.fbx` (37 Ko) → `MET_KitStreet_Path_Paved_8`
- Export : `assets/models/kit_street/path_curve_8.fbx` (32 Ko) → `MET_KitStreet_Path_Curve_8`
- Export : `assets/models/kit_street/path_cross_8.fbx` (42 Ko) → `MET_KitStreet_Path_Cross_8`
- Export : `assets/models/kit_street/curb_snow_8.fbx` (28 Ko) → `MET_KitStreet_Curb_Snow_8`
- Export : `assets/models/kit_street/wall_stone_8.fbx` (34 Ko) → `MET_KitStreet_Wall_Stone_8`
- Export : `assets/models/kit_street/steps_stone_5.fbx` (44 Ko) → `MET_KitStreet_Steps_Stone_5`
- Export : `assets/models/kit_street/bridge_stone.fbx` (146 Ko) → `MET_KitStreet_Bridge_Stone`
- Export : `assets/models/kit_street/torrent_16.fbx` (58 Ko) → `MET_KitStreet_Torrent_16`
- Export : `assets/models/kit_street/mailbox_a.fbx` (48 Ko) → `MET_KitStreet_Mailbox_A`
- Export : `assets/models/kit_street/woodshed_a.fbx` (82 Ko) → `MET_KitStreet_WoodShed_A`
- Image de contrôle : `assets/models/kit_street/kit_street_sheet.png`
- Image de contrôle : `assets/models/kit_street/kit_street_rue.png`
- Finition Studio : `tools/blender/finish_kit_street_studio.luau` (généré, non exécuté)

## `MET_KitStreet_Lamp_Classic`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **728** (budget 1600) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **5,41 × 12,87 × 2,44 studs** (1,51 × 3,60 × 0,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Lamp_Classic_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Lamp_Classic_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitStreet_Lamp_Classic_Iron` | 536 | Metal | #2A2D33 | — |
| `MET_KitStreet_Lamp_Classic_Light` | 20 | Neon | #FFB65C | — |
| `MET_KitStreet_Lamp_Classic_Sign_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_KitStreet_Lamp_Classic_Snow` | 64 | Snow | #F4F7FB | — |
| `MET_KitStreet_Lamp_Classic_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Lampadaire classique (planche 17, modèle 1, 3,5 m) : socle de pierre texturée enneigé, pied de fonte, fût mouluré, lanterne hexagonale évasée (`_Light` Neon, repère `Light`), bannière VIERGE `_Sign_Fabric` sur bras (repères `Sign`, `Sign_Back` : emblème posé par le jeu, DEC-050).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (1,45 ; 6,12 ; -0,05) | LookVector (0 ; 0 ; -1) |
| `Sign_Back` | (1,45 ; 6,12 ; 0,05) | LookVector (0 ; 0 ; 1) |
| `Light` | (0,00 ; 11,08 ; 0,00) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Lamp_Double`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1460** (budget 2000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **6,64 × 13,45 × 2,84 studs** (1,86 × 3,77 × 0,80 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Lamp_Double_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Lamp_Double_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitStreet_Lamp_Double_Iron` | 1228 | Metal | #2A2D33 | — |
| `MET_KitStreet_Lamp_Double_Light` | 40 | Neon | #FFB65C | — |
| `MET_KitStreet_Lamp_Double_Sign_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_KitStreet_Lamp_Double_Snow` | 84 | Snow | #F4F7FB | — |
| `MET_KitStreet_Lamp_Double_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Lampadaire à double lanterne (planche 17, modèle 2, 3,8 m) : socle de pierre haut, pied de fonte, fût fin à bagues, épi de faîtage, 2 bras en S à volutes portant 2 lanternes hexagonales (`Light_1`, `Light_2`), bannière VIERGE `_Sign_Fabric`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (-2,60 ; 11,27 ; 0,00) | — |
| `Light_2` | (2,60 ; 11,27 ; 0,00) | — |
| `Sign` | (1,40 ; 5,88 ; -0,05) | LookVector (0 ; 0 ; -1) |
| `Sign_Back` | (1,40 ; 5,88 ; 0,05) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Lamp_Alpine`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **826** (budget 1600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **7,32 × 11,30 × 2,64 studs** (2,05 × 3,16 × 0,74 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Lamp_Alpine_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Lamp_Alpine_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitStreet_Lamp_Alpine_Iron` | 534 | Metal | #2A2D33 | — |
| `MET_KitStreet_Lamp_Alpine_Light` | 20 | Neon | #FFB65C | — |
| `MET_KitStreet_Lamp_Alpine_Sign_Fabric` | 12 | Fabric | #C8282E | — |
| `MET_KitStreet_Lamp_Alpine_Snow` | 152 | Snow | #F4F7FB | — |
| `MET_KitStreet_Lamp_Alpine_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitStreet_Lamp_Alpine_Timber` | 12 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Lampadaire alpin (planche 17, modèle 3, 3,2 m) : socle de pierre, poteau de bois sombre cerclé de fer, potence à volute enneigée, lanterne pendue (`Light`), bannière VIERGE `_Sign_Fabric`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (1,35 ; 5,55 ; -0,05) | LookVector (0 ; 0 ; -1) |
| `Sign_Back` | (1,35 ; 5,55 ; 0,05) | LookVector (0 ; 0 ; 1) |
| `Light` | (2,90 ; 8,57 ; 0,00) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Lamp_Low`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **356** (budget 700) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **1,20 × 5,71 × 1,20 studs** (0,34 × 1,60 × 0,34 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Lamp_Low_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Lamp_Low_Iron` | 208 | Metal | #2A2D33 | — |
| `MET_KitStreet_Lamp_Low_Light` | 20 | Neon | #FFB65C | — |
| `MET_KitStreet_Lamp_Low_Snow` | 64 | Snow | #F4F7FB | — |
| `MET_KitStreet_Lamp_Low_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitStreet_Lamp_Low_Timber` | 12 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Lampadaire bas (planche 51, borne de chemin, #FFB65C) : petit socle de pierre, poteau de bois sombre, lanterne hexagonale (`Light`). Se pose tous les 8 à 16 studs le long des dalles.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 4,56 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Planter_Long`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **972** (budget 1600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **6,12 × 3,73 × 2,81 studs** (1,71 × 1,04 × 0,79 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Planter_Long_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Planter_Long_Berry` | 300 | SmoothPlastic | #9E1F27 | — |
| `MET_KitStreet_Planter_Long_Fir` | 126 | Grass | #1F3B2D | — |
| `MET_KitStreet_Planter_Long_Iron` | 216 | Metal | #2A2D33 | — |
| `MET_KitStreet_Planter_Long_Sign_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitStreet_Planter_Long_Snow` | 134 | Snow | #F4F7FB | — |
| `MET_KitStreet_Planter_Long_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitStreet_Planter_Long_WoodLight` | 132 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bac à fleurs long (planche 18) : 3 rangs de planches, cornières de fer rivetées, bandeau haut, neige débordante, 3 touffes de sapin et de houx à baies rouges (`_Berry`). Plaque VIERGE `_Sign_WoodDark` en façade (repère `Sign` : emblème de la station posé par le jeu, DEC-050).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 1,05 ; -1,41) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Planter_Square`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **584** (budget 1000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **2,92 × 3,80 × 3,01 studs** (0,82 × 1,06 × 0,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Planter_Square_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Planter_Square_Berry` | 100 | SmoothPlastic | #9E1F27 | — |
| `MET_KitStreet_Planter_Square_Fir` | 42 | Grass | #1F3B2D | — |
| `MET_KitStreet_Planter_Square_Iron` | 216 | Metal | #2A2D33 | — |
| `MET_KitStreet_Planter_Square_Snow` | 74 | Snow | #F4F7FB | — |
| `MET_KitStreet_Planter_Square_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitStreet_Planter_Square_WoodLight` | 132 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bac à fleurs carré (planche 18, petit modèle) : mêmes planches, cornières et neige, une touffe de sapin et de houx. À poser par paire de part et d'autre d'une porte.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Bench_Cast`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1274** (budget 1400) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **7,00 × 3,72 × 2,53 studs** (1,96 × 1,04 × 0,71 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Bench_Cast_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Bench_Cast_Iron` | 782 | Metal | #2A2D33 | — |
| `MET_KitStreet_Bench_Cast_Snow` | 176 | Snow | #F4F7FB | — |
| `MET_KitStreet_Bench_Cast_WoodLight` | 308 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Banc à joues de fonte (planche 18) : 4 lattes d'assise, 3 lattes de dossier incliné, joues de fer à accoudoirs roulés et pieds à volutes, neige sur l'assise, le dossier et les accoudoirs. 3 places (repères `Seat_1` à `Seat_3`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-1,70 ; 1,75 ; -0,20) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (0,00 ; 1,75 ; -0,20) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (1,70 ; 1,75 ; -0,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Bin_Wood`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **428** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,08 × 3,26 × 2,08 studs** (0,58 × 0,91 × 0,58 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Bin_Wood_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Bin_Wood_Iron` | 228 | Metal | #2A2D33 | — |
| `MET_KitStreet_Bin_Wood_Snow` | 48 | Snow | #F4F7FB | — |
| `MET_KitStreet_Bin_Wood_WoodLight` | 144 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Poubelle en douelles (planche 18) : 12 douelles de bois clair, 2 cerclages de fer rivetés, cuve de fer sombre, bourrelet de neige sur le bord. Aucun logo (DEC-050).

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Path_Straight_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **444** (budget 600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,00 × 0,45 × 7,99 studs** (2,24 × 0,13 × 2,24 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Path_Straight_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Path_Straight_8_Snow` | 12 | Snow | #F4F7FB | — |
| `MET_KitStreet_Path_Straight_8_Stone` | 424 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Dalle de chemin pavé enneigé, droite (planche 51) : 8 × 8 studs, neige tassée au centre (bord à bord, raccordable), 4 pierres de bordure texturées de chaque côté, pavés qui affleurent. Se raccorde par `Snap_F` / `Snap_B` (milieu des bords avant et arrière).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_F` | (0,00 ; 0,00 ; -4,00) | LookVector (0 ; 0 ; -1) |
| `Snap_B` | (0,00 ; 0,00 ; 4,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Path_Paved_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **520** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **8,00 × 0,45 × 7,99 studs** (2,24 × 0,13 × 2,24 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Path_Paved_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Path_Paved_8_Snow` | 60 | Snow | #F4F7FB | — |
| `MET_KitStreet_Path_Paved_8_SnowShade` | 88 | Snow | #C9D6EA | — |
| `MET_KitStreet_Path_Paved_8_Stone` | 364 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Dalle pavée dégagée (planches 17, 77, 82 : pavés de la place) : pavés en pierre texturée, mêmes bordures que la dalle droite, neige tassée le long des bordures et 3 plaques de neige. Même gabarit que `Path_Straight_8` : on alterne les deux pour une rue vivante.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_F` | (0,00 ; 0,00 ; -4,00) | LookVector (0 ; 0 ; -1) |
| `Snap_B` | (0,00 ; 0,00 ; 4,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Path_Curve_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **388** (budget 900) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **12,00 × 0,45 × 12,00 studs** (3,36 × 0,13 × 3,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Path_Curve_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Path_Curve_8_Snow` | 84 | Snow | #F4F7FB | — |
| `MET_KitStreet_Path_Curve_8_Stone` | 296 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Dalle de virage à 90° (planche 51) : emprise 12 × 12, rayon intérieur 4, extérieur 12 (chemin de 8), bordures en voussoirs de pierre. Raccords : `Snap_A` (bord arrière, x = 2) et `Snap_B` (bord gauche, z = −2 Roblox) ; une dalle droite s'y pose avec son `Snap_F` sur le raccord.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_A` | (2,00 ; 0,00 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Snap_B` | (-6,00 ; 0,00 ; -2,00) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 4 Parts invisibles (Body_1, Body_2, Body_3, Body_4) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Path_Cross_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **980** (budget 1200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **15,99 × 0,50 × 15,99 studs** (4,48 × 0,14 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Path_Cross_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Path_Cross_8_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitStreet_Path_Cross_8_Stone` | 928 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Croisement (planche 51) : emprise 16 × 16, 4 bras de 8 de large, bordures en L aux 4 angles. 4 raccords `Snap_F`, `Snap_B`, `Snap_R`, `Snap_L` (milieu des bouts de bras).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_F` | (0,00 ; 0,00 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Snap_B` | (0,00 ; 0,00 ; 8,00) | LookVector (0 ; 0 ; 1) |
| `Snap_R` | (8,00 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Snap_L` | (-8,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_X, Body_Y) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Curb_Snow_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **120** (budget 300) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **7,99 × 1,05 × 1,23 studs** (2,24 × 0,29 × 0,34 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Curb_Snow_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Curb_Snow_8_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitStreet_Curb_Snow_8_SnowShade` | 24 | Snow | #C9D6EA | — |
| `MET_KitStreet_Curb_Snow_8_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Bordure de neige (planche 51) : bordure de pierre basse (0,6) sous un bourrelet de neige arrondi, module de 8 ; borde les dalles, les places et les terrasses.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_L` | (-4,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `Snap_R` | (4,00 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Wall_Stone_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **172** (budget 400) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **7,99 × 2,60 × 2,32 studs** (2,24 × 0,73 × 0,65 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Wall_Stone_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Wall_Stone_8_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitStreet_Wall_Stone_8_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitStreet_Wall_Stone_8_SnowShade` | 64 | Snow | #C9D6EA | — |
| `MET_KitStreet_Wall_Stone_8_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Muret de pierre (planche 51) : 8 × 1,2 × 2 studs, pierre texturée, couvertine, neige et petits glaçons ; se raccorde au pilier `MET_KitV_Fence_Pillar_Stone` du kit n° 1 (même pierre).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_L` | (-4,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `Snap_R` | (4,00 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Steps_Stone_5`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **720** (budget 1000) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **8,20 × 6,11 × 21,63 studs** (2,30 × 1,71 × 6,06 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Steps_Stone_5_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Steps_Stone_5_Concrete` | 332 | Concrete | #9A9A96 | — |
| `MET_KitStreet_Steps_Stone_5_Snow` | 288 | Snow | #F4F7FB | — |
| `MET_KitStreet_Steps_Stone_5_Stone` | 92 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Escalier de pierre de 5 marches (planche 51) : 5 studs de haut (2 socles de terrasse ou un talus), giron de 2, marches de pierre texturée à nez de pierre claire, 2 joues pleines à couvertine enneigée, neige au pied des joues. Pivot au bord HAUT (comme `Steps_Stone` du kit n° 1) : l'escalier descend vers l'avant (−Z Roblox). Repères `Top` et `Bottom`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Top` | (0,00 ; 5,00 ; -1,00) | LookVector (0 ; 0 ; -1) |
| `Bottom` | (0,00 ; 0,00 ; -11,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 7 Parts invisibles (Step_1, Step_2, Step_3, Step_4, Step_5, Cheek_L, Cheek_R) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Bridge_Stone`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **4356** (budget 6000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **44,04 × 14,74 × 10,30 studs** (12,33 × 4,13 × 2,88 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Bridge_Stone_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Bridge_Stone_Concrete` | 960 | Concrete | #9A9A96 | — |
| `MET_KitStreet_Bridge_Stone_Iron` | 736 | Metal | #2A2D33 | — |
| `MET_KitStreet_Bridge_Stone_Light` | 80 | Neon | #FFB65C | — |
| `MET_KitStreet_Bridge_Stone_Snow` | 976 | Snow | #F4F7FB | — |
| `MET_KitStreet_Bridge_Stone_SnowShade` | 352 | Snow | #C9D6EA | — |
| `MET_KitStreet_Bridge_Stone_Stone` | 1244 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Pont de pierre en dos d'âne (planche 82) : arche segmentaire de 20 studs de portée et 7 de flèche, voussoirs en saillie et clef, cordon de pierre claire, parapets de 2,6 enneigés à glaçons, 4 piliers à lanternes (`Light_1` à `Light_4`), murs en aile et piliers d'extrémité. Tablier de 7,8 de passage, en pierre texturée (pavés), neige le long des parapets.
- **Pivot au fond du torrent** (milieu de l'arche, au niveau de l'eau) ; les rives sont 5 studs plus haut : repères `Bank_W` et `Bank_E` (bouts du tablier, posés sur le terrain), `Crown` (sommet du tablier, 9 studs). Le pont franchit selon X Roblox ; le torrent coule selon Z (`Torrent_16`).
- Collisions : 8 tronçons de tablier inclinés, parapets, piliers, murs en aile, 2 culées ; l'intrados de l'arche n'a pas de collision (passage libre sous le pont).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (-13,60 ; 12,98 ; 4,35) | — |
| `Light_2` | (13,60 ; 12,98 ; 4,35) | — |
| `Light_3` | (-13,60 ; 12,98 ; -4,35) | — |
| `Light_4` | (13,60 ; 12,98 ; -4,35) | — |
| `Bank_W` | (-22,00 ; 5,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `Bank_E` | (22,00 ; 5,00 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Crown` | (0,00 ; 9,00 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Water` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 26 Parts invisibles (Deck_1, Deck_2, Deck_3, Deck_4, Deck_5, Deck_6, Deck_7, Deck_8, Parapet_S1, Parapet_S2, Parapet_S3, Parapet_S4, Pillar_SW, Wing_SW, Pillar_SE, Wing_SE, Parapet_N1, Parapet_N2, Parapet_N3, Parapet_N4, Pillar_NW, Wing_NW, Pillar_NE, Wing_NE, Abutment_W, Abutment_E) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Torrent_16`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **786** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **24,00 × 5,00 × 15,99 studs** (6,72 × 1,40 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Torrent_16_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Torrent_16_Ice` | 324 | Ice | #B4D7EC | — |
| `MET_KitStreet_Torrent_16_Rock` | 152 | Rock | #7A7D84 | — |
| `MET_KitStreet_Torrent_16_Snow` | 130 | Snow | #F4F7FB | — |
| `MET_KitStreet_Torrent_16_SnowShade` | 160 | Snow | #C9D6EA | — |
| `MET_KitStreet_Torrent_16_Water` | 12 | Glass | #3E8DAE | — |

Pièces nommées pour le code :
- Torrent gelé (planche 82) : module de 16 studs le long de Z Roblox, lit de roche, eau vive `_Water` (verre bleu-vert, transparence 0,25 posée par la finition), plateaux de glace à bord déchiqueté et petits glaçons, 3 plaques de glace, 6 rochers enneigés, berges de neige jusqu'à 5 studs (même hauteur que les rives du pont). Raccords `Snap_F` / `Snap_B` ; repère `Flow` (sens du courant, pour les particules d'écume posées par le code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Flow` | (0,00 ; 0,50 ; 0,00) | LookVector (0 ; 0 ; 1) |
| `Snap_F` | (0,00 ; 0,00 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Snap_B` | (0,00 ; 0,00 ; 8,00) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 5 Parts invisibles (Bed, Ice_W, Bank_W, Ice_E, Bank_E) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_Mailbox_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **416** (budget 700) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **1,91 × 5,69 × 2,53 studs** (0,53 × 1,59 × 0,71 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_Mailbox_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_Mailbox_A_Iron` | 72 | Metal | #2A2D33 | — |
| `MET_KitStreet_Mailbox_A_Sign_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitStreet_Mailbox_A_Snow` | 160 | Snow | #F4F7FB | — |
| `MET_KitStreet_Mailbox_A_Timber` | 24 | Wood | #4A3020 | — |
| `MET_KitStreet_Mailbox_A_WoodDark` | 88 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitStreet_Mailbox_A_WoodLight` | 52 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Boîte aux lettres (planche 81) : poteau de bois sombre à jambe de force, boîte de bois clair à toit de planches enneigé, fente de fer, cornières, loquet. Plaque de numéro VIERGE `_Sign_WoodDark` (repère `Sign` : numéro de la maison posé par le jeu, DEC-050).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 3,83 ; -1,02) | LookVector (0 ; 0 ; -1) |
| `Mail` | (0,00 ; 4,30 ; -1,05) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitStreet_WoodShed_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1184** (budget 2500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **14,45 × 8,36 × 8,40 studs** (4,05 × 2,34 × 2,35 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitStreet_WoodShed_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitStreet_WoodShed_A_Bark` | 568 | Wood | #4A3222 | — |
| `MET_KitStreet_WoodShed_A_EndGrain` | 184 | Wood | #C99A62 | — |
| `MET_KitStreet_WoodShed_A_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_KitStreet_WoodShed_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitStreet_WoodShed_A_SnowShade` | 116 | Snow | #C9D6EA | — |
| `MET_KitStreet_WoodShed_A_Timber` | 168 | Wood | #4A3020 | — |
| `MET_KitStreet_WoodShed_A_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitStreet_WoodShed_A_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bûcher ouvert (planche 81, « bois empilé ») : abri en appentis 8 × 4 (poteaux, sablières, jambes de force), toit de planches enneigé descendant vers l'avant avec glaçons, fond en planches, plancher à lattes, pile de 39 bûches (bouts de bois coupé `_EndGrain`), billot à hache et 3 bûches au sol à droite. Se pose seul ou contre un pignon (fond côté +Z Roblox).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Axe` | (5,50 ; 1,60 ; -2,05) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body, Block) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitStreet_Lamp_Classic` | lampadaire classique à bannière (planche 17, modèle 1) | 5,41 × 12,87 × 2,44 | 728 / 1600 | 7 | `assets/models/kit_street/lamp_classic.fbx` |
| `MET_KitStreet_Lamp_Double` | lampadaire à double lanterne (planche 17, modèle 2) | 6,64 × 13,45 × 2,84 | 1460 / 2000 | 7 | `assets/models/kit_street/lamp_double.fbx` |
| `MET_KitStreet_Lamp_Alpine` | lampadaire alpin à potence (planche 17, modèle 3) | 7,32 × 11,30 × 2,64 | 826 / 1600 | 8 | `assets/models/kit_street/lamp_alpine.fbx` |
| `MET_KitStreet_Lamp_Low` | lampadaire bas de chemin (planche 51) | 1,20 × 5,71 × 1,20 | 356 / 700 | 6 | `assets/models/kit_street/lamp_low.fbx` |
| `MET_KitStreet_Planter_Long` | bac à fleurs long, plaque vierge (planche 18) | 6,12 × 3,73 × 2,81 | 972 / 1600 | 8 | `assets/models/kit_street/planter_long.fbx` |
| `MET_KitStreet_Planter_Square` | bac à fleurs carré (planche 18) | 2,92 × 3,80 × 3,01 | 584 / 1000 | 7 | `assets/models/kit_street/planter_square.fbx` |
| `MET_KitStreet_Bench_Cast` | banc à joues de fonte (planche 18) | 7,00 × 3,72 × 2,53 | 1274 / 1400 | 4 | `assets/models/kit_street/bench_cast.fbx` |
| `MET_KitStreet_Bin_Wood` | poubelle en douelles (planche 18) | 2,08 × 3,26 × 2,08 | 428 / 900 | 4 | `assets/models/kit_street/bin_wood.fbx` |
| `MET_KitStreet_Path_Straight_8` | dalle de chemin enneigée 8 × 8 (planche 51) | 8,00 × 0,45 × 7,99 | 444 / 600 | 3 | `assets/models/kit_street/path_straight_8.fbx` |
| `MET_KitStreet_Path_Paved_8` | dalle pavée dégagée 8 × 8 (planches 17, 77, 82) | 8,00 × 0,45 × 7,99 | 520 / 600 | 4 | `assets/models/kit_street/path_paved_8.fbx` |
| `MET_KitStreet_Path_Curve_8` | dalle de virage 12 × 12 (planche 51) | 12,00 × 0,45 × 12,00 | 388 / 900 | 3 | `assets/models/kit_street/path_curve_8.fbx` |
| `MET_KitStreet_Path_Cross_8` | croisement 16 × 16 (planche 51) | 15,99 × 0,50 × 15,99 | 980 / 1200 | 3 | `assets/models/kit_street/path_cross_8.fbx` |
| `MET_KitStreet_Curb_Snow_8` | bordure de neige, module 8 (planche 51) | 7,99 × 1,05 × 1,23 | 120 / 300 | 4 | `assets/models/kit_street/curb_snow_8.fbx` |
| `MET_KitStreet_Wall_Stone_8` | muret de pierre, module 8 (planche 51) | 7,99 × 2,60 × 2,32 | 172 / 400 | 5 | `assets/models/kit_street/wall_stone_8.fbx` |
| `MET_KitStreet_Steps_Stone_5` | escalier de pierre de 5 marches (planche 51) | 8,20 × 6,11 × 21,63 | 720 / 1000 | 4 | `assets/models/kit_street/steps_stone_5.fbx` |
| `MET_KitStreet_Bridge_Stone` | pont de pierre à lanternes (planche 82) | 44,04 × 14,74 × 10,30 | 4356 / 6000 | 7 | `assets/models/kit_street/bridge_stone.fbx` |
| `MET_KitStreet_Torrent_16` | torrent gelé, module 16 (planche 82) | 24,00 × 5,00 × 15,99 | 786 / 2000 | 6 | `assets/models/kit_street/torrent_16.fbx` |
| `MET_KitStreet_Mailbox_A` | boîte aux lettres, numéro vierge (planche 81) | 1,91 × 5,69 × 2,53 | 416 / 700 | 7 | `assets/models/kit_street/mailbox_a.fbx` |
| `MET_KitStreet_WoodShed_A` | bûcher ouvert, bois empilé, billot (planche 81) | 14,45 × 8,36 × 8,40 | 1184 / 2500 | 9 | `assets/models/kit_street/woodshed_a.fbx` |

**19 objets** : 16714 triangles en tout, de 120 à 4356 par objet. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot).

## Pose et points d'accroche

- Pivot au centre, au sol ; l'avant (bannière, plaque, porte de la boîte, ouverture du bûcher) regarde −Z Roblox.
- **Dalles de chemin** : module de 8 studs, 0,3 d'épaisseur (bordures 0,45). Droite et pavée : 8 × 8, raccords `Snap_F` / `Snap_B`. Virage : 12 × 12, raccords `Snap_A` / `Snap_B`. Croisement : 16 × 16, 4 raccords. Les dalles se posent sur le terrain aplani (aucune pièce sous le sol).
- **Muret, bordure** : module de 8, `Snap_L` / `Snap_R` comme les clôtures du kit n° 1.
- **Escalier de pierre** : pivot au bord haut (comme `MET_KitV_Steps_Stone`), 5 studs de dénivelé ; collisions = 5 marches pleines + 2 joues.
- **Pont** : pivot au fond du torrent, rives 5 studs plus haut (`Bank_W`, `Bank_E`) ; poser `Torrent_16` au même pivot (même hauteur de rives), en enfilade selon Z Roblox.
- **Lumières** : lanternes en Neon (`_Light`) ; aucune PointLight dans les modèles, repères `Light*` pour le code (quota de lumières, DEC-082).
- **Vierge** (DEC-050) : bannières `_Sign_Fabric`, plaque du bac `_Sign_WoodDark`, numéro de la boîte aux lettres `_Sign_WoodDark` : SurfaceGui posé par le jeu aux repères `Sign` / `Sign_Back`.

## Combinaisons proposées

- **Rue du village** (voir `kit_street_rue.png`) : dalles droites et pavées en alternance, croisement, virage, lampadaires des 3 modèles en quinconce tous les 12 à 16 studs, bacs devant les maisons, banc et poubelle ensemble, muret et bordure le long des jardins, boîte aux lettres et bûcher près des maisons du kit n° 1.
- **Entrée de maison** : `Steps_Stone_5` vers une terrasse haute, deux `Planter_Square` de part et d'autre, `Lamp_Low` au pied, `Mailbox_A` sur la clôture.
- **Pont et torrent** : `Bridge_Stone` + 3 `Torrent_16` (48 studs de rivière), dalles pavées dans l'axe du tablier, `Lamp_Alpine` aux têtes de pont.
- **Paliers** : ces pièces sont de palier 2 et 3 (village) ; au palier 1 (DEC-077) les dalles enneigées et les bordures restent valables (bois et pierre uniquement), sans bannière.

## Économie PS5

- Une MeshPart par matière ; bois et pierre texturés par les SurfaceAppearance déjà envoyées : aucune nouvelle image.
- Les pièces les plus répétées sont les dalles (~430 triangles), bordures et murets (≤ 300) ; le pont et le bûcher sont des pièces uniques.
- Banc et poubelle de la planche 18 remplacent avantageusement le banc P1 et la poubelle P2 (plus fidèles, budget comparable).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitStreet`) :
   - `FinishImport { name = "MET_KitStreet_Lamp_Classic", folder = "KitStreet", x = 5.41, y = 12.87, z = 2.44, parts = 7 }`
   - `FinishImport { name = "MET_KitStreet_Lamp_Double", folder = "KitStreet", x = 6.64, y = 13.45, z = 2.84, parts = 7 }`
   - `FinishImport { name = "MET_KitStreet_Lamp_Alpine", folder = "KitStreet", x = 7.32, y = 11.3, z = 2.64, parts = 8 }`
   - `FinishImport { name = "MET_KitStreet_Lamp_Low", folder = "KitStreet", x = 1.2, y = 5.71, z = 1.2, parts = 6 }`
   - `FinishImport { name = "MET_KitStreet_Planter_Long", folder = "KitStreet", x = 6.12, y = 3.73, z = 2.81, parts = 8 }`
   - `FinishImport { name = "MET_KitStreet_Planter_Square", folder = "KitStreet", x = 2.92, y = 3.8, z = 3.01, parts = 7 }`
   - `FinishImport { name = "MET_KitStreet_Bench_Cast", folder = "KitStreet", x = 7, y = 3.72, z = 2.53, parts = 4 }`
   - `FinishImport { name = "MET_KitStreet_Bin_Wood", folder = "KitStreet", x = 2.08, y = 3.26, z = 2.08, parts = 4 }`
   - `FinishImport { name = "MET_KitStreet_Path_Straight_8", folder = "KitStreet", x = 8, y = 0.45, z = 7.99, parts = 3 }`
   - `FinishImport { name = "MET_KitStreet_Path_Paved_8", folder = "KitStreet", x = 8, y = 0.45, z = 7.99, parts = 4 }`
   - `FinishImport { name = "MET_KitStreet_Path_Curve_8", folder = "KitStreet", x = 12, y = 0.45, z = 12, parts = 3 }`
   - `FinishImport { name = "MET_KitStreet_Path_Cross_8", folder = "KitStreet", x = 15.99, y = 0.5, z = 15.99, parts = 3 }`
   - `FinishImport { name = "MET_KitStreet_Curb_Snow_8", folder = "KitStreet", x = 7.99, y = 1.05, z = 1.23, parts = 4 }`
   - `FinishImport { name = "MET_KitStreet_Wall_Stone_8", folder = "KitStreet", x = 7.99, y = 2.6, z = 2.32, parts = 5 }`
   - `FinishImport { name = "MET_KitStreet_Steps_Stone_5", folder = "KitStreet", x = 8.2, y = 6.11, z = 21.63, parts = 4 }`
   - `FinishImport { name = "MET_KitStreet_Bridge_Stone", folder = "KitStreet", x = 44.04, y = 14.74, z = 10.3, parts = 7 }`
   - `FinishImport { name = "MET_KitStreet_Torrent_16", folder = "KitStreet", x = 24, y = 5, z = 15.99, parts = 6 }`
   - `FinishImport { name = "MET_KitStreet_Mailbox_A", folder = "KitStreet", x = 1.91, y = 5.69, z = 2.53, parts = 7 }`
   - `FinishImport { name = "MET_KitStreet_WoodShed_A", folder = "KitStreet", x = 14.45, y = 8.36, z = 8.4, parts = 9 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_street_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `EndGrain`, `Berry` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Ressources gratuites (DEC-083) : les packs déjà téléchargés (Kenney Holiday et Furniture) n'ont ni pont, ni lampadaire alpin, ni dalle pavée ; tout est modélisé. Aucun téléchargement.
- Les clôtures, le portillon, le pilier de pierre et l'escalier de bois de la planche 51 existent déjà dans le kit n° 1 (`MET_KitV_Fence_*`, `Fence_Pillar_Stone`, `Stairs_Wood`) : non refaits.
- Pont : le relief des rives (terrain) n'est pas modélisé ; l'eau ne coule pas (texture fixe) : écume et courant = particules du code au repère `Flow`. L'intrados n'a pas de collision.
- Volutes de fer forgé en segments droits (10 à 12 par volute) ; houx et baies stylisés ; bûches hexagonales.

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur DEC-093 §5)

### Envoi Open Cloud
Statut : **19 envoyés, 19 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image à envoyer. Aucun refus. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_KitStreet_Lamp_Classic` | 114123869718430 |
| `MET_KitStreet_Lamp_Double` | 82327346770492 |
| `MET_KitStreet_Lamp_Alpine` | 125966962823185 |
| `MET_KitStreet_Lamp_Low` | 137092520445734 |
| `MET_KitStreet_Planter_Long` | 81659759826597 |
| `MET_KitStreet_Planter_Square` | 122699205571913 |
| `MET_KitStreet_Bench_Cast` | 95475538273825 |
| `MET_KitStreet_Bin_Wood` | 90501707247883 |
| `MET_KitStreet_Path_Straight_8` | 134707590537059 |
| `MET_KitStreet_Path_Paved_8` | 83701792968112 |
| `MET_KitStreet_Path_Curve_8` | 95521588332846 |
| `MET_KitStreet_Path_Cross_8` | 123113234072005 |
| `MET_KitStreet_Curb_Snow_8` | 110622286001414 |
| `MET_KitStreet_Wall_Stone_8` | 95194412271618 |
| `MET_KitStreet_Steps_Stone_5` | 99539355792685 |
| `MET_KitStreet_Bridge_Stone` | 135649552992553 |
| `MET_KitStreet_Torrent_16` | 116565313905822 |
| `MET_KitStreet_Mailbox_A` | 72004266640582 |
| `MET_KitStreet_WoodShed_A` | 108208110313931 |

`tools/blender/finish_kit_street_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 347). **Pas vérifié en jeu** (pas de Play) : pose dans le monde et comportements = code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.KitStreet` créé ; les 19 modèles y sont rangés. `FinishImport` : **19 tailles dans ± 2 %**, **MeshParts conformes pour les 19**, facteur 3,568 à 3,576, aucun quart de tour, aucune MeshPart sans clé. Écarts d'arrondi (≤ 0,2 %) : `Planter_Long` 6,13 au lieu de 6,12 (X), `Bench_Cast` 6,99 au lieu de 7,00 (X), `Mailbox_A` 2,54 au lieu de 2,53 (Z), `Bridge_Stone` 44,03 au lieu de 44,04 (X). Lien de package : aucun (voir mode d'insertion).
- Finition (`finish_kit_street_studio.luau`, sélection sur les 19) : sortie `[MET] kit de la rue (lot F) : 19 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **22 SurfaceAppearance**, **64 Parts de collision**, **45 repères**, 0 pièce cachée. Aucune SurfaceAppearance refusée, aucun avertissement. `_Water` du torrent à transparence 0,25. Aucune MeshPart ne collisionne.
- Contrôle visuel : `docs/reports/import-kit-street-studio-2026-12-09.jpg` (copie des 19 objets sur un sol temporaire, petits objets à droite, pont, lampadaires, bûcher, escalier et torrent à gauche ; caméra côté −Z. Rien à l'envers, bannières et lanternes visibles côté −Z, neige en haut. Copie et sol supprimés après). Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion : `InsertService:LoadAsset` dans `execute_luau` (Édition) au lieu de `insert_asset` un par un. Contrôle préalable sur `Lamp_Classic` : même contenu et même orientation (rotation 0) que `insert_asset`, sans `PackageLink` ; la copie de contrôle a été supprimée. `FinishImport` (copie Studio identique à `tools/studio/FinishImport.luau`, 5973 octets) appliqué tel quel, demi-tour de façade compris.
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les scripts des lots F, G, H, I, K) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS`, `EXTRA` et `MAPS` du script (mêmes valeurs ; certaines tables recopiées en écriture compacte). Le résultat est le même que le collage du fichier entier.
- Aucun objet existant supprimé ni renommé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
