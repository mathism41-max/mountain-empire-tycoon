--!strict
-- KidPassController : de temps en temps (rarement), un enfant court vers le joueur, s'arrête à 4 studs et lui montre fièrement son forfait ; le joueur peut le regarder de près (« Voir son forfait ») ; puis l'enfant repart en courant et disparaît (monde vivant 2, 2026-12-10, approuvé par le créateur ; DEC-103). Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Drapeau Config/Features.KidPass ; valeurs Config/KidPass ; règles pures Utilities/KidPassRules (cadence, exclusions,
--   approche ; tests/unit/LivingWorld2.spec) ; contrat de la vue : Types/KidPass ; vue minimale : UI/KidPassView (à
--   reprendre par ui-ux).
-- - RARE (consigne du créateur : « il ne faudra pas que l'enfant soit là tout le temps ») : 1re apparition entre 10 et
--   15 min de SESSION après l'arrivée (jamais dans les 10 premières minutes du joueur : la session ne dépasse jamais le
--   temps de jeu cumulé), puis au plus une fois toutes les 10 à 15 min. Jamais pendant une cinématique, l'arène, la
--   construction, un menu ou une fenêtre, une remontée, la dameuse, la motoneige, une inspection, une aide ou une
--   réparation jouée ; seulement dans la vallée du joueur, joueur à l'arrêt depuis StillSeconds. Une de ces conditions
--   pendant la scène : l'enfant s'efface aussitôt (AbortFadeSeconds).
-- - Tout est LOCAL : copie R15 du gabarit nommé « Child » (échelle 0,75, Services/CharacterRigService) peinte aux
--   couleurs KidPass (fiche §3.1 : veste orange, pantalon bleu nuit ; aucun gabarit serveur de plus), forfait
--   MET_Prop_SkiPass_A (ScaleTo 0,75, soudé à RightHand selon l'attribut HandOffset × 0,75), dans Workspace.MET_KidPass.
--   Aucune Remote, rien de sauvegardé ; les données de la vue (prénom, station, date) sont locales.
-- - Course : Kid_RunEager (Config/KidPass.Clips, 0 = pas publié) à vitesse réglée pour 3,7 studs/s ; repli : Run du jeu
--   ralenti (R15Rig). Montre : Kid_ShowPass, pose tenue à 2,45 s ; repli : bras levé par le code (RightShoulder,
--   RightElbow). « Réduire les mouvements » : marche (Walk), ShowPass posé directement, aucun rebond.
-- - Invite : UI/WorldPrompt (propriétaire « KidPass »), contexte d'entrée KidPass (Carré / E, Sink, priorité 1 520)
--   allumé SEULEMENT si aucune invite d'Interact, de vestige ni d'inspection n'est active (une seule invite à l'écran).
-- - Petits appuis : crissement (toc feutré déjà dans le projet, très bas) et poudre de neige au niveau « Full ».
-- - Budget : rien par image hors de la scène (une mesure par seconde) ; un rayon par image pendant la scène (≈ 20 s).
--
-- Commande Studio (attribut `Command` de CE ModuleScript, vue Client ; ignorée hors Studio) :
--   "Spawn" : apparition tout de suite (cadence, 10 minutes et arrêt ignorés ; les exclusions restent) ;
--   "Leave" : il repart ; "Dump" : état imprimé.
-- Diagnostic : attributs `KidState`, `KidBlock` (raison du dernier refus), `KidNextIn` (s avant la prochaine).

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local CharacterRigs = require(Config:WaitForChild("CharacterRigs"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Features = require(Config:WaitForChild("Features"))
local KidPass = require(Config:WaitForChild("KidPass"))
local KidPassRules = require(Utilities:WaitForChild("KidPassRules"))
local KidPassTypes = require(Types:WaitForChild("KidPass"))
local ValleyTemplate = require(Config:WaitForChild("ValleyTemplate"))
local World = require(Config:WaitForChild("World"))

local Client = script.Parent.Parent
local R15Rig = require(Client:WaitForChild("Characters"):WaitForChild("R15Rig"))
local UI = Client:WaitForChild("UI")
local Feedback = require(UI:WaitForChild("Feedback"))
local KidPassView = require(UI:WaitForChild("KidPassView"))
local RefonteKit = require(UI:WaitForChild("RefonteKit"))
local WorldPrompt = require(UI:WaitForChild("WorldPrompt"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local ChairRideController = require(script.Parent:WaitForChild("ChairRideController"))
local ChestArenaController = require(script.Parent:WaitForChild("ChestArenaController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local HeritageBoltController = require(script.Parent:WaitForChild("HeritageBoltController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))
local SnowmobileController = require(script.Parent:WaitForChild("SnowmobileController"))
local SpotlightController = require(script.Parent:WaitForChild("SpotlightController"))
local StartKitController = require(script.Parent:WaitForChild("StartKitController"))

local CFG = KidPass
local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local IS_STUDIO = RunService:IsStudio()
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local OWNER = "KidPass"
local CHECK_SECONDS = 1
local DEFAULT_HAND = CFrame.new(0, -0.02, 0) * CFrame.Angles(math.pi, 0, 0) -- fiche §3.2

type Phase = "Idle" | "Approach" | "Show" | "Leave" | "Abort"

type Scene = {
	rig: R15Rig.Rig,
	parts: { BasePart },
	data: KidPassTypes.PassData,
	position: Vector3, -- pieds (sol)
	facing: Vector3, -- regard à plat (unitaire)
	speed: number, -- studs/s au sol
	runTrack: AnimationTrack?,
	showTrack: AnimationTrack?,
	phaseAt: number,
	bornAt: number,
	travelled: number,
	alpha: number,
	armBlend: number,
	leaveDir: Vector3,
	prompted: boolean,
	viewed: boolean,
	viewClosedAt: number?,
	viewOpenedAt: number?,
	held: boolean,
}

local KidPassController = {}

local player = Players.LocalPlayer
local folder: Folder? = nil
local passTemplate: Model? = nil
local animations: { [string]: Animation } = {}
local loaded: { [string]: boolean } = {}
local phase: Phase = "Idle"
local scene: Scene? = nil
local sessionStart: number? = nil
local nextAt = math.huge
local stillSince = os.clock()
local checkAt = 0
local forced = false
local promptShown = false
local fxAttachment: Attachment? = nil
local fxEmitter: ParticleEmitter? = nil
local fxSound: Sound? = nil
local rng = Random.new()
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true

local function setDiag(name: string, value: any)
	if script:GetAttribute(name) ~= value then
		script:SetAttribute(name, value)
	end
end

local function setPhase(value: Phase)
	phase = value
	setDiag("KidState", value)
	local s = scene
	if s then
		s.phaseAt = os.clock()
	end
end

-- ===== Lecture de l'état du jeu =====

local function flag(fn: () -> boolean): boolean
	local ok, value = pcall(fn)
	return ok and value == true
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function inOwnValley(root: BasePart?): boolean
	local index = player:GetAttribute(ATTR.ValleyIndex)
	if root == nil or typeof(index) ~= "number" or index <= 0 then
		return false
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	local origin = if model then model:GetAttribute(VATTR.OriginCFrame) else nil
	if typeof(origin) ~= "CFrame" then
		return false
	end
	local p = origin:PointToObjectSpace(root.Position) / World.StudsPerMeter
	return KidPassRules.InValley(
		Vector2.new(p.X, p.Z),
		ValleyTemplate.BoundsMin,
		ValleyTemplate.BoundsMax,
		ValleyTemplate.Village.AreaMin.Y
	)
end

local function context(now: number, root: BasePart?): KidPassRules.Context
	return {
		enabled = Features.KidPass,
		arrivalDone = flag(CinematicController.IsArrivalDone),
		sessionSeconds = if sessionStart then now - sessionStart else 0,
		now = now,
		nextAt = nextAt,
		cinematic = flag(CinematicController.IsPlaying),
		arena = flag(ChestArenaController.IsPlaying),
		building = flag(BuildController.IsBuilding) or flag(GuidedBuildController.IsOpen),
		menu = flag(MenuController.IsOpen) or flag(function(): boolean
			return RefonteKit.OpenCount() > 0
		end),
		riding = flag(ChairRideController.IsRiding) or flag(GroomerController.IsDriving) or flag(
			SnowmobileController.IsRiding
		),
		busy = flag(StartKitController.IsInspecting) or flag(SpotlightController.IsShowing) or not flag(
			HeritageBoltController.IsFree
		),
		inOwnValley = inOwnValley(root),
		stillSeconds = now - stillSince,
		forced = forced,
	}
end

-- ===== Sol =====

local function refreshFilter()
	local list: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	if folder then
		table.insert(list, folder)
	end
	groundParams.FilterDescendantsInstances = list
end

local function ground(at: Vector3, above: number, depth: number): RaycastResult?
	return Workspace:Raycast(at + Vector3.new(0, above, 0), Vector3.new(0, -(above + depth), 0), groundParams)
end

-- ===== Effets =====

local function buildFx(parent: Instance)
	local holder = Instance.new("Part")
	holder.Name = "Fx"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.2
	holder.CFrame = CFrame.new(0, -10000, 0)
	holder.Parent = parent
	local attachment = Instance.new("Attachment")
	attachment.Parent = holder
	local puff = Instance.new("ParticleEmitter")
	puff.Texture = SMOKE
	puff.Rate = 0
	puff.Lifetime = NumberRange.new(0.35, 0.6)
	puff.Speed = NumberRange.new(1, 2.5)
	puff.SpreadAngle = Vector2.new(70, 70)
	puff.Acceleration = Vector3.new(0, -5, 0)
	puff.Drag = 2
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.6) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	puff.Color = ColorSequence.new(Color3.fromHex("F4F7FB"))
	puff.LightInfluence = 1
	puff.Parent = attachment
	local sound = Instance.new("Sound")
	sound.Name = "Step"
	sound.SoundId = CFG.SoundId
	sound.Volume = CFG.SoundVolume
	sound.PlaybackSpeed = CFG.SoundPitch
	sound.RollOffMaxDistance = CFG.SoundRollOff
	sound.RollOffMinDistance = 4
	sound.Parent = attachment
	fxAttachment = attachment
	fxEmitter = puff
	fxSound = sound
end

local function footstep(at: Vector3)
	local attachment = fxAttachment
	if attachment == nil then
		return
	end
	attachment.WorldPosition = at + Vector3.new(0, 0.1, 0)
	local puff = fxEmitter
	if puff and SnowLifeController.GetLevel() == "Full" then
		puff:Emit(CFG.PuffFull)
	end
	local sound = fxSound
	if sound and CFG.SoundId ~= "" then
		local ok, settings = pcall(Feedback.GetSettings)
		if ok and settings.sounds then
			if sound.SoundGroup == nil then
				local group = SoundService:FindFirstChild("MET_Effects")
				if group and group:IsA("SoundGroup") then
					sound.SoundGroup = group
				end
			end
			sound.PlaybackSpeed = CFG.SoundPitch * (0.92 + rng:NextNumber() * 0.16)
			sound:Play()
		end
	end
end

-- ===== Animations de l'Art (0 = pas publiées) =====

local function prepareClips()
	local list: { Instance } = {}
	for name, id in CFG.Clips :: { [string]: number } do
		if id > 0 then
			local animation = Instance.new("Animation")
			animation.Name = `Kid_{name}`
			animation.AnimationId = `rbxassetid://{id}`
			animations[name] = animation
			table.insert(list, animation)
		end
	end
	if #list == 0 then
		return
	end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(list, function(contentId: string, status: Enum.AssetFetchStatus)
				for name, animation in animations do
					if animation.AnimationId == contentId and status == Enum.AssetFetchStatus.Success then
						loaded[name] = true
					end
				end
			end)
		end)
		if not ok then
			warn(`[KidPass] préchargement des animations : {err}`)
		end
	end)
end

local function loadClip(
	rig: R15Rig.Rig,
	name: string,
	looped: boolean,
	priority: Enum.AnimationPriority
): AnimationTrack?
	local animation = animations[name]
	if animation == nil or not loaded[name] then
		return nil
	end
	local ok, track = pcall(function(): AnimationTrack
		return rig.animator:LoadAnimation(animation)
	end)
	if not ok or track == nil then
		return nil
	end
	track.Looped = looped
	track.Priority = priority
	return track
end

-- ===== Forfait =====

local function handOffset(model: Model): CFrame
	local value = model:GetAttribute("HandOffset")
	if typeof(value) ~= "CFrame" then
		for _, d in model:GetDescendants() do
			local found = d:GetAttribute("HandOffset")
			if typeof(found) == "CFrame" then
				value = found
				break
			end
		end
	end
	return if typeof(value) == "CFrame" then value else DEFAULT_HAND
end

local function attachPass(rig: R15Rig.Rig, data: KidPassTypes.PassData): { BasePart }
	local template = passTemplate
	local hand = rig.avatar:FindFirstChild("RightHand", true)
	if template == nil or hand == nil or not hand:IsA("BasePart") then
		return {}
	end
	local ok, pass = pcall(function(): Model
		return template:Clone()
	end)
	if not ok or pass == nil then
		return {}
	end
	local offset = KidPassRules.ScaledOffset(handOffset(template), CFG.RigScale)
	pcall(function()
		pass:ScaleTo(CFG.RigScale)
	end)
	pass:PivotTo((hand :: BasePart).CFrame * offset)
	local parts: { BasePart } = {}
	for _, d in pass:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = hand :: BasePart
			weld.Part1 = d
			weld.Parent = d
			table.insert(parts, d)
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	local gui = pass:FindFirstChild("PassGui", true)
	if gui then
		local texts = KidPassView.CardTexts(data)
		local title = gui:FindFirstChild("Title", true)
		local sub = gui:FindFirstChild("Sub", true)
		if title and title:IsA("TextLabel") then
			title.Text = texts.title
		end
		if sub and sub:IsA("TextLabel") then
			sub.Text = texts.sub
		end
	end
	pass.Parent = rig.holder
	return parts
end

-- ===== Mise en scène =====

local function setAlpha(s: Scene, alpha: number)
	local a = math.clamp(alpha, 0, 1)
	if a == s.alpha then
		return
	end
	s.alpha = a
	for _, part in s.parts do
		part.LocalTransparencyModifier = a
	end
end

local function joint(s: Scene, name: string): Motor6D?
	local found = s.rig.avatar:FindFirstChild(name, true)
	return if found and found:IsA("Motor6D") then found else nil
end

local function writeArm(s: Scene, blend: number)
	local shoulder, elbow = joint(s, "RightShoulder"), joint(s, "RightElbow")
	if shoulder then
		shoulder.Transform = CFrame.Angles(math.rad(CFG.FallbackShoulder * blend), 0, 0)
	end
	if elbow then
		elbow.Transform = CFrame.Angles(math.rad(CFG.FallbackElbow * blend), 0, 0)
	end
end

local function place(s: Scene)
	s.rig.root.CFrame = CFrame.lookAt(s.position, s.position + s.facing) * CFrame.new(0, s.rig.rootHeight, 0)
end

local function startRun(s: Scene)
	local showTrack = s.showTrack
	if showTrack and showTrack.IsPlaying then
		showTrack:Stop(0.2)
	end
	if SnowLifeController.IsReducedMotion() then
		R15Rig.Play(s.rig, "Walk", 1)
		s.speed = CharacterRigs.WalkClipSpeed * CFG.LegScale
		return
	end
	local run = s.runTrack
	if run and run.Length > 0 then
		R15Rig.Freeze(s.rig)
		run:Play(0.2)
		run:AdjustSpeed(KidPassRules.ClipSpeed(CFG.RunSpeed, CFG.RunEagerClipSpeed, CFG.LegScale))
	else
		R15Rig.Play(s.rig, "Run", KidPassRules.ClipSpeed(CFG.RunSpeed, CharacterRigs.RunClipSpeed, CFG.LegScale))
	end
	s.speed = CFG.RunSpeed
end

local function startShow(s: Scene)
	local run = s.runTrack
	if run and run.IsPlaying then
		run:Stop(0.2)
	end
	local show = s.showTrack
	local reduced = SnowLifeController.IsReducedMotion()
	if show and show.Length > 0 then
		R15Rig.Freeze(s.rig)
		if reduced then
			show:Play(CFG.ReducedFadeSeconds)
			show.TimePosition = math.min(CFG.ShowHoldAt, show.Length - 1 / 60)
			show:AdjustSpeed(0)
			s.held = true
		else
			show:Play(CFG.ShowFadeSeconds)
			show:AdjustSpeed(1)
			s.held = false
		end
	else
		R15Rig.Play(s.rig, "Idle", 1)
		s.armBlend = 0
	end
	pcall(Feedback.PlayTone, "Gift", 0.35, 1.15) -- grelots : il est fier de son forfait
end

local function hidePrompt()
	if promptShown then
		promptShown = false
		WorldPrompt.Set(OWNER, nil)
	end
	if not KidPassView.IsOpen() then
		InputController.SetContext(OWNER, false)
	end
end

local function finish()
	local s = scene
	scene = nil
	hidePrompt()
	KidPassView.Hide()
	InputController.SetContext(OWNER, false)
	if s then
		s.rig.holder:Destroy()
		nextAt = KidPassRules.NextAt(s.bornAt, rng:NextNumber())
	end
	setPhase("Idle")
end

local function leave(s: Scene, root: BasePart?)
	hidePrompt()
	KidPassView.Hide()
	local away = if root then s.position - root.Position else -s.facing
	local flat = Vector3.new(away.X, 0, away.Z)
	s.leaveDir = if flat.Magnitude > 1e-3 then flat.Unit else -s.facing
	-- Remet le bras du repli au repos.
	writeArm(s, 0)
	startRun(s)
	setPhase("Leave")
end

local function abort(s: Scene)
	hidePrompt()
	KidPassView.Hide()
	setPhase("Abort")
end

local function onClose()
	local s = scene
	if s then
		s.viewClosedAt = os.clock()
	end
	if not promptShown then
		InputController.SetContext(OWNER, false)
	end
end

local function inspect()
	local s = scene
	if KidPassView.IsOpen() then
		KidPassView.Hide()
		return
	end
	if s == nil or phase ~= "Show" or not s.prompted then
		return
	end
	s.viewed = true
	s.viewOpenedAt = os.clock()
	s.viewClosedAt = nil
	if promptShown then
		promptShown = false
		WorldPrompt.Set(OWNER, nil)
	end
	InputController.SetContext(OWNER, true) -- 2e appui : ferme la vue
	KidPassView.Show(s.data, onClose)
end

-- Invite proposée seulement si aucune autre invite Carré / E n'est active (une seule invite à l'écran).
local function syncPrompt(s: Scene)
	if KidPassView.IsOpen() then
		return
	end
	local other = InputController.IsContextEnabled("Interact")
		or InputController.IsContextEnabled("Heritage")
		or InputController.IsContextEnabled("Inspect")
	local want = s.prompted and not s.viewed and not other -- forfait déjà vu : plus d'invite, il repart
	if want and not promptShown then
		promptShown = true
		local base = s.position
		WorldPrompt.Set(OWNER, {
			id = OWNER,
			anchor = WorldPrompt.AnchorAbove(s.rig.avatar, base),
			verb = KidPassView.PromptVerb(),
			title = s.data.kidName,
			ready = true,
			onPress = inspect,
		})
		InputController.SetContext(OWNER, true)
	elseif not want and promptShown then
		hidePrompt()
	end
