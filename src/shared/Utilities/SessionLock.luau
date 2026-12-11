--!strict
-- SessionLock : décisions PURES du verrou de session de la sauvegarde (prendre, écrire, libérer, effacer un verrou périmé) et règles des nouveaux essais au départ. Propriétaire : lead-luau-developer.
--
-- Relecture QA du 2026-12-11 (docs/reports/qa-sauvegarde-fable-2026-12-11.md) :
-- - SAV-05 : ces décisions étaient écrites dans les transformations UpdateAsync de PlayerDataService, qu'aucune spec ne
--   peut appeler. Elles sont sorties ici SANS CHANGER LE COMPORTEMENT (mêmes conditions, mêmes champs écrits).
--   PlayerDataService les appelle DANS ses transformations ; tests/unit/SessionLock.spec les vérifie.
-- - SAV-02 : panne DataStore. Au départ, nouveaux essais pendant DepartureWindowSeconds (8 min) ; « sauvegarde en
--   attente » après PendingAfterFailures écritures ratées de suite ; à la demande d'un autre serveur, l'instantané gardé
--   est écrit ET le verrou libéré dans la même écriture (ClearStale).
--   ATTENTION (R-02, relecture du 2026-12-11) : les 10 min du verrou comptent depuis `lockedAt`, c'est-à-dire la dernière
--   écriture RÉUSSIE, souvent bien avant le départ pendant une panne. Le verrou peut donc expirer PENDANT les 8 min
--   d'essais. Garde-fou : un serveur qui trouve un verrou étranger EXPIRÉ (ExpiredForeign) demande d'abord la libération
--   ("Request") et attend "Released" au plus ExpiredAskSeconds avant d'écrire.
-- - R-03 : après l'abandon, l'instantané gardé est réécrit en arrière-plan toutes les FinalRetrySeconds tant qu'il est
--   gardé (FinalKeepSeconds) et que le verrou est toujours celui de SA session (ReleaseWithFinal).
--
-- Aucun service, aucune horloge : `now` (os.time) et `jobId` (game.JobId) sont passés par l'appelant.
-- Les transformations UpdateAsync peuvent être rejouées : chaque fonction ci-dessous ne dépend que de ses arguments.

local SessionLock = {}

export type Lock = {
	jobId: string,
	sessionId: string, -- GUID propre à un chargement (distingue deux sessions sur le même serveur)
	lockedAt: number, -- os.time() de pose ou de dernier rafraîchissement
}

