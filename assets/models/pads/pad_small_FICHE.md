# Fiche d'import — Plaque d'Émile, petit plus (6 × 6 studs) (`MET_Pad_Small`)

Lot **P5** · famille `pads` · généré le 2026-12-07 par `tools/blender/build_assets.py` (pad_small).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/pads/pad_small.blend` |
| Export | `assets/models/pads/pad_small.fbx` (43 Ko) — aperçu `pad_small_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . pad_small` |
| Triangles (FBX relu) | **490** (budget 650) — OK |
| Dimensions (m) | 1,96 × 1,96 × 1,56 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 7,00 × 7,00 × 5,56 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **7,00 × 5,56 × 7,00 studs** (tolérance ± 2 %) |
| Origine | centre du dessous de la dalle (0,25 stud sous la neige une fois posée) ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 6 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Pad_Small_Cage` | 102 | Metal | #2A2D33 | non | cage de lanterne (fer, sans collision) |
| `MET_Pad_Small_Iron` | 184 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Pad_Small_Light` | 12 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Pad_Small_Ring` | 48 | Neon | #6EE09A | non | anneau d'etat des plaques d'achat (couleur posee par le code) |
| `MET_Pad_Small_Timber` | 24 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Pad_Small_WoodLight` | 120 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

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
- Petit plus (`Small`) : 1 lanterne au coin **arrière droit** vu de l'avant (−X, −Y Blender = −X, +Z Roblox), à 0,8 stud du coin, hors de la dalle. Budget : dalle ≤ 400 + lanterne ≤ 250.

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `lanterne` : centre du verre (PointLight) à x = -3,57, y = -3,57, z = 4,71 studs (Blender) = Roblox (-3,57 ; 4,71 ; +3,57) depuis le centre du dessous de la dalle
- `dalle` : 6 × 6 studs ; dessus du bois z ≈ 0,40, dessus du cadre z = 0,44, coins z = 0,50 (+ rivets 0,05) ; bois (SurfaceGui, face Top de `_WoodLight`) 5,50 × 5,50 studs
- `anneau` : 4 bandes de 3,70 × 0,35 studs entre les coins (bord extérieur à 0,30 du bord de la dalle), dessus à z = 0,45 ; visible sur 3,6 studs par côté
