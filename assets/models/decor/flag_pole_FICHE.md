# Fiche d'import — Mât et drapeau de la station (`MET_Decor_FlagPole_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (flag_pole).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/flag_pole.blend` |
| Export | `assets/models/decor/flag_pole.fbx` (34 Ko) — aperçu `flag_pole_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . flag_pole` |
| Triangles (FBX relu) | **236** (budget 800) — OK |
| Dimensions (m) | 1,79 × 0,50 × 6,32 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 6,39 × 1,79 × 22,57 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **6,39 × 22,57 × 1,79 studs** (tolérance ± 2 %) |
| Origine | au sol, au pied du mât ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 5 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_FlagPole_A_Concrete` | 36 | Concrete | #9A9A96 | oui | socles de pylones et de gares |
| `MET_Decor_FlagPole_A_Fabric` | 52 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Decor_FlagPole_A_Steel` | 36 | Metal | #8E959C | oui | pylones, charpentes de gare (gris acier) |
| `MET_Decor_FlagPole_A_White` | 48 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Decor_FlagPole_A_Yellow` | 64 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Drapeau rouge à chevron blanc (motif original, évoque un sommet) ; peut porter le logo blanc de la station plus tard (DEC-006).
