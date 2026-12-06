# Audit de sécurité — Phase 1

Auteur : security-engineer · Date : 2026-12-06 · Méthode : relecture statique (skill `roblox-security-review`). **Le code n'a jamais été exécuté** : aucun constat n'a été vérifié en Studio.

## Périmètre relu
`src/server/Services/PlayerDataService.luau`, `PlotService.luau`, `EconomyService.luau`, `src/server/main.server.luau`, `src/shared/Net.luau`, `src/shared/Utilities/Guard.luau`, `RateLimiter.luau`, `EconomyMath.luau`, `Signal.luau`, `src/shared/Types/PlayerData.luau`, `Network.luau`, `ClientContract.luau`, `src/shared/Config/Deployment.luau`, `Economy.luau`, `src/client/Controllers/PlotPromptController.luau`, `docs/TECHNICAL_ARCHITECTURE.md`, `tests/manual/PHASE1_TESTS.md` (TC-P1-16 à 18, annexes B et C).

## Synthèse
| Gravité | Nombre |
|---|---|
| Critique | 0 |
| Haute | 0 |
| Moyenne | 3 |
| Basse | 5 |

Aucun chemin trouvé, à la lecture, qui permette à un client de créer de l'argent, de dupliquer un profil entre serveurs ou d'agir sur la parcelle d'un autre joueur. Les constats moyens portent sur une perte de données possible (retour en arrière) quand le DataStore est dégradé, sur le choix du store au moment de la publication, et sur un plan de test anti-triche qui vise une Remote qui n'existe pas.

---

## Constats

### S1-01
`[GRAVITÉ: moyenne] src/server/Services/PlayerDataService.luau:259-262 et 207-218 — l'attente de la libération locale est bornée à 30 s, puis le verrou du même JobId est quand même considéré comme périmé`

- **Problème.** `tryAcquire` ignore un verrou dont le `jobId` est celui du serveur courant, en partant du principe qu'un nouveau chargement « attend toujours la fin de la libération locale » (commentaire l. 207-208, et `TECHNICAL_ARCHITECTURE.md` §5). Or l'attente l. 260 s'arrête après `LOCK_MAX_WAIT` (30 s). Une libération qui échoue peut durer bien plus longtemps : 3 essais (`RELEASE_ATTEMPTS`), 10 s d'attente entre deux essais, et pour chaque essai 4 tentatives avec 1 + 2 + 4 s de backoff, plus jusqu'à 10 s d'attente de budget par tentative. Au total, plus de 40 s, et jusqu'à plusieurs minutes.
- **Scénario.** Le DataStore répond mal (panne partielle, throttling). Le joueur quitte le serveur A : la sauvegarde de départ de la session 1 échoue et repart en essai. Il revient sur **le même serveur** (rejoindre un ami, reconnexion après une coupure). Au bout de 30 s, `loadProfile` continue : `tryAcquire` voit un verrou portant le JobId de A, le juge périmé et charge l'**ancien** enregistrement. L'essai suivant de la session 1 trouve un `sessionId` différent : `lockLost`, écriture abandonnée. Tout ce qui a été gagné ou acheté depuis la dernière sauvegarde réussie de la session 1 est perdu (retour en arrière). Il n'y a pas de duplication. Effet secondaire mineur : la session 2 reverse un gain hors ligne calculé depuis le `lastSavedAt` de la session 1, donc pour une période où le joueur était en ligne (à 25 %, ce qui reste inférieur à ce qu'il a perdu).
- **Correctif proposé** (lead-luau-developer). Ne jamais charger tant que la libération locale n'est pas terminée. Si elle dépasse le délai, refuser le chargement :
  ```lua
  -- loadProfile, juste après la boucle d'attente (l. 262)
  if releasingUserIds[userId] then
  	loadTickets[player] = nil
  	warn(`[PlayerData] Libération précédente de {userId} encore en cours : chargement refusé`)
  	player:Kick(KICK_LOAD_FAILED)
  	return
  end
  ```
  Avec ce garde-fou, quand `releasingUserIds[userId]` vaut `nil`, la session locale est terminée : soit libérée, soit verrou perdu, soit abandonnée après 3 essais. L'hypothèse « verrou du même JobId = périmé » devient alors vraie. Corriger aussi le commentaire l. 207-208 et `TECHNICAL_ARCHITECTURE.md` §5.

