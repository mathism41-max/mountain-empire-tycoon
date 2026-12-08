# Relecture sécurité et sauvegarde — lot U0-B (2026-12-09)

Auteur : qa-engineer. Règle : DEC-071 point 5 (relecture obligatoire des systèmes sensibles).
Objet : fusion `f2c86c4` (commits `ef6e833` nuit de l'histoire, `27297f0` P3/P8, `d562492` + `772d840` lissage, `169bd90` attentes sauvegardées, `9702537` P5/P6/P10, `7cb3e41` suites U0-A), branche `prototype-d3`. Copie de travail non commitée (commande admin « Mission ») relue sans modification.

## Verdict

**Non bloquant.** Aucun gain d'argent, aucune trouvaille en double, aucune nouvelle Remote, aucun attribut lu par le serveur. Un point moyen latent (rattrapage silencieux d'une mission à attente au chargement si une durée de la Config baisse) et des points mineurs. **Statut du lot : `généré`.** Aucun test Luau ni Play exécuté.

## Preuves réellement obtenues

| Vérification | Résultat |
|---|---|
| Lecture des 7 commits (`git show`), de `StoryService`, `StoryRules`, `SlopeService`, `GroomerController`, `VisitorRules` à `HEAD`, et du `git diff` de la copie de travail | relecture statique, ce rapport |
| `git show HEAD:<f> \| stylua --check -` sur 10 fichiers (StoryRules, StoryFacts, StoryService, SlopeService, GroomerService, GroomerRules, GroomerController, MovementService, VisitorRules, U0BFixes.spec) | OK pour les 10 |
| `rojo build default.project.json` et `test.project.json` sur un export propre de `HEAD` (`git archive`, sans la copie de travail) | `Built project to u0b.rbxlx` / `u0b-test.rbxlx` |
| Cycles de `require` entre services serveur (script node, copie de travail comprise : `AdminService` -> `StoryService` -> `DayCycleService`) | `no cycle` |
| `git diff --stat 2f8f058 f2c86c4 -- src/shared/Types/Network.luau src/shared/Net.luau` | vide : aucune Remote ajoutée ni modifiée |
| Taille JSON du pire cas de `w` (11 missions à attente, chacune au plafond), calculée avec node | 136 octets, `,"w":{…}` = **141 octets** |
| Tests `U0BFixes`, `U0Story`, `U0Guichet`, `U0Speed` | **non exécutés** (`lune` et `luau` absents ; runner Studio non lancé) |
| Play Studio | **non exécuté** |

## 1. Sauvegarde `story.waits` (`story.w`)

Conforme, sauf U0B-01 et U0B-02.
- **Anciens profils** : `Sanitize` part de `Empty()` (`waits = {}`) ; `w` absent -> 0 correction (`StoryRules.luau` 519-530, spec `U0BFixes` 377-379). Tous les profils passent par `Empty()` ou `Sanitize` (`PlayerData.luau` 637, 854), donc `TickWaits` ne voit jamais `waits = nil`.
- **Absent quand vide** : `Encode` n'écrit `w` que si la table est non vide (`StoryRules.luau` 544-547).
- **Taille (DEC-065)** : seules les missions à attente connues et non réussies sont relues, soit 11 entrées au plus. Pire cas : 141 octets. Avec `g` (~30 octets), le pire cas passe d'environ 19 926 à environ 20 100 octets, pour un budget de 24 576. Ce pire cas n'est pas dans `SaveV8.spec` (voir U0B-05).
- **Pas de `MarkDirty`** : l'autosauvegarde tourne toutes les 120 s sans condition (`PlayerDataService.luau` 111, 982). Après un plantage du serveur, on perd au plus 120 s d'attente. C'est acceptable.
- **Pas de trouvaille en double** : `complete()` refuse une mission déjà dans `done` (`StoryService.luau` 153). `waits` ne touche ni `done` ni `finds`.
- **Pas de décompte avant `ready`** : `TickWaits` n'est appelé que si `session.ready` (`StoryService.luau` 339-343).
- **Client** : aucune Remote ne touche `story`. Le décompte vient du battement serveur (1 par seconde, `STEP_SECONDS`) et de l'état calculé par le serveur.
- **Missions de nuit** : 7.1 et 7.3 restent « passagères » (`TRANSIENT_FACTS`, `StoryRules.luau` 176). Elles ne sont jamais rattrapées en silence.

