# Fiche d'import — Chandelle brisée et bûche (`MET_Nature_Stump_B`)

Lot **P2** · famille `nature` · généré le 2026-12-06 par `tools/blender/build_assets.py` (stump_b).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/nature/stump_b.blend` |
| Export | `assets/models/nature/stump_b.fbx` (30 Ko) — aperçu `stump_b_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . stump_b` |
| Triangles (FBX relu) | **168** (budget 600) — OK |
| Dimensions (m) | 1,10 × 2,23 × 1,10 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 3,92 × 7,96 × 3,93 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **3,92 × 3,93 × 7,96 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Nature_Stump_B_Bark` | 76 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Nature_Stump_B_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Nature_Stump_B_SnowShade` | 20 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Nature_Stump_B_WoodLight` | 28 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Hull** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).
