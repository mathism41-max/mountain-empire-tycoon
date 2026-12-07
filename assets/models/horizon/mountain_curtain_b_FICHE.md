# Fiche d'import — Rideau de montagnes d'horizon, module B (`MET_Horizon_Curtain_B`)

Lot **P3** · famille `horizon` · généré le 2026-12-07 par `tools/blender/build_assets.py` (mountain_curtain_b).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/horizon/mountain_curtain_b.blend` |
| Export | `assets/models/horizon/mountain_curtain_b.fbx` (79 Ko) — aperçu `mountain_curtain_b_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . mountain_curtain_b` |
| Triangles (FBX relu) | **1835** (budget 2000) — OK |
| Dimensions (m) | 560,00 × 140,00 × 227,28 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2000,00 × 500,00 × 811,72 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2000,00 × 811,72 × 500,00 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Horizon_Curtain_B_RockFar` | 1400 | SmoothPlastic | #4E596B | non | roche lointaine (ardoise bleutee, DEC-046) |
| `MET_Horizon_Curtain_B_SnowFar` | 435 | SmoothPlastic | #DCE6F3 | non | neige lointaine |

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
- Module de 560 m (2 000 studs) : la limite Roblox de 2 048 studs par MeshPart est respectée. Les deux bouts ont le même profil : A et B se raccordent dans n'importe quel ordre (A-B-A-B…), en rotation 0°. Face avant vers +Y Blender (−Z Roblox) ; volume fermé depuis la v2 (dos et bouts murés).

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `horizon_v2` : relief fermé (RockFar) + neige en surcouche relevée de 3.36 m (SnowFar) ; 1120 triangles de dessus, 435 triangles de neige
