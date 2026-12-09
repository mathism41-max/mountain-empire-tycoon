--!strict
-- QuarterRules : règles PURES des maisons des quartiers de renommée (DEC-098 §9 bis, point 6.6) : maisons ouvertes d'un plan à un palier, nom du modèle importé (proche / lointain), bascule de version vers 60 m, cadence de la sortie de la neige. Aucun service ni Instance. Propriétaire : lead-luau-developer.
--
-- Modèles (fiche docs/reports/import-quarter-houses-2026-12-09.md) : ReplicatedStorage.MET_Assets.Village.Quarters.
-- MET_Village_Quarter<palier>_<A|B> (proche) et ..._Far (lointain), pivot au sol. Variante d'un plan : "Q6_B".
--
-- API :
--   QuarterRules.Houses(spec, tier): { House }       -- maisons des quartiers de palier <= tier (studs), plan `spec`
--   QuarterRules.AssetName(variant, far): string?    -- "Q6_B", false -> "MET_Village_Quarter6_B"
--   QuarterRules.WantFar(distanceStuds, wasFar): boolean
--   QuarterRules.Rise(index, count): (number delay, number duration)   -- sortie de la i-ième maison d'un quartier

local StationModels = require(script.Parent.Parent.Types.StationModels)

type StationModelSpec = StationModels.StationModelSpec

export type House = {
	key: string, -- "<ordre du plan>:<id>" : identité (changer de plan refait tout)
	id: string,
	tier: number,
	x: number, -- STUDS, repère local de la vallée
	z: number,
	rot: number, -- cran
	variant: string,
}

local S = StationModels.StudsPerMeter
local RISE_EACH = 0.6 -- s : une maison sort de la neige

local QuarterRules = {}

function QuarterRules.Houses(spec: StationModelSpec, tier: number): { House }
	local out: { House } = {}
	for _, quarter in spec.quarters do
		if quarter.tier <= tier then
			for _, house in quarter.houses do
				table.insert(out, {
					key = `{spec.order}:{house.id}`,
					id = house.id,
					tier = quarter.tier,
					x = house.x * S,
					z = house.z * S,
					rot = house.rot,
					variant = house.variant,
				})
			end
		end
	end
	return out
end

function QuarterRules.AssetName(variant: string, far: boolean): string?
	local tier, letter = string.match(variant, "^Q(%d+)_(%u)$")
	if tier == nil or letter == nil then
		return nil
	end
	return `MET_Village_Quarter{tier}_{letter}` .. (if far then "_Far" else "")
end

-- Version lointaine au-delà de QuarterLodMeters (+ hystérésis), proche en deçà (- hystérésis) : pas de clignotement.
function QuarterRules.WantFar(distanceStuds: number, wasFar: boolean): boolean
	local edge = StationModels.QuarterLodMeters * S
	local band = StationModels.QuarterLodHysteresisMeters * S
	if wasFar then
		return distanceStuds > edge - band
	end
	return distanceStuds > edge + band
end

-- Les `count` maisons d'un quartier sortent l'une après l'autre ; la dernière est debout à QuarterRiseSeconds.
function QuarterRules.Rise(index: number, count: number): (number, number)
	local total = StationModels.QuarterRiseSeconds
	local duration = math.min(RISE_EACH, total)
	if count <= 1 then
		return 0, duration
	end
	local step = (total - duration) / (count - 1)
	return (math.clamp(index, 1, count) - 1) * step, duration
end

return table.freeze(QuarterRules)
