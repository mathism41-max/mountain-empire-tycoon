--!strict
-- VillageDetailsController : détails des modèles de l'Art du village côté client (horloge et cloche de la gare, sapin allumé la nuit, fontaine gelée, croix du poste de secours, musique du kiosque, patineurs et clients assis), affichage seulement. Propriétaire : lead-luau-developer.
--
-- 2026-12-08. Repères et pièces : fiches docs/reports/import-village-*-2026-12-08.md (Attachments sous la Part
-- `Markers`, Utilities/VillageMarkers) ; règles pures : Utilities/VillageArtRules ; réglages : Config/Village.Details.
-- AUCUN réseau, aucune décision : tout part des modèles « Plate_<id> » posés par VillageService
-- (Valley_<i>/Station/Village) et de l'heure du cycle (DayCycleController, repli Lighting.ClockTime). Les pièces
-- créées ici sont locales (préfixe « Detail_ ») ; un modèle déchargé (streaming) emporte ses effets.
-- - Gare, étape 3 : `*_HourHand*` et `*_MinuteHand*` tournent autour de `ClockAxis` selon l'heure du cycle (pose de
--   l'Art : 12 h 15) ; `Bell` : un coup toutes les BellEveryHours heures si la caméra est proche.
-- - Grand sapin : `*Garland*` et `*Star*` en Neon la nuit, éteints le jour (attribut local `Lit`) ; depuis U3
--   (DEC-082), allumés à leur tour au crépuscule (LightingController.IsLitAt, graine du sapin).
-- - Fontaine : `*_Frozen_*` (stalactites) en fondu à l'achat (sinon visibles d'emblée).
-- - Poste de secours : `*_Cross_*` en Neon (attribut local `CrossLit`). Sans PointLight en plus (budget §10).
-- - Kiosque : son en boucle au repère `Music` (identifiant vide : silence).
-- - Patinoire : un patineur par repère `Skate_<n>` (étapes 1 et 2), en cercle autour de `Center` ; collision `Ice` en
--   matière Ice posée par le serveur (VillageService). Café, terrasse du restaurant, bar de glace : clients assis aux
--   premiers repères `Seat_<n>` (Details.SeatedPerPlate). Silhouettes de 2 pièces, créées seulement à moins de
--   Details.CutStuds de la caméra, retirées au-delà.
--
-- API publique (client) :
--   VillageDetailsController.GetDebug(): { [string]: any }   -- suivis, patineurs, assis (MET_Debug)

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Village = require(Shared:WaitForChild("Config"):WaitForChild("Village"))
local VillageArtRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageArtRules"))
local VillageMarkers = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageMarkers"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local DayCycleController = require(script.Parent:WaitForChild("DayCycleController"))
local LightingController = require(script.Parent:WaitForChild("LightingController"))

local VATTR = ClientContract.VillageAttributes
local DETAILS = Village.Details
local PREFIX = "Detail_"
local SKIN = Color3.fromRGB(225, 190, 160)
local SETTLE = Village.AppearSeconds + 0.3 -- après la « sortie de neige » (VillageController)

type Hand = { part: BasePart, rel: CFrame, minute: boolean }
type Figure = { model: Model, orbit: VillageArtRules.Orbit?, startedAt: number }
type Tracked = {
	container: Model,
	id: string,
	hands: { Hand },
	axis: Attachment?,
	bell: Attachment?,
	lastClock: number?,
	lights: { { part: BasePart, color: Color3, material: Enum.Material } },
	lit: boolean?,
	seats: { CFrame }, -- repère du pivot du conteneur
	skates: { CFrame },
	center: CFrame?,
	figures: { Figure },
}

local VillageDetailsController = {}

