--!strict
-- EarlyMomentService : deux moments uniques des 30 premières minutes (plan U1, creux d'achats entre ~13 et ~17 min) : Marcel offre un coffre vers 18 min (DEC-111 n° 8), puis la navette débarque 20 clients d'un coup (DEC-110 n° 6). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Décidé par le SERVEUR seulement : aucune Remote entrante. Règles pures : Utilities/EarlyMomentRules ; valeurs :
--   Config/EarlyMoments ; contrôle toutes les EarlyMoments.CheckSeconds s.
-- - Une seule fois par profil : bit posé dans onboarding.moments (clé disque `mo`) APRÈS le succès, dans le même pas
--   synchrone que l'effet (coffre en réserve / groupe accepté), puis MarkDirty. Un joueur qui part avant le moment le
--   reçoit à sa reconnexion (temps de jeu cumulé) ; un joueur qui part pendant la navette ne bloque rien (le bit est
--   déjà posé, les clients non servis disparaissent avec la simulation).
-- - Coffre : ChestService.GrantEarned (coffre de base gagné, aucun argent, D11 ; réserve pleine ou coffres éteints :
--   il attend, la navette n'est pas retenue). L'ouverture reste celle du menu des coffres.
-- - Navette : VisitorService.LaunchWowShuttle (clients RÉELS qui paient normalement, tout ou rien ; véhicule existant).
-- - Jamais pendant la grande réparation ni sa cinématique (EarlyMomentRules.Calm), jamais dans les 20 premières
--   secondes d'une session, 3 min de jeu au moins entre les deux moments. Les autres cinématiques : le client fait
--   attendre la réplique de Marcel et la rafale de caisse (Controllers/EarlyMomentController).
-- - Envoi au client APRÈS l'écriture : ProgressEvent « MarcelChest » / « ShuttleWow » (affichage seulement).
--
-- API publique (serveur) :
--   EarlyMomentService.GetDebugState(player): { [string]: any }?  -- MET_Debug « EarlyMoments »
--   EarlyMomentService.SetPlayOffsetForDebug(player, seconds): boolean -- Studio : temps de jeu avancé (session seule)
--   EarlyMomentService.ResetForDebug(player): boolean             -- Studio + store de test : les deux bits effacés

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local EarlyMomentRules = require(Shared.Utilities.EarlyMomentRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local HeritageCinematicConfig = require(Shared.Config.HeritageCinematic)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local PadRules = require(Shared.Utilities.PadRules)

local ChestService = require(script.Parent.ChestService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local VisitorService = require(script.Parent.VisitorService)
local WelcomeService = require(script.Parent.WelcomeService)

local CHEST_RETRY_SECONDS = 60 -- réserve pleine : nouvel essai du coffre au plus tôt dans 60 s
local MAX_DEBUG_OFFSET = 1000 * 3600

type State = {
	loadedAt: number, -- os.clock() de la 1re lecture du profil dans cette session
	lastMomentPlayed: number?, -- temps de jeu du dernier moment de la session
	chestRetryAt: number, -- os.clock() avant lequel le coffre n'est pas retenté
	playOffset: number, -- Studio : secondes de jeu ajoutées (MET_Debug), 0 sinon
	lastDue: string?, -- dernier moment dû (diagnostic)
}

local EarlyMomentService = {}

local states: { [Player]: State } = {}

local function stateOf(player: Player): State
	local state = states[player]
	if state == nil then
		state = { loadedAt = os.clock(), lastMomentPlayed = nil, chestRetryAt = 0, playOffset = 0, lastDue = nil }
		states[player] = state
	end
	return state :: State
end

local function inputFor(player: Player, data: any, state: State): EarlyMomentRules.Input?
	local played = PlayerDataService.GetPlayTime(player)
	if played == nil then
		return nil
	end
	local seenAt = data.cinematicsSeen[HeritageCinematicConfig.SeenId]
	return {
		played = played + state.playOffset,
		sessionSeconds = os.clock() - state.loadedAt,
		flags = data.onboarding.moments,
		welcomeOver = WelcomeService.IsOver(player),
		awakening = PadRules.IsActive(data.onboarding),
		heritageSeenAt = if CinematicRules.IsSeenValue(seenAt) then seenAt else nil,
		now = os.time(),
		chestsOn = FeatureGate.IsOn("Chests", player) and os.clock() >= state.chestRetryAt,
		lastMomentPlayed = state.lastMomentPlayed,
	}
end

local function markDone(player: Player, data: any, state: State, moment: EarlyMomentRules.Moment, played: number)
	data.onboarding.moments = EarlyMomentRules.With(data.onboarding.moments, moment)
	state.lastMomentPlayed = played
	PlayerDataService.MarkDirty(player)
end

local function giveChest(player: Player, data: any, state: State, played: number)
	local kind = EarlyMoments.Chest.Kind :: any
	local added, _, err = ChestService.GrantEarned(player, kind, 1, 0)
	if added < 1 then
		state.chestRetryAt = os.clock() + CHEST_RETRY_SECONDS
		print(`[EarlyMoment] {player.UserId} : coffre de Marcel pas encore donné ({err or "refusé"}), nouvel essai`)
		return
	end
	markDone(player, data, state, "Chest", played)
	Net.FireClient(Network.Names.ProgressEvent, player, { kind = "MarcelChest", count = added })
	print(`[EarlyMoment] {player.UserId} : coffre de Marcel donné ({kind}) à {math.floor(played)} s de jeu`)
end

local function launchShuttle(player: Player, data: any, state: State, played: number)
	local shuttle = EarlyMoments.Shuttle
	local accepted = VisitorService.LaunchWowShuttle(player, shuttle.Skiers, shuttle.Vehicle)
	if accepted < 1 then
		return -- station fermée, accueil, place insuffisante : réessayé à la prochaine seconde
	end
	markDone(player, data, state, "Shuttle", played)
	Net.FireClient(
		Network.Names.ProgressEvent,
		player,
		{ kind = "ShuttleWow", count = accepted, vehicle = shuttle.Vehicle }
	)
	print(`[EarlyMoment] {player.UserId} : navette « waouh » de {accepted} clients à {math.floor(played)} s de jeu`)
end

local function check(player: Player)
	if player.Parent == nil then
		return -- QA 2026-12-10 : joueur parti, ne pas recréer son état
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data :: any
	local state = stateOf(player)
	local input = inputFor(player, data, state)
	if input == nil then
		return
	end
	local due = EarlyMomentRules.Due(input)
	state.lastDue = due
	if due == "Chest" then
		giveChest(player, data, state, input.played)
	elseif due == "Shuttle" then
		launchShuttle(player, data, state, input.played)
	end
end

function EarlyMomentService.GetDebugState(player: Player): { [string]: any }?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data :: any
	local state = stateOf(player)
	local input = inputFor(player, data, state)
	return {
		ok = true,
		played = if input then math.floor(input.played) else nil,
		playOffset = state.playOffset,
		chestGiven = EarlyMomentRules.Has(data.onboarding.moments, "Chest"),
		shuttleDone = EarlyMomentRules.Has(data.onboarding.moments, "Shuttle"),
		calm = if input then EarlyMomentRules.Calm(input) else false,
		chestsOn = FeatureGate.IsOn("Chests", player),
		awakening = PadRules.IsActive(data.onboarding),
		lastMomentPlayed = state.lastMomentPlayed,
		lastDue = state.lastDue,
		chestAt = EarlyMoments.Chest.AtSeconds,
		shuttleAt = EarlyMoments.Shuttle.AtSeconds,
	}
end

function EarlyMomentService.SetPlayOffsetForDebug(player: Player, seconds: unknown): boolean
	if not RunService:IsStudio() or typeof(seconds) ~= "number" or seconds ~= seconds then
		return false
	end
	stateOf(player).playOffset = math.clamp(math.floor(seconds), -MAX_DEBUG_OFFSET, MAX_DEBUG_OFFSET) -- négatif : profil ancien ramené avant 60 min (Studio)
	return true
end

function EarlyMomentService.ResetForDebug(player: Player): boolean
	if not PlayerDataService.CanResetProfile() then
		return false
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false
	end
	local data = profile.Data :: any
	data.onboarding.moments = nil
	local state = stateOf(player)
	state.lastMomentPlayed = nil
	state.chestRetryAt = 0
	PlayerDataService.MarkDirty(player)
	return true
end

function EarlyMomentService.Init() end

function EarlyMomentService.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(EarlyMoments.CheckSeconds)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(check, player)
				if not ok then
					warn(`[EarlyMoment] {player.UserId} : {err}`)
				end
			end
		end
	end)
end

return EarlyMomentService
