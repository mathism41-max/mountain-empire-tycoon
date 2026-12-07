--!strict
-- CinematicController : outil de caméra des cinématiques côté client (D12) : joue un plan de Config/Cinematics, passable d'une touche, vu par ce joueur seul ; arrivée au chargement (longue au premier lancement, courte ensuite). Propriétaire : lead-luau-developer.
--
-- Règles D12 (DEC-015, DEC-016 ; docs/TechnicalArchitecture.md §8 decies) :
-- - Jouée dans le moteur, caméra LOCALE (Workspace.CurrentCamera en Scriptable) : aucun autre joueur n'est touché, le
--   serveur et la station continuent de tourner (visiteurs, revenus : rien n'est mis en pause côté serveur).
-- - Passable d'une touche : action SkipCinematic du contexte Cinematic (Croix ou Rond, Espace, Entrée, clic gauche) et
--   bouton tactile « Passer » (InputBinding.UIButton, repli Activated). Ignoré pendant Cinematics.SkipGrace s.
-- - Mouvements réduits : GuiService.ReducedMotionEnabled (réglage d'accessibilité de Roblox, lu sous pcall : À VÉRIFIER
--   en Studio ; repli UserGameSettings.ReducedMotion) OU confort « réduire les secousses » du joueur
--   (CinematicRules.IsReduced) : trajets lents, fondus au lieu des vols rapides, champ de vision fixe.
-- - Réglage « Cinématiques » (Settings.cinematics) : complètes / courtes / désactivées (CinematicRules.Choose).
-- - Pendant la lecture : BuildController.SetPaused("Cinematic") (construction, caméra et personnage figés, comme le menu),
--   HUD masqué (HudController écoute Started / Ended), écran Paramètres ignoré (MenuController), bandes noires, fondu.
-- - Rendu (constat du 2026-12-06) : la caméra reste entre MinClearance et MaxAboveGround (280) studs au-dessus du sol à
--   chaque image (rayon sur le terrain ; repli : relief du gabarit Config/ValleyTemplate) ; le terrain des points
--   lointains est demandé au moteur avant le départ (RequestStreamAroundAsync, écran noir au plus StreamTimeout s).
-- - Indicateur « déjà vu » : à la fin (jouée ou passée) d'un plan qui en porte un (arrivée du premier lancement), et
--   aussi quand le réglage la désactive, le client envoie CinematicSeen(id) ; le serveur l'enregistre (CinematicService)
--   et met à jour l'attribut Player CinematicsSeen. Aucun effet de jeu (sauf « FirstGlow » : fin de la mission 1.3,
--   seulement si elle est ouverte côté serveur ; StoryController).
-- - Textes : UI/Strings.Cinematic (ui-ux) s'il existe, sinon repli local (FALLBACK_TEXT, mêmes clés).
--
-- API publique (client) :
--   CinematicController.Started : Signal<(Info)>     -- après le gel, avant la première image
--   CinematicController.Ended : Signal<(Info)>       -- caméra rendue (info.skipped = passée)
--   CinematicController.Play(planId, options?): boolean   -- options = { short: boolean?, first: boolean? } ; false si
--                                                          -- une cinématique joue déjà, plan inconnu ou vallée absente
--   CinematicController.Skip()
--   CinematicController.IsPlaying(): boolean
--   CinematicController.IsReducedMotion(): boolean
--   CinematicController.IsArrivalDone(): boolean   -- arrivée du chargement finie (jouée, passée, désactivée ou
--                                                   -- impossible) : le cadeau du jour attend ce moment (2026-12-07)
--   CinematicController.ArrivalDone : Signal<()>

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local CinematicRules = require(Utilities:WaitForChild("CinematicRules"))
local Cinematics = require(Config:WaitForChild("Cinematics"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local World = require(Config:WaitForChild("World"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

export type Info = {
	id: string, -- identifiant du plan (Config/Cinematics.Plans)
	short: boolean,
	reduced: boolean,
	first: boolean, -- arrivée du premier lancement
	skipped: boolean, -- passée par le joueur (Ended seulement)
}

export type PlayOptions = { short: boolean?, first: boolean? }

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local SATTR = ClientContract.SlopeAttributes
local LATTR = ClientContract.LiftAttributes
local BATTR = ClientContract.BuildingAttributes

local RENDER_STEP_NAME = "MET_Cinematic"
local PAUSE_REASON = "Cinematic"
local GUI_NAME = "MET_Cinematic"
local SETTINGS_WAIT = 6 -- secondes : SettingsController a lui-même un repli à 5 s
local TITLE_SECONDS = 3.5 -- durée d'affichage du titre (premier lancement / retour)
local ARRIVAL_MAX_SECONDS = 120 -- au-delà, l'arrivée est considérée comme finie (cadeau du jour, garde-fou)
local RAY_TOP = 2000 -- studs au-dessus de l'Origin d'où part le rayon du sol (au-dessus du massif : ≈ 830)

-- Textes de repli (clés proposées pour UI/Strings.Cinematic, ui-ux).
local FALLBACK_TEXT: { [string]: string } = table.freeze({
	Skip = "Passer",
	SkipHintPrefix = "Passer : ",
	KeyGamepad = "Croix",
	KeyKeyboard = "Espace",
	ArrivalTitle = "Ta vallée t'attend",
	ReturnTitle = "Bon retour dans ta station",
	Welcome = "Bienvenue ! Suis le guide en bas de l'écran.",
})

local function text(key: string): string
	local source = (Strings :: any).Cinematic
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else FALLBACK_TEXT[key]
end

local CinematicController = {}

CinematicController.Started = Signal.new() :: Signal.Signal<Info>
CinematicController.Ended = Signal.new() :: Signal.Signal<Info>
CinematicController.ArrivalDone = Signal.new() :: Signal.Signal<()>
CinematicController.Text = text -- pour HudController (message de bienvenue)

local player = Players.LocalPlayer

type Playback = {
	timeline: CinematicRules.Timeline,
	info: Info,
	startedAt: number,
	skipAt: number?, -- os.clock() de la demande de passage (fondu au noir en cours)
	finished: boolean,
	savedFov: number,
	groundAt: (x: number, z: number) -> number?,
}

local playing: Playback? = nil
local starting = false
local arrivalDone = false -- arrivée du chargement terminée (ou abandonnée)

type Overlay = {
	gui: ScreenGui,
	fade: Frame,
	top: Frame,
	bottom: Frame,
	hint: TextLabel,
	skipButton: TextButton,
	title: TextLabel,
}
local overlay: Overlay? = nil

-- ===== Mouvements réduits =====

local function robloxReducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	if ok and typeof(value) == "boolean" then
		return value
	end
	local okSettings, fallback = pcall(function(): any
		return (UserSettings():GetService("UserGameSettings") :: any).ReducedMotion
	end)
	return okSettings and fallback == true
end

function CinematicController.IsReducedMotion(): boolean
	local settings = if SettingsController.IsLoaded() then SettingsController.Get() else nil
	return CinematicRules.IsReduced(robloxReducedMotion(), settings)
end

-- ===== Superposition (bandes noires, fondu, indication pour passer, titre) =====

local function make(className: string, props: { [string]: any }, parent: Instance?): Instance
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function buildOverlay(): Overlay
	local existing = overlay
	if existing and existing.gui.Parent ~= nil then
		return existing
	end
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", {
		Name = GUI_NAME,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 20, -- au-dessus du HUD
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}) :: ScreenGui
	local function bar(name: string, anchorY: number): Frame
		return make("Frame", {
			Name = name,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, anchorY),
			Position = UDim2.fromScale(0, anchorY),
			Size = UDim2.fromScale(1, Cinematics.Letterbox),
			ZIndex = 1,
		}, gui) :: Frame
	end
	local top = bar("Top", 0)
	local bottom = bar("Bottom", 1)
	local fade = make("Frame", {
		Name = "Fade",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		ZIndex = 5,
	}, gui) :: Frame
	local hint = make("TextLabel", {
		Name = "SkipHint",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0.96, 0, 1 - Cinematics.Letterbox / 2, 0),
		Size = UDim2.fromScale(0.3, Cinematics.Letterbox * 0.5),
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		TextColor3 = Color3.fromHex("C9D6EA"),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		ZIndex = 6,
	}, gui) :: TextLabel
	make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 14 }, hint)
	local skipButton = make("TextButton", {
		Name = "SkipButton",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0.96, 0, 1 - Cinematics.Letterbox / 2, 0),
		Size = UDim2.fromScale(0.16, Cinematics.Letterbox * 0.7),
		BackgroundColor3 = Color3.fromHex("1B2A4E"),
		BackgroundTransparency = 0.1,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.fromHex("F4F7FB"),
		Text = text("Skip"),
		Visible = false,
		ZIndex = 7,
	}, gui) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, skipButton)
	make("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 14 }, skipButton)
	local title = make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.7, 0.07),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.fromHex("F4F7FB"),
		TextStrokeTransparency = 0.6,
		TextTransparency = 1,
		Text = "",
		ZIndex = 6,
	}, gui) :: TextLabel
	make("UITextSizeConstraint", { MaxTextSize = 56, MinTextSize = 18 }, title)
	skipButton.Activated:Connect(function()
		CinematicController.Skip()
	end)
	InputController.BindUIButton("SkipCinematic", skipButton)
	gui.Parent = playerGui
	local created: Overlay = {
		gui = gui,
		fade = fade,
		top = top,
		bottom = bottom,
		hint = hint,
		skipButton = skipButton,
		title = title,
	}
	overlay = created
	return created
