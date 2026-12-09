# Audit des collisions des modèles Art — 2026-12-09

Statut : **exécuté localement** (Blender 5.3 headless). **Rien n'a été modifié** : ni Studio, ni les scripts de finition, ni les fiches. Ce rapport propose des corrections ; elles seront faites dans les scripts `model_*.py` (Parts `V.Cols`) puis régénérées, et appliquées dans Studio seulement après le « oui » du créateur pour le lot (DEC-025).

## Méthode

- Outil : `tools/blender/audit_collisions.py` (mesure) puis `tools/blender/report_audit_collisions.py` (ce rapport). Détail complet : `docs/reports/audit-collisions-art-2026-12-09.json`.
- Sources : les tables `SPECS` / `COLLIDERS` des 62 scripts `tools/blender/finish_*_studio.luau` (Parts du dossier `Colliders`), les lignes « Collisions : » des fiches `docs/reports/import-*.md`, et chaque FBX relu dans Blender.
- Chaque surface du FBX est échantillonnée (environ 1 point par stud²) ; un point est **couvert** s'il est dans une Part de collision agrandie de 0,75 stud. Les Parts des modèles posés en même temps comptent aussi : étapes cumulatives (`_2` sur `_1`), habillages (`OverlayOf`, `_Trim`) et blocs du grand chalet.
- Classes de surface (joueur de 5 studs) : **mur** (vertical, 1,2 à 7 studs du sol), **rampe** (pente de 10 à 60°, sous 7 studs), **plateau** (plat, 1,2 à 7 studs) = importants ; **mur haut** et **toit** (au-dessus de 7 studs) = mineurs, à traiter seulement si le joueur peut y monter. Ignorés : dessous, sol et congères sous 1,2 stud, clés décoratives (lumières, tissus, papier, feuillage, cristal), groupes cachés par défaut.
- Un trou = des points non couverts voisins (cases de 3 studs), d'au moins 2 studs² (importants) ou 8 studs² (mineurs). La boîte proposée est la boîte alignée du trou (épaisseur minimale 1 stud) : **à affiner** à la main pour les toits en pente (coin ou Part tournée).
- Contrôles des Parts : taille nulle ou négative, mince (< 0,2 stud), sous le sol, vide (mur invisible), ne couvrant qu'un groupe caché, dépassant l'objet de plus de 2 studs, nom en double ; fiche différente du script.
- Types : **solide** (bâtiment ou objet ≥ 2,5 studs de haut) ; **habillage** (posé sur une base) ; **petit objet** (collision facultative) ; **pièce montée** (toit, pignon, fenêtre, porte, enseigne murale, lustre : la collision est portée par la maison ou le mur assemblé) ; **exempté** (accessoires d'avatar, personnages, chiens, cinématiques, horizon, pièces de la dameuse, sièges de télésiège qui bougent, buissons traversables).
- Limite : le statut « importé dans Studio » ne peut pas être prouvé d'ici. La colonne **code** indique si le nom est cité dans `src/` (donc probablement en jeu) : c'est l'ordre de priorité proposé.

## 1. Bilan

- **403 modèles** lus dans 59 scripts de finition : 256 solide, 56 petit objet, 40 pièce montée, 39 exempté, 12 habillage.
- **7 en erreur**, **102 à corriger** (trou important ou Part fautive), 41 avec remarques mineures, 253 sans remarque.
- Parts de collision contrôlées : 939. Aucune taille nulle ou négative.
- Murs des modèles solides : 95,2 % de la surface couverte (74639 studs² mesurés).

## 2. Priorités (erreurs puis trous importants ; modèles cités dans le code d'abord)

| # | Modèle | Script | Type | Parts | Murs couverts | Trous importants | Code | Défaut principal |
|---|---|---|---|---|---|---|---|---|
| 1 | `MET_KitShop_CheeseShelf_A` | kit_shop | solide | 0 | 0,0 % | 2 |  | aucune Part de collision |
| 2 | `MET_KitShop_BreadShelf_A` | kit_shop | solide | 0 | 0,0 % | 3 |  | aucune Part de collision |
| 3 | `MET_KitV_Corner_Stone` | kit_village | solide | 0 | 0,0 % | 3 |  | aucune Part de collision |
| 4 | `MET_KitSlope_SlalomGate_A` | kit_slope | solide | 0 | 0,0 % | 1 |  | aucune Part de collision |
| 5 | `MET_KitIn_Oars_Net` | lac_gele | solide | 0 | 0,0 % | 2 |  | aucune Part de collision |
| 6 | `MET_Decor_Deckchair_Plaid` | catalog_epic | solide | 0 | 0,0 % | 2 |  | aucune Part de collision |
| 7 | `MET_Sign_PisteIron_Frame` | catalog_epic | solide | 0 | 0,0 % | 1 |  | aucune Part de collision |
| 8 | `MET_School_Ground_A` | v1_beginner | solide | 25 | 56,1 % | 15 | oui | rampe `SnowPack` (racine) 131,7 studs² non couverts |
| 9 | `MET_School_Carpet_A` | v1_beginner | solide | 12 | 87,9 % | 4 | oui | mur `Steel` (racine) 56,4 studs² non couverts |
| 10 | `MET_Village_Cafe` | village_cafe | solide | 11 | 94,0 % | 5 | oui | mur `WoodLight` (racine) 30,7 studs² non couverts |
| 11 | `MET_AltBar_1` | v1_altbar | solide | 11 | 92,9 % | 5 | oui | mur `WoodLight` (racine) 11,4 studs² non couverts |
| 12 | `MET_Hotel_3` | v1_hotel | solide | 16 | 87,6 % | 3 | oui | mur `WoodLight` (racine) 14,4 studs² non couverts |
| 13 | `MET_School_Annex_1` | v1_school_l2 | solide | 28 | 92,7 % | 2 | oui | mur `Steel` (racine) 20,7 studs² non couverts |
| 14 | `MET_School_Building_1` | v1_school | solide | 9 | 97,1 % | 3 | oui | mur `WoodLight` (Worksite) 10,5 studs² non couverts |
| 15 | `MET_Village_TunnelPortal_A` | tunnel_portal | solide | 11 | 100,0 % | 2 | oui | rampe `SnowShade` (racine) 10,8 studs² non couverts |
| 16 | `MET_Village_Resto_1` | village_resto | solide | 5 | 99,2 % | 3 | oui | mur `Slate` (racine) 11,0 studs² non couverts |
| 17 | `MET_Tree_ControlDesk` | tree_lot2 | solide | 1 | 85,7 % | 2 | oui | rampe `Snow` (racine) 7,1 studs² non couverts |
| 18 | `MET_Tree_CrepeStand` | tree_lot2 | solide | 2 | 97,1 % | 1 | oui | rampe `Snow` (racine) 9,2 studs² non couverts |
| 19 | `MET_Tree_MulledCauldron` | tree_lot1 | solide | 4 | 83,7 % | 1 | oui | mur `Iron` (racine) 7,7 studs² non couverts |
| 20 | `MET_AltBar_2` | v1_altbar | solide | 8 | 99,4 % | 2 | oui | plateau `Iron` (racine) 4,8 studs² non couverts |
| 21 | `MET_Hotel_Annex_2` | v1_hotel_l2 | solide | 10 | 98,7 % | 2 | oui | mur `Iron` (racine) 3,5 studs² non couverts |
| 22 | `MET_SummitChalet_01_Foundation` | summit_chalet | solide | 11 | 100,0 % | 2 | oui | plateau `Stone` (racine) 3,0 studs² non couverts |
| 23 | `MET_Treehouse_1` | v1_treehouse | solide | 11 | 95,6 % | 1 | oui | mur `Iron` (Worksite) 4,6 studs² non couverts |
| 24 | `MET_Tree_CounterBell` | tree_lot1 | solide | 1 | 73,9 % | 1 | oui | mur `Brass` (Bell) 4,0 studs² non couverts |
| 25 | `MET_Tree_TeaThermos` | tree_lot2 | solide | 1 | 69,5 % | 1 | oui | mur `Steel` (racine) 3,0 studs² non couverts |
| 26 | `MET_Tree_ServicePlatform` | tree_lot2 | solide | 4 | 97,0 % | 1 | oui | mur `Timber` (racine) 2,5 studs² non couverts |
| 27 | `MET_Hotel_1` | v1_hotel | solide | 5 | 100,0 % | 1 | oui | rampe `SnowShade` (racine) 2,3 studs² non couverts |
| 28 | `MET_Pad_Ornate_Small` | pad_ornate | solide | 5 | 92,9 % | 1 | oui | rampe `Iron` (racine) 2,1 studs² non couverts |
| 29 | `MET_Tree_EngineHeater` | tree_lot2 | solide | 2 | 89,3 % | 1 | oui | mur `Rubber` (racine) 2,1 studs² non couverts |
| 30 | `MET_Building_GroomerGarage_A` | garage_v3 | solide | 0 | — | 0 | oui | aucune Part de collision (collisions par maillage, ancien régime) |
| 31 | `MET_Building_Rental_L1_V3` | rental_l1_v3 | solide | 0 | — | 0 | oui | aucune Part de collision (collisions par maillage, ancien régime) |
| 32 | `MET_Building_Rental_L2_V2` | rental_l2_v2 | solide | 0 | — | 0 | oui | aucune Part de collision (collisions par maillage, ancien régime) |
| 33 | `MET_Vehicle_Groomer_A` | groomer | solide | 0 | — | 0 | oui | aucune Part de collision (collisions par maillage, ancien régime) |
| 34 | `MET_Village_Train_Car` | village_train | solide | 0 | — | 0 | oui | aucune Part de collision (collisions par maillage, ancien régime) |
| 35 | `MET_Village_Train_Loco` | village_train | solide | 0 | — | 0 | oui | aucune Part de collision (collisions par maillage, ancien régime) |
| 36 | `MET_LakeChalet_01_Stilts` | lac_gele | solide | 9 | 85,0 % | 35 |  | mur `WoodLight` (racine) 68,6 studs² non couverts |
| 37 | `MET_Story_OldCabin_1` | kit_story | solide | 2 | 19,2 % | 2 |  | mur `GlassDark` (racine) 376,4 studs² non couverts |
| 38 | `MET_KitChair_StationBottom_A` | kit_chair | solide | 3 | 71,3 % | 10 |  | mur `Iron` (racine) 77,7 studs² non couverts |
| 39 | `MET_KitStreet_Bridge_Stone` | kit_street | solide | 26 | 72,6 % | 1 |  | mur `Stone` (racine) 178,6 studs² non couverts |
| 40 | `MET_LakeChalet_04_Pontoon` | lac_gele | solide | 19 | 80,1 % | 4 |  | mur `Snow` (racine) 56,1 studs² non couverts |
| 41 | `MET_LakeChalet_05_FishingHuts` | lac_gele | solide | 4 | 88,0 % | 3 |  | rampe `Snow` (racine) 103,4 studs² non couverts |
| 42 | `MET_Building_Counter_Trim` | station_embellir_station | habillage | 0 | 0,0 % | 3 |  | mur `WoodLight` (racine) 118,4 studs² non couverts |
| 43 | `MET_KitChair_StationTop_A` | kit_chair | solide | 2 | 30,0 % | 7 |  | mur `Concrete` (racine) 54,2 studs² non couverts |
| 44 | `MET_KitChair_StationBottom_A_Look2` | kit_chair | solide | 2 | 71,2 % | 7 |  | mur `Iron` (racine) 55,3 studs² non couverts |
| 45 | `MET_Refuge_02_LogWalls` | refuge_foret | solide | 12 | 92,4 % | 9 |  | mur `Iron` (racine) 40,6 studs² non couverts |
| 46 | `MET_KitChair_StationBottom_A_Look1` | kit_chair | solide | 2 | 57,8 % | 5 |  | mur `BlockStone` (racine) 38,3 studs² non couverts |
| 47 | `MET_Village_Rink_1` | village_rink | solide | 12 | 95,8 % | 12 |  | rampe `SnowShade` (racine) 14,1 studs² non couverts |
| 48 | `MET_KitChair_StationTop_A_Look2` | kit_chair | solide | 1 | 8,8 % | 1 |  | mur `WoodLight` (racine) 90,2 studs² non couverts |
| 49 | `MET_KitChair_StationTop_A_Look1` | kit_chair | solide | 1 | 10,6 % | 1 |  | mur `BlockLight` (racine) 88,9 studs² non couverts |
| 50 | `MET_Village_ShopVitrine_Cheese` | village_shop | solide | 1 | 36,7 % | 3 |  | plateau `Cream` (racine) 40,6 studs² non couverts |
| 51 | `MET_Building_Cafe_L2_Trim` | station_embellir_station | habillage | 2 | 27,2 % | 6 |  | mur `WoodLight` (racine) 25,4 studs² non couverts |
| 52 | `MET_LakeChalet_06_Salon` | lac_gele | solide | 10 | 61,8 % | 1 |  | mur `WoodLight` (racine) 79,9 studs² non couverts |
| 53 | `MET_Refuge_05_SnowshoeRelay` | refuge_foret | solide | 7 | 69,8 % | 5 |  | mur `Timber` (racine) 36,4 studs² non couverts |
| 54 | `MET_Village_ShopVitrine_Ski` | village_shop | solide | 1 | 27,2 % | 3 |  | mur `Iron` (racine) 59,7 studs² non couverts |
| 55 | `MET_Village_Rescue_2` | village_rescue_levels | solide | 7 | 98,5 % | 3 |  | rampe `Roof` (racine) 52,9 studs² non couverts |
| 56 | `MET_LakeChalet_02_Walls` | lac_gele | solide | 17 | 91,2 % | 10 |  | plateau `WoodLight` (racine) 13,7 studs² non couverts |
| 57 | `MET_Village_ShopVitrine_Souvenirs` | village_shop | solide | 2 | 43,0 % | 3 |  | mur `White` (racine) 31,8 studs² non couverts |
| 58 | `MET_KitStreet_Torrent_16` | kit_street | solide | 5 | 79,9 % | 2 |  | mur `SnowShade` (racine) 27,0 studs² non couverts |
| 59 | `MET_LakeChalet_Style_Manor` | lac_gele | solide | 5 | 90,2 % | 3 |  | mur `WoodLight` (racine) 36,7 studs² non couverts |
| 60 | `MET_Village_Resto_2` | village_resto | solide | 14 | 95,0 % | 4 |  | plateau `WoodLight` (racine) 15,0 studs² non couverts |
| 61 | `MET_Village_Fountain` | village_fountain | solide | 8 | 85,5 % | 2 |  | mur `Ice` (Frozen) 25,5 studs² non couverts |
| 62 | `MET_KitV_Storey_W24` | kit_village | solide | 3 | 98,1 % | 4 |  | mur `WoodLight` (racine) 14,2 studs² non couverts |
| 63 | `MET_Village_Tree` | village_tree | solide | 3 | 81,8 % | 3 |  | rampe `Snow` (racine) 21,7 studs² non couverts |
| 64 | `MET_Village_Rescue_3` | village_rescue_levels | solide | 9 | 99,5 % | 2 |  | rampe `Roof` (racine) 28,5 studs² non couverts |
| 65 | `MET_KitV_Storey_W20` | kit_village | solide | 3 | 98,5 % | 4 |  | mur `WoodLight` (racine) 12,8 studs² non couverts |
| 66 | `MET_Refuge_01_Foundation` | refuge_foret | solide | 7 | 100,0 % | 5 |  | rampe `SnowShade` (racine) 8,9 studs² non couverts |
| 67 | `MET_KitIn_Bed_Double` | kit_interior_c | solide | 1 | 84,6 % | 2 |  | mur `WoodDark` (racine) 22,7 studs² non couverts |
| 68 | `MET_Village_Rink_2` | village_rink | solide | 8 | 98,4 % | 2 |  | mur `Iron` (racine) 10,5 studs² non couverts |
| 69 | `MET_Refuge_06_Kennel` | refuge_foret | solide | 13 | 98,4 % | 5 |  | rampe `Snow` (racine) 8,2 studs² non couverts |
| 70 | `MET_Village_HouseSleeping` | village_house_sleeping | solide | 2 | 99,4 % | 4 |  | rampe `SnowShade` (Drift) 11,8 studs² non couverts |
| 71 | `MET_KitIn_Fireplace_Hanging` | lac_gele | solide | 1 | 38,2 % | 1 |  | mur `Iron` (racine) 19,5 studs² non couverts |
| 72 | `MET_KitTown_House_E` | kit_town | solide | 4 | 99,5 % | 4 |  | mur `Iron` (racine) 5,1 studs² non couverts |
| 73 | `MET_KitSlope_StartGate_A_Look2` | kit_slope | solide | 2 | 88,0 % | 3 |  | mur `WoodLight` (racine) 9,8 studs² non couverts |
| 74 | `MET_Village_Rescue` | village_rescue | solide | 6 | 97,7 % | 2 |  | mur `SnowShade` (racine) 15,0 studs² non couverts |
| 75 | `MET_KitV_House_A` | kit_village | solide | 7 | 99,4 % | 4 |  | mur `Snow` (racine) 5,5 studs² non couverts |
| 76 | `MET_Village_Lodge` | village_lodge | solide | 5 | 99,1 % | 4 |  | rampe `SnowShade` (racine) 4,4 studs² non couverts |
| 77 | `MET_Village_Station_1` | village_station_1 | solide | 20 | 97,9 % | 2 |  | mur `WoodLight` (racine) 11,7 studs² non couverts |
| 78 | `MET_KitForest_Spur_A` | kit_forest | solide | 1 | 88,2 % | 1 |  | mur `RockFlat` (racine) 13,8 studs² non couverts |
| 79 | `MET_KitStreet_WoodShed_A` | kit_street | solide | 2 | 96,7 % | 2 |  | mur `SnowShade` (racine) 9,9 studs² non couverts |
| 80 | `MET_KitV_House_C` | kit_village | solide | 14 | 99,5 % | 2 |  | mur `Timber` (racine) 9,1 studs² non couverts |
| 81 | `MET_Village_Bandstand` | village_bandstand | solide | 21 | 97,5 % | 2 |  | mur `Iron` (racine) 7,7 studs² non couverts |
| 82 | `MET_KitForest_Cliff_Straight_B` | kit_forest | solide | 1 | 97,9 % | 1 |  | mur `RockFlat` (racine) 10,7 studs² non couverts |
| 83 | `MET_KitV_Bench_Wood` | kit_village | solide | 1 | 62,9 % | 2 |  | mur `Snow` (racine) 8,1 studs² non couverts |
| 84 | `MET_KitTown_House_D` | kit_town | solide | 7 | 99,6 % | 2 |  | mur `Snow` (racine) 6,0 studs² non couverts |
| 85 | `MET_KitV_Stairs_Wood` | kit_village | solide | 1 | 88,8 % | 2 |  | mur `Timber` (racine) 6,3 studs² non couverts |
| 86 | `MET_Village_Station_2` | village_station_2_3 | solide | 6 | 99,3 % | 2 |  | mur `Iron` (racine) 5,8 studs² non couverts |
| 87 | `MET_KitTown_Notice_Board` | kit_town | solide | 1 | 93,6 % | 2 |  | mur `SnowShade` (racine) 4,4 studs² non couverts |
| 88 | `MET_KitForest_Cliff_Corner_A` | kit_forest | solide | 2 | 98,9 % | 1 |  | mur `RockFlat` (racine) 7,7 studs² non couverts |
| 89 | `MET_Refuge_Style_Trapper` | refuge_foret | solide | 4 | 79,2 % | 2 |  | mur `Bark` (racine) 4,6 studs² non couverts |
| 90 | `MET_Story_GlowBeacon` | kit_story | solide | 1 | 56,5 % | 2 |  | mur `Iron` (racine) 4,2 studs² non couverts |
| 91 | `MET_KitTown_TownHall` | kit_town | solide | 9 | 99,7 % | 1 |  | mur `Iron` (racine) 5,8 studs² non couverts |
| 92 | `MET_KitShop_SkiRack_A_Look1` | kit_shop | solide | 1 | 83,2 % | 1 |  | mur `BlockLight` (racine) 5,0 studs² non couverts |
| 93 | `MET_Village_IceBar` | village_igloo | solide | 11 | 99,0 % | 1 |  | mur `Ice` (racine) 5,0 studs² non couverts |
| 94 | `MET_KitV_Chair_Terrace` | kit_village | solide | 1 | 49,0 % | 1 |  | mur `Timber` (racine) 4,9 studs² non couverts |
| 95 | `MET_KitV_Parasol` | kit_village | solide | 1 | 52,3 % | 1 |  | mur `Stripe` (racine) 4,7 studs² non couverts |
| 96 | `MET_KitStreet_Mailbox_A` | kit_street | solide | 2 | 91,9 % | 1 |  | rampe `Snow` (racine) 4,6 studs² non couverts |
| 97 | `MET_KitForest_Rock_Cluster` | kit_forest | solide | 2 | 100,0 % | 1 |  | rampe `RockFlat` (racine) 4,5 studs² non couverts |
| 98 | `MET_KitSlope_Torch_A` | kit_slope | solide | 2 | 78,9 % | 1 |  | mur `WoodDark` (racine) 4,3 studs² non couverts |
| 99 | `MET_Village_Inn_1` | village_inn | solide | 4 | 99,8 % | 1 |  | mur `Iron` (racine) 4,1 studs² non couverts |
| 100 | `MET_Facade_InnGoldSign` | catalog_legendary | habillage | 0 | 35,9 % | 1 |  | mur `Gold` (racine) 3,6 studs² non couverts |
| 101 | `MET_Chalet_TrailPost` | refuge_foret | solide | 2 | 82,3 % | 1 |  | mur `Iron` (racine) 3,5 studs² non couverts |
| 102 | `MET_KitForest_Rock_L_B` | kit_forest | solide | 1 | 88,7 % | 1 |  | mur `RockFlat` (racine) 3,5 studs² non couverts |
| 103 | `MET_KitShop_SkiRack_A` | kit_shop | solide | 1 | 95,9 % | 1 |  | mur `Orange` (racine) 3,0 studs² non couverts |
| 104 | `MET_KitReward_Timer_A` | kit_reward | solide | 1 | 77,3 % | 1 |  | mur `WoodLight` (racine) 2,9 studs² non couverts |
| 105 | `MET_KitSlope_Turnstile_A` | kit_slope | solide | 1 | 87,9 % | 1 |  | mur `Steel` (racine) 2,9 studs² non couverts |
| 106 | `MET_KitIn_Nightstand_Lamp` | kit_interior_c | solide | 1 | 88,0 % | 1 |  | mur `Glass` (racine) 2,4 studs² non couverts |
| 107 | `MET_Decor_FirSmall_Ribbon` | catalog_commun | solide | 0 | — | 0 |  | aucune Part de collision (collisions par maillage, ancien régime) |
| 108 | `MET_Decor_Snowman_Knit` | catalog_commun | solide | 0 | — | 0 |  | aucune Part de collision (collisions par maillage, ancien régime) |
| 109 | `MET_Facade_Curtains_A` | catalog_rare | solide | 0 | — | 0 |  | aucune Part de collision (collisions par maillage, ancien régime) |

## 3. Corrections proposées par modèle

Boîtes dans le repère du pivot du Model (studs, comme les tables `SPECS`). À recopier dans le script `model_*.py` du lot sous forme de `V.Cols.add` (repère Blender) ou directement dans `SPECS` pour essai ; noms `Fix…` provisoires.

### `MET_KitShop_CheeseShelf_A` (erreur)
Script `finish_kit_shop_studio.luau`, 0 Parts, type solide, FBX `assets/models/kit_shop/cheeseshelf_a.fbx`, emprise 6,1 × 6,7 × 1,6 studs.

Couverture : mur 0,0 % de 135 studs² ; plateau 0,0 % de 51 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Cheese` (racine) | 135,1 | (0,00 ; 3,95 ; 1,79) | 6,14 × 5,49 × 1,62 |
| plateau | `Cheese` (racine) | 50,9 | (-0,05 ; 4,20 ; 1,77) | 6,00 × 5,00 × 1,56 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 3.95, 1.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.14, 5.49, 1.62) }, -- Cheese
{ name = "FixDeck_2", cf = CFrame.new(-0.05, 4.2, 1.77, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6, 5, 1.56) }, -- Cheese
```

### `MET_KitShop_BreadShelf_A` (erreur)
Script `finish_kit_shop_studio.luau`, 0 Parts, type solide, FBX `assets/models/kit_shop/breadshelf_a.fbx`, emprise 6,1 × 6,7 × 1,6 studs.

Couverture : mur 0,0 % de 130 studs² ; rampe 0,0 % de 9 studs² ; plateau 0,0 % de 38 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `BreadDark` (racine) | 129,7 | (0,00 ; 3,95 ; 1,79) | 6,14 × 5,49 × 1,62 |
| plateau | `WoodLight` (racine) | 38,4 | (-0,01 ; 4,20 ; 1,79) | 6,05 × 5,00 × 1,60 |
| rampe | `Bread` (racine) | 8,9 | (-0,00 ; 3,77 ; 1,74) | 5,27 × 3,30 × 1,26 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 3.95, 1.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.14, 5.49, 1.62) }, -- BreadDark
{ name = "FixDeck_2", cf = CFrame.new(-0.01, 4.2, 1.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.05, 5, 1.6) }, -- WoodLight
{ name = "FixRamp_3", cf = CFrame.new(-0, 3.77, 1.74, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.27, 3.3, 1.26) }, -- Bread
```

### `MET_KitV_Corner_Stone` (erreur)
Script `finish_kit_village_studio.luau`, 0 Parts, type solide, FBX `assets/models/kit_village/corner_stone.fbx`, emprise 2,6 × 10,0 × 2,6 studs.

Couverture : mur 0,0 % de 71 studs² ; rampe 0,0 % de 3 studs² ; plateau 0,0 % de 9 studs² ; mur haut 0,0 % de 35 studs² ; toit 0,0 % de 10 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Concrete` (racine) | 70,6 | (-0,90 ; 4,07 ; 0,90) | 2,60 × 5,69 × 2,60 |
| plateau | `Concrete` (racine) | 9,1 | (-1,01 ; 3,96 ; 0,86) | 2,15 × 4,00 × 2,11 |
| rampe | `Concrete` (racine) | 2,6 | (-0,90 ; 3,92 ; 0,88) | 2,60 × 4,07 × 2,53 |
| mur haut | `Concrete` (racine) | 35,2 | (-0,90 ; 8,42 ; 0,90) | 2,60 × 2,79 × 2,60 |
| toit | `Concrete` (racine) | 9,5 | (-0,90 ; 8,94 ; 0,89) | 2,59 × 2,12 × 2,58 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.9, 4.07, 0.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.6, 5.69, 2.6) }, -- Concrete
{ name = "FixDeck_2", cf = CFrame.new(-1.01, 3.96, 0.86, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.15, 4, 2.11) }, -- Concrete
{ name = "FixRamp_3", cf = CFrame.new(-0.9, 3.92, 0.88, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.6, 4.07, 2.53) }, -- Concrete
```

### `MET_KitSlope_SlalomGate_A` (erreur)
Script `finish_kit_slope_studio.luau`, 0 Parts, type solide, FBX `assets/models/kit_slope/slalomgate_a.fbx`, emprise 3,3 × 6,6 × 0,3 studs.

Couverture : mur 0,0 % de 18 studs² ; rampe 0,0 % de 0 studs² ; plateau 0,0 % de 0 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `White` (racine) | 18,4 | (-0,01 ; 3,95 ; -0,00) | 3,27 × 5,18 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.01, 3.95, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.27, 5.18, 1) }, -- White
```

