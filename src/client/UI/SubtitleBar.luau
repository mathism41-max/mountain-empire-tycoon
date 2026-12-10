--!strict
-- SubtitleBar : sous-titres façon cinéma : les répliques (Marcel, Steve, Firmin, clients des missions) s'affichent en bas au centre, en bande sombre semi-transparente, le nom du personnage en petit onglet de cuir au-dessus de la ligne. Propriétaire : ui-ux.
-- Spécification : docs/ui/SOUS_TITRES_ET_INVITES.md §1 (demande du créateur après son test PS5 du 2026-12-10 : « Je veux
-- absolument que les sous-titres soient au milieu, en bas, comme au cinéma »). Règles pures : UI/SubtitleRules
-- (tests/unit/SubtitlesPrompts.spec). Vue de l'emplacement « Voice » de la file unique UI/Notices (une réplique à la
-- fois ; durée inchangée : 2 s + longueur / 14, de 5 à 10 s, décidée par Notices.Voice ou l'appelant).
--
-- Règles :
-- - Affichage seulement : rien n'est décidé ici (ni l'ordre, ni la durée, ni les gardes : UI/Notices).
-- - Place : bas au centre, dans la zone sûre de la télévision (ScreenInsets CoreUISafeInsets + marge 36 px de
--   référence) ; la bande monte juste au-dessus de ce qui occupe le bas (invite du bas, barre d'objets, bouton de
--   réparation, invite d'un vestige : SubtitleBar.AddObstacle), jamais plus haut que 45 % de l'écran. Relue 5 fois par
--   seconde tant qu'une réplique est à l'écran. Largeur bornée (SubtitleRules.Width) : le panneau des skieurs en bas à
--   gauche reste libre jusqu'à la taille Télévision.
-- - Lisible à 2-3 m : texte 23 px de référence (≈ 35 px à 1080p ; les répliques restent 15 % plus petites qu'avant,
--   test PS5 du 2026-12-10 ; jamais sous 18 px écran), onglet du nom 20 px de référence (jamais sous 16 px écran :
--   Play du 2026-12-10 à 1734 × 507, « Marcel » presque illisible ; SubtitleRules.Sizes), crème (PaperLight) sur encre de nuit à 30 % de transparence (≈ 7:1 sur la neige, calculé),
--   léger contour du texte. GuiService.PreferredTransparency respecté (0 = bande opaque). Texte jamais coupé : largeur
--   fixée, hauteur automatique (retour à la ligne).
-- - Charte « Carnet d'Émile » (DEC-076) : nom en Kalam couleur fil sur un onglet de cuir cerclé de laiton (5,9:1),
--   filet de laiton fin autour de la bande. Pas de marque (DEC-050).
-- - Mouvement (skill motion-design) : entrée = fondu + montée de 10 px (Quint Out, 0,25 s) ; nouvelle réplique pendant
--   qu'une autre est affichée = le texte se fond sur place (0,12 s), la bande ne bouge pas ; sortie = fondu + descente
--   de 6 px (Quad In, 0,15 s). « Réduire les mouvements » : fondu seul, 0,12 s, aucun déplacement.
--
-- API :
--   SubtitleBar.Init(deps)                     -- { getUiScalePreference?, uiScaleChanged? } ; crée MET_Subtitles
--   SubtitleBar.Show(info)                     -- info : { text, title? } (Notices.MessageInfo) ; nom = title, sinon
--                                              --   « Nom : » en tête du texte (SubtitleRules.Split)
--   SubtitleBar.Hide()
--   SubtitleBar.IsShown(): boolean
--   SubtitleBar.Gui(): GuiObject?              -- bande à l'écran, nil si cachée
--   SubtitleBar.Covers(min, max, margin?): bool -- obstacle de UI/WorldPrompt : bande actuelle ET sa place la plus
--                                              --   basse (S3-8, SubtitleRules.SweptRect)
--   SubtitleBar.AddObstacle(fn)                -- fn() -> GuiObject? : élément du bas au-dessus duquel la bande se pose

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local SubtitleRules = require(script.Parent:WaitForChild("SubtitleRules"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }
export type Info = { text: string, title: string? }

local DISPLAY_ORDER = 8 -- au-dessus du HUD de la refonte (7), sous le menu Construire (11) : comme l'ancienne ligne
-- Tailles de texte : SubtitleRules.Sizes (onglet du nom 20, ligne 23, planchers 16 et 18 px écran ; Play du 2026-12-10).
local PAD_X = 22
local PAD_Y = 10
local OVERLAP = 8 -- l'onglet du nom chevauche le haut de la bande (px)
local CHAR_W = 0.56 -- largeur moyenne d'un caractère (part de la taille du texte, Builder Sans gras) : estimation
local BAND_INK = Color3.fromHex("140E09") -- encre de nuit (fond de la bande)
local BAND_TRANSPARENCY = 0.3
local ENTER = 0.25
local EXIT = 0.15
local SWAP = 0.12
local REDUCED = 0.12
local RISE = 10
local DROP = 6
local TICK = 0.2

local player = Players.LocalPlayer

local SubtitleBar = {}

local screen: Components.ScaledScreen? = nil
local holder: Frame
local band: Frame
local bandStroke: UIStroke
local lineLabel: TextLabel
local nameTab: Frame
local nameLabel: TextLabel
local nameStroke: UIStroke
local obstacles: { () -> GuiObject? } = {}
local shown = false
local bottom = SubtitleRules.Margin
local token = 0
local tweens: { Tween } = {}
local placing = false
local lineSize = SubtitleRules.LineSize
local nameSize = SubtitleRules.NameSize

local function call(fn: any): any
	if typeof(fn) ~= "function" then
		return nil
	end
	local ok, result = pcall(fn)
	return if ok then result else nil
end

local function bandTransparency(): number
	local ok, value = pcall(function(): any
		return (GuiService :: any).PreferredTransparency
	end)
	local factor = if ok and typeof(value) == "number" then math.clamp(value, 0, 1) else 1
	return BAND_TRANSPARENCY * factor
end

-- ===== Construction =====

local function build(root: Frame)
	holder = make("Frame", {
		Name = "Subtitle",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -bottom),
		Size = UDim2.fromOffset(SubtitleRules.MaxWidth, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Visible = false,
	}, root) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, -OVERLAP),
	}, holder)
	-- Nom : petit onglet de cuir au-dessus de la ligne (au centre, comme un intertitre).
	nameTab = make("Frame", {
		Name = "Name",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, nameSize + SubtitleRules.NamePadY),
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		ZIndex = 3,
		Visible = false,
	}, holder) :: Frame
	Components.corner(nameTab, 0.5)
	nameStroke = Components.stroke(nameTab, K.Brass, 1.5, "Edge")
	make("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, nameTab)
	nameLabel = make("TextLabel", {
		Name = "Text",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromScale(0, 1),
		BackgroundTransparency = 1,
		FontFace = F.Hand,
		TextSize = nameSize,
		TextColor3 = K.Stitch,
		Text = "",
		ZIndex = 4,
	}, nameTab) :: TextLabel
	-- Bande : encre de nuit semi-transparente, filet de laiton fin ; largeur fixée, hauteur automatique.
	band = make("Frame", {
		Name = "Band",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = BAND_INK,
		BackgroundTransparency = BAND_TRANSPARENCY,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, holder) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, band)
	bandStroke = Components.stroke(band, K.Brass, 1, "Edge")
	bandStroke.Transparency = 0.55
	make("UIPadding", {
		PaddingLeft = UDim.new(0, PAD_X),
		PaddingRight = UDim.new(0, PAD_X),
		PaddingTop = UDim.new(0, PAD_Y + 4),
		PaddingBottom = UDim.new(0, PAD_Y),
	}, band)
	lineLabel = make("TextLabel", {
		Name = "Line",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		FontFace = F.BodyBold,
		TextSize = lineSize,
		TextColor3 = K.PaperLight,
		TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 0.75,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "",
		AutoLocalize = true,
		ZIndex = 3,
	}, band) :: TextLabel
end

-- ===== Place et largeur =====

local function screenRoot(): (Frame?, UIScale?)
	local current = screen
	if current == nil then
		return nil, nil
	end
	return current.root, current.scale
end

-- Tailles du nom et de la ligne pour l'échelle actuelle de l'écran (planchers en pixels écran : SubtitleRules.Sizes).
-- Relue à chaque réplique et quand l'échelle change (fenêtre redimensionnée, réglage « Taille de l'interface »).
local function applySizes()
	local _, scale = screenRoot()
	if scale == nil then
		return
	end
	lineSize, nameSize = SubtitleRules.Sizes(scale.Scale)
	lineLabel.TextSize = lineSize
	nameLabel.TextSize = nameSize
	nameTab.Size = UDim2.fromOffset(0, nameSize + SubtitleRules.NamePadY)
