# Fiche d'import — Barrière d'aire d'arrivée, module 4 m (`MET_Sign_FinishFence_A`)

Lot **P4** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (finish_fence).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/finish_fence.blend` |
| Export | `assets/models/signage/finish_fence.fbx` (37 Ko) — aperçu `finish_fence_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . finish_fence` |
| Triangles (FBX relu) | **284** (budget 800) — OK |
| Dimensions (m) | 4,30 × 0,45 × 1,14 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 15,36 × 1,61 × 4,07 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **15,36 × 4,07 × 1,61 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 6 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_FinishFence_A_Accent` | 12 | SmoothPlastic | #2F6FD6 | non | couleur de la piste, posee par le code |
| `MET_Sign_FinishFence_A_Iron` | 36 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Sign_FinishFence_A_Snow` | 84 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_FinishFence_A_SnowShade` | 44 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Sign_FinishFence_A_Steel` | 84 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Sign_FinishFence_A_White` | 24 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Bâche `_Accent` (couleur de la piste, posée par le code) à bande blanche, sur trois poteaux : modules bout à bout pour former l'entonnoir de l'aire d'arrivée, de part et d'autre du portique d'arrivée (Art Bible §28).
- Hauteur 1,1 m (≈ 3,9 studs) : se lit depuis la caméra de construction sans masquer les skieurs.
