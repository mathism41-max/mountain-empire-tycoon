--!strict
-- DailyQuestsView : page « Du jour » du carnet de Steve (quêtes du jour, DEC-118 L, DEC-113 A) : 3 à 5 quêtes avec leur progression, leur récompense, leur état (en cours, réussie, reçue) et le temps avant la remise à zéro. Propriétaire : ui-ux.
-- Vue PURE : aucun Remote. Le Lead Luau fournit le modèle (QuestService, lot G5), envoie la réclamation dans
-- `callbacks.onClaim(id)` puis rappelle `Update(model)`. Règles pures : UI/DailyQuestsRules (tests/unit/LaunchShopUi.spec).
-- Textes : Strings.DailyQuests et Strings.Quests (titres par `titleKey`).
--
-- Carnet A (DEC-113, maquette docs/ui/maquettes/menus-v2/A-quetes.png ; socle UI/MenuKit, comme UI/StoryJournal) :
-- couverture de cuir à coins de laiton, titre « Quêtes » doré, intercalaires « Histoire » · « Du jour » (le 1er
-- n'existe que si `callbacks.onOpenStory` est fourni : il ferme cette page et ouvre le journal de l'histoire, pour que
-- les deux pages se lisent comme un seul carnet sans toucher au code de StoryJournal), bouton Fermer, barre d'aides.
-- Passe anti-IA (MENUS_V2 §9) : à gauche UNE quête en grand (titre manuscrit, gros chiffre entouré au crayon, ticket de
-- récompense, « Réclamer » en laiton, tampon « RÉUSSIE » ou « REÇU ») ; à droite une ligne par quête (case au crayon,
-- titre, compte ou « Réclamer »), séparées par des traits de crayon, sans boîtes ; pense-bête de la remise à zéro.
-- Accent de l'écran : rouge du tampon (Quêtes, MENUS_V2 §9 point 6) ; jamais la couleur seule (mot + case).
-- Manette d'abord : fenêtre RefonteKit.Window (SelectionGroup, Rond / Retour arrière ferme) ; la 1re quête à réclamer
-- est choisie à l'ouverture ; croix haut / bas change de ligne (la page de gauche suit) ; Croix sur une ligne réussie
-- = réclamer (une seule pression) ; L1 / R1 (ou flèches du clavier) = Histoire. Souris : survol = détail, clic =
-- réclamer. Toucher : toucher une ligne = détail, toucher une ligne réussie ou « Réclamer » = réclamer.
-- Réduire les mouvements : ni cascade ni tampon qui s'imprime (les sons restent).
--
-- API (branchement : Lead Luau) :
--   DailyQuestsView.Init(deps?)             -- facultatif : { input?, getUiScalePreference?, uiScaleChanged? }
--   DailyQuestsView.Show(model, callbacks)  -- model = { daily = { { id, titleKey, progress, goal, rewardText?, done,
--                                           --   claimed } }, resetsAt: number } ; callbacks = { onClaim(id),
--                                           --   onClose?(), onOpenStory?() }
--   DailyQuestsView.Update(model)
--   DailyQuestsView.Hide()                  -- fermeture par le code (n'appelle pas onClose)
--   DailyQuestsView.ClearPending(id?)       -- réclamation refusée : le bouton redevient actif
--   DailyQuestsView.IsOpen(): boolean
-- Branchement réel (ui-ux, 2026-12-11) : UI/DailyQuestsBook (Controllers/QuestController.GetViewModel), ouvert par
-- l'intercalaire « Du jour » d'UI/StoryJournal ; `model.emptyText` : page vide avant l'ouverture du tableau.
-- `resetsAt` : secondes, horloge du serveur (Workspace:GetServerTimeNow()). Pour QJ20 (objectif en centimes), le titre
-- et le compte sont des montants (Format.Money).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Format = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("Format"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local DailyQuestsRules = require(script.Parent:WaitForChild("DailyQuestsRules"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local F = CarnetTheme.Fonts
local D = Strings.DailyQuests
local make = Components.make

local DISPLAY_ORDER = 18 -- même étage que le carnet de l'histoire (jamais ouverts ensemble)
local WINDOW = Vector2.new(1060, 590) -- pixels de référence 1280 × 720
local PAGES_TOP = 74
local PAGES_BOTTOM = 60
local MARGIN_X = 52 -- marge rouge de la page de gauche
local ROW_H = 66
local TAB_TINTS = { Color3.fromHex("EFE0BC"), Color3.fromHex("E9D6AA") }

export type Quest = DailyQuestsRules.Quest
-- `emptyText` (2026-12-11) : phrase de la page sans quête (nil : Strings.DailyQuests.Empty).
export type Model = { daily: { Quest }, resetsAt: number?, emptyText: string? }
export type Callbacks = {
	onClaim: (id: string) -> (),
	onClose: (() -> ())?,
	-- Intercalaire « Histoire » (L1 / R1, flèches, clic) : cette page se ferme, puis le journal s'ouvre ; `direction`
	-- -1 = L1 / flèche gauche, +1 = R1 / flèche droite / clic (UI/StoryJournal via UI/DailyQuestsBook).
	onOpenStory: ((direction: number?) -> ())?,
}
export type Deps = { input: any?, getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

type Row = {
	button: TextButton,
	box: Frame?,
	title: TextLabel,
	right: TextLabel,
	underline: Frame,
	state: string,
}

local DailyQuestsView = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local callbacks: Callbacks? = nil
local quests: { Quest } = {}
local resetsAt: any = nil
local emptyText: string? = nil -- phrase de la page vide (tableau pas encore ouvert : quand les quêtes arrivent)
local shownAt = -math.huge -- os.clock() de la dernière ouverture (garde de la pression qui a ouvert la page)
local selectedId: string? = nil
local pending: { [string]: number } = {} -- réclamations envoyées (os.clock)
local claimedBefore: { [string]: boolean } = {}
local closingByCode = false
local tickerRunning = false
local inputConnection: RBXScriptConnection? = nil

-- Objets de la page
local storyTab: MenuKit.PaperTab? = nil
local tabKeys: { TextButton } = {}
local hintBar: MenuKit.HintBar? = nil
local closeButton: MenuKit.CloseButton? = nil
local focalTitle: TextLabel
local focalCount: TextLabel
local focalRing: Frame
local focalReward: Frame
local focalRewardText: TextLabel
local focalStamp: TextLabel
local claimButton: TextButton
local listHost: Frame
local resetNote: TextLabel
local rows: { [string]: Row } = {}
local rowsKey = ""
local hintKey = ""

local function now(): number
	local ok, value = pcall(function(): number
		return Workspace:GetServerTimeNow()
	end)
	return if ok then value else os.time()
end

local function device(): string
	return RefonteKit.Device(deps.input)
end

local function find(id: string?): Quest?
	if id == nil then
		return nil
	end
	for _, quest in quests do
		if quest.id == id then
			return quest
		end
	end
	return nil
end

-- Nombre affiché : montant pour les quêtes d'argent (centimes), sinon chiffres groupés.
local function amount(quest: Quest, value: number): string
	if DailyQuestsRules.IsMoney(quest.titleKey) then
		return Format.Money(value)
	end
	return DailyQuestsRules.Group(value)
end

local function titleOf(quest: Quest): string
	return Strings.QuestTitle(quest.titleKey, amount(quest, quest.goal))
end

local function countOf(quest: Quest): string
	local count, goal = DailyQuestsRules.Count(quest)
	if DailyQuestsRules.IsMoney(quest.titleKey) then
		return Strings.Fill(D.Count, { n = Format.MoneyShort(count), goal = Format.MoneyShort(goal) })
	end
	return Strings.Fill(D.Count, { n = DailyQuestsRules.Group(count), goal = DailyQuestsRules.Group(goal) })
end

local function isPending(id: string): boolean
	local since = pending[id]
	return since ~= nil and os.clock() - since <= DailyQuestsRules.ClaimTimeout
end

-- ===== Réclamer =====

local function claim(id: string)
	local quest = find(id)
	local current = callbacks
	if quest == nil or current == nil then
		return
	end
	if DailyQuestsRules.State(quest) ~= "Ready" then
		Feedback.Play("Refuse")
		return
	end
	if isPending(id) then
		return
	end
	pending[id] = os.clock()
	Feedback.Play("UiConfirm")
	DailyQuestsView.Refresh()
	task.spawn(current.onClaim, id)
end

-- ===== Page de gauche : la quête en grand =====

local function printStamp(stamp: TextLabel)
	if Components.reducedMotion() then
		return
	end
	local scale = stamp:FindFirstChild("PrintScale") :: UIScale?
	if scale == nil then
		scale = make("UIScale", { Name = "PrintScale", Scale = 1 }, stamp) :: UIScale
	end
	local s = scale :: UIScale
	s.Scale = 1.3
	TweenService:Create(s, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function renderFocal()
	local focusId = DailyQuestsRules.Focus(quests, selectedId)
	local quest = find(focusId)
	local remaining = DailyQuestsRules.Remaining(resetsAt, now())
	local hours, minutes = DailyQuestsRules.Split(remaining)
	if #quests == 0 or DailyQuestsRules.AllClaimed(quests) then
		-- Rien à faire aujourd'hui : une phrase en grand, le temps avant les prochaines quêtes dessous.
		focalTitle.Text = if #quests == 0 then emptyText or D.Empty else D.AllDone
		focalCount.Text = if remaining > 0 then Strings.QuestReset(hours, minutes) else ""
		focalCount.FontFace = F.Hand
		focalCount.TextSize = 30
		focalRing.Visible = false
		focalReward.Visible = false
		focalStamp.Visible = false
		claimButton.Visible = false
		return
	end
	if quest == nil then
		return
	end
	local state = DailyQuestsRules.State(quest)
	focalTitle.Text = titleOf(quest)
	focalCount.Text = countOf(quest)
	focalCount.FontFace = F.Numbers
	focalCount.TextSize = 60
	focalRing.Visible = true
	focalReward.Visible = quest.rewardText ~= nil
	focalRewardText.Text = if quest.rewardText then Strings.Fill(D.Reward, { reward = quest.rewardText }) else ""
	if state == "Progress" then
		focalStamp.Visible = false
	else
		focalStamp.Visible = true
		focalStamp.Text = if state == "Ready" then D.Ready else D.Claimed
		focalStamp.TextColor3 = if state == "Ready" then K.RedInk else K.ForestInk
		local edge = focalStamp:FindFirstChild("Ink") :: UIStroke?
		if edge then
			edge.Color = focalStamp.TextColor3
		end
	end
	claimButton.Visible = state == "Ready"
	claimButton.Text = if isPending(quest.id) then D.Claiming else D.Claim
	claimButton:SetAttribute("MET_QuestId", quest.id)
end

-- ===== Page de droite : une ligne par quête =====

local function clearRows()
	for _, row in rows do
		row.button:Destroy()
	end
	table.clear(rows)
end

local function fillRow(row: Row, quest: Quest)
	local state = DailyQuestsRules.State(quest)
	row.title.Text = titleOf(quest)
	row.title.TextColor3 = if state == "Claimed" then K.InkSoft else K.Ink
	if row.box == nil or row.state ~= state then
		if row.box then
			(row.box :: Frame):Destroy()
		end
		row.box = MenuKit.Checkbox(
			row.button,
			if state == "Claimed" then "Done" elseif state == "Ready" then "Current" else "Todo",
			{
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 6, 0.5, 0),
				Size = UDim2.fromOffset(26, 26),
				ZIndex = 7,
			}
		)
		row.state = state
	end
	if state == "Ready" then
		row.right.Text = if isPending(quest.id) then D.Claiming else D.Claim
		row.right.FontFace = F.Hand
		row.right.TextColor3 = K.RedInk
		row.underline.Visible = true
	elseif state == "Claimed" then
		row.right.Text = D.Claimed
		row.right.FontFace = F.Stamp
		row.right.TextColor3 = K.ForestInk
		row.underline.Visible = false
	else
		row.right.Text = countOf(quest)
		row.right.FontFace = F.Numbers
		row.right.TextColor3 = K.Ink
		row.underline.Visible = false
	end
end

local function makeRow(quest: Quest, order: number): Row
	local button = make("TextButton", {
		Name = `Quest_{quest.id}`,
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Selectable = true,
		Size = UDim2.new(1, 0, 0, ROW_H),
		LayoutOrder = order,
		Text = "",
		ZIndex = 6,
	}, listHost) :: TextButton
	button:SetAttribute(Components.BlocksPointer, true)
	local title = MenuKit.Text(button, {
		Name = "Title",
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -(44 + 150), 1, 0),
		FontFace = F.Hand,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 7,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 26 }, title)
	local right = MenuKit.Text(button, {
		Name = "Right",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -6, 0.5, 0),
		Size = UDim2.fromOffset(140, 36),
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 7,
	})
	local underline = make("Frame", {
		Name = "Underline",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -6, 1, -12),
		Size = UDim2.fromOffset(104, 2),
		BackgroundColor3 = K.RedInk,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 7,
	}, button) :: Frame
	-- Trait de crayon sous la ligne (séparation sans boîte).
	make("Frame", {
		Name = "Pencil",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, 0),
		Size = UDim2.new(1, -8, 0, 1),
		Rotation = if order % 2 == 0 then 0.3 else -0.3,
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.65,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, button)
	local id = quest.id
	local function focus()
		if selectedId ~= id then
			selectedId = id
			renderFocal()
			hintKey = ""
			DailyQuestsView.RefreshHints()
		end
	end
	button.SelectionGained:Connect(focus)
	button.MouseEnter:Connect(focus)
	button.Activated:Connect(function()
		local current = find(id)
		if current and DailyQuestsRules.State(current) == "Ready" then
			claim(id)
		else
			focus()
		end
	end)
	local row: Row = { button = button, title = title, right = right, underline = underline, state = "" }
	return row
end

local function syncRows()
	local ids: { string } = {}
	for _, quest in quests do
		table.insert(ids, quest.id)
	end
	local key = table.concat(ids, "|")
	if key ~= rowsKey then
		rowsKey = key
		clearRows()
		for index, quest in quests do
			rows[quest.id] = makeRow(quest, index)
		end
		-- Voisins manette : haut / bas dans la liste ; gauche vers « Réclamer » de la page de gauche.
		for index, quest in quests do
			local button = rows[quest.id].button
			local above = quests[index - 1]
			local below = quests[index + 1]
			button.NextSelectionUp = if above then rows[above.id].button else nil
			button.NextSelectionDown = if below then rows[below.id].button else nil
			button.NextSelectionLeft = claimButton
		end
	end
	for _, quest in quests do
		fillRow(rows[quest.id], quest)
	end
	claimButton.NextSelectionRight = if selectedId and rows[selectedId] then rows[selectedId].button else nil
end

-- ===== Aides, intercalaires, minuteur =====

function DailyQuestsView.RefreshHints()
	local current = device()
	local focus = find(DailyQuestsRules.Focus(quests, selectedId))
	local canClaim = focus ~= nil and DailyQuestsRules.State(focus :: Quest) == "Ready"
	local hasStory = callbacks ~= nil and (callbacks :: Callbacks).onOpenStory ~= nil
	local key = `{current}|{canClaim}|{hasStory}`
	if key == hintKey then
		return
	end
	hintKey = key
	if hintBar then
		hintBar.set(
			DailyQuestsRules.Hints(canClaim, hasStory, D.Hints),
			current,
			if DailyQuestsRules.ReadyCount(quests) > 0 then D.HintsTouch else nil,
			Strings.MenusV2.Hints.ClickOr
		)
	end
	if closeButton then
		closeButton.set(current)
	end
	-- Glyphes autour des intercalaires : L1 / R1 à la manette, flèches au clavier, rien au toucher.
	for index, holder in tabKeys do
		for _, child in holder:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		holder.Visible = hasStory
		if hasStory then
			if current == "Gamepad" then
				MenuKit.PadGlyph(holder, if index == 1 then "ButtonL1" else "ButtonR1", 34)
			elseif current == "KeyboardMouse" then
				MenuKit.KeyCap(holder, if index == 1 then "Left" else "Right", 32)
			end
		end
	end
	if storyTab then
		storyTab.button.Visible = hasStory
	end
end

function DailyQuestsView.Refresh()
	if screen == nil then
		return
	end
	for id, since in pending do
		local quest = find(id)
		if (quest and quest.claimed) or os.clock() - since > DailyQuestsRules.ClaimTimeout then
			pending[id] = nil
		end
	end
	syncRows()
	renderFocal()
	local remaining = DailyQuestsRules.Remaining(resetsAt, now())
	local hours, minutes = DailyQuestsRules.Split(remaining)
	resetNote.Visible = remaining > 0 and #quests > 0 and not DailyQuestsRules.AllClaimed(quests)
	resetNote.Text = Strings.QuestReset(hours, minutes)
	-- Aucune quête : le bouton Fermer devient choisissable (jamais un écran sans rien de sélectionné à la manette).
	if closeButton then
		closeButton.button.Selectable = #quests == 0
	end
	DailyQuestsView.RefreshHints()
end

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
			pcall(DailyQuestsView.Refresh)
			task.wait(1)
		end
		tickerRunning = false
	end)
end

-- `direction` : -1 = L1 / flèche gauche (le journal revient sur sa dernière page), +1 ou nil = R1, flèche droite,
-- intercalaire « Histoire » (1re page). Ajout du 2026-12-11 (UI/StoryJournal, onglet « Du jour »).
local function openStory(direction: number?)
	local current = callbacks
	if current == nil or current.onOpenStory == nil then
		return
	end
	-- La pression L1 / R1 qui vient d'ouvrir cette page depuis le journal ne la referme pas aussitôt.
	if os.clock() - shownAt < 0.2 then
		return
	end
	Feedback.Play("UiTab")
	local open = current.onOpenStory :: (number?) -> ()
	DailyQuestsView.Hide()
	task.spawn(open, direction)
end

-- ===== Construction =====

local function build()
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local scaled = Components.scaledScreen(
		playerGui,
		"MET_DailyQuests",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = scaled
	scaled.gui.Enabled = true -- la fenêtre (voile) porte la visibilité
	local win = RefonteKit.Window(scaled.root, "DailyQuests", WINDOW, {
		onClose = function()
			local byCode = closingByCode
			closingByCode = false
			if inputConnection then
				inputConnection:Disconnect()
				inputConnection = nil
			end
			local current = callbacks
			if not byCode and current and current.onClose then
				task.spawn(current.onClose)
			end
		end,
		onTab = function(direction: number)
			openStory(direction)
		end,
	})
	window = win
	local box = win.frame
	win.body.Visible = false
	-- Couverture du carnet à la place du cadre de bois de la fenêtre.
	for _, child in box:GetChildren() do
		if child:IsA("UICorner") or (child:IsA("UIStroke") and child.Name == "Wood") then
			child:Destroy()
		elseif child.Name == "Sign" and child:IsA("GuiObject") then
			child.Visible = false
		end
	end
	MenuKit.DressBook(box)

	MenuKit.Text(box, {
		Name = "Title",
		Position = UDim2.fromOffset(36, 12),
		Size = UDim2.fromOffset(240, 54),
		FontFace = F.Hand,
		TextSize = 42,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = D.Title,
		ZIndex = 25,
	})

	-- Intercalaires : [L1 / ←] Histoire · Du jour [R1 / →].
	local tabsBar = make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, -30, 0, PAGES_TOP),
		Size = UDim2.fromOffset(520, 54),
		ZIndex = 24,
	}, box) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, tabsBar)
	for side = 1, 2 do
		local holder = make("TextButton", {
			Name = if side == 1 then "KeyBefore" else "KeyAfter",
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 40),
			LayoutOrder = if side == 1 then 0 else 3,
			Selectable = false,
			Text = "",
			ZIndex = 24,
		}, tabsBar) :: TextButton
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, holder)
		holder.Activated:Connect(function()
			openStory(if side == 1 then -1 else 1)
		end)
		tabKeys[side] = holder
	end
	local story = MenuKit.PaperTab(tabsBar, D.TabStory, TAB_TINTS[1], 1)
	story.button.ZIndex = 24
	story.button.Activated:Connect(function()
		openStory(1)
	end)
	storyTab = story
	local daily = MenuKit.PaperTab(tabsBar, D.TabDaily, TAB_TINTS[2], 2)
	daily.button.ZIndex = 24
	daily.setActive(true)

	local close = MenuKit.CloseButton(
		box,
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -30, 0, 14),
			ZIndex = 26,
		},
		K.LeatherDark,
		function()
			win.close()
		end
	)
	close.button.SelectionImageObject = MenuKit.SelectionImage()
	closeButton = close

	-- Double page.
	local spread = make("Frame", {
		Name = "Spread",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(24, PAGES_TOP),
		Size = UDim2.new(1, -48, 1, -(PAGES_TOP + PAGES_BOTTOM)),
		ZIndex = 22,
	}, box) :: Frame
	local linesH = WINDOW.Y - PAGES_TOP - PAGES_BOTTOM
	local left = MenuKit.BookPage(spread, { Size = UDim2.new(0.5, 0, 1, 0), ZIndex = 22 }, "Left", MARGIN_X, linesH)
	local right = MenuKit.BookPage(spread, {
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		ZIndex = 22,
	}, "Right", nil, linesH)
	make("Frame", {
		Name = "Spine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 18, 1, 0),
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, spread)

	-- Page de gauche : la quête en grand.
	local lp = left.frame
	focalTitle = MenuKit.Text(lp, {
		Name = "FocalTitle",
		Position = UDim2.fromOffset(MARGIN_X + 18, 36),
		Size = UDim2.new(1, -(MARGIN_X + 18 + 130), 0, 104),
		FontFace = F.Hand,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 24,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 46 }, focalTitle)
	focalStamp = MenuKit.Stamp(lp, D.Ready, K.RedInk, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 18),
		Rotation = -6,
		TextSize = 26,
		Size = UDim2.fromOffset(0, 40),
		Visible = false,
		ZIndex = 26,
	})
	focalRing = make("Frame", {
		Name = "PencilRing",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, MARGIN_X / 2, 0, 196),
		Size = UDim2.fromOffset(250, 92),
		Rotation = -3,
		BackgroundTransparency = 1,
		ZIndex = 24,
	}, lp) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, focalRing)
	local ring = Components.stroke(focalRing, K.InkSoft, 2, "Pencil")
	ring.Transparency = 0.3
	focalCount = MenuKit.Text(lp, {
		Name = "FocalCount",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, MARGIN_X / 2, 0, 196),
		Size = UDim2.new(1, -(MARGIN_X + 40), 0, 80),
		FontFace = F.Numbers,
		TextSize = 60,
		TextColor3 = K.Ink,
		TextWrapped = true,
		ZIndex = 25,
	})
	focalReward = make("Frame", {
		Name = "RewardTicket",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, MARGIN_X / 2, 0, 262),
		Size = UDim2.new(1, -(MARGIN_X + 70), 0, 50),
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 24,
	}, lp) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 5) }, focalReward)
	MenuKit.Dashed(focalReward, K.Leather, 2, 0.35)
	focalRewardText = MenuKit.Text(focalReward, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextScaled = true,
		TextWrapped = true, -- 2026-12-11 : « coffre · éclats · XP » tient sur 2 lignes au lieu de rapetisser
		TextColor3 = K.GoldInk,
		ZIndex = 25,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 24 }, focalRewardText)
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, focalRewardText)
	claimButton = make("TextButton", {
		Name = "Claim",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, MARGIN_X / 2, 1, -24),
		Size = UDim2.fromOffset(270, 62),
		AutoButtonColor = false,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		Selectable = true,
		FontFace = F.Hand,
		TextSize = 32,
		TextColor3 = K.Ink,
		Text = D.Claim,
		Visible = false,
		ZIndex = 25,
	}, lp) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, claimButton)
	make("UIGradient", { Color = ColorSequence.new(K.BrassLight, K.Brass), Rotation = 90 }, claimButton)
	Components.stroke(claimButton, K.BrassDark, 2, "Edge")
	claimButton:SetAttribute(Components.BlocksPointer, true)
	claimButton.Activated:Connect(function()
		local id = claimButton:GetAttribute("MET_QuestId")
		if typeof(id) == "string" then
			claim(id)
		end
	end)

	-- Page de droite : la liste, puis le pense-bête de la remise à zéro.
	listHost = make("Frame", {
		Name = "List",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(30, 22),
		Size = UDim2.new(1, -54, 1, -96),
		ZIndex = 24,
	}, right.frame) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	}, listHost)
	resetNote = MenuKit.Text(right.frame, {
		Name = "ResetNote",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 30, 1, -18),
		Size = UDim2.new(1, -60, 0, 36),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -1, -- objet feuille, hors de toute liste qui découpe
		ZIndex = 24,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 24 }, resetNote)

	hintBar = MenuKit.HintBar(box, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -120, 0, 38),
		ZIndex = 26,
	}, K.Stitch)
	MenuKit.InteractiveAll(box)
	Components.connect(deps.input, "DeviceChanged", function()
		hintKey = ""
		if win.isOpen() then
			DailyQuestsView.Refresh()
		end
	end)
