--!strict
-- StationBoardView : onglet « Station » de Ma station, en « panneau de la cabane du gardien » (DEC-113, direction B, maquette docs/ui/maquettes/menus-v2/B-station.png). Propriétaire : ui-ux.
-- Sur les planches : plaque émaillée « NOTE DE LA STATION » (note, réputation + flèche + mot de tendance), forfait
-- épinglé (prix, attrait), étiquette de bagage (remontées en service ou à l'arrêt), Beauté (3 lieux ; 4 avec les
-- paliers, DEC-087 : voyants, valeur, étoiles et €/min ; lieu mis en avant = bande or + repère ▶ + nom or), note
-- épinglée (ligne du palier, conseil, aide du village), Service (4 critères en voyants ; le plus faible = voyants rouges
-- + cartouche « 52 · à améliorer »), conseil du service, ardoise « Bulletin du jour » (neige, à faire), bouton doré
-- « Damer la piste » (ou ce qui manque à la dameuse).
-- Inventaire MENUS_V2 §1.1 : aucune information retirée (mêmes textes, lus par UI/StationPanel.Report).
-- Règles :
-- - Affichage seulement ; une seule action : « Damer la piste » (manette : choisi d'office, Croix ; souris, toucher :
--   clic). La fenêtre se ferme d'abord, puis l'intention part (le serveur décide). Le jour : bouton grisé « Damer :
--   nuit dans 4 min » (refus sonore, rien n'est envoyé).
-- - Jamais la couleur seule : flèche dessinée + mot, ▶ + bande, cartouche « à améliorer », texte de l'étiquette.
-- - Page 1080 × 484 (pixels de référence de StationMenu, mise à l'échelle par la fenêtre). Texte ≥ 18 px.
-- - Aucune couleur de UI/Theme (Nuit) n'est posée ici : CarnetKit.DressLive (habillage du reste de la fenêtre) ne
--   touche à rien de cette page ; les couleurs du rapport (Nuit) sont converties en encres selon le fond.

local CarnetRules = require(script.Parent:WaitForChild("CarnetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local MenuRules = require(script.Parent:WaitForChild("MenuRules"))
local StationPanel = require(script.Parent:WaitForChild("StationPanel"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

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

-- Colonnes (page 1080 × 484).
local LEFT_W = 256
local MID_X, MID_W = 274, 420
local RIGHT_X, RIGHT_W = 712, 368
local ROW_Y, ROW_STEP, ROW_H = 46, 40, 34
local NOTE_Y = ROW_Y + 4 * ROW_STEP + 8 -- 214
local GROOM_Y = 420

export type Deps = {
	onGroom: (() -> ())?, -- ferme la fenêtre puis demande le départ de la dameuse
}

type Row = {
	frame: Frame,
	band: Frame?,
	marker: TextLabel?,
	name: TextLabel,
	segments: MenuKit.Segments,
	value: TextLabel,
	box: Frame,
	extra: TextLabel?,
	extraBox: Frame?,
}

local StationBoardView = {}

local deps: Deps = {}
local page: Frame? = nil
local noteValue: TextLabel
local repLine: Frame
local repText: TextLabel
local repArrow: Components.Arrow
local repWord: TextLabel
local closedText: TextLabel
local ticket: Frame
local priceText: TextLabel
local attractText: TextLabel
local tag: Frame
local tagText: TextLabel
local beautyHead: TextLabel
local beautyEarn: TextLabel
local beautyNote: Frame
local tierLine: TextLabel
local beautyAdvice: TextLabel
local beautyHelp: TextLabel
local serviceHead: TextLabel
local serviceNote: Frame
local serviceAdvice: TextLabel
local slate: Frame
local snowText: TextLabel
local todoText: TextLabel
local groomButton: TextButton
local groomLabel: TextLabel
local groomGlyph: Frame
local groomText: TextLabel
local groomNight = false
local rows: { [string]: Row } = {}
local columns: { GuiObject } = {}

-- ===== Encres selon le fond (les couleurs du rapport sont celles de la Nuit) =====

local function role(color: Color3): CarnetRules.InkRole
	return CarnetRules.TextRole(color, NIGHT) or "Ink"
end

local function onPaper(color: Color3): Color3
	return CarnetRules.InkFor(role(color), K.Paper)
end

local function onSlate(color: Color3): Color3
	local r = role(color)
	if r == "GoldInk" then
		return B.ChalkYellow
	elseif r == "ForestInk" then
		return B.ChalkGreen
	elseif r == "RedInk" then
		return L.RedInk
	end
	return B.Chalk
end

-- ===== Construction =====

local function cornerPx(parent: Instance, pixels: number)
	make("UICorner", { CornerRadius = UDim.new(0, pixels) }, parent)
end

local function paperNote(parent: Instance, name: string, position: UDim2, width: number, minHeight: number): Frame
	local note = make("Frame", {
		Name = name,
		Position = position,
		Size = UDim2.fromOffset(width, minHeight),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	cornerPx(note, 3)
	make("UIGradient", { Color = ColorSequence.new(K.PaperLight, B.Ticket), Rotation = 90 }, note)
	Components.stroke(note, K.PaperEdge, 1, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 12),
	}, note)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, note)
	return note
end

local function noteLine(parent: Instance, order: number, size: number, bold: boolean?): TextLabel
	return text(parent, {
		Name = `Line{order}`,
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = if bold then F.BodyBold else F.Body,
		TextSize = size,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = Z + 1,
	})
end

-- Ligne « nom [voyants] valeur [cartouche] » ; `beauty` : étoiles + €/min dans un cartouche de papier à droite.
local function row(parent: Instance, key: string, index: number, label: string, beauty: boolean, width: number): Row
	local frame = make("Frame", {
		Name = key,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, ROW_Y + (index - 1) * ROW_STEP),
		Size = UDim2.fromOffset(width, ROW_H),
		ZIndex = Z,
	}, parent) :: Frame
	local band: Frame? = nil
	local marker: TextLabel? = nil
	local nameX = 0
	if beauty then
		band = make("Frame", {
			Name = "Focus",
			Position = UDim2.fromOffset(-4, -3),
			Size = UDim2.new(1, 8, 1, 6),
			BackgroundColor3 = B.FocusBand,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = Z,
		}, frame) :: Frame
		cornerPx(band :: Frame, 4)
		marker = text(frame, {
			Name = "Marker",
			Size = UDim2.fromOffset(16, ROW_H),
			FontFace = F.BodyBold,
			TextSize = 18,
			TextColor3 = K.BrassLight,
			Text = "▶",
			Visible = false,
			ZIndex = Z + 1,
		})
		nameX = 18
	end
	local nameW = if beauty then 124 else 128
	local name = text(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(nameX, 0),
		Size = UDim2.fromOffset(nameW, ROW_H),
		FontFace = F.BodyBold,
		TextScaled = true,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = label,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 21 }, name)
	local segX = nameX + nameW + 4
	local segments = MenuKit.Segments(frame, SEGMENTS, {
		Position = UDim2.fromOffset(segX, 4),
		Size = UDim2.fromOffset(100, ROW_H - 8),
		ZIndex = Z + 1,
	})
	local boxX = segX + 106
	local box = make("Frame", {
		Name = "ValueBox",
		Position = UDim2.fromOffset(boxX, 3),
		Size = UDim2.fromOffset(if beauty then 40 else width - boxX, ROW_H - 6),
		BackgroundColor3 = B.Enamel,
		BorderSizePixel = 0,
		ZIndex = Z + 1,
	}, frame) :: Frame
	cornerPx(box, 4)
	Components.stroke(box, B.EnamelEdge, 1, "Edge")
	local value = text(box, {
		Name = "Value",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Numbers,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = Z + 2,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 19 }, value)
	make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, value)
	local extra: TextLabel? = nil
	local extraBox: Frame? = nil
	if beauty then
		local extraX = boxX + 46
		local holder = make("Frame", {
			Name = "Stars",
			Position = UDim2.fromOffset(extraX, 3),
			Size = UDim2.fromOffset(width - extraX, ROW_H - 6),
			BackgroundColor3 = B.Ticket,
			BorderSizePixel = 0,
			ZIndex = Z + 1,
		}, frame) :: Frame
		cornerPx(holder, 4)
		Components.stroke(holder, B.EnamelEdge, 1, "Edge")
		local label2 = text(holder, {
			Name = "Text",
			Size = UDim2.fromScale(1, 1),
			FontFace = F.BodyBold,
			TextScaled = true,
			TextColor3 = K.GoldInk,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = Z + 2,
		})
		make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 18 }, label2)
		make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, label2)
		extra = label2
		extraBox = holder
	end
	return {
		frame = frame,
		band = band,
		marker = marker,
		name = name,
		segments = segments,
		value = value,
		box = box,
		extra = extra,
		extraBox = extraBox,
	}
