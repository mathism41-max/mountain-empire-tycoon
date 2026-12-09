# Import — Échelle de la glisse, lot A (luge, snowboard, traîneau à chiens) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Échelle de la glisse (DEC-097 points 14, 15 et 20, liste validée par le créateur le 2026-12-09 à 12:02 UTC) : **luge en bois (Rare, +5 %)**, **snowboard (Épique, +10 %)**, **traîneau à chiens (Mythique, +20 %, capacité *Passager*)**. Vitesse et capacités en mode libre seulement, égalité en course (point 14) : rien dans les modèles.
**Déjà au projet, non refaits** : skis (Légendaire : skis d'Émile et kit doré), motoneige (Divine : `MET_Vehicle_Snowmobile`), chiens de traîneau statiques du chenil (`MET_Animal_SledDog_*`).
**Chiens de l'attelage** : les modèles `MET_Animal_SledDog_*` existants sont **statiques** (aucun os, aucune animation, vérifié dans `model_sled_dogs.py` et leur fiche). Un chien qui glisse sans bouger les pattes se verrait : **nouveau modèle `MET_Animal_SledDog_Run`** = géométrie identique au chien debout (harnais visible), squelette de 17 os, 3 animations (`Idle`, `Walk`, `Run`).
Aucune marque, aucun logo, aucun texte (DEC-050). Modélisé par l'Art, aucune ressource extérieure ; l'image du dessus du snowboard est dessinée par le script.
Prestige (Art Bible §55, catégorie « Glisse ») : luge 1/3/0/0/0/0 = **4** (Rare 4–6) ; snowboard 2/3/2/1/0/0 = **8** (Épique 8–10 ; P = gerbe de neige ambrée posée par le code) ; skis existants **12** ; traîneau 4/3/3/3/2/1 = **16** (Mythique 15–17 : forme unique, liseré braise et lanternes, braises, chiens qui courent, crépitement) ; motoneige Divine à relever (§62).

## Fichiers

- Script : `tools/blender/model_glisse.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_glisse.py -- . [--no-render]`
- Source : `assets/blender/glisse/glisse.blend (et glisse_dog.blend pour le chien animé)`
- Export : `assets/models/glisse/luge_a.fbx` (60 Ko) → `MET_Glisse_Luge_A`
- Export : `assets/models/glisse/snowboard_a.fbx` (82 Ko) → `MET_Glisse_Snowboard_A`
- Export : `assets/models/glisse/dogsled_a.fbx` (128 Ko) → `MET_Glisse_DogSled_A`
- Image de contrôle : `assets/models/glisse/glisse_sheet.png`
- Image de contrôle : `assets/models/glisse/glisse_board_top.png`
- Image de contrôle : `assets/models/glisse/glisse_attelage.png`
- Image de contrôle : `assets/models/glisse/glisse_dog_poses.png`
- Finition Studio : `tools/blender/finish_glisse_studio.luau` (généré, non exécuté)

## `MET_Glisse_Luge_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1192** (budget 1300) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,42 × 1,52 × 4,50 studs** (0,40 × 0,43 × 1,26 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Glisse_Luge_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Glisse_Luge_A_Iron` | 224 | Metal | #2A2D33 | — |
| `MET_Glisse_Luge_A_Primary` | 484 | Wood | #C9A574 | — |
| `MET_Glisse_Luge_A_Rope` | 224 | Fabric | #9C8560 | — |
| `MET_Glisse_Luge_A_Secondary` | 252 | Fabric | #B3262E | — |

Pièces nommées pour le code :
- Luge alpine traditionnelle : 2 patins de **frêne cintré** à crosse relevée (`Primary`), ferrures d'acier sous les patins (`Iron`), 4 montants, longerons et traverses, barre de traction entre les crosses ; **assise en sangles tissées** (3 en long, 5 en travers, pattes repliées) et **plaid roulé** à l'arrière (`Secondary`), cordon de chanvre noué aux crosses (`Rope`). Rare = accessoire textile (Art Bible §55.2).
- **2 variantes par le code, sans nouveau maillage** : A « frêne et rouge » (`Primary` #C9A574 Wood, `Secondary` #B3262E Fabric, couleurs de la finition) ; B « noyer et sapin » (`Primary` #6B4528, `Secondary` #2F5A3E).
- Repères : `Seat` (hanches de l'avatar assis, regard vers l'avant, attribut `RidePose` = "Sit"), `Runner_FL`, `Runner_FR`, `Runner_BL`, `Runner_BR` (contact des patins au sol), `Rope` (bout du cordon), `Trail` (gerbe de neige, arrière). Collision : `Hull` (luge posée ; le code la coupe pendant la descente).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 1,14 ; 0,40) | LookVector (0 ; 0 ; -1) |
| `Runner_FL` | (-0,62 ; 0,00 ; -0,95) | LookVector (0 ; 0 ; -1) |
| `Runner_FR` | (0,62 ; 0,00 ; -0,95) | LookVector (0 ; 0 ; -1) |
| `Runner_BL` | (-0,62 ; 0,00 ; 1,70) | LookVector (0 ; 0 ; -1) |
| `Runner_BR` | (0,62 ; 0,00 ; 1,70) | LookVector (0 ; 0 ; -1) |
| `Rope` | (0,00 ; 0,05 ; -2,22) | LookVector (0 ; 0 ; -1) |
| `Trail` | (0,00 ; 0,05 ; 1,85) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `RidePose` = "Sit", `Rarity` = "Rare", `SpeedBonus` = 0.05.

## `MET_Glisse_Snowboard_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1360** (budget 1500) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **1,22 × 0,96 × 5,35 studs** (0,34 × 0,27 × 1,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Glisse_Snowboard_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Glisse_Snowboard_A_BoardBase` | 228 | SmoothPlastic | #1E1B1A | — |
| `MET_Glisse_Snowboard_A_BoardTop` | 224 | SmoothPlastic | #7A5234 | — |
| `MET_Glisse_Snowboard_A_Brass` | 128 | Metal | #B08D57 | — |
| `MET_Glisse_Snowboard_A_Iron` | 340 | Metal | #2A2D33 | — |
| `MET_Glisse_Snowboard_A_LeatherDark` | 208 | Leather | #3E2C22 | — |
| `MET_Glisse_Snowboard_A_Light` | 104 | Neon | #FFB65C | — |
| `MET_Glisse_Snowboard_A_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Snowboard twin de 5,36 studs (1,50 m), taille de 0,89 stud : **dessus en bois peint à la main** (`BoardTop`, UV dédiées : image `MET_BoardTop_Artisan.png` 512 × 128 en `TextureID` ou `SurfaceAppearance.ColorMap`), semelle et chants noirs (`BoardBase`), **filet ambre Neon** sur les deux chants (`Light`), **protections de spatule et de talon en fer forgé** à festons, rivets de laiton (`Iron`, `Brass`).
- Fixations « artisan » : embase et contrefort de fer, **dossier en lattes de bois sculpté** (`WoodLight`, texture déjà envoyée) cerclé de fer, sangles de cuir (`LeatherDark`), boucles de laiton. Angles 15° (avant) et −6° (arrière).
- Aucune marque, aucun logo, aucun texte (DEC-050) : motif peint (montagne, edelweiss, volutes de fer forgé, filets de laiton) dessiné par le script.
- Repères : `Seat` (centre du dessus ; l'avatar se tient de profil, regard vers +X Roblox = côté des orteils, attribut `RidePose` = "Board"), `Foot_Front`, `Foot_Back` (centres des fixations), `Nose` (spatule, sens de la glisse = −Z Roblox), `Trail` (gerbe de neige).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 0,06 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Foot_Front` | (0,00 ; 0,12 ; -0,93) | LookVector (1 ; 0 ; 0) |
| `Foot_Back` | (0,00 ; 0,12 ; 0,93) | LookVector (1 ; 0 ; 0) |
| `Nose` | (0,00 ; 0,12 ; -2,60) | LookVector (0 ; 0 ; -1) |
| `Trail` | (0,00 ; 0,05 ; 2,40) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Board) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `RidePose` = "Board", `Rarity` = "Epic", `SpeedBonus` = 0.10.

