--!strict
-- RefonteKit : briques d'interface de la refonte (icône encadrée de bois, aide de touche, bouton de manette, fenêtre modale avec enseigne). Propriétaire : ui-ux.
-- Charte « Nuit de chalet » v0.3 (docs/ui/REFONTE_UI.md §2) : panneaux Nuit, cadre bois, enseigne rouge, sélection
-- manette = contour Lanterne 3 px + agrandissement 5 %. Affichage seulement : aucune donnée de jeu, aucun réseau.
-- Manette PS5 d'abord : navigation par GuiService.SelectedObject dans un SelectionGroup fermé (Stop sur les 4 côtés).
-- Dans une fenêtre ouverte, Rond (ButtonB) / Retour arrière ferme, L1 / R1 changent d'onglet, L2 / R2 et Triangle
-- appellent les rappels de l'écran. Lecture de UserInputService.InputBegan seulement PENDANT qu'une fenêtre est
-- ouverte (comme HeritagePrompt) ; le Lead pourra lier ces gestes à des actions (Config/InputActions) plus tard.
-- Flou des menus (demande du créateur, 2026-12-11, docs/ui/MENU_BLUR.md) : une fenêtre ouverte dont le voile cache le
-- jeu tient le léger flou partagé (UI/MenuBlur) ; panneau collé à droite ou voile effacé (carrousel en bandeau) : net.

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuBlur = require(script.Parent:WaitForChild("MenuBlur"))
local MenuBlurRules = require(script.Parent:WaitForChild("MenuBlurRules"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local make = Components.make

local RefonteKit = {}

export type Device = "Gamepad" | "KeyboardMouse" | "Touch"

-- Appareil actif : InputController.GetDevice() si fourni, sinon dernier type d'entrée.
function RefonteKit.Device(input: any?): Device
	local value = Components.call(input, "GetDevice")
	if value == "Gamepad" or value == "KeyboardMouse" or value == "Touch" then
		return value
	end
	local last = UserInputService:GetLastInputType()
	if string.sub(last.Name, 1, 7) == "Gamepad" then
		return "Gamepad"
	elseif last == Enum.UserInputType.Touch then
		return "Touch"
	end
	return "KeyboardMouse"
end

-- Cadre bois + coin arrondi.
function RefonteKit.Wood(frame: GuiObject, thickness: number?)
	Components.corner(frame, 0.18)
	Components.stroke(frame, C.Wood, thickness or 3, "Wood")
end

-- ===== Aide de touche : glyphe de manette ou lettre du clavier, rien en tactile =====

export type KeyBadge = { frame: Frame, set: (device: Device) -> () }

function RefonteKit.KeyBadge(
	parent: Instance,
	padKey: Enum.KeyCode?,
	letter: string?,
	props: { [string]: any }
): KeyBadge
	local frame = make("Frame", {
		Name = "KeyBadge",
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
	}, parent) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	Components.corner(frame, 0.5)
	local image = make("ImageLabel", {
		Name = "Pad",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, frame) :: ImageLabel
	local text = Components.label(frame, {
		Name = "Letter",
		Size = UDim2.fromScale(1, 1),
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 20)
	local function set(device: Device)
		if device == "Gamepad" and padKey then
			local img = Components.gamepadImage(padKey)
			image.Image = img or ""
			image.Visible = img ~= nil
			text.Visible = img == nil
			text.Text = if img == nil then "•" else ""
			frame.Visible = true
		elseif device == "KeyboardMouse" and letter then
			image.Visible = false
			text.Visible = true
			text.Text = letter
			frame.Visible = true
		else
			frame.Visible = false
		end
	end
	return { frame = frame, set = set }
end

-- ===== Bouton sélectionnable à la manette =====

local function selectionImage(): Frame
	local frame = make("Frame", {
		Name = "Selection",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 8, 1, 8),
		Position = UDim2.fromOffset(-4, -4),
	}) :: Frame
	Components.corner(frame, 0.2)
	Components.stroke(frame, C.Lantern, 3, "Lantern")
	return frame
end

-- Bouton texte de la charte (fond `color`, texte Neige). Sélectionnable ; agrandi de 5 % quand il est choisi.
function RefonteKit.Button(parent: Instance, text: string, color: Color3, props: { [string]: any }): TextButton
	local button = make("TextButton", {
		Name = "Button",
		AutoButtonColor = true,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		FontFace = Theme.Fonts.Bold,
		Text = text,
		TextColor3 = C.Snow,
		TextScaled = true,
		Selectable = true,
		SelectionImageObject = selectionImage(),
	}, parent) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	Components.corner(button, 0.25)
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 26 }, button)
	make("UIPadding", { PaddingLeft = UDim.new(0.05, 0), PaddingRight = UDim.new(0.05, 0) }, button)
	button:SetAttribute(Components.BlocksPointer, true)
	RefonteKit.GrowOnSelect(button)
	return button
end

-- Agrandissement de 5 % quand l'objet est sélectionné à la manette (aucune animation si mouvements réduits).
function RefonteKit.GrowOnSelect(button: GuiObject)
	local scale = make("UIScale", { Name = "SelectScale", Scale = 1 }, button) :: UIScale
	button.SelectionGained:Connect(function()
		Components.tween(scale, 0.08, { Scale = 1.05 })
		Feedback.Play("UiMove")
	end)
	button.SelectionLost:Connect(function()
		Components.tween(scale, 0.08, { Scale = 1 })
	end)
end

-- Rend un cadre quelconque sélectionnable (carte, nœud) avec le contour Lanterne.
function RefonteKit.MakeSelectable(object: GuiObject)
	object.Selectable = true
	object.SelectionImageObject = selectionImage()
	RefonteKit.GrowOnSelect(object)
end

-- ===== Icône encadrée de bois (HUD) =====

export type IconTile = {
	button: ImageButton,
	icon: Frame,
	dot: TextLabel,
	key: KeyBadge,
	name: TextLabel,
}

function RefonteKit.IconTile(
	parent: Instance,
	iconKey: string,
	padKey: Enum.KeyCode?,
	letter: string?,
	props: { [string]: any }
): IconTile
	local button = make("ImageButton", {
		Name = iconKey,
		AutoButtonColor = true,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		Image = "",
		Selectable = false, -- aucun élément du HUD n'est sélectionnable (REFONTE §3) : touches directes
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
	}, parent) :: ImageButton
	for key, value in props do
		(button :: any)[key] = value
	end
	RefonteKit.Wood(button)
	button:SetAttribute(Components.BlocksPointer, true)
	local icon = Icons.Make(button, iconKey, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.66, 0.66),
	})
	local dot = Components.label(button, {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.92, 0.08),
		Size = UDim2.fromScale(0.36, 0.36),
		BackgroundColor3 = C.SignRed,
		BackgroundTransparency = 0,
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 3,
	}, 18)
	Components.corner(dot, 0.5)
	local key = RefonteKit.KeyBadge(button, padKey, letter, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.9, 0.9),
		Size = UDim2.fromScale(0.4, 0.4),
		ZIndex = 3,
	})
	local name = Components.label(button, {
		Name = "Name",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 12, 0.5, 0),
		Size = UDim2.new(2.2, 0, 0.5, 0),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.1,
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
	}, 22)
	Components.corner(name, 0.3)
	return { button = button, icon = icon, dot = dot, key = key, name = name }
