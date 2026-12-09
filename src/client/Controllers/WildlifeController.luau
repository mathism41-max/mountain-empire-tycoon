--!strict
-- WildlifeController : animaux sauvages animés de la planche 163, côté client seulement (pose sur le terrain, Idle en boucle, gestes au hasard à moins de 80 studs, sommeil loin) ; aucune Remote. Propriétaire : lead-luau-developer.
--
-- Principes (Config/Wildlife, Utilities/WildlifeRules, tests/unit/Wildlife.spec ; Art Bible §57) :
-- - ÉTEINT tant que Config/Features.Wildlife = false : Start ne fait rien (aucun animal, aucune boucle).
-- - Tout est LOCAL : chaque client pose ses propres copies (Workspace.<Config/Wildlife.LocalFolderName>) des modèles de
--   ReplicatedStorage.MET_Assets.Animals, aux emplacements de Config/Wildlife, dans les 6 vallées (repère local de
--   chaque vallée : attribut OriginCFrame du Model Valley_<i>). Rien sur le serveur, rien de sauvegardé, aucun trafic.
-- - Sans collision : toutes les pièces sont ancrées, CanCollide, CanQuery et CanTouch à false (la caméra et les rayons
--   du jeu les traversent). Les chiens de traîneau (MET_SledDog_*) du même dossier ne sont jamais touchés.
-- - Budget PS5 : une mesure toutes les Config/Wildlife.CheckSeconds s (aucun travail par image). Une copie n'est posée
--   qu'à moins de SpawnStuds de la caméra (et si le terrain diffusé répond au rayon) ; au-delà de DespawnStuds, elle
--   est retirée du monde. Posé mais loin (caméra ET personnage au-delà de SleepStuds) : AUCUNE piste ne joue. À moins de
--   WakeStuds (caméra OU personnage) : Idle en boucle et un geste au hasard toutes les 6 à 15 s.
-- - « Réduire les mouvements » (GuiService.ReducedMotionEnabled, lu sous pcall), ou confort « réduire les secousses »,
--   ou effets d'action « Désactivés » (écran Paramètres) : Idle seulement (respiration), ni geste ni envol.
-- - Chouette : posée seulement la nuit du cycle (DayCycleController).
-- - Animator : les pistes sont chargées APRÈS que la copie est dans Workspace (documentation de Animator:LoadAnimation),
--   une fois par pose ; elles sont arrêtées et détruites quand la copie est retirée.
--
-- API (diagnostics) :
--   WildlifeController.GetDebug(): { [string]: any }   -- copies posées, éveillées, pistes jouées, emplacements

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Features = require(Config:WaitForChild("Features"))
local SettingsTypes = require(Types:WaitForChild("Settings"))
local Wildlife = require(Config:WaitForChild("Wildlife"))
local WildlifeRules = require(Utilities:WaitForChild("WildlifeRules"))
local World = require(Config:WaitForChild("World"))

local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type AnimalSpot = Wildlife.AnimalSpot
type AnimalSpec = Wildlife.AnimalSpec

type Entry = {
	spot: AnimalSpot,
	spec: AnimalSpec,
	valley: number,
	localPos: Vector2, -- studs, repère local de la vallée
	copy: Model?,
	present: boolean,
	awake: boolean,
	mode: WildlifeRules.Mode,
	position: Vector3?, -- position posée (monde)
	idle: AnimationTrack?,
	gestures: { [string]: AnimationTrack },
	gestureNames: { string },
	nextGestureAt: number,
	lastGesture: string?,
	retryAt: number, -- terrain pas encore diffusé : nouvel essai à cet instant
}

local VATTR = ClientContract.ValleyAttributes
local RETRY_SECONDS = 1

local WildlifeController = {}

local player = Players.LocalPlayer
local entries: { Entry } = {}
local folder: Folder? = nil
local templates: { [string]: Model } = {}
local bottomOffsets: { [Model]: number } = {}
local origins: { [number]: CFrame } = {}
local rng = Random.new()
local calm = false
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Workspace.Terrain }

-- ===== Réglages =====

local function robloxReducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- « Réduire les mouvements » du jeu : réglage de Roblox, ou confort du joueur (mêmes règles que UI/MotionRules.IsCalm).
local function refreshCalm()
	local settings = SettingsController.Get()
	local comfort = settings.comfort
	calm = robloxReducedMotion()
		or comfort.reduceShake == true
		or comfort.visualEffects == SettingsTypes.Enums.VisualEffects.Off
end

-- ===== Modèles =====

