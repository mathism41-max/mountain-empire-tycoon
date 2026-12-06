--!strict
-- Network : catalogue unique des Remotes (nom, type, sens, limite de débit, charge utile). Propriétaire : lead-luau-developer.
-- Toute Remote du jeu DOIT être déclarée ici ; Net.luau refuse tout nom absent du catalogue.
-- Toute nouvelle entrée passe par la relecture sécurité (checklist du QA). docs/TechnicalArchitecture.md §4.

export type RemoteKind = "RemoteEvent" | "UnreliableRemoteEvent" | "RemoteFunction"

-- Seau à jetons : `capacity` appels en rafale, rechargé de `refillPerSecond` jetons par seconde.
export type RateLimit = {
	capacity: number,
	refillPerSecond: number,
}

export type RemoteSpec = {
	kind: RemoteKind,
	-- Sens autorisé : "ToServer" (intention client), "ToClient" (réplication serveur) ou "Both".
	direction: "ToServer" | "ToClient" | "Both",
	rateLimit: RateLimit?, -- obligatoire si direction ~= "ToClient"
	description: string,
}

export type Catalog = { [string]: RemoteSpec }

-- Noms des Remotes déclarées (évite les fautes de frappe : Net.FireClient(Network.Names.ActionResult, ...)).
export type RemoteName = "ActionResult" | "BuildPlace" | "BuildRemove"

-- Limite par défaut appliquée si une Remote ToServer/Both n'en déclare pas (ne devrait pas arriver).
local DEFAULT_RATE_LIMIT: RateLimit = table.freeze({ capacity = 10, refillPerSecond = 5 })

-- Catalogue du prototype D3, jalon 3 : ActionResult (ToClient), BuildPlace et BuildRemove (ToServer).
-- - TutorialAdvance (jalon 1) est SUPPRIMÉE : les objectifs sont validés uniquement par le serveur
--   (ObjectiveService.Complete) ; aucune Remote ne permet au client de réclamer une prime ni de créditer
--   (GDD §8 critère 16).
-- - BuildPlace / BuildRemove : INTENTIONS seulement (genre, position locale 2D, cran de rotation ; identifiant).
--   Aucun prix, aucune hauteur, aucun résultat n'est accepté du client : ConstructionService recalcule tout.
-- - SlopeCommit, SlopeRemove, LiftPlace, LiftRemove (§4) arriveront avec leurs services, pas avant.
local REMOTES: Catalog = {
	-- Serveur -> client : résultat d'une intention (au plus un par intention). Charge : ClientContract.ActionResult.
	-- Un FireServer client sur cette Remote est ignoré et compté (Net, rejet "direction").
	ActionResult = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résultat d'une intention (ClientContract.ActionResult)",
	},
	-- Client -> serveur : (kind: BuildingKind, x: number, z: number, rot: entier 0..23).
	-- x, z : repère LOCAL de la vallée du joueur, finis, |v| <= Limits.CoordinateLimit. Réponse : ActionResult.
	BuildPlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 5, refillPerSecond = 2 }),
		description = "Client -> serveur : poser un bâtiment (genre, x, z locaux, cran de rotation)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) d'un bâtiment de SA station. Réponse : ActionResult.
	BuildRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 5, refillPerSecond = 2 }),
		description = "Client -> serveur : démolir un de ses bâtiments (identifiant)",
	},
}

local NAMES = table.freeze({
	ActionResult = "ActionResult" :: RemoteName,
	BuildPlace = "BuildPlace" :: RemoteName,
	BuildRemove = "BuildRemove" :: RemoteName,
})

for name in NAMES do
	assert(REMOTES[name] ~= nil, `[Network] Nom {name} absent du catalogue`)
end

return table.freeze({
	Remotes = table.freeze(REMOTES),
	Names = NAMES,
	DefaultRateLimit = DEFAULT_RATE_LIMIT,
})
