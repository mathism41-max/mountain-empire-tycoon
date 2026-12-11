--!strict
-- MenuKit : socle commun des menus v2 (DEC-113, docs/ui/MENUS_V2.md §4-5). Propriétaire : ui-ux.
-- Sert à « Ma station » et « Paramètres » (B, panneau de bois), « Quêtes », « Cadeaux » et « Carte » (A, carnet de
-- Steve), et au cadre de « Construire » (B) :
-- - Commun : bouton Fermer visible en haut à droite (glyphe selon l'entrée : Rond, touche Retour arrière, croix seule
--   au toucher ; ≥ 44 px), barre d'aides de touches (icônes PlayStation / Xbox par GetImageForKeyCode, touches du
--   clavier dessinées, rien au toucher), image de sélection manette (encre + halo or + flèche de laiton), survol et
--   pression (agrandissement 4 % en 0,08 s, « tic » UiMove plus doux, au plus un toutes les 80 ms), sons existants.
-- - B : tableau de planches (titre gravé, vis), onglets en flèches de direction, plaque émaillée, punaises, voyants,
--   feuille de papier épinglée (onglets dont le contenu est sur papier).
-- - A : couverture de cuir surpiquée à gros coins de laiton, pages lignées à marge rouge, intercalaires, tampon,
--   trombone, enveloppe, bordure en pointillés, case à cocher.
-- Réduire les mouvements (GuiService.ReducedMotionEnabled) : aucun agrandissement ni rebond ; les sons restent.
-- Matières PROVISOIRES faites en UI (dégradés, contours, coins) : aucune image n'existe encore (CarnetTheme.Assets vide).
-- Affichage seulement : aucun réseau, aucune donnée de jeu. Règles pures : UI/MenuRules.

local Components = require(script.Parent:WaitForChild("Components"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local F = CarnetTheme.Fonts
local M = Strings.MenusV2
local make = Components.make
local TweenService = game:GetService("TweenService")

local MenuKit = {}

MenuKit.DisabledAttribute = "MET_Disabled" -- bouton désactivé : aucun son de survol (le refus reste au clic)

function MenuKit.Device(input: any?): RefonteKit.Device
	return RefonteKit.Device(input)
end

local function cornerPx(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

local function gradient(parent: Instance, top: Color3, bottom: Color3, rotation: number?): UIGradient
	return make(
			"UIGradient",
			{ Color = ColorSequence.new(top, bottom), Rotation = rotation or 90 },
			parent
		) :: UIGradient
end

local function textLabel(parent: Instance, props: { [string]: any }): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		FontFace = F.Body,
		TextSize = 20,
		TextColor3 = K.Ink,
		TextWrapped = false,
		Text = "",
	}, nil) :: TextLabel
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

MenuKit.Text = textLabel

-- ===== Survol, pression, sélection =====

local lastHoverSound: number? = nil

local function hoverSound(disabled: boolean)
	local now = os.clock()
	if MenuRules.HoverSoundAllowed(lastHoverSound, now, disabled) then
		lastHoverSound = now
		Feedback.PlayTone("UiMove", 0.3 * MenuRules.HoverVolume, nil, "Interface")
	end
end

local function isDisabled(button: GuiObject): boolean
	return button:GetAttribute(MenuKit.DisabledAttribute) == true or not button.Active
end

-- Image de sélection manette des menus v2 (MENUS_V2 §5.3) : contour d'encre + halo or + petite flèche de laiton à
-- gauche ; visible sur le papier ET sur le bois ou le cuir.
function MenuKit.SelectionImage(): Frame
	local frame = make("Frame", {
		Name = "MenuSelection",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-6, -6),
		Size = UDim2.new(1, 12, 1, 12),
	}) :: Frame
	cornerPx(frame, 9)
	Components.stroke(frame, K.Selection, 3, "Halo")
	local inner = make("Frame", {
		Name = "Ink",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(3, 3),
		Size = UDim2.new(1, -6, 1, -6),
	}, frame) :: Frame
	cornerPx(inner, 7)
	Components.stroke(inner, K.Ink, 2.5, "InkLine")
	local arrow = make("Frame", {
		Name = "Pointer",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, -6, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		Rotation = 45,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
	}, frame) :: Frame
	Components.stroke(arrow, K.BrassDark, 1.5, "Edge")
	return frame
end

-- Survol (souris), pression (souris, toucher) et sélection (manette) d'un bouton. `visual` : objet qui grandit (par
-- défaut le bouton ; un bouton transparent posé sur une étiquette fait grandir l'étiquette). Une fois par bouton.
function MenuKit.Interactive(button: GuiButton, visual: GuiObject?)
	if button:GetAttribute("MET_MenuHover") then
		return
	end
	button:SetAttribute("MET_MenuHover", true)
	local target = visual or button
	local existing = target:FindFirstChildOfClass("UIScale")
	-- RefonteKit.GrowOnSelect gère déjà la sélection manette (SelectScale) : on n'y ajoute que la souris.
	local selectionHandled = existing ~= nil and existing.Name == "SelectScale"
	local scale = existing or make("UIScale", { Name = "HoverScale", Scale = 1 }, target) :: UIScale
	local hovered = false
	local function look(state: "Idle" | "Hover" | "Press")
		if Components.reducedMotion() then
			scale.Scale = 1
			return
		end
		local value = if state == "Hover"
			then MenuRules.HoverScale
			elseif state == "Press" then MenuRules.PressScale
			else 1
		local time = if state == "Hover"
			then MenuRules.HoverIn
			elseif state == "Press" then MenuRules.PressTime
			else MenuRules.HoverOut
		Components.tween(scale, time, { Scale = value })
	end
	button.MouseEnter:Connect(function()
		hovered = true
		look("Hover")
		hoverSound(isDisabled(button))
	end)
	button.MouseLeave:Connect(function()
		hovered = false
		look("Idle")
	end)
	button.MouseButton1Down:Connect(function()
		look("Press")
	end)
	button.MouseButton1Up:Connect(function()
		look(if hovered then "Hover" else "Idle")
	end)
	if not selectionHandled then
		button.SelectionGained:Connect(function()
			look("Hover")
			Feedback.Play("UiMove")
		end)
		button.SelectionLost:Connect(function()
			look(if hovered then "Hover" else "Idle")
		end)
	end
