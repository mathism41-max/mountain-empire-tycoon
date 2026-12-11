# Bonus dans les coffres

Dernière mise à jour : 2026-12-11 (après-midi, §11). Auteur : game-economy-designer. Demande : créateur, revue du 2026-12-11 (DEC-135 point 5).

**Statut : validé par le créateur (DEC-136 point 2), codé par le Lead** (commit 6bb8ec9, valeurs dans `Config/EconomyShop.ChestBonus`, contrôle K5). Bon −20 % éteint jusqu'à la 1re mise à jour (DEC-136 question c). Arbitrages du 2026-12-11 après-midi : §11.
Simulateur : `tools/validation/economy_chest_bonus_sim.py` (**exécuté localement** le 2026-12-11, 23/23). Rien n'a été vu en jeu.

Unité : « min » = minutes de recette du joueur central au début de son palier, la même unité que la valeur d'un objet de coffre.

---

## 1. Résumé d'une page

**La règle.** Chaque coffre donne **1 objet + 1 bonus**. L'objet suit les chances d'aujourd'hui, sans aucun changement (garantie, album, chances par objet). Le bonus est tiré dans une **petite table propre à chaque coffre**. Les deux listes sont affichées avant l'achat, chacune à 100 %. Aucune issue « rien ».

**Trois coffres, trois caractères.**

| Coffre | Prix | Son caractère | Son bonus signature | Ce qu'on peut tirer en bonus |
|---|---|---|---|---|
| **Sommet** | 49 R$ ou en € | **Le coup de main** : du concret tout de suite | **Bon −20 %** sur ta prochaine étape de bâtiment | Fête ×2 3 min (30 %), bon −20 % (25 %), Vitesse ×2 5 min (25 %), 40 éclats (20 %) |
| **Aurore** | 129 R$ ou en € | **La chance et le ciel** : pour les collectionneurs | **Aurore boréale prête** (10 min de givrés et diamants ×2 pour tout le serveur) | aurore boréale (30 %), 2 chocolats de chance (30 %), 120 éclats (25 %), Fête ×2 3 min (15 %) |
| **Clé de glace** | 249 R$ (ou cadeau) | **Le grand coup** : un seul gros bonus | **Grande Fête ×2 de 6 min** (2 Fêtes de 3 min) | affiche +20 % de recette 15 min (40 %), Grande Fête 6 min (35 %), 250 éclats (25 %) |

Le pin et l'alpin (gagnés ou achetés en €) ont aussi un petit bonus : surtout de la vitesse, du chocolat et des éclats (§3.1).

**Ce que ça vaut.** Le bonus vaut **8,7 à 10,9 %** de l'objet attendu, dans chaque coffre vendu en Robux. L'objet reste le cœur du coffre. Un Robux achète toujours la même valeur dans chaque coffre (écart 4,6 %). Le lot de 5 de l'aurore reste vraiment la meilleure affaire.

**Garde-fous d'argent.**
- **Rien au-dessus de ×2** au lancement (le plafond actuel du jeu). Le ×3 est la question 1.
- **Aucun argent versé d'un coup.** L'argent en plus vient toujours des clients (Fête, affiche) ou d'une remise (bon).
- **Plafond du jour : 6 min de recette en plus**, tous coffres confondus (payés, gagnés, en €). Au-delà, le bonus d'argent devient 40 éclats, et c'est écrit dans la liste avant l'ouverture. Sans ce plafond, acheter des coffres en € pour leurs Fêtes deviendrait rentable en fin de partie (§5.2).
- Pour de l'argent, le **pack Pionnier reste 24 fois plus avantageux** que n'importe quel coffre. On n'achète pas de l'argent par les coffres.

**Garde-fou Roblox.** Chaque bonus est écrit avec son effet chiffré et sa durée **avant l'achat**, dans « Détails ». Mêmes chances pour un coffre payé et un coffre gagné.

**Coût estimé** (non mesuré) : Lead 1,5 à 2 jours, ui-ux 1 jour, QA 0,5 à 1 jour. Le bon de réduction est le seul vrai mécanisme neuf. Gel le 15 ou le 16/12 : c'est serré.

**Questions au créateur** : voir §9 (3 questions).

---

## 2. Cadre

