# Import — Hôtel (`MET_Hotel_1`, `_2`, `_3`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/CONTENU_V1.md` §3.5 (hôtel, 3 plaques : « Fondations et rez » : rez en pierre, échafaudage, grue ; « Étages et balcons » : deux étages en bois, balcons ; « Toit, enseigne, 1re nuit » : toit enneigé, enseigne « Hôtel », fenêtres allumées le soir, valises devant la porte) et §4 (lot V1-0). Emplacements `Hotel_A` (−100 ; −100) et `Hotel_B` (125 ; −98), cran 0, emprise **64 × 44 studs** (`Config/ValleyTemplate`). Bâtiment fini = palier 3 de la planche 71 (avec la terrasse à parasols de la planche 11) ; les étapes sont un chantier, comme l'école, pas les paliers « blocs » de la planche. Aucun texte, aucune marque (ni « ALPIKA », ni étoiles : les flocons du Guide sont sur la plaque d'entrée de la station).

Les trois étapes partagent la boîte `_Anchor` (64 × 66 × 44 studs ; 66 = pointe de la grue) : même `FinishImport`, même pivot ; elles s'empilent sans rien remplacer (étages sur le bandeau à 13-14, toit sur la sablière à 35,4). Planche : les trois états sous le même angle (étapes 1 et 2 avec les échafaudages et les tas du grand chalet aux repères, étape 3 sans), la vue de la caméra de construction (55°) et l'arrière ; silhouette rouge = avatar de 5 studs devant la plaque.

## Fichiers

- Script : `tools/blender/model_v1_hotel.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_v1_hotel.py -- . [--no-render]`
- Source : `assets/blender/v1/hotel.blend`
- Export : `assets/models/v1/hotel_1.fbx` (164 Ko) → `MET_Hotel_1`
- Export : `assets/models/v1/hotel_2.fbx` (134 Ko) → `MET_Hotel_2`
- Export : `assets/models/v1/hotel_3.fbx` (231 Ko) → `MET_Hotel_3`
- Image de contrôle : `assets/models/v1/hotel_sheet.png`
- Finition Studio : `tools/blender/finish_v1_hotel_studio.luau` (généré, non exécuté)

