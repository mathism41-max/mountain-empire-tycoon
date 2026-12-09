# Fiche d'import : kit des animaux de décor (planche 163), 2026-12-09

Statut : **généré, exporté, FBX relus** (exécuté localement dans Blender 5.3). **Rien n'est importé** dans Studio. L'envoi des modèles, des images et des animations sur le compte du créateur se fera **seulement après son « oui » pour ce lot** (DEC-025) ; l'agent Art n'importe rien.

Décision : DEC-097 point 9 (le Creator Store gratuit n'avait rien d'utilisable ; l'Art modélise et anime). Script : `tools/blender/model_animals.py` ; fichier Blender : `assets/blender/animals/animals.blend` ; finition Studio : `tools/blender/finish_animals_studio.luau`.

Style : réaliste stylisé de l'Art Bible, **proportions vraies et taille réelle** (1 stud = 0,28 m ; un avatar de 5 studs = 1,40 m) ; la planche 163 sert de référence de couleurs et de poses, sans ses gros yeux de dessin animé. Aucune ressource extérieure : formes, couleurs du pelage et animations sont produites par le script.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Animal (taille réelle) | Size Studio X × Y × Z (studs) | Triangles maillage skinné / budget | Socle (triangles, MeshParts) | Os | Influences max | Image |
|---|---|---|---|---|---|---|---|
| `MET_Animal_Chamois` | chamois adulte : 0,75 m au garrot, 1,15 m du nez à la queue, cornes en crochet de 0,2 m | 2,92 × 5,32 × 4,04 | 1540 / 2500 | 116 (2) | 16 | 3 | `assets/textures/animals/MET_Animal_Chamois_Color.png` (512²) |
| `MET_Animal_Ibex` | bouquetin mâle : 0,9 m au garrot, 1,4 m de long, cornes en arc de 0,85 m à bourrelets | 4,03 × 6,43 × 4,76 | 2008 / 2500 | 108 (2) | 16 | 3 | `assets/textures/animals/MET_Animal_Ibex_Color.png` (512²) |
| `MET_Animal_Fox` | renard roux assis : 0,62 m jusqu'aux pointes des oreilles, queue de 0,4 m enroulée | 1,43 × 2,22 × 1,62 | 1312 / 2500 | 0 (0) | 11 | 3 | `assets/textures/animals/MET_Animal_Fox_Color.png` (512²) |
| `MET_Animal_Marmot` | marmotte des Alpes dressée : 0,49 m de haut, queue de 0,15 m | 2,15 × 2,20 × 1,80 | 860 / 2500 | 102 (2) | 7 | 2 | `assets/textures/animals/MET_Animal_Marmot_Color.png` (512²) |
| `MET_Animal_Birds` | 2 mésanges charbonnières et 1 rouge-gorge : 0,14 m du bec à la queue ; branche de 0,95 m | 3,51 × 1,10 × 1,80 | 1392 / 1500 | 221 (4) | 16 | 3 | `assets/textures/animals/MET_Animal_Birds_Color.png` (512²) |
| `MET_Animal_Owl` | chouette type harfang : 0,58 m de haut ; souche de 0,5 m | 2,04 × 3,93 × 1,67 | 1146 / 2500 | 132 (4) | 7 | 2 | `assets/textures/animals/MET_Animal_Owl_Color.png` (512²) |

Total : 8937 triangles (maillages + socles). Une MeshPart skinnée par animal ; socle = MeshParts fixes à matière de la palette (`Rock`, `Snow`, `Bark`, `WoodLight`, `Fir`, `SnowShade`), posées par `ApplyPalette`.

## Animations (une par fichier FBX, boucles)

| Animation | Fichier | Durée | Images (relues) |
|---|---|---|---|
| `MET_Anim_Chamois_Idle` | `assets/models/animals/anim_chamois_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] |
| `MET_Anim_Chamois_Look` | `assets/models/animals/anim_chamois_look.fbx` | 6,00 s (180 images à 30 i/s) | [[2, 182]] |
| `MET_Anim_Chamois_Ears` | `assets/models/animals/anim_chamois_ears.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |
| `MET_Anim_Ibex_Idle` | `assets/models/animals/anim_ibex_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] |
| `MET_Anim_Ibex_Look` | `assets/models/animals/anim_ibex_look.fbx` | 6,00 s (180 images à 30 i/s) | [[2, 182]] |
| `MET_Anim_Ibex_Ears` | `assets/models/animals/anim_ibex_ears.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |
| `MET_Anim_Fox_Idle` | `assets/models/animals/anim_fox_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] |
| `MET_Anim_Fox_Look` | `assets/models/animals/anim_fox_look.fbx` | 6,00 s (180 images à 30 i/s) | [[2, 182]] |
| `MET_Anim_Fox_Tail` | `assets/models/animals/anim_fox_tail.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |
| `MET_Anim_Marmot_Idle` | `assets/models/animals/anim_marmot_idle.fbx` | 3,00 s (90 images à 30 i/s) | [[2, 92]] |
| `MET_Anim_Marmot_Look` | `assets/models/animals/anim_marmot_look.fbx` | 6,00 s (180 images à 30 i/s) | [[2, 182]] |
| `MET_Anim_Marmot_Tail` | `assets/models/animals/anim_marmot_tail.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |
| `MET_Anim_Birds_Idle` | `assets/models/animals/anim_birds_idle.fbx` | 3,00 s (90 images à 30 i/s) | [[2, 92]] |
| `MET_Anim_Birds_Peck` | `assets/models/animals/anim_birds_peck.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |
| `MET_Anim_Birds_Flutter` | `assets/models/animals/anim_birds_flutter.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |
| `MET_Anim_Owl_Idle` | `assets/models/animals/anim_owl_idle.fbx` | 4,00 s (120 images à 30 i/s) | [[2, 122]] |
| `MET_Anim_Owl_Look` | `assets/models/animals/anim_owl_look.fbx` | 6,00 s (180 images à 30 i/s) | [[2, 182]] |
| `MET_Anim_Owl_Blink` | `assets/models/animals/anim_owl_blink.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] |

