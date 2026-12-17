--!strict
-- Propriétaire : lead-luau-developer
-- HandsOnShapes : les 2 formes prédéfinies de la 1re piste verte (nouvelle boucle du début, 2026-12-17, PROVISOIRE,
-- derrière l'interrupteur de session MET_Debug « HandsOnShapes »). Règles pures : aucune instance, aucun argent.
--
-- - "S"    : le tracé conseillé tel quel (celui que la plaque pose depuis toujours).
-- - "Soft" : « droite douce » : mêmes extrémités, chaque point intermédiaire ramené à mi-chemin de la ligne droite
--            entre les deux bouts (deux fois moins sinueux). Le téléski, calé sur les bouts, ne change pas.
-- - Le client n'envoie QUE l'identifiant de la forme (Remote HandsOnShape) ; le serveur reconstruit les points
--   depuis le tracé de la Config et les passe au contrôle habituel d'une piste (SlopeRules.Check).
-- - La forme n'est pas sauvegardée à part : une piste est sauvegardée par ses points, Identify la retrouve.
--
-- API publique :
--   HandsOnShapes.Ids / Default / SoftFactor
--   HandsOnShapes.Valid(value): boolean ; HandsOnShapes.ValidArgs(...): boolean (validateur de la Remote)
--   HandsOnShapes.Other(id): Id
--   HandsOnShapes.Points(guide, id): { Vector2 }
--   HandsOnShapes.Identify(guide, points, tolerance): Id?
--   HandsOnShapes.Length(points) / Sinuosity(points) / Distance(points, p) / Crosses(a, b) / Inside(points, min, max)

local HandsOnShapes = {}

export type Id = "S" | "Soft"

HandsOnShapes.Ids = table.freeze({ "S", "Soft" } :: { Id })
HandsOnShapes.Default = "S" :: Id
HandsOnShapes.SoftFactor = 0.5 -- part de l'écart à la ligne droite gardée par « droite douce »

function HandsOnShapes.Valid(value: unknown): boolean
	return typeof(value) == "string" and table.find(HandsOnShapes.Ids, value :: any) ~= nil
end

-- Validateur de la Remote HandsOnShape : UN argument, une des deux chaînes, rien d'autre.
function HandsOnShapes.ValidArgs(...: unknown): boolean
	return select("#", ...) == 1 and HandsOnShapes.Valid((...))
end

function HandsOnShapes.Other(id: unknown): Id
	return if id == "S" then "Soft" else "S"
end

-- Point de la ligne droite a -> b le plus proche de p (borné aux deux bouts).
local function onSegment(a: Vector2, b: Vector2, p: Vector2): Vector2
	local ab = b - a
	local squared = ab.X * ab.X + ab.Y * ab.Y
	if squared <= 0 then
		return a
	end
	local t = math.clamp(((p.X - a.X) * ab.X + (p.Y - a.Y) * ab.Y) / squared, 0, 1)
	return a + ab * t
end

-- Points de la forme, toujours une COPIE. Forme inconnue ou tracé trop court : le tracé tel quel.
function HandsOnShapes.Points(guide: { Vector2 }, id: unknown): { Vector2 }
	local out = table.clone(guide)
	if id ~= "Soft" or #guide < 3 then
		return out
	end
	local first, last = guide[1], guide[#guide]
	for index = 2, #guide - 1 do
		local straight = onSegment(first, last, guide[index])
		out[index] = straight + (guide[index] - straight) * HandsOnShapes.SoftFactor
	end
	return out
end

-- Forme d'une piste posée (ses points de contrôle), à `tolerance` près (même unité que les points) ; nil : ni
-- l'une ni l'autre (ancien tracé libre, autre piste).
function HandsOnShapes.Identify(guide: { Vector2 }, points: { Vector2 }, tolerance: number): Id?
	if #guide < 2 or #points ~= #guide then
		return nil
	end
	for _, id in HandsOnShapes.Ids do
		local wanted = HandsOnShapes.Points(guide, id)
		local same = true
		for index, point in points do
			if (point - wanted[index]).Magnitude > tolerance then
				same = false
				break
			end
		end
		if same then
			return id
		end
	end
	return nil
end

function HandsOnShapes.Length(points: { Vector2 }): number
	local total = 0
	for index = 2, #points do
		total += (points[index] - points[index - 1]).Magnitude
	end
	return total
end

-- Plus petite distance d'un point au tracé.
function HandsOnShapes.Distance(points: { Vector2 }, p: Vector2): number
	local best = math.huge
	for index = 2, #points do
		best = math.min(best, (p - onSegment(points[index - 1], points[index], p)).Magnitude)
	end
	if #points == 1 then
		best = (p - points[1]).Magnitude
	end
	return best
end

-- Sinuosité : plus grand écart d'un point du tracé à la ligne droite entre ses deux bouts.
function HandsOnShapes.Sinuosity(points: { Vector2 }): number
	local worst = 0
	if #points < 3 then
		return worst
	end
	local first, last = points[1], points[#points]
	for index = 2, #points - 1 do
		worst = math.max(worst, (points[index] - onSegment(first, last, points[index])).Magnitude)
	end
	return worst
end

local function side(a: Vector2, b: Vector2, c: Vector2): number
	return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
end

local function between(a: Vector2, b: Vector2, c: Vector2): boolean
	return math.min(a.X, b.X) <= c.X
		and c.X <= math.max(a.X, b.X)
		and math.min(a.Y, b.Y) <= c.Y
		and c.Y <= math.max(a.Y, b.Y)
end

local function segmentsTouch(a: Vector2, b: Vector2, c: Vector2, d: Vector2): boolean
	local d1, d2, d3, d4 = side(c, d, a), side(c, d, b), side(a, b, c), side(a, b, d)
	if ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0)) then
		return true
	end
	return (d1 == 0 and between(c, d, a))
		or (d2 == 0 and between(c, d, b))
		or (d3 == 0 and between(a, b, c))
		or (d4 == 0 and between(a, b, d))
end

-- Deux tracés se croisent ou se touchent.
function HandsOnShapes.Crosses(a: { Vector2 }, b: { Vector2 }): boolean
	for i = 2, #a do
		for j = 2, #b do
			if segmentsTouch(a[i - 1], a[i], b[j - 1], b[j]) then
				return true
			end
		end
	end
	return false
end

-- Tous les points dans le rectangle [min ; max] (bords compris).
function HandsOnShapes.Inside(points: { Vector2 }, min: Vector2, max: Vector2): boolean
	for _, p in points do
		if p.X < min.X or p.X > max.X or p.Y < min.Y or p.Y > max.Y then
			return false
		end
	end
	return #points > 0
end

return HandsOnShapes
