# Import — Catalogue : Rare et Épique relevés (V2) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Décision du Studio Director (2026-12-09) sur l'échelle de prestige (DEC-097, Art Bible §55.5) : les **13 objets sous leur palier** (8 Épiques, 5 Rares) sont **relevés** à leur palier, sans changer de rareté, et les 3 ordres cassés (Decor, Skis : Glacier, Carbone) sont réparés. Notes visées tenues **sans** le scintillement `Glint` et sans mouvement (réservé à Légendaire).
11 modèles : 7 **nouvelles versions** (`_V2`) de modèles déjà importés (lots Rare et Épique) et 4 nouvelles pièces ; 3 effets relevés par leurs réglages seulement ; aucune nouvelle image. Planches : `catalog_prestige_v2_sheet.png` (chaque pièce seule, avatar de 5 studs) et `catalog_prestige_v2_contexte.png` (V1 et V2 côte à côte, habillages sur leur base).

## Fichiers

- Script : `tools/blender/model_catalog_prestige_v2.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_catalog_prestige_v2.py -- . [--no-render]`
- Source : `assets/blender/catalog/catalog_prestige_v2.blend`
- Export : `assets/models/catalog/decor_deckchair_plaid_v2.fbx` (91 Ko) → `MET_Decor_Deckchair_Plaid_V2`
- Export : `assets/models/catalog/facade_cafealpine_l1_v2.fbx` (60 Ko) → `MET_Facade_CafeAlpine_L1_V2`
- Export : `assets/models/catalog/facade_cafealpine_l2_v2.fbx` (60 Ko) → `MET_Facade_CafeAlpine_L2_V2`
- Export : `assets/models/catalog/facade_groomerhangar_v2.fbx` (82 Ko) → `MET_Facade_GroomerHangar_V2`
- Export : `assets/models/catalog/acc_hatfur_v2.fbx` (67 Ko) → `MET_Acc_HatFur_V2`
- Export : `assets/models/catalog/sign_pisteiron_frame_v2.fbx` (57 Ko) → `MET_Sign_PisteIron_Frame_V2`
- Export : `assets/models/catalog/decor_archgarland_v2.fbx` (76 Ko) → `MET_Decor_ArchGarland_V2`
- Export : `assets/models/catalog/decor_plantergarland_a.fbx` (39 Ko) → `MET_Decor_PlanterGarland_A`
- Export : `assets/models/catalog/decor_bannertrim_a.fbx` (37 Ko) → `MET_Decor_BannerTrim_A`
- Export : `assets/models/catalog/skis_glacier_kit.fbx` (36 Ko) → `MET_Skis_Glacier_Kit`
- Export : `assets/models/catalog/skis_carbon_kit.fbx` (45 Ko) → `MET_Skis_Carbon_Kit`
- Image de contrôle : `assets/models/catalog/catalog_prestige_v2_sheet.png`
- Image de contrôle : `assets/models/catalog/catalog_prestige_v2_contexte.png`
- Finition Studio : `tools/blender/finish_catalog_prestige_v2_studio.luau` (généré, non exécuté)

