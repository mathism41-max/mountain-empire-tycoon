--!strict
-- VisitorPlaces : lieux de la station lus sur les attributs répliqués et position LOCALE d'un visiteur selon son étape (même formule pour le client qui dessine et pour le serveur qui décide des boules qui touchent). Propriétaire : lead-luau-developer.
--
-- - Read(station) lit les attributs posés par le serveur sur les enfants du Folder Station de la vallée (téléski,
--   pistes, location, café ; lignes du domaine par DomainRules.Lines). Seule fonction qui lit des Instances.
-- - LocalPosition / CarvePoint sont PURES (Vector2 seulement), testées par tests/unit/VisitorPlaces.spec.
-- - Utilisé par Controllers/VisitorController (affichage des figurants) et Services/VisitorHitService (coffres v7 :
--   visiteur touché par une boule, décidé par le serveur seul ; COFFRES_V7 §8). Le code vient de VisitorController
--   (2026-12-09) sans changement de formule : une modification ici change les deux côtés à la fois.

local Buildings = require(script.Parent.Parent.Config.Buildings)
local Economy = require(script.Parent.Parent.Config.Economy)
local World = require(script.Parent.Parent.Config.World)
local AlphaTypes = require(script.Parent.Parent.Types.Alpha)
local ClientContract = require(script.Parent.Parent.Types.ClientContract)
local VisitorTypes = require(script.Parent.Parent.Types.Visitor)
local BuildGeometry = require(script.Parent.BuildGeometry)
local DomainRules = require(script.Parent.DomainRules)
local NewStartLayout = require(script.Parent.NewStartLayout)
local PathAround = require(script.Parent.PathAround)
local VisitorMotion = require(script.Parent.VisitorMotion)

-- Lieux de la station dans le plan local de la vallée (nil : objet absent).
export type Places = {
	liftBottom: Vector2?,
	liftTop: Vector2?,
	liftAway: Vector2, -- direction de la file (du haut vers le bas, au-delà de la gare aval)
	slope: { Vector2 }, -- points de la piste (haut -> bas)
	rentalFront: Vector2?,
	rentalOut: Vector2, -- direction de la file devant la location
	cafeFront: Vector2?,
	cafeOut: Vector2,
	chairBottom: Vector2?,
	chairTop: Vector2?,
	chairAway: Vector2,
	chairSlope: { Vector2 },
	liftShown: number?, -- rangs MONTRÉS de la file du téléski (calculé au 1er besoin, VisitorPlaces.Shown)
}

local S = VisitorTypes.Stages
local SATTR = ClientContract.SlopeAttributes
local LATTR = ClientContract.LiftAttributes
local BATTR = ClientContract.BuildingAttributes

local VisitorPlaces = {}

-- Test PS5 du créateur (2026-12-12, photo : file du téléski « épaule contre épaule », skis qui se chevauchent, qui
-- traversait le tapis et la cabane du guichet de Léa). Cause : pas de 2,4 studs pour des skis de 5,2 studs
-- (Config/CharacterRigs.SkiSize) et file sans fin : la gare aval du nouveau début (20 ; -16) n'est qu'à 18 m du tapis
-- du guichet (20 ; -34), atteint au 17e rang, la cabane au 20e. Correctif :
-- - pas de QueueSpacing (2,9) et file du téléski en QUINCONCE (deux colonnes à ±LiftQueueSide) : deux voisins d'une
--   même colonne sont à 5,8 studs, plus que la longueur des skis ; deux voisins directs sont côte à côte ;
-- - au plus LiftQueueShownMax rangs montrés, et jamais à moins de QueueClearStuds du guichet ou de son tapis : les
--   clients en plus restent dans la file du serveur (comptés, servis), seulement pas dessinés (VisitorPlaces.Shown) ;
-- - file du guichet : au plus TicketQueueShownMax rangs montrés, 1er client à TicketHeadMeters devant le comptoir (côté
--   client, -Z) ; avant : 2 m, sous l'auvent (1,9 m) et dans l'emprise de la cabane (2,1 m, SkillVisuals.spec).
VisitorPlaces.QueueSpacing = 2.9
VisitorPlaces.LiftQueueSide = 1.2
VisitorPlaces.LiftQueueShownMax = 10
VisitorPlaces.TicketQueueShownMax = 6
VisitorPlaces.TicketHeadMeters = 3
VisitorPlaces.QueueClearStuds = World.MetersToStuds(4)

