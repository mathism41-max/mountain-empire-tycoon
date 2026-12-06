# Fiche d'import — Râtelier à skis garni (`MET_Decor_SkiRack_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (ski_rack).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/ski_rack.blend` |
| Export | `assets/models/decor/ski_rack.fbx` (54 Ko) — aperçu `ski_rack_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . ski_rack` |
| Triangles (FBX relu) | **536** (budget 1500) — OK |
| Dimensions (m) | 2,50 × 0,58 × 1,66 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 8,93 × 2,07 × 5,94 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **8,93 × 5,94 × 2,07 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 9 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_SkiRack_A_Orange` | 48 | SmoothPlastic | #E8772E | oui | filets a neige, carotte |
| `MET_Decor_SkiRack_A_PisteBlack` | 28 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Decor_SkiRack_A_PisteBlue` | 48 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Decor_SkiRack_A_PisteGreen` | 48 | SmoothPlastic | #2FA84F | oui | panneau piste verte |
| `MET_Decor_SkiRack_A_Red` | 48 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Decor_SkiRack_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Decor_SkiRack_A_White` | 48 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Decor_SkiRack_A_WoodDark` | 176 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Decor_SkiRack_A_Yellow` | 48 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Six paires de skis et une planche de couleurs franches (repère de la location et du café).
