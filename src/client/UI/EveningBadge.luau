--!strict
-- EveningBadge : petit bandeau des soirs orangés et violets (DEC-105, docs/design/SOIREES.md §2 et §6.8) : icône du couchant, « Soir violet · 2:41 », bonus actifs (clients, pourboires, chance des coffres), sous les plaques Niveau et Réputation en haut à droite. Propriétaire : ui-ux.
-- Règles pures : UI/EveningBadgeRules (tests/unit/QuestBook.spec). Valeurs des bonus : Config/Evenings.
-- Source : attributs de Workspace (Types/ClientContract.WorldAttributes) Evening ("Orange" | "Purple" | ""), EveningEnds
-- (os.time() serveur de la fin), EveningAnnounce (soir violet dans moins d'une minute). Absents drapeau éteint :
-- rien ne s'affiche. Affichage seulement : aucune Remote, aucun calcul de bonus.
-- Règles :
-- - Discret : rien de sélectionnable, aucune entrée captée ; DisplayOrder 8 (au-dessus du HUD, sous les fenêtres) ;
--   caché quand le HUD l'est (fenêtre, cinématique : RefonteHud.RightPlatesBottom rend nil) et pendant SetSuppressed.
-- - Jamais la couleur seule : le nom du soir est écrit ; pastille orangée ou violette + icône du couchant.
-- - Monde vivant (DEC-103, skill motion-design « Premium calme ») : entrée en glissant de la droite (0,3 s, Quint Out),
--   sortie 0,2 s ; la pastille luit doucement (halo qui respire, 2 s). Réduire les mouvements / Confort : apparition
--   sans glissement, halo fixe. Début du soir : petit rebond muet (Feedback HudPop) ; seul le soir violet a un message.
-- - Messages (file UI/Notices) : « Le ciel rosit… » à l'annonce du soir violet, « Soir violet ! … » à son début ; le soir
--   orangé (chaque cycle) n'a que le bandeau.
-- - Minuteur 2 Hz seulement pendant un soir (aucune boucle par image, rien hors soir).
--
-- API (UI/Refonte) :
--   EveningBadge.Init(deps)        -- { getUiScalePreference?, uiScaleChanged?, slot?: () -> { right, bottom }? }
--   EveningBadge.SetSuppressed(on) -- cinématique : bandeau caché, revient après
--   EveningBadge.Bottom(): number? -- bas du bandeau à l'écran (minuteurs des potions dessous), nil si caché
--   EveningBadge.Gui(): GuiObject? -- le bandeau (évité par UI/PhoneNotice)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Evenings = require(Shared:WaitForChild("Config"):WaitForChild("Evenings"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local EveningBadgeRules = require(script.Parent:WaitForChild("EveningBadgeRules"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local E = Strings.Evening
local WATTR = ClientContract.WorldAttributes
local make = Components.make

local DISPLAY_ORDER = 8 -- comme UI/SaveBanner : au-dessus du HUD (7), sous les annonces (9) et les fenêtres (12+)
local GAP = 8 -- écart sous les plaques (pixels de référence)
local SLIDE = 40
local TICK = 0.5
local DISC = 34
local TINTS: { [string]: Color3 } = {
	Orange = Color3.fromRGB(236, 146, 64),
	Purple = Color3.fromRGB(146, 98, 206),
}
local ENTER = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local LEAVE = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local BREATHE = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

export type Slot = { right: number, bottom: number }
export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	slot: (() -> Slot?)?, -- RefonteHud.RightPlatesBottom (pixels écran, repère de AbsolutePosition)
}

local EveningBadge = {}

local deps: Deps = {}
local built = false
local screen: Components.ScaledScreen? = nil
local holder: Frame -- position (coin haut droit du bandeau)
local chip: Frame
local disc: Frame
local halo: UIStroke
local title: TextLabel
local line1: TextLabel
local line2: TextLabel

local shownKind: EveningBadgeRules.Kind? = nil
local suppressed = false

-- Nouvelle boucle du début (Lead, 2026-12-17, Features.HandsOnStart éteint par défaut) : boucle active pour le joueur
-- (attribut Player « HandsOn », absent interrupteur éteint), ni bandeau ni message du soir. Affichage seulement.
local function handsOnLoop(): boolean
	local player = Players.LocalPlayer
	return player ~= nil and player:GetAttribute("HandsOn") == true
end
local ticking = false
local token = 0
local breathe: Tween? = nil
local announced = false

local function now(): number
	local ok, value = pcall(function(): number
		return Workspace:GetServerTimeNow()
	end)
	return if ok then value else os.time()
end

local function slot(): Slot?
	local fn = deps.slot
	if fn == nil then
		return nil
	end
	local ok, value = pcall(fn)
	return if ok then value else nil
end

local function state(): EveningBadgeRules.State?
	return EveningBadgeRules.State(
		Workspace:GetAttribute(WATTR.Evening),
		Workspace:GetAttribute(WATTR.EveningEnds),
		now()
	)
end

local function stopBreathe()
	local tween = breathe
	breathe = nil
	if tween then
		tween:Cancel()
	end
	halo.Transparency = 0.35
end

local function startBreathe()
	stopBreathe()
	if Motion.IsCalm() then
		return
	end
	halo.Transparency = 0.7
	local tween = TweenService:Create(halo, BREATHE, { Transparency = 0.1 })
	breathe = tween
	tween:Play()
end

local function setTexts(current: EveningBadgeRules.State)
	local name = (E.Names :: any)[current.kind] or current.kind
	title.Text = if current.remaining
		then Strings.Fill(E.Title, { name = name, time = EveningBadgeRules.Clock(current.remaining) })
		else name
	local bonus = if current.kind == "Purple" then Evenings.Purple else Evenings.Orange
	local lines = EveningBadgeRules.Lines(bonus, { Spend = E.Spend, Tip = E.Tip, Luck = E.Luck })
	line1.Text = lines[1] or ""
	line1.Visible = lines[1] ~= nil
	line2.Text = lines[2] or ""
	line2.Visible = lines[2] ~= nil
end

-- Place sous les plaques ; nil (HUD caché, pas monté) : bandeau caché.
local function place(): boolean
	local scaled = screen
	local s = slot()
	if scaled == nil or s == nil or suppressed or handsOnLoop() then
		return false
	end
	local factor = math.max(scaled.scale.Scale, 0.01)
	local origin = scaled.root.AbsolutePosition
	holder.Position = UDim2.fromOffset((s.right - origin.X) / factor, (s.bottom - origin.Y) / factor + GAP)
	return true
end

local function hide(animated: boolean)
	token += 1
	local mine = token
	shownKind = nil
	stopBreathe()
	if animated and chip.Visible and not Motion.IsCalm() then
		TweenService:Create(chip, LEAVE, { Position = UDim2.fromOffset(SLIDE, 0) }):Play()
		task.delay(LEAVE.Time, function()
			if token == mine then
				chip.Visible = false
			end
		end)
	else
		chip.Visible = false
	end
end

local function show(current: EveningBadgeRules.State)
	local fresh = shownKind ~= current.kind
	shownKind = current.kind
	disc.BackgroundColor3 = TINTS[current.kind] or K.Brass
	halo.Color = disc.BackgroundColor3
	setTexts(current)
	if not fresh and chip.Visible then
		return
	end
	token += 1
	chip.Visible = true
	if Motion.IsCalm() then
		chip.Position = UDim2.fromOffset(0, 0)
	else
		chip.Position = UDim2.fromOffset(SLIDE, 0)
		TweenService:Create(chip, ENTER, { Position = UDim2.fromOffset(0, 0) }):Play()
	end
	startBreathe()
end

local function update()
	local current = state()
	if current == nil then
		if shownKind ~= nil or chip.Visible then
			hide(true)
		end
		return
	end
	if not place() then
		if chip.Visible then
			hide(false)
		end
		return
	end
	local started = shownKind == nil
	show(current)
	if started then
		Feedback.Play("HudPop", { gui = chip })
	end
end

local function startTicker()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while state() ~= nil do
			pcall(update)
			task.wait(TICK)
		end
		ticking = false
		pcall(update)
	end)
end

local lastKind: EveningBadgeRules.Kind? = nil
local function onEveningChanged()
	local current = state()
	local kind = if current then current.kind else nil
	if EveningBadgeRules.ShouldToastStart(lastKind, kind) and not handsOnLoop() then
		Notices.Toast(E.StartPurple, {
			key = "EveningPurple",
			priority = Notices.Priority.Progress,
			maxWait = 30,
			kind = "Info",
			icon = "Moon",
		})
	end
	lastKind = kind
	if kind ~= "Purple" then
		announced = false
	end
	pcall(update)
	if current then
		startTicker()
	end
end

local function onAnnounce()
	local value = Workspace:GetAttribute(WATTR.EveningAnnounce)
	if value == true and not announced and not handsOnLoop() then
		announced = true
		Notices.Toast(E.Announce, {
			key = "EveningAnnounce",
			priority = Notices.Priority.Progress,
			maxWait = 20,
			kind = "Info",
			icon = "Moon",
		})
	end
end

local function build()
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		or Players.LocalPlayer:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_EveningBadge",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = scaled
	scaled.gui.Enabled = true
	holder = make("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
	}, scaled.root) :: Frame
	chip = make("Frame", {
		Name = "Chip",
		AnchorPoint = Vector2.new(1, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = K.PaperLight,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
	}, holder) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 9) }, chip)
	Components.stroke(chip, K.Leather, 2, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 7),
		PaddingBottom = UDim.new(0, 8),
	}, chip)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, chip)
	disc = make("Frame", {
		Name = "Disc",
		Size = UDim2.fromOffset(DISC, DISC),
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		LayoutOrder = 1,
	}, chip) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, disc)
	halo = Components.stroke(disc, K.Brass, 3, "Halo")
	halo.Transparency = 0.35
	make("TextLabel", {
		Name = "Glyph",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Body,
		TextSize = 20,
		Text = "🌅",
		TextColor3 = K.Ink,
	}, disc)
	local column = make("Frame", {
		Name = "Text",
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 0),
		LayoutOrder = 2,
	}, chip) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 1),
	}, column)
	local function textLine(name: string, order: number, font: Font, size: number, color: Color3): TextLabel
		return make("TextLabel", {
			Name = name,
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(0, size + 4),
			FontFace = font,
			TextSize = size,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
			LayoutOrder = order,
		}, column) :: TextLabel
	end
	title = textLine("Title", 1, F.Hand, 22, K.Ink)
	line1 = textLine("Bonus", 2, F.BodyBold, 18, K.InkSoft)
	line2 = textLine("Luck", 3, F.BodyBold, 18, K.GoldInk)
