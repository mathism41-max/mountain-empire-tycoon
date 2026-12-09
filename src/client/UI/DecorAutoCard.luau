--!strict
-- DecorAutoCard : carte de confirmation de « Décorer pour moi » (DEC-098, MODELES_STATION §5) : coût AVANT l'appui (« Décorer pour moi · 46 € »), ce qui se passe en 2 ou 3 lignes, puis Croix Décorer · Triangle Tout refaire · Rond Annuler ; 2e carte « Tout refaire ? » (les épingles sont revues). Propriétaire : ui-ux.
-- Spécification : docs/ui/CONSTRUIRE_MODELES.md §2.4. Vue : BuildMenuRules.AutoCardView (pure, testée).
-- Règles :
-- - Affichage SEULEMENT, comme UI/BuildTray : le contrôleur du menu Construire lit les touches (contexte d'entrée Tray :
--   TrayConfirm, TrayClose, TrayBack) et appelle Show / Hide ; rien n'est sélectionnable par GuiService (la manette
--   ne peut pas rester coincée). Souris et tactile : chaque bouton appelle deps.onAction(action).
-- - Carnet d'Émile (DEC-076) : papier opaque bordé de cuir, titre manuscrit, coût à l'encre en gros, bouton principal en
--   laiton ; glyphe de la touche dans chaque bouton (manette : icône PS5 ; clavier : lettre ; tactile : rien).
-- - Au-dessus du plateau (le plateau reste visible dessous), centrée, dans la zone sûre ; aucune animation si
--   « Réduire les mouvements » ; refus : petite secousse (Feedback « Refuse »).
--
-- API (contrôleur du menu Construire, Lead) :
--   DecorAutoCard.Init(deps)
--   DecorAutoCard.Show(view: BuildMenuRules.AutoCardView)
--   DecorAutoCard.Shake()
--   DecorAutoCard.Hide()
--   DecorAutoCard.IsShown(): boolean

local Players = game:GetService("Players")

local BuildMenuRules = require(script.Parent:WaitForChild("BuildMenuRules"))
local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

local DISPLAY_ORDER = 12 -- au-dessus du plateau (11)
local CARD_W, CARD_H = 620, 300
local BUTTON_H = 52
local MAX_BUTTONS = 3

-- Touches du contexte d'entrée Tray (src/shared/Config/InputActions.luau) : glyphe manette et lettre du clavier.
local KEYS: { [string]: { pad: Enum.KeyCode, key: string } } = {
	TrayConfirm = { pad = Enum.KeyCode.ButtonA, key = "Entrée" },
	TrayBack = { pad = Enum.KeyCode.ButtonB, key = "X" },
	TrayClose = { pad = Enum.KeyCode.ButtonY, key = "B" },
}

export type Deps = {
	input: any?, -- InputController : GetDevice, DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	onAction: (action: string) -> (),
}

type ButtonRefs = { button: TextButton, label: TextLabel, badges: { [string]: RefonteKit.KeyBadge }, action: string }

local player = Players.LocalPlayer

local DecorAutoCard = {}

local deps: Deps
local screen: Components.ScaledScreen? = nil
local card: Frame
local title: TextLabel
local cost: TextLabel
local lines: TextLabel
local buttons: { ButtonRefs } = {}
local lastView: BuildMenuRules.AutoCardView? = nil

local function buildButton(parent: Frame, index: number): ButtonRefs
	local button = make("TextButton", {
		Name = `Button{index}`,
		Size = UDim2.fromOffset(160, BUTTON_H),
		AutoButtonColor = true,
		BorderSizePixel = 0,
		Selectable = false,
		Text = "",
		LayoutOrder = index,
		ZIndex = 4,
	}, parent) :: TextButton
	CarnetKit.DressButton(button, index == 1)
	Components.corner(button, 0.2)
	button:SetAttribute(Components.BlocksPointer, true)
	-- Un glyphe par action possible (3 au plus), créés une fois ; seul celui du bouton est montré.
	local badges: { [string]: RefonteKit.KeyBadge } = {}
	for action, key in KEYS do
		local badge = RefonteKit.KeyBadge(button, key.pad, key.key, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(36, 36),
			Visible = false,
			ZIndex = 5,
		})
		CarnetKit.DressKeyBadge(badge)
		badges[action] = badge
	end
	local label = Components.label(button, {
		Name = "Text",
		Position = UDim2.fromOffset(50, 0),
		Size = UDim2.new(1, -58, 1, 0),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	}, 22)
	local refs: ButtonRefs = { button = button, label = label, badges = badges, action = "" }
	button.Activated:Connect(function()
		if refs.action ~= "" then
			deps.onAction(refs.action)
		end
	end)
	return refs
