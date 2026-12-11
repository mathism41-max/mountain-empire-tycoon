--!strict
-- SnowmobileUi : interface de la motoneige du joueur (DEC-097 points 12, 14 et 27) : invite distincte « Monter derrière <nom> » (relecture QA m6), écran de conduite (vitesse, aides de touches), écran du passager, boutons tactiles. Propriétaire : ui-ux.
-- Spécification : docs/ui/MOTONEIGE_UI.md. Règles pures : UI/SnowmobileUiRules (tests/unit/SnowmobileUi.spec).
-- Règles :
-- - Affichage et intentions seulement, par Controllers/SnowmobileController (Lead) : GetStatus(), StateChanged,
--   RequestSummon(), RequestExit(), SetTouchThrottle(held), SetTouchBrake(held), SetTouchSteer(value) s'il existe.
--   La manette et le clavier passent par l'Input Action System (contexte Snowmobile) : cet écran AFFICHE les touches.
-- - Invite « Monter derrière Léa » : à pied, quand une place libre est tout près (boardTarget) ; Rond / H y monte.
--   Sans invite, la même touche sort sa propre motoneige : le joueur voit toujours ce que fera Rond.
-- - Conduite : cartouche en bas au centre (titre, vitesse en km/h, barre, aides R2 · L2 · stick · Rond) ; passager :
--   « Derrière Léa » + « Rond : Descendre ». Caché pendant une fenêtre, un menu ou une cinématique (deps.isHidden).
-- - Tactile : « Accélérer » et « Freiner » maintenus (bas droite), ◀ ▶ (bas gauche, seulement si le contrôleur expose
--   SetTouchSteer), « Descendre » (haut droite). Les commandes tactiles de Roblox (stick, saut) sont cachées pendant la
--   balade (le personnage est assis et tenu par le serveur) et rendues à la fin.
-- - Style Carnet d'Émile (DEC-076) : papier crème bordé de cuir, chiffres à l'encre, titres manuscrits. Jamais la
--   couleur seule : vitesse écrite en chiffres, marche arrière écrite en mots.
-- - Pas de boucle par image : relecture à chaque StateChanged et 4 fois par seconde (état « caché »).
-- - Écran des habillages (2026-12-11, exception du créateur : écrit par le Lead, l'ui-ux n'étant pas lancé ; règles
--   Utilities/SnowmobileSkinRules, Remote SnowmobileSkinEquip) : ouvert DEPUIS L'ÉCRAN DE CONDUITE (étiquette
--   « Habillage » au-dessus du cartouche : croix haut / L, clic ou toucher), conducteur seulement. Fenêtre carnet
--   (RefonteKit.Window + CarnetKit.DressWindow) : une rangée de cartes (« Origine » + chaque habillage de
--   Config/Snowmobile.SkinCards) ; possédé : bouton « Équiper » ; en place : « ✔ Équipé » et bord de laiton ; pas encore
--   gagné : carte grisée, cadenas, « 🔒 ». Bouton « Le plus rare (auto) » (Triangle) = choix automatique. Manette PS5
--   d'abord (SelectionGroup fermé, sélection posée sur la carte en place, Rond ferme), puis clavier / souris et tactile.
--   Pendant l'écran, la motoneige ne reçoit plus d'intention (SnowmobileController.SetSkinMenuOpen) et roule sur son
--   élan jusqu'à l'arrêt ; le choix vaut pour la PROCHAINE sortie (dit sur l'écran). Jamais la couleur seule : l'état est
--   écrit. « Réduire les mouvements » : ni agrandissement ni pulsation (RefonteKit, Components.reducedMotion).
--
-- API :
--   SnowmobileUi.Init(deps)     -- appelé par UI/Refonte
--   SnowmobileUi.Refresh()
--   SnowmobileUi.Mode(): string -- "None" | "Board" | "Drive" | "Passenger" (lecture, essais)
--   SnowmobileUi.OpenSkins()    -- écran des habillages (conducteur ; sinon rien)
--   SnowmobileUi.IsSkinsOpen(): boolean

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Rarities = require(Shared:WaitForChild("Config"):WaitForChild("Rarities"))
local Ride = require(Shared:WaitForChild("Types"):WaitForChild("Ride"))
local Snowmobile = require(Shared:WaitForChild("Config"):WaitForChild("Snowmobile"))
local SnowmobileSkinRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SnowmobileSkinRules"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local SnowmobileUiRules = require(script.Parent:WaitForChild("SnowmobileUiRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = Strings.Snowmobile
local SATTR = ClientContract.SnowmobileAttributes
local PATTR = ClientContract.PlayerAttributes
local make = Components.make

export type Deps = {
	controller: any, -- Controllers/SnowmobileController
	input: any?, -- InputController : GetDevice(), GetLabel(action, device), GetKeyImage(action), DeviceChanged
	isHidden: (() -> boolean)?, -- fenêtre, menu, cinématique, HUD caché
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type HintUi = { frame: Frame, glyph: ImageLabel, text: TextLabel }

local DISPLAY_ORDER = 9 -- au-dessus du HUD (7) et du sac (8), sous les fenêtres (12 et plus)
local TICK = 0.25
local HINT_SLOTS = 4
local PANEL_W, PANEL_H = 600, 116
local TOUCH_BIG = Vector2.new(150, 110)
-- Écran des habillages (pixels de référence 1280 x 720).
local SKINS_DISPLAY_ORDER = 13 -- au-dessus du HUD et de l'écran de conduite, comme les autres fenêtres (12 et plus)
local CARD_W, CARD_H, CARD_GAP = 168, 236, 12
local SKINS_W = #Snowmobile.SkinCards * (CARD_W + CARD_GAP) - CARD_GAP + 60
local SKINS_H = 470
local ROW_Y = 40
-- Aperçu de la motoneige d'origine (couleurs du modèle MET_Vehicle_Snowmobile : capot rouge, châssis acier, phares).
local ORIGIN_PAINT = table.freeze({
	Red = Color3.fromRGB(176, 36, 36),
	Steel = Color3.fromRGB(92, 96, 104),
	Light = Color3.fromRGB(255, 240, 200),
})

local SnowmobileUi = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local boardButton: TextButton
local boardHint: Components.KeyHint
local panel: Frame
local title: TextLabel
local speedText: TextLabel
local speedBar: CarnetKit.Bar
local hintRow: Frame
local hintUis: { HintUi } = {}
local touchThrottle: TextButton
local touchBrake: TextButton
local touchExit: TextButton
local touchLeft: TextButton
local touchRight: TextButton
local mode: SnowmobileUiRules.Mode = "None"
local touchHidden = false
local touchWasEnabled = true
local lastShare = -1
local skinsButton: TextButton
local skinsHint: Components.KeyHint

type SkinCard = {
	id: string,
	frame: Frame,
	scale: UIScale,
	swatch: Frame,
	lock: TextLabel,
	name: TextLabel,
	rarity: TextLabel,
	dot: Frame,
	state: TextLabel,
	button: TextButton,
}

local skinScreen: Components.ScaledScreen? = nil
local skinWindow: RefonteKit.Window? = nil
local skinCards: { SkinCard } = {}
local autoButton: TextButton
local closeButton: TextButton
local statusLabel: TextLabel
local helpLabel: TextLabel
local lastActive = ""

local function controller(): any
	return if deps then deps.controller else nil
end

local function device(): RefonteKit.Device
	return RefonteKit.Device(if deps then deps.input else nil)
end

local function hidden(): boolean
	local check = if deps then deps.isHidden else nil
	if check == nil then
		return false
	end
	local ok, value = pcall(check)
	return ok and value == true
end

local function status(): SnowmobileUiRules.Status?
	local value = Components.call(controller(), "GetStatus")
	return if typeof(value) == "table" then value :: any else nil
end

local function displayName(userId: number?): string?
	if typeof(userId) ~= "number" or userId <= 0 then
		return nil
	end
	local other = Players:GetPlayerByUserId(userId)
	return if other then other.DisplayName else nil
end

-- Conducteur de la motoneige où le joueur est passager (attributs du modèle en route).
local function driverName(): string?
	if player == nil then
		return nil
	end
	for _, model in CollectionService:GetTagged(Ride.Tag) do
		if model:GetAttribute(SATTR.PassengerUserId) == player.UserId then
			local owner = model:GetAttribute(SATTR.OwnerUserId)
			return displayName(if typeof(owner) == "number" then owner else nil)
		end
	end
	return nil
end

local function canSteerByTouch(): boolean
	local c = controller()
	return typeof(c) == "table" and typeof(c.SetTouchSteer) == "function"
end

-- Commandes tactiles de Roblox (stick, saut) cachées pendant la balade, rendues ensuite (roblox-ui §1).
local function setTouchControlsHidden(value: boolean)
	if value == touchHidden then
		return
	end
	touchHidden = value
	pcall(function()
		if value then
			touchWasEnabled = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		else
			GuiService.TouchControlsEnabled = touchWasEnabled
		end
	end)
end

local function releaseTouch()
	local c = controller()
	Components.call(c, "SetTouchThrottle", false)
	Components.call(c, "SetTouchBrake", false)
	if canSteerByTouch() then
		Components.call(c, "SetTouchSteer", 0)
	end
end

local function keyText(action: string, current: RefonteKit.Device): string?
	local input = if deps then deps.input else nil
	local value = Components.call(input, "GetLabel", action, current)
	return if typeof(value) == "string" and value ~= "?" then value else nil
end

local function keyImage(action: string): string?
	local input = if deps then deps.input else nil
	local value = Components.call(input, "GetKeyImage", action)
	return if typeof(value) == "string" and value ~= "" then value else nil
end

local function drawHints(current: RefonteKit.Device)
	local list = SnowmobileUiRules.Hints(mode)
	local show = current ~= "Touch" and (mode == "Drive" or mode == "Passenger")
	hintRow.Visible = show
	for index = 1, HINT_SLOTS do
		local ui = hintUis[index]
		local hint = list[index]
		ui.frame.Visible = show and hint ~= nil
		if show and hint then
			local word = (S :: any)[hint.word] or hint.word
			local image = if current == "Gamepad" then keyImage(hint.action) else nil
			ui.glyph.Image = image or ""
			ui.glyph.Visible = image ~= nil
			local key = if image == nil then keyText(hint.action, current) else nil
			ui.text.Text = if key then `{key} : {word}` else word
		end
	end
end

function SnowmobileUi.Refresh()
	if screen == nil then
		return
	end
	local info = status()
	local isHidden = hidden()
	mode = SnowmobileUiRules.Mode(info, isHidden)
	local current = device()
	local riding = mode == "Drive" or mode == "Passenger"

	-- Invite distincte « Monter derrière <nom> » (QA m6).
	boardButton.Visible = mode == "Board"
	if mode == "Board" then
		local name = displayName(if info then info.boardTarget else nil)
		local verb = if name then Strings.Fill(S.Board, { name = name }) else S.BoardNoName
		local image = if current == "Gamepad" then keyImage("SnowmobileSummon") else nil
		local key = if current == "KeyboardMouse" then keyText("SnowmobileSummon", current) else nil
		Components.setKeyHint(boardHint, image, if key then `{key} : {verb}` else verb)
	end

	-- Écran de la balade.
	local showPanel = riding and not isHidden
	panel.Visible = showPanel
	if showPanel then
		if mode == "Drive" then
			title.Text = S.Title
			local speed = if info and typeof(info.speed) == "number" then info.speed else 0
			speedText.Visible = true
			speedText.Text = if speed < -0.5
				then `{S.Reverse} · {Strings.Fill(S.Speed, { n = SnowmobileUiRules.KmH(speed) })}`
				else Strings.Fill(S.Speed, { n = SnowmobileUiRules.KmH(speed) })
			local share = SnowmobileUiRules.SpeedShare(speed, Snowmobile.HardMaxSpeed)
			speedBar.track.Visible = true
			if math.abs(share - lastShare) > 0.005 then
				lastShare = share
				CarnetKit.SetBar(speedBar, share)
			end
		else
			local name = driverName()
			title.Text = if name then Strings.Fill(S.Passenger, { name = name }) else S.PassengerNoName
			speedText.Visible = false
			speedBar.track.Visible = false
		end
		drawHints(current)
	end

	-- Étiquette « Habillage » (écran des habillages) au-dessus du cartouche, conducteur seulement.
	local canSkin = showPanel and mode == "Drive"
	skinsButton.Visible = canSkin
	if canSkin then
		local image = if current == "Gamepad" then keyImage("SnowmobileSkins") else nil
		local key = if current == "KeyboardMouse" then keyText("SnowmobileSkins", current) else nil
		Components.setKeyHint(skinsHint, image, if key then `{key} : {S.Skins}` else S.Skins)
	end
	-- Fin de la balade (ou passager) pendant l'écran des habillages : il se ferme.
	local openSkins = skinWindow
	if openSkins ~= nil and openSkins.isOpen() and mode ~= "Drive" then
		openSkins.close()
	end

	-- Tactile.
	local touch = showPanel and current == "Touch"
	local driving = touch and mode == "Drive"
	touchThrottle.Visible = driving
	touchBrake.Visible = driving
	local steer = driving and canSteerByTouch()
	touchLeft.Visible = steer
	touchRight.Visible = steer
	touchExit.Visible = touch
	if not driving then
		releaseTouch()
	end
	setTouchControlsHidden(riding and current == "Touch")

	screen.gui.Enabled = mode ~= "None" and (mode == "Board" or showPanel)
end

function SnowmobileUi.Mode(): string
	return mode
end

-- ===== Construction =====

local function holdButton(
	name: string,
	text: string,
	props: { [string]: any },
	onHold: (held: boolean) -> ()
): TextButton
	local button = make("TextButton", {
		Name = name,
		Text = text,
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextSize = 28,
		AutoButtonColor = true,
		Selectable = false,
		BackgroundColor3 = K.Paper,
		Visible = false,
		ZIndex = 4,
	}, panel.Parent) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, button)
	Components.stroke(button, K.Leather, 3, "Edge")
	button:SetAttribute(Components.BlocksPointer, true)
	local function isPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1
	end
	button.InputBegan:Connect(function(input: InputObject)
		if isPress(input) then
			onHold(true)
		end
	end)
	button.InputEnded:Connect(function(input: InputObject)
		if isPress(input) then
			onHold(false)
		end
	end)
	return button
end

local function build(playerGui: Instance)
	local old = playerGui:FindFirstChild("MET_Snowmobile")
	if old then
		old:Destroy()
	end
	local d = deps :: Deps
	local scaled = Components.scaledScreen(playerGui, "MET_Snowmobile", DISPLAY_ORDER, function(): number
		local pref = d.getUiScalePreference
		return if pref then pref() else 1
	end, d.uiScaleChanged)
	screen = scaled
	local root = scaled.root

	-- Invite « Monter derrière <nom> » (même hauteur que le bouton de la dameuse, au-dessus de l'invite du HUD).
	boardButton = make("TextButton", {
		Name = "BoardPrompt",
		Text = "",
		AutoButtonColor = true,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(420, 56),
		Visible = false,
	}, root) :: TextButton
	CarnetKit.Paper(boardButton, 12)
	Components.stroke(boardButton, K.Leather, 3, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, boardButton)
	boardHint = Components.keyHint(boardButton, { Size = UDim2.fromScale(1, 1) }, 28)
	boardHint.text.FontFace = F.Hand
	boardHint.text.TextColor3 = K.Ink
	boardHint.text.AutoLocalize = false -- contient le nom d'un joueur
	boardButton:SetAttribute(Components.BlocksPointer, true)
	boardButton.Activated:Connect(function()
		Components.call(controller(), "RequestSummon")
		SnowmobileUi.Refresh()
	end)

	-- Cartouche de la balade (bas, centre).
	panel = make("Frame", {
		Name = "Ride",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(PANEL_W, PANEL_H),
		Visible = false,
		ZIndex = 2,
	}, root) :: Frame
	CarnetKit.Paper(panel, 12)
	CarnetKit.DressPanel(panel)
	title = Components.label(panel, {
		Name = "Title",
		Position = UDim2.fromOffset(18, 8),
		Size = UDim2.new(0.55, -18, 0, 34),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = S.Title,
		ZIndex = 3,
	}, 30)
	title.AutoLocalize = false -- peut contenir le nom du conducteur
	speedText = Components.label(panel, {
		Name = "Speed",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 8),
		Size = UDim2.new(0.45, -18, 0, 34),
		FontFace = F.Numbers,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, 30)
	speedBar = CarnetKit.Bar(panel, {
		Name = "SpeedBar",
		Position = UDim2.fromOffset(18, 48),
		Size = UDim2.new(1, -36, 0, 12),
		ZIndex = 3,
	}, K.RepFill, K.RepFillLight)
	hintRow = make("Frame", {
		Name = "Hints",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -24, 0, 36),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, panel) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 18),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, hintRow)
	for index = 1, HINT_SLOTS do
		local frame = make("Frame", {
			Name = `Hint{index}`,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 32),
			BackgroundTransparency = 1,
			LayoutOrder = index,
			Visible = false,
			ZIndex = 3,
		}, hintRow) :: Frame
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, frame)
		local glyph = make("ImageLabel", {
			Name = "Glyph",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(30, 30),
			ScaleType = Enum.ScaleType.Fit,
			LayoutOrder = 1,
			Visible = false,
			ZIndex = 4,
		}, frame) :: ImageLabel
		local text = make("TextLabel", {
			Name = "Text",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 30),
			FontFace = F.Body,
			TextColor3 = K.Ink,
			TextSize = 22,
			LayoutOrder = 2,
			ZIndex = 4,
		}, frame) :: TextLabel
		hintUis[index] = { frame = frame, glyph = glyph, text = text }
	end

	-- Tactile : maintenir « Accélérer » / « Freiner » (bas droite), ◀ ▶ (bas gauche), « Descendre » (haut droite).
	touchThrottle = holdButton("TouchThrottle", S.TouchThrottle, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -36, 1, -150),
		Size = UDim2.fromOffset(TOUCH_BIG.X, TOUCH_BIG.Y),
	}, function(held: boolean)
		Components.call(controller(), "SetTouchThrottle", held)
	end)
	touchBrake = holdButton("TouchBrake", S.TouchBrake, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -36 - TOUCH_BIG.X - 16, 1, -150),
		Size = UDim2.fromOffset(TOUCH_BIG.X - 20, TOUCH_BIG.Y - 20),
	}, function(held: boolean)
		Components.call(controller(), "SetTouchBrake", held)
	end)
	touchLeft = holdButton("TouchLeft", "◀", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 36, 1, -150),
		Size = UDim2.fromOffset(96, 96),
	}, function(held: boolean)
		Components.call(controller(), "SetTouchSteer", if held then -1 else 0)
	end)
	touchRight = holdButton("TouchRight", "▶", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 36 + 96 + 16, 1, -150),
		Size = UDim2.fromOffset(96, 96),
	}, function(held: boolean)
		Components.call(controller(), "SetTouchSteer", if held then 1 else 0)
	end)
	touchExit = make("TextButton", {
		Name = "TouchExit",
		Text = S.TouchExit,
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextSize = 26,
		AutoButtonColor = true,
		Selectable = false,
		BackgroundColor3 = K.Leather,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -36, 0, 90),
		Size = UDim2.fromOffset(170, 60),
		Visible = false,
		ZIndex = 4,
	}, root) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0, 14) }, touchExit)
	Components.stroke(touchExit, K.Brass, 3, "Edge")
	touchExit:SetAttribute(Components.BlocksPointer, true)
	touchExit.Activated:Connect(function()
		Components.call(controller(), "RequestExit")
	end)

	-- Étiquette « Habillage » (écran des habillages) : au-dessus du cartouche, cliquable et touchable ; à la manette,
	-- croix haut (action SnowmobileSkins).
	skinsButton = make("TextButton", {
		Name = "SkinsPrompt",
		Text = "",
		AutoButtonColor = true,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24 - PANEL_H - 10),
		Size = UDim2.fromOffset(250, 48),
		Visible = false,
		ZIndex = 3,
	}, root) :: TextButton
	CarnetKit.Paper(skinsButton, 12)
	Components.stroke(skinsButton, K.Brass, 3, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, skinsButton)
	skinsHint = Components.keyHint(skinsButton, { Size = UDim2.fromScale(1, 1) }, 26)
	skinsHint.text.FontFace = F.Hand
	skinsHint.text.TextColor3 = K.Ink
	skinsButton:SetAttribute(Components.BlocksPointer, true)
	skinsButton.Activated:Connect(function()
		Components.call(controller(), "OpenSkins")
	end)
