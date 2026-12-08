--!strict
-- DayCycleService : horloge jour / nuit unique du serveur (alpha, cycle de 20 min : 15 de jour, 5 de nuit), état répliqué par attributs de Workspace. Propriétaire : lead-luau-developer.
--
-- Garanties (docs/design/PHASE4_ALPHA_SPEC.md §3 A2, DEC-029 point 4 ; docs/TechnicalArchitecture.md §8 quindecies) :
-- - Heure SERVEUR seulement (os.time(), R4) ; aucune Remote, le client ne fournit jamais d'heure.
-- - Repère commun à tous les serveurs (Utilities/DayCycleRules) : même jour et même phase partout, un changement de
--   serveur ne fait gagner aucune aube. Rien n'est sauvegardé.
-- - Réplication peu coûteuse : 4 attributs de Workspace posés au démarrage (repère, durées) et 2 mis à jour à chaque
--   changement de phase (≈ 2 écritures par 20 min). Le client recalcule l'heure exacte localement
--   (workspace:GetServerTimeNow() + DayCycleRules, Controllers/DayCycleController) : aucun trafic par seconde.
-- - Lot 1 : AUCUN effet de jeu (ni arrivées, ni hôtel, ni éclairage). Les lots 3 et 5 s'abonnent à PhaseChanged / Dawn
--   et lisent GetState / ArrivalFactor ; un Lighting éventuel est appliqué côté client seulement.
-- - Studio : SetOffsetForDebug(secondes) décale l'horloge (MET_Debug "DayCycleSkip") ; refusé hors Studio.
--
-- API publique (serveur) :
--   DayCycleService.GetState(): DayCycleState
--   DayCycleService.IsNight(): boolean
--   DayCycleService.ArrivalFactor(nightLights: boolean): number   -- 0,6 la nuit sans éclairage, sinon 1
--   DayCycleService.PhaseChanged : Signal<(DayCycleState)>          -- nouvelle phase (jour <-> nuit)
--   DayCycleService.Dawn : Signal<(dayIndex: number)>               -- une aube (début d'un jour de jeu)
--   DayCycleService.SetOffsetForDebug(seconds): boolean             -- Studio seulement
--   DayCycleService.GetOffset(): number

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Alpha = require(Shared.Types.Alpha)
local ClientContract = require(Shared.Types.ClientContract)
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local Signal = require(Shared.Utilities.Signal)

type DayCycleState = Alpha.DayCycleState

local ATTR = ClientContract.WorldAttributes
local TICK_SECONDS = 1
local MAX_DEBUG_OFFSET = 30 * 24 * 3600

local DayCycleService = {}

DayCycleService.PhaseChanged = Signal.new() :: Signal.Signal<DayCycleState>
DayCycleService.Dawn = Signal.new() :: Signal.Signal<number>

local offset = 0 -- secondes ajoutées à os.time() (Studio seulement)
local current: DayCycleState? = nil

local function now(): number
	return os.time() + offset
end

local function publish(state: DayCycleState)
	Workspace:SetAttribute(ATTR.DayPhase, state.phase)
	Workspace:SetAttribute(ATTR.DayIndex, state.dayIndex)
end

-- Une vérification (boucle à 1 Hz, ou après un décalage Studio) : signaux seulement au changement.
local function step()
	local state = DayCycleRules.State(now())
	local previous = current
	current = state
	local phaseChanged, dawn = DayCycleRules.Transition(previous, state)
	if phaseChanged then
		publish(state)
		if previous ~= nil then
			DayCycleService.PhaseChanged:Fire(state)
		end
	end
	if dawn then
		DayCycleService.Dawn:Fire(state.dayIndex)
	end
end

function DayCycleService.GetState(): DayCycleState
	return DayCycleRules.State(now())
end

function DayCycleService.IsNight(): boolean
	return DayCycleService.GetState().phase == "Night"
end

function DayCycleService.ArrivalFactor(nightLights: boolean): number
	return DayCycleRules.ArrivalFactor(DayCycleService.GetState().phase, nightLights)
end

function DayCycleService.GetOffset(): number
	return offset
end

-- Studio seulement : décale l'horloge du cycle (tests de l'hôtel et de la nuit sans attendre 20 min). Le décalage est
-- répliqué (attribut DayCycleOffset) pour que le client affiche la même heure.
function DayCycleService.SetOffsetForDebug(seconds: number): boolean
	if not RunService:IsStudio() then
		return false
	end
	if typeof(seconds) ~= "number" or seconds ~= seconds or math.abs(seconds) > MAX_DEBUG_OFFSET then
		return false
	end
	offset = math.floor(seconds)
	Workspace:SetAttribute(ATTR.DayCycleOffset, offset)
	step()
	return true
end

-- 2026-12-08 (menu admin du créateur, AdminService) : passe tout de suite à la phase suivante (jour -> nuit ou
-- nuit -> jour). Décale l'horloge du serveur (attribut DayCycleOffset répliqué), y compris hors Studio.
function DayCycleService.SkipPhaseForAdmin(): DayCycleState
	local config = DayCycleRules.Default
	local state = DayCycleService.GetState()
	local period = config.DaySeconds + config.NightSeconds
	offset = (offset + math.ceil(state.secondsLeft) + 1) % period
	Workspace:SetAttribute(ATTR.DayCycleOffset, offset)
	step()
	return DayCycleService.GetState()
end

function DayCycleService.Init() end

function DayCycleService.Start()
	local config = DayCycleRules.Default
	Workspace:SetAttribute(ATTR.DayCycleAnchor, config.AnchorOffset)
	Workspace:SetAttribute(ATTR.DayLengthSeconds, config.DaySeconds)
	Workspace:SetAttribute(ATTR.NightLengthSeconds, config.NightSeconds)
	Workspace:SetAttribute(ATTR.DayCycleOffset, offset)
	step()
	while true do
		task.wait(TICK_SECONDS)
		local ok, err = pcall(step)
		if not ok then
			warn(`[DayCycle] Erreur : {err}`)
		end
	end
end

return DayCycleService