end

local function refreshSkipHint(current: Overlay)
	local device = InputController.GetDevice()
	current.skipButton.Visible = device == "Touch"
	current.hint.Visible = device ~= "Touch"
	local key = if device == "Gamepad" then text("KeyGamepad") else text("KeyKeyboard")
	current.hint.Text = text("SkipHintPrefix") .. key
end

-- Noir complet tout de suite (avant le chargement des points lointains), bandes en place.
local function showCover(current: Overlay)
	current.gui.Enabled = true
	current.fade.BackgroundTransparency = 0
	current.title.TextTransparency = 1
	refreshSkipHint(current)
end

-- ===== Monde : vallée, sol, personnage, station =====

type ValleyRefs = { model: Model, origin: CFrame }

local function valleyRefs(): ValleyRefs?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" or index < 1 then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	if model == nil or not model:IsA("Model") then
		return nil
	end
	local originAttr = model:GetAttribute(VATTR.OriginCFrame)
	local originPart = model:FindFirstChild(World.OriginName)
	local origin = if typeof(originAttr) == "CFrame"
		then originAttr
		elseif originPart and originPart:IsA("BasePart") then originPart.CFrame
		else nil
	if origin == nil then
		return nil
	end
	return { model = model, origin = origin }
end

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include

-- Sol réel (rayon sur le terrain chargé) ; repli : relief du gabarit (identique au terrain dans le gabarit, D2).
local function makeGroundAt(origin: CFrame): (x: number, z: number) -> number?
	terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
	local s = World.StudsPerMeter
	return function(x: number, z: number): number?
		local top = origin.Y + RAY_TOP
		local hit = Workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -2 * RAY_TOP, 0), terrainParams)
		if hit then
			return hit.Position.Y
		end
		local relative = origin:PointToObjectSpace(Vector3.new(x, origin.Y, z))
		return origin.Y + ValleyTemplate.HeightMeters(relative.X / s, relative.Z / s) * s
	end
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function stationPoints(model: Model): { Vector2 }
	local points: { Vector2 } = {}
	local station = model:FindFirstChild(World.StationName)
	if station == nil then
		return points
	end
	local function add(child: Instance, xName: string, zName: string)
		local x, z = child:GetAttribute(xName), child:GetAttribute(zName)
		if typeof(x) == "number" and typeof(z) == "number" and x == x and z == z then
			table.insert(points, Vector2.new(x, z))
		end
	end
	for _, child in station:GetChildren() do
		if child:GetAttribute(BATTR.BuildingId) ~= nil then
			add(child, BATTR.X, BATTR.Z)
		elseif child:GetAttribute(SATTR.SlopeId) ~= nil then
			add(child, SATTR.StartX, SATTR.StartZ)
			add(child, SATTR.EndX, SATTR.EndZ)
		elseif child:GetAttribute(LATTR.LiftId) ~= nil then
			add(child, LATTR.BottomX, LATTR.BottomZ)
			add(child, LATTR.TopX, LATTR.TopZ)
		end
	end
	return points