## `MET_Glisse_DogSled_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2792** (budget 3600) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **2,54 × 3,75 × 27,07 studs** (0,71 × 1,05 × 7,58 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Glisse_DogSled_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Glisse_DogSled_A_Brass` | 80 | Metal | #B08D57 | — |
| `MET_Glisse_DogSled_A_Ember` | 268 | Neon | #E8343F | — |
| `MET_Glisse_DogSled_A_Fur` | 132 | Fabric | #6E5A46 | — |
| `MET_Glisse_DogSled_A_Gangline_Brass` | 28 | Metal | #B08D57 | — |
| `MET_Glisse_DogSled_A_Gangline_Rope` | 436 | Fabric | #9C8560 | — |
| `MET_Glisse_DogSled_A_Iron` | 332 | Metal | #2A2D33 | — |
| `MET_Glisse_DogSled_A_LeatherDark` | 320 | Leather | #3E2C22 | — |
| `MET_Glisse_DogSled_A_Timber` | 72 | Wood | #4A3020 | — |
| `MET_Glisse_DogSled_A_WoodLight` | 1116 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Traîneau à ridelles (toboggan nordique) de 2,8 m de long sans l'attelage : **patins de frêne** à crosse avant en volute et pommeaux de **laiton**, ferrures (`Iron`), 8 montants à **ligatures de cuir** (`LeatherDark`), ridelles haute (cintrée jusqu'à la crosse) et basse, plancher à 6 lattes, dossier du passager, **peau de fourrure** jetée dans la caisse et sac à l'avant (`Fur`), marchepieds du meneur, arceau de conduite à poignée de cuir, étrave.
- **Signature Mythique** (Art Bible §55.2) : **liseré braise Neon #E8343F** (`Ember`) le long des patins, des ridelles et de l'arceau, **2 lanternes de fer à cœur de braise** sur l'arceau ; braises (particules, code) aux repères `Embers_L`, `Embers_R` (talons des patins) et `Embers_Lantern`, sous une Part **séparée** `Embers`.
- Groupe `Gangline` (`MET_Glisse_DogSled_A_Gangline_Rope`, `_Gangline_Brass`) : bride, anneau de laiton, ligne de trait, 4 traits et 4 lignes de cou, **à la place exacte** des harnais de 4 chiens `MET_Animal_SledDog_Run` posés aux repères `Dog_WL`, `Dog_WR` (paire de timon) et `Dog_LL`, `Dog_LR` (paire de tête) : `chien:PivotTo(traineau.Markers.Dog_WL.WorldCFrame)`. Le code peut cacher le groupe quand le traîneau est exposé sans chiens.
- Repères : `Seat` (meneur debout sur les marchepieds, attribut `RidePose` = "Stand"), `Passenger` (hanches du passager assis dans la caisse, capacité *Passager*), `Runner_FL/FR/BL/BR` (contact des patins), `Bridle` (anneau), `Dog_*` (pivot de chaque chien, regard vers l'avant), `Tug_*` (anneau de trait du harnais de chaque chien). Collisions : `Hull` (caisse et patins, sans l'attelage) et `Bow` (arceau).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat` | (0,00 ; 0,36 ; 3,55) | LookVector (0 ; 0 ; -1) |
| `Passenger` | (0,00 ; 1,18 ; 1,30) | LookVector (0 ; 0 ; -1) |
| `Runner_FL` | (-1,10 ; 0,00 ; -3,00) | LookVector (0 ; 0 ; -1) |
| `Runner_FR` | (1,10 ; 0,00 ; -3,00) | LookVector (0 ; 0 ; -1) |
| `Runner_BL` | (-1,10 ; 0,00 ; 4,20) | LookVector (0 ; 0 ; -1) |
| `Runner_BR` | (1,10 ; 0,00 ; 4,20) | LookVector (0 ; 0 ; -1) |
| `Bridle` | (0,00 ; 1,05 ; -5,60) | LookVector (0 ; 0 ; -1) |
| `Embers_L` | (-1,10 ; 0,25 ; 4,50) | LookVector (0 ; 0 ; 1) |
| `Embers_R` | (1,10 ; 0,25 ; 4,50) | LookVector (0 ; 0 ; 1) |
| `Embers_Lantern` | (0,00 ; 2,60 ; 3,05) | — |
| `Dog_WL` | (-0,85 ; 0,00 ; -8,30) | LookVector (0 ; 0 ; -1) |
| `Tug_WL` | (-0,85 ; 1,84 ; -7,85) | LookVector (0 ; 0 ; 1) |
| `Dog_WR` | (0,85 ; 0,00 ; -8,30) | LookVector (0 ; 0 ; -1) |
| `Tug_WR` | (0,85 ; 1,84 ; -7,85) | LookVector (0 ; 0 ; 1) |
| `Dog_LL` | (-0,85 ; 0,00 ; -12,60) | LookVector (0 ; 0 ; -1) |
| `Tug_LL` | (-0,85 ; 1,84 ; -12,15) | LookVector (0 ; 0 ; 1) |
| `Dog_LR` | (0,85 ; 0,00 ; -12,60) | LookVector (0 ; 0 ; -1) |
| `Tug_LR` | (0,85 ; 1,84 ; -12,15) | LookVector (0 ; 0 ; 1) |

Repères `Embers_L`, `Embers_R`, `Embers_Lantern` : sous une Part invisible **séparée** `Embers` (pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien changer d'autre ; le palier de prestige n'en dépend pas.

Collisions : dossier `Colliders`, 2 Parts invisibles (Hull, Bow) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `RidePose` = "Stand", `Rarity` = "Mythic", `SpeedBonus` = 0.20, `DogModel` = "MET_Animal_SledDog_Run".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts |
|---|---|---|---|---|
| `MET_Glisse_Luge_A` | Luge en bois (Rare, +5 %) : frêne cintré, sangles tissées, plaid | 1,42 × 1,52 × 4,50 | 1192 / 1300 | 5 |
| `MET_Glisse_Snowboard_A` | Snowboard artisan (Épique, +10 %) : bois peint, fer forgé, cuir, laiton, filet ambre | 1,22 × 0,96 × 5,35 | 1360 / 1500 | 8 |
| `MET_Glisse_DogSled_A` | Traîneau à chiens (Mythique, +20 %, *Passager*) : liseré braise, attelage de 4 chiens | 2,54 × 3,75 × 27,07 | 2792 / 3600 | 10 |

Total : 5344 triangles. Y = hauteur ; Z = profondeur (avant vers −Z).

## Chien de l'attelage animé `MET_Animal_SledDog_Run` (squelette, 3 animations)

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1009** (corps 560 + yeux, truffe, oreilles, collier, harnais ; `_Anchor` 8) |
| MeshParts | 7 (`MET_Animal_SledDog_Run_Anchor`, `MET_Animal_SledDog_Run_DogNose`, `MET_Animal_SledDog_Run_DogCoat`, `MET_Animal_SledDog_Run_Fabric`, `MET_Animal_SledDog_Run_DogLight`, `MET_Animal_SledDog_Run_Harness_Brass`, `MET_Animal_SledDog_Run_Harness_Fabric`) |
| Os | 17 : `Root`, `Hips`, `Spine`, `Neck`, `Head`, `Tail1`, `Tail2`, `LegF1.L`, `LegF2.L`, `LegB1.L`, `LegB2.L`, `LegB3.L`, `LegF1.R`, `LegF2.R`, `LegB1.R`, `LegB2.R`, `LegB3.R` |
| Influences par sommet | 3 au plus (limite Roblox 4) |
| Size du chien (MeshParts seules, sans `_Anchor`) | **0,88 × 2,59 × 3,18 studs** (même géométrie que le chien debout, dont la fiche donne 3,59 en Z boîte `_Anchor` symétrique comprise) |
| Size avec `_Anchor` (boîte symétrique, pivot au sol au centre) | 0,89 × 2,59 × 3,59 studs |
| Fichier | `assets/models/animals/sled_dog_run.fbx` (205 Ko) |

| Animation | Fichier | Durée | Images relues | Os animés relus |
|---|---|---|---|---|
| `MET_Anim_SledDog_Idle` | `assets/models/animals/anim_sled_dog_idle.fbx` | 2,00 s (60 images à 30 i/s) | [[2, 62]] | 17 |
| `MET_Anim_SledDog_Walk` | `assets/models/animals/anim_sled_dog_walk.fbx` | 1,00 s (30 images à 30 i/s) | [[2, 32]] | 17 |
| `MET_Anim_SledDog_Run` | `assets/models/animals/anim_sled_dog_run.fbx` | 0,53 s (16 images à 30 i/s) | [[2, 18]] | 17 |

- `Run` : **galop rotatif** (postérieurs puis antérieurs, colonne qui se plie et s'étend, corps qui rebondit de 0,12 stud, queue tendue) ; `Walk` : pas en séquence latérale ; `Idle` : halètement, queue qui fouette, appui qui change. Toutes en boucle, rotations d'os seulement (plus la hauteur de `Root` pour le galop).
- Le code (Lead) joue `Run` pendant la descente (vitesse de lecture proportionnelle à la vitesse du traîneau), `Walk` au départ, `Idle` à l'arrêt ; les 4 chiens sont posés aux repères `Dog_*` du traîneau et déplacés avec lui (aucune physique propre). Décaler un peu la lecture entre les deux paires (0,1 s) pour casser la symétrie.
- Robes : même règle que le chenil (couleur de `DogCoat`, 4 robes ; harnais rouge `Harness_Fabric`).
- Repères (sous `Markers`, posés par `finish_glisse_dog_studio.luau`) : `Head` (crâne, regard −Z) et `Tug` (anneau de trait, au repos ; le trait du traîneau y arrive).

**Import du chien animé (Studio Director, après le « oui »)**, skill `import-blender-roblox` §2 bis :
1. Envoyer `assets/models/animals/sled_dog_run.fbx` (type Model) et les 3 `anim_sled_dog_*.fbx` (type **Animation**, directement par Open Cloud).
2. **Pas de `FinishImport`** (la RootPart du squelette fausse la mesure) : `ScaleTo(1 / 0,28)` si le modèle arrive à 1 m = 1 stud, mesure sur les MeshParts seules : **0,88 × 2,59 × 3,18 studs** attendus.
3. **Pas de demi-tour** : la tête arrive côté −Z (contrôle visuel obligatoire). Le modèle a une pièce fixe (`_Anchor`) : la RootPart du squelette doit exister ; sinon, translation seule puis rotation autour d'un point choisi.
4. Coller les IDs d'animation dans `tools/blender/finish_glisse_dog_studio.luau` (table `ANIMS`), sélectionner le modèle, coller le script : sortie `[MET] MET_Animal_SledDog_Run : 17 os, 3 animations`.
5. Contrôle : `KeyframeSequenceProvider:GetKeyframeSequenceAsync` (noms des Poses = noms des os), puis `Animator:LoadAnimation` + `Animator:StepAnimations` en Édition (`Length > 0`), et capture de l'attelage.

## Prestige et capacités (pour l'économie et le Lead)

| Objet | Rareté | S/D/L/P/M/Son | Total | Palier | Vitesse (mode libre) | Capacité |
|---|---|---|---|---|---|---|
| Luge en bois | Rare | 1/3/0/0/0/0 | 4 | 4–6 | +5 % | — (Rare : aucune) |
| Snowboard artisan | Épique | 2/3/2/1/0/0 | 8 | 8–10 | +10 % | à définir par l'économie (DEC-097 point 20) |
| Skis (existants) | Légendaire | 3/4/2/2/1/0 | 12 | 12–14 | +15 % | à définir |
| Traîneau à chiens | Mythique | 4/3/3/3/2/1 | 16 | 15–17 | +20 % | *Passager* (repère `Passenger`) |
| Motoneige (existante) | Divine | — | — | 18–22 | +25 % | *Passager*, *Grimpe* |

Ordre tenu : 4 < 8 < 12 < 16. **Motoneige** : le modèle existant (`MET_Vehicle_Snowmobile`, motoneige de service rouge) n'a pas la signature Divine (pièce `_Aurora`, poussière de cristal) : à habiller dans un lot suivant (« Motoneige de l'aurore »), non demandé ici.
Le M du traîneau (2) vient des chiens qui courent et des lanternes de braise (flamme qui respire, code) ; le son (1) est le crépitement proposé à ui-ux et au son (§55.6).

## Image envoyée avec le lot

- `assets/textures/glisse/MET_BoardTop_Artisan.png` (512 × 128, type Image) : dessus du snowboard, posé en `TextureID` sur `MET_Glisse_Snowboard_A_BoardTop` (ou `SurfaceAppearance.ColorMap`). Sans elle, la pièce garde la couleur noyer #7A5234 et reste juste.
- Aucune autre image : le bois des fixations et du traîneau (`WoodLight`) réutilise la texture déjà envoyée.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Glisse`) :
   - `FinishImport { name = "MET_Glisse_Luge_A", folder = "Glisse", x = 1.42, y = 1.52, z = 4.5, parts = 5 }`
   - `FinishImport { name = "MET_Glisse_Snowboard_A", folder = "Glisse", x = 1.22, y = 0.96, z = 5.35, parts = 8 }`
   - `FinishImport { name = "MET_Glisse_DogSled_A", folder = "Glisse", x = 2.54, y = 3.75, z = 27.07, parts = 10 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_glisse_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Primary`, `Secondary`, `BoardTop`, `BoardBase`, `LeatherDark`, `Brass`, `Fur`, `Ember`, `DogCoat`, `DogLight`, `DogNose` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse à faire à l'import, DEC-025).
