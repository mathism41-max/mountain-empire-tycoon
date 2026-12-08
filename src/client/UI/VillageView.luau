--!strict
-- VillageView : onglet « Village » de la fenêtre Ma station : progression n / 25 (25 marches), les 3 achats ouverts avec leur prix et leur effet en clair, « Montrer » (guidage vers la plaque la moins chère) et « Déplacer » pour les 5 grands bâtiments. Propriétaire : ui-ux.
-- Spécification : docs/ui/VILLAGE_UI.md §3 ; docs/design/VILLAGE.md v1.1 §3.2 (règles 7 et 9 : « le menu ne vend
-- rien », on achète sur place), §3.3.
-- Règles :
-- - Affichage et intentions seulement (UI/VillageUi : Show, Move ; lecture de l'attribut VillageState). Onglet absent
--   avant l'ouverture du village (UI/StationMenu).
-- - Manette : « Montrer » choisi d'office (Croix) ; croix bas vers les boutons « Déplacer » ; Rond ferme (fenêtre).
-- - Jamais la couleur seule : chaque état a son mot (« Prête : va sur la plaque ! », « encore 400 € »).
-- - Mise en page fixe en pixels de référence (page 1080 × 484 de StationMenu), texte ≥ 18 px.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyVillage = require(Shared:WaitForChild("Config"):WaitForChild("EconomyVillage"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local C = Theme.Colors
local V = Strings.Village
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local PAGE_W = 1080
local STEP_GAP = 4
local CARD_GAP = 18
local CARD_W = (PAGE_W - 2 * CARD_GAP) / 3
local CARD_H = 176
local CARD_Y = 84
local CARD_COUNT = 3
local ROW_Y = 304 -- « Montrer » et titre de « Déplacer »
local MOVE_Y = 378
local CHEST_Y = 450 -- coffre de la cabane (lot V1-3 bis) : titre, contenu et bouton « Reposer »
local MOVE_GAP = 15
local MOVE_W = (PAGE_W - 4 * MOVE_GAP) / 5

export type Deps = {
	villageUi: any, -- UI/VillageUi : IsAvailable, Show, Move, IsMoving
	v1Ui: any?, -- UI/V1Ui : CanChooseSpawn, SpawnLabel, ToggleSpawn (apparition à la cabane, lot V1-3)
}

type OfferCard = {
	frame: Frame,
	icon: Frame,
	name: TextLabel,
	price: TextLabel,
	step: TextLabel,
	effect: TextLabel,
	status: TextLabel,
	fill: Frame,
	stroke: UIStroke,
}

local VillageView = {}

local deps: Deps
local page: Frame? = nil
local title: TextLabel
local summary: TextLabel
local steps: { Frame } = {}
local cards: { OfferCard } = {}
local doneText: TextLabel
local helpText: TextLabel
local showButton: TextButton
local moveTitle: TextLabel
local moveButtons: { TextButton } = {}
local spawnButton: TextButton? = nil -- « Apparition : station / cabane » (visible quand la cabane est finie)
local chestTitle: TextLabel? = nil -- « Coffre de la cabane : 3 / 20 »
local chestText: TextLabel? = nil -- contenu en clair ou aide
local restoreButton: TextButton? = nil -- « Reposer » (visible si le mode construction a branché la repose)

local function offerCard(parent: Frame, index: number): OfferCard
	local frame = make("Frame", {
		Name = `Offer{index}`,
		Position = UDim2.fromOffset((index - 1) * (CARD_W + CARD_GAP), CARD_Y),
		Size = UDim2.fromOffset(CARD_W, CARD_H),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, parent) :: Frame
	Components.corner(frame, 0.08)
	local stroke = Components.stroke(frame, C.Wood, 2, "State")
	local icon = Icons.Make(
		frame,
		"Village",
		{ Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(48, 48), ZIndex = 23 }
	)
	local name = Components.label(frame, {
		Name = "Name",
		Position = UDim2.fromOffset(70, 8),
		Size = UDim2.fromOffset(CARD_W - 82, 58),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 26)
	local price = Components.label(frame, {
		Name = "Price",
		Position = UDim2.fromOffset(12, 68),
		Size = UDim2.fromOffset(110, 32),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		ZIndex = 23,
	}, 28)
	local step = Components.label(frame, {
		Name = "Step",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 72),
		Size = UDim2.fromOffset(CARD_W - 140, 26),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	}, 20)
	local effect = Components.label(frame, {
		Name = "Effect",
		Position = UDim2.fromOffset(12, 102),
		Size = UDim2.fromOffset(CARD_W - 24, 26),
		TextColor3 = C.Glacier,
		ZIndex = 23,
	}, 20)
	local status = Components.label(frame, {
		Name = "Status",
		Position = UDim2.fromOffset(12, 130),
		Size = UDim2.fromOffset(CARD_W - 24, 28),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 22)
	local track = make("Frame", {
		Name = "Track",
		Position = UDim2.new(0, 12, 1, -14),
		Size = UDim2.new(1, -24, 0, 8),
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
		icon = icon,
		name = name,
		price = price,
		step = step,
		effect = effect,
		status = status,
		fill = fill,
		stroke = stroke,
	}
end

function VillageView.Build(parent: Frame, dependencies: Deps)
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
		ZIndex = 22,
	}, 32)
	summary = Components.label(parent, {
		Name = "Summary",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 8),
		Size = UDim2.fromOffset(640, 30),
		TextColor3 = C.Glacier,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 22,
	}, 22)

	-- 25 marches : une par plaque, pleine (Or + coche) quand la plaque est achetée.
	local count = #EconomyVillage.Plates
	local stepW = (PAGE_W - (count - 1) * STEP_GAP) / count
	for index = 1, count do
		local step = make("Frame", {
			Name = `Step{index}`,
			Position = UDim2.fromOffset((index - 1) * (stepW + STEP_GAP), 52),
			Size = UDim2.fromOffset(stepW, 22),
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
			ZIndex = 23,
		}, 18)
		steps[index] = step
	end

	for index = 1, CARD_COUNT do
		cards[index] = offerCard(parent, index)
	end
	doneText = Components.label(parent, {
		Name = "Done",
		Position = UDim2.fromOffset(0, CARD_Y + 50),
		Size = UDim2.fromOffset(PAGE_W, 60),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Pine,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = V.Done,
		Visible = false,
		ZIndex = 22,
	}, 36)
	helpText = Components.label(parent, {
		Name = "Help",
		Position = UDim2.fromOffset(0, CARD_Y + CARD_H + 10),
		Size = UDim2.fromOffset(PAGE_W, 28),
		TextColor3 = C.Frost,
		Text = V.BuyOnSite,
		ZIndex = 22,
	}, 22)

	showButton = RefonteKit.Button(parent, V.Show, C.Pine, {
		Name = "Show",
		Position = UDim2.fromOffset(0, ROW_Y),
		Size = UDim2.fromOffset(300, 60),
		TextColor3 = C.NightDeep,
		ZIndex = 23,
	})
	showButton.Activated:Connect(function()
		deps.villageUi.Show()
	end)
	moveTitle = Components.label(parent, {
		Name = "MoveTitle",
		Position = UDim2.fromOffset(330, ROW_Y + 26),
		Size = UDim2.fromOffset(PAGE_W - 330, 34),
		TextColor3 = C.Frost,
		Text = V.MoveTitle,
		ZIndex = 22,
	}, 22)
	for rank = 1, #EconomyVillage.TwoSiteBuildings do
		local button = RefonteKit.Button(parent, "", C.Night, {
			Name = `Move{rank}`,
			Position = UDim2.fromOffset((rank - 1) * (MOVE_W + MOVE_GAP), MOVE_Y),
			Size = UDim2.fromOffset(MOVE_W, 60),
			Visible = false,
			ZIndex = 23,
		})
		Components.stroke(button, C.WoodLight, 2, "Wood")
		button.Activated:Connect(function()
			deps.villageUi.Move(rank)
		end)
		moveButtons[rank] = button
	end
	-- Cabane dans les arbres finie : le joueur choisit d'y apparaître (une pression, dit où il apparaîtra).
	local v1Ui = deps.v1Ui
	if v1Ui then
		local button = RefonteKit.Button(parent, v1Ui.SpawnLabel(), C.Night, {
			Name = "Spawn",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(PAGE_W, ROW_Y),
			Size = UDim2.fromOffset(340, 60),
			Visible = false,
			ZIndex = 23,
		})
		Components.stroke(button, C.WoodLight, 2, "Wood")
		button.Activated:Connect(function()
			v1Ui.ToggleSpawn()
		end)
		spawnButton = button
		-- Coffre de la cabane : contenu en clair ; « Reposer » ouvre la pose de décor limitée au contenu du coffre.
		chestTitle = Components.label(parent, {
			Name = "ChestTitle",
			Position = UDim2.fromOffset(0, CHEST_Y),
			Size = UDim2.fromOffset(PAGE_W - 300, 30),
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.Gold,
			Visible = false,
			ZIndex = 22,
		}, 24)
		chestText = Components.label(parent, {
			Name = "ChestText",
			Position = UDim2.fromOffset(0, CHEST_Y + 32),
			Size = UDim2.fromOffset(PAGE_W - 300, 26),
			TextColor3 = C.Frost,
			Visible = false,
			ZIndex = 22,
		}, 20)
		local restore = RefonteKit.Button(parent, Strings.V1.Chest.Restore, C.Night, {
			Name = "Restore",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromOffset(PAGE_W, CHEST_Y),
			Size = UDim2.fromOffset(280, 56),
			Visible = false,
			ZIndex = 23,
		})
		Components.stroke(restore, C.WoodLight, 2, "Wood")
		restore.Activated:Connect(function()
			v1Ui.BeginRestore()
		end)
		restoreButton = restore
	end
end

local function renderCard(card: OfferCard, plate: VillageRules.Plate?, twoSites: boolean, cents: number)
	if plate == nil then
		card.frame.Visible = false
		return
	end
	local spec = plate.spec
	card.frame.Visible = true
	Icons.Set(card.icon, VillageText.IconFor(spec))
	card.name.Text = VillageText.Name(spec, true)
	card.price.Text = RefonteView.MoneyShort(spec.price)
	card.step.Text = if twoSites
		then V.TwoSites
		elseif spec.steps > 1 then Strings.Fill(V.Step, { step = spec.step, steps = spec.steps })
		else ""
	local effect = VillageText.Effect(spec, true)
	card.effect.Visible = effect ~= ""
	card.effect.Text = if effect ~= "" then `★ {effect}` else ""
	local ready = cents >= spec.price
	card.status.Text = if ready
		then V.Ready
		else Strings.Fill(V.Missing, { amount = RefonteView.MoneyShort(spec.price - cents) })
	card.status.TextColor3 = if ready then C.Pine else C.Snow
	card.stroke.Color = if ready then C.Pine else C.Wood
	card.fill.BackgroundColor3 = if ready then C.Pine else C.Gold
	card.fill.Size = UDim2.fromScale(if spec.price > 0 then math.clamp(cents / spec.price, 0, 1) else 1, 1)
end

-- Lotissement ouvert à l'achat (DEC-068) : même carte que les plaques (nom, prix, étape, effet, état, épargne).
local function renderLotCard(card: OfferCard, n: number, cents: number)
	local spec = VillageRules.Lot(n)
	if spec == nil then
		card.frame.Visible = false
		return
	end
	card.frame.Visible = true
	Icons.Set(card.icon, VillageText.LotIcon())
	card.name.Text = VillageText.LotName(n, true)
	card.price.Text = RefonteView.MoneyShort(spec.price)
	card.step.Text = Strings.Fill(V.LotStep, { n = n, total = VillageText.LotsTotal() })
	card.effect.Visible = true
	card.effect.Text = `★ {VillageText.LotEffect(spec)}`
	local ready = cents >= spec.price
	card.status.Text = if ready
		then V.Ready
		else Strings.Fill(V.Missing, { amount = RefonteView.MoneyShort(spec.price - cents) })
	card.status.TextColor3 = if ready then C.Pine else C.Snow
	card.stroke.Color = if ready then C.Pine else C.Wood
	card.fill.BackgroundColor3 = if ready then C.Pine else C.Gold
	card.fill.Size = UDim2.fromScale(if spec.price > 0 then math.clamp(cents / spec.price, 0, 1) else 1, 1)
end

function VillageView.Refresh()
	if page == nil then
		return
	end
	local vg = VillageText.Vg()
	local vl = VillageText.Vl()
	local total = VillageText.Total()
	local count = VillageRules.Count(vg)
	local complete = count >= total
	title.Text = Strings.Fill(V.Title, { count = count, total = total })
	local pct, shops = VillageText.Totals(vg)
	summary.Text = if count > 0 then Strings.Fill(V.Summary, { pct = pct, shops = shops }) else V.SummaryNone
	-- Village complet : « Lotissements : 2 / 6 · +1 % de clients » prend la place du résumé (DEC-068).
	local lotsTotal = VillageText.LotsTotal()
	local nextLot = VillageRules.NextLot(vg, vl)
	if complete then
		summary.Text = Strings.Fill(
			V.LotsSummary,
			{ n = VillageRules.LotsOwned(vl), total = lotsTotal, pct = VillageText.LotsPercent(vl) }
		)
	end

	for index, step in steps do
		local owned = VillageRules.Has(vg, index)
		step.BackgroundColor3 = if owned then C.Gold else C.NightDeep
		local mark = step:FindFirstChild("Mark")
		if mark and mark:IsA("TextLabel") then
			mark.Text = if owned then "✔" else ""
		end
	end

	-- Achats ouverts : une carte par plaque (une 1re étape à 2 emplacements montre 2 plaques, 1 seule carte).
	local offers: { VillageRules.Plate } = {}
	local sites: { [number]: number } = {}
	for _, plate in VillageRules.Visible(vg) do
		sites[plate.index] = (sites[plate.index] or 0) + 1
		if sites[plate.index] == 1 then
			table.insert(offers, plate)
		end
	end
	local cents = RefonteView.Number(ATTR.Cents)
	for index, card in cards do
		local plate = if complete then nil else offers[index]
		if complete and index == 1 and nextLot then
			renderLotCard(card, nextLot, cents) -- un seul lotissement ouvert à la fois
		else
			renderCard(card, plate, plate ~= nil and (sites[plate.index] or 0) > 1, cents)
		end
	end
	local lotOpen = complete and nextLot ~= nil
	doneText.Text = if complete and nextLot == nil then V.LotsAllDone else V.Done -- plus de lotissement à acheter
	doneText.Visible = complete and not lotOpen
	helpText.Text = if lotOpen and nextLot then `{VillageText.LotBlurb(nextLot)} {V.BuyOnSite}` else V.BuyOnSite
	helpText.Visible = not complete or lotOpen
	showButton.Visible = (not complete and #offers > 0) or lotOpen

	-- « Déplacer » : grands bâtiments dont la 1re étape est posée, vers l'autre côté de la rue.
	local slot = 0
	for rank, button in moveButtons do
		local building = VillageRules.TwoSiteBuilding(rank)
		local shown = building ~= nil and VillageRules.StepsOwned(vg, building) > 0
		button.Visible = shown
		if shown and building then
			local target = if VillageRules.SiteOf(vg, building) == 2 then 1 else 2
			local name = (V.Buildings :: any)[building]
			button.Text = Strings.Fill(V.MoveTo[target], { name = if typeof(name) == "string" then name else building })
			button.Position = UDim2.fromOffset(slot * (MOVE_W + MOVE_GAP), MOVE_Y)
			slot += 1
		end
	end
	moveTitle.Visible = slot > 0

	local v1Ui = deps.v1Ui
	if spawnButton and v1Ui then
		spawnButton.Visible = v1Ui.CanChooseSpawn() == true
		spawnButton.Text = v1Ui.SpawnLabel()
	end
	local chest, chestBody, restore = chestTitle, chestText, restoreButton
	if chest and chestBody and restore and v1Ui then
		local canStore = v1Ui.CanStore() == true
		chest.Visible = canStore
		chestBody.Visible = canStore
		if canStore then
			chest.Text = v1Ui.ChestTitle()
			local summaryText = v1Ui.ChestSummary()
			chestBody.Text = if summaryText ~= "" then summaryText else Strings.V1.Chest.Empty
		end
		restore.Visible = v1Ui.CanRestore() == true
	end
end

-- Élément choisi d'office à la manette.
function VillageView.FirstSelectable(): GuiObject?
	if page == nil then
		return nil
	end
	if showButton and showButton.Visible then
		return showButton
	end
	for _, button in moveButtons do
		if button.Visible then
			return button
		end
	end
	if spawnButton and spawnButton.Visible then
		return spawnButton
	end
	if restoreButton and restoreButton.Visible then
		return restoreButton
	end
	return nil
end

-- Onglet visible seulement après l'ouverture du village (1 000e client).
function VillageView.IsAvailable(): boolean
	return page ~= nil and deps.villageUi.IsAvailable() == true
end

return VillageView
