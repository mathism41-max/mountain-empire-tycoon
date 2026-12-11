--!strict
-- PolicyRules : lecture PRUDENTE de la réponse de PolicyService:GetPolicyInfoForPlayerAsync pour les coffres payants (DEC-107 E), calcul PUR. Propriétaire : lead-luau-developer.
-- Règle (DEC-107 E, docs/reports/point-boutique-robux-lancement-2026-12-09.md §5 C) : un joueur est traité comme
-- RESTREINT (aucun coffre acheté en €) sauf si la réponse est arrivée, est une table, et porte
-- ArePaidRandomItemsRestricted == false EXACTEMENT. Appel en échec, réponse absente, champ manquant ou d'un autre
-- type : restreint. Les coffres GAGNÉS (cadeau du jour, quêtes, récompenses) ne passent jamais par ce module.
-- Dérogation Studio (MET_Debug « PolicyRestrict ») : `override` true / false prime sur la réponse ; nil = réponse.
-- Chance jamais vendue contre des € (COFFRES_V7 §20.3, DEC-107 E ; relecture QA m3) : tout objet à capacité de chance
-- (PotionLuckCocoa, capacité VariantLuck, et toute capacité dont le nom contient « Luck ») est EXCLU D'OFFICE de la
-- vitrine (ShopBuy, € achetables en Robux) et de l'atelier (ShardCraft), quel que soit le pays : un générateur de
-- vitrine ou d'atelier passe par `SellableForEuros` / `EuroShopPool`. Il reste gagnable (coffres, quêtes, cadeau).
-- Testé : tests/unit/Analytics.spec (section PolicyService).

local Chest = require(script.Parent.Parent.Types.Chest)

type CatalogItem = Chest.CatalogItem

export type PolicyState = {
	known: boolean, -- une réponse valide est arrivée
	restricted: boolean, -- coffres payants interdits (true tant que `known` est faux)
	override: boolean?, -- dérogation Studio (nil : aucune)
}

local PolicyRules = {}

-- Résultat d'un appel `pcall(GetPolicyInfoForPlayerAsync)` -> (réponse valide ?, restreint ?).
function PolicyRules.FromCall(ok: boolean, result: unknown): (boolean, boolean)
	if not ok or typeof(result) ~= "table" then
		return false, true
	end
	local flag = (result :: { [string]: unknown }).ArePaidRandomItemsRestricted
	if typeof(flag) ~= "boolean" then
		return false, true
	end
	return true, flag
end

function PolicyRules.NewState(): PolicyState
	return { known = false, restricted = true, override = nil }
end

-- Restreint pour les coffres payants ? (dérogation d'abord, puis réponse ; inconnu = restreint).
function PolicyRules.IsRestricted(state: PolicyState?): boolean
	if state == nil then
		return true
	end
	if state.override ~= nil then
		return state.override
	end
	return not state.known or state.restricted
end

-- Relecture QA S3-19 (2026-12-11) : attente avant le n-ième NOUVEL essai de GetPolicyInfoForPlayerAsync (n >= 1) :
-- 5 s, 15 s, puis toutes les 60 s TANT QUE la réponse est inconnue (avant : abandon après 3 essais, joueur restreint
-- toute la session). Le refus par défaut reste en place pendant l'attente.
PolicyRules.RetryDelays = table.freeze({ 5, 15 })
PolicyRules.SlowRetrySeconds = 60

function PolicyRules.RetryDelay(attempt: number): number
	if typeof(attempt) ~= "number" or attempt ~= attempt or attempt < 1 then
		return PolicyRules.RetryDelays[1]
	end
	return PolicyRules.RetryDelays[math.floor(attempt)] or PolicyRules.SlowRetrySeconds
end

-- Raison du refus d'un achat de coffre en € (nil : permis).
function PolicyRules.PaidChestRefusal(state: PolicyState?): "RegionRestricted"?
	return if PolicyRules.IsRestricted(state) then "RegionRestricted" else nil
end

-- ===== Chance jamais vendue contre des € (COFFRES_V7 §20.3) =====

-- Capacités de chance nommées (liste fermée) ; en plus, toute capacité dont le nom contient « Luck » (une capacité de
-- chance ajoutée plus tard est exclue sans retoucher ce module).
local LUCK_KINDS: { [string]: boolean } = table.freeze({ VariantLuck = true })

-- L'objet donne-t-il de la chance (variantes, tirages) ?
function PolicyRules.IsLuckItem(item: CatalogItem?): boolean
	local capability = if item ~= nil then item.capability else nil
	if capability == nil then
		return false
	end
	local kind = capability.kind
	return typeof(kind) == "string" and (LUCK_KINDS[kind] == true or string.find(kind, "Luck", 1, true) ~= nil)
end

-- L'objet peut-il être proposé en vitrine (contre des €) ou à l'atelier ? Non pour un objet inconnu ou à chance.
function PolicyRules.SellableForEuros(item: CatalogItem?): boolean
	return item ~= nil and not PolicyRules.IsLuckItem(item)
end

-- Réserve de tirage de la vitrine et de l'atelier : `items` sans les objets à chance (ordre gardé, nouvelle liste).
function PolicyRules.EuroShopPool(items: { CatalogItem }): { CatalogItem }
	local pool: { CatalogItem } = {}
	for _, item in items do
		if PolicyRules.SellableForEuros(item) then
			table.insert(pool, item)
		end
	end
	return pool
end

return table.freeze(PolicyRules)
