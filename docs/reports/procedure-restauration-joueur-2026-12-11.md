# Procédure : restaurer la sauvegarde d'un joueur

Lead Luau Developer, 2026-12-11. Point 3 de SAV-04 et défaut R-01 de `qa-relecture-correctifs-2026-12-11.md`. **À relire par la QA**, qui la teste sur le store `_DEV` (section 6).

Statut : **procédure écrite, jamais exécutée**.

## 0. Règles

- **Production (`MET_PlayerData`)** : toute lecture ou écriture faite à la main demande **l'accord du créateur**, qui la fait lui-même (`.claude/rules/safety-and-permissions.md`). Un agent ne touche qu'au store `MET_PlayerData_DEV`.
- Aucune clé Open Cloud dans un fichier, un log ou une conversation.
- Une restauration écrit une **nouvelle** version. Rien n'est jamais effacé : on peut donc toujours revenir en arrière.

## 1. Ce que le jeu garde

| Source | Où | Durée |
|---|---|---|
| Version horaire Roblox | clé `player_<UserId>` | **une seule version par clé et par heure UTC** : toute écriture faite dans la même heure la remplace. Une version remplacée reste lisible 30 jours. |
| Copie d'avant migration (R-01) | clé `premigration_<UserId>`, dans le même store que le profil | écrite à **chaque migration** de schéma, puis remplacée par la migration suivante. Champ `expiresAt` (30 jours) seulement indicatif : DataStore n'efface pas une clé tout seul. |
| Journal serveur | ligne `[PlayerData] Profil <UserId> migré du schéma vA au vB … version DataStore d'avant : "<version>" écrite le <date UTC> (restauration : GetVersionAtTimeAsync(clé, <ms>) …) ; copie brute d'avant migration : clé "premigration_<UserId>"` | durée du log |

Compteurs `MET_Debug "SaveHealth"` → `anomalies` :
- `migrated` : profils migrés.
- `migrationBackups` : copies écrites.
- `migrationBackupSkipped` : copies non écrites (trop grosses ou budget trop bas).
- `migrationBackupFailed` : écritures de copie ratées.

## 2. Avant de restaurer

1. Noter l'`UserId`, ce que le joueur a perdu et l'heure approximative de la perte.
2. Chercher dans les logs du serveur la ligne `[PlayerData] Profil <UserId>`, et noter la version, la date UTC et l'horodatage en ms.
3. **Le joueur doit être déconnecté.** Si `session` est présent et date de moins de 10 min, il joue encore : attendre. Sinon la restauration sera écrasée par sa prochaine sauvegarde. La transformation de la section 4 refuse ce cas.

## 3. Choisir la donnée à remettre (dans cet ordre)

1. **La copie `premigration_<UserId>`**, si la perte vient d'une migration. Vérifier dans la copie :
   - `fromSchema` et `toSchema` correspondent ;
   - `savedAt` correspond à la mise à jour ;
   - `record.data` est le profil d'avant.
2. **La version horaire.** Appeler `GetVersionAtTimeAsync("player_<UserId>", <ms>)` avec l'horodatage du journal. Toujours vérifier `data.schemaVersion` et `lastSavedAt` dans le résultat : si une autre écriture a eu lieu dans la même heure UTC, c'est elle qui est rendue.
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

-- c) Écriture : refusée si le joueur a une session de moins de 10 min.
store:UpdateAsync("player_" .. USER_ID, function(current)
	local s = type(current) == "table" and current.session or nil
	if type(s) == "table" and type(s.lockedAt) == "number" and os.time() - s.lockedAt < 600 then
		warn("joueur en jeu : restauration annulée")
		return nil
	end
	return { data = restored }, { USER_ID }
end)
```

Au chargement suivant, le jeu migre ce profil vers le schéma courant. Si c'est un ancien schéma, il réécrit aussi `premigration_<UserId>` avec ce même profil.

## 5. Après la restauration

- Demander au joueur de se reconnecter. Vérifier dans le journal la ligne `Profil <UserId> migré …` et ses valeurs, par exemple avec `MET_Debug` en `_DEV`.
- **Effacement** : quand la copie n'est plus utile (`expiresAt` dépassé), appeler `store:RemoveAsync("premigration_<UserId>")`. En production, c'est le créateur qui le fait.
- **Demande d'effacement (droit à l'oubli)** : le modèle de suppression doit viser les deux clés, `player_{UserId}` et `premigration_{UserId}`.

## 6. Test QA (store `_DEV`, Studio)

1. Profil de test au schéma courant, puis une partie (argent noté).
2. Simuler une migration, par exemple avec un profil d'un schéma plus ancien posé par la QA dans `_DEV`, puis Play. Attendus :
   - la ligne de journal, avec la date et la clé `premigration_` ;
   - `SaveHealth.anomalies.migrationBackups = 1`.
3. Restaurer avec la section 4 a). Attendu : le profil d'avant revient, puis il est remigré au chargement.
4. Restaurer avec la section 4 b), à l'horodatage du journal. Vérifier que `schemaVersion` est l'ancien, ou sinon noter que la version a été remplacée dans l'heure.
5. Essai de garde-fou : lancer la section 4 c) **pendant** un Play. Attendu : « joueur en jeu : restauration annulée », rien écrit.
6. **Toujours `SaveFail(false)` avant d'arrêter le Play.**
