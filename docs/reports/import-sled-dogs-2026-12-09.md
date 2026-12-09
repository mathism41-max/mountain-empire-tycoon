# Import — Chiens de traîneau du Refuge de la forêt — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Chiens de traîneau du **Refuge de la forêt** (morceau 6, chenil : repères `Dog_1` à `Dog_8`). Modélisés par l'Art (aucune ressource extérieure) : un chien nordique stylisé (façon husky, aucune race ni marque copiée), 3 poses statiques. Niches, gamelles, ligne d'attache, botte de paille, tonneau et traîneau sont **déjà dans le chenil** (`MET_Refuge_06_Kennel`) : rien à ajouter.
Méthode : corps fondu (metaball) réduit par un Decimate symétrique, robe en 2 MeshParts recolorables, collier et harnais en coques qui épousent le corps (`tools/blender/dog_kit.py`).
Échelle : 1,75 stud au garrot (0,49 m), soit un tiers de l'avatar de 5 studs (chien un peu grandi pour la lecture).

## Fichiers

- Script : `tools/blender/model_sled_dogs.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_sled_dogs.py -- . [--no-render]`
- Source : `assets/blender/animals/sled_dogs.blend`
- Export : `assets/models/animals/sled_dog_lying.fbx` (62 Ko) → `MET_Animal_SledDog_Lying`
- Export : `assets/models/animals/sled_dog_sitting.fbx` (61 Ko) → `MET_Animal_SledDog_Sitting`
- Export : `assets/models/animals/sled_dog_standing.fbx` (78 Ko) → `MET_Animal_SledDog_Standing`
- Image de contrôle : `assets/models/animals/sled_dogs_sheet.png`
- Image de contrôle : `assets/models/animals/sled_dogs_robes.png`
- Image de contrôle : `assets/models/animals/sled_dogs_chenil.png`
- Finition Studio : `tools/blender/finish_sled_dogs_studio.luau` (généré, non exécuté)

## `MET_Animal_SledDog_Lying`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **790** (budget 900) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,65 × 1,88 × 3,34 studs** (0,46 × 0,53 × 0,94 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Animal_SledDog_Lying_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Animal_SledDog_Lying_DogCoat` | 226 | Fabric | #5A6068 | — |
| `MET_Animal_SledDog_Lying_DogLight` | 367 | Fabric | #EEE9E0 | — |
| `MET_Animal_SledDog_Lying_DogNose` | 120 | SmoothPlastic | #1E1B1A | — |
| `MET_Animal_SledDog_Lying_Fabric` | 69 | Fabric | #C8282E | — |

