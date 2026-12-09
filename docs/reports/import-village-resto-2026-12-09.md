# Import — Restaurant du village (`MET_Village_Resto_1`, `_2`) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Resto_1` salle et cuisine 5 000 triangles, `MET_Village_Resto_2` terrasse et cheminée 2 500 triangles, emprise 40 × 32) et §3.1 plaques 13 (« Sortie de neige, cuisine éclairée, fumée ») et 18 (« Terrasse chauffée, braseros, plus de couverts »). Positions `V_Resto_A` (−42 ; −215) cran 18 / `V_Resto_B` (42 ; −210) cran 6. Inspiration : planches 77 et 45 ; aucun texte, aucune marque.

Les deux étapes partagent la boîte `_Anchor` (40 × 27 × 32 studs) : même `FinishImport`, même pivot ; l'étape 2 s'ajoute devant la salle sans rien remplacer. La planche montre les deux états sous le même angle, puis l'arrière (cuisine).

## Fichiers

- Script : `tools/blender/model_village_resto.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_resto.py -- . [--no-render]`
- Source : `assets/blender/village/resto.blend`
- Export : `assets/models/village/resto_1.fbx` (164 Ko) → `MET_Village_Resto_1`
- Export : `assets/models/village/resto_2.fbx` (105 Ko) → `MET_Village_Resto_2`
- Image de contrôle : `assets/models/village/resto_sheet.png`
- Finition Studio : `tools/blender/finish_village_resto_studio.luau` (généré, non exécuté)

