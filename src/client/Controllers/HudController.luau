--!strict
-- HudController : HUD minimal du prototype (solde, objectif et sa prime, état de la station, catalogue de construction avec prix — piste, téléski, bâtiments —, prix et longueur de la piste en direct, aides de commandes, messages, boutons tactiles). Propriétaire : lead-luau-developer.
--
-- Règles (skill game-ui-design, D6 PS5 d'abord ; docs/TechnicalArchitecture.md §7) :
-- - Tailles relatives (Scale) et texte borné (UITextSizeConstraint) ; zone sûre : ScreenInsets CoreUISafeInsets
--   + marge de 3 % (télévision). Lisible à 3 m : solde en grand, une seule ligne d'objectif.
-- - L'interface AFFICHE seulement : elle lit les attributs répliqués (Cents, CurrentObjective, StationOpen…) et
--   le statut de BuildController ; ses boutons émettent des intentions vers BuildController (sélection du
--   catalogue) ou sont liés aux actions de l'Input Action System (boutons tactiles, InputBinding.UIButton).
-- - Aucune validation d'autorité ici. Pas de chat dans le HUD.
-- - Manette : aucune navigation de sélection d'interface au prototype (les boutons ne sont pas
--   sélectionnables) ; le catalogue se parcourt avec la croix directionnelle gauche / droite (SelectPrev / SelectNext).
-- - Jalon 5 : ligne de station « ★★☆ · Réputation 52 · 32,00 €/min · 12 skieurs » (attributs Stars, Reputation,
--   IncomePerMinute, VisitorCount), message au gain d'une étoile et d'une décoration offerte, décorations
--   « Offert » au catalogue (GiftsPending), aide d'amélioration sur l'objet visé, bouton tactile « Améliorer ».
-- - Intégration UI/UX (docs/ui/HUD.md §3, GAME_FEEL.md §6) : retours d'action (UI/Feedback : prime, étoile, cadeau,
--   station ouverte, refus), contrastes de la charte (panneaux à 0,1, Givre #C9D6EA, Signal #FF9A93 / #FF6B6B),
--   ligne « il te manque 21,60 € · ~1 min » sous l'objectif (GuideRules.ObjectivePrice / MinutesToAfford),
--   « Vise le sol » seulement quand la pose en cours a besoin d'un point visé, touche tactile citée = texte du bouton.
-- - Phase 2 (écran Paramètres) : bouton engrenage en haut à droite (tactile et clavier-souris ; la manette passe
--   par la croix bas en exploration), lié à l'action OpenSettings (repli : MenuController.Toggle) ; échelle d'interface
--   (UIScale) = MenuController.GetUiScale() ; textes de la carte d'objectif lus dans Strings.Objective (repli
--   local si la clé manque) ; aide d'exploration « B : construire · P : paramètres ».
-- - Phase 3 (cinématiques, D12) : HUD masqué entre CinematicController.Started et Ended ; après l'arrivée du premier
--   lancement, message de bienvenue (le guide de prise en main est alors à l'écran).
-- - Phase 3 (écrans de l'ui-ux, docs/ui/PHASE3_UI.md §6 points 1, 2, 5, 10), chargés sous protection par
--   UiController.Load (absent ou en erreur : un avertissement, le HUD garde son comportement d'avant) :
--   UI/BuildCatalog monté dans la barre de construction (catalogue défilant, bulle d'aperçu ; l'ancien catalogue à
--   7 cases n'est construit qu'en repli) ; UI/StationPanel monté dans la zone sûre AVANT les UIScale (il reçoit le
--   sien) ; bouton tactile « Couleurs » (action Customize, visible si l'objet visé est recolorable ; repli
--   UiController.Customize) ; « Avancé » seulement pour la piste et le téléski ; aide d'exploration masquée pendant
--   la conduite de la dameuse (GroomerController.IsDriving), boutons tactiles aussi (l'écran de conduite a les siens) ;
--   « N : détails de la station » dans l'aide d'exploration quand le panneau est monté et la station ouverte.
-- - Phase 3, histoire (docs/ui/PHASE3_UI_HISTOIRE.md §7 point 5) : UI/StoryHud (ligne de mission sous le solde,
--   révélation des trouvailles) monté juste après StationPanel, AVANT la boucle des UIScale ; en échec, ses cadres
--   partiels « StoryLine » et « StoryFind » sont détruits et le HUD continue sans eux.
-- - Refonte (étape B4, docs/ui/REFONTE_UI.md §3 et §15.2 point 4) : quand UiController a monté UI/Refonte (HUD à
--   icônes, RefonteMounted), l'ancien panneau du solde (avec la carte d'objectif), la ligne du guide (hors
--   construction), l'aide d'exploration et l'engrenage sont cachés (le nouveau HUD les remplace ; Paramètres : icône
--   de la colonne, croix bas, P) ; le message d'une ligne passe au centre, sous la planche « Réveil de la station » ;
--   le panneau de la station n'apparaît qu'en construction ou par l'onglet « Tableau » de Ma station
--   (UiController.BoardChanged), à gauche de la colonne des boosts. Le bouton tactile « Construire » est caché tant
--   que la construction est bloquée (Réveil, dameuse).
-- - B6, partie 4 (menu « Construire » encadré) : pendant une pose de décor ouverte par le plateau (Status.guided), la
--   barre de construction et la ligne du guide sont cachées ; le bandeau de UI/BuildTray (GuidedBuildController) les
--   remplace. Les boutons tactiles de construction restent.
-- - Retour du Studio Director (2026-12-07, refonte montée) : ligne de mission de l'histoire (StoryHud) cachée (le
--   journal la garde), pas de message de bienvenue « Suis le guide » ni « Objectif atteint » de l'ancienne carte,
--   aide de bascule du panneau de la station retirée (deps.showToggleHint : N ouvre désormais « Ma station »).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local DomainRules = require(Utilities:WaitForChild("DomainRules"))
local Economy = require(Config:WaitForChild("Economy"))
local EconomyRules = require(Utilities:WaitForChild("EconomyRules"))
local GuideRules = require(Utilities:WaitForChild("GuideRules"))
local Format = require(Utilities:WaitForChild("Format"))
local NewStartEconomy = require(Utilities:WaitForChild("NewStartEconomy"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local InputActions = require(Config:WaitForChild("InputActions"))
local Limits = require(Config:WaitForChild("Limits"))
local TrackModels = require(Utilities:WaitForChild("TrackModels"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local MultDisplayRules = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("MultDisplayRules"))
local Notices = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Notices"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local StoryController = require(script.Parent:WaitForChild("StoryController"))
local UiController = require(script.Parent:WaitForChild("UiController"))

local ATTR = ClientContract.PlayerAttributes
local BLOCKS_POINTER = "MET_BlocksPointer" -- attribut : la souris au-dessus de cet élément ne pose rien

-- Charte docs/ui/STYLE_GUIDE.md §2 : Nuit (panneaux à transparence 0,1), Neige, Givre (texte secondaire),
-- Signal (#FF9A93 pour le texte, #FF6B6B pour les contours).
local COLORS = table.freeze({
	Panel = Color3.fromHex("1B2A4E"),
	Text = Color3.fromHex("F4F7FB"),
	Muted = Color3.fromHex("C9D6EA"),
	Warm = Color3.fromHex("FFB65C"),
	Success = Color3.fromRGB(90, 210, 120),
	Error = Color3.fromHex("FF9A93"),
	ErrorStroke = Color3.fromHex("FF6B6B"),
	Info = Color3.fromHex("CFE0F5"),
})
local PANEL_TRANSPARENCY = 0.1

-- Carte d'objectif (docs/ui/HUD.md §3 point 1) : « il te manque 21,60 € · ~1 min », « prêt ! ». Textes de
-- UI/Strings.Objective (ui-ux) ; repli local si la table ou une clé manque (même forme).
local OBJECTIVE_FALLBACK: { [string]: string } = table.freeze({
	Missing = "il te manque ",
	Ready = "prêt !",
	MinutesPrefix = "~",
	MinutesSuffix = " min",
	Gift = "cadeau :", -- phase 3 : objectif à récompense objet (Strings.Objective.Gift si l'ui-ux l'ajoute)
})

local function objectiveText(key: string): string
	local source = (Strings :: any).Objective
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else OBJECTIVE_FALLBACK[key]
end

-- Libellé de l'aide d'exploration pour OpenSettings (Strings.Actions.OpenSettings si l'ui-ux l'ajoute).
local function openSettingsLabel(): string
	local value = (Strings.Actions :: any).OpenSettings
	return if typeof(value) == "string" then value else "paramètres"
end

-- Libellé de l'aide d'exploration pour ToggleStationPanel (Strings.Actions.StationPanel).
local function stationPanelLabel(): string
	local value = (Strings.Actions :: any).StationPanel
	return if typeof(value) == "string" then value else "détails de la station"
end

local TOAST_SECONDS = 3.5
-- Refonte : places dans la zone sûre (fractions), sous la planche, le prochain achat et le message de RefonteHud
-- (référence 1280 × 720 : jusqu'à ≈ 176 px du haut) et à gauche de la colonne des boosts (≈ 112 px du bord droit).
local REFONTE_TOAST_Y = 0.36
local REFONTE_BOARD_POSITION = UDim2.fromScale(0.65, 0.14) -- sous la planche, hors du badge de niveau (ui-ux 2026-12-07)
local SLOPE_MIN_COST = EconomyRules.SlopeCost(Economy.Slope.MinLength) -- piste la plus courte (55,00 €)
local DELTA_SECONDS = 2.5

local HudController = {}

local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local refs: { [string]: GuiObject } = {}
local catalogButtons: { [string]: TextButton } = {}
local catalogMounted = false -- UI/BuildCatalog monté (sinon : ancien catalogue à 7 cases)
local stationPanelMounted = false -- UI/StationPanel monté
local refonteLayout = false -- UI/Refonte monté : ancien solde, objectif, guide, aide et engrenage cachés
local touchButtons: { [string]: TextButton } = {}
local toastToken = 0
local deltaToken = 0
local lastCents: number? = nil
local lastCompleted: number? = nil
local lastStars: number? = nil
local lastGifts: number? = nil
-- Guide : la station s'est-elle ouverte pendant la session (message final pendant OPENED_SECONDS) ?
local OPENED_SECONDS = 10
local sawClosed = false
local openedUntil = 0
local GUIDE_NUMBERS: Strings.GuideNumbers = {
	slopeMin = Economy.Slope.MinLength,
	slopeMax = Economy.Slope.MaxLength,
	liftMin = Economy.Lift.MinLength,
	liftMax = Economy.Lift.MaxLength,
	reach = Economy.Slope.StationReach,
}

-- ===== Fabrication =====

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function corner(parent: Instance, scale: number?)
	make("UICorner", { CornerRadius = UDim.new(scale or 0.12, 0) }, parent)
end

local function textLabel(name: string, parent: Instance, props: { [string]: any }, maxSize: number): TextLabel
	local label = make("TextLabel", {
		Name = name,
		BackgroundTransparency = 1,
		TextColor3 = COLORS.Text,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, parent) :: TextLabel
	for key, value in props do
		(label :: any)[key] = value
	end
	make("UITextSizeConstraint", { MinTextSize = 14, MaxTextSize = maxSize }, label)
	return label
end

local function panel(name: string, parent: Instance, props: { [string]: any }): Frame
	local frame = make("Frame", {
		Name = name,
		BackgroundColor3 = COLORS.Panel,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
	}, parent) :: Frame
	for key, value in props do
		(frame :: any)[key] = value
	end
	corner(frame)
	frame:SetAttribute(BLOCKS_POINTER, true)
	return frame
end

local function buildWallet(root: Frame)
	local wallet = panel("Wallet", root, {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromScale(0, 0),
		Size = UDim2.fromScale(0.34, 0.25),
	})
	make("UIPadding", {
		PaddingLeft = UDim.new(0.04, 0),
		PaddingRight = UDim.new(0.04, 0),
		PaddingTop = UDim.new(0.06, 0),
		PaddingBottom = UDim.new(0.06, 0),
	}, wallet)
	refs.Balance = textLabel("Balance", wallet, { Size = UDim2.fromScale(0.7, 0.32) }, 60)
	refs.Delta = textLabel("Delta", wallet, {
		Position = UDim2.fromScale(0.7, 0.05),
		Size = UDim2.fromScale(0.3, 0.22),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTransparency = 1,
	}, 32)
	refs.Objective = textLabel("Objective", wallet, {
		Position = UDim2.fromScale(0, 0.34),
		Size = UDim2.fromScale(1, 0.2),
		Font = Enum.Font.Gotham,
	}, 28)
	refs.ObjectiveNeed = textLabel("ObjectiveNeed", wallet, {
		Position = UDim2.fromScale(0, 0.55),
		Size = UDim2.fromScale(1, 0.13),
		Font = Enum.Font.GothamMedium,
		TextColor3 = COLORS.Warm,
	}, 22)
	refs.StationState = textLabel("StationState", wallet, {
		Position = UDim2.fromScale(0, 0.7),
		Size = UDim2.fromScale(1, 0.13),
		Font = Enum.Font.Gotham,
		TextColor3 = COLORS.Muted,
	}, 22)
	refs.StationLine = textLabel("StationLine", wallet, {
		Position = UDim2.fromScale(0, 0.85),
		Size = UDim2.fromScale(1, 0.15),
		Font = Enum.Font.GothamMedium,
		TextColor3 = COLORS.Warm,
	}, 22)
end

local function buildToast(root: Frame)
	local toast = panel("Toast", root, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0.42, 0.075),
		Visible = false,
	})
	refs.Toast = toast
	refs.ToastText = textLabel("Text", toast, {
		Position = UDim2.fromScale(0.04, 0.12),
		Size = UDim2.fromScale(0.92, 0.76),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 34)
end

local function buildCatalog(bar: Frame)
	local catalog = make("Frame", {
		Name = "Catalog",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 0.22),
		Size = UDim2.fromScale(1, 0.5),
	}, bar) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.012, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, catalog)
	for order, kind in BuildController.Entries do
		local spec = Buildings.Specs[kind]
		local price = if kind == "Slope"
			then Strings.Track.PriceFrom .. Format.Money(SLOPE_MIN_COST)
			elseif kind == "Lift" then Format.Money(Economy.Lift.Cost)
			else Format.Money(spec.cost)
		local button = make("TextButton", {
			Name = kind,
			LayoutOrder = order,
			Text = "",
			AutoButtonColor = true,
			Selectable = false,
			BackgroundColor3 = COLORS.Panel,
			BackgroundTransparency = PANEL_TRANSPARENCY,
			Size = UDim2.fromScale(0.135, 0.95),
		}, catalog) :: TextButton
		button:SetAttribute(BLOCKS_POINTER, true)
		corner(button)
		make("UIStroke", {
			Name = "Selection",
			Color = COLORS.Warm,
			Thickness = 3,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Enabled = false,
		}, button)
		textLabel("Name", button, {
			Position = UDim2.fromScale(0.05, 0.08),
			Size = UDim2.fromScale(0.9, 0.48),
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = BuildController.DisplayName(kind),
		}, 26)
		textLabel("Price", button, {
			Position = UDim2.fromScale(0.05, 0.58),
			Size = UDim2.fromScale(0.9, 0.36),
			TextXAlignment = Enum.TextXAlignment.Center,
			Font = Enum.Font.Gotham,
			Text = price,
		}, 24)
		button.Activated:Connect(function()
			BuildController.SelectKind(kind)
		end)
		catalogButtons[kind] = button
	end
end

local function buildBuildBar(root: Frame)
	local bar = panel("BuildBar", root, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.78, 0.24),
		Visible = false,
	})
	refs.BuildBar = bar
	refs.BuildStatus = textLabel("Status", bar, {
		Position = UDim2.fromScale(0.03, 0.03),
		Size = UDim2.fromScale(0.94, 0.17),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 30)
	-- Phase 3 (§6 point 1) : catalogue défilant de l'ui-ux ; l'ancien catalogue seulement en repli.
	local catalog = UiController.Load("BuildCatalog", { "Mount" })
	if catalog then
		local ok, err = pcall(catalog.Mount, bar, { build = BuildController, input = InputController })
		if ok then
			catalogMounted = true
		else
			warn(`[Hud] BuildCatalog.Mount : {err}`)
			local partial = bar:FindFirstChild("CatalogScroll")
			if partial then
				partial:Destroy()
			end
		end
	end
	if not catalogMounted then
		buildCatalog(bar)
	end
	refs.BuildHints = textLabel("Hints", bar, {
		Position = UDim2.fromScale(0.03, 0.75),
		Size = UDim2.fromScale(0.94, 0.22),
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.Gotham,
		TextColor3 = COLORS.Muted,
	}, 22)
end

-- Guide de prise en main (§8 sexies) : une ligne en bas de l'écran (au-dessus de la barre de construction en
-- mode construction), icône du bouton de manette à gauche, texte de l'étape ou du refus. Jamais la couleur seule :
-- un refus commence par « Impossible : » et le contour change de couleur.
local function buildGuide(root: Frame)
	local guide = panel("Guide", root, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.72, 0.075),
		Visible = false,
	})
	guide:SetAttribute(BLOCKS_POINTER, false) -- simple texte : un clic à travers le guide pose quand même
	refs.Guide = guide
	make("UIStroke", {
		Name = "Tone",
		Color = COLORS.Warm,
		Thickness = 3,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, guide)
	local icon = make("ImageLabel", {
		Name = "KeyIcon",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0.012, 0.5),
		Size = UDim2.fromScale(0.75, 0.75),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, guide) :: ImageLabel
	refs.GuideIcon = icon
	refs.GuideText = textLabel("Text", guide, {
		Position = UDim2.fromScale(0.07, 0.14),
		Size = UDim2.fromScale(0.91, 0.72),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 34)
end

-- Réticule au centre de l'écran (manette et tactile : la visée est le centre de l'écran).
local function buildReticle(root: Frame)
	local reticle = make("Frame", {
		Name = "Reticle",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.028, 0.028),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		Visible = false,
	}, root) :: Frame
	corner(reticle, 0.5)
	make("UIStroke", { Color = COLORS.Text, Thickness = 3, Transparency = 0.1 }, reticle)
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.22, 0.22),
		BackgroundColor3 = COLORS.Warm,
		BorderSizePixel = 0,
	}, reticle)
	corner(dot, 0.5)
	refs.Reticle = reticle