-- Décalage vertical (studs) du bas des pièces VISIBLES par rapport au pivot (la RootPart invisible du squelette, plus
-- haute que l'animal, est ignorée). Mesuré une fois par modèle.
local function bottomOffset(template: Model): number
	local cached = bottomOffsets[template]
	if cached then
		return cached
	end
	local pivot = template:GetPivot()
	local low = math.huge
	for _, d in template:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local half = d.Size / 2
			local up = cf.UpVector
			local right, look = cf.RightVector, cf.LookVector
			local extent = math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z
			low = math.min(low, cf.Position.Y - extent)
		end
	end
	local value = if low == math.huge then 0 else low
	bottomOffsets[template] = value
	return value
end

-- Copie locale sans collision ni script ; nil si le modèle manque.
local function makeCopy(entry: Entry): Model?
	local template = templates[entry.spec.model]
	if template == nil then
		return nil
	end
	local ok, copy = pcall(function(): Model
		return template:Clone()
	end)
	if not ok or copy == nil then
		return nil
	end
	copy.Name = `{entry.spot.id}_{entry.valley}`
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	return copy
end

local function originOf(valley: number): CFrame?
	local cached = origins[valley]
	if cached then
		return cached
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. valley) else nil
	local origin = if model then model:GetAttribute(VATTR.OriginCFrame) else nil
	if typeof(origin) == "CFrame" then
		origins[valley] = origin
		return origin
	end
	return nil
end

-- ===== Pistes d'animation =====

local function stopTracks(entry: Entry, destroy: boolean)
	local function stop(track: AnimationTrack)
		if track.IsPlaying then
			track:Stop(if destroy then 0 else Wildlife.IdleFadeSeconds)
		end
		if destroy then
			track:Destroy()
		end
	end
	if entry.idle then
		stop(entry.idle)
	end
	for _, track in entry.gestures do
		stop(track)
	end
	if destroy then
		entry.idle = nil
		table.clear(entry.gestures)
		table.clear(entry.gestureNames)
	end
end

-- Charge les pistes (copie déjà dans Workspace). Idle en boucle ; gestes joués une fois.
local function loadTracks(entry: Entry, copy: Model)
	local controller = copy:FindFirstChildOfClass("AnimationController")
	local animator = if controller then controller:FindFirstChildOfClass("Animator") else nil
	local animations = copy:FindFirstChild(Wildlife.AnimationsFolder)
	if animator == nil or animations == nil then
		return
	end
	local loaded: { [string]: boolean } = {}
	for _, child in animations:GetChildren() do
		if child:IsA("Animation") then
			local ok, track = pcall(function(): AnimationTrack
				return animator:LoadAnimation(child)
			end)
			if ok and track then
				if child.Name == Wildlife.IdleName then
					track.Looped = true
					track.Priority = Enum.AnimationPriority.Idle
					entry.idle = track
				else
					track.Looped = false
					track.Priority = Enum.AnimationPriority.Action
					entry.gestures[child.Name] = track
					loaded[child.Name] = true
				end
			end
		end
	end
	entry.gestureNames = WildlifeRules.AvailableGestures(entry.spec.gestures, loaded)
end

-- ===== Pose et retrait =====

local function place(entry: Entry, origin: CFrame, now: number): boolean
	local base = origin * CFrame.new(entry.localPos.X, 0, entry.localPos.Y)
	local top = base.Position + Vector3.new(0, Wildlife.RayHeightStuds, 0)
	local hit = Workspace:Raycast(top, Vector3.new(0, -2 * Wildlife.RayHeightStuds, 0), rayParams)
	if hit == nil then
		entry.retryAt = now + RETRY_SECONDS -- terrain pas encore diffusé
		return false
	end
	local copy = entry.copy or makeCopy(entry)
	local template = templates[entry.spec.model]
	if copy == nil or template == nil or folder == nil then
		entry.retryAt = now + RETRY_SECONDS
		return false
	end
	entry.copy = copy
	local sink = WildlifeRules.SinkFor(hit.Normal, entry.spec.radius)
	local yaw = math.rad(entry.spot.rot * 15)
	local flat = base * CFrame.Angles(0, yaw, 0)
	local y = hit.Position.Y - sink - bottomOffset(template)
	local pose = flat + Vector3.new(0, y - flat.Y, 0)
	copy:PivotTo(pose)
	copy.Parent = folder
	entry.position = hit.Position
	entry.present = true
	entry.awake = false
	entry.mode = "Asleep"
	loadTracks(entry, copy)
	return true
end

local function remove(entry: Entry)
	stopTracks(entry, true)
	if entry.copy then
		entry.copy.Parent = nil
	end
	entry.present = false
	entry.awake = false
	entry.mode = "Absent"
	entry.position = nil
end

-- ===== Mise à jour (toutes les CheckSeconds) =====

