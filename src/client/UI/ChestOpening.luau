--!strict
-- ChestOpening : ouverture d'un ou de plusieurs coffres DANS LE MONDE (DEC-097 point 23) : le coffre sort de la neige devant le personnage, la caméra le cadre sans bouger le personnage, il tremble pendant que la lumière du couvercle change de couleur et peut monter d'une rareté, puis il s'ouvre ; la révélation (1 coffre, UI/RarityReveal) ou les bandes (2 à 10, UI/ChestStrips) prennent le relais. Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §2 à §3. Règles pures : UI/ChestOpeningRules (testées).
-- Règles :
-- - Affichage seulement : TOUS les résultats sont tirés par le serveur avant l'appel (Remote d'ouverture, Lead). La
--   lumière ne monte qu'à partir du résultat connu, ne dépasse jamais la vraie rareté et finit toujours dessus.
-- - Rien pendant une course, une cinématique, la construction, la dameuse ou une fenêtre ouverte : le lot attend
--   (petit message une fois), puis s'ouvre dès que c'est libre. ChestOpening.BlockReason() sert aussi AVANT d'envoyer
--   l'intention d'ouvrir (UI/ChestPicker).
-- - Coffre : modèle de l'Art dans ReplicatedStorage.MET_Assets.Chests.<genre> (à fournir par le Lead) ; en son absence,
--   coffre provisoire en pièces simples (bois, bandes de laiton, fente lumineuse). Instances LOCALES, sans collision.
-- - Caméra : seulement si elle est en mode Custom (sinon un autre contrôleur la tient : on ne la touche pas) ; glisse
--   (ou coupe franche si « Réduire les mouvements ») ; rendue au joueur à la fin. Le personnage n'est jamais déplacé ;
--   le Lead peut geler les commandes pendant la scène (deps.lockControls).
-- - « Ouverture rapide » (Paramètres) : pas de scène dans le monde ; 1 coffre = carte de révélation tout de suite
--   (courte), 2 à 10 = bandes courtes. Toujours passable : Croix, Rond, Espace, bouton « Passer ».
--
-- API :
--   ChestOpening.Init(deps)
--   ChestOpening.SetPreferences({ fast?, short? })  -- réglages « Ouverture rapide » et « Cinématiques courtes »
--   ChestOpening.SetPool(pool)                       -- images des cartes de remplissage des bandes (UI/ChestStrips)
--   ChestOpening.BlockReason(ignoreWindows?): string? -- "Race" | "Cinematic" | "Build" | "Groomer" | "Window" | ...
--   ChestOpening.BlockText(reason): string
--   ChestOpening.Play(batch, callbacks?)             -- batch : { kind, results = { Result }, pityCounters?, ice? }
--   ChestOpening.PityLine(kind, counters?): string?  -- « Divin garanti dans 12 coffres » (compteur de garantie)
--   ChestOpening.IsOpen(): boolean

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyShop = require(Shared:WaitForChild("Config"):WaitForChild("EconomyShop"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestLaunchRules = require(script.Parent:WaitForChild("ChestLaunchRules"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local ChestStrips = require(script.Parent:WaitForChild("ChestStrips"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityBeam = require(script.Parent:WaitForChild("RarityBeam"))
local RarityReveal = require(script.Parent:WaitForChild("RarityReveal"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local SZ = CarnetTheme.Sizes
local C = Strings.Chest
local make = Components.make

export type Result = ChestStrips.Result
export type Callbacks = ChestStrips.Callbacks
export type Batch = {
	kind: string?, -- Types/Chest.ChestKind : modèle, chances des bandes, garantie
	results: { Result }, -- résultats DÉJÀ tirés par le serveur, dans l'ordre des coffres
	pityCounters: { number }?, -- compteurs de garantie de ce genre AVANT l'ouverture (ligne sur le coffre)
	-- DEC-119 / DEC-120 : coffre de glace du cadeau du jour (ChestResult.ice = plancher "Epic" | "Legendary") : coffre
	-- de glace (modèle MET_Assets.Chests.Ice, sinon provisoire en glace), titre « Coffre de glace · Épique ou mieux » à
	-- la place de la garantie (il n'en a pas), éclats de givre (sauf « Réduire les mouvements » ou effets coupés).
	ice: string?,
}

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	isBusy: (() -> boolean)?, -- une fenêtre, un menu, une carte ouverte
	isCinematic: (() -> boolean)?,
	isBuilding: (() -> boolean)?,
	lockControls: ((on: boolean) -> ())?, -- Lead : geler les déplacements pendant la scène (facultatif)
	toast: ((text: string) -> ())?,
	-- DEC-097 point 28.1 (UI/Refonte -> UI/ChestPicker) : réserve d'un genre de coffre, et demande d'ouverture.
	againCount: ((kind: string) -> number)?,
	onAgain: ((kind: string, count: number) -> ())?,
}

type Entry = { batch: Batch, callbacks: Callbacks }
type Scene = {
	model: Model,
	base: BasePart,
	baseCF: CFrame, -- position finale du coffre
	lid: Instance?, -- BasePart ou Model
	hinge: CFrame?, -- charnière (monde, coffre posé)
	lidOffset: CFrame?, -- charnière -> couvercle
	glows: { BasePart },
	light: PointLight?,
	billboard: BillboardGui?,
	camera: { kind: Enum.CameraType, subject: Instance? }?,
}

-- Attributs du joueur (Types/ClientContract) lus pour les blocages.
local ATTR_RACE = "RaceTrack" -- string : piste de la descente en cours, "" sinon
local ATTR_GROOMER = "GroomerState" -- string : "" à pied
local ATTR_SNOWMOBILE = "SnowmobileState" -- string : "" à pied (ClientContract.PlayerAttributes.SnowmobileState)
local SINK = 3.2 -- studs : le coffre sort de la neige
local DISTANCE = 7 -- studs devant le personnage
local LID_ANGLE = math.rad(105)
local SKIP_GUARD = 0.35
local WAIT_STEP = 0.3
local WORLD_ORDER = 29

local KIND_WOOD: { [string]: Color3 } = {
	Pine = Color3.fromHex("C99A5B"),
	Alpine = Color3.fromHex("8C5833"),
	Summit = Color3.fromHex("5E3A22"),
	Glow = Color3.fromHex("2E2A4A"),
}
-- Coffre de glace provisoire : bloc de glace bleutée, ferrures argent givré (en attendant MET_Assets.Chests.Ice).
local ICE_BODY = Color3.fromHex("BFE3F5")
local ICE_BANDS = Color3.fromHex("E8F4FA")
local ICE_TEMPLATE = "Ice"

local ChestOpening = {}

local deps: Deps = {}
local prefs = { fast = false, short = false }
local queue: { Entry } = {}
local current: Entry? = nil
local scene: Scene? = nil
local waiting = false
local waitNoticeShown = false
local skipGui: ScreenGui? = nil
local skipButton: TextButton? = nil
local stepConnection: RBXScriptConnection? = nil
local inputConnection: RBXScriptConnection? = nil
local previousSelection: GuiObject? = nil
local worldSkip: (() -> ())? = nil
local worldStart = 0

local function player(): Player?
	return Players.LocalPlayer
end

local function call(fn: (() -> boolean)?): boolean
	if fn == nil then
		return false
	end
	local ok, value = pcall(fn)
	return ok and value == true
end

local function options(): ChestOpeningRules.Options
	local visual = Feedback.VisualOptions()
	return {
		reducedMotion = visual.reducedMotion,
		visualEffects = visual.visualEffects,
		reduceFlashes = visual.reduceFlashes,
		reduceShake = visual.reduceShake,
		short = prefs.short,
		fast = prefs.fast,
	}
end

local function chestSpec(kind: string?): any
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec
		end
	end
	return nil
end

-- ===== Blocages =====

function ChestOpening.BlockReason(ignoreWindows: boolean?): string?
	local p = player()
	local character = if p then p.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local race = if p then p:GetAttribute(ATTR_RACE) else nil
	local groomer = if p then p:GetAttribute(ATTR_GROOMER) else nil
	local ride = if p then p:GetAttribute(ATTR_SNOWMOBILE) else nil
	return ChestOpeningRules.BlockReason({
		cinematic = call(deps.isCinematic),
		racing = typeof(race) == "string" and race ~= "",
		building = call(deps.isBuilding),
		groomer = typeof(groomer) == "string" and groomer ~= "",
		snowmobile = typeof(ride) == "string" and ride ~= "",
		window = ignoreWindows ~= true
			and (call(deps.isBusy) or RarityReveal.IsOpen() or ChestStrips.IsOpen() or current ~= nil),
		noCharacter = root == nil or not root:IsA("BasePart"),
		airborne = humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air,
		speed = if root and root:IsA("BasePart") then root.AssemblyLinearVelocity.Magnitude else 0,
	})
end

function ChestOpening.BlockText(reason: string?): string
	return if reason then (C.Blocked :: any)[reason] or C.Waiting else ""
end

-- ===== Compteur de garantie =====

function ChestOpening.PityLine(kind: string?, counters: { number }?): string?
	local spec = chestSpec(kind)
	if spec == nil then
		return nil
	end
	local lines = ChestOpeningRules.PityLines(spec.pity, counters, ChestOpeningRules.TopRarity(spec.odds))
	local headline = ChestOpeningRules.PityHeadline(lines)
	return if headline then ChestOpeningRules.PityText(headline, C, Strings.Rarity) else nil
end

-- ===== Coffre dans le monde =====

local function localPart(name: string, size: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Coffre provisoire (en attendant le modèle de l'Art) : caisse de bois, bandes de laiton, fente lumineuse, couvercle.
local function placeholder(kind: string?, ice: boolean?): Model
	local model = Instance.new("Model")
	model.Name = "MET_ChestPlaceholder"
	local wood = if ice then ICE_BODY else KIND_WOOD[kind or ""] or KIND_WOOD.Pine
	local brass = if ice then ICE_BANDS else K.Brass
	local material = if ice then Enum.Material.Ice else Enum.Material.Wood
	local base = localPart("Base", Vector3.new(3.4, 1.8, 2.4), wood, material, model)
	base.CFrame = CFrame.new(0, 0.9, 0)
	for _, x in { -1.2, 1.2 } do
		localPart("Band", Vector3.new(0.25, 1.85, 2.45), brass, Enum.Material.Metal, model).CFrame =
			CFrame.new(x, 0.9, 0)
	end
	local glow = localPart("Glow", Vector3.new(3.2, 0.12, 2.2), Color3.new(1, 1, 1), Enum.Material.Neon, model)
	glow.CFrame = CFrame.new(0, 1.84, 0)
	local lid = localPart("Lid", Vector3.new(3.4, 0.7, 2.4), wood, material, model)
	lid.CFrame = CFrame.new(0, 2.25, 0)
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Position = Vector3.new(0, 0.95, 1.2) -- arrière du coffre, en haut de la caisse (axe X)
	hinge.Parent = base
	local light = Instance.new("PointLight")
	light.Name = "LidLight"
	light.Brightness = 0
	light.Range = 12
	light.Shadows = false
	light.Parent = glow
	model.PrimaryPart = base
	return model
end

local function template(kind: string?): Model?
	local assets = ReplicatedStorage:FindFirstChild("MET_Assets")
	local folder = if assets then assets:FindFirstChild("Chests") else nil
	local found = if folder and kind then folder:FindFirstChild(kind) else nil
	return if found and found:IsA("Model") then found else nil
end

local function groundBelow(position: Vector3, exclude: { Instance }): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local hit = Workspace:Raycast(position + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), params)
	return if hit then hit.Position else position - Vector3.new(0, 3, 0)
end

local function pityBillboard(base: BasePart, text: string?, count: number): BillboardGui?
	if (text == nil or text == "") and count < 2 then
		return nil
	end
	local gui = make("BillboardGui", {
		Name = "MET_ChestPity",
		Adornee = base,
		Size = UDim2.new(7, 0, 1.3, 0), -- en studs : rétrécit avec la distance
		StudsOffset = Vector3.new(0, 3.4, 0),
		LightInfluence = 0,
		MaxDistance = 80,
		ResetOnSpawn = false,
	}) :: BillboardGui
	local plate = make("Frame", { Name = "Plate", Size = UDim2.fromScale(1, 1) }, gui) :: Frame
	CarnetKit.Paper(plate, 8)
	Components.stroke(plate, K.Leather, 2, "Edge")
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.02, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, plate)
	if count >= 2 then
		local badge = make("TextLabel", {
			Name = "Count",
			LayoutOrder = 1,
			Size = UDim2.fromScale(0.2, 0.8),
			FontFace = F.Numbers,
			TextScaled = true,
			TextColor3 = K.Stitch,
			Text = Strings.Fill(C.Batch, { n = count }),
		}, plate) :: TextLabel
		CarnetKit.Cartouche(badge, K.Brass, K.LeatherDark)
	end
	if text and text ~= "" then
		make("TextLabel", {
			Name = "Pity",
			LayoutOrder = 2,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(if count >= 2 then 0.74 else 0.94, 0.8),
			FontFace = F.Hand,
			TextScaled = true,
			TextColor3 = K.Ink,
			Text = text,
		}, plate)
	end
	gui.Parent = base
	return gui
end

-- Éclats de givre autour du coffre de glace (DEC-103 : monde vivant ; budget : 6 particules/s, 1,6 s de vie, locales).
-- Jamais avec « Réduire les mouvements » ni les effets visuels coupés.
local function frostSparkles(base: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "MET_IceSparkles"
	emitter.Color = ColorSequence.new(Color3.fromHex("DFF4FF"), Color3.fromHex("9FD6F2"))
	emitter.LightEmission = 0.6
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new(0.15, 1)
	emitter.Lifetime = NumberRange.new(1.2, 1.6)
	emitter.Rate = 6
	emitter.Speed = NumberRange.new(0.4, 1)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, 0.6, 0)
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	emitter.Parent = base
end

local function spawnChest(kind: string?, count: number, pityText: string?, ice: boolean?, sparkle: boolean?): Scene?
	local p = player()
	local character = if p then p.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or root == nil or not root:IsA("BasePart") then
		return nil
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	local spot = groundBelow(root.Position + look * DISTANCE, { character })
	-- Face avant (-Z du modèle, LookVector) tournée vers le joueur.
	local baseCF = CFrame.lookAt(spot, spot - look)
	-- Coffre de glace : modèle « Ice » de l'Art s'il existe, sinon le provisoire en glace (jamais le coffre de l'aurore,
	-- dont le genre est envoyé par le serveur pour les chances des bandes).
	local source = template(if ice then ICE_TEMPLATE else kind)
	local model = if source then source:Clone() else placeholder(kind, ice)
	model.Name = "MET_OpeningChest"
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	local primary = model.PrimaryPart or model:FindFirstChild("Base")
	if primary == nil or not primary:IsA("BasePart") then
		model:Destroy()
		return nil
	end
	-- Le dessous du coffre est posé sur le sol, quel que soit le pivot choisi par l'Art.
	local boxCF, size = model:GetBoundingBox()
	local lift = model:GetPivot().Position.Y - (boxCF.Position.Y - size.Y / 2)
	local standCF = baseCF * CFrame.new(0, lift, 0)
	model:PivotTo(standCF)
	local lid = model:FindFirstChild("Lid", true)
	local hingeAttachment = model:FindFirstChild("Hinge", true)
	local hinge: CFrame? = nil
	local lidOffset: CFrame? = nil
	if lid and (lid:IsA("BasePart") or lid:IsA("Model")) and hingeAttachment and hingeAttachment:IsA("Attachment") then
		hinge = hingeAttachment.WorldCFrame
		local lidCF = if lid:IsA("BasePart") then lid.CFrame else (lid :: Model):GetPivot()
		lidOffset = (hinge :: CFrame):Inverse() * lidCF
	end
	local glows: { BasePart } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") and item.Name == "Glow" then
			table.insert(glows, item)
		end
	end
	local lightFound = model:FindFirstChild("LidLight", true)
	local light: PointLight? = if lightFound and lightFound:IsA("PointLight") then lightFound else nil
	if light == nil and glows[1] then
		local created = Instance.new("PointLight")
		created.Name = "LidLight"
		created.Range = 12
		created.Brightness = 0
		created.Shadows = false
		created.Parent = glows[1]
		light = created
	end
	if ice and sparkle then
		frostSparkles(primary)
	end
	model.Parent = Workspace
	local built: Scene = {
		model = model,
		base = primary,
		baseCF = standCF,
		lid = if hinge then lid else nil,
		hinge = hinge,
		lidOffset = lidOffset,
		glows = glows,
		light = light,
		billboard = pityBillboard(primary, pityText, count),
		camera = nil,
	}
	return built
end

-- Ouvre le couvercle de `angle` (0 = fermé) en tournant autour de la charnière ; `shift` : CFrame du coffre secoué.
local function poseChest(s: Scene, shift: CFrame, angle: number)
	s.model:PivotTo(shift)
	local lid, hinge, offset = s.lid, s.hinge, s.lidOffset
	if lid and hinge and offset then
		-- La charnière suit le coffre (même décalage que le pivot).
		local moved = shift * s.baseCF:Inverse() * hinge
		local cf = moved * CFrame.Angles(angle, 0, 0) * offset
		if lid:IsA("BasePart") then
			lid.CFrame = cf
		elseif lid:IsA("Model") then
			lid:PivotTo(cf)
		end
	end
end

local function setLight(s: Scene, color: Color3, brightness: number, fade: number)
	for _, glow in s.glows do
		if fade > 0 then
			TweenService:Create(glow, TweenInfo.new(fade), { Color = color }):Play()
		else
			glow.Color = color
		end
	end
	local light = s.light
	if light then
		light.Color = color
		light.Brightness = brightness
	end
end

local function frameCamera(s: Scene, tweenSeconds: number)
	local camera = Workspace.CurrentCamera
	local p = player()
	local character = if p then p.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if camera == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Custom then
		return -- un autre contrôleur tient la caméra : on ne la touche pas
	end
	s.camera = { kind = camera.CameraType, subject = camera.CameraSubject }
	local chestPos = s.baseCF.Position + Vector3.new(0, 1.5, 0)
	local toChest = (chestPos - root.Position) * Vector3.new(1, 0, 1)
	local forward = if toChest.Magnitude > 0.01 then toChest.Unit else Vector3.new(0, 0, -1)
	local right = forward:Cross(Vector3.yAxis)
	local eye = root.Position - forward * 6 + right * 4.5 + Vector3.new(0, 4, 0)
	local focus = (root.Position + chestPos) / 2 + Vector3.new(0, 0.8, 0)
	local goal = CFrame.lookAt(eye, focus)
	camera.CameraType = Enum.CameraType.Scriptable
	if tweenSeconds > 0 then
		TweenService
			:Create(
				camera,
				TweenInfo.new(tweenSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = goal }
			)
			:Play()
	else
		camera.CFrame = goal
	end
end

local function releaseCamera(s: Scene)
	local saved = s.camera
	local camera = Workspace.CurrentCamera
	if saved and camera and camera.CameraType == Enum.CameraType.Scriptable then
		camera.CameraType = saved.kind
		if saved.subject and saved.subject.Parent then
			camera.CameraSubject = saved.subject
		end
	end
	s.camera = nil
end

-- Le coffre redescend dans la neige puis disparaît ; caméra et commandes rendues.
local function clearScene()
	local s = scene
	scene = nil
	if s == nil then
		return
	end
	releaseCamera(s)
	local lock = deps.lockControls
	if lock then
		pcall(lock, false)
	end
	local billboard = s.billboard
	if billboard then
		billboard:Destroy()
	end
	if Components.reducedMotion() then
		s.model:Destroy()
		return
	end
	local from = s.model:GetPivot()
	local started = os.clock()
	local connection: RBXScriptConnection? = nil
	connection = RunService.Heartbeat:Connect(function()
		local share = math.clamp((os.clock() - started) / 0.4, 0, 1)
		if s.model.Parent == nil or share >= 1 then
			s.model:Destroy()
			if connection then
				connection:Disconnect()
			end
			return
		end
		s.model:PivotTo(from * CFrame.new(0, -SINK * share * share, 0))
	end)
end

-- ===== Bouton « Passer » de la scène dans le monde =====

local function ensureSkip(): TextButton?
	local existing = skipButton
	if existing then
		return existing
	end
	local p = player()
	if p == nil then
		return nil
	end
	local playerGui = p:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local screen = Components.scaledScreen(
		playerGui,
		"MET_ChestWorld",
		WORLD_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	local button = RefonteKit.Button(screen.root, C.SkipHint.Gamepad, K.PaperLight, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -SZ.SafeX, 1, -SZ.SafeY),
		Size = UDim2.fromOffset(190, 50),
	})
	CarnetKit.DressButton(button)
	button.Activated:Connect(function()
		local skip = worldSkip
		if skip then
			skip()
		end
	end)
	skipGui = screen.gui
	skipButton = button
	return button
end

local function showSkip(on: boolean)
	local button = ensureSkip()
	local screen = skipGui
	if button == nil or screen == nil then
		return
	end
	screen.Enabled = on
	if on then
		button.Text = (C.SkipHint :: any)[RefonteKit.Device(deps.input)] or C.Skip
		previousSelection = GuiService.SelectedObject
		if RefonteKit.Device(deps.input) == "Gamepad" then
			GuiService.SelectedObject = button
		end
	else
		local selected = GuiService.SelectedObject
		if selected == nil or selected == button then
			GuiService.SelectedObject = if previousSelection and previousSelection.Parent
				then previousSelection
				else nil
		end
		previousSelection = nil
	end
end

local function stopWorld()
	worldSkip = nil
	if stepConnection then
		stepConnection:Disconnect()
		stepConnection = nil
	end
	if inputConnection then
		inputConnection:Disconnect()
		inputConnection = nil
	end
	showSkip(false)
end

-- ===== Déroulé =====

local pump: () -> ()

local function finish(entry: Entry)
	clearScene()
	if current == entry then
		current = nil
	end
	local callback = entry.callbacks.onClosed
	if callback then
		task.spawn(callback)
	end
	pump()
end

-- Relais : la révélation (1 coffre) ou les bandes (2 à 10). La scène du monde reste en fond jusqu'à la fermeture.
local function handoff(entry: Entry, o: ChestOpeningRules.Options)
	stopWorld()
	local results = entry.batch.results
	local cb = entry.callbacks
	if #results == 1 then
		local item = table.clone(results[1]) :: any
		item.fromChest = true
		item.fast = o.fast == true or o.short == true
		local p = player()
		if p and RarityRevealRules.Rank(item.rarity) >= RarityRevealRules.LimitedRank then
			RarityBeam.Show(p, item.rarity, false)
		end
		local onPlace, onEquip, onBag = cb.onPlace, cb.onEquip, cb.onBag
		RarityReveal.Play(item, {
			onPlace = if onPlace
				then function()
					onPlace(1)
				end
				else nil,
			onEquip = if onEquip
				then function()
					onEquip(1)
				end
				else nil,
			onBag = if onBag
				then function(slot: number?)
					onBag(1, slot)
				end
				else nil,
			onClosed = function()
				finish(entry)
			end,
		})
	else
		local spec = chestSpec(entry.batch.kind)
		local kindOf = entry.batch.kind
		local againCount, onAgain = deps.againCount, deps.onAgain
		ChestStrips.Play({
			kind = entry.batch.kind,
			odds = if spec then spec.odds else nil,
			results = results,
		}, {
			onPlace = cb.onPlace,
			onEquip = cb.onEquip,
			onBag = cb.onBag,
			onClosed = function()
				finish(entry)
			end,
			-- DEC-097 point 28.1 : « Ouvrir encore », même coffre (réserve relue au résumé, UI/ChestPicker).
			againCount = if againCount and kindOf
				then function(): number
					local ok, value = pcall(againCount, kindOf)
					return if ok and typeof(value) == "number" then value else 0
				end
				else nil,
			onAgain = if onAgain and kindOf
				then function(count: number)
					local ok, err = pcall(onAgain, kindOf, count)
					if not ok then
						warn(`[ChestOpening] Ouvrir encore : {err}`)
					end
				end
				else nil,
		}, o)
	end
end

local function start(entry: Entry)
	current = entry
	local o = options()
	local results = entry.batch.results
	local final = if #results == 1 then results[1].rarity else ChestOpeningRules.BestRarity(results :: any)
	-- Coffre de glace (DEC-119 / DEC-120) : son titre remplace la ligne de garantie (il n'en a pas).
	local iceTitle = ChestLaunchRules.IceTitle(entry.batch.ice, C.Ice)
	if o.fast == true then
		local toast = deps.toast
		if iceTitle and toast then
			pcall(toast, iceTitle)
		end
		handoff(entry, o)
		return
	end
	local plate = if iceTitle then iceTitle else ChestOpening.PityLine(entry.batch.kind, entry.batch.pityCounters)
	local sparkle = iceTitle ~= nil and o.reducedMotion ~= true and (o.visualEffects or "Full") ~= "Off"
	local s = spawnChest(entry.batch.kind, #results, plate, iceTitle ~= nil, sparkle)
	if s == nil then
		handoff(entry, o)
		return
	end
	local sc: Scene = s
	scene = sc
	local lock = deps.lockControls
	if lock then
		pcall(lock, true)
	end
	local plan = ChestOpeningRules.WorldPlan(final, o)
	local revealPlan = RarityRevealRules.Plan(final, { reducedMotion = o.reducedMotion })
	local spec = chestSpec(entry.batch.kind)
	local steps = ChestOpeningRules.LidSteps(
		final,
		ChestOpeningRules.LidBase(if spec then spec.odds else nil),
		plan.shake,
		Random.new()
	)
	frameCamera(sc, if plan.cameraTween then plan.appear else 0)
	local shown = ""
	local thud, creak, done = false, false, false
	local hasMotion = plan.chestShake
	local appearFrom = if hasMotion then CFrame.new(0, -SINK, 0) else CFrame.new()
	poseChest(sc, sc.baseCF * appearFrom, 0)
	setLight(sc, RarityRevealRules.Color(steps[1].rarity), 0, 0)
	worldStart = os.clock()
	local function finishWorld()
		if done then
			return
		end
		done = true
		poseChest(sc, sc.baseCF, LID_ANGLE)
		setLight(sc, RarityRevealRules.Color(final), 8, 0)
		handoff(entry, o)
	end
	worldSkip = function()
		if os.clock() - worldStart >= SKIP_GUARD then
			finishWorld()
		end
	end
	stepConnection = RunService.RenderStepped:Connect(function()
		local ok, err = pcall(function()
			if done then
				return
			end
			local t = os.clock() - worldStart
			if t < plan.appear then
				local u = t / plan.appear
				local rise = if hasMotion then CFrame.new(0, -SINK * (1 - u) ^ 2, 0) else CFrame.new()
				poseChest(sc, sc.baseCF * rise, 0)
				return
			end
			if not thud then
				thud = true
				Feedback.PlayTone("ChestThud", 0.7, 1)
				if revealPlan.riseSound then
					Feedback.PlayTone(revealPlan.riseSound, revealPlan.soundVolume * 0.6, 1)
				end
			end
			local ts = t - plan.appear
			if ts < plan.shake then
				local share = ts / math.max(0.01, plan.shake)
				local wobble = if hasMotion
					then math.sin(share * math.max(1, revealPlan.chestShakes + 2) * math.pi * 2) * math.rad(
						2 + 6 * share
					)
					else 0
				poseChest(sc, sc.baseCF * CFrame.Angles(0, 0, wobble), 0)
				local rarity = ChestOpeningRules.LidRarityAt(steps, ts)
				if rarity ~= shown then
					local first = shown == ""
					shown = rarity
					setLight(sc, RarityRevealRules.Color(rarity), 1 + 2 * share, plan.lightFade)
					if not first then
						Feedback.PlayTone("ChestClimb", 0.6, 0.9 + 0.1 * RarityRevealRules.Rank(rarity))
						Feedback.PlayPulses({ { motor = "Small", intensity = 0.4, ms = 60 } }, 1)
					end
				else
					local light = sc.light
					if light then
						light.Brightness = 1 + 2 * share
					end
				end
				return
			end
			local to = t - plan.appear - plan.shake
			if not creak then
				creak = true
				Feedback.PlayTone("ChestCreak", 0.8, 1)
			end
			local u = math.clamp(to / math.max(0.01, plan.open), 0, 1)
			poseChest(sc, sc.baseCF, LID_ANGLE * (1 - (1 - u) ^ 3))
			local light = sc.light
			if light then
				light.Brightness = 3 + 5 * u
			end
			if u >= 1 then
				finishWorld()
			end
		end)
		if not ok then
			warn(`[ChestOpening] {err}`)
			finishWorld()
		end
	end)
	inputConnection = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		local key = input.KeyCode
		if
			key == Enum.KeyCode.ButtonB
			or key == Enum.KeyCode.Escape
			or (
				(key == Enum.KeyCode.Space or key == Enum.KeyCode.Return or key == Enum.KeyCode.Backspace)
				and not processed
			)
		then
			local skip = worldSkip
			if skip then
				skip()
			end
		end
	end)
	showSkip(true)
end

pump = function()
	if current ~= nil or #queue == 0 then
		return
	end
	local reason = ChestOpening.BlockReason()
	if reason ~= nil then
		if not waitNoticeShown and reason ~= "Window" then
			waitNoticeShown = true
			local toast = deps.toast
			if toast then
				pcall(toast, ChestOpening.BlockText(reason))
			end
		end
		if not waiting then
			waiting = true
			task.delay(WAIT_STEP, function()
				waiting = false
				pump()
			end)
		end
		return
	end
	waitNoticeShown = false
	local entry = table.remove(queue, 1) :: Entry
	local ok, err = pcall(start, entry)
	if not ok then
		warn(`[ChestOpening] {err}`)
		stopWorld()
		clearScene()
		current = nil
	end
end

function ChestOpening.Init(dependencies: Deps)
	deps = dependencies
	ChestStrips.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
end

function ChestOpening.SetPreferences(values: { fast: boolean?, short: boolean? })
	if typeof(values) ~= "table" then
		return
	end
	if values.fast ~= nil then
		prefs.fast = values.fast == true
	end
	if values.short ~= nil then
		prefs.short = values.short == true
	end
end

function ChestOpening.SetPool(pool: any)
	ChestStrips.SetPool(pool)
end

-- Lot de résultats DÉJÀ tirés par le serveur. Plus de 10 : découpé en lots de 10, ouverts l'un après l'autre.
function ChestOpening.Play(batch: Batch, callbacks: Callbacks?)
	if typeof(batch) ~= "table" or typeof(batch.results) ~= "table" or #batch.results == 0 then
		return
	end
	if not RunService:IsClient() or player() == nil then
		return
	end
	local results = batch.results
	local max = ChestOpeningRules.MaxBatch
	for from = 1, #results, max do
		local chunk = table.move(results, from, math.min(#results, from + max - 1), 1, {})
		local offset = from - 1
		local cb: Callbacks = callbacks or {}
		local onPlace, onEquip, onBag = cb.onPlace, cb.onEquip, cb.onBag
		local last = from + max > #results
		table.insert(queue, {
			batch = {
				kind = batch.kind,
				results = chunk,
				pityCounters = if from == 1 then batch.pityCounters else nil,
				ice = if typeof(batch.ice) == "string" and batch.ice ~= "" then batch.ice else nil,
			},
			callbacks = {
				onPlace = if onPlace
					then function(index: number)
						onPlace(index + offset)
					end
					else nil,
				onEquip = if onEquip
					then function(index: number)
						onEquip(index + offset)
					end
					else nil,
				onBag = if onBag
					then function(index: number, slot: number?)
						onBag(index + offset, slot)
					end
					else nil,
				onClosed = if last then cb.onClosed else nil,
			},
		})
	end
	pump()
end

function ChestOpening.IsOpen(): boolean
	return current ~= nil
end

return ChestOpening
