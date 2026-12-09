# Cinématiques du village de montagne : « Le village se réveille » et « Le village renaît »

Propriétaire : narrative-designer · Relecteur : Studio Director · Dernière mise à jour : 2026-12-08 · Statut : **généré** (document seulement ; rien n'est codé ni vu en jeu).
Cadre : `docs/design/VILLAGE.md` v1.1 (§1.1 intention, §1.2 déblocage au 1 000e client, §2.2 et §2.3 positions, §3.1 plaque 25, §3.2, §6 train, §8, §14 point 5), DEC-043 (paliers de 8 s), DEC-062, DEC-063, D12 (cinématiques passables, vues par le seul joueur concerné, station qui continue de tourner), D13 (histoire facultative), DEC-050 (aucune marque).
Style : `docs/reports/point-style-cinematique-2026-12-07.md` et le vocabulaire de `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` §1.1 (**Coup**, **Glisse**, **Dérive**, **Fixe**, **Ralenti** avec retour de temps, **Roulis**, **Rebond 12**, **Mots 12**, **Rafale**). Format calqué sur les paliers du grand chalet déjà codés (`Config/CinematicShots` : `SummitDiscovery`, `SummitComplete`, 8 s et courtes de 4 s).
Légende : **[Spec]** repris de VILLAGE.md · **[Bible]** repris de la bible ou du chapitre 1 · **[Ajout]** proposé ici, à valider.

Originalité : plans, répliques et idées sont propres à Mountain Empire. Rien n'est repris d'un autre jeu, film ou livre.

---

## 0. Repères communs

**Coordonnées** : repère de la vallée, comme `Config/ValleyTemplate` et l'ancre `Valley` de `CinematicShots` : **x et z en mètres** (z augmente vers le haut du versant, vers la station ; le village est sous le front de neige, en z négatif), **hauteur en studs au-dessus du sol** à cet endroit (1 m = 2,5 studs). Les points « sujet » (Guichet, Dernier, Gare) sont en **studs dans le repère du sujet** (x à droite, y en haut, **z derrière** le sujet ; devant = z négatif), comme dans `CinematicShots`.

| Repère | Position (m) | Source |
|---|---|---|
| Point d'apparition | (8 ; −78) | VILLAGE §2.2 |
| Guichet (comptoir) | (20 ; −60), clients côté −Z | `ValleyTemplate` `Counter` |
| Entrée des visiteurs | (−30 ; −116) | VILLAGE §2.2 |
| Porte du village `V_Gate` | (0 ; −130) | VILLAGE §2.3 |
| 1re boutique `V_Shop_1` | (−20 ; −150) | VILLAGE §2.3 |
| Place (fontaine) | (0 ; −218) | VILLAGE §2.3 |
| Gare A / B | (−55 ; −342) / (55 ; −342), façade vers la station (+Z), quai côté voie | VILLAGE §2.3 |
| Voie ferrée | z = −358, de x = −185 à 185, tunnels aux deux bouts | VILLAGE §2.2 |
| Auberge A / B | (−70 ; −285) / (70 ; −280) | VILLAGE §2.3 |

**Contraintes de rendu** (`Config/Cinematics`, bible §10.4) respectées par chaque plan : caméra à 120 studs au plus au-dessus du sol (plafond 280), cibles à moins de 600 studs (limite ≈ 650), aucun plan vu du ciel.

**Règles communes aux deux cinématiques**
- **8 s**, coupes sur la grille de 0,25 s, au plus 2 coupes par seconde, **aucun flash** (le flash bleu reste réservé à la Lueur), rafales ≤ 70 %, un seul texte à la fois, ralentis sans chevauchement (règles déjà contrôlées par `ShotRules.Check`).
- Bandes noires fines (6 %), qui se retirent pendant le retour sur la caméra de jeu (comme le grand chalet).
- **Ralentis = accessoires locaux seulement** (pièce, train copié, toit, neige) ; les vrais clients, Léa, les employés et les PNJ du village ne sont jamais ralentis : la station continue de tourner (D12).
- **Vue par le seul joueur concerné** ; les autres joueurs ne voient rien (tout est local).
- **Passable à tout moment** (mêmes touches que l'ouverture : Croix ou Rond, Espace, Entrée, Échap, clic, bouton « Passer » ; `SkipGrace` 0,6 s). Passer = fondu de 0,35 s vers **l'état final** (plaques allumées, bâtiment posé, vrai train rendu), puis le message d'une ligne.
- **Aucune heure forcée** : la cinématique se joue dans la lumière du moment (jour ou nuit, `DayCycleController`) ; la nuit, fenêtres, plaques et lampadaires ressortent mieux, c'est voulu. Les plans regardent le village et la vallée vers le bas ou de côté : le sommet n'est jamais cadré (pas de Lueur dans l'image).
- **Aucune voix imposée** : les répliques de Marcel sont des sous-titres sur la ligne du bas (« Marcel : … »). La version anglaise sert au doublage s'il existe un jour (D13) ; aucune voix n'est commandée.

---

## 1. « Le village se réveille » (ouverture du village, 8 s)

**Quand** [Spec] : au **1 000e client** (`stats.skiersWelcomed`, ≈ 40 min), une seule fois, à la première occasion (jamais pendant une autre cinématique, au moins 60 s après la précédente, `MinGapSeconds`).
**Ce qu'elle raconte** : « Tes clients sont si nombreux que la vallée entière se réveille. » Le village dort depuis trente ans : le petit train passe sans s'arrêter. Puis les **premières plaques** s'allument dans le village endormi : à toi de le réveiller.
**État du monde** [Spec] : 0 plaque achetée, donc **aucune maison réveillée** ; seuls existent les 12 maisons endormies (volets clos), la rue sous la neige, la voie, les tunnels. Le serveur a déjà posé les 3 achats ouverts (porte 150 €, gare : quai 400 € sur A **et** B, 1re boutique 500 €) : **4 plaques**, masquées localement jusqu'à leur temps.

### 1.1 Caméra et montage

| Plan | Temps | Caméra : départ → arrivée | Courbe | Roulis | Ralenti |
|---|---|---|---|---|---|
| **V1 Le 1 000e client** | 0:00 → 0:00,25 | **Rafale** d'ouverture (0,25 s, 60 %) qui cache la coupe depuis la caméra de jeu, **où que soit le joueur** (sommet, pistes, autre bout de la vallée) | — | — | — |
| | 0:00 → 0:00,4 | Sous la rafale : du Guichet (−6 ; 6 ; −22) → **(−3 ; 4 ; −12)** dans le repère du guichet (devant le comptoir, côté clients, un peu à gauche), regard sur le comptoir (0 ; 4 ; 0) | Coup | 0° → 6° | — |
| | 0:00,4 → 0:01,75 | Avance de 1 stud | Dérive | 6° | **Oui, 25 %** de 0:00,5 à 0:00,9 : une **pièce d'or locale** jaillit du comptoir et tourne lentement (effet pièce du jeu, sans chiffre) ; retour de temps à 0:00,9 (« cling ») |
| | 0:01,5 → 0:01,95 | **Rafale** (pic à 0:01,75, 60 %) | — | — | — |
| **V2 Le train passe** | 0:01,75 | **Coupe** sous la rafale | — | — | — |
| | 0:01,75 → 0:02,25 | Sur le quai vide, côté rue : de (−4 ; −348), 8 studs → **(−8 ; −352), 5 studs**, regard le long de la voie vers l'ouest (−60 ; −358), 6 studs | Coup | 0° → 5° | — |
| | 0:02,25 → 0:04,25 | La caméra reste sur place et **suit le train** : le regard glisse de (−60 ; −358) à (40 ; −358) | Dérive | 5° → 3° | **Oui, 30 %** de 0:02,75 à 0:03,15 : la locomotive passe **juste devant le quai** sans ralentir, la neige du quai se soulève, les flocons restent presque suspendus ; retour de temps à 0:03,15 (coup de sifflet) |
| **V3 Les plaques** | 0:04,25 | **Coupe franche** | — | — | — |
| | 0:04,25 → 0:04,75 | Sur la crête est, en plongée de trois quarts : de (175 ; −262), 120 studs → **(165 ; −250), 110 studs**, regard sur (0 ; −236), au sol. Dans l'image : toute la Grand-Rue, de la porte (en haut) à la gare (en bas) | Coup | 4° → 0° | — |
| | 0:04,75 → 0:06,5 | **Orbite lente** de 8° autour de (0 ; −236), dans le sens inverse des aiguilles d'une montre (la caméra remonte un peu vers la station) | Dérive | 0° | — (le vrai monde tourne à vitesse normale) |
| **V4 Retour** | 0:06,5 → 0:07,75 | **Retour exact sur la caméra de jeu**. Si le joueur est à moins de 300 m du village : Glisse. Sinon (sommet, autre bout de la carte) : **Rafale** (0:06,5 → 0:06,9, 60 %) et coupe directe sur la caméra de jeu | Glisse (ou Rafale + coupe) | 0° | — |
| | 0:07,75 → 0:08,0 | Caméra de jeu immobile ; le joueur a la main sans saut | Fixe | 0° | — |

Rythme [Style, règle 1] : V1 part vite et finit sur le ralenti de la pièce ; V2 repart vite et finit en lecture ; V3 repart sur un Coup et finit en orbite lente ; V4 glisse. Jamais deux moments lents de suite.

### 1.2 Ce qu'on voit, son, texte

| Plan | Ce qu'on voit (ce qui bouge) | Son | Texte à l'écran (FR / EN) |
|---|---|---|---|
| **V1** | Le **vrai guichet** : Léa (ou l'employé en place) sert, la file avance à vitesse normale. Une pièce d'or locale saute du comptoir, tourne au ralenti, retombe : c'est le **1 000e client**. | Souffle de la rafale, « cling » au retour de temps | **Rebond 12**, tiers haut, de 0:00,9 à 0:01,65 (sortie avec la coupe) : « **1 000 clients !** » / "**1,000 guests!**" |
| **V2** | Le **quartier de la gare endormi** : quai vide sous la neige, pas de gare (elle n'est pas encore achetée), une maison aux volets clos au fond (45 ; −305) ou (−45 ; −310). Le **petit train** (copie locale : locomotive + 2 voitures) sort du tunnel ouest, passe **sans s'arrêter** et file vers l'est. | Sifflet lointain dans le tunnel à 0:01,75, roulement du train qui grossit, **coup de sifflet** au retour de temps (0:03,15), le roulement s'éloigne | **Mots 12**, ligne du bas, de 0:02,0 à 0:04,5 (elle passe la coupe, comme la ligne 1 de l'ouverture) : « **Marcel : Ce train ne s'arrête plus ici… pas encore !** » / "**Marcel: That train doesn't stop here anymore… not yet!**" |
| **V3** | Le **village endormi vu d'en haut** : 12 maisons aux volets clos, toits lourds de neige, aucune fumée, rue toute blanche ; au fond, le train continue vers le tunnel est. Puis les plaques **s'allument sur les temps**, chacune avec sa lueur verte et son contour tracé en 4 images (stop motion) : **0:04,75** la **porte** (0 ; −130) ; **0:05,25** la **1re boutique** (−20 ; −150) ; **0:05,75** les **deux plaques de la gare** ensemble (−55 ; −342) et (55 ; −342). À **0:06,0**, les 4 plaques pulsent une fois ensemble. | Vent doux ; un « ting » cristallin par groupe de plaques (trois notes qui montent) | — (le montage parle : aucun texte) |
| **V4** | Retour derrière l'avatar ; les plaques restent allumées dans le monde. | Petite fanfare de palier (« Fanfare ») à 0:06,5, vibration de palier | **Mots 12**, tiers haut, de 0:06,6 à 0:07,85 : « **Le village se réveille !** » / "**The village is waking up!**" |

**Jeu d'acteur (Marcel, si un jour il est doublé)** : voix grave et chaude, un peu bourrue ; « Ce train ne s'arrête plus ici… » dit lentement, en regardant le train partir, un peu triste ; un temps ; « pas encore ! » vif, avec un sourire, comme une promesse faite au joueur. EN : same beats, "not yet!" bright and warm.
**Marcel dans l'image** [Ajout, facultatif] : quand son modèle existera, Marcel peut se tenir **de dos au bout du quai** en V2, lanterne **éteinte** à la main (c'est le jour ou il ne fait pas sa ronde ; la lanterne allumée reste liée à la Lueur, bible §12), et lever la tête quand le train passe. Tant qu'il n'existe pas dans le monde, la réplique reste sur la ligne du bas, sans personnage (comme les bulles M1 à M10, ouverture v2.2 §8, E3).

### 1.3 Après la cinématique
- **Message d'une ligne** (4 s, file `Notices`) : voir §3.1.
- 3 achats ouverts, onglet « Village » de « Ma station » avec sa pastille « ! » (déjà prévu par l'UI/UX).
- **Léa** [Ajout, facultatif, bulle au-dessus d'elle au prochain moment calme, au moins 20 s après] : « Mille clients ! Au village, tout le monde en parle ! » / "A thousand guests! The whole village is talking about it!" (reprend le lien Léa-village prévu par l'ouverture v2 §3.1 ; aucun secret).

---

## 2. « Le village renaît » (village complet, 25 / 25, 8 s)

**Quand** : à l'achat de la **dernière plaque** du village, quand le compte passe à **25 / 25**. Attention : ce n'est **pas toujours la plaque 25** (voir §4, point C7) ; la cinématique part donc du **dernier bâtiment acheté**, quel qu'il soit (le plus souvent l'auberge achevée, sinon le bar de glace).
**Ce qu'elle raconte** : la dernière pièce se pose, toute la Grand-Rue brille, le train **s'arrête** et des voyageurs descendent : le village vit comme au temps de Steve. Elle **rime** avec « Le village se réveille » : même train, même quai, mais cette fois il s'arrête.
**État du monde** [Spec] : 25 plaques, 12 maisons réveillées, 16 lampadaires, enseignes, gare à 3 voitures, kiosque en musique, patineurs, clients assis.

### 2.1 Caméra et montage

| Plan | Temps | Caméra : départ → arrivée | Courbe | Roulis | Ralenti |
|---|---|---|---|---|---|
| **R1 La dernière pièce** | 0:00 → 0:00,4 | De la caméra de jeu (le joueur est sur la plaque, devant la façade) → contre-plongée devant le bâtiment « Dernier » : **(6 ; 4 ; −34)** dans son repère, regard sur le haut du bâtiment (0 ; 26 ; 0) pour l'auberge. Pour un petit bâtiment (bar de glace), distance = 1,2 × sa largeur et regard à mi-hauteur | Coup | 0° → −6° | — |
| | 0:00,4 → 0:02,0 | Recul de 2 studs | Dérive | −6° → −3° | **Oui, 25 %** de 0:00,5 à 0:00,9 : **le toit descend en place** dans une bouffée de neige (auberge) ou le bar de glace sort de la neige (igloos) ; retour de temps à 0:00,9 (« pouf ») |
| **R2 La Grand-Rue** | 0:02,0 | **Coupe franche** | — | — | — |
| | 0:02,0 → 0:02,5 | **Travelling avant rapide** sous l'arche de la porte : de (0 ; −122), 7 studs → **(0 ; −168), 6 studs**, regard sur la place (0 ; −215), 5 studs | Coup | 0° → 6° | — |
| | 0:02,5 → 0:03,75 | Avance lente vers la place | Dérive | 6° → 2° | — |
| **R3 Le train s'arrête** | 0:03,75 | **Coupe franche** | — | — | — |
| | 0:03,75 → 0:04,25 | Sur le quai, côté rue de la gare choisie (gx = −55 ou 55) : de (0,3 × gx ; −350), 8 studs → **(0,45 × gx ; −354), 5 studs**, regard sur (gx ; −357), 5 studs | Coup | 0° → 4° | — |
| | 0:04,25 → 0:05,5 | Presque immobile | Dérive | 4° → 0° | **Oui, 30 %** de 0:04,5 à 0:04,9 : le train (copie locale, 3 voitures) **freine et s'arrête** devant le quai, la neige gicle des roues ; retour de temps à 0:04,9 (cloche de l'horloge) |
| **R4 Le village entier** | 0:05,5 → 0:06,0 | **Sans coupure**, la caméra s'élève et recule : du quai → **(0 ; −368), 120 studs**, plongée sur la Grand-Rue, regard sur (0 ; −215), au sol | Coup (vers le haut) | 0° | — |
| | 0:06,0 → 0:06,75 | Lecture : toute la rue allumée, de la gare à la porte | Dérive | 0° | — |
| **R5 Retour** | 0:06,75 → 0:07,75 | **Retour exact sur la caméra de jeu** (le joueur est au village : toujours une Glisse) | Glisse | 0° | — |
| | 0:07,75 → 0:08,0 | Caméra de jeu immobile ; le joueur a la main | Fixe | 0° | — |

### 2.2 Ce qu'on voit, son, texte

| Plan | Ce qu'on voit (ce qui bouge) | Son | Texte à l'écran (FR / EN) |
|---|---|---|---|
| **R1** | Le dernier bâtiment se complète au ralenti. Puis, sur les temps : **0:01,25** l'échafaudage disparaît en **stop motion** (4 images) dans une petite bouffée de neige (auberge seulement) ; **0:01,5** l'enseigne « Auberge » s'allume (ou le bar de glace bleuté). L'avatar du joueur est dans l'image, au pied de la façade. | « Pouf » au retour de temps, « fwoump » de l'enseigne | — |
| **R2** | La Grand-Rue **vivante** : lampadaires en quinconce, vitrines « Boutique », terrasse du café, sapin illuminé avec son étoile, fontaine gelée, kiosque ; les vrais PNJ marchent à vitesse normale. À **0:02,5**, toutes les lumières de la rue (lampadaires, vitrines, fenêtres, guirlandes) **pulsent une fois ensemble**, plus fort pendant 0,3 s. | Musique douce du kiosque (son 3D réel), « ting » de la pulsation | **Mots 12**, ligne du bas, de 0:02,1 à 0:05,0 (passe la coupe vers R3) : « **Marcel : Tout le village est réveillé… comme au temps de Steve !** » / "**Marcel: The whole village is awake… just like in Steve's day!**" |
| **R3** | La gare complète (bâtiment, horloge, verrière). Le train à 3 voitures **s'arrête** ; à **0:05,0** les portes s'ouvrent, **3 voyageurs** (copies locales des visiteurs P9) descendent avec leurs skis et partent vers la rue ; l'un fait un signe de la main. | Sifflet à 0:03,75, freins (« pschh »), **cloche de l'horloge** au retour de temps (0:04,9), portes | — |
| **R4** | Le village entier vu d'en haut, de la gare à la porte : 12 maisons aux fenêtres chaudes, fumées des cheminées, patinoire, igloos en lisière. Les voyageurs montent la rue. | La musique du kiosque s'éloigne, fanfare de palier (« Fanfare ») à 0:05,5, vibration de palier | **Mots 12**, tiers haut, de 0:05,6 à 0:07,85 : « **Le village renaît !** » / "**The village is alive again!**" |
| **R5** | Retour derrière l'avatar, devant le bâtiment achevé. | Ambiance du village | (titre jusqu'à 0:07,85) |

**Jeu d'acteur (Marcel)** : ému mais retenu ; « Tout le village est réveillé… » dit doucement, presque pour lui-même ; un petit « hum » possible avant « comme au temps de Steve ! », qui finit sur un sourire. Aucune tristesse lourde. EN : same, warm, slightly moved.
**Pourquoi cette réplique** : elle dit l'idée du village (§1.1 de la spec : la station de Steve faisait vivre la vallée) sans rien révéler des secrets (bible §12 : ni la Lueur, ni la fermeture, ni la grotte).

### 2.3 Après la cinématique
- **Message d'une ligne** (4 s) : voir §3.2.
- **Léa** [Ajout, facultatif, bulle au prochain moment calme] : « Mamie Jo dit que la Grand-Rue n'a jamais été aussi belle ! » / "Grandma Jo says Main Street has never looked this good!" (Mamie Jo reste évoquée, jamais montrée, ouverture v2 §3.1.)

---

## 3. Messages d'une ligne

### 3.1 Ouverture (1 000e client)
- **Aujourd'hui (codé par l'UI/UX, dans un fil de travail en cours)** : « Ta station a accueilli son 1 000e client : le village se réveille ! »
- **Proposé** : « **1 000 clients ! Le village se réveille : descends le voir !** » / "**1,000 guests! The village is waking up: go down and see!**"
- **Pourquoi** : la cinématique finit déjà sur « Le village se réveille ! » ; le message garde la cause (1 000 clients) et ajoute **l'action** (le village est en bas, sous le front de neige, à 52 m du point d'apparition). Plus court (52 caractères contre 66), lisible par un enfant. Le texte actuel reste correct si l'UI préfère le garder.
- **Point à corriger dans les deux cas** : la chaîne actuelle est `"…son {count}e client…"`. Avec `count = 1000`, elle affiche « 1000e » sans espace ; en français on écrit « 1 000e ». Le seuil étant fixe (`UnlockClients = 1000`), le plus simple est d'écrire « 1 000 » en dur, ou de formater le nombre avec l'espace des milliers.
- **Cinématiques désactivées** : pas de prise de caméra ; les 4 plaques apparaissent avec leur effet habituel ; un sifflet de train lointain ; le même message d'une ligne ; la réplique de Marcel passe sur la ligne du bas au moment calme suivant (3 s, « Marcel : Ce train ne s'arrête plus ici… pas encore ! »).

