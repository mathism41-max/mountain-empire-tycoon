# Fiche d'import — Cairn de pierres (`MET_Landmark_Cairn_A`)

Lot **P4** · famille `landmarks` · généré le 2026-12-06 par `tools/blender/build_assets.py` (cairn).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/landmarks/cairn.blend` |
| Export | `assets/models/landmarks/cairn.fbx` (35 Ko) — aperçu `cairn_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . cairn` |
| Triangles (FBX relu) | **357** (budget 800) — OK |
| Dimensions (m) | 1,11 × 1,05 × 1,14 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 3,98 × 3,74 × 4,08 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **3,98 × 4,08 × 3,74 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Landmark_Cairn_A_Rock` | 201 | Rock | #7A7D84 | oui | rochers, falaises proches |
| `MET_Landmark_Cairn_A_Snow` | 112 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Landmark_Cairn_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Empilement de sept pierres à facettes (1,15 m ≈ 4,1 studs), neige sur les pierres hautes : indice discret des découvertes cachées (Art Bible §14), à poser sur les crêtes et les cols.
