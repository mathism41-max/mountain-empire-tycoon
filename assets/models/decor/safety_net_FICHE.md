# Fiche d'import — Filet de sécurité rouge, module 5 m (`MET_Decor_SafetyNet_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (safety_net).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/safety_net.blend` |
| Export | `assets/models/decor/safety_net.fbx` (29 Ko) — aperçu `safety_net_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . safety_net` |
| Triangles (FBX relu) | **474** (budget 1200) — OK |
| Dimensions (m) | 5,10 × 0,12 × 2,15 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 18,21 × 0,43 × 7,68 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **18,21 × 7,68 × 0,43 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du module ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_SafetyNet_A_Red` | 348 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Decor_SafetyNet_A_Snow` | 42 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Decor_SafetyNet_A_Steel` | 84 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Filet rouge (accent signalétique) maillé par barreaux fins, lisible de loin ; poteaux aux bouts.
- Module de 5 m (≈ 17,9 studs). CanCollide recommandé sur le filet (il retient les skieurs).
