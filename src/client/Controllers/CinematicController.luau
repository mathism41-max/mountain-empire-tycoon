--!strict
-- CinematicController : outil de caméra des cinématiques côté client (D12) : joue un plan de Config/Cinematics, passable d'une touche, vu par ce joueur seul ; arrivée au chargement (longue au premier lancement, courte ensuite). Propriétaire : lead-luau-developer.
--
-- Règles D12 (DEC-015, DEC-016 ; docs/TechnicalArchitecture.md §8 decies) :
-- - Jouée dans le moteur, caméra LOCALE (Workspace.CurrentCamera en Scriptable) : aucun autre joueur n'est touché, le
--   serveur et la station continuent de tourner (visiteurs, revenus : rien n'est mis en pause côté serveur).
-- - Passable d'une touche : action SkipCinematic du contexte Cinematic (Croix ou Rond, Espace, Entrée, clic gauche) et
--   bouton tactile « Passer » (InputBinding.UIButton, repli Activated). Ignoré pendant Cinematics.SkipGrace s.
-- - Mouvements réduits : GuiService.ReducedMotionEnabled (réglage d'accessibilité de Roblox, lu sous pcall : À VÉRIFIER
--   en Studio ; repli UserGameSettings.ReducedMotion) OU confort « réduire les secousses » du joueur
--   (CinematicRules.IsReduced) : trajets lents, fondus au lieu des vols rapides, champ de vision fixe.
-- - Réglage « Cinématiques » (Settings.cinematics) : complètes / courtes / désactivées (CinematicRules.Choose).
-- - Pendant la lecture : BuildController.SetPaused("Cinematic") (construction, caméra et personnage figés, comme le menu),
--   HUD masqué (HudController écoute Started / Ended), écran Paramètres ignoré (MenuController), bandes noires, fondu.
-- - Rendu (constat du 2026-12-06) : la caméra reste entre MinClearance et MaxAboveGround (280) studs au-dessus du sol à
--   chaque image (rayon sur le terrain ; repli : relief du gabarit Config/ValleyTemplate) ; le terrain des points
--   lointains est demandé au moteur avant le départ (RequestStreamAroundAsync, écran noir au plus StreamTimeout s).
-- - Indicateur « déjà vu » : à la fin (jouée ou passée) d'un plan qui en porte un (arrivée du premier lancement), et
--   aussi quand le réglage la désactive, le client envoie CinematicSeen(id) ; le serveur l'enregistre (CinematicService)
--   et met à jour l'attribut Player CinematicsSeen. Aucun effet de jeu (sauf « FirstGlow » : fin de la mission 1.3,
--   seulement si elle est ouverte côté serveur ; StoryController).
-- - Textes : UI/Strings.Cinematic (ui-ux) s'il existe, sinon repli local (FALLBACK_TEXT, mêmes clés).
--
-- API publique (client) :
--   CinematicController.Started : Signal<(Info)>     -- après le gel, avant la première image
--   CinematicController.Ended : Signal<(Info)>       -- caméra rendue (info.skipped = passée)
--   CinematicController.Play(planId, options?): boolean   -- options = { short: boolean?, first: boolean? } ; false si
--                                                          -- une cinématique joue déjà, plan inconnu ou vallée absente
--   CinematicController.Skip()
--   CinematicController.IsPlaying(): boolean   -- aussi pendant l'arrivée simple du retour (voile, fondu, titre)
--   CinematicController.IsReducedMotion(): boolean
--   CinematicController.IsArrivalDone(): boolean   -- arrivée du chargement finie (jouée, passée, désactivée ou
--                                                   -- impossible) : le cadeau du jour attend ce moment (2026-12-07)
--   CinematicController.ArrivalDone : Signal<()>
--   CinematicController.SetNotebookSpotsProvider(fonction?)  -- B6 : groupes d'emplacements surlignés par le carnet
--   CinematicController.PlayMilestone(kind, onDone?)  -- paliers du grand chalet ("SummitDiscovery" | "SummitComplete",
--                                                      -- 8 s / 4 s, scène client/Cinematic/SummitScene) et du village
--                                                      -- ("VillageOpen" | "VillageComplete", scène VillageScene ; village
--                                                      -- non chargé : version sans caméra) ; onDone à la fin
--   CinematicController.SecondsSinceLastEnded(): number
--   CinematicController.HandsOnKeyLanded(): boolean   -- ouverture du nouveau début : la clé est arrivée dans la main
--   CinematicController.PlayMilestone(kind, onDone?, options?)  -- options = { markSeen: boolean? } : envoie l'accusé
--                                                    -- « déjà vu » de la séquence (seenId) si elle est jouée ou passée,
--                                                    -- ou si le réglage désactive les cinématiques (rattrapage)
--
-- Paliers (2026-12-08, Play sur le vrai profil du créateur : « VillageOpen non jouée ») : le ProgressEvent peut arriver
-- dès la connexion, avant le personnage et la vallée. PlayMilestone attend d'abord que le monde soit prêt
-- (CinematicLoading.WorldReady : profil chargé, vallée occupée par le joueur, personnage, dossier Station ; au plus
-- Cinematics.MilestoneReadyWait s), puis la fin de l'arrivée (au plus MilestoneArrivalWait s), puis qu'aucune
-- cinématique ni fenêtre ne gèle le jeu. Si la séquence ne démarre pas (scène impossible), version « désactivée ».
-- Chargement pendant la lecture (retour PS5 du 2026-12-08) : SequencePlayer et l'ancien outil (plans de Config/Cinematics)
-- suivent la trajectoire avec client/Cinematic/StreamKeeper (RequestStreamAroundAsync avant le passage de la caméra).
--
-- Arrivée sans caméra volante au RETOUR (2026-12-09, retour PS5 du créateur : bâtiments qui buguent ou disparaissent et
-- neige qui lag pendant le survol ArrivalReturn ; décision du Studio Director) :
-- - dès le démarrage du client, voile « carnet » (client/Cinematic/ArrivalScreen) ;
-- - profil chargé, vallée occupée, station et personnage présents, puis chargement de la station
--   (client/Cinematic/ArrivalLoader : RequestStreamAroundAsync autour de l'avatar et devant lui, modèles du dossier
--   Station présents et préchargés, au plus Cinematics.Arrival.LoadTimeout s) ; ligne « [Arrival] » dans la sortie ;
-- - caméra de jeu remise derrière l'avatar (SpawnCameraController.PlaceBehind), fondu, titre « Bon retour dans ta
--   station » ~3 s par-dessus le jeu (sauf cinématiques désactivées), neige légère (densité réduite puis remontée).
-- Elle compte comme une cinématique (Started / Ended avec id "ArrivalReturn", IsPlaying) jusqu'à la fin du titre :
-- l'ordre des fenêtres au démarrage reste celui de docs/ui/HUD.md §8. Pas de touche « Passer » (rien à passer : le
-- joueur peut bouger pendant le titre). Le PREMIER lancement garde l'ouverture « Opening », précédée du même
-- chargement de la station derrière le voile (qui s'efface au démarrage de l'ouverture).
--
-- Cinématiques v2 (tâche B4, DEC-043, DEC-049 ; CINEMATIQUE_OUVERTURE_V2.md v2.1) : séquences de
-- Config/CinematicShots jouées par client/Cinematic/SequencePlayer (moteur pur Utilities/ShotRules) :
-- - « Opening » (21 s, avec musique ; refaite le 2026-12-07 après le 1er test PS5) remplace l'ancienne arrivée de 39 s
--   au PREMIER lancement (identifiant « déjà vu » Arrival inchangé) ; elle finit exactement sur la caméra de jeu,
--   derrière l'avatar, regard vers la 1re plaque. Les retours : arrivée simple (ci-dessus, depuis le 2026-12-09). Réglage
--   « courtes » : « OpeningShort » (10 s) ; « désactivées » : fondu depuis le noir sur l'avatar tourné vers la plaque
--   + bannière « Une lettre d'Émile » (3 s, non bloquante).
--   RETIRÉE au premier lancement depuis le 2026-12-10 (décision du créateur ; Config/Cinematics.OpeningEnabled = false,
--   CinematicRules.ChooseArrival) : l'arrivée du premier lancement prend toujours la version « désactivée ». La séquence
--   reste dans le code : « Revoir l'arrivée » (Paramètres), MET_DebugCinematic « Opening » / « OpeningShort ».
-- - « Notebook » (8 s ; « NotebookShort » 3,5 s en réglage « courtes » ; « désactivées » : contours en fondu +
--   bannière) : déclenchée par le ProgressEvent « FreeBuildUnlocked » (achat de la plaque du carnet, PadService),
--   jamais à moins de CinematicShots.MinGapSeconds d'une autre cinématique ni pendant une fenêtre (gel).
-- - Studio seulement (aucun effet hors Studio, rien envoyé au serveur) : attribut LOCAL du joueur
--   « MET_DebugCinematic » = "Opening" | "OpeningShort" | "OpeningOff" | "Notebook" | "NotebookShort" |
--   "NotebookOff" | "SummitDiscovery" | "SummitDiscoveryShort" | "SummitComplete" | "SummitCompleteShort" |
--   "VillageOpen" | "VillageOpenShort" | "VillageOpenOff" | "VillageComplete" | "VillageCompleteShort" |
--   "VillageCompleteOff" ; « AccessoryAudit » (2026-12-11) : contrôle des accessoires (Utilities/RigAccessories.Audit)
--   imprimé dans la sortie, préfixe [Accessoires]
--   (barre de commande en mode Client :
--   game.Players.LocalPlayer:SetAttribute("MET_DebugCinematic", "Notebook")).
--
-- Ouverture du nouveau début (2026-12-17, storyboard validé par le créateur ; Config/HandsOnOpening, scène
-- client/Cinematic/HandsOnOpeningScene, règles Utilities/HandsOnOpeningRules) : au PREMIER lancement, si la boucle du
-- début est allumée pour ce joueur (attribut Player « HandsOn » de Services/HandsOnService ; attendu au plus
-- HANDS_ON_WAIT s seulement si Features.HandsOnStart est allumé), la séquence « HandsOnOpening » (≈ 31 s, passable)
-- remplace le chemin « désactivé » ; accusé « déjà vu » Arrival inchangé. Réglage « désactivées » : chemin habituel.
-- Interrupteur éteint : rien ne change. Scène impossible (gabarit de Marcel absent) : accusé Arrival « Off » et chemin
-- « désactivé ». Studio : MET_DebugCinematic « HandsOnOpening », ou MET_Debug « HandsOnOpening » (ProgressEvent du
-- même nom, Studio seulement) : rejouée sans rien envoyer.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ArrivalRules = require(Utilities:WaitForChild("ArrivalRules"))
local CinematicLoading = require(Utilities:WaitForChild("CinematicLoading"))
local CinematicRules = require(Utilities:WaitForChild("CinematicRules"))
local LoadingVeilRules = require(Utilities:WaitForChild("LoadingVeilRules"))
local RigAccessories = require(Utilities:WaitForChild("RigAccessories"))
local StreamingRules = require(Utilities:WaitForChild("StreamingRules"))
local Cinematics = require(Config:WaitForChild("Cinematics"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SpotRules = require(Utilities:WaitForChild("SpotRules"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local World = require(Config:WaitForChild("World"))
local Features = require(Config:WaitForChild("Features"))
local HandsOnOpeningRules = require(Utilities:WaitForChild("HandsOnOpeningRules"))
local SettingsTypes = require(Types:WaitForChild("Settings"))

local CinematicShots = require(Config:WaitForChild("CinematicShots"))

local BootScreen = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("BootScreen"))
local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local CinematicFolder = script.Parent.Parent:WaitForChild("Cinematic")
local ArrivalLoader = require(CinematicFolder:WaitForChild("ArrivalLoader"))
local ArrivalScreen = require(CinematicFolder:WaitForChild("ArrivalScreen"))
local NotebookScene = require(CinematicFolder:WaitForChild("NotebookScene"))
local HandsOnOpeningScene = require(CinematicFolder:WaitForChild("HandsOnOpeningScene"))
local OpeningScene = require(CinematicFolder:WaitForChild("OpeningScene"))
local SequencePlayer = require(CinematicFolder:WaitForChild("SequencePlayer"))
local StreamKeeper = require(CinematicFolder:WaitForChild("StreamKeeper"))
local SummitScene = require(CinematicFolder:WaitForChild("SummitScene"))
local VillageScene = require(CinematicFolder:WaitForChild("VillageScene"))
local HeritagePlayer = require(CinematicFolder:WaitForChild("HeritagePlayer"))
local HeritageRules = require(Utilities:WaitForChild("HeritageCinematicRules"))
local HeritageConfig = require(Config:WaitForChild("HeritageCinematic"))
local MusicProbe = require(CinematicFolder:WaitForChild("Heritage"):WaitForChild("MusicProbe"))
local BuildController = require(script.Parent:WaitForChild("BuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))
local SpawnCameraController = require(script.Parent:WaitForChild("SpawnCameraController"))

export type Info = {
	id: string, -- identifiant du plan (Config/Cinematics.Plans)
	short: boolean,
	reduced: boolean,
	first: boolean, -- arrivée du premier lancement
	skipped: boolean, -- passée par le joueur (Ended seulement)
}

-- markSeen : envoie l'accusé « déjà vu » (seenId de la séquence) à la fin, sans être l'arrivée du premier lancement.
export type PlayOptions = { short: boolean?, first: boolean?, markSeen: boolean? }

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local SATTR = ClientContract.SlopeAttributes
local LATTR = ClientContract.LiftAttributes
local BATTR = ClientContract.BuildingAttributes

local RENDER_STEP_NAME = "MET_Cinematic"
local PAUSE_REASON = "Cinematic"
local GUI_NAME = "MET_Cinematic"
local SETTINGS_WAIT = 6 -- secondes : SettingsController a lui-même un repli à 5 s
local TITLE_SECONDS = 3.5 -- durée d'affichage du titre (premier lancement / retour)
local ARRIVAL_MAX_SECONDS = 120 -- au-delà, l'arrivée est considérée comme finie (cadeau du jour, garde-fou)
local ROOT_SETTLE_SECONDS = 0.3 -- attente du placement du personnage par le serveur avant les demandes de chargement
local ARRIVAL_PAUSE_REASON = "Arrival" -- gel pendant le chargement du premier lancement (avant l'ouverture)
local HANDS_ON_ATTR = "HandsOn" -- attribut Player de Services/HandsOnService : boucle du début active
local HANDS_ON_WAIT = 2 -- s : attente au plus de cet attribut au premier lancement (drapeau de la Config allumé)
local RAY_TOP = 2000 -- studs au-dessus de l'Origin d'où part le rayon du sol (au-dessus du massif : ≈ 830)

-- Textes de repli (clés proposées pour UI/Strings.Cinematic, ui-ux).
local FALLBACK_TEXT: { [string]: string } = table.freeze({
	Skip = "Passer",
	SkipHintPrefix = "Passer : ",
	KeyGamepad = "Croix",
	KeyKeyboard = "Espace",
	ArrivalTitle = "Ta vallée t'attend",
	ReturnTitle = "Bon retour dans ta station",
	ReturnLoading = "Ta station se prépare",
	Welcome = "Bienvenue ! Suis le guide en bas de l'écran.",
})

local function text(key: string): string
	local source = (Strings :: any).Cinematic
	local value = if typeof(source) == "table" then source[key] else nil
	return if typeof(value) == "string" then value else FALLBACK_TEXT[key]
end

local CinematicController = {}

CinematicController.Started = Signal.new() :: Signal.Signal<Info>
CinematicController.Ended = Signal.new() :: Signal.Signal<Info>
CinematicController.ArrivalDone = Signal.new() :: Signal.Signal<()>
CinematicController.Text = text -- pour HudController (message de bienvenue)

local player = Players.LocalPlayer

type Playback = {
	timeline: CinematicRules.Timeline,
	info: Info,
	startedAt: number,
	skipAt: number?, -- os.clock() de la demande de passage (fondu au noir en cours)
	finished: boolean,
	savedFov: number,
	groundAt: (x: number, z: number) -> number?,
	stream: StreamKeeper.Keeper?,
}

local playing: Playback? = nil
local starting = false
local arrivalPlaying: Info? = nil -- arrivée simple du retour en cours (voile, fondu, titre ; 2026-12-09)
local arrivalDone = false -- arrivée du chargement terminée (ou abandonnée)
local startedCount = 0 -- cinématiques réellement démarrées (Started) : un palier sait si la sienne a pu jouer

-- Cinématique v2 en cours (SequencePlayer).
type SequencePlayback = {
	info: Info,
	sequence: any, -- ShotRules.Sequence (Config/CinematicShots)
	session: SequencePlayer.Session?,
	finished: boolean,
	markSeen: boolean,
}
local sequencePlaying: SequencePlayback? = nil

-- « L'héritage d'Émile » (DEC-109) : lecteur à part (client/Cinematic/HeritagePlayer), horloge calée sur la musique.
type HeritagePlayback = {
	info: Info,
	session: HeritagePlayer.Session?,
	ack: boolean, -- accusé CinematicSeen (mesure seulement : le « déjà vu » est écrit par le serveur à la réparation)
	finished: boolean,
}
local heritagePlaying: HeritagePlayback? = nil
local heritageStarting = false
local heritageResumeBlend: number? = nil
local HERITAGE_STEP_NAME = "MET_CinematicHeritage"
local lastEndedAt = -math.huge -- os.clock() de la fin de la dernière cinématique (écart de 60 s)
local notebookPending = false
local inBuildMode = false
local skipButtonBound = false
local SEQUENCE_STEP_NAME = "MET_CinematicV2"
local NOTEBOOK_WAIT_MAX = 180 -- secondes : au-delà, le carnet se joue en version « désactivée »
local DEBUG_ATTRIBUTE = "MET_DebugCinematic"

type Overlay = {
	gui: ScreenGui,
	fade: Frame,
	top: Frame,
	bottom: Frame,
	hint: TextLabel,
	skipButton: TextButton,
	title: TextLabel,
}
local overlay: Overlay? = nil

-- ===== Mouvements réduits =====

local function robloxReducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	if ok and typeof(value) == "boolean" then
		return value
	end
	local okSettings, fallback = pcall(function(): any
		return (UserSettings():GetService("UserGameSettings") :: any).ReducedMotion
	end)
	return okSettings and fallback == true
end

function CinematicController.IsReducedMotion(): boolean
	local settings = if SettingsController.IsLoaded() then SettingsController.Get() else nil
	return CinematicRules.IsReduced(robloxReducedMotion(), settings)
end

-- ===== Superposition (bandes noires, fondu, indication pour passer, titre) =====

local function make(className: string, props: { [string]: any }, parent: Instance?): Instance
	local instance = Instance.new(className)
	for key, value in props do
		(instance :: any)[key] = value
	end
	if parent then
		instance.Parent = parent
	end
	return instance
end

local function buildOverlay(): Overlay
	local existing = overlay
	if existing and existing.gui.Parent ~= nil then
		return existing
	end
	local playerGui = player:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", {
		Name = GUI_NAME,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 20, -- au-dessus du HUD
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
	}) :: ScreenGui
	local function bar(name: string, anchorY: number): Frame
		return make("Frame", {
			Name = name,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			AnchorPoint = Vector2.new(0, anchorY),
			Position = UDim2.fromScale(0, anchorY),
			Size = UDim2.fromScale(1, Cinematics.Letterbox),
			ZIndex = 1,
		}, gui) :: Frame
	end
	local top = bar("Top", 0)
	local bottom = bar("Bottom", 1)
	local fade = make("Frame", {
		Name = "Fade",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0,
		ZIndex = 5,
	}, gui) :: Frame
	local hint = make("TextLabel", {
		Name = "SkipHint",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0.96, 0, 1 - Cinematics.Letterbox / 2, 0),
		Size = UDim2.fromScale(0.3, Cinematics.Letterbox * 0.5),
		Font = Enum.Font.GothamMedium,
		TextScaled = true,
		TextColor3 = Color3.fromHex("C9D6EA"),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "",
		ZIndex = 6,
	}, gui) :: TextLabel
	make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 14 }, hint)
	local skipButton = make("TextButton", {
		Name = "SkipButton",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0.96, 0, 1 - Cinematics.Letterbox / 2, 0),
		Size = UDim2.fromScale(0.16, Cinematics.Letterbox * 0.7),
		BackgroundColor3 = Color3.fromHex("1B2A4E"),
		BackgroundTransparency = 0.1,
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.fromHex("F4F7FB"),
		Text = text("Skip"),
		Visible = false,
		ZIndex = 7,
	}, gui) :: TextButton
	make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, skipButton)
	make("UITextSizeConstraint", { MaxTextSize = 30, MinTextSize = 14 }, skipButton)
	local title = make("TextLabel", {
		Name = "Title",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.78),
		Size = UDim2.fromScale(0.7, 0.07),
		Font = Enum.Font.GothamBold,
		TextScaled = true,
		TextColor3 = Color3.fromHex("F4F7FB"),
		TextStrokeTransparency = 0.6,
		TextTransparency = 1,
		Text = "",
		ZIndex = 6,
	}, gui) :: TextLabel
	make("UITextSizeConstraint", { MaxTextSize = 56, MinTextSize = 18 }, title)
	skipButton.Activated:Connect(function()
		CinematicController.Skip()
	end)
	InputController.BindUIButton("SkipCinematic", skipButton)
	gui.Parent = playerGui
	local created: Overlay = {
		gui = gui,
		fade = fade,
		top = top,
		bottom = bottom,
		hint = hint,
		skipButton = skipButton,
		title = title,
	}
	overlay = created
	return created
