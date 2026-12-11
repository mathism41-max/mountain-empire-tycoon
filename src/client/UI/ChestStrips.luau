--!strict
-- ChestStrips : ouverture de 1 à 10 coffres (DEC-097 point 23.2 ; un seul coffre aussi depuis le 2026-12-10, DEC-129 §4 : une seule bande, centrée et agrandie, puis la révélation UI/RarityReveal par onSingle) : une bande d'objets par coffre, toutes en même temps, les unes sous les autres ; chaque bande ralentit et s'arrête sur l'objet gagné avec un léger décalage ; « Passer » va au résumé ; le résumé montre tous les gains, le meilleur en dernier et en grand, avec ses boutons de carte. Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §4. Règles pures : UI/ChestOpeningRules (testées).
-- Style « Carnet d'Émile » (DEC-076) : bandes de papier crème dans un cuir surpiqué, repère de laiton, cartes à
-- l'encre. Design propre au jeu : aucun visuel, aucun son, aucune mise en page reprise d'un autre jeu.
-- Règles :
-- - Affichage seulement : les résultats sont DÉJÀ tirés par le serveur ; les cartes de remplissage suivent les vraies
--   chances du coffre (ChestOpeningRules.StripCards), l'arrêt se fait au milieu de l'objet gagné.
-- - Performance PS5 : 9 cartes visibles au plus par bande, 11 cadres RÉUTILISÉS par bande (construits une fois pour
--   10 bandes) ; à chaque image, une seule position écrite par bande, le contenu des cadres n'est réécrit que quand une
--   carte passe sous le repère ; cartes de remplissage = couleur + losanges (+ image si l'appelant fournit une
--   réserve d'images par rareté, SetPool), l'icône de l'objet gagné n'est construite qu'à l'arrêt.
-- - Manette : « Passer » sélectionné, Croix ou Rond passent ; résumé : bouton principal choisi (actif après 0,4 s),
--   Rond = Plus tard. Clavier : Espace, Retour arrière (Échap si Roblox le laisse passer : touche réservée au menu
--   Roblox). Tactile et souris : boutons.
-- - Réglages : Réduire les mouvements (aucun défilement : chaque bande apparaît arrêtée sur son objet), Effets
--   visuels, Confort, Cinématiques courtes et Ouverture rapide (plus court) ; sons et vibrations par UI/Feedback.
-- - DEC-097 point 28 : « Ouvrir encore » sur le résumé (coffres déjà en réserve, jamais un achat) ; battement de cœur
--   (deux coups) à l'ARRÊT de la bande du meilleur gain s'il est Épique ou mieux, coupé par le réglage Vibrations.
-- - Résumé (créateur, 2026-12-11) : TOUS les gains côte à côte (icône, nom, rareté sur un ruban de sa couleur,
--   « Nouveau » ou doublon), le meilleur d'abord et mis en avant (cadre épais, « Le plus beau »), puis sa grande carte
--   et ses boutons (Poser / Équiper / Sac, Ouvrir encore). Ordre : ChestOpeningRules.SummaryDisplay ; grille : une
--   ligne jusqu'à 5 gains, deux au-delà (SummaryGrid), lisible sur téléphone. Manette : les boutons seulement (les
--   cases ne se sélectionnent pas), bouton principal choisi d'office.
-- - 2026-12-10 : titre fourni par l'appelant (coffre de glace) et ligne de garantie sous les bandes (batch.note) ;
--   un seul coffre avec callbacks.onSingle : à l'arrêt (ou « Passer »), les bandes se ferment SANS onClosed et
--   onSingle prend le relais (la révélation appelle ensuite onClosed de l'appelant).
--
-- API :
--   ChestStrips.Init(deps)
--   ChestStrips.SetPool(pool)              -- { [rareté]: { "rbxassetid://…" } } : images des cartes de remplissage
--   ChestStrips.Play(batch, callbacks?, options?)  -- batch.summaryOnly = true (DEC-160 point 5) : le résumé seul, sans
--                                          --   bandes, ni son, ni givre, ni rayon (l'arène les a déjà donnés)
--   ChestStrips.Skip()                     -- va au résumé
--   ChestStrips.Again()                    -- « Ouvrir encore » (résumé ; coffres en réserve seulement, DEC-097 pt 28)
--   ChestStrips.Close()
--   ChestStrips.IsOpen(): boolean

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local FrostScreen = require(script.Parent:WaitForChild("FrostScreen"))
local GadgetBag = require(script.Parent:WaitForChild("GadgetBag"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RarityBeam = require(script.Parent:WaitForChild("RarityBeam"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local SZ = CarnetTheme.Sizes
local C = Strings.Chest
local R = Strings.Rarity
local make = Components.make

export type Result = {
	rarity: string,
	name: string,
	icon: string?,
	image: string?,
	id: string?,
	category: string?,
	action: string?,
	duplicate: boolean?,
	shards: number?,
	pity: boolean?,
	stars: number?,
	starAdded: boolean?,
	variant: string?,
	serial: number?,
	secret: boolean?,
	bagFull: boolean?,
}

export type Batch = {
	kind: string?, -- Types/Chest.ChestKind
	odds: { [string]: number }?, -- chances du coffre (Config/EconomyShop.Chests) : remplissage des bandes
	results: { Result },
	title: string?, -- titre au-dessus des bandes (coffre de glace) ; sinon « Ouverture de… »
	note: string?, -- ligne de garantie, sous les bandes (neutre)
	-- DEC-160 point 5 : le lot vient de passer par l'arène (UI/ChestOpening) ; seul le résumé reste (les boutons Poser /
	-- Équiper / Sac du meilleur gain, « Ouvrir encore »). Son, vibration, givre et rayon : déjà donnés par l'arène.
	summaryOnly: boolean?,
}

export type Callbacks = {
	onPlace: ((index: number) -> ())?,
	onEquip: ((index: number) -> ())?,
	onBag: ((index: number, slot: number?) -> ())?,
	onClosed: (() -> ())?,
	-- DEC-097 point 28.1 : « Ouvrir encore » (même coffre, même nombre) si la réserve le permet. againCount() est relu
	-- à l'affichage du résumé (réserve APRÈS cette ouverture) ; 0 ou absent : pas de bouton. Jamais un achat.
	againCount: (() -> number)?,
	onAgain: ((count: number) -> ())?,
	-- 2026-12-10 : un seul coffre : appelé à l'arrêt de la bande (ou « Passer ») à la place du résumé ; les bandes
	-- sont déjà fermées et onClosed n'est PAS appelé (l'appelant enchaîne la révélation).
	onSingle: (() -> ())?,
}

export type Deps = {
	input: any?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Slot = { frame: Frame, stroke: UIStroke, glyph: TextLabel, image: ImageLabel, shown: number }
type Strip = {
	frame: Frame,
	band: Frame,
	view: Frame,
	track: Frame,
	marks: { Frame },
	tag: TextLabel,
	slots: { Slot },
	itemIcon: Frame?,
	cards: { string },
	win: number,
	from: number,
	distance: number,
	stopAt: number,
	center: number,
	offset: number,
	stopped: boolean,
}

local DISPLAY_ORDER = 30 -- même rang que la révélation (jamais ouvertes ensemble)
local MAX_STRIPS = ChestOpeningRules.MaxBatch
local MAX_SLOTS = ChestOpeningRules.MaxVisible + 2
local TITLE_H, FOOTER_H, TAG_W = 56, 64, 170
local SKIP_GUARD = 0.35 -- s : l'appui qui a ouvert ne passe rien
local PRIMARY_GUARD = 0.4
local TICK_STEP = 1 / 30 -- s : 30 tics par seconde au plus, toutes bandes confondues
local NOTE_H = 34 -- ligne de garantie sous les bandes
local SINGLE_ZOOM = 1.4 -- une seule bande : agrandie (bornée par la zone sûre)
local GRID_CELL = Vector2.new(150, 176)
local GRID_GAP = 10
local BEST_SIZE = Vector2.new(330, 420)

local ChestStrips = {}

local deps: Deps = {}
local built = false
local veilGui: ScreenGui
local gui: ScreenGui
local uiScale: UIScale
local root: Frame
local veil: Frame
local stripsPanel: Frame
local stripsFit: UIScale
local title: TextLabel
local noteLabel: TextLabel
local column: Frame
local skipButton: TextButton
local strips: { Strip } = {}
local summary: Frame
local summaryFit: UIScale
local summaryTitle: TextLabel
local grid: Frame
local collectionNote: TextLabel
local bestHolder: Frame
local bestShout: TextLabel
local bestCard: Frame
local bestItem: Frame
local bestName: TextLabel
local bestRibbon: TextLabel
local bestNote: TextLabel
local bestVariant: TextLabel
local buttons: Frame
local primaryButton: TextButton
local laterButton: TextButton
local againButton: TextButton
local againN = 0 -- coffres que « Ouvrir encore » ouvrirait (0 : bouton caché)
local heartIndex: number? = nil -- bande qui bat comme un cœur à son arrêt (DEC-097 point 28.3)

local pool: { [string]: { string } } = {}
type Current = { batch: Batch, callbacks: Callbacks, options: ChestOpeningRules.Options }
local current: Current? = nil
local layoutNow: ChestOpeningRules.StripLayout? = nil
local timing: ChestOpeningRules.StripTiming? = nil
local startClock = 0
local inSummary = false
local summaryShownAt = 0
local bestIndex = 0
local primaryAction: RarityRevealRules.Action? = nil
local engraveText: string? = nil
local engraveBase = ""
local engraveFrom = 0
local engraveFor = 0
local lastTick = 0
local stepConnection: RBXScriptConnection? = nil
local inputConnection: RBXScriptConnection? = nil
local previousSelection: GuiObject? = nil

local function gamepad(): boolean
	return RefonteKit.Device(deps.input) == "Gamepad"
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService
		:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
		:Play()
end

local function glyphFor(rarity: string, small: boolean): string
	if small then
		return `◆{RarityRevealRules.Rank(rarity)}`
	end
	return RarityRevealRules.Pips(rarity)
end

-- ===== Construction (une fois : 10 bandes de 11 cadres) =====

local function buildStrip(index: number): Strip
	local frame = make("Frame", {
		Name = `Strip{index}`,
		BackgroundTransparency = 1,
		LayoutOrder = index,
		Visible = false,
	}, column) :: Frame
	local band = make("Frame", { Name = "Band", ZIndex = 2 }, frame) :: Frame
	CarnetKit.Leather(band, 8, true)
	local view = make("Frame", {
		Name = "View",
		Position = UDim2.fromOffset(8, 4),
		ClipsDescendants = true,
		ZIndex = 3,
	}, band) :: Frame
	CarnetKit.Paper(view, 4)
	local track = make("Frame", { Name = "Track", BackgroundTransparency = 1, ZIndex = 4 }, view) :: Frame
	local slots: { Slot } = {}
	for j = 1, MAX_SLOTS do
		local card = make("Frame", {
			Name = `Card{j}`,
			BackgroundColor3 = K.PaperLight,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, track) :: Frame
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, card)
		local stroke = Components.stroke(card, K.Leather, 3, "Rarity")
		local image = make("ImageLabel", {
			Name = "Image",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromScale(0.78, 0.62),
			ScaleType = Enum.ScaleType.Fit,
			Visible = false,
			ZIndex = 6,
		}, card) :: ImageLabel
		local glyph = Components.label(card, {
			Name = "Glyph",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, -6, 0.32, 0),
			FontFace = F.BodyBold,
			TextColor3 = K.Ink,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 7,
		}, 18)
		table.insert(slots, { frame = card, stroke = stroke, glyph = glyph, image = image, shown = -1 })
	end
	-- Repère de laiton au centre (haut et bas de la bande) : la carte gagnée s'y arrête.
	local marks: { Frame } = {}
	for _, top in { true, false } do
		local mark = make("Frame", {
			Name = if top then "MarkTop" else "MarkBottom",
			AnchorPoint = Vector2.new(0.5, if top then 0 else 1),
			BackgroundColor3 = K.BrassLight,
			BorderSizePixel = 0,
			Size = UDim2.fromOffset(10, 6),
			ZIndex = 8,
		}, band) :: Frame
		Components.stroke(mark, K.BrassDark, 1, "Edge")
		table.insert(marks, mark)
	end
	local tag = Components.label(frame, {
		Name = "Tag",
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 3,
	}, 22)
	CarnetKit.Cartouche(tag, K.Leather, K.Paper)
	return {
		frame = frame,
		band = band,
		view = view,
		track = track,
		marks = marks,
		tag = tag,
		slots = slots,
		itemIcon = nil,
		cards = {},
		win = 1,
		from = 0,
		distance = 0,
		stopAt = 0,
		center = 0,
		offset = 0,
		stopped = true,
	}
end

local function buildSummary()
	summary = make("Frame", {
		Name = "Summary",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(830, 600),
		BackgroundTransparency = 1,
		Visible = false,
		SelectionGroup = true,
	}, root) :: Frame
	pcall(function()
		(summary :: any).SelectionBehaviorUp = Enum.SelectionBehavior.Stop;
		(summary :: any).SelectionBehaviorDown = Enum.SelectionBehavior.Stop;
		(summary :: any).SelectionBehaviorLeft = Enum.SelectionBehavior.Stop;
		(summary :: any).SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	end)
	summaryFit = make("UIScale", { Scale = 1 }, summary) :: UIScale
	summaryTitle = Components.label(summary, {
		Name = "Title",
		Size = UDim2.fromOffset(3 * GRID_CELL.X + 20, 48),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, 40)
	grid = make("Frame", {
		Name = "Grid",
		Position = UDim2.fromOffset(0, 64),
		Size = UDim2.fromOffset(3 * GRID_CELL.X + 20, 3 * GRID_CELL.Y + 20),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, summary) :: Frame
	make("UIGridLayout", {
		Name = "Layout",
		CellSize = UDim2.fromOffset(GRID_CELL.X, GRID_CELL.Y),
		CellPadding = UDim2.fromOffset(GRID_GAP, GRID_GAP),
		FillDirectionMaxCells = 5,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	collectionNote = Components.label(summary, {
		Name = "Collection",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.fromOffset(3 * GRID_CELL.X + 20, 30),
		FontFace = F.Body,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0.2,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = C.InCollection,
		ZIndex = 4,
	}, 20)
	-- Le meilleur gain, en grand, à droite (dernier dans l'ordre de lecture), avec ses boutons de carte.
	bestHolder = make("Frame", {
		Name = "Best",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 56),
		Size = UDim2.fromOffset(BEST_SIZE.X, BEST_SIZE.Y + 100),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, summary) :: Frame
	bestShout = Components.label(bestHolder, {
		Name = "Shout",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(BEST_SIZE.X + 30, 46),
		FontFace = F.Hand,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 6,
	}, 44)
	bestCard = make("Frame", {
		Name = "Card",
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.fromOffset(BEST_SIZE.X, BEST_SIZE.Y - 8),
		ZIndex = 4,
	}, bestHolder) :: Frame
	CarnetKit.Paper(bestCard, 10)
	Components.stroke(bestCard, K.Leather, 5, "RarityEdge")
	bestItem = make("Frame", {
		Name = "Item",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 30),
		Size = UDim2.fromOffset(190, 190),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, bestCard) :: Frame
	bestName = Components.label(bestCard, {
		Name = "ItemName",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 228),
		Size = UDim2.new(1, -28, 0, 40),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 30)
	bestRibbon = Components.label(bestCard, {
		Name = "Rarity",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 274),
		Size = UDim2.new(1, -36, 0, 44),
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 28)
	CarnetKit.Cartouche(bestRibbon, K.Brass, K.LeatherDark)
	bestNote = Components.label(bestCard, {
		Name = "Note",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 326),
		Size = UDim2.new(1, -28, 0, 56),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 22)
	bestVariant = Components.label(bestCard, {
		Name = "Variant",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(-10, 4),
		Size = UDim2.fromOffset(250, 34),
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 7,
	}, 22)
	CarnetKit.Cartouche(bestVariant, K.Brass, K.LeatherDark)
	buttons = make("Frame", {
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, BEST_SIZE.Y + 16),
		Size = UDim2.fromOffset(BEST_SIZE.X + 30, 56),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, bestHolder) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, buttons)
	laterButton = RefonteKit.Button(buttons, R.Continue, CarnetKit.ButtonColors.Go, {
		Name = "Later",
		Size = UDim2.fromOffset(140, 54),
		LayoutOrder = 1,
		ZIndex = 7,
	})
	CarnetKit.DressButton(laterButton)
	laterButton.BackgroundColor3 = CarnetKit.ButtonColors.Go
	laterButton.Activated:Connect(function()
		Feedback.Play("UiConfirm")
		ChestStrips.Close()
	end)
	primaryButton = RefonteKit.Button(buttons, R.PlaceNow, CarnetKit.ButtonColors.Primary, {
		Name = "Primary",
		Size = UDim2.fromOffset(200, 54),
		LayoutOrder = 2,
		ZIndex = 7,
	})
	CarnetKit.DressButton(primaryButton, true)
	primaryButton.Activated:Connect(function()
		ChestStrips.Primary()
	end)
	-- « Ouvrir encore » (DEC-097 point 28.1) : sous la grille, à gauche ; coffres déjà en réserve seulement.
	againButton = RefonteKit.Button(summary, C.Again, CarnetKit.ButtonColors.Go, {
		Name = "Again",
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(240, 50),
		Visible = false,
		ZIndex = 7,
	})
	CarnetKit.DressButton(againButton)
	againButton.Activated:Connect(function()
		ChestStrips.Again()
	end)
end

local function build(playerGui: Instance)
	for _, name in { "MET_ChestStripsVeil", "MET_ChestStrips" } do
		local old = playerGui:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	veilGui = make("ScreenGui", {
		Name = "MET_ChestStripsVeil",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = DISPLAY_ORDER,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(veilGui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	veil = make("Frame", {
		Name = "Veil",
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, veilGui) :: Frame
	veilGui.Parent = playerGui
	local screen = Components.scaledScreen(
		playerGui,
		"MET_ChestStrips",
		DISPLAY_ORDER + 1,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	gui = screen.gui
	uiScale = screen.scale
	root = screen.root
	stripsPanel = make("Frame", {
		Name = "Strips",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
	}, root) :: Frame
	stripsFit = make("UIScale", { Scale = 1 }, stripsPanel) :: UIScale
	title = Components.label(stripsPanel, {
		Name = "Title",
		Size = UDim2.new(1, 0, 0, TITLE_H - 8),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	}, 36)
	column = make("Frame", {
		Name = "Column",
		Position = UDim2.fromOffset(0, TITLE_H),
		BackgroundTransparency = 1,
	}, stripsPanel) :: Frame
	noteLabel = Components.label(stripsPanel, {
		Name = "Note",
		Size = UDim2.new(1, 0, 0, NOTE_H - 6),
		FontFace = F.Body,
		TextColor3 = K.Stitch,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0.2,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 4,
	}, 22)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, column)
	for index = 1, MAX_STRIPS do
		strips[index] = buildStrip(index)
	end
	skipButton = RefonteKit.Button(root, C.SkipHint.Gamepad, K.PaperLight, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -SZ.SafeX, 1, -SZ.SafeY),
		Size = UDim2.fromOffset(190, 50),
		ZIndex = 10,
	})
	CarnetKit.DressButton(skipButton)
	skipButton.Activated:Connect(function()
		ChestStrips.Skip()
	end)
	buildSummary()
	built = true
end

-- ===== Mise en page =====

local function refSize(): Vector2
	local size = gui.AbsoluteSize
	local scale = math.max(uiScale.Scale, 0.01)
	return Vector2.new(size.X / scale, size.Y / scale)
end

local function placeStrips(count: number, withNote: boolean)
	local ref = refSize()
	local availH = ref.Y - 2 * SZ.SafeY - TITLE_H - FOOTER_H
	local availW = math.min(ref.X - 2 * SZ.SafeX, 1100) - TAG_W - 28
	local l = ChestOpeningRules.StripLayout(count, availW, availH)
	layoutNow = l
	local bandW = l.viewW + 16
	local stripW = bandW + 12 + TAG_W
	column.Size = UDim2.fromOffset(stripW, l.total)
	local noteH = if withNote then NOTE_H else 0
	noteLabel.Position = UDim2.fromOffset(0, TITLE_H + l.total + 8)
	stripsPanel.Size = UDim2.fromOffset(stripW, TITLE_H + l.total + noteH)
	local half = (l.slots - 1) / 2
	for index, strip in strips do
		strip.frame.Visible = index <= count
		strip.frame.Size = UDim2.fromOffset(stripW, l.stripH)
		strip.band.Size = UDim2.fromOffset(bandW, l.stripH)
		strip.view.Size = UDim2.fromOffset(l.viewW, l.cardH)
		strip.track.Size = UDim2.fromOffset(l.viewW, l.cardH)
		strip.tag.Position = UDim2.new(0, bandW + 12, 0.5, 0)
		strip.tag.Size = UDim2.fromOffset(TAG_W, math.min(l.stripH, 56))
		strip.marks[1].Position = UDim2.new(0.5, 0, 0, 0)
		strip.marks[2].Position = UDim2.new(0.5, 0, 1, 0)
		for j, slot in strip.slots do
			local visible = j <= l.slots
			slot.frame.Visible = visible
			slot.frame.Size = UDim2.fromOffset(l.cardW, l.cardH)
			slot.frame.Position = UDim2.fromOffset(l.viewW / 2 + (j - 1 - half) * l.pitch - l.cardW / 2, 0)
			slot.shown = -1
		end
	end
	-- Rétrécit le tout s'il le faut (fenêtre basse, Taille de l'interface 120 %) : jamais de coupure. Une seule bande :
	-- agrandie (SINGLE_ZOOM) tant qu'elle tient dans la zone sûre.
	local needH = TITLE_H + l.total + noteH
	local top = if count <= 1 then SINGLE_ZOOM else 1
	stripsFit.Scale =
		math.clamp(math.min(top, (ref.Y - 2 * SZ.SafeY - FOOTER_H) / needH, (ref.X - 2 * SZ.SafeX) / stripW), 0.4, top)
end

local function fitSummary()
	local ref = refSize()
	local size = summary.Size
	local w, h = size.X.Offset, size.Y.Offset
	summaryFit.Scale = math.clamp(
		math.min(1, (ref.Y - 2 * SZ.SafeY) / math.max(1, h), (ref.X - 2 * SZ.SafeX) / math.max(1, w)),
		0.4,
		1
	)
end

-- ===== Bandes =====

local function paint(slot: Slot, rarity: string?, small: boolean, k: number)
	if rarity == nil then
		slot.frame.Visible = false
		return
	end
	slot.frame.Visible = true
	local color = RarityRevealRules.Color(rarity)
	slot.frame.BackgroundColor3 = K.PaperLight:Lerp(color, 0.28)
	slot.stroke.Color = color
	slot.stroke.Thickness = 3
	slot.glyph.Text = glyphFor(rarity, small)
	local images = pool[rarity]
	if images and #images > 0 then
		slot.image.Image = images[(k * 7) % #images + 1] -- toujours la même image pour la même carte
		slot.image.Visible = true
	else
		slot.image.Visible = false
	end
end

local function refresh(strip: Strip, center: number)
	local l = layoutNow
	if l == nil then
		return
	end
	strip.center = center
	local half = (l.slots - 1) / 2
	for j = 1, l.slots do
		local slot = strip.slots[j]
		local k = center + (j - 1) - half
		if slot.shown ~= k then
			slot.shown = k
			paint(slot, strip.cards[k], not l.pips, k)
		end
	end
end

local function place(strip: Strip, offset: number)
	local l = layoutNow
	if l == nil then
		return
	end
	strip.offset = offset
	local center, shift = ChestOpeningRules.Window(offset, l.pitch, l.slots)
	strip.track.Position = UDim2.fromOffset(-shift, 0)
	if center ~= strip.center then
		refresh(strip, center)
	end
end

local function noteFor(item: Result): string
	if item.duplicate then
		local parts: { string } = {}
		if item.starAdded then
			table.insert(parts, C.StarTag)
		end
		local shards = item.shards
		if typeof(shards) == "number" and shards > 0 then
			table.insert(parts, (string.gsub(C.ShardsTag, "{shards}", tostring(math.floor(shards)))))
		end
		return table.concat(parts, " · ")
	end
	return C.NewTag
end

local function variantMark(item: Result): string
	local variant = RarityRevealRules.Variant(item.rarity, item.variant)
	if variant == "DiamondFrost" then
		return "◆ "
	elseif variant == "Frost" then
		return "❄ "
	end
	return ""
end

-- L'objet gagné se retourne sous le repère : icône, cadre épais, nom de la rareté à droite, son de sa rareté.
local function stamp(index: number, quiet: boolean)
	local strip = strips[index]
	local entry = current
	if strip == nil or entry == nil or strip.stopped then
		return
	end
	strip.stopped = true
	local item = entry.batch.results[index]
	local l = layoutNow
	if item == nil or l == nil then
		return
	end
	place(strip, strip.from + strip.distance)
	local half = (l.slots - 1) / 2
	local slot = strip.slots[half + 1]
	slot.frame.Visible = true
	slot.image.Visible = false
	slot.stroke.Thickness = 5
	if item.secret then
		slot.glyph.Text = "?"
	else
		slot.glyph.Text = ""
		local icon = strip.itemIcon
		if icon then
			icon:Destroy()
		end
		local holder = make("Frame", {
			Name = "ItemIcon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromScale(0.8, 0.7),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, slot.frame) :: Frame
		if typeof(item.image) == "string" and item.image ~= "" then
			make("ImageLabel", {
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Image = item.image,
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 6,
			}, holder)
		else
			Icons.Make(holder, if Icons.Has(item.icon) then item.icon else "Gift", { ZIndex = 6 })
		end
		strip.itemIcon = holder
	end
	local name = RarityRevealRules.Name(item.rarity, R)
	strip.tag.Text = `{variantMark(item)}{name} {RarityRevealRules.Pips(item.rarity)}`
	strip.tag.TextColor3 = K.Ink
	strip.tag.Visible = true
	local edge = strip.tag:FindFirstChild("Edge")
	if edge and edge:IsA("UIStroke") then
		edge.Color = RarityRevealRules.Color(item.rarity)
	end
	if not Components.reducedMotion() then
		local pop = slot.frame:FindFirstChild("Pop") :: UIScale?
		if pop == nil then
			pop = make("UIScale", { Name = "Pop", Scale = 1 }, slot.frame) :: UIScale
		end
		(pop :: UIScale).Scale = 1.18
		tween(pop :: UIScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	if not quiet then
		local plan = RarityRevealRules.Plan(item.rarity)
		Feedback.PlayTone("ChestStop", 0.5, 1)
		Feedback.PlayTone(plan.sound, plan.soundVolume * 0.55, plan.soundPitch)
		if index == heartIndex then
			-- Battement de cœur à l'arrêt de la bande du meilleur gain (jamais pendant le défilement).
			Feedback.PlayPulses(ChestOpeningRules.Heartbeat, 1)
		elseif plan.rank >= 3 then
			Feedback.PlayPulses({ plan.haptic[1] }, 0.6)
		end
	end
end

local function resetStrip(strip: Strip)
	local icon = strip.itemIcon
	if icon then
		icon:Destroy()
		strip.itemIcon = nil
	end
	for _, slot in strip.slots do
		local pop = slot.frame:FindFirstChild("Pop") :: UIScale?
		if pop then
			pop.Scale = 1
		end
		slot.shown = -1
	end
	strip.tag.Visible = false
	strip.band.Visible = true
	strip.center = 0
	strip.stopped = false
end

-- ===== Résumé =====

-- Une case du résumé : icône, nom, rareté sur un ruban de sa couleur, « Nouveau » ou doublon. `best` : mise en avant.
local function smallCard(item: Result, order: number, best: boolean)
	local cell = make("Frame", { Name = `Gain{order}`, LayoutOrder = order, ZIndex = 4 }, grid) :: Frame
	CarnetKit.Paper(cell, 8)
	local color = RarityRevealRules.Color(item.rarity)
	Components.stroke(cell, color, if best then 6 else 3, "Rarity")
	if best then
		local badge = Components.label(cell, {
			Name = "BestBadge",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.fromOffset(GRID_CELL.X - 20, 24),
			BackgroundTransparency = 0,
			FontFace = F.Hand,
			TextColor3 = K.Stitch,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = C.Best,
			ZIndex = 7,
		}, 18)
		CarnetKit.Cartouche(badge, K.Brass, K.LeatherDark)
	end
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 16),
		Size = UDim2.fromOffset(70, 70),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, cell) :: Frame
	if item.secret then
		Components.label(holder, {
			Size = UDim2.fromScale(1, 1),
			FontFace = F.Hand,
			TextColor3 = K.LeatherDark,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "?",
			ZIndex = 5,
		}, 60)
	elseif typeof(item.image) == "string" and item.image ~= "" then
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = item.image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		}, holder)
	else
		Icons.Make(holder, if Icons.Has(item.icon) then item.icon else "Gift", { ZIndex = 5 })
	end
	Components.label(cell, {
		Name = "ItemName",
		Position = UDim2.fromOffset(6, 90),
		Size = UDim2.new(1, -12, 0, 26),
		FontFace = F.BodyBold,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = if item.secret then R.Secret.Ribbon else item.name,
		ZIndex = 5,
	}, 20)
	-- Rareté : ruban de sa couleur, texte clair cerné de sombre (jamais la couleur seule : nom et losanges).
	local ribbon = Components.label(cell, {
		Name = "Rarity",
		Position = UDim2.fromOffset(8, 118),
		Size = UDim2.new(1, -16, 0, 26),
		BackgroundTransparency = 0,
		BackgroundColor3 = color,
		FontFace = F.Hand,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = `{variantMark(item)}{RarityRevealRules.Name(item.rarity, R)} {RarityRevealRules.Pips(item.rarity)}`,
		ZIndex = 5,
	}, 20)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, ribbon)
	Components.label(cell, {
		Name = "Tag",
		Position = UDim2.fromOffset(6, 148),
		Size = UDim2.new(1, -12, 0, 22),
		FontFace = if item.duplicate then F.Body else F.BodyBold,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = noteFor(item),
		ZIndex = 5,
	}, 18)
end

local PRIMARY_TEXT: { [string]: string } = { Place = R.PlaceNow, Equip = R.Equip, Bag = R.ToBag }

local function showSummary()
	local entry = current
	if entry == nil or inSummary then
		return
	end
	inSummary = true
	summaryShownAt = os.clock()
	stripsPanel.Visible = false
	skipButton.Visible = false
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local results = entry.batch.results
	-- Tous les gains côte à côte, le meilleur d'abord (mis en avant) ; sa grande carte et ses boutons à droite.
	local display = ChestOpeningRules.SummaryDisplay(results :: any)
	bestIndex = display[1]
	local best = results[bestIndex]
	for position, index in display do
		smallCard(results[index], position, position == 1)
	end
	local cols, rows = ChestOpeningRules.SummaryGrid(#display)
	local layout = grid:FindFirstChild("Layout")
	if layout and layout:IsA("UIGridLayout") then
		layout.FillDirectionMaxCells = cols
	end
	local gridW = cols * GRID_CELL.X + (cols - 1) * GRID_GAP
	local gridH = rows * GRID_CELL.Y + (rows - 1) * GRID_GAP + 12 -- + la pastille « Le plus beau » qui dépasse
	local columnW = math.max(gridW, 3 * GRID_CELL.X + 2 * GRID_GAP)
	grid.Size = UDim2.fromOffset(columnW, gridH)
	summaryTitle.Size = UDim2.fromOffset(columnW, 48)
	collectionNote.Size = UDim2.fromOffset(columnW, 30)
	-- « Ouvrir encore » : réserve relue maintenant (après cette ouverture), même nombre au plus.
	local readStock = entry.callbacks.againCount
	local stock = 0
	if readStock and entry.callbacks.onAgain then
		local ok, value = pcall(readStock)
		stock = if ok and typeof(value) == "number" then value else 0
	end
	againN = ChestOpeningRules.AgainCount(#results, stock)
	local againH = if againN > 0 then 62 else 0
	local height = math.max(64 + gridH + 40 + againH, 56 + BEST_SIZE.Y + 100)
	summary.Size = UDim2.fromOffset(columnW + 40 + BEST_SIZE.X, height)
	collectionNote.Position = UDim2.fromOffset(0, 64 + gridH + 8)
	againButton.Visible = againN > 0
	againButton.Position = UDim2.fromOffset(columnW / 2, 64 + gridH + 48)
	againButton.Text = if againN > 1 then Strings.Fill(C.AgainCount, { n = againN }) else C.Again
	-- Manette : gauche depuis les boutons de la carte = « Ouvrir encore » ; droite = retour.
	laterButton.NextSelectionLeft = if againN > 0 then againButton else nil
	primaryButton.NextSelectionLeft = if againN > 0 then againButton else nil
	againButton.NextSelectionRight = laterButton
	summaryTitle.Text = `{C.SummaryTitle} · {Strings.Fill(C.SummaryCount, { n = #results })}`
	-- Meilleur gain : carte en grand.
	local plan = RarityRevealRules.Plan(best.rarity, {
		reducedMotion = entry.options.reducedMotion,
		visualEffects = entry.options.visualEffects,
		reduceFlashes = entry.options.reduceFlashes,
		reduceShake = entry.options.reduceShake,
		short = true,
	}, { variant = best.variant, secret = best.secret })
	for _, child in bestItem:GetChildren() do
		child:Destroy()
	end
	if typeof(best.image) == "string" and best.image ~= "" then
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = best.image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		}, bestItem)
	else
		Icons.Make(bestItem, if Icons.Has(best.icon) then best.icon else "Gift", { ZIndex = 5 })
	end
	bestName.Text = best.name
	bestRibbon.Text = `{RarityRevealRules.Name(best.rarity, R)}  {RarityRevealRules.Pips(best.rarity)}`
	local edge = bestRibbon:FindFirstChild("Edge")
	if edge and edge:IsA("UIStroke") then
		edge.Color = plan.color
	end
	local cardEdge = bestCard:FindFirstChild("RarityEdge")
	if cardEdge and cardEdge:IsA("UIStroke") then
		cardEdge.Color = plan.color
		cardEdge.Thickness = 2 + plan.rank + plan.frost
	end
	local noteParts: { string } = { C.Best }
	local itemNote = noteFor(best)
	if itemNote ~= "" then
		table.insert(noteParts, itemNote)
	end
	if best.pity then
		table.insert(noteParts, R.Pity)
	end
	bestNote.Text = table.concat(noteParts, " · ")
	local variant = RarityRevealRules.Variant(best.rarity, best.variant)
	engraveText = nil
	if variant then
		local text = (R.Variant :: any)[variant] or ""
		bestVariant.Text = text
		bestVariant.Visible = true
		local serial = best.serial
		if variant == "DiamondFrost" and typeof(serial) == "number" and serial == serial and serial >= 1 then
			engraveBase = text
			engraveText = Strings.Fill(R.Serial, { serial = math.floor(serial) })
		end
	else
		bestVariant.Visible = false
	end
	bestShout.Visible = plan.titleShout or best.secret == true or variant ~= nil
	bestShout.Text = if best.secret
		then R.Secret.Shout
		elseif variant then (R.VariantShout :: any)[variant]
		else (R.Shout :: any)[plan.rarity] or ""
	bestShout.TextColor3 = if plan.limited then K.Stitch else plan.color
	-- Boutons de la carte (mêmes règles que la révélation : rappel fourni = bouton principal).
	local callbacks = entry.callbacks
	local choice = RarityRevealRules.Buttons(best :: any, {
		Place = callbacks.onPlace ~= nil,
		Equip = callbacks.onEquip ~= nil,
		Bag = callbacks.onBag ~= nil,
	})
	primaryAction = choice.primary
	primaryButton.Visible = choice.primary ~= nil
	primaryButton.Text = if choice.primary then PRIMARY_TEXT[choice.primary] or "" else ""
	laterButton.Text = if choice.secondary == "Later" then R.Later else R.Continue
	fitSummary()
	summary.Visible = true
	if not Components.reducedMotion() then
		local pop = bestCard:FindFirstChild("Pop") :: UIScale?
		if pop == nil then
			pop = make("UIScale", { Name = "Pop", Scale = 1 }, bestCard) :: UIScale
		end
		(pop :: UIScale).Scale = 0.7
		tween(pop :: UIScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	-- Son, vibration, givre et rayon du meilleur gain (une fois pour tout le lot). Résumé seul (lot passé par l'arène,
	-- DEC-160 point 5) : l'arène et ses cartes les ont déjà donnés, on ne les rejoue pas ; le numéro gravé reste lisible.
	if entry.batch.summaryOnly == true then
		if engraveText then
			bestVariant.Text = `{engraveBase} · {engraveText}`
			engraveText = nil
		end
	else
		Feedback.PlayTone(plan.sound, plan.soundVolume, plan.soundPitch)
		local extra = plan.extraSound
		if extra then
			task.delay(0.25, Feedback.PlayTone, extra, plan.soundVolume * 0.8, 1)
		end
		local variantSound = plan.variantSound
		if variantSound then
			task.delay(0.15, Feedback.PlayTone, variantSound, plan.soundVolume, 1)
		end
		Feedback.PlayPulses(plan.haptic, 1)
		local frostLevel = ChestOpeningRules.BestFrost(results :: any)
		local frostPlan = if frostLevel > 0 then FrostScreen.Play(frostLevel, entry.options) else nil
		engraveFrom = os.clock() + (if frostPlan and frostPlan.engraveAt >= 0 then frostPlan.engraveAt else 0.4)
		engraveFor = if frostPlan then frostPlan.engrave else 0.6
		if engraveText then
			bestVariant.Text = engraveBase
		end
		-- Rayon au-dessus du joueur dès Légendaire (le grand rayon du diamant au-dessus de la station vient du serveur).
		local player = Players.LocalPlayer
		local bestRarity = ChestOpeningRules.BestRarity(results :: any)
		if player and RarityRevealRules.Rank(bestRarity) >= RarityRevealRules.LimitedRank then
			RarityBeam.Show(player, bestRarity, false)
		end
	end
	if gamepad() then
		GuiService.SelectedObject = if choice.primary then primaryButton else laterButton
	end
end

-- ===== Déroulé =====

-- Ferme les bandes et le résumé, rend la sélection ; renvoie l'ouverture qui était en cours (sans appeler de rappel).
local function teardown(): Current?
	local entry = current
	if entry == nil then
		return nil
	end
	current = nil
	againN = 0
	heartIndex = nil
	timing = nil
	inSummary = false
	primaryAction = nil
	engraveText = nil
	FrostScreen.Finish()
	if stepConnection then
		stepConnection:Disconnect()
		stepConnection = nil
	end
	if inputConnection then
		inputConnection:Disconnect()
		inputConnection = nil
	end
	veilGui.Enabled = false
	gui.Enabled = false
	summary.Visible = false
	noteLabel.Visible = false
	for _, strip in strips do
		resetStrip(strip)
	end
	for _, child in grid:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local selected = GuiService.SelectedObject
	if selected == nil or selected:IsDescendantOf(gui) then
		GuiService.SelectedObject = if previousSelection and previousSelection.Parent then previousSelection else nil
	end
	previousSelection = nil
	return entry
end

-- Fin des bandes : un seul coffre avec relais (onSingle) = les bandes se ferment et la révélation prend la suite ;
-- sinon le résumé.
local function endStrips()
	local entry = current
	if entry == nil or inSummary then
		return
	end
	local onSingle = entry.callbacks.onSingle
	if onSingle and ChestOpeningRules.AfterStrips(#entry.batch.results) == "Reveal" then
		teardown()
		task.spawn(onSingle)
		return
	end
	showSummary()
end

local function step()
	local entry = current
	local t0 = timing
	if entry == nil or t0 == nil then
		return
	end
	local now = os.clock()
	if inSummary then
		local text = engraveText
		if text and now >= engraveFrom then
			local share = if engraveFor <= 0 then 1 else (now - engraveFrom) / engraveFor
			local shown = ChestOpeningRules.Engrave(text, share)
			bestVariant.Text = `{engraveBase} · {shown}`
			if share >= 1 then
				engraveText = nil
			end
		end
		return
	end
	local t = now - startClock
	local crossed = 0
	local count = #entry.batch.results
	for index = 1, count do
		local strip = strips[index]
		if not strip.stopped then
			if not t0.scroll then
				-- Mouvements réduits : la bande apparaît, déjà arrêtée sur son objet, à son tour.
				if t >= strip.stopAt then
					strip.band.Visible = true
					stamp(index, false)
				end
			elseif t >= strip.stopAt then
				stamp(index, false)
			else
				local previous = strip.offset
				local offset = strip.from + ChestOpeningRules.StripOffset(t, strip.stopAt, strip.distance)
				crossed += ChestOpeningRules.Crossed(
					previous,
					offset,
					(layoutNow :: ChestOpeningRules.StripLayout).pitch
				)
				place(strip, offset)
			end
		end
	end
	if crossed > 0 and now - lastTick >= TICK_STEP then
		lastTick = now
		Feedback.PlayTone("ChestTick", 0.25, 1)
	end
	if t >= ChestOpeningRules.SummaryAt(t0, count) then
		endStrips()
	end
end

local function onInput(input: InputObject, processed: boolean)
	local entry = current
	if entry == nil then
		return
	end
	local key = input.KeyCode
	local back = key == Enum.KeyCode.ButtonB
		or key == Enum.KeyCode.Escape
		or (key == Enum.KeyCode.Backspace and not processed)
	local go = (key == Enum.KeyCode.Space or key == Enum.KeyCode.Return) and not processed
	if not inSummary then
		if back or go then
			ChestStrips.Skip()
		end
	elseif (back or go) and os.clock() - summaryShownAt >= PRIMARY_GUARD then
		-- Garde 0,4 s : les appuis qui passaient les coffres de l'arène (lot) ne ferment pas le résumé d'emblée.
		Feedback.Play("UiConfirm")
		ChestStrips.Close()
	end
end

function ChestStrips.Init(dependencies: Deps)
	deps = dependencies
	if built then
		return
	end
	local player = Players.LocalPlayer
	if not RunService:IsClient() or player == nil then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
end

function ChestStrips.SetPool(images: any)
	local clean: { [string]: { string } } = {}
	if typeof(images) == "table" then
		for rarity, list in images do
			if typeof(rarity) == "string" and typeof(list) == "table" then
				local ids: { string } = {}
				for _, id in list do
					if typeof(id) == "string" and id ~= "" then
						table.insert(ids, id)
					end
				end
				clean[rarity] = ids
			end
		end
	end
	pool = clean
end

function ChestStrips.Play(batch: Batch, callbacks: Callbacks?, options: ChestOpeningRules.Options?)
	if typeof(batch) ~= "table" or typeof(batch.results) ~= "table" or #batch.results == 0 then
		return
	end
	if not built then
		ChestStrips.Init(deps)
	end
	if not built or current ~= nil then
		return
	end
	local count = math.min(#batch.results, MAX_STRIPS)
	local results = table.move(batch.results, 1, count, 1, {})
	local o: ChestOpeningRules.Options = options or {}
	local note = if typeof(batch.note) == "string" and batch.note ~= "" then batch.note else nil
	current = {
		batch = {
			kind = batch.kind,
			odds = batch.odds,
			results = results,
			title = batch.title,
			note = note,
			summaryOnly = batch.summaryOnly == true,
		},
		callbacks = callbacks or {},
		options = o,
	}
	inSummary = false
	bestIndex = 0
	primaryAction = nil
	engraveText = nil
	againN = 0
	heartIndex = ChestOpeningRules.HeartbeatIndex(results :: any)
	summary.Visible = false
	veilGui.Enabled = true
	gui.Enabled = true
	local t = ChestOpeningRules.StripTiming(count, o)
	timing = t
	if batch.summaryOnly == true then
		-- DEC-160 point 5 : le lot a joué dans l'arène ; le résumé seul (pas de bandes, pas de « Passer »).
		startClock = os.clock()
		previousSelection = GuiService.SelectedObject
		if stepConnection == nil then
			stepConnection = RunService.RenderStepped:Connect(function()
				local ok, err = pcall(step)
				if not ok then
					warn(`[ChestStrips] {err}`)
					ChestStrips.Close()
				end
			end)
		end
		if inputConnection == nil then
			inputConnection = UserInputService.InputBegan:Connect(onInput)
		end
		showSummary()
		return
	end
	placeStrips(count, note ~= nil)
	local l = layoutNow :: ChestOpeningRules.StripLayout
	local random = Random.new()
	local half = (l.slots - 1) / 2
	for index = 1, count do
		local strip = strips[index]
		resetStrip(strip)
		local item = results[index]
		local cards = ChestOpeningRules.StripCards(batch.odds, item.rarity, random)
		strip.cards = cards.cards
		strip.win = cards.win
		strip.from = half * l.pitch -- la fenêtre est pleine dès le départ
		strip.distance = ChestOpeningRules.StopOffset(cards.win, l.pitch, l.cardW, random) - strip.from
		strip.stopAt = ChestOpeningRules.StopAt(t, index)
		strip.offset = strip.from
		strip.band.Visible = t.scroll -- la ligne garde sa place (la colonne ne saute pas)
		if t.scroll then
			place(strip, strip.from)
		else
			place(strip, strip.from + strip.distance)
		end
	end
	local heading = batch.title
	title.Text = if typeof(heading) == "string" and heading ~= ""
		then heading
		elseif count <= 1 then C.StripsTitleOne
		else Strings.Fill(C.StripsTitle, { n = count })
	noteLabel.Text = note or ""
	noteLabel.Visible = note ~= nil
	stripsPanel.Visible = true
	local device = RefonteKit.Device(deps.input)
	skipButton.Text = (C.SkipHint :: any)[device] or C.Skip
	skipButton.Visible = true
	startClock = os.clock()
	lastTick = 0
	previousSelection = GuiService.SelectedObject
	if gamepad() then
		GuiService.SelectedObject = skipButton
	end
	if stepConnection == nil then
		stepConnection = RunService.RenderStepped:Connect(function()
			local ok, err = pcall(step)
			if not ok then
				warn(`[ChestStrips] {err}`)
				ChestStrips.Close()
			end
		end)
	end
	if inputConnection == nil then
		inputConnection = UserInputService.InputBegan:Connect(onInput)
	end
end

-- « Passer » : directement au résumé (les bandes s'arrêtent sans leur son, le meilleur gain joue le sien au résumé).
function ChestStrips.Skip()
	local entry = current
	if entry == nil or inSummary or os.clock() - startClock < SKIP_GUARD then
		return
	end
	for index = 1, #entry.batch.results do
		stamp(index, true)
	end
	endStrips()
end

-- Bouton principal du meilleur gain : Poser maintenant / Équiper / Mettre dans le sac (sac plein : choix de la place).
function ChestStrips.Primary()
	local entry = current
	local action = primaryAction
	if entry == nil or action == nil or not inSummary or os.clock() - summaryShownAt < PRIMARY_GUARD then
		return
	end
	local callbacks = entry.callbacks
	local index = bestIndex
	local item = entry.batch.results[index]
	Feedback.Play("UiConfirm")
	if action == "Bag" then
		local maybeBag = callbacks.onBag
		if maybeBag == nil or item == nil then
			return
		end
		local onBag: (index: number, slot: number?) -> () = maybeBag
		if item.bagFull == true and GadgetBag.IsEnabled() then
			GuiService.SelectedObject = nil
			GadgetBag.PickSlot({
				id = item.id or item.name,
				name = item.name,
				icon = item.icon,
				image = item.image,
				rarity = item.rarity,
			}, function(slot: number)
				onBag(index, slot)
			end)
			ChestStrips.Close()
		else
			ChestStrips.Close()
			task.spawn(onBag, index, nil)
		end
		return
	end
	ChestStrips.Close()
	local callback = if action == "Place" then callbacks.onPlace elseif action == "Equip" then callbacks.onEquip else nil
	if callback then
		task.spawn(callback, index)
	end
end

-- « Ouvrir encore » (DEC-097 point 28.1) : ferme le résumé, puis demande le même coffre et le même nombre (borné par
-- la réserve). Le rappel du Lead repasse par les mêmes contrôles que le menu (UI/ChestPicker.Request).
function ChestStrips.Again()
	local entry = current
	local n = againN
	if entry == nil or not inSummary or n <= 0 or os.clock() - summaryShownAt < PRIMARY_GUARD then
		return
	end
	local callback = entry.callbacks.onAgain
	if callback == nil then
		return
	end
	Feedback.Play("UiConfirm")
	ChestStrips.Close()
	task.spawn(callback, n)
end

function ChestStrips.Close()
	local entry = teardown()
	if entry == nil then
		return
	end
	local callback = entry.callbacks.onClosed
	if callback then
		task.spawn(callback)
	end
end

function ChestStrips.IsOpen(): boolean
	return current ~= nil
end

return ChestStrips
