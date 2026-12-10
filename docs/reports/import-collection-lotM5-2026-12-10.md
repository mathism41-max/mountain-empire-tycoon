# Import — Collection v7, lot M5 : 6 Rares et 1 Commun (objets 3D sans modèle) — 2026-12-10

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : Studio Director, 2026-12-10 (agent Art permanent, DEC-088) : lot M5 = les **Rares puis les Communs qui sont des objets 3D sans modèle** (vérifiés dans `Config/Catalog` et l'audit v6), par ordre de visibilité. Mêmes règles que M1 à M4 : **aucun envoi Open Cloud, aucune insertion Studio**. Les coffres de rareté et l'arène (DEC-133, autre agent Art) ne sont pas touchés.

Rares du catalogue (18) : déjà modélisés (`PalMarmot`, `RideSledWood`, `SnowmanSkier`, `SnowmanFamily`, `BigFirWool`) ; sans maillage (traînées, danses, aura : `TrailFlakes`, `TrailBlueMist`, `TrailStars`, `DanceChamois`, `DanceWaltz`, `DanceJig`, `AuraFrost`) ; **6 objets 3D faits ici**, dans l'ordre de visibilité : `SignCarvedWood` (habillage des panneaux, vu sur chaque piste), `RideSledRed` (habillage de la luge), `GadgetShovel` et `GadgetThermos` (tenus), `PalMarmotBeanie` (accessoire de la marmotte), `PotionSpeed` (consommable).

Communs du catalogue (28) : déjà modélisés (compagnons, décors et façades des lots 1 et 2) ; sans maillage (autocollants = images, émotes, titres, impact `ImpactPof`) ; **1 objet 3D fait ici** : `PotionLuckCocoa`. Les 4 autocollants demandent des images (voir les limites).

**7 FBX** : 4 objets complets, 2 habillages (`SignCarvedWood` sur les 4 panneaux de piste, `RideSledRed` sur la luge : `PivotTo(base:GetPivot())`) et 1 accessoire de compagnon (`PalMarmotBeanie`, soudé à l'os `Head`).

Budgets : ≤ 2 000 triangles par objet (visé < 1 200), ≤ 5 MeshParts, une matière par MeshPart. Signatures (Art Bible §55.2) : **Rare** = un accessoire **textile ou végétal** (ruban rouge, plaid, laine tricotée, guirlande de sapin), aucun mouvement ; **Commun** = couleurs de la palette, rien qui brille. Aucun Neon, aucune PointLight, aucun texte ni logo, aucune image nouvelle.

**Cartes 512 × 512** (fond transparent, cadrage 3/4) : `assets/icons/collection/<Id>.png` pour les 7 objets (habillages rendus sur leur base : panneau vert, luge recolorée, marmotte peinte).

## Fichiers

- Script : `tools/blender/model_collection_lotM5.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_collection_lotM5.py -- . [--no-render]`
- Source : `assets/blender/collection/collection_lotM5.blend`
- Export : `assets/models/collection/signcarvedwood.fbx` (64 Ko) → `MET_Collection_SignCarvedWood`
- Export : `assets/models/collection/ridesledred.fbx` (49 Ko) → `MET_Collection_RideSledRed`
- Export : `assets/models/collection/gadgetshovel.fbx` (45 Ko) → `MET_Collection_GadgetShovel`
- Export : `assets/models/collection/gadgetthermos.fbx` (43 Ko) → `MET_Collection_GadgetThermos`
- Export : `assets/models/collection/palmarmotbeanie.fbx` (32 Ko) → `MET_Collection_PalMarmotBeanie`
- Export : `assets/models/collection/potionspeed.fbx` (48 Ko) → `MET_Collection_PotionSpeed`
- Export : `assets/models/collection/potionluckcocoa.fbx` (38 Ko) → `MET_Collection_PotionLuckCocoa`
- Image de contrôle : `assets/models/collection/collection_lotM5_sheet.png`
- Image de contrôle : `assets/models/collection/collection_lotM5_porte.png`
- Image de contrôle : `assets/icons/collection/SignCarvedWood.png`
- Image de contrôle : `assets/icons/collection/RideSledRed.png`
- Image de contrôle : `assets/icons/collection/GadgetShovel.png`
- Image de contrôle : `assets/icons/collection/GadgetThermos.png`
- Image de contrôle : `assets/icons/collection/PalMarmotBeanie.png`
- Image de contrôle : `assets/icons/collection/PotionSpeed.png`
- Image de contrôle : `assets/icons/collection/PotionLuckCocoa.png`
- Finition Studio : `tools/blender/finish_collection_lotM5_studio.luau` (généré, non exécuté)

## `MET_Collection_SignCarvedWood`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **936** (budget 1200) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **2,95 × 7,73 × 1,14 studs** (0,83 × 2,16 × 0,32 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_SignCarvedWood_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_SignCarvedWood_Fabric` | 504 | Fabric | #C8282E | — |
| `MET_Collection_SignCarvedWood_Fir` | 252 | Grass | #1F3B2D | — |
| `MET_Collection_SignCarvedWood_Snow` | 24 | Snow | #F4F7FB | — |
| `MET_Collection_SignCarvedWood_WoodDark` | 124 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Collection_SignCarvedWood_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- **Habillage** commun aux 4 panneaux `MET_Sign_Piste_{Green,Blue,Red,Black}` (même gabarit ; attribut `OverlayOf`, comme le cadre de fer forgé `PisteSignIron`) : boîte `_Anchor` symétrique autour du centre de la boîte du panneau (décalage Y de 0,08 stud Blender ; X ± 1,47, Y ± 0,57, Z 0 à 7,73), donc `PivotTo(panneau:GetPivot())` tombe juste.
- **Cadre de bois sombre** (`WoodDark`, texture déjà envoyée) autour du panneau, **lambrequin à 7 dents** dessous, 2 épis, **petit toit à 2 pans** de bois clair (`WoodLight`) **enneigé** (`Snow`) et fronton.
- Signature Rare : **guirlandes de sapin** (`Fir`) en feston sous le panneau et sous le toit, **3 nœuds de ruban rouge** (`Fabric`). Le panneau garde sa couleur et son symbole (lisibilité, daltonisme) : rien ne le couvre. Aucun texte.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Sign_Piste_*", `CollectionId` = "SignCarvedWood", `Rarity` = "Rare", `SlotType` = "SkinSigns".

## `MET_Collection_RideSledRed`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **798** (budget 900) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,42 × 1,66 × 4,50 studs** (0,40 × 0,46 × 1,26 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_RideSledRed_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_RideSledRed_Fabric` | 168 | Fabric | #C8282E | — |
| `MET_Collection_RideSledRed_FabricCream` | 282 | Fabric | #EDE3CF | — |
| `MET_Collection_RideSledRed_PlaidRed` | 340 | Fabric | #9E2B2B | — |

Pièces nommées pour le code :
- **Habillage** de `MET_Glisse_Luge_A` (attribut `OverlayOf`) : boîte `_Anchor` symétrique = boîte de la luge (X ± 0,71, Y ± 2,25, Z 0 à 1,66 studs Blender), donc `PivotTo(luge:GetPivot())` puis soudure ; repères de la luge inchangés (`Seat`, `Runner_*`, `Rope`, `Trail`).
- Signature Rare : **plaid écossais rouge** (`PlaidRed`) posé sur l'assise par **lancer de rayons** sur la luge (il épouse les lattes), **pans** qui tombent sur les flancs, **rayures crème** (`FabricCream`) ; **nœud de ruban rouge** (`Fabric`) au sommet du dossier.
- **Patins rouges** : recoloration de la pièce `_Iron` de la luge par le code (proposition dans la section « Recoloration ») : aucun maillage de patins en plus.

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `OverlayOf` = "MET_Glisse_Luge_A", `CollectionId` = "RideSledRed", `Rarity` = "Rare", `SlotType` = "Ride".

## `MET_Collection_GadgetShovel`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **502** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **0,80 × 3,19 × 0,25 studs** (0,22 × 0,89 × 0,07 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetShovel_FabricCream` | 144 | Fabric | #EDE3CF | — |
| `MET_Collection_GadgetShovel_Iron` | 60 | Metal | #2A2D33 | — |
| `MET_Collection_GadgetShovel_Steel` | 108 | Metal | #8E959C | — |
| `MET_Collection_GadgetShovel_WoodLight` | 126 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Collection_GadgetShovel_WoolRed` | 64 | Fabric | #B3262E | — |

Pièces nommées pour le code :
- Pelle à igloo de 3,2 studs : **manche de bois clair** (`WoodLight`, texture déjà envoyée) à **poignée en D**, douille et rivets de **fer** (`Iron`), **pelle d'acier creusée** (`Steel`).
- Signature Rare : **manchon de laine rouge tricotée** (`WoolRed`) à 3 rayures crème (`FabricCream`) sur le manche.
- Repères : `Grip` (manchon, main droite, regard vers l'avant), `Grip_2` (poignée en D, main gauche), `Blade` (pelle : le petit mur de neige décoratif de 30 s apparaît devant, code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 2,00 ; 0,03) | LookVector (0 ; 0 ; -1) |
| `Grip_2` | (0,00 ; 3,00 ; 0,03) | LookVector (0 ; 0 ; -1) |
| `Blade` | (0,00 ; 0,30 ; -0,07) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `HoldPose` = "TwoHands", `CollectionId` = "GadgetShovel", `Rarity` = "Rare", `SlotType` = "Instant".

## `MET_Collection_GadgetThermos`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **492** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **0,60 × 1,43 × 0,46 studs** (0,17 × 0,40 × 0,13 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_GadgetThermos_FabricCream` | 192 | Fabric | #EDE3CF | — |
| `MET_Collection_GadgetThermos_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_Collection_GadgetThermos_Red` | 72 | SmoothPlastic | #C8282E | — |
| `MET_Collection_GadgetThermos_Steel` | 120 | Metal | #8E959C | — |
| `MET_Collection_GadgetThermos_WoolNavy` | 24 | Fabric | #2B3A55 | — |

Pièces nommées pour le code :
- Thermos tenu de 1,4 stud (le thermos de l'arbre `MET_Tree_TeaThermos` en version de poche) : corps d'**acier** (`Steel`), **bouchon-gobelet rouge** (`Red`), anse et anneau de **fer** (`Iron`).
- Signature Rare : **chaussette tricotée bleu nuit** (`WoolNavy`) à 2 rayures et 6 losanges crème (`FabricCream`). On boit : vapeur au repère `Steam` (code), aucun effet de jeu.
- Repère `Grip` (milieu du corps, regard vers l'avant) = main droite.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (-0,07 ; 0,55 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Steam` | (-0,07 ; 1,45 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "GadgetThermos", `Rarity` = "Rare", `SlotType` = "Instant".

## `MET_Collection_PalMarmotBeanie`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **340** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **1,11 × 1,33 × 2,69 studs** (0,31 × 0,37 × 0,75 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PalMarmotBeanie_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Collection_PalMarmotBeanie_FabricCream` | 136 | Fabric | #EDE3CF | — |
| `MET_Collection_PalMarmotBeanie_WoolRed` | 196 | Fabric | #B3262E | — |

Pièces nommées pour le code :
- **Accessoire** de `MET_Companion_Marmot` (attribut `AccessoryOf`) : boîte `_Anchor` symétrique autour de l'origine de la marmotte (X ± 0,56, Y ± 1,34, Z 0 à 1,33 studs Blender) : à la pose de repos, `PivotTo` sur le pivot de la marmotte tombe juste ; le code le soude ensuite à l'os `Head` (attribut `AttachBone`, `RigidConstraint` sur le repère `HatPoint`). Posé sur le haut de la tête mesuré par **lancer de rayons** sur le FBX de la marmotte.
- Signature Rare : **bonnet de laine rouge tricotée** (`WoolRed`) à revers et rayure crème, **pompon crème** (`FabricCream`) ; la marmotte garde son écharpe peinte.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `HatPoint` | (0,00 ; 0,91 ; -0,75) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `AccessoryOf` = "MET_Companion_Marmot", `AttachBone` = "Head", `CollectionId` = "PalMarmotBeanie", `Rarity` = "Rare", `SlotType` = "Companion".

## `MET_Collection_PotionSpeed`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **588** (budget 800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **0,52 × 1,63 × 0,42 studs** (0,15 × 0,46 × 0,12 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PotionSpeed_EnamelBlue` | 120 | SmoothPlastic | #2F5D8C | — |
| `MET_Collection_PotionSpeed_Fabric` | 240 | Fabric | #C8282E | — |
| `MET_Collection_PotionSpeed_FabricCream` | 72 | Fabric | #EDE3CF | — |
| `MET_Collection_PotionSpeed_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_Collection_PotionSpeed_Steel` | 72 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Thermos de vitesse de 1,55 stud, **même forme que le thermos** (kit, DEC-084) en plus élancé : **émail bleu** (`EnamelBlue`), bouchon d'acier (`Steel`), anse de fer (`Iron`).
- Signature Rare : **ruban rouge noué au col** (`Fabric`), bague crème (`FabricCream`). Objet consommable (+10 % hors course, 10 min) : la carte et la tenue au moment de boire (`Grip`, vapeur à `Steam`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (-0,07 ; 0,60 ; 0,02) | LookVector (0 ; 0 ; -1) |
| `Steam` | (-0,07 ; 1,65 ; 0,02) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "PotionSpeed", `Rarity` = "Rare", `SlotType` = "Consumable".

## `MET_Collection_PotionLuckCocoa`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **356** (budget 600) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **0,78 × 0,89 × 0,60 studs** (0,22 × 0,25 × 0,17 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Collection_PotionLuckCocoa_Cocoa` | 44 | SmoothPlastic | #5C3A24 | — |
| `MET_Collection_PotionLuckCocoa_Red` | 212 | SmoothPlastic | #C8282E | — |
| `MET_Collection_PotionLuckCocoa_White` | 80 | SmoothPlastic | #F2F2EE | — |
| `MET_Collection_PotionLuckCocoa_WoodLight` | 20 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Grande tasse de 0,9 stud : **tasse rouge** (`Red`) et son anse, **chocolat** (`Cocoa`), **chantilly en rosace** et **3 guimauves** (`White`), **bâton de cannelle** (`WoodLight`).
- Signature Commun : couleurs de la palette, rien qui brille. Objet consommable (+25 % de variantes, 10 min) : la carte et la tenue au moment de boire (`Grip` à l'anse, vapeur à `Steam`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,32 ; 0,30 ; -0,01) | LookVector (0 ; 0 ; -1) |
| `Steam` | (-0,10 ; 0,80 ; -0,01) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HoldAttach` = "RightGripAttachment", `CollectionId` = "PotionLuckCocoa", `Rarity` = "Common", `SlotType` = "Consumable".

## Synthèse (mesurée sur les FBX relus)

| Modèle | Id | Rareté | Emplacement | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Prestige proposé (S/D/L/P/M/Son) |
|---|---|---|---|---|---|---|---|
| `MET_Collection_SignCarvedWood` | `SignCarvedWood` | Rare | `SkinSigns` | 2,95 × 7,73 × 1,14 | 936 / 1200 | 5 (+ `_Anchor`) | 2/3/0/0/0/0 = 5 |
| `MET_Collection_RideSledRed` | `RideSledRed` | Rare | `Ride` | 1,42 × 1,66 × 4,50 | 798 / 900 | 3 (+ `_Anchor`) | 1/2/0/1/0/0 = 4 |
| `MET_Collection_GadgetShovel` | `GadgetShovel` | Rare | `Instant` | 0,80 × 3,19 × 0,25 | 502 / 800 | 5 | 1/3/0/0/0/1 = 5 |
| `MET_Collection_GadgetThermos` | `GadgetThermos` | Rare | `Instant` | 0,60 × 1,43 × 0,46 | 492 / 800 | 5 | 1/2/0/1/0/1 = 5 |
| `MET_Collection_PalMarmotBeanie` | `PalMarmotBeanie` | Rare | `Companion` | 1,11 × 1,33 × 2,69 | 340 / 400 | 2 (+ `_Anchor`) | 2/2/0/0/0/0 = 4 |
| `MET_Collection_PotionSpeed` | `PotionSpeed` | Rare | `Consumable` | 0,52 × 1,63 × 0,42 | 588 / 800 | 5 | 1/2/0/1/0/1 = 5 |
| `MET_Collection_PotionLuckCocoa` | `PotionLuckCocoa` | Common | `Consumable` | 0,78 × 0,89 × 0,60 | 356 / 600 | 4 | 1/1/0/1/0/0 = 3 |

Total : **4012 triangles** pour 7 FBX.

Paliers (§55.2) : Commun 1 à 3, Rare 4 à 6 (D ≥ 2, M = 0). Notes proposées par l'Art (P et Son supposent les effets et sons proposés : rien n'est codé).

## Clés et matières

Clés du lot (couleur et matière posées par la finition, table `EXTRA`) :

| Clé | Couleur | Matière | Usage |
|---|---|---|---|
| `WoolRed` | #B3262E | Fabric | laine rouge tricotee (reprise) : manchon de la pelle |
| `PlaidRed` | #9E2B2B | Fabric | plaid ecossais rouge (reprise du lot Epique) : couverture de la luge |
| `Cocoa` | #5C3A24 | SmoothPlastic | chocolat chaud (reprise du thermos de l'arbre) |
| `EnamelBlue` | #2F5D8C | SmoothPlastic | email bleu du thermos de vitesse |
| `PaintRed` | #A8262C | Wood | rouge peint (reprise du lot M4) : patins de la luge (proposition) |

Clés de la palette reprises : `WoodDark`, `WoodLight` (textures déjà envoyées), `Snow`, `Fir`, `Fabric` (ruban rouge), `FabricCream`, `WoolNavy`, `Steel`, `Iron`, `Red`, `White`.

## Recoloration de la luge (proposition)

Quand l'habillage est porté, le code recolore la pièce `_Iron` de `MET_Glisse_Luge_A` (les patins). **Proposition** de l'Art (fichier du **Lead**) :

| Pièce de `MET_Glisse_Luge_A` | Couleur | Matière |
|---|---|---|
| `_Iron` | #A8262C | Metal |

## Usages

Usages proposés (rien n'est codé) :

| Objet | Pose et repères | Effet ou son proposé |
|---|---|---|
| `SignCarvedWood` | soudé sur chacun des 4 panneaux de piste | — |
| `RideSledRed` | soudé sur la luge, patins recolorés | traînée de neige de la luge inchangée (P = 1) |
| `GadgetShovel` | `Grip` main droite, `Grip_2` main gauche | « pelletée » de neige, petit mur 30 s devant `Blade` |
| `GadgetThermos` | `Grip` main droite | vapeur à `Steam`, gorgée |
| `PalMarmotBeanie` | `HatPoint` sur l'os `Head` | — |
| `PotionSpeed` | `Grip` main droite, au moment de boire | vapeur à `Steam` |
| `PotionLuckCocoa` | `Grip` à l'anse, au moment de boire | vapeur à `Steam` |

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Collection`) :
   - `FinishImport { name = "MET_Collection_SignCarvedWood", folder = "Collection", x = 2.95, y = 7.73, z = 1.14, parts = 6 }`
   - `FinishImport { name = "MET_Collection_RideSledRed", folder = "Collection", x = 1.42, y = 1.66, z = 4.5, parts = 4 }`
   - `FinishImport { name = "MET_Collection_GadgetShovel", folder = "Collection", x = 0.8, y = 3.19, z = 0.25, parts = 5 }`
   - `FinishImport { name = "MET_Collection_GadgetThermos", folder = "Collection", x = 0.6, y = 1.43, z = 0.46, parts = 5 }`
   - `FinishImport { name = "MET_Collection_PalMarmotBeanie", folder = "Collection", x = 1.11, y = 1.33, z = 2.69, parts = 3 }`
   - `FinishImport { name = "MET_Collection_PotionSpeed", folder = "Collection", x = 0.52, y = 1.63, z = 0.42, parts = 5 }`
   - `FinishImport { name = "MET_Collection_PotionLuckCocoa", folder = "Collection", x = 0.78, y = 0.89, z = 0.6, parts = 4 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_collection_lotM5_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `WoolRed`, `PlaidRed`, `Cocoa`, `EnamelBlue`, `PaintRed` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; aucune capture Studio (qualité haute et basse, éclairage Realistic, à faire à l'import, DEC-025). Statut : **exécuté localement** (généré, exporté, FBX relus, planches et cartes rendues dans Blender). Aucun envoi Open Cloud.
- **Autocollants** (`StickerPeak`, `StickerGroomer`, `StickerCocoa`, `StickerHeart`, Communs) : ce sont des **images** (Decal sur le badge ou le sac), pas des maillages : il faut 4 images à dessiner et à envoyer (accord du créateur). Pas faits dans ce lot.
- **Panneaux de piste** : l'habillage est calé sur le gabarit commun des 4 panneaux (`MET_Sign_Piste_Green` mesuré) ; il couvre aussi le cadre de fer forgé `PisteSignIron` si les deux sont portés : un seul habillage à la fois (code).
- **Luge à patins rouges** : patins rouges seulement si le code recolore `_Iron` (proposition) ; le plaid est posé sur l'assise mesurée, l'avatar assis le recouvre en partie.
- **Bonnet de la marmotte** : posé sur le haut de la tête mesuré à la pose de repos ; il suit la tête seulement si le code le soude à l'os `Head`.
- **Consommables** (`PotionSpeed`, `PotionLuckCocoa`) : modèles pour la carte et la tenue au moment de boire (proposition) ; leur effet est du code.
- **Cartes** : rendus Blender (Eevee, fond transparent, 512 × 512), pas des captures Studio. Aucune image n'est envoyée.
