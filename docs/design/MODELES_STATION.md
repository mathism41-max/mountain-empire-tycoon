# Modèles de station : choisir un plan, décorer ses emplacements (DEC-098)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (contrats, migration), ui-ux (menus, manette), art-blender-artist (plans, repères), narrative-designer (carnet d'Émile) · Dernière mise à jour : 2026-12-09 · Statut : **validé par le créateur le 2026-12-09 12:58 UTC** (réponses aux 3 questions du §9 : oui, conseil suivi, oui ; voir DEC-098 dans Decisions). Rien n'est écrit dans `src/`.
Cadre : DEC-098 (modèles de station, réponses du créateur du 2026-12-09 12:30 UTC), D1, D2, D11, D13, DEC-030 (vestiges), DEC-043 (village, rythme constant), DEC-048 (« extrêmement simple et intuitif à la manette »), DEC-051 (construction encadrée), DEC-060 (grands bâtiments par étapes), DEC-065 (sauvegarde 24 Ko), DEC-087 (beauté), DEC-093 (courbe B), DEC-095 (chaque achat satisfaisant), DEC-097 (raretés, points 10 à 18).
Remplace en partie `CONSTRUCTION_ENCADREE.md` (DEC-051) : le choix d'un emplacement par bâtiment, le décor libre, « déplacer » et « démolir ». Les emplacements de bâtiment de la Config (`ValleyTemplate.Emplacements`, 24) et les sites A/B du village sont **réutilisés tels quels** : les modèles les combinent.
Contrôle : `py -3 -I -X utf8 tools/validation/economy_station_models_check.py [-v]` (**exécuté localement le 2026-12-09 : « TOUS LES CONTRÔLES PASSENT (26) »**). Il lit la Config en lecture seule (prix et beauté des décors, emprises, emplacements, boutons du Réveil).

## 1. Le principe (pour le joueur)
1. Ma station suit un **plan** : je choisis parmi une dizaine de **modèles**, qui placent tout (bâtiments, village, remontées, pistes).
2. Je **change de modèle quand je veux, gratuitement** : tout se replace, je ne perds ni argent, ni niveau, ni objet.
3. Chaque modèle a des **emplacements de décor** (banc, lampadaire, sapin, monument…). Je choisis l'objet de chaque emplacement parmi ceux que j'ai gagnés.
4. **« Décorer pour moi »** pose mes plus beaux objets en un appui ; ce que je n'ai pas encore, il le remplace par l'objet de base.
5. 3 modèles au carnet d'Émile, les 7 autres se débloquent en jouant ; ma station grandit jusqu'à **remplir la vallée**.

## 2. Les modèles
### 2.1 Les 10 « plans d'Émile »
Habillage proposé à la narration : ce sont les plans qu'Émile avait dessinés dans son carnet. Le 1er est celui du Réveil ; chaque nouveau plan est une page retrouvée.

| N° | Id | Nom | L'idée en une phrase | Déblocage (joueur central) | Repli sans l'histoire (D13) |
|---|---|---|---|---|---|
| 1 | `Heritage` | Le plan d'Émile | Tout se serre autour du guichet, comme Émile l'avait laissé. | Réveil (modèle de départ) | — |
| 2 | `BuvetteStreet` | La rue de la buvette | La station s'étire en rue, du guichet à la buvette et au téléski. | Carnet (12:41) | — |
| 3 | `OldStation` | Côté gare d'Émile | Le côté patrimoine : tout se tourne vers la vieille gare. | Carnet (12:41) | — |
| 4 | `TwoBanks` | Les deux rives | Les grands bâtiments alternent des deux côtés de la Grand-Rue. | 1 000e client, ouverture du village (≈ 40 min) | — |
| 5 | `FirHamlets` | Les hameaux des sapins | Des hameaux dispersés dans les sapins, igloos en lisière. | Palier 3 (école, ≈ 1 h) | — |
| 6 | `Perched` | La station perchée | Le cœur monte en altitude : bar d'altitude au plus haut, terrasses. | Bar d'altitude construit (palier 3, ≈ 1 h à 1 h 30) | Palier 4 |
| 7 | `GrandRue` | La Grand-Rue | Un vrai village-rue : lampadaires, guirlandes, façades alignées. | Village complet, 25 plaques (≈ 2 h 56) | Palier 5 |
| 8 | `VillageSquare` | La place du village | Tout regarde la place ronde : patinoire et restaurant face à face. | Palier 5 (pistes du haut, ≈ 3 h 30) | — |
| 9 | `Lights` | Le village des lumières | La station de nuit : deux fois plus de lumières et de guirlandes. | Chapitre 7 (éclairage de nuit) | Palier 6 (≈ 5 h) |
| 10 | `WholeValley` | La vallée entière | Le plus étendu : les hameaux occupent toute la vallée. | Palier 8 (≈ 10 h) | — |