-- "Proceed" : le profil peut être pris (3e retour : `data` brute de l'enregistrement, nil pour un joueur neuf).
-- "Locked" : verrou d'un AUTRE serveur encore valide (2e retour : son JobId).
-- "Invalid" : enregistrement illisible (2e retour : "InvalidRecord" | "MissingData").
export type AcquireCheck = "Proceed" | "Locked" | "Invalid"

-- J1-02 : 10 min = 5 rafraîchissements manqués (autosauvegarde toutes les 120 s). Sans risque de duplication : chaque
-- écriture vérifie le sessionId.
SessionLock.ExpirySeconds = 10 * 60
-- SAV-02 : nouveaux essais de la sauvegarde de départ pendant 8 min au plus. Chaque écriture vérifie le sessionId : une
-- écriture tardive n'écrase jamais une session plus récente. Ces 8 min ne sont PAS garanties sous les 10 min du verrou
-- (R-02) : `lockedAt` date de la dernière écriture réussie, pas du départ.
SessionLock.DepartureWindowSeconds = 8 * 60
-- R-02 : verrou étranger expiré trouvé au chargement : demande "Request" au détenteur, puis attente de "Released" au plus
-- ce délai (s) avant de prendre le verrou.
SessionLock.ExpiredAskSeconds = 10
-- R-03 : instantané de départ gardé après l'abandon (s) et pause entre deux réécritures en arrière-plan (s). Sans risque
-- de doublon : chaque réécriture exige le verrou de la MÊME session (Owns).
SessionLock.FinalKeepSeconds = 30 * 60
SessionLock.FinalRetrySeconds = 60
-- Attente entre deux essais de départ : 10 s, puis le double, au plus 60 s.
SessionLock.DepartureFirstDelay = 10
SessionLock.DepartureMaxDelay = 60
-- SAV-02 point 3 : « sauvegarde en attente » après 2 écritures ratées de suite (hors départ).
SessionLock.PendingAfterFailures = 2

local function isTable(value: unknown): boolean
	return typeof(value) == "table"
end

function SessionLock.New(jobId: string, sessionId: string, now: number): Lock
	return { jobId = jobId, sessionId = sessionId, lockedAt = now }
end

-- Prise du verrou (transformation du chargement). Comportement identique à l'ancien code de tryAcquire :
-- - valeur non table -> Invalid "InvalidRecord" ; table sans `data` -> Invalid "MissingData" ;
-- - verrou d'une autre session ET d'un autre JobId, horodaté, de moins de `expiry` s -> Locked (JobId du détenteur) ;
--   un verrou de CE serveur (même JobId) est forcément périmé (S1-01 : le chargement attend la fin de la libération
--   locale du même joueur). Limite Studio (S1-05) : JobId == "" pour toutes les sessions ;
-- - sinon Proceed, avec la `data` brute (nil pour un joueur neuf).
function SessionLock.CheckAcquire(
	current: unknown,
	sessionId: string,
	jobId: string,
	now: number,
	expiry: number?
): (AcquireCheck, string?, unknown)
	if current ~= nil and not isTable(current) then
		return "Invalid", "InvalidRecord", nil
	end
	local record = current :: { [string]: any }?
	if record ~= nil and record.data == nil then
		return "Invalid", "MissingData", nil
	end
	local session = if record then record.session else nil
	if
		typeof(session) == "table"
		and session.sessionId ~= sessionId
		and session.jobId ~= jobId
		and typeof(session.lockedAt) == "number"
		and now - session.lockedAt < (expiry or SessionLock.ExpirySeconds)
	then
		return "Locked", tostring(session.jobId), nil
	end
	return "Proceed", nil, if record then record.data else nil
end

-- R-02 : verrou d'un AUTRE serveur (autre session, autre JobId non vide) que CheckAcquire laisse prendre parce qu'il a
-- expiré (ou n'a pas d'horodatage lisible). Renvoie le JobId du détenteur, à qui demander la libération, sinon nil.
-- Jamais pour notre propre JobId (S1-01) ni sans JobId (Studio : MessagingService désactivé).
function SessionLock.ExpiredForeign(
	current: unknown,
	sessionId: string,
	jobId: string,
	now: number,
	expiry: number?
): string?
	if not isTable(current) then
		return nil
	end
	local session = (current :: { [string]: any }).session
	if typeof(session) ~= "table" then
		return nil
	end
	local holder = session.jobId
	if typeof(holder) ~= "string" or #holder == 0 or holder == jobId or session.sessionId == sessionId then
		return nil
	end
	local lockedAt = session.lockedAt
	if
		typeof(lockedAt) == "number"
		and lockedAt == lockedAt
		and now - lockedAt < (expiry or SessionLock.ExpirySeconds)
	then
		return nil -- encore valide : CheckAcquire répond "Locked", ce n'est pas ce cas
	end
	return holder
end

-- Écriture : le verrou de l'enregistrement est-il toujours celui de cette session ? (sinon : verrou perdu, rien écrit)
function SessionLock.Owns(current: unknown, sessionId: string): boolean
	if not isTable(current) then
		return false
	end
	local session = (current :: { [string]: any }).session
	return typeof(session) == "table" and session.sessionId == sessionId
end

-- Nouvel enregistrement d'une écriture : données + verrou rafraîchi, ou verrou retiré (`release`).
function SessionLock.WriteRecord<T>(
	data: T,
	sessionId: string,
	jobId: string,
	now: number,
	release: boolean
): { data: T, session: Lock? }
	return {
		data = data,
		session = if release then nil else SessionLock.New(jobId, sessionId, now),
	}
end

-- Libération SANS toucher aux données (départ pendant le chargement, arrêt du serveur) : enregistrement à écrire (verrou
-- retiré, MUTE la table reçue, comme l'ancien code), ou nil si le verrou n'est plus celui de cette session.
function SessionLock.ReleaseOnly(current: unknown, sessionId: string): { [string]: any }?
	if not SessionLock.Owns(current, sessionId) then
		return nil
	end
	local record = current :: { [string]: any }
	record.session = nil
	return record
end

-- Instantané gardé après l'abandon de la sauvegarde de départ (SAV-02 point 2).
export type Final = { sessionId: string, data: unknown }

-- Effacement d'un verrou PÉRIMÉ de ce serveur, à la demande d'un autre serveur (SessionRelease "ClearStale"). Seul un
-- verrou posé par CE JobId est effacé (SessionRelease.CanClear). SAV-02 point 2 : si l'instantané gardé appartient à la
-- MÊME session que le verrou, il est écrit dans la même écriture (avant : verrou effacé seul, progression perdue).
-- Renvoie (enregistrement à écrire ou nil, instantané écrit ?). MUTE la table reçue.
function SessionLock.ClearStale(current: unknown, jobId: string, final: Final?): ({ [string]: any }?, boolean)
	if not isTable(current) or typeof(jobId) ~= "string" or #jobId < 1 then
		return nil, false
	end
	local record = current :: { [string]: any }
	local session = record.session
	if typeof(session) ~= "table" or session.jobId ~= jobId then
		return nil, false
	end
	local wrote = false
	if final ~= nil and session.sessionId == final.sessionId and final.data ~= nil then
		record.data = final.data
		wrote = true
	end
	record.session = nil
	return record, wrote
end

-- R-03 : réécriture en arrière-plan de l'instantané gardé après l'abandon de la sauvegarde de départ. Enregistrement à
-- écrire (données de l'instantané, verrou retiré) seulement si le verrou est TOUJOURS celui de sa session ; sinon nil
-- (un autre serveur a repris le joueur : rien n'est écrit). Même transformation que la libération de départ.
function SessionLock.ReleaseWithFinal(current: unknown, final: Final?): { [string]: any }?
	if final == nil or final.data == nil or not SessionLock.Owns(current, final.sessionId) then
		return nil
	end
	return { data = final.data } -- verrou retiré (comme WriteRecord(..., release = true))
end

-- SAV-02 : le même joueur revient sur CE serveur après l'abandon de sa sauvegarde de départ. Le verrou trouvé est celui
-- de sa session précédente (même JobId : pris comme périmé, S1-01) : l'instantané gardé de CETTE session est plus récent
-- que le disque, il remplace la `data` lue (sinon la progression faite pendant la panne serait perdue). Renvoie la
-- `data` à migrer.
function SessionLock.PreferFinal(current: unknown, raw: unknown, final: Final?): unknown
	if final ~= nil and final.data ~= nil and SessionLock.Owns(current, final.sessionId) then
		return final.data
	end
	return raw
end

-- SAV-02 point 1 : attente avant le prochain essai de la sauvegarde de départ, ou nil pour abandonner. `attempt` : essais
-- déjà faits (1 = le premier vient d'échouer) ; `elapsed` : secondes depuis le départ. Aucun essai ne commence après
-- `window` s.
function SessionLock.DepartureDelay(attempt: number, elapsed: number, window: number?): number?
	if typeof(attempt) ~= "number" or attempt ~= attempt or typeof(elapsed) ~= "number" or elapsed ~= elapsed then
		return nil
	end
	local delay = math.min(
		SessionLock.DepartureMaxDelay,
		SessionLock.DepartureFirstDelay * 2 ^ math.max(0, math.floor(attempt) - 1)
	)
	if elapsed + delay > (window or SessionLock.DepartureWindowSeconds) then
		return nil
	end
	return delay
end

-- SAV-02 point 3 : la sauvegarde est-elle « en attente » après `failures` écritures ratées de suite ?
function SessionLock.IsPending(failures: number): boolean
	return typeof(failures) == "number" and failures >= SessionLock.PendingAfterFailures
end

return table.freeze(SessionLock)
