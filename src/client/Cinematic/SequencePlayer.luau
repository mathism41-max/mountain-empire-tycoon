--!strict
-- SequencePlayer : lecture d'une cinématique v2 (Config/CinematicShots) image par image : caméra locale, calques d'écran, accessoires de la scène, sons des repères, passage ; et versions « désactivées ». Propriétaire : lead-luau-developer.
--
-- Appelé par Controllers/CinematicController (qui gère le gel du jeu, le contexte d'entrée, les signaux Started /
-- Ended et l'accusé « déjà vu »). Ce module ne touche ni au réseau ni au vrai personnage (copies locales seulement).
-- Ordre d'un lancement (Begin) : capture de la caméra de jeu AVANT le gel -> noir -> chargement des points lointains
-- (RequestStreamAroundAsync, au plus Cinematics.StreamTimeout s) -> construction de la scène (sujets, accessoires
-- cachés) -> construction des trajets (ShotRules.Build) -> 1re image sans fondu (« ouverture sèche »).
-- À chaque image (Step) : caméra (ShotRules.Sample, plafond Cinematics.MaxAboveGround et plancher
-- CinematicShots.MinClearance au-dessus du sol réel), mise au point de la profondeur de champ sur le point regardé
-- (ImageGradeRules.CinematicFocus : sujet net, aucun flou sur un plan large ; Play du 2026-12-10), calques
-- (ShotRules.Overlay, TextFrame), scène, sons.
-- Chargement pendant la lecture (2026-12-08, retour PS5 : objets lointains qui disparaissaient) : StreamKeeper
-- redemande le chargement autour des points de la trajectoire (caméra et point devant elle), Cinematics.StreamPath.Lead
-- secondes avant le passage de la caméra (échéancier pur : Utilities/CinematicLoading). Depuis le 2026-12-09 : les
-- points des premières secondes sont attendus pendant le noir de départ (StreamKeeper.Prime, au plus PRIME_TIMEOUT s)
-- et un bilan « [StreamKeeper] <séquence> : … à temps, … en retard » est écrit à la fin.
-- Fin (Stop) : scène nettoyée (accessoires retirés, vraies pièces et éclairage rendus), caméra posée EXACTEMENT sur la
-- caméra de jeu de la séquence, angle de vue du jeu rendu.
-- Musique (ouverture, 2026-12-07) : CinematicShots.MusicId, son LOCAL (SoundService de ce client), préchargé pendant
-- le noir de départ, lancé à la 1re image où il est chargé (à la bonne position : MusicStartAt + temps écoulé),
-- volume = MusicVolume x réglage « Musique » du joueur, fondus d'entrée et de sortie ; un passage la coupe en fondu
-- en même temps que le noir (SkipFade) ; détruite à la fin.

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicShots = require(Shared:WaitForChild("Config"):WaitForChild("CinematicShots"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))
local ImageGradeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ImageGradeRules"))
local ShotRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ShotRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local CinematicOverlay = require(UI:WaitForChild("CinematicOverlay"))
local FeedbackSounds = require(UI:WaitForChild("FeedbackSounds"))
local Notices = require(UI:WaitForChild("Notices"))
local Strings = require(UI:WaitForChild("Strings"))

local SettingsController = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("SettingsController"))

local Props = require(script.Parent:WaitForChild("Props"))
local StreamKeeper = require(script.Parent:WaitForChild("StreamKeeper"))

local player = Players.LocalPlayer

-- Données du monde fournies par CinematicController.
export type WorldContext = {
	valley: Model,
	station: Instance?,
	origin: CFrame,
	studsPerMeter: number,
	groundAt: (x: number, z: number) -> number?,
	character: Model,
	root: BasePart,
}

-- Contexte d'une scène (WorldContext + caméra de jeu capturée, textes, réglages).
export type SceneContext = {
	world: WorldContext,
	gameCamera: CFrame,
	gameFocus: Vector3,
	defaultFov: number,
	sequence: ShotRules.Sequence,
	reduced: boolean,
	text: (key: string) -> string,
	toWorld: (xMeters: number, zMeters: number) -> Vector3, -- point au sol (repère de la vallée, mètres)
}

