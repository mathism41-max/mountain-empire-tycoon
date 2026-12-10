--!strict
-- ChestOddsView : fenêtre « Détails » des chances d'un coffre (DEC-118) : chaque objet avec sa chance, groupé par rareté (chance commune écrite une fois), « déjà possédé → N éclats », garantie chiffrée, chocolat de chance, variantes, mention d'arrondi ; message bienveillant à la place de l'achat pour un joueur restreint. Propriétaire : ui-ux.
-- Spécification : docs/ui/COFFRES_CHANCES_UI.md. Règles pures : UI/ChestOddsRules (tests/unit/ChestOddsUi.spec).
-- Règles :
-- - Affichage seulement : la vue (OddsView, contrat du serveur) vient du Lead ; rien n'est calculé ni envoyé ici.
--   Afficher = tirer (CHANCES_PAR_OBJET §2.2). Pas encore reçue : « Chargement des chances… » ; illisible : message.
-- - Ouverte AVANT tout achat ou ouverture : depuis le menu des coffres (UI/ChestPicker, bouton « Détails », Carré),
--   et depuis toute vitrine qui montre des coffres (même appel ChestOddsView.Open). Une fenêtre à la fois : l'appelant
--   ferme la sienne et la rouvre dans `onBack` (comme UI/ChestHistory).
-- - Mise à jour EN DIRECT (Update) : tasse de chocolat bue ou finie, garantie qui avance, objet obtenu entre-temps.
-- - Manette : chaque ligne est sélectionnable (haut / bas fait défiler, la liste suit) ; croix gauche / droite et
--   L1 / R1 sautent d'une rareté à l'autre ; Triangle va au bouton d'achat s'il existe ; Rond ferme. Clavier : flèches
--   gauche / droite, molette, Retour arrière. Tactile et souris : glisser, bouton « Fermer » (≥ 44 px).
-- - Lisible à 2-3 m : textes ≥ 18 px de référence (1280 × 720) ; la rareté a toujours son MOT et ses losanges (jamais la
--   couleur seule).
--
-- API :
--   ChestOddsView.Init(deps)
--   ChestOddsView.Open(view?, options?)  -- view : OddsView brute du serveur (nil = chargement) ; options : Options
--   ChestOddsView.Update(view, notes?)   -- nouvelle vue du même coffre (sans effet si fermée ou autre coffre)
--   ChestOddsView.SetBuy(buy)            -- état du bouton d'achat (UI/ChestLaunchRules.BuyView), en direct
--   ChestOddsView.ServerOff()           -- 2026-12-10 : refus « Unavailable » du serveur (« Les coffres arrivent bientôt. »)
--   ChestOddsView.Close(silent?) / IsOpen() / Kind(): string?  -- silent : sans rappeler onBack (achat réussi)
-- DEC-123 (achat en € du jeu, docs/ui/COFFRES_ACHAT_UI.md) : bouton « Acheter · 12 345 € » ; solde insuffisant : grisé
-- + « Il te manque X € » à côté ; en cours : « Achat en cours… » ; restreint : message bienveillant. Triangle ACHÈTE
-- (une pression) quand le bouton est prêt ; Croix aussi, une fois le bouton choisi (bas depuis la dernière ligne).
-- QA m-8 : sans réponse du serveur après ChestOddsRules.LoadTimeout s, « Chances indisponibles pour le moment » et repli
-- sur les chances par rareté de la Config (options.fallback) ; jamais d'achat sur ce repli.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestLaunchRules = require(script.Parent:WaitForChild("ChestLaunchRules"))
local ChestOddsRules = require(script.Parent:WaitForChild("ChestOddsRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local make = Components.make

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

export type Options = {
	kind: string?, -- genre du coffre attendu (titre et Update pendant le chargement)
	kindName: string?, -- nom affiché ; sinon Strings.Chest.Kinds[kind]
	notes: { string }?, -- lignes « Variantes » (givré, diamant, objet secret), déjà écrites par l'appelant
	onBack: (() -> ())?, -- rappelé à la fermeture (retour à l'écran qui a ouvert la fenêtre)
	onBuy: (() -> ())?, -- bouton d'achat (vitrine) ; jamais montré à un joueur restreint
	buyText: string?, -- texte du bouton d'achat (prix) ; sinon « Acheter »
	buy: ChestLaunchRules.BuyView?, -- DEC-123 : état du bouton d'achat (prioritaire sur buyText) ; SetBuy le change
	fallback: any?, -- QA m-8 : vue de repli (ChestOddsRules.FromConfig), montrée si le serveur ne répond pas
	english: boolean?, -- textes anglais (Strings.Odds.English)
}

local DISPLAY_ORDER = 18 -- même rang que le menu des coffres et l'historique (jamais ouverts ensemble)
local WINDOW_SIZE = Vector2.new(760, 590) -- pixels de référence 1280 × 720
local GROUP_H = 64
local GROUP_H_SHORT = 40
local ITEM_H = 52
local ITEM_H_SHORT = 38
local NOTE_H = 36
local PAD = 6 -- espace entre les lignes (UIListLayout)
local INFO_LINE_H = 24
local FOOTER_HINT_H = 28
local FOOTER_ACTION_H = 48
local FOOTER_ROUNDED_H = 26

local ChestOddsView = {}

local deps: Deps = {}
local built = false
local gui: ScreenGui
local window: RefonteKit.Window
local kindLabel: TextLabel
local pityLabel: TextLabel
local luckLabel: TextLabel
local list: ScrollingFrame
local status: TextLabel
local roundedLabel: TextLabel
local restrictedLabel: TextLabel
local buyButton: TextButton
local buyBadge: RefonteKit.KeyBadge
local buyNote: TextLabel
local closeButton: TextButton
local closeBadge: RefonteKit.KeyBadge
local hint: TextLabel
local selectionTemplate: Frame

local options: Options = {}
local current: ChestOddsRules.View? = nil
local currentKind: string? = nil
local broken = false -- vue reçue mais illisible : message d'excuse au lieu de « Chargement »
local timedOut = false -- QA m-8 : aucune réponse du serveur à temps (repli Config ou message seul)
local serverOff = false -- 2026-12-10 : refus « Unavailable » de ChestOddsRequest (coffres éteints) : « arrivent bientôt »
local openToken = 0 -- chaque ouverture annule le délai d'attente de la précédente
local silentClose = false -- Close(true) : fermeture sans onBack (achat réussi : l'ouverture du coffre prend la main)
local rowsData: { ChestOddsRules.Row } = {}
local rowObjects: { GuiObject } = {}
local rowOffsets: { number } = {} -- position verticale de chaque ligne dans la liste (pixels de référence)
local inputConnection: RBXScriptConnection? = nil

local function texts(): any
	return if options.english then Strings.Odds.English else Strings.Odds
end

local function kindName(kind: string?): string
	if options.kindName then
		return options.kindName
	end
	if kind == nil or kind == "" then
		return ""
	end
	local name = (Strings.Chest.Kinds :: any)[kind]
	return if typeof(name) == "string" then name else kind
end

local function makeSelectable(object: GuiObject)
	object.Selectable = true
	object.SelectionImageObject = selectionTemplate
end

-- ===== Lignes =====

local function rowHeight(row: ChestOddsRules.Row): number
	if row.kind == "Group" then
		return if row.detail then GROUP_H else GROUP_H_SHORT
	end
	return if row.detail then ITEM_H else ITEM_H_SHORT
end

local function buildGroupRow(parent: Instance, row: ChestOddsRules.Row, order: number): Frame
	local frame = make("Frame", {
		Name = `Group{order}`,
		Size = UDim2.new(1, -14, 0, rowHeight(row)),
		LayoutOrder = order,
		ZIndex = 24,
	}, parent) :: Frame
	CarnetKit.Cartouche(frame, K.Leather, K.PaperShade)
	make("Frame", {
		Name = "RarityBar",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0, 10, 1, 0),
		BackgroundColor3 = RarityRevealRules.Color(row.rarity),
		BorderSizePixel = 0,
		ZIndex = 25,
	}, frame)
	Components.label(frame, {
		Name = "Title",
		Position = UDim2.fromOffset(22, 4),
		Size = UDim2.new(1, -32, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = row.title,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 25,
	}, 24)
	if row.detail then
		Components.label(frame, {
			Name = "Detail",
			Position = UDim2.fromOffset(22, 34),
			Size = UDim2.new(1, -32, 0, 24),
			FontFace = F.BodyBold,
			TextColor3 = K.InkSoft,
			Text = row.detail,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 25,
		}, 19)
	end
	makeSelectable(frame)
	return frame
end

local function buildItemRow(parent: Instance, row: ChestOddsRules.Row, order: number): Frame
	local frame = make("Frame", {
		Name = `Item{order}`,
		Size = UDim2.new(1, -14, 0, rowHeight(row)),
		LayoutOrder = order,
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, frame)
	make("Frame", {
		Name = "RarityBar",
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(0, 4, 1, -12),
		BackgroundColor3 = RarityRevealRules.Color(row.rarity),
		BorderSizePixel = 0,
		ZIndex = 25,
	}, frame)
	local pctWidth = if row.pct then 170 else 0
	local name = Components.label(frame, {
		Name = "ItemName",
		Position = UDim2.fromOffset(22, 4),
		Size = UDim2.new(1, -(34 + pctWidth), 0, 28),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		Text = row.title,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 25,
	}, 21)
	name.AutoLocalize = false -- nom d'objet (identifiant du serveur en repli)
	if row.detail then
		Components.label(frame, {
			Name = "Detail",
			Position = UDim2.fromOffset(22, 30),
			Size = UDim2.new(1, -(34 + pctWidth), 0, 20),
			FontFace = F.Body,
			TextColor3 = if row.owned then K.GoldInk else K.InkSoft,
			Text = row.detail,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 25,
		}, 18)
	end
	if row.pct then
		Components.label(frame, {
			Name = "Pct",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(pctWidth - 10, 30),
			FontFace = F.Numbers,
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = row.pct,
			ZIndex = 25,
		}, 21)
	end
	makeSelectable(frame)
	return frame
end

local function buildNoteRow(parent: Instance, text: string, order: number, heading: boolean): Frame
	local frame = make("Frame", {
		Name = `Note{order}`,
		Size = UDim2.new(1, -14, 0, NOTE_H),
		LayoutOrder = order,
		BackgroundColor3 = if heading then K.PaperShade else K.PaperLight,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, parent) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, frame)
	Components.label(frame, {
		Name = "Text",
		Position = UDim2.fromOffset(22, 4),
		Size = UDim2.new(1, -32, 1, -8),
		FontFace = if heading then F.Hand else F.Body,
		TextColor3 = if heading then K.Ink else K.BlueInk,
		Text = text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 25,
	}, if heading then 22 else 19)
	makeSelectable(frame)
	return frame
end

local function clearRows()
	for _, object in rowObjects do
		object:Destroy()
	end
	table.clear(rowObjects)
	table.clear(rowsData)
	table.clear(rowOffsets)
end

-- Reconstruit la liste (hors de l'arbre puis rattachée d'un coup : ~120 lignes). `keep` : indice de la ligne à
-- resélectionner (mise à jour en direct), sinon la 1re.
local function fillRows(keep: number?)
	clearRows()
	local view = current
	local S = texts()
	local parent = list.Parent
	list.Parent = nil
	local y = PAD
	if view then
		local rows = ChestOddsRules.Rows(view, S, Strings.Rarity, Strings.ItemName)
		for order, row in rows do
			table.insert(rowsData, row)
			table.insert(rowOffsets, y)
			local object = if row.kind == "Group"
				then buildGroupRow(list, row, order)
				else buildItemRow(list, row, order)
			table.insert(rowObjects, object)
			y += rowHeight(row) + PAD
		end
		local notes = options.notes
		if notes and #notes > 0 then
			local base = #rows
			table.insert(rowOffsets, y)
			table.insert(rowObjects, buildNoteRow(list, S.Variants, base + 1, true))
			y += NOTE_H + PAD
			for index, line in notes do
				table.insert(rowOffsets, y)
				table.insert(rowObjects, buildNoteRow(list, line, base + 1 + index, false))
				y += NOTE_H + PAD
			end
		end
	end
	list.Parent = parent
	list.CanvasPosition = Vector2.zero
	for index, object in rowObjects do
		object.NextSelectionUp = rowObjects[index - 1]
		object.NextSelectionDown = if index < #rowObjects
			then rowObjects[index + 1]
			elseif buyButton.Visible then buyButton
			else nil
		object.NextSelectionLeft = object -- croix gauche / droite : saut de rareté (onInput), pas de sortie
		object.NextSelectionRight = object
	end
	buyButton.NextSelectionUp = rowObjects[#rowObjects]
	local target = if keep then rowObjects[math.clamp(keep, 1, math.max(1, #rowObjects))] else rowObjects[1]
	if target and keep and rowOffsets[keep] then
		list.CanvasPosition = Vector2.new(0, math.max(0, rowOffsets[math.clamp(keep, 1, #rowOffsets)] - 60))
	end
	window.select(target or status)
end

-- ===== En-tête, pied, états =====

local function layout()
	local view = current
	local S = texts()
	kindLabel.Text = kindName(if view and view.kind ~= "" then view.kind else currentKind)
	local pity = if view then ChestOddsRules.PityLines(view, S, Strings.Rarity) else {}
	local luck = if view then ChestOddsRules.LuckLines(view, S) else {}
	if timedOut and view then
		table.insert(pity, 1, S.TimeoutFallback) -- repli de la Config : dit clairement d'où viennent ces chances
	end
	pityLabel.TextColor3 = if timedOut then K.InkSoft else K.GoldInk
	pityLabel.Text = table.concat(pity, "\n")
	luckLabel.Text = table.concat(luck, "\n")
	local top = 42
	pityLabel.Position = UDim2.fromOffset(0, top)
	pityLabel.Size = UDim2.new(1, 0, 0, #pity * INFO_LINE_H)
	pityLabel.Visible = #pity > 0
	top += #pity * INFO_LINE_H
	luckLabel.Position = UDim2.fromOffset(0, top)
	luckLabel.Size = UDim2.new(1, 0, 0, #luck * INFO_LINE_H)
	luckLabel.Visible = #luck > 0
	top += #luck * INFO_LINE_H + 6
	-- Pied : aide de touches, zone d'action (achat ou message, « Fermer »), mention d'arrondi.
	-- DEC-123 : état du bouton (ChestLaunchRules.View) ; jamais d'achat sur le repli de la Config (chances par objet
	-- absentes) ni pendant le chargement.
	local buy = options.buy
	local buyRestricted = buy ~= nil and buy.state == "Restricted"
	local canBuy = options.onBuy ~= nil and view ~= nil and not timedOut and (buy == nil or buy.state ~= "Hidden")
	local area = if buyRestricted then "Restricted" else ChestOddsRules.BuyArea(view, canBuy)
	local enabled = buy == nil or buy.enabled
	buyButton.Visible = area == "Buy"
	buyButton.Text = if buy then buy.text else (options.buyText or S.Buy)
	buyButton.BackgroundColor3 = if enabled then CarnetKit.ButtonColors.Primary else CarnetKit.ButtonColors.Off
	buyButton.AutoButtonColor = enabled
	local note = if buy then buy.note else nil
	buyNote.Visible = area == "Buy" and note ~= nil
	buyNote.Text = note or ""
	buyBadge.set(RefonteKit.Device(deps.input))
	restrictedLabel.Visible = area == "Restricted"
	restrictedLabel.Text = S.Restricted
	closeButton.Text = S.Close
	local rounded = if view then ChestOddsRules.RoundedNote(view, S) else nil
	roundedLabel.Text = rounded or ""
	roundedLabel.Visible = rounded ~= nil
	local bottom = FOOTER_HINT_H + FOOTER_ACTION_H + 8 + (if rounded then FOOTER_ROUNDED_H else 0)
	roundedLabel.Position = UDim2.new(0, 0, 1, -(FOOTER_HINT_H + FOOTER_ACTION_H + 4))
	list.Position = UDim2.fromOffset(0, top)
	list.Size = UDim2.new(1, 0, 1, -(top + bottom))
	status.Position = UDim2.fromOffset(0, top + 20)
	if view == nil then
		status.Text = if serverOff
			then S.Off
			elseif broken then S.Unavailable
			elseif timedOut then S.Timeout
			else S.Loading
		status.Visible = true
	else
		status.Visible = false
	end
	local device = RefonteKit.Device(deps.input)
	hint.Text = (S.Hint :: any)[device] or ""
	closeBadge.set(device)
end

-- ===== Sauts de rareté =====

local function selectedIndex(): number
	local selected = GuiService.SelectedObject
	if selected then
		for index, object in rowObjects do
			if object == selected then
				return index
			end
		end
	end
	-- Souris ou toucher : la 1re ligne visible en haut de la liste.
	local scroll = list.CanvasPosition.Y
	for index, offset in rowOffsets do
		if offset >= scroll then
			return index
		end
	end
	return 1
end

local function jump(direction: number)
	if #rowsData == 0 then
		return
	end
	local from = math.min(selectedIndex(), #rowsData)
	local target = ChestOddsRules.JumpTarget(rowsData, from, direction)
	if target == nil then
		return
	end
	Feedback.Play("UiMove")
	list.CanvasPosition = Vector2.new(0, math.max(0, (rowOffsets[target] or 0) - PAD))
	window.select(rowObjects[target])
end

local function onInput(input: InputObject, processed: boolean)
	if not window.isOpen() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.DPadLeft or (key == Enum.KeyCode.Left and not processed) then
		jump(-1)
	elseif key == Enum.KeyCode.DPadRight or (key == Enum.KeyCode.Right and not processed) then
		jump(1)
	end
end

-- Achat (bouton, Croix sur le bouton, Triangle) : l'appelant décide de tout (prix, solde, en cours, sons, message) ;
-- ici, seulement les garde-fous d'affichage : chances par objet affichées, joueur non restreint, pas de repli.
local function pressBuy()
	local onBuy = options.onBuy
	if onBuy == nil or current == nil or timedOut or ChestOddsRules.Restricted(current) then
		return
	end
	if options.buy == nil then
		Feedback.Play("UiConfirm") -- ancien appel (vitrine sans état) : le son reste ici
	end
	task.spawn(onBuy)
end

-- ===== Construction =====

local function build(playerGui: Instance)
	local old = playerGui:FindFirstChild("MET_ChestOdds")
	if old then
		old:Destroy()
	end
	local screen = Components.scaledScreen(
		playerGui,
		"MET_ChestOdds",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	gui = screen.gui
	selectionTemplate = make("Frame", {
		Name = "OddsSelection",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 8, 1, 8),
		Position = UDim2.fromOffset(-4, -4),
	}) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, selectionTemplate)
	Components.stroke(selectionTemplate, K.Selection, 3, "Ring")
	window = RefonteKit.Window(screen.root, "ChestOdds", WINDOW_SIZE, {
		onClose = function()
			gui.Enabled = false
			if inputConnection then
				inputConnection:Disconnect()
				inputConnection = nil
			end
			clearRows()
			current = nil
			currentKind = nil
			broken = false
			timedOut = false
			openToken += 1
			local back = if silentClose then nil else options.onBack
			silentClose = false
			options = {}
			if back then
				task.defer(back)
			end
		end,
		onTab = jump, -- L1 / R1 : rareté précédente / suivante
		onAlt = function() -- Triangle : ACHÈTE (une pression ; le bouton porte la pastille Triangle et le prix)
			if buyButton.Visible then
				window.select(buyButton)
				pressBuy()
			end
		end,
	})
	CarnetKit.DressWindow(window)
	window.title.Text = Strings.Odds.Title
	local body = window.body :: Frame
	kindLabel = Components.label(body, {
		Name = "Kind",
		Position = UDim2.fromOffset(0, 10),
		Size = UDim2.new(1, 0, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 26)
	pityLabel = Components.label(body, {
		Name = "Pity",
		FontFace = F.BodyBold,
		TextColor3 = K.GoldInk,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 23,
	}, 19)
	luckLabel = Components.label(body, {
		Name = "Luck",
		FontFace = F.BodyBold,
		TextColor3 = K.ForestInk,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 23,
	}, 19)
	list = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = K.Leather,
		Selectable = false,
		ZIndex = 23,
	}, body) :: ScrollingFrame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, PAD),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top, -- jamais Center dans un ScrollingFrame (roblox-ui)
	}, list)
	make("UIPadding", { PaddingTop = UDim.new(0, PAD), PaddingBottom = UDim.new(0, PAD) }, list)
	status = Components.label(body, {
		Name = "Status",
		Size = UDim2.new(1, 0, 0, 60),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 24,
	}, 24)
	makeSelectable(status) -- chargement : la manette a quand même quelque chose de choisi
	roundedLabel = Components.label(body, {
		Name = "Rounded",
		AnchorPoint = Vector2.new(0, 1),
		Size = UDim2.new(1, 0, 0, FOOTER_ROUNDED_H),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 18)
	local actionY = -(FOOTER_HINT_H + 2)
	buyButton = RefonteKit.Button(body, Strings.Odds.Buy, CarnetKit.ButtonColors.Go, {
		Name = "Buy",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, actionY),
		Size = UDim2.fromOffset(300, FOOTER_ACTION_H - 4),
		Visible = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(buyButton, true)
	make("UIPadding", { PaddingLeft = UDim.new(0, 40) }, buyButton)
	-- Pastille Triangle : la touche qui achète, visible sur le bouton lui-même (DEC-018 : jamais deviner).
	buyBadge = RefonteKit.KeyBadge(buyButton, Enum.KeyCode.ButtonY, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -34, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 25,
	})
	CarnetKit.DressKeyBadge(buyBadge)
	buyButton.Activated:Connect(pressBuy)
	-- « Il te manque X € » (solde insuffisant) : entre le bouton d'achat et « Fermer », à l'encre (jamais la couleur seule).
	buyNote = Components.label(body, {
		Name = "BuyNote",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 308, 1, actionY),
		Size = UDim2.new(1, -(308 + 218), 0, FOOTER_ACTION_H - 4),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextWrapped = true,
		Visible = false,
		ZIndex = 24,
	}, 19)
	restrictedLabel = Components.label(body, {
		Name = "Restricted",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, actionY),
		Size = UDim2.new(1, -230, 0, FOOTER_ACTION_H - 4),
		FontFace = F.BodyBold,
		TextColor3 = K.ForestInk,
		Visible = false,
		ZIndex = 24,
	}, 20)
	-- « Fermer » : pour la souris et le toucher (la manette ferme avec Rond, montré par la pastille).
	closeButton = RefonteKit.Button(body, Strings.Odds.Close, CarnetKit.ButtonColors.Secondary, {
		Name = "Close",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, actionY),
		Size = UDim2.fromOffset(210, FOOTER_ACTION_H - 4),
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(closeButton)
	make("UIPadding", { PaddingLeft = UDim.new(0, 40) }, closeButton)
	closeBadge = RefonteKit.KeyBadge(closeButton, Enum.KeyCode.ButtonB, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -34, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 25,
	})
	CarnetKit.DressKeyBadge(closeBadge)
	closeButton.Activated:Connect(function()
		window.close()
	end)
	hint = Components.label(body, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, FOOTER_HINT_H),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 18)
	built = true
end

-- ===== API =====

function ChestOddsView.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return
	end
	build(player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui"))
end

-- Ouvre la fenêtre. `view` nil : « Chargement des chances… » jusqu'à Update. Vue illisible : message d'excuse (la
-- fenêtre se ferme toujours avec Rond ou « Fermer »).
function ChestOddsView.Open(view: any?, opts: Options?)
	if not built then
		ChestOddsView.Init(deps)
	end
	if not built then
		return
	end
	options = opts or {}
	current = if view ~= nil then ChestOddsRules.Sanitize(view) else nil
	broken = view ~= nil and current == nil
	local fresh = current
	if fresh and fresh.kind == "" then
		fresh.kind = options.kind or ""
	end
	currentKind = if fresh and fresh.kind ~= "" then fresh.kind else options.kind
	timedOut = false
	serverOff = false
	openToken += 1
	local token = openToken
	window.title.Text = texts().Title
	layout()
	gui.Enabled = true
	window.open(status)
	fillRows(nil)
	if inputConnection == nil then
		inputConnection = UserInputService.InputBegan:Connect(onInput)
	end
	-- QA m-8 : jamais bloqué sur « Chargement des chances… » (coffres éteints, Remote perdue, serveur lent).
	if current == nil and not broken then
		task.delay(ChestOddsRules.LoadTimeout, function()
			if token ~= openToken or not window.isOpen() or current ~= nil or serverOff then
				return
			end
			timedOut = true
			local fallback = options.fallback
			current = if fallback ~= nil then ChestOddsRules.Sanitize(fallback) else nil
			layout()
			fillRows(nil)
		end)
	end
end

-- État du bouton d'achat (DEC-123) : solde qui change, achat en cours, refus. Sans effet si la fenêtre est fermée.
function ChestOddsView.SetBuy(buy: ChestLaunchRules.BuyView?)
	if not built or not window.isOpen() then
		return
	end
	options.buy = buy
	layout()
	-- Bouton apparu ou retiré (restreint) : la dernière ligne descend vers lui seulement s'il est visible.
	local last = rowObjects[#rowObjects]
	if last then
		last.NextSelectionDown = if buyButton.Visible then buyButton else nil
	end
	if not buyButton.Visible and GuiService.SelectedObject == buyButton then
		window.select(last or status)
	end
end

-- Nouvelle vue (chocolat, garantie, objet obtenu) : appliquée si la fenêtre montre ce coffre (ou l'attend), en
-- gardant la ligne choisie. `notes` : nouvelles lignes « Variantes » (sinon les précédentes).
function ChestOddsView.Update(view: any, notes: { string }?)
	if not built or not window.isOpen() then
		return
	end
	local fresh = ChestOddsRules.Sanitize(view)
	if fresh == nil then
		return
	end
	local expected = currentKind or options.kind
	if fresh.kind ~= "" and expected ~= nil and expected ~= "" and fresh.kind ~= expected then
		return
	end
	local keep = if current and not timedOut then selectedIndex() else nil
	current = fresh
	broken = false
	timedOut = false -- la vraie vue arrive après le repli : elle le remplace
	serverOff = false
	currentKind = if fresh.kind ~= "" then fresh.kind else expected
	if notes then
		options.notes = notes
	end
	layout()
	fillRows(keep)
end

-- Refus « Unavailable » de ChestOddsRequest (coffres éteints côté serveur, 2026-12-10) : « Les coffres arrivent
-- bientôt. » au lieu d'attendre le délai. Sans effet si la fenêtre est fermée ou montre déjà des chances (ou le repli).
function ChestOddsView.ServerOff()
	if not built or not window.isOpen() or current ~= nil then
		return
	end
	serverOff = true
	layout()
	fillRows(nil)
end

-- `silent` : sans rappeler onBack (achat réussi : l'ouverture du coffre remplace la fenêtre).
function ChestOddsView.Close(silent: boolean?)
	if built and window.isOpen() then
		silentClose = silent == true
		window.close()
		silentClose = false
	end
end

function ChestOddsView.IsOpen(): boolean
	return built and window.isOpen()
end

-- Genre du coffre affiché (nil si fermée).
function ChestOddsView.Kind(): string?
	if not ChestOddsView.IsOpen() then
		return nil
	end
	return currentKind
end

return ChestOddsView
