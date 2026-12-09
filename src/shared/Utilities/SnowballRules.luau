--!strict
-- SnowballRules : règles PURES des boules de neige (cadence, plafonds, zones sans boules, réglage de la cible, validation de l'intention, trajet). Propriétaire : lead-luau-developer.
-- Contrat : Types/Gadget. Valeurs : Config/Snowball. Spécification : ECONOMIE_BOUTIQUE_V2 §16.5.6 (DEC-097 points 10, 11).
-- Aucun service ni Instance (sauf types de données Vector3 / CFrame) : utilisé par Services/SnowballService (serveur,
-- décide), Controllers/SnowballController (client, rejoue le trajet) et tests/unit/Snowball.spec.
-- Aucune fonction de ce module ne reçoit ni ne renvoie d'argent, de satisfaction, d'XP ou de récompense.
--
-- API :
--   SnowballRules.NewState(): ThrowState
--   SnowballRules.Prune(state, now)                                   -- retire boules atterries et tirs de plus de 60 s
--   SnowballRules.InFlight(state, now): number
--   SnowballRules.CheckCadence(state, spec, now, serverInFlight): ThrowRefusal?   -- nil = tir permis (ne modifie rien)
--   SnowballRules.Commit(state, spec, now, landTimes)                 -- enregistre un tir accepté (une date par boule)
--   SnowballRules.TryThrow(state, spec, now, serverInFlight, flightTime): ThrowRefusal?  -- Check + Commit (tests)
--   SnowballRules.ZoneBlock(ctx): ZoneBlock?                          -- zone sans boules (lanceur ou cible)
--   SnowballRules.IsBusyFlags(value): boolean
--   SnowballRules.CanHit(policy, isFriend, sameUser, targetProtected): boolean
--   SnowballRules.IsThrowRequest(...): boolean                        -- schéma exact de SnowballThrow (origine, direction)
--   SnowballRules.OriginOk(origin, rootPosition, maxOffset): boolean
--   SnowballRules.InsideBox(point, cframe, size): boolean             -- volume sans boules (pièce étiquetée)
--   SnowballRules.BurstDirections(direction, balls): { Vector3 }      -- rafale déterministe (aucun hasard)
--   SnowballRules.FlightTime(spec): number / SnowballRules.PositionAt(origin, velocity, gravity, t): Vector3
--   SnowballRules.Segments(origin, velocity, gravity, duration, samples): { Segment }
--   SnowballRules.Outcome(kind, target, point, time): BallOutcome / SnowballRules.FlightBall(velocity, delay, outcome)

local Gadget = require(script.Parent.Parent.Types.Gadget)
local SettingsTypes = require(script.Parent.Parent.Types.Settings)
local Snowball = require(script.Parent.Parent.Config.Snowball)

type GadgetSpec = Gadget.GadgetSpec
type ZoneContext = Gadget.ZoneContext
type ZoneBlockReason = Gadget.ZoneBlock
type ThrowRefusal = Gadget.ThrowRefusal
type OutcomeKind = Gadget.OutcomeKind
type BallOutcome = Gadget.BallOutcome
type FlightBall = Gadget.FlightBall

-- État de cadence d'un joueur (mémoire du serveur seulement, jamais sauvegardé).
export type ThrowState = {
	lastShotAt: number, -- os.clock() du dernier tir accepté (-inf au départ)
	recent: { number }, -- os.clock() de chaque boule lancée (60 dernières s)
	landing: { number }, -- os.clock() d'atterrissage de chaque boule encore en vol
}

export type Segment = { from: Vector3, to: Vector3, t0: number, t1: number }

local WINDOW_SECONDS = 60
local MAX_COORDINATE = 1e6 -- au-delà : intention absurde (le monde fait quelques milliers de studs)
local BURST_SPREAD_RADIANS = math.rad(2.5) -- écart latéral des boules d'une rafale (affichage, déterministe)
local HITS = SettingsTypes.Enums.SnowballHits
local BUSY = Gadget.BusyBits

local SnowballRules = {}

SnowballRules.WINDOW_SECONDS = WINDOW_SECONDS

function SnowballRules.NewState(): ThrowState
	return { lastShotAt = -math.huge, recent = {}, landing = {} }
end

local function keepAfter(list: { number }, limit: number): { number }
	local kept: { number } = {}
	for _, at in list do
		if at > limit then
			table.insert(kept, at)
		end
	end
	return kept
end

function SnowballRules.Prune(state: ThrowState, now: number)
	state.recent = keepAfter(state.recent, now - WINDOW_SECONDS)
	state.landing = keepAfter(state.landing, now)
end

function SnowballRules.InFlight(state: ThrowState, now: number): number
	local count = 0
	for _, at in state.landing do
		if at > now then
			count += 1
		end
	end
	return count
end

-- Contrôle de cadence d'un tir (ne modifie rien). Ordre : cadence du lanceur, boules par minute, boules en vol du
-- joueur, boules en vol du serveur. Une rafale compte pour UN tir dans la cadence, mais pour `balls` boules ailleurs.
function SnowballRules.CheckCadence(
	state: ThrowState,
	spec: GadgetSpec,
	now: number,
	serverInFlight: number
): ThrowRefusal?
	if now - state.lastShotAt < spec.interval then
		return "Cooldown"
	end
	local recent = 0
	for _, at in state.recent do
		if at > now - WINDOW_SECONDS then
			recent += 1
		end
	end
	if recent + spec.balls > Snowball.MaxPerMinute then
		return "Minute"
	end
	if SnowballRules.InFlight(state, now) + spec.balls > Snowball.MaxInFlightPerPlayer then
		return "InFlight"
	end
	if serverInFlight + spec.balls > Snowball.MaxInFlightServer then
		return "ServerFull"
	end
	return nil
end

-- Enregistre un tir accepté : `landTimes` = une date d'atterrissage par boule (os.clock()).
function SnowballRules.Commit(state: ThrowState, spec: GadgetSpec, now: number, landTimes: { number })
	SnowballRules.Prune(state, now)
	state.lastShotAt = now
	for index = 1, spec.balls do
		table.insert(state.recent, now)
		table.insert(state.landing, landTimes[index] or now)
	end
end

-- Check + Commit avec une même durée de vol pour chaque boule (tests et simulation).
function SnowballRules.TryThrow(
	state: ThrowState,
	spec: GadgetSpec,
	now: number,
	serverInFlight: number,
	flightTime: number
): ThrowRefusal?
	local refusal = SnowballRules.CheckCadence(state, spec, now, serverInFlight)
	if refusal ~= nil then
		return refusal
	end
	local landTimes: { number } = {}
	for index = 1, spec.balls do
		landTimes[index] = now + (index - 1) * spec.burstSpacing + flightTime
	end
	SnowballRules.Commit(state, spec, now, landTimes)
	return nil
end

-- Zone sans boules : course en cours (tout le serveur), états déclarés (construction, cinématique, dialogue, écran),
-- volume étiqueté (intérieurs, comptoirs, files des remontées), dameuse. Sert pour le lanceur (tir refusé) ET pour la
-- cible (la boule la traverse).
function SnowballRules.ZoneBlock(ctx: ZoneContext): ZoneBlockReason?
	if ctx.raceRunning then
		return "Race"
	end
	local busy = if SnowballRules.IsBusyFlags(ctx.busy) then ctx.busy else 0
	if bit32.btest(busy, BUSY.Build) then
		return "Build"
	elseif bit32.btest(busy, BUSY.Cinematic) then
		return "Cinematic"
	elseif bit32.btest(busy, BUSY.Dialogue) then
		return "Dialogue"
	elseif bit32.btest(busy, BUSY.Screen) then
		return "Screen"
	end
	if ctx.interior then
		return "Interior"
	end
	if ctx.groomer then
		return "Groomer"
	end
	return nil
end

function SnowballRules.IsBusyFlags(value: unknown): boolean
	return typeof(value) == "number" and value == math.floor(value) and value >= 0 and value <= Gadget.BusyMax
end

-- Une boule de ce lanceur peut-elle toucher cette cible ? Jamais soi-même ; jamais une cible protégée (zone sans
-- boules) ; sinon selon le réglage de la CIBLE : Tout le monde / Amis seulement / Personne. Valeur inconnue :
-- Personne (prudent).
function SnowballRules.CanHit(policy: number, isFriend: boolean, sameUser: boolean, targetProtected: boolean): boolean
	if sameUser or targetProtected then
		return false
	end
	if policy == HITS.Everyone then
		return true
	elseif policy == HITS.Friends then
		return isFriend
	end
	return false
end

local function finiteVector(value: unknown): boolean
	if typeof(value) ~= "Vector3" then
		return false
	end
	local v = value :: Vector3
	for _, c in { v.X, v.Y, v.Z } do
		if c ~= c or math.abs(c) > MAX_COORDINATE then
			return false
		end
	end
	return true
end

-- Schéma exact de la Remote SnowballThrow : (origin: Vector3, direction: Vector3), rien d'autre. Composantes finies,
-- direction de norme >= Config/Snowball.MinDirection (normalisée ensuite par le serveur).
function SnowballRules.IsThrowRequest(...: unknown): boolean
	if select("#", ...) ~= 2 then
		return false
	end
	local origin, direction = ...
	if not finiteVector(origin) or not finiteVector(direction) then
		return false
	end
	return (direction :: Vector3).Magnitude >= Snowball.MinDirection
end

function SnowballRules.OriginOk(origin: Vector3, rootPosition: Vector3, maxOffset: number): boolean
	return (origin - rootPosition).Magnitude <= maxOffset
end

-- Tolérance d'origine (studs) pour un lanceur qui va à `speed` studs/s (QA M1) : OriginMaxOffset, plus le chemin
-- parcouru pendant OriginLagSeconds à une vitesse bornée à OriginMaxSpeed. Vitesse illisible : tolérance de base.
function SnowballRules.OriginTolerance(speed: number): number
	local v = if typeof(speed) == "number" and speed == speed and speed > 0 then speed else 0
	return Snowball.OriginMaxOffset + math.min(v, Snowball.OriginMaxSpeed) * Snowball.OriginLagSeconds
end

-- Réciprocité (DEC-097 point 27) : un joueur réglé sur « Personne » ne lance pas non plus de boules.
function SnowballRules.MayThrow(ownPolicy: number): boolean
	return ownPolicy == HITS.Everyone or ownPolicy == HITS.Friends
end

-- Zone sans boules d'un Model étiqueté (QA M4) : sa boîte englobante élargie de `margin` studs sur les côtés (X, Z) et
-- de `headroom` studs vers le haut seulement. Renvoie (centre, taille).
function SnowballRules.ZoneBox(cframe: CFrame, size: Vector3, margin: number, headroom: number): (CFrame, Vector3)
	local grown = Vector3.new(size.X + 2 * margin, size.Y + headroom, size.Z + 2 * margin)
	return cframe * CFrame.new(0, headroom / 2, 0), grown
end

-- Lanceur « exposé » (QA m1) : il a tiré il y a moins de ExposedSeconds ; ses états déclarés ne le protègent plus.
function SnowballRules.Exposed(lastThrowAt: number?, now: number): boolean
	return lastThrowAt ~= nil and now - lastThrowAt < Snowball.ExposedSeconds
end

-- Point dans une boîte orientée (pièce étiquetée Config/Snowball.NoSnowTag).
function SnowballRules.InsideBox(point: Vector3, cframe: CFrame, size: Vector3): boolean
	local localPoint = cframe:PointToObjectSpace(point)
	return math.abs(localPoint.X) <= size.X / 2
		and math.abs(localPoint.Y) <= size.Y / 2
		and math.abs(localPoint.Z) <= size.Z / 2
end

-- Directions d'une rafale : la 1re droit devant, les suivantes légèrement à gauche puis à droite (aucun hasard :
-- même résultat sur le serveur et dans les tests).
function SnowballRules.BurstDirections(direction: Vector3, balls: number): { Vector3 }
	local unit = direction.Unit
	local out: { Vector3 } = { unit }
	for index = 2, balls do
		local side = if index % 2 == 0 then 1 else -1
		local step = math.floor(index / 2)
		local yaw = CFrame.fromAxisAngle(Vector3.yAxis, side * step * BURST_SPREAD_RADIANS)
		table.insert(out, yaw:VectorToWorldSpace(unit))
	end
	return out
