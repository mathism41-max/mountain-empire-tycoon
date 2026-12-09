# Spécification de la phase 4 — Alpha

Propriétaire : game-economy-designer (seconde instance, DEC-026) · Relecteur : lead-luau-developer · Dernière mise à jour : 2026-12-07 (A3 et B2 marqués remplacés, DEC-047)
Statut : **validée par le propriétaire (DEC-029)** ; mise à jour le 2026-12-06 pour DEC-028 à DEC-031 (vestiges de Steve, rôles Narration et Animation). Rien n'est codé. Aucun code de la phase 4 avant le passage des portes G2 et G3 (DEC-026, DEC-023, DEC-029).
Cadre : `docs/Decisions.md` (D1 à D8 priment ; D9 à D12, DEC-007 à DEC-026), `docs/GDD.md` v1.2 (v1.3 en cours d'écriture par une autre instance : dameuse, usure des pistes, notes de beauté et de service), `docs/TechnicalArchitecture.md` v2.2, `docs/Audit_2026-12-06.md`.
Toutes les valeurs chiffrées de ce document sont **proposées**. Elles ne sont pas reportées dans `src/shared/Config/Economy*` (fichier en cours de modification par la phase 3).
Simulation : script en annexe A (exécuté localement le 2026-12-06 : « tous les contrôles passent »).

## 0. Résumé (10 lignes)
1. L'alpha transforme le prototype (1 piste, 1 téléski, ~15 min de contenu) en une station qui grandit pendant **~1 h 40 de jeu actif**, puis donne des raisons de revenir (cabane, coffres, Guide des Neiges, gains hors ligne plafonnés).
2. Pilier dominant inchangé (D4) : 2e et 3e pistes, télésiège, école de ski, bar d'altitude, hôtel, éclairage nocturne, 3 employés.
3. Objectifs qui débloquent le contenu (audit, idée 5), primes de 2 à 3 min de revenu (GDD §5 l'annonçait pour l'alpha).
4. Cabane dans les arbres (D9) : premier objectif long terme, atteinte vers **53 min** au parcours conseillé (simulé).
5. Revenus simulés : 54 €/min à la fin du prototype → **~390 €/min à 3 h** ; primes ≤ 30 % des revenus dès 1 h (D11).
6. Gains hors ligne : 15 % du revenu de référence (+5 % par rôle d'employé, max 25 %), plafond 2 h, soit au plus **30 min de jeu actif**.
7. « Jouer seul » sur serveur privé et visites + collaborateur (D1, D8) : optionnels, rien n'exige un autre joueur.
8. Coffres gagnables en jouant, **cosmétiques seulement**, aucune vente : la boutique reste hors sujet (DEC-009).
9. Vraies cinématiques (D12) réécrites pour la vallée des vestiges de Steve (D13, DEC-028 et DEC-030 ; DEC-016 est remplacée).
10. Porte de sortie proposée G4 : 10 testeurs extérieurs pendant 7 jours, indicateurs de l'audit (1re session, retour, 2e piste), budgets de performance tenus sur mobile et PS5.

## 1. Objectif de l'alpha et porte de sortie

**Objectif.** Prouver qu'un joueur seul (D1) a envie de **revenir** : la boucle courte du prototype (problème visible → action → effet → objectif suivant) continue sur plusieurs sessions, avec des transformations visibles toutes les 30 à 60 min (audit, « Rythme des satisfactions ») et une raison de revenir d'une session à l'autre. L'alpha ajoute aussi ce que D1 et D8 réservent à l'alpha : « Jouer seul », visites et collaborateur.

**Ce que l'alpha n'est pas.** Pas de boutique ni de produit Robux (DEC-009 : conception après G4, sur feu vert écrit). Pas de nouvelle vallée, pas de refuge ni de grand chalet (D9 : après l'alpha), pas de saisons (après le lancement).

**Porte de sortie G4 (proposée).** Attention : le plan en 6 phases et ses portes sont un schéma intégré à l'audit (« embedded content »), **illisible dans le dépôt** ; seule G2 est décrite en texte. Les critères ci-dessous sont donc une proposition à valider (point à trancher n° 1).

| Domaine | Critère G4 proposé |
|---|---|
| Fonctionnel | Tous les critères d'acceptation des lots 1 à 8 (§3) vérifiés en jeu par le QA (rapport `docs/reports/qa-*`) ; migration de sauvegarde (schéma de l'alpha) testée ; 0 perte de sauvegarde sur 50 sessions de test. |
| Joueurs | 10 testeurs extérieurs (au moins 3 à la manette PS5, 3 sur mobile) sur la place de test privée, pendant 7 jours, sans aide : médiane de la 1re session ≥ 25 min ; ≥ 5 testeurs sur 10 reviennent d'eux-mêmes dans les 48 h ; ≥ 7 sur 10 ouvrent la 2e piste (indicateur de l'audit) ; ≥ 5 sur 10 achètent la cabane dans leurs 2 premières sessions ; aucun testeur bloqué. |
| D1 | Un testeur seul sur un serveur privé (« Jouer seul ») atteint tous les objectifs de l'alpha sans autre joueur. |
| Performance | Station complète, de nuit, sous la neige, 6 joueurs : mobile d'entrée de gamme ≥ 30 images/s, PS5 et PC ≥ 60, mémoire mobile ≤ 800 Mo, `VisitorService` ≤ 1 ms par tic pour 6 vallées (TechnicalArchitecture §6). |
| Sécurité | Relecture QA de chaque nouvelle Remote ; aucun moyen client de créer de l'argent, un coffre, un éclat ou une prime ; tests d'abus du hors ligne (horloge, sauts de serveur, « Jouer seul »). |
| Économie | Simulation alpha verte ; mesures en jeu à ±10 % de la simulation sur 3 repères (ouverture du télésiège, cabane, hôtel). |

## 2. Ce que la phase 3 doit livrer (dépendances entrantes)

| Livrable de la phase 3 | Sert à (alpha) | État connu le 2026-12-06 |
|---|---|---|
| GDD v1.3 : dameuse, usure des pistes, notes de beauté et de service, **codés et vérifiés** | Guide des Neiges (critères), Mountain Pulse, employé dameur, chute de neige | En cours d'écriture (autre instance). Les valeurs de ce document qui en dépendent sont marquées « à recaler ». |
| Vraie montagne et gabarit `Config/ValleyTemplate` | Zones des nouveaux éléments | Vérifiée en jeu (202/202). **Le gabarit n'a qu'un couloir de remontée** (60 m de large) : le télésiège demande un 2e couloir ou un autre choix (point à trancher n° 3). |
| Forêts (Lead Luau, en cours) | Site de la cabane « en lisière de forêt » | En cours. |
| Outil de caméra et arrivée simple (D12, phase 3) | Vraies cinématiques | En cours (Lead Luau). |
| Kit visuel importé (73 objets, DEC-025) | Habillage | En cours d'import. Lots Art D (télésiège) et E (cabane) **bloqués par cette spécification** (Art Bible §26 bis). |
| Mesures de performance mobile de la carte phase 3 (rayon de streaming, distance d'affichage) | Budgets de l'alpha (nuit, neige, intérieur de cabane) | À faire par le QA (TechnicalArchitecture §6, §8 nonies). |
| Portes G2 (5 testeurs, 10 min sans aide) et G3 | Droit de coder l'alpha | G2 ouverte (DEC-023) ; G3 non décrite en texte (voir §1). |

## 3. Fonctionnalités de l'alpha

Classement : **Socle** (recommandé pour G4) ; **Étendue** (à trancher, §7) ; le reste est en §9 (après l'alpha).
Pour chaque fonctionnalité : piliers, but, règles, valeurs proposées, dépendances, système concerné, critères d'acceptation (CA). « Serveur » = décision et argent ; « Client » = affichage seulement. Toute nouvelle Remote passe par la checklist sécurité du QA.

### Bloc A — Cœur construction + gestion (D4)

#### A1. Domaine agrandi : 2e et 3e piste, télésiège, forfait domaine (Socle)
- **Piliers** : construction, gestion. **But** : agrandir son domaine et voir plus de skieurs ; nouveau problème lisible (file au téléski) et sa solution (télésiège).
- **Règles.**
  - 2e piste débloquée par l'objectif 10 du prototype (« Accueille 100 skieurs ») ; 3e piste débloquée par l'ouverture du télésiège. Même prix et mêmes règles de tracé que la 1re (40 € + 0,10 €/m, 150–400 m, chaque segment descend). Chaque piste se relie à une remontée (départ ≤ 30 m de la gare amont, arrivée ≤ 30 m de la gare aval).
  - **Attractivité** (multiplie les arrivées `2 + 0,04 × réputation`) : +0,30 pour une 2e piste **d'une autre couleur** (+0,10 si même couleur), +0,15 pour une 3e piste, +0,50 télésiège. La couleur de piste a enfin un effet (GDD v1.2 : « sans effet en prototype »).
  - **Télésiège 4 places** débloqué par la 2e piste : 1 200 €, une seule par vallée en alpha, 150–400 m, débit 15 skieurs/min (2 descentes), vitesse 5 m/s. Le téléski niv. 2 plafonne à 6 skieurs/min : avec la 2e piste, les arrivées (≈ 7,4/min) le dépassent, la file revient → le télésiège est la réponse.
  - **Forfait domaine** : 5 € avec 1 remontée, **8 €** avec 2 remontées (crédible, D11 : on paie un domaine plus grand).
  - **Visiteurs simulés** : plafond porté de 40 à **80 par vallée** (affichés : toujours 15, ou 10 sur tactile en qualité basse). Sans cela, le séjour moyen (~4,6 min) borne les arrivées à 8,7/min et le télésiège ne sert à rien. À mesurer (risque R1).
  - **Déséquilibre « piste courte »** (GDD §6) : traité par l'attractivité par couleur et un bonus de longueur de domaine (+0,03 d'attractivité par tranche de 50 m au-delà de 150 m, max +0,15 par piste). À vérifier avec la simulation détaillée (extension de `tools/validation/economy_d3_sim.py` au lot 2).
- **Valeurs (proposé)** : `Limits.MaxSlopes` 3, `MaxLifts` 2, `Visitors.MaxSimulated` 80, `Lift.Chair` { Cost 1 200 €, Capacity 4, IntervalSeconds 8, SpeedMps 5 }, `Prices.LiftPass` { 1 remontée 5 €, 2 remontées 8 € }.
- **Dépendances** : 2e couloir de remontée (gabarit, point à trancher n° 3) ; modèles Art lot D ; animation des sièges côté client sur horloge serveur (audit, « Remontées »).
- **Système** : SlopeService, LiftService (`kind` « TBar » | « Chair »), StationService (ouverture = au moins une piste reliée à une remontée), VisitorService (choix de la remontée et de la piste), VisitorController (sièges animés, client). Remote `LiftPlace` étendue d'un `kind` validé par `Guard.OneOf`.
- **CA**
  - [ ] Avant l'objectif 10, la 2e piste est grisée avec la condition affichée ; après, elle se trace et débite exactement 40 € + 0,10 €/m.
  - [ ] Une 4e piste ou un 3e appareil est refusé (`Cap`) sans débit.
  - [ ] Télésiège niv. 1 : sur 1 min chronométrée, 7 ou 8 sièges partent (±1).
  - [ ] Avec 2 remontées ouvertes, le forfait crédité est 8,00 € ; avec 1 seule, 5,00 €.
  - [ ] Station complète simulée : jamais plus de 80 visiteurs simulés, jamais plus de 15 affichés ; la file du téléski reste visible en priorité.
  - [ ] Simulation détaillée : sur 40 min, une piste de 400 m rapporte au moins autant qu'une piste de 150 m (déséquilibre corrigé).

#### A2. Services haut de gamme : école de ski, bar d'altitude, hôtel, éclairage nocturne (Socle)
- **Piliers** : construction, gestion. **But** : de nouvelles façons de gagner (D11 : croissance par les services haut de gamme).
- **Règles et valeurs (proposé)**

| Élément | Déblocage | Coût | Règle | Effet |
|---|---|---|---|---|
| École de ski | « Accueille 200 skieurs » | 500 € ; niv. 2 : 600 € (après 1 000 skieurs) | Front de neige | 25 % des visiteurs prennent un cours à 12 € (35 % au niv. 2) ; attractivité +0,15 (+0,05 au niv. 2) |
| Bar d'altitude | « Sers 200 chocolats » + télésiège | 500 € | Nouvelle zone « Altitude » près de la gare amont du télésiège | Vin chaud ou soupe à 4 €, pour 1 visiteur sur 2 |
| Éclairage nocturne des pistes | Télésiège ouvert | 300 € | Une fois pour le domaine | La nuit, les arrivées restent à 100 % au lieu de 60 % (« ski nocturne », D11) |
| Hôtel | 3 flocons du Guide des Neiges | 1 400 € ; niv. 2 : 1 250 € (après 5 flocons) | Front de neige, 1 par vallée | 16 chambres à 45 €/nuit (niv. 2 : 24 chambres à 70 €) ; occupation = min(0,9 ; 0,4 + 0,1 × flocons) ; nuitées payées à l'aube ; attractivité +0,20 |

- **Jour et nuit (pour l'hôtel et l'éclairage)** : un jour de jeu = 20 min (15 min de jour, 5 min de nuit), commun au serveur. La nuit, sans éclairage, les arrivées tombent à 60 %. Aucune fermeture forcée, aucune perte de matériel. Si le propriétaire refuse la nuit en alpha (point n° 4), l'hôtel paie à chaque arrivée d'un client logé et l'éclairage disparaît.
- **Rentabilité simulée** (régime établi, annexe A) : école 13 min, bar 25 min, éclairage 16 min, hôtel 29 min, hôtel niv. 2 29 min, école niv. 2 29 min : tout est dans la cible « milieu de partie 10–30 min » de la skill d'équilibrage.
- **Dépendances** : zone « Altitude » et place pour l'hôtel dans le gabarit (front de neige actuel : 300 × 109 m) ; modèles Art (hôtel, école, bar) ; cycle d'éclairage (Art Bible §27).
- **Système** : ConstructionService (nouveaux genres, déblocages), VisitorService (dépenses, cours, nuitées), nouveau `DayCycleService` (horloge serveur unique, attribut `ClockTime` répliqué ; lumière côté client).
- **CA**
  - [ ] Chaque élément est grisé avec sa condition tant qu'il n'est pas débloqué ; refus serveur si la condition manque (requête forgée).
  - [ ] École : sur 100 visiteurs simulés (pas de debug), 25 ± 3 cours payés à 12,00 €.
  - [ ] Hôtel : à chaque aube, crédit exact = chambres × occupation × prix (arrondi au centime), journal `Customer`.
  - [ ] Nuit sans éclairage : arrivées à 60 % (±5 %) ; avec éclairage : 100 %.
  - [ ] Le cycle jour-nuit est identique pour tous les joueurs du serveur ; « Réduire les mouvements » ne change rien au jeu.
  - [ ] Démolir rembourse 100 % du prix payé (règle E4-03 inchangée).

#### A3. Employés : dameur, serveur, guichetier (Socle)
> **Remplacé le 2026-12-07 par la refonte (DEC-047).** Les employés sont désormais ceux de `docs/design/ARBRE_COMPETENCES_XP.md` §3.5 et §3.6 : postes Guichet / Location / Buvette, embauche payante, qualités Rapidité / Amabilité / Renfort en pastilles, **pas de salaire au prototype**, contrats `PostHire` / `PostTrain` et champ `crew` (`src/shared/Types/Refonte.luau`) au lieu de `StaffHire` / `StaffFire` / `StaffTrain`. Les métiers « dameur, moniteur, pisteur » reviendront sur ce modèle, chiffrés avec la simulation de l'alpha (le lot 4 sera réécrit à partir de la refonte). Le texte ci-dessous est gardé pour l'historique ; ne pas le coder.

- **Piliers** : gestion, activités directes. **But** : déléguer ce que le joueur fait lui-même, sans rendre l'action directe inutile (skill : « actif et gestionnaire »).
- **Règles.** 3 rôles, 1 employé par rôle, 3 niveaux (audit : « recruter, affecter, 3 niveaux »). Embauche gratuite ; **salaire** prélevé chaque minute de station ouverte (D11 : « dépenses qui équilibrent »). Solde insuffisant → l'employé se met en pause (effet coupé), **jamais de dette ni de licenciement**. Renvoyer est gratuit.
  - **Dameur** : entretient les pistes à la place du joueur. Qualité obtenue : 70 % (niv. 1), 80 %, 90 % de celle d'un damage fait par le joueur, qui reste la meilleure (bonus de l'action directe). Valeurs exactes **à recaler sur l'usure du GDD v1.3**.
  - **Serveur** : temps de service du café et du bar −40 %. **Guichetier** : temps de service de la location −40 %.
  - Chaque rôle occupé ajoute +5 % aux gains hors ligne (B1).
- **Valeurs (proposé)** : salaires 3 €/min (dameur), 2 €/min (serveur, guichetier) ; formation niv. 2 : 250 €, niv. 3 : 750 € ; salaire ×1,25 puis ×1,5. Simulé : salaires ≈ 1,9 % des revenus clients sur 3 h (974,67 € pour 49 008 €).
- **Dépendances** : dameuse et usure (GDD v1.3) ; un figurant visible par employé au plus (budget PNJ).
- **Système** : nouveau `StaffService` (serveur), Remotes `StaffHire`, `StaffFire`, `StaffTrain` (rôle ∈ liste fermée, débit 2 / 0,5).
- **CA**
  - [ ] Embaucher un dameur : les pistes restent au-dessus du seuil d'usure fixé par le GDD v1.3 sans action du joueur ; un damage du joueur donne une meilleure qualité que le dameur niv. 3.
  - [ ] Sur 10 min chronométrées de station ouverte, le salaire débité vaut exactement 10 × salaire/min ; station fermée : 0 €.
  - [ ] Solde à 0 € : l'employé passe « en pause », le solde ne devient jamais négatif.
  - [ ] Une requête forgée (rôle inconnu, niveau 4, employé d'un autre joueur) est refusée sans débit.

#### A4. Objectifs de l'alpha et primes (Socle)
- **Piliers** : gestion. **But** : toujours une prochaine chose à faire (DEC-020), chaque objectif ouvre une nouvelle façon de gagner (audit, idée 5).
- **Règles.** Même mécanique que le prototype (GDD §5) : une ligne affichée, validation dans n'importe quel ordre, prime versée une fois par sauvegarde, aucune Remote. **Taille des primes : 2 à 3 min du revenu clients pour les objectifs espacés** (GDD §5 : « en alpha, quand les objectifs seront espacés de 5 min ou plus ») ; les objectifs rapprochés (11-12, 14-17) restent à 1 à 2 min pour que les primes restent minoritaires (D11 : 36 % des revenus gagnés entre 25 et 45 min, 28 % à 1 h). Fourchette simulée : 1,0 à 3,6 min.

| # | Texte affiché | Débloque | Prime (proposé) | Atteint (simulé) | Min de revenu |
|---|---|---|---|---|---|
| 11 | Ouvre une 2e piste d'une autre couleur | Télésiège | 100 € | 0:25 | 1,9 |
| 12 | Embauche ton premier employé | — | 50 € | 0:25 | 1,0 |
| 13 | Ouvre le télésiège | 3e piste, éclairage | 200 € | 0:33 | 3,6 |
| 14 | Accueille 200 skieurs | École de ski | 120 € | 0:39 | 1,6 |
| 15 | Construis l'école de ski | — | 120 € | 0:39 | 1,6 |
| 16 | Sers 200 chocolats | Bar d'altitude | 150 € | 0:44 | 1,0 |
| 17 | Construis le bar d'altitude | — | 200 € | 0:44 | 1,3 |
| 18 | Achète ta cabane dans les arbres | — | 0 € (+ 1 coffre, cinématique) | 0:53 | — |
| 19 | Obtiens 2 flocons du Guide des Neiges | — | 0 € (prime du Guide) | 0:35 | — |
| 20 | Obtiens 3 flocons | Hôtel | 0 € (prime du Guide) | 1:00 | — |
| 21 | Construis ton premier hôtel | — | 450 € | 1:00 | 2,4 |
| 22 | Ouvre une 3e piste | — | 400 € | 1:00 | 2,1 |
| 23 | Accueille 1 000 skieurs | École niv. 2 | 500 € | 1:36 | 1,7 |

- **Anti-exploitation** : la cabane ne paie pas de prime (elle n'est pas remboursable : une prime la rendrait moins chère qu'affiché) ; aucun objectif sur un achat bon marché répétable (leçon des décorations, GDD §5).
- **CA**
  - [ ] Chaque prime est versée une fois, exactement, même si l'objectif n'est pas celui affiché ; démolir puis reconstruire ne repaie pas.
  - [ ] Un profil du prototype (objectifs 1 à 10 réussis) voit directement l'objectif 11 après migration.
  - [ ] À tout instant de la 1re heure de l'alpha, une ligne d'objectif est affichée (DEC-020).

#### A5. Le Guide des Neiges (Socle)
- **Piliers** : gestion, exploration légère. **But** : un jugement extérieur sur toute la station, qui remplace les étoiles comme échelle longue (la réputation sature vers 92–94 dès 25 min dans la simulation du prototype : les 3 étoiles ne suffisent plus à guider).
- **Règles.** Un inspecteur incognito visite la station toutes les 25 min de station ouverte (±5 min, tirage serveur), 1re visite 10 min après la réussite de l'objectif 10 (début de l'alpha ; 0:35 au parcours conseillé). Il est **un figurant visible** avec un indice (carnet rouge), signalé discrètement dans Mountain Pulse. Il note 5 critères sur 20 pendant sa visite (≈ 5 min) : pistes (usure, GDD v1.3), remontées (attente), accueil (location et école), restauration (café, bar), beauté (note de beauté, GDD v1.3). Total sur 100 → flocons : < 30 : 1 ; 30–49 : 2 ; 50–69 : 3 ; 70–84 : 4 ; ≥ 85 : 5 (seuils **à recaler** sur les notes v1.3). Plaque à l'entrée de la station.
- **Argent (D11).** Prime **une seule fois par niveau atteint pour la première fois** : 2 flocons 100 €, 3 : 250 €, 4 : 500 €, 5 : 900 € (≈ 2 à 3 min de revenu au moment simulé). Multiplicateur d'arrivées +10 % par flocon au-delà de 2, pendant 60 min de station ouverte (3 jours de jeu). Tous les multiplicateurs temporaires se cumulent avec un **plafond de +50 %**. La note peut baisser ; une prime n'est jamais reprise.
- **Système** : nouveau `GuideService` (serveur, aucune Remote), attributs `Flakes`, `BestFlakes`, `GuideVisitUntil` ; 1 coffre par nouveau niveau (B4).
- **CA**
  - [ ] Avec `DebugStep`, une visite produit une note reproductible pour un état donné (mêmes entrées → même note).
  - [ ] Atteindre 4 flocons d'un coup verse 250 € + 500 € une seule fois ; redescendre à 3 puis remonter à 4 ne repaie rien.
  - [ ] Le multiplicateur actif est visible (HUD) et s'arrête après 60 min de station ouverte ; la somme des multiplicateurs ne dépasse jamais +50 %.
  - [ ] Aucune Remote ne permet de déclencher une visite ou de fixer une note.

#### A6. Mountain Pulse, version simple (Socle)
- **Piliers** : gestion. **But** : voir d'un coup d'œil ce qui coince, sans menu (audit : système signature le plus rentable).
- **Règles.** Vue superposée activable (touche à choisir par l'UI/UX, manette d'abord) : carte des humeurs par lieu (file, location, café, bar, pistes) en 3 couleurs + symboles (daltonisme), note de beauté et de service de la station (GDD v1.3), les **3 problèmes principaux** avec l'action conseillée et un bouton « y aller » (caméra de construction). Lecture seule.
- **Système** : VisitorService publie un résumé agrégé toutes les 5 s (`PulseState`, ToClient non fiable, ≤ 200 octets, seulement au joueur présent dans sa vallée) ; affichage client (UI/UX).
- **CA**
  - [ ] Avec une file de 10 au téléski, Pulse affiche « file au téléski » en tête en moins de 10 s, avec l'action « Améliorer » ou « Télésiège ».
  - [ ] Entièrement pilotable à la manette PS5 ; lisible sans couleur (symboles).
  - [ ] Aucune Remote ToServer ; un `FireServer` client sur `PulseState` est compté `direction`.

#### A7. Neige et beau temps (Socle, réduit)
- **But** : une raison visuelle et économique d'attendre la météo. Beau temps par défaut ; **chute de neige une nuit sur trois** (toutes les 60 min) : l'usure des pistes est remise à zéro (GDD v1.3) et le jour suivant (20 min) a un multiplicateur « poudreuse » de +15 % (dans le plafond de +50 %). Densité des flocons réglable (Paramètres existants) ; aucune tempête en alpha.
- **CA**
  - [ ] Une chute de neige remet l'usure à zéro et active +15 % pendant exactement un jour de jeu.
  - [ ] Qualité graphique basse sur mobile : ≥ 30 images/s pendant la chute de neige (mesure QA).

### Bloc B — Raisons de revenir

#### B1. Gains hors ligne plafonnés (Socle)
- **But** : retrouver un peu d'argent au retour sans que l'absence vaille le jeu (DEC-011 et DEC-013 : 0 jusqu'à l'alpha ; D11 : plafonnés).
- **Règles (proposé).** Gain = revenu de référence × taux × min(absence, 2 h). Taux : 15 % + 5 % par rôle d'employé occupé, **max 25 %**. Revenu de référence = revenu clients moyen par minute des 10 dernières minutes de station ouverte de la session précédente, calculé et stocké par le serveur (`offlineRefCents`, borné). Rien si la station était fermée au départ, si l'absence fait moins de 5 min, ou si l'horloge est incohérente (date future). Versé **une fois** au chargement (horodatage consommé), carte « Pendant ton absence, tes skieurs ont rapporté X € ». Une téléportation « Jouer seul » n'est pas une absence.
- **Simulé** : 2 h d'absence = 18 min de jeu actif sans employé, 30 min au maximum ; le jeu actif rapporte 4 à 7 fois plus sur la même durée.
- **Système** : EconomyService (raison de crédit réservée `Offline`, payeur unique comme `Objective`), PlayerDataService (`lastLogoutAt`, `offlineRefCents`), aucune Remote.
- **CA**
  - [ ] Absence de 4 min : 0 €. Absence de 1 h, référence 100 €/min, 0 rôle : 900,00 € exactement. Absence de 3 h ou de 30 jours : plafond de 2 h.
  - [ ] Date de départ dans le futur : 0 €, aucune erreur, aucun débit.
  - [ ] Reconnexion immédiate après un versement : pas de second versement du même montant.
  - [ ] Station fermée au départ : 0 €.

#### B2. Récompense de retour, cumulable et jamais perdue (Socle)
> **Remplacé le 2026-12-07 par le cadeau du jour sur 7 jours (DEC-047)** : `docs/design/ARBRE_COMPETENCES_XP.md` §3.1 (rien n'est perdu si un jour est manqué, 20 h entre deux cadeaux, Remote `DailyGiftOpen`). Il n'y a pas de récompense de retour en plus. Le texte ci-dessous est gardé pour l'historique ; ne pas le coder.

- **Règles (proposé).** Une récompense par tranche de 20 h réelles depuis la dernière, **cumul jusqu'à 3**, jamais perdue, sans série ni compte à rebours (audit). Chacune : 3 min du revenu de référence (minimum 15 €) + 1 coffre. Remise par le gardien (texte court) ou par une carte du HUD avant l'achat de la cabane.
- **Simulé** : 3 jours d'absence = 30 min (hors ligne) + 9 min (retour) de revenu ; reste minoritaire face au jeu actif.
- **CA**
  - [ ] Absence de 3 jours : 3 récompenses ; de 10 jours : 3 ; de 19 h : 0.
  - [ ] Aucune Remote de réclamation : versement serveur au chargement, idempotent.

#### B3. Cabane dans les arbres (D9) (Socle)
- **Piliers** : construction, exploration, social optionnel. **But** : premier objectif long terme, un lieu à soi qui se voit depuis les pistes.
- **Règles (proposé).** Site fixe par vallée, en lisière de forêt au-dessus du front de neige (gabarit). Débloquée par 1 étoile, prix **2 400 €** (≈ 30 à 45 min de revenu au moment de l'achat), **non démolissable**, jamais en Robux. Visible dès l'étoile avec son prix et le temps estimé. Avantages modestes (audit) :
  1. **Point d'apparition au choix** : cabane ou front de neige.
  2. **Coffre de rangement** : ranger une décoration posée au lieu de la démolir (prix payé conservé, repose gratuite) ; stocke aussi les objets de coffres (B4).
  3. **Carnet du gardien** : indique la direction des découvertes cachées non trouvées à moins de 150 m.
  - Intérieur : 30 objets au plus (mobilier de 50 € à 500 €, **cosmétique**, sans effet de simulation), sauvegardés dans un plafond séparé (audit : « plafond d'objets par chalet »). Intérieur chargé seulement quand un joueur est proche. Visitable par les autres joueurs (D9) ; seul le propriétaire modifie.
  - Refuge et grand chalet : après l'alpha. Score de chaleur, soirées, livre d'or : après l'alpha.
- **Simulé** : achetée à 0:53 au parcours conseillé, à 0:51 si le joueur la vise d'abord (il retarde alors le télésiège sans blocage).
- **Dépendances** : forêts (phase 3) ; modèle Art lot E (bloqué jusqu'à la validation de cette spécification) ; schéma de sauvegarde de l'alpha (v6).
- **Système** : nouveau `ChaletService`, Remotes `ChaletBuy`, `ChaletPlace`, `ChaletRemove` ; cinématique de palier (D1).
- **CA**
  - [ ] Avant 1 étoile, l'achat est refusé ; après, il débite exactement 2 400,00 € une seule fois ; un second achat est refusé.
  - [ ] Après reconnexion : cabane, intérieur (positions, rotations) et point d'apparition choisi identiques.
  - [ ] Un autre joueur entre dans la cabane mais ne peut rien poser ni retirer (requête forgée refusée).
  - [ ] Le 31e objet intérieur est refusé (`Cap`) ; aucun objet intérieur ne change la satisfaction, la réputation ou les arrivées.
  - [ ] Ranger une décoration puis la reposer ne crée ni ne détruit d'argent.

#### B4. Découvertes cachées et coffres gagnables en jouant (Socle)
- **Piliers** : exploration, fidélisation. **But** : une récompense à explorer le massif (D1 : massif commun explorable) et une collection à compléter, **sans argent ni Robux**.
- **Découvertes** : 12 en alpha (6 dans le massif commun, 6 dans le gabarit de vallée, donc identiques pour tous) ; chacune donne 1 coffre une fois par sauvegarde et une entrée dans un carnet. Détection **côté serveur** (distance du personnage ≤ 8 m, contrôle toutes les secondes, contrôle de vitesse grossier) : aucune Remote de réclamation.
- **Coffres** : contenu **uniquement cosmétique** et sous forme de **variantes d'apparence d'objets gratuits** (sapin illuminé, banc sculpté, lampadaire lanterne, façades de location et de café, mobilier de cabane) : une variante a exactement l'effet et le plafond de l'objet gratuit. 24 objets en alpha : 12 communs, 7 rares, 4 épiques, 1 légendaire ; chances **70 / 22 / 7 / 1 %** affichées avant l'ouverture (total 100 %). Résultat tiré par le serveur **avant** l'animation (3 s, passable), aucun faux « presque gagné ». Doublon → éclats (5 / 15 / 40 / 120) ; atelier : choisir un objet manquant pour 20 / 60 / 160 / 480 éclats. Ni échange, ni revente, **aucun achat** en alpha (DEC-009).
- **Sources en alpha** : 12 découvertes, 4 nouveaux niveaux du Guide, 3 objectifs (télésiège, hôtel, cabane), récompenses de retour : ≈ 20 coffres dans les 3 premières heures.
- **Simulé** (4 000 tirages) : collection complète en **82 ouvertures (médiane)**, 121 pour 90 % des joueurs ; on finit toujours par tout avoir grâce aux éclats.
- **Système** : `ChestService` (aléa `Random` serveur), `DiscoveryService` ; Remotes `ChestOpen`, `ShardCraft` (débit 2 / 0,5) ; inventaire partagé station + cabane.
- **CA**
  - [ ] Ouvrir un coffre sans coffre en stock est refusé ; 10 000 ouvertures en Studio donnent 70 / 22 / 7 / 1 % à ±1,5 point.
  - [ ] Un doublon donne le bon nombre d'éclats ; l'atelier refuse un objet déjà possédé ou des éclats insuffisants.
  - [ ] Une variante posée donne la même satisfaction et compte dans le même plafond que l'objet gratuit.
  - [ ] Une découverte ne donne son coffre qu'une fois ; aucune Remote ne permet de la réclamer.
  - [ ] Aucun bouton d'achat, aucun prix en Robux n'apparaît.

### Bloc C — Serveurs et social (D1, D8)

#### C1. « Jouer seul » sur serveur privé (Socle)
- **Règles.** Bouton dans le menu : sauvegarde, libération du verrou, téléportation vers un serveur réservé à ce joueur (TechnicalArchitecture §1) ; même sauvegarde. Bouton « Rejoindre un serveur public » pour revenir. Débit : 1 demande par minute. Libération du verrou par `MessagingService` (TechnicalArchitecture §5, prévu pour l'alpha).
- **CA**
  - [ ] Solde, station, cabane, inventaire et objectifs identiques avant et après la téléportation (dans les deux sens).
  - [ ] Personne d'autre ne peut rejoindre le serveur privé.
  - [ ] Jamais deux sessions actives sur la même sauvegarde (test sur la place publiée, deux serveurs).
  - [ ] Téléportation réussie en moins de 30 s dans 9 cas sur 10 ; en cas d'échec, le joueur reste sur son serveur, rien n'est perdu.
  - [ ] La téléportation ne déclenche ni gain hors ligne ni récompense de retour.

#### C2. Visites encadrées et collaborateur (D8) (Socle)
- **Visites** : on peut déjà skier chez le voisin. Ajout : liste des stations du serveur et téléportation à l'entrée d'une vallée (débit 1 / 30 s), et le « j'aime » d'une station (1 par station et par jour, sans effet d'argent).
- **Collaborateur (D8)** : le propriétaire donne la permission à un joueur présent sur le serveur (qui accepte). Le collaborateur pose et améliore **avec l'argent du propriétaire**, dans un **plafond de dépense par session** (proposé : 10 % du solde au moment de l'accord, au plus 5 000 €), ne démolit pas, ne touche ni aux employés, ni à la cabane, ni à l'inventaire. **Journal** des 50 dernières actions visible par le propriétaire (qui, quoi, combien). La permission n'est pas sauvegardée : elle cesse quand l'un des deux part. Aucun argent ne passe d'un joueur à l'autre.
- **Bonus de coopération (D1 : un bonus, jamais un accès)** : 1 coffre par jour au plus pour le collaborateur après 5 actions.
- **Système** : nouveau module `src/server/Permissions` (TechnicalArchitecture §1) ; Remotes `VisitTeleport`, `StationLike`, `CollabGrant`, `CollabRespond`, `CollabRevoke` ; Construction, Slope, Lift vérifient la permission et le plafond **dans le même pas** que le débit (règle « état avant argent »).
- **CA**
  - [ ] Sans permission, toute requête de construction dans la vallée d'un autre est refusée (`NotOwner`).
  - [ ] Avec permission : le solde du **propriétaire** est débité ; au-delà du plafond, refus `Funds` ; une démolition est refusée.
  - [ ] Chaque action du collaborateur apparaît dans le journal avec son montant exact.
  - [ ] Le départ de l'un des deux coupe la permission immédiatement.
  - [ ] Aucun objectif, aucune fonctionnalité ne demande un autre joueur (relecture de toute la liste par le QA).

### Bloc D — Mise en scène

#### D1. Vraies cinématiques (D12) (Socle, réduit)
- **Règles.** Celles de D12 (passables d'une touche, dans le moteur, vues par le seul joueur concerné, station qui tourne, mouvements adoucis, réglage « complètes, courtes, désactivées » déjà prévu dans `docs/ui/SETTINGS_SPEC.md`).
- **Arrivée réécrite (D13, DEC-028 ; DEC-016 remplacée)** : 1er lancement = prologue du chapitre 1 (survol de la vallée et des vestiges de Steve, lettre, accueil de Marcel, `docs/narrative/CHAPITRE_01_HERITAGE.md` §6.1) ; retours 5 à 8 s (survol de la station actuelle).
- **Paliers de l'alpha (5 à 15 s)** : première piste, première remontée, télésiège, premier hôtel, nouvelle note du Guide, cabane. Les autres (nouvelle vallée, sommet, visiteur légendaire, million, fin de saison) attendent leur contenu.
- **Économie** : aucune prime liée aux cinématiques en alpha (le premier million n'est pas atteint : 42 500 € de solde à 3 h simulées).
- **CA**
  - [ ] Chaque cinématique se passe d'une touche (Rond / B, Échap, bouton tactile) en moins de 0,5 s.
  - [ ] Pendant une cinématique, les recettes continuent (solde mesuré avant/après).
  - [ ] Réglage « désactivées » : aucune cinématique ne se lance, aucun effet de jeu.

### Bloc E — Étendue (à trancher, §7)
| Fonctionnalité | Audit | Recommandation |
|---|---|---|
| Visiteurs légendaires (4 raretés, Album) | Alpha, Important | Après G4, sauf si le socle avance vite : dépend de l'hôtel et du Guide. |
| Slalom chronométré, motoneige, courses | Alpha, Important | Après G4 : demande le ski du joueur (contrôleur dédié, difficulté « Moyenne »). |
| Cadeaux d'argent entre amis (plafond par jour) | Alpha, Amélioration | Après G4 : risque de transfert par faux comptes ; le « j'aime » suffit en alpha. |
| Plusieurs emplacements de sauvegarde | Alpha, Amélioration | Après G4 (format de sauvegarde, migration). |
| Joueur à bord des remontées | TechnicalArchitecture §9 : alpha | Après G4 : risque de désynchronisation ; les visiteurs suffisent pour le spectacle. |
| Annuler / rétablir (20 actions) | Audit : Indispensable (version simple) ; TechnicalArchitecture : alpha ; GDD : remplacé par la démolition remboursée | Contradiction à trancher (§8). |
| Service au comptoir par le joueur (action directe) | Skill « actif et gestionnaire » | À étudier : donnerait au serveur et au guichetier leur équivalent manuel. |
| Objectifs de la semaine, bonnes surprises | Audit | Après G4. |

## 4. Tableau des valeurs proposées (futur `Config/Economy`, alpha)
Montants en centimes entiers dans la Config. Report par le Lead Luau **après validation** et après la v1.3 du GDD.

| Clé proposée | Valeur | Clé proposée | Valeur |
|---|---|---|---|
| `Limits.MaxSlopes` / `MaxLifts` | 3 / 2 | `Visitors.MaxSimulated` | 80 (à mesurer) |
| `Attract` (piste 2 autre couleur / même couleur / piste 3 / télésiège / école / école niv. 2 / hôtel) | 0,30 / 0,10 / 0,15 / 0,50 / 0,15 / +0,05 / 0,20 | `Attract.LengthPer50m` / max par piste | 0,03 / 0,15 |
| `Lift.Chair` (coût, places, intervalle, vitesse) | 1 200 € ; 4 ; 8 s ; 5 m/s | `Prices.LiftPass` (1 / 2 remontées) | 5 € / 8 € |
| `School` (coût, niv. 2, part, prix) | 500 € ; 600 € ; 25 % puis 35 % ; 12 € | `Bar` (coût, part, prix) | 500 € ; 50 % ; 4 € |
| `Hotel` (coût, niv. 2, chambres, prix/nuit) | 1 400 € ; 1 250 € ; 16 puis 24 ; 45 € puis 70 € | `Hotel.Occupancy` | min(0,9 ; 0,4 + 0,1 × flocons) |
| `NightLights.Cost` | 300 € | `DayCycle` (jour, nuit, facteur nuit) | 15 min ; 5 min ; 0,6 |
| `Staff.Salary` (dameur / serveur / guichetier, par min ouverte) | 3 € / 2 € / 2 € | `Staff.Train` (niv. 2 / 3) | 250 € / 750 € |
| `Guide` (période, 1re visite, primes 2–5 flocons) | 25 min ; 10 min ; 100 / 250 / 500 / 900 € | `Multipliers.Cap` ; Guide ; poudreuse | +50 % ; +10 %/flocon > 2 pendant 60 min ; +15 % pendant 20 min |
| `Chalet.Treehouse` (coût, condition, objets) | 2 400 € ; 1 étoile ; 30 | `ChaletDecor` | 50 à 500 € (cosmétique) |
| `OfflineIncome` (taux, par rôle, max, plafond, absence min) | 15 % ; +5 % ; 25 % ; 2 h ; 5 min | `ReturnReward` (période, cumul, montant) | 20 h ; 3 ; 3 min de référence (min 15 €) + 1 coffre |
| `Chests` (chances C/R/E/L) | 70 / 22 / 7 / 1 % | `Shards` (doublon ; atelier) | 5/15/40/120 ; 20/60/160/480 |
| `Objectives` 11 à 23 | §3 A4 | `Collaborator.SpendCap` | 10 % du solde, max 5 000 € par session |

## 5. Simulation (résumé ; script complet en annexe A)
Modèle agrégé au pas de 10 s, qui prolonge la simulation détaillée du prototype : départ à 25:00 du parcours conseillé (solde 704,90 €, réputation 92,3, 54 €/min, contenu D3 acheté). Ne modélise ni l'usure ni les notes du GDD v1.3 : **à recaler** quand elles seront validées (l'autre instance prépare `tools/validation/economy_phase3_sim.py`, non lu ici : son état final à 25 min devra remplacer l'état de départ ci-dessus), puis à porter dans `tools/validation/economy_alpha_sim.py` (mon périmètre, hors de la tâche DEC-026).

**Avant / après** (même départ à 25:00, horizon 3 h de jeu) :

| Mesure | Avant (contenu D3 seul) | Après (alpha, parcours conseillé) |
|---|---|---|
| Revenu clients à 3 h | 54 €/min (45,46 €/min avec la nuit sans éclairage) | 389,91 €/min |
| Clients cumulés de 25 min à 3 h | ≈ 8 370 € (7 021,79 € avec la nuit) | 49 008,42 € |
| Primes cumulées | 0 € (tout est déjà réussi) | 4 040,00 € (14 % des revenus à 2 h, 8 % à 3 h) |
| Dernier achat qui rapporte | 15 min | 1:36 |
| Gains hors ligne, 2 h d'absence | 0 € (DEC-013) | 18 à 30 min de jeu actif |

**Repères du parcours conseillé** : 2e piste 0:25 ; télésiège 0:33 ; école 0:39 ; bar et éclairage 0:44 ; **cabane 0:53** ; hôtel et 3e piste 1:00 ; hôtel niv. 2 1:25 ; école niv. 2 1:36. Plus long écart entre deux achats : 8 min dans la 1re heure, 24 min sur 3 h. Solde à 3 h : 42 481,66 €.

**Contrôles (tous OK)** : écart ≤ 12 min dans la 1re heure ; ≤ 30 min sur 3 h ; cabane entre 50 et 90 min ; primes < 40 % des revenus à 45 min (36 %) et ≤ 30 % à 1 h (28 %), 2 h (14 %), 3 h (8 %) ; revenu à 3 h entre 150 et 400 €/min ; hors ligne 2 h ≤ 30 min de jeu actif ; < 5 min d'absence = 0 € ; parcours conseillé ≥ 2 × le joueur passif (8,6 ×) ; rentabilité de chaque élément rentable ≤ 30 min (pire : hôtel, 29 min).

**Limites constatées (honnêtes)** :
- **Le contenu s'épuise vers 1 h 40** : ensuite, l'argent s'accumule (42 500 € à 3 h) sans rien d'utile à acheter, hors mobilier de cabane. C'est la même limite assumée que le prototype après 15 min, mais elle pèse sur l'indicateur « retour à J1 » de G4 (point à trancher n° 2).
- La nuit sans éclairage coûte ~16 % de revenu au joueur passif par rapport au prototype (45,46 contre 54 €/min) : voulu (raison d'acheter l'éclairage), mais à surveiller en test.
- La réputation sature vers 92–94 : elle ne guide plus après 25 min ; le Guide des Neiges prend le relais.
- Les effets des employés sur la satisfaction et l'usure ne sont pas simulés (dépendent du GDD v1.3).

## 6. Ordre de développement recommandé (petits lots)
Règles : 2 agents en parallèle au plus (DEC-002) ; contrats `src/shared/Types` écrits par le Lead Luau avant tout autre code ; chaque lot finit par une vérification en jeu et une relecture sécurité du QA.

| Lot | Contenu | Peut démarrer | Agents |
|---|---|---|---|
| **0. Préparation (sans code de jeu)** | Modèles Art : télésiège (lot D), cabane (lot E), hôtel, école, bar, 24 variantes cosmétiques ; proposition de gabarit (2e couloir, zone « Altitude », sites hôtel et cabane) ; protocole G4 et mesure de performance « 80 visiteurs » par le QA | **Dès la validation de cette spécification** (avant G3) | Art, QA, Lead (gabarit, en conception) |
| 1. Socle technique | Schéma de sauvegarde de l'alpha (v6 : la phase 3 passe déjà à la v5 dans la copie de travail) + migration v5 → v6 ; Config alpha ; plafonds ; `DayCycleService` ; libération du verrou par `MessagingService` ; catalogue des nouvelles Remotes | Après G2 + G3 | Lead, puis QA |
| 2. Domaine agrandi | 2e et 3e piste, télésiège, forfait domaine, attractivité, objectifs 11 à 13, extension de la simulation détaillée | Après le lot 1 | Lead + Game & Economy (simulation) |
| 3. Services | École, bar, éclairage, hôtel, jour et nuit, objectifs 14 à 17 et 20 à 23 | Après le lot 2 | Lead, UI/UX (fiches) |
| 4. Employés et retour | ~~`StaffService`~~, gains hors ligne, ~~récompense de retour~~ (**employés et cadeau du jour : remplacés par la refonte, DEC-047** ; reste : gains hors ligne) | Après le lot 3 et la v1.3 codée (dameuse) | Lead, QA (abus) |
| 5. Guide et Pulse | `GuideService`, Mountain Pulse, chute de neige | Après le lot 4 et les notes de beauté et de service codées (v1.3) | Lead, UI/UX |
| 6. Cabane et coffres | `ChaletService`, découvertes, coffres, éclats, atelier | Après le lot 1 (indépendant des lots 2 à 5) et les forêts | Lead, UI/UX, Art |
| 7. Serveurs et social | « Jouer seul », visites, collaborateur, module `Permissions` | Après le lot 1 ; test sur la place publiée (action du propriétaire) | Lead, QA (sécurité) |
| 8. Cinématiques | Arrivée réécrite, 6 paliers | Après les lots 2, 3 et 6 (contenu à montrer) et l'outil de caméra de la phase 3 | Lead, UI/UX, Narrative Designer (actif, DEC-028), Animation Specialist (réactivé à l'alpha, DEC-029 point 8) |
| 9. Équilibrage et G4 | Mesures en jeu contre la simulation, 10 testeurs, performance | Après les lots 1 à 8 | Game & Economy, QA |

Chemin le plus court vers un test joueur utile : lots 1 → 2 → 3 → 6 (cabane) → 7 (« Jouer seul ») ; les lots 4, 5 et 8 enrichissent.

## 7. Points à trancher par le propriétaire (classés, avec recommandation)
Rien n'est décidé à sa place. Monétisation : aucune dans ce document.

1. **Critères de la porte G4** (§1) et de G3 : le schéma de l'audit n'est pas lisible dans le dépôt. *Recommandation* : valider le tableau du §1 ou recopier le texte des portes G3 et G4 dans `docs/Decisions.md`.
2. **Périmètre de l'alpha** : socle du §3 (blocs A à D) seul, ou avec une partie de l'étendue (bloc E). *Recommandation* : socle seul ; visiteurs légendaires en premier ajout si le temps le permet. Le contenu s'épuise vers 1 h 40 : accepter cette limite pour G4, ou ajouter un 2e secteur / le refuge (grosse charge Art et terrain).
3. **Place du télésiège** : (a) 2e couloir de remontée dans le gabarit (modifie `ValleyTemplate` et `BuildMountain`, terrain toujours fixe, D2) ; (b) le télésiège remplace le téléski dans le même couloir. *Recommandation* : (a), car « file au téléski → télésiège » est le meilleur problème lisible de l'alpha, et deux remontées justifient le forfait domaine.
4. **Jour et nuit en alpha** (cycle de 20 min, arrivées à 60 % la nuit sans éclairage). *Recommandation* : oui ; sinon l'hôtel paie à l'arrivée et l'éclairage disparaît.
5. **Gains hors ligne** : 15 % + 5 % par rôle, max 25 %, plafond 2 h, absence minimale 5 min. *Recommandation* : oui (D11, DEC-013 levé à l'alpha).
6. **Récompense de retour** : argent (3 min de revenu) + 1 coffre toutes les 20 h, cumul 3. *Recommandation* : oui.
7. **Cabane** : 2 400 €, 1 étoile, non démolissable, 3 avantages listés, refuge et grand chalet après l'alpha. *Recommandation* : oui (débloque le lot E de l'Art).
8. **Cinématiques** : *tranché (DEC-029 point 8)* : l'Animation Specialist est réactivé à l'alpha pour les cinématiques ; le Narrative Designer est déjà actif depuis D13 (DEC-028) et écrit les textes (la recommandation initiale « pas de réactivation, textes par le Studio Director » est abandonnée).
9. **Coffres** : variantes d'apparence seulement, 24 objets, 70/22/7/1 %, éclats, aucun achat. *Recommandation* : oui.
10. **Collaborateur (D8)** : plafond de 10 % du solde (max 5 000 €) par session, pas de démolition, permission non sauvegardée. *Recommandation* : oui.
11. **Annuler / rétablir** : voir §8 (contradiction). *Recommandation* : garder la démolition remboursée à 100 % (GDD) et reporter l'historique après G4.

## 8. Contradictions relevées entre documents (signalées, non tranchées)
1. **Plan en 6 phases et portes** : décrit par un schéma intégré à l'audit, illisible dans le dépôt ; G3 et G4 n'ont aucun critère écrit. `.claude/agents/01-game-economy-designer.md` et l'audit renvoient pourtant à G4 pour la boutique.
2. **Annuler / rétablir** : audit « Indispensable (version simple), 20 actions » ; TechnicalArchitecture §9 « prévu pour l'alpha » ; GDD §3 « annuler/rétablir (remplacé par la démolition remboursée) ».
3. **Gardien et histoire d'héritage** : *résolue par D13 (DEC-028), DEC-030 et DEC-031*. La vallée du joueur démarre avec les vestiges de Steve (DEC-016 est remplacée) ; le gardien est Marcel ; l'arrivée est le prologue du chapitre 1 ; la vieille buvette de la vallée (réparable en café) est distincte du refuge D9 du chapitre 8 (DEC-031 point 4). Valeurs : GDD v1.4 §11.
4. **D7** : DEC-007 et l'audit disent « import manuel par le créateur » ; DEC-025 lève D7 (import par Claude via Studio). Les lots Art de l'alpha suivront DEC-025 sauf avis contraire.
5. **Gabarit et alpha** : `Limits.SchemaMaxLifts` = 4 et `SchemaMaxSlopes` = 8 prévoient plusieurs remontées, mais `ValleyTemplate` n'a qu'un couloir de remontée (point n° 3).
6. **Visiteurs simulés** : `Economy.Visitors.MaxSimulated` = 40 (prototype, vérifié au chargement) ; l'alpha a besoin de 80 (A1). TechnicalArchitecture §6 borne `VisitorService` à 1 ms par tic pour 6 vallées : à remesurer.
7. **Guide « pendant plusieurs jours »** (audit, idée 2) : sans jour de jeu au prototype, cela n'a pas de sens ; interprété ici en jours de jeu de 20 min (60 min = 3 jours).

## 9. Risques
| Risque | Probabilité | Impact | Parade |
|---|---|---|---|
| R1. Performance mobile : 80 visiteurs simulés, sièges animés, nuit éclairée, neige, intérieur de cabane | Élevée | Critique | Affichés toujours ≤ 15 ; sièges animés côté client et seulement dans sa vallée ; peu de vraies lumières (néons + quelques `PointLight`) ; densité de neige réglable ; intérieur chargé à proximité seulement ; mesure QA dès le lot 0 sur téléphone d'entrée de gamme et PS5. |
| R2. Coût serveur : 6 vallées × 80 visiteurs, Guide, Pulse | Moyenne | Élevé | Simulation agrégée inchangée ; `PulseState` toutes les 5 s ; microprofiler au lot 2. |
| R3. Sécurité des Remotes (≈ 15 nouvelles) | Élevée | Élevé | Intentions seulement ; aucune Remote pour primes, hors ligne, retour, découvertes, notes ; `Guard` + débit + propriété + permission dans le même pas que le débit ; aléa des coffres côté serveur ; relecture QA à chaque lot. |
| R4. Abus du hors ligne et du retour (horloge, sauts de serveur, « Jouer seul ») | Moyenne | Élevé | `os.time()` serveur seulement, date future = 0, horodatage consommé une fois, verrou de session, téléportation marquée. |
| R5. Collaborateur qui vide la caisse | Moyenne | Moyen | Plafond par session, pas de démolition, journal, permission non sauvegardée, accord explicite du propriétaire. |
| R6. Multijoueur 4 à 6 (D1) : conflits dans une vallée, joueur qui part pendant une action | Moyenne | Moyen | Une décision par pas synchrone ; permission coupée au départ ; cinématiques et Pulse locaux ; rien ne dépend d'un autre joueur (CA de C2). |
| R7. Sauvegarde : schéma v6 (cabane, inventaire, éclats, employés, référence hors ligne) | Moyenne | Critique | Migration pure et testée, plafonds par champ, estimation < 16 Ko, garde contre la re-migration (E2-02). |
| R8. Dérive du périmètre | Très élevée | Critique | Socle seulement ; bloc E en backlog ; toute idée nouvelle va au §10. |
| R9. Équilibrage dépendant du GDD v1.3 non encore validé | Élevée | Moyen | Valeurs « à recaler » ; simulation rejouée après la v1.3 ; mesures en jeu au lot 9. |
| R10. Charge Art (télésiège ≤ 30 000 triangles, hôtel, école, bar, cabane, 24 variantes) | Élevée | Moyen | Lot 0 démarré dès la validation ; variantes = recolorations et petits ajouts. |
| R11. Manette PS5 (D6) : Pulse, atelier, coffres, cinématiques | Moyenne | Moyen | UI/UX d'abord à la manette ; test PS5 à la porte G4. |

## 10. Après l'alpha (backlog, rien de supprimé)
Refuge et grand chalet (D9), score de chaleur, soirées, livre d'or, belvédère ; visiteurs légendaires et Album ; courses, slalom, motoneige, ski et luge du joueur ; cadeaux d'argent plafonnés ; plusieurs emplacements de sauvegarde ; joueur à bord des remontées ; habitués nommés ; spécialisations (familiale, sportive) ; nouvelle vallée ou 2e secteur ; tempête et aurores ; objectifs de la semaine, bonnes surprises ; saisons ; boutique Robux (DEC-009 : conception sur feu vert écrit, au plus tôt après G4).

## Annexe A — Script de simulation (exécuté localement le 2026-12-06)
Commande : `py -I economy_alpha_sim.py` (copie de travail hors du dépôt, Python 3.13, sans dépendance). Sortie : « Résultat : tous les contrôles passent ». À déplacer dans `tools/validation/economy_alpha_sim.py` lors d'une tâche autorisée.

<details>
<summary>economy_alpha_sim.py</summary>

```python
"""Simulation macro de l'alpha (phase 4) de Mountain Empire Tycoon. Valeurs PROPOSÉES (docs/design/PHASE4_ALPHA_SPEC.md).

Usage : py -I economy_alpha_sim.py   (Python 3 standard, déterministe)
Modèle volontairement agrégé (pas de 10 s), qui prolonge la simulation détaillée du prototype
(tools/validation/economy_d3_sim.py) : état de départ = parcours conseillé à 25:00 (solde 704,90 €,
réputation 92,3, 54 €/min, tout le contenu D3 acheté, objectifs 1 à 10 réussis).
- arrivées/min = (2 + 0,04 x réputation) x attractivité x facteur nuit x multiplicateurs (plafond +50 %),
  bornées par la capacité des remontées et par le plafond de visiteurs simulés (présents = arrivées x séjour) ;
- dépense par visiteur = forfait (5 € ; 8 € « forfait domaine » avec 2 remontées) + location 3 € x 0,5
  + chocolat 2,50 € x 0,95 + école 12 € x 0,25 + bar d'altitude 4 € x 0,5 ;
- hôtel : nuitées payées à l'aube (chambres x taux d'occupation x prix) ; jour de jeu = 20 min (15 jour + 5 nuit) ;
- D11 : aucune somme sans clients ; primes ponctuelles ; salaires = dépense pendant que la station est ouverte ;
- ce modèle ne rejoue ni l'usure des pistes ni les notes de beauté et de service du GDD v1.3 (en cours) :
  à recaler quand ces valeurs seront validées.
"""
from __future__ import annotations

import random
import sys

DT = 10  # secondes


def eur(x: float) -> int:
    return round(x * 100)


def fmt(c: float) -> str:
    c = int(round(c))
    s = "-" if c < 0 else ""
    c = abs(c)
    return f"{s}{c // 100:,}".replace(",", " ") + f",{c % 100:02d} €"


def mmss(t: int | None) -> str:
    return "jamais" if t is None else f"{t // 3600}:{t // 60 % 60:02d}:{t % 60:02d}"


A = {  # valeurs proposées pour l'alpha
    "start_t": 25 * 60, "start_balance": 70490, "start_rep": 92.3, "start_skiers": 106, "start_cocoa": 64,
    "stay_min": 4.6, "sim_cap": 80,
    "attract": {"piste2": 0.30, "piste3": 0.15, "chair": 0.50, "school": 0.15, "hotel": 0.20},
    "cap_teleski2": 6.0, "cap_chair": 15.0,  # skieurs/min (2 descentes)
    "pass": {1: eur(5), 2: eur(8)}, "rental": eur(3) * 0.5, "cafe": eur(2.5) * 0.95,
    "school": eur(12) * 0.25, "bar": eur(4) * 0.5,
    "day_len": 20 * 60, "night_len": 5 * 60, "night_factor": 0.6,
    "hotel_rooms": 16, "hotel_night": eur(45),
    "salary_per_min": {"dameur": eur(3), "serveur": eur(2), "guichetier": eur(2)},
    "guide_period": 25 * 60, "guide_first": 35 * 60,
    "guide_prime": {2: eur(100), 3: eur(250), 4: eur(500), 5: eur(900)},  # une fois par niveau atteint
    "guide_boost_per_flake": 0.10, "guide_boost_len": 60 * 60, "mult_cap": 0.50,
    "cost": {"piste2": eur(72), "piste3": eur(75), "school": eur(500), "light": eur(300), "chair": eur(1200),
             "bar": eur(500), "cabane": eur(2400), "hotel": eur(1400), "school_up": eur(600), "hotel_up": eur(1250), "cabane_deco": eur(500)},
    "offline_rate": 0.15, "offline_per_role": 0.05, "offline_max_rate": 0.25, "offline_cap_min": 120,
    "offline_min_absence": 5,
}

# (id, texte, condition, prime) : suite des 10 objectifs du prototype ; condition évaluée sur l'état
OBJ = [
    ("Slope2", "Ouvre une 2e piste d'une autre couleur", lambda s: "piste2" in s.own, eur(100)),
    ("Hire1", "Embauche ton premier employé", lambda s: len(s.staff) >= 1, eur(50)),
    ("Welcome200", "Accueille 200 skieurs (débloque l'école de ski)", lambda s: s.skiers >= 200, eur(120)),
    ("School", "Construis l'école de ski", lambda s: "school" in s.own, eur(120)),
    ("Flakes2", "Obtiens 2 flocons du Guide des Neiges", lambda s: s.flakes >= 2, 0),
    ("Chair", "Ouvre le télésiège", lambda s: "chair" in s.own, eur(200)),
    ("Cocoa200", "Sers 200 chocolats (débloque le bar d'altitude)", lambda s: s.cocoa >= 200, eur(150)),
    ("Bar", "Construis le bar d'altitude", lambda s: "bar" in s.own, eur(200)),
    ("Cabane", "Achète ta cabane dans les arbres", lambda s: "cabane" in s.own, 0),
    ("Flakes3", "Obtiens 3 flocons (débloque l'hôtel)", lambda s: s.flakes >= 3, 0),
    ("Hotel", "Construis ton premier hôtel", lambda s: "hotel" in s.own, eur(450)),
    ("Welcome1000", "Accueille 1 000 skieurs", lambda s: s.skiers >= 1000, eur(500)),
    ("Slope3", "Ouvre une 3e piste", lambda s: "piste3" in s.own, eur(400)),
]
UNLOCK = {  # élément -> condition de déblocage (idée 5 de l'audit : un objectif débloque, l'argent achète)
    "piste2": lambda s: True,                      # objectif 10 « Accueille 100 skieurs » déjà réussi à 25:00
    "dameur": lambda s: True, "serveur": lambda s: True, "guichetier": lambda s: True,
    "school": lambda s: s.skiers >= 200,
    "light": lambda s: "chair" in s.own,
    "chair": lambda s: "piste2" in s.own,
    "bar": lambda s: s.cocoa >= 200 and "chair" in s.own,
    "cabane": lambda s: True,                      # 1 étoile (acquise au prototype)
    "hotel": lambda s: s.flakes >= 3,
    "piste3": lambda s: "chair" in s.own,
    "school_up": lambda s: s.skiers >= 1000,
    "hotel_up": lambda s: s.flakes >= 5,
    "cabane_deco": lambda s: "cabane" in s.own,
}
PLAN = ["piste2", "dameur", "chair", "school", "bar", "light", "serveur", "cabane", "hotel", "guichetier", "piste3", "hotel_up",
        "cabane_deco", "school_up", "cabane_deco", "cabane_deco", "cabane_deco"]
PLAN_CABANE_FIRST = ["piste2", "dameur", "cabane", "chair", "school", "bar", "light", "serveur", "hotel", "guichetier", "piste3"]
PLAN_PASSIVE: list[str] = []
REVENUE_ITEMS = {"piste2", "piste3", "school", "light", "chair", "bar", "hotel", "school_up", "hotel_up"}


class Sim:
    def __init__(self, plan, label):
        self.plan, self.label = list(plan), label
        self.t = A["start_t"]
        self.bal = A["start_balance"]
        self.rep = A["start_rep"]
        self.skiers, self.cocoa = A["start_skiers"], A["start_cocoa"]
        self.own: set[str] = set()
        self.staff: set[str] = set()
        self.flakes = 1
        self.best_flakes = 1
        self.boost_until = 0
        self.boost = 0.0
        self.obj_done: set[str] = set()
        self.clients = 0.0
        self.bonus = 0.0
        self.salaries = 0.0
        self.log: list[tuple[int, str]] = []
        self.buys: list[tuple[int, str, int]] = []
        self.rows: list[tuple] = []
        self.arr_acc = 0.0
        self.min_clients: list[float] = []
        self.next_guide = A["guide_first"]
        self.rev_window: list[float] = []

    def hotel_rooms(self):
        return 24 if "hotel_up" in self.own else A["hotel_rooms"]

    def hotel_price(self):
        return eur(70) if "hotel_up" in self.own else A["hotel_night"]

    def remontees(self):
        return 1 + ("chair" in self.own)

    def night(self):
        return (self.t % A["day_len"]) >= A["day_len"] - A["night_len"]

    def flakes_now(self):
        f = 1
        f += "piste2" in self.own
        f += ("school" in self.own) or ("hotel" in self.own)
        f += "chair" in self.own and "bar" in self.own
        f += "hotel" in self.own and "piste3" in self.own
        return min(5, f)

    def spend_per_visitor(self):
        s = A["pass"][self.remontees()] + A["rental"] + A["cafe"]
        if "school" in self.own:
            s += A["school"] * (1.4 if "school_up" in self.own else 1.0)
        if "bar" in self.own:
            s += A["bar"]
        return s

    def arrivals_per_min(self):
        att = 1.0 + sum(v for k, v in A["attract"].items() if k in self.own) + 0.05 * ("school_up" in self.own)
        a = (2 + 0.04 * self.rep) * att
        if self.night() and "light" not in self.own:
            a *= A["night_factor"]
        mult = self.boost if self.t < self.boost_until else 0.0
        a *= 1 + min(mult, A["mult_cap"])
        cap = A["cap_teleski2"] + (A["cap_chair"] if "chair" in self.own else 0)
        cap_sim = A["sim_cap"] / A["stay_min"]
        return min(a, cap, cap_sim)

    def pay_bonus(self, cents, why):
        if cents > 0:
            self.bal += cents
            self.bonus += cents
            self.log.append((self.t, f"prime {fmt(cents)} : {why}"))

    def step(self):
        a = self.arrivals_per_min() * DT / 60
        self.arr_acc += a
        spend = a * self.spend_per_visitor()
        self.skiers += a
        self.cocoa += a * 0.95
        self.bal += spend
        self.clients += spend
        self.rev_window.append(spend)
        # salaires (station ouverte), jamais de dette : employé en pause si le solde ne suffit pas
        sal = sum(A["salary_per_min"][r] for r in self.staff) * DT / 60
        if self.bal >= sal:
            self.bal -= sal
            self.salaries += sal
        # aube : nuitées de l'hôtel
        if "hotel" in self.own and self.t % A["day_len"] == 0:
            occ = min(0.9, 0.4 + 0.1 * self.flakes)
            n = self.hotel_rooms() * occ * self.hotel_price()
            self.bal += n
            self.clients += n
            self.rev_window[-1] += n
        # Guide des Neiges
        if self.t >= self.next_guide:
            self.next_guide = self.t + A["guide_period"]
            self.flakes = self.flakes_now()
            self.log.append((self.t, f"Guide des Neiges : {self.flakes} flocon(s)"))
            if self.flakes > self.best_flakes:
                for lvl in range(self.best_flakes + 1, self.flakes + 1):
                    self.pay_bonus(A["guide_prime"].get(lvl, 0), f"nouvelle note {lvl} flocons")
                self.best_flakes = self.flakes
            if self.flakes >= 3:
                self.boost = A["guide_boost_per_flake"] * (self.flakes - 2)
                self.boost_until = self.t + A["guide_boost_len"]
        # objectifs (ordre libre)
        for oid, text, cond, prime in OBJ:
            if oid not in self.obj_done and cond(self):
                self.obj_done.add(oid)
                rpm = self.rev_per_min()
                self.log.append((self.t, f"objectif « {text} » ({fmt(prime)} = {prime / rpm:.1f} min de revenu)" if rpm else text))
                self.pay_bonus(prime, oid)
        # achats du plan
        if self.plan:
            item = self.plan[0]
            if UNLOCK[item](self):
                cost = A["cost"].get(item, 0)
                if self.bal >= cost:
                    self.bal -= cost
                    self.plan.pop(0)
                    if item in A["salary_per_min"]:
                        self.staff.add(item)
                    else:
                        self.own.add(item)
                    self.buys.append((self.t, item, cost))
                    self.log.append((self.t, f"achat {item} ({fmt(cost)})"))

    def rev_per_min(self, minutes=5):
        w = self.rev_window[-60 // DT * minutes:]
        return sum(w) / (len(w) * DT / 60) if w else 0

    def run(self, until_min):
        while self.t < until_min * 60:
            self.t += DT
            self.step()
            if self.t % 60 == 0:
                self.rows.append((self.t // 60, self.bal, self.rev_per_min(20), self.clients, self.bonus, self.salaries))
        return self

    def row(self, m):
        return next(r for r in self.rows if r[0] == m)


def steady(own: set[str], rep: float = 92.3) -> float:
    """Revenu clients moyen (centimes/min) sur un jour de jeu, en régime établi, pour un ensemble d'éléments."""
    s = Sim([], "steady")
    s.own, s.rep = set(own), rep
    s.flakes = s.flakes_now()
    total = 0.0
    for t in range(0, A["day_len"], DT):
        s.t = t + A["day_len"] * 10
        total += s.arrivals_per_min() * DT / 60 * s.spend_per_visitor()
    if "hotel" in own:
        total += s.hotel_rooms() * min(0.9, 0.4 + 0.1 * s.flakes) * s.hotel_price()
    return total / (A["day_len"] / 60)


def offline(ref_cpm, roles, minutes):
    if minutes < A["offline_min_absence"]:
        return 0
    rate = min(A["offline_max_rate"], A["offline_rate"] + A["offline_per_role"] * roles)
    return ref_cpm * rate * min(minutes, A["offline_cap_min"])


def chests(n_runs=4000, seed=7):
    """Coffres gagnables en jouant : nombre d'ouvertures pour compléter la collection alpha (avec éclats)."""
    rng = random.Random(seed)
    items = {"C": 12, "R": 7, "E": 4, "L": 1}
    p = [("C", 0.70), ("R", 0.22), ("E", 0.07), ("L", 0.01)]
    shard_dup = {"C": 5, "R": 15, "E": 40, "L": 120}
    craft = {"C": 20, "R": 60, "E": 160, "L": 480}
    res = []
    for _ in range(n_runs):
        own = {k: set() for k in items}
        shards, n = 0, 0
        while True:
            missing = [(k, i) for k in items for i in range(items[k]) if i not in own[k]]
            if not missing:
                break
            # éclats : on fabrique le moins cher manquant dès qu'on peut
            missing.sort(key=lambda x: craft[x[0]])
            if shards >= craft[missing[0][0]]:
                k, i = missing[0]
                shards -= craft[k]
                own[k].add(i)
                continue
            n += 1
            r, acc, rar = rng.random(), 0.0, "C"
            for k, pk in p:
                acc += pk
                if r < acc:
                    rar = k
                    break
            i = rng.randrange(items[rar])
            if i in own[rar]:
                shards += shard_dup[rar]
            else:
                own[rar].add(i)
        res.append(n)
    res.sort()
    return res[len(res) // 2], res[int(len(res) * 0.9)], sum(res) / len(res)


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    main_sim = Sim(PLAN, "Parcours conseillé alpha").run(180)
    print("=== Parcours conseillé alpha (départ 25:00, état du prototype) ===")
    for t, e in main_sim.log:
        if not e.startswith("Guide") or "flocon" in e:
            print(f"  {mmss(t)}  {e}")
    print("\n  min | solde | revenu clients/min | cumul clients | cumul primes | part primes | salaires")
    for m in (30, 45, 60, 75, 90, 120, 150, 180):
        _, bal, rpm, cli, bon, sal = main_sim.row(m)
        print(f"  {m:>3} | {fmt(bal):>12} | {fmt(rpm):>10} | {fmt(cli):>12} | {fmt(bon):>10} | "
              f"{bon / (cli + bon):.0%} | {fmt(sal)}")
    # écarts entre déblocages / achats structurants
    times = [A["start_t"]] + [t for t, i, _ in main_sim.buys if not i.startswith("cabane_deco")]
    gaps = [b - a for a, b in zip(times, times[1:])]
    print(f"\n  Plus long écart entre deux achats : {max(gaps) // 60} min {max(gaps) % 60:02d} s "
          f"(achats : {', '.join(f'{i} {mmss(t)}' for t, i, _ in main_sim.buys)})")
    # rentabilité (payback) de chaque élément rentable : coût / gain de revenu en régime établi (fonction steady)
    print("  Rentabilité en régime établi (réputation 92, moyenne sur un jour de 20 min, ordre du plan) :")
    own: set[str] = set()
    paybacks = {}
    for _, item, cost in main_sim.buys:
        if item in A["salary_per_min"] or item.startswith("cabane"):
            continue
        before = steady(own)
        own = own | {item}
        after = steady(own)
        gain = after - before
        pb = cost / gain if gain > 0 else float("inf")
        paybacks[item] = pb
        print(f"    {item:<7} {fmt(cost):>11} : {fmt(before)}/min -> {fmt(after)}/min (+{fmt(gain)}) ; "
              f"rentabilité {pb:.0f} min")
    # variantes
    print("\n=== Variantes (180 min) ===")
    for plan, name in ((PLAN_CABANE_FIRST, "Cabane d'abord"), (PLAN_PASSIVE, "Passif (n'achète plus rien)")):
        s = Sim(plan, name).run(180)
        cab = next((t for t, i, _ in s.buys if i == "cabane"), None)
        _, bal, rpm, cli, bon, _ = s.row(180)
        print(f"  {name:<28} cabane {mmss(cab)} | revenu à 180 min {fmt(rpm)}/min | cumul clients {fmt(cli)} | "
              f"part primes {bon / (cli + bon):.0%}")
    cab = next(t for t, i, _ in main_sim.buys if i == "cabane")
    print(f"  {'Parcours conseillé':<28} cabane {mmss(cab)}")
    # hors ligne
    print("\n=== Gains hors ligne (proposé : 15 % + 5 % par rôle d'employé, max 25 %, plafond 2 h, absence >= 5 min) ===")
    for ref, roles, label in ((eur(54), 0, "fin du prototype"), (main_sim.row(90)[2], 2, "90 min"),
                              (main_sim.row(180)[2], 3, "180 min")):
        for mins in (4, 30, 120, 600):
            g = offline(ref, roles, mins)
            act = ref * mins
            print(f"  réf {fmt(ref)}/min, {roles} rôle(s), absence {mins:>3} min : {fmt(g):>10} "
                  f"(= {g / ref if ref else 0:.0f} min de jeu actif ; actif / hors ligne sur la même durée : "
                  f"{act / g if g else float('inf'):.1f}x)")
    p50, p90, mean = chests()
    print(f"\n=== Coffres (24 objets : 12 C, 7 R, 4 E, 1 L ; 70/22/7/1 %) : ouvertures pour tout avoir : "
          f"médiane {p50}, 90 % des joueurs {p90}, moyenne {mean:.0f} ===")
    # contrôles
    print("\n=== Contrôles ===")
    checks = []
    first_hour = [g for g, t in zip(gaps, times[1:]) if t <= 60 * 60]
    last_struct = max(t for t, i, _ in main_sim.buys if i in REVENUE_ITEMS)
    checks.append((f"Dernier achat rentable du parcours après 1 h 30 ({mmss(last_struct)})", last_struct >= 90 * 60))
    for m in (45, 60):
        _, _, _, cli, bon, _ = main_sim.row(m)
        checks.append((f"D11 : primes < 40 % des revenus gagnés depuis 25 min, à {m} min ({bon / (cli + bon):.0%})", bon / (cli + bon) < 0.40))
    checks.append((f"Écart max entre achats dans la 1re heure <= 12 min ({max(first_hour) // 60} min)", max(first_hour) <= 12 * 60))
    checks.append((f"Écart max entre achats sur 3 h <= 30 min ({max(gaps) // 60} min)", max(gaps) <= 30 * 60))
    cab = next(t for t, i, _ in main_sim.buys if i == "cabane")
    checks.append((f"Cabane atteinte entre 50 et 90 min ({mmss(cab)})", 50 * 60 <= cab <= 90 * 60))
    for m in (60, 120, 180):
        _, _, _, cli, bon, _ = main_sim.row(m)
        checks.append((f"D11 : primes <= 30 % des revenus cumulés à {m} min ({bon / (cli + bon):.0%})", bon / (cli + bon) <= 0.30))
    rpm180 = main_sim.row(180)[2]
    checks.append((f"Revenu à 180 min entre 150 et 400 €/min ({fmt(rpm180)})", eur(150) <= rpm180 <= eur(400)))
    g = offline(rpm180, 3, 120)
    checks.append((f"Hors ligne 2 h <= 30 min de jeu actif ({g / rpm180:.0f} min)", g <= 30 * rpm180))
    checks.append(("Hors ligne < 5 min d'absence = 0 €", offline(rpm180, 3, 4) == 0))
    passive = Sim(PLAN_PASSIVE, "p").run(180)
    checks.append((f"Le parcours conseillé rapporte au moins 2x le passif à 180 min "
                   f"({main_sim.row(180)[2] / passive.row(180)[2]:.1f}x)", main_sim.row(180)[2] >= 2 * passive.row(180)[2]))
    worst = max(paybacks.items(), key=lambda kv: kv[1])
    checks.append((f"Rentabilité de chaque élément rentable <= 30 min (pire : {worst[0]} {worst[1]:.0f} min)",
                   worst[1] <= 30))
    ok = True
    for text, c in checks:
        ok &= c
        print(f"  [{'OK' if c else 'ÉCHEC'}] {text}")
    print("\nRésultat :", "tous les contrôles passent" if ok else "au moins un contrôle échoue")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
```
</details>
