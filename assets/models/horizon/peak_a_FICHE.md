# Fiche d'import — Sommet lointain A : corne pyramidale (`MET_Horizon_Peak_A`)

Lot **P3** · famille `horizon` · généré le 2026-12-07 par `tools/blender/build_assets.py` (peak_a).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/horizon/peak_a.blend` |
| Export | `assets/models/horizon/peak_a.fbx` (105 Ko) — aperçu `peak_a_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . peak_a` |
| Triangles (FBX relu) | **3037** (budget 4000) — OK |
| Dimensions (m) | 500,00 × 500,00 × 357,00 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1785,71 × 1785,71 × 1275,00 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1785,71 × 1275,00 × 1785,71 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre de la base ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Horizon_Peak_A_RockFar` | 1998 | SmoothPlastic | #4E596B | non | roche lointaine (ardoise bleutee, DEC-046) |
| `MET_Horizon_Peak_A_SnowFar` | 1039 | SmoothPlastic | #DCE6F3 | non | neige lointaine |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Décor lointain sans collision : à placer à 1 500 studs ou plus du joueur, derrière le massif, dans la brume de l'Atmosphere (perspective bleutée). Matières `RockFar`/`SnowFar` en SmoothPlastic, couleurs désaturées exprès : ne pas mettre Rock/Snow (bruit de texture inutile à cette distance).
- Silhouette de corne à trois arêtes, repère visuel principal de l'horizon.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `horizon_v2` : relief fermé (RockFar) + neige en surcouche relevée de 3.00 m (SnowFar) ; 1857 triangles de dessus, 1039 triangles de neige