### `MET_KitIn_Oars_Net` (erreur)
Script `finish_lac_gele_studio.luau`, 0 Parts, type solide, FBX `assets/models/chalet_lac/kitin_oars_net.fbx`, emprise 7,6 × 5,8 × 0,6 studs.

Couverture : mur 0,0 % de 13 studs² ; rampe 0,0 % de 6 studs² ; plateau 0,0 % de 0 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Float` (racine) | 12,6 | (-0,04 ; 3,46 ; -0,25) | 7,16 × 4,51 × 1,00 |
| rampe | `Float` (racine) | 5,5 | (0,00 ; 3,35 ; -0,25) | 7,63 × 5,46 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.04, 3.46, -0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.16, 4.51, 1) }, -- Float
{ name = "FixRamp_2", cf = CFrame.new(0, 3.35, -0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.63, 5.46, 1) }, -- Float
```

### `MET_Decor_Deckchair_Plaid` (erreur)
Script `finish_catalog_epic_studio.luau`, 0 Parts, type solide, FBX `assets/models/catalog/decor_deckchair_plaid.fbx`, emprise 2,3 × 2,9 × 4,1 studs.

Couverture : mur 0,0 % de 7 studs² ; rampe 0,0 % de 9 studs² ; plateau 0,0 % de 1 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `WoodLight` (racine) | 8,6 | (-0,00 ; 1,88 ; 0,37) | 2,20 × 1,93 × 3,17 |
| mur | `WoodLight` (racine) | 7,0 | (0,00 ; 1,86 ; 0,31) | 2,30 × 1,32 × 3,08 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-0, 1.88, 0.37, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.2, 1.93, 3.17) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(0, 1.86, 0.31, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.3, 1.32, 3.08) }, -- WoodLight
```

### `MET_Sign_PisteIron_Frame` (erreur)
Script `finish_catalog_epic_studio.luau`, 0 Parts, type solide, FBX `assets/models/catalog/sign_pisteiron_frame.fbx`, emprise 2,9 × 6,8 × 0,6 studs.

Couverture : mur 0,0 % de 4 studs² ; rampe 0,0 % de 0 studs² ; plateau 0,0 % de 1 studs².

- [erreur] aucune Part de collision

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 4,4 | (0,00 ; 4,90 ; -0,01) | 2,92 × 3,90 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.9, -0.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.92, 3.9, 1) }, -- Iron
```

### `MET_School_Ground_A` (à corriger)
Script `finish_v1_beginner_studio.luau`, 25 Parts, type solide, FBX `assets/models/v1/beginner_ground.fbx`, emprise 100,0 × 12,2 × 150,0 studs.

Couverture : mur 56,1 % de 161 studs² ; rampe 91,5 % de 2955 studs² ; plateau 99,9 % de 7383 studs² ; mur haut 8,1 % de 73 studs² ; toit 99,4 % de 3830 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowPack` (racine) | 131,7 | (-44,71 ; 3,70 ; 68,94) | 9,03 × 6,20 × 10,21 |
| rampe | `SnowPack` (racine) | 113,2 | (44,49 ; 3,59 ; 69,02) | 8,97 × 5,94 × 10,41 |
| mur | `White` (racine) | 9,6 | (37,00 ; 5,44 ; -24,04) | 1,00 × 2,61 × 19,41 |
| mur | `WoodLight` (racine) | 8,5 | (-37,00 ; 2,70 ; -62,78) | 1,00 × 1,88 × 14,78 |
| mur | `White` (racine) | 6,1 | (6,02 ; 4,03 ; -69,00) | 1,81 × 4,44 × 1,00 |
| mur | `White` (racine) | 5,9 | (37,00 ; 2,64 ; -57,00) | 1,00 × 2,45 × 15,99 |
| mur | `White` (racine) | 5,7 | (-5,93 ; 4,06 ; -69,00) | 2,04 × 4,83 × 1,00 |
| mur | `WoodLight` (racine) | 5,1 | (-37,00 ; 4,48 ; -33,99) | 1,00 × 2,37 × 6,66 |
| … | 8 trous de plus dans le JSON | | | |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-44.71, 3.7, 68.94, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.03, 6.2, 10.21) }, -- SnowPack
{ name = "FixRamp_2", cf = CFrame.new(44.49, 3.59, 69.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.97, 5.94, 10.41) }, -- SnowPack
{ name = "FixWall_3", cf = CFrame.new(37, 5.44, -24.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 2.61, 19.41) }, -- White
{ name = "FixWall_4", cf = CFrame.new(-37, 2.7, -62.78, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.88, 14.78) }, -- WoodLight
{ name = "FixWall_5", cf = CFrame.new(6.02, 4.03, -69, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.81, 4.44, 1) }, -- White
{ name = "FixWall_6", cf = CFrame.new(37, 2.64, -57, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 2.45, 15.99) }, -- White
```

### `MET_School_Carpet_A` (à corriger)
Script `finish_v1_beginner_studio.luau`, 12 Parts, type solide, FBX `assets/models/v1/beginner_carpet.fbx`, emprise 8,4 × 12,1 × 128,4 studs.

Couverture : mur 87,9 % de 479 studs² ; rampe 52,2 % de 18 studs² ; plateau 95,1 % de 344 studs² ; mur haut 93,0 % de 228 studs² ; toit 95,7 % de 186 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Steel` (racine) | 56,4 | (-0,00 ; 4,12 ; -27,27) | 6,15 × 5,76 × 51,63 |
| plateau | `Steel` (racine) | 7,2 | (0,01 ; 4,21 ; -43,56) | 4,41 × 1,79 × 14,91 |
| plateau | `Steel` (racine) | 6,0 | (0,01 ; 6,24 ; -12,84) | 4,41 × 1,37 × 14,60 |
| plateau | `Steel` (racine) | 3,6 | (0,01 ; 5,15 ; -29,31) | 4,37 × 1,27 × 5,70 |
| mur haut | `Steel` (racine) | 12,5 | (-0,12 ; 7,81 ; -1,45) | 4,68 × 1,49 × 17,08 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0, 4.12, -27.27, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.15, 5.76, 51.63) }, -- Steel
{ name = "FixDeck_2", cf = CFrame.new(0.01, 4.21, -43.56, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.41, 1.79, 14.91) }, -- Steel
{ name = "FixDeck_3", cf = CFrame.new(0.01, 6.24, -12.84, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.41, 1.37, 14.6) }, -- Steel
{ name = "FixDeck_4", cf = CFrame.new(0.01, 5.15, -29.31, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.37, 1.27, 5.7) }, -- Steel
```

### `MET_Village_Cafe` (à corriger)
Script `finish_village_cafe_studio.luau`, 11 Parts, type solide, FBX `assets/models/village/cafe.fbx`, emprise 27,4 × 22,8 × 21,9 studs.

Couverture : mur 94,0 % de 940 studs² ; rampe 89,6 % de 31 studs² ; plateau 97,3 % de 322 studs² ; mur haut 65,4 % de 1117 studs² ; toit 32,3 % de 1635 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 30,7 | (8,59 ; 4,06 ; -6,40) | 4,40 × 5,39 × 4,41 |
| mur | `WoodLight` (racine) | 23,7 | (-8,62 ; 3,88 ; -6,38) | 4,40 × 4,95 × 4,39 |
| plateau | `WoodLight` (racine) | 4,2 | (-8,57 ; 3,00 ; -6,36) | 4,15 × 1,51 × 4,31 |
| plateau | `WoodLight` (racine) | 3,5 | (8,68 ; 3,00 ; -6,41) | 4,02 × 1,51 × 4,19 |
| mur | `Iron` (racine) | 2,4 | (0,00 ; 4,93 ; -2,67) | 5,85 × 1,71 × 1,00 |
| toit | `Snow` (racine) | 1107,2 | (-0,10 ; 14,94 ; 0,79) | 24,21 × 15,62 × 20,02 |
| mur haut | `Iron` (racine) | 387,1 | (-0,02 ; 14,84 ; 0,79) | 24,61 × 15,58 × 20,02 |

```lua
{ name = "FixWall_1", cf = CFrame.new(8.59, 4.06, -6.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.4, 5.39, 4.41) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(-8.62, 3.88, -6.38, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.4, 4.95, 4.39) }, -- WoodLight
{ name = "FixDeck_3", cf = CFrame.new(-8.57, 3, -6.36, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.15, 1.51, 4.31) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(8.68, 3, -6.41, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.02, 1.51, 4.19) }, -- WoodLight
{ name = "FixWall_5", cf = CFrame.new(0, 4.93, -2.67, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.85, 1.71, 1) }, -- Iron
```

### `MET_AltBar_1` (à corriger)
Script `finish_v1_altbar_studio.luau`, 11 Parts, type solide, FBX `assets/models/v1/altbar_1.fbx`, emprise 32,0 × 8,8 × 18,8 studs.

Couverture : mur 92,9 % de 325 studs² ; rampe 95,6 % de 12 studs² ; plateau 91,3 % de 156 studs² ; mur haut 0,0 % de 4 studs² ; toit 0,0 % de 1 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 11,4 | (-9,92 ; 4,00 ; 3,37) | 7,84 × 4,88 × 14,34 |
| mur | `Iron` (racine) | 11,0 | (5,53 ; 4,11 ; 4,87) | 13,43 × 5,12 × 11,34 |
| plateau | `WoodLight` (racine) | 5,7 | (4,66 ; 3,78 ; 3,80) | 15,11 × 3,71 × 9,19 |
| plateau | `WoodLight` (racine) | 3,3 | (-8,54 ; 2,35 ; -3,51) | 4,10 × 1,00 × 1,00 |
| plateau | `WoodLight` (racine) | 2,8 | (-10,23 ; 2,19 ; 5,55) | 7,14 × 1,00 × 9,96 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-9.92, 4, 3.37, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.84, 4.88, 14.34) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(5.53, 4.11, 4.87, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(13.43, 5.12, 11.34) }, -- Iron
{ name = "FixDeck_3", cf = CFrame.new(4.66, 3.78, 3.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.11, 3.71, 9.19) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(-8.54, 2.35, -3.51, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.1, 1, 1) }, -- WoodLight
{ name = "FixDeck_5", cf = CFrame.new(-10.23, 2.19, 5.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.14, 1, 9.96) }, -- WoodLight
```

### `MET_Hotel_3` (à corriger)
Script `finish_v1_hotel_studio.luau`, 16 Parts, type solide, couvert aussi par : `MET_Hotel_1`, `MET_Hotel_2`, FBX `assets/models/v1/hotel_3.fbx`, emprise 56,9 × 51,4 × 33,6 studs.

Couverture : mur 87,6 % de 219 studs² ; rampe 61,0 % de 14 studs² ; plateau 92,4 % de 65 studs² ; mur haut 95,3 % de 2024 studs² ; toit 96,3 % de 5531 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 14,4 | (27,61 ; 3,83 ; -5,28) | 4,89 × 4,79 × 4,17 |
| mur | `WoodLight` (racine) | 12,2 | (27,60 ; 3,88 ; 3,81) | 4,99 × 4,96 × 3,90 |
| rampe | `SnowShade` (racine) | 2,7 | (-23,91 ; 0,75 ; 11,71) | 1,00 × 1,00 × 1,96 |
| toit | `Snow` (racine) | 100,0 | (-0,00 ; 51,00 ; 4,98) | 2,54 × 1,00 × 29,91 |
| mur haut | `Snow` (racine) | 43,6 | (15,43 ; 19,60 ; -10,53) | 14,26 × 5,30 × 1,80 |
| toit | `Snow` (racine) | 38,5 | (0,01 ; 29,62 ; -10,80) | 33,08 × 1,00 × 1,00 |
| toit | `Snow` (racine) | 17,7 | (15,43 ; 19,68 ; -10,51) | 14,25 × 5,17 × 1,82 |
| mur haut | `Snow` (racine) | 13,8 | (0,00 ; 50,74 ; -0,93) | 2,71 × 1,00 × 12,82 |
| … | 4 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(27.61, 3.83, -5.28, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.89, 4.79, 4.17) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(27.6, 3.88, 3.81, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.99, 4.96, 3.9) }, -- WoodLight
{ name = "FixRamp_3", cf = CFrame.new(-23.91, 0.75, 11.71, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.96) }, -- SnowShade
```

### `MET_School_Annex_1` (à corriger)
Script `finish_v1_school_l2_studio.luau`, 28 Parts, type solide, FBX `assets/models/v1/school_l2_1.fbx`, emprise 40,0 × 6,8 × 28,0 studs.

Couverture : mur 92,7 % de 286 studs² ; rampe 97,5 % de 256 studs² ; plateau 99,4 % de 382 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Steel` (racine) | 20,7 | (-8,58 ; 3,47 ; -0,15) | 12,65 × 3,77 × 21,70 |
| rampe | `Steel` (racine) | 5,6 | (-8,51 ; 3,90 ; -0,75) | 11,54 × 2,80 × 13,83 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-8.58, 3.47, -0.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.65, 3.77, 21.7) }, -- Steel
{ name = "FixRamp_2", cf = CFrame.new(-8.51, 3.9, -0.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.54, 2.8, 13.83) }, -- Steel
```

### `MET_School_Building_1` (à corriger)
Script `finish_v1_school_studio.luau`, 9 Parts, type solide, FBX `assets/models/v1/school_1.fbx`, emprise 38,0 × 12,4 × 27,1 studs.

Couverture : mur 97,1 % de 681 studs² ; rampe 90,0 % de 16 studs² ; plateau 99,4 % de 856 studs² ; mur haut 99,6 % de 85 studs² ; toit 89,3 % de 4 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (Worksite) | 10,5 | (-14,41 ; 4,06 ; -8,25) | 1,44 × 5,49 × 1,07 |
| mur | `Timber` (racine) | 8,8 | (-8,05 ; 4,51 ; 0,50) | 2,12 × 1,80 × 2,60 |
| plateau | `WoodLight` (racine) | 4,2 | (-7,98 ; 5,50 ; 0,34) | 1,33 × 1,00 × 2,11 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-14.41, 4.06, -8.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.44, 5.49, 1.07) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(-8.05, 4.51, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.12, 1.8, 2.6) }, -- Timber
{ name = "FixDeck_3", cf = CFrame.new(-7.98, 5.5, 0.34, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.33, 1, 2.11) }, -- WoodLight
```

### `MET_Village_TunnelPortal_A` (à corriger)
Script `finish_tunnel_portal_studio.luau`, 11 Parts, type solide, FBX `assets/models/village/tunnel_portal.fbx`, emprise 67,0 × 30,9 × 48,2 studs.

Couverture : mur 100,0 % de 2217 studs² ; rampe 74,0 % de 76 studs² ; plateau 100,0 % de 45 studs² ; mur haut 96,9 % de 5690 studs² ; toit 85,8 % de 1924 studs².

- [mineur] `WingL` : dépasse l'objet de 10.1 studs
- [mineur] `WingR` : dépasse l'objet de 10.1 studs

| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowShade` (racine) | 10,8 | (-19,18 ; 1,31 ; -3,08) | 3,89 × 1,00 × 1,81 |
| rampe | `SnowShade` (racine) | 9,0 | (18,68 ; 1,38 ; -2,99) | 4,30 × 1,00 × 1,94 |
| mur haut | `Stone` (racine) | 89,1 | (6,40 ; 18,83 ; 10,56) | 3,70 × 4,83 × 22,03 |
| toit | `Snow` (racine) | 85,6 | (26,57 ; 16,41 ; -11,17) | 9,61 × 16,91 × 18,58 |
| mur haut | `Stone` (racine) | 80,1 | (-6,18 ; 18,85 ; 10,83) | 4,10 × 4,80 × 22,55 |
| toit | `Snow` (racine) | 79,7 | (-26,54 ; 16,56 ; -10,77) | 9,18 × 16,79 × 17,39 |
| toit | `Roof` (racine) | 60,8 | (-6,85 ; 19,24 ; 10,96) | 2,76 × 3,98 × 22,49 |
| toit | `Roof` (racine) | 47,8 | (6,71 ; 20,10 ; 11,00) | 3,07 × 2,22 × 22,40 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-19.18, 1.31, -3.08, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.89, 1, 1.81) }, -- SnowShade
{ name = "FixRamp_2", cf = CFrame.new(18.68, 1.38, -2.99, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.3, 1, 1.94) }, -- SnowShade
```

### `MET_Village_Resto_1` (à corriger)
Script `finish_village_resto_studio.luau`, 5 Parts, type solide, FBX `assets/models/village/resto_1.fbx`, emprise 33,9 × 25,1 × 19,6 studs.

Couverture : mur 99,2 % de 1672 studs² ; rampe 85,2 % de 46 studs² ; plateau 99,3 % de 150 studs² ; mur haut 67,5 % de 1662 studs² ; toit 37,5 % de 2944 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Slate` (racine) | 11,0 | (19,83 ; 6,50 ; 8,96) | 1,00 × 1,00 × 10,27 |
| rampe | `Slate` (racine) | 3,0 | (19,80 ; 6,78 ; 8,28) | 1,00 × 1,00 × 5,64 |
| mur | `Iron` (racine) | 2,4 | (0,00 ; 4,93 ; -3,07) | 6,45 × 1,72 × 1,00 |
| toit | `Snow` (Roof) | 1838,5 | (2,89 ; 16,20 ; 6,01) | 33,82 × 17,76 × 18,39 |
| mur haut | `Snow` (Roof) | 540,6 | (2,91 ; 15,96 ; 6,00) | 33,88 × 17,78 × 18,40 |

```lua
{ name = "FixWall_1", cf = CFrame.new(19.83, 6.5, 8.96, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 10.27) }, -- Slate
{ name = "FixRamp_2", cf = CFrame.new(19.8, 6.78, 8.28, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 5.64) }, -- Slate
{ name = "FixWall_3", cf = CFrame.new(0, 4.93, -3.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.45, 1.72, 1) }, -- Iron
```

### `MET_Tree_ControlDesk` (à corriger)
Script `finish_tree_lot2_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/control_desk.fbx`, emprise 2,5 × 5,4 × 1,8 studs.

Couverture : mur 85,7 % de 25 studs² ; rampe 35,0 % de 11 studs² ; plateau 89,1 % de 3 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Snow` (racine) | 7,1 | (-0,00 ; 5,01 ; 0,19) | 2,28 × 1,00 × 1,35 |
| mur | `Snow` (racine) | 3,6 | (0,00 ; 4,80 ; 0,21) | 2,40 × 1,11 × 1,48 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-0, 5.01, 0.19, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.28, 1, 1.35) }, -- Snow
{ name = "FixWall_2", cf = CFrame.new(0, 4.8, 0.21, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.4, 1.11, 1.48) }, -- Snow
```

### `MET_Tree_CrepeStand` (à corriger)
Script `finish_tree_lot2_studio.luau`, 2 Parts, type solide, FBX `assets/models/tree/crepe_stand.fbx`, emprise 6,0 × 9,0 × 3,1 studs.

Couverture : mur 97,1 % de 52 studs² ; rampe 12,6 % de 11 studs² ; plateau 98,8 % de 35 studs² ; mur haut 100,0 % de 18 studs² ; toit 99,4 % de 14 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Snow` (racine) | 9,2 | (-0,04 ; 6,56 ; -1,12) | 5,80 × 1,00 × 1,09 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-0.04, 6.56, -1.12, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.8, 1, 1.09) }, -- Snow
```

### `MET_Tree_MulledCauldron` (à corriger)
Script `finish_tree_lot1_studio.luau`, 4 Parts, type solide, FBX `assets/models/tree/mulled_cauldron.fbx`, emprise 8,3 × 7,7 × 4,7 studs.

Couverture : mur 83,7 % de 47 studs² ; rampe 81,2 % de 1 studs² ; plateau 98,4 % de 10 studs² ; mur haut 100,0 % de 1 studs² ; toit 100,0 % de 1 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 7,7 | (-0,04 ; 5,30 ; -0,60) | 5,85 × 2,67 × 2,05 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.04, 5.3, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.85, 2.67, 2.05) }, -- Iron
```

### `MET_AltBar_2` (à corriger)
Script `finish_v1_altbar_studio.luau`, 8 Parts, type solide, couvert aussi par : `MET_AltBar_1`, FBX `assets/models/v1/altbar_2.fbx`, emprise 31,8 × 17,4 × 19,5 studs.

Couverture : mur 99,4 % de 742 studs² ; rampe 91,6 % de 12 studs² ; plateau 97,1 % de 184 studs² ; mur haut 87,0 % de 552 studs² ; toit 82,2 % de 923 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| plateau | `Iron` (racine) | 4,8 | (5,61 ; 5,47 ; 8,71) | 1,73 × 1,00 × 1,59 |
| mur | `Wine` (racine) | 2,5 | (5,60 ; 5,41 ; 8,87) | 1,80 × 1,00 × 1,74 |
| toit | `Snow` (racine) | 132,3 | (-7,50 ; 16,13 ; 6,50) | 7,72 × 2,47 × 10,78 |
| mur haut | `Snow` (racine) | 60,9 | (-8,04 ; 15,93 ; 6,50) | 6,13 × 2,14 × 10,81 |
| toit | `SnowShade` (racine) | 31,7 | (-6,30 ; 8,06 ; 0,58) | 9,98 × 1,33 × 1,33 |
| mur haut | `Iron` (racine) | 10,9 | (1,53 ; 7,87 ; 2,40) | 25,67 × 1,72 × 11,06 |

```lua
{ name = "FixDeck_1", cf = CFrame.new(5.61, 5.47, 8.71, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.73, 1, 1.59) }, -- Iron
{ name = "FixWall_2", cf = CFrame.new(5.6, 5.41, 8.87, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.8, 1, 1.74) }, -- Wine
```

### `MET_Hotel_Annex_2` (à corriger)
Script `finish_v1_hotel_l2_studio.luau`, 10 Parts, type solide, couvert aussi par : `MET_Hotel_Annex_1`, FBX `assets/models/v1/hotel_l2_2.fbx`, emprise 45,0 × 11,3 × 10,0 studs.

Couverture : mur 98,7 % de 755 studs² ; rampe 90,3 % de 16 studs² ; plateau 99,7 % de 364 studs² ; mur haut 100,0 % de 465 studs² ; toit 100,0 % de 340 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 3,5 | (-19,60 ; 4,76 ; -8,26) | 1,00 × 3,61 × 1,00 |
| mur | `Iron` (racine) | 3,5 | (19,60 ; 5,13 ; -8,24) | 1,00 × 1,38 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-19.6, 4.76, -8.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 3.61, 1) }, -- Iron
{ name = "FixWall_2", cf = CFrame.new(19.6, 5.13, -8.24, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.38, 1) }, -- Iron
```

### `MET_SummitChalet_01_Foundation` (à corriger)
Script `finish_summit_chalet_studio.luau`, 11 Parts, type solide, couvert aussi par : `MET_SummitChalet_02_Frame`, `MET_SummitChalet_03_Ground`, FBX `assets/models/buildings/summit_chalet_01_foundation.fbx`, emprise 46,8 × 6,5 × 36,5 studs.

Couverture : mur 100,0 % de 1741 studs² ; rampe 94,1 % de 27 studs² ; plateau 99,7 % de 1641 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| plateau | `Stone` (racine) | 3,0 | (-6,59 ; 2,36 ; -12,17) | 1,00 × 1,00 × 2,41 |
| plateau | `Stone` (racine) | 2,3 | (6,58 ; 2,36 ; -11,88) | 1,00 × 1,00 × 1,04 |

```lua
{ name = "FixDeck_1", cf = CFrame.new(-6.59, 2.36, -12.17, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 2.41) }, -- Stone
{ name = "FixDeck_2", cf = CFrame.new(6.58, 2.36, -11.88, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.04) }, -- Stone
```

### `MET_Treehouse_1` (à corriger)
Script `finish_v1_treehouse_studio.luau`, 11 Parts, type solide, FBX `assets/models/v1/treehouse_1.fbx`, emprise 23,1 × 44,9 × 18,4 studs.

