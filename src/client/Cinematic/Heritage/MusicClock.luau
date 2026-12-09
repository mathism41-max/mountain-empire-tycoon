--!strict
-- MusicClock : musique de « L'héritage d'Émile » (deux morceaux, son LOCAL) et horloge de la cinématique calée sur elle : la caméra suit TimePosition, attente du chargement 2 s au plus, repli sur l'horloge interne, recalage du son, journal de l'écart image/son (risque 1). Propriétaire : lead-luau-developer.
--
-- - Lecture : API audio (AudioPlayer -> Wire -> AudioDeviceOutput, skill roblox-audio : tout nouveau son passe par
--   elle) ; si sa création échoue (API indisponible), repli automatique sur un `Sound` dans SoundService. Le mode
--   utilisé est écrit dans la sortie (« [Heritage] musique : API audio » ou « Sound (repli) »).
-- - Tout est rangé dans le dossier SoundService.MET_CinematicMusic : MusicController se tait en fondu tant qu'il existe
--   (même règle que la musique de l'ouverture).
-- - Volume = Track.volume x réglage « Musique » du joueur x enveloppe (HeritageCinematicRules.TrackEnvelope) x fondu de
--   sortie de la cinématique (passage ou fin : un seul chemin, HeritagePlayer).
-- - Règles de l'horloge (pures, testées) : HeritageCinematicRules.ClockStep. Le son n'est jamais attendu plus de
--   LoadWaitSeconds ; arrivé en retard, il entre en fondu à la bonne position. Débogage « slowAudio » : la musique
--   n'est déclarée prête qu'après SlowAudioDelay s (simule un téléphone lent).
--
-- API :
--   MusicClock.Preload()                                  -- non bloquant : demande les 2 morceaux au moteur
--   MusicClock.New(volumeFactor, slowAudio): Clock
--   MusicClock.WaitReady(clock, timeout, t0?): boolean     -- yield ; vrai si la 1re piste (à partir de t0) est prête
--   MusicClock.Begin(clock, now, t0?)                     -- t0 : départ (version courte : ShortFrom)
--   MusicClock.Step(clock, now, fade): (t, source, audioT?) -- fade 0..1 : part du volume gardée (sortie)
--   MusicClock.Release(clock)                             -- arrêt et destruction (après le fondu)
--   MusicClock.Mode(clock): string

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))

type Track = HeritageCinematic.Track

export type Voice = {
	track: Track,
	mode: "Audio" | "Sound",
	player: Instance, -- AudioPlayer ou Sound
	started: boolean,
	joinedAt: number?, -- temps de la cinématique où le son est entré en retard (fondu d'entrée depuis là)
	stopped: boolean,
}

export type Clock = {
	folder: Folder,
	voices: { Voice },
	state: Rules.ClockState,
	volumeFactor: number,
	readyAfter: number, -- os.clock() avant lequel la musique est déclarée « pas prête » (slowAudio)
	t: number,
	source: Rules.ClockSource,
	audioT: number?,
	mode: string,
}

local MusicClock = {}

local FOLDER_NAME = "MET_CinematicMusic" -- même nom que la musique de l'ouverture : MusicController se tait
local END_MARGIN = 0.05 -- secondes : piste considérée finie à moins de ça de sa fin
local CLOCK_CONFIG: Rules.ClockConfig = {
	ResyncSeconds = HeritageCinematic.ResyncSeconds,
	StallSeconds = HeritageCinematic.StallSeconds,
	MaxStep = HeritageCinematic.MaxStep,
}

local function readNumber(instance: Instance, property: string): number?
	local ok, value = pcall(function(): any
		return (instance :: any)[property]
	end)
	return if ok and typeof(value) == "number" and value == value then value else nil
end

local function readBool(instance: Instance, property: string): boolean
	local ok, value = pcall(function(): any
		return (instance :: any)[property]
	end)
	return ok and value == true
end

local function write(instance: Instance, property: string, value: any)
	pcall(function()
		(instance :: any)[property] = value
	end)
end

function MusicClock.Preload()
	local assets: { string } = {}
	for _, track in HeritageCinematic.Tracks do
		table.insert(assets, track.asset)
	end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(assets)
		end)
		if not ok then
			warn(`[Heritage] préchargement de la musique : {err}`)
		end
	end)
end

-- Voix sur l'API audio (AudioPlayer -> Wire -> AudioDeviceOutput) ; nil si l'API refuse.
local function audioVoice(folder: Folder, track: Track): Instance?
	local ok, result = pcall(function(): Instance
		local player = Instance.new("AudioPlayer")
		player.Name = track.id
		local assigned = pcall(function()
			(player :: any).AssetId = track.asset
		end)
		if not assigned then
			(player :: any).Asset = track.asset
		end
		(player :: any).Looping = false
		(player :: any).Volume = 0
		local output = Instance.new("AudioDeviceOutput")
		output.Name = `{track.id}_Output`
		local wire = Instance.new("Wire")
		wire.Name = `{track.id}_Wire`
		(wire :: any).SourceInstance = player;
		(wire :: any).TargetInstance = output
		output.Parent = folder
		player.Parent = folder
		wire.Parent = folder
		return player
	end)
	if ok then
		return result
	end
	warn(`[Heritage] API audio indisponible ({result}) : repli sur Sound`)
	return nil
end

local function soundVoice(folder: Folder, track: Track): Instance
	local sound = Instance.new("Sound")
	sound.Name = track.id
	sound.SoundId = track.asset
	sound.Looped = false
	sound.Volume = 0
	sound.Parent = folder
	return sound
end

