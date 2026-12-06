--!strict
-- Network : catalogue unique des Remotes (nom, type, limite de débit). Propriétaire : multiplayer-engineer
-- (créé par lead-luau-developer en phase 1, à relire par multiplayer-engineer et security-engineer).
-- Toute Remote du jeu DOIT être déclarée ici ; Net.luau refuse tout nom absent du catalogue.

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
	rateLimit: RateLimit?, -- obligatoire si direction ~= "ToClient" (vérifié par Net au démarrage)
	description: string,
}

export type Catalog = { [string]: RemoteSpec }

-- Limite par défaut appliquée si une Remote ToServer/Both n'en déclare pas (ne devrait pas arriver).
local DEFAULT_RATE_LIMIT: RateLimit = table.freeze({ capacity = 10, refillPerSecond = 5 })

-- Catalogue phase 1. Les achats ne passent PAS par un Remote : ils passent par ProximityPrompt.Triggered côté
-- serveur (aucun argument client à valider). Les domaines suivants (Build, Plot...) ajouteront leurs entrées ici.
local REMOTES: Catalog = {
	-- Retour d'achat (succès ou fonds insuffisants) pour le HUD. Charge : ClientContract.EconomyFeedback.
	EconomyFeedback = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résultat d'une tentative d'achat (ClientContract.EconomyFeedback)",
	},
}

return table.freeze({
	Remotes = table.freeze(REMOTES),
	DefaultRateLimit = DEFAULT_RATE_LIMIT,
})
