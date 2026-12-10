--!strict
-- ChestPicker : menu de choix des coffres à ouvrir (DEC-097 point 23.1 : « le menu ne sert qu'à choisir les coffres à ouvrir »), avec le nombre (1 à 10), le compteur de garantie (point 23.6) et les chances affichées avant l'ouverture (ECONOMIE_BOUTIQUE_V2 §2.8). Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §7. Règles pures : UI/ChestOpeningRules.
-- - Affichage et intention seulement : « Ouvrir » appelle le rappel du Lead (SetHandler), qui envoie la Remote ; le
--   serveur tire les résultats puis les renvoie à UI/ChestOpening.Play. ÉTEINT tant que le Lead n'appelle pas SetData.
-- - Avant d'envoyer : UI/ChestOpening.BlockReason (course, cinématique, construction, dameuse, en mouvement) ; si
--   bloqué, la raison s'écrit et la fenêtre reste ouverte.
-- - Manette : une ligne par genre de coffre en réserve (haut / bas), croix gauche / droite = nombre, Croix = ouvrir,
--   Rond = fermer. Clavier : flèches gauche / droite (ligne survolée), clic. Tactile : flèches ◀ ▶ et toucher la ligne.
-- - Ligne de garantie NEUTRE (aucun « plus que », aucun point d'exclamation) ; les chances (total 100 %) restent
--   toujours visibles à droite pour la ligne choisie.
--
-- API :
--   ChestPicker.Init(deps)
--   ChestPicker.SetData(data)        -- { stock = { [genre]: n }, pity = { [genre]: { compteurs } }?, frost = 0.02?,
--                                    --   diamond = 0.001?, secretOneIn = { [genre]: n }? }
--   ChestPicker.SetHandler(fn)       -- fn(kind, count) : envoie l'intention d'ouvrir (Lead)
--   ChestPicker.Open(kind?) / Close() / IsOpen()  -- kind : ligne à choisir à l'ouverture (retour de « Détails »)
--   ChestPicker.Stock(kind): number / Request(kind, count): boolean -- « Ouvrir encore » (DEC-097 point 28.1)
--   ChestPicker.SetOdds(view)        -- OddsView du serveur (chances par objet, garantie, chocolat, restreint), par genre
--   ChestPicker.SetOddsRequest(fn)   -- fn(kind) : demander l'OddsView d'un genre au serveur (Lead) ; réponse : SetOdds
--   ChestPicker.OpenDetails(kind)    -- fenêtre « Détails » (UI/ChestOddsView) de ce genre
-- DEC-097 point 28.2 : bouton « Dernières ouvertures » (Triangle, clic, toucher) -> UI/ChestHistory, qui remplace le
-- menu à l'écran ; Rond dans l'historique revient au menu.
-- DEC-118 (chances par objet, docs/ui/COFFRES_CHANCES_UI.md) : bouton « Détails » (le MOT, jamais un simple (i) ;
-- Carré, clic, toucher) -> UI/ChestOddsView, qui remplace le menu à l'écran ; Rond y revient, sur le même coffre.
-- Le panneau de droite affiche les chances de l'OddsView quand le serveur l'a fournie (afficher = tirer), sinon celles
-- de la Config ; les pourcentages ne s'écrivent jamais « 0 % » pour une chance non nulle (ChestOddsRules.Pct).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Chest = require(Shared:WaitForChild("Types"):WaitForChild("Chest"))
local EconomyShop = require(Shared:WaitForChild("Config"):WaitForChild("EconomyShop"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestHistory = require(script.Parent:WaitForChild("ChestHistory"))
local ChestOddsRules = require(script.Parent:WaitForChild("ChestOddsRules"))
local ChestOddsView = require(script.Parent:WaitForChild("ChestOddsView"))
local ChestOpening = require(script.Parent:WaitForChild("ChestOpening"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local C = Strings.Chest
local R = Strings.Rarity
local O = Strings.Odds
local make = Components.make

export type Data = {
	stock: { [string]: number },
	pity: { [string]: { number } }?,
	frost: number?, -- chance du givré (0..1), affichée si fournie
	diamond: number?, -- chance du diamant givré parmi les Légendaires ou mieux (0..1)
	secretOneIn: { [string]: number }?, -- objet secret : 1 sur n, par genre
}

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	toast: ((text: string) -> ())?,
}

type Row = { kind: string, button: TextButton, count: TextLabel, openLabel: TextLabel }

local DISPLAY_ORDER = 18
local WINDOW_SIZE = Vector2.new(860, 540)
local ROW_H = 92

local ChestPicker = {}

local deps: Deps = {}
local data: Data? = nil
local handler: ((kind: string, count: number) -> ())? = nil
local built = false
local gui: ScreenGui
local window: any
local list: Frame
local empty: TextLabel
local oddsTitle: TextLabel
local oddsBody: TextLabel
local hint: TextLabel
local rows: { Row } = {}
local counts: { [string]: number } = {}
local focused: string? = nil
local inputConnection: RBXScriptConnection? = nil
local historyButton: TextButton
local historyBadge: RefonteKit.KeyBadge
local detailsButton: TextButton
local detailsBadge: RefonteKit.KeyBadge
local oddsViews: { [string]: ChestOddsRules.View } = {} -- dernière OddsView reçue par genre (SetOdds)
local oddsRequest: ((kind: string) -> ())? = nil
local requested: { [string]: boolean } = {} -- genres demandés depuis la dernière ouverture du menu

-- Dernières ouvertures (DEC-097 point 28.2) : l'historique remplace le menu à l'écran (une fenêtre à la fois) ; Rond
-- y revient au menu.
local function openHistory()
	if not built or not window.isOpen() then
		return
	end
	window.close()
	ChestHistory.Open(function()
		ChestPicker.Open()
	end)
end

local function stockOf(kind: string): number
	local d = data
	local value = if d then d.stock[kind] else nil
	return if typeof(value) == "number" and value == value then math.max(0, math.floor(value)) else 0
end

local function chestSpec(kind: string): any
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec
		end
	end
	return nil
end

local function maxFor(kind: string): number
	return math.min(ChestOpeningRules.MaxBatch, stockOf(kind))
end

-- Lignes « Variantes » (givré, diamant givré, objet secret « en plus ») : panneau de droite et fenêtre « Détails ».
local function variantLines(kind: string): { string }
	local lines: { string } = {}
	local d = data
	if d == nil then
		return lines
	end
	local frost = d.frost
	if typeof(frost) == "number" and frost > 0 then
		table.insert(lines, Strings.Fill(C.FrostOdds, { pct = ChestOddsRules.Pct(frost * 100) }))
	end
	local diamond = d.diamond
	if typeof(diamond) == "number" and diamond > 0 then
		table.insert(lines, Strings.Fill(C.DiamondOdds, { pct = ChestOddsRules.Pct(diamond * 100) }))
	end
	local secrets = d.secretOneIn
	local oneIn = if secrets then secrets[kind] else nil
	if typeof(oneIn) == "number" and oneIn > 0 then
		table.insert(lines, Strings.Fill(C.SecretOdds, { n = ChestOddsRules.Group(math.floor(oneIn)) }))
	end
	return lines
end

local function oddsText(kind: string): string
	-- Chances du serveur (OddsView) : celles du tirage, garantie et chocolat compris (afficher = tirer).
	local view = oddsViews[kind]
	if view then
		local lines = ChestOddsRules.SummaryLines(view, O, R, C.OddsLine)
		for _, line in variantLines(kind) do
			table.insert(lines, line)
		end
		return table.concat(lines, "\n")
	end
	local spec = chestSpec(kind)
	if spec == nil then
		return ""
	end
	local lines: { string } = {}
	for _, line in ChestOpeningRules.OddsLines(spec.odds) do
		local name = RarityRevealRules.Name(line.rarity, R)
		table.insert(
			lines,
			Strings.Fill(C.OddsLine, {
				rarity = `{name} {RarityRevealRules.Pips(line.rarity)}`,
				pct = ChestOddsRules.Pct(line.value / 100), -- dix-millièmes -> pourcentage
			})
		)
	end
	for _, line in variantLines(kind) do
		table.insert(lines, line)
	end
	-- Toutes les garanties du coffre (la ligne principale est aussi sur la ligne du coffre).
	local d = data
	local counters = if d and d.pity then d.pity[kind] else nil
	for _, pity in ChestOpeningRules.PityLines(spec.pity, counters, ChestOpeningRules.TopRarity(spec.odds)) do
		table.insert(lines, ChestOpeningRules.PityText(pity, C, R))
	end
	return table.concat(lines, "\n")
end

-- Demande l'OddsView d'un genre au serveur (une fois par ouverture du menu ; la réponse arrive par SetOdds).
local function requestOdds(kind: string, force: boolean?)
	local ask = oddsRequest
	if ask == nil or (requested[kind] and not force) then
		return
	end
	requested[kind] = true
	task.spawn(function()
		local ok, err = pcall(ask, kind)
		if not ok then
			warn(`[ChestPicker] demande des chances de {kind} : {err}`)
		end
	end)
end

local function showOdds(kind: string)
	focused = kind
	oddsTitle.Text = `{C.OddsTitle} · {(C.Kinds :: any)[kind] or kind}`
	oddsBody.Text = oddsText(kind)
	requestOdds(kind)
end

-- Fenêtre « Détails » (DEC-118) : remplace le menu à l'écran ; Rond y revient sur le même coffre. Chances avant tout
-- achat ou ouverture ; l'OddsView en cache s'affiche tout de suite, la réponse fraîche du serveur la met à jour.
local function openDetails(kind: string?)
	local target = kind or focused
	if target == nil or not built then
		return
	end
	local chosen = target :: string
	if window.isOpen() then
		window.close()
	end
	ChestOddsView.Open(oddsViews[chosen], {
		kind = chosen,
		notes = variantLines(chosen),
		onBack = function()
			ChestPicker.Open(chosen)
		end,
	})
	requestOdds(chosen, true)
end

local function refreshRow(row: Row)
	local n = counts[row.kind] or 1
	row.count.Text = tostring(n)
	row.openLabel.Text = if n > 1 then Strings.Fill(C.OpenCount, { n = n }) else C.Open
end

local function change(kind: string, delta: number)
	local max = maxFor(kind)
	if max <= 0 then
		return
	end
	local before = counts[kind] or 1
	local after = math.clamp(before + delta, 1, max)
	if after ~= before then
		counts[kind] = after
		Feedback.Play("UiMove")
		for _, row in rows do
			if row.kind == kind then
				refreshRow(row)
			end
		end
	end
end

local function openKind(kind: string)
	local send = handler
	local count = math.clamp(counts[kind] or 1, 1, maxFor(kind))
	if send == nil or maxFor(kind) <= 0 then
		return
	end
	local reason = ChestOpening.BlockReason(true)
	if reason then
		Feedback.Play("UiBack")
		local toast = deps.toast
		if toast then
			pcall(toast, ChestOpening.BlockText(reason))
		end
		hint.Text = ChestOpening.BlockText(reason)
		return
	end
	Feedback.Play("UiConfirm")
	window.close()
	task.spawn(send, kind, count)
end

local function arrow(parent: Instance, text: string, x: number, onClick: () -> ()): TextButton
	local button = make("TextButton", {
		Name = "Arrow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, x, 0.5, 0),
		Size = UDim2.fromOffset(44, 44), -- cible tactile ≥ 44 px
		Text = text,
		FontFace = F.BodyBold,
		TextScaled = true,
		TextColor3 = K.Ink,
		BackgroundColor3 = K.PaperLight,
		Selectable = false, -- la croix change le nombre : seules les lignes sont sélectionnables
		AutoButtonColor = true,
		ZIndex = 26,
	}, parent) :: TextButton
	Components.stroke(button, K.Leather, 2, "Edge")
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, button)
	button:SetAttribute(Components.BlocksPointer, true)
	button.Activated:Connect(onClick)
	return button
end

local function buildRow(kind: string, order: number): Row
	local button = RefonteKit.Button(list, "", K.Paper, {
		Name = kind,
		Size = UDim2.new(1, 0, 0, ROW_H),
		LayoutOrder = order,
		ZIndex = 24,
	})
	CarnetKit.DressButton(button)
	button.TextTransparency = 1
	Components.label(button, {
		Name = "Kind",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(0.55, 0, 0, 32),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		Text = (C.Kinds :: any)[kind] or kind,
		ZIndex = 25,
	}, 28)
	Components.label(button, {
		Name = "Stock",
		Position = UDim2.fromOffset(16, 40),
		Size = UDim2.new(0.55, 0, 0, 22),
		FontFace = F.BodyBold,
		TextColor3 = K.InkSoft,
		Text = Strings.Fill(C.Stock, { n = stockOf(kind) }),
		ZIndex = 25,
	}, 20)
	local d = data
	local pity = ChestOpening.PityLine(kind, if d and d.pity then d.pity[kind] else nil)
	Components.label(button, {
		Name = "Pity",
		Position = UDim2.fromOffset(16, 62),
		Size = UDim2.new(0.6, 0, 0, 22),
		FontFace = F.Body,
		TextColor3 = K.GoldInk,
		Text = pity or "",
		ZIndex = 25,
	}, 20)
	local stepper = make("Frame", {
		Name = "Count",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -150, 0.5, 0),
		Size = UDim2.fromOffset(150, 50),
		BackgroundTransparency = 1,
		ZIndex = 25,
	}, button) :: Frame
	arrow(stepper, "◀", 22, function()
		change(kind, -1)
	end)
	local count = Components.label(stepper, {
		Name = "Value",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(50, 40),
		FontFace = F.Numbers,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 26,
	}, 30)
	arrow(stepper, "▶", 128, function()
		change(kind, 1)
	end)
	local openLabel = Components.label(button, {
		Name = "Open",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(128, 44),
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 25,
	}, 24)
	CarnetKit.Cartouche(openLabel, K.BrassDark, K.Brass)
	button.Activated:Connect(function()
		openKind(kind)
	end)
	button.SelectionGained:Connect(function()
		showOdds(kind)
	end)
	button.MouseEnter:Connect(function()
		showOdds(kind)
	end)
	local row: Row = { kind = kind, button = button, count = count, openLabel = openLabel }
	refreshRow(row)
	return row
end

local function build(playerGui: Instance)
	local old = playerGui:FindFirstChild("MET_ChestPicker")
	if old then
		old:Destroy()
	end
	local screen = Components.scaledScreen(
		playerGui,
		"MET_ChestPicker",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	gui = screen.gui
	window = RefonteKit.Window(screen.root, "ChestPicker", WINDOW_SIZE, {
		onClose = function()
			gui.Enabled = false
			if inputConnection then
				inputConnection:Disconnect()
				inputConnection = nil
			end
		end,
		onAlt = openHistory, -- Triangle : dernières ouvertures
	})
	CarnetKit.DressWindow(window)
	window.title.Text = C.PickerTitle
	local body = window.body :: Frame
	list = make("Frame", {
		Name = "List",
		Position = UDim2.fromOffset(0, 16),
		Size = UDim2.new(1, -300, 1, -64),
		BackgroundTransparency = 1,
		ZIndex = 23,
	}, body) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	empty = Components.label(body, {
		Name = "Empty",
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, -300, 0, 80),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = C.Empty,
		Visible = false,
		ZIndex = 23,
	}, 24)
	local odds = make("Frame", {
		Name = "Odds",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 16),
		Size = UDim2.new(0, 280, 1, -182),
		ZIndex = 23,
	}, body) :: Frame
	CarnetKit.Cartouche(odds, K.Leather, K.PaperLight)
	-- DEC-118 : « Détails » (le mot ; Carré, clic, toucher) -> chances de chaque objet. Non sélectionnable, comme
	-- « Dernières ouvertures » : la croix reste dans la liste des coffres, Carré ouvre la fenêtre.
	detailsButton = RefonteKit.Button(body, O.Details, CarnetKit.ButtonColors.Secondary, {
		Name = "Details",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -96),
		Size = UDim2.fromOffset(280, 50),
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(detailsButton)
	make("UIPadding", { PaddingLeft = UDim.new(0, 44) }, detailsButton)
	detailsBadge = RefonteKit.KeyBadge(detailsButton, Enum.KeyCode.ButtonX, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -38, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 25,
	})
	CarnetKit.DressKeyBadge(detailsBadge)
	detailsButton.Activated:Connect(function()
		openDetails(nil)
	end)
	-- DEC-097 point 28.2 : « Dernières ouvertures » (Triangle ; clic, toucher). Non sélectionnable : la croix reste
	-- dans la liste des coffres.
	historyButton = RefonteKit.Button(body, C.History, CarnetKit.ButtonColors.Go, {
		Name = "History",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 1, -38),
		Size = UDim2.fromOffset(280, 50),
		Selectable = false,
		ZIndex = 24,
	})
	CarnetKit.DressButton(historyButton)
	make("UIPadding", { PaddingLeft = UDim.new(0, 44) }, historyButton)
	historyBadge = RefonteKit.KeyBadge(historyButton, Enum.KeyCode.ButtonY, nil, {
		Name = "Key",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -38, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 25,
	})
	CarnetKit.DressKeyBadge(historyBadge)
	historyButton.Activated:Connect(openHistory)
	oddsTitle = Components.label(odds, {
		Name = "Title",
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		ZIndex = 24,
	}, 22)
	oddsBody = Components.label(odds, {
		Name = "Lines",
		Position = UDim2.fromOffset(10, 40),
		Size = UDim2.new(1, -20, 1, -48),
		FontFace = F.Body,
		TextColor3 = K.Ink,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 24,
	}, 19)
	hint = Components.label(body, {
		Name = "Hint",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 30),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 23,
	}, 20)
	built = true