end

-- Point d'apparition visible, sur un sol praticable, ligne dégagée jusqu'au joueur.
local function findSpawn(root: BasePart): (Vector3?, Vector3?)
	local camera = Workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
	local look2 = Vector2.new(look.X, look.Z)
	local player2 = Vector2.new(root.Position.X, root.Position.Z)
	refreshFilter()
	for try = 1, CFG.SpawnTries do
		local angle = KidPassRules.SpawnAngle(try, rng:NextNumber())
		local distance = CFG.SpawnMinStuds + rng:NextNumber() * (CFG.SpawnMaxStuds - CFG.SpawnMinStuds)
		local p = KidPassRules.SpawnPoint(player2, look2, angle, distance)
		local hit = ground(Vector3.new(p.X, root.Position.Y, p.Y), 40, 80)
		if hit and hit.Material ~= Enum.Material.Water then
			local slope = math.deg(math.acos(math.clamp(hit.Normal.Y, -1, 1)))
			if slope <= CFG.MaxSlopeDegrees then
				local from = hit.Position + Vector3.new(0, 2.5, 0)
				local to = root.Position
				local block = Workspace:Raycast(from, to - from, groundParams)
				if block == nil or (block.Position - to).Magnitude < 2 then
					local toPlayer = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
					return hit.Position, if toPlayer.Magnitude > 1e-3 then toPlayer.Unit else Vector3.new(0, 0, -1)
				end
			end
		end
	end
	return nil, nil
