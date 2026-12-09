--!strict
-- MusicProbe : outil de mesure (Studio, en Play) pour caler les coupes de « L'héritage d'Émile » sur les temps forts : joue chacun des 2 morceaux en entier, relève AudioAnalyzer.RmsLevel toutes les 0,05 s et l'écrit dans la sortie, puis liste les attaques (temps forts) et le volume par seconde. Propriétaire : lead-luau-developer.
--
-- Lancement : MET_Debug « HeritageProbe » (serveur, Studio) ou, côté client, attribut LOCAL du joueur
-- MET_DebugCinematic = "HeritageProbe". Rien n'est envoyé au serveur ; le son est local (volume bas).
-- Chaîne : AudioPlayer -> Wire -> AudioAnalyzer et AudioPlayer -> Wire -> AudioDeviceOutput. Si l'API audio n'est pas
-- disponible : repli sur Sound.PlaybackLoudness (0..1000, ramené à 0..1), signalé dans la sortie.
-- Lecture des lignes :
--   [HeritageProbe] <morceau> rms <t0>-<t1> : v1 v2 … (20 valeurs, une toutes les 0,05 s)
--   [HeritageProbe] <morceau> attaques : 12.35 (0.081) …   (montées nettes du volume : placer les coupes dessus)
--   [HeritageProbe] <morceau> par seconde : 0:0.031 1:0.044 …
-- Report des mesures : Config/HeritageCinematic.Tracks[*].startAt (position jouée au début de la piste) et, si besoin,
-- les instants des coupes (Config/CinematicShots.Heritage).
--
-- API : MusicProbe.Run(): ()  -- yield ~65 s (les 2 morceaux à la suite)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))

local MusicProbe = {}

local STEP = 0.05
local PER_LINE = 20
local MAX_SECONDS = 70
local VOLUME = 0.4
local running = false

type Probe = { read: () -> number?, position: () -> number, playing: () -> boolean, cleanup: () -> () }

local function audioProbe(folder: Folder, asset: string): Probe?
	local ok, result = pcall(function(): Probe
		local player = Instance.new("AudioPlayer")
		local assigned = pcall(function()
			(player :: any).AssetId = asset
		end)
		if not assigned then
			(player :: any).Asset = asset
		end
		(player :: any).Volume = VOLUME
		local analyzer = Instance.new("AudioAnalyzer")
		local output = Instance.new("AudioDeviceOutput")
		local toAnalyzer = Instance.new("Wire")
		local toOutput = Instance.new("Wire");
		(toAnalyzer :: any).SourceInstance = player;
		(toAnalyzer :: any).TargetInstance = analyzer;
		(toOutput :: any).SourceInstance = player;
		(toOutput :: any).TargetInstance = output
		for _, item in { player, analyzer, output, toAnalyzer, toOutput } :: { Instance } do
			item.Parent = folder
		end
		local deadline = os.clock() + 10
		while not (player :: any).IsReady and os.clock() < deadline do
			task.wait(0.05)
		end
		(player :: any):Play()
		return {
			read = function(): number?
				local value = (analyzer :: any).RmsLevel
				return if typeof(value) == "number" then value else nil
			end,
			position = function(): number
				return (player :: any).TimePosition
			end,
			playing = function(): boolean
				return (player :: any).IsPlaying == true
			end,
			cleanup = function()
				pcall(function()
					(player :: any):Stop()
				end)
			end,
		}
	end)
	if ok then
		return result
	end
	warn(`[HeritageProbe] API audio indisponible ({result}) : repli sur Sound.PlaybackLoudness`)
	return nil
end

local function soundProbe(folder: Folder, asset: string): Probe
	local sound = Instance.new("Sound")
	sound.SoundId = asset
	sound.Volume = VOLUME
	sound.Parent = folder
	local deadline = os.clock() + 10
	while not sound.IsLoaded and os.clock() < deadline do
		task.wait(0.05)
	end
	sound:Play()
	return {
		read = function(): number?
			return sound.PlaybackLoudness / 1000
		end,
		position = function(): number
			return sound.TimePosition
		end,
		playing = function(): boolean
			return sound.IsPlaying
		end,
		cleanup = function()
			sound:Stop()
		end,
	}
