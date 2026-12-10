--!strict
-- GadgetBag : barre du sac d'objets à utiliser (4 places, 5 avec l'objet qui en ajoute une ; DEC-097 points 18 et 20), fenêtre « Ranger dans le sac » (échange avec la Collection) et bouton tactile « Lancer » (boule de neige). Propriétaire : ui-ux.
-- Spécification : docs/ui/SAC_ET_REVELATION.md §1 et §5. Règles pures : UI/GadgetBagRules (tests/unit/GadgetBag.spec).
-- ÉTEINT tant que le serveur n'est pas branché :
-- - la barre attend l'attribut joueur `BagOn` = true (absent : rien ne s'affiche, aucune touche ne fait rien) et le
--   contenu du sac donné par le Lead (GadgetBag.SetSlots) ;
-- - le bouton « Lancer » attend l'attribut `SnowballsOn` = true (Controllers/SnowballController, drapeau
--   Config/Features.Snowballs) et un appareil tactile.
-- Règles :
-- - Affichage et intentions seulement : le serveur décide du contenu, des recharges et des zones. Une pression envoie
--   l'intention par le rappel `use(slot)` (GadgetBag.SetHandlers) ; un refus local (place vide, recharge, blocage)
--   ne fait qu'un son doux et une ligne d'explication.
-- - Manette : aucun élément sélectionnable dans la barre (touches directes : L2 maintenu + croix, L2 + R2 ; mode Direct :
--   croix seule ; voir GadgetBagRules). Les touches sont liées par le Lead (Config/InputActions), qui appelle
--   GadgetBag.UseSlot(slot) et GadgetBag.SetModifierHeld(held).
-- - Fenêtre « Ranger dans le sac » : RefonteKit.Window (compte comme une fenêtre : HUD caché, déblocages en attente),
--   croix = place (toujours la même place pour une direction), Croix = ranger, Rond = annuler ; 1 à 5 au clavier ;
--   toucher. L'ancien objet retourne dans la Collection (rien de perdu).
-- - Jamais la couleur seule : place vide = « + » (et « Vide » dans la légende), recharge = cadran + secondes,
--   bloquée = cadenas + raison, en main = anneau doré + « En main » dans la légende.
-- - Pas de boucle par image : relecture à 4 Hz (10 Hz pendant une recharge), seulement si le sac ou le lancer est allumé.
--
-- API :
--   GadgetBag.Init(deps)                       -- appelé par UI/Refonte
--   GadgetBag.SetSlots(slots, count?)          -- { GadgetBagRules.SlotView } ; count = 4 ou 5 (GadgetBagRules.SlotCount)
--   GadgetBag.SetHandlers({ use?, assign? })   -- intentions vers le serveur (Lead)
--   GadgetBag.SetInHand(slot?)                 -- place tenue en main (objet « en main »), nil : rien
--   GadgetBag.SetModifierHeld(held)            -- L2 maintenu : barre dépliée (mode Hold)
--   GadgetBag.UseSlot(slot): boolean           -- pression sur une place (touche, clic, toucher)
--   GadgetBag.PickSlot(item, onPicked?, onCancel?) -- fenêtre « Ranger dans le sac » ; onPicked absent : assign(item.id, slot)
--   GadgetBag.IsEnabled(): boolean / IsPicking(): boolean / Slots(): { SlotView }, number
--   GadgetBag.ThrowButton(): GuiButton?        -- pour InputController.BindUIButton("ThrowSnowball", …) si voulu
--   GadgetBag.Preview(on, count?)              -- essai en Play (barre de commande) : objets d'essai, ignore BagOn

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GadgetBagRules = require(script.Parent:WaitForChild("GadgetBagRules"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

type SlotView = GadgetBagRules.SlotView
type SlotItem = GadgetBagRules.SlotItem
type Device = GadgetBagRules.Device

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local B = Strings.Bag
local make = Components.make

local BAG_ON = "BagOn" -- attribut joueur proposé au Lead (drapeau du sac)
local SNOWBALLS_ON = "SnowballsOn" -- Types/ClientContract.PlayerAttributes.SnowballsOn
local DISPLAY_ORDER = 8 -- au-dessus du HUD (7), sous les fenêtres (12 et plus)
local PICK_ORDER = 14
local MARGIN_X, MARGIN_Y = 64, 36 -- zone sûre télé (Utilities/HudLayout)
local SLOW_TICK, FAST_TICK = 0.25, 0.1
local HINT_GAP = 3 -- s entre deux lignes d'explication identiques
local THROW_SIZE = 64
local PICK_SLOT = 84
local KEYCODES: { [string]: Enum.KeyCode } = {}
for _, name in { "DPadUp", "DPadRight", "DPadDown", "DPadLeft", "ButtonR2", "ButtonL2" } do
	KEYCODES[name] = (Enum.KeyCode :: any)[name]
end
local DIGITS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}

export type Deps = {
	input: any?, -- InputController : GetDevice(), DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	isHidden: (() -> boolean)?, -- fenêtre, cinématique, construction, dameuse, motoneige, HUD caché
	toast: ((text: string) -> ())?, -- ligne d'explication (UI/RefonteHud.Toast)
	snowball: any?, -- Controllers/SnowballController : Throw(), IsAvailable()
}

export type Handlers = {
	use: ((slot: number) -> ())?,
	assign: ((itemId: string, slot: number) -> ())?,
}

type SlotUi = {
	button: TextButton,
	stroke: UIStroke,
	face: Frame,
	icon: Frame,
	plus: TextLabel,
	lock: Frame,
	dial: Frame,
	dialText: TextLabel,
	badge: RefonteKit.KeyBadge,
	digit: TextLabel,
}

local GadgetBag = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local handlers: Handlers = {}
local built = false
local screen: { gui: ScreenGui, root: Frame, scale: UIScale }? = nil
local bar: Frame
local legend: Frame
local legendLines: { TextLabel } = {}
local legendGlyphs: { ImageLabel } = {}
local modifierBadge: RefonteKit.KeyBadge
local modifierLabel: TextLabel
local tooltip: TextLabel
local throwButton: TextButton
local slotUis: { SlotUi } = {}
local slots: { SlotView } = GadgetBagRules.Normalize(nil, GadgetBagRules.BaseSlots)
local count = GadgetBagRules.BaseSlots
local inHand: number? = nil
local held = false
local hovered: number? = nil
local preview = false
local lastHint: { [string]: number } = {}
local itemKeys: { string } = {} -- dernier objet dessiné par place (évite de reconstruire l'icône)

-- Fenêtre « Ranger dans le sac ».
local pickScreen: { gui: ScreenGui, root: Frame, scale: UIScale }? = nil
local pickWindow: RefonteKit.Window? = nil
local pickHeader: TextLabel
local pickItemIcon: Frame
local pickSwap: TextLabel
local pickHint: TextLabel
local pickButtons: { TextButton } = {}
local pickIcons: { Frame } = {}
local pickItem: SlotItem? = nil
local pickDone: ((slot: number) -> ())? = nil
local pickCancel: (() -> ())? = nil
local pickResolved = false
local pickInput: RBXScriptConnection? = nil

-- ===== Lecture =====

local function now(): number
	return Workspace:GetServerTimeNow()
end

local function device(): Device
	return RefonteKit.Device(deps.input)
end

function GadgetBag.IsEnabled(): boolean
	return preview or (player ~= nil and player:GetAttribute(BAG_ON) == true)
end

-- Barre du sac quand elle existe (lecture seule : obstacle des sous-titres et de l'invite flottante, qui vérifient
-- elles-mêmes qu'elle est affichée ; docs/ui/SOUS_TITRES_ET_INVITES.md).
function GadgetBag.Gui(): GuiObject?
	if screen == nil then
		return nil
	end
	return bar
end

local function hidden(): boolean
	local check = deps.isHidden
	if check == nil then
		return false
	end
	local ok, value = pcall(check)
	return ok and value == true
end

local function hint(text: string)
	local last = lastHint[text]
	if last and os.clock() - last < HINT_GAP then
		return
	end
	lastHint[text] = os.clock()
	local toast = deps.toast
	if toast then
		pcall(toast, text)
	end
end

local function rarityColor(item: SlotItem?): Color3
	if item and item.rarity and RarityRevealRules.Known(item.rarity) then
		return RarityRevealRules.Color(item.rarity)
	end
	return K.Brass
end

local function setIcon(holder: Frame, item: SlotItem?)
	for _, child in holder:GetChildren() do
		child:Destroy()
	end
	if item == nil then
		return
	end
	if typeof(item.image) == "string" and item.image ~= "" then
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = item.image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = holder.ZIndex,
		}, holder)
	else
		Icons.Make(holder, if Icons.Has(item.icon) then item.icon else "Star", { ZIndex = holder.ZIndex })
	end
end

-- ===== Construction =====

local function makeSlot(parent: Instance, slot: number): SlotUi
	local button = make("TextButton", {
		Name = `Slot{slot}`,
		AutoButtonColor = false,
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		Text = "",
		Selectable = false, -- HUD : touches directes, jamais de sélection volée au jeu
		ZIndex = 2,
	}, parent) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, button)
	local stroke = Components.stroke(button, K.Brass, 3, "Edge")
	local face = make("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78),
		ZIndex = 3,
	}, button) :: Frame
	CarnetKit.Paper(face, nil, true)
	local icon = make("Frame", {
		Name = "Item",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		BackgroundTransparency = 1,
		ZIndex = 4,
	}, button) :: Frame
	local plus = Components.label(button, {
		Name = "Empty",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		Text = "+",
		TextColor3 = K.LockedInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 30)
	local lock = Icons.Make(button, "Lock", {
		Name = "Lock",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(-0.05, -0.05),
		Size = UDim2.fromScale(0.38, 0.38),
		Visible = false,
		ZIndex = 7,
	})
	local dial = make("Frame", {
		Name = "Cooldown",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.89),
		Size = UDim2.fromScale(0.78, 0),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 6,
	}, button) :: Frame
	local dialText = Components.label(button, {
		Name = "CooldownText",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Numbers,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 7,
	}, 22)
	local padKey = GadgetBagRules.PadKey(slot)
	local badge = RefonteKit.KeyBadge(button, if padKey then KEYCODES[padKey] else nil, nil, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1.12, 1.12),
		Size = UDim2.fromScale(0.42, 0.42),
		ZIndex = 8,
	})
	CarnetKit.DressKeyBadge(badge)
	local digit = Components.label(button, {
		Name = "Digit",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(-0.08, -0.1),
		Size = UDim2.fromScale(0.4, 0.4),
		BackgroundTransparency = 0,
		FontFace = F.Numbers,
		Text = GadgetBagRules.KeyLabel(slot),
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 8,
	}, 18)
	CarnetKit.Cartouche(digit, K.BrassDark, K.LeatherDark)
	button.Activated:Connect(function()
		GadgetBag.UseSlot(slot)
	end)
	button.MouseEnter:Connect(function()
		hovered = slot
		GadgetBag.Refresh()
	end)
	button.MouseLeave:Connect(function()
		if hovered == slot then
			hovered = nil
			GadgetBag.Refresh()
		end
	end)
	return {
		button = button,
		stroke = stroke,
		face = face,
		icon = icon,
		plus = plus,
		lock = lock,
		dial = dial,
		dialText = dialText,
		badge = badge,
		digit = digit,
	}
