# Import — Place du nouveau début (sapin, feu, bancs, buvette, abri) — 2026-12-11

Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, pas vérifié en jeu.

Commande : nouveau début validé (DEC-137, DEC-139), décor de la place (lot 1 Art du chiffrage) et buvette (lot 4). Références : planches **215** (place vue de haut) et **216** (depuis l'arche). L'arche dessinée sur 215 et 216 est l'ancienne : l'arche retenue est `MET_Landmark_WelcomeArch_B` (lot séparé). Planches de contrôle : `place_sheet.png` (les 5 modèles, avatar de 5 studs en rouge), `place_planche.png` (recadrages de la planche 215 au-dessus, rendus sous un angle voisin en dessous). Aucun texte, aucune marque : enseignes et panneaux vierges (SurfaceGui du jeu).

Chaque modèle a son origine au sol, au centre de son emprise (repère `_Anchor` ajouté quand la forme n'est pas symétrique : la buvette, l'abri), façade vers −Z Roblox.

## Fichiers

- Script : `tools/blender/model_debut_place.py` (régénérable, rien à la main) : `blender --background --factory-startup --python tools/blender/model_debut_place.py -- . [--no-render]`
- Source : `assets/blender/debut_place/debut_place.blend`
- Export : `assets/models/debut_place/bigtree.fbx` (126 Ko) → `MET_Place_BigTree_A`
- Export : `assets/models/debut_place/campfire.fbx` (63 Ko) → `MET_Place_Campfire_A`
- Export : `assets/models/debut_place/logbench.fbx` (26 Ko) → `MET_Place_LogBench_A`
- Export : `assets/models/debut_place/buvette.fbx` (111 Ko) → `MET_Place_Buvette_A`
- Export : `assets/models/debut_place/shuttle_shelter.fbx` (88 Ko) → `MET_Place_ShuttleShelter_A`
- Image de contrôle : `assets/models/debut_place/place_sheet.png`
- Image de contrôle : `assets/models/debut_place/place_planche.png`
- Finition Studio : `tools/blender/finish_debut_place_studio.luau` (généré, non exécuté)

## `MET_Place_BigTree_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2084** (budget 2500) |
| MeshParts | 12 |
| Size dans Studio (X × Y × Z) | **11,87 × 33,80 × 11,97 studs** (3,32 × 9,46 × 3,35 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_BigTree_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Place_BigTree_A_Bark` | 28 | Wood | #4A3222 | — |
| `MET_Place_BigTree_A_Fir` | 260 | Grass | #1F3B2D | — |
| `MET_Place_BigTree_A_Garland1_Light` | 192 | Neon | #FFB65C | — |
| `MET_Place_BigTree_A_Garland2_Light` | 168 | Neon | #FFB65C | — |
| `MET_Place_BigTree_A_Garland3_Light` | 168 | Neon | #FFB65C | — |
| `MET_Place_BigTree_A_PisteBlue` | 144 | SmoothPlastic | #2F6FD6 | — |
| `MET_Place_BigTree_A_PisteGreen` | 24 | SmoothPlastic | #2FA84F | — |
| `MET_Place_BigTree_A_Red` | 284 | SmoothPlastic | #C8282E | — |
| `MET_Place_BigTree_A_Snow` | 20 | Snow | #F4F7FB | — |
| `MET_Place_BigTree_A_Star_Light` | 52 | Neon | #FFB65C | — |
| `MET_Place_BigTree_A_Yellow` | 736 | SmoothPlastic | #F2C230 | — |

Pièces nommées pour le code :
- Ampoules en 3 MeshParts du bas vers le haut : `…_Garland1_Light`, `_Garland2_Light`, `_Garland3_Light` (22 ampoules chacune), puis l'étoile `…_Star_Light`. Allumage en cascade possible (0,3 s d'écart) ; éteintes = SmoothPlastic sombre posé par le code.
- Guirlande dorée en spirale (`_Yellow`, avec les boules dorées et les rubans des cadeaux), boules rouges (`_Red`) et bleues (`_PisteBlue`), 8 cadeaux au pied.
- Lumières : 1 PointLight chaude à `Star` (+ au plus 1 à `Garland_2` le soir).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Garland_1` | (0,00 ; 7,42 ; 0,00) | — |
| `Garland_2` | (0,00 ; 16,12 ; 0,00) | — |
| `Garland_3` | (0,00 ; 24,82 ; 0,00) | — |
| `Star` | (0,00 ; 32,65 ; 0,00) | — |
| `Gifts` | (0,00 ; 0,00 ; -4,60) | LookVector (0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 2 Parts invisibles (Trunk, Gifts) ; aucune MeshPart ne collisionne.

## `MET_Place_Campfire_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **729** (budget 2000) |
| MeshParts | 7 |
| Size dans Studio (X × Y × Z) | **13,43 × 2,95 × 12,72 studs** (3,76 × 0,83 × 3,56 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_Campfire_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Place_Campfire_A_Bark` | 268 | Wood | #4A3222 | — |
| `MET_Place_Campfire_A_Concrete` | 44 | Concrete | #9A9A96 | — |
| `MET_Place_Campfire_A_Flame_Light` | 44 | Neon | #FFB65C | — |
| `MET_Place_Campfire_A_Rock` | 253 | Rock | #7A7D84 | — |
| `MET_Place_Campfire_A_Snow` | 88 | Snow | #F4F7FB | — |
| `MET_Place_Campfire_A_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Braises et flammes : `…_Flame_Light` (Neon chaud, 1 MeshPart) ; le vrai feu vient du code au repère `Fire` (Fire ou ParticleEmitter, PointLight orangée Range 16, scintillement figé en « réduire les mouvements ») ; fumée à `Smoke_1`.
- 2 bancs en rondins côté −X local (`Bench_1`, `Bench_2` en collision), 4 places `Seat_<banc>_<1|2>` tournées vers le feu (PNJ assis, chocolat chaud). Côté +X local ouvert : à tourner vers le sapin.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Fire` | (0,00 ; 1,20 ; 0,00) | — |
| `Smoke_1` | (0,00 ; 3,20 ; 0,00) | — |
| `Seat_1_1` | (-2,97 ; 2,35 ; -4,71) | LookVector (1 ; 0 ; 1) |
| `Seat_1_2` | (-5,15 ; 2,35 ; -2,10) | LookVector (1 ; 0 ; 0) |
| `Seat_2_1` | (-5,15 ; 2,35 ; 2,10) | LookVector (1 ; 0 ; -0) |
| `Seat_2_2` | (-2,97 ; 2,35 ; 4,71) | LookVector (1 ; 0 ; -1) |

Collisions : dossier `Colliders`, 3 Parts invisibles (Bench_1, Bench_2, FireRing) ; aucune MeshPart ne collisionne.

## `MET_Place_LogBench_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **148** (budget 600) |
| MeshParts | 3 |
| Size dans Studio (X × Y × Z) | **6,40 × 2,59 × 1,56 studs** (1,79 × 0,73 × 0,44 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_LogBench_A_Bark` | 92 | Wood | #4A3222 | — |
| `MET_Place_LogBench_A_Snow` | 44 | Snow | #F4F7FB | — |
| `MET_Place_LogBench_A_WoodLight` | 12 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Banc en rondin de 6,4 studs (1,8 m), assise à 2,35 studs ; 2 places `Seat_1`, `Seat_2` (regard vers l'avant, −Z Roblox).

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Seat_1` | (-1,70 ; 2,35 ; 0,00) | LookVector (0 ; 0 ; -1) |
| `Seat_2` | (1,70 ; 2,35 ; 0,00) | LookVector (-0 ; 0 ; -1) |

Collisions : dossier `Colliders`, 1 Parts invisibles (Bench) ; aucune MeshPart ne collisionne.

## `MET_Place_Buvette_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **2275** (budget 5000) |
| MeshParts | 11 |
| Size dans Studio (X × Y × Z) | **25,39 × 14,63 × 16,79 studs** (7,11 × 4,10 × 4,70 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_Buvette_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Place_Buvette_A_Garland_Light` | 168 | Neon | #FFB65C | — |
| `MET_Place_Buvette_A_Glass` | 24 | SmoothPlastic | #FFB65C | — |
| `MET_Place_Buvette_A_GlassDark` | 280 | Glass | #2B3A4F | — |
| `MET_Place_Buvette_A_Iron` | 412 | Metal | #2A2D33 | — |
| `MET_Place_Buvette_A_Sign_WoodLight` | 44 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Place_Buvette_A_Snow` | 260 | Snow | #F4F7FB | — |
| `MET_Place_Buvette_A_Timber` | 192 | Wood | #4A3020 | — |
| `MET_Place_Buvette_A_White` | 220 | SmoothPlastic | #F2F2EE | — |
| `MET_Place_Buvette_A_WoodDark` | 363 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Place_Buvette_A_WoodLight` | 304 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Enseigne **vierge** `…_Sign_WoodLight` (« Buvette » et pictogramme de tasse posés par le jeu en SurfaceGui, repère `Sign`).
- Guirlande d'avant-toit `…_Garland_Light` (20 ampoules Neon) : visible par défaut ; le code peut la cacher le jour ou en faire une amélioration.
- Lanternes des poteaux : vitres `_Glass` (repères `Lights_1`, `Lights_2`), poêle : fumée à `Smoke_1`, vapeur de la fontaine à chocolat à `Steam`.
- PNJ : `Vendor` derrière le comptoir (regard vers la place), clients assis sur les 4 tabourets `Order_1` à `_4`.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Steam` | (3,60 ; 5,90 ; 3,50) | — |
| `Sign` | (0,00 ; 8,25 ; -4,38) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (-7,90 ; 6,95 ; -3,50) | — |
| `Lights_2` | (7,90 ; 6,95 ; -3,50) | — |
| `Smoke_1` | (4,60 ; 14,98 ; 3,60) | — |
| `Vendor` | (0,00 ; 0,50 ; -1,90) | LookVector (0 ; 0 ; -1) |
| `Order_1` | (-4,20 ; 2,75 ; -6,10) | LookVector (0 ; 0 ; 1) |
| `Order_2` | (-1,40 ; 2,75 ; -6,10) | LookVector (0 ; 0 ; 1) |
| `Order_3` | (1,40 ; 2,75 ; -6,10) | LookVector (0 ; 0 ; 1) |
| `Order_4` | (4,20 ; 2,75 ; -6,10) | LookVector (0 ; 0 ; 1) |
| `Garland` | (0,00 ; 7,84 ; -5,80) | — |

Collisions : dossier `Colliders`, 12 Parts invisibles (Stool_1, Stool_2, Stool_3, Stool_4, Barrel_4, Barrel_5, Deck, Back, SideR, SideL, Counter, Shed) ; aucune MeshPart ne collisionne.

## `MET_Place_ShuttleShelter_A`

| Mesure (FBX relu) | Valeur |
|---|---|
| Triangles | **1150** (budget 2500) |
| MeshParts | 14 |
| Size dans Studio (X × Y × Z) | **18,30 × 11,40 × 8,33 studs** (5,12 × 3,19 × 2,33 m à 0,28 m/stud) |
| Sous le sol | non |

| MeshPart | Triangles | Matière Roblox | Couleur | Texture |
|---|---|---|---|---|
| `MET_Place_ShuttleShelter_A_Anchor` | 8 | SmoothPlastic | #F4F7FB | — |
| `MET_Place_ShuttleShelter_A_Decor_Fir` | 112 | Grass | #1F3B2D | — |
| `MET_Place_ShuttleShelter_A_Decor_Glass` | 12 | SmoothPlastic | #FFB65C | — |
| `MET_Place_ShuttleShelter_A_Decor_Iron` | 90 | Metal | #2A2D33 | — |
| `MET_Place_ShuttleShelter_A_Decor_Light` | 136 | Neon | #FFB65C | — |
| `MET_Place_ShuttleShelter_A_Decor_WoodDark` | 24 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Place_ShuttleShelter_A_Iron` | 36 | Metal | #2A2D33 | — |
| `MET_Place_ShuttleShelter_A_Sign_WoodLight` | 88 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Place_ShuttleShelter_A_Snow` | 260 | Snow | #F4F7FB | — |
| `MET_Place_ShuttleShelter_A_Stone` | 44 | Cobblestone | #8C8C88 | SurfaceAppearance `rustic_stone_wall_02` (1,50 m) |
| `MET_Place_ShuttleShelter_A_StopSign_WoodLight` | 24 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |
| `MET_Place_ShuttleShelter_A_Timber` | 96 | Wood | #4A3020 | — |
| `MET_Place_ShuttleShelter_A_WoodDark` | 76 | WoodPlanks | #6B4528 | SurfaceAppearance `wood_plank_wall` (2,33 m) |
| `MET_Place_ShuttleShelter_A_WoodLight` | 144 | Wood | #8A5A34 | SurfaceAppearance `rough_wood` (1,00 m) |

Pièces nommées pour le code :
- Panneaux **vierges** : horaires `…_Sign_WoodLight` (repère `Timetable`, côté gauche) et plan (`Map`, mur du fond) ; poteau d'arrêt `…_StopSign_WoodLight` (pictogramme du jeu, repère `StopSign`).
- Visiteurs qui attendent : `Wait_1` à `_3` (assis sur le banc) ; bord du trottoir où s'arrête la navette : `Stop` (regard le long de la route, +X Roblox).
- Couche **`Decor`** (cachée par la finition ; niveau 7 de l'arche, `StopShelter`) : lanterne sous l'avant-toit (`Lights_1`, 1 PointLight), guirlande d'avant-toit, 2 petits sapins en bac. Poubelle : `MET_KitStreet_Bin_Wood` existant.

Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :

| Repère | Position (x ; y ; z) | Orientation |
|---|---|---|
| `Timetable` | (5,55 ; 5,00 ; -0,30) | LookVector (0 ; 0 ; -1) |
| `Map` | (-2,60 ; 5,60 ; 1,55) | LookVector (0 ; 0 ; -1) |
| `Lights_1` | (0,00 ; 6,65 ; -2,00) | — |
| `StopSign` | (8,00 ; 6,10 ; -1,00) | LookVector (0 ; 0 ; -1) |
| `Wait_1` | (-3,00 ; 2,30 ; 1,10) | LookVector (0 ; 0 ; -1) |
| `Wait_2` | (-0,50 ; 2,30 ; 1,10) | LookVector (0 ; 0 ; -1) |
| `Wait_3` | (2,00 ; 2,30 ; 1,10) | LookVector (0 ; 0 ; -1) |
| `Stop` | (0,00 ; 0,00 ; -9,50) | LookVector (1 ; 0 ; 0) |

Collisions : dossier `Colliders`, 7 Parts invisibles (Floor, Back, SideL, Bench, Post_R, Post_L, StopPost) ; aucune MeshPart ne collisionne.

## Inventaire de l'existant (assets/ et fiches d'import)

| Élément de la planche | Existant (fichier, modèle) | État d'import | Ressemble à la planche ? | Décision |
|---|---|---|---|---|
| Café (planche 230 : chalet en rondins sur soubassement de pierre, balcon, terrasse à balustres et escaliers, tonneaux, bûches) | `MET_Heritage_Buvette_Ruin` → `MET_Building_Cafe_L1` / `_L2` (`assets/models/buildings/cafe_l1.fbx`, `cafe_l2.fbx`), `MET_Village_Cafe` (`village/cafe.fbx`) | Café L1/L2 : fiches 2026-12-07 (P2) ; vieille buvette : `Heritage` | Proche (chalet bois, terrasse) ; il manque le soubassement de pierre visible, le balcon à l'étage et les escaliers de la terrasse | **Gardé** (plan précis : le café est le vestige réparé) ; à reprendre plus tard si le créateur veut coller à 230 (lot à part) |
| Guichet (planche 230 : cabane en planches sur socle de pierre, vitrine à 3 vitres, enseigne sur le toit, barrières de file) | `MET_Building_Counter_L1` (`kit_debut/counter_l1.fbx`), `MET_Building_TicketBooth_A`, file `MET_Lift_QueueBarrier_A` | Counter_L1 : fiche `import-debut-2026-12-10` (généré) ; TicketBooth : P1, importé | Oui (cabane à guichet, toit enneigé, vitrine) | **Gardé** |
| Grand sapin décoré, cadeaux | `MET_Village_Tree` (`village/tree.fbx`, 2 466 tris, 19 MeshParts, ampoules cubiques) ; `MET_Tree_Fir_L` | Village_Tree : fiche du 2026-12-08, généré | **Non** (ampoules en cubes, pas de ruban, socle de pierre) | **Nouveau** `MET_Place_BigTree_A` |
| Feu de camp + bancs en rondins | `MET_KitV_Brasero`, `MET_Decor_Bench_A`, `MET_KitV_Bench_Wood`, `MET_Prop_LogHorse_A`, `MET_Forest_Log_Fallen` | Kit village : 86 envoyés et approuvés (2026-12-09) | Non (brasero et bancs de rue) | **Nouveau** `MET_Place_Campfire_A` + `MET_Place_LogBench_A` |
| Buvette (planche 230 : comptoir ouvert, étagères à bouteilles, 4 tabourets, tonneaux, lanterne, appentis) | `MET_Bld_MulledWine_A` (`buildings/mulled_wine.fbx`, importé P8, Asset 96143200500462) et `_look2` | Importé dans Studio (v184) | **Non** (cabane fermée à bandeau rouge, toit d'ardoise) | **Nouveau** `MET_Place_Buvette_A` ; le stand de vin chaud reste pour la famille Shop |
| Tonneaux | `MET_Prop_Barrel_A` (scan, 680 tris) | Kit village props | Oui | Gardé pour les packs ; la buvette a ses propres tonneaux légers (≈ 90 tris) |
| Départ du téléski au fond | `MET_Lift_TBarStation_Bottom_Look1` (`kit_debut`), file `MET_Lift_QueueBarrier_A` | Kit début | Oui | Gardé (lot 1 : ligne fixe) |
| Abri de navette (quai) | aucun (navettes : lot « navette » séparé, fiche `import-debut-navette-…`) | — | — | **Nouveau** `MET_Place_ShuttleShelter_A` |
| Barrières en bois | `MET_KitV_Fence_Rail_8` (2 lisses, neige), `MET_KitV_Fence_Gate_4`, `MET_Decor_SnowFenceWood_A` | Kit village : envoyé et approuvé | Oui (lisses de bois enneigées) | **Gardé** : posées par la Config en ligne |
| Sapins autour | `MET_Tree_Fir_S/M/L`, `MET_Tree_FirSnow_A/B`, `kit_vegetation` | Importés | Oui | Gardés |
| Lampadaires, poubelle, rochers | `MET_KitStreet_Lamp_Alpine`, `MET_KitStreet_Bin_Wood`, `kit_forest` | Importés | Oui | Gardés |
| Arche | `MET_Landmark_WelcomeArch_A` (31 × 22 studs, 828 tris) | Importé | Non (la planche 214 case 9) | **Nouveau** `MET_Landmark_WelcomeArch_B` (fiche `import-debut-arche-…`) |

Le contenu réel de `ReplicatedStorage.MET_Assets` dans le place n'a **pas** été relu (pas d'accès à Studio pour l'agent Art) : la colonne « État d'import » vient des fiches de `docs/reports`. À confirmer par le Studio Director avant l'intégration.

## Pose sur la place (plan précis du Lead, §2 ; mètres de jeu × 2,5 = studs ; +X à gauche en regardant la montagne)

- `MET_Place_BigTree_A` : (20 ; −60), au centre de la place, sur l'axe ; rayon réel 6,1 studs (≤ 6,25 = 2,5 m) avec les cadeaux ; hauteur ≈ 33 studs (9 m) avec l'étoile.
- `MET_Place_Campfire_A` : (13 ; −63) ; rayon ≤ 7,5 studs (3 m) avec les **2 bancs** ; tourner le modèle pour que le côté ouvert (+X local) regarde le sapin (cran 0 : les bancs sont côté −X, vers la buvette).
- `MET_Place_Buvette_A` : (−7 ; −60), **cran 18** (façade vers la place, +X) ; emprise mesurée ci-dessus, dans la réserve de 9 × 7 m (22,5 × 17,5 studs).
- `MET_Place_ShuttleShelter_A` : au repère `Shelter` du quai `MET_Place_ShuttleQuay_A` (x = 8 m, sur le trottoir), façade vers la voie (cran 0 : façade vers −Z) ; emprise mesurée ci-dessus (profondeur ≤ 5,5 studs du trottoir).
- `MET_Place_LogBench_A` : libre (packs « feu de camp », « arrêt décoré », bord de place).
- Contrôle d'emprise réel à faire par le Lead avec son script de contrôle du plan précis.

## Monde vivant (DEC-103) : ce que le code peut brancher

- Feu : Fire ou ParticleEmitter à `Fire`, PointLight orangée (Range 16) ; fumée à `Smoke_1` ; crépitement (son) ; PNJ assis aux `Seat_*` avec une tasse.
- Sapin : allumage en cascade des 3 groupes puis de l'étoile ; 1 PointLight à `Star`.
- Buvette : fumée du poêle (`Smoke_1`), vapeur (`Steam`), vendeur `Vendor`, clients `Order_*`, son de tasses.
- Abri : visiteurs qui attendent (`Wait_*`), lanterne `Lights_1` le soir.
- Au plus 1 lumière par modèle le jour, 2 le soir (budget PS5/mobile, Art Bible §55.3) ; flammes et scintillements figés en « réduire les mouvements ».

## Checklist d'import (Studio Director, DEC-025, après accord)

1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.
2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets.Place`) :
   - `FinishImport { name = "MET_Place_BigTree_A", folder = "Place", x = 11.87, y = 33.8, z = 11.97, parts = 12 }`
   - `FinishImport { name = "MET_Place_Campfire_A", folder = "Place", x = 13.43, y = 2.95, z = 12.72, parts = 7 }`
   - `FinishImport { name = "MET_Place_LogBench_A", folder = "Place", x = 6.4, y = 2.59, z = 1.56, parts = 3 }`
   - `FinishImport { name = "MET_Place_Buvette_A", folder = "Place", x = 25.39, y = 14.63, z = 16.79, parts = 11 }`
   - `FinishImport { name = "MET_Place_ShuttleShelter_A", folder = "Place", x = 18.3, y = 11.4, z = 8.33, parts = 14 }`
3. Sélectionner le ou les Models, coller `tools/blender/finish_debut_place_studio.luau` ; sortie attendue : une ligne `[MET] <nom> : n SurfaceAppearance, n Parts de collision, n repères…` par modèle.
4. Palette : les clés du village `Cream`, `Ice`, `Rope`, `PaintBlue`, `Water` ne sont pas dans la copie Studio `tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table `EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.
5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).

## Limites

- Rien n'est importé ni envoyé ; aucune capture Studio (qualités haute et basse, éclairage Realistic, à faire à l'import après le « oui » du créateur pour ce lot).
- Les flammes sont des cônes Neon fixes : le vrai feu animé vient du code (ParticleEmitter / Fire).
- La planche montre des tasses et bouteilles en détail : ici des cylindres simples (lisibles de loin seulement).
- Le café, le guichet, les barrières et la gare du téléski ne sont pas refaits (existants gardés).
- Occlusion ambiante non cuite ; neige en matière Snow (pas de texture).

## Résultat de l'import (Studio Director, 2026-12-11 vers 05:50 heure de Paris, accord du créateur : « c'est parfait comme ça »)

Statut : **importé dans Studio** (MET_Sandbox, version du place 552). Pas encore vérifié en jeu (le code du nouveau début est derrière `Features.NewStart = false`).

Envoi Open Cloud `POST /assets/v1/assets`, type Model, créateur 12118595570, un seul envoi par FBX ; tous **Approved**. Insertion par `InsertService:LoadAsset` dans `MET_ImportStaging` (vide après), `FinishImport` (± 2 %), puis finition : le corps des scripts `finish_*_studio.luau` étant identique, il est rangé une fois dans `ServerStorage.DevTools.FinishKit` et appelé avec la table SPECS du lot (Selection non utilisée).

| Modèle | Asset ID | Taille après FinishImport | MeshParts | Finition |
|---|---|---|---|---|
| `MET_Place_BigTree_A` → Place | 100601439694516 | 11,87 × 33,80 × 11,97 | 12 / 12 | 0 SA, 2 collisions, 5 repères |
| `MET_Place_Campfire_A` → Place | 112862924568787 | 13,43 × 2,95 × 12,72 | 7 / 7 | 1 SA, 3 collisions, 6 repères |
| `MET_Place_LogBench_A` → Place | 95660955242682 | 6,40 × 2,59 × 1,56 | 3 / 3 | 1 SA, 1 collision, 2 repères |
| `MET_Place_Buvette_A` → Place | 98377738899860 | 25,38 × 14,63 × 16,79 | 11 / 11 | 3 SA, 12 collisions, 11 repères |
| `MET_Place_ShuttleShelter_A` → Place | 138152408097214 | 18,30 × 11,40 × 8,33 | 14 / 14 | 6 SA, 7 collisions, 8 repères, 5 pièces `Decor` cachées |

Dossier créé : `ReplicatedStorage.MET_Assets.Place`. Captures : `import-debut-studio-arche-2026-12-11.jpg`, `import-debut-studio-navettes-2026-12-11.jpg` (au fond).
