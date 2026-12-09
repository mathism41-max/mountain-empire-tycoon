# Quêtes quotidiennes et hebdomadaires (catalogue V2)

Propriétaire : narrative-designer · Relecteurs : game-economy-designer (objectifs chiffrés, récompenses), lead-luau-developer (événements serveur, QueteService), ui-ux (panneau Quêtes, textes) · 2026-12-09 · Statut : **v1.2, généré** (document seulement ; rien n'est codé ni vérifié en jeu)

**v1.2 (2026-12-09)** : DEC-098 (plans de Steve, plus de démolition ni de pose libre) : QJ04 / QH04 sans retrait par démolition ; QJ06 compte les emplacements remplis (base payée ou objet de la Collection une fois par jour), « Décorer pour moi » compris, et n'est tirée que s'il reste de quoi poser ; tableau des actions au §3.1 ; garde-fous du §6 point 5 réécrits.

**v1.1 (2026-12-09)** : objectifs et récompenses repris de `docs/design/ECONOMIE_BOUTIQUE_V2.md` §4 (simulation 48/48) ; 4e palier **P4** (30 000 clients et plus) ; **QJ24 et QH14 passent en Moyenne** ; QJ15 seulement quand l'école est **ouverte** (étape 3) ; plus de « clés » (écartées par l'économie, §12) : les quêtes donnent XP, éclats, coffres, et de l'argent pour celles de la semaine seulement. **Quêtes du jour sans argent : validé par le créateur (DEC-090).**

Remplace le catalogue que Gemini devait livrer (`QUETES_V2.md`, « Encore manquants » de `docs/gemini/RELECTURE_V2.md`). Le format suit le `QueteService.lua` de Gemini (`docs/gemini/TOUS_LES_SCRIPTS_V2.txt`, fichier 5/7) : `id`, `typeQuete` (Quotidienne / Hebdomadaire), `texte`, `evenement`, `objectif`, `recompense`, `difficulte` (Facile / Moyen / Difficile). **`recompense` devient** `{ xpPart, eclats, coffre, minutesRevenu }` (le champ `cles` de Gemini disparaît). Chaque jour (00:00 UTC), le serveur tire **3 quêtes quotidiennes** (1 Facile, 1 Moyen, 1 Difficile) ; chaque lundi (00:00 UTC), **3 hebdomadaires** (même règle), avec un événement différent par quête si possible.

Cadre : D11 (l'argent vient des clients ; une quête donne un bonus ponctuel, jamais un revenu continu ; plafond des primes 35 %), GDD §10.7 (aucune prime nouvelle dans les 25 premières minutes), D13 et bible narrative (ton, aucun secret dévoilé, §12), D1 (rien n'exige un autre joueur), DEC-076 (bouton « Quêtes » sur le bord gauche, style Carnet de Steve), DEC-089 (coffres et éclats), relecture Gemini (contenu du lancement seulement, réclamation automatique avant le reset, PLAN_ULTRA U5).

---

## 1. Principes

1. **Les quêtes font jouer la station**, pas la boutique : accueillir, servir, damer, construire, embellir, faire la fête la nuit. Aucune quête ne demande d'ouvrir un coffre, d'acheter en boutique ni de jouer avec un autre joueur.
2. **Tout est compté par le serveur**, à partir d'actions qu'il valide déjà (arrivées de skieurs, ventes, passages de dameuse, achats de plaques). Le client n'annonce jamais une progression.
3. **Jamais impossible** : une quête n'est tirée que si le joueur a déjà ce qu'il faut (colonne « Disponible quand »). Au moins 2 quêtes « socle » (sans condition) par type et par difficulté, pour que le tirage ne tombe jamais à vide.
4. **Jamais punitive** : une quête finie est **réclamée automatiquement** au reset si le joueur l'a oubliée (demande du PLAN_ULTRA). Une quête ratée disparaît sans rien retirer.
5. **Objectifs à la taille de la station** : le chiffre à atteindre dépend du palier du joueur au moment du tirage (§2). Il est enregistré dans la quête tirée et ne bouge plus jusqu'au reset.
6. **Textes courts, au tutoiement**, une ligne (au plus ≈ 40 caractères une fois `{n}` remplacé) ; aucune touche citée, sauf par le jeton `{interagir}` que l'interface remplace (Carré / E / Touche).
7. **Aucun secret de l'histoire** dans un texte ou un identifiant (bible §12) : pas de « grotte », de « cristal », de Lueur expliquée, de Darmont.

