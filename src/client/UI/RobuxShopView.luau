--!strict
-- RobuxShopView : vue de la boutique Robux du lancement (DEC-118 : pack « Pionnier », pass VIP, pass ×2) : affiche réelle des offres, compte à rebours honnête du pack, prix lus, états disponible / possédé / masqué / achat en cours. Propriétaire : ui-ux.
-- Vue PURE : aucun Remote, aucun MarketplaceService. Le Lead Luau lit les prix (GetProductInfo), la possession et la fin
-- du pack, lance la fenêtre d'achat de Roblox dans `callbacks.onBuy(id)` et rappelle `Update(model)` / `SetPending(nil)`.
-- Règles pures : UI/RobuxShopRules (tests/unit/LaunchShopUi.spec). Textes : Strings.RobuxShop.
--
-- Charte (DEC-076, DEC-113 « moins IA », MENUS_V2 §9) : panneau de bois de la cabane (direction B, comme « Ma station »
-- et Construire) ; UNE affiche en grand (l'offre qu'on peut acheter en premier : le pack tant qu'il est là), les autres
-- en forfaits épinglés à droite ; une seule couleur d'accent, le laiton (boutons de prix) ; tampons « À TOI » / « REÇU »
-- à l'encre verte ; une ligne par avantage, 6 mots au plus.
-- Honnêteté (DEC-101, DEC-107, étude de l'Université de Sydney) : le compte à rebours est le vrai temps restant
-- (`endsAt`, horloge du serveur), sans rouge ni clignotement ; une offre éteinte (`available = false`) n'est pas montrée ;
-- le prix n'apparaît que s'il est fourni ; aucune phrase qui culpabilise ou presse.
-- Manette d'abord : fenêtre RefonteKit.Window (SelectionGroup, Rond / Retour arrière ferme, compte des fenêtres
-- ouvertes : le HUD et le jeu se mettent en retrait) ; le bouton de prix de l'affiche est choisi à l'ouverture ;
-- croix gauche / droite passe d'une offre à l'autre ; Croix = acheter. Souris et toucher : boutons de prix (≥ 44 px).
-- Réduire les mouvements : aucune entrée en cascade ni tampon qui s'imprime (les sons restent).
--
-- API (branchement : Lead Luau) :
--   RobuxShopView.Init(deps?)            -- facultatif : { input?, getUiScalePreference?, uiScaleChanged? }
--   RobuxShopView.Show(model, callbacks) -- model = { offers = { { id = "Pack"|"Vip"|"X2", owned, available,
--                                        --   priceRobux?, endsAt? } } } ; callbacks = { onBuy(id), onClose(),
--                                        --   onView(id)? } ; onView (A8, mesure seulement) : l'affiche montrée à
--                                        --   l'ouverture, puis chaque offre choisie (manette, souris)
--   RobuxShopView.Update(model)          -- nouvelles données (prix lus, achat fini, possession)
--   RobuxShopView.Hide()                 -- fermeture par le code (n'appelle pas onClose)
--   RobuxShopView.SetPending(id?)        -- nil : la fenêtre d'achat de Roblox s'est fermée (achat fini ou annulé)
--   RobuxShopView.IsOpen(): boolean
-- `onClose` n'est appelé que quand le JOUEUR ferme (Rond, Retour arrière, « Fermer »).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RobuxShopRules = require(script.Parent:WaitForChild("RobuxShopRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local F = CarnetTheme.Fonts
local S = Strings.RobuxShop
local make = Components.make

local DISPLAY_ORDER = 19 -- au-dessus du carnet (18), sous les Paramètres (20)
local WINDOW = Vector2.new(1060, 590) -- pixels de référence 1280 × 720
local CONTENT_TOP = 80
local CONTENT_BOTTOM = 60

-- Pictogrammes des avantages (UI/Icons ; repli étoile si une clé manque).
local LINE_ICONS: { [string]: { string } } = {
	Pack = { "MoneyCoin", "Clock", "Sled", "Star", "Speed" },
	Vip = { "Star", "Notebook" }, -- DEC-121 : plus de belvédère au lancement
	X2 = { "MoneyCoin", "Gift" }, -- clients ×2 ; primes, cadeaux et hors ligne (COFFRES_V7 §22)
}

export type Offer = {
	id: string,
	owned: boolean,
	available: boolean,
	priceRobux: number?,
	endsAt: number?,
}
export type Model = { offers: { Offer } }
export type Callbacks = { onBuy: (id: string) -> (), onClose: (() -> ())?, onView: ((id: string) -> ())? }
export type Deps = {
	input: any?, -- InputController : GetDevice(), DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Card = {
	id: RobuxShopRules.OfferId,
	frame: Frame,
	button: TextButton?,
	timer: TextLabel?,
	stamp: TextLabel?,
}

local RobuxShopView = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local board: MenuKit.Board? = nil
local content: Frame? = nil
local closeChoice: TextButton? = nil -- bouton Fermer du panneau, choisi quand il n'y a rien à acheter
local emptyLabel: TextLabel? = nil
local cards: { [string]: Card } = {}
local extras: { Instance } = {} -- colonne des forfaits (détruite avec les cartes)
local model: any = { offers = {} }
local callbacks: Callbacks? = nil
local layoutKey = ""
local hintKey = ""
local pendingId: string? = nil
local pendingSince = 0
local ownedBefore: { [string]: boolean } = {}
local closingByCode = false
local tickerRunning = false

local function now(): number
	local ok, value = pcall(function(): number
		return Workspace:GetServerTimeNow()
	end)
	return if ok then value else os.time()
end

local function device(): string
	return RefonteKit.Device(deps.input)
end

local function currentLayout(): RobuxShopRules.Layout
	return RobuxShopRules.Layout(model, now(), pendingId)
end

local function offerText(id: string): any
	return (S.Offers :: any)[id]
end

local function priceLabel(shown: RobuxShopRules.Shown): string
	if shown.state == "Pending" then
		return S.Pending
	end
	if shown.price then
		return Strings.Fill(S.Price, { n = RobuxShopRules.Group(shown.price) })
	end
	return S.Buy
end

-- ===== Cartes =====

local function clearCards()
	for _, card in cards do
		card.frame:Destroy()
	end
	table.clear(cards)
	for _, extra in extras do
		extra:Destroy()
	end
	table.clear(extras)
end

local function brassButton(parent: Instance, props: { [string]: any }): TextButton
	local button = make("TextButton", {
		Name = "Buy",
		AutoButtonColor = false,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		Selectable = true,
		FontFace = F.Numbers,
		TextSize = 28,
		TextColor3 = K.Ink,
		Text = "",
	}, nil) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	button.Parent = parent
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, button)
	make("UIGradient", { Color = ColorSequence.new(K.BrassLight, K.Brass), Rotation = 90 }, button)
	Components.stroke(button, K.BrassDark, 2, "Edge")
	button:SetAttribute(Components.BlocksPointer, true)
	return button
end

local function stampFor(parent: Instance, shown: RobuxShopRules.Shown, props: { [string]: any }): TextLabel
	local text = if shown.id == "Pack" then S.Received else S.Owned
	local stamp = MenuKit.Stamp(parent, text, K.ForestInk, props)
	stamp.TextSize = 30
	stamp.Size = UDim2.fromOffset(0, 46)
	return stamp
end

-- Lignes d'avantages : petit pictogramme + texte à l'encre (une ligne chacune, jamais coupée : TextScaled borné).
local function perkLines(parent: Instance, id: string, count: number?, textSize: number)
	local spec = offerText(id)
	local lines: { string } = if spec then spec.Lines else {}
	local icons = LINE_ICONS[id] or {}
	local list = make("Frame", {
		Name = "Perks",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		ZIndex = 6,
	}, nil) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, list)
	local rowH = textSize + 14
	for index, line in lines do
		if count and index > count then
			break
		end
		local row = make("Frame", {
			Name = `Perk{index}`,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, rowH),
			LayoutOrder = index,
			ZIndex = 6,
		}, list) :: Frame
		Icons.Make(row, icons[index] or "Star", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(rowH - 4, rowH - 4),
			ZIndex = 7,
		})
		local label = MenuKit.Text(row, {
			Name = "Text",
			Position = UDim2.fromOffset(rowH + 8, 0),
			Size = UDim2.new(1, -(rowH + 8), 1, 0),
			FontFace = F.Body,
			TextScaled = true,
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = line,
			ZIndex = 7,
		})
		make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = textSize }, label)
	end
	list.Parent = parent
	return list
