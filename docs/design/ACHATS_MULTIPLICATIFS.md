# Achats qui multiplient la recette (DEC-169, étape 1)

Dernière mise à jour : 2026-12-12 (soir). Auteur : game-economy-designer.
Statut : **simulation exécutée localement**. Aucune valeur de Config, aucun code changé.
Simulateur : `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py [-v]` (11 contrôles, tous passent, moins d'1 s).

## En bref (pour le créateur)

1. **Chaque achat multiplie toute la recette**, et le plafond de 80 skieurs ne bloque plus rien. À 1 h, le joueur moyen fait **730 k €/s**, contre environ 6 000 €/s au test des amis.
2. **« +10 % » sur tous les achats du jeu est impossible avec la limite de l'argent (2^53).** Le jeu dépasserait la limite vers 4 h 30 au lieu de 58 h. L'autre solution, garder les montants, imposerait d'attendre jusqu'à 76 min entre deux achats.
3. Recommandation : **+10 % par achat pendant les 40 premières minutes**, puis le pourcentage baisse à chaque palier : +6 %, +3,5 %, +2 %, et environ +0,5 % après 9 h. Sur la plaque, on affiche aussi le gain en €/s, qui reste un gros chiffre (« +1,2 M €/s »).
4. Il y a un achat toutes les 35 à 45 s jusqu'à 1 h, puis toutes les 1,5 à 2,5 min. Le contenu dure toujours 28 h. Le €/s dépasse la courbe A' ×2 du carnet jusqu'à 5 h (×2,4 à 1 h, ×4 à 2 h).
5. Le prix à payer : au-delà de 5 h, les achats rapportent peu (+0,3 à +1,2 %). Le plaisir de fin de partie doit alors venir des paliers, des coffres et des saisons. Une autre voie serait de lever la limite 2^53, mais c'est un gros chantier (question 2).

## 1. Pourquoi pas « +10 % » partout

La limite : l'argent est un entier exact jusqu'à 2^53 (≈ 9 000 000 Md, en euros du jeu depuis DEC-126). Avec les saisons, un prix de 10 min de recette doit rester sous cette limite jusqu'à 58 h au moins. Sur 28 h de contenu, la recette peut donc grandir d'environ **×10^10 en tout**, sauts de paliers compris.

| Variante (joueur moyen) | Ce qui casse |
|---|---|
| m constant, un achat toutes les 40 à 135 s (« rythme gardé ») | 2^53 atteint vers **10,9 h (5 %)**, 6,2 h (8 %), **4,6 h (10 %)**, 2,9 h (15 %) |
| m constant, croissance de A' gardée | écart entre deux achats jusqu'à **40 min (5 %)**, 63 min (8 %), **76 min (10 %)**, 108 min (15 %) ; 3 à 7 achats/h après 2 h |

**Le remboursement ne dépend presque pas du pourcentage.** Un achat glouton se rembourse en (écart entre deux achats) ÷ m, soit environ 1 ÷ (pente de la recette). Avec 5 %, 8 %, 10 % ou 15 % sur les paliers 1-2, la médiane reste de 5,4 à 5,9 min (contrôle M11). Le pourcentage change seulement **le nombre de clics** : 5 % donne un achat toutes les 18 s, 10 % toutes les 35 s, 15 % toutes les 50 s. Les 2 min de remboursement restent hors de portée (§7 de `COURBE_EUROS_PAR_SECONDE.md`).

## 2. Valeurs recommandées (un seul jeu, joueur central)

Palier 0 (avant le carnet) : **inchangé** (DEC-166, nouveau début validé). Seul l'affichage change (voir §5).

| Palier | Début (moyen) | Saut (A') | **+ par achat** | Écart visé | Achats | Prix × par achat | Prix × par niveau d'une ligne (6 lignes) | 1er achat → dernier | Ouvreur |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 7:50 (carnet) | ×2,08 | **10 %** | 40 s | 18 | 1,148 | 2,29 | 27,7 k → 291 k | (carnet, prix actuel) |
| 2 | 21:38 | ×1,48 | **10 %** | 40 s | 27 | 1,117 | 1,94 | 270 k → 4,76 M | 500 k |
| 3 | 41:16 | ×2 | **6 %** | 60 s | 33 | 1,083 | 1,62 | 9,1 M → 118 M | 9,7 M |
| 4 | 1:16 | ×1,67 | **3,5 %** | 75 s | 59 | 1,044 | 1,30 | 143 M → 1,75 Md | 133 M |
| 5 | 2:33 | ×1,52 | **2 %** | 90 s | 60 | 1,027 | 1,18 | 2,07 Md → 10,1 Md | 1,68 Md |
| 6 | 4:05 | ×1,67 | **1,5 %** | 105 s | 66 | 1,023 | 1,15 | 12,7 Md → 55,6 Md | 8,4 Md |
| 7 | 6:03 | ×1,5 | **1,2 %** | 120 s | 88 | 1,017 | 1,11 | 61 Md → 259 Md | 37 Md |
| 8 | 9:02 | ×1,66 | **0,7 %** | 135 s | 158 | 1,010 | 1,06 | 310 Md → 1,54 Bn | 160 Md |
| 9 | 15:03 | ×1,5 | **0,55 %** | 135 s | 131 | 1,009 | 1,05 | 1,47 Bn → 4,51 Bn | 802 Md |
| 10 | 20:01 | ×1,5 | **0,3 %** | 135 s | 213 | 1,005 | 1,03 | 4,53 Bn → 12,8 Bn | 2,47 Bn |

Règles de prix (celles qu'il faudra brancher) :
- Dans un palier, **chaque achat coûte (1 + m) × J^(1/(N−1)) fois le précédent**, J étant le saut d'entrée et N le nombre d'achats. Le prix suit la recette, mais un peu plus vite. Juste après un saut, tout paraît moins cher (écart d'environ 28 s au palier 1) ; en fin de palier, ça ralentit (≈ 58 s). Le joueur sent alors l'envie du palier suivant.
- **Ouvreur d'un palier** = 1,5 min de la recette de fin du palier précédent (règle actuelle d'ARGENT_QUI_ACCELERE §19). Les sauts sont ceux de A' (DEC-168).
- Prix arrondis à 3 chiffres significatifs (`RoundSignificant = 3`), calculés par le serveur.
- **SpendFactor revient à 1** : le ×2 de ce soir est déjà compris dans ces prix et ces recettes, qui partent de la référence R0 = A' ×2.

## 3. Ce que vivent les 3 profils (€/s affichés ; Fête, boosts, pourboires et car doré non comptés)

| Profil | 5 min | 10 min | 15 min | 30 min | 1 h | 2 h | 5 h | fin | Carnet | Contenu fini |
|---|---|---|---|---|---|---|---|---|---|---|
| Aujourd'hui (test des amis) | ~240 | ~540 | ~1,1 k | ~1,7 k | **~6 k (plat)** | — | — | — | — | — |
| R0 = A' ×2 (référence lissée) | 283 | 1,45 k | 3,07 k | 25 k | 305 k | 2,23 M | 90 M | 155 Md | 7:50 | 28,1 h |
| **Moyen** | 283 | 1,46 k | 3,13 k | 28,4 k | **732 k** | **9,1 M** | 262 M | 77,8 Md | 7:50 | **28,1 h** |
| **Rapide** | 556 | 2,68 k | 5,73 k | 101 k | 1,74 M | 22,6 M | 848 M | 97 Md | 6:20 | **22,4 h** |
| **Améliore peu** | 168 | 408 | 1,37 k | 7,0 k | 231 k | 3,5 M | 76 M | 66 Md | 10:55 | **33,6 h** |

| Profil | Remboursement médian / pire : carnet-15 min · 15-60 min · 1-5 h · après 5 h | Écart médian entre achats (mêmes fenêtres) | Plus longue attente | Achats/h avant / après 2 h |
|---|---|---|---|---|
| Moyen | 5,7 / 7,4 · 7,9 / 18 · 65 / 118 · 390 / 919 min | 35 · 46 · 85 · 131 s | 174 s | 64 / 29 |
| Rapide | 5,0 / 7,1 · 9,4 / 19 · 62 / 121 · 322 / 735 min | 31 · 38 · 72 · 106 s | 139 s | — |
| Améliore peu | 5,8 / 6,5 · 8,1 / 15 · 47 / 107 · 446 / 1 081 min | 45 · 55 · 98 · 154 s | 207 s | — |
| R0 (référence) | 5,8 · 8,5 · 55 · 269 min (médianes) | 35 · 46 · 85 · 131 s | 174 s | — |

**Garde-fous** (moyen) : 2^53 atteint vers **61,8 h** (minimum 58 h ; la référence R0 en est à 57,0 h dans ce modèle, et à 58,1 h dans `economy_fast_options_sim`). Plus gros prix du contenu : 12,8 Bn. Solde maximal à 35 h : 0,5 % de `MaxCents` (moyen) et **34 % pour le rapide**, qui attend la sortie des saisons. Une fois la station pleine (80 skieurs), la recette continue de monter : ×148 000 jusqu'à 5 h dans le modèle.

## 4. Le prix de ce choix

- **Démarrage fort, fin lente.** Le budget de croissance est fixe : ce qu'on donne à la 1re heure (palier 3 : ×6,8 au lieu de ×2,5) manque plus tard. Remboursement médian de 1 à 5 h : 65 min (R0 : 55). Après 5 h : 6,5 h (R0 : 4,5 h). **Le contrôle M8 a été relâché après un premier échec.** Sa 1re version exigeait « dans chaque fenêtre, remboursement médian ≤ celui de R0 ». La recommandation échouait : 65,2 min contre 55,3 de 1 à 5 h, et 390,1 min contre 268,7 après 5 h. Le seuil d'après 1 h a ensuite été porté à 1,5 fois R0, sans changer aucune valeur de la recommandation. C'est donc le coût accepté du démarrage plus fort, pas une cible tenue.
- **« Améliore peu » décroche.** Avec des achats qui se multiplient, celui qui attend prend du retard vite : à 1 h, il a 3 fois moins que le moyen (231 k contre 732 k). Parades : un bouton « Tout acheter » dans le menu Améliorer, et le guide qui pointe vers le menu (déjà prévu pour Léa).
- **Fin de partie** (après 9 h, +0,3 à +0,7 % par achat) : on ne sent pas le pourcentage. On sent seulement le gain affiché en €/s, les sauts de palier, les coffres (DEC-170) et les saisons.

## 5. Ce qu'il faudrait changer (étape 2, Lead, avec relecture par un 2e agent ; argent et sauvegarde)

1. **Recette** (VisitorService, règles de dépense) : recette client = base × renommée[palier] × Π(1 + m du palier de chaque achat possédé). Le multiplicateur se **déduit de ce que le joueur possède**, sans champ de sauvegarde et jamais d'une heure. Il s'applique à toute recette client (forfait, location, café, buvette, part automatique), jamais aux primes. `MaxSimulated = 80` ne change pas : les achats « plus de skieurs » gardent leur effet visible, et leur effet en argent devient « +m % ».
2. **Prix des plaques et du menu Améliorer** : un nouveau tableau par palier (1er prix, facteur k, nombre d'achats, m), généré par le simulateur (`--write` à ajouter à l'étape 2). Il remplace les prix d'après le carnet d'`EconomyRenown` (même clés, même ordre). Le palier 0 (avant le carnet) ne change pas.
3. **Niveaux sans fin** : les N achats d'un palier se répartissent sur les lignes ouvertes (6 lignes au départ, puis les bâtiments), avec un facteur k^L par niveau sur une ligne. La règle « l'ouvreur demande la tranche complète » est gardée.
4. **Affichage « +x % »** (ui-ux) sur chaque plaque et chaque carte du menu Améliorer : « +1,2 M €/s · +3,5 % · prix ». Le % a une décimale sous 10 %, et le gain en €/s est arrondi vers le bas. Avant le carnet, le % est le gain réel de la plaque. Les plaques sans recette gardent leur rôle écrit (« ouvre le téléski »).
5. **SpendFactor → 1.** WelcomeBoost reste celui du palier 0.
6. **Gardes** : R_ref (earnRate, largeCredit) inclut le multiplicateur des achats. `MaxCents` passe à 9e15 (déjà prévu). Les plafonds hors ligne et quêtes, ainsi que les prix des coffres en minutes de recette, sont recalculés par palier (refStart / refEnd).
7. **Migration des sauvegardes** (étape 3, accord du créateur, `_DEV` d'abord) : même méthode qu'ARGENT_QUI_ACCELERE §23. On cherche l'heure équivalente d'après `totalEarned`, on convertit le solde (borné à `MaxCents`) et on garde une copie (`renownBackup`). Les achats possédés donnent directement le multiplicateur ; les niveaux sans fin sont recomptés.
8. **Specs qui figent des prix** (liste d'ARGENT_QUI_ACCELERE §24 point 9) : à revoir au branchement.
9. **Économie (moi, avant l'étape 2)** : écrire la Config générée et son contrôle Config ↔ sim, puis relancer `economy_accel_sim`, `economy_curve_b_sim` et `economy_fast_options_sim`.

## 6. Questions pour le créateur

1. Accepter des **% qui baissent à chaque palier** (+10 % → +0,3 %), avec le gain en €/s toujours affiché ?
2. Ou **lever la limite 2^53** (argent stocké en nombre à virgule au-delà de 9 000 000 Md, nouveaux suffixes) pour garder +10 % partout ? Avec le rythme recommandé, la recette atteindrait 10^40 €/s à la fin. C'est un gros chantier pour le Lead (sauvegarde, gardes, affichage), à décider avec lui.
3. Ajouter un bouton **« Tout acheter »** au menu Améliorer, pour que le joueur « améliore peu » ne décroche pas ?

## 7. Modèle et limites

- Joueur glouton qui achète dans l'ordre. Recette = base × efficacité (moyen 1 ; rapide 1,25 ; améliore peu 0,85, qui attend d'avoir 2 fois le prix et 45 s entre deux achats après le carnet). Saisons d'`economy_accel_sim` (6 h, ×1,5 puis ×1,6), sorties au calendrier.
- Le palier 0 est **résumé** en 2 tronçons calés sur R0 (283 €/s à 5 min, carnet 7:53). Son vrai rythme et son vrai remboursement sont ceux d'`economy_fast_options_sim` (309 s médian), exclus des mesures ci-dessus. Les chiffres du palier 0 pour le profil « améliore peu » sont approchés.
- R0 est « lissé » (croissance régulière dans chaque palier) : il colle à A' ×2 publiée à ±18 % de 45 min à 3 h. Entre 15 et 30 min, A' réelle monte moins vite au début du palier 2 que la version lissée.
- Les heures « 2^53 » sont des estimations (prix de 10 min de recette, saisons prolongées). La vérification de référence reste le contrôle 5 d'`economy_accel_sim`, après le `--write`.
- Le plafond de 80 skieurs est modélisé comme « 6 + 2 par achat » : il sert à montrer que la recette ne dépend plus du nombre de skieurs, pas à prédire l'heure où la station est pleine.

## 8. Vérification (exécutée localement le 2026-12-12)

`py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py` → « Résultat : TOUS LES CONTRÔLES PASSENT (11 sur 11) ». Contrôles : M1 (référence A' ×2 retrouvée), M2 et M3 (m constant refusé), M4 (contenu 27-31 h, rapide ≥ 20 h), M5 (2^53 ≥ 58 h, solde ≤ 50 % de MaxCents), M6 (au-dessus de R0 de 15 min à 5 h, ≥ 10 fois le plateau du test à 1 h), M7 (rythme), M8 (remboursement), M9 (plafond de 80 sans effet), M10 (prix entiers et croissants), M11 (sensibilité 5 à 15 %).

**Deux contrôles relâchés après un premier échec** (même jour, avant le commit) :
- **M8** : la 1re version demandait « médiane ≤ R0 dans chaque fenêtre ». Elle échouait après 1 h (65,2 contre 55,3 min ; 390,1 contre 268,7 min). Elle est devenue « ≤ R0 jusqu'à 1 h, ≤ 1,5 × R0 après » (§4).
- **M11** : la 1re version disait « avec 8 à 15 %, écart médian de 30 à 90 s du carnet à 15 min ; avec 5 %, moins de 30 s ». Elle échouait, car 8 % donne 28 s. Elle est devenue « 10 et 15 % dans 30-90 s ; 5 et 8 % sous 30 s ».

Les premières exécutions donnaient 6 sur 11, puis 9 sur 11. Entre les deux, deux choses ont changé. Le modèle a été corrigé : carnet à 7:53, attente du profil « améliore peu » comptée seulement après le carnet, saisons sorties au calendrier. Les valeurs de la recommandation ont été retouchées : paliers 1-2 à 40 s, et paliers 3 à 10. Ensuite, seuls ces deux seuils ont changé.
