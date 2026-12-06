--!strict
-- Economy (types) : contrats de l'argent et des objectifs (raisons de mouvement, identifiants d'objectif). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs chiffrées : Config/Economy (Game & Economy). Règles : Utilities/EconomyRules.
-- Monnaie (D11, GDD §5) : TOUS les montants sont des CENTIMES ENTIERS (5,00 € = 500). docs/TechnicalArchitecture.md §3.

-- Raison d'un crédit (EconomyService.Credit). Seules "Customer" et "Objective" comptent dans stats.totalEarned.
--   Starting  : solde de départ, versé une seule fois par sauvegarde (PlayerData.startingBalanceGranted)
--   Customer  : paiement d'un client (forfait, location, chocolat) — VisitorService, jalon suivant
--   Objective : prime d'objectif — ObjectiveService uniquement
--   Refund    : remboursement d'une démolition (prix payé, 0 pour un objet offert) — Construction/Slope/Lift
--   Debug     : outil de playtest MET_Debug, refusé hors Studio
export type CreditReason = "Starting" | "Customer" | "Objective" | "Refund" | "Debug"

-- Raison d'un débit (EconomyService.TryDebit). Toutes sauf "Debug" comptent dans stats.totalSpent.
export type DebitReason = "Slope" | "Lift" | "Building" | "Decor" | "Upgrade" | "Debug"

export type MoneyReason = CreditReason | DebitReason

-- Objectifs guidés du prototype (GDD §5, ordre d'affichage dans Config/Economy.Objectives).
export type ObjectiveId =
	"TraceSlope"
	| "OpenStation"
	| "BuildRental"
	| "BuildCafe"
	| "Star1"
	| "UpgradeLift"
	| "Serve50Chocolates"
	| "Star2"
	| "Star3"
	| "Welcome100Skiers"

-- Condition de réussite (évaluée par le serveur ; le branchement réel arrive avec construction et visiteurs).
--   threshold : réputation minimale (Reputation), niveau (LiftLevel), compteur (ChocolatesServed, SkiersWelcomed).
export type ObjectiveConditionKind =
	"SlopePlaced"
	| "StationOpen"
	| "RentalPlaced"
	| "CafePlaced"
	| "Reputation"
	| "LiftLevel"
	| "ChocolatesServed"
	| "SkiersWelcomed"

export type ObjectiveSpec = {
	id: ObjectiveId,
	text: string, -- texte affiché (une ligne)
	reward: number, -- prime en centimes, entier > 0, versée une seule fois par sauvegarde
	condition: ObjectiveConditionKind,
	threshold: number?,
}

-- Refus de ObjectiveService.Complete.
export type ObjectiveRefusal = "NotLoaded" | "Unknown" | "AlreadyCompleted" | "PaymentFailed"

-- Refus d'un mouvement de solde (EconomyRules).
export type MoneyRefusal = "InvalidAmount" | "Insufficient" | "Cap"

local CREDIT_REASONS: { [string]: boolean } =
	table.freeze({ Starting = true, Customer = true, Objective = true, Refund = true, Debug = true })
local DEBIT_REASONS: { [string]: boolean } =
	table.freeze({ Slope = true, Lift = true, Building = true, Decor = true, Upgrade = true, Debug = true })

return table.freeze({
	CreditReasons = CREDIT_REASONS,
	DebitReasons = DEBIT_REASONS,
})