### 3.2 Village complet (25 / 25)
- **Aujourd'hui (fil UI/UX en cours)** : « Le village renaît : il est complet ! »
- **Proposé** : « **Village 25 / 25 : tous ses habitants sont revenus !** » / "**Village 25 / 25: everyone has come home!**"
- **Pourquoi** : le titre de la cinématique dit déjà « Le village renaît ! » ; le message donne le compte (comme les autres messages de plaque, « Village 7 / 25 ») et ferme l'histoire des maisons endormies. Si les cinématiques sont désactivées, garder le texte actuel « Le village renaît : il est complet ! », qui porte alors seul le moment.

---

## 4. Cohérence avec le chapitre 1 et la bible (relu le 2026-12-08)

Relu : `NARRATIVE_BIBLE.md`, `CHAPITRE_01_HERITAGE.md` v1.2, `CINEMATIQUE_OUVERTURE_V2.md` v2.2, `Strings.Cinematic.Opening` (ouverture de 21 s validée : « Ses pistes se sont endormies sous la neige. »), VILLAGE.md v1.1.

**Cohérent (rien à changer)**
- C1. **« Endormi depuis trente ans »** : la station de Steve a fermé il y a trente ans [Bible] ; sans skieurs, le train a cessé de s'arrêter. Le mot « endormi » rime avec l'ouverture (« Ses pistes se sont endormies sous la neige ») : le village est la suite logique du réveil des pistes.
- C2. **Le joueur n'arrive pas en train** : l'ouverture de 21 s le montre arriver à pied dans la neige ; le prologue de 69 s (journal) le fait arriver en vieille cabine. Aucun des deux ne contredit « le train ne s'arrête plus ici ».
- C3. **Calendrier** : chapitre 2 ouvert à ≈ 12:41, télésiège de Steve jusqu'à ≈ 26 min (chapitre 3), site du chalet 28-34 min, village à ≈ 40 min. L'écart de 60 s entre deux cinématiques suffit ; le village n'est ni une mission ni un chapitre (D13 : rien n'est verrouillé par l'histoire, et le village s'ouvre même sans avoir touché à l'histoire).
- C4. **Secrets** : aucun plan ne cadre le sommet ni la Lueur ; la lanterne de Marcel, s'il apparaît, est éteinte ; aucune réplique ne parle de la fermeture, de la grotte ni de la carte.