end

local function build(playerGui: Instance)
	local s = Components.scaledScreen(playerGui, "MET_GadgetBag", DISPLAY_ORDER, function(): number
		local pref = deps.getUiScalePreference
		return if pref then pref() else 1
	end, deps.uiScaleChanged)
	screen = s
	local root = s.root
	bar = make("Frame", {
		Name = "Bar",
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
	}, root) :: Frame
	for slot = 1, GadgetBagRules.MaxSlots do
		slotUis[slot] = makeSlot(bar, slot)
	end
	modifierBadge = RefonteKit.KeyBadge(bar, KEYCODES.ButtonL2, nil, {
		Name = "Modifier",
		Size = UDim2.fromOffset(GadgetBagRules.Sizes.ModifierSize, GadgetBagRules.Sizes.ModifierSize),
		ZIndex = 9,
	})
	CarnetKit.DressKeyBadge(modifierBadge)
	modifierLabel = Components.label(bar, {
		Name = "ModifierLabel",
		Size = UDim2.fromOffset(84, 20),
		FontFace = F.Hand,
		Text = B.Hold,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0.2,
		ZIndex = 9,
	}, 18)
	-- Légende de la croix dépliée (manette) : glyphe de la direction + nom de l'objet.
	legend = make("Frame", {
		Name = "Legend",
		AnchorPoint = Vector2.new(1, 0.5),
		Visible = false,
		ZIndex = 2,
	}, bar) :: Frame
	CarnetKit.DressPanel(legend)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, legend)
	for slot = 1, GadgetBagRules.MaxSlots do
		local y = GadgetBagRules.Sizes.LegendPad / 2 + (slot - 1) * GadgetBagRules.Sizes.LegendLine
		local glyph = make("ImageLabel", {
			Name = `Glyph{slot}`,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(8, y + 2),
			Size = UDim2.fromOffset(24, 24),
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 3,
		}, legend) :: ImageLabel
		local padKey = GadgetBagRules.PadKey(slot)
		local image = if padKey then Components.gamepadImage(KEYCODES[padKey]) else nil
		glyph.Image = image or ""
		legendGlyphs[slot] = glyph
		legendLines[slot] = Components.label(legend, {
			Name = `Line{slot}`,
			Position = UDim2.fromOffset(38, y),
			Size = UDim2.new(1, -46, 0, GadgetBagRules.Sizes.LegendLine),
			FontFace = F.Body,
			TextColor3 = K.Ink,
			ZIndex = 3,
		}, 20)
	end
	-- Nom de la place survolée (souris).
	tooltip = Components.label(bar, {
		Name = "Tooltip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 0, -8),
		Size = UDim2.fromOffset(260, 30),
		FontFace = F.Body,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 9,
	}, 20)
	CarnetKit.Cartouche(tooltip)
	-- Bouton tactile « Lancer » (boule de neige).
	throwButton = make("TextButton", {
		Name = "Throw",
		AnchorPoint = Vector2.new(1, 0.5),
		AutoButtonColor = true,
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		Text = "",
		Selectable = false,
		Size = UDim2.fromOffset(THROW_SIZE, THROW_SIZE),
		Visible = false,
		ZIndex = 2,
	}, root) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, throwButton)
	Components.stroke(throwButton, K.Brass, 3, "Edge")
	local throwFace = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78),
		ZIndex = 3,
	}, throwButton) :: Frame
	CarnetKit.Paper(throwFace, nil, true)
	Icons.Make(throwButton, "Flake", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.5, 0.5),
		ZIndex = 4,
	})
	local throwLabel = Components.label(throwButton, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 1.02),
		Size = UDim2.fromOffset(90, 20),
		FontFace = F.Hand,
		Text = B.Throw,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0.1,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, 18)
	throwLabel.Name = "Label"
	throwButton:SetAttribute(Components.BlocksPointer, true)
	throwButton.Activated:Connect(function()
		local snowball = deps.snowball
		if Components.call(snowball, "Throw") == true then
			Feedback.PlayTone("BagUse", 0.4, 1.1)
		end
	end)
	s.gui.Enabled = true
	built = true
