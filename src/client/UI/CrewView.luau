--!strict
-- CrewView : onglet « Équipe » de Ma station (maquette g) : une carte par poste (Guichet des forfaits, Location, Buvette) pour embaucher et améliorer les qualités en pastilles, et la rangée des futurs métiers. Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §10 bis ; ARBRE_COMPETENCES_XP.md §3.5 ; DEC-042, DEC-046 (Léa), DEC-047
-- (postes de la refonte, pas de salaire au prototype).
-- Contrats : attribut Crew (« Poste=embauché:Speed:Kindness:Extra »), Remotes PostHire(post), PostTrain(post, trait).
-- Prix affichés : CrewRules (prix de la Config, remise de l'arbre plafonnée) ; le serveur recalcule et décide.
-- Touches : croix gauche / droite = poste, croix haut / bas = qualité (navigation native de la sélection), Croix =
-- embaucher / améliorer, Rond = fermer, L1 / R1 = onglet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local CrewRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CrewRules"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))
local Refonte = require(Shared:WaitForChild("Types"):WaitForChild("Refonte"))
local SkillTreeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillTreeRules"))
local XpRules = require(Shared:WaitForChild("Utilities"):WaitForChild("XpRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local StepBar = require(script.Parent:WaitForChild("StepBar"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = CarnetTheme.FromNight -- carnet d'Émile (DEC-076) : mêmes clés que Theme.Colors, valeurs du carnet
local K = Strings.Refonte.Crew
local make = Components.make
local BATTR = ClientContract.BuildingAttributes
local ATTR = ClientContract.PlayerAttributes

local POSTS = { "Tickets", "Rental", "Bar" }
local TRAITS = { "Speed", "Kindness", "Extra" }
-- DEC-064 : 348 (au lieu de 330) pour 12 segments lisibles ; 3 × 348 + 2 × 18 = 1080 (corps de la fenêtre Ma station).
local CARD_W, CARD_H = 348, 330
local TRAIT_BUY_W = 120
local TRAIT_BAR_X = 46
local TRAIT_BAR_W = CARD_W - 24 - TRAIT_BUY_W - 8 - TRAIT_BAR_X -- 150 : jusqu'au bouton d'achat

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?,
	input: any?,
}

type TraitRow = { bar: StepBar.Bar, buy: TextButton }
type CardView = {
	frame: Frame,
	portrait: Frame,
	name: TextLabel,
	level: TextLabel,
	hire: TextButton,
	help: TextLabel,
	traits: { [string]: TraitRow },
	traitBox: Frame,
	lock: TextLabel,
}

local CrewView = {}

local deps: Deps
local cards: { [string]: CardView } = {}
local pending = false

local function totals(): { [string]: number }
	local owned: { [string]: number } = {}
	for id in RefonteView.Skills() do
		owned[id] = 1
	end
	return SkillTreeRules.Totals(owned)
end

-- Conditions d'ouverture des postes (affichage) : location niveau 2, comptoir de la buvette réparé.
local function openContext(): CrewRules.OpenContext
	local summary = StationView.Summarize()
	local barCounter = false
	local station = StationView.Folder()
	if station then
		for _, child in station:GetChildren() do
			if child:GetAttribute(BATTR.Kind) == "Cafe" then
				local steps = RefonteView.ParseCounts(child:GetAttribute(BATTR.Steps))
				if (steps.ServiceCounter or 0) > 0 then
					barCounter = true
				end
			end
		end
	end
	return { rentalLevel = summary.levels.Rental or 0, barCounter = barCounter }
end

local function send(name: string, ...: any)
	if pending then
		return
	end
	pending = true
	task.delay(2, function()
		pending = false
	end)
	if not deps.send(name, ...) then
		pending = false
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
	end
end

local function buildCard(parent: Frame, post: string, index: number): CardView
	local frame = make("Frame", {
		Name = post,
		Position = UDim2.fromOffset((index - 1) * (CARD_W + 18), 0),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, parent) :: Frame
	RefonteKit.Wood(frame)
	Components.label(frame, {
		Name = "Post",
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 28),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = (K.Posts :: any)[post],
		ZIndex = 23,
	}, 22)
	local portrait = Icons.Make(frame, "Hire", {
		Position = UDim2.fromOffset(16, 44),
		Size = UDim2.fromOffset(72, 72),
		ZIndex = 23,
	})
	local name = Components.label(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(100, 46),
		Size = UDim2.fromOffset(210, 36),
		FontFace = Theme.Fonts.Bold,
		Text = (K.Names :: any)[post],
		ZIndex = 23,
	}, 30)
	local level = Components.label(frame, {
		Name = "Level",
		Position = UDim2.fromOffset(100, 82),
		Size = UDim2.fromOffset(120, 28),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		ZIndex = 23,
	}, 22)
	local help = Components.label(frame, {
		Name = "Help",
		Position = UDim2.fromOffset(16, 130),
		Size = UDim2.new(1, -32, 0, 30),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = K.HireHelp,
		ZIndex = 23,
	}, 22)
	local hire = RefonteKit.Button(frame, K.Hire, C.Pine, {
		Name = "Hire",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 176),
		Size = UDim2.new(1, -40, 0, 64),
		TextColor3 = C.NightDeep,
		ZIndex = 24,
	})
	hire.Activated:Connect(function()
		send("PostHire", post)
	end)
	local traitBox = make("Frame", {
		Name = "Traits",
		Position = UDim2.fromOffset(12, 124),
		Size = UDim2.new(1, -24, 0, 196),
		BackgroundTransparency = 1,
		ZIndex = 22,
	}, frame) :: Frame
	local traits: { [string]: TraitRow } = {}
	for row, trait in TRAITS do
		local y = (row - 1) * 64
		Icons.Make(
			traitBox,
			"Trait" .. trait,
			{ Position = UDim2.fromOffset(0, y + 8), Size = UDim2.fromOffset(40, 40), ZIndex = 23 }
		)
		-- Ligne 1 : nom à gauche, compteur « 3 / 12 » à droite (qualités de plus de 10 pastilles) ; ligne 2 : pastilles.
		Components.label(traitBox, {
			Name = trait .. "Name",
			Position = UDim2.fromOffset(TRAIT_BAR_X, y + 2),
			Size = UDim2.fromOffset(TRAIT_BAR_W - 54, 26),
			FontFace = Theme.Fonts.Bold,
			Text = (K.Traits :: any)[trait],
			ZIndex = 23,
		}, 20)
		local counter = Components.label(traitBox, {
			Name = trait .. "Count",
			Position = UDim2.fromOffset(TRAIT_BAR_X + TRAIT_BAR_W - 54, y + 4),
			Size = UDim2.fromOffset(54, 24),
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.Gold,
			TextXAlignment = Enum.TextXAlignment.Right,
			Visible = false,
			ZIndex = 23,
		}, 18)
		local bar = StepBar.new(traitBox, {
			name = trait .. "Steps",
			position = UDim2.fromOffset(TRAIT_BAR_X, y + 34),
			width = TRAIT_BAR_W,
			height = 16,
			zIndex = 23,
		}, counter)
		local buy = RefonteKit.Button(traitBox, "", C.Pine, {
			Name = trait .. "Buy",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, y + 6),
			Size = UDim2.fromOffset(TRAIT_BUY_W, 48),
			TextColor3 = C.NightDeep,
			ZIndex = 24,
		})
		buy.Activated:Connect(function()
			send("PostTrain", post, trait)
		end)
		traits[trait] = { bar = bar, buy = buy }
	end
	local lock = Components.label(frame, {
		Name = "Lock",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 150),
		Size = UDim2.new(1, -32, 0, 90),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 23,
	}, 24)
	return {
		frame = frame,
		portrait = portrait,
		name = name,
		level = level,
		hire = hire,
		help = help,
		traits = traits,
		traitBox = traitBox,
		lock = lock,
	}
