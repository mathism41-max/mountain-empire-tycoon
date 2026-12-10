# Les 10 premières minutes recalibrées (DEC-108)

Propriétaire : game-economy-designer. Version 1.4, 2026-12-10 (v1.1 validée par DEC-110 ; v1.2 : valeurs posées dans la Config, §12 ; v1.3 : plus d'attente de plus de 15 s entre Welcome3 et Léa, §13 ; v1.4 : plus d'attente de plus de 15 s dans les 3 premières minutes, §14).

Références :
- DEC-108 (`docs/Decisions.md`) ;
- `docs/reports/point-tuto-scenario-2026-12-09.md` §2, §4 et §6 ;
- 3e réponse du consultant FTUE ;
- demande du créateur : seulement des achats qui apprennent une base.

Outils :
- simulation : `tools/validation/economy_onboarding_sim.py` (27 contrôles depuis la v1.4) ;
- contrôle de la Config : `tools/validation/economy_progression_check.py`. Il contrôle l'ordre v4 tant que la Config ne change pas, puis l'ordre DEC-108 dès que le Lead l'applique. Les deux cas ont été exécutés.

Statut : **validé (DEC-110)** ; valeurs **posées dans la Config** le 2026-12-09 (§12), contrôlées par les simulateurs
(exécuté localement). Les règles du §3.5 restent à coder par le Lead ; rien n'est vérifié en jeu.
v1.3 (§13) posée dans la Config le 2026-12-10 (exécuté localement) : prix de Léa et des plaques inchangés ; Léa vers
2:10 et réparation dès 6:15 au lieu des 2:30 et 6:38 cités dans DEC-110 (à confirmer par le Studio Director).
v1.4 (§14) : 2 valeurs posées dans la Config le 2026-12-10 (Welcome2 17 €, guichet v2 25 €, exécuté localement) ; 2
clients à coder par le Lead (4e client de l'ouverture, client envoyé à l'achat de Welcome3). Léa vers 1:57 (prix 30 €
inchangé) : à confirmer par le Studio Director.

---

## 1. En bref

