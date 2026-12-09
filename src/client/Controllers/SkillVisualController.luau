--!strict
-- SkillVisualController : mouvements et lumières des objets visibles de l'arbre v2 (levier, gyrophares, cloche, canons à neige, lampadaires, arrivée des véhicules), côté client, affichage seulement. Propriétaire : lead-luau-developer.
--
-- AUCUN trafic réseau en plus et aucun coût serveur : tout vient des objets posés par Services/SkillVisualService (tag
-- Config/SkillVisuals.Tag, attributs ClientContract.SkillObjectAttributes). Les pièces sont déplacées LOCALEMENT
-- (Workspace:BulkMoveTo, PivotTo) ; le serveur ne les bouge jamais après la pose (un déplacement recrée l'objet).
-- - Lumières (relecture QA M2) : Neon seulement, AUCUNE PointLight. Objets à attribut SkillLit : pièces
--   SkillVisualRules.IsGlowPart en Neon si SkillLit = true, en SmoothPlastic sinon (couleur gardée).
-- - Levier (SkillMotion "Lever") : pièces `*_Lever_*` basculées de LEVER_DOWN autour de l'axe du repère LeverPivot
--   pendant l'Heure de pointe (SkillLit), remontée lente après ; gyrophare `*_Beacon_*` qui tourne autour de Beacon_1.
-- - Gyrophare (SkillMotion "Beacon") : tourne tant que SkillLit (Heure de pointe sur les gares, nuit sur la dameuse).
-- - Cloche ("Bell") : `*_Bell_*` oscille autour de BellPivot (± 25°, amorti) à chaque SkillPulseAt (coup de cloche).
-- - Canon ("Cannon") : tête `*_Head_*` qui pivote lentement autour de la verticale de HeadPivot, hélice `*_Fan_*` qui
--   tourne autour de FanAxis (et suit la tête).
-- - Véhicule ("Vehicle") : à SkillArriveAt (heure serveur où il est garé), le véhicule quitte sa place (caché), réapparaît
--   en fondu au départ de la voie (Config/SkillVisuals.Parking, SkillVisualRules.ParkingPath), roule jusqu'à sa place,
--   hauteurs par rayon sur le Terrain ; collisions du dossier `Colliders` (Hull) coupées pendant le trajet ; garé : jusqu'à
--   Parking.SkiersShown figurants (modèles Characters) descendent au repère Door_1 et s'éloignent en fondu.
-- - Coupé au-delà de CULL_STUDS de la caméra (vérifié chaque seconde) ; « Mouvements réduits » : ni oscillation ni
--   rotation ni trajet (état final directement).
--
-- API publique (client) :
--   SkillVisualController.GetDebug(): { [string]: any }   -- objets suivis, animés, figurants (MET_Debug)

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildGeometry = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildGeometry"))
local Characters = require(Shared:WaitForChild("Config"):WaitForChild("Characters"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local SkillVisualRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillVisualRules"))
local SkillVisuals = require(Shared:WaitForChild("Config"):WaitForChild("SkillVisuals"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))

local SATTR = ClientContract.SkillObjectAttributes
local S = World.StudsPerMeter
local PARKING = SkillVisuals.Parking

local CULL_STUDS = 320 -- au-delà : aucun mouvement (vérifié chaque seconde)
local LEVER_DOWN = math.rad(-110) -- fiche RushLever : « environ −110° pour l'abaisser »
local LEVER_DOWN_SECONDS = 0.35
local LEVER_UP_SECONDS = 2.5 -- remontée lente
local BEACON_TURNS_PER_SECOND = 1
local BELL_AMPLITUDE = math.rad(25)
local BELL_PERIOD = 1.1
local BELL_SECONDS = 4
local HEAD_AMPLITUDE = math.rad(35)
local HEAD_SPEED = 0.25 -- rad/s de la phase
local FAN_TURNS_PER_SECOND = 1.5
local SKIER_STAGGER = 0.35
local SKIER_WALK_STUDS = 9
local SKIER_SECONDS = 4
local SKIER_FADE = 1
local GLOW_OFF = Enum.Material.SmoothPlastic

type Group = { parts: { BasePart }, rel: { CFrame }, angle: number? } -- angle : dernier appliqué (rien si inchangé)
type Glow = { part: BasePart }
type Tracked = {
	model: Model,
	motion: string?,
	rest: CFrame, -- pivot posé par le serveur
	groups: { [string]: Group },
	markers: { [string]: CFrame }, -- repères (relatifs au pivot)
	glows: { Glow },
	colliders: { BasePart },
	parts: { BasePart },
	seen: { [Instance]: boolean },
	near: boolean,
	lever: number, -- angle courant du levier
	pulseAt: number,
	-- Véhicule :
	path: SkillVisualRules.ParkingPath?,
	slot: Vector2?,
	yaw: number,
	state: string, -- "Parked" | "Away" | "Driving"
	skiersFor: number, -- SkillArriveAt dont les figurants sont déjà descendus
}
type Skier = { model: Model, parts: { BasePart }, from: CFrame, born: number }

local SkillVisualController = {}

local tracked: { [Model]: Tracked } = {}
local skiers: { Skier } = {}
local folder: Folder? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Workspace.Terrain }

local function reducedMotion(): boolean
	local ok, value = pcall(function(): any
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function now(): number
	return Workspace:GetServerTimeNow()
end

-- ===== Suivi des objets =====

-- Ajoute les pièces pas encore vues (streaming : un modèle peut arriver en plusieurs fois). Leur place de repos est lue
-- à leur arrivée, avant tout mouvement local.
local function scan(item: Tracked)
	local rest = item.rest
	for _, descendant in item.model:GetDescendants() do
		if not item.seen[descendant] then
			if descendant:IsA("BasePart") then
				item.seen[descendant] = true
				table.insert(item.parts, descendant)
				local group = SkillVisualRules.GroupOf(descendant.Name)
				if group then
					local entry = item.groups[group]
					if entry == nil then
						entry = { parts = {}, rel = {} }
						item.groups[group] = entry
					end
					table.insert(entry.parts, descendant)
					table.insert(entry.rel, rest:ToObjectSpace(descendant.CFrame))
				end
				if SkillVisualRules.IsGlowPart(descendant.Name) then
					table.insert(item.glows, { part = descendant })
				end
				local parent = descendant.Parent
				if parent and parent.Name == "Colliders" then
					table.insert(item.colliders, descendant)
				end
			elseif descendant:IsA("Attachment") then
				item.seen[descendant] = true
				local parent = descendant.Parent
				if parent and parent.Name == "Markers" then
					item.markers[descendant.Name] = rest:ToObjectSpace(descendant.WorldCFrame)
				end
			end
		end
	end
end

local function applyLit(item: Tracked)
	local lit = item.model:GetAttribute(SATTR.Lit)
	if lit == nil then
		return
	end
	for _, glow in item.glows do
		glow.part.Material = if lit == true then Enum.Material.Neon else GLOW_OFF
	end
end

local function track(model: Instance)
	if not model:IsA("Model") or tracked[model] then
		return
	end
	local slot = model:GetAttribute(SATTR.Slot)
	local yaw = model:GetAttribute(SATTR.Yaw)
	local motion = model:GetAttribute(SATTR.Motion)
	local item: Tracked = {
		model = model,
		motion = if typeof(motion) == "string" then motion else nil,
		rest = model:GetPivot(),
		groups = {},
		markers = {},
		glows = {},
		colliders = {},
		parts = {},
		seen = {},
		near = false,
		lever = 0,
		pulseAt = 0,
		path = nil,
		slot = if typeof(slot) == "Vector3" then Vector2.new(slot.X, slot.Z) else nil,
		yaw = if typeof(yaw) == "number" then yaw else 0,
		state = "Parked",
		skiersFor = 0,
	}
	local itemSlot = item.slot
	if item.motion == "Vehicle" and itemSlot then
		item.path = SkillVisualRules.ParkingPath(itemSlot, item.yaw)
	end
	-- Un coup de cloche déjà passé ne rejoue pas à l'arrivée en streaming.
	local pulse = model:GetAttribute(SATTR.PulseAt)
	item.pulseAt = if typeof(pulse) == "number" then pulse else 0
	tracked[model] = item
	scan(item)
	applyLit(item)
	model:GetAttributeChangedSignal(SATTR.Lit):Connect(function()
		applyLit(item)
	end)
	model.DescendantAdded:Connect(function()
		task.defer(function()
			if tracked[model] == item then
				scan(item)
				applyLit(item)
			end
		end)
	end)
end

local function untrack(model: Instance)
	if model:IsA("Model") then
		tracked[model] = nil
	end
end

-- ===== Mouvements des groupes =====

-- Déplace un groupe : chaque pièce = pivot * turn * place de repos ; rien si `key` (angle) n'a pas changé.
local function moveGroup(item: Tracked, group: Group?, turn: CFrame, key: number)
	if group == nil or #group.parts == 0 or group.angle == key then
		return
	end
	group.angle = key
	local targets = table.create(#group.parts) :: { CFrame }
	for index, rel in group.rel do
		targets[index] = item.rest * turn * rel
	end
	Workspace:BulkMoveTo(group.parts, targets, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Rotation d'angle `angle` autour de l'axe LookVector (−Z local) d'un repère relatif `marker`.
local function aroundLook(marker: CFrame, angle: number): CFrame
	return marker * CFrame.fromAxisAngle(Vector3.new(0, 0, -1), angle) * marker:Inverse()
end

-- Rotation autour de la verticale (Y local) d'un repère relatif `marker`.
local function aroundUp(marker: CFrame, angle: number): CFrame
	return marker * CFrame.Angles(0, angle, 0) * marker:Inverse()
end

-- Repère de rotation d'un gyrophare : Beacon_1, sinon le centre de ses pièces.
local function beaconMarker(item: Tracked, group: Group): CFrame
	local marker = item.markers.Beacon_1
	if marker then
		return CFrame.new(marker.Position)
	end
	local sum = Vector3.zero
	for _, rel in group.rel do
		sum += rel.Position
	end
	return CFrame.new(sum / math.max(1, #group.rel))
end

local function spinBeacon(item: Tracked, t: number)
	local group = item.groups.Beacon
	if group == nil then
		return
	end
	local lit = item.model:GetAttribute(SATTR.Lit) == true
	local angle = if lit then (t * BEACON_TURNS_PER_SECOND * 2 * math.pi) % (2 * math.pi) else 0
	moveGroup(item, group, aroundUp(beaconMarker(item, group), angle), angle)
end

local function stepLever(item: Tracked, dt: number, calm: boolean)
	local marker = item.markers.LeverPivot
	local group = item.groups.Lever
	if marker == nil or group == nil then
		return
	end
	local down = item.model:GetAttribute(SATTR.Lit) == true
	local target = if down then LEVER_DOWN else 0
	if calm then
		item.lever = target
	else
		local speed = math.abs(LEVER_DOWN) / (if down then LEVER_DOWN_SECONDS else LEVER_UP_SECONDS)
		local delta = math.clamp(target - item.lever, -speed * dt, speed * dt)
		item.lever += delta
	end
	moveGroup(item, group, aroundLook(marker, item.lever), item.lever)
end

local function stepBell(item: Tracked, t: number)
	local marker = item.markers.BellPivot
	local group = item.groups.Bell
	if marker == nil or group == nil then
		return
	end
	local pulse = item.model:GetAttribute(SATTR.PulseAt)
	local since = if typeof(pulse) == "number" and pulse > item.pulseAt then t - pulse else math.huge
	local angle = 0
	if since >= 0 and since < BELL_SECONDS then
		angle = BELL_AMPLITUDE * math.sin(2 * math.pi * since / BELL_PERIOD) * math.exp(-since / 1.5)
	end
	moveGroup(item, group, aroundLook(marker, angle), angle)
end

local function stepCannon(item: Tracked, t: number)
	local head = item.markers.HeadPivot
	if head == nil then
		return
	end
	local phase = (item.rest.Position.X + item.rest.Position.Z) * 0.01
	local yaw = HEAD_AMPLITUDE * math.sin(t * HEAD_SPEED + phase)
	local turn = aroundUp(head, yaw)
	moveGroup(item, item.groups.Head, turn, yaw)
	local fan = item.markers.FanAxis
	if fan then
		local angle = (t * FAN_TURNS_PER_SECOND * 2 * math.pi) % (2 * math.pi)
		moveGroup(item, item.groups.Fan, turn * aroundLook(fan, angle), yaw + angle * 1000)
	end
end

-- ===== Véhicules =====

local function setVisible(item: Tracked, transparency: number)
	for _, part in item.parts do
		if part.Parent ~= nil then
			part.LocalTransparencyModifier = transparency
		end
	end
end

local function setSolid(item: Tracked, solid: boolean)
	for _, part in item.colliders do
		part.CanCollide = solid
	end
end

local function groundAt(position: Vector3): number?
	local hit = Workspace:Raycast(position + Vector3.new(0, 300, 0), Vector3.new(0, -700, 0), rayParams)
	return if hit then hit.Position.Y else nil
end

local function poseCFrame(item: Tracked, pose: SkillVisualRules.Pose): CFrame
	local slot = item.slot :: Vector2
	local local2 = BuildGeometry.Unrotate((pose.at - slot) * S, item.yaw)
	local cframe = item.rest * CFrame.new(local2.X, 0, local2.Y) * CFrame.Angles(0, pose.yaw - item.yaw, 0)
	local y = groundAt(cframe.Position)
	return if y then cframe + Vector3.new(0, y - cframe.Y, 0) else cframe
end

local function npcAsset(index: number): Instance?
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local models = Characters.VisitorModels :: { [string]: string }
	local names: { string } = {}
	for _, path in models do
		table.insert(names, path)
	end
	table.sort(names)
	if root == nil or #names == 0 then
		return nil
	end
	local path = names[(index - 1) % #names + 1]
	local folderName, assetName = string.match(path, "^([%w_]+)/([%w_]+)$")
	local holder = if folderName then root:FindFirstChild(folderName) else nil
	local asset = if holder and assetName then holder:FindFirstChild(assetName) else nil
	return if asset and asset:IsA("Model") then asset else nil
end

local function spawnSkiers(item: Tracked)
	local door = item.markers.Door_1
	local parent = folder
	if door == nil or parent == nil then
		return
	end
	local start = item.rest * door
	for index = 1, PARKING.SkiersShown do
		local asset = npcAsset(index)
		if asset == nil then
			return
		end
		local model = asset:Clone() :: Model
		local parts: { BasePart } = {}
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanCollide = false
				descendant.CanQuery = false
				descendant.CanTouch = false
				descendant.LocalTransparencyModifier = 1
				table.insert(parts, descendant)
			elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
				descendant:Destroy()
			end
		end
		local side = ((index % 3) - 1) * 1.6
		local from = start * CFrame.new(side, 0, 0) * CFrame.Angles(0, math.rad((index % 5 - 2) * 12), 0)
		model:PivotTo(from)
		model.Parent = parent
		table.insert(
			skiers,
			{ model = model, parts = parts, from = from, born = os.clock() + (index - 1) * SKIER_STAGGER }
		)
	end
end

local function stepSkiers()
	local clock = os.clock()
	for index = #skiers, 1, -1 do
		local skier = skiers[index]
		local age = clock - skier.born
		if age > SKIER_SECONDS or skier.model.Parent == nil then
			skier.model:Destroy()
			table.remove(skiers, index)
		elseif age >= 0 then
			local fade = math.max(
				1 - math.clamp(age / 0.3, 0, 1),
				math.clamp((age - (SKIER_SECONDS - SKIER_FADE)) / SKIER_FADE, 0, 1)
			)
			for _, part in skier.parts do
				part.LocalTransparencyModifier = fade
			end
			skier.model:PivotTo(skier.from * CFrame.new(0, 0, -SKIER_WALK_STUDS * age / SKIER_SECONDS))
		end
	end
end

local function stepVehicle(item: Tracked, t: number, calm: boolean)
	local path = item.path
	local arriveAt = item.model:GetAttribute(SATTR.ArriveAt)
	if path == nil or typeof(arriveAt) ~= "number" or arriveAt <= 0 then
		return
	end
	local duration = SkillVisualRules.ParkingSeconds(path)
	local startAt = arriveAt - duration
	local wanted = if t >= arriveAt or calm then "Parked" elseif t < startAt then "Away" else "Driving"
	if wanted == "Parked" then
		if item.state ~= "Parked" then
			item.state = "Parked"
			item.model:PivotTo(item.rest)
			setVisible(item, 0)
			setSolid(item, true)
		end
		if item.skiersFor ~= arriveAt and t - arriveAt < 6 and item.near then
			item.skiersFor = arriveAt
			if not calm then
				spawnSkiers(item)
			end
		end
		return
	end
	if item.state == "Parked" then
		setSolid(item, false)
	end
	item.state = wanted
	if wanted == "Away" or not item.near then
		setVisible(item, 1)
		return
	end
	local distance = SkillVisualRules.ParkingProgress(path, arriveAt, t, 0) or 0
	item.model:PivotTo(poseCFrame(item, SkillVisualRules.ParkingPose(path, distance)))
	setVisible(item, 1 - math.clamp((t - startAt) / math.max(0.1, PARKING.FadeSeconds), 0, 1))
end

-- ===== Boucles =====

local function refreshNear()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local eye = camera.CFrame.Position
	for model, item in tracked do
		if model.Parent == nil then
			tracked[model] = nil
		else
			-- Véhicules : distance à la voie aussi (ils roulent loin de leur place).
			local reach = if item.motion == "Vehicle" then CULL_STUDS + 300 else CULL_STUDS
			item.near = (item.rest.Position - eye).Magnitude <= reach
		end
	end
end

local function step(dt: number)
	local t = now()
	local calm = reducedMotion()
	for _, item in tracked do
		local motion = item.motion
		if motion == "Vehicle" then
			stepVehicle(item, t, calm)
		elseif item.near and motion ~= nil then
			if motion == "Lever" then
				stepLever(item, dt, calm)
				if not calm then
					spinBeacon(item, t)
				end
			elseif not calm then
				if motion == "Beacon" then
					spinBeacon(item, t)
				elseif motion == "Bell" then
					stepBell(item, t)
				elseif motion == "Cannon" then
					stepCannon(item, t)
				end
			end
		end
	end
	if #skiers > 0 then
		stepSkiers()
	end
end

function SkillVisualController.GetDebug(): { [string]: any }
	local count, near, driving = 0, 0, 0
	for _, item in tracked do
		count += 1
		if item.near then
			near += 1
		end
		if item.state ~= "Parked" then
			driving += 1
		end
	end
	return { tracked = count, near = near, vehiclesMoving = driving, skiers = #skiers }
end

function SkillVisualController.Init() end

function SkillVisualController.Start()
	local holder = Instance.new("Folder")
	holder.Name = "MET_SkillLife"
	holder.Parent = Workspace
	folder = holder
	for _, model in CollectionService:GetTagged(SkillVisuals.Tag) do
		track(model)
	end
	CollectionService:GetInstanceAddedSignal(SkillVisuals.Tag):Connect(track)
	CollectionService:GetInstanceRemovedSignal(SkillVisuals.Tag):Connect(untrack)
	refreshNear()
	task.spawn(function()
		while true do
			task.wait(1)
			refreshNear()
		end
	end)
	local warned = false
	RunService.Heartbeat:Connect(function(dt: number)
		local ok, err = pcall(step, dt)
		if not ok and not warned then
			warned = true -- une seule alerte (pas une par image)
			warn(`[SkillVisualController] {err}`)
		end
	end)
end

return SkillVisualController
