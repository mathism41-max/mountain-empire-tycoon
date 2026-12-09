# Import — Arbre de compétences v2, lot 2 (objets visibles) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande du Studio Director (2026-12-09) : arbre v2, **objets visibles lot 2** = les 29 emplacements de `src/shared/Config/SkillVisuals.luau` restés en forme provisoire (`asset = nil`). Sens de chaque compétence : `docs/design/ARBRE_COMPETENCES_XP.md` §2.3. Même méthode, mêmes conventions et même format que le lot 1 (`docs/reports/import-arbre-lot1-2026-12-09.md`).

**Conventions communes** (identiques au lot 1) :
- **Pivot = centre de la boîte englobante, au sol** (2 micro-tétraèdres `_Anchor` invisibles) ; repères justes après `FinishImport`.
- **Avant = −Z Roblox (LookVector)** = +Y Blender. Une MeshPart par matière et par groupe (`<Modèle>_<Groupe>_<Clé>`) ; aucune MeshPart ne collisionne (Parts invisibles du dossier `Colliders`) ; repères = Attachments sous la Part invisible `Markers`.
- Aucun texte, aucun chiffre, aucune marque (DEC-050) : enseignes, plaques de casiers, factures, plans et carnet sont **vierges** (mots et numéros en SurfaceGui si le jeu en veut).
- Bois naturels, une seule couleur vive par objet (§20) ; véhicule en couleur (vert sapin). **Aucune lumière** (PointLight / SpotLight) : seulement des pièces Neon (`_Light`, `_Screen`, `_Fire`) que le client règle (décision QA M2 du lot 1).
- Fumée, vapeur, notes de musique, étincelles : **repères pour des particules du code** (`Smoke_*`, `Steam_*`, `Notes`, `Shine_*`, `Coins_1`), aucun maillage d'effet.
- Personnages : **aucun nouveau PNJ modélisé** ; les PNJ du lot P9 déjà importés suffisent avec un accessoire (tableau ci-dessous).
- Réutilisation (DEC-084) : caisse, palette, tasse, pupitre, casque et roue/cabine de véhicule sont des fonctions communes du script ; le pupitre est le même pour le tampon et le carnet d'Émile.

Statut honnête : **généré + exporté + FBX relu dans Blender** (exécuté localement). Rien n'est importé, rien n'est vérifié en jeu.

## Fichiers

- Script : `tools/blender/model_tree_lot2.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_tree_lot2.py -- . [--no-render]`
- Source : `assets/blender/tree/lot2.blend`
- Export : `assets/models/tree/cash_register.fbx` (55 Ko) → `MET_Tree_CashRegister`
- Export : `assets/models/tree/tea_thermos.fbx` (56 Ko) → `MET_Tree_TeaThermos`
- Export : `assets/models/tree/pass_display.fbx` (40 Ko) → `MET_Tree_PassDisplay`
- Export : `assets/models/tree/painted_poles.fbx` (60 Ko) → `MET_Tree_PaintedPoles`
- Export : `assets/models/tree/loudspeaker.fbx` (49 Ko) → `MET_Tree_Loudspeaker`
- Export : `assets/models/tree/oil_drum.fbx` (51 Ko) → `MET_Tree_OilDrum`
- Export : `assets/models/tree/queue_shelter.fbx` (67 Ko) → `MET_Tree_QueueShelter`
- Export : `assets/models/tree/lift_motor.fbx` (62 Ko) → `MET_Tree_LiftMotor`
- Export : `assets/models/tree/service_platform.fbx` (51 Ko) → `MET_Tree_ServicePlatform`
- Export : `assets/models/tree/emile_plans.fbx` (55 Ko) → `MET_Tree_EmilePlans`
- Export : `assets/models/tree/control_desk.fbx` (63 Ko) → `MET_Tree_ControlDesk`
- Export : `assets/models/tree/red_cushions.fbx` (45 Ko) → `MET_Tree_RedCushions`
- Export : `assets/models/tree/parts_crates.fbx` (55 Ko) → `MET_Tree_PartsCrates`
- Export : `assets/models/tree/stove_chimney.fbx` (51 Ko) → `MET_Tree_StoveChimney`
- Export : `assets/models/tree/cocoa_table.fbx` (52 Ko) → `MET_Tree_CocoaTable`
- Export : `assets/models/tree/crepe_stand.fbx` (87 Ko) → `MET_Tree_CrepeStand`
- Export : `assets/models/tree/lockers.fbx` (49 Ko) → `MET_Tree_Lockers`
- Export : `assets/models/tree/photo_tripod.fbx` (58 Ko) → `MET_Tree_PhotoTripod`
- Export : `assets/models/tree/delivery_truck.fbx` (100 Ko) → `MET_Tree_DeliveryTruck`
- Export : `assets/models/tree/helmet_shelf.fbx` (65 Ko) → `MET_Tree_HelmetShelf`
- Export : `assets/models/tree/stamp_desk.fbx` (47 Ko) → `MET_Tree_StampDesk`
- Export : `assets/models/tree/emile_notebook.fbx` (52 Ko) → `MET_Tree_EmileNotebook`
- Export : `assets/models/tree/waiter_tray.fbx` (40 Ko) → `MET_Tree_WaiterTray`
- Export : `assets/models/tree/packed_snow.fbx` (25 Ko) → `MET_Tree_PackedSnow`
- Export : `assets/models/tree/groom_tracks.fbx` (25 Ko) → `MET_Tree_GroomTracks`
- Export : `assets/models/tree/moguls.fbx` (35 Ko) → `MET_Tree_Moguls`
- Export : `assets/models/tree/engine_heater.fbx` (44 Ko) → `MET_Tree_EngineHeater`
- Export : `assets/models/tree/groomer_winch.fbx` (46 Ko) → `MET_Tree_GroomerWinch`
- Image de contrôle : `assets/models/tree/lot2_sheet.png`
- Finition Studio : `tools/blender/finish_tree_lot2_studio.luau` (généré, non exécuté)

## `MET_Tree_CashRegister`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **552** (budget 800) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **3,50 × 5,10 × 2,70 studs** (0,98 × 1,43 × 0,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_CashRegister_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_CashRegister_Brass` | 108 | Metal | #B08D57 | — |
| `MET_Tree_CashRegister_Coins_Brass` | 100 | Metal | #B08D57 | — |
| `MET_Tree_CashRegister_Drawer_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_CashRegister_Iron` | 44 | Metal | #2A2D33 | — |
| `MET_Tree_CashRegister_Paper` | 12 | SmoothPlastic | #EDE3CF | — |
| `MET_Tree_CashRegister_Timber` | 56 | Wood | #4A3020 | — |
| `MET_Tree_CashRegister_White` | 120 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_CashRegister_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Caisse enregistreuse ancienne (laiton, touches blanches, manivelle) sur un meuble de bois ; afficheur vierge.
- Tiroir : groupe `Drawer` (`_Drawer_WoodLight`), dessiné **ouvert** ; le code peut le rentrer de 0,9 stud le long du LookVector de `DrawerSlide` puis le ressortir (« la caisse s'ouvre plus vite »).
- Pièces : groupe `Coins` (`_Coins_Brass`) ; pour les faire briller, le code passe la pièce en Neon un instant ou pose des étincelles (ParticleEmitter) sur `Coins_1`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Coins_1` | (0,00 ; 3,75 ; -1,08) | LookVector (0 ; 1 ; 0) |
| `DrawerSlide` | (0,00 ; 3,45 ; -0,80) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Stand) ; aucune MeshPart ne collisionne.

## `MET_Tree_TeaThermos`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **572** (budget 600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **2,00 × 4,98 × 2,00 studs** (0,56 × 1,39 × 0,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_TeaThermos_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_TeaThermos_Cocoa` | 40 | SmoothPlastic | #5C3A24 | — |
| `MET_Tree_TeaThermos_Iron` | 36 | Metal | #2A2D33 | — |
| `MET_Tree_TeaThermos_Red` | 84 | SmoothPlastic | #C8282E | — |
| `MET_Tree_TeaThermos_Steel` | 172 | Metal | #8E959C | — |
| `MET_Tree_TeaThermos_Timber` | 36 | Wood | #4A3020 | — |
| `MET_Tree_TeaThermos_White` | 124 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_TeaThermos_WoodLight` | 72 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Thermos à pompe rouge (la couleur vive de l'objet) sur un guéridon de bois, pile de tasses et 2 tasses pleines.
- `Steam_1` (bec du thermos), `Steam_2`, `Steam_3` (tasses) : vapeur légère du code (ParticleEmitter, « thermos fumant »).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Steam_1` | (-0,25 ; 4,60 ; -0,50) | LookVector (0 ; 1 ; 0) |
| `Steam_2` | (0,45 ; 3,46 ; -0,40) | LookVector (0 ; 1 ; 0) |
| `Steam_3` | (-0,15 ; 3,46 ; -0,60) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Table) ; aucune MeshPart ne collisionne.

