--!strict
-- MusicController : musique d'ambiance calme (piano), une piste le jour, une plus douce la nuit (2026-12-08, demande du créateur). Propriétaire : lead-luau-developer.
--
-- - Son LOCAL (SoundService de ce client), jamais répliqué ; en boucle, volume bas.
-- - Volume = BASE_VOLUME x réglage « Musique » du joueur (Paramètres > Audio, 0 = coupée), relu chaque seconde.
-- - Fondu entre le jour et la nuit (DayCycleController) ; se tait pendant une cinématique qui a sa propre musique
--   (MET_CinematicMusic dans SoundService).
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
local FADE_SECONDS = 3
local CINEMATIC_MUSIC = "MET_CinematicMusic"

local MusicController = {}

local sounds: { [string]: Sound } = {}
local current: string? = nil
local lastVolume = -1

local function settingFactor(): number
	local ok, settings = pcall(SettingsController.Get)
	local audio = if ok and typeof(settings) == "table" then (settings :: any).audio else nil
	local percent = if typeof(audio) == "table" then audio.music else nil
	return if typeof(percent) == "number" and percent == percent then math.clamp(percent / 100, 0, 1) else 0.8
end

local function fade(sound: Sound, volume: number)
	TweenService:Create(sound, TweenInfo.new(FADE_SECONDS, Enum.EasingStyle.Sine), { Volume = volume }):Play()
end

local function update()
	local state = DayCycleController.GetState()
	local wanted = if state and state.phase == "Night" then "Night" else "Day"
	local silent = SoundService:FindFirstChild(CINEMATIC_MUSIC) ~= nil
	local volume = if silent then 0 else BASE_VOLUME * settingFactor()
	if wanted == current and math.abs(volume - lastVolume) < 1e-3 then
		return
	end
	current, lastVolume = wanted, volume
	for name, sound in sounds do
		if name == wanted then
			if not sound.IsPlaying and volume > 0 then
				sound:Play()
			end
			fade(sound, volume)
		else
			fade(sound, 0)
		end
	end
end

function MusicController.Init() end

function MusicController.Start()
	for name, id in TRACKS do
		local sound = Instance.new("Sound")
		sound.Name = `MET_Music_{name}`
		sound.SoundId = id
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		sounds[name] = sound
	end
	task.spawn(function()
		while true do
			local ok, err = pcall(update)
			if not ok then
				warn(`[Music] {err}`)
			end
			task.wait(1)
		end
	end)
end

return MusicController
