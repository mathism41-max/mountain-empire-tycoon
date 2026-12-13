--!strict
-- HeritagePlayer : lecteur de « L'héritage d'Émile » v2 (DEC-109, 6 plans fixes, 44 s) : horloge calée sur la musique, caméra fixe de chaque plan (avancée lente), transitions au noir ou par voile (tout change pendant la tenue), étalonnage, bandes noires, sous-titres tapés à la machine avec clics, sons, scène ; UN SEUL chemin de sortie pour la fin normale et le passage. Propriétaire : lead-luau-developer.
--
-- Gardé de la v1 : MusicClock (horloge et musique), PlayerHider, Prestream + StreamKeeper, LightFreeze (+ reprise du
-- cycle en 1 s par LightingController), UiHider, sortie unique, « déjà vu » écrit par le serveur avant l'ordre,
-- ParticleBudget. Retiré (refus du créateur) : recadrage automatique (Framing), fondus flous, mise au point, ralenti.
-- Piloté par CinematicController (Begin, Step à chaque image, RequestSkip). Le lecteur ne parle jamais au serveur.
--
-- Sous-titres (demande du créateur, 2026-12-09) : en bas au centre, dans la zone sûre, police du carnet (Kalam), bande
-- sombre à 40 % qui entre en fondu ; le texte se tape lettre à lettre (MaxVisibleGraphemes, 28 lettres/s, pause après
-- « , » et « … »), un clic doux par lettre (pas les espaces ni la ponctuation, au plus un toutes les 2 images, hauteur
-- au hasard), musique abaissée de 10 % pendant la frappe. « Réduire les mouvements » : ligne entière d'un coup, sans
-- clic. Clics coupés en qualité de particules « Low ». Jamais masqués par UiHider (écran de la cinématique).
-- Textes : Strings.Cinematic.Heritage.Sub1..Sub4 (anglais : Strings.CinematicEnglish.Heritage), repli
-- Config/HeritageCinematic.Subtitles.
--
-- Bruitages (demande du créateur, 2026-12-09) : Heritage/Foley, calés sur la MÊME horloge que les sous-titres, sous la
-- musique, préchargés avec elle, coupés en fondu au passage, réglés par « Effets » (et « Ambiance » pour le vent).
-- Ponctuations restantes (Config.Cues) : jouées seulement si elles ne sont pas en retard de plus de FoleyLate.
--
-- Journal : « [Heritage] … » (départ, notes de la scène, chaque plan avec l'écart image/son, bilan de fin).
--
-- API :
--   HeritagePlayer.Prepare(ctx?)
--   HeritagePlayer.Begin(ctx, options, device, onCover): Session  -- yield (noir, chargement <= 2 s) ; erreur si échec
--   HeritagePlayer.Step(session, dt): "Playing" | "Exiting" | "Done"
--   HeritagePlayer.RequestSkip(session): boolean ; HeritagePlayer.Ending(session): "Finished" | "Skipped"
--   HeritagePlayer.Abort(session)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicShots = require(Shared:WaitForChild("Config"):WaitForChild("CinematicShots"))
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local CinematicOverlay = require(UI:WaitForChild("CinematicOverlay"))
local FeedbackSounds = require(UI:WaitForChild("FeedbackSounds"))
local Strings = require(UI:WaitForChild("Strings"))

local Controllers = script.Parent.Parent:WaitForChild("Controllers")
local InputController = require(Controllers:WaitForChild("InputController"))
local SettingsController = require(Controllers:WaitForChild("SettingsController"))

local HeritageFolder = script.Parent:WaitForChild("Heritage")
local AnimationBank = require(HeritageFolder:WaitForChild("AnimationBank"))
local Foley = require(HeritageFolder:WaitForChild("Foley"))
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
	cover: Frame,
	bars: { top: Frame, bottom: Frame, left: Frame, right: Frame },
	vignette: { Frame },
	subtitle: TextLabel,
	padding: UIPadding,
	sizeLimit: UISizeConstraint,
}

type Line = {
	sub: HeritageCinematic.Subtitle,
	text: string,
	schedule: Rules.Schedule,
	typeFrom: number,
}

