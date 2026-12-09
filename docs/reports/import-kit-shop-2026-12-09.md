# Import — Kit étals et vitrines du village (lot A) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot A de `docs/reports/art-inventaire-planches-2026-12-09.md` ; pièces manquantes de `docs/design/VILLAGE_NIVEAUX.md` §5 (validé, DEC-087) pour les boutiques niv. 2 : râtelier à skis (sport), étal de meules et de bocaux (fromages), présentoir de souvenirs ; garnitures de vitrine et enseigne ouvragée.

Planches suivies (`assets/references/objets/`) : **104** (râtelier, zone détails, 3 paliers), **107** et 46 (présentoir extérieur 3 paliers, tourniquet à cartes postales), **79** (meules en vitrine, cloches, ardoise, enseigne potence ; **emblème meule** demandé par le créateur à la place du pain), **78** (pains en vitrine, enseigne). Aucun texte, logo ni marque (DEC-050) : panneaux vierges. Palier 1 en bruns, gris et blanc (DEC-077).

Planches de contrôle : `assets/models/kit_shop/kit_shop_sheet.png` (12 objets étiquetés, avatar de 5 studs) et `kit_shop_vitrines.png` (fromagerie, boulangerie et boutique composées avec le kit village n° 1, rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_shop.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_shop.py -- . [--no-render]`
- Source : `assets/blender/kit_shop/kit_shop.blend`
- Export : `assets/models/kit_shop/skirack_a.fbx` (91 Ko) → `MET_KitShop_SkiRack_A`
- Export : `assets/models/kit_shop/skirack_a_look2.fbx` (45 Ko) → `MET_KitShop_SkiRack_A_Look2`
- Export : `assets/models/kit_shop/skirack_a_look1.fbx` (36 Ko) → `MET_KitShop_SkiRack_A_Look1`
- Export : `assets/models/kit_shop/souvenirrack_a.fbx` (97 Ko) → `MET_KitShop_SouvenirRack_A`
- Export : `assets/models/kit_shop/souvenirrack_a_look2.fbx` (76 Ko) → `MET_KitShop_SouvenirRack_A_Look2`
- Export : `assets/models/kit_shop/souvenirrack_a_look1.fbx` (40 Ko) → `MET_KitShop_SouvenirRack_A_Look1`
- Export : `assets/models/kit_shop/postcardspinner_a.fbx` (61 Ko) → `MET_KitShop_PostcardSpinner_A`
- Export : `assets/models/kit_shop/cheeseshelf_a.fbx` (55 Ko) → `MET_KitShop_CheeseShelf_A`
- Export : `assets/models/kit_shop/breadshelf_a.fbx` (68 Ko) → `MET_KitShop_BreadShelf_A`
- Export : `assets/models/kit_shop/cowbells_8.fbx` (45 Ko) → `MET_KitShop_CowBells_8`
- Export : `assets/models/kit_shop/cheesestall_a.fbx` (74 Ko) → `MET_KitShop_CheeseStall_A`
- Export : `assets/models/kit_shop/signornate_a.fbx` (62 Ko) → `MET_KitShop_SignOrnate_A`
- Image de contrôle : `assets/models/kit_shop/kit_shop_sheet.png`
- Image de contrôle : `assets/models/kit_shop/kit_shop_vitrines.png`
- Finition Studio : `tools/blender/finish_kit_shop_studio.luau` (généré, non exécuté)

## `MET_KitShop_SkiRack_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1260** (budget 1800) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **6,57 × 5,82 × 2,70 studs** (1,84 × 1,63 × 0,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SkiRack_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SkiRack_A_Gear` | 192 | Fabric | #2B2D33 | — |
| `MET_KitShop_SkiRack_A_Iron` | 96 | Metal | #2A2D33 | — |
| `MET_KitShop_SkiRack_A_Orange` | 56 | SmoothPlastic | #E8772E | — |
| `MET_KitShop_SkiRack_A_PisteBlue` | 56 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitShop_SkiRack_A_PisteGreen` | 56 | SmoothPlastic | #2FA84F | — |
| `MET_KitShop_SkiRack_A_Red` | 56 | SmoothPlastic | #C8282E | — |
| `MET_KitShop_SkiRack_A_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_KitShop_SkiRack_A_Steel` | 80 | Metal | #8E959C | — |
| `MET_KitShop_SkiRack_A_Timber` | 304 | Wood | #4A3020 | — |
| `MET_KitShop_SkiRack_A_WoodDark` | 80 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitShop_SkiRack_A_WoodLight` | 144 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Palier 3 : bois sculpté (montants en A, joues chantournées, pommeaux), 4 paires de skis rouges, bleus, verts et orange avec fixations, 2 paires de bâtons au centre ; neige sur les pommeaux et la barre haute. Skis fixes (non recolorés par le code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Front` | (0,00 ; 0,00 ; -1,40) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_KitShop_SkiRack_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **345** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,70 × 4,93 × 2,15 studs** (1,32 × 1,38 × 0,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SkiRack_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SkiRack_A_Look2_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_KitShop_SkiRack_A_Look2_Orange` | 28 | SmoothPlastic | #E8772E | — |
| `MET_KitShop_SkiRack_A_Look2_PisteBlue` | 28 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitShop_SkiRack_A_Look2_Red` | 28 | SmoothPlastic | #C8282E | — |
| `MET_KitShop_SkiRack_A_Look2_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitShop_SkiRack_A_Look2_WoodLight` | 145 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Palier 2 : tréteau de bois simple à fentes régulières, 4 skis (un en bois, orange, bleu, rouge).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Front` | (0,00 ; 0,00 ; -1,10) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_KitShop_SkiRack_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **200** (budget 400) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,90 × 4,40 × 1,40 studs** (1,37 × 1,23 × 0,39 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SkiRack_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SkiRack_A_Look1_BlockDark` | 48 | SmoothPlastic | #6B4528 | — |
| `MET_KitShop_SkiRack_A_Look1_BlockLight` | 48 | SmoothPlastic | #8A5A34 | — |
| `MET_KitShop_SkiRack_A_Look1_BlockStone` | 24 | SmoothPlastic | #8C8C88 | — |
| `MET_KitShop_SkiRack_A_Look1_BlockTimber` | 48 | SmoothPlastic | #4A3020 | — |
| `MET_KitShop_SkiRack_A_Look1_White` | 24 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Palier 1 « blocs » (DEC-077) : cadre en U brun uni, 4 skis plats bruns, gris et blanc ; aucune couleur vive (la planche 104 montre du bleu et du jaune : formes seulement).

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_KitShop_SouvenirRack_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1772** (budget 2000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **5,48 × 5,30 × 1,80 studs** (1,53 × 1,48 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SouvenirRack_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SouvenirRack_A_KnitBlue` | 96 | Fabric | #2F6FD6 | — |
| `MET_KitShop_SouvenirRack_A_KnitGreen` | 48 | Fabric | #2F8A6A | — |
| `MET_KitShop_SouvenirRack_A_KnitRed` | 48 | Fabric | #C8282E | — |
| `MET_KitShop_SouvenirRack_A_KnitYellow` | 48 | Fabric | #E0B33A | — |
| `MET_KitShop_SouvenirRack_A_Plush` | 392 | Fabric | #9A6A3E | — |
| `MET_KitShop_SouvenirRack_A_PlushCream` | 492 | Fabric | #EDE3CF | — |
| `MET_KitShop_SouvenirRack_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitShop_SouvenirRack_A_Timber` | 404 | Wood | #4A3020 | — |
| `MET_KitShop_SouvenirRack_A_WoodDark` | 52 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitShop_SouvenirRack_A_WoodLight` | 140 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Palier 3 : bois sculpté (joues chantournées, fronton à rosace, tiroir à losange), 5 bonnets tricotés à pompon, 4 oursons en peluche (brun et crème) ; fronton enneigé.

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_KitShop_SouvenirRack_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1272** (budget 1400) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **4,72 × 4,31 × 2,02 studs** (1,32 × 1,21 × 0,57 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SouvenirRack_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SouvenirRack_A_Look2_KnitBlue` | 48 | Fabric | #2F6FD6 | — |
| `MET_KitShop_SouvenirRack_A_Look2_KnitGreen` | 48 | Fabric | #2F8A6A | — |
| `MET_KitShop_SouvenirRack_A_Look2_KnitRed` | 48 | Fabric | #C8282E | — |
| `MET_KitShop_SouvenirRack_A_Look2_KnitYellow` | 48 | Fabric | #E0B33A | — |
| `MET_KitShop_SouvenirRack_A_Look2_Plush` | 392 | Fabric | #9A6A3E | — |
| `MET_KitShop_SouvenirRack_A_Look2_PlushCream` | 472 | Fabric | #EDE3CF | — |
| `MET_KitShop_SouvenirRack_A_Look2_Timber` | 92 | Wood | #4A3020 | — |
| `MET_KitShop_SouvenirRack_A_Look2_WoodLight` | 116 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Palier 2 : tréteau de bois simple, 4 bonnets sur patères, 4 oursons sur la tablette.

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_KitShop_SouvenirRack_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **272** (budget 500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **3,40 × 2,82 × 1,60 studs** (0,95 × 0,79 × 0,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SouvenirRack_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SouvenirRack_A_Look1_BlockDark` | 68 | SmoothPlastic | #6B4528 | — |
| `MET_KitShop_SouvenirRack_A_Look1_BlockLight` | 24 | SmoothPlastic | #8A5A34 | — |
| `MET_KitShop_SouvenirRack_A_Look1_BlockStone` | 24 | SmoothPlastic | #8C8C88 | — |
| `MET_KitShop_SouvenirRack_A_Look1_BlockTimber` | 56 | SmoothPlastic | #4A3020 | — |
| `MET_KitShop_SouvenirRack_A_Look1_White` | 92 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Palier 1 « blocs » (DEC-077) : gradins bruns, 3 bonnets et 3 cubes en bruns, gris et blanc ; aucune couleur vive (la planche 107 en montre : formes seulement).

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_KitShop_PostcardSpinner_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **856** (budget 1000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **1,67 × 5,70 × 1,67 studs** (0,47 × 1,60 × 0,47 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_PostcardSpinner_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_PostcardSpinner_A_Iron` | 116 | Metal | #2A2D33 | — |
| `MET_KitShop_PostcardSpinner_A_Rubber` | 112 | Rubber | #1C1C1E | — |
| `MET_KitShop_PostcardSpinner_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitShop_PostcardSpinner_A_Spin_CardSky` | 32 | SmoothPlastic | #6E9BDA | — |
| `MET_KitShop_PostcardSpinner_A_Spin_Iron` | 336 | Metal | #2A2D33 | — |
| `MET_KitShop_PostcardSpinner_A_Spin_Paper` | 192 | SmoothPlastic | #EDE3CF | — |
| `MET_KitShop_PostcardSpinner_A_Spin_White` | 16 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Tête tournante dans le groupe `Spin` (`_Spin_Iron`, `_Spin_Paper`, `_Spin_CardSky`, `_Spin_White`) : 16 cartes (4 faces × 4 rangs), à faire tourner par le code autour du repère `Spin` (axe vertical).
- Cartouche VIERGE `_Sign_WoodLight` en haut (repères `Sign`, `Sign_B`) ; image des cartes = ciel et sommet blanc modélisés, aucun texte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Spin` | (0,00 ; 0,30 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Sign` | (0,00 ; 5,45 ; -0,04) | LookVector (0 ; 0 ; -1) |
| `Sign_B` | (0,00 ; 5,45 ; 0,04) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Stand) ; aucune MeshPart ne collisionne.

## `MET_KitShop_CheeseShelf_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **716** (budget 1000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **6,14 × 6,70 × 5,20 studs** (1,72 × 1,88 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_CheeseShelf_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_CheeseShelf_A_Cheese` | 528 | SmoothPlastic | #E0A23E | — |
| `MET_KitShop_CheeseShelf_A_Light` | 36 | Neon | #FFB65C | — |
| `MET_KitShop_CheeseShelf_A_Paper` | 12 | SmoothPlastic | #EDE3CF | — |
| `MET_KitShop_CheeseShelf_A_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitShop_CheeseShelf_A_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitShop_CheeseShelf_A_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Étagère de vitrine aux 12 meules (planche 79) : se pose au même CFrame que `MET_KitV_Wall_*_Shop` + `MET_KitV_Window_Shop` ; le niveau bas prolonge la tablette de la vitrine ; 3 bandeaux `Light` (Neon) éclairent les meules.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Shelf_1` | (0,00 ; 1,85 ; 1,80) | LookVector (0 ; 0 ; -1) |
| `Shelf_2` | (0,00 ; 3,45 ; 1,80) | LookVector (0 ; 0 ; -1) |
| `Shelf_3` | (0,00 ; 5,05 ; 1,80) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitShop_BreadShelf_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1280** (budget 1400) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **6,14 × 6,70 × 5,20 studs** (1,72 × 1,88 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_BreadShelf_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_BreadShelf_A_Bread` | 552 | SmoothPlastic | #DDA35C | — |
| `MET_KitShop_BreadShelf_A_BreadDark` | 552 | SmoothPlastic | #B8742F | — |
| `MET_KitShop_BreadShelf_A_Light` | 36 | Neon | #FFB65C | — |
| `MET_KitShop_BreadShelf_A_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitShop_BreadShelf_A_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitShop_BreadShelf_A_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Étagère de vitrine aux pains (planche 78) : miches en bas, croissants au milieu, baguettes en haut ; même pose que l'étagère aux meules (CFrame du mur à vitrine).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Shelf_1` | (0,00 ; 1,85 ; 1,80) | LookVector (0 ; 0 ; -1) |
| `Shelf_2` | (0,00 ; 3,45 ; 1,80) | LookVector (0 ; 0 ; -1) |
| `Shelf_3` | (0,00 ; 5,05 ; 1,80) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitShop_CowBells_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **632** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **7,98 × 1,70 × 1,60 studs** (2,23 × 0,48 × 0,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_CowBells_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_CowBells_8_Brass` | 372 | Metal | #B08D57 | — |
| `MET_KitShop_CowBells_8_Iron` | 132 | Metal | #2A2D33 | — |
| `MET_KitShop_CowBells_8_Leather` | 108 | Leather | #3B2A20 | — |
| `MET_KitShop_CowBells_8_Timber` | 12 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Lisse de bois et 9 cloches de laiton (`_Brass`) sur sangles de cuir, module de 8 (comme les murs) ; pivot au bas des cloches dans le plan du mur : la lisse (`Mount`) est 1,46 stud plus haut. Se pose sur le bandeau d'étage, au-dessus de la vitrine.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Snap_L` | (-4,00 ; 0,00 ; 0,00) | — |
| `Snap_R` | (4,00 ; 0,00 ; 0,00) | — |
| `Mount` | (0,00 ; 1,46 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitShop_CheeseStall_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **884** (budget 1500) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **8,66 × 3,97 × 2,30 studs** (2,42 × 1,11 × 0,64 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_CheeseStall_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_CheeseStall_A_Cheese` | 132 | SmoothPlastic | #E0A23E | — |
| `MET_KitShop_CheeseStall_A_Fabric` | 192 | Fabric | #C8282E | — |
| `MET_KitShop_CheeseStall_A_FabricCream` | 12 | Fabric | #EDE3CF | — |
| `MET_KitShop_CheeseStall_A_Honey` | 84 | Glass | #D9952B | — |
| `MET_KitShop_CheeseStall_A_Jam` | 84 | Glass | #7E2430 | — |
| `MET_KitShop_CheeseStall_A_Sign_Chalk` | 12 | SmoothPlastic | #2E3833 | — |
| `MET_KitShop_CheeseStall_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitShop_CheeseStall_A_Timber` | 208 | Wood | #4A3020 | — |
| `MET_KitShop_CheeseStall_A_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitShop_CheeseStall_A_WoodLight` | 96 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Étal sur tréteaux : nappe crème à bandes rouges, plateau incliné à 2 meules, une meule debout, caisse de 6 bocaux (confiture `_Jam`, miel `_Honey`, couvercles rouges) ; ardoise VIERGE sur chevalet `_Sign_Chalk` (prix posés par le jeu, repère `Sign`). Repères `Seller` (derrière) et `Customer` (devant). À côté : le tonneau scanné `MET_Prop_Barrel_A` (déjà exporté).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seller` | (0,00 ; 0,00 ; 2,10) | LookVector (0 ; 0 ; -1) |
| `Customer` | (0,00 ; 0,00 ; -2,40) | LookVector (0 ; 0 ; 1) |
| `Sign` | (-3,60 ; 2,25 ; -0,25) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Table, Slate) ; aucune MeshPart ne collisionne.

## `MET_KitShop_SignOrnate_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **902** (budget 1000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **0,64 × 4,05 × 8,50 studs** (0,18 × 1,13 × 2,38 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitShop_SignOrnate_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitShop_SignOrnate_A_CrestBread_Bread` | 64 | SmoothPlastic | #DDA35C | — |
| `MET_KitShop_SignOrnate_A_CrestCheese_Cheese` | 44 | SmoothPlastic | #E0A23E | — |
| `MET_KitShop_SignOrnate_A_Iron` | 514 | Metal | #2A2D33 | — |
| `MET_KitShop_SignOrnate_A_Sign_WoodLight` | 152 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitShop_SignOrnate_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitShop_SignOrnate_A_Timber` | 76 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Enseigne potence en fer forgé à volutes, panneau chantourné VIERGE à cadre en relief, deux faces (`_Sign_WoodLight`, repères `Sign` vers +X Roblox et `Sign_B` vers −X) ; le mot vient d'un SurfaceGui posé par le jeu.
- Emblème sculpté au sommet, en deux groupes : `CrestCheese` (meule, **affiché par défaut** : consigne du créateur pour la fromagerie, planche 79) et `CrestBread` (pain, caché par la finition, à montrer pour la boulangerie, planche 78). Le code cache l'un ou l'autre.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,17 ; 1,15 ; -2,05) | LookVector (1 ; 0 ; 0) |
| `Sign_B` | (-0,17 ; 1,15 ; -2,05) | LookVector (-1 ; 0 ; 0) |
| `Mount` | (0,00 ; 2,80 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitShop_SkiRack_A` | râtelier à skis, palier 3 (planche 104) | 6,57 × 5,82 × 2,70 | 1260 / 1800 | 12 | `assets/models/kit_shop/skirack_a.fbx` |
| `MET_KitShop_SkiRack_A_Look2` | râtelier à skis, palier 2 | 4,70 × 4,93 × 2,15 | 345 / 900 | 7 | `assets/models/kit_shop/skirack_a_look2.fbx` |
| `MET_KitShop_SkiRack_A_Look1` | râtelier à skis, palier 1 blocs (DEC-077) | 4,90 × 4,40 × 1,40 | 200 / 400 | 6 | `assets/models/kit_shop/skirack_a_look1.fbx` |
| `MET_KitShop_SouvenirRack_A` | présentoir de souvenirs, palier 3 (planche 107) | 5,48 × 5,30 × 1,80 | 1772 / 2000 | 11 | `assets/models/kit_shop/souvenirrack_a.fbx` |
| `MET_KitShop_SouvenirRack_A_Look2` | présentoir de souvenirs, palier 2 | 4,72 × 4,31 × 2,02 | 1272 / 1400 | 9 | `assets/models/kit_shop/souvenirrack_a_look2.fbx` |
| `MET_KitShop_SouvenirRack_A_Look1` | présentoir de souvenirs, palier 1 blocs | 3,40 × 2,82 × 1,60 | 272 / 500 | 6 | `assets/models/kit_shop/souvenirrack_a_look1.fbx` |
| `MET_KitShop_PostcardSpinner_A` | tourniquet à cartes postales (planche 107) | 1,67 × 5,70 × 1,67 | 856 / 1000 | 8 | `assets/models/kit_shop/postcardspinner_a.fbx` |
| `MET_KitShop_CheeseShelf_A` | étagère de vitrine aux meules (planche 79) | 6,14 × 6,70 × 5,20 | 716 / 1000 | 7 | `assets/models/kit_shop/cheeseshelf_a.fbx` |
| `MET_KitShop_BreadShelf_A` | étagère de vitrine aux pains (planche 78) | 6,14 × 6,70 × 5,20 | 1280 / 1400 | 7 | `assets/models/kit_shop/breadshelf_a.fbx` |
| `MET_KitShop_CowBells_8` | rangée de 9 cloches de laiton, module 8 (planche 79) | 7,98 × 1,70 × 1,60 | 632 / 800 | 5 | `assets/models/kit_shop/cowbells_8.fbx` |
| `MET_KitShop_CheeseStall_A` | étal de meules et de bocaux, ardoise (VILLAGE_NIVEAUX plaque 4) | 8,66 × 3,97 × 2,30 | 884 / 1500 | 11 | `assets/models/kit_shop/cheesestall_a.fbx` |
| `MET_KitShop_SignOrnate_A` | enseigne potence ouvragée, emblème meule ou pain (planches 78, 79) | 0,64 × 4,05 × 8,50 | 902 / 1000 | 7 | `assets/models/kit_shop/signornate_a.fbx` |

**12 objets** : 10391 triangles en tout, de 200 à 1772 par objet. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot) : elle est plus grande que l'objet visible quand le pivot n'est pas au centre (étagères, cloches, enseigne).

## Pose et points d'accroche

- **Objets posés au sol** (râteliers, présentoirs, tourniquet, étal) : pivot au centre, au sol ; l'avant (le côté du client) regarde −Z Roblox (LookVector).
- **Étagères de vitrine** (`CheeseShelf_A`, `BreadShelf_A`) : se posent **au même CFrame** que le mur à vitrine du kit n° 1 (`MET_KitV_Wall_Stone_Shop` / `_Wood_Shop` / `_Plaster_Shop`) et sa vitrine `MET_KitV_Window_Shop` : l'étagère est à l'intérieur (+Z Roblox), son niveau bas (1,85 stud) prolonge la tablette de la vitrine (repère `Display`). Repères `Shelf_1` à `Shelf_3` (dessus des tablettes).
- **Cloches** (`CowBells_8`) : plan de la face extérieure du mur, module de 8 (repères `Snap_L`, `Snap_R`) ; pivot au bas des cloches, lisse 1,46 stud plus haut (`Mount`) : la poser sur le bandeau d'étage `MET_KitV_Band_8` (pivot du mur à vitrine + 8,75 studs, voir la planche de composition).
- **Enseigne** (`SignOrnate_A`) : plan du mur, potence vers l'extérieur ; pivot au bas du panneau. Hauteur conseillée : pivot du mur + 4,5 studs (bas du panneau au-dessus d'une tête d'avatar).
- **Le kit village n° 1 fournit le reste** : murs à vitrine, vitrine, auvent rayé `MET_KitV_Awning_8`, banc, lanterne murale, enseignes plates. Le tonneau scanné `MET_Prop_Barrel_A` complète l'étal.

## Combinaisons proposées (VILLAGE_NIVEAUX §2, DEC-087)

- **Boutique de sport niv. 2** (plaque 3) : auvent + `SkiRack_A` dehors (1 ou 2), `SkiRack_A_Look2` pour un stand plus simple ; palier 1 de la location (planche 104) : `SkiRack_A_Look1`.
- **Boutique de fromages niv. 2** (plaque 4) : auvent + `CheeseStall_A` devant la porte + `MET_Prop_Barrel_A` ; `CheeseShelf_A` derrière la vitrine ; `CowBells_8` sur le bandeau ; `SignOrnate_A` (emblème meule).
- **Boutique de souvenirs niv. 2** (plaque 2) : auvent + `SouvenirRack_A` + `PostcardSpinner_A` de part et d'autre de la porte ; paliers 1 et 2 de la planche 107 : `_Look1`, `_Look2`.
- **Boulangerie** (planche 78, bâtiment futur du village) : mur de pierre à vitrine + `BreadShelf_A` + auvent rayé + banc + `SignOrnate_A` avec l'emblème pain (`CrestBread` affiché, `CrestCheese` caché).
- Réemplois : les étagères servent à toute vitrine du kit (remplir avec d'autres objets : tablettes nues en gardant seulement `vitrine_shelf` du script) ; le tourniquet et les présentoirs vont aussi au point photo, à la gare, à l'office du tourisme ; les cloches au café d'altitude ou à la porte du village.

## Économie PS5

- 12 objets, une MeshPart par matière : 4 à 13 MeshParts par objet (les plus colorés : râtelier palier 3 et présentoir palier 3). Petits objets sans collision propre (Parts simples), `CastShadow` à couper au loin par le code si la mesure PS5 le demande.
- Les objets « organiques » (oursons, bonnets, pains) ont des normales lissées (aucune facette) : leurs clés `Plush*`, `Knit*`, `Bread*` sont lissées par le script après construction.
- Aucune nouvelle image : les bois texturés réutilisent les SurfaceAppearance déjà envoyées (`wood_plank_wall`, `rough_wood`).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitShop`) :
   - `FinishImport { name = "MET_KitShop_SkiRack_A", folder = "KitShop", x = 6.57, y = 5.82, z = 2.7, parts = 12 }`
   - `FinishImport { name = "MET_KitShop_SkiRack_A_Look2", folder = "KitShop", x = 4.7, y = 4.93, z = 2.15, parts = 7 }`
   - `FinishImport { name = "MET_KitShop_SkiRack_A_Look1", folder = "KitShop", x = 4.9, y = 4.4, z = 1.4, parts = 6 }`
   - `FinishImport { name = "MET_KitShop_SouvenirRack_A", folder = "KitShop", x = 5.48, y = 5.3, z = 1.8, parts = 11 }`
   - `FinishImport { name = "MET_KitShop_SouvenirRack_A_Look2", folder = "KitShop", x = 4.72, y = 4.31, z = 2.02, parts = 9 }`
   - `FinishImport { name = "MET_KitShop_SouvenirRack_A_Look1", folder = "KitShop", x = 3.4, y = 2.82, z = 1.6, parts = 6 }`
   - `FinishImport { name = "MET_KitShop_PostcardSpinner_A", folder = "KitShop", x = 1.67, y = 5.7, z = 1.67, parts = 8 }`
   - `FinishImport { name = "MET_KitShop_CheeseShelf_A", folder = "KitShop", x = 6.14, y = 6.7, z = 5.2, parts = 7 }`
   - `FinishImport { name = "MET_KitShop_BreadShelf_A", folder = "KitShop", x = 6.14, y = 6.7, z = 5.2, parts = 7 }`
   - `FinishImport { name = "MET_KitShop_CowBells_8", folder = "KitShop", x = 7.98, y = 1.7, z = 1.6, parts = 5 }`
   - `FinishImport { name = "MET_KitShop_CheeseStall_A", folder = "KitShop", x = 8.66, y = 3.97, z = 2.3, parts = 11 }`
   - `FinishImport { name = "MET_KitShop_SignOrnate_A", folder = "KitShop", x = 0.64, y = 4.05, z = 8.5, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_shop_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `Cheese`, `Bread`, `BreadDark`, `Brass`, `KnitRed`, `KnitBlue`, `KnitYellow`, `KnitGreen`, `Plush`, `PlushCream`, `CardSky`, `Jam`, `Honey`, `Chalk` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025, adaptations-roblox-realisme §5).
- Ressources gratuites (DEC-083) : aucune ne couvre ces objets dans les packs déjà téléchargés (Kenney Holiday et Furniture, scans Poly Haven) ; tout est modélisé. Le tonneau scanné existant est réemployé tel quel.
- Cartes postales : ciel et sommet modélisés (aucune image) ; une vraie illustration demanderait une image à envoyer.
- Étagères de vitrine : posées pour le mur à vitrine du kit n° 1 ; les vitrines des bâtiments plus anciens (`MET_Village_Shop`, `MET_Village_ShopVitrine_*`) ont leurs propres dimensions : vérifier la place avant de les y mettre.
- Bocaux : verre `Glass` opaque teinté (pas de transparence posée).

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-091)
Statut : **12 envoyés, 12 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570). Aucune image à envoyer (les SurfaceAppearance reprennent les IDs déjà envoyés de `MAPS`). Aucun refus, aucune limite de débit. Le filtre de texte de Roblox a remplacé la description par des `#` (sans conséquence).

| Modèle | Asset ID |
|---|---|
| `MET_KitShop_SkiRack_A` | 72403362864294 |
| `MET_KitShop_SkiRack_A_Look2` | 80640116860634 |
| `MET_KitShop_SkiRack_A_Look1` | 108266369772970 |
| `MET_KitShop_SouvenirRack_A` | 121914551566023 |
| `MET_KitShop_SouvenirRack_A_Look2` | 139407648433177 |
| `MET_KitShop_SouvenirRack_A_Look1` | 82702799985706 |
| `MET_KitShop_PostcardSpinner_A` | 99262877505194 |
| `MET_KitShop_CheeseShelf_A` | 73412070473040 |
| `MET_KitShop_BreadShelf_A` | 108731527593616 |
| `MET_KitShop_CowBells_8` | 71797055267544 |
| `MET_KitShop_CheeseStall_A` | 76439233202670 |
| `MET_KitShop_SignOrnate_A` | 99484844825495 |

`tools/blender/finish_kit_shop_studio.luau` non modifié (aucun ID à coller).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 340). **Pas vérifié en jeu** : aucun code ne pose encore ces objets.
- Dossier `ReplicatedStorage.MET_Assets.KitShop` créé (il n'existait pas). `insert_asset` des 12 modèles dans `MET_ImportStaging`, puis `FinishImport` : **12 tailles exactes au centième**, **nombre de MeshParts conforme pour les 12**, facteur 3,568 à 3,575, aucun quart de tour, lien de package coupé, aucune MeshPart sans clé.
- Finition (contenu de `finish_kit_shop_studio.luau`, collé avec la sélection posée sur les 12 modèles) : sortie `[MET] kit étals et vitrines : 12 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **14 SurfaceAppearance**, **9 Parts de collision**, **20 repères**, 1 pièce cachée (`CrestBread` de `SignOrnate_A`). Aucune SurfaceAppearance refusée. ApplyPalette affiche « clé inconnue » pour les clés de la table EXTRA (`Block*`, `Knit*`, `Plush*`, `CardSky`, `Cheese`, `Bread*`, `Brass`, `Honey`, `Jam`, `Chalk`), comme prévu au point 4 : la finition leur pose couleur et matière.
- Contrôle visuel : `docs/reports/import-kit-shop-studio-2026-12-09.jpg` (copie des 12 objets en 2 rangs sur un plateau de neige provisoire, caméra côté −Z ; copie supprimée après). Rien à l'envers, façades vers la caméra, bois texturé. Une seule capture (qualité d'édition par défaut), pas de paire haute/basse qualité.
- `MET_ImportStaging` vidé, pas de Play, pas de publication.
