--!strict
-- ChamoisController : groupe de 4 chamois sur leur crête dans la vallée du joueur (monde vivant 2, 2026-12-10, approuvé par le créateur ; DEC-103) : ils broutent, lèvent la tête à 35 studs, fuient vers l'amont à 18 studs ou si le joueur court, disparaissent à 120 studs et reviennent ~60 s plus tard ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Drapeau Config/Features.Chamois ; valeurs Config/Chamois ; règles pures Utilities/ChamoisRules
--   (tests/unit/LivingWorld2.spec) ; niveau d'effets et « Réduire les mouvements » : Controllers/SnowLifeController.
-- - Tout est LOCAL : copies de ReplicatedStorage.MET_Assets.Animals.MET_Animal_ChamoisCrest (crête) et
--   MET_Animal_ChamoisLive (×4, un par repère Markers.Chamois1..4, attributs Anim et Scale) dans
--   Workspace.MET_ChamoisHerd. Aucune Remote, rien côté serveur, rien de sauvegardé, aucune collision.
-- - Crête : 1er candidat VALIDE de Config/Chamois.Crests (mètres, repère local de la vallée du joueur), choisi une fois
--   par vallée (finitions du 2026-12-11) : rayons au centre, aux bouts et aux bords (sol, eau, pièce posée, pente,
--   bosse), sapins de MET_Map.Forest et des décors dans l'emprise, vue dégagée depuis le front de neige
--   (ChamoisRules.SiteCheck). Sol pas encore chargé : nouvel essai chaque seconde (SiteWaitTries au plus) ; aucun
--   candidat valide : pas de chamois dans cette vallée (diagnostic ChamoisSite = "None", un avertissement).
--   La crête suit la pente jusqu'à CrestMaxTiltDegrees et s'enfonce du reste (ChamoisRules.CrestFit).
-- - Animations : clips de Config/Chamois.Clips (0 = pas encore publiés) chargés sur l'Animator du modèle ; sans clip
--   (ou clip toujours vide après LoadTimeoutSeconds) : REPLI par le code (fiche §1.4), Motor6D.Transform écrit à
--   chaque image (ChamoisRules.Pose : broute, alerte, bonds de fuite) ; sabots (poudre, son) aux marqueurs HoofHind /
--   HoofFront du clip, ou aux instants du bond de repli (ChamoisRules.HoofEvents).
-- - Budget PS5 : mesures toutes les CheckSeconds loin des chamois ; travail par image SEULEMENT à moins de
--   AnimateStuds (caméra ou joueur) ou pendant une fuite / un fondu. Au-delà : pose figée, pistes arrêtées. Crête posée
--   à moins de SpawnStuds de la caméra, retirée au-delà de DespawnStuds. ~5 300 triangles, ~35 instances (fiche §1.3).
-- - « Réduire les mouvements » : pas de galop : alerte StartleSeconds, puis effacement en FadeSeconds, retour plus tard.
-- - Poudre de neige aux sabots seulement au niveau « Full » (pas en qualité basse, mode performance ni effets réduits).
--   Son : toc feutré déjà dans le projet (Config/Chamois.SoundId), réglage Sons et volume Effets du joueur ; aucun
--   sifflement ni bruit d'herbe (pas de son libre dans le projet).
--
-- Commande Studio (attribut `Command` de CE ModuleScript, vue Client de l'Explorer ; ignorée hors Studio) :
--   "Here"   : crête posée à ~45 studs devant le joueur (test) ; "Home" : retour à sa place (nouveau choix) ;
--   "Site"   : nouveau choix de l'emplacement, bilan de chaque candidat imprimé ;
--   "Flee"   : fuite tout de suite ; "Return" : retour tout de suite ; "Dump" : état imprimé.
-- Diagnostic : attributs `ChamoisState`, `ChamoisPresent`, `ChamoisFallback`, `ChamoisSite` (identifiant du candidat
-- retenu, "Wait" ou "None") et `ChamoisSiteReport` (bilan « id:raison » des candidats mesurés) de ce ModuleScript.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local Chamois = require(Config:WaitForChild("Chamois"))
local ChamoisRules = require(Utilities:WaitForChild("ChamoisRules"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Features = require(Config:WaitForChild("Features"))
local World = require(Config:WaitForChild("World"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))

local SnowLifeController = require(script.Parent:WaitForChild("SnowLifeController"))

local CFG = Chamois
local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local IS_STUDIO = RunService:IsStudio()
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local JOINTS = { "RootJoint", "NeckJoint", "HeadJoint", "FrontJoint", "HipJoint", "HockJoint" }
local CLIPS = { "Graze", "Alert", "Flee" }

type Mode = "Graze" | "Alert" | "Flee"

type Member = {
	model: Model,
	parts: { BasePart },
	joints: { [string]: Motor6D },
	current: { [string]: CFrame },
	home: CFrame,
	guard: boolean, -- repère Anim = "Alert" : le guetteur reste en alerte quand le groupe broute
	phase: number,
	tracks: { [string]: AnimationTrack },
	trackBorn: number,
	mode: Mode?,
	position: Vector3,
	rotation: CFrame,
	dir: Vector2,
	delay: number,
	out: boolean,
	fleeT: number,
	alpha: number, -- transparence locale écrite (0 visible, 1 caché)
	connections: { RBXScriptConnection },
}

local ChamoisController = {}

local player = Players.LocalPlayer
local folder: Folder? = nil
local crestTemplate: Model? = nil
local chamoisTemplate: Model? = nil
local crest: Model? = nil
local members: { Member } = {}
local present = false
local valley = 0
local override: CFrame? = nil -- commande « Here » : pose de la crête forcée (Studio)
local site: CFrame? = nil -- emplacement retenu dans la vallée courante (repère de la crête : X le long de l'arête)
local siteId = ""
local siteTries = 0
local siteGaveUp = false
local siteReport = ""
local state: ChamoisRules.State = "Graze"
local stateAt = 0
local returnDelay = CFG.ReturnSeconds
local uphill = Vector2.zero
local crestCenter = Vector3.zero
local checkAt = 0
local retryAt = 0
local lastSound = 0
local emitterAttachment: Attachment? = nil
local emitter: ParticleEmitter? = nil
local hoofSound: Sound? = nil
local rng = Random.new()
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
-- Contrôle de l'emplacement : tout ce qui a une collision (Terrain, bâtiments, rochers posés), sauf nos copies et les
-- personnages ; un rayon qui touche d'abord autre chose que le Terrain = place occupée.
local siteParams = RaycastParams.new()
siteParams.FilterType = Enum.RaycastFilterType.Exclude
siteParams.RespectCanCollide = true

local function setDiag(name: string, value: any)
	if script:GetAttribute(name) ~= value then
		script:SetAttribute(name, value)
	end
end

-- ===== Lieux =====

local function originOf(index: number): CFrame?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local model = if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
	local origin = if model then model:GetAttribute(VATTR.OriginCFrame) else nil
	return if typeof(origin) == "CFrame" then origin else nil
end

local function rootPart(): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function groundAt(at: Vector3, above: number): RaycastResult?
	return Workspace:Raycast(at + Vector3.new(0, above, 0), Vector3.new(0, -2 * above, 0), terrainParams)
end

-- Bas des pièces VISIBLES par rapport au pivot (comme WildlifeController).
local function bottomOffset(model: Model): number
	local pivot = model:GetPivot()
	local low = math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.99 then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local half = d.Size / 2
			local extent = math.abs(cf.RightVector.Y) * half.X
				+ math.abs(cf.UpVector.Y) * half.Y
				+ math.abs(cf.LookVector.Y) * half.Z
			low = math.min(low, cf.Position.Y - extent)
		end
	end
	return if low == math.huge then 0 else low
end

-- ===== Effets =====

local function buildEffects(parent: Instance)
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
	puff.Enabled = true
	puff.Lifetime = NumberRange.new(0.45, 0.8)
	puff.Speed = NumberRange.new(2, 4)
	puff.SpreadAngle = Vector2.new(60, 60)
	puff.Acceleration = Vector3.new(0, -6, 0)
	puff.Drag = 2
	puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.1) })
	puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	puff.Color = ColorSequence.new(Color3.fromHex("F4F7FB"))
	puff.LightEmission = 0
	puff.LightInfluence = 1
	puff.Parent = attachment
	local sound = Instance.new("Sound")
	sound.Name = "Hoof"
	sound.SoundId = CFG.SoundId
	sound.Volume = CFG.SoundVolume
	sound.PlaybackSpeed = CFG.SoundPitch
	sound.RollOffMaxDistance = CFG.SoundRollOff
	sound.RollOffMinDistance = 6
	sound.Parent = attachment
	emitterAttachment = attachment
	emitter = puff
	hoofSound = sound
end

local function hoof(member: Member, which: string)
	local attachment = emitterAttachment
	if attachment == nil or member.out or member.alpha > 0.5 then
		return
	end
	local name = if which == "Front" or which == "HoofFront" then "LegsFront" else "FeetHind"
	local part = member.model:FindFirstChild(name)
	local at = if part and part:IsA("BasePart") then part.Position else member.position
	attachment.WorldPosition = Vector3.new(at.X, member.position.Y + 0.2, at.Z)
	local count = ChamoisRules.PuffCount(SnowLifeController.GetLevel())
	local puff = emitter
	if puff and count > 0 then
		puff:Emit(count)
	end
	local now = os.clock()
	local sound = hoofSound
	if sound and CFG.SoundId ~= "" and now - lastSound >= CFG.SoundGapSeconds then
		local okSettings, settings = pcall(Feedback.GetSettings)
		if okSettings and settings.sounds then
			lastSound = now
			if sound.SoundGroup == nil then
				local group = SoundService:FindFirstChild("MET_Effects")
				if group and group:IsA("SoundGroup") then
					sound.SoundGroup = group
				end
			end
			sound:Play()
		end
	end
end

-- ===== Chamois =====

local function setAlpha(member: Member, alpha: number)
	local a = math.clamp(alpha, 0, 1)
	if a == member.alpha then
		return
	end
	member.alpha = a
	for _, part in member.parts do
		part.LocalTransparencyModifier = a
	end
end

local function clipTrack(member: Member, clip: string): AnimationTrack?
	local track = member.tracks[clip]
	if track and track.Length > 0 then
		return track
	end
	return nil
end

local function loadTracks(member: Member)
	local controller = member.model:FindFirstChildOfClass("AnimationController")
	local animator = if controller then controller:FindFirstChildOfClass("Animator") else nil
	if animator == nil then
		return
	end
	member.trackBorn = os.clock()
	for _, clip in CLIPS do
		local id = (CFG.Clips :: any)[clip] :: number
		if id > 0 then
			local animation = Instance.new("Animation")
			animation.AnimationId = `rbxassetid://{id}`
			local ok, track = pcall(function(): AnimationTrack
				return animator:LoadAnimation(animation)
			end)
			if ok and track then
				track.Looped = true
				track.Priority = if clip == "Graze"
					then Enum.AnimationPriority.Idle
					elseif clip == "Alert" then Enum.AnimationPriority.Movement
					else Enum.AnimationPriority.Action
				member.tracks[clip] = track
				if clip == "Flee" then
					for _, marker in { "HoofHind", "HoofFront" } do
						table.insert(
							member.connections,
							track:GetMarkerReachedSignal(marker):Connect(function()
								hoof(member, marker)
							end)
						)
					end
				end
			end
		end
	end
end

-- Clip joué par piste, ou repli par le code (pose écrite chaque image).
local function usesFallback(member: Member, mode: Mode): boolean
	if clipTrack(member, mode) then
		return false
	end
	return member.tracks[mode] == nil or os.clock() - member.trackBorn >= CFG.LoadTimeoutSeconds
end

local function playMode(member: Member, mode: Mode)
	if member.mode == mode then
		return
	end
	member.mode = mode
	local fade = if mode == "Flee" then CFG.FadeFlee else CFG.FadeAlert
	for clip, track in member.tracks do
		if clip ~= mode and track.IsPlaying then
			track:Stop(fade)
		end
	end
	local track = member.tracks[mode]
	if track and not track.IsPlaying then
		track:Play(fade)
		if mode == "Flee" then
			track:AdjustSpeed(CFG.FleeSpeed / CFG.FleeClipSpeed)
		elseif mode == "Graze" and track.Length > 0 then
			track.TimePosition = rng:NextNumber() * track.Length
		end
	end
end

local function stopTracks(member: Member)
	for _, track in member.tracks do
		if track.IsPlaying then
			track:Stop(0.3)
		end
	end
	member.mode = nil
end

-- Pose de repli : rapprochement de la pose voulue (BlendRate), écrite sur les Motor6D.
local function writePose(member: Member, kind: string, t: number, dt: number, snap: boolean)
	local pose = ChamoisRules.Pose(kind, t, member.phase)
	local a = if snap then 1 else ChamoisRules.Approach(CFG.Poses.BlendRate, dt)
	for _, name in JOINTS do
		local joint = member.joints[name]
		local target = pose[name]
		if joint and target then
			local current = (member.current[name] or CFrame.identity):Lerp(target, a)
			member.current[name] = current
			joint.Transform = current
		end
	end
end

local function makeMember(template: Model, marker: Attachment, markers: BasePart, parent: Instance): Member?
	local ok, copy = pcall(function(): Model
		return template:Clone()
	end)
	if not ok or copy == nil then
		return nil
	end
	local parts: { BasePart } = {}
	local joints: { [string]: Motor6D } = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			if d.Name == "RootPart" then
				d.Anchored = true
				d.Transparency = 1
			else
				d.Anchored = false
				d.Massless = true
				table.insert(parts, d)
			end
		elseif d:IsA("Motor6D") then
			joints[d.Name] = d
		elseif d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	local scale = marker:GetAttribute("Scale")
	if typeof(scale) == "number" and scale > 0 and math.abs(scale - 1) > 1e-3 then
		pcall(function()
			-- Model:ScaleTo est absolu : le modèle importé est déjà à ~1 / 0,28 (FinishImport) ; facteur appliqué à
			-- cette échelle (même cause que le forfait de l'enfant, 2e passe du Play du 2026-12-10).
			copy:ScaleTo(copy:GetScale() * scale)
		end)
	end
	local home = markers.CFrame * marker.CFrame
	copy:PivotTo(home)
	copy.Name = marker.Name
	copy.Parent = parent
	local member: Member = {
		model = copy,
		parts = parts,
		joints = joints,
		current = {},
		home = home,
		guard = marker:GetAttribute("Anim") == "Alert",
		phase = rng:NextNumber() * 4,
		tracks = {},
		trackBorn = os.clock(),
		mode = nil,
		position = home.Position,
		rotation = home.Rotation,
		dir = Vector2.zero,
		delay = 0,
		out = false,
		fleeT = 0,
		alpha = 0,
		connections = {},
	}
	loadTracks(member)
	writePose(member, if member.guard then "Alert" else "Graze", 0, 0, true)
	return member
end

local function clearHerd()
	for _, member in members do
		for _, connection in member.connections do
			connection:Disconnect()
		end
		for _, track in member.tracks do
			track:Stop(0)
			track:Destroy()
		end
		member.model:Destroy()
	end
	table.clear(members)
	if crest then
		crest:Destroy()
		crest = nil
	end
	present = false
	setDiag("ChamoisPresent", false)
end

-- ===== Choix de l'emplacement (finitions du 2026-12-11) =====

-- Repère à plat d'un candidat (studs monde ; X le long de l'arête).
local function spotFrame(origin: CFrame, spot: Chamois.CrestSpot): CFrame
	local s = World.StudsPerMeter
	return origin * CFrame.new(spot.x * s, 0, spot.z * s) * CFrame.Angles(0, math.rad(spot.rot * 15), 0)
end

local function refreshSiteFilter()
	local list: { Instance } = {}
	for _, name in { CFG.LocalFolderName, "MET_KidPass", "MET_Wildlife" } do
		local item = Workspace:FindFirstChild(name)
		if item then
			table.insert(list, item)
		end
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(list, other.Character)
		end
	end
	siteParams.FilterDescendantsInstances = list
end

-- Rayon vertical (contrôle) : hauteur, normale, eau ou glace, pièce touchée avant le Terrain. Une pièce invisible
-- (limite, zone, repère) est écartée du filtre et le rayon relancé (au plus 4 fois).
local function probe(at: Vector3): (number?, Vector3?, boolean, boolean)
	local hit: RaycastResult? = nil
	for _ = 1, 4 do
		hit = Workspace:Raycast(
			at + Vector3.new(0, CFG.RayHeightStuds, 0),
			Vector3.new(0, -2 * CFG.RayHeightStuds, 0),
			siteParams
		)
		local found = hit
		if found == nil or found.Instance == Workspace.Terrain then
			break
		end
		local part = found.Instance
		if part:IsA("BasePart") and part.Transparency >= 0.99 then
			siteParams:AddToFilter(part)
		else
			break
		end
	end
	if hit == nil then
		return nil, nil, false, false
	end
	local water = hit.Material == Enum.Material.Water or hit.Material == Enum.Material.Ice
	return hit.Position.Y, hit.Normal, water, hit.Instance ~= Workspace.Terrain
end

-- Pieds des sapins (MET_Map.Forest et dossiers `Trees` des décors de la vallée, posés par BuildMountain, CanQuery
-- coupé : invisibles aux rayons) : une seule passe pour tous les candidats, préfiltre par distance à plat.
local function treesInside(bases: { CFrame }, valleyModel: Instance?): { number }
	local counts: { number } = table.create(#bases, 0)
	local reach = math.sqrt(CFG.CrestHalfLengthStuds ^ 2 + CFG.CrestHalfWidthStuds ^ 2) + CFG.ObstacleMarginStuds
	local function consider(model: Instance)
		if not model:IsA("Model") then
			return
		end
		local at = (model :: Model):GetPivot().Position
		for k, base in bases do
			if Vector2.new(at.X - base.X, at.Z - base.Z).Magnitude <= reach then
				local l = base:PointToObjectSpace(at)
				if ChamoisRules.InFootprint(l.X, l.Z) then
					counts[k] += 1
				end
			end
		end
	end
	local map = Workspace:FindFirstChild(World.MapName)
	local forest = if map then map:FindFirstChild("Forest") else nil
	if forest then
		for _, child in forest:GetChildren() do
			consider(child)
		end
	end
	if valleyModel then
		for _, dressing in valleyModel:GetChildren() do
			local trees = dressing:FindFirstChild("Trees")
			if trees then
				for _, child in trees:GetChildren() do
					consider(child)
				end
			end
		end
	end
	return counts
end

-- Vue dégagée (Terrain seulement) depuis le point le plus proche du front de neige ; nil : sol pas encore chargé.
local function viewClear(origin: CFrame, spot: Chamois.CrestSpot, top: Vector3): boolean?
	local s = World.StudsPerMeter
	local point = ChamoisRules.StationPoint(spot.x, spot.z)
	local foot = groundAt(origin:PointToWorldSpace(Vector3.new(point.X * s, 0, point.Y * s)), CFG.RayHeightStuds)
	if foot == nil then
		return nil
	end
	local eye = foot.Position + Vector3.new(0, CFG.StationEyeStuds, 0)
	local hit = Workspace:Raycast(eye, top - eye, terrainParams)
	return hit == nil or (hit.Position - top).Magnitude <= CFG.CrestHalfWidthStuds
end

-- Mesure des candidats dans l'ordre ; renvoie le repère du 1er valide et son identifiant, sinon nil et "Wait" (sol
-- pas encore chargé sous le candidat préféré) ou "None" (aucun valide).
local function chooseSite(origin: CFrame): (CFrame?, string)
	refreshSiteFilter()
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	local valleyModel = if container then container:FindFirstChild(World.ValleyPrefix .. valley) else nil
	local bases: { CFrame } = {}
	for _, spot in CFG.Crests do
		table.insert(bases, spotFrame(origin, spot))
	end
	local trees = treesInside(bases, valleyModel)
	local notes: { string } = {}
	local waiting = false
	local chosen: CFrame? = nil
	local chosenId = ""
	for k, spot in CFG.Crests do
		local base = bases[k]
		local center, normal, water, blocked = probe(base.Position)
		local ends: { number? } = {}
		for slot, offset in
			{
				Vector3.new(CFG.CrestHalfLengthStuds, 0, 0),
				Vector3.new(-CFG.CrestHalfLengthStuds, 0, 0),
				Vector3.new(0, 0, CFG.CrestHalfWidthStuds),
				Vector3.new(0, 0, -CFG.CrestHalfWidthStuds),
			}
		do
			local y, _, wet, solid = probe(base:PointToWorldSpace(offset))
			ends[slot] = y -- nil : sol absent (SiteCheck -> NoGround)
			water = water or wet
			blocked = blocked or solid
		end
		local view: boolean? = nil
		if center then
			view = viewClear(origin, spot, Vector3.new(base.X, center + 4, base.Z))
		end
		local reason = ChamoisRules.SiteCheck({
			center = center,
			normalY = if normal then normal.Y else nil,
			ends = ends,
			water = water,
			blocked = blocked,
			trees = trees[k],
			view = view,
		})
		table.insert(notes, `{spot.id}:{reason or "ok"}`)
		if reason == nil then
			chosen = base
			chosenId = spot.id
			break
		elseif reason == "NoGround" and siteTries < CFG.SiteWaitTries then
			waiting = true
			break -- ordre de préférence gardé : on attend ce candidat plutôt que de prendre le suivant
		end
	end
	siteReport = table.concat(notes, " ")
	setDiag("ChamoisSiteReport", siteReport)
	if chosen then
		return chosen, chosenId
	end
	return nil, if waiting then "Wait" else "None"
end

local function resetSite()
	site = nil
	siteId = ""
	siteTries = 0
	siteGaveUp = false
	setDiag("ChamoisSite", nil)
end

-- Pose de la crête et des 4 chamois sur le repère `base` ; faux si le terrain n'est pas encore là (nouvel essai).
local function placeHerd(base: CFrame): boolean
	local cTemplate, aTemplate, parent = crestTemplate, chamoisTemplate, folder
	if cTemplate == nil or aTemplate == nil or parent == nil then
		return false
	end
	local hit = groundAt(base.Position, CFG.RayHeightStuds)
	if hit == nil then
		return false
	end
	local ok, copy = pcall(function(): Model
		return cTemplate:Clone()
	end)
	if not ok or copy == nil then
		return false
	end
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
	local tilt, sink = ChamoisRules.CrestFit(hit.Normal)
	local flatRot = base.Rotation
	local up = flatRot.UpVector
	local axis = up:Cross(hit.Normal)
	local tilted = if axis.Magnitude > 1e-4 and tilt > 0
		then CFrame.fromAxisAngle(axis.Unit, tilt) * flatRot
		else flatRot
	local low = bottomOffset(cTemplate)
	copy:PivotTo(CFrame.new(hit.Position) * tilted * CFrame.new(0, -low - sink, 0))
	copy.Parent = parent
	crest = copy
	crestCenter = hit.Position
	uphill = ChamoisRules.Uphill(hit.Normal)
	local markers = copy:FindFirstChild(CFG.MarkersName, true)
	if markers == nil or not markers:IsA("BasePart") then
		warn("[Chamois] Repères Markers introuvables sur la crête : aucun chamois posé")
		present = true
		return true
	end
	markers.Transparency = 1
	for k = 1, CFG.HerdSize do
		local marker = markers:FindFirstChild(CFG.MarkerPrefix .. k)
		if marker and marker:IsA("Attachment") then
			local member = makeMember(aTemplate, marker, markers, parent)
			if member then
				table.insert(members, member)
			end
		end
	end
	present = true
	state = "Graze"
	stateAt = os.clock()
	setDiag("ChamoisPresent", true)
	return true
end

-- ===== États du groupe =====

local function enterState(target: ChamoisRules.State, now: number)
	if target == state then
		return
	end
	local previous = state
	state = target
	stateAt = now
	setDiag("ChamoisState", target)
	if target == "Flee" then
		local root = rootPart()
		local from = if root then root.Position else crestCenter
		returnDelay = ChamoisRules.ReturnDelay(rng:NextNumber())
		for _, member in members do
			local away = Vector2.new(member.position.X - from.X, member.position.Z - from.Z)
			local spread = math.rad((rng:NextNumber() * 2 - 1) * CFG.FleeSpreadDegrees)
			member.dir = ChamoisRules.FleeDirection(away, uphill, spread)
			member.delay = if member.guard then 0 else rng:NextNumber() * CFG.FleeStaggerSeconds
			member.fleeT = 0
			member.out = false
		end
	elseif target == "Startle" then
		returnDelay = ChamoisRules.ReturnDelay(rng:NextNumber())
	elseif target == "Gone" then
		for _, member in members do
			member.out = true
			stopTracks(member)
			setAlpha(member, 1)
		end
	elseif target == "Graze" and previous == "Gone" then
		-- Retour sur la crête : à sa place, en fondu.
		for _, member in members do
			member.position = member.home.Position
			member.rotation = member.home.Rotation
			member.model:PivotTo(member.home)
			member.out = false
			member.fleeT = 0
			member.current = {}
			writePose(member, if member.guard then "Alert" else "Graze", 0, 0, true)
		end
	end
end

local function nearestDistance(rootPos: Vector3?): number
	if rootPos == nil then
		return math.huge
	end
	if state == "Gone" or #members == 0 then
		return (rootPos - crestCenter).Magnitude
	end
	local best = math.huge
	for _, member in members do
		best = math.min(best, (member.position - rootPos).Magnitude)
	end
	return best
end

-- Fuite d'un chamois (par image).
local function stepFlee(member: Member, dt: number, rootPos: Vector3?, animate: boolean)
	if member.out then
		return
	end
	local before = member.fleeT
	member.fleeT += dt
	if member.fleeT < member.delay then
		playMode(member, "Alert")
		if animate and usesFallback(member, "Alert") then
			writePose(member, "Alert", member.fleeT, dt, false)
		end
		return
	end
	playMode(member, "Flee")
	local run = member.fleeT - member.delay
	local move = member.dir * CFG.FleeSpeed * dt
	local x, z = member.position.X + move.X, member.position.Z + move.Y
	local y = member.position.Y
	local hit = groundAt(Vector3.new(x, y, z), 60)
	if hit then
		if hit.Position.Y > y then
			y = hit.Position.Y
		else
			y += (hit.Position.Y - y) * ChamoisRules.Approach(CFG.GroundRate, dt)
		end
	end
	member.position = Vector3.new(x, y, z)
	local look = Vector3.new(member.dir.X, 0, member.dir.Y)
	local target = CFrame.lookAt(Vector3.zero, look)
	member.rotation = member.rotation:Lerp(target, ChamoisRules.Approach(CFG.TurnRate, dt))
	member.model:PivotTo(CFrame.new(member.position) * member.rotation)
	if usesFallback(member, "Flee") then
		if animate then
			writePose(member, "Flee", run, dt, false)
		end
		for _, which in ChamoisRules.HoofEvents(math.max(0, before - member.delay), run) do
			hoof(member, which)
		end
	end
	if rootPos and (member.position - rootPos).Magnitude > CFG.VanishStuds then
		member.out = true
		stopTracks(member)
		setAlpha(member, 1)
	end
end

local function step(dt: number)
	local now = os.clock()
	local index = player:GetAttribute(ATTR.ValleyIndex)
	local wanted = if typeof(index) == "number" then index else 0
	if wanted ~= valley then
		clearHerd()
		resetSite()
		valley = wanted
	end
	local camera = Workspace.CurrentCamera
	local cameraPos = if camera then camera.CFrame.Position else nil
	local root = rootPart()
	local rootPos = if root then root.Position else nil
	local busy = state == "Flee" or state == "Startle" or state == "Fade"
	local fadingIn = state == "Graze" and now - stateAt < CFG.AppearSeconds
	local near = present
		and ChamoisRules.ShouldAnimate(
			if cameraPos then (cameraPos - crestCenter).Magnitude else nil,
			nearestDistance(rootPos)
		)
	if not busy and not near and not fadingIn and now < checkAt then
		return
	end
	if not busy and not near then
		checkAt = now + CFG.CheckSeconds
	end
	-- Pose ou retrait de la crête.
	if valley <= 0 then
		return
	end
	local origin = originOf(valley)
	if origin == nil then
		return
	end
	if siteGaveUp and override == nil then
		return
	end
	local spot = if override
		then (override :: CFrame).Position
		elseif site then (site :: CFrame).Position
		else spotFrame(origin, CFG.Crests[1]).Position
	local cameraFlat = if cameraPos then Vector2.new(cameraPos.X - spot.X, cameraPos.Z - spot.Z).Magnitude else nil
	local want = ChamoisRules.ShouldBePresent(present, cameraFlat)
	if want and not present then
		if now < retryAt then
			return
		end
		retryAt = now + 1
		local base = override or site
		if base == nil then
			siteTries += 1
			local chosen, id = chooseSite(origin)
			if chosen == nil then
				if id == "None" then
					siteGaveUp = true
					warn(`[Chamois] aucun emplacement valide dans la vallée {valley} : pas de chamois ({siteReport})`)
				end
				setDiag("ChamoisSite", id)
				return
			end
			site, siteId = chosen, id
			setDiag("ChamoisSite", id)
			base = chosen
		end
		if base and placeHerd(base) then
			retryAt = 0
		end
		return
	elseif not want and present then
		clearHerd()
		return
	end
	if not present then
		return
	end
	-- États du groupe.
	local speed = if root
		then Vector2.new(root.AssemblyLinearVelocity.X, root.AssemblyLinearVelocity.Z).Magnitude
		else 0
	local allOut = true
	for _, member in members do
		if not member.out then
			allOut = false
		end
	end
	local reduced = SnowLifeController.IsReducedMotion()
	local nextState = ChamoisRules.Next(state, {
		distance = nearestDistance(rootPos),
		running = ChamoisRules.IsRunning(speed),
		reduced = reduced,
		elapsed = now - stateAt,
		allOut = allOut and #members > 0,
		returnDelay = returnDelay,
	})
	enterState(nextState, now)
	local elapsed = now - stateAt
	for _, member in members do
		if state == "Flee" then
			stepFlee(member, dt, rootPos, near)
		elseif state == "Gone" then
			continue
		else
			local mode: Mode = if state == "Graze" and not member.guard then "Graze" else "Alert"
			if near then
				playMode(member, mode)
				if usesFallback(member, mode) then
					writePose(member, mode, now, dt, false)
				end
			elseif member.mode ~= nil then
				stopTracks(member)
			end
			if state == "Fade" then
				setAlpha(member, elapsed / CFG.FadeSeconds)
			elseif state == "Graze" and member.alpha > 0 then
				setAlpha(member, 1 - math.clamp(elapsed / CFG.AppearSeconds, 0, 1))
			end
		end
	end
	setDiag("ChamoisFallback", #members > 0 and usesFallback(members[1], "Graze"))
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
	local root = rootPart()
	if command == "Here" and root then
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
		local at = root.Position + flat * 45
		override = CFrame.lookAt(at, at + flat:Cross(Vector3.yAxis)) -- crête en travers du regard
		clearHerd()
		print("[Chamois] crête posée devant le joueur (Studio) ; « Home » pour la remettre à sa place")
	elseif command == "Home" then
		override = nil
		clearHerd()
		resetSite()
		print("[Chamois] crête remise à sa place (nouveau choix parmi Config/Chamois.Crests)")
	elseif command == "Site" then
		override = nil
		clearHerd()
		resetSite()
		local origin = if valley > 0 then originOf(valley) else nil
		if origin then
			siteTries = CFG.SiteWaitTries -- bilan complet tout de suite : sol absent compté comme refus
			local chosen, id = chooseSite(origin)
			siteTries = 0
			local verdict = if chosen then id else "aucun (un nouvel essai suivra)"
			print(`[Chamois] emplacement retenu : {verdict} ; candidats : {siteReport}`)
		else
			print("[Chamois] pas de vallée : aucun emplacement mesuré")
		end
		retryAt = 0
	elseif command == "Flee" then
		if present then
			enterState("Flee", os.clock())
		end
	elseif command == "Return" then
		if present and state == "Gone" then
			returnDelay = 0
			stateAt = os.clock() - CFG.ReturnSeconds * 2
		end
	elseif command == "Dump" then
		print(
			`[Chamois] drapeau {Features.Chamois} ; vallée {valley} ; posé {present} ; état {state} ; {#members} chamois ;`
				.. ` crête {crestCenter} ; emplacement {if siteGaveUp then "None" elseif site then siteId else "Wait"}`
				.. ` ({siteReport}) ; repli {#members > 0 and usesFallback(members[1], "Graze")} ;`
				.. ` niveau {SnowLifeController.GetLevel()} ; mouvements réduits {SnowLifeController.IsReducedMotion()}`
		)
	else
		warn(`[Chamois] commande inconnue : {tostring(command)} (Here, Home, Site, Flee, Return, Dump)`)
	end
end

-- ===== Cycle de vie =====

function ChamoisController.Init() end

function ChamoisController.Start()
	if not Features.Chamois then
		return
	end
	local assets = ReplicatedStorage:WaitForChild(CFG.AssetsFolder, 30)
	local animals = if assets then assets:WaitForChild(CFG.AnimalsFolder, 30) else nil
	local c = if animals then animals:WaitForChild(CFG.CrestModel, 30) else nil
	local a = if animals then animals:WaitForChild(CFG.ChamoisModel, 30) else nil
	if c == nil or not c:IsA("Model") or a == nil or not a:IsA("Model") then
		warn("[Chamois] Modèles MET_Animal_ChamoisCrest / MET_Animal_ChamoisLive introuvables : aucun chamois")
		return
	end
	crestTemplate = c
	chamoisTemplate = a
	local made = Instance.new("Folder")
	made.Name = CFG.LocalFolderName
	made.Parent = Workspace
	folder = made
	buildEffects(made)
	setDiag("ChamoisState", state)
	script:GetAttributeChangedSignal("Command"):Connect(onCommand)
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(step, dt)
		if not ok then
			warn(`[Chamois] {err}`)
		end
	end)
end

return ChamoisController
