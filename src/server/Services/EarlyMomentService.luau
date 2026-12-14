--!strict
-- EarlyMomentService : deux moments uniques des 30 premières minutes (plan U1) : Marcel offre le coffre de bienvenue vers 10 min (DEC-111 n° 8, DEC-130 §2), puis la navette débarque 20 clients d'un coup (DEC-110 n° 6). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Décidé par le SERVEUR seulement : aucune Remote entrante. Règles pures : Utilities/EarlyMomentRules ; valeurs :
--   Config/EarlyMoments ; contrôle toutes les EarlyMoments.CheckSeconds s.
-- - Une seule fois par profil : bit posé dans onboarding.moments (clé disque `mo`) APRÈS le succès, dans le même pas
--   synchrone que l'effet (coffre ouvert / groupe accepté), puis MarkDirty. Un joueur qui part avant le moment le
--   reçoit à sa reconnexion (temps de jeu cumulé) ; un joueur qui part pendant la navette ne bloque rien (le bit est
--   déjà posé, les clients non servis disparaissent avec la simulation).
-- - Coffre (DEC-130 §2) : « Coffre de bienvenue » = coffre de glace Épique ou mieux, ouvert TOUT DE SUITE par
--   ChestService.OpenIce(EarlyMoments.Chest.IceFloor), exactement le chemin du 1er cadeau du jour (tirage serveur, sans
--   pitié, sans objet secret, aucun argent, D11 ; résultat écrit et ChestResult envoyé sans yield). OpenIce puis le bit
--   dans le même pas synchrone : jamais deux coffres. Refus (coffres éteints, profil absent) : il attend, réessayé dans
--   CHEST_RETRY_SECONDS, la navette n'est pas retenue. Profil qui a déjà le bit (ancien coffre en pin) : rien.
--   Test PS5 du 2026-12-14 : une ERREUR d'OpenIce ne marque le coffre donné que si le lot a été écrit (tables
--   history / owned remplacées) ; sinon nouvel essai. Bit posé sans aucun coffre de glace dans l'historique
--   (EarlyMomentRules.ChestLost, ancienne règle « erreur = marqué donné ») : le coffre est rendu une fois, par le même
--   chemin (réplique de Marcel et scène comprises).
-- - Navette : VisitorService.LaunchWowShuttle (clients RÉELS qui paient normalement, tout ou rien ; véhicule existant).
-- - Jamais pendant la grande réparation ni sa cinématique (EarlyMomentRules.Calm), jamais dans les 20 premières
--   secondes d'une session, 3 min de jeu au moins entre les deux moments. Les autres cinématiques : le client fait
--   attendre la réplique de Marcel et la rafale de caisse (Controllers/EarlyMomentController).
-- - Envoi au client APRÈS l'écriture : ProgressEvent « MarcelChest » / « ShuttleWow » (affichage seulement).
--
-- API publique (serveur) :
--   EarlyMomentService.MarcelChestGiven : Signal<(Player)>         -- DEC-156 : coffre de Marcel donné (file des nouveautés)
--   EarlyMomentService.GetDebugState(player): { [string]: any }?  -- MET_Debug « EarlyMoments »
--   EarlyMomentService.SetPlayOffsetForDebug(player, seconds): boolean -- Studio : temps de jeu avancé (session seule)
--   EarlyMomentService.ResetForDebug(player): boolean             -- Studio + store de test : les deux bits effacés

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CinematicRules = require(Shared.Utilities.CinematicRules)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local EarlyMomentRules = require(Shared.Utilities.EarlyMomentRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local HeritageCinematicConfig = require(Shared.Config.HeritageCinematic)
local Net = require(Shared.Net)
local Signal = require(Shared.Utilities.Signal)
local Network = require(Shared.Types.Network)
local PadRules = require(Shared.Utilities.PadRules)

local ChestService = require(script.Parent.ChestService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local VisitorService = require(script.Parent.VisitorService)
local WelcomeService = require(script.Parent.WelcomeService)

local CHEST_RETRY_SECONDS = 60 -- réserve pleine : nouvel essai du coffre au plus tôt dans 60 s
local ICE_KIND = "Glow" -- genre écrit dans l'historique par ChestService.OpenIce (coffre de Marcel, cadeaux du jour)
local MAX_DEBUG_OFFSET = 1000 * 3600

type State = {
	loadedAt: number, -- os.clock() de la 1re lecture du profil dans cette session
	lastMomentPlayed: number?, -- temps de jeu du dernier moment de la session
	chestRetryAt: number, -- os.clock() avant lequel le coffre n'est pas retenté
	playOffset: number, -- Studio : secondes de jeu ajoutées (MET_Debug), 0 sinon
	lastDue: string?, -- dernier moment dû (diagnostic)
}

local EarlyMomentService = {}

EarlyMomentService.MarcelChestGiven = Signal.new() :: Signal.Signal<Player>

local states: { [Player]: State } = {}

local function stateOf(player: Player): State
	local state = states[player]
	if state == nil then
		state = { loadedAt = os.clock(), lastMomentPlayed = nil, chestRetryAt = 0, playOffset = 0, lastDue = nil }
		states[player] = state
	end
	return state :: State
end

-- Test PS5 du 2026-12-14 : coffre de bienvenue marqué donné sans avoir été ouvert (ancienne règle « erreur = marqué
-- donné ») -> rendu une fois, par le chemin normal (EarlyMomentRules.ChestLost : jamais de doublon).
local function chestLost(data: any): boolean
	local collection = data.collection
	local history = if typeof(collection) == "table" then collection.history else nil
	return EarlyMomentRules.ChestLost(data.onboarding.moments, history, CollectionSave.HistoryMax, ICE_KIND)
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
		chestLost = chestLost(data),
	}
end

local function markDone(player: Player, data: any, state: State, moment: EarlyMomentRules.Moment, played: number)
	data.onboarding.moments = EarlyMomentRules.With(data.onboarding.moments, moment)
	state.lastMomentPlayed = played
	PlayerDataService.MarkDirty(player)
end

local function giveChest(player: Player, data: any, state: State, played: number)
	local floor = EarlyMoments.Chest.IceFloor
	-- Même chemin que le 1er cadeau du jour (DailyGiftService) : tirage, écriture et ChestResult sans yield.
	-- QA 2026-12-10 (D1) : une erreur APRÈS l'écriture du lot (annonce, sac, rayon) ne doit jamais redonner le coffre
	-- chaque seconde : en cas d'erreur, le moment est marqué fait quand même (au pire un coffre perdu, jamais doublé).
	-- DEC-155 / DEC-156 : Légendaire ou mieux, et jamais un objet déjà possédé (premiers coffres sans doublon).
	-- Test PS5 du 2026-12-14 : l'erreur ne marque plus le coffre donné à l'aveugle. OpenIce remplace TOUJOURS
	-- collection.history et collection.owned par de nouvelles tables quand il écrit le lot (ChestOpenRules.Batch,
	-- CollectionSave.PushHistory) : tables changées = objet écrit -> marqué donné (jamais doublé) ; inchangées = rien
	-- n'a été écrit -> nouvel essai dans CHEST_RETRY_SECONDS (jamais perdu).
	local collection = data.collection
	local historyBefore = if typeof(collection) == "table" then collection.history else nil
	local ownedBefore = if typeof(collection) == "table" then collection.owned else nil
	local wasLost = chestLost(data)
	local called, ok, err = pcall(ChestService.OpenIce, player, floor, EarlyMoments.Chest.NoDuplicate)
	if not called then
		local after = data.collection
		local written = typeof(after) == "table" and (after.history ~= historyBefore or after.owned ~= ownedBefore)
		if written then
			markDone(player, data, state, "Chest", played)
			warn(
				`[EarlyMoment] {player.UserId} : erreur APRÈS l'écriture du coffre de bienvenue, marqué donné : {ok}`
			)
		else
			state.chestRetryAt = os.clock() + CHEST_RETRY_SECONDS
			warn(`[EarlyMoment] {player.UserId} : erreur AVANT l'écriture du coffre de bienvenue, nouvel essai : {ok}`)
		end
		return
	end
	if not ok then
		state.chestRetryAt = os.clock() + CHEST_RETRY_SECONDS
		print(
			`[EarlyMoment] {player.UserId} : coffre de bienvenue pas encore donné ({err or "refusé"}), nouvel essai`
		)
		return
	end
	markDone(player, data, state, "Chest", played)
	Net.FireClient(Network.Names.ProgressEvent, player, { kind = "MarcelChest", count = 1 })
	EarlyMomentService.MarcelChestGiven:Fire(player)
	print(
		`[EarlyMoment] {player.UserId} : coffre de bienvenue (glace, {floor}) à {math.floor(played)} s de jeu`
			.. (if wasLost then " (RENDU : marqué donné sans coffre ouvert)" else "")
	)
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
		chestLost = chestLost(data),
		shuttleDone = EarlyMomentRules.Has(data.onboarding.moments, "Shuttle"),
		calm = if input then EarlyMomentRules.Calm(input) else false,
		chestsOn = FeatureGate.IsOn("Chests", player),
		awakening = PadRules.IsActive(data.onboarding),
		lastMomentPlayed = state.lastMomentPlayed,
		lastDue = state.lastDue,
		chestAt = EarlyMoments.Chest.AtSeconds,
		chestFloor = EarlyMoments.Chest.IceFloor,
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
