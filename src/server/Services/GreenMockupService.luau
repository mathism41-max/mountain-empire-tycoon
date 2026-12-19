--!strict
-- GreenMockupService : maquette grise du palier vert, pour COMPARER en Play les 2 places du PC et les 2 places de l'hôtel (Config/GreenMockup). Propriétaire : lead-luau-developer.
--
-- ÉTEINTE par défaut et STUDIO SEULEMENT : hors Studio, Start ne fait rien (aucune Remote, aucun objet). En Studio, rien
-- n'est construit tant que le créateur n'appuie pas sur F4 (Controllers/GreenMockupController). La maquette se pose dans
-- une vallée SANS propriétaire : la station du joueur, son argent et sa sauvegarde ne sont jamais touchés.
-- La Remote est créée ici (pas dans Types/Network) : elle n'existe pas dans le jeu publié.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local GreenMockup = require(ReplicatedStorage.Shared.Config.GreenMockup)
local World = require(ReplicatedStorage.Shared.Config.World)
local MovementService = require(script.Parent.MovementService)
local TeleportStream = require(script.Parent.TeleportStream)
local ValleyService = require(script.Parent.ValleyService)

local REMOTE_NAME = "MET_GreenMockup"
local FOLDER_NAME = "MET_GreenMockup"
local METER = World.StudsPerMeter
local GREY = Color3.fromRGB(168, 170, 176)
local ROOF = Color3.fromRGB(118, 120, 128)
local FRONT = Color3.fromRGB(84, 86, 94)
local CHOSEN = Color3.fromRGB(232, 168, 74) -- les blocs à comparer se voient tout de suite

type Back = { player: Player, at: CFrame }
type Session = {
	index: number,
	origin: CFrame,
	folder: Folder,
	picked: { [GreenMockup.ChoiceId]: GreenMockup.Variant },
	hidden: Instance?, -- vestiges de la vallée, rendus à la fermeture
	hiddenParent: Instance?,
	backs: { [number]: Back },
}

local GreenMockupService = {}

local session: Session? = nil

