--!strict
-- EconomyRules : règles PURES de l'argent (crédit, débit, solde jamais négatif) et des objectifs (une seule prime, ordre libre). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance) : appliqué par EconomyService et ObjectiveService, testé par
-- tests/unit/Economy.spec. Montants en CENTIMES ENTIERS. Valeurs : Config/Economy.

local Buildings = require(script.Parent.Parent.Config.Buildings)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Limits = require(script.Parent.Parent.Config.Limits)

type ObjectiveId = EconomyTypes.ObjectiveId
type ObjectiveSpec = EconomyTypes.ObjectiveSpec
type MoneyRefusal = EconomyTypes.MoneyRefusal

local EconomyRules = {}

local OBJECTIVES_BY_ID: { [string]: ObjectiveSpec } = {}
for _, objective in Economy.Objectives do
	OBJECTIVES_BY_ID[objective.id] = objective
end
table.freeze(OBJECTIVES_BY_ID)

-- ===== Argent =====

-- Montant d'un mouvement : entier strictement positif, fini, au plus Limits.MaxCents.
function EconomyRules.IsValidAmount(cents: unknown): boolean
	return typeof(cents) == "number"
		and cents == cents
		and cents > 0
		and cents <= Limits.MaxCents
		and math.floor(cents) == cents
end

-- Crédit : renvoie (accepté, nouveau solde, refus). Refus si montant invalide ou si le solde dépasserait
-- Limits.MaxCents (le solde reste inchangé).
function EconomyRules.ApplyCredit(balance: number, cents: unknown): (boolean, number, MoneyRefusal?)
	if not EconomyRules.IsValidAmount(cents) then
		return false, balance, "InvalidAmount"
	end
	local newBalance = balance + (cents :: number)
	if newBalance > Limits.MaxCents then
		return false, balance, "Cap"
	end
	return true, newBalance, nil
end

-- Débit : renvoie (accepté, nouveau solde, refus). Refus si montant invalide ou solde insuffisant :
-- le solde n'est JAMAIS négatif et reste inchangé en cas de refus (pas de débit partiel).
function EconomyRules.ApplyDebit(balance: number, cents: unknown): (boolean, number, MoneyRefusal?)
	if not EconomyRules.IsValidAmount(cents) then
		return false, balance, "InvalidAmount"
	end
	if (cents :: number) > balance then
		return false, balance, "Insufficient"
	end
	return true, balance - (cents :: number), nil
end

-- Raisons comptées dans les statistiques (D11 : on mesure ce qui vient des clients et des primes). GDD v1.4 §11.3 :
-- les trouvailles d'Émile ("StoryFind") sont des primes.
function EconomyRules.CountsAsEarned(reason: EconomyTypes.CreditReason): boolean
	return reason == "Customer" or reason == "Objective" or reason == "StoryFind" or reason == "DailyGift"
end

-- GDD v1.4 §11.3 (plafond D11 des trouvailles) : raisons comptées comme PRIMES (stats.bonusEarned, schéma v7) ; les
-- recettes "Customer" vont dans stats.customerEarned.
function EconomyRules.CountsAsBonus(reason: EconomyTypes.CreditReason): boolean
	return reason == "Objective" or reason == "StoryFind" or reason == "DailyGift"
end

function EconomyRules.CountsAsSpent(reason: EconomyTypes.DebitReason): boolean
	return reason ~= "Debug"
end

-- E2-04 (revue QA jalon 2) : raisons acceptées par EconomyService.Credit PUBLIC. "Starting" (solde de départ,
-- une fois par sauvegarde), "Objective" (prime, une fois par objectif) et "StoryFind" (trouvaille, une fois par
-- mission, GDD v1.4 §11.3) ne passent que par leurs chemins internes, qui portent la règle « une seule fois » : un
-- autre service ne peut pas les invoquer.
local PUBLIC_CREDIT_REASONS: { [string]: boolean } = table.freeze({ Customer = true, Refund = true, Debug = true })

function EconomyRules.IsPublicCreditReason(reason: unknown): boolean
	return typeof(reason) == "string" and PUBLIC_CREDIT_REASONS[reason] == true
end

