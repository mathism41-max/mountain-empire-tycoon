--!strict
-- SessionRelease : messages de libération du verrou de session entre serveurs (MessagingService) : format, validation, décision. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service) : PlayerDataService publie et écoute ; ce module décide. Testé : tests/unit/AlphaSocle.spec.
--
-- Deux messages sur un sujet propre au store (`TopicFor`, ex. "MET_Release_MET_PlayerData_DEV") :
--   "Released" : publié par un serveur QUI VIENT de libérer le verrou d'un joueur (départ, téléportation). Un serveur
--                qui attend ce joueur réessaie aussitôt au lieu d'attendre la tentative suivante (5 s).
--   "Request"  : publié par un serveur qui trouve le profil verrouillé par un autre JobId. Seul le serveur détenteur
--                (`holder` = son JobId) agit, et SEULEMENT si le verrou est PÉRIMÉ chez lui : aucune session vivante,
--                aucun chargement, aucune libération en cours pour ce joueur (libération ratée, DataStore dégradé). Il
--                efface alors le verrou par UpdateAsync (même JobId exigé) puis publie "Released".
--                Une session VIVANTE n'est jamais libérée à distance (pas de vol de profil : le serveur demandeur
--                attend l'expiration habituelle, 10 min, ou que Roblox déconnecte l'ancienne session).
-- Repli : MessagingService indisponible, message perdu ou serveur détenteur planté -> expiration du verrou (inchangée).
-- Sécurité : les messages ne viennent que des serveurs du jeu (aucun client ne publie) ; ils sont quand même validés
-- (types, longueurs, UserId entier) et ne donnent AUCUN accès aux données : ils ne font que réveiller une tentative
-- ou faire effacer un verrou que l'émetteur ne détient pas ; chaque écriture garde ses propres vérifications.
-- JobId vide (Studio, serveur local) : tout est désactivé (S1-05 : le verrou entre serveurs ne se vérifie que sur une
-- place publiée avec deux serveurs).

local SessionRelease = {}

export type Kind = "Request" | "Released"

-- Forme publiée (≤ 1 Ko imposé par MessagingService ; ici ≈ 120 octets).
export type Message = {
	v: number, -- version du format (1)
	k: Kind,
	u: number, -- UserId concerné
	h: string, -- JobId du serveur qui détient (Request) ou détenait (Released) le verrou
	f: string, -- JobId de l'émetteur
}

-- Contexte local du serveur qui reçoit, pour CE joueur.
export type Context = {
	jobId: string, -- game.JobId du serveur qui reçoit
	hasSession: boolean, -- session vivante (profil chargé, non libéré)
	loading: boolean, -- chargement en cours
	releasing: boolean, -- libération (sauvegarde de départ) en cours
	waiting: boolean, -- un chargement de ce serveur attend la libération de ce joueur
}

-- Ignore : rien à faire. ClearStale : effacer le verrou périmé (UpdateAsync conditionnel) puis publier Released.
-- Wake : réveiller l'attente locale. AwaitRelease : libération déjà en cours ici (Released sera publié à la fin).
export type Decision = "Ignore" | "ClearStale" | "Wake" | "AwaitRelease"

local VERSION = 1
local MAX_JOB_ID_LENGTH = 64
local TOPIC_PREFIX = "MET_Release_"
local MAX_TOPIC_LENGTH = 80 -- limite de MessagingService

SessionRelease.Version = VERSION

local function isUserId(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value >= 1
		and value <= 2 ^ 53
		and math.floor(value) == value
end

local function isJobId(value: unknown): boolean
	return typeof(value) == "string" and #value >= 1 and #value <= MAX_JOB_ID_LENGTH
end

-- Sujet MessagingService du store (le store de test et celui de production ne se parlent jamais).
function SessionRelease.TopicFor(storeName: string): string
	local topic = TOPIC_PREFIX .. storeName
	if #topic > MAX_TOPIC_LENGTH then
		topic = topic:sub(1, MAX_TOPIC_LENGTH)
	end
	return topic
end

-- Désactivé sans JobId (Studio, serveur local) : impossible de distinguer deux serveurs.
function SessionRelease.IsEnabled(jobId: string): boolean
	return isJobId(jobId)
end

-- Message à publier ; nil si les arguments sont invalides (rien n'est publié).
function SessionRelease.Encode(kind: Kind, userId: number, holderJobId: string, fromJobId: string): Message?
	if (kind ~= "Request" and kind ~= "Released") or not isUserId(userId) then
		return nil
	end
	if not isJobId(holderJobId) or not isJobId(fromJobId) then
		return nil
	end
	return { v = VERSION, k = kind, u = userId, h = holderJobId, f = fromJobId }
end

-- Lecture défensive de `message.Data` : nil si la forme est inattendue (version, types, longueurs).
function SessionRelease.Decode(raw: unknown): Message?
	if typeof(raw) ~= "table" then
		return nil
	end
	local r = raw :: { [string]: any }
	if r.v ~= VERSION or (r.k ~= "Request" and r.k ~= "Released") then
		return nil
	end
	if not isUserId(r.u) or not isJobId(r.h) or not isJobId(r.f) then
		return nil
	end
	return { v = VERSION, k = r.k, u = r.u, h = r.h, f = r.f }
end

-- Que faire d'un message reçu ? (pur ; le serveur fournit son contexte pour CE joueur)
function SessionRelease.Decide(message: Message, context: Context): Decision
	if not isJobId(context.jobId) or message.f == context.jobId then
		return "Ignore" -- désactivé, ou notre propre message renvoyé par MessagingService
	end
	if message.k == "Released" then
		return if context.waiting then "Wake" else "Ignore"
	end
	-- Request : seul le détenteur désigné agit.
	if message.h ~= context.jobId then
		return "Ignore"
	end
	if context.releasing then
		return "AwaitRelease"
	end
	if context.hasSession or context.loading then
		return "Ignore" -- session vivante : jamais libérée à distance
	end
	return "ClearStale"
end

-- Condition d'effacement appliquée DANS la transformation UpdateAsync (ClearStale) : on n'efface que le verrou posé par
-- CE serveur (même JobId). Le sessionId n'est pas connu ici (session déjà oubliée localement) : le JobId suffit, car ce
-- serveur n'a plus aucune session ni chargement pour ce joueur. UpdateAsync rend la main (yield) : l'appelant REVÉRIFIE
-- son contexte local dans la transformation (aucune session, aucun chargement, aucune libération) avant d'effacer.
function SessionRelease.CanClear(session: unknown, jobId: string): boolean
	if not isJobId(jobId) or typeof(session) ~= "table" then
		return false
	end
	return (session :: { [string]: any }).jobId == jobId
end

return table.freeze(SessionRelease)
