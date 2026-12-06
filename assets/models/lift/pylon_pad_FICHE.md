# Fiche d'import — Matelas de protection de pylône (`MET_Lift_PylonPad_A`)

Lot **P4** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (pylon_pad).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/pylon_pad.blend` |
| Export | `assets/models/lift/pylon_pad.fbx` (30 Ko) — aperçu `pylon_pad_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . pylon_pad` |
| Triangles (FBX relu) | **264** (budget 600) — OK |
| Dimensions (m) | 0,87 × 0,87 × 2,06 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 3,11 × 3,11 × 7,36 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **3,11 × 7,36 × 3,11 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du fût (même origine que MET_Lift_Pylon_A) ; min Z = 0,300 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_PylonPad_A_Iron` | 88 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Lift_PylonPad_A_Red` | 44 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Lift_PylonPad_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Lift_PylonPad_A_White` | 88 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Se pose au même CFrame que `MET_Lift_Pylon_A` : il entoure le fût au-dessus du socle béton (0,30 à 2,30 m).
- À mettre sur les pylônes situés à moins de 8 studs d'un ruban de piste (Art Bible §28).
- Collision Box : le matelas ne gêne que l'approche directe du fût, comme le socle.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `position` : matelas de 0.3 à 2.3 m sur le fût du pylône (câble à 5.5 m)