- Animations du chien vérifiées seulement dans Blender (planche `glisse_dog_poses.png`) ; la déformation de 6 MeshParts skinnées sur un même squelette est une première pour le projet (les animaux de décor n'avaient qu'une MeshPart skinnée) : à vérifier sur ce modèle à l'import.
- Normales personnalisées du chien (ombrage continu robe / masque) : présentes dans le FBX, prise en compte par l'importeur non vérifiée (déjà signalé pour le chenil).
- Lignes de l'attelage statiques : elles suivent le traîneau, pas le rebond des chiens (écart de quelques centièmes de stud au galop). Pas de physique des chiens : posés par le code.
- Particules (braises, gerbe de neige), lueur animée et sons : à la charge du code (Lead, ui-ux, son) ; repères fournis.
- Snowboard : pose de l'avatar (de profil, genoux fléchis) à faire par le code ou une animation dédiée (DEC-094, animations gratuites d'abord).

## Résultat de l'import (Studio Director, 2026-12-09, « oui » du créateur à 13:16 UTC)

Statut : **importé dans Studio** (MET_Sandbox, version 378). Pas encore « vérifié en jeu ».

| Modèle | Asset ID | Size mesurée (studs) | MeshParts | Finition |
|---|---|---|---|---|
| `MET_Glisse_Luge_A` | 71545514205492 | 1,42 × 1,52 × 4,49 | 5 | 0 SurfaceAppearance, 1 collision, 7 repères |
| `MET_Glisse_Snowboard_A` | 125659623604094 | 1,22 × 0,96 × 5,35 | 8 | 1 SurfaceAppearance, 1 collision, 5 repères |
| `MET_Glisse_DogSled_A` | 117862210798987 | 2,54 × 3,75 × 27,07 | 10 | 1 SurfaceAppearance, 2 collisions, 15 repères |
| `MET_Animal_SledDog_Run` | 87744884453718 | 0,88 × 2,59 × 3,18 (MeshParts seules) | 6 | 17 os, 3 animations |