| Décision | Ce qu'elle impose ici |
|---|---|
| DEC-135 point 2 | Sommet, Aurore et clé de glace vendus en Robux, **bien différents** (contenu, chances, présentation). Un coffre payé = le même coffre gagné. |
| DEC-135 point 3 | 5 coffres Robux par jour, dont 2 clés. |
| DEC-135 point 5 | Coffres payés **et** gagnés : bonus en plus des cosmétiques. Contenu simulé, puis validé. |
| D11 (DEC-012) | L'argent vient des clients. Aucune source continue sans clients. |
| DEC-093 §3 | Boosts ×3, ×4, ×5 « gagnés en jeu ». Ils appartiennent à la courbe B, éteinte et à rediscuter. |
| Config du jour | `Economy.Guards.EarnRate.SpendMax = 2` : aucun boost au-dessus de ×2. Fête : 3 min par charge, 9 min d'avance au plus, 30 min par jour (`EconomyProgression.Boosts.Party`). |

La courbe B n'est pas touchée. Tous les chiffres sont ceux de la Config d'aujourd'hui (courbe B éteinte).

---

## 3. Les tables de bonus (proposées)

Chances sur 100 %. « argent » = minutes de recette en plus attendues.

### 3.1 Pin et alpin (cadeau du jour, quêtes, achat en €)

