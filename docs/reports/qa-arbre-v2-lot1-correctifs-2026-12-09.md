# Revue QA (2e agent, argent et session, DEC-071) : correctifs de l'arbre v2, lot 1

QA Engineer, 2026-12-09 · Relecture des correctifs du Lead suite à `docs/reports/qa-arbre-v2-lot1-2026-12-09.md` · Commit relu : c21ac4a (`git diff 46ddebd c21ac4a -- src tests`, 18 fichiers), fusionné dans 7eaf1e6 (aucune différence `src`/`tests` entre c21ac4a et 7eaf1e6) · Skills : `roblox-security-review`, `roblox-performance-review` · Méthode : **lecture du code seulement**. Aucun runtime Luau hors Studio (ni Lune ni luau dans le PATH), aucun Play par la QA. Les 4 fichiers du chantier admin non commités (AdminController, AdminService, StoryService, InputActions) n'ont pas été lus ni touchés. Procédure Play : `tests/manual/ARBRE_V2_LOT1_SIGNATURES.md` (TC-SIG-10 à 17 ajoutés).

## Verdict
**Aucun défaut bloquant.** M1, m1 à m5, m8, M2 et M3 sont corrigés à la lecture. **1 défaut moyen nouveau** : la reprise du car d'Émile disparaît encore en **changeant de serveur par le bouton « Jouer seul » / « Retour public »**. Je l'avais accepté à tort dans la 1re revue (« borné par le temps du changement »), sans avoir vu que ce changement est un bouton du jeu. **3 mineurs** (message « Busy » trompeur, facteur A approché, test m6 sur un profil synthétique). La garde `earnRate` ne peut pas être gonflée par un client, et le nouveau contrôleur client ne touche pas à l'argent. **Statut de tout ce qui suit : généré, relu.** Rien n'est vérifié en jeu tant que TC-SIG-10 à 17 n'ont pas été joués.

## 1. M1 : départ et retour (SignatureService, VisitorService)
| Contrôle | Constat (fichier:ligne) | Verdict |
|---|---|---|
| Garde au départ | `forget` (PlayerRemoving) copie `lever`, `bell` et `debt` dans `carried[UserId]` jusqu'à `CarryUntil` = max(readyAt et endsAt du levier, readyAt et arrivesAt de la cloche, départ + 900 s) (`SignatureService.luau:121-138`, `SignatureRules.CarryUntil`). | corrigé |
| Restauration | `sessionOf` reprend levier et cloche une seule fois, puis ne garde que la dette. `TakeCarriedDebt` la lit une fois à la création de la simulation (`VisitorService.luau:850`) et la remet à 0. L'ordre des deux gestionnaires `ProfileLoaded` est indifférent. | corrigé |
| `resetState` | La dette est relue avant `NewState` puis remise (`VisitorService.luau:613-619`). | corrigé |
| Valeur reprise | `SetArrivalDebt` : entier ≥ 0, NaN → 0, au plus 60 (`VisitorRules.luau:1217`). | conforme |
| Fuite mémoire | `purgeCarried` passe au plus une fois par minute depuis `Tick` et retire les entrées échues. Le volume reste borné par le nombre de joueurs partis dans les 15 dernières minutes, et un serveur vide s'arrête. | conforme |
| Changer de vallée | Impossible dans un même serveur : la vallée n'est libérée qu'à `PlayerRemoving` (`ValleyService.luau:377-397`). La garde suit le UserId, pas le n° de vallée. | conforme |
| Sauvegarde | Aucun champ ajouté au profil : tout est en mémoire du serveur (DEC-065 respecté). | conforme |
| **Changer de serveur** | Voir **M4** ci-dessous. | **défaut** |