end

local function refreshSkipHint(current: Overlay)
	local device = InputController.GetDevice()
	current.skipButton.Visible = device == "Touch"
	current.hint.Visible = device ~= "Touch"
	local key = if device == "Gamepad" then text("KeyGamepad") else text("KeyKeyboard")
	current.hint.Text = text("SkipHintPrefix") .. key
end

-- Noir complet tout de suite (avant le chargement des points lointains), bandes en place.
local function showCover(current: Overlay)
	current.gui.Enabled = true
	current.fade.BackgroundTransparency = 0
	current.title.TextTransparency = 1
	refreshSkipHint(current)
end

-- ===== Monde : vallée, sol, personnage, station =====

type ValleyRefs = { model: Model, origin: CFrame }

local function valleyRefs(): ValleyRefs?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" or index < 1 then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	if model == nil or not model:IsA("Model") then
		return nil
	end
	local originAttr = model:GetAttribute(VATTR.OriginCFrame)
	local originPart = model:FindFirstChild(World.OriginName)
	local origin = if typeof(originAttr) == "CFrame"
		then originAttr
		elseif originPart and originPart:IsA("BasePart") then originPart.CFrame
		else nil
	if origin == nil then
		return nil
	end
	return { model = model, origin = origin }
end

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include

-- Sol réel (rayon sur le terrain chargé) ; repli : relief du gabarit (identique au terrain dans le gabarit, D2).
local function makeGroundAt(origin: CFrame): (x: number, z: number) -> number?
	terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
	local s = World.StudsPerMeter
	return function(x: number, z: number): number?
		local top = origin.Y + RAY_TOP
		local hit = Workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -2 * RAY_TOP, 0), terrainParams)
		if hit then
			return hit.Position.Y
		end
		local relative = origin:PointToObjectSpace(Vector3.new(x, origin.Y, z))
		return origin.Y + ValleyTemplate.HeightMeters(relative.X / s, relative.Z / s) * s
	end
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function stationPoints(model: Model): { Vector2 }
	local points: { Vector2 } = {}
	local station = model:FindFirstChild(World.StationName)
	if station == nil then
		return points
	end
	local function add(child: Instance, xName: string, zName: string)
		local x, z = child:GetAttribute(xName), child:GetAttribute(zName)
		if typeof(x) == "number" and typeof(z) == "number" and x == x and z == z then
			table.insert(points, Vector2.new(x, z))
		end
	end
	for _, child in station:GetChildren() do
		if child:GetAttribute(BATTR.BuildingId) ~= nil then
			add(child, BATTR.X, BATTR.Z)
		elseif child:GetAttribute(SATTR.SlopeId) ~= nil then
			add(child, SATTR.StartX, SATTR.StartZ)
			add(child, SATTR.EndX, SATTR.EndZ)
		elseif child:GetAttribute(LATTR.LiftId) ~= nil then
			add(child, LATTR.BottomX, LATTR.BottomZ)
			add(child, LATTR.TopX, LATTR.TopZ)
		end
	end
	return points
