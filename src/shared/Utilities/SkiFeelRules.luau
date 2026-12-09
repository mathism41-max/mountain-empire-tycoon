--!strict
-- SkiFeelRules : règles PURES des sensations du ski (DEC-094) : rotation du corps lissée et bornée, inclinaison dans les virages, flexion des genoux, poids du chasse-neige, saut autorisé, hauteur de saut contrôlée par le serveur, gerbe de neige et traces, composition des Transform de joints. Propriétaire : lead-luau-developer.
--
-- Module pur (aucun service, aucune Instance lue ; types de données Roblox CFrame seulement) : testé par
-- tests/unit/SkiFeel.spec. Valeurs : Config/SkiFeel (proposées, à valider en Play). Utilisé par SkiController (rotation,
-- saut), SkiFeelController (animations, pose, effets) et SkiService (hauteur des sauts).
-- Conventions d'angle (repère Roblox) : lacet `yaw` = rotation autour de +Y (CFrame.Angles(0, yaw, 0)) ; regard
-- (0, 0, -1) tourné de yaw = (-sin yaw, 0, -cos yaw) ; yaw qui augmente = virage à GAUCHE. Inclinaison `lean` = rotation
-- autour de +Z du joint Root ; lean > 0 = corps penché à GAUCHE. Donc lean a le signe du taux de rotation (intérieur du
-- virage).
--
-- API :
--   SkiFeelRules.WrapAngle(a): number                         -- ramené dans ]-pi, pi]
--   SkiFeelRules.YawOf(hx, hz): number                        -- lacet d'une direction horizontale
--   SkiFeelRules.Smooth(current, target, tau, dt): number     -- lissage exponentiel (tau <= 0 : cible)
--   SkiFeelRules.StepYaw(current, target, dt, config?): (number, number)  -- (nouveau lacet, vitesse rad/s), bornée
--   SkiFeelRules.LeanTarget(speed, yawRate, gravity, config?): number     -- inclinaison visée, bornée ±MaxLean
--   SkiFeelRules.KneeTarget(speed, config?): number           -- flexion supplémentaire 0..KneeMaxExtra
--   SkiFeelRules.LandingFlex(sinceLanding, config?): number   -- flexion de réception (décroît jusqu'à 0)
--   SkiFeelRules.BrakeAmount(speed, mx, mz, hx, hz, thresholds, config?): number -- 0..1 (chasse-neige / freinage)
--   SkiFeelRules.AnimWeights(brake): (number, number)         -- poids (position, chasse-neige), somme 1
--   SkiFeelRules.JumpBlock(input, config?): JumpBlock         -- "Open" ou raison de la porte fermée (diagnostic)
--   SkiFeelRules.CanJump(input, config?): boolean            -- JumpBlock(input) == "Open"
--   SkiFeelRules.JumpSpeed(height, gravity): number           -- vitesse verticale de décollage (studs/s)
--   SkiFeelRules.RiseLimit(config?): number                   -- hauteur max. au-dessus du dernier appui (serveur)
--   SkiFeelRules.RiseVerdict(rise, config?): "Ok" | "High"
--   SkiFeelRules.SprayRate(speed, yawRate, brake, config?): number        -- particules/s
--   SkiFeelRules.TrailOn(speed, grounded, config?): boolean
--   SkiFeelRules.FxRanks(distances, config?): { [number]: boolean }       -- index -> effets actifs
--   SkiFeelRules.BaseTransform(current, lastWritten?, lastBase?): CFrame  -- pose animée de l'image (sans notre ajout)
--   SkiFeelRules.LeanTransform(lean, pivotDepth): CFrame       -- roulis autour d'un pivot sous le joint (pieds)
--   SkiFeelRules.LimbBend(angle): CFrame                       -- flexion autour de l'axe X du joint

local SkiFeel = require(script.Parent.Parent.Config.SkiFeel)

type Config = SkiFeel.SkiFeelConfig

export type Verdict = "Ok" | "High"

-- Saut autorisé ? (client, SkiController)
-- Temps écoulés : +inf (aucun saut, aucune réception depuis le chaussage) = « il y a très longtemps », porte ouverte ;
-- NaN ou valeur non numérique = 0 (porte fermée par prudence). Correctif du Play du 2026-12-09 : l'ancienne lecture
-- ramenait +inf à 0, la porte restait fermée pour toujours (aucun saut ne pouvait jamais être le premier).
export type JumpInput = {
	skiing: boolean, -- mode "Skis" (contexte « à pied », skis chaussés)
	grounded: boolean, -- Humanoid.FloorMaterial ~= Air
	onSnow: boolean, -- sol lu (SkiProbe) : neige ou piste (ruban), quelle que soit la couleur
	floorSnow: boolean?, -- Humanoid.FloorMaterial est un matériau de neige (SkiRules.SnowMaterials) : repli quand le
	-- rayon manque le sol (bosse, bord du ruban) alors que le personnage est debout sur la neige
	sinceJump: number, -- s depuis le dernier saut (+inf : jamais)
	sinceLanding: number, -- s depuis la dernière réception (+inf : jamais)
}

-- Porte du saut : "Open", ou la PREMIÈRE raison qui la ferme (dans cet ordre). Diagnostic : attribut local du Player
-- SkiFeel.Diag.JumpBlock.
export type JumpBlock = "Open" | "NotSkiing" | "Air" | "NoSnow" | "Cooldown" | "Landing"

-- État des sensations publié par SkiController à chaque image (lu par SkiFeelController ; lecture seule).
export type Feel = {
	active: boolean, -- mode "Skis" et pas de rendu réussi cette image
	speed: number, -- vitesse de glisse (studs/s)
	yawRate: number, -- rad/s : vitesse de rotation du corps (lissée, bornée) ; > 0 = virage à gauche
	brake: number, -- 0..1 : chasse-neige / freinage voulu (SkiFeelRules.BrakeAmount)
	grounded: boolean,
	onSnow: boolean,
	landedAt: number, -- os.clock() de la dernière réception (-inf : aucune)
}

local EPSILON = 1e-6
local TWO_PI = 2 * math.pi

local SkiFeelRules = {}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function num(value: number, fallback: number): number
	return if finite(value) then value else fallback
end

function SkiFeelRules.WrapAngle(a: number): number
	if not finite(a) then
		return 0
	end
	local wrapped = (a + math.pi) % TWO_PI - math.pi
	if wrapped <= -math.pi then
		wrapped += TWO_PI
	end
	return wrapped
end

-- Lacet (rad) de la direction horizontale (hx, hz) ; direction nulle ou invalide -> 0 (regard vers -Z).
function SkiFeelRules.YawOf(hx: number, hz: number): number
	if not finite(hx) or not finite(hz) or (math.abs(hx) < EPSILON and math.abs(hz) < EPSILON) then
		return 0
	end
	return math.atan2(-hx, -hz)
end

function SkiFeelRules.Smooth(current: number, target: number, tau: number, dt: number): number
	local c = num(current, 0)
	local t = num(target, c)
	local step = math.max(num(dt, 0), 0)
	if not finite(tau) or tau <= 0 then
		return t
	end
	return c + (t - c) * (1 - math.exp(-step / tau))
end

-- Un pas de rotation du corps : lissé (YawSmoothing) puis borné à MaxYawRate. Renvoie le nouveau lacet (]-pi, pi]) et
-- la vitesse de rotation réellement appliquée (rad/s, > 0 = gauche). dt nul ou invalide : aucun mouvement.
function SkiFeelRules.StepYaw(current: number, target: number, dt: number, config: Config?): (number, number)
	local c = config or SkiFeel
	local yaw = SkiFeelRules.WrapAngle(current)
	local step = math.clamp(num(dt, 0), 0, 0.25)
	if step <= 0 or not finite(target) then
		return yaw, 0
	end
	local delta = SkiFeelRules.WrapAngle(target - yaw)
	local wanted = if c.YawSmoothing > 0 then delta * (1 - math.exp(-step / c.YawSmoothing)) else delta
	local limit = c.MaxYawRate * step
	local applied = math.clamp(wanted, -limit, limit)
	return SkiFeelRules.WrapAngle(yaw + applied), applied / step
