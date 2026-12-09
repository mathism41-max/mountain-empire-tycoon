--!strict
-- GroomerKitController : pièces du kit de l'Art sur les dameuses (garées et en route), bande de stries derrière la dameuse en route, gerbe de neige et fumée, d'après les attributs Kit / Steps, BandStuds et Colors ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- QA M2 (2026-12-09, arbitrage du Studio Director : C3 et C4 gardés) ; fiche docs/reports/import-groomer-kit-2026-12-09.md ;
-- règles pures : Utilities/GroomerKitRules (pastilles -> pièces, groupes, ailes, bande, gerbe).
-- - Aucune donnée envoyée, rien ne change côté serveur : tout est LOCAL (pièces sans collision ni requête).
-- - Dameuse garée (enfant « Groomer » de chaque garage de la carte, sa station et celles des autres) : pastilles lues
--   dans l'attribut Steps du garage (ligne commune "Groomer", UpgradeService), couleurs dans son attribut Colors ;
--   ailes repliées, gerbe et buée cachées. Relu toutes les SCAN_SECONDS (reconstruit seulement si la signature change).
-- - Dameuse en route : GroomerController appelle AttachDriving(copie, modèle serveur) à la création de la copie lissée,
--   StepDriving à chaque image (après la pose), Detach avant de la détruire. Pastilles : attribut Kit ; largeur de la
--   bande : BandStuds ; couleurs : Colors (GroomerService). Ailes dépliées pendant le damage (L3, L4), gerbe quand la
--   dameuse avance, fumée du V8 pendant la session, buée montrée puis effacée à la montée en cabine (C3).
-- - Pose : `piece:PivotTo(<pivot de MET_Vehicle_Groomer_A dans cette dameuse>)` (contrat de la fiche ; pivot retrouvé
--   depuis une pièce de la copie « Asset », referenceOf) ; pièces rangées dans le Model « MET_GroomerKit » de la
--   dameuse : BuildingModels.ApplyColors y trouve les _Primary / _Accent (recolorées ici, et par tout ApplyColors
--   ultérieur sur la dameuse).
-- - Modèles absents (pas encore importés) : aucune pièce, aucune erreur ; la bande de stries reste (bande simple de la
--   bonne largeur, matière neige, sans texture) tant que les modèles Tracks_W* manquent. Dameuse greybox (sans
--   « Asset ») : aucune pièce (le kit ne s'aligne que sur le modèle de l'Art), bande gardée.
-- - Réglages : « Traces dans la neige » (longueur de la bande, GroomerKitRules.SegmentsFor) ; effets d'action et mode
--   performance (gerbe en particules, en maillage ou rien, GroomerKitRules.SprayStyle).
--
-- API (GroomerController) :
--   GroomerKitController.AttachDriving(copy: Model, source: Model)
--   GroomerKitController.StepDriving(copy: Model, source: Model, dt: number)
--   GroomerKitController.Detach(copy: Model)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local GroomerKitRules = require(Utilities:WaitForChild("GroomerKitRules"))
local SettingsRules = require(Utilities:WaitForChild("SettingsRules"))
local World = require(Config:WaitForChild("World"))

local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

type Levels = GroomerKitRules.Levels
type Groups = GroomerKitRules.Groups

type Wing = { part: BasePart, offset: CFrame, hinge: CFrame, groups: Groups }

type Kit = {
	host: Model,
	signature: string,
	levels: Levels,
	-- Repère des pièces = pivot de MET_Vehicle_Groomer_A, retrouvé depuis UNE pièce de la copie « Asset » (le pivot
	-- d'un Model imbriqué n'est pas lu) : pivot = refPart.CFrame * refOffset⁻¹. nil pour la greybox.
	refPart: BasePart?,
	refOffset: CFrame,
	container: Model?,
	wings: { Wing },
	fold: number, -- 0 = dépliées, 1 = repliées
	foldApplied: number,
	sprayParts: { [BasePart]: number }, -- gerbe en maillage -> transparence d'origine
	fogParts: { [BasePart]: number },
	sprayEmitters: { ParticleEmitter },
	smokeEmitters: { ParticleEmitter },
	sprayOn: boolean?,
}

type Band = { width: number, model: string?, segments: { Instance }, last: Vector3? }

