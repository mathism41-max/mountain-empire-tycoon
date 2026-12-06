# Fiche d'import — Luge en bois (`MET_Decor_SledWood_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (sled_wood).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/sled_wood.blend` |
| Export | `assets/models/decor/sled_wood.fbx` (28 Ko) — aperçu `sled_wood_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . sled_wood` |
| Triangles (FBX relu) | **388** (budget 600) — OK |
| Dimensions (m) | 0,46 × 1,39 × 0,26 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,64 × 4,97 × 0,94 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,64 × 0,94 × 4,97 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_SledWood_A_Fabric` | 24 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Decor_SledWood_A_WoodDark` | 72 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Decor_SledWood_A_WoodLight` | 292 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Objet de décor (luge du joueur hors prototype). Corde rouge.