end

-- Inclinaison visée vers l'intérieur du virage : atan(gain × v × ω / g), bornée à ±MaxLean ; 0 sous LeanMinSpeed.
function SkiFeelRules.LeanTarget(speed: number, yawRate: number, gravity: number, config: Config?): number
	local c = config or SkiFeel
	local v = num(speed, 0)
	local w = num(yawRate, 0)
	local g = num(gravity, 196.2)
	if v < c.LeanMinSpeed or g <= EPSILON then
		return 0
	end
	local lean = math.atan(c.LeanGain * v * w / g)
	return math.clamp(lean, -c.MaxLean, c.MaxLean)
end

function SkiFeelRules.KneeTarget(speed: number, config: Config?): number
	local c = config or SkiFeel
	local t = math.clamp((num(speed, 0) - c.KneeFromSpeed) / (c.KneeFullSpeed - c.KneeFromSpeed), 0, 1)
	return c.KneeMaxExtra * t
end

function SkiFeelRules.LandingFlex(sinceLanding: number, config: Config?): number
	local c = config or SkiFeel
	local s = num(sinceLanding, math.huge)
	if s < 0 or s >= c.LandingSeconds then
		return 0
	end
	return c.LandingFlex * (1 - s / c.LandingSeconds)
end

-- Chasse-neige voulu, mêmes branches que SkiRules.Step : stick tiré à l'opposé de la glisse au-delà de PivotSpeed = 1 ;
-- stick relâché au-delà de SnowplowMinSpeed = SnowplowRelease ; sinon 0. Le module SkiRules n'est pas requis ici : les
-- seuils Movement (zone morte, BrakeDot, PivotSpeed) sont passés par SkiController via `brakeDot` / `pivotSpeed`.
function SkiFeelRules.BrakeAmount(
	speed: number,
	moveX: number,
	moveZ: number,
	headingX: number,
	headingZ: number,
	thresholds: { deadzone: number, brakeDot: number, pivotSpeed: number },
	config: Config?
): number
	local c = config or SkiFeel
	local v = num(speed, 0)
	local mx, mz = num(moveX, 0), num(moveZ, 0)
	local push = math.sqrt(mx * mx + mz * mz)
	if push <= thresholds.deadzone then
		return if v > c.SnowplowMinSpeed then c.SnowplowRelease else 0
	end
	local hx, hz = num(headingX, 0), num(headingZ, 0)
	local hLength = math.sqrt(hx * hx + hz * hz)
	if hLength < EPSILON then
		return 0
	end
	local dot = (hx * mx + hz * mz) / (hLength * push)
	if dot < thresholds.brakeDot and v > thresholds.pivotSpeed then
		return 1
	end
	return 0
