# Relecture QA (2e agent) : sauvegarde R-01 à R-03 et anti-triche SEC-01

QA Engineer, 2026-12-11. Commits relus : `4697533` (sauvegarde) et `3eaff82` (SEC-01), fusionnés dans `prototype-d3` par `5c22edf`. Skills appliquées : `relecture-code-ia`, `roblox-security-review`, `roblox-data`.

**Statut des preuves** : relecture complète des fichiers modifiés. Les règles de SEC-01 ont été portées en Python et simulées (voir la fin du rapport). **Aucune spec n'a été lancée et aucun Play n'a été fait** : ni Luau ni Lune dans l'environnement, pas d'outil MCP Studio dans cette session. Le statut le plus haut est donc « exécuté localement » pour la simulation, et « généré » pour tout le reste.

## 1. Verdict par point

| Point | Verdict (sur lecture) | Détail |
|---|---|---|
| R-01 : taille, budget, pas de boucle | OK | `SaveAudit.BackupDecision` vérifie la taille JSON (au plus 256 Ko) et une réserve de 20 sur le budget `UpdateAsync`, avant toute écriture. La copie n'est écrite qu'une fois par chargement qui migre (`migratedFrom ~= nil`). Le profil migré est écrit dans la même écriture que la prise du verrou, donc le chargement suivant ne migre plus et la copie n'est pas réécrite en boucle. La transformation est pure et peut être rejouée. La copie part dans un `task.spawn`, le chargement ne l'attend pas. |
| R-01 : `UserId` dans la clé (RGPD) | OK pour le code, **défaut dans la doc** (SAV-A) | Clé `premigration_<UserId>`, et `{ userId }` est passé en métadonnée d'`UpdateAsync`. Mais la liste d'effacement de `TechnicalArchitecture.md` ne cite pas cette clé. |
| R-02 : pas de blocage, pas de double session | OK | `"Expired"` ne peut arriver qu'une fois par chargement (`takeExpired` passe à vrai) : l'attente ajoutée vaut 10 s au plus. `waitForRelease` s'arrête à l'arrêt du serveur ; l'annulation et l'arrêt sont revérifiés à chaque tour. Sans MessagingService (Studio), rien n'est attendu. Pas de double écriture : toute écriture de l'ancien serveur exige son `sessionId` (`Owns`), qui ne correspond plus une fois le verrou repris. |
| R-03 : rien n'écrase une session plus récente ; BindToClose ≤ 30 s | OK | `ReleaseWithFinal` n'écrit que si le verrou porte toujours le `sessionId` de l'instantané (un GUID). Les courses avec un retour du joueur sur le même serveur ont été vérifiées dans les deux ordres : le résultat est le même. À l'arrêt, chaque instantané a un seul essai (`attemptsCap` 1, attente de budget 2 s au plus), et la boucle d'attente reste bornée par `SHUTDOWN_TIMEOUT` = 25 s. |
| SEC-01 : exemptions toujours levées | OK au départ et à la mort ; **2 réserves** (SEC-A, SEC-C) | Au départ : `rides[player] = nil` dans `PlayerRemoving`. À la mort : la dameuse et la motoneige font `finish` sur `Died` et `CharacterRemoving`. Le télésiège lève l'exemption sur `CharacterRemoving` (`CharacterAutoLoads = false` : le retrait a lieu à la réapparition) ; d'ici là, `Health <= 0` exempte de toute façon. |
| SEC-01 : aucun `PivotTo` serveur oublié | OK | Grep complet ci-dessous : 21 déplacements de personnage dans `src/server`, tous couverts. |
| SEC-01 : aucun joueur honnête expulsé | **Défaut corrigé** (SEC-B) ; un risque résiduel (SEC-D) | Les cas tremplin, cinématique, téléportations et gel réseau de moins de 4 s à skis sont OK dans la simulation. |
| Procédure de restauration | Exacte sur les API ; **3 points à corriger** (PROC-A à C) | `GetVersionAtTimeAsync`, `ListVersionsAsync`, `GetVersionAsync` et la forme `{ data, session }` sont corrects. |

### Grep des déplacements de personnage (`src/server`)

