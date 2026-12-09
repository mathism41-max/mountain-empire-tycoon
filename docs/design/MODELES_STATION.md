# Modèles de station : choisir un plan, décorer ses emplacements (DEC-098)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (contrats, migration), ui-ux (menus, manette), art-blender-artist (plans, repères), narrative-designer (carnet de Steve) · Dernière mise à jour : 2026-12-09 (v1.2 : option A des quartiers intégrée à la courbe B et à `EconomyRenown`, règle du Lead au §8 ; noms de la narration ; points fixes de l'histoire au §2.3) · Statut : **validé par le créateur le 2026-12-09 12:58 UTC** (réponses aux 3 questions du §9 : oui, conseil suivi, oui ; voir DEC-098 dans Decisions). **§9 bis : validé (option A)**, réponse du créateur du 2026-12-09 13:34 UTC. Dans `src/`, seule la Config `EconomyRenown` (générée, `Enabled = false`) contient les quartiers ; aucun code.
Cadre : DEC-098 (modèles de station, réponses du créateur du 2026-12-09 12:30 UTC), D1, D2, D11, D13, DEC-030 (vestiges), DEC-043 (village, rythme constant), DEC-048 (« extrêmement simple et intuitif à la manette »), DEC-051 (construction encadrée), DEC-060 (grands bâtiments par étapes), DEC-065 (sauvegarde 24 Ko), DEC-087 (beauté), DEC-093 (courbe B), DEC-095 (chaque achat satisfaisant), DEC-097 (raretés, points 10 à 18).
Remplace en partie `CONSTRUCTION_ENCADREE.md` (DEC-051) : le choix d'un emplacement par bâtiment, le décor libre, « déplacer » et « démolir ». Les emplacements de bâtiment de la Config (`ValleyTemplate.Emplacements`, 24) et les sites A/B du village sont **réutilisés tels quels** : les modèles les combinent.
Contrôles : `py -3 -I -X utf8 tools/validation/economy_station_models_check.py [-v]` (**exécuté localement le 2026-12-09 : « TOUS LES CONTRÔLES PASSENT (29) »**) ; il lit la Config en lecture seule (prix et beauté des décors, emprises, emplacements, boutons du Réveil). Quartiers de renommée : `py -3 -I -X utf8 tools/validation/economy_renown_quarters_sim.py [-v]` (**exécuté localement le 2026-12-09 : « TOUS LES CONTRÔLES PASSENT »**, environ 2 min).

## 1. Le principe (pour le joueur)
1. Ma station suit un **plan** : je choisis parmi une dizaine de **modèles**, qui placent tout (bâtiments, village, remontées, pistes).
2. Je **change de modèle quand je veux, gratuitement** : tout se replace, je ne perds ni argent, ni niveau, ni objet.
3. Chaque modèle a des **emplacements de décor** (banc, lampadaire, sapin, monument…). Je choisis l'objet de chaque emplacement parmi ceux que j'ai gagnés.
4. **« Décorer pour moi »** pose mes plus beaux objets en un appui ; ce que je n'ai pas encore, il le remplace par l'objet de base.
5. 3 modèles au carnet de Steve, les 7 autres se débloquent en jouant ; ma station grandit jusqu'à **remplir la vallée**.

## 2. Les modèles
### 2.1 Les 10 « plans de Steve »
Habillage proposé à la narration : ce sont les plans que Steve avait dessinés dans son carnet. Le 1er est celui du Réveil ; chaque nouveau plan est une page retrouvée. Noms des plans 1 et 3 repris de la narration (`docs/narrative/CARNET_PLANS_EMILE.md` §2, accepté par le Studio Director le 2026-12-09).

| N° | Id | Nom | L'idée en une phrase | Déblocage (joueur central) | Repli sans l'histoire (D13) |
|---|---|---|---|---|---|
| 1 | `Heritage` | Autour du guichet | Tout se serre autour du guichet, comme Steve l'avait laissé. | Réveil (modèle de départ) | — |
| 2 | `BuvetteStreet` | La rue de la buvette | La station s'étire en rue, du guichet à la buvette et au téléski. | Carnet (12:41) | — |
| 3 | `OldStation` | Côté vieille gare | Le côté patrimoine : tout se tourne vers la vieille gare. | Carnet (12:41) | — |
| 4 | `TwoBanks` | Les deux rives | Les grands bâtiments alternent des deux côtés de la Grand-Rue. | 1 000e client, ouverture du village (≈ 40 min) | — |
| 5 | `FirHamlets` | Les hameaux des sapins | Des hameaux dispersés dans les sapins, igloos en lisière. | Palier 3 (école, ≈ 1 h) | — |
| 6 | `Perched` | La station perchée | Le cœur monte en altitude : bar d'altitude au plus haut, terrasses. | Bar d'altitude construit (palier 3, ≈ 1 h à 1 h 30) | Palier 4 |
| 7 | `GrandRue` | La Grand-Rue | Un vrai village-rue : lampadaires, guirlandes, façades alignées. | Village complet, 25 plaques (≈ 2 h 56) | Palier 5 |
| 8 | `VillageSquare` | La place du village | Tout regarde la place ronde : patinoire et restaurant face à face. | Palier 5 (pistes du haut, ≈ 3 h 30) | — |
| 9 | `Lights` | Le village des lumières | La station de nuit : deux fois plus de lumières et de guirlandes. | Chapitre 7 (éclairage de nuit) | Palier 6 (≈ 5 h) |
| 10 | `WholeValley` | La vallée entière | Le plus étendu : les hameaux occupent toute la vallée. | Palier 8 (≈ 10 h) | — |

- Rythme : un plan nouveau à 12:41, puis vers 40 min, 1 h, 1 h 30, 3 h, 3 h 30, 5 h et 10 h. Chaque déblocage est un moment (page du carnet, son, « Nouveau plan de Steve »), sans achat.
- Aucun déblocage n'exige un autre joueur (D1), ni des Robux, ni un coffre (contrôle M4). Un plan débloqué l'est pour toujours.

### 2.2 Ce que chaque modèle place
Emplacements de bâtiment de la Config (`ValleyTemplate.Emplacements`) ; sites du village de `VILLAGE_V2_ETOILES.md` §2.2 (A à gauche de la Grand-Rue, B à droite) ; pistes : variantes **K**onseillé, **C**ourt, **L**ong de la règle `SlopeRules.AutoRoute` (piste 1 = téléski de Steve, 2 et 3 = télésiège de Steve).

| N° | Location | Garage | Photo / casiers / vin chaud | Luge | École | Hôtel | Bar alt. | Cabane | Village : gare, patinoire, resto, auberge, igloos | Pistes 1-2-3 |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | Rental_A | Groomer_A | Shop_3 / 1 / 4 | Sled_A | School_A | Hotel_A | AltBar_B | Treehouse_A | A A A A A | K K K |
| 2 | Rental_C | Groomer_C | Shop_2 / 1 / 3 | Sled_B | School_B | Hotel_B | AltBar_C | Treehouse_C | B B B B B | L K K |
| 3 | Rental_B | Groomer_B | Shop_4 / 3 / 1 | Sled_A | School_A | Hotel_A | AltBar_A | Treehouse_B | A B A A A | K L K |
| 4 | Rental_B | Groomer_C | Shop_4 / 2 / 3 | Sled_B | School_A | Hotel_B | AltBar_B | Treehouse_C | A B A B A | K K L |
| 5 | Rental_C | Groomer_B | Shop_2 / 4 / 3 | Sled_B | School_B | Hotel_A | AltBar_C | Treehouse_A | B A B A B | L L K |
| 6 | Rental_A | Groomer_C | Shop_1 / 3 / 4 | Sled_A | School_B | Hotel_B | AltBar_A | Treehouse_B | A A B B A | C K L |
| 7 | Rental_A | Groomer_B | Shop_3 / 4 / 1 | Sled_B | School_A | Hotel_B | AltBar_B | Treehouse_A | B A A B B | K C K |
| 8 | Rental_B | Groomer_A | Shop_1 / 4 / 3 | Sled_A | School_B | Hotel_A | AltBar_C | Treehouse_C | A A B A B | L K C |
| 9 | Rental_C | Groomer_A | Shop_2 / 3 / 1 | Sled_A | School_A | Hotel_B | AltBar_A | Treehouse_C | B B A A A | K L L |
| 10 | Rental_B | Groomer_C | Shop_3 / 2 / 4 | Sled_B | School_B | Hotel_A | AltBar_A | Treehouse_A | B A B B A | L L L |