end

local function buildExploreHint(root: Frame)
	local hint = panel("ExploreHint", root, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.42, 0.06),
		Visible = false,
	})
	refs.ExploreHint = hint
	refs.ExploreHintText = textLabel("Text", hint, {
		Position = UDim2.fromScale(0.05, 0.15),
		Size = UDim2.fromScale(0.9, 0.7),
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 28)
end

-- Boutons tactiles (visibles seulement sur un appareil tactile), liés aux actions de l'Input Action System.
-- Repli si la liaison UIButton est refusée : clic -> BuildController.Trigger (même effet que l'action).
local function buildTouchButtons(root: Frame)
	local column = make("Frame", {
		Name = "TouchButtons",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.45),
		Size = UDim2.fromScale(0.13, 0.62),
		Visible = false,
	}, root) :: Frame
	refs.TouchButtons = column
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0.015, 0),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, column)
	local names: { InputActions.ActionName } = {
		"ToggleBuild",
		"Confirm",
		"RotateLeft",
		"RotateRight",
		"SelectPrev",
		"SelectNext",
		"Remove",
		"Upgrade",
		"Customize", -- phase 3 : nuancier de l'objet visé (visible si recolorable)
		"ToggleAdvanced",
		"Cancel",
	}
	for order, name in names do
		local button = make("TextButton", {
			Name = name,
			LayoutOrder = order,
			Text = "",
			Selectable = false,
			BackgroundColor3 = COLORS.Panel,
			BackgroundTransparency = PANEL_TRANSPARENCY,
			Size = UDim2.fromScale(1, 0.09),
		}, column) :: TextButton
		button:SetAttribute(BLOCKS_POINTER, true)
		corner(button, 0.2)
		make("UISizeConstraint", { MinSize = Vector2.new(64, 44) }, button)
		textLabel("Label", button, {
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = (Strings.Touch :: any)[name] or name,
		}, 28)
		if not InputController.BindUIButton(name, button) then
			button.Activated:Connect(function()
				if name == "Customize" then
					UiController.Customize()
				else
					BuildController.Trigger(name)
				end
			end)
		end
		touchButtons[name] = button
	end
