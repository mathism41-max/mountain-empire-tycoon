# GDD court — Mountain Empire Tycoon (prototype D3)

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-06 · Statut : **v1.2 proposée** (v1.1 : économie D11 validée par le propriétaire, DEC-014 ; v1.2 : longueurs réelles de la greybox, valeurs provisoires du jalon 5 validées, règle E4-03), à valider par le Studio Director
Cadre : `docs/Decisions.md` (D1 à D8, DEC-006, DEC-009 à DEC-016, dont **D11** : l'argent vient des clients) prime sur ce document. L'ancien modèle « station héritée à remettre en état » (`design/PHASE1_SPEC.md`, `ECONOMY_DESIGN.md`, en pause) est remplacé par celui-ci.
Simulation : `py -I tools/validation/economy_d3_sim.py` (exécutée le 2026-12-06 après la séparation des longueurs piste / téléski, tous les contrôles passent). Le script est désormais un **miroir exact du serveur** (`VisitorRules`) : il rejoue les 3 mesures Studio du jalon 5 au centime près (85,00 € / 275,00 € / 291,50 €, réputation 42,50 / 61,33 / 67,62).

## 1. Vision
Le joueur reçoit une vallée enneigée vierge au pied d'un grand massif et y bâtit sa station de ski, piste après piste.
Il trace, construit, regarde ses skieurs vivre, corrige ce qui coince et voit sa station grandir. Hiver permanent, monnaie affichée en euros (€, sans valeur réelle).
**Pilier dominant (D4) : construction + gestion.** Activités directes, exploration et multijoueur viennent en soutien.

## 2. Monde
- **Serveur partagé de 4 à 6 joueurs (D1)** : une vallée constructible par joueur, autour d'un massif commun (décor, exploration plus tard).
- **Rien n'exige un autre joueur** : la station se joue seul de bout en bout, même seul sur le serveur. Bouton « Jouer seul » (serveur privé) en alpha.
- **Terrain fixe, fait main (D2)** : chaque vallée a un couloir de piste, un couloir de remontée et une zone constructible au bas (front de neige), délimités en jeu.
- **Sauvegarde** : seuls les objets du joueur (tracé de piste, gares, bâtiments, décorations) et ses valeurs sont sauvegardés, jamais le terrain.

## 3. Périmètre du prototype (D3)
**Dedans** : 1 piste tracée par le joueur dans le couloir autorisé ; 1 téléski (2 gares, pylônes automatiques) ; 1 location ; 1 café ; 3 décorations ; ~15 visiteurs visibles ; réputation simple ; construction de base (placer, pivoter, démolir) ; objectifs guidés (une ligne) ; sauvegarde ; manette PS5 d'abord.
**Hors prototype** (backlog, rien de supprimé) : hôtel, employés, météo et cycle jour/nuit (beau temps de jour fixe), chalets (D9), boutique Robux, coffres, visites entre vallées et collaborateur (D8), « Jouer seul » (alpha), gains hors ligne (taux 0 jusqu'à l'alpha, DEC-011 et DEC-013), dameuse (phase 2 selon DEC-013, hors économie D3 : rien n'est chiffré ici), autres bonus D11 (Guide des Neiges, courses, cadeaux, retour, saisons, bonnes surprises, multiplicateurs), ski et luge du joueur, 2e piste, télésiège et autres remontées, usure et damage des pistes, réglage des prix, Mountain Pulse, habitués nommés, annuler/rétablir (remplacé par la démolition remboursée), aide de la commune (supprimée : D11 interdit tout revenu continu sans clients), routes, façades et couleurs, spécialisations, événements, tutoriel narratif.

## 4. Boucles
**Boucle courte (1 à 3 min)** : un problème se voit dans la vallée (visiteurs qui repartent, file au téléski, bulle « j'ai froid ») → le joueur agit (construit, améliore, décore, retrace) → l'effet est immédiat (pièces, sourires, file qui fond, €/min qui monte) → l'objectif suivant s'affiche avec son prix et le temps estimé.

**Sensation de jeu (DEC-020)** : chaque action doit faire plaisir. Chaque pose, achat, amélioration, prime et palier donne un retour **visuel + sonore + vibration manette** (HapticService, réglable et désactivable dans les Paramètres). Il y a **toujours une prochaine chose à faire**, visible à l'écran : objectif suivant, problème lisible dans la vallée, prix et temps estimé. Les sons sont courts et agréables, originaux ou tirés de la bibliothèque gratuite de Roblox (aucun fournisseur payant, import par le propriétaire). Collisions et gravité ne doivent jamais gêner : visiteurs sans physique, objets ancrés, collision de l'avatar testée à chaque porte.

**Session type des 10 premières minutes** (temps issus de la simulation, parcours conseillé, **greybox de référence vérifiée en jeu** : piste ≈ 315,8 m bleue = 71,60 €, téléski ≈ 290 m ; montée 73 s, descente 40 s, bonus de piste +7) :

| Temps | Ce qui se passe | Action du joueur | Satisfaction |
|---|---|---|---|
| 0:00–0:10 | Arrivée dans sa vallée vide, solde 180,00 € | Lit l'objectif « Trace ta piste » | Panorama du massif |
| 0:10–0:50 | Tracé point par point, prix affiché en direct | Pose 3 à 10 points, valide | **10–60 s** : fanions posés, piste peinte, couleur annoncée ; **1er achat à 0:50** (71,60 €) + prime 5 € |
| 0:50–1:30 | Placement des 2 gares | Place le téléski (100 €) | **Ouverture à 1:30** (cloche, perches qui tournent) + prime 10 € ; solde 23,40 € |
| 1:30–4:36 | Premiers skieurs : +5 € à la gare ; 1 sur 2 repart avec la bulle « Pas de skis à louer ! » ; ~10 €/min | Observe, lit l'objectif « construis la location (45 €) » | Pièces à chaque forfait ; problème lisible |
| 4:36 | Location construite + prime 15 € | Place la location | Plus personne ne repart : revenu ×2 (10 → 18–26 €/min) |
| 4:36–8:24 | Bulles « J'ai froid, un chocolat ? », solde qui monte | Épargne pour le café (100 €) | Visiteurs qui sourient à la location |
| 8:24 | Café construit + prime 30 € : **les 4 éléments sont financés** | Place le café, puis 2 sapins et un banc (8:29–8:39) | Chocolats servis ; **1re bulle « Super piste ! » à 8:46** (60 + piste 7 + 3 décorations = 70) |
| 8:00–9:49 | La réputation monte (43 → 50), une file de 2 se forme au téléski | Regarde la file, voit l'objectif suivant | Nouveau problème lisible |
| 9:49 | **Palier 1 étoile** + décoration offerte + prime 40 € | Place le cadeau | Palier ; objectif « Fais fondre la file : améliore le téléski (150 €) » ; 1re bulle « Trop d'attente… » à 10:40 ; amélioration à 11:18 (+ prime 40 €) |

Solde en fin de minute : 113,40 ; 23,40 ; 33,40 ; 43,40 ; 31,40 ; 52,40 ; 70,40 ; 96,40 ; 45,40 ; 115,40 €. Gagné en 10 min : **163 € auprès des clients + 100 € de primes** (primes 38 %).
Au-delà (simulation, 40 min) : téléski niv. 2 à 11:18, café niv. 2 à 13:15, 2 étoiles à 13:36, location niv. 2 à 14:56, 3 étoiles à 17:14, 50 chocolats à 20:29, 100 skieurs à 23:46. Tout le contenu du prototype est acheté vers 15 min ; ensuite le joueur décore et vise les étoiles (limite assumée du périmètre D3).

**Écart avec la v1.1 (modèle « téléski = piste = 250 m »)**, même plan d'achats, valeurs inchangées :

| Repère | v1.1 (250 / 250 m) | v1.2 (316 / 290 m) | Écart |
|---|---|---|---|
| Prix de la piste ; solde à l'ouverture | 65,00 € ; 30,00 € | 71,60 € ; 23,40 € | +6,60 € |
| Location (fin de la phase « sans location ») | 3:28 | 4:36 | +1:08 |
| 4 éléments financés | 7:16 | 8:24 | +1:08 (cible 7–10 min tenue) |
| Palier 1 étoile | 8:56 | 9:49 | +0:53 (reste dans les 10 min) |
| 1re bulle « Trop d'attente… » | 8:07 | 10:40 | +2:33 |
| Amélioration du téléski | 10:13 | 11:18 | +1:05 |
| Gagné en 10 min (clients + primes) | 189 + 100 € | 163 + 100 € | −26 € |
| Clients cumulés à 25 min | 859,50 € | 826,50 € | −4 % |

Cause : la piste plus longue coûte 6,60 € de plus (le joueur attend la location 1 min de plus, à ~10 €/min) ; la montée plus longue retarde le premier forfait et la remise en file. **Aucune valeur n'est changée** : tous les contrôles passent, la session reste dans ses cibles. Levier connu si le playtest juge la phase « sans location » trop longue (3 min 06 s) : location à 40 € → location 4:02, 4 éléments 7:51, amélioration 10:43 (simulé, non retenu).

**Le téléski niv. 1 est le « problème lisible » voulu** (question du jalon 5). Capacité : une perche toutes les 9 s = 6,7 montées/min, soit **3,3 skieurs/min** pour 2 descentes ; arrivées : 3,6/min à réputation 40, 4,0 à 50, 4,6 à 65, 5,2 à 80. Sans location, la moitié des arrivées repart (1,8/min) : pas de file. Avec la location, les arrivées dépassent la capacité : la file grandit (2 dès 8 min) puis l'attente coûte de la satisfaction. Le niv. 2 (5 s : 6 skieurs/min) absorbe toutes les réputations du prototype (file ≤ 1 ensuite). Joueur qui **n'améliore jamais** (simulé 40 min) : 1 étoile à 9:49 et 2 étoiles à 12:55 quand même, puis la file monte à 25 (affichée en priorité), la réputation redescend de 72 à 54 et se stabilise : c'est une autorégulation lisible, jamais un blocage, et l'objectif affiché dit quoi faire.

## 5. Règles des éléments
**Règles communes** : le serveur valide tout (zone, chevauchement, fonds, distance) et lit les prix dans la Config ; le client n'envoie que des intentions. Pas de temps de construction (pose immédiate + animation de 2 à 3 s). **Démolir rembourse 100 % du prix payé** (améliorations comprises) ; un objet offert (palier de réputation) rembourse 0 €. Location, café et décorations se débloquent **à l'ouverture**.

**Changement de prix et remboursement (règle E4-03, validée le 2026-12-06)** : le remboursement d'un objet déjà posé est **le prix réellement payé, enregistré à l'achat** (`paid`), quelle que soit l'évolution de la Config. **Une baisse de prix ne réduit jamais un remboursement dû ; une hausse ne l'augmente pas.** La borne anti-corruption de `paid` (QA E3-04) ne suit donc jamais le prix actuel : elle est un **plafond historique par genre** qui ne peut que monter (`Economy.RefundCeilings`, §6), et la borne appliquée vaut `max(plafond historique, prix complet actuel)`. Au-delà, `paid` est ramené à la borne (anomalie `paidClamped`, cas d'une sauvegarde corrompue seulement). Conséquence assumée : après une baisse de prix, un joueur qui démolit puis reconstruit gagne une fois la différence (c'est son propre argent) ; la prime d'objectif n'est jamais repayée.

**Monnaie (D11)** : euros et centimes, affichés « 148,00 € ». **Proposition : stocker le solde en centimes entiers** (aujourd'hui des euros entiers) : le chocolat viennois à 2,50 € et la piste à 0,10 €/m en ont besoin dès le prototype, et la migration ne coûte presque rien tant que la persistance réelle n'est pas en service. Toutes les valeurs ci-dessous sont des montants exacts en centimes.

**D'où vient l'argent (D11)** : uniquement des clients (forfait, location, chocolat chaud) et des primes d'objectif ponctuelles. **Aucun revenu continu sans clients** (l'aide de la commune est supprimée) ; station fermée = 0 € ; gains hors ligne = 0 jusqu'à l'alpha.

| Élément | Coût | Règle | Effet |
|---|---|---|---|
| Piste | 40 € + 0,10 €/m (longueur arrondie au mètre supérieur) : 55 à 80 € | 3 à 10 points dans le couloir, 150 à 400 m, chaque segment descend ; départ à ≤ 30 m de la gare amont, arrivée à ≤ 30 m de la gare aval. Retracer = démolir + retracer | Couleur affichée selon la pente moyenne (verte < 15 %, bleue 15–25 %, rouge 25–40 %, noire > 40 %), sans effet en prototype ; bonus de satisfaction selon la longueur |
| Téléski | 100 € ; niv. 2 : 150 € | Ligne droite dans le couloir de remontée, 150 à 350 m, pylônes tous les ~40 m | Vitesse 4 m/s ; une perche toutes les 9 s (niv. 1) ou 5 s (niv. 2). Forfait débutant 5,00 € payé au 1er passage à la gare aval |
| Location | 45 € ; niv. 2 : 120 € | Zone constructible du bas | Service 10 s (6 s au niv. 2) ; 3,00 € par location ; niv. 2 : +5 de satisfaction |
| Café | 100 € ; niv. 2 : 100 € | Zone constructible du bas | Service 8 s (5 s au niv. 2) ; chocolat chaud 2,00 € (chocolat viennois 2,50 € au niv. 2) |
| Décorations | Sapin 3 €, banc 5 €, lampadaire 8 € | Partout dans la zone constructible, pivot de 15° | +1 de satisfaction chacune, plafond +10 |

**Station ouverte** quand la piste est valide et reliée au téléski. Fermée = aucun visiteur.

**Cycle visiteur** : arrivée à pied (20 s) → location si besoin (1 visiteur sur 2 arrive sans matériel ; sans location, il repart aussitôt avec une bulle) → forfait à la gare aval → file → montée → descente (2 descentes) → café (s'il existe et si la file y est < 6) → départ (15 s).
- **Arrivées** : (2 + 0,04 × réputation) visiteurs/min, seulement station ouverte.
- **Affichage** : 40 visiteurs simulés au plus par vallée, **15 PNJ visibles au plus**, choisis en priorité dans la file du téléski, puis location et café, puis piste. Le client n'affiche que les PNJ de la vallée où il se trouve.
- **Satisfaction** (0–100), calculée au départ : 60 + bonus piste (0 à +10, de 150 m à 400 m) + décorations (+1 chacune, max +10) + café (+10, +15 au niv. 2 ; −5 si pas de café ou file trop longue) + location niv. 2 (+5) − attente au téléski (−1 par 3 s au-delà de 30 s cumulées, max −40). Visiteur reparti faute de location : 30.
- **Réputation** (0–100, départ 40, sauvegardée) : à chaque départ, réputation += (satisfaction − réputation) × 0,05. Paliers 50 / 65 / 80 : une étoile + une décoration offerte. **Un palier récompense, il ne bloque jamais rien.**
- **Étoiles jamais perdues (validé)** : une étoile est le meilleur palier atteint ; la réputation, elle, peut redescendre et s'affiche en direct à côté (« ★★☆ · Réputation 54 »). Retomber sous un palier ne retire ni étoile, ni cadeau, ni prime, et le repasser ne redonne rien.
- **Cadeau de palier (validé)** : **1 décoration offerte par étoile**, la prochaine décoration posée, au choix du joueur (sapin, banc ou lampadaire), marquée « offerte » (remboursement 0 €) ; les cadeaux en attente ne périment jamais. Valeur symbolique (3 à 8 €, moins d'une minute de revenu) mais visible dans la vallée ; aucun gain d'argent possible (rembourse 0 €).
- **Bulles lisibles en jeu** (pas seulement dans un menu) : « Pas de skis à louer ! », « J'ai froid, un chocolat ? », « Trop d'attente… », « Super piste ! ».
- **Seuil de « Super piste ! » = 70 (validé)** : la bulle s'affiche pendant la dernière descente si la satisfaction prévue (sans le café) atteint 70. Elle est **méritée** : 60 + piste de référence (+7) = 67, il faut donc au moins 3 décorations, une piste plus longue, ou la location niv. 2 ; elle disparaît quand l'attente au téléski coûte des points. Simulation : 0 % des descentes avant 5 min, 1re bulle à 8:46 (juste après les 3 décorations), 100 % après 10 min station améliorée, 0 % de 15 à 25 min si le téléski n'est jamais amélioré. Écartés : 65 (bulle dès 5:12 sans rien faire), 75 (pas de bulle avant 13:39, hors des 10 premières minutes).
- **Figurants affichés** (décision D3 du propriétaire : ~15 visibles) : **15 au plus sur tous les appareils** ; **10 seulement sur tactile en qualité graphique basse** (réglage 1 à 3), mesure de performance mobile à faire par le QA. La file du téléski reste prioritaire : même avec 10 figurants, une file se voit toujours.

**Objectifs guidés et primes (D11, audit idée 5)** : une seule ligne affichée, le premier objectif non réussi de la liste. Chaque objectif est validé **dès que sa condition est remplie, dans n'importe quel ordre** (même s'il n'est pas affiché), verse sa prime une seule fois par sauvegarde (démolir puis reconstruire ne repaie pas) et s'annonce en jeu (son, pièces, texte « +15,00 € »).

| # | Texte affiché | Condition | Prime | Atteint (parcours conseillé) | Prime en minutes de revenu clients |
|---|---|---|---|---|---|
| 1 | Trace ta piste | piste valide posée | 5 € | 0:50 | — (avant le 1er client) |
| 2 | Installe le téléski et ouvre ta station | station ouverte | 10 € | 1:30 | ≈ 1 min du revenu qui suit |
| 3 | Plus personne ne repart : construis la location | location posée | 15 € | 3:28 | 2,0 |
| 4 | Réchauffe tes skieurs : construis le café | café posé | 30 € | 7:16 | 1,2 |
| 5 | Atteins 1 étoile de réputation | réputation ≥ 50 | 40 € | 8:56 | 1,2 |
| 6 | Fais fondre la file : améliore le téléski | téléski niv. 2 | 40 € | 10:13 | 1,2 |
| 7 | Sers 50 chocolats chauds | 50 chocolats servis depuis la création | 50 € | 19:05 | 1,1 |
| 8 | Atteins 2 étoiles de réputation | réputation ≥ 65 | 60 € | 12:46 | 1,7 |
| 9 | Atteins 3 étoiles de réputation | réputation ≥ 80 | 80 € | 17:17 | 1,8 |
| 10 | Accueille 100 skieurs | 100 arrivées depuis la création | 90 € | 23:34 | 2,0 |

- **Taille** : 1 à 2 min de revenu clients pendant le tutoriel (objectifs toutes les 1 à 4 min), 2 min ensuite. Une prime de « quelques minutes » à chaque objectif rapproché ferait des primes la majorité des revenus : compromis retenu pour que D11 reste vraie (primes = **35 % des revenus à 10 min, 33 % à 25 min, 21 % à 40 min**). En alpha, quand les objectifs seront espacés de 5 min ou plus, les primes pourront monter à 2–3 min.
- **Anti-exploitation** : aucun objectif ne récompense un achat bon marché et répétable. Un objectif « 5 puis 10 décorations » a été testé puis retiré : « 10 sapins dès l'ouverture » (30 €) décrochait la prime de 50 € et battait le parcours conseillé en vitesse et en revenus (6:09 et 912 € de clients à 25 min, contre 7:16 et 860 €). Remplacé par « Sers 50 chocolats chauds », limité par le flux de clients ; la ruée sur les décorations n'est plus dominante (10:30, 763 €) et reste sous contrôle dans la simulation.

**Aucun blocage sans aide continue (démonstration, vérifiée en simulation)** :
1. Le solde de départ (180 €) couvre exactement la piste la plus longue + le téléski (80 + 100 €) : on peut toujours ouvrir.
2. Acheter ne détruit pas de valeur (remboursement 100 %) et les objets offerts remboursent 0 € : la **valeur nette** (solde + remboursements possibles) ne baisse jamais et reste ≥ 180 €. Un joueur qui a tout dépensé puis démolit sa piste peut toujours rouvrir, en retraçant plus court ou en démolissant une décoration (scénario « retraçage 150 → 400 m à sec » : rouvre en 40 s).
3. Une fois ouverte, la station rapporte toujours, même sans rien acheter (passif : 10 €/min) ; une décoration (3 €) est abordable en moins d'une minute.
4. Les primes 1 et 2 tombent avant le premier client (15 €).
Si la nouvelle piste coûte plus que le solde, le serveur la refuse et l'interface affiche la piste la plus longue possible et rappelle que démolir rembourse.

**Sauvegarde** : solde (centimes), tracé de piste (points), gares du téléski, bâtiments (position, rotation, niveau, prix payé), décorations (avec un indicateur « offerte »), réputation, étoiles, objectifs réussis (ensemble d'identifiants, qui remplace l'« étape » unique), statistiques (dont skieurs accueillis). Les visiteurs ne sont pas sauvegardés (la vallée se repeuple à l'arrivée).

## 6. Valeurs chiffrées (proposition pour `src/shared/Config/Economy`, à reporter par le Lead Luau)
Montants en euros, à stocker en centimes entiers (ex. 5,00 € = 500).

| Clé proposée | Valeur | Clé proposée | Valeur |
|---|---|---|---|
| `StartingBalance` | 180 € | `Visitors.ArrivalBasePerMinute` / `ArrivalPerReputation` | 2 / 0,04 |
| `Slope.BaseCost` / `CostPerMeter` | 40 € / 0,10 € | `Visitors.MaxSimulated` / `MaxVisible` | 40 / 15 |
| `Slope.MinLength` / `MaxLength` | 150 m / 400 m | `Visitors.Descents` / `NoGearShare` | 2 / 0,5 |
| `Lift.Cost` / `Lift.Level2Cost` | 100 € / 150 € | `Visitors.WalkInSeconds` / `WalkOutSeconds` / `SkiSpeed` | 20 s / 15 s / 8 m/s |
| `Lift.SpeedMps` / `IntervalSeconds` | 4 / 9 s puis 5 s | `Prices.LiftPass` / `Rental` / `Cafe` (niv. 1 / 2) | 5,00 € / 3,00 € / 2,00 € puis 2,50 € |
| `Lift.MinLength` / `MaxLength` | 150 m / 350 m | `Satisfaction.Base` / `LostVisitor` / `MaxDecor` | 60 / 30 / +10 |
| `Rental.Cost` / `Level2Cost` / service | 45 € / 120 € / 10 s puis 6 s | `Satisfaction.CafeServed` / `NoCafe` / `Level2Bonus` | +10 / −5 / +5 |
| `Cafe.Cost` / `Level2Cost` / service | 100 € / 100 € / 8 s puis 5 s | `Satisfaction.WaitFreeSeconds` / `WaitStepSeconds` / `WaitMalusMax` | 30 s / 3 s / 40 |
| `Decor` (sapin / banc / lampadaire) | 3 / 5 / 8 € | `Reputation.Start` / `Smoothing` / `Stars` | 40 / 0,05 / 50, 65, 80 |
| `Objectives` (10 entrées, ordre = affichage) | primes 5, 10, 15, 30, 40, 40, 50, 60, 80, 90 € (§5) | `Cafe.QueueSkip` / `DemolishRefund` / `OfflineIncome.Rate` | 6 / 100 % (objet offert : 0) / **0** jusqu'à l'alpha |

Supprimé : `CommuneIncomePerMinute` (D11). Distances en mètres (conversion en studs par le Lead Luau). L'ancien `Economy.luau` de phase 1 (guichet, buvette, parking…) ne fait plus référence.

**Valeurs provisoires du jalon 5 : statut (revue Game & Economy du 2026-12-06)**

| Valeur (fichier, clé) | Valeur | Statut | Justification |
|---|---|---|---|
| Portée de construction (`Config/Limits.MaxBuildReach`) | 300 studs, à plat, pose seulement | **Validée (prototype)** | Depuis le front de neige (300 × 104), tout le front de neige et le bas de la piste et du téléski sont à portée : la boucle des 10 min se joue sans marcher. Ce n'est pas une barrière de sécurité (QA E3-06). À revoir au premier test manette si la caméra de construction s'éloigne du personnage. |
| Dénivelé minimal du téléski (`Config/World.LiftMinRise`) | 4 studs | **Validée (garde-fou technique)** | Refuse seulement un téléski plat ou inversé. Sur la greybox (versant ≈ 17 %), un téléski de 150 m monte toujours bien plus : la valeur ne contraint jamais un joueur normal. La vraie règle de jeu reste « chaque segment de piste descend ». |
| Échelle (`Config/World.StudsPerMeter`) | 1 m = 1 stud | **Validée pour l'économie**, visuel à confirmer par l'Art | Les longueurs de jeu (150–400 m) tiennent dans le versant de 400 m et toute l'économie est en mètres : changer l'échelle ne change aucun chiffre si la greybox est agrandie du même facteur. Point d'attention visuel : les figurants skient à 8 studs/s, moitié de la marche d'un avatar (16 studs/s). Simulé : `SkiSpeed` 16 m/s ne change presque rien (4 éléments 8:23 au lieu de 8:24, +0,8 % de revenu à 25 min) ; **ne pas le changer avant le playtest**, car cela invaliderait les mesures Studio du jalon 5. |
| Bulle « Super piste ! » (`Config/Economy.Visitors.HappyBubbleSatisfaction`) | 70 | **Validée** | Voir §5 (simulation 65 / 70 / 75). |
| Cadeau de palier (`Config/Economy.Reputation.GiftsPerStar`) | 1 | **Validée** | Voir §5. |
| Étoiles jamais perdues (code `VisitorRules.StarsFor`) | — | **Validée** | Voir §5 ; « un palier récompense, il ne bloque jamais rien ». |
| Figurants affichés (code client) | 15 partout ; 10 seulement sur tactile en qualité graphique basse (réglage 1 à 3) | **Validée (décision D3 du propriétaire : ~15 visibles)** | La file du téléski reste prioritaire, donc visible même à 10 ; mesure de performance mobile à faire par le QA. |

**Nouvelle clé proposée (règle E4-03, §5)** : `Config/Economy.RefundCeilings` (centimes), plafond historique du prix payé par genre, **valeurs qui ne peuvent que monter** (un test unitaire fige ces nombres et échoue si l'un baisse ; un `assert` au chargement vérifie que chaque plafond ≥ prix complet actuel) :

| Genre | Plafond | Calcul (prix les plus hauts jamais publiés) |
|---|---|---|
| `Slope` | 8 000 (80,00 €) | 40 € + 0,10 €/m × 400 m |
| `Lift` | 25 000 (250,00 €) | 100 € + niv. 2 150 € |
| `Rental` | 16 500 (165,00 €) | 45 € + 120 € |
| `Cafe` | 20 000 (200,00 €) | 100 € + 100 € |
| `Tree` / `Bench` / `Lamp` | 300 / 500 / 800 | 3 / 5 / 8 € |

**Avant / après le recalage D11 (même simulation, parcours conseillé, piste 250 m)** :

| Mesure | Avant (v1.0) | Après (v1.1, D11) |
|---|---|---|
| Solde de départ ; aide continue | 1 000 € ; 10 €/min | 180 € ; **aucune** |
| Forfait / location / boisson | 25 / 15 / 8 € | 5,00 / 3,00 / 2,00 € |
| Piste / téléski / location / café | 275–400 / 500 / 300 / 450 € | 55–80 / 100 / 45 / 100 € |
| Premier achat ; ouverture | 0:50 ; 1:30 | 0:50 ; 1:30 |
| 4 éléments financés | 7:50 | **7:16** |
| Attente max entre deux achats structurants | 3 min 48 s | 3 min 48 s |
| Revenu à 10 min | ~165 €/min | 32 €/min de clients |
| Gagné en 10 min / 25 min | — | 289 € / 1 280 € (dont primes 35 % / 33 %) |

**Résultats de la simulation (2026-12-06, v1.2 : piste 315,8 m, téléski 290 m)**, modèle déterministe au pas de 1 s, miroir exact de `VisitorRules`, temps d'action du joueur inclus (tracé 40 s, téléski 40 s, bâtiment 15 s) :
- Revenu clients : 0 avant l'ouverture, ~10 €/min sans location, 18–26 €/min avec, 30 €/min à 10 min (café), 41–54 €/min de 15 à 40 min. Une session rapporte **quelques centaines d'euros** (263 € en 10 min dont 100 € de primes ; 1 246,50 € en 25 min), conforme à l'ordre de grandeur « station abandonnée » de D11. Primes : 38 % des revenus à 10 min, 34 % à 25 min, 21 % à 40 min (seuil de contrôle 40 % : marge réduite, à surveiller si une prime est ajoutée).
- Variantes (4 éléments financés, téléski 290 m) : piste 150 m 6:08 ; piste 400 m 8:58 ; café avant location 11:51 ; joueur qui achète 8 décorations d'abord 13:07 ; 10 sapins d'abord 11:28 ; retraçage 150 → 400 m après avoir tout dépensé 11:15 (rouvre en 40 s) ; joueur passif : les clients rapportent encore 10 €/min. Solde jamais négatif, valeur nette jamais sous 180 €, au plus 29 s sans achat abordable : **aucun blocage**.
- Compromis D11 : sans aide continue, la phase « sans location » est la plus lente (3 min 06 s au parcours conseillé). Le joueur qui ignore la location attend 9 min entre téléski et café, le dépensier finit à 13:07 (seuil 14 min). Les deux ont toujours un achat possible et voient la bulle « Pas de skis à louer ! ».
- Déséquilibre connu, non corrigé : une piste courte est moins chère et rapporte un peu plus (+1,6 % de revenu clients sur 40 min pour 150 m contre 400 m, téléski fixe à 290 m ; +4 % dans l'ancien modèle). À traiter en alpha (clients attirés par la couleur ou la longueur de piste) ; sans effet sur le rythme du prototype.
- Pic de 24 visiteurs simulés pour 15 affichés (26 sans amélioration du téléski) : la sélection des PNJ visibles est nécessaire dès le prototype.

## 7. Entrées (D6 : PS5 d'abord, Input Action System)
Toutes les actions passent par l'Input Action System, avec un équivalent manette, clavier-souris et tactile. Touches PS5 proposées, à confirmer par l'UI/UX.

| Action | PS5 (proposé) | Action | PS5 (proposé) |
|---|---|---|---|
| Se déplacer / caméra | Stick gauche / stick droit | Pivoter l'objet (15°) | L1 / R1 |
| Interagir, valider, poser | Croix | Retirer le dernier point de piste | Carré |
| Annuler, retour | Rond | Terminer le tracé | Triangle (maintenu) |
| Ouvrir le menu Construire | Triangle | Démolir (avec confirmation) | Carré (maintenu) sur l'objet |
| Caméra de construction (vue de dessus) | Pavé tactile | Zoom en construction | L2 / R2 |

## 8. Critères d'acceptation du prototype
1. Un nouveau joueur arrive dans sa vallée avec 180,00 €, l'objectif « Trace ta piste » visible ; location, café et décorations sont grisés jusqu'à l'ouverture.
2. Une piste hors couloir, < 150 m, > 400 m ou avec un segment qui remonte est refusée ; une piste valide débite exactement 40 € + 0,10 € par mètre (longueur arrondie au mètre supérieur).
3. La station s'ouvre dès que piste et téléski sont reliés ; le premier visiteur apparaît en moins de 30 s.
4. Sur 1 min chronométrée, le téléski fait partir 6 à 7 perches au niv. 1 et 12 au niv. 2 (±1).
5. Forfait (5,00 €), location (3,00 €) et chocolat chaud (2,00 €, 2,50 € au niv. 2) sont crédités au bon moment ; sans location, 1 visiteur sur 2 repart avec la bulle « Pas de skis à louer ! ».
6. **Aucun revenu sans clients** : station fermée pendant 2 min chronométrées, le solde ne bouge pas ; après une déconnexion de 10 min, le solde est identique (gains hors ligne = 0).
7. Chaque objectif du §5 verse exactement sa prime, une seule fois, au moment où sa condition est remplie, même s'il n'est pas l'objectif affiché ; démolir puis reconstruire la location ne repaie pas la prime ; après reconnexion, un objectif réussi reste réussi.
8. 15 PNJ visibles au plus par vallée sur tous les appareils, 10 au plus sur tactile en qualité graphique basse (réglage 1 à 3) ; quand une file existe au téléski, elle est visible.
9. La réputation est visible ; à 50, le joueur reçoit une étoile, une décoration offerte (la prochaine posée, au choix) et la prime de 40 € ; si la réputation redescend sous 50, l'étoile reste et rien n'est repayé en repassant 50.
10. Démolir rembourse 100 % du prix payé (améliorations comprises) ; une décoration offerte rembourse 0 € ; le solde n'est jamais négatif. **E4-03** : après une baisse d'un prix dans la Config, un objet posé avant la baisse rembourse toujours son ancien prix payé (test : poser à 100 €, baisser à 80 €, recharger, démolir → +100,00 €, aucune anomalie `paidClamped`).
11. **Anti-blocage** : un testeur ouvre avec une piste de 150 m, dépense tout son solde en décorations, démolit sa piste et peut rouvrir (piste plus courte, ou après démolition de décorations), sans aucune aide.
12. Le solde s'affiche en euros et centimes (« 148,00 € ») ; tous les débits et crédits sont exacts au centime.
13. Après déconnexion et reconnexion : solde, points de piste (à 0,1 m près), gares, bâtiments (position, rotation, niveau), décorations, réputation et objectifs réussis sont identiques.
14. En suivant les objectifs, un testeur achète la piste en moins de 1 min et possède piste + téléski + location + café en 10 min au plus (cible : 8 min 24 s avec la piste et le téléski de référence ; 7 min 16 s dans l'ancien modèle 250 / 250 m).
15. Les 10 premières minutes se jouent entièrement à la manette PS5, sans clavier ni souris, et entièrement seul sur le serveur.
16. Une requête forgée (prix, position hors zone, élément inconnu, niveau déjà possédé, prime réclamée par le client) est refusée sans modifier le solde ; aucun produit Robux n'existe et aucune prime ni multiplicateur n'est vendu.
17. Sans amélioration du téléski, une file d'au moins 5 skieurs se forme au plus tard 15 min après l'ouverture de la location, visible avec la bulle « Trop d'attente… » ; après l'amélioration, la file retombe à 1 au plus en 2 min.
18. La bulle « Super piste ! » n'apparaît jamais avec la piste de référence (≈ 316 m) sans décoration, sans attente et location niv. 1 ; elle apparaît dès la 3e décoration posée (attente au téléski ≤ 30 s).
19. **Sensation de jeu (DEC-020)** : chaque pose, achat, amélioration, prime et palier déclenche à la fois un effet visuel, un son court et une vibration de la manette PS5 (vibration désactivable dans les Paramètres, sans effet sur le jeu une fois coupée) ; à tout instant des 10 premières minutes, un objectif ou une action suivante est affiché à l'écran ; sur une session de 10 min, aucun avatar bloqué dans un objet ni aucun objet qui tombe ou traverse le terrain.

## 9. Questions ouvertes pour le propriétaire
Tranchées et retirées : vallées identiques et gains hors ligne coupés (DEC-011, DEC-013), d'où vient l'argent (D11, DEC-012), dameuse (DEC-013).
Tranchée depuis : prix de construction symboliques (DEC-014).
Aucune question ouverte pour le propriétaire dans cette version (les valeurs provisoires du jalon 5 et la règle E4-03 sont des choix d'équilibrage du ressort de Game & Economy).
