# Liste d'import de la phase 3 (3D Importer, à faire par le propriétaire)

Propriétaire : art-blender-artist · Généré par `tools/blender/make_import_list.py` depuis `assets/models/catalog.json` (ne pas éditer à la main : relancer le script) · Décision D7 : aucun upload automatique, c'est toi qui importes.

**73 objets** en **12 lots** de 3 à 8. Compte environ 2 minutes par objet, 10 à 15 minutes par lot. Tu peux t'arrêter après n'importe quel lot : chaque lot est utile seul. Statut de chaque objet aujourd'hui : **exporté et relu dans Blender, pas encore importé**.

## 0. Une seule fois, avant le premier lot

1. Ouvre la place **MET_Sandbox** (la place de test). Jamais une place publiée en production.
2. Dans l'Explorateur : clic droit sur **ReplicatedStorage** → Insérer un objet → **Folder**. Nomme-le `MET_Assets`.
3. Dans `MET_Assets`, crée de la même façon dix dossiers : `Buildings`, `Lift`, `Signage`, `Vegetation`, `Decor`, `Nature`, `Equipment`, `Horizon`, `Cliffs`, `Landmarks`.
   - **Ne mets jamais** `MET_Assets` dans `ReplicatedStorage.Shared` : ce dossier est géré par Rojo et serait effacé à la synchronisation. Directement sous `ReplicatedStorage`, il ne risque rien.