type Driving = { kit: Kit, band: Band?, lastPos: Vector3?, speed: number, smokeOn: boolean? }

local BATTR = ClientContract.BuildingAttributes
local GATTR = ClientContract.GroomerAttributes
local SETTINGS_ENUMS = SettingsRules.Enums

local GARAGE_KIND = "Groomer"
local PARKED_NAME = "Groomer" -- dameuse garée, enfant du garage (BuildingModels.Create)
local REFERENCE_NAME = "Asset" -- copie de MET_Vehicle_Groomer_A dans la dameuse (BuildingModels.CreateGroomer)
local BANDS_FOLDER = "MET_GroomerBands"
local SCAN_SECONDS = 1.5
local FOLD_SECONDS = 0.8 -- ailes qui se déplient / se replient
local SNOW_COLOR = Color3.fromHex("F4F7FB")
local SMOKE_COLOR = Color3.fromHex("9AA1A8")
local PARTICLE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds" -- texture intégrée au moteur Roblox

local GroomerKitController = {}

local parked: { [Model]: Kit } = setmetatable({}, { __mode = "k" }) :: any
local driving: { [Model]: Driving } = {}
local segmentLimit = GroomerKitRules.SegmentsFor(nil)
local sprayStyle: GroomerKitRules.SprayStyle = "Particles"

-- ===== Réglages =====

local function readSettings()
	local ok, settings = pcall(SettingsController.Get)
	if not ok or typeof(settings) ~= "table" then
		return
	end
	local s = settings :: any
	local graphics = if s.perf
		then SettingsRules.PresetGraphics(SETTINGS_ENUMS.Preset.Low, s.graphics)
		else SettingsRules.PresetGraphics(s.preset, s.graphics)
	segmentLimit = GroomerKitRules.SegmentsFor((graphics or s.graphics).tracks)
	sprayStyle = GroomerKitRules.SprayStyle(s.comfort.visualEffects, s.perf)
end

-- ===== Pièces =====

-- Pièce de référence de la dameuse : une pièce de nom UNIQUE du modèle de l'Art (MET_Assets, jamais déplacé), retrouvée
-- dans la copie « Asset » ; renvoie (pièce, position de la pièce dans le repère du pivot du modèle de l'Art).
local function referenceOf(host: Model): (BasePart?, CFrame)
	local copy = host:FindFirstChild(REFERENCE_NAME)
	local template = BuildingModels.FindAsset(BuildingModels.GroomerAsset)
	if copy == nil or template == nil or not template:IsA("Model") then
		return nil, CFrame.identity
	end
	local counts: { [string]: number } = {}
	local parts: { BasePart } = {}
	for _, d in template:GetDescendants() do
		if d:IsA("BasePart") then
			counts[d.Name] = (counts[d.Name] or 0) + 1
			table.insert(parts, d)
		end
	end
	local pivot = template:GetPivot()
	for _, part in parts do
		if counts[part.Name] == 1 then
			local found = copy:FindFirstChild(part.Name, true)
			if found and found:IsA("BasePart") then
				return found, pivot:ToObjectSpace(part.CFrame)
			end
		end
	end
	return nil, CFrame.identity
end

local function pivotOf(kit: Kit): CFrame?
	local part = kit.refPart
	if part == nil or part.Parent == nil then
		return nil
	end
	return part.CFrame * kit.refOffset:Inverse()
end

local function findAsset(short: string): Model?
	for _, path in GroomerKitRules.AssetPaths(short) do
		local asset = BuildingModels.FindAsset(path)
		if asset and asset:IsA("Model") then
			return asset
		end
	end
	return nil
end

local function anyAsset(names: { string }): boolean
	for _, short in names do
		if findAsset(short) then
			return true
		end
	end
	return false
end

local function prepare(root: Instance)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
end

-- Noms de la pièce et de ses dossiers jusqu'à la racine de la pièce (groupes Spray, Fog, Rams, Roller*, Wing*).
local function namesOf(part: Instance, piece: Instance): { string }
	local names = { part.Name }
	local parent = part.Parent
	while parent and parent ~= piece do
		table.insert(names, parent.Name)
		parent = parent.Parent
	end
	return names
end

local function newEmitter(attachment: Attachment, smoke: boolean): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = if smoke then "MET_KitSmoke" else "MET_KitSpray"
	emitter.Texture = PARTICLE_TEXTURE
	emitter.EmissionDirection = Enum.NormalId.Front -- regard du repère (fiche : Spray vers l'arrière et le haut)
	emitter.Enabled = false
	emitter.LightInfluence = 1
	if smoke then
		emitter.Color = ColorSequence.new(SMOKE_COLOR)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.6) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(1.2, 2)
		emitter.Rate = 6
		emitter.Speed = NumberRange.new(3, 5)
		emitter.SpreadAngle = Vector2.new(8, 8)
		emitter.Acceleration = Vector3.new(0, 1.5, 0)
	else
		emitter.Color = ColorSequence.new(SNOW_COLOR)
		emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.4) })
		emitter.Transparency =
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		emitter.Lifetime = NumberRange.new(0.4, 0.8)
		emitter.Rate = 30
		emitter.Speed = NumberRange.new(8, 13)
		emitter.SpreadAngle = Vector2.new(18, 24)
		emitter.Acceleration = Vector3.new(0, -30, 0)
	end
	emitter.Parent = attachment
	return emitter