end

local function fmt(value: number): string
	return string.format("%.3f", value)
end

-- Attaques : montée nette au-dessus de la moyenne des 0,3 s précédentes, au moins 0,4 s entre deux.
local function onsets(samples: { { t: number, v: number } }): { { t: number, v: number } }
	local found: { { t: number, v: number } } = {}
	local lastAt = -math.huge
	for index = 7, #samples do
		local sum = 0
		for back = 1, 6 do
			sum += samples[index - back].v
		end
		local mean = sum / 6
		local rise = samples[index].v - mean
		if rise > math.max(0.01, mean * 0.5) and samples[index].t - lastAt >= 0.4 then
			table.insert(found, { t = samples[index].t, v = rise })
			lastAt = samples[index].t
		end
	end
	return found
end

local function measure(folder: Folder, track: HeritageCinematic.Track)
	local probe = audioProbe(folder, track.asset) or soundProbe(folder, track.asset)
	print(`[HeritageProbe] {track.id} ({track.asset}) : mesure toutes les {STEP} s`)
	local samples: { { t: number, v: number } } = {}
	local from = os.clock()
	task.wait(0.1)
	while probe.playing() and os.clock() - from < MAX_SECONDS do
		local value = probe.read()
		if value then
			table.insert(samples, { t = probe.position(), v = value })
		end
		task.wait(STEP)
	end
	probe.cleanup()
	for start = 1, #samples, PER_LINE do
		local values: { string } = {}
		local last = math.min(start + PER_LINE - 1, #samples)
		for index = start, last do
			table.insert(values, fmt(samples[index].v))
		end
		print(
			`[HeritageProbe] {track.id} rms {string.format("%.2f", samples[start].t)}-{string.format(
				"%.2f",
				samples[last].t
			)} : {table.concat(values, " ")}`
		)
	end
	local attacks: { string } = {}
	for _, onset in onsets(samples) do
		table.insert(attacks, `{string.format("%.2f", onset.t)} ({fmt(onset.v)})`)
	end
	print(`[HeritageProbe] {track.id} attaques : {table.concat(attacks, "  ")}`)
	local bins: { [number]: { sum: number, n: number } } = {}
	local top = 0
	for _, sample in samples do
		local second = math.floor(sample.t)
		local bin = bins[second] or { sum = 0, n = 0 }
		bin.sum += sample.v
		bin.n += 1
		bins[second] = bin
		top = math.max(top, second)
	end
	local seconds: { string } = {}
	for second = 0, top do
		local bin = bins[second]
		if bin then
			table.insert(seconds, `{second}:{fmt(bin.sum / bin.n)}`)
		end
	end
	print(`[HeritageProbe] {track.id} par seconde : {table.concat(seconds, " ")}`)
	print(`[HeritageProbe] {track.id} : {#samples} mesures sur {string.format("%.1f", os.clock() - from)} s`)
end

function MusicProbe.Run()
	if running then
		warn("[HeritageProbe] mesure déjà en cours")
		return
	end
	running = true
	local folder = Instance.new("Folder")
	folder.Name = "MET_CinematicMusic" -- même nom : la musique d'ambiance se tait pendant la mesure
	folder.Parent = SoundService
	for _, track in HeritageCinematic.Tracks do
		local ok, err = pcall(measure, folder, track)
		if not ok then
			warn(`[HeritageProbe] {track.id} : {err}`)
		end
	end
	folder:Destroy()
	running = false
	print(
		"[HeritageProbe] fini : reporter les temps forts dans Config/HeritageCinematic.Tracks (startAt) et les coupes"
	)
end

return MusicProbe
