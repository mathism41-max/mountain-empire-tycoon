--!strict
-- PlayerDataService : chargement/sauvegarde du profil joueur (DataStore + verrou de session via UpdateAsync) et Remote TutorialAdvance. Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §3, §5, §8) :
-- - Seul service qui écrit dans le DataStore. Aucune écriture pour un profil non chargé.
-- - Verrou { jobId, sessionId, lockedAt } posé au chargement (même UpdateAsync), rafraîchi à chaque sauvegarde,
--   libéré au départ. Un verrou d'un autre serveur de moins de LOCK_EXPIRY_SECONDS (10 min, J1-02) bloque le
--   chargement (nouvel essai toutes les 5 s pendant 30 s, puis Kick KICK_LOCKED).
-- - Échec de chargement (réseau, schéma inconnu ou plus récent, verrou persistant) : Kick, aucune écriture.
-- - Sauvegarde : toutes les 120 s, sous 10 s après MarkDirty (regroupé), à PlayerRemoving (libère le verrou),
--   à BindToClose (≤ 25 s, tentatives réduites). Une seule écriture à la fois par joueur.
-- - Store « fermé par défaut » (Config.Deployment) : Studio -> "MET_PlayerData_DEV" ; ProductionPlaceIds ->
--   "MET_PlayerData" ; TestPlaceIds -> "MET_PlayerData_DEV" ; autre place -> AUCUN store (Kick explicite).
--   Studio sans accès aux API : store EN MÉMOIRE (rien n'est persisté), avertissement dans la sortie.
-- - Un nouveau chargement n'a jamais lieu tant que la libération locale de la session précédente du même joueur
--   n'est pas terminée (sinon Kick) : un verrou portant notre JobId est donc forcément périmé (S1-01).
-- - Limite connue (S1-05) : en Studio, game.JobId vaut "" pour toutes les sessions ; le verrou entre serveurs
--   ne peut être validé que sur une place de test publiée avec deux serveurs réels.
-- - Garde-fous : solde plafonné (Limits.MaxEuros), crédit > LARGE_CREDIT_WARN journalisé, profil codé de plus
--   de Limits.MaxEncodedBytes journalisé, objets de station écartés au codage/décodage journalisés, champ
--   corrigé à l'assainissement du chargement journalisé (J1-01, anomalie "sanitized", valeur d'origine en warn).
--
-- API publique :
--   PlayerDataService.ProfileLoaded : Signal<(Player, Profile)>
--   PlayerDataService.EurosChanged  : Signal<(Player, number newBalance, number delta, EurosReason)>
--   PlayerDataService.GetProfile(player): Profile?       -- nil si non chargé ou en cours de départ
--   PlayerDataService.AdjustEuros(player, delta, reason): (boolean, number)  -- appelé UNIQUEMENT par EconomyService
--   PlayerDataService.MarkDirty(player)                   -- sauvegarde regroupée sous DIRTY_SAVE_DELAY s
--   PlayerDataService.SaveAsync(player): boolean          -- yield ; sauvegarde sans libérer le verrou
--   PlayerDataService.GetStoreName(): string             -- diagnostic ("AUCUN …" si données désactivées)
--   PlayerDataService.GetAnomalies(): { [string]: number } -- "balanceCap" | "largeCredit" | "stationDropped" |
--                                                           "encodedSize" | "sanitized"
-- Remote : TutorialAdvance(step) -> attribut TutorialStep + ActionResult + MarkDirty.
-- Toute mutation de profile.Data se fait de façon SYNCHRONE (sans yield entre lecture et écriture) par le
-- service propriétaire du champ, suivie de MarkDirty ; le solde ne change QUE via AdjustEuros.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Deployment = require(Shared.Config.Deployment)
local Guard = require(Shared.Utilities.Guard)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local PlayerData = require(Shared.Types.PlayerData)
local Signal = require(Shared.Utilities.Signal)
local Station = require(Shared.Types.Station)

export type EurosReason = PlayerData.EurosReason

