# GDD court — Mountain Empire Tycoon (prototype D3)

Propriétaire : game-economy-designer · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-06 · Statut : **v1.0 proposée, à valider par le Studio Director**
Cadre : `docs/Decisions.md` (D1 à D8, DEC-006, DEC-009) prime sur ce document. L'ancien modèle « station héritée à remettre en état » (`design/PHASE1_SPEC.md`, `ECONOMY_DESIGN.md`, en pause) est remplacé par celui-ci.
Simulation : `py -I tools/validation/economy_d3_sim.py` (exécutée le 2026-12-06, tous les contrôles passent).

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
**Hors prototype** (backlog, rien de supprimé) : hôtel, employés, météo et cycle jour/nuit (beau temps de jour fixe), chalets (D9), boutique Robux, coffres, visites entre vallées et collaborateur (D8), « Jouer seul » (alpha), revenus hors ligne, ski et luge du joueur, 2e piste, télésiège et autres remontées, usure et damage des pistes, réglage des prix, Mountain Pulse, habitués nommés, annuler/rétablir (remplacé par la démolition remboursée), routes, façades et couleurs, spécialisations, événements, tutoriel narratif.

## 4. Boucles
**Boucle courte (1 à 3 min)** : un problème se voit dans la vallée (visiteurs qui repartent, file au téléski, bulle « j'ai froid ») → le joueur agit (construit, améliore, décore, retrace) → l'effet est immédiat (pièces, sourires, file qui fond, €/min qui monte) → l'objectif suivant s'affiche avec son prix et le temps estimé.

**Session type des 10 premières minutes** (temps issus de la simulation, parcours conseillé, piste de 250 m) :

| Temps | Ce qui se passe | Action du joueur | Satisfaction |
|---|---|---|---|
| 0:00–0:10 | Arrivée dans sa vallée vide, solde 1 000 € | Lit l'objectif « Trace ta piste » | Panorama du massif |
| 0:10–0:50 | Tracé point par point, prix affiché en direct | Pose 3 à 10 points, valide | **10–60 s** : fanions posés, piste peinte, couleur annoncée ; **1er achat à 0:50** |
| 0:50–1:30 | Placement des 2 gares | Place le téléski | **3–10 min** : **ouverture à 1:30** (cloche, perches qui tournent) |
| 1:30–4:00 | Premiers skieurs : +25 € à la gare ; 1 sur 2 repart, bulle « pas de skis à louer » | Pose des décorations, observe | Pièces à chaque forfait |
| ~4:00 | Location construite | Place la location | Plus personne ne repart, revenu ×2 (60 → 140 €/min) |
| 4:00–7:50 | Bulles « j'ai froid, un café ? », solde qui monte | Épargne, décore | Visiteurs qui sourient à la location |
| ~7:50 | Café construit : **les 4 éléments sont financés** | Place le café | Clients servis, satisfaction en hausse |
| 8:00–9:30 | La réputation monte, une file se forme au téléski (2–3 visiteurs) | Regarde la file, voit l'objectif suivant | Nouveau problème lisible |
| ~9:30 | **Palier 1 étoile** + sapin illuminé offert | Place le cadeau | **3–10 min** : palier ; objectif « Améliore le téléski (600 €) », atteint vers 11:40 |

Au-delà (simulation) : téléski niv. 2 à 11:37, café niv. 2 à 13:38, 2 étoiles à 14:49, location niv. 2 à 15:47, 3 étoiles à 20:06.

## 5. Règles des éléments
**Règles communes** : le serveur valide tout (zone, chevauchement, fonds, distance) et lit les prix dans la Config ; le client n'envoie que des intentions. Pas de temps de construction (pose immédiate + animation de 2 à 3 s). **Démolir rembourse 100 %** dans le prototype. Location, café et décorations se débloquent **à l'ouverture** : le solde de départ couvre toujours piste la plus longue + téléski (400 + 500 ≤ 1 000 €), donc aucun piège avant l'ouverture.

| Élément | Coût | Règle | Effet |
|---|---|---|---|
| Piste | 200 € + 0,5 €/m (arrondi au-dessus) : 275 à 400 € | 3 à 10 points dans le couloir, 150 à 400 m, chaque segment descend ; départ à ≤ 30 m de la gare amont, arrivée à ≤ 30 m de la gare aval. Retracer = démolir + retracer | Couleur affichée selon la pente moyenne (verte < 15 %, bleue 15–25 %, rouge 25–40 %, noire > 40 %), sans effet en prototype ; bonus de satisfaction selon la longueur |
| Téléski | 500 € ; niv. 2 : 600 € | Ligne droite dans le couloir de remontée, 150 à 350 m, pylônes tous les ~40 m | Vitesse 4 m/s ; une perche toutes les 9 s (niv. 1) ou 5 s (niv. 2). Forfait 25 € payé au 1er passage à la gare aval |
| Location | 300 € ; niv. 2 : 450 € | Zone constructible du bas | Service 10 s (6 s au niv. 2) ; 15 € par location ; niv. 2 : +5 de satisfaction |
| Café | 450 € ; niv. 2 : 400 € | Zone constructible du bas | Service 8 s (5 s au niv. 2) ; 8 € par client (12 € au niv. 2) |
| Décorations | Sapin 15 €, banc 25 €, lampadaire 40 € | Partout dans la zone constructible, pivot de 15° | +1 de satisfaction chacune, plafond +10 |
| Aide de la commune | — | Toujours versée | 10 €/min, jamais nulle (filet anti-blocage) |

**Station ouverte** quand la piste est valide et reliée au téléski. Fermée = aucun visiteur.

**Cycle visiteur** : arrivée à pied (20 s) → location si besoin (1 visiteur sur 2 arrive sans matériel ; sans location, il repart aussitôt avec une bulle) → forfait à la gare aval → file → montée → descente (2 descentes) → café (s'il existe et si la file y est < 6) → départ (15 s).
- **Arrivées** : (2 + 0,04 × réputation) visiteurs/min, seulement station ouverte.
- **Affichage** : 40 visiteurs simulés au plus par vallée, **15 PNJ visibles au plus**, choisis en priorité dans la file du téléski, puis location et café, puis piste. Le client n'affiche que les PNJ de la vallée où il se trouve.
- **Satisfaction** (0–100), calculée au départ : 60 + bonus piste (0 à +10, de 150 m à 400 m) + décorations (+1 chacune, max +10) + café (+10, +15 au niv. 2 ; −5 si pas de café ou file trop longue) + location niv. 2 (+5) − attente au téléski (−1 par 3 s au-delà de 30 s cumulées, max −40). Visiteur reparti faute de location : 30.
- **Réputation** (0–100, départ 40, sauvegardée) : à chaque départ, réputation += (satisfaction − réputation) × 0,05. Paliers 50 / 65 / 80 : une étoile + une décoration offerte. **Un palier récompense, il ne bloque jamais rien.**
- **Bulles lisibles en jeu** (pas seulement dans un menu) : « Pas de skis à louer ! », « J'ai froid, un café ? », « Trop d'attente… », « Super piste ! ».

**Sauvegarde** : solde, tracé de piste (points), gares du téléski, bâtiments (position, rotation, niveau), décorations, réputation, étoiles, étape des objectifs, statistiques. Les visiteurs ne sont pas sauvegardés (la vallée se repeuple à l'arrivée).

## 6. Valeurs chiffrées (proposition pour `src/shared/Config/Economy`, à reporter par le Lead Luau)
| Clé proposée | Valeur | Clé proposée | Valeur |
|---|---|---|---|
| `StartingBalance` | 1 000 € | `Visitors.ArrivalBasePerMinute` / `ArrivalPerReputation` | 2 / 0,04 |
| `CommuneIncomePerMinute` | 10 € | `Visitors.MaxSimulated` / `MaxVisible` | 40 / 15 |
| `Slope.BaseCost` / `CostPerMeter` | 200 € / 0,5 € | `Visitors.Descents` / `NoGearShare` | 2 / 0,5 |
| `Slope.MinLength` / `MaxLength` | 150 m / 400 m | `Visitors.WalkInSeconds` / `WalkOutSeconds` / `SkiSpeed` | 20 s / 15 s / 8 m/s |
| `Lift.Cost` / `Lift.Level2Cost` | 500 € / 600 € | `Prices.LiftPass` / `Rental` / `Cafe` (niv. 1 / 2) | 25 € / 15 € / 8 € puis 12 € |
| `Lift.SpeedMps` / `IntervalSeconds` | 4 / 9 s puis 5 s | `Satisfaction.Base` / `LostVisitor` / `MaxDecor` | 60 / 30 / +10 |
| `Lift.MinLength` / `MaxLength` | 150 m / 350 m | `Satisfaction.CafeServed` / `NoCafe` / `Level2Bonus` | +10 / −5 / +5 |
| `Rental.Cost` / `Level2Cost` / service | 300 € / 450 € / 10 s puis 6 s | `Satisfaction.WaitFreeSeconds` / `WaitStepSeconds` / `WaitMalusMax` | 30 s / 3 s / 40 |
| `Cafe.Cost` / `Level2Cost` / service | 450 € / 400 € / 8 s puis 5 s | `Reputation.Start` / `Smoothing` / `Stars` | 40 / 0,05 / 50, 65, 80 |
| `Decor` (sapin / banc / lampadaire) | 15 / 25 / 40 € | `Cafe.QueueSkip` / `DemolishRefund` / `OfflineIncome.Rate` | 6 / 100 % / **0** (hors prototype) |

Distances en mètres (conversion en studs par le Lead Luau). L'ancien `Economy.luau` de phase 1 (guichet, buvette, parking…) ne fait plus référence.

**Résultats de la simulation (2026-12-06)**, modèle déterministe au pas de 1 s, temps d'action du joueur inclus (tracé 40 s, téléski 40 s, bâtiment 15 s) :
- Solde en fin de minute, parcours conseillé : 684, 194, 254, 314, 154, 269, 369, 19, 191, 355 €. Revenu : 10 €/min avant l'ouverture, 60 €/min sans location, ~140 €/min avec, ~165 €/min à 10 min, ~200 €/min à 15–20 min.
- Premier achat à **0:50** ; ouverture à **1:30** ; piste + téléski + location + café financés à **7:50** ; attente max entre deux achats structurants : **3 min 48 s** (sur 25 min).
- Variantes : café avant location 11:13 ; piste 150 m 6:41 ; piste 400 m 9:08 ; joueur qui achète 8 décorations d'abord 12:16 ; joueur passif : la station rapporte encore 60 €/min. Solde jamais négatif, une décoration toujours abordable après l'ouverture : aucun blocage.
- Pic de 23 visiteurs simulés pour 15 affichés : la sélection des PNJ visibles est nécessaire dès le prototype.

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
1. Un nouveau joueur arrive dans sa vallée avec 1 000 €, l'objectif « Trace ta piste » visible ; location, café et décorations sont grisés jusqu'à l'ouverture.
2. Une piste hors couloir, < 150 m, > 400 m ou avec un segment qui remonte est refusée ; une piste valide débite exactement 200 + 0,5 × longueur € (arrondi au-dessus).
3. La station s'ouvre dès que piste et téléski sont reliés ; le premier visiteur apparaît en moins de 30 s.
4. Sur 1 min chronométrée, le téléski fait partir 6 à 7 perches au niv. 1 et 12 au niv. 2 (±1).
5. Forfait (25 €), location (15 €) et café (8 €) sont crédités au bon moment ; sans location, 1 visiteur sur 2 repart avec la bulle « Pas de skis à louer ! ».
6. Jamais plus de 15 PNJ visibles par vallée ; quand une file existe au téléski, elle est visible.
7. La réputation est visible ; à 50, le joueur reçoit une étoile et une décoration offerte.
8. Démolir rembourse 100 % du prix payé ; le solde n'est jamais négatif.
9. Après déconnexion et reconnexion : solde, points de piste (à 0,1 m près), gares, bâtiments (position, rotation, niveau), décorations, réputation et étape des objectifs sont identiques.
10. En suivant les objectifs, un testeur achète la piste en moins de 1 min et possède piste + téléski + location + café en 10 min au plus (cible : 7 min 50 s).
11. Les 10 premières minutes se jouent entièrement à la manette PS5, sans clavier ni souris, et entièrement seul sur le serveur.
12. Une requête forgée (prix, position hors zone, élément inconnu, niveau déjà possédé) est refusée sans modifier le solde ; aucun produit Robux n'existe.

## 9. Questions ouvertes pour le propriétaire
1. **Vallées du prototype** : accepter que les 6 vallées soient des copies de la même vallée greybox (une seule à concevoir), les vallées uniques venant en alpha ?
2. **Revenus hors ligne** : les couper pendant le prototype (taux 0) et les réactiver en alpha, une fois les revenus des visiteurs stabilisés ?