end

local function buildLeft(parent: Frame)
	-- Plaque émaillée vissée : NOTE DE LA STATION, gros chiffre, réputation + flèche + mot.
	local face = MenuKit.EnamelPlate(parent, {
		Name = "NotePlate",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(LEFT_W, 196),
		ZIndex = Z,
	})
	text(face, {
		Name = "Caption",
		Position = UDim2.fromOffset(18, 12),
		Size = UDim2.new(1, -36, 0, 26),
		FontFace = F.Engraved,
		TextScaled = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = S.NoteTitle,
		ZIndex = Z + 1,
	})
	noteValue = text(face, {
		Name = "Note",
		Position = UDim2.fromOffset(10, 40),
		Size = UDim2.new(1, -20, 0, 88),
		FontFace = F.Numbers,
		TextSize = 80,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = Z + 1,
	})
	repLine = make("Frame", {
		Name = "Reputation",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(8, 136),
		Size = UDim2.new(1, -16, 0, 30),
		ZIndex = Z + 1,
	}, face) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, repLine)
	repText = text(repLine, {
		Name = "Text",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		TextSize = 20,
		TextColor3 = K.Ink,
		ZIndex = Z + 1,
	})
	repArrow = Components.arrow(repLine, {
		LayoutOrder = 2,
		Size = UDim2.fromOffset(20, 20),
		ZIndex = Z + 1,
	})
	for _, child in repArrow.frame:GetChildren() do
		if child:IsA("GuiObject") then
			child.ZIndex = Z + 1
		end
	end
	repWord = text(repLine, {
		Name = "Word",
		LayoutOrder = 3,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		FontFace = F.BodyBold,
		TextSize = 20,
		ZIndex = Z + 1,
	})
	closedText = text(face, {
		Name = "Closed",
		Position = UDim2.fromOffset(12, 128),
		Size = UDim2.new(1, -24, 0, 52),
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = Strings.StationBoard.Closed,
		Visible = false,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 20 }, closedText)

	-- Forfait épinglé, un peu de biais (objet feuille : la page ne découpe rien).
	ticket = make("Frame", {
		Name = "Pass",
		Position = UDim2.fromOffset(6, 212),
		Size = UDim2.fromOffset(LEFT_W - 12, 112),
		Rotation = -2,
		BackgroundColor3 = B.Ticket,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	cornerPx(ticket, 4)
	Components.stroke(ticket, K.PaperEdge, 1, "Edge")
	-- Bande perforée du haut (laiton + trous).
	local band = make("Frame", {
		Name = "Band",
		Size = UDim2.new(1, 0, 0, 12),
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, ticket) :: Frame
	cornerPx(band, 3)
	for hole = 1, 9 do
		make("Frame", {
			Name = "Hole",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(hole / 10, 0, 0.5, 0),
			Size = UDim2.fromOffset(5, 5),
			BackgroundColor3 = B.Ticket,
			BorderSizePixel = 0,
			ZIndex = Z,
		}, band)
	end
	MenuKit.Pin(ticket, UDim2.new(0.5, 0, 0, 4), Z + 2)
	text(ticket, {
		Name = "Caption",
		Position = UDim2.fromOffset(14, 18),
		Size = UDim2.new(1, -28, 0, 22),
		FontFace = F.Stamp,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		Text = S.Pass,
		ZIndex = Z + 1,
	})
	priceText = text(ticket, {
		Name = "Price",
		Position = UDim2.fromOffset(14, 40),
		Size = UDim2.new(1, -28, 0, 40),
		FontFace = F.Numbers,
		TextScaled = true,
		TextColor3 = K.Ink,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 36 }, priceText)
	attractText = text(ticket, {
		Name = "Attract",
		Position = UDim2.fromOffset(14, 82),
		Size = UDim2.new(1, -28, 0, 24),
		TextSize = 19,
		TextColor3 = K.InkSoft,
		ZIndex = Z + 1,
	})

	-- Étiquette de bagage : remontées en service (ou à l'arrêt, en rouge + phrase).
	tag = make("Frame", {
		Name = "LiftsTag",
		Position = UDim2.fromOffset(24, 342),
		Size = UDim2.fromOffset(LEFT_W - 28, 58),
		Rotation = -1.5,
		BackgroundColor3 = B.Tag,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, parent) :: Frame
	cornerPx(tag, 4)
	local notch = make("Frame", {
		Name = "Notch",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(41, 41),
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

local function buildMiddle(parent: Frame)
	local column = make("Frame", {
		Name = "Beauty",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(MID_X, 0),
		Size = UDim2.fromOffset(MID_W, 484),
		ZIndex = Z,
	}, parent) :: Frame
	table.insert(columns, column)
	local head = make("Frame", {
		Name = "Head",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(MID_W, 40),
		ZIndex = Z,
	}, column) :: Frame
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
		TextSize = 32,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})
	beautyEarn = text(head, {
		Name = "Earn",
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 34),
		TextSize = 21,
		TextColor3 = K.BrassLight,
		ZIndex = Z + 1,
	})
	for index, place in PLACES do
		rows[place] = row(column, place, index, (Strings.Beauty.Places :: any)[place] or place, true, MID_W)
	end
	beautyNote = paperNote(column, "BeautyNote", UDim2.fromOffset(0, NOTE_Y), MID_W, 120)
	MenuKit.Pin(beautyNote, UDim2.new(0.5, 0, 0, -6), Z + 3)
	tierLine = noteLine(beautyNote, 1, 19)
	beautyAdvice = noteLine(beautyNote, 2, 20, true)
	beautyHelp = noteLine(beautyNote, 3, 18)

	-- Damer la piste : bouton doré (manette : choisi d'office, Croix).
	groomButton = make("TextButton", {
		Name = "Groom",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(MID_W / 2, GROOM_Y),
		Size = UDim2.fromOffset(330, 54),
		AutoButtonColor = true,
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		Selectable = true,
		Text = "",
		Visible = false,
		ZIndex = Z + 1,
	}, column) :: TextButton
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
	groomText = text(column, {
		Name = "GroomerInfo",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(MID_W / 2, GROOM_Y),
		Size = UDim2.fromOffset(MID_W, 52),
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = B.InkSoftLight,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = Z + 1,
	})
	make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = 21 }, groomText)
end

local function buildRight(parent: Frame)
	local column = make("Frame", {
		Name = "Service",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(RIGHT_X, 0),
		Size = UDim2.fromOffset(RIGHT_W, 484),
		ZIndex = Z,
	}, parent) :: Frame
	table.insert(columns, column)
	serviceHead = text(column, {
		Name = "Title",
		Size = UDim2.fromOffset(RIGHT_W, 40),
		FontFace = F.Engraved,
		TextSize = 32,
		TextColor3 = K.Stitch,
		ZIndex = Z + 1,
	})
	for index, name in CRITERIA do
		rows[name] = row(column, name, index, (Strings.Notes.Criteria :: any)[name] or name, false, RIGHT_W)
	end
	serviceNote = paperNote(column, "ServiceNote", UDim2.fromOffset(0, NOTE_Y), RIGHT_W, 56)
	serviceAdvice = noteLine(serviceNote, 1, 20, true)

	-- Ardoise « Bulletin du jour » : neige et prochaine chose à faire, à la craie.
	slate = make("Frame", {
		Name = "Slate",
		Position = UDim2.fromOffset(6, 300),
		Size = UDim2.fromOffset(RIGHT_W - 6, 176),
		BackgroundColor3 = B.SlateFrame,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, column) :: Frame
	cornerPx(slate, 5)
	local board = make("Frame", {
		Name = "Board",
		Position = UDim2.fromOffset(7, 7),
		Size = UDim2.new(1, -14, 1, -14),
		BackgroundColor3 = B.Slate,
		BorderSizePixel = 0,
		ZIndex = Z,
	}, slate) :: Frame
	cornerPx(board, 3)
	make("UIGradient", {
		Color = ColorSequence.new(B.Slate:Lerp(Color3.new(1, 1, 1), 0.06), B.Slate),
		Rotation = 60,
	}, board)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 8),
	}, board)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, board)
	local bulletin = text(board, {
		Name = "Title",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		FontFace = F.Hand,
		TextSize = 22,
		TextColor3 = B.Chalk,
		Text = S.Bulletin,
		ZIndex = Z + 1,
	})
	make("Frame", {
		Name = "Underline",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = B.Chalk,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = Z + 1,
	}, bulletin)
	snowText = text(board, {
		Name = "Snow",
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = F.Hand,
		TextSize = 21,
		TextWrapped = true,
		TextColor3 = B.Chalk,
		ZIndex = Z + 1,
	})
	todoText = text(board, {
		Name = "Todo",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = F.Hand,
		TextSize = 21,
		TextWrapped = true,
		TextColor3 = B.Chalk,
		ZIndex = Z + 1,
	})