Couverture : mur 95,6 % de 108 studs² ; rampe 100,0 % de 5 studs² ; plateau 56,7 % de 4 studs² ; mur haut 65,5 % de 1031 studs² ; toit 71,3 % de 684 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (Worksite) | 4,6 | (7,90 ; 3,59 ; 2,79) | 1,36 × 1,07 × 1,24 |
| mur haut | `Snow` (racine) | 104,4 | (-8,45 ; 35,07 ; 8,30) | 3,80 × 18,45 × 3,86 |
| mur haut | `Timber` (racine) | 96,1 | (0,50 ; 14,24 ; 2,44) | 15,10 × 14,20 × 12,26 |
| mur haut | `Snow` (racine) | 82,4 | (8,67 ; 34,33 ; 7,97) | 3,14 × 16,33 × 2,92 |
| mur haut | `Snow` (racine) | 72,5 | (-8,39 ; 33,29 ; -3,36) | 2,62 × 14,94 × 2,79 |
| toit | `Snow` (racine) | 56,4 | (8,30 ; 30,12 ; 8,17) | 4,09 × 5,87 × 4,21 |
| toit | `Snow` (racine) | 53,0 | (-8,51 ; 29,61 ; -3,52) | 3,96 × 5,07 × 5,08 |
| toit | `WoodLight` (Worksite) | 47,9 | (-1,93 ; 11,16 ; 4,40) | 8,00 × 4,19 × 7,77 |
| … | 1 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(7.9, 3.59, 2.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.36, 1.07, 1.24) }, -- Iron
```

### `MET_Tree_CounterBell` (à corriger)
Script `finish_tree_lot1_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/counter_bell.fbx`, emprise 1,4 × 8,1 × 3,4 studs.

Couverture : mur 73,9 % de 15 studs² ; rampe 30,2 % de 1 studs² ; plateau 3,3 % de 2 studs² ; mur haut 54,4 % de 6 studs² ; toit 10,1 % de 7 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Brass` (Bell) | 4,0 | (0,01 ; 6,18 ; -1,91) | 1,28 × 1,33 × 1,09 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.01, 6.18, -1.91, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.28, 1.33, 1.09) }, -- Brass
```

### `MET_Tree_TeaThermos` (à corriger)
Script `finish_tree_lot2_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/tea_thermos.fbx`, emprise 1,9 × 5,0 × 1,9 studs.

Couverture : mur 69,5 % de 10 studs² ; rampe 0,0 % de 0 studs² ; plateau 80,2 % de 6 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Steel` (racine) | 3,0 | (-0,23 ; 4,38 ; 0,04) | 1,00 × 1,14 × 1,07 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.23, 4.38, 0.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.14, 1.07) }, -- Steel
```

### `MET_Tree_ServicePlatform` (à corriger)
Script `finish_tree_lot2_studio.luau`, 4 Parts, type solide, FBX `assets/models/tree/service_platform.fbx`, emprise 4,4 × 9,4 × 6,0 studs.

Couverture : mur 97,0 % de 82 studs² ; rampe 55,2 % de 1 studs² ; plateau 96,6 % de 14 studs² ; mur haut 100,0 % de 26 studs² ; toit 99,1 % de 5 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Timber` (racine) | 2,5 | (-0,30 ; 1,54 ; -3,25) | 1,40 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.3, 1.54, -3.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.4, 1, 1) }, -- Timber
```

### `MET_Hotel_1` (à corriger)
Script `finish_v1_hotel_studio.luau`, 5 Parts, type solide, FBX `assets/models/v1/hotel_1.fbx`, emprise 55,8 × 65,6 × 33,7 studs.

Couverture : mur 100,0 % de 2059 studs² ; rampe 89,9 % de 23 studs² ; plateau 100,0 % de 85 studs² ; mur haut 90,9 % de 2721 studs² ; toit 97,8 % de 4015 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowShade` (racine) | 2,3 | (23,83 ; 0,75 ; 8,52) | 1,00 × 1,00 × 2,31 |
| mur haut | `Yellow` (Worksite) | 154,7 | (5,67 ; 59,95 ; 15,27) | 51,45 × 11,33 × 4,45 |
| mur haut | `WoodLight` (Worksite) | 68,5 | (-4,00 ; 27,71 ; 16,52) | 8,00 × 9,78 × 1,96 |
| toit | `Yellow` (Worksite) | 54,5 | (5,66 ; 60,64 ; 15,22) | 51,37 × 7,27 × 4,30 |
| toit | `WoodLight` (Worksite) | 27,5 | (-3,90 ; 25,60 ; 16,54) | 7,41 × 4,40 × 1,85 |
| mur haut | `Steel` (Worksite) | 8,2 | (-4,00 ; 44,60 ; 16,50) | 1,00 × 10,56 × 1,00 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(23.83, 0.75, 8.52, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 2.31) }, -- SnowShade
```

### `MET_Pad_Ornate_Small` (à corriger)
Script `finish_pad_ornate_studio.luau`, 5 Parts, type solide, FBX `assets/models/pads/pad_ornate_small.fbx`, emprise 7,0 × 2,6 × 7,0 studs.

Couverture : mur 92,9 % de 6 studs² ; rampe 50,2 % de 4 studs² ; plateau 99,7 % de 8 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Iron` (racine) | 2,1 | (0,12 ; 1,87 ; 0,05) | 6,06 × 1,00 × 6,26 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(0.12, 1.87, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.06, 1, 6.26) }, -- Iron
```

### `MET_Tree_EngineHeater` (à corriger)
Script `finish_tree_lot2_studio.luau`, 2 Parts, type solide, FBX `assets/models/tree/engine_heater.fbx`, emprise 2,7 × 5,8 × 5,2 studs.

Couverture : mur 89,3 % de 20 studs² ; rampe 64,6 % de 3 studs² ; plateau 100,0 % de 5 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Rubber` (racine) | 2,1 | (-0,41 ; 1,71 ; -2,16) | 1,00 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.41, 1.71, -2.16, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1) }, -- Rubber
```

### `MET_Building_GroomerGarage_A` (à corriger)
Script `finish_garage_v3_studio.luau`, 0 Parts, type solide, FBX `assets/models/buildings/groomer_garage.fbx`, emprise 20,0 × 20,0 × 28,0 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Building_Rental_L1_V3` (à corriger)
Script `finish_rental_l1_v3_studio.luau`, 0 Parts, type solide, FBX `assets/models/buildings/rental_l1_v3.fbx`, emprise 16,5 × 14,7 × 12,5 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Building_Rental_L2_V2` (à corriger)
Script `finish_rental_l2_v2_studio.luau`, 0 Parts, type solide, FBX `assets/models/buildings/rental_l2_v2.fbx`, emprise 19,7 × 17,8 × 13,9 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Vehicle_Groomer_A` (à corriger)
Script `finish_groomer_studio.luau`, 0 Parts, type solide, FBX `assets/models/vehicles/groomer.fbx`, emprise 13,5 × 11,1 × 25,5 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Village_Train_Car` (à corriger)
Script `finish_village_train_studio.luau`, 0 Parts, type solide, FBX `assets/models/village/train_car.fbx`, emprise 10,7 × 14,0 × 23,0 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Village_Train_Loco` (à corriger)
Script `finish_village_train_studio.luau`, 0 Parts, type solide, FBX `assets/models/village/train_loco.fbx`, emprise 10,7 × 15,4 × 19,2 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_LakeChalet_01_Stilts` (à corriger)
Script `finish_lac_gele_studio.luau`, 9 Parts, type solide, FBX `assets/models/chalet_lac/lake_01_stilts.fbx`, emprise 65,6 × 6,5 × 48,7 studs.

Couverture : mur 85,0 % de 2772 studs² ; rampe 21,8 % de 141 studs² ; plateau 99,9 % de 3002 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 68,6 | (18,57 ; 2,38 ; -0,50) | 1,08 × 2,33 × 39,05 |
| mur | `WoodLight` (racine) | 61,1 | (3,72 ; 2,43 ; -0,50) | 1,09 × 2,43 × 39,05 |
| mur | `WoodLight` (racine) | 58,4 | (-26,00 ; 2,43 ; -0,52) | 1,09 × 2,42 × 39,00 |
| mur | `WoodLight` (racine) | 39,7 | (-11,14 ; 2,42 ; 8,02) | 1,07 × 2,44 × 22,00 |
| rampe | `Stone` (racine) | 22,9 | (-14,86 ; 1,85 ; 4,32) | 9,22 × 2,49 × 38,56 |
| mur | `WoodLight` (racine) | 22,8 | (-11,15 ; 2,47 ; -13,90) | 1,09 × 2,36 × 11,86 |
| rampe | `SnowShade` (racine) | 19,8 | (28,81 ; 0,84 ; 21,97) | 7,40 × 1,00 × 8,72 |
| rampe | `Stone` (racine) | 19,3 | (14,86 ; 1,94 ; 5,97) | 9,22 × 2,66 × 35,43 |
| … | 27 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(18.57, 2.38, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.08, 2.33, 39.05) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(3.72, 2.43, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.09, 2.43, 39.05) }, -- WoodLight
{ name = "FixWall_3", cf = CFrame.new(-26, 2.43, -0.52, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.09, 2.42, 39) }, -- WoodLight
{ name = "FixWall_4", cf = CFrame.new(-11.14, 2.42, 8.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.07, 2.44, 22) }, -- WoodLight
{ name = "FixRamp_5", cf = CFrame.new(-14.86, 1.85, 4.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.22, 2.49, 38.56) }, -- Stone
{ name = "FixWall_6", cf = CFrame.new(-11.15, 2.47, -13.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.09, 2.36, 11.86) }, -- WoodLight
```

### `MET_Story_OldCabin_1` (à corriger)
Script `finish_kit_story_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_story/oldcabin_1.fbx`, emprise 8,6 × 13,6 × 11,0 studs.

Couverture : mur 19,2 % de 466 studs² ; rampe 99,6 % de 27 studs² ; plateau 18,4 % de 38 studs² ; mur haut 23,2 % de 52 studs² ; toit 93,7 % de 85 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `GlassDark` (racine) | 376,4 | (0,02 ; 3,42 ; -0,00) | 8,59 × 4,25 × 10,96 |
| plateau | `Cream` (racine) | 31,4 | (0,03 ; 3,18 ; -0,02) | 8,55 × 3,28 × 10,86 |
| mur haut | `Steel` (racine) | 40,0 | (0,00 ; 11,03 ; 0,13) | 1,20 × 5,01 × 4,24 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.02, 3.42, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.59, 4.25, 10.96) }, -- GlassDark
{ name = "FixDeck_2", cf = CFrame.new(0.03, 3.18, -0.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.55, 3.28, 10.86) }, -- Cream
```

### `MET_KitChair_StationBottom_A` (à corriger)
Script `finish_kit_chair_studio.luau`, 3 Parts, type solide, FBX `assets/models/kit_chair/stationbottom_a.fbx`, emprise 26,3 × 21,3 × 18,7 studs.

Couverture : mur 71,3 % de 462 studs² ; rampe 5,6 % de 15 studs² ; plateau 49,6 % de 80 studs² ; mur haut 4,2 % de 590 studs² ; toit 4,3 % de 1330 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 77,7 | (0,05 ; 4,35 ; 3,13) | 16,80 × 5,18 × 9,65 |
| mur | `Concrete` (racine) | 21,5 | (7,40 ; 4,22 ; -7,00) | 1,90 × 4,73 × 1,90 |
| plateau | `Iron` (racine) | 21,3 | (0,05 ; 3,35 ; 7,03) | 16,64 × 1,00 × 1,76 |
| mur | `Concrete` (racine) | 20,7 | (-7,40 ; 4,49 ; -7,00) | 1,90 × 4,61 × 1,90 |
| mur | `Steel` (racine) | 10,3 | (-0,00 ; 4,35 ; -2,01) | 1,00 × 4,92 × 1,05 |
| plateau | `Concrete` (racine) | 9,1 | (-7,42 ; 3,40 ; -7,01) | 1,62 × 1,00 × 1,65 |
| plateau | `Concrete` (racine) | 9,1 | (7,38 ; 3,40 ; -6,84) | 1,50 × 1,00 × 1,27 |
| rampe | `Steel` (racine) | 6,9 | (5,24 ; 5,20 ; 3,19) | 6,38 × 3,57 × 9,50 |
| … | 4 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.05, 4.35, 3.13, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.8, 5.18, 9.65) }, -- Iron
{ name = "FixWall_2", cf = CFrame.new(7.4, 4.22, -7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.9, 4.73, 1.9) }, -- Concrete
{ name = "FixDeck_3", cf = CFrame.new(0.05, 3.35, 7.03, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.64, 1, 1.76) }, -- Iron
{ name = "FixWall_4", cf = CFrame.new(-7.4, 4.49, -7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.9, 4.61, 1.9) }, -- Concrete
{ name = "FixWall_5", cf = CFrame.new(-0, 4.35, -2.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 4.92, 1.05) }, -- Steel
{ name = "FixDeck_6", cf = CFrame.new(-7.42, 3.4, -7.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.62, 1, 1.65) }, -- Concrete
```

### `MET_KitStreet_Bridge_Stone` (à corriger)
Script `finish_kit_street_studio.luau`, 26 Parts, type solide, FBX `assets/models/kit_street/bridge_stone.fbx`, emprise 44,0 × 14,6 × 10,3 studs.

Couverture : mur 72,6 % de 651 studs² ; rampe 95,6 % de 163 studs² ; plateau 0,0 % de 0 studs² ; mur haut 92,4 % de 848 studs² ; toit 96,8 % de 688 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Stone` (racine) | 178,6 | (-0,58 ; 4,24 ; -0,00) | 26,40 × 5,52 × 10,03 |
| mur haut | `Stone` (racine) | 28,9 | (-0,94 ; 7,43 ; 4,86) | 12,11 × 1,00 × 1,00 |
| mur haut | `Stone` (racine) | 26,0 | (-0,78 ; 7,46 ; -4,87) | 15,18 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.58, 4.24, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(26.4, 5.52, 10.03) }, -- Stone
```

### `MET_LakeChalet_04_Pontoon` (à corriger)
Script `finish_lac_gele_studio.luau`, 19 Parts, type solide, FBX `assets/models/chalet_lac/lake_04_pontoon.fbx`, emprise 60,8 × 9,9 × 11,6 studs.

Couverture : mur 80,1 % de 406 studs² ; rampe 97,1 % de 20 studs² ; plateau 51,3 % de 146 studs² ; mur haut 32,1 % de 17 studs² ; toit 15,2 % de 38 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Snow` (racine) | 56,1 | (-23,00 ; 3,98 ; -26,42) | 34,84 × 5,54 × 11,06 |
| plateau | `WoodLight` (racine) | 55,0 | (-23,02 ; 1,45 ; -26,41) | 31,69 × 1,00 × 10,87 |
| mur | `WoodLight` (racine) | 24,9 | (12,57 ; 4,41 ; -28,38) | 11,94 × 4,88 × 4,25 |
| plateau | `WoodLight` (racine) | 16,2 | (12,50 ; 4,73 ; -28,37) | 11,77 × 4,26 × 4,20 |
| toit | `Snow` (racine) | 29,6 | (16,56 ; 8,21 ; -28,59) | 6,52 × 1,22 × 4,52 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-23, 3.98, -26.42, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(34.84, 5.54, 11.06) }, -- Snow
{ name = "FixDeck_2", cf = CFrame.new(-23.02, 1.45, -26.41, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(31.69, 1, 10.87) }, -- WoodLight
{ name = "FixWall_3", cf = CFrame.new(12.57, 4.41, -28.38, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.94, 4.88, 4.25) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(12.5, 4.73, -28.37, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.77, 4.26, 4.2) }, -- WoodLight
```

### `MET_LakeChalet_05_FishingHuts` (à corriger)
Script `finish_lac_gele_studio.luau`, 4 Parts, type solide, FBX `assets/models/chalet_lac/lake_05_fishinghuts.fbx`, emprise 19,5 × 7,2 × 17,3 studs.

Couverture : mur 88,0 % de 342 studs² ; rampe 49,1 % de 203 studs² ; plateau 93,4 % de 76 studs² ; toit 0,0 % de 1 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Snow` (racine) | 103,4 | (31,76 ; 3,83 ; -22,00) | 17,54 × 6,26 × 15,81 |
| mur | `Snow` (racine) | 41,1 | (31,78 ; 4,05 ; -21,99) | 17,51 × 5,69 × 15,85 |
| plateau | `Timber` (racine) | 4,4 | (28,93 ; 4,05 ; -22,43) | 11,64 × 5,70 × 6,11 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(31.76, 3.83, -22, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(17.54, 6.26, 15.81) }, -- Snow
{ name = "FixWall_2", cf = CFrame.new(31.78, 4.05, -21.99, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(17.51, 5.69, 15.85) }, -- Snow
{ name = "FixDeck_3", cf = CFrame.new(28.93, 4.05, -22.43, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.64, 5.7, 6.11) }, -- Timber
```

### `MET_Building_Counter_Trim` (à corriger)
Script `finish_station_embellir_station_studio.luau`, 0 Parts, type habillage, FBX `assets/models/buildings/counter_trim.fbx`, emprise 10,7 × 8,3 × 8,2 studs.

Couverture : mur 0,0 % de 118 studs² ; rampe 0,0 % de 13 studs² ; plateau 0,0 % de 7 studs² ; mur haut 0,0 % de 8 studs² ; toit 0,0 % de 2 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 118,4 | (-0,00 ; 4,08 ; 1,91) | 10,16 × 5,75 × 8,19 |
| rampe | `WoodLight` (racine) | 13,1 | (0,02 ; 4,72 ; 1,57) | 10,05 × 4,54 × 6,62 |
| plateau | `WoodLight` (racine) | 6,7 | (-0,01 ; 4,42 ; 2,29) | 9,96 × 4,35 × 7,29 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0, 4.08, 1.91, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.16, 5.75, 8.19) }, -- WoodLight
{ name = "FixRamp_2", cf = CFrame.new(0.02, 4.72, 1.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.05, 4.54, 6.62) }, -- WoodLight
{ name = "FixDeck_3", cf = CFrame.new(-0.01, 4.42, 2.29, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.96, 4.35, 7.29) }, -- WoodLight
```

### `MET_KitChair_StationTop_A` (à corriger)
Script `finish_kit_chair_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_chair/stationtop_a.fbx`, emprise 18,0 × 19,0 × 14,7 studs.

Couverture : mur 30,0 % de 143 studs² ; rampe 0,0 % de 4 studs² ; plateau 3,2 % de 38 studs² ; mur haut 4,9 % de 451 studs² ; toit 1,1 % de 736 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Concrete` (racine) | 54,2 | (-0,00 ; 4,27 ; -3,69) | 12,70 × 4,99 × 4,52 |
| mur | `Concrete` (racine) | 24,1 | (-5,40 ; 4,03 ; 5,00) | 1,90 × 4,43 × 1,90 |
| mur | `Concrete` (racine) | 21,5 | (5,40 ; 4,42 ; 5,00) | 1,90 × 4,92 × 1,90 |
| plateau | `Concrete` (racine) | 9,1 | (-5,41 ; 3,40 ; 5,01) | 1,65 × 1,00 × 1,29 |
| plateau | `Concrete` (racine) | 9,1 | (-5,45 ; 3,40 ; -4,99) | 1,64 × 1,00 × 1,66 |
| plateau | `Concrete` (racine) | 9,1 | (5,40 ; 3,40 ; 5,04) | 1,33 × 1,00 × 1,57 |
| plateau | `Concrete` (racine) | 9,1 | (5,40 ; 3,40 ; -5,01) | 1,62 × 1,00 × 1,71 |
| toit | `Snow` (racine) | 727,6 | (-0,00 ; 14,41 ; 0,05) | 17,98 × 9,12 × 14,70 |
| … | 1 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0, 4.27, -3.69, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.7, 4.99, 4.52) }, -- Concrete
{ name = "FixWall_2", cf = CFrame.new(-5.4, 4.03, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.9, 4.43, 1.9) }, -- Concrete
{ name = "FixWall_3", cf = CFrame.new(5.4, 4.42, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.9, 4.92, 1.9) }, -- Concrete
{ name = "FixDeck_4", cf = CFrame.new(-5.41, 3.4, 5.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.65, 1, 1.29) }, -- Concrete
{ name = "FixDeck_5", cf = CFrame.new(-5.45, 3.4, -4.99, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.64, 1, 1.66) }, -- Concrete
{ name = "FixDeck_6", cf = CFrame.new(5.4, 3.4, 5.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.33, 1, 1.57) }, -- Concrete
```

### `MET_KitChair_StationBottom_A_Look2` (à corriger)
Script `finish_kit_chair_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_chair/stationbottom_a_look2.fbx`, emprise 25,8 × 20,7 × 18,6 studs.

Couverture : mur 71,2 % de 394 studs² ; rampe 6,7 % de 7 studs² ; plateau 93,3 % de 41 studs² ; mur haut 1,5 % de 465 studs² ; toit 5,1 % de 1278 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 55,3 | (0,00 ; 4,30 ; 3,10) | 15,56 × 5,09 × 9,59 |
| mur | `Steel` (racine) | 25,6 | (0,00 ; 4,38 ; -0,01) | 1,24 × 5,13 × 1,25 |
| mur | `WoodLight` (racine) | 17,2 | (7,40 ; 4,33 ; -7,00) | 1,00 × 5,16 × 1,00 |
| mur | `WoodLight` (racine) | 14,4 | (-7,40 ; 4,37 ; -7,00) | 1,00 × 5,10 × 1,00 |
| rampe | `WoodLight` (Cabin) | 2,9 | (14,75 ; 6,84 ; 2,90) | 1,00 × 1,00 × 2,84 |
| plateau | `Iron` (Gates) | 2,7 | (-0,33 ; 3,35 ; 7,60) | 14,39 × 1,00 × 1,00 |
| rampe | `Steel` (racine) | 2,1 | (5,42 ; 5,31 ; 6,71) | 3,70 × 3,09 × 2,37 |
| toit | `WoodLight` (racine) | 1212,2 | (2,21 ; 13,86 ; 0,00) | 25,70 × 13,70 × 18,59 |
| … | 1 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.3, 3.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.56, 5.09, 9.59) }, -- Iron
{ name = "FixWall_2", cf = CFrame.new(0, 4.38, -0.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.24, 5.13, 1.25) }, -- Steel
{ name = "FixWall_3", cf = CFrame.new(7.4, 4.33, -7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 5.16, 1) }, -- WoodLight
{ name = "FixWall_4", cf = CFrame.new(-7.4, 4.37, -7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 5.1, 1) }, -- WoodLight
{ name = "FixRamp_5", cf = CFrame.new(14.75, 6.84, 2.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 2.84) }, -- WoodLight
{ name = "FixDeck_6", cf = CFrame.new(-0.33, 3.35, 7.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.39, 1, 1) }, -- Iron
```

### `MET_Refuge_02_LogWalls` (à corriger)
Script `finish_refuge_foret_studio.luau`, 12 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_02_logwalls.fbx`, emprise 55,1 × 20,5 × 43,0 studs.

Couverture : mur 92,4 % de 1041 studs² ; rampe 97,4 % de 615 studs² ; plateau 96,4 % de 376 studs² ; mur haut 92,3 % de 5909 studs² ; toit 97,8 % de 6633 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 40,6 | (0,01 ; 5,06 ; -14,86) | 18,53 × 3,87 × 6,44 |
| plateau | `Timber` (racine) | 13,7 | (-0,04 ; 5,03 ; -14,79) | 18,12 × 2,86 × 6,09 |
| mur | `WoodLight` (Logs) | 13,2 | (26,08 ; 5,30 ; 21,10) | 2,84 × 3,39 × 2,84 |
| mur | `WoodLight` (Logs) | 9,1 | (26,07 ; 5,28 ; -13,07) | 2,73 × 3,27 × 2,84 |
| mur | `WoodLight` (Logs) | 8,1 | (-26,14 ; 5,31 ; 21,01) | 2,73 × 3,30 × 2,67 |
| mur | `WoodLight` (Logs) | 7,8 | (-26,03 ; 5,31 ; -12,99) | 2,56 × 3,29 × 2,65 |
| rampe | `WoodLight` (Logs) | 6,5 | (26,27 ; 5,85 ; 21,11) | 1,99 × 2,06 × 2,76 |
| rampe | `WoodLight` (Logs) | 4,2 | (26,15 ; 5,87 ; -13,53) | 1,88 × 2,20 × 1,91 |
| … | 11 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.01, 5.06, -14.86, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(18.53, 3.87, 6.44) }, -- Iron
{ name = "FixDeck_2", cf = CFrame.new(-0.04, 5.03, -14.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(18.12, 2.86, 6.09) }, -- Timber
{ name = "FixWall_3", cf = CFrame.new(26.08, 5.3, 21.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.84, 3.39, 2.84) }, -- WoodLight
{ name = "FixWall_4", cf = CFrame.new(26.07, 5.28, -13.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.73, 3.27, 2.84) }, -- WoodLight
{ name = "FixWall_5", cf = CFrame.new(-26.14, 5.31, 21.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.73, 3.3, 2.67) }, -- WoodLight
{ name = "FixWall_6", cf = CFrame.new(-26.03, 5.31, -12.99, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.56, 3.29, 2.65) }, -- WoodLight
```

### `MET_KitChair_StationBottom_A_Look1` (à corriger)
Script `finish_kit_chair_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_chair/stationbottom_a_look1.fbx`, emprise 22,9 × 15,4 × 17,2 studs.

Couverture : mur 57,8 % de 240 studs² ; plateau 0,0 % de 4 studs² ; mur haut 7,5 % de 251 studs² ; toit 3,0 % de 767 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `BlockStone` (racine) | 38,3 | (0,00 ; 4,36 ; -0,00) | 1,80 × 5,17 × 1,80 |
| mur | `BlockLight` (racine) | 26,0 | (4,50 ; 2,48 ; 8,00) | 7,00 × 1,42 × 1,00 |
| mur | `BlockLight` (racine) | 22,7 | (-7,40 ; 4,35 ; -0,00) | 1,20 × 4,79 × 1,20 |
| mur | `BlockLight` (racine) | 14,2 | (7,22 ; 3,89 ; -0,00) | 1,00 × 4,11 × 1,20 |
| plateau | `BlockLight` (racine) | 4,2 | (4,90 ; 3,20 ; 8,06) | 2,96 × 1,00 × 1,00 |
| toit | `BlockDark` (racine) | 744,1 | (2,39 ; 11,80 ; 0,00) | 22,74 × 7,20 × 17,03 |
| mur haut | `BlockDark` (racine) | 225,0 | (0,00 ; 11,20 ; -0,00) | 18,00 × 8,39 × 17,20 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.36, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.8, 5.17, 1.8) }, -- BlockStone
{ name = "FixWall_2", cf = CFrame.new(4.5, 2.48, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7, 1.42, 1) }, -- BlockLight
{ name = "FixWall_3", cf = CFrame.new(-7.4, 4.35, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.2, 4.79, 1.2) }, -- BlockLight
{ name = "FixWall_4", cf = CFrame.new(7.22, 3.89, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 4.11, 1.2) }, -- BlockLight
{ name = "FixDeck_5", cf = CFrame.new(4.9, 3.2, 8.06, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.96, 1, 1) }, -- BlockLight
```

### `MET_Village_Rink_1` (à corriger)
Script `finish_village_rink_studio.luau`, 12 Parts, type solide, FBX `assets/models/village/rink_1.fbx`, emprise 53,3 × 3,2 × 45,1 studs.

Couverture : mur 95,8 % de 483 studs² ; rampe 11,7 % de 98 studs² ; plateau 96,5 % de 122 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowShade` (racine) | 14,1 | (34,90 ; 0,78 ; 0,44) | 1,04 × 1,00 × 9,94 |
| rampe | `SnowShade` (racine) | 13,9 | (-0,84 ; 0,82 ; 21,34) | 6,99 × 1,00 × 2,05 |
| rampe | `SnowShade` (racine) | 13,2 | (27,20 ; 0,78 ; -21,24) | 6,01 × 1,00 × 1,92 |
| rampe | `SnowShade` (racine) | 13,0 | (13,83 ; 0,83 ; 21,26) | 8,22 × 1,00 × 1,66 |
| rampe | `SnowShade` (racine) | 11,2 | (14,05 ; 0,78 ; -21,41) | 6,68 × 1,00 × 1,48 |
| rampe | `SnowShade` (racine) | 10,6 | (26,79 ; 0,79 ; 21,33) | 5,62 × 1,00 × 2,13 |
| rampe | `SnowShade` (racine) | 10,4 | (-0,94 ; 0,83 ; -21,28) | 7,10 × 1,00 × 1,72 |
| mur | `WoodLight` (racine) | 3,9 | (32,93 ; 1,94 ; -13,02) | 1,00 × 1,09 × 1,00 |
| … | 4 trous de plus dans le JSON | | | |

```lua
{ name = "FixRamp_1", cf = CFrame.new(34.9, 0.78, 0.44, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.04, 1, 9.94) }, -- SnowShade
{ name = "FixRamp_2", cf = CFrame.new(-0.84, 0.82, 21.34, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.99, 1, 2.05) }, -- SnowShade
{ name = "FixRamp_3", cf = CFrame.new(27.2, 0.78, -21.24, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.01, 1, 1.92) }, -- SnowShade
{ name = "FixRamp_4", cf = CFrame.new(13.83, 0.83, 21.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.22, 1, 1.66) }, -- SnowShade
{ name = "FixRamp_5", cf = CFrame.new(14.05, 0.78, -21.41, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.68, 1, 1.48) }, -- SnowShade
{ name = "FixRamp_6", cf = CFrame.new(26.79, 0.79, 21.33, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.62, 1, 2.13) }, -- SnowShade
```

### `MET_KitChair_StationTop_A_Look2` (à corriger)
Script `finish_kit_chair_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_chair/stationtop_a_look2.fbx`, emprise 17,4 × 18,4 × 14,6 studs.

Couverture : mur 8,8 % de 99 studs² ; mur haut 0,0 % de 349 studs² ; toit 0,0 % de 696 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 90,2 | (0,00 ; 4,35 ; -0,00) | 11,56 × 5,18 × 10,76 |
| toit | `WoodLight` (racine) | 696,5 | (0,09 ; 13,43 ; 0,00) | 17,11 × 9,85 × 14,59 |
| mur haut | `WoodLight` (racine) | 349,1 | (0,00 ; 12,58 ; -0,00) | 17,36 × 10,99 × 14,60 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.35, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.56, 5.18, 10.76) }, -- WoodLight
```

### `MET_KitChair_StationTop_A_Look1` (à corriger)
Script `finish_kit_chair_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_chair/stationtop_a_look1.fbx`, emprise 14,0 × 14,4 × 13,2 studs.

Couverture : mur 10,6 % de 99 studs² ; mur haut 0,0 % de 187 studs² ; toit 0,0 % de 458 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `BlockLight` (racine) | 88,9 | (0,00 ; 4,50 ; -0,00) | 12,00 × 4,93 × 1,80 |
| toit | `BlockDark` (racine) | 458,5 | (0,00 ; 11,75 ; -0,02) | 13,89 × 5,30 × 13,08 |
| mur haut | `BlockDark` (racine) | 186,7 | (0,00 ; 10,73 ; -0,00) | 14,00 × 7,31 × 13,20 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.5, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12, 4.93, 1.8) }, -- BlockLight
```

