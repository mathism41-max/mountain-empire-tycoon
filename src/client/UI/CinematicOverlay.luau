--!strict
-- CinematicOverlay : calques d'écran des cinématiques v2 (bandes noires animées, flash coloré, rafale de neige, fondu au noir, textes Rebond 12 et Mots 12 à 12 images par seconde, logo, indice « Passer », bannière non bloquante). Propriétaire : ui-ux (écrit par lead-luau-developer, exception du Studio Director pour la tâche B4 : À RELIRE par ui-ux).
--
-- Spécification : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.1 §1.1 (Rebond 12, Mots 12, flash ≤ 60 %, rafale
-- ≤ 70 %), §1.3, §1.5 (indice « ◯ Passer » en bas à droite dès le début), §1.6 (besoins UI/UX), §2.2, §2.3.
-- Affichage seulement : tous les états (tailles, rotations, opacités, image courante) sont calculés par
-- Utilities/ShotRules (pur, testé) et passés à Render. Aucune intention réseau.
-- Sécurité des yeux : le flash et la rafale sont bornés ici aussi à 70 % (BackgroundTransparency ≥ 0,3), quel que soit
-- l'état reçu ; aucun calque blanc plein écran (la rafale est un voile en bande, dégradé sur les bords).
-- Textes : mesurés une fois (TextService:GetTextSize, police GothamBlack) dans une scène de 1280 x 720 mise à
-- l'échelle de l'écran (UIScale) ; une ligne plus large que 1 180 px est réduite. Logo : titre et sous-titre dessinés
-- ensemble (une seule « image », en attendant un vrai logo de l'Art).
--
-- API (client) :
--   CinematicOverlay.Mount(playerGui)
--   CinematicOverlay.Prepare(defs)                    -- textes de la séquence : { { id, style, slot, text, subtitle? } }
--   CinematicOverlay.Render(state, words)             -- state : ShotRules.OverlayState ; words[id] = { WordState }?
--   CinematicOverlay.SetCover(alpha)                  -- noir de préparation et de passage (0..1)
--   CinematicOverlay.SetSkipHint(device, text)        -- "Touch" : bouton ; sinon texte en bas à droite
--   CinematicOverlay.SetVisible(visible)
--   CinematicOverlay.Banner(text, seconds)            -- bannière non bloquante (réglage « désactivées »)
--   CinematicOverlay.BannerFrame(): Frame?             -- cadre de la bannière (file des messages, UI/Notices)
--   CinematicOverlay.SkipButton(): TextButton?        -- à lier à l'action SkipCinematic (InputController)
--
-- Prise en main Ultra (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §2.3) : la bannière (« Une lettre d'Émile » quand les
-- cinématiques sont désactivées) prend le style des messages : carte UI/MessageCard de la famille Histoire (contour Or,
-- lanterne, titre « Histoire », hauteur calculée, jamais de texte réduit ni coupé), dans un calque 1280 x 720 à
-- l'échelle de l'écran, au-dessus du noir de passage. Elle reste une carte de la file unique (SequencePlayer).
--
-- Charte « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §7.1 n° 1, 2026-12-09) : indice « ◯ Passer » dans une
-- étiquette de cuir sombre bordée de laiton, texte couleur fil (5,9:1 et plus sur le cuir) ; bouton tactile pareil.
-- Sous-titres (lignes du bas, indice de touche) et sous-titre du logo : encre couleur fil et laiton clair, contour de
-- cuir sombre (lisibles sur la neige comme sur les bandes noires). La police des mots animés ne change pas (largeurs
-- mesurées avec TextService:GetTextSize, qui ne connaît que les Enum.Font) ; le titre du logo reste en blanc.

