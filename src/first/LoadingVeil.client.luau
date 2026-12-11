--!strict
-- LoadingVeil (ReplicatedFirst/MET_LoadingVeil) : voile de chargement opaque plein écran posé dès la 1re image, style Carnet de Steve (cuir, logo, flocons qui s'allument tour à tour, étiquette « Chargement… »), levé en fondu une fois le monde prêt autour du point d'apparition. Propriétaire : lead-luau-developer.
--
-- Demande du créateur (2026-12-10) : « quand on ouvre le jeu, la map se met à bugger et les décors apparaissent ».
-- Déroulé :
-- 1. Tout de suite (aucun require avant) : ScreenGui IgnoreGuiInset, DisplayOrder VEIL_ORDER (au-dessus de tout, dont
--    UI/BootScreen 60-64), parenté à PlayerGui, puis ReplicatedFirst:RemoveDefaultLoadingScreen(). Attribut LOCAL du
--    joueur MET_LoadingVeil = "Up".
-- 2. Règles pures Shared/Utilities/LoadingVeilRules (attendues au plus MaxSeconds) ; contrôle toutes les CHECK_SECONDS :
--    game:IsLoaded(), MET_VeilWorldReady (CinematicController : station chargée par ArrivalLoader, streaming
--    RequestStreamAroundAsync et préchargement de la station compris ; ou arrivée finie / impossible), décors proches
--    préchargés (ici : ContentProvider:PreloadAsync sur les pièces à moins de PreloadRadius studs de l'avatar, au plus
--    PreloadMaxSeconds s), MET_VeilBootReady (BootController : écran de démarrage construit, sauté ou en échec).
-- 3. Levé (Decide = "Lift") ou délai max (MaxSeconds = 20 s, jamais bloqué) : "Lifting", fondu (court si « réduire les
--    mouvements » de Roblox), puis "Done" et le ScreenGui est détruit ; ligne « [LoadingVeil] » dans la sortie.
--    UI/BootScreen attend "Done" avant d'ouvrir l'avertissement des flashs (LoadingVeilRules.BootMayProceed).
-- Chargement du début allongé (consigne du créateur du 2026-12-11) : heure de la 1re image posée dans l'attribut LOCAL
-- MET_LoadStartedAt (ClientContract.StartupLoadAttributes.StartedAt : la durée du chargement se compte depuis ici) ;
-- dès que l'écran de démarrage couvre (MET_VeilBootCovers, BootController), le voile se lève sans attendre le monde :
-- l'écran de démarrage (astuces, barre) couvre tout le chargement de la carte (client/Cinematic/ArrivalLoader).
-- Affichage seulement : rien n'est envoyé au serveur. Le réglage « réduire les mouvements » du jeu n'est pas encore
-- chargé à ce moment : seul celui de Roblox (GuiService.ReducedMotionEnabled, lu sous pcall) compte ; il fige le logo et
-- les flocons et raccourcit le fondu.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Recopié de LoadingVeilRules.Attributes.State : le voile est posé avant que Shared ne soit répliqué.
local STATE_ATTRIBUTE = "MET_LoadingVeil"
-- Recopié de ClientContract.StartupLoadAttributes.StartedAt (même raison).
local STARTED_AT_ATTRIBUTE = "MET_LoadStartedAt"
local GUI_NAME = "MET_LoadingVeil"
local VEIL_ORDER = 1000
local CHECK_SECONDS = 0.1
local FALLBACK_MAX_SECONDS = 20 -- si les règles ne sont pas trouvées (même valeur que LoadingVeilRules.MaxSeconds)

-- Couleurs et polices du Carnet (UI/CarnetTheme, recopiées : le module client n'existe pas encore ici).
local LEATHER = Color3.fromHex("6E4326")
local LEATHER_DARK = Color3.fromHex("45281A")
local PAPER = Color3.fromHex("F2E4C4")
local BRASS = Color3.fromHex("B8924A")
local BRASS_DARK = Color3.fromHex("7C5C26")
local INK = Color3.fromHex("2F2216")
local HAND = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold)
local ENGRAVED = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)

local player = Players.LocalPlayer
local startedAt = os.clock()
player:SetAttribute(STARTED_AT_ATTRIBUTE, startedAt)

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

local function reducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- ===== 1. Voile, tout de suite =====

