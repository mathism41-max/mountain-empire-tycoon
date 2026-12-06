# Fiche d'import — Piquets de balisage (zone fermée), lot de 3 avec cordelette (`MET_Sign_Stakes_A`)

Lot **P2** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (stake_set).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/stake_set.blend` |
| Export | `assets/models/signage/stake_set.fbx` (28 Ko) — aperçu `stake_set_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . stake_set` |
| Triangles (FBX relu) | **390** (budget 500) — OK |
| Dimensions (m) | 2,47 × 0,07 × 1,24 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 8,82 × 0,25 × 4,43 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **8,82 × 4,43 × 0,25 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du lot ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_Stakes_A_Orange` | 180 | SmoothPlastic | #E8772E | non | filets a neige, carotte |
| `MET_Sign_Stakes_A_PisteBlack` | 168 | SmoothPlastic | #1A1A1A | non | panneau piste noire |
| `MET_Sign_Stakes_A_Snow` | 42 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Piquets orange et noirs reliés par une cordelette : zone hors piste, chantier, file d'attente.
