--!strict
-- ArenaAudio : sons de la nouvelle ouverture des coffres (DEC-160, storyboard §7 point 14) : un son par moment (clé de Config.ChestArena.Sounds), son d'explosion de la rareté lu depuis le bon instant pour que son impact tombe pile sur l'explosion, boucles (ambiance de la grotte, roue, pulsation), baisse pendant les souffles retenus, étouffement pendant le ralenti. Propriétaire : lead-luau-developer.
-- Son d'explosion : le fichier de la clé Reveal<Rareté> de UI/FeedbackSounds (une seule source, sons choisis par le
-- créateur), joué ici pour pouvoir le lire depuis le bon instant (TimePosition), à sa vitesse d'origine. Autres
-- moments : `id` VIDE dans la Config = son provisoire de UI/FeedbackSounds (`tone`) par UI/Feedback.PlayTone, ou rien ;
-- un id renseigné est joué ici (Sound dans SoundService, groupe « MET_Effects » de UI/Feedback s'il existe).
-- Réglages : « Sons d'action » coupés = silence ; volume Effets respecté. Ne plante jamais (pcall).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("ChestArena"))

local Client = script.Parent.Parent
local Feedback = require(Client:WaitForChild("UI"):WaitForChild("Feedback"))
local FeedbackSounds = require(Client:WaitForChild("UI"):WaitForChild("FeedbackSounds"))
local SettingsController = require(Client:WaitForChild("Controllers"):WaitForChild("SettingsController"))

type BurstSoundPlan = Types.BurstSoundPlan

local ArenaAudio = {}

local folder: Folder? = nil
local sounds: { [string]: Sound } = {}
local loops: { [string]: number } = {} -- volume de base des boucles en cours
local duck = 1
local muffle: EqualizerSoundEffect? = nil

local function enabled(): (boolean, number)
	local ok, settings = pcall(function(): any
		return if SettingsController.IsLoaded() then SettingsController.Get() else nil
	end)
	local audio = if ok and settings then settings.audio else nil
	if audio and audio.actionSounds == false then
		return false, 0
	end
	local effects = if audio and typeof(audio.effects) == "number" then audio.effects / 100 else 1
	return true, math.clamp(effects, 0, 1)
end

local function holder(): Folder
	local f = folder
	if f and f.Parent ~= nil then
		return f
	end
	local created = Instance.new("Folder")
	created.Name = "MET_ChestArenaSounds"
	created.Parent = SoundService
	folder = created
	return created
end

local function soundFor(key: string, id: string): Sound
	local existing = sounds[key]
	if existing and existing.Parent ~= nil and existing.SoundId == id then
		return existing
	end
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = id
	local group = SoundService:FindFirstChild("MET_Effects")
	if group and group:IsA("SoundGroup") then
		sound.SoundGroup = group
	end
	sound.Parent = holder()
	sounds[key] = sound
	return sound
end

local function volumeScale(sound: Sound): number
	local on, effects = enabled()
	if not on then
		return 0
	end
	-- Le groupe MET_Effects porte déjà le volume Effets du joueur.
	return if sound.SoundGroup ~= nil then 1 else effects
end

-- Son d'un moment. `pitch` : facteur en plus (gamme qui monte) ; `rarity` : pour la clé « Reveal » (Reveal<Rareté>).
function ArenaAudio.Play(key: string, pitch: number?, rarity: string?, volume: number?)
	local spec = ChestArena.Sounds[key]
	if spec == nil then
		return
	end
	local p = math.clamp(spec.pitch * (pitch or 1), 0.5, 2)
	local v = spec.volume * (volume or 1)
	if spec.id ~= "" then
		pcall(function()
			local sound = soundFor(key, spec.id)
			sound.Looped = false
			sound.PlaybackSpeed = p
			sound.Volume = v * volumeScale(sound) * duck
			sound.TimePosition = 0
			sound:Play()
		end)
		return
	end
	if spec.tone ~= "" then
		local tone = if spec.tone == "Reveal" then `Reveal{rarity or "Common"}` else spec.tone
		pcall(Feedback.PlayTone, tone, v * duck, p)
	end
end

-- Boucle d'un moment (seulement avec un id : aucun son provisoire ne boucle). `level` 0 = arrêt.
function ArenaAudio.Loop(key: string, level: number, pitch: number?)
	local spec = ChestArena.Sounds[key]
	if spec == nil or spec.id == "" then
		return
	end
	pcall(function()
		local sound = soundFor(key, spec.id)
		if level <= 0 then
			loops[key] = nil
			sound:Stop()
			return
		end
		sound.Looped = true
		sound.PlaybackSpeed = math.clamp(spec.pitch * (pitch or 1), 0.5, 2)
		loops[key] = spec.volume * level
		sound.Volume = spec.volume * level * volumeScale(sound) * duck
		if not sound.IsPlaying then
			sound:Play()
		end
	end)
end

-- Son d'explosion de la rareté (clé FeedbackSounds Reveal<Rareté>), lu depuis plan.timePosition (+ skipBy) : son
-- impact tombe sur l'explosion. Faux si la clé n'a pas de fichier : l'appelant joue alors IceShatter à l'explosion.
function ArenaAudio.Burst(plan: BurstSoundPlan, rarity: string, skipBy: number?): boolean
	local spec = ChestArena.BurstSounds[plan.key]
	local tone = `Reveal{rarity}`
	local id = (FeedbackSounds :: any)[tone]
	if spec == nil or typeof(id) ~= "string" or id == "" then
		return false
	end
	local tuning = (FeedbackSounds :: any).Tuning
	local tuned = if typeof(tuning) == "table" then tuning[tone] else nil
	local tunedVolume = if typeof(tuned) == "table" and typeof(tuned.volume) == "number" then tuned.volume else 1
	local ok = pcall(function()
		local sound = soundFor("Burst", id)
		sound.Looped = false
		sound.PlaybackSpeed = 1 -- vitesse d'origine : les repères mesurés restent exacts (Tuning de hauteur ignoré)
		sound.Volume = spec.volume * tunedVolume * volumeScale(sound)
		sound.TimePosition = math.max(0, plan.timePosition + (skipBy or 0))
		local eq = muffle
		if eq == nil or eq.Parent ~= sound then
			if eq then
				eq:Destroy()
			end
			local created = Instance.new("EqualizerSoundEffect")
			created.Name = "Muffle"
			created.LowGain = 0
			created.MidGain = 0
			created.HighGain = 0
			created.Parent = sound
			muffle = created
		end
		sound:Play()
	end)
	return ok
end

-- Étouffement pendant le ralenti (0 = clair, 1 = très étouffé).
function ArenaAudio.SetMuffle(k: number)
	local eq = muffle
	if eq then
		local value = -24 * math.clamp(k, 0, 1)
		if math.abs(eq.HighGain - value) > 0.5 then
			eq.HighGain = value
			eq.MidGain = value * 0.4
		end
	end
end

-- Souffle retenu : tous les sons baissent (1 = normal).
function ArenaAudio.Duck(level: number)
	local value = math.clamp(level, 0, 1)
	if math.abs(value - duck) < 0.02 then
		return
	end
	duck = value
	for key, base in loops do
		local sound = sounds[key]
		if sound then
			sound.Volume = base * volumeScale(sound) * duck
		end
	end
end

function ArenaAudio.StopAll()
	duck = 1
	table.clear(loops)
	for _, sound in sounds do
		pcall(function()
			sound:Stop()
		end)
	end
	ArenaAudio.SetMuffle(0)
end

-- Clés de son encore sans id (contrôle de lancement : la liste doit être vide avant la sortie).
function ArenaAudio.MissingIds(): { string }
	local missing: { string } = {}
	for key, spec in ChestArena.Sounds do
		if spec.id == "" then
			table.insert(missing, key)
		end
	end
	for rarity in ChestArena.BurstSoundFor do
		local id = (FeedbackSounds :: any)[`Reveal{rarity}`]
		if typeof(id) ~= "string" or id == "" then
			table.insert(missing, `Reveal{rarity}`)
		end
	end
	table.sort(missing)
	return missing
end

return ArenaAudio
