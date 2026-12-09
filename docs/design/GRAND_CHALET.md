# Grand chalet du sommet, construit bloc par bloc (D9, DEC-056, DEC-057, DEC-059, DEC-060)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, sauvegarde, Remotes), art-blender-artist (modèles), ui-ux (plaques, menu, HUD) · Dernière mise à jour : 2026-12-07 · Statut : **validée, v1.1** (DEC-059 : validée par le créateur, chalet complet vers 6 h ; le développement peut commencer)
Cadre : D9 (argent du jeu seulement, avantages modestes, site du sommet secret jusqu'à sa découverte), D1 (jouable seul), D2 (terrain fixe fait main), D11 (argent des clients), D12 et DEC-043 (cinématique de palier de 8 s au plus, rythme constant), DEC-050 (plaques carrées), DEC-051 (emplacements), DEC-056 et sa précision (le grand chalet est réaliste dès l'étape 1, pas de plaque « Apparence »), DEC-057 (le grand chalet est avancé avant l'alpha, juste après les PNJ), **DEC-059** (spec validée, ~6 h, aucun prérequis, indice de Marcel et 1er bloc vers 50 min acceptés), **DEC-060** (construction par étapes, une plaque par étape, chantier visible). Audit, section « Chalets personnels d'altitude ».
Références visuelles (elles priment sur `chalet_01` à `chalet_04`) : `assets/references/objets/74_grand-chalet-final.jpg` (version finale), `75_grand-chalet-etapes.jpg` (6 étapes), `76_grand-chalet-interieur.jpg` (intérieur). Mobilier : `55_kit-mobilier-chalet.jpg`. Les planches portent « ALPIKA » : ce nom n'apparaît jamais dans le jeu (DEC-050).
Simulation : `PYTHONPATH=tools/validation py -3 -X utf8 tools/validation/economy_grand_chalet_sim.py` (exécutée le 2026-12-07 avec les prix v1.1 : **25 contrôles sur 25 passent** ; essai de mutation : remettre la suite à 80 000 € ou la charpente à 20 000 € fait échouer 4 contrôles).

## 0. En bref
- **11 blocs** tirés des 6 étapes de la planche 75 : 7 blocs de **gros œuvre** (le « tronc », l'un après l'autre) et 4 **aménagements** (terrasse, bain nordique, salon, suite VIP). Chaque bloc est un modèle réaliste qui **s'ajoute** aux précédents, sans rien remplacer. Les échafaudages et les tas de bois et de pierres restent visibles pendant le chantier et partent avec le dernier bloc du tronc.
- **Le site est secret** (D9) : un sentier balisé de vieux jalons part de la gare du haut du télésiège de Steve, une fois celui-ci réparé (≈ 26 min). Au bout, la « pierre de Steve » : s'en approcher suffit pour **découvrir** le site (aucun bouton). Puis une cinématique de 8 s, et les plaques apparaissent.
- **Achat par plaque au sol**, là où le bloc apparaît. **Deux plaques au plus** : le prochain bloc du gros œuvre et l'aménagement ouvert le moins cher. **Ni démolition ni remboursement** (§4.3).
- **Prix** (v1.1, DEC-059) : de 3 000 € à 42 000 €, **255 000 € au total**. Joueur central : **1er bloc à 50 min**, un bloc toutes les **30 à 33 min**, **chalet complet vers 6 h 08** de jeu. Joueur pressé (tout l'argent dans le chalet) : 1er bloc à 34 min, complet vers **3 h 17**.
- **Aucun prérequis** (DEC-059) : ni la cabane ni le refuge ne sont exigés. Seule la réparation du télésiège de Steve ouvre le sentier.
- **Avantages modestes** : point d'apparition au sommet, longue-vue du belvédère, soirée au salon (+3 de réputation par jour), plafond hors ligne de 2 h à 2 h 30, suite VIP louée (un hôte toutes les 40 min, soit 2,5 % des recettes). Luge privée, score de chaleur, mode photo avant / après et missions VIP sont **reportés après l'alpha**.
- **Sauvegarde** : un seul entier (blocs, site, découverte, jour de la dernière soirée), **16 octets** au pire. Le profil passe de 15 425 à 15 441 octets (marge de 943 sous 16 384).

## 1. Découpage en blocs

### 1.1 Les 11 blocs (ordre conseillé, celui que suit le joueur central)
Tailles en studs : L (axe X, largeur de la façade) × P (axe Z, profondeur) × H (axe Y), dans le repère du chalet (§6.1). L'emprise de l'emplacement est de 64 × 48 (`Summit_A` et `Summit_B`, CONSTRUCTION_ENCADREE §3.3).

| N° | Bloc | Étape de la planche 75 | Type | Plaque visible après | Taille (studs) | Effet visible | Débloque | Prix |
|---|---|---|---|---|---|---|---|---|
| 1 | Fondations en pierre | 1 | tronc | découverte du site | 44 × 36 × 6 | Murs de pierre à mi-hauteur, escalier d'entrée, dalle. Échafaudage d'angle, tas de pierres et de rondins. | Rien. Le site devient « ton chantier » (le choix A ou B est fait). | 3 000 € |
| 2 | Plancher et charpente | 2 | tronc | bloc 1 | 44 × 30 × 40 | Le rez en pierre se complète (portes et fenêtres cintrées). Plancher, poteaux, poutres et chevrons jusqu'au faîtage : la silhouette du chalet se voit de la vallée. | Rien | 9 000 € |
| 3 | Murs du rez-de-chaussée et entrée | 3 | tronc | bloc 2 | 46 × 36 × 18 | Murs en madriers du 1er niveau de bois, fenêtres à petits carreaux éclairées, **entrée monumentale couverte** avec deux lanternes et deux petits sapins en pot. | **Porte ouverte** : le chalet se visite. **Point d'apparition « Sommet »**. | 12 000 € |
| 4 | Terrasse et belvédère | 6 (terrasse) | annexe | bloc 3 | 60 × 15 × 7 | Grande terrasse en bois sur piliers de pierre, devant la façade, balustrade ; à gauche, le **belvédère** : banc et longue-vue au bord du vide. | **Longue-vue** (vue de toute la station, §5) | 16 000 € |
| 5 | Étages et balcons | 4 | tronc | bloc 3 | 50 × 36 × 16 | Deux niveaux de bois (étage et combles habitables), **balcons sculptés** en façade et sur les côtés. | Rien | 20 000 € |
| 6 | Toit enneigé | 5 (toit) | tronc | bloc 5 | 54 × 38 × 14 | Toit principal à deux pans et toits des ailes, débords, neige épaisse et stalactites. Le chalet est fermé. | Rien | 24 000 € |
| 7 | Bain nordique | 6 (bain) | annexe | blocs 4 et 6 | 12 × 10 × 5 | Cuve en bois sur la terrasse, marches, vapeur. | Rien en jeu (on peut s'y asseoir) | 27 000 € |
| 8 | Deux cheminées de pierre | 5 (cheminées) | tronc | bloc 6 | 2 × (5 × 5 × 14) | Deux cheminées de pierre ; **fumée visible de toute la vallée**. | Rien en jeu (repère de loin) | 30 000 € |
| 9 | Salon | intérieur (planche 76) | annexe | bloc 8 | 40 × 26 × 21 (intérieur) | Pièce à double hauteur : cheminée de pierre, canapés de cuir, table basse, tapis, **lustre**, mur des trophées. | **Soirée au chalet** (+3 de réputation par jour), **salle des trophées** | 34 000 € |
| 10 | Grande baie vitrée et lumières | 6 (fini et éclairé) | tronc | bloc 8 | 18 × 2 × 23 (baie) + lumières | **Grande baie centrale** sur deux niveaux, guirlandes des balcons, lanternes et fenêtres allumées. **Échafaudages et tas retirés** : chalet achevé, cinématique de palier. | **Plafond hors ligne 2 h → 2 h 30** | 38 000 € |
| 11 | Mezzanine et suite VIP | intérieur (planche 76) | annexe | blocs 9 et 10 | 40 × 14 × 12 (intérieur) | Mezzanine à balustrade sculptée au-dessus du salon, suite (lit, coin lecture, fauteuil, lanterne) vue à travers la baie. | **Suite VIP louée** (un hôte toutes les 40 min) | 42 000 € |

Total : **255 000 €** (v1.0 : 425 000 €). Tronc : blocs 1, 2, 3, 5, 6, 8, 10. Aménagements : blocs 4, 7, 9, 11.

### 1.2 Pourquoi 11 blocs et pas 6
- **Le rythme** : sur les mêmes ~6 h, 6 étapes donneraient un achat toutes les 60 à 65 min environ pour le joueur central. Avec 11, c'est un toutes les **30 à 33 min**, et le joueur a souvent un 2e objectif en vue.
- **Lien avec DEC-060** (une plaque par étape, chantier visible) : chaque bloc est une étape achetée sur sa propre plaque, posée au chantier. Le grand chalet est le premier grand bâtiment construit ainsi ; il a plus d'étapes que les grands bâtiments à venir (2 ou 3), parce qu'il est l'objectif long du jeu.
- **Les découpes suivent la planche** : l'étape 5 « toit et cheminées » devient 2 blocs (le toit ferme le chalet, puis la fumée s'allume : deux moments différents). L'étape 6 « fini et éclairé » devient 3 blocs : terrasse, bain nordique, baie et lumières. L'intérieur de la planche 76 donne 2 blocs : le salon au rez, la mezzanine et la suite au-dessus.
- **Chaque étape intermédiaire se lit comme un vrai chantier** (planche 75), jamais comme un chalet coupé. Les murs se posent entre les poteaux de la charpente. Le toit se pose sur les chevrons. La baie remplit le pignon déjà charpenté. Rien n'est remplacé.

### 1.3 Plan vu de dessus (repère du chalet, façade vers −Z, 1 caractère ≈ 4 studs)
```
 Z +24  +----------------------------------------------------------------+
        |        [ corps du chalet 44 x 30 : fondations, charpente,       |
        |          rez, étages, toit ; salon et mezzanine dedans ]        |
        |    c1                                              c2           |   c1, c2 : cheminées
 Z  -9  |   ....[ porche ]....                                            |
        | [belvédère]  terrasse 60 x 15 sur piliers  [ bain nordique ]    |
 Z -24  +--P1------------------P2--------------------------------------+
        X -32                        0                               +32
```
P1 = plaque du gros œuvre (au pied de l'escalier, à gauche du porche) ; P2 = plaque d'aménagement (à droite du porche, au bord de la terrasse ou de l'emplacement du bloc). Le Lead fixe les points exacts avec la géométrie (comme pour les autres emplacements).

## 2. Déblocage : le site secret du sommet

### 2.1 La règle (D9 respectée)
Avant la découverte, **rien ne signale le chalet** : pas de plaque, pas de carte dans le menu Construire, pas de flèche, pas de marque sur la carte. Le joueur le trouve en explorant.

### 2.2 Version simple à jouer à la manette
1. **Le sentier s'ouvre avec le télésiège de Steve** (3 sections réparées, ≈ 26 min au parcours conseillé). Le portillon de la gare du haut, fermé par une chaîne, s'ouvre à la dernière section. C'est le « haut palier » de D9, rendu visible dans le monde : on ne monte pas tant que la remontée de Steve est en ruine.
2. **Un sentier balisé** d'environ 20 vieux jalons de bois à tête rouge monte de la gare du haut (≈ −125 ; 330 m) jusqu'au replat du sommet (≈ 0 ; 505 m) par un couloir doux dans le mur du cirque. Il fait environ 215 m (≈ 35 s de marche), avec une pente faible, 10 studs de large au moins, **sans saut ni passage de précision** : le stick suffit. Les jalons se voient depuis les pistes et invitent à monter.
3. **La pierre de Steve** (cairn) entre les deux emplacements : s'en approcher à **15 studs** suffit. Il n'y a aucun bouton à presser. La découverte compte seulement dans **sa propre vallée** (les 6 vallées ont le même relief).
4. **Découverte** : une cinématique de palier de **8 s** (DEC-043), passable. La caméra part de la pierre, balaie toute la vallée en contrebas, puis revient sur les deux emplacements, où les plaques des fondations s'allument. Ensuite, un message d'une ligne pendant 4 s (DEC-056) : « Le replat de Steve : ton grand chalet peut naître ici. » Le journal reçoit la ligne « Grand chalet : 0 / 11 ».
5. **Après la découverte, « Y aller »** : dans le menu « Ma station », la carte « Grand chalet » propose « Y aller » (Croix), avec un fondu de 1 s vers le replat. Sur le replat, un poteau indicateur propose « Redescendre » (Carré). Ce trajet ne fonctionne que dans sa propre vallée. Il est nécessaire, car on achète sur place. La luge privée viendra plus tard (§5.2).

### 2.3 Anti-frustration (sans trahir le secret)
- Si le site n'est pas découvert **20 min de jeu après l'ouverture du sentier**, Marcel dit une seule fois une réplique d'une ligne (4 s) : « Steve montait souvent au-dessus de la gare du haut. Il disait que la plus belle vue de la vallée était là-haut. » Il n'y a ni flèche ni carte, et il faut toujours explorer. **Accepté par le créateur (DEC-059)** : compatible avec « secret jusqu'à sa découverte ».
- Le sentier ne fait jamais tomber : un bord en neige douce ramène vers le sentier, sans dégât.
- Un visiteur dans la vallée d'un autre joueur peut monter voir le chalet de son hôte (D1), mais il ne découvre rien pour lui-même.

### 2.4 Points à signaler
- **Ordre des 3 chalets de D9** (cabane, refuge, grand chalet, « chacun plus haut et un peu plus utile que le précédent ») : avec DEC-057, le grand chalet arrive **avant** la cabane (alpha) et le refuge (chapitre 8 d'une histoire **non obligatoire**, D13). **Décision du créateur (DEC-059) : aucun prérequis.** Ni la cabane ni le refuge ne sont exigés ; seule la réparation du télésiège de Steve ouvre le sentier. Les trois chalets restent trois objectifs distincts, chacun plus haut sur la montagne ; seul l'ordre dans le temps change.
- **Terrain** : le replat du sommet et le sentier sont **hors du gabarit actuel**, au-dessus du mur du cirque (CONSTRUCTION_ENCADREE §8, point 4). D2 le permet (terrain fixe fait main), mais c'est un chantier du Lead (bloc RELIEF de `ValleyTemplate` et `BuildMountain`). Il faut le prévoir avant les modèles.

## 3. Prix et minutage

### 3.1 Base
- **La courbe qui fait foi** : recettes des skieurs de la courbe v4 de 0 à 25 min, puis 393 € × (t / 25)^0,9 par minute (scénario central de `skilltree_xp_sim.py`, utilisé aussi par `economy_visual_tiers_sim.py` et `economy_progression_check.py`). Repères du central : 26 700 € gagnés à 1 h, 219 000 € à 3 h, 821 000 € à 6 h, 1,42 M€ à 8 h. La simulation de `PHASE4_ALPHA_SPEC` (42 500 € à 3 h) date d'avant la refonte et ne sert pas ici.
- **Hypothèses du joueur** : le sentier s'ouvre à 26 min. Le joueur central découvre le site 8 min plus tard (34 min), puis met **30 % de ses recettes** dans le chalet ; le reste va à la station (alpha, village, apparence). Le joueur **pressé** monte tout de suite (28 min) et met **100 %** dans le chalet : c'est le chalet le plus rapide possible avec la courbe centrale. Primes, boosts et suite VIP ne sont pas comptés (chiffres prudents).
- **Règle de prix** (v1.1) : le 1er bloc reste à **3 000 €** (4 min de recettes, il doit tomber en fin de 1re grande session, vers 50 min). Ensuite, chaque bloc vaut **8 à 10 min de recettes** du joueur central au moment où il l'achète, soit environ **30 min** de sa part de 30 %. Les prix croissent donc avec la courbe : le rythme reste constant (DEC-043). Prix arrondis au millier d'euros.
- **Comment les prix ont été recalés** : pour chaque bloc, l'argent que le joueur central met de côté (30 %) sur 31 min, à partir de la fondation (49:58), puis arrondi. La durée totale visée vient de la réponse du créateur (« 6h », DEC-059).

### 3.2 Résultats (exécutés localement le 2026-12-07, prix v1.1)

| Profil | Site découvert | 1er bloc | Chalet complet | Écart entre blocs (moyen, min, max) |
|---|---|---|---|---|
| **Central, 30 %** | 34:00 | **49:58** | **6 h 08** | 32 min (30, 33) |
| Central, 50 % | 34:00 | 44:12 | 4 h 42 | 24 min (22, 25) |
| **Central, pressé (100 %)** | 28:00 | **34:16** | **3 h 17** | 16 min (14, 17) |
| Prudent, 25 % | 51:00 (indice de Marcel) | 1 h 07 | 8 h 50 | 46 min (38, 52) |
| Rapide, 30 % | 30:00 | 46:02 | 4 h 58 | 25 min (24, 29) |
| Rapide, pressé (100 %) | 28:00 | 34:01 | 2 h 49 | 14 min (13, 14) |

Détail du joueur central (30 %) : fondations 49:58 ; charpente 1 h 21 ; rez 1 h 51 ; terrasse 2 h 23 ; étages 2 h 55 ; toit 3 h 27 ; bain 3 h 59 ; cheminées 4 h 31 ; salon 5 h 03 ; baie et lumières 5 h 35 ; suite 6 h 08. **Le joueur central suit exactement l'ordre conseillé.** Quand deux plaques sont visibles, l'aménagement est toujours moins cher que le bloc du gros œuvre.

Détail du joueur pressé (100 %) : fondations 34:16 ; charpente 48:46 ; rez 1 h 03 ; terrasse 1 h 19 ; étages 1 h 35 ; toit 1 h 52 ; bain 2 h 09 ; cheminées 2 h 25 ; salon 2 h 42 ; baie et lumières 2 h 59 ; suite 3 h 17.

- **Fin de la 1re grande session** : les fondations tombent entre 34 min (pressé) et 1 h 07 (prudent). Le joueur part avec un chantier ouvert au sommet et une raison de revenir.
- **Au-delà** : le chalet occupe le joueur central sur **4 sessions environ** (6 h). Il absorbe 30 % de ses recettes de 34 min à 6 h 08 (**31 %** du total gagné à 6 h, contrôle ≤ 35 %). C'est la « dépense utile » de l'audit contre l'argent qui s'accumule.
- **Jamais de long désert** : le chalet n'est pas le seul achat. Les pastilles, l'arbre (un achat toutes les 3,0 à 3,7 min) et l'apparence continuent entre deux blocs. Le pire bloc vaut 13 min de recettes pleines au moment où sa plaque apparaît (contrôle ≤ 20). Une ligne du HUD montre l'épargne vers la plaque la moins chère (§4.1).
- **Simulation avant / après** (v1.0 → v1.1, même script, ligne « Avant / après » de la sortie) : total 425 000 € → 255 000 € ; central 30 % : 1er bloc 49:58 → 49:58, complet 8 h 01 → **6 h 08** ; pressé : 34:16 → 34:16, complet 4 h 16 → **3 h 17** ; prudent : 11 h 52 → 8 h 50 ; rapide 30 % : 6 h 20 → 4 h 58 ; rapide pressé : 3 h 35 → 2 h 49. Le 1er bloc ne bouge pas (3 000 € gardés). Aucun autre prix du jeu ne change. Le Réveil, le carnet (12:41) et le chapitre 2 sont intacts, car aucune plaque n'apparaît avant 26 min (contrôle 1).
- **Contrôles recalés** (v1.1) : central complet entre 5 h 30 et 6 h 30 (avant : 6 h à 10 h) ; 1er bloc entre 45 et 55 min (avant : 40 à 60) ; pressé complet entre 3 h et 3 h 40 (avant : pas avant 3 h) ; prudent avant 10 h (avant : 15 h) ; écart entre deux blocs entre 25 et 40 min, rapport max / min ≤ 1,5 (avant : ≤ 60 min et ≤ 2,5) ; total ≤ 35 % des recettes centrales à 6 h (avant : à 8 h) ; rentabilité de la suite VIP ≥ 6 h, c'est-à-dire au moins le temps de construire tout le chalet (avant : ≥ 8 h).
- **Limites honnêtes** : ce n'est **pas un miroir du serveur**. Après 25 min, les recettes sont les hypothèses de l'arbre de compétences (à refaire avec la simulation de l'alpha). La part de 30 % est un choix de comportement, pas une mesure. Le temps de marche jusqu'au sommet est estimé, pas mesuré. Aucun test en jeu.

## 4. Achat par plaque

### 4.1 Règles
- **Plaques 8 × 8** (`MET_Pad_Work`, DEC-050, lueur verte quand le joueur peut payer), posées **au sol, là où le bloc apparaît**, hors des passages. P1 sert au gros œuvre (pied de l'escalier) ; P2 sert aux aménagements (bord de la terrasse, ou au pied du bloc pour l'intérieur : P2 est alors dans le salon).
- **Avant le 1er bloc** : une plaque « Fondations · 3 000 € » sur **chaque emplacement** (A et B, soit 2 plaques). Acheter l'une choisit le site ; l'autre disparaît.
- **Ensuite, deux plaques au plus** : le prochain bloc du gros œuvre, et l'aménagement ouvert **le moins cher**.
- **Achat** : comme une plaque du Réveil (Carré sur la plaque, maintien de 0,5 s puisque le prix dépasse 50 €). Le bloc apparaît avec le son, les pièces et la vibration d'un achat : les blocs au sol (fondations, terrasse, bain) sortent de la neige ; ceux d'en haut (charpente, étages, toit, cheminées, baie) descendent en place sur 0,4 s dans une bouffée de neige ; ceux de l'intérieur apparaissent en fondu avec leurs lumières. Effets fins : UI/UX et Lead.
- **Au-dessus de chaque plaque**, en petit : nom, prix, et ce que le bloc débloque (« Toit enneigé · 24 000 € » ; « Salon · 34 000 € · Soirées au chalet »).
- **Menu « Ma station »**, carte « Grand chalet » : progression (« 4 / 11 »), les 2 plaques visibles et leur prix, « Y aller ». **Le menu ne vend rien** : on achète sur place (comme l'apparence, PALIERS_VISUELS §2.1).
- **HUD** : une ligne d'objectif long, « Grand chalet : 9 400 / 16 000 € », qui suit la plaque la moins chère. UI/UX décide si elle reste affichée ou n'apparaît qu'au sommet et dans le journal.
- **XP** : chaque bloc donne l'XP d'un nouvel objet (15 % du niveau en cours, record par bloc), soit 1,65 niveau pour tout le chalet.
- **Déplacer** : le chalet peut passer de A à B gratuitement depuis le menu (cohérent avec DEC-051, « rien n'est définitif »). Le déplacement est refusé pendant une cinématique, et un avatar présent est déplacé à la sortie.

### 4.2 Pas de chalet sans les blocs, pas de blocs dans le désordre
Le serveur refuse un bloc dont les prérequis ne sont pas possédés et une plaque qui n'est pas parmi les 2 visibles. La version visée est toujours la seule proposée.

### 4.3 Ni démolition ni remboursement : pourquoi
1. **Le chalet est la dépense utile du jeu** (audit) : il retire l'argent accumulé de l'économie. S'il était remboursable, il deviendrait un compte d'épargne sans coût, et l'inflation qu'il doit limiter reviendrait.
2. **Les blocs s'emboîtent** : retirer un bloc du milieu (le toit, par exemple) casserait tous ceux qui sont posés dessus. Il faudrait des règles de démolition en cascade, des prix payés à garder et un plafond de remboursement par bloc (DEC-055). C'est du code et des octets en plus pour un geste que personne ne demande.
3. **Cohérence** : la cabane de l'alpha n'est pas démolissable non plus (PHASE4_ALPHA_SPEC, point 7). Le chalet ne paie aucune prime, pour la même raison (une prime le rendrait moins cher qu'affiché).
4. **Ce qui reste libre** : le choix A ou B (déplacement gratuit, §4.1), et plus tard la décoration intérieure (après l'alpha).

## 5. Avantages (modestes, argent du jeu seulement)

### 5.1 Retenus pour cette étape
| Bloc | Avantage | Valeur | Pourquoi c'est modeste |
|---|---|---|---|
| Découverte | « Y aller » et « Redescendre » | fondu de 1 s, délai de 10 s entre deux trajets, seulement dans sa vallée | Confort nécessaire, car on achète sur place |
| 3. Rez et entrée | Le chalet se visite ; point d'apparition « Sommet » (en plus de « Front de neige » et, plus tard, « Cabane ») | — | Confort |
| 4. Terrasse et belvédère | Longue-vue : la caméra survole toute la station depuis le belvédère (client seul) | zoom ×3, 1 s pour entrer et sortir | Regarder, rien de plus |
| 9. Salon | **Soirée au chalet** : au coin du feu (Carré), 60 s d'ambiance avec Marcel et deux habitués ; la station gagne **+3 de réputation** (plafond 100) | **une soirée par jour** (jour UTC du serveur, comme la Fête) ; jouable seul (D1), les amis présents en profitent | Un petit coup de pouce qui retombe vers la satisfaction réelle (lissage de la réputation) ; une étoile gagnée reste gagnée, comme aujourd'hui |
| 9. Salon | Salle des trophées : objectifs réussis, étoiles, souvenirs de Steve accrochés au mur | — | Affichage seul |
| 10. Baie et lumières (chalet achevé) | **Plafond hors ligne : 2 h → 2 h 30** (`Offline.MaxSeconds`) ; cinématique de palier « Le chalet du sommet » (8 s) ; objectif du journal (1 coffre, 0 €) | +30 min (+25 %) au même taux (15 à 25 %) | Au taux maximal, +7,5 min de recettes actives par absence longue |
| 11. Suite VIP | **Un hôte VIP** toutes les **40 min de station ouverte** (jamais hors ligne) : il arrive à pied au chalet (un seul visible, modèle de visiteur réaliste), et paie **1 min du revenu de référence** (moyenne des 10 dernières minutes, même référence et même garde-fou que le hors-ligne) | **2,5 %** des recettes ; rentabilité **6,3 h** de jeu au moment de l'achat (central, 6 h 08) | C'est un client (D11) : rien sans station ouverte. Le compteur repart de 0 à chaque session, donc changer de serveur ne rapporte rien. |

### 5.2 Reportés après l'alpha (trop lourds pour cette étape)
- **Piste de luge privée** vers la station (tracé d'environ 500 m, physique de la luge du joueur : « ski et luge du joueur » sont déjà hors alpha).
- **Score de chaleur**, **décoration libre de l'intérieur** (comme la cabane, `ChaletPlace`), **livre d'or**.
- **Mode photo avant / après** du belvédère (il faut garder une image de la station de départ).
- **Missions VIP** et hôtes nommés ; **gardien du chalet** et sa récompense de retour.
- **Thèmes et mobilier en Robux** : rien n'est conçu tant que le propriétaire n'a pas donné son feu vert écrit (DEC-009, au plus tôt après G4).

## 6. Commande pour l'Art (art-blender-artist)

### 6.1 Règles communes
- **Un seul fichier Blender** pour tout le chalet. Chaque bloc est exporté à part, **avec la même origine** : le centre de l'emprise de 64 × 48, au sol de la plateforme, façade vers −Z. Le code pose tous les blocs au même CFrame, sans décalage.
- **Hauteur maximale de 48 studs** (au sommet des cheminées). Rien ne dépasse l'emprise de 64 × 48.
- **Réaliste dès le 1er bloc** (DEC-056) : budgets et cartes PBR de l'Art Bible §23 et DEC-033. Fenêtres chaudes `#FFB65C`, contraste chaud et froid (§1). Aucun texte, aucun « ALPIKA ».
- **Les 11 états intermédiaires doivent se lire comme un vrai chantier** (planche 75). Livrer une planche de contrôle avec les 11 rendus, du même angle.
- **Les murs ont une épaisseur et une face intérieure** : le chalet se visite dès le bloc 3, avec un intérieur nu (planchers, une lanterne) avant le salon.
- Les parties cachées par un bloc suivant (chevrons sous le toit, poteaux dans les murs) restent en place. Leur face cachée peut être supprimée.
- Fumée, vapeur et lueurs : `ParticleEmitter` et lumières posés par le code (repères nommés dans le modèle : `Smoke_1`, `Smoke_2`, `Steam`, `Hearth`).

### 6.2 Modèles et budgets
Budget de l'Art Bible §23 : bâtiment ≤ 10 000 triangles et 12 à 16 MeshParts. Le grand chalet vaut environ 3 bâtiments : **extérieur ≤ 30 000 triangles**, chaque bloc sous le plafond d'un bâtiment ; **intérieur ≤ 12 000**, chargé seulement à proximité.

| Modèle | Contenu | Taille (studs, L × P × H) | Triangles (budget) | MeshParts |
|---|---|---|---|---|
| `MET_SummitChalet_01_Foundation` | Murs de pierre à mi-hauteur, ouvertures, escalier d'entrée, dalle | 44 × 36 × 6 | ≤ 2 500 | ≤ 8 |
| `MET_SummitChalet_02_Frame` | Rez en pierre complet (9 de haut), plancher, poteaux, poutres, chevrons | 44 × 30 × 40 | ≤ 4 500 | ≤ 14 |
| `MET_SummitChalet_03_Ground` | Murs en madriers du 1er niveau de bois, fenêtres, porte, entrée monumentale couverte, 2 lanternes, 2 sapins en pot | 46 × 36 × 18 | ≤ 5 500 | ≤ 16 |
| `MET_SummitChalet_04_Terrace` | Terrasse sur piliers de pierre, balustrade, banc et longue-vue du belvédère | 60 × 15 × 7 | ≤ 3 000 | ≤ 10 |
| `MET_SummitChalet_05_Floors` | Étage et combles en bois, balcons sculptés (façade et côtés) | 50 × 36 × 16 | ≤ 6 000 | ≤ 16 |
| `MET_SummitChalet_06_Roof` | Toit principal et toits des ailes, débords, neige, stalactites | 54 × 38 × 14 | ≤ 4 000 | ≤ 12 |
| `MET_SummitChalet_07_Spa` | Bain nordique en bois, marches, couvercle relevé | 12 × 10 × 5 | ≤ 1 500 | ≤ 6 |
| `MET_SummitChalet_08_Chimneys` | Deux cheminées de pierre (chapeaux de pierre) | 2 × (5 × 5 × 14) | ≤ 1 200 | ≤ 4 |
| `MET_SummitChalet_09_Lounge` (intérieur) | Cheminée de pierre, 2 canapés, table basse, tapis, lustre, mur des trophées (cadres vides, remplis par le code) | 40 × 26 × 21 | ≤ 6 500 | ≤ 20 |
| `MET_SummitChalet_10_Glass` | Grande baie centrale (vitrage, menuiseries), guirlandes des balcons, appliques | 18 × 2 × 23 (+ guirlandes) | ≤ 1 800 | ≤ 8 |
| `MET_SummitChalet_11_Suite` (intérieur) | Mezzanine et balustrade sculptée, lit, coin lecture, fauteuil, lanterne | 40 × 14 × 12 | ≤ 5 500 | ≤ 18 |
| `MET_SummitChalet_Scaffold_A` (temporaire) | 4 modules d'échafaudage, posés et retirés par le code | 8 × 4 × 20 chacun | ≤ 500 chacun | ≤ 3 chacun |
| `MET_SummitChalet_Piles_A` (temporaire) | Tas de pierres de taille, pile de rondins | 8 × 6 × 3 chacun | ≤ 400 chacun | ≤ 2 chacun |
| `MET_Summit_Cairn_A` | Pierre de Steve : cairn avec une plaque gravée (motif, sans texte) | 4 × 4 × 5 | ≤ 600 | ≤ 3 |
| `MET_Summit_TrailPole_A` | Jalon de bois à tête rouge (≈ 20 copies) | 0,6 × 0,6 × 6 | ≤ 60 | 1 |
| `MET_Summit_TrailGate_A` | Portillon de la gare du haut, avec sa chaîne (2 poses : fermé et ouvert) | 8 × 1 × 5 | ≤ 400 | ≤ 3 |

Totaux : extérieur 30 000 ; intérieur 12 000 ; éléments temporaires ≤ 2 800 (retirés au bloc 10) ; sentier ≈ 2 200. Le mobilier part du kit de la planche 55 quand c'est possible. La performance avec six chalets visibles depuis le massif est à mesurer par le QA (§7.5).

## 7. Commande pour le Lead (lead-luau-developer)

### 7.1 Config (valeurs proposées ; structure : Lead, valeurs : game-economy-designer)
Je propose un module `Config/EconomySummit` (ou un bloc `Summit` dans `EconomyProgression`, au choix du Lead). Centimes entiers, secondes :
```lua
Summit = {
	Blocks = { -- ordre = index sauvegardé (bit 0 à 10), ne jamais réordonner
		{ id = "Found",    price = 300_000,   spine = true,  requires = {} },
		{ id = "Frame",    price = 900_000,   spine = true,  requires = { "Found" } },
		{ id = "Ground",   price = 1_200_000, spine = true,  requires = { "Frame" } },
		{ id = "Terrace",  price = 1_600_000, spine = false, requires = { "Ground" } },
		{ id = "Floors",   price = 2_000_000, spine = true,  requires = { "Ground" } },
		{ id = "Roof",     price = 2_400_000, spine = true,  requires = { "Floors" } },
		{ id = "Spa",      price = 2_700_000, spine = false, requires = { "Terrace", "Roof" } },
		{ id = "Chimneys", price = 3_000_000, spine = true,  requires = { "Roof" } },
		{ id = "Lounge",   price = 3_400_000, spine = false, requires = { "Chimneys" } },
		{ id = "Glass",    price = 3_800_000, spine = true,  requires = { "Chimneys" } }, -- chalet achevé
		{ id = "Suite",    price = 4_200_000, spine = false, requires = { "Lounge", "Glass" } },
	},
	MaxVisiblePlates = 2,
	GateLift = "EmileChair",            -- sentier ouvert quand ses 3 sections sont réparées
	DiscoverRadiusStuds = 15,
	HintAfterSeconds = 20 * 60,         -- réplique de Marcel, une fois, temps de jeu après l'ouverture
	PlateReachStuds = 12,
	TravelFadeSeconds = 1, TravelCooldownSeconds = 10,
	Party = { ReputationBonus = 3, DurationSeconds = 60 },   -- une par jour UTC
	Vip = { EverySeconds = 40 * 60, RefMinutes = 1 },        -- temps de station ouverte, jamais hors ligne
	OfflineExtraSeconds = 30 * 60,      -- ajouté à EconomyAlpha.Offline.MaxSeconds quand "Glass" est possédé
	XpPct = 0.15,                       -- comme un nouvel objet, record par bloc
}
```
Contrôles au chargement : prix entiers et croissants dans l'ordre, prérequis vers des blocs **antérieurs**, au plus 11 blocs (11 bits).

### 7.2 Sauvegarde : un seul entier, `gc`
- `gc = blocs (bits 0 à 10) + site B (bit 11) + site découvert (bit 12) + jour UTC de la dernière soirée × 8 192 (bits 13 à 30)`. Au plus 2 147 483 647 (2^31 − 1) : c'est un entier exact en JSON (et en `number` Luau), jusqu'en l'an 2687.
- **Taille** : `"gc":2147483647,` = **16 octets** au pire. Le point d'apparition réutilise le champ `spawn` existant avec une valeur de plus, `"Summit"` (même longueur que `"Chalet"`, 0 octet). Profil au pire cas : **15 425 + 16 = 15 441 octets**, marge de **943** sous 16 384 (contrôle 8 de la simulation). Une variante à deux champs (`gc` et `gp`) coûterait 21 octets.
- **Pas de prix payé sauvegardé** (aucun remboursement) ; rien d'autre à garder. Le compteur VIP, l'indice de Marcel et le délai de trajet vivent en mémoire de session.
- **Migration** : schéma +1, `gc = 0` par défaut (aucun gain rétroactif), avec la même garde de re-migration que v8 et v9.
- **Assainissement** : bits au-delà de 11 blocs écartés ; un bloc sans ses prérequis est **gardé** (on ne retire jamais un achat), affiché dans l'ordre, et journalisé (anomalie `summitOrphan`) ; un bloc sans le bit « découvert » le force à 1 ; jour hors bornes remis à 0. Pas de quarantaine qui rembourse : si le site manque sur la carte, rien n'est affiché et la sauvegarde reste intacte.

### 7.3 Remotes (débit au format du tableau §4 : rafale / par seconde)
| Remote | Charge | Débit | Contrôles du serveur |
|---|---|---|---|
| `SummitBuy` | `block` entier 1..11 ; `site` 1..2 (lu seulement pour le bloc 1) | 2 / 0,5 | profil chargé ; **sa** vallée ; site découvert ; bloc non possédé ; prérequis possédés ; bloc parmi les 2 plaques visibles ; personnage à `PlateReachStuds` de la plaque ; prix lu dans la Config ; « état avant argent » (bit posé, puis débit, retiré si le débit échoue) ; XP par le record ; refus en quarantaine ou en cinématique ; **refusé au collaborateur** (D8, comme la cabane) |
| `SummitTravel` | `dir` `"Up"` ou `"Down"` | 2 / 0,2 | site découvert ; sa vallée ; délai de 10 s ; refus en cinématique et pendant une session de damage (comme S6-03) ; le serveur place le personnage (point d'arrivée fixe) |
| `SummitMove` | `site` 1..2 | 1 / 0,1 | au moins un bloc ; site différent ; avatars présents déplacés à la sortie ; gratuit |
| `SummitParty` | aucune | 1 / 0,1 | bloc `Lounge` ; personnage dans le salon ; jour UTC différent de celui de `gc` ; réputation + 3 bornée à 100 ; jour écrit dans `gc` |
| `SpawnChoose` (existant) | valeur `"Summit"` en plus | inchangé | bloc `Ground` possédé, sinon `"Base"` |

- **Pas de Remote pour la découverte** : le serveur regarde la position du personnage (1 fois par seconde, seulement si le sentier est ouvert et le site non découvert) et déclenche lui-même la découverte. Le client ne peut pas la réclamer.
- **Pas de Remote pour la longue-vue** (caméra côté client).
- **État vers le client** : attribut joueur `SummitState` (= `gc`) ; les plaques et les blocs sont construits par le serveur dans la `Station` (`ModelStreamingMode = Atomic`). Les 2 intérieurs sont des Models séparés, non `Persistent`, chargés seulement à proximité (audit : « l'intérieur ne se charge que lorsqu'un joueur est proche »).
- **Suite VIP** : un compteur serveur de secondes de station ouverte ; à 40 min, un seul `EconomyService.Credit` (raison `Customer`, 1 min du revenu de référence borné par `Limits.MaxOfflineRefCents`), puis le compteur repart à 0 ; un PNJ visible monte au chalet (simulation des visiteurs réutilisée, un seul).

### 7.4 Point à revoir (Lead et économie)
`Limits.MaxOfflineRefCents = 200 000` (2 000 €/min) a été calculé sur l'ancienne courbe de l'alpha (≈ 390 €/min à 3 h). Sur la courbe v4 centrale, les recettes dépassent 2 000 €/min vers **2 h 30** (2 323 €/min à 3 h). Ce garde-fou devient alors un vrai plafond du hors-ligne et de la suite VIP. À relever lors de la simulation de l'alpha refaite (ce n'est pas bloquant pour le chalet : avec ce plafond, la suite rapporte moins, donc reste modeste).

### 7.5 Performance (QA)
- Six chalets complets visibles depuis le massif commun (D1) : 6 × 30 000 triangles extérieurs au pire, à mesurer sur PS5 et sur un mobile d'entrée de gamme. Si c'est trop lourd, proposition : au-delà de 800 studs, les chalets des autres vallées n'affichent que le gros œuvre (blocs 2, 3, 5, 6, 8).
- Fumée et vapeur : 2 + 1 émetteurs par chalet, coupés au-delà de 1 000 studs.

## 8. Critères d'acceptation (testables)
- [ ] Avant les 3 sections du télésiège de Steve, le portillon est fermé, et aucune plaque, carte ou marque ne signale le chalet.
- [ ] Après la réparation, le portillon s'ouvre et le sentier se parcourt au stick seul, sans saut, de la gare du haut jusqu'à la pierre de Steve.
- [ ] S'approcher à 15 studs de la pierre, dans sa propre vallée, déclenche la découverte une seule fois : cinématique de 8 s au plus (passable), message d'une ligne, 2 plaques « Fondations · 3 000 € » (une par emplacement). Dans la vallée d'un autre joueur, rien n'est découvert.
- [ ] Si le site n'est pas découvert 20 min de jeu après l'ouverture, Marcel dit sa réplique une seule fois, sans flèche ni marque.
- [ ] Il n'y a jamais plus de 2 plaques visibles : le prochain bloc du gros œuvre et l'aménagement ouvert le moins cher.
- [ ] Chaque achat débite exactement le prix de la Config, pose le bloc par-dessus les précédents (sans en remplacer aucun), joue l'effet d'achat et donne l'XP d'un nouvel objet une seule fois par bloc.
- [ ] Une requête forgée (bloc déjà possédé, prérequis manquant, plaque non visible, trop loin, collaborateur, autre vallée) est refusée sans débit.
- [ ] Aucun bloc ne se démolit ni ne se rembourse ; « Déplacer » fait passer tout le chalet de A à B, gratuitement.
- [ ] Les échafaudages et les tas sont visibles dès le bloc 1, et retirés à l'achat de la baie (bloc 10), quel que soit l'ordre des aménagements.
- [ ] « Y aller » et « Redescendre » ne fonctionnent qu'après la découverte, dans sa propre vallée, avec un délai de 10 s entre deux trajets.
- [ ] Le point d'apparition « Sommet » n'est proposé qu'avec le bloc 3, et il est retrouvé à la connexion suivante.
- [ ] La soirée au salon donne +3 de réputation (plafond 100) au plus une fois par jour UTC, y compris après un changement de serveur.
- [ ] Avec la baie (bloc 10), l'absence comptée hors ligne passe de 2 h à 2 h 30 ; sans elle, elle reste à 2 h.
- [ ] La suite VIP crédite 1 min du revenu de référence toutes les 40 min de station ouverte, jamais station fermée ni hors ligne, et un seul hôte est visible.
- [ ] Après reconnexion : mêmes blocs, même site, découverte gardée, jour de soirée gardé ; profil au pire cas ≤ 16 384 octets (test de taille du Lead).
- [ ] Un autre joueur peut visiter le chalet (marcher, s'asseoir, bain, longue-vue), mais ne peut ni acheter, ni lancer de soirée, ni voyager vers ce sommet.
- [ ] `economy_grand_chalet_sim.py` passe (25 contrôles) après tout changement de prix ou d'avantage.

## 9. Réponses du créateur (DEC-059, 2026-12-07)
La v1.0 a été présentée au créateur en 4 questions. Réponses : « 1 donne des précision 2 . Non 3. Oui 4. Oui et explique moi », puis « 6h ».
1. **Prérequis** : **aucun**. La cabane (D9) n'est pas exigée avant le grand chalet, et le refuge (chapitre 8 d'une histoire facultative) non plus. Seule la réparation du télésiège de Steve ouvre le sentier (§2.2, §2.4).
2. **Durée** : chalet complet vers **6 h** de jeu cumulé pour le joueur central (au lieu de 8 h). Prix revus à la baisse (§1.1, §3) : **6 h 08** simulé pour le joueur central, **3 h 17** pour le joueur pressé (≈ 3 h 20 demandé).
3. **Indice de Marcel** 20 min après l'ouverture du sentier, sans flèche ni marque : **accepté** (§2.3).
4. **Premier bloc vers 50 min** (34 min pour un joueur pressé), après la réparation du télésiège de Steve, le sentier et la pierre de Steve : **accepté** (49:58 et 34:16 simulés, inchangés en v1.1).
Le reste de la v1.0 (11 blocs, plaques, avantages modestes, ni démolition ni remboursement, codage `gc`) est validé ; D9 est respectée (argent du jeu, site secret découvert en explorant).

## 10. Ce que ça demande aux autres (ordre proposé)
1. ~~Créateur : valider cette spec~~ : **fait** (DEC-059, 2026-12-07). Le développement peut commencer.
2. **Lead** : relief du replat et du sentier (hors gabarit), puis Config, sauvegarde `gc`, `SummitBuy`, `SummitTravel`, découverte serveur, plaques, puis le reste (§7).
3. **Art** : modèles du §6, dans l'ordre des blocs (le joueur voit les fondations en premier), avec la planche de contrôle des 11 états.
4. **UI/UX** : carte « Grand chalet » de « Ma station », ligne d'objectif du HUD, textes des plaques, effet d'apparition des blocs hauts.
5. **Narrative** : réplique de Marcel (indice), message de découverte, cinématique de palier de la découverte et celle du chalet achevé (8 s chacune).
6. **QA** : sécurité des 4 Remotes, taille du profil, performance des six chalets et des intérieurs.
7. **Économie (moi)** : chalet reporté dans le GDD et dans CONSTRUCTION_ENCADREE (fait le 2026-12-07, v1.1) ; reste à écrire les valeurs dans la Config dès que le Lead a posé la structure, et revoir le prix de la cabane (2 400 € à 1 étoile, calculé sur l'ancienne courbe de l'alpha) avec la simulation de l'alpha refaite.

## 11. Journal
- **v1.0 (2026-12-07)** : spec initiale. Découpage en 11 blocs d'après les planches 74 à 76 (consigne de la coordination : les 6 étapes de la planche 75 comme base, subdivisées pour le rythme) ; prix de 3 000 à 80 000 € (425 000 € au total) ; simulation de 25 contrôles, tous passent.
- **v1.1 (2026-12-07)** : **validée** par le créateur (DEC-059). Prix recalés pour un chalet complet vers 6 h : de 3 000 à 42 000 €, **255 000 €** au total (1er bloc inchangé à 3 000 €). Central 30 % : 1er bloc 49:58, complet 6 h 08, un bloc toutes les 30 à 33 min ; pressé : 34:16 et 3 h 17. Réponses du créateur inscrites (§9) : aucun prérequis, indice de Marcel accepté, 1er bloc vers 50 min accepté. Contrôles de la simulation recalés (§3.2) ; 25 contrôles sur 25 passent. Lien avec DEC-060 (§1.2).