local TextService = game:GetService("TextService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ShotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ShotRules"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local MessageCard = require(script.Parent:WaitForChild("MessageCard"))
local Theme = require(script.Parent:WaitForChild("Theme"))

type WordState = ShotRules.WordState
type OverlayState = ShotRules.OverlayState

export type TextDef = {
	id: string,
	style: ShotRules.TextStyle,
	slot: ShotRules.TextSlot,
	text: string,
	subtitle: string?,
}

local C = Theme.Colors
local K = CarnetTheme.Colors
local GUI_NAME = "MET_CinematicV2"
local BASE = Vector2.new(1280, 720)
local MAX_LINE = 1180
local FONT = Enum.Font.GothamBlack
local FONT_LIGHT = Enum.Font.GothamBold

-- Emplacements des textes dans la scène de 1280 x 720 : centre (y), taille de police.
local SLOTS: { [string]: { y: number, size: number, color: Color3 } } = {
	Low = { y = 566, size = 40, color = K.Stitch }, -- sous-titres : encre couleur fil (carnet)
	High = { y = 212, size = 92, color = K.Gold },
	Logo = { y = 196, size = 74, color = C.Snow },
	Hint = { y = 640, size = 30, color = K.Stitch },
}

type Unit = { label: GuiObject, scale: UIScale, labels: { TextLabel } }
type Block = { def: TextDef, units: { Unit } }

local CinematicOverlay = {}

local gui: ScreenGui? = nil
local stage: Frame? = nil
local stageScale: UIScale? = nil
local topBar: Frame? = nil
local bottomBar: Frame? = nil
local flash: Frame? = nil
local gust: Frame? = nil
local gustGradient: UIGradient? = nil
local fade: Frame? = nil
local cover: Frame? = nil
local hint: TextLabel? = nil
local skipButton: TextButton? = nil
local banner: Frame? = nil
local bannerCard: MessageCard.Card? = nil
local bannerScale: UIScale? = nil
local bannerToken = 0
local blocks: { [string]: Block } = {}
local fadeAlpha = 0
local coverAlpha = 0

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

local function fullFrame(name: string, color: Color3, zIndex: number, parent: Instance): Frame
	return make("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = zIndex,
	}, parent) :: Frame
end

local function rescale()
	local current, scale = gui, stageScale
	if current and scale then
		local size = current.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			scale.Scale = math.min(size.X / BASE.X, size.Y / BASE.Y)
			if bannerScale then
				bannerScale.Scale = scale.Scale
			end
		end
	end
end

