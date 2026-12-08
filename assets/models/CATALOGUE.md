# Catalogue du kit visuel (généré par `tools/blender/build_assets.py` et `tools/blender/model_summit_chalet.py`)

Statut de tous les objets : **généré + exporté + FBX relu dans Blender** ; l'état d'import dans Studio est donné par chaque fiche.
Taille attendue dans Studio = X × Y (hauteur) × Z, en studs (1 stud = 0,28 m). Fiche détaillée : colonne « Fiche ». Après import : `tools/blender/apply_palette_studio.luau` (matières, couleurs, collisions).

## P1 — objets du prototype (21 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Café, niveau 1 | `MET_Building_Cafe_L1` | 1314 / 10000 | 14 | 21,21 × 16,51 × 14,32 | [cafe_l1_FICHE.md](buildings/cafe_l1_FICHE.md) | OK |
| Café, niveau 2 | `MET_Building_Cafe_L2` | 2180 / 10000 | 12 | 23,93 × 15,85 × 15,94 | [cafe_l2_FICHE.md](buildings/cafe_l2_FICHE.md) | OK |
| Location de skis, niveau 1 | `MET_Building_Rental_L1` | 1166 / 10000 | 14 | 19,29 × 17,07 × 13,8 | [rental_l1_FICHE.md](buildings/rental_l1_FICHE.md) | OK |
| Location de skis, niveau 2 | `MET_Building_Rental_L2` | 2136 / 10000 | 16 | 19,86 × 20,27 × 13,75 | [rental_l2_FICHE.md](buildings/rental_l2_FICHE.md) | OK |
| Caisse à forfaits | `MET_Building_TicketBooth_A` | 654 / 4000 | 13 | 10,71 × 12,44 × 9,8 | [ticket_booth_FICHE.md](buildings/ticket_booth_FICHE.md) | OK |
| Banc alpin | `MET_Decor_Bench_A` | 472 / 1200 | 3 | 5,57 × 2,95 × 2,02 | [bench_FICHE.md](decor/bench_FICHE.md) | OK |
| Lampadaire alpin | `MET_Decor_Lamp_A` | 280 / 1200 | 3 | 1,57 × 12,21 × 1,57 | [lamp_FICHE.md](decor/lamp_FICHE.md) | OK |
| Téléski, pylône | `MET_Lift_Pylon_A` | 632 / 1500 | 7 | 11,79 × 21,73 × 3,21 | [lift_pylon_FICHE.md](lift/lift_pylon_FICHE.md) | OK |
| Téléski, gare aval (motrice) | `MET_Lift_StationBottom_A` | 1020 / 10000 | 14 | 21,54 × 23,54 × 17,5 | [lift_station_bottom_FICHE.md](lift/lift_station_bottom_FICHE.md) | OK |
| Téléski, gare amont (retour et tension) | `MET_Lift_StationTop_A` | 832 / 10000 | 12 | 21,79 × 22,21 × 19,21 | [lift_station_top_FICHE.md](lift/lift_station_top_FICHE.md) | OK |
| Téléski, perche (archet) déployée | `MET_Lift_TBar_Extended` | 200 / 800 | 4 | 3,57 × 17,12 × 1,14 | [lift_tbar_extended_FICHE.md](lift/lift_tbar_extended_FICHE.md) | OK |
| Téléski, perche (archet) repliée | `MET_Lift_TBar_Retracted` | 200 / 600 | 4 | 3,57 × 8,38 × 1,14 | [lift_tbar_retracted_FICHE.md](lift/lift_tbar_retracted_FICHE.md) | OK |
| Jalon de piste | `MET_Sign_Marker_A` | 194 / 300 | 3 | 0,9 × 5,96 × 0,43 | [piste_marker_FICHE.md](signage/piste_marker_FICHE.md) | OK |
| Fanion de piste | `MET_Sign_Pennant_A` | 112 / 300 | 2 | 1,89 × 5,59 × 0,27 | [piste_pennant_FICHE.md](signage/piste_pennant_FICHE.md) | OK |
| Panneau de piste noire (losange) | `MET_Sign_Piste_Black` | 124 / 600 | 4 | 2,07 × 6,87 × 0,41 | [sign_piste_black_FICHE.md](signage/sign_piste_black_FICHE.md) | OK |
| Panneau de piste bleue (carré) | `MET_Sign_Piste_Blue` | 124 / 600 | 4 | 2,07 × 6,87 × 0,41 | [sign_piste_blue_FICHE.md](signage/sign_piste_blue_FICHE.md) | OK |
| Panneau de piste verte (cercle) | `MET_Sign_Piste_Green` | 220 / 600 | 4 | 2,07 × 6,87 × 0,41 | [sign_piste_green_FICHE.md](signage/sign_piste_green_FICHE.md) | OK |
| Panneau de piste rouge (triangle) | `MET_Sign_Piste_Red` | 116 / 600 | 4 | 2,07 × 6,87 × 0,41 | [sign_piste_red_FICHE.md](signage/sign_piste_red_FICHE.md) | OK |
| Sapin, grand (8 m) | `MET_Tree_Fir_L` | 468 / 1500 | 3 | 14,41 × 28,82 × 14,62 | [fir_l_FICHE.md](vegetation/fir_l_FICHE.md) | OK |
| Sapin, moyen (5 m, référence du jeu) | `MET_Tree_Fir_M` | 336 / 1200 | 3 | 10,64 × 18,11 × 10,08 | [fir_m_FICHE.md](vegetation/fir_m_FICHE.md) | OK |
| Sapin, petit (3 m) | `MET_Tree_Fir_S` | 270 / 1000 | 3 | 5,77 × 10,96 × 6,01 | [fir_s_FICHE.md](vegetation/fir_s_FICHE.md) | OK |

