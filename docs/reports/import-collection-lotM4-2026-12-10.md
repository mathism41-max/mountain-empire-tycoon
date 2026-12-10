# Import — Collection v7, lot M4 : 12 Épiques (objets 3D sans modèle) — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088) : lot M4 = les **Épiques qui sont des objets 3D sans modèle** (vérifiés dans `Config/Catalog` et l'audit v6), par ordre de visibilité en jeu. Mêmes règles que M1 à M3 : **aucun envoi Open Cloud, aucune insertion Studio**.

Visibilité : le **coffre de bienvenue** (Marcel, vers 10 min) et le **1er cadeau du jour** sont des coffres de glace à plancher Épique (`Config/EarlyMoments`, DEC-130 §2) : les Épiques sont les premiers objets que tout joueur reçoit. Ordre retenu : objets **tenus** et vus par les autres (`GearPogo`, `GadgetCowbell`, `GadgetCamera`), objets **posés** dans la vallée (`SpyglassBrass` ; `RadioVintage`, hors coffres mais donnée à tous au palier 2 ; `PosterAdvert`), **habillages** (`RideBoardCarved`, `SnowmobFlames`), **compagnon** (`PalOwlLantern`), puis les **habillages de remontées** (`TBarFresco` : le téléski est la 1re remontée de tout joueur ; `ChairWoodRetro`, `ChairRed`).

Épiques du catalogue (27) : déjà modélisés (`PalOwlSnowy`, `RideBoardPine`, `HatFur`, `PackGuide`, `PackSnowshoe`, `PackIceAxe`, `LauncherPine`, `IglooLantern`, `IglooForged`, `BigFirLantern`) ; sans maillage (effets, émotes, auras, impact : `SprayIce`, `SprayStars`, `EmoteCocoa`, `EmoteSnowman`, `AuraFlurry`, `AuraHearth`, `ImpactSnowman`) ; skis `SkisAuroraPaint` : **pas fait** (peinture, voir les limites). **12 faits ici.**

