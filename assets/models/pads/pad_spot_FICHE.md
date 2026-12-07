# Fiche d'import — Plaque d'emplacement (8 × 8 studs, pupitre au plan d'Émile) (`MET_Pad_Spot_A`)

Lot **P6** · famille `pads` · généré le 2026-12-07 par `tools/blender/build_assets.py` (pad_spot).

Statut : **généré** et **exporté** (Blender 5.3 headless) ; FBX **relu** dans une scène vide (triangles et dimensions ci-dessous mesurés sur le FBX relu). **Pas encore importé dans Studio.**

| Élément | Valeur |
|---|---|
| Source | `assets/blender/pads/pad_spot.blend` |
| Export | `assets/models/pads/pad_spot.fbx` (63 Ko) — aperçu `pad_spot_preview.png` |
| Reproduire | `blender --background --factory-startup --python tools/blender/build_assets.py -- . pad_spot` |
| Triangles (FBX relu) | **928** (budget 1500) — OK |
| Dimensions (m) | 2,78 × 2,52 × 1,56 (largeur X × profondeur Y × hauteur Z Blender) |
| Dimensions (studs, 1 stud = 0,28 m) | 9,92 × 9,00 × 5,56 |
| **Size attendue dans Studio** (X, Y hauteur, Z) | **9,92 × 5,56 × 9,00 studs** (tolérance ± 2 %) |
| Origine | centre du dessous de la dalle (0,25 stud sous la neige une fois posée) ; min Z = -0,000 m |
| Orientation | façade / avant côté **+Y Blender = −Z Roblox** (LookVector), comme les greybox de `BuildingModels` |
| Maillages | 8 objets (un par matière), UV en projection boîte (1 UV = 2 m), pas d'os, pas d'animation |

## Pièces (une MeshPart par matière)

| MeshPart | Triangles | Material Roblox | Color | CanCollide | Usage |
|---|---|---|---|---|---|
| `MET_Pad_Spot_A_Cage` | 204 | Metal | #2A2D33 | non | cage de lanterne (fer, sans collision) |
| `MET_Pad_Spot_A_Iron` | 208 | Metal | #2A2D33 | oui | fer forge, poulies, quincaillerie |
| `MET_Pad_Spot_A_Light` | 24 | Neon | #FFB65C | non | ampoules, bandeaux lumineux |
| `MET_Pad_Spot_A_Paper` | 12 | SmoothPlastic | #EDE3CF | non | papier creme du plan d'Emile (plaque d'emplacement) |
| `MET_Pad_Spot_A_Pencil` | 88 | SmoothPlastic | #4A4F57 | non | traits de crayon (graphite) sur le plan d'Emile |
| `MET_Pad_Spot_A_Ring` | 48 | Neon | #6EE09A | non | anneau d'etat des plaques d'achat (couleur posee par le code) |
| `MET_Pad_Spot_A_Timber` | 176 | Wood | #4A3020 | oui | poutres, portes, poteaux sombres |
| `MET_Pad_Spot_A_WoodLight` | 168 | Wood | #8A5A34 | oui | balcons, cadres, mobilier |

## Collisions

- Pièces solides : **CollisionFidelity = Default (décomposition convexe : une MeshPart par matière regroupe des éléments éloignés, une boîte englobante bloquerait les passages)** (le plus léger qui suffit) ; pièces décoratives (neige, vitres, toiles, lumières) : CanCollide = false.
- Le jeu teste les chevauchements sur l'emprise de `Config/Buildings` (pas sur le maillage) : la collision du mesh ne sert qu'aux avatars.

## Import (Studio Director, DEC-025)

1. Dans **MET_Sandbox** (jamais le vrai jeu) : Accueil → Importer 3D → choisir le `.fbx` ci-dessus (envoi Open Cloud depuis Studio, un seul envoi par objet, aucune clé dans les fichiers).
2. Réglages : unité du fichier **Mètre** (« Compteur » dans Studio) ; **Anchored** coché ; « Merge Meshes / Fusionner » **décoché** (une MeshPart par matière) ; pas de rig.
3. Sélectionner le Model importé, coller `tools/blender/apply_palette_studio.luau` dans la barre de commande : matières, couleurs, ancrage et collisions sont posés d'après le suffixe de chaque MeshPart.
4. Contrôle : comparer la Size du Model au tableau (± 2 %), puis captures en qualité haute et basse (éclairage Realistic).

## Notes

