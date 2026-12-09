# Village de montagne, construit plaque par plaque (DEC-043, DEC-048, DEC-057, DEC-060)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, relief, sauvegarde, Remotes), art-blender-artist (modèles), ui-ux (plaques, menu, HUD), narrative-designer (cinématiques, répliques) · Dernière mise à jour : 2026-12-09 · Statut : **v1.2** (v1.2, 2026-12-09 : +5 de beauté sur 5 étapes, pas de décor libre au village au lancement, relecture QA M2 ; voir `BEAUTE_QUI_RAPPORTE.md` §2.6) · **v1.1** (v1.0 validée par le créateur, DEC-062 ; poste de secours ajouté à sa demande, 1 question en §12 ; rien n'est encore codé, l'ordre et les index peuvent encore changer)
Cadre : D1 (jouable seul, rien n'exige un autre joueur), D2 (terrain fixe fait main), D11 (l'argent vient des clients), DEC-041 et DEC-042 (attirer le plus de clients possible, chaque achat amène le suivant), DEC-043 (village sous chaque vallée, rythme rapide et constant), DEC-048 et DEC-051 (emplacements prédéfinis, « simplifié au maximum, extrêmement intuitif »), DEC-050 (plaques carrées, aucune marque), DEC-056 et DEC-058 (paliers visuels ; PNJ réalistes sans plaque), DEC-057 (le village vient après le grand chalet), DEC-059 (grand chalet vers 6 h), **DEC-060** (grands bâtiments en 2 ou 3 étapes, une plaque par étape, chantier visible ; « le côté satisfaisant du jeu est l'objectif principal »), DEC-061 (marche 20, sprint 28).
Références (inspiration seulement, rien n'est copié) : `assets/references/objets/77_place-du-village.jpg` (place, fontaine gelée, kiosque, sapin, lampadaire), `40_village-igloos.jpg`, `45_hotel-standard.jpg`, `46_boutique-souvenirs.jpg`, `48_gare-petit-train.jpg`, `35_patinoire.jpg`, `assets/references/tycoons/ville-hiver-*.jpg` (rue principale, maisons, train, vue de drone). Les planches portent « ALPIKA », « SHOPS », « CAFES » : aucun de ces textes n'apparaît dans le jeu (DEC-050) ; les enseignes du jeu sont des noms communs en français.
Simulation : `PYTHONPATH=tools/validation py -3 -X utf8 tools/validation/economy_village_sim.py` (exécutée le 2026-12-08 : **28 contrôles sur 28 passent** (v1.0 : 25 ; ajouts : 2 contrôles du poste de secours, 1 contrôle des emprises) ; essais de mutation : tripler les clients de la gare et de l'auberge fait échouer 3 contrôles, mettre la 2e plaque à 4 000 € en fait échouer 4).

## 0. En bref
- **Où** : une zone de 400 × 250 m **sous chaque vallée**, entre le front de neige et le bord de la carte, en pente douce aménagée en terrasses. Les clients y arrivent en **petit train**, descendent à la gare, remontent la **Grand-Rue** et arrivent au guichet de la station. Le village est le chemin naturel des clients.
- **Quand** : il s'ouvre au **1 000e client accueilli** (≈ **40 min** de jeu pour tous les profils), après le télésiège de Steve (26 min) et la découverte du site du chalet (28 à 34 min), juste avant les fondations du grand chalet (50 min). DEC-043 disait 20 à 30 min : §1.2 explique le recalage.
- **Quoi** : **25 plaques** pour 13 bâtiments et décors : porte du village, gare et petit train (3 étapes), 3 boutiques, café, **poste de secours**, 3 chalets d'hôtes, fontaine gelée, grand sapin, kiosque à musique, patinoire (2 étapes), restaurant (2 étapes), auberge (3 étapes), éclairage de la Grand-Rue, village d'igloos (2 étapes).
- **Comme le Réveil, en plus grand** : des plaques au sol, à l'endroit même du bâtiment, **3 achats ouverts à la fois** (le suivant et les deux d'après, prix affichés en petit). Chaque achat fait sortir quelque chose de la neige **et** produit un effet visible dans les 10 s (train qui s'arrête, volets qui s'ouvrent, enseigne qui s'allume, patineurs).
- **Prix** : de **150 €** à **5 250 €**, **59 450 €** au total. Joueur central (30 % de ses recettes dans le village) : **1re plaque à 41 min**, un achat toutes les **2 à 8 min** (5,6 min en moyenne), **village complet vers 2 h 56**. Joueur pressé (100 %) : complet vers **1 h 40**.
- **Effet** : jusqu'à **+33 % de clients** et **3,50 € de dépenses par client** dans les commerces du village ; à 3 h, le village complet multiplie les recettes par ≈ 1,53. Chaque plaque qui rapporte est rentable en 12 à 105 min au moment de l'achat.
- **Sauvegarde** : un seul entier `vg`, **16 octets** au pire. Profil au pire cas : 15 451 + 16 = **15 467 octets** (15 479 si le Lead garde un record d'XP), marge ≥ 905 sous 16 384.
- **Réseau** : achat par la Remote existante `PadBuy` ; une seule Remote neuve, `VillageMove` (déplacer gratuitement un grand bâtiment de A vers B).
- **Performance** : ≤ 120 000 triangles pour un village complet, villages voisins simplifiés au loin, PNJ pris dans le budget actuel de la vallée (15 mobiles) plus 6 PNJ assis au plus, train animé côté client sans réseau.

## 1. Intention et place dans la progression

### 1.1 Ce que le joueur doit ressentir
« Ma station fait revivre toute la vallée. » Le village est endormi depuis la fermeture de la station de Steve : volets clos, rue sous la neige, un train qui passe sans s'arrêter. À chaque plaque, il se réveille un peu : une maison rouvre, une enseigne s'allume, plus de monde descend du train et monte skier. Le joueur voit **d'où viennent ses clients** (DEC-042 : « attirer le plus de clients possible ») et sa station devient une vraie destination.

Piliers servis : **construction** (25 plaques, choix d'emplacement des grands bâtiments) et **gestion** (plus de clients au guichet : il faut embaucher et améliorer), avec l'**exploration** en soutien (une nouvelle zone à parcourir, le train, la patinoire).

### 1.2 Moment du déblocage : le 1 000e client (≈ 40 min)
| Moment (joueur central) | Ce qui arrive |
|---|---|
| 0:00 à 12:41 | Réveil (plaques au sol), carnet de Steve |
| 13:44 à ≈ 26:00 | Télésiège de Steve, 3 sections (chapitres 2 et 3) |
| 26:00 | Sentier du sommet ouvert ; site du chalet découvert entre 28 et 34 min |
| **≈ 40:26** | **1 000e client : le village s'ouvre** (cinématique de 8 s, 1re plaque à 150 €) |
| 49:58 | Fondations du grand chalet |
| 41:15 à 2 h 56 | 25 plaques du village, en parallèle des 11 blocs du chalet (jusqu'à 6 h 08) |

**Pourquoi pas 20 à 30 min (DEC-043)** : à ce moment, le joueur répare le télésiège de Steve (13:44 à 26:00) et ouvre le chapitre 2. Ouvrir le village là ferait trois grands objectifs en même temps, et le joueur n'aurait pas l'argent pour en profiter (≈ 400 €/min à 25 min). À 40 min, le village comble exactement le creux entre la découverte du site du chalet (34 min) et ses fondations (50 min) : le rythme reste constant, comme le veut DEC-043.

**Pourquoi le 1 000e client** plutôt qu'une minute fixe : c'est un vrai jalon de jeu, lisible (« Ta station a accueilli son 1 000e client : les gens de la vallée veulent revenir »), déjà sauvegardé (`stats.skiersWelcomed`, 0 octet de plus), jamais perdu, et il récompense l'objectif principal du jeu (les clients). Simulé : prudent 41:12, central 40:26, rapide 39:44. Un joueur qui n'a pas réparé le télésiège de Steve y arrive quand même (l'histoire est facultative, D13).

### 1.3 La session type autour du village (2e session, 40 min à 1 h 40)
- **40 à 50 min** : cinématique, porte du village (150 €), gare (400 €), 1re boutique (500 €), 1er chalet d'hôtes (650 €) : quatre achats en 8 min, le train s'arrête, les premiers voyageurs montent. Fondations du chalet à 50 min.
- **50 min à 1 h 40** : café, poste de secours, fontaine, bâtiment de la gare, patinoire, 2e chalet d'hôtes, boutique, sapin, restaurant, horloge de la gare, 3e chalet d'hôtes (un achat toutes les 4 à 7 min), plus la charpente du chalet (1 h 21), les pastilles, l'arbre (une compétence toutes les 3 à 4 min) et l'apparence (tout réaliste vers 1 h 33).
- **Le guichet sent la différence** : les clients du train s'ajoutent à la file. Le joueur embauche, ouvre le 2e comptoir et améliore ses employés : « chaque achat amène le suivant » (DEC-042).

## 2. Carte du village

### 2.1 La zone
- **Repère** : celui de la vallée (`Origin`), en **mètres de la carte** comme `Config/ValleyTemplate` (positions) ; tailles des bâtiments en **studs** (échelle du kit, comme les emplacements B6). Crans d'orientation : 0 = façade vers −Z (vers la gare), 6 = vers −X, 12 = vers +Z (vers la station), 18 = vers +X.
- **Rectangle** : X de −190 à 190, Z de −375 à −125 (380 × 250 m ; les 10 m de chaque côté restent aux crêtes entre vallées). Bord de la carte à z ≈ −520 dans le repère local (terrain écrit jusqu'à ±2 944 studs) : il reste ≈ 145 m de forêt et de relief jusqu'au bord. Mêmes coordonnées pour les 6 vallées (gabarit commun, DEC-011 ; les vallées du nord, tournées de 180°, ont leur village au bord nord).
- **Relief aujourd'hui** (`ValleyTemplate`, bloc RELIEF) : sous z = −120, le fond descend de 25 m sur 170 m (« jupe », pente jusqu'à 22 %), avec le bruit de ±9 m et les crêtes latérales réduites de moitié. **Trop pentu et trop bosselé pour bâtir** : le Lead doit ajouter le village au relief (§2.4).

### 2.2 Terrasses et Grand-Rue
| Terrasse | Z (m) | Hauteur (m, sous le front de neige) | Contenu |
|---|---|---|---|
| Haut du village | −125 à −200 | 0 → −10 (rue à ≈ 13 %) | Porte du village, 3 boutiques, café |
| Place du village | −200 à −236 | −10 (plat) | Fontaine gelée, grand sapin, kiosque ; restaurant, patinoire de part et d'autre |
| Bas du village | −236 à −320 | −10 → −22 (rue à ≈ 12 %) | 3 chalets d'hôtes, auberge, igloos en lisière |
| Quartier de la gare | −320 à −375 | −22 (plat) | Gare, quai, voie ferrée, tunnels |

- **Grand-Rue** : 12 m de large (30 studs), sur l'axe x = 0, de la porte du village (z = −125) à la gare (z ≈ −330). Pente ≤ 13 % (un avatar la monte sans effort ; 205 m ≈ 26 s à la marche de 20 studs/s, 18 s au sprint). Elle s'élargit en place ronde (rayon 18 m) au centre.
- **Bâtiments sur des plates-formes** taillées dans la pente, avec des murets de pierre (kit de l'Art), jamais sur la rue.
- **Lien avec la station** : la porte du village est à 10 m de l'entrée des visiteurs actuelle ((−30 ; −116) et sortie (30 ; −116), `ValleyTemplate`). Les clients du village montent la Grand-Rue puis entrent par la même porte qu'aujourd'hui : **rien ne change au guichet ni aux allées du front de neige**. Point d'apparition (8 ; −78) : la porte du village est à 52 m, la place à 140 m, la gare à ≈ 270 m.
- **Voie ferrée** : fixe (décor de la carte, D2), à z = −358, à −22 m, d'un bord à l'autre de la vallée (x de −185 à 185), avec un **portail de tunnel** de chaque côté, dans la crête qui sépare deux vallées (≈ 15 m de haut à cet endroit). Le train d'un village entre dans un tunnel et ressort de l'autre : chaque village a son propre train, sans lien avec les voisins (D1).

### 2.3 Emplacements et places fixes
Règle (DEC-048, simplifiée) : les **5 grands bâtiments** ont **2 emplacements au choix** (A à gauche de la rue, B à droite) ; leur 1re plaque apparaît **sur les deux** : marcher sur l'une et acheter choisit l'emplacement, l'autre disparaît (même geste que les fondations du grand chalet). Les **petites maisons de la Grand-Rue** (boutiques, café, chalets d'hôtes), la porte, la place et la gare de l'étape 2 et 3 sont à **place fixe** : une rue est une rue, ses façades sont alignées (même logique que les places fixes du guichet et de la buvette). 2⁵ = **32 configurations de village**, toutes harmonieuses.

| Identifiant | Bâtiment | Position (x ; z, m) | Cran | Taille max (studs, L × P) |
|---|---|---|---|---|
| `V_Gate` | Porte du village (arche sur la rue) | (0 ; −130) | 0 | 36 × 8 (rue entièrement dégagée, 2026-12-08) |
| `V_Shop_1` / `V_Shop_2` / `V_Shop_3` | Boutiques | (−20 ; −150) / (20 ; −150) / (−20 ; −175) | 18 / 6 / 18 | 24 × 20 |
| `V_Cafe` | Café du village | (20 ; −180) | 6 | 28 × 22 |
| `V_Rescue` | Poste de secours (façade rouge, pastille à croix blanche sur le toit) | (22 ; −290) | 6 | 24 × 20 |
| `V_Fountain` / `V_Tree` / `V_Bandstand` | Fontaine / grand sapin / kiosque | (0 ; −218) / (−12 ; −206) / (12 ; −230) | 0 | 16 × 16 / 12 × 12 (30 de haut) / 20 × 20 |
| `V_Resto_A` / `V_Resto_B` | Restaurant | (−42 ; −215) / (42 ; −210) | 18 / 6 | 40 × 32 |
| `V_Rink_A` / `V_Rink_B` | Patinoire (glace + chalet des patins) | (−95 ; −215) / (95 ; −215) | 18 / 6 | 72 × 48 |
| `V_Lodge_1` / `V_Lodge_2` / `V_Lodge_3` | Chalets d'hôtes | (−22 ; −262) / (22 ; −262) / (−22 ; −290) | 18 / 6 / 18 | 24 × 24 |
| `V_Inn_A` / `V_Inn_B` | Auberge | (−70 ; −285) / (70 ; −280) | 18 / 6 | 56 × 40 |
| `V_Igloo_A` / `V_Igloo_B` | Village d'igloos (lisière de forêt) | (−140 ; −255) / (140 ; −255) | 18 / 6 | 48 × 40 |
| `V_Station_A` / `V_Station_B` | Gare (quai devant la voie) | (−55 ; −349,8) / (55 ; −349,8) (quai le long de la voie, 2026-12-08) | 12 | 64 × 28 |
| `V_Lights` | 16 lampadaires le long de la Grand-Rue | tous les 25 m, en quinconce | — | 2 × 2 chacun |
| `V_House_1` à `V_House_12` | Maisons endormies (décor fixe, jamais achetées) | (−45 ; −150), (45 ; −160), (−50 ; −180), (50 ; −185), (−48 ; −250), (48 ; −245), (−45 ; −310), (45 ; −305), (−100 ; −300), (100 ; −300), (−110 ; −170), (110 ; −165) | vers la rue | 24 × 24 |

Contrôle des emprises : fait à la main en v1.0, **exécuté en v1.1** par le contrôle 13 de `economy_village_sim.py` (34 emprises, 1 stud = 0,4 m, crans 6 et 18 = largeur le long de Z ; aucun recouvrement, rien sur la Grand-Rue de 12 m ni sur la place ronde de rayon 18 m, hors porte, fontaine, sapin et kiosque prévus). **Poste de secours** `V_Rescue` : (22 ; −290), cran 6 (façade vers la rue), emprise 24 × 20 studs soit 8 m (X) × 9,6 m (Z) : x de 18 à 26, z de −294,8 à −285,2 ; face au chalet d'hôtes 3 (−22 ; −290), qu'il reflète de l'autre côté de la rue ; à plus de 15 m de tout autre bâtiment (chalet d'hôtes 2 à 18 m, maison endormie (45 ; −305) à 15 m, auberge B à 36 m) et à 12 m du bord de la rue (x = 6). À reprendre dans le script de contrôle de `ValleyTemplate` quand le Lead aura posé les valeurs (positions **provisoires**, comme l'altitude du B6).

### 2.4 Plan vu de dessus (1 caractère ≈ 10 m)
```
 z -125  =============[ PORTE ]============= vers le guichet de la station (entrée -30 / sortie +30)
         maison  [Bout.1] | rue | [Bout.2]  maison          maison
 z -175  maison  [Bout.3] | rue | [Café ]   maison
 z -200  [PATINOIRE A] [RESTO A]  ( sapin  FONTAINE  kiosque )  [RESTO B] [PATINOIRE B]
 z -236                    maison  | rue |  maison
 z -260  [IGLOOS A]     [Hôtes 1]  | rue |  [Hôtes 2]                      [IGLOOS B]
 z -290       [AUBERGE A] [Hôtes 3]| rue | [Secours] [AUBERGE B]
 z -320    maison                  | rue |               maison
 z -342          [GARE A] ======= quai ======= [GARE B]
 z -358  tunnel ===================== voie ferrée ======================= tunnel
         x -185                        0                                  x +185
```

### 2.5 Ce que le terrain demande au Lead (D2)
- **Solution définitive conseillée** : ajouter le village au bloc RELIEF (`ValleyTemplate` et `BuildMountain`, contrôle `check_relief_sync.py`) : une fonction de fond « village » (les 4 terrasses et la rue du §2.2) qui remplace la jupe dans le rectangle, bruit nul sur le village + 8 m, crêtes inchangées. Puis **régénérer la carte** dans Studio (`BuildMountain`). C'est une modification du place : **accord du créateur nécessaire** avant de lancer l'outil (règle de sécurité). Les zones existantes (`Building`, `Slope`, `Lift`) et donc toutes les sauvegardes ne bougent pas.
- **Solution d'attente** (comme le replat du sommet) : modeler les terrasses au démarrage du serveur (`FillBlock`, neige dessous, air dessus). Rien n'est sauvegardé. À éviter si possible : 6 villages de 380 × 250 m, c'est beaucoup plus de terrain que le replat du sommet.
- Murets et talus : modèles de l'Art (kit des murets, §9), posés à place fixe avec le village endormi.

## 3. Bâtiments, étapes et plaques

### 3.1 Les 25 plaques (ordre conseillé = index sauvegardé, ne jamais réordonner)
« Clients » = arrivées de clients en plus (en % du flux de la station). « Commerce » = part des clients encaissés qui y achètent × prix (même règle que les petits endroits, CONSTRUCTION_ENCADREE §5.5) ; pour un bâtiment à 2 étapes, la 2e remplace la part et le prix de la 1re.

| N° | Plaque | Étape | Emplacement | Prix | Effet chiffré | Effet visible à l'achat (≤ 10 s) |
|---|---|---|---|---|---|---|
| 1 | Porte du village | 1/1 | fixe | 150 € | Clients +2 % | L'arche sort de la neige, la Grand-Rue se déneige d'un coup de souffle, les premiers clients montent à pied |
| 2 | Gare : quai et abri | 1/3 | A ou B | 400 € | Clients +5 % | Sifflet dans le tunnel, le petit train s'arrête pour la 1re fois, 3 voyageurs descendent et montent la rue |
| 3 | Boutique (souvenirs) | 1/1 | fixe | 500 € | Commerce 25 % × 2,00 € | Enseigne « Boutique » qui s'allume, vitrine, « +2,00 € » au-dessus |
| 4 | Chalet d'hôtes 1 | 1/1 | fixe | 650 € | Clients +3 % | Volets qui s'ouvrent, fumée, une famille sort avec ses skis |
| 5 | Café du village | 1/1 | fixe | 750 € | Commerce 25 % × 2,00 € | Terrasse et parasols, enseigne « Café », deux clients s'attablent |
| 6 | Poste de secours | 1/1 | fixe | 850 € | Patience au guichet +10 s (plafond 80 s au total, §5.4) | Pastille à croix blanche qui s'allume sur le toit rouge, un pisteur sort et salue, « Patience +10 s » au-dessus |
| 7 | Fontaine gelée | 1/1 | fixe | 950 € | Beauté du village +5 | L'eau gèle en stalactites, la place prend vie |
| 8 | Gare : bâtiment voyageurs | 2/3 | (celui de l'étape 1) | 1 100 € | Clients +3 % | Le bâtiment descend en place, salle éclairée, le train amène plus de monde |
| 9 | Patinoire : glace et bordures | 1/2 | A ou B | 1 350 € | Commerce 10 % × 2,50 € ; satisfaction +1 | La glace se forme en un balayage, deux patineurs entrent |
| 10 | Chalet d'hôtes 2 | 1/1 | fixe | 1 450 € | Clients +2 % | Volets, fumée, lumière aux fenêtres |
| 11 | Boutique (sport) | 1/1 | fixe | 1 700 € | Commerce 20 % × 2,50 € | Enseigne « Boutique », skis en vitrine |
| 12 | Grand sapin illuminé | 1/1 | fixe | 1 800 € | Beauté +5 | Guirlandes qui s'allument de bas en haut, étoile au sommet |
| 13 | Restaurant : salle et cuisine | 1/2 | A ou B | 2 100 € | Commerce 10 % × 4,00 € | Sortie de neige, cuisine éclairée, fumée |
| 14 | Gare : horloge, verrière, 3e voiture | 3/3 | — | 2 550 € | Clients +4 % ; beauté +5 (v1.2) | L'horloge sonne, la verrière se pose, le train passe à 3 voitures |
| 15 | Chalet d'hôtes 3 | 1/1 | fixe | 2 700 € | Clients +2 % | Volets, fumée, un couple sort |
| 16 | Auberge : rez et premières chambres | 1/3 | A ou B | 2 900 € | Clients +2 % | Fondations et rez sortent de la neige, échafaudage, lanternes ; l'auberge ouvre pendant les travaux |
| 17 | Kiosque à musique | 1/1 | fixe | 3 050 € | Beauté +5 ; satisfaction +1 | Le kiosque se pose, une musique douce démarre sur la place |
| 18 | Restaurant : terrasse et cheminée | 2/2 | — | 3 300 € | Commerce 20 % × 4,50 € ; beauté +5 (v1.2) | Terrasse chauffée, braseros, plus de couverts |
| 19 | Boutique (fromages et douceurs) | 1/1 | fixe | 3 500 € | Commerce 20 % × 2,50 € | Enseigne « Boutique », étal dehors |
| 20 | Auberge : étage et balcons | 2/3 | — | 3 900 € | Clients +3 % ; beauté +5 (v1.2) | L'étage descend en place, balcons |
| 21 | Patinoire : chalet des patins et guirlandes | 2/2 | — | 4 100 € | Commerce 20 % × 3,00 € ; satisfaction +1 ; beauté +5 (v1.2) | Chalet des patins, guirlandes au-dessus de la glace, plus de patineurs |
| 22 | Éclairage de la Grand-Rue | 1/1 | fixe | 4 600 € | Beauté +5 | 16 lampadaires qui s'allument l'un après l'autre en descendant la rue |
| 23 | Village d'igloos : 3 igloos | 1/2 | A ou B | 4 850 € | Clients +3 % | Trois igloos se montent bloc par bloc, entrées éclairées |
| 24 | Village d'igloos : bar de glace et 2 igloos | 2/2 | — | 5 000 € | Beauté +5 ; satisfaction +1 | Bar de glace bleuté qui s'allume, deux igloos de plus, clients assis sur les peaux |
| 25 | Auberge : toit, enseigne et lumières | 3/3 | — | 5 250 € | Clients +4 % ; beauté +5 (v1.2) | Toit enneigé, enseigne « Auberge », échafaudage retiré ; cinématique de palier « Le village renaît » (8 s) |

Total : **59 450 €**. Village complet : clients **+33 %**, commerces **3,50 € par client encaissé** (sans arbre ni pastille), beauté +50 (v1.2 ; +25 avant), satisfaction +4, patience au guichet +10 s (poste de secours, plafonné à 80 s, §5.4).
**Place du poste de secours (v1.1)** : n° 6, entre le café (750 €) et la fontaine (950 €), à **850 €**. Règle du §4.1 : les prix croissent dans l'ordre de la liste, arrondis à 50 € ; 850 € = 1,05 min de recettes pleines au moment de l'achat (55:56, joueur central), entre le café (0,98) et la fontaine (1,10). Une plaque sans effet d'argent à cet endroit reste dans le rythme (écart de 3,6 min jusqu'à lui, 3,8 min après). L'index sauvegardé de toute plaque après le café augmente de 1 par rapport à la v1.0 (rien n'est encore codé).
Enseignes (DEC-050, aucune marque) : « Gare », « Boutique » (×3, avec un pictogramme différent : souvenirs, skis, fromage), « Café », « Restaurant », « Patinoire », « Auberge ». Le nom du village n'est pas affiché (à proposer par le Narrative si besoin).

### 3.2 Règles des plaques
1. **Même plaque que partout** : dalle carrée 8 × 8 (bâtiments) ou 6 × 6 (fontaine, sapin, kiosque, lampadaires), lueur verte quand l'achat est possible, nom et prix en petit au-dessus, effet en clair (« Gare : quai · 400 € · +5 % clients »). Rester 0,5 s sur la plaque au-delà de 50 € (comme le Réveil).
2. **À l'endroit du bâtiment** (2e test PS5) : la plaque est posée sur l'emplacement, au pied de la façade ; le bâtiment sort là où était la plaque.
3. **3 achats ouverts à la fois** : les 3 prochains de la liste non encore achetés. Chacun montre sa plaque (2 plaques pour une 1re étape à emplacement au choix) ; l'ordre des prix fait que le joueur suit la liste, mais il peut prendre l'un des 3 dans l'ordre qu'il veut. **Jamais plus de 4 plaques visibles** (contrôle 8).
4. **Grands bâtiments en étapes (DEC-060)** : gare et auberge en 3 étapes, patinoire, restaurant et igloos en 2. Échafaudages et tas de matériaux visibles entre deux étapes, retirés à la dernière. **Chaque étape rapporte dès son achat** (l'auberge ouvre ses premières chambres pendant les travaux) : la règle par défaut du GDD (« rapporte à la dernière étape ») est écartée ici, parce qu'un achat sans effet visible casse la satisfaction.
5. **Effet d'achat** : son, pièces et vibration d'un achat ; les éléments au sol sortent de la neige, ceux d'en haut (étage, toit, verrière) descendent en place sur 0,4 s dans une bouffée de neige (même grammaire que le grand chalet). Puis l'**effet vivant** du tableau (train, volets, enseigne, patineurs). Sons : bibliothèque gratuite de Roblox (créateur ProSoundEffects), comme le reste du jeu.
6. **Village endormi qui se réveille** : les 12 maisons de décor rouvrent **une par tranche de 2 plaques** (volets, fumée, fenêtres chaudes), sans achat ni sauvegarde (calculé à partir du nombre de plaques). Maisons réveillées = min(12, plaques ÷ 2, arrondi par le bas) : à 24 plaques, tout le village est allumé (la 25e plaque, l'auberge achevée, n'en réveille pas d'autre).
7. **Ni démolition ni remboursement** (comme le grand chalet, GRAND_CHALET §4.3) : les étapes s'empilent, et le village est une progression, pas un placement. **Déplacer** un grand bâtiment de A à B reste **gratuit** (DEC-051), depuis la carte « Village » du menu « Ma station ».
8. **XP** : chaque plaque donne l'XP d'un nouvel objet (15 % du niveau en cours), sauf les 4 décors de la place et de la rue (5 %, comme une pastille) : **3,35 niveaux** pour tout le village, 8 % des niveaux gagnés entre 40 min et 3 h (contrôle 7).
9. **Menu et HUD** : carte « Village » dans « Ma station » (progression « 7 / 25 », 3 achats ouverts avec leur prix, « Montrer » qui pose la flèche de guidage vers la plaque la moins chère, « Déplacer » pour les 5 grands bâtiments). **Le menu ne vend rien** : on achète sur place. Journal : « Village : 7 / 25 ».

### 3.3 Anti-frustration
- Le village est **sous les yeux** du joueur : la porte est à 52 m du point d'apparition, et les plaques s'allument pendant la cinématique d'ouverture.
- Pas de long trajet : tout est à 275 m au plus du point d'apparition (≈ 24 s au sprint). « Y aller » n'est pas nécessaire ; un point d'apparition « Gare » est reporté (§13).
- Rien ne peut bloquer : aucune plaque ne dépend d'une autre construction que l'étape précédente du même bâtiment.
- Station fermée : le train s'arrête toujours (décor), mais aucun client ne monte et rien n'est encaissé (comme aujourd'hui).

## 4. Prix et minutage

### 4.1 Base et hypothèses
- **Courbe qui fait foi** : la même que le grand chalet (courbe v4 de 0 à 25 min, puis 393 € × (t / 25)^0,9 par minute pour le central ; clients servis 31 × (t / 25)^0,6 par minute).
- **Hypothèse principale, « dans la courbe »** : la courbe centrale est celle d'un joueur qui construit **aussi** le village ; le village est une des sources de sa croissance (avec l'alpha, les pastilles et l'arbre). Les recettes ne changent donc pas, et le grand chalet garde ses temps validés (DEC-059 : 6 h 08). Le joueur central met **30 % de ses recettes dans le village** (et 30 % dans le chalet, 40 % ailleurs).
- **Sensibilité, « au-dessus de la courbe »** (pire cas d'inflation) : l'effet du village s'ajoute à la courbe.
- **Règle de prix** : chaque plaque vaut la part de 30 % gagnée pendant l'écart visé (≈ 2 min au début, 8 min à la fin), arrondie à 50 € ; les prix croissent dans l'ordre de la liste, donc le joueur la suit. Les effets sont réglés pour que les 5 premières plaques qui rapportent soient rentables en moins de 35 min (cible « début de jeu » de l'équilibrage) et toutes en moins de 120 min.

### 4.2 Résultats (exécutés localement le 2026-12-07)
| Profil | Village ouvert | 1re plaque | Village complet | Écart entre achats (moyen, min, max) |
|---|---|---|---|---|
| **Central, 30 %** | 40:26 | **41:15** | **2 h 56** | 5,6 min (2,1 ; 7,9) |
| Central, 50 % | 40:26 | 40:55 | 2 h 17 | 4,0 min (1,3 ; 5,9) |
| **Central, pressé (100 %)** | 40:26 | 40:40 | **1 h 40** | 2,5 min (0,7 ; 3,9) |
| Prudent, 25 % | 41:12 | 42:16 | 3 h 49 | 7,8 min (2,8 ; 11,5) |
| Rapide, 30 % | 39:44 | 40:29 | 2 h 33 | 4,7 min (1,9 ; 6,3) |
| Rapide, pressé (100 %) | 39:44 | 39:57 | 1 h 31 | 2,2 min (0,6 ; 3,3) |

Détail du joueur central (30 %) : porte 41:15 ; gare quai 43:21 ; boutique 45:52 ; chalet d'hôtes 48:58 ; café 52:21 ; **poste de secours 55:56** ; fontaine 59:44 ; gare bâtiment 1 h 03 ; patinoire 1 h 08 ; chalet d'hôtes 1 h 13 ; boutique 1 h 18 ; sapin 1 h 24 ; restaurant 1 h 29 ; horloge de la gare 1 h 36 ; chalet d'hôtes 1 h 43 ; auberge rez 1 h 49 ; kiosque 1 h 56 ; terrasse du restaurant 2 h 03 ; boutique 2 h 10 ; auberge étage 2 h 17 ; chalet des patins 2 h 24 ; éclairage 2 h 32 ; igloos 2 h 40 ; bar de glace 2 h 48 ; auberge achevée 2 h 56. Chaque plaque vaut 0,24 à 2,31 min de recettes pleines au moment de l'achat.

- **Rythme avec le grand chalet** : du déblocage à 3 h, le joueur central (village 30 % + chalet 30 %) fait **30 achats de chalet ou de village**, et n'attend jamais plus de **8 min** entre deux (contrôle : ≤ 10 min). Les compétences de l'arbre (toutes les 3 à 4 min) et les pastilles s'ajoutent entre eux.
- **Dans la courbe** : village complet 2 h 56 (v1.0 : 2 h 54), **chalet complet 6 h 08 (inchangé)**.
- **Au-dessus de la courbe** : village complet 2 h 31, chalet complet **5 h 01** (inchangé) (contrôle : ≥ 5 h). Si la simulation de l'alpha refaite montre que la courbe centrale ne comptait pas le village, il faudra relever les prix des derniers blocs du chalet ou baisser l'effet du village (voir §5.3).
- **Total** : 59 450 € = 20,2 % des recettes centrales cumulées à 3 h 30 (contrôle ≤ 30 %).
- **Rentabilité au moment de l'achat** (central) : porte 12 min, gare 12 min, 1re boutique 21 min, 1er chalet d'hôtes 29 min, café 28 min ; puis 38 à 90 min ; la pire, le chalet des patins, 105 min. Les 4 décors (fontaine, sapin, kiosque, éclairage), le bar de glace et le **poste de secours** ne rapportent pas d'argent dans la simulation (le poste réduit seulement les départs au guichet, effet non compté, prudent) : ils servent la beauté et la satisfaction, et ils restent dans le rythme.
- **Avant / après (poste de secours)** : v1.0 → v1.1, 24 → 25 plaques, 58 600 € → 59 450 € ; central 30 % : complet 2 h 54 → 2 h 56, écart moyen 5,8 → 5,6 min, max 8,0 → 7,9 ; pressé 1 h 39 → 1 h 40 ; chalet 6 h 08 et 5 h 01 inchangés ; XP 3,20 → 3,35 niveaux ; triangles 118 200 → 118 800 ; les 5 premiers écarts (2,1 / 2,5 / 3,1 / 3,4 / 3,6 min) restent ≤ 4 min. Aucun prix existant ne change (Réveil, apparence, chalet, arbre, autres plaques). Effet sur l'arbre de compétences : la branche « Village » s'ouvre au niveau 50, bien après le village ; ouvrir le village à 41 min au lieu de 30 ne change rien (arbre de 128 complet à 7 h 29 dans les deux cas, `skilltree_xp_sim.report("central", village=True)` exécuté avec 30 et 41 min). `VILLAGE_OPENS_MIN` de `skilltree_xp_sim.py` peut passer à 40 pour la cohérence (sans effet).
- **Limites honnêtes** : pas un miroir du serveur. Après 25 min, recettes et clients sont les hypothèses de l'arbre de compétences (à refaire avec la simulation de l'alpha). Les parts de 30 % sont un choix de comportement. L'effet « clients en plus » suppose que le guichet et les employés absorbent le flux (à vérifier par le Lead dans le moteur). Primes, boosts, arbre et pastilles du village ne sont pas comptés. Aucun test en jeu.

## 5. Effets sur la station

### 5.1 Clients en plus (gare, chalets d'hôtes, auberge, igloos, porte)
- Le taux d'arrivée des visiteurs de la station est multiplié par (1 + somme des % du village × (1 + compétence « arrivées du village » de l'arbre, plafond +25 %)). Le village complet donne +33 % (jusqu'à +41 % avec la branche Village de l'arbre au maximum).
- Ces clients passent par le guichet comme les autres : plus de monde dans la file, donc plus de raisons d'embaucher et d'améliorer (DEC-042). Aucun encaissement automatique nouveau (D11).
- Visible : le train amène des voyageurs à chaque arrêt (§6) ; leur nombre affiché suit la part du village dans les arrivées.

### 5.2 Commerces du village (boutiques, café, restaurant, patinoire)
- **Même règle que les petits endroits** (`VisitorRules.SmallSpotSales`, sans hasard) : à chaque client encaissé, chaque commerce construit ajoute sa part à son compteur ; à 1, le client y achète (prix ajouté à son paiement, raison « Customer », même XP par client). Fête : ×2, comme les petits endroits.
- Part maximale 100 ; la compétence « part des boutiques du village » de l'arbre ajoute jusqu'à +12 points (plafond de DEC-047, inchangé). Les pastilles « Améliorations communes » des petits endroits **ne s'appliquent pas** au village (une seule progression par famille).
- Visible : « +2,00 € » au-dessus du commerce, et un figurant visible fait un détour par la vitrine (côté client), comme pour les petits endroits.

### 5.3 Beauté, satisfaction et réputation
- Le village est un **nouveau lieu** pour la note de beauté (GDD §10.3) : fontaine, sapin, kiosque, éclairage (+5 chacun), bar de glace (+5) ; **v1.2 (2026-12-09, relecture QA M2, `BEAUTE_QUI_RAPPORTE.md` §2.6)** : aussi gare (horloge), restaurant (terrasse), auberge (étage, toit), patinoire (guirlandes), +5 chacune, soit **50** pour le village complet ; + 5 par niveau de commerce (`VILLAGE_NIVEAUX.md`) ; Embellir +3 (DEC-070, à coder). ~~Petit décor libre du joueur autorisé au village~~ : **pas au lancement** (non codé ; la beauté du village vient des plaques). Son apport à la beauté de la station est borné à 25 (`BEAUTE_QUI_RAPPORTE.md` §2.3).
- **Satisfaction +1** par patinoire (2 étapes), kiosque et bar de glace (+4 au total), appliquée à chaque client, plafonnée avec les autres sources par le moteur ; elle nourrit la réputation par le lissage existant. Aucun argent compté dans la simulation (chiffres prudents).
- **Garde-fou** : le village complet pèse **47 %** de la croissance des recettes entre 40 min et 3 h (contrôle ≤ 50 %), soit ×1,53 sur les recettes à 3 h : le reste de la croissance doit venir de l'alpha, des pastilles et de l'arbre.

### 5.4 Poste de secours : patience au guichet (v1.1, demande du créateur)
**Comment la patience est calculée aujourd'hui** (lu dans `CrewRules.CounterPatience`, `VisitorService`, `SkillTreeRules.CounterPatienceBonus`, `EconomyProgression`, 2026-12-08) : patience du guichet = **0 (infinie)** tant que personne n'est embauché (DEC-046) ou avec la signature « La file de Steve » (ACC_SB) ; sinon **60 s** (`Patience.AfterHireSeconds`) + **Amabilité** de l'employé (5 pastilles × 10 s = 50 s) + pastilles **Confort de la file** (3 × 10 s = 30 s, ligne `QueueComfort` du guichet) + **arbre** (ACC_02/06/09 et EQU_04/11 = 35 s, plus EVE_11 pendant une Fête ; plafond de l'arbre **40 s**, `Tree.Caps.CounterPatience`). Il n'existe **aucun plafond sur le total** : le maximum actuel est **180 s** (60 + 50 + 30 + 40), et 80 s sont déjà atteints avec 60 s + deux pastilles de confort.

**Sens exact du « plafond 80 s »** (règle la plus simple, proposée au créateur) : le poste de secours ajoute **+10 s à la patience du guichet, sans jamais la faire dépasser 80 s au total**. Formule : `bonus = min(10, max(0, 80 − patience sans le poste))`. Le poste ne retire rien à personne et ne change aucune autre source :

| Patience sans le poste | 60 (1re embauche, rien d'autre) | 65 | 70 | 75 | 80 ou plus | 0 (infinie, avant la 1re embauche) |
|---|---|---|---|---|---|---|
| Avec le poste | **70** | 75 | **80** | 80 | inchangée | infinie (aucun effet) |

- **Pourquoi pas un plafond de 80 s sur toutes les sources** : cela retirerait de la patience déjà achetée (jusqu'à 100 s de moins pour qui a acheté toutes les pastilles) et rendrait inutiles des pastilles et des compétences validées (plafond d'arbre 40 s) : contraire à la règle « un achat ne perd jamais de valeur ».
- **Conséquence à connaître** : le poste n'aide que tant que le guichet est sous 80 s. Un joueur qui a acheté les 3 pastilles Confort de la file (30 s, 180 € au total, achetables dès le début) a déjà 90 s : le poste ne lui apporte **rien** (il reste un bâtiment qui donne de l'XP). Le texte de la plaque dit donc « +10 s de patience, jusqu'à 80 s au total » et le menu affiche l'effet réel du moment (« +0 s, déjà 90 s »). **Alternative sans plafond** : +10 s toujours ajoutés (une ligne de moins dans la règle ; patience maximale 190 s). **Question 5, §12.**
- **Lecture côté Lead** : `VillageService` publie `env.village.counterPatienceSeconds = 10` quand la plaque 6 est possédée (0 sinon) ; `CrewRules.CounterPatience` calcule la somme actuelle, puis ajoute `min(10, max(0, 80 − somme))` seulement si la somme est > 0. Constantes : `RescuePatienceSeconds = 10`, `RescuePatienceCap = 80` (module Config du village). Le client ne reçoit que `PatienceSeconds` (attribut existant), aucune Remote en plus.
- **Fête** : EVE_11 reste dans le plafond d'arbre de 40 s ; le poste s'applique après (même règle de 80 s).
- **Pas d'argent compté** dans la simulation (prudent) : moins de départs au guichet = un peu plus de recettes, non chiffré. Aucun effet en Robux (règle anti pay-to-win).

### 5.5 Ce que le village ne fait pas
Aucun effet en Robux (règle anti pay-to-win). Aucun revenu par seconde (D11). Rien n'exige un autre joueur (D1) ; un visiteur peut se promener dans le village d'un autre joueur, regarder le train, s'asseoir au café, mais ne peut rien acheter ni déplacer. Le collaborateur (D8) est refusé tant que ses permissions n'existent pas (comme le chalet).

## 6. PNJ (DEC-058 : réalistes, sans plaque d'apparence)
| PNJ | Nombre visible (sa vallée) | Comportement | Budget |
|---|---|---|---|
| Voyageurs du train | ≤ 4 par arrêt | Descendent, montent la Grand-Rue vers le guichet, deviennent des figurants normaux | Pris dans les **15 figurants mobiles** de la vallée (TechnicalArchitecture §6, D3), pas en plus |
| Patineurs | ≤ 2 | Boucle fixe sur la glace (chemin précalculé, côté client) | Dans les 15 |
| Clients posés (terrasse du café, restaurant, bar de glace, banc du kiosque) | ≤ 6 | Assis, animation de repos, aucun déplacement | **En plus**, côté client seul, coupés au-delà de 250 studs |
| Habitants aux fenêtres | 0 | Lumière et ombre derrière les rideaux seulement | 0 PNJ |

- Quand le joueur est au village, le client montre les figurants **les plus proches de la caméra** : au plus 6 mobiles au village et le reste sur le front de neige. Le serveur ne simule aucun PNJ en plus (les arrivées sont des taux, comme aujourd'hui).
- Villages des autres vallées : aucun PNJ au-delà de 400 studs.
- Modèles : les visiteurs P9 existants (skieur, enfant, touriste, expert) ; aucun nouveau modèle de PNJ n'est exigé. Un « voyageur avec valise » et un « patineur » sont souhaitables (§9), pas bloquants.
- **Train** : 1 locomotive + 2 voitures (3 après la 3e étape de la gare), animé **côté client**, sans réseau, à partir de l'heure du serveur et du numéro de vallée : un passage toutes les 90 s, arrêt de 12 s si la gare existe, sinon il passe sans s'arrêter (« le train ne s'arrête plus ici depuis trente ans »). Masqué au-delà de 800 studs.

## 7. Sauvegarde : un seul entier, `vg`
- `vg = plaques (bits 0 à 24, bit n−1 = plaque n du §3.1 ; le poste de secours est la plaque 6 = bit 5) + site B des grands bâtiments (bits 25 à 29 : gare, patinoire, restaurant, auberge, igloos) + intro vue (bit 30)`. Au plus 2^31 − 1 = 2 147 483 647 : entier exact en JSON et en `number` Luau (< 2^53) ; c'est aussi le plus grand entier signé de 32 bits (aucun bit de signe utilisé), `bit32` convient.
- **Taille** : `"vg":2147483647,` = **16 octets** au pire (5 + 10 chiffres + la virgule ; 2 147 483 647 a 10 chiffres comme 1 073 741 823, donc rien de plus qu'en v1.0). Le déblocage se lit dans `stats.skiersWelcomed` (déjà sauvegardé, 0 octet). Les maisons réveillées se calculent (nombre de bits), 0 octet. Aucun prix payé (pas de remboursement), aucun compteur de train.
- **XP** : le bit de la plaque **est** le record (posé une seule fois, jamais retiré) : aucun champ en plus. Si le Lead préfère un record `copies.Village` comme pour le chalet, +12 octets.
- **Profil au pire cas** : 15 451 (après le grand chalet, `SaveV8.spec`) + 16 = **15 467 octets** ; 15 479 avec le record d'XP ; **marge ≥ 905** sous 16 384 (contrôle 10, exécuté avec `vg` = 2 147 483 647).
- **Migration** : schéma +1, `vg = 0` (aucun gain rétroactif), garde contre la re-migration comme v10 → v11. Un profil qui a déjà 1 000 clients voit l'intro à sa prochaine arrivée (après la cinématique d'ouverture, jamais pendant).
- **Assainissement** : valeur illisible → 0 ; bits d'index 31 et plus écartés ; une étape sans l'étape précédente du même bâtiment est **gardée** (on ne retire jamais un achat), affichée dans l'ordre et signalée (anomalie `villageOrphan`) ; un bit de site B sans 1re étape du bâtiment est remis à 0.

## 8. Remotes et serveur (proposition pour le Lead)
| Remote | Charge | Débit (rafale / par s) | Contrôles du serveur |
|---|---|---|---|
| `PadBuy` (existante) | plaques `Pad_Village_<n>_<A\|B>` routées par `PadService` vers `VillageService.BuyPad` (comme le chalet) | inchangé | profil chargé ; **sa** vallée ; village ouvert (`skiersWelcomed` ≥ 1 000) ; plaque parmi les 3 achats ouverts ; étape précédente possédée ; site lu dans le nom de la plaque pour une 1re étape à 2 emplacements, sinon ignoré ; personnage à 12 studs de la plaque (mesuré par le serveur) ; prix lu dans la Config ; **état avant argent** (bit posé, débit, bit retiré si le débit échoue) ; XP une fois ; refus en quarantaine ; visiteur et collaborateur refusés |
| `VillageMove` (neuve) | `building` 1..5, `site` 1..2 | 1 / 0,1 | 1re étape possédée ; site différent ; avatars présents déplacés à la sortie ; gratuit ; refus en quarantaine |

- **Pas de Remote pour le déblocage** : le serveur regarde `skiersWelcomed` quand il augmente (au plus 1 fois par seconde), pose le bit « intro vue » et envoie `ProgressEvent` `VillageOpened` ; le client joue la cinématique à la première occasion (jamais pendant une autre). Le client ne peut ni réclamer ni rejouer le déblocage.
- **Pas de Remote pour le train** ni pour les maisons (calculés côté client à partir de `VillageState`).
- **État vers le client** : attribut joueur `VillageState` (= `vg`) ; `ProgressEvent` `VillageOpened`, `VillagePlate` (`count`), `PadsChanged`.
- **Moteur des visiteurs** : `VillageService` calcule une fois par achat ou chargement `env.village = { arrivalsPct, shops = { { kind, sharePoints, priceCents } } }` ; `VisitorRules` multiplie le taux d'arrivée et appelle la même fonction que `SmallSpotSales` sur la liste des commerces. Aucune boucle par image.
- **Config proposée** (structure : Lead ; valeurs : moi) : module `Config/EconomyVillage` ou bloc `Village` dans `EconomyProgression`, centimes entiers ; valeurs = tableau §3.1 (source unique : `tools/validation/economy_village_sim.py`, `PLATES`), `UnlockClients = 1000`, `OpenOffers = 3`, `MaxPlates = 4`, `PlateReachStuds = 12`, `XpPct = 0.15`, `XpPctDecor = 0.05`, `HousesPerPlates = 2` (maisons réveillées = min(12, plaques ÷ 2)). `RescuePatienceSeconds = 10`, `RescuePatienceCap = 80` (patience du poste de secours, §5.4). Contrôles au chargement : 25 plaques au plus (25 bits), prix entiers croissants, étapes dans l'ordre, au plus 3 étapes par bâtiment, 5 bâtiments à 2 sites.

## 9. Commande pour l'Art (art-blender-artist)
Règles : **réaliste dès la 1re étape** (proposition, question 3 du §12 ; budgets de l'Art Bible §23, cartes PBR séparées DEC-033), fenêtres chaudes `#FFB65C`, aucun texte modélisé (enseignes posées par le jeu en SurfaceGui), aucun « ALPIKA ». Les étapes d'un même bâtiment partagent **la même origine** (centre de l'emprise, au sol, façade vers −Z) et **s'ajoutent** sans rien remplacer, comme le grand chalet. Livrer une planche de contrôle par bâtiment à étapes (tous les états, même angle). Repères nommés pour les effets posés par le code (`Smoke_*`, `Steam`, `Sign`, `Lights_*`).

| Modèle | Contenu | Taille (studs) | Triangles | Exemplaires |
|---|---|---|---|---|
| `MET_Village_Gate` | Arche en bois et pierre sur la rue, lanternes | 32 × 8 × 14 | 2 000 | 1 |
| `MET_Village_Station_1` / `_2` / `_3` | Quai, abri / bâtiment voyageurs / horloge, verrière | 64 × 28 | 3 000 / 5 500 / 3 000 | 1 |
| `MET_Village_Train` | Locomotive de montagne + voiture (×2, ×3) | 12 × 40 | 6 000 | 1 |
| `MET_Village_Shop` | Maison-boutique, vitrine, auvent (3 variantes de vitrine) | 24 × 20 | 4 000 | 3 |
| `MET_Village_Cafe` | Café, terrasse, parasols | 28 × 22 | 4 500 | 1 |
| `MET_Village_Rescue` | Poste de secours : bâtiment simple à un niveau, **façade rouge** `Red` #C8282E (secours : rouge signalétique et signe distinctif des services, Art Bible), pastille à croix blanche `#F2F2EE` **sur le toit** (lisible du dessus, repère `Lights_Cross` pour la lumière), traîneau de secours et brancard à l'abri, porte à deux battants ; aucun texte modélisé (enseigne « Secours » posée par le jeu) | 24 × 20 | 3 000 | 1 |
| `MET_Village_Lodge` | Chalet d'hôtes (2 variantes de toit) | 24 × 24 | 4 000 | 3 |
| `MET_Village_Fountain` / `_Tree` / `_Bandstand` | Fontaine gelée / grand sapin à guirlandes / kiosque | 16 × 16 / 12 × 12 × 30 / 20 × 20 | 2 500 / 2 500 / 3 000 | 1 |
| `MET_Village_Resto_1` / `_2` | Salle et cuisine / terrasse et cheminée | 40 × 32 | 5 000 / 2 500 | 1 |
| `MET_Village_Rink_1` / `_2` | Glace et bordures / chalet des patins, guirlandes | 72 × 48 | 2 500 / 3 500 | 1 |
| `MET_Village_Inn_1` / `_2` / `_3` | Rez / étage et balcons / toit, enseigne, lumières | 56 × 40 | 4 500 / 4 000 / 3 500 | 1 |
| `MET_Village_Igloo` / `_IceBar` | Igloo / bar de glace | 10 × 10 / 16 × 12 | 600 / 1 500 | 5 / 1 |
| `MET_Village_StreetLamp` | Lampadaire en fer forgé (planche 77) | 2 × 2 × 10 | 200 | 16 |
| `MET_Village_HouseSleeping` | Maison endormie : volets fermés **et** ouverts (2 états dans le modèle), cheminée | 24 × 24 | 1 800 (v1.0 : 2 000, réduit pour faire place au poste de secours) | 12 |
| `MET_Village_Scaffold` | Échafaudage et tas (réutiliser ceux du grand chalet si possible) | 8 × 4 × 20 | 500 | 4 |
| `MET_Village_TrackTunnel` | Voie (module répété), 2 portails de tunnel, murets de terrasse | — | 3 000 | 1 |

Total d'un village complet : **118 800 triangles** (v1.0 : 118 200 ; + 3 000 pour le poste de secours, − 2 400 sur les 12 maisons endormies de 2 000 à 1 800 ; contrôle 11 : ≤ 120 000, marge 1 200). Souhaitables, non bloquants : PNJ « voyageur avec valise » et « patineur » (budget figurant, 2 000).
Ordre conseillé : gare 1 et train, porte, boutique, chalet d'hôtes, maison endormie (le joueur voit d'abord ça), puis le reste dans l'ordre des plaques (le poste de secours est la 6e).

## 10. Budget de performance (à mesurer par le QA sur PS5 et mobile d'entrée de gamme)
| Poste | Budget proposé |
|---|---|
| Triangles, son village complet | ≤ 120 000 ; un bâtiment à étapes ≤ 13 000 toutes étapes (≈ 1,3 bâtiment de l'Art Bible) |
| Villages des autres vallées | `ModelLevelOfDetail = StreamingMesh` au loin ; train, PNJ, lumières et particules coupés au-delà de 800 / 400 / 300 / 600 studs |
| Pire cas serveur de 6 joueurs | son village (118 800) + 5 villages simplifiés (≈ 15 000 chacun) ≈ **194 000 triangles** de villages à l'écran |
| Instances | dossier `Village` par vallée, ≤ 1 500 instances (séparé du budget de `Station`, ≤ 2 000) ; bâtiments en `ModelStreamingMode = Atomic` |
| Lumières | ≤ 24 PointLight / SpotLight par village, sans ombre, portée ≤ 16 studs |
| Particules | ≤ 8 émetteurs par village (cheminées, braseros, vapeur), ≤ 10 particules/s chacun |
| Sons 3D | 3 sources (train, kiosque, patinoire), portée ≤ 150 studs |
| PNJ | 15 figurants mobiles par vallée (inchangé, D3), dont ≤ 6 au village ; + ≤ 6 posés, côté client |
| Serveur | aucune boucle par image ; effets recalculés à l'achat et au chargement ; `VisitorService` inchangé à 1 ms par tic pour 6 vallées |
| Réseau | train et maisons : 0 octet ; `VillageState` change seulement à l'achat |

Si la mesure PS5 est défavorable : maisons endormies en un seul MeshPart chacune, igloos fusionnés, lumières des villages voisins coupées dès 200 studs.

## 11. Critères d'acceptation (testables)
- [ ] Avant le 1 000e client : le village est endormi (volets clos, rue enneigée), aucune plaque, le train passe sans s'arrêter ; aucune carte « Village » ne vend quoi que ce soit.
- [ ] Au 1 000e client (`skiersWelcomed`), une seule fois : cinématique de 8 s au plus (passable), message d'une ligne, 3 achats ouverts dont la porte à 150 €. Jamais pendant la cinématique d'ouverture ni une autre cinématique.
- [ ] Il n'y a jamais plus de 3 achats ouverts ni plus de 4 plaques visibles ; une 1re étape de gare, patinoire, restaurant, auberge ou igloos montre une plaque sur A et une sur B ; acheter l'une retire l'autre.
- [ ] Chaque achat débite exactement le prix de la Config, pose l'étape sans en remplacer aucune, joue l'effet d'achat puis l'effet vivant du §3.1 en moins de 10 s, et donne l'XP une seule fois.
- [ ] Une requête forgée (plaque non ouverte, étape précédente manquante, trop loin, autre vallée, visiteur, collaborateur, village fermé, site invalide) est refusée sans débit.
- [ ] Avec la gare (étape 1), le taux d'arrivée augmente de 5 % (test Luau de `VisitorRules` avec `env.village.arrivalsPct = 5`) ; avec les 25 plaques, de 33 %.
- [ ] Avec la 1re boutique et 100 clients encaissés : exactement 25 ventes et 50,00 € de plus (même test que les petits endroits) ; pendant la Fête, le double.
- [ ] Les échafaudages d'un bâtiment à étapes sont visibles dès sa 1re étape et retirés à sa dernière.
- [ ] Une maison endormie se réveille toutes les 2 plaques ; à 24 et à 25 plaques, les 12 sont allumées ; après reconnexion, le même nombre.
- [ ] Poste de secours (test Luau de `CrewRules.CounterPatience` avec `env.village.counterPatienceSeconds = 10`) : sans le poste 60 s, avec 70 s ; sans le poste 75 s, avec 80 s ; sans le poste 90 s ou plus, inchangé ; avant la 1re embauche et avec « La file de Steve », patience toujours infinie ; jamais une source existante en moins.
- [ ] Le poste de secours est à (22 ; −290), tourné vers la rue, sans recouvrir un autre bâtiment ni la Grand-Rue ; façade rouge et pastille à croix blanche visibles du dessus.
- [ ] « Déplacer » fait passer un grand bâtiment (toutes ses étapes) de A à B gratuitement ; aucune démolition ni aucun remboursement n'existe au village.
- [ ] Après reconnexion : mêmes plaques, mêmes sites, intro non rejouée ; profil au pire cas ≤ 16 384 octets (test de taille du Lead, 25 plaques, 5 sites B, intro, `vg` = 2 147 483 647).
- [ ] Un autre joueur peut se promener dans le village, voir le train et s'asseoir, mais ne peut ni acheter ni déplacer.
- [ ] Mesure QA sur PS5 avec 6 joueurs et 6 villages complets : 60 images par seconde tenues sur la place, sinon le repli du §10 est appliqué.
- [ ] `economy_village_sim.py` passe (28 contrôles) après tout changement de prix, d'effet ou d'ordre.

## 12. Questions pour le créateur (les 4 premières **validées** le 2026-12-07, DEC-062 ; la 5e est nouvelle, v1.1)
1. **Déblocage au 1 000e client, vers 40 min** (au lieu de 20 à 30 min, DEC-043) ? Le village tombe alors entre la découverte du site du chalet (34 min) et ses fondations (50 min), au lieu de s'empiler avec le télésiège de Steve. **Recommandation : oui.**
2. **Durée : village complet vers 3 h** de jeu pour le joueur central (1 h 40 pour un joueur pressé), 25 plaques de 150 € à 5 250 € (v1.1 ; 24 en v1.0), un achat toutes les 2 à 8 min ? **Recommandation : oui** (le grand chalet, lui, reste l'objectif long jusqu'à 6 h).
3. **Village réaliste dès la 1re étape**, sans plaques « Apparence » (comme le grand chalet) ? Avec les 3 paliers de DEC-056, il faudrait 3 versions de chaque modèle et jusqu'à 48 plaques de plus : le contraire de « simplifié au maximum ». **Recommandation : oui, réaliste tout de suite.**
4. **Village endormi visible dès le début** (maisons aux volets clos, rue enneigée, train qui passe sans s'arrêter), qui se réveille maison par maison au fil des plaques ? Il donne envie d'y aller, colle à l'histoire de Steve (D13 : la vallée démarre avec les vestiges) et ne coûte aucun octet. **Recommandation : oui** (le Narrative relit la cohérence avec le chapitre 1).
5. **Poste de secours : que veut dire « plafond 80 s » ?** Aujourd'hui rien ne plafonne la patience totale du guichet : 60 s + Amabilité (50 s) + pastilles Confort de la file (30 s, 180 € au total) + arbre (40 s) = jusqu'à 180 s. **Recommandation (appliquée dans cette spec)** : le poste ajoute +10 s mais ne fait jamais dépasser 80 s au total ; il ne retire rien aux autres sources. **Mais** : un joueur qui a les 3 pastilles Confort (90 s) ne gagne rien avec le poste. Si tu veux que le poste serve à tout le monde, il faut abandonner le plafond (+10 s toujours, maximum 190 s) ; si tu veux un vrai plafond de 80 s sur tout, il faut réduire des pastilles et des compétences déjà validées (non recommandé).

Points tranchables par le Studio Director (pas des questions pour le créateur) :
- **Café du village et DEC-051 / DEC-052** (« pas de café neuf », « la buvette est le seul café jusqu'à l'alpha ») : ces décisions portaient sur le front de neige et la cinématique du carnet. Le café du village est un autre genre (`VillageCafe`), voulu par le créateur (enseigne « Café »). Proposé : préciser DEC-052 en « seul café du front de neige ».
- **Auberge du village et hôtel de l'alpha** : l'hôtel de l'alpha (emplacements `Hotel_A` / `Hotel_B` du front de neige) reste ; l'auberge du village est une autre construction (planche 45, « hôtel standard », plus simple). Si le créateur trouve qu'il y a doublon, l'hôtel de l'alpha peut devenir le « grand hôtel de luxe » (planche 11).
- **Accord pour modifier la carte** (§2.5) : régénérer la carte avec le relief du village est une modification du place.
- **Places fixes des petites maisons** de la Grand-Rue (§2.3) : écart assumé à la lettre de DEC-048 pour garder au plus 4 plaques visibles.

## 13. Reporté (hors de cette étape)
- Point d'apparition « Gare » ; patiner soi-même sur la glace ; monter dans le train (trajet jusqu'au massif) ; marché de Noël et Fêtes du village ; habitants nommés et missions du village ; nom du village affiché ; navette village-pistes (déjà une compétence de l'arbre, VIL-08) ; décoration intérieure ; mode photo du village. Thèmes en Robux : rien n'est conçu sans le feu vert écrit du propriétaire (DEC-009).

## 14. Ce que ça demande aux autres (ordre proposé)
1. **Créateur** : répondre aux 4 questions du §12 ; accord pour régénérer la carte (§2.5).
2. **Lead** : relief du village (bloc RELIEF, puis `BuildMountain`), Config, sauvegarde `vg` (schéma +1), `VillageService`, routage `PadBuy`, `VillageMove`, branchement `env.village` dans `VisitorRules`, script de contrôle des emprises (§2.3).
3. **Art** : modèles du §9, dans l'ordre conseillé, avec les planches de contrôle des étapes.
4. **UI/UX** : carte « Village » de « Ma station », textes des plaques, ligne du journal, effets d'achat et effets vivants avec le Lead.
5. **Narrative** : cinématique d'ouverture du village et cinématique « Le village renaît » (8 s chacune), réplique de Marcel, message du 1 000e client, cohérence du village endormi avec le chapitre 1.
6. **QA** : sécurité de la voie `PadBuy` du village et de `VillageMove`, taille du profil, performance des 6 villages sur PS5 et mobile.
7. **Économie (moi)** : reporter les valeurs dans la Config dès que le Lead a posé la structure ; refaire la simulation avec la simulation de l'alpha (courbe « dans » ou « au-dessus ») ; GDD : ajouter le village dans la table du §0 une fois la spec validée.

## 15. Journal
- **v1.1 (2026-12-08)** : **poste de secours** (demande du créateur) : 25e plaque, n° 6 de la liste, 850 €, place fixe (22 ; −290), cran 6, 24 × 20 studs ; effet : patience du guichet +10 s, plafond 80 s au total (§5.4) ; `vg` passe à 25 plaques (bits 0 à 24), sites B 25 à 29, intro 30 (max 2 147 483 647, 16 octets, marge 905) ; total 59 450 € ; central 30 % complet 2 h 56, pressé 1 h 40 ; `MET_Village_Rescue` 3 000 triangles, maisons endormies 2 000 → 1 800, total 118 800 ; simulation passée à 28 contrôles (patience, emprises), tous passent ; question 5 au créateur.
- **v1.0 (2026-12-07)** : spec initiale. 24 plaques, de 150 € à 5 250 € (58 600 €) ; déblocage au 1 000e client (≈ 40 min) ; central 30 % : village complet 2 h 54 ; pressé : 1 h 39 ; effet complet +33 % de clients et 3,50 € par client ; sauvegarde `vg` de 16 octets ; simulation de 25 contrôles, tous passent.