## P2 — ambiance de station (29 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Cabane des pisteurs-secouristes | `MET_Building_PatrolHut_A` | 728 / 6000 | 10 | 14,14 × 19,94 × 12,9 | [patrol_hut_FICHE.md](buildings/patrol_hut_FICHE.md) | OK |
| Borne lumineuse de cheminement | `MET_Decor_BollardLight_A` | 192 / 400 | 3 | 0,93 × 3,07 × 0,93 | [bollard_light_FICHE.md](decor/bollard_light_FICHE.md) | OK |
| Transat de terrasse | `MET_Decor_Deckchair_A` | 124 / 600 | 3 | 2,29 × 2,64 × 4,26 | [deckchair_FICHE.md](decor/deckchair_FICHE.md) | OK |
| Mât et drapeau de la station | `MET_Decor_FlagPole_A` | 236 / 800 | 5 | 6,39 × 22,57 × 1,79 | [flag_pole_FICHE.md](decor/flag_pole_FICHE.md) | OK |
| Parasol de terrasse | `MET_Decor_Parasol_A` | 156 / 600 | 5 | 9,71 × 9,36 × 9,71 | [parasol_FICHE.md](decor/parasol_FICHE.md) | OK |
| Filet de sécurité rouge, module 5 m | `MET_Decor_SafetyNet_A` | 474 / 1200 | 3 | 18,21 × 7,68 × 0,43 | [safety_net_FICHE.md](decor/safety_net_FICHE.md) | OK |
| Râtelier à skis garni | `MET_Decor_SkiRack_A` | 536 / 1500 | 9 | 8,93 × 5,94 × 2,07 | [ski_rack_FICHE.md](decor/ski_rack_FICHE.md) | OK |
| Luge pelle en plastique rouge | `MET_Decor_SledPlastic_A` | 188 / 400 | 2 | 1,54 × 0,45 × 2,62 | [sled_plastic_FICHE.md](decor/sled_plastic_FICHE.md) | OK |
| Luge en bois | `MET_Decor_SledWood_A` | 388 / 600 | 3 | 1,64 × 0,94 × 4,97 | [sled_wood_FICHE.md](decor/sled_wood_FICHE.md) | OK |
| Filet à neige orange, module 4 m | `MET_Decor_SnowFenceMesh_A` | 264 / 600 | 3 | 14,29 × 4,82 × 1,79 | [snow_fence_mesh_FICHE.md](decor/snow_fence_mesh_FICHE.md) | OK |
| Ganivelle (clôture à neige en bois), module 4 m | `MET_Decor_SnowFenceWood_A` | 524 / 1200 | 4 | 14,29 × 5,18 × 2,5 | [snow_fence_wood_FICHE.md](decor/snow_fence_wood_FICHE.md) | OK |
| Bonhomme de neige | `MET_Decor_Snowman_A` | 884 / 1500 | 5 | 5,24 × 6,64 × 3,0 | [snowman_FICHE.md](decor/snowman_FICHE.md) | OK |
| Poubelle habillée de bois | `MET_Decor_TrashBin_A` | 388 / 600 | 4 | 2,07 × 3,72 × 2,07 | [trash_bin_FICHE.md](decor/trash_bin_FICHE.md) | OK |
| Tas de bois sous abri | `MET_Decor_Woodpile_A` | 1236 / 1500 | 5 | 7,86 × 5,25 × 3,18 | [woodpile_FICHE.md](decor/woodpile_FICHE.md) | OK |
| Canon à neige (ventilateur sur châssis) | `MET_Equip_SnowCannon_A` | 536 / 2500 | 6 | 5,14 × 9,3 × 7,53 | [snow_cannon_FICHE.md](equipment/snow_cannon_FICHE.md) | OK |
| Rocher moyen | `MET_Nature_Rock_A` | 239 / 600 | 2 | 5,32 × 3,15 × 4,48 | [rock_a_FICHE.md](nature/rock_a_FICHE.md) | OK |
| Petit rocher | `MET_Nature_Rock_B` | 170 / 600 | 2 | 2,16 × 1,23 × 1,98 | [rock_b_FICHE.md](nature/rock_b_FICHE.md) | OK |
| Gros bloc | `MET_Nature_Rock_C` | 278 / 600 | 2 | 10,32 × 7,43 × 8,47 | [rock_c_FICHE.md](nature/rock_c_FICHE.md) | OK |
| Dalle rocheuse plate | `MET_Nature_Rock_D` | 183 / 600 | 2 | 8,14 × 2,04 × 5,36 | [rock_d_FICHE.md](nature/rock_d_FICHE.md) | OK |
| Aiguille rocheuse | `MET_Nature_Rock_E` | 267 / 600 | 2 | 3,52 × 8,93 × 3,21 | [rock_e_FICHE.md](nature/rock_e_FICHE.md) | OK |
| Souche coupée enneigée | `MET_Nature_Stump_A` | 178 / 500 | 3 | 3,72 × 2,07 × 3,56 | [stump_a_FICHE.md](nature/stump_a_FICHE.md) | OK |
| Chandelle brisée et bûche | `MET_Nature_Stump_B` | 168 / 600 | 4 | 3,92 × 3,93 × 7,96 | [stump_b_FICHE.md](nature/stump_b_FICHE.md) | OK |
| Portique d'arrivée | `MET_Sign_FinishArch_A` | 648 / 2500 | 5 | 22,5 × 14,89 × 2,86 | [finish_arch_FICHE.md](signage/finish_arch_FICHE.md) | OK |
| Poteau directionnel (3 flèches à pastille de couleur) | `MET_Sign_Directions_A` | 372 / 800 | 7 | 5,95 × 9,36 × 4,52 | [signpost_FICHE.md](signage/signpost_FICHE.md) | OK |
| Porte de slalom (piquets et banderole) | `MET_Sign_SlalomGate_A` | 136 / 500 | 2 | 5,15 × 6,43 × 0,15 | [slalom_gate_FICHE.md](signage/slalom_gate_FICHE.md) | OK |
| Piquets de balisage (zone fermée), lot de 3 avec cordelette | `MET_Sign_Stakes_A` | 390 / 500 | 3 | 8,82 × 4,43 × 0,25 | [stake_set_FICHE.md](signage/stake_set_FICHE.md) | OK |
| Sapin lourdement enneigé (4,5 m) | `MET_Tree_FirSnow_A` | 356 / 1200 | 4 | 8,97 × 16,32 × 9,39 | [fir_snow_a_FICHE.md](vegetation/fir_snow_a_FICHE.md) | OK |
| Jeune sapin à demi enfoui (1,6 m) | `MET_Tree_FirSnow_B` | 244 / 800 | 3 | 5,47 × 5,96 × 5,5 | [fir_snow_b_FICHE.md](vegetation/fir_snow_b_FICHE.md) | OK |
| Sapin de limite des arbres, couché par le vent (6 m) | `MET_Tree_FirTreeline_A` | 402 / 1000 | 3 | 6,71 × 21,68 × 7,14 | [fir_treeline_FICHE.md](vegetation/fir_treeline_FICHE.md) | OK |

