--!strict
-- ArenaAudio : sons de la nouvelle ouverture des coffres (DEC-160, storyboard §7 point 14) : un son par moment (clé de Config.ChestArena.Sounds), son d'explosion de la rareté lu depuis le bon instant pour que son impact tombe pile sur l'explosion, boucles (ambiance de la grotte, roue, pulsation), baisse pendant les souffles retenus, étouffement pendant le ralenti. Propriétaire : lead-luau-developer.
-- Son d'explosion : le fichier de la clé Reveal<Rareté> de UI/FeedbackSounds (une seule source, sons choisis par le
-- créateur), joué ici pour pouvoir le lire depuis le bon instant (TimePosition), à sa vitesse d'origine. Autres
-- moments : le fichier est l'`id` du moment, sinon celui de son emplacement (Config.SoundSlots, storyboard du
-- 2026-12-11 : glace, tic, chute, souffle, couvercle, ding ; ChestArenaRules.SoundId) ; sans fichier : son provisoire
-- de UI/FeedbackSounds (`tone`) par UI/Feedback.PlayTone, ou rien (emplacement vide = silence, jamais d'erreur). Un
-- fichier est joué ici (Sound dans SoundService, groupe « MET_Effects » de UI/Feedback s'il existe).
-- Réglages : « Sons d'action » coupés = silence ; volume Effets respecté. Ne plante jamais (pcall).
-- Explosion (Play du 2026-12-11 : clic, début coupé) : un Sound par rareté, PRÉCHAUFFÉ dès la mise en place de la
-- scène (PrepareBurst) ; TimePosition posé AVANT Play() et seulement sur un son chargé (sinon départ au chargement,
-- recalé sur le temps écoulé, abandonné après BURST_WAIT) ; attaque en fondu de BURST_FADE s.

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))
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
local burstToken = 0 -- dernier départ demandé (un départ attendu est annulé par un plus récent ou par StopAll)

local BURST_FADE = 0.04 -- s : attaque du son d'explosion (pas de clic)
local BURST_WAIT = 0.5 -- s : au-delà, un son pas encore chargé n'est pas joué (il tomberait à contretemps)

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

-- ===== Pistes mixées (Config.ChestArena.Tracks, 2026-12-18) =====
-- Une piste à la fois : la suivante part pendant que la précédente s'efface (TRACK_FADE). Tant qu'une piste est en place,
-- les sons par moment se taisent, sauf TRACK_KEEP.
local TRACK_FADE = 0.15
local CLICK_VOICES = 3 -- clics à 40 ms d'écart : chacun garde sa fin
local TRACK_KEEP = { DoorMove = true, DiamondReveal = true, FrostReveal = true }
-- Déroulés courts : avant l'ouverture (aucune piste), seul le choc du coffre au sol s'entend.
local QUIET_KEEP = { ChestImpact = true, DoorMove = true, DiamondReveal = true, FrostReveal = true }
local quiet = false
local trackKey: string? = nil
local trackStarted = false
local fades: { [Sound]: Tween } = {}
local clickVoice = 0

local function muted(key: string): boolean
	if trackKey ~= nil then
		return not TRACK_KEEP[key]
	end
	return quiet and not QUIET_KEEP[key]
end

-- Cette ouverture joue les pistes mixées (vrai) ou les anciens sons par moment (faux) ; décidé une fois par coffre.
function ArenaAudio.UseTracks(on: boolean)
	quiet = on
end

local function trackId(rarity: string, part: string): string
	local set = ChestArena.Tracks[rarity]
	local id = if set then (set :: any)[part] else nil
	return if typeof(id) == "string" then id else ""
end

-- Toutes les pistes de cette rareté ont leur fichier (sinon : anciens sons par moment, jamais un mélange des deux).
function ArenaAudio.HasTracks(rarity: string): boolean
	local set = ChestArena.Tracks[rarity]
	if set == nil then
		return false
	end
	for _, id in set :: any do
		if id == "" then
			return false
		end
	end
	return true
end

-- Les pistes de cette rareté sont toutes chargées : sinon (réseau, modération) l'ouverture garde les anciens sons.
function ArenaAudio.TracksReady(rarity: string): boolean
	if not ArenaAudio.HasTracks(rarity) then
		return false
	end
	for part, id in ChestArena.Tracks[rarity] :: any do
		local ok, sound = pcall(soundFor, `Track_{rarity}_{part}`, id)
		if not ok or not sound.IsLoaded then
			return false
		end
	end
	return true
end