## `MET_Village_Resto_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3130** (budget 5000) |
| MeshParts | 24 |
| Size dans Studio (X × Y × Z) | **40,00 × 27,00 × 32,00 studs** (11,20 × 7,56 × 8,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Resto_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Resto_1_Bark` | 140 | Wood | #4A3222 | — |
| `MET_Village_Resto_1_Concrete` | 356 | Concrete | #9A9A96 | — |
| `MET_Village_Resto_1_Glass` | 180 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Resto_1_Iron` | 276 | Metal | #2A2D33 | — |
| `MET_Village_Resto_1_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Resto_1_Plaster` | 22 | Plaster | #ECE6DA | — |
| `MET_Village_Resto_1_Roof_Concrete` | 92 | Concrete | #9A9A96 | — |
| `MET_Village_Resto_1_Roof_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Resto_1_Roof_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Resto_1_Roof_Snow` | 172 | Snow | #F4F7FB | — |
| `MET_Village_Resto_1_Roof_SnowShade` | 144 | Snow | #C9D6EA | — |
| `MET_Village_Resto_1_Roof_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Resto_1_Roof_Timber` | 96 | Wood | #4A3020 | — |
| `MET_Village_Resto_1_Roof_WoodDark` | 8 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Resto_1_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Resto_1_Slate` | 24 | Slate | #3B3F46 | — |
| `MET_Village_Resto_1_Snow` | 300 | Snow | #F4F7FB | — |
| `MET_Village_Resto_1_SnowShade` | 108 | Snow | #C9D6EA | — |
| `MET_Village_Resto_1_Steel` | 62 | Metal | #8E959C | — |
| `MET_Village_Resto_1_Stone` | 120 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Resto_1_Timber` | 456 | Wood | #4A3020 | — |
| `MET_Village_Resto_1_WoodDark` | 132 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Resto_1_WoodLight` | 254 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Salle 24 × 16 studs (rez de pierre, combles en madriers, toit à 38° pignon sur rue) et cuisine en appentis à droite (7 × 11, enduit, toit monopente, hotte d'inox). Vitres `_Glass` allumées (#FFB65C) : « cuisine éclairée » dès la sortie de neige.
- `MET_Village_Resto_1_Sign_WoodLight` : panneau vierge (6,8 × 1,35 studs) au-dessus de la porte, face vers −Z ; SurfaceGui « Restaurant » posé par le jeu.
- `Smoke_1` cheminée de la salle ; `Steam` hotte de la cuisine (vapeur) ; `Lights_1`, `Lights_2` lanternes de la porte, `Lights_3` devant la vitre de la cuisine ; `Door` devant la porte.
- `Pile_1` : pose proposée du tas de rondins `MET_SummitChalet_Piles_B` (déjà importé) sur l'emplacement de la future terrasse, entre les étapes 1 et 2 (chantier visible, DEC-060) ; à retirer à l'étape 2. Ardoise de menu vierge sur chevalet à droite de la terrasse.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `StoreyBase` | (0,00 ; 14,00 ; 6,00) | LookVector (0 ; 0 ; -1) |
| `Smoke_1` | (-6,00 ; 24,20 ; 9,50) | — |
| `Sign` | (0,00 ; 8,90 ; -2,46) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-2,90 ; 4,50 ; -3,05) | — |
| `Lights_2` | (2,90 ; 4,50 ; -3,05) | — |
| `Steam` | (15,00 ; 11,00 ; 9,50) | — |
| `Lights_3` | (15,30 ; 3,60 ; 2,00) | — |
| `Door` | (0,00 ; 0,00 ; -4,20) | LookVector (0 ; 0 ; -1) |
| `Pile_1` | (9,00 ; 0,00 ; -9,50) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 5 Parts invisibles (Hall, Kitchen, Step, Firewood, MenuBoard) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Village_Resto_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2316** (budget 2500) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **40,00 × 27,00 × 32,00 studs** (11,20 × 7,56 × 8,96 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Resto_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Resto_2_Bark` | 60 | Wood | #4A3222 | — |
| `MET_Village_Resto_2_Concrete` | 124 | Concrete | #9A9A96 | — |
| `MET_Village_Resto_2_Fabric` | 144 | Fabric | #C8282E | — |
| `MET_Village_Resto_2_FabricCream` | 144 | Fabric | #EDE3CF | — |
| `MET_Village_Resto_2_Fire_Light` | 32 | Neon | #FFB65C | — |
| `MET_Village_Resto_2_Iron` | 200 | Metal | #2A2D33 | — |
| `MET_Village_Resto_2_Snow` | 236 | Snow | #F4F7FB | — |
| `MET_Village_Resto_2_Stone` | 60 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Resto_2_Timber` | 480 | Wood | #4A3020 | — |
| `MET_Village_Resto_2_White` | 192 | SmoothPlastic | #F2F2EE | — |
| `MET_Village_Resto_2_WoodLight` | 636 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Terrasse de bois 33,8 × 12,6 studs (dessus à 0,6 stud, au niveau du seuil de la porte), garde-corps à planches découpées, marches au centre (`Steps`), passage libre de 5,2 studs jusqu'à la porte.
- 4 tables à bancs (`Seat_1` à `Seat_16`, assises tournées vers la table) et couverts : « plus de couverts ». Deux stores bannes rayés rouge et crème au-dessus des baies.
- Feu : `MET_Village_Resto_2_Fire_Light` (flammes des 2 braseros et foyer de la cheminée, une pièce) ; `Brazier_1`, `Brazier_2` au-dessus des vasques (flamme, PointLight, particules), `Lights_4` devant le foyer, `Smoke_2` en haut de la souche de la cheminée d'extérieur.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-10,80 ; 2,30 ; -4,05) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-7,60 ; 2,30 ; -4,05) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (-10,80 ; 2,30 ; -7,95) | LookVector (0 ; 0 ; 1) |
| `Seat_4` | (-7,60 ; 2,30 ; -7,95) | LookVector (0 ; 0 ; 1) |
| `Seat_5` | (-10,80 ; 2,30 ; -9,45) | LookVector (0 ; 0 ; -1) |
| `Seat_6` | (-7,60 ; 2,30 ; -9,45) | LookVector (0 ; 0 ; -1) |
| `Seat_7` | (-10,80 ; 2,30 ; -13,35) | LookVector (0 ; 0 ; 1) |
| `Seat_8` | (-7,60 ; 2,30 ; -13,35) | LookVector (0 ; 0 ; 1) |
| `Seat_9` | (7,20 ; 2,30 ; -4,05) | LookVector (0 ; 0 ; -1) |
| `Seat_10` | (10,40 ; 2,30 ; -4,05) | LookVector (0 ; 0 ; -1) |
| `Seat_11` | (7,20 ; 2,30 ; -7,95) | LookVector (0 ; 0 ; 1) |
| `Seat_12` | (10,40 ; 2,30 ; -7,95) | LookVector (0 ; 0 ; 1) |
| `Seat_13` | (7,20 ; 2,30 ; -9,45) | LookVector (0 ; 0 ; -1) |
| `Seat_14` | (10,40 ; 2,30 ; -9,45) | LookVector (0 ; 0 ; -1) |
| `Seat_15` | (7,20 ; 2,30 ; -13,35) | LookVector (0 ; 0 ; 1) |
| `Seat_16` | (10,40 ; 2,30 ; -13,35) | LookVector (0 ; 0 ; 1) |
| `Brazier_1` | (-4,60 ; 4,20 ; -8,70) | — |
| `Brazier_2` | (4,60 ; 4,20 ; -8,70) | — |
| `Smoke_2` | (-17,15 ; 15,60 ; -8,50) | — |
| `Lights_4` | (-15,00 ; 1,80 ; -8,50) | — |
| `Steps` | (0,00 ; 0,00 ; -16,20) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 14 Parts invisibles (RailFrontL, RailFrontR, RailRight, RailLeft, RailLeft2, Table_1, Table_2, Table_3, Table_4, Brazier_1, Brazier_2, Fireplace, Chimney, Deck) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## Chantier entre les étapes (DEC-060)

- Pas de nouvel échafaudage : le repère `Pile_1` (étape 1) donne la pose du tas de rondins **déjà importé** `MET_SummitChalet_Piles_B` (asset 117778312502310, 7,83 × 2,77 × 6,00 studs) sur la future terrasse ; le code le pose après l'étape 1 et le retire à l'étape 2. Aucun échafaudage ici, pour rester sous 4 modules d'échafaudage visibles dans le village (ceux de l'auberge).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Resto_1", folder = "Village", x = 40, y = 27, z = 32, parts = 24 }`
   - `FinishImport { name = "MET_Village_Resto_2", folder = "Village", x = 40, y = 27, z = 32, parts = 12 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_resto_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Slate` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (enduit de la cuisine : matière Roblox Plaster) ; occlusion ambiante non cuite.
- Pas d'intérieur : la salle et la cuisine éclairées sont rendues par les vitres chaudes et les PointLight des repères.
- Les flammes sont des pièces Neon fixes : le mouvement vient des particules posées par le code.