end

local function onBuyPressed(id: string)
	local layout = currentLayout()
	local shown: RobuxShopRules.Shown? = nil
	if layout.focal and layout.focal.id == id then
		shown = layout.focal
	else
		for _, other in layout.others do
			if other.id == id then
				shown = other
			end
		end
	end
	local current = callbacks
	if shown == nil or shown.state ~= "Available" or current == nil then
		if shown and shown.state == "Pending" then
			return -- la fenêtre d'achat de Roblox est déjà ouverte
		end
		Feedback.Play("Refuse")
		return
	end
	pendingId = id
	pendingSince = os.clock()
	Feedback.Play("UiConfirm")
	RobuxShopView.Refresh()
	task.spawn(current.onBuy, id)
end

-- Affiche (offre mise en avant) : nom en très grand, ligne d'accroche, compte à rebours, avantages, bouton de prix.
local function buildFocal(parent: Frame, shown: RobuxShopRules.Shown, alone: boolean): Card
	local spec = offerText(shown.id)
	local frame = make("Frame", {
		Name = `Focal{shown.id}`,
		AnchorPoint = if alone then Vector2.new(0.5, 0) else Vector2.new(0, 0),
		Position = if alone then UDim2.fromScale(0.5, 0) else UDim2.fromScale(0, 0),
		Size = if alone then UDim2.fromScale(0.66, 1) else UDim2.fromScale(0.58, 1),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, frame)
	make("UIGradient", { Color = ColorSequence.new(K.PaperLight, K.Paper), Rotation = 90 }, frame)
	Components.stroke(frame, K.PaperEdge, 1.5, "Edge")
	MenuKit.Pin(frame, UDim2.new(0, 14, 0, 12), 8)
	MenuKit.Pin(frame, UDim2.new(1, -14, 0, 12), 8)
	local name = MenuKit.Text(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(30, 20),
		Size = UDim2.new(1, -60, 0, 60),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = if spec then spec.Name else shown.id,
		ZIndex = 6,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 54 }, name)
	MenuKit.Text(frame, {
		Name = "Tagline",
		Position = UDim2.fromOffset(32, 82),
		Size = UDim2.new(0.6, -32, 0, 28),
		FontFace = F.Hand,
		TextSize = 22,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = if shown.endsAt then S.Once else S.Forever,
		ZIndex = 6,
	})
	local timer: TextLabel? = nil
	if shown.endsAt and shown.state ~= "Owned" then
		timer = MenuKit.Text(frame, {
			Name = "Timer",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -30, 0, 80),
			Size = UDim2.new(0.4, 0, 0, 32),
			FontFace = F.Numbers,
			TextSize = 22,
			TextColor3 = K.GoldInk,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 6,
		})
	end
	-- Trait de crayon sous l'accroche (séparation par le vide et un trait, jamais par une boîte).
	make("Frame", {
		Name = "Pencil",
		Position = UDim2.fromOffset(30, 118),
		Size = UDim2.new(1, -60, 0, 2),
		Rotation = -0.4,
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, frame)
	local perksHost = make("Frame", {
		Name = "PerksHost",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(32, 132),
		Size = UDim2.new(1, -64, 1, -(132 + 100)),
		ZIndex = 6,
	}, frame) :: Frame
	perkLines(perksHost, shown.id, nil, 24)
	local card: Card = { id = shown.id, frame = frame, timer = timer }
	if shown.state == "Owned" then
		card.stamp = stampFor(frame, shown, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -28),
			Rotation = -5,
			ZIndex = 8,
		})
	else
		local button = brassButton(frame, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -22),
			Size = UDim2.fromOffset(300, 66),
			Text = priceLabel(shown),
			ZIndex = 8,
		})
		button.Activated:Connect(function()
			onBuyPressed(shown.id)
		end)
		card.button = button
	end
	return card