## `MET_Tree_PassDisplay`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **312** (budget 500) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **2,20 × 5,40 × 1,40 studs** (0,62 × 1,51 × 0,39 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_PassDisplay_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_PassDisplay_Sign_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_PassDisplay_Timber` | 92 | Wood | #4A3020 | — |
| `MET_Tree_PassDisplay_White` | 144 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_PassDisplay_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_PassDisplay_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Présentoir de forfaits : 12 cartes blanches **vierges** sur 3 gradins inclinés de 15° vers l'arrière ; petit fronton vierge `_Sign_WoodLight` (texte éventuel en SurfaceGui). À poser au pied du comptoir, face aux clients.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Display` | (0,00 ; 4,13 ; -0,19) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Display) ; aucune MeshPart ne collisionne.

## `MET_Tree_PaintedPoles`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **584** (budget 600) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **3,60 × 8,58 × 2,18 studs** (1,01 × 2,40 × 0,61 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_PaintedPoles_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_PaintedPoles_Concrete` | 88 | Concrete | #9A9A96 | — |
| `MET_Tree_PaintedPoles_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_Tree_PaintedPoles_Poles_Cream` | 108 | SmoothPlastic | #E6DCC3 | — |
| `MET_Tree_PaintedPoles_Poles_Red` | 60 | SmoothPlastic | #C8282E | — |
| `MET_Tree_PaintedPoles_Red` | 36 | SmoothPlastic | #C8282E | — |
| `MET_Tree_PaintedPoles_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Tree_PaintedPoles_Steel` | 84 | Metal | #8E959C | — |
| `MET_Tree_PaintedPoles_Timber` | 60 | Wood | #4A3020 | — |
| `MET_Tree_PaintedPoles_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Râtelier de 3 perches de téléski **repeintes** (tige rouge station, rondelle crème, ressort d'acier), pot de peinture et pinceau au pied. Groupe `Poles` (`_Poles_Red`, `_Poles_Cream`) si le code veut les faire briller.
- Les perches de la ligne elle-même sont celles du code (couleur à recaler sur `_Poles_Red` #C8282E si souhaité).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Shine_1` | (0,00 ; 4,00 ; 0,00) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Rack) ; aucune MeshPart ne collisionne.

## `MET_Tree_Loudspeaker`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **408** (budget 500) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,24 × 9,18 × 3,38 studs** (1,19 × 2,57 × 0,95 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_Loudspeaker_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_Loudspeaker_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_Tree_Loudspeaker_Iron` | 200 | Metal | #2A2D33 | — |
| `MET_Tree_Loudspeaker_Rubber` | 12 | Rubber | #1C1C1E | — |
| `MET_Tree_Loudspeaker_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Tree_Loudspeaker_Steel` | 88 | Metal | #8E959C | — |
| `MET_Tree_Loudspeaker_Timber` | 12 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Haut-parleur à deux pavillons d'acier (ouverts à ±30° vers l'avant, 15° vers le bas) sur un poteau de bois, boîtier et câble. Pas de note modélisée : `Notes` = départ des notes de musique (ParticleEmitter ou BillboardGui du code), `Sound_1` = Sound de la musique du départ.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Notes` | (0,00 ; 9,80 ; -0,60) | LookVector (0 ; 1 ; 0) |
| `Sound_1` | (0,00 ; 7,80 ; -0,50) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Post) ; aucune MeshPart ne collisionne.

## `MET_Tree_OilDrum`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **420** (budget 700) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **3,60 × 4,03 × 3,20 studs** (1,01 × 1,13 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_OilDrum_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_OilDrum_Brass` | 12 | Metal | #B08D57 | — |
| `MET_Tree_OilDrum_FabricCream` | 12 | Fabric | #EDE3CF | — |
| `MET_Tree_OilDrum_Iron` | 120 | Metal | #2A2D33 | — |
| `MET_Tree_OilDrum_Red` | 52 | SmoothPlastic | #C8282E | — |
| `MET_Tree_OilDrum_Steel` | 120 | Metal | #8E959C | — |
| `MET_Tree_OilDrum_Timber` | 36 | Wood | #4A3020 | — |
| `MET_Tree_OilDrum_WoodLight` | 60 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Fût d'huile rouge cerclé de fer sur une palette, entonnoir, burette à long bec, pompe à graisse et chiffon. `Shine_1` : éclat éventuel (« les poulies brillent » reste un effet du code sur les poulies de la gare).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Shine_1` | (-0,35 ; 3,65 ; 0,20) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Drum) ; aucune MeshPart ne collisionne.

