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
-- - Invite : UI/WorldPrompt (propriétaire « KidPass »), contexte d'entrée KidPass (Carré / E, Sink, priorité 1 650)
--   allumé SEULEMENT si aucune invite d'Interact, de vestige ni d'inspection n'est active (une seule invite à l'écran).
-- - Petits appuis : crissement (toc feutré déjà dans le projet, très bas) et poudre de neige au niveau « Full ».
-- - Budget : rien par image hors de la scène (une mesure par seconde) ; un rayon par image pendant la scène (≈ 20 s).
--
-- Commande Studio (attribut `Command` de CE ModuleScript, vue Client ; ignorée hors Studio) :
--   "Spawn" : apparition tout de suite (cadence, 10 minutes et arrêt ignorés ; les exclusions restent) ;
--   "Leave" : il repart ; "Dump" : état imprimé.
-- Diagnostic : attributs `KidState`, `KidBlock` (raison du dernier refus), `KidNextIn` (s avant la prochaine),
-- `KidPrompt` (Wait, World, Screen, Viewed, Blocked:<invite>, Off), `KidPassCard` (pièce et face de PassGui) ; messages
-- `[KidPass]` quand l'apparition échoue (NoSpot, NoTemplate…) et quand elle reprend.
--
-- Correctifs du Play du 2026-12-10 (MET_Sandbox) :
-- - Invite absente : elle n'était proposée que si AUCUN contexte Interact / Heritage / Inspect n'était allumé ; un
--   contexte allumé sans invite visible suffisait à la retenir (et, à 1 520, Interact prenait Carré / E). Elle n'est
--   plus retenue que par une invite VISIBLE (KidPassRules.PromptBlocker) et le contexte KidPass passe à 1 650.
-- - Bras du repli le long du corps : Transform écrit en Heartbeat, écrasé par l'Animator à l'image suivante ; écrit
--   maintenant en PreSimulation (après l'Animator, avant la physique), comme SkiFeelController.
-- - Forfait peu visible : ScaleTo(PassScale = 1) au lieu de 0,75 ; pendant « Montre », face imprimable (PassGui)
--   tournée vers la caméra (Weld main -> carte recalculé en PreSimulation ; repli : -Z du pivot, fiche §3.2).
-- - Pivot de l'enveloppe à ~970 studs : PrimaryPart = racine (R15Rig).
-- - Commande Spawn perdue après un NoSpot : la demande reste active ForcedSeconds (un essai par seconde).
--
-- 2e passe du Play du 2026-12-10 (Dump : carte 0,27 × 0,18, bras 0 %, forfait face caméra 0 %, contexte false) :
-- - Carte réduite à 0,28 : Model:ScaleTo est ABSOLU et le gabarit importé est déjà à l'échelle ~3,57 (FinishImport :
--   ScaleTo(GetScale() × 1 / 0,28)) ; ScaleTo(1) défaisait cette mise à l'échelle. Maintenant
--   ScaleTo(gabarit:GetScale() × PassScale) (KidPassRules.PassScaleFor). Même correctif dans ChamoisController.
-- - Bras du repli : la pose ne dépend plus de l'ordre Animator / PreSimulation. Pendant « Montre » sans ShowPass, TOUTES
--   les pistes sont arrêtées (rien ne réécrit les Motor6D) et le code écrit la pose entière (KidPassRules.ShowPose :
--   de la pose de course figée vers bras levé, buste qui respire, jambes au repos), en PreSimulation ; si
--   PreSimulation n'a pas tourné depuis l'image précédente, Heartbeat écrit à sa place (compteurs dans le diagnostic).
-- - Dump pris pendant « Repart » : bras et forfait déjà revenus à 0, contexte éteint, mais KidPrompt restait « World ».
--   KidPrompt passe à « Off » au départ ; le Dump affiche la phase, et l'état de la scène est imprimé une fois tout seul
--   DiagAfterSeconds après le début de « Montre » (Studio) : taille réelle de la carte et échelles, angle MESURÉ de
--   l'épaule (bras / buste), images PreSimulation, pistes jouées, contexte, tête (classe, couleur, visage).
-- - Contexte KidPass rallumé si l'invite est montrée et qu'il est éteint.
-- - Moufles et chaussures peintes (Look.mittens, Look.boots) : l'enfant ressemblait à l'avatar par défaut.
--
-- Finitions du 2026-12-11 :
-- - Tenue de ski sans nouvel asset (Look.skiGear) : casque bleu léger, masque relevé sur le casque, tour de cou, en
--   Parts soudées à la tête et au buste (KidPassRules.GearParts) ; chapeaux et cheveux du gabarit retirés.
-- - Fermeture de la vue à la manette : action KidPassClose (Rond, Retour arrière) dans le contexte KidPassView (Sink,
--   1 660), allumé SEULEMENT pendant que la vue est ouverte : Rond ferme la carte et ne fait pas venir la motoneige,
--   sans dépendre de la sélection d'interface ; pendant l'invite, Rond reste libre (contexte éteint).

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
local SkiController = require(script.Parent:WaitForChild("SkiController"))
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
local VIEW_CONTEXT = "KidPassView" -- Rond / Retour arrière ferment la vue (allumé seulement vue ouverte)
local CHECK_SECONDS = 1
local DEFAULT_HAND = CFrame.new(0, -0.02, 0) * CFrame.Angles(math.pi, 0, 0) -- fiche §3.2