end

-- ===== Mise en page =====

-- Bouton de saut tactile (PlayerGui.TouchGui), en pixels de référence de notre écran ; nil s'il n'existe pas.
local function jumpRect(root: Frame, scale: number): (Vector2?, Vector2?)
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	local touchGui = playerGui and playerGui:FindFirstChild("TouchGui")
	local frame = touchGui and touchGui:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump == nil or not jump:IsA("GuiObject") or not (jump :: GuiObject).Visible then
		return nil, nil
	end
	local object = jump :: GuiObject
	if object.AbsoluteSize.X <= 0 then
		return nil, nil
	end
	local origin = root.AbsolutePosition
	local s = math.max(scale, 0.01)
	return (object.AbsolutePosition - origin) / s, object.AbsoluteSize / s
end

local function layout(dev: Device, expanded: boolean)
	local s = screen
	if s == nil then
		return
	end
	local plan = GadgetBagRules.Layout(dev, count, expanded)
	bar.Size = UDim2.fromOffset(plan.w, plan.h)
	local rootSize = s.root.AbsoluteSize / math.max(s.scale.Scale, 0.01)
	local jumpAt, jumpSize = jumpRect(s.root, s.scale.Scale)
	if dev == "Touch" then
		if jumpAt and jumpSize then
			bar.Position = UDim2.fromOffset(jumpAt.X + jumpSize.X, jumpAt.Y - 14)
			throwButton.Position = UDim2.fromOffset(jumpAt.X - 14, jumpAt.Y + jumpSize.Y / 2)
		else
			bar.Position = UDim2.new(1, -MARGIN_X, 1, -MARGIN_Y - 150)
			throwButton.Position = UDim2.new(1, -MARGIN_X - 130, 1, -MARGIN_Y - 60)
		end
	else
		bar.Position = UDim2.new(1, -MARGIN_X, 1, -MARGIN_Y)
	end
	for slot = 1, GadgetBagRules.MaxSlots do
		local ui = slotUis[slot]
		local rect = plan.slots[slot]
		ui.button.Visible = rect ~= nil
		if rect then
			ui.button.Position = UDim2.fromOffset(rect.x, rect.y)
			ui.button.Size = UDim2.fromOffset(rect.size, rect.size)
		end
	end
	local modifier = plan.modifier
	modifierBadge.frame.Visible = modifier ~= nil and not expanded
	modifierLabel.Visible = modifier ~= nil and not expanded
	if modifier then
		modifierBadge.frame.Position = UDim2.fromOffset(modifier.x, modifier.y)
		modifierLabel.Position = UDim2.fromOffset(modifier.x - 32, modifier.y + modifier.size + 2)
	end
	-- Légende à gauche de la croix, alignée sur son haut (GadgetBagRules.ScreenBoxes : au-dessus de l'invite du bas).
	local sizes = GadgetBagRules.Sizes
	local legendSize = GadgetBagRules.LegendSize(count)
	legend.Size = UDim2.fromOffset(legendSize.X, legendSize.Y)
	-- Fenêtre étroite : la légende passerait hors de l'écran ; elle va alors au-dessus de la croix.
	if rootSize.X > 0 and rootSize.X - MARGIN_X - plan.w - sizes.LegendGap - legendSize.X < MARGIN_X then
		legend.AnchorPoint = Vector2.new(1, 1)
		legend.Position = UDim2.new(1, 0, 0, -8)
	else
		legend.AnchorPoint = Vector2.new(1, 0)
		legend.Position = UDim2.fromOffset(-sizes.LegendGap, -sizes.LegendRise)
	end
end

-- ===== Affichage =====

local function drawSlot(slot: number, dev: Device, t: number)
	local ui = slotUis[slot]
	local view = slots[slot] or {}
	local item = view.item
	local state = GadgetBagRules.State(view, t, inHand == slot)
	local key = if item then `{item.id}|{item.icon or ""}|{item.image or ""}` else ""
	if itemKeys[slot] ~= key then
		itemKeys[slot] = key
		setIcon(ui.icon, item)
	end
	ui.plus.Visible = item == nil
	ui.icon.Visible = item ~= nil
	ui.button.BackgroundColor3 = if item then K.Leather else K.LeatherLight
	ui.button.BackgroundTransparency = if item then 0 else 0.25
	ui.stroke.Color = if state == "InHand" then K.Gold elseif item then rarityColor(item) else K.LockedInk
	ui.stroke.Thickness = if state == "InHand" then 5 else 3
	ui.stroke.Transparency = if item then 0 else 0.35
	ui.lock.Visible = state == "Blocked"
	ui.icon.BackgroundTransparency = 1
	for _, child in ui.icon:GetDescendants() do
		if child:IsA("ImageLabel") then
			child.ImageTransparency = if state == "Blocked" then 0.55 else 0
		elseif child:IsA("TextLabel") then
			child.TextTransparency = if state == "Blocked" then 0.55 else 0
		end
	end
	local cooling = state == "Cooldown"
	ui.dial.Visible = cooling
	ui.dialText.Visible = cooling
	if cooling then
		local left = GadgetBagRules.CooldownLeft(view, t)
		local total = math.max(left, 1)
		local stored = ui.dial:GetAttribute("Total")
		if typeof(stored) ~= "number" or stored < left then
			ui.dial:SetAttribute("Total", total)
			stored = total
		end
		local share = GadgetBagRules.CooldownShare(view, t, stored :: number)
		ui.dial.Size = UDim2.fromScale(0.78, 0.78 * share)
		ui.dialText.Text = Strings.Fill(B.Cooldown, { seconds = left })
	else
		ui.dial:SetAttribute("Total", nil)
	end
	ui.badge.set(if dev == "Gamepad" then "Gamepad" else "Touch") -- glyphe manette, rien ailleurs
	-- Mode Hold : glyphes de la croix seulement quand L2 est maintenu (barre compacte : glyphe L2 seul, moins chargé).
	ui.badge.frame.Visible = dev == "Gamepad" and (held or GadgetBagRules.GamepadMode == "Direct")
	ui.digit.Visible = dev == "KeyboardMouse"
end

local function legendText(slot: number, t: number): string
	local view = slots[slot] or {}
	local item = view.item
	if item == nil then
		return B.Empty
	end
	local state = GadgetBagRules.State(view, t, inHand == slot)
	if state == "InHand" then
		return `{item.name} · {B.InHand}`
	elseif state == "Cooldown" then
		return `{item.name} · {Strings.Fill(B.Cooldown, { seconds = GadgetBagRules.CooldownLeft(view, t) })}`
	end
	return item.name
end

local function anyCooldown(t: number): boolean
	for slot = 1, count do
		local view = slots[slot]
		if view and view.cooldownEnds and t < view.cooldownEnds then
			return true
		end
	end
	return false
end

function GadgetBag.Refresh()
	if not built then
		return
	end
	local dev = device()
	local isHidden = hidden()
	local enabled = GadgetBag.IsEnabled()
	local expanded = dev == "Gamepad" and held
	local show = GadgetBagRules.Visible(enabled, isHidden, slots, count, held)
	bar.Visible = show
	if show then
		layout(dev, expanded)
		local t = now()
		for slot = 1, count do
			drawSlot(slot, dev, t)
		end
		legend.Visible = expanded
		if expanded then
			for slot = 1, GadgetBagRules.MaxSlots do
				legendLines[slot].Visible = slot <= count
				legendGlyphs[slot].Visible = slot <= count
				if slot <= count then
					legendLines[slot].Text = legendText(slot, t)
				end
			end
		end
		local over = hovered
		local overView = if over then slots[over] else nil
		tooltip.Visible = dev == "KeyboardMouse" and over ~= nil and over <= count
		if tooltip.Visible and over then
			tooltip.Text = if overView and overView.item then legendText(over, t) else B.Empty
		end
	else
		legend.Visible = false
		tooltip.Visible = false
	end
	-- Bouton « Lancer » : tactile, lancer proposé par le serveur, rien qui le cache.
	local throwOn = dev == "Touch"
		and not isHidden
		and player ~= nil
		and player:GetAttribute(SNOWBALLS_ON) == true
		and deps.snowball ~= nil
	throwButton.Visible = throwOn
	if throwOn then
		if not show then
			layout(dev, false)
		end
		local available = Components.call(deps.snowball, "IsAvailable") == true
		throwButton.BackgroundTransparency = if available then 0 else 0.45
	end
end

-- ===== API =====

function GadgetBag.SetSlots(views: { SlotView }?, slotCount: number?)
	count = GadgetBagRules.SlotCount((slotCount or GadgetBagRules.BaseSlots) - GadgetBagRules.BaseSlots)
	slots = GadgetBagRules.Normalize(views, count)
	if inHand and (inHand > count or slots[inHand].item == nil) then
		inHand = nil
	end
	GadgetBag.Refresh()
end

function GadgetBag.Slots(): ({ SlotView }, number)
	return slots, count
end

function GadgetBag.SetHandlers(value: Handlers?)
	handlers = value or {}
end

function GadgetBag.SetInHand(slot: number?)
	inHand = if typeof(slot) == "number" and slot >= 1 and slot <= count then slot else nil
	GadgetBag.Refresh()
end

function GadgetBag.SetModifierHeld(value: boolean)
	-- Relecture QA m11 : sac caché (balade en motoneige, dameuse, fenêtre…) = touches inactives. L2 y sert à freiner :
	-- il ne déplie pas le sac, et le relâcher remet l'état à zéro.
	if value and hidden() then
		value = false
	end
	if held == value then
		return
	end
	held = value
	if value and not hidden() and GadgetBag.IsEnabled() then
		Feedback.Play("UiMove")
	end
	GadgetBag.Refresh()
end

local function pop(slot: number)
	if Components.reducedMotion() then
		return
	end
	local button = slotUis[slot].button
	local scale = button:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = 1 }, button)
	scale.Scale = 1.18
	Components.tween(scale, 0.2, { Scale = 1 })
