# Fiche d'import — Cinématique « L'héritage d'Émile » (DEC-109), lot `heritage_cine`, 2026-12-09

Statut : **généré, exporté, FBX relu** dans Blender 5.3 (exécuté localement, `tools/blender/model_heritage_cine.py`). **Rien n'est importé dans Studio**, rien n'est vérifié en jeu. Import par le Studio Director **après le « oui » du créateur pour ce lot** (DEC-025, skill `import-blender-roblox`).

Reproduire : `blender --background --factory-startup --python tools/blender/model_heritage_cine.py -- .`

- Source : `assets/blender/heritage_cine/heritage_cine.blend` ; exports `assets/models/heritage_cine/*.fbx` (+ `_parts.json`, `rig_*.json`).
- Image à envoyer (1) : `assets/textures/heritage_cine/MET_Cine_Characters_Color.png` (512 × 512, PNG, couleurs unies à grain léger, peinte en numpy : aucune IA, aucune image d'un autre jeu). Partagée par les 3 personnages.
- Planches (avatar de 5 studs) : `assets/models/heritage_cine/heritage_cine_sheet.png` (vignettes), `heritage_cine_plans.png` (poses R15 des plans 3, 4, 5, 8, faites dans Blender pour le contrôle), `heritage_cine_closeups.png` (boulon neuf et rouillé, levier neuf et rouillé, mains, fenêtre).
- Finitions Studio : `tools/blender/finish_heritage_cine_studio.luau` (accessoires : sans collision, `_Anchor` invisible, SurfaceAppearance déjà envoyées sur `_WoodDark` / `_WoodLight`, repères `Markers`, attributs, vitre transparente) et `tools/blender/finish_heritage_cine_rigs_studio.luau` (rigs R15).
- **Réutilisé, rien de neuf** : banc du plan 4 = `MET_KitV_Bench_Wood` (kit village, déjà importé, asset 102617734002409, assise à 1,75 stud, repères `Seat_1` / `Seat_2`). Le téléski de jeu, la gare historique (`MET_Heritage_OldStation`) et la poulie tordue (`MET_Story_Pulley_Bent`) n'ont ni gros plan de boulon ni levier : d'où les pièces de gros plan ci-dessous.

**Total du lot : 9 modèles, 20445 triangles, 93 MeshParts** (dont 5 `_Anchor` invisibles de 8 triangles), 1 image.

| Modèle | Rôle (plans) | Triangles / budget | MeshParts | Size attendue (studs, X × Y × Z) | FBX |
|---|---|---|---|---|---|
| `MET_Char_EmileOld_R15` | Émile âgé, tenue actuelle (manteau anthracite, bonnet marine, écharpe rouge sur le nez) | 3856 / 4000 | 15 | 1,81 × 5,60 × 1,23 | `assets/models/heritage_cine/emile_old_r15.fbx` (161 Ko) |
| `MET_Char_EmileYoung_R15` | Émile jeune, moniteur des années 90 (anorak rouge à empiècement blanc, cheveux foncés, lunettes) | 3348 / 4000 | 15 | 1,81 × 5,51 × 1,15 | `assets/models/heritage_cine/emile_young_r15.fbx` (144 Ko) |
| `MET_Char_ChildPerche_R15` | Enfant de 8 à 10 ans en combinaison de ski colorée, skis courts (perche du plan 3) | 3492 / 4000 | 15 | 1,25 × 4,21 × 3,30 | `assets/models/heritage_cine/child_perche_r15.fbx` (148 Ko) |
| `MET_Cine_Pulley_New` | Poulie du téléski, neuve (passé, plan 3) : roue Ø 2,40 m, boulon héros sur le rayon avant | 2672 / 4000 | 7 | 9,20 × 5,20 × 17,20 | `assets/models/heritage_cine/pulley_new.fbx` (107 Ko) |
| `MET_Cine_Pulley_Rusty` | Poulie du téléski, rouillée et enneigée (présent, plans 6 et 7) | 3536 / 4000 | 10 | 9,20 × 5,20 × 17,20 | `assets/models/heritage_cine/pulley_rusty.fbx` (144 Ko) |
| `MET_Cine_Lever_New` | Levier de commande dans la cabane de la gare, neuf (plan 5) | 1164 / 3000 | 9 | 6,80 × 8,00 × 7,20 | `assets/models/heritage_cine/lever_new.fbx` (74 Ko) |
| `MET_Cine_Lever_Rusty` | Levier de commande, rouillé, neige entrée par la fenêtre (plan 7) | 1293 / 3000 | 10 | 6,80 × 8,00 × 7,20 | `assets/models/heritage_cine/lever_rusty.fbx` (81 Ko) |
| `MET_Cine_ChaletWindow_Lit` | Fenêtre éclairée du vieux chalet, silhouette d'Émile (plan 8) | 752 / 2000 | 8 | 8,00 × 8,00 × 3,60 | `assets/models/heritage_cine/chalet_window_lit.fbx` (59 Ko) |
| `MET_Cine_Perche_New` | Perche à assiette d'époque, neuve (plan 3, l'enfant) | 332 / 800 | 4 | 0,80 × 18,21 × 0,90 | `assets/models/heritage_cine/perche_new.fbx` (34 Ko) |

## Lignes `FinishImport`

