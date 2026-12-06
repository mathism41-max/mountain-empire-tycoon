# Fiche d'import — Sapin de limite des arbres, couché par le vent (6 m) (`MET_Tree_FirTreeline_A`)

Lot **P2** · famille `vegetation` · généré le 2026-12-06 par `tools/blender/build_assets.py` (fir_treeline).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/vegetation/fir_treeline.blend` |
| Export | `assets/models/vegetation/fir_treeline.fbx` (33 Ko) — aperçu `fir_treeline_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . fir_treeline` |
| Triangles (FBX relu) | **402** (budget 1000) — OK |
| Dimensions (m) | 1,88 × 2,00 × 6,07 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 6,71 × 7,14 × 21,68 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **6,71 × 21,68 × 7,14 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du tronc ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Tree_FirTreeline_A_Bark` | 28 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Tree_FirTreeline_A_Fir` | 132 | Grass | #1F3B2D | non | aiguilles de sapin |
| `MET_Tree_FirTreeline_A_Snow` | 242 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Silhouette étroite et penchée pour l'étage « limite des arbres » (skill alpine-environment-design).