export type Scene = {
	subjects: { [string]: CFrame },
	gameCamera: CFrame?, -- caméra de fin imposée par la scène (ouverture : regard vers la 1re plaque)
	gameFocus: Vector3?,
	update: (t: number) -> (),
	-- Réglage à l'œil en Studio (facultatifs) : `retime` rend l'instant à montrer (plan figé), `adjust` change le cadre.
	retime: ((t: number) -> number)?,
	adjust: ((t: number, frame: ShotRules.CameraFrame) -> ())?,
	finish: (skipped: boolean) -> (),
	cleanup: () -> (),
}

export type SceneModule = {
	StreamPoints: (ctx: SceneContext) -> { Vector3 },
	Build: (ctx: SceneContext) -> Scene,
	Disabled: ((ctx: SceneContext) -> ())?,
}

export type Session = {
	id: string,
	sequence: ShotRules.Sequence,
	built: ShotRules.Built,
	scene: Scene,
	ctx: SceneContext,
	stage: ShotRules.Stage,
	reduced: boolean,
	startedAt: number,
	skipAt: number?,
	cuesFired: { [number]: boolean },
	textCounts: { [string]: number },
	savedFov: number,
	stopped: boolean,
	music: Sound?,
	musicStarted: boolean,
	musicVolume: number,
	stream: StreamKeeper.Keeper?, -- chargement le long de la trajectoire (nil sans StreamingEnabled)
}

local SequencePlayer = {}

local SKIP_FADE = Cinematics.SkipFade
local FOCUS_MAX_OFFSET = 6 -- studs : au-delà, le point regardé capturé n'est pas celui du personnage
local DEFAULT_FOCUS = Vector3.new(0, 1.5, 0)
local MUSIC_NAME = "MET_CinematicMusic"
local PRIME_TIMEOUT = 2 -- secondes : attente au plus des premiers points de la trajectoire (StreamKeeper.Prime)

-- ===== Mise au point (Play du 2026-12-10 : plans larges tout flous) =====

