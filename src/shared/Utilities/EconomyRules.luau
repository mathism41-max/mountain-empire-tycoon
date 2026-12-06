--!strict
-- EconomyRules : règles PURES de l'argent (crédit, débit, solde jamais négatif) et des objectifs (une seule prime, ordre libre). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance) : appliqué par EconomyService et ObjectiveService, testé par
-- tests/unit/Economy.spec. Montants en CENTIMES ENTIERS. Valeurs : Config/Economy.

local Economy = require(script.Parent.Parent.Config.Economy)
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

-- Raisons comptées dans les statistiques (D11 : on mesure ce qui vient des clients et des primes).
function EconomyRules.CountsAsEarned(reason: EconomyTypes.CreditReason): boolean
	return reason == "Customer" or reason == "Objective"
end

function EconomyRules.CountsAsSpent(reason: EconomyTypes.DebitReason): boolean
	return reason ~= "Debug"
end

-- E2-04 (revue QA jalon 2) : raisons acceptées par EconomyService.Credit PUBLIC. "Starting" (solde de départ,
-- une fois par sauvegarde) et "Objective" (prime, une fois par objectif) ne passent que par leurs chemins
-- internes, qui portent la règle « une seule fois » : un autre service ne peut pas les invoquer.
local PUBLIC_CREDIT_REASONS: { [string]: boolean } = table.freeze({ Customer = true, Refund = true, Debug = true })

function EconomyRules.IsPublicCreditReason(reason: unknown): boolean
	return typeof(reason) == "string" and PUBLIC_CREDIT_REASONS[reason] == true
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
-- `pay(objective)` verse la prime et renvoie true si elle est créditée.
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
	if not pay(objective) then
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

return table.freeze(EconomyRules)
