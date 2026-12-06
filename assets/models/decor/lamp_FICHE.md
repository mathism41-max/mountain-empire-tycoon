# Fiche d'import — Lampadaire alpin (`MET_Decor_Lamp_A`)

Lot **P1** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (lamp).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/lamp.blend` |
| Export | `assets/models/decor/lamp.fbx` (27 Ko) — aperçu `lamp_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . lamp` |
| Triangles (FBX relu) | **280** (budget 1200) — OK |
| Dimensions (m) | 0,44 × 0,44 × 3,42 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,57 × 1,57 × 12,21 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,57 × 12,21 × 1,57 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 2 × 2 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_Lamp_A_Iron` | 254 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Decor_Lamp_A_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Decor_Lamp_A_Snow` | 14 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Lanterne en fer forgé à vitres chaudes (`Light` = Neon), petit toit enneigé. Hauteur 3,36 m = 12 studs (greybox).
- Ajouter une PointLight (Range ≈ 16 studs, couleur #FFB65C) dans la pièce `_Light` à l'import (le FBX ne porte pas de lumière).