4. Ouvre la **barre de commande** : onglet Affichage → Barre de commande (Command Bar).
5. Ouvre le fichier `tools/blender/apply_palette_studio.luau` dans VS Code : tu copieras tout son contenu à chaque lot (il pose les matières, les couleurs, l'ancrage et les collisions).

## 1. Réglages du 3D Importer (les mêmes pour tous les objets)

Les noms exacts peuvent varier selon la version et la langue de Studio. Seul le premier réglage a été vérifié sur le banc ; les autres sont ceux attendus.

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Unité du fichier (Scale Unit) | **Mètre** (affiché « **Compteur** » dans Studio en français) | vérifié sur le banc : taille exacte à 0,1 % près |
| Fusionner les maillages (Merge Meshes) | **décoché** | une pièce par matière, sinon les couleurs ne peuvent pas être posées |
| Ancré (Anchored) | **coché** si la case existe | sinon l'objet tombe ; le script de palette ancre tout de toute façon |
| Importer seulement comme modèle (Import Only As Model) | **coché** | on veut un Model simple |
| Insérer dans Workspace | **coché** | on le range ensuite dans `MET_Assets` |
| Utiliser la position de la scène (Insert Using Scene Position) | **décoché** | l'objet arrive devant la caméra |
| Avant / Haut du monde (World Forward / World Up) | **par défaut** (Front / Top) | le FBX porte déjà ses axes |
| Rig, animation, lumières | aucun | objets fixes |

## 2. Les 6 gestes pour chaque objet

1. Onglet **Accueil** → **Importer 3D** → choisis le fichier `.fbx` indiqué (dossier du projet, sous-dossier `assets\models\...`).
2. Vérifie les réglages du tableau ci-dessus → **Importer**.
3. Le Model importé porte le nom du fichier (par exemple `cafe_l1`) : **renomme-le** avec le *nom final* indiqué (par exemple `MET_Building_Cafe_L1`). Ne renomme pas les pièces à l'intérieur.
4. **Glisse-le** dans le dossier indiqué (`ReplicatedStorage > MET_Assets > ...`).
5. Coche la case de l'objet dans cette liste.
6. À la fin du lot : sélectionne **tous les Models du lot** (Ctrl + clic dans l'Explorateur), colle le contenu de `apply_palette_studio.luau` dans la barre de commande, Entrée. Message attendu : `[MET] Palette appliquée à N MeshPart(s) ; sans clé reconnue : 0`. Puis **Ctrl + S** pour enregistrer la place.

Contrôle de fin de lot (facultatif mais utile) : colle cette ligne dans la barre de commande et envoie-moi ce qu'elle affiche dans la Sortie (Output) ; je compare chaque taille à la liste (tolérance ± 2 %) :

```lua
for _, m in game:GetService("ReplicatedStorage").MET_Assets:GetDescendants() do if m:IsA("Model") then local s = m:GetExtentsSize() print(string.format("MET_SIZE %s %.2f x %.2f x %.2f", m.Name, s.X, s.Y, s.Z)) end end
```

Taille attendue = X × Y (hauteur) × Z, en studs. Le jeu lira les modèles à l'adresse `ReplicatedStorage.MET_Assets.<Dossier>.<Nom final>` (chemin proposé au Lead Luau).

## Lot 1 — Téléski (5 objets)

*Le premier objet du jeu : la remontée.*

- [ ] **Téléski, gare aval (motrice)** — fichier `assets/models/lift/lift_station_bottom.fbx` → nom final `MET_Lift_StationBottom_A` → dossier `MET_Assets.Lift` — taille attendue **21,54 × 23,54 × 17,50** studs, 14 pièces.
- [ ] **Téléski, gare amont (retour et tension)** — fichier `assets/models/lift/lift_station_top.fbx` → nom final `MET_Lift_StationTop_A` → dossier `MET_Assets.Lift` — taille attendue **21,79 × 22,21 × 19,21** studs, 12 pièces.
- [ ] **Téléski, pylône** — fichier `assets/models/lift/lift_pylon.fbx` → nom final `MET_Lift_Pylon_A` → dossier `MET_Assets.Lift` — taille attendue **11,79 × 21,73 × 3,21** studs, 7 pièces.
- [ ] **Téléski, perche (archet) déployée** — fichier `assets/models/lift/lift_tbar_extended.fbx` → nom final `MET_Lift_TBar_Extended` → dossier `MET_Assets.Lift` — taille attendue **3,57 × 17,12 × 1,14** studs, 4 pièces. Remarque : sans collision (normal : la perche ne doit pas pousser les avatars).
- [ ] **Téléski, perche (archet) repliée** — fichier `assets/models/lift/lift_tbar_retracted.fbx` → nom final `MET_Lift_TBar_Retracted` → dossier `MET_Assets.Lift` — taille attendue **3,57 × 8,38 × 1,14** studs, 4 pièces. Remarque : sans collision (normal).

- [ ] Lot 1 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 2 — Bâtiments du prototype (5 objets)

*Location, café, caisse.*

- [ ] **Location de skis, niveau 1** — fichier `assets/models/buildings/rental_l1.fbx` → nom final `MET_Building_Rental_L1` → dossier `MET_Assets.Buildings` — taille attendue **19,29 × 17,07 × 13,80** studs, 14 pièces.
- [ ] **Location de skis, niveau 2** — fichier `assets/models/buildings/rental_l2.fbx` → nom final `MET_Building_Rental_L2` → dossier `MET_Assets.Buildings` — taille attendue **19,86 × 20,27 × 13,75** studs, 16 pièces.
- [ ] **Café, niveau 1** — fichier `assets/models/buildings/cafe_l1.fbx` → nom final `MET_Building_Cafe_L1` → dossier `MET_Assets.Buildings` — taille attendue **21,21 × 16,51 × 14,32** studs, 14 pièces.
- [ ] **Café, niveau 2** — fichier `assets/models/buildings/cafe_l2.fbx` → nom final `MET_Building_Cafe_L2` → dossier `MET_Assets.Buildings` — taille attendue **23,93 × 15,85 × 15,94** studs, 12 pièces.
- [ ] **Caisse à forfaits** — fichier `assets/models/buildings/ticket_booth.fbx` → nom final `MET_Building_TicketBooth_A` → dossier `MET_Assets.Buildings` — taille attendue **10,71 × 12,44 × 9,80** studs, 13 pièces.

- [ ] Lot 2 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 3 — Pistes (8 objets)

*Jalons, fanions, panneaux, départ et arrivée (on finit les pistes d'un coup : le portique de départ et le portique d'arrivée sont ajoutés à ce lot).*

- [ ] **Jalon de piste** — fichier `assets/models/signage/piste_marker.fbx` → nom final `MET_Sign_Marker_A` → dossier `MET_Assets.Signage` — taille attendue **0,90 × 5,96 × 0,43** studs, 3 pièces. Remarque : la partie bleue est la couleur « Accent » : le jeu la recolore selon la piste. Bleue après import = normal.
- [ ] **Fanion de piste** — fichier `assets/models/signage/piste_pennant.fbx` → nom final `MET_Sign_Pennant_A` → dossier `MET_Assets.Signage` — taille attendue **1,89 × 5,59 × 0,27** studs, 2 pièces. Remarque : fanion bleu après import = normal (couleur posée par le jeu).
- [ ] **Panneau de piste verte (cercle)** — fichier `assets/models/signage/sign_piste_green.fbx` → nom final `MET_Sign_Piste_Green` → dossier `MET_Assets.Signage` — taille attendue **2,07 × 6,87 × 0,41** studs, 4 pièces.
- [ ] **Panneau de piste bleue (carré)** — fichier `assets/models/signage/sign_piste_blue.fbx` → nom final `MET_Sign_Piste_Blue` → dossier `MET_Assets.Signage` — taille attendue **2,07 × 6,87 × 0,41** studs, 4 pièces.
- [ ] **Panneau de piste rouge (triangle)** — fichier `assets/models/signage/sign_piste_red.fbx` → nom final `MET_Sign_Piste_Red` → dossier `MET_Assets.Signage` — taille attendue **2,07 × 6,87 × 0,41** studs, 4 pièces.
- [ ] **Panneau de piste noire (losange)** — fichier `assets/models/signage/sign_piste_black.fbx` → nom final `MET_Sign_Piste_Black` → dossier `MET_Assets.Signage` — taille attendue **2,07 × 6,87 × 0,41** studs, 4 pièces.
- [ ] **Portique de départ de piste** (P4) — fichier `assets/models/signage/start_gate.fbx` → nom final `MET_Sign_StartGate_A` → dossier `MET_Assets.Signage` — taille attendue **21,07 × 12,50 × 1,79** studs, 5 pièces. Remarque : bandeau et fanions bleus après import = normal (couleur posée par le jeu).
- [ ] **Portique d'arrivée** (P2) — fichier `assets/models/signage/finish_arch.fbx` → nom final `MET_Sign_FinishArch_A` → dossier `MET_Assets.Signage` — taille attendue **22,50 × 14,89 × 2,86** studs, 5 pièces.

- [ ] Lot 3 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 4 — Sapins et mobilier du prototype (5 objets)

*Fin des objets P1.*

- [ ] **Sapin, petit (3 m)** — fichier `assets/models/vegetation/fir_s.fbx` → nom final `MET_Tree_Fir_S` → dossier `MET_Assets.Vegetation` — taille attendue **5,77 × 10,96 × 6,01** studs, 3 pièces.
- [ ] **Sapin, moyen (5 m, référence du jeu)** — fichier `assets/models/vegetation/fir_m.fbx` → nom final `MET_Tree_Fir_M` → dossier `MET_Assets.Vegetation` — taille attendue **10,64 × 18,11 × 10,08** studs, 3 pièces.
- [ ] **Sapin, grand (8 m)** — fichier `assets/models/vegetation/fir_l.fbx` → nom final `MET_Tree_Fir_L` → dossier `MET_Assets.Vegetation` — taille attendue **14,41 × 28,82 × 14,62** studs, 3 pièces.
- [ ] **Banc alpin** — fichier `assets/models/decor/bench.fbx` → nom final `MET_Decor_Bench_A` → dossier `MET_Assets.Decor` — taille attendue **5,57 × 2,95 × 2,02** studs, 3 pièces.
- [ ] **Lampadaire alpin** — fichier `assets/models/decor/lamp.fbx` → nom final `MET_Decor_Lamp_A` → dossier `MET_Assets.Decor` — taille attendue **1,57 × 12,21 × 1,57** studs, 3 pièces.

- [ ] Lot 4 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 5 — Horizon : les cinq sommets (5 objets)

*La sensation d'horizon.*

- [ ] **Sommet lointain A : corne pyramidale** (P3) — fichier `assets/models/horizon/peak_a.fbx` → nom final `MET_Horizon_Peak_A` → dossier `MET_Assets.Horizon` — taille attendue **1785,71 × 1264,29 × 1785,71** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Sommet lointain B : dôme glaciaire** (P3) — fichier `assets/models/horizon/peak_b.fbx` → nom final `MET_Horizon_Peak_B` → dossier `MET_Assets.Horizon` — taille attendue **1928,57 × 956,58 × 1928,57** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Sommet lointain C : crête dentelée** (P3) — fichier `assets/models/horizon/peak_c.fbx` → nom final `MET_Horizon_Peak_C` → dossier `MET_Assets.Horizon` — taille attendue **1928,57 × 1122,15 × 916,07** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Sommet lointain D : dents jumelles** (P3) — fichier `assets/models/horizon/peak_d.fbx` → nom final `MET_Horizon_Peak_D` → dossier `MET_Assets.Horizon` — taille attendue **1857,14 × 1156,75 × 1238,10** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Sommet lointain E : massif à épaule glaciaire** (P3) — fichier `assets/models/horizon/peak_e.fbx` → nom final `MET_Horizon_Peak_E` → dossier `MET_Assets.Horizon` — taille attendue **1928,57 × 1172,57 × 1285,71** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.

- [ ] Lot 5 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 6 — Horizon : rideaux, chaînes lointaines, falaises (6 objets)

*Le fond du décor.*

- [ ] **Rideau de montagnes d'horizon, module A** (P3) — fichier `assets/models/horizon/mountain_curtain_a.fbx` → nom final `MET_Horizon_Curtain_A` → dossier `MET_Assets.Horizon` — taille attendue **2000,00 × 862,10 × 500,00** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Rideau de montagnes d'horizon, module B** (P3) — fichier `assets/models/horizon/mountain_curtain_b.fbx` → nom final `MET_Horizon_Curtain_B` → dossier `MET_Assets.Horizon` — taille attendue **2000,00 × 793,96 × 500,00** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Chaîne lointaine A : cinq pics** (P3) — fichier `assets/models/horizon/far_range_a.fbx` → nom final `MET_Horizon_FarRange_A` → dossier `MET_Assets.Horizon` — taille attendue **2000,00 × 1049,72 × 464,29** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Chaîne lointaine B : trois pics larges** (P3) — fichier `assets/models/horizon/far_range_b.fbx` → nom final `MET_Horizon_FarRange_B` → dossier `MET_Assets.Horizon` — taille attendue **2000,00 × 1129,55 × 464,29** studs, 2 pièces. Remarque : géant (près de 2 000 studs) et sans collision : après l'import, sélectionne-le dans l'Explorateur et appuie sur F pour le voir en entier. Normal.
- [ ] **Falaise modulaire A** (P3) — fichier `assets/models/cliffs/cliff_a.fbx` → nom final `MET_Nature_Cliff_A` → dossier `MET_Assets.Cliffs` — taille attendue **42,86 × 43,63 × 28,40** studs, 2 pièces.
- [ ] **Falaise modulaire B** (P3) — fichier `assets/models/cliffs/cliff_b.fbx` → nom final `MET_Nature_Cliff_B` → dossier `MET_Assets.Cliffs` — taille attendue **42,86 × 44,28 × 27,20** studs, 2 pièces.

- [ ] Lot 6 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 7 — Sécurité des pistes (8 objets)

*Filets, barrières, balisage.*

- [ ] **Barrière d'aire d'arrivée, module 4 m** (P4) — fichier `assets/models/signage/finish_fence.fbx` → nom final `MET_Sign_FinishFence_A` → dossier `MET_Assets.Signage` — taille attendue **15,36 × 4,07 × 1,61** studs, 6 pièces. Remarque : bâche bleue après import = normal (couleur posée par le jeu).
- [ ] **Filet de sécurité rouge, module 5 m** (P2) — fichier `assets/models/decor/safety_net.fbx` → nom final `MET_Decor_SafetyNet_A` → dossier `MET_Assets.Decor` — taille attendue **18,21 × 7,68 × 0,43** studs, 3 pièces.
- [ ] **Matelas de protection de pylône** (P4) — fichier `assets/models/lift/pylon_pad.fbx` → nom final `MET_Lift_PylonPad_A` → dossier `MET_Assets.Lift` — taille attendue **3,11 × 7,36 × 3,11** studs, 4 pièces. Remarque : le bas du modèle est à 1,07 stud au-dessus du sol (il se pose sur le socle du pylône) : normal.
- [ ] **Filet à neige orange, module 4 m** (P2) — fichier `assets/models/decor/snow_fence_mesh.fbx` → nom final `MET_Decor_SnowFenceMesh_A` → dossier `MET_Assets.Decor` — taille attendue **14,29 × 4,82 × 1,79** studs, 3 pièces.
- [ ] **Ganivelle (clôture à neige en bois), module 4 m** (P2) — fichier `assets/models/decor/snow_fence_wood.fbx` → nom final `MET_Decor_SnowFenceWood_A` → dossier `MET_Assets.Decor` — taille attendue **14,29 × 5,18 × 2,50** studs, 4 pièces.
- [ ] **Piquets de balisage (zone fermée), lot de 3 avec cordelette** (P2) — fichier `assets/models/signage/stake_set.fbx` → nom final `MET_Sign_Stakes_A` → dossier `MET_Assets.Signage` — taille attendue **8,82 × 4,43 × 0,25** studs, 3 pièces.
- [ ] **Porte de slalom (piquets et banderole)** (P2) — fichier `assets/models/signage/slalom_gate.fbx` → nom final `MET_Sign_SlalomGate_A` → dossier `MET_Assets.Signage` — taille attendue **5,15 × 6,43 × 0,15** studs, 2 pièces.
- [ ] **Poteau directionnel (3 flèches à pastille de couleur)** (P2) — fichier `assets/models/signage/signpost.fbx` → nom final `MET_Sign_Directions_A` → dossier `MET_Assets.Signage` — taille attendue **5,95 × 9,36 × 4,52** studs, 7 pièces.

- [ ] Lot 7 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 8 — Accueil et file d'attente (6 objets)

*L'entrée de la station et le départ du téléski.*

- [ ] **Arche d'accueil de la station** (P4) — fichier `assets/models/landmarks/welcome_arch.fbx` → nom final `MET_Landmark_WelcomeArch_A` → dossier `MET_Assets.Landmarks` — taille attendue **31,07 × 22,21 × 5,89** studs, 9 pièces.
- [ ] **File d'attente : barrière à sangle, module 2 m** (P4) — fichier `assets/models/lift/queue_barrier.fbx` → nom final `MET_Lift_QueueBarrier_A` → dossier `MET_Assets.Lift` — taille attendue **8,29 × 3,14 × 1,14** studs, 4 pièces.
- [ ] **File d'attente : portillon de contrôle des forfaits** (P4) — fichier `assets/models/lift/queue_gate.fbx` → nom final `MET_Lift_QueueGate_A` → dossier `MET_Assets.Lift` — taille attendue **5,37 × 4,05 × 3,57** studs, 6 pièces.
- [ ] **File d'attente : tapis d'embarquement** (P4) — fichier `assets/models/lift/queue_mat.fbx` → nom final `MET_Lift_QueueMat_A` → dossier `MET_Assets.Lift` — taille attendue **4,29 × 0,14 × 10,71** studs, 2 pièces. Remarque : très plat (0,14 stud) : normal, c'est un tapis.
- [ ] **Cabane des pisteurs-secouristes** (P2) — fichier `assets/models/buildings/patrol_hut.fbx` → nom final `MET_Building_PatrolHut_A` → dossier `MET_Assets.Buildings` — taille attendue **14,14 × 19,94 × 12,90** studs, 10 pièces.
- [ ] **Mât et drapeau de la station** (P2) — fichier `assets/models/decor/flag_pole.fbx` → nom final `MET_Decor_FlagPole_A` → dossier `MET_Assets.Decor` — taille attendue **6,39 × 22,57 × 1,79** studs, 5 pièces.

- [ ] Lot 8 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 9 — Repères d'altitude (6 objets)

*Chapelle, tour, sommet.*

- [ ] **Chapelle d'alpage à clocher** (P4) — fichier `assets/models/landmarks/chapel.fbx` → nom final `MET_Landmark_Chapel_A` → dossier `MET_Assets.Landmarks` — taille attendue **15,32 × 33,21 × 23,32** studs, 10 pièces.
- [ ] **Tour d'observation en bois** (P4) — fichier `assets/models/landmarks/watchtower.fbx` → nom final `MET_Landmark_Watchtower_A` → dossier `MET_Assets.Landmarks` — taille attendue **10,71 × 28,64 × 16,58** studs, 8 pièces.
- [ ] **Cairn de pierres** (P4) — fichier `assets/models/landmarks/cairn.fbx` → nom final `MET_Landmark_Cairn_A` → dossier `MET_Assets.Landmarks` — taille attendue **3,98 × 4,08 × 3,74** studs, 3 pièces.
- [ ] **Station météo et webcam du sommet** (P4) — fichier `assets/models/equipment/weather_station.fbx` → nom final `MET_Equip_WeatherStation_A` → dossier `MET_Assets.Equipment` — taille attendue **4,18 × 16,61 × 3,44** studs, 7 pièces.
- [ ] **Panneau de risque d'avalanche et drapeau à damier** (P4) — fichier `assets/models/signage/avalanche_sign.fbx` → nom final `MET_Sign_Avalanche_A` → dossier `MET_Assets.Signage` — taille attendue **9,11 × 11,50 × 1,60** studs, 8 pièces.
- [ ] **Sapin de limite des arbres, couché par le vent (6 m)** (P2) — fichier `assets/models/vegetation/fir_treeline.fbx` → nom final `MET_Tree_FirTreeline_A` → dossier `MET_Assets.Vegetation` — taille attendue **6,71 × 21,68 × 7,14** studs, 3 pièces.

- [ ] Lot 9 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 10 — Nature (8 objets)

*Rochers, souches, sapin enneigé.*

- [ ] **Rocher moyen** (P2) — fichier `assets/models/nature/rock_a.fbx` → nom final `MET_Nature_Rock_A` → dossier `MET_Assets.Nature` — taille attendue **5,32 × 3,15 × 4,48** studs, 2 pièces.
- [ ] **Petit rocher** (P2) — fichier `assets/models/nature/rock_b.fbx` → nom final `MET_Nature_Rock_B` → dossier `MET_Assets.Nature` — taille attendue **2,16 × 1,23 × 1,98** studs, 2 pièces.
- [ ] **Gros bloc** (P2) — fichier `assets/models/nature/rock_c.fbx` → nom final `MET_Nature_Rock_C` → dossier `MET_Assets.Nature` — taille attendue **10,32 × 7,43 × 8,47** studs, 2 pièces.
- [ ] **Dalle rocheuse plate** (P2) — fichier `assets/models/nature/rock_d.fbx` → nom final `MET_Nature_Rock_D` → dossier `MET_Assets.Nature` — taille attendue **8,14 × 2,04 × 5,36** studs, 2 pièces.
- [ ] **Aiguille rocheuse** (P2) — fichier `assets/models/nature/rock_e.fbx` → nom final `MET_Nature_Rock_E` → dossier `MET_Assets.Nature` — taille attendue **3,52 × 8,93 × 3,21** studs, 2 pièces.
- [ ] **Souche coupée enneigée** (P2) — fichier `assets/models/nature/stump_a.fbx` → nom final `MET_Nature_Stump_A` → dossier `MET_Assets.Nature` — taille attendue **3,72 × 2,07 × 3,56** studs, 3 pièces.
- [ ] **Chandelle brisée et bûche** (P2) — fichier `assets/models/nature/stump_b.fbx` → nom final `MET_Nature_Stump_B` → dossier `MET_Assets.Nature` — taille attendue **3,92 × 3,93 × 7,96** studs, 4 pièces.
- [ ] **Sapin lourdement enneigé (4,5 m)** (P2) — fichier `assets/models/vegetation/fir_snow_a.fbx` → nom final `MET_Tree_FirSnow_A` → dossier `MET_Assets.Vegetation` — taille attendue **8,97 × 16,32 × 9,39** studs, 4 pièces.

- [ ] Lot 10 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 11 — Terrasses et village (8 objets)

*Mobilier d'ambiance.*

- [ ] **Jeune sapin à demi enfoui (1,6 m)** (P2) — fichier `assets/models/vegetation/fir_snow_b.fbx` → nom final `MET_Tree_FirSnow_B` → dossier `MET_Assets.Vegetation` — taille attendue **5,47 × 5,96 × 5,50** studs, 3 pièces.
- [ ] **Parasol de terrasse** (P2) — fichier `assets/models/decor/parasol.fbx` → nom final `MET_Decor_Parasol_A` → dossier `MET_Assets.Decor` — taille attendue **9,71 × 9,36 × 9,71** studs, 5 pièces.
- [ ] **Transat de terrasse** (P2) — fichier `assets/models/decor/deckchair.fbx` → nom final `MET_Decor_Deckchair_A` → dossier `MET_Assets.Decor` — taille attendue **2,29 × 2,64 × 4,26** studs, 3 pièces.
- [ ] **Poubelle habillée de bois** (P2) — fichier `assets/models/decor/trash_bin.fbx` → nom final `MET_Decor_TrashBin_A` → dossier `MET_Assets.Decor` — taille attendue **2,07 × 3,72 × 2,07** studs, 4 pièces.
- [ ] **Râtelier à skis garni** (P2) — fichier `assets/models/decor/ski_rack.fbx` → nom final `MET_Decor_SkiRack_A` → dossier `MET_Assets.Decor` — taille attendue **8,93 × 5,94 × 2,07** studs, 9 pièces.
- [ ] **Borne lumineuse de cheminement** (P2) — fichier `assets/models/decor/bollard_light.fbx` → nom final `MET_Decor_BollardLight_A` → dossier `MET_Assets.Decor` — taille attendue **0,93 × 3,07 × 0,93** studs, 3 pièces.
- [ ] **Tas de bois sous abri** (P2) — fichier `assets/models/decor/woodpile.fbx` → nom final `MET_Decor_Woodpile_A` → dossier `MET_Assets.Decor` — taille attendue **7,86 × 5,25 × 3,18** studs, 5 pièces.
- [ ] **Bonhomme de neige** (P2) — fichier `assets/models/decor/snowman.fbx` → nom final `MET_Decor_Snowman_A` → dossier `MET_Assets.Decor` — taille attendue **5,24 × 6,64 × 3,00** studs, 5 pièces.

- [ ] Lot 11 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Lot 12 — Derniers objets (3 objets)

*Luges et canon à neige.*

- [ ] **Luge en bois** (P2) — fichier `assets/models/decor/sled_wood.fbx` → nom final `MET_Decor_SledWood_A` → dossier `MET_Assets.Decor` — taille attendue **1,64 × 0,94 × 4,97** studs, 3 pièces.
- [ ] **Luge pelle en plastique rouge** (P2) — fichier `assets/models/decor/sled_plastic.fbx` → nom final `MET_Decor_SledPlastic_A` → dossier `MET_Assets.Decor` — taille attendue **1,54 × 0,45 × 2,62** studs, 2 pièces.
- [ ] **Canon à neige (ventilateur sur châssis)** (P2) — fichier `assets/models/equipment/snow_cannon.fbx` → nom final `MET_Equip_SnowCannon_A` → dossier `MET_Assets.Equipment` — taille attendue **5,14 × 9,30 × 7,53** studs, 6 pièces.

- [ ] Lot 12 : palette appliquée (« sans clé reconnue : 0 »), place enregistrée.

## Si quelque chose cloche

| Ce que tu vois | Cause probable | Que faire |
|---|---|---|
| L'objet est environ **3,6 fois trop petit** | unité laissée sur « Stud » | Ctrl + Z, réimporter avec l'unité **Mètre / Compteur** |
| L'objet est **100 fois** trop grand ou trop petit | unité « Centimètre » ou autre | réimporter en **Mètre / Compteur** |
| L'objet est **couché** sur le côté ou **à l'envers** | réglage Avant / Haut du monde modifié | remettre les valeurs par défaut et réimporter ; si ça persiste, ne pas le tourner à la main : me le signaler |
| La façade (porte, vitrine) est **à l'arrière** | orientation | ne rien corriger à la main : me le signaler (la façade doit être du côté avant du modèle, −Z de Roblox) |
| Tout est **gris plastique** | script de palette pas encore lancé | sélectionner le Model, relancer `apply_palette_studio.luau` |
| Message « sans clé reconnue : N » avec N > 0 | une pièce a été renommée (par exemple `..._Snow.001`) | m'envoyer les lignes `Clé de palette inconnue` de la Sortie |
| **Une seule pièce** au lieu de plusieurs | « Fusionner les maillages » était coché | supprimer, réimporter case décochée |
| L'objet **tombe** au lancement du jeu | pas ancré | relancer le script de palette (il ancre tout) |
| Une montagne d'horizon a des **trous** vue de derrière | normal : le dos est ouvert pour économiser | la tourner face au joueur |
| Jalon, fanion, portique de départ, barrière d'arrivée **bleus** | normal : couleur « Accent » | le jeu posera la couleur de la piste |
| La **couleur** d'une pièce semble fausse | palette appliquée à un autre modèle | relancer le script sur ce Model seul ; sinon m'envoyer une capture |
| Le dossier `MET_Assets` a **disparu** après Rojo | il était dans `ReplicatedStorage.Shared` | le recréer directement sous `ReplicatedStorage` |
| Avertissement de triangles à l'import | ne devrait pas arriver (le plus lourd fait 2574 triangles, limite Roblox 20 000 par pièce) | me le signaler |

## Note sur l'échelle (décision du Lead Luau en cours)

Les modèles sont calés sur l'**avatar Roblox** : 1 stud = 0,28 m, un avatar de 5 studs, une porte de 7 studs. Le jeu compte ses distances avec `Config/World.StudsPerMeter` (aujourd'hui 1).

- **Cas 1 : le Lead garde 1 mètre de jeu = 1 stud.** Rien ne change pour toi. Les distances du jeu (pistes, pylônes) restent « compressées » par rapport aux bâtiments, ce qui passe bien à l'œil autour de l'avatar.
- **Cas 2 : le Lead passe à une autre valeur** (par exemple 3,57 studs par mètre, l'échelle réelle de l'avatar). **L'import reste identique** (Mètre / « Compteur »), et on **ne redimensionne jamais** les bâtiments, remontées, panneaux ou sapins : ils restent à la taille de l'avatar. Seuls le terrain et les distances du jeu grandissent.
- Seule exception, dans les deux cas : les **montagnes d'horizon** (`MET_Assets.Horizon`) peuvent être agrandies ou réduites librement par le jeu, dans la limite Roblox de 2 048 studs par pièce et par axe.
- Si un jour on voulait agrandir tous les objets par rapport à l'avatar, ce serait une décision de direction artistique à te soumettre, et un réimport complet. Ce n'est pas proposé.

Total : 73 objets. Fiche détaillée de chaque objet : `assets/models/CATALOGUE.md` (colonne « Fiche »).
