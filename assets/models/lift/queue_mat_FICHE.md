# Fiche d'import — File d'attente : tapis d'embarquement (`MET_Lift_QueueMat_A`)

Lot **P4** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (queue_mat).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/queue_mat.blend` |
| Export | `assets/models/lift/queue_mat.fbx` (21 Ko) — aperçu `queue_mat_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . queue_mat` |
| Triangles (FBX relu) | **164** (budget 400) — OK |
| Dimensions (m) | 1,20 × 3,00 × 0,04 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 4,29 × 10,71 × 0,14 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **4,29 × 0,14 × 10,71 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du tapis ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_QueueMat_A_Rubber` | 152 | Rubber | #1C1C1E | oui | pneus, galets de poulie |
| `MET_Lift_QueueMat_A_Yellow` | 12 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Kit de file d'attente du téléski (Art Bible §26 n° 1) : barrières à sangle bout à bout pour tracer des chicanes, portillon de contrôle à l'entrée, tapis au départ. Couloir d'un avatar : 0,8 m (≈ 2,9 studs).
- Tapis caoutchouc de 1,2 × 3 m (≈ 4,3 × 10,7 studs), 4 cm d'épaisseur : marche franchissable par l'avatar. Ligne jaune d'attente côté arrière (−Y Blender = +Z Roblox), à poser sous la gare aval, ligne vers la perche.
