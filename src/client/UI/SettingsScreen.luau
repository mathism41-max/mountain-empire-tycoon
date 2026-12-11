--!strict
-- SettingsScreen : écran Paramètres (D10, docs/ui/SETTINGS_SPEC.md) et infos techniques du mode geek. Propriétaire : ui-ux.
-- Charte « Carnet d'Émile » (DEC-076, STYLE_CARNET_EMILE §7.1 n° 10, ui-ux 2026-12-09) : panneau de papier opaque bordé
-- de cuir, titre manuscrit, onglet actif en cuir au fil crème, ligne choisie en papier clair cerclée d'or d'encre, aides
-- de touches en cuir ; palette CarnetTheme.FromNight (mêmes clés que l'ancienne charte) ; textes dans UI/Strings.
--
-- Menus v2 (DEC-113 mis à jour, 2026-12-09) : « panneau de la cabane du gardien » (B). Planches de bois, titre gravé,
-- bouton Fermer vissé en haut à droite (glyphe selon l'entrée), onglets en bois (actif en émail), réglages et pied de
-- page sur une feuille de papier épinglée ; Retour arrière ferme au clavier ; survol et pression du socle MenuKit sur
-- les onglets et les boutons du pied (les lignes gardent leur propre sélection).
--
-- Règles :
-- - Affichage et saisie seulement : chaque changement passe par SettingsController.Set(patch) (validation locale,
--   envoi groupé au serveur, retours d'action déjà appliqués à UI/Feedback par le contrôleur). Aucun effet de jeu.
-- - Manette d'abord : sélection GuiService (lignes seules sélectionnables, groupe fermé aux bords), L1 / R1 pour
--   les onglets, croix gauche / droite pour régler (maintien = répétition sur les curseurs), Croix pour changer,
--   Carré (deux fois) pour réinitialiser l'onglet, Rond pour fermer. Clavier-souris : clic, survol + flèches.
--   Tactile : toucher une ligne ou ses flèches. La touche d'ouverture est liée par le Lead Luau (Toggle).
-- - Interface dessinée en 1280 x 720 de référence puis mise à l'échelle par UIScale (taille d'interface du joueur
--   par famille d'appareils, GetUiScale) ; textes agrandis selon GuiService.PreferredTextSize ; opacité des panneaux
--   selon GuiService.PreferredTransparency ; apparition directe si GuiService.ReducedMotionEnabled.
-- - Le niveau graphique de Roblox (UserGameSettings) est LU, jamais modifié : il sert à proposer le préréglage.
--
-- API publique (client) :
--   SettingsScreen.Init(controller)       -- module SettingsController ; construit l'écran (caché) dans le PlayerGui
--   SettingsScreen.Open() / Close() / Toggle()
--   SettingsScreen.IsOpen(): boolean
--   SettingsScreen.Opened : Signal<()>    -- après ouverture (figer caméra, contexte Build, etc.)
--   SettingsScreen.Closed : Signal<()>    -- après fermeture
--   SettingsScreen.GetUiScale(): number   -- facteur d'échelle de l'interface (référence 1280 x 720) pour l'appareil
--                                         -- actif et le réglage « Taille de l'interface » ; 1 avant Init
--   SettingsScreen.UiScaleChanged : Signal<(number)>
--   SettingsScreen.GetEffectiveGraphics(): Graphics  -- graphismes à appliquer (préréglage, Personnalisé, ou Bas
--                                         -- si Mode performance) ; fov et luminosité du joueur conservés
--   SettingsScreen.SetReplayHints(fn)     -- 2026-12-09 (ui-ux) : action « Revoir les aides » (à brancher par le Lead)
--   SettingsScreen.SetReplayOpening(fn)   -- 2026-12-08 (Lead Luau, MenuController) : action de la ligne « Revoir
--                                         -- l'arrivée dans la vallée » (onglet Cinématiques) ; l'écran se ferme puis
--                                         -- fn() est appelée (lecture locale, CinematicController.ReplayOpening)
-- - Prise en main Ultra (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §1.4) : ligne d'action « Revoir la prise en main »
--   (onglet Interface) : l'écran se ferme puis le carrousel UI/Onboarding s'ouvre (sans renvoyer le « déjà vu »).
-- - Nouveautés (ui-ux, 2026-12-10, décision du créateur) : ligne d'action « Nouveautés » (onglet Interface) : la page
--   UI/NewsPage s'ouvre par-dessus ; cet écran ignore ses touches tant qu'elle est ouverte et la ferme s'il se ferme.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")
local SettingsRules = require(Utilities:WaitForChild("SettingsRules"))
local Signal = require(Utilities:WaitForChild("Signal"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local MenuBlur = require(script.Parent:WaitForChild("MenuBlur"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local NewsPage = require(script.Parent:WaitForChild("NewsPage"))
local Onboarding = require(script.Parent:WaitForChild("Onboarding"))
local SoloUi = require(script.Parent:WaitForChild("SoloUi"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

type Settings = SettingsRules.Settings
type Graphics = SettingsRules.Graphics
type Device = "Gamepad" | "KeyboardMouse" | "Touch"

-- Contrat minimal du SettingsController (Lead Luau) utilisé par l'écran.
export type Controller = {
	Get: () -> Settings,
	IsLoaded: () -> boolean,
	Set: (patch: any) -> (boolean, string?),
	Changed: any, -- Signal<(Settings)>
}

type RowKind = "choice" | "range" | "toggle" | "info"
type RowSpec = {
	id: string, -- clé de Strings.Settings.Rows
	kind: RowKind,
	perDevice: boolean?, -- réglage propre à la famille d'appareils active
	values: { any }?,
	format: ((value: any, settings: Settings) -> string)?,
	get: ((settings: Settings, device: Device) -> any)?,
	patch: ((settings: Settings, value: any, device: Device) -> any)?,
	info: ((settings: Settings) -> string)?, -- lignes d'information (lecture seule)
	visible: ((settings: Settings) -> boolean)?,
	action: (() -> ())?, -- ligne d'action (2026-12-08) : Croix / clic lance l'action, les flèches ne font rien
	actionText: string?, -- valeur affichée sur une ligne d'action (défaut : « Regarder »)
	text: { label: string, help: string }?, -- 2026-12-10 : libellé et aide hors de Strings.Settings.Rows (Nouveautés)
}
type TabSpec = {
	id: string, -- clé de Strings.Settings.Tabs
	rows: { RowSpec },
	reset: (settings: Settings, device: Device) -> any,
}
type RowWidget = {
	spec: RowSpec,
	button: TextButton,
	label: TextLabel,
	value: TextLabel,
	help: TextLabel,
	stroke: UIStroke,
	mark: TextLabel, -- ▶ laiton devant la ligne choisie (passe anti-IA : plus de carte autour de la ligne)
	fill: Frame?,
	prev: TextButton?,
	next: TextButton?,
}
type KeyBadge = { frame: Frame, image: ImageLabel, text: TextLabel, keyCode: Enum.KeyCode, fallback: string }

local S = Strings.Settings
local ROWS = S.Rows :: { [string]: { label: string, help: string } }
local VALUES = S.Values :: any
local TOGGLES = S.Toggles :: any
local C = CarnetTheme.FromNight -- carnet d'Émile (DEC-076) : mêmes clés que Theme.Colors, valeurs du carnet
local K = CarnetTheme.Colors
local B = CarnetTheme.Board
local topClose: MenuKit.CloseButton? = nil
local SIZES = Theme.TextSizes
local Enums = SettingsRules.Enums

-- ===== Constantes de mise en page (pixels de référence 1280 x 720) =====
local REF_W, REF_H = 1280, 720
local PANEL_MAX_W, PANEL_MAX_H = 1120, 660
local HEADER_H, TABS_H, FOOTER_H, GAP = 66, 48, 60, 10 -- en-tête haut : titre énorme (MENUS_V2 §9)
local ROW_H = 64
local ARROW_W = 60
-- Facteur de « Taille de l'interface » ; Auto dépend de l'appareil actif (télé à 2-3 m, pouce sur mobile).
local SCALE_FACTORS: { [number]: number } = {
	[Enums.UiScale.TV] = 1.2,
	[Enums.UiScale.PC] = 1.0,
	[Enums.UiScale.Mobile] = 1.3,
}
local AUTO_FACTORS: { [Device]: number } = { Gamepad = 1.1, KeyboardMouse = 1.0, Touch = 1.3 }
local MIN_SCALE, MAX_SCALE = 0.5, 3
-- GuiService.PreferredTextSize (réglage d'accessibilité de Roblox).
local TEXT_FACTORS: { [string]: number } = { Medium = 1, Large = 1.15, Larger = 1.3, Largest = 1.5 }
local REPEAT_DELAY, REPEAT_INTERVAL = 0.4, 0.09
local RESET_CONFIRM_SECONDS = 3
local STATUS_SECONDS = 3
local OPEN_TWEEN = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local OPEN_OFFSET = 24

local SettingsScreen = {}

SettingsScreen.Opened = Signal.new() :: Signal.Signal<()>
SettingsScreen.Closed = Signal.new() :: Signal.Signal<()>
SettingsScreen.UiScaleChanged = Signal.new() :: Signal.Signal<number>

-- ===== État =====
local player = Players.LocalPlayer
local controller: Controller? = nil
local initialized = false
local isOpen = false
local device: Device = "KeyboardMouse"
local uiScale = 1
local textFactor = 1
local currentTab = 1
local builtSignature = ""
local widgets: { RowWidget } = {}
local focused: RowWidget? = nil
local textBases: { [Instance]: number } = {}
local tabButtons: { TextButton } = {}
local badges: { KeyBadge } = {}
local repeatToken = 0
local heldKey: Enum.KeyCode? = nil
local resetArmedUntil = 0
local statusToken = 0
local geekStats = { fps = 0, ping = -1, memory = -1 }
local sampler: RBXScriptConnection? = nil

-- Instances (créées par build).
local screen: ScreenGui? = nil
local root: Frame? = nil
local rootScale: UIScale? = nil
local panel: Frame? = nil
local list: ScrollingFrame? = nil
local hintsFrame: Frame? = nil
local hintText: TextLabel? = nil
local gamepadHints: { TextLabel } = {}
local statusText: TextLabel? = nil
local hiddenSelection: Frame? = nil
local geekScreen: ScreenGui? = nil
local geekRoot: Frame? = nil
local geekScale: UIScale? = nil
local geekLabel: TextLabel? = nil

-- ===== Outils =====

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

local function corner(parent: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

-- Texte de taille fixe en pixels de référence, agrandi selon PreferredTextSize.
local function sized(label: TextLabel | TextButton, base: number)
	textBases[label] = base
	label.TextSize = math.floor(math.max(base, SIZES.Floor) * textFactor + 0.5)
end

local function textLabel(parent: Instance, props: { [string]: any }, base: number): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Theme.Fonts.Medium,
		TextColor3 = C.Snow,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent) :: TextLabel
	for key, value in props do
		(label :: any)[key] = value
	end
	sized(label, base)
	return label
end

local function current(): Settings
	local c = controller
	if c then
		return c.Get()
	end
	return SettingsRules.Defaults()
end

local function readDevice(): Device
	-- UserInputService.PreferredInput (récent) ; repli : dernier type d'entrée (même logique qu'InputController).
	local ok, preferred = pcall(function(): any
		return (UserInputService :: any).PreferredInput
	end)
	if ok and typeof(preferred) == "EnumItem" then
		local name = (preferred :: EnumItem).Name
		if name == "Gamepad" then
			return "Gamepad"
		elseif name == "Touch" then
			return "Touch"
		end
		return "KeyboardMouse"
	end
	local last = UserInputService:GetLastInputType()
	if string.sub(last.Name, 1, 7) == "Gamepad" then
		return "Gamepad"
	elseif last == Enum.UserInputType.Touch then
		return "Touch"
	end
	return "KeyboardMouse"
end

local function readTextFactor(): number
	local ok, value = pcall(function(): any
		return (GuiService :: any).PreferredTextSize
	end)
	if ok and typeof(value) == "EnumItem" then
		return TEXT_FACTORS[(value :: EnumItem).Name] or 1
	end
	return 1
end

local function readPanelTransparency(): number
	local ok, value = pcall(function(): any
		return (GuiService :: any).PreferredTransparency
	end)
	local factor = if ok and typeof(value) == "number" then math.clamp(value, 0, 1) else 1
	return Theme.PanelTransparency * factor
end

local function reducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- Niveau graphique de Roblox (lecture seule) : 1..10, nil = automatique ou illisible.
local function robloxQualityLevel(): number?
	local ok, level = pcall(function(): any
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(level) ~= "EnumItem" then
		return nil
	end
	local value = (level :: EnumItem).Value
	if value <= 0 then
		return nil
	end
	return math.clamp(value, 1, 10)
end

-- Préréglage proposé d'après le niveau Roblox (SETTINGS_SPEC §2).
local function suggestedPreset(): number
	local level = robloxQualityLevel()
	if level == nil then
		return Enums.Preset.Medium
	elseif level <= 3 then
		return Enums.Preset.Low
	elseif level <= 6 then
		return Enums.Preset.Medium
	elseif level <= 8 then
		return Enums.Preset.High
	end
	return Enums.Preset.Ultra
end

local function effectivePreset(settings: Settings): number
	if settings.preset == Enums.Preset.Proposed then
		return suggestedPreset()
	end
	return settings.preset
end

-- Graphismes affichés (sans le Mode performance).
local function effectiveGraphics(settings: Settings): Graphics
	return SettingsRules.PresetGraphics(effectivePreset(settings), settings.graphics) or table.clone(settings.graphics)
end

local function deviceValue(values: any, family: Device): number
	return values[family]
end

-- ===== Définition des onglets =====

local function enumFormat(names: { [number]: string }): (value: any, settings: Settings) -> string
	return function(value: any): string
		return names[value] or tostring(value)
	end
end

local function toggleFormat(pair: { on: string, off: string }): (value: any, settings: Settings) -> string
	return function(value: any): string
		return if value then pair.on else pair.off
	end
end

local function percent(value: any): string
	return `{value} %`
end

local function range(first: number, last: number, step: number): { any }
	local out = {}
	for value = first, last, step do
		table.insert(out, value)
	end
	return out
end

local function enumValues(enum: { [string]: number }, skip: number?): { any }
	local out = {}
	for _, value in enum do
		if value ~= skip then
			table.insert(out, value)
		end
	end
	table.sort(out)
	return out
end

-- Ligne de détail graphique : changer un détail passe en Personnalisé (et quitte le Mode performance).
local function graphicsRow(id: string, kind: RowKind, values: { any }, format: (any, Settings) -> string): RowSpec
	return {
		id = id,
		kind = kind,
		values = values,
		format = format,
		get = function(settings: Settings): any
			return (effectiveGraphics(settings) :: any)[id]
		end,
		patch = function(settings: Settings, value: any): any
			local graphics = table.clone(effectiveGraphics(settings)) :: any
			graphics[id] = value
			return { preset = Enums.Preset.Custom, perf = false, graphics = graphics }
		end,
	}
end

-- Réglage hors préréglage (champ de vision, luminosité) : ne change pas le préréglage.
local function freeGraphicsRow(id: string, values: { any }, format: (any, Settings) -> string): RowSpec
	return {
		id = id,
		kind = "range",
		values = values,
		format = format,
		get = function(settings: Settings): any
			return (settings.graphics :: any)[id]
		end,
		patch = function(_: Settings, value: any): any
			return { graphics = { [id] = value } }
		end,
	}
end

local function sectionRow(
	section: string,
	id: string,
	kind: RowKind,
	values: { any },
	format: (any, Settings) -> string
): RowSpec
	return {
		id = id,
		kind = kind,
		values = values,
		format = format,
		get = function(settings: Settings): any
			return (settings :: any)[section][id]
		end,
		patch = function(_: Settings, value: any): any
			return { [section] = { [id] = value } }
		end,
	}
end

local function deviceRow(
	section: string,
	field: string,
	id: string,
	kind: RowKind,
	values: { any },
	format: (any, Settings) -> string
): RowSpec
	return {
		id = id,
		kind = kind,
		perDevice = true,
		values = values,
		format = format,
		get = function(settings: Settings, family: Device): any
			return deviceValue((settings :: any)[section][field], family)
		end,
		patch = function(_: Settings, value: any, family: Device): any
			return { [section] = { [field] = { [family] = value } } }
		end,
	}
end

-- 2026-12-08 : « Revoir l'arrivée dans la vallée » (fonction fournie par MenuController, nil : ligne cachée).
local replayOpening: (() -> boolean)? = nil

local function runReplayOpening()
	local replay = replayOpening
	if replay == nil then
		return
	end
	SettingsScreen.Close() -- dégèle le jeu (MenuController) avant que la cinématique prenne la caméra
	task.defer(function()
		local ok, started = pcall(replay)
		if not ok or started ~= true then
			Feedback.Play("Refuse")
		end
	end)
end

-- « Revoir la prise en main » : fermer d'abord (dégel), le carrousel s'ouvre dès que le joueur est libre (UI/Refonte).
-- « Revoir les aides » : action branchée par le Lead (SpotlightController : oublier les aides vues ou passées).
local replayHints: (() -> boolean)? = nil

local function runReplayHints()
	local replay = replayHints
	if replay == nil then
		return
	end
	local ok, done = pcall(replay)
	Feedback.Play(if ok and done == true then "UiConfirm" else "Refuse")
end

local function runReplayOnboarding()
	SettingsScreen.Close()
	if not Onboarding.Replay() then
		Feedback.Play("Refuse")
	end
end

-- « Nouveautés » : la page s'ouvre PAR-DESSUS les Paramètres (pile d'écrans) ; cet écran ignore ses touches tant
-- qu'elle est ouverte (NewsPage.OwnsInput) ; à la fermeture, RefonteKit.Window rend la sélection à la ligne.
local function runOpenNews()
	NewsPage.Open({
		section = "New",
		getUiScalePreference = function(): number
			return SettingsScreen.GetUiScalePreference()
		end,
	})
end

local function geekVisible(settings: Settings): boolean
	return settings.geek ~= Enums.Geek.Off
end

local function fpsText(): string
	return if geekStats.fps > 0 then Strings.SettingsFps(geekStats.fps) else S.Measuring
end

local function pingText(): string
	return if geekStats.ping >= 0 then Strings.SettingsPing(geekStats.ping) else S.Measuring
end

local function memoryText(): string
	return if geekStats.memory >= 0 then Strings.SettingsMemory(geekStats.memory) else S.Measuring
end

local YES_NO = TOGGLES.YesNo
local BOOL_VALUES = { false, true }

local DEFAULTS = SettingsRules.Defaults()

-- DEC-097 point 10 (ui-ux, 2026-12-09, docs/ui/SAC_ET_REVELATION.md §3) : « Les boules de neige peuvent me toucher »
-- (Tout le monde / Amis seulement, défaut / Personne), onglet Partie. Visible seulement quand le serveur propose les
-- boules (attribut SnowballsOn, Types/ClientContract) : drapeau Config/Features.Snowballs éteint = ligne cachée.
local SNOWBALLS_ON_ATTRIBUTE = "SnowballsOn"

local function snowballHitsRow(): RowSpec
	local row =
		sectionRow("social", "snowballHits", "choice", enumValues(Enums.SnowballHits), enumFormat(VALUES.SnowballHits))
	row.visible = function(_: Settings): boolean
		return player ~= nil and player:GetAttribute(SNOWBALLS_ON_ATTRIBUTE) == true
	end
	return row
end

-- DEC-097 point 23.7 (ui-ux, 2026-12-09, docs/ui/OUVERTURE_COFFRE.md §8) : « Ouverture rapide des coffres » (Oui / Non,
-- défaut Non), onglet Cinématiques. La sauvegarde des réglages n'a pas encore ce champ (section `chests`, champ
-- `fastOpen`, à ajouter par le Lead dans Utilities/SettingsRules) : la ligne reste cachée tant qu'il n'existe pas.
local function fastOpenRow(): RowSpec
	local row = sectionRow("chests", "fastOpen", "toggle", BOOL_VALUES, toggleFormat(YES_NO))
	row.get = function(settings: Settings): any
		local section = (settings :: any).chests
		return typeof(section) == "table" and section.fastOpen == true
	end
	row.visible = function(settings: Settings): boolean
		local section = (settings :: any).chests
		return typeof(section) == "table" and typeof(section.fastOpen) == "boolean"
	end
	return row
end

-- Nouveau début (DEC-108, ui-ux 2026-12-09) : réglages d'aide de la section « assist » (proposée au Lead :
-- SettingsRules, nouvelle FORMAT_VERSION, champs screenHints = true, simplePress = false). Tant que la section n'existe
-- pas dans les réglages, la ligne reste cachée (rien n'est envoyé).
local function assistRow(key: string, format: (any, Settings) -> string): RowSpec
	local row = sectionRow("assist", key, "toggle", BOOL_VALUES, format)
	row.get = function(settings: Settings): any
		local section = (settings :: any).assist
		return typeof(section) == "table" and section[key] == true
	end
	row.visible = function(settings: Settings): boolean
		local section = (settings :: any).assist
		return typeof(section) == "table" and typeof(section[key]) == "boolean"
	end
	return row
end

local function cinematicsReset(): any
	local defaults = (DEFAULTS :: any).chests
	if typeof(defaults) == "table" and typeof(defaults.fastOpen) == "boolean" then
		return { cinematics = DEFAULTS.cinematics, chests = { fastOpen = defaults.fastOpen } }
	end
	return { cinematics = DEFAULTS.cinematics }
end

local TABS: { TabSpec } = {
	{
		id = "Graphics",
		rows = {
			{
				id = "robloxLevel",
				kind = "info",
				info = function(): string
					local presetName = VALUES.Preset[suggestedPreset()] or ""
					return `{Strings.SettingsRobloxLevel(robloxQualityLevel())} · {presetName}{S.Suggested}`
				end,
			},
			{
				id = "preset",
				kind = "choice",
				values = enumValues(Enums.Preset, Enums.Preset.Proposed),
				format = function(value: any, settings: Settings): string
					local name = VALUES.Preset[value] or tostring(value)
					return if settings.preset == Enums.Preset.Proposed then name .. S.Suggested else name
				end,
				get = function(settings: Settings): any
					return if settings.preset == Enums.Preset.Custom
						then Enums.Preset.Custom
						else effectivePreset(settings)
				end,
				patch = function(settings: Settings, value: any): any
					local graphics = SettingsRules.PresetGraphics(value, settings.graphics)
						or effectiveGraphics(settings)
					return { preset = value, perf = false, graphics = graphics }
				end,
			},
			{
				id = "perf",
				kind = "toggle",
				values = BOOL_VALUES,
				format = toggleFormat(TOGGLES.Masculine),
				get = function(settings: Settings): any
					return settings.perf
				end,
				patch = function(_: Settings, value: any): any
					return { perf = value }
				end,
			},
			graphicsRow("shadows", "choice", enumValues(Enums.Shadows), enumFormat(VALUES.Shadows)),
			graphicsRow("post", "choice", enumValues(Enums.Post), enumFormat(VALUES.Post)),
			graphicsRow("snow", "range", { 25, 50, 75, 100 }, percent),
			graphicsRow("distance", "choice", enumValues(Enums.Distance), enumFormat(VALUES.Distance)),
			graphicsRow("tracks", "choice", enumValues(Enums.Tracks), enumFormat(VALUES.Tracks)),
			graphicsRow("visitors", "range", { 5, 10, 15 }, function(value: any): string
				return tostring(value)
			end),
			graphicsRow("aurora", "choice", enumValues(Enums.Detail), enumFormat(VALUES.Detail)),
			graphicsRow("materials", "choice", enumValues(Enums.Detail), enumFormat(VALUES.Detail)),
			freeGraphicsRow("fov", range(60, 90, 5), function(value: any): string
				return `{value}°`
			end),
			freeGraphicsRow("brightness", range(-20, 20, 5), function(value: any): string
				return if value > 0 then `+{value} %` else `{value} %`
			end),
		},
		reset = function(): any
			return { preset = DEFAULTS.preset, perf = DEFAULTS.perf, graphics = DEFAULTS.graphics }
		end,
	},
	{
		id = "Controls",
		rows = {
			sectionRow("controls", "vibration", "toggle", BOOL_VALUES, toggleFormat(TOGGLES.FemininePlural)),
			sectionRow("controls", "vibrationIntensity", "range", { 25, 50, 75, 100 }, percent),
			deviceRow(
				"controls",
				"buildSensitivity",
				"buildSensitivity",
				"range",
				range(1, 10, 1),
				function(value: any)
					return `{value} / 10`
				end
			),
			sectionRow("controls", "invertY", "toggle", BOOL_VALUES, toggleFormat(YES_NO)),
			assistRow("simplePress", toggleFormat(YES_NO)), -- accessibilité de la réparation jouée
		},
		reset = function(_: Settings, family: Device): any
			local d = DEFAULTS.controls
			return {
				controls = {
					vibration = d.vibration,
					vibrationIntensity = d.vibrationIntensity,
					buildSensitivity = { [family] = deviceValue(d.buildSensitivity, family) },
					invertY = d.invertY,
				},
			}
		end,
	},
	{
		id = "Audio",
		rows = {
			sectionRow("audio", "music", "range", range(0, 100, 10), percent),
			sectionRow("audio", "ambience", "range", range(0, 100, 10), percent),
			sectionRow("audio", "effects", "range", range(0, 100, 10), percent),
			sectionRow("audio", "interface", "range", range(0, 100, 10), percent),
			sectionRow("audio", "actionSounds", "toggle", BOOL_VALUES, toggleFormat(TOGGLES.MasculinePlural)),
			sectionRow("audio", "visualAlerts", "toggle", BOOL_VALUES, toggleFormat(TOGGLES.FemininePlural)),
		},
		reset = function(): any
			return { audio = DEFAULTS.audio }
		end,
	},
	{
		id = "Interface",
		rows = {
			deviceRow("ui", "scale", "uiScale", "choice", enumValues(Enums.UiScale), enumFormat(VALUES.UiScale)),
			sectionRow("ui", "keyHints", "choice", enumValues(Enums.KeyHints), enumFormat(VALUES.KeyHints)),
			sectionRow("ui", "colorblind", "choice", enumValues(Enums.Colorblind), enumFormat(VALUES.Colorblind)),
			assistRow("screenHints", toggleFormat(TOGGLES.FemininePlural)),
			{
				id = "replayHints",
				kind = "choice",
				actionText = S.Again,
				action = function()
					runReplayHints()
				end,
				visible = function(_: Settings): boolean
					return replayHints ~= nil
				end,
			},
			{
				id = "replayOnboarding",
				kind = "choice",
				action = function()
					runReplayOnboarding()
				end,
				visible = function(_: Settings): boolean
					return Onboarding.IsReady()
				end,
			},
			{
				-- 2026-12-10 (décision du créateur) : page « Nouveautés » (nouveau, bientôt, secrets), par-dessus cet
				-- écran ; Rond la ferme et la sélection revient sur cette ligne.
				id = "news",
				kind = "choice",
				text = Strings.News.SettingsRow,
				actionText = Strings.News.SettingsAction,
				action = function()
					runOpenNews()
				end,
			},
		},
		reset = function(_: Settings, family: Device): any
			local d = DEFAULTS.ui
			return {
				ui = {
					scale = { [family] = deviceValue(d.scale, family) },
					keyHints = d.keyHints,
					colorblind = d.colorblind,
				},
			}
		end,
	},
	{
		id = "Comfort",
		rows = {
			sectionRow(
				"comfort",
				"visualEffects",
				"choice",
				enumValues(Enums.VisualEffects),
				enumFormat(VALUES.VisualEffects)
			),
			sectionRow("comfort", "reduceShake", "toggle", BOOL_VALUES, toggleFormat(YES_NO)),
			sectionRow("comfort", "reduceFlashes", "toggle", BOOL_VALUES, toggleFormat(YES_NO)),
		},
		reset = function(): any
			return { comfort = DEFAULTS.comfort }
		end,
	},
	{
		id = "Cinematics",
		rows = {
			{
				id = "cinematics",
				kind = "choice",
				values = enumValues(Enums.Cinematics),
				format = enumFormat(VALUES.Cinematics),
				get = function(settings: Settings): any
					return settings.cinematics
				end,
				patch = function(_: Settings, value: any): any
					return { cinematics = value }
				end,
			},
			{
				id = "replayOpening",
				kind = "choice",
				action = function()
					runReplayOpening()
				end,
				visible = function(_: Settings): boolean
					return replayOpening ~= nil
				end,
			},
			fastOpenRow(),
		},
		reset = cinematicsReset,
	},
	{
		-- Lot V1-5 : « Jouer seul » sur un serveur public, « Rejoindre un serveur public » sur un serveur réservé (UI/SoloUi).
		id = "Session",
		rows = {
			{
				id = "soloPlay",
				kind = "choice",
				actionText = S.Go,
				action = function()
					SoloUi.Request()
				end,
				visible = function(_: Settings): boolean
					return not SoloUi.IsSolo()
				end,
			},
			{
				id = "publicJoin",
				kind = "choice",
				actionText = S.Go,
				action = function()
					SoloUi.Request()
				end,
				visible = function(_: Settings): boolean
					return SoloUi.IsSolo()
				end,
			},
			snowballHitsRow(),
		},
		reset = function(): any
			return { social = { snowballHits = DEFAULTS.social.snowballHits } }
		end,
	},
	{
		id = "Geek",
		rows = {
			{
				id = "geek",
				kind = "choice",
				values = enumValues(Enums.Geek),
				format = enumFormat(VALUES.Geek),
				get = function(settings: Settings): any
					return settings.geek
				end,
				patch = function(_: Settings, value: any): any
					return { geek = value }
				end,
			},
			{ id = "fps", kind = "info", visible = geekVisible, info = fpsText },
			{ id = "ping", kind = "info", visible = geekVisible, info = pingText },
			{ id = "memory", kind = "info", visible = geekVisible, info = memoryText },
			{
				id = "robloxLevel",
				kind = "info",
				visible = geekVisible,
				info = function(): string
					return Strings.SettingsRobloxLevel(robloxQualityLevel())
				end,
			},
		},
		reset = function(): any
			return { geek = DEFAULTS.geek }
		end,
	},
}

-- ===== Échelle et mise en page =====

-- Facteur du réglage « Taille de l'interface » pour l'appareil actif (Auto : selon l'appareil).
local function preferenceFactor(settings: Settings): number
	local preference = deviceValue(settings.ui.scale, device)
	if preference == Enums.UiScale.Auto then
		return AUTO_FACTORS[device]
	end
	return SCALE_FACTORS[preference] or 1
end

local function computeScale(settings: Settings): number
	local gui = screen
	if gui == nil then
		return uiScale
	end
	local size = gui.AbsoluteSize
	local fit = math.min(size.X / REF_W, size.Y / REF_H)
	return math.clamp(fit * preferenceFactor(settings), MIN_SCALE, MAX_SCALE)
end

local function applyLayout(settings: Settings)
	local gui, frame, scaler, box = screen, root, rootScale, panel
	if gui == nil or frame == nil or scaler == nil or box == nil then
		return
	end
	if gui.AbsoluteSize.X <= 0 or gui.AbsoluteSize.Y <= 0 then
		return -- écran pas encore mesuré : AbsoluteSize changera et relancera la mise en page
	end
	local scale = computeScale(settings)
	scaler.Scale = scale
	frame.Size = UDim2.fromScale(1 / scale, 1 / scale)
	local refW, refH = gui.AbsoluteSize.X / scale, gui.AbsoluteSize.Y / scale
	local margin = if device == "Gamepad" then 0.05 else 0.03 -- zone sûre TV (STYLE_GUIDE §5)
	box.Size =
		UDim2.fromOffset(math.min(refW * (1 - 2 * margin), PANEL_MAX_W), math.min(refH * (1 - 2 * margin), PANEL_MAX_H))
	box.BackgroundTransparency = 0 -- carnet : papier opaque (le papier translucide sur la neige ne se lit pas)
	local gRoot, gScale = geekRoot, geekScale
	if gRoot and gScale then
		gScale.Scale = scale
		gRoot.Size = UDim2.fromScale(1 / scale, 1 / scale)
	end
	if scale ~= uiScale then
		uiScale = scale
		SettingsScreen.UiScaleChanged:Fire(scale)
	end
end

local function applyTextFactor()
	local factor = readTextFactor()
	if factor == textFactor then
		return
	end
	textFactor = factor
	for label, base in textBases do
		if label.Parent ~= nil then
			sized(label :: any, base)
		else
			textBases[label] = nil
		end
	end
end

-- ===== Messages du pied d'écran =====

-- Le message remplace les aides de touches pendant STATUS_SECONDS.
local function showStatus(text: string, isError: boolean?)
	local status, hints = statusText, hintsFrame
	if status == nil or hints == nil then
		return
	end
	statusToken += 1
	local token = statusToken
	status.Text = text
	status.TextColor3 = if isError then C.SignalText else C.Pine
	status.Visible = true
	hints.Visible = false
	task.delay(STATUS_SECONDS, function()
		if statusToken == token then
			status.Visible = false
			hints.Visible = true
		end
	end)
end

-- ===== Icônes de touches =====

local function keyBadge(parent: Instance, keyCode: Enum.KeyCode, fallback: string, order: number): KeyBadge
	local frame = make("Frame", {
		Name = "Key" .. keyCode.Name,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = order,
	}, parent) :: Frame
	local image = make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(40, 40),
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, frame) :: ImageLabel
	local text = textLabel(frame, {
		Text = fallback,
		FontFace = Theme.Fonts.Bold,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		BackgroundTransparency = 0,
		BackgroundColor3 = K.LeatherDark,
		TextColor3 = K.Stitch,
		Visible = false,
	}, SIZES.Small)
	corner(text, 8)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, text)
	local badge = { frame = frame, image = image, text = text, keyCode = keyCode, fallback = fallback }
	table.insert(badges, badge)
	return badge
end

-- Icônes officielles de la manette (PS5, Xbox) ; repli : nom du bouton ; rien hors manette.
local function refreshBadges()
	local gamepad = device == "Gamepad"
	for _, badge in badges do
		badge.frame.Visible = gamepad
		if gamepad then
			local ok, image = pcall(function()
				return UserInputService:GetImageForKeyCode(badge.keyCode)
			end)
			local hasImage = ok and typeof(image) == "string" and image ~= ""
			badge.image.Image = if hasImage then image :: string else ""
			badge.image.Visible = hasImage
			badge.text.Visible = not hasImage
		end
	end
	for _, label in gamepadHints do
		label.Visible = gamepad
	end
	if topClose then
		topClose.set(device)
	end
	local hint = hintText
	if hint then
		hint.Visible = not gamepad
		hint.Text = if device == "KeyboardMouse" then S.KeyboardHint elseif device == "Touch" then S.TouchHint else ""
	end
end

-- ===== Lignes =====

local function rowText(spec: RowSpec): { label: string, help: string }
	return spec.text or ROWS[spec.id] or { label = spec.id, help = "" }
end

local function rowLabel(spec: RowSpec): string
	local text = rowText(spec).label
	if spec.perDevice then
		text ..= ` ({(S.Devices :: any)[device]})`
	end
	return text
end

local function indexOf(values: { any }, value: any): number
	for index, item in values do
		if item == value then
			return index
		end
	end
	if typeof(value) == "number" then
		local best, bestDistance = 1, math.huge
		for index, item in values do
			if typeof(item) == "number" and math.abs(item - value) < bestDistance then
				best, bestDistance = index, math.abs(item - value)
			end
		end
		return best
	end
	return 1
end

local function setFocus(widget: RowWidget?)
	local previous = focused
	if previous == widget then
		return
	end
	if previous and previous.button.Parent ~= nil then
		previous.stroke.Enabled = false
		previous.mark.Visible = false
		previous.label.FontFace = Theme.Fonts.Medium
		if previous.spec.kind ~= "info" then
			previous.help.Visible = false
		end
	end
	focused = widget
	if widget then
		widget.mark.Visible = true
		widget.label.FontFace = Theme.Fonts.Bold
		widget.help.Visible = true
	end
end

local function refreshWidget(widget: RowWidget, settings: Settings)
	local spec = widget.spec
	widget.label.Text = rowLabel(spec)
	if spec.kind == "info" then
		local info = spec.info
		widget.value.Text = if info then info(settings) else ""
		return
	end
	if spec.action then
		widget.value.Text = spec.actionText or S.Watch or ""
		local prevArrow, nextArrow = widget.prev, widget.next -- ligne d'action : pas de flèches
		if prevArrow then
			prevArrow.Visible = false
		end
		if nextArrow then
			nextArrow.Visible = false
		end
		return
	end
	local values, get, format = spec.values, spec.get, spec.format
	if values == nil or get == nil then
		return
	end
	local value = get(settings, device)
	widget.value.Text = if format then format(value, settings) else tostring(value)
	local index = indexOf(values, value)
	local fill = widget.fill
	if fill then
		local ratio = if #values > 1 then (index - 1) / (#values - 1) else 1
		fill.Size = UDim2.fromScale(ratio, 1)
	end
	-- Flèches atténuées aux bornes (les bascules et les listes tournent avec Croix ; pas les flèches).
	local wraps = spec.kind == "toggle"
	local prev, nextButton = widget.prev, widget.next
	if prev then
		prev.TextTransparency = if not wraps and index <= 1 then 0.7 else 0
	end
	if nextButton then
		nextButton.TextTransparency = if not wraps and index >= #values then 0.7 else 0
	end
end

local function refreshValues(settings: Settings)
	for _, widget in widgets do
		refreshWidget(widget, settings)
	end
end

local function refreshInfoRows()
	local settings: Settings? = nil
	for _, widget in widgets do
		if widget.spec.kind == "info" then
			settings = settings or current()
			refreshWidget(widget, settings :: Settings)
		end
	end
end

local function apply(widget: RowWidget, patch: any): boolean
	local c = controller
	if c == nil then
		return false
	end
	local ok, reason = c.Set(patch)
	if ok then
		Feedback.Play("UiConfirm", { gui = widget.value })
		return true
	end
	Feedback.Play("Refuse", { gui = widget.button })
	showStatus(S.RefusedPrefix .. (if reason == "NotLoaded" then S.NotLoaded else S.Invalid), true)
	return false
end

-- Change la valeur d'une ligne : delta = -1 | 1 ; `wrap` : revenir au début après la dernière valeur.
local function stepRow(widget: RowWidget, delta: number, wrap: boolean): boolean
	local spec = widget.spec
	local action = spec.action
	if action then
		-- Ligne d'action : seule la validation (Croix, clic : `wrap`) la déclenche, jamais les flèches.
		if wrap then
			action()
		end
		return false
	end
	local values, get, patch = spec.values, spec.get, spec.patch
	if values == nil or get == nil or patch == nil or #values == 0 then
		return false
	end
	local settings = current()
	local value = get(settings, device)
	local index = indexOf(values, value)
	local target = index + delta
	if wrap or spec.kind == "toggle" then
		target = (target - 1) % #values + 1
	else
		target = math.clamp(target, 1, #values)
	end
	local newValue = values[target]
	if newValue == value then
		return false
	end
	return apply(widget, patch(settings, newValue, device))
end

local function arrowButton(parent: Instance, text: string, props: { [string]: any }): TextButton
	-- Flèche dessinée à même le papier (◀ ▶ en laiton foncé), sans pavé autour (passe anti-IA, MENUS_V2 §9).
	local button = make("TextButton", {
		Text = text,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = K.GoldInk,
		BackgroundTransparency = 1,
		AutoButtonColor = true,
		Selectable = false, -- la manette sélectionne la ligne entière
		Size = UDim2.fromOffset(ARROW_W - 8, 48),
		AnchorPoint = Vector2.new(0, 0.5),
	}, parent) :: TextButton
	for key, value in props do
		(button :: any)[key] = value
	end
	sized(button, SIZES.Subtitle)
	corner(button, 10)
	return button
end

local function createRow(spec: RowSpec, order: number, parent: ScrollingFrame): RowWidget
	local interactive = spec.kind ~= "info"
	local button = make("TextButton", {
		Name = spec.id,
		LayoutOrder = order,
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1, -- passe anti-IA : pas de carte ; un trait de crayon sépare les lignes
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Selectable = interactive,
		Active = interactive,
		SelectionImageObject = hiddenSelection,
	}, parent) :: TextButton
	corner(button, 12)
	local stroke = make("UIStroke", {
		Color = C.Lantern,
		Thickness = 3,
		Enabled = false,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, button) :: UIStroke
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = Enum.FillDirection.Vertical,
	}, button)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 4),
	}, button)

	local top = make("Frame", {
		Name = "Top",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, ROW_H),
		LayoutOrder = 1,
	}, button) :: Frame
	local mark = textLabel(top, {
		Name = "Mark",
		Text = "▶",
		FontFace = Theme.Fonts.Bold,
		TextColor3 = K.GoldInk,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -20, 0.5, 0),
		Size = UDim2.fromOffset(18, 24),
		Visible = false,
	}, SIZES.Small)
	local label = textLabel(top, {
		Name = "Label",
		Text = rowLabel(spec),
		Size = UDim2.fromScale(0.52, 1),
		TextColor3 = if interactive then C.Snow else C.Frost,
	}, SIZES.Body)

	local valueArea = make("Frame", {
		Name = "Value",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.52, 0),
		Size = UDim2.fromScale(0.48, 1),
	}, top) :: Frame
	local value: TextLabel
	local fill: Frame? = nil
	local prev: TextButton? = nil
	local nextButton: TextButton? = nil
	if interactive then
		prev = arrowButton(valueArea, "◀", { Name = "Prev", Position = UDim2.new(0, 0, 0.5, 0) })
		nextButton = arrowButton(valueArea, "▶", {
			Name = "Next",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
		})
		-- Un seul signe par réglage (MENUS_V2 §9) : la valeur écrite, sans jauge en plus.
		value = textLabel(valueArea, {
			Name = "Text",
			FontFace = Theme.Fonts.Bold,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(ARROW_W, 0),
			Size = UDim2.new(1, -2 * ARROW_W, 1, 0),
		}, SIZES.Body)
	else
		value = textLabel(valueArea, {
			Name = "Text",
			FontFace = Theme.Fonts.Bold,
			TextXAlignment = Enum.TextXAlignment.Right,
			Size = UDim2.fromScale(1, 1),
			TextColor3 = C.Glacier,
		}, SIZES.Body)
	end

	local help = textLabel(button, {
		Name = "Help",
		Text = rowText(spec).help,
		TextColor3 = C.Frost,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Visible = not interactive, -- lignes d'information : explication toujours visible
	}, SIZES.Small)
	make("UIPadding", { PaddingBottom = UDim.new(0, 8) }, help)
	make("Frame", {
		Name = "Pencil",
		LayoutOrder = 3,
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = K.InkSoft,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
	}, button)

	local widget: RowWidget = {
		spec = spec,
		button = button,
		label = label,
		value = value,
		help = help,
		stroke = stroke,
		mark = mark,
		fill = fill,
		prev = prev,
		next = nextButton,
	}

	if interactive then
		button.Activated:Connect(function()
			setFocus(widget)
			stepRow(widget, 1, true)
		end)
		button.SelectionGained:Connect(function()
			setFocus(widget)
		end)
		button.MouseEnter:Connect(function()
			if device == "KeyboardMouse" then
				setFocus(widget)
			end
		end)
		if prev then
			prev.Activated:Connect(function()
				setFocus(widget)
				stepRow(widget, -1, false)
			end)
		end
		if nextButton then
			nextButton.Activated:Connect(function()
				setFocus(widget)
				stepRow(widget, 1, false)
			end)
		end
	end
	return widget
end

local function visibleRows(tab: TabSpec, settings: Settings): { RowSpec }
	local out = {}
	for _, spec in tab.rows do
		local visible = spec.visible
		if visible == nil or visible(settings) then
			table.insert(out, spec)
		end
	end
	return out
end

local function signatureOf(rows: { RowSpec }): string
	local ids = table.create(#rows)
	for index, spec in rows do
		ids[index] = spec.id
	end
	return `{currentTab}:{table.concat(ids, ",")}`
end

local function firstInteractive(): RowWidget?
	for _, widget in widgets do
		if widget.spec.kind ~= "info" then
			return widget
		end
	end
	return nil
end

local function ownsSelection(): boolean
	local selected = GuiService.SelectedObject
	local gui = screen
	return selected ~= nil and gui ~= nil and selected:IsDescendantOf(gui)
end

-- Manette : sélectionne la ligne `keepId` si elle existe, sinon la première ligne réglable.
local function selectRow(keepId: string?)
	local target: RowWidget? = nil
	if keepId then
		for _, widget in widgets do
			if widget.spec.id == keepId and widget.spec.kind ~= "info" then
				target = widget
				break
			end
		end
	end
	target = target or firstInteractive()
	if target then
		setFocus(target)
		if device == "Gamepad" and isOpen then
			GuiService.SelectedObject = target.button
		end
	end
end

local function buildRows(settings: Settings)
	local scroll = list
	if scroll == nil then
		return
	end
	local keepId = if focused then focused.spec.id else nil
	focused = nil
	for _, widget in widgets do
		widget.button:Destroy()
	end
	table.clear(widgets)
	for label in textBases do
		if label.Parent == nil or not label:IsDescendantOf(game) then
			textBases[label] = nil
		end
	end
	local rows = visibleRows(TABS[currentTab], settings)
	for index, spec in rows do
		table.insert(widgets, createRow(spec, index, scroll))
	end
	builtSignature = signatureOf(rows)
	refreshValues(settings)
	selectRow(keepId)
end

local function refreshTabs()
	for index, button in tabButtons do
		local active = index == currentTab
		-- Onglets en mots sur le bois (Play du 2026-12-10) : pas de boîte ; l'onglet choisi en laiton clair, souligné.
		button.TextColor3 = if active then K.BrassLight else K.Stitch
		button.FontFace = CarnetTheme.Fonts.Hand
		button.BackgroundTransparency = 1
		local underline = button:FindFirstChild("Underline") :: Frame?
		if underline then
			underline.Visible = active
		end
	end
end

-- ===== Infos techniques (mode geek) =====

local function readPing(): number
	local ok, seconds = pcall(function()
		return player:GetNetworkPing()
	end)
	if ok and typeof(seconds) == "number" then
		return math.floor(seconds * 1000 + 0.5)
	end
	return -1
end

local function readMemory(): number
	local ok, megabytes = pcall(function()
		return Stats:GetTotalMemoryUsageMb()
	end)
	if ok and typeof(megabytes) == "number" then
		return math.floor(megabytes + 0.5)
	end
	return -1
end

local function refreshGeek(settings: Settings?)
	local label = geekLabel
	local gui = geekScreen
	if label == nil or gui == nil then
		return
	end
	local mode = (settings or current()).geek
	gui.Enabled = mode ~= Enums.Geek.Off
	if mode == Enums.Geek.Detailed then
		local rows = S.Rows :: any
		label.Text = table.concat({
			`{rows.fps.label} : {fpsText()}`,
			`{rows.ping.label} : {pingText()}`,
			`{rows.memory.label} : {memoryText()}`,
			`{rows.robloxLevel.label} : {Strings.SettingsRobloxLevel(robloxQualityLevel())}`,
		}, "\n")
	else
		label.Text = Strings.SettingsGeekLine(fpsText(), pingText(), memoryText())
	end
end

local function needSampler(settings: Settings): boolean
	return settings.geek ~= Enums.Geek.Off or (isOpen and TABS[currentTab].id == "Geek")
end

-- Mesure seulement quand c'est affiché (aucun coût quand le mode geek est désactivé).
local function updateSampler(settings: Settings)
	local need = needSampler(settings)
	if need and sampler == nil then
		local frames, started = 0, os.clock()
		sampler = RunService.RenderStepped:Connect(function()
			frames += 1
			local now = os.clock()
			if now - started >= 1 then
				geekStats.fps = math.floor(frames / (now - started) + 0.5)
				geekStats.ping = readPing()
				geekStats.memory = readMemory()
				frames, started = 0, now
				refreshGeek(nil)
				refreshInfoRows()
			end
		end)
	elseif not need and sampler then
		(sampler :: RBXScriptConnection):Disconnect()
		sampler = nil
	end
end

-- ===== Onglets, réinitialisation =====

local function switchTab(index: number)
	local count = #TABS
	local target = (index - 1) % count + 1
	if target == currentTab then
		return
	end
	currentTab = target
	focused = nil
	resetArmedUntil = 0
	refreshTabs()
	local settings = current()
	buildRows(settings)
	local scroll = list
	if scroll then
		scroll.CanvasPosition = Vector2.zero
	end
	updateSampler(settings)
	Feedback.Play("UiConfirm", { gui = tabButtons[currentTab] })
end

local function requestReset()
	local now = os.clock()
	if now >= resetArmedUntil then
		resetArmedUntil = now + RESET_CONFIRM_SECONDS
		showStatus(S.ResetConfirm, false)
		Feedback.Play("UiConfirm")
		return
	end
	resetArmedUntil = 0
	local c = controller
	if c == nil then
		return
	end
	local ok, reason = c.Set(TABS[currentTab].reset(current(), device))
	if ok then
		showStatus(S.ResetDone, false)
		Feedback.Play("UiConfirm")
	else
		Feedback.Play("Refuse")
		showStatus(S.RefusedPrefix .. (if reason == "NotLoaded" then S.NotLoaded else S.Invalid), true)
	end
end

-- ===== Réactions =====

local function onSettingsChanged(settings: Settings)
	applyLayout(settings)
	if initialized and isOpen then
		local rows = visibleRows(TABS[currentTab], settings)
		if signatureOf(rows) ~= builtSignature then
			buildRows(settings)
		else
			refreshValues(settings)
		end
	end
	refreshGeek(settings)
	updateSampler(settings)
end

local function onDeviceChanged()
	local newDevice = readDevice()
	if newDevice == device then
		return
	end
	device = newDevice
	local settings = current()
	applyLayout(settings)
	refreshBadges()
	if isOpen then
		refreshValues(settings)
		if device == "Gamepad" then
			selectRow(if focused then focused.spec.id else nil)
		elseif ownsSelection() then
			GuiService.SelectedObject = nil
		end
	end
end

-- Ligne visée par la croix ou les flèches : sélection manette, sinon ligne survolée (clavier-souris).
local function targetRow(): RowWidget?
	local selected = GuiService.SelectedObject
	if selected then
		for _, widget in widgets do
			if widget.button == selected then
				return widget
			end
		end
	end
	if device ~= "Gamepad" then
		return focused
	end
	return nil
end

local function startRepeat(widget: RowWidget, delta: number, key: Enum.KeyCode)
	repeatToken += 1
	local token = repeatToken
	heldKey = key
	stepRow(widget, delta, false)
	if widget.spec.kind ~= "range" then
		return
	end
	task.delay(REPEAT_DELAY, function()
		while repeatToken == token and isOpen do
			if not stepRow(widget, delta, false) then
				break
			end
			task.wait(REPEAT_INTERVAL)
		end
	end)
end

local function onInputBegan(input: InputObject, processed: boolean?)
	if not isOpen or NewsPage.OwnsInput() then
		return -- page « Nouveautés » par-dessus : ses touches (Rond, L1 / R1) ne touchent pas cet écran
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonR1 then
		switchTab(currentTab + 1)
	elseif key == Enum.KeyCode.ButtonL1 then
		switchTab(currentTab - 1)
	elseif key == Enum.KeyCode.ButtonB then
		SettingsScreen.Close()
	elseif key == Enum.KeyCode.Backspace and not processed then
		SettingsScreen.Close() -- clavier : Échap est réservé par Roblox (MENUS_V2 §5.4)
	elseif key == Enum.KeyCode.ButtonX then
		requestReset()
	elseif key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.DPadRight then
		local widget = targetRow()
		if widget then
			startRepeat(widget, if key == Enum.KeyCode.DPadLeft then -1 else 1, key)
		end
	elseif (key == Enum.KeyCode.Left or key == Enum.KeyCode.Right) and device == "KeyboardMouse" then
		local widget = targetRow()
		if widget then
			startRepeat(widget, if key == Enum.KeyCode.Left then -1 else 1, key)
		end
	end
end

local function onInputEnded(input: InputObject)
	if heldKey ~= nil and input.KeyCode == heldKey then
		heldKey = nil
		repeatToken += 1
	end
end

-- ===== Construction =====

local function footerButton(
	parent: Instance,
	name: string,
	text: string,
	keyCode: Enum.KeyCode,
	fallback: string,
	order: number
): TextButton
	local button = make("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = true,
		Selectable = false, -- manette : Carré / Rond directement
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.2,
		Size = UDim2.fromOffset(0, 48),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = order,
	}, parent) :: TextButton
	corner(button, 12)
	make("UIStroke", { Color = C.Frost, Thickness = 1, Transparency = 0.5 }, button)
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 16) }, button)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, button)
	keyBadge(button, keyCode, fallback, 1)
	textLabel(button, {
		Text = text,
		FontFace = Theme.Fonts.Bold,
		Size = UDim2.fromOffset(0, 48),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 2,
	}, SIZES.Small)
	return button
