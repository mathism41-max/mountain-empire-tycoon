# Revue de sécurité — Jalon 4 (piste, téléski, ouverture de la station)

Auteur : qa-engineer · Date : 2026-12-06 · Branche `prototype-d3`, commit `d491caa` (arbre de travail propre au moment de la revue).
Méthode : relecture statique avec la checklist `roblox-security-review`, recoupée avec les faits **vérifiés en jeu par le Studio Director** (`docs/reports/point-jalon4-2026-12-06.md` : 106/106 tests ; refus `Cap`, `NotDownhill`, `TooShort`, `NotLinked` sans débit ; prix 71,60 € et 100 € ; remboursement ; pas de seconde prime `OpenStation` ; reconstruction après relance). Ces vérifications ne sont pas refaites ici.

**Statut des constats : relecture du code. Le QA n'a rien exécuté dans Studio.** Seule vérification exécutée : `py -I tests/integration/check_field_ownership.py` (sortie plus bas).

## Périmètre relu
`Types/Network.luau` (4 nouvelles Remotes), `Net.luau`, `Utilities/Guard.luau` (`NumberList`), `Services/SlopeService.luau`, `Services/LiftService.luau`, `Utilities/SlopeRules.luau`, `Utilities/LiftRules.luau`, `Utilities/StationLedger.luau`, `Utilities/ConfigChecks.luau`, `Services/StationService.luau` (`Refresh`), `Utilities/StationRules.luau`, `Utilities/EconomyRules.luau` (`MaxPaid`, `ClampPaid`, `RefundFor`), `Utilities/ConstructionRules.luau` (`WithinReach`, `ShouldQuarantine`), diff de `ConstructionService.luau` depuis `2d6c511`, `ValleyService.luau` (`GetCharacterLocal`, chemin `ProfileLoaded` → `ValleyOccupied`), `Utilities/StationCodec.luau` (pistes, téléskis), `Utilities/BuildGeometry.luau` (`SamplePath`), `Utilities/Lifecycle.luau` et `Utilities/Signal.luau` (ordre des écouteurs), `Config/Limits`, `Config/World`, `Config/Economy` (blocs Slope, Lift, objectifs). Titres des tests de `tests/unit/Track.spec.luau`.

