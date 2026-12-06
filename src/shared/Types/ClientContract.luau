--!strict
-- ClientContract : noms des attributs répliqués et types des messages serveur -> client (contrat pour le HUD). Propriétaire : lead-luau-developer.
-- Le client LIT ces attributs et ÉCOUTE ces messages ; il n'écrit jamais rien qui fasse autorité.
-- Documentation complète (unités, moments de mise à jour) : docs/TECHNICAL_ARCHITECTURE.md §8.

-- Attributs posés par le serveur sur l'objet Player (répliqués à tous les clients).
local PlayerAttributes = table.freeze({
	DataState = "DataState", -- string : "Loading" | "Loaded"
	Euros = "Euros", -- number : solde entier en euros
	IncomePerMinute = "IncomePerMinute", -- number : revenu entier en €/min (arrondi inférieur)
	PlotIndex = "PlotIndex", -- number : 1..6, parcelle du joueur
	OfflineEarnings = "OfflineEarnings", -- number : euros versés à la connexion pour l'absence (0 si aucun)
	OfflineSeconds = "OfflineSeconds", -- number : durée d'absence prise en compte (plafonnée), secondes
	TutorialStep = "TutorialStep", -- number : étape sauvegardée du tutoriel
})

-- Attributs du Model de parcelle Workspace.MET_Plots.MET_Plot_<i>.
local PlotAttributes = table.freeze({
	PlotIndex = "PlotIndex", -- number : 1..6
	OwnerUserId = "OwnerUserId", -- number : UserId du propriétaire, 0 si libre
	OwnerName = "OwnerName", -- string : DisplayName du propriétaire, "" si libre
	State = "State", -- string : "Free" | "Reserved" | "Occupied"
})

-- Attributs de chaque Part MET_Element_<id> et de son ProximityPrompt "PurchasePrompt".
local ElementAttributes = table.freeze({
	ElementId = "ElementId", -- string : identifiant stable (Config.Economy.ElementOrder)
	Level = "Level", -- number : niveau actuel 0..MaxLevel
	MaxLevel = "MaxLevel", -- number : #Levels
	NextCost = "NextCost", -- number : coût du niveau suivant en euros, -1 si niveau max
	Purchasable = "Purchasable", -- boolean (sur le prompt) : un niveau suivant existe
})

export type DataState = "Loading" | "Loaded"
export type PlotState = "Free" | "Reserved" | "Occupied"

-- Messages du Remote "EconomyFeedback" (ToClient, RemoteEvent) : un seul argument, table de ce type.
export type PurchasedFeedback = {
	kind: "Purchased",
	elementId: string,
	level: number, -- nouveau niveau
	cost: number, -- euros débités
}
export type InsufficientFundsFeedback = {
	kind: "InsufficientFunds",
	elementId: string,
	cost: number, -- coût du niveau visé
	missing: number, -- euros manquants (> 0)
	secondsToAfford: number, -- estimation au revenu actuel (secondes entières >= 0), -1 si inconnue (revenu nul)
}
export type EconomyFeedback = PurchasedFeedback | InsufficientFundsFeedback

return table.freeze({
	PlayerAttributes = PlayerAttributes,
	PlotAttributes = PlotAttributes,
	ElementAttributes = ElementAttributes,
	PlotsFolderName = "MET_Plots",
	PlotNamePrefix = "MET_Plot_",
	ElementNamePrefix = "MET_Element_",
	PurchasePromptName = "PurchasePrompt",
	FeedbackRemote = "EconomyFeedback",
})
