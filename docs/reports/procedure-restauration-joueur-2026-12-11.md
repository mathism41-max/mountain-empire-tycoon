# Procédure : restaurer la sauvegarde d'un joueur

Lead Luau Developer, 2026-12-11. Point 3 de SAV-04 et défaut R-01 de `qa-relecture-correctifs-2026-12-11.md`. **À relire par la QA**, qui la teste sur le store `_DEV` (section 6).

Statut : **procédure écrite, jamais exécutée**. Corrigée après la relecture QA du 2026-12-11 (`qa-sauvegarde-sec01-2026-12-11.md`, PROC-A à C ; `qa-seca-respec-2026-12-11.md`, PROC-D : `prerestore_` garde une liste de copies, la 1re n'est jamais écrasée).

## 0. Règles

- **Production (`MET_PlayerData`)** : toute lecture ou écriture faite à la main demande **l'accord du créateur**, qui la fait lui-même (`.claude/rules/safety-and-permissions.md`). Un agent ne touche qu'au store `MET_PlayerData_DEV`.
- Aucune clé Open Cloud dans un fichier, un log ou une conversation.
- Une restauration écrit une **nouvelle** valeur, mais Roblox ne garde **qu'une version par clé et par heure UTC** : si le joueur a déjà sauvegardé dans l'heure en cours, l'écriture de restauration **remplace** cette version, et l'état d'avant la restauration est perdu. Avant toute écriture, on copie donc l'état actuel dans `prerestore_<UserId>` (section 4 c), et on l'imprime en JSON dans la sortie. C'est cette copie qui permet de revenir en arrière, pas l'historique de Roblox.

## 1. Ce que le jeu garde

| Source | Où | Durée |
|---|---|---|
| Version horaire Roblox | clé `player_<UserId>` | **une seule version par clé et par heure UTC** : toute écriture faite dans la même heure la remplace. Une version remplacée reste lisible 30 jours. |
| Copie d'avant migration (R-01) | clé `premigration_<UserId>`, dans le même store que le profil | écrite à **chaque migration** de schéma, puis remplacée par la migration suivante. Champ `expiresAt` (30 jours) seulement indicatif : DataStore n'efface pas une clé tout seul. |
| Copie d'avant restauration | clé `prerestore_<UserId>`, même store, écrite à la main par la section 4 c) | jusqu'à son effacement à la main (section 5). À effacer aussi à une demande d'effacement (droit à l'oubli). |
| Journal serveur | ligne `[PlayerData] Profil <UserId> migré du schéma vA au vB … version DataStore d'avant : "<version>" écrite le <date UTC> (restauration : GetVersionAtTimeAsync(clé, <ms>) …) ; copie brute d'avant migration : clé "premigration_<UserId>"` | **seulement pendant que le serveur tourne** (console F9 du serveur, en direct, pour qui a le droit de modifier le jeu). Roblox ne garde pas la sortie d'un serveur après son arrêt : pour une plainte qui arrive après coup, cette ligne n'existe plus. |

Compteurs `MET_Debug "SaveHealth"` → `anomalies` :
- `migrated` : profils migrés.
- `migrationBackups` : copies écrites.
- `migrationBackupSkipped` : copies non écrites (trop grosses ou budget trop bas).
- `migrationBackupFailed` : écritures de copie ratées.

## 2. Avant de restaurer

1. Noter l'`UserId`, ce que le joueur a perdu et l'heure approximative de la perte (date de la plainte, heure UTC si possible).
2. Retrouver la version d'avant la perte **sans compter sur le journal du serveur** (il n'est plus lisible une fois le serveur arrêté) :
   - d'abord, lire `premigration_<UserId>` (section 4 a, sans écrire). Si elle existe, ses champs `sourceVersion` (version DataStore d'avant la migration) et `sourceUpdatedTime` (sa date, en ms) donnent directement la version et l'horodatage ;
   - sinon, `ListVersionsAsync("player_<UserId>", Enum.SortDirection.Descending, minDate, maxDate)` autour de la date de la plainte (section 3, choix 3), et noter la version et son `CreatedTime` ;
   - la ligne `[PlayerData] Profil <UserId>` du journal n'est qu'un plus, si quelqu'un l'a relevée dans la console F9 pendant que le serveur tournait.
