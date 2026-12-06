--!strict
-- BuildGeometry : géométrie PURE du plan local d'une vallée (crans de rotation, zones orientées, emprises, chevauchement 2D, repère local). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : seulement Vector2, Vector3 et CFrame (types de données). Partagé par le serveur
-- (décision) et le client (aperçu indicatif). Testé par tests/unit/BuildGeometry.spec.
--
-- Conventions (docs/TechnicalArchitecture.md §2) :
-- - Plan local de la vallée : Vector2(x, z) = coordonnées X et Z dans le repère de la Part Origin (studs).
-- - Rotation d'un objet : cran entier rot 0..Limits.RotationSteps-1 (pas de 15°), yaw = rot * 15° autour de +Y,
--   même sens que CFrame.Angles(0, yaw, 0) : X = cos*x + sin*z ; Z = -sin*x + cos*z.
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

function BuildGeometry.YawOf(rot: number): number
	return BuildGeometry.NormalizeRot(rot) * STEP_RADIANS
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

-- CFrame monde d'un objet posé : position locale p, cran rot, base posée à la hauteur monde groundY.
function BuildGeometry.ObjectCFrame(originCFrame: CFrame, p: Vector2, rot: number, groundY: number): CFrame
	local cframe = originCFrame * CFrame.new(p.X, 0, p.Y) * CFrame.Angles(0, BuildGeometry.YawOf(rot), 0)
	return cframe + Vector3.new(0, groundY - cframe.Y, 0)
end

-- Arrondit un point du plan au demi-stud (ce que la sauvegarde conserve, StationCodec).
function BuildGeometry.SnapPoint(p: Vector2): Vector2
	return Vector2.new(math.round(p.X * 2) / 2, math.round(p.Y * 2) / 2)
end

return table.freeze(BuildGeometry)