### S1-02
`[GRAVITÉ: moyenne] src/shared/Config/Deployment.luau:13 et src/server/Services/PlayerDataService.luau:494-495 — la liste blanche vide fait écrire un futur jeu public dans le store _DEV, partagé avec les tests`

- **Problème.** Le choix du store refuse par défaut la production, ce qui est le bon sens pour éviter d'écrire en production depuis Studio. En revanche, rien ne détecte l'erreur inverse : publier le jeu public sans avoir ajouté son `PlaceId` à `ProductionPlaceIds`. Les DataStores sont propres à l'univers, et le store `_DEV` de l'univers public serait alors utilisé à la fois par les vrais joueurs et par les sessions Studio et les extraits C-2/C-4 du plan de test.
- **Scénario.** (1) Publication publique avec la liste vide : les vrais joueurs écrivent dans `PlayerData_v1_DEV`. (2) Un testeur exécute C-2 ou C-4 dans Studio sur cet univers : il modifie ou supprime le profil d'un vrai joueur. Les gardes `_DEV` de ces extraits ne protègent plus rien, puisque `_DEV` contient alors des données réelles. Une session Studio peut aussi poser le verrou sur le profil réel d'un développeur. (3) Quand on ajoute ensuite le `PlaceId`, le jeu passe sur `PlayerData_v1` (vide) et tous les joueurs semblent avoir perdu leurs données.
- **Correctif proposé.**
  1. Code (lead-luau-developer) : passer en « fermé par défaut » des deux côtés. Ajouter `TestPlaceIds` à `Deployment`. Hors Studio, une place absente des deux listes ne reçoit **aucun store** (`store = nil`, donc Kick au chargement, aucune écriture) et le serveur journalise `warn("[PlayerData] Place {PlaceId} absente de Deployment : données désactivées")`.
  2. Processus (Studio Director) : ajouter à la checklist de publication la vérification de la ligne `[PlayerData] Store : PlayerData_v1` dans la console d'un serveur public, et ne jamais exécuter C-2/C-4 sur un univers qui a des joueurs réels.

### S1-03
`[GRAVITÉ: moyenne] tests/manual/PHASE1_TESTS.md:425-433, 469-495, 703-720 — les tests anti-triche (TC-P1-16 B, 17 B, 18) visent une Remote d'achat qui n'existe pas : la surface d'attaque réelle n'est pas testée`

