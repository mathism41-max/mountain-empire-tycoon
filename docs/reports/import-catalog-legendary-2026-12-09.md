# Import — Catalogue : objets Légendaires — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Suite du catalogue (agent Art permanent, DEC-088), **12 Légendaires** (DEC-096 : 2 par catégorie), au-dessus du palier Légendaire de la grille de prestige (Art Bible §55, DEC-097 : total 9 à 12, silhouette ≥ 2, or ≥ 4, lumière ou particules ≥ 3). Légendaire = **or, lanterne, silhouette nouvelle, scintillement d'or au repère `Glint`**.
10 modèles (6 habillages posés sur leur base, 1 arche complète, 2 accessoires, 1 module de guirlande), 5 images, 1 vêtement en attente du gabarit.
Planches : `catalog_legendary_sheet.png` (chaque pièce seule, silhouette d'avatar de 5 studs), `catalog_legendary_contexte.png` (chaque habillage sur sa base, arche de base et arche Légendaire côte à côte, drapeau brodé, skis, chapeau et bâton sur un avatar, guirlande) et `catalog_legendary_particules.png`.

## Fichiers

- Script : `tools/blender/model_catalog_legendary.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_catalog_legendary.py -- . [--no-render]`
- Source : `assets/blender/catalog/catalog_legendary.blend`
- Export : `assets/models/catalog/decor_firgoldstar.fbx` (63 Ko) → `MET_Decor_FirGoldStar`
- Export : `assets/models/catalog/decor_lampcrown.fbx` (45 Ko) → `MET_Decor_LampCrown`
- Export : `assets/models/catalog/facade_restochalet.fbx` (85 Ko) → `MET_Facade_RestoChalet`
- Export : `assets/models/catalog/facade_inngoldsign.fbx` (75 Ko) → `MET_Facade_InnGoldSign`
- Export : `assets/models/catalog/acc_guidestaff.fbx` (55 Ko) → `MET_Acc_GuideStaff`
- Export : `assets/models/catalog/acc_hattyrol.fbx` (56 Ko) → `MET_Acc_HatTyrol`
- Export : `assets/models/catalog/skis_gold_kit.fbx` (33 Ko) → `MET_Skis_Gold_Kit`
- Export : `assets/models/catalog/decor_garland_star.fbx` (41 Ko) → `MET_Decor_Garland_Star`
- Export : `assets/models/catalog/landmark_welcomearch_lantern.fbx` (122 Ko) → `MET_Landmark_WelcomeArch_Lantern`
- Export : `assets/models/catalog/decor_flagpole_goldtop.fbx` (34 Ko) → `MET_Decor_FlagPole_GoldTop`
- Image de contrôle : `assets/models/catalog/catalog_legendary_sheet.png`
- Image de contrôle : `assets/models/catalog/catalog_legendary_contexte.png`
- Image de contrôle : `assets/models/catalog/catalog_legendary_particules.png`
- Finition Studio : `tools/blender/finish_catalog_legendary_studio.luau` (généré, non exécuté)

## `MET_Decor_FirGoldStar`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1032** (budget 1400) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **14,41 × 31,17 × 14,62 studs** (4,03 × 8,73 × 4,09 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_FirGoldStar_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_FirGoldStar_Garland_Light` | 300 | Neon | #FFB65C | — |
| `MET_Decor_FirGoldStar_Gold` | 652 | Metal | #E2B03C | — |
| `MET_Decor_FirGoldStar_Star_Gold` | 36 | Metal | #E2B03C | — |
| `MET_Decor_FirGoldStar_Star_GoldLight` | 36 | Neon | #FFD27A | — |

Pièces nommées pour le code :
- Habillage de `MET_Tree_Fir_L` (même pivot : boîte `_Anchor` centrée sur le sapin) : **étoile d'or** à 5 branches au sommet (cœur lumineux `Star_GoldLight`, Neon #FFD27A), ruban d'or en spirale, guirlande d'ampoules chaudes (`Garland_Light`), 16 boules d'or au bord des étages. L'étoile dépasse le sapin de 2,6 studs (nouvelle silhouette).
- Repère `Glint` : centre de l'étoile (scintillement d'or proposé, §55.3). Aucune PointLight, aucune collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 29,82 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_LampCrown`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **754** (budget 1000) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **3,47 × 13,05 × 1,57 studs** (0,97 × 3,65 × 0,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_LampCrown_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_LampCrown_Gold` | 518 | Metal | #E2B03C | — |
| `MET_Decor_LampCrown_Iron` | 204 | Metal | #2A2D33 | — |
| `MET_Decor_LampCrown_Lights_Light` | 24 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- Habillage de `MET_Decor_Lamp_A` (même pivot) : **couronne d'or** à 8 fleurons autour de la lanterne, épi doré, bagues d'or au pied, au milieu et sous la lanterne ; **2 bras d'or à volute** et 2 lanternes latérales (`Lights_Light`, Neon, aucune PointLight) : la silhouette passe de 1 à 3 lanternes.
- Repère `Glint` : lanterne centrale.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 11,11 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Facade_RestoChalet`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1649** (budget 2600) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **40,00 × 27,00 × 32,00 studs** (11,20 × 7,56 × 8,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_RestoChalet_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_RestoChalet_Gold` | 760 | Metal | #E2B03C | — |
| `MET_Facade_RestoChalet_HangSign_Gold` | 306 | Metal | #E2B03C | — |
| `MET_Facade_RestoChalet_HangSign_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_Facade_RestoChalet_HangSign_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Facade_RestoChalet_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_Facade_RestoChalet_Light` | 24 | Neon | #FFB65C | — |
| `MET_Facade_RestoChalet_Roof_Fresco` | 9 | Plaster | #FFFFFF | — |
| `MET_Facade_RestoChalet_Roof_Gold` | 266 | Metal | #E2B03C | — |