end

-- Bouton engrenage (écran Paramètres) en haut à droite : icône dessinée en Frames (aucune image importée, aucun
-- glyphe de police). Visible sur tactile et clavier-souris une fois le profil chargé (manette : croix bas, les
-- boutons du HUD ne sont pas sélectionnables). Lié à OpenSettings ; repli : MenuController.Toggle.
local function buildSettingsButton(root: Frame)
	local button = make("TextButton", {
		Name = "SettingsButton",
		Text = "",
		Selectable = false,
		AutoButtonColor = true,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.05, 0.05),
		BackgroundColor3 = COLORS.Panel,
		BackgroundTransparency = PANEL_TRANSPARENCY,
		BorderSizePixel = 0,
		Visible = false,
	}, root) :: TextButton
	button:SetAttribute(BLOCKS_POINTER, true)
	corner(button, 0.5)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, button)
	make("UISizeConstraint", { MinSize = Vector2.new(44, 44) }, button)
	-- Engrenage : 4 barres croisées (8 dents), un disque, un moyeu de la couleur du panneau.
	for index = 0, 3 do
		local tooth = make("Frame", {
			Name = `Tooth{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.7, 0.16),
			Rotation = index * 45,
			BackgroundColor3 = COLORS.Text,
			BorderSizePixel = 0,
			Active = false,
		}, button)
		corner(tooth, 0.2)
	end
	local disc = make("Frame", {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.48, 0.48),
		BackgroundColor3 = COLORS.Text,
		BorderSizePixel = 0,
		Active = false,
	}, button)
	corner(disc, 0.5)
	local hub = make("Frame", {
		Name = "Hub",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.45, 0.45),
		BackgroundColor3 = COLORS.Panel,
		BorderSizePixel = 0,
		Active = false,
	}, disc)
	corner(hub, 0.5)
	if not InputController.BindUIButton("OpenSettings", button) then
		button.Activated:Connect(function()
			MenuController.Toggle()
		end)
	end
	refs.SettingsButton = button
end

-- ===== Rafraîchissement =====

local function setText(name: string, text: string, color: Color3?)
	local label = refs[name] :: TextLabel?
	if label then
		label.Text = text
		if color then
			label.TextColor3 = color
		end
	end
end

local function toneColor(tone: string): Color3
	return if tone == "success" then COLORS.Success elseif tone == "error" then COLORS.Error else COLORS.Info
end

-- Refonte montée : un seul message d'une ligne à l'écran, celui de la file unique (UI/Notices, sous la carte visible) ;
-- sans `options`, c'est la réponse à une action du joueur (affichée sur-le-champ). Sinon : ancien message du HUD.
local function showToast(text: string, tone: string, options: Notices.ToastOptions?)
	if refonteLayout then
		local noticeTone: Notices.Tone = if tone == "error"
			then "error"
			elseif tone == "success" then "success"
			else "info"
		local chosen: Notices.ToastOptions = options or { immediate = true }
		chosen.tone = noticeTone
		Notices.Toast(text, chosen)
		return
	end
	toastToken += 1
	local token = toastToken
	local toast = refs.Toast
	setText("ToastText", text, toneColor(tone))
	if toast then
		toast.Visible = true
	end
	task.delay(TOAST_SECONDS, function()
		if toastToken == token and toast then
			toast.Visible = false
		end
	end)
end

local function showDelta(delta: number)
	deltaToken += 1
	local token = deltaToken
	local label = refs.Delta :: TextLabel?
	if label == nil then
		return
	end
	label.Text = (if delta > 0 then "+" else "") .. Format.Money(delta)
	label.TextColor3 = if delta > 0 then COLORS.Success else COLORS.Error
	label.TextTransparency = 0
	task.delay(DELTA_SECONDS, function()
		if deltaToken == token then
			label.TextTransparency = 1
		end
	end)
end

local function numberAttribute(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

-- DEC-172 lot 5 (point 2) : revenu par minute AFFICHÉ = IncomePerMinute (avant le bonus, ClientContract) × MultFactor
-- (MultDisplayRules.Scaled, comme UI/RefonteView.Income). Drapeau éteint : attribut absent, valeur inchangée.
local function incomePerMinute(): number
	local scaled = MultDisplayRules.Scaled(numberAttribute(ATTR.IncomePerMinute), player:GetAttribute(ATTR.MultFactor))
	return if typeof(scaled) == "number" and scaled == scaled then scaled else 0
end

-- Ligne sous l'objectif : ce qui manque pour l'acheter et le temps estimé au revenu actuel (€/min des clients),
-- ou « prêt ! » quand le solde suffit. Vide si l'objectif ne s'achète pas (réputation, chocolats, skieurs).
local function refreshObjectiveNeed()
	local objective = EconomyRules.GetObjective(player:GetAttribute(ATTR.CurrentObjective))
	local cents = player:GetAttribute(ATTR.Cents)
	local status = BuildController.GetStatus()
	local loaded = status.ready and player:GetAttribute(ATTR.DataState) == "Loaded"
	local price = if objective
			and loaded
			and typeof(cents) == "number"
		then GuideRules.ObjectivePrice(objective, { slopeCount = status.slopeCount, liftCount = status.liftCount })
		else nil
	if price == nil or typeof(cents) ~= "number" or price <= 0 then
		setText("ObjectiveNeed", "")
		return
	end
	local missing = price - cents
	if missing <= 0 then
		setText("ObjectiveNeed", objectiveText("Ready"), COLORS.Success)
		return
	end
	local text = objectiveText("Missing") .. Format.Money(missing)
	local minutes = GuideRules.MinutesToAfford(missing, incomePerMinute())
	if minutes then
		text ..= `  ·  {objectiveText("MinutesPrefix")}{minutes}{objectiveText("MinutesSuffix")}`
	end
	setText("ObjectiveNeed", text, COLORS.Warm)
end

local function refreshWallet()
	local cents = player:GetAttribute(ATTR.Cents)
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	if not loaded or typeof(cents) ~= "number" then
		setText("Balance", Strings.Hud.Loading, COLORS.Muted)
	else
		setText("Balance", Format.Money(cents), COLORS.Text)
		if lastCents ~= nil and cents ~= lastCents then
			showDelta(cents - lastCents)
		end
		lastCents = cents
	end
	local current = player:GetAttribute(ATTR.CurrentObjective)
	-- Nouveau début, lot 4 (DEC-143) : prime affichée = prime versée (café 1 500 € drapeau allumé ; éteint : Config).
	local objective = NewStartEconomy.DisplayObjective(current, NewStartLayout.IsOn())
	if objective and objective.gift ~= nil and objective.reward == 0 then
		-- Phase 3 : récompense OBJET (repère offert, aucun argent) : « (cadeau : Arche d'accueil) ».
		local giftSpec = Buildings.Specs[objective.gift]
		setText(
			"Objective",
			`{Strings.Hud.ObjectivePrefix}{objective.text} ({objectiveText("Gift")} {if giftSpec
				then giftSpec.displayName
				else objective.gift})`
		)
	elseif objective then
		setText(
			"Objective",
			`{Strings.Hud.ObjectivePrefix}{objective.text} ({Strings.Hud.ObjectiveReward} {Format.Money(
				objective.reward
			)})`
		)
	elseif current == "" then
		setText("Objective", Strings.Hud.ObjectivesDone)
	else
		setText("Objective", "")
	end
	local completed = player:GetAttribute(ATTR.ObjectivesCompleted)
	if typeof(completed) == "number" then
		-- Refonte : la carte d'objectif est cachée, son message « Objectif atteint » le serait aussi.
		if lastCompleted ~= nil and completed > lastCompleted and not refonteLayout then
			showToast(Strings.Hud.ObjectiveReached, "success")
			Feedback.Play("ObjectiveReward", { gui = refs.Wallet })
		end
		lastCompleted = completed
	end
	local open = player:GetAttribute(ATTR.StationOpen) == true
	setText(
		"StationState",
		if open then Strings.Hud.StationOpen else Strings.Hud.StationClosed,
		if open then COLORS.Success else COLORS.Muted
	)
	refreshObjectiveNeed()
end

-- Jalon 5 : étoiles, réputation, revenu par minute (simulée), skieurs présents ; messages de palier et de cadeau.
local function refreshStation()
	local stars = numberAttribute(ATTR.Stars)
	local starText = ""
	for index = 1, #Economy.Reputation.Stars do
		starText ..= if index <= stars then Strings.Visitors.StarOn else Strings.Visitors.StarOff
	end
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	setText(
		"StationLine",
		if loaded
			then Strings.StationLine(
				starText,
				numberAttribute(ATTR.Reputation),
				Format.Money(incomePerMinute()),
				numberAttribute(ATTR.VisitorCount)
			)
			else ""
	)
	if lastStars ~= nil and stars > lastStars then
		showToast(Strings.StarReached(stars), "success", { key = "Star", priority = Notices.Priority.Star })
		Feedback.Play("Star", { gui = refs.StationLine })
	end
	lastStars = if loaded then stars else nil
	local gifts = numberAttribute(ATTR.GiftsPending)
	if lastGifts ~= nil and gifts > lastGifts then
		if refonteLayout then
			showToast(Strings.Visitors.GiftReceived, "success", { key = "Gift", priority = Notices.Priority.Progress })
		else
			task.delay(TOAST_SECONDS, showToast, Strings.Visitors.GiftReceived, "success")
		end
		task.delay(TOAST_SECONDS, Feedback.Play, "Gift", { gui = refs.StationLine })
	end
	lastGifts = if loaded then gifts else nil
	refreshObjectiveNeed() -- le revenu par minute change l'estimation
end

local function buildHints(device: InputController.Device, status: BuildController.Status): string
	if device == "Touch" then
		return "Vise avec le centre de l'écran"
	end
	local category = status.category
	local function key(name: InputActions.ActionName): string
		return InputController.GetLabel(name, device)
	end
	local modeHint = `{key("ToggleAdvanced")} : {if status.advanced
		then Strings.Guide.SimpleAction
		else Strings.Guide.AdvancedAction}`
	local first: { string }
	if category == "Slope" and not status.advanced then
		first = {
			`{key("Confirm")} : {Strings.Actions.Confirm}`,
			`{key("RotateLeft")} : {Strings.Actions.UndoPoint}`,
			`{key("RotateRight")} : {if status.routeReady
				then Strings.Actions.ValidateTrace
				else Strings.Guide.SuggestedAction}`,
			modeHint,
		}
	elseif category == "Slope" then
		first = {
			`{key("Confirm")} : {Strings.Actions.AddPoint}`,
			`{key("RotateLeft")} : {Strings.Actions.UndoPoint}`,
			`{key("RotateRight")} : {Strings.Actions.ValidateTrace}`,
			modeHint,
		}
	elseif category == "Lift" and status.liftSuggested then
		first = {
			`{key("Confirm")} / {key("RotateRight")} : {Strings.Actions.Confirm}`,
			modeHint,
		}
	elseif category == "Lift" then
		first = {
			`{key("Confirm")} : {Strings.Actions.PlaceStation}`,
			`{key("RotateLeft")} : {Strings.Actions.UndoStation}`,
			modeHint,
		}
	else
		first = {
			`{key("Confirm")} : {Strings.Actions.Confirm}`,
			`{key("RotateLeft")}/{key("RotateRight")} : {Strings.Actions.Rotate}`,
		}
	end
	local parts = table.clone(first)
	for _, part in
		{
			`{InputController.GetPairLabel("SelectPrev", "SelectNext", device)} : {Strings.Actions.Select}`,
			`{key("Remove")} : {Strings.Actions.RemoveHold}`,
			`{key("Upgrade")} : {Strings.Visitors.UpgradeAction}`,
			`{key("Cancel")} : {Strings.Actions.Cancel}`,
			`{key("CameraPan")} : {Strings.Actions.Pan}`,
			`{key("CameraZoom")} : {Strings.Actions.Zoom}`,
		}
	do
		table.insert(parts, part)
	end
	return table.concat(parts, "  ·  ")
end

-- Nom du bouton d'une action pour l'appareil actif (tactile : texte RÉELLEMENT affiché sur le bouton, qui change
-- selon le contexte : « Conseillé », « Valider », « Retirer »… ; HUD.md §3 point 9).
local function guideKey(name: InputActions.ActionName, device: InputController.Device): string
	if device == "Touch" then
		local button = touchButtons[name]
		local label = if button then button:FindFirstChild("Label") else nil
		if label and label:IsA("TextLabel") and label.Text ~= "" then
			return label.Text
		end
		return (Strings.Touch :: any)[name] or name
	end
	return InputController.GetLabel(name, device)
end

-- Action dont l'icône de manette illustre l'étape (bouton à presser).
local GUIDE_ICON_ACTION: { [string]: InputActions.ActionName } = {
	OpenBuild = "ToggleBuild",
	SelectSlope = "SelectNext",
	SlopeStart = "Confirm",
	SlopeFinish = "Confirm",
	SlopePoints = "Confirm",
	SlopeValidate = "RotateRight",
	SelectLift = "SelectNext",
	LiftSuggested = "Confirm",
	LiftBottom = "Confirm",
	LiftTop = "Confirm",
}

-- Ligne du guide de prise en main ; renvoie true si elle est visible.
local function refreshGuide(status: BuildController.Status, device: InputController.Device): boolean
	local guide = refs.Guide
	if guide == nil then
		return false
	end
	local loaded = status.ready and player:GetAttribute(ATTR.DataState) == "Loaded"
	local open = player:GetAttribute(ATTR.StationOpen) == true
	if loaded and not open and (status.slopeCount == 0 or status.liftCount == 0) then
		sawClosed = true -- station incomplète vue pendant la session : son ouverture sera saluée
	end
	local track = status.track
	local view = GuideRules.View({
		loaded = loaded,
		open = open,
		justOpened = os.clock() < openedUntil,
		mode = status.mode,
		category = status.category,
		advanced = status.advanced,
		slopeCount = status.slopeCount,
		liftCount = status.liftCount,
		tracePoints = if track and track.category == "Slope" then track.placedPoints else 0,
		traceReady = track ~= nil and track.category == "Slope" and track.ready,
		traceReason = if track and track.category == "Slope" then track.readyReason else nil,
		liftSuggested = status.liftSuggested,
		liftBottomPlaced = track ~= nil and track.category == "Lift" and track.placedPoints > 0,
		hasTarget = status.hasTarget,
		valid = status.valid,
		reason = status.reason,
		pending = status.pending,
	})
	-- B6, partie 4 : pose de décor guidée (menu « Construire ») : le bandeau de UI/BuildTray remplace la ligne du guide.
	if view.step == "Hidden" or (refonteLayout and status.mode ~= "Build") or status.guided then
		guide.Visible = false
		return false
	end
	local keys: Strings.GuideKeys = {
		toggle = guideKey("ToggleBuild", device),
		select = guideKey("SelectNext", device),
		confirm = guideKey("Confirm", device),
		validate = guideKey("RotateRight", device),
		undo = guideKey("RotateLeft", device),
		cancel = guideKey("Cancel", device),
	}
	local text: string, tone: Color3
	if view.refusal then
		text = Strings.Guide.RefusedPrefix
			.. Strings.GuideRefusal(view.refusalCategory or "", view.refusal, keys, GUIDE_NUMBERS)
		tone = COLORS.ErrorStroke
	else
		text = Strings.GuideStep(view.step, keys, status.advanced)
		tone = if view.step == "Opened" then COLORS.Success else COLORS.Warm
	end
	setText("GuideText", text, if view.refusal then COLORS.Error else COLORS.Text)
	local stroke = guide:FindFirstChild("Tone") :: UIStroke?
	if stroke then
		stroke.Color = tone
	end
	-- Icône du bouton (manette seulement ; texte du bouton conservé dans la phrase).
	local icon = refs.GuideIcon :: ImageLabel?
	if icon then
		local action = GUIDE_ICON_ACTION[view.step]
		local image = if device == "Gamepad"
				and action
				and not view.refusal
			then InputController.GetKeyImage(action)
			else nil
		icon.Image = image or ""
		icon.Visible = image ~= nil
	end
	-- En construction : au-dessus de la barre de construction ; sinon en bas de l'écran.
	guide.Position = if status.mode == "Build" then UDim2.fromScale(0.5, 0.745) else UDim2.fromScale(0.5, 1)
	guide.Visible = true
	return true
end

local function refreshBuild()
	local status = BuildController.GetStatus()
	local device = InputController.GetDevice()
	-- B6, partie 4 : pose de décor guidée : barre de construction cachée (bandeau de UI/BuildTray à la place).
	local building = status.ready and status.mode == "Build" and not status.guided
	local bar = refs.BuildBar
	if bar then
		bar.Visible = building
	end
	-- Libellés tactiles d'abord : la ligne du guide cite le texte réellement affiché sur les boutons.
	local driving = GroomerController.IsDriving()
	local touchColumn = refs.TouchButtons
	if touchColumn then
		-- Conduite de la dameuse : l'écran de conduite (UI/GroomerScreen) a ses propres boutons.
		touchColumn.Visible = status.ready and device == "Touch" and not driving
	end
	-- DEC-166 : bouton « Couleurs » caché quand Config/Features.BuildingColors est éteint (ColorsOffered lit le drapeau).
	local recolorable = status.hoverKind ~= nil and CustomizeRules.ColorsOffered(status.hoverKind)
	for name, button in touchButtons do
		if name == "ToggleBuild" then
			button.Visible = status.mode == "Explore" and not status.blocked
		elseif name == "Customize" then
			button.Visible = status.mode == "Build" and recolorable
		elseif name == "ToggleAdvanced" then
			-- Mode simple / avancé : piste et téléski seulement (rien à basculer pour un bâtiment).
			button.Visible = status.mode == "Build" and status.category ~= "Building"
		else
			button.Visible = status.mode == "Build"
		end
	end
	-- L1 / R1 changent de sens selon l'entrée (pivoter / retirer, valider / reprendre).
	local function touchLabel(name: string): TextLabel?
		local button = touchButtons[name]
		local label = if button then button:FindFirstChild("Label") else nil
		return if label and label:IsA("TextLabel") then label else nil
	end
	local leftLabel, rightLabel = touchLabel("RotateLeft"), touchLabel("RotateRight")
	if leftLabel then
		leftLabel.Text = if status.category == "Slope"
			then Strings.Track.TouchUndoPoint
			elseif status.category == "Lift" then Strings.Track.TouchUndoStation
			else Strings.Touch.RotateLeft
	end
	if rightLabel then
		rightLabel.Text = if status.category == "Slope" and (status.advanced or status.routeReady)
			then Strings.Track.TouchValidate
			elseif status.category == "Slope" or status.liftSuggested then Strings.Track.TouchSuggested
			else Strings.Touch.RotateRight
	end
	local guideVisible = refreshGuide(status, device)
	refreshObjectiveNeed()
	local reticle = refs.Reticle
	if reticle then
		reticle.Visible = building and device ~= "KeyboardMouse" and not status.liftSuggested
	end
	local exploreHint = refs.ExploreHint
	if exploreHint then
		exploreHint.Visible = not refonteLayout
			and status.ready
			and status.mode == "Explore"
			and device ~= "Touch"
			and not guideVisible
			and not driving
	end
	local settingsButton = refs.SettingsButton
	if settingsButton then
		settingsButton.Visible = not refonteLayout and status.ready and device ~= "Gamepad"
	end
	local exploreText = `{InputController.GetLabel("ToggleBuild", device)} : {Strings.Actions.ToggleBuild}  ·  `
		.. `{InputController.GetLabel("OpenSettings", device)} : {openSettingsLabel()}`
	local panelKey = InputController.GetLabel("ToggleStationPanel", device)
	local withPanel = stationPanelMounted and panelKey ~= "?" and player:GetAttribute(ATTR.StationOpen) == true
	if withPanel then
		exploreText ..= `  ·  {panelKey} : {stationPanelLabel()}`
	end
	setText("ExploreHintText", exploreText)
	if exploreHint then
		-- Trois aides : bandeau plus large (texte lisible à 3 m, jamais sous MinTextSize).
		exploreHint.Size = UDim2.fromScale(if withPanel then 0.6 else 0.42, 0.06)
	end
	if not building then
		return
	end
	-- Catalogue : sélection, verrou (ouverture), fonds.
	local open = player:GetAttribute(ATTR.StationOpen) == true
	local cents = player:GetAttribute(ATTR.Cents)
	for kind, button in catalogButtons do
		local spec = Buildings.Specs[kind]
		local stroke = button:FindFirstChild("Selection") :: UIStroke?
		if stroke then
			stroke.Enabled = kind == status.kind
		end
		local locked, done, cost, priceText = false, false, 0, ""
		if kind == "Slope" then
			locked, done, cost = false, status.slopeCount > 0, SLOPE_MIN_COST
			priceText = if done then Strings.Track.SlopeDone else Strings.Track.PriceFrom .. Format.Money(cost)
		elseif kind == "Lift" then
			locked, done, cost = false, status.liftCount > 0, Economy.Lift.Cost
			priceText = if done then Strings.Track.LiftDone else Format.Money(cost)
		elseif spec.category == "Decor" and numberAttribute(ATTR.GiftsPending) > 0 then
			-- Décoration offerte en attente (palier de réputation) : gratuite.
			locked, done, cost = spec.requiresOpen and not open, false, 0
			priceText = if locked then Strings.Hud.Locked else Strings.Visitors.Gift
		else
			locked, done, cost = spec.requiresOpen and not open, false, spec.cost
			priceText = if locked then Strings.Hud.Locked else Format.Money(cost)
		end
		local affordable = typeof(cents) == "number" and cents >= cost
		local price = button:FindFirstChild("Price") :: TextLabel?
		if price then
			price.Text = priceText
			price.TextColor3 = if locked or done then COLORS.Muted elseif affordable then COLORS.Text else COLORS.Error
		end
		button.BackgroundTransparency = if locked or done then 0.55 else PANEL_TRANSPARENCY
	end
	-- Ligne d'état : démolition en cours, objet visé, puis aperçu de l'action en cours.
	local spec = Buildings.Specs[status.kind]
	local name = BuildController.DisplayName(status.kind)
	local removeKey = InputController.GetLabel("Remove", device)
	local track = status.track
	if status.removeProgress > 0 then
		setText("BuildStatus", `Démolition… {math.floor(status.removeProgress * 100)} %`, COLORS.Warm)
	elseif status.hoverKind then
		local refund = Format.Money(status.hoverRefund or 0)
		local hoverName = BuildController.DisplayName(status.hoverKind)
		local upgradable = status.hoverKind == "Rental" or status.hoverKind == "Cafe" or status.hoverKind == "Lift"
		local upgradeText = ""
		if upgradable and status.hoverLevel then
			local cost = status.hoverUpgradeCost
			upgradeText =
				` · {Strings.UpgradeHint(hoverName, status.hoverLevel, if cost then Format.Money(cost) else nil)}`
			if cost then
				upgradeText ..= ` ({InputController.GetLabel("Upgrade", device)})`
			end
		end
		setText(
			"BuildStatus",
			`{hoverName} : {removeKey} {Strings.Actions.RemoveHold} (+{refund}){upgradeText}`,
			COLORS.Warm
		)
	elseif status.pending then
		setText("BuildStatus", Strings.Errors.Busy, COLORS.Info)
	elseif status.category == "Slope" and status.slopeCount >= Limits.MaxSlopes then
		-- Rien à poser (HUD.md §3 point 8) : pas de « Vise le sol ».
		setText("BuildStatus", `{name} · {Strings.Track.SlopeDone}`, COLORS.Muted)
	elseif status.category == "Lift" and status.liftCount >= Limits.MaxLifts then
		setText("BuildStatus", `{name} · {Strings.Track.LiftDone}`, COLORS.Muted)
	elseif not status.hasTarget and not ((status.liftSuggested or status.routeReady) and track) then
		-- Seulement si la pose en cours a réellement besoin d'un point visé (téléski conseillé et tracé calculé : non).
		setText("BuildStatus", Strings.Errors.NoTarget, COLORS.Muted)
	elseif status.category == "Slope" and track then
		local validateKey = InputController.GetLabel("RotateRight", device)
		local suffix = if track.ready then ` · {validateKey} : {Strings.Track.ReadyToValidate}` else ""
		if not status.valid then
			setText(
				"BuildStatus",
				BuildController.ErrorText(status.reason, status.cost, "Slope") .. suffix,
				COLORS.Error
			)
		elseif track.lengthMeters and track.cost then
			local difficulty = track.difficulty or "Green"
			setText(
				"BuildStatus",
				Strings.SlopeStatus(
					if status.routeReady then track.placedPoints else track.placedPoints + 1,
					track.lengthMeters,
					Format.Money(track.cost),
					(Strings.Difficulty :: any)[difficulty] or ""
				)
					.. suffix
					.. (if status.adjusted then ` · {Strings.Guide.AutoNote}` else ""),
				(TrackModels.DifficultyColors :: any)[difficulty] or COLORS.Success
			)
		else
			local note = if status.adjusted then ` · {Strings.Guide.AutoNote}` else ""
			setText("BuildStatus", Strings.Track.SlopeStart .. note, COLORS.Success)
		end
	elseif status.category == "Lift" and track then
		if status.liftSuggested and status.valid then
			setText(
				"BuildStatus",
				Strings.SuggestedLiftStatus(track.lengthMeters or 0, Format.Money(track.cost or Economy.Lift.Cost)),
				COLORS.Success
			)
		elseif not status.valid then
			setText("BuildStatus", BuildController.ErrorText(status.reason, status.cost, "Lift"), COLORS.Error)
		elseif status.kind == "Chair" then
			-- Alpha, lot 2 : télésiège (gare du bas, puis longueur et prix du télésiège).
			-- DEC-178 : prix de pose du serveur (échelle « LVL:Chair#1 » pour le premier télésiège, drapeau allumé).
			local chairCost = DomainRules.LiftPlaceCost("Chair", (status.chairCount or 0) > 0) or Economy.Lift.Cost
			if track.placedPoints == 0 then
				setText("BuildStatus", `{Strings.Track.ChairBottom} · {Format.Money(chairCost)}`, COLORS.Success)
			else
				setText(
					"BuildStatus",
					Strings.ChairStatus(track.lengthMeters or 0, Format.Money(track.cost or chairCost)),
					COLORS.Success
				)
			end
		elseif track.placedPoints == 0 then
			setText("BuildStatus", `{Strings.Track.LiftBottom} · {Format.Money(Economy.Lift.Cost)}`, COLORS.Success)
		else
			setText(
				"BuildStatus",
				Strings.LiftStatus(track.lengthMeters or 0, Format.Money(track.cost or Economy.Lift.Cost)),
				COLORS.Success
			)
		end
	elseif status.valid then
		local priceText = if status.gift then Strings.Visitors.Gift elseif spec then Format.Money(spec.cost) else ""
		setText("BuildStatus", `{name} · {priceText} · {status.degrees}°`, COLORS.Success)
	else
		setText("BuildStatus", BuildController.ErrorText(status.reason, status.cost, status.kind), COLORS.Error)
	end
	setText("BuildHints", buildHints(device, status))
end

-- ===== Refonte : l'ancien HUD laisse la place au HUD à icônes =====

-- Garde une propriété posée par un module de l'ui-ux (qui la réécrit à chaque mise en page) : `wanted` renvoie la
-- valeur imposée, ou nil pour laisser faire le module. Renvoie la fonction qui réapplique la règle.
local function hold(object: GuiObject, property: string, wanted: () -> any): () -> ()
	local function apply()
		local value = wanted()
		if value ~= nil and (object :: any)[property] ~= value then
			(object :: any)[property] = value
		end
	end
	object:GetPropertyChangedSignal(property):Connect(apply)
	apply()
	return apply
end

local function applyRefonteLayout(root: Frame)
	if refonteLayout then
		return
	end
	refonteLayout = true
	local wallet = root:FindFirstChild("Wallet")
	if wallet and wallet:IsA("GuiObject") then
		wallet.Visible = false
	end
	local toast = refs.Toast
	if toast then
		toast.Position = UDim2.fromScale(0.5, REFONTE_TOAST_Y)
	end
	-- Ligne de mission de l'histoire (« Histoire · Rouvrir la station d'Émile ») : cachée, le guidage passe par la
	-- planche et le prochain achat (PadGuide) ; la mission reste lisible dans le journal (croix gauche / J).
	-- StoryHud réécrit Visible à chaque rafraîchissement : la règle est réappliquée (hold).
	local storyLine = root:FindFirstChild("StoryLine")
	if storyLine and storyLine:IsA("GuiObject") then
		hold(storyLine, "Visible", function(): any
			return false
		end)
	end
	-- Panneau de la station : en construction (jauges de beauté) ou par l'onglet « Tableau » seulement.
	local board = root:FindFirstChild("StationPanel")
	if board and board:IsA("GuiObject") then
		local applyVisible = hold(board, "Visible", function(): any
			if UiController.IsBoardShown() or BuildController.GetStatus().mode == "Build" then
				return nil
			end
			return false
		end)
		hold(board, "Position", function(): any
			return if InputController.GetDevice() == "Touch" then nil else REFONTE_BOARD_POSITION
		end)
		-- Sortie de la construction ou « Tableau » refermé : le panneau resté visible n'émet aucun changement.
		UiController.BoardChanged:Connect(function()
			applyVisible()
		end)
		BuildController.StateChanged:Connect(applyVisible)
	end
	refreshWallet()
	refreshBuild()
end

-- ===== Cycle de vie =====

function HudController.Start()
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local screen = make("ScreenGui", {
		Name = "MET_Hud",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}) :: ScreenGui
	pcall(function()
		(screen :: any).ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	end)
	local root = make("Frame", {
		Name = "Safe",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, screen) :: Frame
	-- Marge de sécurité télévision (zone d'action ~ 3 % par bord).
	make("UIPadding", {
		PaddingLeft = UDim.new(0.03, 0),
		PaddingRight = UDim.new(0.03, 0),
		PaddingTop = UDim.new(0.03, 0),
		PaddingBottom = UDim.new(0.03, 0),
	}, root)
	buildWallet(root)
	buildToast(root)
	buildBuildBar(root)
	buildExploreHint(root)
	buildGuide(root)
	buildReticle(root)
	buildTouchButtons(root)
	buildSettingsButton(root)
	-- Phase 3 (§6 point 2) : panneau de la station, monté AVANT la boucle des UIScale (il reçoit le sien).
	local stationPanel = UiController.Load("StationPanel", { "Mount" })
	if stationPanel then
		local ok, err = pcall(stationPanel.Mount, root, {
			build = BuildController,
			groomer = GroomerController,
			input = InputController,
			groomAnywhere = true, -- GroomerStart accepté partout dès que le garage existe (GDD §10.2)
			-- Refonte : « N : détails » est périmé (N ouvre Ma station ; le Tableau s'y ouvre déjà en vue complète).
			showToggleHint = function(): boolean
				return not refonteLayout
			end,
		})
		if ok then
			stationPanelMounted = true
		else
			warn(`[Hud] StationPanel.Mount : {err}`)
			local partial = root:FindFirstChild("StationPanel")
			if partial then
				partial:Destroy()
			end
		end
	end
	-- Histoire (PHASE3_UI_HISTOIRE §7 point 5) : ligne de mission et trouvailles, AVANT la boucle des UIScale.
	local storyHud = UiController.Load("StoryHud", { "Mount" })
	if storyHud then
		local ok, err = pcall(storyHud.Mount, root, {
			story = StoryController,
			build = BuildController,
			input = InputController,
			groomer = GroomerController,
			cinematic = CinematicController,
		})
		if not ok then
			warn(`[Hud] StoryHud.Mount : {err}`)
			for _, name in { "StoryLine", "StoryFind" } do
				local partial = root:FindFirstChild(name)
				if partial then
					partial:Destroy()
				end
			end
		end
	end
	-- Taille de l'interface (écran Paramètres) : un UIScale par panneau de premier niveau. Chaque panneau grandit
	-- autour de son point d'ancrage (coin ou bord de l'écran) et reste dans la zone sûre ; un UIScale sur la zone
	-- sûre entière la ferait déborder à droite et en bas.
	local scales: { UIScale } = {}
	for _, child in root:GetChildren() do
		if child:IsA("GuiObject") then
			table.insert(scales, make("UIScale", { Scale = MenuController.GetUiScale() }, child) :: UIScale)
		end
	end
	MenuController.UiScaleChanged:Connect(function(scale: number)
		for _, uiScale in scales do
			uiScale.Scale = scale
		end
	end)
	screen.Parent = playerGui
	gui = screen
	-- Cinématique (D12) : rien du HUD à l'écran ; au retour, le guide reprend (bienvenue au premier lancement).
	CinematicController.Started:Connect(function()
		screen.Enabled = false
	end)
	CinematicController.Ended:Connect(function(info: CinematicController.Info)
		screen.Enabled = true
		refreshBuild()
		-- Refonte : pas de « Suis le guide en bas de l'écran » (ancien guide caché ; PadGuide montre le chemin).
		if info.first and not refonteLayout then
			showToast(CinematicController.Text("Welcome"), "info")
		end
	end)

	-- La souris au-dessus d'un élément du HUD ne pose rien (BuildController ignore Confirm).
	BuildController.SetPointerBlocker(function(position: Vector2): boolean
		for _, object in playerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
			if gui and object:IsDescendantOf(gui) and object.Visible and object:GetAttribute(BLOCKS_POINTER) then
				return true
			end
		end
		return false
	end)

	BuildController.StateChanged:Connect(refreshBuild)
	BuildController.Message:Connect(function(text: string, tone: string)
		showToast(text, tone)
		if tone == "error" then
			Feedback.Play("Refuse", { gui = refs.Toast })
		end
	end)
	InputController.DeviceChanged:Connect(function()
		refreshBuild()
	end)
	-- Dameuse : aide d'exploration et boutons tactiles masqués pendant la conduite (relu seulement quand l'état
	-- « au volant » change, pas à chaque centième d'avancement).
	local wasDriving = GroomerController.IsDriving()
	GroomerController.StateChanged:Connect(function()
		local driving = GroomerController.IsDriving()
		if driving ~= wasDriving then
			wasDriving = driving
			refreshBuild()
		end
	end)
	for _, attribute in { ATTR.Cents, ATTR.CurrentObjective, ATTR.ObjectivesCompleted, ATTR.DataState } do
		player:GetAttributeChangedSignal(attribute):Connect(refreshWallet)
	end
	player:GetAttributeChangedSignal(ATTR.StationOpen):Connect(function()
		-- Guide : « Station ouverte ! » pendant OPENED_SECONDS si on l'a vue fermée pendant la session.
		if player:GetAttribute(ATTR.StationOpen) == true and sawClosed then
			sawClosed = false
			openedUntil = os.clock() + OPENED_SECONDS
			-- Muet (créateur, 18/12) : l'ancienne cloche doublait le son de la remontée qui sort du sol.
			Feedback.Play("StationOpen", { gui = refs.StationState, mute = true })
			task.delay(OPENED_SECONDS + 0.1, refreshBuild)
		end
		refreshWallet()
		refreshBuild()
	end)
	-- DEC-172 lot 5 (point 2) : MultFactor change le revenu affiché (incomePerMinute).
	for _, attribute in
		{ ATTR.Stars, ATTR.Reputation, ATTR.IncomePerMinute, ATTR.MultFactor, ATTR.VisitorCount, ATTR.DataState }
	do
		player:GetAttributeChangedSignal(attribute):Connect(refreshStation)
	end
	player:GetAttributeChangedSignal(ATTR.GiftsPending):Connect(function()
		refreshStation()
		refreshBuild()
	end)
	refreshWallet()
	refreshStation()
	refreshBuild()
	Feedback.Preload()
	-- Refonte : UiController la monte dans son propre Start (avant ou après celui-ci) ; les deux cas sont couverts.
	UiController.RefonteMounted:Connect(function()
		applyRefonteLayout(root)
	end)
	if UiController.IsRefonteMounted() then
		applyRefonteLayout(root)
	end
end

return HudController