- **Problème.** Il n'y a pas de Remote d'achat : `Network.luau` ne déclare que `EconomyFeedback` (ToClient). L'extrait C-3 (`WaitForChild("NOM_REMOTE_ACHAT")`) restera donc bloqué, et les cas a à f de TC-P1-18 (arguments forgés) ne veulent rien dire. La surface réelle est le **déclenchement de `ProximityPrompt` par un client modifié**. Côté client, un tricheur peut remettre `Enabled = true` sur l'invite d'une autre parcelle (le serveur ne la désactive jamais, `PlotService.luau:113-114`), mettre `HoldDuration = 0` et une `MaxActivationDistance` énorme, appeler `InputHoldBegin/InputHoldEnd` ou téléporter son personnage, dont la position est gérée par le client. Les défenses serveur sont correctes à la lecture : `notOwner` (l'index de parcelle est capturé par la closure serveur `PlotService.luau:192-194`), `tooFar`, `MaxLevel` et rate limit 1/s. Mais aucun test ne les exerce.
- **Scénario.** Le QA marque TC-P1-16 B, 17 B et 18 « Bloqués » (comme le prévoit la l. 720). Les contrôles propriétaire, distance et rafale partent alors en phase 2 sans avoir été vérifiés.
- **Correctif proposé** (qa-engineer, avec lead-luau-developer pour l'annexe B) :
  - Annexe B : `[B-8]` = « aucune Remote d'achat ; achat par `ProximityPrompt.Triggered` côté serveur » ; `[B-9]` = « non : la parcelle et l'élément sont fixés côté serveur à la création de l'invite ».
  - Remplacer C-3 par un déclenchement forcé, à lancer dans la barre de commande en « Current: Client ». Le bon fonctionnement d'`InputHoldBegin` sur une invite hors de portée est **à confirmer** à la première exécution. Méthode de secours : téléporter son personnage avec `LocalPlayer.Character:PivotTo(...)` puis appuyer sur E.
    ```lua
    local PARCELLE, ELEMENT = "MET_Plot_1", "snackBar" -- cible
    local prompt = workspace.MET_Plots[PARCELLE]["MET_Element_" .. ELEMENT].PurchasePrompt
    prompt.Enabled = true
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = 10000
    local RAFALE = 1 -- 50 pour le cas « rafale »
    for _ = 1, RAFALE do
    	prompt:InputHoldBegin()
    	task.wait()
    	prompt:InputHoldEnd()
    end
    ```
  - Nouveaux cas de TC-P1-18 : (a) invite de la parcelle d'un autre joueur, résultat attendu `notOwner` ; (b) invite de sa propre parcelle à plus de 24 studs, `tooFar` ; (c) élément au niveau max (panneau d'entrée), `MaxLevel` ; (d) rafale de 50 déclenchements, au plus 1 achat par seconde et refus `rate` ; (e) achat normal ensuite. Preuve : lignes `[Economy] Premier refus d'achat "<raison>"` dans la console du serveur, soldes et `totalSpent` relevés avec C-1.

### S1-04
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:420-429 (et 274-282, 237-250) — BindToClose n'attend pas les chargements en cours, et la libération peut dépasser le délai d'arrêt`

- **Problème.** (1) `onClose` attend `sessions` et `releasingUserIds`, mais pas `loadTickets`. Si un `UpdateAsync` de chargement est en cours (le verrou est posé côté DataStore mais pas encore confirmé localement) et qu'aucune autre session n'existe, la boucle se termine tout de suite et le serveur s'arrête avec un verrou posé. (2) Pendant l'arrêt, une libération peut cumuler 3 essais × 4 tentatives avec backoff de 1 + 2 + 4 s et jusqu'à 10 s d'attente de budget, ce qui dépasse les 25 s de `SHUTDOWN_TIMEOUT` (et les 30 s accordées par Roblox). (3) Le résultat de `releaseLockOnly` n'est pas vérifié.
- **Scénario.** Un serveur s'arrête (mise à jour, fermeture) pendant qu'un joueur charge, ou pendant que le DataStore est lent. Le verrou reste et le joueur est expulsé à chaque connexion pendant 30 min. Dans le cas (2), la progression depuis la dernière sauvegarde réussie est perdue (au plus 120 s : les achats déclenchent déjà une sauvegarde). Il n'y a ni duplication ni gain pour un tricheur.
- **Correctif proposé.** Ajouter `next(loadTickets) ~= nil` à la condition d'attente l. 426. Pendant l'arrêt (`shuttingDown`), passer à `updateWithRetry` un nombre de tentatives réduit (2) sans attente de budget au-delà de 2 s, pour tenir dans les 25 s. Journaliser l'échec de `releaseLockOnly`.

### S1-05
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:180, 212 — en Studio, game.JobId vaut "" : deux sessions Studio ne se bloquent pas entre elles`

