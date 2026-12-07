# Fiche d'import — Grand chalet, bloc 2 : plancher et charpente (`MET_SummitChalet_02_Frame`)

Lot **GC1** (grand chalet du sommet, DEC-057, `docs/design/GRAND_CHALET.md` §6) · généré le 2026-12-07 par `tools/blender/model_summit_chalet.py`. Fiche commune (repère, textures, collisions, plan des blocs 4 à 11) : [summit_chalet_COMMUN.md](summit_chalet_COMMUN.md).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (chiffres ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/summit_chalet.blend` (fichier unique du chalet), collection `MET_SummitChalet_02_Frame` |
| Export | `assets/models/buildings/summit_chalet_02_frame.fbx` (120 Ko) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- .` |
| Triangles (FBX relu) | **4328** (budget 4500) — OK |
| MeshParts | **4** (plafond 14) — OK |
| Géométrie visible (studs, L X × P × H) | 47,23 × 36,80 × 39,54 (spec §6.2 : 44 × 30 × 40) |
| Position dans le repère du chalet (Roblox, studs) | x -23,61 à 23,61 ; y 3,40 à 42,94 ; z -13,40 à 23,40 |
| Boîte avec le repère `_Anchor` (FBX relu) | 64,00 × 48,00 × 48,00 studs (X × Y × Z Roblox) — identique pour tous les blocs |
| **FinishImport** | `{ name = "MET_SummitChalet_02_Frame", folder = "Buildings", x = 64, y = 48, z = 48, parts = 4 }` : la boîte commune donne à chaque bloc le pivot = origine du chalet (centre de l'emprise 64 × 48, au sol, façade vers −Z) et la même échelle |
| Pose par le code | tous les blocs au **même CFrame** que l'emplacement (`Summit_A` ou `Summit_B`), sans décalage |
| Faces | 246 îlots contrôlés, 0 inversé(s) (vitres à une face exclues) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | Texture (SurfaceAppearance) | Collision |
|---|---|---|---|---|---|
| `MET_SummitChalet_02_Frame_Anchor` | 8 | SmoothPlastic | #F4F7FB | — | non (Parts de collision) |
| `MET_SummitChalet_02_Frame_Stone` | 1152 | Cobblestone | #8C8C88 | `rustic_stone_wall_02` (1,50 m) | non (Parts de collision) |
| `MET_SummitChalet_02_Frame_WoodDark` | 48 | WoodPlanks | #6B4528 | `wood_plank_wall` (2,33 m) | non (Parts de collision) |
| `MET_SummitChalet_02_Frame_WoodLight` | 3120 | Wood | #8A5A34 | `rough_wood` (1,00 m) | non (Parts de collision) |

## Collisions

- Aucune MeshPart ne collisionne (`NO_COLLIDE` dans `apply_palette_studio.luau`). `tools/blender/finish_summit_chalet_studio.luau` crée **12 Parts invisibles** (dossier `Colliders`) calées sur les murs, sols, marches, rampe d'escalier et piliers : passages exacts (porte, escalier), pas de décomposition convexe qui boucherait une ouverture.
- Les fenêtres ont des petits bois : un avatar ne passe pas au travers ; les collisions de murs sont donc pleines.

| Part | Centre (Roblox, studs) | Size (studs) |
|---|---|---|
| WallFrontL | (-12,40 ; 7,50 ; -9,00) | 19,20 × 3,00 × 2,00 |
| WallFrontR | (12,40 ; 7,50 ; -9,00) | 19,20 × 3,00 × 2,00 |
| DoorHead | (0,00 ; 8,65 ; -9,00) | 5,60 × 0,70 × 2,00 |
| WallBack | (0,00 ; 7,50 ; 19,00) | 44,00 × 3,00 × 2,00 |
| WallLeft | (-21,00 ; 7,50 ; 5,00) | 2,00 × 3,00 × 26,00 |
| WallRight | (21,00 ; 7,50 ; 5,00) | 2,00 × 3,00 × 26,00 |
| FloorA | (0,00 ; 9,50 ; 1,75) | 44,00 × 1,00 × 23,50 |
| FloorB | (-9,75 ; 9,50 ; 16,75) | 24,50 × 1,00 × 6,50 |
| FloorC | (21,00 ; 9,50 ; 16,75) | 2,00 × 1,00 × 6,50 |
| FloorD | (11,25 ; 9,50 ; 19,00) | 17,50 × 1,00 × 2,00 |
| PostL | (-13,00 ; 19,30 ; 5,00) | 1,40 × 18,60 × 1,40 |
| PostR | (13,00 ; 19,30 ; 5,00) | 1,40 × 18,60 × 1,40 |

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** : Importer 3D → le `.fbx` ci-dessus (un seul envoi par objet, aucune clé dans les fichiers).
2. Unité du fichier **Mètre** ; « Fusionner les maillages » **décoché** ; pas de rig.
3. `FinishImport` avec les valeurs du tableau, puis (blocs) `tools/blender/finish_summit_chalet_studio.luau` sur le Model rangé.
4. Captures en qualité **haute et basse**, éclairage Realistic ; contrôle d'échelle avec un avatar de 5,6 studs.

## Repères pour le code

- `Plancher du 1er niveau de bois (Roblox, studs)` : dessus à y = 10 ; trémie de l'escalier x de 2,5 à 20, z de 13,5 à 18