```
FinishImport { name = "MET_Char_EmileOld_R15", folder = "Characters", x = 1.81, y = 5.6, z = 1.23, parts = 15 }
FinishImport { name = "MET_Char_EmileYoung_R15", folder = "Characters", x = 1.81, y = 5.51, z = 1.15, parts = 15 }
FinishImport { name = "MET_Char_ChildPerche_R15", folder = "Characters", x = 1.25, y = 4.21, z = 3.3, parts = 15 }
FinishImport { name = "MET_Cine_Pulley_New", folder = "Cinematic", x = 9.2, y = 5.2, z = 17.2, parts = 7 }
FinishImport { name = "MET_Cine_Pulley_Rusty", folder = "Cinematic", x = 9.2, y = 5.2, z = 17.2, parts = 10 }
FinishImport { name = "MET_Cine_Lever_New", folder = "Cinematic", x = 6.8, y = 8.0, z = 7.2, parts = 9 }
FinishImport { name = "MET_Cine_Lever_Rusty", folder = "Cinematic", x = 6.8, y = 8.0, z = 7.2, parts = 10 }
FinishImport { name = "MET_Cine_ChaletWindow_Lit", folder = "Cinematic", x = 8.0, y = 8.0, z = 3.6, parts = 8 }
FinishImport { name = "MET_Cine_Perche_New", folder = "Cinematic", x = 0.8, y = 18.21, z = 0.9, parts = 4, groundOffset = 1.5 }
```

Le dossier `ReplicatedStorage.MET_Assets.Cinematic` n'existe peut-être pas : le créer avant (FinishImport ne le crée pas). `Characters` existe (Émile et Marcel du lot P7 y sont rangés, `docs/reports/import-p7-2026-12-07.md`).

## Personnages R15 (`Characters`)

- **Forme** : 15 MeshParts aux noms R15, **sans squelette ni peau** (« R15 rigide », comme les rigs du Rig Builder de Studio). La finition crée `HumanoidRootPart`, `Humanoid` (R15) + `Animator`, les 15 `Motor6D` standard (`Root`, `Waist`, `Neck`, `Left/RightShoulder`, `Elbow`, `Wrist`, `Hip`, `Knee`, `Ankle`) et leurs `RigAttachment`. → Animables dans l'**éditeur d'animation de Studio** (DEC-109) ; les animations R15 de Roblox (marche, attente) s'y appliquent aussi, les noms étant standard.
- **Même base pour les deux Émile** : mêmes articulations au millimètre (`rig_emile_old_r15.json` = `rig_emile_young_r15.json` pour les positions) → une animation faite sur l'un joue sur l'autre.
- **Articulations sans trou** : chaque membre finit par une calotte centrée sur l'articulation ; le manteau d'Émile âgé est coupé en deux pans portés par les cuisses (assis sur le banc, il suit la jambe).
- **Couleurs** : atlas `MET_Cine_Characters_Color.png` posé en `TextureID` (couleur blanche) ; matière par pièce (peau `SmoothPlastic`, laines et tissus `Fabric`, cuir `Leather`). Tant que `ATLAS` est vide dans la finition, les pièces gardent la couleur de la palette (une seule couleur par membre).
- **Pas de doigts** : R15 n'a pas d'articulation de doigt ; gants et moufle ont les doigts légèrement repliés (prise du boulon, du levier, de la perche). Gros plan des mains : à cadrer sur la prise, pas sur les doigts.
- **Visage** : Émile âgé garde « jamais de visage » (bonnet bas, écharpe sur le nez, yeux seuls) ; Émile jeune a des lunettes de soleil enveloppantes ; l'enfant un masque de ski. Aucun logo, aucune marque (DEC-050).
- Collisions : aucune (accessoires locaux de cinématique). `Massless`, membres non ancrés (Motor6D), racine ancrée.

### `MET_Char_EmileOld_R15` — Émile âgé, tenue actuelle (manteau anthracite, bonnet marine, écharpe rouge sur le nez)

| MeshPart (après finition) | Nom dans le FBX | Triangles | Matière | Size (studs) |
|---|---|---|---|---|
| `Head` | `MET_Char_EmileOld_R15_Head_Skin` | 872 | SmoothPlastic | 0,67 × 1,08 × 0,85 |
| `UpperTorso` | `MET_Char_EmileOld_R15_UpperTorso_WoolCharcoal` | 552 | Fabric | 1,28 × 1,39 × 0,92 |
| `LowerTorso` | `MET_Char_EmileOld_R15_LowerTorso_WoolCharcoal` | 248 | Fabric | 1,19 × 0,89 × 0,88 |
| `LeftUpperArm` | `MET_Char_EmileOld_R15_LeftUpperArm_WoolCharcoal` | 136 | Fabric | 0,43 × 1,28 × 0,44 |
| `LeftLowerArm` | `MET_Char_EmileOld_R15_LeftLowerArm_WoolCharcoal` | 116 | Fabric | 0,36 × 1,01 × 0,37 |
| `LeftHand` | `MET_Char_EmileOld_R15_LeftHand_Leather` | 256 | Leather | 0,30 × 0,79 × 0,41 |
| `RightUpperArm` | `MET_Char_EmileOld_R15_RightUpperArm_WoolCharcoal` | 136 | Fabric | 0,43 × 1,28 × 0,44 |
| `RightLowerArm` | `MET_Char_EmileOld_R15_RightLowerArm_WoolCharcoal` | 116 | Fabric | 0,36 × 1,01 × 0,37 |
| `RightHand` | `MET_Char_EmileOld_R15_RightHand_Leather` | 256 | Leather | 0,30 × 0,79 × 0,41 |
| `LeftUpperLeg` | `MET_Char_EmileOld_R15_LeftUpperLeg_WoolCharcoal` | 272 | Fabric | 0,78 × 1,73 × 1,00 |
| `LeftLowerLeg` | `MET_Char_EmileOld_R15_LeftLowerLeg_WoolNavy` | 176 | Fabric | 0,40 × 1,63 × 0,52 |
| `LeftFoot` | `MET_Char_EmileOld_R15_LeftFoot_Leather` | 136 | Leather | 0,37 × 0,57 × 0,98 |
| `RightUpperLeg` | `MET_Char_EmileOld_R15_RightUpperLeg_WoolCharcoal` | 272 | Fabric | 0,78 × 1,73 × 1,00 |
| `RightLowerLeg` | `MET_Char_EmileOld_R15_RightLowerLeg_WoolNavy` | 176 | Fabric | 0,40 × 1,63 × 0,52 |
| `RightFoot` | `MET_Char_EmileOld_R15_RightFoot_Leather` | 136 | Leather | 0,37 × 0,57 × 0,98 |

