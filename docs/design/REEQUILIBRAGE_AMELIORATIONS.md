# Rééquilibrage des améliorations : plus de niveaux, plus longtemps (retour PS5 du créateur)

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, niveaux, sauvegarde), ui-ux (affichage de 12 à 30 pastilles) · Dernière mise à jour : 2026-12-08 · Statut : **v0.1, PROPOSITION** (rien n'est appliqué dans `src/` ; à valider par le créateur)
Cadre : D11 (l'argent vient des clients, aucun revenu par seconde, aucun bonus vendu en Robux), DEC-041 (« améliorations sans fin », clients en croissance rapide), DEC-042 (« chaque achat amène le suivant », beaucoup de choses à acheter), DEC-043 (rythme rapide et constant), DEC-046 (arbre fini vers 7 h), DEC-059 (grand chalet ≈ 6 h), DEC-060 (le côté satisfaisant avant tout), DEC-062 / DEC-063 (village ≈ 2 h 56).
Simulation : `py -I -X utf8 tools/validation/economy_upgrades_sim.py` (ajouter `-v` pour chaque achat et chaque prix). **Exécutée localement le 2026-12-08 : « TOUS LES CONTRÔLES PASSENT (24/24) ».** Essais de mutation : 4 sur 4 font échouer au moins un contrôle (§4.3).

Retour du créateur (mot pour mot) : « Je trouve aussi que on finit vite les améliorations pour tout, comme les améliorations de l'équipe, amélioration pour la publicité où il y a les visiteurs, etc., etc. »

---

## 0. En bref
1. **Constat simulé** : aujourd'hui, le joueur central a **tout acheté vers 1 h 23** (vers **54 min** s'il ne construit ni le village ni le chalet). L'équipe est finie vers **1 h**, la publicité vers **1 h 10**, le téléski vers **30 min**. Ensuite, de 1 h 23 à 6 h, la station n'a **plus rien à vendre** : jusqu'à **32 min sans aucun achat**.
2. **Proposition** : on **allonge les lignes existantes** (mêmes améliorations, plus de pastilles) : **92 → 284 achats** après le carnet de Steve. Les nouvelles pastilles ont un **effet plus petit** (+1,5 % de clients au lieu de +15 %) et des **prix qui montent plus vite** (jusqu'à 8 000 à 16 000 €).
3. **Résultat simulé** : **plus rien n'est « fini » avant 4 h 46** ; tout est fini vers **6 h 13** (en même temps que le grand chalet, 6 h 08) ; **un achat toutes les 1,2 min** en médiane (90 % des attentes ≤ 2,4 min, la plus longue 4,5 min).
4. **Rien ne change avant 25 min** : boutons du Réveil, prix et effets déjà achetés, mêmes achats aux mêmes secondes. **Village (2 h 56) et chalet (6 h 08) inchangés.** Arbre inchangé.
5. **La puissance ne s'emballe pas** : la recette possible reste **sous la courbe validée** (au plus 1,00 × la courbe), et elle la **soutient enfin** après 2 h (0,95 à 6 h au lieu de 0,27).
6. **Sauvegarde** : **aucune migration**, aucun nouveau champ ; +32 octets au pire cas. Seul vrai changement de code : le téléski passe au **niveau 4** (aujourd'hui 2) et l'interface doit afficher jusqu'à 30 pastilles.

---

## 1. Constat chiffré (Config actuelle, simulée)

**Joueur central** : courbe des recettes v4 puis scénario central (celle du village, du chalet et de l'arbre) ; il met 30 % de ses recettes dans le village, 30 % dans le chalet, 10 % dans l'apparence (simulations validées) ; le reste va aux améliorations ; il achète **dès qu'il peut l'amélioration la moins chère**. Le Réveil (43 boutons) est acquis au carnet (12:41).

| Famille | Pastilles (dont boutons) | Après le carnet | Prix après le carnet | **Finie à** (central) | Finie à (tout à la station) |
|---|---|---|---|---|---|
| Publicité « Faire venir du monde » (3 lignes) | 15 | 5 | 1 576 € | **1 h 10** | 48 min |
| Téléski de Steve (capacité, gare chauffée, niv. 2) | 13 | 5 | 438 € | **30 min** | 29 min |
| Télésiège de Steve (sièges et vitesse) | 8 | 8 | 2 863 € | **1 h 15** | 50 min |
| Guichet (équipement, confort de la file) | 5 | 3 | 180 € | **21 min** | 20 min |
| Location (guichets et matériel) | 8 | 6 | 979 € | **51 min** | 40 min |
| Buvette (service et terrasse) | 10 | 8 | 1 720 € | **1 h 04** | 46 min |
| Petits endroits (améliorations communes) | 10 | 10 | 4 887 € | **1 h 23** | 54 min |
| **Équipe** (3 postes : Rapidité 5, Amabilité 5, Renfort 3) | 39 | 38 | 6 143 € | **1 h 00** | 44 min |
| Constructions uniques (petits endroits, sections du télésiège, embauches) | 10 | 9 | 1 785 € | 48 min | 39 min |
| **Total** | **118** | **92** | **20 571 €** | **1 h 23** | **54 min** |

Rythme : 44 achats de 25 min à 1 h, 10 de 1 h à 3 h, **0 après 1 h 23**. En comptant aussi village, chalet et apparence : **jusqu'à 32,5 min sans un seul achat** entre 25 min et 6 h (seul le chalet reste, un bloc toutes les 30 min).

Deux constats de plus (même simulation) :
- **Les recettes validées ne sont pas « portées » par le contenu.** Les simulations du village et du chalet supposent que les recettes montent de 393 €/min (25 min) à 4 334 €/min (6 h). Avec la Config actuelle, les améliorations ne permettent que **49 % de cette courbe à 3 h et 27 % à 6 h** (§4.2) : la station plafonne vers 100 clients/min et 58 places de remontée/min. Le contenu de l'alpha (2e et 3e piste, école, hôtel) était censé combler ce trou ; il n'est pas encore là.
- **L'arbre suppose 1,2 à 1,9 pastille achetée par minute** jusqu'à 10 h (`skilltree_xp_sim`) ; aujourd'hui, il n'y en a plus aucune après 1 h 23 : en vrai, l'arbre finirait bien après 6 h 48.

---

## 2. Proposition

### 2.1 Règles
1. **Rien ne change avant 25 min.** Les pastilles des 43 boutons et toutes celles qu'on achète avant 25 min gardent leur prix et leur effet. Les nouvelles pastilles coûtent **au moins 130 €** (plus que tout achat fait avant 25 min, 117,60 €) : vérifié, les 38 achats de 12:41 à 25:00 sont les mêmes, aux mêmes secondes.
2. **On allonge les lignes existantes** (même amélioration, même clé de sauvegarde) au lieu d'en créer de nouvelles. Chaque pastille garde son nom de ligne ; seul le numéro monte (« Publicité 12 / 20 »).
3. **Effets plus petits, prix qui montent plus vite.** Les nouvelles pastilles valent ×1,20 à ×1,60 la précédente ; leurs effets sont petits (+1,5 % de clients, +2,5 % de capacité, +0,20 € par location, +1 point de part). Ainsi la puissance totale suit la courbe validée sans la dépasser.
4. **Toujours utile** : quand tout est acheté, remontées (187 /min) et guichet (191 /min) suivent les arrivées (198 /min) : aucun achat de publicité n'est perdu dans une file.
5. **Pas de nouveau revenu automatique** (D11) : tous les effets passent par des clients qui paient. Rien ne se vend en Robux.

### 2.2 Ce qui change, famille par famille

| Famille | Ligne | Pastilles avant → après | Effet des nouvelles pastilles | Prix des nouvelles (1re → dernière) | Croissance |
|---|---|---|---|---|---|
| **Publicité** | Publicité | 5 → **20** | **+1,5 %** d'arrivées | 147,20 → 9 828,80 € | × 1,35 |
| | Transports | 5 → **20** | +1,5 % | 223,10 → 10 876,90 € | × 1,32 |
| | Partenariats | 5 → **20** | +1,5 % | 756 → 9 706,20 € | × 1,20 |
| **Téléski de Steve** | Perches | 3 → **15** | **+2,5 %** de capacité | 130 → 16 129 € | × 1,55 |
| | Moteur | 4 → **16** | +2,5 % | 141,70 → 8 442,80 € | × 1,45 |
| | Câble | 2 → **14** | +2,5 % | 130 → 11 246,10 € | × 1,50 |
| | Gare chauffée | 3 → **8** | +5 s de patience en file | 144 → 943,70 € | × 1,60 |
| | **Niveaux** | 2 → **4** | niv. 3 (barre 30 pastilles, **3 000 €**) et niv. 4 (barre 45, **15 000 €**) : satisfaction +1 chacun, comme le niv. 2 | | |
| **Télésiège de Steve** | Sièges et vitesse | 8 → **30** | **+4 skieurs/min** | 847,10 → 10 049,20 € | × 1,125 |
| **Guichet** | Confort de la file | 3 → **12** | +5 s de patience | 144 → 6 184,50 € | × 1,60 |
| | Équipement | 2 (inchangé) | — (sinon le guichet irait trop vite pour les arrivées) | | |
| **Location** | Guichets et matériel | 6 → **24** | **+0,20 €** par location | 387,20 → 8 590,60 € | × 1,20 |
| **Buvette** | Service et terrasse | 8 → **18** | **+1 point** de part (part ≤ 99 avec l'arbre) | 685,20 → 7 266,20 € | × 1,30 |
| **Petits endroits** | Améliorations communes | 10 → **16** | +1 point de part (part ≤ 98 avec l'arbre) | 1 880,20 → 6 981,30 € | × 1,30 |
| **Équipe** (×3 postes) | Rapidité | 5 → **11** | +15 % du débit de base (même règle qu'aujourd'hui : chaque pastille pèse de moins en moins, de +8,6 % à +6 % du débit) | Guichet 475,80 → 4 256,80 € · Location 536,30 → 4 798,30 € · Buvette 417 → 3 730,80 € | × 1,55 |
| | Amabilité | 5 → **12** | Guichet : **+5 s** de patience (au lieu de +10) · Location, Buvette : **+3 points** d'acceptation (au lieu de +4) | Guichet et Buvette 314,60 → 4 362,50 € · Location 392,20 → 5 438,30 € | × 1,55 |
| | Renfort | 3 (inchangé) | — | | |
| Apparence (DEC-056) | Plaques v2 / v3 | inchangé | finie vers 1 h 33 (porte-monnaie de 10 %) ; ajouter des versions demande des modèles (Art) | | |

Le détail de chaque prix est dans l'annexe A (sortie `-v` de la simulation). Niveau affiché des employés (« Léa Niv. 14 ») : 1 + pastilles ÷ 2, donc `StaffLevelMax` passe de **7 à 14**.

### 2.3 Avant / après, chiffres clés (joueur central)

| Mesure | Avant | Après |
|---|---|---|
| Achats de la station après le carnet (constructions uniques comprises) | 92 | **284** |
| Argent que ces achats demandent | 20 571 € | **556 756 €** |
| Première famille finie | Guichet, **21 min** | Équipe, **4 h 46** |
| Équipe finie | 1 h 00 | **4 h 46** |
| Publicité finie | 1 h 10 | **6 h 01** |
| **Tout fini** (central ; tout à la station) | **1 h 23 ; 54 min** | **6 h 13 ; 4 h 53** |
| Joueur prudent ; rapide | 1 h 16 ; 1 h 18 | **7 h 43 ; 5 h 02** |
| Achats de 25 min à 1 h · 1 h à 3 h · 3 h à 6 h | 44 · 10 · **0** | 50 · 96 · **96** |
| Écart médian entre deux achats (25 min → tout fini) | — | **1,25 min** (90 % ≤ 2,4 ; max 4,5) |
| Plus longue attente sans aucun achat, 25 min → 6 h (tout compris) | **32,5 min** | **3,5 min** |
| Puissance à la fin : arrivées (« Faire venir du monde ») | × 23,7 | × 46,4 |
| Capacité du téléski (avant arbre) ; télésiège | 22,4 ; 31 skieurs/min | 54,4 ; 119 skieurs/min |
| Recette possible / courbe validée à 3 h · 6 h | 0,49 · 0,27 | 0,88 · 0,95 (jamais > 1,00) |
| Village complet ; grand chalet complet | 2 h 56 ; 6 h 08 | **2 h 56 ; 6 h 08** (inchangés) |

### 2.4 À quoi ressemble la session (joueur central)
- **25 min à 1 h** : comme aujourd'hui, un achat toutes les 30 à 40 s (petits prix de 130 à 400 €), en plus des plaques du village et du chalet.
- **1 h à 3 h** : un achat toutes les 1,2 min (300 à 2 000 €). Aujourd'hui, c'est ici que la station « se vide ».
- **3 h à 6 h** : le village est fini, plus d'argent va à la station : un achat toutes les 1,8 min (2 000 à 16 000 €), en même temps que les derniers blocs du chalet.
- **Après 6 h 13** : améliorations, village et chalet finis ; l'arbre continue (maîtrise) ; c'est là que l'alpha (nouvelles remontées, hôtel, école, nouveaux métiers) et les saisons prennent le relais.

---

## 3. Simple changement de chiffres, ou ajout de niveaux ? Impact sur la sauvegarde

**Comment c'est stocké** (`Types/Refonte`, `Utilities/RefonteSave`) : `upgrades` = objet → ligne → **nombre de pastilles achetées** (un entier) ; `crew` = poste → `[embauché, payé, Rapidité, Amabilité, Renfort]` (des entiers) ; records d'XP `steps` = « genre#rang/ligne » → entier ; niveau d'un bâtiment = `level` de l'objet. Au chargement, chaque nombre est borné par la longueur de sa ligne dans la Config.

| Changement | Type | Fichiers | Sauvegarde |
|---|---|---|---|
| Prix et effets des pastilles déjà existantes | **aucun** (règle 1 : on n'y touche pas) | — | — |
| Pastilles ajoutées au bout des lignes existantes (Publicité, téléski, télésiège, guichet, location, buvette, petits endroits) | **chiffres** (listes `steps` et `perStep` plus longues) | `Config/EconomyProgression` (valeurs : moi ; reprise : Lead) | **aucune migration** : même clé, l'entier monte jusqu'à 30 au plus (borne du schéma : 64) ; un profil ancien se charge tel quel |
| Rapidité 5 → 11, Amabilité 5 → 12 (3 postes) | **chiffres** + 1 contrôle à changer | `Config/EconomyProgression` (+ l'`assert` « pastilles 5/5/3 » à remplacer par « ≤ 16 ») ; `StaffLevelMax` 7 → 14 | **aucune migration** : borne du schéma `MaxTraitSteps` = 16 ; nouvelle Amabilité : `KindnessPatiencePerStep` et `KindnessAcceptPerStep` sont un seul nombre par poste → il faut **une liste par pastille** (petit changement de `CrewRules`, Lead) pour garder +10 s / +4 points sur les 5 premières |
| Téléski niveaux 3 et 4 | **ajout de niveaux** | `Config/EconomyProgression` (`levels`), `Config/Limits.MaxLevel` 2 → 4 (Lead), application de « Satisfaction+1 » aux niv. 3 et 4 (Lead), barre « Niveau 3 : x / 30 » (ui-ux) | **aucune migration** : `level` existe déjà, borne du schéma 8 |
| Affichage de 12 à 30 pastilles par ligne | interface | `src/client/UI` (panneau d'amélioration, `CrewView`) : ui-ux | — |
| Nom de chaque nouvelle pastille | textes | Strings (ui-ux, relecture narrative) ; proposition : « Publicité 6 : affiches en ville », … ou simplement « Publicité 6 » | — |

**Taille au pire cas** (calculée par la simulation, identifiants les plus longs) : partie « pastilles » de la sauvegarde (`upgrades` + `crew` + records `steps`, lignes « Look » comprises) **1 527 → 1 559 octets (+32)**.

**Point à vérifier, indépendant de cette proposition (Lead, QA)** : le test du pire cas (`tests/unit/SaveV8.spec`, 15 451 octets + village, marge 905 sous 16 384) **ne remplit aucun champ de la refonte** (`upgrades`, `crew`, `progress` avec 128 compétences et les records, `onboarding`, `daily`). La seule partie « pastilles » pèse déjà ≈ 1,5 Ko d'après ma simulation : le vrai pire cas dépasse probablement la marge. À mesurer avant d'ajouter quoi que ce soit.

**Plafond de remboursement (DEC-054, DEC-055)** : il se calcule depuis la Config ; aucun prix existant ne baisse, donc aucun profil sain n'est signalé.

**Remises de l'arbre** (−15 % au plus par famille) : elles s'appliquent aux nouveaux prix. Simulé avec les remises maximales dès le début : tout fini à **5 h 54** au lieu de 6 h 13.

---

## 4. Simulation (exécutée localement le 2026-12-08)

### 4.1 Commande et résultat
`py -I -X utf8 tools/validation/economy_upgrades_sim.py` → fin de sortie :
```
  OK 1. mêmes achats aux mêmes secondes jusqu'à 25:00, prix et effets identiques (38 achats entre 12:41 et 25:00)
  OK 2. aucune famille d'améliorations finie avant 3 h (central) (première finie : 4 h 46)
  OK 2. tout fini entre 4 h 30 et 7 h (central) (6 h 13)
  OK 3. écart médian entre deux achats de la station entre 1 et 4 min (25 min -> tout fini) (1.25 min)
  OK 3. station + village + chalet + apparence : jamais plus de 4 min sans achat (25 min -> 6 h) (max 3.45 min)
  OK 5. village complet inchangé (≈ 2 h 56, central) (2 h 56)
  OK 5. grand chalet complet inchangé (≈ 6 h 08, central) (6 h 08)
  OK 6. recette implicite APRÈS <= 1,15 × courbe centrale de 25 min à 10 h (ne s'emballe pas) (max 1.00)
  OK 6. tout acheté : remontées et guichet >= 0,9 × arrivées (aucun achat d'arrivées inutile) (arrivées 198, remontées 187, guichet 191 /min)
  OK 7. pastilles achetées par minute <= hypothèse de l'arbre (niveaux pas plus rapides) (...)
  OK 9. taille au pire cas (upgrades + crew + records steps) : hausse <= 300 octets (1527 -> 1559 octets (+32))
Résultat : TOUS LES CONTRÔLES PASSENT (24/24)
```
La simulation lit la Config actuelle (état AVANT) avec le lecteur de `economy_progression_check.py`, et réutilise les simulations du village, du chalet, de l'apparence et de l'arbre (aucune n'est modifiée). Le contrôle de la Config existant passe toujours (`economy_progression_check.py` : 44/44, la Config n'est pas touchée).

### 4.2 Puissance (recette possible / courbe validée, joueur central)
Recette possible = clients servis (le plus petit de : arrivées, remontées, guichet) × dépense par client (forfait et base, location, buvette, petits endroits, offres des employés, boutiques du village), calée sur la courbe à 25 min.

| Moment | Courbe €/min | Avant | **Après** | Arrivées · remontées · guichet (après, clients/min) |
|---|---|---|---|---|
| 25 min | 393 | 1,00 | **1,00** | 34 · 33 · 35 |
| 1 h | 864 | 0,93 | **0,85** | 54 · 50 · 89 |
| 2 h | 1 613 | 0,64 | **0,78** | 92 · 66 · 120 |
| 3 h | 2 323 | 0,49 | **0,88** | 121 · 96 · 135 |
| 4 h | 3 009 | 0,38 | **0,96** | 143 · 132 · 161 |
| 6 h | 4 334 | 0,27 | **0,95** | 190 · 182 · 185 |
| 10 h | 6 864 | 0,17 | 0,62 | 198 · 187 · 191 |

Lecture : la proposition ne dépasse jamais la courbe (max 1,00, contrôle ≤ 1,15) ; elle la porte presque entièrement de 3 h à 6 h ; au-delà de 6 h, il faudra le contenu de l'alpha.

### 4.3 Essais de mutation (le contrôle sert-il à quelque chose ?)
| Mutation | Contrôles qui échouent |
|---|---|
| Nouvelles pastilles de publicité à +4,5 % (×3) | 6 (arrivées 736 /min pour 187 places : achats inutiles) |
| Équipe non allongée (5 / 5 / 3) | 2 (équipe finie avant 3 h), 3 (8,4 min sans achat), 6 (guichet trop lent) |
| Sans le prix plancher de 130 € | 1 (les 25 premières minutes changent) |
| Toutes les croissances à × 1,12 | 2 (tout fini à 4 h 11), 3, 6 (recette 1,31 × la courbe) |

### 4.4 Limites honnêtes
- Ce n'est **pas un miroir du serveur** : débits et dépenses sont des ordres de grandeur, calés sur la timeline v4 à 25 min. Après 25 min, la courbe des recettes est l'hypothèse commune à l'arbre, au village et au chalet.
- Le joueur simulé achète toujours **la moins chère d'abord** ; un vrai joueur choisira parfois une plus chère (il finira un peu plus tard, pas plus tôt).
- Arbre (rampes jusqu'à 6 h 48) et village : mêmes effets avant et après ; primes, boosts et cadeaux non comptés (prudent).
- Aucun test en jeu. Le ressenti « +1,5 % de clients par achat » doit être vérifié sur PS5 (question 2).

---

## 5. Critères d'acceptation (testables)
- [ ] Les 43 boutons du Réveil et les pastilles déjà achetables gardent leurs prix et leurs effets (relecture de la Config : les listes actuelles sont un début exact des nouvelles).
- [ ] Un profil `_DEV` sauvegardé avant le changement se charge sans correction ni anomalie (aucune pastille perdue, aucun remboursement).
- [ ] Panneau « Faire venir du monde » : 20 pastilles par ligne ; la 6e de « Publicité » coûte 147,20 € et ajoute +1,5 % d'arrivées (relevé serveur du débit avant / après).
- [ ] Téléski : la barre affiche « Niveau 3 : x / 30 » après le niv. 2 ; le niv. 3 coûte 3 000 € et refuse l'achat tant que la barre n'est pas pleine ; le niv. 5 n'existe pas.
- [ ] Employés : Rapidité jusqu'à 11, Amabilité jusqu'à 12, Renfort jusqu'à 3 ; « Léa Niv. 14 » au maximum ; Amabilité 6 du guichet = +5 s (pas +10).
- [ ] Parts : buvette ≤ 99 points et petit endroit ≤ 98 points avec l'arbre complet ; acceptation d'une offre ≤ 91 %.
- [ ] Chronométré sur PS5 (joueur qui suit le conseil, 1 h de jeu entre 1 h et 2 h) : au moins un achat de station abordable toutes les 4 min.
- [ ] `py -I -X utf8 tools/validation/economy_upgrades_sim.py` et `economy_progression_check.py` passent après la reprise dans la Config.

---

## 6. Questions pour le créateur (3)
1. **Jusqu'où ça dure ?** Avec cette proposition, tu n'as plus tout acheté avant **≈ 6 h** de jeu (≈ 5 h si tu ne construis ni le village ni le chalet), avec un achat toutes les 1 à 2 minutes. On garde **≈ 6 h** (comme le grand chalet), ou tu veux plus long (8 à 10 h, avec des achats un peu plus espacés) ? *Ma recommandation : 6 h maintenant, puis on ajoute de nouvelles choses à acheter avec l'alpha (nouvelles remontées, hôtel, école, nouveaux métiers) plutôt que d'étirer.*
2. **Petits achats fréquents ou gros achats rares ?** Chaque nouvelle amélioration de publicité ajoute **+1,5 % de clients** (≈ 2 à 3 clients/min de plus, affiché tout de suite), au lieu de +15 % aujourd'hui, mais il y en a 45 de plus. *Ma recommandation : petits et fréquents (« chaque achat amène le suivant »), avec le son et le chiffre qui monte à chaque achat.*
3. **Lot 2, vraies nouvelles améliorations** : je peux ajouter ensuite des améliorations qui n'existent pas encore (prix du forfait, carte de la buvette, prix des petits endroits, 4e renfort d'employé). Elles demandent un peu de code et une nouvelle simulation. *Ma recommandation : d'abord ce lot 1 (surtout des chiffres), tu le testes sur PS5, puis on décide du lot 2.*

---

## 7. Ce que ça demande aux autres (si le créateur valide)
- **Lead Luau** : reprendre les listes de l'annexe A dans `Config/EconomyProgression` (lignes `Upgrades`, `Staff`) ; remplacer l'`assert` « pastilles 5/5/3 » par « ≤ `MaxTraitSteps` » ; `StaffLevelMax` 14 ; Amabilité par pastille (liste) dans `CrewRules` ; `Limits.MaxLevel` 2 → 4 et « Satisfaction+1 » aux niv. 3 et 4 du téléski ; **mesurer le vrai pire cas de sauvegarde avec les champs de la refonte** (§3).
- **UI/UX** : panneau d'amélioration et `CrewView` pour 12 à 30 pastilles (« 12 / 20 » + les pastilles proches), barre de niveau 3 et 4 du téléski, noms des nouvelles pastilles.
- **QA** : critères du §5 ; chargement d'un profil `_DEV` ancien ; chronométrage PS5 entre 1 h et 2 h.
- **Moi (game-economy-designer)** : après validation, remettre à jour `ARBRE_COMPETENCES_XP.md` §3.4 et §3.5 et le contrôle `economy_progression_check.py` (longueurs « 5/5/3 » attendues).

---

## Annexe A. Prix proposés (centimes ÷ 100 = €), lignes complètes
Les premiers prix de chaque ligne sont ceux d'aujourd'hui (inchangés) ; les nouveaux commencent après « | ».

| Ligne | Prix (€) |
|---|---|
| WelcomeSign / Ads | 3 · 4,30 · 6 · 34,90 · 109 \| 147,20 · 198,70 · 268,20 · 362,10 · 488,80 · 659,90 · 890,90 · 1 202,70 · 1 623,60 · 2 191,90 · 2 959,10 · 3 994,80 · 5 393 · 7 280,60 · 9 828,80 |
| WelcomeSign / Transport | 8,60 · 17,30 · 24,60 · 49,60 · 169 \| 223,10 · 294,50 · 388,70 · 513,10 · 677,30 · 894 · 1 180,10 · 1 557,70 · 2 056,20 · 2 714,20 · 3 582,70 · 4 729,20 · 6 242,50 · 8 240,10 · 10 876,90 |
| WelcomeSign / Partners | 12,20 · 70,40 · 262 · 406 · 630 \| 756 · 907,20 · 1 088,60 · 1 306,30 · 1 567,60 · 1 881,10 · 2 257,30 · 2 708,80 · 3 250,60 · 3 900,70 · 4 680,80 · 5 617 · 6 740,40 · 8 088,50 · 9 706,20 |
| TBar / Poles | 5 · 15,20 · 46,50 \| 130 · 201,50 · 312,30 · 484,10 · 750,40 · 1 163,10 · 1 802,80 · 2 794,30 · 4 331,20 · 6 713,40 · 10 405,80 · 16 129 |
| TBar / Motor | 7,20 · 22,10 · 32 · 97,70 \| 141,70 · 205,50 · 298 · 432,10 · 626,50 · 908,40 · 1 317,20 · 1 909,90 · 2 769,40 · 4 015,60 · 5 822,60 · 8 442,80 |
| TBar / Cable | 10,50 · 67,40 \| 130 · 195 · 292,50 · 438,80 · 658,20 · 987,30 · 1 481 · 2 221,50 · 3 332,20 · 4 998,30 · 7 497,40 · 11 246,10 |
| TBar / HeatedStation | 40 · 60 · 90 \| 144 · 230,40 · 368,60 · 589,80 · 943,70 |
| TBar / niveaux | niv. 2 : 150 (barre 12) \| niv. 3 : 3 000 (barre 30) · niv. 4 : 15 000 (barre 45) |
| Chair / Seats | 120 · 156 · 202,80 · 263,60 · 342,70 · 445,60 · 579,20 · 753 \| 847,10 · 953 · 1 072,10 · 1 206,10 · 1 356,90 · 1 526,50 · 1 717,30 · 1 932 · 2 173,50 · 2 445,20 · 2 750,80 · 3 094,60 · 3 481,40 · 3 916,60 · 4 406,20 · 4 957 · 5 576,60 · 6 273,70 · 7 057,90 · 7 940,10 · 8 932,60 · 10 049,20 |
| Counter / QueueComfort | 30 · 60 · 90 \| 144 · 230,40 · 368,60 · 589,80 · 943,70 · 1 509,90 · 2 415,80 · 3 865,30 · 6 184,50 |
| Rental / Gear | 60 · 84 · 117,60 · 164,60 · 230,50 · 322,70 \| 387,20 · 464,60 · 557,50 · 669 · 802,80 · 963,40 · 1 156,10 · 1 387,30 · 1 664,80 · 1 997,80 · 2 397,40 · 2 876,90 · 3 452,30 · 4 142,80 · 4 971,40 · 5 965,70 · 7 158,80 · 8 590,60 |
| Cafe / Terrace | 50 · 70 · 98 · 137,20 · 192,10 · 268,90 · 376,50 · 527,10 \| 685,20 · 890,80 · 1 158 · 1 505,40 · 1 957 · 2 544,10 · 3 307,30 · 4 299,50 · 5 589,40 · 7 266,20 |
| SmallSpots / Common | 70 · 98 · 137,20 · 192,10 · 268,90 · 376,50 · 527,10 · 737,90 · 1 033,10 · 1 446,30 \| 1 880,20 · 2 444,30 · 3 177,60 · 4 130,90 · 5 370,20 · 6 981,30 |
| Staff Tickets / Speed | 80 · 112 · 157 · 220 · 307 \| 475,80 · 737,50 · 1 143,10 · 1 771,80 · 2 746,30 · 4 256,80 |
| Staff Tickets / Kindness | 40 · 60 · 90 · 135 · 203 \| 314,60 · 487,60 · 755,80 · 1 171,50 · 1 815,80 · 2 814,50 · 4 362,50 |
| Staff Rental / Speed | 90 · 126 · 176 · 247 · 346 \| 536,30 · 831,30 · 1 288,50 · 1 997,20 · 3 095,70 · 4 798,30 |
| Staff Rental / Kindness | 50 · 75 · 113 · 169 · 253 \| 392,20 · 607,90 · 942,20 · 1 460,40 · 2 263,60 · 3 508,60 · 5 438,30 |
| Staff Bar / Speed | 70 · 98 · 137 · 192 · 269 \| 417 · 646,40 · 1 001,90 · 1 552,90 · 2 407 · 3 730,80 |
| Staff Bar / Kindness | 40 · 60 · 90 · 135 · 203 \| 314,60 · 487,60 · 755,80 · 1 171,50 · 1 815,80 · 2 814,50 · 4 362,50 |
| Inchangées | WelcomeSign : aucune · Counter / Equipment (15 · 45) · Rental / NewSkis (15) · Cafe / ServiceCounter (35) · Chair / Sections (200 · 400 · 600) · Renfort des 3 postes · embauches · petits endroits (constructions) · plaques d'apparence |