| Objectif | Aujourd'hui (simulé) | Proposé (simulé) |
|---|---|---|
| 1er achat en 15 s au plus | 0:14 | **0:12** (plaque « Offert ») |
| 6 à 8 achats en 3 min | 17 (10 dans la 1re minute) | **7** plaques, plus l'amélioration du guichet |
| Une petite récompense toutes les 15 à 20 s (achat ou « +€ » d'un client) | rafale, puis des trous | **toutes les 10,4 s en moyenne**, au plus 26 s sans rien |
| Léa vers 2:00-2:30, à 30 € | 4:32 (20e achat) | **2:30** (7e achat), **30 €** |
| Léa à 60-70 % du rythme du joueur | 15/min contre ~60/min (25 %) | **15/min contre 24/min = 62,5 %** |
| Patience de 60 s | dès Léa | **à la fin de l'accueil** (8:45 ; au plus tard 10:00) |
| Seulement des achats qui apprennent une base avant la réparation | décor, buvette, caisse, garage, dameuse dès 0:54 | **aucun** décor, buvette, caisse, skis neufs, garage ni dameuse avant 8:45 |
| Grande réparation vers 7-9 min | — | **6:38, 7:21, 8:20** (pylône 35 €, câble 50 €, gare 75 €) ; cinématique 8:24-8:45 |
| Cadeau du jour 1 à la fin de l'accueil | 0:08 (20 € + vitesse) | **8:45** (20 € + bonnet de Steve) |
| La capacité ne fait rien perdre avant 5 min | 0 client perdu | **0 client perdu jusqu'au carnet** |
| Courbe après 10 min inchangée | carnet à 13:39 (modèle) | **carnet à 13:35**, même station au carnet |

Le modèle ne compte pas les boosts gratuits (Fête, Coup de feu, vitesse) : ses temps sont prudents. Il donne
13:39 pour le carnet actuel, contre 12:41 dans l'étude. Ce sont deux modèles différents, **on compare donc toujours
AVANT et APRÈS dans le même modèle.**

---

## 2. Réponses aux points du consultant et du créateur

1. **Faut-il seulement déplacer Léa ? Non.** J'ai simulé « Léa seule » : ordre et prix actuels arrondis (3, 4, 5, 6, 7, 10, 9 €), plaques offertes, cadeau déplacé, 3 clients à l'ouverture, Léa insérée entre la 7e et la 10e place, à 30 € ou 20 €.
   - Résultat : **13 à 15 plaques à 3:00**, au lieu de 6 à 8, et un carnet **+21 à +51 s** plus tard.
   - Le problème du début n'est pas un manque d'achats : c'est une **rafale**, puis des trous. Il faut moins d'achats, un peu plus chers, et des effets plus forts.
2. **Léa** : 2:30 dans la simulation (2:23 à 2:40 selon le joueur). **On garde 30 €.**
3. **Patience de 60 s : option 1 retenue.** Elle démarre à la **fin de l'accueil** : fin de la cinématique de la grande réparation, ou 10:00 au plus tard pour un joueur qui ne répare pas. Jusque-là, on garde les règles d'avant Léa : patience infinie et arrivées en pause à 12 dans la file.
   - L'option 2 est aussi tenue : Léa (15/min) reste au-dessus des arrivées (11,2/min au plus) jusqu'au carnet.
4. **Plaques 1 et 2 « Offert »** (cadeau de Steve) : leur prix passe à 0 et le départ à **10 €**, au lieu de 180 € dont il restait 8,40 €. Le joueur a donc **1,60 € de plus** en poche ; la simulation l'absorbe sans effet sur Léa ni sur le carnet. Les prix sont **ronds** jusqu'à la réparation :
   - avant Léa : 8, 6, 12, 20, puis Léa 30 € ;
   - après Léa : 9, 5, 7, 10, 12,20, 15,20, 22,10, 17,30, 24,60 et 20 €. Les 4 prix à décimales sont gardés tels quels : ils sont repris dans d'autres simulations.
5. **Grande réparation** : voir §5. C'est la 2e partie de la quête « Réparer le téléski de Steve » ; Téléski 1 à 5 en sont la 1re partie.
6. **Cadeau du jour 1** : voir §6 (bonnet de Steve à la place de la vitesse, 20 € à la fin de l'accueil).
7. **Effets visibles** : voir §8 (exigence pour ui-ux et Art).
8. **Créateur : seulement des achats qui apprennent** : voir §3.3 et §4.
   - La voie Small est cachée jusqu'à la fin de la réparation.
   - Une seule apparence (Look) avant : le guichet.
   - Buvette, caisse, skis neufs, garage et dameuse passent après la réparation.
   - Pas d'argent qui s'entasse : jamais plus de 5 s d'affilée avec 10 € de plus que la plaque suivante, entre 1:00 et la réparation.

---

## 3. Valeurs à appliquer (Lead Luau Developer)

### 3.1 `Config/EconomyProgression.Pads` : nouvel ordre de la voie Work

Mêmes 33 identifiants (**aucune clé de sauvegarde ne change**). Ordre complet :

`OpenSlope, OpenTBar, RentalCabin, Welcome1, Welcome2, Welcome3, HireTickets, Welcome4, TBar1, TBar2, TBar3,
Welcome5, TBar4, TBar5, Welcome6, Welcome7, Welcome8, TBar7, TBar8, TBar6, CafeCrepes, CashRegister, CafeCounter,
NewSkis, CafeStove, SecondCounter, RentalLevel2, Garage, Welcome9, PayTerminal, GroomerRestart, Welcome10, Notebook`

`TBar7`, `TBar8` et `TBar6` sont les **3 plaques de la grande réparation** (pylône, câble, gare). Chaque plaque Step
reste la pastille suivante de sa ligne.

### 3.2 Prix et effets qui changent (centimes)

| Plaque | Ligne (pastille) | Prix avant | Prix après | Effet avant | Effet après | Maintien |
|---|---|---|---|---|---|---|
| OpenSlope | — (piste) | 7 160 | **0 (« Offert »)** | | | **0** (était 0,5) |
| OpenTBar | — (téléski) | 10 000 | **0 (« Offert »)** | | | **0** (était 0,5) |
| Welcome1 | WelcomeSign.Ads (1) | 300 | **600** | +28 % | **+33 %** | 0 |
| Welcome2 | WelcomeSign.Ads (2) | 430 | **1 200** | +28 % | **+33 %** | 0 |
| Welcome3 | WelcomeSign.Ads (3) | 600 | **2 000** | +28 % | **+33 %** | 0 |
| Welcome8 | WelcomeSign.Ads (4) | 3 490 | **2 000** | +28 % | **+25,92 %** | 0 |
| Welcome4 | WelcomeSign.Transport (1) | 860 | **900** | +28 % | **+25,92 %** | 0 |
| Welcome6, 7 | WelcomeSign.Transport (2-3) | inchangés | inchangés | +28 % | **+25,92 %** | 0 |
| Welcome9 | WelcomeSign.Transport (4) | 4 960 | **4 000** | +28 % | **+25,92 %** | 0 |
| Welcome5, 10 | WelcomeSign.Partners (1-2) | inchangés | inchangés | +28 % | **+25,92 %** | 0 / 0,5 |
| TBar2 | TBar.Motor (1) | 720 | **700** | +25 % | +25 % | 0 |
| TBar3 | TBar.Cable (1) | 1 050 | **1 000** | +25 % | +25 % | 0 |
| TBar7 (pylône) | TBar.Poles (3) | 4 650 | **3 500** | +25 % | +25 % | 0 |
| TBar8 (câble) | TBar.Cable (2) | 6 740 | **5 000** | +25 % | +25 % | **0** (était 0,5) |
| TBar6 (gare) | TBar.Motor (3) | 3 200 | **7 500** | +25 % | +25 % | **0,5** (était 0) |
| Garage | — (Build) | 5 000 | **4 300** | | | 0 |
| GroomerRestart | — (Build) | 5 000 | **4 300** | | | 0 |

Dans `Upgrades`, il suffit de changer les mêmes valeurs dans les lignes :
- `Ads.steps` commence par `600, 1200, 2000, 2000` ;
- `Ads.perStep` commence par `0.33, 0.33, 0.33, 0.2592` ;
- `Transport.steps` commence par `900, 1730, 2460, 4000` ;
- `Transport.perStep[1..4]` et `Partners.perStep[1..2]` valent `0.2592` ;
- `Poles.steps[3]` vaut `3500` ;
- `Motor.steps` commence par `700, 2210, 7500` ;
- `Cable.steps` commence par `1000, 5000`.

Contrôles :
- Les 10 effets « Faire venir du monde » des plaques donnent le même produit qu'avant : 1,33³ × 1,2592⁷ = 11,809, contre 1,28¹⁰ = 11,806 (+0,03 %).
- Les pastilles suivantes (+15 %, +1,5 %, +2,5 %) ne changent pas. Toutes les lignes restent croissantes.
- **Plaques payées par le joueur : 929,80 €, comme aujourd'hui** (1 101,40 € − 171,60 € offerts).

### 3.3 Voie Small (décor) : cachée jusqu'à la fin de la réparation

Les 10 petits plus ont tous **`requires = { "TBar6" }`** (la gare, 3e plaque de la réparation) :
- DecorFir, DecorBench, DecorBunting, DecorLantern, DecorSled ;
- DecorFlagPole, DecorDeckchair ;
- OldSign1, StationFacade, OldSign2.

Ils apparaissent **après la cinématique**, pour le moment « décore ta station ». Dans la simulation, le joueur en
achète 10 entre 9:01 et 9:37, entre les plaques de la buvette.

### 3.4 Ailleurs dans la Config

| Valeur | Avant | Après | Raison |
|---|---|---|---|
| `Economy.StartingBalance` | 18 000 | **1 000** | plaques 1 et 2 « Offert » |
| `Economy.Objectives` BuildRental `reward` | 1 500 | **500** | moins de rafale à 0:20 (une prime vaut au moins 1 centime) |
| `Economy.Objectives` BuildCafe `reward` | 3 000 | **4 000** | les 10 € vont à la buvette ; **total des primes 580 € inchangé** |
| Looks, `Counter` version 2 | 2 500 | **1 000** | seule apparence avant la fin de l'accueil (2:58) ; garder la version 3 à 25 000 (5e argument de `look()`, sinon elle tomberait à 100 €) |
| `Daily.Days[1]` | `speedSeconds = 300` | **`cosmetic = "EmileBeanie"`** (bonnet de Steve, §6) | la vitesse ×2 est déjà active par défaut |
| `Staff.Tickets.BaseRatePerMinute`, `HireCost` | 15 ; 3 000 | inchangés | la courbe après 10 min dépend du débit |
| `Daily.FirstEverDay1Cents` | 2 000 | inchangé | seul le **moment** change |

### 3.5 Règles à coder (pas des valeurs de Config)

1. **Plaques « Offert »** :
   - prix 0, panneau « Offert » (le cadeau de Steve) ;
   - **sécurité : la démolition de ces objets ne rembourse rien**, sinon un joueur gagnerait 171,60 € en démolissant (remboursement E4-03, `RefundCeilings`) ;
   - une reconstruction plus tard se paie au prix normal.
2. **Clients de l'ouverture** :
   - à l'achat de `OpenTBar`, 3 skieurs **équipés** (sans location) sont déjà en route, à 6, 14 et 22 s du guichet ;
   - ils n'entrent pas dans le motif « 1 sur 2 sans matériel ».
3. **Cadence du joueur au guichet** :
   - **1 client toutes les 2,5 s** à la main (24/min), par exemple un anneau qui se remplit ;
   - aujourd'hui, seul le seau de Net limite (≈ 0,25 s).
4. **Joueur au guichet après Léa** :
   - sa cadence **s'ajoute** à celle de Léa (15 + 24 = 39 clients/min) et ne la remplace jamais ;
   - XP ClientManual, crédit « Customer » et × Fête, comme aujourd'hui.
5. **Patience** :
   - jusqu'à la fin de l'accueil, on garde les règles d'avant Léa (patience infinie, arrivées en pause à 12) ;
   - le minuteur de 60 s démarre à la fin de la cinématique de la grande réparation, ou à 10:00 de jeu au plus tard.
6. **Apparences (Look)** : avant la fin de l'accueil, seule la plaque d'apparence du **guichet** est proposée (vers 2:40, « Améliorer »). Toutes les autres attendent la fin de la cinématique.
7. **Grande réparation** : §5. **Cadeau du jour 1** : §6.

---

## 4. Liste des plaques avant et après (voie Work et petits plus)

Une plaque doit apprendre une de ces bases : plaque, encaisser, « Venir » = plus de clients, téléski = capacité,
embaucher, améliorer, la quête.

| # | AVANT (ordre et heure simulés) | Apprend une base ? | APRÈS (ordre et heure simulés) | Ce qu'elle apprend |
|---|---|---|---|---|
| 1 | OpenSlope 0:14 | oui | OpenSlope 0:12 (Offert) | plaque |
| 2 | OpenTBar 0:18 | oui | OpenTBar 0:16 (Offert) | plaque |
| 3 | RentalCabin 0:22 | scénario §2 | RentalCabin 0:20 | plaque (scénario) |
| 4 | Welcome1 0:26 | oui | Welcome1 0:36 | « Venir » |
| 5 | Welcome2 0:30 | oui | Welcome2 0:46 | « Venir » |
| 6 | TBar1 0:34 | oui | Welcome3 1:15 | « Venir » |
| 7 | Welcome3 0:38 | oui | **HireTickets (Léa) 2:30** | embaucher |
| — | | | apparence du guichet 2:58 | améliorer |
| 8 | TBar2 0:42 | oui | Welcome4 3:15 | « Venir » |
| 9 | TBar3 0:46 | oui | TBar1 3:32 | téléski (quête, 1re partie) |
| 10 | Welcome4 0:50 | oui | TBar2 3:46 | téléski (quête) |
| 11 | DecorFir 0:54 | **non (décor)** | TBar3 4:13 | téléski (quête) |
| 12 | DecorBench 1:08 | **non** | Welcome5 4:40 | « Venir » |
| 13 | DecorBunting 1:12 | **non** | TBar4 4:57 | téléski (quête) |
| 14 | DecorLantern 1:24 | **non** | TBar5 5:01 | téléski (quête) |
| 15 | TBar4 1:54 | oui | Welcome6 5:05 | « Venir » |
| 16 | NewSkis 2:24 | **non** (prix de la location) | Welcome7 5:43 | « Venir » |
| 17 | Welcome5 2:54 | oui | Welcome8 6:07 | « Venir » |
| 18 | TBar5 3:34 | oui | **TBar7 : pylône 6:38** | quête (2e partie) |
| 19 | DecorSled 3:45 | **non** | **TBar8 : câble 7:21** | quête |
| 20 | HireTickets 4:32 | oui | **TBar6 : gare 8:20** | quête : le téléski est restauré |
| — | | | **cinématique de 21 s, 8:24-8:45 ; cadeau du jour 1** | |
| 21 | CafeCrepes 5:14 | **non** (buvette) | CafeCrepes 8:45 | après l'accueil |
| 22 | Welcome6 5:18 | oui | CashRegister 8:49 | après l'accueil |
| 23 | CafeCounter 5:22 | **non** | CafeCounter 8:53 | après l'accueil |
| 24 | CashRegister 5:26 | **non** (débit de Léa) | NewSkis 8:57 | après l'accueil |
| 25 | DecorFlagPole 5:30 | **non** | 10 petits plus 9:01-9:37 (« décore ta station ») | après l'accueil |
| 26 | Welcome7 5:56 | oui | CafeStove 10:02 | après l'accueil |
| 27 | TBar6 6:29 | oui | SecondCounter, RentalLevel2, Garage, Welcome9, PayTerminal, GroomerRestart, Welcome10 | après l'accueil |
| 28 | TBar7 7:11 | oui | Notebook (carnet) 13:35 | |
| 29-30 | CafeStove 7:54, DecorDeckchair 8:01 | **non** | | |
| 31-32 | SecondCounter 8:51, RentalLevel2 9:40 | **non** | | |
| 43 | Notebook 13:39 | | | |

La quête n'a pas besoin de la buvette, de la caisse, du garage ni de la dameuse : ils passent tous après la réparation.

---

## 5. La grande réparation du téléski de Steve

| Étape | Plaque (identifiant gardé) | Ligne | Prix | Effet | Temps simulé |
|---|---|---|---|---|---|
| 1/3 Pylône | `TBar7` | Poles (3e) | **35 €** | capacité +25 % | 6:38 |
| 2/3 Câble | `TBar8` | Cable (2e) | **50 €** | capacité +25 % | 7:21 |
| 3/3 Gare | `TBar6` | Motor (3e) | **75 €** | capacité +25 % ; **le téléski passe au vrai modèle** | 8:20 |

- **Coût : 160 €** ; **capacité ×1,95** (de 20,3 à 39,7 skieurs/min).
- **Vrai modèle** : à la 3e étape, le téléski reçoit gratuitement sa **version d'apparence 2** (ligne « Look » de `TBar`, 60 € aujourd'hui). Aucun effet d'argent.
- **Cinématique « héritage »** de 21 s, passable, de 8:24 à 8:45. Ensuite viennent la fin de l'accueil, le cadeau du jour 1, la voie Small et le minuteur de patience.
- **Quête « Réparer le téléski de Steve »** :
  - 1re partie, **Téléski 1 à 5** (5 pastilles, 3:32 à 5:01, capacité ×3,05) ;
  - 2e partie, la **grande réparation** (3 plaques).
  - La carte s'affiche à 3:00, comme dans le scénario.
- **Pourquoi ces 3 plaques et pas 3 plaques de plus.** Ce sont les 3 pastilles qui suivaient déjà Téléski 1 à 5 : elles prennent de nouveaux noms, de nouvelles places sur le téléski et des prix ronds. Le Réveil garde ses 43 plaques. 3 plaques **en plus** de Téléski 6 à 8 retarderaient le carnet de **+33 s** (3 × 20 €) à **+1 min 55** (35, 50, 75 €), donc la courbe changerait.
- L'objectif `UpgradeLift` (niveau 2 du téléski, 40 €) n'est **pas** déclenché : la réparation ne change pas le niveau.

---

## 6. Cadeau du jour 1

> **Mise à jour du 2026-12-10 soir (décision du créateur, CALENDRIER_CADEAUX §11)** : le cadeau du jour 1 devient une **Fête ×2 de 5 min** (en plus des 20 € de Steve au tout 1er cadeau) ; le coffre de glace Épique+ passe au 2e cadeau. La raison écrite plus bas pour écarter une Fête (« la courbe avancerait ») est donc levée par le créateur. Simulation (`economy_daily_gifts_sim.py`, J7, Réveil rejoué avec la Fête) : **carnet à 10:45 au lieu de 13:10** si la Fête démarre à l'ouverture ; à montrer au créateur (DEC-124), options A / B / C au §11.2 du calendrier.

- **Remplacer la vitesse** (invisible, puisque le déplacement ×2 est déjà actif) par le **bonnet de Steve** : un accessoire d'avatar, cosmétique, **sans aucun effet d'argent**. Un boost de clients a été écarté : une Fête de 3 min à 9 min, c'est +3 min de recette (~200 €) avant le carnet, donc la courbe avancerait.
- **Les 20 €** (`FirstEverDay1Cents`) :
  - ils ne sont plus donnés au début ;
  - l'icône du cadeau pulse à la fin de la cinématique de la réparation (8:45 dans la simulation) ;
  - le joueur l'ouvre d'un appui et reçoit 20 € et le bonnet.
- **Un joueur qui part avant la fin de l'accueil** reçoit le cadeau à sa 2e session. Le délai de 20 h part de l'ouverture.
- **À signaler** : le jour 4 donne aussi une vitesse (`speedSeconds = 300`), invisible pour la même raison. Proposition à trancher : un décor Commun (comme le jour 5) ou une Fête de 3 min. La Fête demande une simulation avant.

---

## 7. Chronologie minutée des 10 premières minutes (simulée)

Le temps commence à l'apparition du personnage. Avant : cinématique de 8 s. Après : plan de 6 s. Ensuite, 6 s de
marche jusqu'à la plaque 1. Colonnes :
- **en poche** : l'argent juste après l'achat ;
- **clients/min** : les arrivées à ce moment ;
- **s sans rien** : les secondes où le joueur était libre sans rien pouvoir payer, depuis l'achat d'avant. Il encaisse alors ses clients, donc il ne s'ennuie pas : c'est de l'épargne.

### 7.1 AVANT (référence v4)

| Temps | # | Plaque | Prix | En poche | Clients/min | s sans rien |
|---|---|---|---|---|---|---|
| 0:14 | 1 | OpenSlope | 71,60 € | 133,40 € | 0 | 0 |
| 0:18 | 2 | OpenTBar | 100,00 € | 43,40 € | 1,5 | 0 |
| 0:22 | 3 | RentalCabin | 8,00 € | 50,40 € | 1,5 | 0 |
| 0:26 | 4 | Welcome1 | 3,00 € | 47,40 € | 1,9 | 0 |
| 0:30 | 5 | Welcome2 | 4,30 € | 43,10 € | 2,5 | 0 |
| 0:34 | 6 | TBar1 | 5,00 € | 38,10 € | 2,5 | 0 |
| 0:38 | 7 | Welcome3 | 6,00 € | 32,10 € | 3,1 | 0 |
| 0:42 | 8 | TBar2 | 7,20 € | 24,90 € | 3,1 | 0 |
| 0:46 | 9 | TBar3 | 10,50 € | 14,40 € | 3,1 | 0 |
| 0:50 | 10 | Welcome4 | 8,60 € | 5,80 € | 4,0 | 0 |
| 0:54 | 11 | DecorFir | 3,00 € | 2,80 € | 4,0 | 0 |
| 1:08 | 12 | DecorBench | 5,00 € | 2,80 € | 4,0 | 7 |
| 1:12 | 13 | DecorBunting | 2,00 € | 0,80 € | 4,0 | 0 |
| 1:24 | 14 | DecorLantern | 2,00 € | 6,80 € | 4,0 | 5 |
| 1:54 | 15 | TBar4 | 15,20 € | 4,60 € | 4,0 | 20 |
| 2:24 | 16 | NewSkis | 15,00 € | 2,60 € | 4,0 | 20 |
| 2:54 | 17 | Welcome5 | 12,20 € | 3,90 € | 5,2 | 20 |
| 3:34 | 18 | TBar5 | 22,10 € | 0,30 € | 5,2 | 27 |
| 3:45 | 19 | DecorSled | 3,00 € | 5,80 € | 5,2 | 4 |
| 4:32 | 20 | HireTickets (Léa) | 30,00 € | 2,80 € | 5,2 | 31 |
| 5:14 | 21 | CafeCrepes | 25,00 € | 34,80 € | 5,2 | 38 |
| 5:18-5:30 | 22-25 | Welcome6, CafeCounter, CashRegister, DecorFlagPole | 77,30 € | 3,60 € | 6,6 | 0 |
| 5:56 | 26 | Welcome7 | 24,60 € | 4,30 € | 8,4 | 22 |
| 6:29 | 27 | TBar6 | 32,00 € | 3,70 € | 8,4 | 29 |
| 7:11 | 28 | TBar7 | 46,50 € | 4,30 € | 8,4 | 38 |
| 7:54 | 29 | CafeStove | 45,00 € | 6,40 € | 8,4 | 39 |
| 8:01 | 30 | DecorDeckchair | 10,00 € | 2,90 € | 8,4 | 3 |
| 8:51 | 31 | SecondCounter | 60,00 € | 2,40 € | 8,4 | 46 |
| 9:40 | 32 | RentalLevel2 | 55,00 € | 3,40 € | 8,4 | 45 |

Secondes sans rien d'abordable : **75 s avant 3:00, 411 s avant 10:00**. Carnet à 13:39.

### 7.2 APRÈS (proposition)

| Temps | # | Plaque | Prix | En poche | Clients/min | s sans rien |
|---|---|---|---|---|---|---|
| 0:12 | 1 | OpenSlope (Offert) | 0 € | 15,00 € | 0 | 0 |
| 0:16 | 2 | OpenTBar (Offert) : station ouverte, 3 clients en route | 0 € | 25,00 € | 1,5 | 0 |
| 0:20 | 3 | RentalCabin | 8,00 € | 22,00 € | 1,5 | 0 |
| 0:27 | — | 1er client encaissé à la main | | | | |
| 0:36 | 4 | Welcome1 (+33 %) | 6,00 € | 26,00 € | 2,0 | 0 |
| 0:46 | 5 | Welcome2 (+33 %) | 12,00 € | 19,00 € | 2,7 | 0 |
| 1:15 | 6 | Welcome3 (+33 %) | 20,00 € | 4,00 € | 3,5 | 20 |
| **2:30** | 7 | **HireTickets (Léa)** | 30,00 € | 0,00 € | 3,5 | 51 |
| 2:58 | — | 1re amélioration : apparence du guichet | 10,00 € | 3,00 € | 3,5 | 24 |
| 3:00 | — | carte de quête « Réparer le téléski de Steve » | | | | |
| 3:15 | 8 | Welcome4 | 9,00 € | 2,00 € | 4,4 | 13 |
| 3:32 | 9 | TBar1 | 5,00 € | 2,00 € | 4,4 | 13 |
| 3:46 | 10 | TBar2 | 7,00 € | 3,00 € | 4,4 | 10 |
| 4:13 | 11 | TBar3 | 10,00 € | 6,00 € | 4,4 | 23 |
| 4:40 | 12 | Welcome5 | 12,20 € | 6,80 € | 5,6 | 23 |
| 4:57 | 13 | TBar4 (1re étoile juste avant : +40 €) | 15,20 € | 36,60 € | 5,6 | 13 |
| 5:01 | 14 | TBar5 | 22,10 € | 14,50 € | 5,6 | 0 |
| 5:05 | 15 | Welcome6 | 17,30 € | 5,20 € | 7,0 | 0 |
| 5:43 | 16 | Welcome7 | 24,60 € | 6,60 € | 8,9 | 34 |
| 6:07 | 17 | Welcome8 | 20,00 € | 4,60 € | 11,2 | 20 |
| **6:38** | 18 | **TBar7 : pylône (1/3)** | 35,00 € | 3,60 € | 11,2 | 27 |
| **7:21** | 19 | **TBar8 : câble (2/3)** | 50,00 € | 5,60 € | 11,2 | 39 |
| **8:20** | 20 | **TBar6 : gare (3/3) : téléski restauré** | 75,00 € | 0,60 € | 11,2 | 55 |
| 8:24-8:45 | — | cinématique de 21 s ; cadeau du jour 1 (+20 €, bonnet) ; minuteur de patience | | | | |
| 8:45-8:57 | 21-24 | CafeCrepes, CashRegister, CafeCounter, NewSkis | 90,00 € | 10,20 € | 11,2 | 0 |
| 9:01-9:37 | 25-34 | les 10 petits plus (« décore ta station ») | 60,00 € | 13,00 € | 11,2 | 0 |

Secondes sans rien d'abordable : **95 s avant 3:00, 385 s avant 10:00**. Carnet à 13:35.

- **Argent qui s'entasse : non.** Entre 1:00 et la réparation, le joueur n'a jamais eu 10 € de plus que la plaque suivante pendant plus de **5 s** d'affilée. Le plus gros montant en poche, 36,60 €, vient de la prime de la 1re étoile ; il est dépensé dans les 8 s.
- **Les 51 s avant Léa sont de l'épargne** (de 1:15 à 2:30). Le joueur encaisse un client toutes les 26 s au plus.
- **Les 55 s avant la gare aussi** : c'est la plus grosse plaque, celle de la cinématique.

### 7.3 Minute par minute (APRÈS, entre parenthèses AVANT)

| Min | Arrivées/min | Capacité du téléski /min | Guichet /min | Servis | € des skieurs |
|---|---|---|---|---|---|
| 1 | 2,7 (4,0) | 6,7 (13,0) | joueur (joueur) | 3 (0) | 15,00 € (0,00 €) |
| 2 | 3,5 (4,0) | 6,7 (16,3) | joueur (joueur) | 3 (4) | 18,00 € (26,00 €) |
| 3 | 3,5 (5,2) | 6,7 (16,3) | 15 (joueur) | 4 (4) | 26,00 € (26,50 €) |
| 4 | 4,4 (5,2) | 10,4 (20,3) | 15 (joueur) | 4 (5) | 26,00 € (32,00 €) |
| 5 | 5,6 (5,2) | 16,3 (20,3) | 15 (15) | 4 (5) | 26,00 € (35,50 €) |
| 6 | 8,9 (8,4) | 20,3 (20,3) | 15 (20) | 7 (6) | 47,00 € (44,90 €) |
| 7 | 11,2 (8,4) | 25,4 (25,4) | 15 (20) | 10 (8) | 65,00 € (62,80 €) |
| 8 | 11,2 (8,4) | 31,8 (31,8) | 15 (20) | 11 (8) | 70,00 € (62,80 €) |
| 9 | 11,2 (8,4) | 39,7 (31,8) | 20 (40) | 11 (9) | 75,20 € (72,50 €) |
| 10 | 11,2 (8,4) | 39,7 (31,8) | 20 (40) | 11 (8) | 84,60 € (66,50 €) |

---

## 8. Effets visibles des plaques (exigence pour ui-ux et Art, sans simulation)

Chaque achat doit se voir dans le monde, pas seulement dans un chiffre :
- **« Venir » (Welcome1 à 10)** : plus de voitures sur la route du col, et la navette qui s'arrête au parking. Il en faut plus à chaque palier, avec un pic juste après l'achat : 3 à 5 s de circulation plus dense.
- **Téléski 1 à 5** : perches rapprochées et moteur qui tourne plus vite. On voit plus de skieurs sur le câble.
- **Grande réparation** : chaque plaque change une partie précise du modèle (pylône neuf, câble neuf, gare restaurée). À la 3e, le téléski passe au vrai modèle (version 2), puis la cinématique.
- **Léa** : elle arrive à pied jusqu'au guichet (scénario §2).
- **Apparence du guichet** : passage des cubes au modèle simple, avec un avant et après visible.
- **Encaissement** : « +5 € » qui vole vers le compteur à chaque client, du joueur comme de Léa.

---

## 9. Robustesse (variantes exécutées)

| Variante | Léa | Plaques à 3:00 | Réparation | Carnet (avant) |
|---|---|---|---|---|
| central | 2:30 | 7 | 6:38 - 8:20 | 13:35 (13:39) |
| joueur lent (6 s par plaque, 5 s vers le guichet) | 2:40 | 7 | 6:48 - 8:30 | 13:46 (13:50) |
| joueur rapide (3 s, 2 s) | 2:23 | 7 | 6:33 - 8:15 | 13:28 (13:34) |
| satisfaction 60 | 2:30 | 7 | 7:00 - 8:42 | 13:56 (13:52) |
| satisfaction 80 | 2:30 | 7 | 6:35 - 8:17 | 13:32 (13:33) |
| sans les 3 clients de l'ouverture | **3:25** | 6 | 7:17 - 9:04 | 14:15 (13:39) |
| cadence du joueur à 1 s | 2:23 | 7 | 6:34 - 8:16 | 13:31 (13:39) |

Les clients de l'ouverture sont **indispensables**. Aucun client n'est perdu dans aucune variante.

---

## 10. Points à signaler au Studio Director

1. **Niveau 2 à 0:20**, et non vers 4:00. Avec les sources d'XP actuelles (15 % du niveau par nouvel objet, 20 % par objectif), les 3 premières plaques suffisent.
   - Proposition, sans toucher à l'économie : le HUD n'affiche le niveau qu'au 1er passage de niveau après 3:30, ou au niveau 3.
   - L'arbre s'ouvre à 4:40.
   - Je ne change pas l'XP sans demande.
2. **L'icône « + capacité » ne s'allumera pas avant 5 min** si elle attend une file pleine : la file du téléski ne dépasse jamais 1 skieur. Il faut un seuil plus bas, par exemple 3 skieurs qui attendent plus de 10 s, ou déplacer cette leçon après l'accueil.
3. **1re étoile à 4:57** (satisfaction supposée de 70), contre 2:45 dans le scénario. À mesurer en Play. Si elle arrive plus tôt, sa prime de 40 € avance aussi : à resimuler.
4. **Cadence de 2,5 s au guichet** : c'est plus lent qu'aujourd'hui. Il le faut pour que Léa vaille 60-70 % du joueur sans toucher à son débit. À valider au test PS5.
5. **La réparation commence à 6:38**, avant les « 7 min » visées. Pour la décaler, il faudrait des prix plus hauts (50, 75, 95 €, compensés sur le garage et la dameuse) et deux « Venir » de plus avant elle.
6. **Jour 4 du cadeau** : la vitesse y est aussi invisible (§6).
7. **Sécurité** : aucun remboursement pour les plaques « Offert » (§3.5, point 1).

---

## 11. Critères d'acceptation (testables)

1. `economy_onboarding_sim.py` passe ses 20 contrôles.
2. `economy_progression_check.py` passe avec la Config d'aujourd'hui (44 contrôles) et avec la Config appliquée (45 contrôles, ordre DEC-108).
3. En Play, sur une sauvegarde neuve (`_DEV`), l'entonnoir chronométré donne :
   - achat 1 ≤ 0:15 ;
   - 6 à 8 plaques à 3:00 ;
   - Léa entre 2:00 et 2:45 ;
   - aucun petit plus et aucune autre apparence que le guichet avant la fin de la cinématique ;
   - les 3 plaques de la réparation entre 6:30 et 10:00 ;
   - carnet entre 12:00 et 14:30.
4. **Patience** : aucun client ne part du guichet avant la fin de la cinématique (`counterLeft` = 0), même si le joueur ne revient jamais au guichet.
5. **Cadeau du jour 1** : aucun crédit avant la fin de la cinématique, puis 20 € et le bonnet. Un joueur parti avant la reçoit à sa 2e session.
6. **Démolition** : démolir la piste ou le téléski « Offert » rembourse 0 €.
7. **Joueur au guichet avec Léa** : une file de 10 clients se vide en 16 s environ (39/min), contre 40 s avec Léa seule.

---

## 12. Application dans la Config (v1.2, 2026-12-09, PLAN_ULTRA U1)

Posé par le game-economy-designer (valeurs seulement) :

| Fichier | Valeur | Avant | Après |
|---|---|---|---|
| `Config/EconomyProgression.Pads` | ordre de la voie Work | v4 | ordre du §3.1 (mêmes 33 identifiants) |
| | prix et maintien des plaques | v4 | §3.2 (OpenSlope et OpenTBar 0 €, maintien 0 ; TBar8 maintien 0 ; TBar6 maintien 0,5) |
| | `requires` des 10 petits plus | divers | `{ "TBar6" }` |
| `Config/EconomyProgression.Upgrades` | début des lignes Ads, Transport, Partners, Poles, Motor, Cable | v4 | §3.2 |
| `Config/EconomyProgression.Daily.Days[1]` | `speedSeconds = 300` | présent | **retiré** (DEC-110 A) |
| `Config/Economy.StartingBalance` | | 18 000 | **1 000** |
| `Config/Economy.Objectives` | BuildRental / BuildCafe | 1 500 / 3 000 | **500 / 4 000** |

**Ordre de la grande réparation et sauvegardes.** Dans la Config v4, `TBar6` venait avant `TBar7` ; avec l'ordre du
§3.1, il vient après `TBar7` et `TBar8`. Chaque plaque garde sa pastille dans sa ligne (`TBar7` = Poles 3,
`TBar8` = Cable 2, `TBar6` = Motor 3), donc **aucun identifiant ne change et aucune migration n'est nécessaire** :
`HeritageLiftRules.RepairPad = "TBar6"` désigne bien la 3e et dernière étape (la gare). Les plaques visibles sont « la
1re non achetée de chaque voie » (`PadRules.Visible`) : une sauvegarde v4 en cours d'accueil reprend sans erreur
(les plaques déjà achetées sont sautées). Contrôle ajouté dans `economy_progression_check.py`.

**Restent au Lead** (ils demandent un changement de type, d'aide ou de règle, hors des valeurs) :
1. Apparence v2 du guichet à **10 €** en gardant la version 3 à **250 €** : `look()` et l'assert « v3 = v2 × V3Factor »
   l'interdisent aujourd'hui ; il faut une exception explicite (5e argument `v3`) et adapter l'assert.
2. Bonnet de Steve au jour 1 : champ cosmétique dans `Refonte.DailyDaySpec`, objet `EmileBeanie` au catalogue, remise
   par `DailyRules` ; les 20 € à la fin de l'accueil (ou à la 2e session).
3. Les règles du §3.5 (plaques « Offert » à 0 € et remboursement nul, clients de l'ouverture, cadence de 2,5 s, joueur
   qui s'ajoute à Léa, patience après l'accueil, une seule apparence avant la fin) et le niveau affiché après 3:30
   (DEC-110 C).

## 13. v1.3 : des clients plus serrés entre Welcome3 et Léa (2026-12-10)

**Constat du Lead** (trajet simulé d'une partie neuve, avant le test PS5 du créateur) : après Welcome3 (20 €), le
joueur économise environ 85 s au guichet pour Léa (30 €), avec cinq attentes de 14,5 à 17,4 s entre deux clients. Notre
seuil de temps mort est 15 s. Cause : 3,5 arrivées par minute après Welcome3, donc un client toutes les 17 s.

**Options comparées** (`economy_onboarding_sim.py`, mêmes hypothèses ; « fenêtre » = attentes entre deux
récompenses de Welcome3 à Léa) :

| Option | Fenêtre (s) | Léa | Réparation (1re plaque) | Carnet | Verdict |
|---|---|---|---|---|---|
| v1.2 (Config du 2026-12-09) | 20, 18, 17, 17 | 2:26 | 6:34 | 13:31 | constat confirmé |
| (a) Léa 30 € -> 20 € | 20, 18, 17 | 2:09 | 6:03 | 13:01 | **écartée** : les attentes de 17 à 20 s restent (le rythme ne change pas), réparation avant 6:30 ; et Léa à 30 € vers 2:30 est validée par le créateur (DEC-110) |
| (b) 2 clients envoyés à l'achat de Welcome3 | 7, 6, 7, 18, 17 | 2:09 | 5:58 | 12:55 | **écartée seule** : il reste deux attentes de 17-18 s, et 10 € de plus avancent la réparation de 36 s |
| **(c) retenue** : 3 premiers panneaux +45 %, Welcome4 et 5 compensent, guichet 20 € | **16, 15, 13, 13** | **2:10** | **6:15** | **13:12** | un client toutes les 13,1 s ; station identique dès Welcome5 |

**Valeurs posées** (`Config/EconomyProgression`) :

| Valeur | v1.2 | v1.3 | Pourquoi |
|---|---|---|---|
| Ads `perStep` 1 à 3 (Welcome1, 2, 3) | 0,33 | **0,45** | 1,5 × 1,45³ = 4,57 arrivées/min après Welcome3 : un client toutes les 13,1 s (17,0 s avant) |
| Transport `perStep[1]` (Welcome4) | 0,2592 | **0,1062** | 1,45³ × 1,1062² = 1,33³ × 1,2592² (écart 0,006 %) : dès Welcome5 (~3:40), mêmes arrivées qu'en v1.2 |
| Partners `perStep[1]` (Welcome5) | 0,2592 | **0,1062** | idem |
| Apparence v2 du guichet (`LOOK_TARGETS` Counter) | 10 € | **20 €** | absorbe les ~10 € de clients en plus entre Welcome3 et Welcome5 ; la 1re amélioration reste vers 2:45 (0,9 min de recette) |

Produit des 10 panneaux : 11,810 contre 1,28¹⁰ = 11,806 (0,03 %) ; au carnet, la station est la même. Prix en minutes
de recette (5 € par client) : Welcome3 20 € ≈ 1,3 min à 1:10 (3,2 clients/min) ; Léa 30 € ≈ 1,3 min à 2:10
(4,6 clients/min) ; le guichet 20 € ≈ 0,9 min à 2:44.

**Effets mesurés** (v1.2 -> v1.3) : Léa 2:26 -> 2:10 ; 7 achats à 3:00 (inchangé) ; 1re amélioration 2:54 -> 2:44 ;
grande réparation 6:34 / 7:17 / 8:16 -> 6:15 / 6:53 / 7:57 ; carnet 13:31 -> 13:12 (référence v4 13:39, écart 27 s) ;
aucun client perdu ; argent jamais entassé plus de 5 s. Aucun effet après le carnet (courbe B, coffres de DEC-120,
StartKit, plaques suivantes : simulateurs passés, voir le rapport).

**Contrôles ajoutés** : un client toutes les 14 s au plus après Welcome3 ; fenêtre Welcome3 -> Léa sans attente de plus
de 15 s, sauf la 1re (bornée à 16 s : ces clients sont partis avant l'achat, 20 s de marche) ; 5 premiers panneaux =
v1.2 à 0,01 % ; Config <-> simulation pour le prix du guichet. **Contrôle desserré, dit ici** : 1re plaque de la
réparation « après 6:30 » -> « après 6:10 » (elle arrive 20 s plus tôt ; la gare reste avant 8:00). Le modèle tient aussi
compte de l'apparition à 28 studs de la 1re plaque (Play du 2026-12-10 : 2 s de marche au lieu de 6).

**Ce qui reste** (au-delà de la v1.3, à trancher par le Studio Director) :
1. La 1re attente après Welcome3 (16 s) : un seul client équipé envoyé à l'achat de Welcome3 (8 s de marche, variante
   réduite de l'option b du Lead, code à écrire) la ramène à 11 s, mais avance Léa à 1:57 et la réparation à 6:04 ; à
   ne faire qu'avec une compensation (guichet 25 €).
2. Avant Welcome3, de 0:42 à 1:07 (25 s, déjà présent en v1.2 : 26 s) : les 3 clients de l'ouverture sont passés et
   le premier client « normal » n'est pas encore arrivé (1,5 arrivée/min au départ, 20 s de marche). Le joueur a 19 €
   pour un Welcome3 à 20 €. Piste : un 4e client de l'ouverture à ~38 s de marche (`WelcomeRules.OpeningSkiers`, code du
   Lead), avec une compensation de 5 € à simuler.
3. Les secondes ci-dessus viennent d'un modèle déterministe à la seconde ; le vrai rythme se juge sur PS5.

Points 1 et 2 traités par la v1.4 (§14).

## 14. v1.4 : aucune attente de plus de 15 s dans les 3 premières minutes (2026-12-10)

Suite des points 1 et 2 du §13. Seuil : 15 s entre deux récompenses (achat, client encaissé, prime), du 1er achat à
3:00. En v1.3, deux attentes le dépassaient : **25 s de 0:42 à 1:07** (le joueur a 19 € pour un Welcome3 à 20 €, les
3 clients de l'ouverture sont passés, le 1er client « normal » marche encore) et **16 s juste après Welcome3** (clients
partis avant l'achat, au rythme d'avant).

**Options simulées** (`economy_onboarding_sim.py`, mêmes hypothèses ; « plus longue » = plus longue attente du 1er
achat à 3:00) :

| Option | Plus longue | Welcome3 | Léa | Guichet v2 | Réparation (1re / 3e) | Carnet | Verdict |
|---|---|---|---|---|---|---|---|
| v1.3 (Config du 2026-12-10 matin) | 25 s (puis 16, 15) | 1:10 | 2:10 | 2:44 | 6:15 / 7:57 | 13:12 | référence |
| 4e client à 38 s, sans compensation | 17 s | 0:56 | 1:53 | 2:39 | 5:59 / 7:41 | 12:56 | écartée : tout avance de 15 s |
| 4e client + 5 € sur le guichet (ou sur Welcome4) | 17 s | 0:56 | 1:53 | 2:39 | 6:09 / 7:51 | 13:05 | écartée : Léa avance de 17 s, l'attente de 17 s après Welcome3 reste |
| 4e client + 5 € avant Welcome3 (Welcome2 17 €) | 16 s | 1:10 | 2:10 | 2:44 | 6:13 / 7:55 | 13:10 | **point 2 réglé** (25 s -> 14 s) ; reste 16 s après Welcome3 |
| Client envoyé à l'achat de Welcome3 (8 s), guichet 25 € | 25 s | 1:10 | 1:57 | 2:44 | 6:13 / 7:55 | 13:10 | **point 1 réglé** ; reste 25 s avant Welcome3 |
| Les deux clients + Welcome2 17 € + Welcome3 et Welcome8 25 € (Léa gardée vers 2:10) | 19 s | 1:29 | 2:16 | 2:50 | 6:20 / 8:08 | 13:18 | écartée : Welcome3 recule, nouvelle attente de 19 s |
| 5 clients à l'ouverture (6, 14, 22, 38, 48-56 s), sans client de Welcome3, guichet 25 € | 13-17 s | 0:56 | 1:53 | 2:49 | 5:53 / 7:35 | 12:49 | écartée : dépend de la vitesse du joueur, tout avance |
| **v1.4 retenue** : 4e client 38 s + Welcome2 17 € + client de Welcome3 8 s + guichet 25 € | **14 s** | **1:10** | **1:57** | **2:44** | **6:13 / 7:55** | **13:10** | toutes les attentes ≤ 14 s |

Compensation du 4e client : 5 € sur **Welcome2** (12 -> 17 €, pastille Ads 2). La location à 13 € ou Welcome1 à 11 €
donnent la même chronologie ; la location est écartée parce que le départ (10 €) ne paierait plus la 1re plaque payante
(contrôle QA m4 de `Economy.spec`), Welcome1 parce que 11 € et 12 € se suivraient presque sans écart. La ligne Ads
devient 6, 17, 20, 20 € (toujours croissante ; l'égalité Ads 3 = Ads 4 reste la seule exception).

**Valeurs** :

| Valeur | v1.3 | v1.4 | Où | Qui |
|---|---|---|---|---|
| Welcome2 (plaque et `Upgrades.WelcomeSign` Ads `steps[2]`) | 12 € (1200) | **17 € (1700)** | `Config/EconomyProgression` | posé (game-economy-designer) |
| Apparence v2 du guichet (`LOOK_TARGETS` Counter) | 20 € (2000) | **25 € (2500)**, v3 toujours 250 € | `Config/EconomyProgression` | posé (game-economy-designer) |
| Clients de l'ouverture | `{ 6, 14, 22 }` | **`{ 6, 14, 22, 38 }`** | `WelcomeRules.OpeningSkiers` | **Lead** |
| Client envoyé à l'achat de Welcome3 | aucun | **1 client équipé, 8 s de marche** : `WelcomeRules.PadSkiers = table.freeze({ Welcome3 = table.freeze({ 8 }) })` | `WelcomeRules` + service des plaques | **Lead** |

Règle du client de Welcome3 (à coder) : à l'achat de la plaque `Welcome3` pendant l'accueil (phase « Réveil »), appeler
`VisitorRules.AddOpeningSkiers(state, WelcomeRules.PadSkiers.Welcome3)` une seule fois ; jamais au chargement d'une
sauvegarde ni après la fin de l'accueil ; hors du motif « 1 sur 2 sans matériel » (équipé, comme ceux de l'ouverture).
Le 4e client de l'ouverture suit les règles des 3 premiers (`OpeningFresh`, 60 s).

Prix en minutes de recette (5 € par client) : Welcome2 17 € ≈ 1,5 min à 0:42 (2,2 clients/min) ; guichet 25 € ≈ 1,1 min
à 2:44 (4,6 clients/min). Plaques payées par le joueur : 929,80 € -> 934,80 €.

**Effets mesurés** (v1.3 -> v1.4) : plus longue attente avant 3:00 25 s -> 14 s ; de Welcome3 à Léa 16, 15, 13, 13 s ->
11, 6, 14, 13 s ; Welcome3 1:10 (inchangé) ; **Léa 2:10 -> 1:57** (prix 30 € inchangé) ; 7 achats à 3:00 (inchangé) ;
guichet 2:44 (inchangé) ; réparation 6:15 / 6:53 / 7:57 -> 6:13 / 6:51 / 7:55 ; carnet 13:12 -> 13:10 (référence v4
13:39 : écart 29 s, la marge de ±30 s est presque pleine) ; aucun client perdu ; argent jamais entassé plus de 5 s.

**Pourquoi Léa avance de 13 s** : le client de Welcome3 paie 5 € avant Léa, et aucune plaque ne se trouve entre
Welcome3 et Léa pour les reprendre. Les reprendre avant Welcome3 recrée une attente avant Welcome3 ; monter Welcome3
recrée une attente de 19 s. Léa vers 1:57 au lieu de 2:30 (DEC-110) et 2:10 (v1.3) : **à confirmer par le Studio
Director** ; le prix de Léa (30 €) n'a pas bougé.

**Variantes de joueur** (exécutées) : plus rapide (plaque 3 s, marche 2 s) : plus longue attente 16 s (v1.3 : 25 s) ;
plus lent (5 s / 4 s) : 15 s (23 s) ; très lent (6 s / 5 s) : 13 s (19 s). Le 4e client arrive à heure fixe : un joueur
très rapide garde une attente de 16 s vers 0:36. 4e client à 36 s : 16 s ; à 40 s : 14 s ; à 42 s : 15 s ; 38 s est le
meilleur compromis. Client de Welcome3 à 6 s : 15 s ; à 10 s : 16 s.

**Application partielle** (à éviter, simulée) : Config seule sans le code du Lead : plus longue attente 25 s, puis 19 s
(Welcome3 1:29, Léa 2:29, carnet 13:35) ; 4e client seul : 16 s ; client de Welcome3 seul : 25 s. Les 4 valeurs vont
ensemble, dans le même lot.

**Contrôles** (`economy_onboarding_sim.py`, 27) : ajoutés : aucune attente > 15 s du 1er achat à 3:00 ; variantes de
joueur ≤ 16 s sans client perdu ; réparation et carnet à ±5 s de la v1.3 ; ligne « code ↔ simulation » pour
`OpeningSkiers` et `PadSkiers.Welcome3` (affichée « EN ATTENTE du Lead » tant que le code est celui de la v1.3, échec si
posé à moitié ou avec d'autres valeurs, contrôle normal une fois posé : 28 contrôles). **Resserré** : de Welcome3 à Léa,
l'exception de 16 s pour la 1re attente est supprimée (toutes ≤ 15 s). **Desserré, dit ici** : Léa « entre 2:00 et
2:30 » -> « entre 1:50 et 2:30 ». Mis à jour : total des plaques payées 934,80 € (aussi dans
`economy_progression_check.py`) ; `economy_player_profiles_sim.py` modélise aussi le client envoyé par un achat (sans
lui, sa grande réparation 3/3 s'écartait de 21 s de celle de ce simulateur).

**Tests Luau à mettre à jour par le Lead** (valeurs qu'ils fixent) :
- `tests/unit/Reequilibrage.spec.luau` l. 42 : `1200` -> `1700` (annexe A, WelcomeSign.Ads pastille 2) ;
- `tests/unit/Look.spec.luau` l. 100 : `Counter = 2_000` -> `2_500` ; commentaires l. 336-337 et message l. 348
  (« 20 € » -> « 25 € ») ; l'assertion (guichet après les décors à 10 €) reste vraie ;
- `tests/unit/Welcome.spec.luau` l. 185-186 (titre « 3 clients », `Equal(#WelcomeRules.OpeningSkiers, 3)` -> 4) et
  l. 198-199 (`Equal(added, 3)`, `Equal(#state.visitors, 3)` -> 4) ; ajouter un test pour `PadSkiers.Welcome3`
  (1 client équipé, 8 s, une seule fois, rien hors de l'accueil).

Rien n'est vérifié en jeu : le vrai rythme se juge sur PS5.
