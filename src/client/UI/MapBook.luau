--!strict
-- MapBook : « Carte » en double page du carnet de Steve (menus v2, direction A, DEC-113 ; MENUS_V2 §4.3). Propriétaire : ui-ux.
-- Ouverte par le médaillon CARTE du HUD (Refonte.ToggleMap). Même contenu que l'onglet Guide de Ma station :
-- - page de gauche : croquis de la vallée au crayon. PROVISOIRE tant que l'image de l'Art n'est pas livrée
--   (SKETCH_IMAGE vide : dessin en traits) ; ni numéro ni repère dessus (information de position nouvelle : à valider
--   par le créateur, MENUS_V2 §6 étape 1) ;
-- - page de droite : les plaques (PadGuide.List, triées par prix comme le Guide), nom, prix · état, distance, « Y aller »
--   ou « Retirer le repère », repère actif en pense-bête en tête.
-- Règles : affichage et intentions seulement (PadGuide.Pin / ClearPin / GetPin) ; un seul repère ; poser un repère ferme
-- la carte (les pas se voient dans le monde). Manette : la 1re ligne (ou le pense-bête) est choisie d'office, Croix =
-- Y aller, Rond = fermer (RefonteKit.Window). Clavier : clic, Retour arrière. Tactile : toucher une ligne.
-- Socle MenuKit : couverture de cuir, pages lignées, bouton Fermer, aides de touches, survol et pression.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local G = Strings.Guide
local V2 = Strings.MenusV2
local M = V2.Map
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 18 -- comme le carnet des quêtes
local PANEL = Vector2.new(1120, 600)
local PAGES_TOP, PAGES_BOTTOM = 72, 60
local MARGIN_X = 52
local SKETCH_W, SKETCH_H = 440, 290
local ROW_H = 66 -- ligne choisie (nom + détail)
local ROW_SHORT = 42 -- autre ligne : le nom seul (passe anti-IA, MENUS_V2 §9)
local METERS_PER_STUD = 0.4 -- comme GuideView (3 m = 7,5 studs)
-- Image du croquis (Art, 1024 × 768, MENUS_V2 §5.1) : à renseigner à la livraison ; vide = croquis provisoire en traits.
local SKETCH_IMAGE = ""
local POSTIT = Color3.fromHex("F6E7A1") -- pense-bête jaune pâle (encre 13:1)
local BRISTOL = Color3.fromHex("FBF7EC")

export type Deps = {
	hud: any?,
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Row = {
	button: TextButton,
	icon: Frame,
	name: TextLabel,
	status: TextLabel,
	action: TextLabel,
	distance: TextLabel,
	stroke: UIStroke,
	open: boolean, -- ligne choisie ou survolée
	pinned: boolean, -- repère posé sur cette ligne (détail toujours affiché)
}

local player = Players.LocalPlayer

local MapBook = {}

local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local window: RefonteKit.Window? = nil
local list: Frame? = nil
local pinNote: TextButton? = nil
local helpText: TextLabel? = nil
local entering: { GuiObject } = {} -- croquis puis liste : entrée en cascade à l'ouverture (MENUS_V2 §9)
local emptyText: TextLabel? = nil
local hintBar: MenuKit.HintBar? = nil
local closeButton: MenuKit.CloseButton? = nil
local rows: { [string]: Row } = {}
local ordered: { string } = {}
local hintKey = ""

local function device(): string
	return MenuKit.Device(deps.input)
end

local function metersTo(position: Vector3): number?
	local feet = RefonteView.CharacterPosition()
	if feet == nil then
		return nil
	end
	return math.floor(RefonteView.Flat(feet, position) * METERS_PER_STUD + 0.5)
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local result = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = F.Body,
		TextSize = 20,
		TextColor3 = K.Ink,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 5,
	}, nil) :: TextLabel
	for key, value in props do
		(result :: any)[key] = value
	end
	result.Parent = parent
	return result
end

-- ===== Croquis provisoire (traits de crayon, aucune position réelle) =====

