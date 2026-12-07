# Fiche d'import — Grand chalet : tas de pierres de taille (temporaire) (`MET_SummitChalet_Piles_A`)

Lot **GC1** (grand chalet du sommet, DEC-057, `docs/design/GRAND_CHALET.md` §6) · généré le 2026-12-07 par `tools/blender/model_summit_chalet.py`. Fiche commune (repère, textures, collisions, plan des blocs 4 à 11) : [summit_chalet_COMMUN.md](summit_chalet_COMMUN.md).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (chiffres ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/summit_chalet.blend` (fichier unique du chalet), collection `MET_SummitChalet_Piles_A` |
| Export | `assets/models/buildings/summit_chalet_piles_a.fbx` (27 Ko) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- .` |
| Triangles (FBX relu) | **336** (budget 400) — OK |
| MeshParts | **2** (plafond 2) — OK |
| Géométrie visible (studs, L X × P × H) | 8,59 × 6,85 × 2,42 (spec §6.2 : 8 × 6 × 3) |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **8,59 × 2,42 × 6,85 studs** (± 2 %) |
| **FinishImport** | `{ name = "MET_SummitChalet_Piles_A", folder = "Buildings", x = 8.59, y = 2.42, z = 6.85, parts = 2 }` (pivot au centre de la boîte, au sol) |
| Faces | 28 îlots contrôlés, 0 inversé(s) (vitres à une face exclues) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | Texture (SurfaceAppearance) | Collision |
|---|---|---|---|---|---|
| `MET_SummitChalet_Piles_A_Stone` | 240 | Cobblestone | #8C8C88 | `rustic_stone_wall_02` (1,50 m) | oui (Box) |
| `MET_SummitChalet_Piles_A_WoodLight` | 96 | Wood | #8A5A34 | `rough_wood` (1,00 m) | oui (Box) |

## Poses proposées (repère du chalet, Roblox, studs ; le code pose et retire ces copies, Lead)

| Copie | Position (x ; y ; z) | Rotation autour de Y | CFrame (relatif au pivot du chalet) |
|---|---|---|---|
| tas de pierres, côté gauche | (-28,00 ; 0 ; 3,00) | 90° | `CFrame.new(-28, 0, 3, 0, 0, 1, 0, 1, 0, -1, 0, 0)` |

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** : Importer 3D → le `.fbx` ci-dessus (un seul envoi par objet, aucune clé dans les fichiers).
2. Unité du fichier **Mètre** ; « Fusionner les maillages » **décoché** ; pas de rig.
3. `FinishImport` avec les valeurs du tableau, puis (blocs) `tools/blender/finish_summit_chalet_studio.luau` sur le Model rangé.
4. Captures en qualité **haute et basse**, éclairage Realistic ; contrôle d'échelle avec un avatar de 5,6 studs.