Articulations (studs, repère Roblox du pivot au sol entre les pieds ; HipHeight 2,00) : `Root` (0,00 ; 3,00 ; 0,00), `Waist` (0,00 ; 3,41 ; 0,00), `Neck` (0,00 ; 4,68 ; 0,00), `LeftShoulder` (-0,65 ; 4,48 ; 0,00), `LeftElbow` (-0,71 ; 3,57 ; 0,02), `LeftWrist` (-0,76 ; 2,73 ; 0,00), `RightShoulder` (0,65 ; 4,48 ; 0,00), `RightElbow` (0,71 ; 3,57 ; 0,02), `RightWrist` (0,76 ; 2,73 ; 0,00), `LeftHip` (-0,31 ; 2,86 ; 0,00), `LeftKnee` (-0,33 ; 1,59 ; -0,02), `LeftAnkle` (-0,34 ; 0,30 ; 0,04), `RightHip` (0,31 ; 2,86 ; 0,00), `RightKnee` (0,33 ; 1,59 ; -0,02), `RightAnkle` (0,34 ; 0,30 ; 0,04)

### `MET_Char_EmileYoung_R15` — Émile jeune, moniteur des années 90 (anorak rouge à empiècement blanc, cheveux foncés, lunettes)

| MeshPart (après finition) | Nom dans le FBX | Triangles | Matière | Size (studs) |
|---|---|---|---|---|
| `Head` | `MET_Char_EmileYoung_R15_Head_Skin` | 920 | SmoothPlastic | 0,67 × 0,99 × 0,83 |
| `UpperTorso` | `MET_Char_EmileYoung_R15_UpperTorso_Fabric` | 376 | Fabric | 1,28 × 1,48 × 0,83 |
| `LowerTorso` | `MET_Char_EmileYoung_R15_LowerTorso_Fabric` | 220 | Fabric | 1,17 × 0,96 × 0,84 |
| `LeftUpperArm` | `MET_Char_EmileYoung_R15_LeftUpperArm_Fabric` | 136 | Fabric | 0,43 × 1,28 × 0,44 |
| `LeftLowerArm` | `MET_Char_EmileYoung_R15_LeftLowerArm_Fabric` | 116 | Fabric | 0,36 × 1,01 × 0,37 |
| `LeftHand` | `MET_Char_EmileYoung_R15_LeftHand_Gear` | 216 | Fabric | 0,22 × 0,66 × 0,41 |
| `RightUpperArm` | `MET_Char_EmileYoung_R15_RightUpperArm_Fabric` | 136 | Fabric | 0,43 × 1,28 × 0,44 |
| `RightLowerArm` | `MET_Char_EmileYoung_R15_RightLowerArm_Fabric` | 116 | Fabric | 0,36 × 1,01 × 0,37 |
| `RightHand` | `MET_Char_EmileYoung_R15_RightHand_Gear` | 216 | Fabric | 0,22 × 0,66 × 0,41 |
| `LeftUpperLeg` | `MET_Char_EmileYoung_R15_LeftUpperLeg_Gear` | 136 | Fabric | 0,58 × 1,74 × 0,63 |
| `LeftLowerLeg` | `MET_Char_EmileYoung_R15_LeftLowerLeg_Gear` | 176 | Fabric | 0,40 × 1,63 × 0,52 |
| `LeftFoot` | `MET_Char_EmileYoung_R15_LeftFoot_Leather` | 136 | Leather | 0,37 × 0,57 × 0,98 |
| `RightUpperLeg` | `MET_Char_EmileYoung_R15_RightUpperLeg_Gear` | 136 | Fabric | 0,58 × 1,74 × 0,63 |
| `RightLowerLeg` | `MET_Char_EmileYoung_R15_RightLowerLeg_Gear` | 176 | Fabric | 0,40 × 1,63 × 0,52 |
| `RightFoot` | `MET_Char_EmileYoung_R15_RightFoot_Leather` | 136 | Leather | 0,37 × 0,57 × 0,98 |

Articulations (studs, repère Roblox du pivot au sol entre les pieds ; HipHeight 2,00) : `Root` (0,00 ; 3,00 ; 0,00), `Waist` (0,00 ; 3,41 ; 0,00), `Neck` (0,00 ; 4,68 ; 0,00), `LeftShoulder` (-0,65 ; 4,48 ; 0,00), `LeftElbow` (-0,71 ; 3,57 ; 0,02), `LeftWrist` (-0,76 ; 2,73 ; 0,00), `RightShoulder` (0,65 ; 4,48 ; 0,00), `RightElbow` (0,71 ; 3,57 ; 0,02), `RightWrist` (0,76 ; 2,73 ; 0,00), `LeftHip` (-0,31 ; 2,86 ; 0,00), `LeftKnee` (-0,33 ; 1,59 ; -0,02), `LeftAnkle` (-0,34 ; 0,30 ; 0,04), `RightHip` (0,31 ; 2,86 ; 0,00), `RightKnee` (0,33 ; 1,59 ; -0,02), `RightAnkle` (0,34 ; 0,30 ; 0,04)

### `MET_Char_ChildPerche_R15` — Enfant de 8 à 10 ans en combinaison de ski colorée, skis courts (perche du plan 3)