local function pencil(parent: Instance, a: Vector2, b: Vector2, thickness: number?, transparency: number?)
	local delta = b - a
	make("Frame", {
		Name = "Stroke",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
		Size = UDim2.fromOffset(delta.Magnitude, thickness or 2),
		Rotation = math.deg(math.atan2(delta.Y, delta.X)),
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = transparency or 0.25,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, parent)
end

local function polyline(parent: Instance, points: { Vector2 }, thickness: number?, transparency: number?)
	for index = 1, #points - 1 do
		pencil(parent, points[index], points[index + 1], thickness, transparency)
	end
end

local function drawSketch(box: Frame)
	if SKETCH_IMAGE ~= "" then
		make("ImageLabel", {
			Name = "Sketch",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = SKETCH_IMAGE,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 6,
		}, box)
		return
	end
	local v = Vector2.new
	-- Crêtes et sommets.
	polyline(box, { v(14, 150), v(80, 70), v(122, 112), v(196, 28), v(262, 98), v(318, 62), v(426, 150) }, 3, 0.15)
	polyline(box, { v(176, 52), v(196, 28), v(214, 50) }, 2, 0.4) -- neige au sommet
	-- Pistes (traits plus fins, en pointillés) qui descendent vers le pied.
	for _, slope in { { v(198, 44), v(176, 120), v(150, 196), v(132, 246) }, { v(204, 46), v(232, 130), v(252, 246) } } do
		for index = 1, #slope - 1 do
			local a, b = slope[index], slope[index + 1]
			for step = 0, 3 do
				local t0, t1 = step / 4, step / 4 + 0.15
				pencil(box, a:Lerp(b, t0), a:Lerp(b, t1), 2, 0.35)
			end
		end
	end
	-- Remontée : un trait droit et ses pylônes.
	pencil(box, v(96, 258), v(186, 82), 2, 0.3)
	for _, t in { 0.2, 0.5, 0.8 } do
		local p = v(96, 258):Lerp(v(186, 82), t)
		pencil(box, p, p + v(0, 14), 2, 0.3)
	end
	-- Sapins (petits triangles) et maisons du village.
	for _, base in { v(30, 230), v(52, 246), v(70, 226), v(396, 206), v(414, 222) } do
		polyline(box, { base + v(-8, 14), base, base + v(8, 14), base + v(-8, 14) }, 2, 0.35)
	end
	for _, house in { v(318, 238), v(350, 230), v(382, 242) } do
		polyline(
			box,
			{ house + v(0, 26), house + v(0, 8), house + v(11, -2), house + v(22, 8), house + v(22, 26) },
			2,
			0.3
		)
		pencil(box, house + v(0, 26), house + v(22, 26), 2, 0.3)
	end
	pencil(box, v(10, 272), v(430, 272), 2, 0.55) -- fond de la vallée
	-- Légendes manuscrites (zones générales seulement).
	local function caption(text: string, x: number, y: number)
		label(box, {
			Name = "Caption",
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(150, 24),
			FontFace = F.Hand,
			TextSize = 18,
			TextColor3 = K.InkSoft,
			TextWrapped = false,
			ZIndex = 7,
		}).Text =
			text
	end
	caption(M.Peaks, 232, 4)
	caption(M.Slopes, 262, 150)
	caption(M.Village, 312, 196)
	caption(M.Base, 112, 252)
end

-- ===== Liste des plaques (page de droite) =====

local function onGo(id: string)
	if PadGuide.GetPin() == id then
		PadGuide.ClearPin()
		Feedback.Play("UiConfirm")
		Components.call(deps.hud, "Toast", G.Removed)
		MapBook.Refresh()
		return
	end
	if not PadGuide.Pin(id) then
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", G.Unavailable)
		MapBook.Refresh()
		return
	end
	Feedback.Play("UiConfirm")
	Components.call(deps.hud, "Toast", Strings.Fill(G.Placed, { name = Strings.PadName(id) }))
	MapBook.Close()
end

-- Ligne ouverte (choisie, survolée, ou repère posé) : nom + détail ; sinon le nom seul, sur une ligne.
local function applyOpen(row: Row)
	local shown = row.open or row.pinned
	row.status.Visible = shown
	row.distance.Visible = shown
	row.action.Visible = shown
	row.button.Size = UDim2.new(1, 0, 0, if shown then ROW_H else ROW_SHORT)
end

local function newRow(parent: Instance): Row
	local button = make("TextButton", {
		Name = "Row",
		AutoButtonColor = false,
		BackgroundTransparency = 1, -- passe anti-IA : pas de fiche ; un trait de crayon sépare les lignes
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, ROW_SHORT),
		Text = "",
		ZIndex = 5,
	}, parent) :: TextButton
	local stroke = Components.stroke(button, K.PaperEdge, 1.5, "Edge")
	stroke.Enabled = false
	make("Frame", {
		Name = "Pencil",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, 0),
		Size = UDim2.new(1, -16, 0, 1),
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, button)
	local box = make("Frame", {
		Name = "IconBox",
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, button) :: Frame
	local icon = Icons.Make(box, "Star", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78),
		ZIndex = 7,
	})
	local name = label(button, {
		Name = "Name",
		Position = UDim2.fromOffset(52, 6),
		Size = UDim2.new(1, -52 - 132, 0, 30),
		FontFace = F.Hand,
		TextSize = 22,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 6,
	})
	local status = label(button, {
		Name = "Status",
		Position = UDim2.fromOffset(52, 36),
		Size = UDim2.new(1, -52 - 132, 0, 26),
		TextSize = 18,
		TextColor3 = K.InkSoft,
		TextWrapped = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 6,
	})
	local action = label(button, {
		Name = "Action",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 6),
		Size = UDim2.fromOffset(124, 28),
		FontFace = F.Hand,
		TextSize = 20,
		TextColor3 = K.GoldInk,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 6,
	})
	local distance = label(button, {
		Name = "Distance",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 36),
		Size = UDim2.fromOffset(124, 24),
		TextSize = 18,
		TextColor3 = K.InkSoft,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 6,
	})
	local row: Row = {
		button = button,
		icon = icon,
		name = name,
		status = status,
		action = action,
		distance = distance,
		stroke = stroke,
		open = false,
		pinned = false,
	}
	-- Détail (prix, état, distance, action) seulement pour la ligne choisie ou survolée.
	local function setOpen(open: boolean)
		row.open = open
		applyOpen(row)
	end
	button.SelectionGained:Connect(function()
		setOpen(true)
	end)
	button.SelectionLost:Connect(function()
		setOpen(false)
	end)
	button.MouseEnter:Connect(function()
		setOpen(true)
	end)
	button.MouseLeave:Connect(function()
		setOpen(false)
	end)
	applyOpen(row)
	return row