export type Session = {
	ctx: SceneContext,
	options: Rules.Options,
	scene: HeritageScene.Scene,
	clock: MusicClock.Clock,
	foley: Foley.Foley,
	freeze: LightFreeze.Freeze,
	ui: UiHider.State,
	hider: PlayerHider.Hider,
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
	worst: number,
	lastHidePoll: number,
	lines: { Line },
	lastT: number,
	frame: number,
	lastClickFrame: number,
	clicks: { Sound },
	clickFolder: Folder?,
	clicksOn: boolean,
	duck: number,
	random: Random,
	subtitlesOn: boolean,
	textScale: number,
}

local HeritagePlayer = {}

local FX_NAME = "MET_CinematicHeritageFx"
local OVERLAY_NAME = "MET_CinematicV2"
local CLICK_FOLDER = "MET_CinematicHeritageClicks"
local TEXT_COLOR = Color3.fromHex("F4F1EA")
local SUBTITLE_FONT = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold) -- police du carnet
local CFG = HeritageCinematic
local player = Players.LocalPlayer

local function settings(): any
	local ok, value = pcall(SettingsController.Get)
	return if ok and typeof(value) == "table" then value else nil
end

local function percent(group: string, key: string, default: number): number
	local s = settings()
	local section = if s then s[group] else nil
	local value = if typeof(section) == "table" then section[key] else nil
	return if typeof(value) == "number" and value == value then math.clamp(value / 100, 0, 1) else default
end

-- Taille des textes selon l'échelle d'interface choisie (Types/Settings.Enums.UiScale : 0 auto, 1 TV, 2 PC, 3 mobile).
local function textScale(device: string): number
	local s = settings()
	local ui = if s then s.ui else nil
	local scale = if typeof(ui) == "table" then ui.scale else nil
	local family = if device == "Gamepad" then "Gamepad" elseif device == "Touch" then "Touch" else "KeyboardMouse"
	local value = if typeof(scale) == "table" then scale[family] else nil
	if value == 1 then
		return 1.15 -- TV : lu de loin
	elseif value == 3 then
		return 1.1
	end
	return 1
end

-- Sous-titres coupés si un réglage le demande un jour (ui.subtitles = 0) ; aucun réglage de ce nom aujourd'hui.
local function subtitlesAllowed(): boolean
	local s = settings()
	local ui = if s then s.ui else nil
	return not (typeof(ui) == "table" and ui.subtitles == 0)
end

local function subtitleText(sub: HeritageCinematic.Subtitle): string
	local english = CinematicShots.Language == "EN"
	local group = if english then (Strings :: any).CinematicEnglish else (Strings :: any).Cinematic
	local heritage = if typeof(group) == "table" then group.Heritage else nil
	local value = if typeof(heritage) == "table" then heritage[sub.key] else nil
	if typeof(value) == "string" and value ~= "" then
		return value
	end
	return if english then sub.en else sub.fr
end

-- ===== Calque propre (voile ou noir, bandes, vignette, sous-titre) =====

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
	gui.DisplayOrder = 19 -- sous l'indication « passer » (MET_CinematicV2, 21)
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	local function bar(name: string): Frame
		local item = frame(gui, name, Color3.new(0, 0, 0), 0)
		item.Size = UDim2.fromScale(0, 0)
		item.ZIndex = 3
		return item
	end
	local bars = { top = bar("BarTop"), bottom = bar("BarBottom"), left = bar("BarLeft"), right = bar("BarRight") }
	bars.bottom.AnchorPoint = Vector2.new(0, 1)
	bars.right.AnchorPoint = Vector2.new(1, 0)
	-- Sous-titre : la bande sombre EST le fond du texte (taille automatique, marges).
	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.AnchorPoint = Vector2.new(0.5, 1)
	subtitle.AutomaticSize = Enum.AutomaticSize.XY
	subtitle.Size = UDim2.fromOffset(0, 0)
	subtitle.BackgroundColor3 = Color3.new(0, 0, 0)
	subtitle.BackgroundTransparency = 1
	subtitle.BorderSizePixel = 0
	subtitle.FontFace = SUBTITLE_FONT
	subtitle.TextColor3 = TEXT_COLOR
	subtitle.TextTransparency = 1
	subtitle.TextWrapped = true
	subtitle.TextXAlignment = Enum.TextXAlignment.Center
	subtitle.Text = ""
	subtitle.ZIndex = 4
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = subtitle
	local padding = Instance.new("UIPadding")
	padding.Parent = subtitle
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.Parent = subtitle
	subtitle.Parent = gui
	local cover = frame(gui, "Cover", Color3.new(0, 0, 0), 0)
	cover.ZIndex = 5
	gui.Parent = playerGui
	return {
		gui = gui,
		cover = cover,
		bars = bars,
		vignette = vignette,
		subtitle = subtitle,
		padding = padding,
		sizeLimit = sizeLimit,
	}
