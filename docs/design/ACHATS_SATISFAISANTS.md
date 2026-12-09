# Achats satisfaisants : ce que le joueur voit et ressent à chaque achat (DEC-095)

Dernière mise à jour : 2026-12-09 (v1.1 : chiffres refaits après le calage convergé de la courbe B, relecture QA) · Propriétaire : game-economy-designer · Relecteurs : ui-ux (retours), lead-luau-developer (événements)
Cadre : DEC-095 (achats rapprochés, **chacun satisfaisant**), DEC-093 (courbe B, affluence, boosts gagnés), D11 (aucun multiplicateur vendu, l'argent vient des clients servis), DEC-020 (`Feedback.Play`), DEC-050 (plaques carrées), DEC-056 (objets qui sortent de la neige), DEC-076 (style carnet de Steve).
Statut : **proposée, simulée** (`tools/validation/economy_satisfying_buys_sim.py`, **exécuté localement** le 2026-12-09 après le calage convergé : 8 contrôles sur 8). **Aucune valeur n'est écrite dans la Config** et rien n'est branché : la couche B elle-même est encore `Enabled = false`.

## 0. En bref

- **Trois niveaux de retour**, du plus fréquent au plus rare : **petit** (chaque niveau sans fin, toutes les 0,75 min environ), **visible** (un objet change dans le monde, ou une étoile de ligne : au plus **9,3 min** d'écart pour le joueur central), **gros moment** (palier de renommée, morceau de chalet, style, exception, grand palier de ligne : **1 toutes les 15 min en moyenne, au plus 43 min d'écart**).
- **Le gain s'affiche toujours en euros par minute** (« +37,9 M €/min »), jamais en pourcentage. En fin de partie, un niveau sans fin ajoute 0,11 % de la recette : en pourcentage, ce serait décevant ; en euros, c'est un vrai nombre.
- **Étoile de ligne tous les 5 niveaux** d'une ligne sans fin : ce niveau rapporte **×2** (les 4 autres un peu moins : le total ne change pas, la courbe B reste tenue à ±7 %). Elle est **décalée d'une ligne à l'autre**, sinon les 6 lignes ont leur étoile dans la même minute, puis plus rien pendant 38 min.
- **Grand palier de ligne tous les 50 niveaux** : un nouvel élément de décor sur le bâtiment de la ligne (fanions, lumières, enseigne, extension). C'est lui qui remplit les longs paliers 8 à 10, où il n'y a presque plus d'objets uniques.
- **Au palier 10, chaque exception ouvre la part suivante des niveaux sans fin** : les 9 exceptions s'étalent sur 6 h 13 (une toutes les 47 min) au lieu de tomber dans les 11 dernières minutes.
- **Jalons de nombre d'achats** (100, 250, 500, 1 000, 1 500, 2 000, 2 500) : un coffre gagné et une page du carnet, **jamais d'argent** (comme les quêtes du jour, DEC-090).
- **D11 respectée** : rien n'est vendu en Robux, aucune prime ni aucun multiplicateur n'est ajouté. Le ×2 de l'étoile est pris sur les autres niveaux de la même ligne.

## 1. Les trois niveaux de retour

| Niveau | Quand | Ce que le joueur voit et entend | Durée | Fréquence (joueur central, simulée) |
|---|---|---|---|---|
| 1. Petit | Niveau sans fin ordinaire, petit décor, coffre Pin | Pop de la carte, son court, « +x €/min » qui vole jusqu'au compteur de recette, un **groupe de 3 à 5 skieurs** qui arrive au bâtiment de la ligne | ≤ 1 s, n'arrête jamais le joueur | 2 304 niveaux sans fin en 29 h, un toutes les 0,75 min |
| 2. Visible | Objet acheté sur une plaque (sort de la neige), plaque du village, lotissement, apparence, après-chalet « revenu » ou « décor », **étoile de ligne** | Ce qui précède, plus : l'objet s'enfonce et ressort (DEC-056) ou une étoile s'allume sur l'enseigne du bâtiment ; bannière d'une ligne dans le HUD | 1,5 à 3 s | au plus 9,3 min d'écart (central), 11 min (prudent) ; 0 min en moyenne avant 1 h |
| 3. Gros moment | Nouveau palier de renommée, morceau d'un des 3 chalets, style, exception, bâtiment V1, niveau du village, **grand palier de ligne** | Bandeau plein largeur dans le style carnet, fanfare, caméra qui se tourne vers l'objet si le joueur ne bouge pas (passable d'un bouton), annonce du gain (« Clients ×1,5 », « +12 % de recette », « +8 Beauté ») | 3 à 6 s (exceptions : moment animé de la liste v3, ≤ 20 s, passable) | 118 en 28 h 47, **1 toutes les 15 min en moyenne**, au plus 43 min d'écart |

Règles communes :
- **Jamais d'achat « vide »** : chaque achat montre au moins un gain chiffré (€/min, Beauté, clients, minutes d'absence) **et** un changement dans le monde ou sur l'enseigne.
- **Un seul gros moment à la fois.** Si deux arrivent dans la même seconde (ex. dernier morceau du refuge qui ouvre le palier 8), on joue le plus fort et on résume l'autre dans la même bannière.
- **« Acheter tout »** (achat de plusieurs niveaux d'un coup) : **un seul** retour, au niveau du plus fort des achats groupés, avec le gain total (« 12 niveaux · +410 M €/min · 2 étoiles »).
- Les retours suivent les réglages de `GAME_FEEL.md` §3 (effets réduits, vibrations, réduire les mouvements). Les couper ne change rien au jeu.
- Pendant le Réveil (0 à 12:41), rien ne change : la première session reste celle validée.

## 2. Ce que montre chaque famille

Gains mesurés par le simulateur sur le joueur central (étape 2 avec le calage convergé, avant les propositions de ce document). « (*) » : famille de la couche de base agrégée. Son gain achat par achat n'est pas modélisé, le serveur le calculera avec la vraie formule (§7).

| Famille | Achats en 29 h | Gain médian au moment de l'achat | Ce que le joueur voit au moment de l'achat | Juste après (10 à 60 s) |
|---|---|---|---|---|
| **Niveau sans fin** (6 lignes : panneau d'accueil, téléski, télésiège, guichet, location, café) | 2 304 | +0,36 % (+210 €/min vers 1 h, +9,7 k€ à 4 h, +1,9 M€ à 10 h, +14,9 M€ à 20 h) | Niveau 1 : « +x €/min » vers le compteur de recette ; le numéro de niveau monte sur l'enseigne. Tous les 5 : étoile (niveau 2). Tous les 50 : grand palier (niveau 3). | Un groupe de skieurs arrive au bâtiment de la ligne et rejoint la file. La carte de la ligne montre sa part de la recette (« Téléski : 4,21 Md €/min ») |
| **Amélioration à niveaux finis** (pastilles des objets de base) (*) | 294 | +0,54 % ; 43 achats sans effet de recette direct (patience, terrasse, sièges) | Pastille qui se remplit, objet qui change de niveau (DEC-036) | Effet dans **son unité** quand ce n'est pas de l'argent : « +10 s de patience », « +2 places en terrasse » |
| **Objet de station** (V1 : école, bar, cabane, hôtel ; petits endroits) (*) | 14 + 4 | +1,04 % (jusqu'à +67 % pour un ouvreur) | L'objet sort de la neige (DEC-056). Bâtiment V1 = gros moment | Les premiers clients du bâtiment arrivent ; « 1re nuit d'hôtel » à l'aube |
| **Plaque du village** (*) | 25 | +2,00 % (6 plaques sans effet de recette : secours, fontaine, sapin, kiosque, lampadaires, igloo 2) | Bâtiment qui sort de la neige, « +x clients/h » ou « +x Beauté » | Les PNJ du village l'utilisent (DEC-087) |
| **Niveau du village** (*) | 12 | +0,92 % | Gros moment : le bâtiment grandit (niveau 2, puis 3) | « Niveaux 3 / 12 » dans le menu du village |
| **Lotissement** (*) | 6 | +0,75 % | Maisons qui sortent de la neige, « +x arrivées/h » | Des familles arrivent par la route |
| **Apparence v2 / v3** (*) | 34 | +0,11 % (beauté) | L'objet s'enfonce et ressort en bois ou en réaliste ; « +4 Beauté (Café) » | — |
| **Morceau de chalet** (grand chalet, refuge de la forêt, chalet du lac gelé) | 11 + 7 + 6 | +0,63 % (grand chalet, *), +0,96 % (refuge), environ +2 % (lac gelé) ; ouvreurs jusqu'à +67 % | **Gros moment** : le morceau se construit (échafaudage qui monte, puis disparaît), bandeau « Refuge de la forêt · 3 / 7 » | Les clients entrent dans la nouvelle pièce ; le dernier morceau joue le petit film du chalet ouvert |
| **Style extérieur / intérieur** | 12 | aucun gain de recette (liste v3) | **Gros moment** : fondu du chalet de l'ancien au nouveau style, « Style Palace alpin · 2 / 3 » | Le joueur peut changer de style gratuitement ensuite (DEC-092) |
| **Après-chalet · revenu** | 17 | +2,00 % (+5,2 M€/min vers 10 h) | Objet ou PNJ visible (voir §6), « +x €/min » | Le service fonctionne à l'écran (navette qui roule, flambeaux le soir) |
| **Après-chalet · décor** | 10 | aucun gain de recette | Objet qui sort de la neige, « +x Beauté » si le lieu en a | — |
| **Exception** (n° 53 à 61) | 9 | aucun gain de recette | **Gros moment animé** de la liste v3 (≤ 20 s, passable) | La 9e (« Maître de la vallée ») lance la cinématique de fin |
| **Coffre** (Pin, Alpin, Sommet, de l'aurore) | hors simulation (part « libre » de 5 %) | aucun gain de recette (objets de collection) ; un boost gagné ×3 / ×4 / ×5 possible (DEC-093) | Chances en % affichées **avant** l'achat ; ouverture 3 s passable, bande qui s'arrête nettement (ECONOMIE_BOUTIQUE_V2 §2.8) ; jamais « rien » | Bouton « Poser maintenant » ; doublon → éclats avec la barre vers l'objet voulu |
| **Vitrine** (boutique du jour) | hors simulation | aucun gain de recette | Objet qui tombe dans le carnet, « Ajouté à ta collection · 37 / 54 » | Bouton « Poser maintenant » qui ouvre la pose à l'objet |

Prix des coffres et de la vitrine en minutes de recette (ARGENT §20) : Pin 0,83, Alpin 1,16, Sommet 2,12, aurore 3 ; vitrine Commun 0,83, Rare 4,13, Épique 12,4. Si toute la part « libre » (5 % des recettes) y passait : un coffre Pin toutes les 17 min, un coffre de l'aurore toutes les 60 min. Le joueur sent donc un coffre comme un **petit** achat (Pin, Alpin) ou un achat **visible** (Sommet, aurore, vitrine Rare et plus), jamais comme un gros moment. C'est voulu : la progression de la station reste au centre (D4).

## 3. Niveaux sans fin : gain affiché, étoiles et grands paliers

### 3.1 Le gain d'un niveau, palier par palier (joueur central)

| Palier | Recette | Prix d'un niveau | Gain affiché (étape 2) | Après §3.2 : niveau ordinaire · étoile | — |
|---|---|---|---|---|---|
| 1 | ~1 181 €/min | ~624 € | +55 €/min (+4,68 %) | +4,68 % · +4,45 % (étoile visuelle seulement) | — |
| 2 | ~9 133 €/min | ~3 340 € | +224 €/min (+2,47 %) | +1,92 % · +4,98 % | — |
| 3 | ~59 k€/min | ~26 k€ | +266 €/min (+0,45 %) | +0,33 % · +0,90 % | — |
| 4 | ~572 k€/min | ~208 k€ | +9,8 k€/min (+1,72 %) | +1,28 % · +3,46 % | — |
| 5 | ~3,14 M€/min | ~1,42 M€ | +11 k€/min (+0,36 %) | +0,28 % · +0,74 % | — |
| 6 | ~18,2 M€/min | ~9,67 M€ | +166 k€/min (+0,91 %) | +0,69 % · +1,83 % | — |
| 7 | ~128 M€/min | ~82 M€ | +566 k€/min (+0,44 %) | +0,33 % · +0,88 % | — |
| 8 | ~1,14 Md€/min | ~771 M€ | +4,31 M€/min (+0,38 %) | +0,28 % · +0,75 % | — |
| 9 | ~6,62 Md€/min | ~4,59 Md€ | +10,8 M€/min (+0,16 %) | +0,12 % · +0,33 % | — |
| 10 | ~25,9 Md€/min | ~17,4 Md€ | +37,9 M€/min (+0,15 %) | +0,11 % · +0,29 % | — |

Rentabilité d'un niveau : voir la ligne « rentable en » de `economy_curve_b_sim.py` (19 min au palier 1 à 440 min au palier 10, après le calage convergé).

**Limite honnête.** En fin de partie, un niveau ne fait presque pas bouger la recette (0,11 %). C'est la conséquence de la courbe B (DEC-093 : la recette double en 8 h au palier 10) **et** des achats rapprochés (DEC-095 : un achat toutes les 2,5 min au plus). Avec ces deux choix, aucun réglage ne rend un seul niveau « gros » en pourcentage. La satisfaction vient donc :
1. du **montant en euros** : « +37,9 M €/min » ;
2. de la **part de la ligne**, qui monte à chaque niveau : « Téléski : 4,21 Md €/min » ;
3. des **skieurs qui arrivent** au bâtiment à chaque niveau ;
4. des **étoiles** (tous les 5 niveaux) et des **grands paliers** (tous les 50).

Le compteur de recette du HUD, en format court (3 chiffres), ne bouge pas pour +0,11 % : « 25,9 Md » reste « 25,9 Md ». D'où la demande ui-ux U2 (§8) : le « +x » vole jusqu'au compteur, qui affiche **4 chiffres pendant 2 s** (« 25,93 Md »), puis revient au format court.

### 3.2 Étoile de ligne (tous les 5 niveaux) : valeurs proposées

| Réglage | Valeur | Pourquoi |
|---|---|---|
| Une étoile tous les | **5 niveaux** d'une ligne | Avec 10 niveaux, le plus long écart sans moment visible monte à 13 min (central) et 15,5 min (prudent) : la cible de 10 min n'est pas tenue (§9) |
| Points d'affluence du niveau-étoile | **×2** d'un niveau ordinaire | Avec ×3, les 4 autres niveaux tombent à la moitié, et la recette s'écarte de 7 % de la courbe (§9) |
| Niveaux ordinaires de la même tranche et de la même ligne | réduits pour que **le total de la tranche ne change pas** (facteur ≈ 0,75, calculé par tranche) | Rien n'est donné en plus : la courbe B, les prix et la rentabilité restent ceux de l'étape 2 |
| Tranches de moins de 5 niveaux par ligne (palier 1 : 2 niveaux) | étoile **visuelle seulement**, sans changement de points | Sinon, les autres niveaux tomberaient presque à zéro |
| Décalage d'une ligne à l'autre | la ligne i (0 = panneau d'accueil … 5 = café) a son étoile aux niveaux ≡ **{0, 1, 1, 2, 3, 3}[i] (mod 5)** | Le joueur qui prend le moins cher achète les 6 lignes à tour de rôle. Sans décalage, elles ont leur étoile dans la même minute, puis plus rien : 43 min d'écart au lieu de 27 (central, après 1 h) |
| Ce que le joueur voit | **« ★ »** sur l'enseigne du bâtiment de la ligne et une barre « prochaine étoile dans 3 niveaux » sur la carte de la ligne | Le joueur compte des étoiles, pas des numéros de niveau : le décalage ne se voit pas |

Résultat (simulé) : une étoile toutes les **3,7 min** en moyenne (central), 4,5 min (prudent). L'étoile affiche **2,6 à 2,8 fois** le gain d'un niveau ordinaire (+0,29 % contre +0,11 % au palier 10 ; +3,46 % contre +1,28 % au palier 4).

### 3.3 Grand palier de ligne (tous les 50 niveaux)

- Décalé aussi : la ligne i a son grand palier aux niveaux ≡ **{0, 8, 16, 24, 33, 41}[i] (mod 50)**.
- **Pas de points en plus.** C'est un gros moment de décor. Chaque ligne a **7 ou 8 grands paliers** jusqu'au niveau 384 (fin du lancement), 46 en tout pour le central.
- Ce qui change : un élément de décor ajouté au bâtiment de la ligne, dans l'ordre (le même pour toutes les lignes, pour limiter le travail de l'Art) : 1 fanions, 2 guirlande lumineuse, 3 enseigne en bois sculpté, 4 drapeaux de la station, 5 lanternes dorées, 6 enseigne dorée, 7 sapin illuminé devant l'entrée, 8 couronne de Steve (étoile dorée sur le toit). Au-delà (saisons), la couronne change de couleur.
- **À demander à l'Art** : un jeu de 8 éléments génériques, posés par des points d'attache nommés sur chaque bâtiment de ligne (le Lead fournit la liste des attaches).

### 3.4 Palier 10 : les exceptions ouvrent les niveaux sans fin (proposition P3)

Au palier 10, la tranche sans fin est coupée en **10 parts**. La part 1 est ouverte à l'arrivée au palier ; l'exception n ouvre la part n + 1.
- Avant : le joueur qui prend toujours le moins cher garde les 9 exceptions pour la fin. Elles tombent entre 27 h 38 et 28 h 59, dont 8 en quelques minutes.
- Après : de 21 h 57 à 28 h 10, **une toutes les 47 min** (écarts 60, 49, 44, 47, 46, 41, 44, 43 min).
- Effet sur la courbe : recette +5 à +6 % de 23 h à 27 h (le joueur achète ses exceptions plus tôt, puis rattrape les niveaux), fin du contenu 28 h 59 → 28 h 47.

## 4. Gros moments : rythme

| | Avant (étape 2 telle quelle) | Après (§3.2 à §3.4) |
|---|---|---|
| Nombre (central, Réveil exclu) | 72, 1 toutes les 24 min | **118, 1 toutes les 15 min** |
| Plus long écart (central) | **302 min** (9 h 59 → 15 h) | **43 min** (2 h 11 → 2 h 54) |
| Plus long écart (prudent / rapide) | 258 / 181 min | 50 / 34 min |
| Plus long écart sans moment visible (central / prudent) | 237 / 258 min | **9,3 / 11,0 min** |

Par tranche de temps (plus long écart en minutes, central, après) : 15 min-1 h : 25 · 1-2 h : 21 · 2-4 h : 43 · 4-7 h : 36 · 7-10 h : 35 · 10-16 h : 39 · 16-21 h : 39 · 21-29 h : 35.

**Constat à retenir.** De 10 h à 16 h et de 16 h à 21 h, il n'y a presque plus d'objets uniques qui soient des gros moments : tous les morceaux du refuge après l'ouverture et les styles sont achetés en paquet à la fin du palier, parce que le joueur simulé prend toujours le moins cher et que les niveaux sans fin coûtent moins. **Les grands paliers de ligne portent ces heures-là.** Un vrai joueur achètera sans doute ses morceaux de chalet plus tôt ; l'interface doit les mettre en avant (U6, §8).

Piste étudiée et rejetée (P3 bis) : couper aussi les tranches des paliers 4 à 9 en parts ouvertes par les achats uniques. La recette s'écarte de 11 à 13 % de la courbe et l'attente sans achat monte à 3,1 min (central), au-delà des 2,5 min de DEC-095.

## 5. Jalons de nombre d'achats

Comptés depuis la fin du Réveil (les achats du Réveil ne comptent pas : la première session ne change pas).

| Jalon | Prudent | Central | Rapide | Récompense proposée (jamais d'argent) |
|---|---|---|---|---|
| 100e achat | 35 min | 31 min | 28 min | coffre Pin + page « 100 achats » du carnet |
| 250e | 1 h 27 | 1 h 15 | 1 h 07 | coffre Alpin |
| 500e | 3 h 47 | 3 h 13 | 2 h 50 | coffre Sommet |
| 1 000e | 8 h 56 | 7 h 35 | 6 h 37 | coffre de l'aurore + titre « Bâtisseur de la vallée » |
| 1 500e | 15 h 56 | 13 h 32 | 11 h 48 | coffre de l'aurore |
| 2 000e | 22 h 57 | 19 h 29 | 16 h 58 | coffre de l'aurore |
| 2 500e | 30 h 31 | 25 h 54 | 22 h 33 | souvenir « Carnet d'or de Steve » (objet de collection, aucun effet) |

- Pourquoi pas 25 et 50 : ils tombent à 16 et 18 min, en pleine première session, à 2 min d'écart. Ils noieraient le chapitre 1 (« rien ne distrait des 25 premières minutes », ECONOMIE_BOUTIQUE_V2 §2.9).
- Un coffre gagné peut contenir un boost ×3 / ×4 / ×5 (DEC-093). Il entre dans le plafond de 30 min par jour, comme tous les boosts.
- Annonce : bannière de niveau 2 (pas un gros moment), sans compte à rebours ni « plus que 3 achats » (règle anti-pression du §7 du skill d'économie).

## 6. Achats sans gain de recette : ce qu'ils doivent montrer

| Achats | Nombre | Ce qu'ils montrent à la place |
|---|---|---|
| Pastilles de confort (patience du guichet, terrasse, sièges du télésiège…) | 43 | L'effet dans son unité (« +10 s de patience », « +2 places »). Le serveur calcule aussi le gain de recette théorique quand il existe (§7, L1) |
| Petits endroits (piste de luge, point photo, casiers) | 3 de 4 | Objet qui sort de la neige, « +x Beauté », premier PNJ qui l'utilise |
| Bar V1 (Bar1), grand chalet « Ground » | 2 | Objet ou terrassement visible, « 1 / 11 » du chalet |
| 6 plaques du village sans recette (secours, fontaine, sapin, kiosque, lampadaires, igloo 2) | 6 | « +x Beauté » et une animation propre (sapin qui s'allume, fontaine qui coule, secouriste qui sort) |
| Après-chalet décor | 10 | Objet qui sort de la neige, « +x Beauté » si le lieu en a |
| Styles | 12 | Gros moment (§2) |
| Exceptions | 9 | Gros moment animé (§2) |

**Achats « revenu » qui risquent d'être invisibles** (liste v3) : navette du soir, balade aux flambeaux, cours particuliers du soir, veillées au coin du feu, carte de fidélité de la vallée, gala de la vallée. Ce sont des services, pas des objets. Chacun doit avoir **un objet ou des PNJ visibles** : arrêt et navette, flambeaux sur le sentier au crépuscule, moniteur et élèves le soir, feu de camp et bancs, présentoir de cartes au guichet, scène et guirlandes. À voir avec l'Art et l'ui-ux avant de produire ces 6 achats.

## 7. Demandes au Lead Luau Developer (événements à émettre)

Tout est calculé et envoyé par le **serveur** ; le client affiche seulement. Aucun montant ne vient du client. Les noms sont proposés : le Lead les fixe dans `src/shared/Types` avant que l'ui-ux code contre eux.

- **L1. Gain d'un achat = recette théorique après − avant.** Le serveur calcule `R_ref` (la recette théorique déjà utilisée par les gardes : capacité × dépense × renommée × affluence × après-chalet, ARGENT §22) **avant et après** l'achat, dans le même pas que le débit (sans attente entre les deux). Le gain affiché est `gainCentsPerMin = R_ref(après) − R_ref(avant)`, en centimes entiers, jamais la recette mesurée (trop bruitée). Si le gain est nul, l'événement porte l'effet dans son unité (`effect` = "Patience" | "Seats" | "Beauty" | "Arrivals" | "OfflineMinutes" | "Style" | "None", `effectValue`).
- **L2. Un événement par achat accepté** : `ProgressEvent { kind = "Bought", family, key, cents, gainCentsPerMin, effect?, effectValue?, beautyDelta?, moment = 1 | 2 | 3, worldPosition? }`. `family` reprend les familles du §2. `moment` est décidé par le serveur selon le §1 (le client ne déduit rien).
- **L3. Niveau sans fin** : `kind = "EndlessLevel"`, `line`, `level`, `star` (booléen), `grand` (0, ou 1 à 8 pour le grand palier), `gainCentsPerMin`, `lineCentsPerMin` (part de la ligne dans la recette, = `R_ref × points de la ligne / affluence`). Pour « Acheter tout » : **un seul** événement, avec `levels` (nombre), la somme des gains, `stars` (nombre) et le plus grand `grand`.
- **L4. Étoiles et grands paliers** (quand la couche B sera branchée) : lire `StarEvery = 5`, `StarWeight = 2`, `StarPhase = {0, 1, 1, 2, 3, 3}`, `GrandEvery = 50`, `GrandPhase = {0, 8, 16, 24, 33, 41}` dans la Config. Points d'un niveau = points de l'étape 2 × (2 si étoile, sinon le facteur de la tranche qui garde le total). **Ces valeurs entreront dans `Config/EconomyRenown.luau` avec un contrôle Config ↔ sim**, une fois l'étape 2 relue ; elles n'y sont pas encore.
- **L5. Palier de renommée** : `kind = "RenownTier"`, `tier`, `name`, `clientsMult` (saut, ex. 1,5), au moment de l'achat de l'ouvreur (pas de temps qui passe).
- **L6. Morceau de chalet** : `kind = "ChaletPiece"`, `chalet` (1, 2, 3), `piece`, `count`, `total`, `opened` (vrai pour le morceau qui ouvre le chalet).
- **L7. Style** : `kind = "ChaletStyle"`, `chalet`, `side` ("Exterior" | "Interior"), `style`, `owned` / `total`.
- **L8. Exception** : `kind = "Exception"`, `n` (53 à 61). Au palier 10, ouverture de la part suivante des niveaux sans fin (§3.4) : `EndlessPartOpened { part, parts = 10 }`.
- **L9. Jalon de nombre d'achats** : `kind = "PurchaseMilestone"`, `count`, `chest`. Compteur `purchaseCount` dans la sauvegarde (entier ≤ 2^53, environ 4 octets en JSON jusqu'à 9 999) ; seuils dans la Config ; récompense donnée une seule fois (drapeau par seuil ou « plus grand seuil atteint »).
- **L10. Anti-spam** : au plus un gros moment toutes les 3 s ; s'il en arrive plusieurs, le serveur les regroupe dans un seul événement (`kind = "Bought"`, `moment = 3`, `also = { … }`).

## 8. Demandes à l'ui-ux (animations, sons, annonces)

Toutes dans le style carnet de Steve (DEC-076), à la manette PS5 d'abord, avec les réglages de `GAME_FEEL.md` §3. Sons de la bibliothèque gratuite de Roblox ou originaux (aucun son d'un autre jeu).

- **U1. Achat de niveau 1** (niveau sans fin ordinaire) : pop 8 % de la carte, son « tic » court qui monte d'un demi-ton par niveau acheté dans les 5 dernières secondes (au plus 6 demi-tons, puis on revient au départ), vibration Small 0,2 · 40 ms, texte « +37,9 M €/min » qui vole jusqu'au compteur de recette.
- **U2. Compteur de recette** : à chaque gain, il affiche **4 chiffres pendant 2 s** (« 25,43 Md €/min »), avec un petit éclat, puis revient au format court. Il n'affiche jamais plus que la vraie valeur (arrondi vers le bas, ARGENT §6).
- **U3. Étoile de ligne** (niveau 2) : une étoile se dessine sur l'enseigne du bâtiment (trait d'encre du carnet, puis remplissage or), son « Upgrade » (arpège), vibration de `Upgrade`, texte « ★ 12 · Téléski · +x €/min ». Carte de la ligne : barre « prochaine étoile dans n niveaux ».
- **U4. Grand palier de ligne** (niveau 3) : bandeau carnet « Téléski · grand palier 3 : enseigne sculptée », l'élément de décor apparaît sur le bâtiment avec des étincelles, son « Star », caméra qui se tourne vers le bâtiment seulement si le joueur ne bouge pas (passable).
- **U5. Objet qui sort de la neige** : garder l'effet des plaques du Réveil (DEC-056) pour tous les objets ; ajouter sous l'objet le gain (« +x €/min » ou l'effet dans son unité).
- **U6. Gros moment** (palier de renommée, morceau de chalet, style, exception) : bandeau pleine largeur 3 à 6 s, fanfare courte, « Clients ×1,5 » pour un palier, « Refuge de la forêt · 3 / 7 » pour un morceau, fondu de l'ancien au nouveau style. Dans le menu de construction, les **morceaux de chalet et styles disponibles sont mis en avant** (pastille « ! » et première place de la liste), pour que le joueur les achète quand ils s'ouvrent et pas en paquet (§4).
- **U7. Carte de ligne sans fin** : part de la ligne dans la recette (`lineCentsPerMin`), étoiles possédées, barre vers la prochaine, prochain grand palier (« enseigne dorée au niveau 250 »).
- **U8. « Acheter tout »** : un seul retour, au niveau du plus fort, avec le résumé « 12 niveaux · +410 M €/min · 2 ★ ».
- **U9. Jalon d'achats** : bannière de niveau 2 « 500e achat ! Coffre Sommet offert », page du carnet ; aucun compte à rebours, aucun « plus que n achats ».
- **U10. Coffres et vitrine** : rien de neuf par rapport à ECONOMIE_BOUTIQUE_V2 §2.8 et §3.1, sauf le bouton « Poser maintenant » après l'obtention d'un objet de décor.
- **U11. Skieurs qui arrivent** (niveau sans fin) : groupe de 3 à 5 PNJ qui marche du parking au bâtiment, puis rejoint la file. C'est **visuel seulement**, dans le plafond de PNJ visibles. Au-delà, on remplace des PNJ existants, on n'en ajoute pas.

## 9. Variantes simulées (avant de choisir)

Commande : `py -3 -I -X utf8 tools/validation/economy_satisfying_buys_sim.py [--every=N] [--weight=W] [--gate=P]`. Toutes les lignes : exécutées localement le 2026-12-09, **avec le calage d'avant la relecture QA** (10 itérations). Seule la variante retenue a été refaite après le calage convergé (§11) ; l'ordre des variantes ne change pas.

| Variante | Moments visibles, plus long écart (central / prudent) | Recette après / avant | Plus long écart sans achat (central / prudent) | Verdict |
|---|---|---|---|---|
| Aucune (étape 2 telle quelle) | 236 / 261 min | 1 | 2,2 / 2,5 min | gros moments à 299 min d'écart : non |
| Étoile tous les 10 niveaux, ×3 | 13,0 / 15,5 min | 0,961 à 1,060 | 2,3 / 2,5 min | cible de 10 min non tenue |
| Étoile tous les 8 niveaux, ×3 | 12,4 / 11,5 min | 0,949 à 1,056 | 2,3 / 2,5 min | cible de 10 min non tenue |
| Étoile tous les 5 niveaux, ×3 | 9,3 / 11,0 min | 0,950 à 1,072 | 2,3 / 2,5 min | écart à la courbe > 7 % |
| **Étoile tous les 5 niveaux, ×2 (retenue)** | **9,3 / 11,0 min** | **0,977 à 1,067** | **2,3 / 3,0 min** | **8 contrôles sur 8** |
| Retenue + parts ouvertes par les achats uniques dès le palier 7 (P3 bis) | 9,2 / 11,0 min | 0,977 à 1,127 | 3,1 / 4,0 min | rejetée |
| Retenue + P3 bis dès le palier 4 | 9,2 / 11,0 min | 0,945 à 1,119 | 3,1 / 3,5 min | rejetée |

Le prudent passe de 2,5 à 3,0 min sans achat avec la variante retenue (il regarde ses achats toutes les 30 s : c'est un pas de plus). Il reste sous les 6 min de la règle du skill d'économie.

## 10. Critères d'acceptation (testables)

- [ ] Chaque achat accepté envoie un événement (L2 à L9) avec un gain non nul **ou** un effet nommé (`effect` ≠ "None"), sauf les exceptions et les styles, qui envoient un gros moment. Test : acheter un objet de chaque famille du §2 en Studio et lire les événements reçus.
- [ ] Le gain affiché d'un niveau sans fin est égal, au centime près, à `R_ref(après) − R_ref(avant)` calculé par le serveur (test unitaire sur 3 paliers).
- [ ] « Acheter tout » de n niveaux envoie **un seul** événement, dont le gain est la somme des n gains (test unitaire).
- [ ] Les étoiles tombent aux niveaux ≡ `StarPhase[i] (mod 5)` et les grands paliers aux niveaux ≡ `GrandPhase[i] (mod 50)` (test unitaire sur les 6 lignes, niveaux 1 à 400).
- [ ] La somme des points d'affluence d'une tranche, avec étoiles, est égale à celle de l'étape 2 à 1e-9 près pour chaque ligne et chaque palier 2 à 10 (test unitaire).
- [ ] Au palier 10, l'exception n ouvre la part n + 1 ; aucun niveau d'une part fermée n'est proposé (test unitaire), et le joueur n'est jamais bloqué (une exception est toujours proposée quand une part est épuisée).
- [ ] Le jalon de 100 achats donne un coffre Pin une seule fois, même après déconnexion et retour (test de sauvegarde).
- [ ] Aucun événement de ce document ne contient de compte à rebours, ni de multiplicateur vendu, ni de prix en Robux (relecture du code et des textes).
- [ ] `economy_satisfying_buys_sim.py` affiche « TOUS LES CONTRÔLES PASSENT ».
- [ ] En Play (après branchement), joueur central : un moment visible au moins toutes les 10 min et un gros moment au moins toutes les 45 min sur une session de 1 h à partir de la 3e heure. À mesurer par le QA.

## 11. Vérification

Commande : `py -3 -I -X utf8 tools/validation/economy_satisfying_buys_sim.py [-v]`, **exécutée localement le 2026-12-09** (≈ 1 min), avec `economy_curve_b_sim.py` importé en lecture seule, **après** les correctifs de la relecture QA (calage convergé, boosts ×4 12 min et ×5 9 min).

```
OK S1. niveau-palier lisible : au moins 2,5 × le gain d'un niveau ordinaire, à chaque palier 3 à 10 (p3 0.90/0.33 % … p10 0.29/0.11 %)
OK S2. moments visibles : au plus 10 min d'écart (central), 15 min (prudent) (avant 237.2 / 257.8 ; après 9.3 / 11.0)
OK S3. gros moments : au plus 45 min d'écart (central), 60 min (prudent) (avant 300 / 258 ; après 43 / 50)
OK S4. aucun achat productif modélisé achat par achat sans gain (aucun)
OK S5. les 9 exceptions s'étalent : au moins 15 min entre deux en moyenne (47 min ; avant 10,1 min)
OK S6. propositions neutres pour la courbe : recette après / avant dans [0,93 ; 1,07] et fin à ± 3 % (0,963 à 1,063)
OK S7. rythme d'achat tenu : <= 2,5 min (central, DEC-095), <= 6 min (prudent) (2,1 -> 2,2 ; 2,5 -> 3,0)
OK S8. jalons : 100e achat avant 45 min, 1 000e avant 10 h, 2 500e avant la fin (31 min, 7 h 35, 25 h 54)
TOUS LES CONTRÔLES PASSENT
```

Limites :
- Le joueur simulé prend toujours l'offre la moins chère : ce n'est pas un vrai joueur. Les écarts entre moments sont des ordres de grandeur, à confirmer en Play.
- Le gain achat par achat des familles de la couche de base (marquées « (*) ») n'est pas modélisé : leurs chiffres sont indicatifs. Le vrai gain viendra du serveur (L1).
- Coffres et vitrine ne sont pas simulés comme achats (part « libre » de 5 %).
- Les seuils S2, S3, S6 et S8 sont nouveaux (choisis dans ce document, à partir de DEC-095 et de la règle « gros moment au moins toutes les 45 min » d'ARGENT §4). La première version de S2 a été écrite avant de connaître les résultats : elle n'a pas été desserrée.
- Aucune valeur de ce document n'est dans la Config (les étoiles, grands paliers, parts du palier 10 et jalons y entreront avec un contrôle Config ↔ sim, après accord du Studio Director).