function MusicClock.New(volumeFactor: number, slowAudio: boolean): Clock
	local old = SoundService:FindFirstChild(FOLDER_NAME)
	if old and old:IsA("Folder") then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = SoundService
	local voices: { Voice } = {}
	local mode = "Audio"
	for _, track in HeritageCinematic.Tracks do
		local player = audioVoice(folder, track)
		local voiceMode: "Audio" | "Sound" = "Audio"
		if player == nil then
			player = soundVoice(folder, track)
			voiceMode = "Sound"
			mode = "Sound (repli)"
		end
		table.insert(voices, {
			track = track,
			mode = voiceMode,
			player = player :: Instance,
			started = false,
			joinedAt = nil,
			stopped = false,
		})
	end
	local instances: { Instance } = {}
	for _, voice in voices do
		table.insert(instances, voice.player)
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(instances)
		end)
	end)
	print(`[Heritage] musique : {if mode == "Audio" then "API audio (AudioPlayer)" else mode}`)
	return {
		folder = folder,
		voices = voices,
		state = Rules.ClockNew(os.clock()),
		volumeFactor = math.clamp(volumeFactor, 0, 1),
		readyAfter = if slowAudio then os.clock() + HeritageCinematic.SlowAudioDelay else 0,
		t = 0,
		source = "Internal",
		audioT = nil,
		mode = mode,
	}
end

local function isReady(clock: Clock, voice: Voice): boolean
	if os.clock() < clock.readyAfter then
		return false
	end
	if voice.mode == "Audio" then
		return readBool(voice.player, "IsReady")
	end
	return readBool(voice.player, "IsLoaded")
end

function MusicClock.WaitReady(clock: Clock, timeout: number, t0: number?): boolean
	local deadline = os.clock() + timeout
	local firstIndex = Rules.FirstTrackFrom(HeritageCinematic.Tracks, t0 or 0)
	local first = if firstIndex then clock.voices[firstIndex] else nil
	while first and not isReady(clock, first) do
		if os.clock() >= deadline then
			return false
		end
		task.wait(0.05)
	end
	return first ~= nil
end

function MusicClock.Begin(clock: Clock, now: number, t0: number?)
	clock.state = Rules.ClockNew(now, t0)
	clock.t = t0 or 0
end

-- Temps de la cinématique lu sur la voix (nil si elle ne joue pas ou si elle est finie).
local function voiceTime(voice: Voice): number?
	if not voice.started or voice.stopped then
		return nil
	end
	if not readBool(voice.player, "IsPlaying") then
		return nil
	end
	local position = readNumber(voice.player, "TimePosition")
	if position == nil then
		return nil
	end
	local length = readNumber(voice.player, "TimeLength")
	if length and length > 0 and position >= length - END_MARGIN then
		return nil
	end
	return Rules.TrackTime(voice.track, position)
end

local function play(voice: Voice, position: number)
	write(voice.player, "TimePosition", math.max(0, position))
	pcall(function()
		(voice.player :: any):Play()
	end)
end

local function stop(voice: Voice)
	if voice.stopped then
		return
	end
	voice.stopped = true
	write(voice.player, "Volume", 0)
	pcall(function()
		(voice.player :: any):Stop()
	end)
end

-- Un pas : temps de l'image (suivant la musique quand elle est utilisable), source, temps lu sur le son.
function MusicClock.Step(clock: Clock, now: number, fade: number): (number, Rules.ClockSource, number?)
	local activeIndex = Rules.TrackAt(HeritageCinematic.Tracks, clock.t)
	local audioT: number? = nil
	if activeIndex then
		audioT = voiceTime(clock.voices[activeIndex])
	end
	local t, source, resync = Rules.ClockStep(clock.state, now, audioT, CLOCK_CONFIG)
	clock.t, clock.source, clock.audioT = t, source, audioT
	local wanted, position = Rules.TrackAt(HeritageCinematic.Tracks, t)
	for index, voice in clock.voices do
		local track = voice.track
		if index == wanted and position then
			if not voice.started and isReady(clock, voice) then
				voice.started = true
				if t > track.from + 0.1 then
					voice.joinedAt = t -- arrivée tardive : fondu d'entrée depuis maintenant
					print(`[Heritage] musique {track.id} arrivée en retard : entrée à {string.format("%.2f", t)} s`)
				end
				play(voice, position)
			elseif voice.started and not voice.stopped and resync then
				write(voice.player, "TimePosition", math.max(0, position))
			end
			local envelope = Rules.TrackEnvelope(track, t, voice.joinedAt)
			if not voice.stopped then
				write(voice.player, "Volume", track.volume * clock.volumeFactor * envelope * math.clamp(fade, 0, 1))
			end
		elseif voice.started and not voice.stopped and t >= track.to then
			stop(voice)
		end
	end
	return t, source, audioT
end

-- Volume seul (sortie : l'horloge n'avance plus, le son finit son fondu).
function MusicClock.SetFade(clock: Clock, fade: number)
	local index = Rules.TrackAt(HeritageCinematic.Tracks, clock.t)
	for i, voice in clock.voices do
		if voice.started and not voice.stopped then
			local envelope = if i == index then Rules.TrackEnvelope(voice.track, clock.t, voice.joinedAt) else 0
			write(voice.player, "Volume", voice.track.volume * clock.volumeFactor * envelope * math.clamp(fade, 0, 1))
		end
	end
end

function MusicClock.Release(clock: Clock)
	for _, voice in clock.voices do
		stop(voice)
	end
	if clock.folder.Parent then
		clock.folder:Destroy()
	end
end

function MusicClock.Mode(clock: Clock): string
	return clock.mode
end

return MusicClock
