# Fiche d'import — Panneau d'accueil, version 2 (bois et détails) (`MET_Sign_Welcome_A_Look2`)

Lot **V1** · famille `signage` · généré le 2026-12-07 par `tools/blender/build_assets.py` (welcome_sign_look2).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/welcome_sign_look2.blend` |
| Export | `assets/models/signage/welcome_sign_look2.fbx` (53 Ko) — aperçu `welcome_sign_look2_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . welcome_sign_look2` |
| Triangles (FBX relu) | **478** (budget 800) — OK |
| Dimensions (m) | 2,52 × 0,63 × 2,67 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 9,00 × 2,26 × 9,54 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **9,00 × 9,54 × 2,26 studs** (tolérance ± 2 %) |
| Emprise du jeu (`Config/Buildings`) | 9 × 2.5 studs — tient dans l’emprise |
| Origine | au sol, au centre de l'emprise ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 8 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_Welcome_A_Look2_Iron` | 42 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Sign_Welcome_A_Look2_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Sign_Welcome_A_Look2_Roof` | 88 | Slate | #3B3F46 | oui | rives et sous-faces de toit |
| `MET_Sign_Welcome_A_Look2_Sign_WoodLight` | 44 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |
| `MET_Sign_Welcome_A_Look2_Snow` | 116 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_Welcome_A_Look2_SnowShade` | 60 | Snow | #C9D6EA | non | neige a l'ombre, congeres |
| `MET_Sign_Welcome_A_Look2_Stone` | 24 | Cobblestone | #8C8C88 | oui | soubassements, cheminees |
| `MET_Sign_Welcome_A_Look2_Timber` | 92 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Objet fixe `WelcomeSign` (panneau d'accueil « Faire venir du monde », `CounterService`, emplacement `ValleyTemplate.Spots.WelcomeSign`). Le greybox actuel : poteau 1,5 × 7,5 studs et planche 7,5 × 3,5 studs à 5 studs.
- Branchement (Lead) : modèle `Signage/MET_Sign_Welcome_A_Look2` pour la version 2 (pivot au sol au centre, face vers −Z, comme `rot = 0` de l'emplacement). Version 3 (`MET_Sign_Welcome_A`) : lot V3.
- **Aucun texte en géométrie** : planche vierge `MET_Sign_Welcome_A_Look2_Sign_WoodLight` (6,8 × 3,0 studs, épaisse : les deux faces sont nues ; le texte peut être posé devant (−Z) et derrière (+Z) par SurfaceGui).
- Collision : poteaux, socles et planche solides (Default) ; toit, neige, lanterne traversables.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `Recentrage (studs, repère Blender)` : x -0.00 ; y -0.05 (boîte englobante centrée sur le pivot)
- `Sign (Roblox, studs)` : planche `MET_Sign_Welcome_A_Look2_Sign_WoodLight`, centre (+0,00 ; +5,40 ; +0,05), 6,8 × 3,0 studs, face avant vers −Z