end

local function build(playerGui: PlayerGui)
	local gui = make("ScreenGui", {
		Name = "MET_Settings",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 20, -- au-dessus du HUD
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	end)
	screen = gui

	hiddenSelection = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })

	-- Voile derrière le panneau (le décor reste visible).
	make("Frame", {
		Name = "Backdrop",
		BackgroundColor3 = K.LeatherDark,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		Active = true, -- les clics ne traversent pas vers le monde
	}, gui)

	local frame =
		make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui) :: Frame
	root = frame
	rootScale = make("UIScale", { Scale = 1 }, frame)

	local box = make("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(PANEL_MAX_W, PANEL_MAX_H),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Theme.PanelTransparency,
	}, frame) :: Frame
	panel = box
	corner(box, 16)
	make("UIStroke", { Color = C.Frost, Thickness = 1, Transparency = 0.6 }, box)
	CarnetKit.DressPanel(box, B.PlankGap, 3) -- contour existant recoloré (joint sombre)
	local shade = box:FindFirstChild("PaperShade")
	if shade then
		shade:Destroy() -- le dégradé du papier assombrirait le bois
	end
	-- Planches sous tout le reste (le cadre a une UIPadding de 20 / 14 : les planches la compensent).
	local planks = MenuKit.Planks(box, {
		Position = UDim2.fromOffset(-13, -7),
		Size = UDim2.new(1, 26, 1, 14),
	}, 0)
	-- Feuille de papier épinglée sous la liste et le pied de page (encre foncée lisible, comme avant).
	local sheetTop = 7 + HEADER_H + GAP + TABS_H + GAP - 6
	local sheet = make("Frame", {
		Name = "Sheet",
		Position = UDim2.fromOffset(5, sheetTop), -- 8 px plus large que le contenu de chaque côté
		Size = UDim2.new(1, -10, 1, -(sheetTop + 3)),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, planks) :: Frame
	corner(sheet, 3)
	make("UIGradient", {
		Color = ColorSequence.new(K.PaperLight, K.Paper),
		Rotation = 90,
	}, sheet)
	make("UIStroke", { Color = K.PaperEdge, Thickness = 1.5 }, sheet)
	for _, x in { 0, 1 } do
		MenuKit.Pin(sheet, UDim2.new(x, if x == 0 then 10 else -10, 0, 8), 3)
	end
	box.BackgroundColor3 = B.Frame
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
		PaddingTop = UDim.new(0, 14),
		PaddingBottom = UDim.new(0, 14),
	}, box)

	-- En-tête.
	local title = textLabel(box, {
		Name = "Title",
		Text = S.Title,
		Size = UDim2.new(1, -190, 0, HEADER_H),
		ZIndex = 2,
	}, 60) -- titre énorme (MENUS_V2 §9, Play du 2026-12-10)
	MenuKit.Engrave(title) -- titre crème cerné sur la planche du haut (taille de texte préférée gardée)
	topClose = MenuKit.CloseButton(
		box,
		{
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0, HEADER_H / 2),
			ZIndex = 3,
		},
		B.Frame,
		function()
			SettingsScreen.Close()
		end
	)

	-- Onglets : [L1] onglets [R1].
	local tabsBar = make("Frame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, HEADER_H + GAP),
		Size = UDim2.new(1, 0, 0, TABS_H),
	}, box) :: Frame
	local l1 = keyBadge(tabsBar, Enum.KeyCode.ButtonL1, S.Keys.L1, 1)
	l1.frame.Position = UDim2.new(0, 0, 0.5, -20)
	local r1 = keyBadge(tabsBar, Enum.KeyCode.ButtonR1, S.Keys.R1, 3)
	r1.frame.AnchorPoint = Vector2.new(1, 0)
	r1.frame.Position = UDim2.new(1, 0, 0.5, -20)
	local tabsRow = make("Frame", {
		Name = "Row",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(56, 0),
		Size = UDim2.new(1, -112, 1, 0),
	}, tabsBar) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, tabsRow)
	local tabCount = #TABS
	for index, tab in TABS do
		local tabButton = make("TextButton", {
			Name = tab.id,
			Text = (S.Tabs :: any)[tab.id],
			TextScaled = true,
			FontFace = Theme.Fonts.Medium,
			TextColor3 = C.Frost,
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Selectable = false, -- manette : L1 / R1
			LayoutOrder = index,
			Size = UDim2.new(1 / tabCount, -6, 1, 0),
		}, tabsRow) :: TextButton
		corner(tabButton, 10)
		make("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 14 }, tabButton)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 12),
		}, tabButton)
		make("Frame", {
			Name = "Underline",
			BackgroundColor3 = K.BrassLight,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, 8),
			Size = UDim2.new(0.8, 0, 0, 3),
			Visible = false,
		}, tabButton)
		tabButton.Activated:Connect(function()
			switchTab(index)
		end)
		table.insert(tabButtons, tabButton)
	end

	-- Liste des réglages (seule zone sélectionnable à la manette ; sortie bloquée aux bords).
	local top = HEADER_H + GAP + TABS_H + GAP
	local scroll = make("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, top),
		Size = UDim2.new(1, 0, 1, -(top + FOOTER_H + GAP)),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.Frost,
		Selectable = false,
		SelectionGroup = true,
		SelectionBehaviorUp = Enum.SelectionBehavior.Stop,
		SelectionBehaviorDown = Enum.SelectionBehavior.Stop,
		SelectionBehaviorLeft = Enum.SelectionBehavior.Stop,
		SelectionBehaviorRight = Enum.SelectionBehavior.Stop,
	}, box) :: ScrollingFrame
	list = scroll
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, scroll)
	make(
		"UIPadding",
		{ PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) },
		scroll
	)

	-- Pied : aides (ou message) à gauche, boutons à droite.
	local footer = make("Frame", {
		Name = "Footer",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, FOOTER_H),
	}, box) :: Frame
	-- Marges dans la feuille (Play du 2026-12-09 : « Clic ou flèches… » collé au bord gauche).
	make("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 8) }, footer)
	local hints = make("Frame", {
		Name = "Hints",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(0.5, 1),
	}, footer) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, hints)
	hintsFrame = hints
	-- Manette : [L1][R1] Onglet · [croix dir.] Régler ; autres appareils : une phrase (DeviceHint).
	keyBadge(hints, Enum.KeyCode.ButtonL1, S.Keys.L1, 1)
	keyBadge(hints, Enum.KeyCode.ButtonR1, S.Keys.R1, 2)
	local function hintLabel(name: string, text: string, order: number): TextLabel
		local label = textLabel(hints, {
			Name = name,
			Text = text,
			Size = UDim2.fromOffset(0, 40),
			AutomaticSize = Enum.AutomaticSize.X,
			TextTruncate = Enum.TextTruncate.None,
			LayoutOrder = order,
		}, SIZES.Small)
		table.insert(gamepadHints, label)
		return label
	end
	hintLabel("TabText", S.TabHint, 3)
	keyBadge(hints, Enum.KeyCode.DPadLeft, S.Keys.DPad, 4)
	hintLabel("AdjustText", S.AdjustHint, 5)
	hintText = textLabel(hints, {
		Name = "DeviceHint",
		Text = "",
		TextColor3 = C.Frost,
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 6,
	}, SIZES.Small)
	statusText = textLabel(footer, {
		Name = "Status",
		Text = "",
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		Size = UDim2.fromScale(0.5, 1),
		Visible = false,
	}, SIZES.Small)

	local buttons = make("Frame", {
		Name = "Buttons",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromScale(0.5, 1),
	}, footer) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	}, buttons)
	local resetButton = footerButton(buttons, "Reset", S.Reset, Enum.KeyCode.ButtonX, S.Keys.Square, 1)
	resetButton.Activated:Connect(requestReset)
	local closeButton = footerButton(buttons, "Close", S.Close, Enum.KeyCode.ButtonB, S.Keys.Circle, 2)
	closeButton.Modal = true -- libère la souris en vue à la première personne
	closeButton.Activated:Connect(function()
		SettingsScreen.Close()
	end)
	-- Survol (0,08 s + tic plus doux) et pression du socle sur les onglets et les boutons du pied.
	for _, button in tabButtons do
		MenuKit.Interactive(button)
	end
	MenuKit.Interactive(resetButton)
	MenuKit.Interactive(closeButton)

	gui.Parent = playerGui

	-- Infos techniques (mode geek) : coin haut droit, hors de l'écran Paramètres.
	local geekGui = make("ScreenGui", {
		Name = "MET_GeekInfo",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		DisplayOrder = 4,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(geekGui :: any).ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	end)
	geekScreen = geekGui
	local gRoot =
		make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, geekGui) :: Frame
	geekRoot = gRoot
	geekScale = make("UIScale", { Scale = 1 }, gRoot)
	local gLabel = textLabel(gRoot, {
		Name = "Info",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.97, 0, 0.03, 0),
		Size = UDim2.fromOffset(0, 0),
		AutomaticSize = Enum.AutomaticSize.XY,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.None,
		BackgroundColor3 = C.Night,
		BackgroundTransparency = readPanelTransparency(),
		TextColor3 = C.Snow,
		Text = "",
	}, SIZES.Floor)
	corner(gLabel, 10)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 6),
	}, gLabel)
	geekLabel = gLabel
	geekGui.Parent = playerGui

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		applyLayout(current())
	end)
	refreshTabs()
	refreshBadges()