end

-- B6 : bâtiments vivants de la station (attributs des modèles, lecture seule) pour les groupes du carnet.
local function livePlaced(): { SpotRules.Placed }
	local placed: { SpotRules.Placed } = {}
	local refs = valleyRefs()
	local station = if refs then refs.model:FindFirstChild(World.StationName) else nil
	if station == nil then
		return placed
	end
	for _, child in station:GetChildren() do
		local id, kind, spot =
			child:GetAttribute(BATTR.BuildingId), child:GetAttribute(BATTR.Kind), child:GetAttribute(BATTR.Spot)
		if typeof(id) == "number" and typeof(kind) == "string" then
			table.insert(placed, {
				id = id,
				kind = kind,
				x = 0,
				z = 0,
				rot = 0,
				spot = if typeof(spot) == "string" then spot else nil,
			})
		end
	end
	return placed
end

local function buildingZoneCenter(): Vector2
	local s = World.StudsPerMeter
	for _, zone in ValleyTemplate.Zones do
		if zone.kind == "Building" then
			return (zone.min + zone.max) / 2 * s
		end
	end
	return Vector2.zero
end

local function makeContext(refs: ValleyRefs, groundAt: (number, number) -> number?): CinematicRules.Context
	local s = World.StudsPerMeter
	local spawn = refs.model:FindFirstChild(World.SpawnName)
	local spawnLocal = NewStartLayout.Spawn() * s
	local fallback = if spawn and spawn:IsA("BasePart")
		then spawn.CFrame
		else refs.origin * CFrame.new(spawnLocal.X, 3, spawnLocal.Y) * CFrame.Angles(0, math.pi, 0)
	local root = rootPart()
	local map = Workspace:FindFirstChild(World.MapName)
	local massifModel = if map then map:FindFirstChild("Massif") else nil
	local summit = if massifModel then massifModel:FindFirstChild("Summit") else nil
	return {
		studsPerMeter = s,
		origin = refs.origin,
		character = if root then root.CFrame else nil,
		characterFallback = fallback,
		stationCenter = CinematicRules.StationCenter(stationPoints(refs.model)),
		stationFallback = buildingZoneCenter(),
		massif = if summit and summit:IsA("BasePart") then summit.Position else nil,
		groundAt = groundAt,
	}
