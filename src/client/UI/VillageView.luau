--!strict
-- VillageView : onglet « Village » de la fenêtre Ma station : progression n / 25 (25 marches), les 3 achats ouverts avec leur prix et leur effet en clair, « Montrer » (guidage vers la plaque la moins chère) et « Déplacer » pour les 5 grands bâtiments. Propriétaire : ui-ux.
-- Spécification : docs/ui/VILLAGE_UI.md §3 ; docs/design/VILLAGE.md v1.1 §3.2 (règles 7 et 9 : « le menu ne vend
-- rien », on achète sur place), §3.3.
-- Règles :
-- - Affichage et intentions seulement (UI/VillageUi : Show, Move ; lecture de l'attribut VillageState). Onglet absent
--   avant l'ouverture du village (UI/StationMenu).
-- - Manette : « Montrer » choisi d'office (Croix) ; croix bas vers les boutons « Déplacer », croix haut vers la barre
--   des cases ; Rond ferme (fenêtre).
-- - Jamais la couleur seule : chaque état a son mot (« Prête : va sur la plaque ! », « encore 400 € »).
-- - Mise en page fixe en pixels de référence (page 1080 × 484 de StationMenu), texte ≥ 18 px.
-- - Barre parcourable (2026-12-08, test PS5) : les 25 cases (puis les 6 lotissements quand le village est complet)
--   sont sélectionnables. Manette : croix directionnelle gauche / droite de case en case, Croix sur une case ouverte =
--   « Montrer » cette plaque ; souris / tactile : un clic (une touche) sur une case l'affiche, un 2e revient aux
--   3 cartes ; clavier : flèches gauche / droite. La case choisie remplace les 3 cartes par une carte de détail (nom,
--   icône, prix, effet ; achetée = coche, ouverte = prête ou « encore … », fermée = ce qui l'ouvre). Vue par défaut :
--   les 3 cartes des prochains achats. Lecture seule (Config/EconomyVillage, VillageRules, attributs).
-- - DEC-087 (2026-12-09) : 2e ligne du résumé = niveaux des commerces (UI/VillageLevelText.Summary : « Commerces :
--   niveaux 3 / 12 · prochain niveau : 45 000 clients » ou la plaque prête), lue dans l'attribut VillageLevels et les
--   plaques Station/Pad_Village_N<n> répliquées. On achète toujours sur place (plaque devant le commerce).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyVillage = require(Shared:WaitForChild("Config"):WaitForChild("EconomyVillage"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local VillageLevelText = require(script.Parent:WaitForChild("VillageLevelText"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local C = Theme.Colors
local V = Strings.Village
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local PAGE_W = 1080
local STEP_GAP = 4
local STEP_Y, STEP_H = 50, 26 -- cases de la barre (un peu plus hautes : cibles tactiles)
local PLATE_COUNT = #EconomyVillage.Plates
local LOT_COUNT = #EconomyVillage.Lots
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
local steps: { TextButton } = {} -- 1..25 : plaques ; 26..31 : lotissements (visibles quand le village est complet)
local cards: { OfferCard } = {}
local detail: OfferCard -- carte de détail de la case choisie (même forme qu'une carte, sur toute la largeur)
local detailPlace: TextLabel -- « Plaque 7 / 25 · Étape 2 / 3 »
local detailReason: TextLabel -- ce qui ouvre une case fermée
local focus: number? = nil -- case affichée en détail (nil : les 3 cartes, vue par défaut)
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

-- ===== Barre parcourable (25 plaques puis 6 lotissements) =====

type CellState = "Owned" | "Open" | "Locked"

-- Cases affichées : les 25 plaques, puis les 6 lotissements quand le village est complet.
local function cellsShown(vg: number): number
	return if VillageRules.VillageComplete(vg) then PLATE_COUNT + LOT_COUNT else PLATE_COUNT
end

local function layoutCells(shown: number)
	local width = (PAGE_W - (shown - 1) * STEP_GAP) / shown
	for index, step in steps do
		step.Visible = index <= shown
		step.Position = UDim2.fromOffset((index - 1) * (width + STEP_GAP), STEP_Y)
		step.Size = UDim2.fromOffset(width, STEP_H)
	end
end

-- Plaques ouvertes à l'achat : index -> nombre d'emplacements montrés (2 pour une 1re étape à 2 emplacements).
local function openSites(vg: number): { [number]: number }
	local sites: { [number]: number } = {}
	for _, plate in VillageRules.Visible(vg, MultPrices.ClientOpenTier(Players.LocalPlayer)) do
		sites[plate.index] = (sites[plate.index] or 0) + 1
	end
	return sites
end

local function cellState(index: number, vg: number, vl: number, sites: { [number]: number }): CellState
	if index <= PLATE_COUNT then
		if VillageRules.Has(vg, index) then
			return "Owned"
		end
		return if sites[index] then "Open" else "Locked"
	end
	local n = index - PLATE_COUNT
	if VillageRules.HasLot(vl, n) then
		return "Owned"
	end
	return if VillageRules.NextLot(vg, vl, MultPrices.ClientOpenTier(Players.LocalPlayer)) == n
		then "Open"
		else "Locked"
end

local function setFocus(index: number?)
	if focus == index then
		return
	end
	focus = index
	VillageView.Refresh()
end

-- La sélection manette quitte une case : le détail reste si elle va sur une autre case ou sur « Montrer », sinon les
-- 3 cartes reviennent (fenêtre fermée par Rond comprise).
local function dropFocusLater()
	task.defer(function()
		local selected = GuiService.SelectedObject
		if selected ~= nil and (selected == showButton or table.find(steps, selected :: any) ~= nil) then
			return
		end
		setFocus(nil)
	end)
end

-- Croix (manette) sur une case : « Montrer » si elle est ouverte. Clic ou touche : affiche la case, un 2e clic revient.
local function onCell(index: number)
	if RefonteKit.Device() == "Gamepad" then
		local vg = VillageText.Vg()
		if cellState(index, vg, VillageText.Vl(), openSites(vg)) == "Open" then
			deps.villageUi.Show(if index <= PLATE_COUNT then index else nil)
		else
			Feedback.Play("Refuse")
		end
		return
	end
	Feedback.Play("UiMove")
	setFocus(if focus == index then nil else index)
end

-- Page réellement à l'écran (onglet Village affiché, fenêtre ouverte).
local function pageShown(): boolean
	local object: Instance? = page
	while object ~= nil do
		if object:IsA("LayerCollector") then
			return (object :: LayerCollector).Enabled
		end
		if object:IsA("GuiObject") and not (object :: GuiObject).Visible then
			return false
		end
		object = object.Parent
	end
	return false
end

-- Clavier : flèches gauche / droite parcourent les cases (1re pression : la 1re case pas encore achetée).
local function onKey(input: InputObject, processed: boolean)
	local key = input.KeyCode
	local direction = if key == Enum.KeyCode.Right then 1 elseif key == Enum.KeyCode.Left then -1 else 0
	if processed or direction == 0 or page == nil or not pageShown() then
		return
	end
	local vg = VillageText.Vg()
	local vl = VillageText.Vl()
	local shown = cellsShown(vg)
	local current = focus
	local target = shown
	if current ~= nil then
		target = math.clamp(current + direction, 1, shown)
	else
		local sites = openSites(vg)
		for index = 1, shown do
			if cellState(index, vg, vl, sites) ~= "Owned" then
				target = index
				break
			end
		end
	end
	Feedback.Play("UiMove")
	setFocus(target)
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
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(640, 46), -- 2 lignes : village (ou lotissements), puis niveaux des commerces (DEC-087)
		TextColor3 = C.Glacier,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 22,
	}, 22)

	-- 25 marches : une par plaque, pleine (Or + coche) quand la plaque est achetée ; puis 6 lotissements (fond bois).
	-- Chaque case se choisit (contour Lanterne de la manette ; contour « Pin » pour la souris et le tactile).
	for index = 1, PLATE_COUNT + LOT_COUNT do
		local step = make("TextButton", {
			Name = `Step{index}`,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = C.NightDeep,
			BorderSizePixel = 0,
			Visible = index <= PLATE_COUNT,
			ZIndex = 22,
		}, parent) :: TextButton
		Components.corner(step, 0.3)
		local pin = Components.stroke(step, C.Lantern, 2, "Pin")
		pin.Enabled = false
		RefonteKit.MakeSelectable(step)
		step:SetAttribute(Components.BlocksPointer, true)
		Components.label(step, {
			Name = "Mark",
			Size = UDim2.fromScale(1, 1),
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.NightDeep,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 23,
		}, 18)
		step.SelectionGained:Connect(function()
			setFocus(index)
		end)
		step.SelectionLost:Connect(dropFocusLater)
		step.Activated:Connect(function()
			onCell(index)
		end)
		steps[index] = step
	end
	layoutCells(PLATE_COUNT)

	for index = 1, CARD_COUNT do
		cards[index] = offerCard(parent, index)
	end
	detail = offerCard(parent, 1)
	detail.frame.Name = "Detail"
	detail.frame.Size = UDim2.fromOffset(PAGE_W, CARD_H)
	detail.frame.Visible = false
	detail.name.Size = UDim2.fromOffset(PAGE_W - 82 - 320, 40)
	detail.step.Position = UDim2.new(1, -12, 0, 10) -- état (« ✔ Achetée », « Prête… », « Pas encore ouverte »)
	detail.step.Size = UDim2.fromOffset(300, 30)
	detail.step.FontFace = Theme.Fonts.Bold
	detail.price.AnchorPoint = Vector2.new(1, 0)
	detail.price.Position = UDim2.new(1, -12, 0, 44)
	detail.price.Size = UDim2.fromOffset(300, 32)
	detail.price.TextXAlignment = Enum.TextXAlignment.Right
	detailPlace = Components.label(detail.frame, {
		Name = "Place",
		Position = UDim2.fromOffset(70, 50),
		Size = UDim2.fromOffset(PAGE_W - 82 - 320, 28),
		TextColor3 = C.Frost,
		ZIndex = 23,
	}, 20)
	detail.effect.Position = UDim2.fromOffset(12, 84)
	detail.effect.Size = UDim2.fromOffset(PAGE_W - 24, 28)
	detail.status.Visible = false -- l'état est en haut à droite (detail.step)
	detailReason = Components.label(detail.frame, {
		Name = "Reason",
		Position = UDim2.fromOffset(12, 118),
		Size = UDim2.fromOffset(PAGE_W - 24, 30),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 23,
	}, 22)
	parent:GetPropertyChangedSignal("Visible"):Connect(function()
		if not parent.Visible then
			VillageView.ClearFocus()
		end
	end)
	UserInputService.InputBegan:Connect(onKey)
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
		-- Case ouverte choisie dans la barre : on montre CETTE plaque ; sinon la moins chère (ou le lotissement ouvert).
		local index = focus
		deps.villageUi.Show(if index and index <= PLATE_COUNT then index else nil)
	end)
	showButton.SelectionLost:Connect(dropFocusLater)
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

-- 15/12 (Play du créateur) : le gain en €/s de la plaque passe devant son effet (« +2,1 M €/s · +7,4 % · +5 beauté… »).
local function withGain(effect: string, spec: any): string
	local id = if spec and typeof(spec.id) == "string" then spec.id else nil
	local gain = RefonteView.MultGainLine(if id then `VIL:{id}` else nil)
	if gain == "" then
		return effect
	end
	return if effect ~= "" then `{gain} · {effect}` else gain
end

local function renderCard(card: OfferCard, plate: VillageRules.Plate?, twoSites: boolean, cents: number)
	if plate == nil then
		card.frame.Visible = false
		return
	end
	local spec = plate.spec
	local price = VillageRules.PlatePrice(spec) -- DEC-172 / DEC-173 (lot 5) : prix du serveur (éteint : spec.price)
	card.frame.Visible = true
	Icons.Set(card.icon, VillageText.IconFor(spec))
	card.name.Text = VillageText.Name(spec, true)
	card.price.Text = RefonteView.MoneyShort(price)
	card.step.Text = if twoSites
		then V.TwoSites
		elseif spec.steps > 1 then Strings.Fill(V.Step, { step = spec.step, steps = spec.steps })
		else ""
	local effect = withGain(VillageText.Effect(spec, true), spec)
	card.effect.Visible = effect ~= ""
	card.effect.Text = if effect ~= "" then `★ {effect}` else ""
	local ready = cents >= price
	card.status.Text = if ready
		then V.Ready
		else Strings.Fill(V.Missing, { amount = RefonteView.MoneyShort(price - cents) })
	card.status.TextColor3 = if ready then C.Pine else C.Snow
	card.stroke.Color = if ready then C.Pine else C.Wood
	card.fill.BackgroundColor3 = if ready then C.Pine else C.Gold
	card.fill.Size = UDim2.fromScale(if price > 0 then math.clamp(cents / price, 0, 1) else 1, 1)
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
	local price = VillageRules.LotPrice(n) or spec.price -- DEC-172 / DEC-173 (lot 5) : prix du serveur
	card.price.Text = RefonteView.MoneyShort(price)
	card.step.Text = Strings.Fill(V.LotStep, { n = n, total = VillageText.LotsTotal() })
	card.effect.Visible = true
	card.effect.Text = `★ {VillageText.LotEffect(spec)}`
	local ready = cents >= price
	card.status.Text = if ready
		then V.Ready
		else Strings.Fill(V.Missing, { amount = RefonteView.MoneyShort(price - cents) })
	card.status.TextColor3 = if ready then C.Pine else C.Snow
	card.stroke.Color = if ready then C.Pine else C.Wood
	card.fill.BackgroundColor3 = if ready then C.Pine else C.Gold
	card.fill.Size = UDim2.fromScale(if price > 0 then math.clamp(cents / price, 0, 1) else 1, 1)
end

-- Carte de détail de la case `index` : nom, icône, prix, effet ; état (achetée, ouverte, fermée et ce qui l'ouvre).
local function renderDetail(
	index: number,
	vg: number,
	vl: number,
	sites: { [number]: number },
	cents: number
): CellState
	local D = V.Detail
	local state = cellState(index, vg, vl, sites)
	local price, reason = 0, ""
	local key = "" -- clé de l'échelle (test PS5 du 14/12 : palier fermé, aucun prix montré)
	if index <= PLATE_COUNT then
		local spec = VillageRules.Plate(index)
		if spec == nil then
			return state
		end
		price = VillageRules.PlatePrice(spec) -- DEC-172 / DEC-173 (lot 5)
		key = `VIL:{spec.id}`
		Icons.Set(detail.icon, VillageText.IconFor(spec))
		detail.name.Text = VillageText.Name(spec, true)
		local place = Strings.Fill(D.Plate, { n = index, total = PLATE_COUNT })
		if spec.steps > 1 then
			place ..= ` · {Strings.Fill(V.Step, { step = spec.step, steps = spec.steps })}`
		end
		if (sites[index] or 0) > 1 then
			place ..= ` · {V.TwoSites}`
		end
		detailPlace.Text = place
		local effect = withGain(VillageText.Effect(spec, true), spec)
		detail.effect.Text = if effect ~= "" then `★ {effect}` else ""
		if state == "Locked" then
			if VillageRules.PreviousOwned(vg, index) then
				reason = D.Queue
			else
				local previous = VillageRules.Plate(VillageRules.StepsOf(spec.building)[spec.step - 1])
				reason = Strings.Fill(D.AfterStep, { name = if previous then VillageText.Name(previous, true) else "" })
			end
		end
	else
		local n = index - PLATE_COUNT
		local spec = VillageRules.Lot(n)
		if spec == nil then
			return state
		end
		price = VillageRules.LotPrice(n) or spec.price -- DEC-172 / DEC-173 (lot 5)
		key = `LOT:{n}`
		Icons.Set(detail.icon, VillageText.LotIcon())
		detail.name.Text = VillageText.LotName(n, true)
		detailPlace.Text = Strings.Fill(V.LotStep, { n = n, total = VillageText.LotsTotal() })
		detail.effect.Text = `★ {VillageText.LotEffect(spec)}`
		if state == "Locked" then
			reason = if VillageRules.VillageComplete(vg)
				then Strings.Fill(D.LotAfterLot, { name = VillageText.LotName(n - 1, true) })
				else Strings.Fill(D.LotAfterVillage, { total = PLATE_COUNT })
		end
	end
	local tierClosed = state ~= "Owned" and not MultPrices.Sellable(key, MultPrices.ClientOpenTier(Players.LocalPlayer))
	detail.price.Text = if tierClosed then "" else RefonteView.MoneyShort(price)
	local ready = state == "Open" and cents >= price
	if state == "Owned" then
		detail.step.Text = D.Owned
		detail.step.TextColor3 = C.Pine
		detail.stroke.Color = C.Pine
	elseif state == "Open" then
		detail.step.Text = if ready
			then V.Ready
			else Strings.Fill(V.Missing, { amount = RefonteView.MoneyShort(price - cents) })
		detail.step.TextColor3 = if ready then C.Pine else C.Snow
		detail.stroke.Color = if ready then C.Pine else C.Wood
	else
		detail.step.Text = D.Locked
		detail.step.TextColor3 = C.Frost
		detail.stroke.Color = C.Night
	end
	detailReason.Text = reason
	detailReason.TextColor3 = C.Snow
	detail.fill.BackgroundColor3 = if state == "Owned" or ready then C.Pine else C.Gold
	local saved = if state == "Owned"
		then 1
		elseif state == "Open" and price > 0 then math.clamp(cents / price, 0, 1)
		else 0
	detail.fill.Size = UDim2.fromScale(saved, 1)
	return state
end

-- Aide de la barre selon l'appareil.
local function browseHint(): string
	local device = RefonteKit.Device()
	return if device == "Gamepad"
		then V.Detail.BrowseGamepad
		elseif device == "Touch" then V.Detail.BrowseTouch
		else V.Detail.BrowseKeyboard
end

-- Plaques de niveau répliquées (Station/Pad_Village_N<n>) : état et condition posés par le serveur.
local function levelPads(): { VillageLevelText.PadView }
	local list: { VillageLevelText.PadView } = {}
	for _, info in RefonteView.Pads() do
		local index = VillageLevelText.IndexOf(info.id)
		if index then
			table.insert(
				list,
				{ index = index, state = info.serverState, condition = info.condition, price = info.price }
			)
		end
	end
	return list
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
	local nextLot = VillageRules.NextLot(vg, vl, MultPrices.ClientOpenTier(Players.LocalPlayer))
	if complete then
		summary.Text = Strings.Fill(
			V.LotsSummary,
			{ n = VillageRules.LotsOwned(vl), total = lotsTotal, pct = VillageText.LotsPercent(vl) }
		)
	end

	-- DEC-087 : 2e ligne « Commerces : niveaux 3 / 12 · prochain niveau : 45 000 clients » (plaques Village_N<n>).
	local levelLine = VillageLevelText.Summary(RefonteView.Number(ATTR.VillageLevels), levelPads())
	if levelLine ~= "" then
		summary.Text ..= "\n" .. levelLine
	end

	local shown = cellsShown(vg)
	layoutCells(shown)
	if focus and (focus :: number) > shown then
		focus = nil
	end
	for index, step in steps do
		local owned = if index <= PLATE_COUNT
			then VillageRules.Has(vg, index)
			else VillageRules.HasLot(vl, index - PLATE_COUNT)
		step.BackgroundColor3 = if owned then C.Gold elseif index > PLATE_COUNT then C.Wood else C.NightDeep
		local mark = step:FindFirstChild("Mark")
		if mark and mark:IsA("TextLabel") then
			mark.Text = if owned then "✔" else ""
		end
		local pin = step:FindFirstChild("Pin")
		if pin and pin:IsA("UIStroke") then
			pin.Enabled = index == focus
		end
	end

	-- Achats ouverts : une carte par plaque (une 1re étape à 2 emplacements montre 2 plaques, 1 seule carte).
	local offers: { VillageRules.Plate } = {}
	local sites: { [number]: number } = {}
	for _, plate in VillageRules.Visible(vg, MultPrices.ClientOpenTier(Players.LocalPlayer)) do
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

	-- Case choisie dans la barre : la carte de détail remplace les 3 cartes (et « C'est complet »).
	local chosen = focus
	detail.frame.Visible = chosen ~= nil
	if chosen then
		for _, card in cards do
			card.frame.Visible = false
		end
		doneText.Visible = false
		local state = renderDetail(chosen, vg, vl, sites, cents)
		helpText.Text = browseHint()
		helpText.Visible = true
		showButton.Visible = state == "Open"
	end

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

-- Retour à la vue par défaut (les 3 cartes) : à l'ouverture de Ma station (UI/StationMenu) et quand l'onglet est quitté.
function VillageView.ClearFocus()
	if focus == nil then
		return
	end
	focus = nil
	if page then
		VillageView.Refresh()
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