- Plaque d'emplacement (construction encadrée, DEC-051 ; `CONSTRUCTION_ENCADREE` §4.3 et §6.1, `REFONTE_UI` §9.5) : la plaque d'Émile 8 × 8 de `MET_Pad_Work` (même dalle, même anneau `_Ring`, mêmes 2 lanternes) **plus un pupitre** qui porte le plan d'Émile. Marcher dessus n'achète rien : l'invite dit `[Carré] Construire ici`. Aucun texte modélisé, aucun « ALPIKA ».
- **Pupitre** : au milieu du bord **arrière** (−Y Blender = +Z Roblox), entre les deux lanternes, plateau incliné à 55° tourné vers l'avant (l'allée). Écart assumé avec « au centre » de la spec : le centre de la dalle reste libre pour s'y tenir (le pupitre est solide) et le joueur arrive face au plan. Pièces : `_Timber` (pied en croix, poteau, plateau, rebord), `_Paper` (feuille crème), `_Pencil` (traits), clous dans `_Iron`.
- **Couleur du papier** : crème #EDE3CF (demande du Studio Director). La spec dit « feuille bleu-gris » : si le créateur la préfère, le code pose simplement `_Paper.Color` (par exemple #6E7F96) et `_Pencil.Color` = #F2F2EE (traits blancs de calque).
- **Pictogramme de la famille** : pas modélisé (une seule maquette pour toutes les familles). Le centre du cercle au crayon est libre : le code pose une Part transparente sur le plan du papier (repère `feuille` ci-dessous) avec un SurfaceGui Face = Front et l'icône dessinée en traits gris. Ne pas mettre le SurfaceGui sur `_Paper` : une MeshPart place le SurfaceGui sur sa boîte englobante (horizontale), pas sur la feuille inclinée.
- États (ceux des plaques d'achat, `PadRules`) : `_Ring` Pine #6EE09A qui respire si disponible, Or #FFC857 si trop cher ; pas de plaque si rien n'est constructible ici (pas d'état « verrouillée » à afficher). `_WoodLight` : #8A5A34 (à construire), puis la plaque s'enfonce avec son pupitre (même animation que les plaques d'achat). Le pupitre dépasse de la neige de 3,4 studs et les lanternes de 5,3 : si l'enfoncement reste court, finir par un fondu (Transparency), comme pour les lanternes de la plaque d'achat.
- **Orientation** : LookVector (−Z Roblox) vers **l'allée**, dos à l'emplacement : le joueur qui arrive par l'allée lit le plan. PrimaryPart = `_WoodLight` (centre de la dalle, inchangé par rapport à `MET_Pad_Work`).
- Lanternes, PointLight et pose : identiques à `MET_Pad_Work` (voir les notes reprises ci-dessous).
- **Pose** : le bas du modèle (min Z = 0) est **0,25 stud sous la neige** : le dessus du bois sort de 0,15 stud, le cadre de fer de 0,19 stud, le poteau de 4 studs. Cette jupe cache les petits creux du terrain.
- **États (couleurs posées localement par le client, aucune SurfaceAppearance)** — `_WoodLight` : verrouillée #7C879B, à acheter #8A5A34, achetée #B9824F ; `_Ring` (Neon) : masqué (Transparency 1) si verrouillée, Or #FFC857 à 0,6 si trop cher, `Pine` #6EE09A qui respire (0,1 ↔ 0,35, 1,6 s) si disponible, `Lantern` #FFB65C opaque pendant le maintien ; `_Light` : Neon #FFB65C allumée, Glass #2B3A4F éteinte.
- L'anneau est fait de 4 bandes qui s'engagent sous les coins de fer : il ne se voit qu'entre les coins, comme sur la planche (liseré sur chaque bord).
- Une seule `PointLight` par plaque (#FFB65C, portée 12, luminosité 1,5), seulement pour « disponible » et « maintien » : la parenter à `_Light` (petit plus) ou à une Attachment au point indiqué dans les repères (chantier).
- PadService : cloner ce modèle (ReplicatedStorage) au lieu de la Part « Plate » ; PrimaryPart = `_WoodLight` (centre de la dalle). PadGuide : rayon « sur la plaque » = demi-côté + 1 (4 studs petit plus, 5 studs chantier).

## Repères pour le code (repère Blender sauf mention « Roblox » ; unité indiquée sur la ligne, sinon mètres ; studs = m / 0,28)

- `lanterne 1` : centre du verre (PointLight) à x = -4,57, y = -4,57, z = 4,71 studs (Blender) = Roblox (-4,57 ; 4,71 ; +4,57) depuis le centre du dessous de la dalle
- `lanterne 2` : centre du verre (PointLight) à x = +4,57, y = -4,57, z = 4,71 studs (Blender) = Roblox (+4,57 ; 4,71 ; +4,57) depuis le centre du dessous de la dalle
- `dalle` : 8 × 8 studs ; dessus du bois z ≈ 0,40, dessus du cadre z = 0,44, coins z = 0,50 (+ rivets 0,05) ; bois (SurfaceGui, face Top de `_WoodLight`) 7,50 × 7,50 studs
- `anneau` : 4 bandes de 5,10 × 0,45 studs entre les coins (bord extérieur à 0,30 du bord de la dalle), dessus à z = 0,45 ; visible sur 5,0 studs par côté
- `feuille` : Part transparente de 2,08 × 1,40 × 0,05 studs (CanCollide/CanQuery/CanTouch false), centre Roblox (+0,00 ; +3,11 ; +2,34) depuis le centre du dessous de la dalle, orientation `CFrame.Angles(math.rad(35), 0, 0)` (LookVector = normale du papier), SurfaceGui Face = Front
- `cercle du plan` : centre Roblox (+0,00 ; +3,13 ; +2,36) (0,03 stud plus haut que le centre de la feuille, dans son plan), rayon intérieur ≈ 0,33 stud : pictogramme de 0,55 × 0,55 stud au plus
- `pupitre` : pied à Roblox (0 ; 0,40 ; +2,40) ; plateau 2,40 × 1,70 studs incliné à 55° ; bord haut à 3,69 studs au-dessus du dessous de la dalle
