# Fiche d'import — Falaise modulaire A (`MET_Nature_Cliff_A`)

Lot **P3** · famille `cliffs` · généré le 2026-12-06 par `tools/blender/build_assets.py` (cliff_a).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/cliffs/cliff_a.blend` |
| Export | `assets/models/cliffs/cliff_a.fbx` (59 Ko) — aperçu `cliff_a_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . cliff_a` |
| Triangles (FBX relu) | **920** (budget 2000) — OK |
| Dimensions (m) | 12,00 × 7,95 × 12,22 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 42,86 × 28,40 × 43,63 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **42,86 × 43,63 × 28,40 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Nature_Cliff_A_Rock` | 709 | Rock | #7A7D84 | oui | rochers, falaises proches |
| `MET_Nature_Cliff_A_Snow` | 211 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Module de 12 m (≈ 42,9 studs) de large sur 10 m de haut : paroi périodique, A et B se raccordent sur X. Face rocheuse vers +Y Blender (−Z Roblox), dos ouvert à enfoncer dans le Terrain. Vires horizontales où la neige se pose. Collision : CollisionFidelity = Default (décomposition) si un avatar peut l'approcher, sinon CanCollide = false.