## P3 — sommets, horizon, falaises (phase 3) (11 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Falaise modulaire A | `MET_Nature_Cliff_A` | 920 / 2000 | 2 | 42,86 × 43,63 × 28,4 | [cliff_a_FICHE.md](cliffs/cliff_a_FICHE.md) | OK |
| Falaise modulaire B | `MET_Nature_Cliff_B` | 920 / 2000 | 2 | 42,86 × 44,28 × 27,2 | [cliff_b_FICHE.md](cliffs/cliff_b_FICHE.md) | OK |
| Chaîne lointaine A : cinq pics | `MET_Horizon_FarRange_A` | 928 / 1000 | 2 | 2000,0 × 1050,24 × 464,29 | [far_range_a_FICHE.md](horizon/far_range_a_FICHE.md) | OK |
| Chaîne lointaine B : trois pics larges | `MET_Horizon_FarRange_B` | 946 / 1000 | 2 | 2000,0 × 1137,0 × 464,29 | [far_range_b_FICHE.md](horizon/far_range_b_FICHE.md) | OK |
| Rideau de montagnes d'horizon, module A | `MET_Horizon_Curtain_A` | 1734 / 2000 | 2 | 2000,0 × 864,31 × 500,0 | [mountain_curtain_a_FICHE.md](horizon/mountain_curtain_a_FICHE.md) | OK |
| Rideau de montagnes d'horizon, module B | `MET_Horizon_Curtain_B` | 1835 / 2000 | 2 | 2000,0 × 811,72 × 500,0 | [mountain_curtain_b_FICHE.md](horizon/mountain_curtain_b_FICHE.md) | OK |
| Sommet lointain A : corne pyramidale | `MET_Horizon_Peak_A` | 3037 / 4000 | 2 | 1785,71 × 1275,0 × 1785,71 | [peak_a_FICHE.md](horizon/peak_a_FICHE.md) | OK |
| Sommet lointain B : dôme glaciaire | `MET_Horizon_Peak_B` | 3826 / 4000 | 2 | 1928,57 × 968,28 × 1928,57 | [peak_b_FICHE.md](horizon/peak_b_FICHE.md) | OK |
| Sommet lointain C : crête dentelée | `MET_Horizon_Peak_C` | 1746 / 4000 | 2 | 1928,57 × 1133,72 × 916,07 | [peak_c_FICHE.md](horizon/peak_c_FICHE.md) | OK |
| Sommet lointain D : dents jumelles | `MET_Horizon_Peak_D` | 1294 / 4000 | 2 | 1857,14 × 1167,9 × 1238,1 | [peak_d_FICHE.md](horizon/peak_d_FICHE.md) | OK |
| Sommet lointain E : massif à épaule glaciaire | `MET_Horizon_Peak_E` | 1614 / 4000 | 2 | 1928,57 × 1184,14 × 1285,71 | [peak_e_FICHE.md](horizon/peak_e_FICHE.md) | OK |

