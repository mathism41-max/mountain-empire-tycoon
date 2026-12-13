# Économie DEC-172 : le joueur moyen, moment par moment

Dernière mise à jour : 2026-12-13. Auteur : game-economy-designer. Statut : **simulation exécutée localement** (aucune valeur n'est encore dans le jeu).
Commande : `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py` (valeurs : `src/shared/Config/EconomyMult.luau`).

## En 3 lignes

1. **Pendant la 1re heure, le joueur moyen achète toutes les 11 à 19 secondes** ; chaque achat se rembourse en 3 à 4 minutes et fait grimper les euros par seconde de plus en plus vite : 14 600 €/s à 17 min, **1,4 milliard €/s à 1 h**.
2. **Après 1 h, il n'y a plus que 5 gros paliers** (un toutes les 30 minutes) avec des petits achats toutes les 2 minutes à peu près ; les achats se remboursent en 1 à 2 heures.
3. **Tout le contenu du lancement est acheté vers 3 h 30** (2 h 50 pour un joueur rapide, 4 h 10 pour celui qui améliore peu) ; ensuite il n'y a plus rien à acheter, en attendant la grande montagne en mise à jour.

## Comment lire les chiffres

- Joueur moyen = celui qui achète dès qu'il peut (c'est le « central » des simulateurs). **Tous les chiffres viennent de la simulation : ce sont des estimations**, pas des mesures en jeu.
- Unités : k = mille ; M = million ; **Md = milliard** ; **Bn = mille milliards**. Les €/s sont ceux affichés (Fête, boosts, pourboires et car doré ne sont pas comptés).
- « En poche » = l'argent que le joueur a juste à ce moment-là, avant son prochain achat. « Entre deux achats » = moyenne sur une fenêtre autour du moment (30 s de chaque côté jusqu'à 10 min, 1 min jusqu'à 1 h, 10 min après). « Remboursement » = médiane du prix divisé par les €/s que l'achat ajoute.
- « Ce qu'on achète » : avant le carnet, ce sont les **plaques** de l'ordre conseillé (`EconomyNewStart.Order`). Après le carnet, le tableau dit le **palier** et le nombre d'**achats** ; **quel objet précis** (quelle amélioration, quel bâtiment) correspond à chaque achat n'est pas encore décidé : c'est le travail suivant (voir « Ce qui manque »).
- Calage : la recette réelle du jeu monte aussi avec les arrivées de skieurs (environ ×12 entre le carnet et le plateau). Les gains des achats ont été réduits d'autant pour que le total retombe sur la cible. Cette croissance de ×12 est une **hypothèse** : à mesurer en jeu.

## Le tableau

