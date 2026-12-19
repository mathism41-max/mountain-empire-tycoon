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
-- - Pause demandée par une scène (2026-12-18, ouverture du nouveau début : Sad To Hopeful ne doit jamais se mêler à
--   la musique du jeu) : Hold(clé) la fait descendre en HOLD_FADE, Release(clé, fondu) la fait revenir en `fondu` s quand
--   plus aucune pause n'est posée. Une pause oubliée s'efface seule après HOLD_MAX s (jamais de jeu muet pour toujours).
--   Une ligne `[Music]` dans la sortie à chaque pause et à chaque reprise.
--
-- - Thème du début (2026-12-18, créateur) : après l'ouverture, la version longue du piano de la cinématique joue en boucle
--   (boucle exacte du fichier), entre au volume de la scène puis baisse doucement jusqu'au fond ; au bout de
--   Config/HandsOnOpening.Theme.seconds, fondu enchaîné vers la musique habituelle.
--
-- - Fête ×2 (2026-12-18, créateur) : sa propre musique en boucle. PrepareParty efface la musique du jeu pendant que la
--   lumière baisse, PlayParty la lance sur l'impact, StopParty la laisse partir pendant que la musique du jeu revient.
--   Piste absente ou pas chargée à temps : la musique du jeu reprend (jamais trois minutes muettes).
--
-- - 4 musiques d'ambiance (2026-12-19, créateur) : jour, nuit, soir orange, soir violet (Config/AmbientMusic, choix par
--   Utilities/AmbientMusicRules), boucles exactes. Un soir entre et sort en EveningFade. Piste pas envoyée ou pas chargée :
--   l'ancienne piste de jour ou de nuit continue.
--
-- API : MusicController.PlayTheme(theme): boolean -- false si aucune piste (id vide)
--       MusicController.PlayRush(reduced: boolean) -- une fois à la fois ; ignoré si une navette joue déjà
--       MusicController.PrepareParty(music) / PlayParty(music) / StopParty() -- sans effet si répétés
--       MusicController.Hold(key: string)                 -- pause locale (fondu court)
--       MusicController.Release(key: string, fade: number) -- reprise en fondu quand plus rien ne la retient

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AmbientMusic = require(Shared:WaitForChild("Config"):WaitForChild("AmbientMusic"))
local AmbientMusicRules = require(Shared:WaitForChild("Utilities"):WaitForChild("AmbientMusicRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EarlyMomentRules = require(Shared:WaitForChild("Utilities"):WaitForChild("EarlyMomentRules"))
local EarlyMoments = require(Shared:WaitForChild("Config"):WaitForChild("EarlyMoments"))

local HandsOnOpening = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnOpening"))
local PartyMoment = require(Shared:WaitForChild("Config"):WaitForChild("PartyMoment"))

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
local HOLD_FADE = 0.8 -- pause demandée par une scène : la musique du jeu s'efface vite
local HOLD_MAX = 120 -- s : une pause jamais relâchée s'efface seule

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

local THEME_TRACK = "Start"
local PARTY_TRACK = "Party"
local PARTY_HOLD = "Party"

-- Musiques d'ambiance utilisables (envoyées et chargées) ; remplie par loadAmbient.
local usable: { [AmbientMusic.Moment]: boolean } = {}

local voice: Voice? = nil -- voix principale (celle qu'on entend monter ou rester)
local level = -1
local rush: Rush? = nil
local rushPending = false -- piste de la navette en chargement
local fadeNext: number? = nil -- durée du prochain suivi de volume de l'ambiance (entrée / sortie de la navette)
local holds: { [string]: number } = {} -- pauses posées par des scènes : clé -> instant (os.clock)
local theme: HandsOnOpening.Theme? = nil -- thème du début en cours
local themeFrom = 0 -- instant de son entrée (os.clock)
local themeSettled = false
local party: PartyMoment.Music? = nil -- musique de la Fête en cours
local partyFrom = 0
local partyFailed = false -- piste pas chargée : on ne réessaie pas avant la Fête suivante
local releaseFade: number? = nil -- fondu de la reprise après la dernière pause relâchée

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

-- L'ancienne voix descend (CROSS_SECONDS par défaut) puis disparaît.
local function release(old: Voice, seconds: number?)
	old.leaving = true
	local t = tween(old.sound, 0, seconds or CROSS_SECONDS)
	t.Completed:Connect(function()
		old.sound:Destroy()
	end)
end

-- Chaque piste est chargée d'avance ; elle ne sert qu'une fois chargée (l'ancienne joue en attendant).
local function loadAmbient()
	for moment, id in AmbientMusic.Ids do
		if id ~= "" then
			task.spawn(function()
				local sound = Instance.new("Sound")
				sound.Name = `MET_MusicLoad_{moment}`
				sound.SoundId = id
				sound.Volume = 0
				sound.Parent = SoundService
				local deadline = os.clock() + AmbientMusic.LoadWait
				while not sound.IsLoaded and os.clock() < deadline do
					task.wait(TICK)
				end
				usable[moment] = sound.IsLoaded
				if not sound.IsLoaded then
					warn(`[Music] ambiance « {moment} » pas chargée : l'ancienne musique reste`)
				end
				sound:Destroy()
			end)
		end
	end
end

local function start(track: string, volume: number, fadeIn: number?, fadeOut: number?)
	local sound = Instance.new("Sound")
	sound.Name = `MET_Music_{track}`
	local ambient = (usable :: any)[track] == true
	sound.SoundId = if track == PARTY_TRACK and party
		then party.id
		elseif track == THEME_TRACK and theme then theme.id
		elseif ambient then (AmbientMusic.Ids :: any)[track]
		else (TRACKS :: any)[track]
	sound.Looped = track == THEME_TRACK or track == PARTY_TRACK or ambient
	sound.Volume = 0
	sound.Parent = SoundService
	sound:Play()
	tween(sound, volume, fadeIn or CROSS_SECONDS)
	local old = voice
	voice = { track = track, sound = sound, leaving = false }
	if old then
		release(old, fadeOut)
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
local function ambientTarget(silent: boolean, wanted: string): number
	local factor = settingFactor()
	local volume = if party
		then party.volume
		elseif theme == nil then if (usable :: any)[wanted] then AmbientMusic.Volume else BASE_VOLUME
		elseif themeSettled then theme.volume
		else theme.from
	local base = if silent then 0 else volume * factor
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
	local playing = theme
	if playing then
		local age = os.clock() - themeFrom
		if age >= playing.seconds then
			theme = nil
		elseif not themeSettled and age >= playing.fadeIn then
			themeSettled = true
			fadeNext = playing.settle
		end
	end
	local celebration = party
	if celebration and os.clock() - partyFrom > celebration.loadWait then
		local current = voice
		if current and current.track == PARTY_TRACK and not current.sound.IsLoaded then
			warn("[Music] musique de la Fête pas chargée : la musique du jeu reprend")
			party = nil
			partyFailed = true
		end
	end
	local wanted = if party
		then PARTY_TRACK
		elseif theme then THEME_TRACK
		else AmbientMusicRules.Pick(
			Workspace:GetAttribute(ClientContract.WorldAttributes.Evening),
			if state then state.phase else nil,
			usable
		)
	local arena = arenaPlaying()
	if arena and not wasArena then
		fadeNext = ARENA_FADE_IN
	end
	wasArena = arena
	local now = os.clock()
	for key, since in holds do
		if now - since > HOLD_MAX then
			holds[key] = nil
			releaseFade = LEVEL_SECONDS
			print(`[Music] musique du jeu : pause « {key} » oubliée, reprise en fondu`)
		end
	end
	local held = next(holds) ~= nil
	if not held and releaseFade then
		fadeNext = releaseFade
		releaseFade = nil
	end
	local silent = arena or held or SoundService:FindFirstChild(CINEMATIC_MUSIC) ~= nil
	local target = ambientTarget(silent, wanted)
	local fade = fadeNext or LEVEL_SECONDS
	fadeNext = nil
	local current = voice
	if current == nil then
		-- Entrée en jeu : on attend la piste (LoadWait au plus) plutôt que de lancer l'ancienne une seconde.
		local id = (AmbientMusic.Ids :: any)[wanted]
		local loading = id ~= nil and id ~= "" and (usable :: any)[wanted] == nil
		if target > 0 and not loading then
			start(wanted, target, fade)
			level = target
		end
		return
	end
	local sound = current.sound
	local length = sound.TimeLength
	local nearEnd = not sound.Looped
		and sound.IsLoaded
		and length > CROSS_SECONDS * 2
		and sound.TimePosition >= length - CROSS_SECONDS
	-- Piste d'ambiance tout juste chargée : elle remplace l'ancienne du même moment.
	local ready = (usable :: any)[wanted] == true and sound.SoundId ~= (AmbientMusic.Ids :: any)[wanted]
	if current.track ~= wanted or ready or nearEnd or (not sound.IsPlaying and sound.IsLoaded and target > 0) then
		local fadeIn: number? = nil
		local fadeOut: number? = nil
		if wanted == PARTY_TRACK and party then
			fadeIn = party.fadeIn
			fadeOut = HOLD_FADE
		elseif current.track == PARTY_TRACK then
			fadeOut = PartyMoment.Music.fadeOut
		elseif playing and wanted == THEME_TRACK then
			fadeIn = playing.fadeIn
		else
			fadeIn = AmbientMusicRules.Fade(current.track, wanted)
			fadeOut = fadeIn
		end
		start(wanted, target, fadeIn, fadeOut) -- jour <-> nuit, ou fin de piste : fondu enchaîné, jamais de coupure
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

function MusicController.PlayTheme(wanted: HandsOnOpening.Theme): boolean
	if wanted.id == "" then
		return false
	end
	if theme == nil then
		theme = wanted
		themeFrom = os.clock()
		themeSettled = false
		print("[Music] thème du début : entre au volume de la scène, puis baisse jusqu'au fond")
	end
	return true
end

function MusicController.Hold(key: string)
	if holds[key] == nil then
		print(`[Music] musique du jeu en pause (« {key} », fondu de {HOLD_FADE} s)`)
	end
	holds[key] = os.clock()
	releaseFade = nil
	fadeNext = HOLD_FADE
	pcall(update)
end

function MusicController.Release(key: string, fade: number)
	if holds[key] == nil then
		return
	end
	holds[key] = nil
	local seconds = if fade == fade and fade > 0 then fade else LEVEL_SECONDS
	if next(holds) == nil then
		releaseFade = seconds
		print(`[Music] musique du jeu reprend (« {key} », fondu de {seconds} s)`)
	end
	pcall(update)
end

-- Avant l'impact : la musique du jeu s'efface (HOLD_FADE), la piste de la Fête se charge.
function MusicController.PrepareParty(music: PartyMoment.Music)
	partyFailed = false
	if music.id == "" or party ~= nil then
		return
	end
	MusicController.Hold(PARTY_HOLD)
	task.spawn(function()
		local sound = Instance.new("Sound")
		sound.SoundId = music.id
		pcall(function()
			ContentProvider:PreloadAsync({ sound })
		end)
		sound:Destroy()
	end)
end

function MusicController.PlayParty(music: PartyMoment.Music)
	if music.id == "" or party ~= nil or partyFailed then
		return
	end
	party = music
	partyFrom = os.clock()
	holds[PARTY_HOLD] = nil
	print("[Music] musique de la Fête : commence, la musique du jeu se tait")
	pcall(update)
end

function MusicController.StopParty()
	partyFailed = false
	if holds[PARTY_HOLD] ~= nil then
		MusicController.Release(PARTY_HOLD, LEVEL_SECONDS)
	end
	if party == nil then
		return
	end
	party = nil
	print("[Music] musique de la Fête : finie, la musique du jeu revient")
	pcall(update)
end

function MusicController.Init() end

function MusicController.Start()
	loadAmbient()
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
