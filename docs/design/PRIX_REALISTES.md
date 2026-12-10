# Prix réalistes : tout multiplier, prix et gains, sans changer le rythme

Dernière mise à jour : 2026-12-10
Propriétaire : game-economy-designer. Relecteur : lead-luau-developer (argent et sauvegarde : 2e relecteur QA).
Statut : **PROPOSITION**. Rien n'est changé dans la Config ni dans le code avant l'accord du créateur.
Demande : test PS5 du 2026-12-10, « que les achats aient l'air un tout petit peu plus impressionnants […] des prix qui
ressemblent à la vraie vie tout en gardant notre évolution de prix […] Il suffira juste d'augmenter les gains. »
Simulation : `tools/validation/economy_price_scale_sim.py`, **exécutée localement** le 2026-12-10 (12 contrôles OK, §8).

## 0. En bref

- **Je recommande ×100.** Chaque prix et chaque gain est multiplié par 100 : Léa coûte 3 000 € au lieu de 30 €, la
  gare du téléski 7 500 € au lieu de 75 €, un skieur rapporte 500 € au lieu de 5 €.
- **Le rythme ne change pas d'une seconde.** Si tout est multiplié par le même nombre, chaque achat coûte toujours le même
  nombre de minutes de recette. Simulé : Léa à 1:57, réparation à 6:13 / 6:51 / 7:55, carnet à 13:10, mêmes ~960 achats
  de la courbe B, pour ×100, ×500 et ×1000.
