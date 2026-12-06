# Fiche d'import — Fanion de piste (`MET_Sign_Pennant_A`)

Lot **P1** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (piste_pennant).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/piste_pennant.blend` |
| Export | `assets/models/signage/piste_pennant.fbx` (20 Ko) — aperçu `piste_pennant_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . piste_pennant` |
| Triangles (FBX relu) | **112** (budget 300) — OK |
| Dimensions (m) | 0,53 × 0,07 × 1,57 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 1,89 × 0,27 × 5,59 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **1,89 × 5,59 × 0,27 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied de la hampe ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 2 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_Pennant_A_Accent` | 36 | SmoothPlastic | #2F6FD6 | non | couleur de la piste, posee par le code |
| `MET_Sign_Pennant_A_White` | 76 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Fanion triangulaire légèrement ondulé ; `_Accent` coloré par le code comme le jalon.
- Sert aussi d'aperçu des points de tracé (départ, arrivée) pendant la pose de piste (DEC-018).
