--!strict
-- NewStartService : rythme serveur du nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §2) : la cinématique « L'héritage » part au 2e client encaissé après la réparation du café (au plus tard 40 s après, et à 2:10 de jeu dans tous les cas). Propriétaire : lead-luau-developer.
--
-- DERRIÈRE LE DRAPEAU : rien ne se passe si Utilities/NewStartLayout.IsOn() est faux (Features.NewStart, ou dérogation
-- Studio MET_Debug « NewStart ») ; drapeau éteint, la cinématique reste liée à la grande réparation du téléski (TBar6,
-- HeritageCinematic.OnPadBought), comme aujourd'hui. Aucune Remote, aucune nouvelle clé de sauvegarde : le café et
-- les clients sont comptés pour la SESSION (un départ avant la cinématique : le garde-fou de 2:10 la relance).
-- Lancement par HeritageCinematic.Play (« déjà vu » écrit et sauvegardé AVANT l'ordre, téléski de Steve restauré).
-- Pas encore fait (lot 4) : OpenTBar accordé par la fin de la cinématique, nouvel ordre des plaques.
--
-- API (serveur) :
--   NewStartService.OnPadBought(player, padId)   -- PadService, après un achat validé
--   NewStartService.OnServedByHand(player)       -- CounterService, après un encaissement à la main validé
--   NewStartService.GetDebug(player): { [string]: any }?

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HeritageConfig = require(Shared.Config.HeritageCinematic)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local PadRules = require(Shared.Utilities.PadRules)

local CinematicService = require(script.Parent.CinematicService)
local HeritageCinematic = require(script.Parent.HeritageCinematic)
local PlayerDataService = require(script.Parent.PlayerDataService)

local CAFE_PAD = "CafeCrepes"
local TICK_SECONDS = 1

type State = { cafeAt: number?, served: number, fired: boolean, reason: string? }

local NewStartService = {}

local states: { [Player]: State } = {}

local function stateOf(player: Player): State
	local state = states[player]
	if state == nil then
		state = { cafeAt = nil, served = 0, fired = false, reason = nil }
		states[player] = state
	end
	return state
end

local function check(player: Player)
	if not NewStartLayout.IsOn() then
		return
	end
	local state = stateOf(player)
	if state.fired then
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	local playSeconds = PlayerDataService.GetPlayTime(player)
	if profile == nil or playSeconds == nil then
		return
	end
	local due, reason = NewStartRules.CinematicDue({
		seen = CinematicService.HasSeen(player, HeritageConfig.SeenId),
		awakening = PadRules.IsActive((profile.Data :: any).onboarding),
		cafeAt = state.cafeAt,
		servedSinceCafe = state.served,
		now = os.clock(),
		playSeconds = playSeconds,
	})
	if not due then
		return
	end
	state.fired = true
	state.reason = reason
	print(
		`[NewStart] {player.UserId} : cinématique « L'héritage » ({reason}, {state.served} client(s) après le café)`
	)
	task.spawn(function()
		local ok, err = pcall(HeritageCinematic.Play, player)
		if not ok then
			warn(`[NewStart] lancement de la cinématique en erreur pour {player.UserId} : {err}`)
		end
	end)
end

function NewStartService.OnPadBought(player: Player, padId: string)
	if padId ~= CAFE_PAD or not NewStartLayout.IsOn() then
		return
	end
	local state = stateOf(player)
	if state.cafeAt == nil then
		state.cafeAt = os.clock()
		state.served = 0
	end
end

function NewStartService.OnServedByHand(player: Player)
	if not NewStartLayout.IsOn() then
		return
	end
	local state = stateOf(player)
	if state.cafeAt ~= nil then
		state.served += 1
		check(player)
	end
end

-- MET_Debug « NewStart » : état de la session (lecture seule).
function NewStartService.GetDebug(player: Player): { [string]: any }?
	local state = states[player]
	if state == nil then
		return { on = NewStartLayout.IsOn(), cafeAt = nil, served = 0, fired = false }
	end
	return {
		on = NewStartLayout.IsOn(),
		cafeSecondsAgo = if state.cafeAt then math.floor(os.clock() - state.cafeAt) else nil,
		served = state.served,
		fired = state.fired,
		reason = state.reason,
	}
end

-- MET_Debug « NewStart » après ResetProfile : compteurs de la session remis à zéro.
function NewStartService.ResetForDebug(player: Player)
	states[player] = nil
end

function NewStartService.Init() end

function NewStartService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			if NewStartLayout.IsOn() then
				for _, player in Players:GetPlayers() do
					local ok, err = pcall(check, player)
					if not ok then
						warn(`[NewStart] {err}`)
					end
				end
			end
		end
	end)
end

return NewStartService