end

-- Demande au moteur le terrain des points lointains (StreamingEnabled), en parallèle, au plus StreamTimeout s.
local function streamAhead(refs: ValleyRefs, timeline: CinematicRules.Timeline)
	if not Workspace.StreamingEnabled then
		return
	end
	local targets: { Vector3 } = {}
	local s = World.StudsPerMeter
	for _, point in Cinematics.StreamAheadMeters do
		table.insert(targets, (refs.origin * CFrame.new(point.X * s, 0, point.Y * s)).Position)
	end
	-- Plus la clé la plus éloignée du personnage (survol de la station).
	local farthest: Vector3? = nil
	local root = rootPart()
	local from = if root then root.Position else refs.origin.Position
	for _, key in timeline.keys do
		if farthest == nil or (key.position - from).Magnitude > (farthest - from).Magnitude then
			farthest = key.position
		end
	end
	if farthest then
		table.insert(targets, farthest)
	end
	local pending = #targets
	for _, target in targets do
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(target, Cinematics.StreamTimeout)
			end)
			pending -= 1
		end)
	end
	local deadline = os.clock() + Cinematics.StreamTimeout
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

-- ===== Lecture =====

local function setTitle(current: Overlay, playback: Playback, t: number)
	local shown = playback.info.first or playback.info.id == "ArrivalReturn"
	if not shown then
		current.title.TextTransparency = 1
		return
	end
	current.title.Text = if playback.info.first then text("ArrivalTitle") else text("ReturnTitle")
	-- Apparition après le fondu d'entrée, disparition douce.
	local start = Cinematics.FadeIn
	local alpha = math.min(math.clamp((t - start) / 0.6, 0, 1), math.clamp((start + TITLE_SECONDS - t) / 0.6, 0, 1))
	current.title.TextTransparency = 1 - alpha
end

local function finish(playback: Playback, skipped: boolean)
	if playback.finished then
		return
	end
	playback.finished = true
	StreamKeeper.Stop(playback.stream)
	RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	InputController.SetContext("Cinematic", false)
	InputController.ResetStates({ "SkipCinematic" })
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = playback.savedFov
	end
	BuildController.SetPaused(PAUSE_REASON, false)
	playing = nil
	lastEndedAt = os.clock()
	local seenId = playback.timeline.seenId
	if seenId and playback.info.first then
		-- DEC-107 G / K : façon de finir (mesure seulement, TelemetryService).
		Net.FireServer(Network.Names.CinematicSeen, seenId, if skipped then "Skipped" else "Finished")
	end
	local info = table.clone(playback.info)
	info.skipped = skipped
	local current = overlay
	if current then
		current.title.TextTransparency = 1
		current.top.Visible = false
		current.bottom.Visible = false
		current.hint.Visible = false
		current.skipButton.Visible = false
		if skipped then
			-- Retour de l'image en fondu (la caméra du jeu est déjà en place derrière le noir).
			task.spawn(function()
				local from = os.clock()
				while os.clock() - from < Cinematics.SkipFade and playing == nil do
					current.fade.BackgroundTransparency = math.clamp((os.clock() - from) / Cinematics.SkipFade, 0, 1)
					task.wait()
				end
				if playing == nil then
					current.gui.Enabled = false
				end
			end)
		else
			current.gui.Enabled = false
		end
	end
	CinematicController.Ended:Fire(info)
end

local function step(_dt: number)
	local playback = playing
	if playback == nil or playback.finished then
		return
	end
	local now = os.clock()
	local t = now - playback.startedAt
	StreamKeeper.Update(playback.stream, t)
	local frame = CinematicRules.Sample(playback.timeline, t)
	local position = CinematicRules.ClampHeight(frame.position, playback.groundAt(frame.position.X, frame.position.Z))
	local camera = Workspace.CurrentCamera
	if camera then
		local look = frame.look
		if (look - position).Magnitude < 1e-3 then
			look = position + camera.CFrame.LookVector
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(position, look)
		camera.FieldOfView = frame.fov
	end
	local fade = frame.fade
	local skipAt = playback.skipAt
	if skipAt then
		local skipFade = math.clamp((now - skipAt) / Cinematics.SkipFade, 0, 1)
		fade = math.max(fade, skipFade)
		if skipFade >= 1 then
			local current = overlay
			if current then
				current.fade.BackgroundTransparency = 0
			end
			finish(playback, true)
			return
		end
	end
	local current = overlay
	if current then
		current.fade.BackgroundTransparency = 1 - fade
		setTitle(current, playback, t)
	end
	if t >= playback.timeline.duration then
		finish(playback, false)
	end
end

function CinematicController.IsPlaying(): boolean
	return playing ~= nil
		or starting
		or sequencePlaying ~= nil
		or arrivalPlaying ~= nil
		or heritagePlaying ~= nil
		or heritageStarting
end

-- Durée du fondu de reprise du cycle jour / nuit demandée par la dernière cinématique (lue une fois par
-- LightingController ; nil = sa durée habituelle).
function CinematicController.TakeResumeBlend(): number?
	local value = heritageResumeBlend
	heritageResumeBlend = nil
	return value
end

-- Secondes écoulées depuis la fin de la dernière cinématique (math.huge si aucune ; bulles de Léa, lot 3 du village).
function CinematicController.SecondsSinceLastEnded(): number
	return os.clock() - lastEndedAt
end

function CinematicController.Skip()
	local heritage = heritagePlaying
	if heritage then
		-- Manette et clavier : maintenir (HeritagePlayer.Step) ; tactile : le bouton passe au premier appui.
		local session = heritage.session
		if session and InputController.GetDevice() == "Touch" then
			HeritagePlayer.RequestSkip(session)
		end
		return
	end
	local sequence = sequencePlaying
	if sequence then
		local session = sequence.session
		if session and not sequence.finished and os.clock() - session.startedAt >= Cinematics.SkipGrace then
			SequencePlayer.RequestSkip(session)
		end
		return
	end
	local playback = playing
	if playback == nil or playback.finished or playback.skipAt ~= nil then
		return
	end
	if os.clock() - playback.startedAt < Cinematics.SkipGrace then
		return
	end
	playback.skipAt = os.clock()
end

local function run(planId: string, options: PlayOptions?): boolean
	local plan = Cinematics.Plans[planId]
	local refs = valleyRefs()
	if plan == nil or refs == nil then
		warn(`[Cinematic] {planId} non joué : plan inconnu ou vallée absente`)
		return false
	end
	local short = options ~= nil and options.short == true
	local first = options ~= nil and options.first == true
	local reduced = CinematicController.IsReducedMotion()
	local current = buildOverlay()
	BuildController.SetPaused(PAUSE_REASON, true)
	showCover(current)
	current.top.Visible = true
	current.bottom.Visible = true
	local groundAt = makeGroundAt(refs.origin)
	-- Première construction pour connaître les points lointains, chargement, puis construction définitive (sol réel).
	local draft = CinematicRules.Build(plan, short, makeContext(refs, groundAt), reduced)
	streamAhead(refs, draft)
	local timeline = CinematicRules.Build(plan, short, makeContext(refs, groundAt), reduced)
	local camera = Workspace.CurrentCamera
	local playback: Playback = {
		timeline = timeline,
		info = { id = planId, short = short, reduced = reduced, first = first, skipped = false },
		startedAt = os.clock(),
		finished = false,
		savedFov = if camera then camera.FieldOfView else Cinematics.DefaultFov,
		groundAt = groundAt,
		stream = StreamKeeper.New(timeline.duration, function(t: number): (Vector3, Vector3)
			local frame = CinematicRules.Sample(timeline, t)
			return frame.position, frame.look - frame.position
		end, planId),
	}
	playing = playback
	InputController.ResetStates({ "SkipCinematic" })
	InputController.SetContext("Cinematic", true)
	CinematicController.Started:Fire(table.clone(playback.info))
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 2, step)
	return true
end

-- ===== Cinématiques v2 (séquences de Config/CinematicShots) =====

local function sceneFor(sequenceId: string): SequencePlayer.SceneModule
	if sequenceId == HandsOnOpeningRules.SequenceId then
		return HandsOnOpeningScene :: any
	elseif sequenceId == "Opening" or sequenceId == "OpeningShort" then
		return OpeningScene :: any
	elseif string.sub(sequenceId, 1, 6) == "Summit" then
		return SummitScene :: any
	elseif string.sub(sequenceId, 1, 7) == "Village" then
		return VillageScene :: any
	end
	return NotebookScene :: any
end

