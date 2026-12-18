--!strict
-- OpeningPhrases : phrases de l'ouverture « Marcel sur son banc » (DEC-192 point 7) : une ligne en bas de l'écran (cartouche de papier du carnet), et la bulle de Marcel à côté de sa tête. Propriétaire : ui-ux (écrit par lead-luau-developer, accord du Studio Director du 2026-12-18 ; à relire par ui-ux).
--
-- Pourquoi un module à part : les grands mots animés de CinematicOverlay et les sous-titres tapés de « L'héritage » ne
-- vont pas à une scène calme, et la file UI/Notices (bulles et voix de Marcel) est retenue pendant une cinématique.
-- - Ligne : son bas est à 87 % de la hauteur, l'invite « Passer » commence à 90,5 % (bas droite) : jamais l'une sur
--   l'autre ; au plus 80 % de la largeur ; 26 px à 720p, jamais moins de 22, × échelle d'interface du joueur.
-- - Bulle : cadre de l'écran recalé à chaque image sur la tête (un BillboardGui rangé dans un ScreenGui n'est pas
--   dessiné : bulle absente sur la vidéo du 2026-12-18), à GAUCHE du visage (la main et la clé sont à droite du cadre au plan 5), taille en pixels,
--   réduite sur un écran étroit (4:3) pour ne jamais sortir ni mordre sur le visage.
-- - Écran sous le noir de CinematicOverlay (DisplayOrder 20 < 21) : un passage la couvre comme l'image.
-- - Réglage des sous-titres : aucun n'existe aujourd'hui ; la même clé que HeritagePlayer (`ui.subtitles` = 0) les
--   coupera le jour où il existera. « Réduire les mouvements » : rien à changer, il n'y a que des fondus.
--
-- API :
--   OpeningPhrases.New(language, scale, head): Phrases
--   OpeningPhrases.Render(phrases, key?, alpha, bubble?)  -- à chaque image ; key nil = rien ; bubble = décalage de la bulle (sinon : ligne)
--   OpeningPhrases.Destroy(phrases)

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Strings = require(script.Parent:WaitForChild("Strings"))

export type Phrases = {
	gui: ScreenGui,
	line: TextLabel,
	lineStroke: UIStroke,
	linePadding: UIPadding,
	lineLimit: UISizeConstraint,
	bubble: Frame?,
	head: BasePart?,
	bubbleText: TextLabel?,
	bubbleStroke: UIStroke?,
	bubbleTail: Frame?,
	english: boolean,
	scale: number,
}

local K = CarnetTheme.Colors
local GUI_NAME = "MET_OpeningPhrases"
local BAR = 0.1 -- bande noire du bas (Config/HandsOnOpening, letterbox), part de la hauteur
local GAP = 0.03 -- entre la bande et la ligne
local PX_720, PX_MIN = 26, 22
local PAPER_ALPHA = 0.94
local TAIL = 14 -- px

local OpeningPhrases = {}

local function textOf(phrases: Phrases, key: string): string
	local french = (Strings.Cinematic :: any).HandsOnOpening
	local english = (Strings.CinematicEnglish :: any).HandsOnOpening
	local value = if phrases.english and typeof(english) == "table" then english[key] else nil
	if typeof(value) ~= "string" then
		value = if typeof(french) == "table" then french[key] else nil
	end
	return if typeof(value) == "string" then value else ""
end

local function paper(parent: Instance): (TextLabel, UIStroke, UIPadding)
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = K.PaperLight
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.FontFace = CarnetTheme.Fonts.Hand
	label.TextColor3 = K.Ink
	label.TextTransparency = 1
	label.TextWrapped = true
	label.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = K.Leather
	stroke.Thickness = 2
	stroke.Transparency = 1
	stroke.Parent = label
	local padding = Instance.new("UIPadding")
	padding.Parent = label
	label.Parent = parent
	return label, stroke, padding
end

local function pad(padding: UIPadding, px: number)
	padding.PaddingLeft = UDim.new(0, math.floor(px * 0.8))
	padding.PaddingRight = UDim.new(0, math.floor(px * 0.8))
	padding.PaddingTop = UDim.new(0, math.floor(px * 0.3))
	padding.PaddingBottom = UDim.new(0, math.floor(px * 0.35))
end

local function setAlpha(label: TextLabel, stroke: UIStroke, alpha: number)
	label.TextTransparency = 1 - alpha
	label.BackgroundTransparency = 1 - alpha * PAPER_ALPHA
	stroke.Transparency = 1 - alpha
