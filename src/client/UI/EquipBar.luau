--!strict
-- EquipBar : barre d'objets équipables en bas au centre (mains libres, skis d'Émile ; d'autres objets plus tard) : une place par objet possédé, objet choisi cerclé d'or, chiffre de la touche au clavier, aide « [R2] Déchausser / Chausser » à la manette, toucher ou clic sur une place. Propriétaire : ui-ux (créé par le Lead Luau le 2026-12-09, exception du Studio Director : À RELIRE par ui-ux).
-- Demande du créateur (test sur PC, 2026-12-09) : « les skis dans notre petit inventaire du bas ; on peut équiper la
-- main ou le ski ». Données : Config/Equipment ; règles pures : Utilities/EquipRules ; branchement, touches et effets :
-- Controllers/EquipController (qui appelle seul cette API). Textes : UI/Strings.Equip.
-- Règles :
-- - Affichage seulement : aucune décision ici ; une pression sur une place appelle le rappel `pick(index)`.
-- - Manette : aucun élément sélectionnable (touche directe R2, glyphe dans l'aide) ; clavier : chiffre au coin de
--   chaque place et dans l'aide ; tactile et souris : les places sont des boutons (64 px de référence, ≥ 44 px réels).
-- - Jamais la couleur seule : objet choisi = anneau d'or épais + légende écrite sous la barre (nom de l'objet).
-- - Place : au-dessus de l'invite du bas de UI/RefonteHud quand elle est affichée (RefonteHud.PromptGui), sinon dans
--   la marge du bas (zone sûre télé 64 / 36). Cachée avec le HUD (RefonteHud.IsHidden). Relecture à 4 Hz seulement
--   quand la barre est visible ; animations par Tween (rien si « Réduire les mouvements » : Components.tween).
--
-- API :
--   EquipBar.Init(deps)                         -- { getUiScalePreference?, uiScaleChanged?, pick? }
--   EquipBar.SetSlots(slots, selected)          -- { SlotView } dans l'ordre des places ; selected = index choisi
--   EquipBar.SetHint(hint?)                     -- { verb, key?, padKey? } : aide de la touche « objet suivant »
--   EquipBar.SetDevice(device)                  -- "Gamepad" | "KeyboardMouse" | "Touch"
--   EquipBar.SetVisible(on)                     -- proposé par EquipController (règle EquipRules.BarVisible)
--   EquipBar.Pop(index)                         -- petit rebond de la place choisie (changement d'objet)
--   EquipBar.IsVisible(): boolean

local Players = game:GetService("Players")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local Strings = require(script.Parent:WaitForChild("Strings"))

export type Device = "Gamepad" | "KeyboardMouse" | "Touch"

export type SlotView = {
	id: string,
	name: string,
	glyph: string,
	icon: string?,
	key: string?, -- chiffre affiché au clavier ("1".."6")
}

export type Hint = {
	verb: string, -- « Déchausser », « Chausser »…
	key: string?, -- chiffre de la place visée (clavier)
	padKey: Enum.KeyCode?, -- touche de la manette (R2)
}

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	pick: ((index: number) -> ())?,
}

type SlotUi = {
	button: TextButton,
	stroke: UIStroke,
	icon: GuiObject,
	digit: TextLabel,
	scale: UIScale,
	key: string, -- id + icône dessinés (redessin seulement au changement)
}

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local DISPLAY_ORDER = 8 -- comme le sac : au-dessus du HUD (7), sous les fenêtres (12 et plus)
local MARGIN_Y = 36 -- zone sûre télé (Utilities/HudLayout.MarginY)
local SLOT = 60
local SLOT_TOUCH = 64
local GAP = 8
local CAPTION_H = 26
local PROMPT_GAP = 10
local TICK = 0.25
local MAX_SLOTS = 6

local player = Players.LocalPlayer

local EquipBar = {}

local deps: Deps = {}
local built = false
local screen: Components.ScaledScreen? = nil
local holder: Frame
local bar: Frame
local caption: TextLabel
local hintFrame: Frame
local hintPad: ImageLabel
local hintKey: TextLabel
local hintVerb: TextLabel
local slotUis: { SlotUi } = {}
local slots: { SlotView } = {}
local selected = 1
local hint: Hint? = nil
local device: Device = "KeyboardMouse"
local wanted = false -- proposé par le contrôleur
local shown = false
local ticking = false

local function slotSize(): number
	return if device == "Touch" then SLOT_TOUCH else SLOT
end

local function drawIcon(ui: SlotUi, view: SlotView)
	local drawKey = `{view.id}|{view.icon or ""}|{view.glyph}`
	if ui.key == drawKey then
		return
	end
	ui.key = drawKey
	ui.icon:Destroy()
	local props: { [string]: any } = {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72),
		ZIndex = 3,
	}
	if view.icon and Icons.Has(view.icon) then
		ui.icon = Icons.Make(ui.button, view.icon, props)
	else
		local label = Components.label(ui.button, props, 40)
		label.Text = view.glyph
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextColor3 = K.Stitch
		ui.icon = label
	end