end

-- Forfait épinglé (autre offre) : nom, 1 à 3 avantages, bouton de prix plus petit ou tampon.
local function buildTicket(parent: Frame, shown: RobuxShopRules.Shown, order: number, count: number): Card
	local spec = offerText(shown.id)
	local gap = 18
	local frame = make("Frame", {
		Name = `Ticket{shown.id}`,
		Size = UDim2.new(1, 0, if count == 1 then 0.6 else 1 / count, -gap),
		LayoutOrder = order,
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, frame)
	MenuKit.Dashed(frame, K.Leather, 2, 0.35) -- bord perforé du forfait
	MenuKit.Pin(frame, UDim2.new(0.5, 0, 0, 10), 8)
	local name = MenuKit.Text(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(20, 18),
		Size = UDim2.new(1, -40, 0, 40),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = if spec then spec.Name else shown.id,
		ZIndex = 6,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 34 }, name)
	local timer: TextLabel? = nil
	if shown.endsAt and shown.state ~= "Owned" then
		timer = MenuKit.Text(frame, {
			Name = "Timer",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -20, 0, 24),
			Size = UDim2.fromOffset(140, 26),
			FontFace = F.Numbers,
			TextSize = 19,
			TextColor3 = K.GoldInk,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 6,
		})
	end
	local perksHost = make("Frame", {
		Name = "PerksHost",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(22, 62),
		Size = UDim2.new(1, -44, 1, -(62 + 66)),
		ClipsDescendants = true,
		ZIndex = 6,
	}, frame) :: Frame
	perkLines(perksHost, shown.id, if count > 1 then 2 else 3, 20)
	local card: Card = { id = shown.id, frame = frame, timer = timer }
	if shown.state == "Owned" then
		card.stamp = stampFor(frame, shown, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -18, 1, -12),
			Rotation = -4,
			ZIndex = 8,
		})
	else
		local button = brassButton(frame, {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -16, 1, -12),
			Size = UDim2.fromOffset(210, 52),
			TextSize = 24,
			Text = priceLabel(shown),
			ZIndex = 8,
		})
		button.Activated:Connect(function()
			onBuyPressed(shown.id)
		end)
		card.button = button
	end
	return card