- **×100 ne coûte presque rien en technique.** Le nombre enregistré ne change pas : on lit simplement les « centimes »
  d'aujourd'hui comme des euros (1 234 centimes = 12,34 € aujourd'hui, 1 234 € demain). Pas de conversion des
  sauvegardes, pas de risque sur la limite des grands nombres, et on peut revenir en arrière en changeant un seul réglage.
- **Un point à trancher par le créateur (§4)** : un skieur qui paie 500 €, c'est trop pour une personne. Je propose de
  dire que **chaque skieur visible est un groupe** (famille, club, classe) d'environ 10 personnes.

## 1. Le principe : un seul facteur

Chaque prix du jeu est fixé en **minutes de recette** du joueur au moment où il l'achète (DEC-093, courbe B). Si tous les
prix ET tous les gains sont multipliés par le même nombre K, ces minutes ne bougent pas : le joueur achète la même chose,
à la même seconde.

**Un facteur par catégorie n'est pas possible.** Les bâtiments, les améliorations et le décor se paient avec le même
argent. Si on multiplie les bâtiments par 1 000 et le décor par 100, un bâtiment coûte 10 fois plus de minutes de
recette, et tout le rythme validé (accueil v1.4, courbe B) est à refaire. Il faut donc **un seul K pour tout**, y compris :
primes, cadeaux du jour, quêtes, coffres, gains hors ligne, garde-fous anti-triche.

## 2. Ce que coûtent les choses en vrai (ordres de grandeur)

Ordres de grandeur approximatifs pour la France (2025-2026), de mémoire : ils ne sont **pas vérifiés en ligne** et servent
seulement à comparer les options. Ils ne doivent pas s'afficher dans le jeu.

| Dans la vraie vie | Ordre de grandeur |
|---|---|
| Forfait journée adulte : petite station / grande station | 25-35 € / 60-80 € |
| Location skis et chaussures, 1 jour | 20-40 € |
| Chocolat chaud en station | 4-6 € |
| Ce que dépense un skieur dans la journée (sans logement) | 80-150 € |
| Un saisonnier à la caisse : un mois / une saison (coût employeur) | ≈ 3 000 € / 12 000-15 000 € |
| Panneau ou affichage publicitaire local | quelques centaines à quelques milliers d'euros |
| Poêle à bois professionnel | 3 000-8 000 € |
| Cabane de location en bois | 15 000-50 000 € |
| Remettre en état un pylône, un câble ou la gare d'un téléski | 10 000-200 000 € |
| Petit téléski d'occasion, remonté / téléski neuf | 100 000-400 000 € / 0,5-1,5 M€ |
| Télésiège neuf (fixe / débrayable) | 3-6 M€ / 8-15 M€ |
| Rénover un vieux chalet | 100 000-500 000 € |
| École de ski ou restaurant d'altitude | 1-5 M€ |
| Hôtel 4 ou 5 étoiles en station | 20-100 M€ |

Aucune valeur unique de K ne rend **tout** réaliste : la courbe B multiplie les prix par plus de 10 000 entre la 1re
minute et 4 h, alors que la vraie vie va de 300 € (un sapin) à 100 M€ (un hôtel). K choisit **quand** les prix
ressemblent à la vraie vie.

## 3. Les trois options

Sortie de `economy_price_scale_sim.py` (joueur modèle de l'accueil v1.4, puis courbe B). « Aujourd'hui » = prix en jeu.

### 3.1 Les 15 premiers achats payants (heures du joueur modèle, identiques pour les 3 options)

| Heure | Achat | Aujourd'hui | ×100 | ×500 | ×1000 |
|---|---|---|---|---|---|
| 0:16 | Cabane de location | 8 € | 800 € | 4 000 € | 8 000 € |
| 0:32 | Panneau « Faire venir » 1 | 6 € | 600 € | 3 000 € | 6 000 € |
| 0:42 | Panneau 2 | 17 € | 1 700 € | 8 500 € | 17 000 € |
| 1:10 | Panneau 3 | 20 € | 2 000 € | 10 000 € | 20 000 € |
| 1:57 | **Embaucher Léa** | 30 € | **3 000 €** | 15 000 € | 30 000 € |
| 2:44 | Guichet rénové (1re amélioration) | 25 € | 2 500 € | 12 500 € | 25 000 € |
| 3:10 | Panneau 4 | 9 € | 900 € | 4 500 € | 9 000 € |
| 3:14 à 4:19 | Téléski 1 à 5 | 5 à 22,10 € | 500 à 2 210 € | 2 500 à 11 050 € | 5 000 à 22 100 € |
| 4:11 à 5:13 | Panneaux 5 à 7 | 12,20 à 24,60 € | 1 220 à 2 460 € | 6 100 à 12 300 € | 12 200 à 24 600 € |
| 6:13 / 6:51 / 7:55 | **Réparation : pylône, câble, gare** | 35 / 50 / 75 € | 3 500 / 5 000 / **7 500 €** | 17 500 / 25 000 / 37 500 € | 35 000 / 50 000 / 75 000 € |
| 8:20 | Buvette à crêpes | 25 € | 2 500 € | 12 500 € | 25 000 € |
| 9:32 | Poêle de la buvette | 45 € | 4 500 € | 22 500 € | 45 000 € |
| après 10 min | Achats à 70 € (terrasse niv. 2, 1re amélioration commune des petits endroits ; les « 70 € » cités au test) | 70 € | **7 000 €** | 35 000 € | 70 000 € |
| après 10 min | Sapin de décor | 3 € | 300 € | 1 500 € | 3 000 € |

### 3.2 Gains

| Gain | Aujourd'hui | ×100 | ×500 | ×1000 |
|---|---|---|---|---|
| Forfait d'un skieur | 5 € | 500 € | 2 500 € | 5 000 € |
| Location de skis / chocolat | 3 € / 2 € | 300 € / 200 € | 1 500 € / 1 000 € | 3 000 € / 2 000 € |
| Recette par minute à 10 min (courbe B) | 300 € | 30 000 € | 150 000 € | 300 000 € |
| … à 1 h | 25 000 € | 2,50 M € | 12,5 M € | 25,0 M € |
| … à 4 h | 2,38 M € | 238 M € | 1,19 Md € | 2,38 Md € |
| … à 29 h (fin du lancement) | 35,9 Md € | 3,59 Bn € | 17,9 Bn € | 35,9 Bn € |

### 3.3 Repères plus tardifs (prix de la courbe B, `EconomyRenown`, pas encore branchés)

| Joueur central | Achat | Aujourd'hui | ×100 | ×500 | ×1000 |
|---|---|---|---|---|---|
| ≈ 30 min | Télésiège de Steve, 3e section | 1 730 € | 173 000 € | 865 000 € | 1,73 M € |
| 1 h 01 | École de ski, 1re partie | 17 100 € | **1,71 M €** | 8,55 M € | 17,1 M € |
| 1 h 34 | Bar d'altitude | 19 400 € | **1,94 M €** | 9,70 M € | 19,4 M € |
| 2 h 11 | Hôtel, 1re partie | 160 000 € | **16,0 M €** | 80,0 M € | 160 M € |
| 2 h 42 | Hôtel, 3e partie | 508 000 € | **50,8 M €** | 254 M € | 508 M € |
| 7 h | Hôtel, 4e partie | 60,0 M € | 6,00 Md € | 30,0 Md € | 60,0 Md € |

### 3.4 Comparaison

| | **×100 (recommandé)** | ×500 | ×1000 |
|---|---|---|---|
| Réaliste pendant | les petits achats du début (panneaux, guichet, poêle, décor), l'embauche (≈ un mois de salaire), puis les bâtiments de **1 h à 3 h** (école, bar, hôtel) | la réparation du téléski et l'embauche (≈ une saison) | les gros morceaux des 10 premières minutes (gare 75 000 €, Léa ≈ un an de salaire) |
| Pas réaliste | la réparation du téléski reste 3 à 20 fois moins chère qu'en vrai | décor gonflé (sapin 1 500 €) ; école 8,55 M€ et hôtel 80-254 M€ dès 1-3 h | décor très gonflé (sapin 3 000 €) ; école 17 M€ dès 1 h |
| Ce que rapporte un skieur visible | 500 € (un groupe d'environ 10) | 2 500 € (groupe de 25 à 50) | 5 000 € (un car de 50 à 100) : contraire à « chaque client se voit » au début (DEC-042) |
| Limite des grands nombres (2^53) | **inchangée : 65 h** | 53 h (sous les 58 h exigés) | 49 h (sous les 58 h) |
| Conversion des sauvegardes | **aucune** | toutes les valeurs ×5 | toutes les valeurs ×10 |
| Lisibilité TV | « 3 000 € », « 1,71 M € » ; plus de centimes | idem, nombres plus « bizarres » (8 500, 11 050) | idem |

Variante **×10**, écartée : le forfait (50 €) et la location (30 €) deviennent réalistes pour une personne, mais Léa
coûte 300 € et la gare 750 € : pas assez impressionnant.

## 4. Point à trancher : le prix payé par un skieur

Aujourd'hui, un skieur paie un forfait de 5 € et un chocolat de 2 € : ce sont les « prix crédibles des clients » de
DEC-012, DEC-014 et DEC-093 §2. Avec ×100, le même skieur paie 500 €. **Cela contredit ces décisions** : le Studio
Director doit le présenter au créateur avant toute application. Trois façons de le présenter :

1. **(Recommandée) Chaque skieur visible est un groupe** d'environ 10 personnes : famille, club, classe de neige.
   Par personne, le forfait vaut alors 50 € et la location 30 € : réaliste. Le gain flottant reste « +500 € ». Les
   endroits qui affichent un prix unitaire (panneau de la station « Forfait 8,00 € ») affichent le prix **par
   personne** (« Forfait 80 € / pers. »). Marcel peut le dire en une phrase au début. C'est l'affluence de DEC-093 §5.1,
   qui commence à 10 au lieu de 1.
2. On affiche seulement le total (« +500 € »), jamais le prix unitaire. Simple, mais un forfait à 500 € se verra quand
   même dans le panneau de la station.
3. On garde des prix de clients bas et on ne multiplie que les prix d'achat : **refusé**, car le rythme serait divisé
   par 100 (Léa en plus de 3 h).

Le skieur reste visible un par un au début (DEC-042) : seul ce qu'il représente change.

## 5. Recommandation : ×100

1. C'est la demande du créateur (« un tout petit peu plus impressionnants ») : les montants du début passent de
   « 30 € » à « 3 000 € », sans nombres trop longs.
2. Les prix sont réalistes là où le joueur passe le plus de temps à regarder : les petits achats du début, puis les
   bâtiments de 1 h à 3 h. Pour la réparation du téléski, le mot « Réparer » (pas « Racheter ») rend 3 500 à 7 500 €
   crédibles ; même idée pour les « 70 € » du test, qui deviennent 7 000 € : « Rénover » plutôt que « Racheter ».
3. **Aucun risque technique** : même nombre sauvegardé, même limite des grands nombres (65 h), aucune conversion, retour
   en arrière possible avec un seul réglage.
4. Plus de centimes à l'écran : « 1 220 € » au lieu de « 12,20 € », plus lisible sur TV.

## 6. Ce qu'il faudrait changer (liste pour le Lead et ui-ux, rien n'est fait)

**Argent et sauvegardes**
- Garder les **entiers** tels quels : prix de la Config, solde, cumuls, gains hors ligne, `Limits.MaxCents`,
  `MaxOfflineRefCents`, gardes anti-triche (`earnRate`, `largeCredit`). Seul le **sens** de l'unité change :
  1 unité = 1 € (aujourd'hui 0,01 €).
- Ajouter **un seul réglage** de Config, par exemple `Economy.Display.UnitsPerEuro` (100 aujourd'hui, 1 avec la
  proposition), lu par `Format`. Retour en arrière : remettre 100.
- **Aucune conversion des sauvegardes**, aucun changement de schéma : un joueur qui avait 12,34 € voit 1 234 €. Les
  noms de champs `...Cents` peuvent rester (renommage plus tard, sans urgence) ; un commentaire dans la Config doit dire
  qu'une unité vaut 1 €.
- Limite 2^53 : inchangée (65 h). Si les cumuls passent en « euros entiers » (schéma v17 prévu par ARGENT_QUI_ACCELERE
  §26), ce sera en réalité des « centaines d'euros » : `Format` doit en tenir compte.

**Affichage**
- `Format.Money` et `Format.MoneyShort` : plus de centimes ; euros entiers groupés sous 1 M€ (« 12 450 € »), puis
  « 1,23 M € », « 1,25 Md € », « 4,20 Bn € » (arrondi vers le bas). Le plus grand montant exact devient « 9 007 Bn € »
  (8 caractères : ça tient). Version anglaise : « €12,450 », « €1.23M ».
- Textes avec un montant écrit en dur : `Strings.luau` (≈ 22 lignes avec « € », par exemple « +10,00 € », « 500 €
  minimum » du pack, « dès 55,00 € »), exemples dans les commentaires, bulles de Marcel et de Steve. Les lire depuis
  la Config avec `Format`, ou les multiplier par 100. ≈ 100 fichiers contiennent « € » (beaucoup de commentaires) :
  passe de recherche à faire.
- Panneau de la station et prix unitaires des clients : prix **par personne** si l'option 1 du §4 est retenue.
- Largeur des champs : « 12 450,50 € » (11 caractères) devient « 1 245 050 € » (11) ; rien ne s'allonge en pratique.

**Boutique Robux, coffres, cadeaux, quêtes**
- Les montants en argent (prix des coffres 500 / 1 500 / 4 500 / 12 000 € de DEC-120, pack Pionnier
  `MinCents = 50_000`, cadeaux du jour, récompenses de quêtes) gardent leur entier : ils s'affichent ×100
  (50 000 / 150 000 / 450 000 / 1 200 000 €). Aucun prix en Robux ne change ; aucun produit n'est créé.
- Descriptions de la boutique qui citent un montant : à mettre à jour.

**Jalons**
- Les paliers de recettes de l'XP gardent leurs entiers (aucun effet sur le rythme), mais leurs libellés changent.
- Les scènes prévues « 1er million » et « 1er milliard » (DEC-015) arrivent plus tôt si elles suivent le montant
  affiché : courbe B, 1 M€ affiché gagné vers **25 min** (au lieu de 1 h 22), 1 Md€ vers **2 h 24** (au lieu de 5 h 49).
  À décider : je propose de garder le montant affiché (plus de fêtes au début).

**Analytics**
- Les événements envoient les mêmes entiers. Les tableaux de bord et `docs/analytics/VITRINE.md` doivent savoir qu'à
  partir de la date du changement, 1 unité = 1 € : ajouter la date dans la doc analytics, ou un champ `unitsPerEuro`
  dans les événements d'argent (agent analyste-statistiques).

**Tests et simulateurs**
- Tests Luau qui attendent un texte d'argent (« 148,00 € », « 6,50 € ») : `tests/unit/Economy.spec.luau`,
  `CourbeB.spec.luau`, `Motion.spec.luau` et ceux de `Format`.
- Simulateurs : seul l'**affichage** change (`money_short` de `economy_accel_sim.py`, `eur()` des autres). Les contrôles
  Config ↔ simulation restent justes, car les entiers ne bougent pas. `economy_price_scale_sim.py` (nouveau) reste pour
  prouver que le rythme est le même.
- Documents de design : ajouter en tête des documents économiques une ligne « montants d'avant PRIX_REALISTES : ×100
  pour l'affichage » plutôt que de tout réécrire.

**Joueurs**
- Une ligne dans les notes de mise à jour : « Les prix passent à l'échelle réelle : tout est multiplié par 100, ta
  station n'a rien perdu. »

## 7. Risques

| Risque | Parade |
|---|---|
| Contradiction avec les prix crédibles des clients (DEC-012, DEC-093 §2) | Décision du créateur (§4) avant tout code |
| Un texte oublié affiche encore « 30 € » à côté d'un prix de 3 000 € | Passe de recherche sur « € » et sur les nombres dans `Strings` ; relecture QA en Play |
| Les montants analytics d'avant et d'après mélangés | Date du changement notée, champ `unitsPerEuro` |
| Mal lire les anciens documents | Ligne d'avertissement en tête des documents économiques |
| Le créateur trouve la réparation du téléski encore trop bon marché | La changer seule casserait le rythme ; possible avec un nouveau calage de l'accueil (accord du créateur, DEC-124) |

## 8. Vérifications (exécuté localement le 2026-12-10)

- `py -3 -I -X utf8 tools/validation/economy_price_scale_sim.py` : **TOUS LES CONTRÔLES PASSENT** (12). Pour ×100, ×500
  et ×1000 : mêmes achats aux mêmes secondes dans l'accueil (Léa 1:57, guichet 2:44, réparation 6:13 / 6:51 / 7:55,
  carnet 13:10, plus longue attente 14 s, 0 client perdu, variantes de joueur identiques) ; courbe B : mêmes nombres
  d'achats pour les 3 profils (772 / 960 / 963), plus longue attente identique à 0,05 min près ; 2^53 : ×100 garde 65 h,
  ×500 53 h 05, ×1000 49 h 24, ×1000 en centimes 19 h 33 ; exemples tardifs = valeurs de `EconomyRenown`.
- Simulateurs existants, sans changement (référence) : `economy_accel_sim.py` TOUS LES CONTRÔLES PASSENT ;
  `economy_onboarding_sim.py` TOUS LES CONTRÔLES PASSENT (28) ; `economy_curve_b_sim.py` TOUS LES CONTRÔLES PASSENT ;
  `economy_progression_check.py` TOUS LES CONTRÔLES PASSENT (49).
- Rien n'est vérifié en jeu. La Config n'a pas changé.

## 9. Temps de mise en œuvre estimé (si le créateur accepte)

| Qui | Travail | Durée |
|---|---|---|
| Lead Luau Developer | réglage `UnitsPerEuro`, `Format`, textes en dur côté code, tests | ≈ 1 jour |
| ui-ux | `Strings`, panneau de la station (prix par personne), notes de mise à jour | ≈ 0,5 jour |
| narrative-designer | bulles de Marcel et de Steve qui citent un montant | ≈ 0,25 jour |
| game-economy-designer | affichage des simulateurs, avertissement en tête des documents, GDD | ≈ 0,5 jour |
| QA | passe « € » en Play et sur PS5 (lisibilité TV) | ≈ 0,5 jour |

Total : environ 2,5 à 3 jours-agent, faisable en un seul lot.

## 10. Questions pour le créateur

1. On passe à ×100 (recommandé) ? Ou ×1000 pour un début plus « vrai », en acceptant décor et bâtiments trop chers
   plus tard et une marge technique plus courte ?
2. Un skieur visible = un groupe d'environ 10 personnes (prix affichés par personne) : oui ?
3. Les scènes « 1er million » et « 1er milliard » suivent le montant affiché (donc vers 25 min et 2 h 24) : oui ?
