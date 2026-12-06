# Fiche d'import — Canon à neige (ventilateur sur châssis) (`MET_Equip_SnowCannon_A`)

Lot **P2** · famille `equipment` · généré le 2026-12-06 par `tools/blender/build_assets.py` (snow_cannon).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/equipment/snow_cannon.blend` |
| Export | `assets/models/equipment/snow_cannon.fbx` (44 Ko) — aperçu `snow_cannon_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . snow_cannon` |
| Triangles (FBX relu) | **536** (budget 2500) — OK |
| Dimensions (m) | 1,44 × 2,11 × 2,60 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 5,14 × 7,53 × 9,30 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **5,14 × 9,30 × 7,53 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du châssis ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 6 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Equip_SnowCannon_A_Iron` | 180 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Equip_SnowCannon_A_Rubber` | 104 | Rubber | #1C1C1E | oui | pneus, galets de poulie |
| `MET_Equip_SnowCannon_A_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Equip_SnowCannon_A_Steel` | 104 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Equip_SnowCannon_A_White` | 36 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Equip_SnowCannon_A_Yellow` | 68 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Corps jaune lisible sur la neige, buse tournée vers +Y (avant). Particules de neige à ajouter côté code (ParticleEmitter dans la pièce `_White` de la couronne de buses).
