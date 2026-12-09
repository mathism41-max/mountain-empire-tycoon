# Import — Kit de la forêt et des rochers (lot I) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot I de `docs/reports/art-inventaire-planches-2026-12-09.md` ; pistes plus belles (U3).

Planches suivies (`assets/references/objets/`) : **135** (forêt : tronc couché, buissons enneigés, souches) et **54** (kit de rochers et falaises enneigés au style « plat » à facettes : 3 tailles de rochers, amas, falaises droites et d'angle, éperon). Les sapins existent déjà (`MET_Tree_Fir_S/M/L`, `MET_Tree_FirSnow_A`).

Formes tirées au hasard avec une graine fixe (le script redonne les mêmes modèles).

## Fichiers

- Script : `tools/blender/model_kit_forest.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_forest.py -- . [--no-render]`
- Source : `assets/blender/kit_forest/kit_forest.blend`
- Export : `assets/models/kit_forest/rock_s_a.fbx` (25 Ko) → `MET_KitForest_Rock_S_A`
- Export : `assets/models/kit_forest/rock_s_b.fbx` (25 Ko) → `MET_KitForest_Rock_S_B`
- Export : `assets/models/kit_forest/rock_s_c.fbx` (25 Ko) → `MET_KitForest_Rock_S_C`
- Export : `assets/models/kit_forest/rock_m_a.fbx` (25 Ko) → `MET_KitForest_Rock_M_A`
- Export : `assets/models/kit_forest/rock_m_b.fbx` (26 Ko) → `MET_KitForest_Rock_M_B`
- Export : `assets/models/kit_forest/rock_m_c.fbx` (25 Ko) → `MET_KitForest_Rock_M_C`
- Export : `assets/models/kit_forest/rock_l_a.fbx` (26 Ko) → `MET_KitForest_Rock_L_A`
- Export : `assets/models/kit_forest/rock_l_b.fbx` (26 Ko) → `MET_KitForest_Rock_L_B`
- Export : `assets/models/kit_forest/rock_l_c.fbx` (26 Ko) → `MET_KitForest_Rock_L_C`
- Export : `assets/models/kit_forest/rock_cluster.fbx` (41 Ko) → `MET_KitForest_Rock_Cluster`
- Export : `assets/models/kit_forest/cliff_straight_a.fbx` (29 Ko) → `MET_KitForest_Cliff_Straight_A`
- Export : `assets/models/kit_forest/cliff_straight_b.fbx` (29 Ko) → `MET_KitForest_Cliff_Straight_B`
- Export : `assets/models/kit_forest/cliff_corner_a.fbx` (32 Ko) → `MET_KitForest_Cliff_Corner_A`
- Export : `assets/models/kit_forest/cliff_corner_b.fbx` (31 Ko) → `MET_KitForest_Cliff_Corner_B`
- Export : `assets/models/kit_forest/spur_a.fbx` (27 Ko) → `MET_KitForest_Spur_A`
- Export : `assets/models/kit_forest/log_fallen.fbx` (36 Ko) → `MET_KitForest_Log_Fallen`
- Export : `assets/models/kit_forest/bush_s.fbx` (43 Ko) → `MET_KitForest_Bush_S`
- Export : `assets/models/kit_forest/bush_m.fbx` (51 Ko) → `MET_KitForest_Bush_M`
- Export : `assets/models/kit_forest/bush_l.fbx` (59 Ko) → `MET_KitForest_Bush_L`
- Export : `assets/models/kit_forest/stump_split.fbx` (32 Ko) → `MET_KitForest_Stump_Split`
- Image de contrôle : `assets/models/kit_forest/kit_forest_sheet.png`
- Image de contrôle : `assets/models/kit_forest/kit_forest_lisiere.png`
- Finition Studio : `tools/blender/finish_kit_forest_studio.luau` (généré, non exécuté)

## `MET_KitForest_Rock_S_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **80** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,12 × 1,54 × 2,61 studs** (0,87 × 0,43 × 0,73 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_S_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_S_A_RockFlat` | 50 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_S_A_Snow` | 22 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé S (variante A, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_S_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **80** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,65 × 1,21 × 2,33 studs** (1,02 × 0,34 × 0,65 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_S_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_S_B_RockFlat` | 46 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_S_B_Snow` | 26 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé S (variante B, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_S_C`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **76** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **2,74 × 1,86 × 2,61 studs** (0,77 × 0,52 × 0,73 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_S_C_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_S_C_RockFlat` | 48 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_S_C_Snow` | 20 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé S (variante C, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_M_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **92** (budget 260) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **5,55 × 2,81 × 4,39 studs** (1,55 × 0,79 × 1,23 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_M_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_M_A_RockFlat` | 60 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_M_A_Snow` | 24 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé M (variante A, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_M_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **102** (budget 260) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **6,60 × 2,37 × 3,63 studs** (1,85 × 0,66 × 1,02 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_M_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_M_B_RockFlat` | 66 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_M_B_Snow` | 28 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé M (variante B, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_M_C`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **88** (budget 260) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **5,07 × 3,22 × 4,85 studs** (1,42 × 0,90 × 1,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_M_C_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_M_C_RockFlat` | 58 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_M_C_Snow` | 22 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé M (variante C, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_L_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **110** (budget 320) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **9,98 × 5,14 × 7,55 studs** (2,79 × 1,44 × 2,11 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_L_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_L_A_RockFlat` | 70 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_L_A_Snow` | 32 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé L (variante A, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_L_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **116** (budget 320) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **11,37 × 4,09 × 6,49 studs** (3,18 × 1,15 × 1,82 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_L_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_L_B_RockFlat` | 72 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_L_B_Snow` | 36 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé L (variante B, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_L_C`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **108** (budget 320) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **7,74 × 6,09 × 8,75 studs** (2,17 × 1,71 × 2,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_L_C_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_L_C_RockFlat` | 74 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_L_C_Snow` | 26 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Rocher isolé L (variante C, planche 54) : roche grise à facettes `_RockFlat` (ombrage plat, matière Rock), calotte de neige `_Snow`. Posé au sol (assise plate) ; l'enfoncer de 0,2 à 0,5 stud dans la neige pour un raccord sans jour.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Rock_Cluster`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **454** (budget 1400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **9,79 × 4,49 × 7,87 studs** (2,74 × 1,26 × 2,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Rock_Cluster_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Rock_Cluster_RockFlat` | 302 | Rock | #8C8C88 | — |
| `MET_KitForest_Rock_Cluster_Snow` | 144 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Amas de rochers (planche 54) : un gros bloc et 7 éclats autour, tous à facettes et enneigés.

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Cliff_Straight_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **182** (budget 1200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **16,22 × 12,14 × 7,07 studs** (4,54 × 3,40 × 1,98 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Cliff_Straight_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Cliff_Straight_A_RockFlat` | 90 | Rock | #8C8C88 | — |
| `MET_KitForest_Cliff_Straight_A_Snow` | 84 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Falaise droite de 16 studs (planche 54) : 4 pans de roche à facettes verticales, hauteur 10 à 12, profondeur 6, neige sur chaque crête. **Bords plats à ±8 studs** (repères `End_L`, `End_R`) : les morceaux A et B se mettent bout à bout en alternance ; la face sculptée est −Y Blender (+Z Roblox), le dos est plat (contre le talus, côté −Z Roblox).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `End_L` | (-8,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `End_R` | (8,00 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Cliff_Straight_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **178** (budget 1200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **16,22 × 11,99 × 8,04 studs** (4,54 × 3,36 × 2,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Cliff_Straight_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Cliff_Straight_B_RockFlat` | 84 | Rock | #8C8C88 | — |
| `MET_KitForest_Cliff_Straight_B_Snow` | 86 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Falaise droite de 16 studs (planche 54) : 4 pans de roche à facettes verticales, hauteur 10 à 12, profondeur 6, neige sur chaque crête. **Bords plats à ±8 studs** (repères `End_L`, `End_R`) : les morceaux A et B se mettent bout à bout en alternance ; la face sculptée est −Y Blender (+Z Roblox), le dos est plat (contre le talus, côté −Z Roblox).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `End_L` | (-8,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `End_R` | (8,00 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Cliff_Corner_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **264** (budget 1600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **16,23 × 12,45 × 16,21 studs** (4,54 × 3,49 × 4,54 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Cliff_Corner_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Cliff_Corner_A_RockFlat` | 136 | Rock | #8C8C88 | — |
| `MET_KitForest_Cliff_Corner_A_Snow` | 120 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Falaise d'angle (planche 54) : 2 ailes de 11 studs à angle droit autour du pivot, mêmes bords plats que les falaises droites (repères `End_L` côté −X, `End_R` côté −Z Roblox) ; faces sculptées à l'extérieur de l'angle (+Z et +X Roblox), dos plats à l'intérieur (contre le talus).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `End_L` | (-8,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `End_R` | (0,00 ; 0,00 ; -8,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Cliff_Corner_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **236** (budget 1600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **16,00 × 11,71 × 16,16 studs** (4,48 × 3,28 × 4,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Cliff_Corner_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Cliff_Corner_B_RockFlat` | 124 | Rock | #8C8C88 | — |
| `MET_KitForest_Cliff_Corner_B_Snow` | 104 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Falaise d'angle (planche 54) : 2 ailes de 11 studs à angle droit autour du pivot, mêmes bords plats que les falaises droites (repères `End_L` côté −X, `End_R` côté −Z Roblox) ; faces sculptées à l'extérieur de l'angle (+Z et +X Roblox), dos plats à l'intérieur (contre le talus).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `End_L` | (-8,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `End_R` | (0,00 ; 0,00 ; -8,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Spur_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **118** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,73 × 14,20 × 4,54 studs** (2,44 × 3,98 × 1,27 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Spur_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Spur_A_RockFlat` | 72 | Rock | #8C8C88 | — |
| `MET_KitForest_Spur_A_Snow` | 38 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Éperon rocheux (planche 54) : aiguille à facettes de 14 studs et contrefort, pointes enneigées ; repère de lisière, de crête ou de virage de piste (repère `Peak` : sommet).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Peak` | (0,90 ; 14,00 ; 0,20) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Log_Fallen`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **228** (budget 500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **8,95 × 2,05 × 2,79 studs** (2,51 × 0,57 × 0,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Log_Fallen_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Log_Fallen_Bark` | 64 | Wood | #4A3222 | — |
| `MET_KitForest_Log_Fallen_EndGrain` | 72 | Wood | #C99A62 | — |
| `MET_KitForest_Log_Fallen_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitForest_Log_Fallen_SnowShade` | 40 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Tronc couché (planche 135) : écorce `Bark`, bouts sciés à cernes `_EndGrain`, chicots de branches, boudin de neige sur le dessus, congères au pied. Longueur 8 studs, diamètre 1,5 (peut servir de banc rustique).

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitForest_Bush_S`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **533** (budget 600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,65 × 1,70 × 3,06 studs** (1,02 × 0,48 × 0,86 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Bush_S_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Bush_S_Shrub` | 425 | Grass | #2C4A33 | — |
| `MET_KitForest_Bush_S_Snow` | 100 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Buisson enneigé (planche 135) : 5 touffes de feuillage persistant `_Shrub` coiffées de neige `_Snow`. Sans collision (on le traverse).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitForest_Bush_M`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **738** (budget 800) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **5,30 × 2,44 × 4,48 studs** (1,48 × 0,68 × 1,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Bush_M_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Bush_M_Shrub` | 590 | Grass | #2C4A33 | — |
| `MET_KitForest_Bush_M_Snow` | 140 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Buisson enneigé (planche 135) : 7 touffes de feuillage persistant `_Shrub` coiffées de neige `_Snow`. Sans collision (on le traverse).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitForest_Bush_L`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **948** (budget 1000) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **6,09 × 3,19 × 7,13 studs** (1,71 × 0,89 × 2,00 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Bush_L_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Bush_L_Shrub` | 760 | Grass | #2C4A33 | — |
| `MET_KitForest_Bush_L_Snow` | 180 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Buisson enneigé (planche 135) : 9 touffes de feuillage persistant `_Shrub` coiffées de neige `_Snow`. Sans collision (on le traverse).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitForest_Stump_Split`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **204** (budget 400) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **3,06 × 2,30 × 3,20 studs** (0,86 × 0,64 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitForest_Stump_Split_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitForest_Stump_Split_Bark` | 124 | Wood | #4A3222 | — |
| `MET_KitForest_Stump_Split_EndGrain` | 36 | Wood | #C99A62 | — |
| `MET_KitForest_Stump_Split_Snow` | 36 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Souche (planche 135) : écorce, 5 racines apparentes, dessus scié à cernes, éclat de bois dressé et chapeau de neige. Complète les souches du dépôt.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitForest_Rock_S_A` | rocher isolé S, variante A (planche 54) | 3,12 × 1,54 × 2,61 | 80 / 200 | 3 | `assets/models/kit_forest/rock_s_a.fbx` |
| `MET_KitForest_Rock_S_B` | rocher isolé S, variante B (planche 54) | 3,65 × 1,21 × 2,33 | 80 / 200 | 3 | `assets/models/kit_forest/rock_s_b.fbx` |
| `MET_KitForest_Rock_S_C` | rocher isolé S, variante C (planche 54) | 2,74 × 1,86 × 2,61 | 76 / 200 | 3 | `assets/models/kit_forest/rock_s_c.fbx` |
| `MET_KitForest_Rock_M_A` | rocher isolé M, variante A (planche 54) | 5,55 × 2,81 × 4,39 | 92 / 260 | 3 | `assets/models/kit_forest/rock_m_a.fbx` |
| `MET_KitForest_Rock_M_B` | rocher isolé M, variante B (planche 54) | 6,60 × 2,37 × 3,63 | 102 / 260 | 3 | `assets/models/kit_forest/rock_m_b.fbx` |
| `MET_KitForest_Rock_M_C` | rocher isolé M, variante C (planche 54) | 5,07 × 3,22 × 4,85 | 88 / 260 | 3 | `assets/models/kit_forest/rock_m_c.fbx` |
| `MET_KitForest_Rock_L_A` | rocher isolé L, variante A (planche 54) | 9,98 × 5,14 × 7,55 | 110 / 320 | 3 | `assets/models/kit_forest/rock_l_a.fbx` |
| `MET_KitForest_Rock_L_B` | rocher isolé L, variante B (planche 54) | 11,37 × 4,09 × 6,49 | 116 / 320 | 3 | `assets/models/kit_forest/rock_l_b.fbx` |
| `MET_KitForest_Rock_L_C` | rocher isolé L, variante C (planche 54) | 7,74 × 6,09 × 8,75 | 108 / 320 | 3 | `assets/models/kit_forest/rock_l_c.fbx` |
| `MET_KitForest_Rock_Cluster` | amas de rochers (planche 54) | 9,79 × 4,49 × 7,87 | 454 / 1400 | 3 | `assets/models/kit_forest/rock_cluster.fbx` |
| `MET_KitForest_Cliff_Straight_A` | falaise droite de 16 studs, A (planche 54) | 16,22 × 12,14 × 7,07 | 182 / 1200 | 3 | `assets/models/kit_forest/cliff_straight_a.fbx` |
| `MET_KitForest_Cliff_Straight_B` | falaise droite de 16 studs, B | 16,22 × 11,99 × 8,04 | 178 / 1200 | 3 | `assets/models/kit_forest/cliff_straight_b.fbx` |
| `MET_KitForest_Cliff_Corner_A` | falaise d'angle, A (planche 54) | 16,23 × 12,45 × 16,21 | 264 / 1600 | 3 | `assets/models/kit_forest/cliff_corner_a.fbx` |
| `MET_KitForest_Cliff_Corner_B` | falaise d'angle, B | 16,00 × 11,71 × 16,16 | 236 / 1600 | 3 | `assets/models/kit_forest/cliff_corner_b.fbx` |
| `MET_KitForest_Spur_A` | éperon rocheux (planche 54) | 8,73 × 14,20 × 4,54 | 118 / 400 | 3 | `assets/models/kit_forest/spur_a.fbx` |
| `MET_KitForest_Log_Fallen` | tronc couché enneigé (planche 135) | 8,95 × 2,05 × 2,79 | 228 / 500 | 5 | `assets/models/kit_forest/log_fallen.fbx` |
| `MET_KitForest_Bush_S` | petit buisson enneigé (planche 135) | 3,65 × 1,70 × 3,06 | 533 / 600 | 3 | `assets/models/kit_forest/bush_s.fbx` |
| `MET_KitForest_Bush_M` | buisson enneigé moyen | 5,30 × 2,44 × 4,48 | 738 / 800 | 3 | `assets/models/kit_forest/bush_m.fbx` |
| `MET_KitForest_Bush_L` | grand buisson enneigé | 6,09 × 3,19 × 7,13 | 948 / 1000 | 3 | `assets/models/kit_forest/bush_l.fbx` |
| `MET_KitForest_Stump_Split` | souche à racines et éclat (planche 135) | 3,06 × 2,30 × 3,20 | 204 / 400 | 4 | `assets/models/kit_forest/stump_split.fbx` |

**20 objets** : 4935 triangles en tout, de 76 à 948 par objet.

## Pose

- Pivot au centre, au sol ; tout se tourne librement (aucune face privilégiée sauf les falaises : face −Z Roblox un peu plus bombée).
- **Rochers** : enfoncer de 0,2 à 0,5 stud dans la neige ; varier la rotation et l'échelle (0,8 à 1,3) pour multiplier les 9 rochers sans nouveau maillage.
- **Falaises** : morceaux de 16 studs bout à bout (A, B, A…), angles aux coins ; à poser sur un talus de Terrain (la falaise ne remplace pas le relief, Art Bible §27).
- **Buissons** : sans collision ; en lisière, au pied des sapins et des rochers, par groupes de 2 ou 3.
- Matière Rock (texture Roblox) sur `_RockFlat` ; aucune SurfaceAppearance (économie PS5).

## Combinaisons proposées

- **Lisière de piste** (voir `kit_forest_lisiere.png`) : falaises au fond, sapins du dépôt, rochers et amas au pied, tronc couché et souche, buissons en avant.
- **Virage de piste** : éperon au coude + 2 rochers L + buissons.
- **Sentier d'exploration** : tronc couché en travers (passage à enjamber), souches, buissons, rochers S.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitForest`) :
   - `FinishImport { name = "MET_KitForest_Rock_S_A", folder = "KitForest", x = 3.12, y = 1.54, z = 2.61, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_S_B", folder = "KitForest", x = 3.65, y = 1.21, z = 2.33, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_S_C", folder = "KitForest", x = 2.74, y = 1.86, z = 2.61, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_M_A", folder = "KitForest", x = 5.55, y = 2.81, z = 4.39, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_M_B", folder = "KitForest", x = 6.6, y = 2.37, z = 3.63, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_M_C", folder = "KitForest", x = 5.07, y = 3.22, z = 4.85, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_L_A", folder = "KitForest", x = 9.98, y = 5.14, z = 7.55, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_L_B", folder = "KitForest", x = 11.37, y = 4.09, z = 6.49, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_L_C", folder = "KitForest", x = 7.74, y = 6.09, z = 8.75, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Rock_Cluster", folder = "KitForest", x = 9.79, y = 4.49, z = 7.87, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Cliff_Straight_A", folder = "KitForest", x = 16.22, y = 12.14, z = 7.07, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Cliff_Straight_B", folder = "KitForest", x = 16.22, y = 11.99, z = 8.04, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Cliff_Corner_A", folder = "KitForest", x = 16.23, y = 12.45, z = 16.21, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Cliff_Corner_B", folder = "KitForest", x = 16, y = 11.71, z = 16.16, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Spur_A", folder = "KitForest", x = 8.73, y = 14.2, z = 4.54, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Log_Fallen", folder = "KitForest", x = 8.95, y = 2.05, z = 2.79, parts = 5 }`
   - `FinishImport { name = "MET_KitForest_Bush_S", folder = "KitForest", x = 3.65, y = 1.7, z = 3.06, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Bush_M", folder = "KitForest", x = 5.3, y = 2.44, z = 4.48, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Bush_L", folder = "KitForest", x = 6.09, y = 3.19, z = 7.13, parts = 3 }`
   - `FinishImport { name = "MET_KitForest_Stump_Split", folder = "KitForest", x = 3.06, y = 2.3, z = 3.2, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_forest_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `RockFlat`, `EndGrain`, `Shrub` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Les 5 rochers et 2 falaises plus anciens (P3) restent en place ; ce kit les complète au style de la planche 54.
- Ressources gratuites (DEC-083) : les rochers scannés Poly Haven sont trop lourds et trop réalistes pour le style « plat » de la planche ; buissons et tronc modélisés pour rester légers.

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur DEC-093 §5)

### Envoi Open Cloud
Statut : **20 envoyés, 20 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image à envoyer. Aucun refus. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_KitForest_Rock_S_A` | 127801156457691 |
| `MET_KitForest_Rock_S_B` | 123118057010446 |
| `MET_KitForest_Rock_S_C` | 114089243049648 |
| `MET_KitForest_Rock_M_A` | 118772575335080 |
| `MET_KitForest_Rock_M_B` | 139297468908925 |
| `MET_KitForest_Rock_M_C` | 77850509251340 |
| `MET_KitForest_Rock_L_A` | 84623788596984 |
| `MET_KitForest_Rock_L_B` | 101812579463100 |
| `MET_KitForest_Rock_L_C` | 124670418182171 |
| `MET_KitForest_Rock_Cluster` | 92663353796538 |
| `MET_KitForest_Cliff_Straight_A` | 111499653901244 |
| `MET_KitForest_Cliff_Straight_B` | 114961175771077 |
| `MET_KitForest_Cliff_Corner_A` | 136785344381094 |
| `MET_KitForest_Cliff_Corner_B` | 123084248378461 |
| `MET_KitForest_Spur_A` | 94146837823008 |
| `MET_KitForest_Log_Fallen` | 85933913566430 |
| `MET_KitForest_Bush_S` | 108255275666241 |
| `MET_KitForest_Bush_M` | 128907083571007 |
| `MET_KitForest_Bush_L` | 93708159034950 |
| `MET_KitForest_Stump_Split` | 107716444671029 |

`tools/blender/finish_kit_forest_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 347). **Pas vérifié en jeu** (pas de Play) : pose dans le monde et comportements = code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.KitForest` créé ; les 20 modèles y sont rangés. `FinishImport` : **20 tailles dans ± 2 %**, **MeshParts conformes pour les 20**, facteur 3,563 à 3,575, aucun quart de tour, aucune MeshPart sans clé. Écarts d'arrondi de 0,01 stud (≤ 0,4 %) sur 11 rochers, buissons et tronc (ex. `Rock_S_A` 3,11 × 1,54 × 2,60 au lieu de 3,12 × 1,54 × 2,61, `Bush_L` Z 7,14 au lieu de 7,13). Lien de package : aucun (voir mode d'insertion).
- Finition (`finish_kit_forest_studio.luau`, sélection sur les 20) : sortie `[MET] kit de la forêt et des rochers (lot I) : 20 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **0 SurfaceAppearance** (aucune clé texturée dans ce kit), **20 Parts de collision**, **9 repères**, 0 pièce cachée. Aucun avertissement. Aucune MeshPart ne collisionne.
- Contrôle visuel : `docs/reports/import-kit-forest-studio-2026-12-09.jpg` (copie des 20 objets sur un sol temporaire, falaises et éperon à gauche, rochers, buissons, tronc et souche à droite ; caméra côté −Z. Rien à l'envers, neige sur le dessus. Copie et sol supprimés après). Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion : `InsertService:LoadAsset` dans `execute_luau` (Édition) au lieu de `insert_asset` un par un. Contrôle préalable sur `Lamp_Classic` : même contenu et même orientation (rotation 0) que `insert_asset`, sans `PackageLink` ; la copie de contrôle a été supprimée. `FinishImport` (copie Studio identique à `tools/studio/FinishImport.luau`, 5973 octets) appliqué tel quel, demi-tour de façade compris.
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les scripts des lots F, G, H, I, K) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS`, `EXTRA` et `MAPS` du script (mêmes valeurs ; certaines tables recopiées en écriture compacte). Le résultat est le même que le collage du fichier entier.
- Aucun objet existant supprimé ni renommé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
