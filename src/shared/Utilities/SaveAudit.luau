--!strict
-- SaveAudit : trace PURE d'un profil migré ou corrigé au chargement (version DataStore d'avant, compteurs) pour pouvoir le restaurer. Propriétaire : lead-luau-developer.
--
-- Relecture QA du 2026-12-11, SAV-04 points 1 et 2 (docs/reports/qa-sauvegarde-fable-2026-12-11.md) : un profil
-- migré ou assaini est réécrit par l'UpdateAsync même du chargement. La version DataStore LUE avant cette réécriture
-- (DataStoreKeyInfo.Version, 2e argument de la transformation) est journalisée, et chaque cas est compté
-- (PlayerDataService.GetAnomalies : "migrated", "correctedProfiles"), pour repérer un pic après une publication et
-- restaurer un joueur (GetVersionAsync sur cette version ; procédure SAV-04 point 3 à écrire, QA + Lead).
-- Aucune donnée personnelle : seulement l'UserId (déjà dans tous les journaux [PlayerData]) et des nombres.
--
-- R-01 (relecture du 2026-12-11, docs/reports/qa-relecture-correctifs-2026-12-11.md) : Roblox ne garde qu'UNE version par
-- clé et par heure UTC ; une écriture de migration faite dans la même heure que la version journalisée l'ÉCRASE. Donc :
-- - la date d'écriture de la version lue (DataStoreKeyInfo.UpdatedTime, ms) est journalisée : restauration par
--   GetVersionAtTimeAsync(clé, UpdatedTime) ou ListVersionsAsync ;
-- - pour une MIGRATION seulement, l'enregistrement brut d'avant est copié dans une clé séparée du même store (BackupKey,
--   donc `MET_PlayerData_DEV` en Studio et en test) : une écriture par migration, taille et budget vérifiés (Backup).
--   Procédure : docs/reports/procedure-restauration-joueur-2026-12-11.md.

local SaveAudit = {}

local VERSION_MAX = 64

-- Version lisible et bornée (une version DataStore est un court identifiant ; nil = clé neuve ou store en mémoire).
local function versionText(version: unknown): string
	if typeof(version) ~= "string" or #version == 0 then
		return "aucune (clé neuve)"
	end
	if #version > VERSION_MAX then
		return `"{string.sub(version, 1, VERSION_MAX)}..."`
	end
	return `"{version}"`
end

-- Date UTC lisible d'un horodatage DataStore (ms depuis 1970), ou nil si absent ou absurde.
function SaveAudit.UtcText(updatedTimeMs: unknown): string?
	if typeof(updatedTimeMs) ~= "number" or updatedTimeMs ~= updatedTimeMs or updatedTimeMs <= 0 then
		return nil
	end
	if updatedTimeMs == math.huge or updatedTimeMs > 32503680000000 then -- au-delà de l'an 3000 : absurde
		return nil
	end
	local t = os.date("!*t", math.floor(updatedTimeMs / 1000)) :: any -- table de date UTC (year, month, day, hour, min, sec)
	return string.format("%04d-%02d-%02dT%02d:%02d:%02dZ", t.year, t.month, t.day, t.hour, t.min, t.sec)
end

-- R-01 : clé de la copie brute d'avant migration (même store que le profil ; l'UserId est dans la clé, donc une demande
-- d'effacement RTBF peut la viser : modèle « premigration_{UserId} »). Une seule clé par joueur, réécrite à chaque
-- migration ; les versions remplacées expirent seules 30 jours après (règle Roblox du versionnage).
SaveAudit.BackupPrefix = "premigration_"
-- Taille maximale d'une copie (octets JSON) : 8 × le seuil d'anomalie du profil (32 Ko), très loin des 4 Mo d'une valeur
-- DataStore. Au-delà, la copie n'est pas écrite (journalisé) : la version horaire reste le seul recours.
SaveAudit.BackupMaxBytes = 256 * 1024
-- Budget d'écriture (UpdateAsync) gardé pour les sauvegardes : en dessous, la copie n'est pas écrite (journalisé).
SaveAudit.BackupBudgetReserve = 20
-- Durée de garde indicative (s) : DataStore n'a pas d'expiration automatique des clés ; `expiresAt` est écrit dans la
-- copie et la procédure de restauration l'ignore au-delà (effacement manuel : RemoveAsync de la clé).
SaveAudit.BackupKeepSeconds = 30 * 24 * 3600

