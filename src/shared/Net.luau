--!strict
-- Net : seul point d'accès aux Remotes (création serveur depuis Types/Network, récupération client,
-- rate limit + validation obligatoires côté serveur). Propriétaire : lead-luau-developer.
--
-- Serveur : Net.CreateRemotes() (appelé par main.server avant Init), puis
--   Net.OnServerEvent(name, validate, handler) / Net.OnServerInvoke(name, validate, handler)
--   Net.FireClient(name, player, ...) / Net.FireAllClients(name, ...)
-- Client  : Net.FireServer(name, ...) / Net.InvokeServer(name, ...) / Net.OnClientEvent(name, handler)
-- Pas d'InvokeClient : les RemoteFunction ne vont que du client vers le serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Network = require(script.Parent.Types.Network)
local RateLimiter = require(script.Parent.Utilities.RateLimiter)

type RemoteSpec = Network.RemoteSpec
-- Validation des arguments bruts reçus du client (utiliser Guard). Doit renvoyer true pour accepter.
export type Validator = (...unknown) -> boolean

local FOLDER_NAME = "Remotes"
local CLIENT_WAIT_TIMEOUT = 10

local IS_SERVER = RunService:IsServer()

local Net = {}

local folder: Folder? = nil
local remotes: { [string]: Instance } = {}
local limiters: { [string]: RateLimiter.RateLimiter } = {}
local rejections: { [string]: number } = {}

local function getSpec(name: string): RemoteSpec
	local spec = Network.Remotes[name]
	if spec == nil then
		error(`[Net] Remote inconnue du catalogue : {name}`, 3)
	end
	return spec
end

local function getRemote(name: string): Instance
	local cached = remotes[name]
	if cached then
		return cached
	end
	getSpec(name)
	if IS_SERVER then
		error(`[Net] Remote {name} non créée : appeler Net.CreateRemotes() d'abord`, 3)
	end
	if folder == nil then
		folder = ReplicatedStorage:WaitForChild(FOLDER_NAME, CLIENT_WAIT_TIMEOUT) :: Folder?
		if folder == nil then
			error(`[Net] Dossier {FOLDER_NAME} introuvable après {CLIENT_WAIT_TIMEOUT}s`, 3)
		end
	end
	local remote = (folder :: Folder):WaitForChild(name, CLIENT_WAIT_TIMEOUT)
	if remote == nil then
		error(`[Net] Remote {name} introuvable après {CLIENT_WAIT_TIMEOUT}s`, 3)
	end
	remotes[name] = remote
	return remote
end

local function assertDirection(spec: RemoteSpec, name: string, wanted: "ToServer" | "ToClient")
	if spec.direction ~= wanted and spec.direction ~= "Both" then
		error(`[Net] {name} est déclarée {spec.direction}, usage {wanted} interdit`, 3)
	end
end

-- Rejet silencieux côté client, compteur côté serveur (lisible via Net.GetRejections()).
local function reject(name: string, player: Player, reason: string)
	local key = `{name}:{reason}`
	rejections[key] = (rejections[key] or 0) + 1
	if rejections[key] == 1 then
		warn(`[Net] Premier rejet {reason} sur {name} (joueur {player.UserId})`)
	end
end

-- Contrôle commun à tout appel entrant : rate limit puis validation des arguments.
local function admit(name: string, player: Player, validate: Validator, ...: unknown): boolean
	if not limiters[name]:Consume(player, name) then
		reject(name, player, "rate")
		return false
	end
	local ok, valid = pcall(validate, ...)
	if not ok or valid ~= true then
		reject(name, player, "invalid")
		return false
	end
	return true
end

-- ===== Serveur =====

function Net.CreateRemotes()
	assert(IS_SERVER, "[Net] CreateRemotes est réservé au serveur")
	assert(folder == nil, "[Net] CreateRemotes déjà appelé")
	local newFolder = Instance.new("Folder")
	newFolder.Name = FOLDER_NAME
	for name, spec in Network.Remotes do
		if spec.kind == "RemoteFunction" and spec.direction ~= "ToServer" then
			error(`[Net] {name} : une RemoteFunction doit être ToServer (pas d'InvokeClient)`)
		end
		if spec.direction ~= "ToClient" then
			local limit = spec.rateLimit or Network.DefaultRateLimit
			limiters[name] = RateLimiter.new(limit.capacity, limit.refillPerSecond)
		end
		local remote: Instance
		if spec.kind == "RemoteFunction" then
			remote = Instance.new("RemoteFunction")
		elseif spec.kind == "UnreliableRemoteEvent" then
			remote = Instance.new("UnreliableRemoteEvent")
		else
			remote = Instance.new("RemoteEvent")
		end
		remote.Name = name
		remote.Parent = newFolder
		remotes[name] = remote
	end
	newFolder.Parent = ReplicatedStorage
	folder = newFolder

	Players.PlayerRemoving:Connect(function(player)
		for _, limiter in limiters do
			limiter:Clear(player)
		end
	end)
