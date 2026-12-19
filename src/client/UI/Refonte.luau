--!strict
-- Refonte : point d'entrée UNIQUE de l'interface de la refonte (étape B3) : monte le HUD à icônes, les boutons au sol et le guidage, le guichet, le cadeau du jour et les boosts, Ma station (Arbre, Équipe) et les sous-améliorations ; choisit l'invite « [Carré] … » ; route les réponses du serveur. Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md (maquettes validées, DEC-045) ; DEC-040 à DEC-048 ; ARBRE_COMPETENCES_XP.md.
--
-- Branchement par le Lead Luau (UiController, voir REFONTE_UI.md §15) :
--   local refonte = UiController.Load("Refonte", { "Init", "Interact" })
--   refonte.Init({ send = function(name, ...) Net.FireServer(name, ...) return true end,
--                  results = <signal des ActionResult>, progress = <signal des ProgressEvent>,
--                  input = InputController, build = BuildController, cinematic = CinematicController,
--                  groomer = GroomerController, menu = MenuController,
--                  onJournal = UiController.ToggleJournal, onSettings = MenuController.Toggle,
--                  onBoard = UiController.ToggleStationPanel,
--                  onBuild = GuidedBuildController.Toggle, guided = GuidedBuildController,
--                  onColors = UiController.OpenColors,
--                  getUiScalePreference = MenuController.GetUiScale, uiScaleChanged = MenuController.UiScaleChanged })
--   Action Interact (Carré / E)        -> Refonte.Interact()
--   Action ToggleRewards (croix droite / R) -> Refonte.ToggleRewards()
--   ToggleStationPanel (croix haut / N) -> Refonte.ToggleStation()   (« Ma station » : Arbre · Équipe · Station)
--   Refonte.InteractTargetChanged (Signal<string?>) : "Serve" | "Pad" | "Spot" | "Upgrade" | nil, pour activer un contexte
--   d'entrée prioritaire (Sink) seulement quand une invite existe, comme le contexte Heritage.
--   Refonte.WindowChanged (Signal<boolean>) : une fenêtre de la refonte s'ouvre / se ferme (geler la construction,
--   la caméra et la croix de la manette comme pour le journal).
--
-- Règles :
-- - Intentions seulement (`send`) ; le serveur décide de tout. Sans `send` (Remote pas encore branchée) : refus doux
--   « Pas encore disponible », rien ne casse. Sans `results` / `progress` : affichage tiré des attributs seulement.
-- - Priorité de l'invite (REFONTE §14 point 1) : tapis de service (Encaisser) > bouton au sol > plaque d'emplacement
--   (« Construire ici », B6, UI/SpotPads) > bâtiment (Améliorer).
-- - Cinématique en cours : HUD caché, aucune invite, aucune fenêtre.
-- - Cadeau du jour (retour du 2026-12-07) : ouvert tout seul une fois par session, après la cinématique d'arrivée
--   (CinematicController.IsArrivalDone), après le 1er bouton acheté au premier lancement et la fin de son effet
--   (DailyRules.ShouldAutoOpen) ; ensuite, badge seulement. ProgressEvent « Coin » : pièce des employés (CounterPrompt).
-- - Guide des Neiges (lot V1-G, ui-ux 2026-12-08) : UI/GuideCard (carte de fin de visite, Remote Notice « GuideVisit »,
--   file UI/Notices) ; ligne « dans ta station » dans UI/RefonteHud ; ligne du journal dans UI/StoryJournal.
-- - Carte de retour (DEC-066, lot V1-1, ui-ux 2026-12-08) : UI/OfflineCard (écouteur de la Remote Notice « OfflineIncome »,
--   repli par les attributs OfflineIncomeCents / Minutes) ; ouverte une fois par session par tryOfflineCard, avant le cadeau
--   du jour, après la cinématique d'arrivée ; fermée si une cinématique démarre (elle revient après).
-- - Grand chalet (DEC-059, lot 2, ui-ux 2026-12-07) : UI/SummitUi (invites du sommet, trajets, longue-vue, messages)
--   et onglet « Chalet » de Ma station (UI/SummitView). Contrôleur : `deps.summit` (à transmettre par UiController),
--   sinon Controllers/SummitController retrouvé et requis ici (déjà chargé par Lifecycle ; il ne requiert pas Refonte).
--   Priorité de l'invite : guichet > bouton au sol (s'il est à moins de 6 studs quand une invite du sommet existe) >
--   emplacement > sommet (Redescendre, Longue-vue, Lancer la soirée) > bâtiment. PadGuide reçoit `guideAllows`
--   (SummitController.GuideAllows : jamais de guidage vers une plaque du sommet avant la découverte ni depuis la vallée).
-- - Village de montagne (DEC-062, lot 2 interface, ui-ux 2026-12-08, docs/ui/VILLAGE_UI.md) : UI/VillageUi reçoit
--   l'ActionResult « VillageMove » et les ProgressEvent « VillageOpened » / « VillagePlate » (message d'une ligne,
--   pastille sur Ma station, qui s'ouvre alors sur l'onglet Village) ; onglet « Village » de Ma station (UI/VillageView :
--   « Montrer », « Déplacer »). Aucun contrôleur requis : intentions par `send`, état lu dans l'attribut VillageState.
-- - DEC-087 (ui-ux 2026-12-09, docs/ui/BEAUTE_PALIERS_UI.md) : ProgressEvent « BeautyTier » -> UI/BeautyUi (bannière de
--   palier) ; « VillageLevel » -> UI/VillageUi (message « Niveaux 3 / 12 »). Les deux rafraîchissent Ma station.
-- - Contenu V1 (lot V1-2, ui-ux 2026-12-08) : UI/V1Ui reçoit le ProgressEvent « V1Plate » (message d'une ligne après chaque
--   plaque de l'école de ski) et annonce les primes « 3e piste » et « école ouverte » (attributs ObjectivesDone, ThirdSlopeGoal).
-- - Astuce de course : après 8 s de marche continue sans jamais avoir couru (2 fois par session au plus, 2 min d'écart ;
--   plus jamais après une 1re course). DEC-071 (lot U1-UI-2) : « Pousse le stick gauche à fond pour courir ! »,
--   « Garde Z enfoncée : au bout d'un instant, tu cours ! », « Pousse le joystick jusqu'au bord… » selon l'appareil.
-- - Prise en main Ultra (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §1.4) : carrousel UI/Onboarding ouvert par
--   tryOnboarding AVANT la carte de retour et le cadeau du jour (qui attendent Onboarding.IsPending), après l'arrivée et
--   0,6 s de calme ; pendant le carrousel, les messages (Toast) et les répliques de Marcel (Voice) attendent dans la file ;
--   carte 4 en bandeau : UI/PadGuide montre les empreintes (garde `isBlocked` levée pour lui seul).
-- - Vitesse ×2 du début (PRISE_EN_MAIN_ULTRA §3, lot U1-UI-2) : tuile de UI/RefonteHud (toucher, clic) et touche
--   SpeedToggle (L1 / clavier, liée par Controllers/SpeedController) passent par la MÊME porte (Refonte.CanToggleSpeed,
--   SpeedTileRules.CanToggle) : rien pendant une cinématique, une fenêtre (dont le carrousel, qui lit aussi L1), les
--   Paramètres, un gel, la construction ou la dameuse. Contrôleur : `deps.speed`, sinon Controllers/SpeedController
--   retrouvé et requis ici (comme le grand chalet) ; porte posée par SpeedController.SetInputGate s'il l'expose.
-- - Mission 7.2 (lot U0-B, P3) : « Pistes damées 1 / 3 » + « Prochaine sortie : la piste bleue » sur la ligne d'objectif
--   du haut (RefonteHud.SetStoryGoal ; le sommet passe devant), seulement mission Ch07M2 ouverte et hors conduite
--   (UI/GroomerScreen dit alors la piste en cours). Règles pures : UI/GroomGoalRules.
-- - Relecture QA du 2026-12-09 (DEC-097 points 27 et 28) : réplique de l'histoire à l'écran -> SnowballController
--   .SetBusy("Dialogue") (M4) ; en motoneige (SnowmobileController.IsRiding) : « bloqué », sac caché et touches du sac
--   inactives (m11), pas de lancer ; UI/SnowmobileUi (invite « Monter derrière », m6 ; écran de conduite) ;
--   « Ouvrir encore » du résumé des coffres -> UI/ChestPicker.Request.
-- - Soirée de test (2026-12-10, décision du créateur, docs/ui/HUD.md §10) : le menu des coffres (UI/ChestPicker) n'avait
--   aucun point d'entrée. Le médaillon « Cadeaux » devient « Boutique » (même touche : croix droite / R ->
--   Refonte.ToggleRewards) : onglets Cadeau du jour (UI/DailyGift) · Coffres (UI/ChestPicker), UI/ShopTabs, L1 / R1.
--   L'onglet Coffres n'existe que si le serveur a envoyé ChestState (coffres allumés). Pastille de la Boutique = cadeau
--   prêt + coffres en réserve ; un coffre qui entre en réserve (Marcel, quête) : pop et message « comment l'ouvrir ».
-- - Objets à lancer (2026-12-11, DEC-136 point 2, drapeau Features.ItemsV7) : 3e onglet « Potions » de la Boutique
--   (UI/PotionsWindow, ouvreurs des onglets enregistrés dans UI/ShopTabs), proposition « Utiliser maintenant / Garder »
--   après un coffre (appelée par ChestController), minuteurs, aurore du serveur et carte de la radio (UI/ConsumablesHud,
--   sous les plaques de droite et le bandeau des soirs). Refonte.OpenPotions : toucher un minuteur.
-- - Nouveau début, lot 3 (ui-ux, 2026-12-11, drapeau Features.NewStart ; éteint : rien ne change ;
--   docs/ui/NOUVEAU_DEBUT_FLECHE.md) : invite « Améliorer · prix » pendant le Réveil sur l'objet suggéré par le serveur
--   (attribut HintPad : l'arche, Welcome2 à Welcome10) ; flèche verte et pastille (UI/UpgradeArrows) ; « Y aller » et
--   empreintes vers l'arche (UI/PadGuide) ; étincelles d'une plaque achetée (UI/PadBurst).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicRules = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicRules"))
local GuideSeenRules = require(Shared:WaitForChild("Utilities"):WaitForChild("GuideSeenRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local DailyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DailyRules"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local GuideUi = require(Shared:WaitForChild("Config"):WaitForChild("GuideUi"))
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local MarcelRules = require(Shared:WaitForChild("Utilities"):WaitForChild("MarcelRules"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local NewStartProgression = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartProgression"))
local NewStartRules = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartRules"))
local Movement = require(Shared:WaitForChild("Config"):WaitForChild("Movement"))
local StoryRules = require(Shared:WaitForChild("Utilities"):WaitForChild("StoryRules"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local WelcomeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("WelcomeRules"))
local AutoServeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("AutoServeRules"))

local BeautyUi = require(script.Parent:WaitForChild("BeautyUi"))
local BuildMenuRules = require(script.Parent:WaitForChild("BuildMenuRules"))
local MapBook = require(script.Parent:WaitForChild("MapBook"))
local PurchaseJoy = require(script.Parent:WaitForChild("PurchaseJoy"))
local RarityReveal = require(script.Parent:WaitForChild("RarityReveal"))
local ChestOpening = require(script.Parent:WaitForChild("ChestOpening"))
local ChestPicker = require(script.Parent:WaitForChild("ChestPicker"))
local ChestOddsView = require(script.Parent:WaitForChild("ChestOddsView"))
local SaveBanner = require(script.Parent:WaitForChild("SaveBanner"))
local EveningBadge = require(script.Parent:WaitForChild("EveningBadge"))
local ServerBanner = require(script.Parent:WaitForChild("ServerBanner"))
local ConsumablesHud = require(script.Parent:WaitForChild("ConsumablesHud"))
local PotionsWindow = require(script.Parent:WaitForChild("PotionsWindow"))
local ShopTabs = require(script.Parent:WaitForChild("ShopTabs"))
local Components = require(script.Parent:WaitForChild("Components"))
local CounterPrompt = require(script.Parent:WaitForChild("CounterPrompt"))
local DailyGift = require(script.Parent:WaitForChild("DailyGift"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GadgetBag = require(script.Parent:WaitForChild("GadgetBag"))
local GroomGoalRules = require(script.Parent:WaitForChild("GroomGoalRules"))
local MarcelLine = require(script.Parent:WaitForChild("MarcelLine"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local GuideCard = require(script.Parent:WaitForChild("GuideCard"))
local OfflineCard = require(script.Parent:WaitForChild("OfflineCard"))
local Onboarding = require(script.Parent:WaitForChild("Onboarding"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local PartyState = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("PartyState"))
local RefonteHud = require(script.Parent:WaitForChild("RefonteHud"))
local ObjectivesBookUiRules = require(script.Parent:WaitForChild("ObjectivesBookUiRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local SpotlightBridge = require(script.Parent:WaitForChild("SpotlightBridge"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SpeedTileRules = require(script.Parent:WaitForChild("SpeedTileRules"))
local SpotPads = require(script.Parent:WaitForChild("SpotPads"))
local SignatureUi = require(script.Parent:WaitForChild("SignatureUi"))
local SkillTreeView = require(script.Parent:WaitForChild("SkillTreeView"))
local SnowmobileUi = require(script.Parent:WaitForChild("SnowmobileUi"))
local StationMenu = require(script.Parent:WaitForChild("StationMenu"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local SummitUi = require(script.Parent:WaitForChild("SummitUi"))
local TreeMoments = require(script.Parent:WaitForChild("TreeMoments"))
local UpgradeArrows = require(script.Parent:WaitForChild("UpgradeArrows"))
local HudRevealRules = require(script.Parent:WaitForChild("HudRevealRules"))
local LeaUpgradeRules = require(script.Parent:WaitForChild("LeaUpgradeRules"))
local Spotlight = require(script.Parent:WaitForChild("Spotlight"))
local UpgradeHintRules = require(script.Parent:WaitForChild("UpgradeHintRules"))
local UpgradePanel = require(script.Parent:WaitForChild("UpgradePanel"))
local SoloUi = require(script.Parent:WaitForChild("SoloUi"))
local V1Ui = require(script.Parent:WaitForChild("V1Ui"))
local NewStartGoalUi = require(script.Parent:WaitForChild("NewStartGoalUi"))
local VillageUi = require(script.Parent:WaitForChild("VillageUi"))
local EquipBar = require(script.Parent:WaitForChild("EquipBar"))
local HeritagePrompt = require(script.Parent:WaitForChild("HeritagePrompt"))
local RepairButton = require(script.Parent:WaitForChild("RepairButton"))
local SubtitleBar = require(script.Parent:WaitForChild("SubtitleBar"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))
-- Nouvelle boucle du début, lot 1 (Lead, 2026-12-17, Features.HandsOnStart éteint par défaut) : offre de l'invite du
-- guichet à la main. Le contrôleur ne requiert pas Refonte.
local HandsOnController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("HandsOnController"))
local HandsOnPcController =
	require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("HandsOnPcController"))

local S = Strings.Refonte
local ATTR = ClientContract.PlayerAttributes

local TICK = 0.2 -- s : choix de l'invite, état « bloqué »
local REVEAL_FAILURES_MAX = 10 -- passages (2 s) : tickHudReveal en erreur à la suite -> toute l'interface montrée
local PAD_FIRST_STUDS = 6 -- invite du sommet présente : le bouton au sol ne passe devant qu'à cette distance
-- Astuce du sprint (DEC-061).
local SPRINT_TIP_WALK = 8 -- s de marche continue à la vitesse de base
local SPRINT_TIP_MAX = 2
local SPRINT_TIP_GAP = 120 -- s entre deux astuces
local NEW_CHEST_NOTICE_DELAY = 6 -- s : « nouveau coffre, comment l'ouvrir » après la réplique de Marcel
local NEW_CHEST_NOTICE_GAP = 90 -- s entre deux de ces messages (coffres de quêtes à la suite)
-- File des messages (UI/Notices) : informations de fréquentation, abandonnées après 6 s d'attente (périmées).
local INFO = Notices.Priority.Info
local INFO_WAIT = 6

export type Deps = {
	send: ((name: string, ...any) -> any)?,
	results: any?, -- Signal ou RBXScriptSignal : ClientContract.ActionResult
	progress: any?, -- Signal ou RBXScriptSignal : Types/Refonte.ProgressEvent
	input: any?,
	build: any?,
	cinematic: any?,
	groomer: any?,
	menu: any?,
	onJournal: (() -> ())?,
	onSettings: (() -> ())?,
	onBoard: (() -> ())?, -- obsolète (2026-12-07) : plus transmis à StationMenu (onglet Station dans la fenêtre)
	-- B6, partie 4 : tuile « Construire » (menu encadré), contrôleur du menu (signal Opened : la pastille s'éteint) et
	-- nuancier ouvert depuis la fenêtre d'amélioration (ligne « Couleurs »).
	onBuild: (() -> ())?,
	guided: any?,
	onColors: ((id: number, kind: string) -> boolean)?,
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	summit: any?, -- Controllers/SummitController (grand chalet) ; absent : retrouvé par Refonte.Init
	speed: any?, -- Controllers/SpeedController (vitesse ×2 du début) ; absent : retrouvé par Refonte.Init
	snowball: any?, -- Controllers/SnowballController (boules de neige, DEC-097) ; absent : retrouvé par Refonte.Init
	snowmobile: any?, -- Controllers/SnowmobileController (motoneige, DEC-097) ; absent : retrouvé par Refonte.Init
	bolt: any?, -- Controllers/HeritageBoltController : GetBoltSpot() (gare aval pendant l'attente du dernier boulon)
}

local player = Players.LocalPlayer

local Refonte = {}
Refonte.InteractTargetChanged = Signal.new() :: Signal.Signal<string?>
Refonte.WindowChanged = Signal.new() :: Signal.Signal<boolean>

local deps: Deps = {}
local started = false
local blockedCache = false
local playing = false
local target: string? = nil
local windowOpen = false
local dailyShown = false
-- DEC-110 : l'accueil s'est fini PENDANT cette session (WelcomeOver absent une fois le profil chargé, puis posé) : le
-- 1er cadeau ne s'ouvre pas tout seul, son icône respire jusqu'à ce que le joueur l'ouvre.
local welcomeSeenRunning = false
local welcomeEndedNow = false
local lastPurchaseAt: number? = nil -- os.clock() du dernier bouton acheté pendant la session
local lastPadsBought = 0
local marcelMemory: MarcelRules.Memory? = nil -- répliques de Marcel (créée au 1er passage de la boucle)
local lastHandServeAt: number? = nil -- DEC-163 : os.clock() du dernier client servi à la main (conseil N11 de Marcel)
-- File des nouveautés (DEC-157 point 5, DEC-158 ; Controllers/NoveltyQueue, modification minimale du Lead À RELIRE
-- par ui-ux) : le carrousel, le cadeau du jour, les répliques de Marcel et la révélation du bouton « Construire »
-- attendent leur tour (une seule à l'écran, une par minute au plus, rien pendant la réparation, la cinématique ni un
-- calme). File introuvable : tout passe comme avant.
local noveltyModule: any = nil
local noveltyLooked = false
local carouselHeld = false
local dailyHeld = false
local pendingReveals: { string } = {}
-- Nouveau début : interface qui apparaît bouton par bouton (UI/HudRevealRules ; docs/ui/NOUVEAU_DEBUT_INTERFACE.md §5).
local hudReveal = HudRevealRules.New()
-- Boutons apparus AVEC leur animation pendant cette session (nouveau début) : présentés par un écran grisé (aide
-- HintTile<clé> du projecteur, test PS5 du 2026-12-11). Joueur qui revient : rien (ses boutons étaient déjà là).
local introducedTiles: { [string]: boolean } = {}
local TILE_HINTS = table.freeze({ "Journal", "Map", "Station", "Build" })
-- DEC-164 (ui-ux, 2026-12-12) : à l'embauche de Léa, le bouton Améliorations et son guide (UI/LeaUpgradeRules).
local leaMoment = LeaUpgradeRules.New()
local summit: any? = nil -- Controllers/SummitController
local speed: any? = nil -- Controllers/SpeedController (vitesse ×2 du début)
local snowball: any? = nil -- Controllers/SnowballController (boules de neige, éteint tant que SnowballsOn est absent)
local screenBusy = false -- écran plein signalé à SnowballController (SetBusy "Screen")
local snowmobile: any? = nil -- Controllers/SnowmobileController (éteint tant que SnowmobileReady est faux)
local dialogueBusy = false -- réplique de l'histoire à l'écran, signalée à SnowballController (SetBusy "Dialogue")
local hudShown = true
local sprintUsed = false
local sprintTips = 0
local sprintTipAt = -math.huge
local walkSince: number? = nil

-- ===== Intentions =====

local function send(name: string, ...: any): boolean
	local fn = deps.send
	if fn == nil then
		return false
	end
	local ok, result = pcall(fn, name, ...)
	if not ok then
		warn(`[Refonte] envoi {name} : {result}`)
		return false
	end
	return result ~= false
end

-- Déblocage ou ouverture de coffre à l'écran (DEC-097 point 23 : coffre dans le monde, bandes, résumé) : compte
-- comme une fenêtre pour le HUD, le sac, les messages et les annonces.
local function revealOpen(): boolean
	return RarityReveal.IsOpen() or ChestOpening.IsOpen()
end

-- En balade en motoneige (conducteur ou passager) : sac caché et touches inactives (L2 / R2 conduisent, DEC-097
-- point 27, relecture QA m11), pas de lancer de boule, aucune invite ni fenêtre qui s'ouvre seule.
local function riding(): boolean
	return Components.call(snowmobile, "IsRiding") == true
end

-- ===== État « bloqué » (aucune invite ni guidage) =====

local function computeBlocked(): boolean
	if playing or RefonteKit.OpenCount() > 0 or revealOpen() then
		return true
	end
	if riding() then
		return true
	end
	if Components.call(deps.cinematic, "IsPlaying") == true then
		return true
	end
	if Components.call(deps.groomer, "IsDriving") == true then
		return true
	end
	if Components.call(deps.menu, "IsOpen") == true then
		return true
	end
	if Components.call(deps.build, "IsPaused") == true then
		return true
	end
	local status = Components.call(deps.build, "GetStatus")
	if typeof(status) == "table" and status.mode ~= nil and status.mode ~= "Explore" then
		return true
	end
	return false
end

local function isBlocked(): boolean
	return blockedCache
end

-- ===== Invite contextuelle =====

-- Invite choisie (même ordre pour l'affichage et pour Carré) : "Serve" | "Pad" | "Spot" | "Signature" | "Summit" |
-- "Upgrade" | nil. Arbre v2 : « Sonner la cloche » / « Tirer le levier » près de l'objet (UI/SignatureUi).
local function chooseKind(): string?
	if blockedCache then
		return nil
	end
	-- Zone d'encaissement élargie (test PS5 du 2026-12-12, UI/ServeZoneRules) : « Encaisser » passe avant tout quand un
	-- client attend ou sur le tapis ; ailleurs dans la zone sans client, une plaque voisine (ou autre objet) garde son
	-- invite, et « Encaisser · en attente » ne revient qu'à défaut (fin de la fonction).
	-- DEC-179 (Lead, 2026-12-14) : encaissement automatique derrière le guichet (Services/CounterService) : plus
	-- d'invite « Encaisser » ni de Carré / E ; les bulles des clients (UI/CounterPrompt) restent.
	-- DEC-190 (16/12) : « mode guichet » : près du guichet, E / Carré y place le personnage (« Tenir le guichet ») ;
	-- placé, l'encaissement est automatique et chaque appui sert plus vite (« Encaisser plus vite »).
	-- Lot 1 de la nouvelle boucle du début (Lead, 2026-12-17) : boucle à la main active pour ce joueur -> son invite
	-- (« Tamponner », « Prendre des skis », « Donner les skis ») passe d'abord, et l'invite « Tenir le guichet » /
	-- « Encaisser » n'est plus proposée (le serveur n'encaisse plus tout seul pour lui). Éteint : rien ne change.
	local handsOn = HandsOnController.IsOn()
	if handsOn and Components.call(deps.bolt, "GetTightenOffer") ~= nil then
		return "Bolt" -- Lead, 2026-12-18 : réparation du téléski en 3 appuis (HandsOnRepairController)
	end
	if handsOn and HandsOnController.GetOffer() then
		return "HandsOn"
	end
	local serveOffer = if handsOn then nil else CounterPrompt.GetOffer()
	local atCounter = RefonteView.Bool(ATTR.AtCounter)
	if serveOffer and (atCounter or not AutoServeRules.Enabled or serveOffer.ready or serveOffer.onMat) then
		return "Serve"
	end
	local pad = PadGuide.GetOffer()
	local summitOffer = SummitUi.GetOffer()
	if pad then
		local feet = RefonteView.CharacterPosition()
		local close = feet == nil or RefonteView.Flat(feet, pad.position) <= PAD_FIRST_STUDS
		if summitOffer == nil or close then
			return "Pad"
		end
	end
	if SpotPads.GetOffer() then
		return "Spot"
	end
	if SignatureUi.GetOffer() then
		return "Signature"
	end
	if summitOffer then
		return "Summit"
	end
	-- 3e essai du créateur (2026-12-10) : pas d'invite « Améliorer » pendant l'accueil (le Réveil) : la consigne y est
	-- toujours une plaque au sol (UI/UpgradeHintRules.PromptAllowed, ex-OneCueRules.UpgradePrompt). Le panneau reste
	-- ouvrable après le Réveil.
	-- Nouveau début, lot 3 (drapeau NewStart) : l'objet suggéré par le serveur (attribut HintPad, l'arche de Welcome2 à
	-- Welcome10) garde son invite pendant le Réveil : la consigne n'y est plus une plaque au sol.
	-- Test PS5 des 2 joueurs (2026-12-11, « Améliorer » et « Acheter » en même temps) : une plaque à acheter proche, au
	-- moins aussi proche que l'objet, passe d'abord (UpgradeHintRules.YieldToBuy) : pas d'invite « Améliorer ».
	local building = UpgradePanel.GetOffer()
	if building then
		-- DEC-166 : le téléski aussi, dès TBar1 faite (UpgradePanel.AwakeningOffer).
		local hinted = UpgradePanel.AwakeningOffer(building)
		local feet = RefonteView.CharacterPosition()
		local upgradeDistance = if feet then RefonteView.Flat(feet, building.position) else math.huge
		local yield = UpgradeHintRules.YieldToBuy(PadGuide.NearestBuyDistance(), upgradeDistance, GuideUi.BuyFirstStuds)
		if UpgradeHintRules.PromptAllowed(RefonteView.Phase(), hinted) and not yield then
			return "Upgrade"
		end
	end
	if serveOffer then
		return "Serve" -- dans la zone, personne à servir et rien d'autre à proposer : « en attente »
	end
	return nil
end

-- Sous-titre de l'invite quand le solde ne suffit pas (Play du 2026-12-10 : « Acheter 20 € » avec 4 € en poche) :
-- « Il te manque 16 € » ; nil si rien ne manque (bouton grisé pour une autre raison : achat en cours, maintien).
local function missingNote(price: number): string?
	local missing = price - RefonteView.Number(ATTR.Cents)
	if missing <= 0 or missing ~= missing then
		return nil
	end
	return Strings.Fill(Strings.PadPrompt.Missing, { amount = RefonteView.MoneyShort(missing) })
end

local function refreshPrompt()
	local kind: string? = chooseKind()
	if kind ~= nil then
		local serve = CounterPrompt.GetOffer()
		local pad = PadGuide.GetOffer()
		local spot = SpotPads.GetOffer()
		local summitOffer = SummitUi.GetOffer()
		-- Invite au-dessus de l'objet (demande du créateur, 2026-12-10, docs/ui/SOUS_TITRES_ET_INVITES.md §2) : chaque
		-- cible donne son point d'ancrage (UI/WorldPrompt.AnchorAbove) et son identité ; sans point (sommet), l'invite
		-- reste en bas de l'écran.
		local handsOnOffer = if kind == "HandsOn" then HandsOnController.GetOffer() else nil
		local boltOffer = if kind == "Bolt" then Components.call(deps.bolt, "GetTightenOffer") else nil
		if boltOffer then
			RefonteHud.SetPrompt({
				verb = boltOffer.verb,
				ready = boltOffer.ready,
				onPress = Refonte.Interact,
				id = boltOffer.id,
				anchor = boltOffer.anchor,
			})
		elseif handsOnOffer then
			RefonteHud.SetPrompt({
				verb = handsOnOffer.verb,
				ready = handsOnOffer.ready,
				detail = handsOnOffer.detail,
				onPress = Refonte.Interact,
				id = handsOnOffer.id,
				anchor = handsOnOffer.anchor,
			})
		elseif kind == "Serve" and serve then
			local atCounter = RefonteView.Bool(ATTR.AtCounter)
			local verb = if not AutoServeRules.Enabled
				then S.Prompt.Serve
				elseif atCounter then S.Prompt.ServeFaster
				else S.Prompt.Dock
			local ready = serve.ready or (AutoServeRules.Enabled and not atCounter)
			RefonteHud.SetPrompt({
				verb = verb,
				ready = ready,
				detail = if ready then nil else S.Prompt.Waiting,
				onPress = Refonte.Interact,
				id = `Serve:{serve.post}`,
				-- Au-dessus du comptoir, sous la bulle du client (+10 studs, UI/CounterPrompt).
				anchor = serve.position + Vector3.new(0, 5, 0),
			})
		elseif kind == "Pad" and pad then
			RefonteHud.SetPrompt({
				verb = S.Prompt.Buy,
				price = pad.price,
				ready = pad.ready,
				note = if pad.ready then nil else missingNote(pad.price),
				onPress = Refonte.Interact,
				id = `Pad:{pad.id}`,
				anchor = WorldPrompt.AnchorAbove(nil, pad.position),
			})
		elseif kind == "Spot" and spot then
			local affordable = RefonteView.Number(ATTR.Cents) >= spot.price
			RefonteHud.SetPrompt({
				verb = Strings.Spots.BuildHere,
				price = spot.price,
				ready = affordable,
				note = if affordable then nil else missingNote(spot.price),
				onPress = Refonte.Interact,
				id = `Spot:{spot.spotId}`,
				anchor = WorldPrompt.AnchorAbove(spot.model, spot.model:GetPivot().Position),
			})
		elseif kind == "Signature" then
			local offer = SignatureUi.GetOffer()
			if offer then
				RefonteHud.SetPrompt({
					verb = offer.verb,
					ready = offer.ready,
					detail = offer.detail,
					onPress = Refonte.Interact,
					id = `Signature:{offer.use}`,
					anchor = if offer.model
						then WorldPrompt.AnchorAbove(offer.model, offer.model:GetPivot().Position)
						else nil,
				})
			else
				kind = nil
			end
		elseif kind == "Summit" and summitOffer then
			RefonteHud.SetPrompt({
				verb = summitOffer.verb,
				ready = summitOffer.ready,
				detail = summitOffer.detail,
				onPress = Refonte.Interact,
			})
		elseif kind == "Upgrade" then
			local building = UpgradePanel.GetOffer()
			-- Nouveau début, lot 3 : objet suggéré par le serveur (l'arche) -> prix de la pastille conseillée et
			-- « Il te manque … » si le solde ne suffit pas (même invite que les plaques au sol). Carré ouvre la fiche
			-- dans les deux cas.
			local hint = if building and NewStartLayout.IsOn()
				then UpgradeHintRules.Read(function(name: string): any
					return building.model:GetAttribute(name)
				end)
				else nil
			local affordable = hint == nil or RefonteView.Number(ATTR.Cents) >= hint.cents
			RefonteHud.SetPrompt({
				verb = S.Prompt.Upgrade,
				price = if hint then hint.cents else nil,
				note = if hint and not affordable then missingNote(hint.cents) else nil,
				ready = affordable,
				onPress = Refonte.Interact,
				id = if building then `Upgrade:{building.id}` else "Upgrade",
				-- Téléski : au-dessus de la gare aval, pas du centre de la ligne (UpgradePanel.AnchorPiece).
				anchor = if building
					then WorldPrompt.AnchorAbove(UpgradePanel.AnchorPiece(building), building.position)
					else nil,
			})
		else
			kind = nil
		end
	end
	if kind == nil then
		RefonteHud.SetPrompt(nil)
	end
	if kind ~= target then
		target = kind
		Refonte.InteractTargetChanged:Fire(kind)
	end
end

-- Écran plein (fenêtre de la refonte, déblocage, Paramètres) : pas de lancer de boule, et le joueur n'est pas touché
-- (SnowballController.SetBusy("Screen"), Types/Gadget.BusyBits) ; la porte de la touche R1 suit le même état.
local function screenOpen(): boolean
	return RefonteKit.OpenCount() > 0
		or revealOpen()
		or GadgetBag.IsPicking()
		or Components.call(deps.menu, "IsOpen") == true
end

local function syncSnowballBusy()
	if snowball == nil then
		return
	end
	local open = screenOpen()
	if open ~= screenBusy then
		screenBusy = open
		Components.call(snowball, "SetBusy", "Screen", open)
	end
end

-- Relecture QA M4 : pendant une réplique de l'histoire (Marcel, répliques des chapitres, trouvailles), le joueur ne
-- reçoit pas de boules de neige (SnowballController.SetBusy("Dialogue"), Types/Gadget.BusyBits). Relu à 5 Hz.
local function syncDialogueBusy()
	if snowball == nil then
		return
	end
	local talking = Notices.StoryShowing()
	if talking ~= dialogueBusy then
		dialogueBusy = talking
		Components.call(snowball, "SetBusy", "Dialogue", talking)
	end
end

local function syncWindows()
	syncSnowballBusy()
	local open = RefonteKit.OpenCount() > 0
	if open ~= windowOpen then
		windowOpen = open
		if open then
			-- Une seule chose modale à la fois : le message ou la réplique à l'écran ne reste pas derrière la fenêtre ;
			-- il revient avec son temps restant à la fermeture (UI/Notices.Hold).
			Notices.Hold("Toast")
			Notices.Hold("Voice")
		end
		Refonte.WindowChanged:Fire(open)
	end
	-- Retour PS5 du créateur (2026-12-10) : le rond du curseur virtuel de la manette restait à l'écran. Aucune fenêtre
	-- ni menu ouvert : il est éteint s'il est allumé (Components.releaseGamepadCursor, sans effet sinon).
	if not open and Components.call(deps.menu, "IsOpen") ~= true then
		Components.releaseGamepadCursor()
	end
end

-- ===== Réponses du serveur =====

local OWNERS: { [string]: string } = {
	PadBuy = "Pad",
	CounterServe = "Counter",
	DailyGiftOpen = "Daily",
	BoostActivate = "Daily",
	LegacyWear = "Daily", -- DEC-147 : skin « Héritage de Steve » porté (UI/DailyGift)
	PostHire = "Station",
	PostTrain = "Station",
	SkillUnlock = "Station",
	SkillRespec = "Station",
	MasteryBuy = "Station",
	StepBuy = "Upgrade",
	StepBuyAll = "Upgrade", -- DEC-144 point 4 : « Tout acheter » (UI/UpgradePanel)
	StationBuyAll = "Upgrade", -- DEC-172 §4 (lot 4) : « Tout acheter » de la station (UI/UpgradePanel)
	BuildUpgrade = "Upgrade",
	BuildAtSpot = "Spot",
	BuildMove = "Spot",
	VillageMove = "Village",
	SpawnChoose = "V1", -- apparition à la cabane (lot V1-3)
	DecorStore = "V1", -- coffre de la cabane (lot V1-3 bis)
	DecorRestore = "V1",
	SoloPlay = "Solo", -- « Jouer seul » et retour public (lot V1-5)
	PublicJoin = "Solo",
	SignatureUse = "Signature", -- arbre v2 : cloche du car d'Émile, levier de l'Heure de pointe
	ChaletStyle = "Station", -- DEC-092 : onglet Styles de Ma station (UI/ChaletStylesView)
	QuestCollect = "Quest", -- 2026-12-10 : refus lisible (« Full » : réserve de coffres pleine)
	ChestOddsRequest = "Odds", -- 2026-12-10 : refus « Unavailable » (coffres éteints) dans la fenêtre « Détails »
}

local function onResult(result: any)
	if typeof(result) ~= "table" or typeof(result.action) ~= "string" then
		return
	end
	local owner = OWNERS[result.action]
	if result.action == "CounterServe" and result.ok == true then
		lastHandServeAt = os.clock() -- DEC-163 : repère du conseil de Marcel (N11), affichage seulement
	end
	if result.action == "BoostActivate" and result.boost == "Rush" then
		owner = "Upgrade" -- DEC-068 : Coup de feu au guichet (bouton du panneau d'amélioration), pas le cadeau du jour
	end
	if owner == nil then
		return
	end
	if owner == "Pad" then
		PadGuide.OnResult(result)
	elseif owner == "Counter" then
		CounterPrompt.OnResult(result)
	elseif owner == "Daily" then
		DailyGift.OnResult(result)
	elseif owner == "Station" then
		StationMenu.OnResult(result)
	elseif owner == "Upgrade" then
		UpgradePanel.OnResult(result)
	elseif owner == "Spot" then
		SpotPads.OnResult(result)
	elseif owner == "Village" then
		VillageUi.OnResult(result)
	elseif owner == "V1" then
		V1Ui.OnResult(result)
	elseif owner == "Solo" then
		SoloUi.OnResult(result)
	elseif owner == "Signature" then
		SignatureUi.OnResult(result)
	elseif owner == "Quest" and result.ok == false then
		Feedback.Play("Refuse")
		RefonteHud.Refuse(Strings.QuestCollectError(result.error))
	elseif owner == "Odds" and result.ok == false and result.error == "Unavailable" then
		ChestOddsView.ServerOff()
	end
	if deps.progress == nil and typeof(result.xp) == "number" and result.xp > 0 then
		RefonteHud.FloatXp(result.xp)
	end
end

-- B6 (CONSTRUCTION_ENCADREE §5.5, règle 5) : « +2,00 € » au-dessus de chaque petit endroit qui vient de vendre
-- (montants calculés par le serveur, déjà dans le solde ; affichage seulement).
local function showSmallSales(sales: { [any]: any })
	local station = StationView.Folder()
	if station == nil then
		return
	end
	for _, child in station:GetChildren() do
		local spotKind = child:GetAttribute(ClientContract.BuildingAttributes.Kind)
		local owner = child:GetAttribute(ClientContract.BuildingAttributes.OwnerUserId)
		local cents = if typeof(spotKind) == "string" then sales[spotKind] else nil
		if
			child:IsA("Model")
			and typeof(cents) == "number"
			and cents == cents
			and cents > 0
			and cents < math.huge
			and (owner == nil or owner == player.UserId)
		then
			local above = child:GetPivot().Position + Vector3.new(0, 10, 0)
			Feedback.Play("CoinLandAuto", { -- 2026-12-08 : vente automatique d'un petit endroit, sans son
				worldPosition = above,
				text = `+{Format.Money(cents)}`,
			})
			-- Règle n° 9 (UI/GainFx) : la prochaine petite pièce automatique part de cet endroit s'il est à l'écran.
			local camera = game:GetService("Workspace").CurrentCamera
			if camera then
				local point, onScreen = camera:WorldToViewportPoint(above)
				if onScreen then
					RefonteHud.TrickleFrom(Vector2.new(point.X, point.Y) - game:GetService("GuiService"):GetGuiInset())
				end
			end
			sales[spotKind] = nil -- un seul par genre
		end
	end
end

-- DEC-181 (créateur, 2026-12-15) : les petites ventes sont regroupées par bâtiment : une bulle toutes les
-- SMALL_SALES_GROUP secondes au plus, avec la somme depuis la précédente (fini les « +300 € » à 7 k €/s).
local SMALL_SALES_GROUP = 4
local pendingSales: { [string]: number } = {}
local lastSaleBubble: { [string]: number } = {}
local saleFlushQueued: { [string]: boolean } = {}

local function flushSale(spotKind: string)
	saleFlushQueued[spotKind] = nil
	local cents = pendingSales[spotKind]
	pendingSales[spotKind] = nil
	if cents == nil or cents <= 0 then
		return
	end
	lastSaleBubble[spotKind] = os.clock()
	showSmallSales({ [spotKind] = cents })
end

local function groupSmallSales(sales: { [any]: any })
	for spotKind, cents in sales do
		if
			typeof(spotKind) == "string"
			and typeof(cents) == "number"
			and cents == cents
			and cents > 0
			and cents < math.huge
		then
			pendingSales[spotKind] = (pendingSales[spotKind] or 0) + cents
			local wait = SMALL_SALES_GROUP - (os.clock() - (lastSaleBubble[spotKind] or -math.huge))
			if wait <= 0 then
				flushSale(spotKind)
			elseif not saleFlushQueued[spotKind] then
				saleFlushQueued[spotKind] = true
				task.delay(wait, flushSale, spotKind)
			end
		end
	end
end

local function onProgress(event: any)
	if typeof(event) ~= "table" then
		return
	end
	-- DEC-095 (UI/PurchaseJoy) : retours d'achat (Bought, EndlessLevel, paliers, morceaux, styles, jalons).
	if PurchaseJoy.OnProgress(event) then
		return
	end
	local kind = event.kind
	if kind == "LevelUp" and typeof(event.level) == "number" then
		RefonteHud.LevelUp(event.level, if typeof(event.points) == "number" then event.points else nil)
		StationMenu.Refresh()
		SignatureUi.OnLevel(event.level) -- « Game changer disponible ! » (14 maillons acquis, niveau atteint)
	elseif kind == "Xp" and typeof(event.xp) == "number" then
		RefonteHud.FloatXp(event.xp)
	elseif kind == "Arrivals" and typeof(event.perMinute) == "number" then
		if not RefonteView.Bool(ATTR.LevelVisible) then
			return -- DEC-190 : « skieurs/min » comme le niveau et l'XP : seulement après 5 min de jeu
		end
		local perMinute = string.gsub(string.format("%.1f", event.perMinute), "%.", ",")
		RefonteHud.Info(Strings.Fill(S.Hud.Arrivals, { perMinute = perMinute }), "Arrivals", INFO, INFO_WAIT)
	elseif kind == "Group" and typeof(event.count) == "number" then
		if SignatureUi.OnGroup(event) then
			return -- arbre v2 : carte selon le véhicule (navette, car du week-end, car d'Émile)
		end
		RefonteHud.Info(Strings.Fill(S.Hud.Group, { count = event.count }), "Group", INFO, INFO_WAIT)
	elseif kind == "Left" then
		RefonteHud.Info(S.Hud.Left, "Left", INFO, INFO_WAIT)
	elseif kind == "SmallSales" and typeof(event.sales) == "table" then
		groupSmallSales(event.sales)
	elseif kind == "Coin" and typeof(event.cents) == "number" then
		-- Argent encaissé par les employés (regroupé par le serveur) : petite pièce depuis le comptoir + montant.
		CounterPrompt.StaffCoin(if typeof(event.post) == "string" then event.post else nil, event.cents)
	elseif kind == "BoostEnded" and typeof(event.boost) == "string" then
		Feedback.Play("BoostOff")
		local text = (S.Hud.BoostEnded :: any)[event.boost]
		-- Moment Fête ×2 : finir sur ce qu'elle a vraiment rapporté (somme du serveur ; absente après une reconnexion).
		local showEarned = PartyState.showEarned
		local earned = event.cents
		if
			event.boost == "Party"
			and showEarned
			and PartyState.IsOn()
			and typeof(earned) == "number"
			and earned >= 1
		then
			showEarned(earned)
		elseif typeof(text) == "string" then
			RefonteHud.Info(text, `BoostEnded:{event.boost}`, Notices.Priority.Progress, 15)
		end
	elseif kind == "Milestone" and typeof(event.cents) == "number" then
		RefonteHud.Info(
			Strings.Fill(S.Hud.Milestone, { amount = Format.Money(event.cents) }),
			"Milestone",
			Notices.Priority.Money, -- famille Argent (U1)
			20
		)
	elseif kind == "VillageOpened" or kind == "VillagePlate" or kind == "VillageLot" or kind == "VillageLevel" then
		VillageUi.OnProgress(event) -- VillageLevel (DEC-087) : « Niveaux 3 / 12 », part × prix du niveau
		StationMenu.Refresh()
	elseif kind == "BeautyTier" then
		BeautyUi.OnProgress(event) -- DEC-087 : bannière « ★★★ Superbe ! » au gain d'un palier de beauté
		StationMenu.Refresh()
	elseif kind == "QuarterOpened" then
		-- DEC-098, MODELES_STATION §9 bis, CARNET_PLANS_EMILE §3.3 : « Les Balcons s'éveillent : +4 % de visiteurs ! »
		-- (événement proposé au Lead : { kind = "QuarterOpened", tier = 6..10 } ; % lu dans Config/EconomyRenown.Quarters,
		-- `pct` de l'événement en repli seulement). Famille Étoile : après la sortie des 8 maisons (3 s).
		local text = BuildMenuRules.QuarterLine(event.tier, event.pct)
		if text then
			RefonteHud.Info(text, `Quarter:{event.tier}`, Notices.Priority.Star, 20)
			StationMenu.Refresh()
		end
	elseif kind == "V1Plate" then
		V1Ui.OnProgress(event) -- contenu V1 (école, bar, cabane, hôtel) : message d'une ligne
	elseif kind == "HotelNight" then
		V1Ui.OnProgress(event) -- nuit d'hôtel payée à l'aube : « Hôtel : +2 754 € »
	elseif kind == "Chocolate" then
		V1Ui.OnProgress(event) -- chocolat chaud d'Émile : message d'une ligne (boost Vitesse : compteur existant)
	elseif kind == "NotebookParty" then
		-- 2026-12-11 (CALENDRIER_CADEAUX §11.2 option C) : Fête du 1er cadeau lancée à l'achat du carnet ; count =
		-- secondes lancées ; 0 : rangée dans la réserve (points = 1) ou perdue. Envoyé juste avant FreeBuildUnlocked
		-- (cinématique du carnet) : le message attend son tour dans la file (60 s au plus).
		local NP = Strings.NotebookParty
		local seconds = if typeof(event.count) == "number" and event.count == event.count then event.count else 0
		if seconds > 0 and not PartyState.IsOn() then
			Feedback.Play("BoostOn", { gui = RefonteHud.BalanceGui() }) -- la tuile du cadeau est cachée
			local time = if seconds >= 60 then `{math.floor(seconds / 60 + 0.5)} min` else `{math.floor(seconds)} s`
			RefonteHud.Info(Strings.Fill(NP.Started, { time = time }), "NotebookParty", Notices.Priority.Star, 60)
		elseif seconds <= 0 and event.points == 1 then
			Feedback.Play("BoostGet", { gui = RefonteHud.TileGui("Gift") })
			RefonteHud.Info(NP.Stored, "NotebookParty", Notices.Priority.Star, 60)
		elseif seconds <= 0 then
			RefonteHud.Info(NP.Lost, "NotebookParty", Notices.Priority.Progress, 60, "Error")
		end
	elseif kind == "FreeBuildUnlocked" then
		Feedback.Play("Star", { gui = RefonteHud.TileGui("Station") })
		RefonteHud.Info(S.Hud.FreeBuild, "FreeBuild", Notices.Priority.Star)
		-- La tuile « Construire » apparaît (phase FreeBuild) avec son nom et la pastille « ! » jusqu'à la 1re ouverture.
		RefonteHud.SetDot("Build", -1)
		if not table.find(pendingReveals, "Build") then
			table.insert(pendingReveals, "Build") -- animation à son tour (tickReveals) ; le bouton est déjà là
		end
	end
end

-- ===== Cadeau à l'arrivée (une fois par session, jamais pendant l'accroche) =====

-- Règle pure : DailyRules.ShouldAutoOpen (testée par RefonteB2.spec). Relue à chaque passage de la boucle (5 Hz) :
-- l'ouverture attend la fin de la cinématique d'arrivée, le 1er bouton acheté au premier lancement, la fin de l'effet
-- d'achat et un joueur libre (aucune fenêtre, menu, construction). Avant le correctif, le cadeau était « réservé » au
-- chargement du profil, avant le début de la cinématique, puis jamais rouvert (seul le badge restait).
local function arrivalDone(): boolean
	local value = Components.call(deps.cinematic, "IsArrivalDone")
	return value ~= false -- contrôleur sans cette fonction : pas d'attente
end

-- ===== Une seule chose modale à la fois (2e test PS5 : « chevauchements ») =====
-- Play du 2026-12-09 : le message « Tu peux revoir ces conseils… » (carrousel passé) restait à l'écran derrière la carte
-- « Bon retour ! » et dépassait au-dessus d'elle. Règle (docs/ui/HUD.md §Une seule chose modale) :
-- - une fenêtre modale qui s'ouvre seule (carrousel, carte de retour, cadeau du jour) attend que le message du haut et
--   la réplique du bas aient fini leur temps (`messagesShown`) ;
-- - tant qu'elle va s'ouvrir (`modalPending` : joueur libre, carrousel ou carte de retour en attente) ou qu'une fenêtre
--   est ouverte, aucun message ni aucune réplique NOUVEAU ne commence : ils attendent dans la file (UI/Notices) et
--   passent après la fermeture. Les retours immédiats d'une action du joueur passent toujours.
local function messagesShown(): boolean
	return Notices.Showing("Toast") or Notices.Showing("Voice")
end

-- Carrousel ouvert, ou à montrer ET permis : pendant l'accueil il attend (WelcomeRules.CarouselAllowed, Play du
-- 2026-12-10 : « Améliore un bâtiment » à la minute 0) sans retenir le cadeau du jour, la carte de retour ni les
-- messages.
local function onboardingDue(): boolean
	return Onboarding.IsOpen()
		or Onboarding.IsReplayRequested()
		or (
			Onboarding.IsPending()
			and WelcomeRules.CarouselAllowed(player:GetAttribute(ATTR.WelcomeOver))
			-- Nouveau début : le carrousel ne s'ouvre jamais seul (tryOnboarding). Sans cette ligne il restait « dû » pour
			-- toujours et retenait les coffres, la carte de retour, le cadeau du jour et les messages (2026-12-18).
			and not HandsOnController.IsOn()
		)
end

local function modalPending(): boolean
	return not playing
		and not blockedCache
		and player:GetAttribute(ATTR.DataState) == "Loaded"
		and arrivalDone()
		and (OfflineCard.IsPending() or onboardingDue())
end

-- Contrôleur de la file (déjà chargé par Lifecycle ; il ne requiert aucune interface).
local function novelty(): any?
	if not noveltyLooked then
		noveltyLooked = true
		local client = script.Parent.Parent
		local controllers = if client then client:FindFirstChild("Controllers") else nil
		local module = if controllers then controllers:FindFirstChild("NoveltyQueue") else nil
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require, module)
			if ok and typeof(result) == "table" then
				noveltyModule = result
			else
				warn(`[Refonte] NoveltyQueue : {result}`)
			end
		end
	end
	return noveltyModule
end

-- `method` de la file ("Ask", "Peek", "Begin", "Finish") ; file absente ou en erreur : vrai (rien n'est retenu).
local function noveltyCall(method: string, id: string): boolean
	local queue = novelty()
	if queue == nil or typeof(queue[method]) ~= "function" then
		return true
	end
	local ok, result = pcall(queue[method], id)
	return not ok or result ~= false
end

local function tryAutoDaily()
	if dailyHeld and not DailyGift.IsOpen() then
		dailyHeld = false
		noveltyCall("Finish", "DailyGift")
	end
	if dailyShown then
		return
	end
	-- DEC-155 : le TOUT 1er cadeau (DailyStreak = 0) arrive au moment du besoin choisi par le serveur et s'ouvre seul
	-- (le bouton Boutique est encore caché) ; les suivants : l'icône respire après l'accueil.
	if welcomeEndedNow and RefonteView.Number(ATTR.DailyStreak) >= 1 then
		return -- l'icône respire (RefonteHud.PulseGift) : le joueur ouvre le cadeau quand il veut
	end
	local readyKnown = player:GetAttribute(ATTR.DailyReadyAt) ~= nil
	local open = DailyRules.ShouldAutoOpen({
		shown = dailyShown,
		loaded = player:GetAttribute(ATTR.DataState) == "Loaded",
		ready = readyKnown and RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow(),
		arrivalDone = arrivalDone(),
		playing = playing,
		-- Sur un bouton ou au guichet : on n'interrompt pas l'action en cours ; carte à l'écran ou en attente
		-- (trouvaille, chapitre) : le cadeau attend qu'elle soit passée (file unique, UI/Notices).
		busy = blockedCache
			or target ~= nil
			or Notices.CardBusy()
			or messagesShown()
			or OfflineCard.IsPending()
			or onboardingDue(),
		awakening = RefonteView.Phase() == "Awakening",
		padsBought = RefonteView.Number(ATTR.PadsBought),
		sinceLastPurchase = if lastPurchaseAt then os.clock() - lastPurchaseAt else nil,
	})
	if open and noveltyCall("Ask", "DailyGift") then
		dailyShown = true
		dailyHeld = true
		DailyGift.Open()
	end
end

-- Carte de retour « Pendant ton absence, tes skieurs ont rapporté X € » (lot V1-1, UI/OfflineCard) : une fois par session,
-- avant le cadeau du jour ; attend la fin de la cinématique d'arrivée et un joueur libre (aucune fenêtre, menu, construction).
local function tryOfflineCard()
	OfflineCard.TryShow(
		player:GetAttribute(ATTR.DataState) == "Loaded"
			and arrivalDone()
			and not playing
			and not blockedCache
			and not Notices.CardBusy()
			and not messagesShown()
			and not onboardingDue()
	)
end

-- Carrousel de prise en main (UI/Onboarding) : une fois (jamais vu), ou à la demande (Paramètres, journal), dès que
-- le joueur est libre ; passe avant la carte de retour et le cadeau du jour.
local function tryOnboarding()
	local replay = Onboarding.IsReplayRequested()
	local free = player:GetAttribute(ATTR.DataState) == "Loaded"
		and arrivalDone()
		and not playing
		and not blockedCache
		and not Notices.CardBusy()
		and not messagesShown()
		and (WelcomeRules.CarouselAllowed(player:GetAttribute(ATTR.WelcomeOver)) or replay)
		-- Lot 2 de la nouvelle boucle du début (Lead, 2026-12-17) : boucle à la main active, le carrousel « Bienvenue »
		-- (plaque, empreintes) ne s'ouvre pas tout seul par-dessus le guichet ; « Revoir » reste possible.
		and (replay or not HandsOnController.IsOn())
	-- Revoir demandé par le joueur : ce n'est pas une nouveauté, la file n'est pas consultée.
	local granted = true
	if free and not replay and not Onboarding.IsOpen() and Onboarding.IsPending() then
		granted = noveltyCall("Ask", "Carousel")
		carouselHeld = carouselHeld or granted
	end
	Onboarding.TryShow(free and granted)
	-- Fermé, ou plus permis avant de s'ouvrir : la place est rendue.
	if carouselHeld and not Onboarding.IsOpen() and (not free or not Onboarding.IsPending()) then
		carouselHeld = false
		noveltyCall("Finish", "Carousel")
	end
end

-- Un bouton acheté pendant la session : l'ouverture automatique laisse finir son effet.
local function onPadsBought()
	local bought = RefonteView.Number(ATTR.PadsBought)
	if bought > lastPadsBought then
		lastPurchaseAt = os.clock()
	end
	lastPadsBought = bought
end

-- ===== Répliques de Marcel sur la ligne du bas (DEC-053, CINEMATIQUE_OUVERTURE_V2 v2.2 §5 et §8) =====

-- Tant que Marcel n'existe pas dans le monde : « Marcel : … » en bas de l'écran (UI/MarcelLine). Choix pur :
-- Utilities/MarcelRules (testé par B6Fixes.spec). Lu à chaque passage de la boucle (5 Hz) ; affichage seulement.
local function tickMarcel()
	local now = os.clock()
	local padsBought = RefonteView.Number(ATTR.PadsBought)
	local memory = marcelMemory
	if memory == nil then
		memory = MarcelRules.NewMemory(now, padsBought)
		marcelMemory = memory
	end
	-- Lot 2 de la nouvelle boucle du début (Lead, 2026-12-17) : boucle à la main active, les plaques du Réveil sont
	-- cachées ; les répliques du Réveil (« Avance sur la plaque », file du guichet) se taisent.
	local awakening = RefonteView.Phase() == "Awakening" and not HandsOnController.IsOn()
	local cents = RefonteView.Number(ATTR.Cents)
	local affordable, leaPadVisible = false, false
	-- Nouveau début (DEC-137, docs/ui/NOUVEAU_DEBUT_INTERFACE.md §4) : répliques N1 à N10 (MarcelRules.NextNewStart).
	local newStart = NewStartLayout.IsOn()
	local padsVisible: { [string]: boolean } = {}
	local cafeAffordable, buvetteAffordable = false, false
	-- Test PS5 du 2026-12-12 (« Ho là ! La plaque, juste devant toi ! » sans plaque visible) : N9 demande une plaque au
	-- sol VISIBLE (une pièce non transparente), ouverte et payable, à moins de MarcelRules.PadNearStuds du joueur.
	local nearPads: { MarcelRules.NearPad } = {}
	if awakening then
		for _, pad in RefonteView.Pads() do
			padsVisible[pad.id] = true
			if pad.id == "HireTickets" then
				leaPadVisible = true
			end
			if pad.serverState == "Open" and pad.price <= cents then
				local seen = false
				for _, part in pad.model:GetDescendants() do
					if part:IsA("BasePart") and part.Transparency < 1 and part.LocalTransparencyModifier < 1 then
						seen = true
						break
					end
				end
				table.insert(nearPads, { position = pad.position, open = true, price = pad.price, visible = seen })
				affordable = true
				if pad.id == "CafeCrepes" then
					cafeAffordable = true
				elseif pad.id == NewStartProgression.BuvettePad then
					buvetteAffordable = true
				end
			end
		end
	end
	local queue, frontWait, staffed = 0, 0, false
	if awakening then
		for _, counter in RefonteView.Counters() do
			if counter.post == "Tickets" then
				queue = counter.queueLength
				staffed = counter.staffed
				if queue > 0 and counter.frontAt > 0 then
					frontWait = math.max(0, RefonteView.ServerNow() - counter.frontAt)
				end
			end
		end
	end
	local crew = if awakening then RefonteView.Crew().Tickets else nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	-- File des nouveautés : une réplique ne fait jamais la queue (Peek) ; refusée, elle est seulement retardée.
	local line = MarcelRules.Next({
		now = now,
		blocked = blockedCache or playing or not noveltyCall("Peek", "Marcel:Line"),
		awakening = awakening,
		openingDone = arrivalDone(),
		padsBought = padsBought,
		affordable = affordable,
		leaHired = crew ~= nil and crew.hired,
		leaPadVisible = leaPadVisible,
		queue = queue,
		frontWait = frontWait,
		staffed = staffed,
		newStart = newStart,
		padsVisible = padsVisible,
		cafeAffordable = cafeAffordable,
		buvetteAffordable = buvetteAffordable,
		boltPending = player:GetAttribute(ATTR.HeritageBoltPending) == true,
		welcomeOver = player:GetAttribute(ATTR.WelcomeOver) == true,
		archArrow = newStart and UpgradeArrows.HintShown(),
		-- DEC-163 : « Sers-les au comptoir : ils paient 2,5 fois plus ! » (N11) avec la part automatique au guichet.
		autoShare = NewStartRules.AutoShare(newStart) ~= nil,
		lastServedAt = lastHandServeAt,
		padNearby = MarcelRules.PadNearby(
			if root and root:IsA("BasePart") then root.Position else nil,
			nearPads,
			cents
		),
	}, memory)
	if line then
		noveltyCall("Begin", `Marcel:{line}`)
		MarcelLine.Show(line)
	end
end

-- « Heritage » dans les cinématiques vues (écrit par le serveur à la réparation du téléski, avant la cinématique).
local function heritageSeen(): boolean
	return CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))[HeritageCinematic.SeenId] == true
end

-- File des nouveautés retenue (réparation, cinématique, calme) : le délai de secours des boutons ne court pas (I-1).
-- Test PS5 et Play du 2026-12-11 (les 3 boutons apparus d'un coup après une période sans entrée) : joueur ABSENT aussi
-- (aucune entrée depuis NoveltyQueue AbsentSeconds, fenêtre en arrière-plan) : la file est en pause, le délai de secours
-- ne doit pas courir pendant ce temps. File introuvable ou en erreur : libre (le délai court, rien ne reste caché).
local function noveltyHeld(): boolean
	local queue = novelty()
	if queue == nil then
		return false
	end
	for _, method in { "IsBlocked", "InCalm", "IsAbsent" } do
		local fn = queue[method]
		if typeof(fn) == "function" then
			local ok, result = pcall(fn)
			if ok and result == true then
				return true
			end
		end
	end
	return false
end

-- Léa embauchée (attribut Crew, poste Tickets) : DEC-164.
local function leaHired(): boolean
	local tickets = RefonteView.Crew().Tickets
	return tickets ~= nil and tickets.hired == true
end

-- Nouveau début : le bouton apparaît avec son animation (rebond depuis 60 %, son ; « Réduire les mouvements » : son
-- seul), sa compagne aussi (la réputation avec la Carte).
local function revealAnimated(key: string)
	HudRevealRules.MarkShown(hudReveal, key, os.clock())
	if key == "Journal" and ObjectivesBookUiRules.Waiting(player) then
		return -- encore caché : ni son ni rebond ; tickObjectivesReveal le montrera avec le chapitre 1
	end
	introducedTiles[key] = true
	RefonteHud.SetRevealed(key, true, true)
	local companion = HudRevealRules.Companions[key]
	if companion then
		RefonteHud.SetRevealed(companion, true, true)
	end
end

-- Nouveau début (point 5 du 2026-12-11) : au début, seulement l'argent et Paramètres ; chaque bouton apparaît à son
-- tour (file des nouveautés, « Reveal:<clé> », tickReveals). Joueur qui revient : tout, tout de suite.
local function tickHudReveal()
	local phase = player:GetAttribute(ATTR.Phase)
	local wanted = HudRevealRules.Update(hudReveal, {
		now = os.clock(),
		newStart = NewStartLayout.IsOn(),
		loaded = player:GetAttribute(ATTR.DataState) == "Loaded",
		phase = if typeof(phase) == "string" then phase else nil,
		welcomeOver = player:GetAttribute(ATTR.WelcomeOver) == true,
		heritageSeen = heritageSeen(),
		held = noveltyHeld(),
		-- DEC-164 : Améliorations attend l'embauche de Léa (UI/LeaUpgradeRules le montre alors tout de suite).
		leaGate = true,
		leaHired = leaHired(),
	})
	for _, key in wanted do
		if not table.find(pendingReveals, key) then
			table.insert(pendingReveals, key)
		end
	end
	-- Rien ne reste caché indéfiniment : délai de secours expiré (HudRevealRules.ForceSeconds de file libre, plafond
	-- CeilingSeconds) -> montré quand même, AVEC son animation (QA I-1). Un par un : au moins ForceSpacingSeconds après
	-- l'apparition précédente (Play du 2026-12-11 : un par passage de 0,2 s faisait trois rebonds d'un coup).
	local overdue = HudRevealRules.NextForced(hudReveal, os.clock())
	if overdue then
		local index = table.find(pendingReveals, overdue)
		if index then
			table.remove(pendingReveals, index)
		end
		revealAnimated(overdue)
	end
	for _, key in HudRevealRules.Keys do
		RefonteHud.SetRevealed(key, HudRevealRules.Visible(hudReveal, key), false)
	end
end

-- DEC-164 (demande du créateur, 2026-12-12) : juste après l'embauche de Léa, le bouton Améliorations apparaît tout de
-- suite (avant la file des nouveautés, une fois) puis son guide « Léa tient le guichet. Améliore ta station ici ! »
-- (notion HintTileStation du projecteur : une seule fois par profil, « déjà vu » sauvegardé). Jamais pendant une
-- cinématique, un autre guide du projecteur, un déblocage ou une fenêtre : on attend la fin. Règles : UI/LeaUpgradeRules.
local function tickLeaUpgrade()
	local windowOpen = RefonteKit.OpenCount() > 0 or revealOpen()
	local event = LeaUpgradeRules.Step(leaMoment, {
		now = os.clock(),
		ready = hudReveal.decided,
		newStart = NewStartLayout.IsOn(),
		leaHired = leaHired(),
		busy = playing
			or windowOpen
			or Spotlight.Current() ~= nil
			or Components.call(deps.cinematic, "IsPlaying") == true,
		windowOpen = windowOpen,
	})
	if event == "Armed" then
		-- Texte relié à Léa, seulement si le guide du bouton n'a jamais été vu (sinon il ne reviendra pas).
		local seen = CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
		local guides = GuideSeenRules.FromAttribute(player:GetAttribute(ATTR.GuidesSeen))
		if seen.HintTileStation == nil and guides.HintTileStation == nil then
			Spotlight.SetTextVariant("HintTileStation", "HintTileStationLea")
		end
		return
	end
	if event ~= "Show" and event ~= "RevealOnly" then
		return
	end
	local index = table.find(pendingReveals, "Station")
	if index then
		table.remove(pendingReveals, index) -- passe avant la file des nouveautés
	end
	if not HudRevealRules.Visible(hudReveal, "Station") then
		if event == "Show" then
			revealAnimated("Station")
		else
			HudRevealRules.MarkShown(hudReveal, "Station", os.clock())
			RefonteHud.SetRevealed("Station", true, true)
		end
	end
	if event == "Show" then
		introducedTiles.Station = true -- SpotlightBridge demande alors HintTileStation (s'il n'est pas déjà vu)
	end
end

-- Boutons révélés (animation « Nouveau ») : attendent leur tour. Ancien début / joueur qui revient : le bouton est déjà
-- là (seule l'animation attend) ; nouveau début : il apparaît à son tour (RefonteHud.SetRevealed, animé).
local objectivesWaited = false -- le bouton Quêtes attend (ou attendait) le chapitre 1
local function tickObjectivesReveal()
	-- Créateur, 2026-12-19 : dans la boucle du début, le bouton Quêtes apparaît avec le chapitre 1 (vers 3 min), sans
	-- attendre son tour dans la file.
	if ObjectivesBookUiRules.Waiting(player) then
		objectivesWaited = true
		return
	end
	if
		not objectivesWaited
		or not HandsOnController.IsOn()
		or not hudReveal.decided
		or playing
		or RefonteKit.OpenCount() > 0
		or revealOpen()
	then
		return
	end
	local index = table.find(pendingReveals, "Journal")
	if index then
		table.remove(pendingReveals, index)
	end
	objectivesWaited = false
	RefonteHud.SetRevealed("Journal", false) -- peut-être déjà passé dans la file pendant l'attente
	revealAnimated("Journal")
end

local function tickReveals()
	local key = pendingReveals[1]
	if key and noveltyCall("Ask", `Reveal:{key}`) then
		table.remove(pendingReveals, 1)
		if HudRevealRules.Visible(hudReveal, key) then
			RefonteHud.Introduce(key)
		else
			revealAnimated(key)
		end
	end
end

-- ===== Astuce de course (DEC-071 point 3 : stick à fond, avance maintenue au clavier ; plus de bouton) =====

-- Touche d'avance dans la disposition du joueur (Z en AZERTY, W en QWERTY : GetStringForKeyCode lit la disposition).
local function forwardKey(): string
	local ok, value = pcall(function(): string
		return UserInputService:GetStringForKeyCode(Enum.KeyCode.W)
	end)
	if ok and typeof(value) == "string" and value ~= "" then
		return string.upper(value)
	end
	return S.Hud.SprintKeyFallback
end

-- Texte de l'astuce selon l'appareil (manette, clavier, tactile).
local function sprintTipText(): string
	local current = RefonteKit.Device(deps.input)
	local text = (S.Hud.SprintTip :: any)[current] or S.Hud.SprintTip.Gamepad
	return Strings.Fill(text, { key = forwardKey() })
end

-- Lu à 5 Hz. Vitesse lue sur le Humanoid (le serveur seul la fixe) : à la vitesse de course, le joueur sait courir
-- (plus jamais d'astuce) ; au-dessus (boost Vitesse, vitesse ×2 du début) ou à l'arrêt, le compteur repart.
local function tickSprintTip()
	if sprintUsed or sprintTips >= SPRINT_TIP_MAX then
		return
	end
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil then
		walkSince = nil
		return
	end
	local speed = humanoid.WalkSpeed
	if math.abs(speed - Movement.SprintSpeed) < 0.5 and humanoid.MoveDirection.Magnitude > 0.1 then
		sprintUsed = true
		return
	end
	local walking = humanoid.MoveDirection.Magnitude > 0.5 and math.abs(speed - Movement.BaseWalkSpeed) < 0.5
	if not walking or blockedCache or playing or not arrivalDone() then
		walkSince = nil
		return
	end
	local now = os.clock()
	local since = walkSince or now
	walkSince = since
	if now - since >= SPRINT_TIP_WALK and now - sprintTipAt >= SPRINT_TIP_GAP then
		sprintTips += 1
		sprintTipAt = now
		walkSince = nil
		RefonteHud.Info(sprintTipText(), "SprintTip", Notices.Priority.Info, 5)
	end
end

-- Contrôleur fourni par UiController (`summit`, `speed`), sinon retrouvé (déjà chargé par Lifecycle ; ni l'un ni
-- l'autre ne requiert Refonte).
local function findController(provided: any?, name: string): any?
	if provided ~= nil then
		return provided
	end
	local client = script.Parent.Parent
	local controllers = if client then client:FindFirstChild("Controllers") else nil
	local module = if controllers then controllers:FindFirstChild(name) else nil
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module)
	if not ok then
		warn(`[Refonte] {name} : {result}`)
		return nil
	end
	return result
end

-- ===== Mission 7.2 : « Pistes damées n / N » et piste de la prochaine sortie (lot U0-B, P3) =====

-- Lu à 5 Hz (attributs du serveur, aucun calcul) ; la ligne d'objectif du haut est celle du sommet quand il y en a une.
local function tickGroomGoal()
	local missions = StoryRules.ParseMissionsAttribute(player:GetAttribute(ATTR.StoryMissions))
	local driving = Components.call(deps.groomer, "IsDriving") == true
	local show = GroomGoalRules.ShowGoal(
		GroomGoalRules.MissionOpen(missions :: any),
		player:GetAttribute(ATTR.DataState) == "Loaded",
		driving
	)
	if not show or playing then
		RefonteHud.SetStoryGoal(nil)
		return
	end
	local count = GroomGoalRules.Count(player:GetAttribute(ATTR.SlopesGroomed), player:GetAttribute(ATTR.SlopesTotal))
	local color = GroomGoalRules.SlopeColor(
		false,
		nil,
		nil,
		player:GetAttribute(ATTR.GroomerNextSlope),
		player:GetAttribute(ATTR.GroomerNextColor)
	)
	local G = Strings.Groomer
	local detail = if count.total <= 0
		then G.NoSlope
		elseif count.ready then G.AllGroomed
		elseif color then Strings.Fill(G.NextSlope, { color = (Strings.Difficulty :: any)[color] or color })
		else ""
	RefonteHud.SetStoryGoal({
		icon = "Groomer",
		title = Strings.Fill(G.SlopesGroomed, { n = count.groomed, total = count.total }),
		detail = detail,
		share = count.share,
		ready = count.ready,
	})
end

-- ===== Vitesse ×2 du début (PRISE_EN_MAIN_ULTRA §3) =====

-- Porte commune de la touche SpeedToggle et de la tuile : relue À CHAQUE appui (pas le cache à 5 Hz : une fenêtre qui
-- vient de s'ouvrir, comme le carrousel qui lit aussi L1, compte tout de suite).
function Refonte.CanToggleSpeed(): boolean
	return SpeedTileRules.CanToggle({
		playing = playing,
		blocked = computeBlocked(),
		windowOpen = RefonteKit.OpenCount() > 0,
		carousel = Onboarding.IsOpen(),
	})
end

-- Tuile « Vitesse ×2 » touchée ou cliquée : intention envoyée par SpeedController (le serveur décide ; la tuile change
-- quand l'attribut revient). Aucun refus affiché (spec §3.3).
function Refonte.ToggleSpeed()
	if speed == nil or not Refonte.CanToggleSpeed() then
		return
	end
	Components.call(speed, "Toggle")
end

-- ===== API =====

function Refonte.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	summit = findController(deps.summit, "SummitController")
	speed = findController(deps.speed, "SpeedController")
	snowball = findController(deps.snowball, "SnowballController")
	snowmobile = findController(deps.snowmobile, "SnowmobileController")
	if snowball ~= nil and typeof((snowball :: any).SetInputGate) == "function" then
		-- DEC-097 point 27 : pas de lancer en motoneige (relu à chaque appui, pas seulement à 5 Hz).
		(snowball :: any).SetInputGate(function(): boolean
			return not screenOpen() and not blockedCache and not riding()
		end)
	end
	-- Touche SpeedToggle (liée par SpeedController) : même porte que la tuile, si le contrôleur l'expose.
	if speed ~= nil and typeof((speed :: any).SetInputGate) == "function" then
		(speed :: any).SetInputGate(Refonte.CanToggleSpeed)
	end
	local common = {
		send = send,
		isBlocked = isBlocked,
		hud = RefonteHud,
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		onColors = deps.onColors,
		-- PadGuide : pas au sol vers la gare aval tant que le dernier boulon du téléski attend (2026-12-10).
		bolt = deps.bolt,
		-- PadGuide : plaque du sommet guidée seulement si le contrôleur le permet (secret, D9).
		guideAllows = function(padId: string, position: Vector3): boolean
			return Components.call(summit, "GuideAllows", padId, position) == true
		end,
		-- DEC-181 : « Y aller » d'un menu d'amélioration bloqué (UI/UpgradePanel, UI/NextStepRules).
		openStationTab = function(tabName: string)
			StationMenu.Open(tabName)
		end,
		onBuild = deps.onBuild,
	}
	RefonteHud.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		onGift = Refonte.ToggleRewards,
		onJournal = deps.onJournal,
		onStation = Refonte.ToggleStation,
		onMap = Refonte.ToggleMap, -- DEC-076 : médaillon « Carte » (onglet Guide de Ma station en attendant la carte)
		onSettings = deps.onSettings,
		onBuild = deps.onBuild,
		onBoost = Refonte.UseBoost,
		onSpeed = Refonte.ToggleSpeed,
		speed = speed,
		autoLevelUp = deps.progress == nil,
	})
	-- Carte 4 du carrousel (bandeau bas) : les vraies empreintes se montrent derrière la fenêtre.
	local guideDeps = table.clone(common)
	guideDeps.isBlocked = function(): boolean
		-- Boucle du début, vue fixe tenue par le jeu (tampon, PC, boulon) : la pastille de guidage se posait sur le
		-- forfait pendant qu'on le tamponne (Play du 18/12). Elle revient avec la caméra du joueur.
		local camera = workspace.CurrentCamera
		if
			Players.LocalPlayer:GetAttribute("HandsOn") == true
			and camera ~= nil
			and camera.CameraType == Enum.CameraType.Scriptable
		then
			return true
		end
		return blockedCache and not Onboarding.IsBanner()
	end
	-- Une seule consigne (2e essai du 2026-12-10) : Marcel dit « au comptoir » -> le bandeau dit « Encaisser ».
	local guideExtra: any = guideDeps
	guideExtra.voiceTopic = MarcelLine.Topic
	PadGuide.Init(guideDeps :: any)
	CounterPrompt.Init(common :: any)
	-- Règle n° 9 de l'audit des débuts (2026-12-12, UI/GainFx) : la part automatique des clients (DEC-163) et Léa
	-- envoient leur petite pièce depuis le guichet quand il est à l'écran (sinon depuis le joueur).
	RefonteHud.SetTrickleOrigin(function(): Vector2?
		return CounterPrompt.ScreenPoint("Tickets")
	end)
	DailyGift.Init(common :: any)
	MapBook.Init(common :: any)
	OfflineCard.Init({
		hud = RefonteHud, -- volée de pièces vers l'argent au « Super ! » (UI/GainFx)
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	-- Lot V1-G : carte de fin de visite du Guide des Neiges (Remote Notice « GuideVisit », file UI/Notices).
	GuideCard.Init({
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	SummitUi.Init({
		summit = summit,
		hud = RefonteHud,
		build = deps.build,
		input = deps.input,
		isPlaying = function(): boolean
			return playing
		end,
		closeWindows = function()
			DailyGift.Close()
			ChestPicker.CloseAll() -- QA D2 (2026-12-10) : Mes coffres, Dernières ouvertures, Détails
			PotionsWindow.CloseAll() -- objets à lancer (2026-12-11) : une seule fenêtre à la fois
			StationMenu.Close()
			MapBook.Close()
			UpgradePanel.Close()
			SpotPads.Close()
		end,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	StationMenu.Init({
		send = send,
		hud = RefonteHud,
		input = deps.input,
		groomer = deps.groomer, -- onglet Station : bouton « Damer la piste »
		summitUi = if summit then SummitUi else nil, -- onglet Chalet (grand chalet, après la découverte)
		villageUi = VillageUi, -- onglet Village (après le 1 000e client)
		v1Ui = V1Ui, -- onglet Village : choix d'apparition à la cabane
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	UpgradePanel.Init(common :: any)
	-- Nouveau début, lot 3 (drapeau NewStart ; éteint : rien n'est créé) : flèche verte au-dessus des objets.
	UpgradeArrows.Init({
		isBlocked = isBlocked,
		getUiScalePreference = deps.getUiScalePreference,
		buyDistance = PadGuide.NearestBuyDistance, -- test PS5 du 2026-12-11 : l'achat proche passe d'abord
	})
	-- Test PS5 du 2026-12-11 : chaque bouton apparu au nouveau début est présenté une fois (écran grisé sur le bouton,
	-- une phrase, un appui pour passer ; Controllers/SpotlightController décide du moment et du « déjà vu »). Rien tant
	-- qu'une fenêtre est ouverte (le bouton n'est pas à l'écran, SpotlightBridge.Visible).
	for _, key in TILE_HINTS do
		SpotlightBridge.Track(`HintTile{key}`, function(): GuiObject?
			if not introducedTiles[key] or RefonteKit.OpenCount() > 0 then
				return nil
			end
			return RefonteHud.TileGui(key)
		end)
	end
	SpotPads.Init(common :: any)
	-- Arbre v2, lot 1 : moments forts de l'arbre (bannière, vue sur l'endroit) et gestes des signatures B.
	TreeMoments.Init({
		input = deps.input,
		cinematic = deps.cinematic,
		hideMenu = StationMenu.SetHidden,
		menuOpen = StationMenu.IsOpen,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	SignatureUi.Init({
		send = send,
		hud = RefonteHud,
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	BeautyUi.Init({ hud = RefonteHud })
	PurchaseJoy.Init({
		hud = RefonteHud,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	-- DEC-097 : déblocage par rareté, prêt pour le lot coffres G3 (appelé par le futur contrôleur des coffres).
	RarityReveal.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		-- Attend que le reste soit fermé (vu en Play le 2026-12-09 : s'ouvrait par-dessus la carte « Bon retour ») :
		-- cinématique, fenêtres de la refonte (carte de retour, cadeau, Ma station…), carrousel, menu, fenêtre sur le
		-- point de s'ouvrir seule.
		isBusy = function(): boolean
			return playing
				or RefonteKit.OpenCount() > 0
				or OfflineCard.IsOpen()
				or Onboarding.IsOpen()
				or modalPending()
				or Components.call(deps.cinematic, "IsPlaying") == true
				or Components.call(deps.menu, "IsOpen") == true
		end,
	})
	-- DEC-097 point 23 (docs/ui/OUVERTURE_COFFRE.md) : ouverture des coffres dans le monde, bandes, menu de choix.
	-- Éteints : rien ne s'ouvre tant que le Lead n'appelle pas ChestOpening.Play (résultats du serveur) et
	-- ChestPicker.SetData / SetHandler / Open.
	ChestOpening.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		toast = function(text: string)
			RefonteHud.Toast(text)
		end,
		isBusy = function(): boolean
			return RefonteKit.OpenCount() > 0
				or OfflineCard.IsOpen()
				or Onboarding.IsOpen()
				or modalPending()
				or GadgetBag.IsPicking()
				or Components.call(deps.menu, "IsOpen") == true
		end,
		isCinematic = function(): boolean
			return playing or Components.call(deps.cinematic, "IsPlaying") == true
		end,
		isBuilding = function(): boolean
			return Components.call(deps.build, "IsBuilding") == true or Components.call(deps.guided, "IsOpen") == true
		end,
		-- DEC-097 point 28.1 : « Ouvrir encore » sur le résumé (coffres déjà en réserve, mêmes contrôles que le menu).
		againCount = ChestPicker.Stock,
		onAgain = function(kind: string, count: number)
			ChestPicker.Request(kind, count)
		end,
	})
	ChestPicker.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		toast = function(text: string)
			RefonteHud.Toast(text)
		end,
	})
	-- 2026-12-10 : onglet « Cadeau du jour » de la Boutique depuis le menu des coffres (UI/ShopTabs).
	ChestPicker.SetShopBack(function()
		RefonteHud.PulseGift(false)
		DailyGift.Open()
	end)
	-- 2026-12-11 : 3e onglet « Potions » (objets à lancer, DEC-136 point 2) ; ouvreurs des onglets (UI/ShopTabs, L1 / R1).
	ShopTabs.Register("Daily", function()
		RefonteHud.PulseGift(false)
		DailyGift.Open()
	end)
	ShopTabs.Register("Chests", function()
		ChestPicker.Open()
	end, ChestPicker.IsOn)
	ShopTabs.Register("Potions", PotionsWindow.Open, PotionsWindow.IsOn)
	PotionsWindow.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		isBlocked = function(): boolean
			return playing or Components.call(deps.cinematic, "IsPlaying") == true
		end,
	})
	-- Pastille de la Boutique : suit l'état du serveur (ChestState -> ChestPicker.SetData).
	local lastStock: number? = nil
	local lastNoticeAt = -math.huge
	local function syncChests()
		local on = ChestPicker.IsOn()
		local stock = ChestPicker.TotalStock()
		local arrived = on and lastStock ~= nil and stock > (lastStock :: number)
		lastStock = if on then stock else nil
		RefonteHud.SetChests(on, stock, arrived)
		if arrived and os.clock() - lastNoticeAt > NEW_CHEST_NOTICE_GAP then
			lastNoticeAt = os.clock()
			-- Après la réplique de Marcel (qui part juste après l'écriture du coffre) : comment l'ouvrir.
			task.delay(NEW_CHEST_NOTICE_DELAY, function()
				local texts = Strings.Chest.NewInStock :: any
				local text = texts[RefonteKit.Device(deps.input)] or texts.KeyboardMouse
				Notices.Toast(text, {
					key = "ChestNewInStock",
					priority = Notices.Priority.Progress,
					kind = "Progress",
					title = Strings.Chest.NewInStockTitle,
					icon = "Chest",
					maxWait = 60,
				})
			end)
		end
	end
	ChestPicker.OnChanged(syncChests)
	syncChests()
	-- DEC-097 points 14 à 18 (docs/ui/SAC_ET_REVELATION.md) : sac, bouton tactile « Lancer », annonces du serveur.
	-- Éteints : le sac attend l'attribut BagOn et GadgetBag.SetSlots, le bouton attend SnowballsOn, l'annonce attend
	-- ServerBanner.Show (Remote du Lead).
	GadgetBag.Init({
		input = deps.input,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		snowball = snowball,
		toast = function(text: string)
			RefonteHud.Toast(text)
		end,
		isHidden = function(): boolean
			return not hudShown
				or playing
				or blockedCache
				or revealOpen()
				or riding() -- QA m11 : relu à chaque appui (UseSlot, SetModifierHeld)
				or Components.call(deps.build, "IsBuilding") == true
				or Components.call(deps.guided, "IsOpen") == true
		end,
	})
	-- DEC-097 points 12 et 27 (docs/ui/MOTONEIGE_UI.md) : invite « Monter derrière », écran de conduite, tactile.
	-- Éteint tant que SnowmobileReady est faux et qu'aucune motoneige d'ami n'est proche.
	if snowmobile ~= nil then
		SnowmobileUi.Init({
			controller = snowmobile,
			input = deps.input,
			getUiScalePreference = deps.getUiScalePreference,
			uiScaleChanged = deps.uiScaleChanged,
			isHidden = function(): boolean
				return not hudShown
					or playing
					or RefonteKit.OpenCount() > 0
					or revealOpen()
					or Components.call(deps.cinematic, "IsPlaying") == true
					or Components.call(deps.menu, "IsOpen") == true
			end,
		})
	end
	ServerBanner.Init({
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		topBandBottom = RefonteHud.TopBandBottom,
		isBusy = function(): boolean
			return playing
				or RefonteKit.OpenCount() > 0
				or revealOpen()
				or Onboarding.IsOpen()
				or Components.call(deps.cinematic, "IsPlaying") == true
				or Components.call(deps.menu, "IsOpen") == true
		end,
	})
	-- Relecture QA SAV-02 (2026-12-11, docs/ui/SAUVEGARDE_EN_ATTENTE.md) : bandeau « Sauvegarde en attente » lu sur
	-- l'attribut Player SavePending ; rangée du haut entre Paramètres et l'argent, sous les fenêtres, jamais sélectionnable.
	SaveBanner.Init({
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		topRowSlot = RefonteHud.TopRowSlot,
		topBandBottom = RefonteHud.TopBandBottom,
		topRowObjects = function(): { GuiObject }
			local list: { GuiObject } = {}
			for _, object in { RefonteHud.BalanceGui(), RefonteHud.TileGui("Settings") } do
				if object then
					table.insert(list, object)
				end
			end
			return list
		end,
	})
	-- Soirs orangés et violets (DEC-105, Features.Evenings allumé le 2026-12-11) : bandeau sous Niveau et Réputation.
	EveningBadge.Init({
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		slot = RefonteHud.RightPlatesBottom,
	})
	-- Objets à lancer (2026-12-11, DEC-136 point 2) : minuteurs sous les plaques et le bandeau des soirs, bandeau
	-- « Aurore lancée par X », carte de la radio ; les petites notifications passent sous les deux.
	ConsumablesHud.Init({
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		slot = RefonteHud.RightPlatesBottom,
		eveningBottom = EveningBadge.Bottom,
		topBandBottom = RefonteHud.TopBandBottom,
		onOpen = Refonte.OpenPotions,
	})
	RefonteHud.AddPhoneAvoid(EveningBadge.Gui)
	RefonteHud.AddPhoneAvoid(ConsumablesHud.Gui)
	VillageUi.Init({
		send = send,
		hud = RefonteHud,
		closeWindows = function()
			DailyGift.Close()
			ChestPicker.CloseAll() -- QA D2 (2026-12-10) : Mes coffres, Dernières ouvertures, Détails
			PotionsWindow.CloseAll() -- objets à lancer (2026-12-11) : une seule fenêtre à la fois
			StationMenu.Close()
			MapBook.Close()
			UpgradePanel.Close()
			SpotPads.Close()
		end,
	})
	V1Ui.Init({ hud = RefonteHud, send = send })
	NewStartGoalUi.Init({ hud = RefonteHud }) -- nouveau début, lot 4 : objectif HireFirst et réplique de Marcel
	SoloUi.Init({ hud = RefonteHud, send = send })
	MarcelLine.Init({ getUiScalePreference = deps.getUiScalePreference, uiScaleChanged = deps.uiScaleChanged })
	-- Sous-titres et invites au-dessus des objets (demande du créateur, 2026-12-10, docs/ui/SOUS_TITRES_ET_INVITES.md) :
	-- la bande des répliques se pose au-dessus de ce qui occupe le bas ; l'invite flottante ne touche ni la bande, ni
	-- la barre d'objets, ni le sac, ni le bouton de réparation (sinon elle passe en bas de l'écran).
	SubtitleBar.AddObstacle(RefonteHud.PromptGui)
	SubtitleBar.AddObstacle(EquipBar.Gui)
	SubtitleBar.AddObstacle(GadgetBag.Gui)
	SubtitleBar.AddObstacle(RepairButton.Gui)
	SubtitleBar.AddObstacle(HeritagePrompt.Gui)
	-- Relecture QA S3-8 : la bande testée aussi à sa place la plus basse (sinon l'invite saute pendant une réplique).
	WorldPrompt.AddObstacle(SubtitleBar.Covers)
	WorldPrompt.AddObstacleGui(EquipBar.Gui)
	WorldPrompt.AddObstacleGui(GadgetBag.Gui)
	WorldPrompt.AddObstacleGui(RepairButton.Gui)
	Onboarding.Init({
		input = deps.input,
		hud = RefonteHud,
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
	})
	-- Réplique demandée pendant une cinématique, une fenêtre ou un gel (indice du sommet) : dite dès que c'est libre.
	MarcelLine.SetGate(function(): boolean
		return playing or blockedCache or modalPending()
	end)

	-- File unique des messages (UI/Notices) : rien de nouveau pendant une cinématique, une fenêtre de la refonte
	-- (cadeau, carte de retour, carrousel, Ma station, amélioration…) ou juste avant qu'une fenêtre modale s'ouvre seule
	-- (`modalPending`). Les retours d'action passent toujours. Fenêtres relues directement (RefonteKit.OpenCount) : la
	-- copie `windowOpen` n'est rafraîchie qu'à 5 Hz.
	Notices.AddGate("Toast", function(): boolean
		return playing or RefonteKit.OpenCount() > 0 or Onboarding.IsOpen() or modalPending() or revealOpen()
	end)
	Notices.AddGate("Card", function(): boolean
		return playing or RefonteKit.OpenCount() > 0
	end)

	Components.connect(deps.results, onResult)
	-- Quêtes récupérées automatiquement (Notice « QuestsCollected ») : coffres perdus faute de place (`chestsLost`).
	local okNotice, noticeErr = pcall(Net.OnClientEvent, Network.Names.Notice, function(payload: unknown)
		local notice = if typeof(payload) == "table" then payload :: any else nil
		if notice and notice.kind == "QuestsCollected" then
			local lost = Strings.QuestChestsLost(notice.chestsLost)
			if lost then
				RefonteHud.Info(lost, "QuestsChestsLost", Notices.Priority.Progress, 30, "Error")
			end
		end
	end)
	if not okNotice then
		warn(`[Refonte] Remote Notice non suivie (coffres de quête perdus) : {noticeErr}`)
	end
	Components.connect(deps.progress, onProgress)
	Components.connect(deps.guided, "Opened", function()
		RefonteHud.SetDot("Build", 0)
	end)
	Components.connect(deps.cinematic, "Started", function()
		playing = true
		if DailyGift.IsOpen() then
			dailyShown = false -- coupé par la cinématique : il réapparaît après
		end
		DailyGift.Close()
		ChestPicker.CloseAll() -- QA D2 (2026-12-10) : jamais une fenêtre des coffres sous la cinématique
		PotionsWindow.CloseAll() -- objets à lancer (2026-12-11) : une seule fenêtre à la fois
		MapBook.Close()
		OfflineCard.Interrupt() -- revient après la cinématique
		Onboarding.Interrupt() -- marqué « vu » : jamais rejoué depuis la carte 1 (test PS5 du 2026-12-12)
		StationMenu.Close()
		UpgradePanel.Close()
		SpotPads.Close()
		MarcelLine.Hide()
		RefonteHud.SetVisible(false)
		SignatureUi.SetVisible(false)
		SaveBanner.SetSuppressed(true)
		EveningBadge.SetSuppressed(true)
	end)
	Components.connect(deps.cinematic, "Ended", function()
		playing = false
		RefonteHud.SetVisible(true)
		SignatureUi.SetVisible(true)
		SaveBanner.SetSuppressed(false)
		EveningBadge.SetSuppressed(false)
	end)
	-- Écran du PC (UI/CartoonPc) : il montre déjà l'argent, le HUD s'efface pendant qu'il est ouvert.
	HandsOnPcController.OpenChanged:Connect(function(opened: boolean)
		if not playing then
			Refonte.SetHudVisible(not opened)
		end
	end)
	lastPadsBought = RefonteView.Number(ATTR.PadsBought)
	player:GetAttributeChangedSignal(ATTR.PadsBought):Connect(onPadsBought)
	-- Fin de l'accueil (ClientContract.WelcomeOver) : vue absente une fois le profil chargé, puis posée -> pas
	-- d'ouverture automatique du cadeau, l'icône respire (DEC-110, retour du créateur).
	local function watchWelcome()
		if player:GetAttribute(ATTR.DataState) ~= "Loaded" then
			return
		end
		if player:GetAttribute(ATTR.WelcomeOver) == true then
			if welcomeSeenRunning and not welcomeEndedNow then
				welcomeEndedNow = true
				RefonteHud.PulseGift(true)
			end
		else
			welcomeSeenRunning = true
		end
	end
	player:GetAttributeChangedSignal(ATTR.WelcomeOver):Connect(watchWelcome)
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(watchWelcome)
	watchWelcome()

	task.spawn(function()
		local revealFailures = 0
		while started do
			-- Boutons du nouveau début d'abord, dans leur propre pcall (QA I-2) : une erreur ailleurs dans la boucle ne
			-- laisse jamais un joueur sans boutons. Échecs répétés : tout est montré (filet de dernier recours).
			local revealOk, revealErr = pcall(tickHudReveal)
			if revealOk then
				revealFailures = 0
			else
				revealFailures += 1
				warn(`[Refonte] boutons : {revealErr}`)
				if revealFailures >= REVEAL_FAILURES_MAX then
					-- Comme pour un joueur qui revient : décidé, tout montré, plus rien d'animé.
					hudReveal.decided, hudReveal.returning = true, true
					hudReveal.newStart = NewStartLayout.IsOn()
					table.clear(pendingReveals)
					for _, key in HudRevealRules.Keys do
						HudRevealRules.MarkShown(hudReveal, key)
						pcall(RefonteHud.SetRevealed, key, true, false)
					end
				end
			end
			local ok, err = pcall(function()
				blockedCache = computeBlocked()
				syncWindows()
				syncDialogueBusy()
				SummitUi.Tick(blockedCache) -- avant refreshPrompt : invite du sommet à jour
				refreshPrompt()
				tryOnboarding() -- avant la carte de retour et le cadeau du jour (Onboarding.IsPending)
				tryOfflineCard() -- avant le cadeau du jour (qui attend OfflineCard.IsPending)
				tryAutoDaily() -- après refreshPrompt : `busy` vient de blockedCache, relu juste avant
				tickMarcel()
				tickLeaUpgrade() -- avant tickReveals : Améliorations passe avant la file (DEC-164)
				tickObjectivesReveal()
				tickReveals()
				tickSprintTip()
				tickGroomGoal() -- lot U0-B : « Pistes damées n / N » pendant la mission 7.2
			end)
			if not ok then
				warn(`[Refonte] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

-- Action Interact (Carré / E) : encaisser > acheter le bouton > emplacement > sommet > améliorer le bâtiment.
function Refonte.Interact()
	local kind = chooseKind()
	if kind == "Bolt" then
		Components.call(deps.bolt, "ActivateTighten")
	elseif kind == "HandsOn" then
		HandsOnController.Activate()
	elseif kind == "Serve" then
		CounterPrompt.Activate()
	elseif kind == "Pad" then
		PadGuide.Activate()
	elseif kind == "Spot" then
		SpotPads.OpenOffer()
	elseif kind == "Signature" then
		SignatureUi.Activate()
	elseif kind == "Summit" then
		SummitUi.Activate()
	elseif kind == "Upgrade" then
		UpgradePanel.OpenOffer()
	end
end

function Refonte.GetInteractTarget(): string?
	return target
end

-- Croix droite / R : Boutique (onglets Cadeau du jour, avec les boosts, et Coffres ; 2026-12-10). La même touche
-- ferme l'un ou l'autre onglet (clavier ; la manette navigue dans la fenêtre avec la croix, Rond ferme).
function Refonte.ToggleRewards()
	if playing then
		return
	end
	if ChestPicker.IsOpen() then
		ChestPicker.Close()
	elseif DailyGift.IsOpen() then
		DailyGift.Close()
	elseif PotionsWindow.IsOpen() then
		PotionsWindow.CloseAll()
	else
		ChestPicker.CloseAll() -- QA D2 (2026-12-10) : « Dernières ouvertures » ou « Détails » encore ouverts
		PotionsWindow.CloseAll() -- objets à lancer (2026-12-11) : une seule fenêtre à la fois
		StationMenu.Close()
		MapBook.Close()
		UpgradePanel.Close()
		SpotPads.Close()
		RefonteHud.PulseGift(false)
		DailyGift.Open()
		-- A8 (mesure seulement) : la Boutique vient d'être ouverte par son bouton.
		pcall(function()
			local funnel = findController(nil, "ShopFunnelController")
			if funnel then
				funnel.Opened()
			end
		end)
	end
end

-- Onglet « Potions » de la Boutique ouvert directement (toucher un minuteur des potions, UI/ConsumablesHud).
function Refonte.OpenPotions()
	if playing or not PotionsWindow.IsOn() then
		return
	end
	DailyGift.Close()
	ChestPicker.CloseAll()
	StationMenu.Close()
	MapBook.Close()
	UpgradePanel.Close()
	SpotPads.Close()
	PotionsWindow.Open()
end

-- Croix haut / N : « Ma station » (Arbre · Équipe · Station ; l'onglet Station porte l'ancien panneau de réputation).
function Refonte.ToggleStation()
	if playing then
		return
	end
	if StationMenu.IsOpen() then
		StationMenu.Close()
	else
		DailyGift.Close()
		ChestPicker.CloseAll() -- QA D2 (2026-12-10) : une seule fenêtre à la fois
		PotionsWindow.CloseAll() -- objets à lancer (2026-12-11) : une seule fenêtre à la fois
		MapBook.Close()
		UpgradePanel.Close()
		SpotPads.Close()
		-- Juste après la découverte du replat : ouverture sur le nouvel onglet « Chalet » (« Y aller »).
		-- Juste après l'ouverture du village : ouverture sur l'onglet « Village » (« Montrer »).
		-- Test PS5 du 2026-12-11 : 1re compétence à prendre -> ouverture sur l'Arbre (le guide y trouve son nœud).
		-- DEC-164 : 1re ouverture après le guide de Léa -> onglet Équipe (Léa et ses qualités à améliorer).
		local lea = LeaUpgradeRules.TakeOpenTab(leaMoment, os.clock())
		local first = if SummitUi.TakeStationDot()
			then "Summit"
			elseif VillageUi.TakeStationDot() then "Village"
			elseif SkillTreeView.WantsFirstSkill() then "Tree"
			else lea
		StationMenu.Open(first)
	end
end

-- Médaillon « Carte » du HUD (DEC-076 ; menus v2 DEC-113, MENUS_V2 §4.3) : ouvre la Carte en double page du carnet
-- (UI/MapBook : croquis de la vallée + liste du Guide avec « Y aller »). Touche (4e essai du créateur, 2026-12-10) :
-- R3 / M, action ToggleMap de Config/InputActions (UiController) ; tactile et souris : le médaillon. L'onglet Guide de
-- Ma station garde le même contenu.
function Refonte.IsMapOpen(): boolean
	return MapBook.IsOpen()
end

function Refonte.ToggleMap()
	if playing then
		return
	end
	if MapBook.IsOpen() then
		MapBook.Close()
	else
		DailyGift.Close()
		ChestPicker.CloseAll() -- QA D2 (2026-12-10) : une seule fenêtre à la fois
		PotionsWindow.CloseAll() -- objets à lancer (2026-12-11) : une seule fenêtre à la fois
		StationMenu.Close()
		UpgradePanel.Close()
		SpotPads.Close()
		MapBook.Open()
	end
end

-- Icône de boost (tactile, souris) : utiliser un boost du stock, sinon ouvrir la fenêtre des boosts.
function Refonte.UseBoost(kind: string)
	if (RefonteView.BoostStock()[kind] or 0) > 0 then
		if not send("BoostActivate", kind) then
			Feedback.Play("Refuse")
			RefonteHud.Refuse(Strings.Errors.Unavailable)
		end
	else
		Refonte.ToggleRewards()
	end
end

function Refonte.IsWindowOpen(): boolean
	return RefonteKit.OpenCount() > 0 or revealOpen()
end

function Refonte.SetHudVisible(value: boolean)
	hudShown = value
	RefonteHud.SetVisible(value)
	SignatureUi.SetVisible(value)
end

return Refonte
