# Fiche d'import — Fanions, version 1 (blocs) (`MET_Decor_Bunting_A_Look1`)

Lot **V1** · famille `decor` · généré le 2026-12-07 par `tools/blender/build_assets.py` (bunting_look1).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/decor/bunting_look1.blend` |
| Export | `assets/models/decor/bunting_look1.fbx` (32 Ko) — aperçu `bunting_look1_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . bunting_look1` |
| Triangles (FBX relu) | **168** (budget 200) — OK |
| Dimensions (m) | 3,36 × 0,56 × 1,82 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 12,00 × 2,00 × 6,50 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **12,00 × 6,50 × 2,00 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 12 × 2 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 5 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Decor_Bunting_A_Look1_PisteBlue` | 36 | SmoothPlastic | #2F6FD6 | oui | panneau piste bleue |
| `MET_Decor_Bunting_A_Look1_PisteGreen` | 36 | SmoothPlastic | #2FA84F | oui | panneau piste verte |
| `MET_Decor_Bunting_A_Look1_PisteRed` | 36 | SmoothPlastic | #D63A3A | oui | panneau piste rouge |
| `MET_Decor_Bunting_A_Look1_Timber` | 12 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Decor_Bunting_A_Look1_WoodLight` | 48 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Genre de décor `Bunting` (fanions, bouton `DecorBunting` du Réveil, emplacement `Bunting1`). **Emprise proposée : 12 × 2 studs** (à déclarer dans `Config/Buildings` par le Lead). Pivot au sol au centre, la guirlande court selon X.
- Couleurs : celles des pistes (vert, bleu, rouge), jamais de jaune (Art Bible §20, planche 42). Aucun texte.
- Décor fin : seuls les poteaux sont solides (`_WoodLight`, `_Bark`, `_Timber`) ; fanions, corde, neige et ampoules traversables.
- **Version 1 « blocs »** : poteaux carrés, corde droite, 9 fanions carrés. Fourni pour que le Lead n'ait pas à dessiner ce genre neuf en Parts ; un greybox en code reste possible (mêmes cotes : poteaux 0,5 × 6,5 studs à x = ±5,5, corde à 6 studs).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.00 (boîte englobante centrée sur le pivot)
