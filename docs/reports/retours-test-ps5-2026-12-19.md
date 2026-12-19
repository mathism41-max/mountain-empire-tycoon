# Retours du test PS5 de Mathis (2026-12-19, partie neuve, version 894)

Retours transmis par le coordinateur (résumé, sans capture ni vidéo). Rien n'est corrigé : les corrections attendent le oui de Mathis.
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
| 3 | Lumière moche à l'ouverture du coffre Légendaire | Toute la grotte devient jaune vif, les ombres virent au vert, le bord du socle est presque blanc. | Vu en jeu (`coffre-legendaire-lumiere-avant-2026-12-19.jpg`) | Grotte sombre et bleutée, or chaud seulement autour du coffre et de l'objet. Image avant/après à valider. |
| 4 | Le téléski « éternue » en redémarrant | Son `Moteur` (`Config/RepairLift`), fichier de 3 s joué une fois au redémarrage. | Probable : c'est le son de ce moment, pas réécouté à l'oreille | Nouveau son de moteur qui démarre doucement, à écouter avant tout envoi. Crédits ElevenLabs presque épuisés (214 au dernier relevé). |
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
