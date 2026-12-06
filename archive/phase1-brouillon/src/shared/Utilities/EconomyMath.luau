--!strict
-- EconomyMath : calculs purs de l'économie (revenu/min, versement avec report, hors ligne, évaluation d'achat). Propriétaire : lead-luau-developer.
-- Module PUR : aucun service ni Instance Roblox, aucun état ; la configuration est injectée (tests : tests/unit/EconomyMath.spec.luau).
-- Les règles appliquées sont celles de docs/ECONOMY_DESIGN.md §2 (numérotées R1..R7 ci-dessous).

local Economy = require(script.Parent.Parent.Config.Economy)

export type EconomyConfig = Economy.EconomyConfig
export type Levels = { [string]: number }

export type PurchaseStatus = "Ok" | "UnknownElement" | "InvalidLevel" | "MaxLevel" | "InsufficientFunds"

export type PurchaseEvaluation = {
	status: PurchaseStatus,
	nextLevel: number, -- niveau visé (0 si élément inconnu ou niveau invalide)
	cost: number, -- coût du niveau visé (0 si aucun)
	missing: number, -- euros manquants (> 0 seulement si InsufficientFunds)
}

-- Tolérance pour les arrondis inférieurs : un produit flottant comme 65 * 1.1 = 71.50000000000001 ou une
-- somme de reports 6.9999999999 ne doit pas perdre 1 €. Très inférieur au plus petit montant utile (1 €).
local EPSILON = 1e-9

local EconomyMath = {}

local function isFinite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

local function floorTolerant(n: number): number
	return math.floor(n + EPSILON)
end

-- R7 : niveau maximal d'un élément = #Levels (0 si l'élément est inconnu).
function EconomyMath.MaxLevel(config: EconomyConfig, elementId: string): number
	local element = config.Elements[elementId]
	return if element then #element.Levels else 0
end

-- Coût du niveau suivant, ou nil si l'élément est inconnu, le niveau actuel invalide ou déjà maximal.
function EconomyMath.NextLevelCost(config: EconomyConfig, elementId: string, currentLevel: number): number?
	local element = config.Elements[elementId]
	if element == nil or currentLevel < 0 or math.floor(currentLevel) ~= currentLevel then
		return nil
	end
	local nextLevel = element.Levels[currentLevel + 1]
	return if nextLevel then nextLevel.Cost else nil
end

-- R1 : (BaseIncomePerMinute + Σ IncomePerMinute) × Π IncomeMultiplier, sur le niveau ACTUEL de chaque élément
-- (N2 remplace N1). Parcours dans ElementOrder pour un produit flottant déterministe. Niveaux hors bornes ignorés.
function EconomyMath.IncomePerMinute(config: EconomyConfig, levels: Levels): number
	local sum = config.BaseIncomePerMinute
	local multiplier = 1
	for _, elementId in config.ElementOrder do
		local element = config.Elements[elementId]
		local level = levels[elementId]
		if element and level and level >= 1 then
			local levelConfig = element.Levels[level]
			if levelConfig then
				sum += levelConfig.IncomePerMinute
				multiplier *= levelConfig.IncomeMultiplier or 1
			end
		end
	end
	return sum * multiplier
end

-- R3 : valeur affichée en €/min = partie entière.
function EconomyMath.DisplayIncomePerMinute(ratePerMinute: number): number
	if not isFinite(ratePerMinute) or ratePerMinute <= 0 then
		return 0
	end
	return floorTolerant(ratePerMinute)
end

-- R2 : versement d'un intervalle. Renvoie (euros entiers à créditer, nouveau reste fractionnaire à reporter).
-- Le reste est gardé en mémoire serveur (non sauvegardé). Entrées invalides -> (0, 0).
function EconomyMath.Payout(ratePerMinute: number, intervalSeconds: number, carry: number): (number, number)
	if not isFinite(ratePerMinute) or not isFinite(intervalSeconds) or not isFinite(carry) then
		return 0, 0
	end
	if ratePerMinute <= 0 or intervalSeconds <= 0 then
		return 0, math.max(0, carry)
	end
	local exact = ratePerMinute * intervalSeconds / 60 + math.max(0, carry)
	local credit = floorTolerant(exact)
	return credit, math.max(0, exact - credit)
end

-- R5 : gain hors ligne = floor(min(durée, MaxSeconds) / 60 × revenu/min × Rate) ; 0 si durée <= 0 ou non finie.
-- Renvoie (euros, secondes réellement comptées).
function EconomyMath.OfflineEarnings(
	ratePerMinute: number,
	elapsedSeconds: number,
	offline: Economy.OfflineIncomeConfig
): (number, number)
	if not isFinite(elapsedSeconds) or not isFinite(ratePerMinute) or elapsedSeconds <= 0 or ratePerMinute <= 0 then
		return 0, 0
	end
	local counted = math.min(elapsedSeconds, offline.MaxSeconds)
	return floorTolerant(counted / 60 * ratePerMinute * offline.Rate), counted
end

-- R4 : secondes estimées avant de pouvoir payer `cost` = ceil((coût − solde) / revenu/min × 60).
-- 0 si déjà abordable ; math.huge si le revenu est nul (ne devrait pas arriver : revenu de base > 0).
-- Attention : valeur non finie possible, à ne JAMAIS envoyer telle quelle au client (EconomyService la remplace
-- par -1, voir ClientContract.InsufficientFundsFeedback).
function EconomyMath.SecondsToAfford(cost: number, balance: number, ratePerMinute: number): number
	if balance >= cost then
		return 0
	end
	if not isFinite(ratePerMinute) or ratePerMinute <= 0 then
		return math.huge
	end
	return math.ceil((cost - balance) / ratePerMinute * 60 - EPSILON)
end

-- R4 + R7 : évalue l'achat du niveau suivant de `elementId` (n'applique rien).
function EconomyMath.EvaluatePurchase(
	config: EconomyConfig,
	levels: Levels,
	balance: number,
	elementId: string
): PurchaseEvaluation
	local element = config.Elements[elementId]
	if element == nil then
		return { status = "UnknownElement", nextLevel = 0, cost = 0, missing = 0 }
	end
	local current = levels[elementId] or 0
	if current < 0 or math.floor(current) ~= current or current > #element.Levels then
		return { status = "InvalidLevel", nextLevel = 0, cost = 0, missing = 0 }
	end
	local nextLevel = current + 1
	local levelConfig = element.Levels[nextLevel]
	if levelConfig == nil then
		return { status = "MaxLevel", nextLevel = nextLevel, cost = 0, missing = 0 }
	end
	local cost = levelConfig.Cost
	if balance < cost then
		return { status = "InsufficientFunds", nextLevel = nextLevel, cost = cost, missing = cost - balance }
	end
	return { status = "Ok", nextLevel = nextLevel, cost = cost, missing = 0 }
end

return table.freeze(EconomyMath)
