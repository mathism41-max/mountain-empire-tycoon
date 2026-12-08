--!strict
-- MusicController : musique d'ambiance calme (piano), une piste le jour, une plus douce la nuit (2026-12-08, demande du créateur). Propriétaire : lead-luau-developer.
--
-- - Son LOCAL (SoundService de ce client), jamais répliqué ; volume bas.
-- - JAMAIS de coupure (demande du créateur) : chaque passage se fait en fondu enchaîné de CROSS_SECONDS (fin de
--   piste -> reprise, jour <-> nuit). Une piste n'est pas mise en boucle par le moteur (le retour au début serait
--   sec) : CROSS_SECONDS avant sa fin, une nouvelle « voix » démarre à 0 et monte pendant que l'ancienne descend.
-- - Volume = BASE_VOLUME x réglage « Musique » du joueur (Paramètres > Audio, 0 = coupée), suivi en douceur.
-- - Se tait en fondu pendant une cinématique qui a sa propre musique (MET_CinematicMusic dans SoundService).
-- - Pistes gratuites de la bibliothèque audio de Roblox (Creator Store, DistrokidOfficial), aucune musique copiée
--   d'un autre jeu.

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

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

type Voice = { track: string, sound: Sound, leaving: boolean }

local MusicController = {}

local voice: Voice? = nil -- voix principale (celle qu'on entend monter ou rester)
local level = -1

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

local function update()
	local state = DayCycleController.GetState()
	local wanted = if state and state.phase == "Night" then "Night" else "Day"
	local silent = SoundService:FindFirstChild(CINEMATIC_MUSIC) ~= nil
	local target = if silent then 0 else BASE_VOLUME * settingFactor()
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
		tween(sound, target, LEVEL_SECONDS)
	end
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
