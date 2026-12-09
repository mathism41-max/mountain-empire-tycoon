--!strict
-- MovementRules : règles PURES de la vitesse de l'avatar (marche, course sans bouton, boost Vitesse et ×2 du début, contexte, rampe douce) et schéma des intentions SprintSet / EarlySpeedSet (DEC-061, DEC-071 point 3). Propriétaire : lead-luau-developer.
--
-- Module pur (aucun service, aucune Instance) : testé par tests/unit/Movement.spec et tests/unit/U0Speed.spec.
-- - Vitesse effective : boost Vitesse actif (boost minuté OU ×2 du début) -> BaseWalkSpeed × Multiplier (borné 1..2 :
--   40) quelle que soit la course (« la course n'ajoute rien ») ; sinon course demandée ET contexte "OnFoot" ->
--   SprintSpeed (32 depuis DEC-071) ; sinon BaseWalkSpeed (20).
-- - Course sans bouton (DEC-071, RunWanted) : manette et tactile : amplitude du déplacement >= RunStartMagnitude,
--   gardée tant qu'elle reste >= RunStopMagnitude (hystérésis) ; clavier : déplacement maintenu KeyboardRunDelay s.
-- - Rampe (StepToward) : le serveur fait monter ou descendre WalkSpeed de SpeedRampPerSecond par seconde au plus.
-- - ×2 du début (EarlySpeedAvailable) : disponible tant que l'outil Config/Movement.EarlySpeedUntil n'est pas débloqué.
-- - Contexte : le client le déduit de ses contrôleurs (ClientContext) pour décider s'il envoie l'intention ; le serveur
--   recalcule ce qu'il sait (dameuse, assis) et ignore le sprint hors de "OnFoot". Le gel du personnage (construction,
--   menu, cinématique : WalkSpeed 0) reste local au client (BuildController) : ces règles donnent la vitesse de MARCHE.
-- - SprintSet(on) : exactement un argument booléen (nombre exact d'arguments, comme les autres intentions).

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Movement = require(script.Parent.Parent.Config.Movement)

export type MoveContext =
	"OnFoot" -- à pied, libre : seul contexte où le sprint compte
	| "Build" -- mode construction ou plateau « Construire » (personnage figé par le client)
	| "Menu" -- menu ouvert ou gel en exploration (BuildController.IsPaused)
	| "Groomer" -- conduite de la dameuse
	| "Seated" -- assis (siège, télésiège)
	| "Cinematic" -- cinématique en cours
	| "Absent" -- pas de personnage vivant

-- Ce que le client sait de son état (lu sur ses contrôleurs et son Humanoid).
export type ClientState = {
	alive: boolean,
	cinematic: boolean,
	groomer: boolean,
	seated: boolean,
	building: boolean,
	tray: boolean,
	paused: boolean,
}

export type SpeedInput = {
	sprint: boolean, -- intention de sprint (touche maintenue)
	speedBoost: boolean, -- boost Vitesse actif (horloge serveur)
	context: MoveContext,
}

-- Paramètres injectables (tests) ; par défaut Config/Movement et Config/EconomyProgression.
export type SpeedConfig = {
	baseWalkSpeed: number,
	sprintSpeed: number,
	boostMultiplier: number,
}

local DEFAULT_CONFIG: SpeedConfig = table.freeze({
	baseWalkSpeed = Movement.BaseWalkSpeed,
	sprintSpeed = Movement.SprintSpeed,
	boostMultiplier = EconomyProgression.Boosts.Speed.Multiplier,
})

local MovementRules = {}

MovementRules.DefaultConfig = DEFAULT_CONFIG

-- Contexte du client, du plus prioritaire au moins prioritaire.
function MovementRules.ClientContext(state: ClientState): MoveContext
	if not state.alive then
		return "Absent"
	elseif state.cinematic then
		return "Cinematic"
	elseif state.groomer then
		return "Groomer"
	elseif state.seated then
		return "Seated"
	elseif state.building or state.tray then
		return "Build"
	elseif state.paused then
		return "Menu"
	end
	return "OnFoot"
end

-- Le sprint ne compte qu'à pied, libre (DEC-061 : pas en construction, menu, dameuse, assis, cinématique).
function MovementRules.CanSprint(context: MoveContext): boolean
	return context == "OnFoot"
end

-- Multiplicateur du boost Vitesse, borné 1..2 (NaN ou absurde : 1).
function MovementRules.BoostMultiplier(multiplier: number): number
	if typeof(multiplier) ~= "number" or multiplier ~= multiplier then
		return 1
	end
	return math.clamp(multiplier, 1, 2)
end

-- Vitesse de marche voulue (studs/s). Pendant le boost Vitesse, le sprint n'ajoute rien.
function MovementRules.WalkSpeed(input: SpeedInput, config: SpeedConfig?): number
	local c = config or DEFAULT_CONFIG
	if input.speedBoost then
		return c.baseWalkSpeed * MovementRules.BoostMultiplier(c.boostMultiplier)
	end
	if input.sprint and MovementRules.CanSprint(input.context) then
		return c.sprintSpeed
	end
	return c.baseWalkSpeed
end

-- Schéma de SprintSet (Net, sous pcall) : exactement un booléen.
function MovementRules.IsValidSprintRequest(...: unknown): boolean
	return select("#", ...) == 1 and typeof((...)) == "boolean"
end

-- Client : l'intention `desired` doit-elle partir maintenant ? (changement d'état ET écart minimal respecté).
function MovementRules.ShouldSend(
	desired: boolean,
	sent: boolean,
	lastSentAt: number,
	now: number,
	interval: number
): boolean
	return desired ~= sent and now - lastSentAt >= interval
