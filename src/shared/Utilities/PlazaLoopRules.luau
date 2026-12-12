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
-- - Pli du tour (QA 2026-12-12, I-3) : le retour gare aval -> buvette passe à 5 m du tapis du guichet. Un joueur à
--   moins de `fold` d'une AUTRE partie du tour (plus loin le long du tour que FOLD_RATIO fois sa distance : pas le
--   segment voisin d'un coin) se rattache à elle si le chemin est au plus `backwardShare` fois le chemin depuis le
--   point le plus proche (même règle « 2 fois plus court » que le rebours) : un pas de côté près du guichet n'inverse
--   plus le sens, et une marche normale le long du tour ne coupe pas les coins.
-- - À rebours vers une cible proche (au plus `near` en ligne droite) : ligne droite, toujours plus courte (jamais
--   « remonter le tour » pour une cible à côté). Dans le sens du tour, le détour reste (il contourne le guichet).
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

-- `fold` : absent ou 0 = pas de rattachement à une autre partie du tour (comportement d'avant le 2026-12-12).
export type Options = { near: number, backwardShare: number, reached: number, fold: number? }

export type Route = "Direct" | "Forward" | "Backward"

type Candidate = { along: number, distance: number }

local PlazaLoopRules = {}

-- Une autre partie du tour compte comme un pli si elle est plus loin LE LONG du tour que ce multiple de sa distance au
-- joueur (deux segments voisins d'un coin sont proches le long du tour : ce n'est pas un pli).
local FOLD_RATIO = 3

-- Part de la longueur du tour sous laquelle un point de passage et la cible comptent comme au même endroit le long du
-- tour (1e-4 : 1,5 cm sur 153 m ; l'erreur float32 des abscisses est de l'ordre de 1e-5 m).
local BOUNDARY_SHARE = 1e-4

-- UI/PadGuide : en deçà de cette distance de la cible, les empreintes s'effacent (le bouton suffit). `reachedMeters` de
-- la Config doit rester au-delà (sinon le point de passage serait « atteint » sans empreinte pour y mener).
PlazaLoopRules.FootprintsClearMeters = 3

local function finite(value: number): boolean
	return value == value and value > -math.huge and value < math.huge
end

-- Projection de `p` sur chaque segment (abscisse 0 <= along < total, distance) ; indice du plus proche.
local function candidates(loop: Loop, p: Vector2): ({ Candidate }, number)
	local list: { Candidate } = {}
	local best = 1
	local count = #loop.points
	for index = 1, count do
		local a = loop.points[index]
		local b = loop.points[index % count + 1]
		local segment = b - a
		local length = segment.Magnitude
		local t = if length > 0 then math.clamp((p - a):Dot(segment) / (length * length), 0, 1) else 0
		local closest = a + segment * t
		local along = loop.starts[index] + t * length
		if along >= loop.total then
			along -= loop.total
		end
		list[index] = { along = along, distance = (p - closest).Magnitude }
		if list[index].distance < list[best].distance then
			best = index
		end
	end
	return list, best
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
	local list, best = candidates(loop, p)
	return list[best].along, list[best].distance
end

-- Distance le long du tour, dans le sens du tour, de `from` à `to` (0 <= résultat < total).
local function ahead(loop: Loop, from: number, to: number): number
	local d = (to - from) % loop.total
	return if d ~= d then 0 else d
end

-- Sens et longueur le long du tour de `fromAlong` à `toAlong` (0 : même point, à viser directement).
local function plan(loop: Loop, fromAlong: number, toAlong: number, share: number): (boolean, number)
	local forward = ahead(loop, fromAlong, toAlong)
	local backward = loop.total - forward
	if forward <= 0 or backward <= 0 then
		return false, 0
	end
	local goBack = share > 0 and backward <= share * forward and backward < forward
	return goBack, if goBack then backward else forward
end

-- Point à viser pour aller de `feet` vers `target` en suivant le tour.
function PlazaLoopRules.Route(loop: Loop, feet: Vector2, target: Vector2, options: Options): (Vector2, Route)
	local list, best = candidates(loop, feet)
	local fromAlong, fromDistance = list[best].along, list[best].distance
	local toAlong, toDistance = PlazaLoopRules.Project(loop, target)
	if fromDistance > options.near or toDistance > options.near then
		return target, "Direct"
	end
	local share = math.clamp(if finite(options.backwardShare) then options.backwardShare else 0, 0, 1)
	local goBack, remaining = plan(loop, fromAlong, toAlong, share)
	local cost = fromDistance + remaining + toDistance
	-- Pli du tour (I-3) : une autre partie du tour, tout près, qui fait un chemin au moins 2 fois plus court.
	local fold = options.fold
	if fold and finite(fold) and fold > 0 and share > 0 then
		local bestAlong = fromAlong
		for index, candidate in list do
			if index ~= best and candidate.distance <= fold then
				local gap = ahead(loop, candidate.along, bestAlong)
				gap = math.min(gap, loop.total - gap)
				if gap > FOLD_RATIO * candidate.distance then
					local back, length = plan(loop, candidate.along, toAlong, share)
					local total = candidate.distance + length + toDistance
					if total < cost and total <= share * cost then
						fromAlong, goBack, remaining, cost = candidate.along, back, length, total
					end
				end
			end
		end
	end
	if remaining <= 0 then
		return target, "Direct"
	end
	-- À rebours vers une cible proche : tout droit (plus court que de remonter le tour).
	local straight = (target - feet).Magnitude
	if goBack and straight <= options.near and straight < cost then
		return target, "Direct"
	end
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
	-- Cible projetée SUR un point de passage (café, arche) : les deux distances sont égales au calcul près ; les
	-- Vector2 sont en float32, l'arrondi pouvait viser ce point au lieu de la cible et changer la route selon la
	-- position des pieds (QA RunAll 2026-12-12). Marge relative : même effet en mètres et en studs.
	local margin = loop.total * BOUNDARY_SHARE
	for step = 0, count - 1 do
		local index = if goBack then (current - 1 - step) % count + 1 else (current + step) % count + 1
		local at = loop.starts[index]
		local distance = if goBack then ahead(loop, at, fromAlong) else ahead(loop, fromAlong, at)
		if distance >= remaining - margin then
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
			fold = spec.foldMeters * factor,
		}
end

return PlazaLoopRules
