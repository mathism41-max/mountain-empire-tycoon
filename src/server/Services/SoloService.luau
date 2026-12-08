--!strict
-- SoloService : « Jouer seul » et retour sur un serveur public (lot V1-5, D1, DEC-066 ; CONTENU_V1 §3.8) : téléportation du joueur vers un serveur RÉSERVÉ du même jeu (ReserveServer + TeleportAsync), ou vers un serveur public. Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review ; Utilities/SoloRules) :
-- - Remotes SoloPlay et PublicJoin déjà déclarées (Types/Network : aucun argument, seau 1 demande par minute) ; aucune
--   donnée du client : destination, code du serveur réservé et options viennent du SERVEUR. Un joueur ne téléporte que
--   LUI-MÊME (jamais d'autre joueur, jamais de place choisie par le client : game.PlaceId).
-- - Contrôles serveur (SoloRules.Check) en plus du seau : pas dans Studio ("Studio", refus lisible), place publiée,
--   profil chargé, pas déjà sur ce genre de serveur, une seule demande en cours par joueur ("Busy"), 60 s entre deux
--   demandes acceptées ("Cooldown"). Rien n'est lu ni écrit dans le profil avant que ces contrôles passent.
-- - Ordre (« état avant départ ») : ReserveServer (rien à défaire s'il échoue) ; OfflineService.MarkTeleport(player)
--   (le prochain chargement ne verra pas une absence : aucun gain hors ligne, CONTENU_V1 §3.7) ; sauvegarde de départ
--   PlayerDataService.SaveAsync (verrou gardé ; échec = on ne part pas) ; TeleportAsync sous pcall. Échec à n'importe
--   quelle étape, TeleportService.TeleportInitFailed ou aucune arrivée en TimeoutSeconds : OfflineService.ClearTeleport,
--   sauvegarde demandée, ActionResult { ok = false, reason }. Le verrou de session est libéré au départ (PlayerRemoving
--   de PlayerDataService + MessagingService « Released ») : l'autre serveur charge la MÊME sauvegarde.
-- - Aucune économie : mêmes prix, mêmes boosts (leur fin est un horodatage absolu, le temps restant est gardé), cadeau
--   du jour et chocolat d'Émile déjà notés dans le profil (aucun doublon). Pas de Robux, pas de créneau payant (D11).
-- - Limite connue : si le joueur quitte lui-même entre MarkTeleport et TeleportAsync (quelques secondes), son prochain
--   chargement ne verse pas de gain hors ligne une fois (l'indicateur est consommé à la 1re session suivante).
--
-- API publique (serveur) :
--   SoloService.GetDebugState(player): { [string]: any }     -- MET_Debug "Solo"
-- Remotes : SoloPlay, PublicJoin (réponse : ActionResult { action, ok, error?, reason? } ; ok = true et reason =
-- "Starting" à l'acceptation, puis le joueur quitte le serveur ; ok = false plus tard si le départ échoue).
-- Attribut Player : ServerKind ("Public" | "Solo").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage.Shared
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local ClientContract = require(Shared.Types.ClientContract)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local SoloRules = require(Shared.Utilities.SoloRules)

local OfflineService = require(script.Parent.OfflineService)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Kind = SoloRules.Kind
type Reason = SoloRules.Reason

local PATTR = ClientContract.PlayerAttributes
local IS_STUDIO = RunService:IsStudio()
local ACTION_OF: { [string]: string } = { Solo = "SoloPlay", Public = "PublicJoin" }

-- Demande en cours d'un joueur : genre, instant, drapeau « MarkTeleport posé », jeton (anti-course du délai).
type Pending = { kind: Kind, startedAt: number, marked: boolean, token: number }

local SoloService = {}

local pending: { [Player]: Pending } = {}
local lastAccepted: { [Player]: number } = {} -- os.clock() de la dernière demande ACCEPTÉE
local lastOutcome: { [Player]: string } = {} -- diagnostic : dernière issue (« Starting », raison d'échec)
local nextToken = 0

-- ===== Outils =====

local function sendResult(player: Player, kind: Kind, ok: boolean, reason: string?, errorCode: string?)
	Net.FireClient(Network.Names.ActionResult, player, {
		action = ACTION_OF[kind],
		ok = ok,
		error = errorCode,
		reason = reason,
	})
end

local function contextOf(player: Player): SoloRules.Context
	local last = lastAccepted[player]
	return {
		isStudio = IS_STUDIO,
		placeId = game.PlaceId,
		privateServerId = game.PrivateServerId,
		loaded = PlayerDataService.GetProfile(player) ~= nil,
		busy = pending[player] ~= nil,
		secondsSinceLast = if last then os.clock() - last else nil,
	}
end

-- Échec après acceptation : l'indicateur de téléportation est retiré, la demande est close, le joueur est prévenu.
local function fail(player: Player, request: Pending, reason: Reason)
	if pending[player] ~= request then
		return -- déjà close (délai, TeleportInitFailed ou départ du joueur)
	end
	pending[player] = nil
	lastOutcome[player] = reason
	if request.marked then
		OfflineService.ClearTeleport(player)
		PlayerDataService.MarkDirty(player)
	end
	warn(`[Solo] {player.UserId} : départ {request.kind} annulé ({reason})`)
	if player.Parent ~= nil then
		sendResult(player, request.kind, false, reason, SoloRules.ErrorOf(reason))
	end
end

-- Déroulement d'un départ (thread propre : plusieurs yields).
local function run(player: Player, request: Pending)
	local options: TeleportOptions? = nil
	if request.kind == "Solo" then
		local reserved, code = pcall(function()
			return TeleportService:ReserveServer(game.PlaceId)
		end)
		if not reserved or typeof(code) ~= "string" or code == "" then
			warn(`[Solo] ReserveServer a échoué : {code}`)
			fail(player, request, "ReserveFailed")
			return
		end
		local built = Instance.new("TeleportOptions")
		built.ReservedServerAccessCode = code :: string
		built:SetTeleportData({ mode = "solo" }) -- aucune donnée de jeu : le profil voyage par le DataStore
		options = built
	end
	if pending[player] ~= request or player.Parent == nil then
		return
	end
	-- Avant la sauvegarde de départ : le prochain chargement ne comptera pas ce passage comme une absence.
	if not OfflineService.MarkTeleport(player) then
		fail(player, request, "SaveFailed")
		return
	end
	request.marked = true
	if not PlayerDataService.SaveAsync(player) then
		fail(player, request, "SaveFailed")
		return
	end
	if pending[player] ~= request or player.Parent == nil then
		return
	end
	local departed, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not departed then
		warn(`[Solo] TeleportAsync a échoué : {err}`)
		fail(player, request, "TeleportFailed")
	end
end

local function start(player: Player, kind: Kind)
	local ok, reason = SoloRules.Check(kind, contextOf(player))
	if not ok or reason == nil then
		local why = reason or "Busy"
		lastOutcome[player] = why
		sendResult(player, kind, false, why, SoloRules.ErrorOf(why :: Reason))
		return
	end
	nextToken += 1
	local request: Pending = { kind = kind, startedAt = os.clock(), marked = false, token = nextToken }
	pending[player] = request
	lastAccepted[player] = request.startedAt
	lastOutcome[player] = SoloRules.StartingReason
	print(`[Solo] {player.UserId} : départ {kind} demandé (place {game.PlaceId})`)
	sendResult(player, kind, true, SoloRules.StartingReason, nil)
	task.spawn(run, player, request)
	-- Sans arrivée ni TeleportInitFailed : la demande est considérée échouée (le joueur peut réessayer après le délai).
	task.delay(SoloRules.TimeoutSeconds, function()
		if pending[player] == request then
			fail(player, request, "TeleportFailed")
		end
	end)
end

local function onSoloPlay(player: Player)
	start(player, "Solo")
end

local function onPublicJoin(player: Player)
	start(player, "Public")
end

local function onInitFailed(player: Player, _result: Enum.TeleportResult, message: string)
	local request = pending[player]
	if request then
		warn(`[Solo] TeleportInitFailed pour {player.UserId} : {message}`)
		fail(player, request, "TeleportFailed")
	end
end

-- ===== Studio (MET_Debug) =====

function SoloService.GetDebugState(player: Player): { [string]: any }
	local request = pending[player]
	local last = lastAccepted[player]
	return {
		ok = true,
		serverKind = SoloRules.ServerKind(game.PrivateServerId),
		attribute = player:GetAttribute(PATTR.ServerKind),
		isStudio = IS_STUDIO,
		placeId = game.PlaceId,
		isPrivateServer = game.PrivateServerId ~= "",
		pending = if request then request.kind else nil,
		marked = if request then request.marked else nil,
		secondsSinceLast = if last then math.floor(os.clock() - last) else nil,
		cooldownSeconds = SoloRules.CooldownSeconds,
		lastOutcome = lastOutcome[player],
		checkSolo = { SoloRules.Check("Solo", contextOf(player)) },
		checkPublic = { SoloRules.Check("Public", contextOf(player)) },
	}
end

-- ===== Cycle de vie =====

function SoloService.Init() end

function SoloService.Start()
	Net.OnServerEvent(Network.Names.SoloPlay, AlphaRequests.Validators.SoloPlay, onSoloPlay)
	Net.OnServerEvent(Network.Names.PublicJoin, AlphaRequests.Validators.PublicJoin, onPublicJoin)
	TeleportService.TeleportInitFailed:Connect(onInitFailed)
	local kind = SoloRules.ServerKind(game.PrivateServerId)
	local function publish(player: Player)
		player:SetAttribute(PATTR.ServerKind, kind)
	end
	Players.PlayerAdded:Connect(publish)
	for _, player in Players:GetPlayers() do
		publish(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		pending[player] = nil
		lastAccepted[player] = nil
		lastOutcome[player] = nil
	end)
end

return SoloService
