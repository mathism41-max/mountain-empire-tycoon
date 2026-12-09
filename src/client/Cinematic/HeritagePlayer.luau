--!strict
-- HeritagePlayer : lecteur de « L'héritage d'Émile » (DEC-109, 45,5 s) : horloge calée sur la musique, caméra ShotRules et cadrage selon le format, noirs, fondus flous, étalonnages et mise au point, texte « Il y a 30 ans… », sons, scène ; UN SEUL chemin de sortie pour la fin normale et le passage (risque 8). Propriétaire : lead-luau-developer.
--
-- Les 10 risques (docs/reports/point-cinematique-heritage-2026-12-09.md) : 1 MusicClock ; 2 PlayerHider ; 3 Prestream +
-- StreamKeeper ; 4 LightFreeze (+ reprise du cycle en 1 s par LightingController) ; 5 UiHider ; 6 AnimationBank ;
-- 7 Framing ; 8 sortie unique ci-dessous (le serveur a réparé et sauvegardé AVANT l'ordre de lancement) ; 9 « déjà vu »
-- écrit par le serveur à la réparation (HeritageCinematic côté serveur) ; 10 ParticleBudget.
-- Piloté par CinematicController (Begin, Step à chaque image, RequestSkip). Le lecteur ne parle jamais au serveur.
--
-- Sortie (une seule) : fondu au noir ExitFade (musique coupée en même temps) -> sous le noir : musique détruite,
-- chargement arrêté, scène nettoyée, accessoires détruits, joueurs rendus, lumière rendue (le cycle reprend en 1 s),
-- interface rendue, caméra de jeu derrière le personnage face au téléski réparé -> le noir s'ouvre en ExitReveal.
-- Journal : « [Heritage] … » (départ, musique, chaque plan avec l'écart image/son, cadre, bilan de fin).
--
-- API :
--   HeritagePlayer.Prepare(ctx?)                         -- préchargement (musique, gestes, décor) : étape 2 de la quête
--   HeritagePlayer.Begin(ctx, options, device, onCover): Session  -- yield (noir, chargement <= 2 s) ; erreur si échec
--   HeritagePlayer.Step(session, dt): "Playing" | "Exiting" | "Done"
--   HeritagePlayer.RequestSkip(session): boolean ; HeritagePlayer.Ending(session): "Finished" | "Skipped"
--   HeritagePlayer.Abort(session)                        -- erreur en cours : même chemin de sortie, tout de suite

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicShots = require(Shared:WaitForChild("Config"):WaitForChild("CinematicShots"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))
local ShotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ShotRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local CinematicOverlay = require(UI:WaitForChild("CinematicOverlay"))
local Strings = require(UI:WaitForChild("Strings"))

local Controllers = script.Parent.Parent:WaitForChild("Controllers")
local InputController = require(Controllers:WaitForChild("InputController"))
local SettingsController = require(Controllers:WaitForChild("SettingsController"))

local HeritageFolder = script.Parent:WaitForChild("Heritage")
local AnimationBank = require(HeritageFolder:WaitForChild("AnimationBank"))
local Framing = require(HeritageFolder:WaitForChild("Framing"))
local LightFreeze = require(HeritageFolder:WaitForChild("LightFreeze"))
local MusicClock = require(HeritageFolder:WaitForChild("MusicClock"))
local ParticleBudget = require(HeritageFolder:WaitForChild("ParticleBudget"))
local PlayerHider = require(HeritageFolder:WaitForChild("PlayerHider"))
local Prestream = require(HeritageFolder:WaitForChild("Prestream"))
local UiHider = require(HeritageFolder:WaitForChild("UiHider"))
local HeritageScene = require(script.Parent:WaitForChild("HeritageScene"))
local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))
local StreamKeeper = require(script.Parent:WaitForChild("StreamKeeper"))

type SceneContext = SequencePlayer.SceneContext

export type Status = "Playing" | "Exiting" | "Done"

type Fx = {
	gui: ScreenGui,
	black: Frame,
	veil: Frame,
	text: TextLabel,
	bars: { Frame },
	vignette: { Frame },
}