### `MET_Village_ShopVitrine_Cheese` (à corriger)
Script `finish_village_shop_studio.luau`, 1 Parts, type solide, FBX `assets/models/village/shop_vitrine_cheese.fbx`, emprise 10,6 × 7,9 × 4,7 studs.

Couverture : mur 36,7 % de 64 studs² ; rampe 12,0 % de 3 studs² ; plateau 27,8 % de 56 studs² ; mur haut 0,0 % de 3 studs² ; toit 0,0 % de 23 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| plateau | `Cream` (racine) | 40,6 | (-2,80 ; 4,46 ; -7,18) | 8,69 × 4,08 × 4,39 |
| mur | `Cream` (racine) | 40,5 | (-2,70 ; 4,44 ; -7,08) | 10,50 × 4,88 × 4,20 |
| rampe | `Iron` (racine) | 2,6 | (-2,70 ; 6,45 ; -7,94) | 10,46 × 1,00 × 1,80 |
| toit | `Snow` (racine) | 23,4 | (-2,70 ; 7,50 ; -7,62) | 10,41 × 1,00 × 1,50 |

```lua
{ name = "FixDeck_1", cf = CFrame.new(-2.8, 4.46, -7.18, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.69, 4.08, 4.39) }, -- Cream
{ name = "FixWall_2", cf = CFrame.new(-2.7, 4.44, -7.08, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.5, 4.88, 4.2) }, -- Cream
{ name = "FixRamp_3", cf = CFrame.new(-2.7, 6.45, -7.94, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.46, 1, 1.8) }, -- Iron
```

### `MET_Building_Cafe_L2_Trim` (à corriger)
Script `finish_station_embellir_station_studio.luau`, 2 Parts, type habillage, FBX `assets/models/buildings/cafe_l2_trim.fbx`, emprise 24,3 × 17,0 × 13,3 studs.

Couverture : mur 27,2 % de 70 studs² ; rampe 0,0 % de 12 studs² ; plateau 1,7 % de 19 studs² ; mur haut 0,0 % de 60 studs² ; toit 0,0 % de 31 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 25,4 | (-7,63 ; 4,27 ; 0,77) | 8,48 × 4,60 × 6,91 |
| mur | `WoodLight` (racine) | 25,3 | (7,63 ; 4,41 ; 0,77) | 8,48 × 4,97 × 6,91 |
| plateau | `WoodLight` (racine) | 9,2 | (-8,04 ; 4,64 ; 0,43) | 7,64 × 2,64 × 6,12 |
| plateau | `WoodLight` (racine) | 9,2 | (7,89 ; 4,64 ; 0,36) | 7,73 × 2,64 × 5,69 |
| rampe | `Snow` (racine) | 5,9 | (-8,12 ; 3,13 ; 0,70) | 7,01 × 2,05 × 6,57 |
| rampe | `Snow` (racine) | 5,9 | (7,83 ; 3,15 ; 0,17) | 7,75 × 1,96 × 5,47 |
| mur haut | `WoodLight` (racine) | 60,4 | (-0,00 ; 12,05 ; 0,94) | 24,27 × 9,99 × 9,16 |
| toit | `WoodLight` (racine) | 21,4 | (0,00 ; 11,28 ; -0,67) | 24,25 × 6,13 × 5,75 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-7.63, 4.27, 0.77, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.48, 4.6, 6.91) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(7.63, 4.41, 0.77, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.48, 4.97, 6.91) }, -- WoodLight
{ name = "FixDeck_3", cf = CFrame.new(-8.04, 4.64, 0.43, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.64, 2.64, 6.12) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(7.89, 4.64, 0.36, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.73, 2.64, 5.69) }, -- WoodLight
{ name = "FixRamp_5", cf = CFrame.new(-8.12, 3.13, 0.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.01, 2.05, 6.57) }, -- Snow
{ name = "FixRamp_6", cf = CFrame.new(7.83, 3.15, 0.17, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.75, 1.96, 5.47) }, -- Snow
```

### `MET_LakeChalet_06_Salon` (à corriger)
Script `finish_lac_gele_studio.luau`, 10 Parts, type solide, FBX `assets/models/chalet_lac/lake_06_salon.fbx`, emprise 13,8 × 28,6 × 13,5 studs.

Couverture : mur 61,8 % de 209 studs² ; plateau 100,0 % de 164 studs² ; mur haut 98,2 % de 932 studs² ; toit 16,9 % de 636 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 79,9 | (35,00 ; 2,93 ; 8,00) | 12,43 × 3,43 × 12,41 |
| toit | `Roof` (racine) | 528,6 | (34,86 ; 21,42 ; 7,95) | 13,50 × 14,43 × 13,48 |
| mur haut | `Snow` (racine) | 11,9 | (28,94 ; 15,43 ; 8,05) | 1,87 × 3,23 × 7,10 |

```lua
{ name = "FixWall_1", cf = CFrame.new(35, 2.93, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.43, 3.43, 12.41) }, -- WoodLight
```

### `MET_Refuge_05_SnowshoeRelay` (à corriger)
Script `finish_refuge_foret_studio.luau`, 7 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_05_snowshoerelay.fbx`, emprise 10,3 × 14,6 × 28,1 studs.

Couverture : mur 69,8 % de 242 studs² ; rampe 91,7 % de 10 studs² ; plateau 84,7 % de 41 studs² ; mur haut 96,8 % de 177 studs² ; toit 99,4 % de 514 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Timber` (racine) | 36,4 | (-26,40 ; 4,74 ; -1,30) | 1,00 × 2,51 × 8,60 |
| mur | `WoodLight` (Arrow) | 21,4 | (-33,22 ; 3,82 ; -10,58) | 2,03 × 5,23 × 4,82 |
| mur | `Timber` (racine) | 9,9 | (-26,70 ; 5,18 ; 9,21) | 1,00 × 3,05 × 2,56 |
| mur | `WoodLight` (Sign) | 5,4 | (-35,03 ; 6,57 ; 4,00) | 1,00 × 1,00 × 5,20 |
| plateau | `Timber` (racine) | 5,2 | (-26,40 ; 4,99 ; -1,02) | 1,00 × 1,91 × 8,03 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-26.4, 4.74, -1.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 2.51, 8.6) }, -- Timber
{ name = "FixWall_2", cf = CFrame.new(-33.22, 3.82, -10.58, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.03, 5.23, 4.82) }, -- WoodLight
{ name = "FixWall_3", cf = CFrame.new(-26.7, 5.18, 9.21, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 3.05, 2.56) }, -- Timber
{ name = "FixWall_4", cf = CFrame.new(-35.03, 6.57, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 5.2) }, -- WoodLight
{ name = "FixDeck_5", cf = CFrame.new(-26.4, 4.99, -1.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.91, 8.03) }, -- Timber
```

### `MET_Village_ShopVitrine_Ski` (à corriger)
Script `finish_village_shop_studio.luau`, 1 Parts, type solide, FBX `assets/models/village/shop_vitrine_ski.fbx`, emprise 10,6 × 7,9 × 4,4 studs.

Couverture : mur 27,2 % de 82 studs² ; rampe 12,1 % de 8 studs² ; plateau 27,8 % de 12 studs² ; mur haut 0,0 % de 3 studs² ; toit 0,0 % de 21 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 59,7 | (-2,70 ; 4,51 ; -7,28) | 10,50 × 4,84 × 4,40 |
| plateau | `Iron` (racine) | 8,9 | (-2,56 ; 5,19 ; -5,52) | 8,78 × 2,87 × 1,00 |
| rampe | `Rubber` (racine) | 7,2 | (-2,68 ; 5,56 ; -7,35) | 10,44 × 2,74 × 4,35 |
| toit | `Snow` (racine) | 21,4 | (-2,69 ; 7,46 ; -7,69) | 10,43 × 1,00 × 1,76 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-2.7, 4.51, -7.28, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.5, 4.84, 4.4) }, -- Iron
{ name = "FixDeck_2", cf = CFrame.new(-2.56, 5.19, -5.52, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.78, 2.87, 1) }, -- Iron
{ name = "FixRamp_3", cf = CFrame.new(-2.68, 5.56, -7.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.44, 2.74, 4.35) }, -- Rubber
```

### `MET_Village_Rescue_2` (à corriger)
Script `finish_village_rescue_levels_studio.luau`, 7 Parts, type solide, FBX `assets/models/village/rescue_2.fbx`, emprise 27,1 × 21,7 × 16,0 studs.

Couverture : mur 98,5 % de 1206 studs² ; rampe 28,4 % de 76 studs² ; plateau 99,7 % de 203 studs² ; mur haut 45,9 % de 968 studs² ; toit 38,4 % de 2131 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Roof` (racine) | 52,9 | (12,88 ; 5,99 ; 3,34) | 2,23 × 1,78 × 10,93 |
| mur | `Roof` (racine) | 15,0 | (12,88 ; 5,78 ; 3,30) | 2,24 × 2,37 × 13,18 |
| mur | `Iron` (racine) | 2,6 | (-8,03 ; 4,35 ; -4,46) | 2,58 × 3,49 × 1,00 |
| toit | `Snow` (racine) | 1312,8 | (-0,37 ; 14,42 ; 2,37) | 25,36 × 14,50 × 15,85 |
| mur haut | `Snow` (racine) | 523,1 | (-0,34 ; 14,23 ; 2,35) | 25,47 × 14,20 × 15,90 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(12.88, 5.99, 3.34, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.23, 1.78, 10.93) }, -- Roof
{ name = "FixWall_2", cf = CFrame.new(12.88, 5.78, 3.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.24, 2.37, 13.18) }, -- Roof
{ name = "FixWall_3", cf = CFrame.new(-8.03, 4.35, -4.46, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.58, 3.49, 1) }, -- Iron
```

### `MET_LakeChalet_02_Walls` (à corriger)
Script `finish_lac_gele_studio.luau`, 17 Parts, type solide, FBX `assets/models/chalet_lac/lake_02_walls.fbx`, emprise 60,5 × 49,1 × 41,9 studs.

Couverture : mur 91,2 % de 490 studs² ; plateau 43,6 % de 41 studs² ; mur haut 96,3 % de 10850 studs² ; toit 98,4 % de 3010 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| plateau | `WoodLight` (racine) | 13,7 | (-18,39 ; 6,49 ; -13,69) | 8,56 × 1,00 × 1,39 |
| mur | `Glass` (racine) | 12,9 | (-18,37 ; 6,49 ; -13,65) | 8,39 × 1,00 × 1,80 |
| mur | `WoodLight` (racine) | 11,0 | (18,40 ; 6,46 ; -13,65) | 7,36 × 1,00 × 1,80 |
| mur | `WoodLight` (racine) | 5,7 | (28,40 ; 6,68 ; -16,88) | 1,00 × 1,00 × 4,27 |
| plateau | `WoodLight` (racine) | 5,1 | (14,85 ; 6,49 ; -13,74) | 2,13 × 1,00 × 1,55 |
| mur | `WoodLight` (racine) | 4,2 | (-28,30 ; 6,72 ; -16,79) | 1,00 × 1,00 × 3,94 |
| plateau | `WoodLight` (racine) | 4,1 | (21,47 ; 6,40 ; -13,48) | 1,00 × 1,00 × 1,31 |
| mur | `Timber` (racine) | 3,8 | (5,23 ; 6,85 ; -13,70) | 1,00 × 1,00 × 1,00 |
| … | 11 trous de plus dans le JSON | | | |

```lua
{ name = "FixDeck_1", cf = CFrame.new(-18.39, 6.49, -13.69, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.56, 1, 1.39) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(-18.37, 6.49, -13.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.39, 1, 1.8) }, -- Glass
{ name = "FixWall_3", cf = CFrame.new(18.4, 6.46, -13.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.36, 1, 1.8) }, -- WoodLight
{ name = "FixWall_4", cf = CFrame.new(28.4, 6.68, -16.88, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 4.27) }, -- WoodLight
{ name = "FixDeck_5", cf = CFrame.new(14.85, 6.49, -13.74, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.13, 1, 1.55) }, -- WoodLight
{ name = "FixWall_6", cf = CFrame.new(-28.3, 6.72, -16.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 3.94) }, -- WoodLight
```

### `MET_Village_ShopVitrine_Souvenirs` (à corriger)
Script `finish_village_shop_studio.luau`, 2 Parts, type solide, FBX `assets/models/village/shop_vitrine_souvenirs.fbx`, emprise 12,4 × 7,9 × 4,2 studs.

Couverture : mur 43,0 % de 56 studs² ; rampe 12,3 % de 15 studs² ; plateau 41,4 % de 32 studs² ; mur haut 0,0 % de 3 studs² ; toit 0,0 % de 19 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `White` (racine) | 31,8 | (-2,70 ; 4,50 ; -7,04) | 10,50 × 4,99 × 3,92 |
| plateau | `WoodLight` (racine) | 19,0 | (-2,71 ; 3,85 ; -5,57) | 8,51 × 3,20 × 1,00 |
| rampe | `White` (racine) | 13,2 | (-2,72 ; 4,83 ; -7,02) | 10,46 × 4,32 × 3,72 |
| toit | `Snow` (racine) | 18,6 | (-2,71 ; 7,44 ; -7,73) | 10,43 × 1,00 × 1,43 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-2.7, 4.5, -7.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.5, 4.99, 3.92) }, -- White
{ name = "FixDeck_2", cf = CFrame.new(-2.71, 3.85, -5.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.51, 3.2, 1) }, -- WoodLight
{ name = "FixRamp_3", cf = CFrame.new(-2.72, 4.83, -7.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.46, 4.32, 3.72) }, -- White
```

### `MET_KitStreet_Torrent_16` (à corriger)
Script `finish_kit_street_studio.luau`, 5 Parts, type solide, FBX `assets/models/kit_street/torrent_16.fbx`, emprise 24,0 × 5,0 × 16,0 studs.

Couverture : mur 79,9 % de 264 studs² ; rampe 97,5 % de 70 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `SnowShade` (racine) | 27,0 | (-11,79 ; 1,92 ; -0,42) | 1,00 × 1,31 × 15,15 |
| mur | `SnowShade` (racine) | 26,0 | (11,86 ; 1,87 ; -0,03) | 1,00 × 1,27 × 15,93 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-11.79, 1.92, -0.42, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.31, 15.15) }, -- SnowShade
{ name = "FixWall_2", cf = CFrame.new(11.86, 1.87, -0.03, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.27, 15.93) }, -- SnowShade
```

### `MET_LakeChalet_Style_Manor` (à corriger)
Script `finish_lac_gele_studio.luau`, 5 Parts, type solide, FBX `assets/models/chalet_lac/lake_style_manor.fbx`, emprise 66,5 × 46,8 × 20,3 studs.

Couverture : mur 90,2 % de 431 studs² ; rampe 72,9 % de 2 studs² ; plateau 66,2 % de 25 studs² ; mur haut 69,2 % de 1786 studs² ; toit 91,5 % de 188 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 36,7 | (7,19 ; 4,10 ; -28,79) | 2,67 × 5,79 × 5,87 |
| plateau | `WoodLight` (racine) | 7,7 | (7,14 ; 5,18 ; -28,70) | 2,40 × 2,65 × 5,58 |
| mur | `Iron` (racine) | 5,5 | (13,80 ; 6,08 ; -27,15) | 1,00 × 1,82 × 1,00 |
| mur haut | `Roof` (racine) | 255,9 | (-29,08 ; 40,23 ; -15,61) | 7,99 × 12,95 × 7,82 |
| mur haut | `Roof` (racine) | 254,0 | (29,37 ; 40,22 ; -15,67) | 7,98 × 13,08 × 8,18 |
| mur haut | `WoodLight` (racine) | 10,0 | (-20,00 ; 25,59 ; -14,85) | 1,00 × 2,93 × 2,00 |
| mur haut | `WoodLight` (racine) | 10,0 | (-12,00 ; 25,54 ; -14,85) | 1,00 × 3,00 × 2,00 |
| mur haut | `WoodLight` (racine) | 10,0 | (12,00 ; 25,63 ; -14,85) | 1,00 × 2,92 × 2,00 |
| … | 1 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(7.19, 4.1, -28.79, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.67, 5.79, 5.87) }, -- WoodLight
{ name = "FixDeck_2", cf = CFrame.new(7.14, 5.18, -28.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.4, 2.65, 5.58) }, -- WoodLight
{ name = "FixWall_3", cf = CFrame.new(13.8, 6.08, -27.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.82, 1) }, -- Iron
```

### `MET_Village_Resto_2` (à corriger)
Script `finish_village_resto_studio.luau`, 14 Parts, type solide, couvert aussi par : `MET_Village_Resto_1`, FBX `assets/models/village/resto_2.fbx`, emprise 34,0 × 15,8 × 13,3 studs.

Couverture : mur 95,0 % de 461 studs² ; rampe 88,4 % de 7 studs² ; plateau 87,6 % de 209 studs² ; mur haut 97,6 % de 95 studs² ; toit 44,2 % de 69 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| plateau | `WoodLight` (racine) | 15,0 | (-9,34 ; 2,15 ; -8,57) | 5,33 × 1,00 × 9,75 |
| mur | `Timber` (racine) | 11,4 | (8,80 ; 1,81 ; -8,46) | 6,00 × 1,00 × 9,82 |
| plateau | `WoodLight` (racine) | 10,8 | (9,00 ; 2,15 ; -8,51) | 5,53 × 1,00 × 9,76 |
| mur | `WoodLight` (racine) | 9,5 | (-9,20 ; 1,82 ; -6,52) | 6,00 × 1,00 × 5,95 |
| toit | `Snow` (racine) | 19,6 | (6,64 ; 7,71 ; -3,95) | 7,27 × 1,28 × 2,07 |
| toit | `Snow` (racine) | 18,7 | (-6,65 ; 7,70 ; -3,80) | 7,25 × 1,34 × 1,94 |

```lua
{ name = "FixDeck_1", cf = CFrame.new(-9.34, 2.15, -8.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.33, 1, 9.75) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(8.8, 1.81, -8.46, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6, 1, 9.82) }, -- Timber
{ name = "FixDeck_3", cf = CFrame.new(9, 2.15, -8.51, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.53, 1, 9.76) }, -- WoodLight
{ name = "FixWall_4", cf = CFrame.new(-9.2, 1.82, -6.52, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6, 1, 5.95) }, -- WoodLight
```

### `MET_Village_Fountain` (à corriger)
Script `finish_village_fountain_studio.luau`, 8 Parts, type solide, FBX `assets/models/village/fountain.fbx`, emprise 15,1 × 9,1 × 15,1 studs.

Couverture : mur 85,5 % de 176 studs² ; rampe 100,0 % de 18 studs² ; plateau 95,1 % de 405 studs² ; mur haut 100,0 % de 11 studs² ; toit 100,0 % de 13 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Ice` (Frozen) | 25,5 | (1,16 ; 4,08 ; -1,19) | 7,50 × 3,87 × 7,56 |
| plateau | `Ice` (Frozen) | 19,9 | (0,07 ; 5,14 ; 0,02) | 5,09 × 1,77 × 5,02 |

```lua
{ name = "FixWall_1", cf = CFrame.new(1.16, 4.08, -1.19, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.5, 3.87, 7.56) }, -- Ice
{ name = "FixDeck_2", cf = CFrame.new(0.07, 5.14, 0.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.09, 1.77, 5.02) }, -- Ice
```

### `MET_KitV_Storey_W24` (à corriger)
Script `finish_kit_village_studio.luau`, 3 Parts, type solide, FBX `assets/models/kit_village/storey_w24.fbx`, emprise 27,5 × 20,3 × 22,2 studs.

Couverture : mur 98,1 % de 1521 studs² ; rampe 90,5 % de 9 studs² ; plateau 93,8 % de 202 studs² ; mur haut 64,5 % de 2198 studs² ; toit 15,2 % de 1577 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 14,2 | (-6,65 ; 4,59 ; -9,75) | 6,29 × 3,62 × 1,99 |
| mur | `WoodLight` (racine) | 14,1 | (6,65 ; 4,60 ; -9,75) | 6,29 × 3,46 × 2,00 |
| plateau | `WoodLight` (racine) | 6,3 | (6,36 ; 5,30 ; -9,74) | 5,55 × 1,00 × 1,97 |
| plateau | `WoodLight` (racine) | 6,2 | (-6,62 ; 5,30 ; -9,63) | 5,85 × 1,00 × 1,69 |
| toit | `Snow` (racine) | 1336,9 | (0,02 ; 15,62 ; -0,03) | 27,43 × 9,41 × 19,66 |
| mur haut | `Snow` (racine) | 779,6 | (-0,00 ; 15,05 ; 0,00) | 27,50 × 9,61 × 19,89 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-6.65, 4.59, -9.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.29, 3.62, 1.99) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(6.65, 4.6, -9.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.29, 3.46, 2) }, -- WoodLight
{ name = "FixDeck_3", cf = CFrame.new(6.36, 5.3, -9.74, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.55, 1, 1.97) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(-6.62, 5.3, -9.63, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.85, 1, 1.69) }, -- WoodLight
```

### `MET_Village_Tree` (à corriger)
Script `finish_village_tree_studio.luau`, 3 Parts, type solide, FBX `assets/models/village/tree.fbx`, emprise 11,8 × 29,9 × 11,9 studs.

Couverture : mur 81,8 % de 62 studs² ; rampe 43,3 % de 38 studs² ; plateau 94,2 % de 105 studs² ; mur haut 2,9 % de 14 studs² ; toit 39,1 % de 94 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Snow` (racine) | 21,7 | (-0,32 ; 5,48 ; 0,23) | 6,48 × 3,02 × 7,09 |
| mur | `Yellow` (racine) | 11,3 | (0,17 ; 4,44 ; 0,57) | 8,68 × 4,98 × 7,92 |
| plateau | `Red` (racine) | 4,3 | (-0,84 ; 2,15 ; 0,81) | 6,41 × 1,00 × 6,88 |
| toit | `Snow` (racine) | 57,5 | (-0,75 ; 17,54 ; 0,51) | 6,82 × 20,93 × 5,34 |
| mur haut | `Red` (racine) | 13,3 | (-0,73 ; 17,53 ; 0,54) | 6,93 × 20,91 × 5,42 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-0.32, 5.48, 0.23, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.48, 3.02, 7.09) }, -- Snow
{ name = "FixWall_2", cf = CFrame.new(0.17, 4.44, 0.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.68, 4.98, 7.92) }, -- Yellow
{ name = "FixDeck_3", cf = CFrame.new(-0.84, 2.15, 0.81, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.41, 1, 6.88) }, -- Red
```

### `MET_Village_Rescue_3` (à corriger)
Script `finish_village_rescue_levels_studio.luau`, 9 Parts, type solide, couvert aussi par : `MET_Village_Rescue_2`, FBX `assets/models/village/rescue_3.fbx`, emprise 31,3 × 29,6 × 17,1 studs.

Couverture : mur 99,5 % de 1404 studs² ; rampe 58,2 % de 73 studs² ; plateau 99,7 % de 215 studs² ; mur haut 55,2 % de 1649 studs² ; toit 42,9 % de 3038 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Roof` (racine) | 28,5 | (-14,78 ; 4,36 ; -0,07) | 1,99 × 5,19 × 8,30 |
| mur | `Iron` (racine) | 6,2 | (-11,91 ; 4,18 ; -0,16) | 7,97 × 4,94 × 9,22 |
| toit | `Snow` (racine) | 1734,1 | (0,15 ; 18,32 ; 2,88) | 30,29 × 22,56 × 16,84 |
| mur haut | `WoodLight` (racine) | 738,9 | (0,16 ; 18,28 ; 2,85) | 30,48 × 22,46 × 16,90 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-14.78, 4.36, -0.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.99, 5.19, 8.3) }, -- Roof
{ name = "FixWall_2", cf = CFrame.new(-11.91, 4.18, -0.16, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.97, 4.94, 9.22) }, -- Iron
```

### `MET_KitV_Storey_W20` (à corriger)
Script `finish_kit_village_studio.luau`, 3 Parts, type solide, FBX `assets/models/kit_village/storey_w20.fbx`, emprise 23,5 × 20,3 × 22,2 studs.

Couverture : mur 98,5 % de 1407 studs² ; rampe 95,9 % de 8 studs² ; plateau 94,8 % de 180 studs² ; mur haut 63,6 % de 2028 studs² ; toit 15,2 % de 1364 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 12,8 | (-4,66 ; 4,61 ; -9,74) | 6,29 × 3,67 × 1,97 |
| mur | `WoodLight` (racine) | 7,9 | (5,76 ; 4,15 ; -9,75) | 1,00 × 2,71 × 1,98 |
| plateau | `WoodLight` (racine) | 6,7 | (-4,65 ; 5,30 ; -9,53) | 6,07 × 1,00 × 1,55 |
| plateau | `WoodLight` (racine) | 2,7 | (5,86 ; 5,30 ; -9,76) | 1,00 × 1,00 × 1,85 |
| toit | `Snow` (racine) | 1156,1 | (0,01 ; 15,64 ; 0,00) | 23,40 × 9,40 × 19,70 |
| mur haut | `Snow` (racine) | 738,7 | (-0,00 ; 15,12 ; -0,00) | 23,50 × 9,43 × 19,89 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-4.66, 4.61, -9.74, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.29, 3.67, 1.97) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(5.76, 4.15, -9.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 2.71, 1.98) }, -- WoodLight
{ name = "FixDeck_3", cf = CFrame.new(-4.65, 5.3, -9.53, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.07, 1, 1.55) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(5.86, 5.3, -9.76, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.85) }, -- WoodLight
```

### `MET_Refuge_01_Foundation` (à corriger)
Script `finish_refuge_foret_studio.luau`, 7 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_01_foundation.fbx`, emprise 57,3 × 3,6 × 46,1 studs.

Couverture : mur 100,0 % de 1765 studs² ; rampe 60,0 % de 71 studs² ; plateau 100,0 % de 2596 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowShade` (racine) | 8,9 | (27,87 ; 0,83 ; 14,87) | 1,08 × 1,00 × 6,87 |
| rampe | `SnowShade` (racine) | 7,6 | (-27,70 ; 0,94 ; 18,33) | 1,00 × 1,00 × 6,25 |
| rampe | `SnowShade` (racine) | 6,1 | (-15,64 ; 0,80 ; 22,80) | 4,81 × 1,00 × 1,00 |
| rampe | `SnowShade` (racine) | 3,7 | (27,60 ; 0,79 ; -9,77) | 1,00 × 1,00 × 1,83 |
| rampe | `SnowShade` (racine) | 2,2 | (-27,72 ; 0,76 ; -9,12) | 1,00 × 1,00 × 1,67 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(27.87, 0.83, 14.87, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.08, 1, 6.87) }, -- SnowShade
{ name = "FixRamp_2", cf = CFrame.new(-27.7, 0.94, 18.33, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 6.25) }, -- SnowShade
{ name = "FixRamp_3", cf = CFrame.new(-15.64, 0.8, 22.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.81, 1, 1) }, -- SnowShade
{ name = "FixRamp_4", cf = CFrame.new(27.6, 0.79, -9.77, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.83) }, -- SnowShade
{ name = "FixRamp_5", cf = CFrame.new(-27.72, 0.76, -9.12, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.67) }, -- SnowShade
```

