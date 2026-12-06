--!strict
-- PlayerDataService : chargement/sauvegarde des données joueur (DataStore + verrou de session via UpdateAsync). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TECHNICAL_ARCHITECTURE.md §5, spec PHASE1 §2 et §7) :
-- - Aucune écriture pour un profil non chargé : seules les sessions dont le chargement a réussi sont sauvegardées.
-- - Verrou { jobId, sessionId, lockedAt } posé au chargement, rafraîchi à chaque sauvegarde, libéré au départ.
--   Un verrou d'un autre serveur de moins de LOCK_EXPIRY_SECONDS bloque le chargement (attente puis Kick).
-- - Échec de chargement (réseau, schéma inconnu ou plus récent, verrou persistant) : Kick avec message clair (H3).
-- - Sauvegarde : périodique, à la demande (achat), à PlayerRemoving (libère le verrou) et à BindToClose.
-- - Choix du store « fermé par défaut » (Config.Deployment) : Studio -> "PlayerData_v1_DEV" ; place de
--   ProductionPlaceIds -> "PlayerData_v1" ; place de TestPlaceIds -> "_DEV" ; autre place -> AUCUN store
--   (données désactivées : Kick explicite, aucune lecture ni écriture). Le store est journalisé au démarrage.
-- - Un nouveau chargement n'a jamais lieu tant que la libération locale de la session précédente du même joueur
--   n'est pas terminée (sinon Kick) : un verrou portant notre JobId est donc forcément périmé (S1-01).
-- - Limite connue (S1-05) : en Studio, game.JobId vaut "" pour toutes les sessions ; le verrou entre serveurs
--   ne peut être validé que sur une place de test publiée avec deux serveurs réels.
-- - Garde-fou du solde (S1-07) : plafond MAX_EUROS, alerte sur tout crédit > LARGE_CREDIT_WARN.
--
-- API publique :
--   PlayerDataService.ProfileLoaded : Signal<(Player, Profile)>
--   PlayerDataService.EurosChanged  : Signal<(Player, number newBalance, number delta, EurosReason)>
--   PlayerDataService.GetProfile(player): Profile?       -- nil si non chargé ou en cours de départ
--   PlayerDataService.AdjustEuros(player, delta, reason): (boolean, number)
--   PlayerDataService.SaveAsync(player): boolean          -- yield ; sauvegarde sans libérer le verrou
--   PlayerDataService.GetStoreName(): string             -- diagnostic ("AUCUN …" si données désactivées)
--   PlayerDataService.GetEurosAnomalies(): { [string]: number } -- compteurs "balanceCap" / "largeCredit"
-- Toute mutation de profile.Data se fait de façon SYNCHRONE (sans yield entre lecture et écriture) par le
-- service propriétaire du champ ; le solde ne change QUE via AdjustEuros.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Deployment = require(Shared.Config.Deployment)
local Economy = require(Shared.Config.Economy)
local PlayerData = require(Shared.Types.PlayerData)
local Signal = require(Shared.Utilities.Signal)

export type EurosReason = "Income" | "Offline" | "Purchase"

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
	playMark: number, -- os.clock() à partir duquel le temps de jeu n'est pas encore compté
	saveDone: Signal.Signal<boolean>,
}

-- Transformation passée à UpdateAsync : renvoie nil pour annuler l'écriture.
type Transform = (current: unknown) -> (unknown?, { number }?)
type Store = {
	isMemory: boolean,
	update: (key: string, transform: Transform) -> (),
}

local STORE_BASE_NAME = "PlayerData_v1"
local DEV_SUFFIX = "_DEV"
local KEY_PREFIX = "player_"
local LOCK_EXPIRY_SECONDS = 30 * 60
local LOCK_RETRY_INTERVAL = 5
local LOCK_MAX_WAIT = 30
local MAX_ATTEMPTS = 4
local BACKOFF_SECONDS = { 1, 2, 4 }
local BUDGET_WAIT_MAX = 10
local AUTOSAVE_INTERVAL = 120
local RELEASE_ATTEMPTS = 3
local RELEASE_RETRY_DELAY = 10
local SHUTDOWN_TIMEOUT = 25
-- Pendant l'arrêt (BindToClose, ~30 s accordées par Roblox) : tentatives et attente de budget réduites, et
-- aucune nouvelle tentative après l'échéance d'arrêt (S1-04).
local SHUTDOWN_MAX_ATTEMPTS = 2
local SHUTDOWN_BUDGET_WAIT_MAX = 2