Pièces nommées pour le code :
- Habillage de `MET_Village_Resto_1` (même pivot : boîte `_Anchor` centrée sur la base, même hauteur). Groupe `Roof` (caché avec le toit de la base quand le module d'étage est posé, DEC-087) : **fresque peinte** du pignon (`Roof_Fresco`, 4 panneaux autour de la fenêtre, UV dédiées sur 21,2 × 8,43 studs), moulure dorée, soleil d'or en relief (12 rayons), épi de faîtage doré.
- Rez et étage : **cadre doré et cimier à volutes** autour de l'enseigne existante (texte toujours en SurfaceGui), **enseigne en potence** (fer forgé, volutes et soleil d'or, panneau vierge `HangSign_WoodLight` lu le long de la rue, repère `HangSign`), 2 lanternes dorées d'angle (`Lights_G1`, `Lights_G2`).
- Aucune collision : potence au-dessus de 9 studs, lanternes contre le mur. La terrasse de l'étape 2 (stores à 8,5) ne touche ni les lanternes d'angle (x ± 10,35, z ≤ 6,4) ni la potence (z ≥ 10,4).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 20,00 ; -2,30) | — |
| `HangSign` | (-10,60 ; 11,05 ; -4,68) | LookVector (1 ; 0 ; 0) |
| `Lights_G1` | (-10,35 ; 5,75 ; -3,05) | — |
| `Lights_G2` | (10,35 ; 5,75 ; -3,05) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Village_Resto_1".

