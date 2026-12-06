# Fiche d'import — Transat de terrasse (`MET_Decor_Deckchair_A`)

Lot **P2** · famille `decor` · généré le 2026-12-06 par `tools/blender/build_assets.py` (deckchair).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/deckchair.blend` |
| Export | `assets/models/decor/deckchair.fbx` (24 Ko) — aperçu `deckchair_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . deckchair` |
| Triangles (FBX relu) | **124** (budget 600) — OK |
| Dimensions (m) | 0,64 × 1,19 × 0,74 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 2,29 × 4,26 × 2,64 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **2,29 × 2,64 × 4,26 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 3 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_Deckchair_A_Fabric` | 12 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Decor_Deckchair_A_FabricCream` | 12 | Fabric | #EDE3CF | non | toiles claires : transats, banderoles |
| `MET_Decor_Deckchair_A_WoodLight` | 100 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Toile crème à bande rouge, cadre en bois ; pour la terrasse du café (niv. 2) et les futurs hôtels.