end

local function applyFold(kit: Kit)
	local pivot = pivotOf(kit)
	if pivot == nil or #kit.wings == 0 or kit.fold == kit.foldApplied then
		return
	end
	kit.foldApplied = kit.fold
	for _, wing in kit.wings do
		if wing.part.Parent ~= nil then
			local angle = GroomerKitRules.FoldAngle(wing.groups, true) * kit.fold
			wing.part.CFrame = pivot * GroomerKitRules.FoldedOffset(wing.hinge, wing.offset, angle)
		end
	end
end

local function setSpray(kit: Kit, on: boolean)
	if kit.sprayOn == on then
		return
	end
	kit.sprayOn = on
	for _, emitter in kit.sprayEmitters do
		emitter.Enabled = on and sprayStyle == "Particles"
	end
	for part, base in kit.sprayParts do
		part.Transparency = if on and sprayStyle == "Mesh" then base else 1
	end
end

local function removeContainer(host: Model)
	local old = host:FindFirstChild(GroomerKitRules.ContainerName)
	if old then
		old:Destroy()
	end
end

-- Pose les pièces visibles à ces pastilles dans `host` (Model « MET_GroomerKit »), recolorées. `driving` : particules.
local function buildKit(host: Model, levels: Levels, colors: unknown, signature: string, isDriving: boolean): Kit
	removeContainer(host)
	local refPart, refOffset = referenceOf(host)
	local kit: Kit = {
		host = host,
		signature = signature,
		levels = levels,
		refPart = refPart,
		refOffset = refOffset,
		container = nil,
		wings = {},
		fold = 1,
		foldApplied = 0,
		sprayParts = {},
		fogParts = {},
		sprayEmitters = {},
		smokeEmitters = {},
		sprayOn = nil,
	}
	local pivot = pivotOf(kit)
	if pivot == nil then
		return kit -- greybox : le kit ne s'aligne que sur le modèle de l'Art
	end
	local container: Model? = nil
	for _, short in GroomerKitRules.PieceNames(levels) do
		local asset = findAsset(short)
		local cloned: Instance? = nil
		if asset then
			local ok, result = pcall(asset.Clone, asset)
			cloned = if ok then result else nil
		end
		if cloned and cloned:IsA("Model") then
			local piece = cloned
			if container == nil then
				local created = Instance.new("Model")
				created.Name = GroomerKitRules.ContainerName
				container = created
			end
			local colliders = piece:FindFirstChild("Colliders")
			if colliders then
				colliders:Destroy()
			end
			prepare(piece)
			piece:PivotTo(pivot)
			piece.Parent = container
			for _, d in piece:GetDescendants() do
				if d:IsA("BasePart") and d.Parent ~= nil then
					local groups = GroomerKitRules.GroupsOf(namesOf(d, piece))
					if GroomerKitRules.StaticHidden(groups, levels) then
						d:Destroy()
					elseif groups.Spray then
						kit.sprayParts[d] = if d.Transparency < 1 then d.Transparency else 0
						d.Transparency = 1
					elseif groups.Fog then
						kit.fogParts[d] = if d.Transparency < 1 then d.Transparency else GroomerKitRules.FogTransparency
						d.Transparency = 1
					end
					if d.Parent ~= nil and (groups.WingL or groups.WingR) then
						local hinge = piece:FindFirstChild(if groups.WingL then "Hinge_L" else "Hinge_R", true)
						if hinge and hinge:IsA("Attachment") then
							table.insert(kit.wings, {
								part = d,
								offset = pivot:ToObjectSpace(d.CFrame),
								hinge = pivot:ToObjectSpace(hinge.WorldCFrame),
								groups = groups,
							})
						end
					end
				elseif d:IsA("Attachment") and isDriving then
					if string.match(d.Name, "^Spray_%d+$") then
						table.insert(kit.sprayEmitters, newEmitter(d, false))
					elseif string.match(d.Name, "^Smoke_%d+$") then
						table.insert(kit.smokeEmitters, newEmitter(d, true))
					end
				end
			end
		elseif asset then
			warn(`[GroomerKit] Copie impossible de {short}`)
		end
	end
	if container then
		BuildingModels.ApplyColors(container, CustomizeRules.ParseColors(colors))
		container.Parent = host
		kit.container = container
	end
	applyFold(kit)
	setSpray(kit, false)
	return kit
