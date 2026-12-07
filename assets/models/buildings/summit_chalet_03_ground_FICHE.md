# Fiche d'import — Grand chalet, bloc 3 : murs du rez et entrée (`MET_SummitChalet_03_Ground`)

Lot **GC1** (grand chalet du sommet, DEC-057, `docs/design/GRAND_CHALET.md` §6) · généré le 2026-12-07 par `tools/blender/model_summit_chalet.py`. Fiche commune (repère, textures, collisions, plan des blocs 4 à 11) : [summit_chalet_COMMUN.md](summit_chalet_COMMUN.md).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (chiffres ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/summit_chalet.blend` (fichier unique du chalet), collection `MET_SummitChalet_03_Ground` |
| Export | `assets/models/buildings/summit_chalet_03_ground.fbx` (149 Ko) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- .` |
| Triangles (FBX relu) | **4449** (budget 5500) — OK |
| MeshParts | **11** (plafond 16) — OK |
| Géométrie visible (studs, L X × P × H) | 44,90 × 34,91 × 19,14 (spec §6.2 : 46 × 36 × 18) |
| Position dans le repère du chalet (Roblox, studs) | x -22,45 à 22,45 ; y 0,86 à 20,00 ; z -14,46 à 20,45 |
| Boîte avec le repère `_Anchor` (FBX relu) | 64,00 × 48,00 × 48,00 studs (X × Y × Z Roblox) — identique pour tous les blocs |
| **FinishImport** | `{ name = "MET_SummitChalet_03_Ground", folder = "Buildings", x = 64, y = 48, z = 48, parts = 11 }` : la boîte commune donne à chaque bloc le pivot = origine du chalet (centre de l'emprise 64 × 48, au sol, façade vers −Z) et la même échelle |
| Pose par le code | tous les blocs au **même CFrame** que l'emplacement (`Summit_A` ou `Summit_B`), sans décalage |
| Faces | 262 îlots contrôlés, 0 inversé(s) (vitres à une face exclues) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | Texture (SurfaceAppearance) | Collision |
|---|---|---|---|---|---|
| `MET_SummitChalet_03_Ground_Anchor` | 8 | SmoothPlastic | #F4F7FB | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Fir` | 72 | Grass | #1F3B2D | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Glass` | 111 | SmoothPlastic | #FFB65C | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Iron` | 438 | Metal | #2A2D33 | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Light` | 36 | Neon | #FFB65C | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Snow` | 788 | Snow | #F4F7FB | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_SnowShade` | 72 | Snow | #C9D6EA | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Stone` | 176 | Cobblestone | #8C8C88 | `rustic_stone_wall_02` (1,50 m) | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_Timber` | 96 | Wood | #4A3020 | — | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_WoodDark` | 804 | WoodPlanks | #6B4528 | `wood_plank_wall` (2,33 m) | non (Parts de collision) |
| `MET_SummitChalet_03_Ground_WoodLight` | 1848 | Wood | #8A5A34 | `rough_wood` (1,00 m) | non (Parts de collision) |

## Collisions

- Aucune MeshPart ne collisionne (`NO_COLLIDE` dans `apply_palette_studio.luau`). `tools/blender/finish_summit_chalet_studio.luau` crée **10 Parts invisibles** (dossier `Colliders`) calées sur les murs, sols, marches, rampe d'escalier et piliers : passages exacts (porte, escalier), pas de décomposition convexe qui boucherait une ouverture.
- Les fenêtres ont des petits bois : un avatar ne passe pas au travers ; les collisions de murs sont donc pleines.

| Part | Centre (Roblox, studs) | Size (studs) |
|---|---|---|
| WallFront | (0,00 ; 15,00 ; -9,50) | 44,00 × 10,00 × 1,00 |
| WallBack | (0,00 ; 15,00 ; 19,50) | 44,00 × 10,00 × 1,00 |
| WallLeft | (-21,50 ; 15,00 ; 5,00) | 1,00 × 10,00 × 28,00 |
| WallRight | (21,50 ; 15,00 ; 5,00) | 1,00 × 10,00 × 28,00 |
| StairRamp | (11,03 ; 5,30 ; 15,75) | 19,46 × 1,00 × 4,50, incliné de 25.9° |
| Railing | (11,25 ; 11,70 ; 13,30) | 17,50 × 3,40 × 0,40 |
| PillarL | (-5,00 ; 4,00 ; -12,90) | 1,30 × 5,00 × 1,30 |
| PotL | (-4,00 ; 2,30 ; -10,90) | 1,20 × 1,60 × 1,20 |
| PillarR | (5,00 ; 4,00 ; -12,90) | 1,30 × 5,00 × 1,30 |
| PotR | (4,00 ; 2,30 ; -10,90) | 1,20 × 1,60 × 1,20 |

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** : Importer 3D → le `.fbx` ci-dessus (un seul envoi par objet, aucune clé dans les fichiers).
2. Unité du fichier **Mètre** ; « Fusionner les maillages » **décoché** ; pas de rig.
3. `FinishImport` avec les valeurs du tableau, puis (blocs) `tools/blender/finish_summit_chalet_studio.luau` sur le Model rangé.
4. Captures en qualité **haute et basse**, éclairage Realistic ; contrôle d'échelle avec un avatar de 5,6 studs.

## Repères pour le code

- `Lanternes (PointLight, Roblox, studs)` : centres des verres `_Light` : (−5 ; 4,4 ; −14,15) et (5 ; 4,4 ; −14,15) (porche), (−7 ; 6,7 ; 3) (hall)
- `Porte (Roblox, studs)` : passage libre x de −2,5 à 2,5, sol à y = 1,5, hauteur libre 5,9 (vantaux ouverts contre le mur intérieur)
- `Escalier intérieur (Roblox, studs)` : bas en (19,5 ; 1,5 ; 15,75), haut en (2,5 ; 10 ; 15,75), largeur 4,5 (z de 13,5 à 18)
