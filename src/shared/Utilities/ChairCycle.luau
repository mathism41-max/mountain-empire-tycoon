--!strict
-- ChairCycle : boucle du câble du télésiège et cycle déterministe des sièges (position d'un siège à l'heure du serveur, prochain siège qui passe à l'embarquement, poulies, garde-corps). Propriétaire : lead-luau-developer.
-- Module PUR (Vector3 / CFrame seulement, aucun service ni Instance) : partagé par le serveur (LiftService publie la
-- ligne, ChairRideService attribue un siège aux joueurs) et le client (ChairLiftController anime les sièges,
-- VisitorController assoit les visiteurs). Testé par tests/unit/ChairCycle.spec.
--
-- Principe (DEC-099, PLAN_ULTRA U3) : AUCUNE position de siège n'est répliquée. Le serveur publie la ligne une fois
-- (attributs du Model de la remontée : appuis du câble, demi-écart, vitesse) ; chaque client calcule la même boucle
-- et place les sièges à `workspace:GetServerTimeNow()` : s_k(t) = (t × vitesse + k × espacement) mod longueur.
--
-- Boucle (s = 0 au début de la MONTÉE, en gare aval, côté droit en regardant vers le haut) :
--   montée (appuis + droite × demi-écart) -> demi-tour autour de la poulie amont (côté amont) -> descente (appuis -
--   droite × demi-écart) -> demi-tour autour de la poulie aval (côté aval) -> retour à s = 0.
-- « Droite » = direction de la ligne × haut (vers +X quand la ligne monte vers -Z, comme Cable_R du kit).
--
-- API :
--   ChairCycle.Build(supports, offset, speed, spacing, boardAlong, unloadAlong): Loop?   -- nil si la ligne est invalide
--   ChairCycle.PointAt(loop, s): (Vector3, Vector3)      -- point du câble, tangente unitaire (sens de la marche)
--   ChairCycle.SeatCFrame(loop, s, gripDrop): CFrame     -- pivot du siège (repose-pieds), LookVector = sens de la marche
--   ChairCycle.SeatDistance(loop, k, t): number          -- abscisse du siège k à l'heure t (serveur)
--   ChairCycle.NextSeat(loop, s, t): (number, number)    -- siège k qui passe à l'abscisse s au plus tôt après t, heure
--   ChairCycle.NearestSeat(loop, s, t): number           -- siège k le plus proche de l'abscisse s à l'heure t
--   ChairCycle.Assign(loop, from, taken, order, tries): Assignment? -- siège et place d'un joueur (serveur), nil si plein
--   ChairCycle.RideDistance(loop, boardAt, t): number     -- abscisse d'un siège embarqué à boardAt (bornée à la montée)
--   ChairCycle.BarOpen(loop, s, stationStuds, rampStuds): number -- 0 (fermé) .. 1 (ouvert, en gare)
--   ChairCycle.WheelAngle(loop, wheel, t): number         -- angle (rad, autour de +Y) d'une poulie à l'heure t
--   ChairCycle.PassIndex(loop, s, t): number              -- numéro du dernier passage d'un siège à l'abscisse s
--   ChairCycle.WheelTurnS(loop, wheel): number            -- abscisse du milieu du demi-tour d'une poulie
--   ChairCycle.EncodePath(points): string / ChairCycle.DecodePath(text): { Vector3 }?

export type Segment = {
	start: number, -- abscisse du début du segment
	length: number,
	-- Droite de a à b (arc == false) ; arc : centre, rayon, angle de départ (paramètre (cos, sin) dans le plan XZ),
	-- balayage (rad, négatif) et hauteur.
	arc: boolean,
	a: Vector3,
	b: Vector3,
	center: Vector3,
	radius: number,
	angle0: number,
	sweep: number,
}

export type Wheel = { center: Vector3, radius: number }

export type Loop = {
	segments: { Segment },
	length: number, -- longueur totale de la boucle (studs)
	upLength: number, -- longueur de la montée (s de 0 à upLength)
	topArcEnd: number, -- fin du demi-tour amont
	downEnd: number, -- fin de la descente
	boardS: number, -- abscisse de l'embarquement (gare aval)
	unloadS: number, -- abscisse du débarquement (gare amont)
	speed: number, -- studs/s
	seatCount: number,
	spacing: number, -- espacement réel (longueur / nombre de sièges)
	wheels: { Wheel }, -- [1] = poulie aval, [2] = poulie amont
	right: Vector3, -- droite de la ligne (unitaire, horizontale)
	direction: Vector3, -- montée (unitaire, horizontale)
}

local MAX_POINTS = 64
local MAX_SEATS = 400
local COORD_LIMIT = 1e6

local ChairCycle = {}

ChairCycle.MaxPoints = MAX_POINTS

local function isFinite(x: number): boolean
	return x == x and x > -COORD_LIMIT and x < COORD_LIMIT
end

local function lineSegment(start: number, a: Vector3, b: Vector3): Segment
	return {
		start = start,
		length = (b - a).Magnitude,
		arc = false,
		a = a,
		b = b,
		center = a,
		radius = 0,
		angle0 = 0,
		sweep = 0,
	}
end

local function arcSegment(start: number, center: Vector3, radius: number, angle0: number): Segment
	return {
		start = start,
		length = math.pi * radius,
		arc = true,
		a = center,
		b = center,
		center = center,
		radius = radius,
		angle0 = angle0,
		sweep = -math.pi,
	}
end

-- Ligne invalide (moins de 2 appuis, coordonnées non finies, gares confondues, réglages hors bornes) : nil.
function ChairCycle.Build(
	supports: { Vector3 },
	offset: number,
	speed: number,
	spacing: number,
	boardAlong: number,
	unloadAlong: number
): Loop?
	local count = #supports
	if count < 2 or count > MAX_POINTS then
		return nil
	end
	for _, point in supports do
		if typeof(point) ~= "Vector3" or not (isFinite(point.X) and isFinite(point.Y) and isFinite(point.Z)) then
			return nil
		end
	end
	if
		not (isFinite(offset) and offset > 0 and isFinite(speed) and speed > 0 and isFinite(spacing) and spacing > 0)
	then
		return nil
	end
	local first, last = supports[1], supports[count]
	local flat = Vector3.new(last.X - first.X, 0, last.Z - first.Z)
	if flat.Magnitude < offset * 2 then
		return nil
	end
	local direction = flat.Unit
	local right = Vector3.new(-direction.Z, 0, direction.X)
	local side = right * offset
	local angleRight = math.atan2(right.Z, right.X)
	local segments: { Segment } = {}
	local s = 0
	for index = 1, count - 1 do
		local segment = lineSegment(s, supports[index] + side, supports[index + 1] + side)
		table.insert(segments, segment)
		s += segment.length
	end
	local upLength = s
	local topArc = arcSegment(s, last, offset, angleRight)
	table.insert(segments, topArc)
	s += topArc.length
	local topArcEnd = s
	for index = count, 2, -1 do
		local segment = lineSegment(s, supports[index] - side, supports[index - 1] - side)
		table.insert(segments, segment)
		s += segment.length
	end
	local downEnd = s
	local bottomArc = arcSegment(s, first, offset, angleRight - math.pi)
	table.insert(segments, bottomArc)
	s += bottomArc.length
	local seats = math.clamp(math.round(s / spacing), 1, MAX_SEATS)
	local loop: Loop = {
		segments = segments,
		length = s,
		upLength = upLength,
		topArcEnd = topArcEnd,
		downEnd = downEnd,
		boardS = math.clamp(boardAlong, 0, upLength),
		unloadS = math.clamp(upLength + unloadAlong, upLength, topArcEnd),
		speed = speed,
		seatCount = seats,
		spacing = s / seats,
		wheels = { { center = first, radius = offset }, { center = last, radius = offset } },
		right = right,
		direction = direction,
	}
	return loop
end

local function wrap(loop: Loop, s: number): number
	local length = loop.length
	local value = s % length
	if value < 0 then
		value += length
	end
	return value
end

-- Point du câble à l'abscisse s (ramenée dans la boucle) et tangente unitaire (sens de la marche).
function ChairCycle.PointAt(loop: Loop, s: number): (Vector3, Vector3)
	local value = wrap(loop, s)
	local segments = loop.segments
	-- Recherche dichotomique du segment.
	local low, high = 1, #segments
	while low < high do
		local middle = (low + high + 1) // 2
		if segments[middle].start <= value then
			low = middle
		else
			high = middle - 1
		end
	end
	local segment = segments[low]
	local u = math.clamp(value - segment.start, 0, segment.length)
	if segment.arc then
		local theta = segment.angle0 + segment.sweep * (u / segment.length)
		local c, sn = math.cos(theta), math.sin(theta)
		local point = segment.center + Vector3.new(c * segment.radius, 0, sn * segment.radius)
		-- d/du (cos, sin) avec dθ/du = sweep / longueur < 0 : tangente (sin, -cos).
		return point, Vector3.new(sn, 0, -c)
	end
	local along = segment.b - segment.a
	if segment.length < 1e-6 then
		return segment.a, loop.direction
	end
	return segment.a + along * (u / segment.length), along / segment.length
end

-- Pivot du siège (repose-pieds) : suspendu à la verticale sous la pince, LookVector = sens de la marche (à plat).
function ChairCycle.SeatCFrame(loop: Loop, s: number, gripDrop: number): CFrame
	local point, tangent = ChairCycle.PointAt(loop, s)
	local flat = Vector3.new(tangent.X, 0, tangent.Z)
	local look = if flat.Magnitude > 1e-4 then flat.Unit else loop.direction
	local base = point - Vector3.new(0, gripDrop, 0)
	return CFrame.lookAt(base, base + look)
end

-- Abscisse du siège k (0 .. seatCount - 1) à l'heure t (secondes du serveur).
function ChairCycle.SeatDistance(loop: Loop, k: number, t: number): number
	return wrap(loop, t * loop.speed + k * loop.spacing)
end

-- Siège qui passe à l'abscisse s au plus tôt à l'heure t (inclus) : (k, heure de passage).
function ChairCycle.NextSeat(loop: Loop, s: number, t: number): (number, number)
	local best, bestWait = 0, math.huge
	for k = 0, loop.seatCount - 1 do
		local gap = wrap(loop, s - ChairCycle.SeatDistance(loop, k, t))
		local wait = gap / loop.speed
		if wait < bestWait then
			best, bestWait = k, wait
		end
	end
	return best, t + bestWait
end

export type Assignment = { seat: number, place: number, boardAt: number, arriveAt: number }

-- Siège et place d'un joueur qui embarque (serveur) : premier siège qui passe à l'embarquement à partir de l'heure
-- `from`, première place de `order` libre (`taken(k)` : places déjà données sur le siège k) ; au plus `tries` sièges
-- examinés. nil : tous pleins. arriveAt = passage au débarquement.
function ChairCycle.Assign(
	loop: Loop,
	from: number,
	taken: (seat: number) -> { [number]: boolean },
	order: { number },
	tries: number
): Assignment?
	local t = from
	for _ = 1, math.max(1, tries) do
		local seat, boardAt = ChairCycle.NextSeat(loop, loop.boardS, t)
		local used = taken(seat)
		for _, place in order do
			if not used[place] then
				return {
					seat = seat,
					place = place,
					boardAt = boardAt,
					arriveAt = boardAt + (loop.unloadS - loop.boardS) / loop.speed,
				}
			end
		end
		t = boardAt + 0.5 * loop.spacing / loop.speed
	end
	return nil
end

-- Abscisse d'un siège embarqué à `boardAt`, à l'heure t (bornée entre l'embarquement et le débarquement).
function ChairCycle.RideDistance(loop: Loop, boardAt: number, t: number): number
	return math.clamp(loop.boardS + (t - boardAt) * loop.speed, loop.boardS, loop.unloadS)
end

-- Siège le plus proche de l'abscisse s à l'heure t (devant ou derrière).
function ChairCycle.NearestSeat(loop: Loop, s: number, t: number): number
	local best, bestGap = 0, math.huge
	local half = loop.length / 2
	for k = 0, loop.seatCount - 1 do
		local gap = math.abs(wrap(loop, s - ChairCycle.SeatDistance(loop, k, t) + half) - half)
		if gap < bestGap then
			best, bestGap = k, gap
		end
	end
	return best
end

-- Ouverture du garde-corps (0 fermé .. 1 ouvert) : ouvert dans les demi-tours et à moins de `stationStuds` d'eux,
-- rampe sur `rampStuds`.
function ChairCycle.BarOpen(loop: Loop, s: number, stationStuds: number, rampStuds: number): number
	local value = wrap(loop, s)
	-- Distance au plus proche demi-tour (amont : [upLength, topArcEnd] ; aval : [downEnd, length] puis 0).
	local toTop = if value < loop.upLength
		then loop.upLength - value
		elseif value <= loop.topArcEnd then 0
		else value - loop.topArcEnd
	local toBottom = if value >= loop.downEnd then 0 else math.min(value, loop.downEnd - value)
	local gap = math.min(toTop, toBottom) - stationStuds
	if gap <= 0 then
		return 1
	end
	if rampStuds <= 0 then
		return 0
	end
	return math.clamp(1 - gap / rampStuds, 0, 1)
end

-- Angle d'une poulie (rad, rotation autour de +Y : CFrame.Angles(0, angle, 0)) à l'heure t. Le câble tourne dans le
-- même sens sur les deux poulies (balayage négatif du paramètre = rotation positive autour de +Y).
function ChairCycle.WheelAngle(loop: Loop, wheel: Wheel, t: number): number
	return ((t * loop.speed) / wheel.radius) % (2 * math.pi)
end

-- DEC-103 (petits détails) : numéro du dernier passage d'un siège à l'abscisse s à l'heure t (les sièges sont
-- régulièrement espacés : un passage toutes les spacing / speed secondes). Change d'une unité à chaque passage : le
-- client y accroche un effet (bouffée de neige à l'embarquement, grincement sur la poulie) sans aucune donnée réseau.
function ChairCycle.PassIndex(loop: Loop, s: number, t: number): number
	if not (isFinite(s) and isFinite(t)) or loop.spacing <= 0 then
		return 0
	end
	return math.floor((t * loop.speed - s) / loop.spacing)
end

-- Abscisse du milieu du demi-tour d'une poulie (1 = aval, 2 = amont) : là où un siège « tourne ».
function ChairCycle.WheelTurnS(loop: Loop, wheel: number): number
	if wheel == 2 then
		return (loop.upLength + loop.topArcEnd) / 2
	end
	return (loop.downEnd + loop.length) / 2
end

-- ===== Forme publiée (attribut ChairPath du Model de la remontée) =====

local function round2(x: number): number
	return math.round(x * 100) / 100
end

function ChairCycle.EncodePath(points: { Vector3 }): string
	local parts: { string } = {}
	for _, point in points do
		table.insert(parts, `{round2(point.X)},{round2(point.Y)},{round2(point.Z)}`)
	end
	return table.concat(parts, ";")
end

-- nil si le texte est mal formé (moins de 2 points, plus de MaxPoints, nombre non fini).
function ChairCycle.DecodePath(text: unknown): { Vector3 }?
	if typeof(text) ~= "string" or #text > MAX_POINTS * 40 then
		return nil
	end
	local points: { Vector3 } = {}
	for chunk in string.gmatch(text, "[^;]+") do
		local x, y, z = string.match(chunk, "^(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$")
		local nx, ny, nz = tonumber(x), tonumber(y), tonumber(z)
		if nx == nil or ny == nil or nz == nil or not (isFinite(nx) and isFinite(ny) and isFinite(nz)) then
			return nil
		end
		table.insert(points, Vector3.new(nx, ny, nz))
		if #points > MAX_POINTS then
			return nil
		end
	end
	if #points < 2 then
		return nil
	end
	return points
end

return table.freeze(ChairCycle)
