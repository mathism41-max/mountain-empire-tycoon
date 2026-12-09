--!strict
-- CustomerSpend : facteurs de la recette « Customer » du catalogue v7 et des soirs (radio, affiche, soir ; DEC-101, DEC-105), lus par VisitorService à chaque crédit et par la garde earnRate. Propriétaire : lead-luau-developer.
--
-- - Lecture seule : ne crédite rien, n'écrit rien. VisitorService multiplie SA recette client (raison "Customer") par
--   Factor(joueur) ; la garde earnRate reçoit Permanent (dans R_ref) et Temporary (dans le boost actif).
-- - Drapeaux : radio et affiche seulement si FeatureGate.IsOn("ItemsV7", joueur) ; soir seulement si
--   FeatureGate.IsOn("Evenings", joueur) (EveningService.KindFor). Éteints : 1 partout (recette inchangée).
-- - Sources : radio POSSÉDÉE (collection.owned.RadioVintage ; posée ou non, COFFRES_V7 §7.1), affiche active
--   (collection.potionEnds.poster > os.time()), soir en cours. Valeurs : Utilities/SpendRules.
-- - Requiert seulement FeatureGate, PlayerDataService, EveningService (aucun cycle avec VisitorService).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyShop = require(Shared.Config.EconomyShop)
local SpendRules = require(Shared.Utilities.SpendRules)

local EveningService = require(script.Parent.EveningService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)

local CustomerSpend = {}

local function collectionOf(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	local collection = if profile then (profile.Data :: any).collection else nil
	return if typeof(collection) == "table" then collection else nil
end

function CustomerSpend.OwnsRadio(player: Player): boolean
	if not FeatureGate.IsOn("ItemsV7", player) then
		return false
	end
	local collection = collectionOf(player)
	local owned = if collection then collection.owned else nil
	return typeof(owned) == "table" and owned[EconomyShop.Radio.ItemId] == true
end

function CustomerSpend.PosterActive(player: Player): boolean
	if not FeatureGate.IsOn("ItemsV7", player) then
		return false
	end
	local collection = collectionOf(player)
	local ends = if collection then collection.potionEnds else nil
	return typeof(ends) == "table" and typeof(ends.poster) == "number" and ends.poster > os.time()
end

-- Facteur PERMANENT (radio) : compté dans R_ref (garde earnRate, primes en minutes de R_ref).
function CustomerSpend.Permanent(player: Player): number
	return SpendRules.Permanent(CustomerSpend.OwnsRadio(player))
end

-- Facteur TEMPORAIRE (affiche × soir) : compté dans le boost actif de la garde, jamais dans R_ref.
function CustomerSpend.Temporary(player: Player): number
	return SpendRules.Temporary(CustomerSpend.PosterActive(player), EveningService.KindFor(player))
end

-- Facteur appliqué à la recette « Customer » (borné à SpendRules.MaxFactor).
function CustomerSpend.Factor(player: Player): number
	return SpendRules.Factor(CustomerSpend.Permanent(player), CustomerSpend.Temporary(player))
end

function CustomerSpend.Init() end
function CustomerSpend.Start() end

return CustomerSpend
