# Refonte de l'interface des 10 premières minutes (DEC-040, DEC-041)

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (faisabilité), game-economy-designer (chiffres), art-blender-artist (charte, boutons au sol) · Version 0.2 · 2026-12-07
Statut : maquettes **validées** (DEC-045, DEC-046) ; **code B3 généré** le 2026-12-07 (`src/client/UI/`, §15), non exécuté en Studio, à brancher par le Lead (§15.2). Maquettes : `docs/ui/maquettes/refonte.html` (8 cadres 1280 × 720, ouvrir dans un navigateur).
Cadre : DEC-018, DEC-020, DEC-040, DEC-041, DEC-042 (encaisser soi-même au guichet, puis employés ; `docs/reports/point-vision-progression-2026-12-07.md`), D10, D11, D12 ; étude A1 `docs/design/ETUDE_TYCOONS_ROBLOX.md` (plaques d'Émile, empreintes de la Lueur) ; `STYLE_GUIDE.md`, `GAME_FEEL.md`. Références du créateur (`assets/references/tycoons/`) : **principes seulement** (icônes au bord, cadeau du jour, faisceau, petits achats), rien n'est repris de leur dessin ni de leurs textes.
Chiffres : tout montant marqué **[A1]** vient de l'étude économie (en cours) ; ceux des maquettes sont des exemples tirés de l'étude A1 ou des emplacements.

## 1. Ce qui change, en une phrase par point
1. **Presque plus de texte** : des icônes au bord de l'écran, une seule ligne au centre-haut, des prix et des chiffres.
2. **Le monde guide** : des empreintes bleues lumineuses (la Lueur d'Émile) mènent au prochain bouton ; une flèche au bord de l'écran si le bouton est hors champ.
3. **Acheter = marcher sur un bouton au sol** (ou Carré devant). L'objet sort de la neige avec son, effet et vibration.
4. **Encaisser soi-même** : derrière le comptoir, une pression de Carré par client, la pièce saute vers le solde. Plus tard, des **employés** encaissent à sa place et s'améliorent.
5. **Un cadeau dès l'arrivée** (7 jours), des **boosts gratuits** visibles avec un minuteur, des **sous-améliorations** et un **arbre** pour qu'il reste toujours quelque chose à acheter.
6. **La construction libre arrive à ≈ 12 min** avec le carnet d'Émile, dans un menu neuf en deux temps (choisir, puis poser).

## 2. Charte : « Nuit de chalet » v0.3 (proposition, complète `STYLE_GUIDE.md` v0.2)
Ajouts demandés par le créateur (« ça ne donne pas envie ») : plus chaud, plus de matière, plus de récompense visuelle.
| Nouveau | Valeur | Usage |
|---|---|---|
| Bois | `#8A5A33` (cadre) · `#B9824F` (reflet) | Cadre des icônes du HUD, des cartes et des fenêtres |
| Rouge d'enseigne | `#C8282E`, texte Neige | Titre des fenêtres (enseigne en bois peinte), pastille de nouveauté |
| Lueur | `#6FD0FF` + halo | Empreintes de guidage, flèche de bord, chevron au-dessus du bouton |
Le reste ne change pas : panneaux Nuit `#1B2A4E` (transparence 0,1), sélection manette = contour Lanterne `#FFB65C` 3 px + agrandissement 5 %, Or `#FFC857` pour les gains, Sapin clair `#6EE09A` pour « disponible », jamais la couleur seule. Polices du jeu : Builder Sans Bold (montants, boutons) et Montserrat ExtraBold (titres) ; la maquette HTML utilise des polices système proches.
Icônes : **dessinées pour Mountain Empire** (bonnet, sapin, lanterne, carnet, perche…), pictogramme blanc ou doré sur fond Nuit, cadre bois. À reprendre en images 512 × 512 par l'Art après validation.

## 3. HUD à icônes (cadre b des maquettes)
Référence 1280 × 720, `UIScale`, zone sûre TV : `CoreUISafeInsets` + 5 % par bord à la manette (3 % sinon). Coin haut gauche libre (menu Roblox). **Aucun élément du HUD n'est sélectionnable** : chaque icône s'ouvre par une touche directe ; la glyphe de la touche est dessinée au coin de l'icône.
| Zone | Élément | Info montrée | Manette PS5 | Clavier | Tactile |
|---|---|---|---|---|---|
| Bas gauche | **Solde** (pièce + montant, 40 px) | solde ; « +5,00 € » qui monte à chaque client ; rebond à chaque gain | — | — | — |
| Bas gauche, au-dessus du solde | **Skieurs** (pictogramme + nombre) | skieurs présents ; « +6 » en vert quand un groupe arrive. **Pas de revenu par seconde** (D11, DEC-041) | — | — | — |
| Bas gauche, à droite du solde | **Boosts actifs** (pastilles rondes) | ×2 argent, vitesse : anneau qui se vide + « 2:41 » | — | — | — |
| Gauche, colonne de 4 | **Cadeau du jour** (paquet) | pastille rouge « 1 » si un cadeau attend | croix droite | R | appui |
| | **Journal** (carnet) | pastille si mission nouvelle | croix gauche | J | appui |
| | **Ma station** (sapin étoilé) : onglets Arbre · Équipe · Tableau | pastille si un nœud ou une amélioration d'employé est achetable | croix haut | N | appui |
| | **Paramètres** (roue) | — | croix bas | P | appui |
| Droite, colonne de 2 | **Boosts** ×2 argent et Vitesse | « Gratuit ×1 » en stock, « Prêt » ou minuteur de recharge | croix droite (onglet Boosts) | R | appui |
| Haut centre | **Planche d'avancement** « Réveil de la station » | barre + « 9 / 30 » ; à droite le carnet d'Émile avec cadenas = le but | — | — | — |
| Haut centre, dessous | **Une ligne** (toast) | « +6 skieurs ! », « Station ouverte ! » (≤ 30 caractères, 2,5 s) | — | — | — |
| Haut droite | **Étoiles** ★★☆ | note de la station | — | — | — |
| Bas centre | **Invite** (seulement près d'un bouton, d'un comptoir ou d'un bâtiment) | « [Carré] Acheter », « [Carré] Encaisser » ou « [Carré] Améliorer » | Carré | E | bouton contextuel |
| Bas droite | (rien pendant les boutons) ; après le déblocage : « [Triangle] Construire » | | Triangle | B | bouton marteau |
Règles : le nom d'une icône s'affiche à côté d'elle **la première fois** qu'elle apparaît (2 s) et au survol de la souris ; ensuite icône seule (réglage « Aides de touches »). Pendant la phase des boutons, la construction (Triangle) est cachée ; la planche d'avancement montre qu'elle arrive. Ce HUD remplace le panneau de solde, la carte d'objectif, la ligne du guide et la barre de construction de `HUD.md` v0.2.

## 4. Cadeau du jour (cadre a)
- **Quand** : à l'arrivée (après la cinématique courte), si un cadeau attend ; sinon jamais. Plus tard depuis l'icône (croix droite).
- **Forme** : fenêtre centrale, titre sur enseigne rouge « Cadeau du jour », 7 cartes « Jour 1 » à « Jour 7 » en ligne. Jour du jour : contour Lanterne, carte soulevée, halo ; jours pris : coche verte + carte assombrie ; jours à venir : normaux ; **jour 7 : grande carte dorée « Grand cadeau »**.
- **Contenu (emplacements, montants [A1])** : J1 argent · J2 boost ×2 argent [durée] · J3 argent · J4 boost vitesse [durée] · J5 décoration offerte (cosmétique) · J6 argent + ×2 · J7 grand cadeau (décoration rare + argent). Règle D11 : chaque argent ≈ quelques minutes du revenu du joueur.
- **Série** : lanterne + « Série : 3 jours » ; « Prochain cadeau dans 23:59:59 ». Jour manqué : [A1] (proposition : la série repart au jour 1, les jours déjà pris restent cochés).
- **Touches** : Croix = Récupérer (effet : la carte s'ouvre, les pièces volent vers le solde ou le boost vole vers sa pastille), Rond = Plus tard. Après « Récupérer » sur un boost : choix « Utiliser maintenant » (Croix) ou « Garder » (Rond, va dans le stock de la colonne droite).
- **Pas de** « passer un jour », pas d'achat d'argent (D11, DEC-009).

## 5. Guidage : empreintes de la Lueur (cadre b)
- **Quoi** : une file d'empreintes bleues lumineuses dans la neige, de l'avatar au **prochain bouton abordable** ; au-dessus du bouton, un chevron bleu qui monte et descend doucement.
- **Hors champ** : une flèche bleue au bord de l'écran (dans la zone sûre) avec la petite icône de l'objet, qui pointe vers lui.
- **Choix de la cible** : le bouton « chantier » abordable ; sinon le « petit plus » abordable ; sinon le bouton qui sera abordable le plus tôt (empreintes plus pâles + « encore 18 s » sur le bouton).
- **Recalcul** : 2 fois par seconde, chemin droit au sol (pas de recherche de chemin au début : tous les boutons sont à moins de 15 m, étude A1 §4.1).
- **Disparaît** : quand le joueur marche sur le bouton (l'achat le fait disparaître) ; s'efface à moins de 3 m (le bouton suffit) ; caché pendant une fenêtre ouverte, une cinématique ou la construction libre. Après le déblocage, il ne revient que pour une mission (réglage « Guidage : toujours / début seulement / jamais », défaut « début seulement »).
- **Indice temporisé** : sans achat depuis 10 s alors qu'un bouton est abordable, les empreintes brillent plus fort, petit appel sonore, Marcel montre le bouton (étude A1 §4.2).
- **Réduire les mouvements** : chevron fixe, empreintes sans pulsation.

## 6. Bouton d'achat au sol : la « plaque d'Émile » (cadres b et b bis)
- **Aspect 3D** (à modéliser par l'Art) : disque de planches de bois (Ø ≈ 3 m) posé dans la neige, bordé d'un **anneau** de couleur d'état ; une **lanterne** sur un petit poteau à côté ; au-dessus, un panneau flottant (BillboardGui) : icône de l'objet, **prix en gros**, nom court (≤ 24 caractères) en petit.
- **États** (couleur + icône + mot, jamais la couleur seule) :
| État | Anneau | Lanterne | Panneau |
|---|---|---|---|
| Verrouillé (condition) | gris, pointillé | éteinte | cadenas + condition « ★★ » ; nom en Givre |
| Trop cher | se **remplit en or** à mesure que le solde monte | éteinte | prix en Givre + « encore 18 s » (manque ÷ revenu, comme la carte d'objectif) |
| Disponible | vert Sapin clair, respiration lente | allumée (chaude) | prix en Neige sur fond vert + « Acheter » |
| Achat en cours (> 50 € : rester 0,5 s) | se ferme en Lanterne | flamme qui grandit | « Reste dessus… » |
- **Achat** : marcher dessus (≤ 50 €, immédiat ; > 50 €, rester 0,5 s) **ou Carré** face au bouton (immédiat, à la manette c'est le plus sûr). Trop cher : rien ne se passe en marchant ; Carré → secousse du prix + 2 notes graves + « Encore 12,40 € ».
- **Effet d'achat (2 à 3 s)** : la plaque s'enfonce dans la neige (bouffée de poudreuse), l'objet sort de la neige pièce par pièce, coups de marteau, « ding » final, vibration (GAME_FEEL `Purchase`), « -20,00 € » flotte, le solde descend en roulant ; puis le bouton suivant apparaît (pop + petit carillon) et les empreintes repartent vers lui.
- **Deux boutons visibles à la fois** (étude A1) : un « chantier » (plaque plus grande, lanterne double) et un « petit plus » (3 à 15 €).
- Lisibilité : panneau à taille fixe à l'écran jusqu'à 40 m (puis caché), prix ≥ 28 px en référence 720.

## 6 bis. Encaisser soi-même au guichet (cadre f, DEC-042)
- **Où** : chaque guichet (forfaits, location, buvette) a un **tapis de service** derrière le comptoir (planche claire avec une empreinte de pied bleue). Le joueur s'y place : la caméra se cale doucement derrière lui, face à la file.
- **File visible** : les clients attendent devant le comptoir (3 à 5 visibles, les suivants comptés « +4 »). Au-dessus du premier : une bulle avec ce qu'il veut (ticket de forfait, skis, tasse) et le prix « 5,00 € », et un **petit anneau de patience** qui se vide (durée et effet [A1]).
- **Invite** (bas centre, plus grande que les autres) : « [Carré] Encaisser ». **Une pression = un client servi** : le client tend la main, la pièce saute du comptoir et vole en arc vers le solde, « +5,00 € » en Or, son de caisse court (hauteur légèrement montante si on enchaîne vite), petite vibration ; le client part vers les pistes, le suivant avance (0,4 s). Pas de maintien, pas de double pression nécessaire. Appui trop tôt (personne au comptoir) : rien, aucun son.
- **Quand le joueur s'éloigne** : les clients attendent ; la bulle du premier passe en « … » ; si une file se forme pendant la phase des boutons, les empreintes de guidage peuvent ramener au comptoir (règle de priorité [A1]). Le jeu ne bloque jamais : aucun achat n'exige d'encaisser à un instant précis.
- **Après l'embauche** : l'employé (PNJ) prend le tapis ; l'invite disparaît ; la pièce vole toujours vers le solde (plus petite), sans son à chaque client (son `Coin` discret).
- **Tactile** : gros bouton « Encaisser » à droite ; **PC** : E ou clic sur le client.

## 7. Boosts ×2 argent et vitesse (cadre c)
- **×2 argent** : pièce dorée marquée « ×2 ». Effet décidé par l'économie (étude A1 : « Fête de la station », les clients dépensent double, conforme à D11). Pendant l'effet : contour doré du solde, chaque « +5,00 € » flottant devient « +10,00 € » avec un petit « ×2 ».
- **Vitesse** : chaussure de ski avec traits de vitesse. Effet [A1/créateur] (proposition : l'avatar court plus vite, sans effet sur l'argent).
- **Pastille active** (bas gauche) : icône 56 px, anneau qui se vide, minuteur « 2:41 ». 10 dernières secondes : l'anneau passe en Lanterne (pas de clignotement). Fin : toast « ×2 argent terminé » + son descendant.
- **Colonne droite** : chaque boost avec son état : « Gratuit ×1 » (stock), « Prêt », ou minuteur de recharge. S'active depuis l'onglet Boosts (croix droite → L1/R1). Reprendre un boost actif **prolonge** le minuteur jusqu'à un plafond [A1] (D11 : multiplicateurs plafonnés).
- **Gratuits seulement** : gagnés en jouant (cadeau du jour, objectifs, missions). La version Robux est **suspendue** (D11 maintenue, synthèse du 2026-12-07 §7) : aucun emplacement payant n'est dessiné.

## 8. Sous-améliorations d'un bâtiment (cadre c)
- **Ouverture** : Carré devant un bâtiment déjà construit (invite « [Carré] Améliorer »), en exploration comme en construction libre. Pendant la phase des boutons, les étapes importantes restent aussi des boutons au sol (étude A1 : téléski en 3 étapes).
- **Forme** : panneau à droite de l'écran (le bâtiment reste visible à gauche). Enseigne : nom + « Niv. 1 ». 3 à 5 lignes : icône, nom court, **pastilles de progression** ●●○○○, effet en pictogramme (« + skieurs », « - attente », « + beauté »), prix. En bas : barre « Niveau 2 : 1 / 3 » ; quand tout est plein, la ligne « Passer au niveau 2 » devient dorée.
- **Touches** : croix haut / bas = choisir, Croix = acheter (pop de la ligne, pastille qui se remplit, arpège), Rond = fermer ; L1 / R1 = bâtiment précédent / suivant.
- États des lignes : acquis (coche), disponible (prix vert), trop cher (prix Givre + « encore 25 s »), verrouillé (cadenas + condition).

## 9. Nouveau menu de construction, après le déblocage (cadre d)
- **Déblocage** : bouton gratuit « Carnet d'Émile » (≈ 12 min), cinématique de palier ≤ 8 s, puis l'icône « [Triangle] Construire » apparaît en bas à droite avec une pastille « Nouveau ».
- **Temps 1, choisir** (Triangle) : un plateau en bas de l'écran. Rangée d'onglets **L1 / R1** : Pistes · Remontées · Bâtiments · Décor · Outils. Rangée de grandes cartes (image de l'objet, nom court, prix ; « Nouveau » en rouge d'enseigne ; cadenas + condition) parcourue avec **croix gauche / droite**. À droite, la fiche de l'objet choisi en 3 pictogrammes (+ skieurs, + beauté, + argent par client). Croix = prendre l'objet, Rond / Triangle = fermer.
- **Temps 2, poser** : le plateau se replie en une ligne d'aides ; l'objet suit le réticule (fantôme bleu glacier, cercle vert = possible, rouge + mot = impossible). Croix = poser, L1 / R1 = tourner, Rond = retour au plateau, Carré maintenu = démolir ce qui est visé.
- **Outils** (5e onglet) : Déplacer, Améliorer (ouvre le panneau du §8), Couleurs, Démolir. Pistes : « Tracé conseillé » en 1 pression (R1 dans l'onglet, DEC-018).
- Lecture à 2-3 m : cartes 150 × 150, nom ≥ 20 px, prix ≥ 24 px ; 5 cartes visibles au plus.

## 10. Arbre de compétences (cadre e, forme seulement)
- **Ouverture** : croix haut (« Ma station »), onglets **L1 / R1** : Arbre · Équipe (§10 bis) · Tableau (l'actuel panneau de la station : forfait, remontées).
- **Forme** : un **grand sapin** dessiné en fond ; tronc = « Station d'Émile » ; 3 branches de bas en haut : **Accueil** (venue des skieurs), **Remontées** (débit), **Services** (location, buvette). Nœuds ronds de 64 px reliés par des traits ; acquis = or + trait doré, achetable = contour Lanterne + pastille, verrouillé = gris + cadenas. Le sommet (étoile) est un gros nœud de fin de branche.
- **Fiche à droite** : icône, nom, effet (« + [A1] % de skieurs à l'arrivée »), coût dans la monnaie de l'arbre [A1], condition.
- **Touches** : stick gauche ou croix = passer d'un nœud à l'autre, Croix = débloquer (le nœud s'allume, la lumière court le long du trait jusqu'aux nœuds suivants), Rond = fermer.
- Les nœuds, leur nombre, leur monnaie et leurs effets viennent de l'économie ; la maquette montre 3 × 4 nœuds pour la forme.

## 10 bis. Employés : embaucher et améliorer (cadre g, DEC-042)
- **Ouverture** : onglet **Équipe** de « Ma station » (croix haut, puis L1 / R1), ou Carré devant un employé. Pendant la phase des boutons, la 1re embauche est aussi un **bouton au sol** devant le guichet (« Embaucher un caissier »), un des premiers grands achats.
- **Forme** : une carte par **poste** (Guichet des forfaits, Location, Buvette), côte à côte :
  - poste occupé : portrait de l'employé, prénom, « Niv. 2 », 2 ou 3 qualités en pastilles ●●○○○ avec pictogramme (Rapidité = horloge, Amabilité = cœur, Équipe = 2 silhouettes « plus nombreux ») ; chaque qualité a son prix ; la ligne choisie a le contour Lanterne ;
  - poste libre : silhouette en pointillés, « Encaisse à ta place », gros bouton vert « Embaucher · prix » ;
  - poste verrouillé : cadenas + condition (« Répare la buvette »).
- **Rangée du bas** : les futurs métiers (moniteur, pisteur, conducteur de dameuse) en icônes grisées avec leur condition, pour donner envie (DEC-042 : « toujours quelque chose à améliorer »).
- **Touches** : croix gauche / droite = poste, croix haut / bas = qualité, Croix = embaucher / améliorer, Rond = fermer, L1 / R1 = onglet.
- **Retour** : à l'embauche, courte scène (1,5 s) où l'employé arrive au comptoir en saluant, son `Hire` ; à l'amélioration, étincelles sur l'employé dans le monde + arpège `Upgrade`.
- Prénoms des employés : originaux, choisis avec la narration ; nombres de niveaux, prix et effets [A1].

## 11. Sons nécessaires (à choisir dans la bibliothèque gratuite de Roblox, tâche A5)
Famille commune : **bois, neige, cloches, grelots** (identité alpine). Courts (≤ 1 s sauf mention), sans voix ni musique connue. « Clé » = clé de `FeedbackSounds.luau` déjà prévue ; « neuf » = clé à ajouter.
| Événement | Type de son | Clé |
|---|---|---|
| Fenêtre « Cadeau du jour » qui s'ouvre | glissement de bois + grelots légers | neuf `DailyOpen` |
| Cadeau récupéré (argent) | pièces qui tintent + carillon 2 notes | `Reward` |
| Cadeau récupéré (boost) | scintillement montant | neuf `BoostGet` |
| Grand cadeau du jour 7 | courte fanfare de cloches (≤ 1,5 s) | `Star` |
| Nouveau bouton au sol qui apparaît | « pouf » de neige + petit ding | neuf `PadAppear` |
| Bouton qui devient abordable (lanterne s'allume) | une note de carillon douce | neuf `PadReady` |
| Maintien sur un bouton > 50 € | ton qui monte (0,5 s) | neuf `PadHold` |
| Achat d'un bouton | toc bois + petite caisse | `Purchase` |
| L'objet sort de la neige (2-3 s) | 3 coups de marteau + bouffée de neige + ding final | neuf `BuildRise` |
| Achat refusé (trop cher) | 2 notes graves douces | `Refuse` |
| Encaisser un client soi-même (Carré) | caisse courte + pièce qui saute ; hauteur qui monte un peu si on enchaîne | neuf `Serve` |
| Client qui arrive au comptoir | pas sur la neige + petit grelot | neuf `QueueStep` |
| Embaucher un employé | porte qui s'ouvre + petite fanfare de 3 notes | neuf `Hire` |
| Améliorer un employé | arpège montant de 3 notes | `Upgrade` |
| Argent encaissé par un employé | petite pièce, hauteur variable (très discret) | `Coin` |
| Groupe de skieurs qui arrive | glissement de skis + grelot | neuf `SkiersArrive` |
| Station ouverte | cloche de remontée | `StationOpen` |
| Étoile gagnée | fanfare de cloches | `Star` |
| Indice de guidage (10 s sans achat) | deux petits « ding » doux | neuf `GuideHint` |
| Boost activé | souffle montant + scintillement | neuf `BoostOn` |
| Boost : 10 dernières secondes | un tic-tac doux (une fois) | neuf `BoostLow` |
| Boost terminé | note descendante douce | neuf `BoostOff` |
| Sous-amélioration achetée | arpège montant de 3 notes | `Upgrade` |
| Bâtiment qui passe au niveau supérieur | fanfare + `BuildRise` | `Star` + neuf |
| Nœud de l'arbre débloqué | carillon de verre + souffle | neuf `SkillUnlock` |
| Ouvrir / fermer une fenêtre | bois qui glisse / bois qui se pose | neufs `UiOpen`, `UiClose` |
| Déplacer la sélection | tic très léger | neuf `UiMove` |
| Changer d'onglet (L1 / R1) | page de carnet qui tourne | neuf `UiTab` |
| Valider / retour | clic / clic grave | `UiConfirm`, `UiBack` |
| Carnet d'Émile : construction libre débloquée | court thème musical (≤ 3 s) + page qui tourne | neuf `FreeBuildUnlock` |
| Pose en construction libre ; tourner ; démolir | toc feutré ; clic cranté ; souffle + pièces | `Place` ; neuf `Rotate` ; `Remove` |
| Musique d'ambiance | boucle calme, instruments acoustiques, volume bas | tâche A5 (groupe Musique) |
Vibrations : celles de `GAME_FEEL.md` §2 ; nouveaux événements alignés (achat = `Purchase`, nœud = `Upgrade`, cadeau = `Reward`).

## 12. PC et mobile
- **PC** : mêmes icônes, cliquables, nom au survol ; lettres affichées au coin (R, J, N, P, E, B). Aucune lettre parmi A, Q, Z, W, M (AZERTY / QWERTY, `HUD.md` §3 point 7).
- **Mobile** : colonnes gauche et droite gardées (cibles ≥ 48 px réels) ; le solde monte au-dessus de la zone du joystick (bas gauche) ; bouton « Acheter » contextuel à droite, au-dessus du bouton de saut ; plateau de construction en 4 cartes visibles.

## 13. Points ouverts pour le créateur (classés)
1. **Encaisser quand le joueur est loin** (DEC-042) : les clients attendent-ils sans fin, repartent-ils après un délai (argent perdu), ou paient-ils seuls plus lentement ? Recommandation UI : ils attendent, sans perte, pour ne jamais bloquer ni punir pendant la phase des boutons ; à trancher avec l'économie.
2. **Revenu par seconde** : l'étude A1 l'affiche en bas à gauche ; le créateur a dit « on ne gagne pas de l'argent toutes les secondes ». La maquette montre le **nombre de skieurs** (et leurs pièces) à la place. À confirmer.
3. **« Vitesse en plus »** : l'avatar court plus vite (proposé, sans effet d'argent) ou la station va plus vite (skieurs plus rapides, donc un multiplicateur soumis au plafond D11) ?
4. **Cadeau du jour** : 7 jours (demande du 2026-12-07) au lieu des 5 de l'étude A1 ; jour manqué : la série repart au jour 1 ?
5. Achat en marchant **et** avec Carré : d'accord ? (Carré seul serait plus sûr contre les achats par erreur.)
6. Nom de l'arbre (« Ma station », « Savoir-faire d'Émile » ?) et de sa monnaie.
Tranché : boosts **gratuits seulement**, version Robux suspendue (D11 maintenue, synthèse du 2026-12-07 §7).

## 14. Propositions au Lead Luau (plus tard, après validation)
1. Actions d'entrée : `ToggleRewards` (croix droite, R) ; `ToggleStationPanel` devient « Ma station » (onglets Arbre / Équipe / Tableau) ; `Interact` unique sur Carré / E avec priorité tapis de service (Encaisser) > bouton au sol > bâtiment (sous-améliorations) > vestige > dameuse. L'encaissement doit supporter des pressions rapides (anti-répétition serveur de l'ordre de 0,25 s, à fixer avec le QA).
2. Contrats `src/shared/Types` : bouton au sol (`id`, `state` = Locked | TooExpensive | Ready, `price`, `fill` 0-1, `etaSeconds`, `condition`), cible de guidage (attribut `GuideTarget`), guichet (`counterId`, `queueLength`, `front` = demande + prix + patience 0-1, `staffed`), employés (`postId`, `hired`, `level`, `traits`), boosts (`BoostMoneyEndsAt`, `BoostSpeedEndsAt` en temps serveur, stock), cadeau du jour (`day`, `streak`, `nextAt`, `claimable`), sous-améliorations (`steps`, `level`), arbre (`nodes`, `points`). Le serveur décide de chaque encaissement (le client n'envoie que « servir au comptoir X »).
3. `Format.MoneyShort` pour les panneaux au sol (« 20 € », « 71,60 € »).
4. Flèche de bord d'écran : projection `Camera:WorldToViewportPoint`, bornée à la zone sûre.
5. Entonnoir `LogOnboardingFunnelStepEvent` par bouton (étude A1 §4.9).

## 15. Code de l'interface (étape B3, 2026-12-07) : **généré**, non exécuté
### 15.1 Modules (`src/client/UI/`, propriétaire ui-ux)
| Module | Rôle | Maquette |
|---|---|---|
| `Refonte` | point d'entrée unique : monte tout, choisit l'invite (tapis > bouton > bâtiment), route `ActionResult` et `ProgressEvent` | — |
| `RefonteHud` | icônes au bord (cadeau, journal, Ma station, Paramètres ; boosts à droite), solde qui roule, skieurs, pastilles de boosts actifs, planche « Réveil de la station », **prochain achat toujours visible**, badge de niveau + barre d'XP, son `LevelUp`, message d'une ligne, invite du bas, pièce qui vole vers le solde | b |
| `PadGuide` | panneaux flottants des boutons au sol (verrouillé / trop cher + « encore 18 s » / disponible / maintien), achat en marchant (≤ 50 € immédiat, au-delà 0,5 s), Carré = achat immédiat, empreintes de la Lueur, chevron, flèche au bord de l'écran, indice après 10 s, guidage vers le guichet quand un client attend | b, b bis |
| `CounterPrompt` | bulle du 1er client (demande, prix, patience, « +4 »), « … » quand le joueur est loin, invite « Encaisser » sur le tapis, pièce qui saute, son qui monte si l'on enchaîne | f |
| `DailyGift` | 7 cartes (jour du jour soulevé, jours pris cochés, jour 7 doré), série, compte à rebours, Récupérer / Plus tard ; boosts gratuits « Utiliser » (aucun Robux) ; s'ouvre seul à l'arrivée si un cadeau attend | a, c |
| `StationMenu` + `SkillTreeView` + `CrewView` | « Ma station » : onglets Arbre · Équipe · Tableau (L1 / R1) ; 8 sapins (3 visibles, L2 / R2, Triangle = prochain achat, étages repliés, maîtrise, « Rendre mes ❄ » en 2 pressions) ; employés (embauche, Rapidité / Amabilité / Renfort en pastilles, futurs métiers) | e, g |
| `UpgradePanel` | sous-améliorations d'un bâtiment, panneau à droite, L1 / R1 = bâtiment voisin, « Passer au niveau 2 » | c |
| `RefonteKit`, `RefonteView`, `Icons` | briques (icône encadrée de bois, aide de touche, bouton de manette, fenêtre à enseigne), lecture des attributs, pictogrammes de repli (emoji) en attendant les images de l'Art | — |
Retouches : `Theme` (+ Bois, Rouge d'enseigne, Lueur, Verrouillé), `Feedback` (+ 20 événements, hauteur de son `pitch`), `FeedbackSounds` (+ 17 clés vides, `LevelUp` provisoire), `Strings.Refonte` (textes, 43 noms de boutons, 128 compétences).
Choix tranché (ARBRE §2.5, laissé à l'ui-ux) : proposition retenue telle quelle, sauf la vue d'ensemble R3 (reportée : les 8 pastilles du haut suffisent).

### 15.2 Branchement attendu du Lead (hors de la zone ui-ux)
1. `UiController` : `Refonte.Init({ send, results, progress, input, build, cinematic, groomer, menu, onJournal, onSettings, onBoard, getUiScalePreference, uiScaleChanged })` (exemple en tête de `UI/Refonte.luau`). `send(name, ...)` = `Net.FireServer` ; `results` / `progress` = signaux des Remotes `ActionResult` et `ProgressEvent`.
2. `Config/InputActions` : `Interact` (Carré / E) -> `Refonte.Interact` dans un contexte prioritaire activé sur `Refonte.InteractTargetChanged` (comme `Heritage`) ; `ToggleRewards` (croix droite / R) -> `Refonte.ToggleRewards` ; `ToggleStationPanel` -> `Refonte.ToggleStation`.
3. `Refonte.WindowChanged(true)` : geler construction, caméra et personnage, et couper les actions de la croix (journal, Paramètres) comme pour le journal ; L1 / R1, L2 / R2, Triangle et Rond sont lus par la fenêtre ouverte (`UserInputService`, comme `HeritagePrompt`) en attendant des actions dédiées.
4. `HudController` : cacher l'ancien panneau de solde, la carte d'objectif, la ligne du guide et le bouton engrenage quand `Refonte` est monté (§3 : le nouveau HUD les remplace) ; garder la ligne de mission (`StoryHud`) en dessous de la planche.
5. Pas de besoin de contrat bloquant. Souhaits : `ProgressEvent` « Xp » pour les petites XP (sinon `ActionResult.xp`) ; attribut `Kind` sur les installations fixes (repli actuel : `UpgradeRules.FixtureKind`) ; un employé qui encaisse pourrait envoyer un `ProgressEvent` « Coin » groupé (pièce discrète depuis le comptoir, non codée).

### 15.3 À vérifier en Play (Studio Director)
Manette PS5 et télé : lisibilité à 2-3 m du HUD, des panneaux au sol (jusqu'à 40 m) et de la bulle du guichet ; flèche de bord dans la zone sûre ; achat en marchant (pas d'achat en double, maintien 0,5 s au-delà de 50 €) ; encaissements enchaînés (son qui monte, aucune réponse si personne) ; cadeau à l'arrivée (après la cinématique) ; navigation à la croix dans les 3 fenêtres, Rond ferme, L1 / R1, L2 / R2, Triangle ; les emoji de repli s'affichent bien sur PS5 (sinon images de l'Art).

## 16. Construction encadrée (DEC-048) : idée d'interaction la plus simple à la manette (note, pas de code ; tâche B6)
Exigence du créateur : « tout au maximum simplifié et extrêmement intuitif ». Retour du créateur du 2026-12-07 après un tycoon de parc d'attractions sur PS5 (principes seulement, rien n'est repris) : pas de guidage = jeu abandonné ; menu de construction correct mais **trop chargé** ; emplacements préfaits = bonne idée ; **l'accroche du début est indispensable**. Conséquences :
- **Guidage permanent et évident dès la 1re seconde** : flèche de la Lueur + prochain achat toujours écrit en haut (déjà dans le code B3) ; dans le menu, l'objet conseillé est **en premier**, marqué « Conseillé ».
- **Menu court** : 3 onglets au plus (Bâtir · Pistes · Décor), 4 cartes visibles au plus, une ligne de texte, prix et effet en pictogrammes ; ce qui n'est pas encore débloqué est regroupé en une seule carte « Bientôt » (pas 10 cadenas).
- **Bâtir (emplacements au choix)** : Triangle -> carte -> Croix ; la caméra monte au-dessus de la vallée et les **emplacements libres s'allument** (anneaux de la Lueur numérotés 1, 2, 3) ; croix gauche / droite passe d'un emplacement à l'autre (la caméra glisse, l'objet fantôme y apparaît avec « + skieurs / + beauté ») ; Croix = poser, Rond = retour. **3 à 4 pressions** en tout, aucun réglage de rotation ni de grille.
- **Pistes (tracé libre par points)** : départ calé d'office sur la gare du haut ; le jeu propose **3 tracés conseillés** (vert, bleu, rouge) en rubans fantômes : croix gauche / droite pour choisir, Croix pour valider (**3 pressions**). « Modifier » (Carré) seulement pour ceux qui veulent : 3 à 5 points de contrôle déplacés au stick, aimantés au terrain, refus expliqué en une ligne.
- **Décor libre dans une zone** : la zone permise est surlignée ; le décor suit le réticule (pas de 1 m), Croix pose et **reste en mode pose** pour enchaîner, L1 / R1 tourne de 45°, Rond quitte.
- Jamais bloqué : si aucun emplacement n'est libre, la carte le dit (« Tous les emplacements sont pris : démolis ou améliore ») et propose l'action.
