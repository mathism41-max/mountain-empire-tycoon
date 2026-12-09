--!strict
-- RaceService (socle de la voie B) : met chaque joueur à égalité pendant une descente chronométrée (motoneige rangée, aucune capacité, boules de neige bloquées). Propriétaire : lead-luau-developer.
-- Collection v6, point 5 (DEC-097 point 14, ECONOMIE_BOUTIQUE_V2 §17.8 règle 1). Le lot G7 (pistes, chrono, médailles,
-- temps minimal anti-triche) complétera CE service : il appellera BeginRun au départ et EndRun à l'arrivée ou à
-- l'abandon. Éteint tant que Config/Features.Races est faux (BeginRun refuse, rien n'est appelé).
--
-- Égalité en course :
-- - SnowmobileService.SetRacing(player, true) : la motoneige est quittée au départ, aucun bonus de glisse.
-- - SnowballService.SetRaceRunning(player, true) : le coureur ne lance pas de boules et n'en reçoit pas (DEC-097
--   point 29, m9) ; les autres joueurs du serveur continuent de jouer.
-- - RaceService.IsRacing(player) : lu par les capacités (Utilities/CapabilityRules, `racing`), aucune en course.
-- Aucun effet sur l'argent, l'XP ni la réputation : ce service ne requiert aucun service d'économie ni d'XP.
--
-- API publique :
--   RaceService.BeginRun(player): boolean     -- départ d'une course (false si Features.Races est éteint)
--   RaceService.EndRun(player)                -- arrivée ou abandon (sans effet si le joueur ne court pas)
--   RaceService.IsRacing(player): boolean
--   RaceService.RacingChanged : Signal<(Player, boolean)>
--   RaceService.DebugSetRacing(player, on): boolean -- Studio seulement (MET_Debug "RaceSim", QA M2) : même chemin
--       que BeginRun / EndRun, drapeau Races ignoré (égalité de la motoneige et blocage des boules vérifiables en Play)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Features = require(Shared.Config.Features)
local Signal = require(Shared.Utilities.Signal)
local SnowballService = require(script.Parent.SnowballService)
local SnowmobileService = require(script.Parent.SnowmobileService)

local RaceService = {}

RaceService.RacingChanged = Signal.new() :: Signal.Signal<Player, boolean>

local racers: { [Player]: boolean } = {}

function RaceService.IsRacing(player: Player): boolean
	return racers[player] == true
end

local function begin(player: Player): boolean
	if racers[player] then
		return true
	end
	racers[player] = true
	SnowmobileService.SetRacing(player, true)
	SnowballService.SetRaceRunning(player, true)
	RaceService.RacingChanged:Fire(player, true)
	return true
end

function RaceService.BeginRun(player: Player): boolean
	if not Features.Races then
		return false
	end
	return begin(player)
end

function RaceService.EndRun(player: Player)
	if not racers[player] then
		return
	end
	racers[player] = nil
	SnowmobileService.SetRacing(player, false)
	SnowballService.SetRaceRunning(player, false)
	RaceService.RacingChanged:Fire(player, false)
end

function RaceService.DebugSetRacing(player: Player, on: boolean): boolean
	if not RunService:IsStudio() then
		return false
	end
	if on then
		return begin(player)
	end
	RaceService.EndRun(player)
	return true
end

function RaceService.Init() end

function RaceService.Start()
	Players.PlayerRemoving:Connect(RaceService.EndRun)
end

return RaceService