end

-- ===== Écran des habillages (2026-12-11) =====

local RARITY_COLORS: { [string]: Color3 } = {}
for _, spec in Rarities.List do
	RARITY_COLORS[spec.id] = spec.color
end

local function skinView(): SnowmobileSkinRules.View
	return SnowmobileSkinRules.Parse(
		player:GetAttribute(PATTR.SnowmobileSkinChoice),
		player:GetAttribute(PATTR.SnowmobileSkinActive),
		player:GetAttribute(PATTR.SnowmobileSkinsOwned)
	)
end

local function skinName(id: string): string
	return if id == Snowmobile.OriginSkin then S.SkinOrigin else Strings.ItemName(id)
end

-- (nom de la rareté, couleur) ; l'origine : « D'origine », couleur du cuir.
local function skinRarity(id: string): (string, Color3)
	local entry = Catalog.ById[id]
	if id == Snowmobile.OriginSkin or entry == nil then
		return S.SkinOriginRarity, K.Leather
	end
	local name = (Strings.Rarity.Names :: any)[entry.rarity]
	local label: string = if typeof(name) == "string" then name else entry.rarity
	return label, RARITY_COLORS[entry.rarity] or K.Leather
end

-- Couleurs d'aperçu (capot, châssis, phares) : peinture de Config/Snowmobile.Skins, ou celles du modèle d'origine.
local function skinPaint(id: string): (Color3, Color3, Color3)
	local spec = Snowmobile.Skins[id]
	if spec == nil then
		return ORIGIN_PAINT.Red, ORIGIN_PAINT.Steel, ORIGIN_PAINT.Light
	end
	local red = if spec.Red then spec.Red.color else ORIGIN_PAINT.Red
	local steel = if spec.Steel then spec.Steel.color else ORIGIN_PAINT.Steel
	local light = if spec.Light then spec.Light.color else ORIGIN_PAINT.Light
	return red, steel, light