-- Garde-fous du solde (S1-07). Indépendants de Config.Economy (valeurs de jeu : economy-designer).
-- MAX_EUROS : solde maximal accepté ; tout ajustement qui le dépasserait est refusé (reste << 2^53, donc les
-- montants restent des entiers exacts).
local MAX_EUROS = 1e12
-- LARGE_CREDIT_WARN : un crédit unique au-delà de ce montant est journalisé comme anomalie (accepté quand même).
-- Repère phase 1 : revenu max ≈ 1 075 €/min, gain hors ligne max ≈ 32 250 €, versement de 2 s ≈ 36 € ; 100 000 €
-- laisse une marge de ~3x. À revoir avec l'economy-designer à chaque nouvelle source de crédit.
local LARGE_CREDIT_WARN = 100_000

local KICK_LOAD_FAILED = "Tes données n'ont pas pu être chargées, elles sont intactes. Réessaie dans un instant."
local KICK_LOCK_LOST = "Ta station a été ouverte sur un autre serveur. Reconnecte-toi pour continuer."
local KICK_DATA_DISABLED = "Ce serveur n'est pas configuré pour enregistrer les stations : tes données n'ont pas "
	.. "été touchées. Rejoins le jeu depuis sa page officielle."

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
local eurosAnomalies: { [string]: number } = {}
local warnedAnomalies: { [number]: { [string]: boolean } } = {} -- un seul warn par joueur et par type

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
			.. "Activer « Enable Studio Access to API Services » pour tester la persistance (store _DEV)."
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
local function tryAcquire(userId: number, sessionId: string): (AcquireOutcome, PlayerData.PlayerData?, string?)
	local outcome: AcquireOutcome = "Error"
	local loaded: PlayerData.PlayerData? = nil
	local detail: string? = nil

	local ok, err = updateWithRetry(`chargement {keyFor(userId)}`, keyFor(userId), function(current: unknown)
		-- Remise à zéro : la transformation peut être appelée plusieurs fois par UpdateAsync.
		outcome, loaded, detail = "Error", nil, nil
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
		-- loadProfile n'appelle tryAcquire que si la libération locale du même joueur est TERMINÉE (libérée,
		-- verrou perdu ou abandonnée) ; si elle dure encore après LOCK_MAX_WAIT, le chargement est refusé (S1-01).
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
		local data, migrationError = PlayerData.Migrate(if record then record.data else nil, Economy, now)
		if migrationError then
			outcome, detail = "Invalid", migrationError
			return nil
		end
		local finalData = data or PlayerData.Default(Economy, now)
		outcome, loaded = "Acquired", finalData
		local newRecord: PlayerData.StoredRecord = { data = finalData, session = newSessionLock(sessionId, now) }
		return newRecord, { userId }
	end)

	if not ok then
		return "Error", nil, err
	end
	return outcome, loaded, detail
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
		warn(`[PlayerData] Libération du verrou impossible pour {userId} : {err} (verrou laissé, expire en 30 min)`)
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
	player:SetAttribute(ClientContract.PlayerAttributes.DataState, "Loading")

	-- Même joueur qui revient sur ce serveur : attendre la fin de la libération de sa session précédente.
	local waitStart = os.clock()
	while releasingUserIds[userId] and not shuttingDown and os.clock() - waitStart < LOCK_MAX_WAIT do
		task.wait(0.5)
	end
	-- S1-01 : libération locale toujours en cours (DataStore dégradé) -> ne JAMAIS charger, sinon le verrou de
	-- notre JobId serait pris pour périmé et l'ancien enregistrement rechargé (retour en arrière).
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
		local outcome, data, detail = tryAcquire(userId, sessionId)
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
				playMark = os.clock(),
				saveDone = Signal.new() :: Signal.Signal<boolean>,
			}
			player:SetAttribute(ClientContract.PlayerAttributes.DataState, "Loaded")
			PlayerDataService.ProfileLoaded:Fire(player, profile)
			return
		elseif outcome == "Locked" and os.clock() < deadline then
			task.wait(LOCK_RETRY_INTERVAL)
		else
			loadTickets[player] = nil
			warn(`[PlayerData] Chargement refusé pour {userId} : {outcome} {detail or ""}`)
			player:Kick(KICK_LOAD_FAILED)
			return
		end
	end
