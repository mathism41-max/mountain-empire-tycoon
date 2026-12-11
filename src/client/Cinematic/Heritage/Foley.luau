--!strict
-- Foley : bruitages de la cinématique « L'héritage » (clé à cliquet, vent, banc, levier, interrupteur, lampes, moteur du téléski), son LOCAL calé sur l'horloge de la musique (même temps que les sous-titres). Propriétaire : lead-luau-developer.
--
-- - Données : Config/HeritageCinematic.FoleySounds, Foley (coups), FoleyBeds (nappes), FoleyLate. Règles pures :
--   HeritageCinematicRules.FoleyHitState / FoleyTail / FoleyEnvelope / FoleyBusFactor (tests/unit/HeritageCinematic.spec).
-- - Jamais en retard : un coup est déclenché à la 1re image où t >= at, et le son démarre `t - at` s plus loin dans le
--   fichier ; un coup en retard de plus de FoleyLate s (saut, reprise, version courte) n'est pas joué du tout. Une nappe
--   démarre à la bonne position dans sa boucle quand son gain devient positif.
-- - Mixage : volumes bas de la Config x réglage « Effets » (coups) ou « Ambiance » (nappe, coupée aussi par
--   « Effets » à 0) x fondu de sortie (passage ou fin : HeritagePlayer appelle SetFade puis Release).
-- - Lecture : API audio (AudioPlayer -> Wire -> AudioDeviceOutput, skill roblox-audio) ; repli automatique sur `Sound`
--   si l'API refuse. Une réserve de voix par son (Config `voices`, 1 par défaut) : 9 voix au plus, budget 24 respecté.
-- - Tout vit dans SoundService.MET_CinematicHeritageFoley, détruit par Release (et au départ suivant).
--
-- API :
--   Foley.Preload()                                   -- non bloquant (étape 2 de la quête, puis au départ)
--   Foley.New(effects, ambience, t0): Foley           -- réglages 0..1 ; les coups avant t0 sont déjà « passés »
--   Foley.Step(foley, t)                              -- à chaque image, avec le temps de l'horloge de la musique
--   Foley.SetFade(foley, fade)                        -- 0..1 : part du volume gardée (sortie)
--   Foley.Release(foley) ; Foley.ReleaseFolder()      -- arrêt et destruction

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HeritageCinematicRules"))

type FoleySound = HeritageCinematic.FoleySound
type FoleyBed = HeritageCinematic.FoleyBed

type Voice = {
	key: string,
	sound: FoleySound,
	player: Instance, -- AudioPlayer ou Sound
	busy: boolean,
	hitAt: number, -- temps de la cinématique du coup en cours
}

type Bed = {
	bed: FoleyBed,
	voice: Voice,
	playing: boolean,
}

export type Foley = {
	folder: Folder,
	voices: { [string]: { Voice } },
	beds: { Bed },
	fired: { [number]: boolean },
	muted: { [number]: boolean }, -- cliquets tus pendant le geste After de Steve (Rules.FoleyMuted)
	effects: number,
	ambience: number,
	fade: number,
	t: number,
	mode: string,
	played: number,
	missed: number,
}

local Foley = {}

local FOLDER_NAME = "MET_CinematicHeritageFoley"
local REARM_SECONDS = 0.5 -- l'horloge revient en arrière de plus que ça : les coups suivants sont réarmés
local CFG = HeritageCinematic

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

function Foley.Preload()
	-- 2026-12-11 : des objets Sound (une chaîne seule serait préchargée comme une image et le son ne chargerait pas).
	local assets: { Instance } = {}
	for _, sound in CFG.FoleySounds do
		local probe = Instance.new("Sound")
		probe.SoundId = sound.asset
		table.insert(assets, probe)
	end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(assets)
		end)
		if not ok then
			warn(`[Heritage] préchargement des bruitages : {err}`)
		end
	end)
end

function Foley.ReleaseFolder()
	local old = SoundService:FindFirstChild(FOLDER_NAME)
	if old and old:IsA("Folder") then
		old:Destroy()
	end
end

-- Sortie commune de l'API audio (nil : API indisponible, repli sur Sound).
local function makeOutput(folder: Folder): Instance?
	local ok, result = pcall(function(): Instance
		local output = Instance.new("AudioDeviceOutput")
		output.Name = "Output"
		output.Parent = folder
		return output
	end)
	return if ok then result else nil
end

local function audioVoice(folder: Folder, output: Instance, name: string, sound: FoleySound): Instance?
	local ok, result = pcall(function(): Instance
		local player = Instance.new("AudioPlayer")
		player.Name = name
		local assigned = pcall(function()
			(player :: any).AssetId = sound.asset
		end)
		if not assigned then
			(player :: any).Asset = sound.asset
		end
		(player :: any).Looping = sound.loop == true
		(player :: any).Volume = 0
		local wire = Instance.new("Wire")
		wire.Name = `{name}_Wire`
		(wire :: any).SourceInstance = player;
		(wire :: any).TargetInstance = output
		player.Parent = folder
		wire.Parent = folder
		return player
	end)
	return if ok then result else nil
end

local function soundVoice(folder: Folder, name: string, sound: FoleySound): Instance
	local item = Instance.new("Sound")
	item.Name = name
	item.SoundId = sound.asset
	item.Looped = sound.loop == true
	item.Volume = 0
	item.Parent = folder
	return item
end