---

## 2. Ouverture, paliers et récompenses

**Ouverture du tableau des quêtes** (proposition, voir question 1) : quand le chapitre 1 est fini **et** que la station a été ouverte **25 minutes au total** (`stats.openSeconds >= 1500`). Avant, le bouton « Quêtes » n'existe pas ou montre « Bientôt ». Cela respecte GDD §10.7 sans toucher aux primes du Réveil. Le premier tirage a lieu à l'ouverture (même en milieu de journée UTC).

### 2.1 Paliers (lus au moment du tirage, sur `stats.skiersWelcomed`, déjà sauvegardé)

| Palier | Condition | Moment (joueur central, économie §1) | Station typique |
|---|---|---|---|
| **P1** « La station renaît » | moins de 1 000 clients accueillis | ≈ 25 à 40 min | guichet, location, buvette, téléski, télésiège de Steve, dameuse |
| **P2** « La station grandit » | 1 000 à 5 999 clients | ≈ 40 min à 2 h 40 | + village, Guide des Neiges, école, bar d'altitude, cabane |
| **P3** « Grande station » | 6 000 à 29 999 clients | ≈ 2 h 40 à 5 h 30 | + hôtel, grand chalet, agrandissements |
| **P4** « Station de légende » | 30 000 clients et plus | après ≈ 5 h 30 | + hôtel niv. 2, grand chalet fini, pistes du haut |

**Durée visée** (temps de jeu actif pour finir la quête) : quotidienne Facile ≈ 5 min, Moyen ≈ 15 min, Difficile ≈ 35 min ; hebdomadaire Facile ≈ 1 h cumulée dans la semaine, Moyen ≈ 2 h, Difficile ≈ 3 h 30.

**Objectifs chiffrés** : ceux de l'économie (`ECONOMIE_BOUTIQUE_V2.md` §4.3, simulés au début et à la fin de chaque palier ; taux de chocolats, locations, ventes du village et arrivées de nuit **à confirmer en Play**). « — » = quête non tirée à ce palier.

**Objectif dynamique** (quêtes d'argent QJ20, QH08, QH11) : `objectif` = *k* minutes du **revenu de référence** du joueur (celui du cadeau du jour), arrondi à 10 € ; fixé au tirage, affiché en euros.

### 2.2 Récompenses (économie §4.1)

| Type | Difficulté | Argent | XP (part du niveau suivant) | Objet |
|---|---|---|---|---|
| Du jour | Facile | **0 €** *(DEC-090)* | 0,10 | 10 éclats |
| Du jour | Moyenne | **0 €** *(DEC-090)* | 0,20 | 25 éclats |
| Du jour | Difficile | **0 €** *(DEC-090)* | 0,30 | 1 coffre en pin |
| De la semaine | Facile | 2 min de revenu | 0,30 | 1 coffre en pin |
| De la semaine | Moyenne | 3 min de revenu | 0,50 | 1 coffre alpin |
| De la semaine | Difficile | 5 min de revenu | 0,80 | 1 coffre du sommet |

- **Quêtes du jour sans argent** : **validé par le créateur (DEC-090)**, sur la recommandation de l'économie (les primes déjà en jeu prennent 27 à 35 % de l'argent gagné, `ECONOMIE_BOUTIQUE_V2.md` §14 point 1).
- **« Min de revenu »** = minutes du revenu de référence, borné entre 20 €/min et 60 € × niveau du joueur, calculé à la réclamation, arrondi à 10 € en dessous. Si le plafond des primes (35 %) est atteint, l'argent est réduit et la carte le dit (`Quests.BonusCapped`) ; XP et objets restent entiers.
- **Récompense = celle de la difficulté** : aucune quête n'a de récompense à part. La colonne « Récompense » des tableaux l'écrit en clair pour l'ui-ux.

---