-- Éléments qui s'effacent au fondu : { objet, propriété, transparence d'origine }.
type Fader = { object: Instance, property: string, base: number }
local faders: { Fader } = {}
local function fades(object: Instance, property: string)
	table.insert(faders, { object = object, property = property, base = (object :: any)[property] })
end

local gui = make("ScreenGui", {
	Name = GUI_NAME,
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = VEIL_ORDER,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = true,
}) :: ScreenGui
pcall(function()
	(gui :: any).ScreenInsets = Enum.ScreenInsets.None
end)

local cover = make("Frame", {
	Name = "Cover",
	Active = true, -- capte les clics : rien n'est touché derrière
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1),
	ZIndex = 1,
}, gui) :: Frame
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, LEATHER_DARK),
		ColorSequenceKeypoint.new(0.5, LEATHER),
		ColorSequenceKeypoint.new(1, LEATHER_DARK),
	}),
}, cover)
fades(cover, "BackgroundTransparency")

-- Logo : titre manuscrit, filet de laiton, « TYCOON » gravé, trois flocons.
local logo = make("Frame", {
	Name = "Logo",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.42),
	Size = UDim2.fromScale(0.62, 0.3),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, cover) :: Frame
local logoScale = make("UIScale", { Scale = 1 }, logo) :: UIScale
local title = make("TextLabel", {
	Name = "Title",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromScale(1, 0.5),
	FontFace = HAND,
	TextScaled = true,
	TextColor3 = PAPER,
	TextStrokeColor3 = LEATHER_DARK,
	TextStrokeTransparency = 0.4,
	Text = "Mountain Empire",
	ZIndex = 3,
}, logo) :: TextLabel
make("UITextSizeConstraint", { MaxTextSize = 96, MinTextSize = 24 }, title)
fades(title, "TextTransparency")
fades(title, "TextStrokeTransparency")
local rule = make("Frame", {
	Name = "Rule",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.56),
	Size = UDim2.new(0.5, 0, 0, 2),
	BackgroundColor3 = BRASS,
	BorderSizePixel = 0,
	ZIndex = 3,
}, logo) :: Frame
fades(rule, "BackgroundTransparency")
local subtitle = make("TextLabel", {
	Name = "Subtitle",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.6),
	Size = UDim2.fromScale(0.5, 0.2),
	FontFace = ENGRAVED,
	TextScaled = true,
	TextColor3 = BRASS,
	Text = "TYCOON",
	ZIndex = 3,
}, logo) :: TextLabel
make("UITextSizeConstraint", { MaxTextSize = 40, MinTextSize = 14 }, subtitle)
fades(subtitle, "TextTransparency")
local flakes: { Frame } = {}
for index = 1, 3 do
	local flake = make("Frame", {
		Name = `Flake{index}`,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, (index - 2) * 22, 0.92, 0),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = PAPER,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, logo) :: Frame
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, flake)
	table.insert(flakes, flake)
end

