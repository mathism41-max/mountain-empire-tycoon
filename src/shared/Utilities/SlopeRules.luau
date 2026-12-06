--!strict
-- SlopeRules : règles PURES de la piste (points de contrôle, zone, terrain, descente, longueur, couleur, liaison, portée, prix). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : la hauteur du terrain est INJECTÉE (heightAt), ce qui rend tout testable hors
-- Studio (tests/unit/Track.spec). Le serveur (SlopeService) DÉCIDE avec ces règles et le rayon vertical de
-- ValleyService ; le client (BuildController) les applique au même terrain pour l'aperçu (indicatif).
-- GDD v1.1 §5 : 3 à 10 points dans le couloir de piste, chaque tronçon descend, 150 à 400 m, départ à <= 30 m
-- de la gare amont et arrivée à <= 30 m de la gare aval (si le téléski existe), prix 40 € + 0,10 €/m (arrondi
-- au mètre supérieur), couleur selon la pente moyenne (verte < 15 %, bleue 15-25 %, rouge 25-40 %, noire > 40 %).
-- Unités : coordonnées en studs (plan local de la vallée) ; longueurs de jeu en mètres (Config/World).
-- docs/TechnicalArchitecture.md §3 et §8 quater.

local BuildGeometry = require(script.Parent.BuildGeometry)
local ConstructionRules = require(script.Parent.ConstructionRules)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyRules = require(script.Parent.EconomyRules)
local Limits = require(script.Parent.Parent.Config.Limits)
local Station = require(script.Parent.Parent.Types.Station)
local StationRules = require(script.Parent.StationRules)
local World = require(script.Parent.Parent.Config.World)

type Zone = BuildGeometry.Zone
type ActionError = Station.ActionError
type Difficulty = Station.Difficulty

-- Hauteur du terrain (studs, origine commune quelconque) sous un point local ; nil = pas de terrain.
export type HeightFn = (Vector2) -> number?

export type SlopeMetrics = {
	points: { Vector2 }, -- points de contrôle (arrondis au demi-stud), du départ (haut) à l'arrivée (bas)
	pointHeights: { number }, -- hauteur de chaque point de contrôle
	samples: { Vector2 }, -- échantillons du tracé (pas World.TrackSampleStep), points de contrôle compris
	heights: { number }, -- hauteur de chaque échantillon
	lengthMeters: number, -- longueur 3D le long du terrain échantillonné
	horizontalMeters: number, -- longueur à plat
	dropMeters: number, -- dénivelé départ - arrivée
	averageGradient: number, -- dropMeters / horizontalMeters (fraction, 0.15 = 15 %)
	maxGradient: number, -- pente moyenne du tronçon le plus raide (fraction)
	difficulty: Difficulty, -- selon averageGradient
	descending: boolean, -- chaque tronçon descend d'au moins World.SlopeMinSegmentDrop
	cost: number, -- centimes (EconomyRules.SlopeCost)
}

