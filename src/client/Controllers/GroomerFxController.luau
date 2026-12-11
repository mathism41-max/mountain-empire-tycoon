--!strict
-- GroomerFxController : dameuse réaliste côté client (DEC-102, DEC-103) : neige soulevée devant la lame, traces de damage striées derrière la fraise (anneau de segments réutilisés, effacement lent), phares, gyrophares, son du moteur et bip de recul, Lina au volant ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Aucune donnée envoyée, rien ne change côté serveur. Appelé par GroomerController sur la COPIE LISSÉE de chaque
--   dameuse en route (la sienne et celles des autres joueurs) : Attach à la création de la copie, Step à chaque image
--   (après la pose), Detach avant sa destruction. Règles pures : Utilities/GroomerFxRules ; valeurs : Config/GroomerFx.
-- - Repères optionnels du modèle de l'Art (Attachment ou BasePart, n'importe où dans la dameuse) : `Blade` (devant de
--   la lame), `Tiller` (arrière de la fraise), `Headlight_*` (phares, regard vers l'avant), `Beacon_*` (gyrophares),
--   `DriverSeat` (hanches du conducteur, déjà exigé par BuildingModels.CreateGroomer). Absents : positions déduites de
--   la boîte de la machine (avant -Z) et des pièces « Cabin » / « Beacon » de la greybox ; petites lentilles posées.
-- - Détail selon la distance de la caméra (GroomerFxRules.Detail) : « Near » tout ; « Mid » lumières fixes et traces ;
--   « Off » rien (particules, sons et lumières coupés). Budget : 2 émetteurs, 4 lumières, 2 sons, ≤ 40 segments par
--   dameuse (anneau gardé par propriétaire d'une session à l'autre).
-- - « Réduire les mouvements » (CinematicController.IsReducedMotion) : gyrophares en lueur fixe, sans rotation ; pas de
--   paquets de neige qui roulent. Effets d'action coupés (Paramètres) : aucune particule. Éclairage en mode bas
--   (LightingController.GetLevel) : aucune SpotLight, verres allumés seulement.
-- - Traces : segments plats posés sur la piste (rayon vers le sol) tous les TrailSegmentStuds (16 pour les bandes de
--   l'Art Tracks_W*), en anneau ; chaque segment tenu TrailHoldSeconds puis effacé en TrailFadeSeconds, ou plus tôt si
--   la neige de la piste s'use (attribut SnowQuality de Slope_<id>). Repli sans modèle de l'Art : bande neige + stries
--   fines (côtelé), sans stries en mode performance ou traces coupées. Mis à jour TrailFadeHz fois par seconde.
--   Remplace la bande de GroomerKitController (QA M2), qui ne couvrait que L1..L4.
-- - Son : Sound classique (l'API audio demande SoundService.DefaultListenerLocation, réglage de la place : accord du
--   créateur), dans le groupe « MET_Effects » de UI/Feedback s'il existe (curseur Effets du joueur).
--
-- API (GroomerController) :
--   GroomerFxController.Attach(copy: Model, source: Model)
--   GroomerFxController.Step(copy: Model, source: Model, dt: number)
--   GroomerFxController.Detach(copy: Model)
--   GroomerFxController.GetDebug(): { [string]: any }   -- Play : dameuses suivies, segments, détail (aussi en
--                                                        attributs Fx* de ce module, une fois par seconde)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local GroomerFx = require(Config:WaitForChild("GroomerFx"))
local GroomerFxRules = require(Utilities:WaitForChild("GroomerFxRules"))
local GroomerKitRules = require(Utilities:WaitForChild("GroomerKitRules"))
local GroomerRules = require(Utilities:WaitForChild("GroomerRules"))
local NewStart = require(Config:WaitForChild("NewStart"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local SettingsRules = require(Utilities:WaitForChild("SettingsRules"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local LightingController = require(script.Parent:WaitForChild("LightingController"))
local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type Detail = GroomerFxRules.Detail

type Lens = { part: BasePart, color: Color3, material: Enum.Material, owned: boolean }

type Lamp = {
	attachment: Attachment,
	base: CFrame, -- repère de l'Attachment au repos (dans la pièce porteuse)
	light: SpotLight,
	lens: Lens?,
}

type Segment = {
	root: Instance,
	parts: { BasePart },
	offsets: { CFrame },
	bases: { number },
	fixedLength: boolean, -- modèle de l'Art (16 studs) : longueur non modifiée
	placedAt: number,
	slope: Instance?,
	quality: number?,
	fade: number,
	shown: boolean,
}

type Trail = {
	owner: number,
	width: number,
	model: string?,
	segmentStuds: number,
	count: number,
	ring: { Segment },
	nextIndex: number,
	last: Vector3?,
	attached: boolean,
}

type Entry = {
	copy: Model,
	source: Model,
	owner: number,
	carrier: BasePart,
	folder: Model, -- lentilles et Lina (dans la copie : suivent PivotTo)
	tillerOffset: CFrame, -- repère du pivot
	powder: ParticleEmitter,
	chunks: ParticleEmitter,
	headlights: { Lamp },
	beacons: { Lamp },
	engine: Sound?,
	beep: Sound?,
	beepAt: number,
	lina: Model?,
	linaRig: R15Rig.Rig?, -- DEC-115 : Lina en vrai R15 (clip Sit), nil pour les replis
	linaOffset: CFrame,
	linaShown: boolean,
	lastPos: Vector3?,
	forward: number, -- vitesse lissée vers l'avant (studs/s, négative en marche arrière)
	speed: number, -- vitesse lissée (studs/s)
	detail: Detail,
	headOn: boolean?,
	glassOn: boolean?,
	beaconMode: string?,
	powderRate: number,
	chunkRate: number,
	litAt: number,
	lit: boolean,
}

local TRAILS_FOLDER = "MET_GroomerTrails"
local FX_FOLDER = "MET_GroomerFx"
local SNOW_COLOR = Color3.fromHex("F4F7FB")
local GROOMED_COLOR = Color3.fromHex("F7FAFF")
local RIB_COLOR = Color3.fromHex("D3DDE8")
local HEADLIGHT_COLOR = Color3.fromHex("FFF1D6")
local BEACON_COLOR = Color3.fromHex("FF9A1F")
local LENS_OFF_COLOR = Color3.fromHex("8A8F96")
local PARTICLE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds" -- texture intégrée au moteur Roblox
local SLAB = 0.2 -- studs : épaisseur de la bande de repli
local LIT_SECONDS = 1 -- s entre deux lectures de l'heure (phares)
local SPEED_SMOOTH = 5

local GroomerFxController = {}

local entries: { [Model]: Entry } = {}
local trails: { [number]: Trail } = {}
local style: GroomerFxRules.Style = "Particles"
local reducedEffects = false
local tracksSetting: number = 1
local ribs = GroomerFx.TrailRibs
local reducedMotion = false
local lowLighting = false
local statusAt = 0
local fadeAt = 0

-- ===== Réglages =====

local function readSettings()
	local ok, settings = pcall(SettingsController.Get)
	if not ok or typeof(settings) ~= "table" then
		return
	end
	local s = settings :: any
	local graphics = if s.perf
		then SettingsRules.PresetGraphics(SettingsRules.Enums.Preset.Low, s.graphics)
		else SettingsRules.PresetGraphics(s.preset, s.graphics)
	local effective = graphics or s.graphics
	tracksSetting = if typeof(effective) == "table" and typeof(effective.tracks) == "number"
		then effective.tracks
		else 1
	style = GroomerKitRules.SprayStyle(s.comfort.visualEffects, s.perf)
	reducedEffects = s.comfort.visualEffects == 1
	ribs = if s.perf == true or tracksSetting == 0 then 0 else GroomerFx.TrailRibs
end

-- Lu au plus une fois par seconde (réduire les mouvements, éclairage en mode bas).
local function refreshStatus(now: number)
	if now < statusAt then
		return
	end
	statusAt = now + 1
	local okMotion, motion = pcall(CinematicController.IsReducedMotion)
	reducedMotion = okMotion and motion == true
	local okLevel, level = pcall(LightingController.GetLevel)
	lowLighting = okLevel and level == "Low"
end

-- ===== Repères =====

local function worldOf(instance: Instance): CFrame?
	if instance:IsA("Attachment") then
		return instance.WorldCFrame
	elseif instance:IsA("BasePart") then
		return instance.CFrame
	end
	return nil
end

local function marker(model: Model, name: string): Instance?
	local found = model:FindFirstChild(name, true)
	if found and (found:IsA("Attachment") or found:IsA("BasePart")) then
		return found
	end
	return nil
end

local function markersWithPrefix(model: Model, prefix: string): { Instance }
	local list: { Instance } = {}
	for _, d in model:GetDescendants() do
		if (d:IsA("Attachment") or d:IsA("BasePart")) and string.sub(d.Name, 1, #prefix) == prefix then
			table.insert(list, d)
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

-- Boîte des pièces de la machine dans le repère du pivot (pièces du kit et dossier des effets exclus).
local function boxOf(model: Model, pivot: CFrame): (Vector3, Vector3)
	local low = Vector3.one * math.huge
	local high = -Vector3.one * math.huge
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and not d:FindFirstAncestor(GroomerKitRules.ContainerName) then
			local cf = pivot:ToObjectSpace(d.CFrame)
			local half = d.Size / 2
			local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
			local extent = Vector3.new(
				math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
				math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
				math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z
			)
			low = low:Min(cf.Position - extent)
			high = high:Max(cf.Position + extent)
		end
	end
	if low.X > high.X then
		return Vector3.new(-6.5, 0, -12), Vector3.new(6.5, 11, 12.5)
	end
	return low, high
end

local function inert(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
end

local function newPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	inert(part)
	part.Parent = parent
	return part
end

-- Attachment dans la pièce porteuse au repère monde `world`.
local function attachAt(carrier: BasePart, name: string, world: CFrame): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = carrier.CFrame:ToObjectSpace(world)
	attachment.Parent = carrier
	return attachment
end

local function lensOf(part: BasePart): Lens
	return { part = part, color = part.Color, material = part.Material, owned = false }
end

local function setLens(lens: Lens?, on: boolean, color: Color3)
	if lens == nil or lens.part.Parent == nil then
		return
	end
	lens.part.Material = if on then Enum.Material.Neon else lens.material
	lens.part.Color = if on then color else lens.color
end

local function newLamp(
	carrier: BasePart,
	name: string,
	world: CFrame,
	color: Color3,
	range: number,
	angle: number,
	lens: Lens?
): Lamp
	local attachment = attachAt(carrier, name, world)
	local light = Instance.new("SpotLight")
	light.Name = name
	light.Color = color
	light.Range = range
	light.Angle = angle
	light.Brightness = 0
	light.Shadows = false
	light.Face = Enum.NormalId.Front
	light.Enabled = false
	light.Parent = attachment
	return { attachment = attachment, base = attachment.CFrame, light = light, lens = lens }
end

-- ===== Particules =====

local function newEmitter(attachment: Attachment, chunks: boolean): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = if chunks then "MET_BladeChunks" else "MET_BladePowder"
	emitter.Texture = PARTICLE_TEXTURE
	emitter.EmissionDirection = Enum.NormalId.Front
	emitter.Color = ColorSequence.new(SNOW_COLOR)
	emitter.LightInfluence = 1
	emitter.Rate = 0
	emitter.Enabled = true
	if chunks then
		-- Petits paquets qui roulent devant la lame : denses, lents, qui tournent et retombent.
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 0.35) })
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.8, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(0.8, 1.4)
		emitter.Speed = NumberRange.new(2, 4)
		emitter.SpreadAngle = Vector2.new(35, 10)
		emitter.Acceleration = Vector3.new(0, -14, 0)
		emitter.Drag = 1.5
		emitter.RotSpeed = NumberRange.new(-220, 220)
		emitter.Rotation = NumberRange.new(0, 360)
	else
		-- Poudre soulevée par la lame : légère, vers l'avant et le haut, qui retombe.
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(0.5, 1.1)
		emitter.Speed = NumberRange.new(3, 7)
		emitter.SpreadAngle = Vector2.new(60, 18)
		emitter.Acceleration = Vector3.new(0, -9, 0)
		emitter.Drag = 2
		emitter.RotSpeed = NumberRange.new(-40, 40)
	end
	emitter.Parent = attachment
	return emitter
end

-- ===== Son =====

local function effectsGroup(): SoundGroup?
	local group = SoundService:FindFirstChild("MET_Effects")
	return if group and group:IsA("SoundGroup") then group else nil
end

local function newSound(attachment: Attachment, name: string, id: string, looped: boolean): Sound?
	if id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = looped
	sound.Volume = 0
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = GroomerFx.EngineRollOff
	sound.SoundGroup = effectsGroup()
	sound.Parent = attachment
	return sound
end

-- ===== Lina au volant =====

local function hasGlass(model: Model): boolean
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local name = d.Name
			if
				d.Material == Enum.Material.Glass
				or string.find(name, "Glass", 1, true)
				or string.find(name, "Window", 1, true)
			then
				return true
			end
		end
	end
	return false
end

-- Silhouette assise en blocs (pivot aux hanches, face -Z), si le modèle de l'Art manque.
local function blockLina(): Model
	local model = Instance.new("Model")
	model.Name = "MET_GroomerLina"
	local c = GroomerFx.LinaColors
	local hips = CFrame.identity
	local function add(name: string, size: Vector3, offset: CFrame, color: Color3): Part
		local part = newPart(model, name, size, hips * offset, color)
		part.Material = Enum.Material.Fabric
		return part
	end
	add("Torso", Vector3.new(1.8, 2, 1), CFrame.new(0, 1.1, 0.1), c.coat)
	add("Head", Vector3.new(1.1, 1.15, 1.1), CFrame.new(0, 2.7, 0.05), c.skin).Material = Enum.Material.SmoothPlastic
	add("Hair", Vector3.new(1.15, 0.9, 0.35), CFrame.new(0, 2.6, 0.55), c.hair)
	add("Beanie", Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, 3.4, 0.05), c.hat)
	for _, side in { -1, 1 } do
		local suffix = if side < 0 then "L" else "R"
		add(`Thigh{suffix}`, Vector3.new(0.8, 0.75, 1.8), CFrame.new(side * 0.48, 0, -0.75), c.pants)
		add(`Shin{suffix}`, Vector3.new(0.75, 1.4, 0.8), CFrame.new(side * 0.48, -0.7, -1.6), c.pants)
		add(`Arm{suffix}`, Vector3.new(0.6, 0.6, 1.7), CFrame.new(side * 1.15, 1.35, -0.75), c.coat)
	end
	local wheelAt = CFrame.new(0, 1.4, -1.75) * CFrame.Angles(math.rad(-30), 0, 0)
	add("Wheel", Vector3.new(1.5, 1.5, 0.15), wheelAt, Color3.fromHex("2A2A2E"))
	return model
end

-- Règle du créateur (DEC-115, rappelée le 2026-12-10) : Lina est un vrai personnage Roblox R15 (gabarit nommé
-- « Lina »), ASSISE (clip Sit) : pivot du modèle = coussin du siège (racine à seatHeight au-dessus), face -Z comme
-- le modèle de l'Art ; sans skis. Repli : modèle de l'Art, puis silhouette en blocs.
local function newLinaRig(): (Model?, R15Rig.Rig?)
	local rig = R15Rig.NewNamed("Lina")
	if rig == nil then
		return nil, nil
	end
	R15Rig.RemoveSkis(rig)
	local holder = rig.holder
	holder.PrimaryPart = rig.root
	rig.root.PivotOffset = CFrame.new(0, -rig.seatHeight, 0)
	holder.Name = "MET_GroomerLina"
	return holder, rig
end

local function newLina(): (Model, R15Rig.Rig?)
	local model, rig = newLinaRig()
	if model then
		return model, rig
	end
	local asset = BuildingModels.FindAsset(GroomerFx.LinaModel)
	if asset then
		local ok, copy = pcall(function(): Instance
			return asset:Clone()
		end)
		if ok and copy and copy:IsA("Model") then
			for _, d in copy:GetDescendants() do
				if d:IsA("BasePart") then
					inert(d)
				elseif d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				end
			end
			copy.Name = "MET_GroomerLina"
			return copy, nil
		end
	end
	return blockLina(), nil
end

-- ===== Traces =====

local function trailsFolder(): Folder
	local folder = Workspace:FindFirstChild(TRAILS_FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = TRAILS_FOLDER
	created.Parent = Workspace
	return created
end

local function groundAt(center: Vector3, up: Vector3): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { trailsFolder() }
	if Workspace.CurrentCamera then
		table.insert(ignore, Workspace.CurrentCamera)
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignore, other.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(center + up * 6, -up * 14, params)
	if hit then
		return hit.Position, hit.Normal
	end
	return center, up
end

local function newSegment(trail: Trail): Segment
	local asset: Instance? = nil
	if trail.model then
		for _, path in GroomerKitRules.AssetPaths(trail.model) do
			asset = BuildingModels.FindAsset(path)
			if asset then
				break
			end
		end
	end
	local segment: Segment = {
		root = nil :: any,
		parts = {},
		offsets = {},
		bases = {},
		fixedLength = false,
		placedAt = 0,
		slope = nil,
		quality = nil,
		fade = 1,
		shown = false,
	}
	if asset and asset:IsA("Model") then
		local copy = asset:Clone() :: Model
		local pivot = copy:GetPivot()
		for _, d in copy:GetDescendants() do
			if d:IsA("BasePart") then
				inert(d)
				table.insert(segment.parts, d)
				table.insert(segment.offsets, pivot:ToObjectSpace(d.CFrame))
				table.insert(segment.bases, d.Transparency)
			elseif d:IsA("Script") or d:IsA("LocalScript") then
				d:Destroy()
			end
		end
		segment.root = copy
		segment.fixedLength = true
		return segment
	end
	-- Repli : bande de neige damée + stries fines (côtelé).
	local model = Instance.new("Model")
	model.Name = "MET_GroomerTrail"
	local length = trail.segmentStuds
	local base = newPart(model, "Band", Vector3.new(trail.width, SLAB, length), CFrame.identity, GROOMED_COLOR)
	base.Material = Enum.Material.Snow
	table.insert(segment.parts, base)
	table.insert(segment.offsets, CFrame.new(0, SLAB / 2 - 0.04, 0))
	table.insert(segment.bases, GroomerFx.TrailBaseAlpha)
	for _, x in GroomerFxRules.RibOffsets(trail.width - 0.6, ribs) do
		local rib = newPart(
			model,
			"Rib",
			Vector3.new(GroomerFx.TrailRibWidth, GroomerFx.TrailRibHeight, length),
			CFrame.identity,
			RIB_COLOR
		)
		rib.Material = Enum.Material.Snow
		table.insert(segment.parts, rib)
		table.insert(segment.offsets, CFrame.new(x, SLAB - 0.04 + GroomerFx.TrailRibHeight / 2, 0))
		table.insert(segment.bases, GroomerFx.TrailBaseAlpha)
	end
	segment.root = model
	return segment
end

-- Piste du passage en cours du propriétaire (Slope_<id> de sa station) et sa qualité de neige.
local function slopeOf(entry: Entry): (Instance?, number?)
	local owner = Players:GetPlayerByUserId(entry.owner)
	local id = if owner then owner:GetAttribute(ClientContract.PlayerAttributes.GroomerSlope) else nil
	local station = entry.source.Parent
	if typeof(id) ~= "number" or id <= 0 or station == nil then
		return nil, nil
	end
	local slope = station:FindFirstChild(`Slope_{id}`)
	local quality = if slope then slope:GetAttribute(ClientContract.SlopeAttributes.SnowQuality) else nil
	return slope, if typeof(quality) == "number" then quality else nil
end

local function placeSegment(entry: Entry, trail: Trail, from: Vector3, to: Vector3, up: Vector3)
	local length = (to - from).Magnitude
	if length < 1e-3 then
		return
	end
	local ground, normal = groundAt((from + to) / 2, up)
	local along = (to - from) / length
	local flat = along - normal * along:Dot(normal)
	if flat.Magnitude < 1e-3 then
		return
	end
	local origin = ground + normal * 0.05
	local frame = CFrame.lookAt(origin, origin + flat.Unit, normal)
	local index = trail.nextIndex
	local segment = trail.ring[index]
	if segment == nil then
		segment = newSegment(trail)
		trail.ring[index] = segment
	end
	trail.nextIndex = GroomerFxRules.RingNext(index, trail.count)
	local cframes = table.create(#segment.parts)
	for i, part in segment.parts do
		if not segment.fixedLength then
			-- Raccord sans trou : un peu plus long que l'écart réel.
			part.Size = Vector3.new(part.Size.X, part.Size.Y, length + 0.3)
		end
		part.Transparency = segment.bases[i]
		cframes[i] = frame * segment.offsets[i]
	end
	Workspace:BulkMoveTo(segment.parts, cframes, Enum.BulkMoveMode.FireCFrameChanged)
	segment.placedAt = os.clock()
	segment.slope, segment.quality = slopeOf(entry)
	segment.fade = 0
	if not segment.shown then
		segment.shown = true
		segment.root.Parent = trailsFolder()
	end
end

local function trailFor(entry: Entry): Trail
	local width = GroomerKitRules.BandWidth(entry.source:GetAttribute(ClientContract.GroomerAttributes.BandStuds))
	local model = GroomerKitRules.BandModel(width)
	local bandWidth = width or GroomerRules.BaseBandStuds
	local segmentStuds = if model then GroomerKitRules.SegmentLength else GroomerFx.TrailSegmentStuds
	local current = trails[entry.owner]
	if current and current.width == bandWidth and current.model == model then
		current.count = math.max(#current.ring, GroomerFxRules.TrailSegments(tracksSetting, segmentStuds))
		current.last = nil
		current.attached = true
		return current
	end
	if current then
		for _, segment in current.ring do
			segment.root:Destroy()
		end
	end
	local trail: Trail = {
		owner = entry.owner,
		width = bandWidth,
		model = model,
		segmentStuds = segmentStuds,
		count = GroomerFxRules.TrailSegments(tracksSetting, segmentStuds),
		ring = {},
		nextIndex = 1,
		last = nil,
		attached = true,
	}
	trails[entry.owner] = trail
	return trail
end

-- Effacement lent des traces (TrailFadeHz fois par seconde) ; anneau vide et dameuse rentrée : traces détruites.
local function stepFade(now: number)
	if now < fadeAt then
		return
	end
	fadeAt = now + 1 / GroomerFx.TrailFadeHz
	for owner, trail in trails do
		local visible = 0
		for _, segment in trail.ring do
			if segment.shown then
				local quality: number? = nil
				if segment.slope and segment.slope.Parent then
					local value = segment.slope:GetAttribute(ClientContract.SlopeAttributes.SnowQuality)
					quality = if typeof(value) == "number" then value else nil
				end
				local fade = GroomerFxRules.TrailFade(now - segment.placedAt, segment.quality, quality)
				if fade >= 1 then
					segment.shown = false
					segment.root.Parent = nil
				else
					visible += 1
					if math.abs(fade - segment.fade) >= 0.02 then
						segment.fade = fade
						for i, part in segment.parts do
							part.Transparency = GroomerFxRules.TrailTransparency(segment.bases[i], fade)
						end
					end
				end
			end
		end
		if visible == 0 and not trail.attached then
			for _, segment in trail.ring do
				segment.root:Destroy()
			end
			trails[owner] = nil
		end
	end
end

-- ===== Dameuse en route =====

function GroomerFxController.Attach(copy: Model, source: Model)
	GroomerFxController.Detach(copy)
	local carrier = copy.PrimaryPart or copy:FindFirstChildWhichIsA("BasePart", true)
	local owner = source:GetAttribute(ClientContract.GroomerAttributes.OwnerUserId)
	if carrier == nil or typeof(owner) ~= "number" then
		return
	end
	local pivot = copy:GetPivot()
	local low, high = boxOf(copy, pivot)
	local width, height, length = high.X - low.X, high.Y - low.Y, high.Z - low.Z
	local folder = Instance.new("Model")
	folder.Name = FX_FOLDER

	-- Lame (avant, -Z) : neige soulevée.
	local bladeMarker = marker(copy, "Blade")
	local bladeWorld = if bladeMarker then worldOf(bladeMarker) else nil
	local bladeLocal = if bladeWorld
		then pivot:ToObjectSpace(bladeWorld).Position + Vector3.new(0, 0.4, -0.8)
		else Vector3.new(0, low.Y + 1.2, low.Z - 0.3)
	-- Regard de l'émetteur : vers l'avant (-Z) et un peu vers le haut.
	local bladeFrame = pivot * CFrame.new(bladeLocal) * CFrame.Angles(math.rad(30), 0, 0)
	local bladeAttachment = attachAt(carrier, "MET_BladeFx", bladeFrame)

	-- Fraise (arrière, +Z) : départ de la trace.
	local tillerMarker = marker(copy, "Tiller")
	local tillerWorld = if tillerMarker then worldOf(tillerMarker) else nil
	local tillerOffset = if tillerWorld
		then CFrame.new(pivot:ToObjectSpace(tillerWorld).Position)
		else CFrame.new(0, low.Y, high.Z)

	-- Phares : repères Headlight_*, sinon deux phares en haut de l'avant de la cabine (greybox) ou de la machine.
	local headlights: { Lamp } = {}
	local tilt = CFrame.Angles(math.rad(-GroomerFx.HeadlightTiltDeg), 0, 0)
	local headMarkers = markersWithPrefix(copy, "Headlight_")
	if #headMarkers > 0 then
		for index, found in headMarkers do
			local world = worldOf(found)
			if world and index <= 2 then
				local lens: Lens? = if found:IsA("BasePart") then lensOf(found :: BasePart) else nil
				table.insert(
					headlights,
					newLamp(
						carrier,
						`MET_Headlight{index}`,
						world * tilt,
						HEADLIGHT_COLOR,
						GroomerFx.HeadlightRange,
						GroomerFx.HeadlightAngle,
						lens
					)
				)
			end
		end
	else
		local cabin = copy:FindFirstChild("Cabin", true)
		local frontZ = low.Z + 0.25 * length
		if cabin and cabin:IsA("BasePart") then
			frontZ = pivot:ToObjectSpace(cabin.CFrame).Position.Z - cabin.Size.Z / 2
		end
		for index, side in { -1, 1 } do
			local at = pivot * CFrame.new(side * width * 0.22, low.Y + 0.85 * height, frontZ - 0.2)
			local lensPart = newPart(folder, `HeadlightLens{index}`, Vector3.new(1, 0.55, 0.3), at, LENS_OFF_COLOR)
			local lens: Lens = { part = lensPart, color = LENS_OFF_COLOR, material = lensPart.Material, owned = true }
			table.insert(
				headlights,
				newLamp(
					carrier,
					`MET_Headlight{index}`,
					at * tilt,
					HEADLIGHT_COLOR,
					GroomerFx.HeadlightRange,
					GroomerFx.HeadlightAngle,
					lens
				)
			)
		end
	end

	-- Gyrophares : repères Beacon_*, sinon pièce « Beacon » de la greybox (deux feux à ses bouts), sinon le toit.
	local beacons: { Lamp } = {}
	local beaconMarkers = markersWithPrefix(copy, "Beacon_")
	local function addBeacon(index: number, world: CFrame, lens: Lens?)
		local flat = CFrame.new(world.Position) * (pivot - pivot.Position)
		table.insert(
			beacons,
			newLamp(
				carrier,
				`MET_Beacon{index}`,
				flat,
				BEACON_COLOR,
				GroomerFx.BeaconRange,
				GroomerFx.BeaconAngle,
				lens
			)
		)
	end
	if #beaconMarkers > 0 then
		for index, found in beaconMarkers do
			local world = worldOf(found)
			if world and index <= 2 then
				addBeacon(index, world, if found:IsA("BasePart") then lensOf(found :: BasePart) else nil)
			end
		end
	else
		local bar = copy:FindFirstChild("Beacon", true)
		for index, side in { -1, 1 } do
			local at: CFrame
			if bar and bar:IsA("BasePart") then
				at = bar.CFrame * CFrame.new(side * (bar.Size.X / 2 - 0.5), bar.Size.Y / 2 + 0.35, 0)
			else
				at = pivot * CFrame.new(side * width * 0.3, high.Y + 0.35, low.Z + 0.4 * length)
			end
			local lensPart = newPart(folder, `BeaconLens{index}`, Vector3.new(0.7, 0.7, 0.7), at, BEACON_COLOR)
			lensPart.Shape = Enum.PartType.Cylinder
			lensPart.CFrame = at * CFrame.Angles(0, 0, math.rad(90))
			lensPart.Transparency = 0.15
			local lens: Lens =
				{ part = lensPart, color = Color3.fromHex("B5651D"), material = lensPart.Material, owned = true }
			lensPart.Color = lens.color
			addBeacon(index, at, lens)
		end
	end

	-- Lina au volant (cabine vitrée seulement).
	local lina: Model? = nil
	local linaRig: R15Rig.Rig? = nil
	local linaOffset = CFrame.identity
	local seat = marker(copy, "DriverSeat")
	local seatWorld = if seat then worldOf(seat) else nil
	if seatWorld and hasGlass(copy) then
		lina, linaRig = newLina()
		linaOffset = pivot:ToObjectSpace(CFrame.new(seatWorld.Position) * (pivot - pivot.Position))
	end

	folder.Parent = copy

	local sound = attachAt(carrier, "MET_EngineSound", pivot * CFrame.new(0, low.Y + 0.5 * height, 0))
	local entry: Entry = {
		copy = copy,
		source = source,
		owner = owner,
		carrier = carrier,
		folder = folder,
		tillerOffset = tillerOffset,
		powder = newEmitter(bladeAttachment, false),
		chunks = newEmitter(bladeAttachment, true),
		headlights = headlights,
		beacons = beacons,
		engine = newSound(sound, "MET_GroomerEngine", GroomerFx.EngineSoundId, true),
		beep = newSound(sound, "MET_GroomerBeep", GroomerFx.ReverseSoundId, false),
		beepAt = 0,
		lina = lina,
		linaRig = linaRig,
		linaOffset = linaOffset,
		linaShown = false,
		lastPos = nil,
		forward = 0,
		speed = 0,
		detail = "Off",
		headOn = nil,
		glassOn = nil,
		beaconMode = nil,
		powderRate = -1,
		chunkRate = -1,
		litAt = 0,
		lit = false,
	}
	if entry.engine then
		entry.engine.PlaybackSpeed = GroomerFx.EnginePitchIdle
	end
	if entry.beep then
		entry.beep.Volume = GroomerFx.ReverseVolume
		entry.beep.PlaybackSpeed = GroomerFx.ReversePitch
	end
	entries[copy] = entry
	trailFor(entry)
end

local function setEmitterRate(emitter: ParticleEmitter, current: number, rate: number): number
	if math.abs(rate - current) < 0.5 and not (rate == 0 and current ~= 0) then
		return current
	end
	emitter.Rate = rate
	return rate
end

local function applyHeadlights(entry: Entry, lightOn: boolean, glassOn: boolean)
	if entry.headOn == lightOn and entry.glassOn == glassOn then
		return
	end
	entry.headOn, entry.glassOn = lightOn, glassOn
	for _, lamp in entry.headlights do
		lamp.light.Enabled = lightOn
		lamp.light.Brightness = if lightOn then GroomerFx.HeadlightBrightness else 0
		setLens(lamp.lens, glassOn, HEADLIGHT_COLOR)
	end
end

local function applyBeacons(entry: Entry, mode: GroomerFxRules.BeaconMode, now: number)
	local spin = mode == "Spin" and not lowLighting
	if entry.beaconMode ~= mode then
		entry.beaconMode = mode
		for _, lamp in entry.beacons do
			local on = mode ~= "Off" and not lowLighting
			lamp.light.Enabled = on
			lamp.light.Brightness = if mode == "Spin"
				then GroomerFx.BeaconBrightness
				elseif mode == "Steady" then GroomerFx.BeaconSteadyBrightness
				else 0
			-- Lueur fixe : faisceau tourné vers le bas (halo sur la cabine), sans mouvement.
			lamp.attachment.CFrame = if mode == "Steady"
				then lamp.base * CFrame.Angles(math.rad(-90), 0, 0)
				else lamp.base
			setLens(lamp.lens, mode ~= "Off", BEACON_COLOR)
		end
	end
	if spin then
		for index, lamp in entry.beacons do
			local angle = GroomerFxRules.BeaconAngle(now, index)
			lamp.attachment.CFrame = lamp.base * CFrame.Angles(0, angle, 0) * CFrame.Angles(math.rad(-8), 0, 0)
		end
	end
end

-- Lina connue du propriétaire ? Drapeau éteint : toujours (comportement d'aujourd'hui).
local function linaMet(entry: Entry): boolean
	if not NewStartLayout.IsOn() then
		return true
	end
	local owner = Players:GetPlayerByUserId(entry.owner)
	local chapter = if owner then owner:GetAttribute(ClientContract.PlayerAttributes.StoryChapter) else nil
	return typeof(chapter) == "number" and chapter >= NewStart.LinaDriverFromChapter
end

local function showLina(entry: Entry, show: boolean)
	local lina = entry.lina
	if lina == nil or entry.linaShown == show then
		return
	end
	entry.linaShown = show
	local rig = entry.linaRig
	if show then
		lina:PivotTo(entry.copy:GetPivot() * entry.linaOffset)
		lina.Parent = entry.folder
		if rig then
			R15Rig.Play(rig, "Sit", 1) -- montrée seulement de près (détail « Near ») : budget des visiteurs
		end
	else
		if rig then
			R15Rig.Freeze(rig)
		end
		lina.Parent = nil
	end
end

function GroomerFxController.Step(copy: Model, source: Model, dt: number)
	local entry = entries[copy]
	if entry == nil or dt <= 0 then
		return
	end
	local now = os.clock()
	refreshStatus(now)
	local pivot = copy:GetPivot()
	local position = pivot.Position
	local delta = if entry.lastPos then position - entry.lastPos else Vector3.zero
	entry.lastPos = position
	local blend = math.min(1, dt * SPEED_SMOOTH)
	entry.speed += (delta.Magnitude / dt - entry.speed) * blend
	entry.forward += (delta:Dot(pivot.LookVector) / dt - entry.forward) * blend
	local camera = Workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - position).Magnitude else math.huge
	local detail = GroomerFxRules.Detail(distance)
	entry.detail = detail
	local phase = source:GetAttribute(ClientContract.GroomerAttributes.Phase)

	-- 1. Neige devant la lame (avance seulement, intensité selon la vitesse).
	local working = GroomerFxRules.Working(phase)
	local forward = if working then entry.forward else 0
	entry.powderRate = setEmitterRate(
		entry.powder,
		entry.powderRate,
		GroomerFxRules.BladeRate(forward, GroomerFx.BladeMaxRate, style, detail, reducedEffects)
	)
	local chunkRate = if reducedMotion
		then 0
		else GroomerFxRules.BladeRate(forward, GroomerFx.ChunkMaxRate, style, detail, reducedEffects)
	entry.chunkRate = setEmitterRate(entry.chunks, entry.chunkRate, chunkRate)

	-- 2. Traces derrière la fraise.
	local trail = trails[entry.owner]
	if trail then
		if GroomerFxRules.TrailOn(phase, detail) then
			local rear = (pivot * entry.tillerOffset).Position
			local last = trail.last
			if last == nil then
				trail.last = rear
			elseif (rear - last).Magnitude >= trail.segmentStuds then
				placeSegment(entry, trail, last, rear, pivot.UpVector)
				trail.last = rear
			end
		else
			trail.last = nil -- transfert, fin ou trop loin : aucune bande à travers
		end
	end

	-- 3. Lumières.
	if now >= entry.litAt then
		entry.litAt = now + LIT_SECONDS
		local ok, lit = pcall(LightingController.IsLitAt, position)
		entry.lit = ok and lit == true
	end
	applyHeadlights(entry, GroomerFxRules.Headlights(entry.lit, detail, lowLighting))
	applyBeacons(entry, GroomerFxRules.Beacon(phase, detail, reducedMotion), now)

	-- 4. Son : moteur selon la vitesse, bip de recul.
	local engine = entry.engine
	if engine then
		local pitch, volume = GroomerFxRules.Engine(entry.speed, detail)
		if volume > 0 then
			engine.PlaybackSpeed = pitch
			engine.Volume = volume
			if not engine.IsPlaying then
				engine:Play()
			end
		elseif engine.IsPlaying then
			engine:Stop()
		end
	end
	local beep = entry.beep
	if beep and detail == "Near" and GroomerFxRules.Reversing(entry.forward) and now >= entry.beepAt then
		entry.beepAt = now + GroomerFx.ReverseIntervalSeconds
		beep:Play()
	end

	-- 5. Lina au volant (proche seulement). Nouveau début (NOUVEAU_DEBUT_TEXTES §5 Q3) : conducteur invisible tant que
	-- le propriétaire de la dameuse n'a pas atteint le chapitre de Lina (attribut Player StoryChapter, serveur).
	showLina(entry, detail == "Near" and linaMet(entry))
end

function GroomerFxController.Detach(copy: Model)
	local entry = entries[copy]
	if entry == nil then
		return
	end
	entries[copy] = nil
	entry.powder.Enabled = false
	entry.chunks.Enabled = false
	if entry.engine then
		entry.engine:Stop()
	end
	for _, lamp in entry.headlights do
		lamp.light.Enabled = false
	end
	for _, lamp in entry.beacons do
		lamp.light.Enabled = false
	end
	local trail = trails[entry.owner]
	if trail then
		trail.last = nil
		trail.attached = false -- la trace reste et s'efface d'elle-même (stepFade)
	end
	-- Lentilles et Lina sont dans la copie (détruite par GroomerController) ; repères de l'Art remis à leur aspect.
	for _, list in { entry.headlights, entry.beacons } do
		for _, lamp in list do
			if lamp.lens and not lamp.lens.owned then
				setLens(lamp.lens, false, BEACON_COLOR)
			end
		end
	end
end

function GroomerFxController.GetDebug(): { [string]: any }
	local groomers, segments = 0, 0
	local details: { string } = {}
	for _, entry in entries do
		groomers += 1
		table.insert(details, `{entry.owner}:{entry.detail}:{math.round(entry.forward * 10) / 10}`)
	end
	for _, trail in trails do
		for _, segment in trail.ring do
			if segment.shown then
				segments += 1
			end
		end
	end
	return {
		groomers = groomers,
		segments = segments,
		details = table.concat(details, " "),
		style = style,
		reducedMotion = reducedMotion,
		lowLighting = lowLighting,
		ribs = ribs,
	}
end

-- ===== Cycle de vie =====

function GroomerFxController.Init() end

function GroomerFxController.Start()
	readSettings()
	SettingsController.Changed:Connect(function()
		readSettings()
		for _, entry in entries do
			entry.powderRate, entry.chunkRate = -1, -1
		end
	end)
	-- Diagnostic lisible dans l'Explorer du client en Play (attributs de ce module, une fois par seconde).
	local debugAt = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if next(trails) ~= nil then
			stepFade(now)
		end
		if now >= debugAt then
			debugAt = now + 1
			local info = GroomerFxController.GetDebug()
			script:SetAttribute("FxGroomers", info.groomers)
			script:SetAttribute("FxSegments", info.segments)
			script:SetAttribute("FxDetail", info.details)
			script:SetAttribute("FxStyle", info.style)
			script:SetAttribute("FxReducedMotion", info.reducedMotion)
		end
	end)
end

return GroomerFxController
