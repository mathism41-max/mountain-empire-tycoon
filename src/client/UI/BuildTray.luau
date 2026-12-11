--!strict
-- BuildTray : vue du menu « Construire » encadré : plateau en bas de l'écran (onglets Bâtir · Pistes · Décor, 4 cartes, fiche courte, aides de touches) et bandeau d'une ligne des écrans suivants (choix de l'emplacement, tracés, mode Modifier, pose de décor). Propriétaire : lead-luau-developer (main sur src/client/UI pour B6, partie 4 ; relecture ui-ux).
-- Spécification : docs/ui/REFONTE_UI.md §9.2 à §9.6 et §9.8 (lisibilité : cartes 150 × 150, nom ≥ 20 px, prix ≥ 24 px,
-- bandeau 22 px, zone sûre 64 / 36).
-- Affichage SEULEMENT : le contrôleur (Client/Controllers/GuidedBuildController) décide de tout et donne des vues toutes
-- faites (TrayView, BannerView). Aucun réseau. Manette d'abord : rien n'est sélectionnable (GuiService), les touches sont
-- lues par le contexte d'entrée Tray ; souris et tactile : cartes, onglets et aides du bandeau sont des boutons.
-- Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 10) : plateau et bandeau en papier opaque bordé
-- de cuir (CarnetKit.DressLive), onglet actif en cuir au fil crème, prix en pastille d'encre (vert = possible, bleu =
-- construit, gris = bientôt, papier = trop cher : toujours avec le mot) ; palette CarnetTheme.FromNight.
-- DEC-098 (ui-ux, 2026-12-09, docs/ui/CONSTRUIRE_MODELES.md) : onglets Bâtir · Décor · Modèles (l'onglet Pistes
-- disparaît : les onglets viennent de la vue, BuildMenuRules.Tabs) ; carte « plan d'Émile » (CardView.plan : n° de page en
-- cartouche de cuir, papier clair, nom manuscrit) ; carte d'objet de coffre (CardView.rarity : liseré de la couleur de
-- rareté, toujours avec le mot et les losanges) ; plateau sans onglets (choix d'objet du Décor) : glyphes L1 / R1 cachés.
-- Vignettes des plans (ui-ux, 2026-12-09, CONSTRUIRE_MODELES §2.3) : la carte « plan d'Émile » montre la page du carnet
-- (UI/PlanImages, ids de UI/PlanPageRules.Images) en 4:3 sur le papier de la carte ; le texte va dans les bandes
-- laissées libres par l'Art (haut : « Mon plan », « Gratuit » ou « Plus tard » manuscrit ; bas : le nom) ; page
-- verrouillée pâlie par l'UI (PlanPageRules.LockedPale) avec cadenas et condition sur le dessin. Image absente ou en
-- échec : mise en page à icône d'avant (repli).

local Players = game:GetService("Players")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MenuBlur = require(script.Parent:WaitForChild("MenuBlur"))
local PlanImages = require(script.Parent:WaitForChild("PlanImages"))
local PlanPageRules = require(script.Parent:WaitForChild("PlanPageRules"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = CarnetTheme.FromNight -- carnet d'Émile (DEC-076) : mêmes clés que Theme.Colors, valeurs du carnet
local K = CarnetTheme.Colors
local make = Components.make

local DISPLAY_ORDER = 11 -- au-dessus du HUD de la refonte (7), sous les fenêtres modales (12)
local MARGIN_X, MARGIN_Y = 64, 36
local TRAY_W, TRAY_H = 1152, 236
local CARD = 150
local CARD_GAP = 16
local VISIBLE = 4
local SHEET_W = 350
local BANNER_H = 64
local PILL_H = 40
local RAISE = 8
-- Page du carnet sur une carte de plan : 144 × 108 (4:3), 22 px sous le haut de la carte. Bandes libres de l'image :
-- 17 px en haut (+ 22 de papier) et 20 px en bas (+ 20 de papier) : PlanPageRules.Bands(108).
local PAGE_W, PAGE_H, PAGE_Y = 144, 108, 22

export type CardState = "Available" | "TooExpensive" | "Built" | "Soon"

export type CardView = {
	icon: string,
	name: string,
	price: string, -- prix ou mot (« Construit », « Bientôt »)
	state: CardState,
	sub: string?, -- 2e ligne (« Déplacer · gratuit », condition, « encore 1 min »)
	recommended: boolean,
	isNew: boolean,
	plan: number?, -- DEC-098 : carte « plan d'Émile » (onglet Modèles) : n° de page en cartouche de cuir, papier clair
	planId: string?, -- id du plan : vignette de la page du carnet (repli sur l'icône si elle manque)
	rarity: string?, -- DEC-098 : objet de coffre (choix d'objet du Décor) : liseré de la couleur de rareté en haut
}

export type TabView = { label: string, icon: string, dot: boolean }

-- Une aide de touche : glyphe (manette) ou nom de la touche, puis un mot ; `action` = rappel au clic / toucher.
-- `pair` : 2e action sœur (← →) : une seule aide, deux capuchons fléchés DESSINÉS (glyphes de la croix à la manette)
-- puis un texte (« ‹ › Place 1 / 3 » au lieu de « Flèche gauche · Flèche droite ») ; les glyphes ← → sont absents
-- de la police du HUD.
export type Hint = { action: string?, text: string, pair: string? }

export type TrayView = {
	title: string,
	tabs: { TabView },
	activeTab: number,
	cards: { CardView },
	selected: number,
	sheetTitle: string,
	sheetLines: { string },
	hints: { Hint },
}

export type BannerView = {
	pill: string?, -- pastille au-dessus (effet de la place, refus en un mot, « Posés : 3 »)
	pillTone: ("info" | "error" | "good")?,
	hints: { Hint },
}

export type Deps = {
	input: any?, -- InputController : GetDevice, GetLabel, GetKeyImage, DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	onCard: (index: number) -> (),
	onTab: (index: number) -> (),
	onHint: (action: string) -> (),
}

type CardRefs = {
	button: TextButton,
	icon: Frame,
	name: TextLabel,
	price: TextLabel,
	sub: TextLabel,
	ribbon: TextLabel,
	newDot: TextLabel,
	planTag: TextLabel,
	page: ImageLabel,
	rarityBand: Frame,
	stroke: UIStroke,
	scale: UIScale,
	index: number,
}

type TabRefs = { button: TextButton, icon: Frame, label: TextLabel, dot: Frame }

local player = Players.LocalPlayer

local BuildTray = {}

local deps: Deps
local screen: Components.ScaledScreen? = nil
local tray: Frame
local trayTitle: TextLabel
local counter: TextLabel
local sheetTitle: TextLabel
local sheetLines: TextLabel
local trayHints: Frame
local bannerFrame: Frame
local bannerHints: Frame
local pill: TextLabel
local tabs: { TabRefs } = {}
local cards: { CardRefs } = {}
local tabBadges: { RefonteKit.KeyBadge } = {}
local windowStart = 1
local lastTray: TrayView? = nil
local lastBanner: BannerView? = nil

-- ===== Aides de touches =====

-- Texte à taille FIXE (référence 720, mis à l'échelle par l'UIScale de l'écran) qui s'élargit selon son contenu :
-- AutomaticSize ne suit pas un texte TextScaled (Components.label), d'où ce libellé propre aux aides et à la pastille.
local function fitLabel(parent: Instance, props: { [string]: any }, size: number): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Snow,
		TextScaled = false,
		TextSize = size,
		TextWrapped = false,
		AutomaticSize = Enum.AutomaticSize.X,
		Text = "",
	}, parent) :: TextLabel
	for key, value in props do
		(label :: any)[key] = value
	end
	return label
end

local function pad(parent: Instance, x: number, y: number)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	}, parent)
end

local function device(): string
	return RefonteKit.Device(deps.input)
end

local function keyImage(action: string): string?
	if device() ~= "Gamepad" then
		return nil
	end
	local ok, image = pcall(function(): any
		return Components.call(deps.input, "GetKeyImage", action)
	end)
	return if ok and typeof(image) == "string" and image ~= "" then image else nil
end

local function keyText(action: string): string
	local current = device()
	if current == "Touch" then
		return ""
	end
	local ok, label = pcall(function(): any
		return Components.call(deps.input, "GetLabel", action, current)
	end)
	return if ok and typeof(label) == "string" then label else ""
end

-- Chevron dessiné (deux barres à 45°) dans un capuchon de touche ; `dir` -1 gauche, 1 droite.
local function arrowCap(parent: Instance, dir: number, size: number, order: number, onClick: () -> ())
	local cap = make("TextButton", {
		Name = if dir < 0 then "KeyLeft" else "KeyRight",
		AutoButtonColor = true,
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(size + 6, size + 6),
		LayoutOrder = order,
		Selectable = false,
		Text = "",
	}, parent) :: TextButton
	Components.corner(cap, 0.3)
	local bar = math.floor(size * 0.5 + 0.5)
	local offset = math.floor(bar * 0.3 + 0.5)
	for _, k in { -1, 1 } do
		make("Frame", {
			Name = "Bar",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, k * offset),
			Size = UDim2.fromOffset(bar, 3),
			Rotation = k * dir * 45,
			BackgroundColor3 = C.Snow,
			BorderSizePixel = 0,
		}, cap)
	end
	cap.Activated:Connect(onClick)
end

-- Deux actions sœurs : glyphes de la croix (manette, si le moteur les fournit) ou deux capuchons fléchés dessinés.
local function arrowPair(button: Instance, first: string, second: string, size: number)
	local left, right = keyImage(first), keyImage(second)
	for k, action in { first, second } do
		local image = if k == 1 then left else right
		local function onClick()
			deps.onHint(action)
		end
		if left and right and image then
			local key = make("ImageButton", {
				Name = if k == 1 then "KeyLeft" else "KeyRight",
				BackgroundTransparency = 1,
				Image = image,
				Size = UDim2.fromOffset(size + 6, size + 6),
				ScaleType = Enum.ScaleType.Fit,
				LayoutOrder = k - 3,
				Selectable = false,
			}, button) :: ImageButton
			key.Activated:Connect(onClick)
		else
			arrowCap(button, if k == 1 then -1 else 1, size, k - 3, onClick)
		end
	end
end

-- Rangée qui tient TOUJOURS dans la largeur de son conteneur : un UIScale la réduit (jusqu'à 60 %) si les aides sont
-- trop longues (« X / Retour arrière Fermer » débordait à droite du plateau, capture b6-plateau du 2026-12-07).
local function fitRow(container: Frame): Frame
	local row = make("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromScale(0, 1),
		ZIndex = container.ZIndex,
	}, container) :: Frame
	local scale = make("UIScale", { Scale = 1 }, row) :: UIScale
	local layout = make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 14),
	}, row) :: UIListLayout
	local function fit()
		local natural = layout.AbsoluteContentSize.X / math.max(scale.Scale, 0.01)
		local room = container.AbsoluteSize.X
		if natural <= 0 or room <= 0 then
			return
		end
		local wanted = math.clamp(room / natural, 0.6, 1)
		if math.abs(wanted - scale.Scale) > 0.005 then
			scale.Scale = wanted
		end
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
	container:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return row
