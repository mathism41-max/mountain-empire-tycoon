# Les 15 premières minutes vues par 5 joueurs différents (A à E)

Propriétaire : ui-ux · Relecteurs : Studio Director, lead-luau-developer · 2026-12-11 · v1.0
Statut : **document de discussion**. Rien n'est appliqué dans le code ni dans la Config. Les temps sont **estimés**, pas mesurés en jeu.
Demande du créateur : « le début doit être compris par le grand public, même ma mère ou ma grand-mère ».

Base de travail :
- `docs/design/CARTE_15_MIN_NOUVEAUTES.md`, la carte des nouveautés et ses 5 propositions, pas encore validées ;
- `docs/design/DEROULE_15_MIN_2026-12-10.md`, le code du 10/12 minute par minute ;
- DEC-152 à DEC-155 ;
- `docs/ui/DEMARRAGE.md` et `docs/ui/HUD.md` ;
- les retours des tests PS5 (voir §1).

Retour du créateur reçu pendant la rédaction (proposition 2 de la carte) : **le carrousel de conseils est gardé**. Il doit arriver au moment où le joueur en a besoin, ne pas être envahissant, et se comprendre en quelques secondes. **La fin de la réparation reste un vrai cap** : on monte les bases, on répare, puis vient la cinématique. Ma proposition de forme est au §5 ; elle est testée sur les 5 profils au §5.4.

> **Contradiction à signaler avant d'agir.** La carte suit le **début actuel** (code du 10/12 : Léa vers 2:00, réparation de 6:12 à 7:58, carnet vers 13:20). Or le **nouveau début** a été validé (DEC-137, DEC-143, DEC-145 ; drapeau `Features.NewStart` éteint pour l'instant). Il a un tout autre ordre : café vers 0:57, cinématique de 1:21 à 2:08 lancée par la réparation à R2, Léa vers 10:55, carnet vers 12:24, voir `NOUVEAU_DEBUT_ECONOMIE.md`. J'ai suivi la carte, comme demandé. Le §7 reporte chaque constat sur le nouveau début. **Le Studio Director doit dire au créateur sur quel début la carte sera appliquée.**

---

## 0. En bref

1. **A, B et C s'en sortent déjà** avec les empreintes, le projecteur et les répliques de Marcel. Ce qui les gêne, ce sont les moments où tout s'empile (les 4 points chauds de la carte).
2. **D, qui ne connaît pas les tycoons, comprend chaque geste mais pas la boucle** « les clients paient → j'achète → plus de clients ». Il quitte le guichet, garde son argent « pour plus tard » et part explorer la montagne. Retard estimé : **+3 à +4 min** à 15 min. Gros risques de départ : vers **0:30 à 2:00** et au **carnet** (13:20).
3. **E, qui comprend peu, se perd sur les mots et sur la manette** : encaisser, plaque, Venir, prime, %, Légendaire, ×2, onglet, R2, L1. Il ne lit pas une réplique de Marcel en entier avant qu'elle disparaisse. Retard estimé : **+5 à +7 min**. À 15 min, il en est à peu près à la **buvette ou au coffre de Marcel**. Le carnet et le cadeau tombent après sa première session. Gros risques de départ : **0:00 à 0:30** (il ne bouge pas), **le guichet**, et **9:15 à 11:00** (trop de choses à la fois).
4. **Ce qui les sauve sans gêner A** :
   - une **aide qui attend que le joueur hésite** (elle ne s'affiche que s'il ne fait rien pendant un temps donné ; A va toujours plus vite que ce temps) ;
   - **un mot simple et une icône** à la place des mots de jeu ;
   - **Marcel ou la Lueur qui montrent** au lieu d'expliquer (l'objet vole vers son bouton, la manette s'affiche avec la touche allumée) ;
   - une règle de rythme : **une notion n'arrive qu'une fois la précédente utilisée une fois**.
5. **Le carrousel au bon moment** (§5) : 8 cartes, chacune avec une petite image animée et une phrase de 10 mots au plus. Elles arrivent une par une, au moment du besoin, dans un coin fixe, jamais pendant la réparation ni la cinématique. Une carte ne s'affiche **jamais si le joueur sait déjà faire la chose** : A en voit 2 ou 3, E les 8.
6. **Les 5 propositions de la carte sont bonnes pour D et E.** On les garde, avec 4 ajustements (§6) :
   - la proposition 2 devient le carrousel au bon moment ;
   - le cadeau ne doit pas se déclencher pendant le début de E : un joueur qui n'encaisse pas « attend l'argent » dès la 1re minute ;
   - le 1er client qui part doit être expliqué ;
   - le coffre et la Collection doivent être montrés, pas expliqués.

---

## 1. Sources

