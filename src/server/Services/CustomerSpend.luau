--!strict
-- CustomerSpend : facteurs de la recette « Customer » du catalogue v7 et des soirs (radio, affiche, soir ; DEC-101, DEC-105), lus par VisitorService à chaque crédit, par la nuit d'hôtel et l'hôte VIP du sommet (ApplyItems, m3) et par la garde earnRate. Propriétaire : lead-luau-developer.
--
-- - Lecture seule : ne crédite rien, n'écrit rien. VisitorService multiplie SA recette client (raison "Customer") par
--   Factor(joueur) ; la garde earnRate reçoit Permanent (dans R_ref) et Temporary (dans le boost actif).
-- - Drapeaux : radio et affiche seulement si FeatureGate.IsOn("ItemsV7", joueur) ; soir seulement si
--   FeatureGate.IsOn("Evenings", joueur) (EveningService.KindFor). Éteints : 1 partout (recette inchangée).
-- - Sources : radio POSSÉDÉE (collection.owned.RadioVintage ; posée ou non, COFFRES_V7 §7.1), affiche active
--   (collection.potionEnds.poster > os.time()), soir en cours. Valeurs : Utilities/SpendRules.
-- - Boutique Robux (DEC-107 D) : pass ×2 argent = facteur PERMANENT en plus de la radio (PassFactor), drapeau RobuxShop.
-- - Requiert seulement BoostService (limite de cumul), FeatureGate, PlayerDataService, EveningService, RobuxPasses (aucun
--   cycle : BoostService ne requiert ni CustomerSpend ni VisitorService, vérifié le 2026-12-11).
-- - Accélération du 2026-12-12 soir (créateur : « ×2 après le carnet ») : NewStartFactor = Config/EconomyNewStart
--   .SpendFactor (NewStartRules.SpendFactor : drapeau NewStart allumé et valeur dans [1, 2], sinon 1), en PRODUIT dans
--   Factor et Permanent, hors de la borne de SpendRules et hors du budget des passes (ShopPermanent). ApplyItems (nuit
--   d'hôtel, hôte VIP) ne le prend PAS (hors du périmètre validé par l'économie).
-- - Achats multiplicatifs (DEC-172, DEC-173 D(a), lot 2) : MultFactor = EconomyService.GetMultFactor (1 drapeau
--   Features.MultiplicativeBuys éteint). Il multiplie la recette client (VisitorService, MultRules.CustomerCredit) et,
--   décision de l'économie (EconomyMult.Items.NightAndVipUseBonus), la nuit d'hôtel et l'hôte VIP (ApplyItems ;
--   QA R4 : l'ancien ItemsFactor, appelé nulle part, est retiré). Il n'entre NI dans Factor (attribut SpendFactor
--   du joueur), NI dans Permanent : le crédit hors ligne
--   (plafond Limits.MaxOfflineRefCents) et le pourboire restent calculés AVANT le bonus.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyShop = require(Shared.Config.EconomyShop)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local RobuxShopRules = require(Shared.Utilities.RobuxShopRules)
local SpendRules = require(Shared.Utilities.SpendRules)

local MultRules = require(Shared.Utilities.MultRules)