end

local function cardEdge(card: SkinCard): UIStroke?
	local edge = card.frame:FindFirstChild("Edge")
	return if edge and edge:IsA("UIStroke") then edge else nil
end

local function refreshSkins()
	if skinWindow == nil then
		return
	end
	local view = skinView()
	local auto = SnowmobileSkinRules.IsAuto(view)
	local activeButton: TextButton? = nil
	for _, card in skinCards do
		local state = SnowmobileSkinRules.CardState(view, card.id)
		local locked = state == "Locked"
		local active = state == "Active"
		card.frame.BackgroundColor3 = if locked then K.PaperShade else K.Paper
		local edge = cardEdge(card)
		if edge then
			edge.Color = if active then K.Brass else K.Leather
			edge.Thickness = if active then 4 else 2
		end
		card.swatch.BackgroundTransparency = if locked then 0.6 else 0
		for _, part in card.swatch:GetChildren() do
			if part:IsA("Frame") then
				part.BackgroundTransparency = if locked then 0.6 else 0
			end
		end
		card.lock.Visible = locked
		card.name.TextColor3 = if locked then K.LockedInk else K.Ink
		card.state.Text = if active
			then (if auto then S.SkinActiveAuto else S.SkinActive)
			elseif locked then S.SkinLocked
			else ""
		card.state.TextColor3 = if active then K.ForestInk else K.LockedInk
		card.button.Text = if active then S.SkinEquipped elseif locked then S.SkinLockedButton else S.SkinEquip
		card.button.BackgroundColor3 = if active
			then CarnetKit.ButtonColors.Primary
			elseif locked then CarnetKit.ButtonColors.Off
			else CarnetKit.ButtonColors.Go
		card.button.TextColor3 = if locked then K.InkSoft else K.Ink
		if active then
			activeButton = card.button
			if lastActive ~= card.id then
				-- Petite pulsation de la carte qui vient de passer en place (coupée si mouvements réduits).
				if lastActive ~= "" and not Components.reducedMotion() then
					card.scale.Scale = 1.06
					Components.tween(card.scale, 0.25, { Scale = 1 })
				end
				lastActive = card.id
			end
		end
	end
	autoButton.Text = if auto then S.SkinAutoOn else S.SkinAuto
	autoButton.BackgroundColor3 = if auto then CarnetKit.ButtonColors.Primary else CarnetKit.ButtonColors.Secondary
	for _, card in skinCards do
		card.button.NextSelectionDown = autoButton
	end
	autoButton.NextSelectionUp = activeButton or (if skinCards[1] then skinCards[1].button else nil)
	closeButton.NextSelectionUp = autoButton.NextSelectionUp
	local current = device()
	helpLabel.Text = if current == "Gamepad"
		then S.SkinHelpPad
		elseif current == "Touch" then S.SkinHelpTouch
		else S.SkinHelpKeys