end

-- Pression sur une place (touche liée par le Lead, clic, toucher). true si l'intention est partie.
function GadgetBag.UseSlot(slot: number): boolean
	if not built or not GadgetBag.IsEnabled() or hidden() then
		return false
	end
	if typeof(slot) ~= "number" or slot < 1 or slot > count then
		return false
	end
	local view = slots[slot] or {}
	local t = now()
	local press = GadgetBagRules.Press(view, t)
	if press == "Use" then
		pop(slot)
		Feedback.PlayTone("BagUse", 0.5, 1)
		local use = handlers.use
		if use then
			task.spawn(use, slot)
		end
		return true
	end
	Feedback.Play("Refuse")
	if press == "Empty" then
		hint(B.EmptyHint)
	elseif press == "Cooldown" then
		hint(Strings.Fill(B.CooldownHint, { seconds = GadgetBagRules.CooldownLeft(view, t) }))
	elseif press == "Blocked" then
		local reason = view.blocked
		local blocked = B.Blocked :: any
		hint(if reason and blocked[reason] then blocked[reason] else blocked.Other)
	end
	return false
end

-- ===== Fenêtre « Ranger dans le sac » =====

local function pickSelect(slot: number)
	local window = pickWindow
	local button = pickButtons[slot]
	if window and button and button.Visible then
		window.select(button)
	end
