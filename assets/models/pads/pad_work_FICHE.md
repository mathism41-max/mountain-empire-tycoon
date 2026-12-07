# Fiche d'import — Plaque d'Émile, chantier (8 × 8 studs) (`MET_Pad_Work`)

Lot **P5** · famille `pads` · généré le 2026-12-07 par `tools/blender/build_assets.py` (pad_work).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/pads/pad_work.blend` |
| Export | `assets/models/pads/pad_work.fbx` (47 Ko) — aperçu `pad_work_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . pad_work` |
| Triangles (FBX relu) | **676** (budget 1000) — OK |
| Dimensions (m) | 2,78 × 2,52 × 1,56 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 9,92 × 9,00 × 5,56 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **9,92 × 5,56 × 9,00 studs** (tolérance ± 2 %) |
| Origine | centre du dessous de la dalle (0,25 stud sous la neige une fois posée) ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 6 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Pad_Work_Cage` | 204 | Metal | #2A2D33 | non | cage de lanterne (fer, sans collision) |
| `MET_Pad_Work_Iron` | 184 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Pad_Work_Light` | 24 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Pad_Work_Ring` | 48 | Neon | #6EE09A | non | anneau d'etat des plaques d'achat (couleur posee par le code) |
| `MET_Pad_Work_Timber` | 48 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Pad_Work_WoodLight` | 168 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Plaque d'Émile (planche 50, DEC-050, Art Bible §29) : dalle **carrée** de planches cerclée de fer, coins rivetés, anneau d'état en retrait du bord, lanterne sur poteau. Texte, icône, prix et tampon « Émile » : SurfaceGui sur la face du dessus de `_WoodLight` (aucun texte modélisé, aucun « ALPIKA »).
- **Pose** : le bas du modèle (min Z = 0) est **0,25 stud sous la neige** : le dessus du bois sort de 0,15 stud, le cadre de fer de 0,19 stud, le poteau de 4 studs. Cette jupe cache les petits creux du terrain.
- **États (couleurs posées localement par le client, aucune SurfaceAppearance)** — `_WoodLight` : verrouillée #7C879B, à acheter #8A5A34, achetée #B9824F ; `_Ring` (Neon) : masqué (Transparency 1) si verrouillée, Or #FFC857 à 0,6 si trop cher, `Pine` #6EE09A qui respire (0,1 ↔ 0,35, 1,6 s) si disponible, `Lantern` #FFB65C opaque pendant le maintien ; `_Light` : Neon #FFB65C allumée, Glass #2B3A4F éteinte.
- L'anneau est fait de 4 bandes qui s'engagent sous les coins de fer : il ne se voit qu'entre les coins, comme sur la planche (liseré sur chaque bord).
- Une seule `PointLight` par plaque (#FFB65C, portée 12, luminosité 1,5), seulement pour « disponible » et « maintien » : la parenter à `_Light` (petit plus) ou à une Attachment au point indiqué dans les repères (chantier).
- PadService : cloner ce modèle (ReplicatedStorage) au lieu de la Part « Plate » ; PrimaryPart = `_WoodLight` (centre de la dalle). PadGuide : rayon « sur la plaque » = demi-côté + 1 (4 studs petit plus, 5 studs chantier).
- Chantier (`Work`) : 2 lanternes aux coins **arrière** (−Y Blender = +Z Roblox), hors de la dalle. `_Light` regroupe les 2 verres : une seule PointLight à poser sur une Attachment (repères), ou au centre de `_Light` (entre les deux lanternes, à 4,71 studs). Budget : dalle ≤ 500 + 2 lanternes ≤ 250.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `lanterne 1` : centre du verre (PointLight) à x = -4,57, y = -4,57, z = 4,71 studs (Blender) = Roblox (-4,57 ; 4,71 ; +4,57) depuis le centre du dessous de la dalle
- `lanterne 2` : centre du verre (PointLight) à x = +4,57, y = -4,57, z = 4,71 studs (Blender) = Roblox (+4,57 ; 4,71 ; +4,57) depuis le centre du dessous de la dalle
- `dalle` : 8 × 8 studs ; dessus du bois z ≈ 0,40, dessus du cadre z = 0,44, coins z = 0,50 (+ rivets 0,05) ; bois (SurfaceGui, face Top de `_WoodLight`) 7,50 × 7,50 studs
- `anneau` : 4 bandes de 5,10 × 0,45 studs entre les coins (bord extérieur à 0,30 du bord de la dalle), dessus à z = 0,45 ; visible sur 5,0 studs par côté