**12 FBX** : 6 objets complets, 3 habillages (`RideBoardCarved` sur la planche, `SnowmobFlames` sur la motoneige, `TBarFresco` sur la gare aval du téléski : `PivotTo(base:GetPivot())`), 2 **sièges complets** du télésiège qui remplacent le siège du kit (`ChairWoodRetro`, `ChairRed` : mêmes repères `Grip` et `Seat_1..4`) et 1 accessoire de compagnon (`PalOwlLantern`, soudé à l'os `Head`).

Budgets : ≤ 2 000 triangles par objet, ≤ 5 MeshParts, une matière par MeshPart, collisions séparées. Signature **Épique** (Art Bible §55.2) : **le fer forgé et une lueur chaude** : volutes noires (`Forged`) + lanterne ou ampoules ambre #FFB65C (`Light`, Neon) ; **aucun mouvement** (M = 0), aucune PointLight, aucun texte ni logo, aucune image nouvelle (bois clair, bois sombre et dessus du snowboard reprennent les textures déjà envoyées).

**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 12 objets (habillages rendus sur leur base, la motoneige recolorée).

## Fichiers

- Script : `tools/blender/model_collection_lotM4.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lotM4.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lotM4.blend`
- Export : `assets/models/collection/gearpogo.fbx` (71 Ko) → `MET_Collection_GearPogo`
- Export : `assets/models/collection/gadgetcowbell.fbx` (55 Ko) → `MET_Collection_GadgetCowbell`
- Export : `assets/models/collection/gadgetcamera.fbx` (51 Ko) → `MET_Collection_GadgetCamera`
- Export : `assets/models/collection/spyglassbrass.fbx` (62 Ko) → `MET_Collection_SpyglassBrass`
- Export : `assets/models/collection/radiovintage.fbx` (75 Ko) → `MET_Collection_RadioVintage`
- Export : `assets/models/collection/posteradvert.fbx` (62 Ko) → `MET_Collection_PosterAdvert`
- Export : `assets/models/collection/rideboardcarved.fbx` (55 Ko) → `MET_Collection_RideBoardCarved`
- Export : `assets/models/collection/snowmobflames.fbx` (51 Ko) → `MET_Collection_SnowmobFlames`
- Export : `assets/models/collection/palowllantern.fbx` (36 Ko) → `MET_Collection_PalOwlLantern`
- Export : `assets/models/collection/tbarfresco.fbx` (66 Ko) → `MET_Collection_TBarFresco`
- Export : `assets/models/collection/chairwoodretro.fbx` (63 Ko) → `MET_Collection_ChairWoodRetro`
- Export : `assets/models/collection/chairred.fbx` (69 Ko) → `MET_Collection_ChairRed`
- Image de contrôle : `assets/models/collection/collection_lotM4_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lotM4_porte.png`
- Image de contrôle : `assets/icons/collection/GearPogo.png`
- Image de contrôle : `assets/icons/collection/GadgetCowbell.png`
- Image de contrôle : `assets/icons/collection/GadgetCamera.png`
- Image de contrôle : `assets/icons/collection/SpyglassBrass.png`
- Image de contrôle : `assets/icons/collection/RadioVintage.png`
- Image de contrôle : `assets/icons/collection/PosterAdvert.png`
- Image de contrôle : `assets/icons/collection/RideBoardCarved.png`
- Image de contrôle : `assets/icons/collection/SnowmobFlames.png`
- Image de contrôle : `assets/icons/collection/PalOwlLantern.png`
- Image de contrôle : `assets/icons/collection/TBarFresco.png`
- Image de contrôle : `assets/icons/collection/ChairWoodRetro.png`
- Image de contrôle : `assets/icons/collection/ChairRed.png`
- Finition Studio : `tools/blender/finish_collection_lotM4_studio.luau` (généré, non exécuté)

## `MET_Collection_GearPogo`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1120** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,39 × 3,83 × 0,26 studs** (0,39 × 1,07 × 0,07 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GearPogo_Brass` | 176 | Metal | #B08D57 | — |
| `MET_Collection_GearPogo_Forged` | 700 | Metal | #2A2D33 | — |
| `MET_Collection_GearPogo_Light` | 64 | Neon | #FFB65C | — |
| `MET_Collection_GearPogo_Rubber` | 52 | Rubber | #1C1C1E | — |
| `MET_Collection_GearPogo_WoodDark` | 128 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Bâton sauteur de 3,8 studs : **pied de caoutchouc** (`Rubber`), **ressort et tige** de fer, tube de fer à **3 bagues de laiton** (`Brass`), **guidon en T** à poignées tournées de **bois sombre** (`WoodDark`, texture déjà envoyée) et pommeaux de laiton.
- Signature Épique : **4 volutes de fer forgé** (`Forged`) sous les repose-pieds et sous le guidon, **lanterne ambre** (`Light`, Neon #FFB65C) dans une cage de fer au sommet ; aucun mouvement du modèle (le rebond est celui du joueur).
- Repères : `Feet` (dessus des repose-pieds : le joueur s'y tient debout), `Grip_L` et `Grip_R` (mains), `Grip` (milieu du guidon) = main droite (`RightGripAttachment`) tant que la pose « Pogo » n'existe pas, `Tip` (pied : poussière de neige à chaque rebond), `Lamp`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 3,36 ; -0,00) | LookVector (0 ; 0 ; -1) |
| `Grip_L` | (-0,42 ; 3,36 ; -0,00) | LookVector (0 ; 0 ; -1) |
| `Grip_R` | (0,42 ; 3,36 ; -0,00) | LookVector (0 ; 0 ; -1) |
| `Feet` | (0,00 ; 0,92 ; -0,00) | LookVector (0 ; 0 ; -1) |
| `Tip` | (0,00 ; 0,00 ; -0,00) | — |
| `Lamp` | (0,00 ; 3,58 ; -0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `HoldPose` = "Pogo", `CollectionId` = "GearPogo", `Rarity` = "Epic", `SlotType` = "Hold".

## `MET_Collection_GadgetCowbell`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **716** (budget 1000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **0,73 × 1,87 × 0,53 studs** (0,20 × 0,52 × 0,15 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetCowbell_Brass` | 200 | Metal | #B08D57 | — |
| `MET_Collection_GadgetCowbell_Forged` | 348 | Metal | #2A2D33 | — |
| `MET_Collection_GadgetCowbell_LeatherDark` | 80 | Leather | #3E2C22 | — |
| `MET_Collection_GadgetCowbell_Light` | 8 | Neon | #FFB65C | — |
| `MET_Collection_GadgetCowbell_WoodDark` | 80 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Clarine à poignée de 1,9 stud (d'après les clarines du magasin `MET_KitShop_CowBells_8`, une seule, tenue en main) : **cloche de laiton** (`Brass`) au cercle et au battant de **fer**, **poignée tournée de bois sombre** (`WoodDark`, texture déjà envoyée) à virole de laiton, **dragonne de cuir** (`LeatherDark`).
- Signature Épique : **joug et 2 volutes de fer forgé** (`Forged`) entre la cloche et la poignée, **médaillon** de la face avant : soleil de fer forgé à **cœur ambre** (`Light`, Neon #FFB65C). Aucun mouvement du modèle (le code agite la clarine à l'appel).
- Repères : `Grip` (milieu de la poignée, regard vers l'avant) = main droite (`RightGripAttachment`) ; `Bell` (son de l'appel, capacité `Call` à 60 studs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 1,55 ; 0,01) | LookVector (0 ; 0 ; -1) |
| `Bell` | (0,00 ; 0,33 ; 0,01) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GadgetCowbell", `Rarity` = "Epic", `SlotType` = "Instant".

## `MET_Collection_GadgetCamera`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **670** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,23 × 1,26 × 1,11 studs** (0,34 × 0,35 × 0,31 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetCamera_Brass` | 224 | Metal | #B08D57 | — |
| `MET_Collection_GadgetCamera_Forged` | 256 | Metal | #2A2D33 | — |
| `MET_Collection_GadgetCamera_LeatherDark` | 102 | Leather | #3E2C22 | — |
| `MET_Collection_GadgetCamera_Light` | 64 | Neon | #FFB65C | — |
| `MET_Collection_GadgetCamera_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Chambre pliante d'époque de 1,3 stud (le trépied photo de l'arbre `MET_Tree_PhotoTripod`, appareil seul, tenu) : **caisse de bois clair** (`WoodLight`, texture déjà envoyée) cerclée de laiton, **soufflet de cuir** à 4 plis (`LeatherDark`), rails, objectif, viseur de **laiton** (`Brass`), lentille sombre, poignée de cuir.
- Signature Épique : **volutes de fer forgé** (`Forged`) sur les 2 flancs, **bras de flash** en fer forgé à volute, coupelle de laiton et **ampoule ambre** (`Light`, Neon #FFB65C ; l'éclair blanc du mode photo est du code).
- Repères : `Grip` (flanc droit, regard vers l'avant) = main droite ; `Lens` (axe de l'objectif, vers l'avant) ; `Flash`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,58 ; 0,32 ; 0,32) | LookVector (0 ; 0 ; -1) |
| `Lens` | (0,13 ; 0,32 ; -0,55) | LookVector (0 ; 0 ; -1) |
| `Flash` | (-0,42 ; 1,08 ; 0,18) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `HoldPose` = "TwoHands", `CollectionId` = "GadgetCamera", `Rarity` = "Epic", `SlotType` = "Instant".

## `MET_Collection_SpyglassBrass`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **996** (budget 1500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **2,12 × 5,29 × 2,84 studs** (0,59 × 1,48 × 0,80 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SpyglassBrass_Brass` | 246 | Metal | #B08D57 | — |
| `MET_Collection_SpyglassBrass_Forged` | 708 | Metal | #2A2D33 | — |
| `MET_Collection_SpyglassBrass_Light` | 12 | Neon | #FFB65C | — |
| `MET_Collection_SpyglassBrass_WoodDark` | 30 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Longue-vue de 4,8 studs : **lunette de laiton à 3 tirages** (`Brass`) et pare-soleil, cerclages et lentille de **fer** sombre, posée sur une tête et une fourche de fer ; **trépied de bois sombre** (`WoodDark`, texture déjà envoyée) à embouts et bagues de fer, cercle de fer entre les jambes.
- Signature Épique : **3 volutes de fer forgé** (`Forged`) sous la tête, **lanterne-tempête ambre** (`Light`, Neon #FFB65C) pendue au centre du trépied. Aucun mouvement du modèle.
- Oculaire à hauteur d'yeux (repère `Eyepiece`, côté arrière), la lunette vise l'avant (+Y Blender = -Z Roblox) en montant de 12° (`Lens`). `Star` (au-dessus) : point de départ de l'étoile de la capacité « Vigie » (code). Collision `Tripod`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Eyepiece` | (-0,00 ; 4,53 ; 1,41) | LookVector (0 ; 0 ; 1) |
| `Lens` | (-0,00 ; 5,12 ; -1,38) | LookVector (0 ; 0 ; -1) |
| `Lamp` | (-0,00 ; 2,38 ; -0,01) | — |
| `Star` | (-0,00 ; 5,98 ; -0,01) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Tripod) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "SpyglassBrass", `Rarity` = "Epic", `SlotType` = "SmallDecor".

## `MET_Collection_RadioVintage`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1296** (budget 1500) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **1,48 × 4,20 × 1,52 studs** (0,41 × 1,18 × 0,43 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RadioVintage_Brass` | 408 | Metal | #B08D57 | — |
| `MET_Collection_RadioVintage_FabricCream` | 32 | Fabric | #EDE3CF | — |
| `MET_Collection_RadioVintage_Forged` | 724 | Metal | #2A2D33 | — |
| `MET_Collection_RadioVintage_Light` | 36 | Neon | #FFB65C | — |
| `MET_Collection_RadioVintage_WoodDark` | 96 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Radio « cathédrale » de 1,9 stud sur un guéridon de 2,3 studs (4,4 au total, lisible dans la vallée) : **caisse en arche de bois sombre** (`WoodDark`, texture déjà envoyée), **toile crème** (`FabricCream`), **cadre et 5 barreaux de laiton** (`Brass`), 2 boutons de laiton ; plateau de bois cerclé de laiton.
- Signature Épique : **cadran ambre** (`Light`, Neon #FFB65C, aiguille de fer) ; **fer forgé** (`Forged`) : 3 pieds galbés à **6 volutes** (pieds et consoles), cercle d'entretoise, **cimier de 2 volutes** sur l'arche. Aucun mouvement ; la musique et le son d'ambiance (proposés) partent du repère `Sound`.
- Face avant +Y (= -Z Roblox, vers le joueur à la pose). Collisions `Table` et `Radio`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sound` | (0,00 ; 3,16 ; -0,38) | LookVector (0 ; 0 ; -1) |
| `Dial` | (0,00 ; 2,66 ; -0,35) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Table, Radio) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "RadioVintage", `Rarity` = "Epic", `SlotType` = "SmallDecor".

## `MET_Collection_PosterAdvert`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1030** (budget 1200) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **2,60 × 4,33 × 1,77 studs** (0,73 × 1,21 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PosterAdvert_FabricCream` | 44 | Fabric | #EDE3CF | — |
| `MET_Collection_PosterAdvert_Forged` | 774 | Metal | #2A2D33 | — |
| `MET_Collection_PosterAdvert_Light` | 172 | Neon | #FFB65C | — |
| `MET_Collection_PosterAdvert_PosterSky` | 12 | SmoothPlastic | #8FB7D9 | — |
| `MET_Collection_PosterAdvert_Red` | 28 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- Porte-affiche de 4,6 studs **tout en fer forgé** (`Forged`) : 2 montants et cadre ; **affiche** toilée à marge crème (`FabricCream`), **ciel d'hiver** (`PosterSky`), **montagne rouge** à 2 sommets enneigés (`Red`, neige crème), bandeau rouge **sans texte** (DEC-050), **soleil ambre** (`Light`).
- Signature Épique : **cimier de 4 volutes de fer forgé** (`Forged`) et pointe, **2 lampes col-de-cygne** en fer à ampoule ambre (`Light`, Neon #FFB65C) tournées vers l'affiche, pieds de fer à 4 volutes.
- Objet consommable : l'affiche s'utilise depuis le sac (+20 % de clients, 15 min). **Proposition** : le code la pose devant la billetterie (repère `Front` vers les clients) tant que l'effet dure, puis la retire. Collision `Board`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Front` | (0,00 ; 2,35 ; 0,23) | LookVector (0 ; 0 ; -1) |
| `Lamp_L` | (-0,73 ; 4,00 ; -0,62) | — |
| `Lamp_R` | (0,73 ; 4,00 ; -0,62) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Board) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `CollectionId` = "PosterAdvert", `Rarity` = "Epic", `SlotType` = "Consumable".

## `MET_Collection_RideBoardCarved`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **882** (budget 900) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,22 × 0,96 × 5,35 studs** (0,34 × 0,27 × 1,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RideBoardCarved_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_RideBoardCarved_Forged` | 834 | Metal | #2A2D33 | — |
| `MET_Collection_RideBoardCarved_Light` | 40 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- **Habillage** de `MET_Glisse_Snowboard_A` (attribut `OverlayOf`) : boîte `_Anchor` symétrique = boîte de la planche (X ± 0,61, Y ± 2,68, Z 0 à 0,96 studs Blender), donc `piece:PivotTo(planche:GetPivot())` puis soudure. Toutes les pièces sont posées par **lancer de rayons sur le dessus de la planche** (`BoardTop`) et coupées aux fixations : rien ne flotte ni ne passe sous une fixation.
- **Gravure de fer forgé** (`Forged`, 12 tronçons) : **rosace de 4 volutes** au centre, **paires de volutes adossées** à la spatule et au talon, **filets** le long des 2 carres. **5 pastilles ambre** (`Light`, Neon #FFB65C) au cœur de la rosace et au bout des paires.
- La planche garde sa texture de dessus (`MET_BoardTop_Artisan`) : aucune image nouvelle. Repères de la planche inchangés (ceux de `MET_Glisse_Snowboard_A`).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Glisse_Snowboard_A", `CollectionId` = "RideBoardCarved", `Rarity` = "Epic", `SlotType` = "Ride".

## `MET_Collection_SnowmobFlames`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **834** (budget 1000) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **3,95 × 4,54 × 12,20 studs** (1,11 × 1,27 × 3,42 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SnowmobFlames_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_SnowmobFlames_Fire` | 408 | Neon | #FF8A3A | — |
| `MET_Collection_SnowmobFlames_Forged` | 210 | Metal | #2A2D33 | — |
| `MET_Collection_SnowmobFlames_Light` | 208 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- **Habillage** de `MET_Vehicle_Snowmobile` (attribut `OverlayOf`) : même boîte `_Anchor` que la motoneige (X ± 1,98, Y ± 6,10, Z 0 à 4,54 studs Blender), donc **même pivot** que l'habillage de l'aurore (lot M2) ; le code soude ses pièces sur la motoneige.
- **Flammes** (10 langues sur les 2 flancs) posées par **lancer de rayons sur le capot** (pièces `Red` et `Steel` de la motoneige) : par flanc, 3 grandes flammes orange (`Fire`, Neon #FF8A3A) qui naissent larges derrière le phare et se resserrent en filant vers l'arrière, 2 flammes ambre (`Light`, Neon #FFB65C) par-dessus.
- Signature Épique : **pare-buffle de fer forgé** (`Forged`) devant le nez, entre les skis, arceau, traverse et **2 volutes**. Lueur chaude = les flammes Neon ; aucun mouvement (le « démarrage en trombe » est du code). Repères `Spark_L`, `Spark_R` (étincelles proposées au démarrage en trombe, 3 s).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Spark_L` | (-1,70 ; 1,90 ; -4,55) | — |
| `Spark_R` | (1,70 ; 1,90 ; -4,55) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Vehicle_Snowmobile", `CollectionId` = "SnowmobFlames", `Rarity` = "Epic", `SlotType` = "SkinSnowmob".

## `MET_Collection_PalOwlLantern`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **276** (budget 500) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,02 × 1,59 × 1,83 studs** (0,29 × 0,45 × 0,51 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PalOwlLantern_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_PalOwlLantern_Brass` | 128 | Metal | #B08D57 | — |
| `MET_Collection_PalOwlLantern_Forged` | 112 | Metal | #2A2D33 | — |
| `MET_Collection_PalOwlLantern_Light` | 28 | Neon | #FFB65C | — |

Pièces nommées pour le code :
- **Accessoire** de `MET_Companion_Owl` (attribut `AccessoryOf`) : boîte `_Anchor` symétrique autour de l'origine de la chouette (X ± 0,51, Y ± 0,91, Z 0 à 1,59 studs Blender) : à la pose de repos, `PivotTo` sur le pivot de la chouette tombe juste. Le code soude ensuite l'accessoire à l'os `Head` (attribut `AttachBone` ; un `Bone` est un Attachment : `RigidConstraint` entre le repère `Bail` et le point `Carry` de la chouette, bout du bec).
- **Lanterne de laiton** (`Brass`) de 0,5 stud tenue au bec par son anse, **cœur ambre** (`Light`, Neon #FFB65C), **cimier de 2 volutes de fer forgé** (`Forged`). Repère `Lamp` (lueur de la capacité « éclaire la nuit »).
- La chouette de base porte déjà une lanterne de fer au cou (`_Iron`, `_Light`) : **proposition** : la masquer quand l'accessoire est porté (une seule lanterne).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Bail` | (0,00 ; 1,19 ; -0,31) | LookVector (0 ; 0 ; -1) |
| `Lamp` | (0,00 ; 0,75 ; -0,78) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `AccessoryOf` = "MET_Companion_Owl", `AttachBone` = "Head", `CollectionId` = "PalOwlLantern", `Rarity` = "Epic", `SlotType` = "Companion".

## `MET_Collection_TBarFresco`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1112** (budget 1500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **12,98 × 8,27 × 12,00 studs** (3,63 × 2,32 × 3,36 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_TBarFresco_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_TBarFresco_Forged` | 600 | Metal | #2A2D33 | — |
| `MET_Collection_TBarFresco_FrescoFir` | 160 | SmoothPlastic | #2F5A43 | — |
| `MET_Collection_TBarFresco_Light` | 88 | Neon | #FFB65C | — |
| `MET_Collection_TBarFresco_Plaster` | 176 | Plaster | #ECE6DA | — |
| `MET_Collection_TBarFresco_RockFar` | 80 | SmoothPlastic | #4E596B | — |

Pièces nommées pour le code :
- **Habillage** de `MET_Lift_StationBottom_A_Look1` (gare aval du téléski, `TrackModels.TBarStationAssets`, attribut `OverlayOf`) : boîte `_Anchor` symétrique = boîte de la gare (X ± 6,49, Y ± 6,00, Z 0 à 8,27 studs Blender), donc `PivotTo(gare:GetPivot())` (pivot = centre de la poulie au sol). Faces des murs **mesurées par lancer de rayons** sur le FBX de la gare (mur latéral x = 5,60, mur avant y = -5,60).
- **Fresques peintes sur enduit** (`Plaster`), sans aucun texte : chaîne de **montagnes** (`RockFar`) aux sommets enneigés, **rang de sapins** (`FrescoFir`), **soleil ambre** (`Light`, Neon) ; grande fresque au-dessus de la porte (3,3 × 1,25 studs), petite fresque sous la fenêtre ; **encadrement peint** de la fenêtre à fronton (soleil ambre au fronton), à la manière des façades peintes des Alpes.
- Signature Épique : **cadres de fer forgé** (`Forged`) à volutes, appui et 2 consoles de fer sous la fenêtre, **2 lanternes ambre** sur consoles de fer de part et d'autre de la porte (repères `Lamp_1`, `Lamp_2`). Les murs gardent leur couleur choisie par le joueur (emplacements `_BlockDark`, `_BlockLight` inchangés).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lamp_1` | (6,35 ; 3,73 ; 4,62) | — |
| `Lamp_2` | (6,35 ; 3,73 ; 2,20) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Lift_StationBottom_A_Look1", `CollectionId` = "TBarFresco", `Rarity` = "Epic", `SlotType` = "SkinTBar".

## `MET_Collection_ChairWoodRetro`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1000** (budget 2000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **8,60 × 8,85 × 4,60 studs** (2,41 × 2,48 × 1,29 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_ChairWoodRetro_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_ChairWoodRetro_Brass` | 52 | Metal | #B08D57 | — |
| `MET_Collection_ChairWoodRetro_Forged` | 784 | Metal | #2A2D33 | — |
| `MET_Collection_ChairWoodRetro_Light` | 24 | Neon | #FFB65C | — |
| `MET_Collection_ChairWoodRetro_WoodLight` | 132 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Siège complet** qui remplace le siège du télésiège (attribut `ReplaceOf` = `MET_KitChair_Seat_A`) : même boîte `_Anchor` que le siège réaliste (X ± 4,30, Y ± 2,30, Z 0 à 8,85 studs Blender), même pivot (repose-pieds), **mêmes repères** `Grip` (pince, 8,5 studs) et `Seat_1` à `Seat_4` (Config/ChairLift.SeatPlaces) : `ChairRideService` peut le poser à la place du siège sans autre changement.
- Assise de 5 lattes, **dossier de 5 lattes** et planche du repose-pieds en **bois clair** (`WoodLight`, texture déjà envoyée) : le télésiège d'autrefois, 4 places.
- Signature Épique : **suspente, joug, accoudoirs et repose-pieds de fer forgé** (`Forged`) à **4 volutes** (2 sous la pince, 2 sous les accoudoirs), **2 lanternes ambre** (`Light`, Neon #FFB65C) aux bouts du joug (repères `Lamp_L`, `Lamp_R`), pince et bagues de laiton (`Brass`). Pas de garde-corps mobile (siège rétro).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 8,50 ; 0,00) | — |
| `Seat_1` | (-2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Lamp_L` | (-3,80 ; 5,00 ; 1,25) | — |
| `Lamp_R` | (3,80 ; 5,00 ; 1,25) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ReplaceOf` = "MET_KitChair_Seat_A", `CollectionId` = "ChairWoodRetro", `Rarity` = "Epic", `SlotType` = "SkinChair".

## `MET_Collection_ChairRed`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1096** (budget 2000) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **8,60 × 8,85 × 4,60 studs** (2,41 × 2,48 × 1,29 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_ChairRed_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_ChairRed_Brass` | 52 | Metal | #B08D57 | — |
| `MET_Collection_ChairRed_FabricCream` | 96 | Fabric | #EDE3CF | — |
| `MET_Collection_ChairRed_Forged` | 784 | Metal | #2A2D33 | — |
| `MET_Collection_ChairRed_Light` | 24 | Neon | #FFB65C | — |
| `MET_Collection_ChairRed_PaintRed` | 132 | Wood | #A8262C | — |

Pièces nommées pour le code :
- **Siège complet** qui remplace le siège du télésiège (attribut `ReplaceOf` = `MET_KitChair_Seat_A`) : même boîte `_Anchor` que le siège réaliste (X ± 4,30, Y ± 2,30, Z 0 à 8,85 studs Blender), même pivot (repose-pieds), **mêmes repères** `Grip` (pince, 8,5 studs) et `Seat_1` à `Seat_4` (Config/ChairLift.SeatPlaces) : `ChairRideService` peut le poser à la place du siège sans autre changement.
- Lattes et repose-pieds en **bois peint rouge** (`PaintRed`, matière Wood) et **4 coussins crème** (`FabricCream`) assise et dossier : la même structure que le siège rétro (kit commun, DEC-084).
- Signature Épique : **suspente, joug, accoudoirs et repose-pieds de fer forgé** (`Forged`) à **4 volutes** (2 sous la pince, 2 sous les accoudoirs), **2 lanternes ambre** (`Light`, Neon #FFB65C) aux bouts du joug (repères `Lamp_L`, `Lamp_R`), pince et bagues de laiton (`Brass`). Pas de garde-corps mobile (siège rétro).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 8,50 ; 0,00) | — |
| `Seat_1` | (-2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (-0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_3` | (0,95 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Seat_4` | (2,85 ; 1,90 ; -0,10) | LookVector (0 ; 0 ; -1) |
| `Lamp_L` | (-3,80 ; 5,00 ; 1,25) | — |
| `Lamp_R` | (3,80 ; 5,00 ; 1,25) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `ReplaceOf` = "MET_KitChair_Seat_A", `CollectionId` = "ChairRed", `Rarity` = "Epic", `SlotType` = "SkinChair".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|
| `MET_Collection_GearPogo` | `GearPogo` | Epic | `Hold` | 1,39 × 3,83 × 0,26 | 1120 / 1500 | 5 | 2/3/2/1/0/1 = 9 |
| `MET_Collection_GadgetCowbell` | `GadgetCowbell` | Epic | `Instant` | 0,73 × 1,87 × 0,53 | 716 / 1000 | 5 | 2/3/2/0/0/1 = 8 |
| `MET_Collection_GadgetCamera` | `GadgetCamera` | Epic | `Instant` | 1,23 × 1,26 × 1,11 | 670 / 1200 | 5 | 2/3/2/0/0/1 = 8 |
| `MET_Collection_SpyglassBrass` | `SpyglassBrass` | Epic | `SmallDecor` | 2,12 × 5,29 × 2,84 | 996 / 1500 | 4 | 3/3/2/0/0/1 = 9 |
| `MET_Collection_RadioVintage` | `RadioVintage` | Epic | `SmallDecor` | 1,48 × 4,20 × 1,52 | 1296 / 1500 | 5 | 2/3/2/0/0/2 = 9 |
| `MET_Collection_PosterAdvert` | `PosterAdvert` | Epic | `Consumable` | 2,60 × 4,33 × 1,77 | 1030 / 1200 | 5 | 3/3/2/0/0/1 = 9 |
| `MET_Collection_RideBoardCarved` | `RideBoardCarved` | Epic | `Ride` | 1,22 × 0,96 × 5,35 | 882 / 900 | 2 (+ `_Anchor`) | 1/3/2/1/0/1 = 8 |
| `MET_Collection_SnowmobFlames` | `SnowmobFlames` | Epic | `SkinSnowmob` | 3,95 × 4,54 × 12,20 | 834 / 1000 | 3 (+ `_Anchor`) | 2/3/3/0/0/1 = 9 |
| `MET_Collection_PalOwlLantern` | `PalOwlLantern` | Epic | `Companion` | 1,02 × 1,59 × 1,83 | 276 / 500 | 3 (+ `_Anchor`) | 2/3/2/1/0/1 = 9 |
| `MET_Collection_TBarFresco` | `TBarFresco` | Epic | `SkinTBar` | 12,98 × 8,27 × 12,00 | 1112 / 1500 | 5 (+ `_Anchor`) | 2/3/2/0/0/1 = 8 |
| `MET_Collection_ChairWoodRetro` | `ChairWoodRetro` | Epic | `SkinChair` | 8,60 × 8,85 × 4,60 | 1000 / 2000 | 4 (+ `_Anchor`) | 2/3/2/0/0/1 = 8 |
| `MET_Collection_ChairRed` | `ChairRed` | Epic | `SkinChair` | 8,60 × 8,85 × 4,60 | 1096 / 2000 | 5 (+ `_Anchor`) | 2/3/2/0/0/1 = 8 |

Total : **11028 triangles** pour 12 FBX. Affichés : motoneige 1 276 + habillage 826 = **2102** ; snowboard + gravure 874 (habillage seul).

Palier Épique (§55.2) : 8 à 10, D ≥ 3, lumière ou particules ≥ 2, M = 0. Notes proposées par l'Art (le son suppose les sons proposés : rien n'est codé).

## Clés et matières

Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `Forged` | #2A2D33 | Metal | fer forge noir des volutes, cercles et pieds (signature Epique, meme couleur que Iron, reprise du lot 3) |
| `Brass` | #B08D57 | Metal | laiton (reprise des lots A a K) |
| `LeatherDark` | #3E2C22 | Leather | cuir sombre (reprise du lot 3) |
| `Fire` | #FF8A3A | Neon | flammes (reprise du lot M1) : grandes flammes de la motoneige |
| `PosterSky` | #8FB7D9 | SmoothPlastic | ciel d'hiver de l'affiche publicitaire |
| `PaintRed` | #A8262C | Wood | bois peint rouge des sieges rouges (matiere Wood, sans texture) |
| `FrescoFir` | #2F5A43 | SmoothPlastic | vert sapin peint des fresques du teleski |

Clés de la palette reprises : `Light` (#FFB65C Neon), `WoodDark`, `WoodLight` (textures déjà envoyées), `Rubber`, `FabricCream`, `Red`, `Plaster` et `RockFar` (fresques) ; `WoodDark` du poste de radio, des poignées et du trépied ; `WoodLight` du siège rétro et de l'appareil photo.

## Recoloration de la motoneige à flammes (proposition)

Quand l'habillage est porté, `SnowmobileService` recolore déjà le corps (`Config/Snowmobile.Skins.SnowmobFlames` : aujourd'hui orange braise sur noir). Avec les flammes Neon orange, un corps orange ne laisse plus voir les flammes. **Proposition** de l'Art (fichier du **Lead**) :

| Pièce de `MET_Vehicle_Snowmobile` | Couleur | Matière |
|---|---|---|
| `_Red` | #1A1617 | SmoothPlastic |
| `_Steel` | #2A2D33 | Metal |

Pose de l'habillage : `MET_Collection_SnowmobFlames:Clone()`, `PivotTo(motoneige:GetPivot())`, soudé, sans collision (même chemin que `SnowmobileAurora`, lot M2).

## Usages

Usages proposés (rien n'est codé) :

| Objet | Pose et repères | Effet ou son proposé |
|---|---|---|
| `GearPogo` | debout sur `Feet`, mains `Grip_L`/`Grip_R` (pose « Pogo ») | poussière de neige à `Tip` à chaque rebond, « boing » de ressort |
| `GadgetCowbell` | `Grip` main droite | tintement de clarine à `Bell` (appel 60 studs) |
| `GadgetCamera` | `Grip` main droite, 2 mains | déclic, éclair blanc bref à `Flash` |
| `SpyglassBrass` | posée ; `Eyepiece` à hauteur d'yeux | étoile de « Vigie » partant de `Star` |
| `RadioVintage` | posée sur son guéridon | musique douce à `Sound` (20 studs) |
| `PosterAdvert` | posée par le code devant la billetterie (`Front`) pendant 15 min | froissement de papier |
| `RideBoardCarved` | soudée sur la planche | traînée de neige de la planche teintée ambre (P = 1) |
| `SnowmobFlames` | soudée sur la motoneige | étincelles à `Spark_L`/`Spark_R` au démarrage en trombe |
| `PalOwlLantern` | `Bail` sur `Carry` (os `Head`) | lueur de la capacité « éclaire la nuit » à `Lamp`, teintée ambre (P = 1) |
| `TBarFresco` | soudée sur la gare aval | lanternes `Lamp_1`, `Lamp_2` allumées la nuit (Neon, budget de la vallée) |
| `ChairWoodRetro`, `ChairRed` | à la place du siège (`Grip`, `Seat_1..4`) | grincement de bois au départ |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_GearPogo", folder = "Collection", x = 1.39, y = 3.83, z = 0.26, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GadgetCowbell", folder = "Collection", x = 0.73, y = 1.87, z = 0.53, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GadgetCamera", folder = "Collection", x = 1.23, y = 1.26, z = 1.11, parts = 5 }`
   - `FinishImport { name = "MET_Collection_SpyglassBrass", folder = "Collection", x = 2.12, y = 5.29, z = 2.84, parts = 4 }`
   - `FinishImport { name = "MET_Collection_RadioVintage", folder = "Collection", x = 1.48, y = 4.2, z = 1.52, parts = 5 }`
   - `FinishImport { name = "MET_Collection_PosterAdvert", folder = "Collection", x = 2.6, y = 4.33, z = 1.77, parts = 5 }`
   - `FinishImport { name = "MET_Collection_RideBoardCarved", folder = "Collection", x = 1.22, y = 0.96, z = 5.35, parts = 3 }`
   - `FinishImport { name = "MET_Collection_SnowmobFlames", folder = "Collection", x = 3.95, y = 4.54, z = 12.2, parts = 4 }`
   - `FinishImport { name = "MET_Collection_PalOwlLantern", folder = "Collection", x = 1.02, y = 1.59, z = 1.83, parts = 4 }`
   - `FinishImport { name = "MET_Collection_TBarFresco", folder = "Collection", x = 12.98, y = 8.27, z = 12, parts = 6 }`
   - `FinishImport { name = "MET_Collection_ChairWoodRetro", folder = "Collection", x = 8.6, y = 8.85, z = 4.6, parts = 5 }`
   - `FinishImport { name = "MET_Collection_ChairRed", folder = "Collection", x = 8.6, y = 8.85, z = 4.6, parts = 6 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lotM4_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Forged`, `Brass`, `LeatherDark`, `Fire`, `PosterSky`, `PaintRed`, `FrescoFir` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). Aucun envoi Open Cloud.
- **Non fait** : `SkisAuroraPaint` (skis peints aurore) est une peinture : nouvelle image (à envoyer) ou recoloration du code ; à trancher. Le mot « aurore » est la signature Divine (§55.2) : pour un Épique, proposition d'une peinture sans pièce `_Aurora` animée.
- **Sièges du télésiège** : modèles complets à poser **à la place** du siège du kit (le code choisit : seulement le siège où monte le joueur, ou toute la ligne ; toute la ligne = jusqu'à ~1 100 triangles par siège, contre 920 à 1 640 pour le kit). Pas de garde-corps mobile : `ChairLift.BarOpenDeg` ne s'applique pas à ces sièges.
- **Cabine à fresque** : habillage de la gare aval **palier 1** (`_Look1`, seule gare d'Art du téléski aujourd'hui) ; si une gare `_Look2`/`_Look3` arrive, il faudra un habillage par apparence.
- **Habillages** (`RideBoardCarved`, `SnowmobFlames`) : visibles seulement quand le Lead les pose (même contrat que `SnowmobileAurora`). **Motoneige** : recoloration noire proposée (sinon les flammes orange se perdent sur le corps orange).
- **Chouette à la lanterne** : l'accessoire suit l'os `Head` seulement si le code le soude (`RigidConstraint` sur le point `Carry`) ; la lanterne de fer du cou de la chouette de base est masquée sur la carte et la planche (proposition : la masquer aussi en jeu).
- **Bâton sauteur** : il faut une pose « Pogo » (Lead) ; en attendant, `Grip` est tenu dans la main droite.
- **Affiche** : objet consommable ; sa pose devant la billetterie pendant l'effet est une proposition.
- **Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est envoyée.
- Sons, effets et capacités : seulement des **repères** et des propositions ; rien n'est codé.
