--!strict
-- ChairRideService : embarquement des joueurs sur le télésiège animé (siège et place choisis par le serveur sur le cycle déterministe, attribut Player ChairRide, fin de montée). Propriétaire : lead-luau-developer.
--
-- Garanties (DEC-099 ; skill roblox-security-review ; docs/TechnicalArchitecture.md, télésiège animé) :
-- - Remote ChairRide(board: boolean) : INTENTION seulement (booléen, rien d'autre ; seau 3 / 0,5 par s de
--   Types/Network ; rejet silencieux compté par Net). true : le serveur vérifie personnage vivant, ni dameuse ni
--   motoneige, pas déjà assis, un télésiège (tag ChairLiftTag, ligne lisible) dont le point d'embarquement est à moins
--   de Config/ChairLift.BoardReach studs (plan) de la position VUE PAR LE SERVEUR ; puis il choisit LUI-MÊME le siège
--   et la place (Utilities/ChairCycle.Assign, heure du serveur, places des autres joueurs exclues). false : retire
--   l'attribution (le joueur renonce ou est arrivé).
-- - Rien n'est sauvegardé, aucun argent, aucune XP, aucune réputation : la montée est un déplacement. La position du
--   personnage reste au client (propriétaire réseau) : il s'assoit (Humanoid.Sit) et suit son siège
--   (Controllers/ChairRideController). SEC-01 (audit anti-triche du 2026-12-11) : Humanoid.Sit n'exempte plus du contrôle
--   de vitesse ; c'est l'attribution du SERVEUR qui exempte (MovementService.SetRideExempt(player, "ChairRide", true) à
--   l'embarquement, false à chaque retrait de l'attribution, puis RideGraceSeconds pour la descente du siège).
-- - L'attribution est retirée par le serveur RideGrace s après l'arrivée, au départ du joueur, à la perte du
--   personnage et si le télésiège disparaît (démolition, vallée libérée).
-- - SEC-A (QA du 2026-12-11) : l'exemption n'est gardée que si le joueur SUIT son siège. Une fois par seconde
--   (Config/ChairLift.FollowCheckSeconds), de FollowStartSeconds après l'attribution jusqu'à l'arrivée, l'écart entre
--   la racine vue par le serveur et la cible assise (Utilities/ChairFollowRules, même cible que le client, latence
--   comprise) est mesuré ; FollowMisses écarts de plus de FollowReach studs parmi les FollowWindow derniers contrôles
--   (fenêtre glissante, QA du lot 8a37d72, S2-2) : attribution et exemption retirées, personnage reposé là où il a
--   demandé à monter (NoteTeleport), anomalie "chairOffSeat".
-- - S2-1 / S2-2 (QA du lot 8a37d72) : Board exige une position fiable (MovementService.IsPositionTrusted, refus
--   "Untrusted" ; le client redemande toutes les 3 s). À chaque retrait de l'attribution, le point de descente connu du
--   serveur (cible assise à l'arrivée, ou à l'instant du retrait avant l'arrivée) est transmis à
--   MovementService.SetRideExempt(off, landing) : la fin du délai est mesurée depuis ce point, pas depuis le client.
-- - Après un décrochage (relecture QA du 2026-12-11) : Board refusé ("Cooldown") pendant OffSeatBoardCooldown s et
--   retour compté pour l'expulsion (MovementService.NoteForcedReturn, SEC-A2), SAUF si ce n'est pas une fuite
--   (ChairFollowRules.Stall, QA du lot 161f876) : racine encore près du point d'embarquement (client qui n'a pas trouvé
--   sa ligne, SEC-A5) ou immobile sur une cible passée de son siège entre les 2 contrôles ratés (gel du réseau, SEC-A4) :
--   ramené avec un warn, non compté (anomalies "chairAtStation", "chairFrozen"). Le 1er retour du contrôle de vitesse
--   qui suit (saut du client à la reprise) est pardonné par MovementService. Position recontrôlée toutes les
--   OffSeatRepivotDelay s (OffSeatRepivotTries fois) et PivotTo refait si la racine n'est pas au point d'embarquement :
--   cela RÉDUIT le risque de lâcher le joueur en l'air, sans l'écarter (SEC-A1, anomalie "chairRepivot" ; SEC-A1-bis :
--   pendant un gel, ces contrôles voient la position d'avant le gel ; un client qui reprend après le dernier contrôle
--   peut encore se retrouver sur son siège puis tomber, ou être ramené par le contrôle de vitesse).
--
-- API publique (serveur) :
--   ChairRideService.Board(player, skipTrust?): (boolean, string?) -- même chemin que la Remote (true) ; refus en
--                                                            clair ("Untrusted" : position pas encore fiable)
--   ChairRideService.Leave(player)                         -- même chemin que la Remote (false)
--   ChairRideService.GetDebug(player?): { [string]: any }   -- MET_Debug « ChairRide » (anomalies.chairOffSeat,
--                                                            chairRepivot, followGap, followMisses : SEC-A ;
--                                                            boardWait : SEC-A2 ; chairAtStation, chairFrozen,
--                                                            lastStall : SEC-A4 / SEC-A5)
--   ChairRideService.Register(commands, resolvePlayer, noPlayer) / ChairRideService.Help -- commandes MET_Debug

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local ChairCycle = require(Shared.Utilities.ChairCycle)
local ChairFollowRules = require(Shared.Utilities.ChairFollowRules)
local ChairLift = require(Shared.Config.ChairLift)
local ClientContract = require(Shared.Types.ClientContract)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local TrackModels = require(Shared.Utilities.TrackModels)

