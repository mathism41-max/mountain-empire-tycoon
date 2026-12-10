# Refonte de l'interface des 10 premières minutes (DEC-040, DEC-041)

Propriétaire : ui-ux · Relecteurs : lead-luau-developer (faisabilité), game-economy-designer (chiffres), art-blender-artist (charte, boutons au sol) · Version 0.3 · 2026-12-07 (§9 et §16 : construction encadrée, DEC-048 / DEC-051 ; §3 et §7 : relecture `RELECTURE_REFONTE_2026-12-07.md`)
Statut : maquettes a, b, b bis, c, e, f, g **validées** (DEC-045, DEC-046), maquettes d à d4 de la construction encadrée **proposées** (version 0.3) ; **code B3 généré** le 2026-12-07 (`src/client/UI/`, §15), non exécuté en Studio, à brancher par le Lead (§15.2). Maquettes : `docs/ui/maquettes/refonte.html` (11 cadres 1280 × 720, ouvrir dans un navigateur ; rendus PNG à côté, dont `d-menu-construction.png`, `d2-choix-emplacement.png`, `d3-pistes-traces.png`, `d4-plaque-emplacement.png`).
Cadre : DEC-018, DEC-020, DEC-040, DEC-041, DEC-042 (encaisser soi-même au guichet, puis employés ; `docs/reports/point-vision-progression-2026-12-07.md`), D10, D11, D12 ; étude A1 `docs/design/ETUDE_TYCOONS_ROBLOX.md` (plaques de Steve, empreintes de la Lueur) ; `STYLE_GUIDE.md`, `GAME_FEEL.md`. Références du créateur (`assets/references/tycoons/`) : **principes seulement** (icônes au bord, cadeau du jour, faisceau, petits achats), rien n'est repris de leur dessin ni de leurs textes.
Chiffres : tout montant marqué **[A1]** vient de l'étude économie (en cours) ; ceux des maquettes sont des exemples tirés de l'étude A1 ou des emplacements.

