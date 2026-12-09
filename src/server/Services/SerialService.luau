--!strict
-- SerialService : attribue les numéros de série des objets en diamant givré (compteur global par objet, UpdateAsync) et rattrape les « n° en attente » à la connexion. Propriétaire : lead-luau-developer.
-- Collection v6, point 4 (ECONOMIE_BOUTIQUE_V2 §17). Règles pures : Utilities/SerialRules (tests : SerialRules.spec).
--
-- Fonctionnement :
-- - ChestService inscrit un diamant à 0 (« n° en attente », Utilities/ChestRules.Apply), puis appelle
--   SerialService.Request(player, itemId). Le numéro est pris dans le store des compteurs (UpdateAsync, clé
--   SerialRules.Key(itemId)), puis écrit dans profile.Data.collection.diamonds[itemId] (seul propriétaire de ce
--   passage 0 -> numéro), suivi de MarkDirty, puis SerialService.Assigned est émis (relecture QA m3 : ChestService
--   annonce alors le diamant avec « n° X », même à une session suivante ; une seule fois, car le passage 0 -> numéro
--   n'a lieu qu'une fois).
-- - Compteur injoignable (budget, réseau, compteur illisible) : le diamant RESTE en attente (jamais retiré) ; nouvel
--   essai avec une attente croissante (RETRY_SECONDS, doublée à chaque échec jusqu'à RETRY_MAX_SECONDS) tant que le
--   joueur est là, et au prochain chargement du profil. Un seul avertissement par clé et par serveur (QA m4).
-- - Budget UpdateAsync partagé avec les sauvegardes (QA m5) : si le budget est encore à 0 après BUDGET_WAIT_MAX s,
--   aucun appel (nouvel essai plus tard) ; plus aucune demande pendant la fermeture du serveur (BindToClose).
-- - Jamais en double, jamais perdu : voir Utilities/SerialRules (réservation par joueur gardée dans la clé). Règle
--   d'exploitation (QA m6) : ne JAMAIS supprimer une clé serial_* (docs/TechnicalArchitecture.md, collection v6).
-- - Store (Config.Deployment.SerialStoreName) choisi d'après PlayerDataService.GetStoreKind() : "Dev" -> suffixé
--   "_DEV" ; "Production" -> sans suffixe ; "Memory" -> compteurs en mémoire (Studio sans API) ; "None" -> aucun.
-- - Éteint tant que Config/Features.Chests est faux, sauf dérogation Studio du joueur (FeatureGate « Chests ») : aucune
--   lecture ni écriture pour les autres joueurs.
-- - Aucune Remote : le client reçoit le numéro par ChestService (Remote ChestState / annonce).
--
-- API publique :
--   SerialService.Request(player, itemId)              -- demande le numéro d'un diamant en attente (sans yield)
--   SerialService.IsPending(player, itemId): boolean   -- diamant possédé dont le numéro n'est pas encore attribué
--   SerialService.Assigned : Signal<(Player, itemId, serial)> -- numéro écrit dans la collection (même session)
--   SerialService.RetryNow(player)                     -- MET_Debug « SerialRetry » : relance sans attendre
--   SerialService.SetOffline(on): boolean              -- Studio : simule un compteur injoignable (aucun appel au store)
--   SerialService.GetDebugState(player?)               -- MET_Debug « Serials » : état, essais, erreurs, en attente
--   SerialService.ReadCounter(itemId)                  -- MET_Debug « Serials <objet> » : lecture SEULE du compteur

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Deployment = require(Shared.Config.Deployment)
local SerialRules = require(Shared.Utilities.SerialRules)
local Signal = require(Shared.Utilities.Signal)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Backend = {
	-- Renvoie le numéro réservé (0 si aucun : compteur illisible, épuisé, budget ou erreur) et la raison d'un 0.
	claim: (itemId: string, userId: number) -> (number, string?),
	-- Lecture SEULE de l'enregistrement brut (diagnostic).
	read: (itemId: string) -> (boolean, unknown),
}

local RETRY_SECONDS = 60
local RETRY_MAX_SECONDS = 16 * 60
local ATTEMPT_GAP_SECONDS = 7 -- UpdateAsync : une écriture par clé toutes les 6 s au plus
local BUDGET_WAIT_MAX = 10
local IS_STUDIO = RunService:IsStudio()

local SerialService = {}

SerialService.Assigned = Signal.new() :: Signal.Signal<Player, string, number>

local backend: Backend? = nil
local backendName = "aucun"
local busy: { [Player]: boolean } = {}
local queued: { [Player]: { [string]: boolean } } = {}
local stopping = false
local offline = false
local warnedKeys: { [string]: boolean } = {}
local failures: { [Player]: number } = {}
local nextRetryAt: { [Player]: number } = {}
local stats = { attempts = 0, assigned = 0, failed = 0, lastError = "", lastAttemptAt = 0 }

local function warnOnce(itemId: string, message: string)
	if warnedKeys[itemId] then
		return
	end
	warnedKeys[itemId] = true
	warn(message)
end

-- Compteurs en mémoire (Studio sans accès aux API) : même transformation que le DataStore.
local function memoryBackend(): Backend
	local records: { [string]: any } = {}
	return {
		claim = function(itemId: string, userId: number): (number, string?)
			local key = SerialRules.Key(itemId)
			local record, serial = SerialRules.Claim(records[key], userId)
			if record ~= nil then
				records[key] = record
			end
			return serial, if serial == 0 then "illisible ou épuisé" else nil
		end,
		read = function(itemId: string): (boolean, unknown)
			return true, records[SerialRules.Key(itemId)]
		end,
	}
end

local function dataStoreBackend(store: DataStore): Backend
	return {
		claim = function(itemId: string, userId: number): (number, string?)
			local waited = 0
			while
				DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= 0
				and waited < BUDGET_WAIT_MAX
				and not stopping
			do
				waited += task.wait(1)
			end
			-- QA m5 : budget toujours vide (sauvegardes prioritaires) ou serveur qui ferme : aucun appel.
			if stopping then
				return 0, "fermeture du serveur"
			end
			if DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= 0 then
				return 0, "budget UpdateAsync épuisé"
			end
			local serial = 0
			local ok, err = pcall(function()
				store:UpdateAsync(SerialRules.Key(itemId), function(current: any)
					local record, claimed = SerialRules.Claim(current, userId)
					serial = claimed
					return record -- nil : aucune écriture (déjà réservé, illisible ou épuisé)
				end)
			end)
			if not ok then
				warnOnce(itemId, `[Serial] Compteur {itemId} injoignable, numéros gardés en attente : {err}`)
				return 0, tostring(err)
			end
			if serial == 0 then
				warnOnce(
					itemId,
					`[Serial] Compteur {itemId} illisible ou épuisé : numéros en attente (aucune écriture)`
				)
				return 0, "illisible ou épuisé"
			end
			return serial, nil
		end,
		read = function(itemId: string): (boolean, unknown)
			return pcall(function()
				return store:GetAsync(SerialRules.Key(itemId))
			end)
		end,
	}
end

local function resolveBackend(): Backend?
	local kind = PlayerDataService.GetStoreKind()
	if kind == "None" then
		return nil
	elseif kind == "Memory" then
		backendName = "mémoire"
		return memoryBackend()
	end
	local name = if kind == "Dev"
		then Deployment.SerialStoreName .. Deployment.DevSuffix
		else Deployment.SerialStoreName
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(name)
	end)
	if not ok then
		warn(`[Serial] Store {name} indisponible : numéros en attente jusqu'au prochain serveur ({result})`)
		return nil
	end
	backendName = name
	print(`[Serial] Compteurs : {name}`)
	return dataStoreBackend(result)
