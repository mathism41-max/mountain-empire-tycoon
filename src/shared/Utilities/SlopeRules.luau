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
	-- Client seulement (AutoRoute, §8 sexies) : zones "Lift", pour garder une piste reliable au futur téléski.
	-- Ignoré par Evaluate (le serveur ne le fournit pas).
	liftZones: { Zone }?,
	-- Alpha, lot 2 (Utilities/DomainRules ; nil = prototype, plafond Limits.MaxSlopes) :
	maxSlopes: number?, -- plafond de pistes de SA station (DomainRules.MaxSlopes / RebuildMaxSlopes)
	unlockRefusal: ActionError?, -- refus de plafond ou de déblocage (DomainRules.SlopeRefusal), rendu à la place de Cap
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

-- Contrôle d'un tracé décodé, dans l'ordre : Invalid, Cap (ou unlockRefusal : Locked, lot 2), OutOfZone (couloir puis terrain), NotDownhill,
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
	if final and context.unlockRefusal ~= nil then
		return false, context.unlockRefusal, nil, nil
	end
	if final and context.slopeCount >= (context.maxSlopes or Limits.MaxSlopes) then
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

-- ===== Tracé automatique (guide de prise en main, CLIENT seulement ; docs/TechnicalArchitecture.md §8 sexies) =====
-- Le joueur pose le départ et l'arrivée ; le client calcule 1 à 3 points intermédiaires et corrige le tracé au
-- lieu d'afficher un refus : extrémités ramenées dans le couloir (marge AutoMargin), départ et arrivée inversés si
-- le départ est plus bas, liaison au téléski existant (extrémités ramenées à <= StationReach - 3 m des gares),
-- longueur ajustée dans [MinLength, MaxLength] (arrivée prolongée vers le bas ou départ remonté, ou arrivée
-- rapprochée), puis courbe douce et nombre de points essayés jusqu'à un tracé accepté par Evaluate(final). Le
-- SERVEUR revalide tout (SlopePlace) : ce calcul ne fait que proposer des points.

