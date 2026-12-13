# Retours du test des amis — 12/12 après-midi (environ 1 h de jeu, PS5)

Ces retours viennent de Mathis, à l'oral ; ils seront complétés par le formulaire.
Tri : **B** = vrai bug, corrigé directement (règle du 11/12) ; **M** = changement à trancher avec Mathis.

## Économie (priorité n° 1, DEC-169)
- M : les améliorations ne se sentent pas, aucun effet satisfaisant ni gain de €/s visible. Réponse prévue : courbe A' et achats qui multiplient la recette.
- B/M : les €/s plafonnent vers 6 000 €/s après environ 1 h (station pleine à 80 skieurs).

## Bugs
- B : collisions. On traverse les toits, les bâtiments, le bus… presque tout.
- B : guide sur écran gris. Seule la Croix fait avancer : la touche affichée (par ex. flèche droite) doit marcher.
- B : arbre de compétences. En appuyant vite sur Croix, on rate l'animation ; elle doit toujours se jouer jusqu'au bout.
- B : motoneige. Elle s'arrête d'un coup en remontant les pistes (à reproduire) ; on ne sait ni la sortir (Rond) ni la ressortir.
- B : skis (déjà notés). Plus lents sur le plat qu'à pied avec « Vitesse ×2 » ; impossible de déchausser en mouvement ; case main.

## Interface (avec ui-ux)
- M : typographie de l'interface à changer.
- M : écran de conduite de la motoneige trop gros.
- M : amélioration d'apparence des bâtiments (niveau 2 → 3) peu visible et pas intuitive, bouton orangé ou beige, rien n'indique qu'on peut améliorer.
- M : les nouveaux joueurs se perdent dans les menus ; il faut plus simple et plus guidé.
- B/M : le bouton du menu Histoire, tout en bas, se voit à peine.
- B : guidage manquant au déblocage de la motoneige (phrase de Marcel avec la touche).

## Contenu et ressenti
- M : village du haut trop vide. Il faut que le joueur puisse le remplir plus vite pour corriger cette impression.
- M : animation d'ouverture du coffre encore monotone (les coffres sont très appréciés).
- M : moments à filmer (DEC-167), à détailler ensemble.
- M : PNJ, beaucoup de pistes (le bar et les PNJ les ont fait rire).
- M : liste d'idées des amis, à voir avec Mathis et dans le formulaire.

## Points positifs
Les coffres, les PNJ, le bar.

# Test solo de Mathis — 12/12 vers 22 h (partie neuve, 20 min, version publiée ce soir)

## Économie (décisions de Mathis)
- **Objectif :** €/s à 17 min = 800, alors que Mathis veut **au moins 10 000 €/s à 17 min**, avec des achats remboursés en 2 à 4 min. C'est l'entrée du plan d'économie revu (DEC-169 et DEC-171).
- **Réglage :** un creux vers 3 min.
- **Réglage :** encaisser avec Carré prend trop de temps.
- **Réglage :** les plaques achètent tout de suite. Il faut un temps minimum sur la plaque.

## Bugs
- **B grave :** un coffre légendaire a débloqué la motoneige chromée, mais elle n'a pas été reçue ni rendue accessible.
- **B :** sur le guide en écran gris, R3 (carte) ne marche pas ; Croix est obligatoire. Même cause que la touche du guide (diagnostic du 12/12).
- **B :** la mise en grisé des quêtes ne marche pas bien.
- **B :** impossible de passer la cinématique de l'arbre.
- **B :** la plaque de Léa (7 000 €) n'est pas achetable, puis le devient.
- **B :** la caisse à pièces est posée à côté de la caissière.
- **B :** dans la cinématique, le calendrier ou panneau traverse le toit, et des lumières flottent sans poteaux.
- **B :** des skieurs bloquent l'inspection de la clé.
- **B/M :** on construit le casier à skis sans savoir où il apparaît.