## P4 — idées de l'Art Bible §26, lot A, et compléments de piste (phase 3) (12 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Station météo et webcam du sommet | `MET_Equip_WeatherStation_A` | 870 / 1500 | 7 | 4,18 × 16,61 × 3,44 | [weather_station_FICHE.md](equipment/weather_station_FICHE.md) | OK |
| Cairn de pierres | `MET_Landmark_Cairn_A` | 357 / 800 | 3 | 3,98 × 4,08 × 3,74 | [cairn_FICHE.md](landmarks/cairn_FICHE.md) | OK |
| Chapelle d'alpage à clocher | `MET_Landmark_Chapel_A` | 1502 / 6000 | 10 | 15,32 × 33,21 × 23,32 | [chapel_FICHE.md](landmarks/chapel_FICHE.md) | OK |
| Tour d'observation en bois | `MET_Landmark_Watchtower_A` | 1084 / 4000 | 8 | 10,71 × 28,64 × 16,58 | [watchtower_FICHE.md](landmarks/watchtower_FICHE.md) | OK |
| Arche d'accueil de la station | `MET_Landmark_WelcomeArch_A` | 828 / 4000 | 9 | 31,07 × 22,21 × 5,89 | [welcome_arch_FICHE.md](landmarks/welcome_arch_FICHE.md) | OK |
| Matelas de protection de pylône | `MET_Lift_PylonPad_A` | 264 / 600 | 4 | 3,11 × 7,36 × 3,11 | [pylon_pad_FICHE.md](lift/pylon_pad_FICHE.md) | OK |
| File d'attente : barrière à sangle, module 2 m | `MET_Lift_QueueBarrier_A` | 280 / 600 | 4 | 8,29 × 3,14 × 1,14 | [queue_barrier_FICHE.md](lift/queue_barrier_FICHE.md) | OK |
| File d'attente : portillon de contrôle des forfaits | `MET_Lift_QueueGate_A` | 472 / 1200 | 6 | 5,37 × 4,05 × 3,57 | [queue_gate_FICHE.md](lift/queue_gate_FICHE.md) | OK |
| File d'attente : tapis d'embarquement | `MET_Lift_QueueMat_A` | 164 / 400 | 2 | 4,29 × 0,14 × 10,71 | [queue_mat_FICHE.md](lift/queue_mat_FICHE.md) | OK |
| Panneau de risque d'avalanche et drapeau à damier | `MET_Sign_Avalanche_A` | 396 / 1000 | 8 | 9,11 × 11,5 × 1,6 | [avalanche_sign_FICHE.md](signage/avalanche_sign_FICHE.md) | OK |
| Barrière d'aire d'arrivée, module 4 m | `MET_Sign_FinishFence_A` | 284 / 800 | 6 | 15,36 × 4,07 × 1,61 | [finish_fence_FICHE.md](signage/finish_fence_FICHE.md) | OK |
| Portique de départ de piste | `MET_Sign_StartGate_A` | 444 / 1500 | 5 | 21,07 × 12,5 × 1,79 | [start_gate_FICHE.md](signage/start_gate_FICHE.md) | OK |