function Foley.New(effects: number, ambience: number, t0: number): Foley
	Foley.ReleaseFolder()
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = SoundService
	local output = makeOutput(folder)
	local mode = if output then "API audio (AudioPlayer)" else "Sound (repli)"
	local instances: { Instance } = {}
	local function newVoice(key: string, index: number, sound: FoleySound): Voice
		local name = `{key}{index}`
		local player = if output then audioVoice(folder, output, name, sound) else nil
		if player == nil then
			player = soundVoice(folder, name, sound)
			mode = "Sound (repli)"
		end
		table.insert(instances, player :: Instance)
		return { key = key, sound = sound, player = player :: Instance, busy = false, hitAt = 0 }
	end
	-- Une réserve par son joué en coup ; une voix par nappe.
	local voices: { [string]: { Voice } } = {}
	for _, hit in CFG.Foley do
		local sound = CFG.FoleySounds[hit.sound]
		if sound and voices[hit.sound] == nil then
			local list: { Voice } = {}
			for index = 1, math.clamp(sound.voices or 1, 1, 4) do
				table.insert(list, newVoice(hit.sound, index, sound))
			end
			voices[hit.sound] = list
		end
	end
	local beds: { Bed } = {}
	for index, bed in CFG.FoleyBeds do
		local sound = CFG.FoleySounds[bed.sound]
		if sound then
			table.insert(beds, { bed = bed, voice = newVoice(`Bed{bed.sound}`, index, sound), playing = false })
		end
	end
	local fired: { [number]: boolean } = {}
	for index, hit in CFG.Foley do
		if hit.at < t0 then
			fired[index] = true
		end
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(instances)
		end)
	end)
	print(`[Heritage] bruitages : {#instances} voix, {mode}`)
	return {
		folder = folder,
		voices = voices,
		beds = beds,
		fired = fired,
		muted = Rules.FoleyMuted(CFG.Foley, CFG.BoltR15, CFG.Animations),
		effects = math.clamp(effects, 0, 1),
		ambience = math.clamp(ambience, 0, 1),
		fade = 1,
		t = t0,
		mode = mode,
		played = 0,
		missed = 0,
	}
end

local function busFactor(foley: Foley, sound: FoleySound): number
	return Rules.FoleyBusFactor(sound.bus, foley.effects, foley.ambience) * math.clamp(foley.fade, 0, 1)
end

local function stopVoice(voice: Voice)
	voice.busy = false
	write(voice.player, "Volume", 0)
	pcall(function()
		(voice.player :: any):Stop()
	end)
end

local function startHit(foley: Foley, key: string, at: number, offset: number, pitch: number)
	local list = foley.voices[key]
	if list == nil or #list == 0 then
		return
	end
	-- Voix libre, sinon la plus ancienne (elle est coupée).
	local chosen = list[1]
	for _, voice in list do
		if not voice.busy then
			chosen = voice
			break
		end
		if voice.hitAt < chosen.hitAt then
			chosen = voice
		end
	end
	local sound = chosen.sound
	chosen.busy = true
	chosen.hitAt = at
	write(chosen.player, "PlaybackSpeed", math.clamp(pitch, 0.5, 2))
	write(chosen.player, "TimePosition", math.max(0, (sound.startAt or 0) + offset))
	write(chosen.player, "Volume", sound.volume * busFactor(foley, sound))
	pcall(function()
		(chosen.player :: any):Play()
	end)
	foley.played += 1
end

-- Volumes et fins des voix en cours, nappes (sans déclencher de nouveau coup).
local function refresh(foley: Foley)
	local t = foley.t
	for _, list in foley.voices do
		for _, voice in list do
			if voice.busy then
				local sound = voice.sound
				local elapsed = t - voice.hitAt
				local tail = Rules.FoleyTail(elapsed, sound.length, sound.fadeOut)
				local ended = sound.length == nil and elapsed > 0.2 and not readBool(voice.player, "IsPlaying")
				if tail <= 0 or ended or elapsed < -REARM_SECONDS then
					stopVoice(voice)
				else
					write(voice.player, "Volume", sound.volume * busFactor(foley, sound) * tail)
				end
			end
		end
	end
	for _, bed in foley.beds do
		local gain = Rules.FoleyEnvelope(bed.bed.keys, t)
		local voice = bed.voice
		if gain > 0 then
			if not bed.playing then
				bed.playing = true
				local length = readNumber(voice.player, "TimeLength")
				local position = t - bed.bed.keys[1].at
				write(voice.player, "TimePosition", if length and length > 0.5 then position % length else 0)
				pcall(function()
					(voice.player :: any):Play()
				end)
			end
			write(voice.player, "Volume", voice.sound.volume * busFactor(foley, voice.sound) * gain)
		elseif bed.playing then
			bed.playing = false
			stopVoice(voice)
		end
	end
end

function Foley.Step(foley: Foley, t: number)
	if t ~= t then
		return
	end
	foley.t = t
	for index, hit in CFG.Foley do
		if foley.muted[index] then
			continue
		elseif foley.fired[index] then
			if t < hit.at - REARM_SECONDS then
				foley.fired[index] = nil
			end
		else
			local state, offset = Rules.FoleyHitState(hit.at, t, CFG.FoleyLate)
			if state == "Play" then
				foley.fired[index] = true
				startHit(foley, hit.sound, hit.at, offset, hit.pitch or 1)
			elseif state == "Missed" then
				foley.fired[index] = true
				foley.missed += 1
			end
		end
	end
	refresh(foley)
end

function Foley.SetFade(foley: Foley, fade: number)
	foley.fade = if fade == fade then math.clamp(fade, 0, 1) else 0
	refresh(foley)
end

function Foley.Release(foley: Foley)
	for _, list in foley.voices do
		for _, voice in list do
			stopVoice(voice)
		end
	end
	for _, bed in foley.beds do
		stopVoice(bed.voice)
	end
	if foley.folder.Parent then
		foley.folder:Destroy()
	end
	print(`[Heritage] bruitages : {foley.played} joués, {foley.missed} non joués (saut ou retard)`)
end

return Foley
