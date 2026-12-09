# Import — Kit village n° 1 bis : accessoires de rue (ressources CC0) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande du Studio Director (2026-12-09, DEC-083, DEC-085) : ressources CC0 validées par le créateur, premier lot utile pour le village : textures d'enduit et de toit converties pour Roblox, 9 accessoires de rue (tonneau, caisses, seau, boîtes à fromage, luge, charrette, bûches, pile de caisses) recolorés, décimés, exportés. Planche : silhouette d'avatar de 5 studs à côté de chaque accessoire, et nuancier enduit + planches.

Statut honnête : **généré + exporté + FBX relu dans Blender** (exécuté localement). Rien n'est importé, rien n'est vérifié en jeu. Le pack Quaternius n'a **pas** été téléchargé (voir LICENSES.md).

## Fichiers

- Script : `tools/blender/model_kit_village_props.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_village_props.py -- . [--no-render]`
- Source : `assets/blender/kit_village_props/kit_village_props.blend`
- Export : `assets/models/kit_village_props/barrel_a.fbx` (76 Ko) → `MET_Prop_Barrel_A`
- Export : `assets/models/kit_village_props/crate_a.fbx` (49 Ko) → `MET_Prop_Crate_A`
- Export : `assets/models/kit_village_props/crate_b.fbx` (48 Ko) → `MET_Prop_Crate_B`
- Export : `assets/models/kit_village_props/bucket_a.fbx` (41 Ko) → `MET_Prop_Bucket_A`
- Export : `assets/models/kit_village_props/cheese_boxes_a.fbx` (42 Ko) → `MET_Prop_CheeseBoxes_A`
- Export : `assets/models/kit_village_props/sled_a.fbx` (34 Ko) → `MET_Prop_Sled_A`
- Export : `assets/models/kit_village_props/hand_cart_a.fbx` (49 Ko) → `MET_Prop_HandCart_A`
- Export : `assets/models/kit_village_props/log_horse_a.fbx` (45 Ko) → `MET_Prop_LogHorse_A`
- Export : `assets/models/kit_village_props/crate_stack_a.fbx` (163 Ko) → `MET_Prop_CrateStack_A`
- Image de contrôle : `assets/models/kit_village_props/kit_village_props_sheet.png`
- Finition Studio : `tools/blender/finish_kit_village_props_studio.luau` (généré, non exécuté)

## `MET_Prop_Barrel_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **760** (budget 800) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **2,72 × 3,34 × 2,75 studs** (0,76 × 0,94 × 0,77 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_Barrel_A_Scan` | 680 | Wood | #8A5A34 | SurfaceAppearance `met_props_atlas` (1,00 m) |
| `MET_Prop_Barrel_A_Snow` | 80 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Tonneau de chêne cerclé (scan Poly Haven `wine_barrel_01`, CC0), bois rapproché de `WoodLight`, chapeau de neige.

Collisions : dossier `Colliders`, 1 Parts invisibles (Barrel) ; aucune MeshPart ne collisionne.

## `MET_Prop_Crate_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **500** (budget 800) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **2,92 × 1,38 × 1,45 studs** (0,82 × 0,39 × 0,41 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_Crate_A_Scan` | 420 | Wood | #8A5A34 | SurfaceAppearance `met_props_atlas` (1,00 m) |
| `MET_Prop_Crate_A_Snow` | 80 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Caisse de bois (scan Poly Haven `wooden_crate_01`, CC0), neige sur le couvercle.

Collisions : dossier `Colliders`, 1 Parts invisibles (Crate) ; aucune MeshPart ne collisionne.

## `MET_Prop_Crate_B`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **499** (budget 800) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **1,89 × 1,80 × 4,15 studs** (0,53 × 0,50 × 1,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_Crate_B_Scan` | 419 | Wood | #8A5A34 | SurfaceAppearance `met_props_atlas` (1,00 m) |
| `MET_Prop_Crate_B_Snow` | 80 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Caisse de bois (scan Poly Haven `wooden_crate_02`, CC0), neige sur le couvercle.

Collisions : dossier `Colliders`, 1 Parts invisibles (Crate) ; aucune MeshPart ne collisionne.