export type Profile = {
	Player: Player,
	UserId: number,
	SessionId: string,
	Data: PlayerData.PlayerData,
}

-- État interne d'une session chargée (non exposé).
type SessionState = {
	profile: Profile,
	saving: boolean,
	saveRequested: boolean,
	releaseRequested: boolean,
	released: boolean,
	lockLost: boolean,
	removing: boolean,
	dirtyScheduled: boolean,
	playMark: number, -- os.clock() à partir duquel le temps de jeu n'est pas encore compté
	saveDone: Signal.Signal<boolean>,
}

-- Transformation passée à UpdateAsync : renvoie nil pour annuler l'écriture.
type Transform = (current: unknown) -> (unknown?, { number }?)
type Store = {
	isMemory: boolean,
	update: (key: string, transform: Transform) -> (),
}

local KEY_PREFIX = "player_"
-- J1-02 : 10 min = 5 rafraîchissements manqués (autosauvegarde toutes les AUTOSAVE_INTERVAL = 120 s). Sans
-- risque de duplication : chaque écriture vérifie le sessionId. Doit rester très supérieur à AUTOSAVE_INTERVAL.
local LOCK_EXPIRY_SECONDS = 10 * 60
local LOCK_RETRY_INTERVAL = 5
local LOCK_MAX_WAIT = 30
local MAX_ATTEMPTS = 4
local BACKOFF_SECONDS = { 1, 2, 4 }
local BUDGET_WAIT_MAX = 10
local AUTOSAVE_INTERVAL = 120
local DIRTY_SAVE_DELAY = 10
local RELEASE_ATTEMPTS = 3
local RELEASE_RETRY_DELAY = 10
local SHUTDOWN_TIMEOUT = 25
-- Pendant l'arrêt (BindToClose, ~30 s accordées par Roblox) : tentatives et attente de budget réduites, et
-- aucune nouvelle tentative après l'échéance d'arrêt (S1-04).
local SHUTDOWN_MAX_ATTEMPTS = 2
local SHUTDOWN_BUDGET_WAIT_MAX = 2

-- Seuil d'alerte sur un crédit unique (accepté mais journalisé). Garde-fou technique, indépendant des valeurs
-- de jeu : à revoir avec Game & Economy quand les revenus D3 seront chiffrés.
local LARGE_CREDIT_WARN = 100_000

local KICK_LOAD_FAILED = "Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant."
local KICK_LOCKED = "Ta station est encore ouverte sur un autre serveur, elle est intacte. "
	.. "Réessaie dans quelques minutes."
local KICK_LOCK_LOST = "Ta station a été ouverte sur un autre serveur. Reconnecte-toi pour continuer."
local KICK_DATA_DISABLED = "Ce serveur n'est pas configuré pour enregistrer les stations : tes données n'ont pas "
	.. "été touchées. Rejoins le jeu depuis sa page officielle."

local ATTR = ClientContract.PlayerAttributes

local PlayerDataService = {}

PlayerDataService.ProfileLoaded = Signal.new() :: Signal.Signal<Player, Profile>
PlayerDataService.EurosChanged = Signal.new() :: Signal.Signal<Player, number, number, EurosReason>

local store: Store? = nil
local storeName = ""
local sessions: { [Player]: SessionState } = {}
local loadTickets: { [Player]: { cancelled: boolean } } = {}
local releasingUserIds: { [number]: boolean } = {}
local shuttingDown = false
local shutdownDeadline = math.huge -- os.clock() au-delà duquel aucune nouvelle tentative n'est lancée
local dataDisabled = false -- place absente de Config.Deployment : aucun store, Kick à chaque arrivée
local anomalies: { [string]: number } = {}
local warnedAnomalies: { [number]: { [string]: boolean } } = {} -- un seul warn par joueur et par type