| MeshPart (après finition) | Nom dans le FBX | Triangles | Matière | Size (studs) |
|---|---|---|---|---|
| `Head` | `MET_Char_ChildPerche_R15_Head_Skin` | 948 | SmoothPlastic | 0,55 × 1,07 × 0,68 |
| `UpperTorso` | `MET_Char_ChildPerche_R15_UpperTorso_Jacket` | 340 | Fabric | 0,92 × 0,94 × 0,60 |
| `LowerTorso` | `MET_Char_ChildPerche_R15_LowerTorso_Jacket` | 220 | Fabric | 0,79 × 0,66 × 0,56 |
| `LeftUpperArm` | `MET_Char_ChildPerche_R15_LeftUpperArm_Jacket` | 136 | Fabric | 0,32 × 0,90 × 0,33 |
| `LeftLowerArm` | `MET_Char_ChildPerche_R15_LeftLowerArm_Jacket` | 116 | Fabric | 0,27 × 0,70 × 0,27 |
| `LeftHand` | `MET_Char_ChildPerche_R15_LeftHand_Beanie` | 216 | Fabric | 0,17 × 0,45 × 0,31 |
| `RightUpperArm` | `MET_Char_ChildPerche_R15_RightUpperArm_Jacket` | 136 | Fabric | 0,32 × 0,90 × 0,33 |
| `RightLowerArm` | `MET_Char_ChildPerche_R15_RightLowerArm_Jacket` | 116 | Fabric | 0,27 × 0,70 × 0,27 |
| `RightHand` | `MET_Char_ChildPerche_R15_RightHand_Beanie` | 216 | Fabric | 0,17 × 0,45 × 0,31 |
| `LeftUpperLeg` | `MET_Char_ChildPerche_R15_LeftUpperLeg_Jacket` | 136 | Fabric | 0,44 × 1,22 × 0,48 |
| `LeftLowerLeg` | `MET_Char_ChildPerche_R15_LeftLowerLeg_Jacket` | 156 | Fabric | 0,31 × 1,14 × 0,39 |
| `LeftFoot` | `MET_Char_ChildPerche_R15_LeftFoot_Helmet` | 232 | SmoothPlastic | 0,28 × 0,57 × 3,30 |
| `RightUpperLeg` | `MET_Char_ChildPerche_R15_RightUpperLeg_Jacket` | 136 | Fabric | 0,44 × 1,22 × 0,48 |
| `RightLowerLeg` | `MET_Char_ChildPerche_R15_RightLowerLeg_Jacket` | 156 | Fabric | 0,31 × 1,14 × 0,39 |
| `RightFoot` | `MET_Char_ChildPerche_R15_RightFoot_Helmet` | 232 | SmoothPlastic | 0,28 × 0,57 × 3,30 |

Articulations (studs, repère Roblox du pivot au sol entre les pieds ; HipHeight 1,45) : `Root` (0,00 ; 2,13 ; 0,00), `Waist` (0,00 ; 2,41 ; 0,00), `Neck` (0,00 ; 3,27 ; 0,00), `LeftShoulder` (-0,44 ; 3,14 ; 0,00), `LeftElbow` (-0,49 ; 2,52 ; 0,01), `LeftWrist` (-0,51 ; 1,95 ; 0,00), `RightShoulder` (0,44 ; 3,14 ; 0,00), `RightElbow` (0,49 ; 2,52 ; 0,01), `RightWrist` (0,51 ; 1,95 ; 0,00), `LeftHip` (-0,21 ; 2,03 ; 0,00), `LeftKnee` (-0,22 ; 1,17 ; -0,01), `LeftAnkle` (-0,23 ; 0,30 ; 0,02), `RightHip` (0,21 ; 2,03 ; 0,00), `RightKnee` (0,22 ; 1,17 ; -0,01), `RightAnkle` (0,23 ; 0,30 ; 0,02)

## Accessoires de gros plan (`Cinematic`)

Une MeshPart par matière de la palette (§20) ; groupes nommés `<Modèle>_<Groupe>_<Clé>`. Aucune collision (décor local de cinématique). Les deux états d'un même objet ont **le même pivot et la même boîte** (repère `_Anchor` commun) : on remplace l'un par l'autre au même `PivotTo`.

### `MET_Cine_Pulley_New` — Poulie du téléski, neuve (passé, plan 3) : roue Ø 2,40 m, boulon héros sur le rayon avant

| MeshPart | Triangles | Matière Roblox |
|---|---|---|
| `MET_Cine_Pulley_New_Anchor` | 8 | SmoothPlastic |
| `MET_Cine_Pulley_New_Bolt_Steel` | 196 | Metal |
| `MET_Cine_Pulley_New_Frame_Concrete` | 44 | Concrete |
| `MET_Cine_Pulley_New_Frame_Iron` | 580 | Metal |
| `MET_Cine_Pulley_New_Wheel_Red` | 976 | SmoothPlastic |
| `MET_Cine_Pulley_New_Wheel_Rubber` | 224 | Rubber |
| `MET_Cine_Pulley_New_Wheel_Steel` | 644 | Metal |

Repères (`Markers`, studs, repère du pivot) : `HubAxis` (0,00 ; 3,75 ; 0,00), `BoltTop` (0,00 ; 4,37 ; -3,55), `HandLeft` (-0,34 ; 4,17 ; -3,60), `HandRight` (0,34 ; 4,17 ; -3,60), `CableDropLeft` (-4,13 ; 3,95 ; 4,50), `CableDropRight` (4,13 ; 3,95 ; 4,50), `CamBolt` (1,30 ; 5,35 ; -5,75), `Stand` (0,00 ; 0,00 ; -5,51)

Attributs : `MET_State` = "New", `MET_RotatingGroups` = "Wheel,Bolt", `MET_HideOnSnowFall` = ""

### `MET_Cine_Pulley_Rusty` — Poulie du téléski, rouillée et enneigée (présent, plans 6 et 7)

