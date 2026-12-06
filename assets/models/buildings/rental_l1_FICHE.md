# Fiche d'import — Location de skis, niveau 1 (`MET_Building_Rental_L1`)

Lot **P1** · famille `buildings` · généré le 2026-12-06 par `tools/blender/build_assets.py` (rental_l1).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/rental_l1.blend` |
| Export | `assets/models/buildings/rental_l1.fbx` (84 Ko) — aperçu `rental_l1_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . rental_l1` |
| Triangles (FBX relu) | **1166** (budget 10000) — OK |
| Dimensions (m) | 5,40 × 3,86 × 4,78 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 19,29 × 13,80 × 17,07 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **19,29 × 17,07 × 13,80 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 20 × 14 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 14 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Building_Rental_L1_Glass` | 36 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Building_Rental_L1_Iron` | 30 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Building_Rental_L1_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Building_Rental_L1_PisteBlue` | 12 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Building_Rental_L1_Red` | 56 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Building_Rental_L1_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Building_Rental_L1_Snow` | 292 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Building_Rental_L1_SnowShade` | 132 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Building_Rental_L1_Stone` | 132 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Building_Rental_L1_Timber` | 152 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Building_Rental_L1_White` | 24 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Building_Rental_L1_WoodDark` | 12 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Building_Rental_L1_WoodLight` | 176 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Building_Rental_L1_Yellow` | 12 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Petit chalet de location : soubassement en pierre, bardage sombre, toit enneigé à 38°, vitrine éclairée, enseigne rouge à pictogramme skis (aucun texte, aucune marque).
- Hauteur réelle ≈ 4,5 m (≈ 16 studs) au lieu des 13 studs de la greybox : proposer `height = 16` au Lead Luau.
