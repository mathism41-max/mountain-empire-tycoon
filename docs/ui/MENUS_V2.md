# Menus v2 : refonte des 5 menus (Ma station, Quêtes, Carte, Construire, Cadeaux)

Propriétaire : ui-ux · Relecteurs : art-blender-artist (images), lead-luau-developer (code) · Version 0.1 · 2026-12-09
Statut (2026-12-09, DEC-113) : **codé, exécuté localement** (`rojo build` des 2 projets, `stylua --check` des fichiers touchés), **pas encore vu en jeu**. Ma station = bois (B) ; Quêtes = carnet (A) ; Cadeaux = carnet (A, socle ajouté) ; Paramètres = bois (B) ; Construire = cadre `MenuKit.DressTray` prêt, à brancher par le Lead (BuildTray) ; Carte = double page du carnet (A, `UI/MapBook`, ouverte par le médaillon CARTE) : croquis PROVISOIRE en traits de crayon à gauche (sans numéro ni repère, en attendant l'image de l'Art et l'accord du créateur, §4.3 ; `SKETCH_IMAGE` à renseigner), liste du Guide à droite avec « Y aller » et le pense-bête du repère. Socle : `UI/MenuKit` (pièces), `UI/MenuRules` (règles pures, `tests/unit/MenusV2.spec`). Les maquettes HTML restent la référence visuelle ; les matières sont en dégradés et contours en attendant les images du §5.1.

## 0. Demande du créateur
- « Quand je parlais de l'interface, je parlais pas de l'interface qu'on voit à l'écran. Elle me plaît celle-ci. Mais celle que l'on voit dans les menus lorsqu'on navigue dedans. » Le HUD (plaques du haut, colonne de médaillons) **ne change pas**.
- « Il faut refaire et améliorer ma station. Il faut refaire les quêtes, la carte, construire, cadeau, on garde les informations qui sont dans chaque onglet, mais on la rend bien mieux. » Avant : les menus « font très IA » ; les couleurs lui vont (jetons de `CarnetTheme`, inchangés ici).
- Ajout du 2026-12-09, 21:36 : sur PC, **aucun bouton pour fermer** un menu, et **ni animation ni son au survol**. Chaque menu aura un bouton Fermer visible (glyphe selon l'entrée) et un état de survol (animation courte + son discret) sur tout ce qui se clique (§5.4, §5.5).
- DEC-112 : Émile s'appelle **Steve** (style « carnet de Steve »).

## 1. Inventaire : ce qui ne doit pas se perdre
Source : code de `src/client/UI/` et `Strings.luau` relus le 2026-12-09. Toute ligne ci-dessous doit se retrouver dans la v2 (même texte, même action, même touche).

### 1.1 Ma station (`StationMenu`, croix haut / N, médaillon « AMÉLIORATIONS » ; fenêtre « Ma station »)
Onglets dans cet ordre, L1 / R1 en boucle, onglets cachés sautés : **Station · Guide · Arbre · Équipe · Chalet** (après la découverte du replat, D9) **· Village** (après le 1 000e client) **· Styles** (dès qu'un chalet a un morceau de style). Clic ou toucher sur un onglet. Rond / Retour arrière ferme. La fenêtre gèle la construction pendant qu'elle est ouverte.
- **Station** (`StationBoardView`, données `StationPanel.Report`) :
  - fermée : « Ta station n'est pas encore notée » + « Elle sera notée dès qu'elle ouvrira : une piste reliée à un téléski. » ;
  - ouverte : « Note 82 · Réputation 61 (en hausse) » + flèche dessinée (hausse, baisse, stable) ; « Forfait 12,00 € · Attrait ×1,15 » ; « N remontées en service » ou « N remontée(s) à l'arrêt : relie-la à une piste » (couleur d'alerte) ;
  - carte **Beauté** : « Beauté 64 » (+ « · rapporte ≈ +14 €/min » avec les paliers) ; 3 lieux (Pied des pistes, Location, Café), 4 avec les paliers (Village) : jauge, valeur ou « — » si absent, étoiles du palier + « ≈ +4 €/min » ; lieu mis en avant (contour + nom en couleur) ; ligne du palier (« Café · Superbe : +4 clients sur 100 prennent un chocolat (≈ +6 €/min) ») ; conseil (« Encore 19 beauté pour Carte postale : décore autour », « Lieu magnifique ! », version ou niveau qui manque) ; aide « Le village compte pour 25 au plus dans la beauté de la station » ;
  - carte **Service** : « Service 68 » ; 4 critères (Attente, Accueil, Restauration, Entretien) en jauges, le plus faible en évidence ; conseil (« Attente : la file est longue, améliore le téléski » ou « Service impeccable ! ») ;
  - **Neige** : « Neige : Damée (82 %) » (Damée / Marquée / Tracée, « Pas encore de piste ») ;
  - **Dameuse** : bouton « Damer la piste » (choisi d'office, Croix ; ferme la fenêtre puis part) ; le jour : grisé « Damer : nuit dans 4 min » (refus sonore) ; sinon texte « Garage de la dameuse : à 2 étoiles » / « Construis le garage de la dameuse (catalogue) » ;
  - **À faire** : « À faire : … » (la prochaine chose à faire, sur toute la largeur).
  - Relu chaque seconde quand l'onglet est affiché.
- **Guide** (`GuideView`, « Où aller ? ») : aide « Choisis une amélioration : des pas lumineux t'y mènent. Un seul repère à la fois. » ; liste à 2 colonnes des plaques de la station, triée par prix : icône (cadenas si verrouillée), nom, « prix · état » (Prête / encore 1 200 € / condition / Gratuit), distance « 42 m », bouton « Y aller » ou « Retirer le repère » ; bandeau du repère actif « Repère actif : <nom> — Retirer le repère » ; vide : « Rien à montrer pour l'instant… ». Messages : « Repère posé : <nom>. Suis les pas. », « Repère retiré. », « Cette plaque n'est pas visible d'ici. ». Croix sur une plaque = repère + fermeture (3 pressions en tout).
- **Arbre** (`SkillTreeView`, « Savoir-faire de Steve ») : 8 pastilles de branche (Accueil, Remontées, Services, Pistes, Équipe, Fêtes, Réputation, Village) avec « 9/16 » et pastille d'achat possible ; 3 sapins visibles (L2 / R2 font glisser) ; chaîne de 14 maillons, paliers ◆, signatures ★, étages repliés « Niv. 10 / 30 » ; fiche : nom, coût « 3 ❄ », lignes « avant → après » en unités du jeu, « Tu verras : … », « Prochain palier : encore N achats », « Au bout de la branche : … · niv. N », Avant / Après des game changers ; boutons Débloquer / Acquise / raison (« Niveau 10 requis », « Pas assez de ❄ », « X d'abord ») ; points « ❄ 4 » ; « Rendre mes ❄ » (confirmation) ; Maîtrise ×n ; Triangle = Prochain achat ; « L'arbre s'ouvre au niveau 3 ».
- **Équipe** (`CrewView`) : 3 postes (Guichet des forfaits / Léa, Location / Hugo, Buvette / Rose) ; « Embaucher » + « Encaisse à ta place » + prix, ou raison du verrou (« Agrandis la location », « Répare le comptoir de la buvette ») ; « Niv. n » ; 3 qualités en pastilles (Rapidité « +15 % de clients/min », Amabilité « +10 s de patience » / « +4 points d'acceptation », Renfort « +1 employé au poste ») avec prix, « Au maximum » ; rangée des futurs métiers (Moniteur, Pisteur, Dameur : « Bientôt »). Croix gauche / droite = poste, haut / bas = qualité.
- **Chalet** (`SummitView`) : « n / 11 » en 11 marches, les 2 prochaines étapes et leur prix, avantages obtenus, « Y aller » / « Redescendre », « Déplacer le chalet ».
- **Village** (`VillageView`) : « n / 25 » en barre de cases parcourable (puis 6 lotissements), 3 cartes des prochains achats (nom, icône, prix, effet, « Prête : va sur la plaque ! » ou « encore 400 € »), carte de détail d'une case, « Montrer », « Déplacer » des 5 grands bâtiments, ligne « Commerces : niveaux 3 / 12 · prochain niveau : … », choix d'apparition à la cabane.
- **Styles** (`ChaletStylesView`) : 2 chalets (Refuge de la forêt, Chalet du lac gelé) × Extérieur / Intérieur × 3 styles : « ✔ Choisi », « Choisir », « Acheter · 90 000 € », « 🔒 Après : Refuge : toit » ; refus « Il manque 12 000 € ».

### 1.2 Quêtes (`StoryJournal`, croix gauche / J, médaillon « QUÊTES » ; fenêtre « Journal »)
Onglets **Histoire · Souvenirs · Lettre** (L1 / R1 ; clic ; flèches gauche / droite au clavier). Croix haut / bas ou molette défilent ; Rond / Retour arrière ferment ; bouton « Fermer ». Lecture seule, le jeu continue derrière. Aides : « L1 / R1 : onglets · croix haut / bas : défiler · Rond : fermer » (et versions clavier, tactile).
- **Histoire** : « L'histoire n'est jamais obligatoire : ta station tourne même si tu l'ignores. » ; carte « Chapitre N+1 — <titre> — À venir » + ce qui l'ouvre ; par chapitre (du plus récent au plus ancien) : titre ; par mission ouverte ou réussie : préfixe (Mission secrète / Mission secondaire), titre, état (En cours / Réussie), but, texte du journal (avant / après), « Facultative : quand tu veux. », « Ce qui s'est dit » (rumeurs d'une scène), « Étapes » avec cases (fait / en cours), « Vieux panneaux restaurés : 2 / 3 », trouvaille (« Une enveloppe de Steve t'attend à la fin de cette mission. » ou ce qui a été trouvé), bouton « Y aller » (Carré) ; une seule carte « À venir » (« La suite de l'histoire s'ouvre quand la mission en cours est réussie. ») ; carte de fin de chapitre (+ « Le chapitre 2 a déjà commencé ») ; carte « Grand chalet : n / 11 » + prochaine étape et prix ; carte du village (« Village : n / 25 », lotissements, prochain achat) ; carte « Objectifs de la station » (3e piste, école de ski, bar d'altitude, cabane, hôtel, agrandissements : progression, prime, prochaine étape et prix, aide, ligne de fin ; « Guide des Neiges : meilleur niveau n / 5 ») ; « Comment ça marche » : règle des trouvailles + bouton « Revoir la prise en main » (Triangle).
- **Souvenirs** : « Souvenirs de Steve », intro (« … pour le futur musée de la station »), liste des souvenirs obtenus (ou phrase vide), « D'autres souvenirs de Steve t'attendent… » ; « Trouvailles de Steve » : « +250,00 € · <mission> » (en vert), règle « 1 chance sur 2… ».
- **Lettre** : « À toi, mon petit-enfant, », 2 paragraphes, « — Grand-père Steve » ; résumé du prologue.

### 1.3 Carte (médaillon « CARTE », pas de touche de manette)
Il n'existe **pas** de vraie carte : le médaillon ouvre **Ma station sur l'onglet Guide** (§1.1). La v2 garde exactement ce contenu (liste des plaques, « Y aller », repère unique) et lui donne une vraie page « carte » (§4.3).

### 1.4 Construire (`BuildTray` / `BuildMenuRules` / `PlanPageRules`, Triangle / B)
Plateau en bas de l'écran (le jeu reste visible pour voir l'endroit) ; **le header de `BuildTray` le donne au Lead** (B6) : la v2 de ce plateau se fait avec lui.
- Onglets **Bâtir · Décor · Modèles** (L1 / R1 en boucle), le menu rouvre sur le dernier onglet et la carte conseillée ; croix ← → change de carte ; Croix agit ; Carré = « Décorer pour moi » ; Rond revient ou ferme ; rien n'est sélectionnable par GuiService (contexte d'entrée `Tray`).
- **Bâtir** : une carte par bâtiment (icône, nom, prix ; états Possible / Trop cher « Encore 1 200 € » / Construit / Bientôt), « Conseillé », compteur « 2 / 9 », fiche courte (nom, effet, « Sa place : … »), aides « ✕ Construire ici · ▢ Décorer pour moi · ◯ Fermer » ; Croix = construire à la place du modèle (caméra 1 s).
- **Décor** : une carte par emplacement (icône du type ou de l'objet, « Sapin · café », objet posé ou « Vide », « Choisi à la main »), « Emplacement 3 / 51 », emplacement conseillé présélectionné ; 2e écran « Sapin : tes objets » (le plus rare d'abord, liseré + mot + losanges de rareté, bases à la fin « Base · 4,00 € » / « Base · en réserve », « Posé ailleurs : il sera déplacé », « Poser », « Retirer ») ; « Décorer pour moi · 1 200 € / gratuit / Tout est déjà décoré » et sa carte de confirmation (« Tes choix à la main ne bougent pas. », « Décorer », « Tout refaire »).
- **Modèles** : cartes « plan de Steve » (page du carnet en vignette 4:3, « Plan n° 3 · <nom> », « Mon plan », « Gratuit », « Plus tard » ; verrouillé pâli + cadenas + « Marcel l'ouvrira avec : … »), « Aperçu », « Adopter », « La vallée se redessine : encore 12 s ».
- Bandeau d'une ligne des écrans suivants (choix de l'emplacement, tracés, Modifier, pose de décor).

