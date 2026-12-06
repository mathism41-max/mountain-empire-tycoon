# Fiche d'import — File d'attente : portillon de contrôle des forfaits (`MET_Lift_QueueGate_A`)

Lot **P4** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (queue_gate).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/queue_gate.blend` |
| Export | `assets/models/lift/queue_gate.fbx` (41 Ko) — aperçu `queue_gate_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . queue_gate` |
| Triangles (FBX relu) | **472** (budget 1200) — OK |
| Dimensions (m) | 1,50 × 1,00 × 1,13 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 5,37 × 3,57 × 4,05 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **5,37 × 4,05 × 3,57 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du couloir ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 6 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_QueueGate_A_GlassDark` | 12 | Glass | #2B3A4F | non | vitrages eteints |
| `MET_Lift_QueueGate_A_Iron` | 92 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Lift_QueueGate_A_PisteGreen` | 12 | SmoothPlastic | #2FA84F | oui | panneau piste verte |
| `MET_Lift_QueueGate_A_Red` | 84 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Lift_QueueGate_A_Snow` | 88 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Lift_QueueGate_A_Steel` | 184 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |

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
- Couloir selon Y : le visiteur entre par l'avant (+Y Blender = −Z Roblox) et sort vers l'arrière, vers le départ du téléski. Lecteur à écran sombre et voyant vert tournés vers l'avant, bras rouge et blanc en travers du couloir.
- Le voyant `_PisteGreen` est une pièce à part : le code peut le passer au rouge (refus) ou le faire clignoter.
