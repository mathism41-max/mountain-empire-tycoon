--!strict
-- ConsumablesHud : ce que le HUD montre des objets à lancer (DEC-136 point 2, COFFRES_V7 §4, §5, §7) : minuteurs des effets actifs (chocolat tasse par tasse, thermos, affiche) et de l'aurore du serveur, bandeau « Aurore lancée par X » pour tout le serveur, carte « Cadeau : la radio de la station » (palier 2, signal RadioGifted). Propriétaire : ui-ux.
-- Contrat : Types/Consumables ; contrôleur Controllers/ConsumablesController (GetView, Now, Changed, Result, RadioGifted),
-- retrouvé tard. Règles pures : UI/PotionsRules (tests/unit/PotionsUi.spec). Textes : Strings.Potions, Strings.Banner.
--
-- Règles :
-- - Affichage seulement : rien n'est envoyé d'ici (toucher ou cliquer un minuteur ouvre l'onglet Potions).
-- - Minuteurs : rangée de pastilles de papier (icône + « 7:12 » + petite jauge), alignée à droite SOUS les plaques
--   Niveau et Réputation et SOUS le bandeau des soirs s'il est là (PotionsRules.TimerSlot ; RefonteHud.RightPlatesBottom,
--   EveningBadge.Bottom) : jamais sur l'un ni sur l'autre. Cachés avec le HUD (fenêtre, cinématique : slot nil). La pile
--   des petites notifications passe dessous (RefonteHud.AddPhoneAvoid). Rien de sélectionnable.
-- - Jamais la couleur seule : chaque pastille a son icône ; les 30 dernières secondes, chiffres à l'encre rouge ET
--   jauge presque vide. L'aurore a un liseré bleu nuit qui respire doucement (DEC-103) ; « Réduire les mouvements » /
--   Confort (Motion.IsCalm) : liseré fixe, entrée sans rebond.
-- - Tic à 1 Hz seulement tant qu'une pastille existe (aucune boucle par image ; rien quand ItemsV7 est éteint).
-- - Aurore : une NOUVELLE aurore (PotionsRules.AuroraStarted, attribut Workspace AuroraUntil) -> bandeau du serveur
--   (UI/ServerBanner, genre « Aurora », une annonce par minute au plus) avec le nom du joueur, ou un message à celui
--   qui l'a lancée. À l'arrivée sur un serveur où une aurore brille déjà : la pastille seule.
-- - Radio : carte de la file unique (UI/Notices.Card), 7 s, toucher ou clic pour fermer ; son « Gift ».
--
-- API (UI/Refonte) :
--   ConsumablesHud.Init(deps)   -- { getUiScalePreference?, uiScaleChanged?, slot?, eveningBottom?, topBandBottom?,
--                               --   onOpen? (ouvrir l'onglet Potions), launchedByMe? () -> boolean }
--   ConsumablesHud.Gui(): GuiObject?  -- rangée des minuteurs (à éviter par les autres éléments du coin droit)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyShop = require(Shared:WaitForChild("Config"):WaitForChild("EconomyShop"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local PotionsRules = require(script.Parent:WaitForChild("PotionsRules"))
local ServerBanner = require(script.Parent:WaitForChild("ServerBanner"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local P = Strings.Potions
local WATTR = ClientContract.WorldAttributes
local make = Components.make

local DISPLAY_ORDER = 8 -- comme le bandeau des soirs : au-dessus du HUD (7), sous les annonces (9) et les fenêtres
local CARD_ORDER = 13 -- comme la carte du Guide des Neiges : au-dessus du HUD et de ses messages
local GAP = 8 -- sous les plaques ou le bandeau des soirs (pixels écran)
local ROW_WIDTH = 380 -- 3 pastilles par rangée au plus, puis une 2e rangée
local CHIP_W, CHIP_H = 118, 38
local WARN_SECONDS = 30
local CARD_WIDTH = 560
local CARD_TOP = 48
local CARD_SECONDS = 7
local NIGHT_BLUE = Color3.fromRGB(58, 74, 140)
local BREATHE = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	slot: (() -> PotionsRules.Plates?)?, -- RefonteHud.RightPlatesBottom
	eveningBottom: (() -> number?)?, -- UI/EveningBadge.Bottom
	topBandBottom: (() -> number?)?, -- RefonteHud.TopBandBottom (carte de la radio)
	onOpen: (() -> ())?, -- onglet « Potions » de la Boutique
	launchedByMe: (() -> boolean)?, -- le joueur vient de lancer l'aurore (réponse ok de ConsumableUse)
}

type ChipView = {
	frame: TextButton,
	time: TextLabel,
	fill: Frame,
	stroke: UIStroke,
	breathe: Tween?,
}

local player = Players.LocalPlayer

local ConsumablesHud = {}

local deps: Deps = {}
local started = false
local ctrl: any = nil
local screen: Components.ScaledScreen? = nil
local row: Frame? = nil
local chips: { [string]: ChipView } = {}
local ticking = false
local lastSkyUntil = 0
local myAuroraAt = -math.huge -- os.clock() de la dernière aurore lancée par ce joueur (réponse ok)
local card: TextButton? = nil
local cardScreen: Components.ScaledScreen? = nil
local radioShownAt: number? = nil
local RADIO_RECENT = 300 -- s : don fêté au démarrage s'il date de moins de 5 min (comme ConsumablesController)

local function controller(): any?
	if ctrl == nil then
		local client = script.Parent.Parent
		local folder = if client then client:FindFirstChild("Controllers") else nil
		local module = if folder then folder:FindFirstChild("ConsumablesController") else nil
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require, module)
			if ok then
				ctrl = result
			else
				warn(`[ConsumablesHud] ConsumablesController : {result}`)
			end
		end
	end
	return ctrl
end

local function now(): number
	local value = Components.call(controller(), "Now")
	if typeof(value) == "number" then
		return value
	end
	local ok, server = pcall(function(): number
		return Workspace:GetServerTimeNow()
	end)
	return if ok then server else os.time()
end

local function read(fn: (() -> any)?): any
	if fn == nil then
		return nil
	end
	local ok, value = pcall(fn)
	return if ok then value else nil
end

-- ===== Minuteurs =====

local function place(): boolean
	local scaled, holder = screen, row
	if scaled == nil or holder == nil then
		return false
	end
	local slot = PotionsRules.TimerSlot(read(deps.slot), read(deps.eveningBottom), GAP)
	if slot == nil then
		return false
	end
	local factor = math.max(scaled.scale.Scale, 0.01)
	local origin = scaled.root.AbsolutePosition
	holder.Position = UDim2.fromOffset((slot.right - origin.X) / factor, (slot.top - origin.Y) / factor)
	return true
end

local function makeChip(chip: PotionsRules.Chip, order: number): ChipView
	local frame = make("TextButton", {
		Name = chip.key,
		AutoButtonColor = false,
		Selectable = false, -- rien de sélectionnable dans le HUD : toucher ou clic seulement
		Text = "",
		Size = UDim2.fromOffset(CHIP_W, CHIP_H),
		LayoutOrder = order,
	}, row) :: TextButton
	CarnetKit.Cartouche(frame, if chip.shared then NIGHT_BLUE else K.Leather, K.PaperLight)
	frame:SetAttribute(Components.BlocksPointer, true)
	local stroke = frame:FindFirstChild("Edge") :: UIStroke
	Icons.Make(frame, PotionsRules.IconKeys[chip.id], {
		Position = UDim2.fromOffset(4, 3),
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 2,
	})
	local time = Components.label(frame, {
		Name = "Time",
		Position = UDim2.fromOffset(38, 2),
		Size = UDim2.new(1, -44, 0, 28),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 2,
	}, 22)
	local track = make("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 38, 1, -7),
		Size = UDim2.new(1, -46, 0, 4),
		BackgroundColor3 = K.PaperShade,
		BorderSizePixel = 0,
		Visible = not chip.shared,
		ZIndex = 2,
	}, frame) :: Frame
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = K.GoldDeep,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, track) :: Frame
	frame.Activated:Connect(function()
		if deps.onOpen then
			pcall(deps.onOpen)
		end
	end)
	local view: ChipView = { frame = frame, time = time, fill = fill, stroke = stroke, breathe = nil }
	if chip.shared and not Motion.IsCalm() then
		stroke.Transparency = 0.6
		local tween = TweenService:Create(stroke, BREATHE, { Transparency = 0 })
		view.breathe = tween
		tween:Play()
	end
	if not Motion.IsCalm() then
		Feedback.Play("HudPop", { gui = frame })
	end
	return view
end

local function dropChip(key: string)
	local view = chips[key]
	chips[key] = nil
	if view then
		if view.breathe then
			view.breathe:Cancel()
		end
		view.frame:Destroy()
	end
end

local function update(): boolean
	local holder = row
	if holder == nil then
		return false
	end
	local v = Components.call(controller(), "GetView")
	local t = now()
	local list = PotionsRules.Chips(v, t)
	local wanted: { [string]: boolean } = {}
	for index, chip in list do
		wanted[chip.key] = true
		local view = chips[chip.key]
		if view == nil then
			view = makeChip(chip, index)
			chips[chip.key] = view
		end
		local current = view :: ChipView
		current.frame.LayoutOrder = index
		local left = chip.endsAt - t
		current.time.Text = PotionsRules.Clock(left)
		current.time.TextColor3 = if left <= WARN_SECONDS then K.RedInk else K.Ink
		current.fill.Size = UDim2.fromScale(PotionsRules.Share(chip, t), 1)
	end
	for key in chips do
		if not wanted[key] then
			dropChip(key)
		end
	end
	holder.Visible = #list > 0 and place()
	return #list > 0
end

local function startTicker()
	if ticking then
		return
	end
	ticking = true
	task.spawn(function()
		while true do
			local ok, more = pcall(update)
			if not ok or more ~= true then
				break
			end
			task.wait(1)
		end
		ticking = false
	end)
end

-- ===== Aurore du serveur =====

local function onSkyChanged()
	local value = Workspace:GetAttribute(WATTR.AuroraUntil)
	local t = now()
	if PotionsRules.AuroraStarted(lastSkyUntil, value, t) then
		-- Le nom (AuroraOwner) est posé par le serveur juste APRÈS la fin (Services/ItemsV7Service) : lu un instant plus
		-- tard. Celui qui l'a lancée a déjà son message (UI/PotionsWindow) : rien de plus ici que la pastille.
		task.delay(0.3, function()
			local owner = Workspace:GetAttribute(WATTR.AuroraOwner)
			local mine = os.clock() - myAuroraAt < 15 or read(deps.launchedByMe) == true
			local author = PotionsRules.AuroraAuthor(owner, { player.DisplayName, player.Name }, mine)
			if author ~= "Self" then
				ServerBanner.Show({
					kind = if author == "Other" then "Aurora" else "AuroraAnon",
					playerName = if author == "Other" and typeof(owner) == "string" then owner else "—",
				})
			end
		end)
	end
	lastSkyUntil = if typeof(value) == "number" and value == value then value else 0
	startTicker()
end

-- ===== Carte de la radio =====

local function placeCard(button: TextButton)
	local current = cardScreen
	local bottom = read(deps.topBandBottom)
	local top = CARD_TOP
	if current and typeof(bottom) == "number" then
		local scale = math.max(current.scale.Scale, 0.01)
		top = math.max(CARD_TOP, (bottom + 12 * scale - current.root.AbsolutePosition.Y) / scale)
	end
	button.Position = UDim2.new(0.5, 0, 0, top)
end

local function buildCard()
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled =
		Components.scaledScreen(playerGui, "MET_RadioCard", CARD_ORDER, deps.getUiScalePreference or function(): number
			return 1
		end, deps.uiScaleChanged)
	cardScreen = scaled
	scaled.gui.Enabled = true
	local button = make("TextButton", {
		Name = "RadioCard",
		AnchorPoint = Vector2.new(0.5, 0),
		AutoButtonColor = false,
		Selectable = false,
		Text = "",
		Size = UDim2.fromOffset(CARD_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, scaled.root) :: TextButton
	CarnetKit.Cartouche(button, K.Brass, K.Paper)
	CarnetKit.DressPanel(button, K.Brass, 3) -- papier ombré, bord de laiton : un cadeau
	button:SetAttribute(Components.BlocksPointer, true)
	make("UIPadding", { PaddingBottom = UDim.new(0, 14) }, button)
	Icons.Make(button, "Radio", {
		Position = UDim2.fromOffset(18, 16),
		Size = UDim2.fromOffset(64, 64),
		ZIndex = 2,
	})
	local column = make("Frame", {
		Name = "Text",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(96, 12),
		Size = UDim2.new(1, -116, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, button) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, column)
	local function line(name: string, order: number, font: Font, size: number, color: Color3): TextLabel
		return make("TextLabel", {
			Name = name,
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, size + 4),
			FontFace = font,
			TextSize = size,
			TextWrapped = true,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "",
			LayoutOrder = order,
			ZIndex = 2,
		}, column) :: TextLabel
	end
	local pct = EconomyShop.Radio.ClientPct
	line("Title", 1, F.Hand, 28, K.Ink).Text = P.RadioCard.Title
	line("Body", 2, F.BodyBold, 20, K.ForestInk).Text = Strings.Fill(P.RadioCard.Body, { pct = pct })
	line("Note", 3, F.Body, 18, K.InkSoft).Text = P.RadioCard.Note
	button.Activated:Connect(function()
		Notices.Dismiss("Card", "RadioGift")
	end)
	card = button
end

local function onRadioGifted(at: unknown)
	-- Une seule carte par don (le signal et la relecture du démarrage peuvent dire le même don).
	if typeof(at) == "number" then
		if at == radioShownAt then
			return
		end
		radioShownAt = at
	end
	if card == nil then
		buildCard()
	end
	Notices.Card({
		key = "RadioGift",
		priority = Notices.Priority.Story + 5,
		duration = CARD_SECONDS,
		show = function(): GuiObject?
			local button = card
			if button == nil then
				return nil
			end
			placeCard(button)
			button.Visible = true
			Feedback.Play("Gift", { gui = button })
			return button
		end,
		hide = function()
			if card then
				card.Visible = false
			end
		end,
	})
end

-- ===== API =====

function ConsumablesHud.Init(dependencies: Deps?)
	if started then
		return
	end
	started = true
	deps = dependencies or {}
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_PotionTimers",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = scaled
	scaled.gui.Enabled = true
	local holder = make("Frame", {
		Name = "Timers",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(ROW_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, scaled.root) :: Frame
	local layout = make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, holder) :: UIListLayout
	-- 4 pastilles ou plus : 2e rangée (Wraps, mise en page flexible de Roblox) ; sans elle, la rangée reste d'un bloc.
	pcall(function()
		(layout :: any).Wraps = true
	end)
	row = holder

	local c = controller()
	if c == nil then
		warn("[ConsumablesHud] ConsumablesController introuvable : minuteurs éteints")
		return
	end
	Components.connect(c, "Changed", function()
		startTicker()
	end)
	Components.connect(c, "Result", function(result: any)
		if typeof(result) == "table" and result.ok == true and result.item == PotionsRules.AuroraId then
			myAuroraAt = os.clock()
		end
		startTicker()
	end)
	Components.connect(c, "RadioGifted", onRadioGifted)
	-- Le contrôleur a pu fêter le don AVANT ce branchement (son Start passe avant l'interface) : relu une fois ici.
	local v = Components.call(c, "GetView")
	local giftAt = if typeof(v) == "table" and typeof(v.radio) == "table" then v.radio.giftAt else nil
	if typeof(giftAt) == "number" and now() - giftAt <= RADIO_RECENT then
		onRadioGifted(giftAt)
	end
	-- Valeur initiale (un signal ne rejoue pas l'état) : aurore déjà là à l'arrivée = pastille seule, sans bandeau.
	local initial = Workspace:GetAttribute(WATTR.AuroraUntil)
	lastSkyUntil = if typeof(initial) == "number" and initial == initial then initial else 0
	Workspace:GetAttributeChangedSignal(WATTR.AuroraUntil):Connect(onSkyChanged)
	startTicker()
end

function ConsumablesHud.Gui(): GuiObject?
	return row
end

return ConsumablesHud