## P5 — refonte : plaques d'achat d'Émile, guidage et couvre-chefs du personnel (DEC-050, Art Bible §29) (7 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Bonnet de laine du personnel (crayon de Léa à part) | `MET_Char_Beanie_A` | 238 / 300 | 2 | 1,49 × 0,9 × 1,46 | [char_beanie_FICHE.md](characters/char_beanie_FICHE.md) | OK |
| Masque de ski (sur le casque) | `MET_Char_Goggles_A` | 76 / 300 | 2 | 1,52 × 0,39 × 1,57 | [char_goggles_FICHE.md](characters/char_goggles_FICHE.md) | OK |
| Casque de ski du personnel | `MET_Char_Helmet_A` | 208 / 300 | 2 | 1,53 × 1,02 × 1,55 | [char_helmet_FICHE.md](characters/char_helmet_FICHE.md) | OK |
| Empreinte de guidage (1,1 × 1,8 studs) | `MET_Pad_Footprint_A` | 99 / 100 | 2 | 1,4 × 0,08 × 2,11 | [pad_footprint_FICHE.md](pads/pad_footprint_FICHE.md) | OK |
| Flèche de fin de guidage (vers la plaque) | `MET_Pad_GuideArrow_A` | 38 / 80 | 2 | 2,22 × 0,08 × 2,59 | [pad_guide_arrow_FICHE.md](pads/pad_guide_arrow_FICHE.md) | OK |
| Plaque d'Émile, petit plus (6 × 6 studs) | `MET_Pad_Small` | 490 / 650 | 6 | 7,0 × 5,56 × 7,0 | [pad_small_FICHE.md](pads/pad_small_FICHE.md) | OK |
| Plaque d'Émile, chantier (8 × 8 studs) | `MET_Pad_Work` | 676 / 1000 | 6 | 9,92 × 5,56 × 9,0 | [pad_work_FICHE.md](pads/pad_work_FICHE.md) | OK |

## P6 — construction encadrée : plaque d'emplacement au plan d'Émile (DEC-051, Art Bible §29) (1 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Plaque d'emplacement (8 × 8 studs, pupitre au plan d'Émile) | `MET_Pad_Spot_A` | 928 / 1500 | 8 | 9,92 × 5,56 × 9,0 | [pad_spot_FICHE.md](pads/pad_spot_FICHE.md) | OK |

## P7 — cinématiques v2 : Émile, Marcel et le vieux siège du télésiège d'Émile (écarts E2 et E4) (3 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Émile de dos (cinématique d'ouverture, plan 1) | `MET_Char_Emile_A` | 2972 / 4000 | 10 | 2,62 × 5,62 × 1,36 | [npc_emile_FICHE.md](characters/npc_emile_FICHE.md) | OK |
| Marcel, le gardien (lanterne, carnet au cordon rouge) | `MET_Char_Marcel_A` | 3984 / 4000 | 15 | 2,88 × 5,57 × 1,66 | [npc_marcel_FICHE.md](characters/npc_marcel_FICHE.md) | OK |
| Vieux siège 2 places du télésiège d'Émile, pendu à sa pince | `MET_Lift_ChairSeat_A` | 1124 / 1500 | 4 | 4,29 × 6,39 × 2,09 | [chair_seat_emile_FICHE.md](lift/chair_seat_emile_FICHE.md) | OK |

