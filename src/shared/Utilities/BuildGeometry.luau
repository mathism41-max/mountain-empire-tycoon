--!strict
-- BuildGeometry : géométrie PURE du plan local d'une vallée (crans de rotation, zones orientées, emprises, chevauchement 2D, repère local). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : seulement Vector2, Vector3 et CFrame (types de données). Partagé par le serveur
-- (décision) et le client (aperçu indicatif). Testé par tests/unit/BuildGeometry.spec.
--
-- Conventions (docs/TechnicalArchitecture.md §2) :
-- - Plan local de la vallée : Vector2(x, z) = coordonnées X et Z dans le repère de la Part Origin (studs).
-- - Rotation d'un objet : cran entier rot 0..Limits.RotationSteps-1 (pas de 15°), yaw = rot * 15° autour de +Y,
--   même sens que CFrame.Angles(0, yaw, 0) : X = cos*x + sin*z ; Z = -sin*x + cos*z. Phase 3 (rotation fine) : les
--   fonctions qui prennent un `rot` acceptent aussi un cran fractionnaire (rot + degrés / 15).
-- - Zone : rectangle orienté du plan local (centre, demi-tailles, yaw), tiré d'une Part de zone (Y ignoré).
-- - Emprise d'un objet : rectangle (taille Config/Buildings.footprint) centré sur sa position, tourné de son yaw.

local Limits = require(script.Parent.Parent.Config.Limits)

export type Zone = {
	center: Vector2,
	half: Vector2, -- demi-tailles (X, Z) avant rotation
	yaw: number, -- radians, autour de +Y
}

local STEPS = Limits.RotationSteps
local STEP_RADIANS = 2 * math.pi / STEPS
local EPSILON = 1e-6

local BuildGeometry = {}

-- ===== Crans de rotation =====

-- Ramène n'importe quel entier dans 0..STEPS-1 (ex. -1 -> 23, 24 -> 0).
function BuildGeometry.NormalizeRot(rot: number): number
	return ((math.floor(rot) % STEPS) + STEPS) % STEPS
end

-- Cran suivant (+1) ou précédent (-1), en boucle.
function BuildGeometry.RotateStep(rot: number, delta: number): number
	return BuildGeometry.NormalizeRot(rot + delta)
end

-- Yaw (radians) d'un cran. Phase 3, tranche B (rotation fine) : `rot` peut être FRACTIONNAIRE (cran + degrés / 15,
-- CustomizeRules.Turn) ; pour un cran entier, le résultat est inchangé.
function BuildGeometry.YawOf(rot: number): number
	if rot ~= rot then
		return 0
	end
	return (rot % STEPS) * STEP_RADIANS
end

function BuildGeometry.DegreesOf(rot: number): number
	return BuildGeometry.NormalizeRot(rot) * (360 / STEPS)
end

-- ===== Rotations du plan =====

-- Applique le yaw à un vecteur local de l'objet (même sens que CFrame.Angles(0, yaw, 0)).
function BuildGeometry.Rotate(v: Vector2, yaw: number): Vector2
	local c, s = math.cos(yaw), math.sin(yaw)
	return Vector2.new(c * v.X + s * v.Y, -s * v.X + c * v.Y)
end

