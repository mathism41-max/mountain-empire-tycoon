# Synthèse de la vision du créateur : progression et rythme du jeu (2026-12-07)

Rédigée par le Studio Director à la demande du créateur (« Synthétise ma demande et complète avec ce que tu as déjà »). Sources : ses messages du 2026-12-07 après le test sur PS5, ses captures d'un tycoon à succès (`assets/references/tycoons/`), DEC-040, DEC-041 et les décisions D1 à D14.

## 1. L'idée centrale

**Chaque petit achat amène le suivant.** On part de presque rien, chaque ajout fait venir plus de clients, ces clients paient l'ajout suivant, et la station grandit sans arrêt. Le but du joueur est simple : **attirer le plus de clients possible**.

Pour que ça marche, il faut voir très loin : prévoir **beaucoup de détails et beaucoup de choses à acheter**, petites et grandes, pour qu'il y ait **toujours un achat à portée de main**, dès la 1re minute et encore après des heures.

## 2. Le début : petit, vivant, et chaque client compte

- **Au début, on voit chaque client.** Il en arrive 1, puis 2. On les suit des yeux : ils arrivent, achètent, skient.
- **Le joueur encaisse lui-même au guichet.** Il se place derrière le comptoir (forfaits, location, café) et sert chaque client d'une pression de bouton : le client paie, une pièce saute, un petit son retentit. C'est la 1re interaction du jeu, et on comprend tout de suite d'où vient l'argent.
- **Plus tard, on embauche des employés** qui encaissent à sa place. C'est l'un des premiers grands achats : le joueur est libéré pour construire. Ensuite, on améliore les employés (plus rapides, plus aimables, plus nombreux).
- **Croissance très rapide** : 1 ou 2 skieurs au départ, puis chaque première amélioration en fait venir nettement plus, tout de suite. Visé : **un achat toutes les 20 à 40 secondes** au début.
- **Boutons d'achat au sol** pendant les 10 à 15 premières minutes (on s'en approche, on appuie, l'objet apparaît), avec une **flèche de guidage** vers le prochain bouton. Ensuite, la **construction libre** se débloque avec un nouveau menu.

## 3. Toujours quelque chose à améliorer (après 20 minutes et au-delà)

- **Sous-améliorations** de chaque bâtiment et de chaque remontée : petits paliers visibles (une enseigne, un banc, une caisse de plus, un tapis plus rapide…).
- **Arbre de compétences** de la station : des branches (accueil, pistes, remontées, restauration, réputation…), qui donnent des bonus durables.
- **Employés** : caissiers d'abord, puis moniteurs, pisteurs, conducteurs de dameuse, chacun améliorable.
- **Grands paliers** déjà prévus : nouvelles pistes et remontées (télésiège, D3 puis phase 4), dameuse, chalets personnels (D9), étoiles et note du Guide des Neiges, histoire « L'héritage de la montagne » (D13, jamais obligatoire).
- **Grand chalet final construit bloc par bloc** et meuble par meuble (murs, sols, canapés), comme dans les jeux de villa : étape à part, après la refonte.

## 4. Ce qui rend le jeu vivant

- **Interface** : icônes au bord de l'écran, très peu de texte, lisible à la manette sur une télé.
- **Récompense quotidienne** dès l'arrivée.
- **Boosts** « ×2 argent » et « vitesse en plus », temporaires (voir le point 7 sur les Robux).
- **Sons partout** (chaque achat, chaque client servi, chaque bâtiment qui apparaît) et **musique d'ambiance** libre de droits.
- **PNJ modélisés** (skieurs, employés, le gardien Marcel).
- **Cinématique d'ouverture courte et rythmée**, qui raconte une histoire et montre le vrai jeu.

## 5. Ce qui ne change pas

- L'argent vient des clients, jamais d'un revenu automatique « par seconde » (D11).
- Tout se joue seul ; les amis donnent des bonus, jamais un accès (D1).
- PS5 d'abord, puis PC et mobile (D6).
- Rien n'est copié d'un autre jeu.

## 6. Comment on avance

Étude de l'économie et maquettes d'interface (en cours), puis cinématique, PNJ, sons ; **le créateur valide tout avant le code** ; ensuite le code, son test sur PS5, et le test des 5 proches avant de reprendre la phase 4. Détail : `docs/reports/point-plan-refonte-2026-12-07.md`.

## 7. Points à trancher par le créateur

1. **Boosts payants en Robux : contradiction avec D11.** D11 dit : « Aucun bonus ni multiplicateur vendu en Robux. » Or DEC-041 prévoit une version payante des boosts au lancement. Il faut choisir : garder D11 (boosts gratuits seulement, gagnés en jouant) ou modifier D11 pour autoriser des boosts en Robux. *Erreur du Studio Director : la contradiction aurait dû être signalée avant d'écrire DEC-041.*
2. **Nombre de clients visibles.** On veut voir chaque client au début, puis en avoir beaucoup. Le plafond actuel de skieurs affichés (environ 15 dans le prototype, D3, relevé à 40 puis 80 au lot 2 de la phase 4) protège la fluidité sur PS5. Proposition : tous les clients sont visibles tant qu'ils sont peu nombreux ; au-delà du plafond, ils comptent tous dans l'argent, mais seuls les plus proches sont affichés. Le plafond exact sera mesuré sur PS5 par le QA.
