--!strict
-- SnowmobileObstacle : test d'obstacle de la motoneige par rayons (serveur), séparé du service pour être testé sur de vraies pièces (tests/unit/SnowmobileObstacle.spec). Propriétaire : lead-luau-developer.
--
-- Bug du 2026-12-11 (Play, nouveau début) : motoneige sortie sur la plaque d'apparition, 0 km/h, « obstacle 616 ».
-- Ancienne règle (SnowmobileService.blockedFn) : 6 rayons HORIZONTAUX partant du sol sous le CENTRE de la motoneige
-- (0,8 et 2,5 studs au-dessus), et TOUTE pièce qui collisionne touchée = mur. Deux défauts :
--   1. Sur une montée, un rayon horizontal se rapproche du sol en avançant : à 0,8 stud au départ, il passe sous le
--      dessus d'une dalle posée à plat sur la neige quelques studs plus loin (plaque : dessus à 0,3 stud de la neige ;
--      dès ≈ 6 % de pente, la dalle devient un mur dans les 6 studs de portée).
--   2. Une pièce basse franchissable (dalle d'une plaque, quai, rails à 0,85, ballast, plancher) touchée par la rangée
--      basse comptait comme un mur, même en terrain plat.
-- Règle actuelle :
--   1. Chaque rayon SUIT LE SOL : il part à `hauteur` au-dessus du terrain sous le départ et finit à `hauteur`
--      au-dessus du terrain sous le bout de la portée (pente moyenne sur ≈ 7 studs).
--   2. Une pièce touchée n'est un obstacle que si son DESSUS, mesuré par un rayon vertical à l'endroit touché, dépasse
--      le terrain de plus de Config/Snowmobile.ObstacleStepHeight. Sinon c'est une marche franchissable : le rayon
--      continue derrière elle (au plus MAX_PASS pièces basses), un vrai mur caché derrière une dalle arrête toujours.
--      Dessus introuvable (pièce plus haute que la sonde, bord vertical) : obstacle (prudent).
-- Inchangé : terrain, avatars et motoneige exclus (filtre du service), RespectCanCollide, 3 rangées × 2 hauteurs,
-- portée = pas + HalfLength. Aucun effet sur les garde-fous anti-triche (pas borné, vitesse max : SnowmobileRules).
--
-- API :
--   SnowmobileObstacle.NewProbe(world, origin, groundAt, filter): Probe
--   SnowmobileObstacle.SetFilter(probe, filter)               -- liste d'exclusion (terrain, avatars, motoneige)
--   SnowmobileObstacle.Sweep(probe, from, to, config?): (boolean, Hit?) -- bloqué ? et la pièce qui bloque
--   SnowmobileObstacle.IsLowStep(top, ground, config?): boolean -- règle pure de la marche franchissable
--   SnowmobileObstacle.Describe(hit?): string                  -- diagnostic (MET_Debug "Snowmobile")

local BuildGeometry = require(script.Parent.BuildGeometry)
local Snowmobile = require(script.Parent.Parent.Config.Snowmobile)

type Config = Snowmobile.SnowmobileConfig

export type Probe = {
	world: WorldRoot,
	origin: CFrame, -- repère de la vallée (plan local XZ en studs)
	groundAt: (Vector2) -> number?, -- hauteur MONDE du terrain sous un point local ; nil hors terrain
	params: RaycastParams, -- rayons de la motoneige (Exclude : filtre ci-dessous)
	passParams: RaycastParams, -- même filtre + pièces basses déjà franchies (rayon qui continue)
	topParams: RaycastParams, -- mesure du dessus d'une pièce touchée (Include : cette pièce seule)
	filter: { Instance },
}

-- Pièce touchée par un rayon et jugée (diagnostic : MET_Debug "Snowmobile", journal de fin de balade).
export type Hit = {
	instance: Instance,
	position: Vector3,
	above: number?, -- studs : dessus de la pièce au-dessus du terrain à l'endroit touché (nil : introuvable)
	low: boolean, -- marche franchissable
}

local SnowmobileObstacle = {}

local SIDES = { -1, 0, 1 }
local MAX_PASS = 3 -- pièces basses franchies au plus par rayon avant de conclure (bornes du coût par pas)
local TOP_PROBE = 64 -- studs : départ de la sonde verticale au-dessus du terrain (pièce plus haute : obstacle)
local INSIDE = 0.05 -- studs : la sonde verticale entre un peu dans la pièce, au-delà du point touché

-- Marche franchissable : dessus connu, au plus ObstacleStepHeight studs au-dessus du terrain à cet endroit.
function SnowmobileObstacle.IsLowStep(top: number?, ground: number?, config: Config?): boolean
	local c = config or Snowmobile
	if top == nil or ground == nil or top ~= top or ground ~= ground then
		return false
	end
	return top - ground <= c.ObstacleStepHeight
end

function SnowmobileObstacle.SetFilter(probe: Probe, filter: { Instance })
	probe.filter = filter
	probe.params.FilterDescendantsInstances = filter
end

function SnowmobileObstacle.NewProbe(
	world: WorldRoot,
	origin: CFrame,
	groundAt: (Vector2) -> number?,
	filter: { Instance }
): Probe
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local passParams = RaycastParams.new()
	passParams.FilterType = Enum.RaycastFilterType.Exclude
	passParams.RespectCanCollide = true
	local topParams = RaycastParams.new()
	topParams.FilterType = Enum.RaycastFilterType.Include
	topParams.RespectCanCollide = true
	local probe: Probe = {
		world = world,
		origin = origin,
		groundAt = groundAt,
		params = params,
		passParams = passParams,
		topParams = topParams,
		filter = filter,
	}
	SnowmobileObstacle.SetFilter(probe, filter)
	return probe
end

-- Juge la pièce touchée : dessus mesuré à la verticale du point touché (un peu à l'intérieur), terrain au même endroit.
local function judge(probe: Probe, result: RaycastResult, along: Vector3, config: Config): Hit
	local instance = result.Instance
	local flat = Vector3.new(along.X, 0, along.Z)
	local inward = if flat.Magnitude > 1e-6 then flat.Unit * INSIDE else Vector3.zero
	local at = result.Position + inward
	local ground = probe.groundAt(BuildGeometry.ToLocal(probe.origin, at))
	local top: number? = nil
	if ground ~= nil then
		probe.topParams.FilterDescendantsInstances = { instance }
		local start = Vector3.new(at.X, ground + TOP_PROBE, at.Z)
		local down = probe.world:Raycast(start, Vector3.new(0, -(TOP_PROBE + 8), 0), probe.topParams)
		top = if down then down.Position.Y else nil
	end
	return {
		instance = instance,
		position = result.Position,
		above = if top ~= nil and ground ~= nil then top - ground else nil,
		low = SnowmobileObstacle.IsLowStep(top, ground, config),
	}
end

-- Un rayon : premier obstacle (pièce haute) le long de `vector`, en traversant au plus MAX_PASS pièces basses.
-- Renvoie (obstacle?, dernière pièce basse franchie?).
local function cast(probe: Probe, start: Vector3, vector: Vector3, config: Config): (Hit?, Hit?)
	local result = probe.world:Raycast(start, vector, probe.params)
	if result == nil then
		return nil, nil
	end
	local hit = judge(probe, result, vector, config)
	if not hit.low then
		return hit, nil
	end
	local skipped = { hit.instance }
	local lastLow = hit
	for _ = 1, MAX_PASS do
		local list = table.clone(probe.filter)
		for _, instance in skipped do
			table.insert(list, instance)
		end
		probe.passParams.FilterDescendantsInstances = list
		local again = probe.world:Raycast(start, vector, probe.passParams)
		if again == nil then
			return nil, lastLow
		end
		local further = judge(probe, again, vector, config)
		if not further.low then
			return further, lastLow
		end
		lastLow = further
		table.insert(skipped, further.instance)
	end
	-- Encore des pièces basses après MAX_PASS : prudence, on s'arrête (jamais de traversée non vérifiée).
	local stop: Hit = { instance = lastLow.instance, position = lastLow.position, above = lastLow.above, low = false }
	return stop, nil
end

-- Obstacle entre deux positions locales (`from` -> `to`), jusqu'à HalfLength au-delà de l'arrivée : rayons sur les deux
-- flancs et au centre, aux hauteurs ObstacleHeight et ObstacleLowHeight AU-DESSUS DU SOL, en suivant sa pente.
-- Terrain absent sous le départ : bloqué (comme avant). Renvoie (bloqué, pièce qui bloque ou dernière pièce basse).
function SnowmobileObstacle.Sweep(probe: Probe, from: Vector2, to: Vector2, config: Config?): (boolean, Hit?)
	local c = config or Snowmobile
	local delta = to - from
	local distance = delta.Magnitude
	if distance < 1e-6 or distance ~= distance then
		return false, nil
	end
	local dir = delta / distance
	local groundFrom = probe.groundAt(from)
	if groundFrom == nil then
		return true, nil
	end
	local reach = from + dir * (distance + c.HalfLength)
	local groundReach = probe.groundAt(reach) or groundFrom
	local right = Vector2.new(-dir.Y, dir.X)
	local passed: Hit? = nil
	for _, side in SIDES do
		local offset = right * (side * c.ObstacleHalfWidth)
		local a = BuildGeometry.ToWorldFlat(probe.origin, from + offset)
		local b = BuildGeometry.ToWorldFlat(probe.origin, reach + offset)
		for _, height in { c.ObstacleHeight, c.ObstacleLowHeight } do
			local start = Vector3.new(a.X, groundFrom + height, a.Z)
			local finish = Vector3.new(b.X, groundReach + height, b.Z)
			local blocking, low = cast(probe, start, finish - start, c)
			if blocking then
				return true, blocking
			end
			passed = low or passed
		end
	end
	return false, passed
end

-- Diagnostic lisible : « Workspace.….Colliders.Plate (dessus 0.3 au-dessus du sol, franchie) ».
function SnowmobileObstacle.Describe(hit: Hit?): string
	if hit == nil then
		return "aucune"
	end
	local above = if hit.above then `{math.round(hit.above * 100) / 100}` else "?"
	local verdict = if hit.low then "franchie" else "obstacle"
	return `{hit.instance:GetFullName()} (dessus {above} au-dessus du sol, {verdict})`
end

return table.freeze(SnowmobileObstacle)