type Phase = "Idle" | "Approach" | "Show" | "Leave" | "Abort"

-- Forfait tenu : la carte (pièce de PassGui) est soudée à RightHand par un Weld dont C0 est recalculé pendant
-- « Montre » ; les autres pièces du forfait sont soudées à la carte (WeldConstraint).
type Held = {
	model: Model,
	templateScale: number, -- GetScale() du gabarit importé (diagnostic)
	hand: BasePart,
	weld: Weld,
	rest: CFrame, -- main -> pivot du forfait, tenue de course (HandOffset de la fiche × RigScale)
	toPrimary: CFrame, -- pivot -> pièce soudée (carte)
	normal: Vector3, -- face imprimable, repère du pivot
	up: Vector3, -- haut du texte, repère du pivot
	center: Vector3, -- centre de la carte, repère du pivot
	atRest: boolean,
}

type Joints = {
	root: Motor6D?,
	waist: Motor6D?,
	shoulder: Motor6D?,
	elbow: Motor6D?,
	wrist: Motor6D?,
}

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
	armBlend: number, -- repli (sans ShowPass) : 0 pose de course figée, 1 pose « Montre » (bras levé)
	poseFrom: { [Motor6D]: CFrame }?, -- repli en cours : pose de départ ; nil = le code n'écrit pas la pose
	presimFrames: number, -- images où PreSimulation a écrit la pose (diagnostic)
	heartbeatFrames: number, -- images où Heartbeat a dû l'écrire à sa place (diagnostic)
	presimSeen: number, -- presimFrames vu par le dernier Heartbeat
	reduced: boolean, -- « Réduire les mouvements » (lu à chaque image de la scène)
	diagDone: boolean,
	passBlend: number, -- forfait : 0 tenue de course, 1 face à la caméra
	held: Held?,
	joints: Joints,
	leaveDir: Vector3,
	prompted: boolean,
	viewed: boolean,
	viewClosedAt: number?,
	viewOpenedAt: number?,
	holding: boolean, -- ShowPass figé sur sa pose tenue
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
local forcedSince: number? = nil -- commande Studio « Spawn » en attente (os.clock de la demande)
local lastFail: string? = nil -- dernière raison d'échec d'apparition annoncée (KidPassRules.SpawnLog)
local lastWait: string? = nil -- dernière raison d'attente de la commande Spawn annoncée
local spawnDetail = "" -- détail du dernier échec de spawnKid (message [KidPass])
local lastPromptDiag = ""
local promptShown = false
local heldOf: { [R15Rig.Rig]: Held } = setmetatable({}, { __mode = "k" }) :: any -- forfait posé par attachPass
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

local function notePrompt(value: string)
	setDiag("KidPrompt", value)
	if value ~= lastPromptDiag then
		lastPromptDiag = value
		if IS_STUDIO and value ~= "" then
			print(`[KidPass] invite : {value}`)
		end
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
		forced = forcedSince ~= nil,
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

