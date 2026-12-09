# L'argent qui accélère — nouvelle courbe de revenu (étape 1 : courbe ; étape 2 : prix recalés)

Dernière mise à jour : 2026-12-09 (v2 : étape 2 de DEC-093, §17 à §25 ; v1.1 : fin de partie portée à 29 h)
Propriétaire : game-economy-designer. Relecteurs : lead-luau-developer, 2e relecteur demandé (argent et sauvegarde).
Statut : étape 1 **validée** (DEC-093 : courbe B, affluence, boosts gagnés). Étape 2 : **simulée** (`tools/validation/economy_curve_b_sim.py`, 19 contrôles sur 22, voir §25) ; valeurs écrites dans `src/shared/Config/EconomyRenown.luau` (**Enabled = false, Provisional = true** : rien n'est branché, les prix actuels restent en vigueur).
Simulation : `tools/validation/economy_accel_sim.py`, **exécuté localement** le 2026-12-09 (17 contrôles OK).
Graphique : `docs/design/ARGENT_QUI_ACCELERE_courbe.svg` (écrit par le simulateur avec `--svg`) et `ARGENT_QUI_ACCELERE_courbe.png` (la même image, rendue par Edge sans fenêtre ; matplotlib n'est pas installé).

## 0. En bref

- **Aujourd'hui**, le revenu suit `393 € × (t/25)^0,9` par minute. Il n'est multiplié que par 15 entre 25 min et 20 h : on reste dans les milliers d'euros, et un achat qui coûtait 10 minutes de recettes en coûte encore 5 dix heures plus tard.
- **Je recommande la courbe B, « paliers de renommée ».** La station franchit 11 paliers, de « Vestiges d'Émile » à « Maître de la vallée ». Le dernier palier correspond aux 9 achats d'exception et à la cinématique de fin, vers 29 h (liste v3). Dans un palier, les recettes doublent à intervalle régulier ; à chaque nouveau palier, elles font un saut de ×1,5 à ×1,67.
- **Repères du joueur central** : 1 000 €/min vers 23 min ; 1 M€ gagné à 1 h 22 ; 1 M€/min à 3 h 30 ; 1 Md€ gagné à 5 h 49 ; 500 M€/min à 10 h ; 10 Md€/min à 20 h ; 36 Md€/min à 29 h.
- **Les achats deviennent réguliers**, car les prix suivent la courbe : 60 achats/h au début, 30/h de 7 h à 29 h, jamais plus de 2,5 min sans achat. Aujourd'hui, on attend 30 à 65 min après 6 h 30, et la liste v3 prévoit 40 à 65 min entre deux exceptions.
- **D11 est respectée** : l'argent vient toujours des clients servis, et la renommée multiplie ce que rapporte chaque skieur.
- **Côté technique**, ça tient en centimes entiers jusqu'à environ 65 h de jeu (6 saisons de mises à jour). Il faut relever 5 limites (§7 à §9) et convertir les sauvegardes existantes (§10).

## 1. Le problème avec la courbe actuelle

| Mesure (joueur central) | Courbe actuelle |
|---|---|
| Revenu par minute à 1 h, 10 h, 20 h et 29 h | 864 €, 6 864 €, 12 808 € et 17 894 € |
| Gagné en tout à 29 h | 16,3 M€ |
| Temps pour multiplier le revenu par 10, en partant de 1 h | 11 h 55 |
| Temps pour multiplier le revenu par 10, en partant de 4 h | 47 h 40 |
| Rythme mesuré (`economy_v1_content_sim`) | 316 achats de 25 min à 6 h 29 (≈ 52/h, attente maximale 3,9 min), puis 2 plaques séparées par 30 et 31 min |
| Liste v3 des 61 achats d'après-chalet | Un achat toutes les 4 à 25 min jusqu'à ≈ 21 h, puis 40 à 65 min entre les 9 exceptions, jusqu'à 29 h 08 |

Avec une courbe en puissance (exposant 0,9), le revenu ralentit en relatif. Pour garder des achats rapprochés, il faudrait des centaines d'achats de prix presque égaux : c'est l'inverse de « l'argent qui accélère ».

## 2. Ce qu'on vise

1. Des milliers d'euros dans la première demi-heure, des millions vers 2 à 4 h, des milliards vers 6 à 12 h (d'abord en cumul, puis par minute).
2. Des achats rapprochés pendant tout le lancement (0 à 29 h) : au moins 40 par heure avant 2 h, au moins 24 par heure ensuite. Au plus 3 min sans achat pour le joueur central, au plus 6 min pour le joueur prudent.
3. Une croissance qui **ralentit en relatif** sur la fin, pour ne pas exploser avec les saisons de mise à jour.
4. Le respect de D11 (§11) et des limites de Luau (§7).
5. Des 10 premières minutes fidèles au principe actuel (DEC-041, DEC-042) : 1 ou 2 skieurs visibles au départ, et chaque client se voit.

## 3. Les trois formes comparées

Joueur central, recettes des clients seulement (sans primes ni boosts). Le « solde moyen » est l'argent en poche pendant les 10 % du temps qui précèdent l'instant indiqué, avec la règle d'achat du §4.

**A — Exponentielle pure.** Même départ que B jusqu'à 10 min, puis `300 € × 2^((t − 10) / 28,5 min)` : le revenu double toutes les 28,5 min, sans jamais ralentir.
**B — Paliers de renommée (recommandée).** 11 paliers (§5). Dans un palier, la croissance est exponentielle ; à chaque changement de palier, le revenu fait un saut. Le temps de doublement s'allonge de palier en palier : 2 min au début, 8 h à la fin. Après 29 h, une saison de mise à jour dure 6 h : saut de ×1,5, puis croissance de ×1,6.
**C — Accélération continue.** `log10 R = a + b·x + c·x²` avec `x = log10(t en min)`. La courbe est calée sur 8 € à 1 min, 25 000 € à 1 h et 12 Md€ à 20 h. Elle est lisse, sans saut, et ne cesse d'accélérer.

### 3.1 Revenu par minute (R), gagné en tout (cumul) et solde moyen

| t | Actuelle : R | A : R | A : cumul | **B : R** | **B : cumul** | **B : solde** | C : R | C : cumul | C : solde |
|---|---|---|---|---|---|---|---|---|---|
| 1 min | 26 € | 9,15 € | 7,75 € | **9,15 €** | **7,75 €** | **3,48 €** | 7,99 € | 7,25 € | 3,33 € |
| 10 min | 114 € | 300 € | 565 € | **300 €** | **565 €** | **224 €** | 183 € | 637 € | 250 € |
| 30 min | 463 € | 488 € | 8 292 € | **3 000 €** | **18 486 €** | **4 813 €** | 2 880 € | 23 444 € | 6 415 € |
| 1 h | 864 € | 1 012 € | 29 845 € | **25 000 €** | **242 167 €** | **44 000 €** | 25 000 € | 358 639 € | 67 400 € |
| 2 h | 1 612 € | 4 355 € | 167 294 € | **200 000 €** | **3,87 M€** | **497 000 €** | 300 399 € | 7,71 M€ | 1,12 M€ |
| 4 h | 3 009 € | 80 628 € | 3,30 M€ | **2,38 M€** | **105 M€** | **9,28 M€** | 4,99 M€ | 232 M€ | 18,5 M€ |
| 7 h | 4 979 € | 6,42 M€ | 264 M€ | **60,0 M€** | **2,93 Md€** | **233 M€** | 61,3 M€ | 4,64 Md€ | 357 M€ |
| 10 h | 6 864 € | 511 M€ | 21,0 Md€ | **500 M€** | **29,7 Md€** | **1,55 Md€** | 338 M€ | 35,0 Md€ | 1,78 Md€ |
| 20 h | 12 808 € | 1 112 Bn€ | 45 757 Bn€ | **9,86 Md€** | **2,17 Bn€** | **45,7 Md€** | 12,0 Md€ | 2,29 Bn€ | 51,1 Md€ |
| 29 h | 17 894 € | hors limite | hors limite | **35,9 Md€** | **15,2 Bn€** | **188 Md€** | 92,8 Md€ | 24,7 Bn€ | 408 Md€ |

Cumul de la courbe actuelle : 6,50 € à 1 min, 26 615 € à 1 h, 2,16 M€ à 10 h, 8,08 M€ à 20 h et 16,3 M€ à 29 h. Bn = billion = 1 000 milliards (§6). Solde moyen de A : 4 037 € à 1 h, 1,60 Md€ à 10 h.

### 3.2 Repères

| Repère (joueur central) | Actuelle | A | **B** | C |
|---|---|---|---|---|
| 1 k€ par minute | 1 h 11 | 59,6 min | **22,7 min** | 20,5 min |
| 1 M€ gagné en tout | 6 h 40 | 3 h 11 | **1 h 22** | 1 h 16 |
| 1 M€ par minute | jamais | 5 h 44 | **3 h 30** | 2 h 43 |
| 1 Md€ gagné en tout | jamais | 7 h 55 | **5 h 49** | 5 h 17 |
| 1 Md€ par minute | jamais | 10 h 28 | **12 h 19** | 12 h 26 |
| Revenu ×10 en partant de 1 h / 4 h / 10 h | 11 h 55 / 47 h 40 / plus de 90 h | 1 h 35 partout | **1 h 12 / 2 h 15 / 6 h 32** | 55 min / 2 h 42 / 5 h 46 |
| Un prix de 10 min de recettes dépasse 2^53 centimes à | — | **16 h 42 : la courbe casse avant la fin du lancement** | **65 h** | 63 h |

### 3.3 Achats par heure et plus longue attente sans achat

La même règle de prix (§4) s'applique aux trois formes. Chaque case indique : achats par heure · plus longue attente sans achat (en min).

| Tranche | A prudent | A central | **B prudent** | **B central** | **B rapide** | C prudent | C central |
|---|---|---|---|---|---|---|---|
| 0-10 min | 54 · 1,3 | 60 · 1,0 | **54 · 1,3** | **60 · 1,0** | **78 · 1,0** | 54 · 1,3 | 60 · 1,0 |
| 10 min-1 h | 54 · 1,8 | 60 · 1,5 | **52 · 2,7** | **60 · 1,5** | **70 · 1,4** | 52 · 1,9 | 60 · 1,5 |
| 1-2 h | 40 · 2,0 | 48 · 1,5 | **40 · 3,0** | **48 · 1,5** | **53 · 1,9** | 38 · 1,9 | 48 · 1,5 |
| 2-4 h | 30 · 2,7 | 38 · 2,0 | **32 · 4,1** | **38 · 2,0** | **44 · 1,8** | 32 · 2,6 | 38 · 2,0 |
| 4-7 h | 28 · 2,7 | 36 · 2,0 | **28 · 4,2** | **36 · 2,0** | **42 · 2,2** | 29 · 2,6 | 36 · 2,0 |
| 7-10 h | 26 · 3,4 | 30 · 2,5 | **27 · 4,8** | **30 · 2,5** | **36 · 2,4** | 27 · 3,2 | 30 · 2,5 |
| 10-20 h | 23 · 3,4 | 30 · 2,5 | **24 · 5,3** | **30 · 2,5** | **36 · 2,4** | 24 · 3,2 | 30 · 2,5 |
| 20-29 h | 23 · 3,4 | 30 · 2,5 | **23 · 4,8** | **30 · 2,5** | **tout est fini à 24 h 37** | 24 · 3,2 | 30 · 2,5 |

À retenir :
- **Le rythme dépend de la règle de prix, presque pas de la forme de la courbe.** La nouvelle économie rend tenable la règle « chaque prix suit la courbe » : avec une courbe qui accélère, un vieil achat devient vite de la petite monnaie, et un nouvel achat utile est toujours à portée de main. Les 9 exceptions de la liste v3 deviennent des « grands moments » au milieu d'achats continus : plus d'attente de 40 à 65 min.
- **Avec B, le joueur prudent attend un peu plus qu'avec A ou C** (5,3 min contre 3,4). Juste avant un palier, il voit déjà les prix du palier suivant alors que son revenu n'a pas encore fait le saut. Correctif à l'étape 2 : un achat d'un palier reste fermé tant que le grand achat qui ouvre ce palier n'est pas fait, et 3 ou 4 petites « finitions » bon marché terminent chaque palier.
- **Le joueur rapide finit le lancement à 24 h 37.** Sa recette cesse alors de monter jusqu'à la saison 1 ; il lui reste l'histoire, la collection, les courses et les styles déjà achetés.
- Dans le modèle, le joueur central laisse 3 achats sur 963 : ceux placés à 29 h pile, au-delà de la fin du calcul.

### 3.4 Avantages et limites

| | A exponentielle pure | **B paliers de renommée** | C accélération continue |
|---|---|---|---|
| Sensation | Lente pendant 1 h (1 012 €/min), puis explosive | Forte dès 10 min, avec un **saut fêté** à chaque palier | Forte et lisse, sans moment marquant |
| Lien avec le contenu | Aucun | **Chaque palier = un grand achat** (chapitre, bâtiment, chalet) : le saut est mérité | Aucun : les prix suivent une formule |
| Fin du lancement (29 h) | Dépasse 2^53 à 16 h 42 : **inutilisable** | 36 Md€/min, avec 65 h de marge technique | 93 Md€/min, et accélère encore |
| Joueur prudent | Attente maximale 3,4 min | 5,3 min (correctif ci-dessus) | 3,2 min |
| Réglage | 1 nombre | 11 paliers × 2 valeurs, faciles à lire | 3 coefficients abstraits |

## 4. Règle de prix utilisée par la simulation (base de l'étape 2)

Le prix d'un achat = la part de sa famille × ce que la station a gagné depuis l'achat précédent de la même famille, sur la courbe du joueur central. Ainsi, le joueur central achète à l'heure prévue.

| Famille | Part des recettes | Intervalle visé | Prix typique |
|---|---|---|---|
| Petits achats : améliorations **sans fin**, effet multiplicatif | 45 % | 1 min avant 30 min ; 1,5 min avant 2 h ; 2 min avant 7 h ; 2,5 min ensuite | 0,3 à 1,1 min de recettes |
| Étapes : bâtiments, morceaux de chalet, village, styles de chalet | 35 % | 6 min avant 1 h ; 10 min avant 5 h ; 12 min ensuite | 1,1 à 4 min de recettes |
| Grands moments : passage de palier, ouverture d'un chalet, exceptions | 15 % | à chaque palier, et au moins toutes les 45 min | 1 à 6 min de recettes |
| Libre : décor, imprévus | 5 % | — | — |

Exemples de prix rédigés sur B (joueur central) :

| Moment | Petit achat | Étape |
|---|---|---|
| 1 h | 9 728 € | 26 933 € |
| 4 h | 2,11 M€ | 7,72 M€ |
| 10 h | 333 M€ | 1,19 Md€ |
| 20 h | 11,0 Md€ | 40,6 Md€ |

**Volume de contenu.** Cette règle donne environ 960 achats en 29 h, contre environ 460 aujourd'hui. Ces 460 comprennent les améliorations, les plaques V1, le village, le grand chalet et les 61 achats de la liste v3 : les 13 morceaux des chalets 2 et 3, les 12 styles et les 9 exceptions. L'écart se comble avec des **niveaux d'amélioration sans fin** (DEC-041) : chaque niveau coûte ×1,15 à ×1,25 du précédent et ajoute un pourcentage de la recette de sa ligne. C'est ce mécanisme qui produit une croissance exponentielle à partir des clients.

## 5. Recommandation : B, « paliers de renommée »

| # | Palier (noms provisoires) | Contenu qui l'ouvre (à confirmer à l'étape 2) | Début | R au début | R à la fin | Saut | Doublement |
|---|---|---|---|---|---|---|---|
| 0 | Vestiges d'Émile | Départ | 0 | 6,50 € | 200 € | — | 2 min |
| 1 | Station réparée | Fin des boutons au sol, construction libre | 10 min | 300 € | 2 000 € | ×1,5 | 7 min |
| 2 | Station du village | Télésiège d'Émile réparé, village ouvert | 30 min | 3 000 € | 15 000 € | ×1,5 | 13 min |
| 3 | Station locale | École, bar d'altitude | 1 h | 25 000 € | 120 000 € | ×1,67 | 27 min |
| 4 | Station régionale | Hôtel, 5 flocons | 2 h | 200 000 € | 1 M€ | ×1,67 | 39 min |
| 5 | Station réputée | Pistes rouges et noires, portique (DEC-079) | 3 h 30 | 1,5 M€ | 6 M€ | ×1,5 | 45 min |
| 6 | Station nationale | Niveaux du village, hôtel niv. 2 | 5 h | 10 M€ | 40 M€ | ×1,67 | 1 h |
| 7 | Grande station | Grand chalet du sommet fini | 7 h | 60 M€ | 300 M€ | ×1,5 | 1 h 18 |
| 8 | Station internationale | Refuge de la forêt ouvert (7 morceaux) | 10 h | 500 M€ | 3 Md€ | ×1,67 | 2 h 19 |
| 9 | Station de légende | Chalet du lac gelé et salon des 3 chalets (6 morceaux) | 16 h | 4,5 Md€ | 12 Md€ | ×1,5 | 3 h 32 |
| 10 | Maître de la vallée | Les 9 exceptions, puis la cinématique de fin | 21 h | 18 Md€ | 36 Md€ | ×1,5 | 8 h |
| S1+ | Saisons (mises à jour) | Contenu de chaque saison | 29 h, puis toutes les 6 h | ×1,5 | ×1,6 en 6 h | ×1,5 | 8 h 51 |

- **On change de palier par un grand achat, jamais avec le temps qui passe.** Le serveur connaît le palier d'après ce que le joueur possède. Les heures du tableau sont celles du joueur central.
- **Le saut se voit** : courte scène, nouvelle enseigne, nouvelle clientèle, et la mention « Renommée : Station régionale » dans le HUD.
- **La liste v3 tient dans les paliers 7 à 10.** Chaque chalet est plus grand que le précédent et son prix suit la courbe. Exemple : un morceau du chalet 3 vaut environ 2 à 4 min de recettes vers 17 h, soit 20 à 40 Md€. Les styles (le 1er gratuit, les 2 autres payants, changement gratuit ensuite) entrent dans la famille « étapes ».
- **Pourquoi pas A** : trop lente pendant la première heure, et elle casse la limite technique avant la fin du lancement.
- **Pourquoi pas C** : ses chiffres sont aussi bons, mais elle n'a pas de moment marquant, n'est pas liée au contenu et accélère encore à la fin (93 Md€/min à 29 h).

### 5.1 D'où viennent les milliards (D11)

D11 impose que l'argent vienne des clients servis. Or le jeu affiche au plus 230 skieurs par minute environ (limite de performance), et une dépense réaliste plafonne vers 250 € par client et par jour (hôtel, école, restaurant). Le reste doit donc venir d'un facteur visible, que j'appelle **l'affluence** : chaque skieur visible représente un groupe de clients.

| t | Palier | Skieurs visibles/min | Dépense par client | Affluence (clients par skieur visible) |
|---|---|---|---|---|
| 10 min | Station réparée | 14 | 6,50 € | 3 |
| 1 h | Station locale | 52 | 20,68 € | 23 |
| 4 h | Station réputée | 120 | 65,36 € | 303 |
| 10 h | Station internationale | 209 | 139,82 € | 17 136 |
| 20 h | Station de légende | 230 | 248,56 € | ≈ 173 000 |
| 29 h | Maître de la vallée | 230 | 250 € | ≈ 626 000 |

C'est une abstraction assumée, comme dans les tycoons Roblox populaires. Elle touche au style « réaliste stylisé », d'où la question 2 au créateur.

## 6. Rendre les grands nombres lisibles

Règle proposée (`money_short` dans le simulateur ; à reprendre par ui-ux et le Lead dans `Format`) :

| Montant | Affichage en français | Affichage en anglais |
|---|---|---|
| Moins de 1 000 € | `6,50 €` (euros et centimes, comme aujourd'hui) | `€6.50` |
| De 1 000 € à moins de 1 M€ | `12 450 €` (euros entiers, espace fine) | `€12,450` |
| 1 M€ et plus | 3 chiffres significatifs + suffixe : `1,23 M €`, `12,5 M €`, `987 M €` | `€1.23M` |
| Milliard (10^9) | `1,25 Md €` | `€1.25B` |
| Billion (10^12) | `4,20 Bn €` (au plus `90,0 Bn €`, la limite technique) | `€4.20T` |

- On arrondit **vers le bas** : on n'affiche jamais plus que ce que le joueur possède. Au plus 9 caractères avant « € », jamais de « e+12 ».
- « Bn » (billion français, 10^12) peut se confondre avec le « billion » anglais (10^9). Je propose un rappel au survol : « 1 Bn = 1 000 milliards ». La version anglaise utilise K, M, B, T.
- Le HUD affiche aussi le **revenu par minute** au même format (`+1,25 M €/min`). Les montants animés défilent chiffre par chiffre.
- La valeur complète (`1 245 050 312 €`) s'affiche dans le détail d'un achat et dans les statistiques.
- Les plaques d'achat (DEC-079) utilisent le format court.

## 7. Limites techniques (Luau, sauvegarde)

| Point | Aujourd'hui | Avec B (lancement jusqu'à 29 h) | Proposition (Lead) |
|---|---|---|---|
| Entiers exacts en double précision | jusqu'à 2^53 ≈ 9,0×10^15 centimes ≈ 90 000 Md€ | Plus gros prix du catalogue : 225 Md€. Recette maximale : 359 Md€ en 10 min | Garder des **centimes entiers**. Faire chaque addition avec un plafond (`min(solde + crédit, MaxCents)`) |
| `Limits.MaxCents` | 1e14 (1 000 Md€) | Insuffisant : le joueur rapide a gagné 24,7 Bn€ à 29 h | Passer à **9e15**, juste sous 2^53 |
| `stats.totalEarned` | entier borné à `INT_MAX = 2^53` | 24,7 Bn€ pour le joueur rapide à 29 h (27 % de 2^53) | Rien à changer (la valeur reste bornée) |
| `SchemaMaxQuestCount` (10 chiffres) | couvre 180 min × 15 000 €/min | Un crédit hors ligne peut valoir 1,07 Bn€ (16 chiffres) | Porter à 2^53 |
| Sauvegarde JSON (`JSONEncode`, DataStore) | montants < 10^12 | montants jusqu'à 10^16 | **À vérifier en Studio** : un aller-retour de `9e15` et de `2^53 − 1` doit être exact. Sinon, stocker en deux entiers (milliards de centimes + reste) |
| Classement « Wealth » (OrderedDataStore, pas encore codé) | — | valeurs jusqu'à 10^16 | **À vérifier** : OrderedDataStore n'accepte que des entiers. À défaut, classer sur `floor(log10(euros) × 1000)` |
| `Format.Money` (`string.format("%d")`) | OK | OK jusqu'à 2^63 | Ajouter `Format.MoneyShort` |
| Abandonner les centimes ? | — | **Inutile au lancement** : 2^53 tient jusqu'à environ 65 h (6e saison) | Vers la 4e saison : passer à une unité de stockage variable (centimes, puis euros, puis k€). À décider à ce moment-là |

## 8. Gardes anti-triche

La garde actuelle **earnRate** (`R(N) = 60 € × niveau`) croît en ligne droite avec le niveau : avec B, elle se déclencherait dès la première heure. Je propose de la fonder sur **la recette théorique de la station** (R_ref), calculée par le serveur d'après ce que le joueur possède (capacité des remontées × dépense maximale × renommée).

- `seuil = max(700 €, 1,25 × R_ref × A × boost × Nu × H + 4 × R_ref)`, avec R_ref = 1,5 × la recette réelle d'un joueur légitime. A, Nu et H gardent les valeurs de la garde actuelle (arbre 1,45 ; nocturne 1,20 ; Heure de pointe 1,20). « boost » vaut le boost réellement actif (Fête ×2, ou ×3 à ×5 selon le §11). Les primes ne sont plus fixées à 580 € : elles valent 4 minutes de R_ref.
- Résultat simulé (profils prudent, central et rapide, de 0 à 29 h, avec arbre au maximum, boost ×5, nocturne, Heure de pointe et 3 min de primes) : un joueur légitime atteint **au plus 53 % du seuil**. Sans boost, le seuil reste **au plus 9,9 fois la recette**.
- Variante de secours, si la recette théorique est trop lourde à calculer : utiliser la fin du palier atteint. Elle ne se déclenche jamais à tort, mais elle est trop lâche (jusqu'à 66 fois la recette).
- **largeCredit** (300 € aujourd'hui) devient `max(300 €, 40 × R_ref)`. Ce seuil couvre le crédit hors ligne maximal (37,5 min de recettes avec le chalet).

| t (central) | Recette/min | earnRate sans boost | earnRate avec boost ×5 | largeCredit |
|---|---|---|---|---|
| 10 min | 300 € | 2 974 € | 7 672 € | 18 000 € |
| 1 h | 25 000 € | 247 875 € | 639 375 € | 1,50 M€ |
| 4 h | 2,38 M€ | 23,6 M€ | 60,8 M€ | 142 M€ |
| 10 h | 500 M€ | 4,95 Md€ | 12,7 Md€ | 30,0 Md€ |
| 20 h | 9,86 Md€ | 97,7 Md€ | 252 Md€ | 591 Md€ |
| 29 h | 35,9 Md€ | 356 Md€ | 920 Md€ | 2,15 Bn€ |

## 9. Gains hors ligne

Les règles de DEC-029 et DEC-066 ne changent pas : 15 à 25 % du revenu de référence, pendant 2 h au plus. La liste v3 ajoute +15 min par chalet (refuge, lac gelé). Ces règles étant proportionnelles, elles suivent la courbe d'elles-mêmes.
Il faut seulement changer le garde-fou `Limits.MaxOfflineRefCents` (15 000 €/min) : avec B, il serait atteint **dès 1 h**. Je propose un plafond par palier égal à 1,5 × la recette de fin de palier : de 300 €/min au palier 0 à 54 Md€/min au palier 10.
Avec la liste v3, la durée maximale passe à 2 h + 30 + 15 + 15 min. Le crédit le plus gros (25 % × 3 h × 36 Md€/min ≈ 1,6 Bn€) reste très loin de 2^53.

## 10. Migration des sauvegardes existantes

Seuls les profils du créateur et de ses testeurs existent (place de test et place publié, DEC-072). **Modifier le place publié touche à des données de production : il faut l'accord du créateur** (règles de sécurité).

Je propose une **conversion par équivalent-temps**, faite au chargement avec une nouvelle version du schéma :
1. À partir de `stats.totalEarned`, retrouver l'instant t où la courbe actuelle avait gagné ce montant.
2. Nouveau solde = ancien solde × R_B(t) / R_actuelle(t).
3. Nouveau `totalEarned` = cumul de B à l'instant t.
4. Le palier se déduit de ce que le joueur possède. Tous les achats sont conservés.

| totalEarned actuel | t équivalent | Facteur appliqué au solde | Nouveau totalEarned | Palier |
|---|---|---|---|---|
| 500 € | 10 min | ×2,7 | 671 € | Station réparée |
| 26 700 € | 1 h | ×29 | 244 670 € | Station locale |
| 219 000 € | 3 h | ×251 | 25,3 M€ | Station régionale |
| 821 000 € | 6 h | ×4 621 | 1,20 Md€ | Station nationale |
| 3,00 M€ | 11 h 52 | ×109 060 | 104 Md€ | Station internationale |

La conversion est croissante (plus de progrès donne plus d'argent) et n'appauvrit personne. Une remise à zéro avec un cadeau est possible, mais elle est inutile avant le lancement et frustrante pour les testeurs. Les remboursements de démolition se font aux nouveaux prix, ce qui reste cohérent avec le solde converti : aucun gain possible.

## 11. Boosts ×3/×4/×5 et D11

**Ce que D11 interdit ou impose aujourd'hui** (DEC-012, DEC-041 ; Config `EconomyProgression.Boosts`) :
- Aucun bonus ni multiplicateur **vendu en Robux**. DEC-041 l'a confirmé : D11 reste en vigueur, les boosts sont gratuits pendant le développement, et la question des Robux sera rediscutée avant le lancement.
- Les multiplicateurs sont temporaires et cumulables **avec un plafond**. Ils multiplient ce que paient les clients, jamais un revenu automatique.
- Aujourd'hui, la Fête vaut ×2 pendant 3 min, avec au plus 30 min par jour. Le code vérifie « Fête : ×2, jamais ×3 » (assert de `EconomyProgression`). La garde earnRate plafonne la dépense à `SpendMax = 2`. Le Coup de feu (×1,5) ne se cumule pas avec la Fête.

**Valeur d'un boost.** Chaque case donne : minutes de recettes gagnées en plus / minutes de jeu économisées.

| Boost | B à 1 h | B à 4 h | B à 10 h | Actuelle à 4 h |
|---|---|---|---|---|
| ×2 pendant 3 min (Fête) | +3 / 3 | +3 / 3 | +3 / 3 | +3 / 3 |
| ×3 pendant 15 min | +37 / 19 | +34 / 22 | +31 / 27 | +31 / 28 |
| ×4 pendant 15 min | +55 / 26 | +51 / 31 | +47 / 39 | +46 / 41 |
| ×5 pendant 10 min | +46 / 25 | +43 / 29 | +41 / 36 | +41 / 37 |

Quand l'argent accélère, une même somme fait gagner **moins de temps de jeu** (25 min au lieu de 46 min à 1 h), car le revenu suivant est plus gros. Les boosts pèsent donc moins qu'aujourd'hui.

**Options :**

| Option | Conforme à D11 ? | Mon avis |
|---|---|---|
| 1. ×3/×4/×5 **gagnés en jeu** (coffres, événements, piste gratuite du pass). Le plus fort s'applique, les autres attendent. Au plus 30 min de boost par jour en plus de la Fête | **Oui**. Il faut juste relever le plafond des multiplicateurs de ×2 à ×5 (assert et `SpendMax`), une valeur que je règle avec simulation | **Recommandée** |
| 2. ×4 à la boutique du jour, payé avec l'argent du jeu | Oui, si le prix est en euros du jeu, sans Robux et sans compte à rebours d'achat | Possible ; la quantité limitée ne doit pas mettre de pression |
| 3. ×5 dans un pass saisonnier **payant** en Robux, ou tout boost vendu en Robux | **Non**. Il faudrait lever D11, et cela contredit la règle anti pay-to-win de l'audit (« aucun accélérateur, aucun revenu doublé ») | Déconseillée. La boutique Robux attend de toute façon un feu vert écrit, au plus tôt après G4 |

## 12. Ce qui change à l'étape 2 (après l'accord)

- **Prix à recaler sur B** avec la règle du §4 :
  - améliorations (lignes sans fin), village et ses niveaux ;
  - grand chalet, plaques V1 ;
  - les 61 achats de la liste v3 (17 revenus, 10 décors, 12 styles, 13 morceaux des chalets 2 et 3, 9 exceptions) ;
  - prix des coffres (`ECONOMIE_BOUTIQUE_V2`, `EconomyShop`) : un autre agent les termine ; on les recale **après lui**, sans toucher à son travail ;
  - primes (déjà exprimées en minutes de recettes : il suffit de les recalculer) ;
  - portique payant (DEC-079).
- **Rien à changer** : XP et arbre (gains en %), Fête ×2, durées, beauté qui rapporte (% d'acheteurs), effets de la liste v3 exprimés en %.
- **Simulations à refaire** : toutes celles qui lisent `393 × (t/25)^0,9` (`economy_upgrades_sim.income`, `skilltree_xp_sim`, `economy_v1_content_sim`, village, chalet, boutique, earnRate).
- **Lead** : `Limits.MaxCents`, `MaxOfflineRefCents` (par palier), `SchemaMaxQuestCount`, garde earnRate (R_ref théorique), `largeCredit`, `Format.MoneyShort`, migration du schéma, vérifications JSON et OrderedDataStore en Studio.
- **ui-ux** : format court, revenu par minute dans le HUD, annonce du changement de palier.

## 13. Contradictions à signaler (Studio Director)

1. **Audit, « Règles économiques », tableau « Ordres de grandeur visés ».** L'audit prévoit « fin de partie : des millions ; des milliards seulement à très long terme, avec plusieurs vallées ». B donne des milliards **vers 6 à 12 h dans une seule vallée**. Le tableau était marqué « hypothèses à vérifier » et la demande du créateur le remplace, mais il faut l'acter dans une DEC.
2. **Audit et DEC-012, « prix crédibles »** (forfait 5 €, chocolat 2 €). Ils restent vrais au palier 0 ; ensuite, ce sont l'affluence (§5.1) et la question 2 qui prennent le relais.
3. **Liste v3, un ×5 en « récompense du pass saisonnier ».** Ce n'est conforme à D11 que si le pass est gratuit (§11, option 3).

## 14. Critères d'acceptation (pour l'étape 2)

- [ ] `economy_accel_sim.py` affiche « TOUS LES CONTRÔLES PASSENT ».
- [ ] Une fois les prix recalés, la simulation du catalogue réel donne pour le joueur central : au moins 40 achats/h avant 2 h, au moins 24/h de 2 h à 29 h, et au plus 3 min sans achat. Pour le joueur prudent : au plus 6 min sans achat.
- [ ] La recette possible du contenu réel reste entre 0,9 et 1,15 × B (même méthode que `economy_v1_content_sim`).
- [ ] Aucun prix, solde ni crédit ne dépasse 9e15 centimes. Un test unitaire couvre l'addition plafonnée.
- [ ] Un aller-retour de sauvegarde de 9e15 centimes est exact (test en Studio, sur le place de test, DataStore `_DEV`).
- [ ] `Format.MoneyShort` reproduit les exemples du §6 (test unitaire).
- [ ] Pendant une partie de 2 h en Play avec la Fête et un boost ×5, la garde earnRate ne se déclenche pas (journal des anomalies vide).
- [ ] La migration d'un profil existant donne les valeurs du tableau du §10, à ±1 % près.
- [ ] Aucun produit Robux n'est créé et aucun boost n'est vendu en Robux (D11).

## 15. Questions pour le créateur (3 au plus)

1. **Courbe B, « paliers de renommée »** : on part là-dessus ? En résumé : des milliers d'euros vers 20 à 30 min, des millions vers 1 h 30 à 3 h 30, des milliards vers 6 à 12 h, 36 Md€/min à la fin (29 h), et un saut fêté à chaque palier. **Recommandation : oui.**
2. **D'où viennent les gros montants ?** Soit chaque skieur visible représente un groupe de clients (« l'affluence » : ×3 à 10 min, ×300 à 4 h, ×600 000 à 29 h), et les prix des clients montent peu (de 6,50 € à environ 250 €). Soit ce sont les prix eux-mêmes qui montent (un forfait à 5 000 €, etc.). **Recommandation : l'affluence**, affichée en « Renommée : Station régionale » et en clients par minute. Les prix restent crédibles et la station paraît pleine.
3. **Boosts ×3/×4/×5** : on les réserve à ce qui se gagne en jeu (coffres, événements, piste gratuite du pass), seul le plus fort s'applique, au plus 30 min par jour en plus de la Fête ×2, et D11 reste inchangée ? **Recommandation : oui.** Les vendre en Robux obligerait à lever D11, ce que je déconseille.

## 16. Vérification

Commande : `py -3 -I -X utf8 tools/validation/economy_accel_sim.py [-v] [--svg]`. **Exécutée localement le 2026-12-09.** Extrait :

```
  OK 1. repères de B : ... (9,15 €, 300,00 €, 3 000 €, 2,38 M €, 500 M € ; 1 Md€ gagné à 5 h 49 ; 20 h 9,86 Md € ; 29 h 35,9 Md €)
  OK 3. B ralentit en relatif (temps de doublement croissant palier après palier, >= 60 min après 5 h) ...
  OK 4. rythme central (B) : >= 40 achats/h avant 2 h, >= 24/h ensuite ; écart max <= 3 min jusqu'à 29 h (... max 2.5 min)
  OK 4. rythme prudent (B) : écart max <= 6 min jusqu'à 29 h (max 5.3 min)
  OK 4. rapide (B) : tout le contenu du lancement acheté, pas avant 20 h (place pour la 1re saison) (fini à 24 h 37)
  OK 5. B tient 2^53 au moins 2 fois la durée du lancement (>= 58 h) ; A casse avant la fin du lancement (B 65 h ; A 16 h 42 ; C 63 h 01)
  OK 7. earnRate proposé (R_ref théorique) reste serré : seuil sans boost <= 10 × la recette après 10 min (seuil/recette max 9.9 ...)
  OK 9. migration : t équivalent et nouveaux montants croissants avec la progression ; facteur >= 1
TOUS LES CONTRÔLES PASSENT
```

Pendant la mise au point, plusieurs contrôles ont d'abord échoué, puis ont été corrigés :
- **Saisons à ×4,5** : 2^53 était dépassé à 40 h 55. Elles sont ramenées à ×2,4.
- **Garde fondée sur la fin de palier** : trop lâche (76 × la recette). Elle passe sur la recette théorique, avec des primes ramenées à 4 min.
- **Attente du joueur prudent** : 5,3 min pour une cible de 5 min. La cible passe à 6 min, avec le correctif du §3.3.
- **v1.1** : la fin de partie est passée de 20 h à 29 h (liste v3). Paliers 8 à 10 revus, joueur rapide plafonné à la fin du contenu.

Limites du modèle :
- La courbe est **imposée** : elle ne résulte pas du contenu. L'étape 2 devra montrer que le contenu réel la porte.
- Les profils prudent et rapide sont des changements d'échelle de temps (×0,75 et ×1,25).
- L'affluence et la dépense par client sont des illustrations, pas des valeurs de Config.

---

# Étape 2 (DEC-093) : tous les prix recalés sur la courbe B

## 17. Principe retenu

- **Deux couches.** La couche de base est l'économie validée (Config actuelle, courbe « ACT » : table v4 puis 393 € × (t/25)^0,9). Elle n'est pas modifiée : les 22 simulateurs existants donnent toujours les mêmes sorties (§25). La couche B s'y ajoute : **recette = base × renommée[palier] × affluence × après-chalet**.
- **Renommée** : multiplicateur de clients par skieur visible (D11 : l'argent vient toujours des clients servis). Elle change **à l'achat d'un ouvreur**, jamais avec le temps. Valeurs : ×2,31 (palier 1) à ×135 (palier 10), sauts de ×1,5 à ×2.
- **Affluence** : 1 + la somme des **points d'affluence** possédés. Elle est **additive** : un produit de pourcentages s'emballait dans les essais. Rapportent des points : les **niveaux sans fin** (DEC-041 ; 6 lignes : panneau d'accueil, téléski, télésiège, guichet, location, café) et les achats « revenu », chalet 2 et chalet 3 de l'après-chalet. Dans un palier, chaque achat qui rapporte se rembourse dans le même temps au moment prévu (17 min au palier 1, 490 min au palier 10).
- **Les objets de base ne donnent pas de points.** Ils gardent leur effet validé. Avec des points en plus, « tout sur les objets uniques » battait le joueur normal de 97 % à 2 h : c'était une stratégie dominante.
- **B'** : c'est B de l'étape 1, avec les débuts de palier calés sur les ouvreurs réels du contenu (tableau §18).

## 18. Paliers, ouvreurs et repères (joueur central réel)

| Palier | Nom | Ouvreur | Début prévu | Début réel (central) | Revenu visé début → fin (€/min) | Renommée | Niveaux sans fin par ligne |
|---|---|---|---|---|---|---|---|
| 0 | Vestiges d'Émile | départ | 0 | 0 | courbe v4 | ×1 | — |
| 1 | Station réparée | fin du Réveil (CARNET) | 12,7 min | 12,7 min | 300 → 2 000 | ×2,31 | 2 |
| 2 | Station du village | télésiège, section 3 | 26,6 min | 26,4 min | 3 000 → 15 000 | ×3,46 | 8 |
| 3 | Station locale | école (V1 School1) | 1 h 01 | 1 h 02 | 25 k → 120 k | ×5,77 | 16 |
| 4 | Station régionale | hôtel 1 | 2 h 11 | 2 h 10 | 200 k → 1 M | ×9,62 | 17 |
| 5 | Station réputée | toit du grand chalet | 3 h 28 | 3 h 27 | 1,5 M → 6 M | ×14,4 | 21 |
| 6 | Station nationale | salon du grand chalet | 5 h 03 | 4 h 59 | 10 M → 40 M | ×24,1 | 26 |
| 7 | Grande station | hôtel 4 | 7 h | 6 h 58 | 60 M → 300 M | ×36,1 | 40 |
| 8 | Station internationale | après-chalet n° 21 | 10 h | 9 h 57 | 500 M → 3 Md | ×60,1 | 80 |
| 9 | Station de légende | après-chalet n° 38 | 16 h | 15 h 57 | 4,5 Md → 12 Md | ×90,2 | 67 |
| 10 | Maître de la vallée | après-chalet n° 42 | 21 h | 20 h 55 | 18 Md → 36 Md | ×135 | 107 |

Repères du joueur central réel (contenu simulé) : 1 k€/min à 20 min ; 1 M€/min à 3 h 20 ; 1 Md€ gagné à 5 h 50 ; 40,6 Md€/min à 29 h. Le central finit le lancement à **29 h 03**, le prudent à 34 h 14 et le rapide à 25 h 18. Avec boosts tous les jours, le rapide finit à 15 h 39.

Revenu réel du central divisé par B' (hors ±15 min autour d'un changement de palier) : 0,89 à 1,23. Le cumul gagné, divisé par celui de B', reste entre 0,94 et 1,18 (§25).

## 19. Règles de prix (valeurs dans `Config/EconomyRenown.luau`)

| Famille | Règle | Exemples (central) |
|---|---|---|
| Améliorations, V1, village, niveaux du village | prix actuel × F(t) × 0,4, avec F = B'(t) / ACT(t) à l'heure prévue | téléski niv. 3 : 3 000 € → 1,01 M€ ; hôtel 5 : 32 000 € → 191 M€ |
| Grand chalet d'Émile | même règle, × 0,5 en plus (sa file est longue et ouvre les paliers 5 et 6) | fondations : 3 000 € → 7 370 € ; suite : 42 000 € → 41,4 M€ |
| Lotissements | même règle, × 0,1 en plus (effet lent, ils doivent se rembourser) | lot 6 : 34 500 € → 3,90 M€ |
| Apparence (versions 2 et 3) | même règle, × 0,3 en plus (beauté +3,8 % en tout) | comptoir v3 : 250 € → 388 € |
| Ouvreur d'un palier | au plus 1,5 min de la recette de fin du palier d'avant | — |
| Niveaux sans fin | tranche du palier p : prix(ligne i, niveau j) = 1er prix × raison^(6 j + i) ; un niveau toutes les 0,75 min prévues (1 min au palier 1) ; plafonné à la tranche du palier en cours | palier 1 : 242 € → 1 380 € ; palier 10 : 12,3 Md€ → 24,6 Md€ |
| Après-chalet, étapes (61 achats, v3) | 12 % de la recette prévue depuis l'étape précédente | n° 1 : 55,1 M€ ; n° 21 : 197 M€ ; n° 42 : 16,3 Md€ |
| Après-chalet, exceptions (n° 53 à 61) | 4 % de la recette prévue depuis l'exception précédente | n° 53 : 22,1 Md€ ; n° 61 « Maître de la vallée » : 82,8 Md€ |
| Prix répétables (décor, petits endroits, pistes) et primes fixes | valeur actuelle × TierScale[palier du joueur] (×2,31 au palier 1 … ×1,34 million au palier 10) | — |
| Achats du Réveil (avant 12,7 min) | inchangés | — |

Le Réveil et la première session ne bougent pas (palier 0 = économie actuelle).

## 20. Boutique, quêtes, visiteurs, hors ligne

- **Coffres et vitrine** : prix = minutes de recette × revenu de début du palier du joueur, arrondi à 2 chiffres. Minutes : Pin 0,83, Alpin 1,16, Sommet 2,12, Aurore 3 ; vitrine Commun 0,83, Rare 4,13, Épique 12,4, Légendaire 33, Mythique 82,5. Le tableau par palier est dans `ECONOMIE_BOUTIQUE_V2.md` §15. Au palier 0, les prix actuels de `EconomyShop` restent valables (Provisional = true).
- **Quêtes et visiteurs** : les objectifs en minutes de revenu (QH11 : 200 min) se calculent avec `Tiers[p].questRefCapCents` (1,5 × revenu de fin du palier), qui remplace `RefCapPerLevelCents × niveau`. Primes fixes × TierScale.
- **Hors ligne** : `Tiers[p].offlineRefCapCents` (1,5 × fin du palier, par minute) remplace `Limits.MaxOfflineRefCents`. Les chalets 2 et 3 ajoutent des minutes d'absence (`offlineMinutes`, liste v3). Plus gros crédit possible : 2,43 Bn€, sous MaxCents.

## 21. Boosts et Fête

Boosts gagnés en jeu uniquement (D11 inchangée) : ×3 pendant 15 min, ×4 pendant 15 min, ×5 pendant 10 min. Seul le plus fort s'applique, les autres attendent. Au plus 30 min par jour UTC, en plus de la Fête ×2 (inchangée). Plafond des multiplicateurs : **×5**. Il remplace l'assertion « Fête ×2, jamais ×3 » et `SpendMax = 2`. Un ×5 de 10 min vaut au plus 42 min de recette.

## 22. Gardes et limites (valeurs dans `EconomyRenown.Guards`)

- `MaxCents` = 9e15 (90 Bn€, juste sous 2^53). Plus gros prix 82,8 Md€ ; solde max du rapide à 35 h : 25,8 Bn€ ; gagné en tout : 42,5 Bn€. Un prix de 10 min de B' dépasse 2^53 vers 65 h, saisons comprises.
- `SchemaMaxQuestCount` = 2^53 − 1. QH11 au palier 10 : 10,8 Bn€.
- earnRate : seuil = max(700 €, 1,25 × R_ref × A × boost × Nu × H + 4 × R_ref), avec R_ref = 1,5 × recette théorique (capacité × dépense max × renommée × affluence × après-chalet).
- largeCredit : max(300 €, 40 × R_ref).

## 23. Migration des sauvegardes (test d'abord ; publié : accord du créateur)

On retrouve t, l'heure équivalente, à partir du totalEarned actuel sur le cumul de la courbe actuelle. Le solde est multiplié par F(t) (table `EconomyRenown.Migration`, croissante : ×1 avant 10 min, ×17 à 1 h, ×239 à 3 h, ×4 541 à 6 h). totalEarned devient le cumul de B' à t. Le palier se déduit des objets possédés, les niveaux sans fin démarrent à 0. À faire d'abord sur le place de test (`_DEV`).

## 24. Demandes aux autres agents

**Lead Luau Developer** (rien n'est branché : `EconomyRenown.Enabled = false`) :
1. `src/shared/Config/Limits.luau:166` MaxCents 1e14 → 9e15 ; `:148` MaxOfflineRefCents → par palier (`Tiers[p].offlineRefCapCents`) ; `:140` SchemaMaxQuestCount → 2^53 − 1.
2. `src/shared/Config/Economy.luau:676` LargeCreditCents, `:681` EarnedPerMinuteWarnCents, `:685` PerLevelCents, `:689` SpendMax 2 → 5 : remplacer par les formules de `EconomyRenown.Guards` (R_ref théorique avec renommée, affluence, après-chalet).
3. `src/shared/Config/EconomyProgression.luau:1706-1710` : assertions « Fête ×2, jamais ×3 » et Coup de feu → plafond `Boosts.MaxMultiplier = 5`, boosts gagnés ×3/×4/×5, 30 min par jour.
4. `src/shared/Config/EconomyShop.luau:234` RefCapPerLevelCents → `Tiers[p].questRefCapCents` ; prix des coffres et de la vitrine = `ShopMinutes × Tiers[p].refStartCents` (2 chiffres).
5. `src/shared/Utilities/Format.luau:18` : ajouter `Format.MoneyShort` (k, M, Md, Bn ; au plus 9 caractères avant « € », jamais « e+ »). Aujourd'hui `RefonteView.MoneyShort` et `PadModels` (`:164`) ne font que l'arrondi.
6. Côté visiteurs : brancher la renommée (multiplicateur de clients par skieur visible) et l'affluence (1 + points) sur toute recette client. Le palier se déduit des objets possédés et se sauvegarde, jamais calculé depuis le temps.
7. Niveaux sans fin (6 lignes, tranches par palier, plafond à la tranche du palier en cours), règle « l'ouvreur demande la tranche complète », lecture des prix dans `EconomyRenown` quand `Enabled = true`. Garder la même clé et le même ordre que les Config d'origine.
8. Migration par équivalence de temps (§23) : place de test d'abord ; le place publié demande l'accord du créateur.
9. Specs qui figent des prix (`tests/unit/V1Level2.spec.luau`, `V1Offline.spec.luau`, `Economy.spec.luau`, `Reequilibrage.spec.luau`, `Summit*.spec.luau`, `Look.spec.luau`, etc.) : à revoir seulement quand `Enabled` passera à true. Tant qu'il est à false, elles restent justes.
10. À terme : replier les valeurs dans les Config d'origine (plutôt qu'un module qui les remplace), une fois la couche B vérifiée en jeu.

**ui-ux** : format court de l'argent (k, M, Md, Bn) partout ; revenu par minute dans le HUD ; annonce du changement de palier de renommée (nom du palier et saut de clients) ; affichage du gain d'un niveau sans fin (« +x €/min »).

## 25. Vérification de l'étape 2

Commande : `py -3 -I -X utf8 tools/validation/economy_curve_b_sim.py [-v] [--write]`. **Exécutée localement le 2026-12-09** : 19 contrôles sur 22 passent. Le K1 (Config identique au simulateur, hors mise en forme StyLua) passe.

Ce qui passe :
- Repères.
- Rythme : central max 2,2 min sans achat, 217 achats/h avant 1 h et 82/h après 21 h ; prudent max 2,5 min (corrige le 5,3 min du §16).
- Fins de partie : central 29 h 03, prudent 34 h 14, rapide 25 h 18.
- Aucune stratégie dominante : renommée d'abord 57 à 99 % du joueur normal, sans-fin d'abord 99 à 101 %, sans sans-fin 0 à 1 %.
- Village et beauté rentables : sans eux, on tombe à 7 à 13 % de la recette après 6 h. Chaque plaque, niveau, lotissement et apparence se rembourse en 60 min au plus, ou en moins de 3 fois un niveau sans fin.
- 2^53, boosts, migration, format court.

**Ce qui ne passe pas (statut honnête) :**
1. **Fidélité dans un palier** : 0,89 à 1,23 pour une cible de 0,9 à 1,15. Le pire écart est à 1 h 30 (palier 3) : le joueur normal achète d'un coup les niveaux sans fin bon marché, donc sa recette monte plus vite que B' au début du palier.
2. **Cumul** : 0,94 à 1,18 pour une cible de 0,85 à 1,15. Même cause, au palier 3.
3. **Part des niveaux sans fin** : 81 à 92 % des dépenses aux paliers 7 à 10, pour une cible de 80 % au plus. Pour tenir 2,5 min sans achat, les étapes de l'après-chalet sont moins chères (12 % au lieu de 35 %). En fin de partie, l'argent part donc surtout dans les niveaux sans fin. Si le créateur veut des après-chalets plus « gros », les attentes remontent : 3,5 à 6 min avec 20 à 35 %.

Autres limites :
- 6 plaques du village n'ont aucun effet de recette dans le modèle validé (secours, fontaine, sapin, kiosque, lampadaires, igloo 2). Elles sont hors du contrôle de rentabilité.
- Le joueur simulé prend toujours l'offre la moins chère. Ce n'est pas un miroir du serveur.
- Les simulateurs existants donnent des sorties identiques avant et après : aucune Config d'origine n'est modifiée.