end

-- Voisins manette : l'affiche à gauche, les forfaits à droite (Roblox se trompe entre deux colonnes de tailles
-- différentes).
local function linkSelection(layout: RobuxShopRules.Layout)
	local focal = if layout.focal then cards[layout.focal.id] else nil
	local focalButton = if focal then focal.button else nil
	local rightButtons: { TextButton } = {}
	for _, shown in layout.others do
		local card = cards[shown.id]
		if card and card.button then
			table.insert(rightButtons, card.button :: TextButton)
		end
	end
	if focalButton then
		focalButton.NextSelectionRight = rightButtons[1]
		focalButton.NextSelectionLeft = nil
	end
	for index, button in rightButtons do
		button.NextSelectionLeft = focalButton
		button.NextSelectionUp = rightButtons[index - 1]
		button.NextSelectionDown = rightButtons[index + 1]
	end
end

local function rebuild(layout: RobuxShopRules.Layout)
	local parent = content
	if parent == nil then
		return
	end
	local selected = GuiService.SelectedObject
	local selectedId: string? = nil
	for id, card in cards do
		if selected ~= nil and card.button == selected then
			selectedId = id
		end
	end
	clearCards()
	local others = layout.others
	if layout.focal then
		cards[layout.focal.id] = buildFocal(parent, layout.focal, #others == 0)
	end
	if #others > 0 then
		local column = make("Frame", {
			Name = "Tickets",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0.42, -16, 1, 0),
			ZIndex = 4,
		}, parent) :: Frame
		table.insert(extras, column)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 18),
		}, column)
		for index, shown in others do
			local card = buildTicket(column, shown, index, #others)
			cards[shown.id] = card
		end
	end
	linkSelection(layout)
	if closeChoice then
		closeChoice.Selectable = RobuxShopRules.FirstChoice(layout) == nil
	end
	if emptyLabel then
		emptyLabel.Visible = layout.focal == nil
	end
	-- Rien de choisi après une reconstruction (prix arrivé, achat fini) : la même offre, sinon la 1re achetable.
	local win = window
	if win and win.isOpen() then
		local target: GuiObject? = nil
		if selectedId and cards[selectedId] and cards[selectedId].button then
			target = cards[selectedId].button
		end
		local first = RobuxShopRules.FirstChoice(layout)
		if target == nil and selected ~= nil then
			target = if first and cards[first] then cards[first].button else closeChoice
		end
		if target then
			win.select(target)
		end
	end
end

local function refreshTimers(layout: RobuxShopRules.Layout)
	local clock = now()
	local function set(shown: RobuxShopRules.Shown)
		local card = cards[shown.id]
		if card and card.timer then
			local text = RobuxShopRules.Countdown(shown.endsAt, clock)
			card.timer.Text = if text then Strings.Fill(S.Timer, { time = text }) else ""
		end
		if card and card.button then
			card.button.Text = priceLabel(shown)
		end
	end
	if layout.focal then
		set(layout.focal)
	end
	for _, shown in layout.others do
		set(shown)
	end
end

local function refreshHints(layout: RobuxShopRules.Layout)
	local current = device()
	local canBuy = RobuxShopRules.FirstChoice(layout) ~= nil
	local buyable = 0
	if layout.focal and layout.focal.state ~= "Owned" then
		buyable += 1
	end
	for _, shown in layout.others do
		if shown.state ~= "Owned" then
			buyable += 1
		end
	end
	local key = `{current}|{canBuy}|{buyable}`
	if key == hintKey then
		return
	end
	hintKey = key
	local view = board
	if view then
		view.hints.set(
			RobuxShopRules.Hints(canBuy, buyable > 1, S.Hints),
			current,
			if canBuy then S.HintsTouch else nil,
			Strings.MenusV2.Hints.ClickOr
		)
		view.close.set(current)
	end
end

-- Tampon qui s'imprime (achat fini) : 0,15 s, échelle 1,3 -> 1 ; rien avec Réduire les mouvements.
local function printStamp(stamp: TextLabel)
	if Components.reducedMotion() then
		return
	end
	local scale = make("UIScale", { Scale = 1.3 }, stamp) :: UIScale
	TweenService:Create(scale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

-- Met la vue à jour (données, minuteur, aides) ; ne reconstruit les cartes que si la mise en page change.
function RobuxShopView.Refresh()
	if content == nil then
		return
	end
	local layout = currentLayout()
	-- Achat fini (possession reçue) : plus d'attente ; tampon et son.
	local owned = RobuxShopRules.OwnedSet(layout)
	if pendingId and owned[pendingId] then
		pendingId = nil
		layout = currentLayout()
	end
	local key = RobuxShopRules.LayoutKey(layout)
	if key ~= layoutKey then
		layoutKey = key
		rebuild(layout)
		for _, id in RobuxShopRules.Order do
			if RobuxShopRules.JustOwned(ownedBefore, layout, id) then
				local card = cards[id]
				if card and card.stamp then
					printStamp(card.stamp)
					Feedback.Play("Star", { gui = card.frame })
				end
			end
		end
	end
	ownedBefore = owned
	refreshTimers(layout)
	refreshHints(layout)
end

-- Minuteur d'une seconde pendant que la boutique est ouverte : compte à rebours, offre arrivée à sa fin (masquée),
-- attente d'achat trop longue, changement d'appareil.
local function startTicker()
	if tickerRunning then
		return
	end
	tickerRunning = true
	task.spawn(function()
		while true do
			local win = window
			if win == nil or not win.isOpen() then
				break
			end
			if pendingId and os.clock() - pendingSince > RobuxShopRules.PendingTimeout then
				pendingId = nil
			end
			pcall(RobuxShopView.Refresh)
			task.wait(1)
		end
		tickerRunning = false
	end)
end

-- ===== Construction =====

local function build()
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_RobuxShop",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = scaled
	scaled.gui.Enabled = true -- la fenêtre (voile) porte la visibilité
	local win = RefonteKit.Window(scaled.root, "RobuxShop", WINDOW, {
		onClose = function()
			local byCode = closingByCode
			closingByCode = false
			pendingId = nil
			local current = callbacks
			if not byCode and current and current.onClose then
				task.spawn(current.onClose)
			end
		end,
	})
	window = win
	win.body.Visible = false -- le contenu a son propre cadre (sous la planche du titre)
	board = MenuKit.DressBoard(win, S.Title, function()
		win.close()
	end)
	local area = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, CONTENT_TOP),
		Size = UDim2.new(1, -52, 1, -(CONTENT_TOP + CONTENT_BOTTOM)),
		ZIndex = 4,
	}, win.frame) :: Frame
	content = area
	-- État vide ou tout possédé : le bouton Fermer du panneau devient choisissable (jamais un écran sans rien de
	-- sélectionné à la manette) ; sinon il reste hors du parcours de la croix (Rond suffit).
	local view = board :: MenuKit.Board
	closeChoice = view.close.button
	view.close.button.SelectionImageObject = MenuKit.SelectionImage()
	emptyLabel = MenuKit.Text(area, {
		Name = "Empty",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0.8, 0, 0, 50),
		FontFace = F.Hand,
		TextSize = 32,
		TextColor3 = K.Stitch,
		Text = S.Empty,
		Visible = false,
		ZIndex = 5,
	})
	MenuKit.InteractiveAll(win.frame)
	Components.connect(deps.input, "DeviceChanged", function()
		hintKey = ""
		if win.isOpen() then
			RobuxShopView.Refresh()
		end
	end)
