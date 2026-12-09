# Import — Kit des pistes (lot D) — 2026-12-09

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : agent Art permanent (DEC-088), lot D de `docs/reports/art-inventaire-planches-2026-12-09.md` ; étape U3 (pistes rouges et noires) ; DEC-078 (portique au bout d'une file d'attente à poteaux rouges et cordons).

Planches suivies (`assets/references/objets/`) : **115** (portique des 3 paliers, borne de forfait des 3 paliers), **133** (arche à banderole, bannières, portes de slalom, projecteurs), **134** (torche, projecteur, lampadaire à bannière). Aucun texte, logo ni marque (DEC-050) : le nom de la station des planches est remplacé par des panneaux et bannières vierges. Palier 1 en bruns, gris et blanc (DEC-077).

Planches de contrôle : `assets/models/kit_slope/kit_slope_sheet.png` (objets étiquetés, avatar de 5 studs) et `kit_slope_depart.png` (départ de piste composé, rendu seulement).

## Fichiers

- Script : `tools/blender/model_kit_slope.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_kit_slope.py -- . [--no-render]`
- Source : `assets/blender/kit_slope/kit_slope.blend`
- Export : `assets/models/kit_slope/startgate_a.fbx` (89 Ko) → `MET_KitSlope_StartGate_A`
- Export : `assets/models/kit_slope/startgate_a_look2.fbx` (46 Ko) → `MET_KitSlope_StartGate_A_Look2`
- Export : `assets/models/kit_slope/startgate_a_look1.fbx` (31 Ko) → `MET_KitSlope_StartGate_A_Look1`
- Export : `assets/models/kit_slope/turnstile_a.fbx` (53 Ko) → `MET_KitSlope_Turnstile_A`
- Export : `assets/models/kit_slope/turnstile_a_look2.fbx` (41 Ko) → `MET_KitSlope_Turnstile_A_Look2`
- Export : `assets/models/kit_slope/turnstile_a_look1.fbx` (26 Ko) → `MET_KitSlope_Turnstile_A_Look1`
- Export : `assets/models/kit_slope/queuepost_red.fbx` (32 Ko) → `MET_KitSlope_QueuePost_Red`
- Export : `assets/models/kit_slope/queuerope_8.fbx` (33 Ko) → `MET_KitSlope_QueueRope_8`
- Export : `assets/models/kit_slope/queuerope_4.fbx` (33 Ko) → `MET_KitSlope_QueueRope_4`
- Export : `assets/models/kit_slope/bannerarch_a.fbx` (43 Ko) → `MET_KitSlope_BannerArch_A`
- Export : `assets/models/kit_slope/bannerpole_a.fbx` (42 Ko) → `MET_KitSlope_BannerPole_A`
- Export : `assets/models/kit_slope/slalomgate_a.fbx` (31 Ko) → `MET_KitSlope_SlalomGate_A`
- Export : `assets/models/kit_slope/floodlight_a.fbx` (60 Ko) → `MET_KitSlope_Floodlight_A`
- Export : `assets/models/kit_slope/torch_a.fbx` (45 Ko) → `MET_KitSlope_Torch_A`
- Export : `assets/models/kit_slope/lampbanner_a.fbx` (49 Ko) → `MET_KitSlope_LampBanner_A`
- Image de contrôle : `assets/models/kit_slope/kit_slope_sheet.png`
- Image de contrôle : `assets/models/kit_slope/kit_slope_depart.png`
- Finition Studio : `tools/blender/finish_kit_slope_studio.luau` (généré, non exécuté)

