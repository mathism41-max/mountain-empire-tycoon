# QA : relecture argent et sauvegarde du nouveau début, lots 1 et 2 (2026-12-11)

Agent : qa-engineer. Commits relus : 6d6c26e (lot 1), ce5f6dd (plaque skieurs), 106e895 (lots 2 et 11). Base : `prototype-d3` à 576fd97 (fusion : « Already up to date »).
Skills : relecture-code-ia, roblox-security-review (achats, Remotes, sauvegarde), roblox-debugging.
Statut de tout ce rapport : **généré** (relecture du code + StyLua). Rien n'a tourné dans Studio. Le RunAll est à faire par le Studio Director (dernier résultat connu : 2223/0).

## Résumé court
- **3 défauts clairs corrigés**, chacun avec un test dans `tests/unit/NewStart.spec.luau` : QA-NS-01 (prime HireFirst versée à tort, **argent**), QA-NS-02 (clients de Welcome3 jamais envoyés quand la pastille est achetée par la fiche de l'arche), QA-NS-03 (**fuite hors du drapeau** : la zone du chocolat de l'ancienne cabane changeait même drapeau éteint).
- **Les 3 correctifs touchent `src/`** (propriétaire : lead-luau-developer). Fichiers listés plus bas.
- Aucune nouvelle Remote, aucune nouvelle clé de sauvegarde, aucun chemin trouvé par lequel un client obtient seul de l'argent ou une pastille.
- Drapeau éteint (`Features.NewStart = false`) : hors QA-NS-03 (corrigé), aucune fuite trouvée.
- 3 points demandent un arbitrage (économie ou lot 4) : non corrigés, voir §3.

## 1. Défauts corrigés

### QA-NS-01 : HireFirst versé à la 1re pastille de Léa d'un ancien profil (majeur, argent, §4)
- Où : `src/server/Services/NewStartService.luau`, `onCrewChanged` (106e895).
- Cause : `CrewService.CrewChanged` part à l'embauche **et à chaque pastille d'employé** (`CrewService.Train` → `changed`). Le code payait dès que « au moins un employé est embauché » et que HireFirst n'était pas réussi.
- Scénario d'échec : profil qui a déjà Léa et qui est encore au Réveil (ancien profil, ou MET_Debug « NewStart true » sans reset) ; drapeau allumé ; le joueur achète une pastille de Léa → +2 500 € (objectif « Embauche ta 1re employée ») sans aucune embauche. Contredit l'en-tête du service (« jamais au chargement, un ancien profil qui avait déjà Léa ne reçoit rien en plus »).
- Correctif : règle pure `NewStartRules.HireFirstDue` ; le service relève « déjà un employé au chargement » (`PlayerDataService.ProfileLoaded`, rattrapage dans `Start`, recalculé par `ResetForDebug`, effacé au départ). Prime seulement si personne n'était embauché au chargement. Relevé inconnu : refus prudent, avec un warn.
- Effet de bord accepté : si le crédit est refusé (plafond) et que le joueur part, la prime ne sera pas retentée à la session suivante (Léa sera « embauchée au chargement »). Cas très rare au Réveil.
- Test : « QA lots 1-2 : HireFirst seulement pour une 1re embauche de la session » (6 contrôles).

### QA-NS-02 : clients de Welcome3 jamais envoyés quand la pastille vient de la fiche (majeur, §2)
- Où : `src/server/Services/PadService.luau`. En 106e895, l'envoi (`task.defer(VisitorService.SendPadSkiers, player, id)`) était dans `syncHiredPads(data)` (ligne 296). Ce bloc ne pouvait jamais partir : `PadRules.MarkHiredPads` n'inscrit que des plaques `Hire`, jamais une plaque Hint ; en plus, `player` n'existe pas dans cette fonction (variable globale nil, erreur de type en `--!strict`).
- Conséquence, drapeau allumé : Welcome3 n'a plus de plaque au sol (Hint) et `PadBuy` la refuse ; elle ne s'achète que par la fiche de l'arche, donc son client (8 s, `PadSkiers.Welcome3`) n'arrivait jamais.
- Correctif : bloc déplacé dans `syncDonePads(player, data)`, la fonction qui inscrit les pastilles achetées par la fiche, avec la règle pure `ArchRules.NewHintPads(before, after, on)` (vide drapeau éteint). `syncHiredPads` revient à son texte d'avant le lot 2. Les gardes de `VisitorService.SendPadSkiers` restent : accueil en cours, une fois par plaque et par session ; rien si la simulation n'existe pas encore (chargement).
- Test : « QA lots 1-2 : clients de Welcome3 achetée par la fiche » (7 contrôles, dont la preuve que `MarkHiredPads` ne donne aucune plaque Hint).

