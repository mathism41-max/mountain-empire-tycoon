--!strict
-- Strings : textes affichés par le HUD et le mode construction (table unique, future localisation). Propriétaire : lead-luau-developer.
-- Textes courts : une ligne lisible à la télévision. Les montants sont mis en forme par Utilities/Format.Money.

local Strings = {}

-- Refus d'une pose ou d'une démolition (Station.ActionError), côté serveur ou aperçu local.
Strings.Errors = table.freeze({
	NotLoaded = "Ta station est encore en cours de chargement.",
	NotOwner = "Tu ne peux construire que dans ta vallée.",
	OutOfZone = "Hors de la zone constructible (le front de neige).",
	Overlap = "Trop près d'un autre bâtiment.",
	Cap = "Limite atteinte pour cet élément.",
	Funds = "Pas assez d'argent.",
	Invalid = "Action impossible.",
	Locked = "Se débloque à l'ouverture de la station.",
	Busy = "Patiente une seconde…",
	NoTarget = "Vise le sol de ta vallée.",
	NoRemoveTarget = "Vise un de tes bâtiments pour le démolir.",
})

Strings.Hud = table.freeze({
	Loading = "Chargement de ta station…",
	ObjectivePrefix = "Objectif : ",
	ObjectiveReward = "prime",
	ObjectivesDone = "Tous les objectifs sont réussis !",
	StationClosed = "Station fermée",
	StationOpen = "Station ouverte",
	StationForced = "Station ouverte (test Studio)",
	Locked = "À l'ouverture",
	BuildTitle = "Construire",
	ObjectiveReached = "Objectif réussi !",
})

-- Aides de commandes : « {touche} : {action} ».
Strings.Actions = table.freeze({
	ToggleBuild = "construire",
	Confirm = "poser",
	Rotate = "pivoter",
	Select = "choisir",
	RemoveHold = "maintenir pour démolir",
	Cancel = "quitter",
	Pan = "déplacer la vue",
	Zoom = "zoom",
})

-- Boutons tactiles (texte court).
Strings.Touch = table.freeze({
	ToggleBuild = "Construire",
	Confirm = "Poser",
	RotateLeft = "↺",
	RotateRight = "↻",
	SelectPrev = "◀",
	SelectNext = "▶",
	Remove = "Démolir",
	Cancel = "Quitter",
})

Strings.TapAgainToRemove = "Touche encore « Démolir » pour confirmer."

function Strings.Placed(name: string, cost: string): string
	return `{name} construit : -{cost}`
end

function Strings.Removed(name: string, refund: string): string
	return `{name} démoli : +{refund} remboursés`
end

function Strings.FundsNeeded(cost: string): string
	return `Pas assez d'argent : il faut {cost}.`
end

function Strings.Removing(name: string): string
	return `Démolition : {name}…`
end

return table.freeze(Strings)