end

-- Bouton transparent plein cadre posé sur un visuel (onglet, carte) : c'est le parent qui grandit.
local function visualFor(button: GuiButton): GuiObject?
	local parent = button.Parent
	if
		parent
		and parent:IsA("GuiObject")
		and button.BackgroundTransparency >= 1
		and button.Size == UDim2.fromScale(1, 1)
		and (not button:IsA("TextButton") or (button :: TextButton).Text == "")
	then
		return parent :: GuiObject
	end
	return nil
end

local function dressInteractive(object: Instance)
	if object:IsA("GuiButton") then
		MenuKit.Interactive(object, visualFor(object))
	end
	if object:IsA("GuiObject") and object.Selectable and object:GetAttribute("MET_MenuSelection") == nil then
		object:SetAttribute("MET_MenuSelection", true)
		object.SelectionImageObject = MenuKit.SelectionImage()
	end
end

-- Tout ce qui se clique sous `root` (et tout ce qui s'y ajoutera : lignes reconstruites, cartes) reçoit le survol, la
-- pression et l'image de sélection des menus v2. Une fois par racine.
function MenuKit.InteractiveAll(root: Instance)
	if root:GetAttribute("MET_MenuInteractive") then
		return
	end
	root:SetAttribute("MET_MenuInteractive", true)
	for _, descendant in root:GetDescendants() do
		dressInteractive(descendant)
	end
	root.DescendantAdded:Connect(function(descendant: Instance)
		task.defer(function()
			if descendant.Parent then
				dressInteractive(descendant)
			end
		end)
	end)
end

-- ===== Glyphes de touches =====

-- Flèche dessinée (aucun glyphe ← → dans la police) : vers la droite, ou la gauche si `left`.
local function drawnArrow(parent: Instance, color: Color3, left: boolean, size: number)
	local arrow = Components.arrow(parent, {
		Size = UDim2.fromOffset(size, size),
		LayoutOrder = 1,
	})
	Components.setArrow(arrow, "Flat", color)
	arrow.frame.Rotation = if left then 180 else 0
end

-- Touche du clavier dessinée : « Left » / « Right » (◀ / ▶), « Backspace » (flèche + « Retour »), sinon un mot.
function MenuKit.KeyCap(parent: Instance, key: string, height: number?, layoutOrder: number?): Frame
	local h = height or 30
	local cap = make("Frame", {
		Name = `Key{key}`,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(h, h),
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
		LayoutOrder = layoutOrder or 0,
	}, parent) :: Frame
	cornerPx(cap, 6)
	Components.stroke(cap, K.LeatherDark, 1.5, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 7),
		PaddingRight = UDim.new(0, 7),
	}, cap)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, cap)
	if key == "Left" or key == "Right" then
		-- Triangles pleins ◀ ▶ (Play du 2026-12-09 : les flèches dessinées se confondaient entre elles et avec
		-- Retour) ; mêmes glyphes que les flèches tactiles de ChestPicker.
		textLabel(cap, {
			Name = "Text",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(math.floor(h * 0.6), h),
			FontFace = F.BodyBold,
			TextSize = math.floor(h * 0.62),
			TextColor3 = K.Ink,
			Text = if key == "Left" then "◀" else "▶",
		})
	else
		if key == "Backspace" then
			drawnArrow(cap, K.Ink, true, math.floor(h * 0.5))
		end
		textLabel(cap, {
			Name = "Text",
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, h),
			FontFace = F.BodyBold,
			TextSize = math.floor(h * 0.6),
			TextColor3 = K.Ink,
			Text = if key == "Backspace" then M.Keys.Backspace else key,
		})
	end
	return cap
end

-- Bouton de manette (icône de Roblox selon la manette branchée), sinon son nom dans une pastille sombre.
function MenuKit.PadGlyph(parent: Instance, keyName: string, height: number?, layoutOrder: number?): GuiObject
	local h = height or 32
	local ok, keyCode = pcall(function(): Enum.KeyCode
		return (Enum.KeyCode :: any)[keyName]
	end)
	local image = if ok and keyCode then Components.gamepadImage(keyCode) else nil
	if image then
		return make("ImageLabel", {
			Name = `Pad{keyName}`,
			BackgroundTransparency = 1,
			Image = image,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(h, h),
			LayoutOrder = layoutOrder or 0,
		}, parent) :: ImageLabel
	end
	local pill = textLabel(parent, {
		Name = `Pad{keyName}`,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(h, h),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0,
		FontFace = F.BodyBold,
		TextSize = math.floor(h * 0.55),
		TextColor3 = K.Stitch,
		Text = (M.Pads :: any)[keyName] or keyName,
		LayoutOrder = layoutOrder or 0,
	})
	cornerPx(pill, math.floor(h / 2))
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, pill)
	return pill