-- Étiquette de papier « Chargement… » (comme le voile de l'arrivée, client/Cinematic/ArrivalScreen).
local tag = make("Frame", {
	Name = "Tag",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.74),
	Size = UDim2.fromScale(0.24, 0.07),
	BackgroundColor3 = PAPER,
	BorderSizePixel = 0,
	ZIndex = 2,
}, cover) :: Frame
make("UICorner", { CornerRadius = UDim.new(0, 8) }, tag)
make("UISizeConstraint", { MinSize = Vector2.new(200, 42) }, tag)
local tagStroke = make("UIStroke", {
	Color = BRASS_DARK,
	Thickness = 2,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, tag) :: UIStroke
fades(tag, "BackgroundTransparency")
fades(tagStroke, "Transparency")
local tagText = make("TextLabel", {
	Name = "Text",
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.86, 0.7),
	FontFace = HAND,
	TextScaled = true,
	TextColor3 = INK,
	TextXAlignment = Enum.TextXAlignment.Left,
	Text = "Chargement.",
	ZIndex = 3,
}, tag) :: TextLabel
make("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 16 }, tagText)
fades(tagText, "TextTransparency")

gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()
player:SetAttribute(STATE_ATTRIBUTE, "Up")

-- ===== Animation douce (logo qui respire, flocons tour à tour, points de suspension) =====

-- Module Shared/Utilities/LoadingVeilRules, requis dynamiquement plus bas (any : son chemin n'est connu qu'à
-- l'exécution, après la réplication de Shared).
type Rules = any
local rules: Rules? = nil
local reduced = reducedMotion()
local fade = 0 -- 0 = voile plein, 1 = effacé (pendant le fondu)

local function flakeAlpha(t: number, index: number): number
	local current = rules
	return if current then current.DotAlpha(t, index, reduced) else 1
end

local animation = RunService.RenderStepped:Connect(function()
	local t = os.clock() - startedAt
	local current = rules
	logoScale.Scale = if current then current.Breath(t, reduced) else 1
	local dots = if current then current.Dots(t) else 1
	tagText.Text = "Chargement" .. string.rep(".", dots)
	for index, flake in flakes do
		flake.BackgroundTransparency = 1 - flakeAlpha(t, index) * (1 - fade)
	end
end)

-- ===== 2. Attente du monde =====

local nearbyStarted = false
local nearbyDone = false

-- Décors proches : pièces autour de l'avatar (vallée, vestiges, kit du début, station déjà chargés par le streaming).
local function startNearbyPreload(current: Rules)
	nearbyStarted = true
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		nearbyDone = true
		return
	end
	local center = (root :: BasePart).Position
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character :: Instance }
	params.MaxParts = current.PreloadMaxParts
	local ok, parts = pcall(function()
		return Workspace:GetPartBoundsInRadius(center, current.PreloadRadius, params)
	end)
	if not ok or typeof(parts) ~= "table" or #parts == 0 then
		nearbyDone = true
		return
	end
	task.spawn(function()
		local okPreload, err = pcall(function()
			ContentProvider:PreloadAsync(parts :: { Instance })
		end)
		if not okPreload then
			warn(`[LoadingVeil] préchargement des décors : {err}`)
		end
		nearbyDone = true
	end)
	task.delay(current.PreloadMaxSeconds, function()
		nearbyDone = true -- au plus PreloadMaxSeconds s (le préchargement continue en arrière-plan)
	end)
end

local function attribute(name: string): boolean
	return player:GetAttribute(name) == true
end

local function waitForWorld()
	local shared = ReplicatedStorage:WaitForChild("Shared", FALLBACK_MAX_SECONDS)
	local utilities = if shared then shared:WaitForChild("Utilities", FALLBACK_MAX_SECONDS) else nil
	local module = if utilities then utilities:WaitForChild("LoadingVeilRules", FALLBACK_MAX_SECONDS) else nil
	if module == nil or not module:IsA("ModuleScript") then
		warn("[LoadingVeil] règles introuvables : levé au délai max")
		while os.clock() - startedAt < FALLBACK_MAX_SECONDS do
			task.wait(CHECK_SECONDS)
		end
		return
	end
	local current: Rules = require(module :: ModuleScript) :: any
	rules = current
	local names = current.Attributes
	while true do
		local worldReady = attribute(names.WorldReady)
		if worldReady and not nearbyStarted then
			startNearbyPreload(current)
		end
		local input = {
			elapsed = os.clock() - startedAt,
			gameLoaded = game:IsLoaded(),
			worldReady = worldReady,
			nearbyPreloaded = nearbyDone,
			bootReady = attribute(names.BootReady),
			bootCovers = attribute(names.BootCovers),
		}
		local decision = current.Decide(input)
		if decision ~= "Wait" then
			print(current.Summary(decision, input.elapsed, input))
			return
		end
		task.wait(CHECK_SECONDS)
	end
end

-- ===== 3. Fondu vers l'écran suivant =====

local function lift()
	player:SetAttribute(STATE_ATTRIBUTE, "Lifting")
	local current = rules
	local seconds = if current then current.FadeSeconds(reduced) else 0.3
	local from = os.clock()
	while fade < 1 do
		fade = math.clamp((os.clock() - from) / math.max(seconds, 1e-3), 0, 1)
		for _, entry in faders do
			(entry.object :: any)[entry.property] = entry.base + (1 - entry.base) * fade
		end
		task.wait()
	end
	cover.Active = false
end

local ok, err = pcall(function()
	waitForWorld()
	lift()
end)
if not ok then
	warn(`[LoadingVeil] {err}`)
end
-- Toujours : voile retiré et état « Done » (l'écran de démarrage ne l'attend jamais plus).
animation:Disconnect()
gui:Destroy()
player:SetAttribute(STATE_ATTRIBUTE, "Done")