`PivotTo` / `.CFrame =` sur un personnage ou sa racine. Aucun `MoveTo`, `SetPrimaryPartCFrame` ni `ApplyImpulse` sur un personnage.

| Endroit | Couvert par |
|---|---|
| AfterChaletService:908 | NoteTeleport :909 |
| ChairRideService:300 (`root.CFrame`, ChairBoard Studio) | NoteTeleport :301 |
| ConstructionService:669 | NoteTeleport :670 |
| GroomerService:215 (pose dans la cabine) | racine ancrée + exemption `Groomer` |
| GroomerService:429 et :437 (sortie, dans `releaseCharacter`) | NoteTeleport :506, puis exemption levée :507 |
| GroomerService:459 | NoteTeleport :460 |
| PadService:479 | NoteTeleport :480 |
| SnowmobileService:394 (pose sur le siège) | racine ancrée + exemption `Snowmobile` |
| SnowmobileService:512 (descente) | NoteTeleport :517 |
| SummitService:334 et :1029 | NoteTeleport :335 et :1030 |
| ValleyService:324, :342, :348 | NoteTeleport :325, :343, :349 |
| VillageService:286 et :313 | NoteTeleport :287 et :314 |
| MovementService:384 | c'est le retour forcé lui-même |

Côté client, le personnage local n'est déplacé que par :
- `ChairRideController:126` (descente du siège, pendant l'exemption et son délai) ;
- `SnowmobileController:254` (racine ancrée) ;
- des rotations sur place (`SkiController:735`, `CounterFacingController:98`).

Les cinématiques bougent des copies (`PoseRig`, `Props`), pas le personnage du joueur.

## 2. Défauts

### S1
Aucun.

### S2

**SAV-A · L'effacement RGPD documenté oublie la copie d'avant migration** (lead-luau-developer, `docs/TechnicalArchitecture.md:1467-1473`)
- La liste d'effacement ne cite que `player_<UserId>`. Elle dit aussi : « Toute nouvelle clé par joueur doit suivre la forme `player_<UserId>` et être ajoutée à cette liste ».
- Or `premigration_<UserId>` contient un profil complet et n'expire jamais. Quelqu'un qui suit la doc laisse donc ce profil en place après une demande d'effacement.
- La procédure (§5) cite bien les deux clés, mais c'est la doc d'architecture qui fait référence.
- Correctif proposé :
  - à l'étape 1, ajouter `RemoveAsync("premigration_<UserId>")` dans `MET_PlayerData` et `MET_PlayerData_DEV` ;
  - corriger la règle en « forme `<préfixe>_<UserId>` » ;
  - ajouter le modèle `premigration_{UserId}` dans la configuration d'effacement du Creator Hub (action du créateur).

**SEC-A · L'exemption du télésiège s'obtient par Remote, sans être assis** (lead-luau-developer, `ChairRideService.luau:153-215`)
- `ChairRide(true)` envoyé près du départ de n'importe quel télésiège exempte le joueur pendant toute la montée, plus `RideGrace` (3 s), plus `RideGraceSeconds` (2 s).
- Le serveur ne vérifie jamais que la racine suit le siège.
- Scénario : un tricheur embarque, puis se téléporte ou file à n'importe quelle vitesse pendant toute la durée d'une montée. Il peut recommencer dès qu'il revient près d'un départ.
- C'est moins grave qu'avant SEC-01 (`Sit`, posé par le client, exemptait sans limite), mais c'est un reste du même défaut. L'enjeu grandit dès que `Races` ou `Leaderboards` seront allumés : `RaceService` ne refuse pas le télésiège.
- Correctif proposé :
  - à partir de `boardAt + 1 s`, vérifier une fois par seconde que la racine reste à moins d'environ 12 studs de `ChairCycle.SeatCFrame(loop, s(heure serveur))` ;
  - sinon, appeler `clear(player)` (fin de l'exemption) et compter l'anomalie `chairOffSeat` ;
  - mettre la règle dans une fonction pure, avec une spec.

**SEC-B · Recalage trop court : un joueur honnête avec un aller-retour réseau de plus de 1 s pouvait être expulsé** (CORRIGÉ)
- Après un retour forcé, le client continue d'envoyer ses positions d'avant tant qu'il n'a pas reçu la sienne.
- Avec `PullSettleSeconds = 1`, ces positions périmées donnent un « Jump » compté dès 1 s. Résultat : 2 retours comptés par incident, ou plus si le client continue d'avancer, et une expulsion au 3e incident au lieu du 5e.
- La spec existante figeait d'ailleurs ce comportement (« après le délai : de nouveau compté »).
- Correctif appliqué : `src/shared/Config/Movement.luau`, `PullSettleSeconds` passe de 1 à 3. Aucun gain pour un tricheur : pendant le recalage, tout excès est ramené à la même position, sans rien compter.
- Nouveau test dans `tests/unit/SpeedGuard.spec.luau` : « Recalage : client lent (aller-retour 2,5 s)… ».
- Preuve : le même test, porté en Python, compte 9 retours et une expulsion avec 1 s, et 3 retours sans expulsion avec 3 s. Spec Luau **non lancée**.
- **À reporter par le Lead** : la doc dit encore « pendant 1 s » (`TechnicalArchitecture.md:1083`).

### S3

| N° | Où | Défaut | Correctif proposé |
|---|---|---|---|
| SAV-B | `PlayerDataService.luau:751-771` | Chargement annulé ou arrêt du serveur juste après une migration : le profil migré est déjà écrit, mais `writeMigrationBackup` vient après le `return` de la branche annulée. La copie n'est jamais écrite. | Appeler `writeMigrationBackup(userId, acquired)` avant le test `ticket.cancelled or shuttingDown`. |
| SEC-C | `GroomerService.luau:467-507` | `SetRideExempt(player, "Groomer", false)` vient après des calculs sans protection (`GroomerRules.Progress`, `motionDiag`, `ExpectedSeconds`). Une erreur à cet endroit laisse l'exemption et le contexte « dameuse » actifs jusqu'au départ du joueur. | Lever l'exemption juste après `sessions[player] = nil`, et garder `NoteTeleport` après `releaseCharacter`. |
| SEC-D | `Config/Movement.SpeedCheck` | Un skieur honnête à 80 studs/s figé plus de 4,5 s par le réseau reçoit un retour compté (« Jump »). À pied, il faut plus de 5,5 s. Il faudrait 5 incidents en 5 min pour une expulsion. | Accepter, et le vérifier en Play (tests 6 et 7). |
| SEC-E | `MovementService` (`KickEnabled` partout) | En Studio, toute téléportation du personnage faite par la barre de commande ou par MCP, sans `NoteTeleport`, est ramenée. Au 5e retour, le créateur est expulsé pendant ses tests. | Décision du Lead : `KickEnabled` coupé sous `RunService:IsStudio()`, ou procédures de test qui appellent `NoteTeleport`. |
| PROC-A | procédure §1 et §2.2 | « Chercher dans les logs du serveur » : Roblox ne garde pas la sortie d'un serveur après son arrêt (console F9 en direct seulement). Cette étape ne peut pas être suivie pour une plainte arrivée après coup. | Passer en premier par la copie `premigration_` (elle contient déjà `sourceVersion` et `sourceUpdatedTime`), puis par `ListVersionsAsync` sur la date de la plainte. Le journal reste un plus. |
| PROC-B | procédure §0 « on peut toujours revenir en arrière » | Inexact : Roblox ne garde qu'une version par heure UTC. L'écriture de restauration remplace la version de l'heure en cours si le joueur a sauvegardé dans la même heure, et l'état d'avant la restauration est alors perdu. | Avant 4 c), lire l'état actuel (`GetAsync`) et le copier dans `prerestore_<UserId>` (clé à ajouter à la liste RGPD), ou l'imprimer en JSON. |
| PROC-C | procédure §6 | L'étape 2 ne dit pas comment poser un profil d'ancien schéma. Il faut une place de test publiée avec l'accès aux API : sans cet accès, le store est en mémoire et la barre de commande ne le voit pas. L'étape 6 (`SaveFail(false)`) n'a pas de rapport avec ce test. | Ajouter l'extrait d'écriture d'un profil v21 (forme de 4 c) avec `data.schemaVersion = 21`) ; écrire « Play arrêté » avant les étapes 3 et 4 ; retirer l'étape 6. |

## 3. Tests Play à faire (place de test, store `_DEV`)

Sauvegarde :
1. **R-01** : poser un profil d'ancien schéma dans `MET_PlayerData_DEV`, puis Play. Attendus :
   - ligne `[PlayerData] Profil … migré … écrite le <date> … copie brute d'avant migration : clé "premigration_<id>"` ;
   - `MET_Debug "SaveHealth"` → `migrationBackups = 1` ;
   - `GetAsync("premigration_<id>")` rend `record.data.schemaVersion` = l'ancien.
   Rejouer : pas de 2e copie (`migrationBackups` reste à 0 dans la nouvelle session).
2. **Procédure §4 a), b) et c)**, Play arrêté, puis c) pendant un Play. Attendu dans ce dernier cas : « joueur en jeu : restauration annulée ».
3. **R-02** : place publiée, 2 serveurs (Team Test ou 2 comptes de test), `SaveFail` actif sur le serveur A.
   - Quitter A, attendre plus de 10 min, rejoindre B. Attendu sur B : `Verrou expiré … libération demandée avant la prise`, puis un chargement en 10 s au plus.
   - Couper `SaveFail` sur A pendant l'attente : B doit charger la progression faite sur A.