end

-- Glyphe d'une touche selon l'appareil (manette : bouton ; clavier : touche dessinée).
local function glyph(parent: Instance, key: string, device: string, height: number, order: number)
	if device == "Gamepad" then
		MenuKit.PadGlyph(parent, key, height, order)
	else
		MenuKit.KeyCap(parent, key, height - 2, order)
	end
end

-- ===== Barre d'aides de touches (bas de chaque menu) =====

export type HintBar = {
	frame: Frame,
	set: (hints: { MenuRules.Hint }, device: string, touchText: string?, prefix: string?) -> (),
}

-- `ink` : couleur du texte (Fil sur le bois ou le cuir). Tactile : `touchText` seul (pas de touches à montrer).
function MenuKit.HintBar(parent: Instance, props: { [string]: any }, ink: Color3?): HintBar
	local frame = make("Frame", {
		Name = "Hints",
		BackgroundTransparency = 1,
	}, nil) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	frame.Parent = parent
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 26),
	}, frame)
	local color = ink or K.Stitch
	local function clear()
		for _, child in frame:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
	end
	local function set(hints: { MenuRules.Hint }, device: string, touchText: string?, prefix: string?)
		clear()
		if device == "Touch" then
			if touchText and touchText ~= "" then
				textLabel(frame, {
					Name = "Touch",
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					TextSize = 20,
					TextColor3 = color,
					Text = touchText,
				})
			end
			return
		end
		for index, hint in hints do
			local keys = MenuRules.HintKeys(hint, device)
			if #keys > 0 then
				local group = make("Frame", {
					Name = `Hint{index}`,
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					LayoutOrder = index,
				}, frame) :: Frame
				make("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}, group)
				local order = 0
				if prefix and index == 1 and device ~= "Gamepad" then
					order += 1
					textLabel(group, {
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.new(0, 0, 1, 0),
						TextSize = 20,
						TextColor3 = color,
						Text = prefix,
						LayoutOrder = order,
					})
				end
				for _, key in keys do
					order += 1
					glyph(group, key, device, 30, order)
				end
				textLabel(group, {
					Name = "Text",
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.new(0, 0, 1, 0),
					TextSize = 20,
					TextColor3 = color,
					Text = hint.text,
					LayoutOrder = order + 1,
				})
			end
		end
	end
	return { frame = frame, set = set }
end

-- ===== Bouton Fermer (MENUS_V2 §5.4) =====

export type CloseButton = { button: TextButton, set: (device: string) -> () }

-- Toujours visible en haut à droite ; hors du parcours de la croix (Rond suffit à la manette). `face` : fond (bois
-- foncé, cuir foncé). Clic ou toucher partout.
function MenuKit.CloseButton(parent: Instance, props: { [string]: any }, face: Color3, onClose: () -> ()): CloseButton
	local button = make("TextButton", {
		Name = "Close",
		AutoButtonColor = true,
		BackgroundColor3 = face,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
		Size = UDim2.fromOffset(160, 46),
	}, nil) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	button.Parent = parent
	cornerPx(button, 8)
	Components.stroke(button, K.Brass, 2, "Edge")
	button:SetAttribute(Components.BlocksPointer, true)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, button)
	local holder = make("Frame", {
		Name = "Glyph",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(32, 32),
		LayoutOrder = 1,
	}, button) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, holder)
	textLabel(button, {
		Name = "Label",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32),
		FontFace = F.BodyBold,
		TextSize = 22,
		TextColor3 = K.Stitch,
		Text = M.Close,
		LayoutOrder = 2,
	})
	local function set(device: string)
		for _, child in holder:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local kind = MenuRules.CloseGlyph(device)
		if kind == "PadB" then
			MenuKit.PadGlyph(holder, "ButtonB", 32)
		elseif kind == "Backspace" then
			MenuKit.KeyCap(holder, "Backspace", 28)
		else
			-- Croix dessinée (deux traits) : rien d'autre au toucher.
			local cross = make("Frame", {
				Name = "Cross",
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(26, 26),
			}, holder) :: Frame
			for _, angle in { 45, -45 } do
				local bar = make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.new(1, 0, 0, 4),
					Rotation = angle,
					BackgroundColor3 = K.Stitch,
					BorderSizePixel = 0,
				}, cross)
				cornerPx(bar, 2)
			end
		end
	end
	button.Activated:Connect(onClose)
	MenuKit.Interactive(button)
	return { button = button, set = set }
end

-- ===== Petits objets =====

-- Vis à tête fendue (coins des planches et de la plaque émaillée).
function MenuKit.Screw(parent: Instance, position: UDim2, size: number?, zIndex: number?): Frame
	local s = size or 10
	local screw = make("Frame", {
		Name = "Screw",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(s, s),
		BackgroundColor3 = B.Screw,
		BorderSizePixel = 0,
		ZIndex = zIndex or 1,
	}, parent) :: Frame
	cornerPx(screw, math.ceil(s / 2))
	gradient(screw, B.Screw, B.ScrewDark, 45)
	local slot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.8, 0, 0, 1.5),
		Rotation = 30,
		BackgroundColor3 = B.ScrewDark,
		BorderSizePixel = 0,
		ZIndex = zIndex or 1,
	}, screw)
	slot.Name = "Slot"
	return screw
end

