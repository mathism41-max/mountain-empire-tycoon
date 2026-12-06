# Fiche d'import — Portique de départ de piste (`MET_Sign_StartGate_A`)

Lot **P4** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (start_gate).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/start_gate.blend` |
| Export | `assets/models/signage/start_gate.fbx` (37 Ko) — aperçu `start_gate_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . start_gate` |
| Triangles (FBX relu) | **444** (budget 1500) — OK |
| Dimensions (m) | 5,90 × 0,50 × 3,50 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 21,07 × 1,79 × 12,50 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **21,07 × 12,50 × 1,79 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du passage ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 5 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_StartGate_A_Accent` | 52 | SmoothPlastic | #2F6FD6 | non | couleur de la piste, posee par le code |
| `MET_Sign_StartGate_A_Concrete` | 88 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Sign_StartGate_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_StartGate_A_Timber` | 156 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Sign_StartGate_A_White` | 104 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Passage libre de 5 m × 2,9 m (≈ 17,9 × 10,4 studs), comme le portique d'arrivée. Bandeau et guirlande de fanions `_Accent` : couleur de la piste **posée par le code** (un seul mesh pour les 4 couleurs), bandes blanches fixes.
- Face avant (+Y Blender = −Z Roblox, LookVector) tournée vers l'AMONT (les skieurs arrivent de la gare amont). Panneau de piste (symbole) à droite du portique dans le sens de la descente (Art Bible §28).