end

-- ===== Préchargement (étape 2 de la quête, puis au départ) =====

function HeritagePlayer.Prepare(ctx: SceneContext?)
	MusicClock.Preload()
	Foley.Preload()
	AnimationBank.Preload()
	if ctx then
		local okPoints, points = pcall(HeritageScene.StreamPoints, ctx)
		if okPoints then
			task.spawn(Prestream.Request, points, 0)
		end
	end
end

-- ===== Clics de la machine à écrire =====

local function makeClicks(): (Folder?, { Sound })
	local old = SoundService:FindFirstChild(CLICK_FOLDER)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = CLICK_FOLDER
	local sounds: { Sound } = {}
	local volume = percent("audio", "interface", 0.8)
	for index, click in CFG.TypeClicks do
		local id = (FeedbackSounds :: any)[click.sound]
		if typeof(id) == "string" and id ~= "" then
			local sound = Instance.new("Sound")
			sound.Name = `Click{index}`
			sound.SoundId = id
			sound.Volume = click.volume * volume
			sound.PlaybackSpeed = click.pitch
			sound:SetAttribute("MET_BasePitch", click.pitch)
			sound.Parent = folder
			table.insert(sounds, sound)
		end
	end
	folder.Parent = SoundService
	return folder, sounds
end

-- ===== Départ =====

