--!strict
-- ArrivalLoader : chargement du début, derrière l'écran de démarrage : toute la vallée du joueur demandée au moteur, station présente, maillages, textures, sons et animations préchargés, gabarits R15 prêts, forêt et lointain stables ; barre honnête et durée bornée par appareil. Propriétaire : lead-luau-developer.
--
-- Historique :
-- - 2026-12-09 (retour PS5) : l'arrivée attend la station derrière un écran (client/Cinematic/ArrivalScreen).
-- - Audit C-02 / C-16 (2026-12-11) : points lointains dans le champ de la caméra, forêt proche stable, délai par appareil.
-- - Consigne du créateur (2026-12-11) : « le chargement du début [...] peut-être 20-25 secondes. Il faut que tout ce
--   temps-là soit nécessaire à charger absolument toute la carte. Au mieux, qu'il puisse au moins voir 2 petites
--   astuces défiler. » Le chargement devient cinq phases mesurées (Utilities/StartupLoadRules, Config/Streaming.Startup) :
--   1. Stream : Player:RequestStreamAroundAsync sur les points donnés (avatar, champ de la caméra, lointain) PLUS une
--      grille GridColumns x GridRows sur toute l'emprise de la vallée (attributs BoundsMin / BoundsMax, hauteur du
--      gabarit), StreamParallel demandes à la fois, StreamTimeout s chacune ;
--   2. Station : modèles du dossier Station présents (compte annoncé par le serveur, ou stable) et préchargés ;
--   3. Content : inventaire du monde chargé (Workspace, SoundService) après la phase 1 (au plus tard StreamMaxSeconds) :
--      MeshPart, SurfaceAppearance, Decal / Texture, SpecialMesh, ParticleEmitter, Sound, Animation, un objet par
--      contenu distinct, les plus proches du centre de la vallée d'abord, au plus MaxAssets (MaxAssetsTouch sur
--      téléphone : mémoire), plus les sons courts du jeu (UI/FeedbackSounds) ; ContentProvider:PreloadAsync par lots ;
--   4. Characters : R15Rig.WarmUp (corps, vêtements et visages des gabarits, clips de l'Art) ;
--   5. Settle : sapins (MET_Map.Forest, toute la carte et à moins de LoadRadius) et modèles de la station stables
--      depuis SettleSeconds (plus rien n'arrive sous les yeux du joueur).
--   Fin (StartupLoadRules.Decide) : tout fini ET minimum passé (MinSeconds depuis la 1re image, seulement quand l'écran
--   de démarrage montre des astuces), ou délai max (MaxSeconds PS5 / PC, MaxSecondsTouch tactile, moins
--   HandOffReserve pour la fin de l'écran). Le minimum ne retient l'écran que si le chargement finit plus tôt.
-- Contrat pour l'écran (docs/ui/DEMARRAGE.md §16 ; attributs LOCAUX du joueur) : ArrivalProgress (0..1) et
-- ArrivalStage (ClientContract.PlayerAttributes), plus le détail MET_LoadPhase et MET_LoadReady
-- (ClientContract.StartupLoadAttributes). La fin reste BootScreen.HandOff (CinematicController). Lignes « [Startup] » (temps de chaque phase) et « [Arrival] » dans la sortie.
-- Affichage seulement : rien n'est envoyé au serveur.
--
-- API :
--   ArrivalLoader.Wait(valley: Model, focus: { Vector3 }, kind: string, options: Options?): ArrivalRules.Report -- yield

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArrivalRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ArrivalRules"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))
local SnowLife = require(Shared:WaitForChild("Config"):WaitForChild("SnowLife"))
local StartupLoadRules = require(Shared:WaitForChild("Utilities"):WaitForChild("StartupLoadRules"))
local Streaming = require(Shared:WaitForChild("Config"):WaitForChild("Streaming"))
local StreamingRules = require(Shared:WaitForChild("Utilities"):WaitForChild("StreamingRules"))
local ValleyTemplate = require(Shared:WaitForChild("Config"):WaitForChild("ValleyTemplate"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))

local Client = script.Parent.Parent
local FeedbackSounds = require(Client:WaitForChild("UI"):WaitForChild("FeedbackSounds"))
local R15Rig = require(Client:WaitForChild("Characters"):WaitForChild("R15Rig"))

-- withTips : l'écran de démarrage montre des astuces (minimum MinSeconds) ; sinon fin dès que tout est chargé.
export type Options = { withTips: boolean? }

local ArrivalLoader = {}

local CONFIG = Cinematics.Arrival
local WIDE = Streaming.Arrival
local STARTUP = Streaming.Startup
local VATTR = ClientContract.ValleyAttributes
local LOAD = ClientContract.StartupLoadAttributes
local ATTR = ClientContract.PlayerAttributes
local CHECK_SECONDS = 0.1
local player = Players.LocalPlayer
local heightAt = ValleyTemplate.HeightFn(World.StudsPerMeter)

-- Un objet (ou un identifiant de son) à précharger et sa distance au centre de la vallée (0 : sans position).
type Candidate = { item: any, distance: number } -- any : Instance ou chaîne de contenu (PreloadAsync accepte les deux)

type Timing = { startAt: number?, endAt: number?, detail: string }

local function touchOnly(): boolean
	return StreamingRules.IsTouchOnly(
		UserInputService.TouchEnabled,
		UserInputService.KeyboardEnabled,
		UserInputService.GamepadEnabled
	)
end

-- Repère local de la vallée (attribut OriginCFrame, sinon pièce Origin) et emprise du gabarit (plan local, studs).
local function valleyFrame(valley: Model): (CFrame?, Vector2, Vector2)
	local origin: CFrame? = nil
	local attribute = valley:GetAttribute(VATTR.OriginCFrame)
	if typeof(attribute) == "CFrame" then
		origin = attribute
	else
		local part = valley:FindFirstChild(World.OriginName)
		if part and part:IsA("BasePart") then
			origin = part.CFrame
		end
	end
	local lo, hi = World.DefaultBoundsMin, World.DefaultBoundsMax
	local boundsMin, boundsMax = valley:GetAttribute(VATTR.BoundsMin), valley:GetAttribute(VATTR.BoundsMax)
	if typeof(boundsMin) == "Vector3" and typeof(boundsMax) == "Vector3" then
		lo, hi = Vector2.new(boundsMin.X, boundsMin.Z), Vector2.new(boundsMax.X, boundsMax.Z)
	end
	return origin, lo, hi
end

local function localPoint(origin: CFrame, p: Vector2): Vector3
	local ok, h = pcall(heightAt, p)
	local y = if ok and typeof(h) == "number" and h == h then h else 0
	return (origin * CFrame.new(p.X, y, p.Y)).Position
end

-- Sapins de MET_Map.Forest : (à moins de `radius` studs à plat de `center`, toute la carte). nil : pas de forêt.
local function treeCounts(center: Vector3, radius: number): (number?, number)
	local map = Workspace:FindFirstChild(World.MapName)
	local forest = if map then map:FindFirstChild(SnowLife.TreeSnow.ForestFolder) else nil
	if forest == nil then
		return nil, 0
	end
	local near, total = 0, 0
	for _, tree in forest:GetChildren() do
		if tree:IsA("Model") then
			total += 1
			if StreamingRules.Within(tree:GetPivot().Position, center, radius) then
				near += 1
			end
		end
	end
	return near, total
end

-- Clé du contenu d'un objet (deux objets de même clé chargent les mêmes assets : un seul est envoyé). nil : rien à
-- charger. Propriétés lues sous pcall (certaines peuvent être protégées selon la version du moteur).
local function contentKey(inst: Instance): string?
	local ok, key = pcall(function(): string?
		if inst:IsA("MeshPart") then
			local part = inst :: MeshPart
			return "M" .. part.MeshId .. "|" .. part.TextureID
		elseif inst:IsA("SurfaceAppearance") then
			local look = inst :: SurfaceAppearance
			return "S" .. look.ColorMap .. "|" .. look.NormalMap .. "|" .. look.RoughnessMap .. "|" .. look.MetalnessMap
		elseif inst:IsA("Decal") then -- Decal et Texture
			return "D" .. (inst :: Decal).Texture
		elseif inst:IsA("SpecialMesh") then
			local mesh = inst :: SpecialMesh
			return "P" .. mesh.MeshId .. "|" .. mesh.TextureId
		elseif inst:IsA("ParticleEmitter") then
			return "E" .. (inst :: ParticleEmitter).Texture
		elseif inst:IsA("Sound") then
			return "A" .. (inst :: Sound).SoundId
		elseif inst:IsA("Animation") then
			return "N" .. (inst :: Animation).AnimationId
		end
		return nil
	end)
	if not ok then
		-- Propriété illisible : l'objet est gardé tel quel (pas de regroupement), seulement pour l'apparence PBR.
		return if inst:IsA("SurfaceAppearance") then "S#" .. inst:GetFullName() else nil
	end
	if
		key == nil
		or (string.find(key :: string, "rbx", 1, true) == nil and string.find(key :: string, "http", 1, true) == nil)
	then
		return nil -- aucun identifiant de contenu (maillage vide, son sans SoundId)
	end
	return key
end

local function positionOf(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return (inst :: BasePart).Position
	end
	local part = inst:FindFirstAncestorWhichIsA("BasePart")
	return if part then (part :: BasePart).Position else nil
end

-- Inventaire de ce qui est chargé chez le client : un objet par contenu distinct, les plus proches d'abord, plafonné.
-- Pause d'une image toutes les ScanYieldEvery instances (l'écran de démarrage reste fluide).
local function inventory(center: Vector3, cap: number): ({ Candidate }, number)
	local seen: { [string]: boolean } = {}
	local found: { Candidate } = {}
	local scanned = 0
	local function consider(inst: Instance)
		scanned += 1
		if scanned % STARTUP.ScanYieldEvery == 0 then
			task.wait()
		end
		local key = contentKey(inst)
		if key == nil or seen[key] then
			return
		end
		seen[key] = true
		local at = positionOf(inst)
		local distance = if at then (Vector2.new(at.X, at.Z) - Vector2.new(center.X, center.Z)).Magnitude else 0
		table.insert(found, { item = inst, distance = if distance == distance then distance else math.huge })
	end
	-- Sons courts du jeu (UI/FeedbackSounds) : chargés avant le 1er clic.
	for name, id in FeedbackSounds :: { [string]: any } do
		if name ~= "Tuning" and typeof(id) == "string" and id ~= "" and not seen["A" .. id] then
			seen["A" .. id] = true
			-- 2026-12-11 : une chaîne seule est préchargée comme une image (« Asset type does not match requested type »)
			-- et le son n'était pas chargé : on précharge un objet Sound non parenté.
			local sound = Instance.new("Sound")
			sound.SoundId = id
			table.insert(found, { item = sound, distance = 0 })
		end
	end
	for _, root in { SoundService :: Instance, Workspace :: Instance } do
		for _, child in root:GetChildren() do
			if child ~= Workspace.Terrain then
				consider(child)
				for _, inst in child:GetDescendants() do
					consider(inst)
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a.distance < b.distance
	end)
	local kept: { Candidate } = {}
	for index = 1, math.min(#found, cap) do
		kept[index] = found[index]
	end
	return kept, scanned
end

local function setIfChanged(name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

-- `progress` : part finie de CE chargement (0..1) ; l'écran reçoit StartupLoadRules.ArrivalProgress.
local function publish(progress: number, phase: StartupLoadRules.Phase, ready: boolean)
	local shown = StartupLoadRules.ArrivalProgress(progress, ready and phase == "Ready" and progress >= 1)
	setIfChanged(ATTR.ArrivalProgress, math.floor(shown * 100 + 0.5) / 100)
	setIfChanged(ATTR.ArrivalStage, StartupLoadRules.ScreenStage(phase))
	setIfChanged(LOAD.Phase, phase)
	if (player:GetAttribute(LOAD.Ready) == true) ~= ready then
		player:SetAttribute(LOAD.Ready, ready)
	end
end

function ArrivalLoader.Wait(valley: Model, focus: { Vector3 }, kind: string, options: Options?): ArrivalRules.Report
	local loaderAt = os.clock()
	local touch = touchOnly()
	local withTips = options ~= nil and options.withTips == true
	local window = StartupLoadRules.MakeWindow(player:GetAttribute(LOAD.StartedAt), loaderAt, touch, withTips)
	local origin, boundsMin, boundsMax = valleyFrame(valley)
	local center = if origin then localPoint(origin, (boundsMin + boundsMax) / 2) else (focus[1] or Vector3.zero)
	local parts: StartupLoadRules.Parts = { Stream = 0, Station = 0, Content = 0, Characters = 0, Settle = 0 }
	local timings: { [string]: Timing } = {}
	for _, phase in StartupLoadRules.Order do
		timings[phase] = { startAt = loaderAt, endAt = nil, detail = "" }
	end
	timings.Content.startAt = nil
	timings.Settle.startAt = nil
	publish(0, "Stream", false)

	-- 4. Gabarits R15 et clips (en parallèle de tout le reste).
	R15Rig.WarmUp()

	-- 1. Toute la vallée demandée au moteur : points donnés d'abord (avatar, caméra), puis la grille.
	local points: { Vector3 } = table.clone(focus)
	if origin then
		for _, p in StartupLoadRules.GridPoints(boundsMin, boundsMax, STARTUP.GridColumns, STARTUP.GridRows) do
			table.insert(points, localPoint(origin, p))
		end
	end
	local streaming = Workspace.StreamingEnabled
	local streamTotal = if streaming then #points else 0
	local streamDone, streamLate = 0, 0
	if streaming then
		local nextPoint = 1
		for _ = 1, math.min(STARTUP.StreamParallel, #points) do
			task.spawn(function()
				while nextPoint <= #points do
					local point = points[nextPoint]
					nextPoint += 1
					local startedAt = os.clock()
					local ok = pcall(function()
						player:RequestStreamAroundAsync(point, STARTUP.StreamTimeout)
					end)
					if not ok or os.clock() - startedAt >= STARTUP.StreamTimeout - 0.05 then
						streamLate += 1 -- échec ou délai du moteur atteint (le flux continue en arrière-plan)
					end
					streamDone += 1
				end
			end)
		end
	end

	-- 3. Préchargement (lancé après la phase 1, au plus tard StreamMaxSeconds après le début).
	local contentStarted, contentScanned = false, false
	local contentTotal, contentDone, contentFailed, contentInstances = 0, 0, 0, 0
	local function startContent()
		contentStarted = true
		timings.Content.startAt = os.clock()
		task.spawn(function()
			local ok, list, scanned = pcall(inventory, center, StartupLoadRules.MaxAssets(touch))
			if not ok then
				warn(`[Startup] inventaire : {list}`)
				list, scanned = {}, 0
			end
			local candidates = list :: { Candidate }
			contentInstances = scanned :: number
			contentTotal = #candidates
			contentScanned = true
			local nextIndex = 1
			for _ = 1, math.max(1, STARTUP.BatchParallel) do
				task.spawn(function()
					while nextIndex <= #candidates do
						local from = nextIndex
						local to = math.min(from + STARTUP.BatchSize - 1, #candidates)
						nextIndex = to + 1
						local batch: { any } = {}
						for index = from, to do
							table.insert(batch, candidates[index].item)
						end
						local okBatch, err = pcall(function()
							ContentProvider:PreloadAsync(batch, function(_: string, status: Enum.AssetFetchStatus)
								if status ~= Enum.AssetFetchStatus.Success then
									contentFailed += 1
								end
							end)
						end)
						if not okBatch then
							warn(`[Startup] préchargement : {err}`)
						end
						contentDone += #batch
					end
				end)
			end
		end)
	end

	-- 2. Station (comme avant) : modèles présents préchargés au fil de l'eau.
	local stationSeen: { [Instance]: boolean } = {}
	local stationBatches = 0
	local stationCount, stationChangedAt = -1, loaderAt
	local present = 0
	local stationStatus: ArrivalRules.Status = "Waiting"

	-- 5. Stabilité : sapins (proches, toute la carte) et station.
	local nearTrees: number? = nil
	local allTrees = -1
	local settleChangedAt = loaderAt
	local nextTreeCheck = 0

	local decision: StartupLoadRules.Decision = "Wait"
	while true do
		local now = os.clock()
		-- Station.
		present = 0
		local fresh: { Instance } = {}
		local station = valley:FindFirstChild(World.StationName)
		if station then
			for _, child in station:GetChildren() do
				if child:IsA("Model") then
					if stationSeen[child] then
						present += 1
					elseif child:FindFirstChildWhichIsA("BasePart", true) then
						stationSeen[child] = true
						present += 1
						table.insert(fresh, child)
					end
				end
			end
		end
		if #fresh > 0 then
			stationBatches += 1
			task.spawn(function()
				local ok, err = pcall(function()
					ContentProvider:PreloadAsync(fresh)
				end)
				if not ok then
					warn(`[Arrival] préchargement : {err}`)
				end
				stationBatches -= 1
			end)
		end
		if present ~= stationCount then
			stationCount, stationChangedAt = present, now
			settleChangedAt = now
		end
		local expected = ArrivalRules.ExpectedCount(valley:GetAttribute(VATTR.StationModels))
		stationStatus = ArrivalRules.LoadStatus({
			elapsed = now - loaderAt,
			timeout = math.huge,
			minimum = 0,
			streamDone = true,
			expected = expected,
			present = present,
			preloaded = stationBatches <= 0,
			stableFor = now - stationChangedAt,
			settle = CONFIG.Settle,
		})

		-- Sapins.
		if now >= nextTreeCheck then
			nextTreeCheck = now + WIDE.ForestCheckSeconds
			local near, total = treeCounts(center, STARTUP.LoadRadius)
			if near ~= nearTrees or total ~= allTrees then
				nearTrees, allTrees = near, total
				settleChangedAt = now
			end
		end

		-- Parts finies (jamais en recul).
		local streamPart = StartupLoadRules.Fraction(streamDone, streamTotal)
		local stationPart = if stationStatus ~= "Waiting"
			then 1
			elseif expected ~= nil and expected > 0 then math.min(present / expected, 0.95)
			else present / (present + 12) * 0.9
		if not contentStarted and (streamPart >= 1 or now - loaderAt >= STARTUP.StreamMaxSeconds) then
			startContent()
		end
		local contentPart = if contentScanned then StartupLoadRules.Fraction(contentDone, contentTotal) else 0
		local templatesReady, clipsReady = R15Rig.WarmState()
		local charactersPart = (if templatesReady then 0.5 else 0) + (if clipsReady then 0.5 else 0)
		local settlePart = 0
		if contentPart >= 1 and streamPart >= 1 then
			local settleStart = timings.Settle.startAt
			if settleStart == nil then
				settleStart = now
				timings.Settle.startAt = now
			end
			settlePart = math.clamp((now - math.max(settleChangedAt, settleStart)) / STARTUP.SettleSeconds, 0, 1)
		end
		parts.Stream = math.max(parts.Stream, streamPart)
		parts.Station = math.max(parts.Station, stationPart)
		parts.Content = math.max(parts.Content, contentPart)
		parts.Characters = math.max(parts.Characters, charactersPart)
		parts.Settle = math.max(parts.Settle, settlePart)
		for _, phase in StartupLoadRules.Order do
			local timing = timings[phase]
			if timing.endAt == nil and (parts :: any)[phase] >= 1 then
				timing.endAt = now
			end
		end

		decision = StartupLoadRules.Decide(now, window, parts)
		local phaseNow = StartupLoadRules.CurrentPhase(parts)
		publish(StartupLoadRules.Progress(parts), phaseNow, decision ~= "Wait")
		if decision ~= "Wait" then
			break
		end
		task.wait(CHECK_SECONDS)
	end

	local endedAt = os.clock()
	local templatesReady, clipsReady = R15Rig.WarmState()
	timings.Stream.detail = if streaming
		then `{streamDone}/{streamTotal} points, {streamLate} au délai du moteur`
		else "StreamingEnabled coupé"
	timings.Station.detail =
		`{present}/{ArrivalRules.ExpectedCount(valley:GetAttribute(VATTR.StationModels)) or "?"} modèles, {stationStatus}`
	timings.Content.detail = if contentScanned
		then `{contentDone}/{contentTotal} objets distincts sur {contentInstances} instances, {contentFailed} échecs`
		else "inventaire pas fini"
	timings.Characters.detail =
		`gabarits {if templatesReady then "oui" else "non"}, clips {if clipsReady then "oui" else "non"}`
	timings.Settle.detail = `sapins proches {nearTrees or "-"}, sapins chargés {math.max(allTrees, 0)}`
	local phaseTimings: { StartupLoadRules.PhaseTiming } = {}
	for _, phase in StartupLoadRules.Order do
		local timing = timings[phase]
		local startAt, endAt = timing.startAt, timing.endAt
		table.insert(phaseTimings, {
			phase = phase,
			seconds = if startAt ~= nil and endAt ~= nil then endAt - startAt else nil,
			detail = timing.detail,
		})
	end
	local minimum, maximum = window.minAt - window.startedAt, window.maxAt - window.startedAt
	print(StartupLoadRules.Summary({
		kind = kind,
		decision = decision,
		before = loaderAt - window.startedAt,
		loader = endedAt - loaderAt,
		minimum = minimum,
		maximum = maximum,
		progress = StartupLoadRules.Progress(parts),
		phases = phaseTimings,
	}))
	publish(if decision == "Ready" then 1 else StartupLoadRules.Progress(parts), "Ready", true)
	return {
		kind = kind,
		seconds = endedAt - loaderAt,
		present = present,
		expected = ArrivalRules.ExpectedCount(valley:GetAttribute(VATTR.StationModels)),
		status = if decision == "Timeout" then "Timeout" else stationStatus,
		stream = if not streaming then "off" elseif streamDone >= streamTotal then "ok" else "timeout",
		forest = nearTrees,
		timeout = window.maxAt - loaderAt,
	}
end

return ArrivalLoader
