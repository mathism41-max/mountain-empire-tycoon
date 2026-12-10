# Prix réalistes : tout ×100, sans centimes ; skieurs seuls au début, puis en groupes

Dernière mise à jour : 2026-12-10 (v2 : spec d'application après DEC-126)
Propriétaire : game-economy-designer. Relecteur : lead-luau-developer (argent et sauvegarde : 2e relecteur QA).
Statut : **SPEC D'APPLICATION**. Le ×100 est **décidé** (DEC-126) et appliqué par le Lead en « affichage seulement ». La
règle des groupes (§4) est **à montrer au créateur** avant tout code de groupe.
Simulations (exécutées localement le 2026-12-10, §8) : `economy_price_scale_sim.py` (rythme identique),
`economy_group_size_sim.py` (nouveau : groupes et dépense par personne, recette identique).

## 0. Décisions (DEC-126, créateur, 2026-12-10)

| Point | Décision |
|---|---|
| Facteur | **×100 sur tous les prix et tous les gains**, rythme inchangé à la seconde (Léa 1:57, réparation 6:13 / 6:51 / 7:55, carnet 13:10, courbe B identique). |
| Centimes | **Supprimés.** L'entier sauvegardé ne change pas ; il se lit désormais en **euros entiers** (1 234 = 1 234 €, au lieu de 12,34 €). Aucune conversion de sauvegarde, même marge 2^53 (65 h). |
| Fêtes « 1er million » / « 1er milliard » | Au **montant affiché** : 1 M€ gagné vers 25 min, 1 Md€ vers 2 h 24 (joueur central). |
| Skieurs | « Avant que ces skieurs soient en groupe, évidemment, ils seront tout seuls. Il faut que cela aille dans le sens du développement du jeu. » → §4. |

## 1. Le principe : un seul facteur (rappel)

Chaque prix est fixé en **minutes de recette** au moment de l'achat (DEC-093). Prix et gains multipliés par le même K :
les minutes ne bougent pas, donc le rythme non plus. Un facteur par catégorie casserait le rythme (bâtiments, décor et
améliorations se paient avec le même argent). Primes, cadeaux, quêtes, coffres, hors ligne et gardes anti-triche
suivent le même ×100 **sans changer d'entier**.

## 2. Ordres de grandeur réels (France 2025-2026, de mémoire, **non vérifiés en ligne**, jamais affichés en jeu)

| Dans la vraie vie | Journée | **Semaine (6 jours)** |
|---|---|---|
| Forfait adulte, petite / grande station | 25-35 € / 60-80 € | 150-200 € / 300-450 € |
| Location skis et chaussures | 20-40 € | 100-250 € |
| Repas, chocolats, goûters sur les pistes | 15-30 € | 100-200 € |
| Cours de ski (collectif / particulier) | 30-60 € / 60-100 € l'heure | 150-300 € / 600 € et plus |
| Séjour complet sans logement / avec logement / palace | 80-150 € | 500-1 000 € / 1 500-4 000 € / 10 000 € et plus |

Prix d'achat de la station (référence de la v1) : saisonnier ≈ 3 000 €/mois ; poêle 3 000-8 000 € ; cabane 15 000-50 000 € ;
réparation de téléski 10 000-200 000 € ; école ou restaurant d'altitude 1-5 M€ ; hôtel 20-100 M€.

## 3. Ce que voit le joueur avec ×100

| Heure (central) | Achat ou gain | Avant | **Avec ×100** |
|---|---|---|---|
| départ | Cadeau de Steve (solde de départ) | 10,00 € | 1 000 € |
| 0:16 | Cabane de location | 8 € | 800 € |
| 1:57 | Embaucher Léa | 30 € | 3 000 € |
| 6:13 / 6:51 / 7:55 | Réparation : pylône, câble, gare | 35 / 50 / 75 € | 3 500 / 5 000 / 7 500 € |
| 9:32 | Poêle de la buvette | 45 € | 4 500 € |
| après 10 min | Terrasse niv. 2, 1re amélioration des petits endroits | 70 € | 7 000 € |
| 1 h 01 | École de ski, 1re partie (courbe B) | 17 100 € | 1,71 M € |
| 2 h 11 / 2 h 42 | Hôtel, 1re / 3e partie (courbe B) | 160 000 / 508 000 € | 16,0 / 50,8 M € |
| — | Recette par minute à 10 min / 1 h / 4 h / 29 h | 300 € / 25 000 € / 2,38 M € / 35,9 Md € | 30 000 € / 2,50 M € / 238 M € / 3,59 Bn € |

×500 et ×1000 restent écartés (décor gonflé, marge 2^53 sous 58 h) ; détail dans la v1 de ce document (historique Git).

## 4. Spec : skieurs seuls au début, puis en groupes (à montrer au créateur)

Piliers : Gestion (la station attire une clientèle plus nombreuse), Construction (chaque grand achat l'annonce).
Objectif joueur : voir sa station passer du skieur solitaire aux familles, aux clubs, aux cars, aux trains, puis à la foule.

### 4.1 Solution en 5 lignes

1. **Chaque client paie son séjour d'une semaine** en arrivant : forfait semaine 500 €, location semaine 300 €, formule
   café de la semaine 200 €. Ce sont exactement les prix ×100 d'aujourd'hui, et ils sont **crédibles pour une personne**
   (une semaine de ski sans logement coûte 500 à 1 000 € en vrai, §2). Rien d'autre à inventer, rien de caché.
2. **Palier 0 (« Vestiges de Steve », 0 à 12,7 min) : un skieur visible = une personne**, seule. Elle dépense 650 à 810 €.
3. **Ensuite, la taille des groupes suit les grands achats de la station**, jamais le temps : elle vaut exactement les
   facteurs de clients déjà prévus par la courbe B (renommée × quartiers × affluence × après-chalet,
   ARGENT_QUI_ACCELERE §17). Duos et familles (palier 1), clubs (2), cars (3), trains (4), puis la foule (5 à 10).
4. **La recette ne change pas d'un centime** : recette d'un skieur visible = taille du groupe × séjour d'une personne,
   identique à la recette simulée (contrôle 1 de `economy_group_size_sim.py`, écart 4e-16).
5. **Aucun nombre mensonger** : le nombre de personnes s'affiche tant qu'il reste crédible (≤ 750, un train) ; à partir
   du palier 5, aucun nombre réel ne l'est plus (des milliers puis des millions par skieur) : on affiche « la foule »
   et la renommée, sans nombre.

### 4.2 Pourquoi ce choix (options écartées)

| Option | Problème |
|---|---|
| Forfait journée réaliste (25-50 €) pour un skieur seul | Il faudrait diviser la recette du début par 10 à 20 : le rythme validé (Léa 1:57) part en plus de 20 min. Refusé (rythme). |
| Groupes dès le début (≈ 10 personnes) | Contraire à la demande du créateur (« ils seront tout seuls »). |
| Un skieur seul qui paie 500 € « à la journée » | Pas crédible ; trompe le joueur. |
| N'afficher que le total, jamais un prix unitaire | Le prix du forfait se voit au guichet et dans le panneau de la station. |
| **Séjour d'une semaine + groupes liés à la renommée** | Retenu : un seul mot change (« semaine »), les entiers ne bougent pas, et la croissance vient de la station. |

### 4.3 Tableau des paliers (joueur central, simulé)

« Clients par skieur visible » = G ; « séjour d'une personne » = ce que paie **une** personne (couche de base × 100).
Le prudent et le rapide atteignent les mêmes paliers plus tard ou plus tôt (temps ×1,25 / ×0,75 environ).

| Palier | Nom | Ouvert par | Début | Clients par skieur visible | Clientèle annoncée | Nombre affiché | Séjour d'une personne |
|---|---|---|---|---|---|---|---|
| 0 | Vestiges de Steve | départ | 0 min | **1** | seul | « seul » | 650 → 810 € |
| 1 | Station réparée | fin du Réveil (carnet) | 12,7 min | 2,3 → 4 | duos et familles | ≈ 2 à ≈ 4 | 660 → 1 240 € (max 1 460 €) |
| 2 | Station du village | télésiège, 3e section | 26,6 min | 6 → 20 | familles et clubs | ≈ 6 à ≈ 20 | 1 290 → 1 670 € |
| 3 | Station locale | école de ski | 1 h 01 | 33 → 50 | cars de clubs et de classes de neige | ≈ 33 à ≈ 50 | 1 650 → 2 090 € |
| 4 | Station régionale | hôtel, 1re partie | 2 h 11 | 84 → 530 | trains de vacanciers | ≈ 84 à ≈ 530 | 2 140 → 2 400 € |
| 5 | Station réputée | toit du grand chalet | 3 h 28 | 800 → 1 260 | la foule | aucun | 2 390 → 2 680 € |
| 6 | Station nationale | salon du grand chalet | 5 h 02 | 2 090 → 9 540 | la foule | aucun | 2 710 → 2 770 € |
| 7 | Grande station | hôtel, 4e partie | 6 h 59 | 14 300 → 46 400 | la foule | aucun | 2 960 → 2 750 € |
| 8 | Station internationale | après-chalet n° 21 | 9 h 59 | 78 000 → 564 000 | la foule | aucun | 2 750 → 2 490 € |
| 9 | Station de légende | après-chalet n° 38 | 15 h 59 | 849 000 → 1,73 M | la foule | aucun | 2 490 € |
| 10 | Maître de la vallée | après-chalet n° 42 | 20 h 58 | 2,68 M → 7,44 M | la foule | aucun | 2 490 € |

Lecture : à 1 h, un skieur visible est un club de ≈ 20 personnes qui paient chacune ≈ 1 670 € pour leur semaine
(avec lit au village). La dépense d'une personne monte avec les services (village, école, hôtel, suites) : de 650 € à
3 150 € au plus, ce que coûte une semaine de ski de l'auberge au palace. Les prix posés au guichet restent ceux de la
Config ×100 : forfait semaine 500 € (800 € avec deux remontées), location 300 €, formule café 200 € (250 € au niv. 2),
bar d'altitude 450 €, cours de la semaine 650 à 1 250 €, chambre d'hôtel 13 500 € et suite 45 000 € **par séjour**.

**Important** : la courbe B n'est pas encore branchée (`EconomyRenown.Enabled = false`). Tant qu'elle ne l'est pas,
G = 1 partout : **tous les skieurs du jeu actuel sont seuls**, et la dépense d'une personne suit la couche de base
(650 € à ≈ 2 500 €). Les groupes apparaissent avec le branchement de B, au palier 1.

### 4.4 Règles

- G est calculé **par le serveur** à partir de ce que le joueur possède (palier, quartiers, points d'affluence,
  après-chalet), jamais à partir du temps. Il ne baisse jamais (contrôle 3). Il ne sert **qu'à l'affichage** : aucune
  recette ne le lit en plus de ce qu'elle lit déjà.
- Nombre affiché : « seul » si G < 1,5 ; sinon « ≈ N » avec N = G arrondi (2 chiffres significatifs au-delà de 10 :
  « ≈ 20 », « ≈ 530 »). Paliers 5 à 10 : pas de nombre, « la foule » et le nom de la renommée.
- Les gains flottants restent le **total du groupe** (« +1 600 € »), comme aujourd'hui.
- Les prix unitaires (guichet, panneau de la station, menus) sont **par personne et par séjour** : « Forfait semaine
  · 500 € / pers. ».
- Le passage de palier annonce la nouvelle clientèle (scène de palier déjà prévue, ARGENT §5) : « Les premières
  familles arrivent ! », « Les clubs arrivent ! », « Les cars arrivent ! », « Les trains de vacanciers arrivent ! »,
  « La foule arrive ! ».

### 4.5 Où le joueur le voit

| Endroit | Palier 0 | Paliers 1 à 4 | Paliers 5 à 10 |
|---|---|---|---|
| Panneau de la station | « Clients : seuls » | « Clients par skieur : ≈ 4 (familles) » | « Clients : la foule · Station réputée » |
| Guichet, location, café (prix) | « Forfait semaine · 500 € / pers. » | idem | idem |
| Gain flottant | « +650 € » | total du groupe | total du groupe |
| Passage de palier | — | bandeau « Les familles arrivent ! » | « La foule arrive ! » |

### 4.6 Cas limites

- Fête ×2, heure de pointe, boosts gagnés : ils multiplient la **dépense** (la clientèle dépense plus pendant la fête),
  pas G. Le séjour d'une personne peut alors atteindre ≈ 6 300 € pendant quelques minutes : acceptable (fête).
- Joueur qui revient après une mise à jour : G se recalcule au chargement (palier déduit des possessions).
- Les clients simulés mais non dessinés (prototype : 40 simulés, 15 visibles) existent déjà ; la règle ne change rien
  à ce point.

### 4.7 Critères d'acceptation (testables)

- [ ] Au palier 0, le panneau de la station affiche « seuls » et aucun « ≈ N » (test Luau sur la règle d'affichage).
- [ ] Le texte du nombre vient de G arrondi : G = 2,31 → « ≈ 2 » ; G = 19,6 → « ≈ 20 » ; G = 531 → « ≈ 530 » ; palier 5 →
  aucun chiffre.
- [ ] Brancher G ne change aucune recette : même solde après 10 min de Play avec et sans l'affichage des groupes.
- [ ] G ne baisse jamais au cours d'une session ni au rechargement (test sur RenownRules).
- [ ] Les prix des guichets portent « semaine » et « / pers. » ; aucun texte ne dit « à la journée » à côté d'un
  prix de client.
- [ ] `economy_group_size_sim.py` : TOUS LES CONTRÔLES PASSENT.

## 5. Contradictions avec les décisions et résolution proposée (Studio Director)

| Décision | Ce qu'elle dit | Écart | Résolution proposée |
|---|---|---|---|
| DEC-012 (D11) | « euros et centimes, prix crédibles au départ (chocolat ~2 €, forfait débutant ~5 €) » | Plus de centimes ; forfait 500 €, chocolat 200 € | Annoter DEC-012 « modifiée par DEC-126 » : prix des clients crédibles **pour un séjour d'une semaine** ; D11 (l'argent vient des clients) inchangée. |
| DEC-014 | « prix clients réalistes (forfait 5 €, chocolat 2 €) ; solde en centimes entiers » | L'entier reste, son unité devient 1 € | Annoter DEC-014 : « solde en entiers, 1 unité = 1 € depuis DEC-126 ». |
| DEC-042 | « Au début, chaque client est visible (1, puis 2…) » | Compatible au palier 0 (G = 1) ; dès le palier 1, un skieur visible est un petit groupe | Conforme à la phrase du créateur de DEC-126 (seuls d'abord, groupes ensuite) ; le noter dans DEC-126. |
| DEC-093 §2 et ARGENT §5.1 | « chaque skieur visible représente un groupe » ; dépense par client de 6,50 € à ≈ 250 € ; affluence 3 dès 10 min | Avec ×100, 250 € deviendrait 25 000 € par client ; groupe de 3 dès 10 min | Remplacé par §4 : séjour d'une personne = couche de base × 100 (650 → ≈ 3 150 €), groupe = facteurs de B (1 au palier 0). Note ajoutée dans ARGENT §5.1. |
| Skill `tycoon-economy-balancing` §1, §2, §4 | « dépense par client ≤ ~250 € », « centimes entiers », « chocolat ~2 €, forfait ~5 € » | Même écart | Modifier la skill (fichier du Studio Director) : « séjour d'une personne ≤ ≈ 3 200 € (×100) », « entiers, 1 unité = 1 € », exemples ×100. |
| DEC-015 (D12) | Scènes « premier million », « premier milliard » | Plus tôt (25 min, 2 h 24) | Tranché par DEC-126 : au montant affiché. |

## 6. Mise en œuvre par agent

Le Lead applique le ×100 par le raccourci « affichage seulement » (consigne du Studio Director du 2026-12-10). Liste
trouvée par recherche le 2026-12-10 (`grep` sur « € » dans les chaînes, « / 100 », « // 100 », « ,00 € », fonctions
`money` / `Euros`). Les **181 appels à `Format.Money` / `MoneyShort` (50 fichiers)** se corrigent seuls avec `Format`.

### 6.1 Lead Luau Developer

**Formatage (cœur du changement)**
- `src/shared/Utilities/Format.luau` : `Money` (l. 18) et `MoneyShort` (l. 45) : plus de `// 100` ni de `% 100`,
  plus de « ,xx » ; euros entiers groupés (« 12 450 € »), puis « 1,23 M € », « 1,25 Md € », « 4,20 Bn € » (arrondi vers
  le bas, règle des 999 950).
- Formateurs locaux qui divisent encore par 100 (à brancher sur `Format` ou à corriger) :
  - `src/client/UI/PurchaseJoyRules.luau` l. 156-172 (`money` : `absolute // 100`, `% 100`) ;
  - `src/client/UI/ChestLaunchRules.luau` l. 57-66 (`Euros` : `value // 100`, `rest`) ;
  - `src/client/UI/BeautyTierRules.luau` l. 105-111 (`money` : arrondit `cents / 100` : avec des euros entiers, il
    arrondirait 1 234 € à 1 200 €) ;
  - `src/client/UI/RefonteView.luau` l. 146-152, `src/client/UI/VillageLevelText.luau` l. 76-77,
    `src/client/UI/VillageText.luau` l. 321, `src/shared/Utilities/PadModels.luau` l. 169-177 : retirent « ,00 € »
    (code mort après le changement ; `cents % 100 == 0` de `PadModels` et `RefonteView` à retirer) ;
  - `src/client/Controllers/GuidedBuildController.luau` l. 178 (passe par `RefonteView.MoneyShort` : vérifier).
  (Les fichiers de `src/client/UI/` sont à ui-ux : le Studio Director dit qui les touche.)
- `src/shared/Utilities/LeaderboardRules.luau` l. 72 (`WealthEuros` = `c // 100`) et
  `src/server/Services/LeaderboardService.luau` l. 271 : le classement « Richesse » stocke des centaines d'euros.
  Proposition : garder la valeur stockée (classement inchangé) et **multiplier par 100 à l'affichage** ; ne pas changer
  de clé OrderedDataStore sans accord.
- `src/shared/Utilities/AnalyticsRules.luau` l. 328 (`Euros` = `/ 100`) : voir §6.4 avec l'analyste.

**Ne pas toucher (comportement inchangé, entiers identiques)** : tous les prix et seuils en entiers (Config, `Limits.MaxCents`,
`MaxOfflineRefCents`, gardes `earnRate` / `largeCredit`, seuil du maintien « bouton > 50 € » = 5 000 de `Feedback` et
`RefonteHud`), `PlayerData.eurosToCents` (l. 359, migration des sauvegardes), `RenownRules.StatCents` / `EarnedCents`
(cumuls du schéma v17 en « euros » de l'ancienne unité : à **lire ×100** à l'affichage s'ils sont affichés un jour).

**Textes de journal (sans urgence)** : `HeritageService.luau` l. 212 et 298 (« 0 € », juste), assertions de Config
(`EconomyVillage.luau` l. 240, 298, 328 « multiple de 50 € » → « multiple de 5 000 € » ; Economy* : commentaires
« 5,00 € » → à réécrire par game-economy, §6.5).

**Tests unitaires qui attendent un texte d'argent** (lignes « x,xx € » ou « x € » dans le fichier) :
`tests/unit/Economy.spec.luau` (22), `V1Offline.spec.luau` (17), `PurchaseJoy.spec.luau` (8), `Village.spec.luau` (7),
`V1School.spec.luau` (6), `Reequilibrage.spec.luau` (6), `CourbeB.spec.luau` (6), `BeautyTierUi.spec.luau` (6),
`V1Hotel.spec.luau` (5), `VillageLevels`, `Story`, `RefonteB2`, `Refonte`, `BeautyTiers`, `B6Fixes` (4 chacun),
`V1Level2`, `V1Guide`, `V1BarCabin`, `Track`, `RobuxShop`, `Look`, `Leaderboard` (3), `ItemsV7`, `GroomerUpgrades`,
`Beauty` (2), `Visitor`, `VillageLots`, `V1Chest`, `Summit`, `Quest`, `PlayerData`, `PadP5`, `OneCue`, `NewsPage`, `Guide`,
`Groomer`, `Construction` (1). Plusieurs comptes sont des commentaires : seuls les `expect` sur un texte changent.

**Plus tard (avec la courbe B, §4)** : publier `ClientsPerSkier` (G, nombre) en attribut joueur depuis le serveur
(`RenownRules`), plus le palier ; aucune recette ne le lit.

### 6.2 ui-ux (`src/client/UI/`, `docs/ui/`)

- `src/client/UI/Strings.luau` :
  - l. 770 `Coins = "+10,00 €"` → « +1 000 € » ;
  - l. 5337 « 20 min de recette, 500 € minimum » → « 50 000 € minimum » ; l. 5375 « at least €500 » → « €50,000 » ;
  - l. 423 `Forfait {price} · Attrait` → « Forfait semaine {price} / pers. · Attrait » ;
  - l. 2966 et 3106 (`ACC_08` « Forfaits à la journée ») → « Forfaits à la semaine » ;
  - noms des prix de clients (forfait, location, chocolat / formule café, cours, chambre) : ajouter « semaine » ou
    « séjour » là où un prix est affiché ; l. 2486 « + € par client » peut rester ;
  - commentaires d'exemple (l. 114 « dès 55,00 € », l. 950 « 0,40 € ») à mettre à jour.
- `src/client/UI/LaunchUiDemo.luau` l. 325 « Acheter · 1 500 € » (démo) → montant ×100.
- `src/client/UI/StationPanel.luau` (l. 105, 134 : exemples), panneau de la station : ligne « Clients par skieur » du
  §4.5 (avec la courbe B).
- Formateurs locaux de §6.1 situés dans `src/client/UI/` si le Studio Director les confie à ui-ux.
- Largeurs : « 12 450,50 € » (11 caractères) devient « 1 245 050 € » (11) ; vérifier le prix le plus long des cartouches
  « Acheter · … » (`ChestPicker` `BUY_W = 240`).
- `docs/ui/` : ≈ 25 documents citent des montants en exemple (HUD, MENUS_V2, COFFRES_*, REFONTE_UI, maquettes) : une
  ligne d'avertissement en tête suffit (« montants d'avant DEC-126 : ×100 »).
- Note de mise à jour pour les joueurs : « Les prix passent à l'échelle réelle : tout est multiplié par 100, ta
  station n'a rien perdu. »

### 6.3 narrative-designer

- **Aucune réplique de `Strings.luau` n'écrit un montant en dur** (recherche des bulles de Marcel, Steve, Lina : aucun
  chiffre suivi de « € »). Règle à garder : un montant dans une réplique passe toujours par `{amount}` / `Format`.
- Documents à mettre à jour (×100) : `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` (cagnotte de Steve 20 € → 2 000 €,
  primes 5 à 40 € → 500 à 4 000 €, panneau 5 € → 500 €), `CHAPITRE_01_HERITAGE.md` et `CHAPITRE_02_PREMIERS_CLIENTS.md`
  (plafond des trouvailles 5 € → 500 €, « sous 1 € » → « sous 100 € »), `QUETES_V2.md` (bornes 20 €/min et 60 € ×
  niveau → 2 000 €/min et 6 000 € × niveau), `CHAPITRES_02_07_RESUME.md`, `CHAPITRE_03_VIEILLE_REMONTEE.md`,
  `CINEMATIQUES_VILLAGE.md`.
- Avec la courbe B : 5 bulles courtes de passage de palier (« Les premières familles arrivent ! »… §4.4), Marcel.

### 6.4 analyste-statistiques

- Les événements envoient les mêmes entiers, mais `AnalyticsRules.Euros` (l. 328) divise par 100. Choisir avec le Lead :
  garder `/ 100` et noter la date (valeurs d'avant et d'après comparables), ou passer à `/ 1` à une date notée.
- Marqueur : date et heure du changement dans `docs/analytics/` et `docs/analytics/VITRINE.md` ; si possible un champ
  `unitsPerEuro` (100 avant, 1 après) dans les événements d'argent.
- Classement « Richesse » : même règle (§6.1).

### 6.5 game-economy-designer (moi)

- Commentaires des `src/shared/Config/Economy*.luau` (« 500, -- 5,00 € » : Economy 57 lignes, EconomyProgression 22,
  EconomyAlpha 9, EconomyVillage 9, EconomyShop 4, EconomyRenown 2) : une ligne en tête « 1 unité = 1 € (DEC-126) » et
  réécriture des commentaires, **après** le passage du Lead (pour ne pas toucher les mêmes fichiers en même temps).
- Simulateurs : affichage seulement (`money_short`, `eur()` de 28 scripts), sans toucher aux contrôles Config ↔ sim.
- Ligne d'avertissement en tête des documents économiques de `docs/design/` ; GDD.
- Bulles de palier et G : valeurs vérifiées par `economy_group_size_sim.py`.

### 6.6 QA

- Passe « € » en Play et sur PS5 : aucun « ,00 », aucun ancien montant (« 30 € » à côté de « 3 000 € »), lisibilité TV
  des nombres longs, fêtes du 1er million vers 25 min.

## 7. Risques

| Risque | Parade |
|---|---|
| Un texte oublié affiche encore un ancien montant | Liste du §6 ; passe QA |
| Un formateur local divise encore par 100 | Liste du §6.1 ; tests `PurchaseJoy`, `BeautyTierUi`, `V1Chest` |
| Analytics d'avant et d'après mélangés | Date notée, `unitsPerEuro` |
| « Semaine » mal compris (le skieur repart après 2 descentes) | Abstraction : le skieur visible représente son séjour ; à confirmer par le créateur (question 1) |
| Forfait semaine à 800 € (deux remontées) au-dessus des grandes stations réelles (≈ 450 €) | Accepté comme « tout compris » ; sinon renommer « Forfait semaine tout compris » |
| Nombres de clients irréalistes plus tard | Aucun nombre affiché à partir du palier 5 |

## 8. Vérifications (exécuté localement le 2026-12-10)

- `py -3 -I -X utf8 tools/validation/economy_price_scale_sim.py` : **TOUS LES CONTRÔLES PASSENT** (12) : mêmes achats
  aux mêmes secondes pour ×100 (Léa 1:57, réparation 6:13 / 6:51 / 7:55, carnet 13:10), courbe B identique, 2^53 à 65 h.
- `py -3 -I -X utf8 tools/validation/economy_curve_b_sim.py -v` : **TOUS LES CONTRÔLES PASSENT** (valeurs inchangées).
- `py -3 -I -X utf8 tools/validation/economy_group_size_sim.py -v` (nouveau, ≈ 1 min) : **TOUS LES CONTRÔLES PASSENT** (6) :
  recette identique (écart relatif max 4,4e-16) ; seul au palier 0, 1er groupe 2,31 au palier 1 ; G ne baisse jamais ;
  séjour d'une personne entre 650 € et 3 153 € ; paliers 0 et 1 (sans lit) ≤ 1 500 € (max 1 459 €) ; nombres affichés
  crédibles (familles ≤ 5, clubs ≤ 25, cars ≤ 60, trains ≤ 750). Les bornes de crédibilité sont des propositions
  (ordres de grandeur du §2, non vérifiés en ligne).
- Aucune valeur de la Config n'a changé. Rien n'est vérifié en jeu.

## 9. Questions pour le créateur

1. Chaque client paie **son séjour d'une semaine** (forfait semaine 500 €, location 300 €, formule café 200 €) : d'accord ?
2. Groupes : seul au début (0 à 13 min), puis familles, clubs, cars, trains au fil des grands achats ; à partir de
   « Station réputée » (≈ 3 h 30), « la foule », sans nombre : d'accord ?
3. Plus tard, si la PS5 le permet : dessiner quelques familles qui arrivent ensemble (2 à 3 skieurs) aux paliers 1 et 2 ?
   (pas pour le lancement, je le déconseille avant une mesure de performance).