## `MET_Prop_Bucket_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **300** (budget 600) |
| MeshParts | 1 |
| Size dans Studio (X × Y × Z) | **1,26 × 1,95 × 1,21 studs** (0,35 × 0,55 × 0,34 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_Bucket_A_Scan` | 300 | Wood | #8A5A34 | SurfaceAppearance `met_props_atlas` (1,00 m) |

Pièces nommées pour le code :
- Seau de bois cerclé à anse (scan Poly Haven `wooden_bucket_01`, CC0) : fontaine, écurie, étal.

Collisions : dossier `Colliders`, 1 Parts invisibles (Bucket) ; aucune MeshPart ne collisionne.

## `MET_Prop_CheeseBoxes_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **404** (budget 600) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **1,21 × 0,81 × 0,73 studs** (0,34 × 0,23 × 0,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_CheeseBoxes_A_Scan` | 360 | Wood | #8A5A34 | SurfaceAppearance `met_props_atlas` (1,00 m) |
| `MET_Prop_CheeseBoxes_A_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Trois boîtes à fromage en bois (scan Poly Haven `CheeseBox_01`, CC0) sur une planchette : étal de la fromagerie. Étiquettes du scan neutres (aucune marque lisible).

Collisions : dossier `Colliders`, 1 Parts invisibles (Stack) ; aucune MeshPart ne collisionne.

## `MET_Prop_Sled_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **316** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,57 × 1,54 × 4,11 studs** (0,72 × 0,43 × 1,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_Sled_A_Iron` | 10 | Metal | #2A2D33 | — |
| `MET_Prop_Sled_A_Snow` | 80 | Snow | #F4F7FB | — |
| `MET_Prop_Sled_A_Steel` | 18 | Metal | #8E959C | — |
| `MET_Prop_Sled_A_WoodLight` | 208 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Luge de bois (forme du Holiday Kit de Kenney, CC0) : faces reparties sur `WoodLight`, `Timber`, `Red`, `Iron` selon leur couleur d'origine ; texture `rough_wood` (déjà envoyée) sur le bois.

Collisions : dossier `Colliders`, 1 Parts invisibles (Sled) ; aucune MeshPart ne collisionne.

## `MET_Prop_HandCart_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **756** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **4,65 × 3,55 × 7,12 studs** (1,30 × 0,99 × 1,99 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_HandCart_A_Iron` | 172 | Metal | #2A2D33 | — |
| `MET_Prop_HandCart_A_Snow` | 120 | Snow | #F4F7FB | — |
| `MET_Prop_HandCart_A_Steel` | 112 | Metal | #8E959C | — |
| `MET_Prop_HandCart_A_Timber` | 220 | Wood | #4A3020 | — |
| `MET_Prop_HandCart_A_WoodLight` | 132 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Charrette à bras de montagne : roues pleines cerclées de fer, brancards, ridelles à claire-voie, deux bidons de lait. Modélisée (aucune charrette CC0 légère disponible : le pack Quaternius n'a pas pu être téléchargé, voir LICENSES.md).

Collisions : dossier `Colliders`, 1 Parts invisibles (Cart) ; aucune MeshPart ne collisionne.

## `MET_Prop_LogHorse_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **540** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **6,85 × 3,54 × 4,65 studs** (1,92 × 0,99 × 1,30 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_LogHorse_A_Bark` | 120 | Wood | #4A3222 | — |
| `MET_Prop_LogHorse_A_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Prop_LogHorse_A_Snow` | 80 | Snow | #F4F7FB | — |
| `MET_Prop_LogHorse_A_Timber` | 80 | Wood | #4A3020 | — |
| `MET_Prop_LogHorse_A_WoodLight` | 248 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Rondins sur chevalet en X, billot avec hache plantée, quartiers de bûches au sol, neige sur le dessus. Modélisé (aucun rondin CC0 léger : `dead_tree_trunk` de Poly Haven pèse 100 000 triangles).

Collisions : dossier `Colliders`, 2 Parts invisibles (Horse, Block) ; aucune MeshPart ne collisionne.

## `MET_Prop_CrateStack_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1979** (budget 2000) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **6,93 × 3,32 × 4,10 studs** (1,94 × 0,93 × 1,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Prop_CrateStack_A_Scan` | 1819 | Wood | #8A5A34 | SurfaceAppearance `met_props_atlas` (1,00 m) |
| `MET_Prop_CrateStack_A_Snow` | 160 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Composition du kit (DEC-084) : caisses `wooden_crate_02` et `wooden_crate_01` empilées, tonneau, seau ; une seule MeshPart texturée (même atlas), neige sur le dessus. Exemple de combinaison : d'autres piles se composent dans Studio avec les modèles seuls.

Collisions : dossier `Colliders`, 2 Parts invisibles (Crates, Barrel) ; aucune MeshPart ne collisionne.

## Sources et licences

| Accessoire | Source | Auteur(s) | Licence | Triangles d'origine → livrés |
|---|---|---|---|---|
| `MET_Prop_Barrel_A` | Poly Haven [`wine_barrel_01`](https://polyhaven.com/a/wine_barrel_01) | James Ray Cock | CC0 | 10596 → 760 |
| `MET_Prop_Crate_A` | Poly Haven [`wooden_crate_01`](https://polyhaven.com/a/wooden_crate_01) | James Ray Cock | CC0 | 6576 → 500 |
| `MET_Prop_Crate_B` | Poly Haven [`wooden_crate_02`](https://polyhaven.com/a/wooden_crate_02) | James Ray Cock, Jurita Burger | CC0 | 5176 → 499 |
| `MET_Prop_Bucket_A` | Poly Haven [`wooden_bucket_01`](https://polyhaven.com/a/wooden_bucket_01) | James Ray Cock | CC0 | 5116 → 300 |
| `MET_Prop_CheeseBoxes_A` | Poly Haven [`CheeseBox_01`](https://polyhaven.com/a/CheeseBox_01) | Gabriel Radić | CC0 | 884 → 404 |
| `MET_Prop_Sled_A` | Kenney [Holiday Kit](https://kenney.nl/assets/holiday-kit) (`sled.glb`) | Kenney | CC0 | 236 → 316 |
| `MET_Prop_HandCart_A` | modélisé par le script (aucune ressource CC0 légère) | MET | — | — → 756 |
| `MET_Prop_LogHorse_A` | modélisé par le script (aucune ressource CC0 légère) | MET | — | — → 540 |
| `MET_Prop_CrateStack_A` | Poly Haven [`wooden_crate_02`](https://polyhaven.com/a/wooden_crate_02) + Poly Haven [`wooden_crate_01`](https://polyhaven.com/a/wooden_crate_01) + Poly Haven [`wine_barrel_01`](https://polyhaven.com/a/wine_barrel_01) + Poly Haven [`wooden_bucket_01`](https://polyhaven.com/a/wooden_bucket_01) | James Ray Cock, Jurita Burger ; James Ray Cock ; James Ray Cock ; James Ray Cock | CC0 | 5176 + 6576 + 10596 + 5116 → 1979 |

Licences et tailles réelles des téléchargements : `assets/thirdparty/LICENSES.md`. Marquages effacés des scans (DEC-050) : monogramme de `wooden_crate_02` (38500 px), tampons et nom rouges de `CheeseBox_01` (102914 px) ; aucun texte ni marque ne reste.

## Atlas des scans (SurfaceAppearance)

Une seule SurfaceAppearance partagée par toutes les pièces `_Scan` (5 scans dans un atlas 1024 px, régions 512 × 512 et 512 × 256, marge de 4 px) : **4 images à envoyer une fois** pour tout le lot, puis coller les IDs dans `MAPS.Scan` du script de finition (laissé vide : la finition avertit au lieu de poser une image absente).

| Carte | Fichier | Réglage |
|---|---|---|
| ColorMap | `assets/textures/met/kit_village_props/met_props_atlas_color_1k.png` | sRGB ; teinte rapprochée de `WoodLight` (gain par canal, luminosité gardée) ; **30 % de l'occlusion du scan multipliée dans la couleur** (Roblox n'a pas de carte AO, adaptations-roblox-realisme §2) |
| NormalMap | `assets/textures/met/kit_village_props/met_props_atlas_normal_1k.png` | OpenGL (convention du projet) |
| RoughnessMap | `assets/textures/met/kit_village_props/met_props_atlas_roughness_1k.png` | canal G de l'ARM du scan |
| MetalnessMap | `assets/textures/met/kit_village_props/met_props_atlas_metalness_1k.png` | canal B de l'ARM (cercles de fer du tonneau et du seau, ferrures des caisses) |

Les autres pièces (`_Snow`, `_WoodLight`, `_Timber`, `_Iron`, `_Steel`, `_Bark`, `_Red`) suivent la palette ; `_WoodLight` reçoit `rough_wood` déjà envoyé (aucun nouvel envoi).

## Textures du village (enduit, planches de toit)

Copies prêtes pour Roblox (1024 px, RVB 8 bits, sans alpha), originaux dans `assets/thirdparty/polyhaven/<id>/` :

| Texture | Clé visée | Taille réelle d'une image | Couleur moyenne (scan → copie) | Fichiers | Usage |
|---|---|---|---|---|---|
| `white_stucco_02` | `Plaster` | 1,80 m = 6.4 studs | #AEADAA → #E3DDD3 | `white_stucco_02_diff_1k_met.png`, `white_stucco_02_nor_gl_1k_met.png`, `white_stucco_02_rough_1k_met.png` | crépi des murs `Plaster` (kit village : murs crépis à colombages, pignons crépis) |
| `dark_planks` | `Roof` | 2,00 m = 7.1 studs | #625F54 → #5C4431 | `dark_planks_diff_1k_met.png`, `dark_planks_nor_gl_1k_met.png`, `dark_planks_rough_1k_met.png` | sous-faces et rives des toits (planches à recouvrement), pour les distinguer du bardage `wood_plank_wall` |

**3 envois d'images par texture** (type Image). Branchement dans le kit village (`model_kit_village.py`, table `TEX` de `village_kit.py`) : ajouter `Plaster` → `white_stucco_02` (UV à 1,8 m) et une clé de sous-face de toit → `dark_planks` (UV à 2,0 m, planches le long du faîtage), puis régénérer : prochaine passe du kit, non faite ici.

## Combinaisons proposées

Les accessoires se combinent sans nouveau maillage (DEC-084) : ils partagent l'atlas, se posent au sol (pivot au centre de la boîte, au sol) et se tournent librement.
- **Étal de la fromagerie** : `CheeseBoxes_A` sur `Crate_B` (dessus à 1,66 stud) devant une vitrine `MET_KitV_Wall_*_Shop`.
- **Cour de ferme / bûcher** : `LogHorse_A` + `HandCart_A` (bidons) + `Bucket_A` contre un mur `MET_KitV_Wall_Stone_*`.
- **Livraison de l'auberge** : `CrateStack_A`, ou `Barrel_A` + 2 `Crate_A` tournées de 90° l'une sur l'autre.
- **Fête d'hiver** : `Sled_A` + `Barrel_A` (mange-debout) + guirlande `MET_KitV_*Garland*`.
- Chaque accessoire seul : 1 à 5 MeshParts (Art Bible §23).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitVillageProps`) :
   - `FinishImport { name = "MET_Prop_Barrel_A", folder = "KitVillageProps", x = 2.72, y = 3.34, z = 2.75, parts = 2 }`
   - `FinishImport { name = "MET_Prop_Crate_A", folder = "KitVillageProps", x = 2.92, y = 1.38, z = 1.45, parts = 2 }`
   - `FinishImport { name = "MET_Prop_Crate_B", folder = "KitVillageProps", x = 1.89, y = 1.8, z = 4.15, parts = 2 }`
   - `FinishImport { name = "MET_Prop_Bucket_A", folder = "KitVillageProps", x = 1.26, y = 1.95, z = 1.21, parts = 1 }`
   - `FinishImport { name = "MET_Prop_CheeseBoxes_A", folder = "KitVillageProps", x = 1.21, y = 0.81, z = 0.73, parts = 2 }`
   - `FinishImport { name = "MET_Prop_Sled_A", folder = "KitVillageProps", x = 2.57, y = 1.54, z = 4.11, parts = 4 }`
   - `FinishImport { name = "MET_Prop_HandCart_A", folder = "KitVillageProps", x = 4.65, y = 3.55, z = 7.12, parts = 5 }`
   - `FinishImport { name = "MET_Prop_LogHorse_A", folder = "KitVillageProps", x = 6.85, y = 3.54, z = 4.65, parts = 5 }`
   - `FinishImport { name = "MET_Prop_CrateStack_A", folder = "KitVillageProps", x = 6.93, y = 3.32, z = 4.1, parts = 2 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_village_props_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Scan` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Décimation forte des scans (×10 à ×20) : silhouettes gardées, petits détails (anse du seau, chevalet du tonneau) un peu facettés de près ; la normale du scan garde le relief.
- Atlas : 512 px par scan (256 en hauteur pour le seau et les boîtes à fromage) : assez pour des objets de 0,2 à 1,2 m vus à hauteur d'avatar ; à monter à 1 024 seulement si un gros plan l'exige.
- Les textures `white_stucco_02` et `dark_planks` sont prêtes mais pas encore branchées dans les murs et toits du kit village (passe suivante, accord du Studio Director).
- Charrette et bûches modélisées : le Medieval Village MegaKit de Quaternius aurait pu les fournir, mais son téléchargement passe par itch.io (fenêtre d'achat « prix libre »).

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-086)
Statut : **19 envoyés, 19 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, créateur 12118595570) : 9 modèles (type Model), 4 images d'atlas et 6 images d'enduit et de planches (type Image). Aucun refus, aucune limite de débit.

| Modèle | Asset ID |
|---|---|
| `MET_Prop_Barrel_A` | 126882240937196 |
| `MET_Prop_Crate_A` | 113652605931800 |
| `MET_Prop_Crate_B` | 102044727493170 |
| `MET_Prop_Bucket_A` | 72909811449763 |
| `MET_Prop_CheeseBoxes_A` | 118920155822074 |
| `MET_Prop_Sled_A` | 124166267986425 |
| `MET_Prop_HandCart_A` | 85535021549338 |
| `MET_Prop_LogHorse_A` | 88281345847896 |
| `MET_Prop_CrateStack_A` | 108701746325144 |

| Image | Asset ID |
|---|---|
| `met_props_atlas_color_1k.png` (ColorMap) | 107458899485818 |
| `met_props_atlas_normal_1k.png` (NormalMap) | 82513019672286 |
| `met_props_atlas_roughness_1k.png` (RoughnessMap) | 136070703745149 |
| `met_props_atlas_metalness_1k.png` (MetalnessMap) | 75779707029676 |
| `white_stucco_02_diff_1k_met.png` | 94116632422243 |
| `white_stucco_02_nor_gl_1k_met.png` | 127803601172607 |
| `white_stucco_02_rough_1k_met.png` | 136411240984368 |
| `dark_planks_diff_1k_met.png` | 126337459237118 |
| `dark_planks_nor_gl_1k_met.png` | 140033437282835 |
| `dark_planks_rough_1k_met.png` | 112109682760692 |

IDs de l'atlas collés dans `MAPS.Scan` de `tools/blender/finish_kit_village_props_studio.luau` (seule modification du fichier). Les IDs `white_stucco_02` (clé `Plaster`) et `dark_planks` (sous-faces de toit) ne sont collés dans aucun script : ils attendent la passe de branchement du kit village (voir Limites).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 334). **Pas vérifié en jeu** : aucun code ne place encore ces accessoires (le Lead doit les brancher dans le village). Les images d'enduit et de planches sont envoyées mais posées sur aucun objet.
- Dossier `ReplicatedStorage.MET_Assets.KitVillageProps` créé (il n'existait pas). `insert_asset` des 9 modèles dans `MET_ImportStaging`, puis `FinishImport` vers ce dossier : **9 tailles dans ± 2 %**, **nombre de MeshParts conforme pour les 9**, facteur entre 3,557 et 3,589, aucun quart de tour, lien de package coupé, aucune clé de palette inconnue. Plus grand écart : `Crate_A` 2,94 x 1,38 x 1,44 au lieu de 2,92 x 1,38 x 1,45 (0,7 %) ; autres écarts d'arrondi (`Sled_A` 2,56 x 1,54 x 4,10, `CrateStack_A` 6,94 x 3,32 x 4,11).
- Finition (contenu de `tools/blender/finish_kit_village_props_studio.luau`, collé avec la sélection posée sur les 9 modèles) : sortie `[MET] kit village, accessoires de rue : 9 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **10 SurfaceAppearance** (1 par modèle, 2 pour `CheeseBoxes_A`), **11 Parts de collision invisibles**, 0 repère, 0 pièce cachée. Aucune SurfaceAppearance refusée, aucun avertissement d'IDs vides.
- Contrôle visuel : `docs/reports/import-kit-village-props-studio-2026-12-09.jpg` (copie des 9 accessoires en rang sur un plateau de neige provisoire, caméra côté −Z ; copie supprimée après). Rien à l'envers, atlas des scans visible (bois, cercles de fer, bidons), neige sur les couvercles. Une seule capture (qualité d'édition par défaut), pas de paire haute/basse qualité.
- `MET_ImportStaging` vidé, aucun autre objet du place modifié, pas de Play, pas de publication.
