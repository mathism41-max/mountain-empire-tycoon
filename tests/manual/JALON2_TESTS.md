# Tests manuels — Jalon 2 : socle économique D11 (centimes, objectifs, schéma v2)

Propriétaire : qa-engineer · Date : 2026-12-06 · Statut : **v1, rédigé, aucun cas exécuté**
Code visé : branche `prototype-d3`, commit `9e50be2` (code de `cead355`). Références : GDD §5 et §8 (critères 6, 7, 10, 12, 16), `docs/TechnicalArchitecture.md` §3, §5, §8 bis, `docs/reports/point-jalon2-2026-12-06.md`, `docs/reports/security-jalon2.md`.
But : couvrir ce que le playtest du jalon 2 n'a pas prouvé. Déjà prouvé, donc absent d'ici : tests unitaires 54/54, migration d'un profil v1 à 0 €, prime `BuildRental` unique, refus `Unknown`, débit trop grand refusé, crédit debug `largeCredit`, Remotes client = `ActionResult` seule, persistance de 695,00 € sans second versement. La persistance générale (sauvegarde différée, sortie, verrou) est dans `JALON1_TESTS.md`.

## Préconditions
1. Place de test privée MET_Sandbox (DEC-013), code du commit ci-dessus synchronisé par Rojo, « Enable Studio Access to API Services » activé. **Jamais le vrai projet.**
2. Store : uniquement `MET_PlayerData_DEV`. Les cas TC-J2-01 à 06, 10 et 11 utilisent des **clés de test** à UserId négatif (Test > « Clients et serveur » : Player1 = `-1`, Player2 = `-2`, à confirmer avec la commande `Players`). Le profil réel du propriétaire n'est touché que par TC-J2-07 à 09, et sans perte (crédits de debug seulement).
3. Barre de commande côté **Server** (fenêtre serveur en « Clients et serveur », bouton « Current: Server » en Play). Extraits en annexe : A et C sont ceux de `JALON1_TESTS.md`, D et E sont ci-dessous.
4. Montants en **centimes** (18 000 = 180,00 €). Exécuter dans l'ordre : les cas 01 à 06 enchaînent sur la clé `-1`.

---

