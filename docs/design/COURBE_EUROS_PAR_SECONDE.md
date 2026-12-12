# Courbe des euros par seconde : aujourd'hui, A, A' et B

Dernière mise à jour : 2026-12-12 (v2 : DEC-166 appliqué au début, proposition A' au §5, repères de l'audit des débuts au §6)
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
