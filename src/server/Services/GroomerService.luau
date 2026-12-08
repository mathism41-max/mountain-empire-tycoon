--!strict
-- GroomerService : passage de la dameuse du joueur (« Damer la piste » en une pression, sortie du garage, montée le long du tracé, tronçons damés, retour au garage), serveur autoritaire. Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.3 §10.2 ; critères §10.8 n° 3, 13, 14, 15 ; docs/TechnicalArchitecture.md §8 duodecies) :
-- - Le client n'envoie que des INTENTIONS : GroomerStart() (une pression), GroomerDrive(appuyé: boolean, latéral
--   -1..1) au changement et toutes les 0,2 s tant qu'il maintient, GroomerExit(). Aucune vitesse, position ni tronçon
--   n'est lu du client. La progression est calculée ici sur l'horloge SERVEUR (GroomerRules.Step : 6 m/s au plus,
--   pas bornés) ; une intention ne tient l'accélérateur que 0,5 s : spammer ne fait pas aller plus vite, un client
--   muet s'arrête tout seul.
-- - Départ (StartDrive), dans un pas synchrone : profil chargé, vallée occupée par le joueur, pas déjà en route (Busy),
--   bâtiments hors quarantaine (Maintenance), garage "Groomer" posé et construit (NoGroomer), piste valide mesurée
--   (NoSlope, SlopeService.GetDriveInfo), NUIT du cycle serveur (Daytime, GroomerRules.CanStartIn, retour PS5 du
--   2026-12-08), personnage vivant (Invalid). Aucun coût par passage (Groomer.PassCost = 0). Pendant le passage,
--   VisitorService n'embarque plus personne sur les remontées du joueur (IsDriving -> env.liftsPaused).
-- - Tronçons : ceux que la dameuse a entièrement traversés, décidés par GroomerRules, écrits par
--   SlopeService.GroomSections au fur et à mesure (refus hors piste, MarkDirty) : quitter à mi-chemin, démolir le
--   garage, retracer la piste ou se déconnecter GARDE les tronçons déjà damés.
-- - Avatar (critère 14) : pendant le passage, HumanoidRootPart ANCRÉ et posé chaque image sur le siège de la cabine
--   (Attachment "DriverSeat"), Humanoid assis ; dameuse en route sans collision (elle traverse avatars et
--   figurants, rien n'est poussé ni bloqué). À la fin, quelle qu'en soit la raison, l'avatar est désancré et reposé
--   DEVANT l'ouverture du garage (GroomerRules.ExitPoint), sur un point libre de toute emprise et avec du terrain
--   (ConstructionRules.FindSpawnPoint) ; garage hangar ouvert sur l'avant et les côtés (BuildingModels).
-- - Fin : demande du joueur (Exit), piste damée puis pause de GroomerRules.FinishSeconds (Completed), garage démoli
--   (GarageRemoved), piste démolie ou retracée (SlopeChanged), personnage mort ou retiré (Character), départ du
--   joueur ou libération de la vallée (aucun message). Réponse : ActionResult GroomerExit (progress, completed, reason).
-- - Une seule boucle Heartbeat pour tous les passages (au plus un par joueur, 6 joueurs) ; chaque passage sous pcall
--   (une erreur termine CE passage, journalisée). Aucun objet serveur si personne ne dame.
--
-- API publique (serveur seulement) :
--   GroomerService.StartDrive(player): (boolean, ActionError?)
--   GroomerService.Drive(player, throttle, lateral): boolean          -- intention déjà validée (GroomerDrive)
--   GroomerService.Exit(player, reason?): boolean
--   GroomerService.IsDriving(player): boolean
--   GroomerService.GetDebugState(player): { [string]: any }           -- MET_Debug "Groomer"
--   GroomerService.DebugHold(player, seconds): boolean                -- Studio : maintient l'accélérateur par la vraie Remote
--   GroomerService.DriveEnded : Signal<(Player, { reason: string, progress: number, completed: boolean })>
-- Remotes : GroomerStart, GroomerDrive, GroomerExit (Net : débit, validation) -> ActionResult (GroomerStart,
-- GroomerExit). Attributs Player : GroomerState, GroomerProgress, GroomerThrottle, GroomerSlope, GroomerColor
-- (ClientContract ; les deux derniers depuis U0-B : piste du passage en cours, 0 / "" à pied).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local ConstructionRules = require(Shared.Utilities.ConstructionRules)
local CustomizeRules = require(Shared.Utilities.CustomizeRules)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local Station = require(Shared.Types.Station)

local ConstructionService = require(script.Parent.ConstructionService)
local DayCycleService = require(script.Parent.DayCycleService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local SlopeService = require(script.Parent.SlopeService)
local ValleyService = require(script.Parent.ValleyService)

type ActionError = Station.ActionError
type BuildingRecord = Station.BuildingRecord

export type EndInfo = { reason: string, progress: number, completed: boolean }

type Session = {
	drive: GroomerRules.Drive,
	path: GroomerRules.Path,
	slopeId: number,
	valley: number,
	origin: CFrame,
	garageId: number,
	garageCenter: Vector2,
	garageTurn: number,
	garageDepth: number,
	ribbonWidth: number,
	boardFrom: Vector2,
	boardFromDir: Vector2,
	boardTo: Vector2,
	boardToDir: Vector2,
	model: Model,
	seat: Attachment?,
	parked: Instance?,
	parkedParent: Instance?,
	character: Model,
	root: BasePart,
	humanoid: Humanoid?,
	connections: { RBXScriptConnection },
	published: { state: string, progress: number, throttle: boolean },
	completed: boolean,
}

local PATTR = ClientContract.PlayerAttributes
local GATTR = ClientContract.GroomerAttributes
local GARAGE_KIND = "Groomer"
local RIBBON_CLEARANCE = 0.3 -- studs au-dessus du sol (ruban à 0,25)
local PITCH_PROBE = 6 -- studs devant / derrière pour l'inclinaison de la dameuse
local EXIT_LIFT = 3.5 -- studs au-dessus du sol pour reposer l'avatar

local GroomerService = {}

GroomerService.DriveEnded = Signal.new() :: Signal.Signal<Player, EndInfo>

local sessions: { [Player]: Session } = {}
-- Dernier passage terminé par joueur (MET_Debug, critère 3 : durée mesurée).
local lastRuns: { [Player]: { [string]: any } } = {}

local function sendResult(player: Player, result: ClientContract.ActionResult)
	if player.Parent == Players then
		Net.FireClient(Network.Names.ActionResult, player, result)
	end
end

local function publish(player: Player, state: string, progress: number, throttle: boolean)
	player:SetAttribute(PATTR.GroomerState, state)
	player:SetAttribute(PATTR.GroomerProgress, progress)
	player:SetAttribute(PATTR.GroomerThrottle, throttle)
end

-- Garage de SA station (premier trouvé : 1 par vallée), nil sinon.
local function findGarage(player: Player): BuildingRecord?
	for _, record in ConstructionService.GetBuildings(player) or {} do
		if record.kind == GARAGE_KIND then
			return record
		end
	end
	return nil
end

-- Sol (monde) sous un point local, ou `fallback`.
local function groundY(index: number, p: Vector2, fallback: number): number
	local ground = ValleyService.ToWorld(index, p)
	return if ground then ground.Y else fallback
end

-- Pose de la dameuse : position locale `p` au sol, regard vers `dir` (local), inclinée selon le terrain.
local function poseCFrame(session: Session, p: Vector2, dir: Vector2, fallbackY: number): CFrame
	local index = session.valley
	local origin = session.origin
	local y = groundY(index, p, fallbackY) + RIBBON_CLEARANCE
	local front = groundY(index, p + dir * PITCH_PROBE, y)
	local back = groundY(index, p - dir * PITCH_PROBE, y)
	local position = BuildGeometry.ToWorldFlat(origin, p)
	position = Vector3.new(position.X, y, position.Z)
	local flatForward = origin:VectorToWorldSpace(Vector3.new(dir.X, 0, dir.Y))
	local forward = flatForward * (2 * PITCH_PROBE) + Vector3.new(0, front - back, 0)
	if forward.Magnitude < 1e-3 then
		forward = flatForward
	end
	return CFrame.lookAt(position, position + forward)
end

-- Avatar posé dans la cabine (ancré, assis).
local function seatCharacter(session: Session)
	local seat = session.seat
	local target = if seat then seat.WorldCFrame else session.model:GetPivot() * CFrame.new(0, 7.5, -2.5)
	session.character:PivotTo(target)
end

-- Avance un passage d'une image : tronçons damés, pose, attributs. Renvoie true si le passage est terminé.
local function update(player: Player, session: Session, now: number): boolean
	local drive = session.drive
	local groomed = GroomerRules.Step(drive, now)
	if #groomed > 0 then
		SlopeService.GroomSections(player, session.slopeId, groomed)
	end
	local cframe: CFrame
	if drive.phase == "Boarding" then
		local t = (now - drive.startedAt) / math.max(GroomerRules.BoardSeconds, 1e-3)
		local p, dir =
			GroomerRules.BoardingPose(session.boardFrom, session.boardFromDir, session.boardTo, session.boardToDir, t)
		cframe = poseCFrame(session, p, dir, session.path.heights[1])
	else
		local p, height, dir = GroomerRules.PoseAt(session.path, drive.progress)
		local right = Vector2.new(-dir.Y, dir.X)
		local offset = GroomerRules.LateralOffset(drive.lateral, session.ribbonWidth)
		cframe = poseCFrame(session, p + right * offset, dir, height)
	end
	session.model:PivotTo(cframe)
	if session.root.Parent ~= nil then
		seatCharacter(session)
	end
	if drive.phase == "Done" and not session.completed then
		session.completed = true
	end
	local progress = math.floor(GroomerRules.Progress(drive) * 100 + 1e-6) / 100
	local throttle = GroomerRules.IsThrottling(drive, now)
	local published = session.published
	if published.state ~= drive.phase or published.progress ~= progress or published.throttle ~= throttle then
		published.state, published.progress, published.throttle = drive.phase, progress, throttle
		publish(player, drive.phase, progress, throttle)
		session.model:SetAttribute(GATTR.Phase, drive.phase)
	end
	return GroomerRules.IsFinished(drive, now)
end

-- Repose l'avatar devant l'ouverture du garage, sur un point libre avec du terrain.
local function releaseCharacter(player: Player, session: Session)
	local root = session.root
	local humanoid = session.humanoid
	if root.Parent == nil or session.character.Parent == nil then
		return
	end
	root.Anchored = false
	if humanoid and humanoid.Parent ~= nil then
		pcall(function()
			humanoid.Sit = false
		end)
	end
	-- Garage actuel s'il existe encore, sinon sa dernière position connue.
	local garage = findGarage(player)
	local center = if garage then Vector2.new(garage.x, garage.z) else session.garageCenter
	local turn = if garage then CustomizeRules.TurnOf(garage) else session.garageTurn
	local exitPoint = GroomerRules.ExitPoint(center, session.garageDepth, turn)
	local index = session.valley
	local buildings = ConstructionService.GetBuildings(player) or {}
	local free = ConstructionRules.FindSpawnPoint(exitPoint, buildings :: { any }, function(p: Vector2): boolean
		return ValleyService.ToWorld(index, p) ~= nil
	end) or exitPoint
	local ground = ValleyService.ToWorld(index, free)
	if ground == nil then
		local spawn = ValleyService.GetSpawnCFrame(index)
		if spawn then
			session.character:PivotTo(spawn + Vector3.new(0, 4, 0))
		end
		return
	end
	local facing = session.origin:VectorToWorldSpace(
		Vector3.new(GroomerRules.FrontDirection(turn).X, 0, GroomerRules.FrontDirection(turn).Y)
	)
	local position = ground + Vector3.new(0, EXIT_LIFT, 0)
	session.character:PivotTo(CFrame.lookAt(position, position + facing))
end

-- Critère 14 : la dameuse garée réapparaît dans le garage ; un avatar resté à sa place (n'importe quel joueur)
-- est reposé devant l'ouverture au lieu d'y rester coincé.
local function clearParkedArea(session: Session, parked: Instance)
	if not parked:IsA("Model") then
		return
	end
	local box, size = parked:GetBoundingBox()
	local half = size / 2 + Vector3.new(1.5, 3, 1.5)
	local exitPoint = GroomerRules.ExitPoint(session.garageCenter, session.garageDepth, session.garageTurn)
	local ground = ValleyService.ToWorld(session.valley, exitPoint)
	if ground == nil then
		return
	end
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if character and root and root:IsA("BasePart") and not root.Anchored then
			local localPos = box:PointToObjectSpace(root.Position)
			if math.abs(localPos.X) <= half.X and math.abs(localPos.Y) <= half.Y and math.abs(localPos.Z) <= half.Z then
				character:PivotTo(CFrame.new(ground + Vector3.new(0, EXIT_LIFT, 0)))
			end
		end
	end
end

-- Termine le passage du joueur (toutes raisons). `notify` : envoyer l'ActionResult au client.
local function finish(player: Player, reason: string, notify: boolean): boolean
	local session = sessions[player]
	if session == nil then
		return false
	end
	sessions[player] = nil
	for _, connection in session.connections do
		connection:Disconnect()
	end
	local drive = session.drive
	local info: EndInfo = {
		reason = reason,
		progress = GroomerRules.Progress(drive),
		completed = session.completed,
	}
	lastRuns[player] = {
		reason = reason,
		progress = info.progress,
		completed = info.completed,
		lengthMeters = drive.total,
		sections = drive.sectionCount,
		passed = drive.passed,
		-- Critère 3 : durée de la pression « Damer » jusqu'à la piste entièrement damée (63 s ± 3 pour 316 m).
		completedAfter = if drive.doneAt then drive.doneAt - drive.startedAt else nil,
		expectedSeconds = GroomerRules.ExpectedSeconds(drive.total, drive.speedBonus), -- U0-B (P10) : bonus compris
	}
	pcall(releaseCharacter, player, session)
	session.model:Destroy()
	local parked, parkedParent = session.parked, session.parkedParent
	if parked then
		if parkedParent and parkedParent.Parent ~= nil then
			parked.Parent = parkedParent
			-- Couleurs changées pendant le passage : la dameuse garée les reprend.
			local garage = findGarage(player)
			if garage and garage.id == session.garageId and parkedParent:IsA("Model") then
				BuildingModels.ApplyColors(parkedParent, garage.colors)
			end
			pcall(clearParkedArea, session, parked)
		else
			parked:Destroy()
		end
	end
	if player.Parent == Players then
		publish(player, "", 0, false)
		player:SetAttribute(PATTR.GroomerSlope, 0)
		player:SetAttribute(PATTR.GroomerColor, "")
	end
	if notify then
		sendResult(player, {
			action = "GroomerExit",
			ok = true,
			progress = math.floor(info.progress * 100 + 1e-6) / 100,
			completed = info.completed,
			reason = reason,
		})
	end
	print(
		`[Groomer] Passage de {player.UserId} terminé ({reason}) : {math.floor(info.progress * 100)} %, `
			.. `{drive.passed}/{drive.sectionCount} tronçon(s) traversé(s)`
	)
	GroomerService.DriveEnded:Fire(player, info)
	return true
end

-- ===== API publique =====

function GroomerService.StartDrive(player: Player): (boolean, ActionError?)
	if PlayerDataService.GetProfile(player) == nil then
		return false, "NotLoaded"
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner"
	end
	if sessions[player] ~= nil then
		return false, "Busy"
	end
	if ConstructionService.IsInMaintenance(player) then
		return false, "Maintenance"
	end
	local garage = findGarage(player)
	local garageModel = if garage then ConstructionService.GetModel(player, garage.id) else nil
	if garage == nil or garageModel == nil then
		return false, "NoGroomer"
	end
	local info = SlopeService.GetDriveInfo(player)
	local path = if info then GroomerRules.BuildPath(info.samples, info.heights, info.lengthMeters) else nil
	if info == nil or path == nil then
		return false, "NoSlope"
	end
	-- 2026-12-08 (retour PS5 du créateur) : damage de nuit seulement (heure SERVEUR, DayCycleService).
	if not GroomerRules.CanStartIn(DayCycleService.GetState().phase) then
		return false, "Daytime"
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or root == nil or not root:IsA("BasePart") or (humanoid and humanoid.Health <= 0) then
		return false, "Invalid"
	end
	local origin = ValleyService.GetOriginCFrame(index)
	local folder = ValleyService.GetStationFolder(index)
	if origin == nil or folder == nil then
		return false, "NotOwner"
	end
	local spec = Buildings.Specs[GARAGE_KIND]
	local now = os.clock()
	local turn = CustomizeRules.TurnOf(garage)
	local garageCenter = Vector2.new(garage.x, garage.z)
	local _, _, upDir = GroomerRules.PoseAt(path, 0)

	-- Dameuse en route (sans collision) aux couleurs du garage ; la dameuse garée est rangée pendant le passage.
	local model = BuildingModels.CreateGroomer(true)
	model.Name = `Groomer_{player.UserId}`
	model:SetAttribute(GATTR.OwnerUserId, player.UserId)
	model:SetAttribute(GATTR.Phase, "Boarding")
	-- U0-B (P2) : copie lissée sur chaque client (GroomerController, tag) ; diffusée d'un bloc (jamais à moitié).
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	CollectionService:AddTag(model, ClientContract.GroomerTag)
	BuildingModels.ApplyColors(model, garage.colors)
	local parked = garageModel:FindFirstChild("Groomer")
	if parked then
		parked.Parent = nil
	end
	local seat = model:FindFirstChild("DriverSeat", true)
	local session: Session = {
		-- 2026-12-08 : les pastilles « Dameuse rodée / chauffée / à treuil » de l'arbre accélèrent enfin la dameuse.
		drive = GroomerRules.NewDrive(path.total, now, ProgressService.GetTreeTotals(player).GroomerSpeed or 0),
		path = path,
		slopeId = info.id,
		valley = index,
		origin = origin,
		garageId = garage.id,
		garageCenter = garageCenter,
		garageTurn = turn,
		garageDepth = spec.footprint.Y,
		ribbonWidth = info.ribbonWidth,
		boardFrom = garageCenter,
		boardFromDir = GroomerRules.FrontDirection(turn),
		boardTo = path.points[1],
		boardToDir = upDir,
		model = model,
		seat = if seat and seat:IsA("Attachment") then seat else nil,
		parked = parked,
		parkedParent = if parked then garageModel else nil,
		character = character :: Model,
		root = root :: BasePart,
		humanoid = humanoid,
		connections = {},
		published = { state = "", progress = -1, throttle = false },
		completed = false,
	}
	sessions[player] = session
	-- U0-B (P3) : piste du passage en cours, pour l'écran de conduite (ui-ux) ; remis à 0 / "" par finish.
	player:SetAttribute(PATTR.GroomerSlope, info.id)
	player:SetAttribute(PATTR.GroomerColor, info.difficulty)
	model.Parent = folder
	-- Avatar assis et ancré dans la cabine (critère 14 : libéré par finish quelle que soit la raison).
	session.root.Anchored = true
	if humanoid then
		pcall(function()
			humanoid.Sit = true
		end)
		table.insert(
			session.connections,
			humanoid.Died:Connect(function()
				finish(player, "Character", true)
			end)
		)
	end
	table.insert(
		session.connections,
		player.CharacterRemoving:Connect(function()
			finish(player, "Character", true)
		end)
	)
	local ok, err = pcall(update, player, session, now)
	if not ok then
		warn(`[Groomer] Départ impossible pour {player.UserId} : {err}`)
		finish(player, "Error", false)
		return false, "Invalid"
	end
	print(`[Groomer] {player.UserId} monte dans la dameuse : piste #{info.id}, {math.round(path.total)} m`)
	return true, nil
end

function GroomerService.Drive(player: Player, throttle: boolean, lateral: number): boolean
	local session = sessions[player]
	if session == nil or not GroomerRules.IsValidDrive(throttle, lateral) then
		return false
	end
	GroomerRules.Intent(session.drive, os.clock(), throttle, lateral)
	return true
end

function GroomerService.Exit(player: Player, reason: string?): boolean
	return finish(player, reason or "Exit", true)
end

function GroomerService.IsDriving(player: Player): boolean
	return sessions[player] ~= nil
end

function GroomerService.GetDebugState(player: Player): { [string]: any }
	local session = sessions[player]
	local state: { [string]: any } = { driving = session ~= nil, lastRun = lastRuns[player] }
	if session then
		local drive = session.drive
		local now = os.clock()
		state.phase = drive.phase
		state.progress = GroomerRules.Progress(drive)
		state.progressMeters = drive.progress
		state.lengthMeters = drive.total
		state.sections = drive.sectionCount
		state.passed = drive.passed
		state.elapsed = now - drive.startedAt
		state.throttle = GroomerRules.IsThrottling(drive, now)
		state.lateral = drive.lateral
		state.slopeId = session.slopeId
		state.garageId = session.garageId
		state.expectedSeconds = GroomerRules.ExpectedSeconds(drive.total, drive.speedBonus)
		state.speedBonus = drive.speedBonus or 0
		state.anchored = session.root.Anchored
	end
	return state
end

-- Studio : maintient l'accélérateur `seconds` secondes en passant par la VRAIE Remote (Net.DebugDispatch : même
-- débit, même validation, même handler), une intention toutes les GroomerRules.ResendSeconds, puis relâche.
function GroomerService.DebugHold(player: Player, seconds: unknown): boolean
	if not RunService:IsStudio() or typeof(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 then
		return false
	end
	local duration = math.min(seconds, 600)
	task.spawn(function()
		local stopAt = os.clock() + duration
		while os.clock() < stopAt and sessions[player] ~= nil do
			Net.DebugDispatch(Network.Names.GroomerDrive, player, true, 0)
			task.wait(GroomerRules.ResendSeconds)
		end
		if sessions[player] ~= nil then
			Net.DebugDispatch(Network.Names.GroomerDrive, player, false, 0)
		end
	end)
	return true
end

-- ===== Événements =====

local function onBuildingsChanged(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	local garage = findGarage(player)
	if garage == nil or garage.id ~= session.garageId then
		finish(player, "GarageRemoved", true)
		return
	end
	-- Garage recoloré pendant le passage : la dameuse en route suit.
	BuildingModels.ApplyColors(session.model, garage.colors)
end

local function onSlopesChanged(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	local info = SlopeService.GetDriveInfo(player, session.slopeId)
	if info == nil or info.id ~= session.slopeId then
		finish(player, "SlopeChanged", true)
	end
end

local function onHeartbeat()
	if next(sessions) == nil then
		return
	end
	local now = os.clock()
	for player, session in sessions do
		local ok, result = pcall(update, player, session, now)
		if not ok then
			warn(`[Groomer] Erreur pendant le passage de {player.UserId} : {result}`)
			finish(player, "Error", true)
		elseif result == true then
			finish(player, "Completed", true)
		end
	end
end

-- ===== Remotes =====

local function validateNoArgs(...: unknown): boolean
	return select("#", ...) == 0
end

local function onGroomerStart(player: Player)
	local ok, refusal = GroomerService.StartDrive(player)
	sendResult(player, { action = "GroomerStart", ok = ok, error = refusal })
end

local function onGroomerDrive(player: Player, throttle: unknown, lateral: unknown)
	GroomerService.Drive(player, throttle :: boolean, lateral :: number)
end

local function onGroomerExit(player: Player)
	if not GroomerService.Exit(player, "Exit") then
		sendResult(player, { action = "GroomerExit", ok = false, error = "Invalid" })
	end
end

-- ===== Cycle de vie =====

function GroomerService.Init()
	-- S6-03 : le garage d'un damage en cours ne se déplace pas (BuildMove refusé "Busy") ; démolir reste possible et
	-- termine le passage (GarageRemoved).
	ConstructionService.SetMoveBusyCheck(function(player: Player, record: BuildingRecord): boolean
		local session = sessions[player]
		return session ~= nil and session.garageId == record.id
	end)
end

function GroomerService.Start()
	Net.OnServerEvent(Network.Names.GroomerStart, validateNoArgs, onGroomerStart)
	Net.OnServerEvent(Network.Names.GroomerDrive, GroomerRules.IsValidDrive, onGroomerDrive)
	Net.OnServerEvent(Network.Names.GroomerExit, validateNoArgs, onGroomerExit)
	ConstructionService.BuildingsChanged:Connect(onBuildingsChanged)
	SlopeService.SlopesChanged:Connect(onSlopesChanged)
	ValleyService.ValleyReleased:Connect(function(player: Player, _index: number)
		finish(player, "Released", false)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		finish(player, "Left", false)
		lastRuns[player] = nil
	end)
	RunService.Heartbeat:Connect(onHeartbeat)
end

return GroomerService
