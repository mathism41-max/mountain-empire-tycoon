# Fiche d'import — Sapin, petit (3 m) (`MET_Tree_Fir_S`)

Lot **P1** · famille `vegetation` · généré le 2026-12-06 par `tools/blender/build_assets.py` (fir_s).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/vegetation/fir_s.blend` |
| Export | `assets/models/vegetation/fir_s.fbx` (29 Ko) — aperçu `fir_s_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . fir_s` |
| Triangles (FBX relu) | **270** (budget 1000) — OK |
| Dimensions (m) | 1,62 × 1,68 × 3,07 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 5,77 × 6,01 × 10,96 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **5,77 × 10,96 × 6,01 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du tronc ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Tree_Fir_S_Bark` | 28 | Wood | #4A3222 | oui | troncs, souches, buches |
| `MET_Tree_Fir_S_Fir` | 88 | Grass | #1F3B2D | non | aiguilles de sapin |
| `MET_Tree_Fir_S_Snow` | 154 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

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