end

-- Largeur de la bande pour un texte (pixels de référence) : estimée (aucune attente de TextService), bornée.
local function widthFor(text: string, maxWidth: number): number
	local length = utf8.len(text) or #text
	local wanted = math.ceil(length * lineSize * CHAR_W) + 2 * PAD_X + 8
	return math.clamp(wanted, math.min(SubtitleRules.MinWidth, maxWidth), maxWidth)
end

local function stopTweens()
	for _, item in tweens do
		item:Cancel()
	end
	table.clear(tweens)
end

local function tween(
	object: Instance,
	seconds: number,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
	goal: any
)
	local created = TweenService:Create(object, TweenInfo.new(seconds, style, direction), goal)
	table.insert(tweens, created)
	created:Play()
	return created
end

local function obstacleList(): { SubtitleRules.Obstacle }
	local list: { SubtitleRules.Obstacle } = {}
	for _, fn in obstacles do
		local object = call(fn)
		if typeof(object) == "Instance" and object:IsA("GuiObject") and object ~= holder then
			-- Réellement affiché (lui, ses parents, son ScreenGui).
			local visible = true
			local node: Instance? = object
			while node do
				if node:IsA("GuiObject") and not node.Visible then
					visible = false
					break
				elseif node:IsA("LayerCollector") then
					visible = node.Enabled
					break
				end
				node = node.Parent
			end
			local size = object.AbsoluteSize
			if visible and size.X > 0 and size.Y > 0 then
				local position = object.AbsolutePosition
				table.insert(list, { left = position.X, right = position.X + size.X, top = position.Y })
			end
		end
	end
	return list
