--!strict
-- GuideView : onglet « Guide » de la fenêtre Ma station : la liste des plaques d'amélioration de la station (transats, banc, téléski, location, buvette, village, chalet…) avec « Y aller » qui pose UN repère et lance les pas lumineux au sol jusqu'à elle. Propriétaire : ui-ux.
-- Demande du créateur après son test PS5 (2026-12-08) : « un petit guide qui permet, directement dans la station,
-- d'ajouter un repère aux différentes améliorations pour avoir les pas affichés pour s'y rendre ». Le guidage reste
-- celui de UI/PadGuide (empreintes, chevron, flèche de bord, même circuit que « Montrer ») : pas de nouvelle flèche.
-- Règles :
-- - Affichage et intentions seulement. Source : PadGuide.List (les plaques déjà répliquées, filtrées par le secret du
--   sommet, D9) ; PadGuide.Pin / ClearPin / GetPin posent, retirent et lisent le repère. Aucune donnée serveur de plus.
-- - Un seul repère à la fois : en poser un autre remplace le premier ; il se retire à l'arrivée (3 m), à l'achat de la
--   plaque ou par « Retirer le repère » (même bouton, même ligne). La planche « prochain achat » du HUD l'écrit.
-- - Manette : le bouton « Retirer le repère » (s'il y en a un) puis la 1re plaque sont choisis d'office (Croix) ; Croix
--   haut / N, R1 depuis « Station » : Guide ; X sur une plaque pose le repère et ferme la fenêtre (3 pressions en tout).
-- - Ordre stable (prix croissant) : la liste ne bouge pas sous le curseur ; l'état (prête, encore X, pas encore) et la
--   distance sont relus chaque seconde, jamais la couleur seule : chaque ligne a son mot.
-- - Mise en page fixe en pixels de référence (page 1080 × 484 de StationMenu), texte ≥ 20 px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = CarnetTheme.FromNight -- carnet d'Émile (DEC-076) : mêmes clés que Theme.Colors, valeurs du carnet
local G = Strings.Guide
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local PAGE_W = 1080
local PAGE_H = 484
local BAR_Y = 48
local BAR_H = 56
local LIST_Y = 116
local COLUMN_GAP = 18
local ROW_W = (PAGE_W - COLUMN_GAP) / 2
local ROW_H = 64
local ROW_GAP = 8
local METERS_PER_STUD = 0.4 -- 3 m = 7,5 studs (PadGuide.CLOSE_ENOUGH)

export type Deps = {
	close: () -> (), -- ferme Ma station (les pas se voient dans le monde)
	hud: any?, -- RefonteHud : Toast
}

type Row = {
	button: TextButton,
	icon: Frame,
	name: TextLabel,
	status: TextLabel,
	action: TextLabel,
	distance: TextLabel,
	stroke: UIStroke,
}

local GuideView = {}

local deps: Deps
local page: Frame? = nil
local title: TextLabel
local helpText: TextLabel
local emptyText: TextLabel
local activeButton: TextButton
local list: ScrollingFrame
local rows: { [string]: Row } = {}
local ordered: { string } = {} -- ids dans l'ordre d'affichage

local function metersTo(position: Vector3): number?
	local feet = RefonteView.CharacterPosition()
	if feet == nil then
		return nil
	end
	return math.floor(RefonteView.Flat(feet, position) * METERS_PER_STUD + 0.5)
end

local function newRow(): Row
	local button = RefonteKit.Button(list, "", C.NightDeep, {
		Name = "Row",
		Size = UDim2.fromOffset(ROW_W, ROW_H),
		BackgroundTransparency = 0.3,
		ZIndex = 22,
	})
	Components.corner(button, 0.12)
	local stroke = Components.stroke(button, C.Wood, 2, "State")
	local box = make("Frame", {
		Name = "IconBox",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = C.Night,
		BorderSizePixel = 0,
		ZIndex = 23,
	}, button) :: Frame
	Components.corner(box, 0.2)
	local icon = Icons.Make(box, "Star", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.74, 0.74),
		ZIndex = 24,
	})
	local name = Components.label(button, {
		Name = "Name",
		Position = UDim2.fromOffset(66, 4),
		Size = UDim2.fromOffset(ROW_W - 66 - 136, 30),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 26)
	local status = Components.label(button, {
		Name = "Status",
		Position = UDim2.fromOffset(66, 34),
		Size = UDim2.fromOffset(ROW_W - 66 - 136, 26),
		TextColor3 = C.Frost,
		ZIndex = 23,
	}, 20)
	local action = Components.label(button, {
		Name = "Action",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.fromOffset(120, 30),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Lantern,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, 24)
	local distance = Components.label(button, {
		Name = "Distance",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 36),
		Size = UDim2.fromOffset(120, 24),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, 20)
	return {
		button = button,
		icon = icon,
		name = name,
		status = status,
		action = action,
		distance = distance,
		stroke = stroke,
	}
end

-- Retire le repère ou le pose sur la plaque `id` (fermant la fenêtre : les pas se lisent dans le monde).
local function onGo(id: string)
	if PadGuide.GetPin() == id then
		PadGuide.ClearPin()
		Feedback.Play("UiConfirm")
		Components.call(deps.hud, "Toast", G.Removed)
		GuideView.Refresh()
		return
	end
	if not PadGuide.Pin(id) then
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", G.Unavailable)
		GuideView.Refresh()
		return
	end
	Feedback.Play("UiConfirm")
	Components.call(deps.hud, "Toast", Strings.Fill(G.Placed, { name = Strings.PadName(id) }))
	deps.close()
end

function GuideView.Build(parent: Frame, dependencies: Deps)
	if page then
		return
	end
	deps = dependencies
	page = parent
	title = Components.label(parent, {
		Name = "Title",
		Size = UDim2.fromOffset(420, 44),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		Text = G.Title,
		ZIndex = 22,
	}, 32)
	helpText = Components.label(parent, {
		Name = "Help",
		Position = UDim2.fromOffset(0, BAR_Y + 4),
		Size = UDim2.fromOffset(PAGE_W, 48),
		TextColor3 = C.Frost,
		Text = G.Help,
		ZIndex = 22,
	}, 22)
	activeButton = RefonteKit.Button(parent, "", C.Pine, {
		Name = "Active",
		Position = UDim2.fromOffset(0, BAR_Y),
		Size = UDim2.fromOffset(PAGE_W, BAR_H),
		TextColor3 = C.NightDeep,
		Visible = false,
		ZIndex = 23,
	})
	activeButton.Activated:Connect(function()
		local id = PadGuide.GetPin()
		if id then
			onGo(id)
		end
	end)
	list = make("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(0, LIST_Y),
		Size = UDim2.fromOffset(PAGE_W, PAGE_H - LIST_Y),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromOffset(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ZIndex = 22,
	}, parent) :: ScrollingFrame
	make("UIGridLayout", {
		CellSize = UDim2.fromOffset(ROW_W - 4, ROW_H),
		CellPadding = UDim2.fromOffset(COLUMN_GAP, ROW_GAP),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Enum.FillDirection.Horizontal,
	}, list)
	make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) },
		list
	)
	emptyText = Components.label(parent, {
		Name = "Empty",
		Position = UDim2.fromOffset(0, LIST_Y + 20),
		Size = UDim2.fromOffset(PAGE_W, 60),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = G.Empty,
		Visible = false,
		ZIndex = 22,
	}, 24)