-- Inverse de Rotate (repère de la vallée -> repère de l'objet).
function BuildGeometry.Unrotate(v: Vector2, yaw: number): Vector2
	local c, s = math.cos(yaw), math.sin(yaw)
	return Vector2.new(c * v.X - s * v.Y, s * v.X + c * v.Y)
end

-- Yaw d'un CFrame supposé seulement tourné autour de +Y (ses axes X et Z restent horizontaux).
function BuildGeometry.YawOfCFrame(cframe: CFrame): number
	local right = cframe.RightVector
	return math.atan2(-right.Z, right.X)
end

-- ===== Emprises et zones =====

-- Quatre coins d'un rectangle (centre, taille complète, yaw), dans le plan local.
function BuildGeometry.Corners(center: Vector2, size: Vector2, yaw: number): { Vector2 }
	local hx, hz = size.X / 2, size.Y / 2
	return {
		center + BuildGeometry.Rotate(Vector2.new(-hx, -hz), yaw),
		center + BuildGeometry.Rotate(Vector2.new(hx, -hz), yaw),
		center + BuildGeometry.Rotate(Vector2.new(hx, hz), yaw),
		center + BuildGeometry.Rotate(Vector2.new(-hx, hz), yaw),
	}
end

-- Zone du plan local tirée d'une Part (CFrame et Size) et du repère Origin de la vallée.
function BuildGeometry.ZoneFromPart(originCFrame: CFrame, partCFrame: CFrame, partSize: Vector3): Zone
	local relative = originCFrame:ToObjectSpace(partCFrame)
	return {
		center = Vector2.new(relative.X, relative.Z),
		half = Vector2.new(partSize.X / 2, partSize.Z / 2),
		yaw = BuildGeometry.YawOfCFrame(relative),
	}
end

-- Correctif QA E3-03 c (jalon 5) : contrôle minimal d'une zone lue sur la carte. Problème (texte) si la zone
-- est dégénérée (côté < 2 * MIN_ZONE_HALF studs), démesurée (côté > 2 * MAX_ZONE_HALF) ou si un de ses coins sort
-- du gabarit de la vallée [boundsMin, boundsMax] (plan local, tolérance 1 stud) ; nil si elle est acceptable.
local MIN_ZONE_HALF = 2
local MAX_ZONE_HALF = 1024

function BuildGeometry.ZoneProblem(zone: Zone, boundsMin: Vector2, boundsMax: Vector2): string?
	local half = zone.half
	if half.X ~= half.X or half.Y ~= half.Y or half.X < MIN_ZONE_HALF or half.Y < MIN_ZONE_HALF then
		return "zone trop petite"
	end
	if half.X > MAX_ZONE_HALF or half.Y > MAX_ZONE_HALF then
		return "zone démesurée"
	end
	for _, corner in BuildGeometry.Corners(zone.center, half * 2, zone.yaw) do
		if
			corner.X < boundsMin.X - 1
			or corner.X > boundsMax.X + 1
			or corner.Y < boundsMin.Y - 1
			or corner.Y > boundsMax.Y + 1
		then
			return "zone hors du gabarit de la vallée"
		end
	end
	return nil
end

-- Point du plan local dans la zone orientée (bords compris).
function BuildGeometry.PointInZone(zone: Zone, p: Vector2): boolean
	local q = BuildGeometry.Unrotate(p - zone.center, zone.yaw)
	return math.abs(q.X) <= zone.half.X + EPSILON and math.abs(q.Y) <= zone.half.Y + EPSILON
end

function BuildGeometry.PointInAnyZone(zones: { Zone }, p: Vector2): boolean
	for _, zone in zones do
		if BuildGeometry.PointInZone(zone, p) then
			return true
		end
	end
	return false
end

-- Guide de prise en main : point le plus proche de p dans les zones, chaque zone étant d'abord RÉTRÉCIE de
-- `margin` studs vers l'intérieur (un point au bord d'une zone ne doit pas en sortir par un arrondi). Arrondi au
-- demi-stud (SnapPoint) : garder margin >= 1. nil si la liste de zones est vide. Un point déjà dans une zone
-- rétrécie est renvoyé tel quel (arrondi).
function BuildGeometry.ClosestPointInZones(zones: { Zone }, p: Vector2, margin: number?): Vector2?
	local inset = math.max(0, margin or 0)
	local best: Vector2? = nil
	local bestDistance = math.huge
	for _, zone in zones do
		local q = BuildGeometry.Unrotate(p - zone.center, zone.yaw)
		local hx, hz = math.max(0, zone.half.X - inset), math.max(0, zone.half.Y - inset)
		local clamped = Vector2.new(math.clamp(q.X, -hx, hx), math.clamp(q.Y, -hz, hz))
		local candidate = zone.center + BuildGeometry.Rotate(clamped, zone.yaw)
		local distance = (candidate - p).Magnitude
		if distance < bestDistance then
			best, bestDistance = candidate, distance
		end
	end
	return if best then BuildGeometry.SnapPoint(best) else nil
end