end

-- ===== API =====

function DailyQuestsView.Init(dependencies: Deps?)
	if screen then
		return
	end
	deps = dependencies or {}
	build()
end

local function applyModel(model: any)
	local before = DailyQuestsRules.ClaimedSet(quests)
	quests = DailyQuestsRules.Sanitize(if typeof(model) == "table" then model.daily else nil)
	resetsAt = if typeof(model) == "table" then model.resetsAt else nil
	emptyText = if typeof(model) == "table" and typeof(model.emptyText) == "string" then model.emptyText else nil
	if selectedId and find(selectedId) == nil then
		selectedId = nil
	end
	return DailyQuestsRules.NewlyClaimed(before, quests)
end

function DailyQuestsView.Show(model: Model, newCallbacks: Callbacks)
	if screen == nil then
		DailyQuestsView.Init(nil)
	end
	local win = window
	if win == nil then
		return
	end
	callbacks = newCallbacks
	local wasOpen = win.isOpen()
	applyModel(model)
	if not wasOpen then
		selectedId = DailyQuestsRules.FirstChoice(quests)
		shownAt = os.clock()
	end
	hintKey = ""
	DailyQuestsView.Refresh()
	local target: GuiObject? = if selectedId and rows[selectedId]
		then rows[selectedId].button
		elseif closeButton then closeButton.button
		else nil
	win.open(target)
	if not wasOpen then
		-- Clavier : flèches gauche / droite vers l'Histoire (L1 / R1 passent par la fenêtre).
		inputConnection = UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if processed then
				return
			end
			if input.KeyCode == Enum.KeyCode.Left then
				openStory(-1)
			elseif input.KeyCode == Enum.KeyCode.Right then
				openStory(1)
			end
		end)
		-- Entrée en cascade (MENUS_V2 §9) : la quête en grand puis le pense-bête (< 0,5 s).
		MenuKit.Cascade({ focalTitle, focalStamp, resetNote } :: { GuiObject? }, 10)
	end
	startTicker()
