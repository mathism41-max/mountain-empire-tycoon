# Test PS5 : les premières minutes de Mountain Empire

QA, 2026-12-07 · Pour : le créateur, à la manette PS5 · À faire **seulement quand le Studio te dit « c'est prêt »** (vérifications du Studio : `docs/reports/qa-plan-refonte-2026-12-07.md`).

## Comment me renvoyer les résultats
1. Garde ton téléphone à côté de toi, appareil photo prêt.
2. Si une ligne ne se passe **pas** comme c'est écrit : prends **tout de suite** une photo de la télé avec ton téléphone (avant que l'image change).
3. Envoie la photo dans la conversation avec le Studio, avec le **numéro de la ligne** : par exemple « L23 : le prix est coupé ».
4. Une phrase suffit : ce que tu as vu, ou ce qui t'a gêné.
5. Les lignes marquées **PHOTO** : prends la photo même si tout va bien.
6. À la fin, envoie le résumé : « Tout OK sauf L12, L23 » + les chiffres demandés (les `___`).

## Avant de commencer
- Durée : **environ 25 minutes** sans pause. Le carnet d'Émile arrive vers la **13e minute de jeu**, pas avant : c'est normal.
- Assieds-toi à ta place habituelle devant la télé. Manette chargée. Ni clavier, ni souris.
- Lance le jeu avec le **lien de test** que le Studio t'a donné (pas le jeu public).
- Ton profil de test a été remis à zéro. Si tu dois arrêter avant la fin, note le numéro de ligne : on te remettra à zéro (sinon la cinématique du début ne se rejoue plus).
- Si tu ne sais pas quoi faire pendant plus d'1 minute : écris « bloqué » sur la ligne et passe à la suivante. Être perdu, c'est une information précieuse.
- Noms des touches : **Croix**, **Rond**, **Carré**, **Triangle** ; **L1 / R1** = petites gâchettes du haut ; **L3 / R3** = enfoncer le stick gauche / droit ; **flèches** = la croix de 4 flèches à gauche de la manette.

## A. Lancement
- **L1** [ ] Lance le jeu depuis le lien de test. *Tu dois voir :* après le chargement, une cinématique démarre toute seule (nuit, tempête de neige).
- **L2** [ ] Lance le chronomètre de ton téléphone dès que la cinématique commence.

## B. Cinématique d'ouverture (8 secondes) : ne touche à rien, regarde jusqu'au bout
- **L3** [ ] *Tu dois voir :* un vieil homme de dos (écharpe rouge) ferme un rideau dans la nuit, et la phrase « Il y a trente ans, Émile a fermé sa station. »
- **L4** [ ] *Tu dois voir :* une lumière bleue s'allume au sommet de la montagne. Un seul flash, bleu, jamais blanc.
- **L5** [ ] *Tu dois voir :* le jour, la phrase « Aujourd'hui, elle est à toi. », et un homme avec une lanterne qui tend une lettre.
- **L6** [ ] *Tu dois voir :* trois mots l'un après l'autre : « Achète ! », « Construis ! », « Encaisse ! ».
- **L7** [ ] *Tu dois voir :* la caméra descend en tournant sur ton personnage, et le titre « Mountain Empire Tycoon » apparaît.
- **L8** [ ] **PHOTO** dès que tu as la main. *Tu dois voir :* l'image passe au jeu sans saut ; devant toi, une plaque en bois avec une lanterne allumée, et des empreintes bleues lumineuses de tes pieds jusqu'à elle.
- **L9** [ ] Rien ne t'a fait mal aux yeux. Le rythme : trop rapide / bien / trop lent ? `___` · L'histoire en une phrase, avec tes mots : `___`

(Le bouton **Rond** pour passer une cinématique est testé à la fin, ligne L85.)

