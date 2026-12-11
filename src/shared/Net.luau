--!strict
-- Net : seul point d'accès aux Remotes (création serveur depuis Types/Network, récupération client,
-- rate limit + validation obligatoires côté serveur). Propriétaire : lead-luau-developer.
--
-- Serveur : Net.CreateRemotes() (appelé par main.server avant Init), puis
--   Net.OnServerEvent(name, validate, handler, onRateLimited?) / Net.OnServerInvoke(name, validate, handler)
--     onRateLimited(player) (facultatif, QA achat de coffres m-A) : appelé quand le SEAU rejette un appel, pour
--     répondre au client (ex. ActionResult "Busy") au lieu de le laisser attendre ; borné par un 2e seau par joueur
--     (REPLY_CAPACITY, REPLY_REFILL) ; jamais appelé pour des arguments invalides (rejet silencieux).
--   Net.FireClient(name, player, ...) / Net.FireAllClients(name, ...)
--   Net.DebugDispatch(name, player, ...) : Studio seulement, rejoue un appel client sur la chaîne réelle
-- Client  : Net.FireServer(name, ...) / Net.InvokeServer(name, ...) / Net.OnClientEvent(name, handler)
-- Pas d'InvokeClient : les RemoteFunction ne vont que du client vers le serveur.
-- SEC-03 (audit anti-triche du 2026-12-11) : les rejets "rate", "invalid" et "direction" sont aussi comptés PAR JOUEUR
-- (Utilities/FloodGuard, fenêtre Limits.FloodWindowSeconds) ; au-delà de Limits.FloodRejectThreshold, le joueur est
-- expulsé avec un message et une ligne de journal donne son UserId. Les erreurs de handler ("error") ne comptent jamais
-- (faute du serveur) et figurent TOUJOURS dans le bilan périodique. Net.GetFloodKicks() : expulsions (diagnostic).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FloodGuard = require(script.Parent.Utilities.FloodGuard)
local Limits = require(script.Parent.Config.Limits)
local Network = require(script.Parent.Types.Network)
local RateLimiter = require(script.Parent.Utilities.RateLimiter)

type RemoteSpec = Network.RemoteSpec
-- Validation des arguments bruts reçus du client (utiliser Guard). Doit renvoyer true pour accepter.
export type Validator = (...unknown) -> boolean

local FOLDER_NAME = "Remotes"
local CLIENT_WAIT_TIMEOUT = 10
local REJECTION_SUMMARY_SECONDS = 600
-- m-A (QA achat de coffres) : réponses aux appels rejetés par le seau, par joueur et par Remote. Un client honnête
-- n'atteint jamais le seau ; un client qui inonde la Remote ne reçoit pas une réponse par appel.
local REPLY_CAPACITY = 2
local REPLY_REFILL = 0.5
-- SEC-03 : message montré au joueur expulsé pour inondation (aucun détail technique).
local FLOOD_KICK_MESSAGE = "Trop de demandes envoyées au serveur. Reconnecte-toi pour reprendre ta partie."
-- SEC-03 : nombre maximal de clés hors ":error" dans le bilan périodique.
local SUMMARY_TOP = 8

local IS_SERVER = RunService:IsServer()

local Net = {}

local folder: Folder? = nil
local remotes: { [string]: Instance } = {}
local limiters: { [string]: RateLimiter.RateLimiter } = {}
local rejections: { [string]: number } = {}
-- Seau des réponses aux rejets "rate" (Net.OnServerEvent, onRateLimited), créé au premier usage.
local replyLimiter: RateLimiter.RateLimiter? = nil
-- SEC-03 : rejets par joueur (créé par CreateRemotes, serveur seulement) et expulsions faites.
local floodGuard: FloodGuard.FloodGuard? = nil
local floodKicks = 0
-- Chaîne complète (rate limit + validation + handler) de chaque Remote ToServer, pour Net.DebugDispatch (Studio).
local dispatchers: { [string]: (Player, ...unknown) -> (boolean, string?) } = {}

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
-- SEC-03 : un rejet "error" (erreur du handler) n'est jamais compté contre le joueur.
local function reject(name: string, player: Player, reason: string)
	local key = `{name}:{reason}`
	rejections[key] = (rejections[key] or 0) + 1
	if rejections[key] == 1 then
		warn(`[Net] Premier rejet {reason} sur {name} (joueur {player.UserId})`)
	end
	local guard = floodGuard
	if guard == nil or reason == "error" then
		return
	end
	if guard:Note(player, os.clock()) then
		floodKicks += 1
		warn(
			`[Net] Inondation : joueur {player.UserId} expulsé, plus de {Limits.FloodRejectThreshold} rejets en `
				.. `{Limits.FloodWindowSeconds} s (dernier : {key})`
		)
		local ok, err = pcall(function()
			player:Kick(FLOOD_KICK_MESSAGE)
		end)
		if not ok then
			warn(`[Net] Expulsion de {player.UserId} impossible : {err}`)
		end
	end
