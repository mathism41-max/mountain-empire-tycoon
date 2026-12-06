--!strict
-- StationRules : règle PURE d'ouverture de la station (piste reliée au téléski). Propriétaire : lead-luau-developer.
-- Point unique de calcul de « station ouverte » (GDD §5 : ouverte quand la piste est valide et reliée au
-- téléski). Appliquée par StationService ; testée par tests/unit/Construction.spec.
-- Au jalon 3, aucune piste ni aucun téléski ne peut encore être posé : la station reste fermée sauf ouverture
-- forcée (Studio). SlopeService et LiftService (jalons suivants) valident leurs objets à la pose ; cette règle
-- vérifie seulement la liaison (départ de piste près de la gare amont, arrivée près de la gare aval).

local Economy = require(script.Parent.Parent.Config.Economy)
local Station = require(script.Parent.Parent.Types.Station)
local World = require(script.Parent.Parent.Config.World)

local StationRules = {}

-- Distance maximale (studs) entre une extrémité de piste et la gare correspondante.
StationRules.ReachStuds = Economy.Slope.StationReach * World.StudsPerMeter

local function slopeLinkedToLift(slope: Station.SlopeRecord, lift: Station.LiftRecord, reach: number): boolean
	local points = slope.points
	if #points < 2 then
		return false
	end
	local start, finish = points[1], points[#points]
	return (start - lift.top).Magnitude <= reach and (finish - lift.bottom).Magnitude <= reach
end

-- Station ouverte : au moins une piste dont le départ est à <= reach de la gare amont d'un téléski et
-- l'arrivée à <= reach de sa gare aval.
function StationRules.IsOpen(station: Station.StationData, reach: number?): boolean
	local limit = reach or StationRules.ReachStuds
	for _, slope in station.slopes do
		for _, lift in station.lifts do
			if slopeLinkedToLift(slope, lift, limit) then
				return true
			end
		end
	end
	return false
end

return table.freeze(StationRules)
