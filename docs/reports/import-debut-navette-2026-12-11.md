# Import — Navette du nouveau début (3 tailles), quai et voie — 2026-12-11

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : nouveau début (DEC-137), navette de la planche **224** en 3 tailles (plan précis §5.2, type `ShuttleSize` : `Minibus` dès le niveau 0, `Coach` au niveau 4, `RackTrain` au niveau 9), quai et bout de voie (plan précis §2 : quai 40 × 6 m, x de 0 à 40, z de −120 à −114 ; voie x de −10 à 60, z ≈ −118).

**Réutilisation** (DEC-084) : les 3 caisses sont celles de `MET_Tree_Minibus`, `MET_Tree_Coach` et `MET_Village_Train_Loco`, **repeintes** dans la livrée 224 (crème, bas rouge, filet et montagnes dorés ; aucun texte, aucune marque, DEC-050). Les originaux restent tels quels (autres usages). Planches : `navette_planche.png` (planche 224 au-dessus, rendu dessous, avatar de 5 studs), `quai_sheet.png` (quai, voie, train à quai, heurtoir ; vue de 3/4 et de dessus ; 2 avatars aux sorties N1 et N4).

## Fichiers

- Script : `tools/blender/model_debut_navette.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_navette.py -- . [--no-render]`
- Source : `assets/blender/debut_place/debut_navette.blend`
- Export : `assets/models/debut_place/navette_minibus.fbx` (107 Ko) → `MET_Debut_Shuttle_Minibus`
- Export : `assets/models/debut_place/navette_car.fbx` (110 Ko) → `MET_Debut_Shuttle_Coach`
- Export : `assets/models/debut_place/navette_train.fbx` (103 Ko) → `MET_Debut_Shuttle_RackTrain`
- Export : `assets/models/debut_place/quai.fbx` (48 Ko) → `MET_Place_ShuttleQuay_A`
- Export : `assets/models/debut_place/voie_7m.fbx` (39 Ko) → `MET_Place_RackTrack_7`
- Export : `assets/models/debut_place/heurtoir.fbx` (37 Ko) → `MET_Place_RackTrack_End`
- Image de contrôle : `assets/models/debut_place/navette_planche.png`
- Image de contrôle : `assets/models/debut_place/quai_sheet.png`
- Finition Studio : `tools/blender/finish_debut_navette_studio.luau` (généré, non exécuté)

## `MET_Debut_Shuttle_Minibus`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2476** (budget 3000) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **8,62 × 10,93 × 19,04 studs** (2,41 × 3,06 × 5,33 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Debut_Shuttle_Minibus_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Debut_Shuttle_Minibus_Cream` | 448 | SmoothPlastic | #E6DCC3 | — |
| `MET_Debut_Shuttle_Minibus_GlassDark` | 144 | Glass | #2B3A4F | — |
| `MET_Debut_Shuttle_Minibus_Iron` | 964 | Metal | #2A2D33 | — |
| `MET_Debut_Shuttle_Minibus_Light` | 88 | Neon | #FFB65C | — |
| `MET_Debut_Shuttle_Minibus_Red` | 280 | SmoothPlastic | #C8282E | — |
| `MET_Debut_Shuttle_Minibus_Rubber` | 208 | Rubber | #1C1C1E | — |
| `MET_Debut_Shuttle_Minibus_Steel` | 168 | Metal | #8E959C | — |
| `MET_Debut_Shuttle_Minibus_Timber` | 88 | Wood | #4A3020 | — |
| `MET_Debut_Shuttle_Minibus_Yellow` | 80 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Caisse de `MET_Tree_Minibus` (galerie, bagages, skis) **repeinte** : crème (`_Cream`), bas rouge (`_Red`), filet et montagnes dorés (`_Yellow`).
- Demi-longueur hors pare-chocs : **9,50 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,10 ; 0,00 ; -2,40) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-2,00 ; 3,80 ; -9,30) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (2,00 ; 3,80 ; -9,30) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-2,20 ; 1,25 ; 9,55) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 9.5.

