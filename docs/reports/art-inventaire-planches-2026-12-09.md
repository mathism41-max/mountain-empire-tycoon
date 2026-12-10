# Inventaire des planches de référence et ordre de modélisation — 2026-12-09

Agent : art-blender-artist (agent Art permanent, DEC-088). Sources relues : `assets/references/objets/` (162 fichiers : 156 images, `README.md`, 2 prompts, 4 vues du chalet), `assets/models/` (FBX par dossier), `assets/models/CATALOGUE.md`, fiches `docs/reports/import-*.md`, `docs/ART_BIBLE.md` §25 à §37, `docs/PLAN_ULTRA.md` §2 et §3, `docs/design/VILLAGE_NIVEAUX.md` §5 (validé, DEC-087), `assets/thirdparty/LICENSES.md`.

Statut de chaque planche : **faite** (un modèle du dépôt reprend l'essentiel de la planche), **partielle** (une partie seulement, ou un modèle plus ancien que la planche, ou un écart connu), **à faire** (rien dans le dépôt), **hors modélisation** (personnages habillés avec le catalogue Roblox, DEC-073 et DEC-079 ; scènes d'ambiance ; interface ; storyboard). « Fait » veut dire *généré et exporté* : l'état d'import dans Studio est donné par chaque fiche.

## 1. Inventaire

### Véhicules, remontées, pistes