-- Punaise rouge (forfait, note épinglée, feuille).
function MenuKit.Pin(parent: Instance, position: UDim2, zIndex: number?): Frame
	local pin = make("Frame", {
		Name = "Pin",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = position,
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = B.Pin,
		BorderSizePixel = 0,
		ZIndex = zIndex or 5,
	}, parent) :: Frame
	cornerPx(pin, 8)
	gradient(pin, B.PinLight, B.Pin, 45)
	Components.stroke(pin, Color3.fromHex("7A1F17"), 1, "Edge")
	return pin
end

-- ===== Barre à voyants (tableau d'état des remontées) =====

export type Segments = { frame: Frame, cells: { Frame }, set: (lit: number, role: string) -> () }

function MenuKit.Segments(parent: Instance, count: number, props: { [string]: any }): Segments
	local frame = make("Frame", {
		Name = "Segments",
		BackgroundTransparency = 1,
	}, nil) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	frame.Parent = parent
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	}, frame)
	local cells: { Frame } = {}
	for index = 1, count do
		local cell = make("Frame", {
			Name = `Cell{index}`,
			LayoutOrder = index,
			Size = UDim2.new(1 / count, -2, 0.82, 0),
			BackgroundColor3 = B.SegOff,
			BorderSizePixel = 0,
			ZIndex = frame.ZIndex,
		}, frame) :: Frame
		cornerPx(cell, 2)
		cells[index] = cell
	end
	local function set(lit: number, role: string)
		-- "Quiet" (passe anti-IA, MENUS_V2 §9) : voyant crème, pour laisser l'accent au seul lieu mis en avant.
		local on = if role == "Weak"
			then B.SegRed
			elseif role == "Focus" or role == "Top" then B.SegGold
			elseif role == "Quiet" then B.Chalk
			else B.SegOn
		for index, cell in cells do
			cell.BackgroundColor3 = if index <= lit then on else B.SegOff
		end
	end
	return { frame = frame, cells = cells, set = set }
end

-- ===== Direction B : tableau de bois =====

export type ArrowTab = {
	frame: Frame,
	label: TextLabel,
	hit: TextButton,
	setActive: (active: boolean) -> (),
	setWidth: (width: number) -> (),
}

local TAB_H = 44

-- Onglet en flèche de direction (bois ; actif : émail crème, plus haut). Jamais la couleur seule : l'actif est aussi
-- plus haut et son texte passe à l'encre.
function MenuKit.ArrowTab(parent: Instance, text: string, zIndex: number): ArrowTab
	local frame = make("Frame", {
		Name = "ArrowTab",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(110, TAB_H),
		ZIndex = zIndex,
	}, parent) :: Frame
	local function piece(name: string, color: Color3, z: number, offset: number): (Frame, Frame)
		local body = make("Frame", {
			Name = name .. "Body",
			Position = UDim2.fromOffset(offset, offset),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = z,
		}, frame) :: Frame
		cornerPx(body, 3)
		local tip = make("Frame", {
			Name = name .. "Tip",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = z,
		}, frame) :: Frame
		cornerPx(tip, 3)
		return body, tip
	end
	local shadowBody, shadowTip = piece("Shadow", B.TabShadow, zIndex, 3)
	local body, tip = piece("Face", B.TabWood, zIndex + 1, 0)
	local label = textLabel(frame, {
		Name = "Label",
		Position = UDim2.fromOffset(10, 0),
		FontFace = F.Engraved,
		TextColor3 = K.Stitch,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = text,
		ZIndex = zIndex + 2,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 24 }, label)
	local hit = make("TextButton", {
		Name = "Hit",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Selectable = false,
		ZIndex = zIndex + 3,
	}, frame) :: TextButton
	hit:SetAttribute(Components.BlocksPointer, true)
	local width = 110
	local active = false
	local function layout()
		local h = if active then TAB_H else TAB_H - 6
		local y = if active then 0 else 4
		local tipSide = math.floor(h / math.sqrt(2))
		local bodyW = width - math.floor(h / 2)
		frame.Size = UDim2.fromOffset(width, TAB_H)
		local function place(b: Frame, t: Frame, off: number)
			b.Position = UDim2.fromOffset(off, y + off)
			b.Size = UDim2.fromOffset(bodyW, h)
			t.Size = UDim2.fromOffset(tipSide, tipSide)
			t.Position = UDim2.fromOffset(bodyW + off, y + off + h / 2)
		end
		place(shadowBody, shadowTip, 3)
		place(body, tip, 0)
		label.Position = UDim2.fromOffset(10, y + 4)
		label.Size = UDim2.fromOffset(bodyW - 6, h - 8)
	end
	local function setActive(value: boolean)
		active = value
		body.BackgroundColor3 = if active then B.Enamel else B.TabWood
		tip.BackgroundColor3 = body.BackgroundColor3
		label.TextColor3 = if active then K.Ink else K.Stitch
		layout()
	end
	local function setWidth(value: number)
		width = value
		layout()
	end
	setActive(false)
	MenuKit.Interactive(hit, frame)
	return { frame = frame, label = label, hit = hit, setActive = setActive, setWidth = setWidth }
end

export type Board = {
	header: Frame,
	title: TextLabel,
	tabsHost: Frame,
	close: CloseButton,
	hints: HintBar,
	sheet: Frame,
}

local HEADER_H = 56
local TITLE_W = 236

