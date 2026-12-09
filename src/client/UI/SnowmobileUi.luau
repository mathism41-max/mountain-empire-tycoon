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
--
-- API :
--   SnowmobileUi.Init(deps)     -- appelé par UI/Refonte
--   SnowmobileUi.Refresh()
--   SnowmobileUi.Mode(): string -- "None" | "Board" | "Drive" | "Passenger" (lecture, essais)

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Ride = require(Shared:WaitForChild("Types"):WaitForChild("Ride"))
local Snowmobile = require(Shared:WaitForChild("Config"):WaitForChild("Snowmobile"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local SnowmobileUiRules = require(script.Parent:WaitForChild("SnowmobileUiRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = Strings.Snowmobile
local SATTR = ClientContract.SnowmobileAttributes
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
	Components.connect(dependencies.controller, "StateChanged", SnowmobileUi.Refresh)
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