end

local function makeSlot(index: number): SlotUi
	local button = make("TextButton", {
		Name = `Slot{index}`,
		AutoButtonColor = false,
		BackgroundColor3 = K.LeatherLight,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
		Visible = false,
		ZIndex = 2,
	}, bar) :: TextButton
	Components.corner(button, 0.2)
	button:SetAttribute(Components.BlocksPointer, true)
	local stroke = Components.stroke(button, K.Brass, 2, "Edge")
	local scale = make("UIScale", { Scale = 1 }, button) :: UIScale
	local icon = make("Frame", { Name = "Icon", BackgroundTransparency = 1 }, button) :: Frame
	local digit = Components.label(button, {
		Name = "Digit",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(-0.1, -0.12),
		Size = UDim2.fromScale(0.38, 0.38),
		BackgroundTransparency = 0,
		FontFace = F.Numbers,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 4,
	}, 18)
	CarnetKit.Cartouche(digit, K.BrassDark, K.LeatherDark)
	button.Activated:Connect(function()
		local pick = deps.pick
		if pick then
			pick(index)
		end
	end)
	return { button = button, stroke = stroke, icon = icon, digit = digit, scale = scale, key = "" }
end

-- Bas de la barre : marge du bas, ou au-dessus de l'invite du HUD quand elle est affichée.
local function place()
	local s = screen
	if s == nil then
		return
	end
	local prompt = RefonteHud.PromptGui()
	local factor = math.max(s.scale.Scale, 0.01)
	if prompt then
		local top = (prompt.AbsolutePosition.Y - s.root.AbsolutePosition.Y) / factor
		holder.Position = UDim2.new(0.5, 0, 0, top - PROMPT_GAP)
	else
		holder.Position = UDim2.new(0.5, 0, 1, -MARGIN_Y)
	end
end

