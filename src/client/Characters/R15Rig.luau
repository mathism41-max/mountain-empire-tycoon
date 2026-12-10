--!strict
-- R15Rig : personnages Roblox R15 côté client (DEC-115) : copies locales des gabarits du serveur (ReplicatedStorage.<TemplateFolder>), AnimationController + Animator à la place du Humanoid, racine ancrée déplacée par le code, skis hors de la hiérarchie de l'avatar, clips Blender (Config/CharacterRigs.Clips) ou animations par défaut de Roblox, pose figée au loin. Propriétaire : lead-luau-developer.
--
-- Conseils de la doc Roblox suivis (docs/reports/plan-personnages-r15-2026-12-10.md §3) : animations des PNJ jouées
-- sur le CLIENT (Animator créé localement : aucune réplication), AnimationController plutôt qu'un Humanoid pour des PNJ
-- déplacés par le code, réutilisation par pool (aucune création ni destruction pendant la partie : c'est l'appelant
-- qui garde les rigs), animations seulement près de la caméra, aucun changement de taille ni de hiérarchie après la
-- création, pièces attachées (skis) HORS du modèle de l'avatar.
-- Animations : clip Blender non vide de Config/CharacterRigs.Clips, sinon animation R15 par défaut publiée par Roblox
-- (CharacterRigs.DefaultClips : identifiants fixes, les mêmes pour tous les joueurs ; correctif du Play du 2026-12-10,
-- plus de lecture du script Animate du joueur). Sans aucune animation : pose de repos.
-- Les pistes ne se chargent qu'une fois le rig dans le Workspace (Animator:LoadAnimation le demande).
-- Play du 2026-12-10 (têtes blanches en bloc, sans visage) : chaque copie est peinte AVANT sa mise dans le monde
-- (Utilities/R15Paint : couleurs de son apparence pièce par pièce, tête couleur de peau, visage par défaut).
-- Pose figée (au loin) : pistes arrêtées PUIS articulations remises au repos (Motor6D.Transform), sinon le dernier
-- instant d'un clip (bras levé du salut) reste affiché.
-- Test PS5 du créateur (2026-12-10, « des écharpes qui volent en l'air ») : chaque copie passe par
-- Utilities/RigAccessories.Secure AVANT de perdre son Humanoid : poignée de chaque accessoire soudée au corps (ou
-- ressoudée sur son repère), sinon l'accessoire est retiré ; plus aucune poignée libre lâchée à la physique du client.
-- Bilan dans Diagnose (accessoires gardés / ressoudés / retirés).
--
-- API :
--   R15Rig.Count(): number                        -- gabarits prêts (0 : ancien système)
--   R15Rig.Ready(): boolean                       -- réglage "R15" et au moins un gabarit
--   R15Rig.New(appearance): Rig?                  -- copie locale (nil si le gabarit manque)
--   R15Rig.NewNamed(key, paint?): Rig?             -- personnage nommé (Named_<clé>, 2026-12-10), couleurs de la copie
--   R15Rig.HasNamed(key): boolean                  -- gabarit nommé prêt (sinon : ancien modèle du PNJ)
--   R15Rig.RemoveSkis(rig)                         -- PNJ à pied ou assis
--   R15Rig.Adopt(model): Rig?                      -- figurant fixe du serveur (CharacterRigService.NewFigure) :
--                                                     AnimationController + Animator LOCAUX
--   R15Rig.Gesture(rig, clip)                      -- geste ponctuel (Wave) par-dessus le clip courant
--   R15Rig.NewNamedModel(key): Model?              -- même personnage, avatar SEUL (sans skis), pivot aux pieds :
--                                                     scènes qui le posent par PivotTo (PoseRig, AnimationBank)
--   R15Rig.Place(rig, ground: CFrame, onSkis)     -- pivot au sol (LookVector = face), skis montrés sur les skis
--   R15Rig.PlaceSeated(rig, cushion: CFrame)       -- assis : racine au-dessus du coussin (R15Rules.SeatHeight)
--   R15Rig.SetDetail(rig, detailed)               -- au loin : skis et accessoires cachés (figurant simplifié)
--   R15Rig.Diagnose(): Diagnosis                   -- Studio : rigs actifs, pistes jouées, clips non chargés
--   R15Rig.Play(rig, clip, speed)                 -- clip voulu (repli R15Rules.Resolve), vitesse de lecture
--   R15Rig.Freeze(rig)                            -- plus d'animation (au loin, ou rangé)
--   R15Rig.Available(): { [string]: boolean }     -- clips jouables

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared:WaitForChild("Config"):WaitForChild("CharacterRigs"))
local R15Paint = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Paint"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))
local RigAccessories = require(Shared:WaitForChild("Utilities"):WaitForChild("RigAccessories"))

