--!strict
-- SaveAudit : trace PURE d'un profil migré ou corrigé au chargement (version DataStore d'avant, compteurs) pour pouvoir le restaurer. Propriétaire : lead-luau-developer.
--
-- Relecture QA du 2026-12-11, SAV-04 points 1 et 2 (docs/reports/qa-sauvegarde-fable-2026-12-11.md) : un profil
-- migré ou assaini est réécrit par l'UpdateAsync même du chargement. La version DataStore LUE avant cette réécriture
-- (DataStoreKeyInfo.Version, 2e argument de la transformation) est journalisée, et chaque cas est compté
-- (PlayerDataService.GetAnomalies : "migrated", "correctedProfiles"), pour repérer un pic après une publication et
-- restaurer un joueur (GetVersionAsync sur cette version ; procédure SAV-04 point 3 à écrire, QA + Lead).
-- Aucune donnée personnelle : seulement l'UserId (déjà dans tous les journaux [PlayerData]) et des nombres.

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

-- Ligne de journal et compteurs d'un chargement. `migratedFrom` : schéma d'origine si le profil a été migré ;
-- `corrected` : nombre de champs corrigés à l'assainissement. Renvoie (nil, {}) si rien n'a été réécrit d'office.
-- Compteurs : "migrated" (profil migré), "correctedProfiles" (profil avec au moins un champ corrigé).
function SaveAudit.LoadNote(
	userId: number,
	version: unknown,
	migratedFrom: number?,
	toVersion: number,
	corrected: number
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
	return `[PlayerData] Profil {userId} {table.concat(parts, ", ")} (réécrit au chargement) ; version DataStore `
		.. `d'avant : {versionText(version)} (restauration : GetVersionAsync)`,
		counters
end

return table.freeze(SaveAudit)