## Interface (décisions de Mathis, avec ui-ux)
- Les images des plans dans Construire ne correspondent pas au résultat. Montrer le vrai résultat, voire une petite vidéo.
- L'onglet Équipe n'est jamais présenté. Le mot « aimabilité » est incompréhensible.
- Niveaux des bâtiments : afficher le gain en €/s, pas « +5 patience ». Montrer le gain en €/s avant chaque amélioration.
- Mettre en valeur en bleu ce qui fait avancer, comme le panneau d'entrée.
- Poser un petit carré « Améliorer » devant chaque bâtiment, comme la buvette de Steve, à la place du bouton flottant sur l'arche et de l'écran de la clôture qui s'ouvre de loin.
- Le menu de vitesse ne sert à rien : le déplacer dans l'arbre de compétences.
- Même après 1 h, les joueurs ouvrent tous les menus avant de trouver le bon.

## Contenu et ressenti
- La zone du village est trop vide.
- D'après les potes, la musique endort trop.
- Idée : des bulles drôles des PNJ face à la dameuse.

## Points positifs
- L'ordre de découverte des menus (Quêtes, puis Carte) est parfait.
- Le début est plus cohérent.
- La cinématique est émouvante.
- Les potes sont accros aux coffres.

## Vitesse et véhicules (Mathis, 22 h 27 ; à confirmer avec lui avant de coder les gros points)
1. **Vitesse à pied :** de petites améliorations modestes dans l'arbre de compétences, sans « Lamborghini » à pied. Retirer le bouton ×2 de test.
2. **Bonus météo « vent arrière » :** idée validée, pour plus tard.
3. **Pas de boost de vitesse donné seul** en cadeau. Certains objets de coffre peuvent apporter un bonus.
4. **Les véhicules sont LE moyen d'aller vite**, avec une vitesse nettement plus grande selon la rareté (Légendaire rapide, Divin très rapide). Même principe pour les skis, trop lents aujourd'hui. Motoneige accessible plus tôt.
5. **À la sortie d'un coffre**, un message clair : « X ajouté ! Appuie sur … pour l'utiliser ». Ou bien l'objet va directement dans la barre, avec un bouton « Essayer ».
6. **Montrer que des skis et véhicules plus rapides existent :** vitesses par rareté visibles dans le coffre, ou un PNJ qui passe très vite.

Principe de Mathis : un ajout que personne ne découvre ne sert à rien.

## Catalogue des coffres et ressenti (Mathis, 22 h 31)
- **Catalogue consultable** des objets à gagner. Il ne s'affiche qu'une fois la mécanique des coffres comprise : au début, la découverte à l'aveugle reste normale. Le but : que le joueur se dise « je veux cet objet » et se fixe un objectif. Mathis y voit un levier de temps de jeu.
  - **Existant** (à vérifier en jeu) : la Collection est prévue comme stock (DEC-097), l'historique des 20 dernières ouvertures existe (ChestHistory, depuis le menu des coffres), et la liste de lancement compte environ 47 objets (DEC-153). Je n'ai pas trouvé d'écran catalogue dans le code.
  - **Version la plus simple proposée :** un bouton « Contenu » dans le menu des coffres (ChestPicker). Il montre, par rareté, les objets de ce coffre : silhouette si l'objet n'est pas obtenu, ce qu'il fait (par exemple la vitesse de la motoneige), et les chances.
- **Village de départ :** « fait peine à voir ». À débattre avec Mathis, avec la zone du village trop vide.
- **Neige jugée peu réaliste** par un adulte qui passait devant l'écran. Piste : matériau et éclairage de la neige.
- **Traces de pas : à GARDER absolument.** Les joueurs s'amusent avec, l'un d'eux faisait des 8.
- **Construction :** on a d'abord fait un menu libre, puis on l'a restreint. Mathis pense que c'est bien, mais des retouches viendront avec le village. Objectif de fond : un jeu qui « crée de la créativité » et donne de vrais buts au-delà des plaques.

