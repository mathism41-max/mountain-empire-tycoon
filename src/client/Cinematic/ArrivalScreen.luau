--!strict
-- ArrivalScreen : écran de l'arrivée au chargement : voile « carnet » (cuir sombre et étiquette de papier) pendant le chargement de la station, fondu vers la caméra de jeu, titre « Bon retour dans ta station » ~3 s par-dessus le jeu, neige légère dont la densité remonte progressivement. Propriétaire : lead-luau-developer (style à relire par ui-ux).
--
-- Remplace (2026-12-09, décision du Studio Director après le retour PS5 du créateur) la cinématique de retour à
-- caméra volante : plus aucun vol au-dessus de zones non chargées. Pas de noir brutal : le voile est en cuir du
-- carnet (Carnet d'Émile, DEC-076 : UI/CarnetTheme, lu seulement). Toutes les courbes (fondu, titre, densité de la
-- neige) viennent de Utilities/ArrivalRules (pur, testé) ; durées et densité : Config/Cinematics.Arrival.
-- Neige : un émetteur LOCAL (pièce invisible sous la caméra, ni collision ni requête) qui suit la caméra ; densité de
-- départ réduite (SnowStart) pendant que le moteur finit de dessiner, remontée en SnowRamp s, multipliée par le
-- réglage « Flocons et météo » du joueur, puis arrêt progressif après le titre (le jeu n'a pas encore de chute de
-- neige permanente : météo de l'alpha, PHASE4_ALPHA_SPEC §5). Rien n'est envoyé au serveur.
--
-- API (client) :
--   ArrivalScreen.ShowCover(text)          -- voile plein tout de suite (avant le chargement)
--   ArrivalScreen.HideCover()              -- retire le voile sans fondu (une cinématique prend le relais)
--   ArrivalScreen.IsCovering(): boolean
--   ArrivalScreen.Reveal(options)          -- yield : fondu, puis titre ; options = { title: string?, snowPercent: number? }
--   ArrivalScreen.StartSnow(snowPercent)   -- neige seule (sans fondu), s'arrête d'elle-même après SnowRamp + SnowOut

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrivalRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ArrivalRules"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))

local CarnetTheme = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("CarnetTheme"))

export type RevealOptions = { title: string?, snowPercent: number? }

local ArrivalScreen = {}

local CONFIG = Cinematics.Arrival
local K = CarnetTheme.Colors
local GUI_NAME = "MET_Arrival"
local SNOW_BIND = "MET_ArrivalSnow"
local SNOW_LIFETIME_MAX = 4.5
local DOTS_SECONDS = 0.45

local player = Players.LocalPlayer

type Screen = {
	gui: ScreenGui,
	cover: Frame,
	tag: Frame,
	tagStroke: UIStroke,
	tagText: TextLabel,
	card: Frame,
	cardStroke: UIStroke,
	cardText: TextLabel,
}

local screen: Screen? = nil
local covering = false
local coverText = ""
local snowPart: Part? = nil
local snowEmitter: ParticleEmitter? = nil
local snowStartedAt = 0
local snowEndAt: number? = nil -- secondes après snowStartedAt où la neige commence à s'arrêter
local snowPercent = 100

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

local function build(): Screen
	local existing = screen
	if existing and existing.gui.Parent ~= nil then
		return existing
	end
	local gui = make("ScreenGui", {
		Name = GUI_NAME,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 22, -- au-dessus du HUD, de l'ancienne superposition (20) et des calques v2 (21)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}) :: ScreenGui
	-- Voile : cuir du carnet, plus clair au centre (jamais un noir plein).
	local cover = make("Frame", {
		Name = "Cover",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
	}, gui) :: Frame
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, K.LeatherDark),
			ColorSequenceKeypoint.new(0.5, K.Leather),
			ColorSequenceKeypoint.new(1, K.LeatherDark),
		}),
	}, cover)
	-- Étiquette de papier au centre : « Ta station se prépare… ».
	local tag = make("Frame", {
		Name = "Tag",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.36, 0.09),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, cover) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Tab) }, tag)
	local tagStroke = make("UIStroke", {
		Color = K.BrassDark,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, tag) :: UIStroke
	make("UISizeConstraint", { MinSize = Vector2.new(260, 48) }, tag)
	local tagText = make("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0.9, 0.7),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		FontFace = CarnetTheme.Fonts.Hand,
		TextScaled = true,
		TextColor3 = K.Ink,
		Text = "",
		ZIndex = 3,
	}, tag) :: TextLabel
	make("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = CarnetTheme.TextSizes.Floor }, tagText)
	-- Titre par-dessus le jeu : carte de papier bordée de cuir, en haut de l'écran (l'avatar reste dégagé).
	local card = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromScale(0.5, 0.11),
		BackgroundColor3 = K.Paper,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, gui) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Plate) }, card)
	local cardStroke = make("UIStroke", {
		Color = K.Leather,
		Thickness = 3,
		Transparency = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, card) :: UIStroke
	make("UISizeConstraint", { MinSize = Vector2.new(320, 56) }, card)
	local cardText = make("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.72),
		FontFace = CarnetTheme.Fonts.Hand,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextTransparency = 1,
		Text = "",
		ZIndex = 5,
	}, card) :: TextLabel
	make("UITextSizeConstraint", { MaxTextSize = 48, MinTextSize = CarnetTheme.TextSizes.Floor }, cardText)
	gui.Parent = player:WaitForChild("PlayerGui")
	local created: Screen = {
		gui = gui,
		cover = cover,
		tag = tag,
		tagStroke = tagStroke,
		tagText = tagText,
		card = card,
		cardStroke = cardStroke,
		cardText = cardText,
	}
	screen = created
	return created