end

function EveningBadge.Init(dependencies: Deps?)
	if built then
		return
	end
	built = true
	deps = dependencies or {}
	build()
	Workspace:GetAttributeChangedSignal(WATTR.Evening):Connect(onEveningChanged)
	Workspace:GetAttributeChangedSignal(WATTR.EveningEnds):Connect(function()
		pcall(update)
	end)
	Workspace:GetAttributeChangedSignal(WATTR.EveningAnnounce):Connect(onAnnounce)
	-- Valeur initiale (un signal ne rejoue pas l'état) : soir déjà commencé à l'arrivée, sans message.
	local current = state()
	lastKind = if current then current.kind else nil
	if current then
		startTicker()
	end
end

-- Bas du bandeau (pixels écran, repère de AbsolutePosition) s'il est à l'écran, sinon nil : les minuteurs des potions
-- (UI/ConsumablesHud, 2026-12-11) se posent dessous.
function EveningBadge.Bottom(): number?
	if not built or not chip.Visible or chip.AbsoluteSize.Y <= 0 then
		return nil
	end
	return chip.AbsolutePosition.Y + chip.AbsoluteSize.Y
end

-- Le bandeau (à éviter par les petites notifications du coin droit, UI/PhoneNotice).
function EveningBadge.Gui(): GuiObject?
	return if built then chip else nil
end

function EveningBadge.SetSuppressed(on: boolean)
	suppressed = on == true
	if built then
		pcall(update)
	end
end

return EveningBadge
