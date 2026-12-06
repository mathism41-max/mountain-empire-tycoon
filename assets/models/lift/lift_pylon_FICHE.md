# Fiche d'import — Téléski, pylône (`MET_Lift_Pylon_A`)

Lot **P1** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (lift_pylon).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/lift_pylon.blend` |
| Export | `assets/models/lift/lift_pylon.fbx` (46 Ko) — aperçu `lift_pylon_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . lift_pylon` |
| Triangles (FBX relu) | **632** (budget 1500) — OK |
| Dimensions (m) | 3,30 × 0,90 × 6,08 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 11,79 × 3,21 × 21,73 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **11,79 × 21,73 × 3,21 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du fût ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 7 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_Pylon_A_Concrete` | 44 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Lift_Pylon_A_Iron` | 240 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Lift_Pylon_A_PisteBlack` | 12 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Lift_Pylon_A_Rubber` | 144 | Rubber | #1C1C1E | oui | pneus, galets de poulie |
| `MET_Lift_Pylon_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Lift_Pylon_A_Steel` | 136 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Lift_Pylon_A_White` | 12 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Fût tubulaire gris acier, traverse avec trains de galets aux deux brins, échelle, plaque numérotée blanche, socle béton.
- Pylônes posés par le code tous les ~40 m (`Lift.PylonSpacing`) : un seul MeshPart réutilisé par matière.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `cable_z_m` : 5.5 m (le câble passe sous les galets) ; brins à X = ±1.4 m ; traverse dans l'axe X, ligne selon Y
