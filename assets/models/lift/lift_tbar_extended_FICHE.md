# Fiche d'import — Téléski, perche (archet) déployée (`MET_Lift_TBar_Extended`)

Lot **P1** · famille `lift` · généré le 2026-12-06 par `tools/blender/build_assets.py` (lift_tbar_extended).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/lift/lift_tbar_extended.blend` |
| Export | `assets/models/lift/lift_tbar_extended.fbx` (28 Ko) — aperçu `lift_tbar_extended_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . lift_tbar_extended` |
| Triangles (FBX relu) | **200** (budget 800) — OK |
| Dimensions (m) | 1,00 × 0,32 × 4,79 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 3,57 × 1,14 × 17,12 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **3,57 × 17,12 × 1,14 studs** (tolérance ± 2 %) |
| Origine | modèle positionné comme en service : pince à 5,5 m, barre à 0,75 m du sol ; min Z = 0,705 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 4 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Lift_TBar_Extended_Iron` | 44 | Metal | #2A2D33 | non | fer forge, poulies, quincaillerie |
| `MET_Lift_TBar_Extended_Red` | 44 | SmoothPlastic | #C8282E | non | rouge signaletique : filets, secours, enseignes |
| `MET_Lift_TBar_Extended_Rubber` | 56 | Rubber | #1C1C1E | non | pneus, galets de poulie |
| `MET_Lift_TBar_Extended_Steel` | 56 | Metal | #8E959C | non | pylones, charpentes de gare (gris acier) |

## Collisions

- Décor sans collision : **CanCollide = false**, CanTouch = false, CanQuery = false sur toutes les pièces.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (le propriétaire, avec le 3D Importer — décision D7)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus.
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Me dire « importé » : je compare la Size du Model au tableau (± 2 %).

## Notes

- Version tractant un skieur (brin montant). Le code déplace le Model le long du câble ; aucune physique.
- Pas de texte ni de logo sur l'enrouleur.

## Repères pour le code (mètres, repère Blender ; studs = m / 0,28)

- `accroche` : point d'accroche au câble = haut du modèle (pince), à 5.5 m au-dessus du sol en position de service
- `barre` : barre en T à 0.75 m du sol (skieur tracté)