local GroomerService = require(script.Parent.GroomerService)
local MovementService = require(script.Parent.MovementService)
local SnowmobileService = require(script.Parent.SnowmobileService)
local TelemetryService = require(script.Parent.TelemetryService)

type Loop = ChairCycle.Loop
type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

type Rider = {
	model: Model,
	owner: number,
	liftId: number,
	seat: number,
	place: number,
	boardAt: number,
	arriveAt: number,
	from: number, -- heure du serveur de l'attribution (SEC-A)
	standAt: Vector3, -- position de la racine à l'attribution : retour si le joueur décroche (SEC-A)
	recent: { boolean }, -- derniers contrôles, true = raté (SEC-A ; fenêtre glissante, S2-2)
	lastSeen: Vector3?, -- racine au contrôle précédent (SEC-A4 : immobile = gel)
	gap: number?, -- dernier écart mesuré (MET_Debug)
}

type LineCache = { path: string, offset: number, speed: number, loop: Loop }

local LATTR = ClientContract.LiftAttributes
local PATTR = ClientContract.PlayerAttributes

local ChairRideService = {}

local riders: { [Player]: Rider } = {}
local lines: { [Model]: LineCache } = {}
local refusals: { [string]: number } = {}
local boarded = 0
-- SEC-A : décrochés (attribution retirée par le suivi du siège), dernier avertissement par joueur (os.clock).
-- SEC-A4 / SEC-A5 : décrochages non comptés pour l'expulsion (client resté en gare, gel du réseau sur la ligne).
local anomalies = { chairOffSeat = 0, chairRepivot = 0, chairAtStation = 0, chairFrozen = 0 }
local warnedAt: { [Player]: number } = {}
-- SEC-A2 : instant du dernier décrochage par joueur (os.clock) : Board refusé pendant OffSeatBoardCooldown s.
local offAt: { [Player]: number } = {}
-- SEC-A4 / SEC-A5 : nature du dernier décrochage par joueur (MET_Debug) : "Station", "Frozen", "Counted" ou
-- "NotReturned" (personnage absent : ni ramené ni compté, S3-4).
local lastStall: { [Player]: string } = {}
local WARN_INTERVAL = 60

local function countRefusal(reason: string)
	refusals[reason] = (refusals[reason] or 0) + 1
end

