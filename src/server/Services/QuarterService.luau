--!strict
-- QuarterService : quartiers de renommée des paliers 6 à 10 (DEC-098 option A, docs/design/MODELES_STATION.md §9 bis ; point 6.6) : quels quartiers sont ouverts dans la vallée du joueur, annonce « <quartier> s'éveillent ». Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - ÉTEINT tant que FeatureGate.IsOn("Renown", joueur) est faux (courbe B, EconomyRenown.Enabled ; dérogation Studio
--   MET_Debug « RenownOn ») : aucun quartier (attribut 0), aucune annonce. La dérogation n'allume PAS la courbe B :
--   elle montre seulement les maisons des paliers déjà acquis (ouvreurs possédés, RenownTier.TierOf).
-- - Affichage et annonce SEULEMENT : aucune écriture dans le profil, aucune Remote nouvelle, aucun argent. Le +% de
--   visiteurs des quartiers est déjà dans le facteur de recette (RenownTier, §8.1) : ce service ne le touche pas.
-- - Palier RECALCULÉ (RenownTier.TierOf) au chargement puis toutes les secondes ; un quartier n'est annoncé qu'à un
--   passage de palier PENDANT la session (jamais au chargement ni à l'allumage de la dérogation) : ProgressEvent
--   { kind = "QuarterOpened", tier, pct } envoyé au propriétaire après la sortie des maisons (3 s).
-- - Places des maisons : plan adopté (Config/StationModels, `quarters`) si le drapeau StationModels est allumé pour le
--   joueur, sinon plan 1. Maisons posées par CHAQUE client (Controllers/QuarterController : versions proche et
--   lointaine vers 60 m), d'après les attributs du Model de la vallée (ClientContract.ValleyAttributes).
--
-- API publique :
--   QuarterService.ShownTier(player): number                  -- palier dont les quartiers sont montrés (0 : aucun)
--   QuarterService.SetDebugTier(player, tier?): boolean       -- MET_Debug « QuarterTier » (Studio + store de test)
--   QuarterService.GetDebugState(player): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local EconomyRenown = require(Shared.Config.EconomyRenown)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownTier = require(Shared.Utilities.RenownTier)
local StationModels = require(Shared.Types.StationModels)

local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationModelService = require(script.Parent.StationModelService)
local ValleyService = require(script.Parent.ValleyService)

local VATTR = ClientContract.ValleyAttributes
local FIRST_QUARTER_TIER = 6
local LAST_QUARTER_TIER = 10
local POLL_SECONDS = 1

type State = { valley: number, tier: number, model: number }

local QuarterService = {}

local states: { [Player]: State } = {}
local debugTiers: { [Player]: number } = {}
local announced = 0

local function quarterPct(tier: number): number?
	for _, quarter in (EconomyRenown :: any).Quarters or {} do
		if quarter.tier == tier then
			return quarter.visitorsPct
		end
	end
	return nil
end

function QuarterService.ShownTier(player: Player): number
	if not FeatureGate.IsOn("Renown", player) then
		return 0
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return 0
	end
	local tier = debugTiers[player] or RenownTier.TierOf(profile.Data)
	tier = math.clamp(tier, 0, LAST_QUARTER_TIER)
	return if tier >= FIRST_QUARTER_TIER then tier else 0
end

local function modelOrder(player: Player): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not StationModelService.IsEnabled(player) then
		return 1
	end
	local order = (profile.Data :: any).models.model
	return if typeof(order) == "number" and order >= 1 and order <= StationModels.ModelCount then order else 1
end

-- Met à jour les attributs de la vallée ; `announce` : un passage de palier pendant la session envoie la ligne.
local function update(player: Player, announce: boolean)
	if player.Parent ~= Players or not ValleyService.IsOccupiedBy(player) then
		return
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil then
		return
	end
	local tier = QuarterService.ShownTier(player)
	local model = modelOrder(player)
	local previous = states[player]
	if previous and previous.valley == index and previous.tier == tier and previous.model == model then
		return
	end
	states[player] = { valley = index, tier = tier, model = model }
	ValleyService.SetValleyAttribute(index, VATTR.QuarterModel, model)
	ValleyService.SetValleyAttribute(index, VATTR.QuarterTier, tier)
	if not announce or previous == nil or previous.valley ~= index or tier <= previous.tier then
		return
	end
	for opened = math.max(previous.tier + 1, FIRST_QUARTER_TIER), tier do
		announced += 1
		task.delay(StationModels.QuarterRiseSeconds, function()
			if player.Parent == Players then
				Net.FireClient(
					Network.Names.ProgressEvent,
					player,
					{ kind = "QuarterOpened", tier = opened, pct = quarterPct(opened) }
				)
			end
		end)
	end
end

function QuarterService.SetDebugTier(player: Player, tier: number?): boolean
	if not FeatureGate.OverridesAllowed() then
		return false
	end
	debugTiers[player] = if tier then math.clamp(math.floor(tier), 0, LAST_QUARTER_TIER) else nil
	update(player, true)
	return true
end

function QuarterService.GetDebugState(player: Player): { [string]: any }
	local state = states[player]
	local profile = PlayerDataService.GetProfile(player)
	return {
		renownOn = FeatureGate.IsOn("Renown", player),
		tierOfProfile = if profile then RenownTier.TierOf(profile.Data) else nil,
		debugTier = debugTiers[player],
		shownTier = if state then state.tier else 0,
		model = if state then state.model else nil,
		valley = if state then state.valley else nil,
		announced = announced,
	}
end

local function forget(player: Player)
	states[player] = nil
end

function QuarterService.Init() end

function QuarterService.Start()
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		states[player] = nil
		update(player, false) -- au chargement : maisons debout, aucune annonce
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player, index: number)
		-- Attributs effacés (pas 0) : le prochain occupant pose ses maisons debout, sans sortie de la neige.
		ValleyService.SetValleyAttribute(index, VATTR.QuarterTier, nil)
		ValleyService.SetValleyAttribute(index, VATTR.QuarterModel, nil)
		forget(player)
	end)
	FeatureGate.Changed:Connect(function(feature: string, player: Player)
		if feature == "Renown" or feature == "StationModels" then
			update(player, false) -- allumer la dérogation n'annonce rien
		end
	end)
	StationModelService.ModelsChanged:Connect(function(player: Player)
		update(player, true) -- changement de plan : les maisons vont aux places du nouveau plan
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		debugTiers[player] = nil
		forget(player)
	end)
	task.spawn(function()
		while true do
			task.wait(POLL_SECONDS)
			for _, player in Players:GetPlayers() do
				local state = states[player]
				if FeatureGate.IsOn("Renown", player) or (state ~= nil and state.tier > 0) then
					local ok, err = pcall(update, player, true)
					if not ok then
						warn(`[Quarter] palier non relu pour {player.UserId} : {err}`)
					end
				end
			end
		end
	end)
end

return QuarterService