## `MET_KitSlope_StartGate_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1552** (budget 6000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **22,75 × 19,11 × 8,54 studs** (6,37 × 5,35 × 2,39 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_StartGate_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_StartGate_A_Concrete` | 88 | Concrete | #9A9A96 | — |
| `MET_KitSlope_StartGate_A_Iron` | 252 | Metal | #2A2D33 | — |
| `MET_KitSlope_StartGate_A_Light` | 24 | Neon | #FFB65C | — |
| `MET_KitSlope_StartGate_A_SignB_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitSlope_StartGate_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitSlope_StartGate_A_Snow` | 292 | Snow | #F4F7FB | — |
| `MET_KitSlope_StartGate_A_SnowShade` | 168 | Snow | #C9D6EA | — |
| `MET_KitSlope_StartGate_A_Stone` | 24 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitSlope_StartGate_A_Timber` | 264 | Wood | #4A3020 | — |
| `MET_KitSlope_StartGate_A_WoodDark` | 376 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Portique de départ des pistes, palier 3 (planche 115) : socles de pierre texturée, 4 poteaux de bois sombre, aisseliers, ferme apparente, toit de planches enneigé (neige épaisse, rives dentelées, glaçons), 2 lanternes sur potence (`Lights_1`, `Lights_2`).
- Enseignes VIERGES : `_Sign_WoodLight` sous le faîtage (repère `Sign`) et `_SignB_WoodLight` pendue sous l'entrait (repère `Sign_B`) : textes posés par le jeu (DEC-050).
- 3 couloirs de 4,6 studs : bornes `Turnstile_A*` aux repères `Gate_1` à `Gate_3` ; la file d'attente (`QueuePost_Red`, `QueueRope_*`) se pose devant (+Y Blender = −Z Roblox).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Gate_1` | (-4,60 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Gate_2` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Gate_3` | (4,60 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 13,10 ; -2,70) | LookVector (0 ; 0 ; -1) |
| `Sign_B` | (0,00 ; 9,45 ; -2,35) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-6,40 ; 7,00 ; -2,10) | — |
| `Lights_2` | (6,40 ; 7,00 ; -2,10) | — |