-- Profondeur de champ des cinématiques (Controllers/ImageGradeController l'allume à Started et l'éteint à Ended,
-- selon les Paramètres) : ici, seulement la mise au point de chaque image, sur le point regardé (ImageGradeRules
-- .CinematicFocus). Jamais allumée ici. Écrite seulement quand elle change (comparée aux valeurs de l'effet lui-même :
-- ImageGradeController les remet à leur départ à chaque Started, dans n'importe quel ordre avec la 1re image).
local DOF_NAME = "MET_CinematicDof"

local function applyFocus(distance: number)
	local effect = Lighting:FindFirstChild(DOF_NAME)
	if effect == nil or not effect:IsA("DepthOfFieldEffect") then
		return
	end
	local focus = ImageGradeRules.CinematicFocus(distance)
	if
		math.abs(effect.FocusDistance - focus.focus) < 0.25
		and math.abs(effect.InFocusRadius - focus.radius) < 0.25
		and math.abs(effect.FarIntensity - focus.far) < 0.005
		and math.abs(effect.NearIntensity - focus.near) < 0.005
	then
		return
	end
	effect.FocusDistance = focus.focus
	effect.InFocusRadius = focus.radius
	effect.FarIntensity = focus.far
	effect.NearIntensity = focus.near
end

-- ===== Textes =====

-- Groupe de textes (Strings.Cinematic.<groupe>) : « Opening », « Summit » (paliers du grand chalet, clés à créer par
-- l'ui-ux si un titre est ajouté), sinon « Notebook ».
local function textGroup(sequenceId: string): string
	if sequenceId == "Opening" or sequenceId == "OpeningShort" then
		return "Opening"
	elseif string.sub(sequenceId, 1, 6) == "Summit" then
		return "Summit"
	elseif string.sub(sequenceId, 1, 7) == "Village" then
		return "Village"
	end
	return "Notebook"
end

local function makeText(group: string): (key: string) -> string
	local french = (Strings.Cinematic :: any)[group]
	local english = ((Strings :: any).CinematicEnglish or {})[group]
	local source = if CinematicShots.Language == "EN" and typeof(english) == "table" then english else french
	return function(key: string): string
		local value = if typeof(source) == "table" then source[key] else nil
		if typeof(value) ~= "string" and typeof(french) == "table" then
			value = french[key]
		end
		return if typeof(value) == "string" then value else key
	end
end

-- ===== Sons (ceux déjà relevés dans UI/FeedbackSounds, ou un identifiant « rbxassetid:// » de CinematicShots) =====

local function playCue(name: string)
	local keys = CinematicShots.Sounds[name]
	if keys == nil then
		return
	end
	for _, key in keys do
		local direct = string.sub(key, 1, 13) == "rbxassetid://"
		local id = if direct then key else (FeedbackSounds :: any)[key]
		if typeof(id) == "string" and id ~= "" and id ~= "rbxassetid://" then
			local tuning: { volume: number, pitch: number }? = if direct then nil else FeedbackSounds.Tuning[key]
			local sound = Instance.new("Sound")
			sound.SoundId = id
			sound.Volume = 0.6 * (if tuning then tuning.volume else 1)
			sound.PlaybackSpeed = math.clamp(if tuning then tuning.pitch else 1, 0.5, 2)
			sound.Parent = SoundService
			sound:Play()
			sound.Ended:Once(function()
				sound:Destroy()
			end)
			task.delay(6, function()
				if sound.Parent then
					sound:Destroy()
				end
			end)
			return
		end
	end
end

-- ===== Musique (son local, jamais répliqué) =====

-- Volume de la musique : MusicVolume x réglage « Musique » du joueur (0..100 %, 80 par défaut).
local function musicVolume(): number
	local ok, settings = pcall(SettingsController.Get)
	local audio = if ok and typeof(settings) == "table" then (settings :: any).audio else nil
	local percent = if typeof(audio) == "table" then audio.music else nil
	local factor = if typeof(percent) == "number" and percent == percent then math.clamp(percent / 100, 0, 1) else 0.8
	return CinematicShots.MusicVolume * factor
end

-- Crée et précharge la musique d'une séquence (nil : pas de musique, ou volume nul).
local function makeMusic(sequenceId: string): (Sound?, number)
	local id = CinematicShots.MusicId
	if not CinematicShots.MusicSequences[sequenceId] or id == "" then
		return nil, 0
	end
	local volume = musicVolume()
	if volume <= 0 then
		return nil, 0
	end
	local sound = Instance.new("Sound")
	sound.Name = MUSIC_NAME
	sound.SoundId = id
	sound.Looped = false
	sound.Volume = 0
	sound.Parent = SoundService
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync({ sound })
		end)
		if not ok then
			warn(`[Cinematic] musique non chargée : {err}`)
		end
	end)
	return sound, volume
end

-- Lance la musique dès qu'elle est chargée (à la position du temps écoulé), puis règle les fondus.
local function updateMusic(session: Session, t: number, now: number)
	local music = session.music
	if music == nil or music.Parent == nil then
		return
	end
	local skipAt = session.skipAt
	if not session.musicStarted and skipAt == nil and music.IsLoaded then
		session.musicStarted = true
		local startAt = CinematicShots.MusicStartAt[session.id] or 0
		music.TimePosition = math.max(0, startAt + t)
		music:Play()
	end
	local fadeIn = CinematicShots.MusicFadeIn
	local fadeOut = CinematicShots.MusicFadeOut
	local envelope = (if fadeIn > 0 then math.clamp(t / fadeIn, 0, 1) else 1)
		* (if fadeOut > 0 then math.clamp((session.sequence.duration - t) / fadeOut, 0, 1) else 1)
	if skipAt then
		envelope *= 1 - math.clamp((now - skipAt) / SKIP_FADE, 0, 1)
	end
	music.Volume = session.musicVolume * envelope
end

local function destroyMusic()
	for _, child in SoundService:GetChildren() do
		if child:IsA("Sound") and child.Name == MUSIC_NAME then
			child:Stop()
			child:Destroy()
		end
	end
end

-- ===== Caméra de jeu =====

-- Capture la caméra de jeu (à faire AVANT le gel) : repère, point regardé (Camera.Focus s'il est près du personnage),
-- angle de vue.
function SequencePlayer.CaptureGameCamera(root: BasePart): (CFrame, Vector3, number)
	local camera = Workspace.CurrentCamera
	local focus = root.Position + DEFAULT_FOCUS
	if camera == nil then
		local fallback = CFrame.lookAt(focus - root.CFrame.LookVector * 12 + Vector3.new(0, 3, 0), focus)
		return fallback, focus, Cinematics.DefaultFov
	end
	local captured = camera.Focus.Position
	if (captured - root.Position).Magnitude <= FOCUS_MAX_OFFSET then
		focus = captured
	end
	local cf = camera.CFrame
	if (cf.Position - focus).Magnitude < 1 then
		cf = CFrame.lookAt(focus - root.CFrame.LookVector * 12 + Vector3.new(0, 3, 0), focus)
	end
	return cf, focus, camera.FieldOfView
end

-- ===== Lancement =====

local function streamAround(points: { Vector3 })
	if not Workspace.StreamingEnabled or #points == 0 then
		return
	end
	local pending = #points
	for _, point in points do
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(point, Cinematics.StreamTimeout)
			end)
			pending -= 1
		end)
	end
	local deadline = os.clock() + Cinematics.StreamTimeout
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