export type Rig = {
	appearance: number,
	holder: Model, -- enveloppe : avatar + skis (ce que l'appelant range ou montre)
	avatar: Model,
	root: BasePart, -- HumanoidRootPart, seule pièce ancrée
	rootHeight: number, -- du sol (dessous des pieds) au centre de la racine, pose de repos
	seatHeight: number, -- assis : du coussin au centre de la racine
	joints: { Motor6D }, -- articulations de l'avatar (remises au repos quand la pose est figée)
	top: number, -- du sol au haut de la tête
	head: BasePart?,
	torso: BasePart?, -- UpperTorso (« veste »)
	skis: { BasePart },
	skisShown: boolean,
	detailed: boolean, -- près de la caméra : skis (et accessoires) montrés ; au loin : figurant simplifié
	accessories: { BasePart }, -- poignées des accessoires (cachées au loin)
	animator: Animator,
	tracks: { [string]: AnimationTrack },
	current: string?,
	speed: number,
}

export type Diagnosis = {
	rigs: number, -- rigs dans le Workspace
	playing: number, -- pistes jouées (Animator:GetPlayingAnimationTracks)
	unloaded: { string }, -- clips dont la piste n'a toujours pas de durée (asset non chargé)
	failed: { string }, -- clips dont LoadAnimation a échoué
	clips: { string }, -- clips jouables
	accessories: RigAccessories.Report, -- depuis le début : poignées gardées soudées, ressoudées, accessoires retirés
}

local FADE = 0.2

local R15Rig = {}

local animations: { [string]: Animation } = {} -- clé de clip -> Animation partagée par tous les rigs
local available: { [string]: boolean } = {}
local failed: { [string]: boolean } = {}
local clipsRead = false
local accessoryTally: RigAccessories.Report = { kept = 0, rewelded = 0, dropped = 0 }
-- Diagnostic seulement (clés faibles : un rig détruit disparaît). `any` : setmetatable perd le type de la table.
local created: { [Rig]: boolean } = setmetatable({}, { __mode = "k" }) :: any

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

-- Identifiants des clips : Blender (Config.Clips) d'abord, sinon défauts R15 de Roblox (Config.DefaultClips). Lu une fois.
local function readClips()
	if clipsRead then
		return
	end
	clipsRead = true
	local defaults = CharacterRigs.DefaultClips :: { [string]: string }
	for clip, id in CharacterRigs.Clips :: { [string]: number } do
		local final = R15Rules.ClipAsset(id) or defaults[clip] or ""
		if final ~= "" then
			local made = Instance.new("Animation")
			made.Name = `R15_{clip}`
			made.AnimationId = final
			animations[clip] = made
			available[clip] = true
		end
	end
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

local function fromTemplate(template: Instance?, appearance: number, wrapperName: string, look: R15Paint.Look?): Rig?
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
	-- Apparence de la Config : celle donnée (personnage nommé), sinon l'attribut Appearance posé par le serveur.
	local index = template:GetAttribute("Appearance")
	local paint: R15Paint.Look? = look
		or (if typeof(index) == "number" then CharacterRigs.Appearances[index] else nil)
		or CharacterRigs.Appearances[appearance]
	if paint then
		pcall(R15Paint.Apply, avatar, paint, CharacterRigs.FaceTexture)
	end
	-- Accessoires soudés au corps AVANT le retrait du Humanoid (plus personne ne les ressoudera ensuite).
	local okSecure, secured = pcall(RigAccessories.Secure, avatar)
	if okSecure then
		accessoryTally.kept += secured.kept
		accessoryTally.rewelded += secured.rewelded
		accessoryTally.dropped += secured.dropped
	else
		warn(`[R15Rig] contrôle des accessoires impossible : {secured}`)
	end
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
	-- Assis : distance racine -> hanche (articulation LeftHip) et épaisseur de la cuisse, mesurées en pose de repos.
	local seatHeight = R15Rules.SeatHeight(0 / 0, 0)
	local hip = avatar:FindFirstChild("LeftHip", true)
	local thigh = avatar:FindFirstChild("LeftUpperLeg")
	if hip and hip:IsA("Motor6D") and hip.Part0 and thigh and thigh:IsA("BasePart") then
		local hipAt = pivot:PointToObjectSpace(((hip.Part0 :: BasePart).CFrame * hip.C0).Position)
		seatHeight = R15Rules.SeatHeight(-hipAt.Y, math.min(thigh.Size.X, thigh.Size.Z))
	end
	local joints: { Motor6D } = {}
	local accessories: { BasePart } = {}
	for _, item in avatar:GetDescendants() do
		if item:IsA("Motor6D") then
			table.insert(joints, item)
		elseif item:IsA("BasePart") and item.Parent and item.Parent:IsA("Accessory") then
			table.insert(accessories, item)
		end
	end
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
	wrapper.Name = wrapperName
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
	local rig: Rig = {
		appearance = appearance,
		holder = wrapper,
		avatar = avatar,
		root = root,
		rootHeight = rootHeight,
		seatHeight = seatHeight,
		joints = joints,
		top = if high > -math.huge then high + rootHeight else 5.5,
		head = if head and head:IsA("BasePart") then head else nil,
		torso = if torso and torso:IsA("BasePart") then torso else nil,
		skis = skis,
		skisShown = false,
		detailed = true,
		accessories = accessories,
		animator = animator,
		tracks = {},
		current = nil,
		speed = 1,
	}
	created[rig] = true
	return rig
end

function R15Rig.New(appearance: number): Rig?
	local holder = templates()
	return fromTemplate(
		if holder then holder:FindFirstChild(`R15_{appearance}`) else nil,
		appearance,
		`Visitor_R15_{appearance}`
	)
end

-- Personnage nommé d'une cinématique (Config/CharacterRigs.Named, gabarit Named_<clé>) ; nil si le gabarit manque
-- (serveur pas encore prêt, ou rendu impossible) : la scène garde alors son remplaçant.
-- `paint` (2026-12-10) : couleurs de cette copie (veste des élèves, du personnel) ; nil : celles de la Config.
function R15Rig.NewNamed(key: string, paint: R15Paint.Look?): Rig?
	local holder = templates()
	return fromTemplate(
		if holder then holder:FindFirstChild(`Named_{key}`) else nil,
		1,
		`Named_R15_{key}`,
		paint or CharacterRigs.Named[key]
	)
end

-- Gabarit nommé prêt (répliqué) ? Les PNJ gardent leur ancien modèle tant qu'il ne l'est pas.
function R15Rig.HasNamed(key: string): boolean
	local holder = templates()
	local template = if holder then holder:FindFirstChild(`Named_{key}`) else nil
	return template ~= nil and template:IsA("Model")
end

-- PNJ à pied ou assis sans skis (Lina, inspecteur, école à pied) : skis retirés de l'enveloppe.
function R15Rig.RemoveSkis(rig: Rig)
	for _, ski in rig.skis do
		ski:Destroy()
	end
	table.clear(rig.skis)
	rig.skisShown = false
end

-- Figurant fixe posé par le SERVEUR (Services/CharacterRigService.NewFigure : sans Humanoid ni Animator) : rig local
-- autour du modèle répliqué, avec un AnimationController + Animator LOCAUX (rien n'est répliqué). nil : pas de racine.
function R15Rig.Adopt(model: Model): Rig?
	local rootFound = model:FindFirstChild("HumanoidRootPart")
	if rootFound == nil or not rootFound:IsA("BasePart") then
		return nil
	end
	local root = rootFound :: BasePart
	local controller = model:FindFirstChild("MET_LocalAnim")
	if controller == nil or not controller:IsA("AnimationController") then
		local made = Instance.new("AnimationController")
		made.Name = "MET_LocalAnim"
		Instance.new("Animator").Parent = made
		made.Parent = model
		controller = made
	end
	local animator = (controller :: Instance):FindFirstChildOfClass("Animator")
	if animator == nil then
		return nil
	end
	local joints: { Motor6D } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") then
			table.insert(joints, item)
		end
	end
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso")
	local rootHeight = -root.PivotOffset.Position.Y
	local rig: Rig = {
		appearance = 1,
		holder = model,
		avatar = model,
		root = root,
		rootHeight = rootHeight,
		seatHeight = R15Rules.SeatHeight(0 / 0, 0),
		joints = joints,
		top = rootHeight + 2.5,
		head = if head and head:IsA("BasePart") then head else nil,
		torso = if torso and torso:IsA("BasePart") then torso else nil,
		skis = {},
		skisShown = false,
		detailed = true,
		accessories = {},
		animator = animator,
		tracks = {},
		current = nil,
		speed = 1,
	}
	created[rig] = true
	return rig
end

-- Personnage nommé seul (sans enveloppe ni skis), pivot aux pieds (racine.PivotOffset), face = LookVector : posé par
-- Model:PivotTo comme les rigs de l'Art (PoseRig, AnimationBank). L'appelant le range et le détruit (Props.ClearAll).
function R15Rig.NewNamedModel(key: string): Model?
	local rig = R15Rig.NewNamed(key)
	if rig == nil then
		return nil
	end
	created[rig] = nil
	for _, ski in rig.skis do
		ski:Destroy()
	end
	local avatar = rig.avatar
	avatar.Parent = nil
	rig.holder:Destroy()
	avatar.Name = `Named_R15_{key}`
	rig.root.PivotOffset = CFrame.new(0, -rig.rootHeight, 0)
	return avatar
end

local function showSkis(rig: Rig, shown: boolean)
	if rig.skisShown ~= shown then
		rig.skisShown = shown
		for _, ski in rig.skis do
			ski.Transparency = if shown then 0 else 1
		end
	end
end

function R15Rig.Place(rig: Rig, ground: CFrame, onSkis: boolean)
	local lift = if onSkis then CharacterRigs.SkiThickness else 0
	rig.root.CFrame = ground * CFrame.new(0, rig.rootHeight + lift, 0)
	showSkis(rig, onSkis and rig.detailed)
end

-- Figurant lointain simplifié (R15Rules.Detail) : skis et accessoires cachés ; changé seulement au passage du seuil.
function R15Rig.SetDetail(rig: Rig, detailed: boolean)
	if rig.detailed == detailed then
		return
	end
	rig.detailed = detailed
	for _, handle in rig.accessories do
		handle.LocalTransparencyModifier = if detailed then 0 else 1
	end
	if not detailed then
		showSkis(rig, false)
	end
end

function R15Rig.PlaceSeated(rig: Rig, cushion: CFrame)
	rig.root.CFrame = cushion * CFrame.new(0, rig.seatHeight, 0)
	showSkis(rig, rig.detailed)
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
		failed[clip] = true
		warn(`[R15Rig] clip {clip} illisible : {made}`)
		return nil
	end
	made.Looped = clip ~= "Wave"
	made.Priority = if clip == "Wave"
		then Enum.AnimationPriority.Action
		elseif clip == "Run" then Enum.AnimationPriority.Movement -- Run_R15 (Art) : Movement
		else Enum.AnimationPriority.Core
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

-- Geste ponctuel (Wave : piste non bouclée, priorité Action) joué PAR-DESSUS le clip courant (marche), sans le
-- remplacer ; rien s'il joue déjà ou s'il n'existe pas.
function R15Rig.Gesture(rig: Rig, clip: R15Rules.ClipKey)
	local available = R15Rig.Available()
	if not available[clip] then
		return
	end
	local wanted = track(rig, clip)
	if wanted and not wanted.IsPlaying then
		wanted:Play(FADE)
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
	-- Pose de repos : l'Animator n'écrit plus rien une fois toutes les pistes arrêtées.
	for _, joint in rig.joints do
		joint.Transform = CFrame.identity
	end
end

local function sorted(set: { [string]: boolean }): { string }
	local out: { string } = {}
	for key in set do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

function R15Rig.Diagnose(): Diagnosis
	local rigs, playing = 0, 0
	local unloaded: { [string]: boolean } = {}
	for rig in created do
		if rig.holder:IsDescendantOf(workspace) then
			rigs += 1
			playing += #rig.animator:GetPlayingAnimationTracks()
			for clip, loaded in rig.tracks do
				if loaded.Length <= 0 then
					unloaded[clip] = true
				end
			end
		end
	end
	return {
		rigs = rigs,
		playing = playing,
		unloaded = sorted(unloaded),
		failed = sorted(failed),
		clips = sorted(available),
		accessories = table.clone(accessoryTally),
	}
end

return R15Rig
