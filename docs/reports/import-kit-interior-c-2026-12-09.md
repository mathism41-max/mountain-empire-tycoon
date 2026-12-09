# Import — Kit intérieurs, suite (lot C) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot C de `docs/reports/art-inventaire-planches-2026-12-09.md` : la suite des intérieurs (café niv. 3, sport niv. 3, fromages niv. 3, grand chalet).

Planches suivies (`assets/references/objets/`) : **55** (lit, tables de nuit et lampes, armoire, skis, cadres, plante, peau de mouton, lanterne, lampadaire), **76** (mezzanine à balustres découpés), **79** (cave d'affinage), **104** (établi de fartage, casques, chaussures). Aucun texte, logo ni marque (DEC-050). Planches de contrôle : `assets/models/kit_interior/kit_interior_c_sheet.png` (objets étiquetés, avatar de 5 studs) et `kit_interior_c_rooms.png` (chambre, mezzanine, coin du loueur et cave composés, rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_interior_c.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_interior_c.py -- . [--no-render]`
- Source : `assets/blender/kit_interior/kit_interior_c.blend`
- Export : `assets/models/kit_interior/bed_double.fbx` (44 Ko) → `MET_KitIn_Bed_Double`
- Export : `assets/models/kit_interior/nightstand_lamp.fbx` (40 Ko) → `MET_KitIn_Nightstand_Lamp`
- Export : `assets/models/kit_interior/wardrobe.fbx` (33 Ko) → `MET_KitIn_Wardrobe`
- Export : `assets/models/kit_interior/skis_wall.fbx` (29 Ko) → `MET_KitIn_Skis_Wall`
- Export : `assets/models/kit_interior/frame_l.fbx` (32 Ko) → `MET_KitIn_Frame_L`
- Export : `assets/models/kit_interior/frame_s.fbx` (32 Ko) → `MET_KitIn_Frame_S`
- Export : `assets/models/kit_interior/plant_pot.fbx` (47 Ko) → `MET_KitIn_Plant_Pot`
- Export : `assets/models/kit_interior/sheepskin.fbx` (27 Ko) → `MET_KitIn_Sheepskin`
- Export : `assets/models/kit_interior/lantern_storm.fbx` (39 Ko) → `MET_KitIn_Lantern_Storm`
- Export : `assets/models/kit_interior/floorlamp.fbx` (30 Ko) → `MET_KitIn_FloorLamp`
- Export : `assets/models/kit_interior/railing_carved_8.fbx` (40 Ko) → `MET_KitIn_Railing_Carved_8`
- Export : `assets/models/kit_interior/mezzanine_8.fbx` (29 Ko) → `MET_KitIn_Mezzanine_8`
- Export : `assets/models/kit_interior/mezzanine_post.fbx` (19 Ko) → `MET_KitIn_Mezzanine_Post`
- Export : `assets/models/kit_interior/cheesecellar_rack.fbx` (48 Ko) → `MET_KitIn_CheeseCellar_Rack`
- Export : `assets/models/kit_interior/waxbench.fbx` (45 Ko) → `MET_KitIn_WaxBench`
- Export : `assets/models/kit_interior/helmetshelf.fbx` (73 Ko) → `MET_KitIn_HelmetShelf`
- Export : `assets/models/kit_interior/bootrack.fbx` (59 Ko) → `MET_KitIn_BootRack`
- Image de contrôle : `assets/models/kit_interior/kit_interior_c_sheet.png`
- Image de contrôle : `assets/models/kit_interior/kit_interior_c_rooms.png`
- Finition Studio : `tools/blender/finish_kit_interior_c_studio.luau` (généré, non exécuté)

## `MET_KitIn_Bed_Double`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **504** (budget 1000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **7,04 × 5,60 × 9,84 studs** (1,97 × 1,57 × 2,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Bed_Double_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Bed_Double_Cushion` | 88 | Fabric | #E6DCC6 | — |
| `MET_KitIn_Bed_Double_Duvet` | 204 | Fabric | #E8DEC9 | — |
| `MET_KitIn_Bed_Double_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitIn_Bed_Double_WoodDark` | 132 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Bed_Double_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Lit double à colonnes de bois sombre : tête de lit à 3 planches claires, pied de lit à 2 planches, longerons, couette crème retournée (`_Duvet`, normales lissées), 2 oreillers. Repère `Sleep` (milieu de la couette).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sleep` | (0,00 ; 2,70 ; 1,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Nightstand_Lamp`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **408** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **2,40 × 4,33 × 2,20 studs** (0,67 × 1,21 × 0,62 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Nightstand_Lamp_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Nightstand_Lamp_Brass` | 56 | Metal | #B08D57 | — |
| `MET_KitIn_Nightstand_Lamp_Glass` | 44 | SmoothPlastic | #FFB65C | — |
| `MET_KitIn_Nightstand_Lamp_WoodDark` | 108 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Nightstand_Lamp_WoodLight` | 192 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Table de nuit : tiroir à bouton de laiton, niche ouverte, plateau clair ; lampe à pied tourné et abat-jour ambré `_Glass` (lueur chaude la nuit par le code des vitres). Repère `Light` (PointLight éventuelle, posée par le code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 3,98 ; 0,15) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Wardrobe`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **216** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **5,40 × 8,20 × 2,80 studs** (1,51 × 2,30 × 0,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Wardrobe_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Wardrobe_Brass` | 40 | Metal | #B08D57 | — |
| `MET_KitIn_Wardrobe_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitIn_Wardrobe_WoodDark` | 108 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Wardrobe_WoodLight` | 48 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Armoire à 2 portes à panneaux (bois clair sur bâti sombre), tiroir bas, corniche, socle, boutons de laiton. Dos à poser contre le mur (+Z Roblox).

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Skis_Wall`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **164** (budget 500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,20 × 7,24 × 1,76 studs** (0,34 × 2,03 × 0,49 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Skis_Wall_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Skis_Wall_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_KitIn_Skis_Wall_Leather` | 60 | Leather | #3B2A20 | — |
| `MET_KitIn_Skis_Wall_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Paire de skis anciens en bois à spatules recourbées, fixations à câble (fer et cuir), appuyés contre le mur (pied à 0,6 stud du mur, haut contre le mur). Sans collision.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_Frame_L`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **120** (budget 200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **2,40 × 3,40 × 0,46 studs** (0,67 × 0,95 × 0,13 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Frame_L_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Frame_L_Cushion` | 12 | Fabric | #E6DCC6 | — |
| `MET_KitIn_Frame_L_Iron` | 40 | Metal | #2A2D33 | — |
| `MET_KitIn_Frame_L_Picture_Sepia` | 12 | SmoothPlastic | #8A7A62 | — |
| `MET_KitIn_Frame_L_WoodDark` | 48 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Cadre de bois sombre 2.4 × 3 studs, passe-partout crème, photo VIERGE (`_Picture_Sepia`, aplat sépia : une image ou un Decal se pose par le jeu sur le repère `Picture`), clou et fil de fer. Pivot au bas du cadre, dos contre le mur. Sans collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Picture` | (0,00 ; 1,50 ; -0,12) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_Frame_S`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **120** (budget 200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,60 × 1,80 × 0,46 studs** (0,45 × 0,50 × 0,13 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Frame_S_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Frame_S_Cushion` | 12 | Fabric | #E6DCC6 | — |
| `MET_KitIn_Frame_S_Iron` | 40 | Metal | #2A2D33 | — |
| `MET_KitIn_Frame_S_Picture_Sepia` | 12 | SmoothPlastic | #8A7A62 | — |
| `MET_KitIn_Frame_S_WoodDark` | 48 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Cadre de bois sombre 1.6 × 1.4 studs, passe-partout crème, photo VIERGE (`_Picture_Sepia`, aplat sépia : une image ou un Decal se pose par le jeu sur le repère `Picture`), clou et fil de fer. Pivot au bas du cadre, dos contre le mur. Sans collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Picture` | (0,00 ; 0,70 ; -0,12) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_Plant_Pot`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 700) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **4,25 × 3,18 × 4,23 studs** (1,19 × 0,89 × 1,18 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Plant_Pot_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Plant_Pot_Bark` | 44 | Wood | #4A3222 | — |
| `MET_KitIn_Plant_Pot_Leaf` | 540 | Grass | #4E7A3A | — |
| `MET_KitIn_Plant_Pot_Terracotta` | 88 | SmoothPlastic | #B0643C | — |

Pièces nommées pour le code :
- Plante d'intérieur en pot de terre cuite à bord roulé : 9 feuilles lancéolées (`_Leaf`, normales lissées) en gerbe.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Sheepskin`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **356** (budget 500) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **4,55 × 0,20 × 3,11 studs** (1,27 × 0,06 × 0,87 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Sheepskin_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Sheepskin_Fleece` | 348 | Fabric | #F1EADB | — |

Pièces nommées pour le code :
- Peau de mouton crème au contour irrégulier (4 pattes), toison en légers reliefs (`_Fleece`, normales lissées). Sans collision.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_Lantern_Storm`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **476** (budget 500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,16 × 2,38 × 1,00 studs** (0,32 × 0,67 × 0,28 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Lantern_Storm_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Lantern_Storm_Brass` | 44 | Metal | #B08D57 | — |
| `MET_KitIn_Lantern_Storm_Glass` | 100 | SmoothPlastic | #FFB65C | — |
| `MET_KitIn_Lantern_Storm_Iron` | 324 | Metal | #2A2D33 | — |

Pièces nommées pour le code :
- Lanterne tempête : réservoir de laiton, globe ambré `_Glass`, 4 montants et chapeau de fer, anse. Se pose sur une table ou se pend (repère `Handle`). Sans collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 0,95 ; 0,00) | — |
| `Handle` | (0,00 ; 2,35 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_FloorLamp`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **179** (budget 300) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,90 × 7,40 × 2,04 studs** (0,53 × 2,07 × 0,57 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_FloorLamp_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_FloorLamp_Brass` | 48 | Metal | #B08D57 | — |
| `MET_KitIn_FloorLamp_Glass` | 44 | SmoothPlastic | #FFB65C | — |
| `MET_KitIn_FloorLamp_WoodDark` | 79 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Lampadaire sur trépied de bois sombre, abat-jour ambré `_Glass` à 6,3 studs. Repère `Light`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (0,00 ; 6,80 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Railing_Carved_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **940** (budget 1400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,00 × 3,55 × 0,64 studs** (2,24 × 0,99 × 0,18 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Railing_Carved_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Railing_Carved_8_WoodDark` | 68 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Railing_Carved_8_WoodLight` | 864 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Garde-corps de mezzanine (planche 76), module de 8 studs : 8 balustres de planche découpés (profil à doubles festons : les découpes de deux planches voisines dessinent les jours en forme de vase), lisse basse, main courante. Hauteur 3,55 studs. Pivot au bas, au milieu de l'épaisseur ; se pose au bord du plancher (`Rail` du module `Mezzanine_8`) ou sur un balcon. Sert aussi en extérieur (balcons, passerelles).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_L` | (-4,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Snap_R` | (4,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Rail) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Mezzanine_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **200** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **9,10 × 12,05 × 8,20 studs** (2,55 × 3,37 × 2,30 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Mezzanine_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Mezzanine_8_Timber` | 84 | Wood | #4A3020 | — |
| `MET_KitIn_Mezzanine_8_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Mezzanine_8_WoodLight` | 96 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Module de mezzanine 8 × 8 studs (planche 76) : plancher de planches claires (dessus à 12 studs = hauteur d'étage), 3 solives, poutre de rive sombre côté vide (+Y Blender = −Z Roblox), poteau de bois à la gauche (vu du vide) avec aisselier. Modules côte à côte tous les 8 studs ; le dernier reçoit `Mezzanine_Post` à droite. Repère `Rail` = pose du garde-corps `Railing_Carved_8`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Rail` | (0,00 ; 12,00 ; -3,78) | LookVector (0 ; 0 ; -1) |
| `Floor` | (0,00 ; 12,00 ; 0,00) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Deck, Post) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Mezzanine_Post`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **44** (budget 200) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **4,77 × 10,23 × 1,10 studs** (1,34 × 2,86 × 0,31 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Mezzanine_Post_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Mezzanine_Post_Timber` | 36 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Poteau de fin de mezzanine avec aisselier vers l'intérieur (−X) : se pose au bord droit du dernier module (`Mezzanine_8` + 4 studs en X, 3,55 studs vers le vide en Y).

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.

## `MET_KitIn_CheeseCellar_Rack`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **916** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **6,76 × 8,60 × 2,76 studs** (1,89 × 2,41 × 0,77 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_CheeseCellar_Rack_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_CheeseCellar_Rack_Cheese` | 704 | SmoothPlastic | #E0A23E | — |
| `MET_KitIn_CheeseCellar_Rack_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_KitIn_CheeseCellar_Rack_Timber` | 72 | Wood | #4A3020 | — |
| `MET_KitIn_CheeseCellar_Rack_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Rayonnage de cave d'affinage (planche 79) : 4 montants, 5 tablettes de planches d'épicéa (`_WoodLight`), 18 meules dorées `_Cheese` (3 tailles, des places vides). Repères `Shelf_1` à `Shelf_5` (dessus des tablettes). Double face : s'adosse ou se place au milieu de la cave.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Shelf_1` | (0,00 ; 0,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Shelf_2` | (0,00 ; 2,10 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Shelf_3` | (0,00 ; 3,70 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Shelf_4` | (0,00 ; 5,30 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Shelf_5` | (0,00 ; 6,90 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_WaxBench`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **389** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **7,20 × 3,90 × 2,72 studs** (2,02 × 1,09 × 0,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_WaxBench_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_WaxBench_Iron` | 156 | Metal | #2A2D33 | — |
| `MET_KitIn_WaxBench_PisteBlue` | 12 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitIn_WaxBench_Red` | 72 | SmoothPlastic | #C8282E | — |
| `MET_KitIn_WaxBench_Timber` | 105 | Wood | #4A3020 | — |
| `MET_KitIn_WaxBench_White` | 24 | SmoothPlastic | #F2F2EE | — |
| `MET_KitIn_WaxBench_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Établi de fartage (planche 104, palier 3) : plateau sombre sur pieds écartés, 2 étaux de fer tenant un ski rouge, fer à farter, pain de fart bleu, racloir. Repère `Work` (place du loueur, devant l'établi).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Work` | (0,00 ; 0,00 ; -1,60) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_HelmetShelf`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1208** (budget 1600) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **5,04 × 6,60 × 1,50 studs** (1,41 × 1,85 × 0,42 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_HelmetShelf_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_HelmetShelf_Gear` | 308 | Fabric | #2B2D33 | — |
| `MET_KitIn_HelmetShelf_Lens` | 108 | SmoothPlastic | #2E3F66 | — |
| `MET_KitIn_HelmetShelf_Orange` | 100 | SmoothPlastic | #E8772E | — |
| `MET_KitIn_HelmetShelf_PisteBlue` | 200 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitIn_HelmetShelf_Red` | 200 | SmoothPlastic | #C8282E | — |
| `MET_KitIn_HelmetShelf_White` | 200 | SmoothPlastic | #F2F2EE | — |
| `MET_KitIn_HelmetShelf_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_HelmetShelf_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Étagère murale à casques (planche 104) : 3 niveaux, 9 casques de couleurs (rouge, blanc, bleu, sombre, orange) avec masque. Dos contre le mur.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_BootRack`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **844** (budget 1200) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **5,44 × 3,23 × 2,20 studs** (1,52 × 0,90 × 0,62 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_BootRack_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_BootRack_Gear` | 240 | Fabric | #2B2D33 | — |
| `MET_KitIn_BootRack_Iron` | 192 | Metal | #2A2D33 | — |
| `MET_KitIn_BootRack_PisteBlue` | 48 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitIn_BootRack_Red` | 48 | SmoothPlastic | #C8282E | — |
| `MET_KitIn_BootRack_Rubber` | 192 | Rubber | #1C1C1E | — |
| `MET_KitIn_BootRack_White` | 48 | SmoothPlastic | #F2F2EE | — |
| `MET_KitIn_BootRack_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_BootRack_WoodLight` | 56 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Râtelier à chaussures de ski (planche 104) : 2 rangs, 8 paires (coques de couleur, semelles, 2 boucles).

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitIn_Bed_Double` | lit double à colonnes (planche 55) | 7,04 × 5,60 × 9,84 | 504 / 1000 | 6 | `assets/models/kit_interior/bed_double.fbx` |
| `MET_KitIn_Nightstand_Lamp` | table de nuit et lampe (planche 55) | 2,40 × 4,33 × 2,20 | 408 / 600 | 5 | `assets/models/kit_interior/nightstand_lamp.fbx` |
| `MET_KitIn_Wardrobe` | armoire à 2 portes (planche 55) | 5,40 × 8,20 × 2,80 | 216 / 600 | 5 | `assets/models/kit_interior/wardrobe.fbx` |
| `MET_KitIn_Skis_Wall` | skis anciens contre le mur (planche 55) | 1,20 × 7,24 × 1,76 | 164 / 500 | 4 | `assets/models/kit_interior/skis_wall.fbx` |
| `MET_KitIn_Frame_L` | grand cadre, photo vierge (planche 55) | 2,40 × 3,40 × 0,46 | 120 / 200 | 5 | `assets/models/kit_interior/frame_l.fbx` |
| `MET_KitIn_Frame_S` | petit cadre, photo vierge (planche 55) | 1,60 × 1,80 × 0,46 | 120 / 200 | 5 | `assets/models/kit_interior/frame_s.fbx` |
| `MET_KitIn_Plant_Pot` | plante en pot (planche 55) | 4,25 × 3,18 × 4,23 | 680 / 700 | 4 | `assets/models/kit_interior/plant_pot.fbx` |
| `MET_KitIn_Sheepskin` | peau de mouton (planche 55) | 4,55 × 0,20 × 3,11 | 356 / 500 | 2 | `assets/models/kit_interior/sheepskin.fbx` |
| `MET_KitIn_Lantern_Storm` | lanterne tempête (planches 55, 76) | 1,16 × 2,38 × 1,00 | 476 / 500 | 4 | `assets/models/kit_interior/lantern_storm.fbx` |
| `MET_KitIn_FloorLamp` | lampadaire du coin lecture (planche 55) | 1,90 × 7,40 × 2,04 | 179 / 300 | 4 | `assets/models/kit_interior/floorlamp.fbx` |
| `MET_KitIn_Railing_Carved_8` | garde-corps à balustres découpés, module 8 (planche 76) | 8,00 × 3,55 × 0,64 | 940 / 1400 | 3 | `assets/models/kit_interior/railing_carved_8.fbx` |
| `MET_KitIn_Mezzanine_8` | plancher de mezzanine 8 × 8, poteau (planche 76) | 9,10 × 12,05 × 8,20 | 200 / 600 | 4 | `assets/models/kit_interior/mezzanine_8.fbx` |
| `MET_KitIn_Mezzanine_Post` | poteau de fin de mezzanine (planche 76) | 4,77 × 10,23 × 1,10 | 44 / 200 | 2 | `assets/models/kit_interior/mezzanine_post.fbx` |
| `MET_KitIn_CheeseCellar_Rack` | rayonnage de cave d'affinage (planche 79) | 6,76 × 8,60 × 2,76 | 916 / 1500 | 5 | `assets/models/kit_interior/cheesecellar_rack.fbx` |
| `MET_KitIn_WaxBench` | établi de fartage (planche 104) | 7,20 × 3,90 × 2,72 | 389 / 900 | 7 | `assets/models/kit_interior/waxbench.fbx` |
| `MET_KitIn_HelmetShelf` | étagère à casques (planche 104) | 5,04 × 6,60 × 1,50 | 1208 / 1600 | 9 | `assets/models/kit_interior/helmetshelf.fbx` |
| `MET_KitIn_BootRack` | râtelier à chaussures de ski (planche 104) | 5,44 × 3,23 × 2,20 | 844 / 1200 | 9 | `assets/models/kit_interior/bootrack.fbx` |

**17 objets** : 7764 triangles en tout, de 44 à 1208 par objet. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot).

## Pose et points d'accroche

- Pivot au centre, au sol ; l'avant (côté pied du lit, portes, côté vide de la mezzanine) regarde −Z Roblox.
- **Muraux** (cadres, skis, étagère à casques, armoire, rayonnage adossé) : dos à +Z Roblox, contre la face intérieure du mur. Cadres : pivot au bas du cadre (accrocher le pivot à environ 6 studs du sol).
- **Mezzanine** : `Mezzanine_8` tous les 8 studs le long de X (dessus du plancher à 12 studs, poutre de rive côté vide) ; `Railing_Carved_8` au repère `Rail` de chaque module (même CFrame + (0 ; 12 ; −3,78) Roblox) ; `Mezzanine_Post` au bout droit de la rangée. Les garde-corps se mettent bout à bout sans poteau (pas de double face), modules de 8.
- Lumières : abat-jour et globes en `_Glass` (ambre, allumés la nuit comme les vitres) ; aucune PointLight dans les modèles, repères `Light` pour le code.
- Photos des cadres : aplat sépia vierge (`_Picture_Sepia`) ; une image (photo d'Émile, de la station) se pose par le jeu en Decal ou SurfaceGui sur le repère `Picture` : aucune photo réelle, aucun visage modélisé.

## Combinaisons proposées

- **Chambre de l'auberge ou de l'hôtel** (planche 55) : lit + 2 tables de nuit + peau de mouton + armoire + cadres + plante ; lampadaire et lanterne pour le coin lecture (avec le fauteuil club du lot B).
- **Grand chalet** (planche 76) : mezzanine (2 à 4 modules + poteau + garde-corps) au-dessus du salon du lot B (cheminée, canapé, fauteuils, lustre).
- **Boutique de sport niv. 3** (VILLAGE_NIVEAUX §5, planche 104) : établi de fartage + étagère à casques + râtelier à chaussures + râtelier à skis du lot A.
- **Fromagerie niv. 3** : 2 rayonnages de cave d'affinage dos à dos, tonneau `MET_Prop_Barrel_A`, cloches du lot A.
- Réemplois : le garde-corps découpé pour les balcons et passerelles extérieurs (ajouter la neige par le kit village), les skis anciens au musée d'Émile, la lanterne tempête sur les tables de terrasse.

## Économie PS5

- Une MeshPart par matière ; bois texturés par les SurfaceAppearance déjà envoyées (`wood_plank_wall`, `rough_wood`) : aucune nouvelle image.
- Objets d'intérieur vus de près : `RenderFidelity` Automatic ; petits objets sans collision (skis, cadres, peau, lanterne).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitInterior`) :
   - `FinishImport { name = "MET_KitIn_Bed_Double", folder = "KitInterior", x = 7.04, y = 5.6, z = 9.84, parts = 6 }`
   - `FinishImport { name = "MET_KitIn_Nightstand_Lamp", folder = "KitInterior", x = 2.4, y = 4.33, z = 2.2, parts = 5 }`
   - `FinishImport { name = "MET_KitIn_Wardrobe", folder = "KitInterior", x = 5.4, y = 8.2, z = 2.8, parts = 5 }`
   - `FinishImport { name = "MET_KitIn_Skis_Wall", folder = "KitInterior", x = 1.2, y = 7.24, z = 1.76, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_Frame_L", folder = "KitInterior", x = 2.4, y = 3.4, z = 0.46, parts = 5 }`
   - `FinishImport { name = "MET_KitIn_Frame_S", folder = "KitInterior", x = 1.6, y = 1.8, z = 0.46, parts = 5 }`
   - `FinishImport { name = "MET_KitIn_Plant_Pot", folder = "KitInterior", x = 4.25, y = 3.18, z = 4.23, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_Sheepskin", folder = "KitInterior", x = 4.55, y = 0.2, z = 3.11, parts = 2 }`
   - `FinishImport { name = "MET_KitIn_Lantern_Storm", folder = "KitInterior", x = 1.16, y = 2.38, z = 1, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_FloorLamp", folder = "KitInterior", x = 1.9, y = 7.4, z = 2.04, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_Railing_Carved_8", folder = "KitInterior", x = 8, y = 3.55, z = 0.64, parts = 3 }`
   - `FinishImport { name = "MET_KitIn_Mezzanine_8", folder = "KitInterior", x = 9.1, y = 12.05, z = 8.2, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_Mezzanine_Post", folder = "KitInterior", x = 4.77, y = 10.23, z = 1.1, parts = 2 }`
   - `FinishImport { name = "MET_KitIn_CheeseCellar_Rack", folder = "KitInterior", x = 6.76, y = 8.6, z = 2.76, parts = 5 }`
   - `FinishImport { name = "MET_KitIn_WaxBench", folder = "KitInterior", x = 7.2, y = 3.9, z = 2.72, parts = 7 }`
   - `FinishImport { name = "MET_KitIn_HelmetShelf", folder = "KitInterior", x = 5.04, y = 6.6, z = 1.5, parts = 9 }`
   - `FinishImport { name = "MET_KitIn_BootRack", folder = "KitInterior", x = 5.44, y = 3.23, z = 2.2, parts = 9 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_interior_c_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Duvet`, `Cushion`, `Fleece`, `Leaf`, `Terracotta`, `Sepia`, `Brass`, `Cheese` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Ressources gratuites (DEC-083) : aucune ne couvre ces objets dans les packs déjà téléchargés ; tout est modélisé.
- Balustres : jours en forme de vase dessinés par le profil des planches voisines (pas de trou percé dans chaque planche) : lecture fidèle à 10 studs, plus simple que la planche de près.
- Cadres : photo vierge (aplat sépia), aucune image envoyée.
- Aucun bâtiment n'a encore d'intérieur visitable : la pose dépend du code (pièces ouvertes) et du Studio Director.

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-091)
Statut : **17 envoyés, 17 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570). Aucune image à envoyer. Aucun refus.

| Modèle | Asset ID |
|---|---|
| `MET_KitIn_Bed_Double` | 71021779993236 |
| `MET_KitIn_Nightstand_Lamp` | 92292875455282 |
| `MET_KitIn_Wardrobe` | 139090360382500 |
| `MET_KitIn_Skis_Wall` | 78222677864852 |
| `MET_KitIn_Frame_L` | 133021638628382 |
| `MET_KitIn_Frame_S` | 108765450787250 |
| `MET_KitIn_Plant_Pot` | 93749359630397 |
| `MET_KitIn_Sheepskin` | 134976899369283 |
| `MET_KitIn_Lantern_Storm` | 108378571513458 |
| `MET_KitIn_FloorLamp` | 104510468507417 |
| `MET_KitIn_Railing_Carved_8` | 100291082215445 |
| `MET_KitIn_Mezzanine_8` | 137666319452361 |
| `MET_KitIn_Mezzanine_Post` | 86299800401022 |
| `MET_KitIn_CheeseCellar_Rack` | 121913507145601 |
| `MET_KitIn_WaxBench` | 92583908893097 |
| `MET_KitIn_HelmetShelf` | 95656600181567 |
| `MET_KitIn_BootRack` | 71386823313877 |

`tools/blender/finish_kit_interior_c_studio.luau` non modifié (aucun ID à coller).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 340). **Pas vérifié en jeu**.
- Rangement dans `ReplicatedStorage.MET_Assets.KitInterior` (avec le lot précédent). `FinishImport` : **16 tailles dans ± 2 %**, **MeshParts conformes pour les 17**, aucun quart de tour, lien de package coupé, aucune MeshPart sans clé. Écarts d'arrondi : `BootRack` 5,45 au lieu de 5,44, `Mezzanine_Post` 4,76 au lieu de 4,77.
- **Écart signalé, non corrigé** : `MET_KitIn_Sheepskin` mesure 4,64 x 0,20 x 3,17 au lieu de 4,55 x 0,20 x 3,11 (+2,0 % et +1,9 %) ; `FinishImport` le marque « ÉCART DE TAILLE : à vérifier ». Cause probable : mise à l'échelle sur une hauteur de 0,20 stud arrondie (facteur 3,644 au lieu de 3,571). Pas un quart de tour. L'Art peut renvoyer la hauteur exacte, ou le Lead réduire le modèle de 2 % (`ScaleTo(0.98)`).
- Finition (`finish_kit_interior_c_studio.luau`, sélection sur les 17) : sortie `[MET] kit intérieurs, suite (lot C) : 17 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **20 SurfaceAppearance**, **13 Parts de collision**, **17 repères**, 0 pièce cachée. Aucune SurfaceAppearance refusée.
- Contrôle visuel : `docs/reports/import-kit-interior-c-studio-2026-12-09.jpg` (copie des 17 objets en 2 rangs, caméra côté −Z, supprimée après). Rien à l'envers, façades vers la caméra (armoire, lit, étagères) ; la balustrade est masquée par la mezzanine sur cette vue. Une seule capture (qualité d'édition par défaut).
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les 7 scripts du lot) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS` et `EXTRA` recopiées du script (mêmes valeurs, écriture compacte). Le résultat est le même que le collage du fichier entier.
- `MET_ImportStaging` vidé, pas de Play, pas de publication.