-- Face imprimable du forfait (SurfaceGui PassGui posée par la finition de l'Art sur la face « trouvée par le calcul »)
-- dans le repère de son pivot : normale, haut du texte, centre de la carte, et la pièce de la carte. Repli sans
-- PassGui : -Z du pivot, haut +Y, centre de la boîte (fiche §3.2).
local function printable(pass: Model, pivot: CFrame): (Vector3, Vector3, Vector3, BasePart?)
	local gui = pass:FindFirstChild("PassGui", true)
	if gui and gui:IsA("SurfaceGui") then
		local adornee = gui.Adornee
		local part: Instance? = if adornee then adornee else gui.Parent
		if part and part:IsA("BasePart") and part:IsDescendantOf(pass) then
			local face = gui.Face
			-- Haut du texte d'une SurfaceGui : +Y de la pièce sur les faces de côté ; -Z sur le dessus, +Z dessous.
			local up = if face == Enum.NormalId.Top
				then Vector3.new(0, 0, -1)
				elseif face == Enum.NormalId.Bottom then Vector3.new(0, 0, 1)
				else Vector3.yAxis
			return pivot:VectorToObjectSpace(part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(face))),
				pivot:VectorToObjectSpace(part.CFrame:VectorToWorldSpace(up)),
				pivot:PointToObjectSpace(part.Position),
				part
		end
	end
	local ok, box = pcall(function(): CFrame
		return (pass:GetBoundingBox())
	end)
	local center = if ok then pivot:PointToObjectSpace(box.Position) else Vector3.zero
	return Vector3.new(0, 0, -1), Vector3.yAxis, center, nil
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
	local rest = KidPassRules.ScaledOffset(handOffset(template), CFG.RigScale)
	-- Model:ScaleTo est absolu : on part de l'échelle du gabarit importé (~3,57 après FinishImport), jamais de 1.
	local okScale, templateScale = pcall(function(): number
		return template:GetScale()
	end)
	local baseScale = if okScale and typeof(templateScale) == "number" then templateScale else 1
	local wanted = KidPassRules.PassScaleFor(baseScale, CFG.PassScale)
	if math.abs(wanted - baseScale) > 1e-4 then
		pcall(function()
			pass:ScaleTo(wanted)
		end)
	end
	pass:PivotTo((hand :: BasePart).CFrame * rest)
	local parts: { BasePart } = {}
	for _, d in pass:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			table.insert(parts, d)
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	if #parts == 0 then
		pass:Destroy()
		return {}
	end
	-- Une seule soudure réglable (Weld main -> carte), les autres pièces suivent la carte.
	local pivot = pass:GetPivot()
	local normal, up, center, card = printable(pass, pivot)
	local primary: BasePart = card or pass.PrimaryPart or parts[1]
	for _, part in parts do
		if part ~= primary then
			local link = Instance.new("WeldConstraint")
			link.Part0 = primary
			link.Part1 = part
			link.Parent = part
		end
	end
	local toPrimary = pivot:ToObjectSpace(primary.CFrame)
	local weld = Instance.new("Weld")
	weld.Name = "KidPassGrip"
	weld.Part0 = hand :: BasePart
	weld.Part1 = primary
	weld.C0 = rest * toPrimary
	weld.C1 = CFrame.identity
	weld.Parent = primary
	heldOf[rig] = {
		model = pass,
		templateScale = baseScale,
		hand = hand :: BasePart,
		weld = weld,
		rest = rest,
		toPrimary = toPrimary,
		normal = normal,
		up = up,
		center = center,
		atRest = true,
	}
	local gui = pass:FindFirstChild("PassGui", true)
	setDiag(
		"KidPassCard",
		if card and gui and gui:IsA("SurfaceGui") then `{card.Name} {gui.Face.Name}` else "sans PassGui (-Z du pivot)"
	)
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

local function findJoints(rig: R15Rig.Rig): Joints
	local byName: { [string]: Motor6D } = {}
	for _, item in rig.joints do
		byName[item.Name] = item
	end
	return {
		root = byName.Root,
		waist = byName.Waist,
		shoulder = byName.RightShoulder,
		elbow = byName.RightElbow,
		wrist = byName.RightWrist,
	}
end

