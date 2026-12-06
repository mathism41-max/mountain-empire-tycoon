# Fiche d'import — Café, niveau 2 (`MET_Building_Cafe_L2`)

Lot **P1** · famille `buildings` · généré le 2026-12-06 par `tools/blender/build_assets.py` (cafe_l2).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/cafe_l2.blend` |
| Export | `assets/models/buildings/cafe_l2.fbx` (96 Ko) — aperçu `cafe_l2_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . cafe_l2` |
| Triangles (FBX relu) | **2180** (budget 10000) — OK |
| Dimensions (m) | 6,70 × 4,46 × 4,44 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 23,93 × 15,94 × 15,85 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **23,93 × 15,85 × 15,94 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 24 × 16 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 12 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Building_Cafe_L2_Glass` | 60 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Building_Cafe_L2_Iron` | 108 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Building_Cafe_L2_Light` | 396 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Building_Cafe_L2_Red` | 48 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Building_Cafe_L2_Roof` | 176 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Building_Cafe_L2_Snow` | 488 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Building_Cafe_L2_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Building_Cafe_L2_Stone` | 100 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Building_Cafe_L2_Timber` | 208 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Building_Cafe_L2_White` | 92 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Building_Cafe_L2_WoodDark` | 24 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Building_Cafe_L2_WoodLight` | 436 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Même emprise : salle fermée à grandes baies éclairées, lucarne-pignon sur l'entrée, terrasse en bois avec deux tables, guirlande lumineuse, cheminée en pierre.