end

local function buildingZoneCenter(): Vector2
	local s = World.StudsPerMeter
	for _, zone in ValleyTemplate.Zones do
		if zone.kind == "Building" then
			return (zone.min + zone.max) / 2 * s
		end
	end
	return Vector2.zero
end

local function makeContext(refs: ValleyRefs, groundAt: (number, number) -> number?): CinematicRules.Context
	local s = World.StudsPerMeter
	local spawn = refs.model:FindFirstChild(World.SpawnName)
	local spawnLocal = ValleyTemplate.Spawn * s
	local fallback = if spawn and spawn:IsA("BasePart")
		then spawn.CFrame
		else refs.origin * CFrame.new(spawnLocal.X, 3, spawnLocal.Y) * CFrame.Angles(0, math.pi, 0)
	local root = rootPart()
	local map = Workspace:FindFirstChild(World.MapName)
	local massifModel = if map then map:FindFirstChild("Massif") else nil
	local summit = if massifModel then massifModel:FindFirstChild("Summit") else nil
	return {
		studsPerMeter = s,
		origin = refs.origin,
		character = if root then root.CFrame else nil,
		characterFallback = fallback,
		stationCenter = CinematicRules.StationCenter(stationPoints(refs.model)),
		stationFallback = buildingZoneCenter(),
		massif = if summit and summit:IsA("BasePart") then summit.Position else nil,
		groundAt = groundAt,
	}