Contenu : `Idle` = respiration (tronc, cou, tête, oreilles) ; `Look` = tourner la tête d'un côté puis de l'autre ; `Ears` / `Tail` = coups d'oreilles ou de queue ; oiseaux : `Peck` (picorer à tour de rôle), `Flutter` (l'oiseau du milieu fait un petit envol en battant des ailes et se repose, les deux autres le regardent) ; chouette : `Look` (tête tournée à 95° puis à −80°), `Blink` (double clignement, paupières supérieures).
Les animations ne bougent que des rotations d'os (et la hauteur du corps pour l'envol) : pas d'échelle animée (non prise en charge par Roblox).

## Lignes FinishImport

```lua
FinishImport({ name = "MET_Animal_Chamois", folder = "Animals", x = 2.92, y = 5.32, z = 4.04, parts = 3 })
FinishImport({ name = "MET_Animal_Ibex", folder = "Animals", x = 4.03, y = 6.43, z = 4.76, parts = 3 })
FinishImport({ name = "MET_Animal_Fox", folder = "Animals", x = 1.43, y = 2.22, z = 1.62, parts = 1 })
FinishImport({ name = "MET_Animal_Marmot", folder = "Animals", x = 2.15, y = 2.2, z = 1.8, parts = 3 })
FinishImport({ name = "MET_Animal_Birds", folder = "Animals", x = 3.51, y = 1.1, z = 1.8, parts = 5 })
FinishImport({ name = "MET_Animal_Owl", folder = "Animals", x = 2.04, y = 3.93, z = 1.67, parts = 5 })
```

## Pièces et repères