## C. L'écran de jeu : ne bouge pas encore
- **L10** [ ] Depuis ta place : tu lis sans effort le solde en bas à gauche, « 180,00 € ».
- **L11** [ ] En haut au centre : une barre « Réveil de la station » avec un compteur (par exemple « 0 / 43 ») et un petit carnet avec un cadenas au bout.
- **L12** [ ] Sous cette barre : le prochain achat et son prix (par exemple « Rouvrir la piste d'Émile · 71,60 € »).
- **L13** [ ] À gauche : une colonne de 4 icônes (cadeau, carnet, sapin, roue dentée), chacune avec un petit dessin de flèche dans son coin.
- **L14** [ ] **PHOTO** du haut de l'écran. En haut à droite : les étoiles, et juste dessous le niveau. Le niveau ne touche pas la barre « Réveil de la station ».
- **L15** [ ] À droite, sous le niveau : les tuiles des boosts (pièce, chaussure), alignées sur le même bord droit que les étoiles. Leur texte tient sur une seule ligne (« Gratuit ×1 », « Jour 2 » ou « Dans 19 h »).
- **L16** [ ] **PHOTO** de tout l'écran, prise à **1 mètre de la télé**. Aucun texte ni icône n'est coupé par le bord ; il reste une petite bande vide tout autour. Puis retourne à ta place.
- **L17** [ ] En bas à droite : rien (pas encore de bouton « Construire »).

## D. Les plaques d'Émile (acheter en marchant)
- **L18** [ ] Suis les empreintes bleues jusqu'à la plaque. *Tu dois voir :* au-dessus, un panneau avec le nom et le prix (71,60 €) lisibles depuis ta place, et un anneau vert autour de la plaque.
- **L19** [ ] Monte sur la plaque et reste immobile. *Tu dois voir :* « Reste dessus… », puis après une demi-seconde l'achat : la plaque s'enfonce, la piste apparaît, un son, la manette vibre.
- **L20** [ ] Regarde le solde : il a baissé **une seule fois**. Solde : `___` (attendu : 108,40 €).
- **L21** [ ] Reste immobile 5 secondes. Si une nouvelle plaque apparaît sous tes pieds, rien ne s'achète tout seul.

## E. Cadeau du jour (il arrive tout seul après ton premier achat)
- **L22** [ ] **PHOTO**. Quelques secondes après ton premier achat, une fenêtre « Cadeau du jour » s'ouvre toute seule : 7 cartes, le Jour 1 est soulevé, le Jour 7 est doré.
- **L23** [ ] Appuie sur **Croix**. *Tu dois voir :* la carte s'ouvre, des pièces volent vers le solde, le solde monte. Gain : `___ €`
- **L24** [ ] Si la fenêtre est encore ouverte, appuie sur **Rond**. *Tu dois voir :* elle se ferme et tu peux bouger.
- **L25** [ ] Appuie sur la **flèche droite**. *Tu dois voir :* la fenêtre du cadeau revient, le Jour 1 est coché, « Prochain cadeau dans … ». Appuie sur **Rond** pour fermer.

## F. Encore des plaques
- **L26** [ ] Suis les empreintes vers la plaque suivante (téléski, 100 €). Arrête-toi juste **devant** elle, sans monter dessus. *Tu dois voir :* en bas au centre, « Carré : Acheter » avec le dessin de la touche.
- **L27** [ ] Appuie une fois sur **Carré**. *Tu dois voir :* l'achat se fait tout de suite ; un message court (ou une courte scène) annonce que la station est ouverte.
- **L28** [ ] Continue jusqu'à voir **deux plaques en même temps** (une grande et une petite). Vrai / faux : `___`
- **L29** [ ] Tourne la caméra pour mettre la prochaine plaque derrière toi. *Tu dois voir :* une flèche bleue au bord de l'écran qui pointe vers elle.
- **L30** [ ] Trouve une plaque dont le prix est gris avec « encore … s » (trop chère). Monte dessus. *Tu dois voir :* rien ne s'achète ; l'anneau se remplit d'or petit à petit.
- **L31** [ ] Sur cette plaque trop chère, appuie sur **Carré**. *Tu dois voir :* le prix tremble, deux notes graves, « Encore … € », et le solde ne bouge pas.

## G. Le guichet (vers 1 minute de jeu)
- **L32** [ ] Un premier skieur arrive au comptoir du guichet, avec une bulle au-dessus de lui (ce qu'il veut et le prix). Les empreintes t'y mènent.
- **L33** [ ] Va derrière le comptoir, sur le tapis marqué d'une empreinte bleue. *Tu dois voir :* en bas au centre, en grand, « Carré : Encaisser ».
- **L34** [ ] Appuie une fois sur **Carré**. *Tu dois voir :* une pièce saute vers le solde, un « +… € » doré, un son de caisse, une petite vibration. Gain : `___ €`
- **L35** [ ] Quand plusieurs skieurs attendent, appuie vite sur **Carré** plusieurs fois. *Tu dois voir :* un client servi par pression, jamais deux pièces pour une pression.
- **L36** [ ] Quand plus personne n'attend au comptoir, appuie sur **Carré**. *Tu dois voir :* rien, aucun son.
- **L37** [ ] Éloigne-toi du comptoir 20 secondes. *Tu dois voir :* les clients attendent (bulle « … »), aucun ne repart fâché.
- **L38** [ ] Plus tard, achète la plaque « Embaucher Léa ». *Tu dois voir :* Léa arrive et encaisse à ta place ; « Encaisser » ne s'affiche plus. Chrono : `___`

## H. Le Réveil de la station, jusqu'au carnet d'Émile
- **L39** [ ] Continue d'acheter en suivant les empreintes. À chaque achat, la barre « Réveil de la station » avance.
- **L40** [ ] Une fois, reste 15 secondes sans rien acheter alors qu'une plaque est verte. *Tu dois voir :* les empreintes brillent plus fort, avec un petit son.
- **L41** [ ] Appuie sur **Triangle**. *Tu dois voir :* rien ne s'ouvre (pas de menu de construction avant le carnet).
- **L42** [ ] **PHOTO** du panneau d'une plaque de banc ou de crêpes. On y voit un vrai dessin, pas un rectangle vide.
- **L43** [ ] As-tu été perdu à un moment (plus de 20 secondes sans savoir quoi faire) ? Où : `___`
- **L44** [ ] La plaque « Le carnet de plans d'Émile » apparaît (gratuite). Chrono : `___`

## I. La cinématique du carnet (8 secondes) : regarde jusqu'au bout
- **L45** [ ] Monte sur la plaque du carnet. *Tu dois voir :* l'homme à la lanterne dénoue un cordon rouge et ouvre un grand carnet ; des pages au crayon défilent.
- **L46** [ ] *Tu dois voir :* sur la page, une phrase écrite à la main qui dit que chaque bâtiment a plusieurs emplacements, et que c'est à toi de choisir.
- **L47** [ ] **PHOTO**. Vue d'en haut de la vallée : des contours bleus se dessinent au sol, en 3 groupes. Aucun contour sur le guichet, la buvette ni le vieux télésiège.
- **L48** [ ] **PHOTO**. Retour derrière ton personnage, sans saut. *Tu dois voir :* « Nouveaux emplacements… » en haut, et en bas à droite une tuile marteau « Construire » avec le dessin de **Triangle** et une pastille « Nouveau ».
- **L49** [ ] Les contours bleus restent au sol un moment (jusqu'à 1 minute).
- **L50** [ ] Sur des places libres, des plaques carrées sortent de la neige, avec au centre un petit pupitre et une feuille bleue. Panneau : « Construire ici · dès … € ».
- **L51** [ ] Appuie sur la **flèche gauche** (journal). *Tu dois voir :* le chapitre 2 « Les premiers clients » est le chapitre en cours. Appuie sur **Rond**.

## J. Construire (le menu Triangle)
Il te faut environ **60 €** pour la ligne L58. Si un prix est gris (« encore … »), attends qu'il passe au vert.
- **L52** [ ] **PHOTO**. Appuie sur **Triangle**. *Tu dois voir :* un plateau en bas de l'écran, 3 onglets (Bâtir · Pistes · Décor), « Bâtir » actif, et la première carte « Point photo » avec un ruban « Conseillé ». Au plus 4 cartes visibles.
- **L53** [ ] Appuie plusieurs fois sur la **flèche droite**. *Tu dois voir :* la sélection passe de carte en carte et revient au début après la dernière. Une seule carte a un cadenas (« Bientôt »).
- **L54** [ ] Appuie 3 fois sur **R1**. *Tu dois voir :* Pistes, puis Décor, puis retour à Bâtir.
- **L55** [ ] Appuie sur **Rond**. *Tu dois voir :* le plateau se ferme.
- **L56** [ ] **PHOTO**. Appuie sur **Triangle**, puis sur **Croix**. *Tu dois voir :* la caméra monte au-dessus de la vallée ; les places libres ont un grand numéro (1, 2, 3, 4) ; le n° 1 est mis en avant avec un bâtiment fantôme bleu dedans ; en bas : « Place 1 / 4 ». Le n° 1 est-il la place la plus proche du guichet ? `___`
- **L57** [ ] Appuie plusieurs fois sur la **flèche droite**, puis **Rond** deux fois. *Tu dois voir :* la caméra glisse d'une place à l'autre, revient au n° 1 après la dernière ; puis le menu se ferme sans rien construire, le solde ne bouge pas.
- **L58** [ ] Compte tes pressions : **Triangle**, **Croix**, **Croix**, rien d'autre. *Tu dois voir :* le point photo sort de la neige, « Point photo construit ! », le menu se ferme. Solde avant : `___` · après : `___` (attendu : 60 € de moins).
- **L59** [ ] Marche sur une plaque à pupitre (« Construire ici »). *Tu dois voir :* rien ne s'achète ; en bas, « Carré : Construire ici ».
- **L60** [ ] Appuie sur **Carré**, puis sur **Croix** (2 pressions). *Tu dois voir :* une petite fenêtre avec 1 à 3 cartes, puis l'objet se construit sur cette plaque. (Pas assez d'argent : le prix tremble et « Encore … € », c'est normal.)
- **L61** [ ] Appuie sur **Triangle**, va avec les flèches jusqu'à la carte de la location (« Construit · Déplacer · gratuit »), appuie sur **Croix**. *Tu dois voir :* la place actuelle est grise et marquée « Ici ».
- **L62** [ ] Choisis une autre place avec les flèches, appuie sur **Croix**. *Tu dois voir :* la location change de place. Solde avant : `___` · après : `___` (attendu : identique).
- **L63** [ ] Appuie sur **Triangle**, **L1** (Décor), **Croix**. *Tu dois voir :* le plateau se replie, un décor fantôme devant ton personnage, la zone permise en bleu pâle au sol, les chemins en pointillés.
- **L64** [ ] Avance le fantôme sur un chemin en pointillés. *Tu dois voir :* il devient rouge, avec un mot au-dessus (« Sur une allée »).
- **L65** [ ] Appuie sur **L1** puis **R1**. *Tu dois voir :* le décor tourne d'un huitième de tour à chaque pression.
- **L66** [ ] Sur la neige libre, appuie 2 fois sur **Croix**. *Tu dois voir :* deux décors posés, tu restes en pose, « Posés : 2 ». Puis **Rond** deux fois pour fermer.
- **L67** [ ] **PHOTO**. Appuie sur **Triangle**, **R1** (Pistes), **Croix** sur « Nouvelle piste » (si elle a un cadenas : prends « Piste 1 · Retracer »). *Tu dois voir :* 3 rubans « Court · Conseillé · Long », « Conseillé » choisi au milieu.
- **L68** [ ] Lis l'étiquette de chaque ruban : nom, couleur écrite en mot, petit symbole, longueur, prix. Tout est lisible depuis ta place.
- **L69** [ ] Appuie sur **flèche gauche** puis **flèche droite**. *Tu dois voir :* le ruban choisi change ; la liste s'arrête aux bouts (elle ne boucle pas).
- **L70** [ ] Appuie sur **Carré** (Modifier), puis pousse le **stick gauche** loin sur le côté. *Tu dois voir :* des virages numérotés ; le virage choisi bouge, la piste se redessine, le prix change ; trop loin, le message « Virage ramené dans le couloir ».
- **L71** [ ] Appuie sur **Croix** pour tracer (ou **Rond** plusieurs fois si tu ne veux pas dépenser). *Tu dois voir :* la piste est tracée et le solde baisse du prix affiché.

## K. Planche des icônes (seulement dans le jeu de test)
- **L72** [ ] Enfonce **les deux sticks en même temps** (L3 + R3). **PHOTO** de toute la grille (plusieurs photos si besoin). *Tu dois voir :* toutes les icônes avec leur nom.
- **L73** [ ] Cherche un rectangle vide, un carré blanc ou un point d'interrogation à la place d'un dessin. Noms concernés : `___` (regarde bien le flocon, le cadenas et la coche).
- **L74** [ ] Enfonce encore L3 + R3. *Tu dois voir :* la grille se ferme.

## L. Paramètres
- **L75** [ ] Appuie sur la **flèche bas**. Dans « Taille de l'interface », choisis « Télévision », puis ferme avec **Rond**. **PHOTO**. *Tu dois voir :* tout est un peu plus grand ; rien n'est coupé ; en haut à droite, rien ne se chevauche. Puis remets « Auto ».
- **L76** [ ] Dans les Paramètres, mets « Réduire les secousses » sur Oui (c'est le réglage « moins de mouvements » du jeu). Ferme. Appuie sur **Triangle**, **Croix**. *Tu dois voir :* la caméra **saute** directement à la vue d'en haut, sans glisser ; les empreintes et la flèche au-dessus des plaques ne bougent plus. **Rond** deux fois, puis remets « Réduire les secousses » sur Non.
- **L77** [ ] Dans les Paramètres, mets « Cinématiques » sur « Désactivées ». Ferme.

## M. Sauvegarde : quitter et revenir
- **L78** [ ] **PHOTO** de ta station depuis ta position. Note : solde `___` · étoiles `___` · niveau `___`
- **L79** [ ] Quitte le jeu (touche PS, puis fermer). Attends 1 minute.
- **L80** [ ] Relance depuis le même lien. *Tu dois voir :* **aucune** cinématique ; tu as la main tout de suite (au plus un fondu depuis le noir).
- **L81** [ ] *Tu dois voir :* le même solde (à quelques euros près), les mêmes étoiles et le même niveau.
- **L82** [ ] *Tu dois voir :* le point photo, l'objet de la plaque, la location à sa nouvelle place, les décors et la piste, tous au même endroit ; la fenêtre du cadeau ne se rouvre pas.
- **L83** [ ] Appuie sur **Triangle**. *Tu dois voir :* le menu de construction s'ouvre (pas de retour au début du jeu). **Rond**.
- **L84** [ ] Dans les Paramètres, remets « Cinématiques » sur « Complètes ». Quitte le jeu, puis relance-le.
- **L85** [ ] *Tu dois voir :* une courte cinématique de retour, avec en bas à droite le dessin de **Rond** et « Passer ». Après 1 seconde, appuie sur **Rond**. *Tu dois voir :* elle s'arrête en douceur et tu as la main.

## Pour finir
- **L86** [ ] Note globale sur 5 : `___` · Ton moment préféré : `___` · Le moment le plus pénible : `___`
- **L87** [ ] Envoie au Studio tes photos et ton résumé (voir « Comment me renvoyer les résultats »).
