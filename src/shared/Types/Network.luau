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

-- Noms des Remotes déclarées (évite les fautes de frappe : Net.FireServer(Network.Names.TutorialAdvance, ...)).
export type RemoteName = "TutorialAdvance" | "ActionResult"

-- Limite par défaut appliquée si une Remote ToServer/Both n'en déclare pas (ne devrait pas arriver).
local DEFAULT_RATE_LIMIT: RateLimit = table.freeze({ capacity = 10, refillPerSecond = 5 })

-- Catalogue du prototype D3, premier jalon. Les Remotes BuildPlace, BuildRemove, SlopeCommit, SlopeRemove,
-- LiftPlace, LiftRemove (§4) seront ajoutées avec leurs services, pas avant.
local REMOTES: Catalog = {
	-- Client -> serveur : un seul argument `step`, entier 1..Limits.MaxTutorialStep, qui doit valoir
	-- tutorial.step + 1 (vérifié par PlayerDataService). Aucun effet sur l'argent.
	TutorialAdvance = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = { capacity = 2, refillPerSecond = 1 },
		description = "Client -> serveur : passer à l'étape suivante du tutoriel (step = étape actuelle + 1)",
	},
	-- Serveur -> client : résultat d'une intention (au plus un par intention). Charge : ClientContract.ActionResult.
	ActionResult = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résultat d'une intention (ClientContract.ActionResult)",
	},
}

local NAMES = table.freeze({
	TutorialAdvance = "TutorialAdvance" :: RemoteName,
	ActionResult = "ActionResult" :: RemoteName,
})

for name in NAMES do
	assert(REMOTES[name] ~= nil, `[Network] Nom {name} absent du catalogue`)
end

return table.freeze({
	Remotes = table.freeze(REMOTES),
	Names = NAMES,
	DefaultRateLimit = DEFAULT_RATE_LIMIT,
})