-- Monde de la vallée du joueur (nil si la vallée ou le personnage manquent).
local function worldContext(): SequencePlayer.WorldContext?
	local refs = valleyRefs()
	local character = player.Character
	local root = rootPart()
	if refs == nil or character == nil or root == nil then
		return nil
	end
	return {
		valley = refs.model,
		station = refs.model:FindFirstChild(World.StationName),
		origin = refs.origin,
		studsPerMeter = World.StudsPerMeter,
		groundAt = makeGroundAt(refs.origin),
		character = character,
		root = root,
	}
end

local function sceneContext(sequenceId: string): SequencePlayer.SceneContext?
	local world = worldContext()
	if world == nil then
		return nil
	end
	local gameCamera, gameFocus, fov = SequencePlayer.CaptureGameCamera(world.root)
	return SequencePlayer.MakeContext(
		sequenceId,
		world,
		gameCamera,
		gameFocus,
		fov,
		CinematicController.IsReducedMotion()
	)
end

local function refreshSequenceHint()
	SequencePlayer.SetSkipHint(InputController.GetDevice(), text("Skip"))
end

local function finishSequence(playback: SequencePlayback, skipped: boolean)
	if playback.finished then
		return
	end
	playback.finished = true
	RunService:UnbindFromRenderStep(SEQUENCE_STEP_NAME)
	local session = playback.session
	if session then
		SequencePlayer.Stop(session, skipped)
	end
	InputController.SetContext("Cinematic", false)
	InputController.ResetStates({ "SkipCinematic" })
	BuildController.SetPaused(PAUSE_REASON, false)
	sequencePlaying = nil
	lastEndedAt = os.clock()
	local seenId = playback.sequence.seenId
	if seenId and (playback.info.first or playback.markSeen) then
		-- DEC-107 G / K : façon de finir (mesure seulement, TelemetryService).
		Net.FireServer(Network.Names.CinematicSeen, seenId, if skipped then "Skipped" else "Finished")
	end
	if skipped then
		SequencePlayer.FadeBack()
	end
	local info = table.clone(playback.info)
	info.skipped = skipped
	CinematicController.Ended:Fire(info)
end

local function stepSequence(_dt: number)
	local playback = sequencePlaying
	local session = if playback then playback.session else nil
	if playback == nil or session == nil or playback.finished then
		return
	end
	local ok, status = pcall(SequencePlayer.Step, session)
	if not ok then
		warn(`[Cinematic] {playback.info.id} : {status}`)
		finishSequence(playback, false)
	elseif status == "Done" then
		finishSequence(playback, false)
	elseif status == "Skipped" then
		finishSequence(playback, true)
	end
end

