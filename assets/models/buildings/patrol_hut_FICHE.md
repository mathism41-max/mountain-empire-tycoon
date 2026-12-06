# Fiche d'import — Cabane des pisteurs-secouristes (`MET_Building_PatrolHut_A`)

Lot **P2** · famille `buildings` · généré le 2026-12-06 par `tools/blender/build_assets.py` (patrol_hut).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/patrol_hut.blend` |
| Export | `assets/models/buildings/patrol_hut.fbx` (63 Ko) — aperçu `patrol_hut_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . patrol_hut` |
| Triangles (FBX relu) | **728** (budget 6000) — OK |
| Dimensions (m) | 3,96 × 3,61 × 5,58 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 14,14 × 12,90 × 19,94 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **14,14 × 19,94 × 12,90 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 10 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Building_PatrolHut_A_Glass` | 12 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Building_PatrolHut_A_Iron` | 32 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Building_PatrolHut_A_Red` | 196 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Building_PatrolHut_A_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Building_PatrolHut_A_Snow` | 160 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Building_PatrolHut_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Building_PatrolHut_A_Stone` | 44 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Building_PatrolHut_A_Timber` | 12 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Building_PatrolHut_A_White` | 132 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Building_PatrolHut_A_WoodLight` | 8 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Bardage rouge, croix blanche (code couleur du secours, Art Bible §9), barquette de secours rouge, antenne radio.
- Emprise proposée : 14 × 12 studs. Croix blanche simple, pas l'emblème protégé de la Croix-Rouge (croix rouge sur fond blanc).