-- Pose « Montre » du repli (sans ShowPass), écrite sur TOUTES les articulations : aucune piste ne joue pendant ce temps
-- (startShow les arrête), donc rien ne la réécrit, quel que soit l'ordre Animator / PreSimulation (2e passe du Play :
-- le mélange par-dessus Idle, écrit en PreSimulation, n'apparaissait pas). Même principe que Cinematic/MarcelPose.
local function writeShowPose(s: Scene)
	local from = s.poseFrom
	if from == nil then
		return
	end
	local j = s.joints
	local breath = KidPassRules.Breath(os.clock() - s.phaseAt, s.reduced)
	for _, joint in s.rig.joints do
		local role: KidPassRules.PoseRole = if joint == j.shoulder
			then "Shoulder"
			elseif joint == j.elbow then "Elbow"
			elseif joint == j.waist then "Waist"
			else "Other"
		joint.Transform = KidPassRules.ShowPose(from[joint] or CFrame.identity, role, s.armBlend, breath)
	end
end

-- Angle MESURÉ entre le bras droit et le buste (degrés : ~0 au repos, ~100 levé), lu sur les pièces (diagnostic).
local function measuredArm(s: Scene): number?
	local upper = s.rig.avatar:FindFirstChild("RightUpperArm", true)
	local torso = s.rig.torso
	if upper == nil or not upper:IsA("BasePart") or torso == nil then
		return nil
	end
	local dot = (upper :: BasePart).CFrame.UpVector:Dot(torso.CFrame.UpVector)
	return math.deg(math.acos(math.clamp(dot, -1, 1)))
end

-- Repère de Part1 d'une articulation depuis celui de Part0 (formule des Motor6D), comme Cinematic/MarcelPose.
local function through(part0: CFrame, motor: Motor6D?): CFrame
	if motor == nil then
		return part0
	end
	return part0 * motor.C0 * motor.Transform * motor.C1:Inverse()
end

-- Main droite à CETTE image (PreSimulation : Transform finaux, physique pas encore passée) ; repli : CFrame lue.
local function handFrame(s: Scene, hand: BasePart): CFrame
	local j = s.joints
	if j.root and j.waist and j.shoulder and j.elbow and j.wrist then
		local upper = through(through(s.rig.root.CFrame, j.root), j.waist)
		return through(through(through(upper, j.shoulder), j.elbow), j.wrist)
	end
	return hand.CFrame
end

local function viewerPosition(s: Scene): Vector3
	local camera = Workspace.CurrentCamera
	if camera then
		return camera.CFrame.Position
	end
	local root = rootPart()
	return if root then root.Position + Vector3.new(0, 1.5, 0) else s.position - s.facing * 6
end

-- Forfait : tenue de course (HandOffset de la fiche) ou, pendant « Montre », face imprimable vers la caméra
-- (mélange passBlend, adouci). Weld.C0 écrit seulement quand il change (rien par image hors de « Montre »).
local function posePass(s: Scene)
	local held = s.held
	if held == nil or held.weld.Parent == nil then
		return
	end
	if s.passBlend <= 0 or not CFG.PassFaceViewer then
		if not held.atRest then
			held.atRest = true
			held.weld.C0 = held.rest * held.toPrimary
		end
		return
	end
	held.atRest = false
	local hand = handFrame(s, held.hand)
	local rest = hand * held.rest
	local show = KidPassRules.HeldPivot(hand.Position, viewerPosition(s), held.normal, held.up, held.center)
	local t = s.passBlend
	local eased = t * t * (3 - 2 * t)
	held.weld.C0 = hand:ToObjectSpace(rest:Lerp(show, eased) * held.toPrimary)
end

local function preSimulation()
	local s = scene
	if s == nil then
		return
	end
	if s.poseFrom then
		writeShowPose(s)
		s.presimFrames += 1
	end
	posePass(s)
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
			s.holding = true
		else
			show:Play(CFG.ShowFadeSeconds)
			show:AdjustSpeed(1)
			s.holding = false
		end
	else
		-- Repli : pose de course figée telle qu'elle est, puis TOUTES les pistes arrêtées (RunEager, Run, Walk, gestes) :
		-- le code est seul à écrire les Motor6D jusqu'au départ (writeShowPose).
		local from: { [Motor6D]: CFrame } = {}
		for _, joint in s.rig.joints do
			from[joint] = joint.Transform
		end
		for _, playing in s.rig.animator:GetPlayingAnimationTracks() do
			playing:Stop(0)
		end
		R15Rig.Freeze(s.rig)
		s.rig.wanted = nil -- aucun clip rejoué sur l'enfant par R15Rig (retour d'un clip de l'Art) pendant « Montre »
		s.poseFrom = from
		s.armBlend = 0
		s.presimFrames, s.heartbeatFrames, s.presimSeen = 0, 0, 0
		writeShowPose(s) -- même image : aucune pose de repos entre l'arrêt des pistes et la 1re PreSimulation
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
	lastPromptDiag = ""
	setDiag("KidPrompt", "")
	setPhase("Idle")
