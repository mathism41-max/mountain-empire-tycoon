--!strict
-- StationBoardView : onglet « Station » de Ma station, sur les planches (DEC-113, direction B). Propriétaire : ui-ux.
-- Passe anti-IA (MENUS_V2 §9, retour du créateur du 2026-12-09) : UNE chose en grand, la note de la station (chiffre
-- énorme, crème cerné), et UNE phrase « à faire » sur une bande de laiton penchée (couleur d'accent de l'écran) ; le
-- reste en petit, sans boîte : réputation (flèche dessinée), neige, deux listes Beauté et Service (nom + voyants : un
-- seul signe par donnée), puis un trait de crayon et le détail de la SEULE ligne choisie (valeur, étoiles et €/s,
-- palier, conseil). Forfait (ticket penché) et remontées (étiquette de bagage) en bas. Créateur (2026-12-12) : le
-- nombre de skieurs quitte le HUD et se lit en bas de la colonne de la note (« 21 skieurs dans ta station »), station
-- notée ou non ; Ma station n'existe qu'avec le bouton Améliorations, avant on voit les skieurs dans le monde.
-- Inventaire MENUS_V2 §1.1 : aucune information retirée ; valeurs, étoiles et conseils sont derrière la sélection
-- (manette : croix directionnelle ; souris : survol ; toucher : toucher la ligne). Sans choix : le lieu mis en avant
-- (avec les paliers), sinon le critère le plus faible.
-- Règles :
-- - Une seule action : « Damer la piste » (manette : choisi d'office, Croix ; souris, toucher : clic). La fenêtre se
--   ferme d'abord, puis l'intention part (le serveur décide). Le jour : bouton grisé « Damer : nuit dans 4 min » (refus
--   sonore, rien n'est envoyé).
-- - Jamais la couleur seule : ▶ devant le lieu mis en avant, tampon « À AMÉLIORER » sur le critère le plus faible,
--   flèche dessinée de la réputation.
-- - Page 1080 × 484 (pixels de référence de StationMenu, mise à l'échelle par la fenêtre). Texte ≥ 18 px.
-- - Entrée en cascade à l'ouverture (MenuKit.Cascade, rien avec « Réduire les mouvements »).
-- - Aucune couleur de UI/Theme (Nuit) n'est posée ici : les couleurs du rapport sont converties en encres claires.

local CarnetRules = require(script.Parent:WaitForChild("CarnetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local StationPanel = require(script.Parent:WaitForChild("StationPanel"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local Players = game:GetService("Players")
local ClientContract = require(
	game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("ClientContract")
)
local Features =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Features"))

export type Deps = {
	onGroom: (() -> ())?, -- ferme la fenêtre puis demande le départ de la dameuse
}

type Row = {
	key: string,
	beauty: boolean,
	frame: Frame,
	marker: TextLabel,
	name: TextLabel,
	segments: MenuKit.Segments,
}

local StationBoardView = {}

-- DEC-181 : « 12,4 » (un chiffre après la virgule) et « 15 230 » (espace entre les milliers).
local function decimal(value: number): string
	return (string.gsub(string.format("%.1f", math.floor(value * 10 + 0.5) / 10), "%.", ","))
end

local function count(value: number): string
	local digits = tostring(math.max(0, math.floor(value)))
	local head = #digits % 3
	local parts = if head > 0 then { string.sub(digits, 1, head) } else {}
	for index = head + 1, #digits, 3 do
		table.insert(parts, string.sub(digits, index, index + 2))
	end
	return table.concat(parts, " ")
end

local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local F = CarnetTheme.Fonts
local L = CarnetTheme.LightInks
local NIGHT = Theme.Colors
local S = Strings.MenusV2.Station
local make = Components.make
local text = MenuKit.Text

local PLACES = { "Base", "Rental", "Cafe", "Village" } -- Village : seulement avec les paliers (DEC-087)
local CRITERIA = { "Wait", "Welcome", "Food", "Upkeep" }
local SEGMENTS = 10
local Z = 23

-- Mise en page (page 1080 × 484) : la note à gauche, les deux listes à droite, le détail sous le trait de crayon.
local LEFT_W = 380
local LIST_X = 440
local COL_W = 300
local SERVICE_X = LIST_X + COL_W + 40
local ROW_Y, ROW_STEP, ROW_H = 48, 44, 36
local NAME_W = 156 -- « Pied des pistes », « Restauration » entiers en 20 px
local LINE_Y = ROW_Y + 4 * ROW_STEP + 6 -- 230
local DETAIL_Y = LINE_Y + 14

local deps: Deps = {}
local page: Frame? = nil
local noteCaption: TextLabel
local noteValue: TextLabel
local repLine: Frame
local repText: TextLabel
local repArrow: Components.Arrow
local closedText: TextLabel
local snowText: TextLabel
local skiersText: TextLabel
local statsText: TextLabel -- DEC-181 : skieurs/min, record (sauvegardé), total depuis le début
local todoStrip: Frame
local todoText: TextLabel
local ticket: Frame
local priceText: TextLabel
local attractText: TextLabel
local tag: Frame
local tagText: TextLabel
local beautyHead: TextLabel
local beautyEarn: TextLabel
local serviceHead: TextLabel
local pencil: Frame
local detail: Frame
local detailLines: { TextLabel } = {}
local groomButton: TextButton
local groomLabel: TextLabel
local groomGlyph: Frame
local groomText: TextLabel
local groomNight = false

local rows: { [string]: Row } = {}
local columns: { Frame } = {}
local chosen: string? = nil -- ligne choisie (sélection, survol, toucher) ; nil : choix par défaut
local lastReport: StationPanel.Report? = nil

-- ===== Encres sur le bois (les couleurs du rapport sont celles de la Nuit) =====

local function role(color: Color3): CarnetRules.InkRole
	return CarnetRules.TextRole(color, NIGHT) or "Ink"
end

local function onWood(color: Color3): Color3
	local r = role(color)
	if r == "GoldInk" then
		return K.BrassLight
	elseif r == "ForestInk" then
		return L.ForestInk
	elseif r == "RedInk" then
		return L.RedInk
	end
	return K.Stitch
end

-- ===== Construction =====

local function cornerPx(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

-- Ligne « ▶ nom  voyants » (sélectionnable : son détail s'affiche sous le trait de crayon).
local function row(parent: Instance, key: string, index: number, label: string, beauty: boolean): Row
	local frame = make("Frame", {
		Name = key,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, ROW_Y + (index - 1) * ROW_STEP),
		Size = UDim2.fromOffset(COL_W, ROW_H),
		Selectable = true,
		ZIndex = Z,
	}, parent) :: Frame
	-- Repère devant le nom (jamais la couleur seule) : ▶ laiton = lieu mis en avant, ! rouge = critère le plus faible.
	local marker = text(frame, {
		Name = "Marker",
		Size = UDim2.fromOffset(16, ROW_H),
		FontFace = F.BodyBold,
		TextSize = 20,
		TextColor3 = if beauty then K.BrassLight else L.RedInk,
		Text = if beauty then "▶" else "!",
		Visible = false,
		ZIndex = Z + 1,
	})
	-- Une seule taille pour tous les noms (Play du 2026-12-10 : TextScaled rapetissait les noms longs), coupés proprement.
	local name = text(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(18, 0),
		Size = UDim2.fromOffset(NAME_W, ROW_H),
		FontFace = F.BodyBold,
		TextSize = 20,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = label,
		ZIndex = Z + 1,
	})
	local segments = MenuKit.Segments(frame, SEGMENTS, {
		Position = UDim2.fromOffset(24 + NAME_W, 9),
		Size = UDim2.fromOffset(COL_W - 24 - NAME_W, ROW_H - 18),
		ZIndex = Z + 1,
	})
	return { key = key, beauty = beauty, frame = frame, marker = marker, name = name, segments = segments }
end

local function buildLeft(parent: Frame)
	noteCaption = text(parent, {
		Name = "NoteCaption",
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.fromOffset(LEFT_W, 26),
		FontFace = F.Engraved,
		TextSize = 22,
		TextColor3 = K.BrassLight,
		Text = S.NoteTitle,
		ZIndex = Z + 1,
	})
	-- La note, énorme : la seule chose qu'on lit à 3 m.
	noteValue = text(parent, {
		Name = "Note",
		Position = UDim2.fromOffset(0, 22),
		Size = UDim2.fromOffset(LEFT_W, 168),
		FontFace = F.Numbers,
		TextSize = 168,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})
	make("UIStroke", {
		Name = "Outline",
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		Color = B.Engrave,
		Thickness = 3,
	}, noteValue)
	repLine = make("Frame", {
		Name = "Reputation",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6, 192),
		Size = UDim2.fromOffset(LEFT_W, 30),
		ZIndex = Z + 1,
	}, parent) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, repLine)
	repArrow = Components.arrow(repLine, {
		LayoutOrder = 1,
		Size = UDim2.fromOffset(22, 22),
		ZIndex = Z + 1,
	})
	for _, child in repArrow.frame:GetChildren() do
		if child:IsA("GuiObject") then
			child.ZIndex = Z + 1
		end
	end
	repText = text(repLine, {
		Name = "Text",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		TextSize = 21,
		TextColor3 = B.InkSoftLight,
		ZIndex = Z + 1,
	})
	closedText = text(parent, {
		Name = "Closed",
		Position = UDim2.fromOffset(6, 192),
		Size = UDim2.fromOffset(LEFT_W, 60),
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = B.InkSoftLight,
		Text = Strings.StationBoard.Closed,
		Visible = false,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 22 }, closedText)
	snowText = text(parent, {
		Name = "Snow",
		Position = UDim2.fromOffset(6, 224),
		Size = UDim2.fromOffset(LEFT_W, 28),
		FontFace = F.Hand,
		TextSize = 21,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})

	-- « À faire » : une bande de laiton penchée, la seule phrase en gros (couleur d'accent de l'écran).
	todoStrip = make("Frame", {
		Name = "Todo",
		Position = UDim2.fromOffset(0, 270),
		Size = UDim2.fromOffset(LEFT_W, 66),
		Rotation = -2,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	cornerPx(todoStrip, 3)
	make("UIGradient", { Color = ColorSequence.new(K.BrassLight, K.Brass), Rotation = 90 }, todoStrip)
	todoText = text(todoStrip, {
		Name = "Text",
		Position = UDim2.fromOffset(16, 4),
		Size = UDim2.new(1, -28, 1, -8),
		FontFace = F.BodyBold,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = K.Ink,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 28 }, todoText)

	-- Damer la piste : bouton de laiton (manette : choisi d'office, Croix).
	groomButton = make("TextButton", {
		Name = "Groom",
		Position = UDim2.fromOffset(10, 356),
		Size = UDim2.fromOffset(330, 54),
		AutoButtonColor = true,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		Selectable = true,
		Text = "",
		Visible = false,
		ZIndex = Z + 1,
	}, parent) :: TextButton
	cornerPx(groomButton, 8)
	make("UIGradient", { Color = ColorSequence.new(K.BrassLight, K.Brass), Rotation = 90 }, groomButton)
	Components.stroke(groomButton, K.BrassDark, 3, "Edge")
	groomButton:SetAttribute(Components.BlocksPointer, true)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, groomButton)
	groomGlyph = make("Frame", {
		Name = "Glyph",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		LayoutOrder = 1,
		ZIndex = Z + 2,
	}, groomButton) :: Frame
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal }, groomGlyph)
	groomLabel = text(groomButton, {
		Name = "Label",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		FontFace = F.BodyBold,
		TextSize = 24,
		TextColor3 = K.Ink,
		Text = Strings.Groomer.Start,
		ZIndex = Z + 2,
	})
	groomButton.Activated:Connect(function()
		if groomNight then
			-- Le jour : bouton grisé « Damer : nuit dans N min » ; la fenêtre reste ouverte, rien n'est envoyé.
			Feedback.Play("Refuse", { gui = groomButton })
			return
		end
		Feedback.Play("UiConfirm", { gui = groomButton })
		if deps.onGroom then
			deps.onGroom()
		end
	end)
	groomText = text(parent, {
		Name = "GroomerInfo",
		Position = UDim2.fromOffset(10, 356),
		Size = UDim2.fromOffset(LEFT_W - 10, 54),
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = B.InkSoftLight,
		Visible = false,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 21 }, groomText)
	-- Skieurs présents (créateur, 2026-12-12) : sous « Damer la piste », écriture du carnet, lisible à 2-3 m (24 px).
	skiersText = text(parent, {
		Name = "Skiers",
		Position = UDim2.fromOffset(6, 424),
		Size = UDim2.fromOffset(LEFT_W - 6, 40),
		FontFace = F.Hand,
		TextScaled = true,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 26 }, skiersText)
	statsText = text(parent, {
		Name = "SkiersStats",
		Position = UDim2.fromOffset(6, 464),
		Size = UDim2.fromOffset(LEFT_W - 6, 48),
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = B.InkSoftLight,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 20 }, statsText)
end

local function column(parent: Frame, name: string, x: number): Frame
	local frame = make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(COL_W, LINE_Y),
		ZIndex = Z,
	}, parent) :: Frame
	table.insert(columns, frame)
	return frame
end

local renderDetail: () -> ()

local function watch(entry: Row)
	local function choose()
		chosen = entry.key
		renderDetail()
	end
	local function release()
		if chosen == entry.key then
			chosen = nil
			renderDetail()
		end
	end
	entry.frame.SelectionGained:Connect(choose)
	entry.frame.SelectionLost:Connect(release)
	entry.frame.MouseEnter:Connect(choose)
	entry.frame.MouseLeave:Connect(release)
	entry.frame.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			choose()
		end
	end)