| MeshPart | Triangles | Matière Roblox |
|---|---|---|
| `MET_Cine_Pulley_Rusty_Anchor` | 8 | SmoothPlastic |
| `MET_Cine_Pulley_Rusty_Bolt_Rust` | 196 | CorrodedMetal |
| `MET_Cine_Pulley_Rusty_CableSnow_Snow` | 88 | Snow |
| `MET_Cine_Pulley_Rusty_Frame_Concrete` | 44 | Concrete |
| `MET_Cine_Pulley_Rusty_Frame_Rust` | 580 | CorrodedMetal |
| `MET_Cine_Pulley_Rusty_Frame_Snow` | 172 | Snow |
| `MET_Cine_Pulley_Rusty_Wheel_Iron` | 644 | Metal |
| `MET_Cine_Pulley_Rusty_Wheel_Rubber` | 224 | Rubber |
| `MET_Cine_Pulley_Rusty_Wheel_Rust` | 976 | CorrodedMetal |
| `MET_Cine_Pulley_Rusty_Wheel_Snow` | 604 | Snow |

Repères (`Markers`, studs, repère du pivot) : `HubAxis` (0,00 ; 3,75 ; 0,00), `BoltTop` (0,00 ; 4,37 ; -3,55), `HandLeft` (-0,34 ; 4,17 ; -3,60), `HandRight` (0,34 ; 4,17 ; -3,60), `CableDropLeft` (-4,13 ; 3,95 ; 4,50), `CableDropRight` (4,13 ; 3,95 ; 4,50), `CamBolt` (1,30 ; 5,35 ; -5,75), `Stand` (0,00 ; 0,00 ; -5,51)

Attributs : `MET_State` = "Rusty", `MET_RotatingGroups` = "Wheel,Bolt", `MET_HideOnSnowFall` = "CableSnow"

### `MET_Cine_Lever_New` — Levier de commande dans la cabane de la gare, neuf (plan 5)

| MeshPart | Triangles | Matière Roblox |
|---|---|---|
| `MET_Cine_Lever_New_Anchor` | 8 | SmoothPlastic |
| `MET_Cine_Lever_New_Box_Iron` | 384 | Metal |
| `MET_Cine_Lever_New_Box_Red` | 48 | SmoothPlastic |
| `MET_Cine_Lever_New_Box_White` | 96 | SmoothPlastic |
| `MET_Cine_Lever_New_Lamp_Light` | 244 | Neon |
| `MET_Cine_Lever_New_Lever_Steel` | 216 | Metal |
| `MET_Cine_Lever_New_Wall_GlassDark` | 12 | Glass |
| `MET_Cine_Lever_New_Wall_WoodDark` | 60 | WoodPlanks |
| `MET_Cine_Lever_New_Wall_WoodLight` | 96 | Wood |

Repères (`Markers`, studs, repère du pivot) : `LeverAxis` (0,32 ; 3,60 ; -0,62), `LeverGrip` (0,32 ; 5,12 ; -0,30), `Gauge` (-0,85 ; 4,45 ; -0,90), `LampBulb` (1,70 ; 7,10 ; -0,75), `PilotLamp` (-1,00 ; 4,95 ; -0,85), `Stand` (1,07 ; 0,18 ; -2,50), `CamLever` (2,60 ; 5,00 ; -3,20)

Attributs : `MET_State` = "New", `MET_LeverModeled` = "On", `MET_LeverOnToOffDeg` = -70, `MET_LightGroups` = "Lamp"

### `MET_Cine_Lever_Rusty` — Levier de commande, rouillé, neige entrée par la fenêtre (plan 7)

| MeshPart | Triangles | Matière Roblox |
|---|---|---|
| `MET_Cine_Lever_Rusty_Anchor` | 8 | SmoothPlastic |
| `MET_Cine_Lever_Rusty_Box_Red` | 48 | SmoothPlastic |
| `MET_Cine_Lever_Rusty_Box_Rust` | 384 | CorrodedMetal |
| `MET_Cine_Lever_Rusty_Box_White` | 96 | SmoothPlastic |
| `MET_Cine_Lever_Rusty_Lamp_Light` | 244 | Neon |
| `MET_Cine_Lever_Rusty_Lever_Rust` | 216 | CorrodedMetal |
| `MET_Cine_Lever_Rusty_Wall_GlassDark` | 12 | Glass |
| `MET_Cine_Lever_Rusty_Wall_SnowShade` | 129 | Snow |
| `MET_Cine_Lever_Rusty_Wall_WoodDark` | 60 | WoodPlanks |
| `MET_Cine_Lever_Rusty_Wall_WoodLight` | 96 | Wood |

Repères (`Markers`, studs, repère du pivot) : `LeverAxis` (0,32 ; 3,60 ; -0,62), `LeverGrip` (0,32 ; 4,42 ; -1,93), `Gauge` (-0,85 ; 4,45 ; -0,90), `LampBulb` (1,70 ; 7,10 ; -0,75), `PilotLamp` (-1,00 ; 4,95 ; -0,85), `Stand` (1,07 ; 0,18 ; -2,50), `CamLever` (2,60 ; 5,00 ; -3,20)

Attributs : `MET_State` = "Rusty", `MET_LeverModeled` = "Off", `MET_LeverOnToOffDeg` = -70, `MET_LightGroups` = "Lamp"

### `MET_Cine_ChaletWindow_Lit` — Fenêtre éclairée du vieux chalet, silhouette d'Émile (plan 8)

| MeshPart | Triangles | Matière Roblox |
|---|---|---|
| `MET_Cine_ChaletWindow_Lit_Anchor` | 8 | SmoothPlastic |
| `MET_Cine_ChaletWindow_Lit_Room_FabricCream` | 136 | Fabric |
| `MET_Cine_ChaletWindow_Lit_Room_Light` | 12 | Neon |
| `MET_Cine_ChaletWindow_Lit_Silhouette_WoolCharcoal` | 92 | Fabric |
| `MET_Cine_ChaletWindow_Lit_Wall_Glass` | 12 | SmoothPlastic |
| `MET_Cine_ChaletWindow_Lit_Wall_Snow` | 216 | Snow |
| `MET_Cine_ChaletWindow_Lit_Wall_WoodDark` | 60 | WoodPlanks |
| `MET_Cine_ChaletWindow_Lit_Wall_WoodLight` | 216 | Wood |