end

-- Rangée d'aides (frames recréées à chaque vue : 2 à 6 aides, à l'ouverture d'un écran ou à un changement d'état).
local function fillHints(container: Frame, hints: { Hint }, size: number)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	for order, hint in hints do
		local action = hint.action
		local button = make("TextButton", {
			Name = `Hint{order}`,
			AutoButtonColor = action ~= nil,
			BackgroundTransparency = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, size + 8),
			LayoutOrder = order,
			Selectable = false,
			Text = "",
		}, container) :: TextButton
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}, button)
		local second = hint.pair
		local image = if action and second == nil then keyImage(action) else nil
		local letters = if action and image == nil and second == nil then keyText(action) else ""
		if action and second then
			arrowPair(button, action, second, size)
		elseif image then
			make("ImageLabel", {
				Name = "Key",
				BackgroundTransparency = 1,
				Image = image,
				Size = UDim2.fromOffset(size + 6, size + 6),
				ScaleType = Enum.ScaleType.Fit,
				LayoutOrder = 1,
			}, button)
		elseif letters ~= "" then
			local key = fitLabel(button, {
				Name = "Key",
				Size = UDim2.fromOffset(0, size + 6),
				BackgroundColor3 = C.NightDeep,
				BackgroundTransparency = 0.05,
				LayoutOrder = 1,
				Text = letters,
			}, size)
			Components.corner(key, 0.3)
			pad(key, 6, 0)
		end
		fitLabel(button, {
			Name = "Text",
			Size = UDim2.fromOffset(0, size + 6),
			LayoutOrder = 2,
			Text = hint.text,
		}, size)
		if action and second == nil then
			button.Activated:Connect(function()
				deps.onHint(action)
			end)
		end
	end