end

-- Demande au moteur le terrain des points lointains (StreamingEnabled), en parallèle, au plus StreamTimeout s.
local function streamAhead(refs: ValleyRefs, timeline: CinematicRules.Timeline)
	if not Workspace.StreamingEnabled then
		return
	end
	local targets: { Vector3 } = {}
	local s = World.StudsPerMeter
	for _, point in Cinematics.StreamAheadMeters do
		table.insert(targets, (refs.origin * CFrame.new(point.X * s, 0, point.Y * s)).Position)
	end
	-- Plus la clé la plus éloignée du personnage (survol de la station).
	local farthest: Vector3? = nil
	local root = rootPart()
	local from = if root then root.Position else refs.origin.Position
	for _, key in timeline.keys do
		if farthest == nil or (key.position - from).Magnitude > (farthest - from).Magnitude then
			farthest = key.position
		end
	end
	if farthest then
		table.insert(targets, farthest)
	end
	local pending = #targets
	for _, target in targets do
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(target, Cinematics.StreamTimeout)
			end)
			pending -= 1
		end)
	end
	local deadline = os.clock() + Cinematics.StreamTimeout
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

-- ===== Lecture =====

local function setTitle(current: Overlay, playback: Playback, t: number)
	local shown = playback.info.first or playback.info.id == "ArrivalReturn"
	if not shown then
		current.title.TextTransparency = 1
		return
	end
	current.title.Text = if playback.info.first then text("ArrivalTitle") else text("ReturnTitle")
	-- Apparition après le fondu d'entrée, disparition douce.
	local start = Cinematics.FadeIn
	local alpha = math.min(math.clamp((t - start) / 0.6, 0, 1), math.clamp((start + TITLE_SECONDS - t) / 0.6, 0, 1))
	current.title.TextTransparency = 1 - alpha
