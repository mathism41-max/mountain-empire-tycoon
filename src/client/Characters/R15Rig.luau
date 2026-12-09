--!strict
-- R15Rig : personnages Roblox R15 côté client (DEC-115) : copies locales des gabarits du serveur (ReplicatedStorage.<TemplateFolder>), AnimationController + Animator à la place du Humanoid, racine ancrée déplacée par le code, skis hors de la hiérarchie de l'avatar, clips Blender (Config/CharacterRigs.Clips) ou animations par défaut de Roblox, pose figée au loin. Propriétaire : lead-luau-developer.
--
-- Conseils de la doc Roblox suivis (docs/reports/plan-personnages-r15-2026-12-10.md §3) : animations des PNJ jouées
-- sur le CLIENT (Animator créé localement : aucune réplication), AnimationController plutôt qu'un Humanoid pour des PNJ
-- déplacés par le code, réutilisation par pool (aucune création ni destruction pendant la partie : c'est l'appelant
-- qui garde les rigs), animations seulement près de la caméra, aucun changement de taille ni de hiérarchie après la
-- création, pièces attachées (skis) HORS du modèle de l'avatar.
-- Animations par défaut : lues une fois dans le script Animate du personnage du joueur (idle, walk, sit, wave) ;
-- un clip Blender non vide de Config/CharacterRigs.Clips passe avant. Sans aucune animation : pose de repos.
-- Les pistes ne se chargent qu'une fois le rig dans le Workspace (Animator:LoadAnimation le demande).
--
-- API :
--   R15Rig.Count(): number                        -- gabarits prêts (0 : ancien système)
--   R15Rig.Ready(): boolean                       -- réglage "R15" et au moins un gabarit
--   R15Rig.New(appearance): Rig?                  -- copie locale (nil si le gabarit manque)
--   R15Rig.Place(rig, ground: CFrame, onSkis)     -- pivot au sol (LookVector = face), skis montrés sur les skis
--   R15Rig.Play(rig, clip, speed)                 -- clip voulu (repli R15Rules.Resolve), vitesse de lecture
--   R15Rig.Freeze(rig)                            -- plus d'animation (au loin, ou rangé)
--   R15Rig.Available(): { [string]: boolean }     -- clips jouables

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared:WaitForChild("Config"):WaitForChild("CharacterRigs"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))