end

-- Hauteur du bas de la bande (pixels de référence) d'après ce qui occupe le bas de l'écran.
local function computeBottom(): number
	local root, scale = screenRoot()
	if root == nil or scale == nil then
		return SubtitleRules.Margin
	end
	local factor = math.max(scale.Scale, 0.01)
	local rootBottom = root.AbsolutePosition.Y + root.AbsoluteSize.Y
	local width = holder.AbsoluteSize.X
	local centerX = root.AbsolutePosition.X + root.AbsoluteSize.X / 2
	return SubtitleRules.Bottom(
		rootBottom,
		factor,
		centerX - width / 2,
		centerX + width / 2,
		obstacleList(),
		root.AbsoluteSize.Y / factor
	)
end

local function applyBottom(animated: boolean)
	local wanted = computeBottom()
	if wanted == bottom then
		return
	end
	bottom = wanted
	local goal = UDim2.new(0.5, 0, 1, -bottom)
	if animated and not Components.reducedMotion() then
		TweenService:Create(holder, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = goal,
		}):Play()
	else
		holder.Position = goal
	end
end

local function ensurePlacing()
	if placing then
		return
	end
	placing = true
	task.spawn(function()
		while shown do
			pcall(applyBottom, true)
			task.wait(TICK)
		end
		placing = false
	end)
end

-- ===== Affichage =====

local function setText(speaker: string?, line: string)
	local root, scale = screenRoot()
	local rootWidth = if root and scale then root.AbsoluteSize.X / math.max(scale.Scale, 0.01) else 1280
	local maxWidth = SubtitleRules.Width(rootWidth)
	applySizes()
	holder.Size = UDim2.fromOffset(widthFor(line, maxWidth), 0)
	lineLabel.Text = line
	nameLabel.Text = speaker or ""
	nameTab.Visible = speaker ~= nil and speaker ~= ""
end

local function setFade(alpha: number)
	-- alpha 0 = visible, 1 = invisible (état instantané).
	local bandBase = bandTransparency()
	band.BackgroundTransparency = bandBase + (1 - bandBase) * alpha
	bandStroke.Transparency = 0.55 + 0.45 * alpha
	lineLabel.TextTransparency = alpha
	lineLabel.TextStrokeTransparency = 0.75 + 0.25 * alpha
	nameTab.BackgroundTransparency = alpha
	nameStroke.Transparency = alpha
	nameLabel.TextTransparency = alpha
end

local function fadeTo(alpha: number, seconds: number, direction: Enum.EasingDirection)
	local bandBase = bandTransparency()
	local style = if direction == Enum.EasingDirection.Out then Enum.EasingStyle.Quint else Enum.EasingStyle.Quad
	tween(band, seconds, style, direction, { BackgroundTransparency = bandBase + (1 - bandBase) * alpha })
	tween(bandStroke, seconds, style, direction, { Transparency = 0.55 + 0.45 * alpha })
	tween(lineLabel, seconds, style, direction, {
		TextTransparency = alpha,
		TextStrokeTransparency = 0.75 + 0.25 * alpha,
	})
	tween(nameTab, seconds, style, direction, { BackgroundTransparency = alpha })
	tween(nameStroke, seconds, style, direction, { Transparency = alpha })
	tween(nameLabel, seconds, style, direction, { TextTransparency = alpha })
end

-- Nom et ligne d'une réplique : `title` donné (« Marcel »), sinon « Nom : » en tête du texte ; le nom n'est jamais
-- répété dans la ligne.
local function parts(info: Info): (string?, string)
	local speaker, line = SubtitleRules.Split(info.text)
	local title = info.title
	if typeof(title) == "string" and title ~= "" then
		if speaker ~= nil and speaker ~= title then
			return title, info.text -- le texte commence par un autre « Nom : » : gardé tel quel
		end
		return title, line
	end
	return speaker, line
