--!strict
-- HandsOnTrack : règles PURES du storyboard de la boucle du début (2026-12-17, Features.HandsOnStart éteint par défaut) : téléski du début raccourci (« petite verte »), tracés des vertes A, B et C hors du couloir du téléski et sans se croiser, choix du 1er skieur d'une piste achetée (le dernier client servi), planque du PC (vue 1re personne dans la pièce). Aucune Instance, aucun service. Propriétaire : lead-luau-developer.
--
-- - Unités : chaque fonction travaille dans l'unité des points qu'on lui donne (mètres de la Config ou studs) ; les
--   seuls réglages en studs de la Config (LiftCorridorStuds) sont convertis par l'appelant.
-- - Téléski du début : la ligne FIXE de Config/NewStart (gare aval, gare amont) est gardée sur LiftTopShare de sa
--   longueur depuis la gare aval, jamais plus courte que la longueur minimale d'un téléski (+ marge). Le serveur ne
--   pose la ligne courte que si la 1re piste y est reliée (LiftTop) : un ancien profil garde la ligne entière.
-- - Couloir réservé : aucun point ni segment d'une piste à moins de `half` de la ligne du téléski (ClearOfLift).
-- - Tests : tests/unit/HandsOnTrack.spec.
--
-- API :
--   HandsOnTrack.SegmentGap(a, b, c, d): number          -- distance entre deux segments (0 s'ils se touchent)
--   HandsOnTrack.LiftGap(path, bottom, top): number      -- plus petite distance d'un tracé à la ligne du téléski
--   HandsOnTrack.ClearOfLift(path, bottom, top, half): boolean
--   HandsOnTrack.PathsGap(a, b): number                  -- plus petite distance entre deux tracés (0 s'ils se croisent)
--   HandsOnTrack.ShortLift(bottom, top, share, minLength): Vector2   -- gare amont raccourcie
--   HandsOnTrack.Linked(path, bottom, top, reach): boolean
--   HandsOnTrack.LiftTop(path?, bottom, top, share, minLength, reach): Vector2  -- gare amont à poser pour ce tracé
--   HandsOnTrack.GreenA(): { Vector2 } / GreenAStuds(studsPerMeter): { Vector2 }
--   HandsOnTrack.FirstSkier(last, now, keepSeconds): number?
--   HandsOnTrack.InRoom(room, size, point, margin): boolean
--   HandsOnTrack.RoomMode(on, alive, inside, held): "First" | "Normal" | "Soft"
--   HandsOnTrack.RoomDoor(room, mat, axis): Vector2      -- sens de la porte, aligné sur le guichet
--   HandsOnTrack.ZoomBack(zoom): number                  -- zoom rendu en sortant de la pièce

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

local HandsOnTrack = {}

-- Marge au-dessus de la longueur minimale d'un téléski : la longueur mesurée suit le relief et l'arrondi des gares.
HandsOnTrack.MinLengthSlack = 10

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function cross(a: Vector2, b: Vector2): number
	return a.X * b.Y - a.Y * b.X
end

-- Point du segment a -> b le plus proche de p.
local function closest(a: Vector2, b: Vector2, p: Vector2): Vector2
	local ab = b - a
	local squared = ab:Dot(ab)
	if squared <= 0 then
		return a
	end
	return a + ab * math.clamp((p - a):Dot(ab) / squared, 0, 1)
end

local function pointGap(a: Vector2, b: Vector2, p: Vector2): number
	return (p - closest(a, b, p)).Magnitude
end

-- Les segments [a ; b] et [c ; d] se coupent ou se touchent.
local function touch(a: Vector2, b: Vector2, c: Vector2, d: Vector2): boolean
	local r, s = b - a, d - c
	local denominator = cross(r, s)
	if math.abs(denominator) < 1e-12 then
		return false -- parallèles : la distance des bouts suffit (elle vaut 0 s'ils se recouvrent)
	end
	local t = cross(c - a, s) / denominator
	local u = cross(c - a, r) / denominator
	return t >= 0 and t <= 1 and u >= 0 and u <= 1
end

function HandsOnTrack.SegmentGap(a: Vector2, b: Vector2, c: Vector2, d: Vector2): number
	if touch(a, b, c, d) then
		return 0
	end
	return math.min(pointGap(c, d, a), pointGap(c, d, b), pointGap(a, b, c), pointGap(a, b, d))
end

-- Plus petite distance entre un tracé (points du haut vers le bas) et la ligne du téléski. Un seul point : sa distance.
function HandsOnTrack.LiftGap(path: { Vector2 }, bottom: Vector2, top: Vector2): number
	if #path == 0 then
		return math.huge
	end
	local best = pointGap(bottom, top, path[1])
	for index = 2, #path do
		best = math.min(best, HandsOnTrack.SegmentGap(path[index - 1], path[index], bottom, top))
	end
	return best
end

-- Aucun point ni segment du tracé dans le couloir réservé (`half` de chaque côté de la ligne du téléski).
function HandsOnTrack.ClearOfLift(path: { Vector2 }, bottom: Vector2, top: Vector2, half: number): boolean
	return #path >= 2 and HandsOnTrack.LiftGap(path, bottom, top) > half
end

-- Plus petite distance entre deux tracés ; 0 s'ils se croisent ou se touchent.
function HandsOnTrack.PathsGap(a: { Vector2 }, b: { Vector2 }): number
	local best = math.huge
	for i = 2, #a do
		for j = 2, #b do
			best = math.min(best, HandsOnTrack.SegmentGap(a[i - 1], a[i], b[j - 1], b[j]))
		end
	end
	return best
end

-- Gare amont gardée sur `share` de la ligne depuis la gare aval, jamais à moins de `minLength` (+ marge) de celle-ci,
-- ni au-delà de la gare amont d'origine. Réglage invalide : la ligne entière.
function HandsOnTrack.ShortLift(bottom: Vector2, top: Vector2, share: number, minLength: number): Vector2
	local span = top - bottom
	local length = span.Magnitude
	if length <= 0 or not finite(share) or not finite(minLength) then
		return top
	end
	local wanted = math.max(length * math.clamp(share, 0, 1), minLength + HandsOnTrack.MinLengthSlack)
	if wanted >= length then
		return top
	end
	return bottom + span.Unit * wanted
end

-- Le tracé part près de la gare amont et arrive près de la gare aval (même règle que StationRules.IsLinked).
function HandsOnTrack.Linked(path: { Vector2 }, bottom: Vector2, top: Vector2, reach: number): boolean
	if #path < 2 then
		return false
	end
	return (path[1] - top).Magnitude <= reach and (path[#path] - bottom).Magnitude <= reach
end

-- Gare amont à poser pour la 1re piste `path` : la ligne courte si la piste y est reliée, sinon la ligne entière
-- (ancien profil dont la piste suit l'ancien tracé : le téléski reste celui d'avant).
function HandsOnTrack.LiftTop(
	path: { Vector2 }?,
	bottom: Vector2,
	top: Vector2,
	share: number,
	minLength: number,
	reach: number
): Vector2
	local short = HandsOnTrack.ShortLift(bottom, top, share, minLength)
	if path ~= nil and HandsOnTrack.Linked(path, bottom, short, reach) then
		return short
	end
	return top
end

-- Tracé de la verte A de la boucle du début (mètres, du haut vers le bas) : une COPIE.
function HandsOnTrack.GreenA(): { Vector2 }
	return table.clone(HandsOnStart.GreenAPath)
end

local greenAStuds: { [number]: { Vector2 } } = {}

-- Même tracé en studs du plan local (comme NewStartLayout.GuideSlopeStuds) ; table gelée, gardée par échelle.
function HandsOnTrack.GreenAStuds(studsPerMeter: number): { Vector2 }
	local found = greenAStuds[studsPerMeter]
	if found == nil then
		local out = table.create(#HandsOnStart.GreenAPath)
		for index, point in HandsOnStart.GreenAPath do
			out[index] = point * studsPerMeter
		end
		found = table.freeze(out)
		greenAStuds[studsPerMeter] = found
	end
	return found
end

-- 1er skieur d'une piste achetée : le dernier client servi (son numéro), s'il a été servi il y a au plus
-- `keepSeconds` ; sinon nil (skieurs ordinaires de la mini-cinématique). Jamais deux fois le même : l'appelant
-- oublie `last` dès qu'il l'a pris.
export type Served = { id: number, at: number }

function HandsOnTrack.FirstSkier(last: Served?, now: number, keepSeconds: number): number?
	if last == nil or not finite(last.id) or not finite(last.at) or not finite(now) then
		return nil
	end
	local waited = now - last.at
	if waited < 0 or waited > keepSeconds then
		return nil
	end
	return last.id
end

-- `point` est dans la boîte `room` (centre et orientation) de taille `size`, agrandie de `margin` de chaque côté.
function HandsOnTrack.InRoom(room: CFrame, size: Vector3, point: Vector3, margin: number): boolean
	local p = room:PointToObjectSpace(point)
	local half = size / 2 + Vector3.new(margin, margin, margin)
	return math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z
end

-- Caméra dans la planque : "First" (1re personne : joueur vivant dans la pièce, boucle allumée, caméra libre) ;
-- "Soft" (un autre tient la caméra, l'écran du PC par exemple : les bornes du zoom sont rendues sans pousser la
-- caméra, la vue reprend à la fermeture) ; "Normal" (sortie, mort, boucle éteinte : tout est rendu).
export type RoomMode = "First" | "Normal" | "Soft"

function HandsOnTrack.RoomMode(on: boolean, alive: boolean, inside: boolean, held: boolean): RoomMode
	if not on or not alive or not inside then
		return "Normal"
	end
	return if held then "Soft" else "First"
end

-- Sens de la porte de la planque (unitaire) : vers le tapis, ramené au plus proche des 4 sens du guichet (la pièce
-- est alignée sur lui). `axis` : du guichet vers le côté employé.
function HandsOnTrack.RoomDoor(room: Vector2, mat: Vector2, axis: Vector2): Vector2
	local wanted = mat - room
	local unit = if axis.Magnitude > 1e-6 then axis.Unit else Vector2.new(0, 1)
	if wanted.Magnitude < 1e-6 then
		return -unit
	end
	local side = Vector2.new(-unit.Y, unit.X)
	local best, bestDot = -unit, -math.huge
	for _, option in { unit, -unit, side, -side } do
		local dot = option:Dot(wanted)
		if dot > bestDot then
			best, bestDot = option, dot
		end
	end
	return best
end

-- Zoom rendu en sortant de la pièce : celui d'avant l'entrée, borné (jamais collé au personnage, jamais trop loin).
function HandsOnTrack.ZoomBack(zoom: unknown): number
	if not finite(zoom) then
		return 12
	end
	return math.clamp(zoom :: number, 6, 24)
end

return HandsOnTrack
