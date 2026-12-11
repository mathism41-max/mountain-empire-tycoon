# Relecture QA des correctifs sauvegarde, boutique, coffres et cadeau du jour

QA Engineer, 2026-12-11 · Branche `prototype-d3`, merge `fb13f3c` · Commits relus : `7327437` (SAV-01 à SAV-08) et `091cf27` (S3-18 à S3-29) · Skills : `relecture-code-ia`, `roblox-data`, `roblox-security-review`.

**Statut : relu, non joué.** Je n'ai lancé ni Studio ni Blender. Preuves déjà acquises, données par le Studio Director : RunAll en Play du 2026-12-11, 170 specs, 2011 réussis et 0 échec ; `MET_Debug SaveHealth` et `Daily` répondent ; le verrou est libéré après le Play. Ce RunAll a tourné **avant** mes ajouts de tests : ceux-ci sont au statut « généré ».

## 1. Verdict

- **Aucune régression trouvée. Aucun test affaibli.** Les 16 correctifs annoncés sont présents dans le code. Ils font ce que dit le message de commit, avec 3 réserves de conception sur SAV-02 et SAV-04 (section 3, toutes S3).
- **Les 5 points demandés :**

| Point | Verdict (lecture) | Preuve |
|---|---|---|
| SAV-01 : l'attente de 60 s ne bloque pas les autres joueurs | **Oui côté code.** L'attente tourne dans le fil du reçu (`task.wait` dans `AwaitProfile`). Aucun verrou global : `pendingReceipts` est rangé par joueur. La documentation Roblox dit que le callback « peut céder aussi longtemps que le serveur tourne ». Elle ne dit pas si le moteur appelle les reçus de deux joueurs en parallèle : **à vérifier en ligne** (TM-4). | `RobuxShopService.luau:474-492` ; doc `MarketplaceService.ProcessReceipt`, « Retries and Timeouts » (creator-docs, lue le 2026-12-11) |
| SAV-02 : pas d'écriture concurrente avec le serveur qui reprend le verrou | **Oui.** Toute écriture du serveur qui part vérifie `SessionLock.Owns(current, sessionId)` **dans** la transformation `UpdateAsync`, qui est atomique par clé. Si un autre serveur a pris le verrou, l'essai suivant voit `lockLost` et s'arrête. `ClearStale` n'écrit l'instantané que si le verrou porte **le même** `sessionId`. `PreferFinal` exige aussi ce verrou. Un même joueur qui revient sur ce serveur est toujours refusé tant que le départ est en cours (S1-01 conservé, ligne 616). **Reste un risque de perte, sans doublon : R-02 et R-03.** | `PlayerDataService.luau:385-397, 473-512, 616-622, 830-850` |
| `SessionLock` = même comportement qu'avant | **Oui** pour la prise, l'écriture, la libération seule et l'effacement du verrou périmé, comparés ligne à ligne avec `7327437^`. J'ai ajouté une **spec oracle** : l'ancien code y est recopié et comparé sur 48 enregistrements × 2 JobId (section 4). Deux ajouts voulus : `PreferFinal` et l'instantané dans `ClearStale` (SAV-02). | `SessionLock.spec` (ajout) |
| S3-18 : la pitié est intacte | **Oui.** Le refus « Cap » est décidé avant `draw`, donc `pity` n'avance pas et aucun tirage n'est fait. Les coffres précédents du lot avancent la pitié comme avant. La borne `MaxShardsPerDraw` est réelle : plus gros doublon (Limited compris) + diamant déjà possédé. Un objet secret ne donne pas d'éclats, et `guardShards` exclut le doublon. Le refus après le tirage devient donc inatteignable hors coffre de glace. J'ai ajouté une spec de propriété : 150 graines × chaque coffre, tout possédé. | `ChestOpenRules.luau:236-264`, `ChestRules.luau:445-494` |
| PromptGate : les invites reviennent toujours | **Oui**, si `finish` est atteint, ce qui est le cas sur toutes les fins : normale, Close, Skip, erreur d'image, watchdog. `giveBack` lève la raison sous `pcall` même si l'arène a échoué avant. Une nouvelle arène ne démarre qu'en `OutFade`, donc après le `giveBack` de la précédente. Personne d'autre n'écrit `ProximityPromptService.Enabled` : nouveau contrôle `check_prompt_gate.py`, rouge sur l'ancien code et vert aujourd'hui. **Mieux qu'avant** : l'ancien code pouvait laisser les invites coupées pour toujours. | `ChestArenaController.luau:306-370, 377-389, 990-996` |