Repères (`Markers`, studs, repère du pivot) : `RoomLight` (0,00 ; 4,30 ; 1,30), `WindowCenter` (0,00 ; 4,20 ; 0,00), `SilhouetteHead` (-0,10 ; 4,60 ; 1,12), `CamWindow` (0,60 ; 3,60 ; -9,00)

Attributs : `MET_SilhouetteGroup` = "Silhouette", `MET_LightGroups` = "Room"

### `MET_Cine_Perche_New` — Perche à assiette d'époque, neuve (plan 3, l'enfant)

| MeshPart | Triangles | Matière Roblox |
|---|---|---|
| `MET_Cine_Perche_New_Iron` | 172 | Metal |
| `MET_Cine_Perche_New_Red` | 44 | SmoothPlastic |
| `MET_Cine_Perche_New_Rubber` | 60 | Rubber |
| `MET_Cine_Perche_New_Steel` | 56 | Metal |

Repères (`Markers`, studs, repère du pivot) : `Clamp` (0,00 ; 19,54 ; 0,00), `Disc` (0,00 ; 1,80 ; 0,00), `Grip` (0,00 ; 2,75 ; 0,00)

Attributs : `MET_State` = "New"

## Contrat proposé au Lead (lecture seule de `src/`, rien n'est modifié)