| Pin | Chance | | Alpin | Chance |
|---|---|---|---|---|
| Vitesse ×2 pendant 5 min | 70 % | | Chocolat de chance (+25 % de givrés et diamants, 10 min) | 35 % |
| 5 éclats | 20 % | | Vitesse ×2 pendant 5 min | 30 % |
| Chocolat de chance | 10 % | | 10 éclats | 25 % |
| | | | Fête ×2 pendant 3 min | 10 % |
| **Valeur du bonus** | 0,31 min (19 % de l'objet), argent 0 | | **Valeur du bonus** | 0,79 min (16 %), argent 0,30 min |

Pas de Fête dans le pin : elle vaudrait deux fois l'objet attendu.

### 3.2 Sommet, « le coup de main »

| Bonus | Chance |
|---|---|
| Fête ×2 pendant 3 min (tes clients paient double) | 30 % |
| **Bon : −20 % sur ta prochaine étape de bâtiment, valable 30 min de jeu** | 25 % |
| Vitesse ×2 pendant 5 min | 25 % |
| 40 éclats | 20 % |
| **Valeur** | 1,50 min (10,9 % de l'objet), dont argent 1,02 min |

### 3.3 Aurore, « la chance et le ciel »

| Bonus | Chance |
|---|---|
| **Aurore boréale prête : 10 min de givrés et diamants ×2 pour tout le serveur** | 30 % |
| 2 chocolats de chance | 30 % |
| 120 éclats | 25 % |
| Fête ×2 pendant 3 min | 15 % |
| **Valeur** | 3,10 min (8,7 % de l'objet), dont argent 0,45 min |

Si l'aurore du joueur est déjà prête (une charge au plus), ce bonus devient 60 éclats. La liste affichée le dit pour ce joueur.

### 3.4 Clé de glace, « le grand coup »

| Bonus | Chance |
|---|---|
| Affiche : +20 % de recette des clients pendant 15 min | 40 % |
| **Grande Fête ×2 pendant 6 min** | 35 % |
| 250 éclats | 25 % |
| **Valeur** | 6,53 min (9,1 % de l'objet), dont argent 3,30 min |

Trois issues seulement : chaque clé est un vrai moment.

### 3.5 Valeurs retenues pour le calcul (hypothèses)

| Bonus | Valeur | Pourquoi |
|---|---|---|
| Fête 3 min, Grande Fête 6 min | 3 et 6 min | ×2 sur les clients : la durée en minutes de recette en plus |
| Affiche | 3 min | +20 % pendant 15 min |
| Bon −20 % | 0,5 min | une étape coûte 1,1 à 4 min (moyenne 2,5) |
| Chocolat, thermos | 0,83 et 4,13 min | prix de vitrine de leur rareté (Commun, Rare) |
| Éclats | 0,052 min l'éclat | atelier : 240 éclats = 1 Épique choisi = 12,4 min |
| Vitesse ×2 5 min | 0,25 min | estimé (déplacement seulement) |
| Aurore boréale | 2 min | estimé (aucun prix de référence) |

---

## 4. Règles

1. **1 objet + 1 bonus** par ouverture. Le bonus est tiré après l'objet, dans la table du coffre. Les chances des objets ne bougent pas.
2. **Même table pour tous** : payé en Robux, acheté en €, gagné. Aucune table « payante ».
3. **Plafond du jour des bonus d'argent : 6 min de recette en plus par jour UTC** (Fête 3, affiche 3, Grande Fête 6, bon 0,5), toutes sources de coffre comprises. Le plafond quotidien de la Fête (30 min) ne change pas et compte aussi ces Fêtes.
4. **Un bonus qui ne peut pas servir devient des éclats** : plafond du jour atteint → 40 éclats ; aurore déjà prête → 60 éclats. La liste affichée avant l'ouverture est celle **du joueur, à cet instant** (règle Roblox des « modificateurs »).
5. **Fête et Vitesse** vont dans la réserve des boosts qui existe déjà (5 au plus). Grande Fête = **2 charges de Fête rangées dans la réserve, lancées une par une** par le joueur ; lancées d'affilée, elles font 6 min (sous les 9 min d'avance permises). Il faut 2 places libres, sinon 40 éclats (raison « Full »). Texte d'interface : « Grande Fête : 2 Fêtes ×2 de 3 min » (arbitrage du §11).
6. **Chocolat, thermos, affiche** : le sac est éteint (`Features.Bag = false`). Ils se lancent à la sortie de l'arène, avec le choix « Utiliser maintenant » ou « Garder » (réserve des boosts étendue à ces 3 genres). À trancher par le Lead.
7. **Bon −20 %** : un seul bon actif. Il s'applique à la prochaine étape de bâtiment (V1, village, grand chalet), pas aux petites améliorations. Il expire après 30 min de jeu en ligne. Un 2e bon pendant qu'un bon est actif devient 40 éclats.
8. **Aucun achat** dans l'arène ni sur la révélation (déjà la règle).

---

## 5. Argent : ce que vérifie le simulateur

### 5.1 Plafonds du jeu

| Contrôle | Résultat |
|---|---|
| Aucun multiplicateur au-dessus de `SpendMax` (2) | max ×2 |
| Aucun argent versé d'un coup : `BonusCap` (35 % de primes) intact | oui |
| Fête et affiche ensemble : facteur déjà permis aujourd'hui (l'affiche compte dans le boost actif, `SpendRules.Temporary`) | ×2,40 ≤ ×2,50 |
| Grande Fête dans les 9 min d'avance de la Fête | 6 min |
| Joueur qui n'achète rien : bonus d'argent du cadeau du jour | 0,13 min par jour |

### 5.2 La boucle « € → coffres → argent »

Courbe B éteinte, le prix d'un coffre en € ne suit pas la recette. En fin de partie, un coffre devient très bon marché. Pire rapport « argent du bonus / prix du coffre » jusqu'à 10 h de jeu (profils central et rapide) :

| Coffre | Argent attendu | Pire rapport | Rentable sans plafond ? |
|---|---|---|---|
| Pin | 0 | 0 | non |
| Alpin | 0,30 min | 2,59 | **oui** |
| Sommet | 1,02 min | 2,95 | **oui** |
| Aurore | 0,45 min | 0,49 | non |

D'où la règle 3 : **au plus 6 min par jour**, quoi qu'on achète. Même en achetant le maximum (5 coffres Robux, tous au meilleur tirage : 21 min sans plafond), un joueur d'1 h par jour gagne au plus +10 % sur sa journée. Le pass ×2, lui, donne +100 %.

### 5.3 Robux

| Coffre | Prix | Objet + bonus | R$ par minute (avant) |
|---|---|---|---|
| Sommet | 49 | 13,75 + 1,50 = 15,25 min | 3,21 (3,56) |
| Aurore | 129 | 35,59 + 3,10 = 38,69 min | 3,33 (3,62) |
| Clé de glace | 249 | 71,56 + 6,53 = 78,09 min | 3,19 (3,48) |

- Écart entre coffres à l'unité : 4,6 % (≤ 5 % : aucun coffre piège).
- Lot de 5 de l'aurore : 2,58 R$ par minute, toujours le moins cher (sommet ×5 : 2,61).
- Robux par minute de recette **en plus** : pack 1,98 ; sommet 48 ; aurore 287 ; clé 75.

---

## 6. Présentation (pour ui-ux et Art)

Même mise en scène pour un coffre payé et un coffre gagné (PLAN_BOUTIQUE §7).

| Coffre | Sur la carte de la boutique | Dans l'arène, après l'objet |
|---|---|---|
| Sommet | Bois cerclé de fer, corde, petite étiquette en carton « + 1 bonus » | Une étiquette s'envole du couvercle et se plante devant le joueur (tampon). Son : grelot sec. |
| Aurore | Bleu nuit, rubans de lumière verte et violette | Le plafond de la grotte s'allume d'une aurore ; le bonus descend du ciel. Son : carillon. |
| Clé de glace | Pas de coffre : un bloc de glace avec la clé dedans | Le joueur tourne la clé, la glace craque, un seul grand dévoilement ; l'affiche se déroule ou la Fête éclate en confettis. |

**Avant l'achat**, la carte dit « 1 objet + 1 bonus ». « Détails » montre deux listes : « L'objet » (chances par objet, comme aujourd'hui) puis « Le bonus (en plus) ». Chaque ligne de bonus porte son effet chiffré et sa durée. Mot neutre : « Détails », jamais une icône seule.

---

## 7. Critères d'acceptation (testables)

- [ ] 1. Chaque ouverture donne exactement 1 objet et 1 bonus ; jamais « rien ».
- [ ] 2. 100 000 ouvertures simulées côté serveur par coffre : les fréquences des bonus collent aux chances affichées (écart ≤ 0,5 point).
- [ ] 3. Les chances des objets et la garantie (Divine au 30e coffre de l'aurore) sont identiques avant et après l'ajout des bonus.
- [ ] 4. « Détails » montre la table de bonus du coffre, total 100 %, avec l'effet chiffré et la durée de chaque ligne, avant la fenêtre de Roblox.
- [ ] 5. Plafond du jour atteint : la ligne d'argent affichée devient « 40 éclats » **avant** l'ouverture ; le tirage suit la liste affichée.
- [ ] 6. Aurore déjà prête : la ligne « aurore boréale » devient « 60 éclats » pour ce joueur, avant l'ouverture.
- [ ] 7. Sur un jour UTC, la somme des bonus d'argent tirés de coffres ne dépasse jamais 6 min de recette (test : 20 coffres ouverts d'affilée).
- [ ] 8. Une Grande Fête ajoute 6 min de Fête, sans dépasser l'avance de 9 min ni les 30 min du jour.
- [ ] 9. Le bon −20 % baisse de 20 % le prix (arrondi au centime en faveur du joueur) de la prochaine étape seulement, puis disparaît ; il expire après 30 min de jeu en ligne ; aucune requête client ne porte de prix.
- [ ] 10. Un coffre payé en Robux, en € ou gagné a la même table de bonus (test serveur sur les 3 chemins).
- [ ] 11. Aucun bonus ne crédite d'argent directement (raison de crédit : jamais une prime).
- [ ] 12. `economy_chest_bonus_sim.py` : « TOUS LES CONTRÔLES PASSENT », et son contrôle Config ↔ simulateur (à ajouter quand les tables entrent dans `Config/EconomyShop`) est vert.

---

## 8. Ce qui reste à faire après l'accord

| Qui | Quoi |
|---|---|
| Économie | Tables dans `Config/EconomyShop` (valeurs), contrôle Config ↔ simulateur |
| Lead | Tirage du bonus, plafond du jour (sauvegardé : ~20 octets), conversion en éclats, bon de réduction, lancement des potions sans sac, analytics |
| ui-ux | « 1 objet + 1 bonus » sur la carte, 2e liste dans « Détails », révélation du bonus dans l'arène |
| Art | Étiquette du sommet, aurore du plafond, bloc de glace de la clé |
| QA | Critères 1 à 11, relecture (système sensible : argent, boutique) |

---

## 9. Questions au créateur

1. **Le ×3 dans la clé de glace ?** Je propose **non au lancement**. Il faudrait relever `SpendMax` de 2 à 3, porter le plafond du jour à 10 min (+17 % sur une journée d'1 h), et ce serait un ×3 obtenu avec des Robux, alors que DEC-093 le réserve aux gains en jeu. À revoir avec la courbe B. Oui ou non ?
2. **Le format « 1 objet + 1 bonus » et le plafond de 6 min par jour** te vont-ils ? (L'autre format, des bonus à la place de certains objets, change les chances des objets et l'album ; je le déconseille.)
3. **Le bon −20 % au lancement ?** C'est le seul vrai code neuf. Sinon, jusqu'à la mise à jour 1, le sommet garde une Fête de plus et des éclats à sa place, et sa signature arrive avec la mise à jour.

---

## 10. Vérifications (2026-12-11)

| Commande (depuis la racine) | Sortie réelle |
|---|---|
| `py -3 -I -X utf8 tools/validation/economy_chest_bonus_sim.py` | « Résultat : TOUS LES CONTRÔLES PASSENT (23/23) » |
| `py -3 -I -X utf8 tools/validation/economy_robux_prices_sim.py` | « TOUS LES CONTRÔLES PASSENT (16/16) » (grille sans bonus, inchangée) |
| `py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py` | « TOUS LES CONTRÔLES PASSENT (20/20) » (chances des objets, inchangées) |
| `py -3 -I -X utf8 tools/validation/economy_robux_shop_sim.py` | « TOUS LES CONTRÔLES PASSENT (28/28) » (R4 réécrit pour DEC-135) |

**Non vérifié.** Les valeurs de la Vitesse et de l'aurore sont estimées. Rien n'a été joué. Le temps de code est une estimation.

---

## 11. Arbitrages pour l'allumage d'ItemsV7 (2026-12-11 après-midi)

Contexte : `Features.ItemsV7` est allumé au lancement en périmètre réduit (potions, aurore, radio, affiche). Les potions et l'aurore tirées en bonus ne deviennent donc plus des éclats « Off ». Simulateurs : `economy_chest_bonus_sim.py` (A4b ajouté), carte des 6 heures v2 (`CARTE_6_HEURES.md` §0).

| Question | Arbitrage | Pourquoi |
|---|---|---|
| Grande Fête : 2 charges ensemble ou une par une ? | **Une par une** (code actuel). La règle 5 est réécrite. | Même valeur (6 min, contrôle A3). Le joueur garde la main, comme pour toute Fête de la réserve ; aucun code ni écran à ajouter avant le gel. La révélation de la clé reste « un seul grand moment » : les 2 Fêtes arrivent ensemble. |
| Plafond ×2,40 avec les soirées | **Gardé** : groupe des temporaires (Fête…) × affiche × soir ≤ ×2,40 (`MaxPartyPoster`, `SpendRules.CapTemporary`). | Sans lui : Fête × affiche × soir violet = ×2,88, au-dessus de SpendMax × marge (×2,50). Avec : ×2,40. Fête + soir violet seuls (×2,40) et affiche × soir sans Fête (×1,44) ne sont jamais réduits. Contrôle **A4b**. À montrer au joueur (ui-ux) : le facteur réel affiché, pour qu'une affiche pendant une Fête au soir violet ne semble pas « perdue » sans explication. |
| Éclats de remplacement (chocolat 15, double chocolat 30, vitesse 5) | **Gardés.** | Même valeur que le bonus (0,78 / 0,83 min, 1,55 / 1,66 min, 0,26 / 0,25 min : contrôle B6). Le bonus promis dans la liste garde sa valeur. Ils sont plus généreux qu'un doublon d'objet (Commun : 5 éclats) : c'est voulu, le doublon est le hasard de l'objet, le repli tient une promesse affichée. Avec ItemsV7 allumé, ils ne servent plus que dans le cas « Full » (10 charges). |
| Poids de `SummitNoCoupon` (Fête 340, Vitesse 440, 40 éclats 220) | **Gardés.** | Argent attendu 1,02 min, comme avec le bon (contrôle R5) ; valeur 1,58 min = 11,5 % de l'objet, dans la fourchette 8 à 12 % (R1) ; la Vitesse, absente des tables de l'aurore et de la clé, garde au sommet une signature tant que le bon est éteint. |

**Point ouvert, pour le Studio Director (non tranché ici)** : la table de l'aurore (coffre vendu 129 R$) contient « 2 chocolats de chance » et « aurore boréale prête », deux effets de chance. La règle du Studio de DEC-107 (18:24 UTC) dit « aucune potion de chance ni aucun boost de chance dans un produit Robux », reprise dans COFFRES_V7 §20.3. DEC-135 point 5 lève « cosmétique seulement » sans parler de la chance ; DEC-136 point 2 valide pourtant cette table. Voir le rapport de l'économie du 2026-12-11.

### Vérification (2026-12-11 après-midi)

| Commande | Sortie réelle |
|---|---|
| `py -3 -I -X utf8 tools/validation/economy_chest_bonus_sim.py` | « OK A4b. […] (Fête × affiche × soir violet ×2.88 -> ×2.40 ; Fête × affiche × soir orangé ×2.64 -> ×2.40 ; Fête × soir violet ×2.40 -> ×2.40 ; sans Fête ×1.44) » ; « OK B6 […] (Cocoa 0.78/0.83, Cocoa2 1.55/1.66, Speed 0.26/0.25) » ; « Résultat : TOUS LES CONTRÔLES PASSENT (27/27) » |