4. **R-03** : `SaveFail` sur A, quitter, attendre l'abandon (8 min), couper `SaveFail`. Attendu en 60 s au plus : `Instantané de départ … écrit (… arrière-plan)` et `departureRecovered = 1`. Puis rejoindre : la progression est là.
5. **R-03 à l'arrêt** : même départ abandonné, puis fermer le serveur. Mesurer le temps entre l'arrêt et la fin de `BindToClose` dans la sortie : moins de 30 s attendu.

Anti-triche :

6. **Gel réseau à skis** (Network Simulator, 2 s puis 4 s de coupure en descendant à pleine vitesse) : aucun « ramené » dans la sortie. Avec 6 s : 1 retour au plus, aucune expulsion.
7. **Latence de 1 500 ms** pendant 5 min de jeu normal (marche, skis, tremplin, télésiège, dameuse, motoneige) : `MET_Debug` → `speedKicked = 0` et `speedPulled = 0`.
8. **Téléportations du jeu** : guide « Y aller », voyage au sommet, sentier d'après le chalet, dégagement par une construction, une plaque, le village, le garage de la dameuse, la réapparition après une mort. Attendu : `speedJump = 0`.
9. **Cinématique d'arrivée et 1er lancement** (profil remis à zéro) : `speedJump = 0`, `speedPulled = 0`.
10. **Mort pendant un trajet** :
    - en télésiège (Reset du personnage), en dameuse, en motoneige (conducteur puis passager) ;
    - après la réapparition, `IsRideExempt` doit valoir false dans les 5 s (`MET_Debug`, ou vitesse anormale ramenée) ;
    - quitter pendant chaque trajet : aucune erreur dans la sortie.
11. **Contrôle tricheur (TC-SEC-R-01)** : en Studio, `WalkSpeed = 60` posé par la barre de commande côté client. Attendu : ramené en 2,5 s, expulsion au 5e retour avec le message français. Refaire assis sur un transat : toujours ramené.
12. **SEC-A (constat, avant correctif)** : embarquer au télésiège, puis changer `WalkSpeed` côté client et partir à 100 studs/s. Aujourd'hui, rien n'est ramené pendant la montée : noter la durée de la fenêtre.

## 4. Fichiers modifiés par la QA

- `src/shared/Config/Movement.luau` : `PullSettleSeconds` passe de 1 à 3 (SEC-B).
- `tests/unit/SpeedGuard.spec.luau` : test « client lent ».
- Ce rapport.

Vérifications faites : `stylua` sur les 2 fichiers ; `rojo build default.project.json` et `rojo build test.project.json` OK ; simulation Python du même test. Spec non lancée, non joué.