### M4 (moyen, nouveau) : « Jouer seul » / « Retour public » remet la cloche à zéro
- **Scénario** : ACC_SB acquise, serveur public. On sonne. 15 s plus tard, 30 skieurs arrivent et paient au guichet, et `BellRegrouping` vaut 30. On appuie sur « Jouer seul » (Remote `SoloPlay`). Le serveur réservé charge la même sauvegarde, mais `carried` n'existe que dans la mémoire de l'ancien serveur. On arrive donc avec `BellReadyAt` = 0 et une dette à 0, et la cloche est prête tout de suite. On sonne, puis on appuie sur « Retour public », et ainsi de suite. Le délai de 60 s de SoloService (`lastAccepted`, `SoloService.luau:56`) et le seau de la Remote sont **eux aussi en mémoire par serveur** : ils repartent à zéro à chaque arrivée. On obtient environ **30 skieurs payants en plus toutes les 40 à 90 s**, au lieu de 0 en moyenne toutes les 480 s. La boucle est bornée, mais elle se fait sans quitter le jeu, avec un bouton du menu. Le levier (+20 % pendant 60 s, repos 240 s) se relance de la même façon.
- **Gain chiffré** : 30 × D(N), avec D(N) = 15 € + 0,20 € × N (dépense d'un skieur, §4 ter), soit 750 € au niveau 50, et plus avec la Fête. Rien n'est créé hors des skieurs qui paient (D11 tenu), mais la garantie « 0 en moyenne » de la signature est cassée.
- **Correctif proposé (lead-luau-developer, arbitrage du Studio Director)** :
  - (a) **Sans nouvel octet de sauvegarde** : à la création d'une session, s'il n'y a pas d'entrée `carried` et que `away.departedAt` (déjà sauvegardé chaque seconde par OfflineService) date de moins de `CooldownSeconds` (480 s), poser `bell.readyAt = departedAt + 480` et `lever.readyAt = departedAt + 60 + 240`. C'est le pire cas : on suppose que la cloche venait d'être sonnée. Un joueur honnête perd au plus 8 minutes de cloche après un changement de serveur. Attention : OfflineService réécrit `departedAt` chaque seconde. Il faut donc lire la valeur **du chargement**, par exemple avec `OfflineService.GetLastSettlement`, ou relever la valeur dans `ProfileLoaded` avant le premier pas d'OfflineService.
  - (b) **Ou alors** : garder `carried` dans MemoryStoreService (une table de hachage par UserId, avec une durée de vie `untilAt - now`). Cela passe d'un serveur à l'autre sans toucher au profil.
  - À éviter : les TeleportData, que le client peut falsifier.
- Ce cas **ne se teste pas dans Studio** : SoloService refuse la demande avec le refus « Studio ». Il faut une place de test publiée (TC-SIG-12).

### Remarques (non comptées)
- `session.debt` est la dette lue au début du dernier `Tick` : elle peut avoir jusqu'à 1 s de retard. Si le joueur part dans la seconde où le car arrive, la dette gardée vaut 0, mais les 30 skieurs du car disparaissent avec la simulation : ce départ ne rapporte rien.
- `resetState` vide la file des groupes mais garde la dette. Le joueur peut donc perdre jusqu'à 30 arrivées. Cela ne crée pas d'argent et va contre lui : c'est acceptable.

## 2. Mineurs de la 1re revue
| ID | Constat | Verdict |
|---|---|---|
| m1 | Levier : `StopLever` met `endsAt` à `now` et garde `readyAt` ; la branche ne s'applique que si l'Heure de pointe est en cours (`SignatureService.luau:209-215`). Cloche : `Tick` ne la remet jamais à zéro quand la compétence disparaît, donc `readyAt` reste, et un car déjà en route arrive quand même. Test : `ArbreV2Qa.spec:175`. | corrigé |
| m2 | `onUse` lit `session.open`, posé par `Tick` à partir de `VisitorRules.CanRun` (`:181, :294`). Une session neuve démarre avec `open = false` : avant le premier `Tick` (au plus 1 s), on reçoit un refus `Unavailable`, ce qui ne pose pas de problème. | corrigé |
| m3 | `shuttleAcc` est plafonné à `GROUP_MAX` (`VisitorRules.luau:1257`). Test sur 600 pas : `ArbreV2Qa.spec:229`. | corrigé |
| m4 | `BellArrival(…, room)` : le car attend sans rien consommer. `groupRoom` est lu avant les pas, et le car est ajouté avant les pas (`VisitorService.luau:686`), donc la place est exacte. Refus `Busy` si la place manque. **Mais voir m9.** | corrigé |
| m5 | `player.Parent == nil` est testé avant `sessionOf` dans `Tick`, dans `onUse` et dans `ProfileLoaded`. `IsLeverActive` ne crée pas de session. | corrigé |
| m6 | Test synthétique (`ArbreV2Qa.spec:248-286`) : compétences inconnues ignorées, ❄ identiques, `HasRule` sans erreur ; validateur `SignatureUse` vérifié avec rien, nil, NaN, table, chaîne de 5 000, 2 arguments, mauvaise casse. **Mais voir m11.** | corrigé en partie |
| m7 | Hors périmètre de cette relecture : la Config pointe maintenant vers `Tree/MET_Tree_*` (32 occurrences). | à voir en Play |
| m8 | `Anomalies` renvoie `signature` (refus) et `signatureCarried`. Nouvelle commande `SkillVisuals [cible]` (`DebugService.luau:525-541`). | corrigé |

### m9 (mineur, nouveau) : « Busy » sert pour deux causes différentes
`onUse` répond `Busy` quand la file des groupes est pleine (`SignatureService.luau:298`), et ce test passe **avant** `RingBell`. Le joueur lit alors « Le car d'Émile est déjà en route. » (`Strings.luau:2639`, `SkillSheetRules.RefusalText`) alors qu'aucun car n'est en route, et même quand la vraie raison serait `NotReady` (recharge). **Correctif** : appeler `RingBell` d'abord, puis tester la place seulement si la cloche est prête. Utiliser un refus distinct (`Full`), avec son texte écrit par l'ui-ux, par exemple « Trop de monde arrive déjà, réessaie dans un instant. ». Le contrat `ClientContract.ActionResult.use` est à compléter.

## 3. Performance (M2, M3)
- **M2 : corrigé.** `sanitize` détruit toute `Light` des modèles réutilisés (`SkillVisualService.luau:119-132`). Les formes provisoires et le contrôleur client n'en créent aucune : aucun `PointLight`, `SpotLight` ni `SurfaceLight` dans le service, le contrôleur, la Config ou les règles (grep). L'allumage passe par le Neon côté client. `GetDebug().lights` doit rester à 0 (TC-SIG-15).
- **M3 : corrigé.** `rebuild` est partiel : la clé `Key` et la signature `PlaceSignature` font que seuls les objets ajoutés, retirés ou déplacés sont recréés (`:278-335`). `schedule` regroupe les demandes avec un drapeau et attend `Limits.RebuildSeconds` = 1 s depuis la dernière reconstruction (`:338-359`). Le rappel différé ne fait rien si le joueur est parti (`player.Parent`), ce qui ferme aussi le risque de « dossier orphelin » de la 1re revue. Remarque : à la toute première pose, il n'y a pas encore d'état, donc pas de drapeau. Deux reconstructions peuvent alors suivre dans la même seconde, mais la seconde ne crée rien (coût : un calcul des places).
- Client (`SkillVisualController`) : boucle `Heartbeat` sur les objets suivis, mouvements seulement près de la caméra, `refreshNear` une fois par seconde, figurants détruits après `SKIER_SECONDS`. Un véhicule ne repart pas avant 20 s (côté serveur). Coût raisonnable à la lecture, **à mesurer en Play à 2 joueurs** (TC-SIG-16).

## 4. Garde `earnRate` proportionnelle
| Contrôle | Constat | Verdict |
|---|---|---|
| Entrées | Toutes lues côté serveur à chaque seconde (`VisitorService.luau` publishAttributes) : niveau (`ProgressService.GetLevel`), part de l'arbre (`GetSkills`, profil serveur), F (`BoostService.GetSpendMultiplier`), nocturne (`counter.arrivalFactor` calculé par le serveur), Heure de pointe (`SignatureService.IsLeverActive`), car (`HasRule`). `SetEarnRateThreshold` n'est appelé par aucune Remote. | le client ne peut pas la gonfler |
| Bornes | Entrées non finies remplacées, niveau dans [1, 10 000], F dans [1, 2], part dans [0, 1], plancher de 700 €. Un seuil invalide revient au seuil fixe. `thresholds` est vidé à `PlayerRemoving`. | conforme |
| Formule | `1,25 × (R×A×F×Nu×H + 30×D×A×F) + 580 €`, avec R = 60 € × N et D = 15 € + 0,20 € × N : identique au §4 ter. Les cas « 8 080 € » et « 11 455 € » sont testés (`ArbreV2Qa.spec:53-83`). | conforme |
| Fenêtre | Le seuil retenu est le plus haut vu pendant la minute (une Fête qui se termine en cours de minute ne déclenche pas d'alerte). C'est un relevé seulement : le crédit n'est pas bloqué, comme avant. | conforme |

### m10 (mineur) : le facteur A est une approximation
Le §4 ter dit « A = 1 + gains de son arbre » (+44,1 % pour l'arbre complet). Le code utilise `1 + 0,45 × (compétences acquises / compétences jouables)` (`SkillTreeRules.PlayableShare`), c'est-à-dire une part en **nombre de nœuds**, sans pondérer par l'effet sur la recette. Si les premiers maillons rapportent plus que la moyenne, A est sous-estimé, ce qui peut produire de fausses alertes, mais aucun argent. L'écart reste sous la marge de 1,25 dans les cas plausibles (exemple : 30 % des nœuds pour 80 % du gain donne A réel 1,36 contre 1,135 calculé, soit un rapport de 1,20). **À confirmer par game-economy-designer** dans `economy_earnrate_guard_check.py`. Par ailleurs, les valeurs de la garde sont recopiées dans `EconomyRules.EarnRateGuard` au lieu de `Config/Economy.Guards` (zone de l'économie) : il y a un risque d'écart si l'une change sans l'autre. Pour le plancher, le risque est nul, car `trackEarnRate` reprend aussi `Economy.Guards`.

## 5. Contrôleur client SkillVisualController
Ses `require` se limitent à BuildGeometry, Characters, ClientContract, SkillVisualRules, SkillVisuals et World : **aucun `Net`, aucune Remote, aucun solde, aucun prix**. Il ne fait que des changements locaux (PivotTo, transparence, matière, `CanCollide` local du véhicule pendant son trajet), qui ne sont pas répliqués. Le serveur ne lit rien du client pour ces objets. **Aucune confiance dans le client pour l'argent.**

### m11 (mineur, test) : m6 ne charge pas un vrai profil v1
Le test passe par une table `skills` écrite à la main, pas par un profil v1 décodé et migré (`StationCodec`, migrations). Il reste à exécuter TC-SIG-09 étape 1 en Play, ou à ajouter un cas qui décode un instantané v1 de `SaveV8.spec`.

## Récapitulatif
| ID | Gravité | Module (propriétaire) |
|---|---|---|
| M4 | moyen | SignatureService, avec OfflineService `away` ou MemoryStore (lead-luau-developer, arbitrage du Studio Director) |
| m9 | mineur | SignatureService + texte `Full` (ui-ux) |
| m10 | mineur | EconomyRules / Config/Economy (game-economy-designer, puis lead) |
| m11 | mineur (test) | tests/unit (lead-luau-developer) |

## Vérifications réellement effectuées
- `git diff 46ddebd c21ac4a --stat -- src tests` : 18 fichiers. `git diff c21ac4a 7eaf1e6 --stat -- src tests` : vide.
- Lecture complète de SignatureService, SkillVisualService, des parties concernées de VisitorService, EconomyService, SignatureRules, EconomyRules, SkillTreeRules, VisitorRules, ValleyService, SoloService et OfflineService (en-têtes), ainsi que de `ArbreV2Qa.spec` et `ARBRE §4 ter`.
- grep : aucune `Light` créée ; `ArbreV2Qa.spec` et `SkillVisuals.spec` sont bien enregistrés dans `RunAll.luau` (l. 13, 56).
- `stylua --check` sur 6 fichiers : des différences sont signalées sur **tous** les fichiers, mais elles viennent des fins de ligne CRLF de la copie Windows (`core.autocrlf=true`). Résultat non concluant.
- **Non vérifié** : exécution des tests unitaires (aucun runtime ; à relancer avec RunAll en Studio), et tout comportement en jeu.