-- Boucle d'un télésiège (mise en cache tant que ses attributs ne changent pas), nil si la ligne est illisible.
local function loopOf(model: Model): Loop?
	local path = model:GetAttribute(LATTR.ChairPath)
	local offset = model:GetAttribute(LATTR.ChairOffset)
	local speed = model:GetAttribute(LATTR.ChairSpeed)
	if typeof(path) ~= "string" or typeof(offset) ~= "number" or typeof(speed) ~= "number" then
		return nil
	end
	local cached = lines[model]
	if cached and cached.path == path and cached.offset == offset and cached.speed == speed then
		return cached.loop
	end
	local supports = TrackModels.ChairSupports(model)
	local loop = if supports
		then ChairCycle.Build(
			supports,
			offset,
			speed,
			ChairLift.SeatSpacing,
			ChairLift.BoardAlong,
			ChairLift.UnloadAlong
		)
		else nil
	if loop == nil then
		return nil
	end
	lines[model] = { path = path, offset = offset, speed = speed, loop = loop }
	return loop
end

-- S2-1 : point de descente connu du serveur : cible assise à l'arrivée (ou à l'instant du retrait, avant l'arrivée).
local function landingOf(rider: Rider): { position: Vector3, age: number }?
	local loop = loopOf(rider.model)
	if loop == nil then
		return nil
	end
	local now = Workspace:GetServerTimeNow()
	local at = math.min(now, rider.arriveAt)
	return {
		position = ChairFollowRules.RootTarget(loop, rider.boardAt, rider.place, at).Position,
		age = now - at,
	}
end

local function clear(player: Player)
	local rider = riders[player]
	if rider ~= nil then
		MovementService.SetRideExempt(player, "ChairRide", false, landingOf(rider))
	end
	riders[player] = nil
	if player:GetAttribute(PATTR.ChairRide) ~= nil then
		player:SetAttribute(PATTR.ChairRide, nil)
	end
end

-- Places déjà données aux joueurs sur le siège k de ce télésiège.
local function takenOn(model: Model, seat: number): { [number]: boolean }
	local used: { [number]: boolean } = {}
	for _, rider in riders do
		if rider.model == model and rider.seat == seat then
			used[rider.place] = true
		end
	end
	return used
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil
	end
	return root
end

-- Télésiège dont le point d'embarquement est le plus proche (plan), à moins de BoardReach studs.
local function nearestLine(position: Vector3): (Model?, Loop?)
	local bestModel: Model?, bestLoop: Loop? = nil, nil
	local bestGap = ChairLift.BoardReach
	for _, instance in CollectionService:GetTagged(ClientContract.ChairLiftTag) do
		if instance:IsA("Model") and instance:IsDescendantOf(Workspace) then
			local loop = loopOf(instance)
			if loop then
				local board = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop).Position
				local flat = Vector3.new(board.X - position.X, 0, board.Z - position.Z).Magnitude
				if flat <= bestGap and math.abs(board.Y - position.Y) <= ChairLift.BoardReach then
					bestModel, bestLoop, bestGap = instance, loop, flat
				end
			end
		end
	end
	return bestModel, bestLoop
end

-- `skipTrust` : commande Studio ChairBoard seulement (elle vient de poser le personnage elle-même).
function ChairRideService.Board(player: Player, skipTrust: boolean?): (boolean, string?)
	if riders[player] ~= nil then
		return false, "AlreadyRiding"
	end
	if skipTrust ~= true and not MovementService.IsPositionTrusted(player) then
		return false, "Untrusted" -- S2-1 / S2-2 : position pas encore fiable (délai, balade, recalage)
	end
	if ChairFollowRules.BoardWait(offAt[player], os.clock()) > 0 then
		return false, "Cooldown" -- SEC-A2 : décroché il y a moins de OffSeatBoardCooldown s
	end
	local root = rootOf(player)
	if root == nil then
		return false, "NoCharacter"
	end
	if GroomerService.IsDriving(player) or SnowmobileService.IsRiding(player) then
		return false, "Busy"
	end
	local model, loop = nearestLine(root.Position)
	if model == nil or loop == nil then
		return false, "TooFar"
	end
	local owner = model:GetAttribute(LATTR.OwnerUserId)
	local liftId = model:GetAttribute(LATTR.LiftId)
	if typeof(owner) ~= "number" or typeof(liftId) ~= "number" then
		return false, "Invalid"
	end
	local assignment = ChairCycle.Assign(
		loop,
		Workspace:GetServerTimeNow() + ChairLift.BoardLead,
		function(seat: number)
			return takenOn(model, seat)
		end,
		ChairLift.PlayerPlaces,
		8
	)
	if assignment == nil then
		return false, "Full"
	end
	local rider: Rider = {
		model = model,
		owner = owner,
		liftId = liftId,
		seat = assignment.seat,
		place = assignment.place,
		boardAt = assignment.boardAt,
		arriveAt = assignment.arriveAt,
		from = Workspace:GetServerTimeNow(),
		standAt = root.Position,
		recent = {},
		lastSeen = nil,
		gap = nil,
	}
	riders[player] = rider
	MovementService.SetRideExempt(player, "ChairRide", true)
	boarded += 1
	TelemetryService.Milestone(player, "FirstLift") -- DEC-107 G : entonnoir d'arrivée, étape « 1re remontée »
	player:SetAttribute(
		PATTR.ChairRide,
		`{owner}|{liftId}|{assignment.seat}|{assignment.place}|{string.format("%.3f", assignment.boardAt)}|{string.format(
			"%.3f",
			assignment.arriveAt
		)}`
	)
	local delay = assignment.arriveAt - Workspace:GetServerTimeNow() + ChairLift.RideGrace
	task.delay(math.max(0, delay), function()
		if riders[player] == rider then
			clear(player)
		end
	end)
	return true, nil