end

-- ===== Construction de l'écran =====

local function buildCard(parent: Frame, index: number): CardRefs
	local button = make("TextButton", {
		Name = `Card{index}`,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(20 + (index - 1) * (CARD + CARD_GAP), TRAY_H - 16),
		Size = UDim2.fromOffset(CARD, CARD),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = 0.05,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Selectable = false,
		Text = "",
		ZIndex = 3,
	}, parent) :: TextButton
	RefonteKit.Wood(button, 3)
	button:SetAttribute(Components.BlocksPointer, true)
	local stroke = Components.stroke(button, C.Lantern, 4, "Selected")
	stroke.Enabled = false
	local scale = make("UIScale", { Scale = 1 }, button) :: UIScale
	local icon = Icons.Make(button, "Star", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(60, 60),
		ZIndex = 4,
	})
	local name = Components.label(button, {
		Name = "Name",
		Position = UDim2.fromOffset(6, 72),
		Size = UDim2.new(1, -12, 0, 24),
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, 20)
	local price = Components.label(button, {
		Name = "Price",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 98),
		Size = UDim2.new(1, -16, 0, 28),
		BackgroundColor3 = C.Pine,
		BackgroundTransparency = 0,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.NightDeep,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, 24)
	Components.corner(price, 0.3)
	local sub = Components.label(button, {
		Name = "Sub",
		Position = UDim2.fromOffset(4, 127),
		Size = UDim2.new(1, -8, 0, 20),
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, 18)
	local ribbon = Components.label(button, {
		Name = "Ribbon",
		Position = UDim2.fromOffset(-4, -14),
		Size = UDim2.fromOffset(104, 26),
		BackgroundColor3 = C.Glow,
		BackgroundTransparency = 0,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 6,
	}, 18)
	Components.corner(ribbon, 0.3)
	local newDot = Components.label(button, {
		Name = "New",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 6, 0, -12),
		Size = UDim2.fromOffset(82, 24),
		BackgroundColor3 = C.SignRed,
		BackgroundTransparency = 0,
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 6,
	}, 18)
	Components.corner(newDot, 0.4)
	-- DEC-098 : n° du plan d'Émile, cartouche de cuir au fil crème en écriture manuscrite (même place que « Conseillé » :
	-- une carte de plan n'est jamais conseillée).
	local planTag = Components.label(button, {
		Name = "PlanTag",
		Position = UDim2.fromOffset(-4, -14),
		Size = UDim2.fromOffset(104, 26),
		BackgroundColor3 = K.Leather,
		BackgroundTransparency = 0,
		FontFace = CarnetTheme.Fonts.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 6,
	}, 18)
	Components.corner(planTag, 0.3)
	-- Page du carnet (vignette du plan) : sous les textes de la carte (ZIndex 3 < 4), invisible hors des cartes de plan.
	local page = make("ImageLabel", {
		Name = "PlanPage",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, PAGE_Y),
		Size = UDim2.fromOffset(PAGE_W, PAGE_H),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = "",
		Visible = false,
		ZIndex = 3,
	}, button) :: ImageLabel
	local rarityBand = make("Frame", {
		Name = "RarityBand",
		Position = UDim2.fromOffset(6, 4),
		Size = UDim2.new(1, -12, 0, 6),
		BackgroundColor3 = K.Ink,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	}, button) :: Frame
	Components.corner(rarityBand, 0.5)
	local refs: CardRefs = {
		button = button,
		icon = icon,
		name = name,
		price = price,
		sub = sub,
		ribbon = ribbon,
		newDot = newDot,
		planTag = planTag,
		page = page,
		rarityBand = rarityBand,
		stroke = stroke,
		scale = scale,
		index = 0,
	}
	button.Activated:Connect(function()
		if refs.index > 0 then
			deps.onCard(refs.index)
		end
	end)
	return refs
