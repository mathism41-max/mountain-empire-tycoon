--!strict
-- BootScreen : séquence au démarrage « comme dans les grands jeux » : avertissement « flashs lumineux » (1re partie), écran de chargement (titre, station la nuit qui défile doucement, piste de progression avec un petit skieur, conseils de jeu), puis, pour un joueur qui revient, sa station en direct avec son nom, ses étoiles, ses skieurs, le bandeau « Nouveautés » et le bouton « Jouer » qui pulse. Propriétaire : ui-ux.
-- Spécification : docs/ui/DEMARRAGE.md (demande du créateur du 2026-12-10, DEC-122). Règles pures : UI/BootRules ;
-- réglages et version : UI/BootConfig ; textes : Strings.Boot.
-- Retouches du 2026-12-10 (Play du Studio Director, décision du créateur) : chargement = conseils de jeu seulement
-- (annonces et secrets : page UI/NewsPage, ouverte par Triangle / N / clic sur le bandeau « NOUVEAU ») ; décor dessiné
-- caché sous l'avertissement et effacé quand la vraie station est derrière (étoiles, aurore légère, neige seulement) ;
-- tailles de texte de BootConfig.TextSizes, plafonds qui suivent l'échelle de l'écran (UI/TextCaps).
--
-- Déroulé :
-- 1. Show(deps) (Controllers/BootController.Init, le plus tôt possible) : noir de départ ; musique de nuit douce.
-- 1 bis. Voile de chargement plein écran (ReplicatedFirst/MET_LoadingVeil, 2026-12-10) par-dessus tout : rien n'est
--    décidé (avertissement, chargement visible) avant son fondu (Utilities/LoadingVeilRules.BootMayProceed).
-- 2. Profil lu (attribut CinematicsSeen) : avertissement si « FlashWarning » n'a jamais été vu (3 s, puis la suite
--    toute seule sauf si le joueur a commencé à choisir) ; « Réduire les flashs » règle Settings.comfort.reduceFlashes.
--    Test PS5 du 2026-12-12 (midi, « moins d'une seconde ») : les 3 s sont du temps VU (images rendues, une image
--    gelée par le chargement de la carte compte au plus 0,1 s : BootRules.WarningStep), comptées après un fondu
--    d'entrée ; fondu de sortie ; une pression ne ferme qu'après 0,75 s de lecture (BootConfig.WarningInputGuard).
-- 3. Chargement : progression RÉELLE (BootRules.Progress : jeu, profil, réglages, vallée, personnage, station, modèles
--    annoncés par le serveur, file de ContentProvider) ; jamais 100 % avant HandOff.
-- 4. HandOff(kind) (Controllers/CinematicController, après le chargement de la station) :
--    - "First" (nouveau joueur) : fondu au noir, rien d'autre (pas de « Jouer », pas de carte) ; Release() quand
--      l'ouverture démarre : le début guidé (DEC-110) reste exactement le même.
--    - "Return" : la station du joueur en direct derrière (caméra figée haute, petit travelling), carte de la station,
--      bandeau « Nouveautés » (une fois par version), « Jouer » qui pulse (cloche de remontée et musique qui monte),
--      départ tout seul après BootConfig.PlayAutoSeconds. Ensuite : carte « Pendant ton absence » puis cadeau du jour
--      (UI/Refonte, inchangé : ils attendent la fin de l'arrivée).
-- Tout est passable : Croix / Entrée / Espace / clic / toucher (astuce suivante, fin de l'attente minimale, Continuer,
-- Jouer). « Réduire les mouvements » (Motion.IsCalm) : aucun défilement, aucune neige qui tombe, aucun travelling,
-- aucune pulsation ; fondus courts seulement.
-- Affichage seulement : n'envoie rien au serveur sauf les « déjà vu » (deps.markSeen : file de SpotlightController,
-- Remote CinematicSeen existante) et le réglage « Réduire les flashs » (deps.settings.Set : SettingsController).
--
-- API :
--   BootScreen.Show(deps)                       -- une fois ; deps = { settings, markSeen, input }
--   BootScreen.HandOff(kind, options?): boolean -- yield ; false si l'écran n'est pas actif ; options = { root: BasePart? }
--   BootScreen.Release()                         -- efface le noir laissé par HandOff("First") (ou tout, garde-fou)
--   BootScreen.IsActive(): boolean
--   BootScreen.Preview(kind)                     -- démonstration (UI/LaunchUiDemo) : séquence complète sans contrôleur

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))
local Features = require(Shared:WaitForChild("Config"):WaitForChild("Features"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local CinematicRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local LoadingVeilRules = require(Shared:WaitForChild("Utilities"):WaitForChild("LoadingVeilRules"))

local BootConfig = require(script.Parent:WaitForChild("BootConfig"))
local BootRules = require(script.Parent:WaitForChild("BootRules"))
local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local FeedbackSounds = require(script.Parent:WaitForChild("FeedbackSounds"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local NewsPage = require(script.Parent:WaitForChild("NewsPage"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TextCaps = require(script.Parent:WaitForChild("TextCaps"))

export type HandOffKind = "First" | "Return"
export type Deps = {
	settings: any?, -- SettingsController (Get, IsLoaded, Set)
	markSeen: ((id: string) -> ())?, -- SpotlightController.MarkSeen
	input: any?, -- InputController (GetDevice, DeviceChanged)
	getUiScalePreference: (() -> number)?, -- réglage « Taille de l'interface » (MenuController.GetUiScale)
	preview: boolean?, -- démonstration : aucun envoi, aucune caméra
}
export type HandOffOptions = { root: BasePart? }

type Phase = "Off" | "Dark" | "Warning" | "Loading" | "Ready" | "Play" | "Black" | "Closing"
type Flake = { frame: Frame, x: number, speed: number, sway: number, phase: number, y: number }
type Chair = { frame: Frame, offset: number }

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local T = Strings.Boot
local SIZES = BootConfig.TextSizes
local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local make = Components.make

-- Constantes regroupées en tables (limite Luau de 200 locales de premier niveau, tools/code/check_top_locals.py).
local CONST = table.freeze({
	ORDER_BACKDROP = 60,
	ORDER_CONTENT = 61,
	ORDER_VEIL = 63,
	ORDER_WARNING = 64,
	RETURN_TITLE_Y = 0.16, -- titre du jeu au retour : remonté au-dessus de la plaque de la station
	TICK = 1 / 30, -- animations du décor et de la barre (écran de chargement seulement)
	GATHER_SECONDS = 0.25, -- relevé de l'état du chargement
	TRACK_SEGMENTS = 36,
	TRACK_W = 1000,
	TRACK_H = 56,
	CHAIR_LOOP_SECONDS = 26,
})
-- Couleurs du décor dessiné (nuit sur la station).
local ART = table.freeze({
	SKY_TOP = Color3.fromHex("0A1230"),
	SKY_MID = Color3.fromHex("1A2A58"),
	SKY_LOW = Color3.fromHex("3C4C80"),
	FAR_ROCK = Color3.fromHex("2B3A6A"),
	FAR_SNOW = Color3.fromHex("B9C8E6"),
	NEAR_ROCK = Color3.fromHex("18223F"),
	NEAR_SNOW = Color3.fromHex("DCE6F6"),
	GROUND_TOP = Color3.fromHex("D5E0F2"),
	GROUND_LOW = Color3.fromHex("8EA2C8"),
	PINE = Color3.fromHex("10241C"),
	CHALET = Color3.fromHex("3A2418"),
	WINDOW = Color3.fromHex("FFC66E"),
	CREAM = Color3.fromHex("F6EBD0"),
	JACKET = Color3.fromHex("B8352B"),
})

local player = Players.LocalPlayer

local BootScreen = {}

local deps: Deps = {}
local phase: Phase = "Off"
local shownAt = 0
local loadingShownAt: number? = nil
local skipRequested = false
local seen: { [string]: any }? = nil
local newPlayer = false
local warned = false -- avertissement montré (« déjà vu » à envoyer)
local warningResolved = false
local warningTouched = false
local warningOpenedAt = 0
local pendingReduce = false
local newsShown = false
local playPressed = false
local playReadyAt = math.huge
local handedOff = false
local progressShown = 0
local queueMax = 0
local lastGather = -math.huge
local loadState: BootRules.LoadState? = nil
local tips: { BootConfig.TipDef } = {}
local tipIndex = 0
local tipShownAt = 0
local tipSeconds = 4
local tipOnScreen = false -- astuce vraiment visible (chargement montré, voile levé) : son temps de lecture compte
local tipsSeen = 0 -- astuces montrées à l'écran depuis Show (celle en cours comprise) : BootConfig.MinTipsRead
local tipFadeToken = 0 -- fondu d'astuce en cours (une demande plus récente annule l'ancienne)
local connections: { any } = {} -- RBXScriptConnection ou connexion de Utilities/Signal (Disconnect)
local liveTweens: { Tween } = {}
local music: Sound? = nil
local cameraTween: Tween? = nil

-- Interface (créée par build).
local backdropGui: ScreenGui? = nil
local art: Frame? = nil
local scenery: Frame? = nil -- décor dessiné (montagnes, collines, sapins, chalets, télésiège, lune), dans `art`
local auroraFrame: Frame? = nil
local starFrames: { Frame } = {}
local liveShown = false -- vraie station en direct derrière : le décor dessiné ne revient jamais
local newsOpen = false -- page « Nouveautés » ouverte depuis le bandeau (le départ automatique attend)
local capsCleanups: { () -> () } = {}
local vignette: Frame? = nil
local content: Components.ScaledScreen? = nil
local veilGui: ScreenGui? = nil
local veil: Frame? = nil
local warningScreen: Components.ScaledScreen? = nil
local flakes: { Flake } = {}
local chairs: { Chair } = {}
local cableFrom = Vector2.new(0.6, 0.6)
local cableTo = Vector2.new(0.96, 0.34)
local layers: { { frame: Frame, amplitude: number, period: number } } = {}

local titleGroup: Frame
local tipCard: Frame
local tipKind: TextLabel
local tipKindTag: Frame
local tipText: TextLabel
local hintRow: Frame
local hintLabel: TextLabel
local hintBadge: RefonteKit.KeyBadge
local trackGroup: Frame
local stageLabel: TextLabel
local percentLabel: TextLabel
local segments: { Frame } = {}
local skier: Frame
local puffs: { Frame } = {}
local returnGroup: Frame
local stationName: TextLabel
local starsGlyphs: TextLabel
local starsText: TextLabel
local skiersText: TextLabel
local newsRibbon: Frame
local newsText: TextLabel
local newsOpenButton: TextButton
local newsBadge: RefonteKit.KeyBadge
local subtitleLabel: TextLabel
local playHolder: Frame
local playButton: TextButton
local playBadge: RefonteKit.KeyBadge
local autoLabel: TextLabel
local catcher: TextButton
local warnContinue: TextButton
local warnReduce: TextButton
local warnBadge: RefonteKit.KeyBadge
-- Avertissement (test PS5 du 2026-12-12, midi) : carte, groupe de fondu (CanvasGroup seulement pendant les fondus :
-- jamais flou une fois posée), minuteur, temps de lecture VU (BootRules.WarningStep), compte lancé après le fondu.
-- Regroupés en table (limite de 180 locales de premier niveau, tools/code/check_top_locals.py).
local warnUi = {
	card = nil :: Frame?,
	fader = nil :: CanvasGroup?,
	timer = nil :: Frame?,
	fill = nil :: Frame?,
	visible = 0, -- secondes de lecture vues (images rendues seulement)
	counting = false, -- fondu d'entrée fini : le temps de lecture compte
	token = 0, -- fondu en cours (un plus récent annule l'ancien)
}

-- ===== Petits outils =====

local function calm(): boolean
	local ok, value = pcall(Motion.IsCalm)
	return ok and value == true
end

local function tween(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out)
	local t = TweenService:Create(object, info, goal)
	t:Play()
	return t
end

-- Tween en boucle (décor, pulsation) : gardé pour être annulé à la fermeture.
local function loop(object: Instance, seconds: number, goal: { [string]: any })
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local t = TweenService:Create(object, info, goal)
	t:Play()
	table.insert(liveTweens, t)
end

local function device(): RefonteKit.Device
	return RefonteKit.Device(deps.input)
end

local function settingsTable(): any
	local s = deps.settings
	if s == nil then
		return nil
	end
	local ok, value = pcall(function()
		return s.Get()
	end)
	return if ok then value else nil
end

local function settingPercent(section: string, key: string, default: number): number
	local current = settingsTable()
	local part = if typeof(current) == "table" then current[section] else nil
	local value = if typeof(part) == "table" then part[key] else nil
	return if typeof(value) == "number" and value == value then math.clamp(value / 100, 0, 1) else default
end

local function settingsLoaded(): boolean
	local s = deps.settings
	if s == nil then
		return false
	end
	local ok, value = pcall(function()
		return s.IsLoaded()
	end)
	return ok and value == true
end

local function playerGui(): Instance
	return player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
end

local function idDeclared(id: string): boolean
	return table.find(Cinematics.SeenIds, id) ~= nil
end

local function flags(): { [string]: any }
	return Features :: any
end

-- Son court joué ici (Feedback est muet pendant l'arrivée, qui compte comme une cinématique) : clé de
-- UI/FeedbackSounds, réglage du joueur (Sons d'action, volume Effets), Tuning de la clé.
local function playSound(key: string, volume: number)
	local id = (FeedbackSounds :: any)[key]
	if typeof(id) ~= "string" or id == "" then
		return
	end
	local current = settingsTable()
	local audio = if typeof(current) == "table" then current.audio else nil
	if typeof(audio) == "table" and audio.actionSounds == false then
		return
	end
	local tuning = (FeedbackSounds.Tuning :: any)[key]
	local sound = Instance.new("Sound")
	sound.Name = "MET_BootSound"
	sound.SoundId = id
	sound.Volume = volume * settingPercent("audio", "effects", 0.8) * (if tuning then tuning.volume else 1)
	sound.PlaybackSpeed = if tuning then tuning.pitch else 1
	sound.Parent = SoundService
	sound:Play()
	task.delay(6, function()
		sound:Destroy()
	end)
end

-- ===== Musique de nuit (piste déjà utilisée par MusicController) =====

local function musicFactor(): number
	return settingPercent("audio", "music", 0.8)
end

local function startMusic()
	if music ~= nil or BootConfig.MusicId == "" then
		return
	end
	local sound = Instance.new("Sound")
	-- Même nom que la musique des cinématiques : MusicController se tait tant qu'elle existe (aucune double musique).
	sound.Name = "MET_CinematicMusic"
	sound.SoundId = BootConfig.MusicId
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = SoundService
	sound:Play()
	music = sound
	tween(sound, 2.5, { Volume = BootConfig.MusicLow * musicFactor() }, Enum.EasingStyle.Sine)
end

-- La musique s'en va : renommée tout de suite (MusicController reprend la sienne en fondu), puis éteinte.
-- `keepName` (nouveau joueur) : MusicController reste muet, l'ouverture arrive avec sa propre musique.
local function stopMusic(seconds: number, keepName: boolean?)
	local sound = music
	music = nil
	if sound == nil then
		return
	end
	if not keepName then
		sound.Name = "MET_BootMusicOut"
	end
	local t = tween(sound, seconds, { Volume = 0 }, Enum.EasingStyle.Sine)
	t.Completed:Connect(function()
		sound:Destroy()
	end)
end

-- ===== Décor : la station la nuit =====

local function diamond(parent: Instance, x: number, y: number, size: number, color: Color3, z: number): Frame
	return make("Frame", {
		Name = "Peak",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(size, size),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		Rotation = 45,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z,
	}, parent) :: Frame
end

-- Sommet : losange tourné ; son coin haut-gauche (local) devient la pointe : la neige y est posée en enfant.
local function mountain(parent: Instance, x: number, y: number, size: number, rock: Color3, snow: Color3, z: number)
	local peak = diamond(parent, x, y, size, rock, z)
	make("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new(rock:Lerp(Color3.new(1, 1, 1), 0.08), rock:Lerp(Color3.new(0, 0, 0), 0.25)),
	}, peak)
	make("Frame", {
		Name = "Snow",
		Size = UDim2.fromScale(0.3, 0.3),
		BackgroundColor3 = snow,
		BorderSizePixel = 0,
		ZIndex = z,
	}, peak)
end

-- Hauteur du haut d'une colline elliptique (centre cx, haut y0, demi-largeur a, demi-hauteur b) à l'abscisse x.
local function hillTop(x: number, cx: number, y0: number, a: number, b: number): number
	local u = math.clamp((x - cx) / a, -1, 1)
	return y0 + b - b * math.sqrt(1 - u * u)
end

local function pine(parent: Instance, x: number, baseY: number, height: number, z: number)
	local holder = make("Frame", {
		Name = "Pine",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(x, baseY),
		Size = UDim2.fromScale(height * 0.55, height),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		ZIndex = z,
	}, parent) :: Frame
	for i, part in { { 0.18, 0.62 }, { 0.42, 0.5 }, { 0.64, 0.36 } } do
		make("Frame", {
			Name = `Tier{i}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, part[1] + 0.12),
			Size = UDim2.fromScale(part[2] * 1.1, part[2] * 1.1),
			SizeConstraint = Enum.SizeConstraint.RelativeXX,
			Rotation = 45,
			BackgroundColor3 = ART.PINE,
			BorderSizePixel = 0,
			ZIndex = z,
		}, holder)
	end
	make("Frame", {
		Name = "Trunk",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.14, 0.16),
		BackgroundColor3 = ART.CHALET,
		BorderSizePixel = 0,
		ZIndex = z,
	}, holder)
end

local function chalet(parent: Instance, x: number, baseY: number, height: number, z: number)
	local holder = make("Frame", {
		Name = "Chalet",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(x, baseY),
		Size = UDim2.fromScale(height * 1.3, height),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundTransparency = 1,
		ZIndex = z,
	}, parent) :: Frame
	-- Toit enneigé : losange dont la moitié basse est cachée par le corps du chalet.
	make("Frame", {
		Name = "Roof",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.82, 0.82),
		SizeConstraint = Enum.SizeConstraint.RelativeXX,
		Rotation = 45,
		BackgroundColor3 = ART.NEAR_SNOW,
		BorderSizePixel = 0,
		ZIndex = z,
	}, holder)
	local body = make("Frame", {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.86, 0.55),
		BackgroundColor3 = ART.CHALET,
		BorderSizePixel = 0,
		ZIndex = z + 1,
	}, holder) :: Frame
	for i, wx in { 0.22, 0.5, 0.78 } do
		local glow = make("Frame", {
			Name = `Glow{i}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(wx, 0.42),
			Size = UDim2.fromScale(0.3, 0.52),
			BackgroundColor3 = ART.WINDOW,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			ZIndex = z + 1,
		}, body)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, glow)
		make("Frame", {
			Name = `Window{i}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(wx, 0.42),
			Size = UDim2.fromScale(0.13, 0.26),
			BackgroundColor3 = ART.WINDOW,
			BorderSizePixel = 0,
			ZIndex = z + 2,
		}, body)
	end
end

local function buildArt(parent: Instance): Frame
	local root = make("Frame", {
		Name = "Art",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = ART.SKY_MID,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 1,
	}, parent) :: Frame
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ART.SKY_TOP),
			ColorSequenceKeypoint.new(0.55, ART.SKY_MID),
			ColorSequenceKeypoint.new(1, ART.SKY_LOW),
		}),
	}, root)
	local still = calm()
	-- Décor dessiné (lune, montagnes, collines, sapins, chalets, télésiège, ou l'image peinte de l'Art) dans son propre
	-- cadre : caché sous l'avertissement (fond sombre simple) et effacé dès que la vraie station est en direct derrière
	-- (retour du joueur, Play du 2026-12-10 : les losanges dessinés par-dessus la vraie station faisaient bon marché).
	-- Restent alors : étoiles discrètes, aurore légère, neige qui tombe.
	local view = make("Frame", {
		Name = "Scenery",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, root) :: Frame
	scenery = view
	if BootConfig.BackdropImage ~= "" then
		make("ImageLabel", {
			Name = "Backdrop",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = BootConfig.BackdropImage,
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 2,
		}, view)
	else
		-- Aurore douce (aucun clignotement : dérive lente du dégradé).
		local aurora = make("Frame", {
			Name = "Aurora",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.45, 0.06),
			Size = UDim2.fromScale(1.3, 0.22),
			Rotation = -6,
			BackgroundColor3 = Color3.fromHex("5FE0B0"),
			BorderSizePixel = 0,
			ZIndex = 2,
		}, root) :: Frame
		local auroraGradient = make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.82),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Color = ColorSequence.new(Color3.fromHex("6FE3B5"), Color3.fromHex("6C7FE0")),
		}, aurora) :: UIGradient
		if not still then
			loop(auroraGradient, 9, { Offset = Vector2.new(0, 0.12) })
		end
		auroraFrame = aurora
		-- Lune et halo (décor : effacés avec les montagnes quand la vraie station est derrière).
		local halo = make("Frame", {
			Name = "MoonHalo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.82, 0.16),
			Size = UDim2.fromScale(0.2, 0.2),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = ART.CREAM,
			BackgroundTransparency = 0.9,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, view)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, halo)
		local moon = make("Frame", {
			Name = "Moon",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.82, 0.16),
			Size = UDim2.fromScale(0.075, 0.075),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = ART.CREAM,
			BorderSizePixel = 0,
			ZIndex = 2,
		}, view)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, moon)
		-- Étoiles : scintillement LENT (2 à 4 s par aller), jamais un flash.
		local seed = 7
		local function rand(): number
			seed = (seed * 48271) % 2147483647
			return seed / 2147483647
		end
		for i = 1, 36 do
			local star = make("Frame", {
				Name = `Star{i}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(rand(), rand() * 0.5),
				Size = UDim2.fromOffset(2 + math.floor(rand() * 2), 2 + math.floor(rand() * 2)),
				BackgroundColor3 = ART.CREAM,
				BackgroundTransparency = 0.2 + rand() * 0.4,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, root) :: Frame
			table.insert(starFrames, star)
			if not still and i % 3 == 0 then
				loop(star, 2 + rand() * 2, { BackgroundTransparency = 0.75 })
			end
		end
		-- Montagnes en deux plans qui défilent doucement (parallaxe).
		local far = make("Frame", {
			Name = "FarRange",
			Size = UDim2.fromScale(1.2, 1),
			Position = UDim2.fromScale(-0.1, 0),
			BackgroundTransparency = 1,
			ZIndex = 3,
		}, view) :: Frame
		for _, peak in
			{ { 0.08, 0.78, 0.62 }, { 0.3, 0.74, 0.74 }, { 0.52, 0.8, 0.58 }, { 0.72, 0.72, 0.8 }, { 0.93, 0.79, 0.6 } }
		do
			mountain(far, peak[1], peak[2], peak[3], ART.FAR_ROCK, ART.FAR_SNOW, 3)
		end
		local near = make("Frame", {
			Name = "NearRange",
			Size = UDim2.fromScale(1.2, 1),
			Position = UDim2.fromScale(-0.1, 0),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, view) :: Frame
		for _, peak in { { 0.0, 0.88, 0.62 }, { 0.22, 0.9, 0.52 }, { 0.62, 0.86, 0.66 }, { 0.88, 0.9, 0.5 } } do
			mountain(near, peak[1], peak[2], peak[3], ART.NEAR_ROCK, ART.NEAR_SNOW, 4)
		end
		table.insert(layers, { frame = far, amplitude = 0.018, period = 22 })
		table.insert(layers, { frame = near, amplitude = 0.035, period = 22 })
		-- Collines enneigées du front de neige.
		local hills = {
			{ cx = 0.28, y0 = 0.64, a = 0.9, b = 0.5 },
			{ cx = 0.86, y0 = 0.6, a = 0.75, b = 0.5 },
		}
		for i, hill in hills do
			local frame = make("Frame", {
				Name = `Hill{i}`,
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(hill.cx, hill.y0),
				Size = UDim2.fromScale(hill.a * 2, hill.b * 2),
				BackgroundColor3 = ART.GROUND_TOP,
				BorderSizePixel = 0,
				ZIndex = if i == 1 then 5 else 10,
			}, view)
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
			make("UIGradient", { Rotation = 90, Color = ColorSequence.new(ART.GROUND_TOP, ART.GROUND_LOW) }, frame)
		end
		-- Sapins et chalets sur la première colline, gare du télésiège sur la seconde.
		local h1, h2 = hills[1], hills[2]
		for i, x in { 0.02, 0.06, 0.1, 0.37, 0.41, 0.45 } do
			pine(view, x, hillTop(x, h1.cx, h1.y0, h1.a, h1.b) + 0.012, 0.075 + (i % 3) * 0.015, 6)
		end
		-- Chalets du front de neige (fenêtres chaudes, lumière fixe).
		for _, x in { 0.16, 0.24, 0.31 } do
			chalet(view, x, hillTop(x, h1.cx, h1.y0, h1.a, h1.b) + 0.02, 0.06, 7)
		end
		for i = 0, 5 do
			local x = 0.72 + i * 0.05
			pine(view, x, hillTop(x, h2.cx, h2.y0, h2.a, h2.b) + 0.012, 0.06 + (i % 2) * 0.02, 11)
		end
		-- Télésiège : câble et sièges qui montent.
		cableFrom = Vector2.new(0.64, hillTop(0.64, h2.cx, h2.y0, h2.a, h2.b) - 0.04)
		cableTo = Vector2.new(1.02, 0.36)
		local mid = (cableFrom + cableTo) / 2
		local delta = cableTo - cableFrom
		local cable = make("Frame", {
			Name = "Cable",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(mid.X, mid.Y),
			Size = UDim2.new(0, 0, 0, 2),
			BackgroundColor3 = Color3.fromHex("0E1530"),
			BorderSizePixel = 0,
			ZIndex = 12,
		}, view) :: Frame
		-- Longueur et angle en pixels : recalculés à chaque taille d'écran.
		local function fitCable()
			local size = root.AbsoluteSize
			local dx, dy = delta.X * size.X, delta.Y * size.Y
			cable.Size = UDim2.new(0, math.sqrt(dx * dx + dy * dy), 0, 2)
			cable.Rotation = math.deg(math.atan2(dy, dx))
		end
		table.insert(connections, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitCable))
		fitCable()
		for i = 1, 7 do
			local chair = make("Frame", {
				Name = `Chair{i}`,
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.fromOffset(10, 14),
				BackgroundTransparency = 1,
				ZIndex = 13,
			}, view) :: Frame
			make("Frame", {
				Name = "Hanger",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0),
				Size = UDim2.new(0, 2, 0.7, 0),
				BackgroundColor3 = Color3.fromHex("0E1530"),
				BorderSizePixel = 0,
				ZIndex = 13,
			}, chair)
			make("Frame", {
				Name = "Seat",
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 1),
				Size = UDim2.new(1, 0, 0.3, 0),
				BackgroundColor3 = Color3.fromHex("0E1530"),
				BorderSizePixel = 0,
				ZIndex = 13,
			}, chair)
			table.insert(chairs, { frame = chair, offset = (i - 1) / 7 })
		end
		-- Lanternes de la gare (lumière chaude fixe).
		local station = make("Frame", {
			Name = "LiftStation",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(cableFrom.X, cableFrom.Y + 0.05),
			Size = UDim2.fromScale(0.05, 0.035),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			BackgroundColor3 = ART.CHALET,
			BorderSizePixel = 0,
			ZIndex = 12,
		}, view)
		make("Frame", {
			Name = "Lamp",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromScale(0.3, 0.4),
			BackgroundColor3 = ART.WINDOW,
			BorderSizePixel = 0,
			ZIndex = 12,
		}, station)
	end
	-- Flocons (animés dans la boucle, immobiles en mouvements réduits).
	local seed = 19
	local function rand(): number
		seed = (seed * 48271) % 2147483647
		return seed / 2147483647
	end
	for i = 1, 28 do
		local size = 3 + math.floor(rand() * 3)
		local flake = make("Frame", {
			Name = `Flake{i}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.15 + rand() * 0.35,
			BorderSizePixel = 0,
			ZIndex = 14,
		}, root) :: Frame
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, flake)
		local entry: Flake = {
			frame = flake,
			x = rand(),
			speed = 0.035 + rand() * 0.04,
			sway = 0.004 + rand() * 0.008,
			phase = rand() * math.pi * 2,
			y = rand(),
		}
		flake.Position = UDim2.fromScale(entry.x, entry.y)
		table.insert(flakes, entry)
	end
	return root
end

-- ===== Contenu : titre, astuce, piste =====

local function label(parent: Instance, props: { [string]: any }, maxSize: number): TextLabel
	local text = Components.label(parent, props, maxSize)
	text.TextWrapped = props.TextWrapped == true
	return text
end

-- Texte crème cerné de cuir sombre, lisible sur le ciel comme sur la station en direct.
local function outline(text: TextLabel, thickness: number?)
	make("UIStroke", {
		Color = K.LeatherDark,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
		LineJoinMode = Enum.LineJoinMode.Round,
	}, text)
end

local function buildTitle(root: Frame)
	titleGroup = make("Frame", {
		Name = "Title",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.22),
		Size = UDim2.fromOffset(900, 190),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, root) :: Frame
	-- Emblème : anneau de laiton, deux sommets d'encre et leur neige (aucune marque, DEC-050).
	local emblem = make("Frame", {
		Name = "Emblem",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(62, 62),
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 5,
	}, titleGroup) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, emblem)
	make("UIGradient", { Rotation = 45, Color = ColorSequence.new(K.BrassLight, K.BrassDark) }, emblem)
	make("UIStroke", { Color = K.LeatherDark, Thickness = 2 }, emblem)
	local disc = make("Frame", {
		Name = "Disc",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.8, 0.8),
		BackgroundColor3 = ART.SKY_MID,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 6,
	}, emblem) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, disc)
	for _, peak in { { 0.36, 0.92, 0.7 }, { 0.66, 0.98, 0.58 } } do
		local p = make("Frame", {
			Name = "Peak",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(peak[1], peak[2]),
			Size = UDim2.fromScale(peak[3], peak[3]),
			Rotation = 45,
			BackgroundColor3 = ART.NEAR_ROCK,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, disc)
		make("Frame", {
			Name = "Snow",
			Size = UDim2.fromScale(0.34, 0.34),
			BackgroundColor3 = ART.NEAR_SNOW,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, p)
	end
	local title = label(titleGroup, {
		Name = "Name",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.new(1, 0, 0, 76),
		FontFace = F.Numbers,
		TextColor3 = ART.CREAM,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.Title,
		ZIndex = 6,
	}, 66)
	outline(title, 3)
	subtitleLabel = label(titleGroup, {
		Name = "Subtitle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 142),
		Size = UDim2.new(0.8, 0, 0, 40),
		FontFace = F.Hand,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.Subtitle,
		ZIndex = 6,
	}, 32)
	outline(subtitleLabel, 2)
end

local function kindStyle(kind: string): (Color3, Color3)
	if kind == "Teaser" then
		return K.GoldDeep, K.Ink -- annonce : or (texte à l'encre, 5:1 et plus)
	elseif kind == "Secret" then
		return K.BlueInk, ART.CREAM
	end
	return K.Leather, K.Stitch
end

local function buildTip(root: Frame)
	tipCard = make("Frame", {
		Name = "Tip",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromOffset(840, 96),
		ZIndex = 5,
	}, root) :: Frame
	CarnetKit.Cartouche(tipCard)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(K.PaperLight, K.PaperShade) }, tipCard)
	tipKindTag = make("Frame", {
		Name = "Kind",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(136, 36),
		Rotation = -3,
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, tipCard) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Tab) }, tipKindTag)
	make("UIStroke", { Color = K.LeatherDark, Thickness = 1.5 }, tipKindTag)
	tipKind = label(tipKindTag, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Engraved,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 7,
	}, 20)
	make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, tipKind)
	tipText = label(tipCard, {
		Name = "Text",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 170, 0.5, 0),
		Size = UDim2.new(1, -190, 0, 76),
		FontFace = F.Body,
		TextColor3 = K.Ink,
		TextWrapped = true,
		ZIndex = 6,
	}, 25)
	hintRow = make("Frame", {
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.7, 58),
		Size = UDim2.fromOffset(420, 28),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, root) :: Frame
	hintBadge = RefonteKit.KeyBadge(hintRow, Enum.KeyCode.ButtonA, nil, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 6,
	})
	CarnetKit.DressKeyBadge(hintBadge)
	hintLabel = label(hintRow, {
		Name = "Text",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 36, 0.5, 0),
		Size = UDim2.new(1, -36, 1, 0),
		FontFace = F.Hand,
		TextColor3 = ART.CREAM,
		Text = T.Hints.Next,
		ZIndex = 6,
	}, 20)
	outline(hintLabel, 1.5)
end

local function buildTrack(root: Frame)
	trackGroup = make("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.88),
		Size = UDim2.fromOffset(CONST.TRACK_W, CONST.TRACK_H),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, root) :: Frame
	stageLabel = label(trackGroup, {
		Name = "Stage",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 0, -2),
		Size = UDim2.fromOffset(520, 28),
		FontFace = F.Hand,
		TextColor3 = ART.CREAM,
		ZIndex = 6,
	}, 22)
	outline(stageLabel, 1.5)
	percentLabel = label(trackGroup, {
		Name = "Percent",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 1, 2),
		Size = UDim2.fromOffset(120, 26),
		FontFace = F.Numbers,
		TextColor3 = ART.CREAM,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 6,
	}, 22)
	outline(percentLabel, 1.5)
	-- Piste : segments de neige ; ceux derrière le skieur deviennent « damés » (papier clair, rayures de laiton).
	for i = 1, CONST.TRACK_SEGMENTS do
		local t0, t1 = (i - 1) / CONST.TRACK_SEGMENTS, i / CONST.TRACK_SEGMENTS
		local x0, y0 = BootRules.TrackPoint(t0)
		local x1, y1 = BootRules.TrackPoint(t1)
		local px0, py0 = x0 * CONST.TRACK_W, y0 * CONST.TRACK_H
		local px1, py1 = x1 * CONST.TRACK_W, y1 * CONST.TRACK_H
		local length = math.sqrt((px1 - px0) ^ 2 + (py1 - py0) ^ 2) + 1.5
		local segment = make("Frame", {
			Name = `Seg{i}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset((px0 + px1) / 2, (py0 + py1) / 2),
			Size = UDim2.fromOffset(length, 12),
			Rotation = math.deg(math.atan2(py1 - py0, px1 - px0)),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 6,
		}, trackGroup) :: Frame
		table.insert(segments, segment)
	end
	-- Balises de piste (piquets de laiton) et arrivée.
	for i = 1, 4 do
		local t = i / 5
		local x, y = BootRules.TrackPoint(t)
		make("Frame", {
			Name = `Pole{i}`,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromOffset(x * CONST.TRACK_W, y * CONST.TRACK_H - 4),
			Size = UDim2.fromOffset(3, 16),
			BackgroundColor3 = if i % 2 == 0 then K.Brass else ART.JACKET,
			BorderSizePixel = 0,
			ZIndex = 7,
		}, trackGroup)
	end
	local fx, fy = BootRules.TrackPoint(1)
	local finish = make("Frame", {
		Name = "Finish",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(fx * CONST.TRACK_W, fy * CONST.TRACK_H - 2),
		Size = UDim2.fromOffset(3, 30),
		BackgroundColor3 = K.LeatherDark,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, trackGroup)
	make("Frame", {
		Name = "Flag",
		Position = UDim2.fromOffset(3, 0),
		Size = UDim2.fromOffset(18, 12),
		BackgroundColor3 = K.Gold,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, finish)
	-- Petit skieur : skis, veste rouge, tête, bonnet doré.
	skier = make("Frame", {
		Name = "Skier",
		AnchorPoint = Vector2.new(0.5, 0.9),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, trackGroup) :: Frame
	make("Frame", {
		Name = "Skis",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(32, 3),
		BackgroundColor3 = K.LeatherDark,
		BorderSizePixel = 0,
		ZIndex = 9,
	}, skier)
	local body = make("Frame", {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 2, 1, -3),
		Size = UDim2.fromOffset(11, 16),
		Rotation = 14,
		BackgroundColor3 = ART.JACKET,
		BorderSizePixel = 0,
		ZIndex = 9,
	}, skier)
	make("UICorner", { CornerRadius = UDim.new(0.35, 0) }, body)
	local head = make("Frame", {
		Name = "Head",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 1),
		Size = UDim2.fromOffset(9, 9),
		BackgroundColor3 = ART.CREAM,
		BorderSizePixel = 0,
		ZIndex = 10,
	}, body)
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, head)
	make("Frame", {
		Name = "Beanie",
		Size = UDim2.new(1, 0, 0.45, 0),
		BackgroundColor3 = K.Gold,
		BorderSizePixel = 0,
		ZIndex = 10,
	}, head)
	-- Petits nuages de neige derrière les skis (aucun en mouvements réduits).
	for i = 1, 3 do
		local puff = make("Frame", {
			Name = `Puff{i}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(7 - i, 7 - i),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.3 + i * 0.18,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 8,
		}, trackGroup) :: Frame
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, puff)
		table.insert(puffs, puff)
	end
end

local function buildReturn(root: Frame)
	returnGroup = make("Frame", {
		Name = "Return",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 5,
	}, root) :: Frame
	-- Plaque de la station (Play du 2026-12-10 : « Bon retour ! » et le nom étaient minuscules à 3 m). Tailles en
	-- pixels de référence 1280 × 720, multipliées par l'échelle de l'écran (UIScale + TextCaps) : × 1,5 sur une télé
	-- 1080p, soit « Bon retour ! » 60 px, nom jusqu'à 78 px, étoiles et skieurs 39 px (règle ≥ 26 px de game-ui-design).
	-- 3e essai du créateur (2026-12-10, fenêtre 1734 × 507, échelle ≈ 0,62) : toujours minuscules, car les textes
	-- ajustés à leur boîte prenaient la hauteur de la boîte (52 × 0,62 = 32 px). Boîtes plus hautes (plaque 226 -> 256,
	-- placée entre le titre remonté et le bandeau « Nouveautés ») et planchers en pixels écran (BootConfig.TextFloors,
	-- même règle que l'avertissement). À 1080p, rien ne change : les plafonds limitent déjà le texte.
	local floors = BootConfig.TextFloors
	local function minText(text: TextLabel, px: number)
		local caps = text:FindFirstChildOfClass("UITextSizeConstraint")
		if caps then
			caps.MinTextSize = px
		end
	end
	local plate = make("Frame", {
		Name = "Station",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.475),
		Size = UDim2.fromOffset(720, 256),
		ZIndex = 6,
	}, returnGroup) :: Frame
	CarnetKit.Leather(plate, 12)
	CarnetKit.BrassCorners(plate)
	local welcome = label(plate, {
		Name = "Welcome",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.new(0.86, 0, 0, 64),
		FontFace = F.Hand,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.Return.Welcome,
		ZIndex = 8,
	}, SIZES.Welcome)
	minText(welcome, floors.Welcome)
	stationName = label(plate, {
		Name = "Name",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 70),
		Size = UDim2.new(0.92, 0, 0, 74),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 8,
	}, SIZES.StationName)
	minText(stationName, floors.StationName)
	starsGlyphs = label(plate, {
		Name = "Stars",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.5, -10, 0, 150),
		Size = UDim2.fromOffset(230, 46),
		FontFace = F.BodyBold,
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 8,
	}, SIZES.Stars)
	minText(starsGlyphs, floors.Stars)
	starsText = label(plate, {
		Name = "StarsText",
		Position = UDim2.new(0.5, 10, 0, 153),
		Size = UDim2.fromOffset(300, 40),
		FontFace = F.Body,
		TextColor3 = K.Stitch,
		ZIndex = 8,
	}, SIZES.ReturnLine)
	minText(starsText, floors.ReturnLine)
	skiersText = label(plate, {
		Name = "Skiers",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 202),
		Size = UDim2.new(0.9, 0, 0, 40),
		FontFace = F.Body,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 8,
	}, SIZES.ReturnLine)
	minText(skiersText, floors.ReturnLine)
	-- Bandeau « Nouveautés » (une ligne de la version, deux au plus) : Triangle / N / clic / toucher ouvre la page
	-- « Nouveautés » (UI/NewsPage) ; le départ automatique attend qu'elle soit refermée.
	newsRibbon = make("Frame", {
		Name = "News",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.705),
		Size = UDim2.fromOffset(980, 60),
		Visible = false,
		ZIndex = 6,
	}, returnGroup) :: Frame
	CarnetKit.Cartouche(newsRibbon, K.Brass)
	local tag = make("Frame", {
		Name = "Tag",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(124, 34),
		Rotation = -3,
		BackgroundColor3 = K.ForestInk,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, newsRibbon) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, CarnetTheme.Corners.Tab) }, tag)
	label(tag, {
		Name = "Text",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Engraved,
		TextColor3 = ART.CREAM,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.NewsLabel,
		ZIndex = 8,
	}, 20)
	newsText = label(newsRibbon, {
		Name = "Text",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 150, 0.5, 0),
		Size = UDim2.new(1, -150 - 196, 1, -10),
		FontFace = F.Body,
		TextColor3 = K.Ink,
		TextWrapped = true,
		ZIndex = 7,
	}, SIZES.NewsLine)
	minText(newsText, floors.NewsLine)
	-- « Tout voir » : touche Triangle (manette) ou N (clavier) ; tout le bandeau se clique ou se touche.
	local seeAll = make("Frame", {
		Name = "SeeAll",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(180, 40),
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, newsRibbon) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, seeAll)
	make("UIStroke", { Color = K.LeatherDark, Thickness = 1.5 }, seeAll)
	newsBadge = RefonteKit.KeyBadge(seeAll, Enum.KeyCode.ButtonY, "N", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 6, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		ZIndex = 9,
	})
	CarnetKit.DressKeyBadge(newsBadge)
	label(seeAll, {
		Name = "Text",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.new(1, -52, 0, 30),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = T.Return.SeeAll,
		ZIndex = 8,
	}, 24)
	newsOpenButton = make("TextButton", {
		Name = "Open",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = false, -- la manette passe par Triangle (la Croix reste « Jouer »)
		ZIndex = 10,
	}, newsRibbon) :: TextButton
	-- « Jouer » : support qui pulse (un seul UIScale par objet : le bouton garde celui de la sélection).
	playHolder = make("Frame", {
		Name = "PlayHolder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.84),
		Size = UDim2.fromOffset(300, 84),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, returnGroup) :: Frame
	make("UIScale", { Name = "Pulse", Scale = 1 }, playHolder)
	local glow = make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 22, 1, 22),
		BackgroundColor3 = K.Gold,
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, playHolder)
	make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, glow)
	playButton = RefonteKit.Button(playHolder, T.Return.Play, CarnetKit.ButtonColors.Primary, {
		Name = "Play",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 7,
	})
	CarnetKit.DressButton(playButton, true)
	local constraint = playButton:FindFirstChildOfClass("UITextSizeConstraint")
	if constraint then
		constraint.MaxTextSize = 42
	end
	playBadge = RefonteKit.KeyBadge(playButton, Enum.KeyCode.ButtonA, nil, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 14, 0.5, 0),
		Size = UDim2.fromOffset(34, 34),
		ZIndex = 9,
	})
	CarnetKit.DressKeyBadge(playBadge)
	autoLabel = label(returnGroup, {
		Name = "Auto",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0.84, 52),
		Size = UDim2.fromOffset(400, 24),
		FontFace = F.Body,
		TextColor3 = ART.CREAM,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 6,
	}, 18)
	outline(autoLabel, 1.5)
end

local function buildWarning(screen: Components.ScaledScreen)
	local root = screen.root
	local floors = BootConfig.TextFloors
	local card = make("Frame", {
		Name = "Warning",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(820, 452),
		Active = true,
		ZIndex = 5,
	}, root) :: Frame
	CarnetKit.Cartouche(card, K.Leather)
	local edge = card:FindFirstChildOfClass("UIStroke")
	if edge then
		edge.Thickness = 3
	end
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(K.PaperLight, K.PaperShade) }, card)
	CarnetKit.BrassCorners(card)
	-- 2e essai du créateur (2026-12-10, fenêtre 1734 × 507) : texte et boutons « minuscules » sur un petit écran. Les
	-- textes gardent un plancher en pixels écran (BootConfig.TextFloors, UI/TextCaps.Floor) et la carte est une LISTE
	-- dont la hauteur suit son contenu (un texte agrandi par son plancher ne passe jamais sous les boutons). Les coins
	-- de laiton restent sur la carte, hors de la liste (ils ne doivent pas être rangés par elle).
	local content = make("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		ZIndex = 5,
	}, card) :: Frame
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10),
	}, content)
	make("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18) }, content)
	-- Hauteur de la carte = hauteur de la liste (en pixels de référence : AbsoluteSize / échelle réelle de la carte).
	content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local width = card.AbsoluteSize.X
		if width > 0 then
			local per = width / 820
			card.Size = UDim2.fromOffset(820, math.max(300, math.ceil(content.AbsoluteSize.Y / per)))
		end
	end)
	-- Pastille « ! » de laiton (jamais la couleur seule : le titre dit de quoi il s'agit).
	local badge = make("Frame", {
		Name = "Badge",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = K.Brass,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, content) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, badge)
	make("UIStroke", { Color = K.BrassDark, Thickness = 2 }, badge)
	label(badge, {
		Name = "Mark",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Numbers,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "!",
		ZIndex = 7,
	}, 40)
	-- Titre, texte et note en tailles FIXES (Play du 2026-12-10 : le titre ajusté à sa boîte sortait plus petit que le
	-- texte). Titre 40, texte 24, note 20 (pixels de référence, × 1,5 sur une télé 1080p) : le titre reste le plus
	-- grand texte de la carte (1,67 × le texte, ≥ 1,4 demandé). Hauteurs automatiques (retour à la ligne).
	local lines: { { any } } = {
		{ "Title", F.Hand, SIZES.WarningTitle, floors.WarningTitle, K.Ink, T.Warning.Title, 0.94 },
		{ "Body", F.Body, SIZES.WarningBody, floors.WarningBody, K.Ink, T.Warning.Body, 0.9 },
		-- DEC-190 : la note « Paramètres > Confort » est coupée (3e info de la même fenêtre).
	}
	for index, spec in lines do
		local text = make("TextLabel", {
			Name = spec[1],
			LayoutOrder = 1 + index,
			Size = UDim2.new(spec[7], 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			FontFace = spec[2],
			TextSize = spec[3],
			TextColor3 = spec[5],
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Text = spec[6],
			ZIndex = 6,
		}, content) :: TextLabel
		TextCaps.Floor(text, spec[4])
	end
	-- Boutons : libellé ajusté à sa boîte, plafond 26 de référence (suit l'échelle au-delà de 1, UI/TextCaps) et
	-- plancher 20 px écran (MinTextSize) : jamais plus petit que le texte (24 de référence, plancher 18). Boîtes
	-- élargies à 360 pour que « Réduire les flashs » tienne à son plafond.
	local row = make("Frame", {
		Name = "Buttons",
		LayoutOrder = 5,
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, content) :: Frame
	warnReduce = RefonteKit.Button(row, T.Warning.Reduce, CarnetKit.ButtonColors.Secondary, {
		Name = "Reduce",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.5, -14, 0, 0),
		Size = UDim2.fromOffset(360, 62),
		ZIndex = 7,
	})
	CarnetKit.DressButton(warnReduce, false)
	warnContinue = RefonteKit.Button(row, T.Warning.Continue, CarnetKit.ButtonColors.Go, {
		Name = "Continue",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0.5, 14, 0, 0),
		Size = UDim2.fromOffset(360, 62),
		ZIndex = 7,
	})
	CarnetKit.DressButton(warnContinue, false)
	warnContinue.BackgroundColor3 = CarnetKit.ButtonColors.Go
	for _, button in { warnReduce, warnContinue } do
		local caps = button:FindFirstChildOfClass("UITextSizeConstraint")
		if caps then
			caps.MaxTextSize = SIZES.WarningButton
			caps.MinTextSize = floors.WarningButton
		end
	end
	warnBadge = RefonteKit.KeyBadge(warnContinue, Enum.KeyCode.ButtonA, nil, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 9,
	})
	CarnetKit.DressKeyBadge(warnBadge)
	warnReduce.NextSelectionRight = warnContinue
	warnContinue.NextSelectionLeft = warnReduce
	card.SelectionGroup = true
	pcall(function()
		local box = card :: any
		box.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
		box.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
		box.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
		box.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	end)
	-- Minuteur des 3 s (barre de laiton qui se vide ; disparaît dès que le joueur choisit lui-même).
	local timerRow = make("Frame", {
		Name = "TimerRow",
		LayoutOrder = 6,
		Size = UDim2.new(1, 0, 0, 5),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, content) :: Frame
	local timer = make("Frame", {
		Name = "Timer",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(420, 5),
		BackgroundColor3 = K.PaperShade,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, timerRow) :: Frame
	warnUi.timer = timer
	warnUi.fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = K.BrassDark,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, timer) :: Frame
	-- Groupe de fondu : la carte n'y entre que le temps d'un fondu (une CanvasGroup est rendue en texture, plus floue
	-- selon la qualité : skill roblox-ui), même place et même échelle que la racine.
	warnUi.card = card
	warnUi.fader = make("CanvasGroup", {
		Name = "Fader",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		GroupTransparency = 1,
		Visible = false,
		ZIndex = 5,
	}, root) :: CanvasGroup
end

-- ===== Construction des écrans =====

local function fullScreen(name: string, order: number): ScreenGui
	local gui = make("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = order,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = true,
	}) :: ScreenGui
	pcall(function()
		(gui :: any).ScreenInsets = Enum.ScreenInsets.None
	end)
	return gui
end

local function uiScale(): number
	local preference = deps.getUiScalePreference
	if preference then
		local ok, value = pcall(preference)
		if ok and typeof(value) == "number" then
			return value
		end
	end
	return 1
end

local function build()
	local gui = playerGui()
	local backdrop = fullScreen("MET_BootBackdrop", CONST.ORDER_BACKDROP)
	art = buildArt(backdrop)
	-- Bas assombri : astuces et piste lisibles sur le ciel comme sur la station en direct.
	local shade = make("Frame", {
		Name = "Vignette",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.5),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 20,
	}, backdrop) :: Frame
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0.35),
		}),
	}, shade)
	vignette = shade
	backdrop.Parent = gui
	backdropGui = backdrop

	local screen = Components.scaledScreen(gui, "MET_Boot", CONST.ORDER_CONTENT, uiScale, nil)
	screen.gui.Enabled = true
	content = screen
	-- Clic ou toucher n'importe où : astuce suivante / passer l'attente minimale.
	catcher = make("TextButton", {
		Name = "Catcher",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		ZIndex = 1,
	}, screen.root) :: TextButton
	buildTitle(screen.root)
	buildTip(screen.root)
	buildTrack(screen.root)
	buildReturn(screen.root)
	label(screen.root, {
		Name = "Version",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, -4),
		Size = UDim2.fromOffset(160, 20),
		FontFace = F.Body,
		TextColor3 = ART.CREAM,
		TextTransparency = 0.35,
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = Strings.Fill(T.Version, { v = BootConfig.Version }),
		ZIndex = 5,
	}, 16)

	local veilScreen = fullScreen("MET_BootVeil", CONST.ORDER_VEIL)
	veil = make("Frame", {
		Name = "Veil",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromHex("07090F"),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Active = false,
		ZIndex = 1,
	}, veilScreen) :: Frame
	veilScreen.Parent = gui
	veilGui = veilScreen

	local warnScreen = Components.scaledScreen(gui, "MET_BootWarning", CONST.ORDER_WARNING, uiScale, nil)
	warningScreen = warnScreen
	buildWarning(warnScreen)
	warnScreen.gui.Enabled = false
	-- Plafonds de texte multipliés par l'échelle de l'écran (sinon figés en pixels écran : texte minuscule sur la télé).
	table.insert(capsCleanups, TextCaps.Follow(screen.root, screen.scale))
	table.insert(capsCleanups, TextCaps.Follow(warnScreen.root, warnScreen.scale))
end

-- ===== Astuces =====

local function tipTextOf(def: BootConfig.TipDef): string
	return (T.Tips :: any)[def.id] or ""
end

local function showTip(index: number, animate: boolean)
	if #tips == 0 then
		tipCard.Visible = false
		hintRow.Visible = false
		return
	end
	tipIndex = (index - 1) % #tips + 1
	local def = tips[tipIndex]
	local text = tipTextOf(def)
	local color, ink = kindStyle(def.kind)
	local function apply()
		tipKind.Text = (T.Kinds :: any)[def.kind] or ""
		tipKind.TextColor3 = ink
		tipKindTag.BackgroundColor3 = color
		tipText.Text = text
	end
	tipShownAt = os.clock()
	tipSeconds = BootRules.TipSeconds(text)
	if tipOnScreen then
		tipsSeen += 1 -- une astuce de plus vraiment à l'écran (BootRules.TipsReadEnough)
	end
	if not animate then
		apply()
		return
	end
	-- Fondu doux (2026-12-11, chargement de 20 à 25 s) : sortie Sine In, entrée Sine Out avec une petite montée (papier
	-- calme, skill motion-design). « Réduire les mouvements » : fondus de 0,15 s, sans montée. Le tampon ASTUCE ne
	-- clignote pas : il ne fond que si la famille change. Un appui pendant le fondu repart de l'état courant (jeton).
	local still = calm()
	local out = if still then 0.15 else BootConfig.TipFadeOut
	local fadeIn = if still then 0.15 else BootConfig.TipFadeIn
	local sameKind = tipKind.Text == ((T.Kinds :: any)[def.kind] or "")
	tipFadeToken += 1
	local mine = tipFadeToken
	tween(tipText, out, { TextTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	if not sameKind then
		tween(tipKind, out, { TextTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	end
	task.delay(out, function()
		if mine ~= tipFadeToken then
			return -- une autre astuce a été demandée pendant la sortie
		end
		apply()
		local base = UDim2.new(0, 170, 0.5, 0)
		tipText.Position = if still then base else UDim2.new(0, 170, 0.5, BootConfig.TipRise)
		tween(tipText, fadeIn, { TextTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		if not still then
			tween(tipText, fadeIn, { Position = base }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		end
		if not sameKind then
			tween(tipKind, fadeIn, { TextTransparency = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		end
	end)
end

local function refreshHint()
	local d = device()
	if phase == "Loading" or phase == "Dark" or phase == "Ready" then
		hintBadge.set(d)
		hintLabel.Text = if d == "Touch"
			then T.Hints.NextTouch
			elseif d == "KeyboardMouse" then T.Hints.NextKeyboard
			else T.Hints.Next
		hintLabel.Position = if d == "Gamepad" then UDim2.new(0, 36, 0.5, 0) else UDim2.new(0, 0, 0.5, 0)
	end
	playBadge.set(d)
	warnBadge.set(d)
	newsBadge.set(d)
end

-- ===== Progression =====

local function valleyModel(): Instance?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" or index < 1 then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	return if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
end

local function gather(): BootRules.LoadState
	local valley = valleyModel()
	local occupied = valley ~= nil
		and valley:GetAttribute(VATTR.State) == "Occupied"
		and valley:GetAttribute(VATTR.OwnerUserId) == player.UserId
	local station = if valley then valley:FindFirstChild(World.StationName) else nil
	local present = 0
	if station then
		for _, child in station:GetChildren() do
			if child:IsA("Model") and child:FindFirstChildWhichIsA("BasePart", true) then
				present += 1
			end
		end
	end
	local queue = ContentProvider.RequestQueueSize
	queueMax = math.max(queueMax, queue)
	local character = player.Character
	local expected = if valley then valley:GetAttribute(VATTR.StationModels) else nil
	return {
		gameLoaded = game:IsLoaded(),
		dataLoaded = player:GetAttribute(ATTR.DataState) == "Loaded",
		settingsLoaded = settingsLoaded(),
		valleyReady = occupied,
		characterReady = character ~= nil and character:FindFirstChild("HumanoidRootPart") ~= nil,
		stationReady = station ~= nil,
		expectedModels = if typeof(expected) == "number" then expected else nil,
		presentModels = present,
		queueMax = queueMax,
		queueNow = queue,
		handedOff = handedOff,
	}
end

local function placeSkier(progress: number)
	local x, y = BootRules.TrackPoint(progress)
	skier.Position = UDim2.fromOffset(x * CONST.TRACK_W, y * CONST.TRACK_H)
	skier.Rotation = BootRules.TrackAngle(progress, CONST.TRACK_W, CONST.TRACK_H)
	local done = math.floor(progress * CONST.TRACK_SEGMENTS + 0.5)
	for i, segment in segments do
		local groomed = i <= done
		segment.BackgroundColor3 = if groomed then K.PaperLight else Color3.new(1, 1, 1)
		segment.BackgroundTransparency = if groomed then 0.05 else 0.55
	end
	local still = calm()
	for i, puff in puffs do
		local back = progress - i * 0.012
		puff.Visible = not still and progress > 0.02 and progress < 0.999 and back > 0
		if puff.Visible then
			local px, py = BootRules.TrackPoint(back)
			puff.Position = UDim2.fromOffset(px * CONST.TRACK_W, py * CONST.TRACK_H - 2 - i)
		end
	end
	percentLabel.Text = Strings.Fill(T.Percent, { n = math.floor(progress * 100 + 0.5) })
end

-- ===== Décor animé =====

local function animateArt(now: number)
	if calm() then
		return
	end
	for _, layer in layers do
		local x = -0.1 + layer.amplitude * math.sin(now * 2 * math.pi / layer.period)
		layer.frame.Position = UDim2.fromScale(x, 0)
	end
	for _, chair in chairs do
		local t = (now / CONST.CHAIR_LOOP_SECONDS + chair.offset) % 1
		local p = cableFrom:Lerp(cableTo, t)
		chair.frame.Position = UDim2.fromScale(p.X, p.Y)
	end
	for _, flake in flakes do
		local y = (flake.y + now * flake.speed) % 1.05
		local x = flake.x + flake.sway * math.sin(now * 1.3 + flake.phase)
		flake.frame.Position = UDim2.fromScale(x, y - 0.025)
	end
end

local function placeStill()
	for _, chair in chairs do
		local p = cableFrom:Lerp(cableTo, chair.offset)
		chair.frame.Position = UDim2.fromScale(p.X, p.Y)
	end
end

-- Décor dessiné visible ou non (avertissement : fond sombre simple ; station en direct : jamais plus).
local function showScenery(visible: boolean)
	local view = scenery
	if view then
		view.Visible = visible and not liveShown
	end
end

-- ===== Avertissement =====

local function markSeen(id: string)
	if deps.preview then
		print(`[Boot] démonstration : « déjà vu » {id} non envoyé`)
		return
	end
	local send = deps.markSeen
	if send then
		local ok, err = pcall(send, id)
		if not ok then
			warn(`[Boot] « déjà vu » {id} : {err}`)
		end
	end
end

local function applyReduce(): boolean
	local s = deps.settings
	if s == nil or deps.preview then
		return true
	end
	local ok, accepted = pcall(function()
		return s.Set({ comfort = { reduceFlashes = true } })
	end)
	return ok and accepted == true
end

local titleRevealed = false

-- Entrée du titre quand le chargement devient visible : fondu + 12 px vers le haut (calme : fondu court).
local function revealTitle()
	if titleRevealed then
		return
	end
	titleRevealed = true
	local still = calm()
	for _, child in titleGroup:GetDescendants() do
		if child:IsA("TextLabel") then
			local final = child:GetAttribute("FinalTransparency")
			tween(
				child,
				if still then 0.15 else 0.6,
				{ TextTransparency = if typeof(final) == "number" then final else 0 }
			)
		end
	end
	if not still then
		titleGroup.Position = UDim2.new(0.5, 0, 0.22, 12)
		tween(titleGroup, 0.6, { Position = UDim2.fromScale(0.5, 0.22) })
	end
end

local function fadeVeil(alpha: number, seconds: number): Tween?
	local v = veil
	if v == nil then
		return nil
	end
	return tween(
		v,
		if calm() then math.min(seconds, 0.15) else seconds,
		{ BackgroundTransparency = 1 - alpha },
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut
	)
end

-- Fondu de la carte d'avertissement (test PS5 du 2026-12-12) : la carte passe dans le groupe de fondu le temps du
-- fondu, puis revient à la racine (entrée) ou y reste transparente (sortie, l'écran est alors coupé). `done` : à la
-- fin du fondu, sauf si un fondu plus récent l'a remplacé ou si l'écran a été détruit.
local function fadeWarningCard(show: boolean, done: (() -> ())?)
	local card, fader = warnUi.card, warnUi.fader
	warnUi.token += 1
	local token = warnUi.token
	if card == nil or fader == nil or card.Parent == nil then
		if done then
			done()
		end
		return
	end
	local root = if card.Parent == fader then fader.Parent else card.Parent
	if card.Parent ~= fader then
		fader.GroupTransparency = if show then 1 else 0 -- sinon : repart de l'opacité du fondu interrompu
	end
	fader.Visible = true
	card.Parent = fader
	local seconds = if calm() then 0.15 elseif show then BootConfig.WarningFadeIn else BootConfig.WarningFadeOut
	local t = tween(
		fader,
		seconds,
		{ GroupTransparency = if show then 0 else 1 },
		Enum.EasingStyle.Sine,
		if show then Enum.EasingDirection.Out else Enum.EasingDirection.In
	)
	t.Completed:Connect(function()
		if token ~= warnUi.token or fader.Parent == nil then
			return
		end
		if show and root then
			card.Parent = root -- posée : rendu net (hors CanvasGroup)
			fader.Visible = false
		end
		if done then
			done()
		end
	end)
end

local function closeWarning()
	if warningResolved then
		return
	end
	warningResolved = true
	warnUi.counting = false
	local screen = warningScreen
	if screen then
		if GuiService.SelectedObject ~= nil and GuiService.SelectedObject:IsDescendantOf(screen.gui) then
			GuiService.SelectedObject = nil
		end
		-- Fondu de sortie de la carte, puis l'écran est coupé (plus aucune apparition ni disparition sèche).
		local gui = screen.gui
		fadeWarningCard(false, function()
			if warningResolved and gui.Parent then
				gui.Enabled = false
			end
		end)
	end
	if warned then
		markSeen(BootConfig.WarningId)
	end
	if phase == "Warning" then
		phase = "Loading"
		loadingShownAt = os.clock()
	end
	showScenery(true) -- le décor revient sous le voile qui s'éclaircit (aucune apparition sèche)
	fadeVeil(0, 0.35)
	revealTitle()
	refreshHint()
end

local function openWarning()
	warned = true
	warningOpenedAt = os.clock()
	-- Fond sombre simple sous l'avertissement (ciel, étoiles, neige) : pas de montagnes dessinées derrière la carte.
	-- Noir de départ : caché tout de suite ; chargement déjà visible (profil lent) : caché une fois le voile tombé.
	if phase == "Dark" then
		showScenery(false)
	else
		task.delay(0.25, function()
			if phase == "Warning" then
				showScenery(false)
			end
		end)
	end
	phase = "Warning"
	fadeVeil(0.94, 0.25)
	-- Temps de lecture remis à zéro ; il ne compte qu'une fois le fondu d'entrée fini (BootRules.WarningStep, images
	-- rendues seulement : la carte se charge derrière et peut geler l'écran).
	warnUi.visible = 0
	warnUi.counting = false
	local fill, timer = warnUi.fill, warnUi.timer
	if fill then
		fill.Size = UDim2.fromScale(1, 1)
	end
	if timer then
		timer.Visible = true
	end
	local screen = warningScreen
	if screen then
		local fader = warnUi.fader
		if fader then
			fader.GroupTransparency = 1 -- carte encore invisible quand l'écran s'allume
		end
		screen.gui.Enabled = true
		screen.refresh()
	end
	refreshHint()
	fadeWarningCard(true, function()
		if phase ~= "Warning" or warningResolved then
			return
		end
		warnUi.counting = true
		-- Sélection posée une fois la carte revenue à la racine (un changement de parent la perdrait).
		if device() == "Gamepad" then
			warningOpenedAt = os.clock() -- la sélection posée ici ne compte pas comme un choix (SelectionGained)
			GuiService.SelectedObject = warnContinue
		end
	end)
end

local function touchWarning()
	if phase ~= "Warning" or warningTouched then
		return
	end
	warningTouched = true
	local timer = warnUi.timer
	if timer then
		timer.Visible = false
	end
end

-- ===== Fermeture =====

local function cleanup()
	for _, connection in connections do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(connections)
	for _, stop in capsCleanups do
		pcall(stop)
	end
	table.clear(capsCleanups)
	-- Page « Nouveautés » ouverte depuis le bandeau : fermée avec l'écran (jamais orpheline).
	if newsOpen then
		newsOpen = false
		if NewsPage.IsOpen() then
			NewsPage.Close()
		end
	end
	for _, t in liveTweens do
		t:Cancel()
	end
	table.clear(liveTweens)
	local cam = cameraTween
	cameraTween = nil
	if cam then
		cam:Cancel()
	end
	local selected = GuiService.SelectedObject
	for _, gui in { backdropGui, content and content.gui, veilGui, warningScreen and warningScreen.gui } do
		if gui then
			if selected and selected:IsDescendantOf(gui) then
				GuiService.SelectedObject = nil
			end
			gui:Destroy()
		end
	end
	backdropGui, art, vignette, content, veilGui, veil, warningScreen = nil, nil, nil, nil, nil, nil, nil
	scenery, auroraFrame = nil, nil
	warnUi.card, warnUi.fader, warnUi.timer, warnUi.fill = nil, nil, nil, nil
	warnUi.counting, warnUi.visible = false, 0
	warnUi.token += 1 -- fondu en cours : sans suite
	table.clear(starFrames)
	table.clear(flakes)
	table.clear(chairs)
	table.clear(layers)
	table.clear(segments)
	table.clear(puffs)
	phase = "Off"
end

-- ===== Boucle =====

local function decide()
	if seen ~= nil then
		return
	end
	-- Voile de chargement plein écran (ReplicatedFirst/MET_LoadingVeil, demande du créateur du 2026-12-10) : pas
	-- d'avertissement (ni de son minuteur de 3 s) sous le voile ; il s'ouvre après son fondu. Aperçu : jamais attendu.
	if
		not deps.preview
		and not LoadingVeilRules.BootMayProceed(
			player:GetAttribute(LoadingVeilRules.Attributes.State),
			os.clock() - shownAt
		)
	then
		return
	end
	if player:GetAttribute(ATTR.DataState) ~= "Loaded" and not deps.preview then
		return
	end
	local current = CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
	if deps.preview then
		current = (deps :: any).previewSeen or current
	end
	seen = current
	newPlayer = BootRules.IsNewPlayer(current)
	if BootRules.NeedsWarning(current, BootConfig.WarningId) then
		openWarning()
	else
		warningResolved = true
		if phase == "Dark" then
			phase = "Loading"
			loadingShownAt = os.clock()
			fadeVeil(0, 0.35)
			revealTitle()
		end
	end
end

local function update(now: number, dt: number)
	if phase == "Off" or phase == "Closing" then
		return
	end
	decide()
	if phase == "Dark" and now - shownAt >= BootConfig.DarkMaxSeconds then
		-- Profil lent : on montre le chargement ; l'avertissement viendra par-dessus si besoin.
		phase = "Loading"
		loadingShownAt = now
		fadeVeil(0, 0.35)
		revealTitle()
	end
	if
		phase == "Warning"
		and warnUi.counting
		and BootRules.WarningAutoContinue(warnUi.visible, warningTouched, BootConfig.WarningSeconds)
	then
		closeWarning()
	end
	if pendingReduce and settingsLoaded() and applyReduce() then
		pendingReduce = false
	end
	if now - lastGather >= CONST.GATHER_SECONDS then
		lastGather = now
		if deps.preview then
			local elapsed = now - shownAt
			loadState = {
				gameLoaded = true,
				dataLoaded = elapsed > 0.6,
				settingsLoaded = elapsed > 0.8,
				valleyReady = elapsed > 1.4,
				characterReady = elapsed > 1.6,
				stationReady = elapsed > 2,
				expectedModels = 40,
				presentModels = math.clamp(math.floor((elapsed - 2) * 14), 0, 40),
				queueMax = 60,
				queueNow = math.max(0, 60 - math.floor(elapsed * 14)),
				handedOff = handedOff,
			}
		else
			local ok, state = pcall(gather)
			if ok then
				loadState = state
			end
		end
	end
	local state = loadState
	if state then
		state.handedOff = handedOff
		-- Barre (2026-12-11) : valeur du chargeur d'arrivée (attribut local, contrat docs/ui/DEMARRAGE.md) si elle existe,
		-- sinon étapes réelles bornées par une courbe qui avance avec le temps (BootRules.Target).
		local lead: any = nil
		local leadStage: BootRules.Stage? = nil
		if not deps.preview then
			lead = player:GetAttribute((ATTR :: any).ArrivalProgress or BootConfig.ProgressAttribute)
			leadStage =
				BootRules.LeadStage(player:GetAttribute((ATTR :: any).ArrivalStage or BootConfig.StageAttribute))
		end
		local target =
			BootRules.Target(lead, BootRules.Progress(state), now - shownAt, BootConfig.LoadSeconds, handedOff)
		progressShown = BootRules.Step(progressShown, target, dt)
		local stage = if handedOff then "Ready" else (leadStage or BootRules.Stage(state))
		stageLabel.Text = `{(T.Stages :: any)[stage]}`
	end
	if phase == "Loading" or phase == "Ready" or phase == "Warning" or phase == "Dark" then
		placeSkier(progressShown)
		-- Retour PS5 du créateur (2026-12-10, astuces illisibles) : le temps de lecture d'une astuce ne compte que
		-- quand elle est vraiment à l'écran (chargement montré ET voile de MET_LoadingVeil levé) ; plus de nouvelle
		-- astuce après HandOff (celle qu'on lit reste jusqu'au noir).
		local onScreen = (phase == "Loading" or phase == "Ready")
			and (
				deps.preview == true
				or LoadingVeilRules.BootMayProceed(
					player:GetAttribute(LoadingVeilRules.Attributes.State),
					now - shownAt
				)
			)
		if onScreen and not tipOnScreen then
			tipShownAt = now -- l'astuce devient lisible maintenant
			if tipsSeen == 0 and #tips > 0 then
				tipsSeen = 1 -- la 1re astuce compte dès qu'elle est visible
			end
		end
		tipOnScreen = onScreen
		if onScreen and not handedOff and #tips > 0 and now - tipShownAt >= tipSeconds then
			showTip(tipIndex + 1, true)
		end
	end
	if phase == "Play" and newsOpen then
		autoLabel.Visible = false -- page « Nouveautés » ouverte : le départ automatique attend (repart à sa fermeture)
	elseif phase == "Play" then
		local left = BootConfig.PlayAutoSeconds - (now - (playReadyAt - 0.35))
		autoLabel.Visible = left <= 10 and left > 0
		if autoLabel.Visible then
			autoLabel.Text = Strings.Fill(T.Return.Auto, { n = math.ceil(left) })
		end
		if left <= 0 then
			playPressed = true
		end
	end
	animateArt(now)
	-- Garde-fou : jamais d'écran bloqué si le contrôleur ne relâche rien (hors « Jouer », qui part tout seul).
	if phase ~= "Play" and now - shownAt > BootConfig.SafetySeconds then
		warn("[Boot] garde-fou : écran de démarrage relâché sans contrôleur")
		BootScreen.Release()
	end
end

local function onAdvance()
	if newsOpen or NewsPage.OwnsInput() then
		return -- page « Nouveautés » par-dessus (ou refermée à l'instant) : ses touches ne lancent pas la partie
	elseif phase == "Warning" then
		return -- les boutons de l'avertissement décident
	elseif phase == "Play" then
		if os.clock() >= playReadyAt then
			playPressed = true
		end
	elseif phase == "Loading" or phase == "Ready" then
		skipRequested = true
		showTip(tipIndex + 1, true)
	end
end

-- Bandeau « NOUVEAU » du retour : la page « Nouveautés » s'ouvre par-dessus (section « Nouveau ») ; le départ
-- automatique attend ; à la fermeture, il repart de zéro et la sélection revient sur « Jouer ».
local function openNews()
	if phase ~= "Play" or newsOpen or not newsRibbon.Visible or NewsPage.OwnsInput() then
		return
	end
	newsOpen = true
	autoLabel.Visible = false
	playSound("UiConfirm", 0.6)
	NewsPage.Open({
		section = "New",
		getUiScalePreference = uiScale,
		onClosed = function()
			newsOpen = false
			if phase == "Play" then
				playReadyAt = os.clock() + 0.35 -- la pression qui ferme ne lance pas la partie
				if device() == "Gamepad" then
					GuiService.SelectedObject = playButton
				end
			end
		end,
	})
end

local function connectInput()
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if processed or newsOpen then
				return
			end
			local key = input.KeyCode
			if key == Enum.KeyCode.ButtonY or key == Enum.KeyCode.N then
				openNews()
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter or key == Enum.KeyCode.Space then
				if phase == "Warning" then
					if BootRules.WarningAcceptsInput(warnUi.visible, BootConfig.WarningInputGuard) then
						closeWarning()
					end
				else
					onAdvance()
				end
			elseif key == Enum.KeyCode.ButtonA then
				if phase == "Warning" then
					-- Rien de choisi (sélection perdue) : Croix = Continuer, après la garde de lecture.
					if BootRules.WarningAcceptsInput(warnUi.visible, BootConfig.WarningInputGuard) then
						closeWarning()
					end
				else
					onAdvance()
				end
			end
		end)
	)
	table.insert(connections, catcher.Activated:Connect(onAdvance))
	table.insert(connections, newsOpenButton.Activated:Connect(openNews))
	table.insert(
		connections,
		warnContinue.Activated:Connect(function()
			-- Garde de lecture (test PS5 du 2026-12-12) : une pression arrivée trop tôt ne ferme pas la carte.
			if not BootRules.WarningAcceptsInput(warnUi.visible, BootConfig.WarningInputGuard) then
				return
			end
			playSound("UiConfirm", 0.6)
			closeWarning()
		end)
	)
	table.insert(
		connections,
		warnReduce.Activated:Connect(function()
			touchWarning()
			playSound("UiConfirm", 0.6)
			if not applyReduce() then
				pendingReduce = true -- réglages pas encore chargés : appliqué dès qu'ils le sont
			end
			warnReduce.Text = T.Warning.Reduced
			warnReduce.Active = false
			task.delay(0.6, closeWarning)
		end)
	)
	for _, button in { warnContinue, warnReduce } do
		table.insert(connections, button.MouseEnter:Connect(touchWarning))
		table.insert(
			connections,
			button.SelectionGained:Connect(function()
				if os.clock() - warningOpenedAt > 0.2 then
					touchWarning() -- la sélection posée à l'ouverture ne compte pas
				end
			end)
		)
	end
	table.insert(
		connections,
		playButton.Activated:Connect(function()
			if phase == "Play" and not newsOpen and os.clock() >= playReadyAt then
				playPressed = true
			end
		end)
	)
	local input = deps.input
	if input and input.DeviceChanged then
		local ok, connection = pcall(function()
			return input.DeviceChanged:Connect(refreshHint)
		end)
		if ok and connection ~= nil then
			table.insert(connections, connection)
		end
	end
	table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHint))
	local last = os.clock()
	local accumulated = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			-- Temps de lecture de l'avertissement, à CHAQUE image rendue (gel exclu : BootRules.WarningStep) ; le
			-- minuteur suit ce temps (plus un Tween sur l'horloge, qui se vidait pendant un gel).
			if phase == "Warning" and warnUi.counting then
				warnUi.visible = BootRules.WarningStep(warnUi.visible, dt, BootConfig.WarningMaxFrameStep)
				local fill = warnUi.fill
				if fill and not warningTouched then
					fill.Size =
						UDim2.fromScale(BootRules.WarningTimerFill(warnUi.visible, BootConfig.WarningSeconds), 1)
				end
			end
			accumulated += dt
			if accumulated < CONST.TICK then
				return
			end
			local now = os.clock()
			local step = now - last
			last = now
			accumulated = 0
			local ok, err = pcall(update, now, step)
			if not ok then
				warn(`[Boot] {err}`)
			end
		end)
	)
end

-- ===== API =====

function BootScreen.IsActive(): boolean
	return phase ~= "Off"
end

function BootScreen.Show(dependencies: Deps)
	if phase ~= "Off" then
		return
	end
	deps = dependencies
	phase = "Dark"
	shownAt = os.clock()
	loadingShownAt = nil
	tipOnScreen, tipsSeen = false, 0
	skipRequested, warned, warningResolved, warningTouched, pendingReduce = false, false, false, false, false
	newsShown, playPressed, handedOff = false, false, false
	liveShown, newsOpen = false, false
	playReadyAt = math.huge
	progressShown, queueMax, lastGather = 0, 0, -math.huge
	seen, loadState = nil, nil
	startMusic()
	local ok, err = pcall(build)
	if not ok then
		warn(`[Boot] écran non construit : {err}`)
		stopMusic(0.5)
		cleanup()
		return
	end
	-- DEC-190 (16/12, textes des 5 premières minutes) : plus d'astuces au chargement, seulement le logo et la barre. Les
	-- astuces restent écrites (BootConfig.Tips) ; BootConfig.ShowTips les rallume.
	tips = if BootConfig.ShowTips
		then BootRules.OrderTips(BootRules.SelectTips(BootConfig.Tips :: any, flags()) :: any, os.time()) :: any
		else {}
	showTip(1, false)
	if calm() then
		placeStill()
	end
	-- Titre caché jusqu'à ce que le chargement soit visible (revealTitle).
	titleRevealed = false
	for _, child in titleGroup:GetDescendants() do
		if child:IsA("TextLabel") then
			child:SetAttribute("FinalTransparency", child.TextTransparency)
			child.TextTransparency = 1
		end
	end
	connectInput()
	refreshHint()
end

local function waitUntil(condition: () -> boolean, timeout: number)
	local deadline = os.clock() + timeout
	while not condition() and os.clock() < deadline and phase ~= "Off" do
		task.wait(0.05)
	end
end

-- Plan fixe en hauteur sur la station du joueur (caméra figée par le contrôleur) + travelling très lent.
local function stationShot(root: BasePart?)
	local camera = Workspace.CurrentCamera
	if root == nil or camera == nil or camera.CameraType ~= Enum.CameraType.Scriptable then
		return
	end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 1e-3 then
		return
	end
	local flat = look.Unit
	local p = root.Position
	local target = p + flat * 70 + Vector3.new(0, 2, 0)
	local from = p - flat * 34 + Vector3.new(0, 20, 0)
	camera.CFrame = CFrame.lookAt(from, target)
	if not calm() then
		local t = TweenService:Create(
			camera,
			TweenInfo.new(BootConfig.PlayAutoSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = CFrame.lookAt(from + flat * 7 - Vector3.new(0, 2, 0), target) }
		)
		t:Play()
		cameraTween = t
	end
end

-- Passage à la station en direct (Play du 2026-12-10 : les montagnes dessinées par-dessus la vraie station faisaient
-- bon marché). Le décor dessiné et le ciel s'effacent ; restent des étoiles discrètes, une aurore légère et la neige qui
-- tombe, par-dessus la vraie station. Aucun CanvasGroup (texture plafonnée par la qualité : image floue, roblox-ui).
local function revealLive(seconds: number)
	local drawn = art
	if drawn == nil then
		return
	end
	liveShown = true
	local style, direction = Enum.EasingStyle.Sine, Enum.EasingDirection.InOut
	local view = scenery
	if view then
		local last: Tween? = nil
		for _, object in view:GetDescendants() do
			if object:IsA("GuiObject") and object.BackgroundTransparency < 1 then
				last = tween(object, seconds, { BackgroundTransparency = 1 }, style, direction)
			end
			if object:IsA("ImageLabel") then
				last = tween(object, seconds, { ImageTransparency = 1 }, style, direction)
			end
		end
		if last then
			last.Completed:Connect(function()
				view.Visible = false
			end)
		else
			view.Visible = false
		end
	end
	tween(drawn, seconds, { BackgroundTransparency = 1 }, style, direction) -- ciel de nuit
	-- Étoiles discrètes (le scintillement s'arrête : le nouveau tween remplace la boucle), aurore légère.
	for _, star in starFrames do
		tween(star, seconds, { BackgroundTransparency = math.max(star.BackgroundTransparency, 0.72) }, style, direction)
	end
	local aurora = auroraFrame
	if aurora then
		tween(aurora, seconds, { BackgroundTransparency = 0.55 }, style, direction)
	end
	table.clear(chairs)
	table.clear(layers)
end

local function fillReturnCard()
	local valley = valleyModel()
	local owner = if valley then valley:GetAttribute(VATTR.OwnerName) else nil
	local name = if typeof(owner) == "string" and owner ~= "" then owner else player.DisplayName
	local skiers = player:GetAttribute(ATTR.SkiersPresent)
	if typeof(skiers) ~= "number" or skiers <= 0 then
		skiers = player:GetAttribute(ATTR.VisitorCount)
	end
	local summary = BootRules.ReturnSummary(name, player:GetAttribute(ATTR.Stars), skiers)
	if deps.preview then
		summary = BootRules.ReturnSummary(player.DisplayName, 3, 42)
	end
	stationName.Text = if summary.name ~= ""
		then Strings.Fill(T.Return.Station, { name = summary.name })
		else T.Return.StationNoName
	starsGlyphs.Text = BootRules.StarsGlyphs(summary.stars)
	starsText.Text = Strings.Fill(T.Return.Stars, { n = summary.stars })
	skiersText.Visible = summary.skiers > 0
	skiersText.Text = if summary.skiers == 1
		then T.Return.SkiersOne
		else Strings.Fill(T.Return.Skiers, { n = summary.skiers })
	-- Bandeau « Nouveautés » : une fois par version (identifiant déclaré au serveur seulement).
	local current = seen or {}
	local newsLine = (T.News :: any)[BootConfig.NewsId]
	local due = BootRules.NewsDue(current, BootConfig.NewsId, false, idDeclared(BootConfig.NewsId))
	if deps.preview then
		due = true
	end
	newsShown = due and typeof(newsLine) == "string" and newsLine ~= ""
	newsRibbon.Visible = newsShown
	newsText.Text = if newsShown then newsLine else ""
end

local function sendMarks()
	local current = seen or {}
	local marks = BootRules.MarksAfterBoot(current, {
		warningId = BootConfig.WarningId,
		newsId = BootConfig.NewsId,
		warned = false, -- déjà envoyé à la fermeture de l'avertissement
		newsShown = newsShown,
		newsDeclared = idDeclared(BootConfig.NewsId),
	}, newPlayer)
	for _, id in marks do
		markSeen(id)
	end
end

-- Fin du chargement (contrôleur d'arrivée). Yield. Retourne false si l'écran n'est pas actif.
function BootScreen.HandOff(kind: HandOffKind, options: HandOffOptions?): boolean
	if phase == "Off" or phase == "Closing" or phase == "Black" then
		return false
	end
	-- 1. Avertissement d'abord (au plus 60 s si le joueur réfléchit), puis le chargement visible un minimum.
	waitUntil(function()
		return warningResolved
	end, 60)
	if phase == "Off" or phase == "Closing" then
		return false
	end
	if not warningResolved then
		closeWarning()
	end
	waitUntil(function()
		local since = loadingShownAt
		return skipRequested or (since ~= nil and os.clock() - since >= BootConfig.MinLoadingSeconds)
	end, BootConfig.MinLoadingSeconds + 2)
	-- 1 bis. Astuces lues (retour PS5 du créateur, 2026-12-10 ; « au moins 2 astuces », 2026-12-11) : au moins
	-- MinTipsRead astuces montrées, la dernière restée TipReadSeconds à l'écran (comptées depuis qu'elle est visible).
	-- Rien de plus si c'est déjà le cas (chargement de 20 à 25 s) ; au plus MinTipsRead × 7 + 1 s ; la Croix (ou un
	-- clic) passe toujours.
	waitUntil(function()
		return skipRequested
			or (tipOnScreen and BootRules.TipsReadEnough(
				tipsSeen,
				os.clock() - tipShownAt,
				#tips,
				BootConfig.MinTipsRead,
				BootConfig.TipReadSeconds
			))
			or #tips == 0
	end, BootConfig.MinTipsRead * BootRules.TipMaxSeconds + 1)
	if phase == "Off" or phase == "Closing" then
		return false -- relâché pendant l'attente (garde-fou)
	end
	-- 2. La barre arrive au bout (la vraie fin est maintenant connue).
	handedOff = true
	phase = "Ready"
	waitUntil(function()
		return progressShown >= 0.999
	end, 1.2)
	if phase ~= "Ready" then
		return false
	end
	placeSkier(1)
	stageLabel.Text = T.Stages.Ready
	if kind == "First" then
		-- Nouveau joueur : noir, puis l'ouverture (début guidé inchangé). Aucune carte, aucun « Jouer ».
		sendMarks()
		stopMusic(0.8, true)
		phase = "Black"
		local t = fadeVeil(1, 0.45)
		if t then
			t.Completed:Wait()
		end
		local screen = content
		if screen then
			screen.gui.Enabled = false
		end
		return true
	end
	-- 3. Joueur qui revient : sa station en direct, sa carte, « Jouer ».
	fillReturnCard()
	if not deps.preview then
		stationShot(options and options.root)
	end
	local still = calm()
	revealLive(if still then 0.15 else 0.7)
	tipCard.Visible = false
	hintRow.Visible = false
	trackGroup.Visible = false
	returnGroup.Visible = true
	-- Titre du jeu remonté et sans sous-titre : la grande plaque de la station passe dessous sans le toucher.
	subtitleLabel.Visible = false
	if still then
		titleGroup.Position = UDim2.fromScale(0.5, CONST.RETURN_TITLE_Y)
	else
		tween(titleGroup, 0.5, { Position = UDim2.fromScale(0.5, CONST.RETURN_TITLE_Y) })
	end
	if not still then
		local holderScale = playHolder:FindFirstChild("Pulse") :: UIScale?
		if holderScale then
			holderScale.Scale = 0.85
			tween(holderScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
			task.delay(0.35, function()
				if phase == "Play" then
					loop(holderScale, 0.8, { Scale = 1.05 })
				end
			end)
		end
		local glow = playHolder:FindFirstChild("Glow")
		if glow then
			loop(glow, 0.8, { BackgroundTransparency = 0.55 })
		end
	end
	phase = "Play"
	playReadyAt = os.clock() + 0.35 -- un appui déjà en cours ne lance pas la partie
	playPressed = false
	refreshHint()
	if device() == "Gamepad" then
		GuiService.SelectedObject = playButton
	end
	-- Attente de « Jouer » : la page « Nouveautés » ouverte suspend le garde-fou (le départ automatique repart à sa
	-- fermeture) ; sinon au plus PlayAutoSeconds + 5 s après le dernier départ du compte à rebours.
	while not playPressed and phase == "Play" do
		if not newsOpen and os.clock() > playReadyAt + BootConfig.PlayAutoSeconds + 5 then
			break
		end
		task.wait(0.05)
	end
	if newsOpen then
		NewsPage.Close() -- garde-fou (Release pendant la lecture) : jamais de page orpheline par-dessus le jeu
	end
	-- 4. « Jouer » : cloche de remontée, souffle qui monte, musique qui enfle puis laisse la place à celle du jeu.
	phase = "Closing"
	sendMarks()
	playSound(BootConfig.PlayBell, 0.9)
	task.delay(0.12, function()
		playSound(BootConfig.PlayRise, 0.45)
	end)
	local sound = music
	if sound then
		tween(sound, 1.2, { Volume = BootConfig.MusicHigh * musicFactor() }, Enum.EasingStyle.Sine)
		task.delay(1.4, function()
			stopMusic(4)
		end)
	end
	local holderScale = playHolder:FindFirstChild("Pulse") :: UIScale?
	if holderScale and not still then
		tween(holderScale, 0.12, { Scale = 1.12 }, Enum.EasingStyle.Back)
	end
	task.wait(0.15)
	local fadeSeconds = if still then 0.15 else 0.45
	local screen = content
	if screen then
		for _, object in screen.root:GetDescendants() do
			if object:IsA("TextLabel") or object:IsA("TextButton") then
				tween(object, fadeSeconds, { TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			elseif object:IsA("ImageLabel") then
				tween(object, fadeSeconds, { ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			elseif object:IsA("UIStroke") then
				tween(object, fadeSeconds, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
			if object:IsA("GuiObject") and object.BackgroundTransparency < 1 then
				tween(
					object,
					fadeSeconds,
					{ BackgroundTransparency = 1 },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end
		end
	end
	local shade = vignette
	if shade then
		tween(shade, fadeSeconds, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	task.wait(fadeSeconds)
	cleanup()
	return true
end

-- Relâche l'écran : efface le noir laissé par HandOff("First"), ou tout l'écran (garde-fou, échec du contrôleur).
function BootScreen.Release()
	if phase == "Off" or phase == "Closing" then
		return -- déjà en train de se fermer (appels en double de l'arrivée : sans effet)
	end
	if phase == "Play" then
		playPressed = true -- HandOff en cours : il finit lui-même
		return
	end
	phase = "Closing"
	stopMusic(0.8)
	local v = veil
	local screen = content
	if screen then
		screen.gui.Enabled = false
	end
	local warnGui = warningScreen
	if warnGui then
		warnGui.gui.Enabled = false
	end
	if v then
		local backdrop = backdropGui
		if backdrop then
			backdrop.Enabled = false
		end
		local t = tween(v, if calm() then 0.15 else 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		t.Completed:Wait()
	end
	cleanup()
end

-- Démonstration (UI/LaunchUiDemo) : séquence complète sans contrôleur ni envoi. "First" | "Return".
function BootScreen.Preview(kind: HandOffKind, withWarning: boolean?)
	if phase ~= "Off" then
		BootScreen.Release()
		task.wait(0.5)
	end
	local fakeSeen: { [string]: any } = {}
	if kind == "Return" then
		fakeSeen.Arrival = true
	end
	if withWarning == false then
		fakeSeen[BootConfig.WarningId] = true
	end
	BootScreen.Show({ preview = true, previewSeen = fakeSeen } :: any)
	task.spawn(function()
		task.wait(3.2)
		BootScreen.HandOff(kind, nil)
		if kind == "First" then
			task.wait(1)
			BootScreen.Release()
		end
	end)
end

return BootScreen