### 1.5 Cadeaux (`DailyGift`, croix droite / R, médaillon « CADEAUX »)
- « Cadeau du jour » : **7 jours** (« Jour 3 » ; contenu : Argent, Argent + Vitesse, Argent + Fête, Déco offerte, Déco rare ; jour 7 « Grand cadeau ») ; jour du jour mis en avant, jours pris « Reçu ! » + coche ; « Série : n jours » (ne baisse jamais, DEC-047) ; « Prochain cadeau dans 5 h » ; boutons « Récupérer » (Croix) et « Plus tard » (Rond) ; « Pose ta déco offerte dans le menu de construction » ; refus « Ta caisse est pleine : dépense un peu avant d'ouvrir le cadeau. ».
- « Tes boosts gratuits » : **Fête ×2** (« Les skieurs dépensent ×2 », « En réserve : n », « En cours · 3 min », « Fête possible aujourd'hui : 12 min ») et **Vitesse** (« Tu cours ×2 ») avec « Utiliser » ; refus « Impossible de prolonger ce boost pour l'instant. » ; après un cadeau qui donne un boost, la sélection passe sur son « Utiliser ». Aucune mention de Robux (D11).
- À venir (DEC-110) : jour 1 = bonnet de Steve (cosmétique), jours 2+ à choisir par le créateur ; la v2 doit accueillir une carte « objet » (vignette) en plus de l'argent et des boosts.

## 2. Diagnostic : pourquoi ces menus « font IA »
Constaté dans le code (pas de capture récente des menus « carnet » dans `docs/reports/img/` : les captures existantes datent de la charte Nuit).
1. **Des écrans Nuit repeints.** `StationMenu`, `StoryJournal`, `SettingsScreen`, `BuildTray` ont été dessinés en panneaux bleu nuit, puis `CarnetKit.DressLive` a remplacé les couleurs (Nuit → papier, Bois → cuir). La mise en page reste celle d'un tableau de bord générique ; seule la peinture a changé.
2. **Un seul gabarit partout** : rectangle arrondi + `UIStroke` de 2 px + dégradé, pour la fenêtre, chaque carte, chaque onglet, chaque bouton. Même rayon, même bord, même ombre : rien n'a de poids ni de matière (les textures de l'Art, §6 de `STYLE_CARNET_EMILE`, ne sont pas encore posées).
3. **Symétrie parfaite** : deux cartes de 528 px côte à côte, titre centré sur une enseigne, onglets en pilules alignées à intervalle fixe (140 px), grilles à 2 colonnes identiques.
4. **Tout au même niveau** : la note de la station, une aide de bas de carte et la prochaine chose à faire ont la même police, la même taille (22-28 px de référence) et le même cadre ; l'œil ne sait pas où aller.
5. **Trop de texte joint par des « · »** : « Forfait 12,00 € · Attrait ×1,15 », « Note 82 · Réputation 50 (en hausse) » : des phrases de tableur au lieu d'objets (un forfait, une note entourée).
6. **Symboles d'émoji** pour porter le sens (❄ ★ ✔ 🔒 🎁) et **étiquettes en capitales** : le style « kit d'interface » par défaut.
7. **Aucun objet du monde** : rien ne rappelle la montagne, la station ou Steve dans les menus (pas de forfait, pas d'enveloppe, pas de croquis), alors que le HUD (médaillons, plaques de cuir) en a.
8. **Rien ne bouge ni ne sonne au survol**, et **pas de bouton Fermer** sur PC (retour du créateur) : l'interface paraît inerte, comme une maquette.

## 3. Trois directions (couleurs actuelles gardées)
Chaque direction est rendue sur 2 écrans, 1920 × 1080, avec les vraies informations (valeurs d'exemple). « Ma station » montre la **manette** (sélection sur « Damer la piste », L1 / R1, Rond) ; « Quêtes » montre le **PC** (survol de « Y aller » avec le curseur, bouton Fermer, touches du clavier). Polices : celles livrées avec Roblox (Kalam, Merriweather, Builder Sans, Special Elite, Oswald, Josefin Sans, Montserrat), toutes utilisables en jeu.

| | Idée | Écrans |
|---|---|---|
| **A. Carnet de terrain de Steve** | Le carnet ouvert à plat : couverture de cuir surpiquée, deux pages lignées avec une marge, onglets intercalaires qui dépassent, titre doré embossé. Dedans, des **objets collés** : le forfait scotché, un pense-bête « À faire », une enveloppe de Steve, des tampons « EN COURS », une note entourée au crayon rouge, le critère faible souligné en vague, des barres hachurées au crayon, une mission secrète en fiche bristol avec trombone. | `maquettes/menus-v2/A-station.png`, `A-quetes.png` |
| **B. Panneau de la cabane du gardien** | Un tableau en planches de bois : titre gravé, **flèches de direction** en bois comme onglets (l'active en émail crème), note sur une **plaque émaillée** vissée, **tableau d'état** à voyants comme ceux des remontées, forfait punaisé, étiquette de bagage, **ardoise** « Bulletin du jour » à la craie ; missions en **forfaits poinçonnés** (une case poinçonnée par étape faite), « À venir » en carte retournée. | `B-station.png`, `B-quetes.png` |
| **C. Dépliant de station des années 80** | Un dépliant imprimé à 3 volets : bandeau montagne en aplats et soleil, gros chiffres géométriques, **écusson cousu** pour la note, colonnes de beauté en histogramme, ruban rouge « À faire », rubriques numérotées ; Quêtes = **plan des pistes** où l'histoire monte vers le sommet (chapitre 1 réussi en bas, chapitre 2 « en cours », chapitre 3 « à venir », la lueur bleue au sommet). | `C-station.png`, `C-quetes.png` |

Sources HTML / CSS à côté des PNG (`base.css`, `A.css`, `B.css`, `C.css`, `*.html`) ; rendu : `bash docs/ui/maquettes/menus-v2/render.sh` (copie les polices de Roblox dans `fonts/`, non versionné).

### 3.1 Comparaison
| Critère | A | B | C |
|---|---|---|---|
| Raccord avec le HUD (médaillons cuir et laiton, planche 101) | Le meilleur : même cuir, même laiton, c'est « le carnet » | Bon (cuir, laiton, émail) mais plus sombre | Moyen : à plat, sans cuir ni laiton |
| Raccord avec l'histoire (carnet et plans de Steve, enveloppes) | Le meilleur | Bon (cabane, forfaits) | Moyen (plan des pistes) |
| Lisible à 2-3 m | Bon (pages claires, encre sombre) | Très bon pour les gros éléments ; textes sur bois à éviter (tout le texte long est sur papier) | Très bon (aplats, gros chiffres) |
| « Fait main », pas générique | Fort | Fort | Moyen (le style affiche est plus courant) |
| Coût Roblox (images à créer) | Moyen (≈ 18 images, un atlas) | Plus élevé (bois, émail, voyants, ardoise) | Faible (aplats faisables en UI) |
| Tient les 7 onglets de Ma station | Oui (onglets intercalaires) | Juste (flèches larges) | Juste (rubriques) |

## 4. Recommandation : direction A, « carnet de terrain de Steve »
Elle prolonge ce que le créateur aime déjà (le HUD du carnet) au lieu d'ajouter un 3e style, elle porte l'histoire (Steve tient ce carnet), et elle remplace le gabarit unique par des **objets différents selon leur rôle** : on lit la station comme on feuillette un carnet. Emprunts possibles à B si le créateur les aime : l'**ardoise** « Bulletin du jour » et les **forfaits poinçonnés** pour les étapes (collés dans le carnet).

### 4.1 Grammaire commune (5 menus)
- **Livre** : couverture de cuir surpiquée (bord 28 px de référence 1080p), 4 coins de laiton, titre doré embossé en Kalam en haut à gauche, **bouton Fermer** en haut à droite sur le cuir, barre d'aides de touches en bas sur le cuir (couleur fil).
- **Onglets intercalaires** : bandes de papier de teintes et hauteurs un peu différentes, l'active plus haute, reliée à la page, soulignée au crayon ; L1 / R1 (manette) ou flèches (clavier) de chaque côté.
- **Deux pages** : gauche = ce qui compte maintenant (la mission en cours, la note), droite = le reste ; pages lignées très pâles, marge rouge à gauche.
- **Un objet par rôle** (jamais deux fois le même cadre côte à côte) : chiffre clé = gros chiffre à l'encre entouré au crayon ; prix et forfaits = ticket scotché ; prochaine chose à faire = pense-bête ; mission secondaire = fiche bristol à trombone ; état = tampon (EN COURS, RÉUSSIE, NOUVEAU, REÇU) ; verrou = cadenas dessiné + raison au crayon ; progression = barre au crayon hachurée + nombre écrit.
- **Encres** : texte courant Builder Sans à l'encre (≥ 26 px à 1080p, 18 px de référence 720 au plus petit) ; titres et annotations en Kalam ; chiffres en Merriweather ; tampons en Special Elite. Jamais la couleur seule : chaque état a son mot (« à améliorer », « (fait) », « en cours »).
- **Majuscules** seulement dans les tampons. **Émojis** remplacés par de petits dessins au trait (flocon, étoile, cadenas, coche, enveloppe) teintés par `ImageColor3`.

### 4.2 Ma station et Quêtes
Comme les maquettes A. Onglets non maquettés :
- **Arbre** : les sapins dessinés au crayon sur la page de gauche (maillons = ronds à l'encre, acquis = remplis d'or), fiche de la compétence = fiche bristol à trombone sur la page de droite (« avant → après », « Tu verras », bouton Débloquer en laiton) ; points « ❄ 4 » sur un ticket scotché ; branches = onglets intercalaires secondaires sur le bord droit.
- **Équipe** : 3 fiches d'employé (cadre de photo dessiné avec l'initiale, nom, poste, « Niv. 2 »), qualités en pastilles au crayon qu'on noircit ; futurs métiers en fiches grisées « Bientôt » au tampon.
- **Chalet / Village** : 11 ou 25 cases dessinées à cocher (coche verte = acheté), prochains achats en tickets scotchés (prix, effet, « Prête : va sur la plaque ! »), « Montrer », « Déplacer » en boutons de laiton.
- **Styles** : échantillons collés (bois, pierre, peinture) avec leur état écrit dessous.
- **Souvenirs** : chaque souvenir collé dans un cadre photo avec sa légende manuscrite ; trouvailles d'argent en ticket de caisse (« +250,00 € · mission ») ; **Lettre** : une feuille de papier différente, bord haut déchiré, scotchée sur la page, signature en Kalam.

### 4.3 Carte
Le médaillon CARTE ouvre le carnet sur une **double page « Carte »** (même contenu que l'onglet Guide, qui y renvoie) :
- page de droite = la liste actuelle (nom, prix · état, distance, « Y aller » / « Retirer le repère », repère actif en pense-bête) ;
- page de gauche = **croquis de la vallée** au crayon (image de l'Art, 1024 × 768, dessinée d'après une vue de dessus) avec des **numéros** qui renvoient aux lignes de la liste et le repère actif en punaise rouge. Les positions viennent des plaques déjà répliquées (`PadGuide.List`) et d'un cadrage fixe de l'image : **ajout à valider par le créateur** (c'est une information nouvelle, la position) ; sans accord, la page de gauche montre seulement le croquis.

### 4.4 Construire
Le plateau reste **en bas** (le décor doit rester visible pour construire) : une **bande de papier épais sur une sangle de cuir**, cartes en fiches bristol scotchées (bâtiment, emplacement, plan), prix sur une **étiquette à ficelle** (vert « possible », papier « Encore 1 200 € », tampon « CONSTRUIT », gris « Bientôt »), « Conseillé » = cercle au crayon + flèche, compteur « 2 / 9 » écrit à la main, onglets Bâtir · Décor · Modèles en intercalaires au-dessus de la bande, bouton Fermer au bout de la sangle. Les plans de Steve gardent leurs vignettes (déjà des pages du carnet). Fait avec le Lead (fichier sous sa main, B6).

### 4.5 Cadeaux
Une page « calendrier » du carnet : **7 petits colis** en papier kraft ficelés, alignés et un peu décalés ; jour du jour soulevé avec un halo doré ; jours pris ouverts avec le tampon « REÇU ! » ; jour 7 = grand colis à cachet de cire « Grand cadeau » ; contenu dessiné sur l'étiquette du colis (billet vert, déco, Fête, Vitesse ; plus tard un objet comme le bonnet de Steve) ; « Série : n jours » en bâtons de comptage + chiffre ; « Prochain cadeau dans 5 h » au crayon. Boosts : 2 tickets « Fête ×2 » et « Vitesse » scotchés (« En réserve : 2 », « En cours · 3 min ») avec « Utiliser ». Boutons « Récupérer » (laiton) et « Plus tard ».

## 5. Règles techniques Roblox
### 5.1 Images (à demander à l'Art, art-blender-artist)
Un **atlas** `MET_UI_Carnet_Atlas.png` 1024 × 1024 (découpes par `ImageRectOffset` / `ImageRectSize`) + 3 grandes images. Toutes en PNG avec transparence, sans texte (le texte reste en `TextLabel` pour la traduction et la lisibilité).

| Image | Taille | Pose dans Roblox |
|---|---|---|
| Couverture de cuir surpiquée | 512 × 512 | `ScaleType.Slice`, `SliceCenter` 64-448 (coins et couture intacts) |
| Page de papier (gauche, ombre de reliure à droite) / page droite | 512 × 512 × 2 | `Slice`, centre 32-480 ; la pliure est dans l'image |
| Lignes du carnet (motif transparent) | 256 × 48 | `ScaleType.Tile`, `TileSize` 256 × 48, par-dessus la page |
| Coin de laiton | 96 × 96 (atlas) | `Rotation` 0 / 90 / 180 / 270 |
| Onglet intercalaire | 192 × 96 (atlas) | `Slice` ; 3 teintes par `ImageColor3` |
| Ruban adhésif (2 formes), trombone, punaise | ≤ 160 × 64 (atlas) | images simples, posées en biais |
| Ticket / forfait (bord perforé), pense-bête, fiche bristol | 256 × 128 / 256 × 256 (atlas) | `Slice` |
| Cadre de tampon (bord encré irrégulier) | 256 × 96 (atlas) | `Slice` ; texte Special Elite par-dessus, `ImageColor3` = couleur d'encre |
| Traits au crayon : cercle, souligné, vague, flèche, coche, case | 256 × 128 au plus (atlas) | teintés par `ImageColor3` (rouge, or d'encre, vert) |
| Barre au crayon : rail + hachures | 256 × 32 + 32 × 32 (atlas) | rail en `Slice`, remplissage en `Tile` |
| Petits dessins : flocon, enveloppe, cadenas, étoile pleine / vide, colis | 128 × 128 (atlas) | remplacent les émojis ❄ 🔒 ★ 🎁 |
| Croquis de la vallée (Carte) | 1024 × 768 | `ScaleType.Fit` |

**Budget** : 4 images de 512 à 1024 px chargées à l'ouverture du 1er menu (`ContentProvider:PreloadAsync` pendant le chargement), ≈ 6 Mo de mémoire de texture au plus ; aucun `ViewportFrame`, aucune vidéo. Tant que les images ne sont pas là, le kit garde les matières provisoires d'aujourd'hui (dégradés) : rien ne casse.

### 5.2 Construction
- Une brique `CarnetBook` (nouveau module de `src/client/UI/`, propriétaire ui-ux) : couverture, 2 pages, onglets intercalaires, bouton Fermer, barre d'aides, image de sélection, survol et sons ; `StationMenu`, `StoryJournal`, `DailyGift` l'utilisent à la place de `RefonteKit.Window` + `DressWindow`. Les vues d'onglet (`StationBoardView`…) gardent leurs données et leurs règles ; seule la mise en page change.
- Mise en page par `UIListLayout` / `UIPadding` dans chaque page (fini les positions en pixels fixes de `StationBoardView`), `AutomaticSize` pour les textes (+30 % de longueur prévue).
- **Rotations** (objets posés en biais) : seulement sur des objets **feuilles** ; jamais sur un `ScrollingFrame` ni un parent qui découpe (`ClipsDescendants` ne suit pas la rotation).
- Pas de `CanvasGroup` permanent (flou selon la qualité) : seulement le temps d'un fondu.
- Zone sûre : la fenêtre tient dans 1728 × 972 (5 % de marge) ; `ScreenInsets = CoreUISafeInsets`.

### 5.3 Manette (PS5 d'abord)
- `SelectionGroup` sur la fenêtre, `SelectionBehavior*` = Stop ; un élément choisi à l'ouverture de chaque onglet (comme aujourd'hui : « Damer la piste », 1re plaque du Guide, 1er nœud achetable…) ; `NextSelection*` corrigés entre les deux pages (droite de la page gauche → page droite).
- **Image de sélection** du carnet (`PlayerGui.SelectionImageObject`) : contour d'encre de 4 px + halo or `#FFD27A` + petite flèche de laiton à gauche ; visible sur le papier **et** sur le cuir (le contour or seul ne se voit pas sur le papier crème : 1,3:1).
- L1 / R1 onglets (boucle), L2 / R2 (Arbre) inchangés, Rond ferme, Triangle et Carré gardent leurs actions. Le bouton Fermer n'est pas dans le parcours de la croix (Rond suffit) : la sélection ne s'y coince jamais.

### 5.4 Bouton Fermer (demande du créateur, PC)
- Toujours visible, en haut à droite de chaque menu, sur le cuir : glyphe + « Fermer » ; ≥ 44 × 44 px réels (tactile).
- Glyphe selon `UserInputService.PreferredInput` (rafraîchi au changement) : manette = Rond (`GetImageForKeyCode(ButtonB)`), clavier = touche **Retour arrière**, tactile = croix dessinée seule.
- **Échap ne peut pas servir** : Roblox réserve Échap (et le bouton Options) à son propre menu, le jeu ne peut pas s'en servir pour fermer. La touche du clavier reste **Retour arrière** (déjà utilisée par le journal) ; le clic sur le bouton marche partout. À confirmer par le créateur (il a cité Échap).

### 5.5 Survol, pression, sons, mouvement
- **Survol souris** (`MouseEnter` / `MouseLeave`) = même aspect que la sélection manette : l'objet se soulève de 4 px, tourne de −0,6°, ombre plus longue, papier 6 % plus clair, en **0,08 s** (Quad Out) ; retour en 0,1 s. La souris déplace aussi `GuiService.SelectedObject` quand la manette n'est pas l'entrée principale (un seul état « focus », jamais vide).
- **Son de survol** : le « tic » `UiMove` existant à volume 0,12 (au lieu de 0,2), au plus une fois toutes les 80 ms, jamais sur un élément désactivé ; ouverture `UiOpen`, onglet `UiTab` (page qui tourne), validation `UiConfirm`, retour `UiBack`, fermeture `UiClose` (tous déjà dans `FeedbackSounds`).
- **Pression** : 0,06 s à 97 % puis retour ; refus : petite secousse + son `Refuse` + texte « Impossible : … ».
- **Ouverture** : le carnet monte de 24 px et apparaît en 0,18 s ; **onglet** : la page se replie en largeur (0,08 s) et se rouvre (0,1 s) ; un tampon qui vient d'être gagné (« RÉUSSIE ») s'imprime en 0,15 s (échelle 1,3 → 1).
- **Réduire les mouvements** (réglage Roblox) : tout apparaît directement, aucun pivot ni rebond ; les sons restent. Les animations utilisent le temps réel (`TweenService`), jamais le temps du jeu accéléré.
- DEC-103 : un peu de vie, pas plus : légère poussière de papier à l'ouverture (désactivée par Réduire les mouvements), rien qui boucle en permanence.

## 6. Ordre de travail proposé (après le choix du créateur)
| Étape | Qui | Heures d'agent |
|---|---|---|
| 1. Choix de la direction (et des emprunts à B) ; réponse sur Échap / Retour arrière ; accord ou non pour les numéros sur le croquis de la Carte | créateur | — |
| 2. Atlas et images du §5.1 (+ croquis de la vallée si accordé) | art-blender-artist | 4-6 |
| 3. Brique `CarnetBook` (livre, onglets, Fermer, sélection, survol, sons) + son de survol | ui-ux | 5 |
| 4. Quêtes (journal : le plus simple, lecture seule) | ui-ux | 4 |
| 5. Ma station : Station + Guide / Carte | ui-ux | 5 |
| 6. Cadeaux | ui-ux | 3 |
| 7. Ma station : Arbre, Équipe, Chalet, Village, Styles | ui-ux | 8 |
| 8. Construire (plateau) | ui-ux + lead-luau-developer | 5 |
| 9. Play du Studio Director (PC, console simulée, téléphone) puis test PS5 du créateur | Studio Director, créateur | — |
| **Total** | | **≈ 34-36 h** |

## 7. Propositions au Lead Luau (classées)
1. Survol : brancher `MouseEnter` → `GuiService.SelectedObject` dans le contrôleur des menus quand `PreferredInput` n'est pas la manette (un seul état de focus).
2. `Config/InputActions` : action « Fermer le menu » = ButtonB + Retour arrière pour toutes les fenêtres (aujourd'hui chaque écran l'écoute à sa façon).
3. `BuildTray` (sous sa main, B6) : étape 8 à faire ensemble, ou rendre le fichier à l'ui-ux.

## 8. Limites
- Maquettes en HTML / CSS : les matières sont simulées (bruit SVG) ; en jeu, elles viendront des images de l'Art. Les valeurs affichées sont des exemples (note 82, 12 450 €…).
- Polices : Kalam est rendue en graisse normale (le fichier gras n'est pas sur ce PC ; en jeu, Kalam Bold est disponible).
- Rien n'est vérifié en jeu ; la lisibilité à 2-3 m reste à confirmer sur la télé du créateur.

## 9. Règle anti-IA (retour du créateur, 2026-12-09) : pour tous les écrans
1. Une seule chose importante par page, en très grand ; le reste en petit, ou caché derrière la sélection (on ne montre que le détail de la ligne choisie).
2. Pas de cadre dans un cadre : on sépare par le vide, un trait de crayon ou une étiquette penchée, jamais par une boîte.
3. Une ligne par élément, 6 mots au plus ; aucun paragraphe dans un menu (les explications vont une fois dans l'aide du projecteur).
4. Un seul signe par donnée (étoiles, barre ou chiffre : un seul des trois) ; une icône plutôt qu'un mot quand c'est clair.
5. Formes de la DA : papier découpé, ticket, post-it, tampon, légèrement penchés (1 à 4°), pas de grille de rectangles.
6. Titre énorme et une seule couleur d'accent par écran : Ma station et Paramètres en laiton, Quêtes et Carte en rouge du tampon ou de la punaise, Cadeaux en vert ; le rouge d'alerte reste réservé aux alertes.
7. Mouvement (skill motion-design) : constantes partagées `MenuKit.Motion` (courbe signature Quint Out, sortie Quad In 40 % plus courte, durées 0,12 / 0,25 / 0,45 s) ; entrée en cascade `MenuKit.Cascade` (< 0,5 s au total) ; un seul élément qui respire au plus ; rien avec « Réduire les mouvements ».
8. Aucune fonction retirée : tout l'inventaire du §1 reste joignable (par la sélection, le survol ou le toucher).