- Image `MET_BoardTop_Artisan` : 109238290921235, posée en `TextureID` sur `MET_Glisse_Snowboard_A_BoardTop` (couleur blanche) à la main : le script de finition ne le faisait pas.
- Animations du chien : Idle 76309488601937, Walk 110233750580544, Run 122673191710625 (« Approved »).
- `FinishImport` : écart ± 2 % respecté sur les 3 objets, demi-tour de façade appliqué, palette ; les clés hors palette (Rope, Primary, BoardTop, Brass…) sont posées par la finition comme prévu.
- **Chien, écart à la fiche** : il arrive **tête vers +Z**. Demi-tour, `RootPart.PivotOffset = CFrame.Angles(0, π, 0)`, puis `Markers` replacé sur le pivot (repère `Head` à −1,16 en Z, devant). `Animator` absent sous l'`AnimationController` : ajouté à la main.
- Contrôle : les 4 chiens posés aux repères `Dog_*` du traîneau, Run joué avec un décalage, tirent bien vers l'avant. Captures `import-glisse-studio-2026-12-09.jpg`, `-detail-` et `-basse-` (qualité basse).
- Rangement : `ReplicatedStorage.MET_Assets.Glisse` (le chien y est aussi). `MET_ImportStaging` vide.
- La chapelle `MET_Landmark_Chapel_A` (easter egg de la cloche du soir) était déjà importée le 2026-12-06 (140495137126377, `MET_Assets.Landmarks`) : rien n'a été renvoyé.