export type Session = {
	ctx: SceneContext,
	options: Rules.Options,
	sequence: ShotRules.Sequence,
	built: ShotRules.Built,
	stage: ShotRules.Stage,
	scene: HeritageScene.Scene,
	clock: MusicClock.Clock,
	freeze: LightFreeze.Freeze,
	ui: UiHider.State,
	hider: PlayerHider.Hider,
	framing: Framing.State,
	keeper: any,
	tierName: string,
	tier: HeritageCinematic.Tier,
	fx: Fx,
	t0: number,
	startedAt: number,
	lastShot: number,
	cuesFired: { [number]: boolean },
	lastInput: number,
	heldSince: number?,
	skipAsked: boolean,
	ending: "Finished" | "Skipped",
	exitAt: number?,
	exitFrom: number,
	doneAt: number?,
	restored: boolean,
	savedFov: number,
	inputConn: RBXScriptConnection?,
	worst: number, -- plus grand écart image/son relevé (journal)
	lastHidePoll: number,
	dofAllowed: boolean,
}

local HeritagePlayer = {}

local FX_NAME = "MET_CinematicHeritageFx"
local OVERLAY_NAME = "MET_CinematicV2"
local TEXT_COLOR = Color3.fromHex("F4F1EA")
local CFG = HeritageCinematic
local player = Players.LocalPlayer

local function sequence(): ShotRules.Sequence
	local found = CinematicShots.Sequences[CFG.SequenceId]
	assert(found, "[Heritage] séquence absente de Config/CinematicShots")
	return found
end

local function musicSetting(): number
	local ok, settings = pcall(SettingsController.Get)
	local audio = if ok and typeof(settings) == "table" then (settings :: any).audio else nil
	local percent = if typeof(audio) == "table" then audio.music else nil
	return if typeof(percent) == "number" and percent == percent then math.clamp(percent / 100, 0, 1) else 0.8
end

local function effectsAllowed(): boolean
	local ok, settings = pcall(SettingsController.Get)
	if not ok or typeof(settings) ~= "table" then
		return true
	end
	local s = settings :: any
	if s.perf == true then
		return false
	end
	local post = if typeof(s.graphics) == "table" then s.graphics.post else nil
	return post ~= 0
end

local function yearsText(): string
	local cinematic = (Strings :: any).Cinematic
	local heritage = if typeof(cinematic) == "table" then cinematic.Heritage else nil
	local value = if typeof(heritage) == "table" then heritage[CFG.Text.key] else nil
	return if typeof(value) == "string" then value else CFG.Text.fallback
end

-- ===== Calques propres (noir, voile, texte, bandes, vignette) =====

local function frame(parent: Instance, name: string, color: Color3, transparency: number): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.BorderSizePixel = 0
	item.BackgroundColor3 = color
	item.BackgroundTransparency = transparency
	item.Size = UDim2.fromScale(1, 1)
	item.Parent = parent
	return item
end

