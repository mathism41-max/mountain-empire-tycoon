--!strict
-- ClientContract : noms des attributs répliqués et types des messages serveur -> client. Propriétaire : lead-luau-developer.
-- Le client LIT ces attributs et ÉCOUTE ces messages ; il n'écrit jamais rien qui fasse autorité.
-- Référence : docs/TechnicalArchitecture.md §3 et §4.

local Station = require(script.Parent.Station)

-- Attributs posés par le serveur sur l'objet Player (répliqués à tous les clients).
local PlayerAttributes = table.freeze({
	DataState = "DataState", -- string : "Loading" | "Loaded" (posé par PlayerDataService)
	Euros = "Euros", -- number : solde entier en euros (posé par PlayerDataService au chargement et à chaque mouvement)
	TutorialStep = "TutorialStep", -- number : étape sauvegardée du tutoriel, 0 = non commencé (PlayerDataService)
	ValleyIndex = "ValleyIndex", -- number : 1..6, vallée du joueur (ValleyService, à venir)
})

-- Attributs du Model de vallée Workspace.MET_Map.Valleys.Valley_<i> (ValleyService, à venir).
local ValleyAttributes = table.freeze({
	ValleyIndex = "ValleyIndex", -- number : 1..6
	OwnerUserId = "OwnerUserId", -- number : UserId du propriétaire, 0 si libre
	OwnerName = "OwnerName", -- string : DisplayName du propriétaire, "" si libre
	State = "State", -- string : "Free" | "Reserved" | "Occupied"
})

export type DataState = "Loading" | "Loaded"
export type ValleyState = "Free" | "Reserved" | "Occupied"

-- Intention à laquelle répond un ActionResult (une valeur par Remote ToServer, présente ou à venir).
export type ActionKind =
	"TutorialAdvance"
	| "BuildPlace"
	| "BuildRemove"
	| "SlopeCommit"
	| "SlopeRemove"
	| "LiftPlace"
	| "LiftRemove"

-- Charge unique du Remote "ActionResult" (ToClient, RemoteEvent).
export type ActionResult = {
	action: ActionKind,
	ok: boolean,
	error: Station.ActionError?, -- présent si ok == false
	cost: number?, -- euros débités (actions payantes), entier
}

return table.freeze({
	PlayerAttributes = PlayerAttributes,
	ValleyAttributes = ValleyAttributes,
})
