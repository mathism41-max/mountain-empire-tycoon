--!strict
-- PlazaLoopRules : tour à sens unique de la place du nouveau début (DEC-137 point 1) : où poser la prochaine empreinte de la Lueur pour que le chemin suive le tour (arche, café, guichet, téléski, buvette, arche) au lieu d'aller tout droit. Pur. Propriétaire : lead-luau-developer.
-- Spécification : docs/ui/NOUVEAU_DEBUT_INTERFACE.md §1 ; valeurs : Config/NewStart.PlayerLoop ; tests :
-- tests/unit/NewStartUi.spec.
--
-- Règles :
-- - Le tour est une boucle FERMÉE de points de passage (dans le sens du tour). Joueur et cible sont projetés sur le
--   tour (point le plus proche). Si l'un des deux est à plus de `near` du tour : ligne droite vers la cible (aucun
--   changement par rapport à aujourd'hui : apparition, quai, pistes, village).
-- - Sens du tour, sauf si le chemin à rebours est au plus `backwardShare` fois le chemin dans le sens du tour
--   (0 = sens unique strict). Égalité : sens du tour.
-- - La cible est visée directement si elle est avant le prochain point de passage ; sinon on vise ce point (ou le
--   suivant s'il est déjà à moins de `reached`).
-- - Unités libres (mètres ou studs) : `Scaled` met les valeurs de la Config à l'échelle.
--
-- API :
--   PlazaLoopRules.Build(points): Loop?                       -- nil si moins de 3 points ou longueur nulle
--   PlazaLoopRules.Project(loop, p): (along, distance)         -- abscisse sur le tour, distance au tour
--   PlazaLoopRules.Route(loop, feet, target, options): (Vector2, Route)
--   PlazaLoopRules.Scaled(spec, factor): (Loop?, Options)      -- Config/NewStart.PlayerLoop -> tour et options

local NewStartTypes = require(script.Parent.Parent.Types.NewStart)

export type Loop = {
	points: { Vector2 },
	starts: { number }, -- abscisse du point i (starts[1] = 0)
	total: number,
}

export type Options = { near: number, backwardShare: number, reached: number }

export type Route = "Direct" | "Forward" | "Backward"

local PlazaLoopRules = {}

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

function PlazaLoopRules.Build(points: { Vector2 }): Loop?
	if #points < 3 then
		return nil
	end
	local starts: { number } = {}
	local total = 0
	for index, point in points do
		starts[index] = total
		local nextPoint = points[index % #points + 1]
		total += (nextPoint - point).Magnitude
	end
	if not finite(total) or total <= 0 then
		return nil
	end
	return { points = table.clone(points), starts = starts, total = total }
end

-- Abscisse (0 <= along < total) du point du tour le plus proche de `p`, et distance de `p` au tour.
function PlazaLoopRules.Project(loop: Loop, p: Vector2): (number, number)
	local bestAlong, bestDistance = 0, math.huge
	local count = #loop.points
	for index = 1, count do
		local a = loop.points[index]
		local b = loop.points[index % count + 1]
		local segment = b - a
		local length = segment.Magnitude
		local t = if length > 0 then math.clamp((p - a):Dot(segment) / (length * length), 0, 1) else 0
		local closest = a + segment * t
		local distance = (p - closest).Magnitude
		if distance < bestDistance then
			bestDistance = distance
			bestAlong = loop.starts[index] + t * length
		end
	end
	if bestAlong >= loop.total then
		bestAlong -= loop.total
	end
	return bestAlong, bestDistance
end

-- Distance le long du tour, dans le sens du tour, de `from` à `to` (0 <= résultat < total).
local function ahead(loop: Loop, from: number, to: number): number
	local d = (to - from) % loop.total
	return if d ~= d then 0 else d
end

-- Point à viser pour aller de `feet` vers `target` en suivant le tour.
function PlazaLoopRules.Route(loop: Loop, feet: Vector2, target: Vector2, options: Options): (Vector2, Route)
	local fromAlong, fromDistance = PlazaLoopRules.Project(loop, feet)
	local toAlong, toDistance = PlazaLoopRules.Project(loop, target)
	if fromDistance > options.near or toDistance > options.near then
		return target, "Direct"
	end
	local forward = ahead(loop, fromAlong, toAlong)
	local backward = loop.total - forward
	if forward <= 0 or backward <= 0 then
		return target, "Direct"
	end
	local share = math.clamp(if finite(options.backwardShare) then options.backwardShare else 0, 0, 1)
	local goBack = share > 0 and backward <= share * forward and backward < forward
	local remaining = if goBack then backward else forward
	local count = #loop.points
	-- Segment du joueur : celui qui commence au point `current`.
	local current = 1
	for i = count, 1, -1 do
		if loop.starts[i] <= fromAlong then
			current = i
			break
		end
	end
	-- Points de passage rencontrés dans le sens choisi (à rebours : le début du segment, puis les précédents ; sinon :
	-- la fin du segment, puis les suivants) : le premier à plus de `reached`, s'il est avant la cible.
	for step = 0, count - 1 do
		local index = if goBack then (current - 1 - step) % count + 1 else (current + step) % count + 1
		local at = loop.starts[index]
		local distance = if goBack then ahead(loop, at, fromAlong) else ahead(loop, fromAlong, at)
		if distance >= remaining then
			break -- la cible est avant ce point : on la vise
		end
		if distance > options.reached then
			return loop.points[index], if goBack then "Backward" else "Forward"
		end
	end
	return target, "Direct"
end

-- Config (mètres) mise à l'échelle (`factor` studs par mètre, par exemple).
function PlazaLoopRules.Scaled(spec: NewStartTypes.PlayerLoopSpec, factor: number): (Loop?, Options)
	local points: { Vector2 } = {}
	for _, point in spec.points do
		table.insert(points, point * factor)
	end
	return PlazaLoopRules.Build(points),
		{
			near = spec.nearMeters * factor,
			backwardShare = spec.backwardShare,
			reached = spec.reachedMeters * factor,
		}
end

return PlazaLoopRules