| Source | Ce qu'on en tire |
|---|---|
| 1er test PS5 du créateur (2026-12-07, mémoire `first-ps5-test-feedback`) | « 5 min sans rien faire, consignes incomprises » : c'est déjà le profil D, chez le créateur lui-même. |
| 2e test PS5 (2026-12-07 soir) | Les éléments qui se chevauchent perdent le joueur. Les sons satisfaisants et les vibrations aident à comprendre qu'une action a marché. |
| Test de la V1 (2026-12-08) | Il demande un guide « Y aller » avec les pas au sol, sans flèche bleue. |
| Tests du 10/12 (3e et 4e essais, partie neuve de 35 min ; `DEROULE_15_MIN` §6, `HUD.md` §9 et §11, `DEMARRAGE.md` §15) | « Ne savait pas où aller » (les empreintes ne s'affichaient pas), « dialogues trop rapides », « astuces trop rapides pour être lues », « trop de plaques de petits décors », « la grande quête au milieu est trop grande ». |
| `docs/reports/point-tuto-ftue-2026-12-09.md` (2e consultant) | « Les enfants de 9 à 14 ans ne lisent pas » : c'était la raison de supprimer le carrousel. |
| `tools/validation/economy_player_profiles_sim.py`, profil « L'hésitant (enfant) » | Il **échoue** déjà au contrôle « au plus 60 s mortes sur 30 min » : 75 s. Le profil E est donc en danger même dans le modèle. |
| Skill `game-ui-design` | Texte d'au moins 26 px à 1080p sur la télé ; jamais la couleur seule ; une seule fenêtre à la fois ; toujours un élément choisi à la manette ; aucun élément choisissable dans le HUD. |
| Skill `interface-jeux-roblox` | Aides de touches complètes au début, puis icônes seules ; couleur + icône + mot. |
| Skill `roblox-input` | Icône de touche selon l'appareil (`GetImageForKeyCode`, `PreferredInput`), jamais un nom de touche écrit en dur. |
| Roblox Creator Docs, « Onboarding techniques » | **Indices minutés** : ils s'affichent seulement pour les joueurs qui bloquent, après le temps où la plupart ont réussi, et seulement la 1re fois. Exemple de la doc : la plupart trouvent le bouton en 10 s, l'indice arrive à 11 s. Tutoriels **au moment du besoin**. **Repères visuels** dans le monde. Les joueurs **n'aiment pas lire** et sautent les textes. |
| Roblox Creator Docs, « Onboarding » | Le but est de limiter les départs entre deux étapes. Il faut mesurer chaque étape et finir l'accueil sur un moment de joie. |

Hypothèses de lecture (estimations, à vérifier au test) :
- un adulte lit environ **14 caractères par seconde** sur la télé. C'est la règle actuelle des répliques (2 s + longueur ÷ 14, entre 5 et 10 s) ;
- un lecteur débutant de 7-8 ans, ou une personne âgée à 3 m de la télé, lit **5 à 7 caractères par seconde**. Une réplique de 70 caractères lui demande 10 à 14 s, alors qu'elle reste 7 s à l'écran.

---

## 2. Les 5 profils

| | Qui | Ce qu'il sait | Ce qu'il ne sait pas | Manette | Lecture |
|---|---|---|---|---|---|
| **A. Rapide** | Joueur Roblox habitué des tycoons | Plaques, encaisser, réinvestir, L1 = courir | — | À l'aise | Ne lit rien, passe la cinématique après 10 s |
| **B. Moyen** | Joueur Roblox ordinaire | Plaques ; découvre le guichet | Le ×2 de marche (L1) | À l'aise | Lit les phrases courtes |
| **C. Flâneur** | Aime regarder, inspecter, se promener | Comme B | — | À l'aise | Lit tout, inspecte les secrets ; marche à ×0,75, hésite 3 s par achat |
| **D. Ne connaît pas les tycoons** | Parent qui joue à des jeux de foot ou de course, joueur de jeux d'aventure | Bouger, sauter, la caméra ; lit bien | Qu'il faut marcher sur des plaques, rester au guichet, dépenser son argent tout de suite pour en gagner plus | À l'aise | Lit, mais cherche « le vrai jeu » : skier, explorer |
| **E. Comprend peu** | Enfant de 6-9 ans, grand-parent, joueur qui découvre la manette PS5 | Pousser le stick gauche | Le nom des touches (« Carré »), le stick droit (la caméra tourne toute seule), coffre, rareté, %, ×2, onglet | Cherche chaque touche 3 à 5 s les premières fois | Lit lentement (5 à 7 caractères par seconde) ou pas du tout |

---

## 3. Parcours minute par minute

Les moments suivent la carte. « Plus de temps » : retard pris à ce moment par rapport à B (estimation). « Risque de départ » : faible, moyen ou **fort**.

### 3.1 A. Rapide

| Moment | Ce qui se passe | Où il se perd, ce qu'il ne comprend pas | Plus de temps | Risque de départ |
|---|---|---|---|---|
| 0:00-1:00 | Plaques, téléski, 1er client, location : il enchaîne | Rien. Les 3 secrets et la clé ne l'intéressent pas | −10 s | faible |
| 1:00-5:00 | « Venir », Léa, Améliorer, téléski | Rien. Il cherche tout seul à courir : L1 trouvé par hasard, ou jamais (la carte qui l'explique arrive à 9:15) | −20 s | faible |
| 6:12-9:15 | Réparation, cinématique passée après 10 s | Le carrousel de 4 cartes à 9:15 le freine : « je sais déjà » | −35 s | faible |
| 9:15-11:13 | Buvette, rafale d'achats, coffre, décors | Les 10 décors en zigzag l'agacent (« du remplissage ») | 0 | **moyen** (ennui, pas confusion) |
| 13:20-15:00 | Carnet, Construire, cadeau | Rien | — | faible |

Bilan : carnet vers **12:30**. Ce qui peut le faire partir, c'est l'**ennui** : décors, cartes qu'il connaît, fenêtres qui se superposent. **Toute aide pour D et E doit rester invisible pour lui.**

### 3.2 B. Moyen

Sa ligne du temps est celle de la carte (carnet vers 13:20). Il se perd seulement aux 4 points chauds de la carte, et là où les **empreintes ne s'affichent pas** (créateur, 10/12). Risque **moyen** de 9:15 à 11:13 et au carnet (178 m du guichet, hors de vue).

### 3.3 C. Flâneur

| Moment | Ce qui se passe | Où il se perd, ce qu'il ne comprend pas | Plus de temps | Risque de départ |
|---|---|---|---|---|
| 0:10-1:00 | Inspecte la clé et les 3 secrets | Rien, il aime ça. Mais 2 clients attendent au guichet pendant ce temps | +40 s | faible |
| 1:00-6:00 | Plaques, hésite devant chacune | Il lit tout et prend le temps. Les répliques de Marcel arrivent parfois quand il est déjà parti | +40 s | faible |
| 7:58-9:15 | Regarde la cinématique en entier | Rien | 0 | faible |
| 9:15-11:13 | Buvette, coffre, décors | Il veut lire la page « Le flocon », pendant que Marcel parle déjà du coffre | +20 s | moyen |
| 13:20 | Carnet à la vieille gare | Il aime le carnet, mais « Choisis ton plan » le fait hésiter longtemps | +30 s | faible |

Bilan : environ **+2 min**, carnet vers **15:20**. Pas de confusion. Ce qui le gêne, ce sont les **messages qui se marchent dessus**.

### 3.4 D. Ne connaît pas les tycoons

| Moment | Ce qui se passe | Où il se perd, ce qu'il ne comprend pas | Plus de temps | Risque de départ |
|---|---|---|---|---|
| 0:00 | Projecteur sur la plaque ; Marcel : « Marche sur la plaque, la piste se réveille ! » | Il y va, ça marche. Il croit que c'est une cinématique interactive, pas un geste qu'il refera 40 fois | 0 | faible |
| 0:09 | Le téléski repart, 4 clients en route | Il regarde la piste et les skieurs. « C'est un jeu de ski ? » Il part vers la piste | +10 s | faible |
| 0:18-0:40 | 1er client au guichet, projecteur « Encaisser » | Il appuie une fois, voit « +500 € », puis **repart** : rien ne lui dit que chaque client attend son appui. « Encaisser » est un mot de commerçant, pas un verbe de jeu | +20 s | **moyen** |
| 0:40-1:10 | Panneau d'accueil, « Venir 1 · 600 € » | Il ne comprend pas « Venir » (venir où ?). Il ne voit pas le lien entre **dépenser** et « plus de clients ». Il garde ses 1 500 € « pour un truc important » | +30 s | **fort** (« je ne sais pas à quoi sert l'argent ») |
| 1:10-2:00 | « Embaucher Léa » | « Embaucher » se comprend. Mais il ne sait pas que Léa encaisse à sa place, donc il ne voit pas pourquoi payer 3 000 € | +30 s | moyen |
| 2:17 | « Améliorer » le guichet | Compris (« plus beau ») | 0 | faible |
| 3:00-5:00 | Carte de quête, niveau, plaques du téléski, 1re étoile, « prime +4 000 € » | « Prime » se comprend à peu près. L'étoile : « c'est quoi, une note ? » | +15 s | faible |
| 6:12-7:58 | Grande réparation, puis R2 maintenu | Compris : il y a un but clair (réparer) | 0 | faible |
| 7:58-9:15 | Cinématique de 44 s | Il aime : c'est enfin « une histoire » | 0 | faible |
| 9:15-10:00 | Carrousel, buvette, 6 achats, comptoir et secret, patience des clients | Trop d'un coup. Les clients **partent** et il ne sait pas pourquoi : il se sent puni | +40 s | **fort** |
| 10:00-11:13 | Coffre « Légendaire » de Marcel, Collection, 10 décors | Le spectacle lui plaît, mais il ne sait pas ce qu'il a gagné ni où c'est rangé. Les décors : « pourquoi j'achète un banc ? » | +20 s | moyen |
| 13:20 | Carnet, « Choisis ton plan », menu Construire | « Un plan de quoi ? » Le menu à onglets (L1 / R1) et 3 plaques d'apparence d'un coup le perdent complètement | +40 s | **fort** |
| 13:30-15:00 | Cadeau ×2 et lagopède, bouton Boutique | « ×2 de quoi ? » Le lagopède lui plaît | +10 s | moyen |

Bilan : environ **+3 à +4 min**, carnet vers **16:30-17:00**, donc hors de la fenêtre. Le cadeau ne tombe pas pendant sa 1re session de 15 min. Son vrai problème : **la boucle du tycoon n'est jamais dite ni montrée**. Le jeu lui dit **quoi** faire, jamais **pourquoi**.

### 3.5 E. Comprend peu

| Moment | Ce qui se passe | Où il se perd, ce qu'il ne comprend pas | Plus de temps | Risque de départ |
|---|---|---|---|---|
| 0:00-0:30 | Projecteur, bulle « Marche sur la plaque » | Il touche le stick droit : la caméra tourne, il perd la plaque de vue. Il ne lit pas la bulle en entier. La plaque est à 11 m, il y arrive au bout de 15 à 25 s | +20 s | **fort** (premier contact) |
| 0:09-0:20 | Bannière, coup d'œil de la caméra, téléski, réplique de Marcel | La caméra bouge toute seule. Il ne sait pas si c'est à lui de jouer | +5 s | moyen |
| 0:18-1:00 | 1er client, « [Carré] Encaisser » | Il voit l'icône du Carré, mais **cherche le bouton** sur la manette (3 à 5 s). Il ne connaît pas le mot « Encaisser ». Il ne comprend pas qu'il faut **un appui par client**. Les clients font la queue | +40 s | **fort** |
| 1:00-2:00 | « Venir 1 », Léa | « Venir », « +45 % » : rien de clair. Il suit les empreintes s'il les voit. Sans elles (panne du 10/12, ou partie qui commence de nuit, 1 joueur sur 4), il est perdu | +60 s | **fort** |
| 2:00-5:00 | Léa à environ 3:30 chez lui, Améliorer, téléski | Léa le soulage (l'argent arrive tout seul). « Améliorer » se comprend avec l'icône. L'étoile se voit. « Niveau 3 », « ❄ » : il ne comprend pas | +30 s | moyen |
| 6:00-9:30 | (chez lui : réparation vers 9:30) | Mot « pylône », compris grâce au modèle. **R2 maintenu** : il appuie au lieu de maintenir, puis lâche. L'anneau qui se remplit l'aide s'il le voit | +20 s | moyen |
| ~9:30-10:30 | Cinématique de 44 s | Il la regarde. Le seul texte est « Il y a 30 ans… » : très bien pour lui | 0 | faible |
| ~10:30-13:00 | (chez lui) carrousel de 4 cartes, buvette, rafale, comptoir et page « Le flocon », patience | **Le pire moment.** 4 cartes de texte qu'il ne lit pas, puis 6 achats et des clients qui partent. Il n'a pas encore compris qu'il faut rester au guichet | +60 s | **fort** |
| ~13:00-15:00 | (chez lui) coffre de Marcel | « Coffre de glace », « Légendaire » : il ne connaît pas ces mots. L'ouverture lui plaît (lumière, son), mais il ne sait pas ce qu'il a eu ni où c'est. Il ne sait pas qu'il faut appuyer sur Croix pour ouvrir | +20 s | moyen |
| après 15:00 | Décors, carnet, Construire, cadeau | Hors de sa 1re session : le menu Construire et le choix du plan l'attendent à la 2e | — | **fort** à la 2e session |

Bilan : environ **+5 à +7 min**. À 15 min, il en est à peu près au **coffre de Marcel**. Le coffre tombe donc pour lui vers la fin de la session, comme un « moment de joie » (conseil des docs Roblox), **s'il arrive jusque-là**.

**Point grave (cadeau, DEC-155)** : la règle « 1re attente de l'argent de plus de 20 s » se déclenche pour E **dès 0:30-1:30**. Il ne sert pas ses clients, donc l'argent ne monte pas. Le cadeau, sa fenêtre et le bouton Boutique arriveraient alors au milieu de la 1re minute, la plus chargée. Correction au §6, proposition 5.

---

## 4. Ce qui sauve D et E sans gêner A

Principe tiré des docs Roblox : **chaque aide a un temps de déclenchement plus long que le temps de A**. A fait l'action avant, donc il ne la voit jamais. Toutes les valeurs ci-dessous sont des **points de départ, à régler au test** (et par la suite avec les analytics).

### 4.1 Guidage : l'aide qui attend l'hésitation

Elle a 3 niveaux. On monte d'un niveau seulement si le joueur ne fait toujours rien. **Faire l'action efface tout.**

| Situation | Niveau 1 (léger) | Niveau 2 (montrer) | Niveau 3 (accompagner) |
|---|---|---|---|
| **Plaque à atteindre**, le joueur ne s'en approche pas | 8 s : les empreintes s'avivent, et un chevron pulse au bord de l'écran si la plaque est hors de vue | 15 s : la Lueur bleue vole du joueur à la plaque, puis revient | 25 s : le projecteur revient, avec la bulle « Va au rond qui brille » |
| **Client au guichet**, le joueur est à moins de 15 m et n'appuie pas | 4 s : la grande icône du Carré pulse au-dessus de la tête du client | 8 s : une petite **manette PS5 dessinée** s'affiche avec le Carré allumé à sa vraie place (clavier : touche E ; tactile : la main qui touche la bulle) | 15 s : Marcel : « Appuie [Carré] : il paie ! » |
| **Le joueur s'éloigne du guichet** alors que personne ne le tient (avant Léa) | 6 s : « … » au-dessus du client, puis une pièce grise | 12 s : chevron au bord de l'écran vers le guichet (déjà en place : guide vers le guichet après 10 s) | 20 s : Marcel : « Tes clients t'attendent ! » (déjà M7) |
| **Assez d'argent** pour la prochaine plaque, mais le joueur ne bouge pas vers elle | 6 s : la bulle de la plaque passe au vert « Prêt ! » et pulse (déjà « prêt = encre verte ») | 12 s : des **billets** partent de l'argent du haut et volent vers la plaque (on montre que l'argent sert à acheter) | 20 s : carte « Ton argent fait grandir ta station » (§5, carte 2) |
| **Maintenir R2** pour réparer : le joueur appuie et lâche | Dès le 1er lâcher trop tôt : l'anneau se vide doucement, il ne se remet pas d'un coup | 2e lâcher : la manette dessinée, avec R2 allumé et une flèche « appuie longtemps » | 3e lâcher : un simple appui suffit cette fois. C'est le réglage « Appui simple » qui existe déjà, allumé pour ce geste, une seule fois |
| **Coffre à ouvrir** | 5 s : l'icône Croix pulse sur le coffre | 10 s : le couvercle se soulève un peu, avec un son | 20 s : le coffre s'ouvre tout seul (DEC-018 : jamais bloqué) |
| **Menu sans action** (Construire, choix du plan) | 8 s : le bouton conseillé pulse | 15 s : la bulle « [Croix] Je prends celui-là » | — (Rond ferme toujours) |
| **Caméra qui tourne**, sans avancer, pendant les 60 premières secondes | 6 s sans bouger les pieds : petite manette avec le stick gauche allumé, et « Avance » | 12 s : la caméra se recentre doucement derrière l'avatar, face à la cible | — |

Notes :
- Ces aides ne s'affichent qu'**une fois par notion et par profil**. Un joueur qui revient ne les voit plus, sauf s'il reste 30 s ou plus sans progresser : alors seulement le niveau 1.
- La **manette dessinée** est le changement le plus utile à E. Le mot « Carré » n'aide pas quelqu'un qui découvre la manette ; montrer la place du bouton, si. Image à faire par l'Art (style du carnet). En attendant, on peut utiliser l'icône de Roblox (`GetImageForKeyCode`) sur un contour de manette.
- **La panne des empreintes reste la priorité n°1** (Lead) : les niveaux 1 et 2 s'appuient sur elles.
- **Partie qui commence de nuit** (1 nouveau joueur sur 4) : empreintes et Lueur plus lumineuses la nuit, ou 1re session toujours de jour. Le choix revient au Lead et au créateur.

### 4.2 Textes : un mot simple, une icône, une seule explication

Règles :
1. **Une consigne = 6 mots au plus**, avec un verbe et l'icône de la touche **avant** le verbe : « [Carré] Faire payer ».
2. **Jamais de pourcentage** dans le début (« +45 % de clients ») : on écrit « + de skieurs », avec une icône de skieur et le nombre réel ensuite (« +2 skieurs/min » ; le nouveau début l'a déjà).
3. **Un mot de jeu est expliqué une seule fois**, au moment où il apparaît pour la 1re fois, en 5 mots, puis il est utilisé seul.
4. **Les répliques de Marcel qui demandent une action restent** jusqu'à ce que l'action soit faite, dans une petite puce sous l'argent (comme la ligne « prochain achat »). Les répliques d'ambiance gardent leur durée.
5. **Temps de lecture** : 2 s + longueur ÷ 14, comme aujourd'hui. Si le joueur ne bouge pas pendant la réplique, elle reste **jusqu'à 2 fois plus longtemps** (il lit). Réglage proposé dans Paramètres › Confort : « Vitesse des dialogues : Normale / Lente / Jusqu'à un appui » (aucun avantage, conforme à DEC-018).

| Mot ou signe | Problème pour D / E | Proposition |
|---|---|---|
| **Plaque** | D : « une plaque ? » ; E : ne voit qu'un rond par terre | 1re fois : « Marche sur le rond qui brille ». Ensuite « plaque » seul : D l'a vu, E suit la lumière. |
| **Encaisser** | Mot de commerçant ; E ne le connaît pas | Invite « [Carré] Faire payer ». 1re fois, sous la bulle du client : « Chaque client paie quand tu appuies ». Le mot « Encaisser » disparaît du début. |
| **Venir 1 … Venir 10** (plaques du panneau d'accueil) | Personne ne comprend « Venir » | « Plus de skieurs » + icône de skieurs + niveau en pastille (1, 2, 3…). Pour le nouveau début, c'est déjà « l'arche » : « Arche · plus de skieurs ». |
| **+45 % de clients** | % illisible pour E | « + de skieurs », puis « +2 skieurs/min » qui vole depuis la plaque. |
| **Prime** | Compris à peu près | « Bonus ! » avec des billets verts qui volent vers l'argent. |
| **Réputation, étoile** | « Une note ? » | 1re étoile : « Une étoile ! Tes skieurs sont contents » (une fois). Ensuite, les étoiles seules. |
| **Niveau, XP, ❄** | E ne comprend pas, D se demande à quoi ça sert | Ne pas les expliquer avant d'en avoir besoin (carte « L'arbre de Steve », §5). Le nombre d'XP n'est pas montré pendant le Réveil, seulement la barre. |
| **Maintiens pour réparer** | « Maintiens » : E appuie puis lâche | « Garde [R2] appuyé », avec l'anneau qui se remplit autour de l'icône. |
| **Coffre de glace** | E : « un coffre ? » ; « de glace » ajoute un mot de plus | 1re fois : « Un coffre au trésor ! Ouvre-le ». Le mot « glace » est gardé pour plus tard. |
| **Légendaire, Épique, Rare…** | E et D ne connaissent pas l'échelle | 1re révélation : le mot de rareté + **un nombre de pierres ou d'étoiles** (1 à 6) + « très rare ! » en dessous (une seule fois). Toujours le mot, jamais la couleur seule. |
| **Collection** | « Où est passé mon objet ? » | On **montre** : l'objet vole dans le bouton, le bouton s'allume, et « Rangé ici » s'affiche 3 s. |
| **×2, Fête ×2** | « ×2 de quoi ? » | « Argent ×2 pendant 5 min », avec un petit sablier sur la plaque de l'argent. La Fête garde son nom, mais le 1er texte dit ce qu'elle fait. |
| **Vitesse ×2** | E : une touche de plus | Voir §5, carte 1. |
| **Onglet, L1 / R1** | E ne sait pas changer d'onglet | Un menu ouvert pour la 1re fois s'ouvre **sur la bonne page**, avec un seul choix conseillé ; L1 / R1 sont montrés plus tard. |
| **Carnet, « Choisis ton plan »** | « Un plan de quoi ? » | « Choisis le style de ta station », avec des **images** en grand ; le style conseillé est déjà choisi. |
| **Capacité, patience** | Mots abstraits | On ne les écrit pas : anneau autour du client (vert → orange → rouge), et 1er départ expliqué (§4.3). |

### 4.3 Rythme : une notion à la fois, et seulement quand la précédente est acquise

1. **La file des nouveautés de la carte** (au plus une toutes les 60 s environ, 60 à 90 s de calme après un grand moment) est la mesure qui aide le plus E. Je la garde telle quelle.
2. **Ajout : verrou de compréhension.** La nouveauté suivante attend que le joueur ait **utilisé une fois** la précédente :
   - la 2e plaque (location) n'est guidée qu'après **2 clients payés par le joueur lui-même** ;
   - la plaque « Embaucher Léa » n'est montrée qu'après **un achat payé avec l'argent des clients**.

   A fait tout ça en quelques secondes : pour lui, rien ne change. Pour D et E, chaque geste est appris avant le suivant.
3. **1er départ d'un client** (patience) : les 2 premiers clients à bout de patience **ne partent pas**. Ils tapent du pied, avec un son de soupir. Le 1er départ réel affiche une seule fois : « Il a trop attendu. Fais payer plus vite, ou embauche ! ». Effet sur l'argent : presque nul. **Décision pour le Lead et l'Économie.**
4. **Après la cinématique** : pas de carte, de menu ni de plaque nouvelle pendant 60 s. La station tourne et la musique continue : c'est le cap du créateur (§5).
5. **Rien de nouveau ne s'ouvre pendant que E est perdu** : si une aide de niveau 2 ou 3 est à l'écran, la file des nouveautés attend.

### 4.4 Retours visuels : montrer au lieu d'expliquer

- **Billets qui volent** : du client au chiffre de l'argent (déjà là), puis, la 1re fois qu'on achète avec l'argent des clients, **de l'argent à la plaque**. La boucle se voit sans un mot.
- **« +2 skieurs/min » qui sort de la plaque achetée** et file vers le compteur de skieurs (prévu dans le nouveau début, à garder ici aussi).
- **Bulle de prix avec une jauge** qui se remplit avec l'argent du joueur (en plus de « Il te manque 16 € »). E comprend « presque plein ». Le prix reste écrit.
- **Plaque verrouillée ou prête** : grise avec cadenas, ou verte qui pulse (DEC-141). Le mot « Prêt ! » est écrit, jamais la couleur seule.
- **Vibrations et sons** (déjà aimés par le créateur) : un « dring » à chaque client payé, un son plus grave et une petite vibration quand l'aide monte de niveau. E entend qu'il se passe quelque chose.
- **Marcel montre** : tant qu'il n'est pas dans le monde, sa réplique d'action s'accompagne de la Lueur bleue, qui va à la cible. Quand il sera un vrai personnage (R15), il **pointe du bras** la cible.
- **Le lagopède du cadeau (DEC-155)** pourrait devenir, après le cadeau, l'**oiseau guide** de DEC-110 n° 4 : il vole vers la cible quand l'aide passe au niveau 2. C'est une idée pour le créateur, pas pour les 10 premières minutes, puisqu'il n'arrive qu'au cadeau.

### 4.5 Ce que chaque changement coûte à A

| Changement | Effet sur A |
|---|---|
| Aides de niveau 1 à 3 | Aucun : il agit avant le délai. |
| Mots simples, icône avant le verbe | Aucun, ou positif (lecture plus rapide). |
| Verrou de compréhension | Aucun : il fait les gestes en quelques secondes. |
| Patience « molle » pour les 2 premiers clients | Aucun : il sert vite. |
| Carrousel au bon moment (§5) | 2 ou 3 cartes au plus, qui se ferment dès qu'il agit. |
| Réglage « Vitesse des dialogues » | Il le laisse sur Normale. |
| Réglage existant « Aides de touches : Toujours / Début / Jamais » (`Settings.ui.keyHints`) | Il peut tout couper. Je propose d'y ajouter « Aides de début : Auto / Discrètes », Auto par défaut. |

---

## 5. Le carrousel au bon moment (retour du créateur)

### 5.1 La forme

Le carrousel n'est plus une fenêtre de 4 cartes d'un coup. C'est un **paquet de 8 cartes de conseil** : chacune sort **seule**, au moment où le joueur en a besoin. On peut les revoir toutes dans Paramètres › Interface › « Conseils ». Ce lien existe déjà (« Tu peux revoir ces conseils »).

**Une carte** (style « Carnet de Steve », DEC-076) :
```
  +-----------------------------------------------+
  | [CONSEIL]                              (O) X  |   <- tampon toujours le même ; Rond / X pour fermer
  |  +-----------+                                |
  |  |  image    |  Plus de skieurs ?             |   <- titre de 3 mots
  |  |  animée   |  [Carré] Améliore ce bâtiment. |   <- une phrase, 10 mots au plus, icône avant le verbe
  |  +-----------+                                |
  +-----------------------------------------------+
```
- **Place** : en bas à gauche, au-dessus de la barre d'objets, toujours au même endroit. Le joueur apprend vite que « là, c'est un conseil ». Elle ne cache ni l'argent, ni les répliques en bas au centre, ni la cible.
- **Taille** : environ 460 × 150 en pixels de référence 1280 × 720 (690 × 225 à 1080p). Texte de 26 en référence (≥ 39 px à la télé), titre de 30.
- **Image** : une **mini-scène animée** de 2 s qui montre le geste (la main sur la plaque, le billet qui vole…). On réutilise les mini-scènes du carrousel actuel (`Strings.Onboarding.Scene`, vraies briques du jeu). Avec « Réduire les mouvements », l'image est fixe.
- **Une seule phrase**, l'icône de la touche selon l'appareil (manette, clavier ou tactile ; sur tactile, un mot, jamais une icône seule).
- **Le joueur n'est jamais arrêté** : la carte n'est pas une fenêtre, elle ne prend pas la sélection de la manette et le jeu continue. C'est la règle du HUD (rien de choisissable dans le HUD).
- **Elle se ferme** :
  1. **dès que le joueur fait ce qu'elle dit** (petite coche verte, « Bravo ! », 0,8 s) ;
  2. ou avec **Rond** (manette), **Retour arrière** (clavier), la **croix X** (souris, toucher). Rond est libre en exploration pendant les 15 premières minutes : la motoneige, qui le prend, est débloquée plus tard (`Config/Snowmobile.Unlock`). **À confirmer par le Lead** ;
  3. ou toute seule, après son temps de lecture × 2 (au moins 10 s), si le joueur ne fait rien. Elle revient alors **une seule fois** au prochain besoin.
- **Compréhension en quelques secondes** : le tampon CONSEIL, toujours le même coin, une image qui bouge et une seule phrase. La 1re carte arrive **juste après une action réussie** (une coche verte), pour que le joueur associe la carte à l'aide.
- **Rythme** : une carte à la fois, au plus une par minute. Elle entre dans la file des nouveautés de la carte et dans la file des messages (`Notices` : elle attend la fin d'une réplique de Marcel).
- **Jamais** pendant la réparation, la cinématique et les 60 s qui suivent (le cap), ni pendant une fenêtre, l'ouverture d'un coffre ou une aide de niveau 2 ou 3.
- **Jamais une carte pour ce que le joueur sait déjà faire** : si l'action a déjà été faite, la carte est marquée « vue » sans s'afficher. C'est ce qui protège A.

### 5.2 Les 8 cartes et leur besoin

| # | Titre | Phrase | Image | Besoin qui la déclenche | Sautée si |
|---|---|---|---|---|---|
| 1 | **Cours plus vite** | « [L1] Cours deux fois plus vite ! » | l'avatar qui accélère, avec des traces de pas | 1re cible à plus de 40 m (panneau d'accueil, téléski), après 3 s de marche | le joueur a déjà appuyé sur L1 |
| 2 | **Ton argent travaille** | « Dépense ton argent : plus de skieurs viendront. » | boucle billet → plaque → skieurs → billet | 1re fois que l'argent suffit pour la plaque suivante et que le joueur ne s'en approche pas pendant 12 s (niveau 2 de §4.1) | le joueur a déjà acheté une plaque avec l'argent des clients en moins de 12 s |
| 3 | **Les pas bleus** | « Suis les pas bleus : ils mènent à la suite. » | empreintes qui s'allument une à une | 1re fois que la cible est hors de l'écran et que le joueur part dans une autre direction pendant 6 s | le joueur a atteint 3 plaques hors de vue sans s'égarer |
| 4 | **Plus beau, plus de monde** | « [Carré] Améliore ce bâtiment : plus de skieurs. » | le guichet qui passe des cubes au bois | 1re invite « Améliorer » (guichet, ~2:17) que le joueur n'utilise pas dans les 5 s | le joueur a amélioré dans les 5 s |
| 5 | **Remplis les pastilles** | « Chaque pastille donne plus de skieurs. » | pastilles qui se remplissent | 1re ouverture d'une fenêtre d'amélioration, à la fermeture, s'il n'a rien acheté | il a acheté une pastille |
| 6 | **Ne fais pas attendre** | « Fais payer vite, ou embauche : sinon ils partent. » | client qui tape du pied, anneau rouge | 1er client dont la patience dépasse la moitié (après le démarrage de la patience) | jamais (cette notion est nouvelle pour tous), mais pas si le joueur est déjà au guichet et appuie |
| 7 | **L'arbre de Steve** | « Tu as des ❄ : [croix haut] Ma station › Arbre. » | un flocon qui va dans une branche | 1er moment calme (rien d'abordable, aucun client en attente) après le niveau 3 | le joueur a déjà ouvert l'arbre |
| 8 | **Un trésor !** | « [Croix] Ouvre le coffre : une surprise t'attend. » | coffre qui s'entrouvre, lumière | juste avant le 1er coffre (Marcel), seulement si le joueur n'appuie pas dans les 5 s | il ouvre dans les 5 s |

Cartes 1, 3 et 4 : ce sont les cartes 4, 4 et 1 de l'ancien carrousel, coupées en deux. Carte 5 : l'ancienne carte 2. Carte 7 : l'ancienne carte 3. Cartes 2, 6 et 8 : nouvelles, pour D et E.

### 5.3 Le cap de la réparation garde sa force

- Pendant **toute la grande réparation** (pylône, câble, gare, R2, lanternes) et **la cinématique**, aucune carte ni aide de niveau 3. Seule l'aide R2 du §4.1 peut s'afficher, parce qu'elle sert le geste.
- Après la cinématique : **60 s de calme** (station qui tourne, musique, « +N skieurs » qui volent). La 1re carte possible est ensuite la carte 6 (patience), seulement quand le besoin arrive (vers 11:30 si la proposition 3 de la carte est acceptée).
- Aujourd'hui, le carrousel de 4 cartes tombe **juste après** la cinématique et lui coupe l'émotion. Avec cette forme, la cinématique est le **dernier** grand moment du Réveil avant le calme : c'est le cap que veut le créateur.

### 5.4 Test sur les 5 profils (estimé)

| Carte | A. Rapide | B. Moyen | C. Flâneur | D. Ne connaît pas | E. Comprend peu |
|---|---|---|---|---|---|
| 1 Cours plus vite | Sautée s'il a trouvé L1, sinon vue 1 s puis fermée par L1 | Vue vers 0:40, utile | Vue, mais il préfère marcher : il la ferme | Vue, utile | Vue. Il cherche L1 : la mini-manette (§4.1) l'aide. S'il ne trouve pas, rien ne bloque |
| 2 Ton argent travaille | Sautée | Sautée, ou vue une fois | Sautée | **Vue vers 0:50 : c'est elle qui lui apprend le tycoon** | Vue vers 1:30, avec l'image (il ne lit pas la phrase) |
| 3 Les pas bleus | Sautée | Sautée la plupart du temps | Vue (il s'égare exprès) : il la ferme | Vue vers 0:40 quand il part vers la piste | Vue tôt. **Elle ne sert que si les empreintes s'affichent** |
| 4 Plus beau | Sautée | Vue 1 fois sur 2 | Vue | Vue, utile | Vue, utile |
| 5 Pastilles | Sautée | Vue | Vue | Vue | Vue, image surtout |
| 6 Ne fais pas attendre | Rarement vue (il sert vite) | Vue | Vue (il flâne) | **Vue, évite « je suis puni »** | Vue, avec la patience « molle » du §4.3 |
| 7 L'arbre | Sautée (il l'ouvre seul) | Vue dans un moment calme | Vue | Vue, mais il ne sait pas encore à quoi sert l'arbre. Acceptable | Vue tard, au 2e passage |
| 8 Un trésor | Sautée | Sautée | Vue (il regarde la scène) | Sautée ou vue | Vue, utile |
| **Total vu** | **0 à 2** | **3 à 5** | **5 à 7** | **6 à 8** | **8** |
| Gêne | aucune | faible | faible (ferme ce qu'il ne veut pas) | aucune | aucune, **à condition que la carte ne parte pas avant qu'il ait vu l'image** (au moins 10 s) |

Point à surveiller : E reçoit 8 cartes en 15 min. Avec « une par minute au plus », il n'y en a jamais deux de suite, mais **il faut que le verrou de compréhension (§4.3) ralentisse aussi les plaques**, sinon les cartes s'ajoutent aux nouveautés au lieu de les remplacer.

---

## 6. Les 5 propositions de la carte, vues par D et E

| # | Proposition de la carte | Pour D et E | Verdict |
|---|---|---|---|
| 1 | Clé de Steve et 3 secrets après 3:00 | Très bon pour E (moins de choses dans la 1re minute) et pour D (il ne part pas explorer). **Compléter** : la location n'est guidée qu'après 2 clients payés par le joueur (verrou §4.3), pour que « Faire payer » soit appris avant le 2e achat. | **Garder + compléter** |
| 2 | Carrousel supprimé, conseils au bon moment | **Remplacée par le retour du créateur** : carrousel gardé, une carte à la fois, au besoin (§5). L1 n'est expliqué qu'à la 1re cible lointaine (carte 1). Option à trancher : Vitesse ×2 **allumée d'office** au 1er lancement (`DEROULE` §6). E n'aurait plus de touche à apprendre, mais à 16 m/s il risque de dépasser les plaques. Je conseille la carte 1 seule. | **Ajuster** (forme du §5) |
| 3 | Patience des clients reportée vers 11:30 | Bon pour tous. Pour E (qui y arrive vers 13-14 min), c'est encore tôt. **Compléter** : les 2 premiers clients à bout ne partent pas, le 1er départ est expliqué (§4.3), et la carte 6 accompagne. | **Garder + compléter** |
| 4 | Coffre de Marcel vers 10:30, 60 s de calme autour, Collection qui s'allume à la fermeture | Les 60 s de calme sont essentielles pour E. **Ajuster** : « coffre au trésor » la 1re fois ; ouverture qui aide en 3 temps (§4.1) ; rareté = mot + nombre de pierres + « très rare ! » ; **l'objet vole dans le bouton Collection** au lieu d'un simple allumage. | **Garder + ajuster** |
| 5 | Cadeau au moins 60 s après un nouveau menu, vers 14:15 ; Boutique avec une seule lueur | **Danger pour E** (§3.5) : « 1re attente de l'argent de plus de 20 s » se déclenche dès 0:30-1:30 chez un joueur qui n'encaisse pas. **Compléter la règle** : l'attente ne compte que **après le carnet** (ou au moins après la réparation), **quand aucun client n'attend au guichet** et **quand aucune aide de niveau 2 ou 3 n'est à l'écran**. Le cadeau : un seul bouton « [Croix] Prendre », puis « Argent ×2 pendant 5 min » avec un sablier sur la plaque de l'argent. La Boutique : on **montre** (le lagopède vole vers le bouton, qui s'allume). | **Garder + compléter** (règle du déclenchement) |

**À ajouter à la carte** (nouveaux, pour D et E) :
- **6.** L'aide qui attend l'hésitation (§4.1), en 3 niveaux.
- **7.** La règle des mots (§4.2) : un mot de jeu expliqué une seule fois, pas de %, icône avant le verbe.
- **8.** Le verrou de compréhension (§4.3).
- **9.** Le carnet de 13:20 : le style conseillé est déjà choisi, « [Croix] Je prends celui-là », et le menu Construire s'ouvre sur **un seul objet** (le télésiège). La réplique de Marcel est coupée en deux : aujourd'hui, « Pose un télésiège neuf (Triangle, onglet Bâtir), puis achète ses sections… » contient 3 notions ; à la place, « [Triangle] Construis le télésiège ! », puis plus tard « Achète ses sections une à une ». Pour D, c'est le moment le plus risqué après la 1re minute.

---

## 7. Et dans le nouveau début (DEC-137, DEC-143, DEC-145) ?

| Constat (début actuel) | Dans le nouveau début | Ce qui change pour D et E |
|---|---|---|
| 1re minute trop chargée | Piste, arche (Welcome1), café, guichet : moins de choses, axe droit, pas de décors | Mieux. Mais E doit encaisser **avant** le café (900 € pour 2 500 €) : le guichet arrive en 2e geste, donc les aides du §4.1 « client » sont encore plus importantes. |
| Encaisser jusqu'à Léa (2:00) | **Léa vers 10:55 ; 81 clients payés à la main** | **Risque fort pour E** : 81 appuis sur Carré, sans savoir pourquoi s'arrêter ou continuer. Il faut le verrou de compréhension, la carte 2, et un « dring » qui monte. **À vérifier au test avec un enfant**. Pour D : il comprend vite, mais il risque de s'ennuyer. |
| R2 maintenu à 7:58 | **R2 vers 1:20** (DEC-145), 3e geste du jeu | E doit apprendre R2 tôt : l'aide R2 du §4.1 (anneau, manette dessinée, appui simple au 3e essai) est indispensable. |
| Cinématique à 8:00, carrousel à 9:15 | Cinématique de 1:21 à 2:08, carrousel juste après | Le cap du créateur arrive à 2:08. Il faut **les mêmes 60 s de calme** après la cinématique, puis les cartes au besoin (§5). |
| « Venir 1-10 » au panneau | **Arche à 10 niveaux** + **flèche verte** qui ouvre une fiche d'amélioration (DEC-137 point 3) | Le mot « Venir » disparaît (bien). Nouvelle notion : « flèche verte = améliorer ». **Carte 4 à adapter** : « La flèche verte : [Carré] améliore ». |
| Coffre de Marcel à 10:00-10:30 | À placer : la Fête ×2 part au carnet (`Daily.FirstPartyAtNotebook`), mais DEC-155 la lie au 1er cadeau « au moment du besoin » | **Deuxième contradiction à trancher** (Studio Director, Économie) : la Fête du nouveau début part au carnet (12:24), alors que DEC-155 veut un cadeau « quand l'argent monte moins vite ». Pour D et E, la règle du §6, proposition 5, s'applique dans les deux cas. |

---

## 8. Tableau final : profil × moment difficile × correction

| Profil | Moment difficile | Correction proposée | Gêne pour A |
|---|---|---|---|
| A | Carrousel de 4 cartes à 9:15 | Cartes au besoin, sautées s'il sait déjà (§5) | — |
| A | 10 décors en zigzag | Décors retirés du parcours guidé (P1 / DEC-137) | — |
| B | Empreintes absentes (10/12) | Trouver la panne (Lead) ; Lueur qui vole à la cible (§4.1 niveau 2) | aucune |
| B, C | Répliques qui se marchent dessus (9:15-10:15) | File des nouveautés de la carte + répliques d'action qui restent en puce (§4.2 règle 4) | aucune |
| C | Inspecte les secrets pendant que les clients attendent | Secrets après 3:00 (proposition 1) | aucune |
| D | Ne reste pas au guichet (0:20-1:00) | Carré qui pulse sur le client à 4 s, manette dessinée à 8 s, « Chaque client paie quand tu appuies » | aucune |
| D | Garde son argent, ne comprend pas « Venir » (0:40-1:10) | Carte 2 « Ton argent travaille », billets qui volent vers la plaque, « Plus de skieurs » au lieu de « Venir », sans % | aucune |
| D | Ne voit pas pourquoi embaucher Léa | Verrou : Léa montrée après un achat avec l'argent des clients ; « Léa fait payer à ta place » | aucune |
| D | Clients qui partent : se sent puni (9:15) | Patience reportée (proposition 3) + 2 premiers départs annulés + 1er départ expliqué + carte 6 | aucune |
| D | Carnet, « Choisis ton plan », Construire à onglets (13:20) | « Choisis le style de ta station », style conseillé déjà choisi, menu ouvert sur le télésiège seul, réplique coupée en deux | aucune |
| D | « ×2 de quoi ? » (cadeau) | « Argent ×2 pendant 5 min » + sablier sur l'argent | aucune |
| E | Ne bouge pas, la caméra tourne (0:00-0:30) | Manette dessinée avec le stick gauche à 6 s, caméra recentrée à 12 s | aucune |
| E | Cherche le Carré, ne connaît pas « Encaisser » | Icône avant le verbe, « Faire payer », manette dessinée avec le bouton allumé | aucune |
| E | Perdu sans empreintes, ou de nuit | Panne des empreintes (Lead) ; Lueur qui vole ; empreintes plus vives la nuit ou 1re session de jour | aucune |
| E | Lit trop lentement les répliques | Répliques d'action qui restent jusqu'à l'action ; temps × 2 si le joueur est immobile ; réglage « Vitesse des dialogues » | aucune |
| E | R2 maintenu : appuie et lâche | Anneau qui se vide doucement, manette avec R2, appui simple au 3e essai | aucune |
| E | Trop de choses après la cinématique | 60 s de calme (cap du créateur), verrou de compréhension, une carte à la fois | aucune |
| E | « Coffre », « Légendaire », « Collection » | « Coffre au trésor », rareté = mot + nombre de pierres + « très rare ! », objet qui vole dans le bouton | aucune |
| E | Le cadeau se déclenche dès la 1re minute | Attente comptée seulement après le carnet, sans client au guichet ni aide à l'écran | aucune |
| E | 81 clients à la main (nouveau début) | Verrou, carte 2, « dring » qui monte ; à tester avec des enfants | aucune |

---

## 9. Vérifier pour de vrai

1. **Test observé, sans aide** : 5 enfants (prévu par `point-tuto-scenario-2026-12-09.md`, avec l'accord des parents) et **1 grand-parent ou parent qui ne joue pas aux tycoons**, sur la PS5, 15 min. On note :
   - le temps jusqu'à la 1re plaque ;
   - le temps jusqu'au 1er client payé et jusqu'au 1er achat avec l'argent des clients ;
   - chaque arrêt de plus de 20 s ;
   - les mots qu'ils demandent ;
   - le moment où ils lâchent la manette.
2. **Analytics** (analyste-statistiques et Lead) : un événement « aide affichée » (notion, niveau 1, 2 ou 3) et « carte de conseil vue ou sautée ». Cela permet de régler les délais (méthode des docs Roblox : le délai d'un indice se place juste après le temps de la plupart des joueurs).
3. **Simulateur** (Économie) : le profil « L'hésitant (enfant) » échoue déjà (75 s mortes). Le refaire tourner avec les aides du §4.1 (temps pour trouver la plaque : 8 s au lieu de 15 s ; c'est déjà l'option `LOST_S` « PROPOSÉ »).

## 10. Qui ferait quoi, si le créateur valide

- **ui-ux** :
  - le carrousel au bon moment (§5) ;
  - les textes (`Strings`) ;
  - les aides de niveau 1 et 2 à l'écran ;
  - la manette dessinée (en attendant l'image de l'Art) ;
  - la jauge sur la bulle de prix ;
  - l'objet qui vole vers son bouton ;
  - le réglage « Vitesse des dialogues ».
- **Lead** :
  - les déclencheurs (temps sans progrès, distance au guichet, argent suffisant) ;
  - le verrou de compréhension ;
  - la patience « molle » ;
  - la règle de déclenchement du cadeau ;
  - Rond pour fermer une carte ;
  - la panne des empreintes ;
  - la nuit du 1er lancement ;
  - les identifiants « vus » des 8 cartes. Il y en a 18 sur 32 dans `Config/Cinematics.SeenIds` : prévoir un champ à part.
- **Économie** : l'effet de la patience « molle » et du verrou sur l'argent à 15 min (presque nul attendu), et le simulateur du profil « hésitant ».
- **Narration** : versions courtes des répliques d'action de Marcel (6 mots au plus).
- **Art** : la manette PS5 dessinée dans le style du carnet, et les 8 images des cartes.
- **QA** : le protocole du test observé (§9).

Sources web : [Roblox Creator Docs, Onboarding techniques](https://create.roblox.com/docs/production/game-design/onboarding-techniques) · [Roblox Creator Docs, Onboarding](https://create.roblox.com/docs/production/game-design/onboarding) · [DevForum, Learn more about FTUE & onboarding](https://devforum.roblox.com/t/learn-more-about-first-time-user-experience-onboarding/2621940).
