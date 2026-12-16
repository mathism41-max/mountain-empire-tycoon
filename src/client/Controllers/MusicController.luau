--!strict
-- MusicController : musique d'ambiance calme (piano), une piste le jour, une plus douce la nuit (2026-12-08, demande du créateur). Propriétaire : lead-luau-developer.
--
-- - Son LOCAL (SoundService de ce client), jamais répliqué ; volume bas.
-- - JAMAIS de coupure (demande du créateur) : chaque passage se fait en fondu enchaîné de CROSS_SECONDS (fin de
--   piste -> reprise, jour <-> nuit). Une piste n'est pas mise en boucle par le moteur (le retour au début serait
--   sec) : CROSS_SECONDS avant sa fin, une nouvelle « voix » démarre à 0 et monte pendant que l'ancienne descend.
-- - Volume = BASE_VOLUME x réglage « Musique » du joueur (Paramètres > Audio, 0 = coupée), suivi en douceur.
-- - Se tait en fondu pendant une cinématique qui a sa propre musique (MET_CinematicMusic dans SoundService).
-- - Se tait aussi pendant l'ouverture d'un coffre (ChestArenaController.IsPlaying, demande de Mathis le 2026-12-16) :
--   descente rapide (ARENA_FADE_IN) au début, retour en fondu normal à la fin.
-- - Pistes gratuites de la bibliothèque audio de Roblox (Creator Store, DistrokidOfficial), aucune musique copiée
--   d'un autre jeu.
-- - Navette « waouh » (DEC-110 n° 6, « la musique change ») : PlayRush, appelé par EarlyMomentController. Valeurs :
--   Config/EarlyMoments.Shuttle.Music ; règles pures : EarlyMomentRules.RushMusicMode / RushMusicHold. Mode « Track » :
--   l'ambiance descend (elle continue de jouer, sans bruit) pendant qu'une piste plus entraînante déjà dans le jeu monte,
--   puis fondu enchaîné retour. Mode « Swell » (« réduire les mouvements », piste absente ou pas chargée à temps) :
--   l'ambiance monte doucement. Réglage « Musique » à 0 : rien. Une cinématique qui commence la fait taire aussi.
--
-- API : MusicController.PlayRush(reduced: boolean) -- une fois à la fois ; ignoré si une navette joue déjà

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EarlyMomentRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EarlyMomentRules"))
local EarlyMoments = require(Shared:WaitForChild("Config"):WaitForChild("EarlyMoments"))

local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local TRACKS = {
	Day = "rbxassetid://140509927635162", -- « Peaceful Piano Chill Neoclassical Piano », 3 min 51
	Night = "rbxassetid://71143564740436", -- « Quiet Night Sanctuary Dream Piano », 2 min 59
}
local BASE_VOLUME = 0.3
local CROSS_SECONDS = 8 -- fondu enchaîné entre deux pistes
local LEVEL_SECONDS = 2 -- suivi d'un changement de volume (réglage, cinématique)
local TICK = 0.25
local CINEMATIC_MUSIC = "MET_CinematicMusic"
local ARENA_FADE_IN = 0.4 -- la musique s'efface vite quand le coffre tombe

-- Chargé à la demande (évite tout ordre de chargement entre contrôleurs) ; nil si indisponible.
local arenaModule: any = nil
local function arenaPlaying(): boolean
	if arenaModule == nil then
		local found = script.Parent:FindFirstChild("ChestArenaController")
		if found == nil then
			return false
		end
		local ok, mod = pcall(require, found)
		if not ok then
			return false
		end
		arenaModule = mod
	end
	local ok, playing = pcall(arenaModule.IsPlaying)
	return ok and playing == true
end
local wasArena = false

local RUSH_NAME = "MET_Music_Rush"
local RUSH_LOAD_TICK = 0.1

type Voice = { track: string, sound: Sound, leaving: boolean }
-- Musique de la navette en cours : mode, piste entraînante (mode « Track »), fin de la tenue (os.clock), volume visé.
type Rush = { mode: EarlyMomentRules.RushMusicMode, sound: Sound?, endsAt: number, level: number }

local MusicController = {}

local voice: Voice? = nil -- voix principale (celle qu'on entend monter ou rester)
local level = -1
local rush: Rush? = nil
local rushPending = false -- piste de la navette en chargement
local fadeNext: number? = nil -- durée du prochain suivi de volume de l'ambiance (entrée / sortie de la navette)

local function settingFactor(): number
	local ok, settings = pcall(SettingsController.Get)
	local audio = if ok and typeof(settings) == "table" then (settings :: any).audio else nil
	local percent = if typeof(audio) == "table" then audio.music else nil
	return if typeof(percent) == "number" and percent == percent then math.clamp(percent / 100, 0, 1) else 0.8
end

local function tween(sound: Sound, volume: number, seconds: number): Tween
	local t = TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Sine), { Volume = volume })
	t:Play()
	return t
end

-- L'ancienne voix descend en CROSS_SECONDS puis disparaît.
local function release(old: Voice)
	old.leaving = true
	local t = tween(old.sound, 0, CROSS_SECONDS)
	t.Completed:Connect(function()
		old.sound:Destroy()
	end)
