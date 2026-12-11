--!strict
-- SpendRules : facteurs de la recette « Customer » ajoutés par le catalogue v7 et les soirs (DEC-101, DEC-105 ; COFFRES_V7 §5.3 et §7, SOIREES §4.2), calcul PUR. Propriétaire : lead-luau-developer.
-- Ce ne sont PAS des primes : le surplus est crédité avec la recette, raison "Customer" (customerEarned), hors BonusCap.
--   permanent  = radio possédée (×1,10)                       -> compté dans R_ref de la garde earnRate et des primes
--   temporaire = affiche active (×1,20) × soir (×1,10 / ×1,20) -> compté dans le boost actif de la garde, jamais dans R_ref
-- Le taux d'arrivée n'est JAMAIS touché. Testé : tests/unit/ItemsV7.spec.

local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local EveningRules = require(script.Parent.EveningRules)
local ItemCapabilities = require(script.Parent.Parent.Config.ItemCapabilities)

local SpendRules = {}

-- Facteur permanent (radio possédée, posée ou non ; une étoile, un givré ou un diamant ne le change pas).
function SpendRules.Permanent(ownsRadio: boolean): number
	return if ownsRadio then 1 + EconomyShop.Radio.ClientPct / 100 else 1
end

-- DEC-107 C : la radio est-elle due par la progression ? (pas encore possédée ET palier de renommée >= GrantTier).
-- `tier` invalide (NaN, négatif, non nombre) : jamais due. Le don lui-même est fait par Services/ItemsV7Service.
function SpendRules.RadioDue(owned: boolean, tier: unknown, grantTier: number?): boolean
	local want = grantTier or EconomyShop.Radio.GrantTier
	return not owned and typeof(tier) == "number" and tier == tier and tier >= want and tier < math.huge
end

-- Facteur temporaire (affiche active, soir en cours).
function SpendRules.Temporary(posterActive: boolean, evening: EveningRules.EveningKind?): number
	local poster = if posterActive then 1 + ItemCapabilities.Potions.AffluencePct / 100 else 1
	return poster * EveningRules.SpendFactor(evening)
end

-- Limite de cumul (2026-12-11, soirs allumés) : Fête × affiche × soir donnait ×2,88. Le facteur temporaire (affiche ×
-- soir) est réduit pour que `groupe` (Fête, Coup de feu, boost gagné, ×2 du pack : BoostService.GetSpendMultiplier) ×
-- temporaire ne dépasse jamais EconomyShop.ChestBonus.MaxPartyPoster (×2,40, BONUS_COFFRES §5.1, DEC-136). Il ne descend
-- jamais sous 1 : un groupe déjà au-dessus de la limite (courbe B, boost gagné jusqu'à ×5) garde sa propre valeur,
-- l'affiche et le soir n'y ajoutent alors rien. Sans boost du groupe (×1), rien ne change (affiche × soir violet = 1,44).
function SpendRules.CapTemporary(temporary: number, group: number, cap: number?): number
	local t = if typeof(temporary) == "number" and temporary == temporary and temporary >= 1 then temporary else 1
	local g = if typeof(group) == "number" and group == group and group >= 1 and group < math.huge then group else 1
	local limit = cap or EconomyShop.ChestBonus.MaxPartyPoster
	return math.clamp(math.min(t, limit / g), 1, math.huge)
end

-- Plafond de sûreté du produit (radio × affiche × soir violet = 1,584) : une Config fautive ne peut pas dépasser ×2.
SpendRules.MaxFactor = 2

function SpendRules.Factor(permanent: number, temporary: number): number
	local p = if permanent == permanent then permanent else 1
	local t = if temporary == temporary then temporary else 1
	return math.clamp(p * t, 1, SpendRules.MaxFactor)
end

-- COFFRES_V7 §20.4 (m3, « oui, partout ») : montant d'une recette « Customer » encaissée à la main (nuit d'hôtel, hôte
-- VIP du sommet) × facteur (SpendRules.Factor : radio × affiche × soir). Entier, arrondi en dessous ; facteur invalide
-- ou < 1 : montant inchangé ; borné à MaxFactor. `cents` <= 0 ou invalide : rendu tel quel (l'appelant le refuse).
function SpendRules.Apply(cents: number, factor: number): number
	if typeof(cents) ~= "number" or cents ~= cents or cents <= 0 or cents == math.huge then
		return cents
	end
	local f = if typeof(factor) == "number" and factor == factor then math.clamp(factor, 1, SpendRules.MaxFactor) else 1
	if f == 1 then
		return cents
	end
	return math.floor(cents * f)
end

return table.freeze(SpendRules)