end

-- ===== Dameuses garées =====

local function ensureParked(host: Model, steps: unknown, colors: unknown)
	local levels = GroomerKitRules.ParseKit(steps)
	local names = GroomerKitRules.PieceNames(levels)
	local signature = GroomerKitRules.Signature(levels, colors, "Parked", anyAsset(names))
	local current = parked[host]
	if current and current.signature == signature then
		return
	end
	if #names == 0 then
		removeContainer(host)
		parked[host] = { signature = signature } :: any
		return
	end
	parked[host] = buildKit(host, levels, colors, signature, false)
end

local function scanParked()
	local map = Workspace:FindFirstChild(World.MapName)
	local valleys = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	if valleys == nil then
		return
	end
	for _, valley in valleys:GetChildren() do
		local station = valley:FindFirstChild(World.StationName)
		if station then
			for _, building in station:GetChildren() do
				if building:GetAttribute(BATTR.Kind) == GARAGE_KIND then
					local host = building:FindFirstChild(PARKED_NAME)
					if host and host:IsA("Model") then
						ensureParked(host, building:GetAttribute(BATTR.Steps), building:GetAttribute(BATTR.Colors))
					end
				end
			end
		end
	end
end

-- ===== Bande de stries =====

local function bandsFolder(): Folder
	local folder = Workspace:FindFirstChild(BANDS_FOLDER)
	if folder and folder:IsA("Folder") then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = BANDS_FOLDER
	created.Parent = Workspace
	return created
end

