# Revue de sécurité et de qualité finale — Prototype D3 (jalon 5)

Auteur : qa-engineer · Date : 2026-12-06 · Branche `prototype-d3`, commit `1a1e7b2` (arbre propre au début de la revue).
Méthode : relecture statique (checklists `roblox-security-review` et `roblox-performance-review`) du diff `7c35c55..1a1e7b2` (38 fichiers), recoupée avec les faits **vérifiés en jeu par le Studio Director** (`docs/reports/point-jalon5-2026-12-06.md` : 135/135 tests, chiffres de simulation, améliorations, refus `Cap`/`Invalid`, cadeau à 0 €, persistance). Ces vérifications ne sont pas refaites ici.

**Statut des constats : relecture du code. Le QA n'a rien exécuté dans Studio.** Seule exécution : `py -I tests/integration/check_field_ownership.py` (sortie plus bas), étendue aux champs du schéma v3 pendant cette revue.

## Synthèse
| Gravité | Nombre | Constats |
|---|---|---|
| Critique / Haute / Moyenne | 0 | — |
| Basse | 2 | E5-01 (cadeaux et prime `UpgradeLift` redonnés par une sauvegarde corrompue), E5-02 (garde-fou de taille de `VisitorState` insuffisant si la Config change) |
| Remarque | 1 + 6 | E5-03 (`Maintenance` des bâtiments bloque aussi l'amélioration du téléski), remarques sans gravité |
| Clos pendant la revue | 1 | E5-04 (la vérification E2-05 ne couvrait pas les champs v3 : étendue et exécutée) |

Aucun chemin trouvé par lequel un **client** fixe un prix ou un niveau, améliore un objet d'un autre joueur ou deux fois, obtient une décoration offerte de plus, la revend, réclame une prime ou crédite de l'argent. Les 2 constats bas demandent une **sauvegarde corrompue** ou une **modification de la Config**.

## Points relus : verdict

| Point | Verdict (code) | Où |
|---|---|---|
| Remote `BuildUpgrade` | **Conforme.** `RemoteEvent` ToServer, débit 3 / 0,5 par s ; validation `Guard.Integer(id, 1, MaxId)` (Net puis service) ; recherche dans SA station seulement (`profile.Data.station.buildings`, puis `lifts`) ; `ownValley` (vallée occupée et reconstruite) ; prix `EconomyRules.UpgradeCost` (Config), niveau plafonné à `Limits.MaxLevel` (2) ; objet offert ou décoration → `Cap` ; téléski en quarantaine (sans métriques) → `Invalid` ; contrôle `Funds` puis débit. Rien n'est lu du client sauf l'identifiant | `Network.luau:110-115`, `ConstructionService.luau:313-373, 540-551, 576`, `LiftService.luau` `Upgrade`, `EconomyRules.luau:116-124` |
| `StationLedger.UpgradeThenPay` | **Conforme.** Niveau et prix payé posés **avant** le débit, rétablis seulement s'ils n'ont pas changé entre-temps ; un appel réentrant voit le niveau 2 (`Cap`) ; une démolition réentrante rembourse ce qui vient d'être débité (borné par `MaxPaid` du niveau, E3-04). Testé | `StationLedger.luau:72-88` ; `Track.spec.luau:504-517` |
| Remote `VisitorState` | **Conforme** (détail ci-dessous). `UnreliableRemoteEvent` ToClient, puits `direction` pour un `FireServer` client | `Network.luau:119-123`, `Net.luau:127-136` |
| `VisitorService` | **Conforme.** Un seul crédit `Customer` par seconde et par joueur via `EconomyService.Credit` ; simulation seulement station ouverte **et** téléski + piste mesurés (`CanRun`) ; profil écrit avant l'argent ; étoiles jamais redescendues ; chaque station sous `pcall` ; `GetProfile` renvoie `nil` dès le départ du joueur, donc aucun crédit après l'instantané de sauvegarde ; commandes de test (`SetTimeScale`, `SetReputation`, `DebugReset`, `DebugStep`) refusées hors Studio. Réserve : E5-01 | `VisitorService.luau:199-241, 303-327, 392-452` |
| `VisitorRules` / `VisitorCodec` | **Conformes.** Module pur et déterministe ; au plus `MaxSimulated` (40) visiteurs ; identifiants cycliques sur 2 octets ; codage borné (`u8` / `u16` avec clamp) ; décodage client méfiant (type, version, longueur exacte, étape inconnue écartée, bulle inconnue → aucune). Réserve : E5-02 | `VisitorRules.luau:135-141, 311-328, 458-480`, `VisitorCodec.luau:33-110` |
| Décorations offertes (`giftsPending`) | **Conforme en jeu normal** (détail ci-dessous). Réserve : E5-01 | `ConstructionService.luau:189-233, 377-392` |
| Schéma v3 et migration | **Conforme.** `migrateV2ToV3` ajoute réputation 40, 0 étoile, 0 cadeau ; un v3 réétiqueté v2 est **refusé** (`MigrationFailed`, aucune écriture, même garde que E2-02) ; assainissement : réputation bornée 0..100 (NaN/inf → 40), étoiles 0..8, cadeaux 0..32, compteurs ≤ 2^53, corrections journalisées. Testé (`PlayerData.spec.luau:418-479`), migration vue en jeu par le Studio Director. Réserve : E5-01 (repli d'un champ absent) | `PlayerData.luau:232-246, 466-470` |
| Sauvegarde des recettes | **Choix documenté** : les crédits `Customer` ne demandent pas de sauvegarde anticipée ; l'autosauvegarde (120 s) écrit **toutes** les sessions sans condition, et le départ / `BindToClose` aussi. Perte maximale sur plantage du serveur : environ 2 min de recettes, de réputation et de statistiques | `EconomyService.luau` `publish`, `PlayerDataService.luau:705-713` |
| Fuite d'instances (client) | **Aucune trouvée** : figurants et pièces flottantes en réserve fixe (`MaxVisible` modèles, pièces réutilisées) | `VisitorController.luau:97, 192-218, 419-446, 563-575` |
| Nouvelles Remotes hors catalogue | **Aucune** : seules créations dans `Net.luau:115-119` ; `MET_Debug` reste une `BindableFunction` Studio (`DebugService.luau:722-729`) | grep `Instance.new("Remote…")` |

### `VisitorState` : taille, débit, intérêt pour un client malveillant
- **Taille** : 13 octets d'en-tête + 6 par visiteur, 40 au plus → **253 octets** au plus, sous la limite d'environ 900 octets d'un `UnreliableRemoteEvent` (valeur citée par le développeur dans `VisitorCodec.luau:4`, non mesurée par le QA).
- **Débit** : 1 instantané par seconde et par joueur **dont le personnage est dans une vallée occupée** ; un même paquet est partagé entre spectateurs de la même vallée (`sim.packet`). Serveur à 6 joueurs : ≤ 6 × 253 o/s ≈ 1,5 Ko/s sortants. Coût CPU : `FindValleyAt` = 6 tests de rectangle par joueur et par seconde. Négligeable.
- **Ce qu'un client peut en tirer** : aucun identifiant de joueur, aucun solde ; seulement le numéro de vallée, l'accélération (1 hors Studio), le nombre de forfaits / locations / chocolats de la dernière seconde et l'état d'affichage des visiteurs. Un tricheur qui téléporte son personnage dans une vallée voisine reçoit l'instantané de cette vallée : il apprend le flux de clients d'un autre joueur, ce qu'il voit déjà en s'y rendant à pied et via les attributs joueur répliqués (`IncomePerMinute`, `Cents` : voir Remarques). **Aucun effet sur le serveur ni sur les autres clients** : un client ne peut ni émettre vers un autre client, ni être cru par le serveur (`FireServer` ignoré, compté `direction`).

### Décorations offertes : en obtenir plus, les revendre
- **Source unique** : `ConstructionService.GrantGift`, appelé seulement par `VisitorService.rewardStars` sur un **gain d'étoile** (en jeu, au chargement, ou `SetReputation` en Studio). Les étoiles ne redescendent jamais (`math.max`, `StarsFor` part des étoiles acquises) : au plus 3 étoiles × `GiftsPerStar` (1) = **3 cadeaux par sauvegarde**, et `MAX_GIFTS` = min(32, 3) = 3 en attente. Aucune Remote ne touche `giftsPending`.
- **Consommation** : dans la fonction `pay` d'`InsertThenPay`, même pas synchrone, aucun signal émis ; l'objet est inscrit avant, retiré si le cadeau manque.
- **Revente impossible** : objet `gifted = true`, `paid = 0` ; `RefundFor` donne 0 % (et `ClampPaid` ne peut que baisser `paid`) ; amélioration refusée `Cap` ; démolir un cadeau ne le rend pas. Seul effet d'un cadeau : +1 de satisfaction (plafond +10), comme une décoration achetée.
- **Seule faille** : une sauvegarde corrompue (E5-01).

## Statut des corrections demandées au jalon 4

| Constat | Verdict | Preuve |
|---|---|---|
| E4-01 (ouverture et prime `OpenStation` avant revalidation) | **Clos.** Barrière `StationService.SetValidObjects` : fermée tant que pistes **et** téléskis n'ont pas publié ; plus aucun `Refresh` sur la station brute (`onProfileLoaded` calcule « fermée ») ; ordre réel documenté (`TechnicalArchitecture.md:68`) | `StationService.luau:61-94`, `StationRules.luau:58-73`, `SlopeService`/`LiftService` `publishValid` ; `Track.spec.luau:443` ; fermeture/réouverture vues en jeu (point jalon 5) |
| E4-02 (objets en quarantaine comptés pour l'ouverture) | **Clos.** Seuls les identifiants mesurés (avec modèle) sont publiés ; `VisitorService` ignore aussi les bâtiments en quarantaine | `StationRules.luau:63-71`, `VisitorService.luau:126-138` ; `Track.spec.luau:457` |
| E3-03 b (`Place`/`Remove` pendant une quarantaine) | **Clos.** Refus `Maintenance` dans les 3 services (et `Upgrade`), texte joueur « Station en maintenance : rien n'est perdu » | `ConstructionService.luau:177, 262, 322`, `SlopeService`/`LiftService` (`state.quarantine`) ; `Strings.luau:25` |
| E3-03 c (aucun contrôle des zones de la carte) | **Clos.** `BuildGeometry.ZoneProblem` (taille min/max, NaN, coins dans le gabarit) ; une vallée sans zone valide de **chaque** genre est refusée | `BuildGeometry.luau` `ZoneProblem`, `ValleyService.luau` `indexZones`/`readValley` ; `BuildGeometry.spec.luau:173-185` |
| Remarque perf `TooLong` | **Clos.** Longueur à plat > 400 m refusée avant l'échantillonnage et les rayons. Test fonctionnel du refus (`Track.spec.luau:177`) ; l'ordre (avant `InZone`) est lu dans le code, pas mesuré | `SlopeRules.luau` `FlatLengthMeters`, `Evaluate` |
| E4-03 (borne de `paid` qui suit le prix actuel) | **Ouvert, inchangé** (ne faisait pas partie du lot). Sans risque tant qu'aucun prix ne baisse ; à traiter avant tout rééquilibrage | `EconomyRules.luau:100-150` |
| TC-STATION-01 / 02 / TC-TRACK-SPAM (jalon 4) | **Non exécutés** à ce jour (absents du point jalon 5) | — |

## Vérification exécutée par le QA (Git Bash, racine du dépôt, commit `1a1e7b2` + extension du script)
```
$ py -I tests/integration/check_field_ownership.py
[E2-05] auto-test : 21 ecritures detectees, 12 non-ecritures ignorees
[E2-05] 49 fichier(s) analyse(s) dans src/
  autorise [gifts] src/server/Services/ConstructionService.luau : 2 ligne(s)
  autorise [gifts] src/shared/Types/PlayerData.luau : 1 ligne(s)
  autorise [money] src/server/Services/EconomyService.luau : 6 ligne(s)
  autorise [money] src/shared/Types/PlayerData.luau : 5 ligne(s)
  autorise [station] src/client/Controllers/BuildController.luau : 2 ligne(s)
  autorise [station] src/server/Services/ConstructionService.luau : 2 ligne(s)
  autorise [station] src/server/Services/LiftService.luau : 2 ligne(s)
  autorise [station] src/server/Services/SlopeService.luau : 2 ligne(s)
  autorise [station] src/shared/Types/PlayerData.luau : 1 ligne(s)
  autorise [station] src/shared/Utilities/StationCodec.luau : 4 ligne(s)
  autorise [station] src/shared/Utilities/StationLedger.luau : 6 ligne(s)
  autorise [visitor] src/server/Services/VisitorService.luau : 9 ligne(s)
  autorise [visitor] src/shared/Types/PlayerData.luau : 4 ligne(s)
  autorise [visitor] src/shared/Utilities/VisitorRules.luau : 2 ligne(s)
[E2-05] OK : aucune ecriture d'argent, de station, de visiteurs, de cadeaux ou de profil hors des fichiers autorises
exit=0
```
Avant l'extension, le même script (version du jalon 4) donnait aussi `OK` (15 / 10 auto-tests, `StationLedger` passé de 2 à 6 lignes : `UpgradeThenPay`). Contre-épreuve : sur une **copie** de `src/` dans le dossier temporaire, une ligne `profile.Data.giftsPending += 5 ; profile.Data.stats.skiersWelcomed = 1e6` ajoutée à `HudController` donne `ECHEC : 2 ecriture(s)` ([gifts] et [visitor]) et `exit=1`. Le dépôt n'a pas été modifié par cette contre-épreuve.

---

## Constats

### E5-01
`[GRAVITÉ: basse (sauvegarde corrompue seulement ; 3 décorations et 40 € au plus)] src/server/Services/VisitorService.luau:303-327 ; src/shared/Types/PlayerData.luau:469 ; src/server/Services/LiftService.luau (rebuild, objectif UpgradeLift) — l'état relu de la sauvegarde peut redonner des cadeaux et une prime`

- **Problème.** Au chargement, `VisitorService.onProfileLoaded` calcule `StarsFor(data.reputation, data.stars)` et appelle `rewardStars` sur l'écart : des décorations offertes sont versées **au chargement**. Or `reputation` et `stars` sont toujours écrits ensemble par le serveur : en fonctionnement normal l'écart est nul ; il n'existe que si la sauvegarde est corrompue ou éditée. L'assainissement aggrave le cas : un champ `stars` **absent** prend le repli 0 sans correction journalisée (`sanitizeInteger` ne compte pas un champ absent), alors qu'E2-03 a choisi le repli « déjà versé » pour `startingBalanceGranted`. Même famille : `LiftService.rebuild` valide `UpgradeLift` (+40 €) pour un téléski relu au niveau 2, sans preuve de paiement.
- **Scénario.** Profil `_DEV` (ou de production après une restauration maladroite) avec `reputation = 85` et `stars` absent : au chargement, 3 décorations offertes (`giftsPending = 3`), les primes `Star1..3` étant déjà marquées (idempotent). Profil avec un téléski `level = 2` injecté et `UpgradeLift` absent : +40 €, plus un remboursement possible jusqu'à `MaxPaid` niv. 2 (250 €, reste accepté de E3-04).
- **Impact réel.** Faible : aucun vecteur client ; 3 décorations (3 à 8 € de valeur, non revendables) ; 40 € une fois.
- **Correctif proposé** (lead-luau-developer). (1) Au chargement, aligner les étoiles **sans** `GrantGift` : les cadeaux ne sont versés que sur un gain pendant la simulation (ou `SetReputation` en Studio) ; journaliser une anomalie `starsRealigned` si l'écart est non nul. (2) Dans `reconcile`, `stars` absent → `StarsFor(reputation, 0)` et correction journalisée (même logique qu'E2-03). (3) Optionnel : ne valider `UpgradeLift` à la reconstruction que si `paid` ≥ `MaxPaid(TBar, 2)` (preuve minimale du paiement). Tests : `PlayerData.spec` (champ absent), fonction pure pour la décision (1) dans `Visitor.spec`.

### E5-02
`[GRAVITÉ: basse (changement de Config)] src/shared/Config/Economy.luau:370 ; src/shared/Utilities/VisitorCodec.luau:18-21 — le garde-fou vérifie MaxSimulated <= 255 (compteur sur 1 octet), pas la taille du paquet`

- **Problème.** Un instantané pèse 13 + 6 × n octets. Au-delà d'environ 147 visiteurs, il dépasse la limite d'environ 900 octets d'un `UnreliableRemoteEvent` : Roblox le jette sans erreur côté jeu. La vérification de démarrage accepte jusqu'à 255 (1 543 octets).
- **Scénario.** game-economy-designer monte `Visitors.MaxSimulated` à 200 pour une phase future : plus aucun figurant ni pièce n'apparaît dès que la vallée dépasse ~147 visiteurs, sans message.
- **Correctif proposé** (lead-luau-developer). Constante `VisitorCodec.MaxBytes = 900` (à confirmer dans la documentation Roblox) et `assert(VisitorCodec.HeaderBytes + VisitorCodec.VisitorBytes * MaxSimulated <= MaxBytes)` au chargement de la Config, plus un test `Visitor.spec`.

### E5-03 (remarque)
`src/server/Services/ConstructionService.luau:322-324, 366-373` — `UpgradeAny` essaie d'abord `ConstructionService.Upgrade` ; si les **bâtiments** sont en quarantaine, il renvoie `Maintenance` même pour l'identifiant du téléski (sain). Refus trop large mais du côté sûr. Correctif simple : ne renvoyer `Maintenance` qu'après avoir vérifié que l'identifiant n'est pas un téléski, ou tester `LiftService.Upgrade` quand l'identifiant est absent des bâtiments avant le contrôle de quarantaine.

### E5-04 — clos pendant la revue (outil QA)
`tests/integration/check_field_ownership.py` ne surveillait pas les nouveaux champs du profil (`reputation`, `stars`, `skiersWelcomed`, `chocolatesServed`, `giftsPending`). **Étendu par le QA** (groupes `visitor` et `gifts`, 6 auto-tests d'écriture et 2 de lecture ajoutés, `tests/integration/README.md` à jour). `VisitorRules.luau` est en liste blanche `visitor` parce qu'il écrit `state.reputation` / `state.stars` de la copie de travail `SimState` (relu : jamais le profil). Résultat : OK, voir la sortie ci-dessus.

### Remarques (sans gravité)
- **Attributs joueur publics.** `Cents`, `Reputation`, `Stars`, `IncomePerMinute`, `VisitorCount`, `GiftsPending` sont des attributs de `Player`, répliqués à **tous** les clients : chacun peut lire le solde des autres. Habituel dans un tycoon (classement), aucune donnée personnelle ; à garder en tête si un jour une information doit rester privée.
- **Démolir un cadeau le perd.** Conforme au GDD (0 €), mais le message de confirmation devrait le dire (« décoration offerte : 0 € et le cadeau est perdu ») : à voir avec l'UI.
- **Coût par seconde.** `computeEnv` copie la liste des bâtiments (≤ 60) et décrit piste et téléski pour chaque joueur, chaque seconde ; `queueRank` fait un `table.find` par visiteur en file (≤ 40 × 40). Négligeable à 6 joueurs ; à mesurer au MicroProfiler si `MaxSimulated` augmente.
- **`isStudioAccessError`** (PlayerDataService) reconnaît aussi « publish » et « 403 » : en Studio seulement, une autre erreur contenant ces mots basculerait en mémoire (rien n'est alors sauvegardé, avec un `warn` clair). Sans risque pour la production.
- **Pas de commande de remise à zéro du profil.** `MET_Debug` n'a ni « ResetProfile » ni « Wipe ». Pour rejouer les 10 premières minutes, le propriétaire doit passer par le stockage en mémoire (procédure dans `tests/manual/PROTOTYPE_D3_TESTS.md`). Proposition : commande Studio-only `ResetProfile` (store `_DEV` seulement, refusée si le store n'est pas `_DEV`), à décider par le Studio Director.
- **Critère 4 du GDD non vérifiable à l'œil.** Les perches sont fixes (greybox) : on ne peut pas compter 6-7 / 12 départs par minute. Seule mesure possible aujourd'hui : le rythme des départs de la file (simulation), déjà vérifié par les tests.
- **Touches : GDD §7 ≠ code.** Le GDD propose Carré = retirer le dernier point, Triangle maintenu = terminer le tracé, pavé tactile = caméra ; le code utilise L1 / R1 pour le tracé, Carré maintenu pour démolir, croix haut pour améliorer. Le GDD indique « à confirmer par l'UI/UX » : pas une contradiction bloquante, mais la checklist suit le **code**.

## Cas à exécuter dans Studio (store `MET_PlayerData_DEV`, place de test privée, jamais la production)
À faire par le Studio Director avec l'accord du propriétaire (écriture dans le store `_DEV`) :
1. **TC-VISITOR-GIFT-01 (E5-01).** Profil `_DEV` avec `reputation = 85` et sans champ `stars`. Relancer. Avant correctif : `giftsPending = 3` (preuve du constat). Après : 0 cadeau, anomalie `starsRealigned`, 3 étoiles.
2. **TC-UPGRADE-SPAM.** `MET_Debug` : 10 `Upgrade` du même téléski en rafale avec 1 000 € : 1 seul débit de 150 €, puis `Cap` ; rejets `rate` au-delà de 3.
3. **TC-VISITORSTATE-SIZE.** En jeu, station pleine (40 visiteurs, `TimeScale` 20 puis 1) : taille du paquet reçu côté client (`buffer.len`) ≤ 253 octets, 1 par seconde (compteur dans la console client).
4. Reprendre **TC-STATION-01, TC-STATION-02 et TC-TRACK-SPAM** du jalon 4, jamais exécutés.

## Actions proposées (par ordre)
1. E5-01 (lead-luau-developer) : pas de cadeau au chargement, repli `StarsFor` pour `stars` absent.
2. E5-02 (lead-luau-developer, 5 minutes) : garde-fou de taille du paquet.
3. E4-03 (game-economy-designer pour la règle, lead-luau-developer pour le code) : toujours ouvert, avant tout rééquilibrage des prix.
4. Décision du Studio Director : commande Studio-only `ResetProfile` pour les playtests.
5. E5-03 et remarque « cadeau perdu » : au fil de l'eau.
