--!strict
-- LuckService : chance de variantes (givré, diamant) d'un joueur À L'HEURE DU TIRAGE : aurore du serveur, tasses de chocolat, soir (COFFRES_V7 §4 et §5.1, SOIREES §4.1). Propriétaire : lead-luau-developer.
-- Lu par ChestService (Open, écran du coffre) ; le calcul des chances et le plafond ×2,25 sont dans
-- Utilities/ChestRules.LuckMultipliers (pur, testé). Les objets secrets ne sont jamais touchés.
-- Drapeaux éteints (Features.ItemsV7, Features.Evenings, sans dérogation) : { aurora = false, cocoaCups = 0,
-- eveningPct = 0 }, soit les chances d'avant exactement. Le pass ×2 n'agit jamais ici (anti pay-to-win).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Chest = require(Shared.Types.Chest)
local EveningRules = require(Shared.Utilities.EveningRules)

local EveningService = require(script.Parent.EveningService)
local ItemsV7Service = require(script.Parent.ItemsV7Service)

local LuckService = {}

function LuckService.For(player: Player): Chest.LuckInput
	return {
		aurora = ItemsV7Service.AuroraActive(),
		cocoaCups = ItemsV7Service.CocoaCups(player),
		eveningPct = EveningRules.LuckPct(EveningService.KindFor(player)),
	}
end

function LuckService.Init() end
function LuckService.Start() end

return LuckService