local function groundY(origin: CFrame, x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local from = origin:PointToWorldSpace(Vector3.new(x * METER, World.RaycastHeight, z * METER))
	local hit = Workspace:Raycast(from, Vector3.new(0, -2 * World.RaycastHeight, 0), params)
	return if hit then hit.Position.Y else origin.Position.Y
end

-- Repère posé au sol au point local (x ; z), en mètres.
local function frameAt(origin: CFrame, at: Vector2, yaw: number): CFrame
	local flat = origin:PointToWorldSpace(Vector3.new(at.X * METER, 0, at.Y * METER))
	local y = groundY(origin, at.X, at.Y)
	return CFrame.new(flat.X, y, flat.Z) * origin.Rotation * CFrame.Angles(0, math.rad(yaw), 0)
end

local function part(
	parent: Instance,
	name: string,
	cframe: CFrame,
	size: Vector3,
	color: Color3,
	collide: boolean
): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Anchored = true
	made.CanCollide = collide
	made.TopSurface = Enum.SurfaceType.Smooth
	made.Material = Enum.Material.SmoothPlastic
	made.Color = color
	made.Size = size
	made.CFrame = cframe
	made.Parent = parent
	return made
end

local function board(parent: Instance, frame: CFrame, text: string, size: Vector2, color: Color3)
	local made = part(parent, "Sign", frame, Vector3.new(size.X, size.Y, 0.8), color, false)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		local words = Instance.new("TextLabel")
		words.Size = UDim2.fromScale(1, 1)
		words.BackgroundTransparency = 1
		words.Text = text
		words.TextScaled = true
		words.Font = Enum.Font.GothamBold
		words.TextColor3 = Color3.new(1, 1, 1)
		words.Parent = gui
		gui.Parent = made
	end
end

-- Panneau en bois sur deux poteaux.
local function sign(parent: Instance, frame: CFrame, text: string, width: number)
	board(parent, frame * CFrame.new(0, 7.5, 0), text, Vector2.new(width, 9), Color3.fromRGB(120, 88, 58))
	for _, side in { -1, 1 } do
		part(parent, "SignPost", frame * CFrame.new(side * width * 0.4, 1.5, 0), Vector3.new(0.8, 3, 0.8), FRONT, true)
	end
end

local function building(parent: Instance, origin: CFrame, spec: GreenMockup.Block, color: Color3)
	local model = Instance.new("Model")
	model.Name = spec.label
	local frame = frameAt(origin, spec.center, spec.yaw)
	local size = Vector3.new(spec.size.X, spec.height, spec.size.Y) * METER
	local wall = size.Y * 0.7
	part(model, "Body", frame * CFrame.new(0, wall / 2, 0), Vector3.new(size.X, wall, size.Z), color, true)
	for _, side in { -1, 1 } do -- toit à 2 pentes, faîtage le long de la façade
		local roof = Instance.new("WedgePart")
		roof.Name = "Roof"
		roof.Anchored = true
		roof.Material = Enum.Material.SmoothPlastic
		roof.Color = ROOF
		roof.Size = Vector3.new(size.X, size.Y - wall, size.Z / 2)
		roof.CFrame = frame
			* CFrame.new(0, wall + (size.Y - wall) / 2, side * size.Z / 4)
			* CFrame.Angles(0, if side == 1 then math.pi else 0, 0)
		roof.Parent = model
	end
	local door = math.min(7, wall * 0.75)
	part(
		model,
		"Front",
		frame * CFrame.new(0, door / 2, -size.Z / 2 - 0.1),
		Vector3.new(math.min(size.X * 0.4, 10), door, 0.3),
		FRONT,
		false
	)
	local width = math.clamp(size.X, 14, 40) -- nom du bloc, au-dessus du toit
	board(model, frame * CFrame.new(0, size.Y + width / 10, 0), spec.label, Vector2.new(width, width / 5), FRONT)
	if spec.sign then
		sign(model, frame * CFrame.new(size.X / 2 - 6, 0, -size.Z / 2 - 8), spec.sign, 22)
	end
	model.Parent = parent
end

local function slope(parent: Instance, origin: CFrame)
	local spec = GreenMockup.Slope
	local path: { Vector3 } = {}
	for i = 1, #spec.points - 1 do -- Catmull-Rom : bords doux
		local p0 = spec.points[math.max(1, i - 1)]
		local p1, p2 = spec.points[i], spec.points[i + 1]
		local p3 = spec.points[math.min(#spec.points, i + 2)]
		for step = 0, 7 do
			local t = step / 8
			local at = 0.5
				* (
					2 * p1
					+ (p2 - p0) * t
					+ (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
					+ (3 * p1 - p0 - 3 * p2 + p3) * t * t * t
				)
			table.insert(path, frameAt(origin, at, 0).Position)
		end
	end
	table.insert(path, frameAt(origin, spec.points[#spec.points], 0).Position)
	for i = 1, #path - 1 do
		local a, b = path[i], path[i + 1]
		local length = (b - a).Magnitude
		part(
			parent,
			"Slope",
			CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.2, 0), b + Vector3.new(0, 0.2, 0)),
			Vector3.new(spec.width * METER, 0.3, length + 3),
			Color3.fromRGB(140, 196, 150),
			true
		)
	end
	sign(parent, frameAt(origin, spec.points[1] + Vector2.new(spec.width / 2 + 5, 0), 0), spec.name, 20)
end

local function lift(parent: Instance, origin: CFrame)
	local spec = GreenMockup.Lift
	local tops: { Vector3 } = {}
	for z = spec.fromZ, spec.toZ, spec.pylonEvery do
		local frame = frameAt(origin, Vector2.new(spec.x, z), 0)
		part(parent, "Pylon", frame * CFrame.new(0, 9, 0), Vector3.new(1.4, 18, 1.4), FRONT, true)
		table.insert(tops, (frame * CFrame.new(0, 18, 0)).Position)
	end
	for i = 1, #tops - 1 do
		local a, b = tops[i], tops[i + 1]
		part(parent, "Cable", CFrame.lookAt((a + b) / 2, b), Vector3.new(0.35, 0.35, (b - a).Magnitude), FRONT, false)
	end
end

local function dressing(parent: Instance, origin: CFrame)
	local forest = Workspace:FindFirstChild(World.MapName)
		and (Workspace :: any)[World.MapName]:FindFirstChild("Forest")
	local fir = forest and forest:FindFirstChild("Tree_Fir_S")
	for i, at in GreenMockup.Trees do
		if fir and fir:IsA("Model") then
			local copy = fir:Clone()
			local bounds, size = copy:GetBoundingBox()
			local frame = frameAt(origin, at, i * 70)
			copy:PivotTo(frame * CFrame.new(0, size.Y / 2 - 0.5, 0) * bounds:ToObjectSpace(copy:GetPivot()))
			copy.Parent = parent
		end
	end
	for _, at in GreenMockup.SnowPiles do
		local pile =
			part(parent, "SnowPile", frameAt(origin, at, 0), Vector3.new(8, 5, 6), Color3.fromRGB(240, 244, 250), true)
		pile.Shape = Enum.PartType.Ball
		pile.Size = Vector3.one * 5
	end
end

local function buildChoice(state: Session, id: GreenMockup.ChoiceId)
	local old = state.folder:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	local holder = Instance.new("Folder")
	holder.Name = id
	building(holder, state.origin, GreenMockup.Choices[id].options[state.picked[id]], CHOSEN)
	holder.Parent = state.folder
end

local function freeValley(): number?
	for index = ValleyService.GetValleyCount(), 1, -1 do
		if ValleyService.GetOwner(index) == nil and ValleyService.GetOriginCFrame(index) then
			return index
		end
	end
	return nil
end

local function open(): Session?
	if session then
		return session
	end
	local index = freeValley()
	local origin = index and ValleyService.GetOriginCFrame(index)
	if index == nil or origin == nil then
		warn("[GreenMockup] aucune vallée libre")
		return nil
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	local state: Session =
		{ index = index, origin = origin, folder = folder, picked = { Pc = "A", Hotel = "A" }, backs = {} }
	for i, spec in GreenMockup.Grounds do -- couches décalées : jamais deux surfaces à la même hauteur
		part(
			folder,
			spec.name,
			frameAt(origin, spec.center, 0) * CFrame.new(0, 0.06 * i, 0),
			Vector3.new(spec.size.X * METER, 0.2, spec.size.Y * METER),
			spec.color,
			true
		)
	end
	for _, spec in GreenMockup.Buildings do
		building(folder, origin, spec, GREY)
	end
	for _, spec in GreenMockup.Lots do
		local frame = frameAt(origin, spec.center, spec.yaw)
		part(
			folder,
			spec.label,
			frame * CFrame.new(0, 0.1, 0),
			Vector3.new(spec.size.X * METER, 0.3, spec.size.Y * METER),
			Color3.fromRGB(196, 184, 160),
			true
		)
		sign(folder, frame * CFrame.new(0, 0, -spec.size.Y * METER / 2), spec.sign or "", 15)
	end
	slope(folder, origin)
	lift(folder, origin)
	dressing(folder, origin)
	for id in GreenMockup.Choices do
		buildChoice(state, id)
	end
	-- Les vestiges de cette vallée vide (vieille cabane à la place de la buvette) sont retirés le temps de la maquette.
	local valley = Workspace:FindFirstChild(World.ValleyPrefix .. index, true)
	local old = valley and valley:FindFirstChild(World.DressingName)
	if old then
		state.hidden, state.hiddenParent = old, old.Parent
		old.Parent = nil
	end
	folder.Parent = Workspace
	session = state
	return state
end

local function close()
	local state = session
	if state == nil then
		return
	end
	session = nil
	state.folder:Destroy()
	if state.hidden then
		state.hidden.Parent = state.hiddenParent
	end
end

local function move(player: Player, to: CFrame)
	local character = player.Character
	if character == nil or character.PrimaryPart == nil then
		return
	end
	TeleportStream.Prestream(player, to.Position, character:GetPivot().Position)
	if character.Parent then
		character:PivotTo(to)
		MovementService.NoteTeleport(player)
	end
end

local function arrival(state: Session): CFrame
	local frame = frameAt(state.origin, GreenMockup.Spawn, 180) -- face aux pistes, comme l'apparition
	return frame * CFrame.new(0, 4, 0)
end

local function handle(remote: RemoteEvent, player: Player, request: unknown, value: unknown)
	if request == "Toggle" then
		local state = session
		local back = state and state.backs[player.UserId]
		if state and back then
			move(player, back.at)
			state.backs[player.UserId] = nil
			remote:FireClient(player, nil)
			if next(state.backs) == nil then
				close()
			end
			return
		end
		local character = player.Character
		if character == nil then
			return
		end
		local opened = open()
		if opened then
			opened.backs[player.UserId] = { player = player, at = character:GetPivot() }
			local to = arrival(opened)
			move(player, to)
			remote:FireClient(player, opened.picked, to)
		end
		return
	end
	local state = session
	if state == nil then
		return
	end
	if request == "Spawn" then
		local to = arrival(state)
		move(player, to)
		remote:FireClient(player, state.picked, to)
	elseif (request == "Pc" or request == "Hotel") and (value == "A" or value == "B") then
		state.picked[request] = value
		buildChoice(state, request)
		remote:FireAllClients(state.picked)
	end
end

function GreenMockupService.Start()
	if not RunService:IsStudio() then
		return
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = REMOTE_NAME
	remote.OnServerEvent:Connect(function(player: Player, request: unknown, value: unknown)
		handle(remote, player, request, value)
	end)
	remote.Parent = ReplicatedStorage
end

return GreenMockupService