end

-- ===== API =====

function StationBoardView.Build(parent: Frame, dependencies: Deps)
	if page then
		return
	end
	deps = dependencies
	page = parent
	buildLeft(parent)
	buildMiddle(parent)
	buildRight(parent)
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

local function setRow(entry: Row, value: number, shownValue: string, roleName: string)
	entry.segments.set(MenuRules.Segments(value, 100, SEGMENTS), roleName)
	entry.value.Text = shownValue
end

function StationBoardView.Refresh()
	if page == nil then
		return
	end
	local report = StationPanel.Report()
	if not report.open then
		-- Station pas encore notée : plaque « — » + phrase ; l'ardoise dit quand elle le sera (DEC-018).
		noteValue.Text = S.NoNote
		repLine.Visible = false
		closedText.Visible = true
		ticket.Visible = false
		tag.Visible = false
		for _, column in columns do
			column.Visible = true
		end
		for _, entry in rows do
			entry.frame.Visible = false
		end
		beautyHead.Text = ""
		beautyEarn.Text = ""
		serviceHead.Text = ""
		beautyNote.Visible = false
		serviceNote.Visible = false
		groomButton.Visible = false
		groomText.Visible = false
		snowText.Visible = false -- la plaque dit déjà « pas encore notée »
		todoText.Text = Strings.StationBoard.ClosedHint
		todoText.TextColor3 = B.ChalkYellow
		return
	end
	closedText.Visible = false
	repLine.Visible = true
	noteValue.Text = tostring(report.note)
	repText.Text = Strings.Fill(S.Reputation, { n = report.reputation })
	local trendInk = onPaper(report.trendColor)
	Components.setArrow(repArrow, report.trend, trendInk)
	repWord.Text = report.trendWord
	repWord.TextColor3 = trendInk

	ticket.Visible = report.passPrice ~= nil
	priceText.Text = report.passPrice or ""
	attractText.Text = Strings.Fill(S.Attract, { value = MenuRules.Multiplier(report.attract) })
	tag.Visible = report.lifts ~= nil
	tagText.Text = report.lifts or ""
	tagText.TextColor3 = if report.liftsIdle then K.RedInk else K.Ink

	-- Beauté.
	beautyHead.Text = report.beautyHead
	beautyEarn.Text = if report.beautyEarn ~= "" then Strings.Fill(S.BeautyEarn, { earn = report.beautyEarn }) else ""
	for _, place in PLACES do
		local entry = rows[place]
		local data = report.places[place]
		local shown = data ~= nil and (place ~= "Village" or report.tiers)
		entry.frame.Visible = shown
		if data and shown then
			local focused = report.tiers and report.beautyFocus == place
			local top = if report.tiers then data.tier >= 4 else data.value >= 100
			setRow(
				entry,
				data.value,
				if data.exists then tostring(math.floor(data.value + 0.5)) else "—",
				MenuRules.SegmentRole(false, focused, top)
			)
			if entry.band then
				(entry.band :: Frame).Visible = focused
			end
			if entry.marker then
				(entry.marker :: TextLabel).Visible = focused
			end
			entry.name.TextColor3 = if focused then K.BrassLight else K.Stitch
			if entry.extraBox and entry.extra then
				(entry.extraBox :: Frame).Visible = report.tiers;
				(entry.extra :: TextLabel).Text = if data.exists then data.stars else ""
			end
		end
	end
	beautyNote.Visible = true
	tierLine.Visible = report.tiers and report.beautyTierLine ~= ""
	tierLine.Text = report.beautyTierLine
	tierLine.TextColor3 = K.Ink
	beautyAdvice.Text = report.beautyAdvice
	beautyAdvice.TextColor3 = onPaper(report.beautyAdviceColor)
	beautyHelp.Visible = report.tiers and report.beautyHelp ~= ""
	beautyHelp.Text = report.beautyHelp
	beautyHelp.TextColor3 = K.InkSoft

	-- Service : le critère le plus faible en rouge + « à améliorer » (jamais la couleur seule).
	serviceHead.Text = report.serviceTitle
	for _, name in CRITERIA do
		local entry = rows[name]
		entry.frame.Visible = true
		local weak = name == report.weakest
		local value = report.criteria[name] or 0
		local number = tostring(math.floor(value + 0.5))
		setRow(
			entry,
			value,
			if weak then Strings.Fill(S.WeakValue, { value = number }) else number,
			MenuRules.SegmentRole(weak, false, false)
		)
		entry.box.BackgroundColor3 = if weak then B.Alert else B.Enamel
		entry.box.Size = UDim2.fromOffset(if weak then RIGHT_W - entry.box.Position.X.Offset else 46, ROW_H - 6)
		entry.value.TextColor3 = if weak then K.Stitch else K.Ink
		entry.value.FontFace = if weak then F.BodyBold else F.Numbers
		entry.name.TextColor3 = if weak then L.RedInk else K.Stitch
	end
	serviceNote.Visible = true
	serviceAdvice.Text = report.serviceAdvice
	serviceAdvice.TextColor3 = if report.weakest then K.RedInk else K.ForestInk

	-- Ardoise : neige et prochaine chose à faire.
	snowText.Visible = true
	snowText.Text = report.snow
	snowText.TextColor3 = onSlate(report.snowColor)
	todoText.Text = Strings.Fill(Strings.StationBoard.Next, { text = report.advice })
	todoText.TextColor3 = onSlate(report.adviceColor)

	-- Dameuse : bouton doré si le garage existe ; sinon ce qu'il manque (sans piste : l'ardoise le dit déjà).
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
end

-- Élément choisi d'office à la manette (nil : rien à choisir, Rond ferme).
function StationBoardView.FirstSelectable(): GuiObject?
	if page and groomButton and groomButton.Visible and not groomNight then
		return groomButton
	end
	return nil
end

-- « Damer la piste » est-il prêt (aide de touche Croix) ?
function StationBoardView.GroomReady(): boolean
	return groomButton ~= nil and groomButton.Visible and not groomNight
end

return StationBoardView
