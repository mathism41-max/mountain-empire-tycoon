--!strict
-- ChestArenaController : met en scène l'ouverture d'UN coffre dans l'arène 3D « grotte de glace » cachée hors de la carte (DEC-133) : transition (écran noir, ligne de lumière), coffre de la rareté qui tombe, respire et s'ouvre, objets en cercle sur leurs socles, roue qui ralentit et s'arrête sur l'objet gagné (tiré par le SERVEUR), zoom, rayons, révélation ; caméra et contrôles toujours rendus. Propriétaire : lead-luau-developer.
-- Contrat : Types/ChestArena ; valeurs : Config/ChestArena ; règles pures : Utilities/ChestArenaRules (testées par
-- tests/unit/ChestArena.spec) ; scène : client/ChestArena/ArenaScene ; transition : client/ChestArena/ArenaOverlay.
--
-- Règles :
-- - Mise en scène SEULEMENT : le résultat arrive déjà tiré (Remote ChestResult -> ChestController -> UI/ChestOpening ->
--   ici). Les leurres du cercle suivent les chances AFFICHÉES du coffre, sans biais. Aucune intention envoyée.
-- - Une ouverture à la fois. Tout est passable : Skip() saute à la révélation ; Skip() pendant la révélation = Close().
-- - Accessibilité : « Réduire les mouvements » (fondus, roue arrêtée d'emblée, caméra qui coupe, ≈ 4 s) ; « Réduire
--   les flashs » (DEC-122 : éclair lent et bas, jamais blanc) ; effets visuels Réduits / Désactivés (particules).
-- - Pendant la scène : caméra Scriptable, contrôles du personnage coupés (ControlModule), invites de proximité
--   coupées, et gel PROPRE à l'arène (BuildController.SetPaused("ChestArena") : construction refusée, personnage figé,
--   paliers de cinématique en attente) ; la levée d'un autre gel (« Cinematic », « Menu »…) ne le lève pas ; tout
--   est RENDU à la fin, en cas d'erreur (pcall à chaque image) et au plus tard RevealHoldMax secondes après la
--   révélation si l'interface n'appelle pas Close().
-- - Le HUD n'est pas caché ici : c'est l'ui-ux qui le fait (UI/ChestOpening), comme pour les bandes.
-- - Éclairage (Play du 2026-12-10, grotte délavée au coucher du soleil) : client/ChestArena/ArenaLight pose
--   l'éclairage propre à la grotte (sans brume, sans les effets d'image du monde) sous l'écran noir, et le rend
--   exactement dans giveBack (fin normale, Close, Skip, erreur).
-- - Révélation (même Play : boîte cadeau gagnante trop grosse, devant le coffre) : la caméra reste au repère
--   CameraZoom et vise un peu sous l'objet gagné (ChestArenaRules.RevealFrame), réduit à Reveal.ScreenHeight de
--   l'image (ChestArenaRules.RevealItemSize).
--
-- API publique (pour l'ui-ux, UI/ChestOpening) :
--   ChestArenaController.Play(request, options?): PlayHandle?  -- nil si refusé (déjà en cours, demande invalide)
--     request : Types/ChestArena.ArenaRequest { winner = { id?, rarity, name?, image?, icon?, category? }, kind?, ice?,
--               chestRarity?, look?, decoys?, seed?, specialSeconds? }
--     options : Types/ChestArena.ArenaOptions { reducedMotion?, reduceFlashes?, visualEffects?, fast?, short?,
--               manualOpen?, holdAtReveal? (défaut true), transition? (défaut true), lowQuality?, revealSound? } ;
--               champ absent : lu dans les Paramètres (SettingsController) et Roblox (GuiService.ReducedMotionEnabled)
--     PlayHandle : { Revealed: Signal<()>, Finished: Signal<ArenaOutcome>, PhaseChanged: Signal<ArenaPhase>,
--                    Await: () -> ArenaOutcome }  -- PhaseChanged : phases de CETTE ouverture seulement (2026-12-10)
--   ChestArenaController.Skip()             -- passer : saute à la révélation ; pendant la révélation : Close()
--   ChestArenaController.OpenNow()          -- manualOpen : le joueur ouvre le coffre (bouton « Ouvrir »)
--   ChestArenaController.Close()            -- quitter l'arène (fondu au noir, caméra et contrôles rendus)
--   ChestArenaController.IsPlaying(): boolean          -- vrai de Play() jusqu'à Finished
--   ChestArenaController.IsRevealed(): boolean         -- la révélation est atteinte (boutons de l'interface)
--   ChestArenaController.Preload()                     -- construit l'arène d'avance (ouverture de la Boutique)
--   ChestArenaController.GetDebug(): { [string]: any }
--   Signaux : PhaseChanged (ArenaPhase), Cue (ArenaCue : repères son et particules), Revealed (), Finished (ArenaOutcome)
--
-- Studio (MET_Debug client) : attribut LOCAL « MET_DebugArena » du joueur (Config.DebugAttribute) :
--   game.Players.LocalPlayer:SetAttribute("MET_DebugArena", "Epic")   -- barre de commande, vue Client
--   Valeur : "<Rareté>[:reduced][:fast][:short][:noflash][:manual][:hold][:obsidian][:kind=Pine][:ice=Epic][:special=2]"
--   ou "Skip", "Open", "Close". Ce qui suit « # » est ignoré (rejouer la même valeur : "Epic#2"). Le serveur peut
--   aussi poser l'attribut (il est répliqué) : changer la valeur à chaque essai.

local GuiService = game:GetService("GuiService")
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
local ArenaLight = require(Client:WaitForChild("ChestArena"):WaitForChild("ArenaLight"))
local ArenaOverlay = require(Client:WaitForChild("ChestArena"):WaitForChild("ArenaOverlay"))
local ArenaScene = require(Client:WaitForChild("ChestArena"):WaitForChild("ArenaScene"))
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(Client:WaitForChild("UI"):WaitForChild("Strings"))

local PromptGate = require(script.Parent:WaitForChild("PromptGate"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type ArenaRequest = Types.ArenaRequest
type ArenaOptions = Types.ArenaOptions
type ArenaOutcome = Types.ArenaOutcome
type ArenaPhase = Types.ArenaPhase
type ArenaLook = Types.ArenaLook
type ArenaCue = Types.ArenaCue
type Timeline = Types.Timeline
type SlotEntry = Types.SlotEntry
type WheelPlan = Types.WheelPlan
type PhaseSpan = Types.PhaseSpan
type Scene = ArenaScene.Scene
type ChestRig = ArenaScene.ChestRig

export type PlayHandle = {
	Revealed: Signal.Signal<()>,
	Finished: Signal.Signal<ArenaOutcome>,
	PhaseChanged: Signal.Signal<ArenaPhase>, -- phases de cette ouverture seulement (le signal global reste)
	Await: () -> ArenaOutcome,
}

type Resolved = {
	reduced: boolean,
	reduceFlashes: boolean,
	effects: number,
	fast: boolean,
	short: boolean,
	manualOpen: boolean,
	holdAtReveal: boolean,
	transition: boolean,
	low: boolean,
	revealSound: boolean,
}

type Saved = {
	cameraType: Enum.CameraType,
	subject: Instance?,
	cframe: CFrame,
	fov: number,
	controls: any, -- ControlModule du PlayerModule de Roblox (module du moteur sans type exporté)
	paused: boolean, -- gel « ChestArena » posé (levé une seule fois par giveBack)
}

type Stage = "In" | "Scene" | "Out" | "OutFade"

type Playback = {
	request: ArenaRequest,
	opts: Resolved,
	timeline: Timeline,
	rarity: string,
	chestRarity: string,
	look: ArenaLook,
	color: Color3,
	slots: { SlotEntry },
	winIndex: number,
	plan: WheelPlan,
	flash: ChestArenaRules.FlashProfile,
	particles: number,
	scene: Scene?,
	chest: ChestRig?,
	stage: Stage,
	stageAt: number,
	sceneAt: number,
	t: number,
	phase: ArenaPhase?,
	waiting: boolean,
	waitStart: number,
	openRequested: boolean,
	skipRequested: boolean,
	skipped: boolean,
	muteBefore: number, -- repères (sons, particules) d'avant cet instant ignorés (après un Skip)
	landCursor: number,
	openCursor: number,
	lastFront: number,
	lastTickAt: number,
	chestLit: boolean,
	itemsShown: boolean,
	dimmed: boolean,
	burstAt: number?,
	zoomStart: number,
	zoomEnd: number,
	raysVisible: boolean,
	revealed: boolean,
	revealedAt: number,
	haloAngle: number,
	cycleAt: number,
	pose: ChestArenaRules.Pose,
	saved: Saved?,
	finishedSignal: Signal.Signal<ArenaOutcome>,
	revealedSignal: Signal.Signal<()>,
	phaseSignal: Signal.Signal<ArenaPhase>,
	outcome: ArenaOutcome?,
	transitionIn: number,
	lineIn: number,
	outSeconds: number,
}

local RENDER_STEP = "MET_ChestArena"
local TICK_GAP = 0.045 -- au plus un tic de roue toutes les 45 ms
local CYCLE_GAP = 0.1 -- teintes animées : 10 fois par seconde
local WHEEL_PEAK = 20 * 0.25 * 0.75 ^ 3 -- vitesse max de ChestArenaRules.WheelEase (a = 1/4)

local ChestArenaController = {}

ChestArenaController.PhaseChanged = Signal.new() :: Signal.Signal<ArenaPhase>
ChestArenaController.Cue = Signal.new() :: Signal.Signal<ArenaCue>
ChestArenaController.Revealed = Signal.new() :: Signal.Signal<()>
ChestArenaController.Finished = Signal.new() :: Signal.Signal<ArenaOutcome>

local player = Players.LocalPlayer
local current: Playback? = nil
local bound = false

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
	-- Champ de l'appelant s'il a le bon type, sinon valeur des Paramètres.
	local function flag(value: unknown, fallback: boolean): boolean
		return if typeof(value) == "boolean" then value else fallback
	end
	local reduced = flag(o.reducedMotion, CinematicRules.IsReduced(robloxReducedMotion(), settings))
	local reduceFlashes = flag(o.reduceFlashes, comfort ~= nil and comfort.reduceFlashes == true)
	local rawEffects: unknown = o.visualEffects
	local effects: number = if typeof(rawEffects) == "number"
		then rawEffects
		else (if comfort then comfort.visualEffects else 0)
	local fast = flag(o.fast, settings ~= nil and settings.chests ~= nil and settings.chests.fastOpen == true)
	local short = flag(o.short, settings ~= nil and settings.cinematics ~= 0)
	local low = flag(o.lowQuality, settings ~= nil and settings.perf == true)
	return {
		reduced = reduced == true,
		reduceFlashes = reduceFlashes == true,
		effects = effects,
		fast = fast == true,
		short = short == true,
		manualOpen = o.manualOpen == true,
		holdAtReveal = o.holdAtReveal ~= false,
		transition = o.transition ~= false,
		low = low == true,
		revealSound = o.revealSound ~= false,
	}
end

-- ===== Sons et repères =====

local function cue(p: Playback, name: string, at: number?)
	if at ~= nil and at < p.muteBefore then
		return
	end
	if name == "Reveal" and not p.opts.revealSound then
		ChestArenaController.Cue:Fire({ name = name, rarity = p.rarity })
		return
	end
	ChestArenaController.Cue:Fire({ name = name, rarity = p.rarity })
	local spec = ChestArena.Sounds[name]
	if spec then
		local tone = if spec.tone == "Reveal" then `Reveal{p.rarity}` else spec.tone
		pcall(Feedback.PlayTone, tone, spec.volume, spec.pitch)
	end
	if name == "Reveal" and ChestArenaRules.Rank(p.rarity) >= ChestArenaRules.Rank("Mythic") then
		local bell = ChestArena.Sounds.Bell
		if bell then
			pcall(Feedback.PlayTone, bell.tone, bell.volume, bell.pitch)
		end
	end
end

-- ===== Caméra, contrôles, invites =====

-- Relecture QA S3-28 (2026-12-11) : PlayerScripts trouvé par sa CLASSE (le nom peut changer) ; le PlayerModule de Roblox
-- n'a pas de classe propre : nom attendu, puis un ModuleScript enfant dont le nom contient « PlayerModule » (variante
-- renommée) et qui expose GetControls ; aucun autre module n'est chargé. Introuvable : une seule
-- ligne dans la sortie, et le gel de BuildController (raison « ChestArena ») reste le filet des contrôles.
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
	if controls == nil and not controlWarned then
		controlWarned = true
		warn(
			"[ChestArena] module des contrôles introuvable : contrôles coupés par le gel de BuildController seulement"
		)
	end
	return controls
end

-- Gel propre à l'arène (raison cumulée avec les autres dans BuildController). Require paresseux : BuildController
-- dépend de modules d'interface qui peuvent, un jour, dépendre de ce contrôleur (pas de cycle au chargement).
-- Correctif du 2026-12-10 (Play, essai Limited) : sans raison de gel, l'ouverture du village (CinematicController
-- .PlayMilestone, qui attend IsPaused()) démarrait PENDANT l'arène et sa levée « [Gel] Cinematic » rendait la main.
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
	-- Le gel d'abord : BuildController mémorise la caméra de jeu (Custom) avant que l'arène la passe en Scriptable,
	-- et la rend après giveBack (ordre inverse) : jamais une caméra Scriptable rendue au joueur.
	setPaused(true)
	local controls = controlModule()
	p.saved = {
		cameraType = camera.CameraType,
		subject = camera.CameraSubject,
		cframe = camera.CFrame,
		fov = camera.FieldOfView,
		controls = controls,
		paused = true,
	}
	camera.CameraType = Enum.CameraType.Scriptable
	if controls then
		pcall(function()
			controls:Disable()
		end)
	end
	-- Relecture QA S3-27 : raison cumulée (Controllers/PromptGate), jamais l'état lu au départ puis réécrit.
	PromptGate.Set(PAUSE_REASON, true)
end

-- Rend la caméra, les contrôles et les invites ; range l'arène. Chaque étape sous pcall : rien ne reste bloqué.
local function giveBack(p: Playback)
	local saved = p.saved
	p.saved = nil
	local scene = p.scene
	if scene then
		pcall(ArenaScene.Hide, scene)
	end
	-- Éclairage du monde rendu tel qu'avant (sans effet si l'arène ne l'avait pas encore pris).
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
end

-- ===== Fin =====

local stopRender: () -> ()
local firePhase: (p: Playback, phase: ArenaPhase) -> ()

local function finish(p: Playback, err: string?)
	if p.outcome ~= nil then
		return
	end
	giveBack(p)
	local outcome: ArenaOutcome = { revealed = p.revealed, skipped = p.skipped, error = err }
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

-- Phase annoncée au signal de CETTE ouverture (handle de Play) puis au signal global ; une erreur d'un abonné de
-- l'ouverture ne coupe pas la scène.
firePhase = function(p: Playback, phase: ArenaPhase)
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
	firePhase(p, "Exit")
end

-- ===== Mise en place (sous l'écran noir) =====

local function setup(p: Playback)
	local camera = Workspace.CurrentCamera
	if camera == nil then
		error("caméra absente")
	end
	local scene = ArenaScene.Get()
	p.scene = scene
	ArenaScene.SetLook(scene, p.look)
	ArenaScene.SetRarityColor(scene, p.color)
	ArenaScene.SetLowQuality(scene, p.opts.low)
	local chest = ArenaScene.Chest(scene, p.chestRarity)
	p.chest = chest
	ArenaScene.LightChest(chest, nil, 0)
	for index, display in scene.slots do
		local entry = p.slots[index]
		if entry then
			local color = ChestArena.RarityGlow[entry.item.rarity] or p.color
			ArenaScene.SetItem(display, entry.item, color)
			display.billboard.Enabled = false
			display.gem.CFrame = display.plinth:GetPivot()
				* CFrame.new(display.spot + Vector3.new(0, 0.5, 0))
				* CFrame.Angles(math.rad(45), 0, math.rad(45))
			display.gem.Transparency = 0.15
			for _, g in display.glow do
				g.Transparency = 0
			end
		end
	end
	local dustOn = p.opts.effects ~= 2 and not p.opts.reduced
	for _, e in scene.dust do
		e.Rate = if p.opts.low then ChestArena.Particles.dustRate / 2 else ChestArena.Particles.dustRate
		e.Enabled = dustOn
	end
	scene.flash.Brightness = 0
	scene.winnerLight.Brightness = 0
	takeOver(p, camera)
	ArenaScene.Show(scene, camera)
	-- Sous l'écran noir : la grotte prend son propre éclairage (rendu dans giveBack, erreur comprise).
	ArenaLight.Begin(p.opts.low)
end

-- ===== Rendu d'un instant t de la scène =====

local function smooth(x: number): number
	local c = math.clamp(x, 0, 1)
	return c * c * (3 - 2 * c)
end

local BEFORE_SPIN: { [string]: boolean } = { Enter = true, Land = true, Idle = true, Open = true, Rise = true }

local function wheelAngle(p: Playback, phase: ArenaPhase, alpha: number): number
	local plan = p.plan
	if phase == "Spin" then
		return ChestArenaRules.WheelAngle(plan, alpha)
	end
	if BEFORE_SPIN[phase] then
		return plan.startAngle
	end
	return plan.startAngle + plan.totalAngle
end

local function winnerPosition(p: Playback, scene: Scene): Vector3
	local display = scene.slots[p.winIndex]
	return display.gem.Position + Vector3.new(0, ChestArena.ItemHover, 0)
end

-- Cadre de la révélation : caméra au repère de zoom de l'Art, objet gagné un peu au-dessus du centre.
local function revealView(p: Playback, scene: Scene, zoom: CFrame, fov: number): CFrame
	return ChestArenaRules.RevealFrame(zoom.Position, winnerPosition(p, scene), fov)
end

local function cameraAt(p: Playback, scene: Scene, span: PhaseSpan, alpha: number, t: number): (CFrame, number)
	local m = scene.markers
	local f = scene.fov
	local start: CFrame = m.CameraStart
	local chestView: CFrame = m.CameraChest
	local zoom: CFrame = m.CameraZoom
	local phase = span.phase
	local early = phase == "Enter" or phase == "Land" or phase == "Idle" or phase == "Open"
	if p.opts.reduced then
		if early then
			return chestView, f.Chest
		elseif phase == "Rise" or phase == "Spin" then
			return start, f.Start
		end
		return revealView(p, scene, zoom, f.Zoom), f.Zoom
	end
	local tl = p.timeline
	if early then
		local land = ChestArenaRules.SpanOf(tl, "Land")
		local open = ChestArenaRules.SpanOf(tl, "Open")
		local from = if land then land.start else 0
		local to = if open then open.start + open.duration else from + 1
		local k = smooth((t - from) / math.max(to - from, 1e-3)) * 0.85
		return start:Lerp(chestView, k), f.Start + (f.Chest - f.Start) * k
	elseif phase == "Rise" then
		local k = smooth(alpha)
		local from = start:Lerp(chestView, 0.85)
		local fovFrom = f.Start + (f.Chest - f.Start) * 0.85
		return from:Lerp(start, k), fovFrom + (f.Start - fovFrom) * k
	elseif phase == "Spin" then
		return start:Lerp(zoom, 0.12 * smooth(alpha)), f.Start
	elseif phase == "Zoom" then
		local k = smooth(alpha)
		local from = start:Lerp(zoom, 0.12)
		return from:Lerp(revealView(p, scene, zoom, f.Zoom), k), f.Start + (f.Zoom - f.Start) * k
	end
	-- Rayons, animation spéciale, révélation : très lente dérive autour de l'objet gagné (part de 0 à la fin du zoom).
	local view = revealView(p, scene, zoom, f.Zoom)
	local drift = math.sin((t - p.zoomEnd) * 0.35) * math.rad(2)
	local pivot = winnerPosition(p, scene)
	local turn = CFrame.Angles(0, drift, 0)
	local aim = view.Position + view.LookVector * (view.Position - pivot).Magnitude
	return CFrame.lookAt(pivot + turn * (view.Position - pivot), pivot + turn * (aim - pivot)), f.Zoom
end

local function poseChest(p: Playback, scene: Scene, chest: ChestRig, span: PhaseSpan, t: number)
	local motion = ChestArenaRules.MotionFor(p.chestRarity)
	local reduced = p.opts.reduced
	local speed = p.timeline.clipSpeed
	local pose = p.pose
	local phase = span.phase
	local localT = t - span.start
	if phase == "Enter" then
		if reduced then
			ChestArenaRules.SampleClip(motion.land, motion.land.duration, true, pose)
		else
			ChestArenaRules.SampleClip(motion.land, 0, false, pose)
			local alpha = if span.duration > 0 then math.clamp(localT / span.duration, 0, 1) else 1
			pose.py += 25 * (1 - alpha) ^ 2
		end
	elseif phase == "Land" then
		if reduced then
			ChestArenaRules.SampleClip(motion.land, motion.land.duration, true, pose)
		else
			local clipT = localT * speed
			ChestArenaRules.SampleClip(motion.land, clipT, false, pose)
			for _, name in ChestArenaRules.EventsBetween(motion.land, p.landCursor, clipT) do
				if name == "Impact" then
					cue(p, "Impact", t)
					if p.opts.effects ~= 2 then
						scene.chestEmitterAttachment.WorldPosition = scene.markers.ChestSpot.Position
						scene.chestEmitter.Color = ColorSequence.new(Color3.fromHex("EAF6FF"))
						scene.chestEmitter:Emit(if p.opts.effects == 1 then 3 else 8)
					end
				end
			end
			p.landCursor = clipT
		end
	elseif phase == "Idle" then
		local idleClock = if p.waiting then os.clock() - p.sceneAt - span.start else localT
		ChestArenaRules.SampleClip(motion.idle, idleClock, reduced, pose)
		if reduced then
			pose.lid = 0
		end
	elseif phase == "Open" then
		local clipT = localT * speed
		ChestArenaRules.SampleClip(motion.open, clipT, reduced, pose)
		for _, name in ChestArenaRules.EventsBetween(motion.open, p.openCursor, clipT) do
			if name == "Rattle" or name == "LightOn" then
				cue(p, name, t)
			elseif name == "LidBurst" then
				cue(p, "LidBurst", t)
				if p.opts.effects ~= 2 then
					scene.chestEmitterAttachment.WorldPosition = scene.markers.ChestSpot:PointToWorldSpace(chest.burst)
					scene.chestEmitter.Color = ColorSequence.new(p.color)
					scene.chestEmitter:Emit(ChestArenaRules.ParticleCount(p.rarity, p.opts.effects, p.opts.low) // 2)
				end
			end
		end
		p.openCursor = clipT
	else
		ChestArenaRules.SampleClip(motion.open, motion.open.duration, reduced, pose)
	end
	local rest: CFrame = scene.markers.ChestSpot
	local body = rest
		* CFrame.new(pose.px, pose.py, pose.pz)
		* CFrame.Angles(math.rad(pose.rx), math.rad(pose.ry), math.rad(pose.rz))
	chest.model:PivotTo(body)
	local lid = chest.lid
	if lid then
		lid:PivotTo(body * chest.hingeLocal * CFrame.Angles(math.rad(pose.lid), 0, 0) * chest.lidRestLocal)
	end
	-- Lueur : éteinte jusqu'à LightOn, puis montée douce (0,3 s) de la couleur de la rareté.
	local open = ChestArenaRules.SpanOf(p.timeline, "Open")
	local lightOn = if open then open.start + (motion.open.events.LightOn or 0) / speed else 0
	if t >= lightOn then
		local level = math.clamp((t - lightOn) / 0.3, 0, 1)
		if not p.chestLit or level < 1 then
			ArenaScene.LightChest(chest, p.color, level)
			p.chestLit = level >= 1
		end
	elseif p.chestLit then
		ArenaScene.LightChest(chest, nil, 0)
		p.chestLit = false
	end
end

local function placeItems(p: Playback, scene: Scene, span: PhaseSpan, alpha: number, t: number, now: number)
	local phase = span.phase
	local before = phase == "Enter" or phase == "Land" or phase == "Idle" or phase == "Open"
	local count = #scene.slots
	local ring: CFrame = scene.markers.RingCenter
	local radius = ChestArena.RingRadius
	if before then
		if p.itemsShown then
			p.itemsShown = false
			for _, display in scene.slots do
				display.billboard.Enabled = false
				display.plinth:PivotTo(ring * CFrame.new(0, -ChestArena.RiseDepth - 3, 0))
			end
		end
		return
	end
	if not p.itemsShown then
		p.itemsShown = true
		for _, display in scene.slots do
			display.billboard.Enabled = true
		end
	end
	local rise = if phase == "Rise" then (if p.opts.reduced then 1 else smooth(alpha)) else 1
	local yOffset = -ChestArena.RiseDepth * (1 - rise)
	local size = ChestArena.ItemSize * (if phase == "Rise" then smooth(alpha) else 1)
	local angle = wheelAngle(p, phase, alpha)
	for index, display in scene.slots do
		local offset = ChestArenaRules.SlotOffset(index, count, radius, angle)
		local position = ring:PointToWorldSpace(offset + Vector3.new(0, yOffset, 0))
		display.plinth:PivotTo(CFrame.new(position) * ring.Rotation)
		local isWinner = index == p.winIndex
		local scale = size * (if p.dimmed and not isWinner then 0.75 else 1)
		if isWinner and p.dimmed then
			-- L'objet gagné monte un peu et sa pierre tourne lentement (immobile si mouvements réduits).
			local lift = if p.opts.reduced then 0.6 else 0.6 * smooth((t - p.zoomStart) / 0.6)
			local turn = if p.opts.reduced then 0 else now * 0.8
			display.gem.CFrame = display.plinth:GetPivot()
				* CFrame.new(display.spot + Vector3.new(0, 0.5 + lift, 0))
				* CFrame.Angles(0, turn, 0)
				* CFrame.Angles(math.rad(45), 0, math.rad(45))
			-- Taille raisonnable à l'écran (Reveal.ScreenHeight), atteinte pendant le zoom.
			local eye: CFrame = scene.markers.CameraZoom
			local distance = (eye.Position - winnerPosition(p, scene)).Magnitude
			local target = ChestArenaRules.RevealItemSize(distance, scene.fov.Zoom)
			local zoomSeconds = math.max(p.zoomEnd - p.zoomStart, 1e-3)
			local k = if p.opts.reduced then 1 else smooth((t - p.zoomStart) / zoomSeconds)
			scale = size + (target - size) * k
		end
		display.billboard.Size = UDim2.fromScale(scale, scale)
	end
	-- Tic à chaque objet qui passe devant la caméra.
	if phase == "Spin" and not p.opts.reduced then
		local front = ChestArenaRules.FrontSlot(angle, count)
		if front ~= p.lastFront then
			p.lastFront = front
			if now - p.lastTickAt >= TICK_GAP then
				p.lastTickAt = now
				cue(p, "Tick", t)
			end
		end
	end
end

local function dim(p: Playback, scene: Scene)
	if p.dimmed then
		return
	end
	p.dimmed = true
	for index, display in scene.slots do
		if index ~= p.winIndex then
			display.gem.Transparency = 0.6
			for _, g in display.glow do
				g.Transparency = 0.5
			end
		end
	end
end

local function effects(p: Playback, scene: Scene, span: PhaseSpan, alpha: number, t: number)
	local phase = span.phase
	-- Lumière de l'objet gagné : monte pendant le zoom.
	if phase == "Zoom" or phase == "Burst" or phase == "Special" or phase == "Reveal" then
		scene.fxPart.CFrame = CFrame.new(winnerPosition(p, scene))
		scene.winnerLight.Color = p.color
		scene.winnerLight.Brightness = 1.5 * (if phase == "Zoom" then smooth(alpha) else 1)
	end
	local burstAt = p.burstAt
	if burstAt == nil then
		return
	end
	local since = t - burstAt
	scene.flash.Brightness = ChestArenaRules.FlashAt(p.flash, since)
	-- Rayons : s'allongent et s'effacent dans le plan de l'image, autour de l'objet gagné.
	local burst = ChestArenaRules.SpanOf(p.timeline, "Burst")
	local length = (if burst then burst.duration else 0.8) + 0.6
	local e = since / length
	local camera = Workspace.CurrentCamera
	local n = math.min(ChestArenaRules.TimingFor(p.rarity).rays, #scene.rays)
	if e >= 1 or camera == nil or p.opts.effects == 2 then
		if p.raysVisible then
			p.raysVisible = false
			for _, ray in scene.rays do
				ray.Transparency = 1
			end
		end
		return
	end
	p.raysVisible = true
	local center = winnerPosition(p, scene)
	local right = camera.CFrame.RightVector
	local up = camera.CFrame.UpVector
	local soft = p.opts.reduceFlashes
	local spin = if p.opts.reduced then 0 else e * 0.6
	local reach = if soft then 3 + 3 * e else 2 + 10 * (1 - (1 - e) ^ 3)
	local transparency = if soft then 0.6 + 0.4 * e else 0.1 + 0.9 * e ^ 1.5
	local color = if p.flash.white then p.color:Lerp(Color3.new(1, 1, 1), 0.55) else p.color
	for index, ray in scene.rays do
		if index <= n then
			local a = (index / n) * 2 * math.pi + spin
			local dir = right * math.cos(a) + up * math.sin(a)
			local len = reach * (if index % 2 == 0 then 0.7 else 1)
			ray.Size = Vector3.new(0.22, 0.22, len)
			ray.CFrame = CFrame.lookAt(center + dir * (0.8 + len / 2), center + dir * (1 + len))
			ray.Color = color
			ray.Transparency = transparency
		else
			ray.Transparency = 1
		end
	end
end

local function ambient(p: Playback, scene: Scene, span: PhaseSpan, alpha: number, now: number, dt: number)
	if not p.opts.reduced then
		local speed = 1
		if span.phase == "Spin" then
			local a = math.clamp(alpha, 0, 1)
			speed = 1 + 5 * (20 * a * (1 - a) ^ 3) / WHEEL_PEAK
		end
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
	-- Teintes animées (Divin, Limited) : 10 fois par seconde.
	if now - p.cycleAt >= CYCLE_GAP then
		p.cycleAt = now
		if ChestArena.Cycles[p.rarity] then
			ArenaScene.SetRarityColor(scene, ChestArenaRules.CycleColor(p.rarity, now, p.opts.reduced))
		end
		local chest = p.chest
		if chest and #chest.cycles > 0 then
			local color = ChestArenaRules.CycleColor(p.chestRarity, now, p.opts.reduced)
			for _, c in chest.cycles do
				c.Color = color
			end
		end
	end
end

local function onPhase(p: Playback, scene: Scene, previous: ArenaPhase?, phase: ArenaPhase, t: number)
	firePhase(p, phase)
	if previous == "Spin" then
		cue(p, "Stop", t)
	end
	if phase == "Rise" then
		cue(p, "Rise", t)
	elseif phase == "Zoom" or phase == "Burst" or phase == "Special" or phase == "Reveal" then
		dim(p, scene)
	end
	-- Explosion : à l'entrée de "Burst" (ou à la révélation directement, après un Skip : le moment reste marqué).
	if (phase == "Burst" or phase == "Special" or phase == "Reveal") and p.burstAt == nil then
		p.burstAt = t
		scene.fxPart.CFrame = CFrame.new(winnerPosition(p, scene))
		cue(p, "Burst", t)
		if p.particles > 0 then
			scene.burstEmitter.Color = ColorSequence.new(Color3.new(1, 1, 1), p.color)
			scene.burstEmitter:Emit(p.particles)
		end
		scene.flash.Color = if p.flash.white then Color3.new(1, 1, 1) else p.color
	end
end

local function renderScene(p: Playback, scene: Scene, t: number, now: number, dt: number)
	local chest = p.chest :: ChestRig
	local span, alpha = ChestArenaRules.PhaseAt(p.timeline, t)
	poseChest(p, scene, chest, span, t)
	placeItems(p, scene, span, alpha, t, now)
	-- Changement de phase APRÈS le placement : l'explosion part de la position de l'objet gagné de cette image.
	if span.phase ~= p.phase then
		local previous = p.phase
		p.phase = span.phase
		onPhase(p, scene, previous, span.phase, t)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local cf, fov = cameraAt(p, scene, span, alpha, t)
		camera.CFrame = cf
		camera.FieldOfView = fov
	end
	effects(p, scene, span, alpha, t)
	ambient(p, scene, span, alpha, now, dt)
	if t >= p.timeline.revealAt and not p.revealed then
		p.revealed = true
		p.revealedAt = now
		cue(p, "Reveal")
		p.revealedSignal:Fire()
		ChestArenaController.Revealed:Fire()
	end
end

-- ===== Boucle =====

local function overlayColor(p: Playback): Color3
	return if p.opts.reduceFlashes
		then p.color:Lerp(Color3.new(0, 0, 0), 0.3)
		else p.color:Lerp(Color3.new(1, 1, 1), 0.6)
end

local function stepPlayback(p: Playback, dt: number)
	local now = os.clock()
	if p.stage == "In" then
		local e = now - p.stageAt
		if p.opts.transition then
			local black = math.clamp(e / math.max(p.transitionIn, 1e-3), 0, 1)
			local line = if p.lineIn > 0 then math.clamp((e - p.transitionIn) / p.lineIn, 0, 1) else 0
			ArenaOverlay.Set(black, 0, line, if line > 0 then 1 else 0, overlayColor(p), p.opts.reduced)
		end
		if e >= p.transitionIn + p.lineIn or p.skipRequested then
			setup(p)
			p.stage = "Scene"
			p.stageAt = now
			p.sceneAt = now
		else
			return
		end
	end
	if p.stage == "Scene" then
		local scene = p.scene :: Scene
		local tl = p.timeline
		if p.skipRequested then
			p.skipRequested = false
			if now - p.sceneAt < tl.revealAt then
				p.skipped = true
				p.muteBefore = tl.revealAt
				p.waiting = false
				p.openRequested = true -- manualOpen : passer ouvre aussi le coffre
				p.sceneAt = now - tl.revealAt
			end
		end
		local raw = now - p.sceneAt
		-- manualOpen : la scène attend OpenNow() à la fin de la respiration (au plus ManualOpenTimeout s).
		local idle = ChestArenaRules.SpanOf(tl, "Idle")
		if p.opts.manualOpen and not p.openRequested and idle and raw >= idle.start + idle.duration then
			if not p.waiting then
				p.waiting = true
				p.waitStart = now
			elseif now - p.waitStart >= ChestArena.ManualOpenTimeout then
				ChestArenaController.OpenNow()
			end
			raw = idle.start + idle.duration - 1e-4
		end
		local t = math.max(0, raw)
		p.t = t
		-- Ouverture de l'écran pendant "Enter" (volets depuis la ligne, ou fondu).
		if p.opts.transition then
			local enter = ChestArenaRules.SpanOf(tl, "Enter")
			local open = if enter and enter.duration > 0 then math.clamp(t / enter.duration, 0, 1) else 1
			if open < 1 then
				local lineAlpha = if p.opts.reduced then 0 else 1 - open
				ArenaOverlay.Set(1, open, 1, lineAlpha, overlayColor(p), p.opts.reduced)
			else
				ArenaOverlay.Set(0, 1, 0, 0, overlayColor(p), p.opts.reduced)
			end
		end
		renderScene(p, scene, t, now, dt)
		if p.revealed then
			local limit = if p.opts.holdAtReveal then ChestArena.RevealHoldMax else tl.total - tl.revealAt
			if now - p.revealedAt >= limit then
				beginOut(p)
			end
		end
		return
	end
	if p.stage == "Out" then
		local e = now - p.stageAt
		local k = math.clamp(e / math.max(p.outSeconds, 1e-3), 0, 1)
		if p.opts.transition then
			ArenaOverlay.Set(k, 0, 0, 0, overlayColor(p), true)
		end
		if p.scene and p.chest and k < 1 then
			-- La scène reste vivante sous le noir qui monte.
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
		local k = math.clamp(e / math.max(p.outSeconds, 1e-3), 0, 1)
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
		-- Après la caméra de Roblox : nos CFrame l'emportent.
		RunService:BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Camera.Value + 1, step)
	end
end

-- ===== API =====

local function newSeed(): number
	return math.floor((os.clock() * 1e6) % 2_147_483_647)
end

local function validItem(item: unknown): boolean
	return typeof(item) == "table" and ChestArenaRules.IsRarity((item :: any).rarity)
end

function ChestArenaController.Play(request: ArenaRequest, options: ArenaOptions?): PlayHandle?
	if not RunService:IsClient() or player == nil then
		return nil
	end
	if typeof(request) ~= "table" or not validItem(request.winner) then
		warn("[ChestArena] demande invalide (winner.rarity)")
		return nil
	end
	local previous = current
	if previous ~= nil then
		if previous.stage ~= "OutFade" then
			return nil -- une ouverture à la fois
		end
		current = nil -- l'ancienne finit son fondu : la nouvelle prend l'écran
	end
	local opts = resolve(options)
	local winner = request.winner
	local rarity = winner.rarity
	local chestRarity = ChestArenaRules.ChestRarity(request)
	local look = ChestArenaRules.Look(request, chestRarity)
	local timeline = ChestArenaRules.Timeline(rarity, {
		reduced = opts.reduced,
		fast = opts.fast,
		short = opts.short,
		special = request.specialSeconds,
	})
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
		local odds = ChestArenaRules.OddsFor(request.kind, request.ice)
		decoys = ChestArenaRules.PickDecoys(ChestArenaRules.DecoyPool(odds, winner.id), odds, count - 1, seed)
	end
	local slots, winIndex = ChestArenaRules.Layout(winner, decoys, count, seed + 1)
	local plan: WheelPlan
	if timeline.turns <= 0 then
		local stop = -ChestArenaRules.SlotAngle(winIndex, count)
		plan = { count = count, winIndex = winIndex, startAngle = stop, totalAngle = 0 }
	else
		plan = ChestArenaRules.WheelPlan(winIndex, count, timeline.turns, if seed % 2 == 0 then 1 else -1, 0)
	end
	local transition = ChestArena.Transition
	local zoomSpan = ChestArenaRules.SpanOf(timeline, "Zoom")
	local p: Playback = {
		request = request,
		opts = opts,
		timeline = timeline,
		rarity = rarity,
		chestRarity = chestRarity,
		look = look,
		color = ChestArena.RarityGlow[rarity] or ChestArena.RarityGlow.Common,
		slots = slots,
		winIndex = winIndex,
		plan = plan,
		flash = ChestArenaRules.FlashProfile(rarity, opts.reduceFlashes),
		particles = ChestArenaRules.ParticleCount(rarity, opts.effects, opts.low),
		scene = nil,
		chest = nil,
		stage = "In",
		stageAt = os.clock(),
		sceneAt = 0,
		t = 0,
		phase = nil,
		waiting = false,
		waitStart = 0,
		openRequested = false,
		skipRequested = false,
		skipped = false,
		muteBefore = -math.huge,
		landCursor = -1,
		openCursor = -1,
		lastFront = 1,
		lastTickAt = 0,
		chestLit = true, -- force l'extinction à la première image
		itemsShown = true, -- force le rangement des socles à la première image
		dimmed = false,
		burstAt = nil,
		zoomStart = if zoomSpan then zoomSpan.start else timeline.revealAt,
		zoomEnd = if zoomSpan then zoomSpan.start + zoomSpan.duration else timeline.revealAt,
		raysVisible = true,
		revealed = false,
		revealedAt = 0,
		haloAngle = 0,
		cycleAt = 0,
		pose = { px = 0, py = 0, pz = 0, rx = 0, ry = 0, rz = 0, lid = 0 },
		saved = nil,
		finishedSignal = Signal.new() :: Signal.Signal<ArenaOutcome>,
		revealedSignal = Signal.new() :: Signal.Signal<()>,
		phaseSignal = Signal.new() :: Signal.Signal<ArenaPhase>,
		outcome = nil,
		transitionIn = if opts.transition
			then (if opts.fast then transition.blackIn * 0.5 else transition.blackIn)
			else 0,
		lineIn = if opts.transition and not opts.fast and not opts.reduced then transition.line else 0,
		outSeconds = if opts.fast then transition.out * 0.5 else transition.out,
	}
	current = p
	startRender()
	local handle: PlayHandle = {
		Revealed = p.revealedSignal,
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
	return handle
end

function ChestArenaController.Skip()
	local p = current
	if p == nil then
		return
	end
	if p.stage == "In" then
		p.skipRequested = true
	elseif p.stage == "Scene" then
		if p.revealed then
			beginOut(p)
		else
			p.skipRequested = true
		end
	end
end

function ChestArenaController.OpenNow()
	local p = current
	if p == nil or p.openRequested then
		return
	end
	p.openRequested = true
	if p.waiting then
		p.waiting = false
		p.sceneAt += os.clock() - p.waitStart
	end
end

function ChestArenaController.Close()
	local p = current
	if p == nil then
		return
	end
	if p.stage == "In" and p.scene == nil then
		-- Rien n'a encore été pris : on rend l'écran tout de suite.
		abort(p, "fermée avant la scène")
		return
	end
	beginOut(p)
end

function ChestArenaController.IsPlaying(): boolean
	local p = current
	return p ~= nil and p.outcome == nil
end

function ChestArenaController.IsRevealed(): boolean
	local p = current
	return p ~= nil and p.outcome == nil and p.revealed
end

function ChestArenaController.Preload()
	local ok, err = pcall(ArenaScene.Get)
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
		rarity = if p then p.rarity else nil,
		chest = if p then p.chestRarity else nil,
		look = if p then p.look else nil,
		winIndex = if p then p.winIndex else nil,
		total = if p then p.timeline.total else nil,
		revealAt = if p then p.timeline.revealAt else nil,
		built = ArenaScene.IsBuilt(),
		greybox = if p and p.scene then p.scene.greybox else nil,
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

local function debugCommand(raw: string)
	local spec = string.split(raw, "#")[1]
	local parts = string.split(spec, ":")
	local command = parts[1]
	if command == "Skip" then
		ChestArenaController.Skip()
		return
	elseif command == "Open" then
		ChestArenaController.OpenNow()
		return
	elseif command == "Close" then
		ChestArenaController.Close()
		return
	end
	if not ChestArenaRules.IsRarity(command) then
		warn(`[ChestArena] MET_DebugArena : rareté inconnue « {command} »`)
		return
	end
	local request: ArenaRequest = { winner = debugWinner(command), kind = "Alpine" }
	local options: ArenaOptions = { holdAtReveal = false }
	for index = 2, #parts do
		local flag = parts[index]
		local key, value = string.match(flag, "^(%a+)=(.+)$")
		if flag == "reduced" then
			options.reducedMotion = true
		elseif flag == "fast" then
			options.fast = true
		elseif flag == "short" then
			options.short = true
		elseif flag == "noflash" then
			options.reduceFlashes = true
		elseif flag == "manual" then
			options.manualOpen = true
		elseif flag == "hold" then
			options.holdAtReveal = true
		elseif flag == "obsidian" then
			request.look = "Obsidian"
		elseif key == "kind" then
			request.kind = value
		elseif key == "ice" then
			request.ice = value
		elseif key == "chest" then
			request.chestRarity = value
		elseif key == "special" then
			request.specialSeconds = tonumber(value)
		end
	end
	local handle = ChestArenaController.Play(request, options)
	if handle == nil then
		warn("[ChestArena] MET_DebugArena : refusée (une ouverture est déjà en cours ?)")
		return
	end
	local info = ChestArenaController.GetDebug()
	print(
		`[ChestArena] essai {command} : objet {request.winner.id or "?"}, coffre {info.chest}, look {info.look}, `
			.. `place {info.winIndex}/{ChestArena.SlotCount}, révélation à {string.format("%.1f", info.revealAt)} s`
	)
	local started = os.clock()
	handle.Revealed:Once(function()
		print(`[ChestArena] révélation après {string.format("%.1f", os.clock() - started)} s (transition comprise)`)
	end)
	handle.Finished:Once(function(outcome: ArenaOutcome)
		local scene = ChestArenaController.GetDebug()
		print(
			`[ChestArena] fin : révélée {outcome.revealed}, passée {outcome.skipped}, erreur {outcome.error or "aucune"} ; `
				.. `arène {if scene.built then "construite" else "non construite"}`
		)
	end)
end

function ChestArenaController.Init() end

function ChestArenaController.Start()
	-- Préchargement discret (hors de l'arrivée) : la première ouverture ne construit plus rien.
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
		`[ChestArena] Studio : attribut {attribute} = « Epic », « Limited », « Mythic:reduced », « Common:fast »…`
	)
end

return ChestArenaController
