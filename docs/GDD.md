# GDD court — Mountain Empire Tycoon (prototype D3)

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-06 · Statut : **v1.1 proposée (économie recalée sur D11), à valider par le Studio Director**
Cadre : `docs/Decisions.md` (D1 à D8, DEC-006, DEC-009 à DEC-013, dont **D11** : l'argent vient des clients) prime sur ce document. L'ancien modèle « station héritée à remettre en état » (`design/PHASE1_SPEC.md`, `ECONOMY_DESIGN.md`, en pause) est remplacé par celui-ci.
Simulation : `py -I tools/validation/economy_d3_sim.py` (exécutée le 2026-12-06 après le recalage D11, tous les contrôles passent).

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

**Session type des 10 premières minutes** (temps issus de la simulation, parcours conseillé, piste de 250 m) :

| Temps | Ce qui se passe | Action du joueur | Satisfaction |
|---|---|---|---|
| 0:00–0:10 | Arrivée dans sa vallée vide, solde 180,00 € | Lit l'objectif « Trace ta piste » | Panorama du massif |
| 0:10–0:50 | Tracé point par point, prix affiché en direct | Pose 3 à 10 points, valide | **10–60 s** : fanions posés, piste peinte, couleur annoncée ; **1er achat à 0:50** (65 €) + prime 5 € |
| 0:50–1:30 | Placement des 2 gares | Place le téléski (100 €) | **Ouverture à 1:30** (cloche, perches qui tournent) + prime 10 € ; solde 30 € |
| 1:30–3:28 | Premiers skieurs : +5 € à la gare ; 1 sur 2 repart avec la bulle « Pas de skis à louer ! » ; ~10 €/min | Observe, lit l'objectif « construis la location (45 €) » | Pièces à chaque forfait ; problème lisible |
| 3:28 | Location construite + prime 15 € | Place la location | Plus personne ne repart : revenu ×2 (10 → 20–26 €/min) |
| 3:28–7:16 | Bulles « J'ai froid, un chocolat ? », solde qui monte | Épargne pour le café (100 €) | Visiteurs qui sourient à la location |
| 7:16 | Café construit + prime 30 € : **les 4 éléments sont financés** | Place le café, puis 2 sapins et un banc (7:21–7:31) | Chocolats servis, satisfaction en hausse |
| 7:30–8:56 | La réputation monte, une file se forme au téléski (2–3 visiteurs) | Regarde la file, voit l'objectif suivant | Nouveau problème lisible |
| 8:56 | **Palier 1 étoile** + décoration offerte + prime 40 € | Place le cadeau | Palier ; objectif « Améliore le téléski (150 €) », atteint à 10:13 (+ prime 40 €) |

Solde en fin de minute : 120, 30, 40, 28, 54, 75, 93, 42, 116, 148 €. Gagné en 10 min : **189 € auprès des clients + 100 € de primes**.
Au-delà (simulation, 40 min) : café niv. 2 à 12:09, 2 étoiles à 12:46, location niv. 2 à 13:52, 3 étoiles à 17:17, 50 chocolats à 19:05, 100 skieurs à 23:34. Tout le contenu du prototype est acheté vers 14 min ; ensuite le joueur décore et vise les étoiles (limite assumée du périmètre D3).

## 5. Règles des éléments
**Règles communes** : le serveur valide tout (zone, chevauchement, fonds, distance) et lit les prix dans la Config ; le client n'envoie que des intentions. Pas de temps de construction (pose immédiate + animation de 2 à 3 s). **Démolir rembourse 100 % du prix payé** (améliorations comprises) ; un objet offert (palier de réputation) rembourse 0 €. Location, café et décorations se débloquent **à l'ouverture**.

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
- **Bulles lisibles en jeu** (pas seulement dans un menu) : « Pas de skis à louer ! », « J'ai froid, un chocolat ? », « Trop d'attente… », « Super piste ! ».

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

**Résultats de la simulation (2026-12-06, après recalage)**, modèle déterministe au pas de 1 s, temps d'action du joueur inclus (tracé 40 s, téléski 40 s, bâtiment 15 s) :
- Revenu clients : 0 avant l'ouverture, ~10 €/min sans location, 20–26 €/min avec, ~32 €/min à 10 min (café), 45–50 €/min de 15 à 40 min. Une session rapporte **quelques centaines d'euros** (289 € en 10 min, 1 280 € en 25 min), conforme à l'ordre de grandeur « station abandonnée » de D11.
- Variantes (4 éléments financés) : piste 150 m 6:07 ; piste 400 m 9:01 ; café avant location 11:17 ; joueur qui achète 8 décorations d'abord 13:06 ; 10 sapins d'abord 10:30 ; retraçage 150 → 400 m après avoir tout dépensé 11:20 ; joueur passif : les clients rapportent encore 10 €/min. Solde jamais négatif, valeur nette jamais sous 180 €, jamais plus de 10 s sans achat abordable : **aucun blocage**.
- Compromis D11 : sans aide continue, la phase « sans location » est plus lente qu'avant. Le joueur qui ignore la location attend 8 min entre téléski et café (café avant location), et le dépensier finit à 13:06 au lieu de 12:16 (seuil de contrôle relevé de 13 à 14 min). Les deux ont toujours un achat possible et voient la bulle « Pas de skis à louer ! ».
- Déséquilibre connu, non corrigé : une piste courte est moins chère et rapporte un peu plus (+4 % de revenu clients sur 40 min pour 150 m contre 400 m). À traiter en alpha (clients attirés par la couleur ou la longueur de piste) ; sans effet sur le rythme du prototype.
- Pic de 26 visiteurs simulés pour 15 affichés : la sélection des PNJ visibles est nécessaire dès le prototype.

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
8. Jamais plus de 15 PNJ visibles par vallée ; quand une file existe au téléski, elle est visible.
9. La réputation est visible ; à 50, le joueur reçoit une étoile, une décoration offerte et la prime de 40 €.
10. Démolir rembourse 100 % du prix payé (améliorations comprises) ; une décoration offerte rembourse 0 € ; le solde n'est jamais négatif.
11. **Anti-blocage** : un testeur ouvre avec une piste de 150 m, dépense tout son solde en décorations, démolit sa piste et peut rouvrir (piste plus courte, ou après démolition de décorations), sans aucune aide.
12. Le solde s'affiche en euros et centimes (« 148,00 € ») ; tous les débits et crédits sont exacts au centime.
13. Après déconnexion et reconnexion : solde, points de piste (à 0,1 m près), gares, bâtiments (position, rotation, niveau), décorations, réputation et objectifs réussis sont identiques.
14. En suivant les objectifs, un testeur achète la piste en moins de 1 min et possède piste + téléski + location + café en 10 min au plus (cible : 7 min 16 s).
15. Les 10 premières minutes se jouent entièrement à la manette PS5, sans clavier ni souris, et entièrement seul sur le serveur.
16. Une requête forgée (prix, position hors zone, élément inconnu, niveau déjà possédé, prime réclamée par le client) est refusée sans modifier le solde ; aucun produit Robux n'existe et aucune prime ni multiplicateur n'est vendu.

## 9. Questions ouvertes pour le propriétaire
Tranchées et retirées : vallées identiques et gains hors ligne coupés (DEC-011, DEC-013), d'où vient l'argent (D11, DEC-012), dameuse (DEC-013).
1. **Prix de construction symboliques** : avec des prix clients crédibles (forfait 5 €, chocolat 2 €), une construction ne peut pas coûter son prix réel (un vrai téléski vaut des centaines de milliers d'euros) ; le prototype vend le téléski 100 € et le café 100 €. Accepter cette convention de jeu ?