end

-- ===== Sauvegarde =====

-- Écrit un instantané ; vérifie que le verrou est toujours le nôtre, le rafraîchit ou le libère.
local function writeSnapshot(state: SessionState, release: boolean): boolean
	local profile = state.profile
	local data = profile.Data
	local now = os.time()
	local playedSeconds = math.max(0, math.floor(os.clock() - state.playMark))

	local snapshot = PlayerData.DeepCopy(data)
	snapshot.stats.playTimeSeconds += playedSeconds
	snapshot.lastSavedAt = now
	if release then
		snapshot.lastLogoutAt = now
	end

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
		warn(`[PlayerData] Sauvegarde de départ impossible pour {userId} : verrou laissé (expire en 30 min)`)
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

-- ===== API publique =====

function PlayerDataService.GetProfile(player: Player): Profile?
	local state = sessions[player]
	if state == nil or state.removing or state.released or state.lockLost then
		return nil
	end
	return state.profile
end

-- Compte une anomalie de solde (S1-07) ; un seul warn par joueur et par type pour ne pas inonder la console.
local function recordAnomaly(userId: number, kind: string, message: string)
	eurosAnomalies[kind] = (eurosAnomalies[kind] or 0) + 1
	local warned = warnedAnomalies[userId]
	if warned == nil then
		warned = {}
		warnedAnomalies[userId] = warned
	end
	if not warned[kind] then
		warned[kind] = true
		warn(`[PlayerData] Anomalie de solde "{kind}" (joueur {userId}) : {message}`)
	end
end

-- Seule façon de modifier le solde. Synchrone (atomique dans le modèle d'exécution Luau).
-- delta : entier non nul ; refus si le profil n'est pas chargé, si le solde deviendrait négatif ou
-- dépasserait MAX_EUROS. Un crédit > LARGE_CREDIT_WARN est accepté mais journalisé comme anomalie.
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
	if delta > 0 and newBalance > MAX_EUROS then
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
	PlayerDataService.EurosChanged:Fire(player, newBalance, delta, reason)
	return true, newBalance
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

-- Compteurs d'anomalies de solde (S1-07) : "balanceCap" (crédit refusé), "largeCredit" (crédit journalisé).
function PlayerDataService.GetEurosAnomalies(): { [string]: number }
	return table.clone(eurosAnomalies)
end

-- ===== Cycle de vie =====

function PlayerDataService.Init()
	-- S1-02 : « fermé par défaut ». Hors Studio, une place absente des deux listes ne reçoit AUCUN store.
	local placeId = game.PlaceId
	local isProduction = Deployment.ProductionPlaceIds[placeId] == true
	local isTest = Deployment.TestPlaceIds[placeId] == true
	if RunService:IsStudio() then
		storeName = STORE_BASE_NAME .. DEV_SUFFIX
	elseif isProduction and isTest then
		dataDisabled = true
		warn(
			`[PlayerData] ERREUR : Place {placeId} présente dans ProductionPlaceIds ET TestPlaceIds `
				.. "(Config.Deployment) : données désactivées."
		)
		return
	elseif isProduction then
		storeName = STORE_BASE_NAME
	elseif isTest then
		storeName = STORE_BASE_NAME .. DEV_SUFFIX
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