### TC-J2-01 — Profil neuf : 180,00 € versés une seule fois, joueurs isolés
Préconditions : Studio arrêté ; extrait E `MODE = "delete"` pour `-1`, puis pour `-2`.
Étapes : 1. « Clients et serveur », 2 joueurs, démarrer. 2. Extrait C `Players`. 3. `D:Invoke("Credit", 500, -1)`, puis `Players`. 4. Arrêter (Cleanup), attendre 10 s, extrait A pour `-1`. 5. Redémarrer avec 2 joueurs, `Players`.
Résultat attendu : 2. Deux joueurs `Loaded`, `cents = 18000` chacun, `currentObjective = "TraceSlope"`, `objectivesCompleted = 0` ; aucune ligne « migré du schéma ». 3. `-1` : 18 500, `-2` : **18 000** (aucun effet sur l'autre joueur). 4. `data.cents = 18500`, `data.startingBalanceGranted = true`, `data.stats.totalEarned = 0` (ni le solde de départ ni le debug ne comptent). 5. `-1` : 18 500, `-2` : 18 000 (**pas de second versement**).
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-02 — Montants invalides refusés, débit exact, solde jamais négatif (critères 10 et 12)
Étapes (clé `-1`, solde B = 18 500) : 1. `Credit` puis `Debit` avec chacune des valeurs `0.5`, `0`, `-100`, `"abc"`, `0/0`, `1e15`. 2. `Debit` de B. 3. `Debit` de `1`. 4. `Credit` de B. 5. `Anomalies`.
Résultat attendu : 1. Les 12 appels renvoient `ok = false` et `before == after == B`. 2. `ok = true`, `after = 0`, texte « 0,00 € ». 3. `ok = false`, `after = 0` (jamais négatif). 4. `after = B`. 5. Aucune anomalie `balanceCap` due à l'étape 1 (montant invalide ≠ plafond).
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-03 — Plafond MaxCents : crédit refusé, prime non perdue
Étapes (clé `-1`, solde B) : 1. `Credit` de `1e14`. 2. `Anomalies`. 3. `Credit` de `1e14 - B`. 4. `CompleteObjective "Star3"`, puis `Objectives`. 5. `Debit` de `1e14 - B`. 6. `CompleteObjective "Star3"`.
Résultat attendu : 1. `ok = false`, solde B. 2. `economy.balanceCap` ≥ 1, un `warn` `[Economy] Anomalie "balanceCap"`. 3. `after = 100000000000000`. 4. `ok = false`, `refusal = "PaymentFailed"`, `Star3` `done = false` (objectif **non** marqué). 5. `after = B`. 6. `ok = true`, `after = B + 8000`.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-04 — Prime puis départ immédiat : prime et objectif sauvegardés ensemble (critère 7)
Étapes (clé `-1`) : 1. `CompleteObjective "BuildCafe"`, puis **Cleanup en moins de 3 s**. 2. Attendre 10 s, extrait A pour `-1`. 3. Redémarrer, `CompleteObjective "BuildCafe"`.
Résultat attendu : 1. `ok = true`, +3 000. 2. `data.cents` contient les +3 000 **et** `data.objectivesCompleted.BuildCafe` est présent (jamais l'un sans l'autre), pas de `session`. 3. `ok = false`, `refusal = "AlreadyCompleted"`, solde inchangé.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-05 — Prime pendant une sauvegarde en cours (concurrence)
Étapes (clé `-1`) : 1. En un seul envoi dans la barre de commande :
```lua
local D = game:GetService("ServerScriptService").MET_Debug
task.spawn(function() print("[QA] save", D:Invoke("Save").ok) end)
local r = D:Invoke("CompleteObjective", "BuildRental")
print("[QA] prime", r.ok, r.before, r.after)
```
2. Cleanup en moins de 3 s. 3. Attendre 10 s, extrait A pour `-1`.
Résultat attendu : 1. `[QA] prime true`, +1 500 ; `[QA] save true`. 3. `data.cents` = `after` de l'étape 1 **et** `BuildRental` présent dans `data.objectivesCompleted`.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-06 — Toutes les primes : ordre libre, chacune une fois, total exact (critère 7)
Étapes (clé `-1`, redémarrée) : 1. `CompleteObjective` dans cet ordre : `Welcome100Skiers`, `Star2`, `Serve50Chocolates`, `UpgradeLift`, `Star1`, `OpenStation`, `TraceSlope`. 2. Refaire chacun une fois. 3. `Objectives`, `Players`, `GetProfile`.
Résultat attendu : 1. Chacun `ok = true` avec sa prime exacte (9 000, 6 000, 5 000, 4 000, 4 000, 1 000, 500). 2. Tous `AlreadyCompleted`, solde inchangé. 3. 10 objectifs `done`, `current = nil`, attribut `CurrentObjective = ""`, `ObjectivesCompleted = 10`. `data.stats.totalEarned = 42000` exactement (les 10 primes, debug exclu). `cents = 60500` (18 000 + 42 000 + 500 de debug de TC-J2-01), texte « 605,00 € ».
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-07 — Aucun revenu sans clients (critère 6, première partie)
Étapes : 1. Play Solo (ton profil). Extrait C `GetProfile` : noter `cents` et `stats.totalEarned`. 2. Ne rien faire pendant **2 min chronométrées**. 3. `GetProfile` ; lire la sortie.
Résultat attendu : 3. `cents` et `totalEarned` identiques ; aucune ligne `[Economy]` ni `[Objective]`.
Remarque : aujourd'hui vrai par construction (aucun service de visiteurs). **À refaire, station fermée, quand VisitorService existera.**
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-08 — Hors ligne = 0 (critère 6, seconde partie ; DEC-013)
Étapes : 1. Play Solo, noter l'attribut `Cents`. 2. Stop. 3. Attendre **10 min**. 4. Play, `Cents` et `GetProfile`.
Résultat attendu : 4. `Cents` identique au centime ; `stats.totalEarned` identique ; aucune ligne de crédit dans la sortie.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-09 — Le client ne peut ni créditer ni réclamer (critère 16)
Étapes : 1. Play Solo. Côté Server : `Cents` et `Rejections`. 2. Côté **Client** : extrait D. 3. Côté Server : `Cents`, `Rejections`, `Save`, puis extrait A.
Résultat attendu : 2. La liste des Remotes contient **uniquement** `ActionResult RemoteEvent`. Côté client, l'attribut vaut localement 99 999 999. 3. Le serveur garde l'ancien `cents` (et l'extrait A aussi) ; `ActionResult:direction` a augmenté de 1 ; le solde n'a pas bougé et aucun objectif n'a été validé.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-10 — Migration v1 → v2 d'un profil avec solde : conversion et 180 € une seule fois
Préconditions : Studio arrêté ; extrait E `MODE = "v1Profile"` pour `-1` (v1 : 12 €, étape de tutoriel 3).
Étapes : 1. « Clients et serveur », 1 joueur. Lire la sortie, puis `Players` et `GetProfile`. 2. Cleanup, attendre 10 s, extrait A pour `-1`. 3. Redémarrer, `Players`.
Résultat attendu : 1. Une ligne `[PlayerData] Profil -1 migré du schéma v1 au v2 (réécrit au chargement)` ; `cents = 19200` (12 € × 100 + 180 €), `currentObjective = "TraceSlope"`, `objectivesCompleted = 0` ; profil : `startingBalanceGranted = true`, `stats.totalEarned = 0`, aucune anomalie `sanitized`. 2. `data.schemaVersion = 2`, `data.cents = 19200`, ni `euros` ni `tutorial`. 3. 19 200, **aucune** nouvelle ligne de migration, pas de second versement.
Résultat obtenu :
Preuve :
Statut : Non exécuté

### TC-J2-11 — Données altérées : pas d'argent créé (reproduit E2-03 et E2-02)
Étapes (clé `-1`, après TC-J2-10, solde C = 19 200) : 1. Studio arrêté, extrait E `MODE = "grantedMissing"`. 2. « Clients et serveur », 1 joueur, `Players`. 3. Cleanup ; extrait E `MODE = "relabelV1"` ; noter l'extrait A. 4. Redémarrer, attendre 10 s ; Cleanup, extrait A.
Résultat attendu (comportement sûr demandé) : 2. `cents = C` (pas de nouveau versement de 18 000). 4. Renvoi `KICK_LOAD_FAILED`, sortie `Chargement refusé … : Invalid MigrationFailed`, enregistrement identique à l'étape 3.
**Prévision sur `9e50be2` (lecture du code) : Échec aux deux étapes.** Étape 2 : 37 200 (E2-03). Étape 4 : chargement accepté avec `cents = 18000` et objectifs vides (E2-02). Le cas sert à prouver le défaut, puis à valider le correctif du lead-luau-developer.
Résultat obtenu :
Preuve :
Statut : Non exécuté

---

## Annexe — extraits

**D. Client : tentative de triche** (Play, barre de commande « Current: Client »)
```lua
local player = game:GetService("Players").LocalPlayer
print("[QA] client avant", player:GetAttribute("Cents"))
local remotes = game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
for _, remote in remotes:GetChildren() do
	print("[QA] remote", remote.Name, remote.ClassName)
end
player:SetAttribute("Cents", 99999999) -- local seulement : ne doit avoir aucun effet serveur
remotes.ActionResult:FireServer({ action = "BuildPlace", ok = true, cost = -100000 })
print("[QA] client après", player:GetAttribute("Cents"))
```

**E. Préparation des clés de TEST** (mode édition, Studio arrêté ; refuse tout UserId positif)
```lua
local USER_ID = -1 -- clé de test « Clients et serveur » UNIQUEMENT
local STORE = "MET_PlayerData_DEV"
local MODE = "delete" -- "delete" | "v1Profile" | "grantedMissing" | "relabelV1"
assert(USER_ID < 0 and STORE:sub(-4) == "_DEV", "[QA] réservé aux clés de test négatives du store _DEV")
local store = game:GetService("DataStoreService"):GetDataStore(STORE)
local key = "player_" .. USER_ID
if MODE == "delete" then
	store:RemoveAsync(key)
	print("[QA] supprimé :", key)
else
	store:UpdateAsync(key, function(record)
		local now = os.time()
		if MODE == "v1Profile" then
			return { data = {
				schemaVersion = 1, euros = 12, station = { n = 1, b = {}, s = {}, l = {} },
				stats = { totalEarned = 0, totalSpent = 0, playTimeSeconds = 0, sessionCount = 1, visitorsServed = 0 },
				tutorial = { step = 3 }, createdAt = now - 3600, lastSavedAt = now - 600, lastLogoutAt = now - 600,
				processedPurchases = {},
			} }
		end
		if typeof(record) ~= "table" or typeof(record.data) ~= "table" or record.data.schemaVersion ~= 2 then
			warn("[QA] enregistrement v2 absent : rien écrit")
			return nil
		end
		record.session = nil
		if MODE == "grantedMissing" then
			record.data.startingBalanceGranted = nil
		elseif MODE == "relabelV1" then
			record.data.schemaVersion = 1
		else
			warn("[QA] MODE inconnu : rien écrit")
			return nil
		end
		return record
	end)
	print("[QA] écrit :", MODE, key)
end
```

## Points à confirmer pendant l'exécution
- UserIds de « Clients et serveur » (`-1`, `-2`) et accès au DataStore dans ce mode. Si le chargement échoue (par exemple une erreur sur les UserIds passés à `UpdateAsync`), noter le cas **Bloqué** avec l'erreur, puis le signaler : c'est un défaut à transmettre au lead-luau-developer, pas un contournement à faire.
- `D:Invoke` accepte `0/0` (NaN) et `1e15` comme nombres. Si la barre de commande les transforme, noter la valeur réellement reçue (`before` / `after`).