local function makeToWorld(world: WorldContext): (number, number) -> Vector3
	return function(xMeters: number, zMeters: number): Vector3
		local s = world.studsPerMeter
		local flatPoint = (world.origin * CFrame.new(xMeters * s, 0, zMeters * s)).Position
		local y = world.groundAt(flatPoint.X, flatPoint.Z)
		return Vector3.new(flatPoint.X, if typeof(y) == "number" then y else world.origin.Y, flatPoint.Z)
	end
end

-- Contexte d'une scène (sans rien créer) : sert au lancement et aux versions « désactivées ».
function SequencePlayer.MakeContext(
	sequenceId: string,
	world: WorldContext,
	gameCamera: CFrame,
	gameFocus: Vector3,
	defaultFov: number,
	reduced: boolean
): SceneContext?
	local sequence = CinematicShots.Sequences[sequenceId]
	if sequence == nil then
		return nil
	end
	return {
		world = world,
		gameCamera = gameCamera,
		gameFocus = gameFocus,
		defaultFov = defaultFov,
		sequence = sequence,
		reduced = reduced,
		text = makeText(textGroup(sequenceId)),
		toWorld = makeToWorld(world),
	}
end

-- Prépare et démarre une séquence (yield : chargement). `cover()` est appelé dès que le noir doit être posé (le
-- contrôleur gèle le jeu à ce moment). Erreur levée si la scène ne se construit pas (le contrôleur se replie).
function SequencePlayer.Begin(
	ctx: SceneContext,
	sceneModule: SceneModule,
	savedFov: number,
	device: string,
	cover: () -> ()
): Session
	CinematicOverlay.Mount(player:WaitForChild("PlayerGui"))
	CinematicOverlay.SetVisible(true)
	CinematicOverlay.SetCover(1)
	CinematicOverlay.Render(ShotRules.Overlay(ctx.sequence, 0, ctx.reduced), {})
	cover()
	destroyMusic()
	local music, volume = makeMusic(ctx.sequence.id)
	streamAround(sceneModule.StreamPoints(ctx))
	local scene = sceneModule.Build(ctx)
	-- A3 (revue QA) : une erreur APRÈS la scène construite défait ses masquages (cleanup) avant d'être relancée.
	local prepared, stage, built, counts = pcall(function()
		local stage: ShotRules.Stage = {
			subjects = scene.subjects,
			origin = ctx.world.origin,
			studsPerMeter = ctx.world.studsPerMeter,
			groundAt = ctx.world.groundAt,
			gameCamera = scene.gameCamera or ctx.gameCamera,
			gameFocus = scene.gameFocus or ctx.gameFocus,
			defaultFov = ctx.defaultFov,
		}
		local built = ShotRules.Build(ctx.sequence, stage)
		-- Textes d'écran de la séquence (logo : titre et sous-titre ensemble).
		local defs: { CinematicOverlay.TextDef } = {}
		for _, event in ctx.sequence.texts do
			local text = ctx.text(event.key)
			if event.slot == "Hint" then
				local keyName = if device == "Gamepad" then "BuildKeyGamepad" else "BuildKeyKeyboard"
				text = `{ctx.text(keyName)} {text}`
			end
			table.insert(defs, {
				id = event.id,
				style = event.style,
				slot = event.slot,
				text = text,
				subtitle = if event.slot == "Logo" then ctx.text("Subtitle") else nil,
			})
		end
		CinematicOverlay.Prepare(defs)
		local counts: { [string]: number } = {}
		for _, event in ctx.sequence.texts do
			counts[event.id] = CinematicOverlay.UnitCount(event.id)
		end
		return stage, built, counts
	end)
	if not prepared then
		local cleaned, cleanErr = pcall(scene.cleanup)
		if not cleaned then
			warn(`[SequencePlayer] {ctx.sequence.id} : nettoyage après échec : {cleanErr}`)
		end
		error(stage, 0)
	end
	local reduced = ctx.reduced
	local stream = StreamKeeper.New(ctx.sequence.duration, function(t: number): (Vector3, Vector3)
		local frame = ShotRules.Sample(built, t, reduced)
		return frame.position, frame.look - frame.position
	end, ctx.sequence.id)
	-- 2026-12-09 : points des premières secondes chargés pendant le noir (au plus PRIME_TIMEOUT s).
	StreamKeeper.Prime(stream, PRIME_TIMEOUT)
	return {
		id = ctx.sequence.id,
		sequence = ctx.sequence,
		built = built,
		scene = scene,
		ctx = ctx,
		stage = stage,
		reduced = ctx.reduced,
		startedAt = os.clock(),
		skipAt = nil,
		cuesFired = {},
		textCounts = counts,
		savedFov = savedFov,
		stopped = false,
		music = music,
		musicStarted = false,
		musicVolume = volume,
		stream = stream,
	}
