# Retours du test PS5 de Mathis (2026-12-19, partie neuve, version 894)

Retours transmis par le coordinateur (résumé, sans capture ni vidéo). Réponses de Mathis du 19/12 (17 h 05, transmises par le coordinateur) en bas de page.
Preuves : essai du studio sur le profil d'essai 202 (Play dans MET_Sandbox), et lecture du code.

## Ce qui a plu
- Sons et vibrations dans les menus (« super »). « Tellement mieux avec les nouveaux sons. »
- La musique : bon volume, « nickel ».
- Les pas qui ramènent à la tâche.
- Le rythme ne paraît pas trop lent.

## Bugs et corrections proposées

| # | Retour | Cause | Statut de la cause | Correction proposée |
|---|---|---|---|---|
| 1 | 2e pause de Léa : 3 forfaits servis, rien en plus | Dans l'essai, les 75 € sont bien versés au retour de Léa (3 forfaits tamponnés, puis +75). Mais ils s'affichent comme une vente normale de Léa (un forfait valait 71 €), sans bruit de caisse. Et au-delà de 1 000 € le solde est arrondi : 1,7 K peut ne pas bouger. | Vu en jeu dans l'essai. Pour SA partie : probable, pas prouvé (forfaits tamponnés après les 15 s = pas de bonus). | Message à part « Léa te remercie : +75 € », avec le bruit de caisse. Montant inchangé. |
| 2 | 1re pause de Léa pendant un coffre | La pause suit une horloge du serveur (15 s) qui ne sait pas qu'un coffre est ouvert. Une ouverture Légendaire dure environ 16 s : la pause peut y passer en entier. | Lu dans le code | La pause attend la fin du coffre, plus quelques secondes. |
| 3 | Lumière moche sur le joueur juste après le coffre Légendaire | Ce n'est PAS la grotte (première lecture fausse) : c'est la colonne de lumière posée sur le personnage pendant 4 s (`UI/RarityBeam`) : deux bandes plates de 140 studs et une lampe forte qui jaunit la neige et le visage. | Vu en jeu | Plus de colonne : deux rubans dorés, petites étoiles, lampe douce. Image `lumiere-joueur-legendaire-avant-apres-2026-12-19.jpg` ; oui de Mathis (17 h 18), mise dans le jeu de test. |
| 4 | Le téléski « éternue » en redémarrant | La consigne donnée au générateur demandait un moteur qui « tousse deux fois » (`elevenlabs_boulon_sfx.py`). | Très probable (consigne retrouvée) ; le studio n'entend pas les sons | Deux nouveaux sons sans toux, `teleski_A.mp3` et `teleski_B.mp3` (`assets/audio/candidats/boulon-elevenlabs/`), à écouter ; rien d'envoyé. |
| 5 | Pas d'annonce du soir orangé | Volontaire dans le code : bandeau et messages du soir coupés pendant la boucle du début (`EveningBadge.handsOnLoop`). De plus, le soir orangé n'a jamais de message, seulement un bandeau. | Lu dans le code | Ne rien corriger maintenant : à faire avec le nouveau style. |
| 6 | Montant du haut dans l'ancienne police | Police Merriweather, celle des chiffres du carnet ; les titres sont en Kalam (manuscrite). | Relevé en jeu | Choix de style, à faire avec le nouveau style. |
| 7 | Coin PC cubique, objets qui flottent | Meubles provisoires. | Non vérifié | À revoir ensemble avec la place du PC. |

## À discuter (ne rien coder)
- Premières pauses de Léa plus longues (idée de Mathis).
- Clients un peu lents au début : 6 sur 20 vers 2 min, avec 220 €. Ne rien changer pour l'instant.
- Entre la piste et Léa, puis jusqu'à 12-13 min : même boucle, risque que des joueurs lâchent. Montrer une autre mécanique ou un menu (petites tâches, arbre, nouveau bâtiment ?).
- Comptoir vide : carré pour passer en 1re personne et attendre le client, rond pour sortir ?, en gardant les animations actuelles.
- Garder ou non les €/s affichés (5 €/s sans voir l'argent monter, ou 57 €/s).
- Améliorations de Léa (« forfait plus cher ») trop rapides et pas chères ; beaucoup plus de niveaux, avec les améliorations de chaque poste. Économie gelée (DEC-191).
- Bâtiments qui vont avec la piste verte, et ceux de la bleue.
- Coin PC petit au début, qui grandit, puis PC dans le grand chalet.
- Place de l'hôtel.
- Petits bruits dans la cinématique (Marcel tend la clé) : pas urgent.

## Noté
- Le « gamin au forfait » est apparu : simple constat, pas classé.

## Réponses de Mathis (19/12, 17 h 05)
**Fait dans le jeu de test (essai 203, 0 échec aux tests unitaires), pas publié :**
- Bug 1 : message « Léa te remercie : +75 € » et bruit de caisse au retour de Léa (message vu en jeu ; bruit branché, pas écouté). Cause complète : une vente de Léa au même instant écrasait l'annonce du bonus.
- Bug 2 : la pause attend la fermeture du coffre, puis 5 s (mesuré : coffre fermé à 35,8 s, pause à 40,8 s). Une pause déjà commencée sans client tamponné est annulée et repoussée de même ; 3 min d'attente au plus si l'appareil ne répond pas.

**Décidé, à coder plus tard :**
- Trou du début (A + C) : vers 3 min, menu Objectifs du chapitre 1 ; vers 4 min, petite tâche à la clé, facultative ; Léa avancée vers 8 min.
- Comptoir vide (A) : carré passe en vue fixe pour attendre le client, sortie automatique après le tampon, rond pour sortir.
- €/s : affichés seulement quand l'argent rentre tout seul grâce aux employés ; le compteur monte alors en continu.
- Bâtiments en double avec leur employé : après le palier vert.

**Ajouté à 17 h 18 (transmis par le coordinateur), à coder plus tard :**
- Léa : 5 améliorations toutes différentes, dont l'uniforme et une 2e caisse (une 2e employée, elle-même améliorable). La compétence « guichet double » de l'arbre sera remplacée plus tard.
- Bâtiments : à chaque palier, 1 nouveau bâtiment et 1 copie d'un bâtiment déjà connu. Vert : guichet, location, buvette. L'hôtel arrive avec la bleue.
- Coin PC : il reste au même endroit et s'embellit palier par palier jusqu'à une forme finale ; forme ultime : un super PC dans le grand chalet.
- Son du téléski : B choisi par Mathis, envoyé et branché (19/12 au soir).