- `Props.ASSETS` : `EmileOld = "Characters/MET_Char_EmileOld_R15"`, `EmileYoung = "Characters/MET_Char_EmileYoung_R15"`, `ChildPerche = "Characters/MET_Char_ChildPerche_R15"`, `PulleyNew` / `PulleyRusty`, `LeverNew` / `LeverRusty`, `ChaletWindow`, `Perche` sous `Cinematic/`. `Props.FromAsset` les rend inertes ; `Props.Animate(copie, ids)` marche tel quel sur les 3 personnages (Humanoid + HumanoidRootPart + Animator).
- `Props.PoseArm` ne s'applique pas aux R15 (pas de pièce `RightArm`) : poses par animations Studio.
- Poulie : la roue tourne autour de l'axe Y de `Markers.HubAxis` avec toutes les pièces dont le nom contient `_Wheel_` ou `_Bolt_` (attribut `MET_RotatingGroups`). Le boulon héros est le même aux deux états (`Markers.BoltTop`, mains `HandLeft` / `HandRight`, personnage à `Stand`). État rouillé : la neige posée sur le câble (`_CableSnow_`) se cache quand les particules de neige dorée tombent (`CableDropLeft` / `Right`).
- Levier : le groupe `_Lever_` tourne autour de l'axe X de `Markers.LeverAxis` ; de « Marche » à « Arrêt » = `MET_LeverOnToOffDeg` (-70°) ; modélisé « Marche » (neuf) ou « Arrêt » (rouillé), attribut `MET_LeverModeled`. Lampes : groupe `_Lamp_` (Neon), à allumer ou éteindre par le code (plan 7, « les lampes »), `LampBulb` pour une PointLight.
- Fenêtre : la silhouette est la pièce `_Silhouette_` (transparence 1 pour « puis la silhouette ») ; lueur `_Room_Light` (Neon) ; vitre `_Glass` transparente 0,35 ; `RoomLight` pour une PointLight ou SurfaceLight chaude. À poser devant le mur du vieux chalet ou seule, de nuit.
- Perche : pivot au sol sous la pince (`groundOffset = 1.5`), pince à 19,64 studs (5,5 m, comme `MET_Lift_TBar_Extended`) ; `Clamp` (point de rotation sur le câble), `Disc` (assise de l'enfant), `Grip` (mains).

## Vérifications faites (exécuté localement)

- Script exécuté sans erreur en headless (sortie citée dans le rapport de l'agent Art).
- Chaque FBX relu dans une scène vide : triangles identiques à la construction, budgets respectés, tailles ci-dessus mesurées sur la relecture ; rien sous le sol pour les accessoires (personnage : semelles à 0).
- Poses R15 de contrôle (planche `heritage_cine_plans.png`) : rotations aux articulations faites dans Blender, pas d'animation Studio ; elles montrent que les calottes ferment les coudes, genoux, hanches et épaules.

## Non fait, limites

- Pas d'import, pas de capture Studio en qualité haute et basse (éclairage Realistic) : à faire à l'import (`adaptations-roblox-realisme` §5).
- Les animations R15 (Émile jeune au boulon, l'enfant sur la perche, Émile âgé sur le banc et au levier) sont à faire dans l'éditeur d'animation de Studio (DEC-109), puis à publier sur le compte du créateur (accord requis).
- La finition des rigs suppose qu'une MeshPart importée est centrée sur sa boîte (règle Roblox) et que FinishImport a fait le demi-tour habituel : elle le CONTRÔLE (écart d'articulation) et refuse de construire sinon.
- `MET_Heritage_OldStation` a une poulie horizontale à 2,55 m, hors de portée des mains : la poulie de gros plan est un objet à part, à hauteur de main (1,05 m), même diamètre (2,40 m).


## Résultat de l'import (2026-12-09, Studio Director, accord permanent du créateur du 09/12)

**Statut : importé dans Studio** (MET_Sandbox, version 401 du place). Pas encore vérifié en jeu.

**Envois Open Cloud** : 10 envois, tous approuvés par la modération.

| Modèle | Asset ID | Taille mesurée (studs) |
|---|---|---|
| MET_Char_EmileOld_R15 | 83937127958699 | 1,81 × 5,60 × 1,23 |
| MET_Char_EmileYoung_R15 | 84645117023205 | 1,81 × 5,51 × 1,15 |
| MET_Char_ChildPerche_R15 | 124198717364996 | 1,25 × 4,21 × 3,31 |
| MET_Cine_Pulley_New | 88948182438914 | 9,20 × 5,20 × 17,20 |
| MET_Cine_Pulley_Rusty | 117077682095861 | 9,20 × 5,20 × 17,20 |
| MET_Cine_Lever_New | 106248363309918 | 6,80 × 8,00 × 7,20 |
| MET_Cine_Lever_Rusty | 130367354065288 | 6,80 × 8,00 × 7,20 |
| MET_Cine_ChaletWindow_Lit | 75143698441466 | 8,00 × 8,00 × 3,60 |
| MET_Cine_Perche_New | 128848171788596 | 0,80 × 18,21 × 0,90 |
| Image MET_Cine_Characters_Color | 115343121218772 | 512 × 512 (`ATLAS` rempli dans la finition des rigs) |

**Contrôles faits**
- Nombre de MeshParts conforme pour les 9 modèles (15, 15, 15, 7, 10, 9, 10, 8, 4). Liens de paquet retirés.
- Tailles mesurées : toutes à moins de 0,3 % de la fiche.
- Rangement : `ReplicatedStorage.MET_Assets.Characters`, et `MET_Assets.Cinematic`, dossier créé pour ce lot. `MET_ImportStaging` est vide.
- Finition des rigs : « rig R15 construit, 15 Motor6D », écart max 0 / 0 / 0,001 stud, texture posée, pour les 3 personnages.
- Finition des accessoires : 6 modèles finis.

  | Accessoire | SurfaceAppearance | Repères |
  |---|---|---|
  | Poulies | 0 | 8 |
  | Leviers | 2 | 7 |
  | Fenêtre | 2 | 4 |
  | Perche | 0 | 3 |

- Capture : `docs/reports/img/import-heritage-cine-studio-2026-12-09.jpg`. Les trois personnages sont de face vers −Z, les couleurs de l'atlas sont visibles, la fenêtre est éclairée avec la silhouette.

**Pas encore fait**
- Lecture d'une animation sur les rigs : en mode Édition, les Motor6D ne bougent pas, donc à vérifier en Play.
- Captures en qualité basse.

Le mannequin de l'outil d'animation (`Workspace.Rig`) a été rangé dans `ServerStorage.RBX_ASSISTANT_ANIMGEN.Rig`.

## Lot v3 (2026-12-09)

Statut : **généré, exporté, FBX relu** dans Blender 5.3 (exécuté localement, `tools/blender/model_heritage_cine_v3.py`). **Rien n'est importé dans Studio.** Import par le Studio Director après le « oui » du créateur pour ce lot (DEC-025).

Reproduire : `blender --background --factory-startup --python tools/blender/model_heritage_cine_v3.py -- .`

Retour du créateur : décors cubiques (cabane du levier, guichet en 4 blocs, banc), tête d'Émile « buggée ». Les FBX déjà envoyés ne sont pas modifiés : nouveaux noms, l'ancien `MET_Cine_Lever_New` est gardé.

- Planche (avatar de 5 studs, gros plans des têtes, plan 4 vu de `CamLever`, plan 3 composé comme dans la scène) : `assets/models/heritage_cine/heritage_cine_v3_sheet.png`.
- Source : `assets/blender/heritage_cine/heritage_cine_v3.blend`.
- **Aucune nouvelle image** : les têtes v2 utilisent les cases existantes de l'atlas `MET_Cine_Characters_Color.png` (`rbxassetid://115343121218772`), les décors les SurfaceAppearance déjà envoyées (`_WoodDark`, `_WoodLight`, `_Stone`).

**Total du lot v3 : 5 modèles, 19062 triangles.**

| Modèle | Rôle | Triangles / budget | MeshParts | Size attendue (studs, X × Y × Z) | FBX |
|---|---|---|---|---|---|
| `MET_Char_EmileOld_R15_v2` | Émile âgé v2 : visage lisible (yeux, sourcils, nez, moustache et barbe blanches), écharpe sous le menton | 3988 / 4000 | 15 | 1,81 × 5,60 × 1,23 | `assets/models/heritage_cine/emile_old_r15_v2.fbx` (170 Ko) |
| `MET_Char_EmileYoung_R15_v2` | Émile jeune v2 : sans lunettes de soleil, yeux, sourcils, bouche | 3380 / 4000 | 15 | 1,81 × 5,51 × 1,15 | `assets/models/heritage_cine/emile_young_r15_v2.fbx` (149 Ko) |
| `MET_Cine_LeverCabin_New` | Cabane de commande du téléski (années 90), levier neuf (plan 4) ; remplace MET_Cine_Lever_New | 5402 / 6000 | 14 | 7,28 × 9,58 × 9,04 | `assets/models/heritage_cine/lever_cabin_new.fbx` (218 Ko) |
| `MET_Cine_Booth_Closed` | Guichet d'Émile fermé, volet roulant baissé (plan 3) | 4624 / 5000 | 12 | 7,88 × 7,62 × 5,27 | `assets/models/heritage_cine/booth_closed.fbx` (177 Ko) |
| `MET_Cine_Bench_Old` | Banc de station : lattes arrondies, fonte, neige sur le dossier (plan 3) | 1668 / 2000 | 4 | 4,90 × 3,47 × 2,27 | `assets/models/heritage_cine/bench_old.fbx` (73 Ko) |

### Lignes `FinishImport` (lot v3)

```
FinishImport { name = "MET_Char_EmileOld_R15_v2", folder = "Characters", x = 1.81, y = 5.6, z = 1.23, parts = 15 }
FinishImport { name = "MET_Char_EmileYoung_R15_v2", folder = "Characters", x = 1.81, y = 5.51, z = 1.15, parts = 15 }
FinishImport { name = "MET_Cine_LeverCabin_New", folder = "Cinematic", x = 7.28, y = 9.58, z = 9.04, parts = 14 }
FinishImport { name = "MET_Cine_Booth_Closed", folder = "Cinematic", x = 7.88, y = 7.62, z = 5.27, parts = 12 }
FinishImport { name = "MET_Cine_Bench_Old", folder = "Cinematic", x = 4.9, y = 3.47, z = 2.27, parts = 4 }
```

Finitions : décors → `tools/blender/finish_heritage_cine_studio.luau` (entrées ajoutées : pas de collision, `Markers`, attributs, SurfaceAppearance) ; Émile v2 → `tools/blender/finish_heritage_cine_rigs_studio.luau` (entrées `RIGS` ajoutées, `ATLAS` déjà rempli). `Props.ASSETS` pointe déjà `LeverCabinNew`, `BoothClosed`, `BenchOld` ; pour Émile, faire pointer `EmileOld` / `EmileYoung` vers les noms `_v2` (Lead).

### Têtes d'Émile v2 : cause et correction

- **Émile jeune** : la « bande noire » était la paire de **lunettes de soleil enveloppantes** modélisée en v1 (verre bleu nuit). Retirée ; yeux, sourcils foncés, bouche ajoutés.
- **Émile âgé** : l'**écharpe remontait jusqu'au nez** (choix v1 « jamais de visage ») et le **bonnet descendait à 1,452 m** : il restait une fente de peau de 3 cm, en retrait derrière ces deux bourrelets, donc dans l'ombre → « masque de ninja ». Les yeux de la v1 (sphères de 18 mm) étaient **sous la surface du visage** au centre de l'orbite (invisibles). v2 : écharpe en col **sous le menton** (haut à 1,346 m), bonnet remonté (bord à 1,466 m), yeux (blanc, iris, paupière) posés sur la surface par lancer de rayon, sourcils, nez, bouche, moustache et barbe blanches courtes.
- **À valider par le Studio Director** : la v1 suivait la règle narrative « jamais de visage » pour Émile âgé ; la v2 montre son visage (demande du créateur relayée).
- **Squelette identique** : mêmes 15 pièces R15, mêmes noms, mêmes articulations. Contrôle imprimé par le script (comparaison avec `rig_emile_*_r15.json`) :

  - `MET_Char_EmileOld_R15_v2` : écart max d'articulation 0.0000 stud, écart max de taille des pièces 0.0000 stud (tête comprise).
  - `MET_Char_EmileYoung_R15_v2` : écart max d'articulation 0.0000 stud, écart max de taille des pièces 0.0000 stud (tête comprise).

### Décors v3

- **Cabane du levier** (`MET_Cine_LeverCabin_New`) : soubassement de pierre (texture + pierres d'angle), planches verticales à couvre-joints, poteaux d'angle chanfreinés, toit à deux pans enneigé (25°, lèvre de neige, faîtière, glaçons), débord avant de 2,6 studs sur jambes de force = **auvent au-dessus du levier**, pannes apparentes, porte latérale (+X Blender = +X Roblox) à planches et écharpe en Z, fenêtre encadrée avec larmier et appui enneigé, terrasse de planches (Émile à 0,18 stud), conduit de poêle (`ChimneySmoke` pour une fumée légère, DEC-103). Coffret, levier et lampe **repris à l'identique** de `MET_Cine_Lever_New` : repères `LeverAxis`, `LeverGrip`, `Gauge`, `LampBulb`, `PilotLamp`, `Stand`, `CamLever` aux mêmes coordonnées, mêmes attributs, poignée `…_Lever_Steel`, lampes `…_Lamp_Light`. **Emprise plus grande** que la v1 (débords de toit) : la boîte reste centrée sur le même pivot, donc les repères ne bougent pas.
- **Guichet fermé** (`MET_Cine_Booth_Closed`) : kiosque sur soubassement de pierre, toit à deux pans (faîtage le long de X) avec chevrons apparents et glaçons, tablette de comptoir sur consoles enneigée, **volet roulant métallique baissé** (7 lames, coulisses, coffre), enseigne vierge `…_Sign_WoodLight` (SurfaceGui éventuel, DEC-050), porte latérale, fenêtre à volets fermés. Repères `Counter`, `Sign`, `Shutter`. Pivot au sol au centre ; dans la scène : `counterFoot * CFrame.new(0, 0, 2.2)` (déjà codé).
- **Banc de station** (`MET_Cine_Bench_Old`) : 4 lattes d'assise et 3 de dossier à section arrondie, flancs en fonte (pied avant, pied arrière et montant de dossier courbé, accoudoir à volute), neige sur la latte haute et un accoudoir. Repère `Seat_1` au centre de l'assise (attribut `MET_SeatHeight`).
- Aucune collision (décors locaux de cinématique) : `Colliders` vide.

### Non fait (lot v3)

- Pas d'import, pas de capture Studio en qualité haute et basse : à faire à l'import.
- Poses de la planche faites dans Blender (contrôle) ; dans le jeu, c'est `PoseRig` qui pose les rigs.


## Lot v3 : envois Open Cloud (2026-12-09, Studio Director, accord permanent du créateur du 09/12)

5 envois, tous approuvés par la modération (21:35 UTC).

| Modèle | Asset ID |
|---|---|
| MET_Cine_LeverCabin_New | 94379431805791 |
| MET_Cine_Booth_Closed | 105922797217217 |
| MET_Cine_Bench_Old | 119346446848655 |
| MET_Char_EmileOld_R15_v2 | 116079530750488 |
| MET_Char_EmileYoung_R15_v2 | 86862880240484 |

Insertion, FinishImport et finition : à faire en mode Édition (Studio en Play au moment de l'envoi).