local function layout()
	local size = slotSize()
	local count = math.min(#slots, MAX_SLOTS)
	local width = count * size + math.max(count - 1, 0) * GAP
	bar.Size = UDim2.fromOffset(width, size)
	for index, ui in slotUis do
		local view = slots[index]
		ui.button.Visible = view ~= nil
		if view then
			ui.button.Position = UDim2.fromOffset((index - 1) * (size + GAP), 0)
			ui.button.Size = UDim2.fromOffset(size, size)
		end
	end
	holder.Size = UDim2.fromOffset(math.max(width, 200), size + CAPTION_H + 4)
	bar.Position = UDim2.new(0.5, 0, 0, 0)
	caption.Position = UDim2.new(0.5, 0, 0, size + 4)
	hintFrame.Position = UDim2.new(0.5, width / 2 + 14, 0, (size - 40) / 2)
end

local function draw()
	if not built then
		return
	end
	for index, ui in slotUis do
		local view = slots[index]
		if view then
			drawIcon(ui, view)
			local isSelected = index == selected
			ui.button.BackgroundColor3 = if isSelected then K.Leather else K.LeatherLight
			ui.button.BackgroundTransparency = if isSelected then 0 else 0.2
			ui.stroke.Color = if isSelected then K.Gold else K.Brass
			ui.stroke.Thickness = if isSelected then 4 else 2
			ui.digit.Text = view.key or ""
			ui.digit.Visible = device == "KeyboardMouse" and view.key ~= nil
		end
	end
	local current = slots[selected]
	caption.Text = if current then current.name else ""
	local h = hint
	hintFrame.Visible = h ~= nil and device ~= "Touch"
	if h then
		hintVerb.Text = h.verb
		local image = if device == "Gamepad" and h.padKey then Components.gamepadImage(h.padKey) else nil
		hintPad.Image = image or ""
		hintPad.Visible = image ~= nil
		-- Sans icône de Roblox pour cette manette : nom du bouton lu dans Strings (relecture ui-ux m5, 2026-12-09).
		local padName = if h.padKey then (Strings.MenusV2.Pads :: any)[h.padKey.Name] or h.padKey.Name else nil
		local letter = if device == "Gamepad" then (if image == nil then padName else nil) else h.key
		hintKey.Text = letter or ""
		hintKey.Visible = letter ~= nil
		hintFrame.Visible = hintFrame.Visible and (image ~= nil or letter ~= nil)
	end
	layout()
	place()
end

local function refreshShown()
	local s = screen
	if s == nil then
		return
	end
	local on = wanted and #slots >= 2 and not RefonteHud.IsHidden()
	if on ~= shown then
		shown = on
		s.gui.Enabled = on
		if on then
			draw()
		end
	end
	if on and not ticking then
		ticking = true
		task.spawn(function()
			while shown do
				task.wait(TICK)
				if not shown then
					break
				end
				place()
				if RefonteHud.IsHidden() then
					refreshShown()
				end
			end
			ticking = false
		end)
	end
end

local function build()
	local playerGui = player:WaitForChild("PlayerGui")
	local s = Components.scaledScreen(playerGui, "MET_EquipBar", DISPLAY_ORDER, function(): number
		local pref = deps.getUiScalePreference
		return if pref then pref() else 1
	end, deps.uiScaleChanged)
	screen = s
	holder = make("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -MARGIN_Y),
		BackgroundTransparency = 1,
	}, s.root) :: Frame
	bar = make("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, holder) :: Frame
	for index = 1, MAX_SLOTS do
		slotUis[index] = makeSlot(index)
	end
	caption = Components.label(holder, {
		Name = "Caption",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(220, CAPTION_H),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 0,
	}, 20)
	CarnetKit.Cartouche(caption, K.Leather, K.Paper)
	Components.corner(caption, 0.4)
	hintFrame = make("Frame", {
		Name = "Hint",
		AnchorPoint = Vector2.new(0, 0),
		Size = UDim2.fromOffset(170, 40),
		BackgroundTransparency = 1,
		Visible = false,
	}, holder) :: Frame
	local badge = make("Frame", {
		Name = "Badge",
		Size = UDim2.fromOffset(40, 40),
		BackgroundColor3 = K.LeatherDark,
		BorderSizePixel = 0,
	}, hintFrame) :: Frame
	Components.corner(badge, 0.5)
	Components.stroke(badge, K.Brass, 2, "Edge")
	hintPad = make("ImageLabel", {
		Name = "Pad",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, badge) :: ImageLabel
	hintKey = Components.label(badge, {
		Name = "Letter",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Numbers,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 20)
	hintVerb = Components.label(hintFrame, {
		Name = "Verb",
		Position = UDim2.fromOffset(48, 4),
		Size = UDim2.fromOffset(122, 32),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0.2,
	}, 22)
	built = true
end

-- ===== API =====

function EquipBar.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	local ok, err = pcall(build)
	if not ok then
		warn(`[EquipBar] barre non construite : {err}`)
	end
end

function EquipBar.SetSlots(views: { SlotView }, selectedIndex: number)
	slots = views
	selected = selectedIndex
	draw()
	refreshShown()
end

function EquipBar.SetHint(value: Hint?)
	hint = value
	draw()
end

function EquipBar.SetDevice(value: Device)
	if device == value then
		return
	end
	device = value
	draw()
end

function EquipBar.SetVisible(on: boolean)
	wanted = on
	refreshShown()
end

function EquipBar.IsVisible(): boolean
	return shown
end

-- Cadre de la barre quand elle est à l'écran, sinon nil (lecture seule : obstacle des sous-titres et de l'invite
-- flottante, docs/ui/SOUS_TITRES_ET_INVITES.md).
function EquipBar.Gui(): GuiObject?
	if not shown or screen == nil then
		return nil
	end
	return holder
end

-- Petit rebond de la place `index` (choix d'un objet) ; rien si « Réduire les mouvements » (Components.tween).
function EquipBar.Pop(index: number)
	local ui = slotUis[index]
	if ui == nil or not shown then
		return
	end
	ui.scale.Scale = 1.18
	Components.tween(ui.scale, 0.2, { Scale = 1 })
end

-- Refus (changement d'objet impossible en pleine descente, EquipController.canSwitch) : le son « non » ne suffit pas
-- (jamais le son seul) : la place choisie se cercle de rouge 0,6 s avec une petite secousse de côté (aucune si
-- « Réduire les mouvements ») et la légende dit pourquoi, puis tout revient. À appeler par le contrôleur (Lead) au
-- même moment que le son, au plus une fois par 0,6 s (même garde que le son).
local refuseToken = 0
function EquipBar.Refuse()
	local ui = slotUis[selected]
	if ui == nil or not shown then
		return
	end
	refuseToken += 1
	local token = refuseToken
	ui.stroke.Color = CarnetTheme.Board.SegRed
	ui.stroke.Thickness = 4
	caption.Text = Strings.Equip.Busy
	if not Components.reducedMotion() then
		local base = ui.button.Position
		ui.button.Position = base + UDim2.fromOffset(5, 0)
		task.delay(0.06, function()
			ui.button.Position = base - UDim2.fromOffset(4, 0)
			task.delay(0.06, function()
				ui.button.Position = base
			end)
		end)
	end
	task.delay(0.6, function()
		if token == refuseToken then
			draw() -- couleurs et légende normales
		end
	end)
end

return EquipBar
