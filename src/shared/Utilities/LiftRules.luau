--!strict
-- LiftRules : règles PURES du téléski (2 gares en ligne droite, zone, terrain, sens de montée, longueur, liaison à la piste, portée, prix, pylônes). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : hauteur du terrain INJECTÉE (heightAt), testable hors Studio (tests/unit/Track.spec).
-- Le serveur (LiftService) décide ; le client (BuildController) applique les mêmes règles pour l'aperçu.
-- GDD v1.1 §5 : ligne droite dans le couloir de remontée, 150 à 350 m, pylônes tous les ~40 m, 100 €. Si une
-- piste existe déjà, le téléski doit lui être relié (départ de piste <= 30 m de la gare amont, arrivée <= 30 m
-- de la gare aval). Le joueur pose d'abord la gare aval (en bas) puis la gare amont : si elles sont inversées,
-- le serveur les remet dans le bon sens (allowSwap) ; un téléski sur le plat (dénivelé < World.LiftMinRise) est
-- refusé (NotDownhill). Longueur = distance 3D entre les deux gares posées sur le terrain.
-- Alpha, lot 2 (spec §3 A1, Utilities/DomainRules) : genre de remontée (context.kind, "TBar" par défaut) : prix et
-- longueurs du genre (DomainRules.LiftSpec ; télésiège 1 200 €, 150-400 m) ; plafond et déblocage calculés par
-- l'appelant (context.maxLifts, context.unlockRefusal) ; deux remontées trop proches (context.others, lignes à moins
-- de MinSeparation) : "Overlap". Sans ces champs : comportement du prototype, inchangé.

local BuildGeometry = require(script.Parent.BuildGeometry)
local ConstructionRules = require(script.Parent.ConstructionRules)
local DomainRules = require(script.Parent.DomainRules)
local Economy = require(script.Parent.Parent.Config.Economy)
local Limits = require(script.Parent.Parent.Config.Limits)
local Station = require(script.Parent.Parent.Types.Station)
local StationRules = require(script.Parent.StationRules)
local World = require(script.Parent.Parent.Config.World)

type Zone = BuildGeometry.Zone
type ActionError = Station.ActionError

export type HeightFn = (Vector2) -> number?

export type LiftMetrics = {
	bottom: Vector2, -- gare aval retenue (arrondie au demi-stud), après inversion éventuelle
	top: Vector2, -- gare amont retenue
	bottomHeight: number,
	topHeight: number,
	swapped: boolean, -- les gares envoyées étaient inversées
	lengthMeters: number, -- distance 3D entre les gares
	riseMeters: number, -- dénivelé
	pylons: { Vector2 }, -- positions des pylônes intermédiaires (plan local)
	cost: number, -- centimes (prix de pose : DomainRules.LiftPlaceCost ; drapeau éteint Economy.Lift.Cost, EconomyAlpha.Chair.Cost)
	kind: string, -- genre mesuré ("TBar" | "Chair")
}