function SaveAudit.BackupKey(userId: number): string
	return SaveAudit.BackupPrefix .. tostring(userId)
end

export type BackupDecision = "Write" | "NotMigrated" | "TooBig" | "NoBudget"

-- Faut-il écrire la copie d'avant migration ? `bytes` : taille JSON de la copie (nil si non codable) ; `budget` :
-- GetRequestBudgetForRequestType(UpdateAsync) (nil pour le store en mémoire : pas de budget).
function SaveAudit.BackupDecision(migratedFrom: number?, bytes: number?, budget: number?): BackupDecision
	if migratedFrom == nil then
		return "NotMigrated"
	end
	if typeof(bytes) ~= "number" or bytes ~= bytes or bytes > SaveAudit.BackupMaxBytes then
		return "TooBig"
	end
	if budget ~= nil and budget < SaveAudit.BackupBudgetReserve then
		return "NoBudget"
	end
	return "Write"
end

export type Backup = {
	userId: number,
	fromSchema: number,
	toSchema: number,
	savedAt: number, -- os.time() de la copie
	expiresAt: number, -- savedAt + BackupKeepSeconds (indicatif, voir plus haut)
	sourceVersion: string?, -- DataStoreKeyInfo.Version lue avant la migration
	sourceUpdatedTime: number?, -- DataStoreKeyInfo.UpdatedTime (ms) de cette version
	record: unknown, -- enregistrement BRUT d'avant migration ({ data, session }) tel que lu
}

-- Contenu de la copie (pur ; `record` doit être une copie indépendante prise AVANT la migration).
function SaveAudit.Backup(
	userId: number,
	record: unknown,
	fromSchema: number,
	toSchema: number,
	sourceVersion: string?,
	sourceUpdatedTime: number?,
	now: number
): Backup
	return {
		userId = userId,
		fromSchema = fromSchema,
		toSchema = toSchema,
		savedAt = now,
		expiresAt = now + SaveAudit.BackupKeepSeconds,
		sourceVersion = if typeof(sourceVersion) == "string" then string.sub(sourceVersion, 1, VERSION_MAX) else nil,
		sourceUpdatedTime = if SaveAudit.UtcText(sourceUpdatedTime) ~= nil then sourceUpdatedTime else nil,
		record = record,
	}
end

-- Ligne de journal et compteurs d'un chargement. `migratedFrom` : schéma d'origine si le profil a été migré ;
-- `corrected` : nombre de champs corrigés à l'assainissement. Renvoie (nil, {}) si rien n'a été réécrit d'office.
-- Compteurs : "migrated" (profil migré), "correctedProfiles" (profil avec au moins un champ corrigé).
-- R-01 : `updatedTime` (DataStoreKeyInfo.UpdatedTime, ms) et `backupKey` (copie d'avant migration) facultatifs.
function SaveAudit.LoadNote(
	userId: number,
	version: unknown,
	migratedFrom: number?,
	toVersion: number,
	corrected: number,
	updatedTime: number?,
	backupKey: string?
): (string?, { string })
	local counters: { string } = {}
	local parts: { string } = {}
	if migratedFrom ~= nil then
		table.insert(counters, "migrated")
		table.insert(parts, `migré du schéma v{migratedFrom} au v{toVersion}`)
	end
	if typeof(corrected) == "number" and corrected > 0 then
		table.insert(counters, "correctedProfiles")
		table.insert(parts, `{corrected} champ(s) corrigé(s)`)
	end
	if #parts == 0 then
		return nil, counters
	end
	local written = SaveAudit.UtcText(updatedTime)
	local restore = if written ~= nil
		then `écrite le {written} (restauration : GetVersionAtTimeAsync(clé, {math.floor(updatedTime :: number)}) ou `
			.. "ListVersionsAsync ; une écriture dans la même heure UTC remplace cette version)"
		else "(restauration : GetVersionAsync / ListVersionsAsync)"
	local copy = if typeof(backupKey) == "string" then ` ; copie brute d'avant migration : clé "{backupKey}"` else ""
	return `[PlayerData] Profil {userId} {table.concat(parts, ", ")} (réécrit au chargement) ; version DataStore `
		.. `d'avant : {versionText(version)} {restore}{copy}`,
		counters
end

return table.freeze(SaveAudit)