3. **Le joueur doit être déconnecté.** Si `session` est présent et date de moins de 10 min, il joue encore : attendre. Sinon la restauration sera écrasée par sa prochaine sauvegarde. La transformation de la section 4 refuse ce cas.

## 3. Choisir la donnée à remettre (dans cet ordre)

1. **La copie `premigration_<UserId>`**, si la perte vient d'une migration. Vérifier dans la copie :
   - `fromSchema` et `toSchema` correspondent ;
   - `savedAt` correspond à la mise à jour ;
   - `record.data` est le profil d'avant.
2. **La version horaire.** Appeler `GetVersionAtTimeAsync("player_<UserId>", <ms>)` avec l'horodatage trouvé à la section 2 (`sourceUpdatedTime` de la copie, ou `CreatedTime` de la liste des versions). Toujours vérifier `data.schemaVersion` et `lastSavedAt` dans le résultat : si une autre écriture a eu lieu dans la même heure UTC, c'est elle qui est rendue.
3. **La liste des versions.** Appeler `ListVersionsAsync("player_<UserId>", Enum.SortDirection.Descending, minDate, maxDate)`, puis `GetVersionAsync(clé, version)` sur la dernière version d'avant la perte.

## 4. Remettre la donnée (barre de commande de Studio, place de test d'abord)

Le jeu ouvert doit être celui du store visé. Studio utilise les **vrais** DataStores du jeu quand « Enable Studio Access to API Services » est activé.

```lua
local DSS = game:GetService("DataStoreService")
local STORE = "MET_PlayerData_DEV" -- "MET_PlayerData" : SEULEMENT avec l'accord du créateur
local USER_ID = 0 -- à remplir
local store = DSS:GetDataStore(STORE)

-- a) Copie d'avant migration (choix 1 de la section 3)
local backup = store:GetAsync("premigration_" .. USER_ID)
local restored = backup and backup.record and backup.record.data
-- b) ou version horaire (choix 2) : local v = store:GetVersionAtTimeAsync("player_" .. USER_ID, <ms>) ; restored = v and v.data
assert(type(restored) == "table" and type(restored.schemaVersion) == "number", "rien à restaurer")
print("schéma", restored.schemaVersion, "argent (centimes)", restored.cents, "dernière sauvegarde", restored.lastSavedAt)

-- c) Copie de l'état ACTUEL avant toute écriture (une seule version gardée par heure UTC : sans cette copie, l'état
--    d'avant la restauration peut être perdu), puis impression en JSON dans la sortie (à garder avec le ticket).
--    PROC-D : la copie est AJOUTÉE à la liste `copies` de prerestore_<UserId>, jamais écrasée. copies[1] (état d'avant
--    la toute 1re restauration) n'est jamais retirée ; au-delà, seules les KEEP_LAST plus récentes sont gardées
--    (5 profils au plus, bien sous la limite de 4 Mo d'une clé). Même clé qu'avant : le modèle d'effacement
--    prerestore_{UserId} reste valable. Une copie de l'ancienne forme ({ savedAt, record }) devient copies[1].
local HttpService = game:GetService("HttpService")
local before = store:GetAsync("player_" .. USER_ID)
assert(before ~= nil, "aucun profil actuel : vérifier USER_ID et le store")
local KEEP_LAST = 4
local kept = 0
store:UpdateAsync("prerestore_" .. USER_ID, function(old)
	local copies = {}
	if type(old) == "table" and type(old.copies) == "table" then
		copies = old.copies
	elseif type(old) == "table" and old.record ~= nil then
		copies = { { savedAt = old.savedAt, record = old.record } } -- ancienne forme : une seule copie
	end
	table.insert(copies, { savedAt = os.time(), record = before })
	while #copies > 1 + KEEP_LAST do
		table.remove(copies, 2) -- la plus ancienne APRÈS la 1re
	end
	kept = #copies
	return { copies = copies }, { USER_ID }
end)
print("copies d'avant restauration gardées :", kept)
print("état d'avant restauration :", HttpService:JSONEncode(before))

-- d) Écriture : refusée si le joueur a une session de moins de 10 min.
store:UpdateAsync("player_" .. USER_ID, function(current)
	local s = type(current) == "table" and current.session or nil
	if type(s) == "table" and type(s.lockedAt) == "number" and os.time() - s.lockedAt < 600 then
		warn("joueur en jeu : restauration annulée")
		return nil
	end
	return { data = restored }, { USER_ID }
end)
```

