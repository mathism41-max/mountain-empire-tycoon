--!strict
-- AnimationBank : gestes animés de « L'héritage d'Émile » (table Config/HeritageCinematic.Animations, par NOM DE GESTE) : préchargement, chargement sur un personnage, 1re pose posée avant le fondu d'entrée, puis lecture calée sur l'horloge de la cinématique (risque 6). Propriétaire : lead-luau-developer.
--
-- - Preload : `ContentProvider:PreloadAsync` de toutes les animations connues, à l'étape 2 de la quête et au départ.
-- - Load(model, geste) : piste chargée sur l'Animator du personnage (Humanoid ou AnimationController de l'Art, ou copie de
--   l'avatar du joueur). Le modèle doit être rendu animable (membres non ancrés, racine ancrée : Rig) : fait ici. nil si
--   le geste n'a pas d'identifiant (repli : poses simples de la scène, Props.PoseArm) ou si le modèle n'est pas animable.
-- - Drive(piste, temps local) : la piste est jouée à vitesse 0 et sa position imposée à chaque image : le geste suit
--   l'horloge de la musique (jamais en avance ni en retard sur la caméra) et la 1re image (temps 0) est la 1re pose.
--   Après la fin du geste, la dernière pose est tenue.
--
-- API : AnimationBank.Preload() ; AnimationBank.Has(geste): boolean ; AnimationBank.Load(model, geste): AnimationTrack? ;
--       AnimationBank.Drive(track, localTime, fadeIn?) ; AnimationBank.StopAll()

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeritageCinematic = require(Shared:WaitForChild("Config"):WaitForChild("HeritageCinematic"))

local AnimationBank = {}

local animations: { [string]: Animation } = {}
local loaded: { AnimationTrack } = {}

local function idOf(gesture: string): string?
	local entry = HeritageCinematic.Animations[gesture]
	local asset = if entry then entry.assetId else nil
	if typeof(asset) == "number" and asset > 0 and asset % 1 == 0 then
		return `rbxassetid://{string.format("%d", asset)}` -- DEC-115 : animation Blender publiée
	end
	local id = if entry then entry.id else nil
	if typeof(id) ~= "string" or id == "" or string.sub(id, 1, 13) ~= "rbxassetid://" then
		return nil
	end
	return id
end

local function animationFor(gesture: string): Animation?
	local id = idOf(gesture)
	if id == nil then
		return nil
	end
	local existing = animations[gesture]
	if existing and existing.AnimationId == id then
		return existing
	end
	local animation = Instance.new("Animation")
	animation.Name = `MET_Heritage_{gesture}`
	animation.AnimationId = id
	animations[gesture] = animation
	return animation
end

function AnimationBank.Has(gesture: string): boolean
	return idOf(gesture) ~= nil
end

function AnimationBank.Preload()
	local list: { Instance } = {}
	for gesture in HeritageCinematic.Animations do
		local animation = animationFor(gesture)
		if animation then
			table.insert(list, animation)
		end
	end
	if #list == 0 then
		return
	end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
		if not ok then
			warn(`[Heritage] préchargement des gestes : {err}`)
		end
	end)
end

-- Rend un personnage animable : racine ancrée (la scène le place par PivotTo), membres libres sans collision.
local function animator(model: Model): Animator?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local controller = model:FindFirstChildOfClass("AnimationController")
	local owner: Instance? = humanoid or controller
	if owner == nil then
		return nil
	end
	local root = model.PrimaryPart or model:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = descendant == root
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	if humanoid then
		pcall(function()
			humanoid.EvaluateStateMachine = false
		end)
	end
	local found = (owner :: Instance):FindFirstChildOfClass("Animator")
	if found == nil then
		local created = Instance.new("Animator")
		created.Parent = owner
		found = created
	end
	return found
end

function AnimationBank.Load(model: Model?, gesture: string): AnimationTrack?
	if model == nil then
		return nil
	end
	local animation = animationFor(gesture)
	if animation == nil then
		return nil
	end
	local target = animator(model)
	if target == nil then
		return nil
	end
	local ok, track = pcall(function(): AnimationTrack
		return target:LoadAnimation(animation)
	end)
	if not ok or track == nil then
		warn(`[Heritage] geste {gesture} non chargé : {track}`)
		return nil
	end
	track.Looped = false
	track.Priority = Enum.AnimationPriority.Action4
	-- 1re pose tout de suite (vitesse 0, temps 0) : jamais de « saut » au fondu d'entrée du plan.
	pcall(function()
		track:Play(0, 1, 0)
		track.TimePosition = 0
	end)
	table.insert(loaded, track)
	return track
end

-- Position imposée (temps local du geste, secondes) ; dernière pose tenue après la fin. `fadeIn` : fondu d'entrée
-- quand la piste reprend (enchaînement de deux gestes, 2026-12-10) ; 0 par défaut.
function AnimationBank.Drive(track: AnimationTrack?, localTime: number, fadeIn: number?)
	if track == nil then
		return
	end
	local length = track.Length
	if length <= 0 then
		return -- pas encore chargée : la 1re pose reste
	end
	if not track.IsPlaying then
		pcall(function()
			track:Play(fadeIn or 0, 1, 0)
		end)
	end
	track.TimePosition = math.clamp(localTime, 0, math.max(length - 1 / 60, 0))
end

function AnimationBank.StopAll()
	for _, track in loaded do
		pcall(function()
			track:Stop(0)
			track:Destroy()
		end)
	end
	table.clear(loaded)
end

return AnimationBank
