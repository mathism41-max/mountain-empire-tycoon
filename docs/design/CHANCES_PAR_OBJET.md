# Chances affichées par objet (coffres du lancement)

> **DEC-161 (2026-12-11) : tables à refaire pour la sortie.** La liste tirable passe à 40 objets (7 / 8 / 8 / 8 / 5 / 4) et les 3 Limited de coffre sortent des tirages : les chances par rareté sont inchangées, la chance d'un objet précis est environ 1,6 fois plus grande (Divin précis dans le coffre de l'aurore : 1 sur 80). Chiffres : `docs/design/SORTIE_ALLEGEE.md` §5. Les tables ci-dessous (65 objets, 3 Limited) restent valables pour les mises à jour.

Version 1.0 · Dernière mise à jour : 2026-12-10 · Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (calcul, `ChestRules.Odds`), ui-ux (écran « Détails »), qa-engineer (tests).
Statut : **méthode simulée** (`tools/validation/economy_chest_launch_sim.py`, section D, exécuté localement le 2026-12-10 : « TOUS LES CONTRÔLES PASSENT (20/20) »). Rien n'est codé : l'affichage reste à faire (Lead + ui-ux).
Cadre : DEC-118 (coffres au lancement), DEC-119 (coffres de glace des 1er et 2e cadeaux), DEC-107 E (PolicyService, chances affichées), DEC-106 (Limited de coffre, 1 sur N par objet, sans stock), COFFRES_V7 §3 à §5, règles Roblox vérifiées (`docs/gemini/RELECTURE_COFFRES_LANCEMENT.md` §1 ; page officielle « Paid random items », relue le 2026-12-10).

---

## 0. En bref

- **Chaque issue possible a sa ligne et son pourcentage**, et la somme exacte fait 100 %. Calcul : `chance de la rareté × 1 / nombre d'objets de la rareté`, après la part des Limited de coffre.
- **Les objets d'une même rareté ont la même chance** : l'écran l'écrit une fois, en tête du groupe (« Chance de chaque objet ci-dessous : 3,0711 % »). La liste complète s'ouvre avec un bouton qui porte un **mot**, « Détails » (« Details »).
- **Arrondi** : au moins 4 décimales au-delà du 1er chiffre non nul (3,0711 % ; 0,021426 % ; 0,0083333 %). Le total affiché peut alors s'écarter de 100 % de 0,002 point au plus : la mention **« Chances arrondies : le total affiché peut ne pas faire exactement 100 % »** est obligatoire.
- **Pitié** : la ligne « Garanti : … au plus tard au N-ième coffre (encore k) » est toujours affichée. Quand la garantie tombe à la prochaine ouverture, l'écran montre la table garantie (raretés inférieures retirées).
- **Chocolat de chance, aurore, boule à neige, soirs** : ils ne changent **jamais** la chance d'un objet. Ils changent la chance qu'il sorte **givré** ou **diamant**, affichée et recalculée en direct.
- **Doublon** : la ligne reste, avec « déjà possédé → N éclats ». **Limited de coffre déjà possédé** : sa ligne disparaît et les autres chances sont recalculées. **Jamais de 2e numéro** (§7).

---

## 1. Ce que Roblox demande (rappel vérifié)

1. Toutes les issues finales, chacune avec son pourcentage ; somme **exactement** 100 %.
2. Liste longue : fenêtre qui s'ouvre avec un bouton visible **avant l'achat**, portant un mot (« Détails ») ; un (i) seul ne suffit pas.
3. Objets de même chance : on peut l'écrire une fois en tête de liste.
4. Arrondi permis : au moins 4 décimales au-delà de la décimale du 1er chiffre non nul, avec une mention.
5. Pitié et bonus de chance = **modificateurs de chances** : expliqués en chiffres, et les chances affichées sont mises à jour quand ils agissent.
6. Objet qu'on ne peut avoir qu'une fois : les chances des issues restantes sont mises à jour pour ce joueur.
7. Coffre gagné sans payer (cadeau, quête) : affichage non obligatoire. **Nous l'affichons quand même**, avec la même méthode.

