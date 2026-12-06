# Fiche d'import — Bonhomme de neige (`MET_Decor_Snowman_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (snowman).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/snowman.blend` |
| Export | `assets/models/decor/snowman.fbx` (49 Ko) — aperçu `snowman_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . snowman` |
| Triangles (FBX relu) | **884** (budget 1500) — OK |
| Dimensions (m) | 1,47 × 0,84 × 1,86 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 5,24 × 3,00 × 6,64 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **5,24 × 6,64 × 3,00 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 5 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_Snowman_A_Bark` | 24 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Decor_Snowman_A_Iron` | 268 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Decor_Snowman_A_Orange` | 14 | SmoothPlastic | #E8772E | oui | filets a neige, carotte |
| `MET_Decor_Snowman_A_Red` | 56 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Decor_Snowman_A_Snow` | 522 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).