## 2. Contrôle des correctifs

| Défaut | Constat (lecture) |
|---|---|
| SAV-01 | Conforme. Les deux sorties `NotLoaded` et `NoPlayer` renvoient `NotProcessedYet` sans rien écrire. La doc confirme que le reçu n'est représenté qu'**à une nouvelle connexion ou à un nouvel achat** : le correctif est justifié. Commandes de test `RobuxReceiptBeforeLoad` et `RobuxReceiptOnJoin` limitées à Studio + store de test (`OverridesAllowed`). |
| SAV-02 | Conforme : nouveaux essais pendant 8 min, temps de jeu et `lastLogoutAt` figés au départ, réveil immédiat sur `AwaitRelease` ou retour du joueur, instantané gardé 10 min, `SavePending` posé après 2 échecs puis levé. Pendant l'arrêt du serveur, le comportement d'avant est gardé (3 essais, échéance). **Réserves : R-02, R-03, R-04.** |
| SAV-03 | Conforme : pass accordé seulement sur un « oui » de `UserOwnsGamePassAsync`. Note : la doc dit que, **côté serveur**, `wasPurchased` reflète le résultat final et que l'événement met à jour le cache. Le risque d'origine était donc probablement nul. Le correctif est sans coût, car le 1er appel lit le cache. |
| SAV-04 (1-2) | Version et compteurs journalisés. **Réserve R-01.** Le point 3 (procédure de restauration) n'est pas fait. |
| SAV-05 | Conforme. L'oracle a été ajouté. |
| SAV-07 | Conforme : `Encode` remplace NaN et ±infini sur le disque, le service reprend `lastGood` et note l'anomalie `nonFinite`, le profil vivant n'est pas touché. |
| SAV-08 | Commentaires corrigés (`Monetization.luau:118-122`, `RobuxShopRules.luau:11-12`, `PlayerData.luau:200`). |
| S3-19 | Conforme : 5 s, 15 s, puis toutes les 60 s. On sort à la 1re réponse connue, au départ du joueur ou au remplacement de l'état. Le joueur est restreint en attendant. |
| S3-21 | Conforme : les étapes de `announce` sont sous `pcall`, et `openIce`, `pay` et `giveRest` aussi. Le client reçoit toujours `ActionResult`. |
| S3-22 / S3-24 | Conforme : un refus durable (`Invalid`, `Cap`) donne le cadeau réduit de §11 sans le coffre. `Invalid` n'arrive que par la Config (`IceWeights` nil, `Spec` nil), il est donc bien durable. Un refus passager rétablit l'état. |
| S3-25 | Conforme : compteur `BoostLost` et `warn`. |
| S3-27 | Conforme (tableau du §1). |
| S3-28 | Conforme : `FindFirstChildOfClass("PlayerScripts")`, nom ou variante, `GetControls` vérifié, un seul `warn`. |
| S3-29 | Conforme : le service appelle `DailyOpenRules.Open`, et `DailyParty.spec` l'exécute avec des effets simulés. `DailySet` est limité à Studio + store de test. |

