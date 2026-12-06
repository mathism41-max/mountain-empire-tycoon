# Fiche d'import — Tour d'observation en bois (`MET_Landmark_Watchtower_A`)

Lot **P4** · famille `landmarks` · généré le 2026-12-06 par `tools/blender/build_assets.py` (watchtower).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/landmarks/watchtower.blend` |
| Export | `assets/models/landmarks/watchtower.fbx` (59 Ko) — aperçu `watchtower_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . watchtower` |
| Triangles (FBX relu) | **1084** (budget 4000) — OK |
| Dimensions (m) | 3,00 × 4,64 × 8,02 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 10,71 × 16,58 × 28,64 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **10,71 × 28,64 × 16,58 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 8 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Landmark_Watchtower_A_Concrete` | 176 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Landmark_Watchtower_A_Iron` | 12 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Landmark_Watchtower_A_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Landmark_Watchtower_A_Roof` | 6 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Landmark_Watchtower_A_Snow` | 78 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Landmark_Watchtower_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Landmark_Watchtower_A_Timber` | 244 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Landmark_Watchtower_A_WoodLight` | 512 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Plateforme à 4,6 m (≈ 16,4 studs), toit pyramidal enneigé à 7,9 m (≈ 28 studs) : repère visible de loin.
- Escalier raide côté avant (+Y Blender = −Z Roblox). Monter réellement n'est pas garanti avec la collision d'un MeshPart : si le jeu veut faire monter l'avatar, le Lead ajoute des Parts invisibles en marches (non vérifié).
