--!strict
-- WelcomeService : fin de l'accueil (10 premières minutes, DEC-108, DEC-110 ; ACCUEIL_10_MIN §3.5) suivie par le SERVEUR pour chaque joueur, attributs WelcomeOver et LevelVisible, signal Ended. Lecture seule du profil. Propriétaire : lead-luau-developer.
--
-- Règles pures : Utilities/WelcomeRules (tests/unit/Welcome.spec).
-- - Fin : accusé « Heritage » reçu (fin de la cinématique de la grande réparation, CinematicService.SeenReceived), ou
--   réparation marquée vue depuis WelcomeRules.AckGraceSeconds, ou vue dans une session précédente, ou 10:00 de jeu
--   cumulé (PlayerDataService.GetPlayTime), ou Réveil terminé. Relu toutes les CHECK_SECONDS s tant que l'accueil dure.
-- - Lu par : VisitorService (patience et pause des arrivées), DailyGiftService (1er cadeau du jour).
--
-- API publique (serveur) :
--   WelcomeService.IsOver(player): boolean        -- false tant que le profil n'est pas suivi (prudent : accueil)
--   WelcomeService.Ended : Signal<(Player)>        -- une fois par session, quand l'accueil finit

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local ClientContract = require(Shared.Types.ClientContract)
local HeritageCinematicConfig = require(Shared.Config.HeritageCinematic)
local PadRules = require(Shared.Utilities.PadRules)
local Signal = require(Shared.Utilities.Signal)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)

local CinematicService = require(script.Parent.CinematicService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local PATTR = ClientContract.PlayerAttributes
local CHECK_SECONDS = 2

type State = { startedAt: number, acked: boolean, over: boolean, levelVisible: boolean }

local WelcomeService = {}

WelcomeService.Ended = Signal.new() :: Signal.Signal<Player>

local states: { [Player]: State } = {}

local function evaluate(player: Player)
	local state = states[player]
	local profile = PlayerDataService.GetProfile(player)
	if state == nil or profile == nil then
		return
	end
	local data = profile.Data :: any
	local playSeconds = PlayerDataService.GetPlayTime(player) or 0
	if not state.over then
		local seenAt = data.cinematicsSeen[HeritageCinematicConfig.SeenId]
		state.over = WelcomeRules.IsOver({
			awakening = PadRules.IsActive(data.onboarding),
			playSeconds = playSeconds,
			heritageSeenAt = if CinematicRules.IsSeenValue(seenAt) then seenAt else nil,
			sessionStartedAt = state.startedAt,
			acked = state.acked,
			now = os.time(),
		})
		if state.over then
			player:SetAttribute(PATTR.WelcomeOver, true)
			print(`[Welcome] {player.UserId} : fin de l'accueil ({playSeconds} s de jeu)`)
			WelcomeService.Ended:Fire(player)
		end
	end
	if not state.levelVisible and WelcomeRules.LevelVisible(playSeconds, state.over) then
		state.levelVisible = true
		player:SetAttribute(PATTR.LevelVisible, true)
	end
end

function WelcomeService.IsOver(player: Player): boolean
	local state = states[player]
	return state ~= nil and state.over
end

local function onProfileLoaded(player: Player)
	if states[player] ~= nil then
		return
	end
	states[player] = { startedAt = os.time(), acked = false, over = false, levelVisible = false }
	evaluate(player)
end

function WelcomeService.Init() end

function WelcomeService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	CinematicService.SeenReceived:Connect(function(player: Player, id: string)
		local state = states[player]
		if state == nil or id ~= HeritageCinematicConfig.SeenId then
			return
		end
		-- QA M2 : l'accusé ne compte que si le SERVEUR a déjà écrit « Heritage » (réparation faite) ; CinematicService ne
		-- l'émet déjà que dans ce cas, ceci protège en plus (état serveur seulement).
		local profile = PlayerDataService.GetProfile(player)
		local seenAt = if profile then (profile.Data :: any).cinematicsSeen[HeritageCinematicConfig.SeenId] else nil
		if CinematicRules.IsSeenValue(seenAt) then
			state.acked = true
			evaluate(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) ~= nil then
			onProfileLoaded(player)
		end
	end
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for player, state in states do
				if not (state.over and state.levelVisible) then
					local ok, err = pcall(evaluate, player)
					if not ok then
						warn(`[Welcome] {err}`)
					end
				end
			end
		end
	end)
end

return WelcomeService