end

local function finish(playback: Playback, skipped: boolean)
	if playback.finished then
		return
	end
	playback.finished = true
	RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	InputController.SetContext("Cinematic", false)
	InputController.ResetStates({ "SkipCinematic" })
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = playback.savedFov
	end
	BuildController.SetPaused(PAUSE_REASON, false)
	playing = nil
	local seenId = playback.timeline.seenId
	if seenId and playback.info.first then
		Net.FireServer(Network.Names.CinematicSeen, seenId)
	end
	local info = table.clone(playback.info)
	info.skipped = skipped
	local current = overlay
	if current then
		current.title.TextTransparency = 1
		current.top.Visible = false
		current.bottom.Visible = false
		current.hint.Visible = false
		current.skipButton.Visible = false
		if skipped then
			-- Retour de l'image en fondu (la caméra du jeu est déjà en place derrière le noir).
			task.spawn(function()
				local from = os.clock()
				while os.clock() - from < Cinematics.SkipFade and playing == nil do
					current.fade.BackgroundTransparency = math.clamp((os.clock() - from) / Cinematics.SkipFade, 0, 1)
					task.wait()
				end
				if playing == nil then
					current.gui.Enabled = false
				end
			end)
		else
			current.gui.Enabled = false
		end
	end
	CinematicController.Ended:Fire(info)
end

local function step(_dt: number)
	local playback = playing
	if playback == nil or playback.finished then
		return
	end
	local now = os.clock()
	local t = now - playback.startedAt
	local frame = CinematicRules.Sample(playback.timeline, t)
	local position = CinematicRules.ClampHeight(frame.position, playback.groundAt(frame.position.X, frame.position.Z))
	local camera = Workspace.CurrentCamera
	if camera then
		local look = frame.look
		if (look - position).Magnitude < 1e-3 then
			look = position + camera.CFrame.LookVector
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(position, look)
		camera.FieldOfView = frame.fov
	end
	local fade = frame.fade
	local skipAt = playback.skipAt
	if skipAt then
		local skipFade = math.clamp((now - skipAt) / Cinematics.SkipFade, 0, 1)
		fade = math.max(fade, skipFade)
		if skipFade >= 1 then
			local current = overlay
			if current then
				current.fade.BackgroundTransparency = 0
			end
			finish(playback, true)
			return
		end
	end
	local current = overlay
	if current then
		current.fade.BackgroundTransparency = 1 - fade
		setTitle(current, playback, t)
	end
	if t >= playback.timeline.duration then
		finish(playback, false)
	end
end

function CinematicController.IsPlaying(): boolean
	return playing ~= nil or starting
end

function CinematicController.Skip()
	local playback = playing
	if playback == nil or playback.finished or playback.skipAt ~= nil then
		return
	end
	if os.clock() - playback.startedAt < Cinematics.SkipGrace then
		return
	end
	playback.skipAt = os.clock()
end

