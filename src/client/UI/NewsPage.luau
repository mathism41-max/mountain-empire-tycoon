--!strict
-- NewsPage : page « Nouveautés » en trois sections (« Nouveau » : la ligne de chaque version, la plus récente d'abord ; « Bientôt » : les annonces encore à venir ; « Secrets de la vallée » : les indices). Propriétaire : ui-ux.
-- Décision du créateur du 2026-12-10 : le chargement ne garde que les conseils de jeu ; les 9 annonces (B01 à B09) et
-- les 6 secrets (S01 à S06), textes inchangés, sont rangés ici. Ouverture : Paramètres > Interface > « Nouveautés »
-- (UI/SettingsScreen) et Triangle / N / toucher sur le bandeau « NOUVEAU » du retour (UI/BootScreen).
-- Spécification : docs/ui/DEMARRAGE.md §8. Règles pures : UI/NewsRules ; contenu : UI/BootConfig (Teasers, Secrets,
-- NewsId, Version) ; textes : Strings.News (cadre) et Strings.Boot (lignes, déjà validées pour le chargement).
--
-- Charte (DEC-076, DEC-113 B) : panneau de bois de la cabane du gardien (MenuKit.DressBoard), onglets en flèche, feuille
-- de papier épinglée, une fiche par ligne avec son tampon encré (NOUVEAU vert, BIENTÔT or, SECRET bleu : jamais la
-- couleur seule, le mot est écrit). Aucune date, aucun Robux. Textes en taille fixe (TextSize), mis à l'échelle par
-- l'UIScale de l'écran : lisibles à 3 m sur une télé 1080p (24 px de référence = 36 px écran).
-- Manette d'abord : fenêtre RefonteKit.Window (groupe de sélection fermé, Rond / Retour arrière ferme, L1 / R1 change
-- de section) ; la 1re fiche est choisie à l'ouverture et la croix haut / bas fait défiler les fiches ; section vide :
-- le bouton « Fermer » devient choisissable (jamais un écran sans rien de sélectionné). À la fermeture, la sélection
-- revient à l'écran du dessous (la ligne des Paramètres, ou rien au retour du joueur). Souris : onglets, molette,
-- « Fermer ». Toucher : onglets, glisser, « Fermer ». Réduire les mouvements : aucune entrée animée.
--
-- API :
--   NewsPage.Init(deps?)        -- facultatif : { input?, getUiScalePreference?, uiScaleChanged? }
--   NewsPage.Open(options?)     -- options = { section: "New"|"Soon"|"Secrets"?, onClosed: (() -> ())?,
--                               --   getUiScalePreference: (() -> number)? }
--   NewsPage.Close()
--   NewsPage.IsOpen(): boolean
--   NewsPage.OwnsInput(): boolean -- ouverte, ou fermée il y a moins de 0,2 s (la même pression de Rond ne ferme pas
--                               --   aussi l'écran du dessous)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Features = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Features"))

local BootConfig = require(script.Parent:WaitForChild("BootConfig"))
local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local NewsRules = require(script.Parent:WaitForChild("NewsRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TextCaps = require(script.Parent:WaitForChild("TextCaps"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local S = Strings.News
local make = Components.make

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

export type OpenOptions = {
	section: NewsRules.Section?,
	onClosed: (() -> ())?,
	getUiScalePreference: (() -> number)?,
}

local DISPLAY_ORDER = 66 -- au-dessus des Paramètres (20) et de la séquence au démarrage (60 à 64)
local WINDOW = Vector2.new(1000, 600) -- pixels de référence 1280 × 720
local CONTENT_TOP = 76
local CONTENT_BOTTOM = 60
local TAB_WIDTHS = { 262, 262, 330 }
local TAB_GAP = 8
local BADGE = 36
local SHEET_TOP = 92
local STAMP_W = 150
local INPUT_GRACE = 0.2

local player = Players.LocalPlayer

local NewsPage = {}

local deps: Deps = {}
local scalePreference: () -> number = function(): number
	return 1
end
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local board: MenuKit.Board? = nil
local tabs: { MenuKit.ArrowTab } = {}
local l1: RefonteKit.KeyBadge? = nil
local r1: RefonteKit.KeyBadge? = nil
local intro: TextLabel? = nil
local list: ScrollingFrame? = nil
local emptyLabel: TextLabel? = nil
local closeChoice: TextButton? = nil
local cards: { TextButton } = {}
local section = 1
local onClosed: (() -> ())? = nil
local closedAt = -math.huge
local hintKey = ""

local function device(): RefonteKit.Device
	return RefonteKit.Device(deps.input)
end

local function sectionName(index: number): NewsRules.Section
	return NewsRules.Sections[index] or "New"
end

local function content(): NewsRules.Content
	return {
		newsId = BootConfig.NewsId,
		news = Strings.Boot.News :: any,
		teasers = BootConfig.Teasers :: any,
		secrets = BootConfig.Secrets :: any,
	}
end

local function entryText(entry: NewsRules.Entry): string
	if entry.kind == "News" then
		return (Strings.Boot.News :: any)[entry.id] or ""
	end
	return (Strings.Boot.Tips :: any)[entry.id] or ""
end

-- Encre du tampon (texte écrit en toutes lettres à côté : jamais la couleur seule).
local function stampInk(kind: NewsRules.EntryKind): Color3
	if kind == "News" then
		return K.ForestInk
	elseif kind == "Teaser" then
		return K.GoldInk
	end
	return K.BlueInk
end

-- ===== Aides de touches =====

local function refreshHints(force: boolean?)
	local view = board
	if view == nil then
		return
	end
	local current = device()
	local key = `{current}|{section}|{#cards}`
	if key == hintKey and not force then
		return
	end
	hintKey = key
	local words = S.Hints
	local hints: { MenuRules.Hint } = {
		{ pads = { "ButtonL1", "ButtonR1" }, keys = { words.Click }, text = words.Sections },
	}
	if #cards > 3 then
		table.insert(hints, { pads = { "DPadUp", "DPadDown" }, keys = { words.Wheel }, text = words.Scroll })
	end
	table.insert(hints, { pads = { "ButtonB" }, keys = { "Backspace" }, text = words.Close })
	view.hints.set(hints, current, S.TouchHint, nil)
	view.close.set(current)
	for _, badge in { l1, r1 } do
		if badge then
			badge.set(current)
		end
	end
end

-- ===== Fiches =====

local function addCard(entry: NewsRules.Entry, order: number, host: ScrollingFrame): TextButton
	-- Fiche choisissable (la croix haut / bas fait défiler la liste) ; aucune action : la Croix ne fait rien.
	local card = make("TextButton", {
		Name = `Card{entry.id}`,
		AutoButtonColor = false,
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
		Text = "",
		Selectable = true,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, -14, 0, 76),
		LayoutOrder = order,
		ZIndex = 7,
	}, host) :: TextButton
	-- Image de sélection et survol des menus v2 : posés par MenuKit.InteractiveAll (fiches ajoutées après coup).
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, card)
	Components.stroke(card, K.PaperEdge, 1.5, "Edge")
	make("UIPadding", {
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 14),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 16),
	}, card)
	MenuKit.Stamp(card, (S.Stamps :: any)[entry.kind] or "", stampInk(entry.kind), {
		Position = UDim2.fromOffset(0, 0),
		ZIndex = 8,
	})
	local text = MenuKit.Text(card, {
		Name = "Text",
		Position = UDim2.fromOffset(STAMP_W + 12, 2),
		Size = UDim2.new(1, -(STAMP_W + 12), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = F.Body,
		TextSize = 24,
		TextColor3 = K.Ink,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = entryText(entry),
		ZIndex = 8,
	})
	text.LineHeight = 1.1
	TextCaps.Floor(text, 18) -- petit écran : jamais sous 18 px (la fiche grandit avec son texte)
	-- Version de la ligne la plus récente (aucune date : seulement le numéro de version).
	if entry.kind == "News" and entry.id == BootConfig.NewsId then
		local version = MenuKit.Text(card, {
			Name = "Version",
			Position = UDim2.fromOffset(0, 40),
			Size = UDim2.fromOffset(STAMP_W, 24),
			FontFace = F.Hand,
			TextSize = 18,
			TextColor3 = K.InkSoft,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = Strings.Fill(S.Version, { v = BootConfig.Version }),
			ZIndex = 8,
		})
		TextCaps.Floor(version, 14)
	end
	return card
end

local function clearCards()
	for _, card in cards do
		card:Destroy()
	end
	table.clear(cards)
end

local function firstChoice(): GuiObject?
	return cards[1] or closeChoice
end

local function showSection(index: number, selectFirst: boolean)
	section = math.clamp(index, 1, #NewsRules.Sections)
	local name = sectionName(section)
	for position, arrow in tabs do
		arrow.setActive(position == section)
	end
	local label = intro
	if label then
		label.Text = (S.Intro :: any)[name] or ""
	end
	local host = list
	if host == nil then
		return
	end
	clearCards()
	local entries = NewsRules.Entries(name, content(), Features :: any)
	for order, entry in entries do
		if entryText(entry) ~= "" then
			table.insert(cards, addCard(entry, order, host))
		end
	end
	host.CanvasPosition = Vector2.zero
	local empty = emptyLabel
	if empty then
		empty.Visible = #cards == 0
		empty.Text = (S.Empty :: any)[name] or ""
	end
	-- Section vide : « Fermer » devient choisissable ; sinon il reste hors du parcours de la croix (Rond suffit).
	local close = closeChoice
	if close then
		close.Selectable = #cards == 0
	end
	refreshHints(false)
	local win = window
	if selectFirst and win and win.isOpen() then
		win.select(firstChoice())
	end
end

-- ===== Construction =====

local function onWindowClosed()
	closedAt = os.clock()
	local callback = onClosed
	onClosed = nil
	if callback then
		task.spawn(callback)
	end
end

local function build()
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(playerGui, "MET_NewsPage", DISPLAY_ORDER, function(): number
		local ok, value = pcall(scalePreference)
		return if ok and typeof(value) == "number" then value else 1
	end, deps.uiScaleChanged)
	screen = scaled
	scaled.gui.Enabled = true -- la fenêtre (voile) porte la visibilité
	local win = RefonteKit.Window(scaled.root, "News", WINDOW, {
		onClose = onWindowClosed,
		onTab = function(direction: number)
			Feedback.Play("UiTab")
			showSection(NewsRules.Cycle(section, direction, #NewsRules.Sections), true)
		end,
	})
	window = win
	win.body.Visible = false -- le contenu a son propre cadre (sous la planche du titre)
	local view = MenuKit.DressBoard(win, S.Title, function()
		win.close()
	end)
	board = view
	closeChoice = view.close.button
	view.close.button.SelectionImageObject = MenuKit.SelectionImage()
	local area = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, CONTENT_TOP),
		Size = UDim2.new(1, -52, 1, -(CONTENT_TOP + CONTENT_BOTTOM)),
		ZIndex = 4,
	}, win.frame) :: Frame
	-- Onglets : [L1] Nouveau > Bientôt > Secrets de la vallée [R1].
	local left = RefonteKit.KeyBadge(area, Enum.KeyCode.ButtonL1, nil, {
		Position = UDim2.fromOffset(0, 5),
		Size = UDim2.fromOffset(BADGE, BADGE),
		ZIndex = 26,
	})
	CarnetKit.DressKeyBadge(left)
	l1 = left
	local x = BADGE + TAB_GAP
	for index, name in NewsRules.Sections do
		local arrow = MenuKit.ArrowTab(area, (S.Tabs :: any)[name] or name, 24)
		arrow.frame.Name = "Tab" .. name
		arrow.setWidth(TAB_WIDTHS[index] or 200)
		arrow.frame.Position = UDim2.fromOffset(x, 0)
		x += (TAB_WIDTHS[index] or 200) + TAB_GAP
		arrow.hit.Activated:Connect(function()
			if index ~= section then
				Feedback.Play("UiTab")
				showSection(index, true)
			end
		end)
		tabs[index] = arrow
	end
	local right = RefonteKit.KeyBadge(area, Enum.KeyCode.ButtonR1, nil, {
		Position = UDim2.fromOffset(x, 5),
		Size = UDim2.fromOffset(BADGE, BADGE),
		ZIndex = 26,
	})
	CarnetKit.DressKeyBadge(right)
	r1 = right
	intro = MenuKit.Text(area, {
		Name = "Intro",
		Position = UDim2.fromOffset(4, 52),
		Size = UDim2.new(1, -8, 0, 32),
		FontFace = F.Hand,
		TextSize = 24,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
	})
	TextCaps.Floor(intro :: TextLabel, 18)
	-- Feuille de papier épinglée, fiches en liste qui défile.
	local sheet = make("Frame", {
		Name = "Sheet",
		Position = UDim2.fromOffset(0, SHEET_TOP),
		Size = UDim2.new(1, 0, 1, -SHEET_TOP),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, area) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, sheet)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(K.PaperLight, K.Paper) }, sheet)
	Components.stroke(sheet, K.PaperEdge, 1.5, "Edge")
	for _, px in { 0, 1 } do
		MenuKit.Pin(sheet, UDim2.new(px, if px == 0 then 10 else -10, 0, 8), 9)
	end
	local scroller = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(12, 20),
		Size = UDim2.new(1, -24, 1, -32),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = K.Brass,
		Selectable = false,
		ZIndex = 6,
	}, sheet) :: ScrollingFrame
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, 10),
	}, scroller)
	make("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
		PaddingLeft = UDim.new(0, 8),
	}, scroller)
	list = scroller
	emptyLabel = MenuKit.Text(sheet, {
		Name = "Empty",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0.84, 0, 0, 90),
		FontFace = F.Hand,
		TextSize = 28,
		TextColor3 = K.InkSoft,
		TextWrapped = true,
		Visible = false,
		ZIndex = 7,
	})
	TextCaps.Floor(emptyLabel :: TextLabel, 20)
	MenuKit.InteractiveAll(win.frame)
	TextCaps.Follow(scaled.root, scaled.scale)
	Components.connect(deps.input, "DeviceChanged", function()
		refreshHints(true)
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		refreshHints(true)
	end)
end

-- ===== API =====

function NewsPage.Init(dependencies: Deps?)
	if screen then
		return
	end
	deps = dependencies or {}
	if deps.getUiScalePreference then
		scalePreference = deps.getUiScalePreference
	end
	build()
end

function NewsPage.Open(options: OpenOptions?)
	if screen == nil then
		NewsPage.Init(nil)
	end
	local win = window
	local scaled = screen
	if win == nil or scaled == nil then
		return
	end
	local opts: OpenOptions = options or {}
	if opts.getUiScalePreference then
		scalePreference = opts.getUiScalePreference
	end
	scaled.refresh()
	onClosed = opts.onClosed
	hintKey = ""
	showSection(NewsRules.IndexOf(opts.section or "New"), false)
	win.open(firstChoice())
end

function NewsPage.Close()
	local win = window
	if win and win.isOpen() then
		win.close()
	end
end

function NewsPage.IsOpen(): boolean
	return window ~= nil and (window :: RefonteKit.Window).isOpen()
end

function NewsPage.OwnsInput(): boolean
	return NewsPage.IsOpen() or os.clock() - closedAt < INPUT_GRACE
end

return NewsPage
