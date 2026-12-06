# Fiche d'import — Ganivelle (clôture à neige en bois), module 4 m (`MET_Decor_SnowFenceWood_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (snow_fence_wood).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/snow_fence_wood.blend` |
| Export | `assets/models/decor/snow_fence_wood.fbx` (35 Ko) — aperçu `snow_fence_wood_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . snow_fence_wood` |
| Triangles (FBX relu) | **524** (budget 1200) — OK |
| Dimensions (m) | 4,00 × 0,70 × 1,45 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 14,29 × 2,50 × 5,18 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **14,29 × 5,18 × 2,50 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_SnowFenceWood_A_Iron` | 24 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Decor_SnowFenceWood_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Decor_SnowFenceWood_A_Timber` | 72 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Decor_SnowFenceWood_A_WoodLight` | 384 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Module de 4 m (≈ 14,3 studs) le long de X ; poteaux aux deux bouts : se met bout à bout sans trou.
