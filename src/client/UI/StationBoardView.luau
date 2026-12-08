--!strict
-- StationBoardView : onglet « Station » de la fenêtre Ma station : note et réputation, forfait et remontées, beauté (3 lieux), service (4 critères), neige, dameuse et la prochaine chose à faire. Propriétaire : ui-ux.
-- Retour PS5 du créateur (2026-12-07, photos de la télé) : l'ancien panneau de la station restait ouvert au
-- centre-droit de l'écran, sous la planche « Réveil de la station », par-dessus le prochain achat, le personnage et le
-- décor. Son contenu est désormais ici, dans une fenêtre centrée fermée par défaut (croix haut / N ou l'icône « Ma
-- station » de la colonne de gauche, puis L1 / R1 jusqu'à « Station » ; Rond / Retour arrière ferme).
-- Règles :
-- - Affichage seulement : valeurs et textes lus par UI/StationPanel.Report (mêmes règles que le panneau : critère le
--   plus faible en évidence, jamais la couleur seule : contour + phrase, flèche dessinée + mot).
-- - Une seule action : « Damer la piste » quand le garage existe (manette : bouton choisi d'office, Croix ; souris et
--   tactile : clic). La fenêtre se ferme d'abord, puis l'intention part (le serveur décide).
-- - Mise en page fixe en pixels de référence (fenêtre 1120 × 600 de StationMenu, page 1080 × 484), mise à l'échelle par
--   le UIScale de la fenêtre : texte ≥ 22 px, lisible à 2-3 m.

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local StationPanel = require(script.Parent:WaitForChild("StationPanel"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local make = Components.make

local PLACES = { "Base", "Rental", "Cafe" }
local CRITERIA = { "Wait", "Welcome", "Food", "Upkeep" }
local CARD_W, CARD_H = 528, 300
local CARD_Y = 56
local GAUGE_Y, GAUGE_STEP, GAUGE_H = 54, 44, 38

export type Deps = {
	onGroom: (() -> ())?, -- ferme la fenêtre puis demande le départ de la dameuse
}

local StationBoardView = {}

local deps: Deps = {}
local page: Frame? = nil
local header: TextLabel
local arrow: Components.Arrow
local domainText: TextLabel
local liftsText: TextLabel
local cards: { Frame } = {}
local beautyTitle: TextLabel
local beautyAdvice: TextLabel
local serviceTitle: TextLabel
local serviceAdvice: TextLabel
local gauges: { [string]: Components.Gauge } = {}
local snowText: TextLabel
local groomText: TextLabel
local groomButton: TextButton
local groomStroke: UIStroke? = nil
local groomNight = false -- le jour : « Damer la piste » grisé (la dameuse ne sort que la nuit)
local adviceBox: Frame
local adviceText: TextLabel

local function card(parent: Frame, name: string, x: number): Frame
	local frame = make("Frame", {
		Name = name,
		Position = UDim2.fromOffset(x, CARD_Y),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, parent) :: Frame
	Components.corner(frame, 0.06)
	table.insert(cards, frame)
	return frame
end

local function title(parent: Frame): TextLabel
	return Components.label(parent, {
		Name = "Title",
		Position = UDim2.fromOffset(16, 10),
		Size = UDim2.fromOffset(CARD_W - 32, 36),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 28)
end

local function gauge(parent: Frame, name: string, index: number, text: string)
	local created = Components.gauge(parent, name, index, 0.4)
	created.frame.Position = UDim2.fromOffset(16, GAUGE_Y + (index - 1) * GAUGE_STEP)
	created.frame.Size = UDim2.fromOffset(CARD_W - 32, GAUGE_H)
	created.name.Text = text
	for _, child in created.frame:GetDescendants() do
		if child:IsA("GuiObject") then
			child.ZIndex = 23
		end
	end
	created.frame.ZIndex = 23
	gauges[name] = created
end

local function advice(parent: Frame, y: number, height: number): TextLabel
	return Components.label(parent, {
		Name = "Advice",
		Position = UDim2.fromOffset(16, y),
		Size = UDim2.fromOffset(CARD_W - 32, height),
		ZIndex = 23,
	}, 24)
end

-- ===== API =====

function StationBoardView.Build(parent: Frame, dependencies: Deps)
	if page then
		return
	end
	deps = dependencies
	page = parent

	-- En-tête : note, réputation et tendance (flèche dessinée + mot) ; forfait et remontées à droite.
	header = Components.label(parent, {
		Name = "Notes",
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.fromOffset(600, 44),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 22,
	}, 32)
	arrow = Components.arrow(parent, {
		Position = UDim2.fromOffset(608, 6),
		Size = UDim2.fromOffset(36, 36),
		ZIndex = 22,
	})
	for _, child in arrow.frame:GetChildren() do
		if child:IsA("GuiObject") then
			child.ZIndex = 22
		end
	end
	domainText = Components.label(parent, {
		Name = "Domain",
		Position = UDim2.fromOffset(660, 0),
		Size = UDim2.fromOffset(420, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = C.Glacier,
		ZIndex = 22,
	}, 22)
	liftsText = Components.label(parent, {
		Name = "Lifts",
		Position = UDim2.fromOffset(660, 26),
		Size = UDim2.fromOffset(420, 26),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 22,
	}, 22)

	-- Beauté : 3 lieux.
	local beauty = card(parent, "Beauty", 0)
	beautyTitle = title(beauty)
	for index, place in PLACES do
		gauge(beauty, place, index, (Strings.Beauty.Places :: any)[place] or place)
	end
	beautyAdvice =
		advice(beauty, GAUGE_Y + #PLACES * GAUGE_STEP + 8, CARD_H - (GAUGE_Y + #PLACES * GAUGE_STEP + 8) - 12)

	-- Service : 4 critères, le plus faible en évidence.
	local service = card(parent, "Service", 1080 - CARD_W)
	serviceTitle = title(service)
	for index, name in CRITERIA do
		gauge(service, name, index, (Strings.Notes.Criteria :: any)[name] or name)
	end
	serviceAdvice =
		advice(service, GAUGE_Y + #CRITERIA * GAUGE_STEP + 6, CARD_H - (GAUGE_Y + #CRITERIA * GAUGE_STEP + 6) - 8)

	-- Neige et dameuse.
	snowText = Components.label(parent, {
		Name = "Snow",
		Position = UDim2.fromOffset(0, 368),
		Size = UDim2.fromOffset(CARD_W, 40),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 22,
	}, 26)
	groomText = Components.label(parent, {
		Name = "GroomerInfo",
		Position = UDim2.fromOffset(1080 - CARD_W, 368),
		Size = UDim2.fromOffset(CARD_W, 40),
		TextColor3 = C.Frost,
		ZIndex = 22,
	}, 24)
	groomButton = RefonteKit.Button(parent, Strings.Groomer.Start, C.Night, {
		Name = "Groom",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(1080, 364),
		Size = UDim2.fromOffset(300, 48),
		Visible = false,
		ZIndex = 23,
	})
	groomStroke = Components.stroke(groomButton, C.Pine, 2, "Ready")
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

	-- La prochaine chose à faire, en bas, sur toute la largeur.
	adviceBox = make("Frame", {
		Name = "Next",
		Position = UDim2.fromOffset(0, 422),
		Size = UDim2.fromOffset(1080, 58),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, parent) :: Frame
	Components.corner(adviceBox, 0.3)
	Components.stroke(adviceBox, C.Lantern, 2, "Lantern")
	adviceText = Components.label(adviceBox, {
		Name = "Text",
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -36, 1, -12),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 26)
end

function StationBoardView.Refresh()
	if page == nil then
		return
	end
	local report = StationPanel.Report()
	if not report.open then
		-- Station pas encore ouverte : pas de note ; on dit quand elle le sera (DEC-018 : jamais sans quoi faire).
		header.Text = Strings.StationBoard.Closed
		header.TextColor3 = C.Snow
		arrow.frame.Visible = false
		domainText.Visible = false
		liftsText.Visible = false
		for _, frame in cards do
			frame.Visible = false
		end
		snowText.Visible = false
		groomText.Visible = false
		groomButton.Visible = false
		adviceText.Text = Strings.StationBoard.ClosedHint
		adviceText.TextColor3 = C.Snow
		return
	end
	header.Text = report.noteLine
	arrow.frame.Visible = true
	Components.setArrow(arrow, report.trend, report.trendColor)
	domainText.Visible = report.domain ~= nil
	domainText.Text = report.domain or ""
	liftsText.Visible = report.lifts ~= nil
	liftsText.Text = report.lifts or ""
	liftsText.TextColor3 = report.liftsColor
	for _, frame in cards do
		frame.Visible = true
	end

	beautyTitle.Text = report.beautyTitle
	for _, place in PLACES do
		local entry = gauges[place]
		local data = report.places[place]
		if entry and data then
			Components.setGauge(
				entry,
				data.value,
				nil,
				if data.exists then nil else "—",
				if data.value >= 100 then C.Gold else C.Pine
			)
		end
	end
	beautyAdvice.Text = report.beautyAdvice
	beautyAdvice.TextColor3 = report.beautyAdviceColor

	serviceTitle.Text = report.serviceTitle
	for _, name in CRITERIA do
		local entry = gauges[name]
		if entry then
			local weak = name == report.weakest
			Components.setGauge(entry, report.criteria[name] or 0, nil, nil, if weak then C.Lantern else C.Glacier)
			entry.focus.Enabled = weak
			entry.name.TextColor3 = if weak then C.Lantern else C.Frost
		end
	end
	serviceAdvice.Text = report.serviceAdvice
	serviceAdvice.TextColor3 = report.serviceAdviceColor

	snowText.Visible = true
	snowText.Text = report.snow
	snowText.TextColor3 = report.snowColor
	-- Dameuse : bouton si le garage existe ; sinon ce qu'il manque (sans piste : la ligne de neige le dit déjà).
	local ready = report.groomer == "Ready"
	groomButton.Visible = ready
	groomText.Visible = not ready and report.groomer ~= "NoSlope"
	groomText.Text = report.groomerText
	-- Le jour, garage construit : bouton grisé avec le temps avant la nuit (texte du rapport, recalculé chaque seconde).
	groomNight = ready and report.groomerNightIn ~= nil
	groomButton.Text = if groomNight then report.groomerText else Strings.Groomer.Start
	groomButton.TextColor3 = if groomNight then C.Frost else C.Snow
	groomButton.AutoButtonColor = not groomNight
	groomButton.Selectable = ready and not groomNight
	if groomStroke then
		groomStroke.Color = if groomNight then C.Locked else C.Pine
	end

	adviceText.Text = Strings.Fill(Strings.StationBoard.Next, { text = report.advice })
	adviceText.TextColor3 = report.adviceColor
end

-- Élément choisi d'office à la manette (nil : rien à choisir, Rond ferme).
function StationBoardView.FirstSelectable(): GuiObject?
	if page and groomButton and groomButton.Visible and not groomNight then
		return groomButton
	end
	return nil
end

return StationBoardView