## P8 — construction encadrée B6 : les 4 petits endroits (point photo, casiers, luge des enfants, vin chaud) (4 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Stand de vin chaud : chalet-comptoir, chaudron, guirlandes | `MET_Bld_MulledWine_A` | 2694 / 5000 | 18 | 14,0 × 10,36 × 12,01 | [mulled_wine_FICHE.md](buildings/mulled_wine_FICHE.md) | OK |
| Point photo : grand cadre de bois face à la montagne | `MET_Bld_PhotoSpot_A` | 1704 / 3000 | 14 | 12,0 × 9,85 × 10,0 | [photo_spot_FICHE.md](buildings/photo_spot_FICHE.md) | OK |
| Casiers à skis : banque de casiers bois et fer sous auvent | `MET_Bld_SkiLockers_A` | 1482 / 3000 | 11 | 12,0 × 8,42 × 6,0 | [ski_lockers_FICHE.md](buildings/ski_lockers_FICHE.md) | OK |
| Piste de luge des enfants : butte, départ en bois, barrières | `MET_Bld_SledRun_A` | 2706 / 3000 | 12 | 16,0 × 11,47 × 56,0 | [sled_run_FICHE.md](buildings/sled_run_FICHE.md) | OK |

## P9 — PNJ modélisés : 4 archétypes de visiteurs (skieur, enfant, touriste, expert) et Léa à l'accueil (5 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Visiteur : enfant (casque, masque, petits skis) | `MET_NPC_Child_A` | 2144 / 2500 | 8 | 1,84 × 3,85 × 3,13 | [npc_child_FICHE.md](characters/npc_child_FICHE.md) | OK |
| Visiteur : expert (veste coque, sac à dos, skis longs) | `MET_NPC_Expert_A` | 2480 / 2500 | 9 | 2,97 × 5,41 × 6,0 | [npc_expert_FICHE.md](characters/npc_expert_FICHE.md) | OK |
| Léa, l'accueil (doudoune Nuit, bonnet rouge, crayon) | `MET_Char_Lea_A` | 3970 / 4000 | 15 | 2,49 × 5,6 × 1,2 | [npc_lea_FICHE.md](characters/npc_lea_FICHE.md) | OK |
| Visiteur : skieur adulte (casque, masque, skis, bâtons) | `MET_NPC_Skier_A` | 2292 / 2500 | 9 | 3,03 × 5,41 × 5,6 | [npc_skier_FICHE.md](characters/npc_skier_FICHE.md) | OK |
| Visiteur : touriste / parent (doudoune, bonnet, écharpe) | `MET_NPC_Tourist_A` | 2420 / 2500 | 8 | 3,03 × 5,69 × 5,3 | [npc_tourist_FICHE.md](characters/npc_tourist_FICHE.md) | OK |

## V1 — paliers visuels (DEC-056) : versions 2 des petits endroits, du panneau d'accueil et du garage, garage v3, fanions v1 à v3 (10 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Garage de la dameuse, version 3 (réaliste) | `MET_Building_GroomerGarage_A` | 2836 / 6000 | 16 | 20,0 × 20,0 × 28,0 | [groomer_garage_FICHE.md](buildings/groomer_garage_FICHE.md) | OK |
| Garage de la dameuse, version 2 (bois et détails) | `MET_Building_GroomerGarage_A_Look2` | 1096 / 3000 | 14 | 20,0 × 20,0 × 28,0 | [groomer_garage_look2_FICHE.md](buildings/groomer_garage_look2_FICHE.md) | OK |
| Stand de vin chaud, version 2 (bois et détails) | `MET_Bld_MulledWine_A_Look2` | 920 / 2000 | 12 | 14,0 × 10,36 × 12,0 | [mulled_wine_look2_FICHE.md](buildings/mulled_wine_look2_FICHE.md) | OK |
| Point photo, version 2 (bois et détails) | `MET_Bld_PhotoSpot_A_Look2` | 518 / 1500 | 10 | 12,0 × 9,85 × 10,0 | [photo_spot_look2_FICHE.md](buildings/photo_spot_look2_FICHE.md) | OK |
| Casiers à skis, version 2 (bois et détails) | `MET_Bld_SkiLockers_A_Look2` | 674 / 1200 | 11 | 12,0 × 8,45 × 6,0 | [ski_lockers_look2_FICHE.md](buildings/ski_lockers_look2_FICHE.md) | OK |
| Piste de luge des enfants, version 2 (bois et détails) | `MET_Bld_SledRun_A_Look2` | 1406 / 1700 | 9 | 16,0 × 11,47 × 56,0 | [sled_run_look2_FICHE.md](buildings/sled_run_look2_FICHE.md) | OK |
| Fanions, version 3 (réaliste) | `MET_Decor_Bunting_A` | 592 / 600 | 8 | 12,0 × 6,83 × 2,02 | [bunting_FICHE.md](decor/bunting_FICHE.md) | OK |
| Fanions, version 1 (blocs) | `MET_Decor_Bunting_A_Look1` | 168 / 200 | 5 | 12,0 × 6,5 × 2,0 | [bunting_look1_FICHE.md](decor/bunting_look1_FICHE.md) | OK |
| Fanions, version 2 (bois et détails) | `MET_Decor_Bunting_A_Look2` | 272 / 400 | 6 | 12,0 × 6,8 × 2,0 | [bunting_look2_FICHE.md](decor/bunting_look2_FICHE.md) | OK |
| Panneau d'accueil, version 2 (bois et détails) | `MET_Sign_Welcome_A_Look2` | 478 / 800 | 8 | 9,0 × 9,54 × 2,26 | [welcome_sign_look2_FICHE.md](signage/welcome_sign_look2_FICHE.md) | OK |