-- Planches du panneau B (jointes par des joints sombres), la 1re plus claire (66 px) pour le titre gravé, et 4 vis.
-- En Scale : sert aussi aux panneaux dont la taille change (Paramètres). `props` : position et taille si le cadre a
-- une UIPadding (par défaut : 7 px de bord) ; `zIndex` des planches (1).
function MenuKit.Planks(frame: GuiObject, props: { [string]: any }?, zIndex: number?): Frame
	local z = zIndex or 1
	frame.BackgroundColor3 = B.Frame
	frame.BackgroundTransparency = 0
	local planks = make("Frame", {
		Name = "Planks",
		Position = UDim2.fromOffset(7, 7),
		Size = UDim2.new(1, -14, 1, -14),
		BackgroundColor3 = B.PlankGap,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = z,
	}, nil) :: Frame
	for key, value in props or {} do
		(planks :: any)[key] = value
	end
	planks.Parent = frame
	cornerPx(planks, 8)
	local headerH = 66
	local count = 5
	for index = 1, count + 1 do
		local color = if index == 1 then B.HeaderPlank elseif index % 2 == 0 then B.Plank else B.PlankAlt
		local position, size
		if index == 1 then
			position, size = UDim2.new(), UDim2.new(1, 0, 0, headerH - 2)
		else
			local share = (index - 2) / count
			position = UDim2.new(0, 0, share, math.floor(headerH * (1 - share)))
			size = UDim2.new(1, 0, 1 / count, -math.floor(headerH / count) - 2)
		end
		local plank = make("Frame", {
			Name = `Plank{index}`,
			Position = position,
			Size = size,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = z,
		}, planks) :: Frame
		gradient(plank, color:Lerp(B.PlankLight, if index == 1 then 0.25 else 0.18), color, 90)
		-- Deux fils du bois, très discrets.
		for grain = 1, 2 do
			make("Frame", {
				Name = "Grain",
				Position = UDim2.new(0.05 + 0.3 * grain, 0, grain * 0.3, 0),
				Size = UDim2.new(0.4, 0, 0, 1),
				BackgroundColor3 = B.PlankGap,
				BackgroundTransparency = 0.8,
				BorderSizePixel = 0,
				ZIndex = z,
			}, plank)
		end
	end
	for _, anchor in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		MenuKit.Screw(
			planks,
			UDim2.new(anchor.X, if anchor.X == 0 then 11 else -11, anchor.Y, if anchor.Y == 0 then 11 else -11),
			10,
			z + 1
		)
	end
	return planks
end

-- Titre du panneau de bois : lettres crème (Oswald) cernées d'un contour sombre, nettes (Play du 2026-12-09 : les
-- lettres sombres « gravées » avec reflet décalé étaient floues et presque illisibles sur le bois). Contraste crème sur
-- la planche du haut 5,1:1. `maxSize` : texte ajusté au cadre (TextScaled) jusqu'à cette taille ; nil : la taille du
-- label est gardée (Paramètres : agrandie selon la taille de texte préférée du joueur).
function MenuKit.Engrave(label: TextLabel, maxSize: number?)
	label.FontFace = F.Engraved
	label.TextColor3 = K.Stitch
	label.TextStrokeTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.BackgroundTransparency = 1
	if maxSize then
		label.TextScaled = true
		make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = maxSize }, label)
	end
	make("UIStroke", {
		Name = "Outline",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Color = B.Engrave,
		Thickness = 1.5,
		Transparency = 0.1,
	}, label)
end

-- Habille une fenêtre RefonteKit.Window en tableau de bois de la cabane du gardien : planches (titre sur une planche
-- plus claire), cadre, vis, titre gravé, bouton Fermer, barre d'aides en bas, feuille épinglée (masquée) pour les
-- onglets dont le contenu est sur papier. Le corps (win.body) passe sous l'en-tête : en-tête 56, contenu, aides 44.
function MenuKit.DressBoard(win: RefonteKit.Window, titleText: string, onClose: () -> ()): Board
	local frame = win.frame
	frame.BackgroundColor3 = B.Frame
	frame.BackgroundTransparency = 0
	for _, child in frame:GetChildren() do
		if child:IsA("UICorner") then
			child.CornerRadius = UDim.new(0, 12)
		elseif child:IsA("UIStroke") then
			child.Color = B.PlankGap
			child.Thickness = 3
		elseif child.Name == "Sign" and child:IsA("GuiObject") then
			child.Visible = false
		end
	end
	MenuKit.Planks(frame)
	-- Corps : sous l'en-tête, au-dessus de la barre d'aides.
	win.body.Position = UDim2.fromOffset(20, 12)
	win.body.Size = UDim2.new(1, -40, 1, -(12 + 44 + 12))
	local header = make("Frame", {
		Name = "Header",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 10),
		Size = UDim2.new(1, -40, 0, HEADER_H),
		ZIndex = 24,
	}, frame) :: Frame
	local title = textLabel(header, {
		Name = "Title",
		Position = UDim2.fromOffset(11, 5),
		Size = UDim2.fromOffset(TITLE_W, HEADER_H - 12),
		Text = titleText,
		ZIndex = 25,
	})
	MenuKit.Engrave(title, 42)
	local close = MenuKit.CloseButton(header, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		ZIndex = 26,
	}, B.Frame, onClose)
	local tabsHost = make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(TITLE_W + 16, 6),
		Size = UDim2.new(1, -(TITLE_W + 16 + 176), 0, HEADER_H - 8),
		ZIndex = 24,
	}, header) :: Frame
	local hints = MenuKit.HintBar(frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -60, 0, 38),
		ZIndex = 24,
	}, K.Stitch)
	-- Feuille de papier épinglée derrière le corps (onglets dont le contenu est sur papier).
	local sheet = make("Frame", {
		Name = "Sheet",
		Position = UDim2.fromOffset(12, 12 + 60 - 6),
		Size = UDim2.new(1, -24, 1, -(12 + 60 - 6) - 50),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
	}, frame) :: Frame
	cornerPx(sheet, 3)
	gradient(sheet, K.PaperLight, K.Paper, 90)
	Components.stroke(sheet, K.PaperEdge, 1.5, "Edge")
	for _, x in { 0, 1 } do
		MenuKit.Pin(sheet, UDim2.new(x, if x == 0 then 10 else -10, 0, 8), 6)
	end
	return {
		header = header,
		title = title,
		tabsHost = tabsHost,
		close = close,
		hints = hints,
		sheet = sheet,
	}