### `MET_KitIn_Bed_Double` (à corriger)
Script `finish_kit_interior_c_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_interior/bed_double.fbx`, emprise 7,0 × 5,6 × 9,8 studs.

Couverture : mur 84,6 % de 147 studs² ; rampe 100,0 % de 26 studs² ; plateau 96,3 % de 148 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodDark` (racine) | 22,7 | (0,00 ; 4,54 ; 4,60) | 7,04 × 2,10 × 1,00 |
| plateau | `WoodDark` (racine) | 5,4 | (0,02 ; 4,60 ; 4,64) | 6,88 × 2,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.54, 4.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.04, 2.1, 1) }, -- WoodDark
{ name = "FixDeck_2", cf = CFrame.new(0.02, 4.6, 4.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.88, 2, 1) }, -- WoodDark
```

### `MET_Village_Rink_2` (à corriger)
Script `finish_village_rink_studio.luau`, 8 Parts, type solide, couvert aussi par : `MET_Village_Rink_1`, FBX `assets/models/village/rink_2.fbx`, emprise 65,1 × 14,1 × 41,2 studs.

Couverture : mur 98,4 % de 666 studs² ; rampe 89,9 % de 13 studs² ; plateau 76,4 % de 44 studs² ; mur haut 31,6 % de 333 studs² ; toit 24,4 % de 1188 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 10,5 | (-26,75 ; 4,95 ; 1,70) | 16,59 × 4,09 × 16,60 |
| plateau | `Iron` (racine) | 10,5 | (-27,40 ; 5,02 ; -6,14) | 7,07 × 3,65 × 1,00 |
| toit | `Snow` (racine) | 886,6 | (-26,69 ; 10,58 ; 2,00) | 17,69 × 7,11 × 16,00 |
| mur haut | `Snow` (racine) | 203,8 | (-26,75 ; 10,45 ; 2,00) | 17,82 × 6,86 × 16,00 |
| mur haut | `Iron` (racine) | 23,8 | (10,07 ; 9,26 ; -0,00) | 36,70 × 2,14 × 40,45 |
| toit | `Iron` (racine) | 12,1 | (9,78 ; 9,32 ; 0,00) | 36,34 × 2,15 × 40,45 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-26.75, 4.95, 1.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.59, 4.09, 16.6) }, -- Iron
{ name = "FixDeck_2", cf = CFrame.new(-27.4, 5.02, -6.14, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.07, 3.65, 1) }, -- Iron
```

### `MET_Refuge_06_Kennel` (à corriger)
Script `finish_refuge_foret_studio.luau`, 13 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_06_kennel.fbx`, emprise 8,1 × 5,2 × 37,5 studs.

Couverture : mur 98,4 % de 324 studs² ; rampe 93,5 % de 245 studs² ; plateau 99,5 % de 76 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Snow` (racine) | 8,2 | (33,53 ; 3,95 ; 13,25) | 4,49 × 2,49 × 7,14 |
| rampe | `Snow` (racine) | 4,4 | (33,20 ; 3,94 ; 2,42) | 4,27 × 2,49 × 2,78 |
| rampe | `Snow` (racine) | 3,2 | (33,70 ; 5,14 ; 22,95) | 2,45 × 1,00 × 1,00 |
| mur | `Snow` (racine) | 2,6 | (33,40 ; 3,87 ; 8,94) | 4,90 × 2,59 × 15,64 |
| mur | `WoodLight` (racine) | 2,4 | (31,21 ; 2,98 ; -3,70) | 2,14 × 1,36 × 1,00 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(33.53, 3.95, 13.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.49, 2.49, 7.14) }, -- Snow
{ name = "FixRamp_2", cf = CFrame.new(33.2, 3.94, 2.42, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.27, 2.49, 2.78) }, -- Snow
{ name = "FixRamp_3", cf = CFrame.new(33.7, 5.14, 22.95, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.45, 1, 1) }, -- Snow
{ name = "FixWall_4", cf = CFrame.new(33.4, 3.87, 8.94, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.9, 2.59, 15.64) }, -- Snow
{ name = "FixWall_5", cf = CFrame.new(31.21, 2.98, -3.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.14, 1.36, 1) }, -- WoodLight
```

### `MET_Village_HouseSleeping` (à corriger)
Script `finish_village_house_sleeping_studio.luau`, 2 Parts, type solide, FBX `assets/models/village/house_sleeping.fbx`, emprise 21,4 × 20,9 × 17,8 studs.

Couverture : mur 99,4 % de 498 studs² ; rampe 62,4 % de 49 studs² ; plateau 93,7 % de 11 studs² ; mur haut 67,6 % de 968 studs² ; toit 35,2 % de 1676 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowShade` (Drift) | 11,8 | (-4,88 ; 2,80 ; -8,18) | 4,69 × 4,31 × 1,86 |
| rampe | `SnowShade` (racine) | 3,6 | (1,28 ; 0,76 ; 7,39) | 4,66 × 1,00 × 1,00 |
| mur | `Iron` (racine) | 2,8 | (-4,45 ; 3,42 ; -7,57) | 3,85 × 4,43 × 1,00 |
| rampe | `SnowShade` (racine) | 2,5 | (-9,99 ; 0,73 ; -1,73) | 1,00 × 1,00 × 1,48 |
| toit | `Snow` (racine) | 1085,5 | (-0,00 ; 16,66 ; 0,01) | 19,99 × 8,58 × 16,64 |
| mur haut | `Snow` (racine) | 313,3 | (0,00 ; 16,17 ; 0,00) | 20,00 × 9,36 × 16,67 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-4.88, 2.8, -8.18, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.69, 4.31, 1.86) }, -- SnowShade
{ name = "FixRamp_2", cf = CFrame.new(1.28, 0.76, 7.39, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.66, 1, 1) }, -- SnowShade
{ name = "FixWall_3", cf = CFrame.new(-4.45, 3.42, -7.57, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.85, 4.43, 1) }, -- Iron
{ name = "FixRamp_4", cf = CFrame.new(-9.99, 0.73, -1.73, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.48) }, -- SnowShade
```

### `MET_KitIn_Fireplace_Hanging` (à corriger)
Script `finish_lac_gele_studio.luau`, 1 Parts, type solide, FBX `assets/models/chalet_lac/kitin_fireplace_hanging.fbx`, emprise 5,1 × 10,0 × 5,1 studs.

Couverture : mur 38,2 % de 32 studs² ; rampe 100,0 % de 8 studs² ; plateau 95,2 % de 13 studs² ; mur haut 0,0 % de 8 studs² ; toit 0,0 % de 1 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 19,5 | (-0,13 ; 5,56 ; -0,04) | 3,25 × 2,76 × 3,45 |
| mur haut | `Iron` (racine) | 8,3 | (0,00 ; 8,47 ; -0,00) | 1,00 × 2,84 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.13, 5.56, -0.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.25, 2.76, 3.45) }, -- Iron
```

### `MET_KitTown_House_E` (à corriger)
Script `finish_kit_town_studio.luau`, 4 Parts, type solide, FBX `assets/models/kit_town/house_e.fbx`, emprise 27,5 × 20,6 × 20,9 studs.

Couverture : mur 99,5 % de 2018 studs² ; rampe 97,0 % de 25 studs² ; plateau 97,1 % de 291 studs² ; mur haut 65,3 % de 2506 studs² ; toit 16,9 % de 1661 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 5,1 | (6,39 ; 5,33 ; -9,07) | 6,82 × 3,35 × 1,00 |
| mur | `Snow` (racine) | 4,9 | (-8,00 ; 4,75 ; -9,06) | 3,60 × 2,30 × 1,00 |
| plateau | `WoodLight` (racine) | 4,4 | (-8,28 ; 4,71 ; -9,04) | 2,69 × 1,00 × 1,00 |
| plateau | `Snow` (racine) | 4,1 | (6,48 ; 5,63 ; -9,00) | 6,34 × 1,96 × 1,00 |
| toit | `Snow` (Roof) | 1381,1 | (-0,00 ; 13,99 ; 0,00) | 27,48 × 13,32 × 19,70 |
| mur haut | `Snow` (Roof) | 870,3 | (-0,00 ; 13,77 ; -0,00) | 27,50 × 13,52 × 19,89 |

```lua
{ name = "FixWall_1", cf = CFrame.new(6.39, 5.33, -9.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.82, 3.35, 1) }, -- Iron
{ name = "FixWall_2", cf = CFrame.new(-8, 4.75, -9.06, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.6, 2.3, 1) }, -- Snow
{ name = "FixDeck_3", cf = CFrame.new(-8.28, 4.71, -9.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.69, 1, 1) }, -- WoodLight
{ name = "FixDeck_4", cf = CFrame.new(6.48, 5.63, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.34, 1.96, 1) }, -- Snow
```

### `MET_KitSlope_StartGate_A_Look2` (à corriger)
Script `finish_kit_slope_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_slope/startgate_a_look2.fbx`, emprise 23,8 × 18,3 × 7,2 studs.

Couverture : mur 88,0 % de 132 studs² ; rampe 100,0 % de 7 studs² ; plateau 11,5 % de 4 studs² ; mur haut 34,8 % de 290 studs² ; toit 6,1 % de 424 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 9,8 | (-10,84 ; 2,11 ; -1,80) | 2,13 × 1,78 × 1,00 |
| mur | `WoodLight` (racine) | 6,0 | (10,87 ; 2,22 ; -1,83) | 2,05 × 1,98 × 1,00 |
| plateau | `WoodLight` (racine) | 2,0 | (-11,09 ; 2,45 ; -1,81) | 1,53 × 1,70 × 1,00 |
| toit | `WoodLight` (racine) | 397,8 | (-0,02 ; 13,51 ; -0,00) | 20,71 × 9,53 × 7,19 |
| mur haut | `WoodLight` (racine) | 189,4 | (-0,00 ; 13,43 ; -0,00) | 21,05 × 9,52 × 7,20 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-10.84, 2.11, -1.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.13, 1.78, 1) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(10.87, 2.22, -1.83, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.05, 1.98, 1) }, -- WoodLight
{ name = "FixDeck_3", cf = CFrame.new(-11.09, 2.45, -1.81, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.53, 1.7, 1) }, -- WoodLight
```

### `MET_Village_Rescue` (à corriger)
Script `finish_village_rescue_studio.luau`, 6 Parts, type solide, FBX `assets/models/village/rescue.fbx`, emprise 23,0 × 13,9 × 14,2 studs.

Couverture : mur 97,7 % de 775 studs² ; rampe 79,5 % de 9 studs² ; plateau 99,4 % de 143 studs² ; mur haut 52,2 % de 482 studs² ; toit 27,6 % de 1123 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `SnowShade` (racine) | 15,0 | (8,55 ; 5,77 ; 2,64) | 5,90 × 2,39 × 6,49 |
| mur | `Iron` (racine) | 2,5 | (0,52 ; 3,88 ; -4,46) | 1,69 × 5,20 × 1,00 |
| toit | `Snow` (racine) | 813,3 | (0,00 ; 10,45 ; 1,43) | 22,99 × 6,89 × 14,03 |
| mur haut | `Snow` (racine) | 230,2 | (-0,03 ; 10,52 ; 1,48) | 22,95 × 6,83 × 14,16 |

```lua
{ name = "FixWall_1", cf = CFrame.new(8.55, 5.77, 2.64, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.9, 2.39, 6.49) }, -- SnowShade
{ name = "FixWall_2", cf = CFrame.new(0.52, 3.88, -4.46, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.69, 5.2, 1) }, -- Iron
```

### `MET_KitV_House_A` (à corriger)
Script `finish_kit_village_studio.luau`, 7 Parts, type solide, FBX `assets/models/kit_village/house_a.fbx`, emprise 28,9 × 21,5 × 22,7 studs.

Couverture : mur 99,4 % de 1782 studs² ; rampe 88,6 % de 7 studs² ; plateau 98,3 % de 390 studs² ; mur haut 56,2 % de 2472 studs² ; toit 13,0 % de 1612 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Snow` (racine) | 5,5 | (-8,00 ; 4,78 ; -9,06) | 3,60 × 2,27 × 1,00 |
| mur | `Snow` (racine) | 5,2 | (6,39 ; 5,30 ; -9,07) | 6,82 × 3,36 × 1,00 |
| plateau | `Snow` (racine) | 4,1 | (6,01 ; 5,63 ; -9,02) | 5,68 × 1,96 × 1,00 |
| plateau | `Snow` (racine) | 2,5 | (-7,30 ; 4,71 ; -9,09) | 1,00 × 1,00 × 1,00 |
| toit | `Snow` (racine) | 1402,2 | (-0,01 ; 16,02 ; 0,00) | 27,71 × 11,03 × 19,40 |
| mur haut | `WoodDark` (racine) | 1082,1 | (-0,00 ; 15,70 ; -0,00) | 27,88 × 11,54 × 19,50 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-8, 4.78, -9.06, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.6, 2.27, 1) }, -- Snow
{ name = "FixWall_2", cf = CFrame.new(6.39, 5.3, -9.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.82, 3.36, 1) }, -- Snow
{ name = "FixDeck_3", cf = CFrame.new(6.01, 5.63, -9.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.68, 1.96, 1) }, -- Snow
{ name = "FixDeck_4", cf = CFrame.new(-7.3, 4.71, -9.09, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1) }, -- Snow
```

### `MET_Village_Lodge` (à corriger)
Script `finish_village_lodge_studio.luau`, 5 Parts, type solide, FBX `assets/models/village/lodge.fbx`, emprise 23,9 × 26,9 × 19,9 studs.

Couverture : mur 99,1 % de 741 studs² ; rampe 71,8 % de 35 studs² ; plateau 97,2 % de 24 studs² ; mur haut 76,5 % de 1924 studs² ; toit 34,9 % de 2365 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `SnowShade` (racine) | 4,4 | (10,93 ; 0,75 ; 1,27) | 1,00 × 1,00 × 3,61 |
| mur | `PisteBlue` (racine) | 4,3 | (-3,55 ; 2,05 ; -7,91) | 1,09 × 1,50 × 1,00 |
| rampe | `SnowShade` (racine) | 4,3 | (-1,87 ; 0,73 ; 9,08) | 2,96 × 1,00 × 1,00 |
| mur | `Iron` (racine) | 2,3 | (2,30 ; 5,22 ; -8,07) | 1,00 × 1,68 × 1,00 |
| toit | `Snow` (racine) | 1536,3 | (-0,01 ; 19,73 ; -0,55) | 23,85 × 14,45 × 19,52 |
| mur haut | `Snow` (racine) | 451,8 | (0,00 ; 17,12 ; -0,55) | 23,90 × 19,46 × 19,52 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(10.93, 0.75, 1.27, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 3.61) }, -- SnowShade
{ name = "FixWall_2", cf = CFrame.new(-3.55, 2.05, -7.91, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.09, 1.5, 1) }, -- PisteBlue
{ name = "FixRamp_3", cf = CFrame.new(-1.87, 0.73, 9.08, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.96, 1, 1) }, -- SnowShade
{ name = "FixWall_4", cf = CFrame.new(2.3, 5.22, -8.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.68, 1) }, -- Iron
```

### `MET_Village_Station_1` (à corriger)
Script `finish_village_station_1_studio.luau`, 20 Parts, type solide, FBX `assets/models/village/station_1.fbx`, emprise 64,0 × 12,7 × 22,2 studs.

Couverture : mur 97,9 % de 721 studs² ; rampe 99,1 % de 215 studs² ; plateau 99,9 % de 1609 studs² ; mur haut 54,4 % de 196 studs² ; toit 16,3 % de 359 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 11,7 | (6,50 ; 5,16 ; 3,92) | 6,00 × 1,00 × 1,00 |
| mur | `WoodLight` (racine) | 2,6 | (-9,19 ; 6,16 ; 6,26) | 1,00 × 1,12 × 1,00 |
| toit | `Snow` (racine) | 297,9 | (-26,50 ; 10,02 ; 8,23) | 11,00 × 5,39 × 9,30 |
| mur haut | `Snow` (racine) | 84,0 | (-26,50 ; 9,92 ; 8,20) | 11,00 × 5,42 × 9,46 |

```lua
{ name = "FixWall_1", cf = CFrame.new(6.5, 5.16, 3.92, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6, 1, 1) }, -- WoodLight
{ name = "FixWall_2", cf = CFrame.new(-9.19, 6.16, 6.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1.12, 1) }, -- WoodLight
```

### `MET_KitForest_Spur_A` (à corriger)
Script `finish_kit_forest_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_forest/spur_a.fbx`, emprise 7,0 × 13,9 × 4,3 studs.

Couverture : mur 88,2 % de 117 studs² ; rampe 80,9 % de 9 studs² ; mur haut 41,5 % de 42 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `RockFlat` (racine) | 13,8 | (-3,82 ; 3,21 ; -0,55) | 1,00 × 3,87 × 2,17 |
| mur haut | `RockFlat` (racine) | 24,8 | (0,73 ; 11,89 ; 0,10) | 1,91 × 3,95 × 1,67 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-3.82, 3.21, -0.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 3.87, 2.17) }, -- RockFlat
```

### `MET_KitStreet_WoodShed_A` (à corriger)
Script `finish_kit_street_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_street/woodshed_a.fbx`, emprise 11,7 × 8,3 × 6,9 studs.

Couverture : mur 96,7 % de 297 studs² ; rampe 96,2 % de 113 studs² ; plateau 98,7 % de 29 studs² ; mur haut 100,0 % de 27 studs² ; toit 95,8 % de 92 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `SnowShade` (racine) | 9,9 | (0,31 ; 4,66 ; -2,78) | 9,82 × 4,56 × 1,00 |
| rampe | `Snow` (racine) | 3,3 | (2,65 ; 4,97 ; -2,90) | 4,70 × 3,95 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.31, 4.66, -2.78, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.82, 4.56, 1) }, -- SnowShade
{ name = "FixRamp_2", cf = CFrame.new(2.65, 4.97, -2.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.7, 3.95, 1) }, -- Snow
```

### `MET_KitV_House_C` (à corriger)
Script `finish_kit_village_studio.luau`, 14 Parts, type solide, FBX `assets/models/kit_village/house_c.fbx`, emprise 30,6 × 30,6 × 26,5 studs.

Couverture : mur 99,5 % de 1958 studs² ; rampe 88,6 % de 25 studs² ; plateau 99,8 % de 287 studs² ; mur haut 88,1 % de 5817 studs² ; toit 33,3 % de 1975 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Timber` (racine) | 9,1 | (-16,35 ; 3,59 ; 11,54) | 1,00 × 3,91 × 2,31 |
| rampe | `WoodLight` (racine) | 2,8 | (-16,30 ; 4,90 ; 11,66) | 1,00 × 1,00 × 1,00 |
| toit | `Snow` (racine) | 1308,4 | (0,01 ; 22,18 ; -0,01) | 27,60 × 16,93 × 19,73 |
| mur haut | `Snow` (racine) | 680,5 | (0,00 ; 21,40 ; -0,40) | 27,90 × 18,29 × 20,69 |
| mur haut | `WoodLight` (racine) | 10,9 | (-16,35 ; 10,80 ; 2,77) | 1,00 × 7,21 × 7,59 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-16.35, 3.59, 11.54, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 3.91, 2.31) }, -- Timber
{ name = "FixRamp_2", cf = CFrame.new(-16.3, 4.9, 11.66, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1) }, -- WoodLight
```

### `MET_Village_Bandstand` (à corriger)
Script `finish_village_bandstand_studio.luau`, 21 Parts, type solide, FBX `assets/models/village/bandstand.fbx`, emprise 18,4 × 18,3 × 19,1 studs.

Couverture : mur 97,5 % de 310 studs² ; rampe 36,1 % de 15 studs² ; plateau 100,0 % de 683 studs² ; mur haut 58,5 % de 217 studs² ; toit 1,7 % de 1319 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 7,7 | (0,04 ; 4,21 ; 1,63) | 3,54 × 2,66 × 1,11 |
| rampe | `SnowShade` (racine) | 4,0 | (6,35 ; 0,72 ; -6,36) | 1,00 × 1,00 × 1,15 |
| toit | `Snow` (racine) | 1296,5 | (0,01 ; 13,05 ; -0,05) | 18,34 × 9,79 × 18,34 |
| mur haut | `Iron` (racine) | 90,0 | (-0,01 ; 13,18 ; -0,01) | 14,25 × 10,25 × 17,99 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.04, 4.21, 1.63, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.54, 2.66, 1.11) }, -- Iron
{ name = "FixRamp_2", cf = CFrame.new(6.35, 0.72, -6.36, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.15) }, -- SnowShade
```

### `MET_KitForest_Cliff_Straight_B` (à corriger)
Script `finish_kit_forest_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_forest/cliff_straight_b.fbx`, emprise 16,1 × 12,0 × 7,1 studs.

Couverture : mur 97,9 % de 519 studs² ; mur haut 99,8 % de 375 studs² ; toit 100,0 % de 220 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `RockFlat` (racine) | 10,7 | (7,22 ; 4,88 ; 3,85) | 1,56 × 3,29 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(7.22, 4.88, 3.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.56, 3.29, 1) }, -- RockFlat
```

### `MET_KitV_Bench_Wood` (à corriger)
Script `finish_kit_village_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_village/bench_wood.fbx`, emprise 5,6 × 3,4 × 1,6 studs.

Couverture : mur 62,9 % de 22 studs² ; rampe 0,0 % de 1 studs² ; plateau 75,2 % de 9 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Snow` (racine) | 8,1 | (0,00 ; 2,97 ; 0,97) | 5,60 × 1,00 × 1,00 |
| plateau | `Iron` (racine) | 2,3 | (-0,00 ; 3,02 ; 0,97) | 4,98 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 2.97, 0.97, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.6, 1, 1) }, -- Snow
{ name = "FixDeck_2", cf = CFrame.new(-0, 3.02, 0.97, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.98, 1, 1) }, -- Iron
```

### `MET_KitTown_House_D` (à corriger)
Script `finish_kit_town_studio.luau`, 7 Parts, type solide, FBX `assets/models/kit_town/house_d.fbx`, emprise 20,3 × 20,6 × 25,0 studs.

Couverture : mur 99,6 % de 1453 studs² ; rampe 98,4 % de 26 studs² ; plateau 98,3 % de 247 studs² ; mur haut 63,7 % de 2152 studs² ; toit 17,8 % de 1372 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Snow` (racine) | 6,0 | (-2,39 ; 5,34 ; -9,07) | 6,82 × 3,28 × 1,00 |
| plateau | `Snow` (racine) | 4,1 | (-1,87 ; 5,63 ; -9,04) | 5,74 × 1,96 × 1,00 |
| toit | `Snow` (Roof) | 1128,4 | (0,00 ; 13,99 ; -2,68) | 19,70 × 13,32 × 24,74 |
| mur haut | `Snow` (Roof) | 781,3 | (0,01 ; 13,78 ; -2,73) | 19,89 × 13,52 × 24,96 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-2.39, 5.34, -9.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.82, 3.28, 1) }, -- Snow
{ name = "FixDeck_2", cf = CFrame.new(-1.87, 5.63, -9.04, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.74, 1.96, 1) }, -- Snow
```

### `MET_KitV_Stairs_Wood` (à corriger)
Script `finish_kit_village_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_village/stairs_wood.fbx`, emprise 16,5 × 14,8 × 5,0 studs.

Couverture : mur 88,8 % de 57 studs² ; rampe 55,4 % de 8 studs² ; plateau 99,5 % de 30 studs² ; mur haut 70,1 % de 64 studs² ; toit 92,7 % de 32 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Timber` (racine) | 6,3 | (-3,70 ; 4,47 ; -1,95) | 7,00 × 4,71 × 1,00 |
| rampe | `WoodLight` (racine) | 3,8 | (-5,49 ; 5,41 ; -1,96) | 2,80 × 2,14 × 1,00 |
| mur haut | `Timber` (racine) | 19,1 | (2,21 ; 10,80 ; -1,95) | 9,99 × 7,24 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-3.7, 4.47, -1.95, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7, 4.71, 1) }, -- Timber
{ name = "FixRamp_2", cf = CFrame.new(-5.49, 5.41, -1.96, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.8, 2.14, 1) }, -- WoodLight
```

### `MET_Village_Station_2` (à corriger)
Script `finish_village_station_2_3_studio.luau`, 6 Parts, type solide, couvert aussi par : `MET_Village_Station_1`, FBX `assets/models/village/station_2.fbx`, emprise 25,2 × 26,6 × 17,0 studs.

Couverture : mur 99,3 % de 1024 studs² ; rampe 85,9 % de 12 studs² ; plateau 98,9 % de 347 studs² ; mur haut 80,0 % de 2075 studs² ; toit 32,7 % de 2517 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 5,8 | (0,00 ; 4,29 ; -12,33) | 7,40 × 4,81 × 1,15 |
| plateau | `Iron` (racine) | 2,9 | (-0,08 ; 4,32 ; -12,31) | 7,12 × 4,04 × 1,09 |
| toit | `Snow` (racine) | 1681,1 | (-0,00 ; 21,42 ; -4,50) | 24,39 × 10,27 × 16,69 |
| mur haut | `Snow` (racine) | 408,2 | (0,00 ; 20,79 ; -4,50) | 24,40 × 11,31 × 16,75 |
| toit | `SnowShade` (racine) | 11,8 | (-0,00 ; 10,00 ; -12,67) | 6,66 × 1,20 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 4.29, -12.33, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.4, 4.81, 1.15) }, -- Iron
{ name = "FixDeck_2", cf = CFrame.new(-0.08, 4.32, -12.31, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.12, 4.04, 1.09) }, -- Iron
```

### `MET_KitTown_Notice_Board` (à corriger)
Script `finish_kit_town_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_town/notice_board.fbx`, emprise 5,0 × 6,4 × 2,7 studs.

Couverture : mur 93,6 % de 69 studs² ; rampe 87,8 % de 29 studs² ; plateau 96,2 % de 5 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `SnowShade` (racine) | 4,4 | (0,02 ; 5,74 ; -0,07) | 4,93 × 1,27 × 2,69 |
| rampe | `Snow` (racine) | 3,5 | (-0,01 ; 6,28 ; 0,02) | 4,83 × 1,00 × 2,44 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.02, 5.74, -0.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.93, 1.27, 2.69) }, -- SnowShade
{ name = "FixRamp_2", cf = CFrame.new(-0.01, 6.28, 0.02, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.83, 1, 2.44) }, -- Snow
```

### `MET_KitForest_Cliff_Corner_A` (à corriger)
Script `finish_kit_forest_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_forest/cliff_corner_a.fbx`, emprise 11,9 × 12,3 × 11,8 studs.

Couverture : mur 98,9 % de 720 studs² ; mur haut 99,8 % de 522 studs² ; toit 98,2 % de 306 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `RockFlat` (racine) | 7,7 | (3,82 ; 5,05 ; -3,26) | 1,00 × 3,75 × 2,83 |

```lua
{ name = "FixWall_1", cf = CFrame.new(3.82, 5.05, -3.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 3.75, 2.83) }, -- RockFlat
```

### `MET_Refuge_Style_Trapper` (à corriger)
Script `finish_refuge_foret_studio.luau`, 4 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_style_trapper.fbx`, emprise 51,2 × 21,4 × 6,6 studs.