end

-- Pastille rouge : nombre (ou « ! » si `count` vaut -1), cachée à 0.
function RefonteKit.SetDot(tile: IconTile, count: number)
	tile.dot.Visible = count ~= 0
	tile.dot.Text = if count < 0 then "!" else tostring(count)
end

-- ===== Fenêtre modale avec enseigne (cadeau du jour, Ma station, sous-améliorations) =====

export type WindowCallbacks = {
	onClose: (() -> ())?,
	onTab: ((direction: number) -> ())?, -- L1 / R1
	onShift: ((direction: number) -> ())?, -- L2 / R2
	onAlt: (() -> ())?, -- Triangle
	onOverview: (() -> ())?, -- R3
}

export type Window = {
	frame: Frame,
	body: Frame,
	title: TextLabel,
	isOpen: () -> boolean,
	open: (selected: GuiObject?) -> (),
	close: () -> (),
	select: (object: GuiObject?) -> (),
}

local openWindows = 0
local windowSerial = 0 -- clé de flou unique par fenêtre (deux fenêtres peuvent porter le même nom)

-- Nombre de fenêtres de la refonte ouvertes (le HUD et le guidage se cachent derrière).
function RefonteKit.OpenCount(): number
	return openWindows
end

-- `root` : racine 1280 x 720 d'un écran Components.scaledScreen. `size` en pixels de référence ; `anchorRight` :
-- panneau collé à droite (sous-améliorations : le bâtiment reste visible à gauche), sinon centré avec voile.
function RefonteKit.Window(
	root: Frame,
	name: string,
	size: Vector2,
	callbacks: WindowCallbacks,
	anchorRight: boolean?
): Window
	local veil = make("Frame", {
		Name = name .. "Veil",
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = if anchorRight then 1 else 0.45,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
		ZIndex = 20,
	}, root) :: Frame
	if not anchorRight then
		-- Le voile commence sous la barre de Roblox : son prolongement couvre aussi le haut de l'écran (bande claire vue
		-- en Play le 19/12 derrière Objectifs).
		local top = make("Frame", {
			Name = "VeilTop",
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = veil.BackgroundTransparency,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 200),
			ZIndex = 20,
		}, veil) :: Frame
		veil:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
			top.BackgroundTransparency = veil.BackgroundTransparency
		end)
	end
	local frame = make("Frame", {
		Name = name,
		AnchorPoint = if anchorRight then Vector2.new(1, 0.5) else Vector2.new(0.5, 0.5),
		Position = if anchorRight then UDim2.new(1, -40, 0.5, 0) else UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		SelectionGroup = true,
		ZIndex = 21,
	}, veil) :: Frame
	pcall(function()
		(frame :: any).SelectionBehaviorUp = Enum.SelectionBehavior.Stop;
		(frame :: any).SelectionBehaviorDown = Enum.SelectionBehavior.Stop;
		(frame :: any).SelectionBehaviorLeft = Enum.SelectionBehavior.Stop;
		(frame :: any).SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	end)
	RefonteKit.Wood(frame, 4)
	frame:SetAttribute(Components.BlocksPointer, true)
	-- Enseigne rouge en bois peinte, à cheval sur le bord haut.
	local sign = make("Frame", {
		Name = "Sign",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(math.min(size.X - 80, 420), 52),
		BackgroundColor3 = C.SignRed,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, frame) :: Frame
	RefonteKit.Wood(sign, 3)
	local title = Components.label(sign, {
		Name = "Title",
		Size = UDim2.fromScale(1, 1),
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 24,
	}, 32)
	local body = make("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(20, 40),
		Size = UDim2.new(1, -40, 1, -56),
		ZIndex = 22,
	}, frame) :: Frame
	-- Croix de fermeture (Play PC du 15/12 : guichet et arche impossibles à fermer à la souris). Pas sélectionnable à la
	-- manette : Rond ferme déjà, la sélection reste dans le contenu.
	local closeButton = make("TextButton", {
		Name = "CloseX",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = C.SignRed,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		FontFace = Theme.Fonts.Bold,
		Text = "X",
		TextColor3 = C.Snow,
		TextSize = 28,
		Selectable = false,
		ZIndex = 26,
	}, frame) :: TextButton
	Components.corner(closeButton, 0.5)
	closeButton:SetAttribute(Components.BlocksPointer, true)
	local isOpen = false
	local inputConnection: RBXScriptConnection? = nil
	local previousSelection: GuiObject? = nil
	windowSerial += 1
	local blurKey = `Window{windowSerial}:{name}`
	local function blurWanted(): boolean
		return isOpen and MenuBlurRules.VeilBlurs(veil.Visible, veil.BackgroundTransparency)
	end
	local function blurGuard(): boolean
		return blurWanted() and MenuBlur.Shown(veil)
	end
	local function syncBlur()
		MenuBlur.Set(blurKey, blurWanted(), blurGuard)
	end
	-- Voile qui s'efface ou revient pendant que la fenêtre est ouverte (carrousel : bandeau du bas).
	veil:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function()
		if isOpen then
			syncBlur()
		end
	end)
	veil.Destroying:Connect(function()
		MenuBlur.Release(blurKey)
	end)

	local window: Window
	local function select(object: GuiObject?)
		if object and object.Visible and RefonteKit.Device() == "Gamepad" then
			GuiService.SelectedObject = object
		end
	end
	local function close()
		if not isOpen then
			return
		end
		isOpen = false
		openWindows = math.max(0, openWindows - 1)
		veil.Visible = false
		MenuBlur.Release(blurKey)
		if inputConnection then
			inputConnection:Disconnect()
			inputConnection = nil
		end
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(frame) then
			GuiService.SelectedObject = previousSelection
		end
		Feedback.Play("UiClose")
		if callbacks.onClose then
			callbacks.onClose()
		end
	end
	closeButton.Activated:Connect(close)
	local function onInput(input: InputObject, processed: boolean)
		if not isOpen then
			return
		end
		local key = input.KeyCode
		if key == Enum.KeyCode.ButtonB or (key == Enum.KeyCode.Backspace and not processed) then
			close()
		elseif key == Enum.KeyCode.ButtonL1 and callbacks.onTab then
			callbacks.onTab(-1)
		elseif key == Enum.KeyCode.ButtonR1 and callbacks.onTab then
			callbacks.onTab(1)
		elseif key == Enum.KeyCode.ButtonL2 and callbacks.onShift then
			callbacks.onShift(-1)
		elseif key == Enum.KeyCode.ButtonR2 and callbacks.onShift then
			callbacks.onShift(1)
		elseif key == Enum.KeyCode.ButtonY and callbacks.onAlt then
			callbacks.onAlt()
		elseif key == Enum.KeyCode.ButtonR3 and callbacks.onOverview then
			callbacks.onOverview()
		end
	end
	local function open(selected: GuiObject?)
		if isOpen then
			select(selected)
			return
		end
		isOpen = true
		openWindows += 1
		veil.Visible = true
		syncBlur()
		previousSelection = GuiService.SelectedObject
		inputConnection = UserInputService.InputBegan:Connect(onInput)
		Feedback.Play("UiOpen")
		if not Components.reducedMotion() then
			local scale = frame:FindFirstChild("OpenScale") :: UIScale?
			if scale == nil then
				scale = make("UIScale", { Name = "OpenScale", Scale = 1 }, frame) :: UIScale
			end
			(scale :: UIScale).Scale = 0.94
			Components.tween(scale :: UIScale, 0.15, { Scale = 1 })
		end
		select(selected)
	end
	window = {
		frame = frame,
		body = body,
		title = title,
		isOpen = function(): boolean
			return isOpen
		end,
		open = open,
		close = close,
		select = select,
	}
	return window
end

return table.freeze(RefonteKit)
