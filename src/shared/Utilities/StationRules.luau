--!strict
-- StationRules : règle PURE d'ouverture de la station (piste reliée au téléski). Propriétaire : lead-luau-developer.
-- Point unique de calcul de « station ouverte » (GDD §5 : ouverte quand la piste est valide et reliée au
-- téléski). Appliquée par StationService ; utilisée aussi par SlopeRules / LiftRules (refus NotLinked) et par
-- l'aperçu client. Testée par tests/unit/Construction.spec et tests/unit/Track.spec.
-- Validité : SlopeService et LiftService valident chaque objet à la pose et au chargement (un objet présent dans
-- la station est valide) ; cette règle vérifie seulement la liaison : départ de piste (premier point, en haut) à
-- au plus Slope.StationReach de la gare amont, arrivée (dernier point, en bas) à au plus cette distance de la
-- gare aval. Distances À PLAT dans le plan local (studs = mètres x World.StudsPerMeter).

local Economy = require(script.Parent.Parent.Config.Economy)
local Station = require(script.Parent.Parent.Types.Station)
local World = require(script.Parent.Parent.Config.World)

-- Forme minimale d'un téléski pour la liaison (enregistrement serveur ou attributs d'un Model côté client).
export type LiftEnds = { bottom: Vector2, top: Vector2 }

local StationRules = {}

-- Distance maximale (studs) entre une extrémité de piste et la gare correspondante.
StationRules.ReachStuds = World.MetersToStuds(Economy.Slope.StationReach)

-- Écarts (studs) départ <-> gare amont et arrivée <-> gare aval. math.huge si le tracé a moins de 2 points.
function StationRules.LinkGaps(points: { Vector2 }, lift: LiftEnds): (number, number)
	if #points < 2 then
		return math.huge, math.huge
	end
	return (points[1] - lift.top).Magnitude, (points[#points] - lift.bottom).Magnitude
end

-- La piste (points de contrôle) est-elle reliée à ce téléski ?
function StationRules.IsLinked(points: { Vector2 }, lift: LiftEnds, reach: number?): boolean
	local limit = reach or StationRules.ReachStuds
	local startGap, endGap = StationRules.LinkGaps(points, lift)
	return startGap <= limit and endGap <= limit
end

-- Station ouverte : au moins une piste reliée à au moins un téléski.
function StationRules.IsOpen(station: Station.StationData, reach: number?): boolean
	for _, slope in station.slopes do
		for _, lift in station.lifts do
			if StationRules.IsLinked(slope.points, lift, reach) then
				return true
			end
		end
	end
	return false
end

-- Identifiants des pistes et téléskis VALIDES (reconstruits ou posés en jeu), par genre. nil pour un genre =
-- reconstruction de ce genre pas encore terminée.
export type ValidObjects = { Slope: { [number]: boolean }?, Lift: { [number]: boolean }? }

-- Corrections QA E4-01 et E4-02 (jalon 5) : ouverture NATURELLE de la station. Fermée tant que la reconstruction
-- des pistes ET des téléskis n'est pas terminée (barrière : aucune ouverture ni prime OpenStation calculée sur la
-- station brute relue du disque), puis ouverte seulement par une piste et un téléski valides (un objet gardé en
-- quarantaine, sans modèle, ne compte pas).
function StationRules.NaturalOpen(station: Station.StationData, valid: ValidObjects, reach: number?): boolean
	local slopeIds, liftIds = valid.Slope, valid.Lift
	if slopeIds == nil or liftIds == nil then
		return false
	end
	for _, slope in station.slopes do
		if slopeIds[slope.id] then
			for _, lift in station.lifts do
				if liftIds[lift.id] and StationRules.IsLinked(slope.points, lift, reach) then
					return true
				end
			end
		end
	end
	return false
end

return table.freeze(StationRules)
