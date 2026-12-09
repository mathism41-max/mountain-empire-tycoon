# Import — Kit intérieurs du village (lot B) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot B de `docs/reports/art-inventaire-planches-2026-12-09.md` ; intérieurs de `docs/design/VILLAGE_NIVEAUX.md` §5 (validé, DEC-087) : poêle en fonte, banquettes, grande cheminée de pierre, table du chef.

Planches suivies (`assets/references/objets/`) : **55** (salon : cheminée, canapé à plaid, fauteuils club, tapis, table basse, bibliothèque, lustre en bois de cerf) et **76** (salle d'auberge : poêle, table longue, banquettes, chaises, buffet). Aucun texte, logo ni marque (DEC-050). Planches de contrôle : `assets/models/kit_interior/kit_interior_sheet.png` (12 objets, avatar de 5 studs) et `kit_interior_salon.png` (salon et salle composés, rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_interior.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_interior.py -- . [--no-render]`
- Source : `assets/blender/kit_interior/kit_interior.blend`
- Export : `assets/models/kit_interior/fireplace_stone.fbx` (69 Ko) → `MET_KitIn_Fireplace_Stone`
- Export : `assets/models/kit_interior/stove_iron.fbx` (51 Ko) → `MET_KitIn_Stove_Iron`
- Export : `assets/models/kit_interior/armchair_club.fbx` (32 Ko) → `MET_KitIn_Armchair_Club`
- Export : `assets/models/kit_interior/sofa_plaid.fbx` (51 Ko) → `MET_KitIn_Sofa_Plaid`
- Export : `assets/models/kit_interior/coffeetable.fbx` (41 Ko) → `MET_KitIn_CoffeeTable`
- Export : `assets/models/kit_interior/rug_8.fbx` (29 Ko) → `MET_KitIn_Rug_8`
- Export : `assets/models/kit_interior/bookcase.fbx` (56 Ko) → `MET_KitIn_Bookcase`
- Export : `assets/models/kit_interior/tablelong.fbx` (45 Ko) → `MET_KitIn_TableLong`
- Export : `assets/models/kit_interior/benchlong.fbx` (28 Ko) → `MET_KitIn_BenchLong`
- Export : `assets/models/kit_interior/chair_inn.fbx` (27 Ko) → `MET_KitIn_Chair_Inn`
- Export : `assets/models/kit_interior/buffet.fbx` (55 Ko) → `MET_KitIn_Buffet`
- Export : `assets/models/kit_interior/chandelier_antler.fbx` (68 Ko) → `MET_KitIn_Chandelier_Antler`
- Image de contrôle : `assets/models/kit_interior/kit_interior_sheet.png`
- Image de contrôle : `assets/models/kit_interior/kit_interior_salon.png`
- Finition Studio : `tools/blender/finish_kit_interior_studio.luau` (généré, non exécuté)

## `MET_KitIn_Fireplace_Stone`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **798** (budget 2000) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **10,60 × 12,00 × 4,40 studs** (2,97 × 3,36 × 1,23 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Fireplace_Stone_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Fireplace_Stone_Bark` | 312 | Wood | #4A3222 | — |
| `MET_KitIn_Fireplace_Stone_Brass` | 168 | Metal | #B08D57 | — |
| `MET_KitIn_Fireplace_Stone_Cream` | 40 | SmoothPlastic | #E6DCC3 | — |
| `MET_KitIn_Fireplace_Stone_Fire` | 42 | Neon | #FF8A3A | — |
| `MET_KitIn_Fireplace_Stone_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_KitIn_Fireplace_Stone_Light` | 16 | Neon | #FFB65C | — |
| `MET_KitIn_Fireplace_Stone_Stone` | 80 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitIn_Fireplace_Stone_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitIn_Fireplace_Stone_WoodDark` | 36 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Cheminée de pierre texturée (`_Stone`, scan déjà envoyé) : foyer à plaque de fonte, chenets à pommeaux de laiton, 3 bûches, braises et flammes `_Fire` (Neon), manteau de bois sombre à consoles, hotte trapézoïdale jusqu'à 12 studs avec poutre, niches à bûches de chaque côté, 2 bougeoirs `_Light`. Repère `Fire` pour la lumière ou les particules posées par le code.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fire` | (0,00 ; 1,20 ; 0,10) | LookVector (0 ; 0 ; -1) |
| `Hearth` | (0,00 ; 0,40 ; -2,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Stove_Iron`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **508** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,85 × 10,25 × 2,44 studs** (1,36 × 2,87 × 0,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Stove_Iron_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Stove_Iron_Bark` | 80 | Wood | #4A3222 | — |
| `MET_KitIn_Stove_Iron_Brass` | 12 | Metal | #B08D57 | — |
| `MET_KitIn_Stove_Iron_Fire` | 32 | Neon | #FF8A3A | — |
| `MET_KitIn_Stove_Iron_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_KitIn_Stove_Iron_Iron` | 328 | Metal | #2A2D33 | — |
| `MET_KitIn_Stove_Iron_WoodDark` | 36 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Poêle en fonte sur pieds : porte vitrée (`_Glass`) devant les braises `_Fire`, poignée de laiton, conduit jusqu'à 10,25 studs (à couper par le plafond), seau de bûches à droite.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fire` | (0,00 ; 1,60 ; -0,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Armchair_Club`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **380** (budget 700) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,32 × 3,35 × 2,97 studs** (0,93 × 0,94 × 0,83 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Armchair_Club_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Armchair_Club_LeatherTan` | 292 | Leather | #8A4A2A | — |
| `MET_KitIn_Armchair_Club_WoodDark` | 80 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Fauteuil club en cuir fauve (`_LeatherTan`, normales lissées), accoudoirs roulés, pieds tournés. Repère `Seat` pour un Seat posé par le code.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 1,80 ; -0,30) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Sofa_Plaid`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **652** (budget 1300) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **7,42 × 3,60 × 3,00 studs** (2,08 × 1,01 × 0,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Sofa_Plaid_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Sofa_Plaid_Cushion` | 88 | Fabric | #E6DCC6 | — |
| `MET_KitIn_Sofa_Plaid_LeatherTan` | 380 | Leather | #8A4A2A | — |
| `MET_KitIn_Sofa_Plaid_Plaid` | 24 | Fabric | #A3322B | — |
| `MET_KitIn_Sofa_Plaid_PlaidDark` | 72 | Fabric | #3B4A3A | — |
| `MET_KitIn_Sofa_Plaid_WoodDark` | 80 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Canapé 3 places en cuir fauve, plaid écossais rouge à bandes sombres (`_Plaid`, `_PlaidDark`) jeté à gauche, 2 coussins crème. Repères `Seat_1` à `Seat_3`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-2,10 ; 1,80 ; -0,30) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (0,00 ; 1,80 ; -0,30) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (2,10 ; 1,80 ; -0,30) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_CoffeeTable`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **184** (budget 300) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,20 × 2,20 × 2,60 studs** (1,18 × 0,62 × 0,73 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_CoffeeTable_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_CoffeeTable_BookGreen` | 12 | SmoothPlastic | #3C6B4E | — |
| `MET_KitIn_CoffeeTable_BookNavy` | 12 | SmoothPlastic | #2E3B5C | — |
| `MET_KitIn_CoffeeTable_BookRed` | 12 | SmoothPlastic | #7B3328 | — |
| `MET_KitIn_CoffeeTable_Brass` | 36 | Metal | #B08D57 | — |
| `MET_KitIn_CoffeeTable_WoodDark` | 92 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_CoffeeTable_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Table basse de bois sombre à tablette basse, pile de 3 livres, plateau de laiton.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Rug_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **392** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,00 × 0,09 × 6,30 studs** (2,24 × 0,03 × 1,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Rug_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Rug_8_Cushion` | 372 | Fabric | #E6DCC6 | — |
| `MET_KitIn_Rug_8_RugRed` | 12 | Fabric | #7E2E28 | — |

Pièces nommées pour le code :
- Tapis rouge sombre à bordure et croix crème, franges aux deux bouts. Sans collision (CanCollide coupé par la finition : rien à heurter).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitIn_Bookcase`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **720** (budget 1000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **5,50 × 8,40 × 1,82 studs** (1,54 × 2,35 × 0,51 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Bookcase_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Bookcase_BookGreen` | 120 | SmoothPlastic | #3C6B4E | — |
| `MET_KitIn_Bookcase_BookNavy` | 120 | SmoothPlastic | #2E3B5C | — |
| `MET_KitIn_Bookcase_BookRed` | 132 | SmoothPlastic | #7B3328 | — |
| `MET_KitIn_Bookcase_Brass` | 136 | Metal | #B08D57 | — |
| `MET_KitIn_Bookcase_Timber` | 24 | Wood | #4A3020 | — |
| `MET_KitIn_Bookcase_WoodDark` | 60 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Bookcase_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bibliothèque de bois sombre : 3 rayons de livres aux dos vierges (rouge, vert, bleu nuit, bois), une pile couchée par rayon, portes basses à panneaux et boutons de laiton, corniche.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_TableLong`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **356** (budget 500) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **10,00 × 3,72 × 3,50 studs** (2,80 × 1,04 × 0,98 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_TableLong_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_TableLong_Brass` | 84 | Metal | #B08D57 | — |
| `MET_KitIn_TableLong_Cream` | 60 | SmoothPlastic | #E6DCC3 | — |
| `MET_KitIn_TableLong_FabricCream` | 12 | Fabric | #EDE3CF | — |
| `MET_KitIn_TableLong_Light` | 24 | Neon | #FFB65C | — |
| `MET_KitIn_TableLong_Timber` | 124 | Wood | #4A3020 | — |
| `MET_KitIn_TableLong_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Table du chef : plateau de 10 × 3,5 studs sur 2 tréteaux chantournés et entretoise chevillée, chemin de table crème, 3 bougies `_Light`. Repère `Head` (place du chef en bout).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Head` | (6,50 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_BenchLong`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **116** (budget 200) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **9,20 × 1,95 × 1,30 studs** (2,58 × 0,55 × 0,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_BenchLong_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_BenchLong_Cushion` | 12 | Fabric | #E6DCC6 | — |
| `MET_KitIn_BenchLong_Timber` | 52 | Wood | #4A3020 | — |
| `MET_KitIn_BenchLong_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Banquette longue à pieds chantournés et galette crème, 4 places (repères `Seat_1` à `Seat_4`). Longueur 9,2 studs : 2 banquettes par table du chef.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-3,00 ; 1,95 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-1,00 ; 1,95 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (1,00 ; 1,95 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (3,00 ; 1,95 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Chair_Inn`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **244** (budget 300) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,70 × 4,58 × 1,70 studs** (0,48 × 1,28 × 0,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Chair_Inn_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Chair_Inn_WoodDark` | 156 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Chair_Inn_WoodLight` | 80 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chaise d'auberge à dossier à barreaux et cimier arrondi, entretoises.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 1,82 ; -0,10) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Buffet`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **552** (budget 600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **6,60 × 4,55 × 2,36 studs** (1,85 × 1,27 × 0,66 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Buffet_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Buffet_BookGreen` | 28 | SmoothPlastic | #3C6B4E | — |
| `MET_KitIn_Buffet_Brass` | 172 | Metal | #B08D57 | — |
| `MET_KitIn_Buffet_Cream` | 20 | SmoothPlastic | #E6DCC3 | — |
| `MET_KitIn_Buffet_Cushion` | 72 | Fabric | #E6DCC6 | — |
| `MET_KitIn_Buffet_Light` | 8 | Neon | #FFB65C | — |
| `MET_KitIn_Buffet_WoodDark` | 128 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitIn_Buffet_WoodLight` | 116 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Buffet bas à 3 tiroirs (poignées de laiton) et 3 portes à panneaux, plateau clair ; dessus : 2 assiettes crème, une carafe vert sapin, un bougeoir `_Light`.

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitIn_Chandelier_Antler`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **928** (budget 1500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,90 × 4,37 × 5,12 studs** (1,37 × 1,22 × 1,43 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitIn_Chandelier_Antler_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitIn_Chandelier_Antler_Bone` | 440 | SmoothPlastic | #D8CBB0 | — |
| `MET_KitIn_Chandelier_Antler_Brass` | 140 | Metal | #B08D57 | — |
| `MET_KitIn_Chandelier_Antler_Cream` | 100 | SmoothPlastic | #E6DCC3 | — |
| `MET_KitIn_Chandelier_Antler_Iron` | 200 | Metal | #2A2D33 | — |
| `MET_KitIn_Chandelier_Antler_Light` | 40 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- Lustre de 5 bois de cerf (`_Bone`) autour d'un moyeu de fer, 5 bougies `_Light`, chaîne de 2,8 studs. Se pend : repère `Mount` au plafond (pivot au bas du moyeu). Sans collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Mount` | (0,00 ; 4,37 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Light` | (0,00 ; 2,20 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitIn_Fireplace_Stone` | grande cheminée de pierre (planche 55) | 10,60 × 12,00 × 4,40 | 798 / 2000 | 10 | `assets/models/kit_interior/fireplace_stone.fbx` |
| `MET_KitIn_Stove_Iron` | poêle en fonte (planche 76) | 4,85 × 10,25 × 2,44 | 508 / 900 | 7 | `assets/models/kit_interior/stove_iron.fbx` |
| `MET_KitIn_Armchair_Club` | fauteuil club en cuir (planche 55) | 3,32 × 3,35 × 2,97 | 380 / 700 | 3 | `assets/models/kit_interior/armchair_club.fbx` |
| `MET_KitIn_Sofa_Plaid` | canapé 3 places à plaid (planche 55) | 7,42 × 3,60 × 3,00 | 652 / 1300 | 6 | `assets/models/kit_interior/sofa_plaid.fbx` |
| `MET_KitIn_CoffeeTable` | table basse (planche 55) | 4,20 × 2,20 × 2,60 | 184 / 300 | 7 | `assets/models/kit_interior/coffeetable.fbx` |
| `MET_KitIn_Rug_8` | tapis 8 × 5,6 (planche 55) | 8,00 × 0,09 × 6,30 | 392 / 400 | 3 | `assets/models/kit_interior/rug_8.fbx` |
| `MET_KitIn_Bookcase` | bibliothèque (planches 55, 76) | 5,50 × 8,40 × 1,82 | 720 / 1000 | 8 | `assets/models/kit_interior/bookcase.fbx` |
| `MET_KitIn_TableLong` | table du chef 10 × 3,5 (planche 76) | 10,00 × 3,72 × 3,50 | 356 / 500 | 7 | `assets/models/kit_interior/tablelong.fbx` |
| `MET_KitIn_BenchLong` | banquette longue 4 places (planche 76) | 9,20 × 1,95 × 1,30 | 116 / 200 | 4 | `assets/models/kit_interior/benchlong.fbx` |
| `MET_KitIn_Chair_Inn` | chaise d'auberge (planche 76) | 1,70 × 4,58 × 1,70 | 244 / 300 | 3 | `assets/models/kit_interior/chair_inn.fbx` |
| `MET_KitIn_Buffet` | buffet bas (planche 76) | 6,60 × 4,55 × 2,36 | 552 / 600 | 8 | `assets/models/kit_interior/buffet.fbx` |
| `MET_KitIn_Chandelier_Antler` | lustre en bois de cerf (planche 55) | 4,90 × 4,37 × 5,12 | 928 / 1500 | 6 | `assets/models/kit_interior/chandelier_antler.fbx` |

**12 objets** : 5830 triangles en tout, de 116 à 928 par objet.

## Pose et points d'accroche

- Pivot au centre, au sol ; l'avant (côté assis, côté foyer, façade des meubles) regarde −Z Roblox.
- Meubles adossés (cheminée, bibliothèque, buffet, poêle) : le dos est à −Y Blender = +Z Roblox, à poser contre le mur intérieur (demi-profondeur du meuble devant la face intérieure).
- Lustre : pivot au bas du moyeu ; repère `Mount` 4,37 studs plus haut = point d'accroche au plafond.
- Sièges : repères `Seat`, `Seat_1`… (le code y pose des Seat s'il veut faire asseoir les PNJ).
- Feux : braises et flammes en Neon (`_Fire`), bougies `_Light` ; aucune PointLight dans les modèles, une lumière éventuelle se pose par le code sur le repère `Fire`.

## Combinaisons proposées

- **Salon du chalet ou de l'hôtel** (planche 55) : cheminée + tapis + table basse + canapé + 2 fauteuils + bibliothèque + lustre.
- **Auberge, restaurant d'altitude** (planche 76, VILLAGE_NIVEAUX §5 « table du chef ») : table longue + 2 banquettes + chaises en bout + poêle + buffet + lustre ; 2 ou 3 tables répétées pour une grande salle.
- **Refuge ou cabane** : poêle + banquette + table longue raccourcie (même maillage, la table du kit village suffit pour une petite pièce).
- Réemplois : fauteuils et canapé pour le hall de l'hôtel, la bibliothèque pour la maison d'Émile, le buffet pour la boulangerie ou la fromagerie (comptoir arrière), le lustre au-dessus d'un bar.

## Économie PS5

- Une MeshPart par matière : 3 à 10 MeshParts par objet ; pierre et bois réutilisent les SurfaceAppearance déjà envoyées (`rustic_stone_wall_02`, `wood_plank_wall`, `rough_wood`) : aucune nouvelle image.
- Intérieurs vus de près seulement : `RenderFidelity` Automatic suffit ; tapis et lustre sans collision.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitInterior`) :
   - `FinishImport { name = "MET_KitIn_Fireplace_Stone", folder = "KitInterior", x = 10.6, y = 12, z = 4.4, parts = 10 }`
   - `FinishImport { name = "MET_KitIn_Stove_Iron", folder = "KitInterior", x = 4.85, y = 10.25, z = 2.44, parts = 7 }`
   - `FinishImport { name = "MET_KitIn_Armchair_Club", folder = "KitInterior", x = 3.32, y = 3.35, z = 2.97, parts = 3 }`
   - `FinishImport { name = "MET_KitIn_Sofa_Plaid", folder = "KitInterior", x = 7.42, y = 3.6, z = 3, parts = 6 }`
   - `FinishImport { name = "MET_KitIn_CoffeeTable", folder = "KitInterior", x = 4.2, y = 2.2, z = 2.6, parts = 7 }`
   - `FinishImport { name = "MET_KitIn_Rug_8", folder = "KitInterior", x = 8, y = 0.09, z = 6.3, parts = 3 }`
   - `FinishImport { name = "MET_KitIn_Bookcase", folder = "KitInterior", x = 5.5, y = 8.4, z = 1.82, parts = 8 }`
   - `FinishImport { name = "MET_KitIn_TableLong", folder = "KitInterior", x = 10, y = 3.72, z = 3.5, parts = 7 }`
   - `FinishImport { name = "MET_KitIn_BenchLong", folder = "KitInterior", x = 9.2, y = 1.95, z = 1.3, parts = 4 }`
   - `FinishImport { name = "MET_KitIn_Chair_Inn", folder = "KitInterior", x = 1.7, y = 4.58, z = 1.7, parts = 3 }`
   - `FinishImport { name = "MET_KitIn_Buffet", folder = "KitInterior", x = 6.6, y = 4.55, z = 2.36, parts = 8 }`
   - `FinishImport { name = "MET_KitIn_Chandelier_Antler", folder = "KitInterior", x = 4.9, y = 4.37, z = 5.12, parts = 6 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_interior_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `LeatherTan`, `Plaid`, `PlaidDark`, `Cushion`, `RugRed`, `BookRed`, `BookGreen`, `BookNavy`, `Bone`, `Brass`, `Fire` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Ressources gratuites (DEC-083) : le Furniture Kit de Kenney n'est pas dans le dépôt et son style (low poly) est trop simple pour la planche 55 ; tout est modélisé.
- Plaid : carreaux suggérés par 6 bandes sombres (pas de texture écossaise) ; une vraie texture demanderait une image à envoyer.
- Intérieurs : aucun bâtiment du village n'a encore d'intérieur visitable ; la place de ces meubles dépend du code (pièces à ouvrir) et du Studio Director.

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-091)
Statut : **12 envoyés, 12 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570). Aucune image à envoyer. Aucun refus.

| Modèle | Asset ID |
|---|---|
| `MET_KitIn_Fireplace_Stone` | 108502436435937 |
| `MET_KitIn_Stove_Iron` | 123269631586370 |
| `MET_KitIn_Armchair_Club` | 113820467202041 |
| `MET_KitIn_Sofa_Plaid` | 118319465630048 |
| `MET_KitIn_CoffeeTable` | 82492942369520 |
| `MET_KitIn_Rug_8` | 97269902379912 |
| `MET_KitIn_Bookcase` | 119312831119812 |
| `MET_KitIn_TableLong` | 102954269390383 |
| `MET_KitIn_BenchLong` | 105888077913993 |
| `MET_KitIn_Chair_Inn` | 103554545629403 |
| `MET_KitIn_Buffet` | 120981465735886 |
| `MET_KitIn_Chandelier_Antler` | 96396230658348 |

`tools/blender/finish_kit_interior_studio.luau` non modifié (aucun ID à coller).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 340). **Pas vérifié en jeu** : aucun bâtiment n'a d'intérieur qui les pose.
- Dossier `ReplicatedStorage.MET_Assets.KitInterior` créé. `insert_asset` des 12 modèles, puis `FinishImport` : **12 tailles dans ± 2 %**, **MeshParts conformes pour les 12**, facteur 3,570 à 3,573, aucun quart de tour, lien de package coupé, aucune MeshPart sans clé. Seul écart : `Sofa_Plaid` 7,43 au lieu de 7,42 (0,1 %).
- Finition (`finish_kit_interior_studio.luau`, sélection sur les 12) : sortie `[MET] kit intérieurs : 12 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **15 SurfaceAppearance**, **10 Parts de collision**, **15 repères**, 0 pièce cachée. Aucune SurfaceAppearance refusée ; avertissements « clé inconnue » d'ApplyPalette sur les clés EXTRA, attendus.
- Contrôle visuel : `docs/reports/import-kit-interior-studio-2026-12-09.jpg` (copie des 12 meubles en 2 rangs, caméra côté −Z, supprimée après). Rien à l'envers, façades vers la caméra (feu de la cheminée, assises du canapé) ; la bibliothèque est masquée par la cheminée sur cette vue. Une seule capture (qualité d'édition par défaut).
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les 7 scripts du lot) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS` et `EXTRA` recopiées du script (mêmes valeurs, écriture compacte). Le résultat est le même que le collage du fichier entier.
- `MET_ImportStaging` vidé, pas de Play, pas de publication.