end

local function enabled(player: Player): boolean
	return FeatureGate.IsOn("Chests", player)
end

-- Diamant possédé dont le numéro vaut 0 ?
function SerialService.IsPending(player: Player, itemId: string): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and profile.Data.collection.diamonds[itemId] == 0
end

-- Traite la file du joueur, un objet à la fois (un seul fil par joueur).
local function drain(player: Player)
	if busy[player] then
		return
	end
	busy[player] = true
	while not stopping do
		local current = backend
		local queue = queued[player]
		if current == nil or queue == nil or player.Parent == nil then
			break
		end
		local itemId = next(queue)
		if itemId == nil then
			break
		end
		queue[itemId] = nil
		local profile = PlayerDataService.GetProfile(player)
		if profile ~= nil and profile.Data.collection.diamonds[itemId] == 0 then
			local sessionId = profile.SessionId
			stats.attempts += 1
			stats.lastAttemptAt = os.time()
			local serial, reason
			if offline then
				serial, reason = 0, "SerialsOffline (Studio)"
			else
				serial, reason = current.claim(itemId, player.UserId)
			end
			-- Le profil peut avoir changé pendant l'appel (départ, rechargement) : on n'écrit que dans la MÊME session,
			-- et seulement si le diamant est toujours en attente. Sinon le numéro reste réservé dans le compteur et
			-- sera rendu à l'identique au prochain chargement.
			local after = PlayerDataService.GetProfile(player)
			if
				serial > 0
				and after ~= nil
				and after.SessionId == sessionId
				and after.Data.collection.diamonds[itemId] == 0
			then
				after.Data.collection.diamonds[itemId] = serial
				PlayerDataService.MarkDirty(player)
				stats.assigned += 1
				failures[player] = nil
				nextRetryAt[player] = nil
				SerialService.Assigned:Fire(player, itemId, serial)
			elseif serial == 0 then
				stats.failed += 1
				stats.lastError = reason or "inconnue"
				-- Attente croissante avant le prochain essai périodique (QA m4).
				local count = (failures[player] or 0) + 1
				failures[player] = count
				nextRetryAt[player] = os.clock() + math.min(RETRY_SECONDS * 2 ^ (count - 1), RETRY_MAX_SECONDS)
			end
			task.wait(ATTEMPT_GAP_SECONDS)
		end
	end
	busy[player] = nil