end

local function start(track: string, volume: number)
	local sound = Instance.new("Sound")
	sound.Name = `MET_Music_{track}`
	sound.SoundId = (TRACKS :: any)[track]
	sound.Looped = false
	sound.Volume = 0
	sound.Parent = SoundService
	sound:Play()
	tween(sound, volume, CROSS_SECONDS)
	local old = voice
	voice = { track = track, sound = sound, leaving = false }
	if old then
		release(old)
	end
end

-- Fin de la tenue : la piste de la navette descend en FadeOutSeconds pendant que l'ambiance remonte d'autant.
local function endRush(entry: Rush)
	rush = nil
	local fadeOut = EarlyMoments.Shuttle.Music.FadeOutSeconds
	fadeNext = fadeOut
	local sound = entry.sound
	if sound then
		tween(sound, 0, fadeOut).Completed:Connect(function()
			sound:Destroy()
		end)
	end
end

-- Volume visé de l'ambiance, et suivi de la piste de la navette (réglage du joueur, cinématique).
local function ambientTarget(silent: boolean): number
	local factor = settingFactor()
	local base = if silent then 0 else BASE_VOLUME * factor
	local entry = rush
	if entry and os.clock() >= entry.endsAt then
		endRush(entry)
		entry = nil
	end
	if entry == nil then
		return base
	end
	local sound = entry.sound
	if sound then
		local want = if silent then 0 else EarlyMoments.Shuttle.Music.Volume * factor
		if math.abs(want - entry.level) > 1e-3 then
			entry.level = want
			tween(sound, want, LEVEL_SECONDS)
		end
	end
	return if entry.mode == "Track" then 0 else base * EarlyMoments.Shuttle.Music.SwellVolume
end

local function update()
	local state = DayCycleController.GetState()
	local wanted = if state and state.phase == "Night" then "Night" else "Day"
	local arena = arenaPlaying()
	if arena and not wasArena then
		fadeNext = ARENA_FADE_IN
	end
	wasArena = arena
	local silent = arena or SoundService:FindFirstChild(CINEMATIC_MUSIC) ~= nil
	local target = ambientTarget(silent)
	local fade = fadeNext or LEVEL_SECONDS
	fadeNext = nil
	local current = voice
	if current == nil then
		if target > 0 then
			start(wanted, target)
			level = target
		end
		return
	end
	local sound = current.sound
	local length = sound.TimeLength
	local nearEnd = sound.IsLoaded and length > CROSS_SECONDS * 2 and sound.TimePosition >= length - CROSS_SECONDS
	if current.track ~= wanted or nearEnd or (not sound.IsPlaying and sound.IsLoaded and target > 0) then
		start(wanted, target) -- jour <-> nuit, ou fin de piste : fondu enchaîné, jamais de coupure
		level = target
		return
	end
	if math.abs(target - level) > 1e-3 then
		level = target
		tween(sound, target, fade)
	end
end

-- Piste de la navette préchargée ; nil si elle n'est pas chargée après LoadWaitSeconds (repli « Swell »).
local function loadRushTrack(trackId: string): Sound?
	local sound = Instance.new("Sound")
	sound.Name = RUSH_NAME
	sound.SoundId = trackId
	sound.Looped = false
	sound.Volume = 0
	sound.Parent = SoundService
	local deadline = os.clock() + EarlyMoments.Shuttle.Music.LoadWaitSeconds
	while not sound.IsLoaded and os.clock() < deadline do
		task.wait(RUSH_LOAD_TICK)
	end
	if not sound.IsLoaded then
		sound:Destroy()
		return nil
	end
	return sound
end

-- Navette « waouh » : la musique change pendant la rafale de caisse, puis revient en fondu (voir l'en-tête).
function MusicController.PlayRush(reduced: boolean)
	if rush ~= nil or rushPending or SoundService:FindFirstChild(CINEMATIC_MUSIC) ~= nil then
		return
	end
	local music = EarlyMoments.Shuttle.Music
	local mode = EarlyMomentRules.RushMusicMode(settingFactor(), reduced == true, music.TrackId)
	if mode == "None" then
		return
	end
	rushPending = true
	task.spawn(function()
		local ok, err = pcall(function()
			local sound = if mode == "Track" then loadRushTrack(music.TrackId) else nil
			local entry: Rush = {
				mode = if sound then "Track" else "Swell",
				sound = sound,
				endsAt = os.clock() + EarlyMomentRules.RushMusicHold(if sound then sound.TimeLength else 0),
				level = 0,
			}
			if sound then
				entry.level = music.Volume * settingFactor()
				sound:Play()
				tween(sound, entry.level, music.FadeInSeconds)
			end
			fadeNext = music.FadeInSeconds
			rush = entry
		end)
		rushPending = false
		if not ok then
			warn(`[Music] navette : {err}`)
		end
	end)
end

function MusicController.Init() end

function MusicController.Start()
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn(`[Music] {err}`)
			end
			task.wait(TICK)
		end
	end)
end

return MusicController