end

local function spawnKid(now: number, root: BasePart): string?
	local parent = folder
	if parent == nil then
		return "NoFolder"
	end
	local at, facing = findSpawn(root)
	if at == nil or facing == nil then
		return "NoSpot"
	end
	local rig = R15Rig.NewNamed(CFG.Template, CFG.Look)
	if rig == nil then
		return "NoTemplate"
	end
	R15Rig.RemoveSkis(rig)
	local date = os.date("*t") :: any -- table de date (champs day, month, year)
	local data = KidPassRules.PassData(
		KidPassRules.PickName(CFG.Names, rng:NextNumber()),
		player.DisplayName,
		{ day = date.day, month = date.month, year = date.year }
	)
	local s: Scene = {
		rig = rig,
		parts = {},
		data = data,
		position = at,
		facing = facing,
		speed = CFG.RunSpeed,
		runTrack = nil,
		showTrack = nil,
		phaseAt = now,
		bornAt = now,
		travelled = 0,
		alpha = 0,
		armBlend = 0,
		leaveDir = -facing,
		prompted = false,
		viewed = false,
		viewClosedAt = nil,
		viewOpenedAt = nil,
		held = false,
	}
	place(s)
	attachPass(rig, data)
	for _, d in rig.holder:GetDescendants() do
		if d:IsA("BasePart") and d ~= rig.root then
			table.insert(s.parts, d)
		end
	end
	setAlpha(s, 1)
	rig.holder.Parent = parent
	s.runTrack = loadClip(rig, "RunEager", true, Enum.AnimationPriority.Movement)
	s.showTrack = loadClip(rig, "ShowPass", false, Enum.AnimationPriority.Action)
	scene = s
	setPhase("Approach")
	startRun(s)
	return nil