end

local function leave(s: Scene, root: BasePart?)
	hidePrompt()
	KidPassView.Hide()
	local away = if root then s.position - root.Position else -s.facing
	local flat = Vector3.new(away.X, 0, away.Z)
	s.leaveDir = if flat.Magnitude > 1e-3 then flat.Unit else -s.facing
	-- Repli : le code rend la main à l'Animator (course, fondu de la piste) ; le forfait revient en douceur
	-- (stepScene : passBlend redescend à 0).
	s.poseFrom = nil
	s.armBlend = 0
	notePrompt("Off")
	startRun(s)
	setPhase("Leave")
end

local function abort(s: Scene)
	hidePrompt()
	KidPassView.Hide()
	notePrompt("Off")
	setPhase("Abort")
end

local function onClose()
	local s = scene
	if s then
		s.viewClosedAt = os.clock()
	end
	InputController.SetContext(VIEW_CONTEXT, false)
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
	InputController.SetContext(VIEW_CONTEXT, true) -- Rond / Retour arrière : ferment la vue (Sink : pas de motoneige)
	local ok, err = pcall(KidPassView.Show, s.data, onClose)
	if not ok then
		warn(`[KidPass] la vue du forfait ne s'ouvre pas : {err}`)
		s.viewClosedAt = os.clock() -- il repart comme après une vue fermée
		InputController.SetContext(OWNER, false)
		InputController.SetContext(VIEW_CONTEXT, false)
	elseif not KidPassView.IsOpen() then
		InputController.SetContext(VIEW_CONTEXT, false) -- vue refusée (rappel onClose déjà parti)
	end
end

-- Rond / Retour arrière (contexte KidPassView, vue ouverte seulement).
local function closeView()
	if KidPassView.IsOpen() then
		KidPassView.Hide()
	else
		InputController.SetContext(VIEW_CONTEXT, false)
	end
end

local function shows(owner: string): boolean
	return flag(function(): boolean
		return WorldPrompt.IsWorld(owner) or WorldPrompt.IsScreen(owner)
	end)
end

-- Invite VISIBLE d'un autre module (une seule invite à l'écran) ; nil : celle de l'enfant peut être montrée.
local function promptBlocker(): string?
	return KidPassRules.PromptBlocker({
		interact = shows("Interact"),
		heritage = shows("Heritage"),
		inspect = InputController.IsContextEnabled("Inspect"),
		ski = flag(SkiController.HasPrompt),
	})
end

-- Invite proposée seulement si aucune autre invite n'est À L'ÉCRAN (Play du 2026-12-10 : un contexte d'entrée
-- allumé sans invite visible la retenait). Tant qu'elle est la seule, le contexte KidPass (1 650) prend Carré / E.
local function syncPrompt(s: Scene)
	if KidPassView.IsOpen() then
		return
	end
	local blocker = promptBlocker()
	local want = s.prompted and not s.viewed and blocker == nil -- forfait déjà vu : plus d'invite, il repart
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
	elseif want and not InputController.IsContextEnabled(OWNER) then
		-- 2e passe du Play : invite montrée, contexte éteint (Carré / E sans effet) : rallumé.
		InputController.SetContext(OWNER, true)
	end
	-- « Screen » : WorldPrompt veut l'invite en bas de l'écran ; Carré / E marchent, mais l'invite du bas reste à
	-- dessiner par la vue (UI/KidPassView, ui-ux).
	notePrompt(
		if not s.prompted
			then "Wait"
			elseif s.viewed then "Viewed"
			elseif blocker then `Blocked:{blocker}`
			elseif WorldPrompt.IsWorld(OWNER) then "World"
			else "Screen"
	)
end