## 1. Ce qui change, en une phrase par point
1. **Presque plus de texte** : des icônes au bord de l'écran, une seule ligne au centre-haut, des prix et des chiffres.
2. **Le monde guide** : des empreintes bleues lumineuses (la Lueur de Steve) mènent au prochain bouton ; une flèche au bord de l'écran si le bouton est hors champ.
3. **Acheter = marcher sur un bouton au sol** (ou Carré devant). L'objet sort de la neige avec son, effet et vibration.
4. **Encaisser soi-même** : derrière le comptoir, une pression de Carré par client, la pièce saute vers le solde. Plus tard, des **employés** encaissent à sa place et s'améliorent.
5. **Un cadeau dès l'arrivée** (7 jours), des **boosts gratuits** visibles avec un minuteur, des **sous-améliorations** et un **arbre** pour qu'il reste toujours quelque chose à acheter.
6. **Le choix des emplacements arrive à ≈ 12 min 40** avec le carnet de Steve (DEC-048) : un menu court en deux écrans (choisir l'objet, puis sa place parmi 2 à 4 emplacements numérotés), 3 pressions pour le conseillé.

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
Référence 1280 × 720, `UIScale`, zone sûre TV : `CoreUISafeInsets` + **64 px à gauche et à droite, 36 px en haut et en bas, sur tous les appareils** (5 %, comme les maquettes ; le plus simple, décidé le 2026-12-07). Colonne droite unique alignée sur le bord droit des étoiles. Coin haut gauche libre (menu Roblox). **Aucun élément du HUD n'est sélectionnable** : chaque icône s'ouvre par une touche directe ; la glyphe de la touche est dessinée au coin de l'icône.
| Zone | Élément | Info montrée | Manette PS5 | Clavier | Tactile |
|---|---|---|---|---|---|
| Bas gauche | **Solde** (pièce + montant, 40 px) | solde ; « +5,00 € » qui monte à chaque client ; rebond à chaque gain | — | — | — |
| Bas gauche, au-dessus du solde | **Skieurs** (pictogramme + nombre) | skieurs présents ; « +6 » en vert quand un groupe arrive. **Pas de revenu par seconde** (D11, DEC-041) | — | — | — |
| Gauche, colonne de 4 | **Cadeau du jour** (paquet) | pastille rouge « 1 » si un cadeau attend | croix droite | R | appui |
| | **Journal** (carnet) | pastille si mission nouvelle | croix gauche | J | appui |
| | **Ma station** (sapin étoilé) : onglets Arbre · Équipe · Station | pastille si un nœud ou une amélioration d'employé est achetable | croix haut | N | appui |
| | **Paramètres** (roue) | — | croix bas | P | appui |
| Droite, colonne sous les étoiles et le niveau | **Boosts** ×2 argent et Vitesse | « Gratuit ×1 » en stock, « Jour 2 » / « Dans 19 h » s'il est épuisé ; **pendant l'effet** : anneau doré + minuteur « 2:41 » (remplace les pastilles du bas, supprimées le 2026-12-07) | croix droite (glyphe dessiné si un boost est en stock) | R | appui |
| Haut centre | **Planche d'avancement** « Réveil de la station » | barre + « 9 / 30 » ; à droite le carnet de Steve avec cadenas = le but | — | — | — |
| Haut centre, dessous | **Une ligne** (toast) | « +6 skieurs ! », « Station ouverte ! » (≤ 30 caractères, 2,5 s) | — | — | — |
| Haut droite | **Étoiles** ★★☆, puis **niveau** (badge + barre d'XP) juste dessous | note de la station ; niveau du joueur | — | — | — |
| Bas centre | **Invite** (seulement près d'un bouton, d'un comptoir ou d'un bâtiment) | « [Carré] Acheter », « [Carré] Encaisser » ou « [Carré] Améliorer » | Carré | E | bouton contextuel |
| Bas droite | (rien pendant les boutons) ; après le carnet : tuile **« Construire »** (marteau) + pastille « Nouveau » | ouvre le plateau sur le conseillé (§9) | Triangle | B | bouton marteau |
Règles : le nom d'une icône s'affiche à côté d'elle **la première fois** qu'elle apparaît (2 s) et au survol de la souris ; ensuite icône seule (réglage « Aides de touches »). Pendant la phase des boutons, la construction (Triangle) est cachée ; la planche d'avancement montre qu'elle arrive. Ce HUD remplace le panneau de solde, la carte d'objectif, la ligne du guide et la barre de construction de `HUD.md` v0.2.

## 4. Cadeau du jour (cadre a)
- **Quand** : à l'arrivée (après la cinématique courte), si un cadeau attend ; sinon jamais. Plus tard depuis l'icône (croix droite).
- **Forme** : fenêtre centrale, titre sur enseigne rouge « Cadeau du jour », 7 cartes « Jour 1 » à « Jour 7 » en ligne. Jour du jour : contour Lanterne, carte soulevée, halo ; jours pris : coche verte + carte assombrie ; jours à venir : normaux ; **jour 7 : grande carte dorée « Grand cadeau »**.
- **Contenu (emplacements, montants [A1])** : J1 argent · J2 boost ×2 argent [durée] · J3 argent · J4 boost vitesse [durée] · J5 décoration offerte (cosmétique) · J6 argent + ×2 · J7 grand cadeau (décoration rare + argent). Règle D11 : chaque argent ≈ quelques minutes du revenu du joueur.
- **Série** : lanterne + « Série : 3 jours » ; « Prochain cadeau dans 23:59:59 ». Jour manqué : [A1] (proposition : la série repart au jour 1, les jours déjà pris restent cochés).
- **Touches** : Croix = Récupérer (effet : la carte s'ouvre, les pièces volent vers le solde ou le boost vole vers sa pastille), Rond = Plus tard. Après « Récupérer » sur un boost : choix « Utiliser maintenant » (Croix) ou « Garder » (Rond, va dans le stock de la colonne droite).
- **Pas de** « passer un jour », pas d'achat d'argent (D11, DEC-009).
- **Jour 1 = Fête ×2 de 5 min lancée à l'ouverture** (2026-12-10 soir, `docs/design/CALENDRIER_CADEAUX.md` §11, option A ; règle pure `UI/DailyGiftRules`, test `tests/unit/DailyGiftUi.spec`) :
  - le cadeau en grand dit « Fête · 5 min » et la petite ligne au-dessus « Jour 1 · la Fête démarre tout de suite » (le joueur ne la cherche pas dans sa réserve) ;
  - **tout 1er cadeau** (`DailyStreak` = 0, jour 1 ; même condition que `DailyRules.MoneyFor`) : le montant de Steve écrit en chiffres devant, « 2 000 € + Fête 5 min » (`FirstEverDay1Cents` = 2000 unités = 2 000 € affichés depuis DEC-126 ; le « 20 € » du critère §11.5 date d'avant DEC-126) ; jamais affiché tant que `DailyStreak` n'est pas arrivé ;
  - après « Récupérer » (`gift.partyNow`) : effet et message « Fête ! Les skieurs dépensent ×2 » comme « Utiliser » (et non l'effet « boost rangé dans la réserve ») ; la ligne « Fête ×2 » affiche « En cours · 4:59 ».
  - **Relecture QA S3-5 (2026-12-10 soir)** : le client lit `gift.partyStarted` (`DailyRules.BoostReply`, ce que le serveur a vraiment fait ; `DailyGiftRules.PartyOutcome`) : > 0 = « Fête ! » sur la tuile de la Fête du HUD ; 0 avec `party` = 1 = Fête rangée (effet « dans la réserve ») ; 0 avec `party` = 0 = message « Réserve pleine : la Fête du cadeau n'a pas pu être ajoutée. ». **Sélection manette** (`FocusAfterGift`) : Fête lancée -> le **ticket du jour** (Croix n'y fait rien), jamais « Utiliser » (Croix y dépensait une Fête de la réserve) ; boost rangé -> son « Utiliser » ; sinon le ticket du jour. **À l'ouverture** (`OpenFocus`) : « Récupérer » si prêt, sinon « Utiliser » du 1er boost en réserve qui ne tourne pas déjà, sinon le ticket du jour.

## 5. Guidage : empreintes de la Lueur (cadre b)
- **Quoi** : une file d'empreintes bleues lumineuses dans la neige, de l'avatar au **prochain bouton abordable** ; au-dessus du bouton, un chevron bleu qui monte et descend doucement.
- **Hors champ** : une flèche bleue au bord de l'écran (dans la zone sûre) avec la petite icône de l'objet, qui pointe vers lui.
- **Choix de la cible** : le bouton « chantier » abordable ; sinon le « petit plus » abordable ; sinon le bouton qui sera abordable le plus tôt (empreintes plus pâles + « encore 18 s » sur le bouton).
- **Recalcul** : 2 fois par seconde, chemin droit au sol (pas de recherche de chemin au début : tous les boutons sont à moins de 15 m, étude A1 §4.1).
- **Disparaît** : quand le joueur marche sur le bouton (l'achat le fait disparaître) ; s'efface à moins de 3 m (le bouton suffit) ; caché pendant une fenêtre ouverte, une cinématique ou la construction libre. Après le déblocage, il ne revient que pour une mission (réglage « Guidage : toujours / début seulement / jamais », défaut « début seulement »).
- **Indice temporisé** : sans achat depuis 10 s alors qu'un bouton est abordable, les empreintes brillent plus fort, petit appel sonore, Marcel montre le bouton (étude A1 §4.2).
- **Réduire les mouvements** : chevron fixe, empreintes sans pulsation.

## 6. Bouton d'achat au sol : la « plaque de Steve » (cadres b et b bis)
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
- **Pendant l'effet** : la tuile du boost (colonne droite) a un anneau doré qui se vide et son étiquette affiche le minuteur « 2:41 » (plus de pastille en bas à gauche : elle passait sous l'invite, relecture du 2026-12-07). 10 dernières secondes : anneau et minuteur en Lanterne (pas de clignotement). Fin : toast « ×2 argent terminé » + son descendant.
- **Colonne droite** : chaque boost avec son état : « Gratuit ×1 » (stock), « Prêt », ou minuteur de recharge. S'active depuis l'onglet Boosts (croix droite → L1/R1). Reprendre un boost actif **prolonge** le minuteur jusqu'à un plafond [A1] (D11 : multiplicateurs plafonnés).
- **Gratuits seulement** : gagnés en jouant (cadeau du jour, objectifs, missions). La version Robux est **suspendue** (D11 maintenue, synthèse du 2026-12-07 §7) : aucun emplacement payant n'est dessiné.

## 8. Sous-améliorations d'un bâtiment (cadre c)
- **Ouverture** : Carré devant un bâtiment déjà construit (invite « [Carré] Améliorer »), en exploration comme en construction libre. Pendant la phase des boutons, les étapes importantes restent aussi des boutons au sol (étude A1 : téléski en 3 étapes).
- **Forme** : panneau à droite de l'écran (le bâtiment reste visible à gauche). Enseigne : nom + « Niv. 1 ». 3 à 5 lignes : icône, nom court, **pastilles de progression** ●●○○○, effet en pictogramme (« + skieurs », « - attente », « + beauté »), prix. En bas : barre « Niveau 2 : 1 / 3 » ; quand tout est plein, la ligne « Passer au niveau 2 » devient dorée.
- **Touches** : croix haut / bas = choisir, Croix = acheter (pop de la ligne, pastille qui se remplit, arpège), Rond = fermer ; L1 / R1 = bâtiment précédent / suivant.
- États des lignes : acquis (coche), disponible (prix vert), trop cher (prix Givre + « encore 25 s »), verrouillé (cadenas + condition).

### 8.1 Lignes longues (DEC-064, 2026-12-08) : `UI/StepBar`
Les lignes passent de 3-5 à **12-30 pastilles** (téléski, publicité, location, buvette) et les qualités d'employés à 11-12. Un texte « ●●●○○… » de 30 caractères ne tient pas et ne se lit pas à 3 m. Composant commun `UI/StepBar` (panneau d'amélioration et cartes de l'Équipe) :
- **≤ 10 pastilles** : ronds de 16 à 18 px de référence (pleins Or ; vides = fond Nuit + contour Givre 2 px), sans compteur. Rien ne change pour les lignes courtes.
- **> 10 pastilles** : **barre segmentée**, un segment par pastille, groupes de 5 séparés par un écart plus large (on compte « 5, 10, 15… » d'un coup d'œil) ; plein = Or opaque, vide = Givre transparent à 72 %. À droite, **compteur « 12 / 20 »** en gras 20 px (Or ; Pin quand la ligne est pleine). L'écart de luminosité plein / vide et le chiffre se lisent sans la couleur (daltonisme).
- **Place** : panneau d'amélioration élargi de 500 à **580 px** (corps 540) : ligne 1 = nom à gauche, effet (Pin, aligné à droite) ; ligne 2 = barre de 262 px (30 segments ≈ 6 px chacun, ≈ 9 px sur une télé 1080p) puis compteur ; prix à droite inchangé. Cartes de l'Équipe élargies de 330 à **348 px** (3 × 348 + 2 × 18 = 1080) : nom et compteur « 3 / 12 » sur la ligne 1, barre de 150 px dessous (12 segments ≈ 10 px).
- **Aucune animation** dans la barre (rien à couper pour « Réduire les mouvements ») ; le retour d'achat reste le pop du bouton et l'arpège `Upgrade`.
- **Niveau suivant** : la barre « Niveau n : x / N » est **cumulée** (téléski : 12, puis 30, puis 45). Le bouton « Passer au niveau n · prix » est maintenant **toujours visible** quand un niveau suivant existe : doré et sélectionnable quand la barre est pleine (grisé si l'argent manque) ; sinon grisé, non sélectionnable à la manette, avec « 🔒 Encore 18 pastilles pour le niveau 3 » (un clic ou un toucher rejoue ce texte en toast, rien n'est envoyé). Si le bouton choisi se grise (niveau acheté), la sélection revient à la 1re ligne.
- **Refus du serveur** (toast) : niveau « Locked » = « Encore n pastilles pour le niveau n » (ou « Remplis d'abord la barre du niveau. ») ; niveau « Cap » = « Déjà au niveau maximum. » ; pastille « Cap » = « Cette ligne est complète. » ; pastille « Locked » = « Niveau 2 requis » / « ★★ requis ». Les autres refus gardent `Strings.RefonteError` (« Cap » générique corrigé : « Déjà au maximum. » au lieu de « Au maximum pour aujourd'hui. », retour du test PS5 ; boosts et cadeau du jour ont leur propre texte).

## 9. Construction encadrée, après le carnet de Steve (cadres d, d2, d3, d4 ; DEC-048, DEC-051)
Remplace l'ancien menu à 5 onglets et pose libre (version 0.2). Spec de jeu : `docs/design/CONSTRUCTION_ENCADREE.md` (validée, DEC-051). Règle d'or : **une chose à choisir par écran, 2 écrans au plus, la sélection de départ est toujours le conseillé**. Aucune grille, aucune rotation de bâtiment, aucun outil à choisir.

### 9.1 Déblocage et première fois
- Pendant le Réveil (0:00 à 12:41) : **rien** de ce paragraphe n'existe (ni icône Construire, ni contour, ni plaque d'emplacement).
- Carnet de Steve (bouton gratuit, 12:41) : cinématique K3 ≤ 8 s (contours des emplacements tracés au sol par familles, restent 60 s). Ensuite : la tuile **« Construire »** (marteau, glyphe Triangle) apparaît en bas à droite avec la pastille rouge « Nouveau » et son nom 2 s ; les **plaques d'emplacement** (§9.5) sortent de la neige sur les emplacements libres constructibles (6 au carnet : 4 commerces, 2 luges).
- 1re mission (« Installe le point photo ») : la ligne « prochain achat » du haut dit « Point photo · 60 € » ; tant que le joueur n'a pas 60 €, l'étiquette dit « encore 1 min » comme un bouton au sol. Quand il les a : la tuile Construire respire (contour Lueur) **et** les empreintes mènent à la plaque n° 1 des commerces. Les deux chemins mènent au même écran 2.

### 9.2 Écran 1 : le plateau (Triangle) — cadre d
- **Forme** : plateau en bas de l'écran (64 → 1216 en x, 36 du bas, 236 px de haut), la vallée reste visible au-dessus. Le HUD se réduit au solde (haut gauche pendant le menu, comme la maquette) et aux étoiles.
- **Onglets L1 / R1** (boucle) : **Bâtir** (chalet) · **Pistes** (piste) · **Décor** (sapin). Onglet actif : enseigne rouge ; un onglet qui contient le conseillé porte un point Lueur.
- **Cartes croix ← →** (boucle), **4 visibles**, 150 × 150 : vignette, nom (≤ 18 caractères, 20 px), prix (24 px). La carte choisie monte de 8 px, contour Lanterne 4 px, agrandie de 5 %.
- **Ordre des cartes** : 1) **Conseillé** (ruban Lueur « Conseillé ») = la mission en cours, sinon l'achat abordable le plus utile ; 2) les autres disponibles, du moins cher au plus cher ; 3) trop chers ; 4) déjà construits ; 5) une seule carte **« Bientôt »**.
- **États d'une carte** (couleur + pictogramme + mot) :
| État | Prix / pied de carte | Croix |
|---|---|---|
| Disponible | prix sur fond Sapin clair | va à l'écran 2 |
| Trop cher | prix en Givre + horloge « encore 1 min » | secousse du prix + `Refuse` + « Encore 12,40 € » (reste sur l'écran 1) |
| Construit (plafond atteint) | coche + « Construit » ; 2e ligne « Déplacer · gratuit » | va à l'écran 2 en mode **Déplacer** |
| Bientôt (une seule carte) | cadenas + nom du prochain déblocage + condition (« ★★★ », « Chapitre 2 ») | rien (la ligne d'aide dit la condition) |
| Nouveau | pastille rouge d'enseigne « Nouveau » au coin, jusqu'à la 1re sélection | — |
- **Fiche courte** à droite des cartes (350 px) : nom de la carte choisie, 3 pictogrammes d'effet au plus (« + skieurs », « + beauté », « + € par client »), « 4 emplacements libres », puis les aides `[Croix] Choisir la place · [Rond] Fermer` (les glyphes L1 / R1 encadrent déjà les onglets). Triangle ferme aussi.
- Le plateau s'ouvre **sur l'onglet et la carte conseillés** ; si rien n'est conseillé, sur la dernière carte vue.

### 9.3 Écran 2 : choisir l'emplacement (Croix sur une carte) — cadre d2
- **Caméra** : monte en vue plongeante (caméra de construction actuelle, 55°) en 0,6 s et cadre **tous les emplacements libres de la famille** ; elle glisse ensuite vers l'emplacement choisi (0,4 s, coupée si « réduire les mouvements » : saut direct).
- **Emplacements** : seulement les **libres** (les pris ne sont pas montrés). Contour Lueur `#6FD0FF` de 0,4 m à la taille max de l'emplacement, au sol ; au centre, **grand numéro** dans une pastille ronde (BillboardGui à taille fixe à l'écran : 64 px, 40 px de chiffre), numérotés **1, 2, 3… par distance au guichet** (n° 1 = le plus proche).
- **Sélection** : le **n° 1 est présélectionné**. Emplacement choisi : pastille Lanterne agrandie (80 px), contour épaissi qui respire, **objet fantôme** bleu glacier posé dedans (orientation de l'emplacement). Autres : pastille Nuit, chiffre Neige, contour fin.
- **Bandeau du bas** (une ligne, 64 px, centré) : `[←][→] Place 1 / 3 · [Croix] Construire · 60 € · [Rond] Retour`. Au-dessus, une pastille d'effet propre à la place : « +12 Beauté (Location) » (seul chiffre qui change d'une place à l'autre ; les places sont équivalentes en argent).
- **Croix = construire tout de suite**, sans confirmation (rien n'est définitif). Puis : la plaque d'emplacement s'enfonce, l'objet sort de la neige (`BuildRise`, 2 s, caméra fixe), toast « Point photo construit ! », retour de la caméra derrière l'avatar (0,6 s), le menu se ferme. Pour enchaîner : Triangle (le conseillé suivant est en premier).
- **Rond** = retour au plateau, sur la même carte.
- **Mode Déplacer** (carte « Construit ») : même écran ; l'emplacement actuel est montré avec un contour gris en pointillés et la pastille « Ici » (non sélectionnable) ; bandeau `… [Croix] Déplacer · gratuit …`.
- **Refus du serveur** : `Funds` → secousse du prix + « Encore 12,40 € » ; `SpotTaken` → « Cette place vient d'être prise » et la liste se recalcule ; `Locked` / `Phase` → le texte de la condition. Jamais d'écran vide : chaque famille a au moins (plafond + 1) emplacements.

### 9.4 Pistes : 3 tracés proposés, puis « Modifier » — cadre d3
- **Cartes de l'onglet Pistes** : « Nouvelle piste » (conseillée si une piste est constructible), « Piste 1 · Bleue · Retracer » par piste existante, « Bientôt ».
- **Croix sur « Nouvelle piste »** : caméra plongeante sur le couloir ; départ calé sur la gare amont, arrivée sur la gare aval (L1 / R1 = autre remontée, seulement s'il y en a deux : l'aide n'apparaît que dans ce cas). Trois **rubans fantômes** : **Court · Conseillé · Long**, dans cet ordre, **Conseillé présélectionné** (au milieu : une pression ← ou → suffit pour voir les deux autres, la liste ne boucle pas).
- **Ruban choisi** : opaque, de sa vraie couleur de piste, bordé de Lanterne ; les deux autres à 60 % de transparence. Étiquette au milieu de chaque ruban (BillboardGui, taille fixe) : **nom + couleur en mot + pictogramme de difficulté** (rond vert, carré bleu, losange rouge, losange noir) + longueur + prix : « Conseillé · Bleue · 420 m · 38 € ». Jamais la couleur seule.
- **Bandeau** : `[←][→] Tracé · [Croix] Tracer · 38 € · [Carré] Modifier · [Rond] Retour`. Croix trace (3 pressions depuis le monde : Triangle, Croix, Croix, si l'onglet Pistes est déjà actif ; sinon + R1).
- **Modifier (Carré)** : le ruban choisi montre ses **virages numérotés** (pastilles rondes 48 px, 1 à 3 au départ, 5 au plus). Virage choisi : pastille Lanterne + anneau ; les flèches du stick dessinées autour. `[←][→] Virage · [Stick] Déplacer · [R1] Ajouter · [L1] Retirer · [Croix] Tracer · [Rond] Propositions`. L'étiquette (couleur, longueur, prix) se met à jour en direct. Correction automatique en une ligne (toast) : « Virage ramené dans le couloir », « Pente lissée ».
- **Trop cher** : les rubans inabordables ont le prix en Givre + « encore 2 min » ; si aucun n'est abordable, la présélection va au moins cher et la ligne d'aide rappelle « Démolir rembourse tout ».
- **Retracer** : un 4e ruban gris en pointillés « Actuel » ; les prix des 3 propositions s'affichent en différence (« +3,20 € », « −5,00 € »).

### 9.5 Plaques d'emplacement dans le monde (le geste du Réveil) — cadre d4
- **Aspect 3D** (Art, cohérent avec DEC-050 et l'Art Bible §29) : la plaque carrée de 8 × 8 studs, bois cerclé de fer, même anneau d'état en `Neon` et même lanterne que les plaques d'achat ; **au centre, le plan de Steve** (feuille bleu-gris clouée sur un petit pupitre, pictogramme de la famille au crayon) au lieu de l'icône de l'objet. Posée au milieu du bord côté façade, sur l'allée. C'est ce pupitre qui distingue d'un coup d'œil « choisir quoi construire ici » de « acheter cet objet ».
- **Panneau flottant** (BillboardGui, même gabarit que les plaques d'achat) : pictogramme de la famille, **« Construire ici »**, et le prix du moins cher : « dès 40 € ».
- **États** : disponible (anneau Sapin clair qui respire, lanterne allumée, « dès 40 € » sur fond vert) ; trop cher (anneau qui se remplit d'or vers le moins cher, « dès 60 € · encore 1 min ») ; pas de plaque si rien n'est constructible ici maintenant (famille verrouillée ou plafond atteint, CONSTRUCTION_ENCADREE §4.3).
- **Marcher dessus n'achète rien** (il y a un choix à faire) : l'invite du bas dit `[Carré] Construire ici`. **Carré** ouvre la petite fenêtre « Construire ici » : 1 à 3 cartes de la famille (le conseillé présélectionné, mêmes états que §9.2), `[Croix] Construire · [←][→] Autre · [Rond] Fermer`. **Croix construit** sur cette plaque : **2 pressions**. La plaque s'enfonce, l'objet sort de la neige.
- Après le carnet, les empreintes de la Lueur ne mènent à une plaque d'emplacement que pour une mission.

### 9.6 Décor libre — cadre d (onglet Décor)
- Cartes : la **conseillée** est le décor de la famille de beauté qui manque au lieu le plus proche (végétation, mobilier, éclairage) ; puis les petits plus du Réveil pas encore achetés, au même prix.
- **Croix** : le plateau se replie en une ligne d'aides, caméra normale. La **zone permise** est surlignée en bleu pâle au sol, les allées en pointillés blancs, les emplacements (libres ou pris) en gris. Le fantôme suit le réticule devant l'avatar par pas de 1 m.
- Fantôme possible : anneau vert + coche ; impossible : fantôme rouge + croix + **un mot** au-dessus (« Sur une allée », « Sur un emplacement », « Hors de la zone »).
- `[Croix] Poser · 3 € · [L1][R1] Tourner · [←][→] Autre décor · [Rond] Retour`. Après une pose on **reste en pose** (compteur « Posés : 3 ») ; L1 / R1 = 45°.

### 9.7 Sur l'objet, dans le monde
- **Carré devant un bâtiment** : panneau de sous-améliorations (§8), qui gagne deux lignes : **« Couleurs »** (gratuit) et **« Déplacer · gratuit »** (ouvre l'écran 2 en mode Déplacer pour cet objet ; raccourci, le chemin par le plateau reste).
- **Démolir** : Carré maintenu 1 s ; l'invite se remplit (barre Lanterne) et dit « Démolir · rembourse 60 € ». Relâcher avant la fin annule.

### 9.8 Lisibilité, sons, PC et tactile
- Lecture à 2-3 m : cartes 150 × 150, nom ≥ 20 px, prix ≥ 24 px ; numéros d'emplacement 40 px de chiffre ; étiquettes de rubans 24 px ; bandeau d'aide 22 px. Tout dans la zone sûre 64 / 36.
- Sons (clés existantes) : `UiOpen` / `UiClose` (plateau), `UiTab` (L1 / R1), `UiMove` (← →, aussi d'un emplacement à l'autre), `UiConfirm`, `Refuse`, `Place` + `BuildRise` (construction), `Remove` (démolir). Vibration `Purchase` à la construction.
- **Clavier** : B ouvre, flèches ou clic sur une carte, clic sur un contour ou son numéro, Entrée / clic = construire, Échap = retour, E sur une plaque. **Tactile** : tuile marteau, appui sur une carte, appui sur un numéro, gros bouton « Construire » en bas à droite ; « Construire ici » contextuel sur une plaque. Mêmes écrans.

### 9.9 Nombre de pressions (manette)
| Action | Pressions | Détail |
|---|---|---|
| Objet conseillé sur l'emplacement conseillé | **3** | Triangle · Croix · Croix |
| Depuis une plaque d'emplacement | **2** | Carré · Croix |
| N'importe quel objet sur n'importe quel emplacement libre | **8 au plus** | Triangle · L1/R1 ×1 · ←→ ×2 · Croix · ←→ ×2 · Croix |
| Tracer la piste conseillée | **3** (4 si l'onglet Pistes n'est pas actif) | Triangle · (R1) · Croix · Croix |
| Tracer un autre tracé proposé | **4** (5) | … · ← ou → · Croix |
| Déplacer un virage puis tracer | **≈ 7** | … · Carré · ←→ · stick · Croix |
| Déplacer un bâtiment | **4 à 6** | par le plateau : Triangle · ←→ jusqu'à la carte « Construit » · Croix · ←→ · Croix ; ou devant le bâtiment : Carré · ↓ jusqu'à « Déplacer » · Croix · ←→ · Croix |
| Poser un décor | **4**, puis **1** par décor | Triangle · L1 (Décor) · Croix · Croix |

## 10. Arbre de compétences (cadre e, forme seulement)
- **Ouverture** : croix haut (« Ma station »), onglets **L1 / R1** : Arbre · Équipe (§10 bis) · Station (le panneau de la station DANS la fenêtre, `UI/StationBoardView` : note et réputation, forfait, remontées, beauté des 3 lieux, 4 critères de service, neige, bouton « Damer la piste », prochaine chose à faire). Retour PS5 du créateur (2026-12-07) : l'ancien onglet « Tableau » refermait la fenêtre et laissait le panneau ouvert en permanence au centre-droit du HUD, par-dessus le prochain achat ; il n'apparaît plus dans le HUD qu'en construction (jauges de beauté).
- **Forme** : un **grand sapin** dessiné en fond ; tronc = « Station de Steve » ; 3 branches de bas en haut : **Accueil** (venue des skieurs), **Remontées** (débit), **Services** (location, buvette). Nœuds ronds de 64 px reliés par des traits ; acquis = or + trait doré, achetable = contour Lanterne + pastille, verrouillé = gris + cadenas. Le sommet (étoile) est un gros nœud de fin de branche.
- **Fiche à droite** : icône, nom, effet (« + [A1] % de skieurs à l'arrivée »), coût dans la monnaie de l'arbre [A1], condition.
- **Touches** : stick gauche ou croix = passer d'un nœud à l'autre, Croix = débloquer (le nœud s'allume, la lumière court le long du trait jusqu'aux nœuds suivants), Rond = fermer.
- Les nœuds, leur nombre, leur monnaie et leurs effets viennent de l'économie ; la maquette montre 3 × 4 nœuds pour la forme.

## 10 bis. Employés : embaucher et améliorer (cadre g, DEC-042)
- **Ouverture** : onglet **Équipe** de « Ma station » (croix haut, puis L1 / R1), ou Carré devant un employé. Pendant la phase des boutons, la 1re embauche est aussi un **bouton au sol** devant le guichet (« Embaucher un caissier »), un des premiers grands achats.
- **Forme** : une carte par **poste** (Guichet des forfaits, Location, Buvette), côte à côte :
  - poste occupé : portrait de l'employé, prénom, « Niv. 2 », 2 ou 3 qualités en pastilles (`UI/StepBar`, §8.1 : ronds jusqu'à 10, barre segmentée + « 3 / 12 » au-delà ; DEC-064 : Rapidité 11, Amabilité 12, Renfort 3) avec pictogramme (Rapidité = horloge, Amabilité = cœur, Équipe = 2 silhouettes « plus nombreux ») ; chaque qualité a son prix ; la ligne choisie a le contour Lanterne ;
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
| Carnet de Steve : construction libre débloquée | court thème musical (≤ 3 s) + page qui tourne | neuf `FreeBuildUnlock` |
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
6. Nom de l'arbre (« Ma station », « Savoir-faire de Steve » ?) et de sa monnaie.
Tranché : boosts **gratuits seulement**, version Robux suspendue (D11 maintenue, synthèse du 2026-12-07 §7).

## 14. Propositions au Lead Luau (plus tard, après validation)
1. Actions d'entrée : `ToggleRewards` (croix droite, R) ; `ToggleStationPanel` devient « Ma station » (onglets Arbre / Équipe / Station) ; `Interact` unique sur Carré / E avec priorité tapis de service (Encaisser) > bouton au sol > bâtiment (sous-améliorations) > vestige > dameuse. L'encaissement doit supporter des pressions rapides (anti-répétition serveur de l'ordre de 0,25 s, à fixer avec le QA).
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
| `StationMenu` + `SkillTreeView` + `CrewView` | « Ma station » : onglets Arbre · Équipe · Station (L1 / R1) ; 8 sapins (3 visibles, L2 / R2, Triangle = prochain achat, étages repliés, maîtrise, « Rendre mes ❄ » en 2 pressions) ; employés (embauche, Rapidité / Amabilité / Renfort en pastilles, futurs métiers) | e, g |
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

## 16. Construction encadrée (B6) : arbitrages d'interface et travail du Lead
Version 0.3 du 2026-12-07, après la spec validée `CONSTRUCTION_ENCADREE.md` (DEC-051). Le détail des écrans est au §9 ; maquettes d, d2, d3, d4 dans `maquettes/refonte.html`. Rappel du créateur : « tout au maximum simplifié et extrêmement intuitif » ; retour après un tycoon de parc sur PS5 (principes seulement) : pas de guidage = jeu abandonné, menu trop chargé, emplacements préfaits = bonne idée.

### 16.1 Arbitrages ui-ux (autonomie du créateur jusqu'à la version PS5 ; réversibles)
1. **Les 3 tracés de piste** s'appellent **Court · Conseillé · Long** (et non vert / bleu / rouge comme dans la note 0.2) : sur ce relief, la couleur n'est pas un choix (spec §4.4). La couleur réelle est affichée en mot + pictogramme.
2. **Construire tout de suite** à la Croix de l'écran 2, sans confirmation (déplacer gratuit, démolir remboursé).
3. **Marcher sur une plaque d'emplacement n'achète rien** (contrairement aux plaques d'achat) : il y a un objet à choisir. Carré ouvre « Construire ici ». Le pupitre au plan de Steve, au centre de la plaque, la distingue d'une plaque d'achat.
4. **Pas de flèches de bord** pour les emplacements : la caméra cadre toujours tous les emplacements libres, puis glisse vers le choisi.
5. **Ligne « Déplacer · gratuit »** ajoutée au panneau de sous-améliorations (raccourci depuis le bâtiment).
6. **Pastilles de boosts actifs du bas supprimées** (relecture du 2026-12-07, constat 3) : le minuteur reste sous la tuile du boost à droite (§3, §7).
7. Après une construction, le menu **se ferme** (retour au jeu, la station se voit vivre) ; Triangle le rouvre sur le conseillé suivant.

### 16.2 Textes à ajouter à `Strings.Refonte.Build` (≤ 30 caractères ; anglais entre parenthèses pour la future table)
| Clé | FR | EN |
|---|---|---|
| `Title` | Construire | Build |
| `TabBuild` / `TabSlopes` / `TabDecor` | Bâtir / Pistes / Décor | Build / Slopes / Decor |
| `Recommended` | Conseillé | Recommended |
| `Soon` | Bientôt : {name} | Soon: {name} |
| `Built` / `MoveFree` | Construit / Déplacer · gratuit | Built / Move · free |
| `FreeSpots` | {n} emplacements libres | {n} free spots |
| `ChooseSpot` | Choisir la place | Choose a spot |
| `SpotCount` | Place {i} / {n} | Spot {i} / {n} |
| `Build` / `Move` | Construire / Déplacer | Build / Move |
| `Here` | Ici | Here |
| `BuildHere` / `From` | Construire ici / dès {price} | Build here / from {price} |
| `BuiltToast` | {name} construit ! | {name} built! |
| `SpotTaken` | Cette place vient d'être prise | This spot was just taken |
| `NewSpots` | Nouveaux emplacements ! | New building spots! |
| `NewSlope` / `Retrace` | Nouvelle piste / Retracer | New slope / Redraw |
| `RouteShort` / `RouteBest` / `RouteLong` | Court / Conseillé / Long | Short / Recommended / Long |
| `RouteLabel` | {route} · {color} · {m} m · {price} | {route} · {color} · {m} m · {price} |
| `Current` | Actuel | Current |
| `Modify` / `Bend` / `AddBend` / `RemoveBend` | Modifier / Virage / Ajouter / Retirer | Edit / Bend / Add / Remove |
| `Draw` / `Proposals` | Tracer / Propositions | Draw / Suggestions |
| `BendClamped` / `SlopeSmoothed` | Virage ramené dans le couloir / Pente lissée | Bend moved back in / Slope smoothed |
| `RefundHint` | Démolir rembourse tout | Demolishing refunds everything |
| `Place` / `Rotate` / `OtherDecor` / `Placed` | Poser / Tourner / Autre décor / Posés : {n} | Place / Rotate / Other decor / Placed: {n} |
| `OnAlley` / `OnSpot` / `OutOfZone` | Sur une allée / Sur un emplacement / Hors de la zone | On a path / On a building spot / Outside the area |
| `Demolish` | Démolir · rembourse {price} | Demolish · refunds {price} |
| `Colors` | Couleurs | Colors |
| `DecorRefund` | Steve a rangé {n} décorations (remboursées) | Steve tidied {n} decorations (refunded) |
Les mots de difficulté (Verte, Bleue, Rouge, Noire) existent déjà dans `Strings` (pistes).

### 16.3 Ce que le Lead devra coder côté interface (après les contrats de la spec §5.1)
1. **Actions d'entrée** (`Config/InputActions`) : garder `ToggleBuild` (Triangle / B), actif seulement après le carnet (phase `FreeBuild`). Garder le contexte `Build` en le simplifiant : `Confirm` (Croix), `Cancel` (Rond), `SelectPrev` / `SelectNext` (croix ← →, + stick gauche horizontal avec répétition 0,4 s puis 0,09 s), `RotateLeft` / `RotateRight` (L1 / R1 : onglet sur le plateau, 45° en pose de décor, retirer / ajouter un virage en mode Modifier ; l'aide affichée change de mot selon l'écran), `CameraPan` (stick gauche : déplace le virage choisi en mode Modifier, le fantôme en pose de décor). Ajouter `Modify` (Carré ; clavier F, même place en AZERTY et QWERTY). `Remove` (Carré maintenu) ne sert plus qu'au démolir « sur l'objet » (§9.7) ; `Upgrade`, `ToggleAdvanced` et `Customize` sortent du flux de construction (le panneau §8 les remplace).
2. **Contrôleur neuf** (recommandé par la spec §8.5, au lieu de réécrire `BuildController`) : états `Closed → Tray → SpotPicker | RoutePicker → RouteEdit | DecorPlace` ; gel du personnage et de la caméra hors `DecorPlace` ; `Refonte.WindowChanged(true)` pendant le plateau (coupe les actions de la croix du HUD).
3. **Vue du plateau** (`src/client/UI/BuildTray`, à reprendre de `BuildCatalog` en plus simple) : 3 onglets, 4 cartes, ordre et états du §9.2, carte unique « Bientôt », ligne d'effets, aides de touches (`RefonteKit.KeyBadge`, images de manette automatiques).
4. **Choix de l'emplacement** : liste des emplacements libres d'une famille depuis `Config/ValleyTemplate.Emplacements` et l'état de la station (aucun appel serveur), tri par distance au guichet, contours Lueur (4 `Part` `Neon` fines, locales au client, à la taille max), pastilles numérotées (`BillboardGui` à taille fixe, mises à l'échelle comme le constat 12 de la relecture), objet fantôme (modèle de `Config/Buildings` en `ForceField` ou transparence 0,5, teinte Glacier), glissement de caméra (`TweenService`, coupé si « réduire les mouvements »), bandeau du bas ; envoi `BuildAtSpot(kind, spotId)` ou `BuildMove(id, spotId)` seulement.
5. **Pistes** : 3 variantes de `SlopeRules.AutoRoute` (court, conseillé, long) calculées au client ; rubans fantômes (segments `Part` `Neon` ou `Beam`, transparence 0,6 hors sélection) ; étiquettes ; mode Modifier (pastilles de virage, déplacement au stick aimanté au couloir, ajout / retrait, recalcul couleur / longueur / prix à 10 Hz au plus) ; ruban « Actuel » et prix en différence ; envoi `SlopePlace(points)`.
6. **Plaques d'emplacement** : extension de `PadGuide` (genre `Spot`) avec les états de `PadRules`, le panneau « Construire ici · dès 40 € », l'invite `[Carré] Construire ici` (priorité : tapis de service > plaque d'achat > plaque d'emplacement > bâtiment) ; **pas d'achat en marchant** ; petite fenêtre « Construire ici » (1 à 3 cartes) ; le modèle de plaque vient de l'Art (`MET_Pad_Work` + pupitre, à commander).
7. **Décor** : pose existante gardée (réticule, pas 1 m), rotation 45° (L1 / R1), surlignage de la zone permise, allées en pointillés et emplacements en gris (décals ou `Part` plates locales), refus en un mot, mode pose qui reste ouvert, ← → = décor suivant ; envoi `BuildPlace` pour les décors seulement.
8. **Panneau de sous-améliorations** (`UpgradePanel`) : lignes « Couleurs » et « Déplacer · gratuit » ; démolir par Carré maintenu 1 s avec la barre de l'invite.
9. **HUD** : tuile « Construire » (marteau, glyphe Triangle) en bas à droite au-dessus de la zone de l'invite, pastille « Nouveau » jusqu'à la 1re ouverture ; ligne « prochain achat » qui reprend la mission de construction ; empreintes vers la plaque n° 1 pour la 1re mission.
10. **Textes** du §16.2 dans `Strings.Refonte.Build` (zone ui-ux : je les écris dès que le Lead a fini B4 dans `Strings`, pour éviter un conflit d'écriture).
11. **Tests** (QA) : critères 2 à 5, 10, 11 et 15 de la spec §7 à la manette PS5 ; capture de chaque écran à 110 % sur une télé 16:9.