end

-- ===== Par image (seulement pendant la scène) =====

local function stepScene(s: Scene, dt: number, now: number, root: BasePart?)
	local elapsed = now - s.phaseAt
	local ctx = context(now, root)
	if phase ~= "Abort" and KidPassRules.AbortReason(ctx) then
		abort(s)
		return
	end
	local rootPos = if root then root.Position else nil
	local flatDistance = if rootPos
		then Vector2.new(rootPos.X - s.position.X, rootPos.Z - s.position.Z).Magnitude
		else math.huge
	if phase == "Approach" then
		setAlpha(s, 1 - math.clamp((now - s.bornAt) / CFG.FadeSeconds, 0, 1))
		if rootPos == nil or flatDistance > CFG.GiveUpStuds or elapsed > CFG.ApproachMaxSeconds then
			leave(s, root)
			return
		end
		local before = Vector2.new(s.position.X, s.position.Z)
		local result = KidPassRules.Step(before, Vector2.new(rootPos.X, rootPos.Z), s.speed, dt)
		local moved = (result.position - before).Magnitude
		local hit = ground(Vector3.new(result.position.X, s.position.Y, result.position.Y), 6, 20)
		local y = if hit then hit.Position.Y else s.position.Y
		s.position = Vector3.new(result.position.X, y, result.position.Y)
		local toPlayer = Vector3.new(rootPos.X - s.position.X, 0, rootPos.Z - s.position.Z)
		if toPlayer.Magnitude > 1e-3 then
			s.facing = toPlayer.Unit
		end
		place(s)
		s.travelled += moved
		if s.travelled >= CFG.StepStuds then
			s.travelled -= CFG.StepStuds
			footstep(s.position)
		end
		if result.arrived then
			startShow(s)
			setPhase("Show")
		end
	elseif phase == "Show" then
		if rootPos then
			local toPlayer = Vector3.new(rootPos.X - s.position.X, 0, rootPos.Z - s.position.Z)
			if toPlayer.Magnitude > 1e-3 then
				local turned = s.facing:Lerp(toPlayer.Unit, math.min(1, dt * 6))
				s.facing = if turned.Magnitude > 1e-3 then turned.Unit else toPlayer.Unit
				place(s)
			end
		end
		local show = s.showTrack
		if show and show.Length > 0 then
			if not s.held and show.TimePosition >= CFG.ShowHoldAt then
				show.TimePosition = math.min(CFG.ShowHoldAt, show.Length - 1 / 60)
				show:AdjustSpeed(0)
				s.held = true
			end
		else
			local rate = if SnowLifeController.IsReducedMotion() then 1 / CFG.ReducedFadeSeconds else 2.5
			s.armBlend = math.min(1, s.armBlend + dt * rate)
			writeArm(s, s.armBlend)
		end
		if not s.prompted and elapsed >= CFG.PromptAfterSeconds then
			s.prompted = true
		end
		syncPrompt(s)
		local openedAt = s.viewOpenedAt
		if KidPassView.IsOpen() and openedAt and now - openedAt >= CFG.ViewMaxSeconds then
			KidPassView.Hide()
		end
		local closedAt = s.viewClosedAt
		local done = if s.viewed
			then (closedAt ~= nil and now - closedAt >= CFG.AfterViewSeconds)
			else elapsed >= CFG.ShowSeconds
		if done or flatDistance > CFG.GiveUpStuds then
			leave(s, root)
		end
	elseif phase == "Leave" then
		local x, z = s.position.X + s.leaveDir.X * s.speed * dt, s.position.Z + s.leaveDir.Z * s.speed * dt
		local hit = ground(Vector3.new(x, s.position.Y, z), 6, 20)
		s.position = Vector3.new(x, if hit then hit.Position.Y else s.position.Y, z)
		s.facing = s.facing:Lerp(s.leaveDir, math.min(1, dt * 8))
		if s.facing.Magnitude < 1e-3 then
			s.facing = s.leaveDir
		else
			s.facing = s.facing.Unit
		end
		place(s)
		s.travelled += s.speed * dt
		if s.travelled >= CFG.StepStuds then
			s.travelled -= CFG.StepStuds
			footstep(s.position)
		end
		local left = CFG.LeaveSeconds - elapsed
		if left <= CFG.FadeSeconds then
			setAlpha(s, 1 - math.clamp(left / CFG.FadeSeconds, 0, 1))
		end
		if left <= 0 then
			finish()
		end
	elseif phase == "Abort" then
		setAlpha(s, math.max(s.alpha, math.clamp(elapsed / CFG.AbortFadeSeconds, 0, 1)))
		if elapsed >= CFG.AbortFadeSeconds then
			finish()
		end
	end
