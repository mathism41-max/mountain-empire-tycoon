--!strict
-- SoloRules : règles PURES de « Jouer seul » et du retour sur un serveur public (lot V1-5, D1, CONTENU_V1 §3.8, DEC-066) : contrôles de la demande, raisons lisibles, réponse envoyée au client. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/V1Solo.spec. Appliqué par Services/SoloService (serveur, autorité).
--
-- Règles :
-- - Rien ne vient du client (les Remotes SoloPlay et PublicJoin n'ont aucun argument) : le serveur décide de tout.
-- - Ordre des refus (le premier gagne) : "Studio" (la téléportation n'existe pas dans Studio), "Unpublished" (place jamais
--   publiée : PlaceId 0), "NotLoaded" (profil absent : rien à sauvegarder), "AlreadySolo" / "AlreadyPublic" (déjà sur ce
--   genre de serveur), "Busy" (une demande de ce joueur est en cours), "Cooldown" (moins d'une minute depuis la dernière
--   demande acceptée, en plus du seau de Net : 1 par minute).
-- - Échecs après acceptation (annoncés plus tard, mêmes clés de raison) : "ReserveFailed" (ReserveServer refusé),
--   "SaveFailed" (sauvegarde de départ impossible : on ne part pas sans elle), "TeleportFailed" (TeleportAsync en
--   erreur, TeleportInitFailed ou aucune arrivée dans TimeoutSeconds).

local SoloRules = {}

export type Kind = "Solo" | "Public"
export type Reason =
	"Studio"
	| "Unpublished"
	| "NotLoaded"
	| "AlreadySolo"
	| "AlreadyPublic"
	| "Busy"
	| "Cooldown"
	| "ReserveFailed"
	| "SaveFailed"
	| "TeleportFailed"

export type Context = {
	isStudio: boolean,
	placeId: number, -- game.PlaceId (0 : place non publiée)
	privateServerId: string, -- game.PrivateServerId ("" : serveur public)
	loaded: boolean, -- profil du joueur chargé
	busy: boolean, -- une demande de ce joueur est déjà en cours
	secondsSinceLast: number?, -- depuis la dernière demande ACCEPTÉE de ce joueur (nil : jamais)
}

SoloRules.CooldownSeconds = 60
SoloRules.TimeoutSeconds = 45 -- sans arrivée ni TeleportInitFailed : la demande est considérée échouée

-- Genre de serveur courant : "Solo" (serveur réservé ou privé) ou "Public".
function SoloRules.ServerKind(privateServerId: string): Kind
	return if privateServerId ~= "" then "Solo" else "Public"
end

-- (accepté, raison du refus). `kind` : "Solo" (Jouer seul) ou "Public" (rejoindre un serveur public).
function SoloRules.Check(kind: Kind, ctx: Context): (boolean, Reason?)
	if ctx.isStudio then
		return false, "Studio"
	elseif ctx.placeId <= 0 then
		return false, "Unpublished"
	elseif not ctx.loaded then
		return false, "NotLoaded"
	end
	local current = SoloRules.ServerKind(ctx.privateServerId)
	if kind == "Solo" and current == "Solo" then
		return false, "AlreadySolo"
	elseif kind == "Public" and current == "Public" then
		return false, "AlreadyPublic"
	elseif ctx.busy then
		return false, "Busy"
	elseif ctx.secondsSinceLast ~= nil and ctx.secondsSinceLast < SoloRules.CooldownSeconds then
		return false, "Cooldown"
	end
	return true, nil
end

-- Code d'erreur du contrat client (Types/Station.ActionError) pour une raison ; la raison elle-même voyage dans
-- ActionResult.reason (texte lisible côté ui-ux).
function SoloRules.ErrorOf(reason: Reason): string
	if reason == "Studio" or reason == "Unpublished" or reason == "ReserveFailed" or reason == "TeleportFailed" then
		return "Unavailable"
	elseif reason == "NotLoaded" then
		return "NotLoaded"
	elseif reason == "AlreadySolo" or reason == "AlreadyPublic" then
		return "Invalid"
	end
	return "Busy" -- "Busy", "Cooldown", "SaveFailed"
end

-- Toutes les raisons (ordre stable : tests, textes de ui-ux).
SoloRules.Reasons = table.freeze({
	"Studio",
	"Unpublished",
	"NotLoaded",
	"AlreadySolo",
	"AlreadyPublic",
	"Busy",
	"Cooldown",
	"ReserveFailed",
	"SaveFailed",
	"TeleportFailed",
} :: { Reason })

-- Raison envoyée à l'acceptation (ActionResult { ok = true, reason = "Starting" } : « Départ vers ta montagne… »).
SoloRules.StartingReason = "Starting"

return table.freeze(SoloRules)
