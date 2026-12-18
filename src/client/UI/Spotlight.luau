--!strict
-- Spotlight : le projecteur du nouveau début (DEC-108) : forme « monde » (bords assombris, faisceau doré, anneau et bulle sur la cible) et forme « interface » (écran grisé avec un trou autour du bouton, seul le trou répond), petite flèche discrète, bouton « Passer ». Propriétaire : ui-ux (créé par le Lead Luau, relu et repris par ui-ux le 2026-12-09 ; textes dans Strings.Spotlight).
--
-- Spécification : docs/reports/point-tuto-scenario-2026-12-09.md §1 (validé, DEC-108). Affichage seulement : rien n'est
-- envoyé ici (Controllers/SpotlightController décide quand montrer, passer et marquer « vu »). Module indépendant des
-- menus : il ne touche à aucun écran, il dessine par-dessus.
-- - Monde : bords de l'écran assombris à 30 % (le centre reste clair, le joueur marche), faisceau doré et anneau posés
--   au sol sur la cible (pièces LOCALES, sans collision ni requête), bulle de 8 mots au plus au-dessus avec l'aide de
--   touche ; petite flèche seule après 10 s.
-- - Interface : 4 voiles noirs à 60 % autour d'un trou d'au moins 56 px (Active : un appui ailleurs ne fait rien),
--   contour doré, bulle du côté libre ; manette : la sélection est tenue sur le bouton éclairé (SpotlightController).
-- - « Compris » (2026-12-11, PLAN_AIDES §7.0, modification minimale du Lead À RELIRE par ui-ux) : bouton (souris,
--   tactile) + aide de touche Croix ; au clavier « Compris (Espace) » ; au tactile « Touche pour continuer ». Forme
--   interface : toucher ou cliquer le VOILE (hors du trou) passe aussi (SkipClicked) ; le trou fait l'action.
-- - Jamais d'écran grisé coincé : la cible disparaît ou se cache -> voiles rangés à l'image même (layoutHole) ; le
--   contrôleur range l'aide au tour suivant (et au plus tard après SpotlightRules.ExpireAfter).
-- - « Réduire les mouvements » : ni pulsation ni respiration (contours et faisceau fixes). Jamais la couleur seule :
--   la bulle a toujours un texte.
-- - Relecture ui-ux : la bulle et « Passer » suivent la taille de l'écran (référence 720 px de haut, comme les écrans
--   mis à l'échelle) ; sans icône de Roblox pour la manette, le nom du bouton (Strings.MenusV2.Pads) remplace le point.
--
-- API :
--   Spotlight.Init(deps)
--   Spotlight.ShowWorld(id, position: Vector3, keyCode?, letter?)   -- forme monde (cible au sol)
--   Spotlight.ShowUi(id, target: GuiObject, keyCode?, letter?)       -- forme interface
--   Spotlight.Shrink()                                               -- petite flèche seule (après 10 s)
--   Spotlight.Hide()
--   Spotlight.SetSkipProgress(p: number)                             -- anneau du « Rond maintenu » 0..1
--   Spotlight.SetDevice(device)
--   Spotlight.SkipClicked : Signal<()>
--   Spotlight.TextOf(id): string
--   Spotlight.SetTextVariant(id, key?)                               -- DEC-164 : autre texte de Strings.Spotlight

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local DISPLAY_ORDER = 40 -- au-dessus des fenêtres (forme interface) ; sous le grand bouton de réparation : jamais ensemble
local UI_DIM = 0.4 -- transparence des voiles de la forme interface (= 60 % d'assombrissement)
local WORLD_EDGE = 0.7 -- transparence au bord pour la forme monde (= 30 %)
local MIN_HOLE = 56 -- px réels
local HOLE_PAD = 8
local GOLD = Color3.fromHex("FFC94A")
local FX_FOLDER = "MET_SpotlightFx"

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local player = Players.LocalPlayer

local Spotlight = {}

Spotlight.SkipClicked = Signal.new() :: Signal.Signal<>

local gui: ScreenGui? = nil
local dims: { Frame } = {}
local edges: { Frame } = {}
local outline: Frame
local bubble: Frame
local bubbleText: TextLabel
local bubbleKey: RefonteKit.KeyBadge? = nil
local skipButton: TextButton
local skipKey: RefonteKit.KeyBadge? = nil
local skipFill: Frame
local skipLabel: TextLabel
local fx: Folder? = nil
local worldBubble: BillboardGui? = nil
local worldBubbleText: TextLabel? = nil
local worldKey: RefonteKit.KeyBadge? = nil
local arrow: BillboardGui? = nil
local anchor: Attachment? = nil
local uiTarget: GuiObject? = nil
local uiShrunk = false -- forme interface réduite au contour (petite flèche) : plus aucun voile
local follow: RBXScriptConnection? = nil
local tweens: { Tween } = {}
local device: RefonteKit.Device = "KeyboardMouse"
local current: string? = nil
local bubbleScale: UIScale
local skipScale: UIScale

-- Facteur d'échelle de l'écran (référence 1280 × 720, comme Components.scaledScreen), borné.
local function factor(): number
	local screen = gui
	local height = if screen then screen.AbsoluteSize.Y else 720
	return math.clamp(height / 720, 0.8, 2)
end

-- DEC-164 (ui-ux, 2026-12-12) : texte d'une aide remplacé par une autre entrée de Strings.Spotlight (ex. le guide du
-- bouton Améliorations relié à Léa : HintTileStation -> HintTileStationLea). nil : texte normal.
local variants: { [string]: string } = {}