-- Point d'apparition visible, sur un sol praticable, ligne dégagée jusqu'au joueur.
-- Renvoie aussi, en cas d'échec, le détail des essais (sol absent ou eau, pente, vue bouchée) pour le message.
local function findSpawn(root: BasePart): (Vector3?, Vector3?, string)
	local camera = Workspace.CurrentCamera
	local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
	local look2 = Vector2.new(look.X, look.Z)
	local player2 = Vector2.new(root.Position.X, root.Position.Z)
	refreshFilter()
	local noGround, steep, hidden = 0, 0, 0
	for try = 1, CFG.SpawnTries do
		local angle = KidPassRules.SpawnAngle(try, rng:NextNumber())
		local distance = CFG.SpawnMinStuds + rng:NextNumber() * (CFG.SpawnMaxStuds - CFG.SpawnMinStuds)
		local p = KidPassRules.SpawnPoint(player2, look2, angle, distance)
		local hit = ground(Vector3.new(p.X, root.Position.Y, p.Y), 40, 80)
		if hit == nil or hit.Material == Enum.Material.Water then
			noGround += 1
		else
			local slope = math.deg(math.acos(math.clamp(hit.Normal.Y, -1, 1)))
			if slope > CFG.MaxSlopeDegrees then
				steep += 1
			else
				local from = hit.Position + Vector3.new(0, 2.5, 0)
				local to = root.Position
				local block = Workspace:Raycast(from, to - from, groundParams)
				if block == nil or (block.Position - to).Magnitude < 2 then
					local toPlayer = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
					return hit.Position, if toPlayer.Magnitude > 1e-3 then toPlayer.Unit else Vector3.new(0, 0, -1), ""
				end
				hidden += 1
			end
		end
	end
	return nil, nil, `sans sol {noGround}, pente {steep}, vue bouchée {hidden} sur {CFG.SpawnTries}`
end

-- Tenue de ski (finitions du 2026-12-11, Config/KidPass.Look.skiGear) : casque léger, masque relevé, tour de cou, en
-- Parts soudées (KidPassRules.GearParts) ; chapeaux et cheveux du gabarit retirés (pas de bonnet sous le casque).
-- Pièces massless, sans collision ni requête, dans l'avatar : le fondu (setAlpha) les prend avec le reste.
local function dressSkiGear(rig: R15Rig.Rig)
	local look = CFG.Look
	if not look.skiGear then
		return
	end
	local head = rig.avatar:FindFirstChild("Head", true)
	local torso = rig.avatar:FindFirstChild("UpperTorso", true)
	if head == nil or not head:IsA("BasePart") or torso == nil or not torso:IsA("BasePart") then
		return
	end
	for _, item in rig.avatar:GetDescendants() do
		if item:IsA("Accessory") then
			local kind = item.AccessoryType
			if kind == Enum.AccessoryType.Hat or kind == Enum.AccessoryType.Hair then
				item:Destroy()
			end
		end
	end
	local anchors: { [string]: BasePart } = { Head = head, UpperTorso = torso }
	for _, spec in KidPassRules.GearParts(head.Size, torso.Size, look) do
		local base = anchors[spec.attach]
		local part = Instance.new("Part")
		part.Name = `KidGear_{spec.name}`
		if spec.shape == "Cylinder" then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Size = spec.size
		part.Color = spec.color
		part.Material = spec.material
		part.Reflectance = spec.reflectance
		part.Anchored = false
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		part.CastShadow = spec.name == "Helmet"
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.CFrame = base.CFrame * spec.offset
		if spec.shape == "Ellipsoid" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		local weld = Instance.new("Weld")
		weld.Part0 = base
		weld.Part1 = part
		weld.C0 = spec.offset
		weld.Parent = part
		part.Parent = rig.avatar
	end
end