end

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_DecorAuto",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = created
	card = make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.4),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		Visible = false,
		ZIndex = 2,
	}, created.root) :: Frame
	CarnetKit.Paper(card)
	CarnetKit.DressPanel(card, K.Leather, 3)
	card:SetAttribute(Components.BlocksPointer, true)
	title = Components.label(card, {
		Name = "Title",
		Position = UDim2.fromOffset(24, 14),
		Size = UDim2.new(1, -48, 0, 38),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		ZIndex = 3,
	}, 30)
	cost = Components.label(card, {
		Name = "Cost",
		Position = UDim2.fromOffset(24, 56),
		Size = UDim2.new(1, -48, 0, 34),
		FontFace = F.BodyBold,
		TextColor3 = K.ForestInk,
		ZIndex = 3,
	}, 28)
	lines = Components.label(card, {
		Name = "Lines",
		Position = UDim2.fromOffset(24, 96),
		Size = UDim2.new(1, -48, 0, 104),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 3,
	}, 20)
	local row = make("Frame", {
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.new(1, -40, 0, BUTTON_H),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, card) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 12),
	}, row)
	for index = 1, MAX_BUTTONS do
		buttons[index] = buildButton(row, index)
	end
	Components.connect(deps.input, "DeviceChanged", function()
		if lastView and card.Visible then
			DecorAutoCard.Show(lastView)
		end
	end)
end

function DecorAutoCard.Show(view: BuildMenuRules.AutoCardView)
	local built = screen
	if built == nil then
		return
	end
	lastView = view
	built.gui.Enabled = true
	card.Visible = true
	title.Text = view.title
	cost.Text = view.cost
	lines.Text = table.concat(view.lines, "\n")
	local device = RefonteKit.Device(deps.input)
	for index, refs in buttons do
		local info = view.buttons[index]
		refs.button.Visible = info ~= nil
		refs.action = if info then info.action else ""
		if info then
			refs.label.Text = info.text
			CarnetKit.DressButton(refs.button, info.primary)
			local glyph = 0 -- largeur du glyphe (0 : tactile, aucun glyphe)
			for action, badge in refs.badges do
				if action == info.action then
					badge.set(device)
					-- Clavier : « Entrée » ne tient pas dans un rond de 36 px : pastille élargie.
					local wide = device == "KeyboardMouse" and string.len(KEYS[action].key) > 2
					badge.frame.Size = UDim2.fromOffset(if wide then 72 else 36, 36)
					glyph = if badge.frame.Visible then (if wide then 72 else 36) else 0
				else
					badge.frame.Visible = false
				end
			end
			local left = if glyph > 0 then glyph + 14 else 12
			refs.label.Position = UDim2.fromOffset(left, 0)
			refs.label.Size = UDim2.new(1, -(left + 8), 1, 0)
			refs.label.TextXAlignment = if glyph > 0 then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
			refs.button.Size = UDim2.fromOffset(if #view.buttons >= 3 then 184 else 250, BUTTON_H)
		end
	end
end

function DecorAutoCard.Shake()
	if screen and card.Visible then
		Feedback.Play("Refuse", { gui = card })
	end
end

function DecorAutoCard.Hide()
	lastView = nil
	local built = screen
	if built then
		card.Visible = false
		built.gui.Enabled = false
	end
end

function DecorAutoCard.IsShown(): boolean
	return screen ~= nil and card.Visible
end

function DecorAutoCard.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
end

return DecorAutoCard