end

local function byPrice(a: PadGuide.GuideEntry, b: PadGuide.GuideEntry): boolean
	if a.price ~= b.price then
		return a.price < b.price
	end
	return a.id < b.id
end

local function refreshHints()
	local current = device()
	if current == hintKey then
		return
	end
	hintKey = current
	if hintBar then
		hintBar.set(
			MenuRules.MapHints({ Goto = G.Go, Wheel = V2.Hints.Wheel, Scroll = V2.Hints.Scroll, Close = V2.Hints.Close }),
			current,
			M.HintsTouch,
			V2.Hints.ClickOr
		)
	end
	if closeButton then
		closeButton.set(current)
	end
end

function MapBook.Refresh()
	local column = list
	if column == nil then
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
			row = newRow(column)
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
		row.status.Text = `{price} · {word}`
		row.status.TextColor3 = if entry.state == "Ready" then K.ForestInk else K.InkSoft
		local meters = metersTo(entry.position)
		row.distance.Text = if meters then Strings.Fill(G.Distance, { meters = meters }) else ""
		local active = pin == entry.id
		row.action.Text = if active then G.Remove else G.Go
		row.action.TextColor3 = if active then K.RedInk else K.GoldInk
		row.name.TextColor3 = if active then K.RedInk else K.Ink -- la punaise rouge : l'accent de la carte
		row.pinned = active
		applyOpen(row)
	end
	for id, row in rows do
		if not seen[id] then
			row.button:Destroy()
			rows[id] = nil
		end
	end
	if emptyText then
		emptyText.Visible = #entries == 0
	end
	local note = pinNote
	if note then
		note.Visible = pin ~= nil
		if pin then
			local meters = nil
			for _, entry in entries do
				if entry.id == pin then
					meters = metersTo(entry.position)
				end
			end
			local far = if meters then ` · {meters} m` else ""
			note.Text = `{G.Active} : {Strings.PadName(pin)}{far} — {G.Remove}`
		end
	end

	refreshHints()