local function makeFx(playerGui: Instance): Fx
	local old = playerGui:FindFirstChild(FX_NAME)
	if old then
		old:Destroy()
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = FX_NAME
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 19 -- sous les bandes du format simulé (20) et l'indication « passer » (21)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	-- Vignette (§4) : quatre bords dégradés, sans image.
	local vignette: { Frame } = {}
	local sides: { { size: UDim2, position: UDim2, rotation: number } } = {
		{ size = UDim2.fromScale(1, 0.28), position = UDim2.fromScale(0, 0), rotation = 90 },
		{ size = UDim2.fromScale(1, 0.28), position = UDim2.fromScale(0, 0.72), rotation = -90 },
		{ size = UDim2.fromScale(0.22, 1), position = UDim2.fromScale(0, 0), rotation = 0 },
		{ size = UDim2.fromScale(0.22, 1), position = UDim2.fromScale(0.78, 0), rotation = 180 },
	}
	for index, side in sides do
		local edge = frame(gui, `Vignette{index}`, Color3.new(0, 0, 0), 1)
		edge.Size = side.size
		edge.Position = side.position
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = side.rotation
		gradient.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		gradient.Parent = edge
		table.insert(vignette, edge)
	end
	local veil = frame(gui, "Veil", Color3.new(1, 1, 1), 1)
	local bars = { frame(gui, "BarTop", Color3.new(0, 0, 0), 0), frame(gui, "BarBottom", Color3.new(0, 0, 0), 0) }
	bars[1].Size = UDim2.fromScale(1, 0)
	bars[2].AnchorPoint = Vector2.new(0, 1)
	bars[2].Position = UDim2.fromScale(0, 1)
	bars[2].Size = UDim2.fromScale(1, 0)
	local black = frame(gui, "Black", Color3.new(0, 0, 0), 0)
	black.ZIndex = 5
	local text = Instance.new("TextLabel")
	text.Name = "Years"
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.54)
	text.Size = UDim2.fromScale(0.8, 0.08)
	text.Font = Enum.Font.Merriweather
	text.TextColor3 = TEXT_COLOR
	text.TextTransparency = 1
	text.Text = yearsText()
	text.ZIndex = 6
	text.Parent = gui
	gui.Parent = playerGui
	return { gui = gui, black = black, veil = veil, text = text, bars = bars, vignette = vignette }
end

-- ===== Préchargement (étape 2 de la quête, puis au départ) =====

function HeritagePlayer.Prepare(ctx: SceneContext?)
	MusicClock.Preload()
	AnimationBank.Preload()
	if ctx then
		local okPoints, points = pcall(HeritageScene.StreamPoints, ctx)
		if okPoints then
			task.spawn(Prestream.Request, points, 0)
		end
	end
end

-- ===== Départ =====