## `MET_Facade_InnGoldSign`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1502** (budget 1800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **56,00 × 32,00 × 40,00 studs** (15,68 × 8,96 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Facade_InnGoldSign_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Facade_InnGoldSign_Gold` | 888 | Metal | #E2B03C | — |
| `MET_Facade_InnGoldSign_HangSign_Gold` | 306 | Metal | #E2B03C | — |
| `MET_Facade_InnGoldSign_HangSign_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_Facade_InnGoldSign_HangSign_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Facade_InnGoldSign_Iron` | 240 | Metal | #2A2D33 | — |
| `MET_Facade_InnGoldSign_Light` | 24 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- Habillage de `MET_Village_Inn_1` (même pivot) : **enseigne en potence dorée** au coin avant gauche (panneau vierge `HangSign_WoodLight`, repère `HangSign`), **fronton doré** à étoile au-dessus de la double porte, couronnes d'or sur les 2 lanternes de la porte, 2 lanternes dorées aux angles (`Lights_G1`, `Lights_G2`).
- Posé sur l'étape 1 ; les étapes 2 et 3 s'ajoutent au-dessus du rez sans toucher ces pièces (rez seulement, z ≤ 10,4). Aucune collision (potence au-dessus de 6,4 studs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (-20,80 ; 9,00 ; -8,80) | — |
| `HangSign` | (-20,80 ; 7,65 ; -8,80) | LookVector (1 ; 0 ; 0) |
| `Lights_G1` | (-21,10 ; 5,10 ; -7,17) | — |
| `Lights_G2` | (21,10 ; 5,10 ; -7,17) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Village_Inn_1".

## `MET_Acc_GuideStaff`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **430** (budget 900) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **2,79 × 6,33 × 0,96 studs** (0,78 × 1,77 × 0,27 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Acc_GuideStaff_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Acc_GuideStaff_Brass` | 40 | Metal | #B08D57 | — |
| `MET_Acc_GuideStaff_Gold` | 142 | Metal | #E2B03C | — |
| `MET_Acc_GuideStaff_Horn` | 48 | SmoothPlastic | #D8CBB0 | — |
| `MET_Acc_GuideStaff_Iron` | 116 | Metal | #2A2D33 | — |
| `MET_Acc_GuideStaff_Lantern_Light` | 12 | Neon | #FFB65C | — |
| `MET_Acc_GuideStaff_LeatherDark` | 36 | Leather | #3E2C22 | — |
| `MET_Acc_GuideStaff_WoodLight` | 28 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Bâton de guide (pièce rigide de `CoatLoden`, vêtements classiques en attente du gabarit) : frêne, pointe de fer, virole de laiton, poignée de corne recourbée à bague d'or, dragonne de cuir, **4 écussons d'or cloués** (tradition des bâtons de randonnée) et **petite lanterne** pendue à la poignée (`Lantern_Light`, Neon).
- Accessoire au dos : Attachment `BodyBackAttachment` au repère du même nom (orientation neutre) ; bâton penché de 25°, 0,35 stud derrière le repère. `Handle` = `MET_Acc_GuideStaff_WoodLight`, autres pièces soudées.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `BodyBackAttachment` | (0,00 ; 3,40 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Glint` | (-0,29 ; 5,44 ; 0,35) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Acc_HatTyrol`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **680** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **2,81 × 1,56 × 2,25 studs** (0,79 × 0,44 × 0,63 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Acc_HatTyrol_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Acc_HatTyrol_FabricCream` | 44 | Fabric | #EDE3CF | — |
| `MET_Acc_HatTyrol_Feather` | 28 | Fabric | #8C6A44 | — |
| `MET_Acc_HatTyrol_Gold` | 140 | Metal | #E2B03C | — |
| `MET_Acc_HatTyrol_GoldLight` | 20 | Neon | #FFD27A | — |
| `MET_Acc_HatTyrol_Loden` | 408 | Fabric | #3F4A3A | — |
| `MET_Acc_HatTyrol_Red` | 32 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- Chapeau tyrolien (`HatTyrol`) : feutre loden vert à calotte creusée, bord relevé, cordon rouge et filet crème, **edelweiss d'or** à cœur lumineux (`GoldLight`) et broche d'or, **plume de faisan** dressée vers l'arrière (silhouette). Accessoire rigide : `Handle` = `MET_Acc_HatTyrol_Loden` ; Attachment `HatAttachment` (rayon intérieur 0,70 stud, comme le bonnet et la chapka).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HatAttachment` | (0,00 ; 0,55 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Glint` | (-0,74 ; 0,42 ; -0,18) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Skis_Gold_Kit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **440** (budget 700) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,30 × 0,87 × 5,22 studs** (0,36 × 0,24 × 1,46 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Skis_Gold_Kit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Skis_Gold_Kit_Gold` | 376 | Metal | #E2B03C | — |
| `MET_Skis_Gold_Kit_GoldLight` | 56 | Neon | #FFD27A | — |

Pièces nommées pour le code :
- Se pose **au même CFrame** que `MET_Skis_Emile` (même boîte `_Anchor`, `FinishImport` avec `groundOffset = -0.05` comme les skis) : **spatules et talons gainés d'or**, joues et nez de butée dorés, talonnières dorées, médaillon d'or à cœur lumineux (`GoldLight`) devant la fixation, **petite étoile d'or au bout de chaque spatule** (silhouette). Même kit pour `SkisGoldLeaf` (image laque noire et feuille d'or) et `SkisIvoryGold` (image laque ivoire et étoiles d'or) ; bande `Stripe` cachée.
- Même vitesse que les skis offerts (apparence seulement, DEC-087).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint_L` | (-0,45 ; 0,20 ; -1,25) | — |
| `Glint_R` | (0,45 ; 0,20 ; -1,25) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Decor_Garland_Star`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **716** (budget 800) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,24 × 2,64 × 0,24 studs** (2,31 × 0,74 × 0,07 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_Garland_Star_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_Garland_Star_Gold` | 488 | Metal | #E2B03C | — |
| `MET_Decor_Garland_Star_Lights_GoldLight` | 220 | Neon | #FFD27A | — |

Pièces nommées pour le code :
- Module de 8,00 studs entre `Hook_L` et `Hook_R` (posé bout à bout comme `LightsWarm` et `LightsIcicle`) : fil d'or, 7 **étoiles d'or** à cœur lumineux et 4 ampoules dorées (`Lights_GoldLight`, Neon #FFD27A), aucune PointLight.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hook_L` | (-4,00 ; 2,60 ; 0,00) | — |
| `Hook_R` | (4,00 ; 2,60 ; 0,00) | — |
| `Glint` | (0,00 ; 1,55 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Landmark_WelcomeArch_Lantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2876** (budget 4500) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **30,80 × 21,91 × 5,95 studs** (8,62 × 6,13 × 1,67 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Landmark_WelcomeArch_Lantern_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Landmark_WelcomeArch_Lantern_Concrete` | 264 | Concrete | #9A9A96 | — |
| `MET_Landmark_WelcomeArch_Lantern_Garland_Light` | 204 | Neon | #FFB65C | — |
| `MET_Landmark_WelcomeArch_Lantern_Gold` | 1188 | Metal | #E2B03C | — |
| `MET_Landmark_WelcomeArch_Lantern_Iron` | 780 | Metal | #2A2D33 | — |
| `MET_Landmark_WelcomeArch_Lantern_Lanterns_Light` | 24 | Neon | #FFB65C | — |
| `MET_Landmark_WelcomeArch_Lantern_Light` | 48 | Neon | #FFB65C | — |
| `MET_Landmark_WelcomeArch_Lantern_Plaque_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Landmark_WelcomeArch_Lantern_Sign_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Landmark_WelcomeArch_Lantern_Snow` | 132 | Snow | #F4F7FB | — |
| `MET_Landmark_WelcomeArch_Lantern_SnowShade` | 80 | Snow | #C9D6EA | — |
| `MET_Landmark_WelcomeArch_Lantern_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Landmark_WelcomeArch_Lantern_WoodDark` | 88 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- **Remplace** `MET_Landmark_WelcomeArch_A` (base `WelcomeArch`, même emprise ≤ 31 × 6, pivot au sol au centre du passage) d'après la planche 53 : 2 piliers de pierre fruités (`Stone`, socle et chapiteau de pierre claire, filet d'or), poutre de 2 madriers (`WoodDark`), **linteau doré** (filets, cadre, 4 emblèmes sommets-et-soleil, rosaces), **grandes lanternes dorées sur les piliers** (`Lanterns_Light`), 4 lanternes murales, guirlande d'ampoules (`Garland_Light`), plaque d'altitude vierge (`Plaque_WoodDark`, repère `AltitudeSign`).
- Textes du jeu (DEC-050) : panneaux vierges `Sign_WoodLight` des deux faces (repères `Sign`, `SignBack`).
- Passage libre : 21,6 × 12 studs (base : 21,4 × 11,8). Collisions : 2 piliers et la poutre (Parts simples).
- Repères `Glint_1`, `Glint_2` : lanternes des piliers (scintillement d'or proposé, §55.3).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint_1` | (-13,00 ; 18,85 ; 0,00) | — |
| `Glint_2` | (13,00 ; 18,85 ; 0,00) | — |
| `Sign` | (0,00 ; 14,60 ; -1,79) | LookVector (0 ; 0 ; -1) |
| `SignBack` | (0,00 ; 14,60 ; 1,79) | LookVector (0 ; 0 ; 1) |
| `AltitudeSign` | (13,00 ; 10,70 ; -1,82) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (PillarL, PillarR, Beam) ; aucune MeshPart ne collisionne.

## `MET_Decor_FlagPole_GoldTop`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **324** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **6,67 × 23,87 × 1,90 studs** (1,87 × 6,68 × 0,53 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Decor_FlagPole_GoldTop_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Decor_FlagPole_GoldTop_Gold` | 244 | Metal | #E2B03C | — |
| `MET_Decor_FlagPole_GoldTop_Star_Gold` | 36 | Metal | #E2B03C | — |
| `MET_Decor_FlagPole_GoldTop_Star_GoldLight` | 36 | Neon | #FFD27A | — |

Pièces nommées pour le code :
- Se pose au pivot du mât `MET_Decor_FlagPole_A` (même boîte `_Anchor` que la toile `MET_Decor_FlagCloth_A`) : **étoile d'or** à cœur lumineux (`Star_GoldLight`) au-dessus de la pomme du mât (cacher la pièce `_Yellow` du mât), pomme et bagues d'or, cordelette et **2 glands d'or** au coin libre. Avec la toile du lot Commun et l'image `MET_Flag_GoldEmbroidered.png` (cacher `_Fabric` et `_White` du mât, comme les drapeaux Commun).
- Repère `Glint` : étoile du sommet.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Glint` | (0,00 ; 23,17 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Objet du catalogue | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Prestige S/D/L/P/M/Son (§55) |
|---|---|---|---|---|---|
| `MET_Decor_FirGoldStar` | `FirGoldStar` (Légendaire, Decor) : étoile d'or du grand sapin | 14,41 × 31,17 × 14,62 | 1032 / 1400 | 5 | 3/4/3/2/2/0 = 14 |
| `MET_Decor_LampCrown` | `LampCrown` (Légendaire, Decor) : lampadaire couronné à 3 lanternes | 3,47 × 13,05 × 1,57 | 754 / 1000 | 4 | 3/4/3/2/1/0 = 13 |
| `MET_Facade_RestoChalet` | `RestoChalet` (Légendaire, Facade) : restaurant à la fresque et à l'enseigne d'or | 40,00 × 27,00 × 32,00 | 1649 / 2600 | 9 | 3/4/3/2/2/0 = 14 |
| `MET_Facade_InnGoldSign` | `InnGoldSign` (Légendaire, Facade) : auberge à l'enseigne d'or | 56,00 × 32,00 × 40,00 | 1502 / 1800 | 7 | 3/4/3/2/2/0 = 14 |
| `MET_Acc_GuideStaff` | `CoatLoden` (Légendaire, Outfit) : bâton de guide (pièce rigide) | 2,79 × 6,33 × 0,96 | 430 / 900 | 8 | 3/4/3/2/1/0 = 13 |
| `MET_Acc_HatTyrol` | `HatTyrol` (Légendaire, Outfit) : chapeau tyrolien | 2,81 × 1,56 × 2,25 | 680 / 900 | 7 | 3/4/2/2/1/0 = 12 |
| `MET_Skis_Gold_Kit` | `SkisGoldLeaf`, `SkisIvoryGold` (Légendaire, Skis) : kit doré | 1,30 × 0,87 × 5,22 | 440 / 700 | 3 | 3/4/2/2/1/0 = 12 |
| `MET_Decor_Garland_Star` | `LightsGolden` (Légendaire, Effect) : module de guirlande d'étoiles d'or | 8,24 × 2,64 × 0,24 | 716 / 800 | 3 | 2/4/3/2/2/0 = 13 |
| `MET_Landmark_WelcomeArch_Lantern` | `ArchLantern` (Légendaire, Sign) : arche aux lanternes (planche 53) | 30,80 × 21,91 × 5,95 | 2876 / 4500 | 13 | 3/4/3/2/1/0 = 13 |
| `MET_Decor_FlagPole_GoldTop` | `FlagGold` (Légendaire, Sign) : étoile et glands d'or du mât | 6,67 × 23,87 × 1,90 | 324 / 900 | 4 | 2/4/3/2/2/0 = 13 |

Sans modèle : `FireGolden` (image + réglages, prestige 3/2/3/3/2/0 = 13). Les 2 skis partagent le kit doré (une image chacun).

## Bases des habillages

Boîtes des bases relues dans les FBX du dépôt (studs Blender) ; chaque habillage a le même centre en plan et la même hauteur d'`_Anchor` :

| Base | Boîte |
|---|---|
| `assets/models/vegetation/fir_l.fbx` | (-7,21 ; -7,31 ; -0,00) → (7,21 ; 7,31 ; 28,82) |
| `assets/models/decor/lamp.fbx` | (-0,79 ; -0,79 ; -0,00) → (0,79 ; 0,79 ; 12,21) |
| `assets/models/village/resto_1.fbx` | (-20,00 ; -16,00 ; -0,00) → (20,00 ; 16,00 ; 27,00) |
| `assets/models/village/inn_1.fbx` | (-28,00 ; -20,00 ; -0,00) → (28,00 ; 20,00 ; 32,00) |
| `assets/models/landmarks/welcome_arch.fbx` | (-15,54 ; -2,86 ; -0,00) → (15,54 ; 3,04 ; 22,21) |
| `assets/models/decor/flag_pole.fbx` | (-0,85 ; -0,89 ; -0,00) → (5,54 ; 0,89 ; 22,57) |
| `assets/models/skis/skis_emile.fbx` | (-0,65 ; -2,61 ; -0,00) → (0,65 ; 2,61 ; 0,64) |

## Images

Images (**à envoyer**, une fois chacune, type Image ; dessinées par le script, aucune ressource extérieure) :

| Objet | Image | Usage |
|---|---|---|
| `SkisGoldLeaf` | `assets/textures/skis/MET_SkiTop_GoldLeaf.png` | dessus des skis (512 × 128) : laque noire, rinceaux et filets à la feuille d'or, edelweiss |
| `SkisIvoryGold` | `assets/textures/skis/MET_SkiTop_IvoryGold.png` | dessus des skis (512 × 128) : laque ivoire, filets et chaîne d'étoiles d'or |
| `FireGolden` | `assets/textures/fx/MET_FX_GoldWillow.png` | traîne de saule d'or (128 × 128, couleurs dans l'image) : `ParticleEmitter.Texture` du feu de la Fête |
| `FlagGold` | `assets/textures/catalog/MET_Flag_GoldEmbroidered.png` | toile (600 × 400) : velours bordeaux brodé d'or, frange au bord libre ; `ColorMap` de `MET_Decor_FlagCloth_A_FlagCloth` |
| `RestoChalet` | `assets/textures/catalog/MET_Facade_RestoFresco.png` | fresque du pignon (1024 × 416) : `ColorMap` de `MET_Facade_RestoChalet_Roof_Fresco` (UV dédiées) |

**Fresque** : après l'envoi de `MET_Facade_RestoFresco.png`, ajouter à la main une `SurfaceAppearance` (ColorMap = ID reçu) sur `MET_Facade_RestoChalet_Roof_Fresco` (la finition générée ne connaît pas encore l'ID).

## Effets et scintillement

Réglages proposés (Lead ; **mêmes taux et nombre maximal que l'effet gratuit**, budget PS5) :

- `FireGolden` (base `PartyFire`) : émetteur 1 = `MET_FX_GoldWillow.png`, `Orientation` VelocityParallel, `Color` blanc, `LightEmission` 1, `Size` 0,9 → 0,3, `Lifetime` 2,5 à 3,5 s, `Speed` 18 à 24, `Acceleration` (0 ; −9 ; 0), `Drag` 1,4 (retombée en saule) ; émetteur 2 = étincelle de base `MET_FX_FireworkSpark.png` teintée #FFD27A, `Rate` divisé par 2 pour garder le même total.
- **Scintillement `Glint`** (tous les Légendaires posés qui ont le repère) : 1 `ParticleEmitter` sur l'Attachment, `Texture` = `MET_FX_FrostSparkle.png` (lot Commun, aucune nouvelle image), `Color` #FFD27A, `LightEmission` 1, `Size` 0 → 0,7 → 0, `Lifetime` 0,6 à 1 s, `Rate` 1,5, `Speed` 0, `Rotation` aléatoire ; activé par le client seulement à moins de 80 studs de la caméra et en qualité graphique ≥ 4 ; 6 émetteurs actifs au plus (§55.3).
- **Mouvement** (DEC-097 point 5 : à partir de Légendaire ; un seul script client pour tous les objets posés, 10 mises à jour par seconde au plus, arrêt au-delà de 120 studs) : groupe `Star` (sapin, mât) qui **tourne** lentement sur son axe vertical (1 tour en 8 s) ; groupe `HangSign` (restaurant, auberge) qui **se balance** autour du bras (± 4°, 3 s) ; pièces `Light` et `GoldLight` des lanternes qui **vacillent** (Transparency 0 → 0,15, aléatoire) ; cœurs `GoldLight` de la guirlande, du chapeau et des skis qui **respirent** (0 → 0,35, 3 s).
- `SkisGoldLeaf`, `SkisIvoryGold` : image du dessus sur `MET_Skis_Emile_SkiTop`, bande `Stripe` cachée, kit `MET_Skis_Gold_Kit` au CFrame des skis.
- `FlagGold` : toile `MET_Decor_FlagCloth_A` + image ; cacher `_Fabric`, `_White` et `_Yellow` du mât ; sommet `MET_Decor_FlagPole_GoldTop` au pivot du mât.

## Vêtement (non produit)

`CoatLoden` : le **manteau de loden** reste un vêtement classique (Shirt + Pants) à dessiner sur le gabarit officiel (toujours pas fourni) ; la pièce rigide (bâton de guide) est produite. L'objet complet n'atteint son palier qu'avec le manteau.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Catalog`) :
   - `FinishImport { name = "MET_Decor_FirGoldStar", folder = "Catalog", x = 14.41, y = 31.17, z = 14.62, parts = 5 }`
   - `FinishImport { name = "MET_Decor_LampCrown", folder = "Catalog", x = 3.47, y = 13.05, z = 1.57, parts = 4 }`
   - `FinishImport { name = "MET_Facade_RestoChalet", folder = "Catalog", x = 40, y = 27, z = 32, parts = 9 }`
   - `FinishImport { name = "MET_Facade_InnGoldSign", folder = "Catalog", x = 56, y = 32, z = 40, parts = 7 }`
   - `FinishImport { name = "MET_Acc_GuideStaff", folder = "Catalog", x = 2.79, y = 6.33, z = 0.96, parts = 8 }`
   - `FinishImport { name = "MET_Acc_HatTyrol", folder = "Catalog", x = 2.81, y = 1.56, z = 2.25, parts = 7 }`
   - `FinishImport { name = "MET_Skis_Gold_Kit", folder = "Catalog", x = 1.3, y = 0.87, z = 5.22, parts = 3 }`
   - `FinishImport { name = "MET_Decor_Garland_Star", folder = "Catalog", x = 8.24, y = 2.64, z = 0.24, parts = 3 }`
   - `FinishImport { name = "MET_Landmark_WelcomeArch_Lantern", folder = "Catalog", x = 30.8, y = 21.91, z = 5.95, parts = 13 }`
   - `FinishImport { name = "MET_Decor_FlagPole_GoldTop", folder = "Catalog", x = 6.67, y = 23.87, z = 1.9, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_catalog_legendary_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Gold`, `GoldLight`, `Fresco`, `Loden`, `Feather`, `Horn`, `LeatherDark`, `Brass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Identifiants du catalogue : proposition de l'Art, pas encore dans `Config/EconomyShop` (game-economy-designer, Lead).
- Pose par le code (Lead) : chaque habillage au pivot de sa base (`PivotTo(base:GetPivot())`) ; `ArchLantern` remplace le modèle de l'arche (même emprise) ; la fresque est dans le groupe `Roof` (cachée avec le toit de la base sous un module d'étage, DEC-087).
- Scintillement `Glint` : nuance de l'Art Bible §47.3 (« aucune particule permanente ») proposée en §55.3, **à valider** par le créateur (budget PS5 : 1 émetteur par objet, 6 au plus, coupé en qualité basse).
- `CoatLoden` : manteau non produit (gabarit). Teintes et lumière Neon à vérifier en qualité basse dans Studio.