local BoostService = require(script.Parent.BoostService)
local EconomyService = require(script.Parent.EconomyService)
local EveningService = require(script.Parent.EveningService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local RobuxPasses = require(script.Parent.RobuxPasses)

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

-- Boutique Robux (DEC-107 D, COFFRES_V7 §18) : facteur PERMANENT des passes (pass ×2 argent ; VIP = 1), seulement
-- drapeau RobuxShop actif et pass reconnu par Services/RobuxPasses. Borné pour que radio × passes <= 2,20.
function CustomerSpend.PassFactor(player: Player): number
	if not FeatureGate.IsOn("RobuxShop", player) then
		return 1
	end
	return RobuxShopRules.PassFactor(
		RobuxPasses.Owns(player, "X2"),
		RobuxPasses.Owns(player, "Vip"),
		SpendRules.Permanent(CustomerSpend.OwnsRadio(player))
	)
end

-- Accélération du 2026-12-12 soir : facteur permanent du nouveau début (1 drapeau éteint ou valeur invalide).
function CustomerSpend.NewStartFactor(): number
	return NewStartRules.SpendFactor(NewStartLayout.IsOn())
end

-- Facteur permanent de la BOUTIQUE seulement (radio × passes, borné par Monetization.Budget.Permanent) : entrée
-- `permanentFactor` de la garde earnRate (le facteur du nouveau début y entre à part : `newStartFactor`).
function CustomerSpend.ShopPermanent(player: Player): number
	return SpendRules.Permanent(CustomerSpend.OwnsRadio(player)) * CustomerSpend.PassFactor(player)
end

-- Facteur PERMANENT (radio × passes × nouveau début) : compté dans R_ref (garde earnRate, primes en minutes de R_ref),
-- les plafonds du pourboire (TipService) et du crédit hors ligne (OfflineService). La recette de base du pack
-- « Pionnier » n'utilise que la radio (SpendRules.Permanent), jamais les passes (COFFRES_V7 §17.1).
function CustomerSpend.Permanent(player: Player): number
	return CustomerSpend.ShopPermanent(player) * CustomerSpend.NewStartFactor()
end

-- Facteur TEMPORAIRE (affiche × soir) : compté dans le boost actif de la garde, jamais dans R_ref. Limite de cumul
-- (2026-12-11) : réduit pour que groupe des temporaires (Fête…) × affiche × soir <= EconomyShop.ChestBonus.MaxPartyPoster
-- (×2,40 ; SpendRules.CapTemporary). Sans Fête : inchangé.
function CustomerSpend.Temporary(player: Player): number
	local raw = SpendRules.Temporary(CustomerSpend.PosterActive(player), EveningService.KindFor(player))
	if raw <= 1 then
		return 1
	end
	return SpendRules.CapTemporary(raw, BoostService.GetSpendMultiplier(player))
end

-- Facteur appliqué à la recette « Customer » : (radio × affiche × soir, borné à SpendRules.MaxFactor) × passes ×
-- nouveau début. Le pass ×2 reste hors de la borne de SpendRules (×2, inchangée) : il a son propre budget
-- (Monetization.Budget.Permanent). Le facteur du nouveau début (×2 ce soir) est un produit hors de ces deux bornes.
function CustomerSpend.Factor(player: Player): number
	local radio = SpendRules.Permanent(CustomerSpend.OwnsRadio(player))
	return SpendRules.Factor(radio, CustomerSpend.Temporary(player))
		* CustomerSpend.PassFactor(player)
		* CustomerSpend.NewStartFactor()
end

-- Fête ×2 : recette avec elle / sans elle (>= 1), limite de cumul de l'affiche et du soir comprise (sans Fête, ce
-- facteur temporaire est moins réduit). Mesure seulement (BoostService.NotePartyCredit), jamais un crédit.
function CustomerSpend.PartyShare(player: Player): number
	local with = BoostService.GetSpendMultiplier(player)
	local without = BoostService.GetSpendMultiplier(player, true)
	if with <= without or without <= 0 then
		return 1
	end
	local radio = SpendRules.Permanent(CustomerSpend.OwnsRadio(player))
	local raw = SpendRules.Temporary(CustomerSpend.PosterActive(player), EveningService.KindFor(player))
	local function total(group: number): number
		return group * SpendRules.Factor(radio, SpendRules.CapTemporary(raw, group))
	end
	return math.max(total(with) / total(without), 1)
end

-- Achats multiplicatifs (lot 2) : facteur de recette du profil (>= 1) ; 1 drapeau éteint.
function CustomerSpend.MultFactor(player: Player): number
	return EconomyService.GetMultFactor(player)
end

-- Montant d'une recette « Customer » encaissée hors de VisitorService (nuit d'hôtel : V1Service ; hôte VIP du sommet :
-- SummitService ; COFFRES_V7 §20.4 m3) : radio × affiche × soir (SpendRules.Apply, borné comme avant ; les passes Robux
-- n'y entrent PAS, à trancher par l'économie), puis × achats multiplicatifs (MultRules.ApplyFactor). Drapeau éteint :
-- exactement le SpendRules.Apply(cents, radio × affiche × soir) d'avant.
function CustomerSpend.ApplyItems(player: Player, cents: number): number
	local radio = SpendRules.Permanent(CustomerSpend.OwnsRadio(player))
	local applied = SpendRules.Apply(cents, SpendRules.Factor(radio, CustomerSpend.Temporary(player)))
	return MultRules.ApplyFactor(applied, CustomerSpend.MultFactor(player))
end

function CustomerSpend.Init() end
function CustomerSpend.Start() end

return CustomerSpend