Pièces nommées pour le code :
- Corps : 552 triangles (metaball réduit). `DogCoat` = robe (couleur posée par le code, voir « Robes »), `DogLight` = masque, ventre, pattes, intérieur des oreilles ; `DogNose` = truffe et yeux ; `Fabric` = collier rouge.
- Repère `Head` (centre du crâne, regard vers −Z) : pour un petit mouvement de tête par le code (facultatif).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Head` | (0,00 ; 1,38 ; -1,04) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_Animal_SledDog_Sitting`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **783** (budget 900) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,74 × 2,87 × 2,46 studs** (0,49 × 0,80 × 0,69 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Animal_SledDog_Sitting_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Animal_SledDog_Sitting_DogCoat` | 252 | Fabric | #5A6068 | — |
| `MET_Animal_SledDog_Sitting_DogLight` | 334 | Fabric | #EEE9E0 | — |
| `MET_Animal_SledDog_Sitting_DogNose` | 120 | SmoothPlastic | #1E1B1A | — |
| `MET_Animal_SledDog_Sitting_Fabric` | 69 | Fabric | #C8282E | — |

Pièces nommées pour le code :
- Corps : 560 triangles (metaball réduit). `DogCoat` = robe (couleur posée par le code, voir « Robes »), `DogLight` = masque, ventre, pattes, intérieur des oreilles ; `DogNose` = truffe et yeux ; `Fabric` = collier rouge.
- Repère `Head` (centre du crâne, regard vers −Z) : pour un petit mouvement de tête par le code (facultatif).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Head` | (0,00 ; 2,36 ; -0,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_Animal_SledDog_Standing`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1009** (budget 1100) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **0,89 × 2,59 × 3,59 studs** (0,25 × 0,73 × 1,01 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Animal_SledDog_Standing_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Animal_SledDog_Standing_DogCoat` | 217 | Fabric | #5A6068 | — |
| `MET_Animal_SledDog_Standing_DogLight` | 373 | Fabric | #EEE9E0 | — |
| `MET_Animal_SledDog_Standing_DogNose` | 120 | SmoothPlastic | #1E1B1A | — |
| `MET_Animal_SledDog_Standing_Fabric` | 89 | Fabric | #C8282E | — |
| `MET_Animal_SledDog_Standing_Harness_Brass` | 28 | Metal | #B08D57 | — |
| `MET_Animal_SledDog_Standing_Harness_Fabric` | 174 | Fabric | #C8282E | — |

Pièces nommées pour le code :
- Corps : 560 triangles (metaball réduit). `DogCoat` = robe (couleur posée par le code, voir « Robes »), `DogLight` = masque, ventre, pattes, intérieur des oreilles ; `DogNose` = truffe et yeux ; `Fabric` = collier rouge.
- Repère `Head` (centre du crâne, regard vers −Z) : pour un petit mouvement de tête par le code (facultatif).
- Groupe `Harness` (harnais rouge à anneau de laiton, **caché par défaut** par la finition) : le code l'affiche pour les chiens attelés au traîneau ; repère `Tug` = anneau de trait (départ de la ligne).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Head` | (0,00 ; 2,08 ; -1,16) | LookVector (0 ; 0 ; -1) |
| `Tug` | (0,00 ; 1,84 ; 0,45) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Pose | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Animal_SledDog_Lying` | couché (sphinx, tête levée) | 1,65 × 1,88 × 3,34 | 790 / 900 | 5 |
| `MET_Animal_SledDog_Sitting` | assis | 1,74 × 2,87 × 2,46 | 783 / 900 | 5 |
| `MET_Animal_SledDog_Standing` | debout (harnais facultatif) | 0,89 × 2,59 × 3,59 | 1009 / 1100 | 7 |

## Robes

Couleur de la pièce `DogCoat` (et de `DogLight`) posée par le code, une robe par chien (variété sans nouveau modèle) :

| Robe | `DogCoat` | `DogLight` |
|---|---|---|
| Gris loup | #5A6068 | #EEE9E0 |
| Noir et blanc | #2E3136 | #EEE9E0 |
| Cuivre | #8A5333 | #F1E6D6 |
| Sable | #8C7A63 | #EFE7DA |

## Disposition au chenil

Les repères `Dog_1` à `Dog_8` du morceau 6 du Refuge (`MET_Refuge_06_Kennel`) sont **déplacés** pour ces modèles (script `model_refuge_foret.py`, fiche `import-refuge-foret-2026-12-09.md` régénérée) : les anciens (chiens face à −X entre la ligne et les niches) faisaient entrer l'arrière-train dans les niches.

| Repère | Position Roblox (studs, repère du pivot du chalet) | Regard | Pose proposée |
|---|---|---|---|
| `Dog_1` | (30,50 ; 0,00 ; 23,30) | LookVector (-1 ; 0 ; 0) | `MET_Animal_SledDog_Sitting` |
| `Dog_2` | (29,95 ; 0,00 ; 15,60) | LookVector (-1 ; 0 ; 0) | `MET_Animal_SledDog_Lying` |
| `Dog_3` | (30,50 ; 0,00 ; 10,30) | LookVector (-1 ; 0 ; 0) | `MET_Animal_SledDog_Sitting` |
| `Dog_4` | (29,95 ; 0,00 ; 3,80) | LookVector (-1 ; 0 ; 0) | `MET_Animal_SledDog_Lying` |
| `Dog_5` | (30,40 ; 0,00 ; 19,50) | LookVector (0 ; 0 ; -1) | `MET_Animal_SledDog_Standing` |
| `Dog_6` | (30,40 ; 0,00 ; 13,00) | LookVector (0 ; 0 ; -1) | `MET_Animal_SledDog_Sitting` |
| `Dog_7` | (30,40 ; 0,00 ; 6,75) | LookVector (0 ; 0 ; -1) | `MET_Animal_SledDog_Standing` |
| `Dog_8` | (30,40 ; 0,00 ; -0,75) | LookVector (0 ; 0 ; -1) | `MET_Animal_SledDog_Lying` |

Pose par le code (Lead) : `dog:PivotTo(kennel.Markers.Dog_n.WorldCFrame)` (le pivot du chien est au sol, au centre de son emprise ; il regarde vers −Z, comme les repères). Planche `sled_dogs_chenil.png`.

## Animation

Les 3 poses sont **statiques** (aucun os). Pour le chenil, c'est suffisant (chiens au repos ; le code peut ajouter un léger mouvement de tête au repère `Head` ou un souffle par `Model:ScaleTo`).
**Animation squelettique souhaitable pour l'attelage** (balade du traîneau, 8 € : chiens qui courent devant le traîneau) : un chien qui glisse sans bouger les pattes se verra. Proposition : un 4e modèle « course » avec armature (≈ 12 os : colonne, cou, tête, 4 × 2 pattes, queue) et un cycle de galop de 0,5 s, exporté en FBX skinné ; il faut publier l'animation sur le compte du créateur (action manuelle) et l'accord du créateur. À décider par le Studio Director ; en attendant, attelage possible avec la pose debout + harnais et un rebond vertical par le code.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Animals`) :
   - `FinishImport { name = "MET_Animal_SledDog_Lying", folder = "Animals", x = 1.65, y = 1.88, z = 3.34, parts = 5 }`
   - `FinishImport { name = "MET_Animal_SledDog_Sitting", folder = "Animals", x = 1.74, y = 2.87, z = 2.46, parts = 5 }`
   - `FinishImport { name = "MET_Animal_SledDog_Standing", folder = "Animals", x = 0.89, y = 2.59, z = 3.59, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_sled_dogs_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `DogCoat`, `DogLight`, `DogNose`, `Brass` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Robe sans texture (2 couleurs franches) : bord du masque en escalier fin à 1 stud, assumé (style « réaliste stylisé »).
- Pas d'animation (voir « Animation »).
- Ombrage continu entre `DogCoat` et `DogLight` grâce aux normales personnalisées (présentes dans les FBX relus par Blender) ; leur prise en compte par l'importeur de Roblox n'est **pas vérifiée** : sinon, fine arête d'ombrage à la frontière des couleurs (à regarder sur les captures d'import).
- 8 chiens × ≈ 800 triangles ≈ 6 400 triangles pour le chenil complet : le code peut n'en poser que 4 hors de la vue proche.