end

local function heartbeat(dt: number)
	local now = os.clock()
	local root = rootPart()
	-- Arrêt du joueur (vitesse à plat) : mesuré à chaque image, sans calcul lourd.
	if root then
		local v = root.AssemblyLinearVelocity
		if Vector2.new(v.X, v.Z).Magnitude > CFG.StillSpeed then
			stillSince = now
		end
	else
		stillSince = now
	end
	if sessionStart == nil and flag(CinematicController.IsArrivalDone) then
		sessionStart = now
		nextAt = KidPassRules.FirstAt(now, rng:NextNumber())
	end
	local s = scene
	if s then
		stepScene(s, dt, now, root)
		return
	end
	if now < checkAt then
		return
	end
	checkAt = now + CHECK_SECONDS
	setDiag("KidNextIn", if nextAt < math.huge then math.max(0, math.floor(nextAt - now)) else -1)
	local reason = KidPassRules.BlockReason(context(now, root))
	if reason == nil and root then
		reason = spawnKid(now, root)
		if reason then
			nextAt = math.max(nextAt, now + CFG.RetrySeconds)
		end
	end
	forced = forced and reason ~= nil and reason ~= "NoSpot" and reason ~= "NoTemplate"
	setDiag("KidBlock", reason or "")
end

-- ===== Commande Studio =====