local function run(planId: string, options: PlayOptions?): boolean
	local plan = Cinematics.Plans[planId]
	local refs = valleyRefs()
	if plan == nil or refs == nil then
		warn(`[Cinematic] {planId} non joué : plan inconnu ou vallée absente`)
		return false
	end
	local short = options ~= nil and options.short == true
	local first = options ~= nil and options.first == true
	local reduced = CinematicController.IsReducedMotion()
	local current = buildOverlay()
	BuildController.SetPaused(PAUSE_REASON, true)
	showCover(current)
	current.top.Visible = true
	current.bottom.Visible = true
	local groundAt = makeGroundAt(refs.origin)
	-- Première construction pour connaître les points lointains, chargement, puis construction définitive (sol réel).
	local draft = CinematicRules.Build(plan, short, makeContext(refs, groundAt), reduced)
	streamAhead(refs, draft)
	local timeline = CinematicRules.Build(plan, short, makeContext(refs, groundAt), reduced)
	local camera = Workspace.CurrentCamera
	local playback: Playback = {
		timeline = timeline,
		info = { id = planId, short = short, reduced = reduced, first = first, skipped = false },
		startedAt = os.clock(),
		finished = false,
		savedFov = if camera then camera.FieldOfView else Cinematics.DefaultFov,
		groundAt = groundAt,
	}
	playing = playback
	InputController.ResetStates({ "SkipCinematic" })
	InputController.SetContext("Cinematic", true)
	CinematicController.Started:Fire(table.clone(playback.info))
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 2, step)
	return true
end

function CinematicController.Play(planId: string, options: PlayOptions?): boolean
	if playing ~= nil or starting or Cinematics.Plans[planId] == nil then
		return false
	end
	starting = true
	task.spawn(function()
		local ok, result = pcall(run, planId, options)
		starting = false
		if not ok or result ~= true then
			if not ok then
				warn(`[Cinematic] {planId} : {result}`)
			end
			BuildController.SetPaused(PAUSE_REASON, false)
			local current = overlay
			if current then
				current.gui.Enabled = false
			end
		end
	end)
	return true
end

-- ===== Arrivée (au chargement du profil) =====

-- Attend une condition au plus `timeout` s (vérifiée toutes les 0,2 s).
local function waitFor(condition: () -> boolean, timeout: number): boolean
	local deadline = os.clock() + timeout
	while not condition() do
		if os.clock() > deadline then
			return false
		end
		task.wait(0.2)
	end
	return true
end

local function markArrivalDone()
	if arrivalDone then
		return
	end
	arrivalDone = true
	CinematicController.ArrivalDone:Fire()
end

local function playArrival()
	local loaded = waitFor(function()
		return player:GetAttribute(ATTR.DataState) == "Loaded"
	end, Cinematics.WaitTimeout)
	if not loaded then
		return
	end
	waitFor(SettingsController.IsLoaded, SETTINGS_WAIT)
	local ready = waitFor(function()
		return valleyRefs() ~= nil and rootPart() ~= nil
	end, Cinematics.WaitTimeout)
	if not ready then
		warn("[Cinematic] Arrivée non jouée : vallée ou personnage absent")
		return
	end
	local seen = CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
	local first = seen.Arrival == nil
	local planId, short = CinematicRules.Choose("Arrival", first, SettingsController.Get().cinematics)
	if planId == nil then
		-- Désactivées : l'arrivée du premier lancement est considérée comme vue (pas de rattrapage plus tard).
		if first then
			Net.FireServer(Network.Names.CinematicSeen, "Arrival")
		end
		return
	end
	if CinematicController.Play(planId, { short = short, first = first }) then
		-- Fin normale, passée ou échec du lancement (sans Ended) : l'arrivée est finie dès que plus rien ne joue.
		waitFor(function()
			return not CinematicController.IsPlaying()
		end, ARRIVAL_MAX_SECONDS)
	end
end

function CinematicController.IsArrivalDone(): boolean
	return arrivalDone
end

function CinematicController.Init() end

function CinematicController.Start()
	local action = InputController.GetAction("SkipCinematic")
	if action then
		action.Pressed:Connect(CinematicController.Skip)
	else
		warn("[Cinematic] Action SkipCinematic absente (Config/InputActions)")
	end
	InputController.DeviceChanged:Connect(function()
		local current = overlay
		if current and playing ~= nil then
			refreshSkipHint(current)
		end
	end)
	task.spawn(function()
		local ok, err = pcall(playArrival)
		if not ok then
			warn(`[Cinematic] arrivée : {err}`)
		end
		markArrivalDone()
	end)
end

return CinematicController