## `MET_Tree_QueueShelter`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **786** (budget 1200) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **14,99 × 13,32 × 10,60 studs** (4,20 × 3,73 × 2,97 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_QueueShelter_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_QueueShelter_Iron` | 90 | Metal | #2A2D33 | — |
| `MET_Tree_QueueShelter_Light` | 12 | Neon | #FFB65C | — |
| `MET_Tree_QueueShelter_Roof` | 88 | Slate | #3B3F46 | — |
| `MET_Tree_QueueShelter_Snow` | 116 | Snow | #F4F7FB | — |
| `MET_Tree_QueueShelter_SnowShade` | 96 | Snow | #C9D6EA | — |
| `MET_Tree_QueueShelter_Stone` | 176 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Tree_QueueShelter_Timber` | 168 | Wood | #4A3020 | — |
| `MET_Tree_QueueShelter_WoodDark` | 8 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_QueueShelter_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Abri ouvert au-dessus de la file : 4 poteaux sur dés de pierre, passage libre de **11,80 studs** entre poteaux (X) et **7,20 studs** sous les jambes de force ; toit à deux pans enneigé (faîtage le long de la file, axe Z Roblox), sommet à 13,32 studs. La file passe **le long de Z** (avant-arrière du modèle).
- `_Light` : lanterne sous le faîtage (Neon, allumée la nuit par le code) ; `Light_1` = ampoule.
- Collisions : les 4 poteaux et une dalle `Roof` au-dessus des têtes (aucune gêne pour la file).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (0,00 ; 8,15 ; 0,00) | — |

Collisions : dossier `Colliders`, 5 Parts invisibles (Post1, Post2, Post3, Post4, Roof) ; aucune MeshPart ne collisionne.

## `MET_Tree_LiftMotor`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **620** (budget 800) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **5,90 × 2,97 × 4,13 studs** (1,65 × 0,83 × 1,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_LiftMotor_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_LiftMotor_Brass` | 12 | Metal | #B08D57 | — |
| `MET_Tree_LiftMotor_Iron` | 188 | Metal | #2A2D33 | — |
| `MET_Tree_LiftMotor_PaintGreen` | 108 | SmoothPlastic | #3C6B4E | — |
| `MET_Tree_LiftMotor_Red` | 44 | SmoothPlastic | #C8282E | — |
| `MET_Tree_LiftMotor_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_LiftMotor_Steel` | 76 | Metal | #8E959C | — |
| `MET_Tree_LiftMotor_Timber` | 24 | Wood | #4A3020 | — |
| `MET_Tree_LiftMotor_Wheel_Iron` | 68 | Metal | #2A2D33 | — |
| `MET_Tree_LiftMotor_Wheel_Steel` | 52 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Moteur électrique peint vert sapin (`_PaintGreen`), ailettes, réducteur, plaque de laiton vierge, sur un berceau de fer et des traverses ; caisse à outils rouge et clé plate au sol.
- Volant : groupe `Wheel` (`_Wheel_Steel`, `_Wheel_Iron`) à faire tourner autour du LookVector de `WheelAxis` ; `Sound` : son du moteur (plus aigu, DEC-074).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sound` | (-0,90 ; 1,85 ; 0,00) | — |
| `WheelAxis` | (2,20 ; 1,85 ; 0,00) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Motor) ; aucune MeshPart ne collisionne.

## `MET_Tree_ServicePlatform`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **608** (budget 900) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **5,13 × 9,40 × 7,60 studs** (1,44 × 2,63 × 2,13 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_ServicePlatform_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_ServicePlatform_Red` | 44 | SmoothPlastic | #C8282E | — |
| `MET_Tree_ServicePlatform_Rope` | 12 | Fabric | #9C8560 | — |
| `MET_Tree_ServicePlatform_Rubber` | 36 | Rubber | #1C1C1E | — |
| `MET_Tree_ServicePlatform_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_ServicePlatform_Timber` | 276 | Wood | #4A3020 | — |
| `MET_Tree_ServicePlatform_WoodLight` | 192 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Plateforme de maintenance (échafaudage de bois, plancher à 6,90 studs, garde-corps sur 3 côtés, échelle à l'arrière), sac à outils rouge, longe de corde, touret de câble au pied.
- **Le technicien = PNJ existant `Characters/MET_NPC_Expert_A`** (veste coque, casque à visière, sac à dos), skis et bâtons masqués, pivot posé sur le repère `Stand` (au plancher, regard vers la ligne = LookVector). Aucun nouveau personnage modélisé.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Stand` | (0,00 ; 6,90 ; -0,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 4 Parts invisibles (Tower, RailF, RailL, RailR) ; aucune MeshPart ne collisionne.

## `MET_Tree_EmilePlans`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **588** (budget 700) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **4,90 × 7,20 × 1,80 studs** (1,37 × 2,02 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_EmilePlans_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_EmilePlans_Paper` | 36 | SmoothPlastic | #EDE3CF | — |
| `MET_Tree_EmilePlans_Pencil` | 288 | SmoothPlastic | #4A4F57 | — |
| `MET_Tree_EmilePlans_Red` | 36 | SmoothPlastic | #C8282E | — |
| `MET_Tree_EmilePlans_Snow` | 8 | Snow | #F4F7FB | — |
| `MET_Tree_EmilePlans_Timber` | 160 | Wood | #4A3020 | — |
| `MET_Tree_EmilePlans_WoodDark` | 8 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_EmilePlans_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Panneau d'affichage sur pieds, 3 plans d'Émile punaisés (papier crème `_Paper`, traits de crayon `_Pencil` : pylône en A, siège, poulie), petit toit enneigé. Aucun texte ni chiffre ; `Board` = centre du panneau (face avant).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Board` | (0,00 ; 3,65 ; -0,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Board) ; aucune MeshPart ne collisionne.

## `MET_Tree_ControlDesk`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **392** (budget 600) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **2,50 × 5,41 × 1,90 studs** (0,70 × 1,51 × 0,53 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_ControlDesk_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_ControlDesk_Iron` | 80 | Metal | #2A2D33 | — |
| `MET_Tree_ControlDesk_PisteGreen` | 28 | SmoothPlastic | #2FA84F | — |
| `MET_Tree_ControlDesk_Red` | 28 | SmoothPlastic | #C8282E | — |
| `MET_Tree_ControlDesk_Screen_Screen` | 12 | Neon | #8FD3F5 | — |
| `MET_Tree_ControlDesk_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Tree_ControlDesk_Steel` | 44 | Metal | #8E959C | — |
| `MET_Tree_ControlDesk_Timber` | 36 | Wood | #4A3020 | — |
| `MET_Tree_ControlDesk_White` | 56 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_ControlDesk_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_ControlDesk_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pupitre de commande du téléski (meuble de bois, console d'acier inclinée, coup-de-poing rouge, bouton vert, manette), écran `_Screen_Screen` (Neon bleu clair, comme les bornes du lot 1) sous un auvent de bois enneigé. `Screen_1` : centre de l'écran (SurfaceGui facultative).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Screen_1` | (0,00 ; 4,10 ; 0,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Desk) ; aucune MeshPart ne collisionne.

## `MET_Tree_RedCushions`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **428** (budget 600) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **4,12 × 2,96 × 3,20 studs** (1,15 × 0,83 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_RedCushions_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_RedCushions_Cushion_Fabric` | 264 | Fabric | #C8282E | — |
| `MET_Tree_RedCushions_Fabric` | 44 | Fabric | #C8282E | — |
| `MET_Tree_RedCushions_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_RedCushions_Timber` | 60 | Wood | #4A3020 | — |
| `MET_Tree_RedCushions_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Banc de bois et pile de coussins de siège rouges (`_Cushion_Fabric`, matière Fabric) ; un coussin posé contre le banc. Le groupe `Cushion` peut servir de modèle de coussin si le code en pose aussi sur les sièges du télésiège (un coussin = 1,5 × 1,35 × 0,34 studs, assise de 2 studs par place).

Collisions : dossier `Colliders`, 1 Parts invisibles (Bench) ; aucune MeshPart ne collisionne.

## `MET_Tree_PartsCrates`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **728** (budget 800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,72 × 2,76 × 3,40 studs** (1,32 × 0,77 × 0,95 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_PartsCrates_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_PartsCrates_Iron` | 92 | Metal | #2A2D33 | — |
| `MET_Tree_PartsCrates_Rubber` | 52 | Rubber | #1C1C1E | — |
| `MET_Tree_PartsCrates_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_PartsCrates_Steel` | 140 | Metal | #8E959C | — |
| `MET_Tree_PartsCrates_Timber` | 252 | Wood | #4A3020 | — |
| `MET_Tree_PartsCrates_WoodLight` | 144 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Palette de caisses de pièces : 2 caisses fermées empilées, 1 caisse ouverte avec 2 engrenages d'acier, une poulie à garniture de caoutchouc appuyée devant. Caisse et palette = fonctions communes du lot (DEC-084).

Collisions : dossier `Colliders`, 1 Parts invisibles (Crates) ; aucune MeshPart ne collisionne.

## `MET_Tree_StoveChimney`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **424** (budget 700) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **5,42 × 13,04 × 2,10 studs** (1,52 × 3,65 × 0,59 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_StoveChimney_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_StoveChimney_Bark` | 60 | Wood | #4A3222 | — |
| `MET_Tree_StoveChimney_Fire_Fire` | 12 | Neon | #FF8A3A | — |
| `MET_Tree_StoveChimney_Iron` | 218 | Metal | #2A2D33 | — |
| `MET_Tree_StoveChimney_Snow` | 58 | Snow | #F4F7FB | — |
| `MET_Tree_StoveChimney_Steel` | 12 | Metal | #8E959C | — |
| `MET_Tree_StoveChimney_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Tree_StoveChimney_Timber` | 12 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Poêle de fonte sur dalle de pierre (porte et braises `_Fire_Fire` en Neon orange), conduit de fer de 12 studs tenu par un poteau, chapeau enneigé, 3 bûches. À poser contre la gare du bas : le conduit dépasse le toit du téléski (7,6 studs).
- `Smoke_1` : sortie de la fumée (ParticleEmitter du code, vers le haut) ; `Fire_1` : lueur des braises.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (0,30 ; 13,00 ; 0,15) | LookVector (0 ; 1 ; 0) |
| `Fire_1` | (0,00 ; 1,60 ; -0,75) | — |

Collisions : dossier `Colliders`, 2 Parts invisibles (Stove, Pipe) ; aucune MeshPart ne collisionne.

## `MET_Tree_CocoaTable`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **482** (budget 700) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **2,70 × 3,98 × 2,70 studs** (0,76 × 1,11 × 0,76 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_CocoaTable_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_CocoaTable_Cocoa` | 80 | SmoothPlastic | #5C3A24 | — |
| `MET_Tree_CocoaTable_Iron` | 72 | Metal | #2A2D33 | — |
| `MET_Tree_CocoaTable_Red` | 80 | SmoothPlastic | #C8282E | — |
| `MET_Tree_CocoaTable_Steel` | 40 | Metal | #8E959C | — |
| `MET_Tree_CocoaTable_White` | 80 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_CocoaTable_WoodDark` | 44 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_CocoaTable_WoodLight` | 78 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Mange-debout en tonneau cerclé de fer, 4 tasses de chocolat (blanc et rouge), pot à lait. `Steam_1` à `Steam_3` : vapeur au-dessus des tasses (ParticleEmitter du code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Steam_1` | (-0,55 ; 3,76 ; -0,35) | LookVector (0 ; 1 ; 0) |
| `Steam_2` | (0,45 ; 3,76 ; -0,50) | LookVector (0 ; 1 ; 0) |
| `Steam_3` | (0,50 ; 3,76 ; 0,45) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Table) ; aucune MeshPart ne collisionne.

## `MET_Tree_CrepeStand`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1024** (budget 1200) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **6,00 × 9,05 × 3,58 studs** (1,68 × 2,53 × 1,00 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_CrepeStand_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_CrepeStand_Brass` | 104 | Metal | #B08D57 | — |
| `MET_Tree_CrepeStand_Cream` | 36 | SmoothPlastic | #E6DCC3 | — |
| `MET_Tree_CrepeStand_Crepe` | 80 | SmoothPlastic | #D9A55B | — |
| `MET_Tree_CrepeStand_Fabric` | 72 | Fabric | #C8282E | — |
| `MET_Tree_CrepeStand_FabricCream` | 72 | Fabric | #EDE3CF | — |
| `MET_Tree_CrepeStand_Iron` | 208 | Metal | #2A2D33 | — |
| `MET_Tree_CrepeStand_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_CrepeStand_Snow` | 88 | Snow | #F4F7FB | — |
| `MET_Tree_CrepeStand_Timber` | 120 | Wood | #4A3020 | — |
| `MET_Tree_CrepeStand_White` | 80 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_CrepeStand_Wine` | 56 | SmoothPlastic | #5A1A26 | — |
| `MET_Tree_CrepeStand_WoodDark` | 12 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_CrepeStand_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Comptoir à crêpes d'après la planche 106 (formes du comptoir et des crêpières, palier 2 à 3) : 2 crêpières aux plaques de laiton, une crêpe en cuisson, crêpes pliées, bol de pâte, pots de confiture ; auvent rayé rouge et crème (`_Fabric`, `_FabricCream`), neige dessus.
- Enseigne vierge `_Sign_WoodLight` au-dessus de l'auvent : « Crêpes » posé par le jeu en SurfaceGui (DEC-050, aucun drapeau ni texte de la planche).
- `Steam_1`, `Steam_2` : fumée des crêpières ; `Server` : place du crêpier (PNJ facultatif), derrière le comptoir.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Steam_1` | (-1,60 ; 3,90 ; -0,07) | LookVector (0 ; 1 ; 0) |
| `Steam_2` | (-0,10 ; 3,90 ; -0,07) | LookVector (0 ; 1 ; 0) |
| `Server` | (0,00 ; 0,00 ; 2,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Counter, Back) ; aucune MeshPart ne collisionne.

## `MET_Tree_Lockers`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **476** (budget 700) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **5,90 × 6,93 × 2,55 studs** (1,65 × 1,94 × 0,71 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_Lockers_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_Lockers_Iron` | 108 | Metal | #2A2D33 | — |
| `MET_Tree_Lockers_PaintBlue` | 108 | Wood | #2F6FD6 | — |
| `MET_Tree_Lockers_Plates_White` | 108 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_Lockers_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Tree_Lockers_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_Lockers_Timber` | 36 | Wood | #4A3020 | — |
| `MET_Tree_Lockers_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Bloc de 9 casiers de bois, portes **repeintes** en bleu (`_PaintBlue`, bois peint, clé du village), poignées de fer, petit toit enneigé.
- Plaques de numéro **vierges** : groupe `Plates` (`_Plates_White`) ; les numéros viennent du jeu (DEC-050) : une petite Part + SurfaceGui ou une BillboardGui sur chaque repère `Number_1` à `Number_9` (de gauche à droite, de haut en bas, face avant).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Number_1` | (-1,75 ; 5,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_2` | (0,00 ; 5,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_3` | (1,75 ; 5,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_4` | (-1,75 ; 3,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_5` | (0,00 ; 3,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_6` | (1,75 ; 3,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_7` | (-1,75 ; 1,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_8` | (0,00 ; 1,92 ; -0,96) | LookVector (0 ; 0 ; -1) |
| `Number_9` | (1,75 ; 1,92 ; -0,96) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Lockers) ; aucune MeshPart ne collisionne.

## `MET_Tree_PhotoTripod`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **374** (budget 600) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **2,54 × 6,55 × 2,80 studs** (0,71 × 1,83 × 0,78 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_PhotoTripod_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_PhotoTripod_Flash_Light` | 12 | Neon | #FFB65C | — |
| `MET_Tree_PhotoTripod_GlassDark` | 36 | Glass | #2B3A4F | — |
| `MET_Tree_PhotoTripod_Iron` | 112 | Metal | #2A2D33 | — |
| `MET_Tree_PhotoTripod_Leather` | 12 | Leather | #3B2A20 | — |
| `MET_Tree_PhotoTripod_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_PhotoTripod_Steel` | 36 | Metal | #8E959C | — |
| `MET_Tree_PhotoTripod_Timber` | 50 | Wood | #4A3020 | — |
| `MET_Tree_PhotoTripod_WoodLight` | 56 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_PhotoTripod_WoolCharcoal` | 12 | Fabric | #3A3A40 | — |

Pièces nommées pour le code :
- Chambre photographique ancienne (corps de bois, soufflet de cuir, objectif, voile noir) sur trépied de bois ; flash à réflecteur : groupe `Flash` (`_Flash_Light`, Neon) que le code fait clignoter (Material SmoothPlastic entre deux éclairs) ; `Flash_1` = ampoule, `Lens_1` = objectif (LookVector vers le sujet).
- **Le photographe = PNJ existant `Characters/MET_NPC_Tourist_A`** (bonnet, écharpe ; skis et bâtons masqués), pivot sur `Stand` (derrière l'appareil, regard vers l'avant).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Stand` | (0,00 ; 0,00 ; 1,70) | LookVector (0 ; 0 ; -1) |
| `Flash_1` | (0,34 ; 6,10 ; -0,15) | LookVector (0 ; 0 ; -1) |
| `Lens_1` | (0,00 ; 4,85 ; -1,30) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Tripod) ; aucune MeshPart ne collisionne.

## `MET_Tree_DeliveryTruck`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1922** (budget 2000) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **7,92 × 7,40 × 17,24 studs** (2,22 × 2,07 × 4,83 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_DeliveryTruck_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_DeliveryTruck_Crepe` | 122 | SmoothPlastic | #D9A55B | — |
| `MET_Tree_DeliveryTruck_GlassDark` | 48 | Glass | #2B3A4F | — |
| `MET_Tree_DeliveryTruck_Iron` | 544 | Metal | #2A2D33 | — |
| `MET_Tree_DeliveryTruck_Light` | 88 | Neon | #FFB65C | — |
| `MET_Tree_DeliveryTruck_PaintGreen` | 144 | SmoothPlastic | #3C6B4E | — |
| `MET_Tree_DeliveryTruck_Red` | 24 | SmoothPlastic | #C8282E | — |
| `MET_Tree_DeliveryTruck_Rubber` | 176 | Rubber | #1C1C1E | — |
| `MET_Tree_DeliveryTruck_Steel` | 312 | Metal | #8E959C | — |
| `MET_Tree_DeliveryTruck_Timber` | 324 | Wood | #4A3020 | — |
| `MET_Tree_DeliveryTruck_White` | 12 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_DeliveryTruck_WoodLight` | 120 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Petit camion plateau des fournisseurs de la vallée : cabine vert sapin (`_PaintGreen`), ridelles de bois, 3 caisses, 3 bidons de lait, meules de fromage (`_Crepe`). Forme générique inventée, plaque vierge, aucune marque. Demi-longueur **8,60 studs** (attribut `HalfLength`).
- `Lights_FL` / `Lights_FR` : phares ; `Exhaust` : échappement ; `Unload` : point au sol derrière le plateau, tourné vers le camion (livreur facultatif). Collision : une Part `Hull`. Roues fixes.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Lights_FL` | (-2,35 ; 3,40 ; -8,45) | LookVector (0 ; 0 ; -1) |
| `Lights_FR` | (2,35 ; 3,40 ; -8,45) | LookVector (0 ; 0 ; -1) |
| `Exhaust` | (-2,50 ; 1,20 ; -2,35) | LookVector (0 ; 0 ; 1) |
| `Unload` | (0,00 ; 0,00 ; 10,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Hull) ; aucune MeshPart ne collisionne.
Attributs posés sur le Model : `HalfLength` = 8.6.

## `MET_Tree_HelmetShelf`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **692** (budget 900) |
| MeshParts | 10 |
| Size dans Studio (X × Y × Z) | **6,30 × 6,33 × 2,00 studs** (1,76 × 1,77 × 0,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_HelmetShelf_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_HelmetShelf_Iron` | 48 | Metal | #2A2D33 | — |
| `MET_Tree_HelmetShelf_Lens` | 96 | SmoothPlastic | #2E3F66 | — |
| `MET_Tree_HelmetShelf_Red` | 184 | SmoothPlastic | #C8282E | — |
| `MET_Tree_HelmetShelf_Rubber` | 44 | Rubber | #1C1C1E | — |
| `MET_Tree_HelmetShelf_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Tree_HelmetShelf_Timber` | 24 | Wood | #4A3020 | — |
| `MET_Tree_HelmetShelf_White` | 184 | SmoothPlastic | #F2F2EE | — |
| `MET_Tree_HelmetShelf_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Tree_HelmetShelf_WoodLight` | 36 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Étagère de bois à 3 niveaux : 8 casques alignés (blancs et rouges, écran de masque `_Lens`), bâtons et bac de gants en bas, petit toit enneigé. À poser contre la location, face aux clients.

Collisions : dossier `Colliders`, 1 Parts invisibles (Shelf) ; aucune MeshPart ne collisionne.

## `MET_Tree_StampDesk`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **264** (budget 600) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **2,60 × 4,11 × 1,83 studs** (0,73 × 1,15 × 0,51 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_StampDesk_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_StampDesk_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Tree_StampDesk_Paper` | 36 | SmoothPlastic | #EDE3CF | — |
| `MET_Tree_StampDesk_Red` | 24 | SmoothPlastic | #C8282E | — |
| `MET_Tree_StampDesk_Stamp_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_Tree_StampDesk_Stamp_WoodLight` | 68 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Tree_StampDesk_Timber` | 60 | Wood | #4A3020 | — |
| `MET_Tree_StampDesk_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Pupitre de bois (fonction commune avec le carnet d'Émile, DEC-084), pile de factures `_Paper`, marque de tampon rouge **vierge** (« Remise » en SurfaceGui si souhaité, repère `Invoice`), tampon encreur.
- Tampon : groupe `Stamp` (`_Stamp_Iron`, `_Stamp_WoodLight`) ; geste « tamponner » = translation le long du LookVector de `StampPivot` (normale du pupitre) vers la facture, puis retour.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `StampPivot` | (0,75 ; 3,35 ; -0,29) | LookVector (0 ; 1 ; -0) |
| `Invoice` | (-0,30 ; 3,53 ; -0,08) | LookVector (0 ; 1 ; -0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Desk) ; aucune MeshPart ne collisionne.

## `MET_Tree_EmileNotebook`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **390** (budget 700) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **3,29 × 4,16 × 1,83 studs** (0,92 × 1,16 × 0,51 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_EmileNotebook_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_EmileNotebook_Iron` | 78 | Metal | #2A2D33 | — |
| `MET_Tree_EmileNotebook_Leather` | 36 | Leather | #3B2A20 | — |
| `MET_Tree_EmileNotebook_Light` | 12 | Neon | #FFB65C | — |
| `MET_Tree_EmileNotebook_Paper` | 24 | SmoothPlastic | #EDE3CF | — |
| `MET_Tree_EmileNotebook_Pencil` | 108 | SmoothPlastic | #4A4F57 | — |
| `MET_Tree_EmileNotebook_Timber` | 60 | Wood | #4A3020 | — |
| `MET_Tree_EmileNotebook_WoodLight` | 64 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Le carnet d'Émile ouvert (couverture de cuir, pages crème, lignes et croquis au crayon, sans texte lisible) sur le même pupitre que le tampon (DEC-084), crayon de bois, petite lanterne (`_Light`, Neon).
- `Notebook` : centre des pages (normale du pupitre) pour une SurfaceGui facultative (recette du jour).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Notebook` | (0,00 ; 3,55 ; -0,03) | LookVector (0 ; 1 ; -0) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Desk) ; aucune MeshPart ne collisionne.

## `MET_Tree_WaiterTray`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **296** (budget 400) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **1,60 × 0,49 × 1,60 studs** (0,45 × 0,14 × 0,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_WaiterTray_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_WaiterTray_Cocoa` | 60 | SmoothPlastic | #5C3A24 | — |
| `MET_Tree_WaiterTray_Crepe` | 12 | SmoothPlastic | #D9A55B | — |
| `MET_Tree_WaiterTray_Red` | 40 | SmoothPlastic | #C8282E | — |
| `MET_Tree_WaiterTray_Steel` | 60 | Metal | #8E959C | — |
| `MET_Tree_WaiterTray_White` | 116 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Plateau rond d'acier : 2 chocolats, 1 thé rouge, une assiette de crêpe. Pivot = **dessous du plateau** (`Grip`).
- **Le serveur = PNJ existant** (`Characters/MET_NPC_Tourist_A` recoloré, skis et bâtons masqués) ; le plateau est soudé devant lui à ≈ 3,3 studs du sol, `Grip` au niveau des mains. Les visiteurs n'ont pas de bras séparés : plateau « tenu » au niveau de la taille, lisible de loin, pas en gros plan (voir les limites).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Grip` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Steam_1` | (-0,35 ; 0,51 ; -0,25) | LookVector (0 ; 1 ; 0) |
| `Steam_2` | (0,25 ; 0,51 ; -0,35) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Tree_PackedSnow`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **140** (budget 200) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **10,08 × 0,09 × 14,84 studs** (2,82 × 0,03 × 4,16 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_PackedSnow_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_PackedSnow_Ice` | 80 | Ice | #B4D7EC | — |
| `MET_Tree_PackedSnow_SnowPack` | 52 | Snow | #EEF3FA | — |

Pièces nommées pour le code :
- Plaque de neige damée (`_SnowPack`, 0,06 stud d'épaisseur) et 4 reflets de glace dans le sens de la pente (`_Ice`, transparence 0,35 posée par la finition) : « la piste brille un peu plus ». Aucune collision.
- **Pose sur la pente** : la plaque est plate ; le code l'aligne sur la normale du relief (Raycast vers le bas, `CFrame.fromMatrix` avec l'avant vers l'aval) et la remonte de 0,05 stud, sinon elle s'enfonce ou flotte sur une pente de 20 %.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Shine_1` | (0,00 ; 0,10 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Tree_GroomTracks`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **156** (budget 300) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **10,00 × 0,32 × 16,00 studs** (2,80 × 0,09 × 4,48 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_GroomTracks_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_GroomTracks_Snow` | 136 | Snow | #F4F7FB | — |
| `MET_Tree_GroomTracks_SnowShade` | 12 | Snow | #C9D6EA | — |

Pièces nommées pour le code :
- Bande de neige fraîchement damée, 10 × 16 studs : 2 passages de fraise à 8 côtes chacun le long de la pente (avant = aval), bourrelet central ; fond `_SnowShade` pour le contraste. Aucune collision.
- Même pose que la neige tassée : alignée sur la normale du relief par le code. Peut être répétée bout à bout le long de la piste (le matin seulement, le code la cache ensuite).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_Tree_Moguls`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **548** (budget 700) |
| MeshParts | 2 |
| Size dans Studio (X × Y × Z) | **13,09 × 1,10 × 13,40 studs** (3,67 × 0,31 × 3,75 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_Moguls_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_Moguls_Snow` | 540 | Snow | #F4F7FB | — |

Pièces nommées pour le code :
- Champ de 9 bosses de neige en quinconce (≈ 1,1 stud de haut), 3 rangées le long de la pente. Collision : une dalle basse `Moguls` (0,6 stud) pour ne pas traverser ; à retirer si les skieurs du code doivent passer à travers.
- Pose sur la pente comme la neige tassée (normale du relief).

Collisions : dossier `Colliders`, 1 Parts invisibles (Moguls) ; aucune MeshPart ne collisionne.

## `MET_Tree_EngineHeater`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **412** (budget 700) |
| MeshParts | 6 |
| Size dans Studio (X × Y × Z) | **3,13 × 5,78 × 6,00 studs** (0,88 × 1,62 × 1,68 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_EngineHeater_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_EngineHeater_Iron` | 216 | Metal | #2A2D33 | — |
| `MET_Tree_EngineHeater_Red` | 56 | SmoothPlastic | #C8282E | — |
| `MET_Tree_EngineHeater_Rubber` | 36 | Rubber | #1C1C1E | — |
| `MET_Tree_EngineHeater_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_EngineHeater_Steel` | 56 | Metal | #8E959C | — |

Pièces nommées pour le code :
- Préchauffeur diesel de la dameuse (« dameuse chauffée ») : caisson d'acier sur patins, persiennes, boîtier de commande rouge, pot d'échappement avec clapet et pare-chaleur, gaine d'air chaud (`_Rubber`) vers l'avant, jerrycan rouge.
- `Smoke_1` : fumée de l'échappement (ParticleEmitter du code) ; `Hose_1` : bout de la gaine. À poser à côté du garage, gaine tournée vers la dameuse garée.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Smoke_1` | (0,60 ; 5,75 ; 0,80) | LookVector (0 ; 1 ; 0) |
| `Hose_1` | (-0,50 ; 0,60 ; -3,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Heater, Stack) ; aucune MeshPart ne collisionne.

## `MET_Tree_GroomerWinch`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **400** (budget 800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **4,13 × 4,29 × 5,70 studs** (1,16 × 1,20 × 1,60 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Tree_GroomerWinch_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Tree_GroomerWinch_Drum_Iron` | 132 | Metal | #2A2D33 | — |
| `MET_Tree_GroomerWinch_Drum_Steel` | 44 | Metal | #8E959C | — |
| `MET_Tree_GroomerWinch_Iron` | 88 | Metal | #2A2D33 | — |
| `MET_Tree_GroomerWinch_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_Tree_GroomerWinch_Steel` | 52 | Metal | #8E959C | — |
| `MET_Tree_GroomerWinch_Yellow` | 36 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Treuil de dameuse de rechange sur châssis de fer : flasques jaunes (`_Yellow`, la couleur vive), tambour enroulé de câble d'acier, moteur hydraulique, potence à galet, câble et crochet. Aucune marque.
- Tambour : groupe `Drum` à faire tourner autour du LookVector de `DrumAxis` (le câble s'enroule) ; `Hook` : crochet. Pour « un treuil sur la dameuse », le même modèle peut être soudé sur l'arrière de la dameuse (taille dans la fiche).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `DrumAxis` | (0,00 ; 2,20 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Hook` | (0,00 ; 0,60 ; -2,60) | — |

Collisions : dossier `Colliders`, 1 Parts invisibles (Winch) ; aucune MeshPart ne collisionne.

## Emplacements → modèles (29 emplacements de SkillVisuals.luau)

| Emplacement (`MET_Skill_…`) | Modèle à poser (`Tree/…`) | PNJ proposé (`Characters/…`) | Forme provisoire (m, X × Z) | Emprise du modèle (m, X × Z) | Hauteur (m) |
|---|---|---|---|---|---|
| `ACC04_CaissePieces` | `MET_Tree_CashRegister` | — | Crate 1,0 × 1,0 | 0,98 × 0,76 | 1,43 |
| `ACC05_ThermosThe` | `MET_Tree_TeaThermos` | — | Post 0,5 × 0,5 | 0,56 × 0,56 | 1,39 |
| `ACC06_Saisonnier` | — (PNJ seul) | `MET_NPC_Tourist_A` | Person 0,6 × 0,4 | — | — |
| `ACC08_PresentoirForfaits` | `MET_Tree_PassDisplay` | — | Crate 1,0 × 1,0 | 0,62 × 0,39 | 1,51 |
| `REM01_PerchesRepeintes` | `MET_Tree_PaintedPoles` | — | Post 0,5 × 0,5 | 1,01 × 0,61 | 2,40 |
| `REM02_HautParleur` | `MET_Tree_Loudspeaker` | — | Post 0,5 × 0,5 | 1,19 × 0,95 | 2,57 |
| `REM04_BidonHuile` | `MET_Tree_OilDrum` | — | Crate 1,0 × 1,0 | 1,01 × 0,90 | 1,13 |
| `REM05_AbriFile` | `MET_Tree_QueueShelter` | — | Shelter 4,0 × 3,0 | 4,20 × 2,97 | 3,73 |
| `REM06_MoteurRevise` | `MET_Tree_LiftMotor` | — | Crate 1,0 × 1,0 | 1,65 × 1,16 | 0,83 |
| `REM07_TechnicienPylone` | `MET_Tree_ServicePlatform` | `MET_NPC_Expert_A` | Person 0,6 × 0,4 | 1,44 × 2,13 | 2,63 |
| `REM08_PlansEmile` | `MET_Tree_EmilePlans` | — | Sign 1,6 × 0,2 | 1,37 × 0,50 | 2,02 |
| `REM09_EcranCommande` | `MET_Tree_ControlDesk` | — | Post 0,5 × 0,5 | 0,70 × 0,53 | 1,51 |
| `REM10_CoussinsRouges` | `MET_Tree_RedCushions` | — | Crate 1,0 × 1,0 | 1,15 × 0,90 | 0,83 |
| `REM11_CaissesPieces` | `MET_Tree_PartsCrates` | — | Crate 1,0 × 1,0 | 1,32 × 0,95 | 0,77 |
| `REM13_ChemineeGare` | `MET_Tree_StoveChimney` | — | Post 0,5 × 0,5 | 1,52 × 0,59 | 3,65 |
| `SER01_VapeurTasses` | `MET_Tree_CocoaTable` | — | Post 0,5 × 0,5 | 0,76 × 0,76 | 1,11 |
| `SER04_Crepiere` | `MET_Tree_CrepeStand` | — | Crate 1,0 × 1,0 | 1,68 × 1,00 | 2,53 |
| `SER05_CasiersRanges` | `MET_Tree_Lockers` | — | Crate 1,0 × 1,0 | 1,65 × 0,71 | 1,94 |
| `SER06_Photographe` | `MET_Tree_PhotoTripod` | `MET_NPC_Tourist_A` | Person 0,6 × 0,4 | 0,71 × 0,78 | 1,83 |
| `SER07_CamionLivraison` | `MET_Tree_DeliveryTruck` | — | Vehicle 2,2 × 5,0 | 2,22 × 4,83 | 2,07 |
| `SER08_EtagereCasques` | `MET_Tree_HelmetShelf` | — | Crate 1,0 × 1,0 | 1,76 × 0,56 | 1,77 |
| `SER11_TamponRemise` | `MET_Tree_StampDesk` | — | Crate 1,0 × 1,0 | 0,73 × 0,51 | 1,15 |
| `SER13_CarnetEmile` | `MET_Tree_EmileNotebook` | — | Crate 1,0 × 1,0 | 0,92 × 0,51 | 1,16 |
| `SERSB_ServeurPlateau` | `MET_Tree_WaiterTray` | `MET_NPC_Tourist_A` | Person 0,6 × 0,4 | 0,45 × 0,45 | 0,14 |
| `PIS02_NeigeTassee` | `MET_Tree_PackedSnow` | — | Post 0,5 × 0,5 | 2,82 × 4,16 | 0,03 |
| `PIS07_EchappementDameuse` | `MET_Tree_EngineHeater` | — | Post 0,5 × 0,5 | 0,88 × 1,68 | 1,62 |
| `PIS10_TracesMatin` | `MET_Tree_GroomTracks` | — | Mound 3,0 × 2,5 | 2,80 × 4,48 | 0,09 |
| `PIS11_TreuilDameuse` | `MET_Tree_GroomerWinch` | — | Crate 1,0 × 1,0 | 1,16 × 1,60 | 1,20 |
| `PIS13_ChampBosses` | `MET_Tree_Moguls` | — | Mound 3,0 × 2,5 | 3,67 × 3,75 | 0,31 |

PNJ proposés (déjà importés, lot P9, `docs/reports/import-p9-v1-2026-12-07.md`) : masquer `Skis` et `Poles`, abaisser de `SoleHeight` (à pied), couleurs posées par le code :
- **ACC-06 le saisonnier** : `MET_NPC_Tourist_A` (bonnet, écharpe), doudoune rouge station `#C8282E`, bonnet crème ; debout derrière le comptoir à côté de Léa (emplacement `onto = Counter` du code). Pas d'accessoire : le comptoir et la caisse existent déjà.
- **REM-07 le technicien** : `MET_NPC_Expert_A` (veste coque orange, casque), pivot sur le repère `Stand` de `MET_Tree_ServicePlatform` (plancher à 1,93 m).
- **SER-06 le photographe** : `MET_NPC_Tourist_A`, doudoune bleu nuit, pivot sur le repère `Stand` de `MET_Tree_PhotoTripod` (derrière l'appareil).
- **SER-SB le serveur** : `MET_NPC_Tourist_A`, doudoune crème, bonnet rouge ; `MET_Tree_WaiterTray` soudé devant lui (repère `Grip` à ≈ 3,3 studs du sol, 0,9 stud devant le pivot), clonés ensemble quand il circule.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|
| `MET_Tree_CashRegister` | 3,50 × 5,10 × 2,70 | 552 / 800 | 9 | `assets/models/tree/cash_register.fbx` |
| `MET_Tree_TeaThermos` | 2,00 × 4,98 × 2,00 | 572 / 600 | 8 | `assets/models/tree/tea_thermos.fbx` |
| `MET_Tree_PassDisplay` | 2,20 × 5,40 × 1,40 | 312 / 500 | 6 | `assets/models/tree/pass_display.fbx` |
| `MET_Tree_PaintedPoles` | 3,60 × 8,58 × 2,18 | 584 / 600 | 10 | `assets/models/tree/painted_poles.fbx` |
| `MET_Tree_Loudspeaker` | 4,24 × 9,18 × 3,38 | 408 / 500 | 7 | `assets/models/tree/loudspeaker.fbx` |
| `MET_Tree_OilDrum` | 3,60 × 4,03 × 3,20 | 420 / 700 | 8 | `assets/models/tree/oil_drum.fbx` |
| `MET_Tree_QueueShelter` | 14,99 × 13,32 × 10,60 | 786 / 1200 | 10 | `assets/models/tree/queue_shelter.fbx` |
| `MET_Tree_LiftMotor` | 5,90 × 2,97 × 4,13 | 620 / 800 | 10 | `assets/models/tree/lift_motor.fbx` |
| `MET_Tree_ServicePlatform` | 5,13 × 9,40 × 7,60 | 608 / 900 | 7 | `assets/models/tree/service_platform.fbx` |
| `MET_Tree_EmilePlans` | 4,90 × 7,20 × 1,80 | 588 / 700 | 8 | `assets/models/tree/emile_plans.fbx` |
| `MET_Tree_ControlDesk` | 2,50 × 5,41 × 1,90 | 392 / 600 | 11 | `assets/models/tree/control_desk.fbx` |
| `MET_Tree_RedCushions` | 4,12 × 2,96 × 3,20 | 428 / 600 | 6 | `assets/models/tree/red_cushions.fbx` |
| `MET_Tree_PartsCrates` | 4,72 × 2,76 × 3,40 | 728 / 800 | 7 | `assets/models/tree/parts_crates.fbx` |
| `MET_Tree_StoveChimney` | 5,42 × 13,04 × 2,10 | 424 / 700 | 8 | `assets/models/tree/stove_chimney.fbx` |
| `MET_Tree_CocoaTable` | 2,70 × 3,98 × 2,70 | 482 / 700 | 8 | `assets/models/tree/cocoa_table.fbx` |
| `MET_Tree_CrepeStand` | 6,00 × 9,05 × 3,58 | 1024 / 1200 | 14 | `assets/models/tree/crepe_stand.fbx` |
| `MET_Tree_Lockers` | 5,90 × 6,93 × 2,55 | 476 / 700 | 8 | `assets/models/tree/lockers.fbx` |
| `MET_Tree_PhotoTripod` | 2,54 × 6,55 × 2,80 | 374 / 600 | 10 | `assets/models/tree/photo_tripod.fbx` |
| `MET_Tree_DeliveryTruck` | 7,92 × 7,40 × 17,24 | 1922 / 2000 | 12 | `assets/models/tree/delivery_truck.fbx` |
| `MET_Tree_HelmetShelf` | 6,30 × 6,33 × 2,00 | 692 / 900 | 10 | `assets/models/tree/helmet_shelf.fbx` |
| `MET_Tree_StampDesk` | 2,60 × 4,11 × 1,83 | 264 / 600 | 8 | `assets/models/tree/stamp_desk.fbx` |
| `MET_Tree_EmileNotebook` | 3,29 × 4,16 × 1,83 | 390 / 700 | 8 | `assets/models/tree/emile_notebook.fbx` |
| `MET_Tree_WaiterTray` | 1,60 × 0,49 × 1,60 | 296 / 400 | 6 | `assets/models/tree/waiter_tray.fbx` |
| `MET_Tree_PackedSnow` | 10,08 × 0,09 × 14,84 | 140 / 200 | 3 | `assets/models/tree/packed_snow.fbx` |
| `MET_Tree_GroomTracks` | 10,00 × 0,32 × 16,00 | 156 / 300 | 3 | `assets/models/tree/groom_tracks.fbx` |
| `MET_Tree_Moguls` | 13,09 × 1,10 × 13,40 | 548 / 700 | 2 | `assets/models/tree/moguls.fbx` |
| `MET_Tree_EngineHeater` | 3,13 × 5,78 × 6,00 | 412 / 700 | 6 | `assets/models/tree/engine_heater.fbx` |
| `MET_Tree_GroomerWinch` | 4,13 × 4,29 × 5,70 | 400 / 800 | 7 | `assets/models/tree/groomer_winch.fbx` |

Total : **14998 triangles** pour 28 modèles. Y = hauteur ; Z = profondeur (avant vers −Z). Pivot de chacun : centre de la boîte, au sol (y = 0).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Tree`) :
   - `FinishImport { name = "MET_Tree_CashRegister", folder = "Tree", x = 3.5, y = 5.1, z = 2.7, parts = 9 }`
   - `FinishImport { name = "MET_Tree_TeaThermos", folder = "Tree", x = 2, y = 4.98, z = 2, parts = 8 }`
   - `FinishImport { name = "MET_Tree_PassDisplay", folder = "Tree", x = 2.2, y = 5.4, z = 1.4, parts = 6 }`
   - `FinishImport { name = "MET_Tree_PaintedPoles", folder = "Tree", x = 3.6, y = 8.58, z = 2.18, parts = 10 }`
   - `FinishImport { name = "MET_Tree_Loudspeaker", folder = "Tree", x = 4.24, y = 9.18, z = 3.38, parts = 7 }`
   - `FinishImport { name = "MET_Tree_OilDrum", folder = "Tree", x = 3.6, y = 4.03, z = 3.2, parts = 8 }`
   - `FinishImport { name = "MET_Tree_QueueShelter", folder = "Tree", x = 14.99, y = 13.32, z = 10.6, parts = 10 }`
   - `FinishImport { name = "MET_Tree_LiftMotor", folder = "Tree", x = 5.9, y = 2.97, z = 4.13, parts = 10 }`
   - `FinishImport { name = "MET_Tree_ServicePlatform", folder = "Tree", x = 5.13, y = 9.4, z = 7.6, parts = 7 }`
   - `FinishImport { name = "MET_Tree_EmilePlans", folder = "Tree", x = 4.9, y = 7.2, z = 1.8, parts = 8 }`
   - `FinishImport { name = "MET_Tree_ControlDesk", folder = "Tree", x = 2.5, y = 5.41, z = 1.9, parts = 11 }`
   - `FinishImport { name = "MET_Tree_RedCushions", folder = "Tree", x = 4.12, y = 2.96, z = 3.2, parts = 6 }`
   - `FinishImport { name = "MET_Tree_PartsCrates", folder = "Tree", x = 4.72, y = 2.76, z = 3.4, parts = 7 }`
   - `FinishImport { name = "MET_Tree_StoveChimney", folder = "Tree", x = 5.42, y = 13.04, z = 2.1, parts = 8 }`
   - `FinishImport { name = "MET_Tree_CocoaTable", folder = "Tree", x = 2.7, y = 3.98, z = 2.7, parts = 8 }`
   - `FinishImport { name = "MET_Tree_CrepeStand", folder = "Tree", x = 6, y = 9.05, z = 3.58, parts = 14 }`
   - `FinishImport { name = "MET_Tree_Lockers", folder = "Tree", x = 5.9, y = 6.93, z = 2.55, parts = 8 }`
   - `FinishImport { name = "MET_Tree_PhotoTripod", folder = "Tree", x = 2.54, y = 6.55, z = 2.8, parts = 10 }`
   - `FinishImport { name = "MET_Tree_DeliveryTruck", folder = "Tree", x = 7.92, y = 7.4, z = 17.24, parts = 12 }`
   - `FinishImport { name = "MET_Tree_HelmetShelf", folder = "Tree", x = 6.3, y = 6.33, z = 2, parts = 10 }`
   - `FinishImport { name = "MET_Tree_StampDesk", folder = "Tree", x = 2.6, y = 4.11, z = 1.83, parts = 8 }`
   - `FinishImport { name = "MET_Tree_EmileNotebook", folder = "Tree", x = 3.29, y = 4.16, z = 1.83, parts = 8 }`
   - `FinishImport { name = "MET_Tree_WaiterTray", folder = "Tree", x = 1.6, y = 0.49, z = 1.6, parts = 6 }`
   - `FinishImport { name = "MET_Tree_PackedSnow", folder = "Tree", x = 10.08, y = 0.09, z = 14.84, parts = 3 }`
   - `FinishImport { name = "MET_Tree_GroomTracks", folder = "Tree", x = 10, y = 0.32, z = 16, parts = 3 }`
   - `FinishImport { name = "MET_Tree_Moguls", folder = "Tree", x = 13.09, y = 1.1, z = 13.4, parts = 2 }`
   - `FinishImport { name = "MET_Tree_EngineHeater", folder = "Tree", x = 3.13, y = 5.78, z = 6, parts = 6 }`
   - `FinishImport { name = "MET_Tree_GroomerWinch", folder = "Tree", x = 4.13, y = 4.29, z = 5.7, parts = 7 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_tree_lot2_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `Screen`, `Brass`, `Fire`, `PaintGreen`, `Cocoa`, `Crepe` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé dans Studio ; pas de capture en qualité haute et basse (à faire à l'import, DEC-025).
- Les emprises sont **plus grandes que les formes provisoires** pour la plupart des objets (tableau « Emplacements ») : le Lead doit reporter les tailles dans `AssetSizes` et relancer `tests/unit/SkillVisuals.spec` (plaques, emprises, allées, files, couloirs) ; recaler un emplacement si un contrôle échoue.
- Personnages : les figurants du lot P9 n'ont pas de bras séparés ; le plateau du serveur est tenu « à la taille » (lisible de loin, pas en gros plan). Si le créateur veut un vrai serveur, technicien, photographe ou saisonnier (tablier, gilet, appareil en main), il faut un lot de PNJ du personnel avec bras séparés comme Léa (planches 124b, 129b de `assets/references/objets/`) : non fait ici.
- Effets au sol (neige tassée, traces du matin, bosses) : maillages plats posés sur un sol plat ; sur la pente, le code doit les aligner sur la normale du relief.
- Objets en matières Roblox et couleurs de la palette ; SurfaceAppearance (images Poly Haven CC0 déjà envoyées) posées par la finition sur les pièces `_WoodDark`, `_WoodLight`, `_Stone` ; aucun nouvel envoi d'image.
- Aucun téléchargement (DEC-083) : aucune ressource gratuite ne correspond mieux à ces objets très propres au jeu (caisse d'Émile, plans, carnet, comptoir à crêpes) ; pas de liste proposée.

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-085)
Statut : **28 envoyés, 28 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570). Aucun refus, aucune limite de débit rencontrée.

| Modèle | Asset ID |
|---|---|
| `MET_Tree_CashRegister` | 103337536873051 |
| `MET_Tree_TeaThermos` | 132060417727316 |
| `MET_Tree_PassDisplay` | 119926779844243 |
| `MET_Tree_PaintedPoles` | 134759758256955 |
| `MET_Tree_Loudspeaker` | 130621081472165 |
| `MET_Tree_OilDrum` | 117038144218662 |
| `MET_Tree_QueueShelter` | 98221620569152 |
| `MET_Tree_LiftMotor` | 78115357366915 |
| `MET_Tree_ServicePlatform` | 97794000614951 |
| `MET_Tree_EmilePlans` | 119509532916119 |
| `MET_Tree_ControlDesk` | 116932014677152 |
| `MET_Tree_RedCushions` | 140517935163881 |
| `MET_Tree_PartsCrates` | 102726657166106 |
| `MET_Tree_StoveChimney` | 97817621208967 |
| `MET_Tree_CocoaTable` | 110805888390791 |
| `MET_Tree_CrepeStand` | 119754835901363 |
| `MET_Tree_Lockers` | 139126227806407 |
| `MET_Tree_PhotoTripod` | 78366664198593 |
| `MET_Tree_DeliveryTruck` | 140674767732033 |
| `MET_Tree_HelmetShelf` | 93609846847014 |
| `MET_Tree_StampDesk` | 94106886677849 |
| `MET_Tree_EmileNotebook` | 108714514666187 |
| `MET_Tree_WaiterTray` | 96466241451224 |
| `MET_Tree_PackedSnow` | 108797141910901 |
| `MET_Tree_GroomTracks` | 84616250490752 |
| `MET_Tree_Moguls` | 81310712907464 |
| `MET_Tree_EngineHeater` | 85953706101605 |
| `MET_Tree_GroomerWinch` | 115227930803357 |

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 324). **Pas vérifié en jeu** (les emplacements de `SkillVisuals.luau` ont encore `asset = nil` : le Lead doit les brancher, reporter les tailles dans `AssetSizes` et relancer `SkillVisuals.spec`).
- `insert_asset` des 28 modèles dans `MET_ImportStaging`, puis `FinishImport` vers `ReplicatedStorage.MET_Assets.Tree` (42 modèles au total avec le lot 1) : **28 tailles conformes** (« ok », tout dans ± 2 % ; seuls écarts d'arrondi : `LiftMotor` z 4,12 au lieu de 4,13, `PackedSnow` z 14,83 au lieu de 14,84), **nombre de MeshParts conforme pour les 28**, facteur d'échelle 3,57 partout (0,28 m/stud), aucun quart de tour, lien de package coupé, pivot au sol au centre.
- Palette : les avertissements « clé inconnue » d'ApplyPalette ne portent que sur les clés prévues par la fiche (`Brass`, `Cocoa`, `Cream`, `Crepe`, `PaintGreen`, `PaintBlue`, `Rope`, `Screen`, `Fire`, `Ice`) ; la finition les a posées (table `EXTRA`).
- Finition (contenu de `tools/blender/finish_tree_lot2_studio.luau`, collé tel quel avec la sélection posée sur les 28 modèles) : sortie `[MET] arbre v2 lot 2 : 28 modèle(s) finis`, une ligne par modèle ; total **32 SurfaceAppearance, 35 Parts de collision invisibles, 51 repères** (Attachments sous `Markers`), attribut `HalfLength` = 8,6 sur `MET_Tree_DeliveryTruck`, transparence 0,35 sur la glace de `MET_Tree_PackedSnow`. Aucune SurfaceAppearance refusée.
- Contrôle visuel : `docs/reports/import-arbre-lot2-studio-2026-12-09.jpg` (copie des 28 modèles en 2 rangées sur un plateau de neige provisoire, avant tourné vers la caméra ; copie supprimée après la capture). Rien à l'envers, façades vers −Z, textures bois et pierre visibles. Une seule capture (qualité d'édition par défaut), pas de paire haute/basse qualité.
- `MET_ImportStaging` vidé, aucun autre objet du place modifié, pas de Play, pas de publication.
