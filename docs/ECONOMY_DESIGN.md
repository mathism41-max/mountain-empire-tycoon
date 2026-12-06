> **EN PAUSE depuis le 2026-12-06 (DEC-008)** : document gardé tel quel, plus mis à jour. Les décisions D1 à D8 de `docs/Decisions.md` priment sur son contenu.

# Design de l'économie

Propriétaire : economy-designer · Dernière mise à jour : 2026-12-06 · Statut : **v0.1 — phase 1, proposée au Studio Director**
Références : `docs/design/PHASE1_SPEC.md` (H1–H5 acceptées), `docs/Decisions.md` (DEC-006 : euro €).
Valeurs : `src/shared/Config/Economy.luau` (source unique). Simulation : `py -I tools/validation/economy_sim.py` (lit le fichier Luau).

## Principes
- Aucune progression ne dépend d'une attente artificielle excessive. Pas de pay-to-win. Pas de stratégie dominante.
- Monnaie unique : l'**euro (€)**, monnaie de jeu sans valeur réelle. Tous les montants configurés sont des euros **entiers**.
- Tout calcul d'argent est fait par le serveur ; le client n'affiche que ce que le serveur envoie.
- Phase 1 : aucun produit Robux, aucune accélération payante (spec §4). Aucun produit/pass ne sera créé sans accord du propriétaire.

## 1. Valeurs de la phase 1

| Paramètre | Clé Luau | Valeur |
|---|---|---|
| Solde de départ | `StartingBalance` | **150 €** |
| Revenu de base (station « qui vivote », jamais nul) | `BaseIncomePerMinute` | **10 €/min** |
| Intervalle de versement | `IncomeIntervalSeconds` | **2 s** |
| Taux hors ligne | `OfflineIncome.Rate` | **0,25** (25 %) |
| Plafond hors ligne | `OfflineIncome.MaxSeconds` | **7 200 s** (2 h) |