## 3. Quêtes quotidiennes (tableau de Léa)

Léa épingle chaque matin « les demandes du jour » sur le tableau du guichet (habillage, §5). 27 quêtes : **9 Facile, 10 Moyenne, 8 Difficile** (QJ24 passe en Moyenne).

| Id | Diff. | Texte affiché | `evenement` | Ce que le serveur compte | Objectif P1 / P2 / P3 / P4 | Disponible quand | Récompense |
|---|---|---|---|---|---|---|---|
| QJ01 | Facile | Accueille {n} skieurs | `SkierWelcomed` | +1 à chaque arrivée comptée dans `stats.skiersWelcomed` (VisitorService) | 150 / 180 / 300 / 450 | socle | 0 € · XP 0,10 · 10 éclats |
| QJ02 | Facile | Sers {n} chocolats chauds | `ChocolateServed` | +1 à chaque tasse comptée dans `stats.chocolatesServed` | 30 / 35 / 60 / 90 | socle (buvette restaurée au Réveil) | 0 € · XP 0,10 · 10 éclats |
| QJ03 | Facile | Encaisse {n} forfaits toi-même | `TicketServedByHand` | +1 à chaque encaissement validé par CounterService (Remote `CounterServe`, vrai client au comptoir) | 10 / 12 / 15 / 15 | socle, **seulement si la file du guichet n'est pas vide au tirage** ; **à vérifier** : le joueur peut encore encaisser après l'embauche de Léa | 0 € · XP 0,10 · 10 éclats |
| QJ04 | Facile | Achète {n} améliorations | `UpgradeBought` | +1 par pastille achetée (UpgradeService). **Rien ne la retire** (v1.2, DEC-098) : il n'y a plus de démolition ; changer de plan de Steve replace les bâtiments avec leur niveau et leurs pastilles ; poser, ranger un décor ou « Décorer pour moi » ne touche aucune pastille | 2 / 2 / 3 / 3 | socle, s'il reste au moins {n} pastilles achetables | 0 € · XP 0,10 · 10 éclats |
| QJ05 | Facile | Dame une piste cette nuit | `GroomPassDone` | +1 par passage terminé (GroomerService) qui a fait monter la neige de la piste (piste pas déjà « Damée ») | 1 / 1 / 1 / 1 | socle (garage et dameuse achetés au Réveil) | 0 € · XP 0,10 · 10 éclats |
| QJ06 | Facile | Pose {n} décorations | `DecorPlaced` | v1.2 (DEC-098, règle détaillée au §3.1) : +1 par **emplacement de décor rempli** (ConstructionService : `DecorSet` ou « Décorer pour moi », un +1 par emplacement) avec **une base achetée** (débit réel) ou **un objet de la Collection pas encore posé ce jour-là** ; l'objet doit être encore posé 2 min après. Ne comptent pas : une base reposée depuis la réserve (gratuite), un changement de plan, ranger | 3 / 3 / 4 / 4 | il reste au moins {n} emplacements vides dans le plan actuel, ou au moins {n} objets de décor dans la Collection, non posés en ce moment | 0 € · XP 0,10 · 10 éclats |
| QJ07 | Facile | Lance le Coup de feu au guichet | `RushStarted` | +1 par activation acceptée de `BoostActivate("Rush")` (BoostService) | 1 / 1 / 1 / 1 | socle | 0 € · XP 0,10 · 10 éclats |
| QJ08 | Facile | Bois le chocolat de Steve dans ta cabane | `CabinChocolate` | +1 quand TreehouseService offre le chocolat du jour (entrée dans la cabane finie) | 1 / 1 / 1 / 1 | cabane finie | 0 € · XP 0,10 · 10 éclats |
| QJ09 | Facile | Améliore ta dameuse | `GroomerUpgradeBought` | +1 par pastille du garage achetée (dameuse améliorable, DEC-085) | 1 / 1 / 1 / 1 | il reste une pastille de dameuse ouverte | 0 € · XP 0,10 · 10 éclats |
| QJ10 | Moyenne | Accueille {n} skieurs de nuit | `NightSkierWelcomed` | +1 par arrivée pendant la phase « Night » du cycle (même horloge que `StoryFacts.Night`) | 50 / 60 / 100 / 160 | socle | 0 € · XP 0,20 · 25 éclats |
| QJ11 | Moyenne | Loue {n} paires de skis | `RentalServed` | +1 par vente de la location (VisitorService) | 200 / 250 / 400 / 650 | socle | 0 € · XP 0,20 · 25 éclats |
| QJ12 | Moyenne | Dame {n} pistes | `GroomPassDone` | comme QJ05 | 2 / 2 / 3 / 3 | socle ; au moins 2 pistes tracées | 0 € · XP 0,20 · 25 éclats |
| QJ13 | Moyenne | Construis {n} plaques | `PadBought` | +1 par plaque achetée, quelle qu'elle soit (Réveil, apparence, village, chalet, étape V1) ; jamais une plaque gratuite | 2 / 2 / 2 / 2 | il reste au moins {n} plaques ouvertes | 0 € · XP 0,20 · 25 éclats |
| QJ14 | Moyenne | Accueille {n} skieurs pendant une Fête | `PartySkierWelcomed` | +1 par arrivée pendant une Fête (`boosts.partyEndsAt > now`) | 75 / 90 / 150 / 230 | au moins 1 Fête en stock au tirage | 0 € · XP 0,20 · 25 éclats |
| QJ15 | Moyenne | Accueille {n} élèves à l'école de ski | `SchoolPupil` | +1 par élève accueilli à l'école (V1Service, `SchoolEnv`) | — / 200 / 250 / 320 | **école de ski ouverte (étape 3 posée)** ; jamais à l'étape 1 ou 2 | 0 € · XP 0,20 · 25 éclats |
| QJ16 | Moyenne | Fais vivre le village : {n} clients | `VillageSale` | +1 par achat d'un client dans un commerce du village (boutiques, café, restaurant, patinoire) | — / 120 / 200 / 320 | village ouvert et au moins 1 commerce construit | 0 € · XP 0,20 · 25 éclats |
| QJ17 | Moyenne | Répare une panne | `BreakdownFixed` | +1 par panne réparée sur place (pannes DEC-071 point 4) | 1 / 1 / 1 / 1 | pannes en jeu (phase U4) | 0 € · XP 0,20 · 25 éclats |
| QJ18 | Moyenne | Termine {n} descentes chronométrées | `RaceFinished` | +1 par course finie (portes et arrivée détectées par le serveur ; abandon après 3 min = rien) | — / 2 / 3 / 3 | courses ouvertes (1re piste du haut, chapitre 5) et skis du joueur reçus (fin du chapitre 2) | 0 € · XP 0,20 · 25 éclats |
| QJ24 | **Moyenne** | Dame une piste à la perfection | `PerfectGroom` | +1 par passage qui finit avec la neige moyenne de la piste à 95 ou plus | — / 1 / 2 / 2 | **garage et dameuse achetés, au moins une piste tracée** (l'économie confirme : une piste damée en entier monte à 100, sans l'arbre) | 0 € · XP 0,20 · 25 éclats |
| QJ19 | Difficile | Accueille {n} skieurs | `SkierWelcomed` | comme QJ01 | 1 000 / 1 200 / 2 000 / 3 000 | socle | 0 € · XP 0,30 · 1 coffre en pin |
| QJ20 | Difficile | Gagne {n} € auprès de tes clients | `CustomerCents` | + montant crédité avec la raison `Customer` seulement (ni prime, ni remboursement, ni debug) ; compté en centimes | dynamique, *k* = **30** min | socle | 0 € · XP 0,30 · 1 coffre en pin |
| QJ21 | Difficile | Reçois la visite du Guide des Neiges | `GuideVisitDone` | +1 à la fin d'une visite de l'inspecteur (GuideService), quelle que soit la note | 1 / 1 / 1 / 1 | Guide des Neiges en jeu (lot V1-G) | 0 € · XP 0,30 · 1 coffre en pin |
| QJ22 | Difficile | Construis {n} étapes du village | `VillagePadBought` | +1 par plaque du village achetée (VillageService) | — / 2 / 2 / 2 | village ouvert et au moins {n} plaques restantes | 0 € · XP 0,30 · 1 coffre en pin |
| QJ23 | Difficile | Ajoute un bloc au grand chalet | `ChaletBlockBought` | +1 par bloc acheté (SummitService) | — / 1 / 1 / 1 | site du sommet découvert et un bloc restant | 0 € · XP 0,30 · 1 coffre en pin |
| QJ25 | Difficile | Exauce un visiteur légendaire | `VipSatisfied` | +1 quand un visiteur légendaire repart satisfait (`docs/narrative/CLIENTS_VIP_V2.md`) | — / 1 / 1 / 1 | visiteurs légendaires en jeu (MàJ 2) | 0 € · XP 0,30 · 1 coffre en pin |
| QJ26 | Difficile | Fais dormir {n} clients à l'hôtel | `HotelNight` | +1 par nuit payée à l'aube (hôtel, CONTENU_V1 §3.5) | — / — / 40 / 80 | hôtel fini | 0 € · XP 0,30 · 1 coffre en pin |
| QJ27 | Difficile | Accueille {n} skieurs pendant les Fêtes | `PartySkierWelcomed` | comme QJ14 (le total se cumule sur plusieurs Fêtes) | 150 / 180 / 300 / 460 | au moins 2 Fêtes en stock au tirage | 0 € · XP 0,30 · 1 coffre en pin |