end

function SequencePlayer.SetSkipHint(device: string, label: string)
	local glyph = (Strings.Cinematic :: any).Opening
	local keyboardKey = (Strings.Cinematic :: any).KeyKeyboard
	local key = if device == "Gamepad" and typeof(glyph) == "table"
		then glyph.SkipGlyph
		elseif typeof(keyboardKey) == "string" then keyboardKey
		else label
	CinematicOverlay.SetSkipHint(device, if device == "Touch" then label else `{key}  {label}`)
end

function SequencePlayer.RequestSkip(session: Session): boolean
	if session.stopped or session.skipAt ~= nil then
		return false
	end
	session.skipAt = os.clock()
	return true
end

-- Une image. Renvoie "Playing", "Done" (fin normale) ou "Skipped" (noir complet atteint après un passage).
function SequencePlayer.Step(session: Session): "Playing" | "Done" | "Skipped"
	if session.stopped then
		return "Done"
	end
	local now = os.clock()
	local t = now - session.startedAt
	local retime = session.scene.retime
	if retime then
		local wanted = retime(t)
		if wanted ~= t then
			session.startedAt = now - wanted -- la lecture repart de là quand le plan est relâché
			t = wanted
		end
	end
	StreamKeeper.Update(session.stream, t)
	local skipAt = session.skipAt
	if skipAt then
		local alpha = math.clamp((now - skipAt) / SKIP_FADE, 0, 1)
		CinematicOverlay.SetCover(alpha)
		if alpha >= 1 then
			return "Skipped"
		end
	else
		CinematicOverlay.SetCover(0)
	end
	local sequence = session.sequence
	updateMusic(session, t, now)
	local frame = ShotRules.Sample(session.built, t, session.reduced)
	local adjust = session.scene.adjust
	if adjust then
		adjust(t, frame)
	end
	local ground = session.stage.groundAt(frame.position.X, frame.position.Z)
	frame.position =
		ShotRules.ClampHeight(frame.position, ground, CinematicShots.MinClearance, Cinematics.MaxAboveGround)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = ShotRules.CameraCFrame(frame)
		camera.FieldOfView = frame.fov
	end
	applyFocus((frame.look - frame.position).Magnitude)
	local words: { [string]: { ShotRules.WordState }? } = {}
	for _, event in sequence.texts do
		words[event.id] = ShotRules.TextFrame(event, t, session.textCounts[event.id] or 1, session.reduced)
	end
	CinematicOverlay.Render(ShotRules.Overlay(sequence, t, session.reduced), words)
	local ok, err = pcall(session.scene.update, t)
	if not ok then
		warn(`[Cinematic] scène {session.id} : {err}`)
	end
	for index, cue in sequence.cues do
		if t >= cue.at and not session.cuesFired[index] and skipAt == nil then
			session.cuesFired[index] = true
			playCue(cue.sound)
		end
	end
	if t >= sequence.duration then
		return "Done"
	end
	return "Playing"