end

local function onInput(input: InputObject, processed: boolean)
	if not window.isOpen() then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonX then
		openDetails(nil) -- Carré : « Détails » du coffre choisi
		return
	end
	local delta = if key == Enum.KeyCode.DPadLeft or (key == Enum.KeyCode.Left and not processed)
		then -1
		elseif key == Enum.KeyCode.DPadRight or (key == Enum.KeyCode.Right and not processed) then 1
		else 0
	if delta == 0 then
		return
	end
	local selected = GuiService.SelectedObject
	for _, row in rows do
		if selected == row.button or (selected == nil and focused == row.kind) then
			change(row.kind, delta)
			return
		end
	end
end

function ChestPicker.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return
	end
	build(player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui"))
	ChestHistory.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
	ChestOddsView.Init({
		input = dependencies.input,
		getUiScalePreference = dependencies.getUiScalePreference,
		uiScaleChanged = dependencies.uiScaleChanged,
	})
end

function ChestPicker.SetData(value: any)
	if typeof(value) ~= "table" or typeof(value.stock) ~= "table" then
		return
	end
	data = value :: Data
	if built and window.isOpen() then
		ChestPicker.Open(focused) -- relit les réserves et les compteurs (même coffre choisi)
	end
end

function ChestPicker.SetHandler(fn: (kind: string, count: number) -> ())
	handler = fn
end

-- OddsView du serveur (contrat du Lead, docs/ui/COFFRES_CHANCES_UI.md §2) : rangée par genre (`view.kind`), affichée
-- dans le panneau de droite et, en direct, dans « Détails » si elle montre ce coffre. Vue illisible : ignorée.
function ChestPicker.SetOdds(view: any)
	local clean = ChestOddsRules.Sanitize(view)
	if clean == nil or clean.kind == "" then
		return
	end
	oddsViews[clean.kind] = clean
	if built and window.isOpen() and focused == clean.kind then
		oddsBody.Text = oddsText(clean.kind)
	end
	if ChestOddsView.Kind() == clean.kind then
		ChestOddsView.Update(view, variantLines(clean.kind))
	end
end

-- fn(kind) : le Lead demande l'OddsView au serveur puis appelle SetOdds (peut attendre : appelé dans une tâche).
function ChestPicker.SetOddsRequest(fn: (kind: string) -> ())
	oddsRequest = fn
end

-- « Détails » d'un genre de coffre (une vitrine qui montre ce coffre peut aussi appeler ChestOddsView.Open).
function ChestPicker.OpenDetails(kind: string)
	if not built then
		ChestPicker.Init(deps)
	end
	openDetails(kind)
end

-- Réserve d'un genre de coffre (dernières données du serveur, SetData) ; 0 si inconnue.
function ChestPicker.Stock(kind: string): number
	return stockOf(kind)
end

-- « Ouvrir encore » (DEC-097 point 28.1, UI/ChestStrips) : même intention que le bouton « Ouvrir » du menu, sans
-- ouvrir le menu. Coffres DÉJÀ en réserve seulement (borné par la réserve et par 10) ; mêmes blocages (course,
-- cinématique, construction, dameuse, motoneige, en mouvement), la raison s'écrit sinon. true si l'intention part.
function ChestPicker.Request(kind: string, count: number): boolean
	local send = handler
	local n = ChestOpeningRules.AgainCount(count, stockOf(kind))
	if send == nil or n <= 0 then
		return false
	end
	local reason = ChestOpening.BlockReason(true)
	if reason then
		Feedback.Play("UiBack")
		local toast = deps.toast
		if toast then
			pcall(toast, ChestOpening.BlockText(reason))
		end
		return false
	end
	task.spawn(send, kind, n)
	return true
end

-- Ouvre le menu (rien tant que le serveur n'a pas fourni les réserves : SetData). `kind` : ligne choisie à
-- l'ouverture si elle existe (retour de « Détails »), sinon la 1re.
function ChestPicker.Open(kind: string?)
	if data == nil then
		return
	end
	if not built then
		ChestPicker.Init(deps)
	end
	if not built then
		return
	end
	for _, row in rows do
		row.button:Destroy()
	end
	table.clear(rows)
	local order = 0
	for _, kind in Chest.ChestKindList do
		if stockOf(kind) > 0 then
			order += 1
			counts[kind] = math.clamp(counts[kind] or 1, 1, maxFor(kind))
			table.insert(rows, buildRow(kind, order))
		end
	end
	empty.Visible = #rows == 0
	table.clear(requested) -- chances redemandées à chaque ouverture (garantie, chocolat, objets obtenus)
	local first = rows[1]
	for _, row in rows do
		if row.kind == kind then
			first = row
		end
	end
	if first then
		showOdds(first.kind)
	else
		oddsTitle.Text = ""
		oddsBody.Text = ""
	end
	-- Voisins corrigés : haut / bas restent dans la liste.
	for index, row in rows do
		row.button.NextSelectionUp = if rows[index - 1] then rows[index - 1].button else nil
		row.button.NextSelectionDown = if rows[index + 1] then rows[index + 1].button else nil
	end
	hint.Text = (C.PickerHint :: any)[RefonteKit.Device(deps.input)] or ""
	historyBadge.set(RefonteKit.Device(deps.input))
	detailsBadge.set(RefonteKit.Device(deps.input))
	detailsButton.Visible = #rows > 0
	gui.Enabled = true
	window.open(if first then first.button else nil)
	if inputConnection == nil then
		inputConnection = UserInputService.InputBegan:Connect(onInput)
	end
end

function ChestPicker.Close()
	if built and window.isOpen() then
		window.close()
	end
end

function ChestPicker.IsOpen(): boolean
	return built and window.isOpen()
end

return ChestPicker
