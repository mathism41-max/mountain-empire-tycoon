# Import — Kit du télésiège 4 places (lot H) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot H de `docs/reports/art-inventaire-planches-2026-12-09.md` ; étape U3 (télésièges animés).

Planches suivies (`assets/references/objets/`) : **67** (télésiège des 3 paliers), **27** (gare de départ : poulie, portillons, cabine du perchman, charpente, enseigne), **05** (pylône à balanciers), **06** (siège 4 places). Aucun texte ni logo (DEC-050) : enseigne vierge, protection rouge unie. Palier 1 en bruns, gris et blanc (DEC-077).

Planches de contrôle : `assets/models/kit_chair/kit_chair_sheet.png` (objets étiquetés, avatar de 5 studs) et `kit_chair_ligne.png` (ligne composée : gare aval, 2 pylônes, gare amont, câbles et sièges, rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_chair.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_chair.py -- . [--no-render]`
- Source : `assets/blender/kit_chair/kit_chair.blend`
- Export : `assets/models/kit_chair/seat_a.fbx` (90 Ko) → `MET_KitChair_Seat_A`
- Export : `assets/models/kit_chair/seat_a_look2.fbx` (58 Ko) → `MET_KitChair_Seat_A_Look2`
- Export : `assets/models/kit_chair/seat_a_look1.fbx` (23 Ko) → `MET_KitChair_Seat_A_Look1`
- Export : `assets/models/kit_chair/pylon_a.fbx` (81 Ko) → `MET_KitChair_Pylon_A`
- Export : `assets/models/kit_chair/pylon_a_look2.fbx` (40 Ko) → `MET_KitChair_Pylon_A_Look2`
- Export : `assets/models/kit_chair/pylon_a_look1.fbx` (23 Ko) → `MET_KitChair_Pylon_A_Look1`
- Export : `assets/models/kit_chair/stationbottom_a.fbx` (165 Ko) → `MET_KitChair_StationBottom_A`
- Export : `assets/models/kit_chair/stationbottom_a_look2.fbx` (119 Ko) → `MET_KitChair_StationBottom_A_Look2`
- Export : `assets/models/kit_chair/stationbottom_a_look1.fbx` (41 Ko) → `MET_KitChair_StationBottom_A_Look1`
- Export : `assets/models/kit_chair/stationtop_a.fbx` (105 Ko) → `MET_KitChair_StationTop_A`
- Export : `assets/models/kit_chair/stationtop_a_look2.fbx` (69 Ko) → `MET_KitChair_StationTop_A_Look2`
- Export : `assets/models/kit_chair/stationtop_a_look1.fbx` (32 Ko) → `MET_KitChair_StationTop_A_Look1`
- Image de contrôle : `assets/models/kit_chair/kit_chair_sheet.png`
- Image de contrôle : `assets/models/kit_chair/kit_chair_ligne.png`
- Finition Studio : `tools/blender/finish_kit_chair_studio.luau` (généré, non exécuté)

## `MET_KitChair_Seat_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1640** (budget 2200) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **8,60 × 8,85 × 4,60 studs** (2,41 × 2,48 × 1,29 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_Seat_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_Seat_A_Bar_Iron` | 56 | Metal | #2A2D33 | — |
| `MET_KitChair_Seat_A_Bar_SeatDark` | 176 | Leather | #1E1F24 | — |
| `MET_KitChair_Seat_A_Bar_Steel` | 276 | Metal | #8E959C | — |
| `MET_KitChair_Seat_A_Iron` | 56 | Metal | #2A2D33 | — |
| `MET_KitChair_Seat_A_SeatDark` | 104 | Leather | #1E1F24 | — |
| `MET_KitChair_Seat_A_SeatRed` | 352 | Fabric | #C8282E | — |
| `MET_KitChair_Seat_A_Steel` | 612 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Siège 4 places, palier 3 (planches 06, 67) : cadre tubulaire d'acier coudé, 4 coussins rouges (`_SeatRed`) à séparations et dossier noirs (`_SeatDark`), accoudoirs, pince sur le câble.
- **Pivot** au bas du siège (repose-pieds), centré ; **repère `Grip`** = point d'accroche sur le câble, 8,50 studs au-dessus (attribut `GripDrop`) : CFrame du siège = CFrame du point de câble × CFrame.new(0, −8,50, 0). Avant du siège = sens de la marche (−Z Roblox).
- **Garde-corps** : groupe `Bar` (barre, bras, 4 repose-pieds) modélisé **abaissé** ; pour le relever, tourner les pièces `_Bar_` autour de l'axe X du repère `BarHinge`, de 0 à 100° (angle positif : la barre monte et passe au-dessus des têtes). Repères `Seat_1` à `Seat_4` : places des passagers (assis, regard vers l'avant).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 8,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_1` | (-2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `BarHinge` | (0,00 ; 5,40 ; 1,30) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `GripDrop` = 8.5, `BarOpenDeg` = 100.

## `MET_KitChair_Seat_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **920** (budget 1200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **8,30 × 8,85 × 2,90 studs** (2,32 × 2,48 × 0,81 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_Seat_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_Seat_A_Look2_Iron` | 56 | Metal | #2A2D33 | — |
| `MET_KitChair_Seat_A_Look2_Steel` | 636 | Metal | #8E959C | — |
| `MET_KitChair_Seat_A_Look2_WoodLight` | 220 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Siège palier 2 (planche 67) : banc de 3 lattes et 2 planches de dossier en bois clair texturé sur cadre tubulaire, sans garde-corps. Même pince, même repère `Grip`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 8,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_1` | (-2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `GripDrop` = 8.5.

## `MET_KitChair_Seat_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **80** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,60 × 8,80 × 3,20 studs** (2,41 × 2,46 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_Seat_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_Seat_A_Look1_BlockLight` | 24 | SmoothPlastic | #8A5A34 | — |
| `MET_KitChair_Seat_A_Look1_BlockStone` | 48 | SmoothPlastic | #8C8C88 | — |

Pièces nommées pour le code :
- Siège palier 1 « blocs » (DEC-077, planche 67) : suspente et montants gris, assise et dossier brun clair. Même repère `Grip`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 8,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_1` | (-2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `GripDrop` = 8.5.

## `MET_KitChair_Pylon_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1572** (budget 2200) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **11,60 × 19,97 × 5,60 studs** (3,25 × 5,59 × 1,57 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_Pylon_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_Pylon_A_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitChair_Pylon_A_Iron` | 472 | Metal | #2A2D33 | — |
| `MET_KitChair_Pylon_A_Pad_Fabric` | 44 | Fabric | #C8282E | — |
| `MET_KitChair_Pylon_A_Pad_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_KitChair_Pylon_A_Rubber` | 160 | Rubber | #1C1C1E | — |
| `MET_KitChair_Pylon_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitChair_Pylon_A_SnowShade` | 20 | Snow | #C9D6EA | — |
| `MET_KitChair_Pylon_A_Steel` | 732 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Pylône palier 3 (planche 05) : socle de béton à platine boulonnée, fût tubulaire d'acier, protection rouge (groupe `Pad`, unie : emblème en Decal posé par le jeu), échelle côté aval, traverse à jambes de force, **2 balanciers de 4 galets** (caoutchouc dans la gorge), passerelle à garde-corps enneigée.
- Câbles posés sur les galets à **20,00 studs** (repères `Cable_L` = descente, côté −X ; `Cable_R` = montée, côté +X ; écart 10,00). −Z Roblox = haut de la ligne.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Cable_L` | (-5,00 ; 20,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Cable_R` | (5,00 ; 20,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 20.0, `CableOffset` = 5.0.

## `MET_KitChair_Pylon_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **468** (budget 900) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **11,20 × 20,00 × 2,90 studs** (3,14 × 5,60 × 0,81 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_Pylon_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_Pylon_A_Look2_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitChair_Pylon_A_Look2_Iron` | 136 | Metal | #2A2D33 | — |
| `MET_KitChair_Pylon_A_Look2_Rubber` | 64 | Rubber | #1C1C1E | — |
| `MET_KitChair_Pylon_A_Look2_Steel` | 216 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Pylône palier 2 (planche 67) : fût d'acier simple, traverse en T, 2 galets par câble, sans échelle ni passerelle. Mêmes repères `Cable_L`, `Cable_R`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Cable_L` | (-5,00 ; 20,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Cable_R` | (5,00 ; 20,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 20.0, `CableOffset` = 5.0.

## `MET_KitChair_Pylon_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **68** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **11,60 × 20,00 × 2,60 studs** (3,25 × 5,60 × 0,73 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_Pylon_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_Pylon_A_Look1_BlockLight` | 24 | SmoothPlastic | #8A5A34 | — |
| `MET_KitChair_Pylon_A_Look1_BlockStone` | 36 | SmoothPlastic | #8C8C88 | — |

Pièces nommées pour le code :
- Pylône palier 1 « blocs » (DEC-077) : fût et traverse gris, sabots brun clair sous les câbles.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Cable_L` | (-5,00 ; 20,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Cable_R` | (5,00 ; 20,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 20.0, `CableOffset` = 5.0.

## `MET_KitChair_StationBottom_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3210** (budget 9000) |
| MeshParts | 23 |
| Size dans Studio (X × Y × Z) | **30,53 × 21,34 × 18,85 studs** (8,55 × 5,98 × 5,28 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_StationBottom_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_Cabin_Concrete` | 68 | Concrete | #9A9A96 | — |
| `MET_KitChair_StationBottom_A_Cabin_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_KitChair_StationBottom_A_Cabin_Iron` | 138 | Metal | #2A2D33 | — |
| `MET_KitChair_StationBottom_A_Cabin_Light` | 12 | Neon | #FFB65C | — |
| `MET_KitChair_StationBottom_A_Cabin_Snow` | 184 | Snow | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_Cabin_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitChair_StationBottom_A_Cabin_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitChair_StationBottom_A_Cabin_WoodDark` | 108 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitChair_StationBottom_A_Cabin_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitChair_StationBottom_A_Concrete` | 188 | Concrete | #9A9A96 | — |
| `MET_KitChair_StationBottom_A_Gates_Iron` | 252 | Metal | #2A2D33 | — |
| `MET_KitChair_StationBottom_A_Iron` | 636 | Metal | #2A2D33 | — |
| `MET_KitChair_StationBottom_A_Light` | 24 | Neon | #FFB65C | — |
| `MET_KitChair_StationBottom_A_Rubber` | 240 | Rubber | #1C1C1E | — |
| `MET_KitChair_StationBottom_A_Screen` | 36 | Neon | #4FA3D9 | — |
| `MET_KitChair_StationBottom_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitChair_StationBottom_A_Snow` | 292 | Snow | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_SnowShade` | 140 | Snow | #C9D6EA | — |
| `MET_KitChair_StationBottom_A_Steel` | 224 | Metal | #8E959C | — |
| `MET_KitChair_StationBottom_A_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitChair_StationBottom_A_Timber` | 276 | Wood | #4A3020 | — |
| `MET_KitChair_StationBottom_A_WoodDark` | 88 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Gare aval (départ) du télésiège, palier 3 : socle de 16 × 16 studs, quai à 1,00 stud. **Poulie horizontale** de rayon 5,00 centrée sur le pivot, câble à **9,70 studs** (repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).
- −Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`).
- Embarquement au repère `Board` (côté montée, juste après la poulie) ; file d'attente depuis `Queue` ; portillons (groupe `Gates` : vantaux à ouvrir par le code) et bornes à écran ; cabine du perchman (groupe `Cabin`) **hors du socle**, côté +X, sur son propre soubassement (voir « Contrat »).
- Palier 3 (planches 27 et 67) : piliers de pierre à chapeaux enneigés, poteaux et fermes de bois sombre, toit de planches très enneigé à glaçons, carter et bras d'entraînement d'acier, poulie à 8 rayons garnie de caoutchouc, 2 lanternes et lanterne de la cabine (`Light_*`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 9,70 ; 0,00) | — |
| `Cable_L` | (-5,00 ; 9,70 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Cable_R` | (5,00 ; 9,70 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Board` | (5,00 ; 1,00 ; -0,50) | LookVector (0 ; 0 ; -1) |
| `Queue` | (4,50 ; 0,00 ; 12,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 14,90 ; 8,10) | LookVector (0 ; 0 ; 1) |
| `Light_1` | (-7,40 ; 11,45 ; 7,55) | — |
| `Light_2` | (7,40 ; 11,45 ; 7,55) | — |
| `Light_3` | (12,90 ; 4,80 ; 5,85) | — |

Collisions : dossier `Colliders`, 3 Parts invisibles (Body_1, Body_2, Body_3) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 9.7, `CableOffset` = 5.0.

## `MET_KitChair_StationBottom_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1912** (budget 6000) |
| MeshParts | 18 |
| Size dans Studio (X × Y × Z) | **30,19 × 20,71 × 18,60 studs** (8,45 × 5,80 × 5,21 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_StationBottom_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_Look2_Cabin_Concrete` | 68 | Concrete | #9A9A96 | — |
| `MET_KitChair_StationBottom_A_Look2_Cabin_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_KitChair_StationBottom_A_Look2_Cabin_Iron` | 36 | Metal | #2A2D33 | — |
| `MET_KitChair_StationBottom_A_Look2_Cabin_Snow` | 184 | Snow | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_Look2_Cabin_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitChair_StationBottom_A_Look2_Cabin_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitChair_StationBottom_A_Look2_Cabin_WoodLight` | 192 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitChair_StationBottom_A_Look2_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_KitChair_StationBottom_A_Look2_Gates_Iron` | 168 | Metal | #2A2D33 | — |
| `MET_KitChair_StationBottom_A_Look2_Iron` | 348 | Metal | #2A2D33 | — |
| `MET_KitChair_StationBottom_A_Look2_Screen` | 24 | Neon | #4FA3D9 | — |
| `MET_KitChair_StationBottom_A_Look2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitChair_StationBottom_A_Look2_Snow` | 116 | Snow | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_Look2_SnowShade` | 60 | Snow | #C9D6EA | — |
| `MET_KitChair_StationBottom_A_Look2_Steel` | 168 | Metal | #8E959C | — |
| `MET_KitChair_StationBottom_A_Look2_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitChair_StationBottom_A_Look2_WoodLight` | 364 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Gare aval (départ) du télésiège, palier 2 : socle de 16 × 16 studs, quai à 1,00 stud. **Poulie horizontale** de rayon 5,00 centrée sur le pivot, câble à **9,70 studs** (repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).
- −Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`).
- Embarquement au repère `Board` (côté montée, juste après la poulie) ; file d'attente depuis `Queue` ; portillons (groupe `Gates` : vantaux à ouvrir par le code) et bornes à écran ; cabine du perchman (groupe `Cabin`) **hors du socle**, côté +X, sur son propre soubassement (voir « Contrat »).
- Palier 2 : charpente de bois clair sans piliers de pierre, toit peu enneigé, poulie à 6 rayons, 2 portillons, cabine en bois clair.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 9,70 ; 0,00) | — |
| `Cable_L` | (-5,00 ; 9,70 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Cable_R` | (5,00 ; 9,70 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Board` | (5,00 ; 1,00 ; -0,50) | LookVector (0 ; 0 ; -1) |
| `Queue` | (4,50 ; 0,00 ; 12,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 14,90 ; 8,10) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 9.7, `CableOffset` = 5.0.

## `MET_KitChair_StationBottom_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **188** (budget 400) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **27,80 × 15,40 × 17,20 studs** (7,78 × 4,31 × 4,82 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_StationBottom_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_StationBottom_A_Look1_BlockDark` | 12 | SmoothPlastic | #6B4528 | — |
| `MET_KitChair_StationBottom_A_Look1_BlockLight` | 36 | SmoothPlastic | #8A5A34 | — |
| `MET_KitChair_StationBottom_A_Look1_BlockStone` | 84 | SmoothPlastic | #8C8C88 | — |
| `MET_KitChair_StationBottom_A_Look1_Cabin_BlockDark` | 12 | SmoothPlastic | #6B4528 | — |
| `MET_KitChair_StationBottom_A_Look1_Cabin_BlockLight` | 12 | SmoothPlastic | #8A5A34 | — |
| `MET_KitChair_StationBottom_A_Look1_Cabin_BlockStone` | 12 | SmoothPlastic | #8C8C88 | — |
| `MET_KitChair_StationBottom_A_Look1_White` | 12 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Gare aval (départ) du télésiège, palier 1 : socle de 16 × 16 studs, quai à 1,00 stud. **Poulie horizontale** de rayon 5,00 centrée sur le pivot, câble à **9,70 studs** (repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).
- −Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`).
- Embarquement au repère `Board` (côté montée, juste après la poulie) ; file d'attente depuis `Queue` ; portillons (groupe `Gates` : vantaux à ouvrir par le code) et bornes à écran ; cabine du perchman (groupe `Cabin`) **hors du socle**, côté +X, sur son propre soubassement (voir « Contrat »).
- Palier 1 « blocs » (DEC-077) : socle et pilier gris, disque de poulie, 2 poteaux brun clair, toit plat brun foncé coiffé de blanc, cabine en cube, barrière en bloc.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 9,70 ; 0,00) | — |
| `Cable_L` | (-5,00 ; 9,70 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Cable_R` | (5,00 ; 9,70 ; -8,00) | LookVector (0 ; 0 ; -1) |
| `Board` | (5,00 ; 1,00 ; -0,50) | LookVector (0 ; 0 ; -1) |
| `Queue` | (4,50 ; 0,00 ; 12,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 14,30 ; 8,70) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 9.7, `CableOffset` = 5.0.

## `MET_KitChair_StationTop_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1956** (budget 7000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **18,03 × 18,99 × 14,85 studs** (5,05 × 5,32 × 4,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_StationTop_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_StationTop_A_Concrete` | 188 | Concrete | #9A9A96 | — |
| `MET_KitChair_StationTop_A_Iron` | 564 | Metal | #2A2D33 | — |
| `MET_KitChair_StationTop_A_Light` | 24 | Neon | #FFB65C | — |
| `MET_KitChair_StationTop_A_Rubber` | 240 | Rubber | #1C1C1E | — |
| `MET_KitChair_StationTop_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitChair_StationTop_A_Snow` | 292 | Snow | #F4F7FB | — |
| `MET_KitChair_StationTop_A_SnowShade` | 140 | Snow | #C9D6EA | — |
| `MET_KitChair_StationTop_A_Steel` | 92 | Metal | #8E959C | — |
| `MET_KitChair_StationTop_A_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitChair_StationTop_A_Timber` | 216 | Wood | #4A3020 | — |
| `MET_KitChair_StationTop_A_WoodDark` | 88 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Gare amont (arrivée) du télésiège, palier 3 : socle de 12 × 12 studs, quai à 1,00 stud. **Poulie horizontale** de rayon 5,00 centrée sur le pivot, câble à **9,70 studs** (repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).
- −Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`).
- Débarquement au repère `Unload` (côté montée, regard vers +X Roblox : sortie latérale vers la piste).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 9,70 ; 0,00) | — |
| `Cable_L` | (-5,00 ; 9,70 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Cable_R` | (5,00 ; 9,70 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Unload` | (5,00 ; 1,00 ; -1,00) | LookVector (1 ; 0 ; 0) |
| `Sign` | (0,00 ; 13,90 ; 6,10) | LookVector (0 ; 0 ; 1) |
| `Light_1` | (-5,40 ; 10,45 ; 5,55) | — |
| `Light_2` | (5,40 ; 10,45 ; 5,55) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 9.7, `CableOffset` = 5.0.

## `MET_KitChair_StationTop_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **936** (budget 5000) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **17,36 × 18,36 × 14,60 studs** (4,86 × 5,14 × 4,09 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_StationTop_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_StationTop_A_Look2_Concrete` | 12 | Concrete | #9A9A96 | — |
| `MET_KitChair_StationTop_A_Look2_Iron` | 300 | Metal | #2A2D33 | — |
| `MET_KitChair_StationTop_A_Look2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitChair_StationTop_A_Look2_Snow` | 116 | Snow | #F4F7FB | — |
| `MET_KitChair_StationTop_A_Look2_SnowShade` | 60 | Snow | #C9D6EA | — |
| `MET_KitChair_StationTop_A_Look2_Steel` | 80 | Metal | #8E959C | — |
| `MET_KitChair_StationTop_A_Look2_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitChair_StationTop_A_Look2_WoodLight` | 304 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Gare amont (arrivée) du télésiège, palier 2 : socle de 12 × 12 studs, quai à 1,00 stud. **Poulie horizontale** de rayon 5,00 centrée sur le pivot, câble à **9,70 studs** (repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).
- −Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`).
- Débarquement au repère `Unload` (côté montée, regard vers +X Roblox : sortie latérale vers la piste).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 9,70 ; 0,00) | — |
| `Cable_L` | (-5,00 ; 9,70 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Cable_R` | (5,00 ; 9,70 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Unload` | (5,00 ; 1,00 ; -1,00) | LookVector (1 ; 0 ; 0) |
| `Sign` | (0,00 ; 13,90 ; 6,10) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 9.7, `CableOffset` = 5.0.

## `MET_KitChair_StationTop_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **140** (budget 300) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **14,00 × 14,40 × 13,20 studs** (3,92 × 4,03 × 3,70 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitChair_StationTop_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitChair_StationTop_A_Look1_BlockDark` | 12 | SmoothPlastic | #6B4528 | — |
| `MET_KitChair_StationTop_A_Look1_BlockLight` | 24 | SmoothPlastic | #8A5A34 | — |
| `MET_KitChair_StationTop_A_Look1_BlockStone` | 84 | SmoothPlastic | #8C8C88 | — |
| `MET_KitChair_StationTop_A_Look1_White` | 12 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Gare amont (arrivée) du télésiège, palier 1 : socle de 12 × 12 studs, quai à 1,00 stud. **Poulie horizontale** de rayon 5,00 centrée sur le pivot, câble à **9,70 studs** (repère `Bullwheel`) ; câbles vers la ligne aux repères `Cable_L` (−X, descente) et `Cable_R` (+X, montée).
- −Z Roblox = haut de la ligne (convention de `TrackModels`) : le public arrive par +Z Roblox (côté aval) ; enseigne VIERGE `_Sign_WoodLight` sous le pignon aval (repère `Sign`).
- Débarquement au repère `Unload` (côté montée, regard vers +X Roblox : sortie latérale vers la piste).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bullwheel` | (0,00 ; 9,70 ; 0,00) | — |
| `Cable_L` | (-5,00 ; 9,70 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Cable_R` | (5,00 ; 9,70 ; 6,00) | LookVector (0 ; 0 ; 1) |
| `Unload` | (5,00 ; 1,00 ; -1,00) | LookVector (1 ; 0 ; 0) |
| `Sign` | (0,00 ; 13,30 ; 6,70) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CableHeight` = 9.7, `CableOffset` = 5.0.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitChair_Seat_A` | siège 4 places, palier 3 (planches 06, 67) | 8,60 × 8,85 × 4,60 | 1640 / 2200 | 8 | `assets/models/kit_chair/seat_a.fbx` |
| `MET_KitChair_Seat_A_Look2` | siège banc de bois, palier 2 | 8,30 × 8,85 × 2,90 | 920 / 1200 | 4 | `assets/models/kit_chair/seat_a_look2.fbx` |
| `MET_KitChair_Seat_A_Look1` | siège en blocs, palier 1 (DEC-077) | 8,60 × 8,80 × 3,20 | 80 / 200 | 3 | `assets/models/kit_chair/seat_a_look1.fbx` |
| `MET_KitChair_Pylon_A` | pylône tubulaire à balanciers, palier 3 (planche 05) | 11,60 × 19,97 × 5,60 | 1572 / 2200 | 9 | `assets/models/kit_chair/pylon_a.fbx` |
| `MET_KitChair_Pylon_A_Look2` | pylône simple, palier 2 | 11,20 × 20,00 × 2,90 | 468 / 900 | 5 | `assets/models/kit_chair/pylon_a_look2.fbx` |
| `MET_KitChair_Pylon_A_Look1` | pylône en blocs, palier 1 | 11,60 × 20,00 × 2,60 | 68 / 200 | 3 | `assets/models/kit_chair/pylon_a_look1.fbx` |
| `MET_KitChair_StationBottom_A` | gare aval, palier 3 (planches 27, 67) | 30,53 × 21,34 × 18,85 | 3210 / 9000 | 23 | `assets/models/kit_chair/stationbottom_a.fbx` |
| `MET_KitChair_StationBottom_A_Look2` | gare aval, palier 2 | 30,19 × 20,71 × 18,60 | 1912 / 6000 | 18 | `assets/models/kit_chair/stationbottom_a_look2.fbx` |
| `MET_KitChair_StationBottom_A_Look1` | gare aval, palier 1 blocs | 27,80 × 15,40 × 17,20 | 188 / 400 | 8 | `assets/models/kit_chair/stationbottom_a_look1.fbx` |
| `MET_KitChair_StationTop_A` | gare amont, palier 3 | 18,03 × 18,99 × 14,85 | 1956 / 7000 | 12 | `assets/models/kit_chair/stationtop_a.fbx` |
| `MET_KitChair_StationTop_A_Look2` | gare amont, palier 2 | 17,36 × 18,36 × 14,60 | 936 / 5000 | 9 | `assets/models/kit_chair/stationtop_a_look2.fbx` |
| `MET_KitChair_StationTop_A_Look1` | gare amont, palier 1 blocs | 14,00 × 14,40 × 13,20 | 140 / 300 | 5 | `assets/models/kit_chair/stationtop_a_look1.fbx` |

**12 objets** : 13090 triangles en tout, de 68 à 3210 par objet. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot : la cabine des gares aval l'élargit).

## Contrat avec le code (à valider par le Lead)

- **Écart des câbles** : siège de 7,60 studs (4 avatars) → câbles à ±5,00 studs (écart 10,00, 2,4 studs entre deux sièges qui se croisent). Le greybox de `TrackModels` (CHAIR_LOOK) a `cableOffset = 3,5` : **à passer à 5** (Lead), sinon les sièges montants et descendants se touchent.
- **Hauteur du câble** : 20,00 studs sur les pylônes (= `cableHeight` actuel, inchangé) ; **9,70 studs** dans les gares (greybox : `stationCableHeight = 12`, **à passer à 9,70**) pour que le siège (pince 8,50 studs au-dessus du repose-pieds) frôle le quai (1,00 stud) à l'embarquement. Attributs `CableHeight` et `CableOffset` posés sur chaque gare et chaque pylône.
- **Socles** : gare aval 16 × 16, gare amont 12 × 12 (= `ChairStationSizes`, inchangés). La **cabine du perchman** déborde du socle côté +X (x de 8,4 à 13,6) sur son propre soubassement : soit le Lead mesure aussi le sol sous la cabine (proposition : échantillon supplémentaire), soit il cache le groupe `Cabin` quand le sol descend de plus de 1 stud.
- **Sens** : −Z Roblox = haut de la ligne (gares et pylônes). Câble montant côté +X (`Cable_R`), descendant côté −X (`Cable_L`) ; siège posé avec LookVector = sens de la marche.
- **Sièges** : pivot au bas du siège ; `Grip` = point du câble ; garde-corps `Bar` à relever (0 → 100°, axe X de `BarHinge`) en gare et à abaisser après l'embarquement (U3, télésièges animés).
- **Paliers** (DEC-056, DEC-077) : `_Look2` et `_Look1` gardent la même emprise et les mêmes repères : remplacer au même CFrame.

## Combinaisons proposées

- **Ligne complète** (voir `kit_chair_ligne.png`) : `StationBottom_A` + `Pylon_A` tous les 40 studs (`PylonSpacing`) + `StationTop_A`, sièges tous les 40 studs sur chaque câble (`hangerSpacing`).
- **File d'attente** : poteaux rouges et cordons du lot D (`MET_KitSlope_QueuePost_Red`, `QueueRope_*`, DEC-078) depuis le repère `Queue` jusqu'aux portillons.
- **Vieux télésiège d'Émile** (histoire) : il garde ses objets P7 (`MET_Lift_ChairSeat_A`) ; ce kit sert au télésiège 4 places construit par le joueur (alpha, lot 2).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitChair`) :
   - `FinishImport { name = "MET_KitChair_Seat_A", folder = "KitChair", x = 8.6, y = 8.85, z = 4.6, parts = 8 }`
   - `FinishImport { name = "MET_KitChair_Seat_A_Look2", folder = "KitChair", x = 8.3, y = 8.85, z = 2.9, parts = 4 }`
   - `FinishImport { name = "MET_KitChair_Seat_A_Look1", folder = "KitChair", x = 8.6, y = 8.8, z = 3.2, parts = 3 }`
   - `FinishImport { name = "MET_KitChair_Pylon_A", folder = "KitChair", x = 11.6, y = 19.97, z = 5.6, parts = 9 }`
   - `FinishImport { name = "MET_KitChair_Pylon_A_Look2", folder = "KitChair", x = 11.2, y = 20, z = 2.9, parts = 5 }`
   - `FinishImport { name = "MET_KitChair_Pylon_A_Look1", folder = "KitChair", x = 11.6, y = 20, z = 2.6, parts = 3 }`
   - `FinishImport { name = "MET_KitChair_StationBottom_A", folder = "KitChair", x = 30.53, y = 21.34, z = 18.85, parts = 23 }`
   - `FinishImport { name = "MET_KitChair_StationBottom_A_Look2", folder = "KitChair", x = 30.19, y = 20.71, z = 18.6, parts = 18 }`
   - `FinishImport { name = "MET_KitChair_StationBottom_A_Look1", folder = "KitChair", x = 27.8, y = 15.4, z = 17.2, parts = 8 }`
   - `FinishImport { name = "MET_KitChair_StationTop_A", folder = "KitChair", x = 18.03, y = 18.99, z = 14.85, parts = 12 }`
   - `FinishImport { name = "MET_KitChair_StationTop_A_Look2", folder = "KitChair", x = 17.36, y = 18.36, z = 14.6, parts = 9 }`
   - `FinishImport { name = "MET_KitChair_StationTop_A_Look1", folder = "KitChair", x = 14, y = 14.4, z = 13.2, parts = 5 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_chair_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `SeatRed`, `SeatDark`, `Screen`, `Void` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Contrat du greybox à ajuster par le Lead (écart des câbles 10, câble des gares à 9,7) : sans ce changement, les sièges se touchent et flottent en gare.
- Animation (sièges qui avancent, poulie qui tourne, garde-corps) : code du Lead (U3) ; aucune animation dans les FBX. La poulie est une pièce fixe : pour la faire tourner, le Lead peut la séparer (proposition : groupe `Wheel` dans une version suivante).
- Câbles : non modélisés (Beam ou Parts posés par le code entre les repères).
- Ressources gratuites (DEC-083) : aucun télésiège libre de droits qui suive les planches dans les packs déjà téléchargés ; tout est modélisé.

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur DEC-093 §5)

### Envoi Open Cloud
Statut : **12 envoyés, 12 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image à envoyer. Aucun refus. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_KitChair_Seat_A` | 112346716250001 |
| `MET_KitChair_Seat_A_Look2` | 73132465341602 |
| `MET_KitChair_Seat_A_Look1` | 105206885529097 |
| `MET_KitChair_Pylon_A` | 91859267520276 |
| `MET_KitChair_Pylon_A_Look2` | 110052842692540 |
| `MET_KitChair_Pylon_A_Look1` | 92814063746685 |
| `MET_KitChair_StationBottom_A` | 78174644994721 |
| `MET_KitChair_StationBottom_A_Look2` | 85478346701680 |
| `MET_KitChair_StationBottom_A_Look1` | 126730300788133 |
| `MET_KitChair_StationTop_A` | 93827115850738 |
| `MET_KitChair_StationTop_A_Look2` | 108918008580153 |
| `MET_KitChair_StationTop_A_Look1` | 99206572732384 |

`tools/blender/finish_kit_chair_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 347). **Pas vérifié en jeu** (pas de Play) : pose dans le monde et comportements = code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.KitChair` créé ; les 12 modèles y sont rangés. `FinishImport` : **12 tailles dans ± 2 %**, **MeshParts conformes pour les 12**, facteur 3,571 à 3,572, aucun quart de tour, aucune MeshPart sans clé. Écart d'arrondi : `StationBottom_A_Look2` 30,20 au lieu de 30,19 (X). Lien de package : aucun (voir mode d'insertion).
- Finition (`finish_kit_chair_studio.luau`, sélection sur les 12) : sortie `[MET] kit du télésiège (lot H) : 12 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **18 SurfaceAppearance**, **16 Parts de collision**, **60 repères**, 0 pièce cachée, attributs `GripDrop`, `BarOpenDeg`, `CableHeight`, `CableOffset` posés. Aucune MeshPart `_Void` dans les modèles (la clé magenta de la table EXTRA ne sert pas). Aucun avertissement. Aucune MeshPart ne collisionne.
- Contrôle visuel : `docs/reports/import-kit-chair-studio-2026-12-09.jpg` (copie des 12 objets sur un sol temporaire, gares aval et amont (3 apparences), pylônes et sièges ; caméra côté −Z. Rien à l'envers, toits enneigés en haut, poulies visibles. Copie et sol supprimés après). Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion : `InsertService:LoadAsset` dans `execute_luau` (Édition) au lieu de `insert_asset` un par un. Contrôle préalable sur `Lamp_Classic` : même contenu et même orientation (rotation 0) que `insert_asset`, sans `PackageLink` ; la copie de contrôle a été supprimée. `FinishImport` (copie Studio identique à `tools/studio/FinishImport.luau`, 5973 octets) appliqué tel quel, demi-tour de façade compris.
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les scripts des lots F, G, H, I, K) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS`, `EXTRA` et `MAPS` du script (mêmes valeurs ; certaines tables recopiées en écriture compacte). Le résultat est le même que le collage du fichier entier.
- Aucun objet existant supprimé ni renommé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
