--!strict
-- ShuttleStopController : navette du nouveau début (lot 1, planche 224) : un véhicule arrive à l'arrêt toutes les 45 s, dépose quelques skieurs et repart ; il grandit avec l'arche (minibus, puis car au niveau 4 ; plus de petit train devant l'arche depuis le 2026-12-12, créateur : le palier 9 garde le car). Propriétaire : lead-luau-developer.
--
-- AFFICHAGE SEULEMENT, CLIENT SEULEMENT : aucune Remote, rien de sauvegardé, le débit de clients ne change pas (les
-- arrivées restent celles de VisitorService ; les visiteurs eux-mêmes sont dessinés par VisitorController depuis
-- l'entrée du nouveau début, la descente de la navette). Actif seulement si Utilities/NewStartLayout.IsOn() (drapeau
-- Features.NewStart, ou dérogation Studio de MET_Debug « NewStart ») et dans la vallée du joueur ; éteint : rien.
-- Modèles : ceux de l'Art (MET_Assets.Shuttle.MET_Debut_Shuttle_*, importés le 2026-12-11), sinon véhicules existants
-- (Config/NewStart.Shuttle.steps[].fallback). Voie à crémaillère (Config/NewStart.Track : 10 tronçons de 7 m tournés le
-- long de X, heurtoir au bout +X) : seulement sous un palier « petit train » (ShuttleRules.TrackVisible ; aucun depuis le
-- 2026-12-12, donc jamais). Lot 2 : l'abri est posé par le SERVEUR (NewStartService, décor fixe) ; le quai pavé n'est
-- plus posé (créateur, 2026-12-12).
-- Même horaire pour tous les clients (heure du serveur). « Réduire les mouvements » : pas de trajet, le véhicule
-- apparaît garé puis disparaît ; aucun passager ne descend (les visiteurs arrivent seuls, VisitorController).
-- Test PS5 du 2026-12-12 midi (DEC-165 ; DEC-115) : les passagers sont les VRAIS personnages R15 des visiteurs
-- (Characters/R15Rig.New, gabarits de la foule, clip Walk, skis cachés), plus les anciens modèles MET_NPC_* (gardés en
-- repli seulement si aucun gabarit R15 n'est prêt). Apparence = celle des visiteurs qui arrivent ensuite
-- (ShuttleRules.PassengerLooks, d'après VisitorController.NewestArrival) ; chacun sort de la porte en fondu, marche
-- jusqu'à la descente (dropOff, entrée des visiteurs) et s'y efface en fondu, où le visiteur prend le relais
-- (ShuttleRules.PassengerStep : tous ont fini avant le départ du véhicule).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local NewStart = require(Config:WaitForChild("NewStart"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local NewStartTypes = require(Shared:WaitForChild("Types"):WaitForChild("NewStart"))
local R15Rules = require(Utilities:WaitForChild("R15Rules"))
local ShuttleRules = require(Utilities:WaitForChild("ShuttleRules"))
local World = require(Config:WaitForChild("World"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Components = require(UI:WaitForChild("Components"))
local Feedback = require(UI:WaitForChild("Feedback"))
local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))
local VisitorController = require(script.Parent:WaitForChild("VisitorController"))

local ATTR = ClientContract.PlayerAttributes
local BATTR = ClientContract.BuildingAttributes
local VATTR = ClientContract.ValleyAttributes
local CFG = NewStart.Shuttle
local TRACK = NewStart.Track
local LAYOUT = NewStart.Layout
local S = World.StudsPerMeter
local FOLDER_NAME = "MET_ShuttleStop"
local SKIER_ASSETS = { "Characters/MET_NPC_Tourist_A", "Characters/MET_NPC_Expert_A" } -- repli sans gabarit R15
local PLAZA_NAME = "NewStartPlaza" -- décor du quai posé par le serveur (Services/NewStartService)
local CHECK_SECONDS = 0.5 -- contrôle de l'état (drapeau, vallée, niveau) : pas à chaque image

type Valley = { index: number, model: Instance, origin: CFrame }
type Skier = { model: Model, rig: R15Rig.Rig?, parts: { BasePart }, from: Vector3, to: Vector3, done: boolean }
type Pass = {
	cycle: number,
	size: NewStartTypes.ShuttleSize,
	vehicle: Model?,
	half: number, -- studs : demi-longueur du véhicule
	skiers: { Skier },
	shown: number,
	dropped: boolean,
}

local ShuttleStopController = {}

local player = Players.LocalPlayer
local folder: Folder? = nil
local current: Pass? = nil
local trackShown = false
local groundY: number? = nil
local valleyKey: string? = nil
local checkAt = 0

local function reducedMotion(): boolean
	local ok, options = pcall(Feedback.VisualOptions)
	if ok and typeof(options) == "table" and options.reducedMotion then
		return true
	end
	return Components.reducedMotion()
end

local function findAsset(path: string): Model?
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local folderName, name = string.match(path, "^([%w_]+)/([%w_]+)$")
	local assets = if root and folderName then root:FindFirstChild(folderName) else nil
	local asset = if assets and name then assets:FindFirstChild(name) else nil
	return if asset and asset:IsA("Model") then asset else nil
end

local function firstAsset(paths: { string }): Model?
	for _, path in paths do
		local found = findAsset(path)
		if found then
			return found
		end
	end
	return nil
end

-- Copie décorative : ancrée, sans collision ni requête (le joueur traverse ; aucune gêne pour les visiteurs).
local function decorCopy(asset: Model, name: string, parent: Instance): Model
	local copy = asset:Clone()
	copy.Name = name
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
			descendant:Destroy()
		end
	end
	copy.Parent = parent
	return copy
end

local function ownValley(): Valley?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	local origin = if model then model:GetAttribute(VATTR.OriginCFrame) else nil
	if model == nil or typeof(origin) ~= "CFrame" then
		return nil
	end
	return { index = index, model = model, origin = origin }
end

local function archLevel(valley: Valley): number
	local station = valley.model:FindFirstChild(World.StationName)
	local sign = if station then station:FindFirstChild("WelcomeSign") else nil
	return ShuttleRules.ArchLevel(if sign then sign:GetAttribute(BATTR.Steps) else nil, 10)
end

-- Point du repère local (mètres) -> monde, à la hauteur du sol de l'arrêt (plat : un seul relevé).
local function worldAt(valley: Valley, at: Vector2): Vector3
	local flat = valley.origin * CFrame.new(at.X * S, 0, at.Y * S)
	if groundY == nil then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		local hit = Workspace:Raycast(flat.Position + Vector3.new(0, 300, 0), Vector3.new(0, -600, 0), params)
		groundY = if hit then hit.Position.Y else flat.Position.Y
	end
	return Vector3.new(flat.Position.X, groundY :: number, flat.Position.Z)
end

local function clearPass()
	local pass = current
	current = nil
	if pass then
		if pass.vehicle then
			pass.vehicle:Destroy()
		end
		for _, skier in pass.skiers do
			skier.model:Destroy()
		end
	end
end

local function clearAll()
	clearPass()
	if folder then
		folder:Destroy()
		folder = nil
	end
	trackShown = false
	groundY = nil
	valleyKey = nil
end

local function ensureFolder(valley: Valley): Folder
	local existing = folder
	if existing and existing.Parent == valley.model then
		return existing
	end
	if existing then
		existing:Destroy()
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = valley.model
	folder = created
	trackShown = false
	return created
end

-- Voie à crémaillère (niveau 9 et plus) : tronçons de 7 m du modèle de l'Art, s'il est importé ; rien sinon.
local function syncTrack(valley: Valley, parent: Folder, level: number)
	local wanted = ShuttleRules.TrackVisible(CFG, level)
	if wanted == trackShown then
		return
	end
	trackShown = wanted
	local existing = parent:FindFirstChild("RackTrack")
	if existing then
		existing:Destroy()
	end
	if not wanted then
		return
	end
	local piece = findAsset(TRACK.piece)
	if piece == nil then
		trackShown = false
		return
	end
	local track = Instance.new("Folder")
	track.Name = "RackTrack"
	track.Parent = parent
	local from, to = CFG.trackFrom, CFG.trackTo
	local length = (to - from).Magnitude
	local count = math.max(1, math.floor(length / TRACK.pieceMeters + 0.5))
	local dir = (to - from).Unit
	-- Le tronçon est long selon son Z local : lookAt aligne cet axe sur la voie (le long de X du repère de la vallée).
	local look = valley.origin:VectorToWorldSpace(Vector3.new(dir.X, 0, dir.Y))
	for k = 0, count - 1 do
		local at = from + dir * (TRACK.pieceMeters * (k + 0.5))
		local world = worldAt(valley, at)
		decorCopy(piece, `Track_{k}`, track):PivotTo(CFrame.lookAt(world, world + look))
	end
	-- Heurtoir au bout +X, tampons (façade -Z du modèle) tournés vers la voie (-X).
	local buffer = findAsset(TRACK.buffer)
	if buffer then
		local world = worldAt(valley, to)
		decorCopy(buffer, "Track_End", track):PivotTo(CFrame.lookAt(world, world - look))
	end
end

local function startPass(valley: Valley, parent: Folder, cycle: number, level: number)
	clearPass()
	local step = ShuttleRules.StepFor(CFG, level)
	local shown = ShuttleRules.SkiersShown(CFG, step, player:GetAttribute(ATTR.ArrivalsPerMinute))
	if shown == 0 then
		return -- aucune arrivée (station pas encore ouverte, Welcome1 pas acheté) : pas de navette
	end
	local paths = { step.asset }
	for _, path in step.fallback or {} do
		table.insert(paths, path)
	end
	local asset = firstAsset(paths)
	local vehicle = if asset then decorCopy(asset, `Shuttle_{step.size}`, parent) else nil
	local half = 8
	if vehicle then
		local attr = vehicle:GetAttribute("HalfLength")
		half = if typeof(attr) == "number" and attr > 0 then attr else vehicle:GetExtentsSize().Z / 2
	end
	current =
		{ cycle = cycle, size = step.size, vehicle = vehicle, half = half, skiers = {}, shown = shown, dropped = false }
end

-- Repère du véhicule : sur la voie, avant vers +X local (portes côté +Z : vers la station). Le petit train roule sur
-- le dessus des rails quand la voie est posée.
local function vehicleFrame(valley: Valley, x: number, size: NewStartTypes.ShuttleSize?): CFrame
	local at = worldAt(valley, Vector2.new(x, CFG.laneZ))
	if size == "RackTrain" and trackShown then
		at += Vector3.new(0, TRACK.railTopStuds, 0)
	end
	local look = valley.origin:VectorToWorldSpace(Vector3.new(1, 0, 0))
	return CFrame.lookAt(at, at + look)
end

-- Hauteur des pieds en (x, z) : Terrain et décor fixe de la place (le quai pavé n'est plus posé : la neige).
-- Une fois par passager, jamais par image.
local function standAt(valley: Valley, at: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local station = valley.model:FindFirstChild(World.StationName)
	local plaza = if station then station:FindFirstChild(PLAZA_NAME) else nil
	params.FilterDescendantsInstances = if plaza then { Workspace.Terrain, plaza } else { Workspace.Terrain }
	local hit = Workspace:Raycast(Vector3.new(at.X, at.Y + 20, at.Z), Vector3.new(0, -60, 0), params)
	return if hit then hit.Position else at
end

-- Passager : vrai personnage R15 (apparence `look`) ; repli : ancien modèle P9, seulement sans gabarit R15.
local function newPassenger(look: number?, parent: Instance): (Model?, R15Rig.Rig?)
	local rig = if look then R15Rig.New(look) else nil
	if rig then
		R15Rig.RemoveSkis(rig) -- à pied, comme les visiteurs qui arrivent
		rig.holder.Name = "Passenger_R15"
		return rig.holder, rig
	end
	local asset = firstAsset(SKIER_ASSETS)
	return if asset then decorCopy(asset, "Passenger", parent) else nil, nil
end

local function dropSkiers(valley: Valley, pass: Pass, frame: CFrame)
	pass.dropped = true
	local parent = folder
	if parent == nil or reducedMotion() then
		return -- « Réduire les mouvements » : personne ne marche, les visiteurs arrivent seuls
	end
	-- Porte : repère Door_1 du modèle de l'Art, sinon le flanc côté station (droite du véhicule).
	local vehicle = pass.vehicle
	local marker = if vehicle then vehicle:FindFirstChild("Door_1", true) else nil
	local door = if marker and marker:IsA("Attachment")
		then marker.WorldPosition
		else frame.Position + frame.RightVector * 2.5 * S
	local target = worldAt(valley, LAYOUT.shuttleStop.dropOff)
	local count = math.min(pass.shown, CFG.passengersMax)
	local newest, crowd = VisitorController.NewestArrival()
	local r15Count = if crowd > 0 then crowd elseif R15Rig.Ready() then R15Rig.Count() else 0
	local looks = ShuttleRules.PassengerLooks(newest, count, r15Count)
	for k = 1, count do
		-- 0,8 m entre deux passagers : 8 au plus tiennent sur 6 m, devant l'entrée des visiteurs (x 21 à 27 m).
		local spread = (k - (count + 1) / 2) * 0.8 * S
		local from = standAt(valley, door + frame.LookVector * spread * 0.5)
		local to = standAt(valley, target + frame.LookVector * spread)
		local model, rig = newPassenger(looks[k], parent)
		if model == nil then
			return
		end
		local parts: { BasePart } = {}
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
				descendant.LocalTransparencyModifier = 1 -- encore dans le véhicule
				table.insert(parts, descendant)
			end
		end
		local facing = CFrame.lookAt(from, Vector3.new(to.X, from.Y, to.Z))
		if rig then
			R15Rig.Place(rig, facing, false)
		else
			model:PivotTo(facing)
		end
		model.Parent = parent
		table.insert(pass.skiers, { model = model, rig = rig, parts = parts, from = from, to = to, done = false })
	end
end

-- Un pas de chaque passager (ShuttleRules.PassengerStep) : sortie en fondu, marche (clip Walk près de la caméra),
-- effacement en fondu à la descente, puis détruit.
local function stepSkiers(pass: Pass, since: number)
	local count = #pass.skiers
	local walkSeconds = math.max(CFG.passengerWalkSeconds, 0.1)
	local camera = Workspace.CurrentCamera
	for k, skier in pass.skiers do
		if skier.done then
			continue
		end
		local progress, alpha, finished = ShuttleRules.PassengerStep(CFG, k, count, since)
		if finished then
			skier.done = true
			skier.model:Destroy()
			continue
		end
		for _, part in skier.parts do
			part.LocalTransparencyModifier = alpha
		end
		if progress == nil then
			continue
		end
		local at = skier.from:Lerp(skier.to, progress)
		local facing = CFrame.lookAt(at, Vector3.new(skier.to.X, at.Y, skier.to.Z))
		local rig = skier.rig
		if rig then
			R15Rig.Place(rig, facing, false)
			local distance = if camera then (at - camera.CFrame.Position).Magnitude else 0
			if not R15Rules.NpcAnimated(distance, false) then
				R15Rig.Freeze(rig)
			elseif progress < 1 then
				local studsPerSecond = (skier.to - skier.from).Magnitude / walkSeconds
				R15Rig.Play(rig, "Walk", R15Rules.WalkSpeed(studsPerSecond))
			else
				R15Rig.Play(rig, "Idle", 1) -- arrivé : debout le temps du fondu (relais au visiteur)
			end
		else
			skier.model:PivotTo(facing)
		end
	end
end

local function update()
	local clock = os.clock()
	if clock < checkAt then
		return
	end
	if not NewStartLayout.IsOn() then
		checkAt = clock + CHECK_SECONDS -- éteint : un contrôle par demi-seconde, rien d'autre
		if folder then
			clearAll()
		end
		return
	end
	local now = Workspace:GetServerTimeNow()
	local valley = ownValley()
	if valley == nil then
		if folder then
			clearAll()
		end
		return
	end
	local key = `{valley.index}`
	if key ~= valleyKey then
		clearAll()
		valleyKey = key
	end
	local parent = ensureFolder(valley)
	local level = archLevel(valley)
	syncTrack(valley, parent, level)
	local interval = math.max(CFG.intervalSeconds, 1)
	local cycle = math.floor(now / interval)
	local t = now - cycle * interval
	local pass = current
	if pass == nil or pass.cycle ~= cycle then
		startPass(valley, parent, cycle, level)
		pass = current
	end
	if pass == nil then
		return
	end
	local stopX = LAYOUT.shuttleStop.quay.center.X
	local phase, x = ShuttleRules.Pose(CFG, stopX, t)
	local still = reducedMotion()
	if still then
		-- Réduire les mouvements : garé pendant l'arrêt seulement, sans trajet.
		phase = if phase == "Stopped" then "Stopped" else "Away"
		x = stopX
	end
	local vehicle = pass.vehicle
	local frame = vehicleFrame(valley, x, pass.size)
	if vehicle then
		if phase == "Away" then
			if vehicle.Parent ~= nil then
				vehicle.Parent = nil
			end
		else
			vehicle.Parent = parent
			vehicle:PivotTo(frame)
		end
	end
	if phase == "Stopped" and not pass.dropped then
		dropSkiers(valley, pass, vehicleFrame(valley, stopX, pass.size))
	end
	if pass.dropped and #pass.skiers > 0 then
		if still then
			-- « Réduire les mouvements » activé en cours de route : les passagers s'effacent tout de suite.
			for _, skier in pass.skiers do
				skier.model:Destroy()
			end
			table.clear(pass.skiers)
		else
			stepSkiers(pass, t - ShuttleRules.DriveSeconds(CFG))
		end
	end
end

function ShuttleStopController.Init() end

function ShuttleStopController.Start()
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(update)
		if not ok then
			warn(`[ShuttleStop] {err}`)
			clearAll()
			checkAt = os.clock() + 5 -- pas d'avertissement à chaque image
		end
	end)
end

return ShuttleStopController
