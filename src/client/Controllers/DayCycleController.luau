--!strict
-- DayCycleController : heure du cycle jour / nuit côté client (affichage seulement), recalculée localement depuis les attributs de Workspace ; point d'accroche pour Lighting. Propriétaire : lead-luau-developer.
--
-- - Lit les attributs posés par DayCycleService (ClientContract.WorldAttributes) et applique Utilities/DayCycleRules à
--   workspace:GetServerTimeNow() + DayCycleOffset : même heure que le serveur, sans trafic réseau par seconde.
-- - N'ENVOIE RIEN au serveur et ne décide rien (les effets de jeu de la nuit sont calculés par le serveur).
-- - Ne modifie PAS Lighting : depuis U3 (2026-12-09, DEC-082), le rendu du ciel et des lumières est fait par
--   Controllers/LightingController (lumière interpolée en continu entre les étapes de Config/DayLighting, lumières
--   allumées une à une). L'ancien rendu par défaut (fondu de 4 s vers une nuit fixe à chaque changement de phase,
--   2026-12-08) est retiré. Un point d'accroche d'appoint reste possible par SetLightingHook (appelé au plus 1 fois par
--   seconde avec l'état et l'heure 0..24).
--
-- API publique (client) :
--   DayCycleController.GetState(): DayCycleState?          -- nil tant que le serveur n'a pas publié le cycle
--   DayCycleController.PhaseChanged : Signal<(DayCycleState)>
--   DayCycleController.SetLightingHook(hook?)              -- hook(state, clockTime) ; nil pour le retirer

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Alpha = require(Shared:WaitForChild("Types"):WaitForChild("Alpha"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local DayCycleRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DayCycleRules"))
local EconomyAlpha = require(Shared:WaitForChild("Config"):WaitForChild("EconomyAlpha"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

type DayCycleState = Alpha.DayCycleState
export type LightingHook = (state: DayCycleState, clockTime: number) -> ()

local ATTR = ClientContract.WorldAttributes
local TICK_SECONDS = 1

local DayCycleController = {}

DayCycleController.PhaseChanged = Signal.new() :: Signal.Signal<DayCycleState>

local hook: LightingHook? = nil
local last: DayCycleState? = nil

-- Configuration publiée par le serveur (nil tant que les attributs manquent).
local function readConfig(): EconomyAlpha.DayCycleConfig?
	local anchor = Workspace:GetAttribute(ATTR.DayCycleAnchor)
	local day = Workspace:GetAttribute(ATTR.DayLengthSeconds)
	local night = Workspace:GetAttribute(ATTR.NightLengthSeconds)
	if typeof(anchor) ~= "number" or typeof(day) ~= "number" or typeof(night) ~= "number" or day <= 0 or night <= 0 then
		return nil
	end
	local defaults = EconomyAlpha.DayCycle
	return {
		DaySeconds = day,
		NightSeconds = night,
		NightArrivalFactor = defaults.NightArrivalFactor,
		AnchorOffset = anchor,
		DawnClock = defaults.DawnClock,
		DuskClock = defaults.DuskClock,
	}
end

function DayCycleController.GetState(): DayCycleState?
	local config = readConfig()
	if config == nil then
		return nil
	end
	local offset = Workspace:GetAttribute(ATTR.DayCycleOffset)
	local now = Workspace:GetServerTimeNow() + (if typeof(offset) == "number" then offset else 0)
	return DayCycleRules.State(now, config)
end

function DayCycleController.SetLightingHook(newHook: LightingHook?)
	hook = newHook
end

local function tick()
	local state = DayCycleController.GetState()
	if state == nil then
		return
	end
	local previous = last
	last = state
	if previous == nil or previous.phase ~= state.phase or previous.dayIndex ~= state.dayIndex then
		DayCycleController.PhaseChanged:Fire(state)
	end
	local current = hook
	if current then
		local ok, err = pcall(current, state, state.clockTime)
		if not ok then
			warn(`[DayCycle] Point d'accroche Lighting en erreur : {err}`)
			hook = nil
		end
	end
end

function DayCycleController.Init() end

function DayCycleController.Start()
	while true do
		tick()
		task.wait(TICK_SECONDS)
	end
end

return DayCycleController