end

-- ===== Construire (B, cadre seulement : BuildTray appartient au Lead Luau, MENUS_V2 §4.4) =====

export type Tray = { planks: Frame, header: Frame, close: CloseButton, hints: HintBar }

-- Habille le plateau de construction en bande de planches : planche du haut (66 px) pour les onglets Bâtir · Décor ·
-- Modèles (à poser par le Lead dans `header`), bouton Fermer vissé à droite, barre d'aides de touches en bas (au fil
-- crème). Ne touche ni à la logique ni à la sélection du plateau ; le Lead branche `close.set(device)` et
-- `hints.set(...)` sur ses changements d'appareil et d'onglet.
function MenuKit.DressTray(frame: Frame, onClose: () -> ()): Tray
	local planks = MenuKit.Planks(frame, nil, math.max(0, frame.ZIndex - 1))
	local header = make("Frame", {
		Name = "TrayHeader",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 10),
		Size = UDim2.new(1, -(20 + 176), 0, HEADER_H),
		ZIndex = frame.ZIndex + 2,
	}, frame) :: Frame
	local close = MenuKit.CloseButton(frame, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 15),
		ZIndex = frame.ZIndex + 3,
	}, B.Frame, onClose)
	local hints = MenuKit.HintBar(frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -60, 0, 36),
		ZIndex = frame.ZIndex + 2,
	}, K.Stitch)
	return { planks = planks, header = header, close = close, hints = hints }
end

-- Plaque émaillée vissée (note de la station, numéros, Paramètres) : bord sombre, émail crème, 4 vis.
function MenuKit.EnamelPlate(parent: Instance, props: { [string]: any }): Frame
	local plate = make("Frame", {
		Name = "EnamelPlate",
		BackgroundColor3 = B.EnamelEdge,
		BorderSizePixel = 0,
	}, nil) :: Frame
	for key, value in props do
		(plate :: any)[key] = value
	end
	plate.Parent = parent
	cornerPx(plate, 10)
	local face = make("Frame", {
		Name = "Face",
		Position = UDim2.fromOffset(5, 5),
		Size = UDim2.new(1, -10, 1, -10),
		BackgroundColor3 = B.Enamel,
		BorderSizePixel = 0,
		ZIndex = plate.ZIndex,
	}, plate) :: Frame
	cornerPx(face, 7)
	gradient(face, K.PaperLight:Lerp(Color3.new(1, 1, 1), 0.4), B.EnamelShade, 90)
	for _, anchor in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		MenuKit.Screw(
			face,
			UDim2.new(anchor.X, if anchor.X == 0 then 11 else -11, anchor.Y, if anchor.Y == 0 then 11 else -11),
			8,
			plate.ZIndex
		)
	end
	return face
end

-- ===== Direction A : carnet de Steve =====

-- Couverture : cuir surpiqué + 4 gros coins de laiton (côté `corner`, défaut 34).
function MenuKit.DressBook(box: Frame, corner: number?)
	local side = corner or 34
	box.BackgroundColor3 = K.Leather
	box.BackgroundTransparency = 0
	box.BorderSizePixel = 0
	cornerPx(box, 14)
	gradient(box, K.LeatherLight, K.LeatherDark, 90)
	Components.stroke(box, K.LeatherDark, 3, "Edge")
	local stitch = make("Frame", {
		Name = "Stitch",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(9, 9),
		Size = UDim2.new(1, -18, 1, -18),
		ZIndex = box.ZIndex,
	}, box) :: Frame
	cornerPx(stitch, 9)
	MenuKit.Dashed(stitch, K.Stitch, 1.5, 0.25)
	for index, anchor in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		local piece = make("Frame", {
			Name = "BrassCorner",
			AnchorPoint = anchor,
			Position = UDim2.new(anchor.X, if anchor.X == 0 then -3 else 3, anchor.Y, if anchor.Y == 0 then -3 else 3),
			Size = UDim2.fromOffset(side, side),
			BackgroundColor3 = K.Brass,
			BorderSizePixel = 0,
			ZIndex = box.ZIndex + 6,
		}, box) :: Frame
		cornerPx(piece, math.floor(side * 0.45))
		gradient(piece, K.BrassLight, K.BrassDark, 45 + (index - 1) * 90)
		Components.stroke(piece, K.BrassDark, 1.5, "Edge")
	end
end

