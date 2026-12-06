# Fiche d'import — Panneau de piste noire (losange) (`MET_Sign_Piste_Black`)

Lot **P1** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (sign_piste_black).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/sign_piste_black.blend` |
| Export | `assets/models/signage/sign_piste_black.fbx` (27 Ko) — aperçu `sign_piste_black_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . sign_piste_black` |
| Triangles (FBX relu) | **124** (budget 600) — OK |
| Dimensions (m) | 0,58 × 0,12 × 1,93 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,07 × 0,41 × 6,87 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,07 × 6,87 × 0,41 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du poteau ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_Piste_Black_PisteBlack` | 28 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Sign_Piste_Black_Snow` | 44 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_Piste_Black_Steel` | 28 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Sign_Piste_Black_White` | 24 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Couleur ET symbole (vert = cercle, bleu = carré, rouge = triangle, noir = losange) pour les joueurs daltoniens ; même code dans l'interface et la carte (à transmettre à la skill UI/UX).
- Panneau orienté face à +Y Blender (−Z Roblox), symbole sur les deux faces.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `symbole` : losange blanc sur fond black (les deux faces)