end

function OpeningPhrases.New(language: string, scale: number, head: BasePart?): Phrases
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild(GUI_NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 20
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local line, lineStroke, linePadding = paper(gui)
	line.Name = "Line"
	line.AnchorPoint = Vector2.new(0.5, 1)
	line.Position = UDim2.fromScale(0.5, 1 - BAR - GAP)
	line.AutomaticSize = Enum.AutomaticSize.XY
	line.Size = UDim2.fromOffset(0, 0)
	line.Visible = false
	local limit = Instance.new("UISizeConstraint")
	limit.Parent = line
	local phrases: Phrases = {
		gui = gui,
		line = line,
		lineStroke = lineStroke,
		linePadding = linePadding,
		lineLimit = limit,
		bubble = nil,
		head = head,
		bubbleText = nil,
		bubbleStroke = nil,
		bubbleTail = nil,
		english = language == "EN",
		scale = scale,
	}
	if head then
		local board = Instance.new("Frame")
		board.Name = "MarcelBubble"
		board.AnchorPoint = Vector2.new(1, 0.5) -- la pointe est au point visé, la bulle s'étend vers la gauche
		board.BackgroundTransparency = 1
		board.BorderSizePixel = 0
		board.Visible = false
		-- Pointe vers son visage : un petit carré tourné, en partie sous le cartouche.
		local tail = Instance.new("Frame")
		tail.Name = "Tail"
		tail.AnchorPoint = Vector2.new(0.5, 0.5)
		tail.Position = UDim2.new(1, -TAIL, 0.5, 0)
		tail.Size = UDim2.fromOffset(TAIL, TAIL)
		tail.Rotation = 45
		tail.BorderSizePixel = 0
		tail.BackgroundColor3 = K.Leather
		tail.BackgroundTransparency = 1
		tail.ZIndex = 1
		tail.Parent = board
		local text, stroke, padding = paper(board)
		text.ZIndex = 2
		text.Size = UDim2.new(1, -TAIL - 3, 1, -6) -- le contour et la pointe tiennent dans le cadre
		text.Position = UDim2.fromOffset(3, 3)
		text.TextScaled = true
		pad(padding, 18)
		board.Parent = gui
		phrases.bubble, phrases.bubbleText, phrases.bubbleStroke, phrases.bubbleTail = board, text, stroke, tail
	end
	gui.Parent = playerGui
	return phrases
end

-- Bulle : décalage depuis le centre de la tête, dans le repère de la caméra (studs ; Config/HandsOnOpening.BubbleOffset).
function OpeningPhrases.Render(phrases: Phrases, key: string?, alpha: number, bubble: Vector3?)
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local px = math.floor(math.max(PX_MIN, PX_720 * viewport.Y / 720) * phrases.scale)
	local inLine = key ~= nil and bubble == nil and alpha > 0
	phrases.line.Visible = inLine
	if inLine and key then
		local text = textOf(phrases, key)
		if phrases.line.Text ~= text then
			phrases.line.Text = text
		end
		phrases.line.TextSize = px
		pad(phrases.linePadding, px)
		phrases.lineLimit.MaxSize = Vector2.new(viewport.X * 0.8, math.huge)
		setAlpha(phrases.line, phrases.lineStroke, alpha)
	end
	local board, label, stroke, tail = phrases.bubble, phrases.bubbleText, phrases.bubbleStroke, phrases.bubbleTail
	if board and label and stroke and tail then
		local head = phrases.head
		local shown = key ~= nil and bubble ~= nil and alpha > 0 and camera ~= nil and head ~= nil
		board.Visible = shown
		if shown and key and bubble and camera and head then
			label.Text = textOf(phrases, key)
			-- Place libre à gauche du visage : son bord est à environ 0,39 hauteur d'écran du centre (plan 5).
			local room = viewport.X / 2 - viewport.Y * 0.39 - 12
			board.Size = UDim2.fromOffset(math.clamp(px * 11, 120, math.max(room, 120)), px * 4.2)
			local at = camera:WorldToViewportPoint(head.Position + camera.CFrame:VectorToWorldSpace(bubble))
			board.Position = UDim2.fromOffset(at.X, at.Y)
			tail.BackgroundTransparency = 1 - alpha
			setAlpha(label, stroke, alpha)
		end
	end
end

function OpeningPhrases.Destroy(phrases: Phrases)
	phrases.gui:Destroy()
end

return OpeningPhrases