## `MET_Debut_Shuttle_Coach`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2780** (budget 4000) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **10,22 × 13,70 × 40,00 studs** (2,86 × 3,84 × 11,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Debut_Shuttle_Coach_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Debut_Shuttle_Coach_Cream` | 464 | SmoothPlastic | #E6DCC3 | — |
| `MET_Debut_Shuttle_Coach_GlassDark` | 240 | Glass | #2B3A4F | — |
| `MET_Debut_Shuttle_Coach_Iron` | 996 | Metal | #2A2D33 | — |
| `MET_Debut_Shuttle_Coach_Light` | 88 | Neon | #FFB65C | — |
| `MET_Debut_Shuttle_Coach_PisteBlue` | 96 | SmoothPlastic | #2F6FD6 | — |
| `MET_Debut_Shuttle_Coach_Red` | 192 | SmoothPlastic | #C8282E | — |
| `MET_Debut_Shuttle_Coach_Rubber` | 312 | Rubber | #1C1C1E | — |
| `MET_Debut_Shuttle_Coach_Steel` | 216 | Metal | #8E959C | — |
| `MET_Debut_Shuttle_Coach_Yellow` | 168 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Caisse de `MET_Tree_Coach` **repeinte** : crème, bas et bandeau de pavillon rouges, filet et montagnes dorés, 2 porte-skis sur le flanc gauche (−X, sans porte) comme la planche 224.
- Demi-longueur hors pare-chocs : **20,00 studs** (attribut `HalfLength`) ; avant = LookVector (−Z Roblox).
- `Door_1` : point au sol à 1,5 stud de la porte des voyageurs (côté droit, +X), tourné vers l'extérieur : les skieurs descendent là (~10 visibles, DEC-073).
- `Lights_FL` / `Lights_FR` : phares (SpotLight ≤ 20 studs si le code les allume) ; `Exhaust` : fumée froide au démarrage.
- Collision : une seule Part `Hull` (boîte de la caisse) pour le véhicule garé ; le code peut la désactiver pendant le trajet (PivotTo côté client, comme le petit train). Roues fixes (non séparées).
- Autocar à 3 essieux (essieu suiveur), soutes à bagages entre les essieux (joints `_Iron`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Door_1` | (5,90 ; 0,00 ; -17,95) | LookVector (1 ; 0 ; 0) |
| `Lights_FL` | (-3,40 ; 2,80 ; -19,80) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (3,40 ; 2,80 ; -19,80) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-3,00 ; 1,35 ; 20,05) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 20.

## `MET_Debut_Shuttle_RackTrain`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2840** (budget 3500) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **10,70 × 15,40 × 19,20 studs** (3,00 × 4,31 × 5,38 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Debut_Shuttle_RackTrain_Cream` | 612 | SmoothPlastic | #E6DCC3 | — |
| `MET_Debut_Shuttle_RackTrain_Glass` | 240 | SmoothPlastic | #FFB65C | — |
| `MET_Debut_Shuttle_RackTrain_Iron` | 1016 | Metal | #2A2D33 | — |
| `MET_Debut_Shuttle_RackTrain_Light` | 120 | Neon | #FFB65C | — |
| `MET_Debut_Shuttle_RackTrain_Red` | 44 | SmoothPlastic | #C8282E | — |
| `MET_Debut_Shuttle_RackTrain_Snow` | 108 | Snow | #F4F7FB | — |
| `MET_Debut_Shuttle_RackTrain_Steel` | 572 | Metal | #8E959C | — |
| `MET_Debut_Shuttle_RackTrain_White` | 80 | SmoothPlastic | #F2F2EE | — |
| `MET_Debut_Shuttle_RackTrain_Yellow` | 48 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Caisse de `MET_Village_Train_Loco` (pantographe, chasse-neige, 2 cabines) **repeinte** comme la planche 224 : bas rouge, haut crème, toit gris, montagnes dorées ; pignon de crémaillère sous la caisse. Roues sur z = 0 : poser le train à `RailTop` du troncon de voie.
- Demi-longueur hors tampons : **9,60 studs** (attribut `HalfLength`) ; écartement **4,00 studs** entre axes des rails (attribut `Gauge`).
- `_Light` : 3 feux à chaque bout (Neon) ; `Lights_1` à `Lights_3` = bout avant (+LookVector), `Lights_4` à `Lights_6` = bout arrière. Pour un phare : une SpotLight sur `Lights_1` (≤ 16 studs).
- `_Glass` : vitres chaudes #FFB65C (cabines et compartiment éclairés).
- Aucune collision (train animé côté client : il ne doit pas pousser les joueurs).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_5` | (-3,00 ; 4,90 ; 8,80) | LookVector (0 ; 0 ; 1) |
| `Lights_6` | (3,00 ; 4,90 ; 8,80) | LookVector (0 ; 0 ; 1) |
| `Lights_4` | (0,00 ; 11,75 ; 8,80) | LookVector (0 ; 0 ; 1) |
| `Lights_2` | (-3,00 ; 4,90 ; -8,80) | LookVector (0 ; 0 ; -1) |
| `Lights_3` | (3,00 ; 4,90 ; -8,80) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (0,00 ; 11,75 ; -8,80) | LookVector (0 ; 0 ; -1) |
| `Coupler_Front` | (0,00 ; 3,05 ; -9,60) | LookVector (0 ; 0 ; -1) |
| `Coupler_Rear` | (0,00 ; 3,05 ; 9,60) | LookVector (0 ; 0 ; 1) |
| `Door_1` | (6,00 ; 0,00 ; -4,90) | LookVector (1 ; 0 ; 0) |
| `Door_2` | (-6,00 ; 0,00 ; -4,90) | LookVector (-1 ; 0 ; 0) |
| `Door_3` | (6,00 ; 0,00 ; 4,90) | LookVector (1 ; 0 ; 0) |
| `Door_4` | (-6,00 ; 0,00 ; 4,90) | LookVector (-1 ; 0 ; 0) |
| `Pinion` | (0,00 ; 0,50 ; 0,00) | — |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 9.6, `Gauge` = 4.

## `MET_Place_ShuttleQuay_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **629** (budget 1200) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **100,00 × 3,37 × 15,00 studs** (28,00 × 0,94 × 4,20 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_ShuttleQuay_A_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_Place_ShuttleQuay_A_Iron` | 224 | Metal | #2A2D33 | — |
| `MET_Place_ShuttleQuay_A_Snow` | 309 | Snow | #F4F7FB | — |
| `MET_Place_ShuttleQuay_A_SnowShade` | 12 | Snow | #C9D6EA | — |
| `MET_Place_ShuttleQuay_A_Stone` | 28 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Place_ShuttleQuay_A_Yellow` | 12 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Quai de **100 × 15 studs (40 × 6 m)** : trottoir pavé de 2,2 m (`_Stone`, dessus à 0,55 stud) côté arche, bordure (`_Concrete`), chaussée damée (`_SnowShade`) côté voie ; bande d'attente jaune (sans texte) ; 8 bornes de fer.
- Repères : `Stop` (axe de la voie à z = −118,2 m, regard +X), `DropOff` (descente, x = 24 m, vers l'allée N1), `PickUp` (montée, x = 16 m, au bout de N4), `Exit_N1`, `Exit_N4`, `Shelter` (abri, x = 8 m), `Lamp_1` à `_4` (lampadaires `MET_KitStreet_Lamp_Alpine` existants).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Stop` | (0,00 ; 0,00 ; -3,00) | LookVector (1 ; 0 ; 0) |
| `DropOff` | (10,00 ; 0,55 ; 4,50) | LookVector (0 ; 0 ; 1) |
| `PickUp` | (-10,00 ; 0,55 ; 4,50) | LookVector (0 ; 0 ; -1) |
| `Exit_N1` | (10,00 ; 0,55 ; 7,50) | LookVector (0 ; 0 ; 1) |
| `Exit_N4` | (-10,00 ; 0,55 ; 7,50) | LookVector (0 ; 0 ; -1) |
| `Shelter` | (-30,00 ; 0,55 ; 5,00) | LookVector (0 ; 0 ; -1) |
| `Lamp_1` | (-40,00 ; 0,55 ; 6,50) | LookVector (0 ; 0 ; -1) |
| `Lamp_2` | (-20,00 ; 0,55 ; 6,50) | LookVector (0 ; 0 ; -1) |
| `Lamp_3` | (20,00 ; 0,55 ; 6,50) | LookVector (0 ; 0 ; -1) |
| `Lamp_4` | (40,00 ; 0,55 ; 6,50) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Sidewalk) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `SidewalkTop` = 0.6.

## `MET_Place_RackTrack_7`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **528** (budget 1000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **10,00 × 0,85 × 25,00 studs** (2,80 × 0,24 × 7,00 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_RackTrack_7_Iron` | 60 | Metal | #2A2D33 | — |
| `MET_Place_RackTrack_7_Rock` | 28 | Rock | #7A7D84 | — |
| `MET_Place_RackTrack_7_Snow` | 56 | Snow | #F4F7FB | — |
| `MET_Place_RackTrack_7_Steel` | 264 | Metal | #8E959C | — |
| `MET_Place_RackTrack_7_WoodDark` | 120 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Tronçon droit de **25,00 studs (7 m)** ; rails à **4,00 studs** entre axes (écartement du petit train) ; dessus des rails à **0,85 stud** (attribut `RailTop`) ; crémaillère centrale à dents.
- 10 tronçons bout à bout de x = −10 à 60 m (z = −118), tournés de 90° (axe le long de X Roblox) ; même maillage répété (un seul envoi).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Joint_Front` | (0,00 ; 0,85 ; -12,50) | LookVector (0 ; 0 ; -1) |
| `Joint_Rear` | (0,00 ; 0,85 ; 12,50) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Ballast) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `RailTop` = 0.85, `Gauge` = 4, `Length` = 25.

## `MET_Place_RackTrack_End`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **316** (budget 600) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **8,40 × 5,80 × 6,67 studs** (2,35 × 1,62 × 1,87 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_RackTrack_End_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Place_RackTrack_End_Iron` | 100 | Metal | #2A2D33 | — |
| `MET_Place_RackTrack_End_Red` | 88 | SmoothPlastic | #C8282E | — |
| `MET_Place_RackTrack_End_Snow` | 64 | Snow | #F4F7FB | — |
| `MET_Place_RackTrack_End_Steel` | 56 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Heurtoir au bout de la voie (x = 60 m), tampons vers la voie (+Y Blender = −Z Roblox au cran 0 : à tourner face au train) ; feu rouge au repère `Lamp` (Neon fixe, pas de lumière).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lamp` | (0,00 ; 5,45 ; -0,30) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Stop) ; aucune MeshPart ne collisionne.

## Pose (plan précis, mètres × 2,5 = studs)

- `MET_Place_ShuttleQuay_A` : centre (20 ; −117), cran 0 (bord de la voie vers −Z) : remplit exactement 40 × 6 m.
- `MET_Place_RackTrack_7` × 10 : centres x = −6,5 ; 0,5 ; 7,5 … 56,5 m, z = −118,2 (repère `Stop` du quai), tournés de 90° (axe le long de X). La voie passe **sur la chaussée du quai** (z −116,2 à −120) : la montrer seulement à partir du niveau 9 (avec le train), sinon les bus roulent sur les rails (à trancher par le Lead).
- `MET_Place_RackTrack_End` : x = 60 m, z = −118,2, tampons tournés vers −X (vers le train).
- `MET_Place_ShuttleShelter_A` (lot place) : au repère `Shelter` du quai (x = 8 m), façade vers la voie.
- Train : pivot à `RailTop` (0,85 stud) au-dessus du sol, axe de la voie (la caisse déborde de 0,25 m au-delà de z = −120, côté vallée) ; bus : axe `Stop` (z = −118,2), porte côté +X Blender = côté droit, vers le trottoir si le véhicule roule vers −X Roblox (à régler par le Lead).

## Monde vivant (DEC-103)

- Arrivée toutes les 45 s (affichage) : approche en PivotTo côté client, arrêt doux, phares (`Lights_*`), fumée froide (`Exhaust`) pour les bus ; feu haut allumé et petit nuage de neige au chasse-neige pour le train.
- Skieurs qui descendent aux `Door_*` puis marchent vers `DropOff` ; « réduire les mouvements » : la navette apparaît à l'arrêt sans trajet.

## Budget

- Triangles mesurés ci-dessus (FBX relus) ; aucune nouvelle texture (pierre et bois déjà envoyés, peintures en couleurs unies).
- Collisions : bus `Hull` (désactivable en trajet), train aucune (animé côté client), quai `Sidewalk`, voie `Ballast`, heurtoir `Stop`.

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Shuttle`) :
   - `FinishImport { name = "MET_Debut_Shuttle_Minibus", folder = "Shuttle", x = 8.62, y = 10.93, z = 19.04, parts = 10 }`
   - `FinishImport { name = "MET_Debut_Shuttle_Coach", folder = "Shuttle", x = 10.22, y = 13.7, z = 40, parts = 10 }`
   - `FinishImport { name = "MET_Debut_Shuttle_RackTrain", folder = "Shuttle", x = 10.7, y = 15.4, z = 19.2, parts = 9 }`
   - `FinishImport { name = "MET_Place_ShuttleQuay_A", folder = "Place", x = 100, y = 3.37, z = 15, parts = 6 }`
   - `FinishImport { name = "MET_Place_RackTrack_7", folder = "Place", x = 10, y = 0.85, z = 25, parts = 5 }`
   - `FinishImport { name = "MET_Place_RackTrack_End", folder = "Place", x = 8.4, y = 5.8, z = 6.67, parts = 5 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_navette_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `CarBlue`, `Screen`, `Chalk`, `Brass`, `Fire` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ni envoyé ; aucune capture Studio (à faire à l'import, après le « oui » du créateur).
- Le petit train garde la forme compacte du train du village (1 voiture motrice, 5,3 m) : la planche 224 montre une automotrice un peu plus longue ; skis latéraux non posés sur le train.
- Les bus ont des chaînes sur la planche 224 : non modélisées (roues simples).
- Occlusion ambiante non cuite ; neige en matière Snow (pas de texture).

## Résultat de l'import (Studio Director, 2026-12-11 vers 05:50 heure de Paris, accord du créateur : « c'est parfait comme ça »)

Statut : **importé dans Studio** (MET_Sandbox, version du place 552). Pas encore vérifié en jeu (le code du nouveau début est derrière `Features.NewStart = false`).

Envoi Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX ; tous **Approved**. Insertion par `InsertService:LoadAsset` dans `MET_ImportStaging` (vide après), `FinishImport` (± 2 %), puis finition : le corps des scripts `finish_*_studio.luau` étant identique, il est rangé une fois dans `ServerStorage.DevTools.FinishKit` et appelé avec la table SPECS du lot (Selection non utilisée).

| Modèle | Asset ID | Taille après FinishImport | MeshParts | Finition |
|---|---|---|---|---|
| `MET_Debut_Shuttle_Minibus` → Shuttle | 112179690612973 | 8,62 × 10,93 × 19,04 | 10 / 10 | 1 collision, 4 repères |
| `MET_Debut_Shuttle_Coach` → Shuttle | 115887082857508 | 10,22 × 13,70 × 40,00 | 10 / 10 | 1 collision, 4 repères |
| `MET_Debut_Shuttle_RackTrain` → Shuttle | 125856190713105 | 10,70 × 15,40 × 19,20 | 9 / 9 | 0 collision, 13 repères |
| `MET_Place_ShuttleQuay_A` → Place | 117259354812152 | 100,00 × 3,37 × 15,00 | 6 / 6 | 1 SA, 1 collision, 10 repères |
| `MET_Place_RackTrack_7` → Place | 132018799616785 | 10,00 × 0,85 × 25,00 | 5 / 5 | 1 SA, 1 collision, 2 repères |
| `MET_Place_RackTrack_End` → Place | 83446679077357 | 8,40 × 5,80 × 6,67 | 5 / 5 | 1 collision, 1 repère |

Dossier créé : `ReplicatedStorage.MET_Assets.Shuttle`. Capture : `import-debut-studio-navettes-2026-12-11.jpg`.