Collisions : dossier `Colliders`, 4 Parts invisibles (Body_1, Body_2, Body_3, Body_4) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_StartGate_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **640** (budget 3000) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **23,80 × 18,31 × 7,20 studs** (6,66 × 5,13 × 2,02 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_StartGate_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_StartGate_A_Look2_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_KitSlope_StartGate_A_Look2_Snow` | 116 | Snow | #F4F7FB | — |
| `MET_KitSlope_StartGate_A_Look2_Timber` | 48 | Wood | #4A3020 | — |
| `MET_KitSlope_StartGate_A_Look2_WoodLight` | 424 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Portique palier 2 (planche 115) : charpente de bois clair (poteaux, aisseliers, croix de Saint-André basses, ferme simple), toit de planches peu enneigé, barrières à 2 lisses vers l'extérieur, enseigne vierge (`Sign`) sous l'entrait. Mêmes couloirs `Gate_1` à `Gate_3`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Gate_1` | (-4,60 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Gate_2` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Gate_3` | (4,60 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 9,50 ; -2,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_StartGate_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **92** (budget 400) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **19,60 × 13,30 × 3,60 studs** (5,49 × 3,72 × 1,01 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_StartGate_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_StartGate_A_Look1_BlockDark` | 12 | SmoothPlastic | #6B4528 | — |
| `MET_KitSlope_StartGate_A_Look1_BlockLight` | 36 | SmoothPlastic | #8A5A34 | — |
| `MET_KitSlope_StartGate_A_Look1_BlockStone` | 24 | SmoothPlastic | #8C8C88 | — |
| `MET_KitSlope_StartGate_A_Look1_White` | 12 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Portique palier 1 « blocs » (DEC-077, planche 115) : 2 piliers bruns sur socles gris, linteau sombre, panneau clair vierge (`Sign`) coiffé de blanc. Mêmes couloirs.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Gate_1` | (-4,60 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Gate_2` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Gate_3` | (4,60 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Sign` | (0,00 ; 11,40 ; -2,70) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_Turnstile_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **384** (budget 1400) |
| MeshParts | 9 |
| Size dans Studio (X × Y × Z) | **5,28 × 5,60 × 3,20 studs** (1,48 × 1,57 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_Turnstile_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_Turnstile_A_Arms_Iron` | 28 | Metal | #2A2D33 | — |
| `MET_KitSlope_Turnstile_A_Arms_Steel` | 60 | Metal | #8E959C | — |
| `MET_KitSlope_Turnstile_A_Iron` | 68 | Metal | #2A2D33 | — |
| `MET_KitSlope_Turnstile_A_PisteGreen` | 40 | SmoothPlastic | #2FA84F | — |
| `MET_KitSlope_Turnstile_A_PisteRed` | 28 | SmoothPlastic | #D63A3A | — |
| `MET_KitSlope_Turnstile_A_Screen` | 24 | Neon | #4FA3D9 | — |
| `MET_KitSlope_Turnstile_A_Steel` | 116 | Metal | #8E959C | — |
| `MET_KitSlope_Turnstile_A_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |

Pièces nommées pour le code :
- Borne de forfait palier 3 : coffre d'acier sur socle de pierre, écran incliné (`_Screen`, Neon bleu), voyants vert et rouge, scanner sur mât (repère `Scan`), tourniquet tripode (groupe `Arms` : moyeu + 3 bras, axe incliné ; le code le fait tourner de 120° au passage). Repère `Pass` = milieu du couloir à droite de la borne (+X).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Pass` | (2,30 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; 1) |
| `Scan` | (0,00 ; 5,15 ; -1,50) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_Turnstile_A_Look2`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **168** (budget 800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **5,28 × 3,56 × 3,20 studs** (1,48 × 1,00 × 0,90 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_Turnstile_A_Look2_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_Turnstile_A_Look2_Arms_Iron` | 28 | Metal | #2A2D33 | — |
| `MET_KitSlope_Turnstile_A_Look2_Arms_Steel` | 60 | Metal | #8E959C | — |
| `MET_KitSlope_Turnstile_A_Look2_Iron` | 12 | Metal | #2A2D33 | — |
| `MET_KitSlope_Turnstile_A_Look2_Screen` | 12 | Neon | #4FA3D9 | — |
| `MET_KitSlope_Turnstile_A_Look2_Timber` | 36 | Wood | #4A3020 | — |
| `MET_KitSlope_Turnstile_A_Look2_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Borne palier 2 : coffre de planches à montants sombres, petit écran, tourniquet d'acier (groupe `Arms`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Pass` | (2,30 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; 1) |
| `Scan` | (0,00 ; 3,45 ; -1,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_Turnstile_A_Look1`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **80** (budget 300) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **5,00 × 3,40 × 3,00 studs** (1,40 × 0,95 × 0,84 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_Turnstile_A_Look1_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_Turnstile_A_Look1_Arms_BlockStone` | 48 | SmoothPlastic | #8C8C88 | — |
| `MET_KitSlope_Turnstile_A_Look1_BlockLight` | 12 | SmoothPlastic | #8A5A34 | — |
| `MET_KitSlope_Turnstile_A_Look1_BlockStone` | 12 | SmoothPlastic | #8C8C88 | — |

Pièces nommées pour le code :
- Borne palier 1 « blocs » : coffre gris, dessus brun clair, bras en blocs gris (groupe `Arms`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Pass` | (2,30 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; 1) |
| `Scan` | (0,00 ; 3,40 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_QueuePost_Red`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **280** (budget 400) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **1,20 × 3,60 × 1,20 studs** (0,34 × 1,01 × 0,34 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_QueuePost_Red_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_QueuePost_Red_Brass` | 148 | Metal | #B08D57 | — |
| `MET_KitSlope_QueuePost_Red_Iron` | 88 | Metal | #2A2D33 | — |
| `MET_KitSlope_QueuePost_Red_Red` | 36 | SmoothPlastic | #C8282E | — |

Pièces nommées pour le code :
- Poteau de file d'attente rouge (DEC-078) : socle de fonte, fût rouge, pommeau de laiton, 4 crochets (repères `Hook_E`, `Hook_W`, `Hook_N`, `Hook_S` à 3 studs du sol).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Hook_E` | (0,20 ; 3,00 ; 0,00) | LookVector (1 ; 0 ; 0) |
| `Hook_W` | (-0,20 ; 3,00 ; 0,00) | LookVector (-1 ; 0 ; 0) |
| `Hook_N` | (0,00 ; 3,00 ; 0,20) | LookVector (0 ; 0 ; 1) |
| `Hook_S` | (0,00 ; 3,00 ; -0,20) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_QueueRope_8`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **272** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **7,84 × 3,12 × 0,16 studs** (2,20 × 0,87 × 0,04 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_QueueRope_8_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_QueueRope_8_Brass` | 24 | Metal | #B08D57 | — |
| `MET_KitSlope_QueueRope_8_Cord` | 240 | Fabric | #9E1F27 | — |

Pièces nommées pour le code :
- Cordon rouge de 8 studs entre deux poteaux (entraxe 8), flèche de 0.55 stud, mousquetons de laiton. Pivot au sol au milieu ; sans collision (le code pose une barrière invisible si les PNJ doivent la respecter).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitSlope_QueueRope_4`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **272** (budget 400) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **3,84 × 3,12 × 0,16 studs** (1,08 × 0,87 × 0,04 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_QueueRope_4_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_QueueRope_4_Brass` | 24 | Metal | #B08D57 | — |
| `MET_KitSlope_QueueRope_4_Cord` | 240 | Fabric | #9E1F27 | — |

Pièces nommées pour le code :
- Cordon rouge de 4 studs entre deux poteaux (entraxe 4), flèche de 0.3 stud, mousquetons de laiton. Pivot au sol au milieu ; sans collision (le code pose une barrière invisible si les PNJ doivent la respecter).

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitSlope_BannerArch_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **344** (budget 800) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **22,86 × 13,05 × 3,16 studs** (6,40 × 3,65 × 0,88 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_BannerArch_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_BannerArch_A_BannerNavy` | 88 | Fabric | #1E3A78 | — |
| `MET_KitSlope_BannerArch_A_Iron` | 24 | Metal | #2A2D33 | — |
| `MET_KitSlope_BannerArch_A_Sign_BannerNavy` | 44 | Fabric | #1E3A78 | — |
| `MET_KitSlope_BannerArch_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitSlope_BannerArch_A_SnowShade` | 40 | Snow | #C9D6EA | — |
| `MET_KitSlope_BannerArch_A_White` | 96 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Arche de départ ou d'arrivée (planche 133) : 2 colonnes de toile bleu nuit à liserés blancs sur platines, banderole VIERGE `_Sign_BannerNavy` de 21,7 × 2,8 studs (repères `Sign` devant, `Sign_Back` derrière : texte ou emblème de la station posé par le jeu), neige dessus. Passage libre de 18,3 studs.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 11,40 ; -0,55) | LookVector (0 ; 0 ; -1) |
| `Sign_Back` | (0,00 ; 11,40 ; 0,55) | LookVector (0 ; 0 ; 1) |
| `Finish` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_BannerPole_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **248** (budget 400) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **5,40 × 12,92 × 1,60 studs** (1,51 × 3,62 × 0,45 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_BannerPole_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_BannerPole_A_Brass` | 64 | Metal | #B08D57 | — |
| `MET_KitSlope_BannerPole_A_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitSlope_BannerPole_A_Iron` | 52 | Metal | #2A2D33 | — |
| `MET_KitSlope_BannerPole_A_Sign_BannerNavy` | 12 | Fabric | #1E3A78 | — |
| `MET_KitSlope_BannerPole_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitSlope_BannerPole_A_White` | 24 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Bannière sur mât (planche 133) : socle lesté, mât de fer, oriflamme VIERGE bleu nuit 2,25 × 5,6 studs tendue entre 2 bras (`_Sign_BannerNavy`, repères `Sign` et `Sign_Back`).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (1,47 ; 9,10 ; -0,05) | LookVector (0 ; 0 ; -1) |
| `Sign_Back` | (1,47 ; 9,10 ; 0,05) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_SlalomGate_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **260** (budget 300) |
| MeshParts | 4 |
| Size dans Studio (X × Y × Z) | **3,28 × 6,58 × 0,28 studs** (0,92 × 1,84 × 0,08 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_SlalomGate_A_Accent` | 56 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitSlope_SlalomGate_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_SlalomGate_A_Sign_Accent` | 12 | SmoothPlastic | #2F6FD6 | — |
| `MET_KitSlope_SlalomGate_A_White` | 184 | SmoothPlastic | #F2F2EE | — |

Pièces nommées pour le code :
- Porte de slalom (planche 133) : 2 piquets et toile VIERGE en couleur `Accent` (rouge ou bleu posé par le code, comme les panneaux de piste) ; colliers blancs. Sans collision.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Sign` | (0,00 ; 4,95 ; -0,05) | LookVector (0 ; 0 ; -1) |
| `Pass` | (0,00 ; 0,00 ; 0,00) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 0 Parts invisibles () ; aucune MeshPart ne collisionne.

## `MET_KitSlope_Floodlight_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1036** (budget 1800) |
| MeshParts | 5 |
| Size dans Studio (X × Y × Z) | **4,80 × 15,69 × 5,60 studs** (1,34 × 4,39 × 1,57 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_Floodlight_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_Floodlight_A_Iron` | 912 | Metal | #2A2D33 | — |
| `MET_KitSlope_Floodlight_A_Light` | 48 | Neon | #FFB65C | — |
| `MET_KitSlope_Floodlight_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitSlope_Floodlight_A_Timber` | 24 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Projecteur de piste de nuit (planche 134) : pylône en treillis de fer de 11 studs sur patins de bois, plate-forme enneigée, 4 projecteurs inclinés de 20° vers l'avant (`_Light` Neon : le code les éteint le jour, `Material` SmoothPlastic). Repères `Light_1` à `Light_4` (SpotLight éventuelle, regard vers la piste). Ski de nuit (DEC-080).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light_1` | (-0,85 ; 13,30 ; -0,90) | LookVector (0 ; -0 ; -1) |
| `Light_2` | (0,85 ; 13,30 ; -0,90) | LookVector (0 ; -0 ; -1) |
| `Light_3` | (-0,85 ; 14,95 ; -0,90) | LookVector (0 ; -0 ; -1) |
| `Light_4` | (0,85 ; 14,95 ; -0,90) | LookVector (0 ; -0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Body) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_Torch_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **324** (budget 700) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **1,84 × 7,30 × 1,84 studs** (0,52 × 2,04 × 0,52 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_Torch_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_Torch_A_Flame_Fire` | 68 | Neon | #FF8A3A | — |
| `MET_KitSlope_Torch_A_Iron` | 84 | Metal | #2A2D33 | — |
| `MET_KitSlope_Torch_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_KitSlope_Torch_A_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitSlope_Torch_A_Timber` | 12 | Wood | #4A3020 | — |
| `MET_KitSlope_Torch_A_WoodDark` | 96 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |

Pièces nommées pour le code :
- Torche (planche 134) : socle de pierre enneigé, poteau cerclé de fer, panier de 8 lattes et 2 cercles de fer ; flammes `_Flame_Fire` (Neon) : groupe à cacher le jour (planche : jour sans feu, nuit allumée). Repère `Fire` (particules ou PointLight posées par le code).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fire` | (0,00 ; 6,40 ; 0,00) | LookVector (0 ; 1 ; 0) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## `MET_KitSlope_LampBanner_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **388** (budget 1000) |
| MeshParts | 8 |
| Size dans Studio (X × Y × Z) | **5,60 × 10,55 × 1,80 studs** (1,57 × 2,95 × 0,50 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_KitSlope_LampBanner_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_KitSlope_LampBanner_A_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_KitSlope_LampBanner_A_Iron` | 114 | Metal | #2A2D33 | — |
| `MET_KitSlope_LampBanner_A_Light` | 12 | Neon | #FFB65C | — |
| `MET_KitSlope_LampBanner_A_Sign_BannerNavy` | 12 | Fabric | #1E3A78 | — |
| `MET_KitSlope_LampBanner_A_Snow` | 138 | Snow | #F4F7FB | — |
| `MET_KitSlope_LampBanner_A_Stone` | 12 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_KitSlope_LampBanner_A_Timber` | 48 | Wood | #4A3020 | — |

Pièces nommées pour le code :
- Lampadaire à bannière (planche 134) : socle de pierre, poteau de bois sombre, potence à aisselier, lanterne de fer pendue (`Light`), oriflamme VIERGE bleu nuit 1,55 × 3,4 studs (`_Sign_BannerNavy`) de l'autre côté. Neige sur le chapeau et la potence.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Light` | (2,40 ; 7,45 ; 0,00) | — |
| `Sign` | (-1,22 ; 6,70 ; -0,05) | LookVector (0 ; 0 ; -1) |
| `Sign_Back` | (-1,22 ; 6,70 ; 0,05) | LookVector (0 ; 0 ; 1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Body_1, Body_2) ; aucune MeshPart ne collisionne.

## Synthèse (mesurée sur les FBX relus)

| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |
|---|---|---|---|---|---|
| `MET_KitSlope_StartGate_A` | portique de départ des pistes, palier 3 (planche 115) | 22,75 × 19,11 × 8,54 | 1552 / 6000 | 11 | `assets/models/kit_slope/startgate_a.fbx` |
| `MET_KitSlope_StartGate_A_Look2` | portique de départ, palier 2 | 23,80 × 18,31 × 7,20 | 640 / 3000 | 5 | `assets/models/kit_slope/startgate_a_look2.fbx` |
| `MET_KitSlope_StartGate_A_Look1` | portique de départ, palier 1 blocs (DEC-077) | 19,60 × 13,30 × 3,60 | 92 / 400 | 5 | `assets/models/kit_slope/startgate_a_look1.fbx` |
| `MET_KitSlope_Turnstile_A` | borne de forfait à tourniquet, palier 3 (planche 115) | 5,28 × 5,60 × 3,20 | 384 / 1400 | 9 | `assets/models/kit_slope/turnstile_a.fbx` |
| `MET_KitSlope_Turnstile_A_Look2` | borne de forfait, palier 2 | 5,28 × 3,56 × 3,20 | 168 / 800 | 7 | `assets/models/kit_slope/turnstile_a_look2.fbx` |
| `MET_KitSlope_Turnstile_A_Look1` | borne de forfait, palier 1 blocs | 5,00 × 3,40 × 3,00 | 80 / 300 | 4 | `assets/models/kit_slope/turnstile_a_look1.fbx` |
| `MET_KitSlope_QueuePost_Red` | poteau rouge de file d'attente (DEC-078) | 1,20 × 3,60 × 1,20 | 280 / 400 | 4 | `assets/models/kit_slope/queuepost_red.fbx` |
| `MET_KitSlope_QueueRope_8` | cordon rouge, entraxe 8 studs (DEC-078) | 7,84 × 3,12 × 0,16 | 272 / 400 | 3 | `assets/models/kit_slope/queuerope_8.fbx` |
| `MET_KitSlope_QueueRope_4` | cordon rouge, entraxe 4 studs (DEC-078) | 3,84 × 3,12 × 0,16 | 272 / 400 | 3 | `assets/models/kit_slope/queuerope_4.fbx` |
| `MET_KitSlope_BannerArch_A` | arche à banderole vierge (planche 133) | 22,86 × 13,05 × 3,16 | 344 / 800 | 7 | `assets/models/kit_slope/bannerarch_a.fbx` |
| `MET_KitSlope_BannerPole_A` | bannière sur mât (planche 133) | 5,40 × 12,92 × 1,60 | 248 / 400 | 7 | `assets/models/kit_slope/bannerpole_a.fbx` |
| `MET_KitSlope_SlalomGate_A` | porte de slalom, couleur posée par le code (planche 133) | 3,28 × 6,58 × 0,28 | 260 / 300 | 4 | `assets/models/kit_slope/slalomgate_a.fbx` |
| `MET_KitSlope_Floodlight_A` | projecteur de piste sur pylône (planches 133, 134) | 4,80 × 15,69 × 5,60 | 1036 / 1800 | 5 | `assets/models/kit_slope/floodlight_a.fbx` |
| `MET_KitSlope_Torch_A` | torche à panier (planche 134) | 1,84 × 7,30 × 1,84 | 324 / 700 | 7 | `assets/models/kit_slope/torch_a.fbx` |
| `MET_KitSlope_LampBanner_A` | lampadaire à lanterne et bannière vierge (planche 134) | 5,60 × 10,55 × 1,80 | 388 / 1000 | 8 | `assets/models/kit_slope/lampbanner_a.fbx` |

**15 objets** : 6340 triangles en tout, de 80 à 1552 par objet. La taille Studio inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot).

## Pose et points d'accroche

- Pivot au centre, au sol ; l'avant (côté file d'attente, face des bannières) regarde −Z Roblox.
- **Portique** (3 paliers, même emprise : poteaux à ±8,3 studs) : les skieurs le traversent selon Z Roblox. Bornes aux repères `Gate_1` à `Gate_3` décalées de −1,5 stud en X (la borne est à gauche de son couloir, le tourniquet barre le couloir vers +X ; repère `Pass` de la borne = milieu du couloir).
- **File d'attente** (DEC-078) : `QueuePost_Red` tous les 8 studs (ou 4 dans les virages), `QueueRope_8` / `QueueRope_4` au milieu de deux poteaux, tourné comme la ligne des poteaux ; les crochets sont à 3 studs du sol (repères `Hook_*`). Les cordons n'ont pas de collision.
- **Tourniquet** : groupe `Arms` (moyeu + 3 bras) à faire tourner de 120° autour de l'axe incliné (repère Roblox : axe (0,707 ; −0,707 ; 0) depuis le moyeu, moyeu en (0,6 ; 2,55 ; −0,3) pour les paliers 2 et 3).
- **Éclairage** : `_Light` (projecteurs, lanternes) et `_Flame_Fire` (torche) en Neon ; aucune PointLight dans les modèles : repères `Light*`, `Fire` pour le code (quota de lumières, DEC-082).
- **Bannières et enseignes VIERGES** (`_Sign_*`, repères `Sign`, `Sign_B`, `Sign_Back`) : SurfaceGui posé par le jeu, jamais de texte modélisé (DEC-050). Porte de slalom : couleur `Accent` posée par le code (rouge ou bleu).

## Combinaisons proposées

- **Départ des pistes rouges et noires (U3)** : portique palier 3 + 3 bornes palier 3 + file en lacets (9 poteaux, 6 cordons de 8, 2 de 4) + 2 lampadaires à bannière + 2 torches (voir `kit_slope_depart.png`).
- **Paliers** : remplacer portique et bornes par `_Look2` (bois simple) ou `_Look1` (blocs) au même CFrame.
- **Arrivée, course, compétition** : `BannerArch_A` au-dessus de l'aire d'arrivée, `SlalomGate_A` en tracé, `BannerPole_A` le long de la piste ; projecteurs `Floodlight_A` pour le ski de nuit (DEC-080).
- Réemplois : poteaux et cordons pour toutes les files (guichet, télésiège, école) ; torches et lampadaires au village (fête aux lanternes).

## Économie PS5

- Une MeshPart par matière ; bois et pierre texturés par les SurfaceAppearance déjà envoyées : aucune nouvelle image.
- Poteaux et cordons sont les pièces les plus répétées (≈ 15 par file) : 66 et 112 à 170 triangles seulement ; projecteurs et portique sont rares (1 à 4 par piste).

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.KitSlope`) :
   - `FinishImport { name = "MET_KitSlope_StartGate_A", folder = "KitSlope", x = 22.75, y = 19.11, z = 8.54, parts = 11 }`
   - `FinishImport { name = "MET_KitSlope_StartGate_A_Look2", folder = "KitSlope", x = 23.8, y = 18.31, z = 7.2, parts = 5 }`
   - `FinishImport { name = "MET_KitSlope_StartGate_A_Look1", folder = "KitSlope", x = 19.6, y = 13.3, z = 3.6, parts = 5 }`
   - `FinishImport { name = "MET_KitSlope_Turnstile_A", folder = "KitSlope", x = 5.28, y = 5.6, z = 3.2, parts = 9 }`
   - `FinishImport { name = "MET_KitSlope_Turnstile_A_Look2", folder = "KitSlope", x = 5.28, y = 3.56, z = 3.2, parts = 7 }`
   - `FinishImport { name = "MET_KitSlope_Turnstile_A_Look1", folder = "KitSlope", x = 5, y = 3.4, z = 3, parts = 4 }`
   - `FinishImport { name = "MET_KitSlope_QueuePost_Red", folder = "KitSlope", x = 1.2, y = 3.6, z = 1.2, parts = 4 }`
   - `FinishImport { name = "MET_KitSlope_QueueRope_8", folder = "KitSlope", x = 7.84, y = 3.12, z = 0.16, parts = 3 }`
   - `FinishImport { name = "MET_KitSlope_QueueRope_4", folder = "KitSlope", x = 3.84, y = 3.12, z = 0.16, parts = 3 }`
   - `FinishImport { name = "MET_KitSlope_BannerArch_A", folder = "KitSlope", x = 22.86, y = 13.05, z = 3.16, parts = 7 }`
   - `FinishImport { name = "MET_KitSlope_BannerPole_A", folder = "KitSlope", x = 5.4, y = 12.92, z = 1.6, parts = 7 }`
   - `FinishImport { name = "MET_KitSlope_SlalomGate_A", folder = "KitSlope", x = 3.28, y = 6.58, z = 0.28, parts = 4 }`
   - `FinishImport { name = "MET_KitSlope_Floodlight_A", folder = "KitSlope", x = 4.8, y = 15.69, z = 5.6, parts = 5 }`
   - `FinishImport { name = "MET_KitSlope_Torch_A", folder = "KitSlope", x = 1.84, y = 7.3, z = 1.84, parts = 7 }`
   - `FinishImport { name = "MET_KitSlope_LampBanner_A", folder = "KitSlope", x = 5.6, y = 10.55, z = 1.8, parts = 8 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_kit_slope_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water`, `BlockDark`, `BlockLight`, `BlockTimber`, `BlockStone`, `BannerNavy`, `Cord`, `Screen`, `Brass`, `Fire`, `Void` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).
- Ressources gratuites (DEC-083) : aucune ne couvre ces objets dans les packs déjà téléchargés ; tout est modélisé.
- Panneaux directionnels et filets de la planche 115 : déjà dans le dépôt (`MET_Sign_Directions_A`, `MET_Decor_SafetyNet_A`), non refaits.
- Rives du portique : dents simples (pas de sculpture fine) ; aisseliers droits (courbes sur la planche).
- Tourniquet : la rotation et le passage des skieurs sont du code (Lead, DEC-078) ; le modèle fournit le groupe `Arms` et l'axe.

## Envoi Open Cloud (Studio Director, 2026-12-09, après accord du créateur DEC-091)
Statut : **15 envoyés, 15 approuvés par la modération** (Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570). Aucune image à envoyer. Aucun refus.

| Modèle | Asset ID |
|---|---|
| `MET_KitSlope_StartGate_A` | 70567824523909 |
| `MET_KitSlope_StartGate_A_Look2` | 112991577369531 |
| `MET_KitSlope_StartGate_A_Look1` | 119563054213736 |
| `MET_KitSlope_Turnstile_A` | 76025931490664 |
| `MET_KitSlope_Turnstile_A_Look2` | 101664337125258 |
| `MET_KitSlope_Turnstile_A_Look1` | 84417028545709 |
| `MET_KitSlope_QueuePost_Red` | 111687512897469 |
| `MET_KitSlope_QueueRope_8` | 127753497859924 |
| `MET_KitSlope_QueueRope_4` | 71696667039087 |
| `MET_KitSlope_BannerArch_A` | 96668950389879 |
| `MET_KitSlope_BannerPole_A` | 82549577732567 |
| `MET_KitSlope_SlalomGate_A` | 101037187030357 |
| `MET_KitSlope_Floodlight_A` | 109235783575100 |
| `MET_KitSlope_Torch_A` | 81203496157238 |
| `MET_KitSlope_LampBanner_A` | 107272755762196 |

`tools/blender/finish_kit_slope_studio.luau` non modifié (aucun ID à coller).

## Dans Studio (Studio Director, 2026-12-09)
Statut : **importé dans Studio** (MET_Sandbox, place sauvegardé en version 340). **Pas vérifié en jeu** : rotation du tourniquet et pose sur les pistes = code (Lead).
- Dossier `ReplicatedStorage.MET_Assets.KitSlope` créé. `FinishImport` : **15 tailles dans ± 2 %**, **MeshParts conformes pour les 15**, facteur 3,570 à 3,575, aucun quart de tour, lien de package coupé, aucune MeshPart sans clé. Écarts d'arrondi : `StartGate_A` 22,74 au lieu de 22,75, `Turnstile_A_Look2` 5,29 au lieu de 5,28.
- Finition (`finish_kit_slope_studio.luau`, sélection sur les 15) : sortie `[MET] kit des pistes (lot D) : 15 modèle(s) finis`, une ligne `[MET] <nom>` par modèle ; total **11 SurfaceAppearance**, **21 Parts de collision**, **40 repères**, 0 pièce cachée. Aucune SurfaceAppearance refusée. Aucune MeshPart `_Void` dans les modèles (la clé magenta de la table EXTRA ne sert pas).
- Contrôle visuel : `docs/reports/import-kit-slope-studio-2026-12-09.jpg` (copie des 15 objets, petits devant, portiques et arche derrière, caméra côté −Z, supprimée après). Rien à l'envers, toits enneigés en haut, projecteurs et lanternes visibles. Une seule capture (qualité d'édition par défaut).
- Mode d'exécution de la finition : la boucle de finition (identique, ligne à ligne, dans les 7 scripts du lot) a été chargée une fois dans Studio, puis appelée avec les tables `SPECS` et `EXTRA` recopiées du script (mêmes valeurs, écriture compacte). Le résultat est le même que le collage du fichier entier.
- `MET_ImportStaging` vidé, pas de Play, pas de publication.
