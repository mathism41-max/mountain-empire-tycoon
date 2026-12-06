# Fiche d'import — Souche coupée enneigée (`MET_Nature_Stump_A`)

Lot **P2** · famille `nature` · généré le 2026-12-06 par `tools/blender/build_assets.py` (stump_a).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/nature/stump_a.blend` |
| Export | `assets/models/nature/stump_a.fbx` (26 Ko) — aperçu `stump_a_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . stump_a` |
| Triangles (FBX relu) | **178** (budget 500) — OK |
| Dimensions (m) | 1,04 × 1,00 × 0,58 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 3,72 × 3,56 × 2,07 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **3,72 × 2,07 × 3,56 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Nature_Stump_A_Bark` | 106 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Nature_Stump_A_Snow` | 36 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Nature_Stump_A_WoodLight` | 36 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Hull** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).