Couverture : mur 79,2 % de 36 studs² ; rampe 100,0 % de 51 studs² ; plateau 98,0 % de 35 studs² ; mur haut 0,0 % de 133 studs² ; toit 0,0 % de 12 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Bark` (racine) | 4,6 | (6,59 ; 5,95 ; -13,47) | 4,57 × 1,79 × 1,00 |
| mur | `Hide` (racine) | 2,9 | (-7,62 ; 6,22 ; -13,47) | 2,38 × 1,54 × 1,00 |
| mur haut | `Hide` (racine) | 26,9 | (-6,60 ; 9,07 ; -13,47) | 4,58 × 4,09 × 1,00 |
| mur haut | `Hide` (racine) | 25,6 | (6,60 ; 9,14 ; -13,47) | 4,58 × 4,08 × 1,00 |
| mur haut | `Hide` (racine) | 23,6 | (-8,00 ; 18,43 ; -13,47) | 3,80 × 4,95 × 1,00 |
| mur haut | `Iron` (racine) | 16,2 | (-7,90 ; 10,22 ; -19,00) | 5,80 × 2,87 × 1,20 |
| mur haut | `Iron` (racine) | 16,2 | (8,04 ; 10,14 ; -18,99) | 5,54 × 2,98 × 1,18 |
| mur haut | `Timber` (racine) | 10,4 | (8,00 ; 17,90 ; -13,49) | 1,07 × 2,86 × 1,00 |
| … | 1 trous de plus dans le JSON | | | |

```lua
{ name = "FixWall_1", cf = CFrame.new(6.59, 5.95, -13.47, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.57, 1.79, 1) }, -- Bark
{ name = "FixWall_2", cf = CFrame.new(-7.62, 6.22, -13.47, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.38, 1.54, 1) }, -- Hide
```

### `MET_Story_GlowBeacon` (à corriger)
Script `finish_kit_story_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_story/glowbeacon.fbx`, emprise 4,1 × 6,4 × 3,6 studs.

Couverture : mur 56,5 % de 10 studs² ; rampe 83,6 % de 12 studs² ; plateau 0,0 % de 1 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 4,2 | (-0,03 ; 4,09 ; 0,05) | 1,00 × 3,38 × 1,00 |
| rampe | `Iron` (racine) | 2,0 | (0,00 ; 4,99 ; -0,00) | 1,00 × 2,79 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.03, 4.09, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 3.38, 1) }, -- Iron
{ name = "FixRamp_2", cf = CFrame.new(0, 4.99, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 2.79, 1) }, -- Iron
```

### `MET_KitTown_TownHall` (à corriger)
Script `finish_kit_town_studio.luau`, 9 Parts, type solide, FBX `assets/models/kit_town/townhall.fbx`, emprise 30,9 × 38,5 × 23,2 studs.

Couverture : mur 99,7 % de 1715 studs² ; rampe 96,5 % de 52 studs² ; plateau 99,6 % de 288 studs² ; mur haut 77,2 % de 5693 studs² ; toit 27,4 % de 2112 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 5,8 | (-3,66 ; 6,06 ; -11,09) | 14,56 × 1,86 × 4,65 |
| toit | `Snow` (Roof) | 1527,5 | (-0,01 ; 25,93 ; -0,01) | 30,80 × 24,74 × 19,47 |
| mur haut | `WoodDark` (Roof) | 1280,0 | (-0,00 ; 26,13 ; -0,00) | 30,92 × 24,67 × 19,50 |
| mur haut | `WoodLight` (racine) | 10,1 | (3,37 ; 11,02 ; -9,75) | 1,24 × 8,02 × 1,99 |
| mur haut | `WoodLight` (racine) | 9,0 | (-3,75 ; 13,66 ; -9,76) | 1,00 × 2,72 × 1,96 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-3.66, 6.06, -11.09, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.56, 1.86, 4.65) }, -- Iron
```

### `MET_KitShop_SkiRack_A_Look1` (à corriger)
Script `finish_kit_shop_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_shop/skirack_a_look1.fbx`, emprise 4,5 × 4,4 × 1,4 studs.

Couverture : mur 83,2 % de 30 studs² ; plateau 88,2 % de 3 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `BlockLight` (racine) | 5,0 | (0,00 ; 3,89 ; 0,01) | 2,34 × 1,01 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 3.89, 0.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.34, 1.01, 1) }, -- BlockLight
```

### `MET_Village_IceBar` (à corriger)
Script `finish_village_igloo_studio.luau`, 11 Parts, type solide, FBX `assets/models/village/icebar.fbx`, emprise 15,6 × 6,8 × 11,6 studs.

Couverture : mur 99,0 % de 559 studs² ; rampe 71,0 % de 7 studs² ; plateau 99,1 % de 222 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Ice` (racine) | 5,0 | (-0,88 ; 4,24 ; 3,60) | 8,12 × 1,56 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.88, 4.24, 3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.12, 1.56, 1) }, -- Ice
```

### `MET_KitV_Chair_Terrace` (à corriger)
Script `finish_kit_village_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_village/chair_terrace.fbx`, emprise 1,7 × 3,4 × 1,6 studs.

Couverture : mur 49,0 % de 10 studs² ; plateau 84,0 % de 3 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Timber` (racine) | 4,9 | (0,00 ; 2,98 ; 0,69) | 1,70 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 2.98, 0.69, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.7, 1, 1) }, -- Timber
```

### `MET_KitV_Parasol` (à corriger)
Script `finish_kit_village_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_village/parasol.fbx`, emprise 6,3 × 8,1 × 6,3 studs.

Couverture : mur 52,3 % de 10 studs² ; mur haut 100,0 % de 0 studs² ; toit 49,9 % de 24 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Stripe` (racine) | 4,7 | (-0,05 ; 6,75 ; 0,05) | 6,12 × 1,00 × 5,62 |
| toit | `Stripe` (racine) | 12,2 | (0,34 ; 7,33 ; 0,21) | 3,89 × 1,00 × 4,83 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.05, 6.75, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.12, 1, 5.62) }, -- Stripe
```

### `MET_KitStreet_Mailbox_A` (à corriger)
Script `finish_kit_street_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_street/mailbox_a.fbx`, emprise 1,9 × 5,7 × 1,9 studs.

Couverture : mur 91,9 % de 21 studs² ; rampe 65,2 % de 13 studs² ; plateau 85,0 % de 3 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `Snow` (racine) | 4,6 | (-0,06 ; 5,53 ; -0,30) | 1,00 × 1,00 × 1,79 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-0.06, 5.53, -0.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1.79) }, -- Snow
```

### `MET_KitForest_Rock_Cluster` (à corriger)
Script `finish_kit_forest_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_forest/rock_cluster.fbx`, emprise 9,7 × 4,4 × 7,1 studs.

Couverture : mur 100,0 % de 37 studs² ; rampe 92,9 % de 64 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| rampe | `RockFlat` (racine) | 4,5 | (-0,03 ; 1,14 ; 0,38) | 9,44 × 1,00 × 6,64 |

```lua
{ name = "FixRamp_1", cf = CFrame.new(-0.03, 1.14, 0.38, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.44, 1, 6.64) }, -- RockFlat
```

### `MET_KitSlope_Torch_A` (à corriger)
Script `finish_kit_slope_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_slope/torch_a.fbx`, emprise 1,8 × 7,2 × 1,8 studs.

Couverture : mur 78,9 % de 20 studs² ; rampe 74,0 % de 1 studs² ; plateau 100,0 % de 4 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodDark` (racine) | 4,3 | (0,01 ; 6,53 ; 0,01) | 1,71 × 1,00 × 1,81 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.01, 6.53, 0.01, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.71, 1, 1.81) }, -- WoodDark
```

### `MET_Village_Inn_1` (à corriger)
Script `finish_village_inn_studio.luau`, 4 Parts, type solide, FBX `assets/models/village/inn_1.fbx`, emprise 46,0 × 10,8 × 22,4 studs.

Couverture : mur 99,8 % de 1905 studs² ; rampe 93,1 % de 18 studs² ; plateau 98,8 % de 94 studs² ; mur haut 99,7 % de 671 studs² ; toit 100,0 % de 2332 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 4,1 | (4,02 ; 5,03 ; -7,21) | 14,68 × 1,73 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(4.02, 5.03, -7.21, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.68, 1.73, 1) }, -- Iron
```

### `MET_Facade_InnGoldSign` (à corriger)
Script `finish_catalog_legendary_studio.luau`, 0 Parts, type habillage, couvert aussi par : `MET_Village_Inn_1`, FBX `assets/models/catalog/facade_inngoldsign.fbx`, emprise 43,0 × 5,7 × 4,3 studs.

Couverture : mur 35,9 % de 10 studs² ; rampe 4,1 % de 2 studs² ; plateau 6,7 % de 4 studs² ; mur haut 45,4 % de 26 studs² ; toit 39,5 % de 4 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Gold` (racine) | 3,6 | (-21,09 ; 5,57 ; -8,40) | 1,00 × 2,81 × 3,29 |
| mur haut | `Gold` (HangSign) | 14,2 | (-20,81 ; 8,43 ; -8,57) | 1,00 × 2,84 × 3,58 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-21.09, 5.57, -8.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 2.81, 3.29) }, -- Gold
```

### `MET_Chalet_TrailPost` (à corriger)
Script `finish_refuge_foret_studio.luau`, 2 Parts, type solide, FBX `assets/models/chalet_refuge/chalet_trailpost.fbx`, emprise 6,5 × 9,6 × 5,0 studs.

Couverture : mur 82,3 % de 20 studs² ; rampe 75,7 % de 3 studs² ; plateau 76,9 % de 2 studs² ; mur haut 74,4 % de 14 studs² ; toit 86,0 % de 6 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Iron` (racine) | 3,5 | (0,93 ; 6,37 ; -0,00) | 5,71 × 1,21 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0.93, 6.37, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.71, 1.21, 1) }, -- Iron
```

### `MET_KitForest_Rock_L_B` (à corriger)
Script `finish_kit_forest_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_forest/rock_l_b.fbx`, emprise 10,8 × 4,0 × 6,2 studs.

Couverture : mur 88,7 % de 31 studs² ; rampe 100,0 % de 85 studs² ; plateau 100,0 % de 9 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `RockFlat` (racine) | 3,5 | (5,37 ; 1,65 ; -0,06) | 1,00 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(5.37, 1.65, -0.06, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1, 1, 1) }, -- RockFlat
```

### `MET_KitShop_SkiRack_A` (à corriger)
Script `finish_kit_shop_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_shop/skirack_a.fbx`, emprise 6,5 × 5,8 × 2,7 studs.

Couverture : mur 95,9 % de 73 studs² ; rampe 90,9 % de 2 studs² ; plateau 100,0 % de 5 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Orange` (racine) | 3,0 | (-0,00 ; 5,58 ; 0,47) | 5,45 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0, 5.58, 0.47, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.45, 1, 1) }, -- Orange
```

### `MET_KitReward_Timer_A` (à corriger)
Script `finish_kit_reward_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_reward/timer_a.fbx`, emprise 4,2 × 7,8 × 2,3 studs.

Couverture : mur 77,3 % de 13 studs² ; rampe 100,0 % de 0 studs² ; plateau 100,0 % de 0 studs² ; mur haut 37,1 % de 6 studs² ; toit 66,1 % de 5 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `WoodLight` (racine) | 2,9 | (0,00 ; 6,61 ; -0,00) | 4,20 × 1,00 × 1,00 |

```lua
{ name = "FixWall_1", cf = CFrame.new(0, 6.61, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.2, 1, 1) }, -- WoodLight
```

### `MET_KitSlope_Turnstile_A` (à corriger)
Script `finish_kit_slope_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_slope/turnstile_a.fbx`, emprise 3,4 × 5,6 × 3,2 studs.

Couverture : mur 87,9 % de 24 studs² ; rampe 86,6 % de 3 studs² ; plateau 95,4 % de 6 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Steel` (racine) | 2,9 | (1,15 ; 3,94 ; -0,87) | 2,99 × 3,20 × 1,26 |

```lua
{ name = "FixWall_1", cf = CFrame.new(1.15, 3.94, -0.87, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.99, 3.2, 1.26) }, -- Steel
```

### `MET_KitIn_Nightstand_Lamp` (à corriger)
Script `finish_kit_interior_c_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_interior/nightstand_lamp.fbx`, emprise 2,4 × 4,3 × 2,2 studs.

Couverture : mur 88,0 % de 20 studs² ; rampe 79,7 % de 1 studs² ; plateau 96,2 % de 10 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur | `Glass` (racine) | 2,4 | (-0,02 ; 3,83 ; 0,19) | 1,12 × 1,00 × 1,14 |

```lua
{ name = "FixWall_1", cf = CFrame.new(-0.02, 3.83, 0.19, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.12, 1, 1.14) }, -- Glass
```

### `MET_Decor_FirSmall_Ribbon` (à corriger)
Script `finish_catalog_commun_studio.luau`, 0 Parts, type solide, FBX `assets/models/catalog/decor_firsmall_ribbon.fbx`, emprise 5,0 × 10,4 × 5,7 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Decor_Snowman_Knit` (à corriger)
Script `finish_catalog_commun_studio.luau`, 0 Parts, type solide, FBX `assets/models/catalog/decor_snowman_knit.fbx`, emprise 5,2 × 6,3 × 3,0 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Facade_Curtains_A` (à corriger)
Script `finish_catalog_rare_studio.luau`, 0 Parts, type solide, FBX `assets/models/catalog/facade_curtains_a.fbx`, emprise 4,7 × 4,8 × 0,9 studs.

- [important] aucune Part de collision (collisions par maillage, ancien régime)

### `MET_Decor_FirGoldStar` (mineur)
Script `finish_catalog_legendary_studio.luau`, 0 Parts, type habillage, FBX `assets/models/catalog/decor_firgoldstar.fbx`, emprise 11,0 × 26,4 × 11,9 studs.

Couverture : mur 0,0 % de 2 studs² ; rampe 0,0 % de 1 studs² ; mur haut 0,0 % de 36 studs² ; toit 0,0 % de 8 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Gold` (racine) | 36,0 | (0,19 ; 19,58 ; -0,31) | 10,46 × 23,15 × 10,53 |
| toit | `Gold` (racine) | 8,4 | (0,22 ; 19,30 ; -0,28) | 10,32 × 22,01 × 10,22 |

### `MET_Facade_CafeAlpine_L1` (mineur)
Script `finish_catalog_epic_studio.luau`, 0 Parts, type habillage, FBX `assets/models/catalog/facade_cafealpine_l1.fbx`, emprise 21,0 × 6,3 × 11,8 studs.

Couverture : mur haut 0,0 % de 164 studs² ; toit 0,0 % de 29 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `WoodLight` (racine) | 82,2 | (-9,89 ; 11,61 ; 2,19) | 1,23 × 5,96 × 10,80 |
| mur haut | `WoodLight` (racine) | 82,2 | (9,85 ; 11,75 ; 2,02) | 1,16 × 6,25 × 11,33 |
| toit | `WoodLight` (racine) | 14,5 | (-9,88 ; 11,53 ; 1,89) | 1,20 × 5,58 × 10,83 |
| toit | `WoodLight` (racine) | 14,5 | (9,86 ; 11,53 ; 2,26) | 1,16 × 5,58 × 10,30 |

### `MET_Facade_CafeAlpine_L2` (mineur)
Script `finish_catalog_epic_studio.luau`, 0 Parts, type habillage, FBX `assets/models/catalog/facade_cafealpine_l2.fbx`, emprise 24,6 × 5,9 × 10,5 studs.

Couverture : mur haut 0,0 % de 138 studs² ; toit 0,0 % de 26 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `WoodLight` (racine) | 69,0 | (-11,69 ; 12,11 ; 2,48) | 1,27 × 5,59 × 9,31 |
| mur haut | `WoodLight` (racine) | 69,0 | (11,67 ; 12,22 ; 2,29) | 1,23 × 5,81 × 9,70 |
| toit | `WoodLight` (racine) | 12,8 | (-11,69 ; 12,07 ; 2,18) | 1,25 × 5,25 × 9,71 |
| toit | `WoodLight` (racine) | 12,8 | (11,66 ; 12,07 ; 2,61) | 1,17 × 5,24 × 9,36 |

### `MET_Facade_RestoChalet` (mineur)
Script `finish_catalog_legendary_studio.luau`, 0 Parts, type habillage, couvert aussi par : `MET_Village_Resto_1`, FBX `assets/models/catalog/facade_restochalet.fbx`, emprise 21,6 × 21,4 × 4,3 studs.

Couverture : mur 57,9 % de 7 studs² ; rampe 28,2 % de 2 studs² ; plateau 10,4 % de 2 studs² ; mur haut 34,1 % de 132 studs² ; toit 73,9 % de 14 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Gold` (Roof) | 87,3 | (-1,44 ; 16,59 ; -4,15) | 18,59 × 19,05 × 4,20 |

### `MET_Hotel_2` (mineur)
Script `finish_v1_hotel_studio.luau`, 4 Parts, type solide, couvert aussi par : `MET_Hotel_1`, FBX `assets/models/v1/hotel_2.fbx`, emprise 45,9 × 35,6 × 30,0 studs.

Couverture : mur haut 92,3 % de 8694 studs² ; toit 96,0 % de 5321 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Timber` (racine) | 666,5 | (0,03 ; 42,47 ; 5,00) | 41,92 × 12,62 × 25,00 |
| toit | `Timber` (racine) | 198,5 | (0,41 ; 42,55 ; 5,01) | 41,00 × 12,57 × 24,91 |

### `MET_Hotel_Annex_1` (mineur)
Script `finish_v1_hotel_l2_studio.luau`, 7 Parts, type solide, FBX `assets/models/v1/hotel_l2_1.fbx`, emprise 45,5 × 40,9 × 27,4 studs.

Couverture : mur 100,0 % de 1776 studs² ; rampe 89,1 % de 14 studs² ; plateau 100,0 % de 41 studs² ; mur haut 99,5 % de 9318 studs² ; toit 97,0 % de 8658 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 156,1 | (-0,00 ; 40,53 ; 7,39) | 42,30 × 1,00 × 7,72 |
| toit | `Snow` (racine) | 55,5 | (1,25 ; 26,94 ; -8,54) | 38,63 × 11,73 × 1,50 |
| toit | `Snow` (racine) | 37,1 | (0,00 ; 17,22 ; -8,99) | 31,18 × 1,00 × 1,00 |
| mur haut | `Snow` (racine) | 20,9 | (0,14 ; 24,77 ; -8,55) | 31,47 × 15,80 × 1,59 |
| mur haut | `Snow` (racine) | 11,9 | (-9,43 ; 40,42 ; 7,34) | 23,47 × 1,00 × 7,81 |
| mur haut | `Snow` (racine) | 10,1 | (14,75 ; 40,44 ; 7,36) | 12,84 × 1,00 × 7,78 |

### `MET_KitChair_Pylon_A` (mineur)
Script `finish_kit_chair_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_chair/pylon_a.fbx`, emprise 11,6 × 20,0 × 5,6 studs.

Couverture : mur 100,0 % de 38 studs² ; plateau 100,0 % de 0 studs² ; mur haut 45,9 % de 143 studs² ; toit 25,8 % de 74 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Steel` (racine) | 77,2 | (0,00 ; 17,97 ; -0,00) | 11,60 × 4,01 × 5,60 |
| toit | `Steel` (racine) | 54,6 | (0,04 ; 18,06 ; -0,15) | 11,19 × 3,83 × 5,24 |

### `MET_KitChair_Pylon_A_Look1` (mineur)
Script `finish_kit_chair_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_chair/pylon_a_look1.fbx`, emprise 11,6 × 20,0 × 2,6 studs.

Couverture : mur 100,0 % de 40 studs² ; mur haut 75,2 % de 100 studs² ; toit 42,5 % de 20 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `BlockStone` (racine) | 24,8 | (0,00 ; 19,18 ; -0,00) | 11,60 × 1,55 × 1,80 |

### `MET_KitChair_Pylon_A_Look2` (mineur)
Script `finish_kit_chair_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_chair/pylon_a_look2.fbx`, emprise 11,2 × 20,0 × 2,9 studs.

Couverture : mur 100,0 % de 22 studs² ; mur haut 48,4 % de 95 studs² ; toit 26,7 % de 18 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Steel` (racine) | 48,9 | (0,00 ; 18,29 ; -0,00) | 11,20 × 3,31 × 2,90 |
| toit | `Steel` (racine) | 13,6 | (0,02 ; 18,51 ; -0,11) | 11,12 × 2,96 × 2,49 |

### `MET_KitIn_Mezzanine_8` (mineur)
Script `finish_kit_interior_c_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_interior/mezzanine_8.fbx`, emprise 8,6 × 12,1 × 8,1 studs.

Couverture : mur 100,0 % de 21 studs² ; mur haut 92,5 % de 156 studs² ; toit 99,0 % de 87 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Timber` (racine) | 9,7 | (0,68 ; 10,45 ; -2,17) | 6,37 × 1,00 × 3,66 |

### `MET_KitSlope_BannerArch_A` (mineur)
Script `finish_kit_slope_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_slope/bannerarch_a.fbx`, emprise 22,7 × 13,1 × 2,9 studs.

Couverture : mur haut 28,3 % de 30 studs² ; toit 19,7 % de 24 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `White` (racine) | 21,4 | (0,27 ; 11,51 ; -0,00) | 15,60 × 2,91 × 1,08 |
| toit | `Snow` (racine) | 19,5 | (0,27 ; 11,62 ; -0,00) | 16,05 × 2,85 × 1,06 |

### `MET_KitSlope_Floodlight_A` (mineur)
Script `finish_kit_slope_studio.luau`, 1 Parts, type solide, FBX `assets/models/kit_slope/floodlight_a.fbx`, emprise 4,8 × 15,7 × 5,6 studs.

Couverture : mur 100,0 % de 58 studs² ; rampe 100,0 % de 11 studs² ; plateau 100,0 % de 4 studs² ; mur haut 46,6 % de 79 studs² ; toit 80,3 % de 31 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Iron` (racine) | 42,2 | (0,00 ; 13,69 ; -0,27) | 3,20 × 3,80 × 1,18 |

### `MET_KitSlope_StartGate_A` (mineur)
Script `finish_kit_slope_studio.luau`, 4 Parts, type solide, FBX `assets/models/kit_slope/startgate_a.fbx`, emprise 22,7 × 19,1 × 8,5 studs.

Couverture : mur 99,0 % de 178 studs² ; rampe 100,0 % de 12 studs² ; plateau 98,8 % de 86 studs² ; mur haut 29,0 % de 572 studs² ; toit 6,6 % de 561 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `WoodDark` (racine) | 524,0 | (0,01 ; 13,25 ; 0,02) | 22,68 × 11,66 × 8,44 |
| mur haut | `WoodDark` (racine) | 405,9 | (-0,00 ; 12,88 ; 0,00) | 22,74 × 11,71 × 8,49 |

### `MET_KitSlope_StartGate_A_Look1` (mineur)
Script `finish_kit_slope_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_slope/startgate_a_look1.fbx`, emprise 19,6 × 13,3 × 3,3 studs.

Couverture : mur 100,0 % de 109 studs² ; plateau 100,0 % de 18 studs² ; mur haut 45,6 % de 212 studs² ; toit 35,7 % de 89 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `BlockLight` (racine) | 115,4 | (-0,01 ; 11,65 ; -0,25) | 11,99 × 3,30 × 3,10 |
| toit | `BlockDark` (racine) | 57,0 | (0,02 ; 12,80 ; -0,37) | 11,53 × 1,00 × 2,78 |

### `MET_KitStreet_Lamp_Double` (mineur)
Script `finish_kit_street_studio.luau`, 2 Parts, type solide, FBX `assets/models/kit_street/lamp_double.fbx`, emprise 6,2 × 13,2 × 2,8 studs.

Couverture : mur 99,5 % de 22 studs² ; rampe 100,0 % de 3 studs² ; plateau 99,6 % de 23 studs² ; mur haut 64,1 % de 19 studs² ; toit 13,3 % de 11 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Iron` (racine) | 9,9 | (-0,00 ; 10,21 ; 0,05) | 6,24 × 4,63 × 1,11 |

### `MET_KitTown_ShopChalet_A` (mineur)
Script `finish_kit_town_studio.luau`, 6 Parts, type solide, FBX `assets/models/kit_town/shopchalet_a.fbx`, emprise 27,9 × 31,5 × 22,0 studs.

Couverture : mur 99,9 % de 1569 studs² ; rampe 100,0 % de 12 studs² ; plateau 99,7 % de 283 studs² ; mur haut 79,3 % de 5623 studs² ; toit 32,9 % de 2174 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (Roof) | 1458,6 | (0,01 ; 19,43 ; -1,15) | 27,65 × 24,21 × 21,79 |
| mur haut | `Snow` (Roof) | 1165,0 | (0,00 ; 19,25 ; -1,16) | 27,90 × 24,51 × 21,81 |

### `MET_KitTown_ShopChalet_B` (mineur)
Script `finish_kit_town_studio.luau`, 6 Parts, type solide, FBX `assets/models/kit_town/shopchalet_b.fbx`, emprise 23,5 × 30,6 × 22,2 studs.

Couverture : mur 99,9 % de 1506 studs² ; rampe 100,0 % de 12 studs² ; plateau 99,8 % de 254 studs² ; mur haut 83,4 % de 5284 studs² ; toit 32,8 % de 1804 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (Roof) | 1211,9 | (-0,04 ; 18,92 ; -1,10) | 23,40 × 23,45 × 21,91 |
| mur haut | `Snow` (Roof) | 874,9 | (-0,00 ; 18,79 ; -1,06) | 23,50 × 23,51 × 22,00 |

### `MET_KitV_House_A_Look1` (mineur)
Script `finish_kit_village_studio.luau`, 4 Parts, type solide, FBX `assets/models/kit_village/house_a_look1.fbx`, emprise 27,0 × 14,6 × 20,5 studs.

Couverture : mur 100,0 % de 1329 studs² ; rampe 100,0 % de 1 studs² ; plateau 100,0 % de 166 studs² ; mur haut 69,8 % de 1571 studs² ; toit 6,0 % de 1502 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 1411,9 | (-0,01 ; 13,65 ; 0,01) | 26,96 × 1,90 × 18,95 |
| mur haut | `BlockLight` (racine) | 474,0 | (0,00 ; 13,05 ; -0,00) | 27,00 × 3,07 × 19,00 |

### `MET_KitV_House_B` (mineur)
Script `finish_kit_village_studio.luau`, 7 Parts, type solide, FBX `assets/models/kit_village/house_b.fbx`, emprise 33,0 × 20,6 × 20,9 studs.

Couverture : mur 100,0 % de 1667 studs² ; rampe 100,0 % de 18 studs² ; plateau 99,8 % de 275 studs² ; mur haut 63,8 % de 2444 studs² ; toit 17,3 % de 1786 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 1476,4 | (2,70 ; 13,99 ; -0,01) | 32,78 × 13,32 × 19,69 |
| mur haut | `Snow` (racine) | 885,1 | (2,73 ; 13,77 ; -0,00) | 32,96 × 13,55 × 19,89 |

