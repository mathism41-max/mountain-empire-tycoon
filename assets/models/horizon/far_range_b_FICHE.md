# Fiche d'import — Chaîne lointaine B : trois pics larges (`MET_Horizon_FarRange_B`)

Lot **P3** · famille `horizon` · généré le 2026-12-07 par `tools/blender/build_assets.py` (far_range_b).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/horizon/far_range_b.blend` |
| Export | `assets/models/horizon/far_range_b.fbx` (47 Ko) — aperçu `far_range_b_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . far_range_b` |
| Triangles (FBX relu) | **946** (budget 1000) — OK |
| Dimensions (m) | 560,00 × 130,00 × 318,36 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2000,00 × 464,29 × 1137,00 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2000,00 × 1137,00 × 464,29 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Horizon_FarRange_B_RockFar` | 644 | SmoothPlastic | #4E596B | non | roche lointaine (ardoise bleutee, DEC-046) |
| `MET_Horizon_FarRange_B_SnowFar` | 302 | SmoothPlastic | #DCE6F3 | non | neige lointaine |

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
- Chaîne lointaine très bas poly, vue de face seulement (face avant vers +Y Blender = −Z Roblox ; volume fermé depuis la v2, dos muré). Module de 560 m (2 000 studs, sous la limite de 2 048) ; les deux bouts retombent à zéro : on peut superposer et chevaucher les modules librement, sur deux rangs (3 000 et 5 000 studs), en alternant A et B et en les tournant de ±15°.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `horizon_v2` : relief fermé (RockFar) + neige en surcouche relevée de 3.36 m (SnowFar) ; 478 triangles de dessus, 302 triangles de neige
