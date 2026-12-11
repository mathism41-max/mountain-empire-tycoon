--!strict
-- SpotlightController : quand montrer le projecteur du nouveau début (DEC-108) : notions du monde (plaque, guichet, embauche de Léa) lues dans l'état répliqué, notions d'interface demandées par les écrans (Request), délais juste à temps, petite flèche, « passer », drapeau « déjà vu » sauvegardé. Propriétaire : lead-luau-developer.
--
-- Règles pures : Utilities/SpotlightRules (tests/unit/Spotlight.spec). Affichage : UI/Spotlight (à relire par ui-ux).
-- - Notions du monde, évaluées à 5 Hz, seulement joueur LIBRE (HeritageBoltController.IsFree) et arrivée finie :
--   HintPad   : Réveil, aucune plaque achetée, plaque de chantier visible -> cible = Station/Pad_<id> ; fait = 1re plaque.
--   HintServe : un client attend au guichet (FrontAt > 0) sans employé -> cible = Station/Counter_Tickets ; fait = un
--               encaissement du joueur accepté (ActionResult « CounterServe »).
--   HintHire  : plaque « Embaucher Léa » (HireTickets) visible et ouverte -> cible = la plaque ; fait = Léa embauchée.
-- - Notions d'interface (HintUpgrade, HintSkill, HintCapacity) : un écran appelle SpotlightController.Request(id, bouton)
--   quand le bouton est à l'écran (Cancel s'il disparaît) ; fait = le bouton est activé. Manette : la sélection est
--   tenue sur ce bouton tant que le voile est là. Branchement par ui-ux (UpgradePanel, Ma station) : À FAIRE.
-- - « Déjà vu » : identifiant de la notion envoyé par la Remote EXISTANTE CinematicSeen (2e argument : "Finished" ou
--   "Skipped", mesure seulement), une file espacée de SEND_SPACING s (seau de la Remote : 2 jetons, 0,1 / s, partagé
--   avec l'accusé de l'arrivée : jamais deux envois rapprochés, rien avant la fin de l'arrivée). Le geste fait SEUL n'est
--   envoyé que pour les notions dont le geste ne se relit pas dans l'état (HintServe, notions d'interface) ; les
--   autres se relisent (plaques achetées, équipe) à chaque session. Une aide MONTRÉE puis rangée sans geste (fenêtre,
--   menu, cadeau du jour par-dessus) compte comme vue après SpotlightRules.SeenAfter s à l'écran (bug du créateur du
--   2026-12-11 : chez un joueur de retour, les aides revenaient après la carte « Pendant ton absence » à chaque
--   session) ; règle pure SpotlightRules.Persist.
-- - Passer : Rond MAINTENU SpotlightRules.SkipHoldSeconds (contexte d'entrée « Spotlight », Sink, actif seulement
--   pendant l'aide), Retour arrière, ou le bouton « Passer ». Une aide passée ne revient jamais.
-- - Pendant une cinématique, une fenêtre (aide du monde) ou la réparation jouée : rien.
-- - Paramètres > Aides (réglages format 4, section `assist`) : « Aides à l'écran » Non (assist.screenHints = false) =
--   aucune aide montrée (l'aide en cours se ferme ; rien n'est marqué vu). « Revoir les aides » (branché sur
--   UI/SettingsScreen.SetReplayHints) : Remote HintsReplay (sans argument), le serveur oublie le « déjà vu » des aides ;
--   les aides reprennent ici quand l'attribut CinematicsSeen n'en contient plus aucune.
-- - HintCapacity attend en plus la file pleine du téléski (attribut Player LiftQueueFull, VisitorRules.QueueFull).
--
-- API :
--   SpotlightController.Request(id, target: GuiObject): boolean   -- écran : « ce bouton est là » (notion d'interface)
--   SpotlightController.Cancel(id)                                 -- écran : le bouton n'est plus là
--   SpotlightController.Done(id)                                   -- écran : geste fait autrement (rare)
--   SpotlightController.IsShowing(): boolean
--   SpotlightController.MarkSeen(id)                               -- autre « déjà vu » (StartKitController : trouvailles),
--                                                                  -- même file espacée (seau de CinematicSeen partagé)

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
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local SpotlightRules = require(Utilities:WaitForChild("SpotlightRules"))
local World = require(Config:WaitForChild("World"))

local UI = script.Parent.Parent:WaitForChild("UI")
local Feedback = require(UI:WaitForChild("Feedback"))
local Spotlight = require(UI:WaitForChild("Spotlight"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local ATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local CATTR = ClientContract.CounterAttributes
local POLL = 0.2
local QUIET_AFTER_CINEMATIC = 10 -- s sans envoi d'aide après une cinématique (QA m3)
local SEND_SPACING = 12 -- s entre deux « déjà vu » (seau de CinematicSeen : 1 jeton / 10 s)
local HIRE_PAD = "HireTickets"
-- Notions dont le geste fait SEUL est envoyé (il ne se relit pas dans l'état répliqué).
local PERSIST_SELF: { [string]: boolean } =
	{ HintServe = true, HintUpgrade = true, HintSkill = true, HintSkillOpen = true, HintCapacity = true }

type Target = { position: Vector3?, gui: GuiObject?, keyCode: Enum.KeyCode?, letter: string? }

local player = Players.LocalPlayer

local SpotlightController = {}

local states: { [string]: SpotlightRules.State } = {}
local requests: { [string]: GuiObject } = {}
local requestDone: { [string]: boolean } = {}
local servedByHand = false
local skipHeld = false
local skipSince: number? = nil
local skipFromButton = false
local queue: { { id: string, ending: string? } } = {}
local queued: { [string]: boolean } = {}
local lastSent = -math.huge
local cinematicAt = -math.huge -- dernière fois qu'une cinématique jouait (QA m3)
local shown: string? = nil
local shownPhase: SpotlightRules.Phase? = nil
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

local function seenSet(): { [string]: true }
	return CinematicRules.DecodeSeen(player:GetAttribute(ATTR.CinematicsSeen))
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
				targets[spec.id] = { gui = object }
			end
		end
	end
	-- Les aides du monde se taisent dès qu'une fenêtre est ouverte (Refonte.IsWindowOpen) : couvert par IsFree.
	return eligible, done, targets
end

-- ===== « Déjà vu » (file espacée) =====

local function enqueue(id: string, ending: string?)
	if queued[id] then
		return
	end
	queued[id] = true
	table.insert(queue, { id = id, ending = ending })
end

local function flush()
	local now = os.clock()
	-- QA m3 : aucune aide envoyée pendant une cinématique ni QUIET_AFTER_CINEMATIC s après : le seau partagé de
	-- CinematicSeen (2 jetons) reste plein pour l'accusé « Heritage » (fin de l'accueil sans attendre 90 s).
	if CinematicController.IsPlaying() then
		cinematicAt = now
		return
	end
	if #queue == 0 or not CinematicController.IsArrivalDone() or now - cinematicAt < QUIET_AFTER_CINEMATIC then
		return
	end
	if now - lastSent < SEND_SPACING then
		return
	end
	local entry = table.remove(queue, 1)
	if entry == nil then
		return
	end
	lastSent = now
	if entry.ending then
		Net.FireServer(Network.Names.CinematicSeen, entry.id, entry.ending)
	else
		Net.FireServer(Network.Names.CinematicSeen, entry.id)
	end
end

-- ===== Affichage =====

local function setSkipContext(on: boolean)
	InputController.SetContext("Spotlight", on)
	if not on then
		skipHeld = false
		skipSince = nil
		InputController.ResetStates({ "SpotlightSkip" })
		Spotlight.SetSkipProgress(0)
	end
end

local function show(id: string, target: Target)
	local spec = SpotlightRules.Spec(id)
	if spec == nil then
		return
	end
	if spec.form == "Ui" and target.gui then
		Spotlight.ShowUi(id, target.gui, target.keyCode, target.letter)
		if InputController.GetDevice() == "Gamepad" then
			GuiService.SelectedObject = target.gui
		end
	elseif target.position then
		Spotlight.ShowWorld(id, target.position, target.keyCode, target.letter)
	else
		return
	end
	shown = id
	shownPhase = "Shown"
	setSkipContext(true)
	Feedback.Play("GuideHint")
end

local function hide()
	if shown == nil then
		return
	end
	shown = nil
	shownPhase = nil
	Spotlight.Hide()
	setSkipContext(false)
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
		end
		return
	elseif event == "Arrow" then
		if shown == id then
			shownPhase = "Arrow"
			Spotlight.Shrink()
		end
		return
	end
	-- Hidden, Succeeded, SelfDone, Skipped : l'aide quitte l'écran.
	if shown == id then
		hide()
	end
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
	hide()
	for _, spec in SpotlightRules.Notions do
		states[spec.id] = SpotlightRules.New()
		queued[spec.id] = nil
	end
	table.clear(shownAt)
	table.clear(queue)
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
	if not screenHints then
		-- « Aides à l'écran » Non : rien n'est montré ni marqué vu ; les envois déjà en file partent quand même. Les
		-- aides en cours repartent de zéro (sinon une aide « montrée » resterait invisible au retour du réglage).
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
	local skip = false
	if shown ~= nil then
		if skipFromButton then
			skip = true
		elseif skipHeld and skipSince then
			local held = now - (skipSince :: number)
			Spotlight.SetSkipProgress(held / SpotlightRules.SkipHoldSeconds)
			skip = held >= SpotlightRules.SkipHoldSeconds
		end
	end
	skipFromButton = false
	for _, spec in SpotlightRules.Notions do
		local id = spec.id
		local state = states[id]
		if seen[id] ~= nil or queued[id] then
			if state.phase ~= "Done" then
				states[id] = { phase = "Done", since = now }
				if shown == id then
					hide()
				end
			end
			continue
		end
		local input = {
			eligible = eligible[id] == true and not SpotlightRules.Blocks(states, id),
			done = done[id] == true,
			skip = skip and shown == id,
		}
		local nextState, event = SpotlightRules.Step(state, spec, now, input)
		states[id] = nextState
		onEvent(id, event, targets[id])
		-- Cible du monde qui bouge (plaque recréée) : l'aide suit.
		if shown == id and shownPhase ~= nil then
			local target = targets[id]
			if target and target.position then
				Spotlight.MoveWorld(target.position)
			end
			-- Manette : la sélection reste sur le bouton éclairé (seul le trou répond).
			if target and target.gui and InputController.GetDevice() == "Gamepad" and shownPhase == "Shown" then
				if GuiService.SelectedObject ~= target.gui then
					GuiService.SelectedObject = target.gui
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
	table.clear(queue)
	replayPending = true
	replayAt = os.clock()
	return true
end

-- Trouvailles du kit du début (StartKitController) : passent par la même file que les aides, jamais deux envois
-- rapprochés. Un identifiant inconnu du serveur est ignoré par lui (CinematicRules.IsSeenId). Rappelable : l'appelant
-- relance tant que l'attribut CinematicsSeen ne contient pas l'identifiant.
function SpotlightController.MarkSeen(id: string)
	if typeof(id) ~= "string" or id == "" then
		return
	end
	for _, entry in queue do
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
		skipFromButton = true
	end)
	local action = InputController.GetAction("SpotlightSkip")
	if action then
		action.Pressed:Connect(function()
			if InputController.GetDevice() == "Gamepad" then
				skipHeld = true
				skipSince = os.clock()
			else
				skipFromButton = true -- Retour arrière : passer d'un appui
			end
		end)
		action.Released:Connect(function()
			skipHeld = false
			skipSince = nil
			Spotlight.SetSkipProgress(0)
		end)
	else
		warn("[Spotlight] Action SpotlightSkip absente (Config/InputActions)")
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