## `MET_Decor_Deckchair_Plaid_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1604** (budget 1700) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **2,52 × 3,07 × 4,24 studs** (0,71 × 0,86 × 1,19 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_Deckchair_Plaid_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_Deckchair_Plaid_V2_FabricCream` | 116 | Fabric | #EDE3CF | — |
| `MET_Decor_Deckchair_Plaid_V2_Lights_Light` | 60 | Neon | #FFB65C | — |
| `MET_Decor_Deckchair_Plaid_V2_PlaidGreen` | 112 | Fabric | #2F4F3A | — |
| `MET_Decor_Deckchair_Plaid_V2_PlaidRed` | 116 | Fabric | #9E2B2B | — |
| `MET_Decor_Deckchair_Plaid_V2_Timber` | 480 | Wood | #4A3020 | — |
| `MET_Decor_Deckchair_Plaid_V2_WoodLight` | 712 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Épique)** : **capote de toile rayée** rouge et crème sur 4 arceaux de bois cintré, au-dessus du dossier (nouvelle silhouette), et 5 **ampoules ambre** sous l'arceau avant (`Lights_Light`, Neon #FFB65C, aucune PointLight). Prestige 3/3/2/0/0/0 = 8 (V1 : 5).
- Remplace le modèle de la base `Deckchair` (`MET_Decor_Deckchair_A`, 2,29 × 2,64 × 4,26) : même emprise (2,5 × 4,5), dossier vers +Z Roblox comme la base. Pieds tournés à bague sombre, accoudoirs à volute sculptée, fronton festonné, plaid écossais (`PlaidRed` + bandes `PlaidGreen`) drapé sur l'assise et le dossier, coussin crème.
- Aucune collision propre (même règle que la base : décor traversable, `Config/Buildings` teste l'emprise).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Facade_CafeAlpine_L1_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1128** (budget 1600) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **21,78 × 16,51 × 14,32 studs** (6,10 × 4,62 × 4,01 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_CafeAlpine_L1_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_CafeAlpine_L1_V2_Iron` | 204 | Metal | #2A2D33 | — |
| `MET_Facade_CafeAlpine_L1_V2_Light` | 24 | Neon | #FFB65C | — |
| `MET_Facade_CafeAlpine_L1_V2_Lights_Light` | 336 | Neon | #FFB65C | — |
| `MET_Facade_CafeAlpine_L1_V2_Plaster` | 16 | Plaster | #ECE6DA | — |
| `MET_Facade_CafeAlpine_L1_V2_Timber` | 212 | Wood | #4A3020 | — |
| `MET_Facade_CafeAlpine_L1_V2_WoodLight` | 328 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Épique)** : 28 **ampoules ambre** sous les pointes des rives découpées (`Lights_Light`, Neon #FFB65C, aucune PointLight) : la lumière dessine les deux pignons ; une **lanterne de fer forgé** sur potence à chaque pignon, près de l'angle avant. Prestige 2/3/3/0/0/0 = 8 (V1 : 5).
- Habillage de `MET_Building_Cafe_L1` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : sur chacun des deux pignons latéraux, enduit clair `Plaster` et **ferme apparente** sombre (entrait, arbalétriers, contrefiches, poinçon à pendentif sculpté), **rives découpées** (7 dents par rampant) et épi de faitage.
- Ne touche ni la façade, ni l'auvent, ni les fenêtres des pignons (ferme au-dessus du haut des murs).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_Cafe_L1".

## `MET_Facade_CafeAlpine_L2_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1128** (budget 1600) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **24,72 × 15,85 × 15,94 studs** (6,92 × 4,44 × 4,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_CafeAlpine_L2_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_CafeAlpine_L2_V2_Iron` | 204 | Metal | #2A2D33 | — |
| `MET_Facade_CafeAlpine_L2_V2_Light` | 24 | Neon | #FFB65C | — |
| `MET_Facade_CafeAlpine_L2_V2_Lights_Light` | 336 | Neon | #FFB65C | — |
| `MET_Facade_CafeAlpine_L2_V2_Plaster` | 16 | Plaster | #ECE6DA | — |
| `MET_Facade_CafeAlpine_L2_V2_Timber` | 212 | Wood | #4A3020 | — |
| `MET_Facade_CafeAlpine_L2_V2_WoodLight` | 328 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Épique)** : 28 **ampoules ambre** sous les pointes des rives découpées (`Lights_Light`, Neon #FFB65C, aucune PointLight) : la lumière dessine les deux pignons ; une **lanterne de fer forgé** sur potence à chaque pignon, près de l'angle avant. Prestige 2/3/3/0/0/0 = 8 (V1 : 5).
- Habillage de `MET_Building_Cafe_L2` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : sur chacun des deux pignons latéraux, enduit clair `Plaster` et **ferme apparente** sombre (entrait, arbalétriers, contrefiches, poinçon à pendentif sculpté), **rives découpées** (7 dents par rampant) et épi de faitage.
- Ne touche ni la façade, ni l'auvent, ni les fenêtres des pignons (ferme au-dessus du haut des murs). Si l'embellissement `MET_Building_Cafe_L2_Trim` est aussi posé, ces rives passent devant les siennes.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_Cafe_L2".

## `MET_Facade_GroomerHangar_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2172** (budget 2600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **20,00 × 20,00 × 28,07 studs** (5,60 × 5,60 × 7,86 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_GroomerHangar_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_GroomerHangar_V2_Iron` | 1468 | Metal | #2A2D33 | — |
| `MET_Facade_GroomerHangar_V2_Lanterns_Light` | 24 | Neon | #FFB65C | — |
| `MET_Facade_GroomerHangar_V2_Lights_Light` | 240 | Neon | #FFB65C | — |
| `MET_Facade_GroomerHangar_V2_Timber` | 120 | Wood | #4A3020 | — |
| `MET_Facade_GroomerHangar_V2_WoodDark` | 312 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Épique)** : **rampe de 20 ampoules ambre** sur un fil de fer sous les rives du pignon avant (`Lights_Light`, Neon #FFB65C, aucune PointLight) : la lumière dessine la silhouette du garage ; au-dessus du bandeau rouge et du panneau, devant les jambes de force de la version 3. Prestige 2/3/3/0/0/0 = 8 (V1 : 7).
- Habillage du garage **versions 2 et 3** (`MET_Building_GroomerGarage_A_Look2` et `MET_Building_GroomerGarage_A` ont la même boîte 20 × 20 × 28) : 2 portes de grange **à chevrons** rangées ouvertes contre les côtés, à l'extérieur (rail, chariots, consoles), pentures à volute et poignées de fer forgé ; 2 lanternes de fer forgé aux poteaux arrière (groupe `Lanterns`, Neon #FFB65C, aucune PointLight).
- **Bois brûlé** : règle de palette du style (comme les chalets, §51.4) : `tint` #4A3B33 sur toutes les pièces `WoodDark` du garage **et** de l'habillage (attribut `WoodTint`) ; le bandeau rouge reste rouge.
- Côtés et façade restent ouverts (règle du garage : aucun avatar coincé) : les portes sont à l'extérieur des poteaux (x de 9,3 à 9,85 sur 10), entre y 4,4 et 12 ; Parts de collision `DoorL`, `DoorR`.

Collisions : dossier `Colliders`, 2 Parts invisibles (DoorL, DoorR) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Building_GroomerGarage_A", `WoodTint` = "4A3B33".

## `MET_Acc_HatFur_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **938** (budget 1300) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **1,72 × 1,78 × 2,35 studs** (0,48 × 0,50 × 0,66 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Acc_HatFur_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Acc_HatFur_V2_Brass` | 16 | Metal | #B08D57 | — |
| `MET_Acc_HatFur_V2_FabricCream` | 22 | Fabric | #EDE3CF | — |
| `MET_Acc_HatFur_V2_FurHat` | 548 | Fabric | #8A6A4E | — |
| `MET_Acc_HatFur_V2_LeatherDark` | 324 | Leather | #3E2C22 | — |
| `MET_Acc_HatFur_V2_Light` | 20 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Épique)** : **queue de fourrure** qui pend dans le dos jusqu'à la nuque (bout crème, nouvelle silhouette), **plaque de laiton** sur le rabat avant avec un **cabochon ambre lumineux** (`Light`, Neon #FFB65C). Toute la chapka est remontée de 0,55 stud (rien sous le sol) : le repère `HatAttachment` suit (sommet de la tête). Prestige 3/3/2/0/0/0 = 8 (V1 : 5).
- Chapka à rabats relevés (catalogue `HatFur`) : revers et rabats en fausse fourrure `FurHat` (bord bosselé), calotte de cuir `LeatherDark`, lacet noué sur le dessus. Accessoire rigide : `Handle` = `MET_Acc_HatFur_FurHat`, autres pièces soudées ; Attachment `HatAttachment` au repère du même nom (même tour de tête que `MET_Acc_BeaniePompom` : rayon intérieur 0,70 stud).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HatAttachment` | (0,00 ; 1,10 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Sign_PisteIron_Frame_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1184** (budget 1200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **4,24 × 8,01 × 0,88 studs** (1,19 × 2,24 × 0,25 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Sign_PisteIron_Frame_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Sign_PisteIron_Frame_V2_Iron` | 1164 | Metal | #2A2D33 | — |
| `MET_Sign_PisteIron_Frame_V2_Lantern_Light` | 12 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Épique)** : **couronne de volutes** et épi de fer au sommet du cadre (nouvelle silhouette), **petite lanterne de fer** sur potence à droite du panneau (`Lantern_Light`, Neon #FFB65C). Prestige 3/3/2/0/0/0 = 8 (V1 : 4).
- Cadre de fer forgé posé **par-dessus** chacun des 4 panneaux `MET_Sign_Piste_{Green,Blue,Red,Black}` (même panneau, même poteau ; même pivot : boîte `_Anchor` centrée sur la base, même hauteur) : cadre carré, 6 volutes, 2 consoles en C sous le panneau, 2 bagues et un pied de fonte. Couleur et symbole de la piste inchangés (lisibilité daltonisme).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Sign_Piste_*".

## `MET_Decor_ArchGarland_V2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1568** (budget 1700) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **27,28 × 14,30 × 3,61 studs** (7,64 × 4,00 × 1,01 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_ArchGarland_V2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_ArchGarland_V2_Fir` | 672 | Grass | #1F3B2D | — |
| `MET_Decor_ArchGarland_V2_Lights_Light` | 216 | Neon | #FFB65C | — |
| `MET_Decor_ArchGarland_V2_Red` | 672 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- **V2 (2026-12-09, palier Rare)** : 18 **ampoules chaudes** accrochées sous les festons de sapin (`Lights_Light`, Neon #FFB65C, aucune PointLight). Prestige 1/2/2/0/0/0 = 5 (V1 : 3).
- Se pose **au même CFrame** que `MET_Landmark_WelcomeArch_A` (pivot au sol au centre du passage) : 3 festons de sapin par face sous la poutre, 8 nœuds de ruban rouge, une spirale de sapin sur chaque poteau ; passage libre gardé (festons au-dessus des lanternes, 11,8 studs sous les lanternes inchangés).
- Aucune collision, aucune lumière en plus (§47.3).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_PlanterGarland_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **404** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **6,34 × 3,72 × 3,43 studs** (1,78 × 1,04 × 0,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_PlanterGarland_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_PlanterGarland_A_Fir` | 144 | Grass | #1F3B2D | — |
| `MET_Decor_PlanterGarland_A_Lights_Light` | 72 | Neon | #FFB65C | — |
| `MET_Decor_PlanterGarland_A_Red` | 180 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- **Nouvelle pièce (2026-12-09, palier Rare de `InnFlowerBox`)** : habillage de `MET_KitStreet_Planter_Long` (même pivot : boîte `_Anchor` centrée sur le bac, même hauteur) : 2 festons de sapin sur la face avant du bac, 3 nœuds rouges, 6 **petites ampoules chaudes** (`Lights_Light`, Neon #FFB65C). Avec les rideaux `MET_Facade_Curtains_A` (inchangés). Prestige de l'objet : 1/2/2/0/0/0 = 5 (avant : 3).
- Aucune collision (celle du bac suffit).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_KitStreet_Planter_Long".

## `MET_Decor_BannerTrim_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **176** (budget 500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **5,40 × 14,18 × 1,60 studs** (1,51 × 3,97 × 0,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_BannerTrim_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_BannerTrim_A_Brass` | 40 | Metal | #B08D57 | — |
| `MET_Decor_BannerTrim_A_FabricCream` | 72 | Fabric | #EDE3CF | — |
| `MET_Decor_BannerTrim_A_Iron` | 20 | Metal | #2A2D33 | — |
| `MET_Decor_BannerTrim_A_Red` | 16 | SmoothPlastic | #C8282E | — |
| `MET_Decor_BannerTrim_A_Rope` | 20 | Fabric | #9C8560 | — |

Pièces nommées pour le code :
- **Nouvelle pièce (2026-12-09, palier Rare de `GateBanners`)** : habillage de `MET_KitSlope_BannerPole_A` (même pivot) : **fanion rouge à deux pointes** sur une hampe au-dessus de la pomme du mât, **frange crème** et 2 **glands** (laiton et corde) au bas de la bannière. Un habillage par mât (2 mâts par portique). Prestige de l'objet : 2/2/0/0/0/0 = 4 (avant : 3).
- Aucune collision.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_KitSlope_BannerPole_A".

## `MET_Skis_Glacier_Kit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **404** (budget 700) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,34 × 0,64 × 5,22 studs** (0,38 × 0,18 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Skis_Glacier_Kit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Skis_Glacier_Kit_Ice` | 336 | Ice | #B4D7EC | — |
| `MET_Skis_Glacier_Kit_IceLight` | 60 | Neon | #BFE6FF | — |

Pièces nommées pour le code :
- **Nouvelle pièce (2026-12-09, palier Rare de `SkisGlacier`)** : se pose **au même CFrame** que `MET_Skis_Emile` (même boîte `_Anchor`, `FinishImport` avec `groundOffset = -0.05`) : **carres de glace translucides** le long des deux chants de chaque ski jusqu'à la spatule (`Ice`, transparence 0,3 posée par la finition) et un **bouquet de 3 cristaux de glace lumineux** devant la fixation (`IceLight`, Neon bleu pâle). Avec l'image `MET_SkiTop_Glacier.png` (inchangée). Prestige 1/2/2/0/0/0 = 5 (avant : 1, égal aux Communs).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Skis_Carbon_Kit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **648** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,30 × 0,72 × 5,30 studs** (0,36 × 0,20 × 1,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Skis_Carbon_Kit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Skis_Carbon_Kit_Brass` | 96 | Metal | #B08D57 | — |
| `MET_Skis_Carbon_Kit_Iron` | 208 | Metal | #2A2D33 | — |
| `MET_Skis_Carbon_Kit_Light` | 336 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- **Nouvelle pièce (2026-12-09, palier Épique de `SkisCarbon`)** : se pose **au même CFrame** que `MET_Skis_Emile` (boîte `_Anchor` centrée sur celle des skis, allongée à 5,30 studs pour les pointes : même pivot ; `groundOffset = -0.05`) : spatules et talons gainés de **carbone noir** (`Iron`) terminés en **pointe**, plaques de fixation noires, joues, butées et talonnières de **laiton**, **filets ambre lumineux** le long des deux chants (`Light`, Neon #FFB65C) : la lumière dessine le ski. Avec l'image `MET_SkiTop_Carbon.png` (inchangée). Prestige 2/3/3/0/0/0 = 8 (avant : 2).
- Même vitesse que les skis offerts (apparence seulement, DEC-087).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Decor_Deckchair_Plaid_V2` | `DeckchairPlaid` (Épique, Decor) : capote rayée et ampoules | 2,52 × 3,07 × 4,24 | 1604 / 1700 | 7 |
| `MET_Facade_CafeAlpine_L1_V2` | `CafeAlpine` (Épique, Facade) : café niv. 2, rives lumineuses et lanternes | 21,78 × 16,51 × 14,32 | 1128 / 1600 | 7 |
| `MET_Facade_CafeAlpine_L2_V2` | `CafeAlpine` (Épique, Facade) : café niv. 3, rives lumineuses et lanternes | 24,72 × 15,85 × 15,94 | 1128 / 1600 | 7 |
| `MET_Facade_GroomerHangar_V2` | `GroomerHangar` (Épique, Facade) : rampe d'ampoules du pignon | 20,00 × 20,00 × 28,07 | 2172 / 2600 | 6 |
| `MET_Acc_HatFur_V2` | `HatFur` (Épique, Outfit) : queue de fourrure et cabochon | 1,72 × 1,78 × 2,35 | 938 / 1300 | 6 |
| `MET_Sign_PisteIron_Frame_V2` | `PisteSignIron` (Épique, Sign) : couronne de volutes et lanterne | 4,24 × 8,01 × 0,88 | 1184 / 1200 | 3 |
| `MET_Decor_ArchGarland_V2` | `ArchGarland` (Rare, Sign) : festons à ampoules | 27,28 × 14,30 × 3,61 | 1568 / 1700 | 4 |
| `MET_Decor_PlanterGarland_A` | `InnFlowerBox` (Rare, Facade) : guirlande lumineuse des jardinières | 6,34 × 3,72 × 3,43 | 404 / 900 | 4 |
| `MET_Decor_BannerTrim_A` | `GateBanners` (Rare, Sign) : fanion, frange et glands | 5,40 × 14,18 × 1,60 | 176 / 500 | 6 |
| `MET_Skis_Glacier_Kit` | `SkisGlacier` (Rare, Skis) : carres de glace et cristaux | 1,34 × 0,64 × 5,22 | 404 / 700 | 3 |
| `MET_Skis_Carbon_Kit` | `SkisCarbon` (Épique, Skis) : kit carbone | 1,30 × 0,72 × 5,30 | 648 / 900 | 4 |

## Modèles à remplacer dans Studio (après accord)

Le remplacement se fait **après le « oui » du créateur** pour ce lot. `FinishImport` ne remplace jamais un modèle déjà rangé : la V2 est rangée **à côté** de la V1 (`ReplicatedStorage.MET_Assets.Catalog`), puis le code (Lead) pointe sur la V2 ; la V1 reste rangée (retour arrière possible) jusqu'à décision.

| Modèle importé (V1, Asset ID) | Nouvelle version | Ce qui change |
|---|---|---|
| `MET_Decor_Deckchair_Plaid` (84281754207611) | `MET_Decor_Deckchair_Plaid_V2` | capote rayée + 5 ampoules |
| `MET_Facade_CafeAlpine_L1` (106736220752877) | `MET_Facade_CafeAlpine_L1_V2` | 28 ampoules + 2 lanternes |
| `MET_Facade_CafeAlpine_L2` (110271631287198) | `MET_Facade_CafeAlpine_L2_V2` | 28 ampoules + 2 lanternes |
| `MET_Facade_GroomerHangar` (87085613638947) | `MET_Facade_GroomerHangar_V2` | rampe de 20 ampoules |
| `MET_Acc_HatFur` (133163495781639) | `MET_Acc_HatFur_V2` | queue de fourrure + plaque et cabochon ; repère `HatAttachment` déplacé (+0,55) |
| `MET_Sign_PisteIron_Frame` (137740854243304) | `MET_Sign_PisteIron_Frame_V2` | couronne de volutes + lanterne |
| `MET_Decor_ArchGarland` (131927254473783) | `MET_Decor_ArchGarland_V2` | 18 ampoules |

Nouvelles pièces (rien à remplacer) : `MET_Decor_PlanterGarland_A` (au pivot de chaque `MET_KitStreet_Planter_Long` de l'auberge), `MET_Decor_BannerTrim_A` (au pivot de chaque `MET_KitSlope_BannerPole_A` du portique), `MET_Skis_Glacier_Kit` et `MET_Skis_Carbon_Kit` (au CFrame de `MET_Skis_Emile`, avec leur image déjà envoyée : Glacier 73706571271200, Carbone 78605661098550).

## Effets relevés (réglages)

Effets relevés sans modèle ni nouvelle image (réglages pour le Lead ; **même total de particules que l'effet gratuit** : le taux est partagé entre les deux émetteurs) :

- `TrailFlakes` (Rare, 0/1/0/3/0/0 = 4, avant 3) : émetteur 1 = `MET_FX_Snowflake6.png` (inchangé), émetteur 2 = poudre `MET_FX_SnowPuff.png` (lot Commun) `Color` #EAF6FF, `Size` 0,6 → 1,2, `Transparency` 0,3 → 1 ; chaque émetteur prend la moitié du `Rate` de la trace gratuite.
- `TrailGoldDust` (Épique, 1/2/2/3/0/0 = 8, avant 5) : émetteur 1 = `MET_FX_GoldDust.png` (inchangé), `LightEmission` 1 (au lieu de 0,8), `SpreadAngle` (40 ; 40) (gerbe plus large) ; émetteur 2 = éclats `MET_FX_FrostSparkle.png` (lot Commun) teintés #FFD27A, `Size` 0 → 0,5 → 0, `Lifetime` 0,4 à 0,7 s, `LightEmission` 1 ; moitié du taux chacun.
- `PartyLanterns` (Épique, 2/2/2/3/0/0 = 9, avant 6) : émetteur 1 = `MET_FX_PaperLantern.png` (inchangé), `Size` 1,6 → 2,0 (lanternes plus grandes), `LightEmission` 1 (halo plus fort) ; émetteur 2 = étincelles `MET_FX_FireworkSpark.png` teintées #FFB65C qui montent avec les lanternes (`Speed` 4 à 6, `Lifetime` 1 à 1,5 s, `Size` 0,25 → 0) ; moitié du taux chacun.
Aucune image nouvelle : `MET_FX_SnowPuff.png`, `MET_FX_FrostSparkle.png` et `MET_FX_FireworkSpark.png` sont celles du lot Commun (à envoyer avec lui).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Catalog`) :
   - `FinishImport { name = "MET_Decor_Deckchair_Plaid_V2", folder = "Catalog", x = 2.52, y = 3.07, z = 4.24, parts = 7 }`
   - `FinishImport { name = "MET_Facade_CafeAlpine_L1_V2", folder = "Catalog", x = 21.78, y = 16.51, z = 14.32, parts = 7 }`
   - `FinishImport { name = "MET_Facade_CafeAlpine_L2_V2", folder = "Catalog", x = 24.72, y = 15.85, z = 15.94, parts = 7 }`
   - `FinishImport { name = "MET_Facade_GroomerHangar_V2", folder = "Catalog", x = 20, y = 20, z = 28.07, parts = 6 }`
   - `FinishImport { name = "MET_Acc_HatFur_V2", folder = "Catalog", x = 1.72, y = 1.78, z = 2.35, parts = 6 }`
   - `FinishImport { name = "MET_Sign_PisteIron_Frame_V2", folder = "Catalog", x = 4.24, y = 8.01, z = 0.88, parts = 3 }`
   - `FinishImport { name = "MET_Decor_ArchGarland_V2", folder = "Catalog", x = 27.28, y = 14.3, z = 3.61, parts = 4 }`
   - `FinishImport { name = "MET_Decor_PlanterGarland_A", folder = "Catalog", x = 6.34, y = 3.72, z = 3.43, parts = 4 }`
   - `FinishImport { name = "MET_Decor_BannerTrim_A", folder = "Catalog", x = 5.4, y = 14.18, z = 1.6, parts = 6 }`
   - `FinishImport { name = "MET_Skis_Glacier_Kit", folder = "Catalog", x = 1.34, y = 0.64, z = 5.22, parts = 3 }`
   - `FinishImport { name = "MET_Skis_Carbon_Kit", folder = "Catalog", x = 1.3, y = 0.72, z = 5.3, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_catalog_prestige_v2_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `PlaidRed`, `PlaidGreen`, `FurHat`, `LeatherDark`, `Brass`, `Curtain`, `IceLight`, `Leather`, `Gold`, `GoldLight`, `Fresco`, `Loden`, `Feather`, `Horn` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse à faire à l'import, DEC-025).
- Remplacement des V1 : après le « oui » du créateur, par le Studio Director (import) et le Lead (code qui pointe sur la V2) ; les V1 restent rangées pour revenir en arrière.
- `HatFur_V2` : le repère `HatAttachment` n'est plus à la même hauteur dans le modèle (chapka remontée de 0,55 stud pour garder la queue au-dessus du sol) ; la pose se fait toujours par l'Attachment, rien à changer dans le code.
- Teintes Neon et transparence de la glace (`Ice` 0,3) à vérifier en qualité basse dans Studio.
