--!strict
-- PackCelebration : mise en scène de l'achat du pack « Pionnier » (DEC-107) : Steve accueille le joueur, pluie de pièces sur le solde, confettis, son de victoire, la motoneige « Pionnier » annoncée. Passable, respecte « Réduire les mouvements ». Propriétaire : ui-ux.
-- Vue PURE : aucun Remote, aucune donnée lue (l'argent est déjà versé par le serveur : le solde du HUD défile seul).
-- Règles pures : UI/PackCelebrationRules (tests/unit/LaunchShopUi.spec). Textes : Strings.PackCelebration (réplique
-- de Steve PROVISOIRE, à relire par narrative-designer).
--
-- Déroulé (≈ 3 s d'animation, puis la carte reste jusqu'à « Super ! », au plus 12 s) :
--   0,0 s  voile de cuir, fanfare courte (JoyFanfare), double vibration (réglages du joueur respectés)
--   0,1 s  carte du carnet : Steve (médaillon à son initiale), « Bienvenue, pionnier ! », sa réplique ; elle monte
--          de 40 px et grandit de 0,92 à 1 (0,45 s, courbe signature Quint Out)
--   0,3 s  confettis de papier (48 au plus, une seule boucle Heartbeat, ≈ 3 s)
--   0,5 s  pluie de 16 pièces d'or sur la plaque d'argent du HUD (petit tintement une pièce sur deux, qui monte)
--   1,1 s  ticket de la motoneige « Pionnier » (rouge et bois) qui glisse en place, traînée de flocons dorés
-- Passer : Croix, Rond, Entrée, Espace, Retour arrière, clic ou toucher sur « Super ! » ou « Passer ». Tout est
-- détruit à la fin ; la sélection manette revient à ce qu'elle était.
-- Mode calme (Réduire les mouvements de Roblox, ou Confort du joueur, UI/Motion.IsCalm) : ni confettis, ni pluie, ni
-- glissement ; la carte apparaît en place ; le son reste.
--
-- API :
--   PackCelebration.Play(): ()            -- ne bloque pas ; ignoré si une célébration est déjà en cours
--   PackCelebration.IsPlaying(): boolean  -- le Lead peut geler les entrées de jeu pendant ce temps
--   PackCelebration.Finished : Signal<()>
--   PackCelebration.Init(deps?)           -- facultatif : { getUiScalePreference?, uiScaleChanged? }
-- Conseil au Lead : fermer la boutique (RobuxShopView.Hide) avant Play, pour que la plaque d'argent soit visible.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Signal = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Signal"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PackCelebrationRules = require(script.Parent:WaitForChild("PackCelebrationRules"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local F = CarnetTheme.Fonts
local P = Strings.PackCelebration
local make = Components.make

local DISPLAY_ORDER = 30 -- au-dessus des fenêtres (18 à 20) et des retours d'achat (16)
local CARD = Vector2.new(660, 400)
local PIONEER_RED = Color3.fromHex("B0322A")
local PIONEER_WOOD = Color3.fromHex("8A5A32")
local CONFETTI_COLORS = {
	K.Gold,
	PIONEER_RED,
	K.PaperLight,
	K.LevelFillLight,
	Color3.fromHex("A9CFF0"),
}
local BIG_PULSES = {
	{ motor = "Large", intensity = 0.45, ms = 80, gapMs = 60 },
	{ motor = "Large", intensity = 0.7, ms = 160 },
}

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local PackCelebration = {}
PackCelebration.Finished = Signal.new() :: Signal.Signal<()>

local player = Players.LocalPlayer
local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local playing = false
local finish: (() -> ())? = nil

-- ===== Cible des pièces : la plaque d'argent du HUD =====

local function balanceTarget(root: Frame): Vector2?
	local balance = RefonteHud.BalanceGui()
	if balance == nil then
		-- Repli (module chargé deux fois, par exemple depuis la barre de commandes) : la plaque « Money » du carnet.
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		local sheet = if playerGui then playerGui:FindFirstChild("MET_CarnetHud") else nil
		local found = if sheet then sheet:FindFirstChild("Money", true) else nil
		balance = if found and found:IsA("GuiObject") then found else nil
	end
	if balance == nil or not balance.Visible or balance.AbsoluteSize.X <= 0 then
		return nil
	end
	local gui = balance:FindFirstAncestorOfClass("ScreenGui")
	if gui and not gui.Enabled then
		return nil
	end
	local scale = if screen then (screen :: Components.ScaledScreen).scale.Scale else 1
	local center = balance.AbsolutePosition + balance.AbsoluteSize / 2
	return Motion.ToLocal(center, root.AbsolutePosition, scale)
end

-- ===== Pièces de la carte =====

-- Médaillon de Steve : disque de cuir, anneau de laiton, initiale manuscrite (aucun portrait dessiné pour l'instant).
local function steveMedallion(parent: Instance): Frame
	local disc = make("Frame", {
		Name = "Steve",
		Position = UDim2.fromOffset(34, 92),
		Size = UDim2.fromOffset(104, 104),
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		ZIndex = 33,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, disc)
	make("UIGradient", { Color = ColorSequence.new(K.LeatherLight, K.LeatherDark), Rotation = 90 }, disc)
	Components.stroke(disc, K.Brass, 4, "Ring")
	MenuKit.Text(disc, {
		Name = "Initial",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextSize = 64,
		TextColor3 = K.Stitch,
		Text = string.sub(P.Speaker, 1, 1),
		ZIndex = 34,
	})
	MenuKit.Text(disc, {
		Name = "Name",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 6),
		Size = UDim2.fromOffset(120, 26),
		FontFace = F.Hand,
		TextSize = 22,
		TextColor3 = K.InkSoft,
		Text = P.Speaker,
		ZIndex = 34,
	})
	return disc
end

-- Ticket de la motoneige : bandes rouge et bois, texte à l'encre, flocons dorés derrière.
local function snowmobileTicket(parent: Instance): Frame
	local ticket = make("Frame", {
		Name = "Snowmobile",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 250),
		Size = UDim2.new(1, -80, 0, 62),
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		Rotation = -1.5,
		ZIndex = 33,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, ticket)
	MenuKit.Dashed(ticket, K.Leather, 2, 0.35)
	for index, color in { PIONEER_RED, PIONEER_WOOD, PIONEER_RED } do
		make("Frame", {
			Name = `Stripe{index}`,
			Position = UDim2.fromOffset(14 + (index - 1) * 14, 10),
			Size = UDim2.new(0, 10, 1, -20),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 34,
		}, ticket)
	end
	local label = MenuKit.Text(ticket, {
		Name = "Text",
		Position = UDim2.fromOffset(68, 0),
		Size = UDim2.new(1, -84, 1, 0),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = P.Snowmobile,
		ZIndex = 34,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 28 }, label)
	return ticket
end

-- Flocons dorés laissés par la motoneige qui arrive (5 points qui s'effacent).
local function goldenTrail(card: Frame, ticket: Frame)
	for index = 1, 5 do
		local dot = make("Frame", {
			Name = "Flake",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, 40 + index * 26, 0, 281 + (if index % 2 == 0 then -8 else 8)),
			Size = UDim2.fromOffset(9, 9),
			Rotation = 45,
			BackgroundColor3 = K.Gold,
			BorderSizePixel = 0,
			ZIndex = 33,
		}, card) :: Frame
		TweenService:Create(
			dot,
			TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.08 * index),
			{ BackgroundTransparency = 1, Size = UDim2.fromOffset(2, 2) }
		):Play()
	end
	local base = ticket.Position
	ticket.Position = base + UDim2.fromOffset(420, 0)
	TweenService:Create(
		ticket,
		TweenInfo.new(MenuKit.Motion.Reveal, MenuKit.Motion.In, Enum.EasingDirection.Out),
		{ Position = base }
	):Play()
end

-- ===== Confettis =====

local function confetti(root: Frame, count: number): () -> ()
	local layer = make("Frame", {
		Name = "Confetti",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 40,
	}, root) :: Frame
	local pieces = PackCelebrationRules.Confetti(count)
	local frames: { Frame } = {}
	for index, piece in pieces do
		frames[index] = make("Frame", {
			Name = "Piece",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(piece.x, -0.05),
			Size = if piece.wide then UDim2.fromOffset(14, 8) else UDim2.fromOffset(6, 14),
			BackgroundColor3 = CONFETTI_COLORS[piece.color] or K.Gold,
			BorderSizePixel = 0,
			ZIndex = 40,
		}, layer) :: Frame
	end
	local started = os.clock()
	local step: RBXScriptConnection? = nil
	local function stop()
		if step then
			step:Disconnect()
			step = nil
		end
		layer:Destroy()
	end
	step = RunService.Heartbeat:Connect(function()
		local t = os.clock() - started
		if t > PackCelebrationRules.ConfettiSeconds then
			stop()
			return
		end
		for index, piece in pieces do
			local x, y, rotation = PackCelebrationRules.PieceAt(piece, t)
			local frame = frames[index]
			frame.Position = UDim2.fromScale(x, y)
			frame.Rotation = rotation
		end
	end)
	return stop
end

-- ===== Pluie de pièces =====

local function coinRain(root: Frame, count: number)
	local target = balanceTarget(root)
	local area = root.AbsoluteSize / (if screen then (screen :: Components.ScaledScreen).scale.Scale else 1)
	local goal = target or Vector2.new(area.X / 2, 40)
	for index = 1, count do
		task.delay(PackCelebrationRules.CoinDelay(index, count), function()
			if not playing or root.Parent == nil then
				return
			end
			local from = Vector2.new(area.X * (0.2 + 0.6 * ((index * 37) % 100) / 100), -30)
			local coin = Icons.Make(root, "Coin", {
				Name = "RainCoin",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(from.X, from.Y),
				Size = UDim2.fromOffset(34, 34),
				ZIndex = 41,
			})
			Motion.FlyTo(coin, from, goal, {
				duration = 0.55,
				arc = 50,
				shrink = 0.6,
				onArrive = function()
					coin:Destroy()
					local pitch = PackCelebrationRules.CoinPitch(index)
					if pitch then
						Feedback.PlayTone("Coin", 0.35, pitch, "Interface")
					end
				end,
			})
		end)
	end
	task.delay(PackCelebrationRules.RainSeconds + 0.6, function()
		local balance = RefonteHud.BalanceGui()
		if playing and balance then
			Feedback.Play("HudPop", { gui = balance })
		end
	end)
end

-- ===== Lecture =====

local function ensureScreen(): Components.ScaledScreen
	if screen then
		return screen :: Components.ScaledScreen
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_PackCelebration",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = scaled
	return scaled
end

function PackCelebration.Init(dependencies: Deps?)
	deps = dependencies or {}
end

function PackCelebration.IsPlaying(): boolean
	return playing
end

function PackCelebration.Play()
	if playing then
		return
	end
	playing = true
	local scaled = ensureScreen()
	scaled.gui.Enabled = true
	local root = scaled.root
	local plan = PackCelebrationRules.Plan(Motion.IsCalm())
	local previousSelection = GuiService.SelectedObject

	local stage = make("Frame", {
		Name = "Celebration",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 30,
	}, root) :: Frame
	local veil = make("Frame", {
		Name = "Veil",
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(-0.5, -0.5),
		Size = UDim2.fromScale(2, 2),
		ZIndex = 30,
	}, stage) :: Frame
	veil:SetAttribute(Components.BlocksPointer, true)
	Components.tween(veil, 0.25, { BackgroundTransparency = 0.5 })

	-- Carte du carnet.
	local card = make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 32,
	}, stage) :: Frame
	card:SetAttribute(Components.BlocksPointer, true)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, card)
	make("UIGradient", { Color = ColorSequence.new(K.PaperLight, K.Paper), Rotation = 90 }, card)
	Components.stroke(card, K.Leather, 4, "Leather")
	local title = MenuKit.Text(card, {
		Name = "Title",
		Position = UDim2.fromOffset(34, 18),
		Size = UDim2.new(1, -68, 0, 64),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.GoldInk,
		Text = P.Title,
		ZIndex = 33,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 56 }, title)
	steveMedallion(card)
	local line = MenuKit.Text(card, {
		Name = "Line",
		Position = UDim2.fromOffset(160, 96),
		Size = UDim2.new(1, -194, 0, 64),
		FontFace = F.Body,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = `« {P.Line} »`,
		ZIndex = 33,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 26 }, line)
	local items = MenuKit.Text(card, {
		Name = "Items",
		Position = UDim2.fromOffset(160, 166),
		Size = UDim2.new(1, -194, 0, 70),
		FontFace = F.Hand,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = table.concat(P.Items, "\n"),
		ZIndex = 33,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 22 }, items)
	local ticket = snowmobileTicket(card)
	local okButton = make("TextButton", {
		Name = "Continue",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -18),
		Size = UDim2.fromOffset(240, 58),
		AutoButtonColor = false,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		Selectable = true,
		FontFace = F.Hand,
		TextSize = 32,
		TextColor3 = K.Ink,
		Text = P.Continue,
		ZIndex = 34,
	}, card) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, okButton)
	make("UIGradient", { Color = ColorSequence.new(K.BrassLight, K.Brass), Rotation = 90 }, okButton)
	Components.stroke(okButton, K.BrassDark, 2, "Edge")
	okButton.SelectionImageObject = MenuKit.SelectionImage()
	MenuKit.Interactive(okButton)
	-- « Passer » en haut à droite de l'écran, avec la touche Rond à la manette.
	local skip = make("TextButton", {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -70, 0, 40),
		Size = UDim2.fromOffset(150, 46),
		AutoButtonColor = false,
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Selectable = false,
		FontFace = F.BodyBold,
		TextSize = 22,
		TextColor3 = K.Stitch,
		Text = P.Skip,
		ZIndex = 42,
	}, stage) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, skip)
	Components.stroke(skip, K.Brass, 2, "Edge")

	-- Entrée de la carte (courbe signature) ; rien en mode calme.
	if plan.rise then
		local scale = make("UIScale", { Scale = 0.92 }, card) :: UIScale
		card.Position = UDim2.new(0.5, 0, 0.52, 40)
		TweenService:Create(
			card,
			TweenInfo.new(MenuKit.Motion.Reveal, MenuKit.Motion.In, Enum.EasingDirection.Out, 0, false, 0.1),
			{ Position = UDim2.fromScale(0.5, 0.52) }
		):Play()
		TweenService:Create(
			scale,
			TweenInfo.new(MenuKit.Motion.Reveal, MenuKit.Motion.In, Enum.EasingDirection.Out, 0, false, 0.1),
			{ Scale = 1 }
		):Play()
	end
	Feedback.PlayTone("JoyFanfare", 0.8, 1.05, "Effects")
	Feedback.PlayPulses(BIG_PULSES, 1)
	if MenuKit.Device(nil) == "Gamepad" then
		GuiService.SelectedObject = okButton
	end

	local stopConfetti: (() -> ())? = nil
	local inputConnection: RBXScriptConnection? = nil
	local done = false
	local function close()
		if done then
			return
		end
		done = true
		playing = false
		finish = nil
		if inputConnection then
			inputConnection:Disconnect()
		end
		if stopConfetti then
			stopConfetti()
		end
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(stage) then
			GuiService.SelectedObject = if previousSelection and previousSelection.Parent
				then previousSelection
				else nil
		end
		stage:Destroy()
		scaled.gui.Enabled = false
		Feedback.Play("UiClose")
		PackCelebration.Finished:Fire()
	end
	finish = close
	okButton.Activated:Connect(close)
	skip.Activated:Connect(close)
	-- Un court délai avant d'accepter une touche : la pression qui a validé l'achat ne passe pas la célébration.
	task.delay(0.4, function()
		if done then
			return
		end
		inputConnection = UserInputService.InputBegan:Connect(function(input: InputObject)
			if PackCelebrationRules.IsSkipKey(input.KeyCode.Name) then
				close()
			end
		end)
	end)

	if plan.confetti > 0 then
		task.delay(0.3, function()
			if not done then
				stopConfetti = confetti(root, plan.confetti)
			end
		end)
	end
	if plan.coins > 0 then
		task.delay(0.5, function()
			if not done then
				coinRain(root, plan.coins)
			end
		end)
	end
	if plan.trail then
		ticket.Visible = false
		task.delay(1.1, function()
			if not done then
				ticket.Visible = true
				goldenTrail(card, ticket)
				Feedback.Play("BoostOn", { gui = ticket })
			end
		end)
	end
	task.delay(plan.autoClose, close)
end

-- Arrête une célébration en cours (cinématique qui démarre, téléportation) ; sans effet sinon.
function PackCelebration.Stop()
	local current = finish
	if current then
		current()
	end
end

return PackCelebration