| Planche | Objet | Statut | Ce qui existe (modèle) | Ce qui manque |
|---|---|---|---|---|
| 01 | Dameuse | faite | `MET_Vehicle_Groomer_A` (7 662 tri.), kit de 8 pièces + bandes damées (`groomer_kit/`) | — |
| 02 | Motoneige de service | à faire | — | motoneige + traîneau (§26 lot B) |
| 03 | Quad de service | à faire | — | quad |
| 04 | Gare de téléski | partielle | `MET_Lift_StationBottom_A` / `_Top_A` (P1, antérieurs à la planche) | reprise fidèle à la planche (cabine du perchman, enrouleurs) |
| 05 | Pylône de télésiège | faite | lot H : `MET_KitChair_Pylon_A` (+ `_Look2`, `_Look1`), 2 balanciers de 4 galets (générés, non importés) | — |
| 06 | Siège de télésiège 4 places | faite | lot H : `MET_KitChair_Seat_A` (+ `_Look2`, `_Look1`), garde-corps `Bar` relevable, pince `Grip` (générés, non importés) | — |
| 07 | Cabine de télécabine 8 places | à faire | — | cabine, suspente, pince |
| 08 | Gare de télécabine | à faire | — | gare (après l'alpha) |
| 20 | Panneaux et balises de piste | faite | `MET_Sign_Piste_*`, `MET_Sign_Marker_A`, `MET_Sign_Pennant_A`, `MET_Sign_Directions_A` | — |
| 21 | Portique de départ de piste | faite | `MET_Sign_StartGate_A` (P4) | — (version 3 paliers : planche 115) |
| 22 | Filets et matelas | faite | `MET_Decor_SafetyNet_A`, `MET_Lift_PylonPad_A`, filet à neige, ganivelle | — |
| 23 | Modules de snowpark | à faire | — | kicker, box, rail, table (§26 lot B) |
| 27 | Gare de départ de télésiège | faite | lot H : `MET_KitChair_StationBottom_A` (+ `_Look2`, `_Look1`), poulie, portillons `Gates`, cabine `Cabin` ; gare amont `MET_KitChair_StationTop_A` (+ 2 paliers) (générés, non importés) | — |
| 28 | Gare d'arrivée au sommet | partielle | table d'orientation `MET_Tree_ViewTable`, station météo P4 | gare, éperon, terrasse, longue-vue |
| 29 | Téléphérique (cabine 40 places) | à faire | — | cabine, chariot, pylône en treillis |
| 37 | Canon à neige | faite | `MET_Equip_SnowCannon_A` (P2), canon bois `MET_Tree_SnowCannon` | — |
| 38 | Plan et état des pistes | à faire | — | panneau-plan (carte en SurfaceGui) |
| 52 | Vieux télésiège d'Émile (3 morceaux) | faite | siège `MET_Lift_ChairSeat_A`, moteur révisé `MET_Tree_LiftMotor` ; lot J : `MET_Story_Pulley_Bent`, `MET_Story_Motor_Rusty` (générés, non importés) | — |
| 66 | Téléski 3 paliers | partielle | gares P1 (≈ palier 2-3) ; palier 1 : gares `MET_Lift_Station*_A_Look1` (49c9627), pylône `MET_Lift_Pylon_A_Look1` et perche `MET_Lift_TBarHanger_A_Look1` (2026-12-10) | palier 3 fidèle |
| 66b, 114 | Tapis roulant 3 paliers | faite | `MET_School_Carpet_A` (≈ palier 2), `_Look1` et `_Look3` (2026-12-10, non importés) | — |
| 67 | Télésiège 3 paliers | faite | lot H : gares, pylônes et sièges des 3 paliers `MET_KitChair_*` (générés, non importés) | contrat du greybox à ajuster par le Lead (écart des câbles 10, câble des gares à 9,7) |
| 67b (+ v2, v3, v4), 112 | Télécabine 3 paliers | à faire | — | après l'alpha ; 112 = modèle de référence du palier 1 (DEC-077) |
| 72 | Dameuse et motoneige 3 paliers | partielle | dameuse réaliste (décision : réaliste dès le départ) | motoneige des 3 paliers |
| 111 | Canon à neige 3 paliers | faite | P2 (≈ palier 3), bois `MET_Tree_SnowCannon` (≈ palier 2), `MET_Equip_SnowCannon_A_Look1` (palier 1, 2026-12-10, non importé) | — |
| 113 | Téléphérique 3 paliers | à faire | — | après l'alpha |
| 115 | Portique de départ 3 paliers + file (DEC-078) | faite | `MET_KitSlope_StartGate_A` (+ `_Look2`, `_Look1`), bornes `MET_KitSlope_Turnstile_A*`, `QueuePost_Red`, `QueueRope_8/4` → lot D **fait** (généré, non importé) | — |
| 133, 133_v2 | Pistes plus belles | faite | jalons, fanions, filets, panneaux ; lot D **fait** : `BannerArch_A`, `BannerPole_A`, `SlalomGate_A`, `Floodlight_A` | pont de bois sur torrent (avec la planche 82) |
| 95 | Motoneiges de la poursuite | à faire | — | motoneige rouge (sans losange) et grise de Darmont |

### Bâtiments de la station et services

| Planche | Objet | Statut | Ce qui existe | Ce qui manque |
|---|---|---|---|---|
| 09, chalet_01 à 04 | Location de skis | faite | `MET_Building_Rental_L1_V2` / `_V3`, `_L2_V2` | — |
| 31, 64b, 64c, 104 | Location 3 niveaux / 3 paliers | partielle | location niv. 1 à 3 (réaliste) ; palier 1 blocs `MET_Building_Rental_L1_Look1` (2026-12-10, non importé) | **râtelier de skis des 3 paliers (104, zone détails)** → lot A |
| 10, 68 | Restaurant d'altitude (3 paliers) | partielle | bar d'altitude `MET_AltBar_1/2`, restaurant du village | restaurant d'altitude à 3 paliers |
| 11 | Hôtel lodge de luxe | partielle | terrasse reprise dans `MET_Hotel_3` | lodge de luxe |
| 12, 70 | Poste de secours (3 paliers) | faite | `MET_Village_Rescue`, `_2`, `_3`, `MET_Building_PatrolHut_A` | — |
| 13, 69, 69b | École de ski | faite | `MET_School_Building_1/2/3`, annexes | — |
| 14, 14b | Cabane secrète | partielle | usure et échelle reprises dans `MET_Treehouse_1/2` | la cabane secrète elle-même |
| 15 | Tour d'observation | faite | `MET_Landmark_Watchtower_A` | — |
| 16, 83 | Musée / gare historique d'Émile | à faire | `MET_Heritage_OldStation` (ruines) | gare abandonnée puis rénovée en musée |
| 32, 64 | Guichet des forfaits (3 paliers) | partielle | `MET_Building_TicketBooth_A`, `MET_Building_Counter_Trim`, bornes `MET_Tree_TicketKiosks` | guichet ouvert fidèle à 32 / 64 palier 3 |
| 33, 105 | Bar d'après-ski (3 paliers) | partielle | `MET_AltBar_1/2` | palier 3 (tabourets, braseros, guirlandes) |
| 34, 108 | Spa et bains nordiques | partielle | bains nordiques de `MET_Hotel_Annex_2` | sauna tonneau, spa 3 paliers |
| 35 | Patinoire | faite | `MET_Village_Rink_1/2`, patineurs | — |
| 36, 110 | Départ de luge (3 paliers) | partielle | `MET_Bld_SledRun_A` + `_Look2` | cabane de départ, luges en bois du palier 3 |
| 39 | Hélicoptère de secours | à faire | — | après l'alpha |
| 40 | Village d'igloos | faite | `MET_Village_Igloo`, `MET_Village_IceBar` | — |
| 41 | Chiens de traîneau | à faire | — | après l'alpha |
| 42 | Podium de compétition | faite | `MET_Sign_FinishArch_A`, `MET_KitSlope_BannerArch_A` ; lot K : `MET_KitReward_Podium_A`, `Trophy_Gold` / `_Silver` / `_Bronze`, `TrophyTable_A`, `Timer_A`, `Barrier_8` (générés, non importés) | — |
| 49 | Jardin des neiges | partielle | jardin de `MET_School_Annex_1` | arches et tapis dédiés |
| 65, 65b | Garage d'Émile / atelier de réparation | partielle | garage v2 et v3 | atelier de réparation (65b) |
| 71, 45 | Hôtel (3 paliers) / hôtel standard | faite | `MET_Hotel_1/2/3`, `MET_Village_Inn_1/2/3`, `MET_Village_Lodge` | — |
| 74, 75 | Grand chalet (final, étapes) | partielle | blocs 1 à 3, tas, échafaudage en FBX | blocs 4 à 9 cités par `Config/Summit.luau` **sans FBX dans le dépôt** (à vérifier avec le Studio Director) |
| 87 | Station rivale Darmont | à faire | — | décor d'horizon (ch. 6, DEC-066) |
| 88 | Caverne de glace du sommet | à faire | — | secret du sommet (MàJ 4) |
| 26 | Cabine photo en forme de télécabine | à faire | point photo `MET_Bld_PhotoSpot_A` | la cabine photo |
| 93 | Point photo | faite | `MET_Bld_PhotoSpot_A` + `_Look2`, chambre photo `MET_Tree_PhotoTripod` | — |
| 25 | Parking (borne, barrière, guérite) | à faire | — | MàJ 3 |
| 116 | Plaque d'achat unique (DEC-079) | faite | `MET_Pad_Ornate_Small` / `_Work` → lot E **fait** (généré, non importé ni branché) | branchement par le Lead (`PadModels.PAD_ASSETS`) |
| 50 | Plaques d'achat, empreintes | faite | P5 (empreintes intouchables, DEC-079) | remplacée par 116 pour la plaque |

### Village (priorité du créateur, DEC-084 ; niveaux validés, DEC-087)

| Planche | Objet | Statut | Ce qui existe | Ce qui manque |
|---|---|---|---|---|
| 43 | Kit modulaire de façade | faite | kit village n° 1 (86 FBX, §35) | — |
| 77 | Place du village | partielle | café, kiosque, fontaine, lampadaire, sapin, boutique ; chalets à boutiques A et B du kit (lot G) | grands pignons à fermes apparentes de la planche |
| 46, 107 | Boutique de souvenirs (3 paliers) | partielle | `MET_Village_Shop` + vitrine souvenirs | **présentoir extérieur des 3 paliers, tourniquet à cartes postales** → lot A **fait** (généré, non importé) |
| 47, 106 | Kiosque à crêpes (3 paliers) | partielle | comptoir à crêpes `MET_Tree_CrepeStand` (palier 2-3) | kiosque complet, fanions de la station (DEC-050) |
| 78 | Boulangerie du col | partielle | murs, vitrine, auvent rayé, banc, enseigne du kit n° 1 | **étagère de vitrine garnie de pains, enseigne potence ouvragée** → lot A **fait** (généré, non importé) |
| 79 | Fromagerie des alpages | partielle | vitrine fromages `MET_Village_ShopVitrine_Cheese`, boîtes à fromage, tonneau | **étagère aux meules, rangée de cloches, étal devant la porte, enseigne à meule** → lot A **fait** ; cave d'affinage → lot C **fait** (générés, non importés) |
| 80 | Mairie du village | faite | `MET_KitTown_TownHall` + pièces `Belfry`, `Clock_Face`, `Perron_8`, `Notice_Board`, `Flag_Wall`, `Door_Double` (lot G, non importés) | balcon plus large et fenêtres groupées de la planche (grille de 8 du kit) |
| 81, 81_v2 | Maisons d'habitants | faite | maisons A, B, C du kit ; `MET_KitTown_House_D`, `_House_E` (lot G) ; boîte aux lettres et bûcher ouvert (lot F) ; non importés | — |
| 82 | Pont de pierre et torrent gelé | faite | `MET_KitStreet_Bridge_Stone`, `_Torrent_16` (lot F, non importés) | — |
| 17 | Lampadaires (3 modèles) | faite | `MET_KitStreet_Lamp_Classic`, `_Double`, `_Alpine`, `_Low` (lot F, non importés) | — |
| 18 | Banc, poubelle, bac à fleurs | faite | `MET_KitStreet_Planter_Long`, `_Planter_Square`, `_Bench_Cast`, `_Bin_Wood` (lot F, non importés) | — |
| 51 | Kit de chemins, clôtures, escaliers | faite | kit n° 1 + `MET_KitStreet_Path_*`, `_Curb_Snow_8`, `_Wall_Stone_8`, `_Steps_Stone_5` (lot F, non importés) | — |
| 53 | Arche d'entrée de la station | partielle | `MET_Landmark_WelcomeArch_A`, `MET_Village_Gate` | piliers de pierre à lanternes fidèles à la planche |
| 48 | Gare du village, petit train | faite | `MET_Village_Station_1/2/3`, train | — |
| 55 | Kit de mobilier de chalet | faite | lot B (salon, salle) et lot C (chambre, décor) | — (générés, non importés) |
| 76 | Intérieur du grand chalet | faite | lustre, cheminée (lot B) ; mezzanine à balustres découpés `MET_KitIn_Mezzanine_8`, `Railing_Carved_8` (lot C) | grande baie vitrée (avec le kit village) |
| 134, 134_v2 | Kit d'éclairage jour / nuit | faite | lanternes, guirlandes, braseros, lampadaires ; lot D **fait** : `Torch_A`, `Floodlight_A`, `LampBanner_A` | — |
| 24, 127 | Décors de fête d'hiver / Noël | partielle | bonhomme de neige, grand sapin, guirlandes | arche lumineuse, cadeaux, couronnes (Kenney Holiday Kit : en réserve) |

### Nature et décor

| Planche | Objet | Statut | Ce qui existe | Ce qui manque |
|---|---|---|---|---|
| 19 | Sapins 3, 6, 10 m | faite | `MET_Tree_Fir_S/M/L`, sapins enneigés | — |
| 135 | Forêt de sapins | faite | sapins, souches, rochers ; lot I : `MET_KitForest_Log_Fallen`, `Bush_S/M/L`, `Stump_Split` (générés, non importés) | — |
| 54 | Kit de rochers et falaises | faite | 5 rochers, 2 falaises (P3) ; lot I au style de la planche : 9 rochers `MET_KitForest_Rock_*`, amas, 2 falaises droites, 2 d'angle, éperon (générés, non importés) | falaises encore assez massives : à juger en Studio avec la matière Rock |
| 136, 137b, 131c, 131d | Panorama, cascade gelée, sommets, Vallée Blanche | hors modélisation (repères de carte) | silhouette du massif, sommets lointains | cascade gelée (décor de la MàJ 3) |

### Histoire

| Planche | Objet | Statut | Ce qui existe | Ce qui manque |
|---|---|---|---|---|
| 30 | Ruines de la station d'Émile | faite | `MET_Heritage_OldStation` | — |
| 84 | Vieille cabine verte de 1960 | faite | lot J : `MET_Story_OldCabin_1` (vitres cachables pour les vestiges ; générée, non importée) | rivets et rouille (couleurs unies) |
| 85 | Objets de l'histoire | faite | carnet `MET_Tree_EmileNotebook`, plans `MET_Tree_EmilePlans` ; lot J : `MET_Story_Envelope`, `_Letter`, `_Journal`, `_Map`, `_Photo`, `_LanternBrass` + 3 images (générés, non importés) | portrait détaillé de la photo (silhouettes seulement) |
| 86 | Lueur bleue au sommet | partielle | lot J : support `MET_Story_GlowBeacon` + image du halo `MET_FX_GlowHalo.png` | effet (BillboardGui, lumière, pulsation) : code du Lead |
| 91 | 3 coffres (bois, fer, doré) | faite | lot K : `MET_KitReward_Chest_Pine`, `_Alpine`, `_Summit` (planche) et `_Glow` (coffre de l'aurore, sans planche), ouverture animable (générés, non importés) | — ; **correction** : les 3 coffres de la planche ne sont pas des raretés. Le jeu a **4 genres de coffres** (Pine, Alpine, Summit, Glow = « coffre de l'aurore ») et **7 raretés** (DEC-091 : Commun, Rare, Épique, Légendaire, Mythique, Divin, Limited ; plus de rareté « Aurore »). La rareté tirée se voit à la couleur du lit lumineux du coffre et au cadre de la carte (Art Bible §47), pas par une variante de coffre |
| 89 | Storyboard | hors modélisation | — | — |

### Personnages (hors modélisation sauf personnages de l'histoire)

| Planche | Statut | Note |
|---|---|---|
| 44, 61, 117, 118, 119, 120, 121, 122, 123, 124b, 125b, 126b, 127b, 128b, 129b, 130b, 59, 60, 73 | hors modélisation | PNJ = avatars R15 habillés avec le catalogue Roblox (DEC-073, DEC-079) ; couvre-chefs P5 et figurants P9 déjà faits |
| 56 Émile, 57 Marcel, 58 Léa, 62 Darmont, 63 inspecteur | partielle (56, 58, 63), faite (57), à faire (62) | personnages de l'histoire au look unique (PLAN_ULTRA point 8) ; Léa : écart connu (gilet rouge de la planche contre doudoune P9) |

### Ambiances, interface (hors modélisation)
124, 125, 126, 128, 129, 130, 131, 131b, 132 (v1 à v3), 92, 94, 101, 90, 90_v1 : scènes de référence pour l'éclairage, les événements, les pannes et l'interface. Les petits objets visibles dans ces scènes (pannes : canon bouché, lampe du guichet ; fêtes : stands, scène, feu de camp) sont repris dans les lots de la §2 quand leur système est spécifié.

## 2. Ordre de priorité proposé

Règles appliquées : DEC-084 (kits réutilisables, **priorité au village**), DEC-087 (niveaux du café, du restaurant et des 3 boutiques validés : leurs pièces de kit d'abord), PLAN_ULTRA §3 (avant le lancement : objets des 10 premières minutes, du front de neige et des pistes ; le reste après), DEC-083 (ressources gratuites d'abord).

| Ordre | Lot | Planches | Pourquoi maintenant | Statut |
|---|---|---|---|---|
| 1 | **A. Kit étals et vitrines** (12 objets) | 104 (râtelier 3 paliers), 107 et 46 (présentoir 3 paliers, tourniquet), 79 (meules, cloches, étal, enseigne), 78 (pains, enseigne) | pièces manquantes de `VILLAGE_NIVEAUX` §5 (râtelier, étal, présentoir) pour les 3 boutiques niv. 2 (DEC-087) | **fait ce jour** : 12 objets, 10 391 triangles (200 à 1 772), FBX relus |
| 2 | **B. Kit intérieurs du chalet** (12 objets) | 55, 76 | intérieurs visibles des niveaux 3 (poêle, cheminée, table du chef, banquettes) ; réutilisables pour le grand chalet, la cabane, les refuges | **fait ce jour** : 12 objets, 5 830 triangles (116 à 928), FBX relus |
| 3 | C. Intérieurs, suite | 55 (lit, tables de nuit et lampes, armoire, skis, cadres, plante, peau de mouton, lanterne), 79 (cave d'affinage), 104 (établi de fartage), 76 (mezzanine à balustres découpés) | café niv. 3, sport niv. 3, fromages niv. 3 | **fait** : 17 objets, 7 764 triangles (44 à 1 208), FBX relus |
| 4 | D. Kit des pistes | 115 (portique 3 paliers, poteaux rouges et cordons), 133 (arche de départ vierge, banderoles, projecteurs de piste de nuit), 134 (torche, projecteur) | étape U3 (pistes rouges et noires), DEC-078 | **fait** : 15 objets, 6 340 triangles (80 à 1 552), FBX relus |
| 5 | E. Plaque d'achat unique | 116 | U3, toutes les plaques (DEC-079) | **fait** : 2 tailles, 1 440 triangles chacune, FBX relus |
| 6 | F. Rue du village | 17 (3 lampadaires), 18 (bac à fleurs), 51 (dalles, bordures, escalier de pierre), 82 (pont), 81 (boîte aux lettres, bûcher) | agrandir le village (DEC-084) | **fait** : 19 objets `MET_KitStreet_*`, 16 714 triangles (120 à 4 356), FBX relus |
| 7 | G. Bâtiments du village par le kit | 80 (mairie), 77 (chalets à boutiques), 81 (variantes de maisons) | assemblages du kit n° 1 + pièces nouvelles (clocheton, horloge vierge) | **fait** : 5 bâtiments (5 664 à 9 970 triangles) et 7 pièces nouvelles `MET_KitTown_*`, 43 388 triangles, FBX relus |
| 8 | H. Télésiège | 67, 27, 05, 06 | U3 : télésièges animés (sièges, pinces, poulies) | **fait** : 12 objets `MET_KitChair_*` (sièges, pylônes, gares aval et amont, 3 paliers chacun), 13 090 triangles (68 à 3 210), FBX relus |
| 9 | I. Forêt | 135 (tronc couché, buissons enneigés), 54 (rochers au style plat) | pistes plus belles (U3) | **fait** : 20 objets `MET_KitForest_*` (9 rochers, amas, 4 falaises, éperon, tronc, 3 buissons, souche), 4 935 triangles (76 à 948), FBX relus |
| 10 | J. Objets de l'histoire | 85, 84, 52 (poulie), 86 | U4 (histoire plus présente) | **fait** : 10 objets `MET_Story_*`, 7 215 triangles (24 à 2 432) + 4 images, FBX relus |
| 11 | K. Coffres, podium | 91, 42 | U5 (MàJ 1 et 2) ; avancé avant H à la demande du Studio Director | **fait** : 4 coffres et 7 objets de podium `MET_KitReward_*`, 12 005 triangles (148 à 2 774), FBX relus |
| après le lancement | L et suivants | 02, 03, 72, 95 (véhicules), 23 (snowpark), 25 (parking), 26, 29, 113, 67b, 08, 07 (téléphérique, télécabine), 39, 41, 16, 83, 87, 88, 24, 127 (fêtes), 105, 106, 108, 110 (paliers des commerces) | MàJ 3 à 7 | à faire |

## 3. Ressources gratuites (DEC-083)

- **Déjà téléchargées** (licence CC0 notée dans `assets/thirdparty/LICENSES.md`) : textures Poly Haven (enduit, planches de toit), 5 scans Poly Haven (tonneau, 2 caisses, seau, boîtes à fromage), Kenney Holiday Kit et Furniture Kit. Les fichiers bruts ne sont pas versionnés (`.gitignore`) : **ils ne sont pas présents dans ce worktree** ; `tools/blender/fetch_thirdparty_cc0.py` les retélécharge (à lancer par le Studio Director, téléchargement déjà validé par DEC-085).
- **Utilisées dans les lots A et B** : tonneau scanné `MET_Prop_Barrel_A` (réemploi conseillé à côté de l'étal, aucun nouveau maillage) ; textures Poly Haven déjà envoyées (`wood_plank_wall`, `rough_wood`, `rustic_stone_wall_02`) sur les pièces `_WoodDark`, `_WoodLight`, `_Stone`.
- **Kenney Furniture Kit** : non utilisé pour le lot B. Raisons : formes très simples (cubes chanfreinés, peu de détails) qui ne suivent pas la planche 55 (fauteuil club à accoudoirs roulés, canapé à plaid écossais, bibliothèque garnie), fichiers bruts absents de ce worktree. Il reste une base possible pour des intérieurs lointains.
- **Quaternius** : non disponible (parcours de paiement itch.io, `LICENSES.md`).
- **Proposition pour les lots suivants** (rien n'est téléchargé ; à faire valider par le créateur, tailles et licences à vérifier sur la page le jour du téléchargement) : Poly Haven, catégorie *Models* (mobilier, lanternes, ustensiles) pour le lot C et le lot J (objets de l'histoire), licence CC0 ; Kenney Holiday Kit (déjà téléchargé) pour les décors de Noël (planche 127), après recoloration et allègement.

## 4. Suivi

- 2026-12-09 : lots C, D, E faits (générés, exportés, FBX relus ; rien d'importé). Repère `StoreyBase` et toit « Roof » ajoutés à `MET_Village_Shop` et `MET_Village_Resto_1` (ré-import : `docs/reports/import-village-niveaux-reimport-2026-12-09.md`). Suivant : lot F (rue du village).
- 2026-12-09 : lots F (rue du village, 19 objets) et G (mairie, 2 chalets à boutiques, 2 maisons, 7 pièces nouvelles) faits (générés, exportés, FBX relus ; rien d'importé). Fiches : `docs/reports/import-kit-street-2026-12-09.md`, `docs/reports/import-kit-town-2026-12-09.md`. ~~À retenir pour le lot K : planche 91 (3 coffres) à décliner sur les 8 raretés, dont la 8e « Aurore » (DEC-090).~~ Note périmée, remplacée par DEC-091 (voir ligne suivante). Suivant : lot H (télésiège).
- 2026-12-09 : **correction (DEC-091)** : 7 raretés (Commun vert, Rare bleu, Épique violet, Légendaire or, Mythique rouge brillant, Divin arc-en-ciel doré, Limited noir caméléon brillant), plus de rareté « Aurore » ; « coffre de l'aurore » = nom du coffre le plus cher (id `Glow`). Lot K fait (4 coffres `Pine`, `Alpine`, `Summit`, `Glow` à ouverture animable, podium, trophées, chronomètre, barrière ; fiche `docs/reports/import-kit-reward-2026-12-09.md`) ; traitement visuel des 7 raretés proposé en Art Bible §47 ; proposition de catalogue des 54 objets de coffre et 4 Limited : `docs/reports/art-catalogue-cosmetiques-2026-12-09.md`.
- 2026-12-09 : skis d'Émile `MET_Skis_Emile` et bâton (demande du Lead ; base `PlayerSkis`), lot J fait (`docs/reports/import-kit-story-2026-12-09.md`), premiers objets Commun du catalogue (`docs/reports/import-catalog-commun-2026-12-09.md` : 5 modèles, 3 drapeaux, 4 particules, 3 dessus de skis). Suivant : objets Rare du catalogue, puis lots L et suivants.
- 2026-12-10 : paliers manquants de la V1 (`docs/reports/import-palier1-bois-2026-12-10.md`) : tapis roulant paliers 1 et 3, canon à neige palier 1, location palier 1 en blocs, pylône et perche du téléski palier 1 (générés, exportés, FBX relus ; rien d'importé).