end

-- Demande le numéro d'un diamant en attente (sans yield). Sans effet si les coffres sont éteints pour ce joueur.
function SerialService.Request(player: Player, itemId: string)
	if stopping or not enabled(player) or backend == nil or not SerialService.IsPending(player, itemId) then
		return
	end
	local queue = queued[player]
	if queue == nil then
		queue = {}
		queued[player] = queue
	end
	queue[itemId] = true
	task.spawn(drain, player)
end

-- Tous les diamants en attente du joueur (chargement, nouvel essai périodique).
local function requestPending(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	for _, itemId in SerialRules.Pending(profile.Data.collection.diamonds) do
		SerialService.Request(player, itemId)
	end
end

function SerialService.RetryNow(player: Player)
	failures[player] = nil
	nextRetryAt[player] = nil
	requestPending(player)
end

-- Studio seulement : compteur injoignable simulé (le service renvoie 0 comme une erreur UpdateAsync, aucun appel).
function SerialService.SetOffline(on: boolean): boolean
	if not IS_STUDIO then
		return false
	end
	offline = on
	return true
end

function SerialService.GetDebugState(player: Player?): { [string]: any }
	local pending: { string } = {}
	if player ~= nil then
		local profile = PlayerDataService.GetProfile(player)
		if profile ~= nil then
			pending = SerialRules.Pending(profile.Data.collection.diamonds)
		end
	end
	local warned: { string } = {}
	for itemId in warnedKeys do
		table.insert(warned, itemId)
	end
	table.sort(warned)
	return {
		store = backendName,
		active = backend ~= nil,
		enabledForPlayer = if player then enabled(player) else nil,
		offline = offline,
		stopping = stopping,
		pending = pending,
		failures = if player then failures[player] or 0 else nil,
		nextRetryIn = if player and nextRetryAt[player] then math.max(0, nextRetryAt[player] - os.clock()) else 0,
		attempts = stats.attempts,
		assigned = stats.assigned,
		failed = stats.failed,
		lastError = stats.lastError,
		lastAttemptAt = stats.lastAttemptAt,
		warnedKeys = warned,
	}
end

-- Lecture SEULE d'un compteur (yield) : n, nombre de réservations, lisible ? Aucune écriture.
function SerialService.ReadCounter(itemId: string): { [string]: any }
	local current = backend
	if current == nil then
		return { ok = false, error = "aucun store de compteurs (coffres éteints ou données désactivées)" }
	end
	local ok, raw = current.read(itemId)
	if not ok then
		return { ok = false, error = tostring(raw) }
	end
	local record = SerialRules.Read(raw)
	if record == nil then
		return { ok = true, key = SerialRules.Key(itemId), readable = false }
	end
	return {
		ok = true,
		key = SerialRules.Key(itemId),
		readable = true,
		exists = raw ~= nil,
		n = record.n,
		reservations = #record.q,
	}
end

function SerialService.Init() end

function SerialService.Start()
	if not FeatureGate.IsOn("Chests") and not IS_STUDIO then
		return
	end
	backend = resolveBackend()
	if backend == nil then
		return
	end
	game:BindToClose(function()
		stopping = true
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		requestPending(player)
	end)
	FeatureGate.Changed:Connect(function(feature: string, player: Player, on: boolean)
		if feature == "Chests" and on then
			requestPending(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		queued[player] = nil
		busy[player] = nil
		failures[player] = nil
		nextRetryAt[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		requestPending(player)
	end
	task.spawn(function()
		while not stopping do
			task.wait(RETRY_SECONDS)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local at = nextRetryAt[player]
				if at == nil or now >= at then
					requestPending(player)
				end
			end
		end
	end)
end

return SerialService