### `MET_LakeChalet_03_Roof` (mineur)
Script `finish_lac_gele_studio.luau`, 3 Parts, type solide, FBX `assets/models/chalet_lac/lake_03_roof.fbx`, emprise 61,8 × 41,1 × 40,4 studs.

Couverture : mur 100,0 % de 32 studs² ; mur haut 54,3 % de 3626 studs² ; toit 87,3 % de 8509 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `WoodDark` (racine) | 1653,1 | (0,00 ; 35,73 ; 2,97) | 61,00 × 23,26 × 39,01 |
| toit | `Snow` (racine) | 852,5 | (-0,06 ; 33,29 ; -8,81) | 25,39 × 14,81 × 14,75 |
| toit | `Snow` (racine) | 211,6 | (0,06 ; 47,01 ; 3,00) | 60,73 × 1,00 × 2,65 |

### `MET_LakeChalet_Style_GlassHouse` (mineur)
Script `finish_lac_gele_studio.luau`, 2 Parts, type solide, FBX `assets/models/chalet_lac/lake_style_glasshouse.fbx`, emprise 61,6 × 29,4 × 54,1 studs.

Couverture : mur 100,0 % de 29 studs² ; mur haut 49,4 % de 4054 studs² ; toit 100,0 % de 4994 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Pane` (Curtain) | 1032,5 | (-13,39 ; 21,93 ; 0,65) | 29,61 × 9,44 × 36,90 |
| mur haut | `Pane` (Curtain) | 1020,2 | (17,72 ; 21,92 ; 0,64) | 21,82 × 9,45 × 36,91 |

### `MET_Refuge_03_Roof` (mineur)
Script `finish_refuge_foret_studio.luau`, 3 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_03_roof.fbx`, emprise 58,6 × 26,0 × 40,5 studs.

Couverture : mur haut 40,8 % de 3001 studs² ; toit 89,6 % de 7495 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `WoodDark` (racine) | 1139,3 | (-10,12 ; 30,97 ; 4,66) | 37,57 × 21,21 × 38,11 |
| toit | `Snow` (racine) | 647,9 | (-9,99 ; 33,75 ; -4,58) | 37,22 × 15,80 × 19,60 |
| mur haut | `WoodDark` (racine) | 626,4 | (16,09 ; 30,75 ; 6,35) | 25,63 × 21,03 × 34,72 |
| toit | `Snow` (racine) | 75,5 | (18,14 ; 41,21 ; 4,00) | 21,37 × 1,00 × 2,47 |
| toit | `Snow` (racine) | 22,0 | (5,02 ; 45,68 ; 3,99) | 3,23 × 1,00 × 3,08 |
| toit | `Timber` (racine) | 17,1 | (-26,24 ; 29,49 ; 4,42) | 1,00 × 8,69 × 12,25 |
| toit | `Timber` (racine) | 16,1 | (26,25 ; 29,29 ; 4,21) | 1,00 × 8,28 × 10,81 |

### `MET_Refuge_04_CommonRoom` (mineur)
Script `finish_refuge_foret_studio.luau`, 6 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_04_commonroom.fbx`, emprise 45,0 × 22,8 × 23,0 studs.

Couverture : mur 99,9 % de 347 studs² ; rampe 100,0 % de 4 studs² ; plateau 100,0 % de 130 studs² ; mur haut 80,8 % de 385 studs² ; toit 82,3 % de 207 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Brass` (racine) | 47,9 | (-16,00 ; 10,59 ; 19,14) | 12,00 × 3,47 × 1,00 |
| toit | `Brass` (racine) | 29,2 | (-16,15 ; 10,70 ; 19,14) | 11,21 × 3,30 × 1,00 |
| mur haut | `Timber` (racine) | 19,8 | (16,75 ; 11,57 ; 17,30) | 10,60 × 9,03 × 2,89 |

### `MET_Refuge_Style_GrandLodge` (mineur)
Script `finish_refuge_foret_studio.luau`, 13 Parts, type solide, FBX `assets/models/chalet_refuge/refuge_style_grandlodge.fbx`, emprise 58,4 × 15,3 × 40,4 studs.

Couverture : mur haut 94,6 % de 4343 studs² ; toit 97,8 % de 3473 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Stone` (racine) | 104,0 | (5,00 ; 31,03 ; 4,00) | 2,60 × 9,87 × 2,60 |
| mur haut | `WoodLight` (Logs) | 67,6 | (-0,04 ; 26,92 ; 21,10) | 54,95 × 12,12 × 2,89 |
| mur haut | `WoodLight` (Logs) | 64,2 | (-0,03 ; 26,91 ; -13,08) | 54,98 × 12,16 × 2,85 |
| toit | `WoodLight` (Logs) | 20,0 | (13,66 ; 26,78 ; 21,07) | 27,27 × 11,68 × 2,43 |
| toit | `WoodLight` (Logs) | 18,7 | (21,66 ; 26,77 ; -13,15) | 11,29 × 11,27 × 2,50 |
| toit | `WoodLight` (Logs) | 15,5 | (-21,81 ; 27,08 ; -12,94) | 11,29 × 11,75 × 2,45 |
| toit | `WoodLight` (Logs) | 11,0 | (-25,77 ; 25,95 ; 21,08) | 3,48 × 9,76 × 2,50 |

### `MET_School_Annex_2` (mineur)
Script `finish_v1_school_l2_studio.luau`, 6 Parts, type solide, couvert aussi par : `MET_School_Annex_1`, FBX `assets/models/v1/school_l2_2.fbx`, emprise 20,1 × 16,0 × 16,2 studs.

Couverture : mur 100,0 % de 1012 studs² ; rampe 100,0 % de 15 studs² ; plateau 100,0 % de 454 studs² ; mur haut 99,5 % de 643 studs² ; toit 98,5 % de 1373 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 20,7 | (9,84 ; 15,89 ; 6,83) | 1,11 × 1,00 × 13,54 |

### `MET_School_Building_2` (mineur)
Script `finish_v1_school_studio.luau`, 9 Parts, type solide, couvert aussi par : `MET_School_Building_1`, FBX `assets/models/v1/school_2.fbx`, emprise 44,7 × 23,7 × 24,5 studs.

Couverture : mur 100,0 % de 1223 studs² ; rampe 100,0 % de 1 studs² ; plateau 100,0 % de 63 studs² ; mur haut 76,7 % de 1745 studs² ; toit 95,1 % de 2788 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Timber` (racine) | 407,2 | (0,32 ; 18,71 ; 4,50) | 25,83 × 9,91 × 21,00 |
| toit | `Timber` (racine) | 135,6 | (0,93 ; 17,44 ; 4,50) | 28,16 × 12,54 × 20,81 |

### `MET_School_Building_3` (mineur)
Script `finish_v1_school_studio.luau`, 8 Parts, type solide, couvert aussi par : `MET_School_Building_1`, `MET_School_Building_2`, FBX `assets/models/v1/school_3.fbx`, emprise 34,1 × 27,1 × 30,6 studs.

Couverture : mur 97,6 % de 68 studs² ; rampe 50,9 % de 3 studs² ; plateau 93,1 % de 10 studs² ; mur haut 97,0 % de 1238 studs² ; toit 98,0 % de 3041 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 46,2 | (-3,28 ; 26,37 ; 4,09) | 7,62 × 1,55 × 23,10 |
| mur haut | `PisteBlue` (racine) | 12,8 | (16,00 ; 10,89 ; -13,13) | 3,40 × 5,71 × 1,00 |
| toit | `SnowShade` (racine) | 9,4 | (15,75 ; 12,59 ; 4,49) | 1,20 × 1,33 × 22,13 |
| mur haut | `SnowShade` (racine) | 8,3 | (-15,72 ; 11,97 ; 4,50) | 1,42 × 2,28 × 25,00 |

### `MET_SummitChalet_02_Frame` (mineur)
Script `finish_summit_chalet_studio.luau`, 12 Parts, type solide, couvert aussi par : `MET_SummitChalet_01_Foundation`, `MET_SummitChalet_03_Ground`, FBX `assets/models/buildings/summit_chalet_02_frame.fbx`, emprise 47,2 × 39,5 × 36,8 studs.

Couverture : mur 100,0 % de 385 studs² ; rampe 100,0 % de 2 studs² ; plateau 100,0 % de 19 studs² ; mur haut 45,1 % de 7555 studs² ; toit 57,2 % de 3290 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `WoodLight` (racine) | 4144,9 | (-0,00 ; 31,81 ; 5,00) | 46,92 × 22,11 × 36,80 |
| toit | `WoodLight` (racine) | 1236,2 | (-0,01 ; 35,96 ; 5,03) | 47,14 × 13,91 × 36,65 |
| toit | `WoodLight` (racine) | 171,8 | (-0,05 ; 21,00 ; 4,98) | 43,88 × 1,00 × 29,95 |

### `MET_SummitChalet_03_Ground` (mineur)
Script `finish_summit_chalet_studio.luau`, 10 Parts, type solide, couvert aussi par : `MET_SummitChalet_01_Foundation`, `MET_SummitChalet_02_Frame`, FBX `assets/models/buildings/summit_chalet_03_ground.fbx`, emprise 44,9 × 19,1 × 34,9 studs.

Couverture : mur 98,8 % de 340 studs² ; rampe 96,5 % de 8 studs² ; plateau 98,6 % de 60 studs² ; mur haut 96,0 % de 3723 studs² ; toit 72,7 % de 628 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `WoodLight` (racine) | 170,4 | (-0,03 ; 11,56 ; -11,27) | 14,69 × 8,27 × 6,28 |
| mur haut | `WoodLight` (racine) | 146,0 | (-0,00 ; 11,40 ; -11,22) | 14,89 × 8,41 × 6,45 |

### `MET_Tree_Coach` (mineur)
Script `finish_tree_lot1_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/coach.fbx`, emprise 10,2 × 13,6 × 40,0 studs.

Couverture : mur 100,0 % de 1233 studs² ; rampe 100,0 % de 46 studs² ; plateau 100,0 % de 322 studs² ; mur haut 99,6 % de 1186 studs² ; toit 93,5 % de 621 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `White` (racine) | 40,4 | (0,00 ; 13,60 ; 10,04) | 4,78 × 1,00 × 7,85 |

### `MET_Tree_EmileBus` (mineur)
Script `finish_tree_lot1_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/emile_bus.fbx`, emprise 9,4 × 12,7 × 32,0 studs.

Couverture : mur 100,0 % de 716 studs² ; rampe 100,0 % de 64 studs² ; plateau 100,0 % de 430 studs² ; mur haut 95,5 % de 570 studs² ; toit 93,7 % de 283 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Leather` (racine) | 25,4 | (-0,02 ; 12,35 ; -1,86) | 3,96 × 1,00 × 7,07 |
| toit | `Leather` (racine) | 17,7 | (-0,05 ; 12,38 ; -1,89) | 3,88 × 1,00 × 6,98 |

### `MET_Tree_Minibus` (mineur)
Script `finish_tree_lot1_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/minibus.fbx`, emprise 8,6 × 10,0 × 19,0 studs.

Couverture : mur 100,0 % de 662 studs² ; rampe 100,0 % de 66 studs² ; plateau 100,0 % de 125 studs² ; mur haut 94,0 % de 120 studs² ; toit 83,2 % de 162 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Iron` (racine) | 27,3 | (0,02 ; 9,88 ; 2,18) | 2,72 × 1,00 × 9,32 |

### `MET_Tree_QueueShelter` (mineur)
Script `finish_tree_lot2_studio.luau`, 5 Parts, type solide, FBX `assets/models/tree/queue_shelter.fbx`, emprise 15,0 × 13,3 × 10,6 studs.

Couverture : mur 100,0 % de 50 studs² ; mur haut 78,2 % de 154 studs² ; toit 46,2 % de 516 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 277,5 | (0,00 ; 10,60 ; 0,00) | 8,74 × 5,43 × 10,59 |
| mur haut | `Snow` (racine) | 33,7 | (0,60 ; 10,52 ; -0,00) | 6,60 × 5,41 × 10,60 |

### `MET_Tree_ShuttleBus` (mineur)
Script `finish_tree_lot1_studio.luau`, 1 Parts, type solide, FBX `assets/models/tree/shuttle_bus.fbx`, emprise 10,3 × 11,4 × 34,0 studs.

Couverture : mur 100,0 % de 1164 studs² ; rampe 100,0 % de 33 studs² ; plateau 100,0 % de 270 studs² ; mur haut 99,5 % de 578 studs² ; toit 93,3 % de 531 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `White` (racine) | 35,4 | (-0,01 ; 11,31 ; 8,47) | 4,66 × 1,00 × 6,87 |

### `MET_Tree_TouristKiosk` (mineur)
Script `finish_tree_lot1_studio.luau`, 3 Parts, type solide, FBX `assets/models/tree/tourist_kiosk.fbx`, emprise 9,4 × 18,6 × 9,1 studs.

