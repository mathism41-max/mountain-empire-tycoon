--!strict
-- SerialService : attribue les numéros de série des objets en diamant givré (compteur global par objet, UpdateAsync) et rattrape les « n° en attente » à la connexion. Propriétaire : lead-luau-developer.
-- Collection v6, point 4 (ECONOMIE_BOUTIQUE_V2 §17). Règles pures : Utilities/SerialRules (tests : SerialRules.spec).
--
-- Fonctionnement :
-- - ChestService (à venir) inscrit un diamant à 0 (« n° en attente », Utilities/ChestRules.Apply), puis appelle
--   SerialService.Request(player, itemId). Le numéro est pris dans le store des compteurs (UpdateAsync, clé
--   SerialRules.Key(itemId)), puis écrit dans profile.Data.collection.diamonds[itemId] (seul propriétaire de ce
--   passage 0 -> numéro), suivi de MarkDirty.
-- - Compteur injoignable (budget, réseau, compteur illisible) : le diamant RESTE en attente (jamais retiré) ; nouvel
--   essai toutes les RETRY_SECONDS tant que le joueur est là, et au prochain chargement du profil.
-- - Jamais en double, jamais perdu : voir Utilities/SerialRules (réservation par joueur gardée dans la clé).
-- - Store (Config.Deployment.SerialStoreName) choisi d'après PlayerDataService.GetStoreKind() : "Dev" -> suffixé
--   "_DEV" ; "Production" -> sans suffixe ; "Memory" -> compteurs en mémoire (Studio sans API) ; "None" -> aucun.
-- - Éteint tant que Config/Features.Chests est faux : aucune lecture ni écriture (aucun diamant n'existe alors).
-- - Aucune Remote : le client lit le numéro dans sa collection (0 = afficher « n° en attente »).
--
-- API publique :
--   SerialService.Request(player, itemId)              -- demande le numéro d'un diamant en attente (sans yield)
--   SerialService.IsPending(player, itemId): boolean   -- diamant possédé dont le numéro n'est pas encore attribué

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Deployment = require(Shared.Config.Deployment)
local Features = require(Shared.Config.Features)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SerialRules = require(Shared.Utilities.SerialRules)

type Backend = {
	-- Renvoie le numéro réservé (0 si aucun : compteur illisible, épuisé, ou erreur).
	claim: (itemId: string, userId: number) -> number,
}

local RETRY_SECONDS = 60
local ATTEMPT_GAP_SECONDS = 7 -- UpdateAsync : une écriture par clé toutes les 6 s au plus
local BUDGET_WAIT_MAX = 10

local SerialService = {}

local backend: Backend? = nil
local busy: { [Player]: boolean } = {}
local queued: { [Player]: { [string]: boolean } } = {}

-- Compteurs en mémoire (Studio sans accès aux API) : même transformation que le DataStore.
local function memoryBackend(): Backend
	local records: { [string]: any } = {}
	return {
		claim = function(itemId: string, userId: number): number
			local key = SerialRules.Key(itemId)
			local record, serial = SerialRules.Claim(records[key], userId)
			if record ~= nil then
				records[key] = record
			end
			return serial
		end,
	}
end

local function dataStoreBackend(store: DataStore): Backend
	return {
		claim = function(itemId: string, userId: number): number
			local waited = 0
			while
				DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync) <= 0
				and waited < BUDGET_WAIT_MAX
			do
				waited += task.wait(1)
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
				warn(`[Serial] Compteur {itemId} injoignable, numéro gardé en attente : {err}`)
				return 0
			end
			if serial == 0 then
				warn(`[Serial] Compteur {itemId} illisible ou épuisé : numéro gardé en attente (aucune écriture)`)
			end
			return serial
		end,
	}
end

local function resolveBackend(): Backend?
	local kind = PlayerDataService.GetStoreKind()
	if kind == "None" then
		return nil
	elseif kind == "Memory" then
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
	print(`[Serial] Compteurs : {name}`)
	return dataStoreBackend(result)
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
	while true do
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
			local serial = current.claim(itemId, player.UserId)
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
			end
			task.wait(ATTEMPT_GAP_SECONDS)
		end
	end
	busy[player] = nil
end

-- Demande le numéro d'un diamant en attente (sans yield). Sans effet si Features.Chests est éteint.
function SerialService.Request(player: Player, itemId: string)
	if not Features.Chests or backend == nil or not SerialService.IsPending(player, itemId) then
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

function SerialService.Init() end

function SerialService.Start()
	if not Features.Chests then
		return
	end
	backend = resolveBackend()
	if backend == nil then
		return
	end
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		requestPending(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		queued[player] = nil
		busy[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		requestPending(player)
	end
	task.spawn(function()
		while true do
			task.wait(RETRY_SECONDS)
			for _, player in Players:GetPlayers() do
				requestPending(player)
			end
		end
	end)
end

return SerialService