end

function ChairRideService.Leave(player: Player)
	clear(player)
end

-- ===== SEC-A : suivi du siège =====

-- Personnage reposé au point d'où il a demandé à monter (position vérifiée par le serveur à l'attribution).
local function returnToBoard(player: Player, character: Model, root: BasePart, standAt: Vector3)
	character:PivotTo(CFrame.new(standAt) * root.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
	MovementService.NoteTeleport(player)
end

-- SEC-A1 (QA du 2026-12-11) : Roblox ne garantit pas l'ordre d'arrivée chez le client du retrait de l'attribut et du
-- PivotTo. Si le CFrame arrive avant que le client ait lâché le siège (ou pendant un gel du réseau), il se replace sur
-- le siège puis est lâché en l'air. Toutes les OffSeatRepivotDelay s, OffSeatRepivotTries fois au plus : si la racine
-- n'est pas au point d'embarquement, le PivotTo est refait. Arrêt si le joueur part, change de personnage, meurt ou
-- remonte (impossible pendant OffSeatBoardCooldown). SEC-A1-bis (QA du lot 161f876) : cela RÉDUIT le risque, sans
-- l'écarter : pendant un gel, le serveur voit encore la position qu'il vient de poser (rien à refaire) ; un client qui
-- reprend plus de OffSeatRepivotDelay × OffSeatRepivotTries s après le décrochage peut encore se replacer sur son
-- siège puis tomber (ou être ramené par le contrôle de vitesse s'il saute de plus de TeleportStuds). Effet mineur : un
-- joueur qui s'éloigne de plus de OffSeatRepivotStuds pendant ces contrôles est reposé une fois (non compté).
local function watchLanding(player: Player, character: Model, standAt: Vector3, try: number)
	task.delay(ChairLift.OffSeatRepivotDelay, function()
		if player.Parent == nil or player.Character ~= character or riders[player] ~= nil then
			return
		end
		local root = rootOf(player)
		if root == nil or root.Parent ~= character or not ChairFollowRules.NeedsRepivot(root.Position, standAt) then
			return
		end
		anomalies.chairRepivot += 1
		returnToBoard(player, character, root, standAt)
		if try < ChairLift.OffSeatRepivotTries then
			watchLanding(player, character, standAt, try + 1)
		end
	end)
end

-- Décroché : attribution et exemption retirées (clear : encore RideGraceSeconds), personnage reposé là où il a demandé
-- à monter, position recontrôlée ensuite (SEC-A1). SEC-A2 : réembarquement refusé OffSeatBoardCooldown s, et retour
-- forcé compté pour l'expulsion (MovementService.NoteForcedReturn, même historique que le contrôle de vitesse : il en
-- faut KickAfterPulls en KickWindowSeconds, soit 5 en 5 min). Un client honnête n'est décroché que par un gel du réseau
-- d'environ 3,4 s au moins (ligne la plus rapide, 30 studs/s ; 6 s à 4 studs/s) ou s'il n'a pas trouvé sa ligne :
-- `stall` (ChairFollowRules.Stall, SEC-A4 / SEC-A5) le reconnaît, et il est ramené sans être compté.
local function offSeat(player: Player, rider: Rider, root: BasePart, gap: number, stall: ChairFollowRules.Stall?)
	anomalies.chairOffSeat += 1
	if stall == "Station" then
		anomalies.chairAtStation += 1
	elseif stall == "Frozen" then
		anomalies.chairFrozen += 1
	end
	offAt[player] = os.clock()
	clear(player)
	local character = player.Character
	local returned = false
	if character and root.Parent == character then
		returnToBoard(player, character, root, rider.standAt)
		watchLanding(player, character, rider.standAt, 1)
		returned = true
	end
	-- S3-4 : personnage absent -> ni ramené ni compté.
	lastStall[player] = if returned then stall or "Counted" else "NotReturned"
	local now = os.clock()
	if now - (warnedAt[player] or -math.huge) >= WARN_INTERVAL then
		warnedAt[player] = now
		local why = if stall == "Station"
			then "resté au point d'embarquement (ligne introuvable ?), non compté"
			elseif stall == "Frozen" then "immobile sur la ligne (gel du réseau ?), non compté"
			else "compté pour l'expulsion"
		warn(
			`[ChairRide] {player.Name} ({player.UserId}) ne suit pas son siège ({math.round(gap)} studs, `
				.. `{ChairFollowRules.MissCount(rider.recent)} ratés sur {#rider.recent} contrôles) : exemption retirée, `
				.. `ramené à l'embarquement ; {why}`
		)
	end
	if returned then
		MovementService.NoteForcedReturn(player, "ChairRide", stall == nil) -- peut expulser : en dernier
	end
end

local function checkRiders()
	local now = Workspace:GetServerTimeNow()
	local off: { { player: Player, rider: Rider, root: BasePart, gap: number, stall: ChairFollowRules.Stall? } } = {}
	for player, rider in riders do
		local loop = loopOf(rider.model)
		local root = rootOf(player)
		if loop and root then
			local position = root.Position
			local gap = ChairFollowRules.Gap(loop, rider, position, now)
			local verdict, recent = ChairFollowRules.Step(rider.recent, rider, gap, now)
			rider.recent = recent
			if verdict ~= "Skip" then
				rider.gap = gap
			end
			if verdict == "Off" then
				-- SEC-A4 / SEC-A5 : gel ou client resté en gare -> non compté (racine comparée au contrôle précédent).
				local stall = ChairFollowRules.Stall(loop, rider, position, rider.lastSeen, rider.standAt, now)
				table.insert(off, { player = player, rider = rider, root = root, gap = gap, stall = stall })
			elseif verdict == "Skip" then
				rider.lastSeen = nil
			else
				rider.lastSeen = position
			end
		end
	end
	for _, entry in off do
		if riders[entry.player] == entry.rider then
			offSeat(entry.player, entry.rider, entry.root, entry.gap, entry.stall)
		end
	end
end

function ChairRideService.GetDebug(player: Player?): { [string]: any }
	local list: { { [string]: any } } = {}
	for _, instance in CollectionService:GetTagged(ClientContract.ChairLiftTag) do
		if instance:IsA("Model") then
			local loop = loopOf(instance)
			table.insert(list, {
				name = instance:GetFullName(),
				owner = instance:GetAttribute(LATTR.OwnerUserId),
				look = instance:GetAttribute(LATTR.LookVersion),
				kit = instance:GetAttribute("ChairKit"),
				speed = instance:GetAttribute(LATTR.ChairSpeed),
				seats = if loop then loop.seatCount else nil,
				length = if loop then math.round(loop.length) else nil,
				rideSeconds = if loop then math.round((loop.unloadS - loop.boardS) / loop.speed * 10) / 10 else nil,
				valid = loop ~= nil,
			})
		end
	end
	local rider = if player then riders[player] else nil
	return {
		ok = true,
		lines = list,
		boarded = boarded,
		refusals = table.clone(refusals),
		anomalies = table.clone(anomalies),
		followGap = if rider and rider.gap then math.round(rider.gap * 10) / 10 else nil,
		followMisses = if rider then ChairFollowRules.MissCount(rider.recent) else nil,
		boardWait = if player then math.round(ChairFollowRules.BoardWait(offAt[player], os.clock()) * 10) / 10 else nil,
		lastStall = if player then lastStall[player] else nil,
		riding = if player then player:GetAttribute(PATTR.ChairRide) else nil,
		seat = if rider then rider.seat else nil,
		place = if rider then rider.place else nil,
		secondsToBoard = if rider then math.round((rider.boardAt - Workspace:GetServerTimeNow()) * 10) / 10 else nil,
		secondsToArrive = if rider then math.round((rider.arriveAt - Workspace:GetServerTimeNow()) * 10) / 10 else nil,
	}
end

-- ===== MET_Debug (Studio seulement : DebugService enregistre ces commandes) =====

ChairRideService.Help = table.freeze({
	"ChairRide [cible]  (télésièges animés : lignes, vitesse, sièges ; siège du joueur ; refus)",
	"ChairBoard [cible]  (Studio : porte le joueur au point d'embarquement du télésiège le plus proche, puis Board)",
})

function ChairRideService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.ChairRide = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		return ChairRideService.GetDebug(player)
	end
	commands.ChairBoard = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not RunService:IsStudio() then
			return { ok = false, error = "Studio seulement" }
		end
		local root = rootOf(player)
		if root == nil then
			return { ok = false, error = "personnage absent" }
		end
		-- Télésiège le plus proche, quelle que soit la distance (Studio) : le personnage est posé à l'embarquement.
		local best: Model?, bestLoop: Loop?, bestGap = nil, nil, math.huge
		for _, instance in CollectionService:GetTagged(ClientContract.ChairLiftTag) do
			if instance:IsA("Model") then
				local loop = loopOf(instance)
				if loop then
					local board = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop).Position
					local gap = (board - root.Position).Magnitude
					if gap < bestGap then
						best, bestLoop, bestGap = instance, loop, gap
					end
				end
			end
		end
		if best == nil or bestLoop == nil then
			return { ok = false, error = "aucun télésiège animé (ligne absente ou illisible)" }
		end
		local seatAt = ChairCycle.SeatCFrame(bestLoop, bestLoop.boardS, ChairLift.GripDrop)
		root.CFrame = seatAt * CFrame.new(0, 3, 4)
		MovementService.NoteTeleport(player)
		local ok, refusal = ChairRideService.Board(player, true)
		local reply = ChairRideService.GetDebug(player)
		reply.ok = ok
		reply.error = refusal
		return reply
	end
