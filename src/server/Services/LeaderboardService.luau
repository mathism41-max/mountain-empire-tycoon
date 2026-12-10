--!strict
-- LeaderboardService : classements mondiaux Wealth, Skiers, Level (lot G6, DEC-089, DEC-118) : relevé des valeurs dans le profil, écritures groupées dans des OrderedDataStore (UpdateAsync qui garde le meilleur score), lecture du top 10 et envoi au client (Remote ToClient LeaderboardUpdate). ÉTEINT tant que Utilities/LiveChecks.Enabled("Leaderboards") est faux. Propriétaire : lead-luau-developer.
--
-- Reprise du ClassementService Gemini relu (docs/gemini/TOUS_LES_SCRIPTS_V2.txt fichier 6/7) avec les 7 adaptations de
-- PLAN_INTEGRATION_V2 §6 : stores « fermés par défaut », UpdateAsync (meilleur score) au lieu de SetAsync, budget,
-- noms par GetNameFromUserIdAsync en cache, nettoyage au départ, aucune Remote client -> serveur, RaceTime non publié.
-- Règles PURES : Utilities/LeaderboardRules (tests/unit/Leaderboard.spec). Contrats : Types/Leaderboard,
-- Config/Leaderboards, attribut Player LeaderboardsOn (Types/ClientContract), Remote LeaderboardUpdate (Types/Network).
--
-- Garanties (skills roblox-data, roblox-security-review) :
-- - ÉTEINT : aucun relevé, aucune requête DataStore, aucune Remote, aucun attribut. Studio + store de test seulement :
--   MET_Debug « LeaderboardsOn » l'allume pour la session du serveur (jamais sur un place publié).
-- - Stores (Config/Leaderboards.StorePrefix .. catégorie), d'après PlayerDataService.GetStoreKind() : "Dev" (Studio,
--   places de test) -> suffixe Deployment.DevSuffix ; "Production" (place de ProductionPlaceIds, vide aujourd'hui) ->
--   sans suffixe ; "Memory" (Studio sans API) -> store en mémoire, portée "Server" ; "None" -> aucun store, top des
--   joueurs présents seulement (portée "Server").
-- - Valeurs : entiers bornés à [0, 2^53 - 1] ; Wealth en EUROS entiers (LeaderboardRules, échelle fixée à vie).
--   Le serveur lit lui-même le profil : aucune valeur ne vient du client.
-- - Écritures : relevé toutes les SampleSeconds ; un passage d'écriture toutes les WriteIntervalSeconds (180 s), un seul
--   fil d'écriture ; une catégorie n'est écrite que si sa valeur est MEILLEURE que la dernière écrite (jamais 0). Au
--   départ du joueur et à la fermeture (BindToClose, CloseBudgetSeconds au plus), écriture sans attendre l'intervalle. Avant
--   chaque UpdateAsync : budget GetAsync > BudgetReserve (les sauvegardes passent d'abord) et SetIncrementSortedAsync
--   > 0 ; sinon le passage s'arrête et l'écriture attend le suivant (rien n'est perdu tant que le serveur vit). Pas de
--   task.wait de nouvel essai : un échec reste en attente pour le passage suivant.
--   Budget (6 joueurs, 3 catégories) : <= 18 écritures triées par 180 s (6 par minute) pour 30 + 5 x 6 = 60 permises.
-- - Lectures : un GetSortedAsync par catégorie toutes les ReadIntervalSeconds (300 s), budget GetSortedAsync > 0 ;
--   échec -> le dernier top lu reste affiché (ou, s'il n'y en a pas, le top des joueurs présents, portée "Server").
-- - Noms : joueur présent -> Player.Name ; sinon Players:GetNameFromUserIdAsync en pcall, cache (NameCacheSize,
--   NameTtlSeconds, NameRetrySeconds après un échec), au plus MaxNameLookupsPerRead appels par lecture ; "" si inconnu.
--   Aucun nom n'est sauvegardé, aucun texte saisi par un joueur n'est affiché.
-- - Rien ne bloque la connexion : à l'arrivée, le dernier top en mémoire est envoyé (aucun appel réseau).
-- - Mémoire : relevés d'un joueur parti gardés seulement jusqu'à son écriture de départ (au plus MaxDepartedTracked).
--
-- API publique (serveur) :
--   LeaderboardService.IsEnabled(): boolean
--   LeaderboardService.GetSnapshot(category): Types/Leaderboard.LeaderboardUpdate?
--   LeaderboardService.GetDebugState(player?): { [string]: any }
--   LeaderboardService.RegisterDebug(commands, resolvePlayer, noPlayer)  -- DebugService (Studio) ; LeaderboardService.Help

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Deployment = require(Shared.Config.Deployment)
local Leaderboard = require(Shared.Types.Leaderboard)
local LeaderboardRules = require(Shared.Utilities.LeaderboardRules)
local Leaderboards = require(Shared.Config.Leaderboards)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownRules = require(Shared.Utilities.RenownRules)

local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)

type Category = Leaderboard.LeaderboardCategory
type Update = Leaderboard.LeaderboardUpdate
type Entry = Leaderboard.LeaderboardEntry
type Track = LeaderboardRules.Track
type Spec = Leaderboards.CategorySpec
type Reply = { [string]: any }
type Scope = "World" | "Server"

type Backend = {
	label: string,
	scope: Scope,
	-- (ok, valeur trouvée dans le store, raison d'un refus : "budget" | message d'erreur)
	write: (category: Category, ascending: boolean, key: string, value: number) -> (boolean, unknown, string?),
	-- (ok, page brute { { key, value } } ou nil, raison d'un refus)
	top: (category: Category, ascending: boolean, size: number) -> (boolean, unknown, string?),
}

local PATTR = ClientContract.PlayerAttributes
local SPECS: { Spec } = LeaderboardRules.PublicCategories(Leaderboards.Categories) :: { Spec }
local CLOSE_POLL_SECONDS = 0.1

local LeaderboardService = {}

local enabledByConfig = false
local debugOn = false -- MET_Debug « LeaderboardsOn » (Studio + store de test)
local backend: Backend? = nil
local backendResolved = false
local stopping = false

local tracks: { [number]: { [Category]: Track } } = {}
local present: { [number]: Player } = {}
local departed: { [number]: number } = {} -- UserId -> os.clock() du départ (écriture de départ en attente)
local snapshots: { [Category]: Update } = {}

local writing = false
local flushRequested = false
local forceAll = false -- passage sans intervalle (fermeture, commande de test)
local writeDeadline: number? = nil -- os.clock() limite des écritures (fermeture)
local reading = false

local nameCache = LeaderboardRules.NewNameCache(
	Leaderboards.NameCacheSize,
	Leaderboards.NameTtlSeconds,
	Leaderboards.NameRetrySeconds,
	os.clock
)

local stats = {
	writes = 0,
	unchanged = 0, -- UpdateAsync sans écriture (le store avait déjà mieux)
	budgetSkips = 0,
	writeFailures = 0,
	reads = 0,
	readFailures = 0,
	names = 0,
	nameFailures = 0,
	lastError = "",
	lastWriteAt = 0,
	lastReadAt = 0,
}

function LeaderboardService.IsEnabled(): boolean
	return enabledByConfig or debugOn
end

local function debugAllowed(): boolean
	return RunService:IsStudio() and PlayerDataService.CanResetProfile()
end

-- ===== Stores =====

local function budget(requestType: Enum.DataStoreRequestType): number
	local ok, value = pcall(function()
		return DataStoreService:GetRequestBudgetForRequestType(requestType)
	end)
	return if ok and typeof(value) == "number" then value else 0
end

-- Store en mémoire (Studio sans accès aux API) : même transformation que le vrai store.
local function memoryBackend(): Backend
	local values: { [Category]: { [string]: number } } = {}
	return {
		label = "mémoire",
		scope = "Server",
		write = function(
			category: Category,
			ascending: boolean,
			key: string,
			value: number
		): (boolean, unknown, string?)
			local map = values[category]
			if map == nil then
				map = {}
				values[category] = map
			end
			local seen = map[key]
			local nextValue = LeaderboardRules.KeepBest(ascending, seen, value)
			if nextValue ~= nil then
				map[key] = nextValue
			end
			return true, seen, nil
		end,
		top = function(category: Category, ascending: boolean, size: number): (boolean, unknown, string?)
			local byUser: { [number]: number } = {}
			for key, value in values[category] or {} do
				local userId = LeaderboardRules.UserIdFromKey(key)
				if userId ~= nil then
					byUser[userId] = value
				end
			end
			local page = {}
			for _, row in LeaderboardRules.SortTop(byUser, ascending, size) do
				table.insert(page, { key = LeaderboardRules.Key(row.userId), value = row.value })
			end
			return true, page, nil
		end,
	}
end

local function dataStoreBackend(stores: { [Category]: OrderedDataStore }, label: string): Backend
	return {
		label = label,
		scope = "World",
		write = function(
			category: Category,
			ascending: boolean,
			key: string,
			value: number
		): (boolean, unknown, string?)
			local store = stores[category]
			if store == nil then
				return false, nil, "store absent"
			end
			-- UpdateAsync d'un store trié = une lecture (GetAsync) + une écriture triée (SetIncrementSortedAsync).
			if
				not LeaderboardRules.CanSpend(budget(Enum.DataStoreRequestType.GetAsync), Leaderboards.BudgetReserve)
				or not LeaderboardRules.CanSpend(budget(Enum.DataStoreRequestType.SetIncrementSortedAsync), 0)
			then
				return false, nil, "budget"
			end
			local seen: unknown = nil
			local ok, err = pcall(function()
				store:UpdateAsync(key, function(current: any): any
					-- Transformation pure (peut être rejouée) : retient seulement la dernière valeur lue.
					seen = current
					return LeaderboardRules.KeepBest(ascending, current, value)
				end)
			end)
			if not ok then
				return false, nil, tostring(err)
			end
			return true, seen, nil
		end,
		top = function(category: Category, ascending: boolean, size: number): (boolean, unknown, string?)
			local store = stores[category]
			if store == nil then
				return false, nil, "store absent"
			end
			if not LeaderboardRules.CanSpend(budget(Enum.DataStoreRequestType.GetSortedAsync), 0) then
				return false, nil, "budget"
			end
			local ok, result = pcall(function()
				local pages = store:GetSortedAsync(ascending, size)
				return pages:GetCurrentPage()
			end)
			if not ok then
				return false, nil, tostring(result)
			end
			return true, result, nil
		end,
	}
end

-- Résolu au premier besoin (après l'Init de PlayerDataService, qui choisit le store joueur).
local function getBackend(): Backend?
	if backendResolved then
		return backend
	end
	backendResolved = true
	local kind = PlayerDataService.GetStoreKind()
	if kind == "Memory" then
		backend = memoryBackend()
		print("[Leaderboard] Classements en mémoire (Studio sans API) : portée Server")
		return backend
	end
	local stores: { [Category]: OrderedDataStore } = {}
	local names: { string } = {}
	for _, spec in SPECS do
		local name = LeaderboardRules.StoreName(Leaderboards.StorePrefix, spec.category, kind, Deployment.DevSuffix)
		if name == nil then
			print(`[Leaderboard] Aucun store (genre {kind}) : top des joueurs présents seulement`)
			return nil
		end
		local ok, result = pcall(function()
			return DataStoreService:GetOrderedDataStore(name)
		end)
		if not ok then
			warn(`[Leaderboard] Store {name} indisponible : top des joueurs présents seulement ({result})`)
			return nil
		end
		stores[spec.category] = result
		table.insert(names, name)
	end
	backend = dataStoreBackend(stores, table.concat(names, ", "))
	print(`[Leaderboard] Stores : {table.concat(names, ", ")}`)
	return backend
end

-- ===== Relevé des valeurs (profil du serveur, jamais le client) =====

local function valueFor(category: Category, player: Player, data: any): number?
	if category == "Wealth" then
		return LeaderboardRules.WealthEuros(RenownRules.EarnedCents(data, "totalEarned"))
	elseif category == "Skiers" then
		return LeaderboardRules.Sanitize(data.stats.skiersWelcomed)
	elseif category == "Level" then
		return LeaderboardRules.Sanitize(ProgressService.GetLevel(player))
	end
	return nil
end

local function sample(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local perUser = tracks[player.UserId]
	if perUser == nil then
		perUser = {}
		tracks[player.UserId] = perUser
	end
	for _, spec in SPECS do
		local ok, value = pcall(valueFor, spec.category, player, profile.Data)
		if ok and value ~= nil then
			local track = perUser[spec.category]
			if track == nil then
				track = LeaderboardRules.NewTrack()
				perUser[spec.category] = track
			end
			track.value = value
		end
	end
end

local function sampleAll()
	for _, player in Players:GetPlayers() do
		sample(player)
	end
end

-- ===== Écritures (un seul fil) =====

local function pendingFor(perUser: { [Category]: Track }, force: boolean): boolean
	for _, spec in SPECS do
		local track = perUser[spec.category]
		if
			track ~= nil
			and LeaderboardRules.NeedsWrite(track, spec.ascending, os.clock(), Leaderboards.WriteIntervalSeconds, force)
		then
			return true
		end
	end
	return false
end

-- Oublie les joueurs partis dont rien n'est plus en attente ; borne la liste des départs en attente.
local function forgetDeparted()
	local current = backend
	local list: { { userId: number, at: number } } = {}
	for userId, at in departed do
		local perUser = tracks[userId]
		if current == nil or perUser == nil or not pendingFor(perUser, true) then
			departed[userId] = nil
			tracks[userId] = nil
		else
			table.insert(list, { userId = userId, at = at })
		end
	end
	if #list > Leaderboards.MaxDepartedTracked then
		table.sort(list, function(a, b)
			return a.at < b.at
		end)
		for i = 1, #list - Leaderboards.MaxDepartedTracked do
			departed[list[i].userId] = nil
			tracks[list[i].userId] = nil
		end
	end
end

-- Un passage : chaque catégorie de chaque joueur suivi qui doit être écrite. S'arrête si le budget manque.
local function writePass()
	local current = backend
	if current == nil then
		forgetDeparted()
		return
	end
	local passForce = forceAll
	forceAll = false
	-- Liste figée : un joueur qui arrive pendant un UpdateAsync (yield) ajoute une clé à `tracks`.
	local userIds: { number } = {}
	for userId in tracks do
		table.insert(userIds, userId)
	end
	for _, userId in userIds do
		local perUser = tracks[userId]
		local force = passForce or departed[userId] ~= nil
		for _, spec in SPECS do
			local deadline = writeDeadline
			if deadline ~= nil and os.clock() > deadline then
				forgetDeparted()
				return
			end
			local track = if perUser then perUser[spec.category] else nil
			local value = if track then track.value else nil
			if
				track ~= nil
				and value ~= nil
				and LeaderboardRules.NeedsWrite(
					track,
					spec.ascending,
					os.clock(),
					Leaderboards.WriteIntervalSeconds,
					force
				)
			then
				local ok, seen, reason =
					current.write(spec.category, spec.ascending, LeaderboardRules.Key(userId), value)
				if ok then
					local stored = LeaderboardRules.Sanitize(seen)
					if stored ~= nil and not LeaderboardRules.Better(spec.ascending, value, stored) then
						stats.unchanged += 1
					else
						stats.writes += 1
					end
					LeaderboardRules.MarkWritten(track, spec.ascending, value, seen, os.clock())
					stats.lastWriteAt = os.time()
				elseif reason == "budget" then
					stats.budgetSkips += 1
					forgetDeparted()
					return -- budget épuisé : tout le reste attend le passage suivant
				else
					stats.writeFailures += 1
					stats.lastError = reason or "?"
				end
			end
		end
	end
	forgetDeparted()
end

local function runWriter()
	if writing then
		return
	end
	writing = true
	while flushRequested do
		flushRequested = false
		local ok, err = pcall(writePass)
		if not ok then
			stats.writeFailures += 1
			stats.lastError = tostring(err)
			warn(`[Leaderboard] Passage d'écriture interrompu : {err}`)
		end
	end
	writing = false
end

local function requestFlush(force: boolean?)
	if force then
		forceAll = true
	end
	flushRequested = true
	if not writing then
		task.spawn(runWriter)
	end
end

-- ===== Lectures et envoi =====

local function resolveName(userId: number, lookups: { n: number }): string
	local player = present[userId]
	if player ~= nil then
		nameCache:Put(userId, player.Name)
		return player.Name
	end
	local cached, needsLookup = nameCache:Get(userId)
	if needsLookup and lookups.n > 0 then
		lookups.n -= 1
		local ok, result = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if ok and typeof(result) == "string" then
			stats.names += 1
			nameCache:Put(userId, result)
			return result
		end
		stats.nameFailures += 1
		nameCache:Fail(userId)
	end
	return cached or ""
end

local function serverTop(spec: Spec): { LeaderboardRules.RawRow }
	local values: { [number]: number } = {}
	for userId in present do
		local perUser = tracks[userId]
		local track = if perUser then perUser[spec.category] else nil
		if track ~= nil and track.value ~= nil then
			values[userId] = track.value
		end
	end
	return LeaderboardRules.SortTop(values, spec.ascending, Leaderboards.TopSize)
end

local function buildUpdate(
	category: Category,
	rows: { LeaderboardRules.RawRow },
	scope: Scope,
	lookups: { n: number }
): Update
	local entries: { Entry } = {}
	for index, row in rows do
		table.insert(entries, {
			userId = row.userId,
			name = resolveName(row.userId, lookups),
			value = row.value,
			rank = index,
		})
	end
	return { category = category, entries = entries, at = os.time(), scope = scope }
end

local function push(player: Player?)
	if not LeaderboardService.IsEnabled() then
		return
	end
	for _, spec in SPECS do
		local update = snapshots[spec.category]
		if update ~= nil then
			if player ~= nil then
				Net.FireClient(Network.Names.LeaderboardUpdate, player, update)
			else
				Net.FireAllClients(Network.Names.LeaderboardUpdate, update)
			end
		end
	end
end

local function readBody()
	local lookups = { n = Leaderboards.MaxNameLookupsPerRead }
	local current = getBackend()
	for _, spec in SPECS do
		local update: Update? = nil
		if current ~= nil then
			local ok, page, reason = current.top(spec.category, spec.ascending, Leaderboards.TopSize)
			if ok then
				stats.reads += 1
				local rows = LeaderboardRules.ParsePage(page, Leaderboards.TopSize)
				update = buildUpdate(spec.category, rows, current.scope, lookups)
			else
				stats.readFailures += 1
				stats.lastError = reason or "?"
			end
		end
		if update == nil then
			local previous = snapshots[spec.category]
			if previous == nil or previous.scope == "Server" then
				update = buildUpdate(spec.category, serverTop(spec), "Server", lookups)
			end
		end
		if update ~= nil then
			snapshots[spec.category] = update
		end
	end
	stats.lastReadAt = os.time()
end

local function readAll()
	if reading then
		return
	end
	reading = true
	local ok, err = pcall(readBody)
	reading = false
	if not ok then
		stats.readFailures += 1
		stats.lastError = tostring(err)
		warn(`[Leaderboard] Lecture interrompue : {err}`)
	end
	push(nil)
end

-- ===== Joueurs =====

local function setAttribute(player: Player)
	player:SetAttribute(PATTR.LeaderboardsOn, if LeaderboardService.IsEnabled() then true else nil)
end

local function onProfileLoaded(player: Player)
	present[player.UserId] = player
	departed[player.UserId] = nil
	setAttribute(player)
	if not LeaderboardService.IsEnabled() then
		return
	end
	sample(player)
	-- Dernier top en mémoire seulement : rien n'attend le réseau à la connexion.
	task.defer(push, player)
end

local function onPlayerRemoving(player: Player)
	local userId = player.UserId
	if present[userId] == player then
		present[userId] = nil
	end
	if not LeaderboardService.IsEnabled() or tracks[userId] == nil then
		tracks[userId] = nil
		return
	end
	-- Dernier relevé si le profil est encore là (sinon le relevé de moins de SampleSeconds sert).
	sample(player)
	departed[userId] = os.clock()
	requestFlush(false)
end

local function onClose()
	stopping = true
	if not LeaderboardService.IsEnabled() or getBackend() == nil then
		return
	end
	writeDeadline = os.clock() + Leaderboards.CloseBudgetSeconds
	for _, player in Players:GetPlayers() do
		sample(player)
		departed[player.UserId] = departed[player.UserId] or os.clock()
	end
	requestFlush(true)
	while (writing or flushRequested) and os.clock() < (writeDeadline :: number) do
		task.wait(CLOSE_POLL_SECONDS)
	end
end

-- Allume / éteint (drapeau de la Config ou commande de test) : attributs, relevé, lecture immédiate.
local function applyEnabled()
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) ~= nil then
			present[player.UserId] = player
		end
		setAttribute(player)
	end
	if LeaderboardService.IsEnabled() then
		sampleAll()
		task.spawn(readAll)
	end
end

-- ===== API =====

function LeaderboardService.GetSnapshot(category: Category): Update?
	return snapshots[category]
end

function LeaderboardService.GetDebugState(player: Player?): { [string]: any }
	local state: { [string]: any } = {
		enabled = LeaderboardService.IsEnabled(),
		enabledByConfig = enabledByConfig,
		debugOn = debugOn,
		storeKind = PlayerDataService.GetStoreKind(),
		backend = if backend then backend.label else "aucun",
		scope = if backend then backend.scope else "Server",
		writing = writing,
		reading = reading,
		stats = table.clone(stats),
		departedPending = 0,
		names = nameCache:Count(),
		tops = {},
	}
	for _ in departed do
		state.departedPending += 1
	end
	for _, spec in SPECS do
		local update = snapshots[spec.category]
		if update ~= nil then
			local rows = {}
			for _, entry in update.entries do
				table.insert(rows, `{entry.rank}. {entry.name} ({entry.userId}) = {entry.value}`)
			end
			state.tops[spec.category] = { scope = update.scope, at = update.at, rows = rows }
		end
	end
	if player ~= nil then
		local perUser = tracks[player.UserId]
		local mine = {}
		for _, spec in SPECS do
			local track = if perUser then perUser[spec.category] else nil
			mine[spec.category] = if track
				then {
					value = track.value,
					written = track.written,
					sinceWrite = if track.writtenAt > -math.huge then os.clock() - track.writtenAt else nil,
				}
				else nil
		end
		state.player = player.Name
		state.tracks = mine
	end
	return state
end

LeaderboardService.Help = table.freeze({
	'D:Invoke("LeaderboardsOn", on?)           -> classements allumés pour la session (Studio + store _DEV ou mémoire)',
	'D:Invoke("Leaderboards", cible?)          -> état : store, portée, compteurs, tops en mémoire, relevés du joueur',
	'D:Invoke("LeaderboardsWrite")             -> relevé puis écriture SANS attendre l\'intervalle (meilleur score seulement)',
	'D:Invoke("LeaderboardsRead")              -> lecture du top de chaque catégorie puis envoi aux clients',
})

local function waitIdle(isBusy: () -> boolean, seconds: number)
	local deadline = os.clock() + seconds
	while isBusy() and os.clock() < deadline do
		task.wait(CLOSE_POLL_SECONDS)
	end
end

function LeaderboardService.RegisterDebug(
	commands: { [string]: (...unknown) -> Reply },
	resolvePlayer: (unknown) -> Player?,
	_noPlayer: (unknown) -> Reply
)
	local refused = "Studio + store _DEV ou mémoire seulement"
	commands.LeaderboardsOn = function(on: unknown): Reply
		if not debugAllowed() then
			return { ok = false, error = refused }
		end
		debugOn = on ~= false
		applyEnabled()
		return { ok = true, enabled = LeaderboardService.IsEnabled() }
	end
	commands.Leaderboards = function(target: unknown): Reply
		local state = LeaderboardService.GetDebugState(resolvePlayer(target))
		state.ok = true
		return state
	end
	commands.LeaderboardsWrite = function(): Reply
		if not debugAllowed() or not LeaderboardService.IsEnabled() then
			return { ok = false, error = `{refused}, classements allumés (LeaderboardsOn)` }
		end
		if getBackend() == nil then
			return { ok = false, error = "aucun store (genre None)" }
		end
		sampleAll()
		requestFlush(true)
		waitIdle(function()
			return writing or flushRequested
		end, 30)
		local state = LeaderboardService.GetDebugState(nil)
		state.ok = true
		return state
	end
	commands.LeaderboardsRead = function(): Reply
		if not debugAllowed() or not LeaderboardService.IsEnabled() then
			return { ok = false, error = `{refused}, classements allumés (LeaderboardsOn)` }
		end
		waitIdle(function()
			return reading
		end, 30)
		readAll()
		local state = LeaderboardService.GetDebugState(nil)
		state.ok = true
		return state
	end
end

function LeaderboardService.Init()
	enabledByConfig = LiveChecks.Enabled("Leaderboards")
end

function LeaderboardService.Start()
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		onProfileLoaded(player)
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	game:BindToClose(onClose)
	-- Joueurs déjà chargés avant ce Start.
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) ~= nil then
			onProfileLoaded(player)
		end
	end

	task.spawn(function()
		local nextWriteAt = os.clock() + Leaderboards.WriteIntervalSeconds
		local nextReadAt = os.clock() + Leaderboards.FirstReadDelaySeconds
		local wasEnabled = LeaderboardService.IsEnabled()
		while not stopping do
			task.wait(Leaderboards.SampleSeconds)
			local enabled = LeaderboardService.IsEnabled()
			if enabled and not wasEnabled then
				nextReadAt = os.clock()
			end
			wasEnabled = enabled
			if enabled and not stopping then
				sampleAll()
				local now = os.clock()
				if now >= nextWriteAt then
					nextWriteAt = now + Leaderboards.WriteIntervalSeconds
					if getBackend() ~= nil then
						requestFlush(false)
					end
				end
				if now >= nextReadAt then
					nextReadAt = now + Leaderboards.ReadIntervalSeconds
					task.spawn(readAll)
				end
			end
		end
	end)
end

return LeaderboardService
