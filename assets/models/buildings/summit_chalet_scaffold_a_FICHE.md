# Fiche d'import — Grand chalet : module d'échafaudage (temporaire) (`MET_SummitChalet_Scaffold_A`)

Lot **GC1** (grand chalet du sommet, DEC-057, `docs/design/GRAND_CHALET.md` §6) · généré le 2026-12-07 par `tools/blender/model_summit_chalet.py`. Fiche commune (repère, textures, collisions, plan des blocs 4 à 11) : [summit_chalet_COMMUN.md](summit_chalet_COMMUN.md).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (chiffres ci-dessous mesurés sur le FBX relu). **Pas importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/summit_chalet.blend` (fichier unique du chalet), collection `MET_SummitChalet_Scaffold_A` |
| Export | `assets/models/buildings/summit_chalet_scaffold_a.fbx` (32 Ko) |
| Reproduire | `blender --background --factory-startup --python tools/blender/model_summit_chalet.py -- .` |
| Triangles (FBX relu) | **480** (budget 500) — OK |
| MeshParts | **3** (plafond 3) — OK |
| Géométrie visible (studs, L X × P × H) | 8,00 × 3,64 × 20,00 (spec §6.2 : 8 × 4 × 20) |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **8,00 × 20,00 × 3,64 studs** (± 2 %) |
| **FinishImport** | `{ name = "MET_SummitChalet_Scaffold_A", folder = "Buildings", x = 8.00, y = 20.00, z = 3.64, parts = 3 }` (pivot au centre de la boîte, au sol) |
| Faces | 39 îlots contrôlés, 0 inversé(s) (vitres à une face exclues) |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | Texture (SurfaceAppearance) | Collision |
|---|---|---|---|---|---|
| `MET_SummitChalet_Scaffold_A_Iron` | 264 | Metal | #2A2D33 | — | oui (Box) |
| `MET_SummitChalet_Scaffold_A_Snow` | 12 | Snow | #F4F7FB | — | non |
| `MET_SummitChalet_Scaffold_A_WoodLight` | 204 | Wood | #8A5A34 | `rough_wood` (1,00 m) | oui (Box) |

## Poses proposées (repère du chalet, Roblox, studs ; le code pose et retire ces copies, Lead)

| Copie | Position (x ; y ; z) | Rotation autour de Y | CFrame (relatif au pivot du chalet) |
|---|---|---|---|
| S1, côté gauche, arrière | (-24,20 ; 0 ; 14,00) | -90° | `CFrame.new(-24.2, 0, 14, -0, 0, -1, 0, 1, 0, 1, 0, -0)` |
| S2, côté droit, arrière | (24,20 ; 0 ; 14,00) | 90° | `CFrame.new(24.2, 0, 14, 0, 0, 1, 0, 1, 0, -1, 0, 0)` |
| S3, mur du fond, gauche | (-11,00 ; 0 ; 22,20) | 0° | `CFrame.new(-11, 0, 22.2, 1, 0, 0, 0, 1, 0, 0, 0, 1)` |
| S4, mur du fond, droite | (9,00 ; 0 ; 22,20) | 0° | `CFrame.new(9, 0, 22.2, 1, 0, 0, 0, 1, 0, 0, 0, 1)` |

- Côté mur du module = **−Z Roblox** de son repère (l'échelle et les diagonales sont côté extérieur, +Z).
- Emplacements choisis hors de la terrasse (bloc 4), des balcons latéraux (bloc 5, à l'avant des côtés) et des tas : rien ne se chevauche jusqu'au retrait au bloc 10.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** : Importer 3D → le `.fbx` ci-dessus (un seul envoi par objet, aucune clé dans les fichiers).
2. Unité du fichier **Mètre** ; « Fusionner les maillages » **décoché** ; pas de rig.
3. `FinishImport` avec les valeurs du tableau, puis (blocs) `tools/blender/finish_summit_chalet_studio.luau` sur le Model rangé.
4. Captures en qualité **haute et basse**, éclairage Realistic ; contrôle d'échelle avec un avatar de 5,6 studs.
