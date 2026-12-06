# Fiche d'import — Station météo et webcam du sommet (`MET_Equip_WeatherStation_A`)

Lot **P4** · famille `equipment` · généré le 2026-12-06 par `tools/blender/build_assets.py` (weather_station).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/equipment/weather_station.blend` |
| Export | `assets/models/equipment/weather_station.fbx` (54 Ko) — aperçu `weather_station_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . weather_station` |
| Triangles (FBX relu) | **870** (budget 1500) — OK |
| Dimensions (m) | 1,17 × 0,96 × 4,65 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 4,18 × 3,44 × 16,61 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **4,18 × 16,61 × 3,44 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du mât ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 7 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Equip_WeatherStation_A_Concrete` | 44 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Equip_WeatherStation_A_GlassDark` | 48 | Glass | #2B3A4F | non | vitrages eteints |
| `MET_Equip_WeatherStation_A_Iron` | 254 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Equip_WeatherStation_A_Red` | 48 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Equip_WeatherStation_A_Snow` | 176 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Equip_WeatherStation_A_Steel` | 164 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Equip_WeatherStation_A_White` | 136 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Mât de 4,4 m (≈ 15,7 studs) : anémomètre à coupelles, girouette, webcam, abri à instruments blanc, panneau solaire tourné vers l'avant (+Y Blender = −Z Roblox, à orienter au sud du décor), balise rouge au sommet.
- Repère visuel du sommet (Art Bible §26 n° 10) ; annonce la météo du jeu. Les coupelles ne tournent pas (une rotation côté client est possible plus tard en séparant la pièce).
