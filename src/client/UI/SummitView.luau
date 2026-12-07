--!strict
-- SummitView : onglet « Chalet » de la fenêtre Ma station : avancement du grand chalet (n / 11 en 11 marches), les 2 prochaines étapes et leur prix, avantages obtenus, boutons « Y aller » / « Redescendre » et « Déplacer le chalet ». Propriétaire : ui-ux.
-- Spécification : docs/ui/GRAND_CHALET_UI.md §3 ; docs/design/GRAND_CHALET.md v1.1 §2.2 (point 5), §4.1 (« le menu ne
-- vend rien : on achète sur place »), §5.1.
-- Règles :
-- - Affichage et intentions seulement (UI/SummitUi : Travel, Move ; lecture SummitController.GetInfo). Onglet absent
--   avant la découverte (UI/StationMenu, secret D9).
-- - Manette : « Y aller » choisi d'office (Croix) ; croix gauche / droite vers « Déplacer » ; Rond ferme (fenêtre).
-- - Jamais la couleur seule : chaque état a son mot (« Prête : va sur la plaque ! », « encore 4 600 € »).
-- - Mise en page fixe en pixels de référence (page 1080 × 484 de StationMenu), texte ≥ 20 px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local T = Strings.Summit
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local PAGE_W = 1080
local STEP_GAP = 6
local CARD_W, CARD_H = 528, 178
local CARD_Y = 92
local SITE_LETTERS = { "A", "B" }

export type Deps = {
	summitUi: any, -- UI/SummitUi : GetInfo, IsOnSummit, Travel, Move
	onBefore: (() -> ())?, -- avant une intention (fermer la fenêtre)
}

type PlateCard = {
	frame: Frame,
	kind: TextLabel,
	name: TextLabel,
	price: TextLabel,
	perk: TextLabel,
	status: TextLabel,
	fill: Frame,
	stroke: UIStroke,
}

local SummitView = {}

local deps: Deps
local page: Frame? = nil
local title: TextLabel
local where: TextLabel
local steps: { Frame } = {}
local plateCards: { PlateCard } = {}
local doneText: TextLabel
local perksText: TextLabel
local vipText: TextLabel
local helpText: TextLabel
local travelButton: TextButton
local moveButton: TextButton

local function plateCard(parent: Frame, index: number): PlateCard
	local frame = make("Frame", {
		Name = `Plate{index}`,
		Position = UDim2.fromOffset((index - 1) * (PAGE_W - CARD_W), CARD_Y),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, parent) :: Frame
	Components.corner(frame, 0.08)
	local stroke = Components.stroke(frame, C.Wood, 2, "State")
	Icons.Make(frame, "Chalet", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(56, 56), ZIndex = 23 })
	local kind = Components.label(frame, {
		Name = "Kind",
		Position = UDim2.fromOffset(84, 8),
		Size = UDim2.fromOffset(CARD_W - 100, 24),
		TextColor3 = C.Frost,
		ZIndex = 23,
	}, 20)
	local name = Components.label(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(84, 32),
		Size = UDim2.fromOffset(CARD_W - 250, 40),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 28)
	local price = Components.label(frame, {
		Name = "Price",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 30),
		Size = UDim2.fromOffset(150, 42),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, 30)
	local perk = Components.label(frame, {
		Name = "Perk",
		Position = UDim2.fromOffset(16, 82),
		Size = UDim2.fromOffset(CARD_W - 32, 28),
		TextColor3 = C.Glacier,
		ZIndex = 23,
	}, 22)
	local status = Components.label(frame, {
		Name = "Status",
		Position = UDim2.fromOffset(16, 114),
		Size = UDim2.fromOffset(CARD_W - 32, 32),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 24)
	local track = make("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 16, 1, -22),
		Size = UDim2.new(1, -32, 0, 10),
		BackgroundColor3 = C.Night,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 23,
	}, frame) :: Frame
	Components.corner(track, 0.5)
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Gold,
		BorderSizePixel = 0,
		ZIndex = 24,
	}, track) :: Frame
	Components.corner(fill, 0.5)
	return {
		frame = frame,
		kind = kind,
		name = name,
		price = price,
		perk = perk,
		status = status,
		fill = fill,
		stroke = stroke,
	}
