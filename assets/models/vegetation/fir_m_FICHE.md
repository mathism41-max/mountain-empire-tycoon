# Fiche d'import — Sapin, moyen (5 m, référence du jeu) (`MET_Tree_Fir_M`)

Lot **P1** · famille `vegetation` · généré le 2026-12-06 par `tools/blender/build_assets.py` (fir_m).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/vegetation/fir_m.blend` |
| Export | `assets/models/vegetation/fir_m.fbx` (31 Ko) — aperçu `fir_m_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . fir_m` |
| Triangles (FBX relu) | **336** (budget 1200) — OK |
| Dimensions (m) | 2,98 × 2,82 × 5,07 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 10,64 × 10,08 × 18,11 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **10,64 × 18,11 × 10,08 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du tronc ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Tree_Fir_M_Bark` | 28 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Tree_Fir_M_Fir` | 110 | Grass | #1F3B2D | non | aiguilles de sapin |
| `MET_Tree_Fir_M_Snow` | 198 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Silhouette en couronnes dentelées (bord en étoile), neige sur chaque étage. La couronne déborde de l'emprise de 6 × 6 studs : sans gêne (le jeu teste l'emprise du tronc), mais on peut proposer 8 × 8 au Lead Luau.
- Hauteur 5 m ≈ 18 studs : identique à la greybox.