end

function CrewView.Build(parent: Frame, dependencies: Deps)
	deps = dependencies
	for index, post in POSTS do
		cards[post] = buildCard(parent, post, index)
	end
	-- Futurs métiers « Bientôt » (pour donner envie, DEC-042).
	local future = make("Frame", {
		Name = "Future",
		Position = UDim2.fromOffset(0, CARD_H + 16),
		Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
		ZIndex = 22,
	}, parent) :: Frame
	for index, job in { "Instructor", "Patrol", "Groomer" } do
		local chip = Components.label(future, {
			Name = job,
			Position = UDim2.fromOffset((index - 1) * 250, 0),
			Size = UDim2.fromOffset(236, 52),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.3,
			TextColor3 = C.Frost,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = `🔒 {(K.Future :: any)[job]} · {K.Soon}`,
			ZIndex = 23,
		}, 22)
		Components.corner(chip, 0.3)
	end
end

function CrewView.Refresh()
	local crew = RefonteView.Crew()
	local tree = totals()
	local context = openContext()
	local cents = RefonteView.Number(ATTR.Cents)
	-- Test PS5 du 14/12 (option A cachée) : embauches et qualités de l'échelle d'un palier fermé ni vendues ni montrées.
	local openTier = MultPrices.TierFromAttribute(RefonteView.Number(ATTR.MultTier))
	for _, post in POSTS do
		local card = cards[post]
		local entry = crew[post]
		local hired = entry ~= nil and entry.hired
		local open = hired
			or (CrewRules.IsOpen(post, context) and MultPrices.Sellable(MultPrices.HireKey(post), openTier))
		card.lock.Visible = not open
		-- Palier fermé (poste ouvert sinon) : « bientôt », jamais la condition d'ouverture ni un prix.
		local tierClosed = not hired and not MultPrices.Sellable(MultPrices.HireKey(post), openTier)
		card.lock.Text = if tierClosed then `🔒 {K.Soon}` else `🔒 {(K.Locked :: any)[post] or K.Soon}`
		card.hire.Visible = open and not hired
		card.help.Visible = open and not hired
		card.traitBox.Visible = hired
		card.level.Visible = hired
		card.name.TextColor3 = if hired then C.Snow else C.Frost
		card.portrait.Visible = open
		card.hire.Selectable = card.hire.Visible
		if open and not hired then
			local price = CrewRules.HirePrice(post, tree) or 0
			card.hire.Text = `{K.Hire} · {RefonteView.MoneyShort(price)}`
			card.hire.BackgroundColor3 = if cents >= price then C.Pine else C.Locked
		end
		if hired and entry then
			local record: Refonte.CrewRecord = {
				hired = true,
				paid = 0,
				traits = { Speed = entry.Speed, Kindness = entry.Kindness, Extra = entry.Extra },
			}
			card.level.Text = Strings.Fill(K.Level, { level = XpRules.StaffLevel(record.traits) })
			local spec = EconomyProgression.Staff[post]
			for _, trait in TRAITS do
				local row = card.traits[trait]
				local steps = if trait == "Speed"
					then spec.SpeedSteps
					elseif trait == "Kindness" then spec.KindnessSteps
					else spec.ExtraSteps
				local current = record.traits[trait] or 0
				-- Test PS5 du 14/12 : la barre s'arrête à la dernière qualité achetable au palier ouvert.
				local shown = current
				while shown < #steps and MultPrices.Sellable(MultPrices.TraitKey(post, trait, shown + 1), openTier) do
					shown += 1
				end
				StepBar.Set(row.bar, current, shown)
				local ok, _, price = CrewRules.CheckTrain(post, trait, record, tree)
				row.buy.Selectable = true
				if ok and price and shown > current then
					row.buy.Text = RefonteView.MoneyShort(price)
					row.buy.BackgroundColor3 = if cents >= price then C.Pine else C.Locked
				else
					row.buy.Text = K.Max
					row.buy.BackgroundColor3 = C.Locked
				end
			end
		else
			for _, trait in TRAITS do
				card.traits[trait].buy.Selectable = false
			end
		end
	end
end

-- Objet à sélectionner à l'ouverture : bouton d'embauche ouvert, sinon 1re qualité du 1er poste embauché.
function CrewView.FirstSelectable(): GuiObject?
	for _, post in POSTS do
		local card = cards[post]
		if card.hire.Visible then
			return card.hire
		end
		if card.traitBox.Visible then
			return card.traits.Speed.buy
		end
	end
	return nil
end

-- Réponses : PostHire, PostTrain.
function CrewView.OnResult(result: any)
	pending = false
	local post = if typeof(result.post) == "string" then result.post else nil
	local card = if post then cards[post] else nil
	if result.ok then
		if result.action == "PostHire" then
			Feedback.Play("Hire", { gui = if card then card.frame else nil })
			local name = if post then (K.Names :: any)[post] else nil
			if typeof(name) == "string" then
				Components.call(deps.hud, "Toast", Strings.Fill(K.Hired, { name = name }))
			end
		else
			local row = if card and typeof(result.line) == "string" then card.traits[result.line] else nil
			Feedback.Play("Upgrade", { gui = if row then row.buy else nil })
		end
	else
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.RefonteError(result.error))
	end
	task.delay(0.15, CrewView.Refresh)
end

return CrewView
