# Contenu de la V1 : école, bar d'altitude, cabane, hôtel, hors ligne, « Jouer seul »

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, services, sauvegarde, Remotes), ui-ux (plaques, fiches, carte de retour, bouton « Jouer seul »), art-blender-artist (modèles par étape), narrative-designer (chapitres 2 à 7, cinématiques de palier), qa-engineer (critères, abus du hors ligne, téléportation) · Dernière mise à jour : 2026-12-09 · Statut : **v0.3** (rééquilibrage de l'école niv. 2 après « Léa ×2 », §5.5 et §9) ; **v0.2** — v0.1 **validée par le créateur (DEC-066)** ; ajout du **§3.10 Guide des Neiges, version simple** (DEC-066 point 5), PROPOSITION à valider (3 points en fin de §3.10)

Cadre : D1 (jouable seul, « Jouer seul » dès l'alpha), D2 (terrain fixe), D9 (chalets, avantages modestes, argent du jeu seulement), **D11** (l'argent vient des clients, aucun revenu « par seconde », boosts gratuits seulement, hors ligne plafonné), DEC-029 (choix de l'alpha), DEC-043 (rythme rapide et constant), DEC-047 (employés et cadeau du jour de la refonte), DEC-048 / DEC-051 (emplacements), DEC-056 / DEC-058 (paliers visuels, PNJ réalistes), DEC-059 (grand chalet ≈ 6 h), **DEC-060** (grands bâtiments en 2 ou 3 étapes, une plaque par étape ; « le côté satisfaisant du jeu est l'objectif principal »), DEC-062 / DEC-063 (village ≈ 2 h 56), **DEC-064** (améliorations rallongées, tout fini vers 6 h).
Base reprise : `docs/design/PHASE4_ALPHA_SPEC.md` (validée DEC-029). Ce document **remet à jour ses chiffres** sur la courbe actuelle ; ce qu'il ne change pas reste valable (règles de sécurité, cabane visitable, « Jouer seul » §C1).
Simulation : `py -I -X utf8 tools/validation/economy_v1_content_sim.py` — **exécutée localement le 2026-12-08 : v0.1 « TOUS LES CONTRÔLES PASSENT (19/19) » ; v0.2 (avec le Guide) « (24/24) », les 19 contrôles d'avant ont la même sortie**. `economy_upgrades_sim.py` passe toujours (25/25, non modifié).

---

## 1. Résumé en 10 lignes
1. **Le vrai trou n'est plus à 3 h.** Avec DEC-064 appliquée, la station porte déjà **88 %** de la courbe à 3 h (et non ~50 %, chiffre d'avant DEC-064). Les creux sont **de 1 h à 2 h 30 (76 à 85 %)** et **après 6 h (85 % à 7 h, 62 % à 10 h)**.
2. Cause principale : **les remontées saturent** (à 3 h : 121 arrivées/min pour 96 places). La V1 doit d'abord ajouter de la **capacité**, pas seulement de nouvelles dépenses.
3. **École de ski (3 plaques, 7 500 €)** : ses élèves skient sur **leur propre terrain avec un tapis**, donc libèrent le téléski. C'est la pièce maîtresse : sans le tapis, 3 h retombe à 80 %.
4. **Bar d'altitude (2 plaques, 3 000 €)**, **cabane (2 plaques, 5 000 €, aucun revenu, D9)**, **hôtel (3 plaques, 15 500 €, nuits payées à l'aube)**.
5. **Agrandissements** (école niv. 2 : 24 000 € ; hôtel niv. 2 : 56 000 €) vers 5 h 40 – 7 h 30 : ils portent la courbe **après 6 h** (8 h : 76 % → 95 %).
6. **Résultat simulé** (joueur central) : courbe portée à **1,01 à 3 h**, 1,11 à 6 h, 0,95 à 8 h, jamais au-dessus de 1,15. 1 h : 0,85 → 0,83 (chantier de l'école en cours).
7. **Rythme** : jamais plus de 4 min sans achat jusqu'à 6 h 25 ; une plaque V1 toutes les 6 à 31 min ; contenu V1 fini à **7 h 30** (prudent 10 h 12, rapide 5 h 51).
8. **Rien ne change avant 51 min** ; village (2 h 56) et grand chalet (6 h 08) inchangés ; les améliorations finissent à **6 h 25** au lieu de 6 h 13.
9. **Hors ligne** : DEC-029 reprise **sans écart** (15 % + 5 % par poste, max 25 %, 2 h, 5 min mini ; 2 h 30 avec le chalet) ; seul le **garde-fou de référence** (2 000 €/min) doit monter à 15 000 €/min.
10. **« Jouer seul »** : aucun chiffre d'économie ; tout est déjà déclaré côté réseau (Remotes « fermées ») ; le test demande la place publiée (action du créateur).
11. **v0.2 — Guide des Neiges simple (§3.10)** : visite toutes les 25 min ± 5, note sur 100 lue dans les notes déjà calculées, 1 à 5 flocons (+1 au plus par visite), primes 1 500 à 4 500 €, hôtel à 3 flocons **sans changer sa date** (2 h 42), aucun octet de sauvegarde en plus ; lot **V1-G** avant l'hôtel.

---

## 2. État actuel : ce qui existe en code, ce qui manque
Relevé en lisant `src/` (sans rien modifier) le 2026-12-08.

| Élément | Déjà en code | Manque pour la V1 |
|---|---|---|
| 2e piste | **En jeu** : `Config/Features.AlphaDomain = true`, déblocage `Welcome100Skiers`, attractivité +0,30 (`DomainRules`). Dans la courbe v4 : tracée vers 18:27 (≈ 80 €) | Rien (contenu existant) |
| 3e piste | **Codée** : débloquée quand le télésiège est posé (`DomainRules`), attractivité +0,15, forfait domaine 8 € avec 2 remontées | Un objectif qui la propose (aujourd'hui, rien ne la montre) ; vérifier en Play qu'elle part bien de la gare amont du télésiège de Steve |
| Télésiège | **En jeu** (télésiège de Steve, 3 sections, 30 pastilles « sièges ») | Rien |
| École, bar d'altitude, hôtel | Valeurs **anciennes** dans `Config/EconomyAlpha` (école 500 €, bar 500 €, hôtel 1 400 €, calculées sur ≈ 390 €/min à 3 h) ; emplacements `School_A/B`, `AltBar_A/B/C`, `Hotel_A/B` dans `Config/ValleyTemplate` ; genres **refusés** par le serveur (absents de `Types/Station`) | Service, plaques par étape, élèves et tapis, nuits à l'aube, modèles (aucun dans `assets/models`), valeurs de ce document |
| Cabane dans les arbres | Remotes `ChaletBuy`, `ChaletPlace`, `ChaletRemove`, `DecorStore`, `DecorRestore` **déclarées mais fermées** (`AlphaGateService` répond « Unavailable ») ; choix d'apparition « Chalet » refusé ; emplacements `Treehouse_A/B/C` ; prix ancien 2 400 € | Service, plaques, modèle, avantages |
| Jour et nuit | **Codé** (`DayCycleService`, jour de 20 min : 15 jour + 5 nuit) | Rien pour l'hôtel ; à noter : le serveur n'applique pas encore le « 60 % d'arrivées la nuit » (contradiction n° 4) |
| Gains hors ligne | Valeurs dans `EconomyAlpha.Offline` ; `lastLogoutAt` sauvegardé ; plafond +30 min du chalet prêt (`SummitService.OfflineMaxSeconds`) ; garde-fou `Limits.MaxOfflineRefCents` = 2 000 €/min ; **coupés** par `assert(Economy.OfflineIncome.Rate == 0)` (DEC-013) | Service de versement, revenu de référence sauvegardé, carte de retour, relèvement du garde-fou |
| « Jouer seul » | Remotes `SoloPlay` et `PublicJoin` déclarées (1 par minute) mais fermées ; libération du verrou entre serveurs **codée** (`SessionRelease`, MessagingService) | Service de téléportation (serveur réservé), bouton, test sur la place publiée |
| Plaques par étape | **Codées** pour le Réveil (`PadService`), le village (`VillageService`) et le grand chalet (`SummitService`), échafaudages `Scaffold_*` | Réutiliser le même moteur |

---

## 3. Fiches

Règles communes à toutes les plaques V1 :
- **Une plaque par étape**, posée au sol sur l'emplacement choisi (DEC-060). Entre deux étapes, le chantier reste visible (échafaudages, tas de matériaux, comme le village et le chalet). La plaque de l'étape suivante apparaît sur place.
- Chaque achat : sortie de neige, son, vibration, effet visible dans les 10 s, XP comme une plaque du village.
- **Choix d'emplacement** à la 1re plaque (2 ou 3 emplacements, DEC-048) ; un emplacement ne rapporte jamais plus qu'un autre.
- **Pas de démolition ni de remboursement** pour les bâtiments par étapes (comme le village et le chalet) ; « Déplacer » gratuit vers l'autre emplacement, comme `VillageMove`.
- Débit serveur seulement, prix lu dans la Config, « état avant argent », refus si le personnage n'est pas près de la plaque (comme `SummitBuy`).
- **Effet** : rien avant la dernière étape (règle par défaut de DEC-060), **sauf l'école** (point à trancher n° 1).
- Déblocage par **le n-ième client accueilli** (`stats.skiersWelcomed`, déjà sauvegardé, comme le village) : lisible (« Ta station a accueilli 1 500 clients ») et jamais perdu. Heures ci-dessous : joueur central.

### 3.1 3e piste (objectif guidé)
- **Déblocage** : télésiège de Steve réparé (≈ 26 min ; règle codée : télésiège posé).
- **Prix** : inchangé, 40 € + 0,10 €/m (≈ 60 à 80 €).
- **Emplacement** : départ calé sur la gare amont du télésiège, 3 tracés proposés (CONSTRUCTION_ENCADREE §4).
- **Effet** : +0,15 d'attractivité (codé) ≈ **+8 % d'arrivées**.
- **Nouveau** : objectif « Trace une 3e piste depuis le télésiège », prime **800 €** (1,7 min de recettes à 30 min), proposé vers 30 min.
- **Critères**
  - [ ] Après la section 3 du télésiège, l'objectif s'affiche ; le menu Pistes propose 3 tracés qui partent de la gare amont.
  - [ ] Tracer la 3e piste verse 800,00 € une seule fois ; retracer ou démolir puis reposer ne repaie rien.
  - [ ] Attribut `Attractiveness` : +0,15 de plus qu'avant le tracé.

### 3.2 École de ski (3 étapes)
- **Déblocage** : **1 500e client** (≈ 51:37). 1re plaque achetée vers 1 h 00, école ouverte vers **1 h 29**.
- **Emplacements** : `School_A` ou `School_B` (front de neige). **Le terrain des débutants et son tapis** (≈ 40 × 60 m, tapis de 50 m) sont une zone fixe à côté de chaque emplacement : à placer dans le gabarit (D2, contradiction n° 8).

| Étape | Plaque | Prix | Ce qu'on voit | Effet (proposé) |
|---|---|---|---|---|
| 1 | Terrain des débutants et tapis | **1 500 €** | Le terrain se dame d'un coup, le tapis s'allume et se met à tourner, 2 débutants montent dessus | Tapis : **8 élèves/min** au plus (10 % des arrivées), qui ne prennent plus le téléski |
| 2 | Chalet de l'école | **2 500 €** | Le chalet sort de la neige, casiers à skis, drapeaux | **14 élèves/min** (15 %) |
| 3 | Enseigne, moniteurs, 1er cours | **3 500 €** | Enseigne « École de ski », 2 moniteurs en rouge, une file d'enfants qui suit le moniteur ; cinématique de palier 8 s | **18 élèves/min** (20 %) ; chaque élève paie un **cours à 6,50 €** en plus de ses dépenses habituelles ; prime « Ouvre ton école de ski » **2 500 €** |

- **Règle des élèves** : élèves = min(capacité du tapis, part × arrivées). Ils passent au guichet comme tout le monde (forfait, location, buvette), puis skient sur le terrain des débutants : ils **ne prennent ni le téléski ni le télésiège**. C'est la réponse lisible au problème « file au téléski ».
- **Rentabilité** : 7 500 € pour +257 €/min à l'ouverture → **29 min**.
- **Affichage** : au plus 4 élèves et 1 moniteur visibles (pris dans le budget de 15 PNJ mobiles, D3) ; le reste est simulé.
- **Critères**
  - [ ] Avant le 1 500e client, la plaque est grise avec « 1 500 clients » ; requête forgée refusée sans débit.
  - [ ] Étape 1 : sur 5 min chronométrées avec une file au téléski, au plus 8 élèves/min passent par le tapis et la file du téléski raccourcit (relevé serveur avant / après).
  - [ ] Étape 3 : chaque élève crédite exactement 6,50 € de cours (journal `Customer`) ; jamais plus de 18 élèves/min.
  - [ ] La prime de 2 500 € est versée une fois ; déplacer l'école ne la repaie pas.
  - [ ] Les élèves comptent dans les clients accueillis et dans le revenu de référence hors ligne.

### 3.3 Bar d'altitude (2 étapes)
- **Déblocage** : **4 000e client** (≈ 1 h 34) et télésiège de Steve réparé. Ouvert vers **1 h 40**.
- **Emplacements** : `AltBar_A`, `AltBar_B` ou `AltBar_C`, à 40-70 m de la gare amont du télésiège (terrasse à modeler).
- Nom : on garde « bar d'altitude » (le « restaurant d'altitude » de DEC-060 est lu comme le même bâtiment, contradiction n° 5).

| Étape | Plaque | Prix | Ce qu'on voit | Effet |
|---|---|---|---|---|
| 1 | Terrasse et comptoir | **1 200 €** | Terrasse en bois, comptoir, parasols repliés | Rien |
| 2 | Chalet, poêle, ouverture | **1 800 €** | Chalet, fumée du poêle, braseros ; 2 skieurs s'arrêtent avec un bol | **25 % des skieurs du télésiège** achètent un vin chaud ou une soupe à **4,50 €** ; prime « Ouvre le bar d'altitude » **1 400 €** |

- **Rentabilité** : 3 000 € pour +28 €/min → **109 min**. Le bar est surtout un **lieu** (la pause au sommet du télésiège) ; il rapporte peu, et c'est voulu : plus fort, la station dépasserait la courbe vers 4 h.
- **Critères**
  - [ ] Seuls les visiteurs qui ont pris le télésiège peuvent acheter au bar ; sur 100 passages simulés, 25 ± 4 achats à 4,50 €.
  - [ ] Avant l'étape 2 : aucun achat.

### 3.4 Cabane dans les arbres (D9, 2 étapes)
- **Déblocage** : l'école ouverte (≈ 1 h 29) ; achetée vers **1 h 47 et 1 h 57**. La condition « 1 étoile » de DEC-029 ne sert plus (atteinte vers 10 min) : remplacée (écart signalé, point n° 5).
- **Emplacements** : `Treehouse_A`, `B` ou `C` (crêtes, dans la forêt).

| Étape | Plaque | Prix | Ce qu'on voit |
|---|---|---|---|
| 1 | Plateforme et échelle | **2 000 €** | Plateforme accrochée aux sapins, échelle de corde |
| 2 | Cabane, toit et lanterne | **3 000 €** | Cabane, toit enneigé, lanterne allumée ; cinématique de palier 8 s |

- **Avantages (modestes, aucun argent, D9)** :
  1. **Point d'apparition « Cabane »** (le choix « Chalet » de `SpawnChoose` existe déjà, aujourd'hui refusé).
  2. **Coffre de rangement** : ranger une décoration posée au lieu de la démolir (prix payé gardé, repose gratuite ; 20 au plus, `Limits.MaxStoredDecor` existe ; Remotes `DecorStore` / `DecorRestore` déjà déclarées).
  3. **Le chocolat de Steve** : un **boost Vitesse ×2 de 5 min offert une fois par jour réel** en entrant dans la cabane (boost gratuit, D11, DEC-061 ; aucun boost d'argent).
- Le « carnet du gardien » de DEC-029 (indique les découvertes cachées) attend les découvertes, hors V1. Décoration de l'intérieur (30 objets) : **après la V1**.
- **Pas de prime** (comme le grand chalet : une prime la rendrait moins chère qu'affiché), pas de démolition, visitable par les autres joueurs (seul le propriétaire modifie).
- **Critères**
  - [ ] Avant l'ouverture de l'école : plaque grise « Ouvre ton école de ski ».
  - [ ] Après l'étape 2 : le choix d'apparition « Cabane » marche après reconnexion.
  - [ ] Ranger puis reposer une décoration ne crée ni ne détruit d'argent ; la 21e est refusée.
  - [ ] Le boost du chocolat ne se donne qu'une fois par jour UTC ; aucun effet sur l'argent.
  - [ ] Un autre joueur entre dans la cabane mais ne peut rien ranger ni reposer (requête forgée refusée).

### 3.5 Hôtel (3 étapes)
- **Déblocage** : **6 000e client** (≈ 2 h 01) **et 3 flocons du Guide des Neiges** (v0.2, §3.10 : atteints vers 1 h 19, la date ne bouge pas). Ouvert vers **2 h 42**. Distinct de l'auberge du village (DEC-062). Occupation de 0,85 à 3 flocons et plus (0,80 à 2, 0,75 à 1, §3.10).
- **Emplacements** : `Hotel_A` (près de la gare historique) ou `Hotel_B`.

| Étape | Plaque | Prix | Ce qu'on voit | Effet |
|---|---|---|---|---|
| 1 | Fondations et rez | **3 500 €** | Rez en pierre, échafaudage, grue | Rien |
| 2 | Étages et balcons | **5 000 €** | Deux étages en bois, balcons | Rien |
| 3 | Toit, enseigne, 1re nuit | **7 000 €** | Toit enneigé, enseigne « Hôtel », fenêtres allumées le soir, valises devant la porte ; cinématique « Premier hôtel » 8 s | **24 chambres à 135 €**, occupées à **85 %** : **2 754 € payés à chaque aube** (toutes les 20 min) ; ses clients skient aussi : **+4 % d'arrivées** ; prime « Ouvre ton hôtel » **6 000 €** |

- **Le moment satisfaisant** : à chaque aube, les clients de l'hôtel règlent leur nuit en une fois (« Hôtel : +2 754 € », son de caisse, pièces). Ce sont des clients (D11) : **rien si la station est fermée**, rien hors ligne (le hors ligne a sa propre règle).
- **Rentabilité** : 15 500 € pour +138 €/min → **113 min** (service haut de gamme, rentabilité longue mais chantier court et nuits visibles).
- **Critères**
  - [ ] À chaque aube, crédit exact = 24 × 0,85 × 135,00 € = 2 754,00 € (arrondi au centime), journal `Customer` ; station fermée : 0 €.
  - [ ] Une seule paie par aube et par station, même après un changement de serveur pendant la nuit.
  - [ ] Avant l'étape 3 : aucune paie.

### 3.6 Agrandissements de fin de V1 (2 + 2 étapes)

| Bloc | Déblocage | Étape 1 | Étape 2 | Effet à la fin |
|---|---|---|---|---|
| **École niv. 2** | 30 000e client (≈ 5 h 29) et hôtel ouvert | « 2e tapis et jardin des neiges » **10 000 €** : **20 élèves/min** (22 %), cours 10 € | « Club des moniteurs » **14 000 €** | **22 élèves/min** (25 %), cours **12,50 €** (v0.3 ; v0.2 : 27 puis 36 élèves, 12 €) |
| **Hôtel niv. 2** | 40 000e client (≈ 6 h 34) et école niv. 2 finie | « Aile des suites » **24 000 €** : rien | « Spa et salon panoramique » **32 000 €** | **+20 suites à 450 €** (85 %) : +7 650 € par aube ; +3 % d'arrivées |

- Moments (central) : école niv. 2 à 5 h 42 et 5 h 58 ; hôtel niv. 2 à 6 h 59 et 7 h 30. Rentabilité : 92 min et 147 min (v0.3 : 99 min et 146 min, §5.5) (contenu de fin : les améliorations sont finies à 6 h 25, il n'y a plus d'autre achat qui rapporte).
- L'étape 1 de l'école niv. 2 sert tout de suite (même règle que l'école, point n° 1).
- **Critères** : comme 3.2 et 3.5 avec ces valeurs ; l'hôtel niv. 2 paie 2 754 € + 7 650 € = 10 404 € par aube.
  - [ ] (v0.3) École niv. 2, étape 1 : jamais plus de 20 élèves/min, cours de 10,00 € exactement ; étape 2 : jamais plus de 22 élèves/min, chaque élève crédite exactement 12,50 € (journal `Customer`).

### 3.7 Gains hors ligne (D11, DEC-029 point 5 : **repris sans écart**)
- **Gain** = revenu de référence × taux × min(absence, plafond). Taux : **15 % + 5 % par poste d'employé embauché, au plus 25 %**. Plafond : **2 h** (**2 h 30** avec le grand chalet achevé, GRAND_CHALET §5). Rien sous **5 min** d'absence.
- **Lecture de « rôle d'employé »** depuis la refonte (DEC-047) : un poste embauché (Guichet, Location, Buvette). Conséquence à connaître : Léa est embauchée pendant le Réveil, donc tout joueur est à **20 %**, puis **25 % dès sa 2e embauche** (vers 20 à 40 min). Ce n'est pas un écart de valeur, seulement l'effet de la refonte.
- **Revenu de référence** : moyenne des recettes **clients** des 10 dernières minutes de station ouverte de la session précédente (attribut `IncomePerMinute`), **sans les primes et sans l'effet d'un boost ×2 actif** (sinon partir pendant un boost doublerait le hors ligne). Sauvegardé par le serveur (`offlineRefCents`).
- **Garde-fou** : `Limits.MaxOfflineRefCents` vaut 2 000 €/min (calculé sur l'ancienne courbe) ; la courbe le dépasse dès **2 h 33** : il deviendrait un vrai plafond. Proposé : **15 000 €/min** (jamais atteint avant ≈ 24 h de jeu). Il borne aussi la suite VIP du chalet.
- **Ordres de grandeur simulés** (2 h d'absence) : **18 min** de jeu actif à 15 %, **30 min** à 25 %, **37,5 min** avec le chalet. Exemple à 3 h de jeu (2 323 €/min) : 41 808 € à 15 %, 69 681 € à 25 %.
- Versé **une fois** au chargement, avec une carte « Pendant ton absence, tes skieurs ont rapporté X € » (son de caisse). Une téléportation « Jouer seul » n'est **pas** une absence.
- **Critères** (reprennent PHASE4 B1)
  - [ ] Absence de 4 min : 0 €. Absence de 1 h, référence 100 €/min, 1 poste : 1 200,00 € exactement (20 %). 3 h ou 30 jours d'absence : plafond de 2 h (2 h 30 avec le chalet).
  - [ ] Date de départ dans le futur : 0 €, aucune erreur. Reconnexion immédiate : pas de second versement.
  - [ ] Partir pendant un boost ×2 : la référence est celle sans boost.
  - [ ] L'`assert` « Rate == 0 » de `Config/Economy` est retiré seulement dans ce lot (DEC-013 levée à l'alpha).

### 3.8 « Jouer seul » (D1)
- Règles de PHASE4 §C1 **inchangées** : bouton dans le menu (et dans Paramètres), confirmation en une ligne, sauvegarde, libération du verrou (`SessionRelease`, codé), téléportation vers un serveur réservé à ce joueur ; bouton « Rejoindre un serveur public » ; 1 demande par minute (déjà dans `Types/Network`).
- **Économie** : aucune. Même sauvegarde, mêmes prix ; pas de gain hors ligne, pas de cadeau du jour en double, les boosts en cours gardent leur temps restant.
- **Critères** : ceux de PHASE4 §C1, plus : un boost actif garde son temps restant après la téléportation ; un chantier V1 en cours (étape 2 sur 3) est identique de l'autre côté.
- **Action du créateur** : la téléportation ne marche pas dans Studio ; le test se fait sur la place de test **publiée** (DEC-013, DEC-017).

### 3.9 Sauvegarde
- Un entier `v1` : bits 0 à 13 = plaques ; 14 = école sur B ; 15 = hôtel sur B ; 16-17 = emplacement du bar ; 18-19 = emplacement de la cabane ; 20 = apparition à la cabane (si `SpawnChoose` ne le garde pas déjà). Plus `offlineRefCents` (entier). Coffre de la cabane : déjà prévu au schéma (`SchemaMaxStoredDecor`).
- Pire cas simulé : **19 926 + 39 = 19 965 octets**, sous le budget de 24 576 (DEC-065). Aucune migration destructive : champ absent = 0.

### 3.10 Guide des Neiges, version simple (DEC-066 point 5 ; v0.2, à valider)
Reprend PHASE4_ALPHA_SPEC §A5 en plus simple ; cadre narratif : `docs/narrative/CHAPITRE_04_GUIDE_DES_NEIGES.md`. **Piliers** : gestion (D4), exploration légère. **But** : un jugement extérieur sur toute la station, une échelle de 1 à 5 flocons qui prend le relais des 3 étoiles (atteintes vers 10 à 25 min), et une raison de soigner neige, files, accueil, restauration et décor.

**Visites (rythme)**
- Un inspecteur incognito visite la station. Tous les délais comptent en **secondes de station ouverte** (fermer la station met le compte et la visite en pause ; rien hors ligne).
- **1re visite** : 18 min de station ouverte après le **100e client** (≈ 30:30, après la section 3 du télésiège à ≈ 26 min, avant le village à ≈ 40 min). Note à ≈ **33:30**.
- Une visite dure **3 min** : un des 15 PNJ visibles prend l'allure de l'inspecteur (carnet rouge), une ligne discrète du HUD dit « Le Guide des Neiges est dans ta station ». La note tombe **à la fin**, calculée sur l'état du serveur à cet instant.
- **Visite suivante** : 25 min ± 5 (tirage serveur) après la fin de la précédente (A5 inchangé).
- **Rattrapage (tranché, demande du narrateur, §8 du chapitre 4)** : tant que (a) la mission 4.2 « Deux flocons » est ouverte et la note < 2, **ou** (b) le 6 000e client est atteint et le meilleur niveau < 3 (l'hôtel n'attend plus que le Guide), la prochaine visite arrive **dans 5 à 10 min** (tirage serveur). Ne fait qu'**avancer** une visite, jamais la retarder ; ne change ni la note ni aucune somme. Mission 4.2 : 2e note 8 à 13 min après son ouverture (dans les 5 à 15 min de D13).
- Une visite interrompue (départ du joueur) recommence entièrement à la prochaine session ; aucune note partielle.

**Note sur 100 : 5 critères sur 20, lus dans des grandeurs déjà calculées par le serveur** (arrondi au plus proche, demi vers le haut)

| Critère | Calcul | Grandeur existante |
|---|---|---|
| Pistes | 12 × qualité de la neige / 100 + **4 par piste valide au-delà de la 1re** (au plus +8) | attribut `SnowQuality` ; pistes valides de `DomainRules` |
| Remontées | 20 × critère Attente / 100 | 1er nombre de `ServiceDetail` (attente moyenne des 20 derniers clients) |
| Accueil | 10 × critère Accueil / 100 + **école** : 3, 7 ou 10 selon les étapes achetées (1, 2 ou 3) | 2e nombre de `ServiceDetail` (100 avec location) ; plaques `School1..3` de `v1` |
| Restauration | 14 × critère Restauration / 100 + **6 si le bar d'altitude est ouvert** | 3e nombre de `ServiceDetail` (0 / 70 / 100) ; plaque `AltBar2` de `v1` |
| Beauté | 20 × beauté de la station / 100 | attribut `StationBeauty` (village compris) |

- **Flocons calculés** : < 40 : 1 ; 40-59 : 2 ; 60-74 : 3 ; 75-89 : 4 ; ≥ 90 : 5.
- **La note bouge d'au plus 1 flocon par visite** (vers le haut comme vers le bas) : la 1re visite donne toujours **1 flocon** (la « réputation de départ » du chapitre 4), puis 2, 3… C'est ce qui étale l'échelle sur ≈ 2 h au lieu de la donner d'un coup, et rend une baisse douce.
- Sans école ni bar, le plafond est 84 (4 flocons) : **5 flocons demandent le contenu V1** (école + bar d'altitude) et une station soignée.
- Exemples (pour les tests) : neige 80, 2 pistes, attente 100, location, buvette 70, beauté 50, rien d'autre → 14 + 20 + 10 + 10 + 10 = **64** (3 flocons calculés). Jamais damée (neige 0), beauté 30 → 4 + 20 + 10 + 10 + 6 = **50** (2) ; la même avec 3 pistes et l'école ouverte → **64** (3). Tout au maximum (neige 100, 3 pistes, école, buvette 100, bar, beauté 90) → **98** (5).

**Argent et effets (D11 : primes ponctuelles, aucun revenu continu, rien en Robux)**

| Effet | Valeur | Remarque |
|---|---|---|
| Prime, **une fois par niveau atteint pour la 1re fois** | 2 flocons **1 500 €** ; 3 : **2 000 €** ; 4 : **3 000 €** ; 5 : **4 500 €** (1 : 0) | 1,3 à 2,5 min de recettes au moment atteint (simulé). Redescendre puis remonter ne repaie rien. C'est la prime de la mission 4.2 et des objectifs `GuideFlakes2` / `GuideFlakes3` (eux à 0 €) : jamais deux primes |
| Attractivité | **+0,05 par flocon au-delà de 2** (note en cours : 3 → +0,05 ; 5 → +0,15) | Ajoutée à `Attractiveness` comme la 3e piste ; dure jusqu'à la note suivante. Remplace le multiplicateur de 60 min de A5 (plus de minuterie ni de plafond de cumul) |
| Hôtel : déblocage | **6 000e client ET 3 flocons** (meilleur niveau atteint) | Simulé : 3 flocons à ≈ 1 h 19 (central), ≈ 1 h 57 (joueur qui ne dame jamais) : la date de l'hôtel ne bouge pas (2 h 42) |
| Hôtel : occupation | **0,85 à 3 flocons et plus** ; 0,80 à 2 ; 0,75 à 1 (note de l'aube) | Par aube : 2 754 € ; 2 592 € ; 2 430 €. Pas de bonus au-dessus de 0,85 : essai à 0,95 (et à 0,90) → la station dépasse 1,15 × la courbe à 4 h 14 (contrôle G4). Même règle pour les suites de l'hôtel niv. 2 |

- Aucun coffre en V1 (B4 hors V1) ; le coffre par niveau de A5 viendra avec les coffres.
- **Mise en scène** : palier D12 « Nouvelle note du Guide des Neiges » (8 s) **seulement quand le meilleur niveau monte** ; sinon une carte de 4 s « Le Guide des Neiges : 3 flocons » avec les 5 critères (le plus bas mis en avant : il nourrit le conseil de Marcel du chapitre 4). Plaque à l'entrée de la station avec ses flocons allumés. Le chapitre 4 s'ouvre à la 1re note (règle du narrateur).

**Données**
- **Sauvegarde : aucun octet de plus.** Le champ `guide` existe déjà au schéma v8 (`flakes`, `best`, `nextVisitIn`) et figure dans le pire cas mesuré (SaveV8.spec, 19 926 octets). `boostLeft` et `boostPct` restent à 0 (plus de minuterie). Le détail des critères n'est pas sauvegardé (mémoire de session).
- **Config** (valeurs à reporter par le Lead **avec** `tests/unit/AlphaSocle.spec`, qui fige les anciennes) : `Guide.FirstVisitAfterSeconds` 600 → 1 080 (après le 100e client) ; `VisitSeconds` 300 → 180 ; `FlakeThresholds` {30, 50, 70, 85} → {40, 60, 75, 90} ; `Rewards` {0, 10 000, 25 000, 50 000, 90 000} → {0, 150 000, 200 000, 300 000, 450 000} ; `BoostPerFlakeAbove2` 0,10 → 0,05 (lu comme attractivité) ; `BoostOpenSeconds` sans usage. **Champs nouveaux (structure : Lead)** : rattrapage 300 à 600 s, pas maximal 1 flocon par visite, poids des critères (12 / 4 par piste, au plus 2 / 20 / 10 + école 3-7-10 / 14 + bar 6 / 20), occupation de l'hôtel par flocon (0,05, bornes 0,75 et 0,85). `V1.Hotel.Needs = "GuideFlakes3"` : **déjà reporté** (nouvelle valeur de condition à gérer).
- Aucune Remote : rien ne déclenche une visite ni ne fixe une note depuis le client (Studio : `DebugStep` seulement).

**Critères d'acceptation**
- [ ] Même état → même note : les 3 exemples ci-dessus donnent 64, 50 et 98 (fonction pure, test unitaire) ; 39 → 1, 40 → 2, 59 → 2, 60 → 3, 74 → 3, 75 → 4, 89 → 4, 90 → 5.
- [ ] 1re visite : commence après 1 080 s de station ouverte suivant le 100e client ; la note vaut 1 flocon quel que soit le score.
- [ ] Une note calculée à 5 alors que la note est 2 donne 3 ; calculée à 1 alors qu'elle est 4 donne 3.
- [ ] Passer de 1 à 2 verse 1 500,00 € une fois, comptés comme une prime (raison de crédit à choisir par le Lead, jamais `Customer` : hors revenu de référence du hors ligne) ; 3 → 2 → 3 ne verse rien de plus. Total des 4 primes : 11 000 €.
- [ ] Station fermée 10 min pendant le compte : la visite arrive 10 min plus tard ; fermée pendant une visite : la visite reprend à la réouverture.
- [ ] Mission 4.2 ouverte, note 1, prochaine visite dans 20 min → ramenée entre 5 et 10 min ; prochaine visite dans 3 min → inchangée. Même chose quand le 6 000e client est atteint avec un meilleur niveau < 3.
- [ ] Plaque 1 de l'hôtel : grise avec « 3 flocons du Guide » si le meilleur niveau < 3, même après le 6 000e client ; requête forgée refusée sans débit.
- [ ] `Attractiveness` monte de 0,05 × (flocons − 2) à une note de 3 à 5, et redescend si la note baisse.
- [ ] Hôtel ouvert, aube avec 2 flocons : 24 × 0,80 × 135,00 € = 2 592,00 € ; avec 4 flocons : 2 754,00 €.
- [ ] Après reconnexion : `Flakes`, `BestFlakes` et le temps avant la visite suivante sont conservés ; aucune Remote n'accepte de note ou de visite.

**Place dans l'ordre des lots** : nouveau lot **V1-G**, après V1-2 (école) et **avant V1-4** (hôtel), qui en dépend (déblocage, occupation). Lead (service `GuideService`, règles pures, Config et tests), ui-ux (ligne du HUD, carte des 5 critères, palier) ; Art : inspecteur et plaque à flocons (une version provisoire suffit pour tester). Les textes du chapitre 4 sont déjà écrits.

**Points à valider par Mathis (recommandation : oui aux trois)** : 1. la note bouge d'au plus 1 flocon par visite (1re visite = 1 flocon) ; 2. l'hôtel attend 3 flocons en plus du 6 000e client (rattrapage prévu) ; 3. au-delà de 3 flocons, l'hôtel ne gagne rien de plus (l'effet passe par l'attractivité et les primes).

---

## 4. Ordre de développement (petits lots, 2 agents au plus)

| Lot | Contenu | Agents | Dépend de |
|---|---|---|---|
| **V1-0** (en parallèle dès la validation) | Modèles par étape : école (3) + tapis + terrain, bar (2), cabane (2), hôtel (3) ; puis école niv. 2 et hôtel niv. 2. Proposition de la zone du terrain des débutants (avec le Lead). | Art | Validation de ce document |
| **V1-1** | **Gains hors ligne** (service, référence, carte de retour, garde-fou à 15 000 €/min, retrait de l'`assert`) ; reprise de mes valeurs dans `Config/EconomyAlpha` ; champ `v1` du profil | Lead, puis ui-ux (carte), QA (abus : horloge, sauts de serveur) | Rien (indépendant du reste) |
| **V1-2** | **École** : plaques sur le moteur du village, élèves et tapis, cours ; **objectif 3e piste** ; primes | Lead + ui-ux (fiche de plaque, objectif) | V1-1 (champ `v1`), modèles école |
| **V1-3** | **Bar d'altitude** et **cabane** (apparition, rangement, chocolat de Steve) | Lead + ui-ux | V1-2 (moteur de plaques V1), modèles |
| **V1-G** (v0.2) | **Guide des Neiges simple** (§3.10) : visites, note, primes, attractivité, plaque à flocons ; Config et `AlphaSocle.spec` mis à jour ensemble | Lead + ui-ux (HUD, carte, palier) ; Art (inspecteur, plaque) | V1-1 ; avant V1-4 |
| **V1-4** | **Hôtel** : nuits à l'aube, arrivées, cinématique « Premier hôtel », condition 3 flocons, occupation selon la note | Lead + ui-ux ; narrative (texte 8 s) | V1-2, **V1-G** ; `DayCycleService` (codé) |
| **V1-5** | **« Jouer seul »** et retour public | Lead, QA (sécurité, téléportation) ; **créateur** (publication) | V1-1 (référence hors ligne : la téléportation ne compte pas comme absence) |
| **V1-6** | Agrandissements école niv. 2 et hôtel niv. 2 | Lead + ui-ux | V1-2, V1-4 |
| **V1-7** | Mesures en jeu contre la simulation (3 repères : école 1 h 29, hôtel 2 h 42, hors ligne 2 h), test PS5 | game-economy-designer, QA | V1-2 à V1-6 |

Chemin le plus court vers un test utile du créateur : **V1-1 → V1-2 → V1-G → V1-4** (hors ligne, école, hôtel) ; V1-3, V1-5 et V1-6 enrichissent. En parallèle : **narrative-designer** recale les chapitres 2 à 7 (cabane ≈ 1 h 57 au lieu du chapitre 5 à ≈ 8 h ; hôtel ≈ 2 h 42 au lieu du chapitre 6).

---

## 5. Simulation (exécutée localement le 2026-12-08)

Commande : `py -I -X utf8 tools/validation/economy_v1_content_sim.py` (variante `--ecole-fin` : l'école ne sert qu'à sa dernière étape). Même méthode que `economy_upgrades_sim.py` : recettes sur la courbe validée (393 € × (t/25)^0,9 par minute), porte-monnaie séparés (apparence 10 %, chalet 30 %, village 30 %, **V1 20 % seulement quand une plaque V1 est ouverte**), le reste aux améliorations (la moins chère d'abord). « Recette possible » = clients servis × dépense, calée à 25 min ; elle dit si le contenu **porte** la courbe.

### 5.1 Avant / après (joueur central)

| Moment | Courbe | Avant DEC-064 | **Avant V1** (Config actuelle) | **Après V1** | Recette possible après V1 |
|---|---|---|---|---|---|
| 1 h | 864 €/min | 0,93 | 0,85 | **0,83** | ≈ 717 €/min |
| 1 h 30 | 1 245 €/min | 0,83 | 0,84 | **0,94** | |
| 2 h | 1 613 €/min | 0,64 | 0,78 | **0,93** | |
| **3 h** | 2 323 €/min | 0,49 | 0,88 | **1,01** | ≈ 2 346 €/min |
| 4 h | 3 009 €/min | 0,38 | 0,96 | **1,13** | |
| **6 h** | 4 334 €/min | 0,27 | 0,95 | **1,11** | ≈ 4 811 €/min |
| 8 h | 5 615 €/min | 0,21 | 0,76 | **0,95** | |
| 10 h | 6 864 €/min | 0,17 | 0,62 | **0,78** | |

Sortie (extrait) :
```
Déblocages (clients accueillis, central) : 1500 -> 51:37 ; 4000 -> 1 h 34 ; 6000 -> 2 h 01 ; 30000 -> 5 h 29 ; 40000 -> 6 h 34
   1 h 00  École : terrain des débutants et tapis          1 500,00 €
   1 h 13  École : chalet de l'école                       2 500,00 €
   1 h 29  École : enseigne, moniteurs, 1er cours          3 500,00 €
   1 h 34  Bar d'altitude : terrasse et comptoir           1 200,00 €
   1 h 40  Bar d'altitude : chalet, poêle, ouverture       1 800,00 €
   1 h 47  Cabane : plateforme et échelle                  2 000,00 €
   1 h 57  Cabane : cabane, toit et lanterne               3 000,00 €
   2 h 11  Hôtel : fondations et rez                       3 500,00 €
   2 h 25  Hôtel : étages et balcons                       5 000,00 €
   2 h 42  Hôtel : toit, enseigne, 1re nuit                7 000,00 €
   5 h 42  École niv. 2 : 2e tapis et jardin des neiges   10 000,00 €
   5 h 58  École niv. 2 : club des moniteurs              14 000,00 €
   6 h 59  Hôtel niv. 2 : aile des suites                 24 000,00 €
   7 h 30  Hôtel niv. 2 : spa et salon panoramique        32 000,00 €
  total 111 000,00 € ; contenu V1 fini à 7 h 30
  Ecole   ouvert à  1 h 29 :      7 500 € pour +257 €/min -> rentable en 29 min
  Bar     ouvert à  1 h 40 :      3 000 € pour +28 €/min -> rentable en 109 min
  Hotel   ouvert à  2 h 42 :     15 500 € pour +138 €/min -> rentable en 113 min
  Ecole2  ouvert à  5 h 58 :     24 000 € pour +262 €/min -> rentable en 92 min
  Hotel2  ouvert à  7 h 30 :     56 000 € pour +382 €/min -> rentable en 147 min
Rythme APRÈS : 313 achats de 25 min à 6 h 25 (améliorations finies) ; plus long écart sans aucun achat 4.0 min ;
  entre deux étapes d'un même chantier : médiane 13.6 min, max 31.1 min ; après 6 h 25 : 2 plaques V1, écarts 34, 31 min
Améliorations toutes finies : AVANT 6 h 13 ; APRÈS 6 h 25
Profil prudent : contenu V1 fini à 10 h 12 ; améliorations finies à 8 h 06
Profil rapide : contenu V1 fini à 5 h 51 ; améliorations finies à 5 h 11
  OK 1. recette possible / courbe à 3 h entre 0,95 et 1,10 (APRÈS) (AVANT 0.88 -> APRÈS 1.01)
  OK 1. de 1 h à 3 h : creux APRÈS >= creux AVANT - 0,05 (le chantier ne vide pas la station) (creux AVANT 0.76, APRÈS 0.81)
  OK 1. ne s'emballe pas : APRÈS <= 1,15 x courbe de 25 min à 10 h (max 1.148 à 4 h 14)
  OK 1. au-delà de 6 h : APRÈS à 8 h >= AVANT + 0,10 (8 h 0.76 -> 0.95)
  OK 2. rien ne change avant la 1re ouverture V1 (mêmes achats aux mêmes secondes) (1re ouverture à 51:37, 1re plaque à 1 h 00)
  OK 3. village complet et grand chalet complet inchangés (porte-monnaie séparés) (2 h 56 ; 6 h 08)
  OK 9. primes V1 entre 1 et 3 min de recettes, et <= 50 % du prix du bâtiment
  OK 10. sauvegarde : pire cas <= budget 24 Ko (DEC-065) (19965)
Résultat : TOUS LES CONTRÔLES PASSENT (19/19)
```

### 5.2 Les contrôles servent-ils ? (essais de mutation, même date)
| Changement | Résultat |
|---|---|
| École sans tapis (capacité 0) | 4 échecs : 3 h retombe à **0,80**, creux à 0,65 |
| Variante `--ecole-fin` (rien avant l'étape 3) | 1 échec : creux de 1 h à 1 h 29 à **0,70** (au lieu de 0,81) |
| Cours de ski × 2 | 1 échec : la station dépasse la courbe (1,20 à 6 h) |
| Nuits d'hôtel × 2 | 1 échec : 1,19 à 4 h 14 |
| Prix V1 × 3 | 8 échecs (3 h à 0,85, hôtel à 4 h 33, rentabilités > 5 h) |
| Part V1 35 % au lieu de 20 % | 0 échec : le résultat ne dépend pas de cette hypothèse de comportement |

### 5.3 Limites honnêtes
- Ce n'est **pas un miroir du serveur** : débits et dépenses sont des ordres de grandeur calés à 25 min. L'attractivité du télésiège (+0,50, codée) n'est pas dans le modèle des arrivées (hypothèse héritée de `economy_upgrades_sim`) : en jeu, les arrivées sont sans doute plus hautes, mais les remontées restent le goulot.
- **Primes, boosts, cadeaux du jour, remises de l'arbre** : non comptés (prudent).
- **Après 6 h 25**, il n'y a plus qu'une plaque V1 toutes les ≈ 30 min (comme les blocs du chalet) : la V1 ne règle pas le rythme au-delà (point n° 4).
- Aucun test en jeu. À mesurer au lot V1-7.

### 5.4 Guide des Neiges (v0.2, exécutée localement le 2026-12-08)
La note dépend de grandeurs du serveur (neige, attente, beauté) que le modèle ne simule pas : la simulation prend **trois trajectoires de note écrites** (hypothèses : soigneux, central, joueur qui ne dame jamais et ignore l'histoire) et vérifie le reste. Les 19 contrôles de la v0.1 donnent la même sortie ; 5 contrôles G1 à G5 s'ajoutent.
```
  central   : 33:30 -> 1 ; 51:30 -> 2 ; 1 h 19 -> 3 ; 1 h 47 -> 4 ; 2 h 15 -> 4 ; 2 h 43 -> 5
  negligent : 33:30 -> 1 ; 1 h 01 -> 2 ; 1 h 29 -> 2 ; 1 h 57 -> 3 ; 2 h 25 -> 3 ; 2 h 53 -> 3
  hôtel (central, revenus central) : 3 flocons à 1 h 19 ; 1re plaque 2 h 11 -> 2 h 11 ; ouvert 2 h 42 -> 2 h 42
  hôtel (negligent, revenus central) : 3 flocons à 1 h 57 ; 1re plaque 2 h 11 -> 2 h 11 ; ouvert 2 h 42 -> 2 h 42
  hôtel (negligent, revenus rapide) : 3 flocons à 1 h 57 ; 1re plaque 1 h 56 -> 2 h 05 ; ouvert 2 h 21 -> 2 h 28
  prime 2 flocons (central  )  1 500,00 € à   51:30 = 2.0 min de recettes
  prime 5 flocons (central  )  4 500,00 € à  2 h 43 = 2.1 min de recettes
  hôtel par aube selon les flocons : 1 -> 2 430,00 € ; 2 -> 2 592,00 € ; 3 -> 2 754,00 € ; 4 -> 2 754,00 € ; 5 -> 2 754,00 €
  puissance avec les effets du Guide (soigneux) : max 1.148 à 4 h 14 ; central à 3 h : 1.01 (sans Guide 1.01)
  OK G1. Guide : l'hôtel (6 000e client ET 3 flocons) ouvre à la même heure (profils central et soigneux)
  OK G2. Guide : joueur négligent, hôtel retardé de 15 min au plus (revenus central et prudent) (central +0.0 min, prudent +0.0 min, rapide +8.8 min)
  OK G3. Guide : chaque prime vaut 1 à 3 min de recettes au moment où le niveau est atteint (D11) (de 1.3 à 2.5 min)
  OK G4. Guide : avec ses effets (soigneux), la station ne s'emballe pas (<= 1,15 x courbe, 25 min à 10 h) (max 1.148 à 4 h 14)
  OK G5. Guide : la mission 4.2 tient en 15 min avec le rattrapage (5 à 10 min + visite de 3 min) (13 min)
Résultat : TOUS LES CONTRÔLES PASSENT (24/24)
```
Essais de mutation (même date) : primes × 2 → G3 échoue ; occupation jusqu'à 0,95 → G4 échoue (1,153) ; rattrapage 10 à 15 min → G5 échoue ; 3 flocons du joueur négligent à 2 h 25 → G2 échoue. L'attractivité du Guide ne change rien dans le modèle à 4 h (remontées saturées) : en jeu, elle sert aux joueurs qui ont agrandi leurs remontées, et une file plus longue fait baisser le critère Remontées (la note se régule seule).

### 5.5 Rééquilibrage de l'école niv. 2 après « Léa ×2 » (v0.3, exécutée localement le 2026-12-09)
**Cause.** Le commit a3084b0 (Léa 7,5 → 15 clients/min, Rapidité +0,15 → +0,25 par pastille, demande du créateur après son test PS5, **non remis en cause**) a fait sauter le goulot du guichet. Les élèves de l'école ne prennent pas les remontées : une fois le guichet libre, chaque élève de l'école niv. 2 est une recette en plus. Son gain est passé de **+262 à +655 €/min** ; la station montait à **1,242 × la courbe à 6 h 17** (1,252 avec le Guide). Contrôles en échec : « ne s'emballe pas » et G4 (seuil 1,15).

**Changement (3 valeurs, école niv. 2 seulement).** Élèves/min : étape 1 **27 → 20**, étape 2 **36 → 22** ; cours de l'étape 2 **12 → 12,50 €**. Prix, déblocages, bar, hôtel, Guide : inchangés. Le compteur de guichet du modèle (7,5 de base) ne bride rien de 25 min à 10 h : avec 15 (valeur du jeu), résultats identiques (essai du 2026-12-09).

| Repère (joueur central) | Avant (v0.2 + Léa ×2) | **Après (v0.3)** |
|---|---|---|
| Pic recette possible / courbe (25 min à 10 h) | 1,242 à 6 h 17 | **1,149 à 6 h 04** |
| Pic avec les effets du Guide (soigneux) | 1,252 à 6 h 04 | **1,149 à 6 h 04** |
| 6 h / 7 h / 8 h / 10 h | 1,23 / 1,14 / 1,09 / 0,89 | **1,13 / 1,06 / 1,00 / 0,82** |
| École niv. 2 : gain, rentabilité | +655 €/min, 37 min | **+243 €/min, 99 min** (v0.2 avant Léa : +262, 92 min) |
| Plaques école niv. 2, hôtel niv. 2, fin du contenu V1 | 5 h 42, 5 h 58, 6 h 59, 7 h 30 | **identiques** |
| Améliorations finies ; plus long écart sans achat | 6 h 29 ; 3,9 min | **identiques** |
| `economy_v1_content_sim.py` | 22/24 | **24/24** |
| `economy_village_levels_sim.py` : 10 h ≥ 0,95 | OK (1,03) | **OK (0,95)** |

**Rythme (DEC-043).** Rien ne bouge dans le temps : mêmes achats aux mêmes secondes, contenu V1 fini à 7 h 30, aucun écart plus long. La fin de partie n'est pas plus lente ; la station rapporte simplement moins vite au-dessus de la courbe.

**Variantes écartées (même date).**
| Variante | Résultat |
|---|---|
| Baisser seulement les cours (27 / 36 élèves à 3 €) | 22/24 (1,170) : le nombre d'élèves est le vrai levier |
| 20 / 22 élèves, cours 12 € | 24/24 ici, mais `economy_village_levels_sim` échoue (10 h sous 0,95) |
| 20 / 22 élèves, cours 13 € | 22/24 (1,151) |
| Déblocage de l'école niv. 2 au 41 000e client (valeurs inchangées) | 24/24 mais 1re plaque à 6 h 51, contenu fini à 7 h 57 et 28 min sans plaque V1 après les améliorations : fin plus lente, refusé (DEC-043) |
| Plus robuste, hors périmètre demandé : 20 / 22 élèves, cours 12 €, suites de l'hôtel niv. 2 450 → 500 € | 24/24 (1,146) et village 10 h OK ; touche un 2e bâtiment |

**Limite.** Les deux contrôles se tiennent au plus juste (1,149 pour 1,15 ; 0,95 pour 0,95) : le pic de 6 h et le creux de 10 h dépendent du même gain. Tout ajout de recette après 5 h 30 devra passer par une plaque achetée **après** 6 h 15 (hôtel niv. 2, niveaux du village), pas par l'école niv. 2.

---

## 6. Points à trancher par Mathis (classés, avec ma recommandation)
1. **École : le tapis marche dès la 1re plaque ?** La règle par défaut (DEC-060) dit « rien avant la dernière étape ». Pour l'école, je propose que chaque étape serve déjà (tapis à 8 puis 14 puis 18 élèves/min ; cours payants à l'étape 3), comme les plaques du village. Sinon, la station s'essouffle de 1 h à 1 h 29 (0,70 de la courbe au lieu de 0,81). *Recommandation : oui pour l'école seulement ; bar et hôtel gardent la règle par défaut.*
2. **Agrandissements dans la V1** (école niv. 2 et hôtel niv. 2, 80 000 €, vers 5 h 40 – 7 h 30) ? Ils sont la seule chose qui porte la courbe après 6 h. *Recommandation : oui, dans la V1, au lot V1-6 (après le reste).*
3. **Améliorations finies à 6 h 25 au lieu de 6 h 13** (DEC-064 disait « vers 6 h, pas plus long ») : l'argent mis dans les chantiers V1 retarde un peu les pastilles. *Recommandation : accepter (+12 min, et le jeu gagne 1 h 15 de contenu).*
4. **Après ≈ 6 h 25**, seuls les agrandissements restent (une plaque toutes les ≈ 30 min). Les nouveaux types d'améliorations (prix du forfait, carte de la buvette…) sont prévus après ton prochain test. *Recommandation : accepter ce rythme pour la V1 et en reparler après le test.*
5. **Cabane** : 5 000 € en 2 plaques, ouverte quand l'école est ouverte (≈ 1 h 30) au lieu de « 1 étoile, 2 400 € » ; avantages V1 : apparition, coffre de rangement, chocolat de Steve (boost Vitesse ×2 de 5 min, 1 fois par jour) ; intérieur à décorer après la V1. *Recommandation : oui.*

---

## 7. Contradictions trouvées entre documents (signalées, non tranchées)
1. **Passation du 2026-12-08** : « le contenu actuel ne porte que ~50 % de la courbe à 3 h ». C'est le chiffre **d'avant** DEC-064 ; Config actuelle (vérifiée par le contrôle 0 de `economy_upgrades_sim`) : **0,88** à 3 h. Les vrais creux sont 1 h – 2 h 30 et après 6 h.
2. **PHASE4_ALPHA_SPEC et `Config/EconomyAlpha`** : prix calculés sur ≈ 390 €/min à 3 h (école 500 €, bar 500 €, hôtel 1 400 €, cabane 2 400 €, primes 50 à 500 €) ; la courbe validée depuis DEC-043 donne 2 323 €/min à 3 h. Les valeurs codées dans `EconomyAlpha` sont donc périmées (remplacées par ce document s'il est validé).
3. **`Limits.MaxOfflineRefCents` = 2 000 €/min** (commentaire : « ≈ 5 × le revenu à 3 h, 390 €/min ») : la courbe le dépasse à 2 h 33 ; déjà relevé dans GRAND_CHALET §8.
4. **Nuit** : `EconomyAlpha.DayCycle.NightArrivalFactor` = 0,6 et l'éclairage nocturne (spec A2, Remote `DomainBuy` « NightLights » déclarée) supposent moins d'arrivées la nuit ; le serveur ne l'applique pas (seul le client lit la valeur). L'éclairage nocturne n'aurait donc aucun effet aujourd'hui. Hors de cette V1.
5. **« Restaurant d'altitude »** (DEC-060, DEC-051) et **« bar d'altitude »** (PHASE4, GDD §91, `AltBar_*`) : lu ici comme un seul bâtiment.
6. **Rôles d'employés du hors ligne** : DEC-029 parle de « rôles » (dameur, serveur, guichetier, remplacés par DEC-047) ; avec les postes de la refonte, le taux réel est 20 % dès le Réveil et 25 % dès la 2e embauche.
7. **Conditions de DEC-029** devenues sans objet : cabane « dès 1 étoile » (atteinte vers 10 min), hôtel « 3 flocons du Guide » (**reprise en v0.2** avec le Guide simple, §3.10), carnet du gardien (découvertes hors V1).
8. **Emplacement de l'école** : `School_A/B` font 48 × 40 studs (19 × 16 m), trop petit pour un terrain des débutants et un tapis ; le gabarit (D2) n'a pas encore cette zone.
9. **GDD** : la liste « hors prototype » (§1) cite encore « 2e piste, télésiège » ; le GDD §11.4 E5 place la fin du chapitre 2 à « 2e piste ouverte » (≈ 18 min aujourd'hui) et la NARRATIVE_BIBLE met la cabane au chapitre 5 et l'hôtel au chapitre 6 (≈ 2 h par chapitre, D13), alors qu'ils arrivent vers 1 h 57 et 2 h 42. À recaler par moi (GDD) et la narration après validation.
10. **DEC-064** (« tout fini vers 6 h, pas plus long ») et ce contenu : améliorations finies à 6 h 25 (point n° 3).
11. **Relecture de `Config/EconomyAlpha.V1` (2026-12-08, v0.2)** : valeurs conformes aux §3.1 à §3.6. Restes de l'ancienne spec à **ne pas brancher en plus** des valeurs V1 : `Attract.School` (+0,15), `Attract.SchoolLevel2` (+0,05) et `Attract.Hotel` (+0,20) (la V1 passe par les élèves et `V1.Hotel.ArrivalsBonus`, multiplicateur des arrivées ×1,04, pas +0,04 d'attractivité) ; primes de `Objectives` `BuildSchool` (120 €), `BuildAltitudeBar` (200 €), `BuildHotel` (450 €), `OpenThirdSlope` (400 €) et leurs `unlocks` (école à 200 skieurs, bar à 200 chocolats, école niv. 2 à 1 000 skieurs) : la V1 paie **une seule** prime, celle de `V1.*.OpenBonusCents` / `ThirdSlopeBonusCents`, avec les déblocages par clients du §3. À trancher par le Lead au lot V1-2 (missions 4.A1 et 4.A2 du chapitre 4 : même prime).

---

## 8. Après la V1 (rien de supprimé)
Nouveaux types d'améliorations (prix du forfait, carte de la buvette, prix des petits endroits, 4e renfort : **après le prochain test du créateur**, DEC-064) ; poste « Moniteur » avec ses qualités ; décoration de l'intérieur de la cabane ; refuge (chapitre 8) ; Guide des Neiges complet (coffre par niveau, multiplicateurs temporaires et leur plafond, indices pour repérer l'inspecteur) ; Mountain Pulse ; découvertes cachées et coffres ; visites et collaborateur (D8) ; éclairage nocturne (après correction du point 4 du §7) ; neige et poudreuse ; visiteurs légendaires ; saisons ; boutique (DEC-009 : conception seulement sur feu vert écrit).

---

## 9. Journal des modifications
| Date | Version | Changement | Simulation |
|---|---|---|---|
| 2026-12-08 | v0.1 | Contenu V1 (école, bar, cabane, hôtel, agrandissements, hors ligne, « Jouer seul ») ; validée DEC-066 | 19/19 |
| 2026-12-08 | v0.2 | §3.10 Guide des Neiges simple, hôtel à 3 flocons | 24/24 |
| 2026-12-08 | — | Léa ×2 (a3084b0, demande du créateur, hors de ce document) : la station dépasse 1,15 × la courbe à 6 h 17 | 22/24 |
| 2026-12-09 | v0.3 | École niv. 2 : élèves 27 → 20 et 36 → 22 par minute, cours de l'étape 2 12 → 12,50 € (§3.6, §5.5) ; reporté dans `Config/EconomyAlpha.V1.SchoolL2` ; reste à mettre à jour `tests/unit/V1Level2.spec.luau` (Lead) | 24/24 ; toutes les autres simulations inchangées et vertes (sauf `economy_sim.py`, en échec avant ce changement) |