end

local function setStatus(text: string, color: Color3)
	statusLabel.Text = text
	statusLabel.TextColor3 = color
end

local function refusalText(code: string?): string
	local list = S.SkinRefused :: any
	local value = if code then list[code] else nil
	return if typeof(value) == "string" then value else list.Default
end

local function onPickSkin(card: SkinCard)
	local view = skinView()
	local state = SnowmobileSkinRules.CardState(view, card.id)
	if state == "Locked" then
		Feedback.Play("Refuse", { gui = card.button })
		setStatus(refusalText("Locked"), K.RedInk)
		return
	end
	if state == "Active" and view.choice == card.id then
		Feedback.Play("UiBack")
		return
	end
	-- Choix automatique en place sur cette carte : l'équiper la fixe (un futur habillage plus rare ne la remplacera pas).
	if Components.call(controller(), "RequestSkin", card.id) == true then
		Feedback.Play("UiMove")
	end
end

local function onPickAuto()
	if SnowmobileSkinRules.IsAuto(skinView()) then
		Feedback.Play("UiBack")
		return
	end
	if Components.call(controller(), "RequestSkin", nil) == true then
		Feedback.Play("UiMove")
	end
end

local function onSkinResult(result: any)
	if skinWindow == nil or typeof(result) ~= "table" then
		return
	end
	if result.ok then
		Feedback.Play("UiConfirm")
		local item = result.item
		setStatus(
			if typeof(item) == "string" then Strings.Fill(S.SkinDone, { name = skinName(item) }) else S.SkinDoneAuto,
			K.ForestInk
		)
	else
		Feedback.Play("Refuse")
		setStatus(refusalText(result.error), K.RedInk)
	end
	-- Les attributs du serveur arrivent avec la réponse : relecture juste après.
	task.delay(0.1, refreshSkins)