export type LiftContext = {
	zones: { Zone }, -- zones "Lift" de la vallée du joueur
	liftCount: number, -- téléskis déjà posés dans SA station
	slopes: { { points: { Vector2 } } }, -- pistes déjà posées (liaison exigée s'il y en a)
	heightAt: HeightFn,
	balance: number?,
	allowSwap: boolean?, -- inverser des gares envoyées dans le mauvais ordre (pose) ; false au chargement
	checkReach: boolean?, -- E3-06
	reachFrom: Vector2?,
	-- Alpha, lot 2 (nil = prototype : téléski, plafond Limits.MaxLifts, aucune séparation vérifiée) :
	kind: string?, -- genre de remontée ("TBar" | "Chair")
	maxLifts: number?, -- plafond de remontées de SA station (DomainRules.MaxLifts / RebuildMaxLifts)
	unlockRefusal: ActionError?, -- refus de plafond ou de déblocage (DomainRules.LiftRefusal), rendu à la place de Cap
	others: { { bottom: Vector2, top: Vector2 } }?, -- autres remontées (séparation : refus "Overlap")
	-- DEC-178 : une remontée du même genre existe déjà (DomainRules.HasLiftOfKind) : prix de pose d'avant, pas l'échelle.
	secondary: boolean?,
}

local LIFT = Economy.Lift

local LiftRules = {}

-- Distance minimale (studs) entre deux lignes de remontée (gares et câbles ne se touchent pas : socle du télésiège
-- 16 studs + 4 de marge).
LiftRules.MinSeparation = World.MetersToStuds(8)

-- Distance (studs) entre deux segments du plan (0 s'ils se coupent).
function LiftRules.SegmentDistance(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2): number
	local function cross(o: Vector2, p: Vector2, q: Vector2): number
		return (p.X - o.X) * (q.Y - o.Y) - (p.Y - o.Y) * (q.X - o.X)
	end
	local d1, d2 = cross(b1, b2, a1), cross(b1, b2, a2)
	local d3, d4 = cross(a1, a2, b1), cross(a1, a2, b2)
	if ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0)) then
		return 0
	end
	local function pointToSegment(p: Vector2, s1: Vector2, s2: Vector2): number
		local span = s2 - s1
		local lengthSquared = span:Dot(span)
		if lengthSquared < 1e-12 then
			return (p - s1).Magnitude
		end
		local t = math.clamp((p - s1):Dot(span) / lengthSquared, 0, 1)
		return (p - (s1 + span * t)).Magnitude
	end
	return math.min(
		pointToSegment(a1, b1, b2),
		pointToSegment(a2, b1, b2),
		pointToSegment(b1, a1, a2),
		pointToSegment(b2, a1, a2)
	)
end

-- Une ligne trop proche d'une autre remontée ?
function LiftRules.TooClose(bottom: Vector2, top: Vector2, others: { { bottom: Vector2, top: Vector2 } }?): boolean
	for _, other in others or {} do
		if LiftRules.SegmentDistance(bottom, top, other.bottom, other.top) < LiftRules.MinSeparation then
			return true
		end
	end
	return false
end

local function isFiniteIn(value: unknown, limit: number): boolean
	return typeof(value) == "number" and value == value and value >= -limit and value <= limit
end

-- Pylônes intermédiaires régulièrement espacés d'environ Lift.PylonSpacing mètres entre les deux gares (aucun
-- pour une ligne plus courte que 1,5 espacement). Positions à plat sur la ligne. Même espacement pour le télésiège.
function LiftRules.PylonPositions(bottom: Vector2, top: Vector2, lengthMeters: number): { Vector2 }
	local intervals = math.max(1, math.floor(lengthMeters / LIFT.PylonSpacing + 0.5))
	local pylons: { Vector2 } = {}
	for k = 1, intervals - 1 do
		table.insert(pylons, bottom + (top - bottom) * (k / intervals))
	end
	return pylons
end

-- Toute la ligne (échantillonnée) est-elle dans les zones "Lift" ?
function LiftRules.LineInZone(zones: { Zone }, bottom: Vector2, top: Vector2): boolean
	return BuildGeometry.AllInZones(zones, BuildGeometry.SamplePath({ bottom, top }, World.TrackSampleStep))
end