function HeritagePlayer.Begin(ctx: SceneContext, options: Rules.Options, device: string, onCover: () -> ()): Session
	local playerGui = player:WaitForChild("PlayerGui")
	local camera = Workspace.CurrentCamera
	assert(camera, "[Heritage] pas de caméra")
	local t0 = if options.short then CFG.ShortFrom else 0
	local fx = makeFx(playerGui)
	if options.short then
		local from = os.clock()
		while os.clock() - from < 0.5 do
			fx.cover.BackgroundTransparency = 1 - (os.clock() - from) / 0.5
			task.wait()
		end
	end
	fx.cover.BackgroundTransparency = 0
	onCover()
	CinematicOverlay.Mount(playerGui)
	CinematicOverlay.SetVisible(true)
	CinematicOverlay.SetCover(0)
	-- Manette et clavier : la touche se MAINTIENT (Step, SkipHoldSeconds) ; l'indice le dit (tests du 12/12 : « Passer »
	-- et un appui court sans effet = « impossible de passer »). Tactile : le bouton passe au premier appui.
	local cinematicStrings = (Strings :: any).Cinematic
	local skipLabel = if device == "Touch" then cinematicStrings.Skip else cinematicStrings.SkipHold
	SequencePlayer.SetSkipHint(device, if typeof(skipLabel) == "string" then skipLabel else "Passer")
	local ui = UiHider.Begin({ OVERLAY_NAME, FX_NAME }, ctx.world.valley)
	local hider = PlayerHider.Begin()
	local freeze = LightFreeze.Begin()
	LightFreeze.SetDofAllowed(freeze, false) -- pas de mise au point en v2
	LightFreeze.SetBlur(freeze, 0) -- pas de flou en v2
	local tierName, tier = ParticleBudget.Read()
	local savedFov = camera.FieldOfView
	local partial = { ui = ui, hider = hider, freeze = freeze, fx = fx, savedFov = savedFov }
	local ok, result = pcall(function(): Session
		AnimationBank.Preload()
		local clock = MusicClock.New(percent("audio", "music", 0.8), options.slowAudio)
		-- Bruitages créés tout de suite : ils se chargent pendant l'attente de la musique (noir, 2 s au plus).
		local foley = Foley.New(percent("audio", "effects", 0.8), percent("audio", "ambience", 0.8), t0)
		local scene = HeritageScene.Build(ctx, tier, options.anims, options.standIn)
		local points = HeritageScene.StreamPoints(ctx)
		for _, shot in CFG.Shots do
			local cf = scene.cameraAt(shot.from + 0.5)
			table.insert(points, cf.Position)
			table.insert(points, cf.Position + cf.LookVector * 30)
		end
		local streamFrom = os.clock()
		Prestream.Request(points, 1.5)
		local keeper = StreamKeeper.New(CFG.Duration, function(t: number): (Vector3, Vector3)
			local cf = scene.cameraAt(t)
			return cf.Position, cf.Position + cf.LookVector * 40
		end, "Heritage")
		StreamKeeper.Prime(keeper, math.max(0.5, 2 - (os.clock() - streamFrom)))
		local ready = MusicClock.WaitReady(clock, CFG.LoadWaitSeconds, t0)
		print(
			`[Heritage] départ : musique {if ready
				then "prête"
				else "pas prête (horloge interne, entrée en fondu à son arrivée)"}, `
				.. `particules {tierName} (x{tier.factor}), format {options.aspectName or "écran"}, `
				.. `{if options.short then "version courte" else "version complète"}, `
				.. `{if options.anims then "animations publiées" else "poses tenues"}, `
				.. `{if ctx.reduced then "mouvements réduits" else "mouvements normaux"}`
		)
		for _, line in scene.report() do
			print(`[Heritage] scène : {line}`)
		end
		local lines: { Line } = {}
		for _, sub in CFG.Subtitles do
			local text = subtitleText(sub)
			table.insert(lines, {
				sub = sub,
				text = text,
				schedule = Rules.TypeSchedule(text, CFG.TypeRate, CFG.TypePause),
				typeFrom = sub.at + CFG.TypeDelay,
			})
		end
		local cuesFired: { [number]: boolean } = {}
		for index, cue in CFG.Cues do
			if cue.at < t0 then
				cuesFired[index] = true
			end
		end
		local clicksOn = not ctx.reduced and tierName ~= "Low"
		local clickFolder, clicks = nil, {}
		if clicksOn then
			clickFolder, clicks = makeClicks()
		end
		local session: Session = {
			ctx = ctx,
			options = options,
			scene = scene,
			clock = clock,
			foley = foley,
			freeze = freeze,
			ui = ui,
			hider = hider,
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
			lines = lines,
			lastT = t0,
			frame = 0,
			lastClickFrame = -100,
			clicks = clicks,
			clickFolder = clickFolder,
			clicksOn = clicksOn and #clicks > 0,
			duck = 1,
			random = Random.new(),
			subtitlesOn = subtitlesAllowed(),
			textScale = textScale(device),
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
		pcall(Foley.ReleaseFolder)
		-- Musique créée avant l'échec : son dossier ferait taire MusicController pour toujours.
		local music = SoundService:FindFirstChild("MET_CinematicMusic")
		if music then
			music:Destroy()
		end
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
	session.exitFrom = 1 - session.fx.cover.BackgroundTransparency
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
	step("bruitages", function()
		Foley.Release(session.foley)
	end)
	step("clics", function()
		if session.clickFolder then
			session.clickFolder:Destroy()
		end
	end)
	step("chargement", function()
		StreamKeeper.Stop(session.keeper)
	end)
	step("scène", session.scene.cleanup)
	step("accessoires", Props.ClearAll)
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
			.. `{string.format("%.3f", session.worst)} s`
	)
end

function HeritagePlayer.Abort(session: Session)
	session.ending = "Skipped"
	session.fx.cover.BackgroundColor3 = Color3.new(0, 0, 0)
	session.fx.cover.BackgroundTransparency = 0
	restore(session)
	session.fx.gui:Destroy()
end

-- ===== Sous-titres =====

local function playClick(session: Session)
	local count = #session.clicks
	if count == 0 then
		return
	end
	local sound = session.clicks[session.random:NextInteger(1, count)]
	local base = sound:GetAttribute("MET_BasePitch")
	local jitter = CFG.TypePitchJitter
	sound.PlaybackSpeed = (if typeof(base) == "number" then base else 1)
		* (1 - jitter + session.random:NextNumber() * 2 * jitter)
	sound.TimePosition = 0
	sound:Play()
end

-- Renvoie vrai si une ligne est en train de se taper (abaissement de la musique).
local function stepSubtitles(session: Session, t: number, viewport: Vector2, contentBottom: number): boolean
	local label = session.fx.subtitle
	local active: Line? = nil
	for _, line in session.lines do
		if t >= line.sub.at and t <= line.sub.out + CFG.SubtitleFade then
			active = line
			break
		end
	end
	if active == nil or not session.subtitlesOn then
		label.BackgroundTransparency = 1
		label.TextTransparency = 1
		session.lastT = t
		return false
	end
	local line = active :: Line
	if label.Text ~= line.text then
		label.Text = line.text
	end
	local band, text = Rules.SubtitleAlpha(t, line.sub.at, line.sub.out, CFG.SubtitleFade)
	label.BackgroundTransparency = 1 - CFG.SubtitleBand * band
	label.TextTransparency = 1 - text
	-- Taille : 26 px à 720p, jamais moins de 22 px (téléphone), x échelle d'interface.
	local px = math.max(CFG.SubtitleMinPx, math.floor(CFG.SubtitlePx720 * viewport.Y / 720)) * session.textScale
	label.TextSize = math.floor(px)
	session.fx.padding.PaddingLeft = UDim.new(0, math.floor(px * 0.8))
	session.fx.padding.PaddingRight = UDim.new(0, math.floor(px * 0.8))
	session.fx.padding.PaddingTop = UDim.new(0, math.floor(px * 0.3))
	session.fx.padding.PaddingBottom = UDim.new(0, math.floor(px * 0.35))
	session.fx.sizeLimit.MaxSize = Vector2.new(viewport.X * 0.8, math.huge)
	label.Position = UDim2.new(0.5, 0, 0, contentBottom - viewport.Y * 0.03)
	-- Frappe : « réduire les mouvements » = ligne entière d'un coup, sans clic.
	local typing = false
	if session.ctx.reduced or line.schedule.count == 0 then
		label.MaxVisibleGraphemes = -1
	else
		local elapsed = t - line.typeFrom
		local visible = Rules.TypeVisible(line.schedule, elapsed)
		label.MaxVisibleGraphemes = if visible >= line.schedule.count then -1 else visible
		typing = elapsed >= 0 and visible < line.schedule.count
		if session.clicksOn and t > session.lastT then
			local due = Rules.TypeClicksBetween(line.schedule, session.lastT - line.typeFrom, elapsed)
			if due > 0 and session.frame - session.lastClickFrame >= CFG.TypeClickFrames then
				session.lastClickFrame = session.frame
				playClick(session)
			end
		end
	end
	session.lastT = t
	return typing
end

-- ===== Une image =====

function HeritagePlayer.Step(session: Session, dt: number): Status
	local now = os.clock()
	local fx = session.fx
	session.frame += 1
	if session.doneAt then
		local u = math.clamp((now - (session.doneAt :: number)) / CFG.ExitReveal, 0, 1)
		fx.cover.BackgroundTransparency = u
		if u >= 1 then
			fx.gui:Destroy()
			return "Done"
		end
		return "Exiting"
	end
	if session.exitAt then
		local u = math.clamp((now - (session.exitAt :: number)) / CFG.ExitFade, 0, 1)
		local cover = session.exitFrom + (1 - session.exitFrom) * u
		-- Le voile coloré d'une transition en cours passe au noir.
		fx.cover.BackgroundColor3 = fx.cover.BackgroundColor3:Lerp(Color3.new(0, 0, 0), u)
		fx.cover.BackgroundTransparency = 1 - cover
		fx.subtitle.TextTransparency = math.max(fx.subtitle.TextTransparency, u)
		fx.subtitle.BackgroundTransparency =
			math.max(fx.subtitle.BackgroundTransparency, 1 - (1 - u) * CFG.SubtitleBand)
		MusicClock.SetFade(session.clock, 1 - u)
		Foley.SetFade(session.foley, 1 - u)
		if u >= 1 then
			restore(session)
			session.doneAt = now
		end
		return "Exiting"
	end

	-- Horloge de la musique (abaissée de 10 % pendant la frappe d'un sous-titre).
	local t, source, audioT = MusicClock.Step(session.clock, now, session.duck)
	local shots = CFG.Shots
	local skipPlan = session.options.skipAt
	if skipPlan then
		local at = Rules.ShotStart(shots, skipPlan)
		if at and t >= at + 0.5 then
			print(`[Heritage] débogage : passage demandé au plan {skipPlan} ({string.format("%.2f", t)} s)`)
			HeritagePlayer.RequestSkip(session)
			return "Exiting"
		end
	end
	local down = InputController.GetState("SkipCinematic") == true
	local heldSince, fire = Rules.HoldStep(session.heldSince, down, now, CFG.SkipHoldSeconds)
	session.heldSince = heldSince
	if fire and HeritagePlayer.RequestSkip(session) then
		return "Exiting"
	end
	if t >= CFG.Duration then
		session.ending = "Finished"
		session.exitAt = now
		session.exitFrom = 1 - fx.cover.BackgroundTransparency
		return "Exiting"
	end

	local shotIndex = Rules.ShotIndexAt(shots, t)
	local shot = shots[shotIndex]
	if shotIndex ~= session.lastShot then
		session.lastShot = shotIndex
		local drift = if audioT then math.abs(t - audioT :: number) else nil
		if drift then
			session.worst = math.max(session.worst, drift)
		end
		local cover = Rules.CoverAt(CFG.Transitions, t)
		print(
			`[Heritage] plan {shot.code} « {shot.title} » à {string.format("%.2f", t)} s (prévu `
				.. `{string.format("%.2f", shot.from)}), couverture {string.format("%.2f", cover)}, horloge {source}, `
				.. `écart image/son {if drift then string.format("%.3f", drift) .. " s" else "sans son"}`
				.. (if drift and drift > CFG.DriftTolerance then " (au-delà de la tolérance)" else "")
		)
	end

	-- Caméra fixe du plan, format simulé (bandes) et bandes noires.
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
	local screenAspect = if viewport.Y > 0 then viewport.X / viewport.Y else 16 / 9
	local target = session.options.aspect
	local sideShare, topShare = Rules.AspectBars(screenAspect, target)
	local contentAspect = target or screenAspect
	local contentHeight = 1 - 2 * topShare
	local box = Rules.Letterbox(contentAspect, CFG.Framing) * contentHeight
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local cf, fov = session.scene.cameraAt(t)
		camera.CFrame = cf
		camera.FieldOfView = if target then Rules.SimulatedFov(fov, screenAspect, target) else fov
	end
	local bars = fx.bars
	bars.top.Size = UDim2.fromScale(1, topShare + box)
	bars.bottom.Position = UDim2.fromScale(0, 1)
	bars.bottom.Size = UDim2.fromScale(1, topShare + box)
	bars.left.Size = UDim2.fromScale(sideShare, 1)
	bars.right.Position = UDim2.fromScale(1, 0)
	bars.right.Size = UDim2.fromScale(sideShare, 1)

	-- Noir ou voile ; étalonnage (change pendant la tenue de la transition).
	local cover, index = Rules.CoverAt(CFG.Transitions, t)
	local transition = if index then CFG.Transitions[index] else nil
	fx.cover.BackgroundColor3 = if transition
			and transition.kind == "Veil"
			and transition.color
		then transition.color :: Color3
		else Color3.new(0, 0, 0)
	fx.cover.BackgroundTransparency = 1 - cover
	local fromName, toName, alpha = Rules.GradeAt(CFG.GradeKeys, t)
	local grade = Rules.LerpGrade(CFG.Grades[fromName], CFG.Grades[toName], alpha)
	LightFreeze.Apply(session.freeze, grade)
	for _, edge in fx.vignette do
		edge.BackgroundTransparency = 1 - grade.vignette
	end

	-- Scène.
	local ok, err = pcall(session.scene.update, t)
	if not ok then
		warn(`[Heritage] scène : {err}`)
	end
	-- Sous-titres (bas de la zone visible, au-dessus de la bande noire).
	local typing = stepSubtitles(session, t, viewport, viewport.Y * (1 - topShare - box))
	local wantDuck = if typing then CFG.TypeDuck else 1
	session.duck += (wantDuck - session.duck) * math.clamp(dt * 6, 0, 1)
	-- Sons : bruitages sur l'horloge de la musique ; ponctuations jamais jouées en retard (saut, reprise).
	Foley.Step(session.foley, t)
	for i, cue in CFG.Cues do
		if not session.cuesFired[i] then
			local state = Rules.FoleyHitState(cue.at, t, CFG.FoleyLate)
			if state ~= "Wait" then
				session.cuesFired[i] = true
				if state == "Play" then
					SequencePlayer.PlayCue(cue.sound)
				end
			end
		end
	end
	UiHider.SetHintAlpha(Rules.HintAlpha(now, session.lastInput, CFG.HintSeconds, CFG.HintFade))
	if now - session.lastHidePoll >= 0.25 then
		session.lastHidePoll = now
		PlayerHider.StepOwn(session.hider)
		PlayerHider.Refresh(session.hider)
		LightFreeze.Watch(session.freeze)
	end
	StreamKeeper.Update(session.keeper, t)
	return "Playing"
end

return HeritagePlayer