-- Emprise entièrement constructible : son centre et chacun de ses coins sont dans au moins une zone.
-- (Exact pour une zone unique, convexe ; pour plusieurs Parts accolées, suffisant au prototype.)
function BuildGeometry.FootprintInZones(zones: { Zone }, center: Vector2, size: Vector2, yaw: number): boolean
	if not BuildGeometry.PointInAnyZone(zones, center) then
		return false
	end
	for _, corner in BuildGeometry.Corners(center, size, yaw) do
		if not BuildGeometry.PointInAnyZone(zones, corner) then
			return false
		end
	end
	return true
end

-- ===== Chevauchement 2D (axes séparateurs) =====

local function project(corners: { Vector2 }, axis: Vector2): (number, number)
	local minValue, maxValue = math.huge, -math.huge
	for _, corner in corners do
		local value = corner:Dot(axis)
		minValue = math.min(minValue, value)
		maxValue = math.max(maxValue, value)
	end
	return minValue, maxValue
end

-- Deux rectangles orientés se chevauchent-ils ? Des bords qui se touchent ne comptent pas (aire nulle).
function BuildGeometry.RectsOverlap(
	centerA: Vector2,
	sizeA: Vector2,
	yawA: number,
	centerB: Vector2,
	sizeB: Vector2,
	yawB: number
): boolean
	local cornersA = BuildGeometry.Corners(centerA, sizeA, yawA)
	local cornersB = BuildGeometry.Corners(centerB, sizeB, yawB)
	local axes = {
		BuildGeometry.Rotate(Vector2.new(1, 0), yawA),
		BuildGeometry.Rotate(Vector2.new(0, 1), yawA),
		BuildGeometry.Rotate(Vector2.new(1, 0), yawB),
		BuildGeometry.Rotate(Vector2.new(0, 1), yawB),
	}
	for _, axis in axes do
		local minA, maxA = project(cornersA, axis)
		local minB, maxB = project(cornersB, axis)
		if math.min(maxA, maxB) - math.max(minA, minB) <= 1e-4 then
			return false -- axe séparateur trouvé
		end
	end
	return true
end

-- ===== Dégagements et appuis au sol (critère 19c, risques QA R1 à R3) =====

-- Distance à plat du point p au rectangle orienté (centre, taille complète, yaw) ; 0 si p est dedans.
function BuildGeometry.DistanceToRect(p: Vector2, center: Vector2, size: Vector2, yaw: number): number
	local q = BuildGeometry.Unrotate(p - center, yaw)
	local dx = math.max(math.abs(q.X) - size.X / 2, 0)
	local dz = math.max(math.abs(q.Y) - size.Y / 2, 0)
	return math.sqrt(dx * dx + dz * dz)
end

-- Points d'appui d'une emprise : centre d'abord, puis les quatre coins (BuildGeometry.Corners).
function BuildGeometry.FootprintSamples(center: Vector2, size: Vector2, yaw: number): { Vector2 }
	local samples = { center }
	for _, corner in BuildGeometry.Corners(center, size, yaw) do
		table.insert(samples, corner)
	end
	return samples
end

-- Hauteurs du sol sous des points (heightAt injectée, nil = pas de terrain). Renvoie (plus basse, plus haute,
-- nombre de points sans terrain) ; (nil, nil, n) si aucun point n'a de terrain.
function BuildGeometry.HeightRange(points: { Vector2 }, heightAt: (Vector2) -> number?): (number?, number?, number)
	local low: number? = nil
	local high: number? = nil
	local missing = 0
	for _, point in points do
		local height = heightAt(point)
		if height == nil or height ~= height then
			missing += 1
		else
			low = if low == nil then height else math.min(low, height)
			high = if high == nil then height else math.max(high, height)
		end
	end
	return low, high, missing
end

-- ===== Lignes (piste, téléski, portée ; jalon 4) =====

-- Distance du point p au segment [a, b] du plan.
function BuildGeometry.DistanceToSegment(p: Vector2, a: Vector2, b: Vector2): number
	local ab = b - a
	local lengthSquared = ab:Dot(ab)
	if lengthSquared < 1e-12 then
		return (p - a).Magnitude
	end
	local t = math.clamp((p - a):Dot(ab) / lengthSquared, 0, 1)
	return (p - (a + ab * t)).Magnitude
end