export type SlopeContext = {
	zones: { Zone }, -- zones "Slope" de la vallée du joueur
	slopeCount: number, -- pistes déjà posées dans SA station
	lifts: { StationRules.LiftEnds }, -- téléskis déjà posés (liaison exigée s'il y en a)
	heightAt: HeightFn,
	balance: number?, -- solde en centimes ; nil = fonds non vérifiés
	checkReach: boolean?, -- E3-06 : vérifier la portée depuis reachFrom (nil = hors de portée)
	reachFrom: Vector2?,
}

local SLOPE = Economy.Slope

local SlopeRules = {}

-- Bornes de jeu en studs (affichage et tests).
SlopeRules.MinLengthMeters = SLOPE.MinLength
SlopeRules.MaxLengthMeters = SLOPE.MaxLength

local function isFiniteIn(value: unknown, limit: number): boolean
	return typeof(value) == "number" and value == value and value >= -limit and value <= limit
end

-- Couleur d'une piste selon sa pente moyenne (fraction).
function SlopeRules.DifficultyOf(averageGradient: number): Difficulty
	if averageGradient >= SLOPE.BlackGradient then
		return "Black"
	elseif averageGradient >= SLOPE.RedGradient then
		return "Red"
	elseif averageGradient >= SLOPE.BlueGradient then
		return "Blue"
	end
	return "Green"
end

-- Liste de points -> tableau plat { x1, z1, x2, z2, ... } (charge de la Remote SlopePlace).
function SlopeRules.ToFlat(points: { Vector2 }): { number }
	local flat: { number } = {}
	for _, point in points do
		table.insert(flat, point.X)
		table.insert(flat, point.Y)
	end
	return flat
end

-- Tracé bien formé : liste de points (déjà décodée) dont le nombre est dans [minPoints, MaxPoints], chaque point
-- fini dans ±CoordinateLimit, chaque tronçon d'au moins World.TrackMinSegment studs à plat.
local function wellFormed(points: { Vector2 }, minPoints: number): boolean
	if #points < minPoints or #points > SLOPE.MaxPoints or #points > Limits.MaxSlopePoints then
		return false
	end
	for index, point in points do
		if not isFiniteIn(point.X, Limits.CoordinateLimit) or not isFiniteIn(point.Y, Limits.CoordinateLimit) then
			return false
		end
		if index > 1 and (point - points[index - 1]).Magnitude < World.TrackMinSegment then
			return false
		end
	end
	return true
end

-- Décode un tableau plat venant du client (ou de MET_Debug). Renvoie les points arrondis au demi-stud (ce que
-- la sauvegarde gardera), ou nil si la forme est invalide (type, parité, nombre de points, NaN, bornes,
-- points confondus).
function SlopeRules.ParsePoints(flat: unknown): { Vector2 }?
	if typeof(flat) ~= "table" then
		return nil
	end
	local list = flat :: { [any]: any }
	local count = #list
	if count % 2 ~= 0 or count < SLOPE.MinPoints * 2 or count > SLOPE.MaxPoints * 2 then
		return nil
	end
	local points: { Vector2 } = {}
	for index = 1, count, 2 do
		local x, z = list[index], list[index + 1]
		if not isFiniteIn(x, Limits.CoordinateLimit) or not isFiniteIn(z, Limits.CoordinateLimit) then
			return nil
		end
		table.insert(points, BuildGeometry.SnapPoint(Vector2.new(x, z)))
	end
	if not wellFormed(points, SLOPE.MinPoints) then
		return nil
	end
	return points
end

-- Longueur À PLAT du tracé (somme des tronçons, mètres), sans échantillonnage ni terrain.
function SlopeRules.FlatLengthMeters(points: { Vector2 }): number
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
	end
	return World.StudsToMeters(total)
end

-- Tous les échantillons du tracé sont-ils dans les zones "Slope" ?
function SlopeRules.InZone(zones: { Zone }, points: { Vector2 }): boolean
	local samples = BuildGeometry.SamplePath(points, World.TrackSampleStep)
	return BuildGeometry.AllInZones(zones, samples)
end

-- Mesure un tracé (au moins 2 points) sur le terrain. nil si le terrain manque sous un échantillon.
function SlopeRules.Measure(points: { Vector2 }, heightAt: HeightFn): SlopeMetrics?
	if #points < 2 then
		return nil
	end
	local samples, controlIndex = BuildGeometry.SamplePath(points, World.TrackSampleStep)
	local heights: { number } = {}
	for index, sample in samples do
		local height = heightAt(sample)
		if height == nil or height ~= height then
			return nil
		end
		heights[index] = height
	end
	local length, horizontal = 0, 0
	for index = 2, #samples do
		local flat = (samples[index] - samples[index - 1]).Magnitude
		local rise = heights[index] - heights[index - 1]
		length += math.sqrt(flat * flat + rise * rise)
	end
	local pointHeights: { number } = {}
	local descending = true
	local maxGradient = 0
	for index, sampleIndex in controlIndex do
		pointHeights[index] = heights[sampleIndex]
	end
	for index = 2, #points do
		local flat = (points[index] - points[index - 1]).Magnitude
		local drop = pointHeights[index - 1] - pointHeights[index]
		horizontal += flat
		if drop < World.SlopeMinSegmentDrop then
			descending = false
		end
		if flat > 0 then
			maxGradient = math.max(maxGradient, drop / flat)
		end
	end
	local dropStuds = pointHeights[1] - pointHeights[#points]
	local averageGradient = if horizontal > 0 then dropStuds / horizontal else 0
	local lengthMeters = World.StudsToMeters(length)
	return {
		points = points,
		pointHeights = pointHeights,
		samples = samples,
		heights = heights,
		lengthMeters = lengthMeters,
		horizontalMeters = World.StudsToMeters(horizontal),
		dropMeters = World.StudsToMeters(dropStuds),
		averageGradient = averageGradient,
		maxGradient = maxGradient,
		difficulty = SlopeRules.DifficultyOf(averageGradient),
		descending = descending,
		cost = EconomyRules.SlopeCost(lengthMeters),
	}
end

-- Contrôle d'un tracé décodé, dans l'ordre : Invalid, Cap, OutOfZone (couloir puis terrain), NotDownhill,
-- TooShort / TooLong, NotLinked (si un téléski existe), TooFar (si demandé), Funds.
-- `final = false` (aperçu client pendant le tracé) : 2 points suffisent, et ni TooShort, ni NotLinked, ni Funds
-- ne sont vérifiés (le tracé n'est pas fini) ; TooLong l'est (ajouter un point ne raccourcit pas la piste).
-- Renvoie (accepté, refus, métriques si mesurées, prix en centimes si mesuré).
function SlopeRules.Evaluate(
	context: SlopeContext,
	points: { Vector2 },
	final: boolean
): (boolean, ActionError?, SlopeMetrics?, number?)
	if not wellFormed(points, if final then SLOPE.MinPoints else 2) then
		return false, "Invalid", nil, nil
	end
	if final and context.slopeCount >= Limits.MaxSlopes then
		return false, "Cap", nil, nil
	end
	-- Remarque QA jalon 4 (performance) : la longueur 3D est toujours >= la longueur à plat ; un tracé trop long
	-- à plat est refusé avant l'échantillonnage et les rayons (zigzag hostile aux coins de ±4096).
	if SlopeRules.FlatLengthMeters(points) > SLOPE.MaxLength then
		return false, "TooLong", nil, nil
	end
	if not SlopeRules.InZone(context.zones, points) then
		return false, "OutOfZone", nil, nil
	end
	local metrics = SlopeRules.Measure(points, context.heightAt)
	if metrics == nil then
		return false, "OutOfZone", nil, nil
	end
	local cost = metrics.cost
	if not metrics.descending then
		return false, "NotDownhill", metrics, cost
	end
	if metrics.lengthMeters > SLOPE.MaxLength then
		return false, "TooLong", metrics, cost
	end
	if final and metrics.lengthMeters < SLOPE.MinLength then
		return false, "TooShort", metrics, cost
	end
	if final and #context.lifts > 0 then
		local linked = false
		for _, lift in context.lifts do
			if StationRules.IsLinked(points, lift) then
				linked = true
				break
			end
		end
		if not linked then
			return false, "NotLinked", metrics, cost
		end
	end
	if context.checkReach and not ConstructionRules.WithinReach(context.reachFrom, points) then
		return false, "TooFar", metrics, cost
	end
	if final and context.balance ~= nil and cost > context.balance then
		return false, "Funds", metrics, cost
	end
	return true, nil, metrics, cost
end

-- Contrôle complet d'une intention SlopePlace (tableau plat venant du client) : ParsePoints puis Evaluate final.
function SlopeRules.Check(context: SlopeContext, flat: unknown): (boolean, ActionError?, SlopeMetrics?, number?)
	local points = SlopeRules.ParsePoints(flat)
	if points == nil then
		return false, "Invalid", nil, nil
	end
	return SlopeRules.Evaluate(context, points, true)
end

return table.freeze(SlopeRules)
