--!strict
-- FeatureGate : drapeaux de Config/Features (et de la courbe B) lus par joueur, avec les dérogations Studio de MET_Debug (ChestsOn, BagOn, RenownOn, ModelsOn, CompanionsOn, ItemsV7On, EveningsOn, RobuxShopOn, HandsOnStart ; DEC-097 point 30). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Hors Studio, ou si le store n'est ni "_DEV" ni en mémoire (PlayerDataService.CanResetProfile), une dérogation est
--   REFUSÉE : IsOn renvoie exactement le drapeau de la Config. Aucun place publié ne peut allumer un système ainsi.
-- - Une dérogation vaut pour UN joueur et pour la session (jamais sauvegardée) ; elle disparaît à son départ.
-- - "Renown" : la dérogation n'allume PAS la courbe B (argent, schéma v20) : elle permet seulement aux services des
--   quartiers et du palier affiché de se comporter comme si les paliers 6 à 10 existaient, pour un test (B7).
-- - Module sans Init ni Start (aucune connexion avant le premier appel), aucune Remote.
--
-- API publique :
--   FeatureGate.IsOn(feature, player?): boolean          -- drapeau de la Config, ou dérogation Studio du joueur
--   FeatureGate.HasOverride(feature, player): boolean
--   FeatureGate.SetOverride(feature, player, on): boolean -- false hors Studio / hors store de test
--   FeatureGate.Changed : Signal<(feature, player, on)>  -- après chaque dérogation posée ou retirée
--   FeatureGate.AnyOverride(feature): boolean            -- au moins un joueur a la dérogation (boucles du serveur)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Features = require(Shared.Config.Features)
local RenownRules = require(Shared.Utilities.RenownRules)
local Signal = require(Shared.Utilities.Signal)

local PlayerDataService = require(script.Parent.PlayerDataService)

export type Feature =
	"Chests"
	| "Bag"
	| "Renown"
	| "StationModels"
	| "Companions"
	| "ItemsV7"
	| "Evenings"
	| "RobuxShop"
	| "HandsOnStart"
	| "LeaBreak"
	| "ObjectivesBook"

local FeatureGate = {}

FeatureGate.Changed = Signal.new() :: Signal.Signal<Feature, Player, boolean>

local overrides: { [string]: { [Player]: boolean } } = {
	Chests = {},
	Bag = {},
	Renown = {},
	StationModels = {},
	Companions = {},
	ItemsV7 = {},
	Evenings = {},
	RobuxShop = {},
	HandsOnStart = {},
	LeaBreak = {},
	ObjectivesBook = {},
}
local cleanup: RBXScriptConnection? = nil

local function configFlag(feature: Feature): boolean
	if feature == "Chests" then
		return Features.Chests
	elseif feature == "Bag" then
		return Features.Bag
	elseif feature == "StationModels" then
		return Features.StationModels
	elseif feature == "Companions" then
		return Features.Companions
	elseif feature == "ItemsV7" then
		return Features.ItemsV7
	elseif feature == "Evenings" then
		return Features.Evenings
	elseif feature == "RobuxShop" then
		return Features.RobuxShop
	elseif feature == "HandsOnStart" then
		return Features.HandsOnStart
	elseif feature == "LeaBreak" then
		return Features.LeaBreak
	elseif feature == "ObjectivesBook" then
		return Features.ObjectivesBook
	end
	return RenownRules.Enabled
end

-- Studio ET store de test (mêmes conditions que MET_Debug « ResetProfile »).
function FeatureGate.OverridesAllowed(): boolean
	return RunService:IsStudio() and PlayerDataService.CanResetProfile()
end

function FeatureGate.HasOverride(feature: Feature, player: Player): boolean
	local set = overrides[feature]
	return set ~= nil and set[player] == true
end

-- HandsOnStart (accord du créateur du 2026-12-18) : le drapeau ne vaut que pour les parties nées avec lui ; une partie
-- d'avant garde l'ancien début et son guichet. ObjectivesBook (2026-12-19) : même règle.
local function configOn(feature: Feature, player: Player?): boolean
	if not configFlag(feature) then
		return false
	end
	if (feature == "HandsOnStart" or feature == "ObjectivesBook") and player ~= nil then
		local profile = PlayerDataService.GetProfile(player)
		return profile ~= nil and profile.Data.handsOnBorn == true
	end
	return true
end

function FeatureGate.IsOn(feature: Feature, player: Player?): boolean
	if configOn(feature, player) then
		return true
	end
	if player == nil or not FeatureGate.HasOverride(feature, player) then
		return false
	end
	return FeatureGate.OverridesAllowed()
end

function FeatureGate.AnyOverride(feature: Feature): boolean
	local set = overrides[feature]
	return set ~= nil and next(set) ~= nil and FeatureGate.OverridesAllowed()
end

function FeatureGate.SetOverride(feature: Feature, player: Player, on: boolean): boolean
	local set = overrides[feature]
	if set == nil or not FeatureGate.OverridesAllowed() then
		return false
	end
	if cleanup == nil then
		cleanup = Players.PlayerRemoving:Connect(function(leaving: Player)
			for _, entries in overrides do
				entries[leaving] = nil
			end
		end)
	end
	set[player] = if on then true else nil
	FeatureGate.Changed:Fire(feature, player, on)
	return true
end

return FeatureGate