-- Distance du point p à une ligne brisée (un seul point : distance à ce point). math.huge si la liste est vide.
function BuildGeometry.DistanceToPolyline(p: Vector2, path: { Vector2 }): number
	if #path == 0 then
		return math.huge
	end
	if #path == 1 then
		return (p - path[1]).Magnitude
	end
	local best = math.huge
	for index = 1, #path - 1 do
		best = math.min(best, BuildGeometry.DistanceToSegment(p, path[index], path[index + 1]))
	end
	return best
end

-- Échantillons d'une ligne brisée : chaque tronçon est découpé en parts égales d'au plus `step` studs ; les
-- points de contrôle sont tous inclus, sans doublon. Renvoie aussi, pour chaque point de contrôle, l'indice de
-- son échantillon (controlIndex[i]).
function BuildGeometry.SamplePath(path: { Vector2 }, step: number): ({ Vector2 }, { number })
	local samples: { Vector2 } = {}
	local controlIndex: { number } = {}
	if #path == 0 then
		return samples, controlIndex
	end
	local safeStep = math.max(step, 0.5)
	for index = 1, #path - 1 do
		local a, b = path[index], path[index + 1]
		local count = math.max(1, math.ceil((b - a).Magnitude / safeStep))
		table.insert(controlIndex, #samples + 1)
		for k = 0, count - 1 do
			table.insert(samples, a + (b - a) * (k / count))
		end
	end
	table.insert(controlIndex, #samples + 1)
	table.insert(samples, path[#path])
	return samples, controlIndex
end

-- Tous les points sont-ils dans au moins une zone ?
function BuildGeometry.AllInZones(zones: { Zone }, points: { Vector2 }): boolean
	for _, point in points do
		if not BuildGeometry.PointInAnyZone(zones, point) then
			return false
		end
	end
	return true
end

-- ===== Repère de la vallée =====

-- Point du monde -> plan local de la vallée (X, Z dans le repère Origin).
function BuildGeometry.ToLocal(originCFrame: CFrame, world: Vector3): Vector2
	local relative = originCFrame:PointToObjectSpace(world)
	return Vector2.new(relative.X, relative.Z)
end

-- Point du plan local -> point du monde à la hauteur de l'Origin (la hauteur réelle vient d'un rayon).
function BuildGeometry.ToWorldFlat(originCFrame: CFrame, p: Vector2): Vector3
	return originCFrame:PointToWorldSpace(Vector3.new(p.X, 0, p.Y))
end

-- CFrame monde d'un objet posé : position locale p, cran rot (fractionnaire permis), base à la hauteur monde groundY.
function BuildGeometry.ObjectCFrame(originCFrame: CFrame, p: Vector2, rot: number, groundY: number): CFrame
	local cframe = originCFrame * CFrame.new(p.X, 0, p.Y) * CFrame.Angles(0, BuildGeometry.YawOf(rot), 0)
	return cframe + Vector3.new(0, groundY - cframe.Y, 0)
end

-- Centre de la boîte englobante (axes du monde) d'une liste de pièces orientées { cframe, size } : coins de chaque
-- boîte. nil si la liste est vide ou illisible. Sert à recaler un modèle de l'Art sur ce qu'on VOIT, pas sur son pivot
-- (tapis du guichet, 3e Play du 2026-12-10).
export type OrientedBox = { cframe: CFrame, size: Vector3 }

function BuildGeometry.BoundsCenter(boxes: { OrientedBox }): Vector3?
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	local any = false
	for _, item in boxes do
		local half = item.size / 2
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local corner = item.cframe:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
					lo = lo:Min(corner)
					hi = hi:Max(corner)
					any = true
				end
			end
		end
	end
	if not any then
		return nil
	end
	local center = (lo + hi) / 2
	if center.X ~= center.X or center.Y ~= center.Y or center.Z ~= center.Z then
		return nil
	end
	return center
end

-- Arrondit un point du plan au demi-stud (ce que la sauvegarde conserve, StationCodec).
function BuildGeometry.SnapPoint(p: Vector2): Vector2
	return Vector2.new(math.round(p.X * 2) / 2, math.round(p.Y * 2) / 2)
end

return table.freeze(BuildGeometry)