end

local function before()
	if deps.onBefore then
		deps.onBefore()
	end
end

function SummitView.Build(parent: Frame, dependencies: Deps)
	if page then
		return
	end
	deps = dependencies
	page = parent

	title = Components.label(parent, {
		Name = "Title",
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(620, 44),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		ZIndex = 22,
	}, 32)
	where = Components.label(parent, {
		Name = "Where",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 8),
		Size = UDim2.fromOffset(420, 30),
		TextColor3 = C.Glacier,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 22,
	}, 22)

	-- 11 marches : une par bloc, pleine (Or + coche) quand le bloc est posé.
	local count = SummitRules.BlockCount
	local stepW = (PAGE_W - (count - 1) * STEP_GAP) / count
	for index = 1, count do
		local step = make("Frame", {
			Name = `Step{index}`,
			Position = UDim2.fromOffset((index - 1) * (stepW + STEP_GAP), 52),
			Size = UDim2.fromOffset(stepW, 26),
			BackgroundColor3 = C.NightDeep,
			BorderSizePixel = 0,
			ZIndex = 22,
		}, parent) :: Frame
		Components.corner(step, 0.3)
		Components.label(step, {
			Name = "Mark",
			Size = UDim2.fromScale(1, 1),
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.NightDeep,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "",
			ZIndex = 23,
		}, 20)
		steps[index] = step
	end

	plateCards[1] = plateCard(parent, 1)
	plateCards[2] = plateCard(parent, 2)
	doneText = Components.label(parent, {
		Name = "Done",
		Position = UDim2.fromOffset(0, CARD_Y + 40),
		Size = UDim2.fromOffset(PAGE_W, 60),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.Done,
		Visible = false,
		ZIndex = 22,
	}, 36)

	perksText = Components.label(parent, {
		Name = "Perks",
		Position = UDim2.fromOffset(0, CARD_Y + CARD_H + 10),
		Size = UDim2.fromOffset(PAGE_W, 30),
		ZIndex = 22,
	}, 22)
	vipText = Components.label(parent, {
		Name = "Vip",
		Position = UDim2.fromOffset(0, CARD_Y + CARD_H + 42),
		Size = UDim2.fromOffset(PAGE_W, 28),
		TextColor3 = C.Frost,
		ZIndex = 22,
	}, 22)
	helpText = Components.label(parent, {
		Name = "Help",
		Position = UDim2.fromOffset(0, 352),
		Size = UDim2.fromOffset(PAGE_W, 28),
		TextColor3 = C.Frost,
		Text = T.BuyOnSite,
		ZIndex = 22,
	}, 22)

	travelButton = RefonteKit.Button(parent, T.Travel.Up, C.Pine, {
		Name = "Travel",
		Position = UDim2.fromOffset(0, 400),
		Size = UDim2.fromOffset(340, 64),
		TextColor3 = C.NightDeep,
		ZIndex = 23,
	})
	travelButton.Activated:Connect(function()
		local dir: "Up" | "Down" = if deps.summitUi.IsOnSummit() then "Down" else "Up"
		before()
		deps.summitUi.Travel(dir)
	end)
	moveButton = RefonteKit.Button(parent, T.Move, C.Night, {
		Name = "Move",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromOffset(PAGE_W, 400),
		Size = UDim2.fromOffset(380, 64),
		ZIndex = 23,
	})
	Components.stroke(moveButton, C.WoodLight, 2, "Wood")
	moveButton.Activated:Connect(function()
		deps.summitUi.Move()
	end)
end

