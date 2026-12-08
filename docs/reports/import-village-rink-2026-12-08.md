# Import — Patinoire du village (`MET_Village_Rink_1`, `_2`) — 2026-12-08

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : `docs/design/VILLAGE.md` §9 (`MET_Village_Rink_1` glace et bordures 2 500 triangles, `MET_Village_Rink_2` chalet des patins et guirlandes 3 500 triangles, emprise 72 × 48) et §3.1 plaques 9 (« La glace se forme en un balayage, deux patineurs entrent ») et 21 (« Chalet des patins, guirlandes au-dessus de la glace, plus de patineurs »). Positions `V_Rink_A` (−95 ; −215) cran 18 / `V_Rink_B` (95 ; −215) cran 6.

Les deux étapes partagent la boîte `_Anchor` (72 × 14 × 48 studs) : même `FinishImport`, même pivot. La planche montre les deux états sous le même angle, puis le chalet.

## Fichiers

- Script : `tools/blender/model_village_rink.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_village_rink.py -- . [--no-render]`
- Source : `assets/blender/village/rink.blend`
- Export : `assets/models/village/rink_1.fbx` (60 Ko) → `MET_Village_Rink_1`
- Export : `assets/models/village/rink_2.fbx` (155 Ko) → `MET_Village_Rink_2`
- Image de contrôle : `assets/models/village/rink_sheet.png`
- Finition Studio : `tools/blender/finish_village_rink_studio.luau` (généré, non exécuté)

## `MET_Village_Rink_1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **926** (budget 2500) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **72,00 × 14,00 × 48,00 studs** (20,16 × 3,92 × 13,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Rink_1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Rink_1_Ice` | 130 | Ice | #B4D7EC | — |
| `MET_Village_Rink_1_PisteBlue` | 84 | SmoothPlastic | #2F6FD6 | — |
| `MET_Village_Rink_1_Red` | 12 | SmoothPlastic | #C8282E | — |
| `MET_Village_Rink_1_SnowShade` | 140 | Snow | #C9D6EA | — |
| `MET_Village_Rink_1_Timber` | 348 | Wood | #4A3020 | — |
| `MET_Village_Rink_1_WoodLight` | 204 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Glace `MET_Village_Rink_1_Ice` (clé `Ice`, posée par la finition) : 46 × 38 studs, angles arrondis, 0,25 stud d'épaisseur ; lignes peintes et rond central. « La glace se forme en un balayage » : le code peut faire passer la pièce de Transparency 1 à 0 d'un bout à l'autre (ou la faire glisser).
- **Collision `Ice`** : Part invisible de 0,25 stud. Pour que les patineurs glissent, le Lead peut lui donner `Material = Ice` (frottement faible) : la finition crée une Part simple, matière Plastic par défaut.
- `Skate_1` à `Skate_4` : points de départ des patineurs sur la glace ; `Entry` : ouverture des bordures face au chalet ; `Center` : rond central.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Skate_1` | (0,00 ; 0,25 ; 8,00) | LookVector (1 ; 0 ; 0) |
| `Skate_2` | (20,00 ; 0,25 ; -8,00) | LookVector (-1 ; 0 ; 0) |
| `Skate_3` | (14,00 ; 0,25 ; 10,00) | LookVector (1 ; 0 ; 0) |
| `Skate_4` | (4,00 ; 0,25 ; -9,00) | LookVector (-1 ; 0 ; 0) |
| `Entry` | (-14,50 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Center` | (10,00 ; 0,25 ; 0,00) | — |

Collisions : dossier `Colliders`, 12 Parts invisibles (Bench_S, Bench_N, Ice, BoardS, BoardN, BoardE, BoardW1, BoardW2, Corner_1, Corner_2, Corner_3, Corner_4) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 1.

## `MET_Village_Rink_2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **3322** (budget 3500) |
| MeshParts | 17 |
| Size dans Studio (X × Y × Z) | **72,00 × 14,13 × 48,00 studs** (20,16 × 3,96 × 13,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Village_Rink_2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Village_Rink_2_Bark` | 140 | Wood | #4A3222 | — |
| `MET_Village_Rink_2_Concrete` | 164 | Concrete | #9A9A96 | — |
| `MET_Village_Rink_2_Garland_Light` | 816 | Neon | #FFB65C | — |
| `MET_Village_Rink_2_Glass` | 36 | SmoothPlastic | #FFB65C | — |
| `MET_Village_Rink_2_Iron` | 1050 | Metal | #2A2D33 | — |
| `MET_Village_Rink_2_Leather` | 72 | Leather | #3B2A20 | — |
| `MET_Village_Rink_2_Light` | 12 | Neon | #FFB65C | — |
| `MET_Village_Rink_2_Roof` | 100 | Slate | #3B3F46 | — |
| `MET_Village_Rink_2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Village_Rink_2_Snow` | 332 | Snow | #F4F7FB | — |
| `MET_Village_Rink_2_SnowShade` | 96 | Snow | #C9D6EA | — |
| `MET_Village_Rink_2_Steel` | 72 | Metal | #8E959C | — |
| `MET_Village_Rink_2_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Village_Rink_2_Timber` | 228 | Wood | #4A3020 | — |
| `MET_Village_Rink_2_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Village_Rink_2_WoodLight` | 84 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chalet des patins (13,5 × 14 studs) à l'ouest de la glace : comptoir de location côté rue (`Counter`), porte côté glace (`Door`), enseigne vierge `MET_Village_Rink_2_Sign_WoodLight` (5,6 × 1 studs, face vers −Z, « Patinoire » posée par le jeu), lanterne `Lights_1`, cheminée `Smoke_1`.
- Guirlandes : `MET_Village_Rink_2_Garland_Light` (une pièce, toutes les ampoules : allumage d'un coup), 8 portées sur 6 mâts de 11 studs ; `Lights_2`, `Lights_3` au-dessus de la glace.
- `Skate_5`, `Skate_6` : deux patineurs de plus (« plus de patineurs », plaque 21).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (-28,35 ; 7,50 ; -5,41) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-24,15 ; 4,40 ; -6,05) | — |
| `Counter` | (-28,35 ; 0,00 ; -7,00) | LookVector (0 ; 0 ; 1) |
| `Door` | (-17,50 ; 0,00 ; -1,00) | LookVector (1 ; 0 ; 0) |
| `Smoke_1` | (-28,55 ; 13,10 ; 6,50) | — |
| `Lights_2` | (10,00 ; 7,50 ; 6,00) | — |
| `Lights_3` | (10,00 ; 7,50 ; -6,00) | — |
| `Skate_5` | (0,00 ; 0,25 ; 6,00) | LookVector (1 ; 0 ; 0) |
| `Skate_6` | (20,00 ; 0,25 ; -6,00) | LookVector (-1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 8 Parts invisibles (Chalet, Firewood, Mast_1, Mast_2, Mast_3, Mast_4, Mast_5, Mast_6) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `Stage` = 2.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Village`) :
   - `FinishImport { name = "MET_Village_Rink_1", folder = "Village", x = 72, y = 14, z = 48, parts = 7 }`
   - `FinishImport { name = "MET_Village_Rink_2", folder = "Village", x = 72, y = 14.13, z = 48, parts = 17 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_village_rink_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio (qualités haute et basse à faire à l'import).
- Glace en couleur plate (matière Roblox Ice, clé `Ice` posée par la finition) ; à vérifier en qualité basse.
- Les guirlandes forment une seule pièce `Light` : pas d'allumage ampoule par ampoule (possible en séparant les portées en groupes si le Lead le demande).
