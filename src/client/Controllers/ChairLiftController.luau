--!strict
-- ChairLiftController : sièges du télésiège qui défilent sur le câble, poulies qui tournent et garde-corps, côté client, sur le cycle déterministe du serveur (aucune position répliquée). Propriétaire : lead-luau-developer.
--
-- Principes (DEC-099, PLAN_ULTRA U3 ; Utilities/ChairCycle, Config/ChairLift ; tests/unit/ChairCycle.spec) :
-- - Chaque Model de télésiège (tag ClientContract.ChairLiftTag, posé par LiftService) porte sa ligne (ChairPath,
--   ChairOffset), sa vitesse (ChairSpeed) et son apparence (LookVersion). Le client en tire la boucle et place chaque
--   siège k à s_k(t) = (t × vitesse + k × espacement) mod longueur, t = workspace:GetServerTimeNow() : tous les clients
--   voient les mêmes sièges aux mêmes endroits, sans trafic.
-- - Sièges = copies LOCALES du modèle de l'apparence (MET_Assets.KitChair.MET_KitChair_Seat_A[_Look2|_Look1]) ; repli
--   greybox (suspente, banc, dossier) si le modèle manque. Pièces ancrées, sans collision, sans requête ; déplacées
--   en bloc (Workspace:BulkMoveTo). Garde-corps (pièces « _Bar_ » du siège réaliste) relevé en gare, baissé sur la ligne
--   (ChairCycle.BarOpen, axe X du repère BarHinge).
-- - Poulies : la poulie du kit est une pièce fixe (fiche du lot H) ; BoltCount boulons sombres posés sur chaque poulie
--   tournent avec le câble (ChairCycle.WheelAngle). Groupe « Wheel » demandé à l'Art pour faire tourner la vraie poulie.
-- - Budget PS5 (détail par distance de la caméra) : à moins de NearStuds, chaque image ; jusqu'à FarStuds, MidHz fois
--   par seconde ; au-delà, siège retiré du monde (Parent = nil). Ligne entière ignorée si la caméra est loin de tous ses
--   appuis. Ombre portée seulement en deçà de ShadowStuds.
--
-- API (lue par ChairRideController et VisitorController) :
--   ChairLiftController.FindLine(ownerUserId, liftId?): Line?   -- télésiège de ce propriétaire (liftId : celui-là)
--   ChairLiftController.GetLines(): { Line }                      -- télésièges animés connus
--   ChairLiftController.SeatCFrame(line, seat, t): CFrame         -- pivot du siège k à l'heure t
--   ChairLiftController.PlaceCFrame(line, seat, place, t): CFrame -- place 1..4 du siège k à l'heure t
--   ChairLiftController.TakenPlaces(line, seat): { [number]: boolean } -- places données aux joueurs (attribut ChairRide)
--   ChairLiftController.GetDebug(): { [string]: any }
--
-- DEC-103 (petits détails, 2026-12-09) : bouffée de neige au sol de l'embarquement quand un siège passe, grincement
-- discret quand un siège tourne sur une poulie (ChairCycle.PassIndex : aucune donnée réseau). Seulement à moins de
-- FX_STUDS de la caméra ; coupés par « réduire les mouvements » (CinematicController.IsReducedMotion) ; la bouffée est
-- aussi coupée quand les effets d'action sont coupés (Paramètres). Repères posés à la première image proche.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ChairCycle = require(Utilities:WaitForChild("ChairCycle"))
local ChairLift = require(Config:WaitForChild("ChairLift"))
local ClientContract = require(Types:WaitForChild("ClientContract"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type Loop = ChairCycle.Loop

-- Pièce déplacée d'un siège : décalage depuis le pivot ; `bar` : pièce du garde-corps (tournée autour de la charnière).
type SeatPart = { part: BasePart, offset: CFrame, bar: boolean }

type Seat = {
	model: Model,
	parts: { SeatPart },
	shown: boolean,
	shadow: boolean,
	barAngle: number,
}

export type Line = {
	model: Model,
	owner: number,
	liftId: number,
	loop: Loop,
	look: number,
	key: string, -- attributs lus (reconstruction si l'un change)
	seats: { Seat },
	bolts: { { part: BasePart, wheel: number, phase: number } },
	hinge: CFrame?, -- charnière du garde-corps (repère du pivot du siège), siège réaliste seulement
	midAt: number, -- prochaine mise à jour des sièges du palier moyen
	culled: boolean,
	fx: LineFx?, -- DEC-103 : bouffée et grincements (créés à la première image proche)
}

type LineFx = {
	anchors: { BasePart },
	puff: ParticleEmitter,
	creaks: { Sound },
	boardPass: number?,
	wheelPass: { [number]: number },
}

local LATTR = ClientContract.LiftAttributes
local PATTR = ClientContract.PlayerAttributes
local FOLDER_NAME = "MET_ChairSeats"
local BOLT_SIZE = Vector3.new(0.5, 0.35, 0.9)
local BOLT_COLOR = Color3.fromHex("2A2D33")
local GREY_COLORS = {
	[1] = { frame = Color3.fromHex("8C8C88"), seat = Color3.fromHex("8A5A34") },
	[2] = { frame = Color3.fromHex("8E959C"), seat = Color3.fromHex("8A5A34") },
	[3] = { frame = Color3.fromHex("8E959C"), seat = Color3.fromHex("C8282E") },
}

local ChairLiftController = {}

local folder: Folder? = nil
local lines: { [Model]: Line } = {}
local stats = { moved = 0, hidden = 0, lines = 0, culled = 0, greybox = 0, frameMs = 0 }

-- ===== Modèle d'un siège =====

local function greyboxTemplate(look: number): Model
	local colors = GREY_COLORS[look] or GREY_COLORS[1]
	local model = Instance.new("Model")
	model.Name = "ChairSeatGreybox"
	local function part(name: string, size: Vector3, at: CFrame, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = at
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.Parent = model
	end
	local drop = ChairLift.GripDrop
	part("Hanger", Vector3.new(0.3, drop, 0.3), CFrame.new(0, drop / 2, 0.6), colors.frame)
	part("Bench", Vector3.new(7.8, 0.4, 2), CFrame.new(0, 1.7, 0), colors.seat)
	part("Back", Vector3.new(7.8, 2.2, 0.3), CFrame.new(0, 2.9, 1), colors.seat)
	part("Frame", Vector3.new(8.2, 0.3, 0.3), CFrame.new(0, 4.1, 1), colors.frame)
	part("Footrest", Vector3.new(7.8, 0.2, 0.2), CFrame.new(0, 0.1, -1.2), colors.frame)
	model.WorldPivot = CFrame.new()
	return model
end

-- Modèle du siège de l'apparence (copie à cloner) et vrai s'il vient de l'Art.
local function seatTemplate(look: number): (Model, boolean)
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local family = if root then root:FindFirstChild(ChairLift.AssetsFolder) else nil
	local name = ChairLift.Seats[look]
	local asset = if family and name then family:FindFirstChild(name) else nil
	if asset and asset:IsA("Model") then
		return asset, true
	end
	return greyboxTemplate(look), false
end

-- Charnière du garde-corps (repère BarHinge du siège, dans le repère du pivot), nil s'il n'y en a pas.
local function hingeOf(template: Model): CFrame?
	local markers = template:FindFirstChild("Markers")
	local hinge = if markers then markers:FindFirstChild("BarHinge") else nil
	if hinge and hinge:IsA("Attachment") then
		return template:GetPivot():ToObjectSpace(hinge.WorldCFrame)
	end
	return nil
end

local function newSeat(template: Model, index: number): Seat
	local copy = template:Clone()
	copy.Name = `Seat_{index}`
	local pivot = template:GetPivot()
	local parts: { SeatPart } = {}
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		end
	end
	local colliders = copy:FindFirstChild("Colliders")
	if colliders then
		colliders:Destroy()
	end
	local markers = copy:FindFirstChild("Markers")
	if markers then
		markers:Destroy()
	end
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			if descendant.Transparency >= 0.99 then
				descendant:Destroy()
				continue
			end
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
			table.insert(parts, {
				part = descendant,
				offset = pivot:ToObjectSpace(descendant.CFrame),
				bar = string.find(descendant.Name, "_Bar_", 1, true) ~= nil,
			})
		end
	end
	return { model = copy, parts = parts, shown = false, shadow = false, barAngle = 0 }
end

local function newBolt(index: number): BasePart
	local part = Instance.new("Part")
	part.Name = `Bolt_{index}`
	part.Size = BOLT_SIZE
	part.Color = BOLT_COLOR
	part.Material = Enum.Material.Metal
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

-- ===== Lignes =====

local function attributesKey(model: Model): string
	return `{model:GetAttribute(LATTR.ChairPath)}#{model:GetAttribute(LATTR.ChairOffset)}#{model:GetAttribute(
		LATTR.ChairSpeed
	)}#{model:GetAttribute(LATTR.LookVersion)}`
end

local function destroyLine(line: Line)
	local fx = line.fx
	if fx then
		for _, anchor in fx.anchors do
			anchor:Destroy()
		end
		line.fx = nil
	end
	for _, seat in line.seats do
		seat.model:Destroy()
	end
	for _, bolt in line.bolts do
		bolt.part:Destroy()
	end
	table.clear(line.seats)
	table.clear(line.bolts)
end

local function buildLine(model: Model): Line?
	local path = ChairCycle.DecodePath(model:GetAttribute(LATTR.ChairPath))
	local offset = model:GetAttribute(LATTR.ChairOffset)
	local speed = model:GetAttribute(LATTR.ChairSpeed)
	local owner = model:GetAttribute(LATTR.OwnerUserId)
	local liftId = model:GetAttribute(LATTR.LiftId)
	if
		path == nil
		or typeof(offset) ~= "number"
		or typeof(speed) ~= "number"
		or typeof(owner) ~= "number"
		or typeof(liftId) ~= "number"
	then
		return nil
	end
	local loop =
		ChairCycle.Build(path, offset, speed, ChairLift.SeatSpacing, ChairLift.BoardAlong, ChairLift.UnloadAlong)
	if loop == nil then
		return nil
	end
	local lookValue = model:GetAttribute(LATTR.LookVersion)
	local look = if typeof(lookValue) == "number" then math.clamp(math.round(lookValue), 1, 3) else 1
	local template, fromArt = seatTemplate(look)
	if not fromArt then
		stats.greybox += 1
	end
	local line: Line = {
		model = model,
		owner = owner,
		liftId = liftId,
		loop = loop,
		look = look,
		key = attributesKey(model),
		seats = {},
		bolts = {},
		hinge = hingeOf(template),
		midAt = 0,
		culled = true,
		fx = nil,
	}
	for k = 0, loop.seatCount - 1 do
		line.seats[k + 1] = newSeat(template, k)
	end
	if not fromArt then
		template:Destroy()
	end
	for wheel = 1, #loop.wheels do
		for j = 1, ChairLift.BoltCount do
			table.insert(
				line.bolts,
				{ part = newBolt(j), wheel = wheel, phase = (j - 1) * 2 * math.pi / ChairLift.BoltCount }
			)
		end
	end
	return line
end

local function track(model: Instance)
	if not model:IsA("Model") or lines[model] ~= nil then
		return
	end
	local line = buildLine(model)
	if line then
		lines[model] = line
	end
end

local function untrack(model: Instance)
	local line = if model:IsA("Model") then lines[model] else nil
	if line then
		destroyLine(line)
		lines[model :: Model] = nil
	end
end

-- ===== API =====

function ChairLiftController.FindLine(ownerUserId: number, liftId: number?): Line?
	for _, line in lines do
		if line.owner == ownerUserId and (liftId == nil or line.liftId == liftId) and line.model.Parent ~= nil then
			return line
		end
	end
	return nil
end

-- Lignes connues (sièges construits), pour l'embarquement des joueurs.
function ChairLiftController.GetLines(): { Line }
	local list: { Line } = {}
	for model, line in lines do
		if model.Parent ~= nil then
			table.insert(list, line)
		end
	end
	return list
end

function ChairLiftController.SeatCFrame(line: Line, seat: number, t: number): CFrame
	return ChairCycle.SeatCFrame(line.loop, ChairCycle.SeatDistance(line.loop, seat, t), ChairLift.GripDrop)
end

function ChairLiftController.PlaceCFrame(line: Line, seat: number, place: number, t: number): CFrame
	local offset = ChairLift.SeatPlaces[math.clamp(place, 1, 4)]
	return ChairLiftController.SeatCFrame(line, seat, t) * CFrame.new(offset)
end

-- Places données aux joueurs sur ce siège (attribut ChairRide des joueurs, posé par le serveur).
function ChairLiftController.TakenPlaces(line: Line, seat: number): { [number]: boolean }
	local used: { [number]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local value = player:GetAttribute(PATTR.ChairRide)
		if typeof(value) == "string" then
			local owner, liftId, k, place = string.match(value, "^(%d+)|(%d+)|(%d+)|(%d)|")
			if
				tonumber(owner) == line.owner
				and tonumber(liftId) == line.liftId
				and tonumber(k) == seat
				and tonumber(place)
			then
				used[tonumber(place) :: number] = true
			end
		end
	end
	return used
end

function ChairLiftController.GetDebug(): { [string]: any }
	local list = {}
	for _, line in lines do
		table.insert(list, {
			owner = line.owner,
			liftId = line.liftId,
			look = line.look,
			seats = line.loop.seatCount,
			speed = line.loop.speed,
			length = math.round(line.loop.length),
			culled = line.culled,
		})
	end
	return {
		lines = list,
		moved = stats.moved,
		hidden = stats.hidden,
		culled = stats.culled,
		greyboxTemplates = stats.greybox,
		frameMs = math.round(stats.frameMs * 1000) / 1000,
	}
end

-- ===== Animation =====

local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}

local function setSeatShown(seat: Seat, shown: boolean)
	if seat.shown == shown then
		return
	end
	seat.shown = shown
	seat.model.Parent = if shown then folder else nil
end

local function setSeatShadow(seat: Seat, shadow: boolean)
	if seat.shadow == shadow then
		return
	end
	seat.shadow = shadow
	for _, entry in seat.parts do
		entry.part.CastShadow = shadow
	end
end

-- Distance (plan + hauteur) de la caméra au plus proche appui de la ligne, bornée par les segments entre appuis.
local function lineDistance(line: Line, camera: Vector3): number
	local best = math.huge
	for _, segment in line.loop.segments do
		local a, b = segment.a, segment.b
		if segment.arc then
			best = math.min(best, (segment.center - camera).Magnitude - segment.radius)
		else
			local ab = b - a
			local lengthSq = ab:Dot(ab)
			local u = if lengthSq > 1e-6 then math.clamp((camera - a):Dot(ab) / lengthSq, 0, 1) else 0
			best = math.min(best, (a + ab * u - camera).Magnitude)
		end
	end
	return best
end

local function updateLine(line: Line, t: number, camera: Vector3, now: number)
	local loop = line.loop
	if lineDistance(line, camera) > ChairLift.FarStuds then
		if not line.culled then
			line.culled = true
			for _, seat in line.seats do
				setSeatShown(seat, false)
			end
			for _, bolt in line.bolts do
				bolt.part.Parent = nil
			end
		end
		stats.culled += 1
		return
	end
	line.culled = false
	local midDue = now >= line.midAt
	if midDue then
		line.midAt = now + 1 / ChairLift.MidHz
	end
	local near, far, shadowStuds = ChairLift.NearStuds, ChairLift.FarStuds, ChairLift.ShadowStuds
	local hinge = line.hinge
	local barMax = math.rad(ChairLift.BarOpenDeg)
	for index, seat in line.seats do
		local s = ChairCycle.SeatDistance(loop, index - 1, t)
		local pivot = ChairCycle.SeatCFrame(loop, s, ChairLift.GripDrop)
		local distance = (pivot.Position - camera).Magnitude
		if distance > far then
			setSeatShown(seat, false)
			stats.hidden += 1
			continue
		end
		if distance > near and not midDue and seat.shown then
			continue
		end
		setSeatShown(seat, true)
		setSeatShadow(seat, distance <= shadowStuds)
		local barTurn: CFrame? = nil
		if hinge and distance <= near then
			local angle = barMax * ChairCycle.BarOpen(loop, s, ChairLift.BarStationStuds, ChairLift.BarRampStuds)
			seat.barAngle = angle
			barTurn = hinge * CFrame.Angles(angle, 0, 0) * hinge:Inverse()
		end
		for _, entry in seat.parts do
			table.insert(movedParts, entry.part)
			if entry.bar and barTurn then
				table.insert(movedFrames, pivot * barTurn * entry.offset)
			else
				table.insert(movedFrames, pivot * entry.offset)
			end
		end
	end
	-- Boulons des poulies (proches seulement).
	for _, bolt in line.bolts do
		local wheel = loop.wheels[bolt.wheel]
		if (wheel.center - camera).Magnitude > near then
			bolt.part.Parent = nil
			continue
		end
		bolt.part.Parent = folder
		local angle = ChairCycle.WheelAngle(loop, wheel, t) + bolt.phase
		table.insert(movedParts, bolt.part)
		table.insert(
			movedFrames,
			CFrame.new(wheel.center + Vector3.new(0, 0.45, 0))
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(wheel.radius - 0.6, 0, 0)
		)
	end
end

-- ===== DEC-103 : bouffée de neige à l'embarquement, grincement sur les poulies =====

local FX_STUDS = 140 -- studs de la caméra
local PUFF_COUNT = 8
-- Repli provisoire (aucun grincement dans le projet) : « bois qui se pose » de UI/FeedbackSounds.UiClose (bibliothèque
-- Roblox), plus grave et discret. À remplacer par un vrai grincement métallique choisi par le créateur.
local CREAK_SOUND = "rbxassetid://9118835420"
local CREAK_VOLUME = 0.22
local CREAK_PITCH = 0.62
local SNOW_COLOR = Color3.fromHex("F4F7FB")
local fxCalm = false -- réduire les mouvements
local fxNoPuff = false -- effets d'action coupés
local fxReadAt = 0

local function fxAnchor(at: Vector3): Part
	local part = Instance.new("Part")
	part.Name = "MET_ChairFx"
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(at)
	part.Parent = folder
	return part
end

local function lineFx(line: Line): LineFx
	local existing = line.fx
	if existing then
		return existing
	end
	local loop = line.loop
	local board = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop).Position - Vector3.new(0, 1, 0)
	local puffAnchor = fxAnchor(board)
	local puff = Instance.new("ParticleEmitter")
	puff.Name = "MET_BoardPuff"
	puff.Texture = "rbxasset://textures/particles/smoke_main.dds" -- texture intégrée au moteur Roblox
	puff.Color = ColorSequence.new(SNOW_COLOR)
	puff.LightInfluence = 1
	puff.Enabled = false
	puff.Rate = 0
	puff.EmissionDirection = Enum.NormalId.Top
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.8) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	puff.Lifetime = NumberRange.new(0.6, 1.1)
	puff.Speed = NumberRange.new(2, 5)
	puff.SpreadAngle = Vector2.new(75, 75)
	puff.Acceleration = Vector3.new(0, -6, 0)
	puff.Drag = 2
	puff.Parent = puffAnchor
	local anchors: { BasePart } = { puffAnchor }
	local creaks: { Sound } = {}
	for index, wheel in loop.wheels do
		local anchor = fxAnchor(wheel.center + Vector3.new(0, 0.5, 0))
		table.insert(anchors, anchor)
		local sound = Instance.new("Sound")
		sound.Name = "MET_WheelCreak"
		sound.SoundId = CREAK_SOUND
		sound.Volume = CREAK_VOLUME
		sound.PlaybackSpeed = CREAK_PITCH
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance = 10
		sound.RollOffMaxDistance = FX_STUDS
		local group = SoundService:FindFirstChild("MET_Effects")
		if group and group:IsA("SoundGroup") then
			sound.SoundGroup = group
		end
		sound.Parent = anchor
		creaks[index] = sound
	end
	local fx: LineFx = { anchors = anchors, puff = puff, creaks = creaks, boardPass = nil, wheelPass = {} }
	line.fx = fx
	return fx
end

local function readFxSettings(now: number)
	if now < fxReadAt then
		return
	end
	fxReadAt = now + 1
	local okMotion, calm = pcall(CinematicController.IsReducedMotion)
	fxCalm = okMotion and calm == true
	local okSettings, settings = pcall(SettingsController.Get)
	fxNoPuff = okSettings and typeof(settings) == "table" and (settings :: any).comfort.visualEffects == 2
end

local function stepFx(line: Line, t: number, camera: Vector3)
	local loop = line.loop
	local boardAt = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop).Position
	local nearBoard = (boardAt - camera).Magnitude <= FX_STUDS
	local nearWheel = false
	for _, wheel in loop.wheels do
		if (wheel.center - camera).Magnitude <= FX_STUDS then
			nearWheel = true
		end
	end
	if not nearBoard and not nearWheel then
		return
	end
	local fx = lineFx(line)
	-- Les compteurs suivent toujours (aucune salve au retour) ; l'effet ne joue que s'il est permis.
	local pass = ChairCycle.PassIndex(loop, loop.boardS, t)
	if fx.boardPass ~= nil and pass ~= fx.boardPass and nearBoard and not fxCalm and not fxNoPuff then
		fx.puff:Emit(PUFF_COUNT)
	end
	fx.boardPass = pass
	for index, wheel in loop.wheels do
		local wheelPass = ChairCycle.PassIndex(loop, ChairCycle.WheelTurnS(loop, index), t)
		local previous = fx.wheelPass[index]
		local sound = fx.creaks[index]
		if
			previous ~= nil
			and wheelPass ~= previous
			and sound
			and not fxCalm
			and (wheel.center - camera).Magnitude <= FX_STUDS
		then
			-- Petite variation de hauteur d'un siège à l'autre (skill roblox-audio : pas deux sons identiques).
			sound.PlaybackSpeed = CREAK_PITCH * (if wheelPass % 2 == 0 then 1 else 1.06)
			sound:Play()
		end
		fx.wheelPass[index] = wheelPass
	end
end

local function step()
	local started = os.clock()
	local camera = Workspace.CurrentCamera
	if camera == nil or next(lines) == nil then
		return
	end
	local t = Workspace:GetServerTimeNow()
	local now = os.clock()
	local cameraPosition = camera.CFrame.Position
	table.clear(movedParts)
	table.clear(movedFrames)
	stats.hidden, stats.culled, stats.lines = 0, 0, 0
	local changed: { Model }? = nil
	for model, line in lines do
		if model.Parent == nil then
			continue
		end
		if attributesKey(model) ~= line.key then
			changed = changed or {}
			table.insert(changed :: { Model }, model)
			continue
		end
		stats.lines += 1
		updateLine(line, t, cameraPosition, now)
		if not line.culled then
			readFxSettings(now)
			stepFx(line, t, cameraPosition)
		end
	end
	-- Ligne, vitesse ou apparence changée : sièges refaits (hors du parcours de la table).
	for _, model in changed or {} do
		untrack(model)
		track(model)
	end
	stats.moved = #movedParts
	if #movedParts > 0 then
		Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	stats.frameMs = os.clock() - started
end

-- ===== Cycle de vie =====

function ChairLiftController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	local tag = ClientContract.ChairLiftTag
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance: Instance)
		-- Les attributs arrivent avec le Model ; un instant de grâce si la réplication les envoie juste après.
		task.defer(track, instance)
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(untrack)
	for _, instance in CollectionService:GetTagged(tag) do
		track(instance)
	end
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn(`[ChairLift] Animation : {err}`)
		end
	end)
	-- Ligne arrivée sans attributs lisibles (réplication en retard) : nouvel essai régulier.
	task.spawn(function()
		while true do
			task.wait(2)
			for _, instance in CollectionService:GetTagged(tag) do
				track(instance)
			end
		end
	end)
end

return ChairLiftController