end

-- Fin : scène nettoyée, caméra EXACTEMENT sur la caméra de jeu, angle de vue rendu, calques retirés (sauf le noir
-- d'un passage, que le contrôleur relève en fondu).
function SequencePlayer.Stop(session: Session, skipped: boolean)
	if session.stopped then
		return
	end
	session.stopped = true
	StreamKeeper.Stop(session.stream)
	session.music = nil
	destroyMusic()
	local ok, err = pcall(session.scene.finish, skipped)
	if not ok then
		warn(`[Cinematic] fin de scène {session.id} : {err}`)
	end
	local cleaned, cleanErr = pcall(session.scene.cleanup)
	if not cleaned then
		warn(`[Cinematic] nettoyage {session.id} : {cleanErr}`)
	end
	Props.ClearAll()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.CFrame = session.stage.gameCamera
		camera.FieldOfView = session.savedFov
	end
	CinematicOverlay.SetVisible(false)
	if skipped then
		CinematicOverlay.SetVisible(true)
		CinematicOverlay.SetCover(1)
		CinematicOverlay.SetSkipHint("None", "")
	end
end

-- Échec de préparation : accessoires et effets de couleur retirés, calques cachés, angle de vue rendu (la caméra de
-- jeu n'a pas encore bougé : rien d'autre à rendre).
function SequencePlayer.Abort(savedFov: number)
	destroyMusic()
	Props.ClearAll()
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = savedFov
		for _, child in camera:GetChildren() do
			if child:IsA("ColorCorrectionEffect") and string.sub(child.Name, 1, 13) == "MET_Cinematic" then
				child:Destroy()
			end
		end
	end
	CinematicOverlay.SetVisible(false)
end

-- Relève le noir d'un passage en fondu (après Stop), puis cache les calques.
function SequencePlayer.FadeBack()
	task.spawn(function()
		local from = os.clock()
		while os.clock() - from < SKIP_FADE do
			CinematicOverlay.SetCover(1 - (os.clock() - from) / SKIP_FADE)
			task.wait()
		end
		CinematicOverlay.SetCover(0)
		CinematicOverlay.SetVisible(false)
	end)
end

-- Version « désactivée » : fondu depuis le noir et bannière non bloquante (aucune prise de caméra). La bannière est une
-- carte de la file unique des messages (UI/Notices, 2026-12-07) : jamais par-dessus une trouvaille ou un chapitre déjà
-- à l'écran (elle passe juste après) ; le message d'une ligne se décale dessous.
function SequencePlayer.ShowBanner(text: string, seconds: number, fadeFromBlack: boolean)
	CinematicOverlay.Mount(player:WaitForChild("PlayerGui"))
	CinematicOverlay.SetSkipHint("None", "")
	if fadeFromBlack then
		CinematicOverlay.SetVisible(true)
		CinematicOverlay.SetCover(1)
		SequencePlayer.FadeBack()
	end
	Notices.Card({
		key = `CinematicBanner:{text}`,
		priority = Notices.Priority.Story + 5,
		duration = seconds,
		show = function(): GuiObject?
			CinematicOverlay.SetVisible(true)
			CinematicOverlay.Banner(text, seconds)
			return CinematicOverlay.BannerFrame()
		end,
		hide = function() end, -- la bannière s'efface seule (fondu de 0,3 s à la fin de `seconds`)
	})
end

-- Joue un repère sonore (CinematicShots.Sounds) hors séquence : versions « désactivées » (sifflet lointain).
function SequencePlayer.PlayCue(name: string)
	playCue(name)
end

function SequencePlayer.SkipButton(): TextButton?
	return CinematicOverlay.SkipButton()
end

return SequencePlayer
