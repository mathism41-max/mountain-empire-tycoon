# Fiche d'import — Casiers à skis, version 2 (bois et détails) (`MET_Bld_SkiLockers_A_Look2`)

Lot **V1** · famille `buildings` · généré le 2026-12-07 par `tools/blender/build_assets.py` (ski_lockers_look2).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/buildings/ski_lockers_look2.blend` |
| Export | `assets/models/buildings/ski_lockers_look2.fbx` (64 Ko) — aperçu `ski_lockers_look2_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . ski_lockers_look2` |
| Triangles (FBX relu) | **674** (budget 1200) — OK |
| Dimensions (m) | 3,36 × 1,68 × 2,37 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 12,00 × 6,00 × 8,45 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **12,00 × 8,45 × 6,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 12 × 6 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 11 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Bld_SkiLockers_A_Look2_Iron` | 150 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Bld_SkiLockers_A_Look2_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Bld_SkiLockers_A_Look2_PisteBlue` | 12 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Bld_SkiLockers_A_Look2_Red` | 12 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Bld_SkiLockers_A_Look2_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Bld_SkiLockers_A_Look2_Snow` | 42 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Bld_SkiLockers_A_Look2_SnowShade` | 30 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Bld_SkiLockers_A_Look2_Stone` | 12 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Bld_SkiLockers_A_Look2_Timber` | 192 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Bld_SkiLockers_A_Look2_WoodDark` | 36 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Bld_SkiLockers_A_Look2_WoodLight` | 132 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- **Version 2 « bois et détails »** (DEC-056, Art Bible §32) de `MET_Bld_SkiLockers_A` : même emprise, même pivot, même silhouette ; matières Roblox et couleurs de la palette, détails modélisés simples, sans guirlande ni ampoule, environ la moitié des triangles de la version 3.
- Branchement (Lead) : `lookAssets[2] = { "Buildings/MET_Bld_SkiLockers_A_Look2" }` ; la version 3 reste `Buildings/MET_Bld_SkiLockers_A`.
- **Aucun texte en géométrie** : panneau vierge `MET_Bld_SkiLockers_A_Look2_Sign_WoodLight`, face avant vers −Z Roblox ; le mot vient d'un SurfaceGui (ajouter une entrée `signs` avec ce nom de pièce).
- Mêmes clés solides que la version 3 (`solidParts` inchangé : le suffixe `_WoodDark`, `_Stone`, `_SnowPack`, `_WoodLight` est reconnu par `BuildingModels.IsSolidPart`).
- Modèle **recentré** : boîte englobante centrée sur le pivot, comme la version 3.
- Gardé : socle de pierre, caisson, 10 portes, auvent en appentis enneigé, banc, skis rouges et bleus au pignon (signe distinctif), panneau, lanterne. Retiré : fentes d'aération, plaques de fer, montants entre les portes, bâtons, la moitié des chevrons.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : panneau `MET_Bld_SkiLockers_A_Look2_Sign_WoodLight`, centre (+0,00 ; +6,68 ; -2,62), 3,4 × 0,75 studs, face vers −Z