end

-- Poids des deux boucles de même priorité (position, chasse-neige) : complémentaires, somme 1.
function SkiFeelRules.AnimWeights(brake: number): (number, number)
	local b = math.clamp(num(brake, 0), 0, 1)
	return 1 - b, b
end

-- Temps écoulé : +inf gardé (jamais arrivé), NaN / non numérique -> 0.
local function elapsed(value: unknown): number
	if typeof(value) == "number" and value == value then
		return value
	end
	return 0
end

-- Sauts sur TOUTE neige (piste de n'importe quelle couleur ou hors-piste), jamais hors neige ni en l'air.
function SkiFeelRules.JumpBlock(input: JumpInput, config: Config?): JumpBlock
	local c = config or SkiFeel
	if input.skiing ~= true then
		return "NotSkiing"
	elseif input.grounded ~= true then
		return "Air"
	elseif input.onSnow ~= true and input.floorSnow ~= true then
		return "NoSnow"
	elseif elapsed(input.sinceJump) < c.JumpCooldown then
		return "Cooldown"
	elseif elapsed(input.sinceLanding) < c.LandSettle then
		return "Landing"
	end
	return "Open"
end

function SkiFeelRules.CanJump(input: JumpInput, config: Config?): boolean
	return SkiFeelRules.JumpBlock(input, config) == "Open"
end

-- Vitesse verticale pour monter de `height` studs sous la gravité `gravity` : sqrt(2 g h). Invalide -> 0.
function SkiFeelRules.JumpSpeed(height: number, gravity: number): number
	local h, g = num(height, 0), num(gravity, 0)
	if h <= 0 or g <= 0 then
		return 0
	end
	return math.sqrt(2 * g * h)
end

function SkiFeelRules.RiseLimit(config: Config?): number
	local c = config or SkiFeel
	return c.JumpHeight * c.RiseTolerance + c.RiseSlackStuds
end

-- Hauteur des pieds au-dessus du dernier point d'appui (serveur). NaN / infini -> "Ok" (mesure inexploitable).
function SkiFeelRules.RiseVerdict(rise: number, config: Config?): Verdict
	if not finite(rise) then
		return "Ok"
	end
	return if rise > SkiFeelRules.RiseLimit(config) then "High" else "Ok"
end

-- Débit de la gerbe : virage serré (accélération latérale v × |ω|) ou freinage, au-delà de SprayMinSpeed.
function SkiFeelRules.SprayRate(speed: number, yawRate: number, brake: number, config: Config?): number
	local c = config or SkiFeel
	local v = num(speed, 0)
	if v < c.SprayMinSpeed then
		return 0
	end
	local lateral = v * math.abs(num(yawRate, 0))
	local turn = math.clamp((lateral - c.SprayTurnFrom) / (c.SprayTurnFull - c.SprayTurnFrom), 0, 1)
	local b = math.clamp(num(brake, 0), 0, 1)
	local braking = if b > c.SprayBrakeFrom then (b - c.SprayBrakeFrom) / (1 - c.SprayBrakeFrom) else 0
	return c.SprayMaxRate * math.max(turn, braking)
end

function SkiFeelRules.TrailOn(speed: number, grounded: boolean, config: Config?): boolean
	local c = config or SkiFeel
	return grounded == true and num(speed, 0) >= c.TrailMinSpeed
end

-- Effets actifs : les FxMaxSkiers skieurs les plus proches de la caméra, à moins de FxRange. `distances[i]` invalide
-- ou au-delà de la portée -> inactif. Égalités départagées par l'index (stable).
function SkiFeelRules.FxRanks(distances: { number }, config: Config?): { [number]: boolean }
	local c = config or SkiFeel
	local candidates: { number } = {}
	for index, distance in distances do
		if finite(distance) and distance >= 0 and distance <= c.FxRange then
			table.insert(candidates, index)
		end
	end
	table.sort(candidates, function(a: number, b: number): boolean
		if distances[a] == distances[b] then
			return a < b
		end
		return distances[a] < distances[b]
	end)
	local active: { [number]: boolean } = {}
	for rank, index in candidates do
		if rank > c.FxMaxSkiers then
			break
		end
		active[index] = true
	end
	return active
end

-- Pose animée de l'image pour un joint : si la valeur actuelle est exactement celle que nous avons écrite à l'image
-- précédente, l'Animator n'a pas réécrit ce joint (aucune piste ne l'anime) : on repart de la base précédente, jamais
-- de notre propre ajout (sinon il s'accumulerait à chaque image).
function SkiFeelRules.BaseTransform(current: CFrame, lastWritten: CFrame?, lastBase: CFrame?): CFrame
	if lastWritten ~= nil and lastBase ~= nil and current == lastWritten then
		return lastBase
	end
	return current
end

-- Roulis `lean` (rad, autour de +Z du joint) autour d'un pivot situé `pivotDepth` studs sous l'origine du joint (au
-- niveau des pieds) : le corps penche, les pieds restent au-dessus des skis.
function SkiFeelRules.LeanTransform(lean: number, pivotDepth: number): CFrame
	local angle = num(lean, 0)
	local depth = num(pivotDepth, 0)
	if math.abs(angle) < EPSILON then
		return CFrame.identity
	end
	return CFrame.new(0, -depth, 0) * CFrame.Angles(0, 0, angle) * CFrame.new(0, depth, 0)
end

function SkiFeelRules.LimbBend(angle: number): CFrame
	local a = num(angle, 0)
	if math.abs(a) < EPSILON then
		return CFrame.identity
	end
	return CFrame.Angles(a, 0, 0)
end

return table.freeze(SkiFeelRules)
