--!strict
-- GuideCard : carte de fin de visite du Guide des Neiges (lot V1-G, DEC-066 point 5, DEC-067 ; CONTENU_V1 §3.10). Propriétaire : ui-ux.
-- Affichage seulement : le serveur a déjà calculé la note et versé la prime (GuideService) ; rien n'est envoyé, rien
-- n'est calculé ici.
--
-- Déclenchement :
-- - Écouteur de la Remote « Notice » (Types/V1.GuideVisitNotice : { kind = "GuideVisit", flakes, previous, best,
--   bestRaised, cents, score, criteria, lowest }), branché dans Init, comme UI/OfflineCard pour « OfflineIncome » (les
--   autres genres de Notice sont ignorés ici ; chaque module écoute la même Remote, aucun ne consomme l'événement).
-- - La carte passe par la file UNIQUE des messages (UI/Notices.Card) : jamais pendant une cinématique ni une fenêtre
--   (garde posée par UI/Refonte), jamais par-dessus une autre carte ; le message d'une ligne se place dessous.
--
-- Contenu :
-- - Titre « Le Guide des Neiges : 3 flocons », 5 flocons (allumés = note, éteints = reste : le nombre est AUSSI écrit),
--   note sur 100, les 5 critères sur 20 (le plus bas encadré en Lanterne ET marqué « À soigner » : jamais la couleur
--   seule), un conseil de Marcel sur le critère le plus bas (une phrase, sans chiffre), la prime si elle a été versée.
-- - Première visite (previous = 0) : une phrase de plus (« voici ton premier flocon »).
-- - Le meilleur niveau monte (bestRaised) : palier de 8 s, titre « Le Guide des Neiges t'a noté ! », contour Or épais,
--   « n flocons · note / 100 » ; sinon carte de 4 s. Un clic ou un toucher ferme plus tôt. Rien à presser à la manette.
--   Le palier n'a PAS de caméra : la cinématique D12 « Nouvelle note » (scène, plans) reste au Lead Luau.
-- - Son : « Star » (nouveau meilleur niveau), « ObjectiveReward » (si une prime est versée), sinon rebond silencieux.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local V1 = require(Shared:WaitForChild("Types"):WaitForChild("V1"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local T = Strings.SnowGuide
local make = Components.make

local DISPLAY_ORDER = 13 -- sous la carte de retour (14), au-dessus du HUD (7) et de ses messages
local CARD_WIDTH = 600 -- comme la planche du Réveil : jamais sous la colonne droite (étoiles, niveau, boosts)
local CARD_TOP = 48 -- pixels de référence, sans planche du Réveil
local CARD_GAP = 12 -- sous la planche et le prochain achat
local SECONDS = 6 -- 6 s : le temps de lire 5 critères et le conseil (4 s trop court)
local SECONDS_RAISED = 8
local MAX_CENTS = 1e12 -- borne d'affichage seulement
local MAX_FLAKES = 5
local CRITERION_MAX = 20
local FLAKE_SIZE = 40
local CELL_HEIGHT = 84

export type Deps = {
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

-- Notice assainie (jamais utilisée telle que reçue).
type Visit = {
	flakes: number,
	previous: number,
	best: number,
	raised: boolean,
	cents: number,
	score: number,
	criteria: { number }, -- 5 entiers 0..20, ordre de V1.GuideCriteria
	lowest: string,
}

local player = Players.LocalPlayer

local GuideCard = {}

local screen: Components.ScaledScreen? = nil
local card: TextButton? = nil
local listening = false

local function whole(value: any, low: number, high: number): number?
	if typeof(value) ~= "number" or value ~= value then
		return nil
	end
	return math.clamp(math.floor(value), low, high)
end

-- « 12,14,8,20,3 » -> { 12, 14, 8, 20, 3 } (5 entiers 0..20), nil sinon.
local function parseCriteria(value: any): { number }?
	if typeof(value) ~= "string" then
		return nil
	end
	local list: { number } = {}
	for part in string.gmatch(value, "[^,]+") do
		local number = tonumber(part)
		if number == nil or number ~= number then
			return nil
		end
		table.insert(list, math.clamp(math.floor(number), 0, CRITERION_MAX))
	end
	if #list ~= #V1.GuideCriteria then
		return nil
	end
	return list
end

-- Valeurs reçues -> visite à montrer, ou nil (notice d'un autre genre, ou valeurs impossibles).
local function sanitize(payload: unknown): Visit?
	if typeof(payload) ~= "table" then
		return nil
	end
	local notice = payload :: any
	if notice.kind ~= "GuideVisit" then
		return nil
	end
	local flakes = whole(notice.flakes, 1, MAX_FLAKES)
	local previous = whole(notice.previous, 0, MAX_FLAKES)
	local best = whole(notice.best, 0, MAX_FLAKES)
	local score = whole(notice.score, 0, 100)
	local criteria = parseCriteria(notice.criteria)
	if flakes == nil or previous == nil or best == nil or score == nil or criteria == nil then
		return nil
	end
	local cents = if typeof(notice.cents) == "number"
			and notice.cents == notice.cents
			and notice.cents > 0
		then math.floor(math.min(notice.cents, MAX_CENTS))
		else 0
	local lowest = if typeof(notice.lowest) == "string" then notice.lowest else ""
	return {
		flakes = flakes,
		previous = previous,
		best = best,
		raised = notice.bestRaised == true,
		cents = cents,
		score = score,
		criteria = criteria,
		lowest = lowest,
	}
end

-- Flocon allumé (plein) ou éteint (pâle) : jamais la couleur seule, le nombre est écrit à côté.
local function dim(icon: Frame, lit: boolean)
	local glyph = icon:FindFirstChild("Glyph") :: TextLabel?
	if glyph then
		glyph.TextTransparency = if lit then 0 else 0.75
		glyph.TextColor3 = if lit then C.Glacier else C.Frost
	end
	local image = icon:FindFirstChild("Image") :: ImageLabel?
	if image then
		image.ImageTransparency = if lit then 0 else 0.75
	end
end

local function textRow(parent: Instance, order: number, size: number, color: Color3, bold: boolean, value: string)
	return make("TextLabel", {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		FontFace = if bold then Theme.Fonts.Bold else Theme.Fonts.Medium,
		TextSize = size,
		TextColor3 = color,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = value,
	}, parent) :: TextLabel
end

-- Une case de critère : nom, « n / 20 », barre, et « À soigner » sous le plus bas.
local function buildCell(parent: Instance, index: number, criterion: string, value: number, isLowest: boolean)
	local cell = make("Frame", {
		Name = criterion,
		LayoutOrder = index,
		Size = UDim2.new(0.2, -4, 1, 0),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
	}, parent) :: Frame
	Components.corner(cell, 0.12)
	if isLowest then
		Components.stroke(cell, C.Lantern, 3, "Lowest")
	end
	local names = T.Criteria :: any
	Components.label(cell, {
		Name = "Name",
		Position = UDim2.fromOffset(4, 4),
		Size = UDim2.new(1, -8, 0, 22),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = if isLowest then C.Lantern else C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = if typeof(names[criterion]) == "string" then names[criterion] else criterion,
	}, 16) -- 16 : « Restauration » tient dans la case (coupé à 20, Play 2026-12-08)
	Components.label(cell, {
		Name = "Value",
		Position = UDim2.fromOffset(4, 26),
		Size = UDim2.new(1, -8, 0, 28),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = Strings.Fill(T.Cell, { n = value }),
	}, 26)
	local track = make("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 10, 0, 57),
		Size = UDim2.new(1, -20, 0, 6),
		BackgroundColor3 = C.NightDeep,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, cell) :: Frame
	Components.corner(track, 0.5)
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(math.clamp(value / CRITERION_MAX, 0, 1), 1),
		BackgroundColor3 = if isLowest then C.Lantern else C.Glacier,
		BorderSizePixel = 0,
	}, track) :: Frame
	Components.corner(fill, 0.5)
	if isLowest then
		Components.label(cell, {
			Name = "Tag",
			Position = UDim2.fromOffset(4, 64),
			Size = UDim2.new(1, -8, 0, 18),
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.Lantern,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = T.Lowest,
		}, 18)
	end
end

-- Vide la carte et la remplit pour cette visite.
local function fill(button: TextButton, visit: Visit)
	for _, child in button:GetChildren() do
		-- Reste : coins, contour, marges et liste (posés une fois par build).
		if
			not (child:IsA("UICorner") or child:IsA("UIStroke") or child:IsA("UIPadding") or child:IsA("UIListLayout"))
		then
			child:Destroy()
		end
	end
	local stroke = button:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = if visit.raised then C.Gold else C.Glacier
		stroke.Thickness = if visit.raised then 4 else 2
	end
	local flakesText = Strings.GuideFlakes(visit.flakes)
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	-- Titre.
	local title = textRow(
		button,
		nextOrder(),
		30,
		if visit.raised then C.Gold else C.Snow,
		true,
		if visit.raised then T.Raised else Strings.Fill(T.Title, { flakes = flakesText })
	)
	title.Name = "Title"

	-- Flocons et note sur 100.
	local row = make("Frame", {
		Name = "Flakes",
		LayoutOrder = nextOrder(),
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, FLAKE_SIZE + 4),
	}, button) :: Frame
	for index = 1, MAX_FLAKES do
		local icon = Icons.Make(row, "Flake", {
			Position = UDim2.fromOffset((index - 1) * (FLAKE_SIZE + 6), 2),
			Size = UDim2.fromOffset(FLAKE_SIZE, FLAKE_SIZE),
		})
		dim(icon, index <= visit.flakes)
	end
	local scoreX = MAX_FLAKES * (FLAKE_SIZE + 6) + 8
	Components.label(row, {
		Name = "Score",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(1, -scoreX, 1, 0),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextWrapped = false,
		Text = Strings.Fill(
			if visit.raised then T.ScoreRaised else T.Score,
			{ flakes = flakesText, score = visit.score }
		),
	}, 30)

	-- Les 5 critères sur 20.
	local cells = make("Frame", {
		Name = "Criteria",
		LayoutOrder = nextOrder(),
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, CELL_HEIGHT),
	}, button) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 5),
	}, cells)
	for index, criterion in V1.GuideCriteria do
		buildCell(cells, index, criterion, visit.criteria[index] or 0, criterion == visit.lowest)
	end

	-- Première visite, conseil de Marcel, prime.
	if visit.previous == 0 then
		local first = textRow(button, nextOrder(), 20, C.Frost, false, T.First)
		first.Name = "First"
	end
	local tip = (T.Tips :: any)[visit.lowest]
	if typeof(tip) == "string" then
		local line = textRow(button, nextOrder(), 22, C.Snow, false, Strings.Fill(T.Marcel, { tip = tip }))
		line.Name = "Tip"
	end
	if visit.cents > 0 then
		local prime = Strings.Fill(T.Prime, { amount = Format.Money(visit.cents) })
		-- Argent gagné : vert billet (2026-12-09, À RELIRE par ui-ux).
		textRow(button, nextOrder(), 26, C.Money, true, prime).Name = "Prime"
	end
