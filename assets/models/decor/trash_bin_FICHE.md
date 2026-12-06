# Fiche d'import — Poubelle habillée de bois (`MET_Decor_TrashBin_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (trash_bin).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/trash_bin.blend` |
| Export | `assets/models/decor/trash_bin.fbx` (32 Ko) — aperçu `trash_bin_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . trash_bin` |
| Triangles (FBX relu) | **388** (budget 600) — OK |
| Dimensions (m) | 0,58 × 0,58 × 1,04 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,07 × 2,07 × 3,72 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,07 × 3,72 × 2,07 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_TrashBin_A_Iron` | 252 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Decor_TrashBin_A_PisteBlack` | 12 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Decor_TrashBin_A_Snow` | 80 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Decor_TrashBin_A_WoodDark` | 44 | WoodPlanks | #6B4528 | oui | bardage de chalet |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).
