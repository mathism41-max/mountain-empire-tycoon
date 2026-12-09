--!strict
-- RaceService (socle de la voie B) : met chaque joueur à égalité pendant une descente chronométrée (motoneige rangée, aucune capacité, boules de neige bloquées). Propriétaire : lead-luau-developer.
-- Collection v6, point 5 (DEC-097 point 14, ECONOMIE_BOUTIQUE_V2 §17.8 règle 1). Le lot G7 (pistes, chrono, médailles,
-- temps minimal anti-triche) complétera CE service : il appellera BeginRun au départ et EndRun à l'arrivée ou à
-- l'abandon. Éteint tant que Config/Features.Races est faux (BeginRun refuse, rien n'est appelé).
--
-- Égalité en course :
-- - SnowmobileService.SetRacing(player, true) : la motoneige est quittée au départ, aucun bonus de glisse.
-- - SnowballService.SetRaceRunning(true) : compteur du serveur, les lancers sont bloqués pendant une course.
-- - RaceService.IsRacing(player) : lu par les capacités (Utilities/CapabilityRules, `racing`), aucune en course.
-- Aucun effet sur l'argent, l'XP ni la réputation : ce service ne requiert aucun service d'économie ni d'XP.
--
-- API publique :
--   RaceService.BeginRun(player): boolean     -- départ d'une course (false si Features.Races est éteint)
--   RaceService.EndRun(player)                -- arrivée ou abandon (sans effet si le joueur ne court pas)
--   RaceService.IsRacing(player): boolean
--   RaceService.RacingChanged : Signal<(Player, boolean)>

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

function RaceService.BeginRun(player: Player): boolean
	if not Features.Races then
		return false
	end
	if racers[player] then
		return true
	end
	racers[player] = true
	SnowmobileService.SetRacing(player, true)
	SnowballService.SetRaceRunning(true)
	RaceService.RacingChanged:Fire(player, true)
	return true
end

function RaceService.EndRun(player: Player)
	if not racers[player] then
		return
	end
	racers[player] = nil
	SnowmobileService.SetRacing(player, false)
	SnowballService.SetRaceRunning(false)
	RaceService.RacingChanged:Fire(player, false)
end

function RaceService.Init() end

function RaceService.Start()
	Players.PlayerRemoving:Connect(RaceService.EndRun)
end

return RaceService
