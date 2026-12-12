# Courbe des euros par seconde : aujourd'hui, A, A' et B

Dernière mise à jour : 2026-12-12 (v3 : A' choisie (DEC-168), jalons des lignes sans fin simulés au §7 ; v2 : DEC-166 appliqué au début, proposition A' au §5, repères de l'audit des débuts au §6)
Auteur : game-economy-designer. Statut : A **validée** par le créateur (DEC-166), à brancher par le Lead ; **A' proposée** (aucune valeur changée). Simulation **exécutée localement** le 2026-12-12.
Demande : DEC-165, « à discuter : €/s qui grimpe beaucoup plus fort (simulation d'abord), temps mort vers 11 min » ; puis, après DEC-166, « après 30 min, A devient trop stable ; monter plus fort vers 45 min, sentir nettement les paliers ».
Simulateur : `py -3 -I -X utf8 tools/validation/economy_curve_eps_sim.py` (11 contrôles, tous passent). Graphique : `COURBE_EUROS_PAR_SECONDE.png` (même script, avec `--png`, sans `-I`).

![Euros par seconde, 0 à 60 min : aujourd'hui, A et A'](COURBE_EUROS_PAR_SECONDE.png)

## 1. Ce que le jeu fait aujourd'hui (avec DEC-166)

Joueur moyen qui sert au guichet. Primes, Fête ×2 et boosts non comptés.

| | 5 min | 10 min | 15 min | 30 min | 60 min | Gagné à 60 min |
|---|---|---|---|---|---|---|
| Aujourd'hui | 120 €/s | 272 €/s | 545 €/s | 842 €/s | 1,5 k €/s | 2,9 M € |

- **DEC-166 avance le carnet de 12:12 à 9:38** (`NOUVEAU_DEBUT_ECONOMIE.md` §13.10). Le 2e guichet passe après le carnet et le téléski s'améliore par sa fiche. Tout ce qui suit le carnet démarre donc environ 3 min plus tôt : les chiffres de la v1 de cette page sont décalés d'autant.
- **Ton test de midi est retrouvé** (jeu d'avant DEC-166, 1,5 min de retard sur le joueur moyen) : 272 €/s à 15 min et 422 €/s à 18 min. Tu avais vu 278 et 420-600.
- **Pourquoi ça grimpe peu** : après le carnet, le jeu suit encore l'ancienne courbe (recette × temps^0,9). La courbe B (paliers de renommée, DEC-093) est prête dans `Config/EconomyRenown`, mais elle n'est **pas allumée** (`Enabled = false`).
- **Le temps mort vers 11 min est réglé** (DEC-166). Entre Léa et le carnet, la plus longue attente passe de 52 s à 45 s. La part des euros qui n'ajoutent aucun €/s tombe de 48 % à 24 % : il reste l'apparence du guichet, la caisse, le terminal et les pastilles du téléski achetées par la fiche.

## 2. Les courbes comparées

| €/s | 15 min | 20 min | 30 min | 45 min | 60 min | 2 h | 3 h | Gagné à 60 min |
|---|---|---|---|---|---|---|---|---|
| Aujourd'hui | 545 | 626 | 842 | 1,1 k | 1,5 k | — | — | 2,9 M € |
| **A (validée)** | 1,5 k | 2,2 k | 5,9 k | 15,2 k | 61,2 k | 137 k | 1,0 M | 36 M € |
| **A' (§5)** | 1,5 k | 2,2 k | **5,9 k** | **85,4 k** | **133,5 k** | 948 k | 6,0 M | 125 M € |
| B (départ express) | 2,6 k | 7,3 k | 61,1 k | 101 k | 137 k | 1,1 M | 5,1 M | 197 M € |

Jusqu'au carnet (9:38), les 4 courbes sont identiques.

**A : allumer la courbe B de DEC-093** (validée par DEC-166, branchement demain par le Lead)
- 10 paliers de renommée. On passe chacun par un grand achat, et la recette fait un saut. Le carnet ouvre le palier 1 : environ 240 → 500 €/s (×2,1).
- Dans un palier, des niveaux sans fin sur 6 lignes (arche, téléski, télésiège, guichet, location, café). Chaque niveau coûte environ 0,3 à 1 min de recette.
- Rythme : le €/s double toutes les 5 min environ jusqu'au palier 2 (23:34, ×1,5), puis toutes les 12 min environ ; le palier 3 arrive vers 57:46 (×1,5).
- Attentes : 34 s au plus du carnet à 15 min, 70 s au plus de 15 à 60 min ; 204 achats par heure.
- Sécurité : le contenu du lancement est fini en 28,9 h. La limite 2^53 est atteinte à 64,9 h.

**B : « départ express »** : les mêmes objets que A, mais les paliers 1 et 2 coûtent 2,5 fois moins de minutes de recette, le palier 3 deux fois moins. On atteint 1 M €/s vers 2 h. Défauts : 367 achats par heure (un toutes les 10 s), et il s'essouffle de 33 à 60 min. Il reste un réglage possible.

## 3. Pourquoi A plutôt que B (rappel de la v1)

1. A grimpe vraiment : ×7 à 30 min et ×41 à 60 min par rapport à aujourd'hui.
2. Tout est déjà chiffré objet par objet et validé (DEC-093, DEC-144) : il faut seulement le brancher (`ARGENT_QUI_ACCELERE.md` §24, avec la précision du point 11 : le palier 1 s'ouvre au carnet, vers 9:40).
3. B monte plus vite au début, mais s'essouffle au mauvais moment et demande un achat toutes les 10 s.

## 4. Ce qu'il faut pour allumer A (Lead, puis QA)

`Limits.MaxCents` de 1e14 à 9e15 (aller-retour de sauvegarde vérifié en Studio) ; gardes de gains à formules (`EconomyRenown.Guards`) ; renommée et affluence sur toute recette client ; niveaux sans fin par palier ; migration des profils (place de test d'abord) ; format court de l'argent ; specs qui figent des prix. Détail : `ARGENT_QUI_ACCELERE.md` §24. Puis `EconomyRenown.Enabled = true` après un Play. Relecture par un 2e agent obligatoire (argent, sauvegarde).

## 5. Proposition A' : des paliers qu'on sent (2026-12-12, à montrer au créateur)

Demande : « après 30 min, A devient trop stable ; plus de pente entre 30 et 60 min, un palier vers 40-45 min avec un gros saut ×2 ; ne pas casser A avant 30 min, ni 2^53, ni les attentes (70 s au plus après 15 min) ». **Rien n'est branché.**

**Ce qui change par rapport à A (3 réglages, mêmes objets, même ordre)**

| Réglage | A | A' |
|---|---|---|
| Fin du palier 2 (objets prévus après 30 min de jeu) | prix normaux | **2,14 fois moins de minutes de recette** : le palier 3 arrive à **43:00** au lieu de 57:46 |
| Saut du palier 3 (grand achat) | ×1,5 | **×2** : renommée ×1,30 de plus, gardée ensuite ; les prix des paliers 3 et suivants ×1,30, pour que le rythme en minutes de recette reste le même |
| Durée du palier 3 | ~70 min | **2 fois plus courte** (palier 4 à 78 min au lieu de 128 min) |
| Ensuite | — | A, avec 50 min d'avance et des montants ×1,30 |

**Valeurs demandées (joueur moyen, €/s)**

| | 30 min | 45 min | 60 min | Gagné à 60 min |
|---|---|---|---|---|
| A | 5,9 k | 15,2 k | 61,2 k | 36 M € |
| **A'** | **5,9 k** | **85,4 k** | **133,5 k** | 125 M € |

**Les sauts qu'on voit sur le graphique** (recette juste après le grand achat / juste avant) :

| | Carnet (palier 1) | Palier 2 | Palier 3 |
|---|---|---|---|
| A | 9:38, ×2,1 | 23:34, ×1,5 | 57:46, ×1,5 |
| A' | 9:38, ×2,1 | 23:34, ×1,5 | **43:00, ×2,0** |

- **Pente** : de 30 à 60 min, A' fait ×22 (A : ×10). Entre 30 et 43 min, le €/s double toutes les 5 min environ ; puis le saut ×2 ; puis il double toutes les 23 min environ dans le palier 3 (A : 46 min).
- **Attentes** : 34 s au plus du carnet à 15 min et 70 s au plus de 15 à 60 min (la plus longue est avant 30 min, donc la même que A). Il y a 329 achats par heure de 15 à 60 min, un toutes les 11 s (A : 18 s ; B : 10 s).
- **Sécurité** : contenu du lancement fini en 28,1 h (A : 28,9 h ; minimum permis 27 h). Seuil 2^53 à 64,1 h (A : 64,9 h ; minimum 58 h). Solde maximal à 35 h : 22 % de `MaxCents` (estimé, A ×1,30 avec l'avance).
- **Prix** : A' plaît par le saut ×2, mais il est en avance sur A pendant toute la suite (×7 à 2 h, ×3 à 6 h). Si cela paraît trop riche, on peut garder le palier 3 aussi long que dans A (vitesse 1) : le saut ×2 à 43 min reste, mais le €/s redevient plat de 45 à 60 min. C'est justement ce que le créateur ne veut pas : d'où la vitesse 2.
- **Modèle** : le même que B (déformation du temps de A : diviser les prix d'un tronçon par s revient à y faire passer le temps s fois plus vite), plus la renommée ×1,30 dès le palier 3. Toutes les heures de A sont décalées au carnet du nouveau début (9:38), comme le jeu le fera : le palier 1 s'ouvre à l'achat du carnet.

**Si le créateur choisit A'** : recalculer `Config/EconomyRenown` (paliers 2 et 3 et prix des paliers 3 et suivants) avec `economy_curve_b_sim.py --write` à partir de ces 3 réglages, puis repasser `economy_accel_sim`, `economy_curve_b_sim` et ce simulateur. C'est le travail de l'agent économie (une passe), avant le branchement du Lead : A et A' se branchent de la même façon.

## 6. Les deux repères de l'audit des débuts (DEC-163) : où on en est

Repères tirés de l'audit des débuts de 20 jeux : **chaque achat se rembourse en 2 min environ** (25 s pour le tout premier), et **un achat possible toutes les 20 à 40 s** pendant les 15 premières minutes. Mesuré par le même simulateur (joueur moyen, cinématique et carrousel retirés ; « se rembourse » = prix ÷ €/s ajoutés, coup de pouce compris).

| | 1er achat | Remboursement 0-15 min (médian / pire) | Remboursement 15-60 min (médian) | Écart entre 2 achats 0-15 min (médian / pire) | Écarts de 40 s au plus |
|---|---|---|---|---|---|
| Repère | 25 s | ~2 min | ~2 min | 20 à 40 s | tous |
| Aujourd'hui | **17 s** | 3 min / 25 min | 26 min (approché) | 14 s / **121 s** | 89 % |
| A | **17 s** | 7 min / 98 min | 15 min | 6 s / 45 s | 97 % |
| A' | **17 s** | 7 min / 98 min | 14 min | 6 s / 45 s | 97 % |

**Lecture**
- **Fréquence : on y est**, et même au-delà : un achat toutes les 6 à 14 s en médiane. Le seul trou est celui d'aujourd'hui entre le carnet et 15 min (121 s) : A le comble (45 s au plus).
- **1er achat : on y est** (arche, 600 €, remboursée en 17 s).
- **Remboursement : on est loin**, 7 à 8 fois trop long. Seuls les **grands achats des paliers** sont dans le repère : 65 à 236 s (médiane ~2 min). Les autres achats coûtent 0,3 à 1 min de recette et ne l'augmentent que de 3 % environ : ils se remboursent en 15 min. C'est voulu par la courbe B (beaucoup de petits achats), mais le joueur ne le sent pas.
- Au début, 17 achats sur 38 n'ajoutent aucun €/s : Léa (pour celui qui sert déjà), apparence, caisse, terminal, pastilles du téléski, 2e guichet. Le café (3 000 € pour +2,2 €/s) se rembourse en 23 min.

**Deux pistes (rien n'est branché ; à simuler avant)**
1. **Des jalons sur les lignes sans fin** : tous les 10 niveaux d'une ligne, la recette de cette ligne double. Chaque jalon se rembourse alors en 2 à 3 min, et il en tombe un toutes les 3 à 5 min. Pour garder les repères de la courbe B (heures des paliers, 2^53, 29 h), on baisse d'autant le gain des niveaux ordinaires. C'est le principe classique des tycoons (étudié, pas copié). Passe par `economy_curve_b_sim`.
2. **Montrer le gain de chaque achat du début**, y compris ceux qui ne donnent pas d'€/s. Le Lead le fait déjà pour `TBar1` (« Téléski +25 % »). Il faudrait aussi « Guichet +33 % » pour la caisse et le terminal, ou « +X €/s quand tu ne sers pas » pour Léa. Le café sert surtout à lancer la cinématique : sa plaque peut le dire (« ouvre le téléski ») plutôt que de montrer un « +€/s » faible. Aucun prix ne change, donc le carnet ne bouge pas.

## 7. Baisser le remboursement : les jalons « ×2 tous les 10 niveaux » sur A' (2026-12-12, demande du créateur après DEC-168)

Demande : A' est choisie (DEC-168) et le créateur veut **nettement baisser** le temps de remboursement des achats (cible
~2 min), en simulant « ×2 tous les 10 niveaux de chaque ligne sans fin ». Les gros achats de fin de partie (grand chalet,
chalets et hôtels 2 et 3) restent hors cible ; ils tombent tous après 60 min, donc hors de ces mesures.
Simulateur : `py -3 -I -X utf8 tools/validation/economy_curve_milestones_sim.py` (A' reconstruit comme au §5 ; 7 contrôles,
environ 75 s). **Simulation seulement : aucune valeur de Config, aucun code.** Statut : **exécuté localement le 2026-12-12**.

### 7.1 Résultat en une phrase

**La cible de 2 min n'est pas atteignable par cette piste, ni par aucun partage des gains entre les achats** : le
remboursement typique est fixé par la pente de la courbe. Le jalon change *quel* achat se rembourse vite, pas la médiane.

**La borne** (ordre de grandeur) : si le joueur dépense ~45 % de sa recette en achats qui l'augmentent, le remboursement typique
vaut P ≈ 27 min ÷ ln(G), G étant la croissance de la recette par heure. Pour P = 2 min il faut **G ≈ ×700 000 par heure** ;
A' fait **×400 par heure** de 15 à 60 min. Au-delà, le contenu du lancement finirait en quelques heures et la limite 2^53
serait franchie bien avant 58 h. La médiane mesurée (14 min) est plus haute que la borne (4,5 min) parce que plus de la moitié
des achats ne rapportent rien (apparences, village, styles) et que les sauts de palier portent une grande part de la pente.

### 7.2 Ce que la simulation donne (A', joueur moyen)

Remboursement = prix ÷ recette ajoutée par l'achat, jalon compris. « 0-15 min » = nouveau début (plaques, €/s affichés, coup de
pouce compris) + achats entre le carnet et 15 min ; les jalons n'existent qu'après le carnet.

| Variante | 0-15 min médian / pire | 15-60 min médian / pire | ≤ 2,5 min (15-60) | Achats/h | Attente max | Paliers 2 à 6 | Contenu fini | 2^53 |
|---|---|---|---|---|---|---|---|---|
| **A' (avant)** | 417 s / 98 min | 852 s / 168 min | 3 % | 329 | 70 s | — | 28,1 h | 64,1 h |
| Règle littérale, brute (toute la ligne ×2) | 417 s / 98 min | 815 s / 155 min | 9 % | 443 | 70 s | p4 à 57:10, p6 à 1:14 h (A' : 78:16 et 4:09 h) | **1,3 h** | recette ×2,7·10¹¹ à 35 h |
| Règle littérale, recalée | idem | 885 s / 2 555 min | 8 % | 385 | 68 s | −24 % à −36 % | **3,1 h** | recette ×62 à 35 h |
| Bloc ×2 / 10 niveaux, recalé | idem | 886 s / 5 949 min | 7 % | 361 | 68 s | p4 −12 % (calage impossible) | 27,9 h | 64,1 h |
| **Bloc ×2 / 5 niveaux, recalé** | idem | **965 s / 164 min** | 6 % | 331 | 68 s | ±0,5 % | 28,3 h | 64,1 h |
| Bloc ×2 / 3 niveaux, recalé | idem | 947 s / 206 min | 5 % | 320 | 68 s | ±0,5 % | 27,9 h | 64,1 h |
| Bloc ×2 / 2 niveaux, recalé | idem | 911 s / 190 min | 2 % | 323 | 62 s | ±0,5 % | 28,0 h | 64,1 h |

Le seuil 2^53 est **estimé** à partir du rapport de recette à 35 h contre A' (64,1 h × rapport) : « 64,1 h » signifie rapport = 1,00 ; la
vérification complète en Studio reste celle de `economy_accel_sim` (contrôle 5).

Deux façons de lire la règle « ×2 tous les 10 niveaux » :
- **Littérale** (la recette *de la ligne entière* double, achats passés et futurs) : le gain **se compose** (6 lignes, 384 niveaux
  par ligne à la fin des 10 paliers, donc jusqu'à 38 doublements). Sans recalage, le contenu du lancement finit en **1,3 h**.
  Recalée (points des niveaux ordinaires réduits jusqu'au plancher), elle n'y arrive pas : les paliers 4 à 6 s'ouvrent 24 à 36 %
  trop tôt et le contenu finit en 3,1 h. **Cassée sur les 2 garde-fous.**
- **Par bloc** (les 10 derniers niveaux de la ligne valent ×2 quand on achète le 10e) : gain linéaire, donc recalable.
  Les paliers restent à ±0,5 % de A et les 3 garde-fous tiennent, sauf le calage du bloc de 10 dans la tranche 3 (un seul jalon par
  ligne : le palier 4 s'ouvre 12 % trop tôt).

### 7.3 Ce que les jalons font vraiment (bloc ×2 tous les 5 niveaux, retenu)

| 15-60 min | Achats | Remboursement médian |
|---|---|---|
| Jalons (le 5e, 10e, 15e... niveau de chaque ligne) | 23 (un toutes les ~2 min) | **264 s (4,4 min)** |
| Niveaux ordinaires | 209 | 993 s (16,6 min), contre 852 s avant |
| Tous les achats | 232 | 965 s, contre 852 s |

- Un **gros bond de recette toutes les ~2 min** (le jalon double les 5 derniers niveaux de la ligne) : c'est le ressenti du
  créateur (« chaque jalon se rembourse en 2 à 3 min », §6 piste 1), à 4,4 min en médiane dans la simulation. Mais comme la somme
  des gains est fixée par la courbe, **les niveaux ordinaires se remboursent un peu plus lentement** (+17 %).
- Les 2 gardes-fous « contenu ≥ 27 h » et « 2^53 après 58 h » tiennent (28,3 h et 64,1 h) ; l'attente reste à 68 s (≤ 70 s).
- De 0 à 15 min rien ne bouge : 417 s en médiane (les plaques d'avant le carnet), les jalons ne commencent qu'au 5e niveau d'une
  ligne sans fin.

### 7.4 Réglage proposé (rien de branché)

1. **Ne pas promettre 2 min** de remboursement moyen : la pente d'A' (×400 par heure) le permet à 4 à 5 min au mieux, et seulement
   si tous les achats rapportent. Un tycoon ne tient pas ×700 000 par heure.
2. **Jalon par bloc ×2 tous les 5 niveaux de chaque ligne sans fin, pendant les 5 premiers paliers** (≈ 3,5 h de jeu), points des
   niveaux ordinaires recalés par palier (×1,03 ; ×0,42 ; ×0,51 ; ×0,60 ; ×0,17 sur les tranches 1 à 5 : valeurs du simulateur,
   à régénérer avec `economy_curve_b_sim --write` si on le branche). Au-delà du palier 5 : plus de jalon (la boucle y est déjà
   lente par construction). Jalon affiché sur la ligne (« dans 3 niveaux : le téléski rapporte ×2 »).
3. Pour **vraiment** raccourcir le remboursement des **15 premières minutes** : ajouter des achats qui rapportent des €/s avant le
   carnet (pastilles suivantes du café ou de la location, §6 piste 2) ; c'est du contenu nouveau, à décider par le créateur.
4. À vérifier en Play par QA avant de brancher : lisibilité du jalon (flèche « Améliorer », gain annoncé) et rythme (un jalon
   toutes les ~2 min de 15 à 60 min).
