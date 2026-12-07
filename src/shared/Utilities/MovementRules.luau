--!strict
-- MovementRules : règles PURES de la vitesse de l'avatar (marche, sprint, boost Vitesse, contexte) et schéma de l'intention SprintSet (DEC-061). Propriétaire : lead-luau-developer.
--
-- Module pur (aucun service, aucune Instance) : testé par tests/unit/Movement.spec.
-- - Vitesse effective : boost Vitesse actif -> BaseWalkSpeed × Multiplier (borné 1..2 : 40) quel que soit le sprint
--   (« le sprint n'ajoute rien ») ; sinon sprint demandé ET contexte "OnFoot" -> SprintSpeed (28) ; sinon
--   BaseWalkSpeed (20).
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

return table.freeze(MovementRules)