## `MET_Hotel_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **4332** (budget 6500) |
| MeshParts | 17 |
| Size dans Studio (X × Y × Z) | **64,00 × 66,00 × 44,00 studs** (17,92 × 18,48 × 12,32 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Hotel_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Hotel_1_Concrete` | 88 | Concrete | #9A9A96 | — |
| `MET_Hotel_1_Glass` | 168 | SmoothPlastic | #FFB65C | — |
| `MET_Hotel_1_Iron` | 252 | Metal | #2A2D33 | — |
| `MET_Hotel_1_Light` | 24 | Neon | #FFB65C | — |
| `MET_Hotel_1_Snow` | 232 | Snow | #F4F7FB | — |
| `MET_Hotel_1_SnowShade` | 80 | Snow | #C9D6EA | — |
| `MET_Hotel_1_Stone` | 260 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Hotel_1_Timber` | 204 | Wood | #4A3020 | — |
| `MET_Hotel_1_WoodDark` | 192 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Hotel_1_WoodLight` | 444 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Hotel_1_Worksite_Concrete` | 256 | Concrete | #9A9A96 | — |
| `MET_Hotel_1_Worksite_GlassDark` | 12 | Glass | #2B3A4F | — |
| `MET_Hotel_1_Worksite_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_Hotel_1_Worksite_Steel` | 84 | Metal | #8E959C | — |
| `MET_Hotel_1_Worksite_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Hotel_1_Worksite_Yellow` | 1932 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Socle de béton, **rez de pierre** 44 × 26 studs (texture `rustic_stone_wall_02`) haut de 13 studs, **piliers de pierre** aux 4 angles (4,4 studs, saillie 0,8), porte double de 8 studs sous linteau de pierre, 4 grandes fenêtres en façade, fenêtres à volets ouverts sur les côtés et l'arrière ; perron de pierre et marche (x ± 6,5, jusqu'à y = 13,9 : la plaque reste libre).
- Bandeau du plancher du 1er à 13-14 studs, plancher enneigé, **abouts de solives et consoles** des balcons du 1er déjà posés (le chantier se lit depuis la caméra de construction).
- **Grue à tour** jaune (pièces `MET_Hotel_1_Worksite_*`) à l'arrière droit : lest de béton, mât en treillis de 2,4 studs, cabine, flèche de 47 studs vers −X à 58 studs, contre-flèche et contrepoids, pointe et tirants, chariot, crochet (`CraneHook`) et charge de poutres. Reste à l'étape 2, **cachée par le code à l'étape 3** avec les échafaudages et les tas.
- Lanternes de chantier `Lights_1`, `Lights_2` sur les piliers avant ; `Door` devant les marches.
- **Échafaudages et tas (aucun nouveau modèle)** : `Scaffold_1`, `_2` contre le côté gauche, `Scaffold_3`, `_4` contre l'arrière (= `MET_SummitChalet_Scaffold_A`, LookVector vers le mur ; l'arrière s'arrête à −21,94 studs, dans l'emprise) ; `Pile_1` = `MET_SummitChalet_Piles_A`, `Pile_2` = `_Piles_B` aux coins avant, hors de la plaque. Gardés à l'étape 2, retirés à l'étape 3.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_1` | (-20,60 ; 7,68 ; -9,90) | — |
| `Lights_2` | (20,60 ; 7,68 ; -9,90) | — |
| `Scaffold_1` | (-24,92 ; 0,00 ; 11,00) | LookVector (1 ; 0 ; 0) |
| `Scaffold_2` | (-24,92 ; 0,00 ; 3,00) | LookVector (1 ; 0 ; 0) |
| `Scaffold_3` | (-8,00 ; 0,00 ; 20,12) | LookVector (0 ; 0 ; -1) |
| `Scaffold_4` | (4,00 ; 0,00 ; 20,12) | LookVector (0 ; 0 ; -1) |
| `Pile_1` | (-24,00 ; 0,00 ; -15,50) | LookVector (0 ; 0 ; -1) |
| `Pile_2` | (24,00 ; 0,00 ; -15,50) | LookVector (0 ; 0 ; -1) |
| `Door` | (0,00 ; 0,00 ; -14,80) | LookVector (0 ; 0 ; -1) |
| `CraneHook` | (-4,00 ; 25,60 ; 16,50) | — |

Collisions : dossier `Colliders`, 5 Parts invisibles (CraneBase, CraneMast, Ground, Porch, Step) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Hotel_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **4812** (budget 8000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **64,00 × 66,00 × 44,00 studs** (17,92 × 18,48 × 12,32 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Hotel_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Hotel_2_Concrete` | 176 | Concrete | #9A9A96 | — |
| `MET_Hotel_2_Glass` | 360 | SmoothPlastic | #FFB65C | — |
| `MET_Hotel_2_Snow` | 536 | Snow | #F4F7FB | — |
| `MET_Hotel_2_Stone` | 48 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Hotel_2_Timber` | 708 | Wood | #4A3020 | — |
| `MET_Hotel_2_WoodDark` | 492 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Hotel_2_WoodLight` | 2484 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Deux étages de madriers** (texture `wood_plank_wall`) de 11 et 10,4 studs sur le rez de l'étape 1, bandeau entre étages, sablière à 35,4 ; **piliers de pierre** prolongés jusqu'à la sablière, chapeautés.
- **Balcons** à balustres découpés (planche 71) : 1er étage en deux parties (x de −17,4 à −7,4 et de 7,4 à 17,4, sur les solives de l'étape 1 : le porche de l'étape 3 prend le milieu), 2e étage sur toute la largeur entre les piliers, sur consoles ; porte-fenêtres derrière, fenêtres à volets sur les côtés et l'arrière.
- Plancher des combles enneigé et **charpente apparente** (5 fermes, faîtage, pannes), cachée sous le toit de l'étape 3. `Lights_3`, `Lights_4` : lumière derrière les porte-fenêtres.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_3` | (0,00 ; 18,00 ; -6,00) | — |
| `Lights_4` | (0,00 ; 29,00 ; -6,00) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (Balcony1_1, Balcony1_2, Balcony2_1, Floors) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## `MET_Hotel_3`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **5934** (budget 9000) |
| MeshParts | 19 |
| Size dans Studio (X × Y × Z) | **64,00 × 66,00 × 44,00 studs** (17,92 × 18,48 × 12,32 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Hotel_3_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Hotel_3_Concrete` | 160 | Concrete | #9A9A96 | — |
| `MET_Hotel_3_Downlights_Light` | 240 | Neon | #FFB65C | — |
| `MET_Hotel_3_Fabric` | 24 | Fabric | #C8282E | — |
| `MET_Hotel_3_FabricCream` | 24 | Fabric | #EDE3CF | — |
| `MET_Hotel_3_Fir` | 784 | Grass | #1F3B2D | — |
| `MET_Hotel_3_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Hotel_3_Iron` | 818 | Metal | #2A2D33 | — |
| `MET_Hotel_3_Leather` | 112 | Leather | #3B2A20 | — |
| `MET_Hotel_3_Light` | 60 | Neon | #FFB65C | — |
| `MET_Hotel_3_Roof` | 176 | Slate | #3B3F46 | — |
| `MET_Hotel_3_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Hotel_3_Snow` | 1276 | Snow | #F4F7FB | — |
| `MET_Hotel_3_SnowShade` | 356 | Snow | #C9D6EA | — |
| `MET_Hotel_3_Stone` | 112 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Hotel_3_Timber` | 556 | Wood | #4A3020 | — |
| `MET_Hotel_3_WoodDark` | 360 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Hotel_3_WoodLight` | 744 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Hotel_3_WoolNavy` | 44 | Fabric | #2B3A55 | — |

Pièces nommées pour le code :
- **Grand toit à 32°** (pignon vers la façade, débord de 2 studs), neige épaisse, rives moulurées, glaçons ; **2 cheminées** de pierre (`Smoke_1`, `Smoke_2`).
- Pignon habillé : abouts de pannes, aisseliers, 3 fenêtres, **balcon des combles** à balustres ; **jardinières de sapin** sur tous les balcons ; petites lumières sous les balcons `MET_Hotel_3_Downlights_Light` (une pièce : allumage d'un coup, `Lights_5`).
- **Porche à pignon** sur piliers de pierre et poteaux de bois (aisseliers, poinçon, glaçons), lanternes `Lights_6`, `Lights_7` de chaque côté de la porte et `Lights_8`, `Lights_9` sur les piliers.
- **Enseigne vierge** `MET_Hotel_3_Sign_WoodLight` (3,6 × 4 studs, face vers −Z) pendue à une potence de fer devant le pilier avant droit, à hauteur du 1er étage (planche 71) : repère `Sign`, SurfaceGui « Hôtel » posé par le jeu ; lanterne `Lights_10`.
- **Valises devant la porte** (2 valises, un sac de voyage, sur le perron) ; 4 sapins en bac ; **terrasse à parasols** sur le côté droit (planche 11) : platelage, garde-corps enneigé, 2 tables de bistrot à 3 chaises, parasols rouge et crème (`Seat_1`, `Seat_2`).
- Repères `Guest_1`, `Guest_2` : clients qui arrivent (PNJ posés par le code, budget D3). Toutes les vitres des 3 étapes sont **éteintes** par défaut (attribut `GlowColor`) : le code les allume le soir une fois l'hôtel ouvert.
- À cette étape le code retire les 4 échafaudages et les 2 tas, et cache la grue (`MET_Hotel_1_Worksite_*`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (-11,00 ; 47,87 ; 6,00) | — |
| `Smoke_2` | (12,00 ; 46,85 ; 13,00) | — |
| `Lights_5` | (0,00 ; 23,80 ; -9,60) | — |
| `Lights_6` | (-3,90 ; 5,78 ; -9,05) | — |
| `Lights_7` | (3,90 ; 5,78 ; -9,05) | — |
| `Lights_8` | (-5,60 ; 4,35 ; -11,70) | — |
| `Lights_9` | (5,60 ; 4,35 ; -11,70) | — |
| `Sign` | (20,60 ; 19,10 ; -11,31) | LookVector (0 ; 0 ; -1) |
| `Lights_10` | (18,00 ; 18,10 ; -9,85) | — |
| `Seat_1` | (27,60 ; 2,35 ; -6,75) | LookVector (-0 ; 0 ; 1) |
| `Seat_2` | (25,91 ; 2,35 ; -3,83) | LookVector (1 ; 0 ; -0) |
| `Guest_1` | (-2,20 ; 0,00 ; -15,30) | LookVector (0 ; 0 ; 1) |
| `Guest_2` | (2,40 ; 0,00 ; -15,80) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 16 Parts invisibles (AtticBalcony, PorchPostL, PorchPostR, PorchRoof, Luggage, Planter_5, Planter_6, Planter_7, Planter_8, TerraceRail_9, TerraceRail_10, TerraceRail_11, Terrace, Table_1, Table_2, Roof) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 3.

## Emplacement `Hotel_A` et terrain des débutants

- `Hotel_A` est au cran 0 (façade vers −Z) : l'arrière du modèle est du côté du terrain des débutants (rectangle x −150 à −110, z −86 à −26 m). **Rien ne dépasse l'arrière de l'emprise** (y = −22 studs Blender = +22 studs Roblox = 8,8 m du centre) : bord arrière à z = −91,2 m, soit **5,2 m de marge** avec le terrain (consigne : 5 m). Les échafaudages arrière s'arrêtent à 21,94 studs ; la grue et la terrasse sont dans l'emprise (x ≤ 31,6).

## Échafaudage de l'hôtel : réutilisation, pas de nouveau modèle

- Mêmes modules que l'école : `MET_SummitChalet_Scaffold_A` (asset 80619292838672), `MET_SummitChalet_Piles_A` (117276744028781) et `_Piles_B` (117778312502310). **Aucun envoi Open Cloud de plus.** Pour chaque copie : `module:PivotTo(markers.<nom>.WorldCFrame)`.
- La grue fait partie de `MET_Hotel_1` (pièces `Worksite`, cachées par le code à l'étape 3) : un seul envoi.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Hotel`) :
   - `FinishImport { name = "MET_Hotel_1", folder = "Hotel", x = 64, y = 66, z = 44, parts = 17 }`
   - `FinishImport { name = "MET_Hotel_2", folder = "Hotel", x = 64, y = 66, z = 44, parts = 8 }`
   - `FinishImport { name = "MET_Hotel_3", folder = "Hotel", x = 64, y = 66, z = 44, parts = 19 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_v1_hotel_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` ; occlusion ambiante non cuite.
- Pas d'intérieur : l'hôtel ne se visite pas ; la vie vient des vitres (éteintes le jour, allumées le soir par le code), des lanternes et des PNJ aux repères.
- La grue est statique (pas de rotation) ; le code peut faire tourner la flèche autour du mât s'il le veut (pièces à séparer dans ce cas : demander à l'Art).
