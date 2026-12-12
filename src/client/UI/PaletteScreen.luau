--!strict
-- PaletteScreen : nuancier de la construction plus fine (phase 3) : 3 emplacements de couleur (principale, secondaire, accent) parmi les 8 couleurs de la palette alpine, aperçu en direct sur l'objet, envoi par BuildController.RequestPaint. Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI.md §4 ; GDD v1.3 §10.4 (gratuit, +10 Beauté au lieu une fois) ; Config/Customization.
--
-- Règles :
-- - Intention seulement : Appliquer envoie BuildController.RequestPaint(id, c1, c2, c3) ; le serveur valide (palette,
--   genre recolorable, propriétaire) et pose l'attribut Colors. L'aperçu en direct recolore le modèle SUR CE CLIENT
--   seulement (BuildingModels.ApplyColors, même règle que le serveur) et il est annulé à la fermeture sans envoi.
-- - Retour DEC-020 « Recolor » (visuel + son + vibration désactivable) quand l'attribut Colors du modèle change
--   après l'envoi (preuve que le serveur a accepté) ; le message texte reste celui de BuildController (Strings.Painted).
-- - Manette : croix directionnelle pour choisir (sélection GuiService, groupe fermé), Croix pour prendre la couleur
--   de la ligne, Carré pour appliquer, Rond pour fermer. Clavier-souris : clic ; Entrée applique, Retour arrière
--   ferme. Tactile : toucher. Une couleur = 1 pression ; appliquer = 1 pression.
--
-- API (branchement par le Lead Luau ; voir docs/ui/PHASE3_UI.md §6) :
--   PaletteScreen.Init(deps: Deps)
--   PaletteScreen.Open(target: { id: number, kind: string }): (boolean, string?)  -- false + texte si non recolorable
--   PaletteScreen.Close()
--   PaletteScreen.IsOpen(): boolean
--   PaletteScreen.Opened, PaletteScreen.Closed : Signal<()>   -- geler / dégeler la construction (SetPaused)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local Buildings = require(Shared:WaitForChild("Config"):WaitForChild("Buildings"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Customization = require(Shared:WaitForChild("Config"):WaitForChild("Customization"))
local Features = require(Shared:WaitForChild("Config"):WaitForChild("Features"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local Signal = require(Utilities:WaitForChild("Signal"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local COLORS_ATTR = ClientContract.BuildingAttributes.Colors -- même nom pour le téléski (LiftAttributes.Colors)
local SLOTS = Customization.ColorSlots
local WATCH_SECONDS = 4 -- attente de l'attribut Colors après l'envoi
local DISPLAY_ORDER = 20

export type Deps = {
	build: any, -- BuildController : RequestPaint(id, c1, c2, c3), DisplayName(kind), Message
	input: any?, -- InputController : GetDevice()
	getUiScalePreference: (() -> number)?, -- réglage « Taille de l'interface » (MenuController / SettingsScreen)
	uiScaleChanged: any?, -- MenuController.UiScaleChanged : suivre la taille d'interface en cours de partie
}

type Swatch = { button: TextButton, stroke: UIStroke, check: Frame }

local PaletteScreen = {}

PaletteScreen.Opened = Signal.new() :: Signal.Signal<()>
PaletteScreen.Closed = Signal.new() :: Signal.Signal<()>

local player = Players.LocalPlayer
local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local panel: Frame? = nil
local title: TextLabel? = nil
local slotLabels: { TextLabel } = {}
local swatches: { { Swatch } } = {} -- [slot][index + 1] (index 0 = d'origine)
local statusLabel: TextLabel? = nil
local hintLabel: TextLabel? = nil
local isOpen = false
local target: { id: number, kind: string, model: Instance? }? = nil
local chosen: { number } = { 0, 0, 0 }
local saved: { number } = { 0, 0, 0 }

local function call(object: any, name: string, ...: any): any
	if typeof(object) ~= "table" or typeof(object[name]) ~= "function" then
		return nil
	end
	local ok, result = pcall(object[name], ...)
	return if ok then result else nil
end

local function device(): string
	local value = call(deps and deps.input, "GetDevice")
	return if typeof(value) == "string" then value else "KeyboardMouse"
end

local function recolorKind(kind: string): string
	return if kind == "Lift" then "TBar" else kind
end

local function colorName(index: number): string
	if index == 0 then
		return Strings.Palette.Original
	end
	local entry = Customization.Palette[index]
	return if entry then (Strings.Palette.Colors :: any)[entry.id] or entry.id else "?"
end

local function preview()
	local current = target
	if current and current.model and current.model.Parent then
		pcall(BuildingModels.ApplyColors, current.model, chosen)
	end
end

local function refresh()
	for slot = 1, SLOTS do
		local label = slotLabels[slot]
		if label then
			label.Text = Strings.PaletteSlot(slot, colorName(chosen[slot]))
		end
		for index, swatch in swatches[slot] or {} do
			local isChosen = index - 1 == chosen[slot]
			swatch.check.Visible = isChosen
			swatch.stroke.Color = if isChosen then C.Snow else C.NightDeep
			swatch.stroke.Thickness = if isChosen then 3 else 2
		end
	end
	local hint = hintLabel
	if hint then
		local current = device()
		hint.Text = if current == "Gamepad"
			then Strings.Palette.HintsGamepad
			elseif current == "KeyboardMouse" then Strings.Palette.HintsKeyboard
			else ""
	end
end

local function showStatus(text: string, isError: boolean)
	local label = statusLabel
	if label then
		label.Text = text
		label.TextColor3 = if isError then C.SignalText else C.Frost
	end
end

-- Retour « Recolor » quand le serveur a posé les nouvelles couleurs sur le modèle.
local function watchServer(model: Instance, wanted: { number })
	local done = false
	local connection
	connection = model:GetAttributeChangedSignal(COLORS_ATTR):Connect(function()
		if done then
			return
		end
		local applied = CustomizeRules.ParseColors(model:GetAttribute(COLORS_ATTR))
		if CustomizeRules.Equal(applied, wanted) then
			done = true
			connection:Disconnect()
			local position = if model:IsA("Model") then model:GetPivot().Position else nil
			Feedback.Play("Recolor", { worldPosition = position, text = Strings.Feedback.Recolor })
		end
	end)
	task.delay(WATCH_SECONDS, function()
		if not done then
			done = true
			connection:Disconnect()
			-- Refus ou délai : le modèle reprend les couleurs enregistrées par le serveur.
			pcall(BuildingModels.ApplyColors, model, CustomizeRules.ParseColors(model:GetAttribute(COLORS_ATTR)))
		end
	end)
end

local function close(restore: boolean)
	if not isOpen then
		return
	end
	isOpen = false
	local current = target
	if restore and current and current.model and current.model.Parent then
		pcall(
			BuildingModels.ApplyColors,
			current.model,
			CustomizeRules.ParseColors(current.model:GetAttribute(COLORS_ATTR))
		)
	end
	target = nil
	local selected = GuiService.SelectedObject
	local box = panel
	if selected and box and selected:IsDescendantOf(box) then
		GuiService.SelectedObject = nil
	end
	local gui = screen
	if gui then
		gui.gui.Enabled = false
	end
	Feedback.Play("UiBack")
	PaletteScreen.Closed:Fire()
end

local function apply()
	local current = target
	if not isOpen or current == nil then
		return
	end
	if CustomizeRules.Equal(chosen, saved) then
		showStatus(Strings.Palette.Unchanged, false)
		close(true)
		return
	end
	local sent = call(deps and deps.build, "RequestPaint", current.id, chosen[1], chosen[2], chosen[3])
	if sent ~= true then
		showStatus(Strings.Errors.Busy, true)
		return
	end
	if current.model then
		watchServer(current.model, table.clone(chosen))
	end
	Feedback.Play("UiConfirm")
	close(false)
end

function PaletteScreen.Close()
	close(true)
end

function PaletteScreen.IsOpen(): boolean
	return isOpen
end

function PaletteScreen.Open(request: { id: number, kind: string }): (boolean, string?)
	local gui, box = screen, panel
	if gui == nil or box == nil then
		return false, nil
	end
	if isOpen then
		return true, nil
	end
	if typeof(request) ~= "table" or typeof(request.id) ~= "number" or typeof(request.kind) ~= "string" then
		return false, Strings.Palette.NoTarget
	end
	-- DEC-166 : choix des couleurs des bâtiments désactivé (Config/Features.BuildingColors) : le nuancier ne s'ouvre
	-- plus, quel que soit le chemin (touche R3 / C en construction, ancienne ligne « Couleurs »).
	if not Features.BuildingColors then
		return false, Strings.Palette.Off
	end
	if not CustomizeRules.CanRecolor(recolorKind(request.kind)) then
		return false, Strings.Palette.NotRecolorable
	end
	local model = StationView.FindPlaced(request.id, request.kind == "Lift")
	saved = CustomizeRules.ParseColors(if model then model:GetAttribute(COLORS_ATTR) else nil)
	chosen = table.clone(saved)
	target = { id = request.id, kind = request.kind, model = model }
	local name = call(deps and deps.build, "DisplayName", request.kind)
	local spec = Buildings.Specs[request.kind]
	local titleLabel = title
	if titleLabel then
		titleLabel.Text = `{Strings.Palette.Title} · {if typeof(name) == "string"
			then name
			elseif spec then spec.displayName
			else request.kind}`
	end
	showStatus(Strings.Palette.BeautyHint, false)
	isOpen = true
	gui.refresh()
	gui.gui.Enabled = true
	refresh()
	if device() == "Gamepad" then
		local first = swatches[1] and swatches[1][chosen[1] + 1]
		GuiService.SelectedObject = if first then first.button else nil
	end
	Feedback.Play("UiConfirm")
	PaletteScreen.Opened:Fire()
	return true, nil
end

-- ===== Construction =====

local function swatchButton(parent: Instance, slot: number, index: number): Swatch
	local color = if index == 0 then C.NightDeep else CustomizeRules.ColorOf(index) or C.Frost
	local button = Components.make("TextButton", {
		Name = `Swatch{index}`,
		LayoutOrder = index,
		Text = "",
		AutoButtonColor = true,
		Selectable = true,
		BackgroundColor3 = color,
		Size = UDim2.fromOffset(52, 52),
	}, parent) :: TextButton
	Components.corner(button, 0.5)
	local stroke = Components.stroke(button, C.NightDeep, 2)
	-- Sélection manette : contour Lanterne + agrandissement (jamais la couleur seule).
	local selection = Components.make("Frame", {
		Name = "SelectionImage",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 12, 1, 12),
	}) :: Frame
	Components.corner(selection, 0.5)
	Components.stroke(selection, C.Lantern, 4)
	button.SelectionImageObject = selection
	if index == 0 then
		-- « D'origine » : disque barré (aucune couleur de palette).
		local bar = Components.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.12),
			Rotation = -45,
			BackgroundColor3 = C.Frost,
			BorderSizePixel = 0,
		}, button)
		Components.corner(bar, 0.5)
	end
	-- Coche du choix : petit disque Neige cerclé de Nuit au centre (forme, pas seulement couleur).
	local check = Components.make("Frame", {
		Name = "Check",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.34, 0.34),
		BackgroundColor3 = C.Snow,
		BorderSizePixel = 0,
		Visible = false,
	}, button) :: Frame
	Components.corner(check, 0.5)
	Components.stroke(check, C.NightDeep, 2)
	button.Activated:Connect(function()
		chosen[slot] = index
		preview()
		refresh()
		Feedback.Play("UiConfirm")
	end)
	return { button = button, stroke = stroke, check = check }
end

local function footerButton(parent: Instance, name: string, text: string, order: number, onClick: () -> ()): TextButton
	local button = Components.make("TextButton", {
		Name = name,
		LayoutOrder = order,
		Text = text,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextSize = 24,
		AutoButtonColor = true,
		Selectable = true,
		BackgroundColor3 = C.NightDeep,
		Size = UDim2.fromOffset(200, 52),
	}, parent) :: TextButton
	Components.corner(button, 0.25)
	local selection = Components.make("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 8, 1, 8),
		Position = UDim2.fromOffset(-4, -4),
	}) :: Frame
	Components.corner(selection, 0.25)
	Components.stroke(selection, C.Lantern, 3)
	button.SelectionImageObject = selection
	button.Activated:Connect(onClick)
	return button
end

local function build(playerGui: Instance, preference: () -> number)
	local changed = if deps then (deps :: any).uiScaleChanged else nil
	local scaled = Components.scaledScreen(playerGui, "MET_Palette", DISPLAY_ORDER, preference, changed)
	screen = scaled
	-- Voile : la vue de construction reste visible derrière (aperçu en direct).
	local box = Components.make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -40, 0.5, 0),
		Size = UDim2.fromOffset(620, 490),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		SelectionGroup = true,
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
	}, scaled.root) :: Frame
	Components.corner(box, 0.05)
	box:SetAttribute(Components.BlocksPointer, true)
	panel = box
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 14),
	}, box)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, box)
	title = Components.make("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 40),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextSize = Theme.TextSizes.Title,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = Strings.Palette.Title,
	}, box)
	for slot = 1, SLOTS do
		slotLabels[slot] = Components.make("TextLabel", {
			Name = `Slot{slot}`,
			LayoutOrder = slot * 2,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 26),
			FontFace = Theme.Fonts.Medium,
			TextColor3 = C.Frost,
			TextSize = Theme.TextSizes.Body,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
		}, box)
		local row = Components.make("Frame", {
			Name = `Row{slot}`,
			LayoutOrder = slot * 2 + 1,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 58),
		}, box)
		Components.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 10),
		}, row)
		swatches[slot] = {}
		for index = 0, #Customization.Palette do
			swatches[slot][index + 1] = swatchButton(row, slot, index)
		end
	end
	statusLabel = Components.make("TextLabel", {
		Name = "Status",
		LayoutOrder = 20,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 24),
		FontFace = Theme.Fonts.Medium,
		TextColor3 = C.Frost,
		TextSize = Theme.TextSizes.Small,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Text = "",
	}, box)
	local footer = Components.make("Frame", {
		Name = "Footer",
		LayoutOrder = 21,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 56),
	}, box)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 12),
	}, footer)
	footerButton(footer, "Apply", `{Strings.Palette.Apply} · {Strings.Palette.Free}`, 1, apply)
	footerButton(footer, "Close", Strings.Palette.Close, 2, PaletteScreen.Close)
	hintLabel = Components.make("TextLabel", {
		Name = "Hints",
		LayoutOrder = 22,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		FontFace = Theme.Fonts.Medium,
		TextColor3 = C.Frost,
		TextSize = Theme.TextSizes.Floor,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, box)
end

local function onInputBegan(input: InputObject)
	if not isOpen then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonB or key == Enum.KeyCode.Backspace then
		PaletteScreen.Close()
	elseif key == Enum.KeyCode.ButtonX or key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
		apply()
	end
end

function PaletteScreen.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local preference = dependencies.getUiScalePreference or function(): number
		return 1
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui, preference)
	UserInputService.InputBegan:Connect(onInputBegan)
	local input = dependencies.input
	if typeof(input) == "table" and typeof(input.DeviceChanged) == "table" then
		input.DeviceChanged:Connect(function()
			if isOpen then
				refresh()
			end
		end)
	end
end

return PaletteScreen