function Spotlight.SetTextVariant(id: string, key: string?)
	if key ~= nil and typeof((Strings.Spotlight :: any)[key]) ~= "string" then
		return
	end
	variants[id] = key
end

function Spotlight.TextOf(id: string): string
	local value = (Strings.Spotlight :: any)[variants[id] or id]
	return if typeof(value) == "string" then value else ""
end

local function reduced(): boolean
	return Components.reducedMotion()
end

local function stopTweens()
	for _, tween in tweens do
		tween:Cancel()
	end
	table.clear(tweens)
end

local function loop(instance: Instance, seconds: number, goal: { [string]: any })
	if reduced() then
		return
	end
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		goal
	)
	tween:Play()
	table.insert(tweens, tween)
end

-- ===== Construction (une fois) =====

local function paperBubble(parent: Instance, name: string): (Frame, TextLabel, RefonteKit.KeyBadge)
	local frame = make("Frame", {
		Name = name,
		Size = UDim2.fromOffset(300, 56),
		ZIndex = 20,
	}, parent) :: Frame
	CarnetKit.Cartouche(frame, K.Leather)
	local label = Components.label(frame, {
		Name = "Text",
		Position = UDim2.fromOffset(52, 0),
		Size = UDim2.new(1, -60, 1, 0),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 21,
	}, 28)
	local key = RefonteKit.KeyBadge(frame, nil, nil, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 22,
	})
	CarnetKit.DressKeyBadge(key)
	return frame, label, key
end

local function build(playerGui: Instance)
	local screen = make("ScreenGui", {
		Name = "MET_Spotlight",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = DISPLAY_ORDER,
		Enabled = false,
	}, playerGui) :: ScreenGui
	gui = screen
	-- Forme interface : 4 voiles autour du trou (Active : les appuis ailleurs ne passent pas).
	for index = 1, 4 do
		local dim = make("Frame", {
			Name = `Dim{index}`,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = UI_DIM,
			BorderSizePixel = 0,
			Active = true,
			Visible = false,
			ZIndex = 10,
		}, screen) :: Frame
		dim:SetAttribute(Components.BlocksPointer, true)
		-- Toucher ou cliquer hors du trou : « Compris » (PLAN_AIDES §7.0).
		dim.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
				Spotlight.SkipClicked:Fire()
			end
		end)
		dims[index] = dim
	end
	outline = make("Frame", {
		Name = "Outline",
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 11,
	}, screen) :: Frame
	Components.corner(outline, 0.2)
	Components.stroke(outline, GOLD, 3, "Glow")
	-- Forme monde : bords assombris (dégradé vers le centre), sans bloquer quoi que ce soit.
	local edgeSpecs = {
		{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(1, 0.22), rot = 90 },
		{ pos = UDim2.fromScale(0, 0.78), size = UDim2.fromScale(1, 0.22), rot = -90 },
		{ pos = UDim2.fromScale(0, 0), size = UDim2.fromScale(0.18, 1), rot = 0 },
		{ pos = UDim2.fromScale(0.82, 0), size = UDim2.fromScale(0.18, 1), rot = 180 },
	}
	for index, spec in edgeSpecs do
		local edge = make("Frame", {
			Name = `Edge{index}`,
			Position = spec.pos,
			Size = spec.size,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			Active = false,
			Visible = false,
			ZIndex = 5,
		}, screen) :: Frame
		make("UIGradient", {
			Rotation = spec.rot,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, WORLD_EDGE),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, edge)
		edges[index] = edge
	end
	local frame, label, key = paperBubble(screen, "Bubble")
	bubble, bubbleText, bubbleKey = frame, label, key
	bubble.Visible = false
	bubbleScale = make("UIScale", { Scale = 1 }, bubble) :: UIScale
	-- « Passer » (souris, tactile) + aide de touche ; jauge du Rond maintenu.
	skipButton = make("TextButton", {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -24),
		Size = UDim2.fromOffset(150, 48),
		AutoButtonColor = true,
		Text = "",
		Visible = false,
		ZIndex = 30,
	}, screen) :: TextButton
	CarnetKit.Cartouche(skipButton, K.Leather, K.PaperLight)
	skipButton:SetAttribute(Components.BlocksPointer, true)
	skipScale = make("UIScale", { Scale = 1 }, skipButton) :: UIScale
	skipFill = make("Frame", {
		Name = "Fill",
		BackgroundColor3 = K.Gold,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
		ZIndex = 31,
	}, skipButton) :: Frame
	Components.corner(skipFill, 0.2)
	skipLabel = Components.label(skipButton, {
		Name = "Text",
		Position = UDim2.fromOffset(46, 0),
		Size = UDim2.new(1, -54, 1, 0),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Spotlight.TextOf("Skip"),
		ZIndex = 32,
	}, 22)
	local badge = RefonteKit.KeyBadge(skipButton, Enum.KeyCode.ButtonA, nil, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 33,
	})
	CarnetKit.DressKeyBadge(badge)
	skipKey = badge
	skipButton.Activated:Connect(function()
		Spotlight.SkipClicked:Fire()
	end)