## 2. Missions

- **P1** : `StoryService.luau` 128 passe `now + DayCycleService.GetOffset()`. Seul `Night` lit l'horloge du cycle ; `Party` et `CabinToday` restent sur l'heure réelle (`StoryFacts`). Le décalage ne change que par le bouton admin (UserId vérifié) ou par `DayCycleSkip` (Studio). Le client n'a aucune prise. Rappel P4 / DEC-072 : sur un serveur publié, la nuit admin vaut pour tous les joueurs présents et fait maintenant aussi avancer leur histoire (6.S, 7.1 à 7.3, 5.S).
- **7.3** : `waitSeconds = NightSceneSeconds` (30 s, `Config/Story.luau` 433). Comme le décompte part de l'ouverture (pas du début de la nuit), une reconnexion après 30 s d'attente valide la 7.3 dès le retour, de nuit et avec une Fête. La réussite a bien lieu en jeu, avec sa trouvaille. C'est le comportement voulu.
- **U0A-06** : `SyncGains` reçoit la valeur brute (`StoryService.luau` 246). Si la valeur est invalide, la fonction s'arrête avant de poser ou d'abaisser le point de départ (`StoryRules.luau` 312-314). C'est conforme et testé (`U0Story`).
- **Commande admin « Mission » (non commitée)** : `CompleteOpenForAdmin` passe par `complete()`, avec une seule trouvaille. Elle saute l'attente, et donc les 30 s de la 7.3. Elle ne vérifie pas `session.ready`, mais `states` est vide avant la 1re évaluation, donc sans effet. Le conflit L1 signalé en U0-A est réglé : le contexte Admin (priorité 3500, `sink = true`, `InputActions.luau` 555-557) bloque `SpeedToggle` quand le panneau est ouvert. Restent : profil de production du créateur (DEC-072), libellé absent du panneau (`AdminController.luau` 31), et le point U0B-02.

## 3. Argent

- **`ghostLeaves` sans guichet** (`VisitorRules.luau` 1179-1182) : il ne fait que `report.lost += 1` puis une sortie à pied (`LeaveLost`). Il n'appelle ni `depart` ni la facturation (`goLift`, `PRICES`). `report.lost` n'est lu nulle part ailleurs (`git grep`). Le marcheur est retiré après sa sortie, donc le plafond simulé est respecté.
- **Recettes inchangées** : la branche ajoutée suit `elseif counter`. Elle ne peut pas être atteinte tant que `VisitorService.counterEnv` renvoie une table (voir le rapport U0-A).

## 4. Réseau

- **Aucune Remote nouvelle** : `Network.luau` et `Net.luau` sont inchangés. Le seul `FireServer` ajouté côté client sur la plage vient du lot U1-UI (`CinematicSeen`, déjà au catalogue).
- **Attributs** `SlopesGroomed`, `SlopesTotal`, `GroomerNextSlope`, `GroomerNextColor`, `GroomerSlope`, `GroomerColor` : seul le serveur les écrit (`SlopeService.luau` 226-233, `GroomerService.luau` 310-311 et 420-421). Le serveur ne les lit jamais (`git grep`). Un attribut modifié par un client n'est pas répliqué. Ils ne donnent donc aucune autorité.
- **Lissage** (`GroomerController.luau` 247-500) : tout est local. Le tag `MET_Groomer` et le mode `Atomic` sont posés par le serveur. Le client ne fait que cloner, cacher et rendre visible, et n'envoie rien.
- **Performance** : `publishGroomInfo` coûte O(pistes) à chaque `publishSnow` (usure, damage), ce qui est négligeable. Le rendu fait 2 liaisons par image, plus une boucle sur les dameuses en route, plus une écriture de `LocalTransparencyModifier` sur les pièces de chaque conducteur. C'est négligeable.

## Problèmes, par gravité

### Moyen