local function setMode(entry: Entry, mode: WildlifeRules.Mode, now: number)
	local previous = entry.mode
	entry.mode = mode
	if mode == "Asleep" then
		if previous ~= "Asleep" then
			stopTracks(entry, false)
		end
		return
	end
	local idle = entry.idle
	if idle and not idle.IsPlaying then
		idle:Play(Wildlife.IdleFadeSeconds)
	end
	if mode == "Idle" then
		if previous == "Lively" then
			for _, track in entry.gestures do
				if track.IsPlaying then
					track:Stop(Wildlife.GestureFadeSeconds)
				end
			end
		end
		return
	end
	-- Lively : premier geste après un délai complet (jamais au réveil même).
	if previous ~= "Lively" then
		entry.nextGestureAt = now + WildlifeRules.GestureDelay(rng:NextNumber())
		return
	end
	if now >= entry.nextGestureAt then
		local name = WildlifeRules.PickGesture(entry.gestureNames, rng:NextNumber(), entry.lastGesture)
		local track = if name then entry.gestures[name] else nil
		if track and not track.IsPlaying then
			track:Play(Wildlife.GestureFadeSeconds)
			entry.lastGesture = name
		end
		entry.nextGestureAt = now + WildlifeRules.GestureDelay(rng:NextNumber())
	end
end

local function step()
	local now = os.clock()
	local camera = Workspace.CurrentCamera
	local cameraPos = if camera then camera.CFrame.Position else nil
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local rootPos = if root and root:IsA("BasePart") then root.Position else nil
	local cycle = DayCycleController.GetState()
	local phase = if cycle then cycle.phase else nil
	for _, entry in entries do
		local origin = originOf(entry.valley)
		if origin == nil then
			continue
		end
		local visible = WildlifeRules.IsVisible(entry.spec, phase)
		-- Pose : distance à plat de la caméra (la hauteur réelle n'est connue qu'après le rayon).
		local flat = origin:PointToWorldSpace(Vector3.new(entry.localPos.X, 0, entry.localPos.Y))
		local cameraFlat = if cameraPos then Vector2.new(cameraPos.X - flat.X, cameraPos.Z - flat.Z).Magnitude else nil
		local wanted = visible and WildlifeRules.ShouldBePresent(entry.present, cameraFlat)
		if wanted and not entry.present then
			if now >= entry.retryAt then
				place(entry, origin, now)
			end
		elseif not wanted and entry.present then
			remove(entry)
		end
		local position = entry.position
		if entry.present and position then
			local cameraDistance = if cameraPos then (cameraPos - position).Magnitude else nil
			local characterDistance = if rootPos then (rootPos - position).Magnitude else nil
			entry.awake = WildlifeRules.ShouldBeAwake(entry.awake, cameraDistance, characterDistance)
			setMode(entry, WildlifeRules.ModeOf(true, entry.awake, calm), now)
		end
	end
end

-- ===== Diagnostics =====

function WildlifeController.GetDebug(): { [string]: any }
	local present, awake, playing = 0, 0, 0
	for _, entry in entries do
		if entry.present then
			present += 1
		end
		if entry.awake then
			awake += 1
		end
		if entry.idle and entry.idle.IsPlaying then
			playing += 1
		end
		for _, track in entry.gestures do
			if track.IsPlaying then
				playing += 1
			end
		end
	end
	return {
		enabled = Features.Wildlife,
		spots = #entries,
		present = present,
		awake = awake,
		playingTracks = playing,
		calm = calm,
	}
end

-- ===== Cycle de vie =====

function WildlifeController.Init() end

function WildlifeController.Start()
	if not Features.Wildlife then
		return
	end
	local assets = ReplicatedStorage:WaitForChild(Wildlife.AssetsFolder, 30)
	local animals = if assets then assets:WaitForChild(Wildlife.AnimalsFolder, 30) else nil
	if animals == nil then
		warn("[Wildlife] Dossier MET_Assets.Animals introuvable : aucun animal posé")
		return
	end
	for _, spec in Wildlife.Animals do
		local template = animals:FindFirstChild(spec.model)
		if template and template:IsA("Model") then
			templates[spec.model] = template
		else
			warn(`[Wildlife] Modèle {spec.model} introuvable : ses emplacements restent vides`)
		end
	end
	local localFolder = Instance.new("Folder")
	localFolder.Name = Wildlife.LocalFolderName
	localFolder.Parent = Workspace
	folder = localFolder
	for valley = 1, World.ValleyCount do
		for _, spot in Wildlife.Spots do
			table.insert(entries, {
				spot = spot,
				spec = Wildlife.Animals[spot.kind],
				valley = valley,
				localPos = WildlifeRules.SpotLocal(spot, World.StudsPerMeter),
				copy = nil,
				present = false,
				awake = false,
				mode = "Absent",
				position = nil,
				idle = nil,
				gestures = {},
				gestureNames = {},
				nextGestureAt = 0,
				lastGesture = nil,
				retryAt = 0,
			})
		end
	end
	refreshCalm()
	SettingsController.Changed:Connect(function(_settings)
		refreshCalm()
	end)
	pcall(function()
		(GuiService :: any):GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refreshCalm)
	end)
	while true do
		local ok, err = pcall(step)
		if not ok then
			warn(`[Wildlife] {err}`)
		end
		task.wait(Wildlife.CheckSeconds)
	end
end

return WildlifeController