end

-- Contrôle commun à tout appel entrant : rate limit puis validation des arguments.
-- Renvoie (admis, raison du rejet "rate" | "invalid").
local function admit(name: string, player: Player, validate: Validator, ...: unknown): (boolean, string?)
	if not limiters[name]:Consume(player, name) then
		reject(name, player, "rate")
		return false, "rate"
	end
	local ok, valid = pcall(validate, ...)
	if not ok or valid ~= true then
		reject(name, player, "invalid")
		return false, "invalid"
	end
	return true, nil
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
		-- J1-05 : un événement ToClient n'a pas de handler serveur. Sans écouteur, les FireServer d'un client
		-- s'accumuleraient en file (avertissements Roblox). Puits : appel ignoré et compté ("direction"), sans
		-- journal par appel (reject ne journalise que le premier rejet de chaque clé).
		if spec.direction == "ToClient" then
			local function sink(player: Player)
				reject(name, player, "direction")
			end
			if spec.kind == "UnreliableRemoteEvent" then
				(remote :: UnreliableRemoteEvent).OnServerEvent:Connect(sink)
			else
				(remote :: RemoteEvent).OnServerEvent:Connect(sink)
			end
		end
	end
	newFolder.Parent = ReplicatedStorage
	folder = newFolder
	floodGuard = FloodGuard.new(Limits.FloodRejectThreshold, Limits.FloodWindowSeconds)

	Players.PlayerRemoving:Connect(function(player)
		for _, limiter in limiters do
			limiter:Clear(player)
		end
		if replyLimiter ~= nil then
			replyLimiter:Clear(player)
		end
		if floodGuard ~= nil then
			floodGuard:Clear(player)
		end
	end)

	-- m7 (audit QA du 2026-12-10) : bilan agrégé des rejets, UNE ligne par serveur toutes les
	-- REJECTION_SUMMARY_SECONDS, seulement s'il y a eu de nouveaux rejets (les 8 clés les plus fréquentes). Visible dans
	-- la console serveur du jeu publié : abus repérables après le lancement sans inonder la sortie. SEC-03 : TOUTES les
	-- clés ":error" y figurent en plus des 8 (FloodGuard.SummaryParts), avec le nombre d'expulsions pour inondation.
	task.spawn(function()
		local seen: { [string]: number } = {}
		local seenKicks = 0
		while true do
			task.wait(REJECTION_SUMMARY_SECONDS)
			local fresh: { FloodGuard.SummaryEntry } = {}
			local total = 0
			for key, value in rejections do
				local delta = value - (seen[key] or 0)
				seen[key] = value
				if delta > 0 then
					total += delta
					table.insert(fresh, { key = key, delta = delta })
				end
			end
			local kicks = floodKicks - seenKicks
			seenKicks = floodKicks
			if total > 0 then
				local parts = FloodGuard.SummaryParts(fresh, SUMMARY_TOP)
				local kickText = if kicks > 0 then `, {kicks} expulsion(s) pour inondation` else ""
				warn(
					`[Net] Rejets des {REJECTION_SUMMARY_SECONDS // 60} dernières min : {total} `
						.. `({#Players:GetPlayers()} joueurs{kickText}) : {table.concat(parts, ", ")}`
				)
			end
		end
	end)
end