end

-- ===== API publique =====

function SettingsScreen.Init(settingsController: Controller)
	if initialized then
		return
	end
	initialized = true
	controller = settingsController
	device = readDevice()
	textFactor = readTextFactor()
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui :: PlayerGui)

	settingsController.Changed:Connect(onSettingsChanged)
	UserInputService.InputBegan:Connect(onInputBegan)
	UserInputService.InputEnded:Connect(onInputEnded)
	UserInputService.LastInputTypeChanged:Connect(onDeviceChanged)
	pcall(function()
		UserInputService:GetPropertyChangedSignal("PreferredInput" :: any):Connect(onDeviceChanged)
	end)
	pcall(function()
		GuiService:GetPropertyChangedSignal("PreferredTextSize" :: any):Connect(applyTextFactor)
	end)
	pcall(function()
		GuiService:GetPropertyChangedSignal("PreferredTransparency" :: any):Connect(function()
			applyLayout(current())
		end)
	end)
	onSettingsChanged(current())
	-- Messages de « Jouer seul » : au pied de cet écran quand il est ouvert (sinon bandeau du HUD).
	SoloUi.SetStatusSink(function(text: string, isError: boolean): boolean
		if not isOpen then
			return false
		end
		showStatus(text, isError)
		return true
	end)