- Deux modèles diffèrent toujours d'au moins 7 choix (contrôle M3). Toutes ces combinaisons sont déjà harmonieuses : le contrôle des emplacements vérifie **toutes** les combinaisons (`economy_construction_spots_check.py`, 58/58 le 2026-12-09).
- **Remontées** : le téléski (`EmileTBar`) et le télésiège de Steve (`EmileChair`, x ≈ −125) sont **les mêmes dans tous les modèles** : ce sont des lignes de l'histoire et elles portent le Réveil. Les remontées neuves (après le lancement) auront 2 ou 3 lignes ; chaque modèle en choisit une.
- **Pistes** : même couleur et longueur à ±15 % du tracé conseillé dans tous les modèles, même départ et même arrivée (contrat à tester par le Lead avec `SlopeRules`). Une variante qui sort de cette bande est remplacée par le tracé conseillé dans ce modèle. Pistes du haut (rouge, noire) : même règle quand leur tracé sera fixé.
- **Variété en plus des bâtiments** : chaque modèle a sa répartition des emplacements de décor (§3.2) et son style (bois, givre, lumière, patrimoine), qui sert à « Décorer pour moi ».
- **Modèle 1 = le Réveil** : location sur `Rental_A`, garage sur `Groomer_A`, tracé conseillé. Les 12 premières minutes ne changent pas (contrôle M1). Le choix du modèle n'existe qu'à partir du carnet.

### 2.3 Les vestiges de Steve et les autres points fixes
Ce qui ne bouge **dans aucun modèle** (DEC-030, D13, D9, D2) :

| Point fixe | Pourquoi | Ce que font les modèles |
|---|---|---|
| Guichet, sa file, panneau d'accueil, point d'apparition | Guidage du Réveil, cœur du jeu | Leurs décors du Réveil (§3.3) restent autour |
| Vieille buvette de Steve (60 ; −70) | Vestige réparé sur place, seul café du front de neige (DEC-052) | Ses emplacements de terrasse la suivent |
| Gare historique, panneau « Station fermée », clôture de Steve, 3 vieux panneaux | Histoire du chapitre 1 et mission secrète | Aucun emplacement à moins de 2 m (réserves de `CONSTRUCTION_ENCADREE` §3.1) |
| Téléski et télésiège de Steve | Vestiges réparés sur leur ligne (DEC-049, DEC-051) | Toutes les pistes partent de leurs gares |
| 4 gravures de la lanterne de Steve (DEC-097 point 17) | Quête secrète autour des vestiges | Aucun emplacement à moins de 6 m d'une gravure |
| Grand chalet du sommet (site A ou B choisi à la découverte), refuge de la forêt, chalet du lac gelé | Site secret (D9) ; sites fixes de `Config/AfterChalet` | Le modèle ne les déplace jamais ; ils ont leurs emplacements de décor propres |
| Grand-Rue, place ronde, fontaine, sapin, kiosque, porte, éclairage, voie ferrée, tunnels | Relief fixe (D2) ; une rue reste une rue | Les modèles choisissent seulement les sites A/B des 5 grands bâtiments du village et la répartition des décors |
| Ligne des empreintes géantes du chapitre 2, de (−170 ; 150) à (−150 ; 230) m (`CHAPITRE_02_PREMIERS_CLIENTS.md` 2.3) | Lieu de l'histoire (accessoire local) ; l'arrêt net demande une neige lisse | **Aucun emplacement de décor, aucun bâtiment, aucune piste dessus**, dans les 10 plans |
| Les 6 pierres du flocon du chapitre 5 (`CHAPITRE_05_LEGENDE_DU_SOMMET.md` §3, positions relues par la narration, commit bceef38) : 1 lisière (−178 ; 120) ; 2 gare du bas du télésiège de Steve (−143 ; −6) ; 3 gare du haut (−160 ; 327) ; 4 **pierre de Steve existante**, `Config/Summit.Cairn` (0 ; 514) ; 5 crête du cirque (15 ; 575) ; 6 rocher fendu au bord du massif commun (−40 ; 650) | Chasse au trésor de l'histoire ; accessibles au stick seul | **Aucun emplacement de décor, aucun bâtiment, aucune piste dessus**, dans les 10 plans. La pierre 1 a **une seule** position, qui ne dépend pas de l'emplacement de la cabane |
| Vieux garage des dameuses de Steve, chapitre 7 (forêt au bord du 2e couloir, x de −187 à −173, z de 39 à 51 m ; `CHAPITRE_07_NOUVELLE_VALLEE.md` 7.S) | Mission secrète 7.S ; décor fixe | **Aucun emplacement de décor, aucun bâtiment, aucune piste dessus**, dans les 10 plans |

Points fixes de l'histoire (ajoutés le 2026-12-09 d'après `CARNET_PLANS_EMILE.md` §4) : le contrôle **F1** de `economy_station_models_check.py` vérifie qu'aucun emplacement de bâtiment de la Config n'est à moins de 5 m des 8 points fixes (empreintes, 6 pierres dont la pierre 4 lue dans `Config/Summit.Cairn`, emprise du garage ; le plus proche : `Treehouse_B` à 7,2 m du départ des empreintes ; exécuté localement le 2026-12-09 : « TOUS LES CONTRÔLES PASSENT (29) »). Les emplacements de décor et les pistes de chaque plan seront contrôlés de la même façon par le Lead quand `Config/StationModels` existera.

