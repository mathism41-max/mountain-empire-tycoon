# Fiche d'import — Téléski, gare amont (retour et tension) (`MET_Lift_StationTop_A`)

Lot **P1** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (lift_station_top).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/lift_station_top.blend` |
| Export | `assets/models/lift/lift_station_top.fbx` (71 Ko) — aperçu `lift_station_top_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . lift_station_top` |
| Triangles (FBX relu) | **832** (budget 10000) — OK |
| Dimensions (m) | 6,10 × 5,38 × 6,22 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 21,79 × 19,21 × 22,21 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **21,79 × 22,21 × 19,21 studs** (tolérance ± 2 %) |
| Origine | au sol, sous le centre de la poulie de retour ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 12 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_StationTop_A_Concrete` | 100 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Lift_StationTop_A_Glass` | 24 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Lift_StationTop_A_Iron` | 56 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Lift_StationTop_A_Red` | 56 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Lift_StationTop_A_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Lift_StationTop_A_Rubber` | 48 | Rubber | #1C1C1E | oui | pneus, galets de poulie |
| `MET_Lift_StationTop_A_Snow` | 160 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Lift_StationTop_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Lift_StationTop_A_Steel` | 224 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Lift_StationTop_A_White` | 12 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Lift_StationTop_A_WoodDark` | 12 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Lift_StationTop_A_WoodLight` | 8 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Gare de retour : poulie, chariot de tension et contrepoids en béton en arrière (+Y), petite guérite, aire de lâcher avec panneau.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `cable_z_m` : 5.5 m au-dessus du sol (≈ 19.6 studs) ; brins à X = ±1.4 m (±5.0 studs)
- `axe` : la ligne part vers +Y Blender (= −Z Roblox, LookVector du Model) ; brin montant à X = +1,4 m
- `poulie` : centre de la poulie à l'origine (X = 0, Y = 0), gare amont
