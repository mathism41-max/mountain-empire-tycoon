--!strict
-- GroomerScreen : interface de la dameuse (phase 3) : bouton « Damer la piste » près du garage, écran de conduite (accélérateur, avancement, quitter), fondus d'entrée et de sortie, retours DEC-020 (vibration douce en avançant, « Piste damée ! »). Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI.md §5 ; GDD v1.3 §10.2 (une pression pour partir, accélérateur maintenu, Rond pour
-- quitter, « Piste damée 45 % », « +5 Neige ») ; critère 14 (retours désactivables).
--
-- Règles :
-- - Intentions seulement, par GroomerController (Lead Luau) : RequestStart(), RequestExit(), SetThrottle(held)
--   (bouton tactile « Avancer » maintenu). La manette et le clavier passent par l'Input Action System (actions
--   GroomerStart, GroomerThrottle, GroomerSteer, GroomerExit) : cet écran ne fait qu'AFFICHER les touches.
-- - État lu dans GroomerController.GetStatus() (state "" | "Boarding" | "Driving" | "Done", progress, throttle,
--   nearGarage, hasGarage, pending), relu à chaque StateChanged ; fin de passage par GroomerController.Ended.
-- - Fondu au noir court au départ (sortie du garage, avatar posé dans la cabine par le serveur) et au retour (avatar
--   reposé devant le garage). Fondu gardé avec « Réduire les mouvements » (ce n'est pas un mouvement).
-- - Lot U0-B (P3) : bouton « Damer la piste bleue » (piste de la prochaine sortie : GroomerNextSlope / GroomerNextColor)
--   et titre « Dameuse · piste bleue » pendant la conduite (GroomerSlope / GroomerColor) ; sans piste connue, textes
--   d'origine. Relu à chaque Refresh (StateChanged, boucle à 2 Hz).
-- - Vibration douce tant que la dameuse avance (Feedback « GroomRumble », réglable et désactivable) ; « GroomDone »
--   (visuel + son + vibration) quand la piste est entièrement damée.
-- - DEC-085 (dameuse améliorable, docs/ui/DAMEUSE_UI.md ; textes : UI/GroomerSheetRules) : GetStatus() donne aussi
--   cruiseReady, cruise, leg, legs. Voyant « ● Régulateur » (engagé, vert) / « ○ Régulateur » (prêt) en bas à droite
--   de l'avancement, jamais la couleur seule ; titre « Piste 2 / 5 · bleue » pendant un enchaînement ; transfert entre
--   deux pistes (état "Boarding" avec leg > 1) : « En route vers la piste suivante… » ; aides « une pression :
--   régulateur · maintenir : avancer » et « quitter (les pistes damées le restent) ». Tactile : le bouton « Avancer »
--   devient « Régulateur » / « Arrêter » (une touche brève engage ou coupe, comme R2 ; GroomerController décide).
--
-- API (branchement par le Lead Luau ; voir docs/ui/PHASE3_UI.md §6) :
--   GroomerScreen.Init(deps: Deps)
--   GroomerScreen.Refresh()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GroomGoalRules = require(script.Parent:WaitForChild("GroomGoalRules"))
local GroomerSheetRules = require(script.Parent:WaitForChild("GroomerSheetRules"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local DISPLAY_ORDER = 15
local FADE_IN, FADE_HOLD, FADE_OUT = 0.25, 0.2, 0.4

export type Deps = {
	groomer: any, -- GroomerController : GetStatus(), RequestStart(), RequestExit(), SetThrottle(held), StateChanged, Ended
	input: any?, -- InputController : GetDevice(), GetLabel(name, device), GetKeyImage(name), DeviceChanged
	build: any?, -- BuildController : GetStatus() (mode), IsPaused() (menu, cinématique)
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?, -- MenuController.UiScaleChanged : suivre la taille d'interface en cours de partie
}

local GroomerScreen = {}

local player = Players.LocalPlayer
local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local prompt: TextButton? = nil
local promptHint: Components.KeyHint? = nil
local promptStroke: UIStroke? = nil
local nightUpgrade: TextLabel? = nil -- QA m1 : « Améliorer la dameuse : de jour (dans N min) », la nuit
local drive: Frame? = nil
local progressFill: Frame? = nil
local progressText: TextLabel? = nil
local driveStatus: TextLabel? = nil
local driveTitle: TextLabel? = nil
local cruiseLamp: TextLabel? = nil -- DEC-085 : voyant du régulateur
local hints: TextLabel? = nil
local touchThrottle: TextButton? = nil
local touchExit: TextButton? = nil
local fade: Frame? = nil
local lastState = ""
local fadeToken = 0

local function call(object: any, name: string, ...: any): any
	if typeof(object) ~= "table" or typeof(object[name]) ~= "function" then
		return nil
	end
	local ok, result = pcall(object[name], ...)
	return if ok then result else nil
end

local function status(): any
	local value = call(deps and deps.groomer, "GetStatus")
	return if typeof(value) == "table" then value else nil
end

local function device(): string
	local value = call(deps and deps.input, "GetDevice")
	return if typeof(value) == "string" then value else "KeyboardMouse"
end

local function keyLabel(action: string, current: string): string?
	local value = call(deps and deps.input, "GetLabel", action, current)
	return if typeof(value) == "string" and value ~= "?" then value else nil
end

-- Fondu au noir court (sortie du garage, retour).
local function playFade()
	local frame = fade
	if frame == nil then
		return
	end
	fadeToken += 1
	local token = fadeToken
	frame.Visible = true
	frame.BackgroundTransparency = 1
	local fadeIn = TweenService:Create(frame, TweenInfo.new(FADE_IN), { BackgroundTransparency = 0 })
	fadeIn:Play()
	task.delay(FADE_IN + FADE_HOLD, function()
		if token ~= fadeToken then
			return
		end
		local fadeOut = TweenService:Create(frame, TweenInfo.new(FADE_OUT), { BackgroundTransparency = 1 })
		fadeOut:Play()
		task.delay(FADE_OUT, function()
			if token == fadeToken then
				frame.Visible = false
			end
		end)
	end)
end

local function driveHints(current: string, info: any): string
	if current == "Touch" then
		return ""
	end
	local cruiseReady = info ~= nil and info.cruiseReady == true
	local legs = if info and typeof(info.legs) == "number" then info.legs else 0
	local parts: { string } = {}
	local throttle = keyLabel("GroomerThrottle", current)
	if throttle then
		table.insert(parts, `{throttle} : {GroomerSheetRules.ThrottleHint(cruiseReady)}`)
	end
	local steer = keyLabel("GroomerSteer", current)
	if steer then
		table.insert(parts, `{steer} : {Strings.Groomer.Steer}`)
	end
	local exit = keyLabel("GroomerExit", current)
	if exit then
		table.insert(parts, `{exit} : {GroomerSheetRules.ExitHint(legs)}`)
	end
	return table.concat(parts, "  ·  ")
end

-- Lot U0-B (P3) : couleur de la piste en mots (« bleue »), conduite (GroomerSlope / GroomerColor) ou prochaine sortie
-- (GroomerNextSlope / GroomerNextColor) ; nil si le serveur n'en donne pas.
local function slopeColorWord(driving: boolean): string?
	local color = GroomGoalRules.SlopeColor(
		driving,
		player:GetAttribute("GroomerSlope"),
		player:GetAttribute("GroomerColor"),
		player:GetAttribute("GroomerNextSlope"),
		player:GetAttribute("GroomerNextColor")
	)
	if color == nil then
		return nil
	end
	local word = (Strings.Difficulty :: any)[color]
	return if typeof(word) == "string" then word else nil
end

-- « Damer la piste bleue » (piste de la prochaine sortie), sinon « Damer la piste ».
local function startText(): string
	local word = slopeColorWord(false)
	return if word then Strings.Fill(Strings.Groomer.StartSlope, { color = word }) else Strings.Groomer.Start
end

function GroomerScreen.Refresh()
	local gui = screen
	if gui == nil then
		return
	end
	local info = status()
	local state = if info and typeof(info.state) == "string" then info.state else ""
	local current = device()
	local paused = call(deps and deps.build, "IsPaused") == true
	local buildStatus = call(deps and deps.build, "GetStatus")
	local building = typeof(buildStatus) == "table" and buildStatus.mode == "Build"
	local loaded = player:GetAttribute("DataState") == "Loaded"

	-- Fondu à chaque entrée dans la cabine et à chaque retour à pied.
	if (state == "") ~= (lastState == "") then
		playFade()
	end
	lastState = state

	-- Bouton « Damer la piste » : à pied, devant son garage, hors construction et hors menu.
	-- Test PS5 du 2026-12-10 : Carré ne fait plus sortir la dameuse (InputActions, GroomerStart sans manette, Lead) ;
	-- à la manette, Carré revient à « Améliorer » le garage ; QA S2 (2026-12-10) : l'invite reste, SANS touche ni
	-- clic, et dit où damer (« Damer la piste : Ma station, onglet Station »).
	local button, hint = prompt, promptHint
	local nearPrompt = loaded
		and info ~= nil
		and state == ""
		and info.nearGarage == true
		and not building
		and not paused
		and info.pending ~= true
	local padInfo = nearPrompt and current == "Gamepad"
	local showPrompt = nearPrompt and current ~= "Gamepad"
	if button and hint and padInfo then
		button.Visible = true
		button.AutoButtonColor = false
		hint.text.TextColor3 = C.Snow
		if promptStroke then
			promptStroke.Color = C.Lantern
		end
		local nightIn = RefonteView.NightIn()
		Components.setKeyHint(
			hint,
			nil,
			if nightIn
				then Strings.Fill(Strings.Groomer.WaitNight, { minutes = nightIn })
				else Strings.Groomer.StartFromBoard
		)
	elseif button and hint then
		button.Visible = showPrompt
		-- Le jour : bouton grisé « Damer : nuit dans N min » (la dameuse ne sort que la nuit ; le serveur refuse
		-- « Daytime » et GroomerController affiche la phrase complète si le joueur appuie quand même).
		local nightIn = if showPrompt then RefonteView.NightIn() else nil
		button.AutoButtonColor = nightIn == nil
		hint.text.TextColor3 = if nightIn then C.Frost else C.Snow
		if promptStroke then
			promptStroke.Color = if nightIn then C.Locked else C.Lantern
		end
		if nightIn then
			Components.setKeyHint(hint, nil, Strings.Fill(Strings.Groomer.WaitNight, { minutes = nightIn }))
		elseif showPrompt then
			local image = if current == "Gamepad" then call(deps and deps.input, "GetKeyImage", "GroomerStart") else nil
			local label = if current ~= "Touch" then keyLabel("GroomerStart", current) else nil
			local text = if typeof(image) == "string" and image ~= ""
				then startText()
				elseif label then `{label} : {startText()}`
				else startText()
			Components.setKeyHint(hint, if typeof(image) == "string" then image else nil, text)
		end
	end
	-- QA m1 : la nuit, « Améliorer » du garage laisse Carré à « Damer la piste » (UI/UpgradePanel) ; une ligne grisée,
	-- sans touche ni clic, dit quand il revient. Cycle inconnu : rien (le panneau du garage reste proposé).
	local upgradeLine = nightUpgrade
	if upgradeLine then
		local text = if showPrompt then GroomerSheetRules.NightUpgradeLine(RefonteView.DayIn()) else nil
		upgradeLine.Visible = text ~= nil
		upgradeLine.Text = text or ""
	end

	-- Écran de conduite.
	local driving = state ~= "" and not paused
	local panel = drive
	if panel then
		panel.Visible = driving
	end
	local progress = if info and typeof(info.progress) == "number" then math.clamp(info.progress, 0, 1) else 0
	local fill = progressFill
	if fill then
		fill.Size = UDim2.fromScale(progress, 1)
		fill.BackgroundColor3 = if progress >= 1 then C.Gold else C.Glacier
	end
	if progressText then
		progressText.Text = Strings.GroomerProgress(progress)
	end
	-- DEC-085 : « Piste 2 / 5 · bleue » pendant un enchaînement (leg / legs), sinon « Dameuse · piste bleue ».
	local leg = if info and typeof(info.leg) == "number" then info.leg else 0
	local legs = if info and typeof(info.legs) == "number" then info.legs else 0
	if driveTitle then
		local word = if driving then slopeColorWord(true) else nil
		driveTitle.Text = GroomerSheetRules.DriveTitle(leg, legs, word)
	end
	-- DEC-085 : voyant du régulateur (● engagé, vert ; ○ prêt, givre), absent sans la pastille Confort 1.
	local lampText, lampOn = GroomerSheetRules.CruiseLamp(info)
	local lamp = cruiseLamp
	if lamp then
		lamp.Visible = lampText ~= nil
		lamp.Text = lampText or ""
		lamp.TextColor3 = if lampOn then C.NightDeep else C.Frost
		lamp.BackgroundColor3 = if lampOn then C.Pine else C.NightDeep
	end
	if driveStatus then
		local key = if current == "Touch" then Strings.Groomer.TouchKey else keyLabel("GroomerThrottle", current)
		driveStatus.Text = GroomerSheetRules.DriveStatus(info, key)
		driveStatus.Size = if lampText then UDim2.new(1, -176, 0, 28) else UDim2.new(1, 0, 0, 28)
	end
	if hints then
		hints.Text = driveHints(current, info)
		hints.Visible = driving and current ~= "Touch"
	end
	local touch = driving and current == "Touch"
	if touchThrottle then
		touchThrottle.Visible = touch and state == "Driving"
		touchThrottle.Text = GroomerSheetRules.TouchThrottleText(
			info ~= nil and info.cruiseReady == true,
			info ~= nil and info.cruise == true
		)
	end
	if touchExit then
		touchExit.Visible = touch
	end
	gui.gui.Enabled = showPrompt or driving or (fade ~= nil and (fade :: Frame).Visible)
end

-- ===== Construction =====

local function bigButton(parent: Instance, name: string, text: string, props: { [string]: any }): TextButton
	local button = Components.make("TextButton", {
		Name = name,
		Text = text,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextSize = Theme.TextSizes.Subtitle,
		AutoButtonColor = true,
		Selectable = false,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		Visible = false,
	}, parent) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	Components.corner(button, 0.25)
	Components.stroke(button, C.Lantern, 2)
	return button
end

local function build(playerGui: Instance, preference: () -> number)
	local changed = if deps then (deps :: any).uiScaleChanged else nil
	local scaled = Components.scaledScreen(playerGui, "MET_Groomer", DISPLAY_ORDER, preference, changed)
	screen = scaled
	local root = scaled.root

	-- Bouton « Damer la piste » (au-dessus de l'aide d'exploration du HUD).
	local button = Components.make("TextButton", {
		Name = "GroomPrompt",
		Text = "",
		AutoButtonColor = true,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.fromOffset(420, 56),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		Visible = false,
	}, root) :: TextButton
	Components.corner(button, 0.25)
	promptStroke = Components.stroke(button, C.Lantern, 3)
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, button)
	promptHint = Components.keyHint(button, { Size = UDim2.fromScale(1, 1) }, 28)
	local hint = promptHint :: Components.KeyHint
	hint.text.FontFace = Theme.Fonts.Bold
	button.Activated:Connect(function()
		call(deps and deps.groomer, "RequestStart")
		GroomerScreen.Refresh()
	end)
	prompt = button

	-- QA m1 : ligne grisée à DROITE du bouton (au-dessus : l'invite des vestiges, -176 ; dessous : l'invite du HUD).
	-- 210 + 12 + 340 = 562 < 640 (moitié de la référence 1280) : reste dans l'écran. Un TextLabel : ne prend ni Carré
	-- ni le clic.
	local upgradeLine = Components.label(root, {
		Name = "NightUpgrade",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0.5, 222, 1, -138),
		Size = UDim2.fromOffset(340, 52),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = Components.panelTransparency(),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Left,
		Visible = false,
	}, 20)
	Components.corner(upgradeLine, 0.2)
	Components.stroke(upgradeLine, C.Locked, 2)
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, upgradeLine)
	nightUpgrade = upgradeLine

	-- Écran de conduite : avancement en haut, aides en bas.
	local panel = Components.make("Frame", {
		Name = "Drive",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
	}, root) :: Frame
	drive = panel
	local top = Components.make("Frame", {
		Name = "Progress",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 24),
		Size = UDim2.fromOffset(560, 116),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
	}, panel) :: Frame
	Components.corner(top, 0.12)
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0, 18),
		PaddingRight = UDim.new(0, 18),
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
	}, top)
	driveTitle = Components.make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		Size = UDim2.new(0.5, 0, 0, 32), -- lot U0-B : « Dameuse · piste bleue »
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Frost,
		TextSize = Theme.TextSizes.Body,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = Strings.Groomer.Title,
	}, top)
	progressText = Components.make("TextLabel", {
		Name = "Percent",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0.5, 0, 0, 32),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextSize = Theme.TextSizes.Subtitle,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
	}, top)
	local track = Components.make("Frame", {
		Name = "Track",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundColor3 = C.NightDeep,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, top) :: Frame
	Components.corner(track, 0.5)
	progressFill = Components.make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Glacier,
		BorderSizePixel = 0,
	}, track)
	Components.corner(progressFill :: Frame, 0.5)
	driveStatus = Components.make("TextLabel", {
		Name = "Status",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 68),
		Size = UDim2.new(1, 0, 0, 28),
		FontFace = Theme.Fonts.Medium,
		TextColor3 = C.Lantern,
		TextSize = Theme.TextSizes.Small,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	}, top)
	-- DEC-085 : voyant du régulateur, à droite de la ligne d'état.
	local lamp = Components.make("TextLabel", {
		Name = "CruiseLamp",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 66),
		Size = UDim2.fromOffset(164, 30),
		BackgroundColor3 = C.NightDeep,
		BorderSizePixel = 0,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Frost,
		TextSize = Theme.TextSizes.Small,
		Text = "",
		Visible = false,
	}, top) :: TextLabel
	Components.corner(lamp, 0.5)
	Components.stroke(lamp, C.Pine, 2)
	cruiseLamp = lamp
	hints = Components.make("TextLabel", {
		Name = "Hints",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(900, 48),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		FontFace = Theme.Fonts.Medium,
		TextColor3 = C.Snow,
		TextSize = Theme.TextSizes.Body,
		TextWrapped = true,
		Text = "",
	}, panel)
	Components.corner(hints :: TextLabel, 0.25)

	-- Tactile : « Avancer » maintenu (bas droite), « Quitter » (haut droite).
	local throttle = bigButton(panel, "TouchThrottle", Strings.Groomer.TouchThrottle, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -40, 1, -60),
		Size = UDim2.fromOffset(200, 120),
	})
	throttle.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			call(deps and deps.groomer, "SetThrottle", true)
		end
	end)
	throttle.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			call(deps and deps.groomer, "SetThrottle", false)
		end
	end)
	touchThrottle = throttle
	local exit = bigButton(panel, "TouchExit", Strings.Groomer.TouchExit, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -40, 0, 24),
		Size = UDim2.fromOffset(160, 64),
	})
	exit.Activated:Connect(function()
		call(deps and deps.groomer, "RequestExit")
	end)
	touchExit = exit

	-- Fondu plein écran (au-dessus de tout le reste de cet écran).
	fade = Components.make("Frame", {
		Name = "Fade",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(-0.5, -0.5),
		Size = UDim2.fromScale(2, 2),
		ZIndex = 10,
		Visible = false,
	}, root)