- `MET_Animal_Chamois` : `MET_Animal_Chamois_Skin` (1540), `MET_Animal_Chamois_Socle_Rock` (80), `MET_Animal_Chamois_Socle_Snow` (36). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères : `HeadPoint`.
- `MET_Animal_Ibex` : `MET_Animal_Ibex_Skin` (2008), `MET_Animal_Ibex_Socle_Rock` (74), `MET_Animal_Ibex_Socle_Snow` (34). Os : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Ear.L`, `Ear.R`, `LegF1.L`, `LegF2.L`, `LegF1.R`, `LegF2.R`, `Tail`, `LegB1.L`, `LegB2.L`, `LegB1.R`, `LegB2.R`. Repères : `HeadPoint`.
- `MET_Animal_Fox` : `MET_Animal_Fox_Skin` (1312). Os : `Root`, `Body`, `Chest`, `Head`, `Ear.L`, `Ear.R`, `Leg.L`, `Leg.R`, `Tail1`, `Tail2`, `Tail3`. Repères : `HeadPoint`.
- `MET_Animal_Marmot` : `MET_Animal_Marmot_Skin` (860), `MET_Animal_Marmot_Socle_Rock` (66), `MET_Animal_Marmot_Socle_Snow` (36). Os : `Root`, `Body`, `Chest`, `Head`, `Arm.L`, `Arm.R`, `Tail`. Repères : `HeadPoint`.
- `MET_Animal_Birds` : `MET_Animal_Birds_Skin` (1392), `MET_Animal_Birds_Socle_Bark` (142), `MET_Animal_Birds_Socle_Fir` (45), `MET_Animal_Birds_Socle_Snow` (28), `MET_Animal_Birds_Socle_WoodLight` (6). Os : `Root`, `B1_Body`, `B1_Head`, `B1_Tail`, `B1_Wing.L`, `B1_Wing.R`, `B2_Body`, `B2_Head`, `B2_Tail`, `B2_Wing.L`, `B2_Wing.R`, `B3_Body`, `B3_Head`, `B3_Tail`, `B3_Wing.L`, `B3_Wing.R`. Repères : `Bird1`, `Bird2`, `Bird3`.
- `MET_Animal_Owl` : `MET_Animal_Owl_Skin` (1146), `MET_Animal_Owl_Socle_Bark` (72), `MET_Animal_Owl_Socle_Snow` (12), `MET_Animal_Owl_Socle_SnowShade` (38), `MET_Animal_Owl_Socle_WoodLight` (10). Os : `Root`, `Body`, `Head`, `Lid.L`, `Lid.R`, `Wing.L`, `Wing.R`. Repères : `HeadPoint`.

Collisions : **aucune** (décor traversable ; pas de dossier `Colliders`).

## Procédure d'import (Studio Director, après le « oui » du créateur)

1. Envoyer les 6 images `assets/textures/animals/MET_Animal_*_Color.png` (type Image) et noter les IDs dans la table `TEXTURES` de `finish_animals_studio.luau`.
2. Envoyer les 6 modèles `assets/models/animals/<animal>.fbx` (type Model, un envoi chacun), insérer dans `MET_ImportStaging`, `FinishImport` (lignes ci-dessus, dossier `Animals`), puis la finition sur la sélection : TextureID, `AnimationController` + `Animator`, repères, tout ancré et sans collision.
3. Animations : pour chaque animal, ouvrir l'éditeur d'animation sur le modèle, **Importer depuis un FBX** chaque fichier `anim_<animal>_<action>.fbx`, régler **Looped** et la priorité `Idle` (Action pour `Peck`, `Flutter`, `Blink`), puis **publier** sous le nom `MET_Anim_<Animal>_<Action>` sur le compte du créateur (accord requis). Le code (Lead) joue `Idle` en boucle et les autres au hasard toutes les 6 à 15 s, seulement à moins de 80 studs.
4. Captures en qualité haute et basse, éclairage Realistic, à côté d'un avatar (`adaptations-roblox-realisme` §5).

## À vérifier à l'import (non vérifié ici)

- Le sens des os et l'échelle du squelette importé (FBX en mètres, `FBX_SCALE_UNITS` comme le reste du projet) : première fois qu'un modèle skinné du projet est importé ; vérifier sur le chamois avant les 5 autres.
- La lecture d'une animation FBX par l'éditeur d'animation (os appariés par nom) ; si l'import d'animation échoue, les clés sont simples à refaire à la main dans l'éditeur (tableau ci-dessus).
- La taille réelle rend les oiseaux petits (0,5 stud) : si le créateur les veut plus visibles, `Model:ScaleTo(1,5)` sur le modèle entier (os compris).

## Planches

- `assets/models/animals/animals_sheet.png`
- `assets/models/animals/animals_closeups.png`
- `assets/models/animals/animals_poses.png`

## Limites

- Rien d'importé, aucune capture Studio ; animations vérifiées seulement dans Blender (poses clés sur la planche `animals_poses.png`).
- Pelage peint (image 512² par animal, bruit de poil et motifs) : pas de poils en géométrie, pas de carte de normales (budget PS5 ; TextureID seule).
- Aucun son (à proposer : cris discrets, battements d'ailes, à la charge du son et de ui-ux).