export type Rig = {
	appearance: number,
	holder: Model, -- enveloppe : avatar + skis (ce que l'appelant range ou montre)
	avatar: Model,
	root: BasePart, -- HumanoidRootPart, seule pièce ancrée
	rootHeight: number, -- du sol (dessous des pieds) au centre de la racine, pose de repos
	top: number, -- du sol au haut de la tête
	head: BasePart?,
	torso: BasePart?, -- UpperTorso (« veste »)
	skis: { BasePart },
	skisShown: boolean,
	animator: Animator,
	tracks: { [string]: AnimationTrack },
	current: string?,
	speed: number,
}

local CLIP_SOURCES: { [string]: string } = { Idle = "idle", Walk = "walk", Sit = "sit", Wave = "wave" }
local FADE = 0.2

local player = Players.LocalPlayer

local R15Rig = {}

local animations: { [string]: Animation } = {} -- clé de clip -> Animation partagée par tous les rigs
local available: { [string]: boolean } = {}
local defaultsRead = false

local function templates(): Instance?
	return ReplicatedStorage:FindFirstChild(CharacterRigs.TemplateFolder)
end

function R15Rig.Count(): number
	local holder = templates()
	local count = if holder then holder:GetAttribute("Count") else nil
	return if typeof(count) == "number" then count else 0
end

function R15Rig.Ready(): boolean
	return R15Rules.Enabled(CharacterRigs.VisitorRigs, R15Rig.Count())
end

-- Identifiants des clips : Blender (Config) d'abord, sinon défauts de Roblox lus dans Animate (une fois trouvés).
local function readClips()
	if defaultsRead then
		return
	end
	local animate = if player.Character then player.Character:FindFirstChild("Animate") else nil
	for clip, id in CharacterRigs.Clips :: { [string]: string } do
		local final = id
		if final == "" and animate then
			local source = CLIP_SOURCES[clip]
			local slot = if source then animate:FindFirstChild(source) else nil
			local animation = if slot then slot:FindFirstChildWhichIsA("Animation") else nil
			final = if animation then animation.AnimationId else ""
		end
		if final ~= "" and animations[clip] == nil then
			local made = Instance.new("Animation")
			made.Name = `R15_{clip}`
			made.AnimationId = final
			animations[clip] = made
			available[clip] = true
		end
	end
	-- Le personnage du joueur peut arriver après les premiers figurants : relu tant que Idle manque.
	defaultsRead = available.Idle == true
end

function R15Rig.Available(): { [string]: boolean }
	readClips()
	return available
end

local function setupPart(part: BasePart, anchored: boolean)
	part.Anchored = anchored
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = not anchored
end

function R15Rig.New(appearance: number): Rig?
	local holder = templates()
	local template = if holder then holder:FindFirstChild(`R15_{appearance}`) else nil
	if template == nil or not template:IsA("Model") then
		return nil
	end
	local ok, copy = pcall(function(): Instance
		return template:Clone()
	end)
	if not ok or copy == nil or not copy:IsA("Model") then
		return nil
	end
	local avatar = copy :: Model
	local rootFound = avatar:FindFirstChild("HumanoidRootPart")
	if rootFound == nil or not rootFound:IsA("BasePart") then
		avatar:Destroy()
		return nil
	end
	local root = rootFound :: BasePart
	-- Hauteurs mesurées en pose de repos, AVANT de retirer le Humanoid.
	local pivot = root.CFrame
	local low, high = math.huge, -math.huge
	for _, item in avatar:GetDescendants() do
		if item:IsA("BasePart") then
			setupPart(item, item == root)
			if item ~= root then
				local half = item.Size / 2
				local cf = pivot:ToObjectSpace(item.CFrame)
				-- demi-hauteur de la boîte orientée, le long de l'axe vertical de la racine
				local extent = math.abs(cf.RightVector.Y) * half.X
					+ math.abs(cf.UpVector.Y) * half.Y
					+ math.abs(cf.LookVector.Y) * half.Z
				low = math.min(low, cf.Position.Y - extent)
				high = math.max(high, cf.Position.Y + extent)
			end
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	root.Transparency = 1
	local humanoid = avatar:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Destroy() -- PNJ déplacé par le code : AnimationController (doc Roblox, « Humanoids »)
	end
	local controller = Instance.new("AnimationController")
	controller.Name = "AnimationController"
	local animator = Instance.new("Animator")
	animator.Parent = controller
	controller.Parent = avatar
	avatar.PrimaryPart = root
	avatar.Name = "Avatar"
	local wrapper = Instance.new("Model")
	wrapper.Name = `Visitor_R15_{appearance}`
	avatar.Parent = wrapper
	-- Skis : hors de la hiérarchie de l'avatar, soudés aux pieds (suivent l'animation), cachés à pied.
	local skis: { BasePart } = {}
	local skiColor = CharacterRigs.SkiColors[(appearance - 1) % #CharacterRigs.SkiColors + 1]
	for _, footName in { "LeftFoot", "RightFoot" } do
		local foot = avatar:FindFirstChild(footName, true)
		if foot and foot:IsA("BasePart") then
			local ski = Instance.new("Part")
			ski.Name = `Ski_{footName}`
			ski.Size = CharacterRigs.SkiSize
			ski.Color = skiColor
			ski.Material = Enum.Material.SmoothPlastic
			ski.Transparency = 1
			setupPart(ski, false)
			local footBottom = foot.Size.Y / 2 + CharacterRigs.SkiSize.Y / 2
			ski.CFrame = foot.CFrame * CFrame.new(0, -footBottom, -0.6)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = foot
			weld.Part1 = ski
			weld.Parent = ski
			ski.Parent = wrapper
			table.insert(skis, ski)
		end
	end
	local head = avatar:FindFirstChild("Head")
	local torso = avatar:FindFirstChild("UpperTorso")
	local rootHeight = if low < math.huge then -low else 3
	return {
		appearance = appearance,
		holder = wrapper,
		avatar = avatar,
		root = root,
		rootHeight = rootHeight,
		top = if high > -math.huge then high + rootHeight else 5.5,
		head = if head and head:IsA("BasePart") then head else nil,
		torso = if torso and torso:IsA("BasePart") then torso else nil,
		skis = skis,
		skisShown = false,
		animator = animator,
		tracks = {},
		current = nil,
		speed = 1,
	}
end

function R15Rig.Place(rig: Rig, ground: CFrame, onSkis: boolean)
	local lift = if onSkis then CharacterRigs.SkiThickness else 0
	rig.root.CFrame = ground * CFrame.new(0, rig.rootHeight + lift, 0)
	if rig.skisShown ~= onSkis then
		rig.skisShown = onSkis
		for _, ski in rig.skis do
			ski.Transparency = if onSkis then 0 else 1
		end
	end
end

local function track(rig: Rig, clip: string): AnimationTrack?
	local loaded = rig.tracks[clip]
	if loaded then
		return loaded
	end
	local animation = animations[clip]
	if animation == nil or not rig.holder:IsDescendantOf(game) then
		return nil
	end
	local ok, made = pcall(function(): AnimationTrack
		return rig.animator:LoadAnimation(animation)
	end)
	if not ok or made == nil then
		available[clip] = nil
		warn(`[R15Rig] clip {clip} illisible : {made}`)
		return nil
	end
	made.Looped = clip ~= "Wave"
	made.Priority = if clip == "Wave" then Enum.AnimationPriority.Action else Enum.AnimationPriority.Core
	rig.tracks[clip] = made
	return made
end

function R15Rig.Play(rig: Rig, clip: R15Rules.ClipKey, speed: number)
	local resolved = R15Rules.Resolve(clip, R15Rig.Available())
	if resolved == nil then
		R15Rig.Freeze(rig)
		return
	end
	local wanted = track(rig, resolved)
	if wanted == nil then
		return
	end
	if rig.current ~= resolved then
		local previous = if rig.current then rig.tracks[rig.current :: string] else nil
		if previous and previous ~= wanted then
			previous:Stop(FADE)
		end
		rig.current = resolved
		wanted:Play(FADE)
		rig.speed = speed
		wanted:AdjustSpeed(speed)
	elseif not wanted.IsPlaying then
		wanted:Play(FADE)
	end
	if math.abs(rig.speed - speed) > 0.02 then
		rig.speed = speed
		wanted:AdjustSpeed(speed)
	end
end

function R15Rig.Freeze(rig: Rig)
	if rig.current == nil then
		return
	end
	for _, loaded in rig.tracks do
		if loaded.IsPlaying then
			loaded:Stop(0)
		end
	end
	rig.current = nil
end

return R15Rig