end

local function buildTab(parent: Frame, index: number): TabRefs
	local button = make("TextButton", {
		Name = `Tab{index}`,
		Position = UDim2.fromOffset(84 + (index - 1) * 170, 10),
		Size = UDim2.fromOffset(160, 42),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Selectable = false,
		Text = "",
		ZIndex = 3,
	}, parent) :: TextButton
	RefonteKit.Wood(button, 2)
	button:SetAttribute(Components.BlocksPointer, true)
	local icon = Icons.Make(button, "Star", {
		Position = UDim2.fromOffset(8, 5),
		Size = UDim2.fromOffset(32, 32),
		ZIndex = 4,
	})
	local label = Components.label(button, {
		Name = "Label",
		Position = UDim2.fromOffset(46, 4),
		Size = UDim2.new(1, -54, 1, -8),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 4,
	}, 24)
	local dot = make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = C.Glow,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	}, button) :: Frame
	Components.corner(dot, 0.5)
	button.Activated:Connect(function()
		deps.onTab(index)
	end)
	return { button = button, icon = icon, label = label, dot = dot }
end

local function build(playerGui: Instance)
	local created = Components.scaledScreen(
		playerGui,
		"MET_BuildTray",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = created
	local root = created.root

	-- Plateau (64 -> 1216 en x, 36 du bas, 236 de haut) : la vallée reste visible au-dessus.
	tray = Components.panel(root, {
		Name = "Tray",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -MARGIN_Y),
		Size = UDim2.fromOffset(TRAY_W, TRAY_H),
		Visible = false,
		ZIndex = 2,
	})
	RefonteKit.Wood(tray, 4)
	tray:SetAttribute(Components.BlocksPointer, true)
	trayTitle = Components.label(tray, {
		Name = "Title",
		Position = UDim2.fromOffset(TRAY_W - SHEET_W - 20, 10),
		Size = UDim2.fromOffset(SHEET_W, 30),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Frost,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, 20)
	-- Glyphes L1 / R1 de part et d'autre des onglets (§9.2).
	local l1 = RefonteKit.KeyBadge(tray, Enum.KeyCode.ButtonL1, "Q", {
		Position = UDim2.fromOffset(28, 12),
		Size = UDim2.fromOffset(44, 38),
		ZIndex = 4,
	})
	local r1 = RefonteKit.KeyBadge(tray, Enum.KeyCode.ButtonR1, "E", {
		Position = UDim2.fromOffset(84 + 3 * 170, 12),
		Size = UDim2.fromOffset(44, 38),
		ZIndex = 4,
	})
	tabBadges = { l1, r1 }
	for index = 1, 3 do
		tabs[index] = buildTab(tray, index)
	end
	for index = 1, VISIBLE do
		cards[index] = buildCard(tray, index)
	end
	counter = Components.label(tray, {
		Name = "Counter",
		Position = UDim2.fromOffset(20 + VISIBLE * (CARD + CARD_GAP), TRAY_H - 44),
		Size = UDim2.fromOffset(70, 28),
		TextColor3 = C.Frost,
		ZIndex = 3,
	}, 20)
	-- Fiche courte (350 px) : nom, effets, emplacements libres, aides.
	sheetTitle = Components.label(tray, {
		Name = "SheetTitle",
		Position = UDim2.fromOffset(TRAY_W - SHEET_W - 20, 48),
		Size = UDim2.fromOffset(SHEET_W, 34),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 3,
	}, 26)
	sheetLines = Components.label(tray, {
		Name = "SheetLines",
		Position = UDim2.fromOffset(TRAY_W - SHEET_W - 20, 84),
		Size = UDim2.fromOffset(SHEET_W, 80),
		TextColor3 = C.Frost,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		ZIndex = 3,
	}, 20)
	local hintsBox = make("Frame", {
		Name = "Hints",
		Position = UDim2.fromOffset(TRAY_W - SHEET_W - 20, TRAY_H - 52),
		Size = UDim2.fromOffset(SHEET_W, 36),
		BackgroundTransparency = 1,
		ClipsDescendants = false,
		ZIndex = 3,
	}, tray) :: Frame
	trayHints = fitRow(hintsBox)

	-- Bandeau d'une ligne (64 px, centré) et pastille au-dessus.
	bannerFrame = Components.panel(root, {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -MARGIN_Y),
		Size = UDim2.fromOffset(0, BANNER_H),
		AutomaticSize = Enum.AutomaticSize.X,
		Visible = false,
		ZIndex = 2,
	})
	RefonteKit.Wood(bannerFrame, 3)
	bannerFrame:SetAttribute(Components.BlocksPointer, true)
	pad(bannerFrame, 18, 8)
	bannerHints = make("Frame", {
		Name = "Hints",
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, BANNER_H - 16),
		ZIndex = 3,
	}, bannerFrame) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 22),
	}, bannerHints)
	pill = fitLabel(root, {
		Name = "Pill",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -(MARGIN_Y + BANNER_H + 10)),
		Size = UDim2.fromOffset(0, PILL_H),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 3,
	}, 24)
	Components.corner(pill, 0.4)
	Components.stroke(pill, K.Leather, 2, "Edge") -- papier sur la neige : toujours bordé de cuir
	pad(pill, 16, 4)
	local function refreshBadges()
		local current = RefonteKit.Device(deps.input)
		l1.set(current)
		r1.set(current)
		if lastTray and tray.Visible then
			BuildTray.ShowTray(lastTray)
		elseif lastBanner and bannerFrame.Visible then
			BuildTray.ShowBanner(lastBanner)
		end
	end
	Components.connect(deps.input, "DeviceChanged", refreshBadges)
	refreshBadges()
	-- Une vignette en échec : la carte repasse à la mise en page à icône (repli).
	PlanImages.OnFailed(function()
		if lastTray and tray.Visible then
			BuildTray.ShowTray(lastTray)
		end
	end)