**U0B-01 — Mission à attente rattrapée en silence au chargement (sans trouvaille), si le compte sauvegardé atteint déjà l'attente.**
- Chaîne : `onProfileLoaded` -> `evaluate` (pas prêt), qui remplit `session.opened` (`StoryService.luau` 249-257, sans condition sur `ready`). Puis `onValleyOccupied` -> 2e `evaluate` (pas prêt), qui appelle `CatchUp(input)` **avec ce `opened` rempli** (`StoryService.luau` 215-218, 296). `ConditionsMet` voit alors `since ~= nil` et `WaitedSeconds = max(~0, w sauvegardé)` (`StoryRules.luau` 212-218, 233-239). Si `w >= waitSeconds`, la mission est cochée dans `done` **sans trouvaille, sans `MissionCompleted` ni dialogue**.
- Déclencheurs : (a) une durée **baissée** dans `Config/Story` Tuning (valeurs marquées PROVISOIRES, `Story.luau` 82-89). `Sanitize` ramène alors `w` au nouveau plafond (`StoryRules.luau` 525-527) : tout joueur qui avait attendu au moins la nouvelle durée perd sa trouvaille. (b) Très rare : 5.2 (`SummitFound` + attente) quand le sommet est trouvé dans la dernière seconde avant le départ. Avant U0-B, ce n'était pas possible (`live` ≈ 0 au chargement). Le même chemin existe pour `g` (U0-A) si `ClientsRound` baisse.
- La spec ne le voit pas : `U0BFixes.spec.luau` 334 teste `CatchUp` avec `opened = {}`, ce que le service ne fait pas au 2e passage.
- Correctif proposé (lead-luau-developer) : rattraper sans ouverture. Par exemple `StoryRules.CatchUp(inputOf(profile, nil))` à `StoryService.luau` 216, ou bien `CatchUp` qui ignore les missions `waitSeconds` / `gainSkiers`. Ajouter une spec : `w` au plafond, `opened` rempli, `CatchUp` ne coche rien.
- Non bloquant pour le jalon : avec la Config actuelle, ce cas ne peut pas arriver pour les missions à attente seule.

### Mineur

**U0B-02 — Entrée `w` d'une mission qui vient d'être réussie gardée jusqu'à 1 s : fausse correction au chargement suivant.** `tickPlayer` appelle `TickWaits` **avant** `evaluate` (`StoryService.luau` 341-342). L'entrée d'une mission réussie dans ce passage n'est donc retirée qu'au battement suivant (`StoryRules.luau` 249-255), alors que `SyncGains` nettoie `g` dans le même passage (`StoryService.luau` 246). Si on sauvegarde dans cette seconde (le joueur quitte juste après la scène, `BindToClose`), `Sanitize` écarte l'entrée et journalise une correction « story » (`StoryRules.luau` 528, `PlayerData.luau` 854-860). Il n'y a ni perte ni doublon, mais le compteur d'anomalies est faussé. Correctif : appeler aussi `TickWaits(..., 0)` après les réussites dans `evaluate`, ou faire sauter les missions de `done` par `Encode`.

**U0B-03 — Le seau local de P5 ne voit qu'une seule entrée.** `GuidedBuildController` limite ses propres démolitions, mais `BuildController.luau` 1922 (mode Construire classique) envoie aussi `SlopeRemove` sans passer par ce seau. Si on mélange les deux en moins de 4 s, une demande peut encore se perdre sans message. C'est seulement de l'ergonomie.

**U0B-04 — Avancement de la 7.2 publié mais pas encore affiché.** Aucun module client ne lit `SlopesGroomed` / `SlopesTotal` / `GroomerNext*` / `GroomerSlope` (`git grep`). P3 n'est donc pas réglé pour le créateur tant que l'ui-ux n'a pas branché « Pistes damées n / N » et la couleur de la piste. De plus, `SlopesTotal` compte une piste sans modèle (P11) : on peut rester à n < N sans aucune sortie possible.

**U0B-05 — Pire cas global de sauvegarde incomplet.** `SaveV8.spec` ne contient ni `g` ni `w` (`U0BFixes` 389-411 les mesure à part, avec une borne de 20 × 11 octets). Il faut les ajouter au pire cas global (environ 170 octets).

**U0B-06 — Commande admin « Mission » (non commitée).** Voir §2. Elle écrit une vraie trouvaille dans le profil de production du créateur. Il faut la noter dans DEC-072 et ajouter « L1 Mission » au texte du panneau.

### Cosmétique et information
- `GroomerController.luau` 347-351 : `driverParts` grossit avec `DescendantAdded` (outils, accessoires) sans rien retirer. La liste est vidée en fin de passage, donc l'effet est négligeable.
- Toujours ouverts, hors U0-B : P7 (7.2 réussie en démolissant des pistes), P9 (indice de jour qui recule), P11, U0A-01, U0A-04, U0A-05, U0A-07.

