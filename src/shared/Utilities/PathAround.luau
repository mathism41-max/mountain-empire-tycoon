--!strict
-- PathAround : détour d'un trajet à pied autour d'obstacles ronds (grand sapin et feu de camp de la place du nouveau début ; test PS5 du 2026-12-11 : des passants traversaient le sapin). Pur. Propriétaire : lead-luau-developer.
-- Utilisé par Utilities/VisitorPlaces (marche d'arrivée et de départ des visiteurs, même formule côté client et serveur) ;
-- tests : tests/unit/PlayTest1211.spec.
--
-- Règles :
-- - Un segment qui passe à moins de `radius + margin` du centre d'un disque, ses deux bouts étant dehors, reçoit UN point
--   de détour, du côté où il passait déjà (le plus court), assez loin pour que les deux nouveaux segments restent dehors.
-- - Un bout DANS le disque (file posée dessus) : segment laissé tel quel (rien à contourner proprement).
-- - Ordre des disques = ordre de traitement ; chaque segment est revu après un détour (un disque voisin peut gêner).
--
-- API :
--   PathAround.Distance(a, b, center): number                       -- distance du centre au segment [a, b]
--   PathAround.Detour(points, discs, margin): { Vector2 }           -- trajet (nouvelle liste), détours compris
--   PathAround.Clear(points, discs, margin): boolean                -- aucun segment ne coupe un disque élargi

export type Disc = { center: Vector2, radius: number }

local PathAround = {}

local TRIES = 10
local GROW = 1.2

function PathAround.Distance(a: Vector2, b: Vector2, center: Vector2): number
	local ab = b - a
	local length2 = ab:Dot(ab)
	local t = if length2 > 0 then math.clamp((center - a):Dot(ab) / length2, 0, 1) else 0
	return (center - (a + ab * t)).Magnitude
end

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

local function detourPoint(a: Vector2, b: Vector2, center: Vector2, reach: number): Vector2
	local ab = b - a
	local length2 = ab:Dot(ab)
	local t = if length2 > 0 then math.clamp((center - a):Dot(ab) / length2, 0, 1) else 0
	local side = (a + ab * t) - center
	if side.Magnitude < 1e-3 then
		side = Vector2.new(-ab.Y, ab.X) -- en plein centre : côté gauche du trajet
	end
	side = side.Unit
	local scale = 1.05
	local point = center + side * reach * scale
	for _ = 1, TRIES do
		point = center + side * reach * scale
		if PathAround.Distance(a, point, center) >= reach and PathAround.Distance(point, b, center) >= reach then
			break
		end
		scale *= GROW
	end
	return point
end

function PathAround.Detour(points: { Vector2 }, discs: { Disc }, margin: number): { Vector2 }
	local out = table.clone(points)
	local extra = if finite(margin) then math.max(0, margin) else 0
	for _, disc in discs do
		local reach = disc.radius + extra
		if not finite(reach) or reach <= 0 then
			continue
		end
		local index = 1
		local guard = 0
		while index < #out and guard < 64 do
			guard += 1
			local a, b = out[index], out[index + 1]
			local outside = (a - disc.center).Magnitude >= reach and (b - disc.center).Magnitude >= reach
			if outside and PathAround.Distance(a, b, disc.center) < reach then
				table.insert(out, index + 1, detourPoint(a, b, disc.center, reach))
				index += 2
			else
				index += 1
			end
		end
	end
	return out
end

function PathAround.Clear(points: { Vector2 }, discs: { Disc }, margin: number): boolean
	for _, disc in discs do
		local reach = disc.radius + math.max(0, margin) - 1e-6
		for index = 2, #points do
			if PathAround.Distance(points[index - 1], points[index], disc.center) < reach then
				return false
			end
		end
	end
	return true
end

return table.freeze(PathAround)