end

-- ===== API =====

-- A8 (Lead, 2026-12-11) : offre regardée -> callbacks.onView(id) (mesure seulement ; doublons filtrés par l'appelant).
local function notifyView(id: string?)
	local cb = callbacks
	if id ~= nil and cb ~= nil and cb.onView ~= nil and window ~= nil and (window :: any).isOpen() then
		pcall(cb.onView :: (string) -> (), id)
	end
end

function RobuxShopView.Init(dependencies: Deps?)
	if screen then
		return
	end
	deps = dependencies or {}
	build()
	GuiService:GetPropertyChangedSignal("SelectedObject"):Connect(function()
		local selected = GuiService.SelectedObject
		for id, card in cards do
			if selected ~= nil and card.button == selected then
				notifyView(id)
			end
		end
	end)
end

function RobuxShopView.Show(newModel: Model, newCallbacks: Callbacks)
	if screen == nil then
		RobuxShopView.Init(nil)
	end
	model = if typeof(newModel) == "table" then newModel else { offers = {} }
	callbacks = newCallbacks
	local win = window
	if win == nil then
		return
	end
	local wasOpen = win.isOpen()
	layoutKey = ""
	hintKey = ""
	ownedBefore = RobuxShopRules.OwnedSet(currentLayout())
	RobuxShopView.Refresh()
	local layout = currentLayout()
	local first = RobuxShopRules.FirstChoice(layout)
	local target: GuiObject? = if first and cards[first] then cards[first].button else closeChoice
	win.open(target)
	if layout.focal then
		notifyView(layout.focal.id) -- A8 : l'offre mise en avant est regardée à l'ouverture
	end
	if not wasOpen then
		-- Entrée en cascade (MENUS_V2 §9) : l'affiche puis les forfaits (< 0,5 s ; rien avec Réduire les mouvements).
		local items: { GuiObject? } = {}
		if layout.focal and cards[layout.focal.id] then
			table.insert(items, cards[layout.focal.id].frame)
		end
		MenuKit.Cascade(items, 12)
	end
	startTicker()
end

function RobuxShopView.Update(newModel: Model)
	if typeof(newModel) ~= "table" then
		return
	end
	model = newModel
	if window and window.isOpen() then
		RobuxShopView.Refresh()
	end
end

function RobuxShopView.Hide()
	local win = window
	if win and win.isOpen() then
		closingByCode = true
		win.close()
	end
end

-- Fin de la fenêtre d'achat de Roblox (achetée ou annulée) : `nil`. Un identifiant : marque l'offre « en cours ».
function RobuxShopView.SetPending(id: string?)
	local finished = pendingId
	pendingId = if RobuxShopRules.IsKnown(id) then id else nil
	pendingSince = os.clock()
	local win = window
	if win and win.isOpen() then
		RobuxShopView.Refresh()
		-- La fenêtre de Roblox rend la manette : la sélection revient sur l'offre (ou la 1re achetable).
		if id == nil and finished then
			local card = cards[finished]
			local layout = currentLayout()
			local first = RobuxShopRules.FirstChoice(layout)
			local target: GuiObject? = if card and card.button
				then card.button
				elseif first and cards[first] then cards[first].button
				else closeChoice
			win.select(target)
		end
	end
end

function RobuxShopView.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

return RobuxShopView