end

-- Durée de vol maximale (portée parcourue à la vitesse de départ).
function SnowballRules.FlightTime(spec: GadgetSpec): number
	return spec.range / spec.speed
end

function SnowballRules.PositionAt(origin: Vector3, velocity: Vector3, gravity: number, t: number): Vector3
	return origin + velocity * t + Vector3.new(0, -0.5 * gravity * t * t, 0)
end

-- Découpe du trajet en `samples` segments (lancers de sphère du serveur).
function SnowballRules.Segments(
	origin: Vector3,
	velocity: Vector3,
	gravity: number,
	duration: number,
	samples: number
): { Segment }
	local segments: { Segment } = {}
	local count = math.max(1, math.floor(samples))
	local previous = origin
	for index = 1, count do
		local t0 = duration * (index - 1) / count
		local t1 = duration * index / count
		local nextPoint = SnowballRules.PositionAt(origin, velocity, gravity, t1)
		table.insert(segments, { from = previous, to = nextPoint, t0 = t0, t1 = t1 })
		previous = nextPoint
	end
	return segments
end

-- Résultat d'une boule : SEULS champs permis (Types/Gadget.OutcomeKeys). Une touche n'a aucune autre conséquence.
function SnowballRules.Outcome(kind: OutcomeKind, target: number, point: Vector3, time: number): BallOutcome
	return {
		kind = kind,
		target = if kind == "Player" or kind == "Visitor" then target else 0,
		point = point,
		time = math.max(0, time),
	}
end

function SnowballRules.FlightBall(velocity: Vector3, delay: number, outcome: BallOutcome): FlightBall
	return {
		velocity = velocity,
		delay = delay,
		kind = outcome.kind,
		target = outcome.target,
		point = outcome.point,
		time = outcome.time,
	}
end

return table.freeze(SnowballRules)