-- Bordure en pointillés : 4 bords de 1 px (épaisseur `thickness`), chacun coupé en tirets par un dégradé de
-- transparence (UIStroke n'a pas de pointillés). Sur un cadre de taille automatique : suit sa taille.
function MenuKit.Dashed(frame: GuiObject, color: Color3, thickness: number?, transparency: number?)
	local t = thickness or 2
	local base = transparency or 0
	local keys = {}
	local dashes = 6 -- NumberSequence : 20 points au plus (6 × 3 + 1)
	for index = 0, dashes - 1 do
		local a = index / dashes
		local b = a + 0.62 / dashes
		table.insert(keys, NumberSequenceKeypoint.new(a, base))
		table.insert(keys, NumberSequenceKeypoint.new(b, base))
		table.insert(keys, NumberSequenceKeypoint.new(math.min(1, b + 0.0005), 1))
	end
	table.insert(keys, NumberSequenceKeypoint.new(1, 1))
	local sequence = NumberSequence.new(keys)
	for _, edge in
		{
			{ "Top", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, t), 0 },
			{ "Bottom", UDim2.new(0, 0, 1, -t), UDim2.new(1, 0, 0, t), 0 },
			{ "Left", UDim2.new(0, 0, 0, 0), UDim2.new(0, t, 1, 0), 90 },
			{ "Right", UDim2.new(1, -t, 0, 0), UDim2.new(0, t, 1, 0), 90 },
		}
	do
		local line = make("Frame", {
			Name = "Dash" .. edge[1],
			Position = edge[2],
			Size = edge[3],
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = frame.ZIndex,
		}, frame) :: Frame
		make("UIGradient", { Transparency = sequence, Rotation = edge[4] }, line)
	end
end

export type Page = { frame: Frame, lines: Frame }

-- Page lignée du carnet : papier (ombre vers la reliure), lignes pâles tous les 34 px, marge rouge si `margin`.
-- `height` : hauteur à ligner (pixels de référence) quand la page est en Scale ; la page découpe ce qui dépasse.
function MenuKit.BookPage(
	parent: Instance,
	props: { [string]: any },
	side: "Left" | "Right",
	margin: number?,
	height: number?
): Page
	local page = make("Frame", {
		Name = side .. "Page",
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
	}, nil) :: Frame
	for key, value in props do
		(page :: any)[key] = value
	end
	page.Parent = parent
	cornerPx(page, 4)
	-- Ombre de la reliure : à droite de la page de gauche, à gauche de la page de droite.
	gradient(page, K.PaperLight, K.Paper, if side == "Left" then 0 else 180)
	local lines = make("Frame", {
		Name = "Lines",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = page.ZIndex,
	}, page) :: Frame
	local lined = height or page.Size.Y.Offset
	local step = 34
	local y = 46
	while y < lined - 8 do
		make("Frame", {
			Name = "Line",
			Position = UDim2.fromOffset(12, y),
			Size = UDim2.new(1, -24, 0, 1),
			BackgroundColor3 = Color3.fromHex("9DB7CF"),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
			ZIndex = page.ZIndex,
		}, lines)
		y += step
	end
	if margin then
		make("Frame", {
			Name = "Margin",
			Position = UDim2.fromOffset(margin, 0),
			Size = UDim2.new(0, 2, 1, 0),
			BackgroundColor3 = K.RedInk,
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = page.ZIndex,
		}, lines)
	end
	return { frame = page, lines = lines }
end

export type PaperTab = {
	button: TextButton,
	setActive: (active: boolean) -> (),
	setWidth: (width: number) -> (),
}

-- Onglet intercalaire de papier (A) : actif plus haut, de la couleur de la page, souligné au crayon ; teinte `tint`.
function MenuKit.PaperTab(parent: Instance, text: string, tint: Color3, layoutOrder: number): PaperTab
	local button = make("TextButton", {
		Name = "Tab",
		AutoButtonColor = false,
		BackgroundColor3 = tint,
		BorderSizePixel = 0,
		Selectable = false,
		Size = UDim2.fromOffset(150, 44),
		FontFace = F.Hand,
		TextSize = 24,
		TextColor3 = K.InkSoft,
		Text = text,
		LayoutOrder = layoutOrder,
	}, parent) :: TextButton
	cornerPx(button, 9)
	local edge = Components.stroke(button, K.PaperEdge, 1.5, "Edge")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	make("UIPadding", { PaddingBottom = UDim.new(0, 6) }, button)
	local underline = make("Frame", {
		Name = "Underline",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -2),
		Size = UDim2.new(0.62, 0, 0, 2),
		BackgroundColor3 = K.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		Visible = false,
	}, button) :: Frame
	button:SetAttribute(Components.BlocksPointer, true)
	local width = 150
	local active = false
	local function setActive(value: boolean)
		active = value
		button.Size = UDim2.fromOffset(width, if value then 52 else 42)
		button.BackgroundColor3 = if value then K.PaperLight else tint
		button.TextColor3 = if value then K.Ink else K.InkSoft
		underline.Visible = value
	end
	-- 2026-12-11 (journal à 4 intercalaires, onglet « Du jour ») : largeur réglable, 150 par défaut.
	local function setWidth(value: number)
		width = value
		setActive(active)
	end
	setActive(false)
	return { button = button, setActive = setActive, setWidth = setWidth }
end

-- Tampon encré (« EN COURS », « RÉUSSIE ») : texte Special Elite dans un cadre encré ; `rotation` seulement hors d'un
-- parent qui découpe (ScrollingFrame).
function MenuKit.Stamp(parent: Instance, text: string, color: Color3, props: { [string]: any }): TextLabel
	local stamp = textLabel(parent, {
		Name = "Stamp",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		FontFace = F.Stamp,
		TextSize = 22,
		TextColor3 = color,
		TextTransparency = 0.1,
		Text = text,
	})
	for key, value in props do
		(stamp :: any)[key] = value
	end
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, stamp)
	cornerPx(stamp, 4)
	local edge = Components.stroke(stamp, color, 2.5, "Ink")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Transparency = 0.15
	return stamp
end