end

function DailyQuestsView.Update(model: Model)
	local newly = applyModel(model)
	local win = window
	if win == nil or not win.isOpen() then
		return
	end
	DailyQuestsView.Refresh()
	for _, id in newly do
		local row = rows[id]
		Feedback.Play("ObjectiveReward", { gui = if row then row.button else nil })
		if DailyQuestsRules.Focus(quests, selectedId) == id and focalStamp.Visible then
			printStamp(focalStamp)
		end
	end
	-- La sélection manette ne reste jamais dans le vide (ligne disparue au changement de jour).
	local selected = GuiService.SelectedObject
	if device() == "Gamepad" and (selected == nil or not selected:IsDescendantOf(win.frame)) then
		local first = DailyQuestsRules.FirstChoice(quests)
		win.select(if first and rows[first] then rows[first].button else nil)
	end
end

function DailyQuestsView.Hide()
	local win = window
	if win and win.isOpen() then
		closingByCode = true
		win.close()
	end
end

-- Réclamation refusée par le serveur (2026-12-11, UI/DailyQuestsBook) : « Patiente… » redevient « Réclamer » tout de
-- suite (nil : toutes les réclamations en attente). Le message de refus est affiché par UI/Refonte.
function DailyQuestsView.ClearPending(id: string?)
	if id then
		pending[id] = nil
	else
		table.clear(pending)
	end
	if window and window.isOpen() then
		DailyQuestsView.Refresh()
	end
end

function DailyQuestsView.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

return DailyQuestsView