Éléments hérités (identifiants stables ; `IncomePerMinute` = revenu **total** de l'élément à ce niveau, pas un supplément ; niveau 0 = abandonné = 0 €/min) :

| Id | Nom affiché | Type | N1 remis en état : coût → revenu | N2 rénové : coût → revenu | Rentabilité propre N1 / N2 |
|---|---|---|---|---|---|
| `ticketBooth` | Guichet des forfaits | Income | 100 € → 25 €/min | 600 € → 70 €/min | 4,0 / 13,3 min |
| `snackBar` | Buvette d'altitude | Income | 100 € → 30 €/min | 1 800 € → 125 €/min | 3,3 / 18,9 min |
| `rentalShop` | Cabane de location | Income | 350 € → 60 €/min | 3 000 € → 195 €/min | 5,8 / 22,2 min |
| `surfaceLift` | Vieux téléski | Income | 1 500 € → 170 €/min | 7 500 € → 460 €/min | 8,8 / 25,9 min |
| `parkingLot` | Parking enneigé | Multiplier | 600 € → ×1,10 | 3 000 € → ×1,25 | rentable en 30 min si revenu > 200 / > 733 €/min |
| `entranceSign` | Panneau d'entrée | Cosmetic | 50 € (un seul niveau) | — | cosmétique (nom du joueur) |

Totaux : 11 achats, **18 600 €**, revenu final **1 075 €/min** ((10 + 70 + 125 + 195 + 460) × 1,25).
Toutes les valeurs sont dans les fourchettes indicatives de la spec, sauf la buvette N1 (100 € au lieu de 150–400 €) : abaissée pour que l'étape 4 du tutoriel (« Remets la buvette en état ») soit atteignable en moins de 2 min.

## 2. Règles de calcul (à implémenter par le lead-luau-developer)
1. **Revenu/min** = (`BaseIncomePerMinute` + Σ `IncomePerMinute` des niveaux possédés) × Π `IncomeMultiplier` des niveaux possédés (absent = 1). Le multiplicateur du parking s'applique aussi au revenu de base. Seul le niveau actuel compte (N2 remplace N1, ils ne se cumulent pas).
2. **Versement** toutes les `IncomeIntervalSeconds` : montant exact = revenu/min × intervalle / 60 + reste reporté ; on crédite la **partie entière** (`math.floor`) et on garde la partie fractionnaire en mémoire serveur pour le versement suivant (non sauvegardée : perte < 1 € par session, acceptable). Le solde reste toujours un entier.
3. **Affichage** du revenu : `math.floor(revenu/min)` en €/min.
4. **Achat** : coût exact de la table, débité en entier ; refusé si solde < coût. Temps estimé affiché = `math.ceil((coût − solde) / revenu/min × 60)` secondes.
5. **Hors ligne** : gain = `math.floor(min(maintenant − lastSavedAt, MaxSeconds) / 60 × revenu/min au départ × Rate)` ; 0 si durée ≤ 0 ou incohérente ; versé une fois (spec §4, critère 12).
6. `totalEarned` inclut revenus passifs et hors ligne ; `totalSpent` la somme des coûts payés.
7. Le panneau d'entrée n'a qu'un niveau : niveau max = `#Levels` (1 pour le panneau, 2 pour les autres). Toute requête au-delà est refusée.

## 3. Justification
- **Premier achat** : le guichet N1 (tutoriel) est payé par le solde de départ dès 0:00 ; il reste 50 € (de quoi s'offrir le panneau, choix cosmétique). Le premier achat financé par le revenu (buvette N1) tombe à **1 min 26 s**.
- **Paliers de rentabilité** : niveaux 1 en 3–9 min, niveaux 2 en 13–26 min (cible de la skill : 2–6 min en début, 10–30 min en milieu). Le revenu croît moins vite que le coût (coût ×6 à ×18 entre N1 et N2, revenu ×2,7 à ×4,2).
- **Diversification** : chaque élément apporte une source nouvelle ; le téléski est la grosse source (« fort / très fort ») mais demande d'épargner.
- **Parking = décision de timing** : inutile au début (35 min de rentabilité si acheté vers 15 min), bon après le téléski N1 (≈ 18 min). C'est le choix le plus intéressant de la phase 1.
- **Hors ligne prudent** (25 %, 2 h) : une absence longue rapporte au plus l'équivalent de **30 min de jeu actif**, soit moins que la phase 1 entière (~50 min) : le retour est récompensé sans court-circuiter la progression. À relever (ex. 4–8 h) quand la phase 2 allongera la progression.
- **Versement toutes les 2 s** : compteur vivant sans surcharger le réseau (6 joueurs × 0,5 message/s).

## 4. Simulation de progression (sortie du 2026-12-06, résumée)
Commande : `py -I tools/validation/economy_sim.py` (code de sortie 0). Modèle à versements discrets de 2 s avec arrondi et report ; guichet N1 imposé en premier (tutoriel) ; aucun temps de déplacement compté.

Stratégie gloutonne (meilleur gain €/min par euro, cosmétique à la fin) :
```
 #  achat                       coût       attente       instant  €/min après  rentab.
 1  Guichet des forfaits N1     100 €    0 min 00 s    0 min 00 s     35.0   4.0 min
 2  Buvette d'altitude N1       100 €    1 min 26 s    1 min 26 s     65.0   3.3 min
 3  Cabane de location N1       350 €    5 min 24 s    6 min 50 s    125.0   5.8 min
 4  Vieux téléski N1          1 500 €   12 min 00 s   18 min 50 s    295.0   8.8 min
 5  Guichet des forfaits N2     600 €    2 min 02 s   20 min 52 s    340.0  13.3 min
 6  Parking enneigé N1          600 €    1 min 46 s   22 min 38 s    374.0  17.6 min
 7  Buvette d'altitude N2     1 800 €    4 min 50 s   27 min 28 s    478.5  17.2 min
 8  Cabane de location N2     3 000 €    6 min 16 s   33 min 44 s    627.0  20.2 min
 9  Vieux téléski N2          7 500 €   11 min 58 s   45 min 42 s    946.0  23.5 min
10  Parking enneigé N2        3 000 €    3 min 10 s   48 min 52 s   1075.0  23.3 min
11  Panneau d'entrée N1          50 €    0 min 04 s   48 min 56 s   1075.0  cosmét.
Total : 48 min 56 s | attente max entre achats : 12 min 00 s | premier achat financé par le revenu : 1 min 26 s
```

Stratégie naïve (ordre de la liste, élément par élément) :
```
 #  achat                       coût       attente       instant
 1  Guichet des forfaits N1     100 €    0 min 00 s    0 min 00 s
 2  Guichet des forfaits N2     600 €   15 min 44 s   15 min 44 s
 3  Buvette d'altitude N1       100 €    1 min 16 s   17 min 00 s
 4  Buvette d'altitude N2     1 800 €   16 min 22 s   33 min 22 s
 5  Cabane de location N1       350 €    1 min 42 s   35 min 04 s
 6  Cabane de location N2     3 000 €   11 min 20 s   46 min 24 s
 7  Vieux téléski N1          1 500 €    3 min 46 s   50 min 10 s
 8  Vieux téléski N2          7 500 €   13 min 10 s   63 min 20 s
 9  Parking enneigé N1          600 €    0 min 42 s   64 min 02 s
10  Parking enneigé N2        3 000 €    3 min 10 s   67 min 12 s
11  Panneau d'entrée N1          50 €    0 min 04 s   67 min 16 s
Total : 67 min 16 s | attente max entre achats : 16 min 22 s | premier achat financé par le revenu : 15 min 44 s
```

Comparaison des stratégies et énumération exhaustive (226 800 ordres d'achat valides, modèle continu) :

| Stratégie | Temps total | Écart au meilleur | Attente max |
|---|---|---|---|
| Meilleur ordre possible | 48 min 28 s | — | — |
| Gloutonne (gain/€) | 48 min 56 s | +1,0 % | 12 min 00 s |
| Naïve par niveaux (tous les N1 puis les N2) | 49 min 06 s | +1,3 % | 12 min 00 s |
| Moins cher d'abord | 49 min 40 s | +2,5 % | 10 min 30 s |
| Naïve (liste, élément par élément) | 67 min 16 s | +38,8 % | 16 min 22 s |
| Plus gros gain d'abord (épargner pour le téléski) | 91 min 44 s | +89,3 % | 41 min 26 s |

Distribution de tous les ordres : 10e centile 57 min 27 s, médiane 71 min 08 s, 90e centile 91 min 15 s, pire 166 min 13 s (tout le budget dans le parking avant toute source de revenu). 20 débuts distincts (5 premiers achats) parmi les ordres à moins de 5 % du meilleur.

Revenus hors ligne (absence ≥ 2 h) : départ après 5 min de jeu → 1 950 € ; 15 min → 3 750 € ; 30 min → 14 355 € ; 45 min → 18 810 € ; station complète → 32 250 € (toujours 30 min de jeu actif équivalent).

## 5. Analyse
- **Cible 45–90 min atteinte** : 48–50 min pour toute stratégie raisonnable, 67 min pour l'ordre de la liste. Avec les déplacements entre éléments (non simulés), le temps réel sera un peu plus long.
- **Pas de stratégie dominante écrasante** : trois heuristiques différentes (rentabilité, niveaux, moins cher) finissent à moins de 3 % de l'optimum. Ce qui pénalise, c'est d'épargner longtemps pour un gros achat ou d'acheter le parking trop tôt. Les choix comptent, mais aucune erreur n'est bloquante. Une phase à 6 éléments fixes et sans contrainte d'espace ne permet pas de casser complètement l'ordre « par rentabilité » ; la vraie diversité viendra avec la construction libre (phase 2).
- **Pas d'option inutile** : chaque niveau payant est rentabilisé en moins de 30 min au moment où l'optimum l'achète ; le parking est le seul élément dont la valeur dépend du moment.
- **Écart avec la spec (anti-frustration)** : la spec vise « toujours un élément abordable dans les 2–3 min ». C'est vrai pour le premier achat financé (1 min 26 s), puis les attentes montent à 5–6 min, et jusqu'à 10–12 min pour le téléski N1 et N2 (seul le parcours « moins cher d'abord » reste sous 10 min 30 s). 11 achats en ~50 min donnent forcément une attente moyenne de ~4,5 min. Le temps estimé affiché sur l'invite d'achat atténue l'attente. Proposition au game-designer : accepter 10–12 min au maximum en phase 1, ou ajouter en phase 2 des objectifs intermédiaires (petites décorations, défis) dans ces creux.
- **Piège identifié** : un joueur qui épargne d'emblée pour le téléski attend 41 min. Atténuation proposée : afficher sur l'invite le gain €/min et le temps de rentabilité (ui-ux-designer), et garder l'étape 4 du tutoriel (buvette) qui oriente vers les petits achats.
- **Ratio actif/passif** (skill : 1,5–3×) : non applicable en phase 1 (aucune action directe ne rapporte d'argent). À prévoir quand les visiteurs (phase 4) arriveront.

## 6. Robux et événements
Phase 1 : aucun. Règle pour la suite (corrigée le 2026-12-06, DEC-009) : les achats Robux sont uniquement cosmétiques, sans aucun accélérateur ni effet de simulation ; tout produit sera simulé ici (impact sur les temps de palier) avant d'être proposé au propriétaire.

## 7. Journal des changements de valeurs
| Date | Changement | Simulation |
|---|---|---|
| 2026-12-06 | v0.1 : création de toutes les valeurs de phase 1 | §4 (glouton 48 min 56 s, naïf 67 min 16 s) |

Procédure de modification : modifier `Economy.luau` (garder un niveau par ligne, le script lit ce format), relancer la simulation, mettre à jour §1, §4 et le journal (valeur actuelle → nouvelle valeur, justification, avant/après).