local function runSequence(sequenceId: string, options: PlayOptions?): boolean
	local sequence = CinematicShots.Sequences[sequenceId]
	local ctx = sceneContext(sequenceId)
	if sequence == nil or ctx == nil then
		warn(`[Cinematic] {sequenceId} non jouée : séquence inconnue, vallée ou personnage absent`)
		return false
	end
	local first = options ~= nil and options.first == true
	local playback: SequencePlayback = {
		info = {
			id = sequenceId,
			short = string.sub(sequenceId, -5) == "Short",
			reduced = ctx.reduced,
			first = first,
			skipped = false,
		},
		sequence = sequence,
		session = nil,
		finished = false,
		markSeen = options ~= nil and options.markSeen == true,
	}
	sequencePlaying = playback
	local ok, result = pcall(
		SequencePlayer.Begin,
		ctx,
		sceneFor(sequenceId),
		ctx.defaultFov,
		InputController.GetDevice(),
		function()
			BuildController.SetPaused(PAUSE_REASON, true)
			Feedback.SetSuppressed(true)
		end
	)
	if not ok then
		warn(`[Cinematic] {sequenceId} : préparation impossible : {result}`)
		Feedback.SetSuppressed(false)
		sequencePlaying = nil
		SequencePlayer.Abort(ctx.defaultFov)
		BuildController.SetPaused(PAUSE_REASON, false)
		if sequenceId == HandsOnOpeningRules.SequenceId and first then
			-- Ouverture du nouveau début impossible (gabarit de Marcel absent) : comme le chemin « désactivé » du premier
			-- lancement (accusé Arrival « Off », caméra posée derrière l'avatar), pour ne pas la retenter à chaque fois.
			Net.FireServer(Network.Names.CinematicSeen, "Arrival", "Off")
			pcall(OpeningScene.Disabled, ctx)
		end
		return false
	end
	playback.session = result
	local button = SequencePlayer.SkipButton()
	if button and not skipButtonBound then
		skipButtonBound = true
		button.Activated:Connect(function()
			CinematicController.Skip()
		end)
		InputController.BindUIButton("SkipCinematic", button)
	end
	refreshSequenceHint()
	InputController.ResetStates({ "SkipCinematic" })
	InputController.SetContext("Cinematic", true)
	CinematicController.Started:Fire(table.clone(playback.info))
	result.startedAt = os.clock()
	RunService:BindToRenderStep(SEQUENCE_STEP_NAME, Enum.RenderPriority.Camera.Value + 2, stepSequence)
	return true
end

-- Version « désactivée » d'une séquence (aucune prise de caméra).
local function playDisabled(sequenceId: string)
	local ctx = sceneContext(sequenceId)
	if ctx == nil then
		return
	end
	local module = sceneFor(sequenceId)
	local disabled = module.Disabled
	if disabled then
		local ok, err = pcall(disabled, ctx)
		if not ok then
			warn(`[Cinematic] {sequenceId} désactivée : {err}`)
		end
	end
end

-- Attend une condition au plus `timeout` s (vérifiée toutes les 0,2 s).
local function waitFor(condition: () -> boolean, timeout: number): boolean
	local deadline = os.clock() + timeout
	while not condition() do
		if os.clock() > deadline then
			return false
		end
		task.wait(0.2)
	end
	return true
end

-- Monde prêt pour un palier (2026-12-08) : profil chargé, vallée du joueur présente et occupée par lui (station
-- reconstruite par le serveur), personnage, dossier Station (CinematicLoading.WorldReady, pur et testé).
local function milestoneWorldReady(): boolean
	local refs = valleyRefs()
	local occupied, hasStation = false, false
	if refs then
		occupied = refs.model:GetAttribute(VATTR.State) == "Occupied"
			and refs.model:GetAttribute(VATTR.OwnerUserId) == player.UserId
		hasStation = refs.model:FindFirstChild(World.StationName) ~= nil
	end
	return CinematicLoading.WorldReady({
		loaded = player:GetAttribute(ATTR.DataState) == "Loaded",
		hasValley = refs ~= nil,
		occupiedByMe = occupied,
		hasRoot = player.Character ~= nil and rootPart() ~= nil,
		hasStation = hasStation,
	})
end

-- Carnet d'Émile : attend la fin de toute autre cinématique (et 60 s après elle) et la fermeture des fenêtres.
local function requestNotebook(ignoreGap: boolean)
	if notebookPending then
		return
	end
	notebookPending = true
	task.spawn(function()
		waitFor(milestoneWorldReady, Cinematics.MilestoneReadyWait)
		local deadline = os.clock() + NOTEBOOK_WAIT_MAX
		while os.clock() < deadline do
			local gapOk = ignoreGap or os.clock() - lastEndedAt >= CinematicShots.MinGapSeconds
			if gapOk and not CinematicController.IsPlaying() and not BuildController.IsPaused() then
				break
			end
			task.wait(0.5)
		end
		notebookPending = false
		local setting = if SettingsController.IsLoaded() then SettingsController.Get().cinematics else 0
		local planId = CinematicRules.Choose("Notebook", true, setting)
		if planId == nil or os.clock() >= deadline then
			playDisabled("Notebook")
		elseif not CinematicController.Play(planId) then
			playDisabled("Notebook")
		end
	end)
end

-- Paliers (grand chalet, lot 2 ; village, lot 3) : attend que le monde soit prêt (au plus MilestoneReadyWait s ;
-- 2026-12-08 : l'ouverture du village peut être annoncée dès la connexion), la fin de l'arrivée (au plus
-- MilestoneArrivalWait s), puis qu'aucune cinématique ne joue et qu'aucune fenêtre ne gèle le jeu (au plus
-- MILESTONE_WAIT_MAX s ; pas d'écart de 60 s : le palier suit le geste du joueur). Choisit la version selon le réglage,
-- la joue, puis appelle `onDone` à la fin (jouée, passée, désactivée ou impossible). Séquence qui n'a pas pu démarrer
-- (monde absent, village non chargé : la scène refuse de se construire) : version « désactivée ».
-- options.markSeen : accusé « déjà vu » si la séquence est jouée ou passée, ou si le réglage les désactive.
local MILESTONE_WAIT_MAX = 10
local MILESTONE_PLAY_MAX = 30
-- Arène des coffres en cours (2026-12-10, Play : l'ouverture du village jouait PENDANT l'essai Limited) : le palier
-- attend la fin de l'arène (au plus ARENA_WAIT_MAX s : l'arène se rend seule au plus RevealHoldMax s après la
-- révélation), puis le délai habituel. Require paresseux : pas de dépendance au chargement entre les deux contrôleurs.
local ARENA_WAIT_MAX = 180

local function arenaPlaying(): boolean
	local ok, result = pcall(function(): boolean
		local ChestArenaController = require(script.Parent:WaitForChild("ChestArenaController")) :: any
		return ChestArenaController.IsPlaying() == true
	end)
	return ok and result == true
end

export type MilestoneOptions = { markSeen: boolean? }

function CinematicController.PlayMilestone(kind: Cinematics.Kind, onDone: (() -> ())?, options: MilestoneOptions?)
	task.spawn(function()
		local markSeen = options ~= nil and options.markSeen == true
		local ready = waitFor(milestoneWorldReady, Cinematics.MilestoneReadyWait)
		if not ready then
			warn(`[Cinematic] palier {kind} : monde non prêt après {Cinematics.MilestoneReadyWait} s`)
		end
		waitFor(function()
			return arrivalDone
		end, Cinematics.MilestoneArrivalWait)
		waitFor(function()
			return not arenaPlaying()
		end, ARENA_WAIT_MAX)
		local deadline = os.clock() + MILESTONE_WAIT_MAX
		while os.clock() < deadline and (CinematicController.IsPlaying() or BuildController.IsPaused()) do
			task.wait(0.25)
		end
		local setting = if SettingsController.IsLoaded() then SettingsController.Get().cinematics else 0
		local planId = CinematicRules.Choose(kind, true, setting)
		if planId == nil then
			playDisabled(kind)
			local sequence = CinematicShots.Sequences[kind]
			local seenId = if sequence then sequence.seenId else nil
			if markSeen and seenId then
				Net.FireServer(Network.Names.CinematicSeen, seenId, "Off")
			end
		else
			local before = startedCount
			if ready and CinematicController.Play(planId, { markSeen = markSeen }) then
				local until_ = os.clock() + MILESTONE_PLAY_MAX
				task.wait(0.1)
				while CinematicController.IsPlaying() and os.clock() < until_ do
					task.wait(0.2)
				end
			end
			if startedCount == before then
				warn(`[Cinematic] palier {kind} non joué (monde ou village non chargé) : version sans caméra`)
				playDisabled(kind)
			end
		end
		if onDone then
			local ok, err = pcall(onDone)
			if not ok then
				warn(`[Cinematic] palier {kind} : {err}`)
			end
		end
	end)
end

-- ===== « L'héritage d'Émile » (DEC-108, DEC-109) =====

export type HeritageOptions = {
	skipAt: number?,
	slowAudio: boolean?,
	aspect: string?,
	replay: boolean?, -- revoir depuis le journal : jamais d'accusé
	short: boolean?,
	debug: boolean?, -- lancement de débogage (Studio) : jamais d'accusé, réglage « désactivées » ignoré
}

local function finishHeritage(playback: HeritagePlayback)
	if playback.finished then
		return
	end
	playback.finished = true
	RunService:UnbindFromRenderStep(HERITAGE_STEP_NAME)
	local session = playback.session
	local ending = if session then HeritagePlayer.Ending(session) else "Skipped"
	InputController.SetContext("Cinematic", false)
	InputController.ResetStates({ "SkipCinematic" })
	BuildController.SetPaused(PAUSE_REASON, false)
	heritagePlaying = nil
	lastEndedAt = os.clock()
	-- La lumière du jeu a été rendue sous le noir : le cycle jour / nuit reprend en fondu de 1 s (risque 4).
	heritageResumeBlend = HeritageConfig.LightResumeSeconds
	if playback.ack then
		Net.FireServer(Network.Names.CinematicSeen, HeritageConfig.SeenId, ending)
	end
	local info = table.clone(playback.info)
	info.skipped = ending == "Skipped"
	CinematicController.Ended:Fire(info)
end

local function stepHeritage(dt: number)
	local playback = heritagePlaying
	local session = if playback then playback.session else nil
	if playback == nil or session == nil or playback.finished then
		return
	end
	local ok, status = pcall(HeritagePlayer.Step, session, dt)
	if not ok then
		warn(`[Heritage] {status}`)
		pcall(HeritagePlayer.Abort, session)
		finishHeritage(playback)
	elseif status == "Done" then
		finishHeritage(playback)
	end
end

-- Préchargement (musique, gestes, décor) : appelé à l'étape 2 de la quête de la grande réparation (ProgressEvent
-- « HeritagePrepare ») et au départ.
function CinematicController.PrepareHeritage()
	local world = worldContext()
	local ctx = if world then sceneContext(HeritageConfig.SequenceId) else nil
	HeritagePlayer.Prepare(ctx)
end

-- Joue « L'héritage d'Émile » (non bloquant). Attend au plus 10 s que le monde soit prêt et qu'aucune autre cinématique
-- ne joue. Réglage « Cinématiques » : désactivées -> rien (sauf revoir et débogage) ; courtes -> plans 6 à 8.
function CinematicController.PlayHeritage(options: HeritageOptions?): boolean
	local raw = options or {}
	if heritagePlaying ~= nil or heritageStarting then
		return false
	end
	local replay = raw.replay == true
	local debug = raw.debug == true
	local setting = if SettingsController.IsLoaded() then SettingsController.Get().cinematics else 0
	if setting == 2 and not replay and not debug then
		print("[Heritage] réglage « Cinématiques : désactivées » : pas de cinématique")
		return false
	end
	heritageStarting = true
	task.spawn(function()
		local ready = waitFor(function()
			return milestoneWorldReady()
				and playing == nil
				and not starting
				and sequencePlaying == nil
				and arrivalPlaying == nil
		end, 10)
		local ctx = if ready then sceneContext(HeritageConfig.SequenceId) else nil
		if ctx == nil then
			heritageStarting = false
			warn("[Heritage] non jouée : monde pas prêt ou autre cinématique en cours après 10 s")
			return
		end
		local parsed = HeritageRules.ParseOptions(raw, HeritageConfig.Aspects, #HeritageConfig.Shots)
		parsed.short = parsed.short or (setting == 1 and not debug and not replay)
		local playback: HeritagePlayback = {
			info = { id = "Heritage", short = parsed.short, reduced = ctx.reduced, first = false, skipped = false },
			session = nil,
			ack = not replay and not debug,
			finished = false,
		}
		heritagePlaying = playback
		heritageStarting = false
		local ok, result = pcall(HeritagePlayer.Begin, ctx, parsed, InputController.GetDevice(), function()
			BuildController.SetPaused(PAUSE_REASON, true)
			Feedback.SetSuppressed(true)
		end)
		if not ok then
			warn(`[Heritage] préparation impossible : {result}`)
			heritagePlaying = nil
			Feedback.SetSuppressed(false)
			BuildController.SetPaused(PAUSE_REASON, false)
			return
		end
		playback.session = result
		local button = SequencePlayer.SkipButton()
		if button and not skipButtonBound then
			skipButtonBound = true
			button.Activated:Connect(function()
				CinematicController.Skip()
			end)
			InputController.BindUIButton("SkipCinematic", button)
		end
		InputController.ResetStates({ "SkipCinematic" })
		InputController.SetContext("Cinematic", true)
		CinematicController.Started:Fire(table.clone(playback.info))
		RunService:BindToRenderStep(HERITAGE_STEP_NAME, Enum.RenderPriority.Camera.Value + 2, stepHeritage)
	end)
	return true
end

-- Revoir depuis le journal (souvenir « L'héritage d'Émile », risque 9) : même lecteur, station telle qu'elle est.
function CinematicController.ReplayHeritage(): boolean
	return CinematicController.PlayHeritage({ replay = true })
end

function CinematicController.SetNotebookSpotsProvider(provider: (() -> { { NotebookScene.Spot } })?)
	NotebookScene.SetSpotsProvider(provider)
end

function CinematicController.Play(planId: string, options: PlayOptions?): boolean
	if playing ~= nil or starting or sequencePlaying ~= nil or arrivalPlaying ~= nil then
		return false
	end
	if CinematicShots.Sequences[planId] ~= nil then
		starting = true
		task.spawn(function()
			local ok, result = pcall(runSequence, planId, options)
			starting = false
			if not ok then
				warn(`[Cinematic] {planId} : {result}`)
				sequencePlaying = nil
				BuildController.SetPaused(PAUSE_REASON, false)
			end
		end)
		return true
	end
	if Cinematics.Plans[planId] == nil then
		return false
	end
	starting = true
	task.spawn(function()
		local ok, result = pcall(run, planId, options)
		starting = false
		if not ok or result ~= true then
			if not ok then
				warn(`[Cinematic] {planId} : {result}`)
			end
			BuildController.SetPaused(PAUSE_REASON, false)
			local current = overlay
			if current then
				current.gui.Enabled = false
			end
		end
	end)
	return true
end

-- ===== Arrivée (au chargement du profil) =====

-- Voile de chargement plein écran (ReplicatedFirst/MET_LoadingVeil, 2026-12-10) : le monde autour de l'avatar est
-- prêt (station chargée), ou l'arrivée est finie / impossible : il peut se lever (attribut LOCAL, jamais envoyé).
local function markWorldShown()
	player:SetAttribute(LoadingVeilRules.Attributes.WorldReady, true)
end

local function markArrivalDone()
	markWorldShown()
	if arrivalDone then
		return
	end
	arrivalDone = true
	CinematicController.ArrivalDone:Fire()
end

-- Points demandés au moteur avant l'ouverture : l'avatar et ce que la caméra de jeu verra devant lui.
local function arrivalFocus(refs: ValleyRefs): { Vector3 }
	local root = rootPart()
	if root == nil then
		local spawnLocal = NewStartLayout.Spawn() * World.StudsPerMeter
		return { (refs.origin * CFrame.new(spawnLocal.X, 0, spawnLocal.Y)).Position }
	end
	local points = { root.Position }
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude > 1e-3 then
		table.insert(points, root.Position + look.Unit * Cinematics.Arrival.LookAhead)
		-- Audit C-02 (2026-12-11) : décor lointain dans le champ de la caméra (400 et 800 studs, 3 directions).
		for _, point in StreamingRules.FocusPoints(root.Position, look) do
			table.insert(points, point)
		end
	end
	return points
end

local function snowSetting(): number?
	if not SettingsController.IsLoaded() then
		return nil
	end
	local graphics = (SettingsController.Get() :: any).graphics
	return if typeof(graphics) == "table" and typeof(graphics.snow) == "number" then graphics.snow else nil
end

-- Chargement de la station derrière le voile (gel du jeu pendant l'attente), ligne « [Arrival] », puis caméra de jeu
-- remise derrière l'avatar (le gel rend la caméra Custom).
local function loadStation(refs: ValleyRefs, kind: string, reason: string)
	BuildController.SetPaused(reason, true)
	-- Le serveur pose le personnage sur son point d'apparition une image après son apparition (ValleyService).
	task.wait(ROOT_SETTLE_SECONDS)
	-- Chargement du début (consigne du créateur du 2026-12-11) : toute la vallée, décors, sons, animations, gabarits R15
	-- ; au moins Config/Streaming.Startup.MinSeconds depuis la 1re image quand l'écran de démarrage montre ses astuces.
	local ok, result =
		pcall(ArrivalLoader.Wait, refs.model, arrivalFocus(refs), kind, { withTips = BootScreen.IsActive() })
	if ok then
		print(ArrivalRules.Summary(result))
	else
		warn(`[Arrival] {kind} : chargement interrompu : {result}`)
	end
	BuildController.SetPaused(reason, false)
	RunService.RenderStepped:Wait()
	SpawnCameraController.PlaceBehind()
	markWorldShown()
end

-- Retour (2026-12-09, remplace le survol ArrivalReturn) : voile carnet pendant le chargement, fondu sur la caméra de
-- jeu, titre « Bon retour dans ta station » ~3 s (sauf cinématiques désactivées), neige légère. Compte comme une
-- cinématique (Started / Ended, IsPlaying) : HUD masqué, fenêtres et messages en attente jusqu'à la fin du titre
-- (ordre au démarrage, docs/ui/HUD.md §8). Le joueur peut bouger pendant le titre (gel levé avant le fondu).
local function playReturnArrival(refs: ValleyRefs, setting: number, short: boolean)
	local info: Info = {
		id = "ArrivalReturn",
		short = short,
		reduced = CinematicController.IsReducedMotion(),
		first = false,
		skipped = false,
	}
	local before = startedCount
	arrivalPlaying = info -- IsPlaying vrai dès le chargement (paliers, carnet et fenêtres attendent)
	local ok, err = pcall(function()
		loadStation(refs, "retour", PAUSE_REASON)
		-- Started APRÈS le chargement (≥ 0,9 s) : les contrôleurs qui l'écoutent (HUD, fenêtres) ont démarré ; le voile
		-- est encore plein, le HUD se masque derrière lui.
		CinematicController.Started:Fire(table.clone(info))
		if BootScreen.IsActive() then
			-- Séquence au démarrage (ui-ux, 2026-12-10, docs/ui/DEMARRAGE.md) : l'écran de chargement montre la station
			-- en direct (caméra figée), la carte de la station et « Jouer » ; il fait lui-même le fondu vers le jeu.
			ArrivalScreen.HideCover()
			BuildController.SetPaused(PAUSE_REASON, true)
			BootScreen.HandOff("Return", { root = rootPart() })
			BuildController.SetPaused(PAUSE_REASON, false)
			RunService.RenderStepped:Wait()
			SpawnCameraController.PlaceBehind()
			ArrivalScreen.StartSnow(snowSetting())
		else
			ArrivalScreen.Reveal({
				title = if ArrivalRules.ShowTitle(setting) then text("ReturnTitle") else nil,
				snowPercent = snowSetting(),
			})
		end
	end)
	if not ok then
		warn(`[Arrival] retour : {err}`)
		ArrivalScreen.HideCover()
	end
	BuildController.SetPaused(PAUSE_REASON, false)
	arrivalPlaying = nil
	lastEndedAt = os.clock()
	if startedCount ~= before then
		CinematicController.Ended:Fire(table.clone(info)) -- seulement après un Started (échec avant : ni l'un ni l'autre)
	end
end

-- Premier lancement : même chargement de la station derrière le voile, puis l'ouverture (le voile s'efface quand elle
-- démarre ; version « désactivée » : fondu depuis le noir et bannière).
local function playFirstArrival(refs: ValleyRefs, planId: string?, short: boolean)
	loadStation(refs, "premier lancement", ARRIVAL_PAUSE_REASON)
	-- Séquence au démarrage (ui-ux) : avertissement et chargement finis, fondu au noir ; l'écran est relâché quand
	-- l'ouverture démarre (début guidé inchangé : ni « Jouer », ni carte d'absence pour un nouveau joueur).
	if BootScreen.IsActive() then
		-- Personnage et caméra figés pendant l'avertissement éventuel (le joueur lit), puis caméra de jeu replacée.
		BuildController.SetPaused(ARRIVAL_PAUSE_REASON, true)
		BootScreen.HandOff("First")
		BuildController.SetPaused(ARRIVAL_PAUSE_REASON, false)
		RunService.RenderStepped:Wait()
		SpawnCameraController.PlaceBehind()
	end
	if planId == nil then
		-- Désactivées, ou ouverture retirée (Config/Cinematics.OpeningEnabled = false, décision du créateur du
		-- 2026-12-10 : c'est le chemin de TOUS les nouveaux joueurs) : l'arrivée du premier lancement est considérée
		-- comme vue (pas de rattrapage plus tard) ; fondu depuis le noir sur l'avatar tourné vers la 1re plaque +
		-- bannière « Une lettre de Steve ». Caméra posée et voile de l'arrivée retiré SOUS le noir du démarrage, puis
		-- le noir se lève (avant : le voile cuir de l'arrivée réapparaissait 0,35 s entre les deux noirs).
		-- Rien n'attend de Started / Ended ici : la main est rendue à la fin de loadStation (gel levé), la réplique M1
		-- de Marcel, le guide et le projecteur attendent IsArrivalDone (markArrivalDone, à la sortie de playArrival).
		Net.FireServer(Network.Names.CinematicSeen, "Arrival", "Off")
		playDisabled("Opening")
		ArrivalScreen.HideCover()
		BootScreen.Release()
		return
	end
	local connection = CinematicController.Started:Connect(function()
		ArrivalScreen.HideCover()
		task.spawn(BootScreen.Release)
	end)
	if CinematicController.Play(planId, { short = short, first = true }) then
		-- Fin normale, passée ou échec du lancement (sans Ended) : l'arrivée est finie dès que plus rien ne joue.
		waitFor(function()
			return not CinematicController.IsPlaying()
		end, ARRIVAL_MAX_SECONDS)
	end
	connection:Disconnect()
	ArrivalScreen.HideCover()
end

local function playArrival()
	-- Voile carnet dès le démarrage du client : rien du monde en cours de chargement n'est montré.
	ArrivalScreen.ShowCover(text("ReturnLoading"))
	local loaded = waitFor(function()
		return player:GetAttribute(ATTR.DataState) == "Loaded"
	end, Cinematics.WaitTimeout)
	if not loaded then
		ArrivalScreen.HideCover()
		return
	end
	waitFor(SettingsController.IsLoaded, SETTINGS_WAIT)
	-- Station reconstruite par le serveur (vallée occupée par ce joueur, dossier Station) et personnage présents.
	if not waitFor(milestoneWorldReady, Cinematics.WaitTimeout) then
		warn("[Arrival] monde incomplet (vallée occupée, station ou personnage) : arrivée quand même")
	end
	local refs = valleyRefs()
	if refs == nil or rootPart() == nil then
		warn("[Cinematic] Arrivée non jouée : vallée ou personnage absent")
		ArrivalScreen.HideCover()
		return
	end
	local seen = CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
	local first = seen.Arrival == nil
	local setting = SettingsController.Get().cinematics
	-- Nouveau début (Features.HandsOnStart, parties neuves seulement) : « Marcel sur son banc » au premier lancement.
	-- Interrupteur éteint dans la Config : aucune attente, aucun changement.
	local handsOn = player:GetAttribute(HANDS_ON_ATTR) == true
	if not handsOn and HandsOnOpeningRules.WaitForLoop(first, Features.HandsOnStart) then
		handsOn = waitFor(function()
			return player:GetAttribute(HANDS_ON_ATTR) == true
		end, HANDS_ON_WAIT)
	end
	local handsOnPlan = HandsOnOpeningRules.Choose(first, handsOn, setting, SettingsTypes.Enums.Cinematics.Off)
	if handsOnPlan then
		print("[Arrival] premier lancement, boucle du début : ouverture « Marcel sur son banc »")
		playFirstArrival(refs, handsOnPlan, false)
		return
	end
	-- Ouverture du premier lancement retirée (Config/Cinematics.OpeningEnabled, 2026-12-10) : planId nil -> version
	-- « désactivée » ci-dessus. MET_DebugCinematic « Opening » et « Revoir l'arrivée » la jouent toujours.
	local planId, short = CinematicRules.ChooseArrival(first, setting, Cinematics.OpeningEnabled)
	if first then
		playFirstArrival(refs, planId, short)
	else
		playReturnArrival(refs, setting, short)
	end
end

function CinematicController.IsArrivalDone(): boolean
	return arrivalDone
end

-- Ouverture du nouveau début : la clé a sauté dans la main de la copie de l'avatar (Controllers/HandsOnRepairController
-- pose alors la sienne tout de suite, sans éclat ni son : raccord exact).
function CinematicController.HandsOnKeyLanded(): boolean
	return HandsOnOpeningScene.KeyLanded()
end

-- 2026-12-08 (retour PS5 du créateur : « je n'ai pas pu voir la cinématique ») : rejoue la cinématique d'arrivée
-- complète (« Opening », 21 s, passable) à la demande, depuis l'écran Paramètres. Entièrement LOCAL : sans `first`,
-- aucun CinematicSeen n'est envoyé ; rien n'est demandé au serveur (ni récompense, ni histoire, ni « déjà vu »).
-- Attend au plus 3 s qu'aucune fenêtre ne gèle le jeu (fermeture de l'écran Paramètres). false si une cinématique
-- joue déjà ou si le profil n'est pas chargé.
local REPLAY_WAIT_MAX = 3

function CinematicController.ReplayOpening(): boolean
	if CinematicController.IsPlaying() or player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return false
	end
	task.spawn(function()
		local deadline = os.clock() + REPLAY_WAIT_MAX
		while os.clock() < deadline and BuildController.IsPaused() do
			task.wait(0.1)
		end
		if CinematicController.IsPlaying() or not CinematicController.Play("Opening") then
			warn("[Cinematic] revoir l'arrivée : refusée (une cinématique joue déjà ?)")
		end
	end)
	return true
end

function CinematicController.Init() end

function CinematicController.Start()
	-- Pendant toute cinématique (séquences v2 et anciens plans), aucun retour de jeu par-dessus (textes « +3,00 € »,
	-- « +1 XP », pièces des visiteurs : UI/Feedback.SetSuppressed, retour PS5/Play du 2026-12-07).
	CinematicController.Started:Connect(function()
		startedCount += 1
		Feedback.SetSuppressed(true)
	end)
	CinematicController.Ended:Connect(function()
		Feedback.SetSuppressed(false)
	end)
	-- B6 : emplacements du carnet = gabarit + station vivante (SpotRules.NotebookGroups).
	NotebookScene.SetSpotsProvider(function(): { { NotebookScene.Spot } }
		return SpotRules.NotebookGroups(livePlaced()) :: any
	end)
	local action = InputController.GetAction("SkipCinematic")
	if action then
		action.Pressed:Connect(CinematicController.Skip)
	else
		warn("[Cinematic] Action SkipCinematic absente (Config/InputActions)")
	end
	InputController.DeviceChanged:Connect(function()
		local current = overlay
		if current and playing ~= nil then
			refreshSkipHint(current)
		end
		if sequencePlaying ~= nil then
			refreshSequenceHint()
		end
	end)
	-- Mode construction : les contours du carnet laissés à l'écran s'effacent dès que le joueur construit.
	NotebookScene.SetBuildModeCheck(function()
		return inBuildMode
	end)
	BuildController.StateChanged:Connect(function()
		inBuildMode = BuildController.GetStatus().mode == "Build"
	end)
	-- Carnet d'Émile : achat de la plaque du carnet (PadService -> ProgressEvent existant, aucune Remote ajoutée).
	local okEvent, errEvent = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		local kind = (payload :: any).kind
		if kind == "FreeBuildUnlocked" then
			requestNotebook(false)
		elseif kind == "HeritagePrepare" then
			CinematicController.PrepareHeritage()
		elseif kind == "HeritageCinematic" then
			-- Options de débogage (skipAt, slowAudio, aspect) : lues en Studio seulement.
			local sent = (payload :: any).heritage
			local options: HeritageOptions = {}
			if RunService:IsStudio() and typeof(sent) == "table" then
				options = {
					skipAt = sent.skipAt,
					slowAudio = sent.slowAudio,
					aspect = sent.aspect,
					short = sent.short,
					debug = sent.debug == true,
				}
			end
			CinematicController.PlayHeritage(options)
		elseif kind == "HeritageProbe" and RunService:IsStudio() then
			task.spawn(MusicProbe.Run)
		elseif kind == "HandsOnOpening" and RunService:IsStudio() then
			-- MET_Debug « HandsOnOpening » (Studio, boucle du début allumée) : rejouée, rien n'est envoyé.
			if not CinematicController.Play(HandsOnOpeningRules.SequenceId) then
				warn("[Cinematic] HandsOnOpening : refusée (une cinématique joue déjà ?)")
			end
		end
	end)
	if not okEvent then
		warn(`[Cinematic] ProgressEvent non suivi : {errEvent}`)
	end
	-- Studio seulement : rejouer une séquence v2 sans rien changer au profil (attribut LOCAL, jamais envoyé).
	if RunService:IsStudio() then
		player:GetAttributeChangedSignal(DEBUG_ATTRIBUTE):Connect(function()
			local wanted = player:GetAttribute(DEBUG_ATTRIBUTE)
			if typeof(wanted) ~= "string" or wanted == "" then
				return
			end
			player:SetAttribute(DEBUG_ATTRIBUTE, nil)
			if wanted == "Heritage" or wanted == "HeritageShort" then
				if not CinematicController.PlayHeritage({ debug = true, short = wanted == "HeritageShort" }) then
					warn("[Heritage] débogage : refusée (une cinématique joue déjà ?)")
				end
				return
			elseif wanted == "HeritageProbe" then
				task.spawn(MusicProbe.Run)
				return
			elseif wanted == "AccessoryAudit" then
				-- 2026-12-11 (écharpes qui volent) : poignées d'accessoires libres, orphelines, figées ou visibles sans
				-- leur corps, dans tout le Workspace de ce client (Utilities/RigAccessories.Audit).
				print(`[Accessoires] {RigAccessories.Describe(RigAccessories.Audit(Workspace), 20)}`)
				return
			end
			if wanted == "OpeningOff" then
				playDisabled("Opening")
			elseif wanted == "NotebookOff" then
				playDisabled("Notebook")
			elseif wanted == "VillageOpenOff" or wanted == "VillageCompleteOff" then
				playDisabled(string.sub(wanted, 1, -4))
			elseif
				wanted == "Opening"
				or wanted == "OpeningShort"
				or wanted == "Notebook"
				or wanted == "NotebookShort"
				or wanted == "SummitDiscovery"
				or wanted == "SummitDiscoveryShort"
				or wanted == "SummitComplete"
				or wanted == "SummitCompleteShort"
				or wanted == "VillageOpen"
				or wanted == "VillageOpenShort"
				or wanted == "VillageComplete"
				or wanted == "VillageCompleteShort"
				or wanted == HandsOnOpeningRules.SequenceId
			then
				-- Sans `first` : aucun CinematicSeen envoyé.
				if not CinematicController.Play(wanted) then
					warn(`[Cinematic] débogage : {wanted} refusée (une cinématique joue déjà ?)`)
				end
			else
				warn(`[Cinematic] débogage : valeur inconnue {wanted}`)
			end
		end)
	end
	task.spawn(function()
		local ok, err = pcall(playArrival)
		if not ok then
			warn(`[Cinematic] arrivée : {err}`)
		end
		-- Séquence au démarrage : jamais d'écran laissé à l'écran (arrivée impossible, échec, délai).
		pcall(BootScreen.Release)
		markArrivalDone()
	end)
end

return CinematicController