end

-- ===== Rendu =====

local function paintCard(refs: CardRefs, view: CardView?, index: number, selected: boolean)
	refs.button.Visible = view ~= nil
	refs.index = if view then index else 0
	if view == nil then
		return
	end
	Icons.Set(refs.icon, view.icon)
	refs.name.Text = view.name
	refs.price.Text = view.price
	refs.sub.Text = view.sub or ""
	-- Rubans TOUJOURS écrits (des rubans vides, capture b6-plateau du 2026-12-07) ; « Conseillé » l'emporte sur
	-- « Nouveau » (une seule étiquette au-dessus d'une carte : les deux se chevauchaient sur 150 px).
	refs.ribbon.Text = Strings.Refonte.Build.Recommended
	refs.ribbon.Visible = view.recommended
	refs.newDot.Text = Strings.Refonte.Build.New
	refs.newDot.Visible = view.isNew and not view.recommended
	local plan = view.plan
	refs.planTag.Visible = plan ~= nil and not view.recommended
	refs.planTag.Text = if plan then Strings.Fill(Strings.BuildMenu.PlanNumber, { n = plan }) else ""
	local rarity = view.rarity
	refs.rarityBand.Visible = rarity ~= nil
	if rarity then
		refs.rarityBand.BackgroundColor3 = RarityRevealRules.Color(rarity)
	end
	local state = view.state
	refs.price.BackgroundColor3 = if state == "Available"
		then C.Pine
		elseif state == "Built" then C.Glacier
		elseif state == "TooExpensive" then C.NightDeep
		else C.Locked
	refs.price.TextColor3 = if state == "TooExpensive" then C.Frost else C.NightDeep
	refs.button.BackgroundColor3 = if plan ~= nil and state ~= "Soon"
		then K.PaperLight
		elseif state == "Soon" then C.NightDeep
		else C.Night
	refs.name.FontFace = if plan ~= nil then CarnetTheme.Fonts.Hand else Theme.Fonts.Bold
	-- Page du carnet (vignette) ou mise en page à icône (toutes les autres cartes, et repli si l'image manque).
	local image = if plan ~= nil then PlanImages.Get(view.planId) else nil
	local look = PlanPageRules.CardLook(state, image)
	local paged = look.image ~= nil
	refs.page.Visible = paged
	refs.page.Image = look.image or ""
	refs.page.ImageTransparency = look.imageTransparency
	if paged then
		refs.button.BackgroundColor3 = K.Paper -- même papier que la page : la vignette s'y fond
		-- Haut : « Mon plan » / « Gratuit » en pastille, ou « Plus tard » de la main d'Émile (sans pastille).
		refs.price.Position = UDim2.new(0.5, 0, 0, 14)
		refs.price.Size = UDim2.fromOffset(112, 24)
		refs.price.BackgroundTransparency = if look.later then 1 else 0
		refs.price.FontFace = if look.later then CarnetTheme.Fonts.Hand else Theme.Fonts.Bold
		if look.later then
			refs.price.TextColor3 = K.Ink
		end
		-- Bas : le nom dans la bande du bas ; milieu (page pâlie seulement) : cadenas et condition sur le dessin.
		refs.name.Position = UDim2.fromOffset(6, PAGE_Y + PAGE_H - 20)
		refs.name.Size = UDim2.new(1, -12, 0, 26)
		refs.icon.Visible = look.later
		refs.icon.Position = UDim2.new(0.5, 0, 0, 44)
		refs.icon.Size = UDim2.fromOffset(26, 26)
		refs.sub.Position = UDim2.fromOffset(8, 72)
		refs.sub.Size = UDim2.new(1, -16, 0, 36)
		refs.sub.TextColor3 = K.Ink
	else
		refs.price.Position = UDim2.new(0.5, 0, 0, 98)
		refs.price.Size = UDim2.new(1, -16, 0, 28)
		refs.price.BackgroundTransparency = 0
		refs.price.FontFace = Theme.Fonts.Bold
		refs.name.Position = UDim2.fromOffset(6, 72)
		refs.name.Size = UDim2.new(1, -12, 0, 24)
		refs.icon.Visible = true
		refs.icon.Position = UDim2.new(0.5, 0, 0, 10)
		refs.icon.Size = UDim2.fromOffset(60, 60)
		refs.sub.Position = UDim2.fromOffset(4, 127)
		refs.sub.Size = UDim2.new(1, -8, 0, 20)
		refs.sub.TextColor3 = C.Frost
	end
	refs.stroke.Enabled = selected
	refs.scale.Scale = if selected then 1.05 else 1
	local x = 20 + (refs.button.LayoutOrder - 1) * (CARD + CARD_GAP)
	refs.button.Position = UDim2.fromOffset(x, TRAY_H - 16 - (if selected then RAISE else 0))
end

-- Plateau (écran 1). `view.selected` : carte choisie (1..#cards) ; la fenêtre de 4 cartes suit la sélection.
function BuildTray.ShowTray(view: TrayView)
	if screen == nil then
		return
	end
	lastTray, lastBanner = view, nil
	local scaled = screen :: Components.ScaledScreen
	scaled.gui.Enabled = true
	bannerFrame.Visible = false
	pill.Visible = false
	tray.Visible = true
	-- Plateau (catalogue) : léger flou du jeu derrière (UI/MenuBlur, ui-ux 2026-12-11) ; jamais sur le bandeau (choix de
	-- la place, tracés, pose : le monde reste net).
	MenuBlur.Hold("BuildTray", function(): boolean
		return MenuBlur.Shown(tray)
	end)
	trayTitle.Text = view.title
	for index, refs in tabs do
		local tab = view.tabs[index]
		refs.button.Visible = tab ~= nil
		if tab then
			refs.label.Text = tab.label
			Icons.Set(refs.icon, tab.icon)
			refs.dot.Visible = tab.dot
			local active = index == view.activeTab
			refs.button.BackgroundColor3 = if active then K.Leather else K.PaperLight
			refs.label.TextColor3 = if active then K.Stitch else K.Ink
			refs.label.FontFace = CarnetTheme.Fonts.Hand
		end
	end
	-- Plateau sans onglets (choix d'objet du Décor, DEC-098) : glyphes L1 / R1 cachés ; sinon selon l'appareil.
	for _, badge in tabBadges do
		badge.set(RefonteKit.Device(deps.input))
		if #view.tabs == 0 then
			badge.frame.Visible = false
		end
	end
	local count = #view.cards
	local selected = math.clamp(view.selected, 1, math.max(1, count))
	-- Fenêtre de 4 cartes : la sélection reste visible (glisse d'une carte à la fois).
	if selected < windowStart then
		windowStart = selected
	elseif selected > windowStart + VISIBLE - 1 then
		windowStart = selected - VISIBLE + 1
	end
	windowStart = math.clamp(windowStart, 1, math.max(1, count - VISIBLE + 1))
	for slot, refs in cards do
		refs.button.LayoutOrder = slot
		local index = windowStart + slot - 1
		paintCard(refs, view.cards[index], index, index == selected)
	end
	counter.Text = if count > VISIBLE then `{selected} / {count}` else ""
	sheetTitle.Text = view.sheetTitle
	sheetLines.Text = table.concat(view.sheetLines, "\n")
	fillHints(trayHints, view.hints, 20)
end

-- Bandeau d'une ligne (écran 2, tracés, Modifier, pose de décor).
function BuildTray.ShowBanner(view: BannerView)
	if screen == nil then
		return
	end
	lastBanner, lastTray = view, nil
	local scaled = screen :: Components.ScaledScreen
	scaled.gui.Enabled = true
	tray.Visible = false
	MenuBlur.Release("BuildTray")
	bannerFrame.Visible = true
	fillHints(bannerHints, view.hints, 22)
	local text = view.pill
	pill.Visible = text ~= nil and text ~= ""
	pill.Text = text or ""
	pill.TextColor3 = if view.pillTone == "error"
		then C.SignalText
		elseif view.pillTone == "good" then C.Pine
		else C.Snow
end

-- Secousse du prix de la carte choisie ou de la pastille (refus « trop cher »).
function BuildTray.Shake()
	if tray and tray.Visible then
		for _, refs in cards do
			if refs.stroke.Enabled then
				Feedback.Play("Refuse", { gui = refs.price })
				return
			end
		end
	end
	Feedback.Play("Refuse", { gui = if pill and pill.Visible then pill else bannerFrame })
end

function BuildTray.Hide()
	lastTray, lastBanner = nil, nil
	MenuBlur.Release("BuildTray")
	if screen then
		tray.Visible = false
		bannerFrame.Visible = false
		pill.Visible = false
		screen.gui.Enabled = false
	end
end

function BuildTray.IsShown(): boolean
	return screen ~= nil and screen.gui.Enabled
end

function BuildTray.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	local built = screen
	if built then
		CarnetKit.DressLive(built.root) -- carnet : papier opaque, cuir, encres (défauts et cartes reconstruites)
	end
end

return BuildTray