- **Problème.** Dans Studio, tous les serveurs de test ont `game.JobId == ""`. Le test « même JobId, donc verrou périmé » (l. 212) est alors vrai pour **toutes** les sessions Studio.
- **Scénario.** Deux personnes en Team Create, ou deux fenêtres Studio, lancent le jeu avec le même compte : les deux sessions chargent le même profil `_DEV` et s'écrasent mutuellement. Ce n'est pas dangereux en production (vrais JobId, store `_DEV` seulement). En revanche, **le verrou entre serveurs ne peut pas être validé en Studio**, et un test réussi en Studio ne prouve rien.
- **Correctif proposé.** Identifier le serveur par une valeur toujours unique : `local SERVER_ID = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)`, puis l'utiliser l. 180 et l. 212. Le test du verrou entre serveurs doit se faire sur une place de test publiée, avec deux serveurs réels (qa-engineer).

### S1-06
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:367-391 — une erreur dans writeSnapshot laisse la file de sauvegarde bloquée pour toujours`

- **Problème.** `saveSession` passe `state.saving = true` puis appelle `writeSnapshot` sans `pcall`. Si `writeSnapshot` lève une erreur, `saving` reste à `true` et `saveDone` n'est jamais émis. Les sources d'erreur sont peu probables (tout `UpdateAsync` est déjà sous `pcall`), mais elles peuvent apparaître avec une future migration ou un champ inattendu dans `DeepCopy`.
- **Scénario.** Après une erreur, toutes les sauvegardes suivantes, y compris celle du départ, attendent indéfiniment sur `saveDone:Wait()`. `releasingUserIds[userId]` reste vrai : la progression de la session est perdue et le verrou n'est libéré qu'à son expiration.
- **Correctif proposé.** `local okCall, result = pcall(writeSnapshot, state, releasing); ok = okCall and result == true`, avec `warn` en cas d'erreur, pour que `saving = false` et `saveDone:Fire` soient toujours exécutés.

### S1-07
`[GRAVITÉ: basse] src/server/Services/PlayerDataService.luau:444-474 — aucun plafond ni aucune détection d'anomalie sur les crédits`

- **Problème.** `AdjustEuros` vérifie le type (entier fini) et refuse un solde négatif, mais il n'y a ni plafond de solde ni alerte sur un crédit anormal. Les sources actuelles sont bornées par construction (revenu issu de la Config, hors ligne plafonné à 7 200 s). Les futures sources (quêtes, Robux, visiteurs) ne le seront pas forcément.
- **Scénario.** Un bug futur, par exemple un multiplicateur cumulé à tort ou un crédit répété, gonfle un solde sans laisser de trace. Au-delà de 2^53, les montants ne sont plus des entiers exacts.
- **Correctif proposé.** Ajouter dans `AdjustEuros` un plafond de solde (par exemple `MAX_EUROS = 1e15`, refus au-delà) et un `warn` lorsqu'un crédit `Income` dépasse `2 × revenu/min × intervalle / 60`, ou qu'un crédit `Offline` dépasse `revenu/min × 120 × Rate`. Fixer les seuils avec l'economy-designer. Compteur d'anomalies par joueur, lisible comme `GetRejections`.

### S1-08
`[GRAVITÉ: basse] src/shared/Utilities/EconomyMath.luau:111-113 et src/server/Services/EconomyService.luau:123 — math.huge peut être envoyé au client dans EconomyFeedback`

- **Problème.** `SecondsToAfford` renvoie `math.huge` si le revenu est nul, et cette valeur part telle quelle dans `secondsToAfford`. Avec la Config actuelle (`BaseIncomePerMinute = 10`), c'est impossible. Ça le devient si un futur malus ramène le revenu à 0.
- **Scénario.** Le HUD affiche « inf » ou plante sur un formatage d'entier : pas de risque serveur, mais une donnée non finie qui traverse le réseau.
- **Correctif proposé.** Côté serveur, envoyer `-1` (« inconnu ») quand la valeur n'est pas finie. Côté client (ui-ux-designer), valider `typeof` et la finitude avant affichage, comme le demande déjà `TECHNICAL_ARCHITECTURE.md` §8.