## Carte sur le pavé tactile (Mathis, 22 h 44)
- Mathis veut ouvrir la carte avec le clic du pavé tactile de la PS5, comme dans la plupart des jeux. Aujourd'hui elle est sur R3, jugé désagréable.
- À vérifier sur sa PS5 : Roblox transmet-il cet appui au jeu ? Il arrive probablement comme ButtonSelect, peut-être gardé par Roblox pour la navigation des menus. Si ce n'est pas possible, proposer une flèche de la croix directionnelle.
- Corriger au passage le guide sur écran gris, qui refuse la touche de la carte (même cause que la touche du guide, voir le diagnostic).

## Schéma complet manette et menus (Mathis, 22 h 47) : à préparer pour validation en une fois
- Faire un tableau unique de la manette PS5 et des menus : qui fait quoi, conflits, propositions. Mathis valide tout d'un coup.
- **Contraintes de Mathis :**
  - la carte sur le pavé tactile si c'est possible, sinon ailleurs que sur R3 ;
  - les gâchettes lui semblent plus intuitives que les flèches, mais R2 et L2 sont déjà prises par les skis et la motoneige ;
  - **ne pas trop regrouper les onglets**, le menu fusionné est trop long et on s'y perd ;
  - après 1 h, ses potes se trompent encore de menu et ont eu besoin de lui pour avancer.
- **Objectif :** chaque action importante se trouve seule, en un appui.

## Grand chalet, étape 6 sur 11 (capture d'un pote, 13/12 0 h)
- Capture : `grand-chalet-etape6-2026-12-12.jpg`. Le haut du chalet est une énorme boîte de bardage bois, plate et sans toit, qui déborde largement du bâtiment. C'est peut-être un étage pas fini (échafaudage visible, toit aux étapes suivantes), mais la taille et le débord paraissent anormaux. À vérifier : modèle de l'étape 6 et échelle.
- Même capture : 10,8 K €/s au niveau 64, et l'étape suivante (Bain nordique, 2,7 M €) affiche « encore 3:34 ».

## Formulaires des testeurs (5 réponses, 12-13/12 ; Vic a joué la version du matin)
Notes : 7, 7, 7, 7, 4 sur 10. Tous ont joué à la manette. La plupart ont compris quoi faire « au bout d'un moment ».

- **Argent :** 4 testeurs sur 5 le trouvent trop lent (« j'attendais »). La raison d'arrêter la plus citée est « attendre l'argent », puis « ne pas savoir quoi faire ».
- **Achats :** jugés « bof » par les 2 réponses du 1er formulaire, pas assez satisfaisants (sons, effets).
- **Interface :** confuse ou moyenne. Icônes en partie coupées, menus et textes qui se chevauchent, un bouton ou texte resté bloqué à l'écran. Wolck demande une autre police, « moins design IA ».
- **Bugs :** personnage coincé (2 fois), un bug bloquant (Matthias), un bug de décoration (Wolck), « trop d'objets partout mal placés » (Axel).
- **Sons et musique :** notés 1 sur 5 par Matthias et Axel. Effets 2 à 4, animations 2 à 4, graphismes 3 à 4, vibrations 3 à 4.
- **Coffre de Marcel :** pas reçu (Vic, version du matin) ou reçu sans comprendre pourquoi (Matthias, Axel). Ça confirme le point à vérifier.
- **Cadeau du jour :** pas vu, ou vu « sans rien changer ».
- **Histoire :** ignorée par les 2 réponses qui en parlent.
- **Ce qu'ils ont aimé :** voir l'argent monter, voir la station grandir et évoluer, acheter et construire, les coffres, les skieurs, les graphismes. Envie de coffres : 4 à 5 sur 5.
- **Envies :** du multijoueur, avec une compétition pour être meilleur que les autres (Matthias, Axel) ; remplir la map ; personnaliser la buvette ; des « brainrots » (Wolck).
- **Robux :** le VIP (2 réponses) et un pack de départ (1). Décision du créateur, rien à faire sans son accord.
- **Rejouer :** 3 testeurs rejoueraient demain, mais seulement 2 sur 5 conseilleraient le jeu sans hésiter.