end

local function makeCard(parent: Frame, index: number, id: string): SkinCard
	local frame = make("Frame", {
		Name = `Skin_{id}`,
		Position = UDim2.fromOffset(20 + (index - 1) * (CARD_W + CARD_GAP) + CARD_W / 2, ROW_Y + CARD_H / 2),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		ZIndex = 23,
	}, parent) :: Frame
	CarnetKit.Cartouche(frame, K.Leather, K.Paper)
	local scale = make("UIScale", { Name = "PulseScale", Scale = 1 }, frame) :: UIScale
	local red, steel, light = skinPaint(id)
	-- Aperçu peint : capot, bande du châssis, phare.
	local swatch = make("Frame", {
		Name = "Swatch",
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.new(1, -28, 0, 64),
		BackgroundColor3 = red,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, frame) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, swatch)
	Components.stroke(swatch, K.LeatherDark, 2, "Edge")
	local band = make("Frame", {
		Name = "Chassis",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundColor3 = steel,
		BorderSizePixel = 0,
		ZIndex = 25,
	}, swatch) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, band)
	local lamp = make("Frame", {
		Name = "Lamp",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = light,
		BorderSizePixel = 0,
		ZIndex = 25,
	}, swatch) :: Frame
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, lamp)
	local lock = Components.label(swatch, {
		Name = "Lock",
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "🔒",
		TextColor3 = K.Ink,
		Visible = false,
		ZIndex = 26,
	}, 34)
	local name = Components.label(frame, {
		Name = "SkinName",
		Position = UDim2.fromOffset(10, 82),
		Size = UDim2.new(1, -20, 0, 44),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = skinName(id),
		ZIndex = 24,
	}, 22)
	local rarityName, rarityColor = skinRarity(id)
	local dot = make("Frame", {
		Name = "RarityDot",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(16, 137),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = rarityColor,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, frame) :: Frame
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
	local rarity = Components.label(frame, {
		Name = "Rarity",
		Position = UDim2.fromOffset(32, 126),
		Size = UDim2.new(1, -42, 0, 22),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		Text = rarityName,
		ZIndex = 24,
	}, 18)
	local state = Components.label(frame, {
		Name = "State",
		Position = UDim2.fromOffset(10, 150),
		Size = UDim2.new(1, -20, 0, 24),
		FontFace = F.BodyBold,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 24,
	}, 18)
	local button = RefonteKit.Button(frame, S.SkinEquip, CarnetKit.ButtonColors.Go, {
		Name = "Equip",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 180),
		Size = UDim2.new(1, -28, 0, 44),
		ZIndex = 25,
	})
	CarnetKit.DressButton(button)
	local card: SkinCard = {
		id = id,
		frame = frame,
		scale = scale,
		swatch = swatch,
		lock = lock,
		name = name,
		rarity = rarity,
		dot = dot,
		state = state,
		button = button,
	}
	button.Activated:Connect(function()
		onPickSkin(card)
	end)
	return card
