--!strict
-- DayCycleController : heure du cycle jour / nuit côté client (affichage seulement), recalculée localement depuis les attributs de Workspace ; point d'accroche pour Lighting. Propriétaire : lead-luau-developer.
--
-- - Lit les attributs posés par DayCycleService (ClientContract.WorldAttributes) et applique Utilities/DayCycleRules à
--   workspace:GetServerTimeNow() + DayCycleOffset : même heure que le serveur, sans trafic réseau par seconde.
-- - N'ENVOIE RIEN au serveur et ne décide rien (les effets de jeu de la nuit sont calculés par le serveur).
-- - Lot 1 : ne modifie PAS Lighting. L'Art ou l'ui-ux branchent un rendu par SetLightingHook (appelé au plus 1 fois par
--   seconde avec l'état et l'heure 0..24) ; « Réduire les mouvements » peut y adoucir les transitions sans effet de jeu.
--
-- API publique (client) :
--   DayCycleController.GetState(): DayCycleState?          -- nil tant que le serveur n'a pas publié le cycle
--   DayCycleController.PhaseChanged : Signal<(DayCycleState)>
--   DayCycleController.SetLightingHook(hook?)              -- hook(state, clockTime) ; nil pour le retirer

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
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

-- ===== Ciel de nuit (2026-12-08, demande du créateur : « une vraie nuit dans le ciel ») =====
-- Rendu par défaut tant qu'aucun point d'accroche n'est branché : à chaque changement de phase, Lighting passe en
-- douceur (4 s) à une nuit claire (minuit, lune et étoiles, lumière bleutée), puis revient aux valeurs du jour lues au
-- premier passage. Affichage seulement : les effets de jeu de la nuit restent décidés par le serveur.
local NIGHT_LOOK = {
	ClockTime = 0.2,
	Brightness = 0.6,
	Ambient = Color3.fromRGB(38, 46, 78),
	OutdoorAmbient = Color3.fromRGB(70, 82, 130),
	ExposureCompensation = 0,
}
local dayLook: { [string]: any }? = nil
local shownPhase: string? = nil

local function applySky(phase: string)
	if phase == shownPhase then
		return
	end
	local first = shownPhase == nil
	shownPhase = phase
	if dayLook == nil then
		dayLook = {
			ClockTime = if Lighting.ClockTime > 6.5 and Lighting.ClockTime < 17.5 then Lighting.ClockTime else 13,
			Brightness = Lighting.Brightness,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
			ExposureCompensation = Lighting.ExposureCompensation,
		}
	end
	local goal = if phase == "Night" then NIGHT_LOOK else dayLook :: { [string]: any }
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky and phase == "Night" and sky.StarCount < 2000 then
		sky.StarCount = 3000
	end
	if first then
		for key, value in goal do
			(Lighting :: any)[key] = value
		end
		return
	end
	-- ClockTime en tween : passer par 24 -> 0 serait un tour complet ; on règle l'heure d'un coup à mi-chemin.
	local others = table.clone(goal)
	others.ClockTime = nil
	TweenService:Create(Lighting, TweenInfo.new(4, Enum.EasingStyle.Sine), others):Play()
	task.delay(2, function()
		if shownPhase == phase then
			Lighting.ClockTime = goal.ClockTime
		end
	end)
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
	if current == nil then
		applySky(state.phase)
	end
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