Revenir en arrière après une restauration : relire `prerestore_<UserId>`, choisir la copie (`copies[1]` = état d'avant la **1re** restauration, `copies[#copies]` = état d'avant la **dernière**), puis réécrire son `record` par la même transformation d) (avec `restored = copie.record.data`). Si l'écriture c) échoue (erreur dans la sortie), le script s'arrête avant d) : rien n'est restauré.

Au chargement suivant, le jeu migre ce profil vers le schéma courant. Si c'est un ancien schéma, il réécrit aussi `premigration_<UserId>` avec ce même profil.

## 5. Après la restauration

- Demander au joueur de se reconnecter. Vérifier dans le journal la ligne `Profil <UserId> migré …` et ses valeurs, par exemple avec `MET_Debug` en `_DEV`.
- **Effacement** : quand les copies ne sont plus utiles (`expiresAt` dépassé, joueur satisfait), appeler `store:RemoveAsync("premigration_<UserId>")` et `store:RemoveAsync("prerestore_<UserId>")`. En production, c'est le créateur qui le fait.
- **Demande d'effacement (droit à l'oubli)** : le modèle de suppression doit viser les trois clés, `player_{UserId}`, `premigration_{UserId}` et `prerestore_{UserId}` (liste de référence : `docs/TechnicalArchitecture.md`, « Demande d'effacement d'un joueur »).

## 6. Test QA (store `_DEV`, Studio)

**Pré-requis** : une **place de test publiée** (jamais le place du jeu en ligne), avec « Enable Studio Access to API Services » activé dans ses Paramètres du jeu. Sans cet accès, le jeu tourne sur un store en mémoire (`isMemory`) que la barre de commande ne voit pas : rien de ce test ne peut alors marcher. Le store visé est `MET_PlayerData_DEV` (choisi par `Config/Deployment` pour une place de test).

1. Profil de test au schéma courant, puis une partie (argent noté).
2. **Play arrêté**, poser un profil d'ancien schéma (v21, forme disque d'un profil neuf, recette des specs `CatalogRemap` et `SaveV21`) dans la barre de commande :
   ```lua
   local HttpService = game:GetService("HttpService")
   local PlayerData = require(game.ReplicatedStorage.Shared.Types.PlayerData)
   local store = game:GetService("DataStoreService"):GetDataStore("MET_PlayerData_DEV")
   local USER_ID = 0 -- UserId du compte qui lance le Play (en Play solo : ton propre compte)
   local data = PlayerData.Default(os.time() - 3600)
   data.startingBalanceGranted = true
   data.cents = 55_500
   local encoded = HttpService:JSONDecode(HttpService:JSONEncode((PlayerData.Encode(data)))) -- (…) : 1er retour seulement
   encoded.schemaVersion = 21
   store:SetAsync("player_" .. USER_ID, { data = encoded }, { USER_ID })
   print("profil v21 posé", HttpService:JSONEncode((store:GetAsync("player_" .. USER_ID))))
   ```
   Puis Play. Attendus :
   - la ligne de journal, avec la date et la clé `premigration_` ;
   - `SaveHealth.anomalies.migrationBackups = 1` ;
   - après le Play, `store:GetAsync("premigration_" .. USER_ID).record.data.schemaVersion == 21`.
3. **Play arrêté**, restaurer avec la section 4 a) puis c) et d). Attendu : `prerestore_` écrite, le profil d'avant revient, puis il est remigré au chargement suivant (Play).
   - **2e restauration de suite (PROC-D)** : relancer a), c) et d). Attendu : `copies d'avant restauration gardées : 2`, et `store:GetAsync("prerestore_" .. USER_ID).copies[1].savedAt` inchangé (l'état d'avant la 1re restauration est toujours là).
4. **Play arrêté**, restaurer avec la section 4 b), à l'horodatage `sourceUpdatedTime` de la copie. Vérifier que `schemaVersion` est l'ancien, ou sinon noter que la version a été remplacée dans l'heure.
5. Essai de garde-fou : lancer la section 4 d) **pendant** un Play. Attendu : « joueur en jeu : restauration annulée », rien écrit.