-- Marges et pas en MÈTRES de jeu convertis en studs (World.MetersToStuds) : le tracé automatique se comporte de la
-- même façon à toute échelle (phase 3, §8 nonies ; valeurs identiques à l'échelle 1).
local toStuds = World.MetersToStuds
SlopeRules.AutoMargin = toStuds(2) -- marge à l'intérieur du couloir pour les points calculés
SlopeRules.LiftStationMargin = toStuds(2) -- marge des gares conseillées dans le couloir de remontée (LiftRules.Suggest)
local AUTO_LINK_MARGIN = toStuds(1) -- sous StationReach pour la liaison au téléski existant
-- Sans téléski : extrémités à au plus ReachStuds - 4 m du couloir de remontée (rétréci de LiftStationMargin), pour
-- que le téléski conseillé puisse ensuite être relié (sinon la piste bloquerait l'ouverture).
local AUTO_LINKABLE_MARGIN = toStuds(4)
local AUTO_STEP = toStuds(8) -- pas de prolongement / raccourcissement
local AUTO_MAX_STEPS = 80
local AUTO_SHORT_SLACK = toStuds(12) -- au-dessus de MinLength (la corde est plus courte que le tracé sur le relief)
local AUTO_LONG_SLACK = toStuds(25) -- sous MaxLength (le tracé courbé est plus long que la corde)
local AUTO_LIFT_SLACK = toStuds(15) -- sous Lift.MaxLength (gares décalées latéralement des extrémités)
local AUTO_BEND_MAX = toStuds(18) -- écart latéral maximal des points intermédiaires (courbe en S douce)
local AUTO_BEND_RATIO = 0.08

local function insideShrunk(zones: { Zone }, p: Vector2): boolean
	local closest = BuildGeometry.ClosestPointInZones(zones, p, SlopeRules.AutoMargin)
	return closest ~= nil and (closest - p).Magnitude < 0.75
end

local function chordLength(heightAt: HeightFn, a: Vector2, b: Vector2): number?
	local ha, hb = heightAt(a), heightAt(b)
	if ha == nil or hb == nil then
		return nil
	end
	local flat = (b - a).Magnitude
	return math.sqrt(flat * flat + (ha - hb) * (ha - hb))
end

-- Point du couloir à <= reach du point d'ancrage (gare), le plus proche de `from`. nil si impossible.
local function linkPoint(zones: { Zone }, anchor: Vector2, from: Vector2, reach: number): Vector2?
	local offset = from - anchor
	local wanted = if offset.Magnitude > 1e-6 then anchor + offset.Unit * reach else anchor
	local candidate = BuildGeometry.ClosestPointInZones(zones, wanted, SlopeRules.AutoMargin)
	if candidate and (candidate - anchor).Magnitude <= reach then
		return candidate
	end
	local nearest = BuildGeometry.ClosestPointInZones(zones, anchor, SlopeRules.AutoMargin)
	if nearest and (nearest - anchor).Magnitude <= reach then
		return nearest
	end
	return nil
end

-- Ajuste la longueur de la corde départ -> arrivée : prolonge l'arrivée (ou remonte le départ) si trop court,
-- rapproche l'arrivée si trop long. Renvoie (départ, arrivée, modifié ?).
local function fitLength(context: SlopeContext, a: Vector2, b: Vector2): (Vector2, Vector2, boolean)
	local heightAt = context.heightAt
	local minStuds = World.MetersToStuds(SLOPE.MinLength) + AUTO_SHORT_SLACK
	local maxStuds = World.MetersToStuds(SLOPE.MaxLength) - AUTO_LONG_SLACK
	local liftZones = context.liftZones
	if liftZones and #liftZones > 0 then
		-- Le téléski conseillé relie les deux extrémités : sa longueur suit la corde et doit rester <= Lift.MaxLength.
		maxStuds = math.min(maxStuds, World.MetersToStuds(Economy.Lift.MaxLength) - AUTO_LIFT_SLACK)
	end
	local axis = b - a
	if axis.Magnitude < 1 then
		return a, b, false
	end
	local dir = axis.Unit
	local changed = false
	local function usable(p: Vector2): boolean
		return insideShrunk(context.zones, p) and heightAt(p) ~= nil
	end
	for _ = 1, AUTO_MAX_STEPS do
		local length = chordLength(heightAt, a, b)
		if length == nil or length >= minStuds then
			break
		end
		local nextB = BuildGeometry.SnapPoint(b + dir * AUTO_STEP)
		local nextA = BuildGeometry.SnapPoint(a - dir * AUTO_STEP)
		if usable(nextB) then
			b = nextB
		elseif usable(nextA) then
			a = nextA
		else
			break
		end
		changed = true
	end
	for _ = 1, AUTO_MAX_STEPS do
		local length = chordLength(heightAt, a, b)
		if length == nil or length <= maxStuds or (b - a).Magnitude <= AUTO_STEP * 2 then
			break
		end
		b = BuildGeometry.SnapPoint(b - dir * AUTO_STEP)
		changed = true
	end
	return a, b, changed
end

-- Points intermédiaires régulièrement répartis sur la corde, légèrement décalés de part et d'autre (bend).
local function buildRoute(zones: { Zone }, a: Vector2, b: Vector2, count: number, bend: boolean): { Vector2 }
	local axis = b - a
	local normal = if axis.Magnitude > 1e-6 then Vector2.new(-axis.Y, axis.X).Unit else Vector2.zero
	local amplitude = if bend then math.min(AUTO_BEND_MAX, axis.Magnitude * AUTO_BEND_RATIO) else 0
	local points: { Vector2 } = { a }
	for k = 1, count do
		local side = if k % 2 == 1 then 1 else -1
		local p = a + axis * (k / (count + 1)) + normal * (amplitude * side)
		table.insert(
			points,
			BuildGeometry.ClosestPointInZones(zones, p, SlopeRules.AutoMargin) or BuildGeometry.SnapPoint(p)
		)
	end
	table.insert(points, b)
	return points
end

-- Tracé automatique entre un départ et une arrivée choisis par le joueur. Renvoie (points, refus, corrigé) :
-- points non nil et refus nil = tracé accepté par Evaluate(final) ; points non nil et refus = tracé géométrique
-- valable mais refusé pour une raison que la géométrie ne corrige pas (Funds, TooFar, Cap, Locked) ; points nil = aucun
-- tracé trouvé (refus du dernier essai). `corrigé` = les extrémités ont été déplacées (message au joueur).
function SlopeRules.AutoRoute(
	context: SlopeContext,
	start: Vector2,
	finish: Vector2
): ({ Vector2 }?, ActionError?, boolean)
	local zones = context.zones
	local a = BuildGeometry.ClosestPointInZones(zones, start, SlopeRules.AutoMargin)
	local b = BuildGeometry.ClosestPointInZones(zones, finish, SlopeRules.AutoMargin)
	if a == nil or b == nil then
		return nil, "OutOfZone", false
	end
	local corrected = not BuildGeometry.PointInAnyZone(zones, start) or not BuildGeometry.PointInAnyZone(zones, finish)
	local ha, hb = context.heightAt(a), context.heightAt(b)
	if ha == nil or hb == nil then
		return nil, "OutOfZone", corrected
	end
	if hb > ha then
		a, b = b, a
		corrected = true
	end
	local lift = context.lifts[1]
	if lift then
		local reach = StationRules.ReachStuds - AUTO_LINK_MARGIN
		if (a - lift.top).Magnitude > reach then
			local linked = linkPoint(zones, lift.top, a, reach)
			if linked == nil then
				return nil, "NotLinked", corrected
			end
			a, corrected = linked, true
		end
		if (b - lift.bottom).Magnitude > reach then
			local linked = linkPoint(zones, lift.bottom, b, reach)
			if linked == nil then
				return nil, "NotLinked", corrected
			end
			b, corrected = linked, true
		end
	else
		local liftZones = context.liftZones
		local function linkable(p: Vector2): Vector2
			if liftZones == nil or #liftZones == 0 then
				return p
			end
			local station = BuildGeometry.ClosestPointInZones(liftZones, p, SlopeRules.LiftStationMargin)
			local reach = StationRules.ReachStuds - AUTO_LINKABLE_MARGIN
			if station == nil or (p - station).Magnitude <= reach then
				return p
			end
			local moved = linkPoint(zones, station, p, reach)
			if moved then
				corrected = true
				return moved
			end
			return p
		end
		a, b = linkable(a), linkable(b)
		local changed
		a, b, changed = fitLength(context, a, b)
		corrected = corrected or changed
		a, b = linkable(a), linkable(b)
		-- Le prolongement a pu remonter l'arrivée (départ et arrivée sur le plat) : remettre le haut en premier.
		local newA, newB = context.heightAt(a), context.heightAt(b)
		if newA and newB and newB > newA then
			a, b = b, a
			corrected = true
		end
	end
	local lastRefusal: ActionError? = "Invalid"
	for _, bend in { true, false } do
		for count = 3, 1, -1 do
			local points = buildRoute(zones, a, b, count, bend)
			local ok, refusal = SlopeRules.Evaluate(context, points, true)
			if ok then
				return points, nil, corrected
			end
			if refusal == "Funds" or refusal == "TooFar" or refusal == "Cap" or refusal == "Locked" then
				return points, refusal, corrected
			end
			lastRefusal = refusal
		end
	end
	return nil, lastRefusal, corrected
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