**Points à trancher ou à corriger (classés)**
- **C5. Le village est-il habité ? (à trancher par le créateur)** Le chapitre 1 et l'ouverture parlent d'**habitants** : « Au village, on parle déjà de ta station » (Marcel, 1.2), « Au village, certains disent que c'est la lune sur la glace » (Marcel), Léa est « **une jeune femme du village d'en bas** » qui arrive « par le chemin du village », et sa grand-mère Mamie Jo y vit. Or la spec montre **12 maisons toutes fermées** jusqu'à la 2e plaque, et aucune lumière. Ce n'est pas une contradiction tant que « endormi » veut dire « presque vide » ; mais un enfant qui descend voir le village de Léa n'y trouvera aucune fenêtre allumée. **Proposition** : une seule fenêtre chaude et une fumée de cheminée **dès le début**, dans une maison endormie près de la place (« chez Mamie Jo », jamais nommée à l'écran), hors du compte des 12 réveils (0 octet ; le modèle a déjà ses 2 états). Alternative sans rien changer : écrire que Léa et Mamie Jo vivent « plus bas dans la vallée », hors de la carte. Ma recommandation : la fenêtre allumée (indice de vie, donne envie de descendre).
- **C6. Deux « gares » (à corriger dans les textes, pas dans le monde)** : dans le chapitre 1, « **la gare** » et « **le quai de la gare** » désignent la **gare historique de Steve** (au front de neige : rideau du guichet, Marcel, l'enveloppe de la mission 1.3 posée « sur le quai de la gare »). Le village ajoute une **gare du petit train** avec son quai. Un enfant qui lit « sur le quai de la gare » risque de chercher au village. **Proposition** : dans les textes du village (plaques, journal, messages), écrire « gare du village » quand la place le permet (l'enseigne posée sur le bâtiment peut rester « Gare ») ; dans les textes d'histoire, écrire « la gare de Steve » ou « la vieille gare ». Aucun changement de nom de clé.
- **C7. Déclencheur de « Le village renaît » (à corriger dans la spec)** : VILLAGE §3.1 accroche la cinématique à la **plaque 25** (auberge, toit). Mais avec 3 achats ouverts, la dernière plaque achetée peut être la **24** (bar de glace : ordre 23, 25, 24 possible, puisque 24 n'exige que 23). La cinématique doit donc partir **au 25e achat, quel qu'il soit** (ce que fait déjà le message « 25 / 25 » de l'UI) ; R1 cadre le dernier bâtiment acheté. À reporter par le game-economy-designer dans §3.1.
- **C8. D'où viennent les 1 000 premiers clients ?** Avant l'ouverture, le train ne s'arrête pas : les clients doivent donc arriver **à pied, par la route de la vallée** (en haut du village ou par la Grand-Rue enneigée), jamais en descendant du train. À vérifier par le Lead dans `VisitorService` / `VisitorController` quand le train existera (le train ne fait descendre personne avant la plaque 2).
- **C9. Détails à mettre à jour ailleurs (pour mémoire)** : l'ouverture v2 §3.1 dit encore « village ≈ 20 à 30 min » (DEC-062 : ≈ 40 min) ; je le corrigerai à la prochaine version de ce document. Le nom du village n'est toujours pas affiché (spec §13) : je n'en propose pas ici.

---

## 5. Ce dont le code a besoin (pour le Lead ; aucune ligne de code ici)

### 5.1 Appel et séquences
- `VillageLifeController.PlayMilestone("Open" | "Complete")`, sur le modèle de `CinematicController.PlayMilestone` du grand chalet : **4 séquences** dans `Config/CinematicShots` :

| Séquence | Durée | Contenu |
|---|---|---|
| `VillageOpen` | 8 s | V1 à V4 (§1.1) |
| `VillageOpenShort` (réglage « courtes ») | 4 s | Rafale d'ouverture 0 → 0,25 ; **V3** de 0 à 2,5 (Coup 0 → 0,4, orbite de 5°, plaques à 0,75 / 1,25 / 1,75, pulsation 2,0) ; **V4** de 2,5 à 4,0 ; titre « Le village se réveille ! » de 2,6 à 3,85. Pas de pièce, pas de train, pas de réplique (elle passe sur la ligne du bas au moment calme suivant). |
| `VillageComplete` | 8 s | R1 à R5 (§2.1) |
| `VillageCompleteShort` | 4 s | **R1** de 0 à 1,5 (ralenti 0,4 → 0,7, échafaudage à 1,0, enseigne à 1,25) ; **R4** de 1,5 à 2,75 (coupe franche, directement en haut) ; **R5** de 2,75 à 4,0 ; titre « Le village renaît ! » de 1,6 à 3,85. Pas de train. |

- **Déclencheurs** : `Open` au `ProgressEvent` `VillageOpened` (le serveur l'envoie une fois ; bit « intro vue » de `vg`) ; `Complete` au `ProgressEvent` `VillagePlate` dont `count` vaut 25. Aucun bit de sauvegarde de plus pour `Complete` (le 25e achat n'arrive qu'une fois). Rien n'est rejoué après une reconnexion.
- **Moment** : à la première occasion : pas d'autre cinématique, au moins `MinGapSeconds` (60 s) après la précédente, aucun menu ni dialogue ouvert, pas en mode construction, pas pendant une session de damage. Le message d'une ligne attend la fin (file `Notices`, déjà prévu par l'UI/UX).
- **Gel** : comme les autres paliers (commandes gelées pendant la cinématique). Proposé : refuser les achats de plaques du village pendant 8 s après `VillageOpened` (comme `EconomySummit.CinematicLockSeconds`), pour qu'une plaque ne soit pas achetée avant d'avoir été montrée.

### 5.2 Sujets, accessoires et temps (« beats ») de la scène `VillageScene`
| Élément | `VillageOpen` | `VillageComplete` |
|---|---|---|
| Sujets | `Counter` (guichet, `ValleyTemplate.Counter`, face aux clients) ; points `Valley` du §1.1 | `Last` (centre de l'emprise du dernier bâtiment acheté, **site A ou B lu dans `VillageState`**, face hors de sa façade) ; `Station` (gare, site lu dans `VillageState`, gx = −55 ou 55) ; points `Valley` du §2.1 |
| Accessoires locaux | Pièce d'or (effet pièce sans chiffre) ; **copie locale du train** (locomotive + 2 voitures) qui sort du tunnel ouest à 0:01,75 et roule à ≈ 20 m/s, ralentie avec le reste à 30 % de 2:75 à 3:15, retirée à la fin | **Copie locale du train** (3 voitures) qui s'arrête au quai à 0:04,9 ; **3 voyageurs** (copies des visiteurs P9) qui descendent à 0:05,0 et marchent vers la rue ; tout est retiré à la fin |
| Masqué localement pendant la cinématique (`LocalTransparencyModifier`) puis rendu | Le **vrai train** du village ; les **4 plaques** jusqu'à leur temps | Le **vrai train** ; l'élément neuf du dernier bâtiment jusqu'à `LastBuilt` ; l'**échafaudage** reste visible jusqu'à `ScaffoldOff` |
| Beats | `Coin` 0,5 ; `TrainFrom` 1,75 ; `TrainPass` 2,75 ; `PlatesGate` 4,75 ; `PlatesShop` 5,25 ; `PlatesStation` 5,75 ; `PlatesPulse` 6,0 | `LastBuilt` 0,5 ; `ScaffoldOff` 1,25 ; `SignOn` 1,5 ; `StreetGlow` 2,5 ; `TrainStop` 4,5 ; `ClockBell` 4,9 ; `DoorsOpen` 5,0 |
| Ralentis | 0,5 → 0,9 (25 %) ; 2,75 → 3,15 (30 %) | 0,5 → 0,9 (25 %) ; 4,5 → 4,9 (30 %) |
| Rafales | 0 → 0,25 (60 %) ; 1,5 → 1,95 (pic 1,75, 60 %) ; 6,5 → 6,9 seulement si le joueur est à plus de 300 m | aucune |
| Flashs | aucun | aucun |
| Bandes noires | 6 % de 0 à 6,5, puis 0 à 8,0 en glissant | 6 % de 0 à 6,75, puis 0 à 8,0 en glissant |
| Textes (style, place, entrée → sortie) | `OpenCount` Bounce, haut, 0,9 → 1,65 (sortie avec la coupe) ; `OpenMarcel` Words, bas, 2,0 → 4,5 ; `OpenTitle` Words, haut, 6,6 → 7,85 | `CompleteMarcel` Words, bas, 2,1 → 5,0 ; `CompleteTitle` Words, haut, 5,6 → 7,85 |
| Sons (repères) | `Cling` 0,9 ; `Whistle` 1,75 et 3,15 ; `TrainRun` 1,75 → 4,25 ; `Ting` 4,75 / 5,25 / 5,75 ; `Fanfare` 6,5 | `Pouf` 0,9 ; `Lantern` 1,5 ; `Ting` 2,5 ; `Whistle` 3,75 ; `Brakes` 4,5 ; `ClockBell` 4,9 ; `Fanfare` 5,5 |

- **Sons nouveaux** : `Whistle` (sifflet de petit train), `TrainRun` (roulement), `Brakes` (freins, souffle), `ClockBell` (cloche d'horloge de gare). À chercher dans la bibliothèque **gratuite** de Roblox (créateur ProSoundEffects, comme le reste du jeu) par le Studio Director ; rien d'importé par moi. Repli tant qu'ils manquent : silence pour `TrainRun` et `Brakes`, `Ding` pour `ClockBell`, `Ting` pour `Whistle`. Les vrais sons du train de la spec (§10 : 3 sources 3D) peuvent servir les deux.
- **Chargement (StreamingEnabled)** : si le joueur est loin (sommet, autre vallée), demander le chargement autour de (0 ; −240) et du guichet avant de prendre la caméra (comme `StreamAheadMeters` de l'arrivée), avec un délai maximal ; si le village n'est pas chargé à temps, jouer la **version désactivée** (§3.1) plutôt qu'une image vide.
- **Fin exacte sur la caméra de jeu** (`GameCamera` / `GameFocus`) ; passer = fondu de 0,35 s vers l'état final, tous les accessoires retirés et tout ce qui était masqué rendu, dans la même image.

### 5.3 « Réduire les mouvements »
| Plan | Normal | Avec « Réduire les mouvements » |
|---|---|---|
| V1, R1 | Coup, roulis | Plan fixe à la position d'arrivée, cadre droit ; ralenti gardé (ce n'est pas un mouvement de caméra) |
| V2, R3 | Coup puis caméra qui suit le train | Plan fixe, regard fixe sur le quai ; le train traverse l'image |
| V3 | Coup et orbite | Plan fixe à l'arrivée ; les plaques s'allument en fondu, sans contour tracé |
| R2 | Travelling rapide sous l'arche | Plan fixe sur la place depuis (0 ; −175), 6 studs |
| R4 | Montée sans coupure | Fondu de 0,3 s vers le plan large, fixe |
| V4, R5 | Glisse | Fondu de 0,4 s vers la caméra de jeu |
| Textes | Rebond 12, Mots 12 | Apparition en 2 images (fondu), sans rebond ni rotation |

---

## 6. Demandes aux autres agents (via le Studio Director)
- **Lead Luau** : séquences et scène du §5 ; déclencheurs `VillageOpened` et `VillagePlate` (`count` = 25, quel que soit le dernier bâtiment, C7) ; verrou d'achat de 8 s ; chargement avant la caméra ; copies locales du train et des voyageurs, vrai train masqué ; vérifier qu'avant la plaque 2 aucun client ne descend du train (C8).
- **UI/UX** (`Strings.luau`) : clés proposées `Strings.Cinematic.Village.OpenCount` (« 1 000 clients ! »), `OpenMarcel` (« Marcel : Ce train ne s'arrête plus ici… pas encore ! »), `OpenTitle` (« Le village se réveille ! »), `CompleteMarcel` (« Marcel : Tout le village est réveillé… comme au temps de Steve ! »), `CompleteTitle` (« Le village renaît ! ») et leurs versions dans `Strings.CinematicEnglish.Village` (§1.2, §2.2) ; `Strings.Village.Opened` et `Strings.Village.Reborn` (§3, avec le « 1 000 » écrit avec son espace) ; `Strings.Story.Lea.VillageOpen` et `Strings.Story.Lea.VillageComplete` (bulles facultatives, §1.3, §2.3) ; « gare du village » dans les textes du village (C6).
- **Game & Economy** : §3.1 de VILLAGE.md, cinématique « Le village renaît » au **25e achat** et non à la plaque 25 (C7) ; si le créateur choisit la fenêtre allumée de C5, l'ajouter à la règle 6 du §3.2 (hors du compte des réveils). Aucune valeur nouvelle, aucune prime.
- **Art** : rien de neuf exigé (train, visiteurs P9, maisons endormies, échafaudages déjà commandés) ; Marcel de dos au bout du quai quand son modèle existera (facultatif, §1.2).
- **Studio Director** : sons `Whistle`, `TrainRun`, `Brakes`, `ClockBell` dans la bibliothèque gratuite (§5.2).

## 7. Questions pour le créateur (classées)
1. **Le village est-il un peu habité dès le début ?** Une seule fenêtre allumée et une cheminée qui fume, « chez la grand-mère de Léa », avant tout achat (recommandé), ou un village totalement fermé jusqu'à la 2e plaque (C5) ?
2. **Les répliques de Marcel** : « Ce train ne s'arrête plus ici… pas encore ! » (ouverture) et « Tout le village est réveillé… comme au temps de Steve ! » (village complet) te conviennent-elles ?
3. **Le message du 1 000e client** : garder « Ta station a accueilli son 1 000e client : le village se réveille ! » ou passer à « 1 000 clients ! Le village se réveille : descends le voir ! » (recommandé) ?