### Corrections des générateurs (Art, 2026-12-09, après l'import ; rien n'a été réexporté)

- `finish_glisse_studio.luau` (régénéré par `model_glisse.py`, table `TEXTURE_IDS` de `village_kit.py`) pose maintenant l'image `MET_BoardTop_Artisan` (`rbxassetid://109238290921235`) en `TextureID` sur `_BoardTop`, couleur blanche. Les autres lots qui utilisent `village_kit.write_finish` ne changent pas (table vide par défaut).
- Chien : Cause étudiée sur les FBX du dépôt (dump des nœuds par `io_scene_fbx.parse_fbx`) : réglages d'axes **identiques** pour les animaux de décor, les compagnons et le chien (GlobalSettings Y haut, nœuds racines à −90° en X, mêmes poses de liaison). Deux différences seulement : (a) le **premier nœud racine** du fichier (ordre alphabétique) est `_Rig` chez les animaux à socle (`Rig` < `Skin` < `Socle`), mais une **pièce fixe `_Anchor`** chez les compagnons et le chien, comme chez les bâtiments, qui arrivent tous avec un demi-tour ; (b) l'os `Root` est décalé en hauteur chez les animaux à socle. Hypothèse la plus probable : (a). **Non prouvée** (aucun banc d'import fait par l'Art).
- `finish_glisse_dog_studio.luau` (régénéré par `glisse_dog.py`) mesure le sens sur l'os `Tail2` (Z attendu +1,15) et fait le demi-tour seulement s'il le faut, pivot au sol, repères `Head` et `Tug` sur ce pivot ; l'`Animator` est ajouté même sous un `AnimationController` existant.