end

local function pickDescribe(slot: number?)
	local item = pickItem
	if item == nil or slot == nil then
		pickSwap.Text = ""
		return
	end
	local view = slots[slot]
	local old = if view then view.item else nil
	pickSwap.Text = if old and old.id ~= item.id then Strings.Fill(B.SwapWith, { name = old.name }) else ""
end

local function pickFinish(slot: number?)
	if pickResolved then
		return
	end
	pickResolved = true
	local item = pickItem
	local done, cancel = pickDone, pickCancel
	pickItem, pickDone, pickCancel = nil, nil, nil
	if pickInput then
		pickInput:Disconnect()
		pickInput = nil
	end
	local window = pickWindow
	if window and window.isOpen() then
		window.close()
	end
	if slot == nil or item == nil then
		if cancel then
			task.spawn(cancel)
		end
		return
	end
	local view = slots[slot]
	local old = if view then view.item else nil
	if done then
		task.spawn(done, slot)
	else
		local assign = handlers.assign
		if assign then
			task.spawn(assign, item.id, slot)
		end
	end
	if old and old.id ~= item.id then
		hint(Strings.Fill(B.BackToCollection, { name = old.name }))
	else
		hint(Strings.Fill(B.Stored, { name = item.name }))
	end
end

local CROSS_OFFSETS: { [string]: Vector2 } = {
	Up = Vector2.new(0, -1),
	Right = Vector2.new(1, 0),
	Down = Vector2.new(0, 1),
	Left = Vector2.new(-1, 0),
	Center = Vector2.new(0, 0),
}