## V1-0 — contenu V1 (DEC-066) : école de ski, terrain des débutants, bar d'altitude, cabane dans les arbres, hôtel (étapes de chantier, boîte commune `_Anchor` ; fiches d'import dans `docs/reports/import-v1-*.md`), moniteur et inspecteur du Guide des Neiges (18 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| PNJ : inspecteur du Guide des Neiges, version provisoire (manteau, chapeau, carnet rouge) | `MET_NPC_Inspector_A` | 2460 / 2500 | 11 | 3,03 × 5,56 × 5,3 | [npc_inspector_FICHE.md](characters/npc_inspector_FICHE.md) | OK |
| PNJ : moniteur de l'école de ski (veste bleue, emblème) | `MET_NPC_Instructor_A` | 2296 / 2500 | 10 | 3,03 × 5,41 × 5,6 | [npc_instructor_FICHE.md](characters/npc_instructor_FICHE.md) | OK |
| Bar d'altitude, étape 1 : terrasse, comptoir, parasols repliés | `MET_AltBar_1` | 1682 / 3000 | 11 | 32,0 × 22,0 × 24,0 | [import-v1-altbar-2026-12-08.md](../../docs/reports/import-v1-altbar-2026-12-08.md) | OK |
| Bar d'altitude, étape 2 : chalet à guichet, poêle, braseros | `MET_AltBar_2` | 2444 / 4500 | 20 | 32,0 × 22,0 × 24,0 | [import-v1-altbar-2026-12-08.md](../../docs/reports/import-v1-altbar-2026-12-08.md) | OK |
| Tapis roulant des débutants (120 studs, galerie d'arceaux) | `MET_School_Carpet_A` | 2100 / 2500 | 9 | 11,0 × 14,0 × 134,0 | [import-v1-beginner-2026-12-08.md](../../docs/reports/import-v1-beginner-2026-12-08.md) | OK |
| Terrain des débutants : butte damée 100 × 150 studs, balisage vert, arches | `MET_School_Ground_A` | 3796 / 4000 | 14 | 100,0 × 14,0 × 150,0 | [import-v1-beginner-2026-12-08.md](../../docs/reports/import-v1-beginner-2026-12-08.md) | OK |
| Hôtel, étape 1 : rez de pierre, perron, grue à tour (chantier) | `MET_Hotel_1` | 4332 / 6500 | 17 | 64,0 × 66,0 × 44,0 | [import-v1-hotel-2026-12-08.md](../../docs/reports/import-v1-hotel-2026-12-08.md) | OK |
| Hôtel, étape 2 : deux étages de bois, balcons, charpente apparente | `MET_Hotel_2` | 4812 / 8000 | 8 | 64,0 × 66,0 × 44,0 | [import-v1-hotel-2026-12-08.md](../../docs/reports/import-v1-hotel-2026-12-08.md) | OK |
| Hôtel, étape 3 : toit enneigé, porche, enseigne vierge, valises, terrasse | `MET_Hotel_3` | 5934 / 9000 | 19 | 64,0 × 66,0 × 44,0 | [import-v1-hotel-2026-12-08.md](../../docs/reports/import-v1-hotel-2026-12-08.md) | OK |
| Hôtel niv. 2, annexe étape 1 : aile des suites (rez de pierre, 2 étages de bois à balcons, toit) | `MET_Hotel_Annex_1` | 8312 / 9000 | 14 | 48,0 × 42,0 × 36,0 | [import-v1-hotel-l2-2026-12-08.md](../../docs/reports/import-v1-hotel-l2-2026-12-08.md) | OK |
| Hôtel niv. 2, annexe étape 2 : verrière du spa et salon panoramique, bains nordiques | `MET_Hotel_Annex_2` | 3500 / 4500 | 15 | 48,0 × 42,0 × 36,0 | [import-v1-hotel-l2-2026-12-08.md](../../docs/reports/import-v1-hotel-l2-2026-12-08.md) | OK |
| École de ski, étape 1 : fondations, plancher, poteaux (chantier) | `MET_School_Building_1` | 1176 / 3500 | 11 | 48,0 × 30,0 × 40,0 | [import-v1-school-2026-12-08.md](../../docs/reports/import-v1-school-2026-12-08.md) | OK |
| École de ski, étape 2 : chalet, casiers à skis, drapeaux | `MET_School_Building_2` | 2060 / 4000 | 16 | 48,0 × 30,0 × 40,0 | [import-v1-school-2026-12-08.md](../../docs/reports/import-v1-school-2026-12-08.md) | OK |
| École de ski, étape 3 : toit, balcon, enseigne vierge, mât de rassemblement | `MET_School_Building_3` | 2309 / 4000 | 22 | 48,0 × 30,0 × 40,0 | [import-v1-school-2026-12-08.md](../../docs/reports/import-v1-school-2026-12-08.md) | OK |
| École niv. 2, annexe étape 1 : dalle damée, butte et 2e tapis, haies de neige, jardin des neiges | `MET_School_Annex_1` | 3920 / 4500 | 22 | 40,0 × 17,0 × 28,0 | [import-v1-school-l2-2026-12-08.md](../../docs/reports/import-v1-school-l2-2026-12-08.md) | OK |
| École niv. 2, annexe étape 2 : club des moniteurs (chalet blanc et bleu, enseigne vierge éclairée) | `MET_School_Annex_2` | 2300 / 4000 | 18 | 40,0 × 17,0 × 28,0 | [import-v1-school-l2-2026-12-08.md](../../docs/reports/import-v1-school-l2-2026-12-08.md) | OK |
| Cabane dans les arbres, étape 1 : 3 sapins porteurs, plateforme, échelle de corde | `MET_Treehouse_1` | 2548 / 3500 | 17 | 24,0 × 46,0 × 24,0 | [import-v1-treehouse-2026-12-08.md](../../docs/reports/import-v1-treehouse-2026-12-08.md) | OK |
| Cabane dans les arbres, étape 2 : cabane visitable, toit enneigé, lanterne, coffre | `MET_Treehouse_2` | 2220 / 3500 | 16 | 24,0 × 46,0 × 24,0 | [import-v1-treehouse-2026-12-08.md](../../docs/reports/import-v1-treehouse-2026-12-08.md) | OK |

## GC — grand chalet du sommet (DEC-057) : blocs 1 à 3, échafaudage et tas (`tools/blender/model_summit_chalet.py` ; taille des blocs = géométrie visible, boîte d'import commune 64 × 48 × 48) (6 objets)

| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |
|---|---|---|---|---|---|---|
| Grand chalet, bloc 1 : fondations en pierre | `MET_SummitChalet_01_Foundation` | 2468 / 2500 | 4 | 47,0 × 6,5 × 36,7 | [summit_chalet_01_foundation_FICHE.md](buildings/summit_chalet_01_foundation_FICHE.md) | OK |
| Grand chalet, bloc 2 : plancher et charpente | `MET_SummitChalet_02_Frame` | 4328 / 4500 | 4 | 47,23 × 39,54 × 36,8 | [summit_chalet_02_frame_FICHE.md](buildings/summit_chalet_02_frame_FICHE.md) | OK |
| Grand chalet, bloc 3 : murs du rez et entrée | `MET_SummitChalet_03_Ground` | 4449 / 5500 | 11 | 44,9 × 19,14 × 34,91 | [summit_chalet_03_ground_FICHE.md](buildings/summit_chalet_03_ground_FICHE.md) | OK |
| Grand chalet : tas de pierres de taille (temporaire) | `MET_SummitChalet_Piles_A` | 336 / 400 | 2 | 8,59 × 2,42 × 6,85 | [summit_chalet_piles_a_FICHE.md](buildings/summit_chalet_piles_a_FICHE.md) | OK |
| Grand chalet : pile de rondins (temporaire) | `MET_SummitChalet_Piles_B` | 384 / 400 | 2 | 7,83 × 2,77 × 6,0 | [summit_chalet_piles_b_FICHE.md](buildings/summit_chalet_piles_b_FICHE.md) | OK |
| Grand chalet : module d'échafaudage (temporaire) | `MET_SummitChalet_Scaffold_A` | 480 / 500 | 3 | 8,0 × 20,0 × 3,64 | [summit_chalet_scaffold_a_FICHE.md](buildings/summit_chalet_scaffold_a_FICHE.md) | OK |