function HeritagePlayer.Begin(ctx: SceneContext, options: Rules.Options, device: string, onCover: () -> ()): Session
	local playerGui = player:WaitForChild("PlayerGui")
	local camera = Workspace.CurrentCamera
	assert(camera, "[Heritage] pas de caméra")
	local seq = sequence()
	local t0 = if options.short then CFG.ShortFrom else 0
	-- Noir tout de suite (la version courte entre par un fondu au noir de 0,5 s depuis l'image de jeu).
	local fx = makeFx(playerGui)
	if options.short then
		local from = os.clock()
		while os.clock() - from < 0.5 do
			fx.black.BackgroundTransparency = 1 - (os.clock() - from) / 0.5
			task.wait()
		end
	end
	fx.black.BackgroundTransparency = 0
	onCover()
	CinematicOverlay.Mount(playerGui)
	CinematicOverlay.SetVisible(true)
	CinematicOverlay.SetCover(0)
	local skipLabel = (Strings :: any).Cinematic.Skip
	SequencePlayer.SetSkipHint(device, if typeof(skipLabel) == "string" then skipLabel else "Passer")
	local ui = UiHider.Begin({ OVERLAY_NAME, FX_NAME, Framing.GuiName }, ctx.world.valley)
	local hider = PlayerHider.Begin()
	local freeze = LightFreeze.Begin()
	local tierName, tier = ParticleBudget.Read()
	local dofAllowed = tier.dof and effectsAllowed()
	LightFreeze.SetDofAllowed(freeze, dofAllowed)
	local savedFov = camera.FieldOfView
	-- Tout ce qui suit peut échouer : la sortie unique défait ce qui a été posé.
	local partial = { ui = ui, hider = hider, freeze = freeze, fx = fx, savedFov = savedFov }
	local ok, result = pcall(function(): Session
		AnimationBank.Preload()
		local clock = MusicClock.New(musicSetting(), options.slowAudio)
		local scene = HeritageScene.Build(ctx, tier)
		local stage: ShotRules.Stage = {
			subjects = scene.subjects,
			origin = ctx.world.origin,
			studsPerMeter = ctx.world.studsPerMeter,
			groundAt = ctx.world.groundAt,
			gameCamera = scene.gameCamera,
			gameFocus = scene.gameFocus,
			defaultFov = ctx.defaultFov,
		}
		local built = ShotRules.Build(seq, stage)
		-- Décor (risque 3) : points clés et trajectoire, attendus pendant le noir.
		local points = HeritageScene.StreamPoints(ctx)
		for _, name in CFG.StreamAnchors do
			local point = scene.keyPoint(name)
			if point then
				table.insert(points, point)
			end
		end
		local streamFrom = os.clock()
		Prestream.Request(points, 1.5)
		local keeper = StreamKeeper.New(seq.duration, function(t: number): (Vector3, Vector3)
			local sample = ShotRules.Sample(built, t, ctx.reduced)
			return sample.position, sample.look
		end, "Heritage")
		StreamKeeper.Prime(keeper, math.max(0.5, 2 - (os.clock() - streamFrom)))
		-- Musique (risque 1) : attendue au plus LoadWaitSeconds.
		local ready = MusicClock.WaitReady(clock, CFG.LoadWaitSeconds, t0)
		print(
			`[Heritage] départ : musique {if ready
				then "prête"
				else "pas prête (horloge interne, entrée en fondu à son arrivée)"}, `
				.. `particules {tierName} (x{tier.factor}), format {options.aspectName or "écran"}, `
				.. `{if options.short then "version courte" else "version complète"}, `
				.. `{if ctx.reduced then "mouvements réduits" else "mouvements normaux"}`
		)
		local framing = Framing.New(options.aspect, playerGui)
		local cuesFired: { [number]: boolean } = {}
		for index, cue in seq.cues do
			if cue.at < t0 then
				cuesFired[index] = true
			end
		end
		local session: Session = {
			ctx = ctx,
			options = options,
			sequence = seq,
			built = built,
			stage = stage,
			scene = scene,
			clock = clock,
			freeze = freeze,
			ui = ui,
			hider = hider,
			framing = framing,
			keeper = keeper,
			tierName = tierName,
			tier = tier,
			fx = fx,
			t0 = t0,
			startedAt = os.clock(),
			lastShot = 0,
			cuesFired = cuesFired,
			lastInput = os.clock(),
			heldSince = nil,
			skipAsked = false,
			ending = "Finished",
			exitAt = nil,
			exitFrom = 1,
			doneAt = nil,
			restored = false,
			savedFov = savedFov,
			inputConn = nil,
			worst = 0,
			lastHidePoll = 0,
			dofAllowed = dofAllowed,
		}
		session.inputConn = UserInputService.InputBegan:Connect(function()
			session.lastInput = os.clock()
		end)
		camera.CameraType = Enum.CameraType.Scriptable
		MusicClock.Begin(clock, os.clock(), t0)
		session.startedAt = os.clock()
		return session
	end)
	if not ok then
		warn(`[Heritage] préparation impossible : {result}`)
		pcall(Props.ClearAll)
		PlayerHider.End(partial.hider)
		LightFreeze.End(partial.freeze)
		UiHider.End(partial.ui)
		camera.FieldOfView = partial.savedFov
		partial.fx.gui:Destroy()
		CinematicOverlay.SetVisible(false)
		error(result, 0)
	end
	return result
end

-- ===== Passage =====

function HeritagePlayer.RequestSkip(session: Session): boolean
	if session.exitAt ~= nil or os.clock() - session.startedAt < CFG.SkipGrace then
		return false
	end
	session.ending = "Skipped"
	session.exitAt = os.clock()
	session.exitFrom = 1 - session.fx.black.BackgroundTransparency
	return true
end

function HeritagePlayer.Ending(session: Session): "Finished" | "Skipped"
	return session.ending
end

-- ===== Sortie unique (sous le noir) =====

local function restore(session: Session)
	if session.restored then
		return
	end
	session.restored = true
	if session.inputConn then
		session.inputConn:Disconnect()
	end
	local function step(label: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then
			warn(`[Heritage] sortie ({label}) : {err}`)
		end
	end
	step("musique", function()
		MusicClock.Release(session.clock)
	end)
	step("chargement", function()
		StreamKeeper.Stop(session.keeper)
	end)
	step("scène", session.scene.cleanup)
	step("accessoires", Props.ClearAll)
	step("cadre", function()
		Framing.Destroy(session.framing)
	end)
	step("joueurs", function()
		PlayerHider.End(session.hider)
	end)
	step("lumière", function()
		LightFreeze.End(session.freeze)
	end)
	step("interface", function()
		UiHider.End(session.ui)
	end)
	step("caméra", function()
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			local character = player.Character
			local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
			if humanoid then
				camera.CameraSubject = humanoid
			end
			camera.CFrame = session.scene.gameCamera
			camera.Focus = CFrame.new(session.scene.gameFocus)
			camera.FieldOfView = session.savedFov
		end
	end)
	CinematicOverlay.SetSkipHint("None", "")
	CinematicOverlay.SetVisible(false)
	print(
		`[Heritage] fin : {session.ending}, horloge {MusicClock.Mode(session.clock)}, écart image/son max `
			.. `{string.format("%.3f", session.worst)} s, cadre : {Framing.Summary(session.framing)}`
	)
end

function HeritagePlayer.Abort(session: Session)
	session.ending = "Skipped"
	session.fx.black.BackgroundTransparency = 0
	restore(session)
	session.fx.gui:Destroy()
end

-- ===== Une image =====

function HeritagePlayer.Step(session: Session, dt: number): Status
	local now = os.clock()
	local fx = session.fx
	-- Fin : le noir s'ouvre sur le jeu, puis tout est fini.
	if session.doneAt then
		local u = math.clamp((now - (session.doneAt :: number)) / CFG.ExitReveal, 0, 1)
		fx.black.BackgroundTransparency = u
		if u >= 1 then
			fx.gui:Destroy()
			return "Done"
		end
		return "Exiting"
	end
	-- Sortie en cours : noir et musique en fondu, puis tout rendre sous le noir.
	if session.exitAt then
		local u = math.clamp((now - (session.exitAt :: number)) / CFG.ExitFade, 0, 1)
		local black = session.exitFrom + (1 - session.exitFrom) * u
		fx.black.BackgroundTransparency = 1 - black
		fx.text.TextTransparency = math.max(fx.text.TextTransparency, u)
		MusicClock.SetFade(session.clock, 1 - u)
		if u >= 1 then
			restore(session)
			session.doneAt = now
		end
		return "Exiting"
	end

	-- Horloge de la musique (risque 1).
	local t, source, audioT = MusicClock.Step(session.clock, now, 1)
	local seq = session.sequence
	-- Débogage « skipAt » : passer au début du plan demandé (+0,5 s).
	local skipPlan = session.options.skipAt
	if skipPlan then
		local at = Rules.PlanStart(seq, skipPlan)
		if at and t >= at + 0.5 then
			print(`[Heritage] débogage : passage demandé au plan {skipPlan} ({string.format("%.2f", t)} s)`)
			HeritagePlayer.RequestSkip(session)
			return "Exiting"
		end
	end
	-- Passer (risque 8) : maintenir Croix / Rond / Espace / Entrée ; le tactile passe au premier appui (contrôleur).
	local down = InputController.GetState("SkipCinematic") == true
	local heldSince, fire = Rules.HoldStep(session.heldSince, down, now, CFG.SkipHoldSeconds)
	session.heldSince = heldSince
	if fire and HeritagePlayer.RequestSkip(session) then
		return "Exiting"
	end
	if t >= seq.duration then
		session.ending = "Finished"
		session.exitAt = now
		session.exitFrom = 1 - fx.black.BackgroundTransparency
		return "Exiting"
	end

	-- Plan, journal de l'écart image/son à chaque changement de plan.
	local shotIndex = Rules.ShotIndexAt(seq, t)
	local shot = seq.shots[shotIndex]
	local code = Rules.ShotCode(shot.name)
	if shotIndex ~= session.lastShot then
		session.lastShot = shotIndex
		local drift = if audioT then math.abs(t - audioT :: number) else nil
		if drift then
			session.worst = math.max(session.worst, drift)
		end
		print(
			`[Heritage] plan {code} à {string.format("%.2f", t)} s (prévu {string.format("%.2f", shot.start)}) : `
				.. `horloge {source}, écart image/son {if drift
					then string.format("%.3f", drift) .. " s"
					else "sans son"}`
				.. (if drift and drift > CFG.DriftTolerance then " (au-delà de la tolérance)" else "")
		)
	end

	-- Caméra et cadrage (risque 7).
	local camera = Workspace.CurrentCamera
	local reduced = session.ctx.reduced
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local sample = ShotRules.Sample(session.built, t, reduced)
		local ground = session.stage.groundAt(sample.position.X, sample.position.Z)
		sample.position =
			ShotRules.ClampHeight(sample.position, ground, CinematicShots.MinClearance, Cinematics.MaxAboveGround)
		local subject = CFG.KeySubjects[code]
		local point = if subject then session.scene.keyPoint(subject.point) else nil
		Framing.Apply(
			session.framing,
			camera,
			ShotRules.CameraCFrame(sample),
			sample.fov,
			shotIndex,
			code,
			point,
			if subject then subject.height else nil,
			if subject then subject.minShare else nil,
			dt
		)
	end

	-- Noir, fondu flou, étalonnage, mise au point (risque 4).
	local black = Rules.BlackAt(CFG.BlackKeys, t)
	local blur = Rules.BlurAt(CFG.BlurKeys, t)
	local fromName, toName, alpha = Rules.GradeAt(CFG.GradeKeys, t)
	local grade = Rules.LerpGrade(CFG.Grades[fromName], CFG.Grades[toName], alpha)
	LightFreeze.Apply(session.freeze, grade)
	LightFreeze.ApplyFocus(session.freeze, Rules.FocusAt(CFG.FocusKeys, t))
	LightFreeze.SetBlur(session.freeze, CFG.BlurMax * blur)
	fx.black.BackgroundTransparency = 1 - black
	fx.veil.BackgroundColor3 = grade.tint
	fx.veil.BackgroundTransparency = 1 - CFG.VeilMax * blur
	for _, edge in fx.vignette do
		edge.BackgroundTransparency = 1 - grade.vignette
	end
	local aspect = if camera then Framing.Aspect(session.framing, camera) else 16 / 9
	local box = Rules.Letterbox(aspect, CFG.Framing)
	fx.bars[1].Size = UDim2.fromScale(1, box)
	fx.bars[2].Size = UDim2.fromScale(1, box)
	-- Texte « Il y a 30 ans… » (style Fondu, sans mouvement).
	local text = CFG.Text
	fx.text.TextTransparency = 1 - Rules.TextAlpha(t, text.at, text.out, text.fade)
	if camera then
		fx.text.TextSize = math.max(14, math.floor(camera.ViewportSize.Y * 0.035))
	end

	-- Scène (accessoires au ralenti : ShotRules.PropTime).
	local ok, err = pcall(session.scene.update, t, ShotRules.PropTime(seq.slows, t))
	if not ok then
		warn(`[Heritage] scène : {err}`)
	end
	-- Sons.
	for index, cue in seq.cues do
		if t >= cue.at and not session.cuesFired[index] then
			session.cuesFired[index] = true
			SequencePlayer.PlayCue(cue.sound)
		end
	end
	-- Indication « passer » : 3 s après la dernière action, puis fondu (risque 5).
	UiHider.SetHintAlpha(Rules.HintAlpha(now, session.lastInput, CFG.HintSeconds, CFG.HintFade))
	-- Joueurs arrivés en cours, effets du jeu rallumés : 4 fois par seconde.
	if now - session.lastHidePoll >= 0.25 then
		session.lastHidePoll = now
		PlayerHider.StepOwn(session.hider)
		PlayerHider.Refresh(session.hider)
		LightFreeze.Watch(session.freeze)
		LightFreeze.SetDofAllowed(session.freeze, session.dofAllowed)
	end
	StreamKeeper.Update(session.keeper, t)
	return "Playing"
end

return HeritagePlayer