local function spawnKid(now: number, root: BasePart): string?
	spawnDetail = ""
	local parent = folder
	if parent == nil then
		return "NoFolder"
	end
	local at, facing, detail = findSpawn(root)
	if at == nil or facing == nil then
		spawnDetail = detail
		return "NoSpot"
	end
	local look = CFG.Look
	local rig = R15Rig.NewNamed(CFG.Template, { skin = look.skin, jacket = look.jacket, pants = look.pants })
	if rig == nil then
		spawnDetail = `gabarit Named_{CFG.Template} absent ou non copiable`
		return "NoTemplate"
	end
	R15Rig.RemoveSkis(rig)
	-- Moufles et chaussures de ski (avant la mise dans le monde : aucune recoloration en cours de partie).
	for _, name in { "LeftHand", "RightHand", "LeftFoot", "RightFoot" } do
		local part = rig.avatar:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			part.Color = if string.find(name, "Hand", 1, true) then look.mittens else look.boots
		end
	end
	dressSkiGear(rig)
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
		poseFrom = nil,
		presimFrames = 0,
		heartbeatFrames = 0,
		presimSeen = 0,
		reduced = false,
		diagDone = false,
		passBlend = 0,
		held = nil,
		joints = findJoints(rig),
		leaveDir = -facing,
		prompted = false,
		viewed = false,
		viewClosedAt = nil,
		viewOpenedAt = nil,
		holding = false,
	}
	rig.holder.PrimaryPart = rig.root -- pivot de l'enveloppe = racine (R15Rig le pose aussi)
	place(s)
	attachPass(rig, data)
	s.held = heldOf[rig]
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

-- ===== Diagnostic (Studio) =====

local function round2(value: number): string
	return string.format("%.2f", value)
end

local function hex(color: Color3): string
	return color:ToHex():upper()
end

-- État de la scène (commande Dump, et une fois DiagAfterSeconds après le début de « Montre ») : de quoi juger sans
-- capture d'écran (taille réelle de la carte, angle mesuré du bras, contexte, apparence).
local function sceneLine(s: Scene, label: string): string
	local held = s.held
	local card = if held then held.weld.Part1 else nil
	local cardText = "absente"
	if held and card then
		local model = held.model
		local okScale, scale = pcall(function(): number
			return model:GetScale()
		end)
		cardText = `{card.Name} {round2(card.Size.X)} × {round2(card.Size.Y)} × {round2(card.Size.Z)}`
			.. ` (échelle {if okScale then round2(scale) else "?"}, gabarit {round2(held.templateScale)})`
	end
	local gap = (s.rig.holder:GetPivot().Position - s.rig.root.Position).Magnitude
	local arm = measuredArm(s)
	local playing = 0
	pcall(function()
		playing = #s.rig.animator:GetPlayingAnimationTracks()
	end)
	local head = s.rig.head
	local headText = "absente"
	if head then
		local face = head:FindFirstChildOfClass("Decal")
		headText = `{head.ClassName} {hex(head.Color)} visage {if face then face.Texture else "aucun"}`
			.. `{if head:FindFirstChildOfClass("FaceControls") then " FaceControls" else ""}`
	end
	local torso = s.rig.torso
	local show = s.showTrack
	local mode = if show and show.Length > 0 then "ShowPass" elseif s.poseFrom then "repli" else "aucune"
	return `[KidPass] {label} : phase {phase} depuis {round2(os.clock() - s.phaseAt)} s ; pivot à {round2(gap)} stud`
		.. ` de la racine ; carte {cardText} ; pose {mode} {math.floor(s.armBlend * 100)} %, épaule mesurée`
		.. ` {if arm then tostring(math.floor(arm + 0.5)) else "?"}° (repos ~0, levée ~{CFG.FallbackShoulder}) ; images PreSimulation`
		.. ` {s.presimFrames}, Heartbeat {s.heartbeatFrames} ; pistes jouées {playing} ; forfait face caméra`
		.. ` {math.floor(s.passBlend * 100)} % ; invite {script:GetAttribute("KidPrompt") or ""} (montrée {promptShown})`
		.. ` ; contexte KidPass {InputController.IsContextEnabled(OWNER)}`
		.. ` (vue : {InputController.IsContextEnabled(VIEW_CONTEXT)}) ; vue {KidPassView.IsOpen()} ; tête {headText}`
		.. ` ; veste {if torso then hex(torso.Color) else "?"}`
end

-- ===== Par image (seulement pendant la scène) =====