### QA-NS-03 : drapeau éteint, la zone du chocolat de l'ancienne cabane change (mineur, fuite hors du drapeau, §4)
- Où : `src/server/Services/V1Service.luau`, `GetTreehouseInside` (106e895), lu par `TreehouseService.inCabin`, sans contrôle du drapeau.
- Cause : l'**ancienne** cabane porte aussi le repère `InsideZone` et l'attribut `InsideSize` (8,9 × 7,3 × 6,9 studs : `assets/models/v1/treehouse_2_parts.json`, `tools/blender/finish_v1_treehouse_studio.luau` l. 90 et 97). Même drapeau éteint, `inCabin` prenait donc cette boîte (+1,5 stud de marge) au lieu du cylindre d'aujourd'hui (rayon 12, de 8 à 34 studs). Un joueur sur la plateforme, hors de la pièce, ne recevait plus le chocolat du jour.
- Correctif : `GetTreehouseInside` rend (nil, nil) drapeau éteint ; taille lue par la règle pure `V1Rules.InsideBoxSize(newStart, value)` (rejette aussi NaN, taille nulle, mauvais type).
- Test : « QA lots 1-2 : drapeau éteint, l'ancienne cabane garde le cylindre » (5 contrôles).

## 2. Points contrôlés sans défaut
| Point | Constat |
|---|---|
| `override` de `EconomyRules.CompleteObjective` | Passé seulement si `NewStartLayout.IsOn()` ; `nil` sinon, donc Config/Economy seule. L'override ne change que BuildCafe (1 500) et ajoute HireFirst (2 500). Unités : les mêmes (`reward` en euros entiers, DEC-126). « Une seule fois par sauvegarde » : `objectivesCompleted` garde les identifiants inconnus de la Config (`sanitizeObjectives`) ; 20 objectifs, sous la limite de 64. `CompletedCount`, `CompletedList` et `CurrentObjective` ignorent HireFirst ; `ConstructionService.onObjectiveCompleted` ne casse pas (spec nil). Aucun appelant client de `ObjectiveService.Complete` (seulement des services et MET_Debug). |
| HireFirst seulement au Réveil | `PadRules.IsActive(onboarding)`. Une seule fois : `IsCompleted` + `CanCompleteObjective`. Corrigé pour les pastilles (QA-NS-01). |
| Refus de `PadBuy` sur Welcome2 à Welcome10 | `buy()` renvoie « Locked » si `ArchRules.IsHintPad(padId, IsOn())` et `skipReach ~= true` ; la Remote appelle `buy(player, padId)` sans `skipReach` ; seul `BuyForDebug` (Studio, refus « Studio » ailleurs) passe outre. Welcome1 reste au sol (`ArchGroundPads`). Prix de la fiche = prix des plaques (lignes Ads 600/1 700/2 000/2 000, Transport 900/1 730/2 460/4 000, Partners 1 220/7 040 : identiques à `EconomyProgression.Pads`). |
| `NewStartService` : déclencheur de la cinématique | Tout est gardé par `IsOn()` (`OnPadBought`, `OnServedByHand`, la boucle, `check`). `fired` par session, `HasSeen` du profil et `PadRules.IsActive` empêchent toute relance. Garde-fou 2:10 sur `GetPlayTime`. `HeritageCinematic.Play` écrit « déjà vu » puis attend la sauvegarde avant l'ordre au client. Le compteur ne prend que les encaissements à la main validés par le serveur (portée et position fiable dans `CounterService.serveByHand`). |
| `PadSkiers.CafeCrepes` et `NeedsRental` | Client du café ajouté par `AddOpeningSkiers` (`needsRental = false`, borné à 8 clients, 1 à 120 s) ; une fois par plaque et par session ; accueil en cours seulement. `NeedsRentalAt` : équipé seulement si `env.equippedBeforeRental` (posé seulement drapeau allumé) et sans location ; drapeau éteint, `NeedsRental` d'aujourd'hui. Tous les appels de `arrive` et `runStep` passent par `NeedsRentalAt`. |
| Sapins rangés dans `ServerStorage.MET_GroveStash` | Drapeau éteint : `TreeSite` et `TreeOffered` valent nil, donc rien n'est rangé. Allumé : sapins des dossiers `Forest` et `Trees` à moins de 30 studs du chalet ou des sites proposés, rendus par `restoreGrove` à chaque reconstruction, à la libération de la vallée et au départ. Rien n'est sauvegardé ; la carte n'est pas refaite. |
| `Opt_FamilySign` | Collision (`CanCollide` et `CanQuery`) décidée par le SERVEUR (`CounterService.syncFamilySign`, pastilles du profil), à la pose et à chaque `StepsChanged`. Le client (`ArchController`) ne change que la transparence, sans Remote. |
| Chemins client → argent ou pastille | Aucune Remote ni validateur changés (`Types/Network`, `Net`, `RefonteRequests` intacts). `ShuttleStopController`, `ArchController` et `GroomerFxController` n'envoient rien au serveur. `MET_Debug « NewStart »` est refusé hors Studio et hors store `_DEV` ou en mémoire ; l'attribut `MET_NewStart` n'est lu qu'en Studio. |
| Drapeau éteint, rien ne change | Relus : ValleyService (Spawn : même calcul), PadPlaces (buvette : `repair.rot = 0`, comme avant), VisitorPlaces et GuidedBuild (points du gabarit × 2,5 tombent déjà sur le demi-stud : identiques à `World.*`), SpotRules, SkillVisualRules, HeritageRules, CounterService (arche, panneau, Hint), V1Service (sites, pièces, clairière), StartKit, Cinematic, OpeningScene et GroomerFx (Lina). Seule fuite trouvée : QA-NS-03. |

