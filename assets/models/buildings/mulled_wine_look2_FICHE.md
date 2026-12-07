# Fiche d'import — Stand de vin chaud, version 2 (bois et détails) (`MET_Bld_MulledWine_A_Look2`)

Lot **V1** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (mulled_wine_look2).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/mulled_wine_look2.blend` |
| Export | `assets/models/buildings/mulled_wine_look2.fbx` (80 Ko) — aperçu `mulled_wine_look2_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . mulled_wine_look2` |
| Triangles (FBX relu) | **920** (budget 2000) — OK |
| Dimensions (m) | 3,92 × 3,36 × 2,90 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 14,00 × 12,00 × 10,36 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **14,00 × 10,36 × 12,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 14 × 12 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 12 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Bld_MulledWine_A_Look2_Fabric` | 12 | Fabric | #C8282E | non | toiles rouges : parasols, drapeaux, banderoles |
| `MET_Bld_MulledWine_A_Look2_Glass` | 24 | SmoothPlastic | #FFB65C | non | fenetres eclairees (Neon la nuit) |
| `MET_Bld_MulledWine_A_Look2_Iron` | 186 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Bld_MulledWine_A_Look2_Light` | 32 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Bld_MulledWine_A_Look2_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Bld_MulledWine_A_Look2_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_MulledWine_A_Look2_Snow` | 188 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Bld_MulledWine_A_Look2_SnowShade` | 30 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Bld_MulledWine_A_Look2_Timber` | 156 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Bld_MulledWine_A_Look2_Wine` | 28 | SmoothPlastic | #5A1A26 | non | vin chaud dans le chaudron |
| `MET_Bld_MulledWine_A_Look2_WoodDark` | 56 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Bld_MulledWine_A_Look2_WoodLight` | 76 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- **Version 2 « bois et détails »** (DEC-056, Art Bible §32) de `MET_Bld_MulledWine_A` : même emprise, même pivot, même silhouette ; matières Roblox et couleurs de la palette, détails modélisés simples, sans guirlande ni ampoule, environ la moitié des triangles de la version 3.
- Branchement (Lead) : `lookAssets[2] = { "Buildings/MET_Bld_MulledWine_A_Look2" }` ; la version 3 reste `Buildings/MET_Bld_MulledWine_A`.
- **Aucun texte en géométrie** : panneau vierge `MET_Bld_MulledWine_A_Look2_Sign_WoodLight`, face avant vers −Z Roblox ; le mot vient d'un SurfaceGui (ajouter une entrée `signs` avec ce nom de pièce).
- Mêmes clés solides que la version 3 (`solidParts` inchangé : le suffixe `_WoodDark`, `_Stone`, `_SnowPack`, `_WoodLight` est reconnu par `BuildingModels.IsSolidPart`).
- Modèle **recentré** : boîte englobante centrée sur le pivot, comme la version 3.
- Gardé : chalet-comptoir à pignon vers l'allée, volet relevé en auvent avec neige et lambrequin rouge, fenêtres chaudes sur les côtés, chaudron sur trépied et braises, une étagère, tonneau, panneau au pignon, lanterne. Retiré : guirlandes et ampoules, tasses, bouteilles, ardoise, bûches, louche, biseaux.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Bld_MulledWine_A_Look2_Sign_WoodLight`, centre (+0,00 ; +7,25 ; -2,12), 4,6 × 1,2 studs, face vers −Z (pignon)
- `Cauldron (Roblox, studs)` : centre de la surface du vin : (+4,30 ; +2,69 ; -4,75) (comme la version 3)