Socle par difficulté : Facile QJ01, QJ02, QJ04, QJ05, QJ07 (QJ03 si la file n'est pas vide ; QJ06 s'il reste des emplacements vides ou des objets de décor à poser) ; Moyenne QJ10 à QJ12 (et QJ13 presque toujours) ; Difficile QJ19, QJ20.

### 3.1 Décor et pastilles avec les plans de Steve (v1.2, DEC-098)
Depuis DEC-098 (`docs/design/MODELES_STATION.md` §4 à §6), on ne pose plus le décor librement, on ne déplace plus un bâtiment et on ne démolit plus rien. Les actions qui existent, et ce qu'elles font aux quêtes :

| Action du joueur | QJ04 / QH04 « Achète {n} améliorations » | QJ06 « Pose {n} décorations » |
|---|---|---|
| Acheter une pastille | +1 | — |
| Choisir un objet pour un emplacement vide (Décor, `DecorSet`) : **base achetée** | — | +1 (si l'objet est encore posé 2 min après) |
| Choisir un objet pour un emplacement : **objet de la Collection** pas encore posé aujourd'hui | — | +1 (même condition) |
| Remplacer l'objet d'un emplacement rempli par un autre | — | +1 seulement si le nouvel objet remplit l'une des deux lignes ci-dessus ; l'ancien part en réserve ou dans la Collection, sans rien retirer |
| « Décorer pour moi » | — | +1 par emplacement rempli selon les deux lignes ci-dessus (un appui peut finir la quête : il coûte les bases achetées, et la station s'embellit vraiment) |
| Reposer une base depuis la réserve (gratuit) | — | 0 |
| Reposer un objet de la Collection déjà compté aujourd'hui | — | 0 |
| Ranger un décor (« Ranger », gratuit) | 0 (aucune pastille ne bouge) | 0 (rien n'est retiré non plus) |
| Changer de plan de Steve (gratuit) | 0 (bâtiments replacés avec leurs pastilles) | 0 (le décor suit son rang, rien n'est « posé ») |

- **Pourquoi ces règles** : la base payée ne se rembourse plus (« Ranger » la garde en réserve) : elle ne peut pas être comptée deux fois sans être rachetée. Un objet de la Collection, lui, est gratuit à reposer : il ne compte qu'une fois par jour. La boucle « poser, ranger, reposer » ne rapporte donc rien.
- **Jamais impossible** : QJ06 n'est tirée que s'il reste au moins {n} emplacements vides dans le plan actuel, ou au moins {n} objets de décor dans la Collection, non posés en ce moment. Une station déjà toute décorée ne la reçoit plus (QJ01, QJ02, QJ05, QJ07 restent au socle Facile).
- **Mémoire** : la liste des objets de la Collection déjà comptés aujourd'hui (remise à zéro au reset). Le Lead choisit où la garder (session ou état de la quête).


---

## 4. Quêtes hebdomadaires (carnet de la semaine de Marcel)

Marcel note chaque lundi « les grands travaux de la semaine » dans son carnet (habillage, §5). 15 quêtes : **5 Facile, 6 Moyenne, 4 Difficile** (QH14 passe en Moyenne). La progression se cumule sur toutes les sessions de la semaine.

| Id | Diff. | Texte affiché | `evenement` | Ce que le serveur compte | Objectif P1 / P2 / P3 / P4 | Disponible quand | Récompense |
|---|---|---|---|---|---|---|---|
| QH01 | Facile | Accueille {n} skieurs cette semaine | `SkierWelcomed` | comme QJ01 | 1 800 / 2 000 / 3 500 / 5 500 | socle | 2 min · XP 0,30 · 1 coffre en pin |
| QH02 | Facile | Sers {n} chocolats chauds | `ChocolateServed` | comme QJ02 | 350 / 400 / 700 / 1 100 | socle | 2 min · XP 0,30 · 1 coffre en pin |
| QH03 | Facile | Dame {n} pistes | `GroomPassDone` | comme QJ05 | 6 / 6 / 8 / 8 | socle | 2 min · XP 0,30 · 1 coffre en pin |
| QH04 | Facile | Achète {n} améliorations | `UpgradeBought` | comme QJ04 | 8 / 10 / 12 / 12 | socle, s'il reste au moins {n} pastilles | 2 min · XP 0,30 · 1 coffre en pin |
| QH05 | Facile | Bois le chocolat de Steve {n} jours | `CabinChocolate` | comme QJ08 (1 par jour UTC au plus, par construction) | 3 / 3 / 3 / 3 | cabane finie | 2 min · XP 0,30 · 1 coffre en pin |
| QH06 | Moyenne | Lance {n} Fêtes | `PartyStarted` | +1 par Fête lancée (BoostService) | 2 / 2 / 3 / 3 | socle (le cadeau du jour en donne 2 par semaine, l'arbre aussi) | 3 min · XP 0,50 · 1 coffre alpin |
| QH07 | Moyenne | Accueille {n} skieurs de nuit | `NightSkierWelcomed` | comme QJ10 | 450 / 500 / 850 / 1 300 | socle | 3 min · XP 0,50 · 1 coffre alpin |
| QH08 | Moyenne | Gagne {n} € auprès de tes clients | `CustomerCents` | comme QJ20 | dynamique, *k* = **100** min | socle | 3 min · XP 0,50 · 1 coffre alpin |
| QH09 | Moyenne | Reçois {n} visites du Guide des Neiges | `GuideVisitDone` | comme QJ21 | — / 3 / 3 / 3 | Guide des Neiges en jeu | 3 min · XP 0,50 · 1 coffre alpin |
| QH10 | Moyenne | Répare {n} pannes | `BreakdownFixed` | comme QJ17 | 3 / 4 / 4 / 4 | pannes en jeu (U4) | 3 min · XP 0,50 · 1 coffre alpin |
| QH14 | **Moyenne** | Dame {n} pistes à la perfection | `PerfectGroom` | comme QJ24 | — / 4 / 5 / 6 | comme QJ24 | 3 min · XP 0,50 · 1 coffre alpin |
| QH11 | Difficile | Gagne {n} € auprès de tes clients | `CustomerCents` | comme QJ20 | dynamique, *k* = **200** min | socle | 5 min · XP 0,80 · 1 coffre du sommet |
| QH12 | Difficile | Accueille {n} skieurs pendant les Fêtes | `PartySkierWelcomed` | comme QJ14 | 225 / 270 / 450 / 700 | socle (≈ 3 Fêtes ; voir question 5) | 5 min · XP 0,80 · 1 coffre du sommet |
| QH13 | Difficile | Construis {n} étapes de grands bâtiments | `BigStepBought` | +1 par étape achetée d'un grand bâtiment : village, grand chalet, école, bar d'altitude, cabane, hôtel, Embellir | — / 5 / 5 / 4 | au moins {n} étapes restantes | 5 min · XP 0,80 · 1 coffre du sommet |
| QH15 | Difficile | Exauce {n} visiteurs légendaires | `VipSatisfied` | comme QJ25 | — / 3 / 4 / 4 | visiteurs légendaires en jeu (MàJ 2) | 5 min · XP 0,80 · 1 coffre du sommet |

Socle par difficulté : Facile QH01 à QH04 ; Moyenne QH06 à QH08 ; Difficile QH11, QH12.

**Pas dans le catalogue** (écarté) : snowboard, parapente, motoneige du joueur, pêche, observatoire, piste noire avant U3 (absents du lancement, relecture Gemini) ; « Ouvre un coffre », « Achète en boutique » (principe 1) ; « Joue avec un ami » (D1) ; « Connecte-toi N jours » (pression de présence, contraire au ton de la bible) ; « Atteins N étoiles » (déjà des objectifs à prime, et impossible une fois atteint). **v1.2 (DEC-098)** : « Change de plan de Steve » (gratuit, sans effort, et pousserait à défaire un plan qu'on aime) ; « Utilise Décorer pour moi » (déjà compté par QJ06, emplacement par emplacement). L'économie écarte les mêmes (§12).

---

## 5. Habillage et textes autour des quêtes

**Qui donne les quêtes** (proposition, question 2) : **Léa** pour les quotidiennes (elle tient le guichet et voit passer les envies des clients), **Marcel** pour les hebdomadaires (il connaît la montagne et pense « en grand »). Aucun nouveau personnage, aucune scène : seulement un nom et un petit portrait dans le panneau.

Textes du panneau (clés `Strings.Quests.*`, à écrire par l'ui-ux ; formulation proposée) :

| Clé | Texte |
|---|---|
| `Quests.Title` | Quêtes |
| `Quests.Daily.Tab` | Aujourd'hui |
| `Quests.Daily.Header` | Le tableau de Léa |
| `Quests.Weekly.Tab` | Cette semaine |
| `Quests.Weekly.Header` | Le carnet de Marcel |
| `Quests.Reset` | Nouvelles quêtes dans {temps} |
| `Quests.Locked` | Le tableau s'ouvre bientôt. Continue à faire vivre ta station ! |
| `Quests.Claim` | Récupérer |
| `Quests.Claimed` | Récupéré |
| `Quests.AutoClaimed` | Tes quêtes finies d'hier ont été récupérées pour toi. |
| `Quests.Done.Toast` | Quête finie : {texte} |
| `Quests.Reroll` | Changer cette quête (1 fois par jour) |
| `Quests.Reward.Xp` | +{n} XP |
| `Quests.Reward.Shards` | {n} éclats |
| `Quests.Reward.Chest` | 1 {coffre} |
| `Quests.Reward.Money` | {montant} |
| `Quests.BonusCapped` | Plafond des primes atteint : {montant} au lieu de {prevu} |
| `Quests.<Id>` | le texte du tableau ci-dessus (une clé par quête, `{n}` remplacé par l'interface) |

`Quests.Reset` est le seul rappel de temps : un simple « dans 5 h », **jamais un compte à rebours qui presse** (secondes qui défilent, couleur d'alerte). `{coffre}` = nom du coffre (« coffre en pin », « coffre alpin », « coffre du sommet »).

Petites répliques à la fin d'une quête (une au hasard, affichée 4 s dans la bulle du HUD, jamais pendant une pose ni un menu) :

| Léa (quotidiennes) | Marcel (hebdomadaires) |
|---|---|
| « Et hop ! Une de moins sur le tableau ! » | « Hum. Du beau travail, ça. » |
| « Mamie Jo serait fière de toi ! » | « Steve aurait souri, je te le dis. » |
| « Suivant ! Enfin… la quête suivante ! » | « Ho là ! Toute la vallée en parle. » |
| « Les clients ont adoré, je te jure ! » | « Une semaine bien remplie. Repose tes skis. » |

PS5 : le panneau s'ouvre par son bouton du bord gauche (DEC-076) ; Croix récupère, Rond ferme ; une quête finie fait un « ding » + vibration légère (réglable, DEC-020).

---

## 6. Demandes aux autres agents

**lead-luau-developer** (QueteService à adapter, sans DataStore, dans la sauvegarde existante) :
1. Ne pas sauvegarder `texte` dans l'état du joueur : garder `id`, `objectif`, `progression`, `terminee`, `reclamee` ; le texte vient de `Strings.Quests.<Id>` (traduisible, moins d'octets, DEC-065).
2. Ajouter à chaque définition un champ `disponible` (condition lue par le serveur au tirage, colonne « Disponible quand ») et `objectifs = { P1, P2, P3, P4 }` (ou `dynamiqueMinutes`) ; paliers `{ 1_000, 6_000, 30_000 }` (économie §10) ; calculer `objectif` au tirage. La récompense vient de la Config de l'économie par type et difficulté (`EconomyShop.Quests.Rewards`), pas de la définition de la quête.
3. Difficultés : QJ24 et QH14 en **Moyenne** ; QJ15 disponible seulement école **ouverte** (étape 3).
4. Réclamation automatique au reset des quêtes finies non réclamées, avec le message `Quests.AutoClaimed`.
5. Émettre les événements de la colonne `evenement` depuis les services qui valident déjà l'action (liste : `SkierWelcomed`, `NightSkierWelcomed`, `PartySkierWelcomed`, `ChocolateServed`, `TicketServedByHand`, `RentalServed`, `UpgradeBought`, `GroomerUpgradeBought`, `GroomPassDone`, `PerfectGroom`, `DecorPlaced`, `RushStarted`, `PartyStarted`, `CabinChocolate`, `PadBought`, `VillagePadBought`, `ChaletBlockBought`, `BigStepBought`, `SchoolPupil`, `VillageSale`, `HotelNight`, `GuideVisitDone`, `BreakdownFixed`, `RaceFinished`, `VipSatisfied`, `CustomerCents`). Les garde-fous de la colonne « Ce que le serveur compte » (décoration gardée 2 min, un objet de la Collection compté une seule fois par jour, base comptée seulement quand elle est payée, changement de plan jamais compté, passage utile de la dameuse) empêchent la boucle poser / ranger / reposer (v1.2 : la démolition n'existe plus, DEC-098).
6. Ouvrir le tableau selon §2 (chapitre 1 fini et `openSeconds >= 1500`).

**game-economy-designer** : question 5 (QH12 et QH06 au P3 / P4 si le joueur n'a que les 2 Fêtes du cadeau du jour) ; confirmer en Play les taux de la note d'hypothèses (§4.3).

**ui-ux** : panneau Quêtes (deux onglets, portrait de Léa et de Marcel, rappel de reset sans compte à rebours, barre de progression « 37 / 100 », ligne de récompense avec icônes XP / éclats / coffre / argent), clés du §5, jeton `{interagir}`.

---

## 7. Questions ouvertes pour le créateur

1. **Quand s'ouvre le tableau des quêtes ?** Recommandation : après le chapitre 1 et 25 min de station ouverte (≈ 25 min de jeu), pour ne pas mélanger quêtes et premiers achats, et pour respecter la règle « aucune prime nouvelle avant 25 min ».
2. **Léa donne les quêtes du jour et Marcel celles de la semaine ?** Recommandation : oui ; ce sont les deux visages que le joueur connaît déjà, et cela n'ajoute aucun modèle.
3. **Relancer une quête qui ne plaît pas ?** Recommandation : oui, **une relance gratuite par jour** (quotidiennes seulement), jamais payante en Robux. L'économie est d'accord (aucun effet économique).
4. **Aucune quête liée à la boutique ni aux coffres ?** Recommandation : oui, aucune : les quêtes poussent à jouer la station, la boutique reste un plaisir à part.
5. **(économie) Fêtes de la semaine** : QH12 (≈ 3 Fêtes) et QH06 (3 Fêtes au P3 / P4) sont « socle » ; un joueur qui n'a que les 2 Fêtes du cadeau du jour et aucune de l'arbre ne peut pas les finir. Recommandation : ne les tirer que si le joueur a déjà assez de Fêtes en stock ou gagnées dans la semaine précédente (à trancher par l'économie, pas par le créateur).