end

-- ===== DEC-071 point 3 : course sans bouton =====

export type InputDevice = "Gamepad" | "KeyboardMouse" | "Touch"

-- Ce que le client mesure de son déplacement (ControlModule ou Humanoid.MoveDirection).
export type RunInput = {
	device: InputDevice,
	magnitude: number, -- amplitude du déplacement demandé (0..1 ; clavier : 0 ou 1)
	heldSeconds: number, -- temps depuis lequel le déplacement est maintenu sans interruption
	running: boolean, -- course déjà voulue au pas précédent (hystérésis)
}

export type RunConfig = {
	runStart: number,
	runStop: number,
	keyboardDelay: number,
	deadzone: number,
}

local DEFAULT_RUN: RunConfig = table.freeze({
	runStart = Movement.RunStartMagnitude,
	runStop = Movement.RunStopMagnitude,
	keyboardDelay = Movement.KeyboardRunDelay,
	deadzone = Movement.MoveDeadzone,
})

MovementRules.DefaultRunConfig = DEFAULT_RUN

-- Le joueur veut-il courir ? (aucun bouton ; le contexte « à pied » est vérifié à part, par CanSprint).
function MovementRules.RunWanted(input: RunInput, config: RunConfig?): boolean
	local c = config or DEFAULT_RUN
	local magnitude = input.magnitude
	if typeof(magnitude) ~= "number" or magnitude ~= magnitude or magnitude <= c.deadzone then
		return false
	end
	if input.device == "KeyboardMouse" then
		local held = input.heldSeconds
		return typeof(held) == "number" and held == held and held >= c.keyboardDelay
	end
	return magnitude >= (if input.running then c.runStop else c.runStart)
end

-- Rampe douce : `current` avance vers `target` d'au plus `maxDelta` (valeurs absurdes : directement la cible).
function MovementRules.StepToward(current: number, target: number, maxDelta: number): number
	if current ~= current or maxDelta ~= maxDelta or maxDelta <= 0 or math.abs(target - current) <= maxDelta then
		return target
	end
	return if target > current then current + maxDelta else current - maxDelta
end

-- ===== DEC-071 point 3 : vitesse ×2 du début =====

-- Disponible tant que l'outil de déplacement `untilTool` (Config/Movement.EarlySpeedUntil par défaut, nil = toujours
-- disponible) n'est pas dans `unlocked` (outils débloqués, lus par le serveur dans le profil).
function MovementRules.EarlySpeedAvailable(unlocked: { [string]: boolean }?, config: { untilTool: string? }?): boolean
	local untilTool = if config then config.untilTool else Movement.EarlySpeedUntil
	if untilTool == nil then
		return true
	end
	return unlocked == nil or unlocked[untilTool] ~= true
end

-- Schéma de EarlySpeedSet (Net, sous pcall) : exactement un booléen (activer / couper).
function MovementRules.IsValidEarlySpeedRequest(...: unknown): boolean
	return select("#", ...) == 1 and typeof((...)) == "boolean"
end

-- ===== Coffres v7 : thermos de vitesse (COFFRES_V7 §5.2) =====
-- Vitesse avec le thermos : `plain` = vitesse SANS boost (marche, course ou plafond des skis), `boosted` = vitesse
-- retenue (boost Vitesse, x2 du début, admin compris), `bonus` = fraction du thermos (0,10), bornée à `capPct` %
-- (ItemCapabilities.WalkCapPct / RideCapPct : +50 %). Le x2 ne se cumule pas : le plus fort s'applique. Bonus nul,
-- négatif, NaN ou infini : `boosted` inchangée. En course, l'appelant passe 0 (ItemsV7Service.SpeedBonus).
function MovementRules.PotionSpeed(plain: number, boosted: number, bonus: number, capPct: number): number
	if typeof(bonus) ~= "number" or bonus ~= bonus or bonus <= 0 or bonus == math.huge then
		return boosted
	end
	local cap = math.clamp(if capPct == capPct then capPct else 0, 0, 100) / 100
	return math.max(boosted, plain * (1 + math.min(bonus, cap)))
end

return table.freeze(MovementRules)
