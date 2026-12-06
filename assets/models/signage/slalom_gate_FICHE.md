# Fiche d'import — Porte de slalom (piquets et banderole) (`MET_Sign_SlalomGate_A`)

Lot **P2** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (slalom_gate).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/slalom_gate.blend` |
| Export | `assets/models/signage/slalom_gate.fbx` (20 Ko) — aperçu `slalom_gate_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . slalom_gate` |
| Triangles (FBX relu) | **136** (budget 500) — OK |
| Dimensions (m) | 1,44 × 0,04 × 1,80 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 5,15 × 0,15 × 6,43 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **5,15 × 6,43 × 0,15 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre de la porte ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_SlalomGate_A_Accent` | 68 | SmoothPlastic | #2F6FD6 | non | couleur de la piste, posee par le code |
| `MET_Sign_SlalomGate_A_White` | 68 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- `_Accent` coloré par le code (rouge ou bleu en alternance). Largeur 1,4 m (5 studs) entre piquets.