end

-- 1 = voile plein, 0 = jeu visible.
local function setCoverAlpha(current: Screen, alpha: number)
	local hidden = 1 - math.clamp(alpha, 0, 1)
	current.cover.BackgroundTransparency = hidden
	current.tag.BackgroundTransparency = hidden
	current.tagStroke.Transparency = hidden
	current.tagText.TextTransparency = hidden
	current.cover.Visible = alpha > 0
end

local function setTitleAlpha(current: Screen, alpha: number)
	local hidden = 1 - math.clamp(alpha, 0, 1)
	current.card.BackgroundTransparency = hidden
	current.cardStroke.Transparency = hidden
	current.cardText.TextTransparency = hidden
	current.card.Visible = alpha > 0
end

-- Points de suspension animés tant que le voile est plein.
local function animateDots(current: Screen)
	task.spawn(function()
		local count = 0
		while covering and current.gui.Parent ~= nil do
			count = count % 3 + 1
			current.tagText.Text = coverText .. string.rep(".", count)
			task.wait(DOTS_SECONDS)
		end
	end)
end

function ArrivalScreen.ShowCover(text: string)
	local current = build()
	coverText = text
	current.tagText.Text = text
	setTitleAlpha(current, 0)
	setCoverAlpha(current, 1)
	current.gui.Enabled = true
	if not covering then
		covering = true
		animateDots(current)
	end
end

function ArrivalScreen.IsCovering(): boolean
	return covering
end

function ArrivalScreen.HideCover()
	covering = false
	local current = screen
	if current then
		setCoverAlpha(current, 0)
		if not current.card.Visible then
			current.gui.Enabled = false
		end
	end
end

-- ===== Neige =====

local function stopSnow()
	RunService:UnbindFromRenderStep(SNOW_BIND)
	local part = snowPart
	snowPart, snowEmitter, snowEndAt = nil, nil, nil
	if part then
		part:Destroy()
	end
end

local function makeSnow(): (Part, ParticleEmitter)
	local part = make("Part", {
		Name = "MET_ArrivalSnow",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(70, 1, 70),
	}) :: Part
	local emitter = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromHex("F4F7FB")),
		LightEmission = 0.15,
		Size = NumberSequence.new(0.2),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.1, 0.15),
			NumberSequenceKeypoint.new(0.85, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(3.5, SNOW_LIFETIME_MAX),
		Speed = NumberRange.new(5, 8),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(1.2, -0.6, 0.4),
		RotSpeed = NumberRange.new(-40, 40),
		Rate = 0,
	}, part) :: ParticleEmitter
	part.Parent = Workspace.CurrentCamera or Workspace
	return part, emitter
end

function ArrivalScreen.StartSnow(percent: number?)
	stopSnow()
	snowPercent = if typeof(percent) == "number" and percent == percent then percent else 100
	snowStartedAt = os.clock()
	local part, emitter = makeSnow()
	snowPart, snowEmitter = part, emitter
	RunService:BindToRenderStep(SNOW_BIND, Enum.RenderPriority.Camera.Value + 3, function()
		local current = snowEmitter
		local holder = snowPart
		local camera = Workspace.CurrentCamera
		if current == nil or holder == nil then
			stopSnow()
			return
		end
		local t = os.clock() - snowStartedAt
		local endAt = snowEndAt
		if endAt ~= nil and t > endAt + CONFIG.SnowOut + SNOW_LIFETIME_MAX then
			stopSnow()
			return
		end
		local factor = ArrivalRules.SnowFactor(t, CONFIG.SnowStart, CONFIG.SnowRamp, CONFIG.SnowOut, endAt)
		current.Rate = ArrivalRules.SnowRate(CONFIG.SnowBaseRate, snowPercent, factor)
		if camera then
			local look = camera.CFrame.LookVector
			local ahead = Vector3.new(look.X, 0, look.Z) * 14
			holder.CFrame = CFrame.new(camera.CFrame.Position + ahead + Vector3.new(0, 22, 0))
		end
	end)
end

-- La neige commence à s'arrêter maintenant (fin de l'arrivée).
local function endSnow()
	if snowPart ~= nil and snowEndAt == nil then
		snowEndAt = math.max(os.clock() - snowStartedAt, CONFIG.SnowRamp)
	end
end

-- ===== Ouverture =====

function ArrivalScreen.Reveal(options: RevealOptions)
	local current = build()
	current.gui.Enabled = true
	covering = false
	ArrivalScreen.StartSnow(options.snowPercent)
	-- Fondu du voile vers le jeu.
	local from = os.clock()
	while true do
		local alpha = ArrivalRules.CoverAlpha(os.clock() - from, CONFIG.CoverFade)
		setCoverAlpha(current, alpha)
		if alpha <= 0 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	-- Titre par-dessus le jeu.
	local title = options.title
	if title and title ~= "" then
		current.cardText.Text = title
		local total = ArrivalRules.TitleDuration(CONFIG.TitleIn, CONFIG.TitleHold, CONFIG.TitleOut)
		local shownAt = os.clock()
		while os.clock() - shownAt < total do
			setTitleAlpha(
				current,
				ArrivalRules.TitleAlpha(os.clock() - shownAt, CONFIG.TitleIn, CONFIG.TitleHold, CONFIG.TitleOut)
			)
			RunService.RenderStepped:Wait()
		end
	end
	setTitleAlpha(current, 0)
	current.gui.Enabled = false
	endSnow()
end

return ArrivalScreen