end

-- Haut de la carte : sous la planche du Réveil et le prochain achat quand ils sont affichés (repère de la racine
-- mise à l'échelle), sinon CARD_TOP.
local function place(button: TextButton)
	local current = screen
	local bottom = RefonteHud.TopBandBottom()
	local top = CARD_TOP
	if current and bottom then
		local scale = math.max(current.scale.Scale, 0.01)
		top = math.max(CARD_TOP, (bottom + CARD_GAP * scale - current.root.AbsolutePosition.Y) / scale)
	end
	button.Position = UDim2.new(0.5, 0, 0, top)
end

local function show(visit: Visit): GuiObject?
	local button = card
	local current = screen
	if button == nil or current == nil then
		return nil
	end
	current.gui.Enabled = true
	fill(button, visit)
	place(button)
	button.Visible = true
	if visit.raised then
		Feedback.Play(if visit.cents > 0 then "ObjectiveReward" else "Star", { gui = button })
	else
		Feedback.Play("HudPop", { gui = button })
	end
	return button
end

local function hide()
	local button = card
	if button then
		button.Visible = false
	end
end

local function onNotice(payload: unknown)
	local visit = sanitize(payload)
	if visit == nil then
		return
	end
	Notices.Card({
		key = "GuideVisit",
		priority = Notices.Priority.Story + 5,
		duration = if visit.raised then SECONDS_RAISED else SECONDS,
		show = function(): GuiObject?
			return show(visit)
		end,
		hide = hide,
	})
end

local function build(playerGui: Instance, deps: Deps)
	local created = Components.scaledScreen(
		playerGui,
		"MET_GuideCard",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true
	screen = created
	local button = make("TextButton", {
		Name = "GuideCard",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, CARD_TOP),
		Size = UDim2.fromOffset(CARD_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		Visible = false,
	}, created.root) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, button)
	Components.stroke(button, C.Glacier, 2)
	button:SetAttribute(Components.BlocksPointer, true)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 18),
		PaddingRight = UDim.new(0, 18),
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 14),
	}, button)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, button)
	-- Un clic ou un toucher ferme la carte plus tôt ; la file passe à la suite.
	button.Activated:Connect(function()
		Notices.Dismiss("Card", "GuideVisit")
	end)
	-- La hauteur suit le contenu : le message d'une ligne se replace sous la carte.
	button:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if button.Visible then
			Notices.PlaceToast()
		end
	end)
	card = button
end

-- ===== API =====

function GuideCard.Init(dependencies: Deps)
	if screen then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui, dependencies)
	if not listening then
		listening = true
		local ok, err = pcall(Net.OnClientEvent, Network.Names.Notice, onNotice)
		if not ok then
			warn(`[GuideCard] Remote Notice non suivie : {err}`)
		end
	end
end

return GuideCard