- Rythme : un plan nouveau à 12:41, puis vers 40 min, 1 h, 1 h 30, 3 h, 3 h 30, 5 h et 10 h. Chaque déblocage est un moment (page du carnet, son, « Nouveau plan d'Émile »), sans achat.
- Aucun déblocage n'exige un autre joueur (D1), ni des Robux, ni un coffre (contrôle M4). Un plan débloqué l'est pour toujours.

### 2.2 Ce que chaque modèle place
Emplacements de bâtiment de la Config (`ValleyTemplate.Emplacements`) ; sites du village de `VILLAGE_V2_ETOILES.md` §2.2 (A à gauche de la Grand-Rue, B à droite) ; pistes : variantes **K**onseillé, **C**ourt, **L**ong de la règle `SlopeRules.AutoRoute` (piste 1 = téléski d'Émile, 2 et 3 = télésiège d'Émile).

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
- **Remontées** : le téléski (`EmileTBar`) et le télésiège d'Émile (`EmileChair`, x ≈ −125) sont **les mêmes dans tous les modèles** : ce sont des lignes de l'histoire et elles portent le Réveil. Les remontées neuves (après le lancement) auront 2 ou 3 lignes ; chaque modèle en choisit une.
- **Pistes** : même couleur et longueur à ±15 % du tracé conseillé dans tous les modèles, même départ et même arrivée (contrat à tester par le Lead avec `SlopeRules`). Une variante qui sort de cette bande est remplacée par le tracé conseillé dans ce modèle. Pistes du haut (rouge, noire) : même règle quand leur tracé sera fixé.
- **Variété en plus des bâtiments** : chaque modèle a sa répartition des emplacements de décor (§3.2) et son style (bois, givre, lumière, patrimoine), qui sert à « Décorer pour moi ».
- **Modèle 1 = le Réveil** : location sur `Rental_A`, garage sur `Groomer_A`, tracé conseillé. Les 12 premières minutes ne changent pas (contrôle M1). Le choix du modèle n'existe qu'à partir du carnet.

### 2.3 Les vestiges d'Émile et les autres points fixes
Ce qui ne bouge **dans aucun modèle** (DEC-030, D13, D9, D2) :

| Point fixe | Pourquoi | Ce que font les modèles |
|---|---|---|
| Guichet, sa file, panneau d'accueil, point d'apparition | Guidage du Réveil, cœur du jeu | Leurs décors du Réveil (§3.3) restent autour |
| Vieille buvette d'Émile (60 ; −70) | Vestige réparé sur place, seul café du front de neige (DEC-052) | Ses emplacements de terrasse la suivent |
| Gare historique, panneau « Station fermée », clôture d'Émile, 3 vieux panneaux | Histoire du chapitre 1 et mission secrète | Aucun emplacement à moins de 2 m (réserves de `CONSTRUCTION_ENCADREE` §3.1) |
| Téléski et télésiège d'Émile | Vestiges réparés sur leur ligne (DEC-049, DEC-051) | Toutes les pistes partent de leurs gares |
| 4 gravures de la lanterne d'Émile (DEC-097 point 17) | Quête secrète autour des vestiges | Aucun emplacement à moins de 6 m d'une gravure |
| Grand chalet du sommet (site A ou B choisi à la découverte), refuge de la forêt, chalet du lac gelé | Site secret (D9) ; sites fixes de `Config/AfterChalet` | Le modèle ne les déplace jamais ; ils ont leurs emplacements de décor propres |
| Grand-Rue, place ronde, fontaine, sapin, kiosque, porte, éclairage, voie ferrée, tunnels | Relief fixe (D2) ; une rue reste une rue | Les modèles choisissent seulement les sites A/B des 5 grands bâtiments du village et la répartition des décors |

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
| E2 | 26 à 40 min | Télésiège d'Émile, village | 3 | 1 | 4 | 4 | 2 | 3 | 1 | 1 | 1 | 1 | 1 | | 2 | | 24 | 51 |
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
| 3 Côté gare d'Émile | E1 : +1 petit décor, +1 drapeau, −1 guirlande, −1 sapin · E3 : +1 drapeau, −1 bonhomme |
| 4 Les deux rives | E2 : +2 bancs, −1 guirlande, −1 bonhomme · E6 : +2 lampadaires, −2 sapins |
| 5 Les hameaux des sapins | E1 : +2 sapins, −1 lampadaire, −1 guirlande · E2 : +2 sapins, +1 igloo, −3 guirlandes · E6 : +1 grand sapin, +2 sapins, −3 guirlandes |
| 6 La station perchée | E3 : +2 transats, +1 parasol, +1 drapeau, −2 bancs, −2 bornes · E5 : +2 transats, −1 guirlande, −1 borne |
| 7 La Grand-Rue | E2 : +2 lampadaires, +2 guirlandes, −2 sapins, −1 igloo, −1 bonhomme · E4 : +1 lampadaire, +1 guirlande, −2 sapins |
| 8 La place du village | E2 : +2 bancs, +1 drapeau, −2 guirlandes, −1 bonhomme · E4 : +1 banc, +1 drapeau, −2 sapins |
| 9 Le village des lumières | E1 : +1 lampadaire, +1 borne, −2 sapins · E2 : +2 guirlandes, +2 bornes, −2 sapins, −2 petits décors · E6 : +2 guirlandes, +1 lampadaire, −3 sapins |
| 10 La vallée entière | E7 : +2 sapins, +1 grand sapin, +1 igloo, −2 bancs, −2 lampadaires · E8 : +2 grands sapins, +2 sapins, −2 guirlandes, −2 bornes |

En plus, **une façade par bâtiment** (type `Facade`, l'apparence du bâtiment lui-même, sans emprise) : 4 au Réveil, 8 au carnet, ≈ 20 avec le village, ≈ 27 en fin de partie.
**Bâtiments à la fin** (contenu déjà prévu) : ≈ 12 au front de neige et en altitude, 13 bâtiments et 12 maisons au village, 36 maisons de lotissement, 3 grands chalets ; avec les quartiers de renommée (§9 Q3), 40 maisons de plus. Plus 180 décors : la vallée est pleine, du front de neige au bas du village.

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
| Pistes (tracé du modèle ; neige et qualité gardées par numéro de piste ; prix payé gardé) | Remontées d'Émile (mêmes lignes) |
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

### 6.2 Pourquoi aucune valeur ne change, et la seule différence à suivre
- Les modèles n'utilisent que des emplacements existants et des prix existants ; ils ne créent ni argent, ni achat, ni prime (D11 intacte, aucun Robux).
- **Différence à suivre** : le village reçoit des emplacements de décor. Depuis BEAUTE v0.2, il n'en avait aucun ; la v0.1, validée par le créateur (DEC-087), les comptait : Coquet et Charmant du village arrivent alors plus tôt (1 h 05 et 1 h 24 au lieu de 2 h 04 et 2 h 57), pour **+4,0 % de recette sur 10 h au lieu de +3,81 %**. À reprendre dans `economy_beauty_sim.py` (variante « décor au village ») au moment du code ; aucun seuil ni prix ne bouge.
- **Valeurs encore en attente** (pas dans la Config, à simuler à leur création) : la base « Igloo » (proposé : 20 points, fantaisie, 4 € comme le bonhomme de neige) et la base des monuments « Sculpture de neige » (`ECONOMIE_BOUTIQUE_V2` §16.5.2 ; proposé : 35 points, repère, 10 € comme le mât et drapeau). La guirlande (fanions du Réveil) garde 0 point, comme aujourd'hui.

### 6.3 Contrôles exécutés le 2026-12-09 (localement)
- `py -3 -I -X utf8 tools/validation/economy_station_models_check.py -v` : **« TOUS LES CONTRÔLES PASSENT (26) »** (modèles, types, boutons du Réveil, mêmes totaux par étape, beauté des lieux, « Décorer pour moi », aller-retour de modèle, sauvegarde). Essais de mutation : un modèle avec un emplacement de trop (T3), un bouton du Réveil sur le mauvais type (T2), un pire cas de sauvegarde plus lourd de 1 000 octets (S1) font chacun échouer le bon contrôle.
- Inchangés et toujours verts : `economy_construction_spots_check.py` « TOUS LES CONTRÔLES PASSENT (58) » ; `economy_beauty_sim.py` « TOUS LES CONTRÔLES PASSENT » ; `economy_progression_check.py` « TOUS LES CONTRÔLES PASSENT (44) » ; `economy_village_v2_sim.py` 23/23.

## 7. Sauvegarde
| Champ (proposé) | Contenu | Taille au pire cas |
|---|---|---|
| `md` | Index du modèle (1 à 10, jusqu'à 255) | 8 octets |
| `mu` | Plans déjà annoncés (10 bits ; le déblocage lui-même se déduit du profil) | 10 octets |
| `dk` | Une chaîne par type (14 types) : 3 caractères par objet = épingle (1 bit), base (2 bits), objet (11 bits : rang dans la collection, 0 = base sans coffre). Ordre = rang (§4.2). Les objets au-delà des emplacements du modèle forment la réserve. | 271 entrées (plus grand nombre d'emplacements par type, tous modèles, + 60 en réserve) : **917 octets** |
| Total ajouté | | **+937 octets** |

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
| **Lead** (lead-luau-developer) | Contrats d'abord (`src/shared/Types`) : `StationModelSpec` (id, ordre, déblocage + repli, famille → emplacement, sites du village, variantes de piste, style, emplacements de décor : id, type, position, cran, lieu, importance, bâtiment porteur) et `DecorSlotType`. Config : `Config/StationModels` (positions : Lead et Art ; déblocages, nombres et bases : économie). `ConstructionService` (la « construction » de la demande) : `BuildKind(kind)` remplace `BuildAtSpot` (l'emplacement vient du modèle) ; `ModelAdopt(id)` (1 / 20 s, refus `Locked`, `Grooming`, `Race`, `Maintenance`) ; `DecorSet(slotId, objectIndex)`, `DecorClear(slotId)`, `DecorAuto(scope)` (règle du §5, pure, testée contre le contrôle D1). Retirés du client : `BuildMove`, `BuildPlace` pour le décor, `SlopePlace`, `DecorStore` / `DecorRestore`. Reconstruction de la vallée étalée sur 2 s au plus. Tests : pas de chevauchement pour chaque modèle (reprendre `economy_construction_spots_check` sur les emplacements de décor), pistes dans la bande de ±15 %, migration (§7), pire cas `SaveV8.spec`. |
| **ui-ux** | Menu Construire à 3 onglets **Bâtir · Décor · Modèles** (l'onglet Pistes disparaît). Bâtir : Croix construit à la place du modèle (2 appuis, caméra 1 s sur l'endroit). Décor : emplacement conseillé présélectionné, croix ← → pour changer d'emplacement, Croix ouvre les objets du type (le plus rare en premier, la base à la fin avec son prix), Carré = « Décorer pour moi ». Modèles : cartes « plan d'Émile » (style Carnet d'Émile, DEC-076), Aperçu puis Adopter, carte verrouillée avec sa condition. Dans le monde : Carré sur un emplacement vide (repère visible seulement près de toi quand tu as un objet de ce type). Carte de révélation d'un objet de décor : « Poser » ouvre le meilleur emplacement libre de son type. Objectifs de pressions : construire 2, poser un objet 3, « Décorer pour moi » 3, changer de modèle 6 au plus. |
| **Art** (art-blender-artist) | 10 plans vus de dessus (un par modèle) avec les emplacements de décor rattachés au plan, à partir des kits de l'annexe B ; emplacements rattachés à chaque bâtiment (porte, terrasse) ; aucun piquet permanent : un emplacement vide est un petit tas de neige tassée, contour lumineux seulement en mode Décor ; 10 vignettes « plan d'Émile » pour le menu ; bases manquantes : igloo de jardin et sculpture de neige (monument, 24 × 24 studs au plus, 40 de haut). |
| **Narration** (narrative-designer) | Plan K3 de la cinématique du carnet : il montre aujourd'hui les emplacements (petits commerces, luge, location). Proposé : **3 plans d'Émile** qui se posent en fantômes sur la vallée, puis « Choisis ton plan », toujours 8 s au plus (DEC-043). Une page de carnet et une réplique courte par plan débloqué (7). Noms des plans à relire. |
| **QA** | Tests en Play : changement de modèle pendant que des visiteurs sont dans la file, avec un autre joueur sur une emprise, pendant un chantier ; refus pendant le damage et la course ; aller-retour A → B → A identique ; budget PS5 (180 décors et 6 objets scintillants au plus dans la vue, DEC-097 point 8 ; triangles du village avec les quartiers). |

## 9. Questions pour le créateur (3)
1. **Remplir vraiment la vallée** : les terrasses actuelles du village sont presque pleines après les lotissements. Pour la dernière étape (E8, 16 à 21 h), j'ajoute des quartiers dans le **bas de la vallée** (sous la voie ferrée) et sur les **bords du village**. Cela demande de modeler le terrain une seule fois (régénération de la carte, comme pour le village). **Ma recommandation : oui**, après validation des plans ; sinon la station s'arrête aux terrasses actuelles (environ 160 emplacements de décor au lieu de 180, pas de quartier en plus).
2. **Pistes** : dans un modèle, les pistes suivent le plan (3 tracés existants). Faut-il garder « Retoucher les virages » (DEC-048) ? **Ma recommandation : non au lancement** (plus simple à la manette) ; on le rouvre si des joueurs le demandent.
3. **Quartiers de renommée** : à chaque palier, du 6 au 10, un quartier de 8 maisons sort de la neige, gratuit et sans effet d'argent (la vallée se peuple avec ta renommée, 40 maisons en tout). **Ma recommandation : oui**, sous réserve de la mesure de performance sur PS5 (le village passerait d'environ 148 000 à 180 000 triangles ; maisons lointaines simplifiées sinon).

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
