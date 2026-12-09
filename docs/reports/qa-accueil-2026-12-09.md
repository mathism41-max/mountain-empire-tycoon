# QA — Nouveau début et fin de l'accueil (U1), relecture du 2026-12-09

Agent : qa-engineer. Branche `prototype-d3`. Skills : relecture-code-ia, roblox-security-review, qa-testing-workflow.

**Périmètre** : commits 40dddcd (réparation jouée, Remote HeritageBolt), ed77cdf (projecteur), c2a85af (« Bon retour », NextActionService), b5a63cf (mesure des aides), 4c2b343 (fin de l'accueil : WelcomeRules / WelcomeService, VisitorService, CounterService, LookService, DailyGiftService), 571c171, d83f570, 2c049b6 (Beauty.spec, appui simple, HintSkillOpen). Spec : `docs/design/ACCUEIL_10_MIN.md` §3.5, §5, §6 ; DEC-108, DEC-110.

**Statut de preuve** : `généré` (relecture statique). Aucun Play, aucun test Studio lancé par la QA (pas d'outil Studio dans cette mission). M1 est confirmé sur un **modèle** Python du code (voir preuve), pas en jeu.

Ajoutés en cours de mission (2e Lead) : **0ee1589** (réglages au format 4, section `assist` ; Remote `HintsReplay` ; attribut `LiftQueueFull` ; SpotlightController), **89dc71e** (tests recalés sur l'accueil) et 9e311ca (Beauty.spec accepte HintsReplay).

Hors périmètre : l'argent des plaques à 0 € (autre QA). Les numéros de ligne sont ceux de `HEAD` (9e311ca).

## Résumé

| Gravité | Nombre | Défauts |
|---|---|---|
| Bloquant | 0 | — |
| Majeur | 2 | M1 encaissement à la main doublé ; M2 accusé « Heritage » forgé : fin de l'accueil déclenchée et réparation sautée |
| Mineur | 8 | m1 à m8 (m7 et m8 : commit 0ee1589) |

## Défauts majeurs

### M1 — Encaissement à la main : deux clients en 0,15 s (cadence 2,5 s contournée)
- Catégorie : §4 (règle de la spec non tenue), argent. Fichier : `src/server/Services/CounterService.luau:519-535` (`onCounterServe`).
- Cause : un appui trop tôt est gardé (`heldServe`) et servi par `task.delay(wait)`, **sans nouveau contrôle de cadence**. Pendant que ce service retardé attend, un 2e appui qui tombe dans la tolérance (`HandServeSlack` 0,2 s avant l'échéance) est **accepté tout de suite** (`allowed`). Le service retardé part quand même 0,15 s plus tard.
- Scénario : service à t = 0 ; appui à 0,1 s (gardé jusqu'à 2,5 s) ; appui à 2,35 s (accepté : attente 0,15 ≤ 0,2) ; à 2,5 s, le service gardé part aussi. Le cycle se répète.
- Effet : jusqu'à 2 clients par 2,5 s au lieu d'un, soit 48/min au lieu de 24/min (spec §3.5 point 3, DEC-110 B : « jamais perdu, jamais doublé »). Revenu à la main, XP ClientManual et `servedByHand` gonflés. Le seau Net de CounterServe (4 jetons/s) ne l'empêche pas.
- Preuve (modèle) : `counter_double.py` (scratchpad de la session) reprend `onCounterServe` et `WelcomeRules.HandServe` avec une file toujours pleine. Sortie :
  ```
  4 Hz : encaissements en 60 s = 25 ; plus petit ecart = 2.5
  martelage irregulier : encaissements en 60 s = 38 ; ecarts < 1 s : 13
  macro : encaissements en 60 s = 49 ; ecarts : [2.35, 0.15, 2.35, 0.15, ...]
  ```
  Un joueur qui martèle irrégulièrement fait déjà +50 %, sans tricher.
- Correctif proposé (Lead) :
  ```lua
  local function onCounterServe(player: Player, postArg: unknown)
      if postArg ~= "Tickets" or heldServe[player] then
          return -- un appui est déjà gardé : il prend le prochain créneau
      end
      local allowed, wait = WelcomeRules.HandServe(lastServeAt[player], os.clock())
      if allowed then
          serveByHand(player)
          return
      end
      heldServe[player] = true
      task.delay(wait, function()
          heldServe[player] = nil
          if player.Parent ~= nil and WelcomeRules.HandServe(lastServeAt[player], os.clock()) then
              serveByHand(player)
          end
      end)
  end
  ```
  Ajouter un test pur : sortir la décision « garder, servir, ignorer » dans `WelcomeRules` (par exemple `HandServeDecision(lastAt, now, held)`) et la tester dans `Welcome.spec` avec la séquence 0 / 0,1 / 2,35 / 2,5.

### M2 — Un client peut écrire « Heritage » vu : fin de l'accueil déclenchée, réparation et cinématique sautées
- Catégorie : §5 (le client décide), sécurité. Fichiers :
  - `src/server/Services/CinematicService.luau:79` (HEAD ; ligne 67 avant 0ee1589) : `onSeen` écrit tout identifiant de `Cinematics.SeenIds`, y compris `"Heritage"`. Pourtant `Config/Cinematics.luau:256-257` dit que « Heritage » est écrit par le serveur seul et que l'accusé ne sert qu'à la mesure.
  - `src/server/Services/WelcomeService.luau:85-90` : n'importe quel accusé « Heritage » met `acked = true`.
  - `src/shared/Utilities/HeritageLiftRules.luau:97-98` : le commentaire « "Heritage" seul (accusé forgé) ne restaure rien » n'est vrai que tant que TBar6 n'est pas payée.
- Scénario : `ReplicatedStorage.Remotes.CinematicSeen:FireServer("Heritage", "Finished")` à n'importe quel moment de l'accueil.
  1. Le serveur écrit `cinematicsSeen.Heritage`, puis `SeenReceived` → `WelcomeService` : accueil fini tout de suite. Le 1er cadeau (20 €) s'ouvre dès la 1re minute au lieu d'environ 8:45, le niveau s'affiche et la patience de 60 s démarre.
  2. Si TBar6 n'est pas encore payée : à son achat, `RepairPending` est faux et `IsRestored` vrai. Le téléski est restauré sans boulon, la cinématique ne part jamais (Repair renvoie `NotPending`) et « Bon retour » ne propose plus la réparation.
- Gain : faible (20 € avancés de quelques minutes, rien n'est doublé). Mais la fin de l'accueil devient déclenchable par le client, ce que la mission demandait de vérifier, et un joueur perd l'histoire sans retour possible.
- Correctif proposé (Lead) :
  1. `Config/Cinematics` : ajouter `ServerSeenIds = { "Heritage" }`. Dans `onSeen`, un identifiant de cette liste **n'est jamais écrit** par l'accusé : seuls `SeenReceived` et la mesure partent, et seulement si l'entrée existe déjà (`set[key] ~= nil`).
  2. `WelcomeService` : `acked = true` seulement si `data.cinematicsSeen.Heritage` existait avant l'accusé. Le point 1 suffit, le point 2 protège en plus.
  3. Corriger le commentaire de `HeritageLiftRules:97-98`.
  4. Test : un cas dans `Analytics.spec` ou `Cinematic.spec` qui exige qu'un accusé « Heritage » sans écriture serveur ne change pas l'ensemble.

## Défauts mineurs

| # | Fichier:ligne | Problème | Correctif proposé |
|---|---|---|---|
| m1 | `HeritageCinematic.luau:171` | `Repair` ne contrôle pas la distance : le boulon peut être serré de n'importe où dans SA vallée (le client seul applique `ButtonDistance` 45 studs). Rien n'est gagné, seule la mise en scène est sautée. | Refuser `"TooFar"` au-delà de `ButtonDistance + 15` studs de la gare aval (`ValleyService.GetCharacterLocal` contre `BottomX/BottomZ` du modèle), ou noter dans le contrat que c'est accepté. |
| m2 | `VisitorService.luau:774-780` | Les 3 skieurs de l'ouverture reviennent si le joueur quitte puis revient moins de 60 s après l'achat d'OpenTBar (nouvelle `Sim`, `openingChecked` remis à zéro) : +3 clients à chaque reconnexion rapide. | Ne les ajouter que si `boughtAt >= ` début de session (os.time() au chargement), ou garder la règle « une fois par session » avec cette condition. |
| m3 | `Types/Network.luau:249-254` et `SpotlightController.luau:57` | Le seau CinematicSeen (2 jetons, 1 / 10 s) sert aux aides du projecteur **et** à l'accusé « Heritage ». Si deux aides partent juste avant la fin de la cinématique, l'accusé est rejeté en silence : l'accueil finit 90 s plus tard (`AckGraceSeconds`). Une aide rejetée est aussi rejouée à la session suivante. | Capacité de 3 jetons, ou flush des aides suspendu pendant `CinematicController.IsPlaying()` et 10 s après. |
| m4 | `CinematicService.luau:125` (MarkSeen, HEAD) et `HeritageCinematic.luau:176-180` | La réparation dépend de la place libre dans `cinematicsSeen` (plafond 32). Si l'ensemble est plein, `Repair` renvoie `SeenFull` à chaque essai : le bouton revient et rien ne se passe, sans fin. Aujourd'hui 12 identifiants sur 32, aucun retiré dans l'historique. Mais `sanitizeSeen` (`Types/PlayerData.luau:1146`) **garde les identifiants inconnus** : chaque aide renommée plus tard prendra une place pour toujours. | `MarkSeen` d'un identifiant serveur (ServerSeenIds de M2) passe le plafond, ou `sanitizeSeen` écarte les identifiants absents de la Config. |
| m5 | `WelcomeRules.luau:69-71`, `LookService.luau:62-80` | `LookAllowed` ne tient pas compte de la fin de l'accueil : seule l'apparence du guichet est proposée pendant **tout** le Réveil, alors que §3.5 point 6 dit « avant la fin ». Écart documenté comme « choix prudent du Lead ». | À trancher par game-economy-designer ou le Studio Director (règle de design, pas de correctif QA). |
| m6 | `UpgradeService.luau:302` (`StepOptions`) | Ne filtre pas la maintenance (quarantaine), alors que `BuyStep` refuse `"Maintenance"`. La carte « Bon retour » peut donc conseiller une pastille inachetable pour un profil en quarantaine (rare). | `if ConstructionService.IsInMaintenance(player) then return options end` en tête de `StepOptions`. |
| m7 | `SettingsRules.luau:468-470` (`Decode`) | Un format **plus récent** que celui du code (`LENGTH_BY_VERSION[version] == nil`) donne **tous** les réglages par défaut. Cas réel : pendant une mise à jour Roblox, les anciens serveurs restent en vie. Un joueur dont les réglages ont été écrits au format 4, qui rejoint un serveur resté au format 3, perd tous ses réglages ; le vieux serveur les réécrit ensuite par défaut (`MarkDirty` à la 1re sauvegarde). Le défaut existait déjà aux formats 2 et 3 ; il revient à chaque nouveau format. | Pour les formats futurs : si `version > FORMAT_VERSION` et que la liste a au moins `ENCODED_LENGTH` entrées, lire les sections connues (elles sont toujours ajoutées à la fin) et garder la queue telle quelle à la réécriture. Ou ne jamais réécrire des réglages lus dans un format inconnu. À corriger **maintenant**, pour que le code du format 4 accepte le format 5. Test : Decode d'une liste au format 5 (43 entiers) qui garde les 41 premiers. |
| m8 | `CinematicService.luau:88` (0ee1589) | `replayed[player]` ne dure qu'une session. Après « Revoir les aides » puis un retour, la 1re aide revue est **comptée une 2e fois** dans `HintEnded`, et la mesure « une fois par joueur » est faussée. Aucun effet de jeu. | Garder dans le profil un petit entier « aides déjà mesurées » (un bit par notion, 7 bits), lu par `onSeen`, que `Forget` ne remet pas à zéro. Ou accepter l'écart et le noter dans `docs/analytics/`. |

Rappel, pas un défaut : le bonnet du cadeau du jour 1 n'est pas donné (`DailyGiftService.luau:17-21`, contradiction DEC-100 signalée par le Lead). Décision en attente.

## Points vérifiés sans défaut (lecture du code, statut `généré`)

- **HeritageBolt, spam** : seau de 1 jeton (1 / 5 s), validation « aucun argument », drapeau `repairing` (Busy), `NotPending` après la réparation. Le client renvoie au plus toutes les 6 s (`ResendSeconds`). Pas de double cinématique, aucun argent ni XP.
- **Avant les 3 étapes** : TBar6 n'est achetable qu'en dernier dans la voie Work (`PadRules` : 1re plaque non achetée de la voie ; ordre TBar7, TBar8, TBar6 dans `EconomyProgression.luau:756-783`). Sans TBar6, `Repair` renvoie `NotPending`.
- **Rejouer la cinématique** par la Remote : impossible (`NotPending` une fois vu). `DebugDispatch`, `HeritageBoltReset` et `ResetProfileForDebug` sont limités à Studio.
- **Départ pendant la réparation** : « vu » est écrit avant `SaveAsync`, et la sauvegarde de départ le reprend. Au retour : accueil fini (`seenAt < sessionStartedAt`), cinématique non relancée (risque 9, voulu).
- **Départ puis retour pendant l'accueil** : `WelcomeService` recalcule l'état par session à partir du temps de jeu **cumulé** (`GetPlayTime`, sauvegardé), ce qui borne bien à 10:00. Le 1er cadeau est permis dès la 2e session (`sessionCount` incrémenté au chargement), ni perdu ni doublé (`DailyRules.Open` inchangé). Une réparation payée mais non serrée revient (`publishPending` au chargement) et « Bon retour » la propose en premier.
- **Fin de l'accueil bloquable par le client** : non. Sans accusé, la fin arrive 90 s après la réparation, et au plus tard à 600 s de jeu cumulé. La patience infinie s'arrête donc toujours.
- **Fuites** : `task.delay` de CounterService borné à 2,5 s avec contrôle `player.Parent` ; tables par joueur nettoyées au départ (Counter, HeritageCinematic, WelcomeService, NextActionService, CinematicService `replayed`). Une seule boucle de 2 s dans WelcomeService. Connexions du client créées une seule fois dans `Start`.
- **NextActionService** : mêmes contrôles que l'achat (PadRules.Visible + Condition = `CanBuy` ; `CheckStep` et le verrou des sièges du télésiège ; `HirePrice`). Rien n'est acheté ni débité. Seul écart : m6.
- **Hint\* dans CinematicSeen** : 12 identifiants pour un plafond de 32 (`Spotlight.spec` le vérifie). Environ 30 octets par entrée, moins de 0,4 Ko en tout pour un budget de 24 576 (DEC-065). Mesure `HintEnded` envoyée seulement au 1er accusé. Risque à long terme : m4.
- **Tests (relecture §3)** : les 4 specs sont dans `RunAll` (lignes 154-157). `Beauty.spec` : HeritageBolt est ajoutée à la liste autorisée avec une justification. `Spotlight.spec` : délai de HintSkill passé de 8 à 3 s, justifié par le découpage en deux temps demandé par ui-ux (message de 2c049b6) ; aucune décision DEC n'est citée, mais le changement est cohérent avec le code.

### Commits 0ee1589, 89dc71e, 9e311ca (2e Lead)
- **HintsReplay** : la Remote ne prend aucun argument (`ValidReplayArgs` refuse aussi un `nil` explicite), 1 jeton rechargé en 30 s ; le client attend 31 s entre deux demandes (`REPLAY_SPACING`). `Forget` ne retire que les identifiants de `SpotlightRules.Notions`. « Heritage », « Arrival », « FirstGlow », « VillageOpen » et « Onboarding » ne peuvent donc pas être oubliés : pas de cinématique rejouée, pas de mission 1.3 rouverte, réparation intacte. Effet limité à `MarkDirty` (sauvegarde regroupée) : pas de spam de DataStore. Les accusés en file sont vidés côté client avant l'envoi. Seul défaut : m8, qui ne touche que la mesure.
- **Réglages au format 4** : `assist` est ajoutée À LA FIN (`since = 4`). Les formats 1 à 3 sont relus sans correction et reçoivent les défauts (Oui, Non). `Validate` refuse une section manquante ou un champ inconnu. Codage de 41 entiers, moins de 300 octets, testé. Le serveur ne lit pas `assist` : aucun effet de jeu. Les clients lisent la section de façon défensive (`assist` absente : aides montrées, appui simple Non). Les tests de `Settings.spec` sont **renforcés** (format 3 relu, valeurs hors défaut gardées, booléen illisible), pas affaiblis. Seul défaut : m7.
- **LiftQueueFull** : `QueueFullStep` est pur et protégé contre NaN. Horloge serveur (`os.clock`), valeur 0 quand la simulation est arrêtée, attribut écrit seulement au changement. Affichage seulement.
- **SpotlightController** : avec « Aides à l'écran » à Non, rien n'est montré ni marqué vu. « Revoir les aides » attend que l'attribut ne contienne plus aucune aide (10 s au plus), puis remet les aides de la session à zéro. HintCapacity attend `LiftQueueFull`. Aucune nouvelle connexion par image ; `SettingsController.Changed` est branché une fois.
- **89dc71e (tests recalés)** : les nouvelles valeurs suivent la spec et la Config. `Ads.perStep` commence à 0,33 et `Transport` vaut 0,2592 (ACCUEIL_10_MIN §12, `EconomyProgression.luau:1055-1104`). Le guichet v2 coûte 10 €, et le départage par identifiant donne banc, guichet, sapin. Le cadeau du jour 1 ne donne plus la Vitesse, qui passe au jour 4 (`EconomyProgression.luau:498-501`, DEC-110 A). Tolérances inchangées (1e-9, 1e-12). Aucun test affaibli.
- **9e311ca** : HintsReplay est ajoutée à la liste des Remotes autorisées de Beauty.spec, avec sa justification.

## Procédure Play courte : partie neuve jusqu'à la cinématique (TC-ACC-01)

Préconditions : place de test MET_Sandbox, store `MET_PlayerData_DEV`, Play Solo. Barre de commande, contexte **Server** : `local D = game:GetService("ServerScriptService").MET_Debug`.

1. `D:Invoke("ResetProfile")`, puis Stop et Play. Attendu : 180 € puis 10 € selon la spec, carnet non acheté, aucun attribut `WelcomeOver` ni `LevelVisible` sur le Player.
2. Acheter OpenSlope puis OpenTBar (plaques « Offert »). Attendu : 3 skieurs équipés arrivent au guichet vers 6, 14 et 22 s.
3. Encaisser à la main en martelant le bouton pendant 30 s. Attendu : au plus 12 à 13 encaissements (un toutes les 2,5 s). **Si deux encaissements tombent à moins d'une seconde d'écart, M1 est reproduit** : noter l'heure et la sortie.
4. Embaucher Léa. Attendu : la file ne perd personne (patience infinie) et au plus 12 arrivées en attente ; seule la plaque d'apparence du guichet apparaît.
5. `D:Invoke("PadsUntil", "TBar8")`. Attendu : sortie client « HeritagePrepare » (préchargement).
6. `D:Invoke("PadsUntil", "TBar6")`. Attendu : `HeritageBoltPending = true` sur le Player, repère au-dessus du téléski de loin, grand bouton à moins de 45 studs de la gare aval.
7. Maintenir R2 ou F 1 s puis lâcher. Attendu : l'anneau redescend. Maintenir 3 s. Attendu : 6 crans, coup sec, attribut retiré, lanternes une à une, puis cinématique d'environ 21 s.
8. À la fin de la cinématique, sortie serveur `[Welcome] <id> : fin de l'accueil`, `WelcomeOver = true`, `DailyReadyAt = 0`, icône du cadeau qui pulse.
9. Contrôle M2 (avant correctif, sur un 2e profil neuf, juste après l'étape 2), dans la barre de commande **Client** : `game.ReplicatedStorage.Remotes.CinematicSeen:FireServer("Heritage", "Finished")`. **Si `WelcomeOver` passe à true dans les 2 s, M2 est reproduit.**
10. Retour pendant l'accueil : sur un profil neuf, Stop après l'étape 6 puis Play. Attendu : le bouton revient, « Bon retour » ne s'affiche pas (absence de moins de 5 min), cadeau du jour 1 ouvrable (2e session).

Résultat obtenu : **non exécuté** (à faire en Play par le Studio Director ou le créateur ; joindre la sortie de la console).

## Ce qui n'a pas pu être vérifié

Aucun Play, ni Studio, ni PS5. Ressenti du maintien et du projecteur non jugé. Vibrations et sons non entendus. Modules UI (RepairButton, Spotlight, NextActionLine) non relus en détail : ils sont dans la zone ui-ux. Le mélange de versions de serveurs (m7) n'a pas été reproduit.

## Revalidation du 2026-12-10 (correctifs b27b867 du 2e Lead)

Statut : **généré**. Relecture du diff et des fichiers, plus un modèle Python de M1. Aucun test lancé, aucun Play.

| Défaut | Verdict | Preuve |
|---|---|---|
| **M1** encaissement doublé | **Fermé (modèle)** | `WelcomeRules.HandServeDecision` ignore tout appui tant qu'un appui est gardé. Le rappel `task.delay` revérifie `HandServe` avant de servir (`CounterService.luau:524-534`). `HandServeSlot` retient le créneau prévu (`lastAt + 2,5`) et non l'instant de l'appui : la tolérance de 0,2 s ne s'accumule pas. Modèle `counter_fixed.py` (scratchpad), sortie : `4 Hz: 25 en 60 s ; martelage irregulier: 25 ; macro (ancien abus): 25, plus petit ecart 2.50 s ; 2000 essais aleatoires : maximum 25`. 25 = un service à t = 0 plus 24 par minute. Avant le correctif : 38 et 49. |
| **M2** « Heritage » forgé | **Fermé** | `CinematicService.onSeen` (ligne 81 environ) : pour un identifiant de `Cinematics.ServerSeenIds`, retour **sans écriture** si le serveur ne l'a pas déjà écrit (`IsSeenValue(previous)`). Signal et mesure seulement s'il existe. `WelcomeService.luau:91-97` revérifie dans le profil serveur (`seenAt > 0`). Seul `MarkSeen` (serveur) l'écrit. `Forget` (HintsReplay) ne touche que les aides. |
| m1 boulon loin | Fermé | `onBolt` refuse `"TooFar"` au-delà de 45 + 15 studs. Repères cohérents : `record.bottom` (plan local, studs, la même source que `BottomX/BottomZ` du client) et `ValleyService.GetCharacterLocal` (même `ToLocal`). **Effet sur la procédure** : `MET_Debug HeritageBolt` passe désormais par ce contrôle ; le personnage doit se tenir près de la gare aval. |
| m2 skieurs d'ouverture | Fermé | `OpeningFresh(..., sim.startedAt)` : la plaque doit être achetée pendant la session. |
| m3 seau partagé | Fermé côté client | Aucun « déjà vu » d'aide n'est envoyé pendant une cinématique ni dans les 10 s qui suivent. Les 2 jetons restent donc libres pour l'accusé « Heritage ». |
| m4 plafond | **Fermé, sans risque pour l'identifiant serveur** | `RoomFor` exclut toute clé `IsServerSeenId` des victimes (ordre : inconnue, puis aide, puis autre identifiant client). `MarkSeen` ne l'appelle que pour un identifiant serveur. `sanitizeSeen` trie les identifiants serveur en premier : « Heritage » survit à une troncature. Effet de bord accepté : en dernier recours, un identifiant client (« Arrival », « Onboarding ») peut être évincé, et l'écran correspondant revient une fois. Ce cas n'arrive qu'avec 32 entrées, dont des identifiants retirés (16 identifiants déclarés aujourd'hui). |
| m5 apparence | Fermé (décision du Studio Director) | `allowedOffers` filtre seulement si `awakening and not over` ; `LookOpen` ouvre toutes les apparences après la fin de l'accueil. |
| m6 quarantaine | Fermé | `StepOptions` renvoie une liste vide en maintenance. |
| m7 format plus récent | **Fermé** | `Decode` accepte les formats `FORMAT_VERSION + 1` à `+ 8` : nos 41 entiers sont lus sans correction, la queue inconnue est gardée dans une table à clés faibles et réécrite telle quelle par `Encode` si les réglages ne changent pas. Toute modification (`SettingsService` remplace la table) écrit le format courant. L'identité de la table est conservée de `PlayerData` (Decode, ligne 1248) jusqu'à `Encode` (ligne 1589) : aucune copie entre les deux. Test ajouté dans `Settings.spec` (format 5 gardé, queue illisible abandonnée, version 99 remise aux défauts). |
| m8 mesure | Fermé | `Forget` passe l'entrée à 0 au lieu de la retirer. 0 n'est pas publié (`EncodeSeen`) ; la réécriture ne relance pas `HintEnded` (`fresh = previous == nil`). |

Observations restantes (mineures, sans action urgente) :
- Lecture incohérente de la valeur 0 : `HeritageLiftRules.boltDone` (`~= nil`) et `WelcomeService.evaluate` (`typeof number`) comptent une valeur 0 comme « vu », alors que `HasSeen` et `IsSeenValue` exigent > 0. « Heritage » ne peut valoir 0 que par une sauvegarde corrompue (`Forget` ne le touche pas). Proposition (Lead) : utiliser `CinematicRules.IsSeenValue` partout.
- Les 4 nouveaux identifiants du kit du début (SteveKey, Secret\*) peuvent être écrits par le client. Aucun code serveur ne les lit (vérifié par grep) : pas d'effet de jeu.

Reste à faire par l'humain : jouer TC-ACC-01 (étapes 3, 7 et 9 surtout) et `RunAll` (Welcome, Settings, Assist, HeritageLift), puis coller la sortie ici.