local tracked: { [Model]: Tracked } = {}
local watched: { [Instance]: boolean } = {}
local folder: Folder? = nil
local moving = 0 -- patineurs présents (Heartbeat seulement s'il y en a)

-- ===== Outils =====

local function hasToken(name: string, token: string): boolean
	return string.find(name, token, 1, true) ~= nil and string.sub(name, 1, #PREFIX) ~= PREFIX
end

local function partsWith(root: Instance, token: string): { BasePart }
	local list: { BasePart } = {}
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") and hasToken(descendant.Name, token) then
			table.insert(list, descendant)
		end
	end
	return list
end

-- Modèle de l'Art posé dans le conteneur (pour les attributs `Lit`, `CrossLit`).
local function artModels(container: Model): { Model }
	local list: { Model } = {}
	for _, piece in container:GetChildren() do
		for _, child in piece:GetChildren() do
			if child:IsA("Model") then
				table.insert(list, child)
			end
		end
	end
	return list
end

-- Repères `<prefix>_<n>` du conteneur (tous ses modèles), triés par numéro, dans le repère de son pivot.
local function numberedMarkers(markers: { [string]: CFrame }, prefix: string): { CFrame }
	local found: { { n: number, cf: CFrame } } = {}
	for name, cf in markers do
		local digits = string.match(name, `^{prefix}_(%d+)$`)
		if digits then
			table.insert(found, { n = tonumber(digits) :: number, cf = cf })
		end
	end
	table.sort(found, function(a, b)
		return a.n < b.n
	end)
	local out: { CFrame } = {}
	for _, item in found do
		table.insert(out, item.cf)
	end
	return out
end

local function clockState(): (string?, number)
	local state = DayCycleController.GetState()
	if state then
		return state.phase, state.clockTime
	end
	return nil, Lighting.ClockTime
end

local function cameraDistance(at: Vector3): number
	local camera = Workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - at).Magnitude else math.huge
end

local function isFresh(container: Model): boolean
	return VillageArtRules.IsFresh(
		container:GetAttribute(VATTR.AppearAt),
		Workspace:GetServerTimeNow(),
		Village.AppearWindowSeconds
	)
end

local function localPart(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = PREFIX .. name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Silhouette de 2 pièces (comme les voyageurs du train) ; assise : buste plus court posé sur le siège.
local function figure(color: Color3, seated: boolean, at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = PREFIX .. (if seated then "Seated" else "Skater")
	local bodyHeight = if seated then 2.2 else 3.2
	local body = localPart("Body", Vector3.new(1.8, bodyHeight, 1.1), color, model)
	body.CFrame = CFrame.new(0, bodyHeight / 2, 0)
	local head = localPart("Head", Vector3.one * 1.3, SKIN, model)
	head.Shape = Enum.PartType.Ball
	head.CFrame = CFrame.new(0, bodyHeight + 0.65, 0)
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()
	model:PivotTo(at)
	model.Parent = folder
	return model
end

local function clearFigures(entry: Tracked)
	for _, item in entry.figures do
		if item.orbit then
			moving -= 1
		end
		item.model:Destroy()
	end
	table.clear(entry.figures)
end

-- ===== Mise en place par plaque =====

local function setupClock(entry: Tracked)
	local container = entry.container
	local axis = VillageMarkers.Find(container, "ClockAxis")
	entry.axis = axis
	entry.bell = VillageMarkers.Find(container, "Bell")
	if axis == nil then
		return
	end
	for _, part in container:GetDescendants() do
		if part:IsA("BasePart") then
			local minute = hasToken(part.Name, "_MinuteHand")
			if minute or hasToken(part.Name, "_HourHand") then
				table.insert(
					entry.hands,
					{ part = part, rel = axis.WorldCFrame:ToObjectSpace(part.CFrame), minute = minute }
				)
			end
		end
	end
end

local function setupTree(entry: Tracked)
	for _, token in { "Garland", "Star" } do
		for _, part in partsWith(entry.container, token) do
			table.insert(entry.lights, { part = part, color = part.Color, material = part.Material })
		end
	end
end

local function setupFrozen(entry: Tracked)
	if not isFresh(entry.container) then
		return
	end
	local parts = partsWith(entry.container, "_Frozen_")
	local saved: { [BasePart]: number } = {}
	for _, part in parts do
		saved[part] = part.Transparency
		part.Transparency = 1
	end
	task.delay(SETTLE, function()
		local from = os.clock()
		while os.clock() - from < DETAILS.FrozenFadeSeconds do
			local alpha = (os.clock() - from) / DETAILS.FrozenFadeSeconds
			for part, base in saved do
				part.Transparency = 1 - (1 - base) * alpha
			end
			task.wait()
		end
		for part, base in saved do
			part.Transparency = base
		end
	end)
end

local function setupCross(entry: Tracked)
	task.delay(if isFresh(entry.container) then 1 else 0, function() -- avec les fenêtres (VillageLifeController)
		if entry.container.Parent == nil then
			return
		end
		for _, part in partsWith(entry.container, "_Cross_") do
			part.Material = Enum.Material.Neon
		end
		for _, art in artModels(entry.container) do
			art:SetAttribute("CrossLit", true)
		end
	end)
end

local function setupMusic(entry: Tracked)
	local id = DETAILS.MusicSoundId
	local point = VillageMarkers.Find(entry.container, "Music")
	if id == "" or point == nil then
		return -- identifiant vide : silence (accepté)
	end
	local sound = Instance.new("Sound")
	sound.Name = PREFIX .. "Music"
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = DETAILS.MusicVolume
	sound.RollOffMaxDistance = DETAILS.MusicRollOff
	sound.Parent = point
	sound:Play()
end

local function setup(container: Model)
	if tracked[container] then
		return
	end
	local id = container:GetAttribute(VATTR.Plate)
	if typeof(id) ~= "string" then
		return
	end
	local entry: Tracked = {
		container = container,
		id = id,
		hands = {},
		axis = nil,
		bell = nil,
		lastClock = nil,
		lights = {},
		lit = nil,
		seats = {},
		skates = {},
		center = nil,
		figures = {},
	}
	tracked[container] = entry
	-- Après la « sortie de neige » : les pièces sont à leur place (horloge, repères).
	task.delay(SETTLE, function()
		if container.Parent == nil then
			return
		end
		local ok, err = pcall(function()
			if id == "Station3" then
				setupClock(entry)
			elseif id == "XmasTree" then
				setupTree(entry)
			elseif id == "Rescue" then
				setupCross(entry)
			elseif id == "Bandstand" then
				setupMusic(entry)
			end
			local markers = VillageMarkers.Read(container)
			if id == "Rink1" or id == "Rink2" then
				entry.skates = numberedMarkers(markers, "Skate")
				entry.center = markers.Center -- étape 1 seulement (rond central)
			end
			local seated = DETAILS.SeatedPerPlate[id]
			if seated then
				local seats = numberedMarkers(markers, "Seat")
				for k = 1, math.min(seated, #seats) do
					table.insert(entry.seats, seats[k])
				end
			end
		end)
		if not ok then
			warn(`[VillageDetails] {id} : {err}`)
		end
	end)
	if id == "Fountain" then
		setupFrozen(entry) -- avant l'effet d'apparition (stalactites cachées dès le départ)
	end
end

local function consider(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local parent = instance.Parent
	if parent and parent.Name == Village.FolderName and string.sub(instance.Name, 1, 6) == "Plate_" then
		setup(instance)
	end
end

local function watchValley(valley: Instance)
	if watched[valley] then
		return
	end
	watched[valley] = true
	valley.DescendantAdded:Connect(consider)
	for _, instance in valley:GetDescendants() do
		consider(instance)
	end
end

-- ===== Boucle (TickSeconds) =====

-- Centre de la glace de la vallée (repère `Center` de l'étape 1), monde.
local function rinkCenter(entry: Tracked): Vector3?
	local parent = entry.container.Parent
	if parent == nil then
		return nil
	end
	for _, other in tracked do
		if other.center and other.container.Parent == parent then
			return (other.container:GetPivot() * other.center).Position
		end
	end
	return nil
end

local function updateFigures(entry: Tracked, near: boolean)
	local wanted = #entry.seats + math.min(#entry.skates, DETAILS.MaxSkaters)
	if not near or wanted == 0 then
		if #entry.figures > 0 then
			clearFigures(entry)
		end
		return
	end
	if #entry.figures > 0 then
		return
	end
	local pivot = entry.container:GetPivot()
	local colors = DETAILS.Colors
	for k, seat in entry.seats do
		local model = figure(colors[(k - 1) % #colors + 1], true, pivot * seat)
		table.insert(entry.figures, { model = model, orbit = nil, startedAt = os.clock() })
	end
	local center = rinkCenter(entry)
	if center == nil then
		return
	end
	for k = 1, math.min(#entry.skates, DETAILS.MaxSkaters) do
		local start = pivot * entry.skates[k]
		local orbit = VillageArtRules.Orbit(center, start)
		local model = figure(colors[(k + 1) % #colors + 1], false, start)
		table.insert(entry.figures, { model = model, orbit = orbit, startedAt = os.clock() })
		moving += 1
	end
end

local function updateClock(entry: Tracked, clockTime: number, near: boolean)
	local axis = entry.axis
	if axis == nil or axis.Parent == nil then
		return
	end
	if near then
		local hour, minute = VillageArtRules.HandTurn(clockTime, DETAILS.ClockStart)
		local frame = axis.WorldCFrame
		for _, hand in entry.hands do
			-- Sens horaire vu de face : rotation positive autour de +Z du repère (LookVector = -Z vers le spectateur).
			hand.part.CFrame = frame * CFrame.Angles(0, 0, if hand.minute then minute else hour) * hand.rel
		end
	end
	local bell = entry.bell
	local id = DETAILS.BellSoundId
	if
		bell
		and id ~= ""
		and VillageArtRules.ShouldChime(entry.lastClock, clockTime, DETAILS.BellEveryHours)
		and cameraDistance(bell.WorldPosition) <= DETAILS.BellCutStuds
	then
		local sound = Instance.new("Sound")
		sound.Name = PREFIX .. "Bell"
		sound.SoundId = id
		sound.Volume = DETAILS.BellVolume
		sound.RollOffMaxDistance = DETAILS.BellCutStuds
		sound.Parent = bell
		sound:Play()
		task.delay(6, function()
			sound:Destroy()
		end)
	end
	entry.lastClock = clockTime
end

local function updateTree(entry: Tracked, night: boolean)
	if #entry.lights == 0 or entry.lit == night then
		return
	end
	entry.lit = night
	for _, item in entry.lights do
		if item.part.Parent then
			item.part.Material = if night then item.material else Enum.Material.SmoothPlastic
			item.part.Color = if night then item.color else DETAILS.TreeDayColor
		end
	end
	for _, art in artModels(entry.container) do
		art:SetAttribute("Lit", night)
	end
end

local function tick()
	local phase, clockTime = clockState()
	local night = VillageArtRules.IsNight(phase, clockTime)
	for container, entry in tracked do
		if container.Parent == nil then
			clearFigures(entry)
			tracked[container] = nil
		else
			local pivot = container:GetPivot().Position
			local near = cameraDistance(pivot) <= DETAILS.CutStuds
			updateClock(entry, clockTime, near)
			-- U3 (DEC-082) : guirlande allumée à son tour au crépuscule (graine du sapin), comme les autres lumières.
			updateTree(entry, if phase then LightingController.IsLitAt(pivot) else night)
			updateFigures(entry, near)
		end
	end
end

local function stepSkaters()
	if moving <= 0 then
		return
	end
	local now = os.clock()
	for _, entry in tracked do
		for _, item in entry.figures do
			local orbit = item.orbit
			if orbit and item.model.Parent then
				item.model:PivotTo(VillageArtRules.OrbitPose(orbit, DETAILS.SkaterSpeed, now - item.startedAt))
			end
		end
	end
end

function VillageDetailsController.GetDebug(): { [string]: any }
	local count, figures, hands = 0, 0, 0
	for _, entry in tracked do
		count += 1
		figures += #entry.figures
		hands += #entry.hands
	end
	return { tracked = count, figures = figures, skaters = moving, hands = hands }
end

function VillageDetailsController.Init() end

function VillageDetailsController.Start()
	local container = Instance.new("Folder")
	container.Name = "MET_VillageDetails"
	container.Parent = Workspace
	folder = container
	task.spawn(function()
		local round = 0
		while true do
			if round % 8 == 0 then
				local map = Workspace:FindFirstChild(World.MapName)
				local valleys = if map then map:FindFirstChild(World.ValleysFolderName) else nil
				for index = 1, World.ValleyCount do
					local valley = if valleys then valleys:FindFirstChild(World.ValleyPrefix .. index) else nil
					if valley then
						watchValley(valley)
					end
				end
			end
			round += 1
			local ok, err = pcall(tick)
			if not ok then
				warn(`[VillageDetails] {err}`)
			end
			task.wait(DETAILS.TickSeconds)
		end
	end)
	RunService.Heartbeat:Connect(stepSkaters)
end

return VillageDetailsController