end

-- ===== Remote =====

local function validate(board: unknown, ...: unknown): boolean
	return typeof(board) == "boolean" and select("#", ...) == 0
end

local function onChairRide(player: Player, board: unknown)
	if board == true then
		local ok, refusal = ChairRideService.Board(player)
		if not ok then
			countRefusal(refusal or "Invalid")
		end
	else
		ChairRideService.Leave(player)
	end
end

function ChairRideService.Init() end

function ChairRideService.Start()
	Net.OnServerEvent(Network.Names.ChairRide, validate, onChairRide)
	Players.PlayerRemoving:Connect(function(player: Player)
		riders[player] = nil -- exemption oubliée par MovementService au départ du joueur
		warnedAt[player] = nil
		offAt[player] = nil
		lastStall[player] = nil
	end)
	-- SEC-A : suivi du siège, une fois par seconde (coût nul sans passager).
	task.spawn(function()
		while true do
			task.wait(ChairLift.FollowCheckSeconds)
			if next(riders) ~= nil then
				local ok, err = pcall(checkRiders)
				if not ok then
					warn(`[ChairRide] Suivi du siège : {err}`)
				end
			end
		end
	end)
	local function watch(player: Player)
		player.CharacterRemoving:Connect(function()
			clear(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	-- Télésiège retiré (démolition, nouvelle apparence, vallée libérée) : ses passagers sont libérés.
	CollectionService:GetInstanceRemovedSignal(ClientContract.ChairLiftTag):Connect(function(instance: Instance)
		if instance:IsA("Model") then
			lines[instance] = nil
			for player, rider in riders do
				if rider.model == instance then
					clear(player)
				end
			end
		end
	end)
end

return ChairRideService
