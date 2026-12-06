# Fiche d'import — Portique d'arrivée (`MET_Sign_FinishArch_A`)

Lot **P2** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (finish_arch).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/finish_arch.blend` |
| Export | `assets/models/signage/finish_arch.fbx` (38 Ko) — aperçu `finish_arch_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . finish_arch` |
| Triangles (FBX relu) | **648** (budget 2500) — OK |
| Dimensions (m) | 6,30 × 0,80 × 4,17 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 22,50 × 2,86 × 14,89 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **22,50 × 14,89 × 2,86 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du passage ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 5 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_FinishArch_A_Concrete` | 88 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Sign_FinishArch_A_PisteBlack` | 336 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Sign_FinishArch_A_Red` | 112 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Sign_FinishArch_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_FinishArch_A_White` | 68 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Passage libre de 5 m (≈ 17,9 studs) × 3,3 m de haut ; bandeau à damier noir et blanc, piliers rouges.
- Repère visuel du bas de piste (lisible depuis la caméra de construction).