-- Contrôle de deux gares (repère local), dans l'ordre : Invalid (aussi genre inconnu), Cap ou unlockRefusal,
-- OutOfZone (couloir puis terrain), Overlap (alpha : autre remontée trop proche), NotDownhill (après inversion
-- éventuelle), TooShort / TooLong (bornes du genre), NotLinked (si une piste est fournie), TooFar (si demandé), Funds.
-- `final = false` (aperçu pendant la visée de la 2e gare) : Cap, NotLinked et Funds ignorés.
-- Renvoie (accepté, refus, métriques si mesurées, prix en centimes).
function LiftRules.Evaluate(
	context: LiftContext,
	first: Vector2,
	second: Vector2,
	final: boolean
): (boolean, ActionError?, LiftMetrics?, number?)
	local kind = context.kind or "TBar"
	local spec = DomainRules.LiftSpec(kind)
	if spec == nil then
		return false, "Invalid", nil, nil
	end
	-- DEC-178 : prix de pose (échelle « LVL:<genre>#1 » pour la première du genre, drapeau allumé ; sinon LiftSpec).
	local cost = DomainRules.LiftPlaceCost(kind, context.secondary) or spec.cost
	if
		not isFiniteIn(first.X, Limits.CoordinateLimit)
		or not isFiniteIn(first.Y, Limits.CoordinateLimit)
		or not isFiniteIn(second.X, Limits.CoordinateLimit)
		or not isFiniteIn(second.Y, Limits.CoordinateLimit)
	then
		return false, "Invalid", nil, nil
	end
	local bottom, top = BuildGeometry.SnapPoint(first), BuildGeometry.SnapPoint(second)
	if (top - bottom).Magnitude < World.TrackMinSegment then
		return false, "Invalid", nil, cost
	end
	if final and context.unlockRefusal ~= nil then
		return false, context.unlockRefusal, nil, cost
	end
	if final and context.liftCount >= (context.maxLifts or Limits.MaxLifts) then
		return false, "Cap", nil, cost
	end
	local samples = BuildGeometry.SamplePath({ bottom, top }, World.TrackSampleStep)
	if not LiftRules.LineInZone(context.zones, bottom, top) then
		return false, "OutOfZone", nil, cost
	end
	for _, sample in samples do
		if context.heightAt(sample) == nil then
			return false, "OutOfZone", nil, cost
		end
	end
	if LiftRules.TooClose(bottom, top, context.others) then
		return false, "Overlap", nil, cost
	end
	local bottomHeight, topHeight = context.heightAt(bottom) :: number, context.heightAt(top) :: number
	local swapped = false
	if topHeight < bottomHeight and context.allowSwap then
		bottom, top = top, bottom
		bottomHeight, topHeight = topHeight, bottomHeight
		swapped = true
	end
	local flat = (top - bottom).Magnitude
	local rise = topHeight - bottomHeight
	local lengthMeters = World.StudsToMeters(math.sqrt(flat * flat + rise * rise))
	local metrics: LiftMetrics = {
		bottom = bottom,
		top = top,
		bottomHeight = bottomHeight,
		topHeight = topHeight,
		swapped = swapped,
		lengthMeters = lengthMeters,
		riseMeters = World.StudsToMeters(rise),
		pylons = LiftRules.PylonPositions(bottom, top, lengthMeters),
		cost = cost,
		kind = kind,
	}
	if rise < World.LiftMinRise then
		return false, "NotDownhill", metrics, cost
	end
	if lengthMeters < spec.minLength then
		return false, "TooShort", metrics, cost
	end
	if lengthMeters > spec.maxLength then
		return false, "TooLong", metrics, cost
	end
	if final and #context.slopes > 0 then
		local linked = false
		for _, slope in context.slopes do
			if StationRules.IsLinked(slope.points, { bottom = bottom, top = top }) then
				linked = true
				break
			end
		end
		if not linked then
			return false, "NotLinked", metrics, cost
		end
	end
	if context.checkReach and not ConstructionRules.WithinReach(context.reachFrom, { bottom, top }) then
		return false, "TooFar", metrics, cost
	end
	if final and context.balance ~= nil and cost > context.balance then
		return false, "Funds", metrics, cost
	end
	return true, nil, metrics, cost
end

-- ===== Téléski conseillé (guide de prise en main, CLIENT seulement ; docs/TechnicalArchitecture.md §8 sexies) =====
-- Gare du bas près de l'arrivée de la piste, gare du haut près de son départ, à au plus StationReach - 2 m, dans
-- le couloir de remontée rétréci de SUGGEST_MARGIN ; candidats triés par distance à l'extrémité, premier
-- couple accepté par Evaluate(final) avec le contexte donné (le client passe balance = nil et checkReach = false :
-- fonds et portée sont affichés ensuite comme refus). Le SERVEUR revalide tout (LiftPlace).
-- Marges en mètres de jeu converties en studs (même comportement à toute échelle, §8 nonies).
local SUGGEST_MARGIN = World.MetersToStuds(2) -- à l'intérieur du couloir (= SlopeRules.LiftStationMargin)
local SUGGEST_LINK_MARGIN = World.MetersToStuds(2) -- sous StationReach
local SUGGEST_RING_STEP = World.MetersToStuds(2) -- entre deux cercles de candidats
local SUGGEST_DIRECTIONS = 24
local SUGGEST_KEEP = 6 -- candidats gardés par gare

local function suggestCandidates(context: LiftContext, anchor: Vector2, limit: number): { Vector2 }
	local list: { Vector2 } = {}
	local radius = 0
	while radius <= limit do
		local count = if radius == 0 then 1 else SUGGEST_DIRECTIONS
		for k = 0, count - 1 do
			local angle = 2 * math.pi * k / count
			local p = BuildGeometry.SnapPoint(anchor + Vector2.new(math.cos(angle), math.sin(angle)) * radius)
			local inside = BuildGeometry.ClosestPointInZones(context.zones, p, SUGGEST_MARGIN)
			if
				(p - anchor).Magnitude <= limit
				and inside ~= nil
				and (inside - p).Magnitude < 0.75
				and context.heightAt(p) ~= nil
			then
				table.insert(list, p)
			end
		end
		if #list >= SUGGEST_KEEP then
			break
		end
		radius += SUGGEST_RING_STEP
	end
	table.sort(list, function(u: Vector2, v: Vector2): boolean
		return (u - anchor).Magnitude < (v - anchor).Magnitude
	end)
	while #list > SUGGEST_KEEP do
		table.remove(list)
	end
	return list
end

-- Renvoie (gare du bas, gare du haut) ou nil si aucun couple n'est accepté.
function LiftRules.Suggest(context: LiftContext, slopeStart: Vector2, slopeEnd: Vector2): (Vector2?, Vector2?)
	local limit = StationRules.ReachStuds - SUGGEST_LINK_MARGIN
	local bottoms = suggestCandidates(context, slopeEnd, limit)
	local tops = suggestCandidates(context, slopeStart, limit)
	for _, bottom in bottoms do
		for _, top in tops do
			local ok, _, metrics = LiftRules.Evaluate(context, bottom, top, true)
			if ok and metrics then
				return metrics.bottom, metrics.top
			end
		end
	end
	return nil, nil
end

-- Critère 19c (R3) : points d'appui du socle carré d'une gare (côté `side` studs, orienté selon la ligne
-- `along` = haut - bas) : centre puis 4 coins. Le serveur y mesure le sol le plus bas (fondation visuelle,
-- TrackModels.CreateLift) ; la longueur, le dénivelé et la liaison restent mesurés au CENTRE (inchangés).
function LiftRules.StationSamples(p: Vector2, along: Vector2, side: number): { Vector2 }
	local yaw = if along.Magnitude > 1e-6 then math.atan2(along.X, along.Y) else 0
	return BuildGeometry.FootprintSamples(p, Vector2.new(side, side), yaw)
end

-- Contrôle complet d'une intention LiftPlace (nombres venant du client ou de MET_Debug).
function LiftRules.Check(
	context: LiftContext,
	bx: unknown,
	bz: unknown,
	tx: unknown,
	tz: unknown
): (boolean, ActionError?, LiftMetrics?, number?)
	local limit = Limits.CoordinateLimit
	if
		not isFiniteIn(bx, limit)
		or not isFiniteIn(bz, limit)
		or not isFiniteIn(tx, limit)
		or not isFiniteIn(tz, limit)
	then
		return false, "Invalid", nil, nil
	end
	return LiftRules.Evaluate(
		context,
		Vector2.new(bx :: number, bz :: number),
		Vector2.new(tx :: number, tz :: number),
		true
	)
end

return table.freeze(LiftRules)