## Synthèse
| Gravité | Nombre | Constats |
|---|---|---|
| Critique | 0 | — |
| Haute | 0 | — |
| Moyenne | 0 | — |
| Basse | 3 | E4-01 (prime `OpenStation` et ouverture évaluées avant la revalidation : **risque signalé par le développeur, confirmé**), E4-02 (pistes et téléskis en quarantaine comptent pour l'ouverture), E4-03 (borne `ClampPaid` = prix actuel de la Config) |
| Remarques | 5 | sans gravité |

Aucun chemin trouvé par lequel un **client** fixe un prix, une longueur ou une couleur, se fait rembourser plus que payé, démolit deux fois, pose une seconde piste ou un second téléski, construit hors de son couloir ou dans la vallée d'un autre, ou touche deux fois une prime. Les 4 Remotes ne transportent que des intentions, validées deux fois (Net + `SlopeRules.Check` / `LiftRules.Check` / `Guard.Integer`), et chaque décision est prise dans un pas synchrone. Les 3 constats bas demandent tous une **sauvegarde corrompue ou une erreur de carte** : aucun n'est accessible depuis un client.

## Points relus : verdict

| Point | Verdict (code) | Où |
|---|---|---|
| Catalogue des Remotes | **Conforme** : 4 Remotes `ToServer`, `RemoteEvent`, débit déclaré (3 / 0,5 par s pour les poses, 2 / 0,5 pour les démolitions) ; Net refuse tout nom absent ; aucune autre Remote créée dans `src/` (seule autre création : la `BindableFunction` Studio de `DebugService.luau:612`, gardée par `IsStudio` l. 605) | `Network.luau:73-100`, `Net.luau:100-146` |
| Charge `SlopePlace` | **Conforme** : `Guard.NumberList` exige une table aux clés exactement `1..n` (aucune clé chaîne, aucun trou), 6 à 20 nombres finis dans ±4096, parcours arrêté dès que 20 est dépassé ; parité vérifiée ; puis `SlopeRules.ParsePoints` refait type, parité, bornes et arrondit au demi-stud, `wellFormed` refuse les tronçons < 8 studs | `Guard.luau:41-62`, `SlopeService.luau:358-361`, `SlopeRules.luau:89-128` |
| Charge `LiftPlace` | **Conforme** : 4 nombres finis dans ±4096 (Net), revérifiés dans `LiftRules.Check` et `Evaluate` ; gares confondues ou à moins de 8 studs → `Invalid` | `LiftService.luau:361-367`, `LiftRules.luau:75-93, 158-180` |
| `SlopeRemove` / `LiftRemove` | **Conforme** : entier 1..`MaxId` (Net puis service) ; recherche dans SA station seulement (`profile.Data.station`) ; `ownValley` exige la vallée occupée **et** la reconstruction faite (`built[player]`), donc aucune pose ni démolition avant la revalidation | `SlopeService.luau:195-217`, `LiftService.luau:201-223`, `SlopeService.luau:92-99` |
| Prix, longueur, couleur, pylônes | **Conforme** : tout recalculé serveur (rayon vertical sur `Workspace.Terrain` seul, les modèles ne faussent pas la mesure) ; prix piste = `EconomyRules.SlopeCost` (Config), téléski = `Economy.Lift.Cost` ; aucun montant ni métrique lu du client | `SlopeRules.luau:137-190`, `LiftRules.luau:81-126`, `ValleyService.luau` (raycastParams `Include Terrain`) |
| Plafond 1 piste / 1 téléski | **Conforme** : `Cap` sur `#station.slopes` / `#station.lifts` avant mesure ; et l'objet est inscrit avant le débit (E3-02), donc un appel réentrant voit le plafond atteint | `SlopeRules.luau:205`, `LiftRules.luau:94`, `StationLedger.luau:19-43` |
| Zone et vallée d'un autre | **Conforme** : tous les échantillons (pas de 8 studs) du tracé ou de la ligne dans les zones `Slope` / `Lift` de SA vallée, terrain sous chaque échantillon ; repère local de la vallée du joueur | `SlopeRules.luau:131-134, 208-214`, `LiftRules.luau:97-105` |
| Double démolition, remboursement > payé | **Conforme** : retrait avant crédit (E3-01) ; remboursement = 100 % du payé borné par `ClampPaid` ; un second `Remove` reçoit `Invalid` | `StationLedger.luau:49-65`, `EconomyRules.luau:115-131` |
| Prime payée deux fois | **Conforme en jeu normal** : `TraceSlope` à la pose et à la reconstruction si non réussi ; `OpenStation` dans `Refresh`, idempotent (`EconomyRules.CompleteObjective` marque avant de payer). Réserve : E4-01 (ordre au chargement) | `SlopeService.luau:190, 345-347`, `StationService.luau:53-67` |
| NaN, infini, valeurs énormes | **Conforme** : `isFinite` (NaN, ±inf) dans `Guard` et dans chaque `isFiniteIn` des règles ; `nextId > MaxId` → `Cap` | `Guard.luau:7-22`, `StationLedger.luau:25-28` |
| Spam | **Conforme** : seau par joueur et par Remote, consommé avant la validation ; coût d'un appel hostile borné (voir Remarques, performance) | `Net.luau:85-96` |
| Sauvegarde | **Conforme** : `StationCodec` refait types, bornes, identifiants uniques et plafonds du format au décodage et au codage ; `nextId` jamais inférieur au plus grand identifiant + 1 | `StationCodec.luau:74-114, 158-191, 222-251` |
| Fuite d'instances | **Aucune trouvée** : modèle détruit à la démolition ; dossier `Station` de la vallée vidé au départ ; état `built` oublié à la libération et au départ ; Parts ancrées, `CanTouch = false` | `SlopeService.luau:226-231, 395-397`, `LiftService.luau:232-237, 400-402`, `ValleyService.luau:285`, `TrackModels.luau:40-48` |

## Vérification des corrections du jalon 3

| Constat | Verdict | Preuve |
|---|---|---|
| E3-01 (crédit avant retrait) | **Clos** : `StationLedger.RemoveThenRefund` retire, puis crédite, puis réinsère à la même place si le crédit est refusé ; utilisé par Construction, Slope et Lift. À la reconstruction, la liste est remplacée avant tout crédit | `StationLedger.luau:49-65` ; `ConstructionService.luau:238`, `SlopeService.luau:218-225`, `LiftService.luau:224-231` ; `SlopeService.luau:317`, `LiftService.luau:323` ; tests `Track.spec.luau:390, 414` ; 106/106 en jeu (Studio Director) |
| E3-02 (débit avant inscription) | **Clos** : `StationLedger.InsertThenPay` réserve l'identifiant et inscrit l'objet avant `TryDebit`, retire et rend l'identifiant si refus ; le modèle n'est créé que si l'objet est encore inscrit | `StationLedger.luau:19-43` ; `SlopeService.luau:176-187`, `LiftService.luau:182-194` ; test `Track.spec.luau:367` |
| E3-03 (revalidation destructive) | **Partiellement clos.** Fait : quarantaine (`ShouldQuarantine` : carte en erreur, aucune zone, terrain manquant, retrait de plus de la moitié et d'au moins 2 objets) dans les 3 services, rien n'est retiré, remboursé ni écrit. **Restent ouverts** : (a) les objets en quarantaine comptent pour l'ouverture (nouveau constat **E4-02**) ; (b) `Place` / `Remove` ne sont pas refusés pendant une quarantaine : le joueur ne peut plus poser de piste (`Cap` sur un objet invisible) mais peut démolir un objet sans modèle s'il devine son identifiant, ce qui réécrit la sauvegarde ; (c) aucun contrôle minimal de taille et de position de la zone dans `readValley` (proposé au jalon 3) | `ConstructionRules.luau:186-200` ; `SlopeService.luau:309-341`, `LiftService.luau:315-347` ; `ValleyService.luau:124-161` |
| E3-04 (`paid` non borné) | **Clos pour le vecteur décrit** : `ClampPaid` au chargement (anomalie `paidClamped`, sauvegarde réécrite) et `RefundFor` borné au remboursement. Une piste est bornée au prix de la plus longue (80 €). Reste connu et accepté : un enregistrement **injecté** dans une sauvegarde est remboursé jusqu'à cette borne (on ne peut pas prouver qu'il a été payé). Effet de bord : **E4-03** | `EconomyRules.luau:87-131` ; `SlopeService.luau:276-285`, `LiftService.luau:283-291` ; `Economy.spec` (Studio Director) |
| E3-05 (pourcentages non vérifiés) | **Clos** : `ConfigChecks.RefundPercents` (0..100, NaN refusé, offert ≤ démolition) appelé au chargement de `Config/Economy` avec `error` explicite | `ConfigChecks.luau:15-26`, `Config/Economy.luau:334-338` ; `Economy.spec` |
| E3-06 (distance non vérifiée) | **Clos pour la pose**, décision réversible déjà consignée par le Studio Director (300 studs, pose seulement, `TechnicalArchitecture.md:57`). Remarque : ce contrôle n'est **pas une barrière de sécurité** : la position vient du personnage, dont la physique appartient au client ; un tricheur qui téléporte son personnage le contourne, sans autre gain que construire de loin dans SA vallée. `Remove` n'a pas de contrôle de portée (voulu) | `ConstructionRules.luau:166-171`, `ValleyService.luau:373-382`, `SlopeRules.luau:237`, `LiftRules.luau:148` ; test `Track.spec.luau:436` |
| E2-05 (vérification statique) | **Clos** : vérification automatique dans `tests/integration/`, liste blanche étendue au jalon 4 (validée par le Studio Director). Exécutée ci-dessous : OK | sortie ci-dessous |

Vérification exécutée par le QA (Git Bash, racine du dépôt, commit `d491caa`) :
```
$ py -I tests/integration/check_field_ownership.py
[E2-05] auto-test : 15 ecritures detectees, 10 non-ecritures ignorees
[E2-05] 44 fichier(s) analyse(s) dans src/
  autorise [money] src/server/Services/EconomyService.luau : 6 ligne(s)
  autorise [money] src/shared/Types/PlayerData.luau : 5 ligne(s)
  autorise [station] src/client/Controllers/BuildController.luau : 2 ligne(s)
  autorise [station] src/server/Services/ConstructionService.luau : 2 ligne(s)
  autorise [station] src/server/Services/LiftService.luau : 2 ligne(s)
  autorise [station] src/server/Services/SlopeService.luau : 2 ligne(s)
  autorise [station] src/shared/Types/PlayerData.luau : 1 ligne(s)
  autorise [station] src/shared/Utilities/StationCodec.luau : 4 ligne(s)
  autorise [station] src/shared/Utilities/StationLedger.luau : 2 ligne(s)
[E2-05] OK : aucune ecriture d'argent, de station ou de profil hors des fichiers autorises
exit=0
```

---

## Constats

### E4-01 — risque signalé par le développeur : **confirmé, gravité basse**
`[GRAVITÉ: basse (sauvegarde corrompue seulement ; 10 € une fois par sauvegarde)] src/server/Services/StationService.luau:84-89, 94 et 53-67 ; src/server/Services/LiftService.luau:351 ; src/shared/Utilities/Lifecycle.luau:19-21, 53-62 ; src/server/Services/ValleyService.luau:250-271, 435 — l'ouverture et la prime OpenStation sont évaluées sur la station brute AVANT la revalidation`

- **Problème.** `ProfileLoaded` a deux écouteurs utiles ici : `StationService.onProfileLoaded` (appelle `Refresh`) et `ValleyService.onProfileLoaded` (émet `ValleyOccupied`, qui lance les reconstructions). Les `Start` sont lancés par ordre alphabétique et aucun ne cède avant de se connecter ; `Signal.Fire` exécute les écouteurs dans l'ordre de connexion. Donc **`StationService` passe avant `ValleyService`** : `Refresh` lit `profile.Data.station` tel que décodé, sans revalidation des zones, du terrain, de la descente ni de la longueur, et appelle `ObjectiveService.Complete(player, "OpenStation")` si une piste est reliée à un téléski. Deuxième fenêtre : sur `ValleyOccupied`, `LiftService` (L) est connecté avant `SlopeService` (S) ; le `Refresh` de fin de `LiftService.rebuild` (l. 351) lit des pistes pas encore revalidées. Seul le `Refresh` de `SlopeService.rebuild` (l. 348) voit l'état final. `TechnicalArchitecture.md:65` annonce l'ordre inverse (« Construction, Slope, Lift → StationService.Refresh »).
- **Scénario.** Sauvegarde `_DEV` (ou de production) corrompue ou éditée : une piste et un téléski décodables (`StationCodec` ne vérifie que la forme), reliés (extrémités à ≤ 30 studs des gares), mais hors couloir, à plat ou trop courts, et `OpenStation` absent de `objectivesCompleted`. Au chargement : prime +10 € versée et marquée, `OpenChanged(true)` émis, puis les reconstructions retirent et remboursent les deux objets (jusqu'à 80 € + 100 €, borne E3-04), puis `OpenChanged(false)`. La prime ne sera plus jamais versée pour cette sauvegarde.
- **Impact réel.** Faible : aucun vecteur client (le DataStore n'est écrit que par le serveur), montant de 10 € une seule fois, inférieur aux remboursements que la même corruption donne déjà (reste accepté de E3-04). Cas légitime vérifié : un joueur qui a posé piste et téléski en jeu a déjà `OpenStation`, donc rien ne change. **À corriger avant le jalon 5** pour une autre raison : `StationService.IsOpen` est la source de VisitorService ; un écouteur de `OpenChanged` verra une ouverture fausse puis une fermeture dans le même pas de chargement.
- **Correctif proposé** (lead-luau-developer). Ne pas dépendre de l'ordre alphabétique : une barrière « station revalidée » dans StationService.
  ```luau
  -- StationService
  local rebuilt: { [Player]: { Slope: boolean?, Lift: boolean? } } = {}
  function StationService.MarkRebuilt(player: Player, part: "Slope" | "Lift")
      local entry = rebuilt[player] or {}
      entry[part] = true
      rebuilt[player] = entry
      StationService.Refresh(player)
  end
  -- dans Refresh : natural = ready and StationRules.IsOpen(...), ready = entry.Slope and entry.Lift
  -- onProfileLoaded : pose seulement l'attribut (fermée, ou forcée en Studio), sans Complete
  -- PlayerRemoving / ValleyReleased : rebuilt[player] = nil
  ```
  `SlopeService.rebuild` et `LiftService.rebuild` appellent `MarkRebuilt` à la place de `Refresh` (StationService n'a pas besoin de les `require` : pas de cycle). Corriger `TechnicalArchitecture.md:65`. Test proposé : fonction pure (ex. `StationRules.NaturalOpen(ready, station)`) dans `Track.spec`, plus le cas manuel ci-dessous.

### E4-02
`[GRAVITÉ: basse (latente : devient gênant avec VisitorService)] src/server/Services/SlopeService.luau:316-322, 348 ; src/server/Services/LiftService.luau:322-328, 351 ; src/shared/Utilities/StationRules.luau:39-48 — une piste ou un téléski en quarantaine reste dans la station et compte pour l'ouverture, sans modèle`

- **Problème.** En quarantaine, `station.slopes` / `station.lifts` gardent les objets invalides (voulu : ne rien perdre), mais seuls les objets valides reçoivent un modèle. `StationRules.IsOpen` lit la liste complète.
- **Scénario.** Mise à jour de la carte qui supprime la zone `Slope` d'une vallée (quarantaine `noZones`) ou un trou de terrain sous la piste (`noGround`) : la station du joueur est déclarée ouverte, sans piste ni téléski visibles. Au jalon 5, des visiteurs arriveraient et paieraient pour une piste absente ; le joueur ne peut pas retracer (`Cap` sur l'objet invisible) et ne voit rien à démolir. Pas d'argent créé à ce jour.
- **Correctif proposé** (lead-luau-developer). Calculer l'ouverture sur les objets **reconstruits** seulement : par exemple `MarkRebuilt(player, part, validIds)` (E4-01) et `Refresh` filtre les pistes et téléskis sur ces identifiants. Compléter E3-03 (b) : pendant une quarantaine, refuser `Place` et `Remove` du genre concerné avec un refus explicite, et l'afficher au joueur (« station en maintenance »), plutôt qu'un `Cap` incompréhensible.

### E4-03
`[GRAVITÉ: basse (erreur ou changement de configuration)] src/shared/Utilities/EconomyRules.luau:87-95, 115-122 ; src/server/Services/SlopeService.luau:277-285 ; src/server/Services/LiftService.luau:283-291 ; ConstructionService.luau:274-289 — la borne de paid suit le prix ACTUEL de la Config : une baisse de prix réduit en silence les remboursements dus`

- **Problème.** `MaxPaid` est calculé avec les prix de la Config du moment. Au chargement, `ClampPaid` réécrit `paid` et marque la sauvegarde à réécrire.
- **Scénario.** game-economy-designer baisse le téléski de 100 € à 80 € (ou `Slope.MaxLength` / `CostPerMeter`, ou un prix de bâtiment). Chaque joueur qui a payé 100 € voit son `paid` ramené à 80 € à sa connexion suivante : 20 € perdus à la démolition, sans message, avec seulement une anomalie `paidClamped`. Pas de gain de triche ; perte injuste et définitive (sauvegarde réécrite).
- **Correctif proposé** (lead-luau-developer, valeur par game-economy-designer). Borner par un plafond qui ne baisse jamais : par genre, `max(prix actuel, plus haut prix jamais publié)`, gardé dans une table de la Config que seul un ajout peut faire monter, vérifiée par un test ; ou borner seulement les valeurs aberrantes (ex. `paid > 2 × MaxPaid`). Règle à écrire dans le GDD §5 : « une baisse de prix ne change pas le remboursement des objets déjà posés ».

### Remarques (sans gravité)
- **Performance d'un tracé hostile.** `SlopeRules.InZone` construit tous les échantillons avant de tester la zone : 10 points aux coins de ±4096 donnent environ 13 000 `Vector2` pour un refus `OutOfZone`. `Measure` (un rayon par échantillon) n'a lieu qu'après le contrôle de zone, et `TooLong` n'est testé qu'après la mesure : un zigzag de 10 points dans le couloir coûte quelques centaines de rayons. Avec un débit de 0,5 par seconde, c'est négligeable. Amélioration simple : refuser `TooLong` dès que la longueur **à plat** dépasse `MaxLength` (la longueur 3D est toujours plus grande), avant échantillonnage. `SlopeRules.luau:131-134, 208-221`.
- **Pose puis démolition réentrante.** Si un futur écouteur de `BalanceChanged` démolit la piste pendant le débit, `Place` renvoie quand même `ok = true` et valide `TraceSlope`. Sans risque (la prime est gardée après une démolition, comme en jeu normal), mais l'`ActionResult` annonce une piste qui n'existe plus. `SlopeService.luau:182-192`.
- **Couloirs et emprises.** La piste (ruban de 16 studs) et les gares ne sont contrôlées que sur leur axe ; rien n'empêche une gare de chevaucher un bâtiment si les zones `Lift` et `Building` se touchent. Visuel seulement (Parts ancrées), à garder pour la revue de la carte.
- **Résultat d'un refus.** Un refus renvoie la longueur et la couleur mesurées : le client apprend le relief, qu'il voit déjà. Sans risque.
- **`totalSpent`** gonfle à chaque cycle tracer / démolir (déjà noté au jalon 3) : toujours sans usage dans les objectifs.

## Cas à exécuter dans Studio (store `MET_PlayerData_DEV`, place de test privée, jamais la production)
À faire par le Studio Director avec l'accord du propriétaire (écriture dans le store `_DEV`), **après** le correctif E4-01 :
1. **TC-STATION-01 (E4-01).** Profil `_DEV` sans `OpenStation` ; injecter une piste et un téléski reliés mais hors couloir (ex. décaler les points de 1000 studs). Relancer. Attendu : aucun `[Objective] ... OpenStation`, attribut `StationOpen` jamais vrai, 2 anomalies `rebuildRemoved`, solde augmenté des seuls remboursements. Avant correctif, le même cas doit montrer la prime +10 € (preuve du constat).
2. **TC-STATION-02 (E4-02).** Copie de la place de test sans zone `Slope` dans la vallée 1, profil avec piste et téléski valides. Attendu après correctif : `rebuildQuarantine`, station fermée, `SlopePlace` refusé avec un message clair, rien d'écrit.
3. **TC-TRACK-SPAM.** `MET_Debug` : 20 `SlopePlace` hostiles en rafale (10 points à ±4096) → 3 traités puis rejets `rate`, aucun pic visible dans le MicroProfiler.

## Actions proposées (par ordre)
1. E4-01 + E4-02 (lead-luau-developer) : barrière `MarkRebuilt` et ouverture calculée sur les objets reconstruits, **avant que VisitorService lise `IsOpen` ou écoute `OpenChanged`** ; corriger `TechnicalArchitecture.md:65`.
2. E3-03 (b, c) (lead-luau-developer) : refus explicite de `Place`/`Remove` pendant une quarantaine ; contrôle minimal des zones dans `readValley`.
3. E4-03 (game-economy-designer pour la règle, lead-luau-developer pour le code) : borne de `paid` qui ne baisse pas avec la Config.
4. Remarque performance (lead-luau-developer, 5 minutes) : refus `TooLong` à plat avant échantillonnage.