local function renderPlate(card: PlateCard, plate: any, cents: number)
	if plate == nil then
		card.frame.Visible = false
		return
	end
	card.frame.Visible = true
	card.kind.Text = if plate.kind == "Annex" then T.Annex else T.Spine
	local name = (T.Blocks :: any)[plate.block]
	card.name.Text = if typeof(name) == "string" then name else plate.block
	card.price.Text = RefonteView.MoneyShort(plate.price)
	local perk = (T.BlockPerks :: any)[plate.block]
	local help = if typeof(perk) == "string" then (T.PerkHelp :: any)[perk] else nil
	card.perk.Visible = typeof(help) == "string"
	card.perk.Text = if typeof(help) == "string" then `★ {help}` else ""
	local ready = cents >= plate.price
	card.status.Text = if ready
		then T.Ready
		else Strings.Fill(T.Missing, { amount = RefonteView.MoneyShort(plate.price - cents) })
	card.status.TextColor3 = if ready then C.Pine else C.Snow
	card.stroke.Color = if ready then C.Pine else C.Wood
	card.fill.BackgroundColor3 = if ready then C.Pine else C.Gold
	card.fill.Size = UDim2.fromScale(if plate.price > 0 then math.clamp(cents / plate.price, 0, 1) else 1, 1)
end

function SummitView.Refresh()
	if page == nil then
		return
	end
	local info = deps.summitUi.GetInfo()
	if info == nil or info.discovered ~= true then
		return
	end
	local onSummit = deps.summitUi.IsOnSummit() == true
	title.Text = Strings.Fill(T.Step, { count = info.count, total = info.total })
	where.Text = if onSummit
		then T.Here
		elseif info.count > 0 then Strings.Fill(T.Site, { site = SITE_LETTERS[info.site] or "A" })
		else ""

	local gc = RefonteView.Number(ATTR.SummitState)
	for index, step in steps do
		local owned = SummitRules.Has(gc, index)
		step.BackgroundColor3 = if owned then C.Gold else C.NightDeep
		local mark = step:FindFirstChild("Mark")
		if mark and mark:IsA("TextLabel") then
			mark.Text = if owned then "✔" else ""
		end
	end

	local cents = RefonteView.Number(ATTR.Cents)
	local plates = info.plates or {}
	-- Avant le 1er bloc, deux plaques « Fondations » (une par emplacement) : une seule carte suffit.
	local first = plates[1]
	local second = plates[2]
	if second and first and second.block == first.block then
		second = nil
	end
	renderPlate(plateCards[1], if info.complete then nil else first, cents)
	renderPlate(plateCards[2], if info.complete then nil else second, cents)
	doneText.Visible = info.complete == true

	-- Avantages obtenus, dans l'ordre des blocs.
	local names: { string } = {}
	for index = 1, SummitRules.BlockCount do
		local spec = SummitRules.Block(index)
		local perk = if spec then (T.BlockPerks :: any)[spec.id] else nil
		local text = if typeof(perk) == "string" then (T.Perks :: any)[perk] else nil
		if typeof(text) == "string" and SummitRules.Has(gc, index) then
			table.insert(names, text)
		end
	end
	perksText.Text = if #names > 0 then `{T.Perked} : {table.concat(names, " · ")}` else T.NoPerk
	perksText.TextColor3 = if #names > 0 then C.Pine else C.Frost

	vipText.Visible = info.hasVip == true
	if info.hasVip == true then
		local since = if info.vipAt > 0 then RefonteView.ServerNow() - info.vipAt else nil
		vipText.Text = if since and since >= 0
			then Strings.Fill(T.VipLast, {
				time = Strings.Fill(Strings.Refonte.Hud.Minutes, { n = math.max(1, math.floor(since / 60)) }),
			})
			else T.VipSoon
	end
	helpText.Visible = not info.complete

	travelButton.Text = if onSummit then T.Travel.Down else T.Travel.Up
	moveButton.Visible = info.count > 0
end

-- Élément choisi d'office à la manette.
function SummitView.FirstSelectable(): GuiObject?
	if page and travelButton and travelButton.Visible then
		return travelButton
	end
	return nil
end

-- Onglet visible seulement après la découverte (secret, D9).
function SummitView.IsAvailable(): boolean
	if page == nil then
		return false
	end
	local info = deps.summitUi.GetInfo()
	return info ~= nil and info.discovered == true
end

return SummitView