local function groundAt(center: Vector3, up: Vector3): (Vector3, Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { bandsFolder() }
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

local function placeSegment(band: Band, from: Vector3, to: Vector3, up: Vector3)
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
	local frame = CFrame.lookAt(ground + normal * 0.05, ground + normal * 0.05 + flat.Unit, normal)
	local asset = if band.model then findAsset(band.model) else nil
	local segment: Instance
	if asset then
		local copy = asset:Clone()
		prepare(copy)
		copy:PivotTo(frame)
		segment = copy
	else
		-- Repli (modèles Tracks_W* pas encore importés) : bande simple de la bonne largeur, matière neige.
		local part = Instance.new("Part")
		part.Name = "MET_GroomerBand"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Snow
		part.Color = SNOW_COLOR
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = Vector3.new(band.width, GroomerKitRules.SegmentThickness, length)
		part.CFrame = frame * CFrame.new(0, GroomerKitRules.SegmentThickness / 2 - 0.04, 0)
		segment = part
	end
	segment.Parent = bandsFolder()
	table.insert(band.segments, segment)
	while #band.segments > segmentLimit do
		local oldest = table.remove(band.segments, 1)
		if oldest then
			oldest:Destroy()
		end
	end
end

local function fadeOut(segments: { Instance })
	local info = TweenInfo.new(GroomerKitRules.BandFadeSeconds, Enum.EasingStyle.Linear)
	for _, segment in segments do
		local parts: { BasePart } = {}
		if segment:IsA("BasePart") then
			table.insert(parts, segment)
		end
		for _, d in segment:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		for _, part in parts do
			TweenService:Create(part, info, { Transparency = 1 }):Play()
		end
		task.delay(GroomerKitRules.BandFadeSeconds + 0.2, function()
			segment:Destroy()
		end)
	end
end

-- ===== Dameuse en route =====

function GroomerKitController.AttachDriving(copy: Model, source: Model)
	GroomerKitController.Detach(copy)
	local levels = GroomerKitRules.ParseKit(source:GetAttribute(GATTR.Kit))
	local colors = source:GetAttribute(GATTR.Colors)
	local names = GroomerKitRules.PieceNames(levels)
	local signature = GroomerKitRules.Signature(levels, colors, "Driving", anyAsset(names))
	local kit = buildKit(copy, levels, colors, signature, true)
	local width = GroomerKitRules.BandWidth(source:GetAttribute(GATTR.BandStuds))
	local entry: Driving = {
		kit = kit,
		band = if width
			then { width = width, model = GroomerKitRules.BandModel(width), segments = {}, last = nil }
			else nil,
		lastPos = nil,
		speed = 0,
		smokeOn = nil,
	}
	driving[copy] = entry
	-- Cabine chauffée (C3) : buée à la montée en cabine, effacée en FogSeconds (spec §2.4).
	local fogInfo = TweenInfo.new(GroomerKitRules.FogSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.In)
	for part, base in kit.fogParts do
		part.Transparency = base
		TweenService:Create(part, fogInfo, { Transparency = 1 }):Play()
	end
end

function GroomerKitController.StepDriving(copy: Model, source: Model, dt: number)
	local entry = driving[copy]
	if entry == nil or dt <= 0 then
		return
	end
	local kit = entry.kit
	local pivot = copy:GetPivot()
	local position = pivot.Position
	local instant = if entry.lastPos then (position - entry.lastPos).Magnitude / dt else 0
	entry.lastPos = position
	entry.speed += (instant - entry.speed) * math.min(1, dt * 6)
	local phase = source:GetAttribute(GATTR.Phase)
	local grooming = phase == "Driving"
	-- Ailes (L3, L4) : dépliées pendant le damage, en FOLD_SECONDS.
	local target = if GroomerKitRules.WingsFolded(kit.levels, grooming) then 1 else 0
	if kit.fold ~= target then
		local stepFold = dt / FOLD_SECONDS
		kit.fold = if target > kit.fold
			then math.min(target, kit.fold + stepFold)
			else math.max(target, kit.fold - stepFold)
		applyFold(kit)
	end
	setSpray(kit, GroomerKitRules.SprayOn(phase, entry.speed))
	local smoke = sprayStyle ~= "None" and phase ~= "Done"
	if entry.smokeOn ~= smoke then
		entry.smokeOn = smoke
		for _, emitter in kit.smokeEmitters do
			emitter.Enabled = smoke
		end
	end
	local band = entry.band
	if band then
		if grooming then
			local rear = (pivot * CFrame.new(0, 0, GroomerKitRules.RearOffset)).Position
			local last = band.last
			if last == nil then
				band.last = rear
			elseif (rear - last).Magnitude >= GroomerKitRules.SegmentLength then
				placeSegment(band, last, rear, pivot.UpVector)
				band.last = rear
			end
		else
			band.last = nil -- transfert ou fin : aucune bande à travers le transfert
		end
	end
end

function GroomerKitController.Detach(copy: Model)
	local entry = driving[copy]
	if entry == nil then
		return
	end
	driving[copy] = nil
	if entry.band and #entry.band.segments > 0 then
		fadeOut(entry.band.segments)
		entry.band.segments = {}
	end
	for _, emitter in entry.kit.sprayEmitters do
		emitter.Enabled = false
	end
	for _, emitter in entry.kit.smokeEmitters do
		emitter.Enabled = false
	end
end

-- ===== Cycle de vie =====

function GroomerKitController.Init() end

function GroomerKitController.Start()
	readSettings()
	SettingsController.Changed:Connect(function()
		readSettings()
		for _, entry in driving do
			entry.kit.sprayOn = nil -- réappliqué à l'image suivante avec le nouveau style
		end
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(scanParked)
			if not ok then
				warn(`[GroomerKit] Dameuses garées : {err}`)
			end
			task.wait(SCAN_SECONDS)
		end
	end)
end

return GroomerKitController