---

## Points vérifiés sans constat
- **Remotes** : aucune Remote client → serveur. `Net` impose catalogue, sens, rate limit puis validation sous `pcall`, refuse `InvokeClient` au démarrage et ne renvoie pas d'erreur interne au client. `Guard` couvre NaN/inf, bornes, UTF-8, Instance hors DataModel.
- **Achats** : coût lu dans la Config serveur. Aucun yield entre l'évaluation et l'écriture du niveau (`EconomyService.luau:113-139`). `AdjustEuros` refuse un solde négatif. Le rate limit est consommé avant tout contrôle. La parcelle et l'élément sont capturés côté serveur. La propriété est vérifiée par `GetPlotIndex`, la distance par la boîte de la Part.
- **Attributs** : le serveur ne lit jamais un attribut qu'un client pourrait écrire (les écritures client ne se répliquent pas). `PlotPromptController` ne modifie que `Enabled` en local, pour le confort d'affichage.
- **Sauvegarde d'un profil non chargé** : impossible, une session n'existe qu'après un `Acquired`. Un échec de chargement ou un schéma plus récent donne un Kick sans écriture.
- **Duplication entre serveurs** : chaque écriture vérifie le `sessionId` dans la transformation `UpdateAsync`. Si le verrou est perdu, l'écriture est abandonnée et le joueur expulsé. Une tentative validée mais signalée en erreur est rejouée de façon sûre (même `sessionId`).
- **Sauvegardes concurrentes** : la file par session sérialise les écritures et regroupe les demandes. Pendant le départ, `GetProfile` renvoie `nil`, donc plus aucune mutation après l'instantané de départ.
- **Double versement hors ligne** : le crédit et le nouveau `lastSavedAt` partent dans la même écriture. `rates[player]` empêche de traiter deux fois le même profil sur un serveur. Pas de boucle de reconnexion rentable (25 % du revenu en ligne).
- **Arithmétique** : entrées assainies à la migration (entiers ≥ 0, niveaux bornés). `Payout` et `OfflineEarnings` renvoient 0 sur une entrée non finie. Arrondis tolérants à 1e-9.
- **Store de production depuis Studio** : `IsStudio()` impose toujours `_DEV`. La bascule en mémoire n'existe qu'en Studio. Les extraits C-1/C-2/C-4 vérifient le suffixe `_DEV`. Voir S1-02 pour le cas inverse.
- **Budget DataStore** : environ 3 `UpdateAsync`/min pour 6 joueurs en régime normal, achats ≤ 1/s/joueur regroupés, attente de budget ≤ 10 s. Très en dessous des quotas. Les écritures rapprochées sur une même clé (limite par clé d'environ 6 s) sont mises en file par Roblox, sans perte.
- **ProcessReceipt** : absent en phase 1 (aucun produit Robux). `processedPurchases` est réservé.

## Risques acceptés (décision existante, à réévaluer)
- Verrou de 30 min : après un crash serveur, le joueur est expulsé à chaque tentative pendant 30 min au plus (`TECHNICAL_ARCHITECTURE.md` §13).
- La vérification de distance s'appuie sur la position du `HumanoidRootPart`, gérée par le client : un tricheur peut s'en affranchir en se téléportant, sans gain, puisqu'il ne peut acheter que sur sa parcelle et avec ses propres fonds.
- Le revenu fractionnaire (`carries`) n'est pas sauvegardé : moins de 1 € perdu par session.
- Un achat légitime fait moins d'une seconde après le précédent est ignoré sans retour au joueur (point d'UX, pas de sécurité).
- Un joueur qui change de serveur peut être expulsé si l'ancien serveur met plus de 30 s à libérer le verrou (`LOCK_MAX_WAIT`). C'est le comportement sûr.