function ArenaAudio.ClickReady(): boolean
	if ChestArena.Click.id == "" then
		return false
	end
	for voice = 1, CLICK_VOICES do
		local ok, sound = pcall(soundFor, `Click_{voice}`, ChestArena.Click.id)
		if not ok or not sound.IsLoaded then
			return false
		end
	end
	return true
end

local function fadeOut(sound: Sound, seconds: number)
	if not sound.IsPlaying then
		return
	end
	local tween = TweenService:Create(sound, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = 0 })
	fades[sound] = tween
	tween.Completed:Once(function(state)
		if fades[sound] == tween then
			fades[sound] = nil
		end
		if state == Enum.PlaybackState.Completed then
			sound:Stop()
		end
	end)
	tween:Play()
end

local function leaveTrack(seconds: number)
	local old = if trackKey then sounds[trackKey] else nil
	if old then
		pcall(fadeOut, old, seconds)
	end
	trackKey = nil
	trackStarted = false
end

-- Appelé à chaque image : pose la piste `part` à la position `at` (s). Pas encore chargée : elle part dès que possible, au
-- bon endroit. `part` nil : aucune piste.
function ArenaAudio.Track(rarity: string, part: string?, at: number)
	local key = if part then `Track_{rarity}_{part}` else nil
	if key ~= trackKey then
		leaveTrack(TRACK_FADE)
		trackKey = key
	end
	if key == nil or part == nil or trackStarted then
		return
	end
	pcall(function()
		local sound = soundFor(key, trackId(rarity, part))
		if not sound.IsLoaded then
			return
		end
		trackStarted = true
		if at >= sound.TimeLength then
			return -- piste déjà finie (fin de scène) : rien à rejouer
		end
		local tween = fades[sound]
		if tween then
			fades[sound] = nil
			tween:Cancel()
		end
		sound.Looped = false
		sound.PlaybackSpeed = 1
		sound.Volume = ChestArena.TrackVolume * volumeScale(sound)
		-- Départ à une image près : depuis le début (attaque entière) ; sinon on rattrape l'image.
		sound.TimePosition = if at > 0.05 then at else 0
		sound:Play()
	end)
end

function ArenaAudio.PrepareTracks(rarities: { string })
	local list: { Instance } = {}
	for _, rarity in rarities do
		if ArenaAudio.HasTracks(rarity) then
			for part, id in ChestArena.Tracks[rarity] :: any do
				local sound = soundFor(`Track_{rarity}_{part}`, id)
				if not sound.IsLoaded then
					table.insert(list, sound)
				end
			end
		end
	end
	if ChestArena.Click.id ~= "" then
		for voice = 1, CLICK_VOICES do
			table.insert(list, soundFor(`Click_{voice}`, ChestArena.Click.id))
		end
	end
	if #list > 0 then
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(list)
			end)
		end)
	end
end

-- Clic du compteur : `progress` 0..1 de la montée (un peu plus aigu vers la fin), plus présent après l'ouverture. Entre
-- deux raretés (`rank` 1 commun .. 6 divin) il est plus grave et monte d'un cran à chaque rareté (créateur, 18/12).
-- Faux sans fichier (l'appelant garde l'ancien tic).
function ArenaAudio.Click(progress: number, opened: boolean, rank: number): boolean
	local spec = ChestArena.Click
	if spec.id == "" then
		return false
	end
	clickVoice = clickVoice % CLICK_VOICES + 1
	pcall(function()
		local sound = soundFor(`Click_{clickVoice}`, spec.id)
		local x = math.clamp(progress, 0, 1)
		local steps = spec.climbSteps
		local semitones = if opened then -3 + 8 * x else steps[math.clamp(rank, 1, #steps)] + 2 * x
		sound.PlaybackSpeed = 2 ^ (semitones / 12)
		sound.Volume = (if opened then spec.openVolume else spec.volume) * volumeScale(sound)
		sound.TimePosition = 0
		sound:Play()
	end)
	return true
end

-- Son d'un moment. `pitch` : facteur en plus (gamme qui monte) ; `rarity` : pour la clé « Reveal » (Reveal<Rareté>).
function ArenaAudio.Play(key: string, pitch: number?, rarity: string?, volume: number?)
	local spec = ChestArena.Sounds[key]
	if spec == nil or muted(key) then
		return
	end
	local p = math.clamp(spec.pitch * (pitch or 1), 0.5, 2)
	local v = spec.volume * (volume or 1)
	local id = ChestArenaRules.SoundId(key)
	if id ~= "" then
		pcall(function()
			local sound = soundFor(key, id)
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
	if spec == nil or spec.id == "" or (level > 0 and muted(key)) then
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

local function burstId(rarity: string): string?
	local id = (FeedbackSounds :: any)[`Reveal{rarity}`]
	return if typeof(id) == "string" and id ~= "" then id else nil
end

-- Sound d'explosion d'une rareté (un par rareté : un lot qui change de rareté ne recharge rien).
local function burstSound(rarity: string, id: string): Sound
	local sound = soundFor(`Burst_{rarity}`, id)
	sound.Looped = false
	sound.PlaybackSpeed = 1 -- vitesse d'origine : les repères mesurés restent exacts (Tuning de hauteur ignoré)
	local eq = sound:FindFirstChild("Muffle")
	if eq == nil then
		local created = Instance.new("EqualizerSoundEffect")
		created.Name = "Muffle"
		created.LowGain = 0
		created.MidGain = 0
		created.HighGain = 0
		created.Parent = sound
	end
	return sound
end

-- Préchauffe les sons d'explosion des raretés à venir (mise en place de la scène, sous l'écran noir) : le fichier est
-- chargé bien avant l'explosion (≥ 4 s plus tard).
function ArenaAudio.PrepareBurst(rarities: { string })
	if not ChestArena.BurstJingle then
		return
	end
	local list: { Instance } = {}
	for _, rarity in rarities do
		local id = burstId(rarity)
		if id then
			local ok, sound = pcall(burstSound, rarity, id)
			if ok and not sound.IsLoaded then
				table.insert(list, sound)
			end
		end
	end
	if #list > 0 then
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(list)
			end)
		end)
	end