## 3. À arbitrer (non corrigé)
1. **Anciens profils, drapeau allumé (économie)** : un profil qui a touché BuildCafe à 4 000 € (ancien début), puis embauche Léa au Réveil après l'allumage, reçoit aussi HireFirst : 6 500 € au lieu de 6 000 €. Selon DEC-143, ces primes valent « pour un nouveau départ ». Faut-il réserver HireFirst aux profils créés avec le drapeau allumé ? Décision : game-economy-designer, puis Studio Director.
2. **Lot 4 (Lead)** : quand OpenTBar sera accordé par la fin de la cinématique, la station ne tournera pas avant le téléski (`VisitorRules.CanRun`). Dans ce cas, le client du café est jeté (`padSkiersPending = nil` station fermée) et les skieurs de Welcome1 aussi si Welcome1 est achetée plus de 60 s avant l'ouverture (`OpeningFresh`). La cinématique ne partirait alors que par le garde-fou de 2:10. Avec l'ordre actuel des plaques (OpenTBar en 2e), pas de problème.
3. **Affichage (ui-ux et Lead, mineur)** : drapeau allumé, le HUD et le carnet (`HudController` l. 686-690, `StoryJournal` l. 611) lisent `EconomyRules.GetObjective` et affichent 4 000 € pour le café au lieu des 1 500 € versés. Correctif proposé : lire `NewStartEconomy.Objective(id, NewStartLayout.IsOn()) or EconomyRules.GetObjective(id)`. Même remarque pour `HintCents` de l'arche : prix de la plaque, alors que la fiche peut appliquer une remise. Non vérifié.

## 4. Remarques mineures (sans correctif)
- `restoreGrove` : un sapin dont le dossier d'origine a été détruit reste dans `MET_GroveStash` jusqu'à la fin du serveur. Petite fuite de mémoire, sans effet de jeu.
- `rebuild` (V1Service) relit tout `Forest` à chaque achat V1 quand le drapeau est allumé : coût à mesurer en Play (budget du Heartbeat serveur).
- Le nom `Opt_FamilySign` et le repère `InsideZone` des modèles importés n'ont pas été vérifiés dans Studio.

## 5. Vérifications réellement faites
- `git merge prototype-d3` → « Already up to date. » (base 576fd97).
- Relecture des diffs `git show 6d6c26e`, `ce5f6dd` et `106e895` (fichiers d'argent et de sauvegarde lus en entier).
- Preuve de QA-NS-02 : `git show 106e895:src/server/Services/PadService.luau` → `296:local function syncHiredPads(data: any): boolean` et `314: task.defer(VisitorService.SendPadSkiers, player, id)`.
- `stylua --check` sur les 7 fichiers modifiés (fins de ligne ramenées à LF, `core.autocrlf = true`) : aucune différence.
- `py -3 -I tools/code/check_top_locals.py` → « OK : 789 module(s), aucun au-dessus de 180 locales de premier niveau ».
- Selene : inutilisable (« failed to collect roblox standard library »). luau-analyze et Lune : absents.
- **Non fait** : RunAll dans Studio, cycle « annuler le correctif → le test échoue », Play drapeau allumé.

## 6. À faire par le Studio Director
1. RunAll en Play (`require(game.ServerStorage.UnitTests.RunAll)()`) : attendu 0 échec, avec 3 tests de plus dans NewStart.spec.
2. Play en Studio, MET_Debug `NewStart true true` :
   - acheter Ads 3 par la fiche de l'arche pendant l'accueil → 1 client arrive en 8 s (journal `[Pad]`, aucune erreur) ;
   - embaucher Léa → `[Objective] … HireFirst : +2 500 €`, une seule fois ;
   - sur un profil qui avait déjà Léa (sans reset), acheter une pastille de Léa → aucune ligne HireFirst.
3. Drapeau éteint : chocolat de l'ancienne cabane reçu debout sur la plateforme (zone cylindrique d'avant).