-- J1-08 : erreur d'un handler (OnServerEvent / OnServerInvoke). Comptée comme rejet "error" ; trace complète
-- à CHAQUE erreur en Studio (rien n'est masqué pendant le développement), à la première erreur de chaque
-- Remote seulement hors Studio (pas d'inondation de la sortie). Le client ne reçoit aucun détail.
local IS_STUDIO = RunService:IsStudio()
local handlerErrorWarned: { [string]: boolean } = {}

local function onHandlerError(name: string, player: Player, trace: unknown)
	reject(name, player, "error")
	if IS_STUDIO or not handlerErrorWarned[name] then
		handlerErrorWarned[name] = true
		local suffix = if IS_STUDIO then "" else " (erreurs suivantes de cette Remote : comptées seulement)"
		warn(`[Net] Erreur handler {name} (joueur {player.UserId}){suffix} : {trace}`)
	end
end

-- Gestionnaire d'erreur de xpcall : message + pile d'appels (ne yield pas).
local function withTraceback(err: unknown): string
	return debug.traceback(tostring(err), 2)
end

-- Réponse à un appel rejeté par le seau (m-A) : bornée par replyLimiter, erreur du rappel comptée comme "error".
local function replyRateLimited(name: string, player: Player, onRateLimited: (Player) -> ())
	local limiter = replyLimiter
	if limiter == nil then
		limiter = RateLimiter.new(REPLY_CAPACITY, REPLY_REFILL)
		replyLimiter = limiter
	end
	if not (limiter :: RateLimiter.RateLimiter):Consume(player, name) then
		return
	end
	local ok, trace = xpcall(onRateLimited, withTraceback, player)
	if not ok then
		onHandlerError(name, player, trace)
	end
end

function Net.OnServerEvent(
	name: string,
	validate: Validator,
	handler: (Player, ...unknown) -> (),
	onRateLimited: ((Player) -> ())?
): RBXScriptConnection
	local spec = getSpec(name)
	assertDirection(spec, name, "ToServer")
	local remote = getRemote(name)
	-- Renvoie (admis et exécuté sans erreur, raison : "rate" | "invalid" | "error").
	local function onEvent(player: Player, ...: unknown): (boolean, string?)
		local admitted, reason = admit(name, player, validate, ...)
		if not admitted then
			if reason == "rate" and onRateLimited ~= nil then
				replyRateLimited(name, player, onRateLimited)
			end
			return false, reason
		end
		local ok, trace = xpcall(handler, withTraceback, player, ...)
		if not ok then
			onHandlerError(name, player, trace)
			return false, "error"
		end
		return true, nil
	end
	if dispatchers[name] ~= nil then
		warn(`[Net] Second handler serveur pour {name} : DebugDispatch n'appellera que le dernier`)
	end
	dispatchers[name] = onEvent
	if spec.kind == "UnreliableRemoteEvent" then
		return (remote :: UnreliableRemoteEvent).OnServerEvent:Connect(onEvent)
	end
	assert(spec.kind == "RemoteEvent", `[Net] {name} n'est pas un événement`)
	return (remote :: RemoteEvent).OnServerEvent:Connect(onEvent)
end

-- Le handler renvoie la réponse. Une erreur du handler est comptée et journalisée (onHandlerError) et le client
-- reçoit nil (aucun détail interne ne fuit). Un appel rejeté renvoie aussi nil.
function Net.OnServerInvoke(name: string, validate: Validator, handler: (Player, ...unknown) -> unknown)
	local spec = getSpec(name)
	assert(spec.kind == "RemoteFunction", `[Net] {name} n'est pas une RemoteFunction`)
	local remote = getRemote(name) :: RemoteFunction
	remote.OnServerInvoke = function(player: Player, ...: unknown): unknown
		if not admit(name, player, validate, ...) then
			return nil
		end
		local ok, result = xpcall(handler, withTraceback, player, ...)
		if not ok then
			onHandlerError(name, player, result)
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

-- Copie des compteurs de rejet "<remote>:<raison>" pour diagnostic / anti-abus. Raisons : "rate" (débit),
-- "invalid" (arguments), "error" (erreur du handler, J1-08), "direction" (FireServer sur une Remote ToClient, J1-05).
function Net.GetRejections(): { [string]: number }
	return table.clone(rejections)
end

-- SEC-03 : expulsions pour inondation depuis le démarrage du serveur (diagnostic).
function Net.GetFloodKicks(): number
	return floodKicks
end

-- STUDIO SEULEMENT (outil de playtest, DebugService) : rejoue un appel client sur la chaîne serveur réelle
-- (même seau de débit, même validation, même handler), comme si `player` avait appelé FireServer.
-- Différence connue : les arguments ne passent pas par la sérialisation réseau de Roblox.
-- Renvoie (admis et exécuté sans erreur, raison : "rate" | "invalid" | "error" | "noHandler").
function Net.DebugDispatch(name: string, player: Player, ...: unknown): (boolean, string?)
	assert(IS_SERVER and RunService:IsStudio(), "[Net] DebugDispatch est réservé au serveur dans Studio")
	getSpec(name)
	local dispatch = dispatchers[name]
	if dispatch == nil then
		return false, "noHandler"
	end
	return dispatch(player, ...)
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