end

local function buildSkins(playerGui: Instance)
	local old = playerGui:FindFirstChild("MET_SnowmobileSkins")
	if old then
		old:Destroy()
	end
	local d = deps :: Deps
	local scaled = Components.scaledScreen(playerGui, "MET_SnowmobileSkins", SKINS_DISPLAY_ORDER, function(): number
		local pref = d.getUiScalePreference
		return if pref then pref() else 1
	end, d.uiScaleChanged)
	skinScreen = scaled
	local window = RefonteKit.Window(scaled.root, "SnowmobileSkins", Vector2.new(SKINS_W, SKINS_H), {
		onClose = function()
			Components.call(controller(), "SetSkinMenuOpen", false)
			scaled.gui.Enabled = false
		end,
		onAlt = onPickAuto, -- Triangle : le plus rare (automatique)
	})
	CarnetKit.DressWindow(window)
	window.title.Text = S.SkinsTitle
	skinWindow = window
	local body = window.body
	Components.label(body, {
		Name = "Note",
		Position = UDim2.fromOffset(20, 4),
		Size = UDim2.new(1, -40, 0, 28),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = S.SkinNote,
		ZIndex = 23,
	}, 20)
	skinCards = {}
	for index, id in Snowmobile.SkinCards do
		table.insert(skinCards, makeCard(body, index, id))
	end
	statusLabel = Components.label(body, {
		Name = "Status",
		Position = UDim2.fromOffset(20, ROW_Y + CARD_H + 8),
		Size = UDim2.new(1, -40, 0, 26),
		FontFace = F.BodyBold,
		TextColor3 = K.ForestInk,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 20)
	local footerY = ROW_Y + CARD_H + 42
	autoButton = RefonteKit.Button(body, S.SkinAuto, CarnetKit.ButtonColors.Secondary, {
		Name = "Auto",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.5, -8, 0, footerY),
		Size = UDim2.fromOffset(320, 48),
		ZIndex = 23,
	})
	CarnetKit.DressButton(autoButton)
	autoButton.Activated:Connect(onPickAuto)
	closeButton = RefonteKit.Button(body, S.SkinClose, CarnetKit.ButtonColors.Secondary, {
		Name = "Close",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.5, 8, 0, footerY),
		Size = UDim2.fromOffset(200, 48),
		ZIndex = 23,
	})
	CarnetKit.DressButton(closeButton)
	closeButton.Activated:Connect(function()
		window.close()
	end)
	autoButton.NextSelectionRight = closeButton
	closeButton.NextSelectionLeft = autoButton
	helpLabel = Components.label(body, {
		Name = "Help",
		Position = UDim2.fromOffset(20, footerY + 56),
		Size = UDim2.new(1, -40, 0, 24),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 18)
	for _, name in { PATTR.SnowmobileSkinChoice, PATTR.SnowmobileSkinActive, PATTR.SnowmobileSkinsOwned } do
		player:GetAttributeChangedSignal(name):Connect(function()
			if window.isOpen() then
				refreshSkins()
			end
		end)
	end
end

function SnowmobileUi.OpenSkins()
	local window = skinWindow
	local scaled = skinScreen
	if window == nil or scaled == nil or window.isOpen() or mode ~= "Drive" then
		return
	end
	lastActive = ""
	setStatus("", K.ForestInk)
	refreshSkins()
	Components.call(controller(), "SetSkinMenuOpen", true)
	scaled.gui.Enabled = true
	local selected: GuiObject? = nil
	local view = skinView()
	for _, card in skinCards do
		if SnowmobileSkinRules.CardState(view, card.id) == "Active" then
			selected = card.button
		end
	end
	window.open(selected or (if skinCards[1] then skinCards[1].button else nil))
	SnowmobileUi.Refresh()
end

function SnowmobileUi.IsSkinsOpen(): boolean
	local window = skinWindow
	return window ~= nil and window.isOpen()
end

function SnowmobileUi.Init(dependencies: Deps)
	if screen ~= nil or dependencies.controller == nil then
		return
	end
	if not RunService:IsClient() or player == nil then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	buildSkins(playerGui)
	Components.connect(dependencies.controller, "StateChanged", SnowmobileUi.Refresh)
	Components.connect(dependencies.controller, "SkinsRequested", SnowmobileUi.OpenSkins)
	Components.connect(dependencies.controller, "SkinResult", onSkinResult)
	Components.connect(dependencies.input, "DeviceChanged", SnowmobileUi.Refresh)
	task.spawn(function()
		while screen ~= nil do
			task.wait(TICK)
			local ok, err = pcall(SnowmobileUi.Refresh)
			if not ok then
				warn(`[SnowmobileUi] {err}`)
			end
		end
	end)
	SnowmobileUi.Refresh()
end

return SnowmobileUi