end

-- Démarre un son chargé : position d'abord, volume 0, Play, puis fondu court jusqu'au volume voulu.
local function startBurst(sound: Sound, from: number, volume: number)
	sound.TimePosition = math.max(0, from)
	sound.Volume = 0
	local eq = sound:FindFirstChild("Muffle")
	if eq and eq:IsA("EqualizerSoundEffect") then
		muffle = eq
	end
	sound:Play()
	TweenService:Create(sound, TweenInfo.new(BURST_FADE, Enum.EasingStyle.Linear), { Volume = volume }):Play()
end

-- Son d'explosion de la rareté (clé FeedbackSounds Reveal<Rareté>), lu depuis plan.timePosition (+ skipBy) : son
-- impact tombe sur l'explosion. Faux si la clé n'a pas de fichier (l'explosion reste alors muette).
function ArenaAudio.Burst(plan: BurstSoundPlan, rarity: string, skipBy: number?): boolean
	if not ChestArena.BurstJingle then
		return false
	end
	local spec = ChestArena.BurstSounds[plan.key]
	local tone = `Reveal{rarity}`
	local id = burstId(rarity)
	if spec == nil or id == nil then
		return false
	end
	local tuning = (FeedbackSounds :: any).Tuning
	local tuned = if typeof(tuning) == "table" then tuning[tone] else nil
	local tunedVolume = if typeof(tuned) == "table" and typeof(tuned.volume) == "number" then tuned.volume else 1
	local from = math.max(0, plan.timePosition + (skipBy or 0))
	burstToken += 1
	local token = burstToken
	local ok = pcall(function()
		local sound = burstSound(rarity, id)
		local volume = spec.volume * tunedVolume * volumeScale(sound)
		if sound.IsLoaded then
			startBurst(sound, from, volume)
			return
		end
		-- Pas encore chargé : départ au chargement, recalé sur le temps écoulé (l'impact reste sur l'explosion).
		local asked = os.clock()
		task.spawn(function()
			local loaded = sound.IsLoaded
			if not loaded then
				local done = false
				local connection = sound.Loaded:Once(function()
					done = true
				end)
				local deadline = asked + BURST_WAIT
				while not done and os.clock() < deadline and token == burstToken do
					task.wait()
				end
				connection:Disconnect()
				loaded = done or sound.IsLoaded
			end
			if loaded and token == burstToken and os.clock() - asked < BURST_WAIT then
				pcall(startBurst, sound, from + (os.clock() - asked), volume)
			end
		end)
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
	burstToken += 1
	table.clear(loops)
	leaveTrack(0.3)
	for _, sound in sounds do
		if fades[sound] == nil then -- une piste qui s'efface s'arrête seule
			pcall(function()
				sound:Stop()
			end)
		end
	end
	ArenaAudio.SetMuffle(0)
end

-- Clés de son encore sans id (contrôle de lancement : la liste doit être vide avant la sortie).
function ArenaAudio.MissingIds(): { string }
	local missing: { string } = {}
	for key in ChestArena.Sounds do
		if ChestArenaRules.SoundId(key) == "" then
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