end

function SettingsScreen.IsOpen(): boolean
	return isOpen
end

function SettingsScreen.Open()
	local gui, box = screen, panel
	if not initialized or gui == nil or box == nil then
		warn("[SettingsScreen] Open avant Init : ignoré")
		return
	end
	if isOpen then
		return
	end
	isOpen = true
	device = readDevice()
	local settings = current()
	applyLayout(settings)
	refreshBadges()
	refreshTabs()
	buildRows(settings)
	updateSampler(settings)
	gui.Enabled = true
	local c = controller
	if c and not c.IsLoaded() then
		showStatus(S.Loading, false)
	end
	if reducedMotion() then
		box.Position = UDim2.fromScale(0.5, 0.5)
	else
		box.Position = UDim2.new(0.5, 0, 0.5, OPEN_OFFSET)
		TweenService:Create(box, OPEN_TWEEN, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	end
	Feedback.Play("UiConfirm")
	-- Léger flou du jeu derrière (UI/MenuBlur, docs/ui/MENU_BLUR.md) ; rendu tout seul si l'écran disparaît.
	MenuBlur.Hold("Settings", function(): boolean
		return isOpen and MenuBlur.Shown(gui)
	end)
	SettingsScreen.Opened:Fire()
end

function SettingsScreen.Close()
	local gui = screen
	if not isOpen or gui == nil then
		return
	end
	isOpen = false
	-- Page « Nouveautés » ouverte d'ici : elle se ferme avec cet écran (jamais une page orpheline par-dessus le jeu).
	if NewsPage.IsOpen() then
		NewsPage.Close()
	end
	repeatToken += 1
	heldKey = nil
	resetArmedUntil = 0
	if ownsSelection() then
		GuiService.SelectedObject = nil
	end
	setFocus(nil)
	gui.Enabled = false
	MenuBlur.Release("Settings")
	updateSampler(current())
	Feedback.Play("UiBack")
	SettingsScreen.Closed:Fire()
end

function SettingsScreen.Toggle()
	if isOpen then
		SettingsScreen.Close()
	else
		SettingsScreen.Open()
	end
end

-- Action de la ligne « Revoir les aides » (Lead : SpotlightController) ; nil = ligne cachée. fn() rend true si fait.
function SettingsScreen.SetReplayHints(fn: (() -> boolean)?)
	replayHints = fn
end

function SettingsScreen.SetReplayOpening(fn: (() -> boolean)?)
	replayOpening = fn
end

function SettingsScreen.GetUiScale(): number
	return uiScale
end

-- Seul facteur du réglage « Taille de l'interface » (1 ; 1,1 ; 1,2 ; 1,3), pour une interface en tailles relatives
-- (Scale) comme le HUD actuel : à multiplier par son propre UIScale.
function SettingsScreen.GetUiScalePreference(): number
	return preferenceFactor(current())
end

function SettingsScreen.GetEffectiveGraphics(): Graphics
	local settings = current()
	if settings.perf then
		return SettingsRules.PresetGraphics(Enums.Preset.Low, settings.graphics) or effectiveGraphics(settings)
	end
	return effectiveGraphics(settings)
end

return SettingsScreen