-- Trombone (2 boucles arrondies) posé sur le bord haut d'une fiche.
function MenuKit.Paperclip(parent: Instance, position: UDim2, zIndex: number?): Frame
	local clip = make("Frame", {
		Name = "Paperclip",
		BackgroundTransparency = 1,
		Position = position,
		Size = UDim2.fromOffset(18, 46),
		ZIndex = zIndex or 6,
	}, parent) :: Frame
	for index, inset in { 0, 4 } do
		local loop = make("Frame", {
			Name = `Loop{index}`,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(inset, inset),
			Size = UDim2.new(1, -2 * inset, 1, -2 * inset - (index - 1) * 8),
			ZIndex = zIndex or 6,
		}, clip) :: Frame
		cornerPx(loop, 9)
		Components.stroke(loop, Color3.fromHex("7D8790"), 2, "Wire")
	end
	return clip
end

-- Enveloppe dessinée (papier, rabat, cachet de cire rouge), sans rotation (sûre dans une liste qui défile).
function MenuKit.Envelope(parent: Instance, props: { [string]: any }): Frame
	local envelope = make("Frame", {
		Name = "Envelope",
		Size = UDim2.fromOffset(84, 58),
		BackgroundColor3 = Color3.fromHex("F1DFB4"),
		BorderSizePixel = 0,
	}, nil) :: Frame
	for key, value in props do
		(envelope :: any)[key] = value
	end
	envelope.Parent = parent
	cornerPx(envelope, 4)
	Components.stroke(envelope, K.Leather, 2, "Edge")
	local flap = make("Frame", {
		Name = "Flap",
		Size = UDim2.new(1, 0, 0.42, 0),
		BackgroundColor3 = Color3.fromHex("E4CC94"),
		BorderSizePixel = 0,
		ZIndex = envelope.ZIndex,
	}, envelope) :: Frame
	cornerPx(flap, 4)
	local seal = make("Frame", {
		Name = "Seal",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = K.RedInk,
		BorderSizePixel = 0,
		ZIndex = envelope.ZIndex,
	}, envelope) :: Frame
	cornerPx(seal, 9)
	textLabel(seal, {
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextSize = 13,
		TextColor3 = K.PaperLight,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "S",
		ZIndex = envelope.ZIndex,
	})
	return envelope
end

-- Case à cocher au crayon : faite = coche verte, en cours = case or épaisse, à faire = case d'encre.
function MenuKit.Checkbox(parent: Instance, state: string, props: { [string]: any }): Frame
	local box = make("Frame", {
		Name = "Checkbox",
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
	}, nil) :: Frame
	for key, value in props do
		(box :: any)[key] = value
	end
	box.Parent = parent
	cornerPx(box, 3)
	Components.stroke(
		box,
		if state == "Done" then K.ForestInk elseif state == "Current" then K.GoldInk else K.InkSoft,
		if state == "Current" then 2.5 else 2,
		"Edge"
	)
	if state == "Done" then
		textLabel(box, {
			Name = "Check",
			Position = UDim2.fromOffset(2, -6),
			Size = UDim2.fromOffset(28, 30),
			FontFace = F.BodyBold,
			TextSize = 26,
			TextColor3 = K.ForestInk,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "✔",
			ZIndex = box.ZIndex,
		})
	end
	return box
end

-- ===== Mouvement des menus (skill motion-design, encadré « Adaptations Mountain Empire » ; MENUS_V2 §9) =====
-- Un seul endroit pour tous les écrans : une courbe signature (Quint Out à l'entrée), une sortie In plus courte, trois
-- durées, cascade totale < 0,5 s. « Réduire les mouvements » : aucun déplacement (tout apparaît en place).
MenuKit.Motion = table.freeze({
	Quick = 0.12, -- retour (survol, pression, changement de sélection)
	Panel = 0.25, -- panneau, carte, entrée d'un élément
	Reveal = 0.45, -- grande révélation (récompense)
	In = Enum.EasingStyle.Quint, -- courbe signature, direction Out
	Out = Enum.EasingStyle.Quad, -- sortie, direction In, 40 % plus courte
	OutScale = 0.6,
	Stagger = 0.035, -- écart entre deux éléments d'une cascade
	CascadeMax = 0.45, -- durée totale d'une cascade (dernier élément arrivé)
	Rise = 14, -- distance d'entrée (px de référence)
})

-- Position de repos de chaque élément animé (clé faible : rien ne retient un objet détruit).
local cascadeBase: { [GuiObject]: UDim2 } = setmetatable({}, { __mode = "k" }) :: any

-- Entrée en cascade : chaque élément monte de `rise` px à sa place (Motion.Panel, courbe signature), écart réduit pour
-- que le tout tienne dans Motion.CascadeMax. Rien avec « Réduire les mouvements ». Pour des éléments à position FIXE
-- (pas ceux qu'une mise en page déplace) ; `nil` dans la liste est ignoré.
function MenuKit.Cascade(items: { GuiObject? }, rise: number?)
	if Components.reducedMotion() then
		return
	end
	local M = MenuKit.Motion
	local count = #items
	local gap = if count > 1 then math.min(M.Stagger, (M.CascadeMax - M.Panel) / (count - 1)) else 0
	for index = 1, count do
		local item = items[index]
		if item == nil then
			continue
		end
		local base = cascadeBase[item] or item.Position
		cascadeBase[item] = base
		item.Position = base + UDim2.fromOffset(0, rise or M.Rise)
		TweenService:Create(
			item,
			TweenInfo.new(M.Panel, M.In, Enum.EasingDirection.Out, 0, false, (index - 1) * gap),
			{ Position = base }
		):Play()
	end
end

return table.freeze(MenuKit)