function CinematicOverlay.Mount(playerGui: Instance)
	if gui and gui.Parent then
		return
	end
	local screen = make("ScreenGui", {
		Name = GUI_NAME,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 21, -- au-dessus du HUD et de l'ancienne superposition (20)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}) :: ScreenGui
	gui = screen
	-- Bandes noires (part de la hauteur de l'écran, animée).
	topBar = make("Frame", {
		Name = "Top",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 0),
		ZIndex = 4,
	}, screen) :: Frame
	bottomBar = make("Frame", {
		Name = "Bottom",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		ZIndex = 4,
	}, screen) :: Frame
	-- Flash coloré (une image tenue puis fondu), rafale (voile en bande qui traverse), fondu au noir.
	flash = fullFrame("Flash", C.Glow, 2, screen)
	local gustFrame = fullFrame("Gust", C.Snow, 3, screen)
	gust = gustFrame
	gustGradient = make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0),
			NumberSequenceKeypoint.new(0.7, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, gustFrame) :: UIGradient
	fade = fullFrame("Fade", Color3.new(0, 0, 0), 8, screen)
	cover = fullFrame("Cover", Color3.new(0, 0, 0), 9, screen)
	-- Scène des textes (1280 x 720 à l'échelle de l'écran), au-dessus des calques et sous le noir.
	local stageFrame = make("Frame", {
		Name = "Stage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BASE.X, BASE.Y),
		ZIndex = 6,
	}, screen) :: Frame
	stage = stageFrame
	stageScale = make("UIScale", { Scale = 1 }, stageFrame) :: UIScale
	-- Indice « ◯ Passer » (bas droite, discret) et bouton tactile.
	local hintLabel = make("TextLabel", {
		Name = "SkipHint",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(0.97, 0, 0.965, 0),
		Size = UDim2.fromScale(0.15, 0.055),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.08,
		FontFace = CarnetTheme.Fonts.BodyBold, -- glyphe ◯ sûr (Kalam n'a pas toutes les formes)
		TextScaled = true,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		ZIndex = 10,
	}, screen) :: TextLabel
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Plate) }, hintLabel)
	make("UIStroke", {
		Color = K.BrassDark,
		Thickness = 1.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, hintLabel)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0.14, 0),
		PaddingBottom = UDim.new(0.14, 0),
	}, hintLabel)
	make("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 14 }, hintLabel)
	hint = hintLabel
	local button = make("TextButton", {
		Name = "SkipButton",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(0.97, 0, 0.975, 0),
		Size = UDim2.fromScale(0.16, 0.07),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.05,
		FontFace = CarnetTheme.Fonts.Hand,
		TextScaled = true,
		TextColor3 = K.Stitch,
		Text = "",
		Visible = false,
		ZIndex = 11,
	}, screen) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Plate) }, button)
	make("UIStroke", {
		Color = K.BrassDark,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button)
	make("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 14 }, button)
	skipButton = button
	-- Bannière non bloquante (haut de l'écran) : carte de message de la famille Histoire, dans un calque 1280 x 720 à
	-- l'échelle de l'écran, au-dessus du noir de passage (ZIndex 12).
	local bannerLayer = make("Frame", {
		Name = "BannerLayer",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(BASE.X, BASE.Y),
		ZIndex = 12,
	}, screen) :: Frame
	bannerScale = make("UIScale", { Scale = 1 }, bannerLayer) :: UIScale
	local card = MessageCard.new(bannerLayer, {
		name = "Banner",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.fromOffset(BASE.X / 2, 44),
		maxWidth = 760,
		zIndex = 13,
	})
	bannerCard = card
	banner = card.frame
	screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
	screen.Parent = playerGui
	rescale()
end

function CinematicOverlay.SkipButton(): TextButton?
	return skipButton
end

-- Cadre de la bannière (UI/Notices : le message d'une ligne se place dessous pendant qu'elle est visible).
function CinematicOverlay.BannerFrame(): Frame?
	return banner
end

function CinematicOverlay.SetVisible(visible: boolean)
	local current = gui
	if current == nil then
		return
	end
	current.Enabled = visible or (banner ~= nil and banner.Visible)
	if not visible then
		for _, block in blocks do
			for _, unit in block.units do
				unit.label.Visible = false
			end
		end
		local top, bottom = topBar, bottomBar
		if top and bottom then
			top.Size = UDim2.fromScale(1, 0)
			bottom.Size = UDim2.fromScale(1, 0)
		end
		if flash then
			flash.BackgroundTransparency = 1
		end
		if gust then
			gust.BackgroundTransparency = 1
		end
		if hint then
			hint.Visible = false
		end
		if skipButton then
			skipButton.Visible = false
		end
		fadeAlpha = 0
		coverAlpha = 0
		if fade then
			fade.BackgroundTransparency = 1
		end
		if cover then
			cover.BackgroundTransparency = 1
		end
	end
end

function CinematicOverlay.SetCover(alpha: number)
	coverAlpha = math.clamp(alpha, 0, 1)
	if cover then
		cover.BackgroundTransparency = 1 - coverAlpha
	end
end

function CinematicOverlay.SetSkipHint(device: string, text: string)
	if hint == nil or skipButton == nil then
		return
	end
	local touch = device == "Touch"
	hint.Visible = not touch
	hint.Text = text
	skipButton.Visible = touch
	skipButton.Text = text
end

-- ===== Textes =====

local function measure(text: string, size: number): Vector2
	local ok, bounds = pcall(function(): Vector2
		return TextService:GetTextSize(text, size, FONT, Vector2.new(10000, 10000))
	end)
	return if ok then bounds else Vector2.new(#text * size * 0.6, size)
end

local function wordLabel(text: string, size: number, color: Color3, parent: Instance): TextLabel
	local label = make("TextLabel", {
		Name = "Word",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Font = FONT,
		TextSize = size,
		TextColor3 = color,
		Text = text,
		Visible = false,
		ZIndex = 7,
	}, parent) :: TextLabel
	-- Contour de cuir sombre (carnet) : le texte couleur fil reste lisible sur la neige claire.
	make("UIStroke", { Color = K.LeatherDark, Thickness = math.max(2, size / 22), Transparency = 0.1 }, label)
	return label
end

local function clearBlocks()
	for _, block in blocks do
		for _, unit in block.units do
			unit.label:Destroy()
		end
	end
	blocks = {}
end

local function prepareWords(def: TextDef, slot: { y: number, size: number, color: Color3 }, parent: Frame): Block
	local words = string.split(def.text, " ")
	local size = slot.size
	local widths: { number } = {}
	local space = measure(" ", size).X
	local total = 0
	for _, word in words do
		local width = measure(word, size).X
		table.insert(widths, width)
		total += width
	end
	total += space * math.max(#words - 1, 0)
	if total > MAX_LINE then
		local ratio = MAX_LINE / total
		size = math.max(18, math.floor(size * ratio))
		space *= ratio
		total = 0
		for index, width in widths do
			widths[index] = width * ratio
			total += widths[index]
		end
		total += space * math.max(#words - 1, 0)
	end
	local units: { Unit } = {}
	local x = (BASE.X - total) / 2
	for index, word in words do
		local width = widths[index]
		local label = wordLabel(word, size, slot.color, parent)
		label.Size = UDim2.fromOffset(width + 8, size * 1.3)
		label.Position = UDim2.fromOffset(x + width / 2, slot.y)
		local scale = make("UIScale", { Scale = 1 }, label) :: UIScale
		table.insert(units, { label = label, scale = scale, labels = { label } })
		x += width + space
	end
	return { def = def, units = units }
end

local function prepareBounce(def: TextDef, slot: { y: number, size: number, color: Color3 }, parent: Frame): Block
	local holder = make("Frame", {
		Name = def.id,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(BASE.X / 2, slot.y),
		Size = UDim2.fromOffset(MAX_LINE, slot.size * 2.4),
		Visible = false,
		ZIndex = 7,
	}, parent) :: Frame
	local labels: { TextLabel } = {}
	local size = slot.size
	local width = measure(def.text, size).X
	if width > MAX_LINE then
		size = math.max(18, math.floor(size * MAX_LINE / width))
	end
	local main = wordLabel(def.text, size, slot.color, holder)
	main.Visible = true
	main.Size = UDim2.fromOffset(MAX_LINE, size * 1.3)
	main.Position = UDim2.new(0.5, 0, 0, size * 0.65)
	table.insert(labels, main)
	if def.subtitle then
		local sub = wordLabel(def.subtitle, math.floor(size * 0.5), K.BrassLight, holder)
		sub.Visible = true
		sub.Font = FONT_LIGHT
		sub.Size = UDim2.fromOffset(MAX_LINE, size * 0.7)
		sub.Position = UDim2.new(0.5, 0, 0, size * 1.6)
		table.insert(labels, sub)
	end
	if def.slot == "Hint" then
		holder.AnchorPoint = Vector2.new(1, 0.5)
		holder.Position = UDim2.fromOffset(BASE.X - 40, slot.y)
		holder.Size = UDim2.fromOffset(360, slot.size * 1.6)
		main.Size = UDim2.fromScale(1, 1)
		main.Position = UDim2.fromScale(0.5, 0.5)
		main.TextXAlignment = Enum.TextXAlignment.Right
	end
	local scale = make("UIScale", { Scale = 1 }, holder) :: UIScale
	return { def = def, units = { { label = holder, scale = scale, labels = labels } } }
end

function CinematicOverlay.Prepare(defs: { TextDef })
	clearBlocks()
	local parent = stage
	if parent == nil then
		return
	end
	for _, def in defs do
		local slot = SLOTS[def.slot] or SLOTS.Low
		blocks[def.id] = if def.style == "Words"
			then prepareWords(def, slot, parent)
			else prepareBounce(def, slot, parent)
	end
end

-- Nombre d'unités animées d'un texte (mots de Mots 12 ; 1 pour Rebond 12).
function CinematicOverlay.UnitCount(id: string): number
	local block = blocks[id]
	return if block then #block.units else 1
end

local function applyUnit(unit: Unit, state: WordState?)
	if state == nil or state.alpha <= 0 or state.scale <= 0 then
		unit.label.Visible = false
		return
	end
	unit.label.Visible = true
	unit.scale.Scale = state.scale
	for _, label in unit.labels do
		label.Rotation = state.rotation
		label.TextTransparency = 1 - state.alpha
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Transparency = 1 - state.alpha * 0.85
		end
	end
end

-- ===== Rendu d'une image =====

function CinematicOverlay.Render(state: OverlayState, words: { [string]: { WordState }? })
	local top, bottom = topBar, bottomBar
	if top and bottom then
		local value = math.clamp(state.letterbox, 0, ShotRules.MaxLetterbox)
		top.Size = UDim2.fromScale(1, value)
		bottom.Size = UDim2.fromScale(1, value)
	end
	if flash then
		flash.BackgroundColor3 = state.flashColor
		flash.BackgroundTransparency = 1 - math.clamp(state.flashAlpha, 0, ShotRules.MaxOverlayAlpha)
	end
	local gustFrame, gradient = gust, gustGradient
	if gustFrame and gradient then
		gustFrame.BackgroundTransparency = 1 - math.clamp(state.gustAlpha, 0, ShotRules.MaxOverlayAlpha)
		local travel = -0.7 + 1.4 * state.gustPhase
		if state.gustRise then
			gradient.Rotation = 90
			gradient.Offset = Vector2.new(0, -travel)
		else
			gradient.Rotation = 20
			gradient.Offset = Vector2.new(travel, 0)
		end
	end
	fadeAlpha = math.clamp(state.fade, 0, 1)
	if fade then
		fade.BackgroundTransparency = 1 - fadeAlpha
	end
	for id, block in blocks do
		local states = words[id]
		for index, unit in block.units do
			applyUnit(unit, if states then states[index] else nil)
		end
	end
end

-- ===== Bannière =====

function CinematicOverlay.Banner(text: string, seconds: number)
	local card, current = bannerCard, gui
	if card == nil or current == nil then
		return
	end
	bannerToken += 1
	local token = bannerToken
	current.Enabled = true
	card.show({ text = text, kind = "Story" })
	task.delay(math.max(0.5, seconds), function()
		if bannerToken == token then
			card.hide()
		end
	end)
end

return CinematicOverlay