local function buildPick(playerGui: Instance)
	local s = Components.scaledScreen(playerGui, "MET_GadgetBagPick", PICK_ORDER, function(): number
		local pref = deps.getUiScalePreference
		return if pref then pref() else 1
	end, deps.uiScaleChanged)
	pickScreen = s
	local window = RefonteKit.Window(s.root, "BagPick", Vector2.new(560, 470), {
		onClose = function()
			if not pickResolved then
				pickFinish(nil)
			end
			local current = pickScreen
			if current then
				current.gui.Enabled = false
			end
		end,
	})
	CarnetKit.DressWindow(window)
	window.title.Text = B.PickTitle
	pickWindow = window
	local body = window.body
	pickHeader = Components.label(body, {
		Name = "Header",
		Position = UDim2.fromOffset(0, 14),
		Size = UDim2.new(1, 0, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 24,
	}, 24)
	local cross = make("Frame", {
		Name = "Cross",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 52),
		Size = UDim2.fromOffset(3 * PICK_SLOT + 24, 3 * PICK_SLOT + 24),
		BackgroundTransparency = 1,
		ZIndex = 23,
	}, body) :: Frame
	-- Objet à ranger, au centre de la croix quand le sac a 4 places (5e place : en haut à gauche, plus petit).
	pickItemIcon = make("Frame", {
		Name = "ItemToStore",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PICK_SLOT - 10, PICK_SLOT - 10),
		ZIndex = 24,
	}, cross) :: Frame
	CarnetKit.Paper(pickItemIcon, nil, true)
	Components.stroke(pickItemIcon, K.Brass, 3, "Edge")
	for slot = 1, GadgetBagRules.MaxSlots do
		local offset = CROSS_OFFSETS[GadgetBagRules.Direction(slot)]
		local button = RefonteKit.Button(cross, "", K.PaperLight, {
			Name = `Place{slot}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, offset.X * (PICK_SLOT + 12), 0.5, offset.Y * (PICK_SLOT + 12)),
			Size = UDim2.fromOffset(PICK_SLOT, PICK_SLOT),
			ZIndex = 25,
		})
		CarnetKit.DressButton(button)
		local icon = make("Frame", {
			Name = "Item",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.62, 0.62),
			BackgroundTransparency = 1,
			ZIndex = 26,
		}, button) :: Frame
		local digit = Components.label(button, {
			Name = "Digit",
			Position = UDim2.fromOffset(4, 2),
			Size = UDim2.fromOffset(22, 22),
			FontFace = F.Numbers,
			Text = GadgetBagRules.KeyLabel(slot),
			TextColor3 = K.InkSoft,
			ZIndex = 27,
		}, 18)
		digit.Visible = true
		button.Activated:Connect(function()
			pickFinish(slot)
		end)
		button.SelectionGained:Connect(function()
			pickDescribe(slot)
		end)
		button.MouseEnter:Connect(function()
			pickDescribe(slot)
		end)
		pickButtons[slot] = button
		pickIcons[slot] = icon
	end
	-- Croix absolue : une direction choisit toujours la même place, d'où que l'on parte (une pression).
	for _, button in pickButtons do
		button.NextSelectionUp = pickButtons[1]
		button.NextSelectionRight = pickButtons[2]
		button.NextSelectionDown = pickButtons[3]
		button.NextSelectionLeft = pickButtons[4]
	end
	pickSwap = Components.label(body, {
		Name = "Swap",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		Size = UDim2.new(1, -20, 0, 26),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 24,
	}, 20)
	pickHint = Components.label(body, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.new(1, -20, 0, 26),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 24,
	}, 20)
	s.gui.Enabled = false
end

function GadgetBag.IsPicking(): boolean
	local window = pickWindow
	return window ~= nil and window.isOpen()
end

-- Fenêtre « Ranger dans le sac » : `item` = objet à ranger ; `onPicked(slot)` reçoit la place choisie (absent :
-- handlers.assign(item.id, slot)) ; `onCancel` si le joueur annule (l'objet reste dans la Collection).
function GadgetBag.PickSlot(item: SlotItem, onPicked: ((slot: number) -> ())?, onCancel: (() -> ())?): boolean
	if not built or typeof(item) ~= "table" or typeof(item.id) ~= "string" or typeof(item.name) ~= "string" then
		return false
	end
	if pickWindow == nil then
		local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
		if playerGui == nil then
			return false
		end
		buildPick(playerGui)
	end
	local window = pickWindow :: RefonteKit.Window
	local s = pickScreen
	if window.isOpen() then
		pickFinish(nil)
	end
	pickItem, pickDone, pickCancel, pickResolved = item, onPicked, onCancel, false
	local full = GadgetBagRules.FirstFree(slots, count) == nil
	pickHeader.Text = if full then B.PickFull else B.PickFree
	setIcon(pickItemIcon, item)
	local fifth = count >= GadgetBagRules.MaxSlots
	pickItemIcon.Position = if fifth then UDim2.fromOffset(PICK_SLOT / 2, PICK_SLOT / 2) else UDim2.fromScale(0.5, 0.5)
	pickItemIcon.Size = if fifth
		then UDim2.fromOffset(PICK_SLOT - 24, PICK_SLOT - 24)
		else UDim2.fromOffset(PICK_SLOT - 10, PICK_SLOT - 10)
	for slot = 1, GadgetBagRules.MaxSlots do
		local button = pickButtons[slot]
		button.Visible = slot <= count
		local view = slots[slot]
		setIcon(pickIcons[slot], if view then view.item else nil)
		button.Text = if view and view.item then "" else "+"
	end
	pickButtons[GadgetBagRules.MaxSlots].NextSelectionUp = pickButtons[1]
	local dev = device()
	local hints = B.PickHint :: any
	pickHint.Text = if dev == "KeyboardMouse"
		then Strings.Fill(hints.KeyboardMouse, { count = count })
		else hints[dev] or ""
	if s then
		s.gui.Enabled = true
	end
	local start = GadgetBagRules.PickStart(slots, count, item.id)
	window.open(pickButtons[start])
	pickDescribe(start)
	if pickInput then
		pickInput:Disconnect()
	end
	pickInput = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed or not window.isOpen() then
			return
		end
		local slot = DIGITS[input.KeyCode]
		if slot and slot <= count then
			pickFinish(slot)
		end
	end)
	pickSelect(start)
	return true
end

function GadgetBag.ThrowButton(): GuiButton?
	return if built then throwButton else nil
end

-- Essai en Play (barre de commande) : 3 objets d'essai et une place vide (ou 5 places), recharge sur la 2e.
function GadgetBag.Preview(on: boolean, slotCount: number?)
	preview = on == true
	if not preview then
		GadgetBag.SetSlots(nil, GadgetBagRules.BaseSlots)
		return
	end
	local function item(n: number, icon: string, rarity: string, use: GadgetBagRules.Use): SlotItem
		return {
			id = `Preview{n}`,
			name = Strings.Fill(B.PreviewName, { n = n }),
			icon = icon,
			rarity = rarity,
			use = use,
		}
	end
	GadgetBag.SetSlots({
		{ item = item(1, "Flake", "Epic", "Hold") },
		{ item = item(2, "Star", "Legendary", "Instant"), cooldownEnds = now() + 8 },
		{},
		{ item = item(4, "Gift", "Common", "Instant"), blocked = "Race" },
		{ item = item(5, "Flake", "Divine", "Instant") },
	}, slotCount or GadgetBagRules.BaseSlots)
	GadgetBag.SetInHand(1)
end

-- ===== Démarrage =====

function GadgetBag.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	if not RunService:IsClient() or player == nil then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	if playerGui:FindFirstChild("MET_GadgetBag") then
		return -- 2e exemplaire du module (barre de commande) : celui du jeu reste seul
	end
	build(playerGui)
	player:GetAttributeChangedSignal(BAG_ON):Connect(GadgetBag.Refresh)
	player:GetAttributeChangedSignal(SNOWBALLS_ON):Connect(GadgetBag.Refresh)
	Components.connect(deps.input, "DeviceChanged", GadgetBag.Refresh)
	playerGui.ChildAdded:Connect(function(child: Instance)
		if child.Name == "TouchGui" then
			task.delay(0.5, GadgetBag.Refresh)
		end
	end)
	local s = screen
	if s then
		s.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(GadgetBag.Refresh)
	end
	-- Relecture QA m10 (2026-12-09) : propriété lue sous pcall partout ailleurs (API non vérifiée) ; sans elle, une
	-- erreur ici arrêterait Refonte.Init au milieu.
	pcall(function()
		GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(GadgetBag.Refresh)
	end)
	-- Relecture légère (état « caché », recharges) seulement quand le sac ou le lancer est allumé.
	task.spawn(function()
		while true do
			local on = GadgetBag.IsEnabled() or player:GetAttribute(SNOWBALLS_ON) == true
			local fast = on and anyCooldown(now())
			task.wait(if fast then FAST_TICK else SLOW_TICK)
			if on then
				local ok, err = pcall(GadgetBag.Refresh)
				if not ok then
					warn(`[GadgetBag] {err}`)
				end
			end
		end
	end)
	GadgetBag.Refresh()
end

return GadgetBag
