# Import — Café du village (`MET_Village_Cafe`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Cafe`, café, terrasse, parasols, 28 × 22 studs, 4 500 triangles) et §3.1 plaque 5 (« Terrasse et parasols, enseigne « Café », deux clients s'attablent »). Position `V_Cafe` (20 ; −180), cran 6. Inspiration : planche 77 ; aucun texte, aucune marque.

Contenu : rez enduit blanc cassé sur soubassement de pierre (pour le distinguer des boutiques en pierre), étage en madriers, toit à 38° pignon sur rue, deux grandes vitrines et porte vitrée, enseigne vierge, lanternes, terrasse de bois sur plots avec jardinières enneigées et petits sapins, deux tables rondes à parasol rouge et crème (8 chaises), guirlande guinguette sur deux mâts, cheminée, bois de chauffage.

## Fichiers

- Script : `tools/blender/model_village_cafe.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_cafe.py -- . [--no-render]`
- Source : `assets/blender/village/cafe.blend`
- Export : `assets/models/village/cafe.fbx` (180 Ko) → `MET_Village_Cafe`
- Image de contrôle : `assets/models/village/cafe_sheet.png`
- Finition Studio : `tools/blender/finish_village_cafe_studio.luau` (généré, non exécuté)

## `MET_Village_Cafe`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3908** (budget 4500) |
| MeshParts | 19 |
| Size dans Studio (X × Y × Z) | **28,00 × 24,00 × 22,11 studs** (7,84 × 6,72 × 6,19 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Cafe_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Cafe_Bark` | 140 | Wood | #4A3222 | — |
| `MET_Village_Cafe_Concrete` | 208 | Concrete | #9A9A96 | — |
| `MET_Village_Cafe_Fabric` | 24 | Fabric | #C8282E | — |
| `MET_Village_Cafe_FabricCream` | 24 | Fabric | #EDE3CF | — |
| `MET_Village_Cafe_Fir` | 84 | Grass | #1F3B2D | — |
| `MET_Village_Cafe_Garland_Light` | 300 | Neon | #FFB65C | — |
| `MET_Village_Cafe_Glass` | 120 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Cafe_Iron` | 892 | Metal | #2A2D33 | — |
| `MET_Village_Cafe_Light` | 24 | Neon | #FFB65C | — |
| `MET_Village_Cafe_Plaster` | 12 | Plaster | #ECE6DA | — |
| `MET_Village_Cafe_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Village_Cafe_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Cafe_Snow` | 564 | Snow | #F4F7FB | — |
| `MET_Village_Cafe_SnowShade` | 152 | Snow | #C9D6EA | — |
| `MET_Village_Cafe_Stone` | 72 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Cafe_Timber` | 416 | Wood | #4A3020 | — |
| `MET_Village_Cafe_WoodDark` | 316 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Cafe_WoodLight` | 420 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- `MET_Village_Cafe_Sign_WoodLight` : panneau vierge (6,4 × 1,3 studs) au-dessus de la porte, face vers −Z ; SurfaceGui « Café » posé par le jeu (`Face = Front`).
- `MET_Village_Cafe_Garland_Light` : 25 ampoules de la guirlande (Neon #FFB65C), une seule pièce : l'allumer ou l'éteindre d'un coup ; `Lights_3` au-dessus de la terrasse pour la PointLight.
- `Seat_1` à `Seat_8` : assises des chaises (2 tables × 4), tournées vers la table : les deux clients de l'effet d'achat s'y attablent. `Steam` : au-dessus de la table de gauche (vapeur des boissons).
- Vitres `_Glass` allumées (#FFB65C) : le café sort de la neige déjà ouvert, pas d'état endormi.
- `Smoke_1` cheminée ; `Lights_1` et `Lights_2` lanternes de part et d'autre de la porte ; `Door` devant la porte, sur la terrasse.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 8,90 ; -2,05) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-2,60 ; 4,50 ; -2,65) | — |
| `Lights_2` | (2,60 ; 4,50 ; -2,65) | — |
| `Seat_1` | (-7,22 ; 2,35 ; -7,78) | LookVector (-1 ; 0 ; 1) |
| `Seat_2` | (-9,98 ; 2,35 ; -7,78) | LookVector (1 ; 0 ; 1) |
| `Seat_3` | (-9,98 ; 2,35 ; -5,02) | LookVector (1 ; 0 ; -1) |
| `Seat_4` | (-7,22 ; 2,35 ; -5,02) | LookVector (-1 ; 0 ; -1) |
| `Seat_5` | (9,98 ; 2,35 ; -7,78) | LookVector (-1 ; 0 ; 1) |
| `Seat_6` | (7,22 ; 2,35 ; -7,78) | LookVector (1 ; 0 ; 1) |
| `Seat_7` | (7,22 ; 2,35 ; -5,02) | LookVector (1 ; 0 ; -1) |
| `Seat_8` | (9,98 ; 2,35 ; -5,02) | LookVector (-1 ; 0 ; -1) |
| `Steam` | (-8,60 ; 3,40 ; -6,40) | — |
| `Lights_3` | (0,00 ; 7,10 ; -9,20) | — |
| `Smoke_1` | (-5,00 ; 22,00 ; 5,50) | — |
| `Door` | (0,00 ; 0,60 ; -3,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 11 Parts invisibles (PlanterL, DeckEndL, PlanterR, DeckEndR, Table_1, Table_2, MastL, MastR, Body, Deck, Firewood) ; aucune MeshPart ne collisionne.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Cafe", folder = "Village", x = 28, y = 24, z = 22.11, parts = 19 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_cafe_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Couleurs plates hors `_WoodDark`, `_WoodLight`, `_Stone` (l'enduit utilise la matière Roblox Plaster) ; occlusion ambiante non cuite.
- Pas d'intérieur : les vitrines sont des vitres chaudes opaques.
- Parasols ouverts sans neige (terrasse au soleil) ; la neige ne tient que sur la jardinière et les toits.
