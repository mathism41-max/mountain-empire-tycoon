# Tests manuels — Jalon 1 : persistance réelle, verrou de session, BindToClose

Propriétaire : qa-engineer · Date : 2026-12-06 · Statut : **v1, rédigé, aucun cas exécuté**
Code visé : branche `prototype-d3`, commit `6e78571` (même `src/` que `03544c3`). Références : `docs/TechnicalArchitecture.md` §5 et §8, `docs/reports/point-jalon1-2026-12-06.md`, `docs/reports/security-jalon1.md`.
But : prouver ce que le playtest MCP n'a pas pu prouver (store en mémoire) : l'étape du tutoriel survit à un départ, le verrou bloque un second serveur, et l'arrêt du serveur sauvegarde.

## Préconditions (une seule fois)
1. **Accord du propriétaire pour publier** une place de test **privée**, dans une expérience à part (MET_Sandbox), **jamais le vrai projet**. Elle ne doit figurer dans aucune liste de production.
2. Code du commit ci-dessus dans la place (Rojo ou manifeste), puis publication (File > Publish to Roblox).
3. Game Settings > Security > **Enable Studio Access to API Services** activé.
4. Ton UserId (le nombre dans l'adresse de ton profil Roblox) à coller dans les extraits A et B à la place de `0`. **Ne le recopie pas dans ce fichier** : écris `<UserId>` dans les preuves.
5. Pour TC-J1-08 à 11 (serveur en ligne) : le PlaceId de la place de test doit être ajouté à `Deployment.TestPlaceIds` par le lead-luau-developer (décision du Studio Director), puis la place republiée. **TC-J1-01 doit être fait avant cet ajout.**
6. Studio seulement : toujours en **Play** (Play Solo, ton vrai UserId), pas en « Clients et serveur » (UserId négatifs). Barre de commande pendant Play : bouton « Current: **Server** ».

Règle de sécurité : tous les extraits n'agissent que sur `MET_PlayerData_DEV` et s'arrêtent sinon. Aucune donnée de production n'existe ni n'est touchée.
Ordre : TC-J1-01, puis **TC-J1-02** (si TC-J1-02 échoue, ne fais aucun autre cas), puis dans l'ordre. Avant chaque cas, l'enregistrement doit être **déverrouillé** (`session` absent à la lecture A), sauf indication contraire.

Messages de renvoi attendus (copie exacte du code) :
- `KICK_DATA_DISABLED` : « Ce serveur n'est pas configuré pour enregistrer les stations : tes données n'ont pas été touchées. Rejoins le jeu depuis sa page officielle. »
- `KICK_LOAD_FAILED` : « Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant. »
- `KICK_LOCK_LOST` : « Ta station a été ouverte sur un autre serveur. Reconnecte-toi pour continuer. »

---

### TC-J1-01 — Place publiée non listée : aucune lecture ni écriture
Préconditions : place publiée, PlaceId **pas encore** dans `TestPlaceIds`, aucun essai en Studio avec accès API auparavant.
Étapes : 1. Rejoindre la place depuis l'appli Roblox. 2. Dans Studio (mode édition), lancer l'extrait A.
Résultat attendu : 1. Renvoi immédiat avec `KICK_DATA_DISABLED`. 2. `[QA] lecture true nil` : aucun enregistrement créé.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-02 — Premier chargement sur le vrai store (porte d'entrée)
Étapes : 1. Play. 2. Lire la sortie. 3. Extrait C : `StoreName`, puis `GetProfile`. 4. Extrait A (pendant Play, côté Server).
Résultat attendu : 1-2. `[PlayerData] Store : MET_PlayerData_DEV`, **sans** « (mémoire) » ni avertissement « Studio sans accès DataStore ». Attributs du Player : `DataState = Loaded`, `TutorialStep = 0`. 3. `storeName = "MET_PlayerData_DEV"`. 4. Enregistrement présent : `data.schemaVersion = 1`, `data.tutorial.step = 0`, `session.jobId = ""`, `session.sessionId` = celui de `GetProfile`.
Si « (mémoire) » apparaît : **Bloqué**, arrêter là (persistance non testable).
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-03 — Avancer, sauvegarder, relire le store
Étapes : 1. Extrait C : `TutorialAdvance` deux fois, à plus d'1 s d'intervalle. 2. Extrait C : `Save`. 3. Extrait A.
Résultat attendu : 1. `ok = true` puis `ok = true`, `stepAfter = 2`. 2. `ok = true`. 3. `data.tutorial.step = 2`, `session` toujours présent (même `sessionId`), `data.lastSavedAt` ≈ heure actuelle.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-04 — Quitter puis revenir : étape relue identique (critère du jalon)
Étapes : 1. Stop. 2. Attendre 10 s, extrait A en mode édition. 3. Play. 4. Regarder l'attribut `TutorialStep` et l'extrait C `GetProfile`.
Résultat attendu : 2. `data.tutorial.step = 2`, **pas de `session`** (verrou libéré), `data.lastLogoutAt` ≈ heure du Stop, `data.stats.sessionCount` = 1. 3-4. Chargement sans attente, `TutorialStep = 2`, `stats.sessionCount = 2`, nouveau `sessionId`.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-05 — Sauvegarde différée après une action (MarkDirty, ≤ 10 s)
Étapes : 1. Pendant Play, extrait C `TutorialAdvance` (→ 3), **sans** `Save`. 2. Attendre 15 s. 3. Extrait A.
Résultat attendu : 3. `data.tutorial.step = 3` alors qu'aucune sauvegarde n'a été demandée.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-06 — Départ immédiat : la sauvegarde de sortie part (PlayerRemoving / BindToClose en Studio)
Étapes : 1. Extrait C `TutorialAdvance` (→ 4), puis **Stop en moins de 3 s** (avant les 10 s de MarkDirty). 2. Attendre 10 s, extrait A en mode édition. 3. Play.
Résultat attendu : 2. `data.tutorial.step = 4`, pas de `session`. 3. `TutorialStep = 4`.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-07 — Autosauvegarde : rafraîchissement du verrou (120 s)
Étapes : 1. Play, extrait A : noter `session.lockedAt`. 2. Ne rien faire pendant 130 s. 3. Extrait A.
Résultat attendu : 3. Même `sessionId`, `session.lockedAt` plus grand d'environ 120 s, `data.lastSavedAt` mis à jour. (Le verrou ne peut pas expirer tant que le serveur vit.)
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-08 — Serveur en ligne : chargement, outils de débogage absents, arrêt du serveur (BindToClose)
Préconditions : précondition 5 faite ; Studio arrêté (pas de Play en cours).
Étapes : 1. Rejoindre la place depuis l'appli Roblox. 2. Console développeur (F9) > onglet Server : lire le journal. 3. Dans la ligne de commande serveur de F9 (réservée au créateur, présence à confirmer) : `print(game:GetService("ServerScriptService"):FindFirstChild("MET_Debug"), game:GetService("RunService"):IsStudio())`. 4. Dans Studio (mode édition) : extrait A. 5. Creator Hub > ton expérience de test > arrêter tous les serveurs (« Shut Down All Servers », libellé à confirmer). 6. Attendre 40 s, extrait A.
Résultat attendu : 1. Pas de renvoi, l'étape est celle de TC-J1-06 (attribut visible dans F9 si besoin). 2. `[PlayerData] Store : MET_PlayerData_DEV`. Aucun message `[Debug]`. 3. `nil false`. 4. `session.jobId` **non vide** (JobId du serveur en ligne). 6. Pas de `session`, `data.lastLogoutAt` ≈ heure de l'arrêt, `data.stats.sessionCount` + 1 par rapport à l'étape 4.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-09 — Verrou tenu par un serveur en ligne : Studio refusé, données intactes
Étapes : 1. Rejoindre la place depuis l'appli Roblox et **y rester**. 2. Extrait A (mode édition) : noter `session.jobId` et `data`. 3. Play dans Studio et attendre 40 s. 4. Stop, puis extrait A.
Résultat attendu : 3. `DataState` reste `Loading` environ 30 s, puis sortie `[PlayerData] Chargement refusé pour … : Locked` et renvoi `KICK_LOAD_FAILED`. 4. `session.jobId` et `data` **identiques** à l'étape 2. Le client en ligne n'est pas renvoyé.
Si Roblox renvoie le client en ligne au lancement de Play : **Bloqué** (TC-J1-12 couvre la même règle).
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-10 — Changement de serveur : le second charge dès que le premier libère
Étapes : 1. Suite de TC-J1-09 (client en ligne toujours connecté). 2. Quitter le jeu en ligne (Échap > Quitter). 3. **Moins de 5 s après**, Play dans Studio.
Résultat attendu : chargement réussi en moins de 30 s (en général moins de 10 s), sans renvoi. `TutorialStep` égal à l'étape de TC-J1-09. L'extrait A montre `session.jobId = ""`.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-11 — Verrou tenu par Studio : le serveur en ligne est refusé
Étapes : 1. Play dans Studio (chargé). 2. Rejoindre la place depuis l'appli Roblox. 3. Attendre 40 s. 4. Dans Studio : extrait C `Save`.
Résultat attendu : 2-3. Le client en ligne reste en chargement environ 30 s, puis il est renvoyé avec `KICK_LOAD_FAILED`. 4. `ok = true` : Studio a gardé le verrou.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-12 — Verrou étranger récent (simulé) : refus sans écriture
Étapes : 1. Studio arrêté, extrait B avec `MODE = "lockFresh"`. 2. Extrait A : noter `data`. 3. Play, attendre 40 s. 4. Stop, extrait A. 5. Extrait B avec `MODE = "unlock"`.
Résultat attendu : 3. Renvoi `KICK_LOAD_FAILED` après environ 30 s, sortie `Chargement refusé … : Locked`. 4. `session.jobId = "QA-FAKE"`, `data` identique à l'étape 2.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-13 — Verrou expiré (simulé) : reprise immédiate
Étapes : 1. Studio arrêté, extrait B avec `MODE = "lockExpired"` (verrou vieux de 31 min). 2. Play. 3. Extrait A.
Résultat attendu : 2. Chargement en moins de 5 s, étape conservée. 3. `session.jobId = ""` et `sessionId` = celui de `GetProfile` (le verrou factice est remplacé).
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-14 — Verrou volé pendant la session : aucune écriture, renvoi
Étapes : 1. Play (chargé). Extrait A : noter `data.tutorial.step` = N. 2. Côté Server : extrait B avec `MODE = "lockFresh"` (un « autre serveur » prend le verrou). 3. Extrait C `TutorialAdvance` (→ N+1 en mémoire), puis `Save`. 4. Après le renvoi, Stop, puis extrait A. 5. Extrait B avec `MODE = "unlock"`.
Résultat attendu : 3. `Save` renvoie `ok = false`, la sortie affiche `[PlayerData] Verrou perdu pour … : écriture abandonnée`, puis renvoi avec `KICK_LOCK_LOST`. 4. `data.tutorial.step = N` (pas N+1) et `session.jobId = "QA-FAKE"` : ni la sauvegarde ni la sortie n'ont écrit.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J1-15 — Sauvegarde d'une version plus récente : refus sans écriture
Étapes : 1. Studio arrêté, extrait B avec `MODE = "newerVersion"`. 2. Play. 3. Stop, extrait A. 4. Extrait B avec `MODE = "restoreVersion"`, puis Play.
Résultat attendu : 2. Renvoi `KICK_LOAD_FAILED` **sans** attente de 30 s, sortie `Chargement refusé … : Invalid NewerVersion`. 3. `data.schemaVersion = 99`, tout le reste inchangé, pas de `session`. 4. Chargement normal, étape conservée.
Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## Annexe — extraits pour la barre de commande (View > Command Bar)

**A. Lecture seule de l'enregistrement** (mode édition, ou pendant Play côté Server)
```lua
local USER_ID = 0 -- remplacer par ton UserId
local STORE = "MET_PlayerData_DEV"
assert(USER_ID ~= 0 and STORE:sub(-4) == "_DEV", "[QA] UserId ou store invalide")
local store = game:GetService("DataStoreService"):GetDataStore(STORE)
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false -- sinon la lecture peut dater de 4 s
local ok, record = pcall(store.GetAsync, store, "player_" .. USER_ID, options)
print("[QA] lecture", ok, if ok and record ~= nil then game:GetService("HttpService"):JSONEncode(record) else record)
print("[QA] maintenant os.time() =", os.time())
```

**B. Modification de test du store `_DEV`** (changer `MODE` ; Studio arrêté sauf TC-J1-14)
```lua
local USER_ID = 0 -- remplacer par ton UserId
local STORE = "MET_PlayerData_DEV"
local MODE = "lockFresh" -- "lockFresh" | "lockExpired" | "unlock" | "newerVersion" | "restoreVersion"
assert(USER_ID ~= 0 and STORE:sub(-4) == "_DEV", "[QA] UserId ou store invalide")
game:GetService("DataStoreService"):GetDataStore(STORE):UpdateAsync("player_" .. USER_ID, function(record)
	if typeof(record) ~= "table" or typeof(record.data) ~= "table" then
		warn("[QA] enregistrement absent : rien écrit")
		return nil
	end
	if MODE == "lockFresh" then
		record.session = { jobId = "QA-FAKE", sessionId = "QA-FAKE", lockedAt = os.time() }
	elseif MODE == "lockExpired" then
		record.session = { jobId = "QA-FAKE", sessionId = "QA-FAKE", lockedAt = os.time() - 31 * 60 }
	elseif MODE == "unlock" then
		record.session = nil
	elseif MODE == "newerVersion" then
		record.data.schemaVersion = 99
	elseif MODE == "restoreVersion" then
		record.data.schemaVersion = 1
	else
		warn("[QA] MODE inconnu : rien écrit")
		return nil
	end
	return record, { USER_ID }
end)
print("[QA] écrit :", MODE)
```

**C. Outil de playtest `MET_Debug`** (pendant Play, côté Server ; remplacer la commande)
```lua
local reply = game:GetService("ServerScriptService").MET_Debug:Invoke("StoreName") -- "GetProfile" | "TutorialAdvance" | "Save"
print("[QA]", game:GetService("HttpService"):JSONEncode(reply))
```

## Points à confirmer pendant l'exécution
- `DataStoreGetOptions.UseCache` : si l'extrait A signale une erreur sur cette ligne, supprimer les deux lignes `options` et attendre 5 s avant chaque lecture.
- Présence de la ligne de commande serveur dans F9 et libellé exact de l'arrêt des serveurs dans le Creator Hub (TC-J1-08). Si absents : étape notée **Bloqué**, le reste du cas reste valable.
- Si le lead-luau-developer change la durée du verrou (constat J1-02), `lockExpired` (31 min) reste valable pour toute durée ≤ 30 min.
