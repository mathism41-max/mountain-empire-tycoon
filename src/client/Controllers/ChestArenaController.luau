--!strict
-- ChestArenaController : met en scène l'ouverture d'un coffre (ou d'un lot) dans l'arène 3D « grotte de glace » cachée hors de la carte, selon le storyboard validé (DEC-160) : l'image se resserre, ligne de glace, le coffre du genre acheté tombe, tremble, s'ouvre (colonne de lumière), les objets jaillissent en arcs sur leurs socles, la roue accélère, l'escalier des couleurs monte jusqu'à la rareté gagnée (tirée par le SERVEUR), la roue ralentit et s'arrête pile, plongée en arc, explosion propre à la rareté au ralenti calée sur l'impact du son, séquence spéciale (Mythique, Divin, Limited), objet en 3D qui tourne ; lot : le coffre suivant redescend à la place de l'ancien. Caméra et contrôles toujours rendus. Propriétaire : lead-luau-developer.
-- Contrat : Types/ChestArena ; valeurs : Config/ChestArena ; règles pures : Utilities/ChestArenaRules (testées par
-- tests/unit/ChestArena.spec) ; scène : client/ChestArena/ArenaScene ; effets : ArenaFx ; sons : ArenaAudio ;
-- transition : ArenaOverlay ; éclairage : ArenaLight ; brillance du coffre et teintes irisées : ChestAura.
-- Storyboard : docs/ui/STORYBOARD_COFFRE.md. Coffre posé = peau du coffre ACHETÉ (DEC-160 point 6 : genre de la
-- boutique via Config.KindChest, plancher du coffre de glace pour Marcel et les cadeaux, sinon KindChestDefault),
-- gardée toute l'ouverture ; seule la lumière monte l'escalier. CameraChest recule pour les grands coffres.
--
-- Règles :
-- - Mise en scène SEULEMENT : le résultat arrive déjà tiré (Remote ChestResult -> ChestController -> UI/ChestOpening ->
--   ici). Les leurres du cercle suivent les chances AFFICHÉES du coffre, sans biais. Aucune intention envoyée.
-- - Même début pour toutes les raretés (0 à 3,6 s) ; durées jusqu'à l'objet (storyboard du 2026-12-11, mise à jour du
--   créateur de 22 h 52) : 8 / 9 / 10 / 11,5 / 13 / 14,5 / 15 s ; V1 « la plongée » pour toutes ; plus c'est rare, plus
--   il y a d'étages (marches, roue qui ralentit, plongée, explosion, présentation ou séquence spéciale).
-- - Une ouverture (ou un lot) à la fois. Skip() (« Passer », Rond) : possible dès Config.Skip.availableAt (1,5 s) ;
--   fondu de 0,15 s puis explosion courte, objet en moins de 0,6 s ; pendant la révélation : coffre suivant du lot
--   (après ses 1,2 s de lecture), ou Close() pour le dernier (ChestArenaRules.SkipAction).
-- - Lot : version rapide (objet à 2,5 s, lisible 1,2 s au moins, Chain).
-- - Accessibilité : « Réduire les mouvements » (≈ 4 s, la caméra change de plan derrière un fondu au noir, rien ne
--   bouge) ; « Réduire les flashs » (jamais de blanc, baisses et montées douces) ; effets visuels Réduits / Désactivés ;
--   cinématiques courtes (version enchaînée) ou désactivées (comme « Passer » dès le départ) ; vibrations par
--   UI/Feedback (manette seulement, réglages), rampes recalées sur la durée réelle des plans (HapticRamps).
-- - Pendant la scène : caméra Scriptable, contrôles coupés (ControlModule s'il existe ; sinon, contrôles du moteur, le
--   gel suffit : marche et saut à 0, skis en pause), invites coupées (PromptGate), gel propre à l'arène
--   (BuildController.SetPaused("ChestArena")) ; tout est RENDU à la fin, en cas d'erreur (pcall à chaque image) et au
--   plus tard RevealHoldMax secondes après la révélation si l'interface n'appelle pas Close().
-- - HUD (planche du 2026-12-11 : argent, barre Réveil, boutons, réputation, Vitesse ×2 restaient affichés) : caché ici,
--   sous le noir d'ouverture (mise en place de la scène), par le masquage des cinématiques (Cinematic/Heritage/UiHider :
--   écrans de PlayerGui, interface de Roblox, messages en file) ; écrans gardés : Config.HudKeep + ArenaKeep de
--   UI/ChestOpeningRules. Rendu à la fin (Close, Passer puis fermeture, fin d'un lot, erreur), sous le noir de sortie.
--   UI/ChestOpening masque aussi de son côté : UiHider accepte les appels imbriqués (rendu au dernier End).
-- - Replis (demandes à l'Art) : mouvement d'ouverture commun = ChestArenaRules.TrunkPose (procédural) ; repère
--   CameraHero absent = ChestArenaRules.HeroEye ; modèle 3D de l'objet absent = médaillon de glace (ArenaScene.Hero).
--
-- API publique (pour l'ui-ux, UI/ChestOpening) :
--   ChestArenaController.Play(request, options?): PlayHandle?         -- un coffre ; nil si refusé
--   ChestArenaController.PlayBatch(requests, options?): PlayHandle?   -- lot (DEC-160 point 5) : on reste dans la grotte
--     PlayHandle : { Revealed: Signal<()> (dernier coffre), ChestRevealed: Signal<number> (n° du coffre montré),
--                    Finished: Signal<ArenaOutcome>, PhaseChanged: Signal<ArenaPhase>, Await: () -> ArenaOutcome }
--   ChestArenaController.Skip()  ChestArenaController.Close()  ChestArenaController.OpenNow() (sans effet, DEC-160)
--   ChestArenaController.IsPlaying()  IsRevealed()  Preload()  GetDebug()
--   Signaux : PhaseChanged (ArenaPhase), Cue (ArenaCue), Revealed (), Finished (ArenaOutcome)
--
-- Studio (MET_Debug client) : attribut LOCAL « MET_DebugArena » du joueur (Config.DebugAttribute) :
--   game.Players.LocalPlayer:SetAttribute("MET_DebugArena", "Epic")   -- barre de commande, vue Client
--   "<Rareté>[:reduced][:fast][:short][:off][:noflash][:hold][:obsidian][:kind=Pine][:ice=Epic][:chest=Limited]"
--   "Lot" (3 coffres au hasard), "Lot=Common,Epic,Limited", "All" (les 7 raretés à la suite, une par une),
--   "Chests" (les 7 peaux de coffre à la suite, DEC-160 point 6), "Skip", "Close". `chest=<Rareté>` : peau posée
--   (ex. "Common:chest=Divine" : coffre Divin, objet Commun). Ce qui suit « # » est ignoré (rejouer la même
--   valeur : "Epic#2").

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
local ChestArenaRules = require(Utilities:WaitForChild("ChestArenaRules"))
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
local ChestAura = require(ArenaFolder:WaitForChild("ChestAura"))
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(Client:WaitForChild("UI"):WaitForChild("Strings"))

local PromptGate = require(script.Parent:WaitForChild("PromptGate"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type ArenaRequest = Types.ArenaRequest
type ArenaOptions = Types.ArenaOptions
type ArenaOutcome = Types.ArenaOutcome
type ArenaPhase = Types.ArenaPhase
type ArenaLook = Types.ArenaLook
type Timeline = Types.Timeline
type SlotEntry = Types.SlotEntry
type WheelProfile = Types.WheelProfile
type Scene = ArenaScene.Scene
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

-- Un coffre du lot, préparé (leurres, cercle, roue, déroulé, repères).
type ChestPlan = {
	request: ArenaRequest,
	rarity: string,
	chestRarity: string,
	startLook: ArenaLook,
	endLook: ArenaLook,
	color: Color3,
	slots: { SlotEntry },
	winIndex: number,
	seed: number,
}

type Playback = {
	queue: { ArenaRequest },
	index: number,
	opts: Resolved,
	plan: ChestPlan,
	timeline: Timeline,
	wheel: WheelProfile,
	events: { TimedEvent },
	cursor: number,
	scene: Scene?,
	fx: Fx?,
	chest: ChestRig?,
	chestView: CFrame, -- CameraChest adaptée à la taille du coffre posé (ChestArenaRules.ChestView)
	heroFit: { distance: number, below: number }?, -- œil du gros plan (ChestArenaRules.HeroFit), une fois par coffre
	prevChest: ChestRig?,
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
	ringAt: number?,
	ringColor: Color3,
	ringRadius: number,
	ringSeconds: number,
	heroShown: boolean,
	slotKeys: { string },
	colorKey: string,
	chestKey: string,
	lastColorAt: number,
	lastFront: number,
	lastTickAt: number,
	haloAngle: number,
	lightBase: { [Light]: number },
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
local TICK_GAP = 0.045 -- au plus un tic de roue toutes les 45 ms
local CYCLE_GAP = 0.1 -- teintes animées : 10 fois par seconde
local MAX_BATCH = 10
local SCALE = { 0, 2, 4, 5, 7, 9, 11, 12 } -- gamme majeure (demi-tons) : notes des objets qui se posent

local ChestArenaController = {}

ChestArenaController.PhaseChanged = Signal.new() :: Signal.Signal<ArenaPhase>
ChestArenaController.Cue = Signal.new() :: Signal.Signal<Types.ArenaCue>
ChestArenaController.Revealed = Signal.new() :: Signal.Signal<()>
ChestArenaController.Finished = Signal.new() :: Signal.Signal<ArenaOutcome>

local player = Players.LocalPlayer
local current: Playback? = nil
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

local function giveBack(p: Playback)
	local saved = p.saved
	p.saved = nil
	pcall(ArenaAudio.StopAll)
	local scene = p.scene
	local fx = p.fx
	if scene then
		if fx then
			pcall(ArenaFx.Reset, fx, scene)
		end
		pcall(ChestAura.OffAll)
		pcall(ArenaScene.Hide, scene)
		-- Lumières d'ambiance rendues à leur intensité (souffles retenus).
		for light, base in p.lightBase do
			pcall(function()
				light.Brightness = base
			end)
		end
		pcall(function()
			scene.grade.Brightness = 0
		end)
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

local function preparePlan(request: ArenaRequest): ChestPlan
	local winner = request.winner
	local rarity = winner.rarity
	local chestRarity = R.ChestRarity(request)
	local rawSeed: unknown = request.seed
	local seed = if typeof(rawSeed) == "number" and rawSeed == rawSeed then math.floor(rawSeed) else newSeed()
	local count = ChestArena.SlotCount
	local decoys: { Types.ArenaItem } = {}
	if typeof(request.decoys) == "table" then
		for _, item in request.decoys :: { Types.ArenaItem } do
			if validItem(item) then
				table.insert(decoys, item)
			end
		end
	end
	if #decoys == 0 then
		local odds = R.OddsFor(request.kind, request.ice)
		decoys = R.PickDecoys(R.DecoyPool(odds, winner.id), odds, count - 1, seed)
	end
	local slots, winIndex = R.Layout(winner, decoys, count, seed + 1)
	return {
		request = request,
		rarity = rarity,
		chestRarity = chestRarity,
		startLook = R.Look(request, chestRarity),
		endLook = R.EndLook(request, chestRarity),
		color = ChestArena.RarityGlow[rarity] or ChestArena.RarityGlow.Common,
		slots = slots,
		winIndex = winIndex,
		seed = seed,
	}
end

local function timelineFor(p: Playback, rarity: string, first: boolean): Timeline
	local o = p.opts
	if o.reduced then
		return R.Timeline(rarity, { reduced = true })
	end
	if #p.queue > 1 or o.fast or o.short then
		local special = if o.short and not o.fast and #p.queue == 1 then ChestArena.Chain.shortSpecial else 0
		return R.ChainTimeline(rarity, first, special)
	end
	return R.Timeline(rarity)
end

-- Déroulé courant : repères, roue, curseur ; `t0` = première valeur de t (repères d'avant ignorés).
local function useTimeline(p: Playback, timeline: Timeline, static: boolean?)
	p.timeline = timeline
	local plan = p.plan
	local direction = if plan.seed % 2 == 0 then 1 else -1
	p.wheel = R.WheelProfile(timeline, plan.winIndex, ChestArena.SlotCount, direction, 0, static or p.opts.reduced)
	p.events = R.Events(timeline, ChestArena.SlotCount)
	p.cursor = 1
	p.lastT = -1e-6
	p.phase = nil
	p.revealed = false
	p.ringAt = nil
	p.heroShown = false
	p.colorKey = ""
	p.chestKey = ""
	table.clear(p.slotKeys)
	table.clear(p.shakes)
	table.clear(p.fovKicks)
	p.burstSoundOk = false
end

-- Met les objets du coffre sur les socles (cachés jusqu'à leur sortie du coffre).
local function applySlots(p: Playback, scene: Scene)
	for index, display in scene.slots do
		local entry = p.plan.slots[index]
		if entry then
			ArenaScene.SetItem(display, entry.item, ChestArena.Neutral) -- caché jusqu'à sa sortie du coffre
		else
			ArenaScene.ShowItem(display, false)
		end
	end
end

-- ===== Mise en place (sous l'écran noir) =====

-- CameraChest cadrée sur le coffre posé (ChestArenaRules.ChestView : coffre entier, format de la fenêtre).
local function chestViewFor(scene: Scene, chest: ChestRig): CFrame
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(16, 9)
	local aspect = if size.Y > 0 then size.X / size.Y else nil
	return R.ChestView(scene.markers.CameraChest, scene.markers.ChestSpot, chest.metrics, aspect)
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
	ArenaScene.SetLook(scene, p.plan.startLook)
	ArenaScene.SetRarityColor(scene, ChestArena.Neutral)
	ArenaScene.SetLowQuality(scene, p.opts.low)
	local chest = ArenaScene.Chest(scene, p.plan.chestRarity)
	p.chest = chest
	p.chestView = chestViewFor(scene, chest)
	p.heroFit = nil
	ArenaScene.LightChest(chest, nil, 0)
	ChestAura.Off(chest)
	-- Sons d'explosion du lot préchauffés dès maintenant (≥ 4 s avant le premier) : départ net, sans clic.
	local rarities: { string } = {}
	for _, request in p.queue do
		local rarity = request.winner.rarity
		if not table.find(rarities, rarity) then
			table.insert(rarities, rarity)
		end
	end
	pcall(ArenaAudio.PrepareBurst, rarities)
	applySlots(p, scene)
	local dustOn = p.opts.effects ~= 2 and not p.opts.reduced
	for _, e in scene.dust do
		e.Rate = if p.opts.low then ChestArena.Particles.dustRate / 2 else ChestArena.Particles.dustRate
		e.Enabled = dustOn
	end
	scene.flash.Brightness = 0
	scene.winnerLight.Brightness = 0
	table.clear(p.lightBase)
	for _, light in scene.rarityLights do
		p.lightBase[light] = light.Brightness
	end
	takeOver(p, camera)
	ArenaScene.Show(scene, camera)
	ArenaLight.Begin(p.opts.low)
end

-- ===== « Passer » =====

local function switchToSkip(p: Playback, now: number)
	p.skipped = true
	p.skipAt = nil
	pcall(ArenaAudio.StopAll)
	local scene = p.scene
	local fx = p.fx
	if scene and fx then
		ArenaFx.Reset(fx, scene)
		for _, ray in scene.rays do
			ray.Transparency = 1
		end
	end
	useTimeline(p, R.SkipTimeline(p.plan.rarity), true)
	p.sceneAt = now
end

-- ===== Rendu =====

local function ease(name: string, x: number): number
	return R.Ease(name, x)
end

local function window(t: number, a: number, b: number): number
	return math.clamp((t - a) / math.max(b - a, 1e-6), 0, 1)
end

local function addShake(p: Playback, t: number, duration: number, amplitude: number, oscillations: number)
	if not p.opts.reduced and amplitude > 0 then
		table.insert(p.shakes, { at = t, duration = duration, amplitude = amplitude, oscillations = oscillations })
	end
end

local function addKick(p: Playback, t: number, amount: number, duration: number)
	if not p.opts.reduced then
		table.insert(p.fovKicks, { at = t, amount = amount, duration = duration })
	end
end

local function winnerDisplay(p: Playback, scene: Scene): ArenaScene.ItemDisplay
	return scene.slots[p.plan.winIndex]
end

-- Point de l'objet gagné (au-dessus de son socle, levé pendant la plongée).
local function winnerPoint(p: Playback, scene: Scene, t: number): Vector3
	local display = winnerDisplay(p, scene)
	local top = (display.plinth:GetPivot() * CFrame.new(display.spot)).Position
	local tl = p.timeline
	local lift = ChestArena.Items.heroLift * ease("OutCubic", window(t, tl.stopAt, tl.burstAt))
	return top + Vector3.new(0, 0.5 + ChestArena.ItemHover + lift, 0)
end

-- Œil du gros plan. Dès l'arrêt de la roue (objet gagné à sa place), calculé UNE fois par coffre pour que la caisse
-- entière tienne sous l'objet (ChestArenaRules.HeroFit, Play 2 du 2026-12-11) ; avant : repli d'origine.
local function heroEye(p: Playback, scene: Scene, item: Vector3, t: number): Vector3
	local c = ChestArena.Camera
	local marker = scene.markers[ChestArena.Assets.HeroMarker]
	local toward = if marker then marker.Position else scene.markers.CameraZoom.Position
	local fit = p.heroFit
	local chest = p.chest
	if fit == nil and chest and t >= p.timeline.stopAt then
		local final = winnerPoint(p, scene, p.timeline.burstAt)
		local camera = Workspace.CurrentCamera
		local size = if camera then camera.ViewportSize else Vector2.new(16, 9)
		local aspect = if size.Y > 0 then size.X / size.Y else nil
		local distance, below = R.HeroFit(final, toward, scene.markers.ChestSpot, chest.metrics, c.diveFov, aspect)
		fit = { distance = distance, below = below }
		p.heroFit = fit
	end
	if fit then
		return R.HeroEye(item, toward, fit.distance, fit.below)
	end
	if marker then
		-- Repère de l'Art : sa direction, ramené au gros plan (planche du 2026-12-11).
		return R.ClampEye(item, marker.Position, c.heroDistance + c.heroBelow)
	end
	return R.HeroEye(item, toward, c.heroDistance, c.heroBelow)
end

local function orbitAround(cf: CFrame, pivot: Vector3, degrees: number): CFrame
	if degrees == 0 then
		return cf
	end
	return CFrame.new(pivot) * CFrame.Angles(0, math.rad(degrees), 0) * CFrame.new(-pivot) * cf
end

local function cameraAt(p: Playback, scene: Scene, t: number): (CFrame, number)
	local m = scene.markers
	local c = ChestArena.Camera
	local f = scene.fov
	local tl = p.timeline
	local tr = tl.trunk
	local start: CFrame = m.CameraStart
	local chestView: CFrame = p.chestView
	local wide = chestView:Lerp(start, c.wideMix)
	local item = winnerPoint(p, scene, t)
	local eye = heroEye(p, scene, item, t)
	local hero = R.RevealFrame(eye, item, c.diveFov)
	if p.opts.reduced then
		-- Caméra qui coupe : coffre, plan large, révélation.
		if t < tr.itemsOut then
			return chestView, f.Chest
		elseif t < tl.stopAt then
			return wide, f.Start
		end
		return hero, c.diveFov
	end
	local cf: CFrame
	local fov: number
	if t >= tl.burstAt then
		cf = hero
		fov = c.diveFov
		-- Présentation (Commun à Épique) : la caméra s'approche doucement de l'objet, et le reste à la révélation.
		if tl.showcaseAt < tl.revealAt then
			fov -= ChestArena.Showcase.fovPush * ease("InOutSine", window(t, tl.showcaseAt, tl.revealAt))
		end
		if t >= tl.revealAt then
			-- Respiration de la révélation : orbite ± et champ ± (InOut Sine).
			local x = math.sin(2 * math.pi * (t - tl.revealAt) / c.revealPeriod)
			cf = orbitAround(hero, item, c.revealOrbit * x)
			fov += c.revealFov * x
		end
		local slow = R.Slowmo(tl, t)
		fov += c.slowmoFov * (1 - slow) / (1 - ChestArena.SlowmoScale)
	elseif t >= tl.stopAt then
		-- Plongée en arc ; le regard finit sur le cadrage de révélation (objet un peu au-dessus du centre).
		local k = ease("OutQuint", window(t, tl.stopAt, tl.burstAt))
		local aim = hero.Position + hero.LookVector * (item - eye).Magnitude
		cf = R.DiveFrame(wide, eye, aim, k, c.diveArc, c.diveRoll)
		fov = f.Start + (c.diveFov - f.Start) * k
	elseif tr.swap > 0 and t < tr.itemsOut then
		-- Lot : de la révélation précédente au coffre qui redescend.
		local from = p.swapFrom or wide
		local k = ease("InOutSine", window(t, 0, tr.impact))
		cf = from:Lerp(chestView, k)
		fov = p.swapFov + (f.Chest - p.swapFov) * k
	elseif t < tr.lid then
		local k = ease("InOutSine", window(t, tr.dropStart, tr.lid))
		cf = start:Lerp(chestView, k)
		local approachFrom = if #tr.rattles > 0 then tr.rattles[1] else tr.squash
		local a = ease("InOutSine", window(t, approachFrom, tr.lid))
		fov = f.Start + (c.approachFov - f.Start) * a
	else
		local k = ease("OutCubic", window(t, tr.itemsOut, tr.itemsDone))
		cf = chestView:Lerp(wide, k)
		local lidFov = c.approachFov
			- c.lidKick * ease("OutQuint", window(t, tr.lid, tr.lid + c.lidKickSeconds))
			+ c.lidBreath * ease("OutQuint", window(t, tr.lid + c.lidKickSeconds, tr.lid + c.lidBreathSeconds))
		fov = lidFov + (f.Start - lidFov) * k
		-- Orbite lente pendant la roue, qui revient face au socle de devant à l'arrêt.
		local x = window(t, tr.wheel, tl.stopAt)
		cf = orbitAround(cf, m.RingCenter.Position, c.orbitDeg * math.sin(math.pi * x))
	end
	-- À-coups de champ (marches) et secousses (impact, tremblements, marches dès l'or, explosion, coup final).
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

-- Coffre : pose du tronc commun ; lot : l'ancien coffre (s'il est différent) s'envole pendant le Swap.
local function poseChest(p: Playback, scene: Scene, t: number)
	local chest = p.chest :: ChestRig
	local tr = p.timeline.trunk
	local rest: CFrame = scene.markers.ChestSpot
	local function place(rig: ChestRig, pose: ChestArenaRules.Pose)
		local body = rest
			* CFrame.new(pose.px, pose.py, pose.pz)
			* CFrame.Angles(math.rad(pose.rx), math.rad(pose.ry), math.rad(pose.rz))
		rig.model:PivotTo(body)
		local lid = rig.lid
		if lid then
			lid:PivotTo(body * rig.hingeLocal * CFrame.Angles(math.rad(pose.lid), 0, 0) * rig.lidRestLocal)
		end
	end
	local pose = R.TrunkPose(tr, t, p.opts.reduced, p.pose)
	local previous = p.prevChest
	if previous and previous ~= chest and tr.swap > 0 and t < tr.swap then
		place(previous, pose)
		pose.py, pose.lid, pose.rx, pose.rz = ChestArena.DropHeight, 0, 0, 0
	elseif previous and previous ~= chest and t >= tr.swap then
		previous.model:PivotTo(scene.chestHome)
		p.prevChest = nil
	end
	place(chest, pose)
	-- Lueur du coffre : filet blanc aux tremblements, pleine à l'ouverture, couleur de l'escalier ensuite.
	local level = 0
	for index, at in tr.rattles do
		if t >= at then
			level = 0.15 * index
		end
	end
	if t >= tr.squash and t < tr.lid then
		level *= 0.7 -- on retient son souffle
	end
	if t >= tr.lid then
		level = 1
	end
	if tr.swap > 0 and t < tr.swap then
		level = 0
	end
	local color = R.ClimbColor(p.timeline, t, os.clock(), p.opts.reduceFlashes, p.opts.reduced)
	-- Révélation : lit Neon assombri et lumière du lit baissée (Play 2 : Commun vert fluo, Divin brûlé).
	local reveal = R.RevealLevel(p.timeline, t)
	if reveal > 0 then
		color = R.RevealDim(color, reveal)
		level *= 1 - ChestArena.RevealLight.lidDim * reveal
	end
	local key = string.format("%.2f|%s", level, color:ToHex())
	if key ~= p.chestKey then
		p.chestKey = key
		ArenaScene.LightChest(chest, if level > 0 then color else nil, level)
	end
	-- Brillance de la peau (dès la pose, plus forte à l'ouverture) et teintes irisées (MET_ColorCycle).
	local o = p.opts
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

-- Socles, objets en vol, roue, couleurs des socles, objet gagné en 3D.
local function placeItems(p: Playback, scene: Scene, t: number, now: number)
	local tl = p.timeline
	local tr = tl.trunk
	local count = #scene.slots
	local ring: CFrame = scene.markers.RingCenter
	local radius = ChestArena.RingRadius
	local chain = tl.mode == "Chain"
	local stagger = if chain then ChestArena.Chain.itemStagger else ChestArena.Items.stagger
	local arc = if chain then ChestArena.Chain.itemArc else ChestArena.Items.arc
	local chest = p.chest :: ChestRig
	local origin = scene.markers.ChestSpot:PointToWorldSpace(chest.burst)
	-- Socles : sous le sol, puis montent pendant la sortie des objets ; lot : redescendent pendant le Swap.
	local rise: number
	if tr.swap > 0 and t < tr.itemsOut then
		rise = 1 - ease("InQuad", window(t, 0, tr.swap))
	else
		rise = ease("OutCubic", window(t, tr.itemsOut, tr.itemsLand))
	end
	local yOffset = -(ChestArena.RiseDepth + 3) * (1 - rise)
	local angle = R.WheelAngleAt(p.wheel, t)
	local climb = R.ClimbAt(tl, t)
	local stepRank = if climb.step > 0 then R.Rank(tl.steps[climb.step].rarity) else 0
	local winnerRarity = p.plan.rarity
	local swapping = tr.swap > 0 and t < tr.itemsOut
	local camera = Workspace.CurrentCamera
	local camEye = if camera then camera.CFrame.Position else ring.Position
	local swayAmp = if p.opts.reduced then 0 else ChestArena.Medallion.sway
	for index, display in scene.slots do
		local entry = p.plan.slots[index]
		local offset = R.SlotOffset(index, count, radius, angle)
		local position = ring:PointToWorldSpace(offset + Vector3.new(0, yOffset, 0))
		display.plinth:PivotTo(CFrame.new(position) * ring.Rotation)
		local isWinner = index == p.plan.winIndex
		local u, scale = R.ItemFlight(tr, index, t, stagger)
		local top = (display.plinth:GetPivot() * CFrame.new(display.spot)).Position + Vector3.new(0, 0.5, 0)
		local visible = u ~= nil and not swapping and not (isWinner and t >= tl.stopAt)
		if visible then
			local at = if (u :: number) < 1 then R.Arc(origin, top, u :: number, arc) else top
			at += Vector3.new(0, ChestArena.ItemHover, 0)
			-- Médaillon tourné vers la caméra, qui se balance doucement (tourner sur lui-même montrerait sa tranche).
			local sway = swayAmp * math.sin(2 * math.pi * now / ChestArena.Items.spinSeconds + index)
			ArenaScene.PlaceItem(display, at, camEye, sway, scale)
		end
		ArenaScene.ShowItem(display, visible)
		-- Couleur et éclat : neutres avant l'escalier ; puis rareté de l'objet ; pâles quand dépassés.
		local rank = if entry then R.Rank(entry.item.rarity) else 0
		local fade = 0
		if climb.step > 0 and rank < stepRank then
			fade = ChestArena.Climb.passedFade
		end
		if t >= tl.climbEnd and entry and entry.item.rarity ~= winnerRarity then
			fade = math.max(fade, ChestArena.Climb.passedFade)
		end
		if t >= tl.stopAt and not isWinner then
			fade = 0.6
		end
		local colored = t >= tl.climbStart and entry ~= nil
		local key = string.format(
			"%s|%s|%.2f",
			tostring(visible),
			if colored then (entry :: SlotEntry).item.rarity else "N",
			fade
		)
		if key ~= p.slotKeys[index] then
			p.slotKeys[index] = key
			local color = if colored
				then ChestArena.RarityGlow[(entry :: SlotEntry).item.rarity] or ChestArena.Neutral
				else ChestArena.Neutral
			ArenaScene.TintItem(display, color, fade)
		end
	end
	-- Objet gagné en 3D : dès l'arrêt de la roue (plongée), tourne sur lui-même (ralenti compris).
	if t >= tl.stopAt then
		if not p.heroShown then
			p.heroShown = true
			ArenaScene.Hero(scene, p.plan.request.winner, p.plan.color)
		end
		local hero = scene.hero
		if hero then
			local item = winnerPoint(p, scene, t)
			local eye = heroEye(p, scene, item, t)
			local target = R.RevealItemSize((eye - item).Magnitude, ChestArena.Camera.diveFov)
			-- Part de la taille du médaillon du socle (aucun saut à l'arrêt), finit à la taille du gros plan.
			local from = ChestArena.Medallion.diameter
			local size = from + (target - from) * ease("OutCubic", window(t, tl.stopAt, tl.burstAt))
			local turn = p.fxClock * 2 * math.pi / ChestArena.Items.spinSeconds
			-- Modèle 3D : un tour en spinSeconds ; médaillon : balancement (un tour complet montrerait sa tranche).
			local spin = if p.opts.reduced
				then 0
				elseif hero.medallion then math.rad(ChestArena.Medallion.sway) * math.sin(turn)
				else turn
			local face = CFrame.lookAt(item, Vector3.new(eye.X, item.Y, eye.Z))
			ArenaScene.PlaceHero(hero, face * CFrame.Angles(0, spin, 0), size)
		end
	end
	-- Tic à chaque objet qui passe devant la caméra (au plus un toutes les 45 ms).
	if t > tr.wheel and t < tl.stopAt and not p.opts.reduced then
		local front = R.FrontSlot(angle, count)
		if front ~= p.lastFront then
			p.lastFront = front
			if now - p.lastTickAt >= TICK_GAP then
				p.lastTickAt = now
				ArenaAudio.Play(
					"WheelTick",
					1 + 0.3 * R.WheelSpeedAt(p.wheel, t) / math.max(math.abs(p.wheel.omega), 1e-3)
				)
			end
		end
	end
end

-- Couleur de la grotte, souffles retenus, colonne, anneau, onde d'obsidienne, lumières, rayons, aurore.
local function lights(p: Playback, scene: Scene, fx: Fx, t: number, now: number, slow: number)
	local tl = p.timeline
	local tr = tl.trunk
	local o = p.opts
	local color = R.ClimbColor(tl, t, now, o.reduceFlashes, o.reduced)
	local blending = R.ClimbAt(tl, t).blend < 1
	local key = color:ToHex()
	if key ~= p.colorKey and (blending or now - p.lastColorAt >= CYCLE_GAP) then
		p.colorKey = key
		p.lastColorAt = now
		ArenaScene.SetRarityColor(scene, color)
	end
	-- Souffle retenu : lumières et sons baissent.
	local dim = R.DimLevel(tl, t, o.reduceFlashes)
	scene.grade.Brightness = -0.3 * dim
	for light, base in p.lightBase do
		light.Brightness = R.RarityLightLevel(base, dim)
	end
	ArenaAudio.Duck(1 - 0.8 * dim)
	-- Colonne de lumière : du couvercle à l'arrêt de la roue.
	local columnAlpha = window(t, tr.lid, tr.lid + 0.1) * (1 - window(t, tl.stopAt, tl.stopAt + 0.3)) * (1 - dim)
	if tr.swap > 0 and t < tr.lid then
		columnAlpha = 0
	end
	local base = scene.markers.ChestSpot.Position + Vector3.new(0, 1.5, 0)
	ArenaFx.Column(fx, base, color, columnAlpha, math.sin(now * 4))
	-- Anneau de couleur au sol (marches, givre, onde de choc).
	local ringAt = p.ringAt
	if ringAt then
		local k = (t - ringAt) / p.ringSeconds
		local center =
			Vector3.new(scene.markers.ChestSpot.Position.X, scene.origin.Position.Y, scene.markers.ChestSpot.Position.Z)
		if k >= 1 then
			p.ringAt = nil
			ArenaFx.Wave(fx, center, 0, p.ringColor, 0)
		else
			ArenaFx.Wave(fx, center, 2 + ease("OutCubic", k) * (p.ringRadius - 2), p.ringColor, 1 - k)
		end
	end
	-- Onde d'obsidienne (7e marche) ; lot : la grotte revient à son look de départ pendant le Swap.
	local plan = p.plan
	if plan.endLook ~= plan.startLook then
		local last = tl.steps[#tl.steps]
		if last and last.rarity == "Limited" and t >= last.start then
			local k = window(t, last.start, last.start + math.min(ChestArena.Climb.obsidianSeconds, last.duration))
			ArenaScene.SpreadLook(scene, plan.endLook, ArenaScene.LookRadius(scene) * k)
		end
	end
	if tr.swap > 0 and t < tr.swap and scene.spreadLook ~= plan.startLook then
		ArenaScene.SpreadLook(scene, plan.startLook, ArenaScene.LookRadius(scene) * window(t, 0, tr.swap))
	elseif tr.swap > 0 and t >= tr.swap and scene.look ~= plan.startLook and t < tl.climbStart then
		ArenaScene.SetLook(scene, plan.startLook)
	end
	-- Lumière de l'objet gagné et éclair.
	local item = winnerPoint(p, scene, t)
	if t >= tl.stopAt then
		scene.fxPart.CFrame = CFrame.new(item)
		scene.winnerLight.Color = R.StepColor(plan.rarity, now, o.reduced)
		scene.winnerLight.Brightness = 1.5 * ease("Smooth", window(t, tl.stopAt, tl.burstAt))
	else
		scene.winnerLight.Brightness = 0
	end
	local flash = R.FlashProfile(plan.rarity, o.reduceFlashes)
	local since = t - tl.burstAt
	local level = R.FlashAt(flash, since)
	local hitAt = if tl.special > 0 then R.SpecialHitAt(tl) else math.huge
	if t >= hitAt then
		local hit = if o.reduceFlashes then ChestArena.Flash.reducedPeak else ChestArena.Flash.specialHit
		level = math.max(level, hit * (1 - window(t, hitAt, hitAt + 0.4)))
	end
	scene.flash.Brightness = level
	-- Blanc seulement pendant Flash.whiteSeconds après l'explosion (quelques images), puis couleur de la rareté.
	scene.flash.Color = if R.FlashWhite(flash, since) and t < hitAt then Color3.new(1, 1, 1) else plan.color
	-- Rayons de l'explosion (dans le plan de l'image, autour de l'objet) ; séquence spéciale : orbiteurs.
	local camera = Workspace.CurrentCamera
	local recipe = R.TimingFor(plan.rarity).recipe
	local raysEnd = math.min(tl.specialAt, tl.burstAt + 0.9)
	local n = math.min(R.TimingFor(plan.rarity).rays, #scene.rays)
	if tl.special > 0 and t >= tl.specialAt then
		local x = window(t, tl.specialAt, tl.revealAt)
		if o.effects == 2 then
			x = 1
		end
		ArenaFx.Orbiters(scene, recipe, item, x, p.fxClock, plan.color, o.reduced)
	elseif since >= 0 and t < raysEnd and camera and o.effects ~= 2 then
		local e = window(t, tl.burstAt, raysEnd)
		local right = camera.CFrame.RightVector
		local up = camera.CFrame.UpVector
		local soft = o.reduceFlashes
		local spin = if o.reduced then 0 else (p.fxClock * (if recipe == "Prism" then 1.6 else 0.6))
		local reach = if soft then 3 + 3 * e else 2 + 10 * (1 - (1 - e) ^ 3)
		local transparency = if soft then 0.6 + 0.4 * e else 0.1 + 0.9 * e ^ 1.5
		local rayColor = if R.FlashWhite(flash, since) then plan.color:Lerp(Color3.new(1, 1, 1), 0.3) else plan.color
		for index, ray in scene.rays do
			if index <= n then
				local a = (index / n) * 2 * math.pi + spin
				local dir = right * math.cos(a) + up * math.sin(a)
				local len = reach * (if index % 2 == 0 then 0.7 else 1)
				ray.Size = Vector3.new(0.22, 0.22, len)
				ray.CFrame = CFrame.lookAt(item + dir * (0.8 + len / 2), item + dir * (1 + len))
				if recipe == "Prism" then
					local colors = ChestArena.Cycles.Divine.colors
					ray.Color = colors[(index - 1) % #colors + 1]
				else
					ray.Color = rayColor
				end
				ray.Transparency = transparency
			else
				ray.Transparency = 1
			end
		end
	else
		for _, ray in scene.rays do
			if ray.Transparency < 1 then
				ray.Transparency = 1
			end
		end
	end
	-- Aurore (Divin) : à l'explosion, puis elle descend sur l'objet pendant la séquence spéciale.
	if recipe == "Prism" and not o.low and o.effects ~= 2 and t >= tl.burstAt then
		local ceiling = scene.markers.HaloCenter.Position + Vector3.new(0, 6, -10)
		local descend = if tl.special > 0 then window(t, tl.specialAt, tl.specialAt + tl.special * 0.8) else 0
		local fade = 1 - 0.5 * window(t, tl.revealAt, tl.revealAt + 1)
		ArenaFx.Aurora(fx, ceiling, item, window(t, tl.burstAt, tl.burstAt + 0.3) * fade, descend, p.fxClock)
	else
		ArenaFx.Aurora(fx, Vector3.zero, Vector3.zero, 0, 0, 0)
	end
	-- Braises (séquence spéciale du Mythique), jusqu'au coup final.
	local embers = recipe == "Shock" and tl.special > 0 and t >= tl.specialAt and t < hitAt and o.effects ~= 2
	ArenaFx.Embers(fx, if embers then (if o.effects == 1 or o.low then 12 else 30) else 0)
	ArenaFx.SetTimeScale(fx, scene, slow)
	if tl.slowmo > 0 and since >= 0 and since < tl.slowmo then
		ArenaAudio.SetMuffle((1 - slow) / (1 - ChestArena.SlowmoScale))
	else
		ArenaAudio.SetMuffle(0)
	end
end

local function ambient(p: Playback, scene: Scene, t: number, now: number, dt: number)
	if p.opts.reduced then
		return
	end
	local speed = 1 + 5 * R.WheelSpeedAt(p.wheel, t) / math.max(math.abs(p.wheel.omega), 1e-3)
	p.haloAngle = (p.haloAngle + dt * speed * 2 * math.pi / ChestArena.HaloTurnSeconds) % (2 * math.pi)
	local halo = scene.halo
	if halo then
		local hc: CFrame = scene.markers.HaloCenter
		halo.target:PivotTo(hc * CFrame.Angles(0, 0, p.haloAngle) * hc:Inverse() * halo.rest)
	end
	for index, f in scene.floats do
		local phase = if index % 2 == 0 then math.pi else 0
		local y = ChestArena.FloatAmplitude * math.sin(2 * math.pi * now / ChestArena.FloatPeriod + phase)
		f.target:PivotTo(f.rest + Vector3.new(0, y, 0))
	end
end

-- Repère ponctuel franchi : son, vibration, particules, secousse.
local function onEvent(p: Playback, scene: Scene, fx: Fx, ev: TimedEvent, t: number)
	local o = p.opts
	local tl = p.timeline
	local name = ev.name
	local index = ev.index or 1
	local plan = p.plan
	cue(p, name)
	if name == "WhooshIn" then
		ArenaAudio.Play("WhooshIn")
	elseif name == "IceCrack" then
		ArenaAudio.Play("IceCrack")
		haptic("IceCrack")
	elseif name == "CaveIn" then
		ArenaAudio.Loop("CaveAmbience", 1)
	elseif name == "SwapOut" then
		ArenaAudio.Play("ItemWhoosh", 0.8)
	elseif name == "ChestDrop" then
		ArenaAudio.Play("ChestDrop")
	elseif name == "Impact" then
		ArenaAudio.Play("ChestImpact")
		haptic("Impact")
		addShake(p, t, 0.15, ChestArena.Camera.impactShake, 2)
		if o.effects ~= 2 then
			scene.chestEmitterAttachment.WorldPosition = scene.markers.ChestSpot.Position
			scene.chestEmitter.Color = ColorSequence.new(Color3.fromHex("EAF6FF"))
			scene.chestEmitter:Emit(if o.effects == 1 then 3 else 8)
		end
	elseif name == "Rattle" then
		ArenaAudio.Play("ChestRattle", 1 + 0.12 * (index - 1))
		haptic(`Rattle{math.clamp(index, 1, 3)}`)
		addShake(p, t, 0.12, ChestArena.Camera.rattleShake[index] or 0, 2)
		if index == 1 then
			ArenaAudio.Loop("Pulse", 0.6)
		end
	elseif name == "LidBurst" then
		ArenaAudio.Play("LidBurst")
		haptic("Lid")
		local chest = p.chest
		if o.effects ~= 2 and chest then
			scene.chestEmitterAttachment.WorldPosition = scene.markers.ChestSpot:PointToWorldSpace(chest.burst)
			scene.chestEmitter.Color = ColorSequence.new(ChestArena.Neutral)
			scene.chestEmitter:Emit(if o.effects == 1 or o.low then 8 else 20)
		end
	elseif name == "ItemsOut" then
		ArenaAudio.Play("ItemWhoosh")
	elseif name == "ItemLand" then
		local semitone = SCALE[(index - 1) % #SCALE + 1]
		ArenaAudio.Play("ItemLand", 2 ^ (semitone / 12))
		if index % 2 == 0 then
			haptic("ItemLand")
		end
	elseif name == "WheelStart" then
		ArenaAudio.Loop("WheelSpin", 0.8)
		hapticRamp("WheelRumble", tl.climbStart - tl.trunk.wheel)
	elseif name == "Hold" then
		if ev.rarity == "Limited" then
			ArenaAudio.Play("DeepIceGroan")
			haptic("Groan")
		end
	elseif name == "Step" then
		local rarity = ev.rarity or plan.rarity
		ArenaAudio.Play("ColorStep", 2 ^ ((index - 1) * 2 / 12))
		haptic("Heartbeat", math.clamp(0.8 + 0.05 * index, 0, 1))
		addKick(p, t, ChestArena.Camera.stepKick, ChestArena.Camera.stepBreath)
		if R.Rank(rarity) >= 4 then
			addShake(p, t, 0.15, ChestArena.Camera.stepShake, 2)
		end
		p.ringAt = t
		p.ringColor = R.StepColor(rarity, os.clock(), o.reduced)
		p.ringRadius = ChestArena.Climb.waveRadius
		p.ringSeconds = ChestArena.Climb.waveSeconds
		if rarity == "Limited" and plan.endLook ~= plan.startLook then
			ArenaAudio.Play("ObsidianSpread")
			haptic("ObsidianRoll")
		end
		-- 6 étincelles de la couleur sur le cadre (halo) : une petite émission au-dessus du coffre.
		if o.effects == 0 and not o.low then
			scene.chestEmitterAttachment.WorldPosition = scene.markers.HaloCenter.Position
			scene.chestEmitter.Color = ColorSequence.new(p.ringColor)
			scene.chestEmitter:Emit(6)
		end
	elseif name == "Stop" then
		ArenaAudio.Loop("WheelSpin", 0)
		ArenaAudio.Play("WheelStop")
		haptic("WheelStop")
		ArenaAudio.Play("DiveWhoosh")
		task.delay(0.08, hapticRamp, "Dive", tl.burstAt - tl.stopAt - 0.08)
	elseif name == "Implode" then
		if o.effects ~= 2 then
			ArenaFx.Implode(
				fx,
				winnerPoint(p, scene, t),
				math.floor(R.ParticleCount(plan.rarity, o.effects, o.low) / 2)
			)
		end
	elseif name == "BurstSound" then
		p.burstSoundOk = ArenaAudio.Burst(tl.sound, plan.rarity)
	elseif name == "Burst" then
		ArenaAudio.Loop("Pulse", 0)
		ArenaAudio.Play("IceShatter")
		local pulses = ChestArena.BurstHaptic[plan.rarity]
		if pulses then
			pcall(Feedback.PlayPulses, pulses, 1)
		end
		local timing = R.TimingFor(plan.rarity)
		local short = tl.mode == "Skip" or tl.mode == "Chain"
		addShake(p, t, if short then 0.25 else 0.4, timing.shake * (if short then 0.6 else 1), 4)
		local count = R.ParticleCount(plan.rarity, o.effects, o.low)
		local item = winnerPoint(p, scene, t)
		local ring = ArenaFx.Burst(fx, scene, timing.recipe, plan.color, count, item, o.reduceFlashes)
		if ring then
			p.ringAt = t
			p.ringColor = plan.color
			p.ringRadius = if timing.recipe == "Shock" then 14 else 7
			p.ringSeconds = if timing.recipe == "Shock" then 0.6 else 0.45
		end
	elseif name == "SoundHit" then
		if o.effects == 0 then
			scene.chestEmitterAttachment.WorldPosition = winnerPoint(p, scene, t)
			scene.chestEmitter.Color = ColorSequence.new(plan.color)
			scene.chestEmitter:Emit(4)
		end
	elseif name == "SpecialIn" then
		ArenaAudio.Play("SpecialIn")
		haptic("SpecialIn")
	elseif name == "SpecialHit" then
		ArenaAudio.Play("SpecialHit")
		haptic("SpecialHit")
		addShake(p, t, 0.25, 0.15, 3)
		if o.effects ~= 2 then
			scene.burstEmitter.Color = ColorSequence.new(plan.color)
			scene.burstEmitter:Emit(math.min(20, R.ParticleCount(plan.rarity, o.effects, o.low)))
		end
	elseif name == "Showcase" then
		-- Présentation : anneau de la couleur au sol, quelques étincelles autour de l'objet, double tap, ding.
		ArenaAudio.Play("Showcase", 1, plan.rarity)
		haptic("Showcase")
		local spec = ChestArena.Showcase
		p.ringAt = t
		p.ringColor = R.StepColor(plan.rarity, os.clock(), o.reduced)
		p.ringRadius = spec.waveRadius
		p.ringSeconds = spec.waveSeconds
		if o.effects ~= 2 then
			local count = spec.sparkles * (if o.effects == 1 then ChestArena.Particles.reducedFactor else 1)
			count *= if o.low then ChestArena.Particles.lowFactor else 1
			scene.chestEmitterAttachment.WorldPosition = winnerPoint(p, scene, t)
			scene.chestEmitter.Color = ColorSequence.new(p.ringColor)
			scene.chestEmitter:Emit(math.max(1, math.floor(count)))
		end
	elseif name == "Reveal" then
		haptic("RevealName")
		ArenaAudio.Play("RevealSting", 1, plan.rarity)
		ArenaAudio.Loop("ItemLoop", 1)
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

local function renderScene(p: Playback, scene: Scene, t: number, now: number, dt: number)
	local fx = p.fx :: Fx
	local tl = p.timeline
	-- Ralenti (et arrêt sur image du coup final de la séquence spéciale).
	local slow = R.Slowmo(tl, t)
	if tl.special > 0 then
		local hit = R.SpecialHitAt(tl)
		if t >= hit and t < hit + 0.2 and not p.opts.reduced then
			slow = 0
		end
	end
	p.fxClock += dt * slow
	ArenaFx.Step(fx, scene, dt * slow)
	poseChest(p, scene, t)
	placeItems(p, scene, t, now)
	-- Repères franchis (après le placement : l'explosion part de la position de l'objet gagné de cette image).
	local events = p.events
	while p.cursor <= #events and events[p.cursor].at <= t do
		local ev = events[p.cursor]
		p.cursor += 1
		if ev.at > p.lastT then
			onEvent(p, scene, fx, ev, t)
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
		local cf, fov = cameraAt(p, scene, t)
		camera.CFrame = cf
		camera.FieldOfView = math.clamp(fov, 20, 80)
	end
	lights(p, scene, fx, t, now, slow)
	ambient(p, scene, t, now, dt)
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

-- Coffre suivant du lot : il redescend à la place de l'ancien (DEC-160 point 5).
local function nextChest(p: Playback, now: number)
	local scene = p.scene :: Scene
	local fx = p.fx :: Fx
	p.index += 1
	p.plan = preparePlan(p.queue[p.index])
	p.prevChest = p.chest
	local chest = ArenaScene.Chest(scene, p.plan.chestRarity)
	p.chest = chest
	p.chestView = chestViewFor(scene, chest)
	p.heroFit = nil
	local previous = p.prevChest
	if previous and previous ~= chest then
		ChestAura.Off(previous) -- l'ancien coffre s'envole éteint
	end
	ArenaScene.HideHero(scene)
	ArenaFx.Reset(fx, scene)
	pcall(ArenaAudio.StopAll)
	local camera = Workspace.CurrentCamera
	p.swapFrom = if camera then camera.CFrame else nil
	p.swapFov = if camera then camera.FieldOfView else scene.fov.Chest
	applySlots(p, scene)
	useTimeline(p, timelineFor(p, p.plan.rarity, false))
	p.sceneAt = now
	p.skipAt = nil
end

-- ===== Boucle =====

local function overlayColor(p: Playback): Color3
	return if p.opts.reduceFlashes then ChestArena.Neutral:Lerp(Color3.new(0, 0, 0), 0.4) else ChestArena.Neutral
end

local function veilColor(p: Playback): Color3
	return if p.opts.reduceFlashes then Color3.new(0, 0, 0) else ChestArena.Neutral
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
		if p.skipRequested then
			p.skipRequested = false
			local action = R.SkipAction({
				t = now - p.sceneAt,
				first = p.index == 1,
				revealed = p.revealed,
				revealedFor = if p.revealed then now - p.revealedAt else 0,
				more = p.index < #p.queue,
				mode = p.timeline.mode,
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
		-- Fondu du « Passer » : la scène continue sous le voile, puis bascule sur la fin.
		local skipAt = p.skipAt
		if skipAt then
			local k = window(now - skipAt, 0, ChestArena.Skip.fade)
			ArenaOverlay.SetVeil(k, veilColor(p))
			if k >= 1 then
				switchToSkip(p, now)
			end
		elseif p.timeline.mode == "Skip" then
			ArenaOverlay.SetVeil(1 - window(now - p.sceneAt, 0, ChestArena.Skip.fade), veilColor(p))
		elseif p.opts.reduced then
			-- Mouvements réduits : changement de plan derrière un fondu au noir (jamais de coupe sèche).
			ArenaOverlay.SetVeil(R.ReducedVeil(p.timeline, now - p.sceneAt), Color3.new(0, 0, 0))
		end
		local t = now - p.sceneAt
		p.t = t
		drawOverlay(p, t)
		renderScene(p, scene, t, now, dt)
		if p.revealed then
			local tl = p.timeline
			if p.index < #p.queue then
				if now - p.revealedAt >= ChestArena.Chain.hold then
					nextChest(p, now)
				end
			else
				local limit = if p.opts.holdAtReveal then ChestArena.RevealHoldMax else tl.total - tl.revealAt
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
		ArenaOverlay.SetVeil(0, veilColor(p))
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
		plan = preparePlan(queue[1]),
		timeline = nil :: any, -- posé par useTimeline juste après
		wheel = nil :: any,
		events = {},
		cursor = 1,
		scene = nil,
		fx = nil,
		chest = nil,
		chestView = ChestArena.Markers.CameraChest,
		heroFit = nil,
		prevChest = nil,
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
		ringAt = nil,
		ringColor = ChestArena.Neutral,
		ringRadius = ChestArena.Climb.waveRadius,
		ringSeconds = ChestArena.Climb.waveSeconds,
		heroShown = false,
		slotKeys = {},
		colorKey = "",
		chestKey = "",
		lastColorAt = 0,
		lastFront = 1,
		lastTickAt = 0,
		haloAngle = 0,
		lightBase = {},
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
	end)
	if not ok then
		warn(`[ChestArena] préchargement : {err}`)
	end
end

function ChestArenaController.GetDebug(): { [string]: any }
	local p = current
	return {
		playing = p ~= nil,
		stage = if p then p.stage else nil,
		phase = if p then p.phase else nil,
		t = if p then p.t else nil,
		rarity = if p then p.plan.rarity else nil,
		chest = if p then p.plan.chestRarity else nil,
		chestSource = if p and p.chest then p.chest.source else nil,
		chestScale = if p and p.chest then p.chest.metrics.scale else nil,
		heroDistance = if p and p.heroFit then p.heroFit.distance else nil,
		heroBelow = if p and p.heroFit then p.heroFit.below else nil,
		look = if p then p.plan.startLook else nil,
		endLook = if p then p.plan.endLook else nil,
		winIndex = if p then p.plan.winIndex else nil,
		index = if p then p.index else nil,
		count = if p then #p.queue else nil,
		mode = if p then p.timeline.mode else nil,
		total = if p then p.timeline.total else nil,
		revealAt = if p then p.timeline.revealAt else nil,
		burstAt = if p then p.timeline.burstAt else nil,
		soundAt = if p then p.timeline.sound.startAt else nil,
		soundFrom = if p then p.timeline.sound.timePosition else nil,
		burstSoundOk = if p then p.burstSoundOk else nil,
		built = ArenaScene.IsBuilt(),
		greybox = if p and p.scene then p.scene.greybox else nil,
		missingSounds = ArenaAudio.MissingIds(),
		hudHidden = if p and p.saved then p.saved.hud ~= nil else nil,
		controlsModule = if p and p.saved then p.saved.controls ~= nil else nil,
		frozen = frozenCheck,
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
	print(
		`[ChestArena] essai {label} : coffre {info.chest}, look {info.look} -> {info.endLook}, place {info.winIndex}/`
			.. `{ChestArena.SlotCount}, mode {info.mode}, objet attendu à {string.format("%.2f", info.revealAt)} s, `
			.. `son à {string.format("%.2f", info.soundAt)} s (lu depuis {string.format("%.2f", info.soundFrom)} s)`
	)
	handle.ChestRevealed:Connect(function(index: number)
		local now = ChestArenaController.GetDebug()
		local frozen = now.frozen or {}
		print(
			`[ChestArena] coffre {index} montré après {string.format("%.2f", os.clock() - started)} s ; peau `
				.. `{now.chest} ({now.chestSource}, échelle {now.chestScale}) ; HUD caché {now.hudHidden} ; gel `
				.. `{frozen.paused}, marche {frozen.walkSpeed}, saut {frozen.jump}`
		)
		local hero = ChestArenaController.GetDebug()
		if hero.heroDistance then
			print(
				`[ChestArena] gros plan : œil à {string.format("%.2f", hero.heroDistance)} studs de l'objet, `
					.. `{string.format("%.2f", hero.heroBelow)} sous lui`
			)
		end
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
	local base: ArenaRequest = { winner = { rarity = "Common" }, kind = "Alpine" }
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
		elseif flag == "obsidian" then
			base.look = "Obsidian"
		elseif key == "kind" then
			base.kind = value
		elseif key == "ice" then
			base.ice = value :: any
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
	if command == "Chests" then
		-- Les 7 peaux de coffre (DEC-160 point 6), chacune avec un objet de sa rareté (brillance au complet).
		task.spawn(function()
			for _, rarity in CHAIN_ALL do
				local r = request(rarity)
				r.chestRarity = rarity :: any
				local handle = ChestArenaController.Play(r, options)
				if handle == nil then
					warn(`[ChestArena] MET_DebugArena : coffre {rarity} refusé`)
					return
				end
				report(handle, `peau {rarity}`)
				handle.Await()
				task.wait(ChestArena.Transition.out + 0.5)
			end
		end)
		return
	end
	if command == "All" then
		-- Les 7 raretés, une ouverture complète après l'autre.
		task.spawn(function()
			for _, rarity in CHAIN_ALL do
				local handle = ChestArenaController.Play(request(rarity), options)
				if handle == nil then
					warn(`[ChestArena] MET_DebugArena : {rarity} refusée`)
					return
				end
				report(handle, rarity)
				handle.Await()
				task.wait(ChestArena.Transition.out + 0.5)
			end
		end)
		return
	end
	if not R.IsRarity(command) then
		warn(`[ChestArena] MET_DebugArena : rareté inconnue « {command} »`)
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
		`[ChestArena] Studio : attribut {attribute} = « Epic », « Limited », « Mythic:reduced », « Lot », « All », `
			.. `« Chests », « Epic:chest=Divine »…`
	)
end

return ChestArenaController
