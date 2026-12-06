# Fiche d'import — Filet à neige orange, module 4 m (`MET_Decor_SnowFenceMesh_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (snow_fence_mesh).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/snow_fence_mesh.blend` |
| Export | `assets/models/decor/snow_fence_mesh.fbx` (26 Ko) — aperçu `snow_fence_mesh_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . snow_fence_mesh` |
| Triangles (FBX relu) | **264** (budget 600) — OK |
| Dimensions (m) | 4,00 × 0,50 × 1,35 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 14,29 × 1,79 × 4,82 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **14,29 × 4,82 × 1,79 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_SnowFenceMesh_A_Orange` | 180 | SmoothPlastic | #E8772E | oui | filets a neige, carotte |
| `MET_Decor_SnowFenceMesh_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Decor_SnowFenceMesh_A_Steel` | 40 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).
