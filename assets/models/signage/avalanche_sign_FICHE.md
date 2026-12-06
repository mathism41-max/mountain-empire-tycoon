# Fiche d'import — Panneau de risque d'avalanche et drapeau à damier (`MET_Sign_Avalanche_A`)

Lot **P4** · famille `signage` · généré le 2026-12-06 par `tools/blender/build_assets.py` (avalanche_sign).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/signage/avalanche_sign.blend` |
| Export | `assets/models/signage/avalanche_sign.fbx` (48 Ko) — aperçu `avalanche_sign_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . avalanche_sign` |
| Triangles (FBX relu) | **396** (budget 1000) — OK |
| Dimensions (m) | 2,55 × 0,45 × 3,22 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 9,11 × 1,60 × 11,50 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **9,11 × 11,50 × 1,60 studs** (tolérance ± 2 %) |
| Origine | au sol, au centre du panneau ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 8 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Sign_Avalanche_A_Orange` | 12 | SmoothPlastic | #E8772E | oui | filets a neige, carotte |
| `MET_Sign_Avalanche_A_PisteBlack` | 56 | SmoothPlastic | #1A1A1A | oui | panneau piste noire |
| `MET_Sign_Avalanche_A_PisteGreen` | 12 | SmoothPlastic | #2FA84F | oui | panneau piste verte |
| `MET_Sign_Avalanche_A_Red` | 12 | SmoothPlastic | #C8282E | oui | rouge signaletique : filets, secours, enseignes |
| `MET_Sign_Avalanche_A_Snow` | 116 | Snow | #F4F7FB | non | neige au soleil : toits, chapeaux de neige |
| `MET_Sign_Avalanche_A_White` | 20 | SmoothPlastic | #F2F2EE | non | pictogrammes, bandes |
| `MET_Sign_Avalanche_A_WoodDark` | 120 | WoodPlanks | #6B4528 | oui | bardage de chalet |
| `MET_Sign_Avalanche_A_Yellow` | 48 | SmoothPlastic | #F2C230 | oui | canon a neige, signalisation |

## Collisions

- Pièces solides : **CollisionFidelity = Box** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Échelle de 1 à 5 en cinq carrés de couleur (vert, jaune, orange, rouge, noir), pictogramme de montagne, drapeau à damier jaune et noir sur son mât. Aucun texte en géométrie : niveau du jour et légende en SurfaceGui (zone blanche libre sous le pictogramme, face +Y Blender = −Z Roblox).
- À placer au départ des remontées d'altitude et près de la station météo.
