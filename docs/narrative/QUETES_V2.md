# Quêtes quotidiennes et hebdomadaires (catalogue V2)

Propriétaire : narrative-designer · Relecteurs : game-economy-designer (objectifs chiffrés, récompenses), lead-luau-developer (événements serveur, QueteService), ui-ux (panneau Quêtes, textes) · 2026-12-09 · Statut : **généré** (document seulement ; rien n'est codé ni vérifié en jeu)

Remplace le catalogue que Gemini devait livrer (`QUETES_V2.md`, « Encore manquants » de `docs/gemini/RELECTURE_V2.md`). Le format suit le `QueteService.lua` de Gemini (`docs/gemini/TOUS_LES_SCRIPTS_V2.txt`, fichier 5/7) : `id`, `typeQuete` (Quotidienne / Hebdomadaire), `texte`, `evenement`, `objectif`, `recompense` (`xp`, `cles`, `centimes`), `difficulte` (Facile / Moyen / Difficile). Chaque jour (00:00 UTC), le serveur tire **3 quêtes quotidiennes** (1 Facile, 1 Moyen, 1 Difficile) ; chaque lundi (00:00 UTC), **3 hebdomadaires** (même règle), avec un événement différent par quête si possible.

Cadre : D11 (l'argent vient des clients ; une quête donne un bonus ponctuel, jamais un revenu continu), GDD §10.7 (aucune prime nouvelle dans les 25 premières minutes), D13 et bible narrative (ton, aucun secret dévoilé, §12), D1 (rien n'exige un autre joueur), DEC-076 (bouton « Quêtes » sur le bord gauche, style Carnet d'Émile), relecture Gemini (contenu du lancement seulement, réclamation automatique avant le reset, PLAN_ULTRA U5).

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

## 2. Ouverture et paliers

**Ouverture du tableau des quêtes** (proposition, voir question 1) : quand le chapitre 1 est fini **et** que la station a été ouverte **25 minutes au total** (`stats.openSeconds >= 1500`). Avant, le bouton « Quêtes » n'existe pas ou montre « Bientôt ». Cela respecte GDD §10.7 sans toucher aux primes du Réveil. Le premier tirage a lieu à l'ouverture (même en milieu de journée UTC).

**Paliers** (lus au moment du tirage, sur `stats.skiersWelcomed`, déjà sauvegardé) :

| Palier | Condition | Moment (joueur central) | Station typique |
|---|---|---|---|
| **P1** « La station renaît » | moins de 1 000 clients accueillis | ≈ 25 à 40 min | guichet, location, buvette, téléski, télésiège d'Émile, dameuse |
| **P2** « La station grandit » | 1 000 à 5 999 clients | ≈ 40 min à 2 h 40 | + village, Guide des Neiges, école, bar d'altitude, cabane |
| **P3** « Grande station » | 6 000 clients et plus | après ≈ 2 h 40 | + hôtel, grand chalet, agrandissements |

**Durée visée** (temps de jeu actif pour finir la quête) : quotidienne Facile ≈ 5 min, Moyen ≈ 15 min, Difficile ≈ 30 à 40 min ; hebdomadaire Facile ≈ 1 h cumulée dans la semaine, Moyen ≈ 2 h, Difficile ≈ 3 à 4 h.

**Les objectifs chiffrés ci-dessous sont des propositions narratives** calées sur les repères connus (1 000e client vers 40 min, 6 000e vers 2 h 42, ≈ 120 arrivées par minute à 3 h, nuit de 5 min toutes les 20 min, 50 chocolats vers 17 min). **Le game-economy-designer les recale par simulation** avant tout code ; « — » = quête non tirée à ce palier.

**Objectif dynamique** (quêtes d'argent) : `objectif` = *k* minutes du **revenu de référence** du joueur (celui du cadeau du jour et du hors-ligne), arrondi à 10 € ; fixé au tirage, affiché en euros. *k* proposé dans le tableau, à valider.

---

## 3. Quêtes quotidiennes (tableau de Léa)

Léa épingle chaque matin « les demandes du jour » sur le tableau du guichet (habillage, §5). 27 quêtes : 9 Facile, 9 Moyen, 9 Difficile.

| Id | Diff. | Texte affiché | `evenement` | Ce que le serveur compte | Objectif P1 / P2 / P3 | Disponible quand | Récompense |
|---|---|---|---|---|---|---|---|
| QJ01 | Facile | Accueille {n} skieurs | `SkierWelcomed` | +1 à chaque arrivée comptée dans `stats.skiersWelcomed` (VisitorService) | 100 / 250 / 600 | socle | à fixer par game-economy-designer |
| QJ02 | Facile | Sers {n} chocolats chauds | `ChocolateServed` | +1 à chaque tasse comptée dans `stats.chocolatesServed` | 15 / 40 / 80 | socle (buvette restaurée au Réveil) | à fixer par game-economy-designer |
| QJ03 | Facile | Encaisse {n} forfaits toi-même | `TicketServedByHand` | +1 à chaque encaissement validé par CounterService (Remote `CounterServe`, vrai client au comptoir) | 10 / 15 / 20 | socle ; **à vérifier** : le joueur peut encore encaisser après l'embauche de Léa | à fixer par game-economy-designer |
| QJ04 | Facile | Achète {n} améliorations | `UpgradeBought` | +1 par pastille achetée (UpgradeService) ; −1 si elle est remboursée par une démolition le même jour | 2 / 3 / 3 | socle, s'il reste au moins {n} pastilles achetables | à fixer par game-economy-designer |
| QJ05 | Facile | Dame une piste cette nuit | `GroomPassDone` | +1 par passage terminé (GroomerService) qui a fait monter la neige de la piste (piste pas déjà « Damée ») | 1 / 1 / 1 | socle (garage et dameuse achetés au Réveil) | à fixer par game-economy-designer |
| QJ06 | Facile | Pose {n} décorations | `DecorPlaced` | +1 par décoration neuve encore en place 2 min après sa pose (ConstructionService) ; une décoration sortie du coffre de la cabane ne compte pas | 3 / 4 / 5 | socle | à fixer par game-economy-designer |
| QJ07 | Facile | Lance le Coup de feu au guichet | `RushStarted` | +1 par activation acceptée de `BoostActivate("Rush")` (BoostService) | 1 / 2 / 2 | socle | à fixer par game-economy-designer |
| QJ08 | Facile | Bois le chocolat d'Émile dans ta cabane | `CabinChocolate` | +1 quand TreehouseService offre le chocolat du jour (entrée dans la cabane finie) | 1 / 1 / 1 | cabane finie | à fixer par game-economy-designer |
| QJ09 | Facile | Améliore ta dameuse | `GroomerUpgradeBought` | +1 par pastille du garage achetée (dameuse améliorable, DEC-085) | 1 / 1 / 1 | il reste une pastille de dameuse ouverte | à fixer par game-economy-designer |
| QJ10 | Moyen | Accueille {n} skieurs de nuit | `NightSkierWelcomed` | +1 par arrivée pendant la phase « Night » du cycle (même horloge que `StoryFacts.Night`) | 40 / 100 / 250 | socle | à fixer par game-economy-designer |
| QJ11 | Moyen | Loue {n} paires de skis | `RentalServed` | +1 par vente de la location (VisitorService) | 30 / 60 / 150 | socle | à fixer par game-economy-designer |
| QJ12 | Moyen | Dame {n} pistes | `GroomPassDone` | comme QJ05 | 2 / 3 / 4 | socle ; au moins 2 pistes tracées | à fixer par game-economy-designer |
| QJ13 | Moyen | Construis {n} plaques | `PadBought` | +1 par plaque achetée, quelle qu'elle soit (Réveil, apparence, village, chalet, étape V1) ; jamais une plaque gratuite | 2 / 2 / 3 | il reste au moins {n} plaques ouvertes | à fixer par game-economy-designer |
| QJ14 | Moyen | Accueille {n} skieurs pendant une Fête | `PartySkierWelcomed` | +1 par arrivée pendant une Fête (`boosts.partyEndsAt > now`) | 60 / 150 / 400 | au moins 1 Fête en stock au tirage | à fixer par game-economy-designer |
| QJ15 | Moyen | Accueille {n} élèves à l'école de ski | `SchoolPupil` | +1 par élève accueilli à l'école (V1Service, `SchoolEnv`) | — / 40 / 100 | école, étape 1 posée | à fixer par game-economy-designer |
| QJ16 | Moyen | Fais vivre le village : {n} clients | `VillageSale` | +1 par achat d'un client dans un commerce du village (boutiques, café, restaurant, patinoire) | — / 50 / 150 | village ouvert et au moins 1 commerce construit | à fixer par game-economy-designer |
| QJ17 | Moyen | Répare une panne | `BreakdownFixed` | +1 par panne réparée sur place (pannes DEC-071 point 4) | 1 / 1 / 1 | pannes en jeu (phase U4) | à fixer par game-economy-designer |
| QJ18 | Moyen | Termine {n} descentes chronométrées | `RaceFinished` | +1 par course finie (portes et arrivée détectées par le serveur ; abandon après 3 min = rien) | 2 / 3 / 3 | courses en jeu (MàJ 2) et skis du joueur | à fixer par game-economy-designer |
| QJ19 | Difficile | Accueille {n} skieurs | `SkierWelcomed` | comme QJ01 | 600 / 2 000 / 5 000 | socle | à fixer par game-economy-designer |
| QJ20 | Difficile | Gagne {n} € auprès de tes clients | `CustomerCents` | + montant crédité avec la raison `Customer` seulement (ni prime, ni remboursement, ni debug) ; compté en centimes | dynamique, *k* = 25 min | socle | à fixer par game-economy-designer |
| QJ21 | Difficile | Reçois la visite du Guide des Neiges | `GuideVisitDone` | +1 à la fin d'une visite de l'inspecteur (GuideService), quelle que soit la note | 1 / 1 / 1 | Guide des Neiges en jeu (lot V1-G) | à fixer par game-economy-designer |
| QJ22 | Difficile | Construis {n} étapes du village | `VillagePadBought` | +1 par plaque du village achetée (VillageService) | — / 2 / 3 | village ouvert et au moins {n} plaques restantes | à fixer par game-economy-designer |
| QJ23 | Difficile | Ajoute un bloc au grand chalet | `ChaletBlockBought` | +1 par bloc acheté (SummitService) | — / 1 / 1 | site du sommet découvert et un bloc restant | à fixer par game-economy-designer |
| QJ24 | Difficile | Dame une piste à la perfection | `PerfectGroom` | +1 par passage qui finit avec la neige moyenne de la piste à 95 ou plus | — / 1 / 2 | au moins une pastille « Largeur damée » achetée (**à vérifier** par l'économie : 95 atteignable ?) | à fixer par game-economy-designer |
| QJ25 | Difficile | Exauce un visiteur légendaire | `VipSatisfied` | +1 quand un visiteur légendaire repart satisfait (`docs/narrative/CLIENTS_VIP_V2.md`) | — / 1 / 1 | visiteurs légendaires en jeu (MàJ 2) | à fixer par game-economy-designer |
| QJ26 | Difficile | Fais dormir {n} clients à l'hôtel | `HotelNight` | +1 par nuit payée à l'aube (hôtel, CONTENU_V1 §3.5) | — / — / 40 | hôtel fini | à fixer par game-economy-designer |
| QJ27 | Difficile | Accueille {n} skieurs pendant une Fête | `PartySkierWelcomed` | comme QJ14 | 250 / 600 / 1 500 | au moins 2 Fêtes en stock au tirage | à fixer par game-economy-designer |

Socle par difficulté : Facile QJ01 à QJ07 ; Moyen QJ10 à QJ12 (et QJ13 presque toujours) ; Difficile QJ19, QJ20.

---

## 4. Quêtes hebdomadaires (carnet de la semaine de Marcel)

Marcel note chaque lundi « les grands travaux de la semaine » dans son carnet (habillage, §5). 15 quêtes : 5 par difficulté. La progression se cumule sur toutes les sessions de la semaine.

| Id | Diff. | Texte affiché | `evenement` | Ce que le serveur compte | Objectif P1 / P2 / P3 | Disponible quand | Récompense |
|---|---|---|---|---|---|---|---|
| QH01 | Facile | Accueille {n} skieurs cette semaine | `SkierWelcomed` | comme QJ01 | 2 000 / 6 000 / 20 000 | socle | à fixer par game-economy-designer |
| QH02 | Facile | Sers {n} chocolats chauds | `ChocolateServed` | comme QJ02 | 150 / 400 / 1 000 | socle | à fixer par game-economy-designer |
| QH03 | Facile | Dame {n} pistes | `GroomPassDone` | comme QJ05 | 6 / 10 / 15 | socle | à fixer par game-economy-designer |
| QH04 | Facile | Achète {n} améliorations | `UpgradeBought` | comme QJ04 | 8 / 12 / 15 | socle, s'il reste au moins {n} pastilles | à fixer par game-economy-designer |
| QH05 | Facile | Bois le chocolat d'Émile {n} jours | `CabinChocolate` | comme QJ08 (1 par jour UTC au plus, par construction) | 3 / 3 / 3 | cabane finie | à fixer par game-economy-designer |
| QH06 | Moyen | Lance {n} Fêtes | `PartyStarted` | +1 par Fête lancée (BoostService) | 3 / 4 / 5 | socle (le cadeau du jour et l'arbre en donnent) | à fixer par game-economy-designer |
| QH07 | Moyen | Accueille {n} skieurs de nuit | `NightSkierWelcomed` | comme QJ10 | 400 / 1 200 / 3 000 | socle | à fixer par game-economy-designer |
| QH08 | Moyen | Gagne {n} € auprès de tes clients | `CustomerCents` | comme QJ20 | dynamique, *k* = 90 min | socle | à fixer par game-economy-designer |
| QH09 | Moyen | Reçois {n} visites du Guide des Neiges | `GuideVisitDone` | comme QJ21 | — / 3 / 3 | Guide des Neiges en jeu | à fixer par game-economy-designer |
| QH10 | Moyen | Répare {n} pannes | `BreakdownFixed` | comme QJ17 | 3 / 4 / 4 | pannes en jeu (U4) | à fixer par game-economy-designer |
| QH11 | Difficile | Gagne {n} € auprès de tes clients | `CustomerCents` | comme QJ20 | dynamique, *k* = 180 min | socle | à fixer par game-economy-designer |
| QH12 | Difficile | Accueille {n} skieurs pendant les Fêtes | `PartySkierWelcomed` | comme QJ14 | 800 / 2 500 / 6 000 | socle | à fixer par game-economy-designer |
| QH13 | Difficile | Construis {n} étapes de grands bâtiments | `BigStepBought` | +1 par étape achetée d'un grand bâtiment : village, grand chalet, école, bar d'altitude, cabane, hôtel, Embellir | — / 5 / 6 | au moins {n} étapes restantes | à fixer par game-economy-designer |
| QH14 | Difficile | Dame {n} pistes à la perfection | `PerfectGroom` | comme QJ24 | — / 4 / 6 | comme QJ24 | à fixer par game-economy-designer |
| QH15 | Difficile | Exauce {n} visiteurs légendaires | `VipSatisfied` | comme QJ25 | — / 3 / 4 | visiteurs légendaires en jeu (MàJ 2) | à fixer par game-economy-designer |

Socle par difficulté : Facile QH01 à QH04 ; Moyen QH06 à QH08 ; Difficile QH11, QH12.

**Pas dans le catalogue** (écarté) : snowboard, parapente, motoneige du joueur, pêche, observatoire, piste noire avant U3 (absents du lancement, relecture Gemini) ; « Ouvre un coffre », « Achète en boutique » (principe 1) ; « Joue avec un ami » (D1) ; « Connecte-toi N jours » (pression de présence, contraire au ton de la bible) ; « Atteins N étoiles » (déjà des objectifs à prime, et impossible une fois atteint).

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
| `Quests.<Id>` | le texte du tableau ci-dessus (une clé par quête, `{n}` remplacé par l'interface) |

Petites répliques à la fin d'une quête (une au hasard, affichée 4 s dans la bulle du HUD, jamais pendant une pose ni un menu) :

| Léa (quotidiennes) | Marcel (hebdomadaires) |
|---|---|
| « Et hop ! Une de moins sur le tableau ! » | « Hum. Du beau travail, ça. » |
| « Mamie Jo serait fière de toi ! » | « Émile aurait souri, je te le dis. » |
| « Suivant ! Enfin… la quête suivante ! » | « Ho là ! Toute la vallée en parle. » |
| « Les clients ont adoré, je te jure ! » | « Une semaine bien remplie. Repose tes skis. » |

PS5 : le panneau s'ouvre par son bouton du bord gauche (DEC-076) ; Croix récupère, Rond ferme ; une quête finie fait un « ding » + vibration légère (réglable, DEC-020).

---

## 6. Demandes aux autres agents

**lead-luau-developer** (QueteService à adapter, sans DataStore, dans la sauvegarde existante) :
1. Ne pas sauvegarder `texte` dans l'état du joueur : garder `id`, `objectif`, `progression`, `terminee`, `reclamee` ; le texte vient de `Strings.Quests.<Id>` (traduisible, moins d'octets, DEC-065).
2. Ajouter à chaque définition un champ `disponible` (condition lue par le serveur au tirage, colonne « Disponible quand ») et `objectifs = { P1, P2, P3 }` (ou `dynamiqueMinutes`) ; calculer `objectif` au tirage. Garder l'`assert` du tirage, mais avec au moins 2 quêtes socle par case il ne doit jamais sauter.
3. Réclamation automatique au reset des quêtes finies non réclamées (relecture Gemini, PLAN_ULTRA U5), avec le message `Quests.AutoClaimed`.
4. Émettre les événements de la colonne `evenement` depuis les services qui valident déjà l'action (liste : `SkierWelcomed`, `NightSkierWelcomed`, `PartySkierWelcomed`, `ChocolateServed`, `TicketServedByHand`, `RentalServed`, `UpgradeBought`, `GroomerUpgradeBought`, `GroomPassDone`, `PerfectGroom`, `DecorPlaced`, `RushStarted`, `PartyStarted`, `CabinChocolate`, `PadBought`, `VillagePadBought`, `ChaletBlockBought`, `BigStepBought`, `SchoolPupil`, `VillageSale`, `HotelNight`, `GuideVisitDone`, `BreakdownFixed`, `RaceFinished`, `VipSatisfied`, `CustomerCents`). Les garde-fous de la colonne « Ce que le serveur compte » (décoration gardée 2 min, remboursement qui retire 1, passage utile de la dameuse) empêchent la boucle poser / démolir.
5. Ouvrir le tableau selon §2 (chapitre 1 fini et `openSeconds >= 1500`).

**game-economy-designer** : recaler les objectifs P1 / P2 / P3 et les *k* des quêtes d'argent par simulation ; fixer `recompense` (`xp`, `cles`, `centimes`) dans le respect de D11 (au plus ≈ 10 min de revenu du moment, relecture Gemini) et du plafond des bonus ; dire si la neige 95 (QJ24, QH14) est atteignable sans l'arbre.

**ui-ux** : panneau Quêtes (deux onglets, portrait de Léa et de Marcel, compte à rebours, barre de progression « 37 / 100 »), clés du §5, jeton `{interagir}`.

---

## 7. Questions ouvertes pour le créateur

1. **Quand s'ouvre le tableau des quêtes ?** Recommandation : après le chapitre 1 et 25 min de station ouverte (≈ 25 min de jeu), pour ne pas mélanger quêtes et premiers achats, et pour respecter la règle « aucune prime nouvelle avant 25 min ».
2. **Léa donne les quêtes du jour et Marcel celles de la semaine ?** Recommandation : oui ; ce sont les deux visages que le joueur connaît déjà, et cela n'ajoute aucun modèle.
3. **Relancer une quête qui ne plaît pas ?** Recommandation : oui, **une relance gratuite par jour** (quotidiennes seulement), jamais payante en Robux.
4. **Aucune quête liée à la boutique ni aux coffres ?** Recommandation : oui, aucune : les quêtes poussent à jouer la station, la boutique reste un plaisir à part.
