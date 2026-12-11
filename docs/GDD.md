# GDD court — Mountain Empire Tycoon (prototype D3)

**Version 1.6 · 2026-12-07** · alignée sur DEC-043 à DEC-051 (construction encadrée, cinématique v2.1, plaques carrées) et sur DEC-056 à DEC-060 (paliers visuels, PNJ réalistes, grand chalet avancé, grands bâtiments par étapes) ; voir §0 et le journal §12.

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-11 (DEC-161 : liste hors périmètre de la sortie, §12) · Statut : **v1.10**, après la **v1.9** (critère 16 : ventes Robux de DEC-135, bonus dans les coffres), après la **v1.8** (§13 : courbe B après relecture QA ; lien vers les achats satisfaisants, DEC-095), après la **v1.7** (§13 : points de référence de la courbe B, DEC-093 étape 2, valeurs non branchées), après la **v1.6 proposée** (alignement documentaire sur DEC-056 à DEC-060 ; aucune valeur économique du GDD changée, les prix du grand chalet et des paliers visuels sont dans leurs specs), après la **v1.5** (alignement sur la refonte), sur une base **v1.4 proposée** (v1.1 : économie D11 validée par le propriétaire, DEC-014 ; v1.2 : longueurs réelles de la greybox, valeurs provisoires du jalon 5 validées, règle E4-03 ; v1.3 : mécaniques de la phase 3, §10, validées (DEC-027) ; **v1.4 : héritage de Steve, §11** (vieille buvette, dégagement, trouvailles des missions, rythme des chapitres, DEC-028 à DEC-031) et 4 écarts de la tranche A tranchés (§10.3, §10.6) ; journal des changements §12), à valider par le Studio Director
Cadre : `docs/Decisions.md` (D1 à D8, DEC-006, DEC-009 à DEC-016, dont **D11** : l'argent vient des clients ; DEC-040 à DEC-051 pour la refonte, §0) prime sur ce document. L'ancien modèle « station héritée à remettre en état » (`design/PHASE1_SPEC.md`, `ECONOMY_DESIGN.md`, en pause) est remplacé par celui-ci.
Simulation : `py -I tools/validation/economy_d3_sim.py` (exécutée le 2026-12-06 après la séparation des longueurs piste / téléski, tous les contrôles passent). Le script est désormais un **miroir exact du serveur** (`VisitorRules`) : il rejoue les 3 mesures Studio du jalon 5 au centime près (85,00 € / 275,00 € / 291,50 €, réputation 42,50 / 61,33 / 67,62).

## 0. Après la refonte (v1.5) : ce qui prime sur ce document
La refonte des 10 premières minutes (DEC-040 à DEC-051) a changé le parcours du joueur. Ce GDD garde les règles du moteur (visiteurs, satisfaction, réputation, beauté, neige, remboursement E4-03), mais **sur les points suivants, le document cité l'emporte** :

| Sujet | Document qui fait foi | Sections du GDD concernées |
|---|---|---|
| Les 12 premières minutes (« Réveil ») : 43 plaques d'achat, guichet tenu par le joueur, Léa, ordre et prix des plaques, XP et arbre | `design/ARBRE_COMPETENCES_XP.md` §3 (validé, DEC-046) et `src/shared/Config/EconomyProgression.luau` ; étude `design/ETUDE_TYCOONS_ROBLOX.md` §4.3 (DEC-043 à DEC-047) | §4 (session type) et §5-§6 (prix des éléments) : gardés comme **référence du modèle D3**, plus comme parcours du joueur |
| Où l'on construit : emplacements, lignes de remontée, tracés de piste, décor | `design/CONSTRUCTION_ENCADREE.md` (spec B6 retenue, DEC-048, DEC-051) | §2, §5, §7, §10.4, §11.1 **réécrits ou annotés en v1.5** |
| Écrans et touches de la construction | `ui/REFONTE_UI.md` v0.3 §9 et §16 | §7 |
| Cinématique d'ouverture (8 s) et carnet de Steve (K1 à K4) | `narrative/CINEMATIQUE_OUVERTURE_V2.md` v2.1 (DEC-043, DEC-049) ; contenu du plan K3 fixé par DEC-051 | §5 (construction encadrée), §11 |
| Ordre de grandeur des gains | DEC-043 : rythme rapide et constant (≈ 4 500 € de skieurs en 25 min dans la courbe de la refonte) ; « quelques centaines d'euros par session » est remplacé | §6 (résultats de simulation du modèle D3) |
| Garage et dameuse | ARBRE §3.3 : garage 50 € puis dameuse 50 €, achetés par plaques pendant le Réveil | §10.2 (120 € garage compris, à 2 étoiles : modèle v1.3) |
| Vieille buvette | ARBRE §3.3 : restaurée en 3 plaques (crêpes 25 €, comptoir 35 €, poêle niv. 2 45 €) ; **pas de café neuf** (DEC-051) | §10.3, §11.1, §11.2 |
| Paliers visuels (3 versions par objet, achetées sur une plaque devant l'objet) | `design/PALIERS_VISUELS.md` v1.2 (DEC-056 ; **PNJ réalistes dès le départ, sans plaque**, DEC-058) | §5 (apparence des éléments) |
| Améliorations de la dameuse (vitesse, largeur damée, confort de conduite : 11 pastilles au garage) | `design/DAMEUSE_AMELIORABLE.md` v0.1 (**proposée**, Plan Ultra U2, 2026-12-09 ; points à valider par le créateur au §11) | §10.2 (dameuse) |
| Les 10 premières minutes recalibrées (DEC-108) : ordre de la voie Work, Léa vers 2:30, plaques 1-2 « Offert », seulement des plaques qui apprennent une base avant la grande réparation (décor, buvette, caisse, garage, dameuse après), grande réparation du téléski en 3 plaques (6:38-8:20), patience et cadeau du jour 1 à la fin de l'accueil, clients de l'ouverture, cadence du joueur au guichet | `design/ACCUEIL_10_MIN.md` v1.2 (**validée, DEC-110** ; valeurs posées dans la Config le 2026-12-09, contrôlées par `economy_onboarding_sim.py` et `economy_progression_check.py` ; règles du §3.5 à coder par le Lead) | §4 (session type), ARBRE §3.3 (ordre des plaques) |
| Cadeau du jour : 1re semaine unique (jour 2 « exceptionnel »), cycle des semaines suivantes sans vitesse invisible, jalons au 14e et au 30e cadeau ouvert (DEC-110) | `design/CALENDRIER_CADEAUX.md` v0.3 (jours 1 et 2 **décidés** : DEC-119 puis décision du 2026-12-10 soir, §11 : jour 1 = Fête ×2 de 5 min, coffre de glace Épique+ au 2e cadeau, clé au 3e ; valeurs dans la Config de la branche de l'économie, à brancher par le Lead ; jours 3 à 7 : propositions ; simulé par `tools/validation/economy_daily_gifts_sim.py`) | ARBRE §3.1 (calendrier sur 7 jours) |
| Grand chalet du sommet (11 étapes, ~6 h pour le joueur central) | `design/GRAND_CHALET.md` v1.1, **validée** (DEC-057, DEC-059) | §3 (« chalets (D9) » hors prototype : le grand chalet est avancé avant l'alpha), §5 (familles) |
| Vieux télésiège de Steve | DEC-049 (sections 1 et 2 au chapitre 2, section 3 au chapitre 3) ; DEC-051 (vestige à x ≈ −125, une seule ligne jusqu'à l'alpha) ; étude §4.4 (3 sections 200 / 400 / 600 €) | §11.1, §11.4 |

## 1. Vision
Le joueur hérite d'une vallée enneigée au pied d'un grand massif, où dorment les vestiges de la station de son grand-père Steve (D13, DEC-028 : gare, vieux télésiège, vieille buvette, panneaux ; §11), et y rebâtit sa station de ski, piste après piste.
Il achète sur les plaques de Steve, encaisse ses premiers skieurs au guichet, puis choisit où bâtir parmi les emplacements prévus par Steve (v1.5, DEC-042, DEC-048) ; il trace ses pistes, regarde ses skieurs vivre, corrige ce qui coince et voit sa station grandir. Hiver permanent, monnaie affichée en euros (€, sans valeur réelle).
**Pilier dominant (D4) : construction + gestion.** Activités directes, exploration et multijoueur viennent en soutien.

## 2. Monde
- **Serveur partagé de 4 à 6 joueurs (D1)** : une vallée constructible par joueur, autour d'un massif commun (décor, exploration plus tard).
- **Rien n'exige un autre joueur** : la station se joue seul de bout en bout, même seul sur le serveur. Bouton « Jouer seul » (serveur privé) en alpha.
- **Terrain fixe, fait main (D2)** : chaque vallée a un couloir de piste, deux couloirs de remontée (à droite le téléski de Steve, x ≈ 45 m ; à gauche le 2e couloir, x de −150 à −100 m, où se trouve le vestige du vieux télésiège de Steve, x ≈ −125 m, DEC-051) et un front de neige au bas (x de −150 à 150 m, z de −112 à −3 m), délimités en jeu.
- **Construction encadrée (v1.5, DEC-048)** : sur le front de neige, les bâtiments se construisent sur des **emplacements prédéfinis** (2 à 4 par famille), les skieurs circulent sur des **allées** réservées, et le petit décor se pose librement ailleurs. Les 6 vallées ont le même gabarit et les mêmes emplacements (DEC-011) ; la variété vient des choix de chaque joueur (§5).
- **Sauvegarde** : seuls les objets du joueur (tracé de piste, gares, bâtiments, décorations) et ses valeurs sont sauvegardés, jamais le terrain.

## 3. Périmètre du prototype (D3)
**Dedans** : 1 piste tracée par le joueur dans le couloir autorisé ; 1 téléski (2 gares, pylônes automatiques) ; 1 location ; 1 café ; 3 décorations ; ~15 visiteurs visibles ; réputation simple ; construction de base (placer, pivoter, démolir) ; objectifs guidés (une ligne) ; sauvegarde ; manette PS5 d'abord.
**Hors prototype** (backlog, rien de supprimé) : hôtel, employés, météo et cycle jour/nuit (beau temps de jour fixe), chalets (D9), boutique Robux, coffres, visites entre vallées et collaborateur (D8), « Jouer seul » (alpha), gains hors ligne (taux 0 jusqu'à l'alpha, DEC-011 et DEC-013), autres bonus D11 (Guide des Neiges, courses, cadeaux, retour, saisons, bonnes surprises, multiplicateurs), ski et luge du joueur, 2e piste, télésiège et autres remontées, réglage des prix, Mountain Pulse complet, habitués nommés, annuler/rétablir (remplacé par la démolition remboursée), aide de la commune (supprimée : D11 interdit tout revenu continu sans clients), routes, couleurs libres, toits et murs réglables, spécialisations, événements, tutoriel narratif.
**Ajouté en phase 3 (§10)** : dameuse et usure des pistes (DEC-013, audit idée 6), notes de beauté et de service (idée 3), palette alpine de 3 couleurs (idée 10 ; la rotation fine est retirée en v1.5, §10.4).
**Refonte (DEC-040 à DEC-051, v1.5)** : la « construction de base (placer, pivoter, démolir) » du D3 devient : **plaques d'achat au sol** jusqu'au carnet de Steve (≈ 12:41), puis **construction encadrée** (emplacements au choix, 3 tracés de piste proposés, décor libre hors emplacements et allées ; déplacer gratuit, démolir remboursé). Plus de placement ni de rotation libres pour les bâtiments.

## 4. Boucles
**Boucle courte (1 à 3 min)** : un problème se voit dans la vallée (visiteurs qui repartent, file au téléski, bulle « j'ai froid ») → le joueur agit (construit, améliore, décore, retrace) → l'effet est immédiat (pièces, sourires, file qui fond, €/min qui monte) → l'objectif suivant s'affiche avec son prix et le temps estimé.

**Sensation de jeu (DEC-020)** : chaque action doit faire plaisir. Chaque pose, achat, amélioration, prime et palier donne un retour **visuel + sonore + vibration manette** (HapticService, réglable et désactivable dans les Paramètres). Il y a **toujours une prochaine chose à faire**, visible à l'écran : objectif suivant, problème lisible dans la vallée, prix et temps estimé. Les sons sont courts et agréables, originaux ou tirés de la bibliothèque gratuite de Roblox (aucun fournisseur payant, import par le propriétaire). Collisions et gravité ne doivent jamais gêner : visiteurs sans physique, objets ancrés, collision de l'avatar testée à chaque porte.

> **v1.5 : référence du modèle D3, plus le parcours du joueur.** Depuis la refonte (DEC-040 à DEC-047), les 12 premières minutes sont celles de l'étude v4 (§4.3) et d'ARBRE §3.3 : 1er achat à 0:10, station ouverte à 0:14, Léa embauchée vers 5:09, carnet de Steve vers 12:41, un achat toutes les 20 à 40 s. **DEC-108 / DEC-110 (2026-12-09, validé ; valeurs dans la Config)** : Léa vers 2:30, 7 plaques à 3:00, grande réparation du téléski vers 6:38-8:20, fin de l'accueil vers 8:45 (cadeau du jour 1, décor), carnet inchangé : `design/ACCUEIL_10_MIN.md`. Le tableau ci-dessous reste la référence du moteur de visiteurs (`VisitorRules`, mesures Studio du jalon 5).

**Session type des 10 premières minutes** (temps issus de la simulation, parcours conseillé, **greybox de référence vérifiée en jeu** : piste ≈ 315,8 m bleue = 71,60 €, téléski ≈ 290 m ; montée 73 s, descente 40 s, bonus de piste +7) :

| Temps | Ce qui se passe | Action du joueur | Satisfaction |
|---|---|---|---|
| 0:00–0:10 | Arrivée dans sa vallée (vestiges de Steve, §11), solde 180,00 € | Lit l'objectif « Trace ta piste » | Panorama du massif |
| 0:10–0:50 | Tracé point par point, prix affiché en direct | Pose 3 à 10 points, valide | **10–60 s** : fanions posés, piste peinte, couleur annoncée ; **1er achat à 0:50** (71,60 €) + prime 5 € |
| 0:50–1:30 | Placement des 2 gares | Place le téléski (100 €) | **Ouverture à 1:30** (cloche, perches qui tournent) + prime 10 € ; solde 23,40 € |
| 1:30–4:36 | Premiers skieurs : +5 € à la gare ; 1 sur 2 repart avec la bulle « Pas de skis à louer ! » ; ~10 €/min | Observe, lit l'objectif « construis la location (45 €) » | Pièces à chaque forfait ; problème lisible |
| 4:36 | Location construite + prime 15 € | Place la location | Plus personne ne repart : revenu ×2 (10 → 18–26 €/min) |
| 4:36–8:24 | Bulles « J'ai froid, un chocolat ? », solde qui monte | Épargne pour le café (100 €) | Visiteurs qui sourient à la location |
| 8:24 | Café construit + prime 30 € : **les 4 éléments sont financés** | Place le café, puis 2 sapins et un banc (8:29–8:39) | Chocolats servis ; **1re bulle « Super piste ! » à 8:46** (60 + piste 7 + 3 décorations = 70) |
| 8:00–9:49 | La réputation monte (43 → 50), une file de 2 se forme au téléski | Regarde la file, voit l'objectif suivant | Nouveau problème lisible |
| 9:49 | **Palier 1 étoile** + décoration offerte + prime 40 € | Place le cadeau | Palier ; objectif « Fais fondre la file : améliore le téléski (150 €) » ; 1re bulle « Trop d'attente… » à 10:40 ; amélioration à 11:18 (+ prime 40 €) |

Solde en fin de minute : 113,40 ; 23,40 ; 33,40 ; 43,40 ; 31,40 ; 52,40 ; 70,40 ; 96,40 ; 45,40 ; 115,40 €. Gagné en 10 min : **163 € auprès des clients + 100 € de primes** (primes 38 %).
Au-delà (simulation, 40 min) : téléski niv. 2 à 11:18, café niv. 2 à 13:15, 2 étoiles à 13:36, location niv. 2 à 14:56, 3 étoiles à 17:14, 50 chocolats à 20:29, 100 skieurs à 23:46. Tout le contenu du prototype est acheté vers 15 min ; ensuite le joueur décore et vise les étoiles (limite assumée du périmètre D3).

**Écart avec la v1.1 (modèle « téléski = piste = 250 m »)**, même plan d'achats, valeurs inchangées :

| Repère | v1.1 (250 / 250 m) | v1.2 (316 / 290 m) | Écart |
|---|---|---|---|
| Prix de la piste ; solde à l'ouverture | 65,00 € ; 30,00 € | 71,60 € ; 23,40 € | +6,60 € |
| Location (fin de la phase « sans location ») | 3:28 | 4:36 | +1:08 |
| 4 éléments financés | 7:16 | 8:24 | +1:08 (cible 7–10 min tenue) |
| Palier 1 étoile | 8:56 | 9:49 | +0:53 (reste dans les 10 min) |
| 1re bulle « Trop d'attente… » | 8:07 | 10:40 | +2:33 |
| Amélioration du téléski | 10:13 | 11:18 | +1:05 |
| Gagné en 10 min (clients + primes) | 189 + 100 € | 163 + 100 € | −26 € |
| Clients cumulés à 25 min | 859,50 € | 826,50 € | −4 % |

Cause : la piste plus longue coûte 6,60 € de plus (le joueur attend la location 1 min de plus, à ~10 €/min) ; la montée plus longue retarde le premier forfait et la remise en file. **Aucune valeur n'est changée** : tous les contrôles passent, la session reste dans ses cibles. Levier connu si le playtest juge la phase « sans location » trop longue (3 min 06 s) : location à 40 € → location 4:02, 4 éléments 7:51, amélioration 10:43 (simulé, non retenu).

**Le téléski niv. 1 est le « problème lisible » voulu** (question du jalon 5). Capacité : une perche toutes les 9 s = 6,7 montées/min, soit **3,3 skieurs/min** pour 2 descentes ; arrivées : 3,6/min à réputation 40, 4,0 à 50, 4,6 à 65, 5,2 à 80. Sans location, la moitié des arrivées repart (1,8/min) : pas de file. Avec la location, les arrivées dépassent la capacité : la file grandit (2 dès 8 min) puis l'attente coûte de la satisfaction. Le niv. 2 (5 s : 6 skieurs/min) absorbe toutes les réputations du prototype (file ≤ 1 ensuite). Joueur qui **n'améliore jamais** (simulé 40 min) : 1 étoile à 9:49 et 2 étoiles à 12:55 quand même, puis la file monte à 25 (affichée en priorité), la réputation redescend de 72 à 54 et se stabilise : c'est une autorégulation lisible, jamais un blocage, et l'objectif affiché dit quoi faire.

## 5. Règles des éléments
**Règles communes** : le serveur valide tout et lit les prix dans la Config ; le client n'envoie que des intentions. **v1.5 : pour un bâtiment, l'intention est un genre et un identifiant d'emplacement (`BuildAtSpot`), jamais une position, une rotation ni un prix** ; zone, chevauchement et sol sont garantis une fois pour toutes par le gabarit (contrôle `economy_construction_spots_check.py`). Seuls le décor (position + cran de 45°) et la piste (points) envoient des coordonnées, revalidées par le serveur (zone, allées, fonds, couloir). Pas de temps de construction (pose immédiate + animation de 2 à 3 s). **Démolir rembourse 100 % du prix payé** (améliorations comprises) ; un objet offert (palier de réputation) rembourse 0 €. **Déplacer un bâtiment vers un autre emplacement libre de sa famille est gratuit** (0 €, aucune XP ; niveau, prix payé et couleurs gardés). Modèle D3 : location, café et décorations se débloquent **à l'ouverture** ; refonte : l'ordre des plaques du Réveil décide (ARBRE §3.3).

**Construction encadrée (v1.5 ; DEC-048, DEC-050, DEC-051 ; détail et critères : `design/CONSTRUCTION_ENCADREE.md`, écrans : `ui/REFONTE_UI.md` §9)**
- **Réveil (0:00 à ≈ 12:41) : plaques d'achat seulement.** Aucun menu, aucun contour, aucune plaque d'emplacement. Chaque objet acheté se pose à sa **place par défaut** : piste de Steve (tracé conseillé), téléski (ligne de Steve), location sur `Rental_A`, buvette (vestige restauré sur place), garage sur `Groomer_A`, décors du Réveil à leurs places du gabarit.
- **Plaques (DEC-050)** : dalle **carrée** en bois cerclé de fer (6 × 6 studs pour le petit commerce et le décor, 8 × 8 pour les chantiers), anneau d'état et lanterne ; **lueur verte = disponible** (toujours avec un pictogramme et un mot, jamais la couleur seule) ; trop cher : l'anneau se remplit d'or. **Aucun texte « ALPIKA » dans le jeu** : la station est celle du joueur (héritage de Steve) ; seul l'emblème de la montagne reste sur les tenues, l'arche, l'hélicoptère et le podium. La **plaque d'emplacement** est la même dalle 8 × 8 avec, au centre, le plan de Steve sur un petit pupitre : marcher dessus n'achète rien, Carré ouvre « Construire ici ».
- **Carnet de Steve** (plaque gratuite `Notebook`, ≈ 12:41) : débloque le menu **Construire** (Triangle ; onglets Bâtir · Pistes · Décor) et le **choix des emplacements** (et non plus la construction libre). Sa cinématique (plan K3) montre les emplacements **achetables à ce moment** : petits commerces (4 emplacements), piste de luge des enfants (2), location (3, à déplacer) ; **ni restaurant d'altitude, ni 2e remontée, ni « café neuf »** (DEC-051). Contours visibles 60 s.
- **Bâtiments et chalets : 2 à 4 emplacements numérotés par famille**, toujours au moins (plafond + 1), orientation fixée par l'emplacement. Au carnet : location (3), garage (3), petits commerces (4 emplacements pour 3 objets : point photo, casiers à skis, stand de vin chaud), luge des enfants (2) ; alpha : école (2), hôtel (2), bar d'altitude (3), cabane dans les arbres (3) ; **avant l'alpha, après la réparation du télésiège de Steve** (DEC-057, DEC-059) : grand chalet du sommet (2, `Summit_A` et `Summit_B`, révélés seulement à la découverte du site secret ; aucun prérequis ; détail : `design/GRAND_CHALET.md`). Un emplacement coûte 0 € et **ne rapporte jamais plus qu'un autre** (choix esthétique) : 432 stations possibles dès le carnet, 15 552 avec l'alpha.
- **Grands bâtiments construits par étapes (DEC-060, principe ; chiffrage à venir avec chaque spec)** : un grand bâtiment ne sort pas de la neige en une fois. Il se construit en **2 ou 3 étapes**, chacune achetée sur **sa propre plaque**, posée à l'endroit du chantier. Entre deux étapes, le chantier reste visible (échafaudages, tas de matériaux, comme la planche 75), et la plaque de l'étape suivante apparaît sur place. Chaque étape a son propre effet d'achat (son, pièces, vibration). Proposition par défaut, à confirmer dans chaque spec : le bâtiment ne rapporte qu'une fois sa dernière étape posée. Concernés : restaurant d'altitude, hôtel, école de ski, bâtiments du village. Le **grand chalet du sommet** suit ce modèle avec plus d'étapes (11), car c'est l'objectif long du jeu (`design/GRAND_CHALET.md`). Les **petits bâtiments actuels** gardent leur sortie de neige en une fois. Principe directeur du créateur : **le côté satisfaisant du jeu est l'objectif principal**.
- **Petits endroits (spec §5.5, 2026-12-07 ; valeurs de l'étude §4.4 inchangées)** : luge des enfants 80 € (1,00 €, 30 % des clients), point photo 60 € (2,00 €, 20 %), casiers à skis 40 € (0,50 €, 50 %), stand de vin chaud 300 € (4,00 €, 25 %). Ils se **construisent** (plus de pastille « Opens » : pas de double achat) ; chaque client encaissé au guichet y achète selon la part (règle déterministe, ×2 pendant la Fête), +3 points par pastille « Améliorations communes » (une seule progression pour la station). Rentables en 6 à 13 min à 24 clients/min ; démolir rembourse le prix payé (`RefundCeilings`). Source : `Config/EconomyProgression.SmallSpots`.
- **Places fixes (jamais déplaçables)** : guichet et 2e comptoir, panneau d'accueil, **vieille buvette de Steve (seul café : pas de café neuf, DEC-051)**, téléski de Steve, télésiège de Steve, gare historique, refuge de Steve.
- **Remontées : lignes prédéfinies, une seule par remontée jusqu'à l'alpha (DEC-051)** : téléski de Steve `EmileTBar` (≈ x 45 m, posé par la plaque `OpenTBar`) et télésiège de Steve `EmileChair` (≈ x −125 m, gares recommandées (−125 ; 10) et (−125 ; 330), 2e couloir ; réparé sur place, sections 1 et 2 au chapitre 2, section 3 au chapitre 3, DEC-049). Le **choix entre 2 ou 3 lignes** arrive avec la première remontée neuve (après l'alpha). Le joueur ne pose plus de téléski librement (`LiftPlace` réservée au débogage).
- **Pistes : tracé libre par points de contrôle, en quelques appuis.** Départ calé sur la gare amont, arrivée sur la gare aval ; le jeu propose **3 tracés : Court · Conseillé · Long** (Conseillé présélectionné), chacun avec sa vraie couleur (en mot + pictogramme), sa longueur et son prix. « Modifier » déplace 1 à 5 virages au stick (7 points au plus, sous `Slope.MaxPoints` = 10). Jamais d'impasse : un virage hors du couloir est ramené dedans, un tronçon qui remonte est lissé. Retracer = démolir + tracer en une fois, prix affiché en différence.
- **Décor : libre** sur le front de neige, **hors des emplacements (+ 1 m) et des allées des skieurs** (6 m de large) ; pas de 1 m, crans de 45°.
- **Migration** des profils existants (`_DEV` seulement) : bâtiment posé librement rattaché à l'emplacement compatible le plus proche, décor sur un emplacement ou une allée remboursé ; pistes et remontées inchangées (spec §5.3).

**Changement de prix et remboursement (règle E4-03, validée le 2026-12-06)** : le remboursement d'un objet déjà posé est **le prix réellement payé, enregistré à l'achat** (`paid`), quelle que soit l'évolution de la Config. **Une baisse de prix ne réduit jamais un remboursement dû ; une hausse ne l'augmente pas.** La borne anti-corruption de `paid` (QA E3-04) ne suit donc jamais le prix actuel : elle est un **plafond historique par genre** qui ne peut que monter (`Economy.RefundCeilings`, §6), et la borne appliquée vaut `max(plafond historique, prix complet actuel)`. Au-delà, `paid` est ramené à la borne (anomalie `paidClamped`, cas d'une sauvegarde corrompue seulement). Conséquence assumée : après une baisse de prix, un joueur qui démolit puis reconstruit gagne une fois la différence (c'est son propre argent) ; la prime d'objectif n'est jamais repayée.

**Monnaie (D11)** : euros et centimes, affichés « 148,00 € ». **Proposition : stocker le solde en centimes entiers** (aujourd'hui des euros entiers) : le chocolat viennois à 2,50 € et la piste à 0,10 €/m en ont besoin dès le prototype, et la migration ne coûte presque rien tant que la persistance réelle n'est pas en service. Toutes les valeurs ci-dessous sont des montants exacts en centimes.

**D'où vient l'argent (D11)** : uniquement des clients (forfait, location, chocolat chaud) et des primes d'objectif ponctuelles. **Aucun revenu continu sans clients** (l'aide de la commune est supprimée) ; station fermée = 0 € ; gains hors ligne = 0 jusqu'à l'alpha.

Coûts du tableau : **modèle D3, inchangés** (DEC-014). Pendant le Réveil, les prix sont ceux des plaques (ARBRE §3.3 : piste de Steve 71,60 €, téléski 100 €, location 8 €, buvette en 3 plaques, garage 50 € + dameuse 50 €) ; colonne « Règle » mise à jour en v1.5.

| Élément | Coût | Règle | Effet |
|---|---|---|---|
| Piste | 40 € + 0,10 €/m (longueur arrondie au mètre supérieur) : 55 à 80 € | Choisie parmi 3 tracés proposés (Court · Conseillé · Long) ou modifiée au stick (v1.5). Règle serveur inchangée : 3 à 10 points dans le couloir, 150 à 400 m, chaque segment descend ; départ à ≤ 30 m de la gare amont, arrivée à ≤ 30 m de la gare aval. Retracer = démolir + retracer en une fois | Couleur affichée selon la pente moyenne (verte < 15 %, bleue 15–25 %, rouge 25–40 %, noire > 40 %), sans effet en prototype ; bonus de satisfaction selon la longueur |
| Téléski | 100 € ; niv. 2 : 150 € | **Ligne de Steve fixe, une seule jusqu'à l'alpha** (`EmileTBar`, v1.5). Règle serveur inchangée : ligne droite dans le couloir de remontée, 150 à 350 m, pylônes tous les ~40 m | Vitesse 4 m/s ; une perche toutes les 9 s (niv. 1) ou 5 s (niv. 2). Forfait débutant 5,00 € payé au 1er passage à la gare aval |
| Location | 45 € ; niv. 2 : 120 € | Emplacement `Rental_A`, `_B` ou `_C` (A par défaut au Réveil ; déplaçable gratuitement après le carnet) | Service 10 s (6 s au niv. 2) ; 3,00 € par location ; niv. 2 : +5 de satisfaction |
| Café | 100 € ; niv. 2 : 100 € | **Vieille buvette de Steve, place fixe** ; pas de café neuf ailleurs (DEC-051, v1.5) | Service 8 s (5 s au niv. 2) ; chocolat chaud 2,00 € (chocolat viennois 2,50 € au niv. 2) |
| Décorations | Sapin 3 €, banc 5 €, lampadaire 8 € | Front de neige hors des emplacements (+ 1 m) et des allées des skieurs ; pas de 1 m, crans de 45° (v1.5 ; au lieu de « partout, pivot de 15° ») | +1 de satisfaction chacune, plafond +10 (**remplacé en phase 3** par la note de beauté par lieu, même plafond +10 : §10.3) |

**Station ouverte** quand la piste est valide et reliée au téléski. Fermée = aucun visiteur.

**Cycle visiteur** : arrivée à pied (20 s) → location si besoin (1 visiteur sur 2 arrive sans matériel ; sans location, il repart aussitôt avec une bulle) → forfait à la gare aval → file → montée → descente (2 descentes) → café (s'il existe et si la file y est < 6) → départ (15 s).
- **Arrivées** : (2 + 0,04 × réputation) visiteurs/min, seulement station ouverte.
- **Affichage** : 40 visiteurs simulés au plus par vallée, **15 PNJ visibles au plus**, choisis en priorité dans la file du téléski, puis location et café, puis piste. Le client n'affiche que les PNJ de la vallée où il se trouve.
- **Satisfaction** (0–100), calculée au départ : 60 + bonus piste (0 à +10, de 150 m à 400 m) + décorations (+1 chacune, max +10) + café (+10, +15 au niv. 2 ; −5 si pas de café ou file trop longue) + location niv. 2 (+5) − attente au téléski (−1 par 3 s au-delà de 30 s cumulées, max −40). Visiteur reparti faute de location : 30.
- **Réputation** (0–100, départ 40, sauvegardée) : à chaque départ, réputation += (satisfaction − réputation) × 0,05. Paliers 50 / 65 / 80 : une étoile + une décoration offerte. **Un palier récompense, il ne bloque jamais rien.**
- **Étoiles jamais perdues (validé)** : une étoile est le meilleur palier atteint ; la réputation, elle, peut redescendre et s'affiche en direct à côté (« ★★☆ · Réputation 54 »). Retomber sous un palier ne retire ni étoile, ni cadeau, ni prime, et le repasser ne redonne rien.
- **Cadeau de palier (validé)** : **1 décoration offerte par étoile**, la prochaine décoration posée, au choix du joueur (sapin, banc ou lampadaire), marquée « offerte » (remboursement 0 €) ; les cadeaux en attente ne périment jamais. Valeur symbolique (3 à 8 €, moins d'une minute de revenu) mais visible dans la vallée ; aucun gain d'argent possible (rembourse 0 €).
- **Bulles lisibles en jeu** (pas seulement dans un menu) : « Pas de skis à louer ! », « J'ai froid, un chocolat ? », « Trop d'attente… », « Super piste ! ».
- **Seuil de « Super piste ! » = 70 (validé)** : la bulle s'affiche pendant la dernière descente si la satisfaction prévue (sans le café) atteint 70. Elle est **méritée** : 60 + piste de référence (+7) = 67, il faut donc au moins 3 décorations, une piste plus longue, ou la location niv. 2 ; elle disparaît quand l'attente au téléski coûte des points. Simulation : 0 % des descentes avant 5 min, 1re bulle à 8:46 (juste après les 3 décorations), 100 % après 10 min station améliorée, 0 % de 15 à 25 min si le téléski n'est jamais amélioré. Écartés : 65 (bulle dès 5:12 sans rien faire), 75 (pas de bulle avant 13:39, hors des 10 premières minutes).
- **Figurants affichés** (décision D3 du propriétaire : ~15 visibles) : **15 au plus sur tous les appareils** ; **10 seulement sur tactile en qualité graphique basse** (réglage 1 à 3), mesure de performance mobile à faire par le QA. La file du téléski reste prioritaire : même avec 10 figurants, une file se voit toujours.

**Objectifs guidés et primes (D11, audit idée 5)** : une seule ligne affichée, le premier objectif non réussi de la liste. Chaque objectif est validé **dès que sa condition est remplie, dans n'importe quel ordre** (même s'il n'est pas affiché), verse sa prime une seule fois par sauvegarde (démolir puis reconstruire ne repaie pas) et s'annonce en jeu (son, pièces, texte « +15,00 € »).

| # | Texte affiché | Condition | Prime | Atteint (parcours conseillé) | Prime en minutes de revenu clients |
|---|---|---|---|---|---|
| 1 | Trace ta piste | piste valide posée | 5 € | 0:50 | — (avant le 1er client) |
| 2 | Installe le téléski et ouvre ta station | station ouverte | 10 € | 1:30 | ≈ 1 min du revenu qui suit |
| 3 | Plus personne ne repart : construis la location | location posée | 15 € | 3:28 | 2,0 |
| 4 | Réchauffe tes skieurs : construis le café | café posé | 30 € | 7:16 | 1,2 |
| 5 | Atteins 1 étoile de réputation | réputation ≥ 50 | 40 € | 8:56 | 1,2 |
| 6 | Fais fondre la file : améliore le téléski | téléski niv. 2 | 40 € | 10:13 | 1,2 |
| 7 | Sers 50 chocolats chauds | 50 chocolats servis depuis la création | 50 € | 19:05 | 1,1 |
| 8 | Atteins 2 étoiles de réputation | réputation ≥ 65 | 60 € | 12:46 | 1,7 |
| 9 | Atteins 3 étoiles de réputation | réputation ≥ 80 | 80 € | 17:17 | 1,8 |
| 10 | Accueille 100 skieurs | 100 arrivées depuis la création | 90 € | 23:34 | 2,0 |

- **Taille** : 1 à 2 min de revenu clients pendant le tutoriel (objectifs toutes les 1 à 4 min), 2 min ensuite. Une prime de « quelques minutes » à chaque objectif rapproché ferait des primes la majorité des revenus : compromis retenu pour que D11 reste vraie (primes = **35 % des revenus à 10 min, 33 % à 25 min, 21 % à 40 min**). En alpha, quand les objectifs seront espacés de 5 min ou plus, les primes pourront monter à 2–3 min.
- **Anti-exploitation** : aucun objectif ne récompense un achat bon marché et répétable. Un objectif « 5 puis 10 décorations » a été testé puis retiré : « 10 sapins dès l'ouverture » (30 €) décrochait la prime de 50 € et battait le parcours conseillé en vitesse et en revenus (6:09 et 912 € de clients à 25 min, contre 7:16 et 860 €). Remplacé par « Sers 50 chocolats chauds », limité par le flux de clients ; la ruée sur les décorations n'est plus dominante (10:30, 763 €) et reste sous contrôle dans la simulation.

**Aucun blocage sans aide continue (démonstration, vérifiée en simulation)** :
1. Le solde de départ (180 €) couvre exactement la piste la plus longue + le téléski (80 + 100 €) : on peut toujours ouvrir.
2. Acheter ne détruit pas de valeur (remboursement 100 %) et les objets offerts remboursent 0 € : la **valeur nette** (solde + remboursements possibles) ne baisse jamais et reste ≥ 180 €. Un joueur qui a tout dépensé puis démolit sa piste peut toujours rouvrir, en retraçant plus court ou en démolissant une décoration (scénario « retraçage 150 → 400 m à sec » : rouvre en 40 s).
3. Une fois ouverte, la station rapporte toujours, même sans rien acheter (passif : 10 €/min) ; une décoration (3 €) est abordable en moins d'une minute.
4. Les primes 1 et 2 tombent avant le premier client (15 €).
Si la nouvelle piste coûte plus que le solde, le serveur la refuse et l'interface affiche la piste la plus longue possible et rappelle que démolir rembourse.

**Sauvegarde** : solde (centimes), tracé de piste (points), gares du téléski, bâtiments (v1.5 : **identifiant d'emplacement `spot`** pour les genres à emplacement, position et orientation recalculées depuis le gabarit à chaque chargement ; niveau, prix payé, couleurs), décorations (position, cran de 45°) (avec un indicateur « offerte »), réputation, étoiles, objectifs réussis (ensemble d'identifiants, qui remplace l'« étape » unique), statistiques (dont skieurs accueillis). Les visiteurs ne sont pas sauvegardés (la vallée se repeuple à l'arrivée).

## 6. Valeurs chiffrées (proposition pour `src/shared/Config/Economy`, à reporter par le Lead Luau)
Montants en euros, à stocker en centimes entiers (ex. 5,00 € = 500).

| Clé proposée | Valeur | Clé proposée | Valeur |
|---|---|---|---|
| `StartingBalance` | 180 € | `Visitors.ArrivalBasePerMinute` / `ArrivalPerReputation` | 2 / 0,04 |
| `Slope.BaseCost` / `CostPerMeter` | 40 € / 0,10 € | `Visitors.MaxSimulated` / `MaxVisible` | 40 / 15 |
| `Slope.MinLength` / `MaxLength` | 150 m / 400 m | `Visitors.Descents` / `NoGearShare` | 2 / 0,5 |
| `Lift.Cost` / `Lift.Level2Cost` | 100 € / 150 € | `Visitors.WalkInSeconds` / `WalkOutSeconds` / `SkiSpeed` | 20 s / 15 s / 8 m/s |
| `Lift.SpeedMps` / `IntervalSeconds` | 4 / 9 s puis 5 s | `Prices.LiftPass` / `Rental` / `Cafe` (niv. 1 / 2) | 5,00 € / 3,00 € / 2,00 € puis 2,50 € |
| `Lift.MinLength` / `MaxLength` | 150 m / 350 m | `Satisfaction.Base` / `LostVisitor` / `MaxDecor` | 60 / 30 / +10 |
| `Rental.Cost` / `Level2Cost` / service | 45 € / 120 € / 10 s puis 6 s | `Satisfaction.CafeServed` / `NoCafe` / `Level2Bonus` | +10 / −5 / +5 |
| `Cafe.Cost` / `Level2Cost` / service | 100 € / 100 € / 8 s puis 5 s | `Satisfaction.WaitFreeSeconds` / `WaitStepSeconds` / `WaitMalusMax` | 30 s / 3 s / 40 |
| `Decor` (sapin / banc / lampadaire) | 3 / 5 / 8 € | `Reputation.Start` / `Smoothing` / `Stars` | 40 / 0,05 / 50, 65, 80 |
| `Objectives` (10 entrées, ordre = affichage) | primes 5, 10, 15, 30, 40, 40, 50, 60, 80, 90 € (§5) | `Cafe.QueueSkip` / `DemolishRefund` / `OfflineIncome.Rate` | 6 / 100 % (objet offert : 0) / **0** jusqu'à l'alpha |

Supprimé : `CommuneIncomePerMinute` (D11). Distances en mètres (conversion en studs par le Lead Luau). L'ancien `Economy.luau` de phase 1 (guichet, buvette, parking…) ne fait plus référence.

**Valeurs provisoires du jalon 5 : statut (revue Game & Economy du 2026-12-06)**

| Valeur (fichier, clé) | Valeur | Statut | Justification |
|---|---|---|---|
| Portée de construction (`Config/Limits.MaxBuildReach`) | 300 studs, à plat, pose seulement | **Validée (prototype)** | Depuis le front de neige (300 × 104), tout le front de neige et le bas de la piste et du téléski sont à portée : la boucle des 10 min se joue sans marcher. Ce n'est pas une barrière de sécurité (QA E3-06). À revoir au premier test manette si la caméra de construction s'éloigne du personnage. |
| Dénivelé minimal du téléski (`Config/World.LiftMinRise`) | 4 studs | **Validée (garde-fou technique)** | Refuse seulement un téléski plat ou inversé. Sur la greybox (versant ≈ 17 %), un téléski de 150 m monte toujours bien plus : la valeur ne contraint jamais un joueur normal. La vraie règle de jeu reste « chaque segment de piste descend ». |
| Échelle (`Config/World.StudsPerMeter`) | 1 m = 1 stud | **Validée pour l'économie**, visuel à confirmer par l'Art | Les longueurs de jeu (150–400 m) tiennent dans le versant de 400 m et toute l'économie est en mètres : changer l'échelle ne change aucun chiffre si la greybox est agrandie du même facteur. Point d'attention visuel : les figurants skient à 8 studs/s, moitié de la marche d'un avatar (16 studs/s). Simulé : `SkiSpeed` 16 m/s ne change presque rien (4 éléments 8:23 au lieu de 8:24, +0,8 % de revenu à 25 min) ; **ne pas le changer avant le playtest**, car cela invaliderait les mesures Studio du jalon 5. |
| Bulle « Super piste ! » (`Config/Economy.Visitors.HappyBubbleSatisfaction`) | 70 | **Validée** | Voir §5 (simulation 65 / 70 / 75). |
| Cadeau de palier (`Config/Economy.Reputation.GiftsPerStar`) | 1 | **Validée** | Voir §5. |
| Étoiles jamais perdues (code `VisitorRules.StarsFor`) | — | **Validée** | Voir §5 ; « un palier récompense, il ne bloque jamais rien ». |
| Figurants affichés (code client) | 15 partout ; 10 seulement sur tactile en qualité graphique basse (réglage 1 à 3) | **Validée (décision D3 du propriétaire : ~15 visibles)** | La file du téléski reste prioritaire, donc visible même à 10 ; mesure de performance mobile à faire par le QA. |

**Nouvelle clé proposée (règle E4-03, §5)** : `Config/Economy.RefundCeilings` (centimes), plafond historique du prix payé par genre, **valeurs qui ne peuvent que monter** (un test unitaire fige ces nombres et échoue si l'un baisse ; un `assert` au chargement vérifie que chaque plafond ≥ prix complet actuel) :

| Genre | Plafond | Calcul (prix les plus hauts jamais publiés) |
|---|---|---|
| `Slope` | 8 000 (80,00 €) | 40 € + 0,10 €/m × 400 m |
| `Lift` | 25 000 (250,00 €) | 100 € + niv. 2 150 € |
| `Rental` | 16 500 (165,00 €) | 45 € + 120 € |
| `Cafe` | 20 000 (200,00 €) | 100 € + 100 € |
| `Tree` / `Bench` / `Lamp` | 300 / 500 / 800 | 3 / 5 / 8 € |

**Avant / après le recalage D11 (même simulation, parcours conseillé, piste 250 m)** :

| Mesure | Avant (v1.0) | Après (v1.1, D11) |
|---|---|---|
| Solde de départ ; aide continue | 1 000 € ; 10 €/min | 180 € ; **aucune** |
| Forfait / location / boisson | 25 / 15 / 8 € | 5,00 / 3,00 / 2,00 € |
| Piste / téléski / location / café | 275–400 / 500 / 300 / 450 € | 55–80 / 100 / 45 / 100 € |
| Premier achat ; ouverture | 0:50 ; 1:30 | 0:50 ; 1:30 |
| 4 éléments financés | 7:50 | **7:16** |
| Attente max entre deux achats structurants | 3 min 48 s | 3 min 48 s |
| Revenu à 10 min | ~165 €/min | 32 €/min de clients |
| Gagné en 10 min / 25 min | — | 289 € / 1 280 € (dont primes 35 % / 33 %) |

**Résultats de la simulation (2026-12-06, v1.2 : piste 315,8 m, téléski 290 m)**, modèle déterministe au pas de 1 s, miroir exact de `VisitorRules`, temps d'action du joueur inclus (tracé 40 s, téléski 40 s, bâtiment 15 s) :
- Revenu clients : 0 avant l'ouverture, ~10 €/min sans location, 18–26 €/min avec, 30 €/min à 10 min (café), 41–54 €/min de 15 à 40 min. Une session rapporte **quelques centaines d'euros** (263 € en 10 min dont 100 € de primes ; 1 246,50 € en 25 min), conforme à l'ordre de grandeur « station abandonnée » de D11 (**v1.5 : ordre de grandeur remplacé par DEC-043**, rythme rapide et constant, ≈ 4 500 € de skieurs en 25 min dans la courbe de la refonte ; ce résultat reste celui du modèle D3). Primes : 38 % des revenus à 10 min, 34 % à 25 min, 21 % à 40 min (seuil de contrôle 40 % : marge réduite, à surveiller si une prime est ajoutée).
- Variantes (4 éléments financés, téléski 290 m) : piste 150 m 6:08 ; piste 400 m 8:58 ; café avant location 11:51 ; joueur qui achète 8 décorations d'abord 13:07 ; 10 sapins d'abord 11:28 ; retraçage 150 → 400 m après avoir tout dépensé 11:15 (rouvre en 40 s) ; joueur passif : les clients rapportent encore 10 €/min. Solde jamais négatif, valeur nette jamais sous 180 €, au plus 29 s sans achat abordable : **aucun blocage**.
- Compromis D11 : sans aide continue, la phase « sans location » est la plus lente (3 min 06 s au parcours conseillé). Le joueur qui ignore la location attend 9 min entre téléski et café, le dépensier finit à 13:07 (seuil 14 min). Les deux ont toujours un achat possible et voient la bulle « Pas de skis à louer ! ».
- Déséquilibre connu, non corrigé : une piste courte est moins chère et rapporte un peu plus (+1,6 % de revenu clients sur 40 min pour 150 m contre 400 m, téléski fixe à 290 m ; +4 % dans l'ancien modèle). À traiter en alpha (clients attirés par la couleur ou la longueur de piste) ; sans effet sur le rythme du prototype.
- Pic de 24 visiteurs simulés pour 15 affichés (26 sans amélioration du téléski) : la sélection des PNJ visibles est nécessaire dès le prototype.

## 7. Entrées (D6 : PS5 d'abord, Input Action System)
Toutes les actions passent par l'Input Action System, avec un équivalent manette, clavier-souris et tactile. **v1.5 : table alignée sur la construction encadrée** (`design/CONSTRUCTION_ENCADREE.md` §4, `ui/REFONTE_UI.md` v0.3 §9) ; l'UI/UX fait foi en cas d'écart. Règle d'or : une chose à choisir par écran, 2 écrans au plus, le conseillé toujours présélectionné, aucune grille, aucune rotation de bâtiment, aucune confirmation (rien n'est définitif).

| Action | PS5 | Détail |
|---|---|---|
| Se déplacer / caméra | Stick gauche / stick droit | — |
| Acheter sur une plaque d'achat (Réveil) | Marcher dessus, ou **Carré** face à la plaque | Au-delà de 50 € : rester 0,5 s dessus ; Carré est immédiat |
| Encaisser au guichet | **Carré** sur le tapis de service | Une pression = un client servi (DEC-042) |
| Ouvrir / fermer « Construire » (après le carnet) | **Triangle** (ferme aussi avec Rond) | S'ouvre sur l'onglet et la carte conseillés |
| Changer d'onglet (Bâtir · Pistes · Décor) | L1 / R1 | Boucle |
| Choisir une carte, un emplacement, un tracé, un virage | Croix ← → | Emplacements numérotés par distance au guichet, n° 1 présélectionné |
| Valider : construire, déplacer, tracer, poser | **Croix** | Construit tout de suite |
| Retour | Rond | — |
| Construire depuis une plaque d'emplacement | **Carré** (« Construire ici ») puis Croix | 2 pressions |
| Pistes : modifier les virages | Carré (Modifier) ; stick gauche = déplacer ; R1 = ajouter ; L1 = retirer | Rond = revenir aux 3 propositions |
| Décor : tourner | L1 / R1 | Crans de 45° ; Croix pose et on reste en pose |
| Améliorer, Couleurs, Déplacer (gratuit) | **Carré** devant le bâtiment | Panneau de sous-améliorations |
| Démolir | **Carré maintenu 1 s** sur l'objet | Le remboursement s'affiche pendant le maintien ; relâcher annule |
| Caméra de construction | Automatique | Vue plongeante (55°) à l'écran de choix d'emplacement ; plus de touche dédiée |
| Conduire la dameuse | R2 = avancer ; Rond = quitter | §10.2 |

**Pressions (manette)** : objet conseillé sur l'emplacement conseillé **3** (Triangle · Croix · Croix) ; depuis une plaque d'emplacement **2** ; n'importe quel objet sur n'importe quel emplacement libre **8 au plus** ; tracer la piste conseillée **3** (4 si l'onglet Pistes n'est pas actif) ; déplacer un virage puis tracer **≈ 7** ; déplacer un bâtiment **4 à 6** ; poser un décor **4**, puis **1** par décor.
**Clavier** : B ouvre, clic sur une carte ou un numéro d'emplacement, Entrée / clic = construire, Échap = retour, E sur une plaque. **Tactile** : tuile marteau, appui sur une carte ou un numéro, gros bouton « Construire » ; « Construire ici » contextuel sur une plaque.
Retirés en v1.5 : pivoter un bâtiment (L1 / R1, 15°), « retirer le dernier point de piste » (Carré), « terminer le tracé » (Triangle maintenu), caméra de construction au pavé tactile, zoom L2 / R2.

## 8. Critères d'acceptation du prototype
> **v1.5** : les critères 1, 3 et 14 décrivent le parcours du modèle D3. Pour le parcours de la refonte, voir l'étude §4.8 et ARBRE §5 ; pour la construction, `design/CONSTRUCTION_ENCADREE.md` §7 (15 critères) et les critères 20 à 22 ci-dessous. Les règles du moteur (critères 4 à 12, 16 à 19) restent valables.

1. Un nouveau joueur arrive dans sa vallée avec 180,00 €, l'objectif « Trace ta piste » visible ; location, café et décorations sont grisés jusqu'à l'ouverture.
2. Une piste hors couloir, < 150 m, > 400 m ou avec un segment qui remonte est refusée ; une piste valide débite exactement 40 € + 0,10 € par mètre (longueur arrondie au mètre supérieur).
3. La station s'ouvre dès que piste et téléski sont reliés ; le premier visiteur apparaît en moins de 30 s.
4. Sur 1 min chronométrée, le téléski fait partir 6 à 7 perches au niv. 1 et 12 au niv. 2 (±1).
5. Forfait (5,00 €), location (3,00 €) et chocolat chaud (2,00 €, 2,50 € au niv. 2) sont crédités au bon moment ; sans location, 1 visiteur sur 2 repart avec la bulle « Pas de skis à louer ! ».
6. **Aucun revenu sans clients** : station fermée pendant 2 min chronométrées, le solde ne bouge pas ; après une déconnexion de 10 min, le solde est identique (gains hors ligne = 0).
7. Chaque objectif du §5 verse exactement sa prime, une seule fois, au moment où sa condition est remplie, même s'il n'est pas l'objectif affiché ; démolir puis reconstruire la location ne repaie pas la prime ; après reconnexion, un objectif réussi reste réussi.
8. 15 PNJ visibles au plus par vallée sur tous les appareils, 10 au plus sur tactile en qualité graphique basse (réglage 1 à 3) ; quand une file existe au téléski, elle est visible.
9. La réputation est visible ; à 50, le joueur reçoit une étoile, une décoration offerte (la prochaine posée, au choix) et la prime de 40 € ; si la réputation redescend sous 50, l'étoile reste et rien n'est repayé en repassant 50.
10. Démolir rembourse 100 % du prix payé (améliorations comprises) ; une décoration offerte rembourse 0 € ; le solde n'est jamais négatif. **E4-03** : après une baisse d'un prix dans la Config, un objet posé avant la baisse rembourse toujours son ancien prix payé (test : poser à 100 €, baisser à 80 €, recharger, démolir → +100,00 €, aucune anomalie `paidClamped`).
11. **Anti-blocage** : un testeur ouvre avec une piste de 150 m, dépense tout son solde en décorations, démolit sa piste et peut rouvrir (piste plus courte, ou après démolition de décorations), sans aucune aide.
12. Le solde s'affiche en euros et centimes (« 148,00 € ») ; tous les débits et crédits sont exacts au centime.
13. Après déconnexion et reconnexion : solde, points de piste (à 0,1 m près), gares, bâtiments (emplacement, niveau ; position et orientation à 0,1 stud de celles de l'emplacement), décorations (position, cran de 45°), réputation et objectifs réussis sont identiques.
14. En suivant les objectifs, un testeur achète la piste en moins de 1 min et possède piste + téléski + location + café en 10 min au plus (cible : 8 min 24 s avec la piste et le téléski de référence ; 7 min 16 s dans l'ancien modèle 250 / 250 m).
15. Les 10 premières minutes se jouent entièrement à la manette PS5, sans clavier ni souris, et entièrement seul sur le serveur.
16. Une requête forgée (prix, position hors zone, élément inconnu, niveau déjà possédé, prime réclamée par le client) est refusée sans modifier le solde. **Ventes Robux (v1.9, DEC-101, DEC-107, DEC-118, DEC-134, DEC-135)** : seuls existent le pack Pionnier (une fois, 7 jours réels), le VIP, le pass Argent ×2 et les coffres du Sommet, de l'Aurore et la clé de glace ; aucun produit n'est créé sans l'accord écrit du créateur ; aucun prix en Robux n'est écrit dans le code (`GetProductInfo`) ; aucun boost ×3, ×4 ou ×5 n'est vendu (gagnés seulement) ; aucun nouveau multiplicateur permanent n'est vendu (budget plein) ; un coffre payé en Robux a exactement les mêmes chances, la même garantie et la même ouverture que le même coffre gagné ; ses issues et leurs chances (total 100 %), bonus compris, sont affichées avant l'achat ; le 6e coffre Robux du jour, ou la 3e clé de glace, est refusé avant la fenêtre de Roblox ; un joueur restreint (PolicyService, ou PolicyService en échec) ne voit aucun achat de coffre. Le jeu n'est plus « cosmétique seulement » : les coffres, payés comme gagnés, contiennent aussi des bonus (DEC-135 point 5), dont le contenu est proposé dans `docs/design/BONUS_COFFRES.md` et validé par le créateur avant d'être codé.
17. Sans amélioration du téléski, une file d'au moins 5 skieurs se forme au plus tard 15 min après l'ouverture de la location, visible avec la bulle « Trop d'attente… » ; après l'amélioration, la file retombe à 1 au plus en 2 min.
18. La bulle « Super piste ! » n'apparaît jamais avec la piste de référence (≈ 316 m) sans décoration, sans attente et location niv. 1 ; elle apparaît dès la 3e décoration posée (attente au téléski ≤ 30 s).
19. **Sensation de jeu (DEC-020)** : chaque pose, achat, amélioration, prime et palier déclenche à la fois un effet visuel, un son court et une vibration de la manette PS5 (vibration désactivable dans les Paramètres, sans effet sur le jeu une fois coupée) ; à tout instant des 10 premières minutes, un objectif ou une action suivante est affiché à l'écran ; sur une session de 10 min, aucun avatar bloqué dans un objet ni aucun objet qui tombe ou traverse le terrain.
20. **Construction encadrée (v1.5)** : aucune requête de bâtiment ne contient de position, de rotation ni de prix ; une requête `BuildAtSpot` forgée (emplacement inconnu, d'une autre famille, déjà pris, avant le carnet) est refusée sans débit ; déplacer un bâtiment débite 0,00 € ; le menu Construire n'existe pas avant le carnet de Steve.
21. **Remontées (v1.5)** : jusqu'à l'alpha, le joueur ne choisit ni ne déplace la ligne d'aucune remontée (une requête `LiftPlace` venant d'un client hors débogage est refusée) ; le téléski est sur la ligne `EmileTBar` et le télésiège de Steve, une fois réparé, sur la ligne `EmileChair` (x ≈ −125 m), acceptée par `LiftRules`.
22. **Plaques (v1.5, DEC-050)** : toutes les plaques d'achat et d'emplacement sont carrées (6 × 6 ou 8 × 8 studs) ; l'état « disponible » se lit par la lueur verte **et** un pictogramme ou un mot ; le texte « ALPIKA » n'apparaît nulle part dans le jeu.

## 9. Questions ouvertes pour le propriétaire
Tranchées et retirées : vallées identiques et gains hors ligne coupés (DEC-011, DEC-013), d'où vient l'argent (D11, DEC-012), dameuse (DEC-013).
Tranchée depuis : prix de construction symboliques (DEC-014).
v1.2 : aucune question ouverte (les valeurs provisoires du jalon 5 et la règle E4-03 sont des choix d'équilibrage du ressort de Game & Economy).
**v1.3 : 3 points de la phase 3 à faire valider par le propriétaire (§10.9)**, car ils modifient l'économie validée (DEC-014) ou une règle de D11. Validés (DEC-027).
**v1.5 : aucune question nouvelle pour le propriétaire** (alignement sur des décisions déjà prises, DEC-043 à DEC-051). Écarts restants entre documents : liste au §12 (v1.5).
**v1.4 : 1 point pour le propriétaire (§11.7)** : au chapitre 1, les trouvailles d'argent restent presque nulles (0 à 5 €) parce que la marge D11 du début est déjà prise par les primes d'objectif ; les rendre sensibles demande de baisser une prime existante (non recommandé).

## 10. Phase 3 : dameuse, beauté et service, construction plus fine (v1.3, proposée)
Cadre : DEC-013 (dameuse décidée), DEC-018 (jamais bloquant, peu de pressions), DEC-020 (satisfaction à chaque action), D11 (argent des clients, primes minoritaires), audit idées 3, 6 et 10. Valeurs de jeu en **mètres** (échelle du monde 2,5 studs/m, DEC-024 : conversion par le Lead). Simulation : `py -I tools/validation/economy_phase3_sim.py` (exécutée le 2026-12-06, **tous les contrôles passent**) ; elle réutilise le modèle du prototype (`economy_d3_sim.py`, miroir du serveur, inchangé, qui passe toujours).

### 10.1 Ce que la phase 3 change pour le joueur
- **De 0 à 10 min : rien ne change** (4 éléments à 8:24, 1 étoile à 9:50 au lieu de 9:49, 1re bulle « Super piste ! » à 8:46). Seule différence visible : la jauge de beauté du café monte quand on décore autour.
- **De 10 à 25 min** : le joueur répartit ses décorations entre 3 lieux, personnalise ses bâtiments (gratuit), achète la dameuse à 2 étoiles et dame sa piste (~1 min au volant).
- **De 25 à 40 min** : entretien (redamer toutes les ~12 min) et dernier objectif (200 skieurs). La station plafonne : limite assumée du périmètre D3 (une seule remontée).

### 10.2 Dameuse
Piliers : activités directes (conduite) + gestion (entretien). Objectif joueur : rendre sa piste « de velours » pour faire monter la note et la réputation.
- **Déblocage** : à **2 étoiles** (13:38 au parcours conseillé). Avant : grisée dans le menu Construire avec « Débloquée à 2 étoiles ». Après tout le contenu du prototype, elle remplit le creux de 15 à 25 min.
- **v1.5 (refonte)** : déblocage et prix remplacés par les plaques du Réveil (ARBRE §3.3, DEC-046) : garage de Steve 50 € (plaque n° 27, sur `Groomer_A`, porte vers les pistes) puis dameuse remise en route 50 € (n° 30), sans condition d'étoiles ; après le carnet, le garage se déplace gratuitement sur `Groomer_A`, `_B` ou `_C`. Les règles de neige, d'usure et de conduite ci-dessous ne changent pas. Les lignes « Déblocage » (ci-dessus) et « Achat » (ci-dessous) décrivent le modèle v1.3.
- **Achat** : **120 €, garage compris** (le garage se pose comme un bâtiment dans la zone constructible ; 1 par vallée). Démolir le garage rembourse 100 % du prix payé et retire la dameuse (règle commune §5). **Aucun coût par passage** en phase 3 (le carburant et le salaire d'un dameur sont des dépenses de l'alpha).
- **Neige** : la piste est découpée en **tronçons de 20 m** ; chacun a une qualité de 0 à 100. **Nouvelle piste ou piste retracée = 0** (neige naturelle). Chaque descente d'un skieur use chaque tronçon de **0,5**. **Station fermée = aucune usure** (aucun skieur). Plancher 0.
- **Effet** : terme de satisfaction **Neige = arrondi(qualité moyenne × 5 / 100), de 0 à +5**. C'est un **bonus qui s'use, jamais un malus** : une piste jamais damée donne exactement l'économie de la v1.2.
- **États affichés** (ruban de piste, panneau de la station) : ≥ 60 « Damée » (stries de velours), 20 à 59 « Marquée », < 20 « Tracée » (traces de ski). Visuel seulement.
- **Ce que fait le joueur** : action « Damer la piste » depuis le garage ou le panneau de la station (une pression) → fondu → il est dans la cabine au bas de la piste. Il **maintient l'accélérateur** (R2 ; Z/↑ au clavier ; bouton « Avancer » sur tactile) : la dameuse **monte le long du tracé** (sur rails, sans physique) à **6 m/s** ; relâcher = arrêt ; le stick gauche décale la dameuse dans la largeur (visuel). Chaque tronçon traversé passe à 100. Rond = quitter à tout moment (fondu vers le garage, le travail fait reste).
- **Durée** : 10 s (monter, sortir du garage) + longueur / 6 m/s : **63 s pour la piste de référence (316 m)**, 35 s pour 150 m, 77 s pour 400 m.
- **Rythme simulé** (redamer sous 40 de qualité) : 2 passages en 40 min, **toutes les ~12 min**, 9 % du temps de jeu après l'achat. Usure testée : 0,25 (1 passage, trop rare), 1,0 (toutes les 6 min, corvée) ; **0,5 retenu**.
- **Retour (DEC-020)** : bruit du moteur, vibration douce tant qu'on avance (réglable), stries qui se dessinent derrière la dameuse, compteur « Piste damée 45 % » ; à 100 % : « Piste damée ! » + son + « +5 Neige » sur la note. Le 1er passage complet réussit l'objectif « Dame ta piste » (prime 50 €).
- **S'il ne dame jamais** : neige « Tracée », note d'entretien à 0 (problème lisible, jamais bloquant). Simulé sur 50 min : **tous les autres objectifs sont réussis**, 3 étoiles à 16:56 comme avec la dameuse, **revenus clients à 98,8 %** du parcours conseillé.
- **Ce que la dameuse rapporte vraiment** : +2,7 de réputation à 40 min (97,2 contre 94,5), note globale 97 contre 95, la prime de 50 €, mais **seulement +1,2 % de revenus clients** (le téléski niv. 2, 6 skieurs/min, plafonne le flux du prototype). Sa valeur en argent viendra en alpha (visiteurs légendaires « piste bien damée », critère « pistes » du Guide des Neiges, autres remontées). Assumé : en phase 3 c'est un outil de note et une activité, pas une source d'argent.
- **Actif et gestionnaire** : en alpha, un employé « dameur » pourra damer seul (moins bien, par exemple jusqu'à 70) ; le joueur garde le bonus de l'action directe (100). Hors phase 3.
- **Cas limites** : le joueur quitte le serveur pendant un passage → la dameuse rentre, les tronçons damés restent ; retracer la piste remet la neige à 0 (aucun gain possible) ; skieurs PNJ sans physique (la dameuse les traverse ou ils s'écartent visuellement, au choix du Lead) ; personne d'autre ne conduit la dameuse d'un joueur (D1, D8 plus tard) ; aucun avatar bloqué dans la cabine (avatar assis et ancré, test QA DEC-020).

### 10.3 Note de beauté et note de service
Piliers : construction + gestion (D4). Objectif joueur : « décorer devient utile, pas seulement joli » (idée 3).
- **3 lieux** : **Pied des pistes** (gare aval du téléski), **Location** (centre de son emplacement), **Café** (la vieille buvette de Steve restaurée, §11 ; v1.5 : pas de café neuf, DEC-051). Un lieu pas encore construit vaut 0.
- **Chaque décoration compte pour le lieu le plus proche à moins de 30 m** (une seule fois) ; plus loin, elle est seulement jolie (0 point, ce que l'aperçu de pose doit dire). Distance mesurée depuis le **centre du bâtiment** pour la location et le café ; **v1.4 : pour le pied des pistes, depuis le point de la zone des bâtiments le plus proche de la gare aval** (la gare aval est toujours dans le couloir de remontée, hors de la zone des bâtiments : mesurée depuis la gare elle-même, plus aucune case décorable ne restait à moins de 30 m dès que la gare aval dépassait z ≈ 25 m ; simulé : avec ce point, au moins 1 372 m² décorables quelle que soit la gare aval, z de 0 à 282 m, `economy_vestiges_sim.py`).
- **Beauté d'un lieu (0-100)** = points des décorations (sapin 16, banc 22, lampadaire 30) + **8 par famille différente** présente (végétation, mobilier, éclairage) + **10 si le bâtiment du lieu est personnalisé** (palette, §10.4), **plafond 100**.
- **Beauté de la station (0-100)** = moyenne des 3 lieux. Exemples : sapin + banc + lampadaire au café → café 92, station 31 ; tout au café, rien ailleurs → station 33 au plus (il faut décorer les 3 lieux) ; beauté 100 = environ 3 à 4 décorations variées + la couleur dans chaque lieu (~50 €).
- **Effet sur les visiteurs** :
  - **satisfaction** : terme Beauté = arrondi(beauté de la station / 10), **de 0 à +10**. Il **remplace** « +1 par décoration, plafond +10 » (même plafond) ;
  - **dépense** : au café, une part des clients prend **une 2e tasse au même prix** = 40 % × beauté du café / 100 (au plus **40 %**, compteur déterministe, pas de tirage) ; ils restent **10 s de plus en terrasse** (temps passé, visible) ; les 2es tasses comptent dans « chocolats servis » ;
  - **retour** : par la réputation, qui fixe déjà le flux d'arrivées (rien de nouveau à coder).
- **Note de service (0-100, lecture seule)** = moyenne de 4 critères : **Attente** (100 − 2,5 × malus de l'**attente moyenne** des 20 derniers clients servis ; v1.4 : on prend le malus de la moyenne des attentes, comme le code et la simulation, et non la moyenne des malus ; simulé avec une file : les deux lectures diffèrent de 3 points au plus, écart négligeable), **Accueil** (100 avec location, 50 sans), **Restauration** (0 sans café, 70 niv. 1, 100 niv. 2), **Entretien** (qualité moyenne de la neige). Le critère **Prix** est prévu mais masqué tant que le réglage des prix est hors périmètre. Elle **n'a aucun effet propre** (les mêmes termes sont déjà dans la satisfaction : pas de double compte).
- **Note globale de la station (0-100)** = satisfaction prévue d'un visiteur moyen = 60 + piste + neige + beauté + café (+10, +15 au niv. 2, −5 sans) + 2,5 si location niv. 2 − malus de l'attente moyenne (même lecture que le critère Attente), bornée 0-100. **La réputation tend vers cette note** : affichage proposé « Note 82 · Réputation 50 ↗ ». Sans revenu propre (D11).
- **Retour (DEC-020)** : à la pose, l'aperçu affiche « +22 Beauté (Café) » ou « Hors des lieux : 0 » ; à la validation, la jauge du lieu monte avec un son ; à 100, étincelle « Lieu magnifique ! ». Le panneau de la station montre 3 jauges + la note de service et ses 4 critères, avec le plus faible en évidence (« Le pied des pistes est tout nu »).
- **Fonctions pures à écrire** (testables) : `PlaceBeauty(decorations, place)`, `StationBeauty`, `BeautyTerm`, `SnowTerm`, `SecondCupShare`, `ServiceNote`, `GlobalNote`.

### 10.4 Construction plus fine (sous-ensemble de l'idée 10 ; v1.5 : réduite par la construction encadrée, DEC-048, DEC-051)
Tout est **gratuit** (aucun passe payant, audit). La variété de la station vient maintenant surtout du **choix des emplacements** (432 configurations dès le carnet, 15 552 avec l'alpha, toutes harmonieuses, §5) et des couleurs.
- **Rotation : retirée pour les bâtiments (v1.5).** Un bâtiment prend l'orientation de son emplacement (façade vers la place, la route ou les pistes) ; aucune rotation fine ni continue. **Décor : crans de 45° (L1 / R1)**, pas de 1 m. La rotation de la v1.3 (crans de 15° + rotation continue à 90°/s au-delà de 0,4 s, enregistrée au degré) est **abandonnée** : `Config/Customization` (`HoldDelaySeconds`, rotation fine) et le champ `fineRot` deviennent inutiles (retrait par le Lead ; la migration retire `fineRot`, spec §5.3).
- **Palette alpine : 3 emplacements de couleur par objet** (inchangée ; accès v1.5 : ligne « Couleurs » du panneau de sous-améliorations, Carré devant le bâtiment) (principal, secondaire, accent), chacun choisi parmi **8 couleurs** de la palette du kit (Art Bible §20) : bois sombre #6B4528, bois clair #8A5A34, rouge signal #C8282E, crème #EDE3CF, enduit #ECE6DA, ardoise #3B3F46, vert sapin #1F3B2D, bleu glacier #2F6FD6 ; valeur 0 = couleur d'origine. Pour location, café, gares du téléski, garage, dameuse, banc, lampadaire (pas les sapins). Liste exacte des pièces recolorables : Art + Lead.
- **Lien avec la beauté** : « touche personnelle » = **+10 de beauté au lieu** dont le bâtiment a au moins une couleur changée (une fois par lieu ; gare aval pour le pied des pistes). Les couleurs des décorations n'ont aucun effet (pas d'optimisation de couleur imposée au joueur).
- **Reste pour l'alpha** : couleurs libres (mode avancé), toits et murs réglables (pas de chalets modulaires avant ; les chalets se posent eux aussi sur des emplacements), multi-sélection du décor. **Retirés (v1.5, DEC-048)** : grille fine, rotation libre ou fine des bâtiments, placement libre des bâtiments et des remontées.

### 10.5 Objectifs (13) et sessions types
Les 10 objectifs du prototype gardent leurs primes (DEC-014). Ajouts, dans l'ordre d'affichage :

| # | Texte affiché | Condition | Récompense | Atteint (conseillé) |
|---|---|---|---|---|
| 1-6 | (inchangés : piste, ouverture, location, café, 1 étoile, téléski niv. 2) | — | 5 / 10 / 15 / 30 / 40 / 40 € | 0:50 / 1:30 / 4:36 / 8:24 / 9:50 / 10:56 |
| 7 | Sers 50 chocolats chauds | 50 tasses | 50 € | 17:30 |
| 8 | Atteins 2 étoiles de réputation | réputation ≥ 65 | 60 € | 13:38 |
| 9 | **Dame ta piste : achète la dameuse** | qualité moyenne de la neige ≥ 90 | **50 €** | 18:11 |
| 10 | Atteins 3 étoiles de réputation | réputation ≥ 80 | 80 € | 16:56 |
| 11 | **Station de carte postale : beauté 90** | beauté de la station ≥ 90 | **une décoration repère offerte** (l'arche d'accueil si elle est importée, sinon un lampadaire ; remboursement 0 €), **pas d'argent** | 13:38 |
| 12 | Accueille 100 skieurs | 100 arrivées | 90 € | 23:39 |
| 13 | **Accueille 200 skieurs** | 200 arrivées | **110 €** | 40:40 |

Primes testées et écartées : « beauté 50 » à 40 € et « note de station 90 » à 100 € (primes à 44 % des revenus à 25 min, 53 % à 15 min sans damer ; note 90 atteinte dès 13:41, trop facile) ; « beauté 90 » payée 30 à 50 € : un décorateur pressé l'obtient à 9:19 et les primes montent à **44-48 % des revenus à 10 min** (le piège déjà connu des objectifs de décoration, §5). D'où une récompense en objet.

**Session type** (parcours conseillé phase 3, simulé) :

| Repère | 10 min | 25 min | 40 min |
|---|---|---|---|
| Fait | 4 éléments (8:24), 3 décos au café + couleur (8:29-8:49), 1 étoile (9:50) | téléski, café et location niv. 2, 3 lieux décorés (beauté 100 à 18:16), 3 étoiles (16:56), dameuse (17:08) et 1er damage (18:11) | 2e damage (30:05), 200 skieurs (40:40) |
| Objectif affiché ensuite | Améliore le téléski | Accueille 200 skieurs (+ « Redamer » quand la neige passe sous 60) | — (limite D3 : plus de contenu) |
| Gagné (clients + primes) | 165 € + 100 € (primes 38 %) | 897 € + 470 € (34 %) | 1 776,50 € + 470 € (21 %) |
| Réputation ; beauté ; neige ; note ; service | 50 ; 46 ; 0 ; 82 ; 68 | 95 ; 100 ; 63 ; 98 ; 91 | 97 ; 100 ; 42 ; 97 ; 86 |

Toujours une prochaine chose à faire (DEC-020) : au plus 0 s sans objectif ouvert ni neige à redamer ni beauté à compléter sur 40 min (contrôle ≤ 8 min). La plus longue attente entre deux actions utiles est la montée vers 200 skieurs (23:39 → 40:40), coupée par le damage à 30:05 ; le contenu du prototype reste limité (D3).

### 10.6 Valeurs proposées pour `Config/Economy` (à reporter par le Lead ; montants en centimes)

| Clé proposée | Valeur | Clé proposée | Valeur |
|---|---|---|---|
| `Beauty.Places` | pied des pistes (gare aval), location, café | `Beauty.PlaceRadius` | 30 m |
| `Beauty.Points` (sapin / banc / lampadaire) | 16 / 22 / 30 | `Beauty.Families` | Tree = Vegetation, Bench = Furniture, Lamp = Lighting |
| `Beauty.FamilyPoints` | 8 | `Beauty.CustomColorPoints` | 10 |
| `Beauty.PlaceCap` | 100 | `Satisfaction.BeautyMax` / `BeautyStep` | 10 / 10 (remplacent `DecorEach` / `MaxDecor` dans le calcul) |
| `Cafe.SecondCupMax` | 0,40 | `Cafe.SecondCupLingerSeconds` | 10 |
| `Snow.SectionLength` | 20 m | `Snow.WearPerDescent` | 0,5 |
| `Snow.Start` / `Snow.Groomed` | 0 / 100 | `Snow.GroomedLabel` / `TrackedLabel` | 60 / 20 (affichage) |
| `Satisfaction.SnowMax` | 5 | `Groomer.Cost` | 12 000 (120,00 €, garage compris) |
| `Groomer.UnlockStars` | 2 | `Groomer.SpeedMps` / `BoardSeconds` | 6 / 10 |
| `Groomer.PassCost` / `MaxPerValley` | 0 / 1 | `Notes.WaitWindow` | 20 clients |
| `Notes.Restauration` (aucun / niv. 1 / niv. 2) | 0 / 70 / 100 | `Notes.AccueilWithoutRental` | 50 |
| `RefundCeilings.Groomer` | 12 000 (nouveau, ne peut que monter) | `Guards.EarnedPerMinuteWarnCents` | 60 000 → **70 000** (12 primes = **580 €** (v1.4, total corrigé : 5 + 10 + 15 + 30 + 40 + 40 + 50 + 60 + 50 + 80 + 90 + 110) + 55 €/min de clients dans la même minute = 635 €) |
| `Beauty.BaseAnchor` (v1.4) | point de la zone des bâtiments le plus proche de la gare aval (§10.3) | `Beauty.Points.FlagPole` (v1.4) | **35** (au lieu de 34 : 3,5 points par euro, règle du tableau ci-dessous) |
| `Objectives` | 13 entrées (§10.5) ; nouvelles conditions `SnowQuality` (90), `StationBeauty` (90) ; récompense « objet offert » (`reward = 0`, `gift = "WelcomeArch"`) | `Palette` (Lead : Config de construction) | 8 couleurs §10.4, `ColorSlots = 3` ; ~~rotation : `RotationFineDegrees = 1`, `RotationFineSpeed = 90°/s`, `HoldDelay = 0,4 s`~~ (retirée en v1.5 : bâtiments à l'orientation de l'emplacement, décor par crans de 45°) |

Inchangées : toutes les valeurs du §6 (prix, primes 1 à 10, réputation, visiteurs, téléski, solde de départ).

**Décorations du kit de la phase 3** (vendables dès que le propriétaire les a importées, D7 ; même règle de points : 3,5 à 5,5 points par euro, pour qu'aucun objet ne domine) :

| Objet (nom final) | Prix | Points | Famille |
|---|---|---|---|
| Sapin petit / grand / enneigé (`MET_Tree_Fir_S`, `_L`, `MET_Tree_FirSnow_A`) | 2 / 5 / 4 € | 11 / 24 / 20 | Végétation |
| Transat, parasol, râtelier à skis (`MET_Decor_Deckchair_A`, `_Parasol_A`, `_SkiRack_A`) | 4 / 6 / 6 € | 18 / 24 / 24 | Mobilier |
| Borne lumineuse (`MET_Decor_BollardLight_A`) | 3 € | 13 | Éclairage |
| Bonhomme de neige, luge en bois, tas de bois (`MET_Decor_Snowman_A`, `_SledWood_A`, `_Woodpile_A`) | 4 / 3 / 5 € | 20 / 14 / 20 | Fantaisie |
| Mât et drapeau (`MET_Decor_FlagPole_A`) | 10 € | **35** (v1.4 ; 34 donnait 3,4 points par euro, hors de la règle) | Repère |
| Arche d'accueil (`MET_Landmark_WelcomeArch_A`) | offerte (objectif 11), 1 par vallée | 40 | Repère |

Plafond de 100 par lieu inchangé : plus d'objets donnent plus de choix, jamais plus de bonus. Chapelle, tour d'observation, station météo, cairns : repères du massif (Art), non vendus en phase 3. Poubelle : avec la propreté, en alpha.

### 10.7 Simulation avant / après (v1.2 → phase 3, parcours conseillé, piste 316 m, téléski 290 m)

| Mesure | v1.2 | Phase 3 | Écart |
|---|---|---|---|
| 4 éléments ; 1 étoile ; 1re « Super piste ! » | 8:24 ; 9:49 ; 8:46 | 8:24 ; 9:50 ; 8:46 | aucun |
| Téléski niv. 2 ; 2 étoiles ; 3 étoiles | 11:18 ; 13:36 ; 17:14 | 10:56 ; 13:38 ; 16:56 | −22 s ; +2 s ; −18 s |
| 50 chocolats ; 100 skieurs | 20:29 ; 23:46 | 17:30 (2es tasses) ; 23:39 | −2:59 ; −7 s |
| Revenus clients à 10 / 25 / 40 min | 163 / 826,50 / 1 600,50 € | 165 / 897 / 1 776,50 € | +1 % / +9 % / **+11 %** |
| Primes à 10 / 25 / 40 min (part) | 100 / 420 / 420 € (38 / 34 / 21 %) | 100 / 470 / 470 € (38 / 34 / 21 %) | +50 € (dameuse) ; 200 skieurs (+110 €) à 40:40 |

Variantes (40 min, revenus clients) : ne dame jamais 1 756 € (98,8 %) ; ne décore jamais 1 607,50 € ; ni dameuse ni décor 1 587 € ; tout au café 1 690,50 € (beauté 33) ; ruée 10 sapins 1 517,50 € (4 éléments à 11:39 : pas dominante) ; décorateur pressé 1 776,50 €. **Décorer rapporte** +169 € en 40 min (+10,5 %) pour 57 € de décorations, rentabilisées en 9,6 min, **borné** (≤ +10 de satisfaction, 2e tasse ≤ 40 %, gain ≤ 25 %). Primes < 40 % des revenus à 10, 15, 20, 25 et 40 min dans 5 parcours (conseillé, sans damer, sans décor, décorateur, ruée ; maximum 39,7 % pour la ruée à 25 min et 38 % au conseillé à 20 min : **marge très faible**, aucune prime fixe ne peut plus être ajoutée avant 25 min ; v1.4 : seules les trouvailles de Steve (§11.3), plafonnées à 5 € avant 25 min et par la règle des 35 %, s'y ajoutent ; pire cas simulé 39,97 % pour la ruée). Solde jamais négatif, valeur nette ≥ 180 €, au plus 23 s sans achat abordable, aucun revenu sans clients.

### 10.8 Critères d'acceptation de la phase 3
1. Une piste neuve ou retracée a une neige à 0 (« Tracée ») ; station fermée 2 min, la qualité ne bouge pas ; 10 descentes la font baisser d'exactement 5 sur chaque tronçon.
2. La dameuse est grisée avant 2 étoiles, coûte exactement 120,00 €, se pose une seule fois par vallée ; la démolir rembourse 120,00 €. (Modèle v1.3 ; refonte : garage 50 € puis dameuse 50 € par plaques, ARBRE §5 et §3.3 font foi.)
3. « Damer la piste » se lance en 1 pression ; en maintenant l'accélérateur, la piste de référence est entièrement damée en 63 s ± 3 s ; relâcher arrête la dameuse ; quitter à mi-chemin garde les tronçons déjà damés à 100.
4. Avec la neige à 100, le terme Neige vaut +5 ; à 50, +3 ; à 0, 0 ; jamais négatif.
5. Un joueur qui ne dame jamais réussit tous les autres objectifs (test QA ou simulation) et n'a aucun message bloquant.
6. Une décoration à plus de 30 m de tout lieu donne 0 ; à moins de 30 m de deux lieux, elle compte pour le plus proche seulement ; l'aperçu de pose affiche le gain avant validation.
7. Sapin + banc + lampadaire à moins de 30 m du café : beauté du café = 92, beauté de la station = 31, terme Beauté = +3 ; la bulle « Super piste ! » apparaît alors avec la piste de référence (60 + 7 + 3 = 70). Elle n'apparaît pas avec 3 sapins seulement (café 56, station 19, +2).
8. La beauté d'un lieu ne dépasse jamais 100, celle de la station jamais 100, le terme Beauté jamais +10.
9. Avec un café à beauté 100, sur 100 clients servis, exactement 40 prennent une 2e tasse, payée au prix normal ; à beauté 0, aucun.
10. Changer une couleur d'un bâtiment est gratuit, donne +10 de beauté à son lieu une seule fois, et reste après reconnexion ; v1.5 : un bâtiment garde l'orientation de son emplacement (aucune rotation possible), un décor tourne par crans de 45°.
11. La note de service et la note globale s'affichent et suivent les formules du §10.3 (tests unitaires des fonctions pures) ; elles ne créditent jamais d'argent.
12. L'objectif « Station de carte postale » donne une décoration repère offerte (remboursement 0 €) et **aucun argent** ; « Dame ta piste » verse 50 € une seule fois, « Accueille 200 skieurs » 110 €.
13. Sauvegarde : qualité de chaque tronçon (à 1 près), garage (emplacement, prix payé ; v1.5 au lieu de position et rotation), couleurs (3 par objet) : identiques après reconnexion.
14. DEC-020 : poser une décoration, changer une couleur, finir un damage et atteindre 100 de beauté dans un lieu déclenchent effet visuel + son + vibration (désactivable) ; aucun avatar coincé dans la dameuse ou le garage.
15. Une requête forgée (damer sans dameuse, vitesse > 6 m/s, tronçon hors piste, couleur hors palette, beauté envoyée par le client) est refusée sans effet.

### 10.9 Décisions à faire valider par le propriétaire (changent l'économie validée DEC-014 ou une règle D11)
1. **La note de beauté remplace « +1 de satisfaction par décoration »** : même plafond (+10), mais seules les décorations proches d'un des 3 lieux comptent, avec un bonus de variété et un plafond par lieu. Les 10 premières minutes ne changent pas.
2. **Nouvelle dépense des clients : la 2e tasse au café** (jusqu'à 40 % des clients si le café est très beau) : environ +10 % de revenus clients à 40 min. C'est de l'argent payé par des clients (conforme à D11).
3. **Un objectif récompensé par un objet et non par de l'argent** (« Station de carte postale » → arche d'accueil offerte) : exception à « une prime à chaque objectif », car une prime ici rendrait les primes majoritaires à 10 min pour un joueur qui décore vite (44 à 48 % simulés).
Pour information (pas de validation nécessaire, dans le cadre de DEC-013) : la dameuse ne donne qu'un bonus (jamais de malus) et ne rapporte presque pas d'argent en phase 3 (+1,2 %) ; son rôle est la note, la réputation et l'activité de conduite.

### 10.10 Ce que le Lead doit coder (proposition de découpage)
1. `Config/Economy` : clés du §10.6 (Beauty, Snow, Groomer, Notes, Cafe.SecondCup*, Satisfaction.BeautyMax/SnowMax, RefundCeilings.Groomer, Guards, 13 objectifs) + `assert` au chargement.
2. Fonctions pures (Utilities, tests unitaires) : beauté par lieu et de la station, termes Neige et Beauté, part de 2e tasse (compteur déterministe), note de service, note globale, usure et damage par tronçon. `VisitorRules` : remplacer le terme décorations par le terme Beauté, ajouter le terme Neige, la 2e tasse et l'usure à chaque descente.
3. Dameuse : garage (bâtiment), mode conduite sur le tracé (serveur autoritaire, intention « avancer » limitée en débit, vitesse plafonnée), mise à jour des tronçons, rendu des états de neige sur le ruban.
4. Construction : 3 couleurs par objet (palette), aperçu « +N Beauté (lieu) » (à l'écran de choix d'emplacement et à la pose du décor) ; v1.5 : la rotation fine est remplacée par la construction encadrée (`design/CONSTRUCTION_ENCADREE.md` §5).
5. Sauvegarde (migration de schéma) : tronçons de neige, garage (emplacement), couleurs, objectifs 11 à 13 ; v1.5 : `spot` des bâtiments, `fineRot` retiré.
6. Vérifier que la zone constructible permet de décorer à moins de 30 m de la gare aval ; sinon me le signaler (rayon ou lieu à ajuster). **Signalé par le Lead (gare aval au-delà de z ≈ 25,8 m) ; tranché en v1.4 : lieu mesuré depuis le point de la zone des bâtiments le plus proche de la gare aval (§10.3, `Beauty.BaseAnchor`).**
UI/UX : panneau de la station (3 jauges, note de service, note globale et flèche de réputation), aperçu de beauté, écran de conduite. Art : dameuse et garage (lot B, §26 bis), stries de velours, pièces recolorables. QA : critères du §10.8.

## 11. Héritage de Steve : vestiges, trouvailles des missions, rythme des chapitres (v1.4, proposée)
Cadre : D13 (DEC-028), DEC-030 (plan des vestiges validé), DEC-031 (questions du chapitre 1), D11 (argent des clients, primes minoritaires), DEC-018 (station ouverte en 6 pressions au plus), DEC-020 (satisfaction à chaque action), `docs/narrative/CHAPITRE_01_HERITAGE.md` (§7 et demandes E1 à E5). Simulation : `py -I tools/validation/economy_vestiges_sim.py` (exécutée le 2026-12-06, **tous les contrôles passent**) ; elle réutilise sans les modifier `economy_phase3_sim.py` et `economy_d3_sim.py` (qui passent toujours). Rien n'est codé.

### 11.1 Les vestiges au chapitre 1
**Principe : réparer coûte le prix du neuf équivalent ; l'avantage de la réparation est l'histoire et le charme, jamais l'argent.** Dégager (remplacer) est gratuit et remboursé 0 € (DEC-030).

| Vestige | Au chapitre 1 | Réparer | Dégager |
|---|---|---|---|
| **Vieille buvette de Steve** (DEC-031 point 4 ; c'est l'ancien « refuge » du décor, distinct du refuge D9 du chapitre 8) | Réparable en **café niv. 1 à sa place fixe**, au choix du joueur (mission 1.2). **v1.5 : restaurée par 3 plaques du Réveil** (crêpes 25 €, comptoir 35 €, poêle niv. 2 45 €, ARBRE §3.3) ; **c'est le seul café** (pas de café neuf, DEC-051) | **100 €** (= café neuf ; modèle v1.4) | v1.4 : oui, 0 €, irréversible. **v1.5 : non** (sans café neuf, la dégager supprimerait tout café) |
| Gare historique | Rideau levé à l'ouverture (automatique, gratuit) | — | Non (lieu de l'histoire, hors des zones) |
| **Vieux télésiège de Steve** (DEC-031 point 1) | En ruine ; **vestige à x ≈ −125 m, dans le 2e couloir de remontée** (DEC-051, au lieu de x = 112 : une 3e piste peut ainsi partir de sa gare amont) | v1.5 : **sur sa ligne fixe `EmileChair`**, en 3 sections : 1 et 2 au chapitre 2, 3 au chapitre 3 avec sa cinématique (DEC-049) ; 200 / 400 / 600 € (étude §4.4) | Non (vestige de l'histoire) |
| Panneau « STATION FERMÉE » | Se retourne à l'ouverture (gratuit) | — | Non |
| Clôture | Décor | — | Oui : 0 € |
| 3 vieux panneaux de piste (mission 1.S) | « Dégager le panneau » (v1.4). Refonte : **restaurés** par des plaques « Petit plus » (n° 1 et 2 : 5 € chacun, ARBRE §3.3 ; le 3e, caché, apparaît à moins de ≈ 6 m : prix à fixer, narration v2.1 §4.2 point 6) | — | v1.4 : oui, 0 € |

**Règles de la vieille buvette** (modèle v1.4. **v1.5** : la restauration se fait en 3 plaques pendant le Réveil (ARBRE §3.3) ; la règle 1 « impossible si un café existe déjà » et la règle 4 « dégager » sont sans objet, car la buvette est le seul café possible (DEC-051, spec §5.3 point 2). Les règles 2 (démolir : remboursement du prix payé, retour en ruine, prime jamais repayée) et 3 (beauté) restent valables.)
1. Réparer la buvette **est** poser le café : objectif « Réchauffe tes skieurs » réussi (prime 30 € une seule fois, comme un café neuf). Impossible si un café existe déjà (un café par vallée au prototype) : le bouton « Réparer » est grisé avec la raison.
2. Niv. 2 : 100 €, mêmes effets que le café (§5). Démolir le café-buvette rembourse le prix payé (100 €, plus 100 € si niv. 2) et la buvette **revient en ruine** (réparable de nouveau au même prix) ; la prime n'est jamais repayée. Genre `Cafe` : `RefundCeilings.Cafe` (200 €) inchangé.
3. Beauté : le lieu « Café » est mesuré depuis le centre de la buvette ; la buvette se recolore comme le café (+10 de touche personnelle, pièces recolorables : Art). Placée à (60, −70) m, elle est à plus de 60 m du pied des pistes : aucun conflit de lieux.
4. Dégager la buvette est irréversible au chapitre 1 ; l'histoire avance quand même (Marcel trouve la page « Le flocon »).

**Dégager un vestige** : 0 €, remboursé 0 €, aucune prime, aucun objectif, aucune statistique (impossible de gagner quoi que ce soit en dégageant). Ce n'est **jamais nécessaire pour ouvrir** : aucun vestige sur le tracé conseillé, le téléski conseillé ni la zone d'apparition (contrainte pour le Lead et l'Art ; le vieux pylône actuel, à (70, 60) m, est dans le 1er couloir de remontée et doit être déplacé : les ruines du vieux télésiège vont le long du futur 2e couloir de remontée, DEC-029 point 3 ; v1.5 : à x ≈ −125 m, DEC-051). Si une pose valide du joueur chevauche un vestige dégageable, il est **dégagé à la même pression** (0 €) et l'aperçu le dit avant (« La clôture de Steve sera dégagée » ; pour la buvette : « La vieille buvette sera dégagée : tu ne pourras plus la réparer »).

**Pressions jusqu'à l'ouverture (DEC-018, ≤ 6)** : chemin court 3, chemin départ / arrivée 5 (TechnicalArchitecture §8 sexies) ; l'histoire n'ajoute **aucune pression obligatoire** : la lettre de Steve va au journal sans pression, l'accueil de Marcel se ferme par la pression Triangle (« Ouvre la construction ») ; seul passer le prologue coûte 1 pression, facultative. Pire cas : **6**.

**Solde de départ : 180 € inchangé** (la réparation ne coûte pas moins cher que le neuf).

### 11.2 Session des 10 premières minutes, avec et sans réparation (simulée)
Parcours conseillé de la phase 3, piste 316 m, téléski 290 m ; la réparation prend le même temps que la pose du café (15 s). (v1.5 : comparaison du modèle v1.4, gardée pour l'historique ; le « café neuf » n'existe plus, DEC-051.)

| Repère | Café neuf | Vieille buvette (100 €) |
|---|---|---|
| Piste ; ouverture | 0:50 ; 1:30 | 0:50 ; 1:30 |
| Location ; café ou buvette (4 éléments) | 4:36 ; 8:24 | 4:36 ; 8:24 |
| 1 étoile ; téléski niv. 2 | 9:50 ; 10:56 | 9:50 ; 10:56 |
| Solde en fin de minute (1 à 10) | 113,40 ; 23,40 ; 33,40 ; 43,40 ; 31,40 ; 52,40 ; 70,40 ; 96,40 ; 40,40 ; 112,40 € | identique |
| Gagné en 10 min | 165 € de clients + 100 € de primes (37,7 %) | identique |
| Primes à 10 / 15 / 20 / 25 / 40 min | 37,7 / 35,2 / 38,0 / 34,4 / 20,9 % | identique |

Dans les 5 parcours de contrôle (conseillé, sans damer, sans décor, décorateur, ruée), café neuf ou buvette : primes < 40 % à 10, 15, 20, 25 et 40 min (maximum 39,7 %, ruée à 25 min, inchangé), solde jamais négatif, valeur nette ≥ 180 €, au plus 23 s sans achat abordable. Dégager la clôture avant la location : 4 éléments toujours à 8:24, aucun gain.

**Prix plus bas testés et écartés** : buvette à 80 € → 4 éléments 7:25, primes max 39,3 %, mais la buvette rapporte 15,50 € de plus que le café neuf à 25 min ; à 60 € → 6:45 et **44,7 %** ; à 50 € → 6:11 et 44,2 %. Toute réparation moins chère est **dominante** (même café, moins cher, plus tôt : anti-pattern de la skill d'équilibrage) et, sous 80 €, fait passer les primes au-dessus de 40 % (le téléski niv. 2 et sa prime tombent avant 10 min). D'où 100 €.

### 11.3 Trouvailles de Steve : l'argent des missions (DEC-031 point 2)
Piliers : gestion + exploration. Objectif joueur : une bonne surprise à la fin d'une mission, sans jamais devenir la source principale d'argent (D11).
- **Quand** : à la fin de **chaque** mission de l'histoire (principale ou secrète), le serveur tire une trouvaille. Les récompenses sans argent (page, morceau de carte, pièce du musée) sont toujours données en plus.
- **Chance** : **1 sur 2** (50 %).
- **Anti-malchance (déterministe)** : après une mission sans argent, la suivante en donne **à coup sûr**. Jamais deux missions de suite sans argent ; à long terme, 2 missions sur 3 en donnent.
- **Montant** : **2 min du revenu clients récent** (moyenne des 5 dernières minutes de station ouverte, mesurée par le serveur), arrondi à 0,50 € en dessous. Il suit donc le niveau du joueur (≈ 100 € à 30 min au prototype, davantage en alpha).
- **Plafonds** : (1) **5 € par trouvaille avant 25 min de station ouverte cumulée** ; (2) **plafond D11** : une trouvaille ne fait jamais passer les primes (objectifs, trouvailles et autres bonus) au-dessus de **35 %** de tout l'argent gagné depuis la création de la station ; (3) sous 1 €, pas d'argent : la trouvaille est un souvenir (pièce du musée) et compte comme « sans argent » pour l'anti-malchance.
- **Affichage** (honnête) : journal « Trouvailles : 1 chance sur 2, jamais deux missions de suite sans trouvaille ». Retour DEC-020 : enveloppe de Steve qui s'ouvre, pièces, son, vibration, « +104,50 € » ; souvenir : objet montré, sans faux « presque gagné ».
- **Sécurité** : tirage et montant calculés par le serveur à la réussite de la mission, enregistrés dans la même écriture de sauvegarde (reconnecter ne retire pas) ; aucune entrée client ; aucun achat ne change la chance (D11 : rien n'est vendu en Robux).

**Simulation (énumération exacte de toutes les suites de tirages, pas de hasard dans le script)** :
- **Chapitre 1** : la marge D11 du début est déjà prise par les primes d'objectif (140 € en 11 min, 37,7 % à 10 min). Les missions 1.1 (4:36), 1.2 (10:56) et 1.3 (11:56) donnent donc un souvenir (plafond D11 atteint) ; la mission secrète 1.S donne **5 €** si elle est finie vers 16 min, rien à 12 ou 24 min. **Valeur attendue du chapitre 1 : 0 à 5 €.**
- **Pire cas** (chanceux à chaque mission, 5 parcours × café ou buvette × 7 heures de fin de 1.S) : primes au plus **39,97 %** (ruée, 1.S à 16 min) : la règle des 40 % tient, sans marge.
- **Chapitre 2 indicatif** (3 missions à 28, 33 et 38 min sur le contenu du prototype) : valeur attendue 52 €, 86 € et 73 € ; primes au plus 38,3 % ; toujours malchanceux : souvenir, 115 €, souvenir.
- **Alpha** : à intégrer à `economy_alpha_sim.py` (la spécification de la phase 4 vise ≤ 30 % de primes à 1 h ; si les trouvailles la dépassent, baisser le plafond D11 à 30 %).

### 11.4 Réponses aux demandes de l'histoire (chapitre 1, §9 « Game & Economy »)
- **E1 — Réparer** : 100 €, objectif café, remboursement du prix payé, retour en ruine, beauté et place fixe : §11.1. Simulé : la session des 10 minutes ne bouge pas.
- **E2 — Retirer (dégager)** : gratuit, remboursé 0 €, ne rapporte jamais rien (ni argent, ni prime, ni objectif) ; clôture et panneaux oui ; gare historique non ; vieux télésiège pas avant le chapitre 3 ; dégagé automatiquement (0 €) si une pose du joueur le chevauche.
- **E3 — Repli de la mission 1.3** : **5 min** (au lieu de 8) après l'objectif « 1 étoile » si le téléski n'est pas amélioré. Simulé : dans les 5 parcours, l'amélioration vient au plus 2 min 26 s après l'étoile (le repli ne coupe jamais un joueur qui améliore) ; qui n'améliore jamais finit le chapitre à **15:50** (cible 13 à 15 min). La mission 1.2 reste réussissable ensuite.
- **E4 — Argent des étapes** : remplacé par DEC-031 point 2 : chaque mission tire une trouvaille (§11.3) ; une étape qui reprend un objectif paie en plus la prime de cet objectif, une seule fois. Échelle des chapitres 2 et suivants : celle des trouvailles (valeur attendue ≈ 1,3 min de revenu par mission, au plus 2 min), sous le plafond D11 de 35 %. Aucune autre prime de mission.
- **E5 — Rythme** : le chapitre 2 s'ouvre à la fin du chapitre 1 (palier « Première piste » déjà atteint) et s'appuie sur les objectifs 7 à 12 (primes existantes) puis sur les trouvailles après 25 min ; fin proposée : 2e piste ouverte (≈ 0:25 dans la spécification de la phase 4). Le chapitre 3 s'ouvre à la fin du chapitre 2 ; sa réparation du **vieux télésiège de Steve est le télésiège de l'alpha** (DEC-029 point 3 : 2e couloir), au **prix du neuf, 1 200 €**, à place fixe, vers 0:33 (**v1.5** : prix total inchangé mais payé en 3 sections de 200 / 400 / 600 €, étude §4.4 ; sections 1 et 2 au chapitre 2, section 3 au chapitre 3, DEC-049 ; ligne fixe `EmileChair` à x ≈ −125 m, DEC-051 ; le calendrier « vers 0:33 » est remplacé par la courbe rapide de DEC-043). Conséquence à connaître : avec le contenu de l'alpha (≈ 1 h 40), les chapitres 2 et 3 durent ≈ 20 à 30 min chacun, pas ≈ 2 h comme l'annonce l'audit ; à recaler dans la simulation alpha.

### 11.5 Valeurs pour `Config/Economy` (à reporter par le Lead ; centimes)
| Clé proposée | Valeur | Clé proposée | Valeur |
|---|---|---|---|
| `Heritage.BuvetteRepairCost` | 10 000 (genre `Cafe`, niv. 2 = `Cafe.Level2Cost`) | `Heritage.ClearCost` / `ClearRefund` | 0 / 0 |
| `StoryFinds.Chance` | 0,5 | `StoryFinds.PityAfterMisses` | 1 |
| `StoryFinds.RevenueMinutes` / `RevenueWindowSeconds` | 2 / 300 | `StoryFinds.RoundCents` / `MinCents` | 50 / 100 |
| `StoryFinds.EarlyOpenSeconds` / `EarlyCapCents` | 1 500 / 500 | `StoryFinds.MaxBonusShare` | 0,35 |
| `Story.Ch1GlowFallbackSeconds` (E3) | 300 | `Guards.EarnedPerMinuteWarnCents` | 70 000 inchangé (compter les trouvailles avec les primes ; à revoir en alpha) |
Données à sauvegarder (Lead) : chaque trouvaille (mission, montant, date), compteur anti-malchance, argent gagné à vie auprès des clients et en primes (centimes), secondes de station ouverte cumulées. Profil existant sans ces compteurs : départ à 0 (le plafond D11 donne alors 0 € tant que les clients n'ont pas reconstitué la marge : prudent).

### 11.6 Critères d'acceptation
(v1.5 : les critères 1 et 3 décrivent le modèle v1.4 ; avec la refonte, la buvette se restaure par 3 plaques, ne peut pas être dégagée et reste le seul café ; le vieux télésiège ne peut jamais être dégagé.)
1. La vieille buvette réparée coûte exactement 100,00 €, devient un café niv. 1 à sa place fixe, réussit l'objectif café (30,00 € une seule fois) ; « Réparer » est grisé si un café existe.
2. Démolir le café-buvette rembourse le prix payé et remet la buvette en ruine ; la réparer de nouveau ne repaie pas la prime.
3. Dégager un vestige ne change pas le solde (0 € dans les deux sens) et ne réussit aucun objectif ; la gare historique ne peut pas être dégagée ; le vieux télésiège ne peut pas l'être avant le chapitre 3.
4. Sur un profil neuf, la station s'ouvre en 3 pressions (chemin court) et 5 (départ / arrivée) après le prologue, sans dégager aucun vestige ; 6 au plus en passant le prologue.
5. Une pose valide qui chevauche la clôture la dégage à la même pression, sans argent, après un avertissement dans l'aperçu.
6. Trouvailles : sur 1 000 fins de mission simulées par le serveur (test unitaire du tirage avec une graine), aucune suite de 2 missions sans argent hors plafond ; part des missions avec argent entre 60 et 73 % ; aucune trouvaille > 5,00 € avant 25 min de station ouverte ; aucune trouvaille ne fait dépasser 35 % de primes.
7. Une trouvaille est créditée une seule fois : reconnecter juste après la fin d'une mission ne change ni le tirage ni le montant ; aucune requête client ne peut en déclencher une.
8. Mission 1.3 : avec 1 étoile et sans téléski niv. 2, elle s'ouvre 5 min après l'étoile (± 5 s), au prochain moment calme.
9. Pied des pistes : avec une gare aval posée en haut du couloir de remontée, une décoration posée dans la zone des bâtiments juste en dessous compte pour le pied des pistes (aperçu « +N Beauté (Pied des pistes) »).

### 11.7 Point pour le propriétaire
Au chapitre 1, les trouvailles d'argent restent **presque nulles (0 à 5 €)** : les primes d'objectif du tutoriel (140 € en 11 min) occupent déjà la marge D11 que DEC-031 demande de respecter. Pour qu'une trouvaille se sente dès le chapitre 1 (≈ 15 à 20 €), il faudrait baisser une prime validée (par exemple « Accueille 100 skieurs » de 90 à 70 €) ou accepter plus de 40 % de primes au début. **Recommandation : garder les primes actuelles** ; le chapitre 1 donne déjà 140 € par ses objectifs, et les trouvailles prennent tout leur sens dès le chapitre 2 (≈ 50 à 115 € chacune).

## 12. Journal des changements
- **v1.0** : GDD court du prototype D3.
- **v1.1** : économie D11 (argent des clients, primes, solde 180 €), validée (DEC-014).
- **v1.2** : longueurs réelles de la greybox (piste 316 m, téléski 290 m), valeurs provisoires du jalon 5, règle E4-03 (remboursement au prix payé).
- **v1.3** : phase 3 (§10) : dameuse, notes de beauté et de service, construction plus fine ; validée (DEC-027).
- **v1.4 (2026-12-06)** :
  - §1, §4 : la vallée démarre avec les vestiges de Steve (D13 prime sur DEC-016).
  - §10.3 (écart a) : critère Attente et note globale = malus de l'**attente moyenne** (comme le code et la simulation) ; l'ancienne formulation « malus moyen » est abandonnée (écart simulé ≤ 3 points).
  - §10.6 (écart b) : mât et drapeau **35 points** (au lieu de 34) : la règle « 3,5 à 5,5 points par euro » est tenue par tous les objets.
  - §10.6 (écart c) : total des 12 primes **580 €** (et non 590 €) ; garde `EarnedPerMinuteWarnCents` 70 000 inchangée (580 + 55 = 635 €).
  - §10.3, §10.10 (écart d) : le pied des pistes se mesure depuis le point de la zone des bâtiments le plus proche de la gare aval (`Beauty.BaseAnchor`).
  - §10.7 : seules les trouvailles de Steve s'ajoutent aux primes avant 25 min.
  - §11 (nouveau) : vieille buvette (100 €), dégagement (0 €), trouvailles des missions (1 chance sur 2, anti-malchance, 2 min de revenu, plafonds 5 € et 35 %), repli de la mission 1.3 (5 min), rythme des chapitres 2 et 3 (vieux télésiège = télésiège de l'alpha, 1 200 €).
- **v1.5 (2026-12-07)** : alignement sur DEC-043 à DEC-051, **aucune valeur économique changée** (les prix du Réveil sont ceux, déjà validés, d'ARBRE §3.3 et de `EconomyProgression` ; ce GDD y renvoie).
  - §0 (nouveau) : tableau « ce qui prime » (refonte, construction encadrée, interface, cinématique, ordre de grandeur, garage, buvette, télésiège).
  - §1, §2, §3 : plaques puis emplacements ; deux couloirs de remontée, vestige du télésiège à x ≈ −125 m ; plus de placement ni de rotation libres pour les bâtiments.
  - §4, §6 : session type et ordre de grandeur marqués « modèle D3 » (DEC-043).
  - §5 : règles communes (`BuildAtSpot`, déplacer gratuit) ; nouveau bloc « Construction encadrée » (Réveil, plaques carrées à lueur verte sans « ALPIKA », carnet et plan K3, familles, places fixes, remontées à ligne unique jusqu'à l'alpha, 3 tracés Court · Conseillé · Long, décor libre hors emplacements et allées, migration) ; colonne « Règle » du tableau des éléments ; sauvegarde `spot`.
  - §7 : table des entrées réécrite (REFONTE_UI v0.3 §9).
  - §8 : critères 13 modifié, 20 à 22 ajoutés ; §10.2, §10.3, §10.4, §10.6, §10.8, §10.10 : rotation fine retirée, garage et dameuse par plaques, café = buvette.
  - §11 : buvette restaurée en 3 plaques, non dégageable ; télésiège à x ≈ −125, 3 sections (chapitres 2 et 3) ; vieux panneaux restaurés par plaques.
  - **Écarts restants entre documents (hors de ce GDD)** : `Config/Heritage.OldChairlift` encore à x = 112 (Lead) ; `Config/Customization` garde la rotation fine (Lead) ; `narrative/CINEMATIQUE_OUVERTURE_V2.md` §2 (K3) cite encore restaurant d'altitude, 2e remontée et magasin, et §4.2 point 17 / §7 question 4 le choix « café neuf » (narration) ; `ui/REFONTE_UI.md` §6 décrit encore une plaque ronde « disque Ø ≈ 3 m » (ui-ux, DEC-050) ; étude §4.3 : section 1 du télésiège à 13:44, avant le début proposé du chapitre 2 (≈ 15 min), à concilier avec DEC-049.
- **v1.6 (2026-12-07)** : alignement sur DEC-056 à DEC-060, **aucune valeur économique du GDD changée**.
  - §0 : deux lignes « ce qui prime » : paliers visuels (`PALIERS_VISUELS.md` v1.2, PNJ réalistes sans plaque, DEC-058) et grand chalet du sommet (`GRAND_CHALET.md` v1.1 validée, DEC-059).
  - §5 : le grand chalet du sommet passe d'« après l'alpha » à « avant l'alpha, après la réparation du télésiège de Steve » (DEC-057, DEC-059 ; aucun prérequis) ; nouveau principe « grands bâtiments construits par étapes » (DEC-060 : 2 ou 3 étapes, une plaque par étape, chantier visible ; chiffrage avec chaque spec).
- **v1.10 (2026-12-11, DEC-161)** : **liste « hors périmètre de la sortie »** (désactivé, gardé, rien supprimé ; détail et drapeaux dans `docs/design/SORTIE_ALLEGEE.md`) : collection ramenée à 40 objets tirables (famille du lance-boules seule complète), 3 Limited de coffre, système de glisse (luges, planches), motoneige de coffre, skis, traînées et auras en plusieurs raretés, coffre de l'aurore vendu en Robux, pass de saison (environ 2 semaines après la sortie), classement de la semaine, rendez-vous du samedi, cadeau de groupe. **Gardés à la sortie** : cadeau du jour (7 premiers jours au moins), notifications, inviter un ami. Aucune valeur des §6 et §10 changée.
- **v1.9 (2026-12-11)** : critère 16 réécrit pour suivre DEC-101, DEC-107, DEC-118, DEC-134 et DEC-135 (boutique Robux du lancement, coffres vendus en Robux, plafond 5 par jour dont 2 clés, pack 7 jours, bonus dans les coffres). Aucune valeur des §6 et §10 changée.
- **v1.8 (2026-12-09)** : §13 mis à jour après la relecture QA de la courbe B (calage convergé, boosts ×4 12 min et ×5 9 min) et lien vers ACHATS_SATISFAISANTS (DEC-095). Aucune valeur des §6 et §10 changée.
- **v1.7 (2026-12-09)** : nouveau §13, points de référence de la courbe B (DEC-093, étape 2). Aucune valeur des §6 et §10 n'est changée : elles restent celles du palier 0, la couche B n'est pas branchée.

## 13. Courbe de l'argent B, « paliers de renommée » (DEC-093) : points de référence

Le détail est dans `docs/design/ARGENT_QUI_ACCELERE.md` (v2.1, §17 à §26 ; §26 = correctifs de la relecture QA du 2026-12-09). Les valeurs sont dans `Config/EconomyRenown.luau`, avec **Enabled = false** : rien n'est branché, l'économie actuelle reste en vigueur.

**Achats satisfaisants (DEC-095)** : ce que montre chaque achat, les étoiles de ligne (tous les 5 niveaux sans fin, ×2 pris sur les autres niveaux), les grands paliers (tous les 50), les jalons de 100 à 2 500 achats et le rythme des gros moments (1 toutes les 15 min, au plus 43 min d'écart) sont dans `docs/design/ACHATS_SATISFAISANTS.md` (proposée, simulée, rien dans la Config).

| Repère (joueur central, contenu simulé) | Valeur |
|---|---|
| 1 000 €/min | 20 min |
| 1 M€/min | 3 h 20 |
| 1 Md€ gagné en tout | 5 h 55 |
| Revenu à 29 h | 42,6 Md€/min |
| Paliers de renommée 1 à 10 | 12,7 min · 26,6 min · 1 h 01 · 2 h 11 · 3 h 28 · 5 h 02 · 6 h 59 · 9 h 59 · 15 h 59 · 20 h 58 |
| Fin du contenu du lancement | central 28 h 59 · prudent 34 h 08 · rapide 25 h 14 (15 h 37 avec boosts tous les jours) |
| Plus longue attente sans achat | central 2,1 min · prudent 2,5 min |
| Boosts | gagnés en jeu seulement, ×3 15 min / ×4 12 min / ×5 9 min (chacun ≤ 45 min de recette, mesuré), 30 min par jour, plafond ×5 (D11 inchangée) |
