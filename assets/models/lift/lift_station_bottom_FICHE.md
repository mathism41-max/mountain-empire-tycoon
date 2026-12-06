# Fiche d'import — Téléski, gare aval (motrice) (`MET_Lift_StationBottom_A`)

Lot **P1** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (lift_station_bottom).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/lift_station_bottom.blend` |
| Export | `assets/models/lift/lift_station_bottom.fbx` (81 Ko) — aperçu `lift_station_bottom_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . lift_station_bottom` |
| Triangles (FBX relu) | **1020** (budget 10000) — OK |
| Dimensions (m) | 6,03 × 4,90 × 6,59 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 21,54 × 17,50 × 23,54 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **21,54 × 23,54 × 17,50 studs** (tolérance ± 2 %) |
| Origine | au sol, sous le centre de la poulie motrice ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 14 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_StationBottom_A_Concrete` | 76 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Lift_StationBottom_A_Glass` | 24 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Lift_StationBottom_A_Iron` | 48 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Lift_StationBottom_A_PisteBlue` | 12 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Lift_StationBottom_A_Red` | 44 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Lift_StationBottom_A_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Lift_StationBottom_A_Rubber` | 60 | Rubber | #1C1C1E | oui | pneus, galets de poulie |
| `MET_Lift_StationBottom_A_Snow` | 160 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Lift_StationBottom_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Lift_StationBottom_A_Steel` | 384 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Lift_StationBottom_A_Timber` | 12 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Lift_StationBottom_A_White` | 24 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Lift_StationBottom_A_WoodDark` | 12 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Lift_StationBottom_A_WoodLight` | 32 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Gare motrice : colonne acier, poulie horizontale de 2,8 m, carter moteur rouge, cabane du perchman vitrée, tapis d'embarquement sous le brin montant, barrières.
- Le câble et les perches restent gérés par le code (pas de physique) ; seules les perches sont des modèles séparés.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `cable_z_m` : 5.5 m au-dessus du sol (≈ 19.6 studs) ; brins à X = ±1.4 m (±5.0 studs)
- `axe` : la ligne part vers +Y Blender (= −Z Roblox, LookVector du Model) ; brin montant à X = +1,4 m
- `poulie` : centre de la poulie à l'origine (X = 0, Y = 0), gare aval