| Moment | €/s | En poche | Entre deux achats | Remboursement | Ce qu'on achète | Moment marquant |
|---|---|---|---|---|---|---|
| **5 min** | 283 | 1,1 k | 12 s | non calculé (plaques du début) | Plaques de l'arche et du début (vers Welcome6, Welcome7, comptoir du café) : 2,6 k à 3,7 k chacune | Léa (l'employée du guichet) arrive vers 6 min : la recette est déjà à 300 €/s |
| **10 min** | 2,14 k | 20,8 k | 18 s | 2,9 min | **Palier 1** (le carnet est acheté à 7:50) : 4 achats dans la fenêtre, 29 k à 43 k chacun | Le carnet ouvre le palier 1 : la recette double d'un coup (×2,08) puis monte à chaque achat |
| **17 min** | **14,6 k** | 49 k | 16 s | 2,7 min | **Palier 2** s'ouvre à 16:09 (ouvreur à 665 k) puis 6 achats de 171 k à 665 k | **Cible du créateur : 14 600 €/s à 17 min** (le jeu actuel fait 800) |
| **20 min** | 37,8 k | 214 k | 19 s | 3,2 min | Palier 2 : 6 achats de 525 k à 921 k | Un achat toutes les 19 s : « Tout acheter » devient utile |
| **30 min** | 861 k | 3,4 M | 18 s | 3,7 min | **Palier 3** (ouvert à 25:18, saut ×2) : 7 achats de 10,7 M à 18,9 M | La recette est passée au million en un quart d'heure |
| **40 min** | 8,8 M | 57 M | 11 s | 3,0 min | **Palier 4** s'ouvre à 39:32 (ouvreur à 421 M, saut ×1,67) puis 8 achats de 85 M à 421 M | Le palier le plus long : 100 petits achats, un toutes les 11 à 17 s |
| **50 min** | 144 M | 1,65 Md | 14 s | 3,9 min | Palier 4 : 9 achats de 1,6 Md à 2,6 Md | La recette est multipliée par 16 en 10 minutes |
| **1 h** | **1,4 Md** | 9,2 Md | 17 s | 4,7 min | Palier 4, fin : 7 achats de 19 Md à 27 Md | Fin de la phase « mitraillette » (le dernier achat du palier 4 est à 1:03) |
| **1 h 30** | 6,4 Md | 402 Md | 131 s | 61 min | **Palier 5** (1:05 à 1:34) : 7 achats de 660 Md à 1,1 Bn ; le **palier 6** s'ouvre à 1:36 | Changement de rythme : un achat toutes les 2 min, des gros paliers plutôt que des petits |
| **2 h** | 15,7 Md | 224 Md | 134 s | 73 min | Palier 6 : 7 achats de 1,7 Bn à 2,5 Bn ; **palier 7** à 2:07 | 15,7 Md €/s : 55 millions de fois la recette de 5 min |
| **2 h 30** | 35,8 Md | 909 Md | 125 s | 82 min | Palier 7 : 7 achats de 3,7 Bn à 5,7 Bn ; **palier 8** à 2:37 | Un saut ×1,6 ou ×1,7 toutes les 30 min |
| **3 h** | 81 Md | 8,9 Bn | 120 s | 102 min | Palier 8 : 6 achats de 8,8 Bn à 13,5 Bn ; **palier 9** à 3:05 (dernier) | Dernier palier du contenu du lancement |
| **3 h 30** | 174 Md | 10 Bn | 132 s | 144 min | Palier 9, derniers achats de 18,9 Bn à 24,9 Bn | **Tout est acheté à 3:31** : recette finale ≈ 176 Md €/s. Il ne reste que la mise à jour (grande montagne, sommet) |

## Ce qui est sûr, ce qui est estimé

- **Sûr (contrôles passés, 6 sur 6 de `economy_multiplicative_sim.py`)** : la recette réelle (base du jeu × bonus) retombe sur la cible : 14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, contenu fini à 3 h 31, remboursement 3,0 et 3,7 min ; plus gros prix 2,49e13 sous le plafond de l'argent (1e14).
- **Estimé** : toutes les heures, les poches, les écarts, les remboursements (simulation d'un joueur glouton parfait). Un vrai joueur sera plus lent, surtout si la manette lui fait perdre quelques secondes par achat.
- **Pas tenu, gardé visible** : le joueur qui améliore peu fait 11,7 % du moyen à 1 h (seuil 15 %) ; le creux du palier 0 vers 2:00 (94 s sans achat) reste à vérifier en jeu.
- **Fragile** : si la base du jeu monte plus vite que prévu (plateau de skieurs atteint en 40 achats au lieu de 85), la recette à 17 min passe de 14,6 k à 924 k €/s ; s'il monte plus lentement (120 achats), elle tombe à 6 k €/s. Il faut **mesurer en jeu** la vraie courbe des arrivées avant d'allumer.

## Ce qui manque avant le code

1. Faire correspondre chaque achat de ce tableau à un objet réel du jeu (plaque, ligne d'amélioration, bâtiment, bloc du grand chalet) : c'est la suite du lot 0.
2. Mesurer en jeu la courbe de la base (arrivées et dépense) après le carnet.
3. `Limits.MaxOfflineRefCents` (1,5 M par minute) ne doit jamais voir la recette multipliée : l'attribut `IncomePerMinute` reste avant le bonus (consigne écrite dans `EconomyMult.luau`).