**Tests (§3 de `relecture-code-ia`)** : aucune assertion supprimée ni assouplie. `RobuxShop.spec` : un titre renommé, assertions inchangées (le cas devient le filet après l'attente). `SessionLock.spec` est inscrite dans `EXPECTED_SPECS`. Limite : le chemin SAV-01 de la spec (`receiptOnArrival`) recopie `handleReceipt`. Le vrai service n'est exécuté que par TP-4.

## 3. Défauts restants (src : correctifs à faire par lead-luau-developer)

| N° | Gravité | Où | Scénario | Correctif proposé |
|---|---|---|---|---|
| R-01 | S3 | `PlayerDataService.luau:243-250`, `:675-691` ; `SaveAudit.luau` (`LoadNote`) | La doc Roblox (versioning) indique qu'une seule version est gardée par clé et par heure UTC : chaque écriture dans la même heure **écrase** la précédente. Après une mise à jour, les joueurs reviennent dans les minutes qui suivent : l'écriture de migration écrase alors la version journalisée. Une restauration ne peut revenir qu'à la fin de l'heure UTC précédente. Le journal fait croire à une version restaurable. | (a) Journaliser aussi `keyInfo.UpdatedTime` et écrire « restauration : `GetVersionAtTimeAsync` / `ListVersionsAsync` ». (b) Mieux, pour une **migration** seulement : copie de l'enregistrement brut dans une clé séparée (`player_<id>_avant_v<from>`), une écriture par migration. Décision Lead + Studio Director. Puis procédure SAV-04 point 3 (QA + Lead). |
| R-02 | S3 | `PlayerDataService.luau:385` (prise) et `SessionLock.luau:8, 30-33` (commentaire) | Le verrou expire 10 min après `lockedAt`, c'est-à-dire la dernière écriture **réussie**. Pendant une panne, cette écriture est plus ancienne que le départ. Le verrou peut donc expirer pendant les 8 min d'essais. Un autre serveur le prend **sans rien demander** (pas de `Request`, ce n'est pas « Locked ») et charge le disque d'avant la panne. Les essais du 1er serveur s'arrêtent alors sur `lockLost`. Résultat : perte de la progression faite pendant la panne, **jamais de doublon**. Le commentaire « 8 min, sous les 10 min du verrou » est trompeur. | Dans `loadProfile`, quand `CheckAcquire` passe sur un verrou **étranger expiré** : publier une fois `Request` au détenteur et attendre `Released` 5 à 10 s avant d'écrire. Corriger le commentaire. |
| R-03 | S3 | `PlayerDataService.luau:945-956` | Après l'abandon (8 min), l'instantané n'est écrit que si un autre serveur demande le verrou. Exemple : panne de 9 min, joueur qui ne revient pas dans les 10 min. L'instantané est oublié alors que le DataStore remarche. | Après l'abandon, réessayer l'instantané en arrière-plan toutes les 60 s tant que `finals[userId] == final`. C'est sans risque : la même transformation `Owns` + libération, comme `ClearStale`. |
| R-04 | S3 (dépendance) | `ClientContract.SavePending` : aucun lecteur dans `src/client` | SAV-02 point 3 n'est fait qu'à moitié : l'attribut est posé, mais aucun bandeau ne s'affiche. | ui-ux : bandeau « Sauvegarde en attente, ne quitte pas tout de suite » (texte dans `Strings`). |
| R-05 | Note | `PlayerDataService.luau:609-622` | Un joueur qui revient **sur le même serveur** pendant les essais de départ est expulsé au bout de 30 s, pendant 8 min au plus (avant : environ 1 min). C'est voulu (S1-01), mais le message d'expulsion ne dit rien de la panne. | Rien d'urgent. Message plus clair plus tard (ui-ux). |

Aucun défaut S1 ni S2.

## 4. Corrections faites dans `tests/` (zone autorisée par le Studio Director)

| Fichier | Changement |
|---|---|
| `tests/unit/SessionLock.spec.luau` | **Oracle SAV-05** : l'ancien code de `tryAcquire`, `writeSnapshot`, `releaseLockOnly` et `clearStaleLock` recopié tel quel, comparé à `CheckAcquire` (durée par défaut et durée passée), `Owns`, `ReleaseOnly` et `ClearStale` sur 48 enregistrements × 2 JobId (illisible, sans données, verrou texte, horodatage absent, texte, futur, 0, 599, 600, 601 s). Test « instantané sans données : jamais écrit ni préféré ». Libellé trompeur corrigé (« avant l'expiration du verrou » : `elapsed` compte depuis le départ, pas depuis `lockedAt`). |
| `tests/unit/ChestOpen.spec.luau` | **Propriété S3-18** : tout possédé (diamants, potions au maximum), éclats = plafond − `MaxShardsPerDraw`, 150 graines × chaque coffre de `EconomyShop.Chests`. Jamais de « Cap » après le tirage, jamais au-delà du plafond. |
| `tests/unit/DailyParty.spec.luau` | Assertion toujours vraie retirée (`rawequal(base.decorsOwed, base.decorsOwed)`), remplacée par 2 vraies vérifications de copie. |
| `tests/integration/check_prompt_gate.py` + `README.md` | Contrôle statique : seul `PromptGate` écrit `ProximityPromptService.Enabled`. |

## 5. Vérifications réellement faites

| Vérification | Résultat |
|---|---|
| Lecture complète des diffs `7327437` et `091cf27`, et lecture en contexte de `PlayerDataService` (chargement, libération, départ, arrêt, autosauvegarde), `SessionRelease`, `RobuxShopService` (`handleReceipt`, `processReceipt`), `RobuxPasses`, `ChestRules.Draw/Apply`, `ChestOpenRules.Batch`, `ChestService.Open/OpenIce`, `ChestArenaController` (takeOver, giveBack, finish, Play), `Lifecycle` | fait |
| Doc Roblox (creator-docs, GitHub) : `ProcessReceipt`, `PromptGamePassPurchaseFinished`, `UserOwnsGamePassAsync`, `DataStoreKeyInfo.Version`, `UpdateAsync` (transformation : valeur + `DataStoreKeyInfo`), versioning horaire | lues ; create.roblox.com a répondu 502 |
| `py -3 -I tests/integration/check_prompt_gate.py` | `OK : 555 fichier(s)`, code 0 ; sur l'ancien `ChestArenaController` (`091cf27^`) : lignes 302 et 343 signalées (rouge prouvé) |
| `stylua` puis `stylua --check` sur les 3 specs modifiées | conformes |
| `py -3 -I tools/code/check_top_locals.py` | OK, 737 modules |
| Specs ajoutées | **générées, non lancées** (pas de runtime Luau hors Studio : `luau`, `lune` absents) |
| Play, Studio, serveur publié | **non fait** |

## 6. Tests Play à faire (place de test, store `MET_PlayerData_DEV`)

Joindre la sortie serveur. **Toujours `SaveFail(false)` avant d'arrêter le Play.** Sinon le verrou reste dans le store `_DEV` partagé avec MET_Sandbox, et la PS5 est bloquée 10 min.

1. **RunAll** : 170 specs, **2015 tests attendus** (2011 + 4 ajoutés), 0 échec. Si un des 4 ajouts échoue, me renvoyer la ligne : c'est soit un écart réel, soit une erreur de ma spec.
2. **TP-2a SavePending** : `SaveFail(true)`, faire 2 actions espacées de plus de 10 s (ou attendre 2 autosauvegardes). Attendu : `SaveHealth` donne `failedSaves >= 2`, `pending = true`, attribut `SavePending = true`, un `warn` « Sauvegarde en attente ». Puis `SaveFail(false)` et une action. Attendu : « rétablie », attribut `false`.
3. **TP-2b départ pendant la panne** (Clients et serveur, 2 joueurs) : `SaveFail(true)`, le joueur 2 quitte, attendre 30 s, `SaveFail(false)`. Attendu : un essai réussi au plus tard 40 s après, `Released`, aucune ligne `lockLost`. Lecture brute de la clé du joueur 2 : pas de `session`, `lastLogoutAt` = heure du départ (pas celle de la réussite).
4. **TP-2c abandon** (facultatif, 8 min) : comme 3 sans rétablir. Attendu : « Sauvegarde de départ impossible … instantané gardé », `SaveHealth.keptFinals = 1`, `anomalies.departureGaveUp = 1`.
5. **TP-4 reçu avant le chargement** : `RobuxReceiptBeforeLoad(5)`. Attendu : `PurchaseGranted (Saved)` et « profil chargé pendant l'attente ». Puis `RobuxReceiptBeforeLoad(90)`. Attendu : `NotProcessedYet (NotLoaded)` au bout d'environ 60 s, rien d'accordé. Puis `RobuxReceiptOnJoin("tp4-a")` et connexion d'un joueur. Attendu : accordé une fois ; rejouer `RobuxReceipt("tp4-a")` donne `Duplicate`.
6. **SAV-01, autres joueurs** (2 joueurs) : `RobuxReceiptBeforeLoad(60, nil, joueur1)` puis tout de suite `RobuxReceipt(nil, joueur2)`. Attendu : joueur 2 accordé en moins de 2 s. Cela prouve le code, pas l'ordonnancement du moteur (voir TM-4).
7. **P-31 bis (S3-18)** : noter `ChestPity` et le solde, puis `Shards` = plafond − 1 000, puis 5 achats. Attendu : 5 refus « Cap », aucun débit, `ChestPity` inchangé, coffres gagnés restés en réserve. Puis `Shards` = 0 et 1 achat : il passe.
8. **P-27 bis (PromptGate)** : 5 ouvertures de suite, dont une avec reset du personnage pendant la roue et une fermée par Close. Après chacune, une invite (« E ») doit s'afficher près d'un bâtiment. Aucun `[PromptGate]` en erreur.
9. **P-33 (S3-29)** : `DailySet(13, 7, 0)` puis ouvrir le cadeau. Attendu : clé de glace Légendaire, argent du jour 7, une seule réponse `DailyGiftOpen`. `Daily` : `streak = 14`, `anomalies` vide.
10. **S3-21** (si possible) : coffre de glace avec `Shards` au plafond. Attendu : coffre ouvert, « éclat(s) perdu(s) » journalisé, réponse reçue.

**Sur place publiée (créateur)** : TM-1 à TM-4 du rapport `qa-sauvegarde-fable-2026-12-11.md`, toujours à faire. TM-4 est le seul test qui prouve le point « autres joueurs » de SAV-01 au niveau du moteur.