-- Compte une anomalie ; un seul warn par joueur et par type pour ne pas inonder la console.
local function recordAnomaly(userId: number, kind: string, message: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
	local warned = warnedAnomalies[userId]
	if warned == nil then
		warned = {}
		warnedAnomalies[userId] = warned
	end
	if not warned[kind] then
		warned[kind] = true
		warn(`[PlayerData] Anomalie "{kind}" (joueur {userId}) : {message}`)
	end
end

-- Valeur lisible et courte pour un journal (une donnée corrompue peut être une longue chaîne).
local function describeValue(value: unknown): string
	local text = if typeof(value) == "string" then `"{value}"` else tostring(value)
	if #text > 40 then
		return text:sub(1, 40) .. "..."
	end
	return text
end

-- J1-01 : chaque champ corrigé à l'assainissement du chargement compte une anomalie "sanitized" ; le warn
-- (un seul par joueur) liste toutes les valeurs d'origine, pour une restauration via l'historique des versions.
local function recordCorrections(userId: number, corrections: { PlayerData.Correction })
	if #corrections == 0 then
		return
	end
	local parts = table.create(#corrections)
	for _, correction in corrections do
		table.insert(
			parts,
			`{correction.field} {describeValue(correction.original)} -> {describeValue(correction.corrected)}`
		)
	end
	local message = `{#corrections} champ(s) corrigé(s) au chargement : {table.concat(parts, " ; ")}`
	for _ in corrections do
		recordAnomaly(userId, "sanitized", message)
	end
end

-- ===== Stockage =====

local function dataStoreBackend(dataStore: DataStore): Store
	return {
		isMemory = false,
		update = function(key: string, transform: Transform)
			dataStore:UpdateAsync(key, function(current: unknown)
				return transform(current)
			end)
		end,
	}
end

-- Studio sans accès aux API : données en mémoire du serveur, rien n'est persisté (signalé par un warn).
local function memoryBackend(): Store
	local records: { [string]: unknown } = {}
	return {
		isMemory = true,
		update = function(key: string, transform: Transform)
			local result = transform(PlayerData.DeepCopy(records[key]))
			if result ~= nil then
				records[key] = PlayerData.DeepCopy(result)
			end
		end,
	}
end

local function isStudioAccessError(message: string): boolean
	return message:find("StudioAccessToApisNotAllowed", 1, true) ~= nil
		or message:find("Studio access", 1, true) ~= nil
		or message:find("publish", 1, true) ~= nil
		or message:find("403", 1, true) ~= nil
end

local function switchToMemory(reason: string)
	store = memoryBackend()
	warn(
		`[PlayerData] Studio sans accès DataStore ({reason}) : données en MÉMOIRE, rien ne sera sauvegardé. `
			.. "Activer « Enable Studio Access to API Services » sur une place de test publiée pour tester "
			.. "la persistance (store _DEV)."
	)
end

local function waitForBudget()
	local current = store
	if current == nil or current.isMemory then
		return
	end
	local waited = 0
	while
		DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= 0
		and waited < (if shuttingDown then SHUTDOWN_BUDGET_WAIT_MAX else BUDGET_WAIT_MAX)
		and os.clock() < shutdownDeadline
	do
		task.wait(1)
		waited += 1
	end
end

-- UpdateAsync sous pcall, MAX_ATTEMPTS tentatives avec backoff exponentiel (1, 2, 4 s).
-- Pendant l'arrêt : SHUTDOWN_MAX_ATTEMPTS tentatives au plus, et aucune après shutdownDeadline (relu à chaque
-- tentative : une sauvegarde déjà en cours au début de l'arrêt bascule aussi en mode réduit).
local function updateWithRetry(label: string, key: string, transform: Transform): (boolean, string?)
	local lastError = "store indisponible"
	local attempt = 0
	while true do
		attempt += 1
		local maxAttempts = if shuttingDown then SHUTDOWN_MAX_ATTEMPTS else MAX_ATTEMPTS
		if attempt > maxAttempts then
			break
		end
		if attempt > 1 and os.clock() >= shutdownDeadline then
			lastError ..= " (arrêt du serveur : plus de tentative)"
			break
		end
		local current = store
		if current == nil then
			return false, lastError
		end
		waitForBudget()
		local ok, err = pcall(current.update, key, transform)
		if ok then
			return true, nil
		end
		lastError = tostring(err)
		if RunService:IsStudio() and not current.isMemory and isStudioAccessError(lastError) then
			switchToMemory(lastError)
		else
			warn(`[PlayerData] {label} : tentative {attempt}/{maxAttempts} échouée : {lastError}`)
			if attempt < maxAttempts then
				task.wait(BACKOFF_SECONDS[attempt] or 4)
			end
		end
	end
	return false, lastError
end

local function keyFor(userId: number): string
	return KEY_PREFIX .. tostring(userId)
end

local function newSessionLock(sessionId: string, now: number): PlayerData.SessionLock
	return { jobId = game.JobId, sessionId = sessionId, lockedAt = now }
end

-- ===== Chargement =====

type AcquireOutcome = "Acquired" | "Locked" | "Invalid" | "Error"

-- Une tentative : lit, migre, pose le verrou dans la même écriture atomique.
-- Renvoie aussi le nombre d'objets de station écartés et les champs corrigés à l'assainissement.
local function tryAcquire(
	userId: number,
	sessionId: string
): (AcquireOutcome, PlayerData.PlayerData?, string?, number, { PlayerData.Correction })
	local outcome: AcquireOutcome = "Error"
	local loaded: PlayerData.PlayerData? = nil
	local detail: string? = nil
	local dropped = 0
	local corrections: { PlayerData.Correction } = {}

	local ok, err = updateWithRetry(`chargement {keyFor(userId)}`, keyFor(userId), function(current: unknown)
		-- Remise à zéro : la transformation peut être appelée plusieurs fois par UpdateAsync.
		outcome, loaded, detail, dropped, corrections = "Error", nil, nil, 0, {}
		local now = os.time()
		if current ~= nil and typeof(current) ~= "table" then
			outcome, detail = "Invalid", "InvalidRecord"
			return nil
		end
		local record = current :: { [string]: any }?
		if record ~= nil and record.data == nil then
			outcome, detail = "Invalid", "MissingData"
			return nil
		end
		local session = if record then record.session else nil
		-- Verrou d'un autre serveur encore valide. Un verrou de CE serveur (même JobId) est forcément périmé :
		-- loadProfile n'appelle tryAcquire que si la libération locale du même joueur est TERMINÉE (S1-01).
		-- Limite Studio (S1-05) : JobId == "" pour toutes les sessions, ce test ne distingue pas deux Studio.
		if
			typeof(session) == "table"
			and session.sessionId ~= sessionId
			and session.jobId ~= game.JobId
			and typeof(session.lockedAt) == "number"
			and now - session.lockedAt < LOCK_EXPIRY_SECONDS
		then
			outcome = "Locked"
			return nil
		end
		local data, migrationError, droppedEntries, fixed = PlayerData.Migrate(if record then record.data else nil, now)
		if data == nil then
			outcome, detail = "Invalid", migrationError
			return nil
		end
		local encoded = PlayerData.Encode(data)
		outcome, loaded, dropped, corrections = "Acquired", data, droppedEntries, fixed
		local newRecord: PlayerData.StoredRecord = { data = encoded, session = newSessionLock(sessionId, now) }
		return newRecord, { userId }
	end)

	if not ok then
		return "Error", nil, err, 0, {}
	end
	return outcome, loaded, detail, dropped, corrections
end

-- Libère le verrou sans toucher aux données (départ pendant le chargement, arrêt du serveur).
local function releaseLockOnly(userId: number, sessionId: string)
	local ok, err = updateWithRetry(`libération verrou {keyFor(userId)}`, keyFor(userId), function(current: unknown)
		if typeof(current) ~= "table" then
			return nil
		end
		local record = current :: { [string]: any }
		local session = record.session
		if typeof(session) ~= "table" or session.sessionId ~= sessionId then
			return nil
		end
		record.session = nil
		return record, { userId }
	end)
	if not ok then
		warn(
			`[PlayerData] Libération du verrou impossible pour {userId} : {err} (verrou laissé, expire en {LOCK_EXPIRY_SECONDS // 60} min)`
		)
	end
end

local function loadProfile(player: Player)
	local userId = player.UserId
	if dataDisabled then
		-- S1-02 : place absente de Config.Deployment, aucun store : ni lecture ni écriture.
		player:Kick(KICK_DATA_DISABLED)
		return
	end
	local ticket = { cancelled = false }
	loadTickets[player] = ticket
	player:SetAttribute(ATTR.DataState, "Loading")

	-- Même joueur qui revient sur ce serveur : attendre la fin de la libération de sa session précédente.
	local waitStart = os.clock()
	while releasingUserIds[userId] and not shuttingDown and os.clock() - waitStart < LOCK_MAX_WAIT do
		task.wait(0.5)
	end
	-- S1-01 : libération locale toujours en cours (DataStore dégradé) -> ne JAMAIS charger.
	if releasingUserIds[userId] then
		loadTickets[player] = nil
		warn(`[PlayerData] Libération précédente de {userId} encore en cours : chargement refusé`)
		player:Kick(KICK_LOAD_FAILED)
		return
	end

	local sessionId = HttpService:GenerateGUID(false)
	local deadline = os.clock() + LOCK_MAX_WAIT
	while true do
		if ticket.cancelled then
			loadTickets[player] = nil
			return
		end
		if shuttingDown then
			-- Arrêt du serveur avant la prise du verrou : rien n'a été posé, on n'essaie plus (S1-04).
			loadTickets[player] = nil
			player:Kick(KICK_LOAD_FAILED)
			return
		end
		local outcome, data, detail, dropped, corrections = tryAcquire(userId, sessionId)
		if outcome == "Acquired" and data then
			loadTickets[player] = nil
			if ticket.cancelled or shuttingDown then
				-- Parti pendant le chargement : rien n'est sauvegardé, seul le verrou est rendu.
				releasingUserIds[userId] = true
				releaseLockOnly(userId, sessionId)
				releasingUserIds[userId] = nil
				if not ticket.cancelled then
					player:Kick(KICK_LOAD_FAILED)
				end
				return
			end
			if dropped > 0 then
				recordAnomaly(
					userId,
					"stationDropped",
					`{dropped} objet(s) de station invalide(s) écarté(s) au chargement`
				)
			end
			recordCorrections(userId, corrections)
			data.stats.sessionCount += 1
			local profile: Profile = { Player = player, UserId = userId, SessionId = sessionId, Data = data }
			sessions[player] = {
				profile = profile,
				saving = false,
				saveRequested = false,
				releaseRequested = false,
				released = false,
				lockLost = false,
				removing = false,
				dirtyScheduled = false,
				playMark = os.clock(),
				saveDone = Signal.new() :: Signal.Signal<boolean>,
			}
			player:SetAttribute(ATTR.Euros, data.euros)
			player:SetAttribute(ATTR.TutorialStep, data.tutorial.step)
			player:SetAttribute(ATTR.DataState, "Loaded")
			PlayerDataService.ProfileLoaded:Fire(player, profile)
			return
		elseif outcome == "Locked" and os.clock() < deadline then
			task.wait(LOCK_RETRY_INTERVAL)
		else
			loadTickets[player] = nil
			warn(`[PlayerData] Chargement refusé pour {userId} : {outcome} {detail or ""}`)
			player:Kick(if outcome == "Locked" then KICK_LOCKED else KICK_LOAD_FAILED)
			return
		end
	end
end

-- ===== Sauvegarde =====

-- Taille JSON de l'enregistrement (diagnostic ; une erreur d'encodage est elle-même une anomalie).
local function checkEncodedSize(userId: number, record: PlayerData.StoredRecord)
	local ok, json = pcall(HttpService.JSONEncode, HttpService, record)
	if not ok then
		recordAnomaly(userId, "encodedSize", `encodage JSON impossible : {json}`)
	elseif #json > Limits.MaxEncodedBytes then
		recordAnomaly(userId, "encodedSize", `profil de {#json} octets (seuil {Limits.MaxEncodedBytes})`)
	end
end

-- Écrit un instantané ; vérifie que le verrou est toujours le nôtre, le rafraîchit ou le libère.
local function writeSnapshot(state: SessionState, release: boolean): boolean
	local profile = state.profile
	local data = profile.Data
	local now = os.time()
	local playedSeconds = math.max(0, math.floor(os.clock() - state.playMark))

	-- Instantané synchrone : aucune mutation ultérieure du profil vivant ne modifie ce qui part sur disque.
	local snapshot, dropped = PlayerData.Encode(data)
	snapshot.stats.playTimeSeconds += playedSeconds
	snapshot.lastSavedAt = now
	if release then
		snapshot.lastLogoutAt = now
	end
	if dropped > 0 then
		recordAnomaly(profile.UserId, "stationDropped", `{dropped} objet(s) de station non codable(s) à la sauvegarde`)
	end
	checkEncodedSize(profile.UserId, { data = snapshot, session = newSessionLock(profile.SessionId, now) })

	local lockLost = false
	local ok, err = updateWithRetry(`sauvegarde {keyFor(profile.UserId)}`, keyFor(profile.UserId), function(current)
		lockLost = false
		local record = if typeof(current) == "table" then current :: { [string]: any } else nil
		local session = if record then record.session else nil
		if typeof(session) ~= "table" or session.sessionId ~= profile.SessionId then
			lockLost = true
			return nil
		end
		local newRecord: PlayerData.StoredRecord = {
			data = snapshot,
			session = if release then nil else newSessionLock(profile.SessionId, now),
		}
		return newRecord, { profile.UserId }
	end)

	if not ok then
		warn(`[PlayerData] Sauvegarde échouée pour {profile.UserId} : {err}`)
		return false
	end
	if lockLost then
		state.lockLost = true
		warn(`[PlayerData] Verrou perdu pour {profile.UserId} : écriture abandonnée`)
		if profile.Player.Parent == Players then
			profile.Player:Kick(KICK_LOCK_LOST)
		end
		return false
	end
	-- Écriture confirmée : reporter ce qui a été persisté dans la copie vivante.
	data.stats.playTimeSeconds += playedSeconds
	state.playMark += playedSeconds
	data.lastSavedAt = now
	if release then
		data.lastLogoutAt = now
	end
	return true
end

-- File de sauvegarde par session : jamais deux écritures simultanées ; les demandes pendant une écriture
-- sont regroupées en une seule écriture suivante. Une demande de libération est prioritaire et définitive.
local function saveSession(state: SessionState, release: boolean): boolean
	if state.released or state.lockLost then
		return false
	end
	if release then
		state.releaseRequested = true
	end
	state.saveRequested = true
	if state.saving then
		return state.saveDone:Wait()
	end
	state.saving = true
	local ok = false
	while state.saveRequested and not state.released and not state.lockLost do
		state.saveRequested = false
		local releasing = state.releaseRequested
		-- S1-06 : une erreur inattendue ne doit jamais bloquer la file (saving resterait vrai, saveDone jamais émis).
		local okCall, result = pcall(writeSnapshot, state, releasing)
		if not okCall then
			warn(`[PlayerData] Erreur pendant la sauvegarde de {state.profile.UserId} : {result}`)
		end
		ok = okCall and result == true
		if ok and releasing then
			state.released = true
		end
	end
	state.saving = false
	state.saveDone:Fire(ok)
	return ok
end

local function onPlayerRemoving(player: Player)
	local ticket = loadTickets[player]
	if ticket then
		ticket.cancelled = true
	end
	local state = sessions[player]
	if state == nil or state.removing then
		return
	end
	state.removing = true
	local userId = state.profile.UserId
	releasingUserIds[userId] = true
	for attempt = 1, RELEASE_ATTEMPTS do
		if saveSession(state, true) or state.lockLost then
			break
		end
		if shuttingDown and os.clock() >= shutdownDeadline then
			break
		end
		if attempt < RELEASE_ATTEMPTS and not shuttingDown then
			task.wait(RELEASE_RETRY_DELAY)
		end
	end
	if not state.released and not state.lockLost then
		warn(
			`[PlayerData] Sauvegarde de départ impossible pour {userId} : verrou laissé (expire en {LOCK_EXPIRY_SECONDS // 60} min)`
		)
	end
	sessions[player] = nil
	releasingUserIds[userId] = nil
	warnedAnomalies[userId] = nil
end

local function onClose()
	shuttingDown = true
	local start = os.clock()
	shutdownDeadline = start + SHUTDOWN_TIMEOUT
	for player in sessions do
		task.spawn(onPlayerRemoving, player)
	end
	-- S1-04 : attendre aussi les chargements en cours (un UpdateAsync de chargement peut avoir posé le verrou).
	while
		(next(sessions) ~= nil or next(releasingUserIds) ~= nil or next(loadTickets) ~= nil)
		and os.clock() - start < SHUTDOWN_TIMEOUT
	do
		task.wait(0.25)
	end
end

-- ===== Remote TutorialAdvance =====

local function sendResult(player: Player, ok: boolean, actionError: Station.ActionError?)
	if player.Parent ~= Players then
		return
	end
	local result: ClientContract.ActionResult = { action = "TutorialAdvance", ok = ok, error = actionError }
	Net.FireClient(Network.Names.ActionResult, player, result)
end

-- Validation des arguments bruts (sous pcall dans Net) : exactement un argument, entier 1..MaxTutorialStep.
local function validateTutorialAdvance(...: unknown): boolean
	return select("#", ...) == 1 and Guard.Integer((...), 1, Limits.MaxTutorialStep)
end

-- Handler : profil chargé (le joueur ne modifie que SON profil), séquence respectée, mutation synchrone,
-- réplication par attribut, retour au client, sauvegarde regroupée.
local function onTutorialAdvance(player: Player, ...: unknown)
	local step = ...
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		sendResult(player, false, "NotLoaded")
		return
	end
	local tutorial = profile.Data.tutorial
	if not PlayerData.IsNextTutorialStep(tutorial.step, step) then
		sendResult(player, false, "Invalid")
		return
	end
	tutorial.step = step :: number
	player:SetAttribute(ATTR.TutorialStep, tutorial.step)
	sendResult(player, true, nil)
	PlayerDataService.MarkDirty(player)
end

-- ===== API publique =====

function PlayerDataService.GetProfile(player: Player): Profile?
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost then
		return nil
	end
	return state.profile
end

-- Seule façon de modifier le solde, appelée UNIQUEMENT par EconomyService. Synchrone.
-- delta : entier ; refus si le profil n'est pas chargé, si le solde deviendrait négatif ou dépasserait
-- Limits.MaxEuros. Un crédit > LARGE_CREDIT_WARN est accepté mais journalisé comme anomalie.
-- Renvoie (accepté, solde après l'opération).
function PlayerDataService.AdjustEuros(player: Player, delta: number, reason: EurosReason): (boolean, number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, 0
	end
	local data = profile.Data
	if
		typeof(delta) ~= "number"
		or delta ~= delta
		or delta == math.huge
		or delta == -math.huge
		or math.floor(delta) ~= delta
	then
		return false, data.euros
	end
	if delta == 0 then
		return true, data.euros
	end
	local newBalance = data.euros + delta
	if newBalance < 0 then
		return false, data.euros
	end
	if delta > 0 and newBalance > Limits.MaxEuros then
		recordAnomaly(profile.UserId, "balanceCap", `crédit {reason} de {delta} refusé (solde {data.euros})`)
		return false, data.euros
	end
	if delta > LARGE_CREDIT_WARN then
		recordAnomaly(profile.UserId, "largeCredit", `crédit {reason} de {delta} (seuil {LARGE_CREDIT_WARN})`)
	end
	data.euros = newBalance
	if delta > 0 then
		data.stats.totalEarned += delta
	else
		data.stats.totalSpent -= delta
	end
	player:SetAttribute(ATTR.Euros, newBalance)
	PlayerDataService.EurosChanged:Fire(player, newBalance, delta, reason)
	return true, newBalance
end

-- Demande une sauvegarde regroupée : au plus une écriture par joueur toutes les DIRTY_SAVE_DELAY secondes
-- pour les actions (l'autosauvegarde et le départ restent indépendants). Ne yield pas.
function PlayerDataService.MarkDirty(player: Player)
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost or state.dirtyScheduled then
		return
	end
	state.dirtyScheduled = true
	task.delay(DIRTY_SAVE_DELAY, function()
		state.dirtyScheduled = false
		if sessions[player] == state and not state.removing then
			saveSession(state, false)
		end
	end)
end

-- Sauvegarde immédiate (yield) sans libérer le verrou. false si non chargé ou échec.
function PlayerDataService.SaveAsync(player: Player): boolean
	local state = sessions[player]
	if state == nil or state.removing then
		return false
	end
	return saveSession(state, false)
end

-- Nom du store utilisé (diagnostic, tests manuels, checklist de publication).
function PlayerDataService.GetStoreName(): string
	if dataDisabled then
		return `AUCUN (données désactivées, PlaceId {game.PlaceId})`
	end
	local current = store
	if current == nil then
		return `{storeName} (indisponible)`
	end
	return if current.isMemory then `{storeName} (mémoire)` else storeName
end

-- Compteurs d'anomalies : "balanceCap" (crédit refusé), "largeCredit" (crédit journalisé),
-- "stationDropped" (objets écartés), "encodedSize" (profil trop gros ou non codable),
-- "sanitized" (un compte par champ corrigé à l'assainissement du chargement, J1-01).
function PlayerDataService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- ===== Cycle de vie =====

function PlayerDataService.Init()
	-- S1-02 : « fermé par défaut ». Hors Studio, une place absente des deux listes ne reçoit AUCUN store.
	local placeId = game.PlaceId
	local isProduction = Deployment.ProductionPlaceIds[placeId] == true
	local isTest = Deployment.TestPlaceIds[placeId] == true
	local devName = Deployment.StoreName .. Deployment.DevSuffix
	if RunService:IsStudio() then
		storeName = devName
	elseif isProduction and isTest then
		dataDisabled = true
		warn(
			`[PlayerData] ERREUR : Place {placeId} présente dans ProductionPlaceIds ET TestPlaceIds `
				.. "(Config.Deployment) : données désactivées."
		)
		return
	elseif isProduction then
		storeName = Deployment.StoreName
	elseif isTest then
		storeName = devName
	else
		dataDisabled = true
		warn(
			`[PlayerData] ERREUR : Place {placeId} absente de Deployment (ProductionPlaceIds / TestPlaceIds) : `
				.. "données désactivées, chaque joueur sera expulsé sans lecture ni écriture."
		)
		return
	end
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(storeName)
	end)
	if ok then
		store = dataStoreBackend(result)
	elseif RunService:IsStudio() then
		switchToMemory(tostring(result))
	else
		-- store reste nil : tout chargement échouera proprement (Kick), aucune écriture.
		warn(`[PlayerData] DataStore {storeName} indisponible : {result}`)
	end
end

function PlayerDataService.Start()
	print(`[PlayerData] Store : {PlayerDataService.GetStoreName()}`)
	Net.OnServerEvent(Network.Names.TutorialAdvance, validateTutorialAdvance, onTutorialAdvance)
	Players.PlayerAdded:Connect(loadProfile)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		if loadTickets[player] == nil and sessions[player] == nil then
			task.spawn(loadProfile, player)
		end
	end
	game:BindToClose(onClose)

	-- Autosauvegarde : rafraîchit aussi le verrou (lockedAt) bien avant son expiration.
	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for _, state in sessions do
			if not state.removing then
				task.spawn(saveSession, state, false)
			end
		end
	end
end

return PlayerDataService