end

local function firstSelectable(): GuiObject?
	local note = pinNote
	if note and note.Visible then
		return note
	end
	local first = ordered[1]
	local row = if first then rows[first] else nil
	return if row then row.button else nil
end

-- ===== Construction =====

local function build(playerGui: Instance)
	local scaled =
		Components.scaledScreen(playerGui, "MET_MapBook", DISPLAY_ORDER, deps.getUiScalePreference or function(): number
			return 1
		end, deps.uiScaleChanged)
	scaled.gui.Enabled = true
	screen = scaled
	local win = RefonteKit.Window(scaled.root, "Map", PANEL, {})
	window = win
	local frame = win.frame
	-- Couverture du carnet à la place du bois de la fenêtre (enseigne, coins et contour remplacés).
	for _, child in frame:GetChildren() do
		if child:IsA("UICorner") or child:IsA("UIStroke") or child:IsA("UIGradient") then
			child:Destroy()
		elseif child.Name == "Sign" and child:IsA("GuiObject") then
			child.Visible = false
		end
	end
	MenuKit.DressBook(frame)
	local veil = frame.Parent
	if veil and veil:IsA("Frame") then
		veil.BackgroundColor3 = K.LeatherDark
		veil.BackgroundTransparency = 0.65
	end
	MenuKit.Text(frame, {
		Name = "BookTitle",
		Position = UDim2.fromOffset(34, 12),
		Size = UDim2.fromOffset(240, 54),
		FontFace = F.Hand,
		TextSize = 42,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = M.Title,
		ZIndex = 25,
	})
	closeButton = MenuKit.CloseButton(
		frame,
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -30, 0, 14),
			ZIndex = 27,
		},
		K.LeatherDark,
		function()
			win.close()
		end
	)
	hintBar = MenuKit.HintBar(frame, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -120, 0, 38),
		ZIndex = 26,
	}, K.Stitch)

	-- Double page dans le corps de la fenêtre.
	local body = win.body
	body.Position = UDim2.fromOffset(24, PAGES_TOP)
	body.Size = UDim2.new(1, -48, 1, -(PAGES_TOP + PAGES_BOTTOM))
	local pagesH = PANEL.Y - PAGES_TOP - PAGES_BOTTOM
	local left = MenuKit.BookPage(body, {
		Size = UDim2.new(0.5, 0, 1, 0),
		ClipsDescendants = true,
		ZIndex = 3,
	}, "Left", MARGIN_X, pagesH)
	local right = MenuKit.BookPage(body, {
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0.5, 0, 1, 0),
		ClipsDescendants = true,
		ZIndex = 3,
	}, "Right", nil, pagesH)
	local spine = make("Frame", {
		Name = "Spine",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(0, 18, 1, 0),
		BackgroundColor3 = K.LeatherDark,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, body) :: Frame
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, spine)

	-- Page de gauche : titre, croquis collé (ruban adhésif aux coins), note.
	label(left.frame, {
		Name = "SketchTitle",
		Position = UDim2.fromOffset(MARGIN_X + 16, 8),
		Size = UDim2.new(1, -(MARGIN_X + 32), 0, 44),
		FontFace = F.Hand,
		TextSize = 44,
		Text = M.SketchTitle,
	})
	local sketch = make("Frame", {
		Name = "SketchPaper",
		Position = UDim2.fromOffset(MARGIN_X + 12, 60),
		Size = UDim2.fromOffset(SKETCH_W, SKETCH_H),
		BackgroundColor3 = BRISTOL,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, left.frame) :: Frame
	Components.stroke(sketch, K.PaperEdge, 1.5, "Edge")
	drawSketch(sketch)
	table.insert(entering, sketch)
	for _, x in { 0, 1 } do
		make("Frame", {
			Name = "Tape",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0),
			Size = UDim2.fromOffset(64, 18),
			Rotation = if x == 0 then -30 else 30,
			BackgroundColor3 = Color3.fromHex("E8DDB5"),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 8,
		}, sketch)
	end
	label(left.frame, {
		Name = "SketchNote",
		Position = UDim2.fromOffset(MARGIN_X + 16, 60 + SKETCH_H + 10),
		Size = UDim2.new(1, -(MARGIN_X + 32), 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = M.SketchNote, -- une ligne (l'aide des pas lumineux va dans l'aide du projecteur)
	})

	-- Page de droite : titre, pense-bête du repère actif (ou l'aide), liste qui défile.
	label(right.frame, {
		Name = "ListTitle",
		Position = UDim2.fromOffset(28, 8),
		Size = UDim2.new(1, -56, 0, 44),
		FontFace = F.Hand,
		TextSize = 44,
		Text = G.Title,
	})
	local note = make("TextButton", {
		Name = "PinNote",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(28, 56),
		Size = UDim2.new(1, -56, 0, 56),
		BackgroundColor3 = POSTIT,
		BorderSizePixel = 0,
		FontFace = F.Hand,
		TextSize = 20,
		TextColor3 = K.Ink,
		TextWrapped = true,
		Text = "",
		Rotation = 0, -- la page découpe : pas de pivot (MENUS_V2 §5)
		Visible = false,
		ZIndex = 6,
	}, right.frame) :: TextButton
	MenuKit.Pin(note, UDim2.new(0.5, 0, 0, 2), 7)
	note.Activated:Connect(function()
		local id = PadGuide.GetPin()
		if id then
			onGo(id)
		end
	end)
	pinNote = note
	helpText = label(right.frame, {
		Name = "Help",
		Position = UDim2.fromOffset(28, 56),
		Size = UDim2.new(1, -56, 0, 56),
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = G.Help,
		Visible = false, -- passe anti-IA : pas de paragraphe d'aide dans le menu (MENUS_V2 §9)
	})
	local scroll = make("ScrollingFrame", {
		Name = "List",
		Position = UDim2.fromOffset(20, 124),
		Size = UDim2.new(1, -28, 1, -130),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.fromScale(0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = K.Leather,
		Selectable = false,
		ZIndex = 5,
	}, right.frame) :: ScrollingFrame
	table.insert(entering, scroll)
	local column = make("Frame", {
		Name = "Column",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -22, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 5,
	}, scroll) :: Frame
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, column)
	make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, column)
	list = column
	emptyText = label(right.frame, {
		Name = "Empty",
		Position = UDim2.fromOffset(28, 140),
		Size = UDim2.new(1, -56, 0, 80),
		TextSize = 20,
		Text = G.Empty,
		Visible = false,
	})

	MenuKit.InteractiveAll(frame)
end

-- ===== API =====

function MapBook.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	Components.connect(dependencies.input, "DeviceChanged", function()
		hintKey = ""
		refreshHints()
	end)
	-- Distances et états relus chaque seconde, seulement carte ouverte.
	task.spawn(function()
		while screen ~= nil do
			task.wait(1)
			if window and window.isOpen() then
				pcall(MapBook.Refresh)
			end
		end
	end)
end

function MapBook.IsOpen(): boolean
	return window ~= nil and window.isOpen()
end

function MapBook.Open()
	local win = window
	if win == nil then
		return
	end
	hintKey = ""
	MapBook.Refresh()
	win.open(firstSelectable())
	MenuKit.Cascade(entering)
end

function MapBook.Close()
	if window then
		window.close()
	end
end

function MapBook.Toggle()
	if MapBook.IsOpen() then
		MapBook.Close()
	else
		MapBook.Open()
	end
end

return MapBook