end

function Net.OnServerEvent(name: string, validate: Validator, handler: (Player, ...unknown) -> ()): RBXScriptConnection
	local spec = getSpec(name)
	assertDirection(spec, name, "ToServer")
	local remote = getRemote(name)
	local function onEvent(player: Player, ...: unknown)
		if admit(name, player, validate, ...) then
			handler(player, ...)
		end
	end
	if spec.kind == "UnreliableRemoteEvent" then
		return (remote :: UnreliableRemoteEvent).OnServerEvent:Connect(onEvent)
	end
	assert(spec.kind == "RemoteEvent", `[Net] {name} n'est pas un événement`)
	return (remote :: RemoteEvent).OnServerEvent:Connect(onEvent)
end

-- Le handler renvoie la réponse. Une erreur du handler est journalisée et le client reçoit nil
-- (aucun détail interne ne fuit). Un appel rejeté renvoie aussi nil.
function Net.OnServerInvoke(name: string, validate: Validator, handler: (Player, ...unknown) -> unknown)
	local spec = getSpec(name)
	assert(spec.kind == "RemoteFunction", `[Net] {name} n'est pas une RemoteFunction`)
	local remote = getRemote(name) :: RemoteFunction
	remote.OnServerInvoke = function(player: Player, ...: unknown): unknown
		if not admit(name, player, validate, ...) then
			return nil
		end
		local ok, result = pcall(handler, player, ...)
		if not ok then
			warn(`[Net] Erreur handler {name} : {result}`)
			return nil
		end
		return result
	end
end

function Net.FireClient(name: string, player: Player, ...: unknown)
	local spec = getSpec(name)
	assertDirection(spec, name, "ToClient")
	local remote = getRemote(name)
	if spec.kind == "UnreliableRemoteEvent" then
		(remote :: UnreliableRemoteEvent):FireClient(player, ...)
	else
		(remote :: RemoteEvent):FireClient(player, ...)
	end
end

function Net.FireAllClients(name: string, ...: unknown)
	local spec = getSpec(name)
	assertDirection(spec, name, "ToClient")
	local remote = getRemote(name)
	if spec.kind == "UnreliableRemoteEvent" then
		(remote :: UnreliableRemoteEvent):FireAllClients(...)
	else
		(remote :: RemoteEvent):FireAllClients(...)
	end
end

-- Copie des compteurs de rejet "<remote>:<raison>" (rate | invalid) pour diagnostic / anti-abus.
function Net.GetRejections(): { [string]: number }
	return table.clone(rejections)
end

-- ===== Client =====

function Net.FireServer(name: string, ...: unknown)
	local spec = getSpec(name)
	assertDirection(spec, name, "ToServer")
	local remote = getRemote(name)
	if spec.kind == "UnreliableRemoteEvent" then
		(remote :: UnreliableRemoteEvent):FireServer(...)
	else
		(remote :: RemoteEvent):FireServer(...)
	end
end

function Net.InvokeServer(name: string, ...: unknown): unknown
	local spec = getSpec(name)
	assert(spec.kind == "RemoteFunction", `[Net] {name} n'est pas une RemoteFunction`)
	return (getRemote(name) :: RemoteFunction):InvokeServer(...)
end

function Net.OnClientEvent(name: string, handler: (...unknown) -> ()): RBXScriptConnection
	local spec = getSpec(name)
	assertDirection(spec, name, "ToClient")
	local remote = getRemote(name)
	if spec.kind == "UnreliableRemoteEvent" then
		return (remote :: UnreliableRemoteEvent).OnClientEvent:Connect(handler)
	end
	return (remote :: RemoteEvent).OnClientEvent:Connect(handler)
end

return Net