local function stepScene(s: Scene, dt: number, now: number, root: BasePart?)
	local elapsed = now - s.phaseAt
	s.reduced = SnowLifeController.IsReducedMotion()
	if phase ~= "Show" then
		s.passBlend = math.max(0, s.passBlend - dt / CFG.PassBlendSeconds)
	end
	-- Pose du repli : si PreSimulation ne l'a pas écrite depuis l'image précédente, Heartbeat l'écrit (aucune piste ne
	-- joue : elle tient jusqu'à la prochaine écriture). Compteurs dans le diagnostic.
	if s.poseFrom then
		if s.presimFrames == s.presimSeen then
			writeShowPose(s)
			posePass(s)
			s.heartbeatFrames += 1
		end
		s.presimSeen = s.presimFrames
	end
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
			setPhase("Show")
			startShow(s)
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
			if not s.holding and show.TimePosition >= CFG.ShowHoldAt then
				show.TimePosition = math.min(CFG.ShowHoldAt, show.Length - 1 / 60)
				show:AdjustSpeed(0)
				s.holding = true
			end
		elseif s.poseFrom then
			-- Repli sans ShowPass : pose entière écrite par le code (writeShowPose, PreSimulation).
			local rate = if s.reduced then 1 / CFG.ReducedFadeSeconds else CFG.FallbackPoseRate
			s.armBlend = math.min(1, s.armBlend + dt * rate)
		end
		local passRate = if s.reduced then CFG.ReducedFadeSeconds else CFG.PassBlendSeconds
		s.passBlend = math.min(1, s.passBlend + dt / passRate)
		if IS_STUDIO and not s.diagDone and elapsed >= CFG.DiagAfterSeconds then
			s.diagDone = true
			print(sceneLine(s, `Montre à {CFG.DiagAfterSeconds} s`))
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
	local blocked = KidPassRules.BlockReason(context(now, root))
	if blocked == nil and root == nil then
		blocked = "NoCharacter"
	end
	local reason = blocked
	if reason == nil and root then
		reason = spawnKid(now, root)
		-- Message seulement quand la raison d'échec change, et quand l'apparition reprend (pas de répétition).
		local log = KidPassRules.SpawnLog(lastFail, reason)
		if log == "Fail" then
			print(`[KidPass] apparition impossible : {reason}{if spawnDetail ~= "" then ` ({spawnDetail})` else ""}`)
		elseif log == "Resume" then
			print(`[KidPass] apparition reprise (après {lastFail})`)
		end
		lastFail = reason
		if reason then
			nextAt = math.max(nextAt, now + CFG.RetrySeconds)
		end
	end
	-- Commande Spawn : gardée ForcedSeconds tant qu'elle échoue (un essai par seconde), annoncée à chaque raison.
	local since = forcedSince
	if since then
		if reason == nil then
			print("[KidPass] apparition demandée : l'enfant arrive")
			forcedSince, lastWait = nil, nil
		elseif not KidPassRules.KeepForced(since, now, reason) then
			print(`[KidPass] apparition demandée abandonnée après {CFG.ForcedSeconds} s : {reason}`)
			forcedSince, lastWait = nil, nil
		elseif blocked and blocked ~= lastWait then
			print(`[KidPass] apparition demandée en attente : {blocked}`)
			lastWait = blocked
		end
	end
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
		forcedSince = os.clock()
		lastWait = nil
		checkAt = 0
		local reason = KidPassRules.BlockReason(context(os.clock(), rootPart()))
		print(`[KidPass] apparition demandée (Studio) : {reason or "OK"} ; essais pendant {CFG.ForcedSeconds} s`)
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
				.. ` ShowPass {loaded.ShowPass == true} ; gabarit {R15Rig.HasNamed(CFG.Template)} ;`
				.. ` forfait {passTemplate ~= nil} ; demande Spawn {forcedSince ~= nil} ; dernier échec {lastFail or "aucun"}`
		)
		local s = scene
		if s then
			print(sceneLine(s, "scène"))
		end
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
	local closeAction = InputController.GetAction("KidPassClose")
	if closeAction then
		closeAction.Pressed:Connect(closeView)
	else
		warn("[KidPass] Action KidPassClose absente (Config/InputActions)")
	end
	script:GetAttributeChangedSignal("Command"):Connect(onCommand)
	-- Après l'Animator, avant la physique : bras du repli et forfait tenu (rien hors de la scène).
	RunService.PreSimulation:Connect(function()
		if scene == nil then
			return
		end
		local ok, err = pcall(preSimulation)
		if not ok then
			warn(`[KidPass] pose : {err}`)
		end
	end)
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