end

function SubtitleBar.Show(info: Info)
	if screen == nil or typeof(info) ~= "table" or typeof(info.text) ~= "string" or info.text == "" then
		return
	end
	local speaker, line = parts(info)
	token += 1
	local mine = token
	local reduced = Components.reducedMotion()
	if shown and holder.Visible then
		-- Réplique suivante : le texte se fond sur place, la bande ne bouge pas (entrée interrompue : posée à sa place).
		stopTweens()
		holder.Position = UDim2.new(0.5, 0, 1, -bottom)
		if reduced then
			setText(speaker, line)
			setFade(0)
			return
		end
		tween(lineLabel, SWAP * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { TextTransparency = 1 })
		task.delay(SWAP * 0.6, function()
			if token ~= mine then
				return
			end
			setText(speaker, line)
			setFade(0)
			lineLabel.TextTransparency = 1
			tween(lineLabel, SWAP, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { TextTransparency = 0 })
		end)
		return
	end
	stopTweens()
	shown = true
	setText(speaker, line)
	holder.Visible = true
	applyBottom(false)
	setFade(1)
	if reduced then
		fadeTo(0, REDUCED, Enum.EasingDirection.Out)
	else
		holder.Position = UDim2.new(0.5, 0, 1, -bottom + RISE)
		tween(holder, ENTER, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
			Position = UDim2.new(0.5, 0, 1, -bottom),
		})
		fadeTo(0, ENTER, Enum.EasingDirection.Out)
	end
	ensurePlacing()
end

function SubtitleBar.Hide()
	if screen == nil or not shown then
		return
	end
	shown = false
	token += 1
	local mine = token
	stopTweens()
	local reduced = Components.reducedMotion()
	local seconds = if reduced then REDUCED else EXIT
	fadeTo(1, seconds, Enum.EasingDirection.In)
	if not reduced then
		tween(holder, seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
			Position = UDim2.new(0.5, 0, 1, -bottom + DROP),
		})
	end
	task.delay(seconds, function()
		if token == mine then
			holder.Visible = false
			holder.Position = UDim2.new(0.5, 0, 1, -bottom)
		end
	end)
end

function SubtitleBar.IsShown(): boolean
	return shown
end

function SubtitleBar.Gui(): GuiObject?
	if screen == nil or not shown or not holder.Visible then
		return nil
	end
	return holder
end

-- Obstacle de UI/WorldPrompt (relecture QA S3-8) : vrai si le rectangle (pixels écran, agrandi de `margin`) touche la
-- bande entre sa place actuelle et sa place la plus basse (SubtitleRules.SweptRect) : l'invite flottante ne saute plus
-- entre le haut et le bas pendant une réplique.
function SubtitleBar.Covers(minPoint: Vector2, maxPoint: Vector2, margin: number?): boolean
	local current = screen
	local object = SubtitleBar.Gui()
	if current == nil or object == nil or not current.gui.Enabled then
		return false
	end
	local root, scale = screenRoot()
	local size = object.AbsoluteSize
	if root == nil or scale == nil or size.X <= 0 or size.Y <= 0 then
		return false
	end
	local rootBottom = root.AbsolutePosition.Y + root.AbsoluteSize.Y
	local a, b = SubtitleRules.SweptRect(object.AbsolutePosition, size, rootBottom, scale.Scale)
	local pad = margin or 0
	return maxPoint.X > a.X - pad and minPoint.X < b.X + pad and maxPoint.Y > a.Y - pad and minPoint.Y < b.Y + pad
end

function SubtitleBar.AddObstacle(fn: () -> GuiObject?)
	if typeof(fn) == "function" then
		table.insert(obstacles, fn)
	end
end

function SubtitleBar.Init(deps: Deps)
	if screen then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local created = Components.scaledScreen(
		playerGui,
		"MET_Subtitles",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true -- l'écran reste allumé ; seule la bande apparaît et disparaît
	screen = created
	build(created.root)
	applySizes()
	created.scale:GetPropertyChangedSignal("Scale"):Connect(function()
		applySizes()
		if shown then
			-- Largeur bornée relue (texte plus gros = bande plus large) ; la hauteur suit (AutomaticSize).
			local rootWidth = created.root.AbsoluteSize.X / math.max(created.scale.Scale, 0.01)
			holder.Size = UDim2.fromOffset(widthFor(lineLabel.Text, SubtitleRules.Width(rootWidth)), 0)
		end
	end)
end

return SubtitleBar