-- ===== Prix calculés et remboursements (jalon 4, correctif QA E3-04 ; règle E4-03) =====

-- Prix d'une piste (GDD §5) : Slope.BaseCost + Slope.CostPerMeter par mètre, longueur arrondie au mètre
-- SUPÉRIEUR (la tolérance de 1e-6 m évite qu'un bruit de calcul, 150.0000001 m, coûte un mètre de plus).
function EconomyRules.SlopeCost(lengthMeters: number): number
	local meters = math.max(0, math.ceil(lengthMeters - 1e-6))
	return Economy.Slope.BaseCost + Economy.Slope.CostPerMeter * meters
end

-- Coût de chaque niveau (niveau 1 = prix de pose, puis améliorations), par genre d'objet sauvegardé.
-- "Slope" : la piste la plus longue autorisée (Slope.MaxLength) ; "TBar" : le téléski. Chaque décoration vendue
-- (Economy.Decor : prototype et kit de la phase 3) a un seul niveau ; un repère offert (Landmark, phase 3) coûte 0.
local LEVEL_COSTS: { [string]: { number } } = {
	Rental = table.freeze({ Economy.Rental.Cost, Economy.Rental.Level2Cost }),
	Cafe = table.freeze({ Economy.Cafe.Cost, Economy.Cafe.Level2Cost }),
	TBar = table.freeze({ Economy.Lift.Cost, Economy.Lift.Level2Cost }),
	Slope = table.freeze({ EconomyRules.SlopeCost(Economy.Slope.MaxLength) }),
	WelcomeArch = table.freeze({ 0 }), -- repère offert (objectif PostcardStation) : jamais vendu, remboursé 0 €
	Groomer = table.freeze({ Economy.Groomer.Cost }), -- phase 3, tranche B : garage + dameuse, un seul niveau
	-- Alpha, lot 2 : télésiège (EconomyAlpha.Chair.Cost), un seul niveau en alpha. Pas encore de plafond historique
	-- (Economy.RefundCeilings.Chair, à ajouter par le game-economy-designer) : borne = prix actuel.
	Chair = table.freeze({ EconomyAlpha.Chair.Cost }),
}
for kind, price in Economy.Decor do
	LEVEL_COSTS[kind] = table.freeze({ price })
end
-- B6 : petits commerces et luge des enfants (Config/Buildings.SpotOrder), un seul niveau, prix de la fiche (lignes
-- « Opens » de Config/EconomyProgression.Upgrades.SmallSpots). Pas de plafond historique : borne = prix actuel.
for _, kind in Buildings.SpotOrder do
	LEVEL_COSTS[kind] = table.freeze({ Buildings.Specs[kind].cost })
end
table.freeze(LEVEL_COSTS)

-- Genre sauvegardé -> clé de Config Economy.RefundCeilings (règle E4-03). Le téléski est sauvegardé "TBar".
-- Le repère offert n'a pas de plafond : MaxPaid = 0 (remboursement 0 €).
local CEILING_KEYS: { [string]: string } = {
	Rental = "Rental",
	Cafe = "Cafe",
	TBar = "Lift",
	Slope = "Slope",
	Groomer = "Groomer", -- phase 3, tranche B
}
for kind in Economy.Decor do
	CEILING_KEYS[kind] = kind
end
table.freeze(CEILING_KEYS)

-- Prix catalogue ACTUEL d'un objet de ce genre à ce niveau : somme des coûts des niveaux 1..level de la Config
-- (un niveau au-delà des niveaux définis compte comme le dernier niveau défini). nil si genre inconnu.
function EconomyRules.FullPrice(kind: unknown, level: unknown): number?
	local costs = if typeof(kind) == "string" then LEVEL_COSTS[kind] else nil
	if costs == nil then
		return nil
	end
	local levelNumber = if typeof(level) == "number" and level == level then math.floor(level) else 1
	local total = 0
	for index = 1, math.clamp(levelNumber, 1, #costs) do
		total += costs[index]
	end
	return total
end

-- Règle E4-03 (GDD v1.2 §5) : borne appliquée à `paid` = max(plafond historique du genre, prix actuel). Pure.
-- Une baisse de prix ne fait donc jamais baisser la borne (le remboursement dû reste le prix payé).
function EconomyRules.RefundBound(ceiling: number?, currentPrice: number): number
	return math.max(ceiling or 0, currentPrice)
end

-- E3-04 + E4-03 : prix payé MAXIMAL accepté pour un objet de ce genre à ce niveau = RefundBound(plafond
-- historique Economy.RefundCeilings, FullPrice actuel). Comme chaque plafond >= prix complet du genre (contrôle
-- au chargement de la Config), la borne vaut le plafond du genre, quel que soit le niveau. nil si genre inconnu.
-- Sert à borner `paid` relu d'une sauvegarde (corrompue ou éditée à la main).
function EconomyRules.MaxPaid(kind: unknown, level: unknown): number?
	local current = EconomyRules.FullPrice(kind, level)
	if current == nil then
		return nil
	end
	local key = CEILING_KEYS[kind :: string]
	local ceiling = if key then (Economy.RefundCeilings :: any)[key] :: number? else nil
	return EconomyRules.RefundBound(ceiling, current)
end

-- Jalon 5 : prix de l'amélioration d'un objet de ce genre depuis le niveau `level` vers level + 1 (Config
-- Level2Cost), nil si le genre ne s'améliore pas (décorations, piste), si le niveau suivant n'existe pas dans la
-- Config ou dépasse Limits.MaxLevel. Après l'amélioration, paid = FullPrice(kind, level + 1) <= MaxPaid (E3-04).
function EconomyRules.UpgradeCost(kind: unknown, level: unknown): number?
	local costs = if typeof(kind) == "string" and kind ~= "Slope" then LEVEL_COSTS[kind] else nil
	if costs == nil or typeof(level) ~= "number" or level ~= level or math.floor(level) ~= level or level < 1 then
		return nil
	end
	if level + 1 > Limits.MaxLevel then
		return nil
	end
	return costs[level + 1]
end

-- Prix payé borné dans [0, bound] (entier). Renvoie (valeur bornée, corrigée ?). Pure (testée avec des bornes
-- quelconques : règle E4-03 après une baisse de prix).
function EconomyRules.ClampToBound(paid: unknown, bound: number): (number, boolean)
	if typeof(paid) ~= "number" or paid ~= paid then
		return 0, true
	end
	local clamped = math.clamp(math.floor(paid), 0, math.max(0, bound))
	return clamped, clamped ~= paid
end

-- Prix payé borné dans [0, MaxPaid(kind, level)] (entier). Renvoie (valeur bornée, corrigée ?). Genre inconnu :
-- 0 (aucun remboursement possible pour un objet que la Config ne connaît pas).
function EconomyRules.ClampPaid(kind: unknown, level: unknown, paid: unknown): (number, boolean)
	return EconomyRules.ClampToBound(paid, EconomyRules.MaxPaid(kind, level) or 0)
end

-- Remboursement d'une démolition (GDD §5) : DemolishRefundPercent (100 %) du prix payé, améliorations comprises ;
-- objet offert : GiftedRefundPercent (0 %). Prix payé borné par ClampPaid (E3-04). Entier, arrondi au centime
-- inférieur, jamais négatif.
function EconomyRules.RefundFor(kind: unknown, level: unknown, paid: unknown, gifted: boolean): number
	local base = EconomyRules.ClampPaid(kind, level, paid)
	local percent = if gifted then Economy.GiftedRefundPercent else Economy.DemolishRefundPercent
	return math.max(0, math.floor(base * percent / 100))
end

-- ===== Objectifs =====

function EconomyRules.GetObjective(id: unknown): ObjectiveSpec?
	if typeof(id) ~= "string" then
		return nil
	end
	return OBJECTIVES_BY_ID[id]
end

-- Un objectif peut être validé s'il existe dans la Config et n'est pas déjà dans l'ensemble des réussis
-- (une seule prime par sauvegarde, dans n'importe quel ordre). Renvoie (possible, refus, définition).
function EconomyRules.CanCompleteObjective(
	completed: { [string]: number },
	id: unknown
): (boolean, ("Unknown" | "AlreadyCompleted")?, ObjectiveSpec?)
	local objective = EconomyRules.GetObjective(id)
	if objective == nil then
		return false, "Unknown", nil
	end
	if completed[objective.id] ~= nil then
		return false, "AlreadyCompleted", objective
	end
	return true, nil, objective
end

-- Séquence complète de validation d'un objectif (appliquée par ObjectiveService.Complete) :
-- vérifier, MARQUER réussi, puis payer ; si le paiement échoue, le marquage est annulé.
-- E2-01 (revue QA jalon 2) : l'état qui empêche un second paiement est posé AVANT le crédit. Un écouteur
-- synchrone (signal émis pendant le crédit) qui rappelle Complete pour le même objectif reçoit
-- "AlreadyCompleted" : la prime ne peut pas être versée deux fois.
-- `pay(objective)` verse la prime et renvoie true si elle est créditée. Phase 3 : un objectif à récompense OBJET
-- (reward = 0, gift présent : PostcardStation) ne verse rien, `pay` n'est pas appelé ; le cadeau est accordé par
-- l'écouteur du signal ObjectiveCompleted (ConstructionService).
-- Renvoie (réussi, refus, définition).
function EconomyRules.CompleteObjective(
	completed: { [string]: number },
	id: unknown,
	now: number,
	pay: (ObjectiveSpec) -> boolean
): (boolean, ("Unknown" | "AlreadyCompleted" | "PaymentFailed")?, ObjectiveSpec?)
	local possible, refusal, objective = EconomyRules.CanCompleteObjective(completed, id)
	if not possible or objective == nil then
		return false, refusal, objective
	end
	completed[objective.id] = now
	if objective.reward > 0 and not pay(objective) then
		completed[objective.id] = nil
		return false, "PaymentFailed", objective
	end
	return true, nil, objective
end

-- Objectif affiché : le premier de la liste (ordre de la Config) qui n'est pas réussi ; nil si tous le sont.
function EconomyRules.CurrentObjective(completed: { [string]: number }): ObjectiveSpec?
	for _, objective in Economy.Objectives do
		if completed[objective.id] == nil then
			return objective
		end
	end
	return nil
end

-- Phase 3 : objectifs de la Config dont la condition est `condition` (ordre de la Config).
function EconomyRules.ObjectivesWithCondition(condition: EconomyTypes.ObjectiveConditionKind): { ObjectiveSpec }
	local list: { ObjectiveSpec } = {}
	for _, objective in Economy.Objectives do
		if objective.condition == condition then
			table.insert(list, objective)
		end
	end
	return list
end

-- Nombre d'objectifs de la Config réussis (les identifiants inconnus conservés en sauvegarde ne comptent pas).
function EconomyRules.CompletedCount(completed: { [string]: number }): number
	local count = 0
	for _, objective in Economy.Objectives do
		if completed[objective.id] ~= nil then
			count += 1
		end
	end
	return count
end

-- Attribut Player ObjectivesDone (PHASE3_UI_HISTOIRE §7 point 7) : identifiants des objectifs de la Config réussis,
-- dans l'ordre de la Config, séparés par des virgules (« TraceSlope,OpenStation » ; "" si aucun). Exact dans l'ordre
-- libre (le journal ne déduit plus « fait » de CurrentObjective). Taille : <= 24 objectifs x 33 caractères.
function EconomyRules.CompletedList(completed: { [string]: number }): string
	local ids: { string } = {}
	for _, objective in Economy.Objectives do
		if completed[objective.id] ~= nil then
			table.insert(ids, objective.id)
		end
	end
	return table.concat(ids, ",")
end

-- Lecture méfiante de l'attribut ObjectivesDone (client) : ensemble des identifiants CONNUS de la Config ; toute
-- autre valeur (type, identifiant inconnu, texte trop long) est ignorée.
function EconomyRules.ParseCompletedList(value: unknown): { [string]: boolean }
	local done: { [string]: boolean } = {}
	if typeof(value) ~= "string" or #value > 4096 then
		return done
	end
	for id in string.gmatch(value, "[^,]+") do
		if EconomyRules.GetObjective(id) ~= nil then
			done[id] = true
		end
	end
	return done
end

return table.freeze(EconomyRules)