end

local function buildLists(parent: Frame)
	local beauty = column(parent, "Beauty", LIST_X)
	beauty.Visible = not Features.FinalLooks -- DEC-185 : beauté retirée, colonne cachée
	local head = make("Frame", {
		Name = "Head",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(COL_W + 40, 40),
		ZIndex = Z,
	}, beauty) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, head)
	beautyHead = text(head, {
		Name = "Title",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 40),
		FontFace = F.Engraved,
		TextSize = 30,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})
	beautyEarn = text(head, {
		Name = "Earn",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		TextSize = 19,
		TextColor3 = K.BrassLight,
		ZIndex = Z + 1,
	})
	for index, place in PLACES do
		rows[place] = row(beauty, place, index, (Strings.Beauty.Places :: any)[place] or place, true)
		watch(rows[place])
	end

	local service = column(parent, "Service", SERVICE_X)
	serviceHead = text(service, {
		Name = "Title",
		Size = UDim2.fromOffset(COL_W, 40),
		FontFace = F.Engraved,
		TextSize = 30,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})
	for index, name in CRITERIA do
		rows[name] = row(service, name, index, (Strings.Notes.Criteria :: any)[name] or name, false)
		watch(rows[name])
	end

	-- Trait de crayon (pas de boîte) puis le détail de la ligne choisie, écrit à même le bois.
	pencil = make("Frame", {
		Name = "Pencil",
		Position = UDim2.fromOffset(LIST_X, LINE_Y),
		Size = UDim2.fromOffset(1080 - LIST_X, 2),
		Rotation = -0.4,
		BackgroundColor3 = B.InkSoftLight,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	detail = make("Frame", {
		Name = "Detail",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(LIST_X, DETAIL_Y),
		Size = UDim2.fromOffset(1080 - LIST_X, 120),
		ZIndex = Z,
	}, parent) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, detail)
	for index = 1, 3 do
		detailLines[index] = text(detail, {
			Name = `Line{index}`,
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = if index == 1 then F.BodyBold else F.Body,
			TextSize = if index == 1 then 22 else 19,
			TextWrapped = index ~= 1, -- 1re ligne : une seule ligne, coupée proprement
			TextTruncate = if index == 1 then Enum.TextTruncate.AtEnd else Enum.TextTruncate.None,
			TextColor3 = if index == 1 then K.Stitch else B.InkSoftLight,
			ZIndex = Z + 1,
		})
	end
end

local function buildBottom(parent: Frame)
	-- Forfait : ticket penché, punaisé (prix en grand, attrait en petit).
	ticket = make("Frame", {
		Name = "Pass",
		Position = UDim2.fromOffset(LIST_X + 6, 384),
		Size = UDim2.fromOffset(220, 90),
		Rotation = -4,
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	cornerPx(ticket, 4)
	MenuKit.Pin(ticket, UDim2.new(0.5, 0, 0, 4), Z + 2)
	text(ticket, {
		Name = "Caption",
		Position = UDim2.fromOffset(14, 8),
		Size = UDim2.new(1, -28, 0, 20),
		FontFace = F.Stamp,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = S.Pass,
		ZIndex = Z + 1,
	})
	priceText = text(ticket, {
		Name = "Price",
		Position = UDim2.fromOffset(14, 28),
		Size = UDim2.new(1, -28, 0, 36),
		FontFace = F.Numbers,
		TextScaled = true,
		TextColor3 = K.Ink,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 34 }, priceText)
	attractText = text(ticket, {
		Name = "Attract",
		Position = UDim2.fromOffset(14, 64),
		Size = UDim2.new(1, -28, 0, 22),
		TextSize = 18,
		TextColor3 = K.InkSoft,
		ZIndex = Z + 1,
	})

	-- Remontées : étiquette de bagage penchée de l'autre côté.
	tag = make("Frame", {
		Name = "LiftsTag",
		Position = UDim2.fromOffset(LIST_X + 280, 400),
		Size = UDim2.fromOffset(300, 56),
		Rotation = 2.5,
		BackgroundColor3 = B.Tag,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	cornerPx(tag, 4)
	local notch = make("Frame", {
		Name = "Notch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(40, 40),
		Rotation = 45,
		BackgroundColor3 = B.Tag,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, tag) :: Frame
	cornerPx(notch, 4)
	local eyelet = make("Frame", {
		Name = "Eyelet",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = B.Plank,
		BorderSizePixel = 0,
		ZIndex = Z + 1,
	}, tag) :: Frame
	cornerPx(eyelet, 5)
	Components.stroke(eyelet, K.Brass, 2, "Ring")
	tagText = text(tag, {
		Name = "Text",
		Position = UDim2.fromOffset(18, 4),
		Size = UDim2.new(1, -26, 1, -8),
		FontFace = F.BodyBold,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = K.Ink,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 20 }, tagText)
end

-- ===== Détail de la ligne choisie =====

local function setLine(index: number, value: string, color: Color3?)
	local label = detailLines[index]
	label.Text = value
	label.Visible = value ~= ""
	if color then
		label.TextColor3 = color
	end
end

-- Ligne montrée sans choix : le lieu mis en avant (paliers), sinon le critère le plus faible, sinon le 1er lieu.
local function defaultKey(report: StationPanel.Report): string
	if report.tiers and report.beautyFocus and report.places[report.beautyFocus] then
		return report.beautyFocus :: string
	end
	return report.weakest or "Base"
end

renderDetail = function()
	local report = lastReport
	if report == nil or not report.open then
		for index = 1, 3 do
			setLine(index, "")
		end
		return
	end
	local key = chosen or defaultKey(report)
	local entry = rows[key]
	if entry == nil or not entry.frame.Visible then
		key = defaultKey(report)
		entry = rows[key]
	end
	if entry == nil then
		return
	end
	-- Une ligne : nom, valeur et effet (étoiles, €/s) ; le conseil en 2e ligne seulement sans bouton à l'écran (Play
	-- du 2026-12-10 : la bande « à faire » et « Damer » disent déjà quoi faire).
	local advice = ""
	local adviceColor = B.InkSoftLight
	if entry.beauty then
		local data = report.places[key]
		local value = if data and data.exists then tostring(math.floor(data.value + 0.5)) else "—"
		local first = `{entry.name.Text} {value}`
		if report.tiers and data and data.exists and data.stars ~= "" then
			first ..= ` · {data.stars}`
		end
		setLine(1, first, K.Stitch)
		if (report.tiers and report.beautyFocus == key) or not report.tiers then
			advice, adviceColor = report.beautyAdvice, onWood(report.beautyAdviceColor)
		end
	else
		local value = tostring(math.floor((report.criteria[key] or 0) + 0.5))
		local weak = key == report.weakest
		local shown = if weak then Strings.Fill(S.WeakValue, { value = value }) else value
		setLine(1, `{entry.name.Text} {shown}`, if weak then L.RedInk else K.Stitch)
		if weak or report.weakest == nil then
			advice, adviceColor = report.serviceAdvice, onWood(report.serviceAdviceColor)
		end
	end
	setLine(2, if groomButton.Visible then "" else advice, adviceColor)
	setLine(3, "")
	for _, other in rows do
		if other.beauty then
			other.marker.Visible = report.tiers and report.beautyFocus == other.key
		end
	end
end

-- ===== API =====

function StationBoardView.Build(parent: Frame, dependencies: Deps)
	if page then
		return
	end
	deps = dependencies
	page = parent
	buildLeft(parent)
	buildLists(parent)
	buildBottom(parent)
end

-- Entrée de l'onglet (ouverture de Ma station ou retour sur l'onglet) : cascade courte, de la note vers le bas.
function StationBoardView.Enter()
	if page == nil then
		return
	end
	chosen = nil
	renderDetail()
	MenuKit.Cascade({
		noteCaption,
		noteValue,
		repLine,
		snowText,
		todoStrip,
		groomButton,
		skiersText,
		columns[1],
		columns[2],
		detail,
		ticket,
		tag,
	})
end

-- Icône du bouton Damer : Croix à la manette (rien au clavier et au toucher : le bouton se clique).
function StationBoardView.SetDevice(device: string)
	if groomGlyph == nil then
		return
	end
	for _, child in groomGlyph:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if device == "Gamepad" then
		MenuKit.PadGlyph(groomGlyph, "ButtonA", 34)
	end
end

-- Voyants : crème pour une valeur normale, laiton pour le lieu mis en avant (accent), rouge pour le plus faible.
local function setRow(entry: Row, value: number, roleName: string)
	entry.segments.set(
		MenuRules.Segments(value, 100, SEGMENTS),
		if roleName == "Weak" or roleName == "Focus" then roleName else "Quiet"
	)
end

function StationBoardView.Refresh()
	if page == nil then
		return
	end
	local report = StationPanel.Report()
	lastReport = report
	skiersText.Text = Strings.Fill((S :: any)[CarnetRules.SkiersKey(report.skiers)], { n = report.skiers })
	local rate = Players.LocalPlayer:GetAttribute(ClientContract.PlayerAttributes.ArrivalsPerMinute)
	rate = if typeof(rate) == "number" and rate == rate and rate > 0 then rate else 0
	local best = Players.LocalPlayer:GetAttribute(ClientContract.PlayerAttributes.SkiersPerMinuteBest)
	local bestRate = math.max(rate, if typeof(best) == "number" and best == best then best else 0)
	local total = Players.LocalPlayer:GetAttribute(ClientContract.PlayerAttributes.SkiersWelcomed)
	statsText.Text = Strings.Fill(S.SkiersStats, {
		rate = decimal(rate),
		best = decimal(bestRate),
		total = count(if typeof(total) == "number" then total else 0),
	})
	if not report.open then
		-- Station pas encore notée : « — » en grand + phrase ; la bande « à faire » dit quand elle le sera (DEC-018).
		noteValue.Text = S.NoNote
		repLine.Visible = false
		closedText.Visible = true
		snowText.Visible = false
		ticket.Visible = false
		tag.Visible = false
		for _, frame in columns do
			frame.Visible = false
		end
		pencil.Visible = false
		detail.Visible = false
		groomButton.Visible = false
		groomText.Visible = false
		todoText.Text = Strings.StationBoard.ClosedHint
		return
	end
	closedText.Visible = false
	repLine.Visible = true
	for _, frame in columns do
		frame.Visible = true
	end
	pencil.Visible = true
	detail.Visible = true
	noteValue.Text = tostring(report.note)
	repText.Text = Strings.Fill(S.Reputation, { n = report.reputation })
	Components.setArrow(repArrow, report.trend, onWood(report.trendColor))

	ticket.Visible = report.passPrice ~= nil
	priceText.Text = report.passPrice or ""
	attractText.Text = Strings.Fill(S.Attract, { value = MenuRules.Multiplier(report.attract) })
	tag.Visible = report.lifts ~= nil
	tagText.Text = report.lifts or ""
	tagText.TextColor3 = if report.liftsIdle then K.RedInk else K.Ink

	-- Beauté : nom + voyants ; valeur, étoiles et €/s dans le détail de la ligne choisie.
	beautyHead.Text = report.beautyHead
	beautyEarn.Text = if report.beautyEarn ~= "" then Strings.Fill(S.BeautyEarn, { earn = report.beautyEarn }) else ""
	for _, place in PLACES do
		local entry = rows[place]
		local data = report.places[place]
		local shown = data ~= nil and (place ~= "Village" or report.tiers)
		entry.frame.Visible = shown
		if data and shown then
			local focused = report.tiers and report.beautyFocus == place
			setRow(entry, data.value, MenuRules.SegmentRole(false, focused, false))
			entry.name.TextColor3 = if focused then K.BrassLight else K.Stitch
		end
	end

	-- Service : le critère le plus faible en rouge + « ! » (jamais la couleur seule) ; « à améliorer » dans son détail.
	serviceHead.Text = report.serviceTitle
	for _, name in CRITERIA do
		local entry = rows[name]
		entry.frame.Visible = true
		local weak = name == report.weakest
		setRow(entry, report.criteria[name] or 0, MenuRules.SegmentRole(weak, false, false))
		entry.name.TextColor3 = if weak then L.RedInk else K.Stitch
		entry.marker.Visible = weak
	end

	-- Neige (une ligne) et la phrase « à faire » sur la bande de laiton.
	snowText.Visible = true
	snowText.Text = report.snow
	snowText.TextColor3 = onWood(report.snowColor)
	todoText.Text = report.advice

	-- Dameuse : bouton de laiton si le garage existe ; sinon ce qu'il manque (sans piste : la bande le dit déjà).
	local ready = report.groomer == "Ready"
	groomButton.Visible = ready
	groomText.Visible = not ready and report.groomer ~= "NoSlope"
	groomText.Text = report.groomerText
	groomNight = ready and report.groomerNightIn ~= nil
	groomLabel.Text = if groomNight then report.groomerText else Strings.Groomer.Start
	groomLabel.TextColor3 = if groomNight then K.LockedInk else K.Ink
	groomButton.BackgroundColor3 = if groomNight then K.PaperShade else K.Brass
	local shine = groomButton:FindFirstChildOfClass("UIGradient")
	if shine then
		shine.Enabled = not groomNight
	end
	groomButton.AutoButtonColor = not groomNight
	groomButton.Selectable = ready and not groomNight
	groomButton:SetAttribute(MenuKit.DisabledAttribute, groomNight)
	groomGlyph.Visible = not groomNight
	renderDetail()
end

-- Élément choisi d'office à la manette : « Damer la piste » s'il est prêt, sinon la ligne montrée par défaut (la
-- croix directionnelle parcourt ensuite les lignes et leur détail). nil : station pas encore notée (Rond ferme).
function StationBoardView.FirstSelectable(): GuiObject?
	if page == nil then
		return nil
	end
	if groomButton and groomButton.Visible and not groomNight then
		return groomButton
	end
	local report = lastReport
	if report and report.open then
		local entry = rows[defaultKey(report)]
		if entry and entry.frame.Visible then
			return entry.frame
		end
		return rows.Base.frame
	end
	return nil
end

-- « Damer la piste » est-il prêt (aide de touche Croix) ?
function StationBoardView.GroomReady(): boolean
	return groomButton ~= nil and groomButton.Visible and not groomNight
end

return StationBoardView