Couverture : mur 99,7 % de 289 studs² ; rampe 82,9 % de 3 studs² ; plateau 99,2 % de 23 studs² ; mur haut 91,5 % de 62 studs² ; toit 45,2 % de 278 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Roof` (racine) | 151,6 | (-0,04 ; 9,76 ; -0,00) | 9,01 × 4,43 × 9,09 |

### `MET_Treehouse_2` (mineur)
Script `finish_v1_treehouse_studio.luau`, 18 Parts, type solide, couvert aussi par : `MET_Treehouse_1`, FBX `assets/models/v1/treehouse_2.fbx`, emprise 14,4 × 15,1 × 11,8 studs.

Couverture : mur haut 91,2 % de 1070 studs² ; toit 81,3 % de 579 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 106,0 | (-3,18 ; 22,38 ; 3,49) | 9,11 × 6,78 × 9,79 |
| mur haut | `Iron` (racine) | 94,2 | (-1,00 ; 18,23 ; 3,29) | 13,62 × 12,64 × 10,23 |

### `MET_Village_Gate` (mineur)
Script `finish_village_gate_studio.luau`, 4 Parts, type solide, FBX `assets/models/village/gate.fbx`, emprise 36,0 × 13,9 × 7,6 studs.

Couverture : mur 97,7 % de 216 studs² ; rampe 86,8 % de 10 studs² ; plateau 95,2 % de 26 studs² ; mur haut 17,7 % de 327 studs² ; toit 5,6 % de 1098 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 1036,5 | (-0,00 ; 10,44 ; 0,03) | 35,99 × 6,86 × 7,57 |
| mur haut | `Snow` (racine) | 269,3 | (0,00 ; 10,42 ; -0,00) | 36,00 × 6,82 × 7,64 |

### `MET_Village_Inn_2` (mineur)
Script `finish_village_inn_studio.luau`, 3 Parts, type solide, couvert aussi par : `MET_Village_Inn_1`, FBX `assets/models/village/inn_2.fbx`, emprise 45,0 × 13,2 × 21,6 studs.

Couverture : mur haut 99,4 % de 3109 studs² ; toit 99,8 % de 2614 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `WoodLight` (racine) | 8,9 | (-18,47 ; 11,36 ; -7,35) | 6,43 × 5,67 × 1,00 |

### `MET_Village_Inn_3` (mineur)
Script `finish_village_inn_studio.luau`, 4 Parts, type solide, couvert aussi par : `MET_Village_Inn_1`, `MET_Village_Inn_2`, FBX `assets/models/village/inn_3.fbx`, emprise 47,2 × 30,6 × 28,7 studs.

Couverture : mur 94,9 % de 37 studs² ; rampe 59,4 % de 3 studs² ; plateau 28,5 % de 1 studs² ; mur haut 96,0 % de 1113 studs² ; toit 96,7 % de 4220 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (racine) | 102,4 | (0,02 ; 29,71 ; 5,30) | 46,56 × 1,69 × 5,79 |
| toit | `Snow` (racine) | 17,2 | (-0,01 ; 12,19 ; -11,59) | 2,34 × 1,00 × 3,62 |
| mur haut | `SnowShade` (racine) | 14,0 | (0,00 ; 19,05 ; -7,87) | 47,19 × 2,37 × 1,32 |
| mur haut | `SnowShade` (racine) | 11,1 | (0,00 ; 19,06 ; 13,89) | 47,18 × 2,35 × 1,29 |
| toit | `SnowShade` (racine) | 9,3 | (11,21 ; 19,71 ; -7,87) | 22,41 × 1,32 × 1,25 |
| toit | `SnowShade` (racine) | 8,6 | (0,39 ; 19,70 ; 13,87) | 44,50 × 1,30 × 1,25 |

### `MET_Village_Shop` (mineur)
Script `finish_village_shop_studio.luau`, 2 Parts, type solide, FBX `assets/models/village/shop.fbx`, emprise 23,3 × 22,1 × 17,8 studs.

Couverture : mur 99,9 % de 838 studs² ; rampe 83,5 % de 12 studs² ; plateau 99,6 % de 53 studs² ; mur haut 55,2 % de 872 studs² ; toit 32,5 % de 2040 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| toit | `Snow` (Roof) | 1376,9 | (-0,01 ; 16,10 ; 1,00) | 23,20 × 12,09 × 17,79 |
| mur haut | `Snow` (Roof) | 391,1 | (-0,00 ; 15,45 ; 1,00) | 23,29 × 13,18 × 17,80 |

### `MET_Village_Station_3` (mineur)
Script `finish_village_station_2_3_studio.luau`, 5 Parts, type solide, couvert aussi par : `MET_Village_Station_1`, `MET_Village_Station_2`, FBX `assets/models/village/station_3.fbx`, emprise 23,4 × 21,1 × 25,0 studs.

Couverture : mur 100,0 % de 31 studs² ; plateau 100,0 % de 3 studs² ; mur haut 48,4 % de 292 studs² ; toit 71,7 % de 402 studs².


| Trou | Clé (groupe) | Aire (studs²) | Centre (x ; y ; z) | Taille |
|---|---|---|---|---|
| mur haut | `Iron` (racine) | 123,8 | (-0,00 ; 11,43 ; 7,71) | 23,38 × 5,66 × 9,89 |
| toit | `Snow` (racine) | 106,1 | (0,00 ; 11,69 ; 8,19) | 23,08 × 4,71 × 8,92 |
| mur haut | `Iron` (racine) | 27,0 | (0,02 ; 20,41 ; -11,64) | 3,25 × 5,26 × 1,33 |

## 4. Tableau complet

| Modèle | Script | Type | Parts | Murs couverts | Rampes | Trous imp. / mineurs | Code | Verdict |
|---|---|---|---|---|---|---|---|---|
| `MET_Acc_BeaniePompom` | catalog_commun | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Acc_ScarfStripe` | catalog_commun | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_FirSmall_Ribbon` | catalog_commun | solide | 0 | — | — | 0 / 0 |  | à corriger |
| `MET_Decor_FlagCloth_A` | catalog_commun | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_Snowman_Knit` | catalog_commun | solide | 0 | — | — | 0 / 0 |  | à corriger |
| `MET_Acc_HatFur` | catalog_epic | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_Deckchair_Plaid` | catalog_epic | solide | 0 | 0,0 % | 0,0 % | 2 / 0 |  | erreur |
| `MET_Facade_CafeAlpine_L1` | catalog_epic | habillage | 0 | — | — | 0 / 4 |  | mineur |
| `MET_Facade_CafeAlpine_L2` | catalog_epic | habillage | 0 | — | — | 0 / 4 |  | mineur |
| `MET_Facade_GroomerHangar` | catalog_epic | habillage | 2 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Sign_PisteIron_Frame` | catalog_epic | solide | 0 | 0,0 % | 0,0 % | 1 / 0 |  | erreur |
| `MET_Acc_GuideStaff` | catalog_legendary | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Acc_HatTyrol` | catalog_legendary | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_FirGoldStar` | catalog_legendary | habillage | 0 | 0,0 % | 0,0 % | 0 / 2 |  | mineur |
| `MET_Decor_FlagPole_GoldTop` | catalog_legendary | habillage | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_Garland_Star` | catalog_legendary | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_LampCrown` | catalog_legendary | habillage | 0 | 0,0 % | — | 0 / 0 |  | ok |
| `MET_Facade_InnGoldSign` | catalog_legendary | habillage | 0 | 35,9 % | 4,1 % | 1 / 1 |  | à corriger |
| `MET_Facade_RestoChalet` | catalog_legendary | habillage | 0 | 57,9 % | 28,2 % | 0 / 1 |  | mineur |
| `MET_Landmark_WelcomeArch_Lantern` | catalog_legendary | solide | 3 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Skis_Gold_Kit` | catalog_legendary | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_ArchGarland` | catalog_rare | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Decor_Garland_Icicle` | catalog_rare | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Facade_Curtains_A` | catalog_rare | solide | 0 | — | — | 0 / 0 |  | à corriger |
| `MET_Skis_Retro_Kit` | catalog_rare | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Char_SkaterKid_A` | characters_skaters | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Char_SkaterKid_B` | characters_skaters | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Char_SkaterKid_C` | characters_skaters | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Building_GroomerGarage_A` | garage_v3 | solide | 0 | — | — | 0 / 0 | oui | à corriger |
| `MET_GroomerKit_BladeWide` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_CabHeated` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_CabPanorama` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_FinisherWide` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_TillerFast` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_TillerWings` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_TrackCleats` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_Tracks_W16` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_Tracks_W19` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_Tracks_W22` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_Tracks_W25` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_GroomerKit_V8Exhaust` | groomer_kit | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_Vehicle_Groomer_A` | groomer | solide | 0 | — | — | 0 / 0 | oui | à corriger |
| `MET_Heritage_OldStation` | heritage_oldstation | exempté | 0 | — | — | 0 / 0 | oui | ok |
| `MET_KitChair_Pylon_A` | kit_chair | solide | 2 | 100,0 % | — | 0 / 2 |  | mineur |
| `MET_KitChair_Pylon_A_Look1` | kit_chair | solide | 1 | 100,0 % | — | 0 / 1 |  | mineur |
| `MET_KitChair_Pylon_A_Look2` | kit_chair | solide | 2 | 100,0 % | — | 0 / 2 |  | mineur |
| `MET_KitChair_Seat_A` | kit_chair | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitChair_Seat_A_Look1` | kit_chair | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitChair_Seat_A_Look2` | kit_chair | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitChair_StationBottom_A` | kit_chair | solide | 3 | 71,3 % | 5,6 % | 10 / 2 |  | à corriger |
| `MET_KitChair_StationBottom_A_Look1` | kit_chair | solide | 2 | 57,8 % | — | 5 / 2 |  | à corriger |
| `MET_KitChair_StationBottom_A_Look2` | kit_chair | solide | 2 | 71,2 % | 6,7 % | 7 / 2 |  | à corriger |
| `MET_KitChair_StationTop_A` | kit_chair | solide | 2 | 30,0 % | 0,0 % | 7 / 2 |  | à corriger |
| `MET_KitChair_StationTop_A_Look1` | kit_chair | solide | 1 | 10,6 % | — | 1 / 2 |  | à corriger |
| `MET_KitChair_StationTop_A_Look2` | kit_chair | solide | 1 | 8,8 % | — | 1 / 2 |  | à corriger |
| `MET_KitForest_Bush_L` | kit_forest | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Bush_M` | kit_forest | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Bush_S` | kit_forest | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Cliff_Corner_A` | kit_forest | solide | 2 | 98,9 % | — | 1 / 0 |  | à corriger |
| `MET_KitForest_Cliff_Corner_B` | kit_forest | solide | 2 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitForest_Cliff_Straight_A` | kit_forest | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitForest_Cliff_Straight_B` | kit_forest | solide | 1 | 97,9 % | — | 1 / 0 |  | à corriger |
| `MET_KitForest_Log_Fallen` | kit_forest | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Rock_Cluster` | kit_forest | solide | 2 | 100,0 % | 92,9 % | 1 / 0 |  | à corriger |
| `MET_KitForest_Rock_L_A` | kit_forest | solide | 1 | 95,8 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitForest_Rock_L_B` | kit_forest | solide | 1 | 88,7 % | 100,0 % | 1 / 0 |  | à corriger |
| `MET_KitForest_Rock_L_C` | kit_forest | solide | 1 | 98,6 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitForest_Rock_M_A` | kit_forest | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitForest_Rock_M_B` | kit_forest | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Rock_M_C` | kit_forest | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitForest_Rock_S_A` | kit_forest | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Rock_S_B` | kit_forest | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Rock_S_C` | kit_forest | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitForest_Spur_A` | kit_forest | solide | 1 | 88,2 % | 80,9 % | 1 / 1 |  | à corriger |
| `MET_KitForest_Stump_Split` | kit_forest | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Bed_Double` | kit_interior_c | solide | 1 | 84,6 % | 100,0 % | 2 / 0 |  | à corriger |
| `MET_KitIn_BootRack` | kit_interior_c | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitIn_CheeseCellar_Rack` | kit_interior_c | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitIn_FloorLamp` | kit_interior_c | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Frame_L` | kit_interior_c | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Frame_S` | kit_interior_c | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_HelmetShelf` | kit_interior_c | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Lantern_Storm` | kit_interior_c | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Mezzanine_8` | kit_interior_c | solide | 2 | 100,0 % | — | 0 / 1 |  | mineur |
| `MET_KitIn_Mezzanine_Post` | kit_interior_c | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitIn_Nightstand_Lamp` | kit_interior_c | solide | 1 | 88,0 % | 79,7 % | 1 / 0 |  | à corriger |
| `MET_KitIn_Plant_Pot` | kit_interior_c | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitIn_Railing_Carved_8` | kit_interior_c | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Sheepskin` | kit_interior_c | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Skis_Wall` | kit_interior_c | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Wardrobe` | kit_interior_c | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_WaxBench` | kit_interior_c | solide | 1 | 98,5 % | 82,5 % | 0 / 0 |  | ok |
| `MET_KitIn_Armchair_Club` | kit_interior | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_BenchLong` | kit_interior | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Bookcase` | kit_interior | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Buffet` | kit_interior | solide | 1 | 99,7 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Chair_Inn` | kit_interior | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Chandelier_Antler` | kit_interior | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_CoffeeTable` | kit_interior | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Fireplace_Stone` | kit_interior | solide | 1 | 99,8 % | 93,7 % | 0 / 0 |  | ok |
| `MET_KitIn_Rug_8` | kit_interior | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Sofa_Plaid` | kit_interior | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitIn_Stove_Iron` | kit_interior | solide | 1 | 100,0 % | 89,5 % | 0 / 0 |  | ok |
| `MET_KitIn_TableLong` | kit_interior | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Barrier_8` | kit_reward | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Chest_Alpine` | kit_reward | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Chest_Glow` | kit_reward | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Chest_Pine` | kit_reward | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Chest_Summit` | kit_reward | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Podium_A` | kit_reward | solide | 7 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Timer_A` | kit_reward | solide | 1 | 77,3 % | 100,0 % | 1 / 0 |  | à corriger |
| `MET_KitReward_TrophyTable_A` | kit_reward | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Trophy_Bronze` | kit_reward | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitReward_Trophy_Gold` | kit_reward | solide | 1 | 99,2 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitReward_Trophy_Silver` | kit_reward | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitShop_BreadShelf_A` | kit_shop | solide | 0 | 0,0 % | 0,0 % | 3 / 0 |  | erreur |
| `MET_KitShop_CheeseShelf_A` | kit_shop | solide | 0 | 0,0 % | — | 2 / 0 |  | erreur |
| `MET_KitShop_CheeseStall_A` | kit_shop | solide | 2 | 98,1 % | 92,8 % | 0 / 0 |  | ok |
| `MET_KitShop_CowBells_8` | kit_shop | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitShop_PostcardSpinner_A` | kit_shop | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitShop_SignOrnate_A` | kit_shop | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitShop_SkiRack_A` | kit_shop | solide | 1 | 95,9 % | 90,9 % | 1 / 0 |  | à corriger |
| `MET_KitShop_SkiRack_A_Look1` | kit_shop | solide | 1 | 83,2 % | — | 1 / 0 |  | à corriger |
| `MET_KitShop_SkiRack_A_Look2` | kit_shop | solide | 1 | 94,4 % | 83,3 % | 0 / 0 |  | ok |
| `MET_KitShop_SouvenirRack_A` | kit_shop | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitShop_SouvenirRack_A_Look1` | kit_shop | solide | 1 | 98,7 % | — | 0 / 0 |  | ok |
| `MET_KitShop_SouvenirRack_A_Look2` | kit_shop | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitSlope_BannerArch_A` | kit_slope | solide | 2 | — | — | 0 / 2 |  | mineur |
| `MET_KitSlope_BannerPole_A` | kit_slope | solide | 2 | 87,5 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitSlope_Floodlight_A` | kit_slope | solide | 1 | 100,0 % | 100,0 % | 0 / 1 |  | mineur |
| `MET_KitSlope_LampBanner_A` | kit_slope | solide | 2 | 98,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitSlope_QueuePost_Red` | kit_slope | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitSlope_QueueRope_4` | kit_slope | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitSlope_QueueRope_8` | kit_slope | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitSlope_SlalomGate_A` | kit_slope | solide | 0 | 0,0 % | 0,0 % | 1 / 0 |  | erreur |
| `MET_KitSlope_StartGate_A` | kit_slope | solide | 4 | 99,0 % | 100,0 % | 0 / 2 |  | mineur |
| `MET_KitSlope_StartGate_A_Look1` | kit_slope | solide | 2 | 100,0 % | — | 0 / 2 |  | mineur |
| `MET_KitSlope_StartGate_A_Look2` | kit_slope | solide | 2 | 88,0 % | 100,0 % | 3 / 2 |  | à corriger |
| `MET_KitSlope_Torch_A` | kit_slope | solide | 2 | 78,9 % | 74,0 % | 1 / 0 |  | à corriger |
| `MET_KitSlope_Turnstile_A` | kit_slope | solide | 1 | 87,9 % | 86,6 % | 1 / 0 |  | à corriger |
| `MET_KitSlope_Turnstile_A_Look1` | kit_slope | solide | 1 | 96,0 % | 55,8 % | 0 / 0 |  | ok |
| `MET_KitSlope_Turnstile_A_Look2` | kit_slope | solide | 1 | 98,8 % | 88,2 % | 0 / 0 |  | ok |
| `MET_Story_Envelope` | kit_story | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_Story_GlowBeacon` | kit_story | solide | 1 | 56,5 % | 83,6 % | 2 / 0 |  | à corriger |
| `MET_Story_Journal` | kit_story | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_Story_LanternBrass` | kit_story | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_Story_Letter` | kit_story | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_Story_Map` | kit_story | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_Story_Motor_Rusty` | kit_story | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_Story_OldCabin_1` | kit_story | solide | 2 | 19,2 % | 99,6 % | 2 / 1 |  | à corriger |
| `MET_Story_Photo` | kit_story | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_Story_Pulley_Bent` | kit_story | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_Bench_Cast` | kit_street | solide | 2 | 96,7 % | 98,7 % | 0 / 0 |  | ok |
| `MET_KitStreet_Bin_Wood` | kit_street | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_Bridge_Stone` | kit_street | solide | 26 | 72,6 % | 95,6 % | 1 / 2 |  | à corriger |
| `MET_KitStreet_Curb_Snow_8` | kit_street | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitStreet_Lamp_Alpine` | kit_street | solide | 2 | 99,1 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_Lamp_Classic` | kit_street | solide | 2 | 98,8 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_Lamp_Double` | kit_street | solide | 2 | 99,5 % | 100,0 % | 0 / 1 |  | mineur |
| `MET_KitStreet_Lamp_Low` | kit_street | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitStreet_Mailbox_A` | kit_street | solide | 2 | 91,9 % | 65,2 % | 1 / 0 |  | à corriger |
| `MET_KitStreet_Path_Cross_8` | kit_street | petit objet | 2 | — | — | 0 / 0 |  | ok |
| `MET_KitStreet_Path_Curve_8` | kit_street | petit objet | 4 | — | — | 0 / 0 |  | ok |
| `MET_KitStreet_Path_Paved_8` | kit_street | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitStreet_Path_Straight_8` | kit_street | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitStreet_Planter_Long` | kit_street | solide | 1 | 100,0 % | 85,2 % | 0 / 0 |  | ok |
| `MET_KitStreet_Planter_Square` | kit_street | solide | 1 | 100,0 % | 88,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_Steps_Stone_5` | kit_street | solide | 7 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_Torrent_16` | kit_street | solide | 5 | 79,9 % | 97,5 % | 2 / 0 |  | à corriger |
| `MET_KitStreet_Wall_Stone_8` | kit_street | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitStreet_WoodShed_A` | kit_street | solide | 2 | 96,7 % | 96,2 % | 2 / 0 |  | à corriger |
| `MET_KitTown_Belfry` | kit_town | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitTown_Clock_Face` | kit_town | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitTown_Door_Double` | kit_town | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitTown_Flag_Wall` | kit_town | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitTown_House_D` | kit_town | solide | 7 | 99,6 % | 98,4 % | 2 / 2 |  | à corriger |
| `MET_KitTown_House_E` | kit_town | solide | 4 | 99,5 % | 97,0 % | 4 / 2 |  | à corriger |
| `MET_KitTown_Notice_Board` | kit_town | solide | 1 | 93,6 % | 87,8 % | 2 / 0 |  | à corriger |
| `MET_KitTown_Perron_8` | kit_town | solide | 5 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitTown_ShopChalet_A` | kit_town | solide | 6 | 99,9 % | 100,0 % | 0 / 2 |  | mineur |
| `MET_KitTown_ShopChalet_B` | kit_town | solide | 6 | 99,9 % | 100,0 % | 0 / 2 |  | mineur |
| `MET_KitTown_TownHall` | kit_town | solide | 9 | 99,7 % | 96,5 % | 1 / 4 |  | à corriger |
| `MET_KitTown_Wall_Stone_Shop` | kit_town | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_Prop_Barrel_A` | kit_village_props | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Prop_Bucket_A` | kit_village_props | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_Prop_CheeseBoxes_A` | kit_village_props | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_Prop_CrateStack_A` | kit_village_props | solide | 2 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Prop_Crate_A` | kit_village_props | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_Prop_Crate_B` | kit_village_props | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_Prop_HandCart_A` | kit_village_props | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Prop_LogHorse_A` | kit_village_props | solide | 2 | 98,1 % | 97,3 % | 0 / 0 |  | ok |
| `MET_Prop_Sled_A` | kit_village_props | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Awning_8` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Balcony_8` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Band_4` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Band_8` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Bench_Wood` | kit_village | solide | 1 | 62,9 % | 0,0 % | 2 / 0 |  | à corriger |
| `MET_KitV_Brasero` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Chair_Terrace` | kit_village | solide | 1 | 49,0 % | — | 1 / 0 |  | à corriger |
| `MET_KitV_Chimney_Stone` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Chimney_Stove` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Corner_Look1` | kit_village | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Corner_Stone` | kit_village | solide | 0 | 0,0 % | 0,0 % | 3 / 2 |  | erreur |
| `MET_KitV_Corner_Timber` | kit_village | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Deck_4x4` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Deck_8x4` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Door_Glazed` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Door_Plank` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Fence_Gate_4` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Fence_Picket_8` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Fence_Pillar_Stone` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Fence_Rail_8` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_FlowerBox` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Gable_S16_Plaster` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Gable_S16_Wood` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Gable_S24_Plaster` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Gable_S24_Wood` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Garland_8` | kit_village | exempté | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_House_A` | kit_village | solide | 7 | 99,4 % | 88,6 % | 4 / 2 |  | à corriger |
| `MET_KitV_House_A_Look1` | kit_village | solide | 4 | 100,0 % | 100,0 % | 0 / 2 |  | mineur |
| `MET_KitV_House_B` | kit_village | solide | 7 | 100,0 % | 100,0 % | 0 / 2 |  | mineur |
| `MET_KitV_House_C` | kit_village | solide | 14 | 99,5 % | 88,6 % | 2 / 3 |  | à corriger |
| `MET_KitV_Lamp_Street` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Lamp_Wall` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Parasol` | kit_village | solide | 1 | 52,3 % | — | 1 / 1 |  | à corriger |
| `MET_KitV_Plaid` | kit_village | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Plinth_4` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Plinth_8` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Plinth_Corner` | kit_village | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Plinth_Look1_8` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Plinth_Look1_Corner` | kit_village | petit objet | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Post_Timber` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Railing_4` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Railing_8` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_LeanTo_8` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_Look1_S24_End` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_Look1_S24_Mid8` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S16_End` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S16_Hip` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S16_Mid4` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S16_Mid8` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S24_End` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S24_Mid4` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Roof_S24_Mid8` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Shutters_A` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Sign_Board` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Sign_Hanging` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Sign_Lit` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Stairs_Wood` | kit_village | solide | 1 | 88,8 % | 55,4 % | 2 / 1 |  | à corriger |
| `MET_KitV_Steps_Stone` | kit_village | petit objet | 3 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Stilt_10` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Storey_W20` | kit_village | solide | 3 | 98,5 % | 95,9 % | 4 / 2 |  | à corriger |
| `MET_KitV_Storey_W24` | kit_village | solide | 3 | 98,1 % | 90,5 % | 4 / 2 |  | à corriger |
| `MET_KitV_Table_Terrace` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Veranda_Panel_4` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Veranda_Post` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Veranda_Roof_4` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Look1_Door` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Look1_Plain4` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Look1_Plain8` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Look1_Window` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Plaster_Door` | kit_village | solide | 3 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Wall_Plaster_Plain4` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Plaster_Plain8` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Wall_Plaster_Shop` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Plaster_Window` | kit_village | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_KitV_Wall_Stone_Door` | kit_village | solide | 3 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Stone_Plain4` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Stone_Plain8` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Stone_Window` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Wood_Door` | kit_village | solide | 3 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Wood_Plain4` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Wood_Plain8` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Wood_Shop` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Wall_Wood_Window` | kit_village | solide | 1 | 100,0 % | — | 0 / 0 |  | ok |
| `MET_KitV_Window_A` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Window_Shop` | kit_village | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitV_Woodpile_4` | kit_village | petit objet | 1 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Chandelier_Crystal` | lac_gele | pièce montée | 0 | — | — | 0 / 0 |  | ok |
| `MET_KitIn_Fireplace_Hanging` | lac_gele | solide | 1 | 38,2 % | 100,0 % | 1 / 1 |  | à corriger |
| `MET_KitIn_Oars_Net` | lac_gele | solide | 0 | 0,0 % | 0,0 % | 2 / 0 |  | erreur |
| `MET_LakeChalet_01_Stilts` | lac_gele | solide | 9 | 85,0 % | 21,8 % | 35 / 0 |  | à corriger |
| `MET_LakeChalet_02_Walls` | lac_gele | solide | 17 | 91,2 % | — | 10 / 9 |  | à corriger |
| `MET_LakeChalet_03_Roof` | lac_gele | solide | 3 | 100,0 % | — | 0 / 3 |  | mineur |
| `MET_LakeChalet_04_Pontoon` | lac_gele | solide | 19 | 80,1 % | 97,1 % | 4 / 1 |  | à corriger |
| `MET_LakeChalet_05_FishingHuts` | lac_gele | solide | 4 | 88,0 % | 49,1 % | 3 / 0 |  | à corriger |
| `MET_LakeChalet_06_Salon` | lac_gele | solide | 10 | 61,8 % | — | 1 / 2 |  | à corriger |
| `MET_LakeChalet_Style_GlassHouse` | lac_gele | solide | 2 | 100,0 % | — | 0 / 2 |  | mineur |
| `MET_LakeChalet_Style_Manor` | lac_gele | solide | 5 | 90,2 % | 72,9 % | 3 / 6 |  | à corriger |
| `MET_Pad_Ornate_Small` | pad_ornate | solide | 5 | 92,9 % | 50,2 % | 1 / 0 | oui | à corriger |
| `MET_Pad_Ornate_Work` | pad_ornate | solide | 5 | 89,3 % | 82,9 % | 0 / 0 | oui | ok |
| `MET_Chalet_TrailPost` | refuge_foret | solide | 2 | 82,3 % | 75,7 % | 1 / 0 |  | à corriger |
| `MET_Refuge_01_Foundation` | refuge_foret | solide | 7 | 100,0 % | 60,0 % | 5 / 0 |  | à corriger |
| `MET_Refuge_02_LogWalls` | refuge_foret | solide | 12 | 92,4 % | 97,4 % | 9 / 10 |  | à corriger |
| `MET_Refuge_03_Roof` | refuge_foret | solide | 3 | — | — | 0 / 7 |  | mineur |
| `MET_Refuge_04_CommonRoom` | refuge_foret | solide | 6 | 99,9 % | 100,0 % | 0 / 3 |  | mineur |
| `MET_Refuge_05_SnowshoeRelay` | refuge_foret | solide | 7 | 69,8 % | 91,7 % | 5 / 0 |  | à corriger |
| `MET_Refuge_06_Kennel` | refuge_foret | solide | 13 | 98,4 % | 93,5 % | 5 / 0 |  | à corriger |
| `MET_Refuge_LogPile` | refuge_foret | solide | 1 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Refuge_Style_GrandLodge` | refuge_foret | solide | 13 | — | — | 0 / 7 |  | mineur |
| `MET_Refuge_Style_Trapper` | refuge_foret | solide | 4 | 79,2 % | 100,0 % | 2 / 7 |  | à corriger |
| `MET_Building_Rental_L1_V3` | rental_l1_v3 | solide | 0 | — | — | 0 / 0 | oui | à corriger |
| `MET_Building_Rental_L2_V2` | rental_l2_v2 | solide | 0 | — | — | 0 / 0 | oui | à corriger |
| `MET_Skis_Emile` | skis_emile | exempté | 0 | — | — | 0 / 0 | oui | ok |
| `MET_Skis_Emile_Pole` | skis_emile | exempté | 0 | — | — | 0 / 0 | oui | ok |
| `MET_Animal_SledDog_Lying` | sled_dogs | exempté | 1 | — | — | 0 / 0 |  | ok |
| `MET_Animal_SledDog_Sitting` | sled_dogs | exempté | 1 | — | — | 0 / 0 |  | ok |
| `MET_Animal_SledDog_Standing` | sled_dogs | exempté | 1 | — | — | 0 / 0 |  | ok |
| `MET_Building_Cafe_L2_Trim` | station_embellir_station | habillage | 2 | 27,2 % | 0,0 % | 6 / 2 |  | à corriger |
| `MET_Building_Counter_Trim` | station_embellir_station | habillage | 0 | 0,0 % | 0,0 % | 3 / 0 |  | à corriger |
| `MET_SummitChalet_01_Foundation` | summit_chalet | solide | 11 | 100,0 % | 94,1 % | 2 / 0 | oui | à corriger |
| `MET_SummitChalet_02_Frame` | summit_chalet | solide | 12 | 100,0 % | 100,0 % | 0 / 3 | oui | mineur |
| `MET_SummitChalet_03_Ground` | summit_chalet | solide | 10 | 98,8 % | 96,5 % | 0 / 2 | oui | mineur |
| `MET_Tree_Beacon` | tree_lot1 | petit objet | 0 | — | — | 0 / 0 | oui | ok |
| `MET_Tree_Coach` | tree_lot1 | solide | 1 | 100,0 % | 100,0 % | 0 / 1 | oui | mineur |
| `MET_Tree_CounterBell` | tree_lot1 | solide | 1 | 73,9 % | 30,2 % | 1 / 0 | oui | à corriger |
| `MET_Tree_DishBoard` | tree_lot1 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_EmileBus` | tree_lot1 | solide | 1 | 100,0 % | 100,0 % | 0 / 2 | oui | mineur |
| `MET_Tree_Minibus` | tree_lot1 | solide | 1 | 100,0 % | 100,0 % | 0 / 1 | oui | mineur |
| `MET_Tree_MulledCauldron` | tree_lot1 | solide | 4 | 83,7 % | 81,2 % | 1 / 0 | oui | à corriger |
| `MET_Tree_PisteLamp` | tree_lot1 | solide | 1 | 100,0 % | — | 0 / 0 | oui | ok |
| `MET_Tree_RushLever` | tree_lot1 | solide | 1 | 94,1 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_ShuttleBus` | tree_lot1 | solide | 1 | 100,0 % | 100,0 % | 0 / 1 | oui | mineur |
| `MET_Tree_SnowCannon` | tree_lot1 | solide | 2 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_TicketKiosks` | tree_lot1 | solide | 2 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_TouristKiosk` | tree_lot1 | solide | 3 | 99,7 % | 82,9 % | 0 / 1 | oui | mineur |
| `MET_Tree_ViewTable` | tree_lot1 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_CashRegister` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_CocoaTable` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_ControlDesk` | tree_lot2 | solide | 1 | 85,7 % | 35,0 % | 2 / 0 | oui | à corriger |
| `MET_Tree_CrepeStand` | tree_lot2 | solide | 2 | 97,1 % | 12,6 % | 1 / 0 | oui | à corriger |
| `MET_Tree_DeliveryTruck` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_EmileNotebook` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_EmilePlans` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_EngineHeater` | tree_lot2 | solide | 2 | 89,3 % | 64,6 % | 1 / 0 | oui | à corriger |
| `MET_Tree_GroomTracks` | tree_lot2 | petit objet | 0 | — | — | 0 / 0 | oui | ok |
| `MET_Tree_GroomerWinch` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_HelmetShelf` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_LiftMotor` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_Lockers` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_Loudspeaker` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_Moguls` | tree_lot2 | petit objet | 1 | — | — | 0 / 0 | oui | ok |
| `MET_Tree_OilDrum` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_PackedSnow` | tree_lot2 | petit objet | 0 | — | — | 0 / 0 | oui | ok |
| `MET_Tree_PaintedPoles` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_PartsCrates` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_PassDisplay` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_PhotoTripod` | tree_lot2 | solide | 1 | 95,5 % | 69,0 % | 0 / 0 | oui | ok |
| `MET_Tree_QueueShelter` | tree_lot2 | solide | 5 | 100,0 % | — | 0 / 2 | oui | mineur |
| `MET_Tree_RedCushions` | tree_lot2 | solide | 1 | 100,0 % | — | 0 / 0 | oui | ok |
| `MET_Tree_ServicePlatform` | tree_lot2 | solide | 4 | 97,0 % | 55,2 % | 1 / 0 | oui | à corriger |
| `MET_Tree_StampDesk` | tree_lot2 | solide | 1 | 100,0 % | 100,0 % | 0 / 0 | oui | ok |
| `MET_Tree_StoveChimney` | tree_lot2 | solide | 2 | 100,0 % | 61,5 % | 0 / 0 | oui | ok |
| `MET_Tree_TeaThermos` | tree_lot2 | solide | 1 | 69,5 % | 0,0 % | 1 / 0 | oui | à corriger |
| `MET_Tree_WaiterTray` | tree_lot2 | petit objet | 0 | — | — | 0 / 0 | oui | ok |
| `MET_Village_TunnelPortal_A` | tunnel_portal | solide | 11 | 100,0 % | 74,0 % | 2 / 6 | oui | à corriger |
| `MET_AltBar_1` | v1_altbar | solide | 11 | 92,9 % | 95,6 % | 5 / 0 | oui | à corriger |
| `MET_AltBar_2` | v1_altbar | solide | 8 | 99,4 % | 91,6 % | 2 / 4 | oui | à corriger |
| `MET_School_Carpet_A` | v1_beginner | solide | 12 | 87,9 % | 52,2 % | 4 / 1 | oui | à corriger |
| `MET_School_Ground_A` | v1_beginner | solide | 25 | 56,1 % | 91,5 % | 15 / 1 | oui | à corriger |
| `MET_Hotel_Annex_1` | v1_hotel_l2 | solide | 7 | 100,0 % | 89,1 % | 0 / 6 | oui | mineur |
| `MET_Hotel_Annex_2` | v1_hotel_l2 | solide | 10 | 98,7 % | 90,3 % | 2 / 0 | oui | à corriger |
| `MET_Hotel_1` | v1_hotel | solide | 5 | 100,0 % | 89,9 % | 1 / 5 | oui | à corriger |
| `MET_Hotel_2` | v1_hotel | solide | 4 | — | — | 0 / 2 | oui | mineur |
| `MET_Hotel_3` | v1_hotel | solide | 16 | 87,6 % | 61,0 % | 3 / 9 | oui | à corriger |
| `MET_School_Annex_1` | v1_school_l2 | solide | 28 | 92,7 % | 97,5 % | 2 / 0 | oui | à corriger |
| `MET_School_Annex_2` | v1_school_l2 | solide | 6 | 100,0 % | 100,0 % | 0 / 1 | oui | mineur |
| `MET_School_Building_1` | v1_school | solide | 9 | 97,1 % | 90,0 % | 3 / 0 | oui | à corriger |
| `MET_School_Building_2` | v1_school | solide | 9 | 100,0 % | 100,0 % | 0 / 2 | oui | mineur |
| `MET_School_Building_3` | v1_school | solide | 8 | 97,6 % | 50,9 % | 0 / 4 | oui | mineur |
| `MET_Treehouse_1` | v1_treehouse | solide | 11 | 95,6 % | 100,0 % | 1 / 8 | oui | à corriger |
| `MET_Treehouse_2` | v1_treehouse | solide | 18 | — | — | 0 / 2 | oui | mineur |
| `MET_Village_Bandstand` | village_bandstand | solide | 21 | 97,5 % | 36,1 % | 2 / 2 |  | à corriger |
| `MET_Village_Cafe` | village_cafe | solide | 11 | 94,0 % | 89,6 % | 5 / 2 | oui | à corriger |
| `MET_Village_Cafe_Trim` | village_embellir | habillage | 0 | — | — | 0 / 0 |  | ok |
| `MET_Village_Resto_Trim` | village_embellir | habillage | 0 | — | — | 0 / 0 |  | ok |
| `MET_Village_Fountain` | village_fountain | solide | 8 | 85,5 % | 100,0 % | 2 / 0 |  | à corriger |
| `MET_Village_Gate` | village_gate | solide | 4 | 97,7 % | 86,8 % | 0 / 2 |  | mineur |
| `MET_Village_HouseSleeping` | village_house_sleeping | solide | 2 | 99,4 % | 62,4 % | 4 / 2 |  | à corriger |
| `MET_Village_IceBar` | village_igloo | solide | 11 | 99,0 % | 71,0 % | 1 / 0 |  | à corriger |
| `MET_Village_Igloo` | village_igloo | solide | 5 | 100,0 % | 100,0 % | 0 / 0 |  | ok |
| `MET_Village_Inn_1` | village_inn | solide | 4 | 99,8 % | 93,1 % | 1 / 0 |  | à corriger |
| `MET_Village_Inn_2` | village_inn | solide | 3 | — | — | 0 / 1 |  | mineur |
| `MET_Village_Inn_3` | village_inn | solide | 4 | 94,9 % | 59,4 % | 0 / 6 |  | mineur |
| `MET_Village_Lodge` | village_lodge | solide | 5 | 99,1 % | 71,8 % | 4 / 2 |  | à corriger |
| `MET_Village_Rescue_2` | village_rescue_levels | solide | 7 | 98,5 % | 28,4 % | 3 / 2 |  | à corriger |
| `MET_Village_Rescue_3` | village_rescue_levels | solide | 9 | 99,5 % | 58,2 % | 2 / 2 |  | à corriger |
| `MET_Village_Rescue` | village_rescue | solide | 6 | 97,7 % | 79,5 % | 2 / 2 |  | à corriger |
| `MET_Village_Resto_1` | village_resto | solide | 5 | 99,2 % | 85,2 % | 3 / 2 | oui | à corriger |
| `MET_Village_Resto_2` | village_resto | solide | 14 | 95,0 % | 88,4 % | 4 / 2 |  | à corriger |
| `MET_Village_Rink_1` | village_rink | solide | 12 | 95,8 % | 11,7 % | 12 / 0 |  | à corriger |
| `MET_Village_Rink_2` | village_rink | solide | 8 | 98,4 % | 89,9 % | 2 / 4 |  | à corriger |
| `MET_Village_Shop` | village_shop | solide | 2 | 99,9 % | 83,5 % | 0 / 2 | oui | mineur |
| `MET_Village_ShopVitrine_Cheese` | village_shop | solide | 1 | 36,7 % | 12,0 % | 3 / 1 |  | à corriger |
| `MET_Village_ShopVitrine_Ski` | village_shop | solide | 1 | 27,2 % | 12,1 % | 3 / 1 |  | à corriger |
| `MET_Village_ShopVitrine_Souvenirs` | village_shop | solide | 2 | 43,0 % | 12,3 % | 3 / 1 |  | à corriger |
| `MET_Village_Station_1` | village_station_1 | solide | 20 | 97,9 % | 99,1 % | 2 / 2 |  | à corriger |
| `MET_Village_Station_2` | village_station_2_3 | solide | 6 | 99,3 % | 85,9 % | 2 / 3 |  | à corriger |
| `MET_Village_Station_3` | village_station_2_3 | solide | 5 | 100,0 % | — | 0 / 3 |  | mineur |
| `MET_Village_StreetLamp` | village_streetlamp | petit objet | 2 | — | — | 0 / 0 |  | ok |
| `MET_Village_Train_Car` | village_train | solide | 0 | — | — | 0 / 0 | oui | à corriger |
| `MET_Village_Train_Loco` | village_train | solide | 0 | — | — | 0 / 0 | oui | à corriger |
| `MET_Village_Tree` | village_tree | solide | 3 | 81,8 % | 43,3 % | 3 / 2 |  | à corriger |

## 5. Propositions pour le pipeline (à valider par le Studio Director)

1. Lancer `audit_collisions.py --only <motif>` à la fin de chaque `run_pipeline` et écrire la couverture des murs dans la fiche : un lot ne passe plus « ok » si un mur ou une rampe de plus de 2 studs² n'est pas couvert.
2. Les anciens scripts sans table `SPECS` (collisions par maillage : dameuse, garage, location v3 et v2) passent aux Parts `Colliders` quand ils sont refaits : une MeshPart qui collisionne coûte plus cher (PS5) et suit mal les formes concaves.
3. Toits : collisions seulement là où le joueur peut monter (terrasses, toits plats accessibles) ; sinon rien, pour rester léger.
4. Vérification finale en jeu (QA) : marcher le long de chaque façade, monter chaque escalier et rampe, sauter sur les rebords ; activer `Workspace.Colliders` visibles dans MET_Sandbox pour la capture.

## Limites

- Mesure géométrique, pas un test de jeu : une ouverture voulue (porte ouverte, passage sous un auvent) peut sortir comme « trou » ; une Part qui couvre l'objet peut quand même bloquer un passage voulu. Chaque correction est à relire.
- Le statut « importé » n'est pas vérifiable sans Studio : rien ici ne dit qu'un modèle est en jeu.
- Les modèles sans `*_parts.json` ni FBX au nom du modèle n'ont pas de mesure de couverture (marqués « FBX introuvable »).