---

## 2. Méthode de calcul (une seule table pour l'écran et le tirage)

### 2.1 Formule

Pour un coffre de chances par rareté `w(r)` (sur 10 000, Config `EconomyShop.Chests`), avec `n(r)` objets dans la rareté `r` (`ItemsPerRarity` : Commun 28, Rare 18, Épique 25, Légendaire 21, Mythique 15, Divine 8) et `m` Limited de coffre **non possédés** par le joueur (5 au plus, chacun à 1 sur N : pin 50 000, alpin 25 000, sommet 12 000, aurore et coffres de glace 6 000) :

- Limited non possédé : `P = 1 / N` (exact, lignes disjointes, COFFRES_V7 §3.7) ;
- objet de la rareté `r` : `P = (1 − m / N) × w(r) / Σ w × 1 / n(r)`.

La somme vaut exactement 1 (contrôle D1, calcul en fractions, pour chaque coffre et pour m = 0 à 5).

### 2.2 Règle d'or : afficher = tirer

`ChestRules.Odds` construit **la** table (pitié, Limited restants, secrets restants, chance de variantes). L'écran l'affiche, `ChestRules.Draw` tire avec elle. Le client ne recalcule rien : il reçoit les lignes du serveur. Le pourcentage affiché est calculé depuis cette table, jamais depuis une copie.

### 2.3 Arrondi et mention

