# Achats qui multiplient la recette (DEC-169, étape 1 ; mise à jour DEC-171 du 2026-12-13)

Dernière mise à jour : 2026-12-13. Auteur : game-economy-designer.
Statut : **simulation exécutée localement**. Aucune valeur de Config, aucun code changé.
Simulateur : `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py [-v]` (moins d'1 s). Il contient deux scénarios : la version DEC-169 d'hier (11 contrôles, 11 sur 11) et la **version DEC-171** (10 contrôles, **8 sur 10**, deux échecs gardés et expliqués ci-dessous).

## Version DEC-171 (13/12) : ce que dit la nouvelle cible

**En 5 lignes (pour le créateur)**

1. **Cible tenue au début :** le joueur moyen fait **14,6 k €/s à 17 min** (3,8 k dans la version d'hier, 800 dans le jeu actuel) et **1,4 Md €/s à 1 h**. Chaque achat de la 1re heure se rembourse en **3,0 à 3,7 min** (médiane ; le pire fait 5,5 min).
2. **Le prix :** rembourser en 3 min veut dire que la recette est multipliée par 2,7 toutes les 3 min. Cela consomme la limite 2^53 en un peu plus de 3 heures. **« 2 à 4 min » et « 27 h de contenu » sont incompatibles ; on garde le début.** Le contenu du lancement finit à **3 h 30** (moyen), 2 h 50 (rapide), 4 h 10 (améliore peu).
3. **Après 1 h :** 5 grands sauts réguliers (×1,6 à ×1,7, toutes les ~30 min), plus de petits achats (+3,5 % qui baissent à +1,5 %), remboursement 1 à 2 h. Il n'y a **aucune pente molle** : la recette fait au moins ×3,9 par heure jusqu'à la fin, puis **plus rien à acheter** (fin assumée). La grande montagne et le sommet viendront en mise à jour : la recette finale (176 Md €/s) laisse **×14 de marge** avant la limite.
4. **Rythme :** un achat toutes les 15 à 20 s la 1re heure, soit **178 achats** (69 hier). À la manette, **le bouton « Tout acheter » devient obligatoire** : sans lui, le joueur « améliore peu » tombe à 0,05 % du moyen à 1 h.
5. **Deux cibles non tenues** (honnêtement) : « améliore peu » fait 5,7 k €/s à 17 min (×7 le jeu actuel) mais **12 % du moyen à 1 h** (seuil 15 %, impossible : les écarts s'accumulent à chaque achat) ; et le **creux du palier 0** (94 s d'attente entre 0:32 et 2:06) ne vient pas d'un prix, voir la fin de cette section.

**Les 3 profils** (€/s affichés ; Fête, boosts, pourboires et car doré non comptés ; « 5 h » = la recette finale, le contenu étant fini)

| Profil | 3 min | 5 min | 10 min | 17 min | 30 min | 1 h | 2 h | 5 h | Carnet | Contenu fini |
|---|---|---|---|---|---|---|---|---|---|---|
| **Moyen** | 115 | 283 | 2,14 k | **14,6 k** | 861 k | 1,4 Md | 15,7 Md | 176 Md | 7:50 | **3 h 31** |
| **Rapide** | 189 | 556 | 5,21 k | 62,8 k | 5,0 M | 6,3 Md | 44,7 Md | 221 Md | 6:20 | 2 h 49 |
| **Améliore peu** (avec « Tout acheter ») | 82 | 168 | 1,13 k | 5,71 k | 198 k | 164 M | 10,2 Md | 150 Md | 9:10 | 4 h 08 |
| Améliore peu (sans « Tout acheter ») | 82 | 168 | 408 | 1,82 k | 12,4 k | 732 k | 184 M | 71,6 Md | 10:55 | 5 h 32 |

| Profil | Remboursement médian / pire : carnet-17 min · 17-60 min · 1-5 h | Écart médian entre achats (mêmes fenêtres) | Achats la 1re heure | Heure de 2^53 |
|---|---|---|---|---|
| Moyen | 3,0 / 4,6 · 3,7 / 5,5 · 70 / 159 min | 18 · 15 · 113 s | 178 | jamais atteinte par un prix (le plus gros : 0,28 % de 2^53) ; le solde sature `MaxCents` à **17,7 h** si le joueur ne dépense plus après la fin |
| Rapide | 2,4 / 3,7 · 3,1 / 41,8 · 62 / 127 min | 15 · 12 · 96 s | 195 | 14,2 h (même sens) |
| Améliore peu | 3,6 / 5,2 · 4,1 / 6,5 · 68 / 187 min | 22 · 17 · 117 s | 144 | 20,8 h (même sens) |

(Le « pire » du rapide à 41,8 min vient de ce qu'il entre dans le palier 5 avant 1 h. Palier 0, inchangé : médiane 1,7 min, pire 12,3 min pour les plaques qui rapportent.)

**Valeurs recommandées (DEC-171)** : palier 0 inchangé ; ensuite, par palier : saut d'entrée J, gain par achat m, nombre d'achats, écart visé entre achats (le remboursement visé = écart ÷ m). L'ouvreur coûte 1,5 min de recette (paliers 1 à 4), 2,5 min (paliers 5 à 9) ; les prix d'un palier suivent la recette comme dans la version DEC-169 (règles de prix du §2 ci-dessous).

| Palier | Début → fin (moyen) | Saut J | + par achat | Achats | Écart | Remboursement visé |
|---|---|---|---|---|---|---|
| 1 (carnet) | 7:50 → 14:39 | ×2,08 | **10 %** | 21 | 19 s | 3,2 min |
| 2 | 16:09 → 23:48 | ×1,48 | **10 %** | 24 | 19 s | 3,2 min |
| 3 | 25:18 → 38:02 | ×2 | **8 %** | 40 | 19 s | 3,9 min |
| 4 | 39:32 → 1:03 | ×1,67 | **6 %** | 100 | 14 s | 3,9 min |
| 5 | 1:05 → 1:34 | ×1,6 | 3,5 % | 14 | 120 s | 57 min |
| 6 | 1:36 → 2:05 | ×1,6 | 3 % | 14 | 120 s | 67 min |
| 7 | 2:07 → 2:34 | ×1,6 | 2,5 % | 14 | 115 s | 77 min |
| 8 | 2:37 → 3:03 | ×1,7 | 2 % | 14 | 110 s | 92 min |
| 9 | 3:05 → 3:31 | ×1,7 | 1,5 % | 14 | 110 s | 122 min |

**Les 10 contrôles DEC-171** (seuils écrits dans `D171` le 13/12 **avant** la 1re exécution, jamais desserrés) : D1 17 min OK ; D2 remboursement OK ; D3 rythme OK ; D4 2^53 avec marge OK ; D5 pente OK ; D6 fin de contenu OK ; D7a « améliore peu » en absolu OK ; **D7b ÉCHEC** (11,7 % au lieu de 15 %) ; **D8 ÉCHEC** (94 s au lieu de 30 s) ; D9 prix OK. Après la 1re exécution complète, seule la **proposition** a bougé (jamais un seuil) : les sauts des paliers 7 à 9 sont passés de ×1,7 / ×1,8 / ×1,9 à ×1,6 / ×1,7 / ×1,7, parce que la recette finale du rapide dépassait la marge ×10 (277 Md contre 250 Md maximum). Le contrôle D7 a été **coupé en deux** (D7a absolu, D7b relatif) sans changer ses seuils, pour que l'échec de D7b se lise seul.

**Ce qui est impossible ou non tenu, et pourquoi**
- **« 2 à 4 min » + longue durée.** Le remboursement d'un achat glouton vaut (écart) ÷ m, et la recette s'élève de ×e (2,7) en un remboursement. De la 17e à la 60e minute, la recette est multipliée par 96 000 (11,5 fois « ×2,7 »). Il reste ×126 de croissance de 1 h à la fin du contenu, avec ×14 de marge gardée pour l'endgame : cela ne fait que 2 h 30 de plus. Garder 2-4 min plus d'une heure n'est pas possible avec 2^53 ; allonger le contenu passe par un début plus lent, que la cible interdit.
- **« Améliore peu » ≥ 15 % du moyen à 1 h.** Avec 85 % d'efficacité, 45 s entre deux visites et 2 fois le prix en réserve, le retard se compose à chaque achat : meilleur résultat trouvé en faisant varier le remboursement des paliers 1 à 4 de 3,2 à 4 min : 9,8 à 12,4 %. Un remboursement plus lent aide un peu, mais il faudrait renoncer aux 10 000 €/s à 17 min (7,4 k seulement). En absolu, ce joueur fait quand même ×7 le jeu actuel à 17 min (5,7 k contre 800). **« Tout acheter » est la parade** : sans lui, 1,8 k à 17 min et 0,05 % du moyen à 1 h.
- **Creux du palier 0.** Le journal achat par achat du palier 0 (inchangé) montre **94 s sans achat de 0:32 à 2:06** (moyen), avant la location à 4 750 €. Ce n'est pas un prix : faire varier le prix de la location de 2 500 à 4 750 € ne déplace pas son heure d'achat (2:06). Le modèle ne reproduit pas le creux « vers 3 min » du test solo (de 2:00 à 5:30, aucun autre écart ne dépasse 20 s) : la cause est à chercher en jeu (trajet, cinématique, attente de service), pas dans ces tables. À vérifier en Play par le Lead avant tout nouveau réglage du palier 0 (accord du créateur : DEC-166 dit que les 12 premières minutes ne changent pas).

**Ce qui change par rapport à hier (13/12 contre 12/12)**

| | Hier (DEC-169) | DEC-171 |
|---|---|---|
| €/s à 17 min (moyen) | 3,8 k | **14,6 k** |
| €/s à 1 h | 732 k | **1,4 Md** |
| Remboursement médian carnet-17 min / 17-60 min | 5,7 / 7,9 min | **3,0 / 3,7 min** |
| Achats la 1re heure | 69 | **178** |
| m des paliers 3 et 4 | 6 % et 3,5 % | **8 % et 6 %** (le remboursement ÷ rythme impose des m élevés) |
| Contenu fini | 28 h (imposé) | **3 h 30** (découle du début) |
| Après 1 h | achats toutes les 85 à 131 s, remboursement médian 65 min puis 6,5 h, contenu jusqu'à 28 h | 5 gros sauts réguliers, remboursement 1 à 2 h, **fin de contenu à 3 h 30** |
| 2^53 | 61,8 h (prix de 10 min de recette) | plus gros prix 0,28 % de 2^53 ; recette finale 14 fois sous la limite |
| Boutons à prévoir | « Tout acheter » conseillé | **« Tout acheter » obligatoire** (178 achats la 1re heure) |
| Seuils | 11 contrôles, 2 relâchés après échec | 10 contrôles, **rien de relâché**, 2 échecs gardés |

**Questions pour le créateur (DEC-171)**
1. Accepter un contenu qui finit à **3 h 30** (moyen), l'endgame arrivant en mise à jour ? Sinon, ralentir la 1re heure (un remboursement de 5 à 6 min allongerait le jeu, mais le 17 min tomberait sous 10 k).
2. Faire de « Tout acheter » (par menu et sur la plaque) un élément de départ, plutôt qu'une option.
3. Laisser le creux du palier 0 (0:32 à 2:06) à vérifier en jeu avant de toucher aux 12 premières minutes ?

## Lot 0 de DEC-172 (13/12) : calage sur la vraie base, Config `EconomyMult.luau`

- **Problème** : dans le jeu, la recette monte aussi avec les arrivées (×12 du carnet au plateau). Pris tels quels, les gains DEC-171 donneraient 803 k €/s à 17 min et un contenu fini en 34 min (simulé).
- **Calage** : le gain du bonus de chaque achat = (1 + gain visé) / (croissance de la base apportée par cet achat) − 1 : 6,83 % aux paliers 1 et 2, 4,89 % au palier 3, puis le gain DEC-171 inchangé (6 %, 3,5 %, 3 %, 2,5 %, 2 %, 1,5 %). La recette réelle (base × bonus) retombe sur la cible : 14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, fin à 3 h 31, remboursement 3,0 / 3,7 min.
- **SpendFactor** : **reste à 2**, en permanence (les 480 €/s du carnet le contiennent déjà ; le retirer au carnet ferait reculer la recette de moitié). Aucun code à changer pour lui.
- **Nuit d'hôtel et hôte VIP** : le bonus entre dans `ItemsFactor` ; `IncomePerMinute` reste avant le bonus (sinon le plafond `MaxOfflineRefCents` rognerait le VIP). Sans le bonus, la nuit d'hôtel vaudrait 0,00002 % de la recette à 1 h.
- **Contrôles** : 6 de plus (R1 à R5, seuils `D172` écrits avant la 1re exécution) + D1 à D9 rejoués sur la recette réelle (mêmes 2 échecs gardés : D7b, D8). Sensibilité (information) : si le plateau de la base arrive en 40 achats au lieu de 85, 17 min = 924 k €/s ; en 120 achats, 6,2 k €/s : **la courbe réelle de la base doit être mesurée en jeu** avant l'allumage.
- Tableau pour le créateur : `docs/design/ECONOMIE_DEC172_TABLEAU.md`.

Les sections 1 à 8 ci-dessous sont **la version d'hier (DEC-169)**, gardée pour comparer ; ses valeurs sont remplacées par celles de DEC-171 si le créateur valide.

---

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

## Lot 0 bis de DEC-173 (13/12) : objets réels, `Opener`, `Keys`, `Gains`

Remplace le calage « base x12 en 85 achats » du lot 0 : la base mesurée par le Lead monte de x37 (`docs/design/INVENTAIRE_ACHATS_DEC173.md`). `EconomyMult.luau` (Version 2) contient par palier `Opener` (clé de l'ouvreur), `Keys` (une clé par prix, mêmes rangs que `Prices`) et `Gains` (table clé -> bonus pur, >= 0, 5 décimales ; **champ à ajouter au contrat `Types/Mult` par le Lead avant le lot 2**). `Gain` du palier = bonus médian (valeur de repli), `RealGain` = gain visé base comprise, `Jump` = saut du plan / croissance de base de l'ouvreur (> 1 partout). `Base = { Growth = 37, SaturationPurchases = 435 }` n'est qu'une information. Les prix de l'échelle sont ceux de D(a) (aucun prix ne change). Le générateur règle les bonus rang par rang pour que la recette réelle suive la rampe du plan (+-1 % en fin de palier, +-15 % à chaque rang ; mesuré : 10,0 %). Décisions : voir `docs/design/ECONOMIE_DEC172_TABLEAU.md`, section « Lot 0 bis ». Contrôles R6 (calage), R7 (portes rejouées sur les heures de la simulation), R8 (objets porteurs hors échelle), R9 (clés valides, uniques, lignes sans trou), plus R1 à R5 inchangés. Le simulateur est déterministe (`base_curve_dec173.revenue` dépend de l'ordre d'itération de `owned` : plaques de commerce qui s'écrasent ; le simulateur l'itère trié, à corriger aussi côté Lead). R4b : l'échelle seule passe (40 % du plafond hors ligne) ; les 437 objets feraient 72 % de `MaxOfflineRefCents` (information, décision au Lead avant d'ouvrir les 16 objets à portes).
