# Fiche d'import — Grand chalet, bloc 1 : fondations en pierre (`MET_SummitChalet_01_Foundation`)

Lot **GC1** (grand chalet du sommet, DEC-057, `docs/design/GRAND_CHALET.md` §6) · généré le 2026-12-07 par `tools/blender/model_summit_chalet.py`. Fiche commune (repère, textures, collisions, plan des blocs 4 à 11) : [summit_chalet_COMMUN.md](summit_chalet_COMMUN.md).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (chiffres ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/summit_chalet.blend` (fichier unique du chalet), collection `MET_SummitChalet_01_Foundation` |
| Export | `assets/models/buildings/summit_chalet_01_foundation.fbx` (79 Ko) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- .` |
| Triangles (FBX relu) | **2468** (budget 2500) — OK |
| MeshParts | **4** (plafond 8) — OK |
| Géométrie visible (studs, L X × P × H) | 47,00 × 36,70 × 6,50 (spec §6.2 : 44 × 36 × 6) |
| Position dans le repère du chalet (Roblox, studs) | x -23,50 à 23,50 ; y -0,00 à 6,50 ; z -15,20 à 21,50 |
| Boîte avec le repère `_Anchor` (FBX relu) | 64,00 × 48,00 × 48,00 studs (X × Y × Z Roblox) — identique pour tous les blocs |
| **FinishImport** | `{ name = "MET_SummitChalet_01_Foundation", folder = "Buildings", x = 64, y = 48, z = 48, parts = 4 }` : la boîte commune donne à chaque bloc le pivot = origine du chalet (centre de l'emprise 64 × 48, au sol, façade vers −Z) et la même échelle |
| Pose par le code | tous les blocs au **même CFrame** que l'emplacement (`Summit_A` ou `Summit_B`), sans décalage |
| Faces | 69 îlots contrôlés, 0 inversé(s) (vitres à une face exclues) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | Texture (SurfaceAppearance) | Collision |
|---|---|---|---|---|---|
| `MET_SummitChalet_01_Foundation_Anchor` | 8 | SmoothPlastic | #F4F7FB | — | non (Parts de collision) |
| `MET_SummitChalet_01_Foundation_Snow` | 760 | Snow | #F4F7FB | — | non (Parts de collision) |
| `MET_SummitChalet_01_Foundation_SnowShade` | 60 | Snow | #C9D6EA | — | non (Parts de collision) |
| `MET_SummitChalet_01_Foundation_Stone` | 1640 | Cobblestone | #8C8C88 | `rustic_stone_wall_02` (1,50 m) | non (Parts de collision) |

## Collisions

- Aucune MeshPart ne collisionne (`NO_COLLIDE` dans `apply_palette_studio.luau`). `tools/blender/finish_summit_chalet_studio.luau` crée **11 Parts invisibles** (dossier `Colliders`) calées sur les murs, sols, marches, rampe d'escalier et piliers : passages exacts (porte, escalier), pas de décomposition convexe qui boucherait une ouverture.
- Les fenêtres ont des petits bois : un avatar ne passe pas au travers ; les collisions de murs sont donc pleines.

| Part | Centre (Roblox, studs) | Size (studs) |
|---|---|---|
| WallFrontL | (-12,40 ; 3,00 ; -9,00) | 19,20 × 6,00 × 2,00 |
| WallFrontR | (12,40 ; 3,00 ; -9,00) | 19,20 × 6,00 × 2,00 |
| WallBack | (0,00 ; 3,00 ; 19,00) | 44,00 × 6,00 × 2,00 |
| WallLeft | (-21,00 ; 3,00 ; 5,00) | 2,00 × 6,00 × 26,00 |
| WallRight | (21,00 ; 3,00 ; 5,00) | 2,00 × 6,00 × 26,00 |
| Slab | (0,00 ; 0,75 ; 4,00) | 40,00 × 1,50 × 28,00 |
| Landing | (0,00 ; 0,75 ; -11,80) | 13,60 × 1,50 × 3,60 |
| Step1 | (0,00 ; 0,50 ; -14,00) | 12,00 × 1,00 × 0,80 |
| Step2 | (0,00 ; 0,25 ; -14,80) | 12,00 × 0,50 × 0,80 |
| CheekL | (-6,40 ; 0,50 ; -14,40) | 0,80 × 1,00 × 1,60 |
| CheekR | (6,40 ; 0,50 ; -14,40) | 0,80 × 1,00 × 1,60 |

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** : Importer 3D → le `.fbx` ci-dessus (un seul envoi par objet, aucune clé dans les fichiers).
2. Unité du fichier **Mètre** ; « Fusionner les maillages » **décoché** ; pas de rig.
3. `FinishImport` avec les valeurs du tableau, puis (blocs) `tools/blender/finish_summit_chalet_studio.luau` sur le Model rangé.
4. Captures en qualité **haute et basse**, éclairage Realistic ; contrôle d'échelle avec un avatar de 5,6 studs.

## Repères pour le code

- `Perron (Roblox, studs)` : dessus à y = 1,5 ; x de −6 à 6 ; z de −13,6 à −10 ; 2 marches jusqu'à z = −15,2
