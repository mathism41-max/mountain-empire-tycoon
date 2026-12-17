--!strict
-- SpotlightController : quand montrer le projecteur du nouveau début (DEC-108) : notions du monde (plaque, guichet, embauche de Léa) lues dans l'état répliqué, notions d'interface demandées par les écrans (Request), délais juste à temps, tour donné par la file des nouveautés, petite flèche, « Compris » d'un appui, drapeau « déjà vu » sauvegardé. Propriétaire : lead-luau-developer.
--
-- Règles pures : Utilities/SpotlightRules (tests/unit/Spotlight.spec). Affichage : UI/Spotlight (à relire par ui-ux).
-- - Notions du monde, évaluées à 5 Hz, seulement joueur LIBRE (HeritageBoltController.IsFree) et arrivée finie :
--   HintPad   : Réveil, aucune plaque achetée, plaque de chantier visible -> cible = Station/Pad_<id> ; fait = 1re plaque.
--   HintServe : un client attend au guichet (FrontAt > 0) sans employé -> cible = Station/Counter_Tickets ; fait = un
--               encaissement du joueur accepté (ActionResult « CounterServe »).
--   HintHire  : plaque « Embaucher Léa » (HireTickets) visible et ouverte -> cible = la plaque ; fait = Léa embauchée.
-- - Notions d'interface (HintUpgrade, HintSkillOpen, HintSkill, HintCapacity) : un écran appelle
--   SpotlightController.Request(id, bouton) quand le bouton est à l'écran (Cancel s'il disparaît ; UI/SpotlightBridge) ;
--   fait = le bouton est activé. Manette : la sélection est tenue sur ce bouton tant que le voile est là.
-- - File des nouveautés (DEC-157 point 5, DEC-158 ; Controllers/NoveltyQueue) : une aide dont le délai est écoulé
--   demande son tour (NoveltyQueue.Ask) ; elle n'apparaît qu'à son tour (jamais pendant la réparation, la cinématique,
--   un calme, ni à moins d'une minute d'une autre nouveauté rythmée ; joueur absent : rien). Elle rend sa place dès
--   qu'elle quitte l'écran (Finish). Une aide qui attend ne bloque rien : le bouton reste utilisable.
-- - « Déjà vu » (DEC-157 point 5) : identifiant envoyé par la Remote GuideSeen (champ `guides`, Services/
--   GuideSeenService ; 2e argument "Finished" | "Skipped" : mesure), une file espacée de GUIDE_SPACING s (seau : 4 jetons,
--   0,25 / s). Lu dans l'union des attributs GuidesSeen et CinematicsSeen (« déjà vu » d'avant le 2026-12-11). Le
--   geste fait SEUL n'est envoyé que pour les notions dont le geste ne se relit pas dans l'état (HintServe, notions
--   d'interface). Une aide MONTRÉE puis rangée sans geste compte comme vue après SpotlightRules.SeenAfter s à l'écran
--   (bug du créateur du 2026-12-11) ; effacée toute seule (Expired) : vue aussi. Les trouvailles du kit du début
--   (MarkSeen) gardent la Remote CinematicSeen et sa file à part (SEND_SPACING s, rien pendant une cinématique).
-- - Passer (PLAN_AIDES §7.0, validé le 2026-12-11) : UN appui. Forme monde : Croix, Espace ou Entrée (contexte
--   « Spotlight », Sink : Croix ne fait pas sauter), bouton « Compris » (souris, tactile). Forme interface sur un bouton :
--   à la manette, Croix active le bouton sélectionné (un seul appui fait l'action ET ferme l'aide ; contexte
--   « SpotlightUi » sans Croix), Espace ou Entrée passent, clic ou toucher sur le voile passe. Une aide passée ne revient
--   jamais. Réduite à la petite flèche (ArrowAfter) : plus rien n'est pris (Croix refait sauter) ; effacée à ExpireAfter.
-- - Jamais d'écran grisé coincé : cible partie -> voiles rangés à l'image (UI/Spotlight) et aide rangée au tour suivant ;
--   cible qui change d'objet (interface reconstruite, téléphone tourné) -> l'aide la suit ; garde-fou : tout est rangé
--   WATCHDOG s après l'apparition, même si la boucle s'est arrêtée.
-- - Arbre des Améliorations (test PS5 du 2026-12-11, guide « pas déclenché ») : Ma station s'ouvrait sur l'onglet
--   Station, jamais sur l'Arbre : la 1re étape (« Ouvre Ma station ») était faite ou rangée, la 2e (1re compétence) ne
--   trouvait jamais son bouton à l'écran. Correctif : UI/Refonte.ToggleStation ouvre l'Arbre tant que la 1re compétence
--   est à prendre (UI/SkillTreeView.WantsFirstSkill). De plus une aide en petite flèche ne retient plus les autres
--   au-delà de ExpireAfter (avant : pour toujours).
-- - Pendant une cinématique, une fenêtre (aide du monde) ou la réparation jouée : rien.
-- - Paramètres > Aides (réglages format 4, section `assist`) : « Aides à l'écran » Non (assist.screenHints = false) =
--   aucune aide montrée (l'aide en cours se ferme ; rien n'est marqué vu). « Revoir les aides » (branché sur
--   UI/SettingsScreen.SetReplayHints) : Remote HintsReplay (sans argument), le serveur oublie le « déjà vu » des aides et
--   des guides ; les aides reprennent ici quand aucun des deux attributs n'en contient plus.
-- - HintCapacity attend en plus la file pleine du téléski (attribut Player LiftQueueFull, VisitorRules.QueueFull).
-- - Boutons du HUD (test PS5 des 2 joueurs du 2026-12-11, « jamais vu le menu Améliorations ni les onglets ») :
--   HintTileJournal, HintTileMap, HintTileStation, HintTileBuild, demandés par UI/Refonte (SpotlightBridge) quand le
--   bouton vient d'apparaître, animé, au nouveau début ; écran grisé sur le bouton, sa touche dessinée (TILE_KEYS), une
--   phrase (Strings.Spotlight), un appui pour passer. Fait = bouton activé. Cause du défaut : les aides d'interface
--   existantes n'éclairaient qu'un bouton à l'intérieur d'un menu déjà ouvert.
-- - Tests du 12/12 (« écran gris : seule la Croix marche », R3 et la croix directionnelle sans effet) : la sélection de
--   manette posée sur le bouton du HUD envoyait ces touches dans la navigation d'interface. Depuis le 2026-12-13, pour
--   les HintTile*, plus de sélection : la touche dessinée, Croix et la lettre sont liées à SpotlightTileKey (contexte
--   SpotlightUi, Sink) et relaient l'action du bouton (SpotlightRules.TileKeys, InputAction:Fire).
--
-- API :
--   SpotlightController.Request(id, target: GuiObject): boolean   -- écran : « ce bouton est là » (notion d'interface)
--   SpotlightController.Cancel(id)                                 -- écran : le bouton n'est plus là
--   SpotlightController.Done(id)                                   -- écran : geste fait autrement (rare)
--   SpotlightController.IsShowing(): boolean
--   SpotlightController.HasSeen(id): boolean                       -- guide déjà vu (attributs GuidesSeen / CinematicsSeen)
--   SpotlightController.MarkGuideSeen(id, ending?)                 -- autre guide vu (GuideSeenRules.Ids), même file
--   SpotlightController.MarkSeen(id)                               -- autre « déjà vu » (StartKitController : trouvailles),
--                                                                  -- file de CinematicSeen (seau partagé)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local CinematicRules = require(Utilities:WaitForChild("CinematicRules"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local GuideSeenRules = require(Utilities:WaitForChild("GuideSeenRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local SpotlightRules = require(Utilities:WaitForChild("SpotlightRules"))
local World = require(Config:WaitForChild("World"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Feedback = require(UI:WaitForChild("Feedback"))
local RefonteKit = require(UI:WaitForChild("RefonteKit"))
local Spotlight = require(UI:WaitForChild("Spotlight"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local NoveltyQueue = require(script.Parent:WaitForChild("NoveltyQueue"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local ATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local CATTR = ClientContract.CounterAttributes
local POLL = 0.2
local QUIET_AFTER_CINEMATIC = 10 -- s sans envoi CinematicSeen après une cinématique (QA m3)
local SEND_SPACING = 12 -- s entre deux CinematicSeen (seau : 2 jetons, 1 / 10 s)
local GUIDE_SPACING = 4.5 -- s entre deux GuideSeen (seau : 4 jetons, 1 / 4 s)
local WATCHDOG = SpotlightRules.ExpireAfter + 5 -- s : tout est rangé, même si la boucle s'est arrêtée
local HIRE_PAD = "HireTickets"
-- Notions dont le geste fait SEUL est envoyé (il ne se relit pas dans l'état répliqué).
local PERSIST_SELF: { [string]: boolean } = {
	HintServe = true,
	HintUpgrade = true,
	HintSkill = true,
	HintSkillOpen = true,
	HintCapacity = true,
	HintTileJournal = true,
	HintTileMap = true,
	HintTileStation = true,
	HintTileBuild = true,
}
-- Touche dessinée à côté du bouton présenté (mêmes touches que les médaillons de UI/RefonteHud), lue dans
-- Utilities/SpotlightRules.TileKeys (2026-12-13 : la même table lie ces touches pendant l'aide).
local TILE_KEYS: { [string]: { keyCode: Enum.KeyCode, letter: string } } = {}
for tileId, tile in SpotlightRules.TileKeys do
	local okKey, keyCode = pcall(function(): any
		return (Enum.KeyCode :: any)[tile.gamepad]
	end)
	if okKey and typeof(keyCode) == "EnumItem" then
		TILE_KEYS[tileId] = { keyCode = keyCode :: Enum.KeyCode, letter = tile.keyboard }
	end
end

type Target = { position: Vector3?, gui: GuiObject?, keyCode: Enum.KeyCode?, letter: string? }
type SendEntry = { id: string, ending: string? }

local player = Players.LocalPlayer

local SpotlightController = {}

local states: { [string]: SpotlightRules.State } = {}
local requests: { [string]: GuiObject } = {}
local requestDone: { [string]: boolean } = {}
local servedByHand = false
local skipPressed = false
local guideQueue: { SendEntry } = {} -- GuideSeen
local cineQueue: { SendEntry } = {} -- CinematicSeen (trouvailles)
local queued: { [string]: boolean } = {}
local lastGuideSent = -math.huge
local lastSent = -math.huge
local cinematicAt = -math.huge -- dernière fois qu'une cinématique jouait (QA m3)
local shown: string? = nil
local shownPhase: SpotlightRules.Phase? = nil
local shownGui: GuiObject? = nil -- cible de la forme interface à l'écran (suivie si l'objet change)
local showToken = 0
local shownAt: { [string]: number } = {} -- os.clock() de l'apparition de chaque aide (durée à l'écran : Persist)
local screenHints = true -- réglage assist.screenHints (lecture défensive : section absente = Oui)
local replayPending = false -- « Revoir les aides » envoyé : on attend que le serveur ait oublié les aides
local replayAt = -math.huge
local REPLAY_SPACING = 31 -- s entre deux « Revoir les aides » (seau de HintsReplay : 1 jeton / 30 s)
local REPLAY_TIMEOUT = 10 -- s : réponse perdue (refus du serveur) -> on cesse d'attendre

for _, spec in SpotlightRules.Notions do
	states[spec.id] = SpotlightRules.New()
end

-- ===== Lecture de l'état répliqué =====

-- « Déjà vu » : guides du champ `guides` (GuidesSeen) ET ancien « déjà vu » des cinématiques (CinematicsSeen).
local function seenSet(): { [string]: true }
	local seen = CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
	for id in GuideSeenRules.FromAttribute(player:GetAttribute(ATTR.GuidesSeen)) do
		seen[id] = true
	end
	return seen
end

local function stationFolder(): Instance?
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		return nil
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local valley = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	return if valley then valley:FindFirstChild(World.StationName) else nil
end

local function pivotOf(instance: Instance?): Vector3?
	if instance and instance:IsA("Model") then
		return instance:GetPivot().Position
	elseif instance and instance:IsA("BasePart") then
		return instance.Position
	end
	return nil
end

local function visibleWork(): string?
	local visible = player:GetAttribute(ATTR.PadsVisible)
	if typeof(visible) ~= "string" then
		return nil
	end
	local work = string.match(visible, "^([^,]*)")
	return if work and work ~= "" then work else nil
end

local function padModel(station: Instance?, id: string): Instance?
	local model = if station then station:FindFirstChild(`Pad_{id}`) else nil
	if model and model:GetAttribute(PADATTR.State) == "Open" then
		return model
	end
	return nil
end

local function leaHired(): boolean
	local crew = player:GetAttribute(ATTR.Crew)
	return typeof(crew) == "string" and string.find(crew, "Tickets=1", 1, true) ~= nil
end

local function guiVisible(object: GuiObject): boolean
	if not object.Parent or not object.Visible then
		return false
	end
	local screen = object:FindFirstAncestorWhichIsA("ScreenGui")
	if screen and not screen.Enabled then
		return false
	end
	local parent = object.Parent
	while parent and parent:IsA("GuiObject") do
		if not parent.Visible then
			return false
		end
		parent = parent.Parent
	end
	return object.AbsoluteSize.X > 0 and object.AbsoluteSize.Y > 0
end

-- Pour chaque notion : (éligible, fait, cible).
local function evaluate(): ({ [string]: boolean }, { [string]: boolean }, { [string]: Target })
	local eligible: { [string]: boolean } = {}
	local done: { [string]: boolean } = {}
	local targets: { [string]: Target } = {}
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	local arrived = loaded and CinematicController.IsArrivalDone()
	local free = arrived and HeritageBoltController.IsFree()
	local quiet = free and player:GetAttribute(ATTR.HeritageBoltPending) ~= true
	local station = stationFolder()
	local bought = player:GetAttribute(ATTR.PadsBought)
	local boughtCount = if typeof(bought) == "number" then bought else 0
	local awakening = player:GetAttribute(ATTR.Phase) == "Awakening"

	-- HintPad
	done.HintPad = boughtCount >= 1 or (loaded and not awakening and player:GetAttribute(ATTR.Phase) ~= nil)
	local work = visibleWork()
	local pad = if work then padModel(station, work) else nil
	local padAt = pivotOf(pad)
	eligible.HintPad = quiet and awakening and boughtCount == 0 and padAt ~= nil
	if padAt then
		targets.HintPad = { position = padAt }
	end

	-- HintServe
	done.HintServe = servedByHand
	local counter = if station then station:FindFirstChild("Counter_Tickets") else nil
	local counterAt = pivotOf(counter)
	local front = if counter then counter:GetAttribute(CATTR.FrontAt) else nil
	local waiting = typeof(front) == "number" and front > 0
	eligible.HintServe = quiet and waiting and counter ~= nil and counter:GetAttribute(CATTR.Staffed) ~= true
	if counterAt then
		-- DEC-190 : « mode guichet » : E / Carré place le personnage derrière le guichet : la touche revient.
		targets.HintServe = { position = counterAt, keyCode = Enum.KeyCode.ButtonX, letter = "E" }
	end

	-- HintHire
	done.HintHire = leaHired()
	local hire = padModel(station, HIRE_PAD)
	local hireAt = pivotOf(hire)
	eligible.HintHire = quiet and hireAt ~= nil
	if hireAt then
		targets.HintHire = { position = hireAt }
	end

	-- Notions d'interface : demandées par les écrans (la fenêtre est ouverte : pas besoin d'être « libre »).
	for _, spec in SpotlightRules.Notions do
		if spec.form == "Ui" then
			local object = requests[spec.id]
			done[spec.id] = requestDone[spec.id] == true
			eligible[spec.id] = arrived
				and (spec.id ~= "HintCapacity" or player:GetAttribute(ATTR.LiftQueueFull) == true)
				and object ~= nil
				and guiVisible(object)
				and not CinematicController.IsPlaying()
				and not MenuController.IsOpen()
			if object then
				local key = TILE_KEYS[spec.id]
				targets[spec.id] = {
					gui = object,
					keyCode = if key then key.keyCode else nil,
					letter = if key then key.letter else nil,
				}
			end
		end
	end
	-- Les aides du monde se taisent dès qu'une fenêtre est ouverte (Refonte.IsWindowOpen) : couvert par IsFree.
	return eligible, done, targets
end

-- ===== « Déjà vu » (deux files espacées) =====

local function enqueue(id: string, ending: string?)
	if queued[id] then
		return
	end
	queued[id] = true
	if GuideSeenRules.IsGuide(id) then
		table.insert(guideQueue, { id = id, ending = ending })
	else
		table.insert(cineQueue, { id = id, ending = ending })
	end
end

local function send(name: string, entry: SendEntry)
	if entry.ending then
		Net.FireServer(name, entry.id, entry.ending)
	else
		Net.FireServer(name, entry.id)
	end
end

local function flush()
	local now = os.clock()
	if not CinematicController.IsArrivalDone() then
		return
	end
	-- Guides : leur propre seau (GuideSeen), rien à attendre de la cinématique.
	if #guideQueue > 0 and now - lastGuideSent >= GUIDE_SPACING then
		local entry = table.remove(guideQueue, 1)
		if entry then
			lastGuideSent = now
			send(Network.Names.GuideSeen, entry)
		end
	end
	-- QA m3 : aucun CinematicSeen pendant une cinématique ni QUIET_AFTER_CINEMATIC s après : le seau partagé (2 jetons)
	-- reste plein pour l'accusé « Heritage » (fin de l'accueil sans attendre 90 s).
	if CinematicController.IsPlaying() then
		cinematicAt = now
		return
	end
	if #cineQueue == 0 or now - cinematicAt < QUIET_AFTER_CINEMATIC or now - lastSent < SEND_SPACING then
		return
	end
	local entry = table.remove(cineQueue, 1)
	if entry then
		lastSent = now
		send(Network.Names.CinematicSeen, entry)
	end
end

-- ===== Affichage =====

-- "World" : Croix / Espace / Entrée passent (Sink) ; "Ui" : Espace / Entrée seulement (Croix active le bouton
-- sélectionné) ; nil : rien n'est pris. `tileId` (2026-12-13) : bouton du HUD présenté (HintTile*) : sa touche
-- dessinée, Croix et sa lettre sont liées à SpotlightTileKey (Utilities/SpotlightRules.TileKeyNames) ; sinon retirées.
local function setSkipContext(mode: ("World" | "Ui")?, tileId: string?)
	InputController.SetRuntimeKeys(
		"SpotlightTileKey",
		if mode == "Ui" and tileId ~= nil then SpotlightRules.TileKeyNames(tileId) else {}
	)
	InputController.SetContext("Spotlight", mode == "World")
	InputController.SetContext("SpotlightUi", mode == "Ui")
	if mode == nil then
		skipPressed = false
		InputController.ResetStates({ "SpotlightSkip", "SpotlightSkipKeys" })
		Spotlight.SetSkipProgress(0)
	end
end

local function hide()
	if shown == nil then
		return
	end
	local forced = shownGui
	shown = nil
	shownPhase = nil
	shownGui = nil
	Spotlight.Hide()
	setSkipContext(nil)
	-- Sélection posée par l'aide sur un bouton du HUD : rendue (sinon Croix ouvrirait ce bouton au lieu de sauter).
	if forced and GuiService.SelectedObject == forced and RefonteKit.OpenCount() == 0 then
		GuiService.SelectedObject = nil
	end
end

local function show(id: string, target: Target)
	local spec = SpotlightRules.Spec(id)
	if spec == nil then
		return
	end
	local gui = target.gui
	if spec.form == "Ui" and gui then
		Spotlight.ShowUi(id, gui, target.keyCode, target.letter)
		-- Bouton du HUD présenté (2026-12-13) : AUCUNE sélection de manette (elle envoyait la croix directionnelle et R3
		-- dans la navigation d'interface : seule la Croix marchait) ; ses touches sont liées par setSkipContext.
		local tile = SpotlightRules.TileKeys[id] ~= nil
		if InputController.GetDevice() == "Gamepad" and not tile then
			GuiService.SelectedObject = gui
		end
		shownGui = gui
		if tile then
			setSkipContext("Ui", id)
		else
			setSkipContext(if gui:IsA("GuiButton") then "Ui" else "World")
		end
	elseif target.position then
		Spotlight.ShowWorld(id, target.position, target.keyCode, target.letter)
		shownGui = nil
		setSkipContext("World")
	else
		return
	end
	shown = id
	shownPhase = "Shown"
	showToken += 1
	local token = showToken
	-- Garde-fou : quoi qu'il arrive à la boucle, rien ne reste à l'écran au-delà de WATCHDOG s.
	task.delay(WATCHDOG, function()
		if showToken == token and shown == id then
			hide()
		end
	end)
end

local function onEvent(id: string, event: SpotlightRules.Event?, target: Target?)
	if event == nil then
		return
	end
	if event == "Shown" then
		if target then
			show(id, target)
		end
		if shown == id then
			shownAt[id] = os.clock() -- vraiment à l'écran (cible trouvée)
			Feedback.Play("GuideHint")
		else
			-- Cible introuvable à l'instant : la place est rendue, l'aide repart de zéro.
			NoveltyQueue.Finish(id)
			states[id] = SpotlightRules.New()
		end
		return
	elseif event == "Arrow" then
		if shown == id then
			shownPhase = "Arrow"
			Spotlight.Shrink()
			setSkipContext(nil) -- petite flèche : plus rien n'est pris, Croix refait sauter
		end
		return
	end
	-- Hidden, Succeeded, SelfDone, Skipped, Expired : l'aide quitte l'écran (ou n'y viendra pas).
	if shown == id then
		hide()
	end
	NoveltyQueue.Finish(id)
	local since = shownAt[id]
	shownAt[id] = nil
	local persist, ending =
		SpotlightRules.Persist(event, if since then os.clock() - since else 0, PERSIST_SELF[id] == true)
	if persist then
		enqueue(id, ending)
	end
	if event == "Succeeded" then
		Feedback.PlayTone("PadReady", 0.5, 1.1)
	end
end

-- Remet toutes les aides à zéro pour la session (après « Revoir les aides »).
local function resetLocal()
	if shown then
		NoveltyQueue.Finish(shown :: string)
	end
	hide()
	for _, spec in SpotlightRules.Notions do
		states[spec.id] = SpotlightRules.New()
		queued[spec.id] = nil
	end
	table.clear(shownAt)
	table.clear(guideQueue)
	table.clear(requestDone)
	servedByHand = false
end

local function anyHintSeen(seen: { [string]: true }): boolean
	for _, spec in SpotlightRules.Notions do
		if seen[spec.id] ~= nil then
			return true
		end
	end
	return false
end

local function tick()
	local seen = seenSet()
	if replayPending then
		if not anyHintSeen(seen) then
			replayPending = false
			resetLocal()
		elseif os.clock() - replayAt > REPLAY_TIMEOUT then
			replayPending = false
		end
	end
	-- Écran de l'aide resté affiché sans aide suivie (erreur passée) : rangé.
	if shown == nil and Spotlight.Current() ~= nil then
		Spotlight.Hide()
		setSkipContext(nil)
	end
	-- Nouvelle boucle du début (Features.HandsOnStart éteint par défaut) : boucle active pour le joueur (attribut
	-- Player « HandsOn »), les aides de l'ancien début (« Tes quêtes… », « La carte… », « Compris ») ne sont pas
	-- montrées, comme avec « Aides à l'écran » Non : rien n'est marqué vu, elles reviendront boucle éteinte.
	if not screenHints or player:GetAttribute("HandsOn") == true then
		-- « Aides à l'écran » Non : rien n'est montré ni marqué vu ; les envois déjà en file partent quand même. Les
		-- aides en cours repartent de zéro (sinon une aide « montrée » resterait invisible au retour du réglage).
		if shown then
			NoveltyQueue.Finish(shown :: string)
		end
		hide()
		for _, spec in SpotlightRules.Notions do
			local phase = states[spec.id].phase
			if phase ~= "Done" and phase ~= "Idle" then
				states[spec.id] = SpotlightRules.New()
			end
		end
		flush()
		return
	end
	local eligible, done, targets = evaluate()
	local now = os.clock()
	local skip = shown ~= nil and shownPhase == "Shown" and skipPressed
	skipPressed = false
	for _, spec in SpotlightRules.Notions do
		local id = spec.id
		local state = states[id]
		if seen[id] ~= nil or queued[id] then
			if state.phase ~= "Done" then
				states[id] = { phase = "Done", since = now }
				if shown == id then
					hide()
				end
				NoveltyQueue.Finish(id)
			end
			continue
		end
		local isEligible = eligible[id] == true and not SpotlightRules.Blocks(states, id)
		local allowed = true
		if SpotlightRules.Ready(state, spec, now, isEligible) then
			allowed = NoveltyQueue.Ask(id)
		end
		local input = {
			eligible = isEligible,
			done = done[id] == true,
			skip = skip and shown == id,
			allowed = allowed,
		}
		local nextState, event = SpotlightRules.Step(state, spec, now, input)
		states[id] = nextState
		onEvent(id, event, targets[id])
		if shown == id and shownPhase ~= nil then
			local target = targets[id]
			-- Cible du monde qui bouge (plaque recréée) : l'aide suit.
			if target and target.position then
				Spotlight.MoveWorld(target.position)
			end
			-- Cible d'interface remplacée par un autre objet (écran reconstruit, téléphone tourné) : l'aide la suit.
			local gui = if target then target.gui else nil
			if gui and gui ~= shownGui then
				local phase = shownPhase
				show(id, target :: Target)
				if phase == "Arrow" then
					shownPhase = "Arrow"
					Spotlight.Shrink()
					setSkipContext(nil)
				end
			end
			-- Manette : la sélection reste sur le bouton éclairé (seul le trou répond).
			if
				gui
				and InputController.GetDevice() == "Gamepad"
				and shownPhase == "Shown"
				and SpotlightRules.TileKeys[id] == nil
			then
				if GuiService.SelectedObject ~= gui then
					GuiService.SelectedObject = gui
				end
			end
		end
	end
	flush()
end

-- ===== API =====

function SpotlightController.Request(id: string, target: GuiObject): boolean
	local spec = SpotlightRules.Spec(id)
	if spec == nil or spec.form ~= "Ui" or typeof(target) ~= "Instance" or not target:IsA("GuiObject") then
		return false
	end
	if requests[id] == target then
		return true
	end
	requests[id] = target
	if target:IsA("GuiButton") then
		(target :: GuiButton).Activated:Once(function()
			requestDone[id] = true
		end)
	end
	return true
end

function SpotlightController.Cancel(id: string)
	requests[id] = nil
end

function SpotlightController.Done(id: string)
	if SpotlightRules.IsNotion(id) then
		requestDone[id] = true
	end
end

function SpotlightController.IsShowing(): boolean
	return shown ~= nil
end

function SpotlightController.HasSeen(id: string): boolean
	return seenSet()[id] ~= nil or queued[id] == true
end

-- Paramètres > Aides > « Revoir les aides » : vrai si la demande est partie (profil chargé, pas de demande en cours).
function SpotlightController.ReplayHints(): boolean
	if player:GetAttribute(ATTR.DataState) ~= "Loaded" or replayPending or os.clock() - replayAt < REPLAY_SPACING then
		return false
	end
	local ok, err = pcall(Net.FireServer, Network.Names.HintsReplay)
	if not ok then
		warn(`[Spotlight] HintsReplay : {err}`)
		return false
	end
	-- Les accusés encore en file ne doivent pas réécrire une aide que le serveur va oublier.
	table.clear(guideQueue)
	for _, entry in cineQueue do
		queued[entry.id] = nil
	end
	table.clear(cineQueue)
	replayPending = true
	replayAt = os.clock()
	return true
end

-- Autre guide vu (identifiant de GuideSeenRules.Ids : 1re ouverture d'un onglet, carte, aide à venir) : même file que
-- les aides, un envoi toutes les GUIDE_SPACING s. Un identifiant inconnu est ignoré.
function SpotlightController.MarkGuideSeen(id: string, ending: ("Finished" | "Skipped")?)
	if not GuideSeenRules.IsGuide(id) then
		return
	end
	enqueue(id, ending)
end

-- Trouvailles du kit du début (StartKitController) : file de CinematicSeen, jamais deux envois rapprochés. Un
-- identifiant inconnu du serveur est ignoré par lui (CinematicRules.IsSeenId). Rappelable : l'appelant relance tant
-- que l'attribut CinematicsSeen ne contient pas l'identifiant.
function SpotlightController.MarkSeen(id: string)
	if typeof(id) ~= "string" or id == "" then
		return
	end
	for _, entry in cineQueue do
		if entry.id == id then
			return -- déjà en file
		end
	end
	queued[id] = nil -- relance (envoi perdu, file vidée par « Revoir les aides ») : le serveur ignore un doublon
	enqueue(id, nil)
end

-- ===== Cycle de vie =====

function SpotlightController.Init() end

function SpotlightController.Start()
	-- Lecture défensive des réglages (section `assist` absente d'un vieux client : aides montrées).
	local function readAssist(settings: any)
		local assist = if typeof(settings) == "table" then settings.assist else nil
		screenHints = not (typeof(assist) == "table" and assist.screenHints == false)
	end
	readAssist(SettingsController.Get())
	SettingsController.Changed:Connect(readAssist)
	-- « Revoir les aides » : UI/SettingsScreen est chargé par MenuController (require protégé) ; même module ici.
	local okScreen, screen = pcall(function()
		return require(UI:WaitForChild("SettingsScreen")) :: any
	end)
	if okScreen and typeof(screen) == "table" and typeof(screen.SetReplayHints) == "function" then
		screen.SetReplayHints(SpotlightController.ReplayHints)
	else
		warn("[Spotlight] SettingsScreen.SetReplayHints indisponible : « Revoir les aides » reste caché")
	end
	Spotlight.Init({})
	Spotlight.SetDevice(InputController.GetDevice())
	InputController.DeviceChanged:Connect(function(device)
		Spotlight.SetDevice(device)
	end)
	Spotlight.SkipClicked:Connect(function()
		skipPressed = true
	end)
	for _, name in { "SpotlightSkip", "SpotlightSkipKeys" } :: { any } do
		local action = InputController.GetAction(name)
		if action then
			action.Pressed:Connect(function()
				skipPressed = true -- un seul appui (PLAN_AIDES §7.0)
			end)
		else
			warn(`[Spotlight] Action {name} absente (Config/InputActions)`)
		end
	end
	-- 2026-12-13 : touche dessinée, Croix ou lettre d'un bouton du HUD présenté : geste fait, touches rendues tout de
	-- suite, puis l'action du bouton (même action que dans le contexte Explore : la carte s'ouvre sur R3, etc.).
	local tileAction = InputController.GetAction("SpotlightTileKey")
	if tileAction then
		tileAction.Pressed:Connect(function()
			local id = shown
			local tile = if id then SpotlightRules.TileKeys[id] else nil
			if id == nil or tile == nil or shownPhase ~= "Shown" then
				return
			end
			requestDone[id] = true
			setSkipContext(nil)
			local forward = InputController.GetAction(tile.action)
			if forward then
				task.defer(function()
					local okFire, errFire = pcall(function()
						forward:Fire(true)
						forward:Fire(false)
					end)
					if not okFire then
						warn(`[Spotlight] {tile.action} non relayée : {errFire}`)
					end
				end)
			end
		end)
	else
		warn("[Spotlight] Action SpotlightTileKey absente (Config/InputActions)")
	end
	local ok, err = pcall(Net.OnClientEvent, Network.Names.ActionResult, function(result: unknown)
		if typeof(result) == "table" and (result :: any).action == "CounterServe" and (result :: any).ok == true then
			servedByHand = true
		end
	end)
	if not ok then
		warn(`[Spotlight] ActionResult non suivi : {err}`)
	end
	task.spawn(function()
		while true do
			local okTick, errTick = pcall(tick)
			if not okTick then
				warn(`[Spotlight] {errTick}`)
			end
			task.wait(POLL)
		end
	end)
end

return SpotlightController
