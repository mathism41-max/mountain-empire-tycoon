# Fiche d'import — Luge pelle en plastique rouge (`MET_Decor_SledPlastic_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (sled_plastic).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/sled_plastic.blend` |
| Export | `assets/models/decor/sled_plastic.fbx` (22 Ko) — aperçu `sled_plastic_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . sled_plastic` |
| Triangles (FBX relu) | **188** (budget 400) — OK |
| Dimensions (m) | 0,43 × 0,73 × 0,13 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,54 × 2,62 × 0,45 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,54 × 0,45 × 2,62 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = 0,010 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_SledPlastic_A_PisteBlack` | 12 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Decor_SledPlastic_A_Red` | 176 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).
