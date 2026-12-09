# Import — Bâtiments du village par le kit (lot G) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot G de `docs/reports/art-inventaire-planches-2026-12-09.md` ; méthode des kits (DEC-084) : bâtiments assemblés avec les pièces du kit village n° 1 et 7 pièces nouvelles.

Planches suivies (`assets/references/objets/`) : **80** (mairie : horloge, clocheton, balcon, perron, panneau, drapeaux), **77** (chalets à boutiques de la place), **81** et **81_v2** (variantes de maisons). Nom de station, logos, chiffres de l'horloge et textes des affiches remplacés par des surfaces vierges (DEC-050).

Planches de contrôle : `assets/models/kit_town/kit_town_sheet.png` (pièces et bâtiments étiquetés, avatar de 5 studs) et `kit_town_place.png` (place de la mairie composée avec le kit de la rue, lot F ; rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_town.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_town.py -- . [--no-render]`
- Source : `assets/blender/kit_town/kit_town.blend`
- Export : `assets/models/kit_town/belfry.fbx` (67 Ko) → `MET_KitTown_Belfry`
- Export : `assets/models/kit_town/clock_face.fbx` (45 Ko) → `MET_KitTown_Clock_Face`
- Export : `assets/models/kit_town/notice_board.fbx` (47 Ko) → `MET_KitTown_Notice_Board`
- Export : `assets/models/kit_town/flag_wall.fbx` (28 Ko) → `MET_KitTown_Flag_Wall`
- Export : `assets/models/kit_town/perron_8.fbx` (51 Ko) → `MET_KitTown_Perron_8`
- Export : `assets/models/kit_town/door_double.fbx` (36 Ko) → `MET_KitTown_Door_Double`
- Export : `assets/models/kit_town/wall_stone_shop.fbx` (24 Ko) → `MET_KitTown_Wall_Stone_Shop`
- Export : `assets/models/kit_town/townhall.fbx` (337 Ko) → `MET_KitTown_TownHall`
- Export : `assets/models/kit_town/shopchalet_a.fbx` (304 Ko) → `MET_KitTown_ShopChalet_A`
- Export : `assets/models/kit_town/shopchalet_b.fbx` (306 Ko) → `MET_KitTown_ShopChalet_B`
- Export : `assets/models/kit_town/house_d.fbx` (214 Ko) → `MET_KitTown_House_D`
- Export : `assets/models/kit_town/house_e.fbx` (226 Ko) → `MET_KitTown_House_E`
- Image de contrôle : `assets/models/kit_town/kit_town_sheet.png`
- Image de contrôle : `assets/models/kit_town/kit_town_place.png`
- Finition Studio : `tools/blender/finish_kit_town_studio.luau` (généré, non exécuté)

## `MET_KitTown_Belfry`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **778** (budget 2000) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **5,26 × 10,02 × 4,70 studs** (1,47 × 2,81 × 1,32 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Belfry_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Belfry_Bell_Brass` | 168 | Metal | #B08D57 | — |
| `MET_KitTown_Belfry_Bell_Iron` | 20 | Metal | #2A2D33 | — |
| `MET_KitTown_Belfry_Brass` | 36 | Metal | #B08D57 | — |
| `MET_KitTown_Belfry_Iron` | 10 | Metal | #2A2D33 | — |
| `MET_KitTown_Belfry_Snow` | 116 | Snow | #F4F7FB | — |
| `MET_KitTown_Belfry_SnowShade` | 48 | Snow | #C9D6EA | — |
| `MET_KitTown_Belfry_Timber` | 216 | Wood | #4A3020 | — |
| `MET_KitTown_Belfry_WoodDark` | 108 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_Belfry_WoodLight` | 48 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Clocheton (planche 80) : socle de planches à poteaux d'angle, chambre ouverte à garde-corps et aisseliers, cloche de laiton dans le groupe `Bell` (le code la balance autour du joug, repère `Bell`), petit toit à deux pans enneigé, épi. Pivot au centre du dessous du socle.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bell` | (0,00 ; 6,15 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Top` | (0,00 ; 9,62 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitTown_Clock_Face`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **368** (budget 600) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **2,21 × 2,30 × 0,96 studs** (0,62 × 0,64 × 0,27 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Clock_Face_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Clock_Face_Hands_Brass` | 28 | Metal | #B08D57 | — |
| `MET_KitTown_Clock_Face_Hands_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_KitTown_Clock_Face_Iron` | 144 | Metal | #2A2D33 | — |
| `MET_KitTown_Clock_Face_Paper` | 60 | SmoothPlastic | #EDE3CF | — |
| `MET_KitTown_Clock_Face_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitTown_Clock_Face_Timber` | 60 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Horloge (planche 80) : cadre de bois sombre, cadran crème `_Paper` SANS chiffres (12 traits de fer), aiguilles de fer dans le groupe `Hands` (le code les fait tourner autour du repère `Clock`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Clock` | (0,00 ; 1,11 ; -0,45) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitTown_Notice_Board`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **256** (budget 800) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **5,00 × 6,42 × 2,85 studs** (1,40 × 1,80 × 0,80 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Notice_Board_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Notice_Board_Paper` | 36 | SmoothPlastic | #EDE3CF | — |
| `MET_KitTown_Notice_Board_Sign_Cork` | 12 | Fabric | #A8784A | — |
| `MET_KitTown_Notice_Board_Snow` | 88 | Snow | #F4F7FB | — |
| `MET_KitTown_Notice_Board_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_KitTown_Notice_Board_Timber` | 24 | Wood | #4A3020 | — |
| `MET_KitTown_Notice_Board_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_Notice_Board_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Panneau d'affichage (planche 80) : 2 poteaux, cadre de bois clair, liège VIERGE `_Sign_Cork` (repère `Sign` : annonces, quêtes du jour ou événements posés par le jeu en SurfaceGui), 3 feuilles crème vierges, petit toit enneigé à glaçons.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 3,45 ; -0,18) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Board) ; aucune MeshPart ne collisionne.

## `MET_KitTown_Flag_Wall`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **82** (budget 300) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **0,60 × 3,84 × 6,97 studs** (0,17 × 1,08 × 1,95 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Flag_Wall_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Flag_Wall_Brass` | 36 | Metal | #B08D57 | — |
| `MET_KitTown_Flag_Wall_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_KitTown_Flag_Wall_Sign_BannerNavy` | 14 | Fabric | #1E3A78 | — |

Pièces nommées pour le code :
- Drapeau sur hampe (planche 80) : plaque murale, hampe de fer inclinée à 45° vers l'extérieur, pommeau de laiton, toile VIERGE bleu nuit `_Sign_BannerNavy` (emblème de la station posé par le jeu, repères `Sign` et `Sign_Back`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,05 ; 0,59 ; -2,04) | LookVector (1 ; 0 ; 0) |
| `Sign_Back` | (-0,05 ; 0,59 ; -2,04) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitTown_Perron_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **608** (budget 1200) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **10,43 × 5,70 × 8,02 studs** (2,92 × 1,60 × 2,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Perron_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Perron_8_Concrete` | 132 | Concrete | #9A9A96 | — |
| `MET_KitTown_Perron_8_Snow` | 200 | Snow | #F4F7FB | — |
| `MET_KitTown_Perron_8_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_KitTown_Perron_8_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_Perron_8_Timber` | 48 | Wood | #4A3020 | — |
| `MET_KitTown_Perron_8_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Perron de 8 (planche 80) : 3 marches de pierre à nez clairs (sol → seuil 1,5, comme `Steps_Stone`), 2 murs d'échiffre, rampes de bois à balustres et main courante enneigée. Pivot dans le plan du mur.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Top` | (0,00 ; 1,50 ; -0,50) | LookVector (0 ; 0 ; -1) |
| `Bottom` | (0,00 ; 0,00 ; -3,60) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 5 Parts invisibles (Step_1, Step_2, Step_3, Rail_L, Rail_R) ; aucune MeshPart ne collisionne.

## `MET_KitTown_Door_Double`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **276** (budget 500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **5,20 × 8,25 × 1,00 studs** (1,46 × 2,31 × 0,28 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Door_Double_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Door_Double_Iron` | 72 | Metal | #2A2D33 | — |
| `MET_KitTown_Door_Double_Snow` | 12 | Snow | #F4F7FB | — |
| `MET_KitTown_Door_Double_Timber` | 36 | Wood | #4A3020 | — |
| `MET_KitTown_Door_Double_WoodLight` | 148 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Double porte à panneaux moulurés (planche 80) : 2 vantaux `Timber`, panneaux en relief, poignées et pentures de fer ; se pose au même CFrame qu'un mur à porte du kit n° 1.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door` | (0,00 ; 0,00 ; -0,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitTown_Wall_Stone_Shop`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **100** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **7,99 × 10,00 × 2,00 studs** (2,24 × 2,80 × 0,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_Wall_Stone_Shop_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_Wall_Stone_Shop_Stone` | 48 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_Wall_Stone_Shop_Timber` | 44 | Wood | #4A3020 | — |

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_L` | (-4,00 ; 0,00 ; 0,00) | — |
| `Snap_R` | (4,00 ; 0,00 ; 0,00) | — |
| `Snap_Up` | (0,00 ; 10,00 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Wall) ; aucune MeshPart ne collisionne.

## `MET_KitTown_TownHall`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **9970** (budget 10000) |
| MeshParts | 30 |
| Size dans Studio (X × Y × Z) | **30,97 × 38,72 × 26,85 studs** (8,67 × 10,84 × 7,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_TownHall_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_TownHall_Brass` | 72 | Metal | #B08D57 | — |
| `MET_KitTown_TownHall_Concrete` | 1300 | Concrete | #9A9A96 | — |
| `MET_KitTown_TownHall_Glass` | 132 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_TownHall_Iron` | 348 | Metal | #2A2D33 | — |
| `MET_KitTown_TownHall_Light` | 24 | Neon | #FFB65C | — |
| `MET_KitTown_TownHall_Paper` | 36 | SmoothPlastic | #EDE3CF | — |
| `MET_KitTown_TownHall_RoofBell_Brass` | 168 | Metal | #B08D57 | — |
| `MET_KitTown_TownHall_RoofBell_Iron` | 20 | Metal | #2A2D33 | — |
| `MET_KitTown_TownHall_RoofHands_Brass` | 28 | Metal | #B08D57 | — |
| `MET_KitTown_TownHall_RoofHands_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_KitTown_TownHall_Roof_Brass` | 36 | Metal | #B08D57 | — |
| `MET_KitTown_TownHall_Roof_Concrete` | 104 | Concrete | #9A9A96 | — |
| `MET_KitTown_TownHall_Roof_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_TownHall_Roof_Iron` | 154 | Metal | #2A2D33 | — |
| `MET_KitTown_TownHall_Roof_Paper` | 60 | SmoothPlastic | #EDE3CF | — |
| `MET_KitTown_TownHall_Roof_Snow` | 708 | Snow | #F4F7FB | — |
| `MET_KitTown_TownHall_Roof_SnowShade` | 144 | Snow | #C9D6EA | — |
| `MET_KitTown_TownHall_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_TownHall_Roof_Timber` | 660 | Wood | #4A3020 | — |
| `MET_KitTown_TownHall_Roof_WoodDark` | 204 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_TownHall_Roof_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_TownHall_Sign_BannerNavy` | 24 | Fabric | #1E3A78 | — |
| `MET_KitTown_TownHall_Sign_Cork` | 12 | Fabric | #A8784A | — |
| `MET_KitTown_TownHall_Snow` | 1268 | Snow | #F4F7FB | — |
| `MET_KitTown_TownHall_SnowShade` | 124 | Snow | #C9D6EA | — |
| `MET_KitTown_TownHall_Stone` | 600 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_TownHall_Timber` | 1656 | Wood | #4A3020 | — |
| `MET_KitTown_TownHall_WoodDark` | 348 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_TownHall_WoodLight` | 1552 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Mairie (planche 80) : rez de pierre (`Wall_Stone_*`, angles en pierres de taille), étage de bois sur bandeau, pignon sur rue (portée 24) portant l'horloge VIERGE (`RoofHands_Iron` = aiguilles, repère `Clock`), clocheton de faîtage à cloche (`RoofBell_Brass`, repère `Bell`), balcon central à balustres découpés et porte-fenêtre, double porte (`Door_Double`) sur perron de 8 à rampes (`Perron_8`), 2 lanternes, 2 drapeaux VIERGES bleu nuit sur les angles (`_Sign_BannerNavy`), panneau d'affichage à liège VIERGE (`_Sign_Cork`, repère `Notice`). Volets côté rue et sur les côtés du rez seulement.
- Règle §43 : pignons, pans, neige, cheminée, horloge et clocheton dans le groupe `Roof` ; repère `StoreyBase` au haut des murs de l'étage. Assemblée uniquement avec les pièces du kit n° 1 et les pièces nouvelles du lot G (`recipes.json`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (0,00 ; 0,00 ; -11,60) | LookVector (0 ; 0 ; -1) |
| `StoreyBase` | (0,00 ; 21,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (6,00 ; 29,90 ; 4,00) | LookVector (0 ; 1 ; 0) |
| `Clock` | (0,00 ; 27,45 ; -8,45) | LookVector (0 ; 0 ; -1) |
| `Bell` | (0,00 ; 34,85 ; -2,50) | LookVector (0 ; 0 ; -1) |
| `Notice` | (-8,50 ; 3,45 ; -12,18) | LookVector (0 ; 0 ; -1) |
| `Balcony` | (0,00 ; 11,50 ; -10,00) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-3,30 ; 6,75 ; -9,00) | — |
| `Lights_2` | (3,30 ; 6,75 ; -9,00) | — |

Collisions : dossier `Colliders`, 9 Parts invisibles (Body, Balcony, BalconyRail, Step_1, Step_2, Step_3, PerronRail_L, PerronRail_R, Notice) ; aucune MeshPart ne collisionne.

## `MET_KitTown_ShopChalet_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **9860** (budget 10000) |
| MeshParts | 24 |
| Size dans Studio (X × Y × Z) | **27,90 × 31,55 × 24,48 studs** (7,81 × 8,83 × 6,85 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_ShopChalet_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_ShopChalet_A_Concrete` | 1276 | Concrete | #9A9A96 | — |
| `MET_KitTown_ShopChalet_A_FabricCream` | 224 | Fabric | #EDE3CF | — |
| `MET_KitTown_ShopChalet_A_Fir` | 60 | Grass | #1F3B2D | — |
| `MET_KitTown_ShopChalet_A_Garland_Light` | 288 | Neon | #FFB65C | — |
| `MET_KitTown_ShopChalet_A_Glass` | 120 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_ShopChalet_A_Iron` | 792 | Metal | #2A2D33 | — |
| `MET_KitTown_ShopChalet_A_Light` | 24 | Neon | #FFB65C | — |
| `MET_KitTown_ShopChalet_A_Roof_Concrete` | 104 | Concrete | #9A9A96 | — |
| `MET_KitTown_ShopChalet_A_Roof_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_ShopChalet_A_Roof_Snow` | 548 | Snow | #F4F7FB | — |
| `MET_KitTown_ShopChalet_A_Roof_SnowShade` | 96 | Snow | #C9D6EA | — |
| `MET_KitTown_ShopChalet_A_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_ShopChalet_A_Roof_Timber` | 384 | Wood | #4A3020 | — |
| `MET_KitTown_ShopChalet_A_Roof_WoodDark` | 96 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_ShopChalet_A_Roof_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_ShopChalet_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_ShopChalet_A_Snow` | 1184 | Snow | #F4F7FB | — |
| `MET_KitTown_ShopChalet_A_SnowShade` | 172 | Snow | #C9D6EA | — |
| `MET_KitTown_ShopChalet_A_Stone` | 504 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_ShopChalet_A_Stripe` | 224 | Fabric | #C8282E | — |
| `MET_KitTown_ShopChalet_A_Timber` | 1348 | Wood | #4A3020 | — |
| `MET_KitTown_ShopChalet_A_WoodDark` | 288 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_ShopChalet_A_WoodLight` | 1968 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chalet à boutiques A (planche 77, à gauche de la place) : rez de pierre à 2 vitrines (`Wall_Stone_Shop` + `Window_Shop`, repères `Display_1` et `Display_2` pour les étagères du lot A) et porte vitrée, 2 auvents rayés (`_Stripe`, couleur posée par le code), enseigne VIERGE au-dessus de la porte (repère `Sign`), étage de bois à balcon filant de 24 et guirlandes (`_Garland_Light`), pignon sur rue (portée 24).
- Règle §43 : toit dans le groupe `Roof`, repère `StoreyBase` au haut des murs de l'étage.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (0,00 ; 0,00 ; -11,40) | LookVector (0 ; 0 ; -1) |
| `StoreyBase` | (0,00 ; 21,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 10,55 ; -8,33) | LookVector (0 ; 0 ; -1) |
| `Display_1` | (-8,00 ; 3,35 ; -7,20) | LookVector (0 ; 0 ; -1) |
| `Display_2` | (8,00 ; 3,35 ; -7,20) | LookVector (0 ; 0 ; -1) |
| `Balcony` | (0,00 ; 11,50 ; -10,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-5,00 ; 29,90 ; 3,00) | LookVector (0 ; 1 ; 0) |
| `Lights_1` | (-3,30 ; 6,75 ; -9,00) | — |
| `Lights_2` | (3,30 ; 6,75 ; -9,00) | — |

Collisions : dossier `Colliders`, 6 Parts invisibles (Body, Balcony, BalconyRail, Step_1_50, Step_2_50, Step_3_50) ; aucune MeshPart ne collisionne.

## `MET_KitTown_ShopChalet_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **9152** (budget 10000) |
| MeshParts | 26 |
| Size dans Studio (X × Y × Z) | **23,50 × 30,65 × 24,48 studs** (6,58 × 8,58 × 6,85 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_ShopChalet_B_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_ShopChalet_B_Concrete` | 1276 | Concrete | #9A9A96 | — |
| `MET_KitTown_ShopChalet_B_FabricCream` | 112 | Fabric | #EDE3CF | — |
| `MET_KitTown_ShopChalet_B_Fir` | 30 | Grass | #1F3B2D | — |
| `MET_KitTown_ShopChalet_B_Garland_Light` | 96 | Neon | #FFB65C | — |
| `MET_KitTown_ShopChalet_B_Glass` | 120 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_ShopChalet_B_Iron` | 434 | Metal | #2A2D33 | — |
| `MET_KitTown_ShopChalet_B_Light` | 12 | Neon | #FFB65C | — |
| `MET_KitTown_ShopChalet_B_PaintFir` | 480 | Wood | #3C6B4E | — |
| `MET_KitTown_ShopChalet_B_Plaster` | 288 | Plaster | #ECE6DA | — |
| `MET_KitTown_ShopChalet_B_Roof_Concrete` | 104 | Concrete | #9A9A96 | — |
| `MET_KitTown_ShopChalet_B_Roof_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_ShopChalet_B_Roof_Plaster` | 16 | Plaster | #ECE6DA | — |
| `MET_KitTown_ShopChalet_B_Roof_Snow` | 652 | Snow | #F4F7FB | — |
| `MET_KitTown_ShopChalet_B_Roof_SnowShade` | 112 | Snow | #C9D6EA | — |
| `MET_KitTown_ShopChalet_B_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_ShopChalet_B_Roof_Timber` | 480 | Wood | #4A3020 | — |
| `MET_KitTown_ShopChalet_B_Roof_WoodDark` | 100 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_ShopChalet_B_Roof_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_ShopChalet_B_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_ShopChalet_B_Snow` | 1024 | Snow | #F4F7FB | — |
| `MET_KitTown_ShopChalet_B_SnowShade` | 84 | Snow | #C9D6EA | — |
| `MET_KitTown_ShopChalet_B_Stone` | 504 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_ShopChalet_B_Stripe` | 112 | Fabric | #C8282E | — |
| `MET_KitTown_ShopChalet_B_Timber` | 1660 | Wood | #4A3020 | — |
| `MET_KitTown_ShopChalet_B_WoodLight` | 1296 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chalet à boutiques B (planche 77, au centre) : 20 × 16, rez de pierre à vitrine, porte vitrée et auvent rayé, enseigne potence VIERGE à 2 faces (repères `Sign`, `Sign_B`), étage crépi à colombages et volets vert sapin (`PaintFir`), balcon de 8 à guirlande, faîtage parallèle à la façade (portée 16, pignons crépis).
- Règle §43 : toit dans le groupe `Roof`, repère `StoreyBase` au haut des murs de l'étage.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (2,00 ; 0,00 ; -11,40) | LookVector (0 ; 0 ; -1) |
| `StoreyBase` | (0,00 ; 21,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (7,31 ; 8,10 ; -9,80) | LookVector (1 ; 0 ; 0) |
| `Sign_B` | (7,09 ; 8,10 ; -9,80) | LookVector (-1 ; 0 ; 0) |
| `Display_1` | (-6,00 ; 3,35 ; -7,20) | LookVector (0 ; 0 ; -1) |
| `Balcony` | (2,00 ; 11,50 ; -10,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-5,00 ; 29,90 ; 2,00) | LookVector (0 ; 1 ; 0) |
| `Lights_1` | (5,30 ; 6,75 ; -9,00) | — |

Collisions : dossier `Colliders`, 6 Parts invisibles (Body, Balcony, BalconyRail, Step_1_52, Step_2_52, Step_3_52) ; aucune MeshPart ne collisionne.

## `MET_KitTown_House_D`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **5664** (budget 6000) |
| MeshParts | 22 |
| Size dans Studio (X × Y × Z) | **20,66 × 20,65 × 30,46 studs** (5,78 × 5,78 × 8,53 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_House_D_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_House_D_Bark` | 180 | Wood | #4A3222 | — |
| `MET_KitTown_House_D_Concrete` | 1216 | Concrete | #9A9A96 | — |
| `MET_KitTown_House_D_Fir` | 30 | Grass | #1F3B2D | — |
| `MET_KitTown_House_D_Glass` | 72 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_House_D_Iron` | 186 | Metal | #2A2D33 | — |
| `MET_KitTown_House_D_Light` | 12 | Neon | #FFB65C | — |
| `MET_KitTown_House_D_Oxblood` | 480 | Wood | #7B3328 | — |
| `MET_KitTown_House_D_Roof_Concrete` | 104 | Concrete | #9A9A96 | — |
| `MET_KitTown_House_D_Roof_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_House_D_Roof_Snow` | 548 | Snow | #F4F7FB | — |
| `MET_KitTown_House_D_Roof_SnowShade` | 96 | Snow | #C9D6EA | — |
| `MET_KitTown_House_D_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_House_D_Roof_Timber` | 336 | Wood | #4A3020 | — |
| `MET_KitTown_House_D_Roof_WoodDark` | 96 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_House_D_Roof_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_House_D_Snow` | 588 | Snow | #F4F7FB | — |
| `MET_KitTown_House_D_SnowShade` | 72 | Snow | #C9D6EA | — |
| `MET_KitTown_House_D_Stone` | 580 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_House_D_Timber` | 592 | Wood | #4A3020 | — |
| `MET_KitTown_House_D_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_House_D_WoodLight` | 348 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Maisonnette de pierre (planche 81_v2, maison en pierre) : 16 × 16, murs de pierre, pignon de bois sur rue (portée 16), volets sang-de-bœuf (`Oxblood`), jardinière, porche en appentis sur 2 poteaux au-dessus de la porte décentrée, bûches sur le côté gauche, cheminée de pierre.
- Règle §43 : toit (pas l'appentis du porche, plus bas que le haut des murs) dans le groupe `Roof` ; repère `StoreyBase`. Aucun module d'étage du kit n° 1 ne fait 16 de large (`Storey_W20`, `_W24`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (4,00 ; 0,00 ; -11,40) | LookVector (0 ; 0 ; -1) |
| `StoreyBase` | (0,00 ; 11,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-3,50 ; 19,90 ; 3,00) | LookVector (0 ; 1 ; 0) |
| `Lights_1` | (0,70 ; 6,75 ; -9,00) | — |

Collisions : dossier `Colliders`, 7 Parts invisibles (Body, Post_W, Post_E, Step_1_54, Step_2_54, Step_3_54, Woodpile) ; aucune MeshPart ne collisionne.

## `MET_KitTown_House_E`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **6274** (budget 7000) |
| MeshParts | 22 |
| Size dans Studio (X × Y × Z) | **27,50 × 20,65 × 22,00 studs** (7,70 × 5,78 × 6,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitTown_House_E_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitTown_House_E_Concrete` | 1240 | Concrete | #9A9A96 | — |
| `MET_KitTown_House_E_Fir` | 60 | Grass | #1F3B2D | — |
| `MET_KitTown_House_E_Glass` | 72 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_House_E_Iron` | 210 | Metal | #2A2D33 | — |
| `MET_KitTown_House_E_Light` | 12 | Neon | #FFB65C | — |
| `MET_KitTown_House_E_PaintFir` | 384 | Wood | #3C6B4E | — |
| `MET_KitTown_House_E_Plaster` | 324 | Plaster | #ECE6DA | — |
| `MET_KitTown_House_E_Roof_Concrete` | 104 | Concrete | #9A9A96 | — |
| `MET_KitTown_House_E_Roof_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_KitTown_House_E_Roof_Plaster` | 16 | Plaster | #ECE6DA | — |
| `MET_KitTown_House_E_Roof_Snow` | 652 | Snow | #F4F7FB | — |
| `MET_KitTown_House_E_Roof_SnowShade` | 128 | Snow | #C9D6EA | — |
| `MET_KitTown_House_E_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_House_E_Roof_Timber` | 528 | Wood | #4A3020 | — |
| `MET_KitTown_House_E_Roof_WoodDark` | 100 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitTown_House_E_Roof_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitTown_House_E_Snow` | 596 | Snow | #F4F7FB | — |
| `MET_KitTown_House_E_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_KitTown_House_E_Stone` | 216 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitTown_House_E_Timber` | 1116 | Wood | #4A3020 | — |
| `MET_KitTown_House_E_WoodLight` | 360 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Maison crépie (planche 81_v2, maison à colombages) : 24 × 16 de plain-pied, crépi à colombages, angles de pierre, faîtage parallèle à la rue (portée 16, pignons crépis), volets vert sapin et jardinières. Jardinet de la planche : `Fence_Picket_8` à −6 et +6 et `Fence_Gate_4` au milieu, posés à part au repère `Garden` (7 studs devant la façade) pour garder la maison sous le budget.
- Règle §43 : toit dans le groupe `Roof` ; repère `StoreyBase` (un `MET_KitV_Storey_W24` s'y pose).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (0,00 ; 0,00 ; -11,40) | LookVector (0 ; 0 ; -1) |
| `StoreyBase` | (0,00 ; 11,50 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Garden` | (0,00 ; 0,00 ; -15,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (6,00 ; 19,90 ; 2,00) | LookVector (0 ; 1 ; 0) |
| `Lights_1` | (3,30 ; 6,75 ; -9,00) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (Body, Step_1_50, Step_2_50, Step_3_50) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitTown_Belfry` | clocheton à cloche (groupe `Bell`), à poser sur un faîtage | 5,26 × 10,02 × 4,70 | 778 / 2000 | 10 | `assets/models/kit_town/belfry.fbx` |
| `MET_KitTown_Clock_Face` | horloge murale à cadran vierge (groupe `Hands`) | 2,21 × 2,30 × 0,96 | 368 / 600 | 7 | `assets/models/kit_town/clock_face.fbx` |
| `MET_KitTown_Notice_Board` | panneau d'affichage à liège vierge | 5,00 × 6,42 × 2,85 | 256 / 800 | 8 | `assets/models/kit_town/notice_board.fbx` |
| `MET_KitTown_Flag_Wall` | drapeau vierge sur hampe murale | 0,60 × 3,84 × 6,97 | 82 / 300 | 4 | `assets/models/kit_town/flag_wall.fbx` |
| `MET_KitTown_Perron_8` | perron de 8 à rampes de bois | 10,43 × 5,70 × 8,02 | 608 / 1200 | 7 | `assets/models/kit_town/perron_8.fbx` |
| `MET_KitTown_Door_Double` | double porte à panneaux | 5,20 × 8,25 × 1,00 | 276 / 500 | 5 | `assets/models/kit_town/door_double.fbx` |
| `MET_KitTown_Wall_Stone_Shop` | mur de pierre à vitrine 6 × 6,5 (complète le kit n° 1) | 7,99 × 10,00 × 2,00 | 100 / 400 | 3 | `assets/models/kit_town/wall_stone_shop.fbx` |
| `MET_KitTown_TownHall` | mairie (planche 80) | 30,97 × 38,72 × 26,85 | 9970 / 10000 | 30 | `assets/models/kit_town/townhall.fbx` |
| `MET_KitTown_ShopChalet_A` | chalet à boutiques A, 24 × 16 (planche 77) | 27,90 × 31,55 × 24,48 | 9860 / 10000 | 24 | `assets/models/kit_town/shopchalet_a.fbx` |
| `MET_KitTown_ShopChalet_B` | chalet à boutiques B, 20 × 16 (planche 77) | 23,50 × 30,65 × 24,48 | 9152 / 10000 | 26 | `assets/models/kit_town/shopchalet_b.fbx` |
| `MET_KitTown_House_D` | maisonnette de pierre à porche (planche 81_v2) | 20,66 × 20,65 × 30,46 | 5664 / 6000 | 22 | `assets/models/kit_town/house_d.fbx` |
| `MET_KitTown_House_E` | maison crépie à jardinet (planche 81_v2) | 27,50 × 20,65 × 22,00 | 6274 / 7000 | 22 | `assets/models/kit_town/house_e.fbx` |

**12 objets** (7 pièces nouvelles, 5 bâtiments) : 43388 triangles en tout. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot).

## Pose et points d'accroche

- Bâtiments : pivot au centre de l'emprise des murs, au sol ; façade vers −Z Roblox ; socle de 1,5 (seuil des portes), étages de 10 (grille du kit n° 1, Art Bible §35.1). Perrons, marches, balcons, porches, drapeaux et jardinets débordent devant la façade (voir la taille Studio).
- **Règle §43** : tout ce qui dépasse le haut des murs (pignons, pans, neige, cheminées, horloge, clocheton) est dans le groupe `Roof` (`<Modèle>_Roof_<Clé>`, `RoofHands`, `RoofBell`) ; repère `StoreyBase` au milieu du haut des murs (dernier étage), LookVector = façade.
- **Pièces nouvelles** (mêmes conventions que le kit n° 1, utilisables seules) : `Door_Double` et `Wall_Stone_Shop` au CFrame d'un mur ; `Clock_Face` et `Flag_Wall` dans le plan du mur (pivot en bas) ; `Belfry` posé à cheval sur un faîtage (socle de 4 enfoncé dans le toit) ; `Perron_8` comme `Steps_Stone` (pivot dans le plan du mur) ; `Notice_Board` au sol.
- **Animations par le code** : aiguilles `Hands` autour du repère `Clock`, cloche `Bell` autour du repère `Bell` ; lanternes et guirlandes en Neon, aucune PointLight.
- **Vierge** (DEC-050) : enseignes `_Sign_WoodLight`, liège `_Sign_Cork`, drapeaux `_Sign_BannerNavy`, cadran sans chiffres ; textes et emblèmes posés par le jeu.

## Combinaisons proposées

- **Place de la mairie** (voir `kit_town_place.png`) : mairie au fond, chalets à boutiques A et B face à face, maisons D et E en retrait, dalles du lot F, lampadaires, bacs, bancs.
- **Variantes sans nouveau maillage** : volets `Timber` → `PaintFir` / `Oxblood`, auvents `Stripe` (rouge, vert sapin, bleu nuit, posé par le code), enseignes et drapeaux par SurfaceGui ; le même chalet posé 2 fois partage ses maillages.
- **Nouvelles recettes possibles** : chalet A en crépi (remplacer `Wall_Wood_*` par `Wall_Plaster_*`), maison D avec `Flag_Wall` (poste de la station), `Belfry` sur la gare ou l'école, `Notice_Board` à l'accueil (quêtes du jour, DEC-090).
- **Assemblage par clones** (essais dans Studio) : `recipes.json` (pièces `MET_KitV_*` et `MET_KitTown_*`, positions dans le repère Roblox du pivot, rotation autour de Y, recoloration, groupe).

## Économie PS5

- Bâtiments fusionnés par matière : 12 à 20 MeshParts, une seule instance par clé.
- Règle PS5 du village (`VILLAGE.md` §9, 2 500 à 5 500 triangles) : les maisons D et E la tiennent à peu près ; mairie et chalets à 2 étages la dépassent mais restent sous le plafond de l'Art Bible §23 (10 000).
- Textures : uniquement les SurfaceAppearance déjà envoyées (bois sombre, bois clair, pierre) ; aucune nouvelle image.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitTown`) :
   - `FinishImport { name = "MET_KitTown_Belfry", folder = "KitTown", x = 5.26, y = 10.02, z = 4.7, parts = 10 }`
   - `FinishImport { name = "MET_KitTown_Clock_Face", folder = "KitTown", x = 2.21, y = 2.3, z = 0.96, parts = 7 }`
   - `FinishImport { name = "MET_KitTown_Notice_Board", folder = "KitTown", x = 5, y = 6.42, z = 2.85, parts = 8 }`
   - `FinishImport { name = "MET_KitTown_Flag_Wall", folder = "KitTown", x = 0.6, y = 3.84, z = 6.97, parts = 4 }`
   - `FinishImport { name = "MET_KitTown_Perron_8", folder = "KitTown", x = 10.43, y = 5.7, z = 8.02, parts = 7 }`
   - `FinishImport { name = "MET_KitTown_Door_Double", folder = "KitTown", x = 5.2, y = 8.25, z = 1, parts = 5 }`
   - `FinishImport { name = "MET_KitTown_Wall_Stone_Shop", folder = "KitTown", x = 7.99, y = 10, z = 2, parts = 3 }`
   - `FinishImport { name = "MET_KitTown_TownHall", folder = "KitTown", x = 30.97, y = 38.72, z = 26.85, parts = 30 }`
   - `FinishImport { name = "MET_KitTown_ShopChalet_A", folder = "KitTown", x = 27.9, y = 31.55, z = 24.48, parts = 24 }`
   - `FinishImport { name = "MET_KitTown_ShopChalet_B", folder = "KitTown", x = 23.5, y = 30.65, z = 24.48, parts = 26 }`
   - `FinishImport { name = "MET_KitTown_House_D", folder = "KitTown", x = 20.66, y = 20.65, z = 30.46, parts = 22 }`
   - `FinishImport { name = "MET_KitTown_House_E", folder = "KitTown", x = 27.5, y = 20.65, z = 22, parts = 22 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_town_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Stripe`, `Pane`, `Oxblood`, `PaintFir`, `Fire`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `Brass`, `Cork`, `BannerNavy` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Aucun palier 1 « blocs » (DEC-077) pour ces bâtiments : ils ne sont pas encore reliés à un niveau du jeu ; à faire si le créateur les rend constructibles (les pièces `Look1` du kit n° 1 suffisent).
- Mairie : la planche montre un balcon plus large et des fenêtres groupées par 3 ; ici balcon de 8 et fenêtres du kit (grille de 8). Clocheton et horloge simplifiés (cadran sans chiffres, cloche lisse).
- Chalets de la planche 77 : façades à grands pignons à fermes apparentes ; ici pignons du kit n° 1 (fenêtre de pignon, potelets), sans ferme décorative.
- La maisonnette D (16 de large) ne reçoit aucun module d'étage du kit n° 1 (20 et 24 seulement).
- Les pièces nouvelles ne sont pas ajoutées à `model_kit_village.py` (fichier du kit n° 1 inchangé) : elles vivent dans `model_kit_town.py`, qui charge les pièces du kit n° 1 sans relancer son pipeline.

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur DEC-093 §5)

### Envoi Open Cloud
Statut : **12 envoyés, 12 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image à envoyer. Aucun refus. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_KitTown_Belfry` | 136607630175178 |
| `MET_KitTown_Clock_Face` | 119347338620202 |
| `MET_KitTown_Notice_Board` | 102662869107326 |
| `MET_KitTown_Flag_Wall` | 107805768789878 |
| `MET_KitTown_Perron_8` | 73438471918366 |
| `MET_KitTown_Door_Double` | 106669701260401 |
| `MET_KitTown_Wall_Stone_Shop` | 121295311426247 |
| `MET_KitTown_TownHall` | 109362636832997 |
| `MET_KitTown_ShopChalet_A` | 112142175972569 |
| `MET_KitTown_ShopChalet_B` | 133908709185417 |
| `MET_KitTown_House_D` | 96359405224330 |
| `MET_KitTown_House_E` | 85351149007721 |

`tools/blender/finish_kit_town_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 347). **Pas vérifié en jeu** (pas de Play) : pose dans le monde et comportements = code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.KitTown` créé ; les 12 modèles y sont rangés. `FinishImport` : **12 tailles dans ± 2 %**, **MeshParts conformes pour les 12**, facteur 3,570 à 3,575, aucun quart de tour, aucune MeshPart sans clé. Écarts d'arrondi (≤ 0,2 %) : `Flag_Wall` 6,98 au lieu de 6,97 (Z), `TownHall` 26,84 au lieu de 26,85 (Z). Lien de package : aucun (voir mode d'insertion).
- Finition (`finish_kit_town_studio.luau`, sélection sur les 12) : sortie `[MET] bâtiments du village (lot G) : 12 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **38 SurfaceAppearance**, **39 Parts de collision**, **47 repères**, 0 pièce cachée. Aucune SurfaceAppearance refusée, aucun avertissement. Aucune MeshPart ne collisionne.
- Contrôle visuel : `docs/reports/import-kit-town-studio-2026-12-09.jpg` (copie des 12 objets sur un sol temporaire, mairie, chalets à boutiques et maisons D et E, pièces nouvelles à droite ; caméra côté −Z. Rien à l'envers : portes, balcons, perrons et panneau d'affichage côté −Z, toits enneigés en haut. Copie et sol supprimés après). Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion : `InsertService:LoadAsset` dans `execute_luau` (Édition) au lieu de `insert_asset` un par un. Contrôle préalable sur `Lamp_Classic` : même contenu et même orientation (rotation 0) que `insert_asset`, sans `PackageLink` ; la copie de contrôle a été supprimée. `FinishImport` (copie Studio identique à `tools/studio/FinishImport.luau`, 5973 octets) appliqué tel quel, demi-tour de façade compris.
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les scripts des lots F, G, H, I, K) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS`, `EXTRA` et `MAPS` du script (mêmes valeurs ; certaines tables recopiées en écriture compacte). Le résultat est le même que le collage du fichier entier.
- Aucun objet existant supprimé ni renommé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