end

local function connect(target: any, name: string, callback: (...any) -> ())
	if typeof(target) ~= "table" then
		return
	end
	local event = target[name]
	if typeof(event) == "table" or typeof(event) == "RBXScriptSignal" then
		pcall(function()
			event:Connect(callback)
		end)
	end
end

function GroomerScreen.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local preference = dependencies.getUiScalePreference or function(): number
		return 1
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui, preference)
	connect(dependencies.groomer, "StateChanged", GroomerScreen.Refresh)
	connect(dependencies.build, "StateChanged", GroomerScreen.Refresh)
	connect(dependencies.input, "DeviceChanged", GroomerScreen.Refresh)
	connect(dependencies.groomer, "Ended", function(result: any)
		if typeof(result) == "table" and result.completed == true then
			local character = player.Character
			local rootPart = if character then character:FindFirstChild("HumanoidRootPart") else nil
			Feedback.Play("GroomDone", {
				worldPosition = if rootPart and rootPart:IsA("BasePart") then rootPart.Position else nil,
				text = Strings.Feedback.SnowGain,
			})
		end
		GroomerScreen.Refresh()
	end)
	player:GetAttributeChangedSignal("DataState"):Connect(GroomerScreen.Refresh)
	-- Vibration douce tant que la dameuse avance (cadence bornée par le cooldown de GroomRumble).
	RunService.Heartbeat:Connect(function()
		local info = status()
		if info and info.state == "Driving" and info.throttle == true then
			Feedback.Play("GroomRumble")
		end
	end)
	-- Fin du fondu : relire l'état (l'écran se désactive quand plus rien n'est visible).
	task.spawn(function()
		while screen ~= nil do
			task.wait(0.5)
			GroomerScreen.Refresh()
		end
	end)
	GroomerScreen.Refresh()
end

return GroomerScreen
