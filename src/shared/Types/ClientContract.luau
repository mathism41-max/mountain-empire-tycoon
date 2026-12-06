--!strict
-- ClientContract : noms des attributs répliqués et types des messages serveur -> client. Propriétaire : lead-luau-developer.
-- Le client LIT ces attributs et ÉCOUTE ces messages ; il n'écrit jamais rien qui fasse autorité.
-- Référence : docs/TechnicalArchitecture.md §3 et §4.

local Station = require(script.Parent.Station)

-- Attributs posés par le serveur sur l'objet Player (répliqués à tous les clients).
local PlayerAttributes = table.freeze({
	DataState = "DataState", -- string : "Loading" | "Loaded" (PlayerDataService)
	Cents = "Cents", -- number : solde en CENTIMES entiers (EconomyService, au chargement et à chaque mouvement)
	CurrentObjective = "CurrentObjective", -- string : ObjectiveId affiché, "" si tous réussis (ObjectiveService)
	ObjectivesCompleted = "ObjectivesCompleted", -- number : objectifs de la Config réussis (ObjectiveService)
	ValleyIndex = "ValleyIndex", -- number : 1..6, vallée du joueur, 0 si aucune (ValleyService)
	StationOpen = "StationOpen", -- boolean : station ouverte (StationService ; ouverture forcée Studio comprise)
})

-- Attributs du Model de vallée Workspace.MET_Map.Valleys.Valley_<i> (ValleyService ; OriginCFrame, BoundsMin et
-- BoundsMax sont aussi posés par l'outil greybox).
local ValleyAttributes = table.freeze({
	ValleyIndex = "ValleyIndex", -- number : 1..6
	OwnerUserId = "OwnerUserId", -- number : UserId du propriétaire, 0 si libre
	OwnerName = "OwnerName", -- string : DisplayName du propriétaire, "" si libre
	State = "State", -- string : "Free" | "Reserved" | "Occupied"
	OriginCFrame = "OriginCFrame", -- CFrame : repère local de la vallée (= Origin.CFrame)
	BoundsMin = "BoundsMin", -- Vector3 : coin min du gabarit, repère local (caméra de construction)
	BoundsMax = "BoundsMax", -- Vector3 : coin max du gabarit, repère local
})

-- Attributs d'une Part de zone (Zones/*, tag World.ZoneTag), posés par l'outil greybox.
local ZoneAttributes = table.freeze({
	ZoneKind = "ZoneKind", -- string : "Building" | "Slope" | "Lift"
	ValleyIndex = "ValleyIndex", -- number : vallée à laquelle la zone appartient
})

-- Attributs du Model d'un bâtiment posé (Station/Building_<id>, ConstructionService). Lecture seule côté
-- client : aperçu indicatif (chevauchement) et cible de la démolition (BuildRemove envoie seulement l'id).
local BuildingAttributes = table.freeze({
	BuildingId = "BuildingId", -- number
	Kind = "Kind", -- string : BuildingKind
	X = "X", -- number : position locale (studs)
	Z = "Z", -- number
	Rot = "Rot", -- number : 0..23 (pas de 15°)
	OwnerUserId = "OwnerUserId", -- number
	Gifted = "Gifted", -- boolean : objet offert (démolition remboursée 0 €)
	Paid = "Paid", -- number : centimes payés (remboursement affiché)
})

export type DataState = "Loading" | "Loaded"
export type ValleyState = "Free" | "Reserved" | "Occupied"

-- Intention à laquelle répond un ActionResult (une valeur par Remote ToServer).
export type ActionKind = "BuildPlace" | "BuildRemove" | "SlopeCommit" | "SlopeRemove" | "LiftPlace" | "LiftRemove"

-- Charge unique du Remote "ActionResult" (ToClient, RemoteEvent). Une réponse par intention admise.
export type ActionResult = {
	action: ActionKind,
	ok: boolean,
	error: Station.ActionError?, -- présent si ok == false
	cost: number?, -- CENTIMES débités (actions payantes) ou prix refusé (error = "Funds"), entier
	refund: number?, -- CENTIMES remboursés (démolition), entier >= 0
	id: number?, -- identifiant de l'objet posé ou retiré
	kind: string?, -- BuildingKind concerné (BuildPlace / BuildRemove)
}

return table.freeze({
	PlayerAttributes = PlayerAttributes,
	ValleyAttributes = ValleyAttributes,
	ZoneAttributes = ZoneAttributes,
	BuildingAttributes = BuildingAttributes,
})