function VisitorPlaces.Empty(): Places
	return {
		liftBottom = nil,
		liftTop = nil,
		liftAway = Vector2.new(0, -1),
		slope = {},
		rentalFront = nil,
		rentalOut = Vector2.new(0, -1),
		cafeFront = nil,
		cafeOut = Vector2.new(0, -1),
		chairBottom = nil,
		chairTop = nil,
		chairAway = Vector2.new(0, -1),
		chairSlope = {},
	}
end

-- ===== Lecture des attributs (Instance) =====

local function numberAttr(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else nil
end

function VisitorPlaces.ParsePoints(value: unknown): { Vector2 }
	local points: { Vector2 } = {}
	if typeof(value) ~= "string" then
		return points
	end
	for pair in string.gmatch(value, "[^;]+") do
		local x, z = string.match(pair, "^(-?[%d%.]+),(-?[%d%.]+)$")
		local px, pz = tonumber(x), tonumber(z)
		if px and pz and #points < Economy.Slope.MaxPoints then
			table.insert(points, Vector2.new(px, pz))
		end
	end
	return points
end

-- Devant d'un bâtiment (porte côté -Z local) et direction de sa file.
local function frontOf(instance: Instance, kind: string): (Vector2?, Vector2)
	local x, z, rot = numberAttr(instance, BATTR.X), numberAttr(instance, BATTR.Z), numberAttr(instance, BATTR.Rot)
	local spec = Buildings.Specs[kind]
	if x == nil or z == nil or rot == nil or spec == nil then
		return nil, Vector2.new(0, -1)
	end
	-- Tranche B : orientation au degré (FineRot 0..14 ajoutés au cran).
	local fine = numberAttr(instance, BATTR.FineRot)
	local yaw = BuildGeometry.YawOf(rot + math.clamp(fine or 0, 0, 14) / 15)
	local out = BuildGeometry.Rotate(Vector2.new(0, -1), yaw)
	return Vector2.new(x, z) + out * (spec.footprint.Y / 2 + 2.5), out
end

-- Lieux lus sur les enfants du Folder Station (nil : lieux vides).
function VisitorPlaces.Read(station: Instance?): Places
	local places = VisitorPlaces.Empty()
	if station == nil then
		return places
	end
	-- Listes du DOMAINE lues sur les attributs (noms distincts des listes de la station : check_field_ownership.py).
	local domainSlopes: { AlphaTypes.DomainSlope } = {}
	local domainLifts: { AlphaTypes.DomainLift } = {}
	for _, child in station:GetChildren() do
		local bx, bz = numberAttr(child, LATTR.BottomX), numberAttr(child, LATTR.BottomZ)
		local tx, tz = numberAttr(child, LATTR.TopX), numberAttr(child, LATTR.TopZ)
		local liftId = numberAttr(child, LATTR.LiftId)
		if liftId and bx and bz and tx and tz then
			local bottom, top = Vector2.new(bx, bz), Vector2.new(tx, tz)
			local liftKind = child:GetAttribute(LATTR.LiftKind)
			table.insert(domainLifts, {
				id = liftId,
				kind = if liftKind == "Chair" then "Chair" else "TBar",
				bottom = bottom,
				top = top,
				level = numberAttr(child, LATTR.Level) or 1,
				lengthMeters = numberAttr(child, LATTR.LengthMeters) or 0,
			})
			if liftKind ~= "Chair" then
				places.liftBottom, places.liftTop = bottom, top
				if (bottom - top).Magnitude > 1 then
					places.liftAway = (bottom - top).Unit
				end
			end
		end
		local slopeId = numberAttr(child, SATTR.SlopeId)
		if slopeId then
			local points = VisitorPlaces.ParsePoints(child:GetAttribute(SATTR.Points))
			if #points >= 2 then
				places.slope = points
				local difficulty = child:GetAttribute(SATTR.Difficulty)
				table.insert(domainSlopes, {
					id = slopeId,
					points = points,
					lengthMeters = numberAttr(child, SATTR.LengthMeters) or 0,
					difficulty = if typeof(difficulty) == "string" then difficulty else "",
				})
			end
		end
		local kind = child:GetAttribute(BATTR.Kind)
		if numberAttr(child, BATTR.BuildingId) and (kind == "Rental" or kind == "Cafe") then
			local front, out = frontOf(child, kind)
			if kind == "Rental" then
				places.rentalFront, places.rentalOut = front, out
			else
				places.cafeFront, places.cafeOut = front, out
			end
		end
	end
	-- Lot 2 : mêmes lignes que le serveur (identifiants triés : ordre de la station).
	if DomainRules.Enabled() then
		table.sort(domainSlopes, function(a: AlphaTypes.DomainSlope, b: AlphaTypes.DomainSlope): boolean
			return a.id < b.id
		end)
		table.sort(domainLifts, function(a: AlphaTypes.DomainLift, b: AlphaTypes.DomainLift): boolean
			return a.id < b.id
		end)
		local lines = DomainRules.Lines({ slopes = domainSlopes, lifts = domainLifts })
		local tbar, chair = lines.tbar, lines.chair
		if tbar then
			places.liftBottom, places.liftTop = tbar.lift.bottom, tbar.lift.top
			if (tbar.lift.bottom - tbar.lift.top).Magnitude > 1 then
				places.liftAway = (tbar.lift.bottom - tbar.lift.top).Unit
			end
			places.slope = tbar.slope.points
		end
		if chair then
			places.chairBottom, places.chairTop = chair.lift.bottom, chair.lift.top
			if (chair.lift.bottom - chair.lift.top).Magnitude > 1 then
				places.chairAway = (chair.lift.bottom - chair.lift.top).Unit
			end
			places.chairSlope = chair.slope.points
		end
	end
	-- Nouveau début, lot 4 : avant le téléski accordé, la file attend à SA gare aval (ligne fixe de Config/NewStart) ;
	-- drapeau éteint ou téléski posé : rien ne change.
	if places.liftBottom == nil then
		local bottom, top = NewStartLayout.LiftLine()
		if bottom and top then
			local s = World.StudsPerMeter
			places.liftBottom, places.liftTop = bottom * s, top * s
			if (bottom - top).Magnitude > 1 then
				places.liftAway = (bottom - top).Unit
			end
		end
	end
	return places
end

-- ===== Trajets (purs) =====

local function lerp2(a: Vector2, b: Vector2, t: number): Vector2
	return a + (b - a) * math.clamp(t, 0, 1)
end

function VisitorPlaces.PathLength(points: { Vector2 }): number
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
	end
	return total
end

function VisitorPlaces.AlongPath(points: { Vector2 }, t: number): Vector2
	local total = VisitorPlaces.PathLength(points)
	local remaining = total * math.clamp(t, 0, 1)
	for index = 2, #points do
		local segment = (points[index] - points[index - 1]).Magnitude
		if remaining <= segment and segment > 0 then
			return lerp2(points[index - 1], points[index], remaining / segment)
		end
		remaining -= segment
	end
	return points[#points]
end

-- Test PS5 du 2026-12-11 (passants qui traversaient le grand sapin de la place) : nouveau début, la marche d'arrivée
-- (navette -> guichet), de départ et de demi-tour contourne le grand sapin et le feu de camp
-- (NewStartLayout.WalkObstacles, Utilities/PathAround). Cause : WalkIn allait en ligne droite de la navette (24 ; -114)
-- à la file du guichet (20 ; -43), à moins d'un mètre du centre du sapin (20 ; -60). Trajets gardés en cache (quelques
-- couples départ-arrivée seulement : appelé à chaque image pour chaque figurant). Drapeau éteint : ligne droite.
type WalkPath = { from: Vector2, to: Vector2, points: { Vector2 } }
local WALK_CACHE_MAX = 8
local walkCache: { WalkPath } = {} -- obstacles fixes (Config/NewStart) : seuls départ et arrivée varient

local function walkPoint(from: Vector2, to: Vector2, t: number): Vector2
	local discs, margin = NewStartLayout.WalkObstacles()
	if discs == nil then
		return lerp2(from, to, t)
	end
	local points: { Vector2 }? = nil
	for _, entry in walkCache do
		if entry.from == from and entry.to == to then
			points = entry.points
			break
		end
	end
	if points == nil then
		local scaled: { PathAround.Disc } = {}
		for _, disc in discs do
			table.insert(
				scaled,
				{ center = disc.center * World.StudsPerMeter, radius = disc.radius * World.StudsPerMeter }
			)
		end
		local path = PathAround.Detour({ from, to }, scaled, margin * World.StudsPerMeter)
		if #walkCache >= WALK_CACHE_MAX then
			table.remove(walkCache, 1)
		end
		table.insert(walkCache, { from = from, to = to, points = path })
		points = path
	end
	local list = points :: { Vector2 }
	if #list <= 2 then
		return lerp2(from, to, t)
	end
	return VisitorPlaces.AlongPath(list, t)
end

local function liftQueueSpot(places: Places, rank: number): Vector2
	local bottom = places.liftBottom or NewStartLayout.VisitorEntrance() * World.StudsPerMeter
	-- File en quinconce au-delà de la gare aval (deux colonnes : les skis d'une colonne ne se chevauchent plus).
	local offset = if rank % 2 == 0 then VisitorPlaces.LiftQueueSide else -VisitorPlaces.LiftQueueSide
	local side = Vector2.new(-places.liftAway.Y, places.liftAway.X) * offset
	return bottom + places.liftAway * (4 + rank * VisitorPlaces.QueueSpacing) + side
end

-- Lot 2 : file du télésiège, par rangées de 4 (un siège) au-delà de sa gare aval.
local function chairQueueSpot(places: Places, rank: number): Vector2
	local bottom = places.chairBottom
	if bottom == nil then
		return liftQueueSpot(places, rank)
	end
	local row, seat = rank // 4, rank % 4
	local side = Vector2.new(-places.chairAway.Y, places.chairAway.X) * ((seat - 1.5) * 1.6)
	return bottom + places.chairAway * (6 + row * VisitorPlaces.QueueSpacing) + side
end

local function serviceSpot(front: Vector2?, out: Vector2, rank: number, places: Places): Vector2
	if front == nil then
		return liftQueueSpot(places, 6 + rank)
	end
	return front + out * (rank * VisitorPlaces.QueueSpacing)
end

-- Refonte B2 : file du guichet d'Émile (Config/ValleyTemplate.Spots.Counter), vers l'entrée, 1er client au comptoir.
local function ticketQueueSpot(rank: number): Vector2
	local counter = NewStartLayout.Spots().Counter -- nouveau début (lot 1) : guichet sur l'axe, (20 ; -38)
	local front =
		Vector2.new(World.MetersToStuds(counter.x), World.MetersToStuds(counter.z - VisitorPlaces.TicketHeadMeters))
	return front + Vector2.new(0, -1) * (rank * VisitorPlaces.QueueSpacing)
end

-- Distance (studs) d'un point au segment guichet -> tapis de service (plan local) : la cabane, le tapis et le passage
-- du joueur entre les deux.
local function counterDistance(p: Vector2): number
	local spots = NewStartLayout.Spots()
	local counter, mat = spots.Counter, spots.CounterMat
	local a = Vector2.new(World.MetersToStuds(counter.x), World.MetersToStuds(counter.z))
	local b = Vector2.new(World.MetersToStuds(mat.x), World.MetersToStuds(mat.z))
	local ab = b - a
	local length2 = ab:Dot(ab)
	local t = if length2 > 0 then math.clamp((p - a):Dot(ab) / length2, 0, 1) else 0
	return (p - (a + ab * t)).Magnitude
end

-- Nombre de rangs MONTRÉS de la file du téléski : au plus LiftQueueShownMax, et le premier rang qui passerait à moins
-- de QueueClearStuds du guichet ou de son tapis arrête la file dessinée (gardé sur `places`).
function VisitorPlaces.LiftQueueShown(places: Places): number
	local known = places.liftShown
	if known ~= nil then
		return known
	end
	local count = 0
	local clear = NewStartLayout.IsOn() -- guichet sur l'axe du téléski au nouveau début ; ancien début : plafond seul
	while count < VisitorPlaces.LiftQueueShownMax do
		if clear and counterDistance(liftQueueSpot(places, count)) < VisitorPlaces.QueueClearStuds then
			break
		end
		count += 1
	end
	places.liftShown = count
	return count
end

-- Le visiteur à l'étape `stage`, au rang `rank` de sa file, est-il dessiné ? Faux seulement pour les clients en plus
-- au bout d'une longue file (téléski, guichet) : ils restent dans la file du serveur, comptés et servis.
function VisitorPlaces.Shown(places: Places, stage: number, rank: number): boolean
	if stage == S.LiftQueue then
		return rank < VisitorPlaces.LiftQueueShown(places)
	elseif stage == S.TicketQueue then
		return rank < VisitorPlaces.TicketQueueShownMax
	end
	return true
end

-- Position locale d'un visiteur (rank : rang dans une file ; t : avancement 0..1 de l'étape minutée ; id : identifiant)
-- et vrai s'il est sur ses skis.
function VisitorPlaces.LocalPosition(
	places: Places,
	stage: number,
	rank: number,
	t: number,
	id: number
): (Vector2, boolean)
	-- Nouveau début (lot 1) : descente et montée à l'arrêt de la navette (Utilities/NewStartLayout ; inchangé éteint).
	local entrance = NewStartLayout.VisitorEntrance() * World.StudsPerMeter
	local exit = NewStartLayout.VisitorExit() * World.StudsPerMeter
	-- Lot 2 : ligne du télésiège.
	if stage == S.ChairQueue then
		return chairQueueSpot(places, rank), true
	elseif stage == S.Chair then
		local bottom, top = places.chairBottom, places.chairTop
		if bottom and top then
			return lerp2(bottom, top, t), true
		end
		return chairQueueSpot(places, 0), true
	elseif stage == S.ChairDescent then
		local path = if #places.chairSlope >= 2 then places.chairSlope else places.slope
		if #path >= 2 then
			return VisitorPlaces.AlongPath(path, t), true
		end
		return chairQueueSpot(places, 0), true
	end
	if stage == S.WalkIn then
		-- Refonte B2 : tout client passe d'abord au guichet (mode guichet du serveur).
		return walkPoint(entrance, ticketQueueSpot(3), t), false
	elseif stage == S.TicketQueue then
		return ticketQueueSpot(rank), false
	elseif stage == S.RentalQueue then
		return serviceSpot(places.rentalFront, places.rentalOut, rank + 1, places), false
	elseif stage == S.Renting then
		return serviceSpot(places.rentalFront, places.rentalOut, 0, places), false
	elseif stage == S.LiftQueue then
		return liftQueueSpot(places, rank), true
	elseif stage == S.Lift then
		local bottom, top = places.liftBottom, places.liftTop
		if bottom and top then
			return lerp2(bottom, top, t), true
		end
		return liftQueueSpot(places, 0), true
	elseif stage == S.Descent then
		if #places.slope >= 2 then
			return VisitorPlaces.AlongPath(places.slope, t), true
		end
		return liftQueueSpot(places, 0), true
	elseif stage == S.CafeQueue then
		return serviceSpot(places.cafeFront, places.cafeOut, rank + 1, places), false
	elseif stage == S.Cafe then
		return serviceSpot(places.cafeFront, places.cafeOut, 0, places), false
	elseif stage == S.Terrace then
		-- Phase 3 : 2e tasse en terrasse, à côté de la porte du café (décalé de la file), selon l'identifiant.
		local front = places.cafeFront
		if front == nil then
			return liftQueueSpot(places, 6), false
		end
		local out = places.cafeOut
		local side = Vector2.new(-out.Y, out.X) * (5 + (id % 4) * 2.5)
		return front + out * (3 + (id % 3) * 2) + side, false
	elseif stage == S.WalkOut then
		local from = places.cafeFront
			or (if #places.slope > 0 then places.slope[#places.slope] else nil)
			or liftQueueSpot(places, 0)
		return walkPoint(from, exit, t), false
	end
	-- LeaveLost : demi-tour près de l'entrée.
	return walkPoint(entrance + Vector2.new(0, 16), exit, t), false
end

-- Ski : virage en S autour de l'axe de la piste. Renvoie (point, décalage, inclinaison). `total` : longueur du trajet
-- (nil : calculée).
function VisitorPlaces.CarvePoint(
	places: Places,
	stage: number,
	id: number,
	t: number,
	p: Vector2,
	total: number?
): (Vector2, number, number)
	local path = if stage == S.ChairDescent and #places.chairSlope >= 2 then places.chairSlope else places.slope
	if #path < 2 then
		return p, 0, 0
	end
	local progress = math.clamp(t, 0, 1)
	local before = VisitorPlaces.AlongPath(path, math.max(0, progress - 0.01))
	local after = VisitorPlaces.AlongPath(path, math.min(1, progress + 0.01))
	local direction = after - before
	if direction.Magnitude < 1e-3 then
		return p, 0, 0
	end
	local unit = direction.Unit
	local length = total or VisitorPlaces.PathLength(path)
	local offset, roll = VisitorMotion.Carve(progress * length, length, id)
	return p + Vector2.new(-unit.Y, unit.X) * offset, offset, roll
end

-- Avancement 0..1 d'une étape minutée, extrapolé depuis l'instantané (même formule que l'affichage) :
-- progress 0..255 au moment de l'instantané, `elapsed` s depuis, accélération `timeScale`, durée `duration` s.
function VisitorPlaces.Progress(progress: number, duration: number, elapsed: number, timeScale: number): number
	if duration <= 0 then
		return 0
	end
	return progress / 255 + elapsed * timeScale / duration
end

return table.freeze(VisitorPlaces)