local function onCommand()
	local command = script:GetAttribute("Command")
	if command == nil then
		return
	end
	script:SetAttribute("Command", nil)
	if not IS_STUDIO then
		return
	end
	if command == "Spawn" then
		if scene then
			print("[KidPass] déjà en scène")
			return
		end
		forced = true
		checkAt = 0
		local reason = KidPassRules.BlockReason(context(os.clock(), rootPart()))
		print(`[KidPass] apparition demandée (Studio) : {reason or "OK"}`)
	elseif command == "Leave" then
		local s = scene
		if s and (phase == "Approach" or phase == "Show") then
			leave(s, rootPart())
		end
	elseif command == "Dump" then
		local now = os.clock()
		local ctx = context(now, rootPart())
		print(
			`[KidPass] drapeau {Features.KidPass} ; phase {phase} ; session {math.floor(ctx.sessionSeconds)} s ;`
				.. ` prochaine dans {if nextAt < math.huge then math.floor(nextAt - now) else -1} s ;`
				.. ` refus {KidPassRules.BlockReason(ctx) or "aucun"} ; RunEager {loaded.RunEager == true} ;`
				.. ` ShowPass {loaded.ShowPass == true} ; gabarit {R15Rig.HasNamed(CFG.Template)}`
		)
	else
		warn(`[KidPass] commande inconnue : {tostring(command)} (Spawn, Leave, Dump)`)
	end