## Specs : couverture des cas limites

Bien couverts : P1 pour tous les décalages, Fête sur l'heure réelle, `PickSlope` (égalités, NaN, rotation), `GroomedSlopes` == `MinSnow`, `SmoothPose` (dt absurde, recalage), P8, seau P5 (500 tirages), P10 comparé à la conduite simulée, `TickWaits` (borne, verrouillée, NaN, retrait), `Sanitize`/`Encode` de `w` (formes invalides, mission réussie, inconnue, sans attente), aller-retour JSON du profil sans correction, U0A-02, U0A-06, retrait de `g` dans le même passage.
Manquent :
1. `CatchUp` avec `opened` rempli et `w` au plafond (U0B-01), même chose pour `g`.
2. Retrait de `w` dans le même passage que la réussite (U0B-02), sur le modèle du test `g` de `U0Story`.
3. Durée de Config baissée : la mission doit se réussir **en jeu** au retour (aujourd'hui, le test 366 ne vérifie que la valeur ramenée).
4. `GroomedSlopes` avec une piste sans modèle (P11), et attributs remis à 0 / "" pendant une quarantaine (test de service : à vérifier en Play).
5. `SaveV8` : pire cas global avec `g` et `w`.

## Cas Play du jalon (liste unique, dans l'ordre)

Fusion de `qa-correctifs-test-soir-2026-12-08.md` §4, `security-u0a-2026-12-09.md` et U0-B. Cas retirés car caducs : compteur « Neige » de l'onglet Station (remplacé par les attributs, cas 7), « attendre une vraie nuit » (P1 corrigé), saccades connues chez le 2e joueur (P2 étendu), « démolition perdue sans message » (P5), « 7.3 réussie tout de suite » (P8), « `expectedSeconds` faux » (P10). Les cas U0-A 01 à 06 et 10 à 12 sont regroupés.

**Préparation** : synchroniser Rojo avec la copie principale (elle contient la commande admin « Mission » non commitée : panneau admin ouvert, L1 valide une mission ; ne l'utiliser qu'au cas 22). Play Solo. Barre de commande Server : `local D = game.ServerScriptService.MET_Debug ; local P = game.Players:GetPlayers()[1]`. `D:Invoke("StoreName")` **doit** finir par `_DEV`, sinon arrêter. Nuit forcée = `D:Invoke("DayCycle")` puis `D:Invoke("DayCycleSkip", <secondsLeft + 1>)` si la phase est Day (à refaire après chaque relance, le décalage n'est pas sauvegardé).

| # | ID | Étapes | Attendu (preuve à joindre) |
|---|---|---|---|
| 1 | TC-UNIT | Place `test.project.json` : `require(game.ServerStorage.UnitTests.RunAll)()` | 0 échec, dont U0BFixes, U0Story, U0Guichet, U0Speed, SaveV8, Story, StoryChapters (sortie console) |
| 2 | TC-OLD-01 | Charger un profil `_DEV` sauvegardé avant `2f8f058` (sinon : bloqué) | Aucune ligne « champ(s) corrigé(s) » avec `story` ; `D:Invoke("GetProfile").data.story` sans `g` ni `w` |
| 3 | TC-NUIT-01 (P1) | De jour réel : nuit forcée, puis `D:Invoke("Story").facts` ; puis `DayCycleSkip 0` et de nouveau `Story` | `Night=1` en nuit forcée ; ensuite, la valeur suit l'heure réelle |
| 4 | TC-WAIT-01 | `D:Invoke("PadsUntil")`, puis `StoryComplete` en boucle sur `Story.Order` jusqu'à `Ch02M2` exclu ; attendre 60 s ; `GetProfile().data.story.w.Ch02M2` ; `D:Invoke("Save")`, arrêter, relancer, chronométrer | `w.Ch02M2` ≈ 60 ; au retour, log `[Story] Mission Ch02M2 réussie` environ 120 s après le chargement (pas 180), une seule trouvaille ; ensuite `w` sans `Ch02M2` ; aucune correction « story » à la relance suivante |
| 5 | TC-WAIT-02 (U0B-01, facultatif) | Refaire 4, mais quitter à environ 90 s. Rojo déconnecté, dans Studio seulement : `Shared.Config.Story`, `RumorSeconds` 180 -> 60. Relancer. Puis resynchroniser Rojo | Correct : réussite en jeu avec log et trouvaille. **Prévu par le code** : `Ch02M2` réussie sans log ni trouvaille (`D:Invoke("Story").finds` sans Ch02M2) = U0B-01 confirmé |
| 6 | TC-GAIN-01 (U0A-07/08) | `Ch06M2b` ouverte ; `D:Invoke("TimeScale", 10)` ; environ 40 skieurs ; Save, quitter, revenir ; continuer jusqu'à 100 ; quitter et revenir 2 fois | « +40 » gardé (`Story().opened`), `g` présent ; réussite en jeu, une seule trouvaille ; `g` absent ensuite ; aucune 2e trouvaille |
| 7 | TC-DAM-01 (rotation, P3) | `Reputation 70`, `Credit 5000000`, garage ; 3 pistes de longueurs différentes (2e : `CompleteObjective Welcome100Skiers` ; 3e : télésiège d'abord) ; histoire jusqu'à `Ch07M2` ouverte ; nuit forcée. Avant chaque sortie : `P:GetAttribute` de `GroomerNextSlope`, `GroomerNextColor`, `SlopesGroomed`, `SlopesTotal`. Puis `GroomerStart`, `GroomerHold 200` jusqu'au log `Completed` ; pendant la sortie, `GroomerSlope` / `GroomerColor` | 3 `slopeId` différents, chacun égal au `GroomerNextSlope` lu juste avant ; `SlopesGroomed` 1/3, 2/3, 3/3 ; `GroomerSlope` = la piste pendant la sortie, puis 0 / "" |
| 8 | TC-DAM-02 (7.2) | Juste après la 3e sortie, toujours en nuit forcée | `Ch07M2` réussie en 1 à 2 s (log), `Ch07M3` ouverte |
| 9 | TC-73-01 (P8 + attente) | Lancer une Fête (boost, ou Croix du menu admin) **avant** la fin de la 3e sortie du cas 7. À la réussite de la 7.2, attendre 15 s, Save, arrêter, relancer, nuit forcée | La 7.3 n'est pas réussie dans la même seconde que la 7.2 ; après la relance, elle est réussie environ 15 s après le chargement (pas 0, pas 30), avec sa trouvaille |
| 10 | TC-DAM-03 (mi-chemin, reconnexion) | Nouvelle sortie : `GroomerHold 10`, `GroomerExit` ; Save, relancer | Tronçons damés gardés ; `GroomerNextSlope` = la piste la moins damée ; la sortie suivante la prend |
| 11 | TC-DAM-04 (pistes modifiées) | Pendant une sortie, tracer une piste. Pendant une autre, démolir la piste en cours (par l'interface) | 1er cas : la sortie continue, `SlopesTotal` +1. 2e cas : fin `SlopeChanged`, avatar devant le garage, `GroomerSlope` 0 |
| 12 | TC-DAM-05 (P10) | Acheter les 3 pastilles « Dameuse », faire une sortie complète, puis `D:Invoke("Groomer")` | `speedBonus` 0,2 ; `lastRun.completedAfter` ≈ `expectedSeconds` à ± 3 s |
| 13 | TC-LISSE-01 (P2, conducteur) | Studio > Network : Incoming Replication Lag 0,15 s ; conduire en 3e personne à la manette ; vidéo | Un seul `Workspace.Camera.Groomer_<UserId>_Local` ; dameuse fluide ; **aucun avatar visible ou flottant** ; feux du modèle serveur éteints ; à la fin : copie disparue, avatar visible, caméra sur l'avatar |
| 14 | TC-LISSE-02 | Réinitialiser le personnage pendant une sortie | Fin `Character`, copie détruite, caméra revenue, aucune pièce restée invisible |
| 15 | TC-LISSE-03 (multi) | Clients et serveur, 2 joueurs. Le joueur 2 regarde la dameuse du joueur 1, s'éloigne au maximum, puis revient | Chez le joueur 2 : copie fluide, cabine vide, aucun avatar du joueur 1 à côté ; jamais 2 copies dans sa Camera ; à la fin de la sortie, rien ne reste caché |
| 16 | TC-DEMO-01 | Triangle, onglet Pistes, « Démolir », Croix une fois, puis une 2e fois ; `D:Invoke("Cents")` avant et après ; aussi pour une piste très éloignée | 1re pression : « Appuie encore… », rien n'est démoli ; 2e : piste retirée, solde + remboursement, carte disparue en moins de 1 s, `Domain` -1 ; une piste lointaine reste listée |
| 17 | TC-DEMO-02 (P6) | Armer, puis : a) changer de carte ; b) changer d'onglet et revenir ; c) Rond, puis rouvrir | Dans les 3 cas, il faut de nouveau 2 pressions |
| 18 | TC-DEMO-03 (P5) | 3 démolitions en moins de 2 s | La 3e est refusée avec « Patiente un instant… » ; nombre de pistes retirées = nombre de démolitions acceptées (`Domain`) |
| 19 | TC-DEMO-04 (créateur) | Deux pistes de même couleur : en démolir une, en tracer une d'une autre couleur | Objectif « 2e couleur » réussi, carte Télésiège disponible |
| 20 | TC-VIT-01 (U0-A) | Explore : L1 / G, puis lire `WalkSpeed` côté serveur. Ajouter un boost Vitesse ; entrer en construction, dans un menu, dans une cinématique ; mourir ; quitter et revenir. Stick à fond, à moitié, relâché ; clavier maintenu moins puis plus de 0,6 s ; assis ; dameuse | 20 -> 40 ; 40 (pas 80) avec le boost, un seul boost consommé ; 0 pendant le gel, puis 40 ; 40 après la réapparition ; après reconnexion : 20, `EarlySpeedOn` false, `EarlySpeedAvailable` true dès le chargement (U0A-03) ; course 32 / 20 / 20, puis 20 / 32 ; pas de course assis ni en dameuse |
| 21 | TC-NET-01 (requêtes forgées) | Clients et serveur, joueur non admin, barre de commande **client** : `EarlySpeedSet:FireServer(true, 999)`, `("true")`, 20 × `(true)` ; `AdminCommand:FireServer("Night")`, `("Mission")`, `("Party", 1)` | Rejets « invalid » et « rate » (`D:Invoke("Rejections")`) ; `WalkSpeed` jamais > 40 ; `DayCycle().offset`, `Story()` et `Cents` inchangés |
| 22 | TC-ADM-01 (compte du créateur, sinon bloqué) | R3 : panneau. Triangle 4 fois en notant `phase`, `dayIndex` et `Story().facts.Night` ; Croix : Fête ; Triangle 10 fois en moins de 2 s ; L1 panneau fermé, puis L1 panneau ouvert | Night=1 pendant les nuits admin ; `dayIndex` recule à la 3e pression (P9) ; `Party=1` ; au plus 3 bascules, puis 1 par seconde ; panneau fermé : vitesse seule ; panneau ouvert : un log `[Admin] … mission validée <id>` et une trouvaille (store `_DEV` seulement) |
| 23 | TC-GUI-01 (U0-A) | Station pleine (80 simulés) + Fête, 5 min ; puis démolir la location pendant que des marcheurs marchent et attendent dans la file | Marcheurs ≤ 20 ; réputation stable ; aucun avertissement de taille sur `VisitorState` (≤ 613 octets) ; demi-tours, `lost` en hausse, réputation inchangée, aucune erreur |
| 24 | TC-UI-01 (soir du 08/12) | Journal de la 2.1 ; musique : 4 min de jour, passer à la nuit, Musique à 0 puis 100, lancer une cinématique | Textes « Pose un télésiège, puis achète ses sections 1 et 2… » ; fondus de 8 s sans coupure, musique coupée à 0 |

Un correctif n'est validé qu'après exécution réussie de son cas, preuve jointe.

## Agents à solliciter

- **lead-luau-developer** : U0B-01 (correctif + spec), U0B-02, U0B-05, specs manquantes 1 à 4 ; U0B-03 si on veut un seau commun.
- **ui-ux** : U0B-04 (affichage « Pistes damées n / N » et couleur de la piste, attributs prêts).
- **game-economy-designer** : avant de baisser une durée `Tuning` de `Config/Story`, attendre le correctif U0B-01.
- **Studio Director** : U0B-06 / DEC-072 (commande « Mission » et nuit admin pour tout le serveur) ; P7 à trancher.
