--!strict
-- LightQuota : quotas de PointLight par genre dans une vallée (étapes, lampadaires, maisons, sapin, Mamie Jo, lanternes des plaques), compteurs purs utilisés par Controllers/VillageLifeController et testés dans tests/unit/LightingQa.spec. Propriétaire : lead-luau-developer.
--
-- Revue QA du 2026-12-09 (M2, docs/reports/perf-eclairage-arbre-lot2-2026-12-09.md) : le budget de 24 lumières par
-- vallée (DayLighting.Budget.MaxLightsPerValley, TechnicalArchitecture §6) n'était tenu que par les quotas du village ;
-- les lanternes des plaques (UI/PadGuide) s'y ajoutaient. Toutes les lumières passent désormais par ces quotas
-- (Config/Village.Life.LightQuota, somme = MaxLights) : un genre sans quota n'a droit à aucune lumière.
--
-- API :
--   LightQuota.Room(counts, quotas, kind): boolean  -- encore une place pour ce genre ?
--   LightQuota.Take(counts, quotas, kind): boolean  -- prend une place (false : quota plein, rien n'est compté)
--   LightQuota.Release(counts, kind)                -- rend une place (jamais sous 0)
--   LightQuota.Total(counts): number                -- places prises, tous genres
--   LightQuota.Sum(quotas): number                  -- somme des quotas (= plafond de la vallée)

export type Counts = { [string]: number }
export type Quotas = { [string]: number }

local LightQuota = {}

local function quotaOf(quotas: Quotas, kind: string): number
	local value = quotas[kind]
	if typeof(value) ~= "number" or value ~= value or value <= 0 then
		return 0
	end
	return math.floor(value)
end

function LightQuota.Room(counts: Counts, quotas: Quotas, kind: string): boolean
	return (counts[kind] or 0) < quotaOf(quotas, kind)
end

function LightQuota.Take(counts: Counts, quotas: Quotas, kind: string): boolean
	if not LightQuota.Room(counts, quotas, kind) then
		return false
	end
	counts[kind] = (counts[kind] or 0) + 1
	return true
end

function LightQuota.Release(counts: Counts, kind: string)
	counts[kind] = math.max(0, (counts[kind] or 0) - 1)
end

function LightQuota.Total(counts: Counts): number
	local total = 0
	for _, n in counts do
		total += n
	end
	return total
end

function LightQuota.Sum(quotas: Quotas): number
	local total = 0
	for kind in quotas do
		total += quotaOf(quotas, kind)
	end
	return total
end

return table.freeze(LightQuota)