end

local function byPrice(a: PadGuide.GuideEntry, b: PadGuide.GuideEntry): boolean
	if a.price ~= b.price then
		return a.price < b.price
	end
	return a.id < b.id
end

function GuideView.Refresh()
	if page == nil then
		return
	end
	local entries = PadGuide.List()
	table.sort(entries, byPrice)
	local cents = RefonteView.Number(ATTR.Cents)
	local pin = PadGuide.GetPin()
	local seen: { [string]: boolean } = {}
	table.clear(ordered)
	for rank, entry in entries do
		seen[entry.id] = true
		table.insert(ordered, entry.id)
		local row = rows[entry.id]
		if row == nil then
			row = newRow()
			rows[entry.id] = row
			local id = entry.id
			row.button.Activated:Connect(function()
				onGo(id)
			end)
		end
		row.button.LayoutOrder = rank
		row.name.Text = entry.name
		Icons.Set(row.icon, if entry.state == "Locked" then "Lock" else entry.icon)
		local price = if entry.price <= 0 then Strings.Refonte.Prompt.Offered else RefonteView.MoneyShort(entry.price)
		local word = if entry.state == "Ready"
			then G.Ready
			elseif entry.state == "TooExpensive" then Strings.Fill(
				G.Missing,
				{ amount = RefonteView.MoneyShort(entry.price - cents) }
			)
			else Strings.PadCondition(entry.condition)
		-- 15/12 (Play du créateur : « on ne voit que le prix ») : gain en €/s de la plaque, comme sur la plaque au sol.
		local gain = if entry.state == "Locked"
			then ""
			else RefonteView.MultGainLine(MultDisplayRules.KeyForPad(entry.id))
		row.status.Text = if gain ~= "" then `{price} · {gain} · {word}` else `{price} · {word}`
		row.status.TextColor3 = if entry.state == "Ready" then C.Pine else C.Frost
		local meters = metersTo(entry.position)
		row.distance.Text = if meters then Strings.Fill(G.Distance, { meters = meters }) else ""
		local active = pin == entry.id
		row.action.Text = if active then G.Remove else G.Go
		row.stroke.Color = if active then C.Lantern else C.Wood
		row.stroke.Thickness = if active then 4 else 2
	end
	for id, row in rows do
		if not seen[id] then
			row.button:Destroy()
			rows[id] = nil
		end
	end
	emptyText.Visible = #entries == 0
	-- Repère actif : le bouton « Retirer » en tête (choisi d'office), sinon l'aide.
	activeButton.Visible = pin ~= nil
	helpText.Visible = pin == nil
	if pin then
		local meters = nil
		for _, entry in entries do
			if entry.id == pin then
				meters = metersTo(entry.position)
			end
		end
		local far = if meters then ` · {meters} m` else ""
		activeButton.Text = `{G.Active} : {Strings.PadName(pin)}{far} — {G.Remove}`
	end
end

-- Élément choisi d'office à la manette : « Retirer le repère » s'il y en a un, sinon la 1re plaque.
function GuideView.FirstSelectable(): GuiObject?
	if page == nil then
		return nil
	end
	if activeButton.Visible then
		return activeButton
	end
	local first = ordered[1]
	local row = if first then rows[first] else nil
	return if row then row.button else nil
end

function GuideView.IsAvailable(): boolean
	return page ~= nil
end

return GuideView
