# Fiche d'import — Poteau directionnel (3 flèches à pastille de couleur) (`MET_Sign_Directions_A`)

Lot **P2** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (signpost).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/signpost.blend` |
| Export | `assets/models/signage/signpost.fbx` (45 Ko) — aperçu `signpost_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . signpost` |
| Triangles (FBX relu) | **372** (budget 800) — OK |
| Dimensions (m) | 1,67 × 1,27 × 2,62 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 5,95 × 4,52 × 9,36 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **5,95 × 9,36 × 4,52 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du poteau ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 7 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_Directions_A_PisteBlue` | 72 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Sign_Directions_A_PisteGreen` | 72 | SmoothPlastic | #2FA84F | oui | panneau piste verte |
| `MET_Sign_Directions_A_PisteRed` | 72 | SmoothPlastic | #D63A3A | oui | panneau piste rouge |
| `MET_Sign_Directions_A_Snow` | 14 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_Directions_A_SnowShade` | 20 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Sign_Directions_A_Timber` | 50 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Sign_Directions_A_WoodLight` | 72 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Flèches en bois sans texte : la pastille (cercle de couleur) renvoie à la piste ; le texte éventuel sera posé par SurfaceGui côté code, en français.
