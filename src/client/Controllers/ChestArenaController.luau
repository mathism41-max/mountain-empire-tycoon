--!strict
-- ChestArenaController : met en scène l'ouverture d'un coffre (ou d'un lot) dans l'arène 3D « grotte de glace » cachée hors de la carte (DEC-133), selon DEC-188 et DEC-189 (storyboard accepté du 2026-12-15, croquis du 2026-12-16) : l'image se resserre, ligne de glace, le coffre tombe, tremble, puis « la montée » : les parois de la grotte prennent la couleur de chaque palier jusqu'à la rareté gagnée (tirée par le SERVEUR), le compteur « 1 sur X » grimpe ; A courte (Commun, Rare, Épique), B avec fausse fin (Légendaire, Mythique), C : la grotte se brise, sommet au-dessus des nuages, le joueur choisit une porte (Divin, Limited) ; le couvercle (ou la porte) s'ouvre, l'objet monte, seul, grand, au centre, et tourne. Caméra et contrôles toujours rendus. Propriétaire : lead-luau-developer.
-- Contrat : Types/ChestArena ; valeurs : Config/ChestArena ; règles pures : Utilities/ChestArenaRules (testées par
-- tests/unit/ChestArena.spec) ; scène : client/ChestArena/ArenaScene ; particules : ArenaFx ; sons : ArenaAudio ;
-- écran (noir, compteur, fissures, portes, faux bug) : ArenaOverlay ; éclairage : ArenaLight ; brillance du coffre :
-- ChestAura. Coffre posé = peau du coffre ACHETÉ (DEC-160 point 6), gardée toute l'ouverture.
--
-- Règles :
-- - Mise en scène SEULEMENT : le résultat arrive déjà tiré (Remote ChestResult -> ChestController -> UI/ChestOpening ->
--   ici). La montée ne dépasse jamais la rareté gagnée ; la porte choisie ne change rien à l'objet. Aucune intention
--   envoyée au serveur.
-- - Même début pour toutes les raretés (chute, tension, tremblements) ; durées de la chute à l'objet (DEC-188) : 4 / 5 /
--   7 / 12 / 20 / 40 / 40 s (Config.Durations).
-- - Une ouverture (ou un lot) à la fois. Skip() (« Passer », Rond) : possible dès Config.Skip.availableAt (1,5 s), SAUF
--   pendant le faux bug ; fondu au noir puis la fin seule ; pendant la révélation : coffre suivant du lot (après ses
--   1,2 s de lecture), ou Close() pour le dernier (ChestArenaRules.SkipAction).
-- - Lot, « Ouverture rapide », « Cinématiques courtes » : version enchaînée (objet à 2,5 s, lisible 1,2 s, Chain).
-- - Faux bug (image figée, son coupé, noir, puis l'objet) : seulement pour un coffre GRATUIT marqué par le serveur
--   (ArenaRequest.free) et si Config.FakeBug.enabled ; coupé aujourd'hui (le résultat du serveur ne porte pas cette
--   information). Studio : MET_DebugArena « :bug ».
-- - Portes (séquence C) : manette d'abord (croix gauche / droite, Croix), clavier (gauche / droite, A / Q / D, 1 2 3,
--   E), tactile et souris (zones de ArenaOverlay) ; sans choix en Config.Doors.autoSeconds s, une porte s'ouvre seule.
--   Contexte d'entrée MET_ChestArenaDoors (Input Action System, D6), actif seulement pendant le choix.
-- - Accessibilité : « Réduire les mouvements » (caméra fixe par plan, changements derrière un fondu au noir, ni
--   secousse ni à-coup, ni neige soufflée) ; « Réduire les flashs » (couleurs en fondus lents, jamais de blanc, bandes
--   du faux bug sombres) ; effets visuels Réduits / Désactivés ; cinématiques désactivées (comme « Passer » dès le
--   départ) ; vibrations par UI/Feedback (manette seulement, réglages).
-- - Pendant la scène : caméra Scriptable, contrôles coupés (ControlModule s'il existe ; sinon le gel suffit), invites
--   coupées (PromptGate), gel propre à l'arène (BuildController.SetPaused("ChestArena")), HUD caché (UiHider) ; tout est
--   RENDU à la fin, en cas d'erreur (pcall à chaque image) et au plus tard RevealHoldMax s après la révélation. Le
--   sommet (séquence C) est construit sous le noir d'entrée et DÉTRUIT à la fin (ArenaScene.Hide).
--
-- API publique (pour l'ui-ux, UI/ChestOpening) :
--   ChestArenaController.Play(request, options?): PlayHandle?         -- un coffre ; nil si refusé
--   ChestArenaController.PlayBatch(requests, options?): PlayHandle?   -- lot : on reste dans la grotte
--     PlayHandle : { Revealed: Signal<()> (dernier coffre), ChestRevealed: Signal<number> (n° du coffre montré),
--                    Finished: Signal<ArenaOutcome>, PhaseChanged: Signal<ArenaPhase>, Await: () -> ArenaOutcome }
--   ChestArenaController.Skip()  ChestArenaController.Close()  ChestArenaController.OpenNow() (sans effet)
--   ChestArenaController.IsPlaying()  IsRevealed()  EnsureReleased()  Preload()  GetDebug()
--   Signaux : PhaseChanged (ArenaPhase), Cue (ArenaCue), Revealed (), Finished (ArenaOutcome)
--
-- Studio (MET_Debug client) : attribut LOCAL « MET_DebugArena » du joueur (Config.DebugAttribute) :
--   game.Players.LocalPlayer:SetAttribute("MET_DebugArena", "Legendary")   -- barre de commande, vue Client
--   Raretés : Common, Rare, Epic, Legendary, Mythic, Divine, Limited.
--   "<Rareté>[:reduced][:fast][:short][:off][:noflash][:hold][:bug][:free][:obsidian][:kind=Pine][:ice=Epic]
--   [:tier=3][:oneIn=1234][:variant=Frost|DiamondFrost][:chest=Limited]", "Lot" (3 coffres au hasard), "Lot=Common,Epic,Limited", "All" (les 7
--   raretés à la suite ; « variant » n'ajoute la mention de version qu'avec un « oneIn » plus grand que l'objet), "Chests" (les 7 peaux), "Skip", "Close". Ce qui suit « # » est ignoré ("Epic#2").

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local Catalog = require(Config:WaitForChild("Catalog"))
local ChestArena = require(Config:WaitForChild("ChestArena"))
local Features = require(Config:WaitForChild("Features"))
local InputActions = require(Config:WaitForChild("InputActions"))
local ChestArenaRules = require(Utilities:WaitForChild("ChestArenaRules"))
local ChestStoryRules = require(Utilities:WaitForChild("ChestStoryRules"))
local CinematicRules = require(Utilities:WaitForChild("CinematicRules"))
local Signal = require(Utilities:WaitForChild("Signal"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("ChestArena"))

local Client = script.Parent.Parent
local ArenaFolder = Client:WaitForChild("ChestArena")
local ArenaAudio = require(ArenaFolder:WaitForChild("ArenaAudio"))
local ArenaFx = require(ArenaFolder:WaitForChild("ArenaFx"))
local ArenaLight = require(ArenaFolder:WaitForChild("ArenaLight"))
local ArenaOverlay = require(ArenaFolder:WaitForChild("ArenaOverlay"))
local ArenaScene = require(ArenaFolder:WaitForChild("ArenaScene"))
local ArenaStory = require(ArenaFolder:WaitForChild("ArenaStory"))
local ChestAura = require(ArenaFolder:WaitForChild("ChestAura"))
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(Client:WaitForChild("UI"):WaitForChild("Strings"))

local InputController = require(script.Parent:WaitForChild("InputController"))
local PromptGate = require(script.Parent:WaitForChild("PromptGate"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type ArenaRequest = Types.ArenaRequest
type ArenaOptions = Types.ArenaOptions
type ArenaOutcome = Types.ArenaOutcome
type ArenaPhase = Types.ArenaPhase
type ArenaLook = Types.ArenaLook
type Timeline = Types.Timeline
type Scene = ArenaScene.Scene
type Summit = ArenaScene.Summit
type ChestRig = ArenaScene.ChestRig
type Fx = ArenaFx.Fx
type TimedEvent = ChestArenaRules.TimedEvent

export type PlayHandle = {
	Revealed: Signal.Signal<()>,
	ChestRevealed: Signal.Signal<number>,
	Finished: Signal.Signal<ArenaOutcome>,
	PhaseChanged: Signal.Signal<ArenaPhase>,
	Await: () -> ArenaOutcome,
}

type Resolved = {
	reduced: boolean,
	reduceFlashes: boolean,
	effects: number,
	fast: boolean,
	short: boolean,
	off: boolean,
	holdAtReveal: boolean,
	transition: boolean,
	low: boolean,
	forceBug: boolean,
	story: boolean, -- scénarios Mythique et Divin du 18/12 (Features.ChestStories)
}

type Saved = {
	cameraType: Enum.CameraType,
	subject: Instance?,
	cframe: CFrame,
	fov: number,
	controls: any, -- ControlModule du PlayerModule de Roblox (module du moteur sans type exporté)
	paused: boolean,
	hud: any, -- UiHider.State (module chargé sans attente : type non importé)
}

type Stage = "In" | "Scene" | "Out" | "OutFade"

-- Un coffre du lot, préparé.
type ChestPlan = {
	request: ArenaRequest,
	rarity: string,
	chestRarity: string,
	look: ArenaLook,
	color: Color3,
	seed: number,
	bug: boolean, -- faux bug (coffre gratuit marqué par le serveur, ou essai Studio)
	autoDoor: number, -- porte qui s'ouvre seule (séquence C)
}

type Playback = {
	queue: { ArenaRequest },
	index: number,
	opts: Resolved,
	plan: ChestPlan,
	timeline: Timeline,
	story: ChestStoryRules.Story,
	counter: ChestArenaRules.CounterValues,
	events: { TimedEvent },
	cursor: number,
	scene: Scene?,
	fx: Fx?,
	chest: ChestRig?,
	chestView: CFrame, -- CameraChest adaptée à la taille du coffre posé (ChestArenaRules.ChestView)
	prevChest: ChestRig?,
	summit: Summit?,
	stage: Stage,
	stageAt: number,
	sceneAt: number,
	t: number,
	lastT: number,
	phase: ArenaPhase?,
	skipRequested: boolean,
	skipAt: number?, -- début du fondu de « Passer »
	skipped: boolean,
	skipFromBlack: boolean, -- « Passer » avant la grotte : le noir s'ouvre en fondu
	revealed: boolean,
	revealedAt: number,
	anyRevealed: boolean,
	shown: number,
	fxClock: number,
	burstSoundOk: boolean,
	heroShown: boolean,
	colorKey: string,
	chestKey: string,
	lastColorAt: number,
	lastTickAt: number,
	tracksFor: string?, -- rareté pour laquelle `tracks` a été décidé (une fois par coffre, jamais un mélange)
	tracks: boolean,
	counterText: string,
	popAt: number,
	door: number, -- porte sélectionnée (1..n)
	doorPicked: number?, -- porte ouverte (choix du joueur ou automatique)
	pushFrom: CFrame?, -- caméra au moment où l'objet sort (début du plan de l'objet)
	lightBase: { [Light]: number },
	ambientBase: { [Light]: number },
	swapFrom: CFrame?,
	swapFov: number,
	pose: ChestArenaRules.Pose,
	shakes: { { at: number, duration: number, amplitude: number, oscillations: number } },
	fovKicks: { { at: number, amount: number, duration: number } },
	saved: Saved?,
	finishedSignal: Signal.Signal<ArenaOutcome>,
	revealedSignal: Signal.Signal<()>,
	chestSignal: Signal.Signal<number>,
	phaseSignal: Signal.Signal<ArenaPhase>,
	outcome: ArenaOutcome?,
}

local RENDER_STEP = "MET_ChestArena"
local CYCLE_GAP = 0.1 -- teintes animées (Divin, Limited) : 10 fois par seconde
local MAX_BATCH = 10
local SPIN_SECONDS = 7 -- l'objet montré fait un tour en 7 s
local DOOR_CONTEXT = "MET_ChestArenaDoors"
local DOOR_PRIORITY = 3000 -- au-dessus de tous les contextes du jeu (Config/InputActions), Sink
local INF = math.huge
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local SKY_IN_CRACKS = Color3.fromHex("8FC4FF") -- scénario Divin : le ciel se voit dans les fissures

local ChestArenaController = {}

ChestArenaController.PhaseChanged = Signal.new() :: Signal.Signal<ArenaPhase>
ChestArenaController.Cue = Signal.new() :: Signal.Signal<Types.ArenaCue>
ChestArenaController.Revealed = Signal.new() :: Signal.Signal<()>
ChestArenaController.Finished = Signal.new() :: Signal.Signal<ArenaOutcome>

local player = Players.LocalPlayer
local current: Playback? = nil
-- Décalage du son de l'objet après le couvercle (écoute du 17/12).
local BURST_AFTER_LID = 0.2
-- Glace qui se fend après l'aspiration ; durée du souffle retenu (fichier MET_Chest_Hold, 1,2 s).
local ICE_AFTER_WHOOSH = 0.3
local HOLD_SOUND_SECONDS = 1.2
local bound = false
local R = ChestArenaRules

-- ===== Réglages =====

local function robloxReducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function resolve(options: ArenaOptions?): Resolved
	local o: ArenaOptions = if typeof(options) == "table" then options else {}
	local settings = if SettingsController.IsLoaded() then SettingsController.Get() else nil
	local comfort = if settings then settings.comfort else nil
	local function flag(value: unknown, fallback: boolean): boolean
		return if typeof(value) == "boolean" then value else fallback
	end
	local rawEffects: unknown = o.visualEffects
	return {
		reduced = flag(o.reducedMotion, CinematicRules.IsReduced(robloxReducedMotion(), settings)),
		reduceFlashes = flag(o.reduceFlashes, comfort ~= nil and comfort.reduceFlashes == true),
		effects = if typeof(rawEffects) == "number" then rawEffects else (if comfort then comfort.visualEffects else 0),
		fast = flag(o.fast, settings ~= nil and settings.chests ~= nil and settings.chests.fastOpen == true),
		short = flag(o.short, settings ~= nil and settings.cinematics == 1),
		off = flag(o.cinematicsOff, settings ~= nil and settings.cinematics == 2),
		holdAtReveal = o.holdAtReveal ~= false,
		transition = o.transition ~= false,
		low = flag(o.lowQuality, settings ~= nil and settings.perf == true),
		forceBug = o.forceBug == true and RunService:IsStudio(), -- essai Studio seulement (MET_DebugArena « :bug »)
		story = Features.ChestStories or (o.story == true and RunService:IsStudio()), -- « :story » : essai Studio
	}
end

-- ===== Repères, sons, vibrations =====

local function cue(p: Playback, name: string)
	ChestArenaController.Cue:Fire({ name = name, rarity = p.plan.rarity :: any })
end

local function haptic(key: string, strength: number?)
	local pulses = ChestArena.Haptics[key]
	if pulses then
		pcall(Feedback.PlayPulses, pulses, strength)
	end
end

-- Rampe recalée sur la durée réelle du plan (Config.HapticRamps) ; repli : la rampe fixe de Haptics.
local function hapticRamp(key: string, seconds: number)
	local pulses = R.HapticRamp(key, seconds)
	if #pulses == 0 then
		haptic(key)
		return
	end
	pcall(Feedback.PlayPulses, pulses, nil)
end

-- ===== Caméra, contrôles, invites =====

local controlWarned = false

local function controlModule(): any
	local ok, result = pcall(function(): any
		local scripts = player:FindFirstChildOfClass("PlayerScripts")
		if scripts == nil then
			return nil
		end
		local named = scripts:FindFirstChild("PlayerModule")
		local candidates: { Instance } = if named then { named } else scripts:GetChildren()
		for _, module in candidates do
			if
				module:IsA("ModuleScript")
				and string.find(string.lower(module.Name), "playermodule", 1, true) ~= nil
			then
				local loaded, api = pcall(require, module)
				if loaded and typeof(api) == "table" and typeof((api :: any).GetControls) == "function" then
					return (api :: any):GetControls()
				end
			end
		end
		return nil
	end)
	local controls = if ok then result else nil
	if controls == nil and not controlWarned and RunService:IsStudio() then
		-- Pas de PlayerModule (contrôles du moteur) : rien d'anormal, le gel coupe les déplacements (vérifié ci-dessous).
		controlWarned = true
		print(
			"[ChestArena] pas de PlayerModule : déplacements coupés par le gel (marche et saut à 0, skis en pause)"
		)
	end
	return controls
end

-- Déplacements réellement coupés ? (gel posé, marche et saut à 0) ; écrit dans GetDebug et signalé s'il manque.
local frozenCheck: { [string]: any } = {}

local function checkFrozen()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local paused = false
	pcall(function()
		local BuildController = require(script.Parent:WaitForChild("BuildController")) :: any
		paused = BuildController.IsPaused() == true
	end)
	frozenCheck = {
		paused = paused,
		walkSpeed = if humanoid then humanoid.WalkSpeed else nil,
		jump = if humanoid then (if humanoid.UseJumpPower then humanoid.JumpPower else humanoid.JumpHeight) else nil,
	}
	if humanoid and (not paused or humanoid.WalkSpeed > 0) then
		warn(`[ChestArena] déplacements NON coupés : gel {paused}, marche {humanoid.WalkSpeed}`)
	end
end

-- Masquage du HUD (Cinematic/Heritage/UiHider), chargé sans attente : absent, le HUD reste et rien ne bloque.
local hiderModule: any = nil
local hiderTried = false

local function hider(): any
	if not hiderTried then
		hiderTried = true
		local ok, result = pcall(function(): any
			local folder = Client:FindFirstChild("Cinematic")
			local heritage = if folder then folder:FindFirstChild("Heritage") else nil
			local module = if heritage then heritage:FindFirstChild("UiHider") else nil
			return if module and module:IsA("ModuleScript") then require(module) else nil
		end)
		if ok then
			hiderModule = result
		else
			warn(`[ChestArena] masquage du HUD indisponible : {result}`)
		end
	end
	return hiderModule
end

-- Écrans gardés allumés : ceux de l'arène (Config) + ceux de l'interface des coffres (ArenaKeep, ui-ux), relus à chaque
-- scène (un écran ajouté par l'ui-ux est pris sans toucher à ce fichier).
local function hudKeep(): { string }
	local keep = table.clone(ChestArena.HudKeep)
	pcall(function()
		local ui = Client:FindFirstChild("UI")
		local module = if ui then ui:FindFirstChild("ChestOpeningRules") else nil
		if module and module:IsA("ModuleScript") then
			local rules = require(module) :: any
			if typeof(rules.ArenaKeep) == "table" then
				for _, name in rules.ArenaKeep do
					if typeof(name) == "string" and not table.find(keep, name) then
						table.insert(keep, name)
					end
				end
			end
		end
	end)
	return keep
end

local function hideHud(): any
	local module = hider()
	if module == nil then
		return nil
	end
	local ok, state = pcall(module.Begin, hudKeep())
	if not ok then
		warn(`[ChestArena] HUD non masqué : {state}`)
		return nil
	end
	return state
end

local function showHud(state: any)
	local module = hider()
	if state == nil or module == nil then
		return
	end
	local ok, err = pcall(module.End, state)
	if not ok then
		warn(`[ChestArena] HUD non rendu : {err}`)
	end
end

local PAUSE_REASON = "ChestArena"

local function setPaused(paused: boolean)
	local ok, err = pcall(function()
		local BuildController = require(script.Parent:WaitForChild("BuildController")) :: any
		BuildController.SetPaused(PAUSE_REASON, paused)
	end)
	if not ok then
		warn(`[ChestArena] gel {if paused then "posé" else "levé"} : {err}`)
	end
end

local function takeOver(p: Playback, camera: Camera)
	setPaused(true)
	local controls = controlModule()
	p.saved = {
		cameraType = camera.CameraType,
		subject = camera.CameraSubject,
		cframe = camera.CFrame,
		fov = camera.FieldOfView,
		controls = controls,
		paused = true,
		hud = hideHud(),
	}
	camera.CameraType = Enum.CameraType.Scriptable
	if controls then
		pcall(function()
			controls:Disable()
		end)
	end
	PromptGate.Set(PAUSE_REASON, true)
	checkFrozen()
end

-- ===== Choix d'une porte : entrées (Input Action System, D6) =====

local doorContext: InputContext? = nil
local doorTried = false
local onDoorInput: (kind: string) -> () = function(_kind: string) end

local DOOR_BINDINGS: { [string]: { string } } = {
	Left = { "DPadLeft", "Left", "A", "Q" },
	Right = { "DPadRight", "Right", "D" },
	Pick = { "ButtonA", "E" },
	One = { "One", "KeypadOne" },
	Two = { "Two", "KeypadTwo" },
	Three = { "Three", "KeypadThree" },
}

local function buildDoorInput()
	if doorTried then
		return
	end
	doorTried = true
	local ok, err = pcall(function()
		local context = Instance.new("InputContext")
		context.Name = DOOR_CONTEXT
		context.Priority = DOOR_PRIORITY
		context.Sink = true
		context.Enabled = false
		for name, keys in DOOR_BINDINGS do
			local action = Instance.new("InputAction")
			action.Name = `Door{name}`
			action.Type = Enum.InputActionType.Bool
			for index, keyName in keys do
				local made = pcall(function()
					local binding = Instance.new("InputBinding")
					binding.Name = `{name}_{index}`
					binding.KeyCode = (Enum.KeyCode :: any)[keyName] -- `any` : énumération indexée par son nom
					binding.Parent = action
				end)
				if not made then
					warn(`[ChestArena] portes : touche {keyName} non liée`)
				end
			end
			action.Parent = context
			action.Pressed:Connect(function()
				onDoorInput(name)
			end)
		end
		context.Parent = ReplicatedStorage:FindFirstChild(InputActions.FolderName) or script
		doorContext = context
	end)
	if not ok then
		warn(`[ChestArena] contexte des portes non créé : {err} (tactile et souris seulement)`)
	end
end

local function setDoorInput(on: boolean)
	if on then
		buildDoorInput()
	end
	local context = doorContext
	if context and context.Enabled ~= on then
		context.Enabled = on
	end
end

local function doorHint(): string
	local texts = ChestArena.Texts
	local ok, device = pcall(InputController.GetDevice)
	if ok and device == "Gamepad" then
		return texts.DoorHintPad
	elseif ok and device == "Touch" then
		return texts.DoorHintTouch
	end
	return texts.DoorHintKeys
end

local function giveBack(p: Playback)
	local saved = p.saved
	p.saved = nil
	setDoorInput(false)
	pcall(ArenaAudio.StopAll)
	local scene = p.scene
	local fx = p.fx
	if scene then
		if fx then
			pcall(ArenaFx.Reset, fx, scene)
		end
		pcall(ChestAura.OffAll)
		-- Lumières rendues à leur intensité (paliers, souffles retenus, fausse fin).
		for light, base in p.lightBase do
			pcall(function()
				light.Brightness = base
			end)
		end
		for light, base in p.ambientBase do
			pcall(function()
				light.Brightness = base
			end)
		end
		pcall(ArenaScene.Hide, scene) -- parois rendues, sommet détruit
		p.summit = nil
	end
	local lightOk, lightErr = pcall(ArenaLight.End)
	if not lightOk then
		warn(`[ChestArena] éclairage non rendu : {lightErr}`)
	end
	if saved == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera then
		pcall(function()
			local subject = saved.subject
			if subject == nil or subject.Parent == nil then
				local character = player.Character
				subject = if character then character:FindFirstChildOfClass("Humanoid") else nil
			end
			camera.CameraSubject = subject
			camera.CameraType = if saved.cameraType == Enum.CameraType.Scriptable
				then Enum.CameraType.Custom
				else saved.cameraType
			camera.FieldOfView = saved.fov
		end)
	end
	local controls = saved.controls
	if controls then
		pcall(function()
			controls:Enable()
		end)
	end
	pcall(PromptGate.Set, PAUSE_REASON, false)
	if saved.paused then
		setPaused(false)
	end
	showHud(saved.hud)
end

-- ===== Fin =====

local stopRender: () -> ()

local function finish(p: Playback, err: string?)
	if p.outcome ~= nil then
		return
	end
	giveBack(p)
	local outcome: ArenaOutcome = { revealed = p.anyRevealed, skipped = p.skipped, error = err, count = p.shown }
	p.outcome = outcome
	if err then
		warn(`[ChestArena] {err}`)
	end
	p.finishedSignal:Fire(outcome)
	ChestArenaController.Finished:Fire(outcome)
end

local function abort(p: Playback, err: string)
	finish(p, err)
	ArenaOverlay.Hide()
	if current == p then
		current = nil
	end
	stopRender()
end

local function firePhase(p: Playback, phase: ArenaPhase)
	local ok, err = pcall(function()
		p.phaseSignal:Fire(phase)
	end)
	if not ok then
		warn(`[ChestArena] PhaseChanged (ouverture) : {err}`)
	end
	ChestArenaController.PhaseChanged:Fire(phase)
end

local function beginOut(p: Playback)
	if p.stage == "Out" or p.stage == "OutFade" then
		return
	end
	p.stage = "Out"
	p.stageAt = os.clock()
	pcall(ArenaAudio.StopAll)
	firePhase(p, "Exit")
end

-- ===== Préparation d'un coffre =====

local function newSeed(): number
	return math.floor((os.clock() * 1e6) % 2_147_483_647)
end

local function validItem(item: unknown): boolean
	return typeof(item) == "table" and R.IsRarity((item :: any).rarity)
end

local function preparePlan(request: ArenaRequest, opts: Resolved): ChestPlan
	local rarity = request.winner.rarity
	local chestRarity = R.ChestRarity(request)
	local rawSeed: unknown = request.seed
	local seed = if typeof(rawSeed) == "number" and rawSeed == rawSeed then math.floor(rawSeed) else newSeed()
	return {
		request = request,
		rarity = rarity,
		chestRarity = chestRarity,
		look = R.Look(request, chestRarity),
		color = ChestArena.RarityGlow[rarity] or ChestArena.RarityGlow.Common,
		seed = seed,
		bug = R.ShouldBug(request, seed, opts.forceBug),
		autoDoor = R.AutoDoor(seed, ChestArena.Doors.count),
	}
end

local function timelineFor(p: Playback, rarity: string, first: boolean): Timeline
	local o = p.opts
	if #p.queue > 1 or o.fast or o.short then
		return R.ChainTimeline(rarity, first)
	end
	if p.plan.bug then
		return R.BugTimeline(rarity)
	end
	return R.Timeline(rarity)
end

-- Déroulé courant : repères, compteur, curseur.
local function useTimeline(p: Playback, timeline: Timeline)
	p.timeline = timeline
	p.story = ChestStoryRules.Of(timeline, p.opts.story)
	p.counter = R.CounterValues(timeline, p.plan.request)
	p.events = R.Events(timeline)
	p.cursor = 1
	p.lastT = -1e-6
	p.phase = nil
	p.revealed = false
	p.heroShown = false
	p.colorKey = ""
	p.chestKey = ""
	p.counterText = ""
	p.popAt = -INF
	p.door = math.ceil(ChestArena.Doors.count / 2)
	p.doorPicked = nil
	p.pushFrom = nil
	table.clear(p.shakes)
	table.clear(p.fovKicks)
	p.burstSoundOk = false
end

-- ===== Mise en place (sous l'écran noir) =====

-- CameraChest cadrée sur le coffre posé (ChestArenaRules.ChestView : coffre entier, format de la fenêtre).
local function chestViewFor(scene: Scene, chest: ChestRig): CFrame
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(16, 9)
	local aspect = if size.Y > 0 then size.X / size.Y else nil
	return R.ChestView(scene.markers.CameraChest, scene.markers.ChestSpot, chest.metrics, aspect)
end

-- Sommet de la séquence C : construit sous le noir (aucun à-coup au moment où la grotte se brise), portes sous la neige.
local function prepareSummit(p: Playback, scene: Scene)
	if p.timeline.sequence ~= "C" or p.timeline.mode ~= "Full" then
		return
	end
	local summit = ArenaScene.Summit(scene, p.story == "Divine")
	p.summit = summit
	for _, door in summit.doors do
		ArenaScene.PoseDoor(door, 0, 0, 0, ChestArena.Neutral, 0, 0)
	end
	summit.clouds.Enabled = false
end

local function setup(p: Playback)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		error("caméra absente")
	end
	local scene = ArenaScene.Get()
	p.scene = scene
	local fx = ArenaFx.Get(scene)
	p.fx = fx
	ArenaFx.Reset(fx, scene)
	ArenaFx.MoveTo(fx, scene.markers.ChestSpot)
	ArenaScene.SetLook(scene, p.plan.look)
	ArenaScene.SetRarityColor(scene, ChestArena.Neutral)
	ArenaScene.SetLowQuality(scene, p.opts.low)
	local chest = ArenaScene.Chest(scene, p.plan.chestRarity)
	p.chest = chest
	p.chestView = chestViewFor(scene, chest)
	ArenaScene.ChestFinish(chest, "Common")
	ArenaScene.LightChest(chest, nil, 0)
	ChestAura.Off(chest)
	-- Sons de l'objet du lot préchauffés dès maintenant : départ net, sans clic.
	local rarities: { string } = {}
	for _, request in p.queue do
		local rarity = request.winner.rarity
		if not table.find(rarities, rarity) then
			table.insert(rarities, rarity)
		end
	end
	pcall(ArenaAudio.PrepareBurst, rarities)
	pcall(ArenaAudio.PrepareTracks, rarities)
	local dustOn = p.opts.effects ~= 2 and not p.opts.reduced
	for _, e in scene.dust do
		e.Rate = if p.opts.low then ChestArena.Particles.dustRate / 2 else ChestArena.Particles.dustRate
		e.Enabled = dustOn
	end
	scene.flash.Brightness = 0
	scene.flash.Range = 14
	scene.winnerLight.Brightness = 0
	table.clear(p.lightBase)
	for _, light in scene.rarityLights do
		p.lightBase[light] = light.Brightness
	end
	table.clear(p.ambientBase)
	for _, light in scene.ambientLights do
		p.ambientBase[light] = light.Brightness
	end
	prepareSummit(p, scene)
	ArenaStory.Reset(scene)
	ArenaStory.Prepare(scene, p.summit, p.story)
	takeOver(p, camera)
	ArenaScene.Show(scene, camera)
	ArenaLight.Begin(p.opts.low)
end

-- ===== « Passer » =====

local function switchToSkip(p: Playback, now: number)
	p.skipped = true
	p.skipAt = nil
	pcall(ArenaAudio.StopAll)
	setDoorInput(false)
	local scene = p.scene
	local fx = p.fx
	if scene and fx then
		ArenaFx.Reset(fx, scene)
		ArenaStory.Reset(scene)
		ArenaFx.MoveTo(fx, scene.markers.ChestSpot)
		-- La fin seule se joue dans la grotte : retour à son éclairage, sommet rangé.
		pcall(ArenaLight.SetSky, false)
		local summit = p.summit
		if summit then
			summit.clouds.Enabled = false
		end
		ArenaScene.HideHero(scene)
	end
	useTimeline(p, R.SkipTimeline(p.plan.rarity))
	p.sceneAt = now
end

-- ===== Rendu =====

local function ease(name: string, x: number): number
	return R.Ease(name, x)
end

local window = R.Window

local function addShake(p: Playback, t: number, duration: number, amplitude: number, oscillations: number)
	if not p.opts.reduced and amplitude > 0 then
		table.insert(p.shakes, { at = t, duration = duration, amplitude = amplitude, oscillations = oscillations })
	end
end

local function addKick(p: Playback, t: number, amount: number, duration: number)
	if not p.opts.reduced and amount ~= 0 then
		table.insert(p.fovKicks, { at = t, amount = amount, duration = duration })
	end
end

local function orbitAround(cf: CFrame, pivot: Vector3, degrees: number): CFrame
	if degrees == 0 then
		return cf
	end
	return CFrame.new(pivot) * CFrame.Angles(0, math.rad(degrees), 0) * CFrame.new(-pivot) * cf
end

-- Le coffre est-il au sommet (séquence C, après le changement de monde) ?
local function onSummit(p: Playback, t: number): boolean
	return p.summit ~= nil and t >= p.timeline.summitAt
end

local function pickedDoor(p: Playback): ArenaScene.Door?
	local summit = p.summit
	if summit == nil then
		return nil
	end
	return summit.doors[p.doorPicked or p.door]
end

-- Départ et arrivée de l'objet : du coffre ouvert (A, B) ou de la porte choisie (C), jusqu'au point de présentation.
local function itemPath(p: Playback, scene: Scene): (Vector3, Vector3, Vector3)
	local chest = p.chest :: ChestRig
	local door = pickedDoor(p)
	if door and p.timeline.sequence == "C" and p.timeline.mode == "Full" then
		local center = ArenaScene.DoorCenter(door).Position
		local summit = p.summit :: Summit
		local toward = summit.spot:PointToWorldSpace(ChestArena.Summit.camDoors)
		if p.story == "Divine" then
			toward = Vector3.new(center.X, toward.Y, toward.Z) -- bien en face de la porte choisie
		end
		return center + Vector3.new(0, 0, 0.5), center + Vector3.new(0, 0.2, -4), toward
	end
	local spot: CFrame = scene.markers.ChestSpot
	local marker = scene.markers[ChestArena.Assets.HeroMarker]
	local toward = if marker then marker.Position else scene.markers.CameraZoom.Position
	return spot:PointToWorldSpace(chest.burst), R.HeroPoint(spot, chest.metrics), toward
end

local function itemPoint(p: Playback, scene: Scene, t: number): (Vector3, Vector3, Vector3)
	local from, hero, toward = itemPath(p, scene)
	return from:Lerp(hero, R.RiseAt(p.timeline, t)), hero, toward
end

-- Cadrage de l'objet montré (au point de présentation) : œil devant lui, légère contre-plongée.
local function heroFrame(p: Playback, scene: Scene): (CFrame, Vector3)
	local c = ChestArena.Camera
	local _, hero, toward = itemPath(p, scene)
	local eye = R.HeroEye(hero, toward, c.heroDistance, c.heroBelow)
	return R.RevealFrame(eye, hero, c.heroFov), hero
end

-- Caméra du sommet (séquence C) avant l'ouverture : plan large, approche, portes, poussée vers la porte choisie.
local function summitCamera(p: Playback, t: number): (CFrame, number)
	local summit = p.summit :: Summit
	local spec = ChestArena.Summit
	local tl = p.timeline
	local spot = summit.spot
	local doorAim = spot.Position + Vector3.new(0, spec.doorSize.Y * 0.5, spec.doorDepth)
	local chestAim = spot.Position + Vector3.new(0, spec.lookUp, 0)
	local wide = spot:PointToWorldSpace(spec.camWide)
	local near = spot:PointToWorldSpace(spec.camNear)
	local doorsEye = spot:PointToWorldSpace(spec.camDoors)
	if p.opts.reduced then
		if t < tl.doorsAt then
			return CFrame.lookAt(near, chestAim), spec.fov
		end
		return CFrame.lookAt(doorsEye, doorAim), spec.fov
	end
	if t < tl.doorsAt then
		local k = ease("InOutSine", window(t, tl.summitAt, tl.doorsAt))
		local bob = 0.15 * math.sin(2 * math.pi * t / 5)
		return CFrame.lookAt(wide:Lerp(near, k) + Vector3.new(0, bob, 0), chestAim), spec.fov
	end
	local k = ease("InOutSine", window(t, tl.doorsAt, tl.doorsAt + spec.doorRise + 0.4))
	local eye = near:Lerp(doorsEye, k)
	local aim = chestAim:Lerp(doorAim, k)
	local door = pickedDoor(p)
	if door and p.doorPicked and t >= tl.doorPick then
		local center = ArenaScene.DoorCenter(door).Position
		local u = ease("InOutSine", window(t, tl.doorPick, tl.doorPick + ChestArena.Doors.pickPush))
		-- Caméra bien en face de la porte choisie (Play du 16/12 : à 70 %, l'objet sortait contre le montant).
		eye = eye:Lerp(Vector3.new(center.X, eye.Y, eye.Z), u)
		aim = aim:Lerp(center, u)
	end
	return CFrame.lookAt(eye, aim), spec.fov
end

-- Caméra de la grotte avant l'ouverture : coffre, recul pendant la montée (les parois se voient), poussée finale.
local function caveCamera(p: Playback, scene: Scene, t: number): (CFrame, number)
	local m = scene.markers
	local c = ChestArena.Camera
	local f = scene.fov
	local tl = p.timeline
	local tr = tl.trunk
	local start: CFrame = m.CameraStart
	local chestView: CFrame = p.chestView
	if p.opts.reduced then
		return chestView, c.approachFov
	end
	if tr.swap > 0 and t < tr.impact then
		local from = p.swapFrom or chestView
		local k = ease("InOutSine", window(t, 0, tr.impact))
		return from:Lerp(chestView, k), p.swapFov + (c.approachFov - p.swapFov) * k
	end
	if t < tl.tensionEnd then
		local k = ease("InOutSine", window(t, tr.dropStart, tl.tensionEnd))
		local a = ease("InOutSine", window(t, tr.impact, tl.tensionEnd))
		return start:Lerp(chestView, k), f.Start + (c.approachFov - f.Start) * a
	end
	-- Montée : la caméra recule (fausse fin : elle se fige), puis revient sur le coffre jusqu'à l'ouverture.
	local pullEnd = if tl.falseEnd < INF then tl.falseEnd else tl.climbEnd
	local k = ease("Smooth", window(math.min(t, pullEnd), tl.tensionEnd, math.max(pullEnd, tl.tensionEnd + 0.4)))
	local pull = c.climbPull * k
	local pulled = orbitAround(chestView:Lerp(start, pull), m.ChestSpot.Position, c.orbitDeg * math.sin(math.pi * k))
	local fov = c.approachFov + (c.climbFov - c.approachFov) * k
	local pushFrom = if tl.falseEndUntil < INF then tl.falseEndUntil else tl.climbEnd
	local pushTo = math.min(tl.openAt, tl.shatterAt)
	if t >= pushFrom and pushTo < INF then
		local u = ease("InOutSine", window(t, pushFrom, pushTo))
		return pulled:Lerp(chestView, u), fov + (c.approachFov - fov) * u
	end
	return pulled, fov
end

local function cameraAt(p: Playback, scene: Scene, t: number): (CFrame, number)
	local c = ChestArena.Camera
	local tl = p.timeline
	local cf: CFrame
	local fov: number
	if t < tl.openAt then
		if onSummit(p, t) then
			cf, fov = summitCamera(p, t)
		else
			cf, fov = caveCamera(p, scene, t)
		end
		p.pushFrom = nil
	else
		local hero, item = heroFrame(p, scene)
		if p.opts.reduced or tl.mode == "Skip" then
			cf, fov = hero, c.heroFov
		else
			-- De la dernière vue (coffre ou porte) au cadrage de l'objet, pendant qu'il monte.
			local from = p.pushFrom
			if from == nil then
				local lastCf: CFrame
				if onSummit(p, t) then
					lastCf = summitCamera(p, tl.openAt)
				else
					lastCf = caveCamera(p, scene, tl.openAt)
				end
				from = lastCf
				p.pushFrom = lastCf
			end
			local k = ease("OutCubic", window(t, tl.openAt, tl.riseEnd))
			cf = (from :: CFrame):Lerp(hero, k)
			local startFov = if onSummit(p, t) then ChestArena.Summit.fov else c.approachFov
			fov = startFov + (c.heroFov - startFov) * k
			fov -= c.lidKick * math.sin(math.pi * window(t, tl.openAt, tl.openAt + 0.25))
			if t >= tl.revealAt then
				-- Respiration de la révélation : orbite ± et champ ± (InOut Sine).
				local x = math.sin(2 * math.pi * (t - tl.revealAt) / c.revealPeriod)
				cf = orbitAround(hero, item, c.revealOrbit * x)
				fov += c.revealFov * x
			end
		end
	end
	for _, kick in p.fovKicks do
		local x = t - kick.at
		if x >= 0 and x < kick.duration then
			fov -= kick.amount * (1 - ease("OutQuint", x / kick.duration))
		end
	end
	local offset = Vector3.zero
	for _, s in p.shakes do
		offset += R.Shake(t - s.at, s.duration, s.amplitude, s.oscillations)
	end
	if offset.Magnitude > 0 then
		cf *= CFrame.new(offset)
	end
	return cf, fov
end

local function placeRig(rig: ChestRig, body: CFrame, lidDeg: number)
	rig.model:PivotTo(body)
	local lid = rig.lid
	if lid then
		lid:PivotTo(body * rig.hingeLocal * CFrame.Angles(math.rad(lidDeg), 0, 0) * rig.lidRestLocal)
	end
end

-- Coffre : pose du début commun et petits sauts des paliers (grotte) ; au sommet, il flotte puis s'enfonce dans les
-- nuages quand les portes sortent ; lot : l'ancien coffre s'envole pendant le Swap.
local function poseChest(p: Playback, scene: Scene, t: number, color: Color3)
	local chest = p.chest :: ChestRig
	local tl = p.timeline
	local tr = tl.trunk
	local o = p.opts
	if onSummit(p, t) then
		local spec = ChestArena.Summit
		local summit = p.summit :: Summit
		local sink = (spec.chestHover + 8) * ease("InQuad", window(t, tl.doorsAt, tl.doorsAt + spec.doorRise))
		if sink >= spec.chestHover + 8 - 1e-3 then
			chest.model:PivotTo(scene.chestHome)
		else
			local bob = if o.reduced then 0 else spec.bob * math.sin(2 * math.pi * t / spec.bobPeriod)
			local sway = if o.reduced then 0 else math.rad(6) * math.sin(2 * math.pi * t / (spec.bobPeriod * 1.7))
			placeRig(chest, summit.spot * CFrame.new(0, spec.chestHover + bob - sink, 0) * CFrame.Angles(0, sway, 0), 0)
		end
	else
		local pose = R.TrunkPose(tr, t, o.reduced, p.pose)
		pose.py += R.ChestLift(tl, t, o.reduced)
		if p.story == "Mythic" then
			pose.py += ChestStoryRules.ChestLift(tl, t, o.reduced)
		end
		local previous = p.prevChest
		if previous and previous ~= chest and tr.swap > 0 and t < tr.swap then
			local body = scene.markers.ChestSpot * CFrame.new(0, pose.py, 0)
			placeRig(previous, body, pose.lid)
			pose.py, pose.lid, pose.rx, pose.rz = ChestArena.DropHeight, 0, 0, 0
		elseif previous and previous ~= chest and t >= tr.swap then
			previous.model:PivotTo(scene.chestHome)
			p.prevChest = nil
		end
		local body = scene.markers.ChestSpot
			* CFrame.new(pose.px, pose.py, pose.pz)
			* CFrame.Angles(math.rad(pose.rx), math.rad(pose.ry), math.rad(pose.rz))
		placeRig(chest, body, pose.lid)
	end
	-- Lueur du coffre : filet aux tremblements, couleur du palier pendant la montée, pleine à l'ouverture.
	local level = 0
	for index, at in tr.rattles do
		if t >= at then
			level = 0.12 * index
		end
	end
	local palier = R.PalierAt(tl, t)
	if palier > 0 then
		level = 0.3 + 0.08 * R.Rank(R.ShownRarity(tl, palier, t))
	end
	-- Le coffre s'embellit à chaque palier (Mathis, 17/12) : finition de la rareté atteinte (écrite seulement au changement).
	ArenaScene.ChestFinish(chest, R.ShownRarity(tl, palier, t) or "Common")
	if t >= tr.lid then
		level = 1
	end
	if tr.swap > 0 and t < tr.swap then
		level = 0
	end
	level *= 1 - R.DimLevel(tl, t, o.reduceFlashes)
	if p.story == "Mythic" then
		level *= 1 - ChestStoryRules.Blackout(tl, t)
	end
	local reveal = R.RevealLevel(tl, t)
	local glow = if palier > 0 then color else ChestArena.Neutral
	if reveal > 0 then
		glow = R.RevealDim(glow, reveal)
		level *= 1 - ChestArena.RevealLight.lidDim * reveal
	end
	local key = string.format("%.2f|%s", level, glow:ToHex())
	if key ~= p.chestKey then
		p.chestKey = key
		ArenaScene.LightChest(chest, if level > 0 then glow else nil, level)
	end
	ChestAura.Step(chest, {
		phase = R.AuraPhase(tr, t, o.reduceFlashes),
		clock = os.clock(),
		reduced = o.reduced,
		soft = o.reduceFlashes,
		effects = o.effects,
		low = o.low,
		reveal = reveal,
	})
end

-- Objet gagné en 3D : apparaît à l'ouverture, sort du coffre (ou de la porte), monte, grandit, tourne lentement.
local function placeHero(p: Playback, scene: Scene, t: number)
	local tl = p.timeline
	if t < tl.openAt then
		return
	end
	if not p.heroShown then
		p.heroShown = true
		ArenaScene.Hero(scene, p.plan.request.winner, p.plan.color)
	end
	local hero = scene.hero
	if hero == nil then
		return
	end
	local c = ChestArena.Camera
	local item, _, toward = itemPoint(p, scene, t)
	local target = R.RevealItemSize(c.heroDistance, c.heroFov)
	local size = target * (0.35 + 0.65 * R.RiseAt(tl, t))
	local turn = p.fxClock * 2 * math.pi / SPIN_SECONDS
	-- Modèle 3D : un tour en SPIN_SECONDS ; médaillon : balancement (un tour complet montrerait sa tranche).
	local spin = if p.opts.reduced
		then 0
		elseif hero.medallion then math.rad(ChestArena.Medallion.sway) * math.sin(turn)
		else turn
	local face = CFrame.lookAt(item, Vector3.new(toward.X, item.Y, toward.Z))
	ArenaScene.PlaceHero(hero, face * CFrame.Angles(0, spin, 0), size)
end

-- Portes du sommet : sortent de la neige, la porte sélectionnée avance et s'éclaire, la porte choisie s'ouvre.
local function placeDoors(p: Playback, t: number, color: Color3, now: number)
	local summit = p.summit
	local tl = p.timeline
	if summit == nil or tl.mode ~= "Full" or t < tl.doorsAt - 0.05 then
		return
	end
	local spec = ChestArena.Summit
	local rise = ease("OutCubic", window(t, tl.doorsAt, tl.doorsAt + spec.doorRise))
	if p.opts.reduced then
		rise = if t >= tl.doorsAt then 1 else 0
	end
	local told = p.story == "Divine"
	for index, door in summit.doors do
		local selected = index == (p.doorPicked or p.door)
		if told and not p.opts.reduced then
			-- Une par une ; après le choix, les deux autres s'enfoncent dans la neige.
			rise = ChestStoryRules.DoorRise(tl, t, index, spec.doorRise, p.doorPicked ~= nil and p.doorPicked ~= index)
		end
		local opened = p.doorPicked == index
		local open = if opened then ease("OutBack", window(t, tl.openAt, tl.openAt + spec.doorOpenSeconds)) else 0
		local pulse = if selected
				and p.doorPicked == nil
				and not p.opts.reduced
			then 0.15 * math.sin(2 * math.pi * now / 1.2)
			else 0
		local pop = if selected then 0.4 + pulse else 0
		local glow = if selected then 1 else 0.25
		if p.doorPicked and not opened then
			glow = 0.1
		end
		ArenaScene.PoseDoor(
			door,
			rise,
			open,
			pop,
			color,
			glow,
			-- Scénario : la porte regardée laisse passer un filet de lumière neutre (les trois sont pareilles).
			if opened
				then math.max(if told then 0.25 else 0, window(t, tl.openAt, tl.openAt + 0.4))
				elseif told and selected and p.doorPicked == nil then 0.25
				else 0
		)
	end
end

-- Couleur de la grotte (parois, lumières, ambiance), souffles retenus, fausse fin, lumière par en dessous, particules
-- continues. Au sommet : éclairage du ciel, parois non teintées.
local function lights(p: Playback, scene: Scene, fx: Fx, t: number, now: number, color: Color3)
	local tl = p.timeline
	local o = p.opts
	local soft = o.reduceFlashes
	local index, blend = R.PalierAt(tl, t, soft)
	local level = R.LightLevel(tl, t, soft)
	local dim = R.DimLevel(tl, t, soft)
	local tint = R.TintLevel(tl, t, soft)
	-- Scénario Mythique : noir autour de la braise, puis pénombre où seules les fissures éclairent.
	local black, gloom = 0, 0
	if p.story == "Mythic" then
		black = math.floor(ChestStoryRules.Blackout(tl, t) * 20 + 0.5) / 20
		gloom = math.floor(ChestStoryRules.Gloom(tl, t) * 20 + 0.5) / 20
		level *= 1 - 0.85 * gloom
		tint *= 1 - 0.3 * gloom
		dim = math.max(dim, 0.97 * black)
	end
	local lit = level * (1 - dim)
	local arrived = if index == 0 then 0 elseif index == 1 then ease("Smooth", blend) else 1 -- 1er palier atteint
	local chest = p.chest
	if chest then
		ArenaScene.StartFill(chest, if onSummit(p, t) then 0 else (1 - arrived) * (1 - dim))
	end
	-- Rareté secrète : la glace blanchit vite en se fissurant (du rouge au bleu, elle passait par un violet « Épique »).
	local white = ease("OutCubic", math.min(1, R.SecretWhite(tl, t) * 2))
	local vivid = arrived * (1 - white)
	local cycling = index > 0 and ChestArena.Cycles[R.ShownRarity(tl, index, t) :: string] ~= nil
	local neon = color:Lerp(BLACK, math.max(0.94 * black, 0.5 * gloom))
	local key = neon:ToHex()
	if key ~= p.colorKey and (blend < 1 or not cycling or now - p.lastColorAt >= CYCLE_GAP) then
		p.colorKey = key
		p.lastColorAt = now
		ArenaScene.SetRarityColor(scene, neon)
	end
	-- Révélation : noir autour de l'objet (lumières d'ambiance baissées pendant qu'il monte).
	local around = 1 - 0.6 * R.RiseAt(tl, t)
	for light, base in p.lightBase do
		light.Brightness = base * (0.2 + 1.1 * lit) * (0.5 + 0.5 * around)
	end
	local ambient = (0.35 + 0.65 * level) * math.clamp(1 - 1.4 * tint, 0.25, 1) * (1 - dim) * around * (1 - 0.8 * gloom)
	for light, base in p.ambientBase do
		light.Brightness = base * ambient
	end
	-- Parois : couleur fixe du palier (première teinte des raretés irisées : aucune écriture à chaque image).
	local wallColor = R.PalierColor(tl, t, 0, soft, true)
	if onSummit(p, t) then
		ArenaScene.TintWalls(scene, wallColor, 0)
	else
		-- Couleur franche du palier (Play du 17/12 : à 0,5 de mélange, l'Épique paraissait Rare et le Légendaire terne) ;
		-- ArenaScene.TintWalls garde la luminosité de la glace et prend la teinte de la rareté (pas de jaune-vert).
		ArenaScene.TintWalls(scene, wallColor, math.min(0.9, tint * 2.2) * (1 - white) * (1 - 0.5 * gloom))
		ArenaLight.SetCave(wallColor, tint * (1 - white), lit, 1 - vivid)
	end
	local lookGrade = (if scene.look == "Obsidian" then ChestArena.Looks.Obsidian else ChestArena.Looks.Ice).grade
	if onSummit(p, t) then
		scene.grade.TintColor = WHITE:Lerp(color, 0.08)
		scene.grade.Brightness = 0
		scene.grade.Saturation = ChestArena.Lighting.GradeSaturation
	else
		scene.grade.TintColor = lookGrade:Lerp(color, tint * 0.6 * (1 - white))
		scene.grade.Brightness = -0.35 * dim - 0.1 * gloom
		-- 2026-12-18 (retour du créateur) : la glace bleue d'avant le 1er palier se lisait « Rare » sur un coffre Commun.
		-- Blanc de glace, presque sans couleur, jusqu'au Commun ; la couleur arrive avec le 1er palier.
		local L = ChestArena.Lighting
		scene.grade.Saturation = L.NeutralSaturation + (L.GradeSaturation - L.NeutralSaturation) * vivid
	end
	ArenaAudio.Duck(1 - 0.85 * dim)
	-- Lumière douce devant le coffre : on le voit dès la chute (Play du 16/12 : coffre noir), un peu plus à chaque
	-- palier, baissée pendant la fausse fin (jamais une silhouette noire), puis elle s'efface quand l'objet sort.
	if onSummit(p, t) then
		scene.keyLight.Brightness = 0
	else
		local fade = 1 - ease("Smooth", window(t, tl.openAt, tl.openAt + 0.6))
		scene.keyLight.Color = WHITE:Lerp(color, 0.25)
		scene.keyLight.Brightness = (0.8 + 0.7 * level) * (1 - 0.55 * dim) * fade * (1 - 0.8 * black)
	end
	-- Lumière par en dessous : sous le coffre pendant la montée, sous l'objet ensuite (intensité fixe, jamais une bulle).
	if t >= tl.openAt then
		local item = itemPoint(p, scene, t)
		scene.fxPart.CFrame = CFrame.new(item - Vector3.new(0, 1.8, 0.6))
		scene.flash.Color = color
		scene.flash.Brightness = 1.4 * ease("Smooth", window(t, tl.openAt, tl.openAt + 0.3))
	elseif onSummit(p, t) then
		scene.flash.Brightness = 0
	else
		scene.fxPart.CFrame = scene.markers.ChestSpot * CFrame.new(0, 0.4, -1.4)
		scene.flash.Color = if index > 0 then color else ChestArena.Neutral
		scene.flash.Brightness = if index > 0 then (0.6 + 2.2 * lit) * (1 - black) else 0.35 * (1 - dim)
	end
	-- Neige soufflée pendant la montée (plus forte à chaque palier) ; étincelles du sol pendant que la lumière monte.
	local rank = if index > 0 then R.Rank(tl.paliers[index].rarity) else 0
	local climbing = index > 0
		and t < tl.openAt
		and t < tl.shatterAt
		and not (t >= tl.falseEnd and t < tl.falseEndUntil)
	local gust = if climbing and not o.reduced then ArenaFx.RateFor(2 + 1.5 * rank, o.effects, o.low) else 0
	ArenaFx.Gust(fx, color, gust)
	local riseFrom = if tl.falseEndUntil < INF then tl.falseEndUntil else tl.climbEnd
	local rising = t >= riseFrom and t < math.min(tl.openAt, tl.shatterAt) and tl.mode == "Full"
	ArenaFx.Rise(fx, color, if rising then ArenaFx.RateFor(6 + 2 * rank, o.effects, o.low) else 0)
end

local function ambient(p: Playback, scene: Scene, now: number)
	if p.opts.reduced then
		return
	end
	for index, f in scene.floats do
		local phase = if index % 2 == 0 then math.pi else 0
		local y = ChestArena.FloatAmplitude * math.sin(2 * math.pi * now / ChestArena.FloatPeriod + phase)
		f.target:PivotTo(f.rest + Vector3.new(0, y, 0))
	end
end

-- Point des gerbes de l'ouverture : couvercle du coffre, ou porte choisie.
local function burstPoint(p: Playback, scene: Scene): Vector3
	local from = itemPath(p, scene)
	return from
end

local function emit(p: Playback, kind: "Sparks" | "Shards", at: Vector3, color: Color3, count: number)
	local fx = p.fx
	if fx == nil then
		return
	end
	local n = R.Budget(count, p.opts.effects, p.opts.low)
	if kind == "Sparks" then
		ArenaFx.Sparks(fx, at, color, n)
	else
		ArenaFx.Shards(fx, at, color, 0.35, n)
	end
end

-- Repère ponctuel franchi : son, vibration, particules, secousse.
local function onEvent(p: Playback, scene: Scene, ev: TimedEvent, t: number)
	local o = p.opts
	local tl = p.timeline
	local c = ChestArena.Camera
	local name = ev.name
	local index = ev.index or 1
	local plan = p.plan
	cue(p, name)
	if name == "WhooshIn" then
		ArenaAudio.Play("WhooshIn")
	elseif name == "IceCrack" then
		-- Écoute du 17/12 : l'aspiration et la glace partaient ensemble ; la glace se fend ICE_AFTER_WHOOSH s après.
		task.delay(ICE_AFTER_WHOOSH, function()
			if current == p then
				ArenaAudio.Play("IceCrack")
			end
		end)
		haptic("IceCrack")
	elseif name == "CaveIn" then
		ArenaAudio.Loop("CaveAmbience", 1)
	elseif name == "SwapOut" then
		ArenaAudio.Play("ChestDrop", 1.2)
	elseif name == "ChestDrop" then
		ArenaAudio.Play("ChestDrop")
	elseif name == "Impact" then
		ArenaAudio.Play("ChestImpact")
		haptic("Impact")
		addShake(p, t, 0.15, c.impactShake, 2)
		emit(p, "Shards", scene.markers.ChestSpot.Position, ChestArena.Neutral, 8)
	elseif name == "Rattle" then
		ArenaAudio.Play("ChestRattle", 1 + 0.12 * (index - 1))
		haptic(`Rattle{math.clamp(index, 1, 5)}`)
		addShake(p, t, 0.12, c.rattleShake[index] or 0, 2)
		if index == 1 then
			ArenaAudio.Loop("Pulse", 0.6)
		end
	elseif name == "Hold" then
		-- Le souffle (≈ HOLD_SOUND_SECONDS) FINIT sur le palier qui suit, au lieu de partir au début de l'attente.
		local palier = tl.paliers[index]
		local wait = if palier then math.max(0, palier.start - t - HOLD_SOUND_SECONDS) else 0
		task.delay(wait, function()
			if current == p then
				ArenaAudio.Play("Hold")
			end
		end)
	elseif name == "Palier" then
		local rarity = ev.rarity or plan.rarity
		local rank = R.Rank(rarity)
		local color = R.CycleColor(rarity, os.clock(), o.reduced)
		ArenaAudio.Play("Palier", 2 ^ ((rank - 1) * 2 / 12))
		haptic("Palier", math.clamp(0.35 + 0.11 * rank, 0, 1))
		addKick(p, t, c.palierKick, c.palierKickSeconds)
		addShake(p, t, 0.25, c.palierShake * rank, 2)
		local chest = p.chest
		local top = if chest
			then scene.markers.ChestSpot:PointToWorldSpace(chest.burst)
			else scene.markers.ChestSpot.Position
		emit(p, "Sparks", top, color, 6 + 3 * rank)
		if chest and rank > 1 then
			-- Gerbe autour de la caisse : le changement de finition du coffre se fait dans l'éclat.
			emit(p, "Sparks", scene.markers.ChestSpot:PointToWorldSpace(chest.boxCenter), color, 10 + 4 * rank)
		end
		p.popAt = t
	elseif name == "FalseEnd" then
		ArenaAudio.Play("FalseEnd")
		ArenaAudio.Loop("Pulse", 0)
	elseif name == "Restart" then
		local color = R.CycleColor(ev.rarity or plan.rarity, os.clock(), o.reduced)
		ArenaAudio.Play("Restart")
		haptic("Restart")
		addShake(p, t, 0.35, c.restartShake, 4)
		addKick(p, t, c.palierKick * 2, c.palierKickSeconds * 1.5)
		local chest = p.chest
		local top = if chest
			then scene.markers.ChestSpot:PointToWorldSpace(chest.burst)
			else scene.markers.ChestSpot.Position
		emit(p, "Shards", top, color, 18)
		emit(p, "Sparks", top, color, 18)
		ArenaAudio.Loop("Pulse", 0.9, 1.15)
		local until_ = math.min(tl.openAt, tl.shatterAt - ChestArena.Shatter.crackSeconds)
		hapticRamp("Surge", until_ - t)
	elseif name == "Cracks" then
		ArenaAudio.Play("Cracks")
		hapticRamp("Shatter", ChestArena.Shatter.crackSeconds)
		addShake(p, t, ChestArena.Shatter.crackSeconds, 0.12, 14)
	elseif name == "Shatter" then
		ArenaAudio.Play("Shatter")
		ArenaAudio.Loop("Pulse", 0)
		ArenaAudio.Loop("CaveAmbience", 0)
		addShake(p, t, 0.4, 0.3, 6)
		-- Éclats de glace blancs : la rareté reste secrète jusqu'à la porte.
		emit(p, "Shards", burstPoint(p, scene), ChestArena.Neutral, ChestArena.Shatter.shards)
	elseif name == "Summit" then
		pcall(ArenaLight.SetSky, true)
		ArenaAudio.Loop("SummitWind", 1)
		haptic("SummitWave")
		local summit = p.summit
		if summit then
			summit.clouds.Enabled = o.effects ~= 2
			local fx = p.fx
			if fx then
				ArenaFx.MoveTo(fx, summit.spot)
			end
		end
		for _, e in scene.dust do
			e.Enabled = false
		end
	elseif name == "Doors" then
		ArenaAudio.Play("DoorsIn")
	elseif name == "DoorAuto" then
		if p.doorPicked == nil then
			p.doorPicked = plan.autoDoor
			p.door = plan.autoDoor
		end
		setDoorInput(false)
		ArenaAudio.Play("DoorPick")
		haptic("DoorPick")
	elseif name == "Bug" then
		-- Faux bug : image figée, son coupé (les particules s'arrêtent net).
		pcall(ArenaAudio.StopAll)
		local fx = p.fx
		if fx then
			ArenaFx.SetTimeScale(fx, 0)
		end
	elseif name == "Black" then
		haptic("BugBlack")
	elseif name == "BurstSound" then
		-- Un choix de porte rapide fait sauter la scène : le son de l'objet reprend d'autant plus loin.
		-- Écoute de Mathis (17/12) : couvercle et son de l'objet partaient ensemble ; le couvercle d'abord, l'impact du son
		-- de l'objet BURST_AFTER_LID s plus tard.
		local skipBy = math.max(0, t - ev.at)
		task.delay(BURST_AFTER_LID, function()
			if current == p then
				p.burstSoundOk = ArenaAudio.Burst(tl.sound, plan.rarity, skipBy)
			end
		end)
	elseif name == "Open" then
		local fx = p.fx
		if fx then
			ArenaFx.SetTimeScale(fx, 1)
		end
		ArenaAudio.Loop("Pulse", 0)
		ArenaAudio.Loop("SummitWind", 0.5)
		ArenaAudio.Play("LidBurst")
		ArenaAudio.Play("ItemRise")
		local pulses = ChestArena.BurstHaptic[plan.rarity]
		if pulses then
			pcall(Feedback.PlayPulses, pulses, 1)
		end
		local story = R.StoryFor(plan.rarity)
		local short = tl.mode == "Skip" or tl.mode == "Chain"
		addShake(p, t, if short then 0.25 else 0.4, story.shake * (if short then 0.6 else 1), 4)
		local count = R.ParticleCount(plan.rarity, o.effects, o.low)
		local at = burstPoint(p, scene)
		local color = R.CycleColor(plan.rarity, os.clock(), o.reduced)
		local fx2 = p.fx
		if fx2 then
			ArenaFx.Sparks(fx2, at, color, math.ceil(count * 0.6))
			ArenaFx.Shards(fx2, at, color, 0.35, math.floor(count * 0.4))
		end
	elseif name == "Reveal" then
		haptic("RevealName")
		ArenaAudio.Play("RevealSting", 1, plan.rarity)
		-- Version de l'objet (choix de Mathis du 17/12) : son du givré ou du diamant givré sur la révélation.
		local variant = plan.request.variant
		if variant == "DiamondFrost" then
			ArenaAudio.Play("DiamondReveal")
		elseif variant == "Frost" then
			ArenaAudio.Play("FrostReveal")
		end
		ArenaAudio.Loop("ItemLoop", 1)
		p.popAt = t
	end
end

-- Segment [a, b] qui traverse la boîte d'une pièce (test des plaques, repère de la pièce).
local function crosses(part: BasePart, a: Vector3, b: Vector3): boolean
	local cf = part.CFrame
	local la = cf:PointToObjectSpace(a)
	local d = cf:PointToObjectSpace(b) - la
	local half = part.Size / 2
	local t0, t1 = 0, 1
	local function slab(s: number, e: number, h: number): boolean
		if math.abs(e) < 1e-9 then
			return s >= -h and s <= h
		end
		local u, v = (-h - s) / e, (h - s) / e
		if u > v then
			u, v = v, u
		end
		t0, t1 = math.max(t0, u), math.min(t1, v)
		return t0 <= t1
	end
	return slab(la.X, d.X, half.X) and slab(la.Y, d.Y, half.Y) and slab(la.Z, d.Z, half.Z)
end

-- Journal Studio de la révélation (Play 3 du 2026-12-11 : Légendaire noir au gros plan) : matière et couleur de la
-- caisse, lumière d'appoint, lumières actives de la grotte, pièces et interfaces entre la caméra et la caisse.
local function revealLog(p: Playback, scene: Scene)
	local chest = p.chest
	local camera = Workspace.CurrentCamera
	if not RunService:IsStudio() or chest == nil or camera == nil then
		return
	end
	local ok, err = pcall(function()
		local base = chest.model.PrimaryPart
		local center = chest.model:GetPivot():PointToWorldSpace(chest.boxCenter)
		local eye = camera.CFrame.Position
		local active, near = 0, 0
		local blockers: { string } = {}
		for _, d in scene.root:GetDescendants() do
			if d:IsA("Light") and d.Enabled and d.Brightness > 0 then
				active += 1
				local holder = d.Parent
				local at = if holder and holder:IsA("Attachment")
					then holder.WorldPosition
					elseif holder and holder:IsA("BasePart") then holder.Position
					else nil
				-- Range : PointLight, SpotLight et SurfaceLight (pas sur la classe de base Light).
				local range = (d :: any).Range
				if at and typeof(range) == "number" and (at - center).Magnitude <= range then
					near += 1
				end
			elseif
				d:IsA("BasePart")
				and d.Transparency < 1
				and d.LocalTransparencyModifier < 1
				and not d:IsDescendantOf(chest.model)
				and #blockers < 6
				and crosses(d, eye, center)
			then
				table.insert(blockers, `{d.Name} ({d.Material.Name}, transp. {d.Transparency})`)
			end
		end
		local technology = "?"
		pcall(function()
			technology = tostring((Lighting :: any).Technology)
		end)
		local aura: { [string]: any } = ChestAura.Debug(chest) or {}
		print(
			`[ChestArena] révélation {chest.rarity} : caisse {if base then base.Material.Name else "?"} `
				.. `#{if base then base.Color:ToHex() else "?"}, transp. {if base then base.Transparency else "?"} `
				.. `(locale {if base then base.LocalTransparencyModifier else "?"}) ; appoint {aura.fillEnabled} `
				.. `b {aura.fillBrightness} portée {aura.fillRange} ; lit {if chest.lidLight
					then chest.lidLight.Brightness
					else "?"} ; `
				.. `aura {aura.light} / contour {aura.highlight} ; Neon assombries {aura.neon} (niveau {aura.dim})`
		)
		print(
			`[ChestArena] révélation : lumières actives de la grotte {active}, dont {near} qui atteignent la caisse ; `
				.. `Lighting {technology}, Brightness {Lighting.Brightness}, exposition {Lighting.ExposureCompensation}, `
				.. `diffus {Lighting.EnvironmentDiffuseScale}, spéculaire {Lighting.EnvironmentSpecularScale}`
		)
		local covering: { string } = {}
		local screen, onScreen = camera:WorldToScreenPoint(center)
		local player = Players.LocalPlayer
		local gui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
		if gui and onScreen then
			for _, g in gui:GetGuiObjectsAtPosition(screen.X, screen.Y) do
				if g.Visible and g.BackgroundTransparency < 1 and #covering < 6 then
					table.insert(covering, g:GetFullName())
				end
			end
		end
		print(
			`[ChestArena] révélation : entre la caméra et la caisse : {if #blockers > 0
				then table.concat(blockers, ", ")
				else "rien"} ; interface au centre de la caisse : {if #covering > 0
				then table.concat(covering, ", ")
				else "rien"}`
		)
	end)
	if not ok then
		warn(`[ChestArena] journal de la révélation : {err}`)
	end
end

-- Zones à toucher des portes : centre et taille de chaque porte à l'écran (pixels, écran entier).
local function doorRects(p: Playback, camera: Camera): { ArenaOverlay.DoorRect }
	local summit = p.summit
	local rects: { ArenaOverlay.DoorRect } = {}
	if summit == nil then
		return rects
	end
	local h = ChestArena.Summit.doorSize.Y
	local w = ChestArena.Summit.doorSize.X
	for _, door in summit.doors do
		local center = ArenaScene.DoorCenter(door)
		local mid = camera:WorldToViewportPoint(center.Position)
		local top = camera:WorldToViewportPoint(center.Position + Vector3.new(0, h / 2, 0))
		local bottom = camera:WorldToViewportPoint(center.Position - Vector3.new(0, h / 2, 0))
		local height = math.abs(bottom.Y - top.Y) * 1.1
		table.insert(rects, { center = Vector2.new(mid.X, mid.Y), size = Vector2.new(height * w / h * 1.1, height) })
	end
	return rects
end

local function pickDoor(p: Playback, index: number)
	local now = os.clock()
	local t = now - p.sceneAt
	local tl = p.timeline
	if p.doorPicked ~= nil or tl.mode ~= "Full" or not R.CanPickDoor(tl, t) then
		return
	end
	local summit = p.summit
	if summit == nil or summit.doors[index] == nil then
		return
	end
	p.doorPicked = index
	p.door = index
	-- La scène saute à l'ouverture prévue : un choix rapide raccourcit l'attente, jamais la suite (DoorAuto joue le son).
	p.sceneAt -= R.DoorJump(tl, t)
	setDoorInput(false)
end

local function moveDoor(p: Playback, delta: number)
	local tl = p.timeline
	if p.doorPicked ~= nil or not R.CanPickDoor(tl, os.clock() - p.sceneAt) then
		return
	end
	local nextDoor = R.StepDoor(p.door, delta, ChestArena.Doors.count)
	if nextDoor ~= p.door then
		p.door = nextDoor
		ArenaAudio.Play("DoorMove", 1 + 0.06 * (nextDoor - 1))
		haptic("DoorMove")
	end
end

onDoorInput = function(kind: string)
	local p = current
	if p == nil or p.stage ~= "Scene" then
		return
	end
	if kind == "Left" then
		moveDoor(p, -1)
	elseif kind == "Right" then
		moveDoor(p, 1)
	elseif kind == "Pick" then
		pickDoor(p, p.door)
	elseif kind == "One" then
		pickDoor(p, 1)
	elseif kind == "Two" then
		pickDoor(p, 2)
	elseif kind == "Three" then
		pickDoor(p, 3)
	end
end

local function onDoorTouch(index: number)
	local p = current
	if p and p.stage == "Scene" then
		pickDoor(p, index)
	end
end

-- Écran de l'histoire : compteur « 1 sur X », fissures et éclats (C), portes (C), bandes du faux bug.
local function drawStory(p: Playback, t: number, now: number, color: Color3)
	local tl = p.timeline
	local o = p.opts
	local cfg = ChestArena.Counter
	-- Compteur.
	local state = R.CounterAt(tl, t, p.counter)
	if state.visible then
		local label = R.CounterLabel(state)
		if label ~= p.counterText then
			p.counterText = label
			-- Un clic à chaque changement du chiffre (créateur, 18/12), déclenché ici et jamais enregistré dans la piste.
			local click = ChestArena.Click
			if ArenaAudio.ClickReady() then
				if now - p.lastTickAt >= click.gap then
					p.lastTickAt = now
					ArenaAudio.Click(state.progress or 1, state.climbing == nil, R.Rank(state.climbing))
				end
			elseif
				now - p.lastTickAt >= cfg.tickGap
				and (state.climbing ~= nil or state.variant ~= nil)
				and not state.final
			then
				p.lastTickAt = now
				ArenaAudio.Play("CounterTick", 1 + 0.05 * R.Rank(state.rarity))
			end
		end
		-- Texte de la couleur de la rareté qu'il NOMME (palier atteint) : jamais « Légendaire » écrit
		-- en violet (Play du 17/12).
		local base = R.CycleColor(state.rarity, now, o.reduced)
		local tint = WHITE:Lerp(base, 1 - cfg.whiten)
		local appear = window(t, tl.tensionEnd, tl.tensionEnd + 0.2)
		if tl.mode == "Skip" or tl.mode == "Bug" then
			appear = window(t, tl.openAt, tl.openAt + 0.2)
		end
		local settle = ease("InOutSine", window(t, tl.riseEnd, tl.revealAt))
		local y = cfg.y + (cfg.finalY - cfg.y) * settle
		local height = cfg.height + (cfg.finalHeight - cfg.height) * settle
		local strength = if state.final then cfg.finalPop else cfg.pop
		local pop = if o.reduced
			then 1
			else 1 + strength * (1 - ease(
				"OutCubic",
				window(t, p.popAt, p.popAt + cfg.popSeconds * (if state.final then 2 else 1))
			))
		if p.story == "Divine" then
			appear *= ChestStoryRules.CounterAlpha(tl, t)
		end
		local alpha = appear * (if t >= tl.falseEnd and t < tl.falseEndUntil then 0.55 else 1)
		ArenaOverlay.SetCounter(label, tint, alpha, y, height, pop)
	else
		ArenaOverlay.SetCounter("", WHITE, 0, cfg.y, cfg.height, 1)
	end
	-- Fissures puis éclats (la grotte se brise).
	local crackFrom = tl.shatterAt - ChestArena.Shatter.crackSeconds
	local cracking = tl.shatterAt < INF and t >= crackFrom and t < tl.shatterAt
	ArenaOverlay.SetCracks(
		if cracking then ease("OutCubic", window(t, crackFrom, tl.shatterAt)) else 0,
		if p.story == "Divine" then SKY_IN_CRACKS else color,
		if cracking then 1 else 0,
		p.plan.seed,
		if p.story == "Divine" then 3.5 else 1
	)
	local shatter = if tl.shatterAt < INF then window(t, tl.shatterAt, tl.shatterAt + 0.9) else 0
	ArenaOverlay.SetShatter(shatter, color, p.plan.seed, o.reduced, p.story == "Divine")
	-- Portes : titre, aide, zones à toucher, pendant le choix seulement.
	local choosing = p.stage == "Scene" and p.summit ~= nil and p.doorPicked == nil and R.CanPickDoor(tl, t)
	if choosing and p.story == "Divine" and not p.opts.reduced then
		choosing = ChestStoryRules.DoorsReady(tl, t, ChestArena.Summit.doorRise, ChestArena.Doors.count)
	end
	local camera = Workspace.CurrentCamera
	if choosing and camera then
		setDoorInput(true)
		ArenaOverlay.SetDoors(true, doorHint(), doorRects(p, camera), p.door, color, onDoorTouch)
	else
		ArenaOverlay.SetDoors(false, "", {}, 0, color, nil)
	end
	-- Faux bug : bandes immobiles (elles changent de place au plus 2 fois par seconde).
	if t >= tl.bugAt and t < tl.blackAt then
		local f = ChestArena.FakeBug
		local stepIndex = math.floor((t - tl.bugAt) / f.bandPeriod)
		local g = ChestArena.RarityGlow
		ArenaOverlay.SetGlitch(
			1,
			stepIndex,
			{ g.Rare, g.Epic, g.Mythic, g.Common, ChestArena.Neutral },
			o.reduceFlashes
		)
	else
		ArenaOverlay.SetGlitch(0, 0, {}, o.reduceFlashes)
	end
end

-- Voile noir de l'histoire : la grotte se brise (noir, puis le sommet apparaît), faux bug (écran noir), mouvements
-- réduits (changements de plan derrière un fondu).
local function storyVeil(p: Playback, t: number): number
	local tl = p.timeline
	local veil = 0
	if tl.shatterAt < INF then
		local fade = ChestArena.Shatter.fade
		if t >= tl.shatterAt and t < tl.summitAt then
			veil = ease("Smooth", window(t, tl.shatterAt, tl.shatterAt + fade))
		elseif t >= tl.summitAt then
			veil = 1 - ease("Smooth", window(t, tl.summitAt, tl.summitAt + 0.6))
		end
	end
	if t >= tl.blackAt and t < tl.openAt then
		veil = 1
	elseif t >= tl.openAt and tl.blackAt < INF then
		veil = math.max(veil, 1 - window(t, tl.openAt, tl.openAt + 0.15))
	end
	return math.max(veil, R.ReducedVeil(tl, t, p.opts.reduced))
end

local function renderScene(p: Playback, scene: Scene, t: number, now: number, dt: number)
	local tl = p.timeline
	-- Faux bug : l'image reste figée de bugAt à l'ouverture (seuls les repères avancent).
	local view = if t >= tl.bugAt and t < tl.openAt then tl.bugAt else t
	if view == t then
		p.fxClock += dt
	end
	local color = R.PalierColor(tl, view, now, p.opts.reduceFlashes, p.opts.reduced)
	poseChest(p, scene, view, color)
	placeHero(p, scene, view)
	placeDoors(p, view, color, now)
	if p.story ~= "None" then
		local fx = p.fx
		if fx and p.story == "Mythic" then
			-- « Tout se fige » juste avant l'ouverture : la neige et les étincelles s'arrêtent avec les éclats.
			ArenaFx.SetTimeScale(fx, if ChestStoryRules.IsFrozen(tl, t) then 0 else 1)
		end
		ArenaStory.Step({
			scene = scene,
			summit = p.summit,
			timeline = tl,
			story = p.story,
			t = view,
			clock = p.fxClock,
			color = color,
			item = itemPoint(p, scene, view),
			reduced = p.opts.reduced,
			effects = p.opts.effects,
			low = p.opts.low,
		})
	end
	-- Repères franchis (après le placement : les gerbes partent du coffre ou de la porte de cette image).
	-- Piste mixée de la rareté, posée avant les repères : les sons par moment se taisent tant qu'elle est là.
	if p.tracksFor ~= p.plan.rarity then
		p.tracksFor = p.plan.rarity
		p.tracks = ArenaAudio.TracksReady(p.plan.rarity)
		ArenaAudio.UseTracks(p.tracks)
		if not p.tracks then
			ArenaAudio.Track(p.plan.rarity, nil, 0)
		end
	end
	if p.tracks then
		local part, at = R.TrackAt(tl, t)
		ArenaAudio.Track(p.plan.rarity, part, at)
	end
	local events = p.events
	while p.cursor <= #events and events[p.cursor].at <= t do
		local ev = events[p.cursor]
		p.cursor += 1
		if ev.at > p.lastT then
			onEvent(p, scene, ev, t)
		end
	end
	p.lastT = t
	local span = R.PhaseAt(tl, t)
	if span.phase ~= p.phase then
		p.phase = span.phase
		firePhase(p, span.phase)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local cf, fov = cameraAt(p, scene, view)
		camera.CFrame = cf
		camera.FieldOfView = math.clamp(fov, 20, 80)
	end
	lights(p, scene, p.fx :: Fx, view, now, color)
	drawStory(p, t, now, color)
	ambient(p, scene, now)
	if t >= tl.revealAt and not p.revealed then
		p.revealed = true
		p.anyRevealed = true
		p.revealedAt = now
		p.shown = math.max(p.shown, p.index)
		revealLog(p, scene)
		pcall(function()
			p.chestSignal:Fire(p.index)
		end)
		if p.index >= #p.queue then
			p.revealedSignal:Fire()
			ChestArenaController.Revealed:Fire()
		end
	end
end

-- Coffre suivant du lot : il redescend à la place de l'ancien.
local function nextChest(p: Playback, now: number)
	local scene = p.scene :: Scene
	local fx = p.fx :: Fx
	p.index += 1
	p.plan = preparePlan(p.queue[p.index], p.opts)
	p.prevChest = p.chest
	local chest = ArenaScene.Chest(scene, p.plan.chestRarity)
	p.chest = chest
	p.chestView = chestViewFor(scene, chest)
	ArenaScene.ChestFinish(chest, "Common")
	local previous = p.prevChest
	if previous and previous ~= chest then
		ChestAura.Off(previous) -- l'ancien coffre s'envole éteint
	end
	if scene.look ~= p.plan.look then
		ArenaScene.SetLook(scene, p.plan.look)
	end
	ArenaScene.HideHero(scene)
	ArenaFx.Reset(fx, scene)
	ArenaStory.Reset(scene)
	pcall(ArenaAudio.StopAll)
	local camera = Workspace.CurrentCamera
	p.swapFrom = if camera then camera.CFrame else nil
	p.swapFov = if camera then camera.FieldOfView else scene.fov.Chest
	useTimeline(p, timelineFor(p, p.plan.rarity, false))
	p.sceneAt = now
	p.skipAt = nil
end

-- ===== Boucle =====

local function overlayColor(p: Playback): Color3
	return if p.opts.reduceFlashes then ChestArena.Neutral:Lerp(BLACK, 0.4) else ChestArena.Neutral
end

local function drawOverlay(p: Playback, t: number)
	if not p.opts.transition then
		return
	end
	local tr = p.timeline.trunk
	local reduced = p.opts.reduced
	local color = overlayColor(p)
	if p.skipFromBlack then
		-- « Passer » avant la grotte : le noir s'ouvre en fondu sur l'objet.
		local k = window(t, 0, ChestArena.Skip.fade)
		ArenaOverlay.Set(1 - k, 0, 0, 0, color, true)
		if k >= 1 then
			p.skipFromBlack = false
		end
		return
	end
	if tr.closeEnd <= tr.closeStart or t >= tr.openEnd then
		ArenaOverlay.Set(0, 1, 0, 0, color, reduced)
		return
	end
	if t < tr.closeEnd then
		local k = ease("InQuad", window(t, tr.closeStart, tr.closeEnd))
		if reduced then
			ArenaOverlay.Set(k, 0, 0, 0, color, true)
		else
			ArenaOverlay.Set(1, 1 - k, 0, 0, color, false)
		end
	elseif t < tr.lineEnd then
		local k = ease("OutCubic", window(t, tr.closeEnd, tr.lineEnd))
		ArenaOverlay.Set(1, 0, k, if reduced then 0 else 1, color, reduced)
	else
		local k = ease("OutQuint", window(t, tr.lineEnd, tr.openEnd))
		ArenaOverlay.Set(1, k, 1, if reduced then 0 else 1 - k, color, reduced)
	end
end

local function stepPlayback(p: Playback, dt: number)
	local now = os.clock()
	if p.stage == "In" then
		local t = now - p.sceneAt
		p.t = t
		drawOverlay(p, t)
		local tr = p.timeline.trunk
		if p.skipRequested then
			-- « Passer » seulement dès Skip.availableAt (bien après le noir d'ouverture) : appui ignoré ici.
			p.skipRequested = false
		end
		if t >= tr.closeEnd or not p.opts.transition then
			setup(p)
			p.stage = "Scene"
			p.stageAt = now
			if p.opts.off then
				p.skipFromBlack = p.opts.transition
				switchToSkip(p, now)
			end
		else
			return
		end
	end
	if p.stage == "Scene" then
		local scene = p.scene :: Scene
		local tl = p.timeline
		if p.skipRequested then
			p.skipRequested = false
			local t = now - p.sceneAt
			local action = R.SkipAction({
				t = t,
				first = p.index == 1,
				revealed = p.revealed,
				revealedFor = if p.revealed then now - p.revealedAt else 0,
				more = p.index < #p.queue,
				mode = tl.mode,
				locked = tl.mode == "Bug" and t < tl.openAt,
			})
			if action == "Next" then
				nextChest(p, now)
			elseif action == "Close" then
				beginOut(p)
				return
			elseif action == "Fade" and p.skipAt == nil then
				p.skipAt = now
			end
		end
		local t = now - p.sceneAt
		p.t = t
		-- Fondu au noir du « Passer » : la scène continue sous le voile, puis bascule sur la fin.
		local veil = storyVeil(p, t)
		local skipAt = p.skipAt
		if skipAt then
			local k = window(now - skipAt, 0, ChestArena.Skip.fade)
			veil = math.max(veil, k)
			if k >= 1 then
				switchToSkip(p, now)
				t = 0
				p.t = 0
			end
		elseif p.timeline.mode == "Skip" then
			veil = math.max(veil, 1 - window(t, 0, ChestArena.Skip.fade))
		end
		ArenaOverlay.SetVeil(veil, BLACK)
		drawOverlay(p, t)
		renderScene(p, scene, t, now, dt)
		if p.revealed then
			local current_ = p.timeline
			if p.index < #p.queue then
				if now - p.revealedAt >= ChestArena.Chain.hold then
					nextChest(p, now)
				end
			else
				local limit = if p.opts.holdAtReveal
					then ChestArena.RevealHoldMax
					else current_.total - current_.revealAt
				if now - p.revealedAt >= limit then
					beginOut(p)
				end
			end
		end
		return
	end
	if p.stage == "Out" then
		local e = now - p.stageAt
		local out = ChestArena.Transition.out * (if p.timeline.mode == "Chain" then 0.5 else 1)
		local k = math.clamp(e / math.max(out, 1e-3), 0, 1)
		ArenaOverlay.SetVeil(0, BLACK)
		ArenaOverlay.SetDoors(false, "", {}, 0, WHITE, nil)
		if p.opts.transition then
			ArenaOverlay.Set(k, 0, 0, 0, overlayColor(p), true)
		end
		if p.scene and p.chest and k < 1 then
			renderScene(p, p.scene :: Scene, p.t, now, dt)
		end
		if k >= 1 then
			finish(p)
			p.stage = "OutFade"
			p.stageAt = now
		end
		return
	end
	if p.stage == "OutFade" then
		local e = now - p.stageAt
		local out = ChestArena.Transition.out
		local k = math.clamp(e / math.max(out, 1e-3), 0, 1)
		ArenaOverlay.SetCounter("", WHITE, 0, 0, 0.1, 1)
		if p.opts.transition then
			ArenaOverlay.Set(1 - k, 0, 0, 0, overlayColor(p), true)
		end
		if k >= 1 then
			ArenaOverlay.Hide()
			if current == p then
				current = nil
			end
			stopRender()
		end
	end
end

local function step(dt: number)
	local p = current
	if p == nil then
		stopRender()
		return
	end
	local ok, err = pcall(stepPlayback, p, dt)
	if not ok then
		abort(p, `image : {err}`)
	end
end

stopRender = function()
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(RENDER_STEP)
	end
end

local function startRender()
	if not bound then
		bound = true
		RunService:BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Camera.Value + 1, step)
	end
end

-- ===== API =====

function ChestArenaController.PlayBatch(requests: { ArenaRequest }, options: ArenaOptions?): PlayHandle?
	if not RunService:IsClient() or player == nil then
		return nil
	end
	if typeof(requests) ~= "table" then
		return nil
	end
	local queue: { ArenaRequest } = {}
	for _, request in requests do
		if typeof(request) == "table" and validItem(request.winner) and #queue < MAX_BATCH then
			table.insert(queue, request)
		end
	end
	if #queue == 0 then
		warn("[ChestArena] demande invalide (winner.rarity)")
		return nil
	end
	local previous = current
	if previous ~= nil then
		if previous.stage ~= "OutFade" then
			return nil -- une ouverture à la fois
		end
		current = nil
	end
	local opts = resolve(options)
	local now = os.clock()
	local p: Playback = {
		queue = queue,
		index = 1,
		opts = opts,
		plan = preparePlan(queue[1], opts),
		timeline = nil :: any, -- posé par useTimeline juste après
		counter = { paliers = {}, final = 1 },
		events = {},
		cursor = 1,
		scene = nil,
		fx = nil,
		chest = nil,
		chestView = ChestArena.Markers.CameraChest,
		prevChest = nil,
		summit = nil,
		stage = "In",
		stageAt = now,
		sceneAt = now,
		t = 0,
		lastT = -1e-6,
		phase = nil,
		skipRequested = false,
		skipAt = nil,
		skipped = false,
		skipFromBlack = false,
		revealed = false,
		revealedAt = 0,
		anyRevealed = false,
		shown = 0,
		fxClock = 0,
		burstSoundOk = false,
		heroShown = false,
		colorKey = "",
		chestKey = "",
		lastColorAt = 0,
		lastTickAt = 0,
		tracksFor = nil,
		tracks = false,
		counterText = "",
		popAt = -INF,
		door = 1,
		doorPicked = nil,
		pushFrom = nil,
		lightBase = {},
		ambientBase = {},
		swapFrom = nil,
		swapFov = ChestArena.Fov.Chest,
		pose = { px = 0, py = 0, pz = 0, rx = 0, ry = 0, rz = 0, lid = 0 },
		shakes = {},
		fovKicks = {},
		saved = nil,
		finishedSignal = Signal.new() :: Signal.Signal<ArenaOutcome>,
		revealedSignal = Signal.new() :: Signal.Signal<()>,
		chestSignal = Signal.new() :: Signal.Signal<number>,
		phaseSignal = Signal.new() :: Signal.Signal<ArenaPhase>,
		outcome = nil,
	}
	useTimeline(p, timelineFor(p, p.plan.rarity, true))
	current = p
	startRender()
	return {
		Revealed = p.revealedSignal,
		ChestRevealed = p.chestSignal,
		Finished = p.finishedSignal,
		PhaseChanged = p.phaseSignal,
		Await = function(): ArenaOutcome
			local outcome = p.outcome
			if outcome then
				return outcome
			end
			return p.finishedSignal:Wait()
		end,
	}
end

function ChestArenaController.Play(request: ArenaRequest, options: ArenaOptions?): PlayHandle?
	if typeof(request) ~= "table" or not validItem(request.winner) then
		warn("[ChestArena] demande invalide (winner.rarity)")
		return nil
	end
	return ChestArenaController.PlayBatch({ request }, options)
end

function ChestArenaController.Skip()
	local p = current
	if p == nil then
		return
	end
	if p.stage == "In" or p.stage == "Scene" then
		p.skipRequested = true
	end
end

-- Sans effet depuis DEC-160 (le coffre s'ouvre seul au même instant pour toutes les raretés) ; gardé pour l'API.
function ChestArenaController.OpenNow() end

function ChestArenaController.Close()
	local p = current
	if p == nil then
		return
	end
	if p.stage == "In" and p.scene == nil then
		abort(p, "fermée avant la scène")
		return
	end
	beginOut(p)
end

function ChestArenaController.IsPlaying(): boolean
	local p = current
	return p ~= nil and p.outcome == nil
end

-- Filet (test PS5 du 2026-12-14, blocage après le coffre de Marcel) : si AUCUNE scène ne joue, tout ce que l'arène a
-- pu prendre est rendu (gel « ChestArena », invites, contrôles du PlayerModule ; seule l'arène les coupe). Idempotent,
-- sans effet pendant une scène (elle rend tout elle-même). Appelé par ChestController après chaque ouverture.
-- Renvoie vrai si le filet a pu passer.
function ChestArenaController.EnsureReleased(): boolean
	if ChestArenaController.IsPlaying() then
		return false
	end
	setPaused(false)
	pcall(PromptGate.Set, PAUSE_REASON, false)
	local controls = controlModule()
	if controls then
		pcall(function()
			controls:Enable()
		end)
	end
	return true
end

function ChestArenaController.IsRevealed(): boolean
	local p = current
	return p ~= nil and p.outcome == nil and p.revealed and p.index >= #p.queue
end

function ChestArenaController.Preload()
	local ok, err = pcall(function()
		ArenaFx.Get(ArenaScene.Get())
		ArenaAudio.PrepareBurst({ "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" })
		ArenaAudio.PrepareTracks({ "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" })
	end)
	if not ok then
		warn(`[ChestArena] préchargement : {err}`)
	end
end

function ChestArenaController.GetDebug(): { [string]: any }
	local p = current
	local tl = if p then p.timeline else nil
	return {
		playing = p ~= nil,
		stage = if p then p.stage else nil,
		phase = if p then p.phase else nil,
		t = if p then p.t else nil,
		rarity = if p then p.plan.rarity else nil,
		chest = if p then p.plan.chestRarity else nil,
		chestSource = if p and p.chest then p.chest.source else nil,
		chestScale = if p and p.chest then p.chest.metrics.scale else nil,
		look = if p then p.plan.look else nil,
		index = if p then p.index else nil,
		count = if p then #p.queue else nil,
		mode = if tl then tl.mode else nil,
		sequence = if tl then tl.sequence else nil,
		dropAt = if tl then tl.trunk.dropStart else nil,
		openAt = if tl then tl.openAt else nil,
		revealAt = if tl then tl.revealAt else nil,
		total = if tl then tl.total else nil,
		soundAt = if tl then tl.sound.startAt else nil,
		soundFrom = if tl then tl.sound.timePosition else nil,
		burstSoundOk = if p then p.burstSoundOk else nil,
		bug = if p then p.plan.bug else nil,
		door = if p then p.door else nil,
		doorPicked = if p then p.doorPicked else nil,
		counterFinal = if p then p.counter.final else nil,
		counterText = if p then p.counterText else nil,
		built = ArenaScene.IsBuilt(),
		greybox = if p and p.scene then p.scene.greybox else nil,
		summit = if p then p.summit ~= nil else nil,
		missingSounds = ArenaAudio.MissingIds(),
		hudHidden = if p and p.saved then p.saved.hud ~= nil else nil,
		controlsModule = if p and p.saved then p.saved.controls ~= nil else nil,
		frozen = frozenCheck,
		light = ArenaLight.GetDebug(),
	}
end

-- ===== Studio : MET_DebugArena =====

local function debugWinner(rarity: string): Types.ArenaItem
	local list = {}
	for _, item in Catalog.Items do
		if item.rarity == rarity then
			table.insert(list, item)
		end
	end
	if #list == 0 then
		return { rarity = rarity }
	end
	local item = list[math.random(1, #list)]
	local ok, name = pcall(Strings.ItemName, item.id)
	return { id = item.id, rarity = item.rarity, category = item.category, name = if ok then name else item.id }
end

local function report(handle: PlayHandle, label: string)
	local started = os.clock()
	local info = ChestArenaController.GetDebug()
	local fromDrop = (info.revealAt or 0) - (info.dropAt or 0)
	print(
		`[ChestArena] essai {label} : séquence {info.sequence}, mode {info.mode}, coffre {info.chest}, faux bug {info.bug}, `
			.. `objet à {string.format("%.2f", info.revealAt or 0)} s ({string.format("%.1f", fromDrop)} s après la chute), `
			.. `compteur final {R.FormatOneIn(info.counterFinal or 1)}, son à {string.format("%.2f", info.soundAt or 0)} s`
	)
	handle.ChestRevealed:Connect(function(index: number)
		local now = ChestArenaController.GetDebug()
		local frozen = now.frozen or {}
		print(
			`[ChestArena] coffre {index} montré après {string.format("%.2f", os.clock() - started)} s ; porte `
				.. `{now.doorPicked or "-"} ; compteur « {now.counterText} » ; peau {now.chest} ({now.chestSource}, échelle `
				.. `{now.chestScale}) ; HUD caché {now.hudHidden} ; gel {frozen.paused}, marche {frozen.walkSpeed}`
		)
	end)
	handle.Finished:Once(function(outcome: ArenaOutcome)
		print(
			`[ChestArena] fin : révélée {outcome.revealed}, passée {outcome.skipped}, coffres {outcome.count or 0}, `
				.. `erreur {outcome.error or "aucune"}`
		)
	end)
end

local CHAIN_ALL = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" }

local function debugCommand(raw: string)
	local spec = string.split(raw, "#")[1]
	local parts = string.split(spec, ":")
	local command = parts[1]
	if command == "Skip" then
		ChestArenaController.Skip()
		return
	elseif command == "Close" then
		ChestArenaController.Close()
		return
	end
	local options: ArenaOptions = { holdAtReveal = false }
	local base: ArenaRequest = { winner = { rarity = "Common" }, kind = "Pine" }
	for index = 2, #parts do
		local flag = parts[index]
		local key, value = string.match(flag, "^(%a+)=(.+)$")
		if flag == "reduced" then
			options.reducedMotion = true
		elseif flag == "fast" then
			options.fast = true
		elseif flag == "short" then
			options.short = true
		elseif flag == "off" then
			options.cinematicsOff = true
		elseif flag == "noflash" then
			options.reduceFlashes = true
		elseif flag == "hold" then
			options.holdAtReveal = true
		elseif flag == "bug" then
			options.forceBug = true
		elseif flag == "story" then
			options.story = true
		elseif flag == "free" then
			base.free = true
		elseif flag == "obsidian" then
			base.look = "Obsidian"
		elseif key == "kind" then
			base.kind = value
		elseif key == "ice" then
			base.ice = value :: any
		elseif key == "tier" then
			base.tier = tonumber(value)
		elseif key == "oneIn" then
			base.oneIn = tonumber(value)
		elseif key == "variant" then
			base.variant = value
		elseif key == "chest" then
			if not R.IsRarity(value) then
				warn(
					`[ChestArena] MET_DebugArena : peau inconnue « {value} » (Common, Rare, Epic, Legendary, Mythic, Divine, Limited)`
				)
			end
			base.chestRarity = value :: any
		end
	end
	local function request(rarity: string): ArenaRequest
		local r = table.clone(base)
		r.winner = debugWinner(rarity)
		return r
	end
	local lotKey, lotValue = string.match(command, "^(Lot)=(.+)$")
	if command == "Lot" or lotKey ~= nil then
		local list: { ArenaRequest } = {}
		if lotValue then
			for _, rarity in string.split(lotValue, ",") do
				if R.IsRarity(rarity) then
					table.insert(list, request(rarity))
				end
			end
		else
			for _ = 1, 3 do
				table.insert(list, request(CHAIN_ALL[math.random(1, 4)]))
			end
		end
		local handle = ChestArenaController.PlayBatch(list, options)
		if handle then
			report(handle, `lot de {#list}`)
		else
			warn("[ChestArena] MET_DebugArena : lot refusé (une ouverture est déjà en cours ?)")
		end
		return
	end
	if command == "Chests" or command == "All" then
		-- « Chests » : les 7 peaux de coffre, chacune avec un objet de sa rareté ; « All » : les 7 raretés à la suite.
		task.spawn(function()
			for _, rarity in CHAIN_ALL do
				local r = request(rarity)
				if command == "Chests" then
					r.chestRarity = rarity :: any
				end
				local handle = ChestArenaController.Play(r, options)
				if handle == nil then
					warn(`[ChestArena] MET_DebugArena : {rarity} refusée`)
					return
				end
				report(handle, if command == "Chests" then `peau {rarity}` else rarity)
				handle.Await()
				task.wait(ChestArena.Transition.out + 0.5)
			end
		end)
		return
	end
	if not R.IsRarity(command) then
		warn(`[ChestArena] MET_DebugArena : rareté inconnue « {command} » ({table.concat(CHAIN_ALL, ", ")})`)
		return
	end
	local handle = ChestArenaController.Play(request(command), options)
	if handle == nil then
		warn("[ChestArena] MET_DebugArena : refusée (une ouverture est déjà en cours ?)")
		return
	end
	report(handle, command)
end

function ChestArenaController.Init() end

function ChestArenaController.Start()
	task.delay(20, function()
		if current == nil then
			ChestArenaController.Preload()
		end
	end)
	if not RunService:IsStudio() then
		return
	end
	local attribute = ChestArena.DebugAttribute
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local raw = player:GetAttribute(attribute)
		if typeof(raw) == "string" and raw ~= "" then
			local ok, err = pcall(debugCommand, raw)
			if not ok then
				warn(`[ChestArena] MET_DebugArena : {err}`)
			end
		end
	end)
	print(
		`[ChestArena] Studio : attribut {attribute} = « Common », « Legendary », « Divine », « Limited », `
			.. `« Epic:bug », « Mythic:noflash », « Lot », « All »…`
	)
end

return ChestArenaController