end

-- ===== Cycle de vie =====

function KidPassController.Init() end

function KidPassController.Start()
	if not Features.KidPass then
		return
	end
	local assets = ReplicatedStorage:WaitForChild("MET_Assets", 30)
	local holder = if assets then assets:WaitForChild(CFG.PassFolder, 30) else nil
	local pass = if holder then holder:WaitForChild(CFG.PassModel, 30) else nil
	if pass and pass:IsA("Model") then
		passTemplate = pass
	else
		warn("[KidPass] Forfait MET_Prop_SkiPass_A introuvable : l'enfant montrera une main vide")
	end
	local made = Instance.new("Folder")
	made.Name = CFG.LocalFolderName
	made.Parent = Workspace
	folder = made
	buildFx(made)
	prepareClips()
	setDiag("KidState", phase)
	local action = InputController.GetAction("KidPassInspect")
	if action then
		action.Pressed:Connect(inspect)
	else
		warn("[KidPass] Action KidPassInspect absente (Config/InputActions)")
	end
	script:GetAttributeChangedSignal("Command"):Connect(onCommand)
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(heartbeat, dt)
		if not ok then
			warn(`[KidPass] {err}`)
			local s = scene
			if s then
				pcall(finish)
			end
		end
	end)
end

return KidPassController
