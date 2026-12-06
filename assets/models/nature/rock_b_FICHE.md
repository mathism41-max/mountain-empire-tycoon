# Fiche d'import — Petit rocher (`MET_Nature_Rock_B`)

Lot **P2** · famille `nature` · généré le 2026-12-06 par `tools/blender/build_assets.py` (rock_b).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/nature/rock_b.blend` |
| Export | `assets/models/nature/rock_b.fbx` (26 Ko) — aperçu `rock_b_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . rock_b` |
| Triangles (FBX relu) | **170** (budget 600) — OK |
| Dimensions (m) | 0,60 × 0,55 × 0,34 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,16 × 1,98 × 1,23 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,16 × 1,23 × 1,98 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Nature_Rock_B_Rock` | 132 | Rock | #7A7D84 | oui | rochers, falaises proches |
| `MET_Nature_Rock_B_Snow` | 38 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Pièces solides : **CollisionFidelity = Hull** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Rocher à facettes franches (style réaliste stylisé), chapeau de neige séparé. Variante par rotation libre (pivot 15°) et échelle 0,8 à 1,3.
