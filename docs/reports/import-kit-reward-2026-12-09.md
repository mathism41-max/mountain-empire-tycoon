# Import — Kit des récompenses (lot K) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot K de `docs/reports/art-inventaire-planches-2026-12-09.md` ; MàJ 1 (coffres, DEC-089 à DEC-091) et MàJ 2 (courses, podium).

Planches suivies (`assets/references/objets/`) : **91** (petit coffre en bois simple, coffre moyen à renforts de fer, grand coffre à dorures et flocon doré, fermés et ouverts) et **42** (podium, chronomètre, trophées, barrières). Le jeu a **4 genres de coffres** (`Types/Chest.ChestKind`) : `Pine` = petit coffre, `Alpine` = coffre moyen, `Summit` = grand coffre, `Glow` = **coffre de l'aurore** (DEC-091 ; pas de planche : dérivé du grand coffre, voir Art Bible §46).

Les pièces d'or des planches ne sont pas modélisées : un coffre donne un objet de collection ou des éclats (ECONOMIE_BOUTIQUE_V2), pas de l'argent. À la place : lit lumineux à la couleur de la rareté et éclats de cristal.

Planches de contrôle : `assets/models/kit_reward/kit_reward_sheet.png` (objets étiquetés, avatar de 5 studs), `kit_reward_coffres.png` (chaque coffre fermé puis ouvert à 105°, lit lumineux aux couleurs Commun, Rare, Légendaire, Divin ; éclats montrés dans le coffre alpin) et `kit_reward_podium.png` (podium composé avec l'arche `MET_KitSlope_BannerArch_A`).

## Fichiers

- Script : `tools/blender/model_kit_reward.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_reward.py -- . [--no-render]`
- Source : `assets/blender/kit_reward/kit_reward.blend`
- Export : `assets/models/kit_reward/chest_pine.fbx` (70 Ko) → `MET_KitReward_Chest_Pine`
- Export : `assets/models/kit_reward/chest_alpine.fbx` (87 Ko) → `MET_KitReward_Chest_Alpine`
- Export : `assets/models/kit_reward/chest_summit.fbx` (118 Ko) → `MET_KitReward_Chest_Summit`
- Export : `assets/models/kit_reward/chest_glow.fbx` (134 Ko) → `MET_KitReward_Chest_Glow`
- Export : `assets/models/kit_reward/podium_a.fbx` (55 Ko) → `MET_KitReward_Podium_A`
- Export : `assets/models/kit_reward/trophy_gold.fbx` (49 Ko) → `MET_KitReward_Trophy_Gold`
- Export : `assets/models/kit_reward/trophy_silver.fbx` (49 Ko) → `MET_KitReward_Trophy_Silver`
- Export : `assets/models/kit_reward/trophy_bronze.fbx` (49 Ko) → `MET_KitReward_Trophy_Bronze`
- Export : `assets/models/kit_reward/trophytable_a.fbx` (29 Ko) → `MET_KitReward_TrophyTable_A`
- Export : `assets/models/kit_reward/timer_a.fbx` (41 Ko) → `MET_KitReward_Timer_A`
- Export : `assets/models/kit_reward/barrier_8.fbx` (29 Ko) → `MET_KitReward_Barrier_8`
- Image de contrôle : `assets/models/kit_reward/kit_reward_sheet.png`
- Image de contrôle : `assets/models/kit_reward/kit_reward_coffres.png`
- Image de contrôle : `assets/models/kit_reward/kit_reward_podium.png`
- Finition Studio : `tools/blender/finish_kit_reward_studio.luau` (généré, non exécuté)

## `MET_KitReward_Chest_Pine`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1048** (budget 1500) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **3,50 × 2,73 × 2,70 studs** (0,98 × 0,76 × 0,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Chest_Pine_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Chest_Pine_Inner_Rarity` | 20 | Neon | #F2EBD3 | — |
| `MET_KitReward_Chest_Pine_Inner_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Pine_Iron` | 252 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Pine_Lid_Iron` | 272 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Pine_Lid_Snow` | 40 | Snow | #F4F7FB | — |
| `MET_KitReward_Chest_Pine_Lid_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Pine_Lid_WoodLight` | 140 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitReward_Chest_Pine_Shards_Crystal` | 40 | Ice | #BFE9FF | — |
| `MET_KitReward_Chest_Pine_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Pine_WoodLight` | 144 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Coffre « Pine » : caisse creuse (intérieur `Timber` visible à l'ouverture), couvercle bombé.
- **Ouverture** : toutes les MeshParts dont le nom contient `_Lid_` tournent ensemble autour de l'axe X du repère `Hinge` (charnière arrière, haut de la caisse), de 0 à 105° (angle positif : le bord avant monte et part vers l'arrière). Formule Roblox : `part.CFrame = hinge * CFrame.Angles(math.rad(a), 0, 0) * hinge:ToObjectSpace(part0)` avec `hinge = Markers.Hinge.WorldCFrame` et `part0` le CFrame fermé.
- **Lit lumineux** `_Inner_Rarity` (Neon) : couleur de la rareté tirée (Config/Rarities), posée par le code avant l'ouverture ; **éclats** `_Shards_Crystal` cachés par défaut (doublon converti en éclats).
- **Repères d'effets** : `Burst` (gerbe de lumière vers le haut), `Light` (PointLight à la couleur de la rareté), `Reveal` (objet gagné ou BillboardGui), `Sparkle_L` / `Sparkle_R` (étincelles), `Lock` (cadenas), `Cam` (caméra conseillée pour le gros plan, regard vers le coffre).
- Planche 91, petit coffre : planches de bois clair texturé, cornières et 2 bandes de fer, moraillon, neige sur le couvercle (groupe `Lid`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hinge` | (0,00 ; 1,70 ; 1,15) | — |
| `Burst` | (0,00 ; 1,50 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Light` | (0,00 ; 2,30 ; 0,00) | — |
| `Reveal` | (0,00 ; 5,16 ; -0,40) | LookVector (0 ; 0 ; -1) |
| `Sparkle_L` | (-2,00 ; 2,50 ; -0,30) | — |
| `Sparkle_R` | (2,00 ; 2,50 ; -0,30) | — |
| `Lock` | (0,00 ; 1,18 ; -1,45) | LookVector (0 ; 0 ; -1) |
| `Cam` | (0,00 ; 5,76 ; -12,05) | LookVector (0 ; -0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChestKind` = "Pine", `LidOpenDeg` = 105.

## `MET_KitReward_Chest_Alpine`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1880** (budget 2000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **4,87 × 3,25 × 3,68 studs** (1,36 × 0,91 × 1,03 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Chest_Alpine_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Chest_Alpine_Inner_Rarity` | 20 | Neon | #F2EBD3 | — |
| `MET_KitReward_Chest_Alpine_Inner_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Alpine_Iron` | 612 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Alpine_Lid_Iron` | 632 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Alpine_Lid_Timber` | 72 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Alpine_Lid_WoodDark` | 152 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitReward_Chest_Alpine_Lock_Iron` | 128 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Alpine_Shards_Crystal` | 40 | Ice | #BFE9FF | — |
| `MET_KitReward_Chest_Alpine_Timber` | 60 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Alpine_WoodDark` | 144 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Coffre « Alpine » : caisse creuse (intérieur `Timber` visible à l'ouverture), couvercle bombé.
- **Ouverture** : toutes les MeshParts dont le nom contient `_Lid_` tournent ensemble autour de l'axe X du repère `Hinge` (charnière arrière, haut de la caisse), de 0 à 105° (angle positif : le bord avant monte et part vers l'arrière). Formule Roblox : `part.CFrame = hinge * CFrame.Angles(math.rad(a), 0, 0) * hinge:ToObjectSpace(part0)` avec `hinge = Markers.Hinge.WorldCFrame` et `part0` le CFrame fermé.
- **Lit lumineux** `_Inner_Rarity` (Neon) : couleur de la rareté tirée (Config/Rarities), posée par le code avant l'ouverture ; **éclats** `_Shards_Crystal` cachés par défaut (doublon converti en éclats).
- **Repères d'effets** : `Burst` (gerbe de lumière vers le haut), `Light` (PointLight à la couleur de la rareté), `Reveal` (objet gagné ou BillboardGui), `Sparkle_L` / `Sparkle_R` (étincelles), `Lock` (cadenas), `Cam` (caméra conseillée pour le gros plan, regard vers le coffre).
- Planche 91, coffre moyen : planches sombres texturées, 4 cerclages de fer rivetés (caisse et couvercle), cornières, poignées latérales, cadenas (groupe `Lock` : à faire tomber ou cacher avant d'ouvrir).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hinge` | (0,00 ; 2,00 ; 1,40) | — |
| `Burst` | (0,00 ; 1,80 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Light` | (0,00 ; 2,60 ; 0,00) | — |
| `Reveal` | (0,00 ; 5,72 ; -0,40) | LookVector (0 ; 0 ; -1) |
| `Sparkle_L` | (-2,40 ; 2,80 ; -0,30) | — |
| `Sparkle_R` | (2,40 ; 2,80 ; -0,30) | — |
| `Lock` | (0,00 ; 1,23 ; -1,70) | LookVector (0 ; 0 ; -1) |
| `Cam` | (0,00 ; 6,32 ; -13,10) | LookVector (0 ; -0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChestKind` = "Alpine", `LidOpenDeg` = 105.

## `MET_KitReward_Chest_Summit`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2442** (budget 2600) |
| MeshParts | 13 |
| Size dans Studio (X × Y × Z) | **5,47 × 4,41 × 4,08 studs** (1,53 × 1,23 × 1,14 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Chest_Summit_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Chest_Summit_Gold` | 1052 | Metal | #E2B03C | — |
| `MET_KitReward_Chest_Summit_Inner_Rarity` | 20 | Neon | #F2EBD3 | — |
| `MET_KitReward_Chest_Summit_Inner_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Summit_Iron` | 40 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Summit_Lid_Gold` | 696 | Metal | #E2B03C | — |
| `MET_KitReward_Chest_Summit_Lid_Timber` | 72 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Summit_Lid_WoodRed` | 152 | Wood | #6E3222 | — |
| `MET_KitReward_Chest_Summit_Lock_Gold` | 50 | Metal | #E2B03C | — |
| `MET_KitReward_Chest_Summit_Lock_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Summit_Shards_Crystal` | 40 | Ice | #BFE9FF | — |
| `MET_KitReward_Chest_Summit_Timber` | 72 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Summit_WoodRed` | 144 | Wood | #6E3222 | — |

Pièces nommées pour le code :
- Coffre « Summit » : caisse creuse (intérieur `Timber` visible à l'ouverture), couvercle bombé.
- **Ouverture** : toutes les MeshParts dont le nom contient `_Lid_` tournent ensemble autour de l'axe X du repère `Hinge` (charnière arrière, haut de la caisse), de 0 à 105° (angle positif : le bord avant monte et part vers l'arrière). Formule Roblox : `part.CFrame = hinge * CFrame.Angles(math.rad(a), 0, 0) * hinge:ToObjectSpace(part0)` avec `hinge = Markers.Hinge.WorldCFrame` et `part0` le CFrame fermé.
- **Lit lumineux** `_Inner_Rarity` (Neon) : couleur de la rareté tirée (Config/Rarities), posée par le code avant l'ouverture ; **éclats** `_Shards_Crystal` cachés par défaut (doublon converti en éclats).
- **Repères d'effets** : `Burst` (gerbe de lumière vers le haut), `Light` (PointLight à la couleur de la rareté), `Reveal` (objet gagné ou BillboardGui), `Sparkle_L` / `Sparkle_R` (étincelles), `Lock` (cadenas), `Cam` (caméra conseillée pour le gros plan, regard vers le coffre).
- Planche 91, grand coffre : acajou, dorures (cerclages, cornières, volutes), flocon doré sur le couvercle, cadenas doré ouvragé (groupe `Lock`), pieds boules dorés.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hinge` | (0,00 ; 2,75 ; 1,60) | — |
| `Burst` | (0,00 ; 2,55 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Light` | (0,00 ; 3,35 ; 0,00) | — |
| `Reveal` | (0,00 ; 6,71 ; -0,40) | LookVector (0 ; 0 ; -1) |
| `Sparkle_L` | (-2,70 ; 3,55 ; -0,30) | — |
| `Sparkle_R` | (2,70 ; 3,55 ; -0,30) | — |
| `Lock` | (0,00 ; 1,90 ; -1,90) | LookVector (0 ; 0 ; -1) |
| `Cam` | (0,00 ; 7,31 ; -13,90) | LookVector (0 ; -0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChestKind` = "Summit", `LidOpenDeg` = 105.

## `MET_KitReward_Chest_Glow`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2774** (budget 2900) |
| MeshParts | 16 |
| Size dans Studio (X × Y × Z) | **5,87 × 5,35 × 4,28 studs** (1,64 × 1,50 × 1,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Chest_Glow_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Chest_Glow_Aurora` | 24 | Neon | #59E8B5 | — |
| `MET_KitReward_Chest_Glow_Inner_Rarity` | 20 | Neon | #F2EBD3 | — |
| `MET_KitReward_Chest_Glow_Inner_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Glow_Iron` | 40 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Glow_Lid_Aurora` | 240 | Neon | #59E8B5 | — |
| `MET_KitReward_Chest_Glow_Lid_Glow` | 248 | Neon | #6FD0FF | — |
| `MET_KitReward_Chest_Glow_Lid_NightWood` | 164 | Wood | #1E2A4A | — |
| `MET_KitReward_Chest_Glow_Lid_Silver` | 492 | Metal | #D5DBE3 | — |
| `MET_KitReward_Chest_Glow_Lid_Timber` | 84 | Wood | #4A3020 | — |
| `MET_KitReward_Chest_Glow_Lock_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_KitReward_Chest_Glow_Lock_Silver` | 50 | Metal | #D5DBE3 | — |
| `MET_KitReward_Chest_Glow_NightWood` | 144 | Wood | #1E2A4A | — |
| `MET_KitReward_Chest_Glow_Shards_Crystal` | 40 | Ice | #BFE9FF | — |
| `MET_KitReward_Chest_Glow_Silver` | 1052 | Metal | #D5DBE3 | — |
| `MET_KitReward_Chest_Glow_Timber` | 72 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Coffre « Glow » : caisse creuse (intérieur `Timber` visible à l'ouverture), couvercle bombé.
- **Ouverture** : toutes les MeshParts dont le nom contient `_Lid_` tournent ensemble autour de l'axe X du repère `Hinge` (charnière arrière, haut de la caisse), de 0 à 105° (angle positif : le bord avant monte et part vers l'arrière). Formule Roblox : `part.CFrame = hinge * CFrame.Angles(math.rad(a), 0, 0) * hinge:ToObjectSpace(part0)` avec `hinge = Markers.Hinge.WorldCFrame` et `part0` le CFrame fermé.
- **Lit lumineux** `_Inner_Rarity` (Neon) : couleur de la rareté tirée (Config/Rarities), posée par le code avant l'ouverture ; **éclats** `_Shards_Crystal` cachés par défaut (doublon converti en éclats).
- **Repères d'effets** : `Burst` (gerbe de lumière vers le haut), `Light` (PointLight à la couleur de la rareté), `Reveal` (objet gagné ou BillboardGui), `Sparkle_L` / `Sparkle_R` (étincelles), `Lock` (cadenas), `Cam` (caméra conseillée pour le gros plan, regard vers le coffre).
- Coffre de l'aurore (4e genre, sans planche, dérivé du grand coffre) : bois laqué bleu nuit, ferrures d'argent, flocon de cristal **Lueur** (`Glow`, Neon) et cimier de cristal, liserés `_Aurora` (Neon, teinte animée par le code : vert, cyan, violet) sur le couvercle et la caisse.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hinge` | (0,00 ; 2,95 ; 1,70) | — |
| `Burst` | (0,00 ; 2,75 ; 0,00) | LookVector (0 ; 1 ; 0) |
| `Light` | (0,00 ; 3,55 ; 0,00) | — |
| `Reveal` | (0,00 ; 7,08 ; -0,40) | LookVector (0 ; 0 ; -1) |
| `Sparkle_L` | (-2,90 ; 3,75 ; -0,30) | — |
| `Sparkle_R` | (2,90 ; 3,75 ; -0,30) | — |
| `Lock` | (0,00 ; 2,11 ; -2,00) | LookVector (0 ; 0 ; -1) |
| `Cam` | (0,00 ; 7,68 ; -14,40) | LookVector (0 ; -0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ChestKind` = "Glow", `LidOpenDeg` = 105.

## `MET_KitReward_Podium_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **872** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **19,73 × 3,20 × 7,90 studs** (5,52 × 0,90 × 2,21 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Podium_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Podium_A_Gold` | 360 | Metal | #E2B03C | — |
| `MET_KitReward_Podium_A_SnowShade` | 60 | Snow | #C9D6EA | — |
| `MET_KitReward_Podium_A_Timber` | 180 | Wood | #4A3020 | — |
| `MET_KitReward_Podium_A_WoodDark` | 84 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_KitReward_Podium_A_WoodLight` | 180 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Podium à 3 marches (planche 42) : caissons de planches sombres texturées, dessus de bois clair, poteaux d'angle, chiffres **1, 2, 3 en relief doré** (`_Gold`) sur la face avant, marches d'accès à l'arrière, neige au pied.
- Repères `Place_1` (centre, 3,2 studs), `Place_2` (à gauche vu du public, +X, 2,3), `Place_3` (à droite, −X, 1,5) : dessus de chaque marche, regard vers le public (−Z Roblox) ; `Trophy` : place conseillée de la table à trophées.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Place_1` | (0,00 ; 3,20 ; -0,30) | LookVector (0 ; 0 ; -1) |
| `Place_2` | (6,00 ; 2,30 ; -0,30) | LookVector (0 ; 0 ; -1) |
| `Place_3` | (-6,00 ; 1,50 ; -0,30) | LookVector (0 ; 0 ; -1) |
| `Trophy` | (-11,50 ; 0,00 ; -2,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 7 Parts invisibles (Step_1, Step_2, Step_3, Back_1, Back_2, Back_L, Back_R) ; aucune MeshPart ne collisionne.

## `MET_KitReward_Trophy_Gold`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **724** (budget 800) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,76 × 2,60 × 1,85 studs** (0,77 × 0,73 × 0,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Trophy_Gold_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Trophy_Gold_Brass` | 12 | Metal | #B08D57 | — |
| `MET_KitReward_Trophy_Gold_Gold` | 660 | Metal | #E2B03C | — |
| `MET_KitReward_Trophy_Gold_Timber` | 44 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Trophée (Gold) : coupe tournée à anses sur socle de bois sombre, plaque de laiton vierge (repère `Plate`, nom gravé en SurfaceGui si besoin).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Plate` | (0,00 ; 0,27 ; -0,65) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitReward_Trophy_Silver`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **724** (budget 800) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,34 × 2,20 × 1,56 studs** (0,66 × 0,62 × 0,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Trophy_Silver_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Trophy_Silver_Brass` | 12 | Metal | #B08D57 | — |
| `MET_KitReward_Trophy_Silver_Silver` | 660 | Metal | #D5DBE3 | — |
| `MET_KitReward_Trophy_Silver_Timber` | 44 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Trophée (Silver) : coupe tournée à anses sur socle de bois sombre, plaque de laiton vierge (repère `Plate`, nom gravé en SurfaceGui si besoin).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Plate` | (0,00 ; 0,23 ; -0,55) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitReward_Trophy_Bronze`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **724** (budget 800) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,02 × 1,90 × 1,35 studs** (0,57 × 0,53 × 0,38 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Trophy_Bronze_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Trophy_Bronze_Brass` | 12 | Metal | #B08D57 | — |
| `MET_KitReward_Trophy_Bronze_Bronze` | 660 | Metal | #B0703A | — |
| `MET_KitReward_Trophy_Bronze_Timber` | 44 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Trophée (Bronze) : coupe tournée à anses sur socle de bois sombre, plaque de laiton vierge (repère `Plate`, nom gravé en SurfaceGui si besoin).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Plate` | (0,00 ; 0,20 ; -0,47) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitReward_TrophyTable_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **148** (budget 400) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **5,04 × 2,60 × 2,08 studs** (1,41 × 0,73 × 0,58 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_TrophyTable_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_TrophyTable_A_BannerNavy` | 12 | Fabric | #1E3A78 | — |
| `MET_KitReward_TrophyTable_A_Timber` | 84 | Wood | #4A3020 | — |
| `MET_KitReward_TrophyTable_A_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Table à trophées (planche 42) : plateau de bois clair, pieds sombres à entretoises, bandeau de toile bleu nuit VIERGE (repère `Sign`). Repères `Trophy_1` (centre, or), `Trophy_2` (à gauche vu de face, argent), `Trophy_3` (à droite, bronze).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Trophy_1` | (0,00 ; 2,60 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Trophy_2` | (1,60 ; 2,60 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Trophy_3` | (-1,60 ; 2,60 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 2,05 ; -1,05) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitReward_Timer_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **313** (budget 600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,20 × 7,82 × 3,04 studs** (1,18 × 2,19 × 0,85 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Timer_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Timer_A_Display` | 24 | SmoothPlastic | #0E0F12 | — |
| `MET_KitReward_Timer_A_Iron` | 133 | Metal | #2A2D33 | — |
| `MET_KitReward_Timer_A_Rubber` | 60 | Rubber | #1C1C1E | — |
| `MET_KitReward_Timer_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitReward_Timer_A_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chronomètre de course (planche 42) : trépied de fer à patins, boîtier de bois clair, 2 écrans noirs `_Display` (avant et arrière) ; le temps est un SurfaceGui (repères `Display`, `Display_Back`, chiffres orange #FFA43A conseillés, police à segments).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Display` | (0,00 ; 6,95 ; -0,31) | LookVector (0 ; 0 ; -1) |
| `Display_Back` | (0,00 ; 6,95 ; 0,31) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitReward_Barrier_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **356** (budget 700) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **8,00 × 3,40 × 2,00 studs** (2,24 × 0,95 × 0,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitReward_Barrier_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitReward_Barrier_8_Timber` | 168 | Wood | #4A3020 | — |
| `MET_KitReward_Barrier_8_WoodLight` | 180 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Barrière de bois de 8 studs (planche 42) : cadre sombre à coins arrondis, 15 barreaux clairs, 2 patins. Se met bout à bout (repères `End_L`, `End_R`) ; réemploi : files, courses, fêtes.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `End_L` | (-4,00 ; 0,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `End_R` | (4,00 ; 0,00 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitReward_Chest_Pine` | coffre en pin (petit coffre, planche 91) | 3,50 × 2,73 × 2,70 | 1048 / 1500 | 11 | `assets/models/kit_reward/chest_pine.fbx` |
| `MET_KitReward_Chest_Alpine` | coffre alpin (coffre moyen à renforts de fer, planche 91) | 4,87 × 3,25 × 3,68 | 1880 / 2000 | 11 | `assets/models/kit_reward/chest_alpine.fbx` |
| `MET_KitReward_Chest_Summit` | coffre du sommet (grand coffre doré, planche 91) | 5,47 × 4,41 × 4,08 | 2442 / 2600 | 13 | `assets/models/kit_reward/chest_summit.fbx` |
| `MET_KitReward_Chest_Glow` | coffre de l'aurore (4e genre, DEC-091) | 5,87 × 5,35 × 4,28 | 2774 / 2900 | 16 | `assets/models/kit_reward/chest_glow.fbx` |
| `MET_KitReward_Podium_A` | podium à 3 marches et chiffres dorés (planche 42) | 19,73 × 3,20 × 7,90 | 872 / 2000 | 6 | `assets/models/kit_reward/podium_a.fbx` |
| `MET_KitReward_Trophy_Gold` | trophée d'or (planche 42) | 2,76 × 2,60 × 1,85 | 724 / 800 | 4 | `assets/models/kit_reward/trophy_gold.fbx` |
| `MET_KitReward_Trophy_Silver` | trophée d'argent | 2,34 × 2,20 × 1,56 | 724 / 800 | 4 | `assets/models/kit_reward/trophy_silver.fbx` |
| `MET_KitReward_Trophy_Bronze` | trophée de bronze | 2,02 × 1,90 × 1,35 | 724 / 800 | 4 | `assets/models/kit_reward/trophy_bronze.fbx` |
| `MET_KitReward_TrophyTable_A` | table à trophées à bandeau vierge | 5,04 × 2,60 × 2,08 | 148 / 400 | 4 | `assets/models/kit_reward/trophytable_a.fbx` |
| `MET_KitReward_Timer_A` | chronomètre sur trépied, écrans vierges (planche 42) | 4,20 × 7,82 × 3,04 | 313 / 600 | 6 | `assets/models/kit_reward/timer_a.fbx` |
| `MET_KitReward_Barrier_8` | barrière de bois de 8 studs (planche 42) | 8,00 × 3,40 × 2,00 | 356 / 700 | 3 | `assets/models/kit_reward/barrier_8.fbx` |

**11 objets** : 12005 triangles en tout, de 148 à 2774 par objet. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot).

## Animation, pose et repères

- **Pivot** au centre, au sol ; serrure, chiffres et écrans regardent −Z Roblox.
- **Coffres** : groupes `Lid` (couvercle + moraillon + neige ou flocon), `Lock` (cadenas : coffres Alpine, Summit, Glow), `Inner` (lit `_Inner_Rarity`), `Shards` (éclats, cachés par la finition) ; le reste est fixe.
- Ouverture conseillée (ui-ux) : 0,15 s de tremblement, chute du cadenas (`Lock`, 0,3 s), couvercle de 0 à 105° en 0,45 s (ease-out, petit rebond à 98°), gerbe de lumière au repère `Burst`, PointLight au repère `Light` à la couleur de la rareté, objet gagné qui monte au repère `Reveal`. Traitement par rareté : Art Bible §46.
- Attributs posés par la finition : `ChestKind` (= `Types/Chest.ChestKind`), `LidOpenDeg`.
- **Coffre dans une ViewportFrame** (écran d'ouverture) : cloner le Model, caméra au repère `Cam`. Les MeshParts sont ancrées et sans collision ; les couleurs Neon restent visibles en ViewportFrame (sans lumière dynamique).

## Combinaisons proposées

- **Écran d'ouverture des coffres** (MàJ 1) : un coffre seul, ViewportFrame ou scène dédiée, repère `Cam`.
- **Coffre dans le monde** (récompense des courses, fin de chapitre) : coffre posé au pied du podium ou devant le guichet ; même animation.
- **Remise des prix** (MàJ 2) : `Podium_A` + 3 avatars aux repères `Place_*`, `TrophyTable_A` au repère `Trophy` avec les 3 trophées, `Timer_A` près de l'arche `MET_KitSlope_BannerArch_A`, `Barrier_8` bout à bout autour (voir `kit_reward_podium.png`).
- Réemplois : `Barrier_8` pour les files et les fêtes ; trophées comme objets de décor de la collection (catégorie Decor) ; `Timer_A` au départ des courses.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitReward`) :
   - `FinishImport { name = "MET_KitReward_Chest_Pine", folder = "KitReward", x = 3.5, y = 2.73, z = 2.7, parts = 11 }`
   - `FinishImport { name = "MET_KitReward_Chest_Alpine", folder = "KitReward", x = 4.87, y = 3.25, z = 3.68, parts = 11 }`
   - `FinishImport { name = "MET_KitReward_Chest_Summit", folder = "KitReward", x = 5.47, y = 4.41, z = 4.08, parts = 13 }`
   - `FinishImport { name = "MET_KitReward_Chest_Glow", folder = "KitReward", x = 5.87, y = 5.35, z = 4.28, parts = 16 }`
   - `FinishImport { name = "MET_KitReward_Podium_A", folder = "KitReward", x = 19.73, y = 3.2, z = 7.9, parts = 6 }`
   - `FinishImport { name = "MET_KitReward_Trophy_Gold", folder = "KitReward", x = 2.76, y = 2.6, z = 1.85, parts = 4 }`
   - `FinishImport { name = "MET_KitReward_Trophy_Silver", folder = "KitReward", x = 2.34, y = 2.2, z = 1.56, parts = 4 }`
   - `FinishImport { name = "MET_KitReward_Trophy_Bronze", folder = "KitReward", x = 2.02, y = 1.9, z = 1.35, parts = 4 }`
   - `FinishImport { name = "MET_KitReward_TrophyTable_A", folder = "KitReward", x = 5.04, y = 2.6, z = 2.08, parts = 4 }`
   - `FinishImport { name = "MET_KitReward_Timer_A", folder = "KitReward", x = 4.2, y = 7.82, z = 3.04, parts = 6 }`
   - `FinishImport { name = "MET_KitReward_Barrier_8", folder = "KitReward", x = 8, y = 3.4, z = 2, parts = 3 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_reward_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Gold`, `Silver`, `Bronze`, `WoodRed`, `NightWood`, `Rarity`, `Aurora`, `Crystal`, `Display`, `Brass`, `BannerNavy` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Ouverture du couvercle, chute du cadenas, couleurs de rareté, particules et lumière : **code** (Lead pour le service, ui-ux pour la mise en scène) à partir des groupes et repères ci-dessus ; rien n'est animé dans le FBX.
- Ressources gratuites (DEC-083) : aucun coffre ni podium dans les packs déjà téléchargés qui suive les planches ; tout est modélisé.
- Arche d'arrivée de la planche 42 : déjà dans le dépôt (`MET_KitSlope_BannerArch_A`, `MET_Sign_FinishArch_A`) ; fanions : `village_kit.garland` ou fanions du lot V1.
- Volutes et filigranes : tiges simples (pas de sculpture fine) ; chiffres du podium en traits (police simple).

## Résultat de l'import (Studio Director, 2026-12-09, après accord du créateur DEC-093 §5)

### Envoi Open Cloud
Statut : **11 envoyés, 11 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX). Aucune image à envoyer. Aucun refus. Aucune clé API dans un fichier ni dans un log (jeton temporaire de Studio).

| Modèle | Asset ID |
|---|---|
| `MET_KitReward_Chest_Pine` | 136468975641376 |
| `MET_KitReward_Chest_Alpine` | 90144461400775 |
| `MET_KitReward_Chest_Summit` | 128362478800296 |
| `MET_KitReward_Chest_Glow` | 109828601133563 |
| `MET_KitReward_Podium_A` | 84051186503987 |
| `MET_KitReward_Trophy_Gold` | 134400869415459 |
| `MET_KitReward_Trophy_Silver` | 105891696196857 |
| `MET_KitReward_Trophy_Bronze` | 105025639976707 |
| `MET_KitReward_TrophyTable_A` | 102228988138071 |
| `MET_KitReward_Timer_A` | 107026801200990 |
| `MET_KitReward_Barrier_8` | 77569938733033 |

`tools/blender/finish_kit_reward_studio.luau` non modifié (aucun ID à coller).

### Dans Studio
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 347). **Pas vérifié en jeu** (pas de Play) : pose dans le monde et comportements = code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.KitReward` créé ; les 11 modèles y sont rangés. `FinishImport` : **11 tailles dans ± 2 %**, **MeshParts conformes pour les 11**, facteur 3,568 à 3,575, aucun quart de tour, aucune MeshPart sans clé. Écart d'arrondi : `Chest_Summit` 5,48 au lieu de 5,47 (X). Lien de package : aucun (voir mode d'insertion).
- Finition (`finish_kit_reward_studio.luau`, sélection sur les 11) : sortie `[MET] kit des récompenses (lot K) : 11 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **9 SurfaceAppearance**, **17 Parts de collision**, **47 repères**, **4 pièces cachées** (groupe `Shards` des 4 coffres, état fermé par défaut), attributs `ChestKind` et `LidOpenDeg` posés. Aucun avertissement. Aucune MeshPart ne collisionne.
- Contrôle visuel : `docs/reports/import-kit-reward-studio-2026-12-09.jpg` (copie des 11 objets sur un sol temporaire, chronomètre, coffres de l'aurore, du sommet, alpin et en pin, barrière, podium, table et trophées ; caméra côté −Z. Rien à l'envers : chiffres du podium lisibles (2, 1, 3), cadenas côté −Z. Copie et sol supprimés après). Une seule capture (qualité d'édition par défaut, pas de paire haute/basse).
- Mode d'insertion : `InsertService:LoadAsset` dans `execute_luau` (Édition) au lieu de `insert_asset` un par un. Contrôle préalable sur `Lamp_Classic` : même contenu et même orientation (rotation 0) que `insert_asset`, sans `PackageLink` ; la copie de contrôle a été supprimée. `FinishImport` (copie Studio identique à `tools/studio/FinishImport.luau`, 5973 octets) appliqué tel quel, demi-tour de façade compris.
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les scripts des lots F, G, H, I, K) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS`, `EXTRA` et `MAPS` du script (mêmes valeurs ; certaines tables recopiées en écriture compacte). Le résultat est le même que le collage du fichier entier.
- Aucun objet existant supprimé ni renommé ; `MET_ImportStaging` vide ; pas de Play, pas de publication, aucun DataStore touché.