end

-- ===== Forme monde : pièces locales =====

local function fxFolder(): Folder
	local folder = fx
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FX_FOLDER
	created.Parent = Workspace
	fx = created
	return created
end

local function localPart(name: string, size: Vector3, cframe: CFrame, transparency: number, shape: Enum.PartType): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = GOLD
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Transparency = transparency
	part.Parent = fxFolder()
	return part
end

local function clearWorld()
	local folder = fx
	if folder then
		folder:ClearAllChildren()
	end
	if worldBubble then
		worldBubble.Enabled = false
	end
	if arrow then
		arrow.Enabled = false
	end
end

local function ensureAnchor(position: Vector3): Attachment
	local existing = anchor
	if existing and existing.Parent then
		existing.WorldPosition = position
		return existing
	end
	local created = Instance.new("Attachment")
	created.Name = FX_FOLDER
	created.WorldPosition = position
	created.Parent = Workspace.Terrain
	anchor = created
	return created
end

local function ensureWorldBubble(at: Attachment): BillboardGui
	local existing = worldBubble
	if existing then
		existing.Adornee = at
		return existing
	end
	local billboard = make("BillboardGui", {
		Name = "MET_SpotBubble",
		Size = UDim2.fromOffset(300, 56),
		StudsOffsetWorldSpace = Vector3.new(0, 10, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 500,
		ResetOnSpawn = false,
		Enabled = false,
	}) :: BillboardGui
	local frame, label, key = paperBubble(billboard, "Bubble")
	frame.Size = UDim2.fromScale(1, 1)
	worldBubbleText, worldKey = label, key
	billboard.Adornee = at
	billboard.Parent = player:FindFirstChildOfClass("PlayerGui")
	worldBubble = billboard
	return billboard
end

local function ensureArrow(at: Attachment): BillboardGui
	local existing = arrow
	if existing then
		existing.Adornee = at
		return existing
	end
	local billboard = make("BillboardGui", {
		Name = "MET_SpotArrow",
		Size = UDim2.fromOffset(34, 34),
		StudsOffsetWorldSpace = Vector3.new(0, 6, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 500,
		ResetOnSpawn = false,
		Enabled = false,
	}) :: BillboardGui
	local diamond = make("Frame", {
		Name = "Chevron",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		Rotation = 45,
		BackgroundColor3 = GOLD,
		BorderSizePixel = 0,
	}, billboard) :: Frame
	Components.stroke(diamond, K.LeatherDark, 3, "Edge")
	billboard.Adornee = at
	billboard.Parent = player:FindFirstChildOfClass("PlayerGui")
	arrow = billboard
	return billboard
end

local function setKey(badge: RefonteKit.KeyBadge?, keyCode: Enum.KeyCode?, letter: string?)
	if badge == nil then
		return
	end
	local frame = badge.frame
	local image = frame:FindFirstChild("Pad") :: ImageLabel?
	local text = frame:FindFirstChild("Letter") :: TextLabel?
	if keyCode == nil and letter == nil then
		frame.Visible = false
		return
	end
	if device == "Gamepad" and keyCode then
		local img = Components.gamepadImage(keyCode)
		if image then
			image.Image = img or ""
			image.Visible = img ~= nil
		end
		if text then
			text.Visible = img == nil
			text.Text = if img == nil then ((Strings.MenusV2.Pads :: any)[keyCode.Name] or keyCode.Name) else ""
		end
		frame.Visible = true
	elseif device == "KeyboardMouse" and letter then
		if image then
			image.Visible = false
		end
		if text then
			text.Visible = true
			text.Text = letter
		end
		frame.Visible = true
	else
		frame.Visible = false
	end
end

-- « Compris » : Croix de la manette, « Compris (Espace) » au clavier, « Touche pour continuer » au tactile.
local function refreshSkip()
	setKey(skipKey, Enum.KeyCode.ButtonA, nil)
	local keyboard = device == "KeyboardMouse"
	local touchText = Spotlight.TextOf("SkipTouch")
	skipLabel.Text = if keyboard
		then Spotlight.TextOf("SkipKeyboard")
		elseif device == "Touch" and touchText ~= "" then touchText
		else Spotlight.TextOf("Skip")
	skipLabel.Position = UDim2.fromOffset(if device == "Gamepad" then 46 else 12, 0)
	skipLabel.Size = UDim2.new(1, if device == "Gamepad" then -54 else -20, 1, 0)
	-- « Passer l'aide » (2e essai du 2026-12-10) : boîtes élargies pour le libellé complet à 22 px.
	skipButton.Size = UDim2.fromOffset(if keyboard then 330 elseif device == "Gamepad" then 210 else 180, 48)
	skipScale.Scale = factor()
end

local function showEdges(on: boolean)
	for _, edge in edges do
		edge.Visible = on
	end
end

local function showDims(on: boolean)
	for _, dim in dims do
		dim.Visible = on
	end
	outline.Visible = on
	bubble.Visible = on
end

-- ===== Forme interface : trou autour de la cible (recalculé à chaque image tant qu'il est montré) =====

local function layoutHole()
	local target = uiTarget
	local screen = gui
	if target == nil or screen == nil then
		return
	end
	-- Cible partie ou cachée (fenêtre fermée, interface qui se replace) : aucun voile ne reste sur l'écran.
	if not target.Parent or not target.Visible or target.AbsoluteSize.X <= 0 or target.AbsoluteSize.Y <= 0 then
		for _, dim in dims do
			dim.Visible = false
		end
		outline.Visible = false
		bubble.Visible = false
		return
	end
	-- Cible revenue (après un clignotement) : voiles et bulle remis, sauf aide réduite au contour.
	outline.Visible = true
	if not uiShrunk then
		for _, dim in dims do
			dim.Visible = true
		end
		bubble.Visible = true
	end
	local size = screen.AbsoluteSize
	-- Coordonnées de la cible ramenées à l'origine de NOTRE écran (Play du 2026-12-12 : en Studio, un ScreenGui
	-- IgnoreGuiInset rapporte AbsolutePosition = (0, -58) ; le trou tombait 58 px trop haut, au-dessus du bouton).
	-- Vaut aussi pour un écran cible qui n'ignore pas l'inset : la différence des origines EST l'inset.
	local topLeft = target.AbsolutePosition - screen.AbsolutePosition
	local box = target.AbsoluteSize
	local w = math.max(MIN_HOLE, box.X + HOLE_PAD * 2)
	local h = math.max(MIN_HOLE, box.Y + HOLE_PAD * 2)
	local cx, cy = topLeft.X + box.X / 2, topLeft.Y + box.Y / 2
	local x0, y0 = math.floor(cx - w / 2), math.floor(cy - h / 2)
	local x1, y1 = x0 + w, y0 + h
	dims[1].Position, dims[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(size.X, math.max(0, y0))
	dims[2].Position, dims[2].Size = UDim2.fromOffset(0, y1), UDim2.fromOffset(size.X, math.max(0, size.Y - y1))
	dims[3].Position, dims[3].Size = UDim2.fromOffset(0, y0), UDim2.fromOffset(math.max(0, x0), h)
	dims[4].Position, dims[4].Size = UDim2.fromOffset(x1, y0), UDim2.fromOffset(math.max(0, size.X - x1), h)
	outline.Position, outline.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(w, h)
	-- Bulle du côté libre : dessous si la cible est dans la moitié haute, sinon dessus ; taille à l'échelle de l'écran
	-- (UIScale depuis le coin haut gauche : la place réelle est bw × f sur 56 × f).
	local f = factor()
	bubbleScale.Scale = f
	local bw = math.min(300, (size.X - 16) / f)
	local bx = math.clamp(cx - bw * f / 2, 8, math.max(8, size.X - bw * f - 8))
	local by = if cy < size.Y / 2 then y1 + 10 else y0 - 56 * f - 10
	bubble.Position, bubble.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(bw, 56)
end

-- ===== API =====

function Spotlight.Init(_deps: Deps)
	if gui then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
end

function Spotlight.Hide()
	current = nil
	uiTarget = nil
	stopTweens()
	if follow then
		follow:Disconnect()
		follow = nil
	end
	clearWorld()
	local screen = gui
	if screen then
		showDims(false)
		showEdges(false)
		skipButton.Visible = false
		screen.Enabled = false
	end
	Spotlight.SetSkipProgress(0)
end

function Spotlight.ShowWorld(id: string, position: Vector3, keyCode: Enum.KeyCode?, letter: string?)
	local screen = gui
	if screen == nil then
		return
	end
	Spotlight.Hide()
	current = id
	screen.Enabled = true
	showEdges(true)
	skipButton.Visible = true
	refreshSkip()
	-- Faisceau doré (colonne) et anneau au sol, locaux.
	local beam = localPart(
		"Beam",
		Vector3.new(36, 2.6, 2.6),
		CFrame.new(position + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		0.78,
		Enum.PartType.Cylinder
	)
	local ring = localPart(
		"Ring",
		Vector3.new(0.2, 9, 9),
		CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		0.45,
		Enum.PartType.Cylinder
	)
	loop(beam, 1.4, { Transparency = 0.88 })
	loop(ring, 1.4, { Transparency = 0.7 })
	local at = ensureAnchor(position)
	local billboard = ensureWorldBubble(at)
	local label = worldBubbleText
	if label then
		label.Text = Spotlight.TextOf(id)
	end
	setKey(worldKey, keyCode, letter)
	billboard.Enabled = true
end

function Spotlight.ShowUi(id: string, target: GuiObject, keyCode: Enum.KeyCode?, letter: string?)
	local screen = gui
	if screen == nil then
		return
	end
	Spotlight.Hide()
	current = id
	uiTarget = target
	uiShrunk = false
	screen.Enabled = true
	showDims(true)
	skipButton.Visible = true
	refreshSkip()
	bubbleText.Text = Spotlight.TextOf(id)
	setKey(bubbleKey, keyCode, letter)
	layoutHole()
	follow = game:GetService("RunService").RenderStepped:Connect(layoutHole)
	local glow = outline:FindFirstChild("Glow")
	if glow then
		loop(glow, 0.9, { Transparency = 0.6 })
	end
end

-- Petite flèche discrète (10 s sans geste) : voiles, bords, bulle et faisceau rangés.
function Spotlight.Shrink()
	local screen = gui
	if screen == nil or current == nil then
		return
	end
	stopTweens()
	showEdges(false)
	-- 2e essai du créateur (2026-12-10) : « Passer » restait en bas à droite pendant le jeu normal sans qu'on sache
	-- ce qu'il passait. Réduite à la petite flèche, l'aide n'a plus rien à passer : le bouton disparaît.
	skipButton.Visible = false
	Spotlight.SetSkipProgress(0)
	if uiTarget then
		-- Interface : le trou et le contour restent, sans voile (rien ne bloque plus).
		uiShrunk = true
		for _, dim in dims do
			dim.Visible = false
		end
		bubble.Visible = false
		outline.Visible = true
		return
	end
	local folder = fx
	if folder then
		folder:ClearAllChildren()
	end
	if worldBubble then
		worldBubble.Enabled = false
	end
	local at = anchor
	if at then
		local chevron = ensureArrow(at)
		chevron.Enabled = true
		loop(chevron, 0.8, { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) })
	end
end

function Spotlight.MoveWorld(position: Vector3)
	local at = anchor
	if at and current and uiTarget == nil then
		at.WorldPosition = position
	end
end

function Spotlight.SetSkipProgress(p: number)
	if gui == nil then
		return
	end
	local value = if typeof(p) == "number" and p == p then math.clamp(p, 0, 1) else 0
	skipFill.Size = UDim2.fromScale(value, 1)
end

function Spotlight.SetDevice(value: RefonteKit.Device)
	device = value
	if current then
		refreshSkip()
	end
end

-- Aide en grand (voile et « Compris ») : faux une fois réduite à la petite flèche.
function Spotlight.IsOpen(): boolean
	return current ~= nil and skipButton ~= nil and skipButton.Visible
end

function Spotlight.Current(): string?
	return current
end

return Spotlight
