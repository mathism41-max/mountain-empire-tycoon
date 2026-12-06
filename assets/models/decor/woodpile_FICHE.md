# Fiche d'import — Tas de bois sous abri (`MET_Decor_Woodpile_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (woodpile).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/woodpile.blend` |
| Export | `assets/models/decor/woodpile.fbx` (51 Ko) — aperçu `woodpile_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . woodpile` |
| Triangles (FBX relu) | **1236** (budget 1500) — OK |
| Dimensions (m) | 2,20 × 0,89 × 1,47 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 7,86 × 3,18 × 5,25 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **7,86 × 5,25 × 3,18 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 5 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_Woodpile_A_Bark` | 560 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Decor_Woodpile_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Decor_Woodpile_A_Timber` | 60 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Decor_Woodpile_A_WoodDark` | 12 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Decor_Woodpile_A_WoodLight` | 560 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Bûches empilées sous un petit toit de planches enneigé ; à poser contre un chalet ou une cabane.