## 3. Les emplacements de décor typés
### 3.1 Règles
- Un emplacement a un **type** (annexe A) et une emprise fixe. Seuls les objets de ce type y vont. Un emplacement vide n'a aucun effet.
- **Rattachés aux bâtiments** (environ 60 %) : la porte, la terrasse ou le jardin d'un bâtiment portent leurs emplacements et les emmènent quand il change de place. **Rattachés au plan** (environ 40 %) : allées, place, bosquets, belvédères, posés par l'Art dans chaque modèle (kits de l'annexe B).
- Ils apparaissent **quand leur zone existe** (le village avec le village, l'école avec l'école…). Les nombres ci-dessous sont ceux du joueur central.
- **Même nombre d'emplacements et de monuments dans tous les modèles à chaque étape** (contrôle T3) : un modèle change la répartition (plus de lumières, plus de sapins), jamais la quantité. Aucun modèle n'est « le meilleur ».

### 3.2 Nombre d'emplacements, du Réveil à la vallée entière
Emplacements **ajoutés** à chaque étape (modèle 1 ; les autres modèles déplacent quelques unités d'un type à l'autre, même total) :

| Étape | Moment (central) | Ce qui s'ouvre | Sapin | Grand sapin | Banc | Lampadaire | Borne | Guirlande | Transat | Parasol | Bonhomme | Igloo | Drapeau | Arche | Petit décor | Monument | **Ajoutés** | **Cumul** |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| E0 | 0 à 12:41 | Réveil : noyau commun (§3.3) | 1 | | 1 | 1 | | 1 | 1 | | | | 1 | | 1 | | 7 | 7 |
| E1 | 12:41 | Carnet : front de neige, petits endroits | 4 | 1 | 3 | 3 | 2 | 1 | 1 | 1 | 1 | | | 1 | 2 | | 20 | 27 |
| E2 | 26 à 40 min | Télésiège de Steve, village | 3 | 1 | 4 | 4 | 2 | 3 | 1 | 1 | 1 | 1 | 1 | | 2 | | 24 | 51 |
| E3 | ≈ 1 h | École, bar d'altitude, cabane | 3 | 1 | 2 | 2 | 2 | | 2 | 2 | 1 | 1 | 1 | | 1 | | 18 | 69 |
| E4 | ≈ 2 h 10 | Hôtel | 2 | 1 | 3 | 3 | 2 | 2 | 1 | 1 | 1 | | 1 | | 1 | 1 | 19 | 88 |
| E5 | ≈ 3 h 30 | Pistes du haut, portique | 2 | 2 | 2 | 2 | 2 | 1 | | | 1 | 1 | 2 | | 1 | 1 | 17 | 105 |
| E6 | ≈ 5 h | Niveaux du village, lotissements | 4 | 1 | 4 | 4 | 3 | 3 | | | 1 | | | | 2 | 1 | 23 | 128 |
| E7 | 7 à 10 h | Grand chalet fini, refuge de la forêt | 3 | 1 | 3 | 3 | 2 | 2 | 2 | 1 | 1 | 1 | | | 1 | 1 | 21 | 149 |
| E8 | 16 à 21 h | Chalet du lac gelé, quartiers du bas de la vallée (§9 Q1) | 4 | 2 | 4 | 4 | 3 | 3 | 1 | 1 | 2 | 2 | 1 | | 2 | 2 | 31 | **180** |

Répartition des autres modèles (déplacements d'un type à l'autre, à l'étape indiquée, total inchangé) :

| Modèle | Ce qui change par rapport au modèle 1 |
|---|---|
| 2 La rue de la buvette | E2 : +2 lampadaires, +1 guirlande, −2 sapins, −1 igloo · E6 : +1 lampadaire, +1 guirlande, −2 sapins |
| 3 Côté vieille gare | E1 : +1 petit décor, +1 drapeau, −1 guirlande, −1 sapin · E3 : +1 drapeau, −1 bonhomme |
| 4 Les deux rives | E2 : +2 bancs, −1 guirlande, −1 bonhomme · E6 : +2 lampadaires, −2 sapins |
| 5 Les hameaux des sapins | E1 : +2 sapins, −1 lampadaire, −1 guirlande · E2 : +2 sapins, +1 igloo, −3 guirlandes · E6 : +1 grand sapin, +2 sapins, −3 guirlandes |
| 6 La station perchée | E3 : +2 transats, +1 parasol, +1 drapeau, −2 bancs, −2 bornes · E5 : +2 transats, −1 guirlande, −1 borne |
| 7 La Grand-Rue | E2 : +2 lampadaires, +2 guirlandes, −2 sapins, −1 igloo, −1 bonhomme · E4 : +1 lampadaire, +1 guirlande, −2 sapins |
| 8 La place du village | E2 : +2 bancs, +1 drapeau, −2 guirlandes, −1 bonhomme · E4 : +1 banc, +1 drapeau, −2 sapins |
| 9 Le village des lumières | E1 : +1 lampadaire, +1 borne, −2 sapins · E2 : +2 guirlandes, +2 bornes, −2 sapins, −2 petits décors · E6 : +2 guirlandes, +1 lampadaire, −3 sapins |
| 10 La vallée entière | E7 : +2 sapins, +1 grand sapin, +1 igloo, −2 bancs, −2 lampadaires · E8 : +2 grands sapins, +2 sapins, −2 guirlandes, −2 bornes |

En plus, **une façade par bâtiment** (type `Facade`, l'apparence du bâtiment lui-même, sans emprise) : 4 au Réveil, 8 au carnet, ≈ 20 avec le village, ≈ 27 en fin de partie.
**Bâtiments à la fin** (contenu déjà prévu) : ≈ 12 au front de neige et en altitude, 13 bâtiments et 12 maisons au village, 36 maisons de lotissement, 3 grands chalets ; avec les quartiers de renommée (§9 bis), 40 maisons de plus, qui amènent des visiteurs. Plus 180 décors : la vallée est pleine, du front de neige au bas du village.

### 3.3 Le noyau du Réveil (commun à tous les modèles)
Les 7 décors achetés par boutons au Réveil (`ValleyTemplate.Spots` : `Fir1`, `Bench1`, `Bunting1`, `Lantern1`, `Sled1`, `FlagPole1`, `Deckchair1`) deviennent 7 emplacements **fixes**, présents dans tous les modèles, autour du guichet et de la buvette (points fixes). Prix, ordre et effet de ces boutons ne changent pas (contrôle T2).

### 3.4 Beauté des lieux
Chaque lieu de beauté (pied des pistes, location, buvette, village) reçoit **au moins 5 emplacements de 3 familles** (végétation, mobilier, éclairage) à moins de 30 m, dans tous les modèles, dès son ouverture. Avec les bases les moins chères, il atteint au moins Charmant (50) ; avec les meilleures, le plafond (100) (contrôle B1). Superbe et Carte postale demandent toujours un bâtiment en version 2 ou 3 (DEC-087, inchangé).

## 4. Changer de modèle
### 4.1 Ce qui bouge, ce qui reste
| Bouge (se replace) | Ne bouge pas, rien n'est perdu |
|---|---|
| Bâtiments de famille (location, garage, petits endroits, luge, école, hôtel, bar d'altitude, cabane) : niveau, prix payé, couleurs, apparence gardés | Argent, XP, compétences, niveaux, pastilles, employés |
| 5 grands bâtiments du village (site A ou B) avec leurs étapes déjà achetées | Points fixes du §2.3 (vestiges, guichet, buvette, rue, chalets) |
| Pistes (tracé du modèle ; neige et qualité gardées par numéro de piste ; prix payé gardé) | Remontées de Steve (mêmes lignes) |
| Emplacements de décor du modèle, remplis dans l'ordre de tes choix (§4.2) | Objets gagnés : Collection, sac, éclats, étoiles |
| Plaques au sol encore à acheter (elles suivent leur bâtiment) | Progression du village, des lotissements, des chalets, de l'histoire |

### 4.2 Comment le décor « suit » d'un modèle à l'autre
Pour chaque type, le jeu garde **une liste ordonnée** de tes objets posés : le 1er va sur l'emplacement le plus important du modèle (le plus visible, près d'un lieu), le 2e sur le suivant, etc. Quand tu choisis un objet pour un emplacement, il prend ce rang dans la liste. Conséquences :
- revenir à un modèle redonne **exactement** la même décoration (contrôle C1) ;
- si le nouveau modèle a moins d'emplacements d'un type, les objets en trop vont **en réserve** (gardés, reposés gratuitement plus tard) ; s'il en a plus, les nouveaux restent vides jusqu'à ce que tu les remplisses ;
- ton plus bel objet est toujours au meilleur endroit, quel que soit le modèle.

### 4.3 Déroulé et cas limites
Déroulé : menu « Modèles » → **Aperçu** (vue en hauteur de la vallée, les bâtiments du modèle en fantômes, 3 s, passable) → **Adopter** → rideau de neige de 2 s, la station se redessine, son d'achat. Aucun coût, aucune confirmation de plus (rien n'est définitif).

| Cas | Règle |
|---|---|
| Bâtiment en chantier (étape 1 sur 3 du village, école…) | Le chantier se déplace avec lui : échafaudages, étapes achetées et plaque de l'étape suivante. Rien n'est perdu ni repayé. |
| Grand chalet, refuge, lac gelé en construction | Ne bougent pas (points fixes). |
| Damage en cours | Changement **refusé** tant que la dameuse travaille (« Termine le damage d'abord »), comme le déplacement du garage aujourd'hui (S6-03) : les pistes changent de tracé. |
| Course en cours dans ta vallée | Refusé jusqu'à la fin de la course (« Après la course ») : la course est sur les pistes. |
| Visiteurs (PNJ) | Les comptes, la file du guichet et les encaissements continuent : la recette ne s'arrête pas. Les figurants disparaissent dans le rideau de neige et réapparaissent sur leur chemin. |
| Avatars (toi ou un autre joueur) sur une nouvelle emprise | Déplacés au point de sortie de l'emplacement, jamais coincés ni sous le terrain (règle B6). Un autre joueur ne peut jamais bloquer un changement (D1). |
| Skieur sur une piste qui change | Placé au point le plus proche de la piste de même numéro, après le rideau. |
| Mission ou quête en cours (« garder une décoration 2 min »…) | Une décoration déplacée reste posée : la quête continue. |
| Collaborateur (D8) | Ne peut ni changer de modèle ni lancer « Décorer pour moi ». |
| Changements répétés | 1 changement toutes les 20 s au plus (reconstruction de la vallée). Le bouton affiche l'attente. |

## 5. « Décorer pour moi »
### 5.1 La règle (référence exacte dans le contrôle D1)
1. **Portée** : tous les emplacements du modèle, sauf ceux que tu as choisis à la main (ils sont **épinglés** et ne bougent jamais). Une 2e option, « Tout refaire », retire les épingles après une confirmation.
2. **Ordre des objets**, pour chaque type : rareté décroissante (Divine, Mythique, Limited, Légendaire, Épique, Rare, Commun, puis base sans coffre), puis le plus d'étoiles de doublon, puis le style du modèle (bois, givre, lumière, patrimoine), puis l'ordre de la collection. Toujours le même résultat pour le même inventaire.
3. **Ordre des emplacements** : par importance (fixée dans le plan de chaque modèle : près des lieux, de la place, du guichet d'abord). Le plus bel objet va au plus bel endroit.
4. **Cohérence** : un objet n'est posé qu'une fois ; à rareté égale, les objets du style du modèle passent devant ; un lieu ne descend jamais sous son palier de beauté actuel (sinon le jeu reprend, pour ce lieu, la base la mieux notée).
5. **Objets manquants** : les emplacements restants reçoivent la **base sans coffre** de leur type (annexe A) : d'abord celles que tu as déjà en réserve (gratuites), sinon achetées au prix du décor d'aujourd'hui. Le bouton affiche le total avant l'appui (« Décorer pour moi · 46 € ») ; à partir du palier 1, cela vaut quelques secondes de recette.
6. **Pas assez d'argent** : il remplit dans l'ordre d'importance tant que l'argent suffit, laisse le reste vide et le dit (« 12 emplacements restent vides »). Jamais de solde négatif.
7. **Effet visible** (DEC-095) : les objets sortent de la neige l'un après l'autre en 3 s au plus, son de pose, annonce « 23 objets posés ».

### 5.2 Exemple
Modèle 1 à l'étape E2 (51 emplacements), un banc épinglé, 19 objets de coffre de 6 types (de Commun à Divine) : les 51 emplacements remplis, le banc épinglé intact, les Divine et Mythique sur les emplacements les plus visibles, 38 bases achetées pour 170 € (palier 0), aucun lieu ne recule. Avec 10 € seulement : 16 emplacements remplis pour 9 € (sortie du contrôle D1).

## 6. Économie
### 6.1 Ce qui change et ce qui ne change pas
| Point | Avant | Avec les modèles | Valeur de Config changée ? |
|---|---|---|---|
| Prix des bâtiments, des plaques du village, des chalets, des pastilles | — | **Inchangés** | Non |
| Effet d'un emplacement de bâtiment | Aucun sur l'argent (B6 §5.4) | Idem : un modèle ne change ni les flux ni les recettes | Non |
| Prix d'un décor (base sans coffre) | `Economy.Decor` (2 à 10 €), × palier en courbe B | **Inchangé** ; boutons du Réveil inchangés | Non |
| Objet de coffre posé | Apparence d'une base : mêmes points (DEC-087) | Idem : **la rareté ne change jamais les points de beauté** | Non |
| Beauté d'un lieu, paliers, plafond 100, borne de 25 du village dans la station | DEC-087, BEAUTE v0.2 | **Inchangés** ; tous les modèles permettent le plafond (contrôle B1) | Non |
| Prix d'une piste | 40 € + 0,10 €/m du tracé posé | Même formule, calculée sur le tracé **du modèle 1** : même prix dans tous les modèles | Non (règle de calcul) |
| « Déplacer gratuitement » (DEC-051) | Par bâtiment | Remplacé par **changer de modèle, gratuitement** | — |
| « Démolir rembourse » (DEC-051) | Bâtiments et décors | **Retiré** : rien n'est jamais mal placé. Décor : « Ranger » (gratuit) renvoie l'objet dans la Collection et garde sa base en réserve, reposable gratuitement. Les plafonds de remboursement restent pour la migration. | Non |
| Coffre de la cabane (20 décors rangés) | `chalet.stored` | Fondu dans la réserve (sans limite à 20) | Non |
| Quartiers de renommée (paliers 6 à 10, §9 bis) | — | Gratuits ; +3, +4, +5, +6, +7 % de visiteurs (+25 % en tout), **pris dans le saut de renommée** du palier : recette totale inchangée | **Oui**, dans `EconomyRenown` (option A, régénérée le 2026-12-09) : `Tiers[6..10].affluence` divisée par 1,03 / 1,07 / 1,12 / 1,18 / 1,25, `Tiers[p].quarterVisitorsPct` et `Quarters` |

### 6.2 Pourquoi aucune valeur ne change, et les différences à suivre
- Les modèles n'utilisent que des emplacements existants et des prix existants ; ils ne créent ni argent, ni achat, ni prime (D11 intacte, aucun Robux).
- **Seule valeur nouvelle : les quartiers de renommée** (§9 bis). Ils amènent des clients (D11), jamais un multiplicateur d'argent, et leurs visiteurs sont pris dans le saut de renommée de leur palier : la recette, les prix, les heures des paliers et les marges de 2^53 restent ceux de la courbe B (contrôle R9 : écart relatif 3,8e-15).
- **Différence à suivre** : le village reçoit des emplacements de décor. Depuis BEAUTE v0.2, il n'en avait aucun ; la v0.1, validée par le créateur (DEC-087), les comptait : Coquet et Charmant du village arrivent alors plus tôt (1 h 05 et 1 h 24 au lieu de 2 h 04 et 2 h 57), pour **+4,0 % de recette sur 10 h au lieu de +3,81 %**. À reprendre dans `economy_beauty_sim.py` (variante « décor au village ») au moment du code ; aucun seuil ni prix ne bouge.
- **Valeurs encore en attente** (pas dans la Config, à simuler à leur création) : la base « Igloo » (proposé : 20 points, fantaisie, 4 € comme le bonhomme de neige) et la base des monuments « Sculpture de neige » (`ECONOMIE_BOUTIQUE_V2` §16.5.2 ; proposé : 35 points, repère, 10 € comme le mât et drapeau). La guirlande (fanions du Réveil) garde 0 point, comme aujourd'hui.

### 6.3 Contrôles exécutés le 2026-12-09 (localement)
- `py -3 -I -X utf8 tools/validation/economy_station_models_check.py -v` : **« TOUS LES CONTRÔLES PASSENT (26) »** (modèles, types, boutons du Réveil, mêmes totaux par étape, beauté des lieux, « Décorer pour moi », aller-retour de modèle, sauvegarde). Essais de mutation : un modèle avec un emplacement de trop (T3), un bouton du Réveil sur le mauvais type (T2), un pire cas de sauvegarde plus lourd de 1 000 octets (S1) font chacun échouer le bon contrôle.
- Inchangés et toujours verts : `economy_construction_spots_check.py` « TOUS LES CONTRÔLES PASSENT (58) » ; `economy_beauty_sim.py` « TOUS LES CONTRÔLES PASSENT » ; `economy_progression_check.py` « TOUS LES CONTRÔLES PASSENT (44) » ; `economy_village_v2_sim.py` 23/23.
- Quartiers de renommée (v1.1, 2026-12-09) : `economy_station_models_check.py` passe à **28 contrôles** (Q1 : paliers, 40 maisons, forme croissante, valeurs = simulation ; Q2 : gratuits, sans sauvegarde) ; essai de mutation : +4 % au lieu de +3 % au palier 6 fait échouer Q1. `economy_renown_quarters_sim.py` : « TOUS LES CONTRÔLES PASSENT » (R1 à R9 et K, sur la variante recommandée). Relancés et verts le même jour : `economy_curve_b_sim.py` « TOUS LES CONTRÔLES PASSENT » (K1 : Config `EconomyRenown` inchangée), `economy_accel_sim.py`, `economy_progression_check.py` (44), `economy_construction_spots_check.py` (58), `economy_beauty_sim.py`, `economy_village_v2_sim.py` (23/23), `economy_earnrate_guard_check.py`.
- Option A intégrée (v1.2, 2026-12-09) : `economy_curve_b_sim.py --write` régénère `EconomyRenown`, puis sans option « TOUS LES CONTRÔLES PASSENT » (K1 : Config = simulateur après StyLua ; nouveau contrôle 13 : `Quarters` = `QUARTER_PCT`, `quarterVisitorsPct` = cumul, affluence × (1 + Q / 100) = renommée totale à 1,3e-7 près, renommée seule ≥ ×1,4). Toutes les autres lignes de sa sortie sont identiques à celles d'avant. `economy_renown_quarters_sim.py` « TOUS LES CONTRÔLES PASSENT » (R1 à R9, K, nouveau K2 : variante retenue = Config). `economy_station_models_check.py` « TOUS LES CONTRÔLES PASSENT (29) » (Q1 relit `economy_curve_b_sim.py` et `EconomyRenown.Quarters` ; nouveau F1 : points fixes de l'histoire). Essai de mutation : +4 % au palier 6 dans la Config fait échouer Q1. Verts aussi : `economy_accel_sim.py`, `economy_progression_check.py` (44), `economy_earnrate_guard_check.py`, `economy_chest_v6_sim.py` (24/24), `economy_shop_v2_sim.py` (57/57), `economy_satisfying_buys_sim.py`.

## 7. Sauvegarde
| Champ (proposé) | Contenu | Taille au pire cas |
|---|---|---|
| `md` | Index du modèle (1 à 10, jusqu'à 255) | 8 octets |
| `mu` | Plans déjà annoncés (10 bits ; le déblocage lui-même se déduit du profil) | 10 octets |
| `dk` | Une chaîne par type (14 types) : 3 caractères par objet = épingle (1 bit), base (2 bits), objet (11 bits : rang dans la collection, 0 = base sans coffre). Ordre = rang (§4.2). Les objets au-delà des emplacements du modèle forment la réserve. | 271 entrées (plus grand nombre d'emplacements par type, tous modèles, + 60 en réserve) : **917 octets** |
| Total ajouté | | **+937 octets** |
| Quartiers de renommée | Aucun champ : ils se déduisent du palier, recalculé au chargement d'après les objets possédés | 0 octet |

- **Budget (DEC-065)** : pire cas actuel estimé 22 700 octets (22 230 mesurés au schéma v17 + champ `rn` de la courbe B + marge) + 937 = **23 637 sur 24 576**, marge 939 (contrôle S1). C'est une borne haute : les décors **quittent** la liste des bâtiments (60 entrées de 13 éléments au plus aujourd'hui), les apparences appliquées (60 identifiants) et l'emplacement de chaque bâtiment (13e élément) deviennent inutiles, et les points des pistes ne sont plus sauvegardés (le modèle les donne). Le Lead remesure avec `SaveV8.spec`.
- **Ce qui n'est plus sauvegardé** : position et emplacement des bâtiments, tracés des pistes (D2 reste vrai : seul ce qui est construit est sauvegardé, jamais le terrain).
- **Migration** (schéma suivant le v18 de la courbe B ; au chargement, avant la reconstruction, idempotente, profils `_DEV` d'abord) :
  1. **Modèle le plus proche** : pour chaque modèle débloqué, nombre de bâtiments déjà sur l'emplacement que ce modèle leur donne (sites du village compris) ; le plus grand gagne, à égalité le plus petit numéro. Un profil encore au Réveil prend le modèle 1.
  2. **Bâtiments** : niveau, prix payé, offert, couleurs et apparence gardés ; position tirée du modèle.
  3. **Décors** : chaque décor posé devient une entrée de son type (sa base, son apparence) ; on les range du plus proche au plus loin des emplacements du modèle (l'objet garde à peu près sa place) ; le reste va en réserve. Aucun remboursement, aucun objet perdu ; anomalie `decorToReserve` si la réserve sert.
  4. **Coffre de la cabane** (`chalet.stored`) : vidé dans la réserve.
  5. **Pistes** : piste n de l'ancien profil = piste n du modèle ; neige, qualité et prix payé gardés. Remontées : inchangées.
  6. Recharger une 2e fois ne change rien. Toute conversion du place **publié** attend l'accord du créateur (DEC-093 point 4).

## 8. Ce que ça change pour chaque agent
| Agent | Travail |
|---|---|
| **Lead** (lead-luau-developer) | Contrats d'abord (`src/shared/Types`) : `StationModelSpec` (id, ordre, déblocage + repli, famille → emplacement, sites du village, variantes de piste, style, emplacements de décor : id, type, position, cran, lieu, importance, bâtiment porteur) et `DecorSlotType`. Config : `Config/StationModels` (positions : Lead et Art ; déblocages, nombres et bases : économie). `ConstructionService` (la « construction » de la demande) : `BuildKind(kind)` remplace `BuildAtSpot` (l'emplacement vient du modèle) ; `ModelAdopt(id)` (1 / 20 s, refus `Locked`, `Grooming`, `Race`, `Maintenance`) ; `DecorSet(slotId, objectIndex)`, `DecorClear(slotId)`, `DecorAuto(scope)` (règle du §5, pure, testée contre le contrôle D1). Retirés du client : `BuildMove`, `BuildPlace` pour le décor, `SlopePlace`, `DecorStore` / `DecorRestore`. Reconstruction de la vallée étalée sur 2 s au plus. Tests : pas de chevauchement pour chaque modèle (reprendre `economy_construction_spots_check` sur les emplacements de décor), pistes dans la bande de ±15 %, migration (§7), pire cas `SaveV8.spec`. **Quartiers de renommée (§9 bis)** : 5 quartiers placés par chaque modèle ; sortie des 8 maisons à l'achat de l'ouvreur (3 s) ; facteur (1 + Q / 100) appliqué à toute recette client avec la renommée, **jamais** au taux d'arrivée ; renommée et % lus dans `EconomyRenown` (régénéré par l'économie) ; R_ref de la garde avec (1 + Q / 100). |
| **ui-ux** | Quartiers : ligne « <quartier> s'éveillent : +{pct} % de visiteurs ! » au passage du palier (clé par quartier, accord du verbe et noms : `CARNET_PLANS_EMILE.md` §3.3 ; `{pct}` lu dans `EconomyRenown.Quarters`), fiche du palier et compteur de clients par minute qui les comptent. Menu Construire à 3 onglets **Bâtir · Décor · Modèles** (l'onglet Pistes disparaît). Bâtir : Croix construit à la place du modèle (2 appuis, caméra 1 s sur l'endroit). Décor : emplacement conseillé présélectionné, croix ← → pour changer d'emplacement, Croix ouvre les objets du type (le plus rare en premier, la base à la fin avec son prix), Carré = « Décorer pour moi ». Modèles : cartes « plan de Steve » (style Carnet de Steve, DEC-076), Aperçu puis Adopter, carte verrouillée avec sa condition. Dans le monde : Carré sur un emplacement vide (repère visible seulement près de toi quand tu as un objet de ce type). Carte de révélation d'un objet de décor : « Poser » ouvre le meilleur emplacement libre de son type. Objectifs de pressions : construire 2, poser un objet 3, « Décorer pour moi » 3, changer de modèle 6 au plus. |
| **Art** (art-blender-artist) | 10 plans vus de dessus (un par modèle) avec les emplacements de décor rattachés au plan, à partir des kits de l'annexe B ; emplacements rattachés à chaque bâtiment (porte, terrasse) ; aucun piquet permanent : un emplacement vide est un petit tas de neige tassée, contour lumineux seulement en mode Décor ; 10 vignettes « plan de Steve » pour le menu ; bases manquantes : igloo de jardin et sculpture de neige (monument, 24 × 24 studs au plus, 40 de haut). Quartiers : 5 × 8 maisons, variantes des maisons existantes, version simplifiée pour le lointain ; place des quartiers dans chacun des 10 plans. |
| **Narration** (narrative-designer) | Plan K3 de la cinématique du carnet : il montre aujourd'hui les emplacements (petits commerces, luge, location). Proposé : **3 plans de Steve** qui se posent en fantômes sur la vallée, puis « Choisis ton plan », toujours 8 s au plus (DEC-043). Une page de carnet et une réplique courte par plan débloqué (7). Noms des plans et des 5 quartiers (§9 bis.2) à relire. |
| **QA** | Tests en Play : changement de modèle pendant que des visiteurs sont dans la file, avec un autre joueur sur une emprise, pendant un chantier ; refus pendant le damage et la course ; aller-retour A → B → A identique ; budget PS5 (180 décors et 6 objets scintillants au plus dans la vue, DEC-097 point 8 ; triangles du village avec les 40 maisons des quartiers) ; longueur de la file du guichet avant et après un quartier. |

### 8.1 Règle exacte des quartiers pour le Lead (DEC-098, option A)
Valeurs : `Config/EconomyRenown` (générée par `economy_curve_b_sim.py --write`, contrôle K1 et contrôle 13), à lire, jamais à recopier.
- **Champs** : `Tiers[p].affluence` = renommée **seule**, déjà divisée par (1 + Q / 100) aux paliers 6 à 10 (×23,35 ; ×33,72 ; ×53,69 ; ×76,44 ; ×108,24) ; `Tiers[p].quarterVisitorsPct` = **Q**, le % cumulé des quartiers ouverts à ce palier (0 jusqu'au palier 5, puis 3, 7, 12, 18, 25) ; `Quarters = { { tier, visitorsPct } }` = le % de chaque quartier (+3 à +7), pour l'annonce et la fiche du palier. Attention : `Tiers[p + 1]` en Luau (le palier 0 est la 1re ligne).
- **Formule** : facteur de recette client du joueur = `Tiers[p].affluence × (1 + Tiers[p].quarterVisitorsPct / 100) × (1 + points d'affluence) × après-chalet`, avec p = palier **recalculé** au chargement d'après les ouvreurs possédés. Sans ce facteur, la recette des paliers 6 à 10 tomberait de 3 à 20 % (×1 / 1,25 au palier 10) : `RenownTier.Compute` et le facteur posé dans `ClientContract` doivent l'inclure dès la lecture de cette Config.
- **Où** : sur **toute recette client** (guichet, location, café, petits endroits, village, école, hôtel, après-chalet), au même endroit que la renommée, donc Fête et boosts gagnés compris. **Jamais** sur le taux d'arrivée (`VisitorRules.VillageArrivalFactor`, arrivées, `MaxSimulated`) : les visiteurs des quartiers sont des clients représentés par chaque skieur visible, pas des figurants en plus. Jamais sur une prime, un gain hors ligne autre que par R_ref, ni sur un prix.
- **R_ref** (garde earnRate, ARGENT §8) : la recette théorique **inclut** le facteur (1 + Q / 100). Sinon le seuil serait trop bas de 25 % au palier 10 et un joueur honnête pourrait être signalé. Les plafonds par palier (`offlineRefCapCents`, `questRefCapCents`, `RefPlausibleTierEndFactor`) ne changent pas : la recette totale est celle de la courbe B.
- **Sauvegarde** : aucun champ ; Q se déduit du palier.
- **Tests** : (a) pour chaque palier 0 à 10, `affluence × (1 + Q / 100)` = renommée totale de la courbe B à 1e-6 près (valeurs de l'ancienne Config : ×24,053264 ; ×36,079895 ; ×60,133159 ; ×90,199738 ; ×135,299607) ; (b) Q = somme des `Quarters.visitorsPct` de palier ≤ p ; (c) le taux d'arrivée est identique avant et après l'ouvreur d'un palier 6 à 10 (même station, même seconde) ; (d) R_ref d'un profil au palier 10 (renommée divisée × 1,25) = R_ref calculée avec l'ancienne renommée totale ×135,299607 ; sans le facteur, elle serait 20 % plus basse et le test doit échouer ; (e) critères 16 à 19 du §10.

## 9. Questions pour le créateur (3)
1. **Remplir vraiment la vallée** : les terrasses actuelles du village sont presque pleines après les lotissements. Pour la dernière étape (E8, 16 à 21 h), j'ajoute des quartiers dans le **bas de la vallée** (sous la voie ferrée) et sur les **bords du village**. Cela demande de modeler le terrain une seule fois (régénération de la carte, comme pour le village). **Ma recommandation : oui**, après validation des plans ; sinon la station s'arrête aux terrasses actuelles (environ 160 emplacements de décor au lieu de 180, pas de quartier en plus).
2. **Pistes** : dans un modèle, les pistes suivent le plan (3 tracés existants). Faut-il garder « Retoucher les virages » (DEC-048) ? **Ma recommandation : non au lancement** (plus simple à la manette) ; on le rouvre si des joueurs le demandent.
3. **Quartiers de renommée** : à chaque palier, du 6 au 10, un quartier de 8 maisons sort de la neige, gratuit et sans effet d'argent (la vallée se peuple avec ta renommée, 40 maisons en tout). **Ma recommandation : oui**, sous réserve de la mesure de performance sur PS5 (le village passerait d'environ 148 000 à 180 000 triangles ; maisons lointaines simplifiées sinon). *Réponse : oui (12:58 UTC), puis précision (12:59 UTC) : chaque quartier amène des visiteurs ; « sans effet d'argent » est remplacé par le §9 bis.*

## 9 bis. Quartiers de renommée : des visiteurs en plus à chaque palier (validé, option A)

**Réponse du créateur (2026-12-09 13:34 UTC) : option A**. Les visiteurs des quartiers sont pris dans le saut de renommée du palier, et le rythme ne change pas.
Demande du créateur (2026-12-09 12:59 UTC) : « Il faut juste que les maison et les cartier rapporte évidement à chaque palier plus de visiteur ». Piliers : construction (la vallée se remplit), gestion (plus de clients). D1 : rien ne dépend d'un autre joueur. D11 : l'argent vient toujours des clients servis ; un quartier amène des **clients**, jamais un multiplicateur d'argent. Aucun Robux.

### 9 bis.1 Pour le joueur
- J'achète l'ouvreur des paliers 6 à 10 : **un quartier de 8 maisons sort de la neige**, l'une après l'autre en 3 s, fenêtres qui s'allument, son de construction. Une ligne : « Les Balcons s'éveillent : +4 % de visiteurs ! » (forme « s'éveillent : +{pct} % de visiteurs ! », `CARNET_PLANS_EMILE.md` §3.3).
- **Chaque quartier amène plus que le précédent** : +3, +4, +5, +6, puis +7 % de visiteurs (+25 % en tout). En nombre de clients, l'écart est bien plus grand, car la station est plus grande à chaque palier (dernière colonne).
- Gratuit, rien à placer : chaque modèle de station lui donne sa place (§9 bis.3). Le compteur de clients par minute et la fiche du palier comptent les visiteurs des quartiers.

### 9 bis.2 Valeurs retenues (sortie de `economy_renown_quarters_sim.py`, Config `EconomyRenown`)
| Palier | Arrivée (central) | Quartier (noms de la narration, `CARNET_PLANS_EMILE.md` §3.2) | Maisons | Visiteurs en plus | Cumul | Par maison | Part de la recette au début du palier |
|---|---|---|---|---|---|---|---|
| 6 | 5 h 02 | Les Sorbiers | 8 | **+3 %** | +3 % | +0,375 % | 2,9 % ≈ 291 000 €/min sur 10 M€/min |
| 7 | 6 h 59 | Les Balcons | 8 | **+4 %** | +7 % | +0,5 % | 3,7 % ≈ 2,24 M€/min sur 60 M€/min |
| 8 | 9 h 59 | Les Myrtilles | 8 | **+5 %** | +12 % | +0,625 % | 4,5 % ≈ 22,3 M€/min sur 500 M€/min |
| 9 | 15 h 59 | Le Quartier du train | 8 | **+6 %** | +18 % | +0,75 % | 5,1 % ≈ 228 M€/min sur 4,50 Md€/min |
| 10 | 20 h 58 | Le Pré de Steve | 8 | **+7 %** | +25 % | +0,875 % | 5,6 % ≈ 1,00 Md€/min sur 18 Md€/min |

Règle de calcul (pour le Lead ; règle exacte au §8.1) :
- Les % **s'additionnent** entre quartiers, comme les lotissements (`EconomyVillage.Lots.arrivalsPct`) : Q = somme des quartiers ouverts.
- Recette client = base × renommée[palier] × **(1 + Q / 100)** × affluence (points) × après-chalet, sur **toute** recette client (guichet, location, café, petits endroits, village, école, hôtel), Fête et boosts gagnés compris, comme la renommée.
- **Les visiteurs des quartiers font partie de la nouvelle clientèle du palier** : la renommée des paliers 6 à 10 est divisée par (1 + Q / 100). Renommée écrite dans la Config : ×24,05 → ×23,35 (palier 6) ; ×36,08 → ×33,72 ; ×60,13 → ×53,69 ; ×90,20 → ×76,44 ; ×135,30 → ×108,24 (palier 10). Le saut total d'un palier reste celui de la courbe B (×1,5 à ×1,67) ; la renommée seule fait ×1,42 à ×1,62, le quartier le reste. Ces valeurs sont dans `EconomyRenown` depuis le 2026-12-09 (`economy_curve_b_sim.py --write`, contrôles K1 et 13) : `Tiers[p].affluence` (renommée divisée), `Tiers[p].quarterVisitorsPct` (Q cumulé) et `Quarters` (% de chaque quartier). `QUARTER_PCT` vit dans `economy_curve_b_sim.py` ; `economy_renown_quarters_sim.py` et `economy_station_models_check.py` le relisent et comparent la Config (K2, Q1). La Config reste `Enabled = false`.

### 9 bis.3 Gratuit ou payant : trois options simulées
Simulation du 2026-12-09 (`economy_renown_quarters_sim.py`, joueurs prudent, central, rapide et rapide avec boosts de la courbe B) :

| Option | Paliers 7 à 10 (central) | Fin du lancement (central · rapide · rapide + boosts) | Recette par heure, 16 h-21 h (central) | Marge 2^53 (MA1 : ≤ 50 %) | Verdict |
|---|---|---|---|---|---|
| Aujourd'hui (sans quartier) | 6 h 59 · 9 h 59 · 15 h 59 · 20 h 58 | 28 h 59 · 25 h 14 · 15 h 37 | 423 Md€/h | 49 % | référence |
| **1. Gratuit, visiteurs pris dans le saut de renommée (recommandé)** | identiques (0 %) | identiques | 423 Md€/h (+0 %) | 49 % | tous les contrôles passent |
| 2a. Gratuit, en plus : +4 à +8 % (+30 %) | 6 h 54 · 9 h 39 · 14 h 53 · 18 h 58 (jusqu'à 9,6 % plus tôt) | 25 h 08 · 21 h 53 · 13 h 33 | 905 Md€/h (+114 %) | 59 % | échoue (fin, boosts, 2^53) |
| 2b. Gratuit, en plus : +3 à +7 % (+25 %) | 6 h 56 · 9 h 44 · 15 h 06 · 19 h 19 (7,9 % plus tôt) | 25 h 44 · 22 h 24 · 13 h 52 | 793 Md€/h (+88 %) | 57 % | échoue (fin, boosts, 2^53) |
| 2c. Gratuit, en plus : +2 à +6 % (+20 %) | 6 h 57 · 9 h 48 · 15 h 19 · 19 h 41 (6,1 % plus tôt) | 26 h 22 · 22 h 57 · 14 h 12 | 691 Md€/h (+63 %) | 56 % | échoue (fin, boosts, 2^53) |
| 3. 8 maisons par quartier, la 1re offerte, 7 achetées (niveaux sans fin recalés) | identiques | 28 h 59 · 25 h 14 · 15 h 36 | 391 Md€/h (−7 %) | 55 % | échoue (2^53, 2,8 min sans achat) |

Ce que montre la simulation :
- **En plus de la courbe B, les visiteurs s'emballent par l'argent, pas par les paliers.** Même l'option 2c passe le garde-fou des paliers (au plus 6,1 % plus tôt), mais le joueur arrive plus tôt à chaque saut de renommée et finit plus tôt les tranches sans fin : à la même heure, il gagne **+46 à +63 %** de 10 h à 21 h. Le lancement finit 2 h 37 plus tôt, le rapide avec boosts avant 15 h (contrôle 9 de la courbe B) et la marge de 2^53 passe de 49 à 56 % (MA1). Il n'y a pas de place : la marge actuelle est de 1 point.
- **Payant, maison par maison** : les maisons des paliers 9 et 10 coûtent 3 à 3,9 min de recette ; le joueur, qui prend le moins cher, les repousse à la fin (8e maison du palier 9 à 28 h 32, les 7 maisons du palier 10 entre 28 h 32 et 28 h 59). Il attend jusqu'à 2,8 min sans achat (règle : 2,5 min, DEC-095), la recette de fin bondit (1,37 × B') et la marge de 2^53 passe à 55 %. Ce sont aussi 35 achats, une Remote et un champ de sauvegarde de plus.
- **Recommandation : option 1, gratuit et pris dans le saut de renommée.** Le quartier est le grand moment du palier (DEC-095 : effet visible et immédiat, une ligne qui dit ce qu'il apporte), chaque quartier amène plus de visiteurs que le précédent, et la progression reste exactement celle de la courbe B validée (DEC-093) : aucun risque sur 2^53, la fin du lancement ou les boosts. Rien à acheter, donc rien qui puisse décevoir.

### 9 bis.4 Interactions vérifiées
| Système | Effet des quartiers | Vérification |
|---|---|---|
| Courbe B (DEC-093) | Recette, prix, heures des paliers, fin du lancement identiques | R2, R4, R9 (écart relatif 3,8e-15) ; `economy_curve_b_sim.py` vert, sorties identiques avant et après l'intégration (seules les colonnes de renommée changent) |
| Sauts de palier | Total ×1,5 à ×1,67 inchangé ; renommée seule ≥ ×1,4 | R8 : ×1,618 · ×1,444 · ×1,592 · ×1,424 · ×1,416 |
| Remontées et files | **Aucun** : les visiteurs des quartiers passent par le facteur de renommée (clients représentés par chaque skieur visible), **jamais par le taux d'arrivée** (`VisitorRules.VillageArrivalFactor`). Aux paliers 6 à 10, la station est au plafond simulé : des arrivées en plus deviendraient des marcheurs agrégés au guichet, la file s'allongerait, des clients repartiraient sans payer (patience) et le bonus serait en partie perdu | Règle pour le Lead (§8) ; test QA : longueur de la file du guichet avant et après un quartier, à ±5 % |
| Plafond de visiteurs, PS5 | Inchangés : `Economy.Visitors.MaxSimulated` 40 (prototype), `EconomyAlpha.Visitors.MaxSimulated` 80 (à mesurer, risque R1), `MaxVisible` 15. Aucun figurant simulé en plus. 40 maisons : environ 148 000 → 180 000 triangles au village ; maisons lointaines simplifiées (LOD) ; fenêtres allumées par le matériau, sans lumière dynamique ; aucune particule permanente | Mesure PS5 (QA), condition de la réponse Q3 |
| Beauté (DEC-087) | Aucun point de beauté pour les maisons ; la beauté ne change pas le % d'un quartier ; les emplacements de décor de ces zones sont déjà comptés (E6 à E8) ; borne de 25 du village inchangée | `economy_beauty_sim.py` vert |
| Rythme des paliers 6 à 10 | Un quartier à chaque palier, aux mêmes heures qu'aujourd'hui : 5 h 02, 6 h 59, 9 h 59, 15 h 59, 20 h 58 (central) ; 5 h 56, 8 h 14, 11 h 46, 18 h 50, 24 h 42 (prudent) | R2 |
| Modèles de station (§2) | Chaque modèle place les 5 quartiers : paliers 6 et 7 sur les bords du village, 8 à 10 dans le bas de la vallée (terrain de la Q1). Changer de modèle les déplace comme les autres bâtiments, sans perte | Contrôle des chevauchements (Lead) sur les 10 modèles |
| Garde anti-triche (ARGENT §8) | La recette théorique R_ref doit inclure (1 + Q / 100) ; sinon le seuil serait trop bas de 25 % au palier 10 et un joueur honnête pourrait être signalé | Test du Lead (`economy_earnrate_guard_check.py` à étendre au moment du code) |
| Hors ligne, quêtes, coffres | Plafonds par palier inchangés (recette totale identique) | — |
| Sauvegarde | Aucun champ : le quartier se déduit du palier, recalculé au chargement d'après les objets possédés | Q2 |
| Histoire (D13) | Les quartiers ne dépendent pas de l'histoire | — |

### 9 bis.5 Cas limites
- Palier recalculé plus bas au chargement (anomalie de sauvegarde) : les quartiers suivent le palier recalculé, comme la renommée.
- Changement de modèle pendant la sortie des maisons : l'animation s'arrête, les maisons sont posées à leur place du nouveau modèle.
- Performance PS5 insuffisante : on simplifie les maisons lointaines ; on ne retire **jamais** de maison ni de visiteurs.
- Fête et boosts gagnés : ils multiplient la recette, quartiers compris (comme la renommée) ; aucun boost vendu (D11).

**Question posée au créateur (réponse du 2026-12-09 13:34 UTC : option A, pris dans le saut de renommée)** : les visiteurs des quartiers sont-ils **pris dans le saut de renommée** (la station grandit au même rythme qu'aujourd'hui, le quartier montre d'où viennent les nouveaux clients) ou **en plus** (la station va plus vite : il faudrait alors rallonger le palier 10 et raccourcir les boosts pour garder la fin du lancement vers 29 h et la marge de 2^53) ? **Ma recommandation : pris dans le saut de renommée** (option 1).

## 10. Critères d'acceptation (testables)
1. Pendant le Réveil, la station suit le modèle 1 : location sur `Rental_A`, garage sur `Groomer_A`, piste conseillée, les 7 décors du Réveil à leur place fixe, aux prix actuels ; aucun menu Modèles.
2. Au carnet, l'onglet Modèles montre 3 plans disponibles et 7 verrouillés, chacun avec sa condition en une ligne.
3. Adopter un autre modèle débite **0,00 €** ; solde, XP, niveaux, prix payés, couleurs, apparences, collection, étapes du village et des chalets sont identiques avant et après.
4. Après un changement, chaque bâtiment est sur l'emplacement que le modèle lui donne (0,1 stud près) ; les points fixes du §2.3 n'ont pas bougé ; aucun emplacement de décor ne chevauche un bâtiment, une allée, une réserve ou un vestige (test sur les 10 modèles).
5. A → B → A redonne exactement la même décoration ; le nombre d'objets possédés (posés + réserve + collection) ne change jamais.
6. Le changement est refusé pendant le damage et pendant une course dans la vallée, avec une ligne d'explication, et accepté juste après.
7. Un avatar debout sur une nouvelle emprise est déplacé au point de sortie ; un autre joueur ne peut pas bloquer le changement.
8. Pendant un changement, les encaissements du guichet continuent (recette par minute avant / pendant / après à ±5 % sur 1 min).
9. Un emplacement n'accepte que les objets de son type ; un objet de coffre posé donne exactement les points de beauté de sa base, quelle que soit sa rareté.
10. « Décorer pour moi » : même inventaire, même résultat ; rareté décroissante par importance ; emplacements épinglés intacts ; aucun objet en double ; coût affiché = coût débité = bases achetées ; jamais de solde négatif ; aucun lieu ne recule d'un palier (tests Luau calqués sur le contrôle D1).
11. Chaque lieu de beauté peut atteindre 100 dans chacun des 10 modèles ; à chaque étape, les 10 modèles ont le même nombre d'emplacements et de monuments.
12. Migration d'un profil `_DEV` existant : modèle le plus proche choisi, bâtiments gardés, décors rattachés ou mis en réserve, rien de remboursé ni de perdu ; recharger 2 fois ne change rien ; pire cas `SaveV8.spec` ≤ 24 576 octets.
13. Pressions à la manette (PS5) : construire 2, poser un objet sur l'emplacement conseillé 3, « Décorer pour moi » 3, changer de modèle 6 au plus ; 2 écrans au plus.
14. Test des proches (PS5, sans aide) : un nouveau joueur change de modèle puis lance « Décorer pour moi » dans les 2 minutes qui suivent le carnet.
15. `py -3 -I -X utf8 tools/validation/economy_station_models_check.py` passe sur la Config réelle une fois `Config/StationModels` écrite (le script lira alors les modèles au lieu de sa copie).
16. Quartiers (§9 bis) : à l'achat de l'ouvreur du palier p (6 à 10), 8 maisons sortent de la neige en 3 s au plus, une ligne annonce « <quartier> s'éveillent : +q_p % de visiteurs ! » (3, 4, 5, 6, 7, lus dans `EconomyRenown.Quarters`), sans aucun débit ; un profil `_DEV` chargé au palier 8 montre ses 3 quartiers dès l'arrivée.
17. Recette client par minute (même station, même seconde, sans Fête ni boost) : avec les quartiers et la renommée proposée = recette de la courbe B actuelle, à ±0,1 % (test unitaire du facteur sur les 11 paliers).
18. Après l'ouverture d'un quartier, le nombre de visiteurs simulés reste ≤ `MaxSimulated` et la file du guichet garde sa longueur à ±5 % sur 2 min (les quartiers ne changent pas le taux d'arrivée).
19. `py -3 -I -X utf8 tools/validation/economy_renown_quarters_sim.py` et `economy_curve_b_sim.py` passent ; `EconomyRenown` contient la renommée divisée, `quarterVisitorsPct` et `Quarters` (K1, 13, K2) ; la garde earnRate compte (1 + Q / 100) dans R_ref (test (d) du §8.1).
20. Points fixes de l'histoire (§2.3) : dans chacun des 10 plans, aucun emplacement de décor, aucun bâtiment et aucune piste sur la ligne des empreintes du chapitre 2, les 6 pierres du flocon et le vieux garage des dameuses (test du Lead sur `Config/StationModels`, en plus de F1).

## Annexe A. Types d'emplacements de décor (pour le chantier des coffres)
Emprise au sol en **studs** (L × P, l'objet peut tourner de 90°), hauteur maximale en studs. Points et prix : ceux de la base, lus dans `Config/Economy` (prix × palier en courbe B). Les objets de coffre d'un type sont des apparences d'une de ses bases (même emprise au plus, mêmes points).

| Type (id) | Nom | Emprise (studs) | Hauteur max | Bases sans coffre (points de beauté, famille, prix) | Raretés attendues (à confirmer par le chantier des coffres, DEC-097 points 10 et 13) |
|---|---|---|---|---|---|
| `Fir` | Sapin | 9 × 9 | 18 | Petit sapin (11, végétation, 2 €), sapin (16, 3 €), sapin enneigé (20, 4 €) | Commun à Épique |
| `BigFir` | Grand sapin | 14 × 14 | 30 | Grand sapin (24, végétation, 5 €) | Rare à Légendaire |
| `Bench` | Banc | 7 × 4 | 5 | Banc (22, mobilier, 5 €) | Commun seulement (mobilier de rue) |
| `Lamp` | Lampadaire | 3 × 3 | 13 | Lampadaire (30, éclairage, 8 €) | Commun seulement |
| `PathLight` | Borne lumineuse | 2 × 2 | 4 | Borne (13, éclairage, 3 €) | Commun à Rare |
| `Garland` | Guirlande | portée de 20 au plus entre deux accroches (façade, lampadaire), sans emprise au sol | 12 | Fanions du Réveil (0 point, comme aujourd'hui, 2 €) | Commun à Épique |
| `Deckchair` | Transat | 4 × 6 | 4 | Transat (18, mobilier, 4 €) | Commun à Épique |
| `Parasol` | Parasol | 4 × 4 | 10 | Parasol (24, mobilier, 6 €) | Commun à Épique |
| `Snowman` | Bonhomme de neige | 6 × 6 | 8 | Bonhomme (20, fantaisie, 4 €) | Commun à Épique |
| `Igloo` | Igloo | 12 × 12 | 8 | Igloo de jardin (**à créer** ; proposé 20, fantaisie, 4 €) | Rare à Légendaire |
| `Flag` | Drapeau | 7 × 3 | 23 | Mât et drapeau (35, repère, 10 €) | Commun seulement |
| `Arch` | Arche ou panneau | 32 × 8 | 22 | Arche d'accueil (40, repère, offerte par l'objectif « Station de carte postale ») ; le portique des pistes du haut reçoit les mêmes apparences | Commun seulement (enseignes) |
| `SmallDecor` | Petit décor | 9 × 5 | 6 | Luge en bois (14, fantaisie, 3 €), tas de bois (20, 5 €), râtelier à skis (24, mobilier, 6 €) | Commun à Épique |
| `Monument` | Monument | 24 × 24 | 40 | Sculpture de neige (**à créer**, 14 × 14 ; proposé 35, repère, 10 €) | **Légendaire et plus seulement** (DEC-097 point 13) |
| `Facade` | Façade | celle du bâtiment | — | Le bâtiment lui-même (aucun point en plus : la beauté vient de ses versions 2 et 3) | Commun à Épique (façades et enseignes) |

Nombre au pire cas par type (le plus grand des 10 modèles, fin de partie) : sapin 32, grand sapin 13, banc 29, lampadaire 29, borne 21, guirlande 20, transat 13, parasol 8, bonhomme 9, igloo 7, drapeau 9, arche 1, petit décor 14, monument 6 (sortie du contrôle S1 ; un seul monument par étape à partir du palier 4, deux à la fin).

## Annexe B. Kits d'emplacements (pour l'Art et le Lead)
| Kit | Contenu | Où |
|---|---|---|
| Porte | 1 banc, 1 lampadaire, 1 petit décor ou 1 sapin | Devant chaque bâtiment de la taille d'un petit commerce ou plus (suit le bâtiment) |
| Terrasse | 2 transats, 1 parasol, 1 guirlande | Buvette, café et restaurant du village, bar d'altitude, chalets (suit le bâtiment) |
| Allée | 2 lampadaires, 2 bornes, 1 guirlande | Le long des allées des skieurs et de la Grand-Rue (plan du modèle) |
| Bosquet | 2 sapins, 1 grand sapin, 1 bonhomme ou 1 igloo | Lisières, bords du front de neige, ruelles (plan du modèle) |
| Place | 1 monument, 2 bancs, 2 lampadaires, 1 drapeau | Place ronde, belvédères, départ des pistes du haut (plan du modèle) |