- `k` = décimale du 1er chiffre non nul (0 si la chance est ≥ 1 %) ; on garde `k + 4` décimales (4 si ≥ 1 %), arrondi au plus proche ; zéros de fin retirés.
- Exemples : 3,0714285… % → **3,0711 %** (avec 5 Limited) ; 0,0214285… % → **0,021426 %** ; 1 / 12 000 = 0,0083333… % → **0,0083333 %** ; 1 / 50 000 → **0,002 %**.
- Écart du total affiché à 100 % : **0,002 point au plus** (coffre en pin : 28 Communs arrondis chacun à 0,00005 près ; contrôle D2 : dans la borne d'arrondi). D'où la mention, en bas de la fenêtre :
  - FR : « Chances arrondies : le total affiché peut ne pas faire exactement 100 %. »
  - EN : "Odds are rounded: the displayed total may not be exactly 100%."
- Exception : le coffre de glace « Épique ou mieux » sans Limited a des chances exactes (47,5 / 32,5 / 13,75 / 6,25 %) ; la mention reste affichée dès qu'une ligne est arrondie.

### 2.4 Présentation

- **Écran du coffre** (avant l'achat et avant l'ouverture) : une ligne par rareté (« Rare : 11 % ») + la ligne de pitié + le bouton **« Détails »**.
- **Fenêtre « Détails »** : un groupe par rareté, en tête « Chance de chaque objet ci-dessous : X % », puis les objets (nom, icône, « déjà possédé → N éclats » s'il y a lieu) ; un groupe « Limited numérotés » (une ligne par Limited non possédé, « 1 sur 25 000 » et son pourcentage) ; le bloc « Variantes » (§5) ; la ligne « En plus » des objets secrets (§6.4) ; la mention d'arrondi.
- Les noms et couleurs des raretés viennent de `Config/Rarities`.

---

## 3. Chances par objet (5 Limited non possédés ; entre parenthèses : sans Limited, m = 0)

| Coffre | Commun (×28) | Rare (×18) | Épique (×25) | Légendaire (×21) | Mythique (×15) | Divine (×8) | Limited (×5, chacun) |
|---|---|---|---|---|---|---|---|
| Pin | 3,0711 % (3,0714) | 0,61105 % (0,61111) | 0,09999 % (0,1) | 0,021426 % (0,021429) | 0,003333 % (0,0033333) | – | 0,002 % |
| Alpin | 1,9639 % (1,9643) | 1,6663 % (1,6667) | 0,43991 % (0,44) | 0,15711 % (0,15714) | 0,039992 % (0,04) | 0,012498 % (0,0125) | 0,004 % |
| Sommet | 0,53549 % (0,53571) | 2,2213 % (2,2222) | 1,1995 % (1,2) | 0,52359 % (0,52381) | 0,21324 % (0,21333) | 0,099958 % (0,1) | 0,0083333 % |
| Aurore | – | 1,1102 % (1,1111) | 1,5187 % (1,52) | 1,2371 % (1,2381) | 0,73272 % (0,73333) | 0,62448 % (0,625) | 0,016667 % |
| Glace Épique+ (1er cadeau) | – | – | 1,8984 % (1,9) | 1,5463 % (1,5476) | 0,9159 % (0,91667) | 0,7806 % (0,78125) | 0,016667 % |
| Clé de glace (2e cadeau) | – | – | – | 2,9454 % (2,9478) | 1,7446 % (1,746) | 1,4869 % (1,4881) | 0,016667 % |

- Commun compte le chocolat chaud (potion), Rare le thermos, Épique l'affiche et la longue-vue (la radio n'est plus dans les coffres, DEC-107 C).
- **Si les Limited de coffre ne sont pas allumés au lancement** (ils ne sont pas encore dans `Config/Catalog` ; `ChestLimitedOneIn` reste à ajouter par le Lead, COFFRES_V7 §13), on affiche la colonne entre parenthèses (m = 0), sans groupe Limited.
- Détail complet : `py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py -v`.

---

## 4. Pitié : effet chiffré sur les chances affichées

- **Toujours affiché** sous les chances : « Garanti : Épique ou mieux au plus tard au 10e coffre alpin (encore 4). » Le compteur vient du serveur (`chestPity`). Aucune phrase qui pousse à acheter.
- **Tant que la garantie n'est pas due**, les chances sont celles du §3. **À l'ouverture où elle tombe** (compteur = N − 1), les raretés inférieures sont retirées et les autres gardent leurs chances relatives ; les Limited gardent 1 sur N (ni avancés, ni remis à zéro). L'écran affiche alors cette table et la ligne « Garantie active : cette ouverture donne au moins un Épique ».

| Coffre, garantie due | Chances par objet affichées (5 Limited non possédés) |
|---|---|
| Pin, 50e sans Épique+ | Épique 3,333 % ; Légendaire 0,71421 % ; Mythique 0,1111 % ; Limited 0,002 % |
| Alpin, 10e sans Épique+ | Épique 2,9327 % ; Légendaire 1,0474 % ; Mythique 0,26661 % ; Divine 0,083317 % ; Limited 0,004 % |
| Alpin, 40e sans Légendaire+ | Légendaire 3,9278 % ; Mythique 0,9998 % ; Divine 0,31244 % ; Limited 0,004 % |
| Sommet, 10e sans Légendaire+ | Légendaire 3,4906 % ; Mythique 1,4216 % ; Divine 0,66639 % ; Limited 0,0083333 % |
| Sommet, 40e sans Mythique+ | Mythique 5,3311 % ; Divine 2,499 % ; Limited 0,0083333 % |
| Aurore, 10e sans Mythique+ | Mythique 4,5795 % ; Divine 3,903 % ; Limited 0,016667 % |
| Aurore, 30e sans Divine | Divine 12,4896 % ; Limited 0,016667 % |

- **Ouverture par lot (1 à 10)** : l'écran affiche la table de la 1re ouverture du lot et, si la garantie tombe dans le lot, la ligne « Garantie : la k-ième ouverture de ce lot donne au moins un … ». Chaque ouverture du lot est tirée avec sa propre table (`ChestOpenRules.Batch`).
- **Taux réels sur une longue série** (rappel, 200 000 tirages, COFFRES_V7 §3.3) : à montrer dans « Détails » sous la ligne de pitié, par exemple « Avec la garantie, sur une longue série : Épique ou mieux 13,47 % des coffres alpins ».
- Les coffres de glace n'ont ni pitié ni effet sur elle.

---

## 5. Chocolat chaud de chance, aurore, boule à neige, soirs

Ils ne changent **pas** les lignes des objets : ils changent la chance qu'un objet tiré sorte **givré** (toutes raretés, hors potions) ou **diamant givré** (Légendaire ou mieux). Sources additionnées, plafond ×2,25 (COFFRES_V7 §5.1).

| Situation | Givré (de l'objet tiré, hors potions) | Diamant givré (Légendaire ou mieux) |
|---|---|---|
| Sans bonus | 2,00 % | 1 sur 1 000 |
| 1 tasse de chocolat | 2,50 % | 1 sur 800 |
| 2 tasses (au plus) | 3,00 % | 1 sur 667 |
| Aurore boréale | 4,00 % | 1 sur 500 |
| Aurore + 2 tasses (plafond) | 4,50 % | 1 sur 444 |
| Boule à neige + 2 tasses | 4,50 % | 1 sur 667 |

- **Affichage** : bloc « Variantes » dans « Détails » et ligne courte sur l'écran du coffre ; pendant un bonus, une ligne « Chocolat de chance actif (2 tasses, encore 7 min) : chances de variantes mises à jour » et les nouveaux chiffres. Le client reçoit ces chiffres du serveur (`OpenOdds.frostOneIn`, `diamondOneIn`) et les rafraîchit à chaque changement (tasse bue, fin d'une tasse, début ou fin d'aurore, soir).
- **Chance d'une issue précise** (si l'écran détaille un objet) : diamant = `P(objet) × d` ; givré = `P(objet) × (1 − d) × g` ; normal = le reste. Exemple, un Légendaire précis du coffre de l'aurore (1,2371 %) avec 2 tasses : diamant 0,0018556 %, givré 0,037056 %, normal 1,1982 % (somme 1,2371 %, contrôle D4).
- Le chocolat n'est **jamais vendu** (ni vitrine, ni atelier, ni Robux, COFFRES_V7 §20.3) : ce n'est pas un modificateur payant. Il est affiché parce que c'est un modificateur.

---

## 6. Objets déjà possédés

### 6.1 Doublon d'un objet de coffre
- L'issue **reste possible** et sa ligne garde sa chance (rien n'est retiré : le joueur peut la tirer). Elle porte « déjà possédé → N éclats » (+ « ★ » tant que l'objet a moins de 3 étoiles).
- Éclats : Commun 5, Rare 25, Épique 60, Légendaire 150, Mythique 400, Divine 1 000 (`DuplicateShards`). Aucune issue « rien » (contrôle D5).

### 6.2 Potions (chocolat, thermos, affiche)
- « déjà possédé → +1 charge » jusqu'à 10 charges, puis « déjà possédé → N éclats ». Pas de givré ni de diamant (« Givré : 2 % (hors potions) »).

### 6.3 Variantes déjà possédées
- Diamant déjà possédé sur cet objet : « → 1 000 éclats » à la place (aucun 2e diamant sur le même objet).

### 6.4 Objets secrets
- Tirés **en plus** de l'objet (1 sur 13 000 pin, 9 300 alpin, 5 100 sommet, 3 600 aurore), parmi les secrets non possédés ; jamais dans les coffres de glace. Ligne à part : « En plus de l'objet, 1 sur 13 000 : un objet secret ». Elle disparaît quand le joueur a les 3.
- Ce n'est pas une issue à la place de l'objet : elle n'entre pas dans les 100 %, d'où la ligne « En plus ». **Point à faire relire par le QA** au regard de la règle « toutes les issues finales » (si le QA préfère, afficher aussi « un objet secret en plus : 0,0076923 % » pour le pin sous la ligne).

---

## 7. Doublon d'un Limited de coffre (scénario QA n° 11) : tranché

**Décision (d'après COFFRES_V7 §3.7)** : un Limited de coffre ne peut **jamais** sortir deux fois pour le même joueur. **Pas de nouveau numéro, pas d'éclats.**
- La ligne d'un Limited **disparaît** dès que le joueur le possède : `m` baisse de 1 et les chances des raretés sont recalculées (`1 − m / N`). C'est exactement la règle Roblox « objet unique → chances restantes mises à jour ».
- Le tirage lit la liste du **profil chargé par le serveur** (verrou de session) : un joueur ne peut pas posséder et ne pas posséder l'objet en même temps. Deux serveurs ne tirent pas pour le même profil.
- **Garde-fou** (cas qui ne doit pas arriver : profil chargé deux fois, sauvegarde réparée) : si, au moment d'écrire le gain (`Apply`), l'objet est déjà possédé, le joueur reçoit **1 000 éclats** (valeur d'un doublon Divine), **aucun 2e exemplaire numéroté**, et l'écart est journalisé (anomalie). Aucune issue « rien ».
- Numéro du compteur commun déjà pris pour ce tirage (`SerialService`) : il n'est pas réutilisé (un trou dans la numérotation est acceptable ; un doublon de numéro ne l'est pas).

---

## 8. Achat payant : quand l'affichage est obligatoire

- Un coffre acheté avec des € du jeu, eux-mêmes achetables en Robux (pack « Pionnier »), est un **objet aléatoire payant**.
- `PolicyService:GetPolicyInfoForPlayerAsync` → `ArePaidRandomItemsRestricted` : le joueur concerné ne voit pas le bouton d'achat (message neutre : « Les coffres se gagnent avec les cadeaux et les quêtes »). Ses coffres gagnés s'ouvrent normalement, avec les mêmes chances affichées.
- Chances visibles **avant l'achat** (vitrine des coffres et écran du coffre) et **avant l'ouverture**.

---

## 9. Critères d'acceptation (testables)

- [ ] Pour chaque coffre et chaque nombre de Limited possédés (0 à 5), la somme des chances **non arrondies** renvoyées par `ChestRules.Odds` vaut 1 à 1e-12 près ; les pourcentages affichés sont ceux du §3 (± 1 unité de la dernière décimale).
- [ ] Chaque pourcentage affiché respecte l'arrondi du §2.3 (au moins 4 décimales au-delà du 1er chiffre non nul) ; la mention d'arrondi est présente.
- [ ] Le bouton « Détails » (« Details ») porte un mot, est visible avant l'achat, à la manette, au tactile et à la souris.
- [ ] Pitié : compteur alpin à 9 → la table affichée est celle du §4 (aucun Commun ni Rare) ; après l'ouverture, retour à la table normale.
- [ ] Chocolat : 2 tasses bues → givré affiché 3,00 %, diamant 1 sur 667 ; à la fin de la 1re tasse, 2,50 % et 1 sur 800, sans rouvrir l'écran.
- [ ] Doublon : un objet possédé garde sa ligne avec « déjà possédé → N éclats » ; une potion à 10 charges affiche ses éclats.
- [ ] Limited : un profil `_DEV` qui possède `LtdCometIce` ne voit plus sa ligne ; les autres lignes passent de m = 5 à m = 4 ; 1 000 000 de tirages forcés (graine fixe) ne donnent jamais un 2e `LtdCometIce`.
- [ ] Garde-fou : `Apply` forcé d'un Limited déjà possédé → +1 000 éclats, aucun numéro, une anomalie journalisée.
- [ ] Player Emulator réglé sur un pays restreint : pas de bouton d'achat de coffre ; un coffre du cadeau du jour s'ouvre, chances affichées.

---

## 10. Simulation

Commande : `PYTHONIOENCODING=utf-8 py -3 -I -X utf8 tools/validation/economy_chest_launch_sim.py [-v]` (Python standard, calcul exact en fractions, aucune graine). Sortie du 2026-12-10 : « Résultat : TOUS LES CONTRÔLES PASSENT (20/20) ».
- D1 somme exacte 100 % ; D2 arrondi dans la borne, mention obligatoire (écart maximal 0,001987 point) ; D3 pitié ; D4 variantes et plafond ; D5 doublons.
- **Seuil écrit pendant la simulation, en le disant** : D2 demandait d'abord un écart « < 0,001 point » ; le coffre en pin donne 0,002 point (28 lignes arrondies). Le contrôle vérifie maintenant la borne d'arrondi exacte et un plafond de 0,01 point.
