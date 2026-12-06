--!strict
-- BuildController : mode construction côté client (bâtiments : fantôme, rotation ; piste : tracé point par point ; téléski : 2 gares ; caméra de construction, démolition maintenue) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Principes (D6, GDD §5 et §7 ; docs/TechnicalArchitecture.md §4, §7, §8 quater) :
-- - Le client n'envoie que des INTENTIONS : BuildPlace(kind, x, z, cran), BuildRemove(id), SlopePlace(points
--   locaux à plat), SlopeRemove(id), LiftPlace(bx, bz, tx, tz), LiftRemove(id). Le serveur décide et répond par
--   ActionResult. La validité affichée (vert / couleur de piste / rouge) est INDICATIVE : mêmes règles pures
--   (ConstructionRules, SlopeRules, LiftRules) appliquées aux données répliquées (zones, objets, solde,
--   ouverture, personnage) et au même terrain (rayon vertical local).
-- - Entrées par l'Input Action System seulement (InputController). Catalogue : Piste, Téléski, puis bâtiments
--   (SelectPrev / SelectNext). Sens des boutons selon l'entrée choisie (manette PS5 d'abord) :
--     bâtiment : Croix poser, L1 / R1 pivoter ;
--     piste    : Croix poser un point (du haut vers le bas), L1 retirer le dernier point, R1 valider le tracé ;
--     téléski  : Croix gare du bas puis gare du haut (pose), L1 reprendre la gare du bas ;
--     partout  : Carré maintenu démolir l'objet visé (bâtiment, piste, téléski), Rond quitter ;
--                croix haut (U au clavier) améliorer l'objet visé (location, café, téléski ; jalon 5 :
--                intention BuildUpgrade(id), prix et niveau décidés par le serveur).
-- - Jalon 5 : décoration offerte en attente (attribut GiftsPending > 0) -> aperçu gratuit (fonds non vérifiés).
-- - Visée : manette et tactile -> centre de l'écran ; clavier-souris -> position de la souris (lue, non liée).
-- - Caméra de construction (manette, clavier-souris) : vue plongeante à 55°, déplacement CameraPan, zoom
--   CameraZoom, bornée au gabarit de la vallée ; personnage immobilisé. Tactile (minimal) : caméra normale.
--
-- API (pour HudController) :
--   BuildController.Entries : { string }                   -- "Slope", "Lift", puis Config/Buildings.Order
--   BuildController.StateChanged : Signal<()>             -- relire GetStatus()
--   BuildController.Message : Signal<(string, Tone)>       -- texte à afficher (succès, refus, info)
--   BuildController.GetStatus(): Status
--   BuildController.SelectKind(kind)                       -- clic sur le catalogue du HUD
--   BuildController.DisplayName(kind): string
--   BuildController.ErrorText(code, cost, kind?): string
--   BuildController.SetPointerBlocker(predicate)           -- le HUD dit si la souris est sur l'interface
--   BuildController.Trigger(actionName)                    -- repli tactile

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local ConstructionRules = require(Utilities:WaitForChild("ConstructionRules"))
local Economy = require(Config:WaitForChild("Economy"))
local EconomyRules = require(Utilities:WaitForChild("EconomyRules"))
local Format = require(Utilities:WaitForChild("Format"))
local InputActions = require(Config:WaitForChild("InputActions"))
local LiftRules = require(Utilities:WaitForChild("LiftRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SlopeRules = require(Utilities:WaitForChild("SlopeRules"))
local StationRules = require(Utilities:WaitForChild("StationRules"))
local TrackModels = require(Utilities:WaitForChild("TrackModels"))
local World = require(Config:WaitForChild("World"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local InputController = require(script.Parent:WaitForChild("InputController"))

type Zone = BuildGeometry.Zone
type Placed = ConstructionRules.Placed

export type Mode = "Explore" | "Build"
export type Tone = "success" | "error" | "info"
export type Category = "Building" | "Slope" | "Lift"
-- Aperçu de la piste ou du téléski en cours (indicatif).
export type TrackStatus = {
	category: "Slope" | "Lift",
	placedPoints: number, -- points posés (piste) ou gares posées (téléski : 0 ou 1)
	lengthMeters: number?, -- longueur de l'aperçu (points posés + point visé)
	cost: number?, -- prix de l'aperçu (centimes)
	difficulty: string?, -- couleur de l'aperçu (piste)
	ready: boolean, -- piste : le tracé posé peut être validé (R1) ; téléski : la 2e gare peut être posée
	readyReason: string?, -- refus du tracé posé (piste)
}
export type Status = {
	ready: boolean, -- profil chargé et vallée connue
	mode: Mode,
	kind: string, -- entrée sélectionnée ("Slope", "Lift" ou BuildingKind)
	category: Category,
	rot: number, -- cran 0..23 (bâtiments)
	hasTarget: boolean, -- le pointeur vise le sol de la vallée
	valid: boolean, -- validité locale indicative de l'action Confirm
	reason: string?, -- ActionError (ou code local) si invalide
	cost: number?, -- prix indicatif de l'action en cours (centimes)
	track: TrackStatus?,
	slopeCount: number, -- pistes déjà posées (répliqué)
	liftCount: number, -- téléskis déjà posés (répliqué)
	hoverId: number?, -- objet visé (démolition)
	hoverKind: string?, -- BuildingKind, "Slope" ou "Lift"
	hoverRefund: number?, -- remboursement attendu (centimes), indicatif
	hoverLevel: number?, -- niveau de l'objet visé (jalon 5)
	hoverUpgradeCost: number?, -- prix de l'amélioration de l'objet visé, nil si impossible (indicatif)
	gift: boolean, -- la pose de la décoration sélectionnée serait offerte
	removeProgress: number, -- 0..1 pendant le maintien de Remove
	pending: boolean, -- une intention attend sa réponse
}

type ValleyView = {
	index: number,
	model: Model,
	originCFrame: CFrame,
	zones: { [string]: { Zone } }, -- par ZoneKind
	zoneParts: { [string]: { BasePart } },
	station: Folder,
	boundsMin: Vector3,
	boundsMax: Vector3,
}

type PlacedSlope = { id: number, points: { Vector2 } } -- départ et arrivée seulement (attributs)

local RENDER_STEP_NAME = "MET_Build"
local PITCH = math.rad(55)
local ZOOM_MIN, ZOOM_MAX, ZOOM_START = 30, 320, 110
local PAN_SPEED = 1.2 -- fraction de la distance de caméra par seconde
local ZOOM_SPEED = 160 -- studs par seconde
local PENDING_TIMEOUT = 3
local GHOST_VALID = Color3.fromRGB(70, 210, 110)
local GHOST_INVALID = Color3.fromRGB(230, 70, 70)
local ZONE_COLORS: { [string]: Color3 } = {
	Building = Color3.fromRGB(120, 220, 150),
	Slope = Color3.fromRGB(120, 180, 255),
	Lift = Color3.fromRGB(255, 190, 110),
}
local ZONE_TILE = 24 -- studs : tuiles d'aperçu de zone posées sur le relief
local PREVIEW_LINE_WIDTH = 2
local CABLE_PREVIEW_HEIGHT = 8

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local BATTR = ClientContract.BuildingAttributes
local SATTR = ClientContract.SlopeAttributes
local LATTR = ClientContract.LiftAttributes
local ZATTR = ClientContract.ZoneAttributes

local ENTRIES: { string } = { "Slope", "Lift" }
for _, buildingKind in Buildings.Order do
	table.insert(ENTRIES, buildingKind)
end
table.freeze(ENTRIES)

local BuildController = {}

BuildController.Entries = ENTRIES
BuildController.StateChanged = Signal.new() :: Signal.Signal<()>
BuildController.Message = Signal.new() :: Signal.Signal<string, Tone>

local player = Players.LocalPlayer
local valley: ValleyView? = nil
local mode: Mode = "Explore"
local kindIndex = 1
local rot = 0
local target: { p: Vector2, groundY: number }? = nil
local valid = false
local reason: string? = nil
local actionCost: number? = nil
local trackStatus: TrackStatus? = nil
local hoverModel: Model? = nil
local hoverHighlight: Highlight? = nil
local removeStartedAt: number? = nil
local removeTargetId: number? = nil
local removeProgress = 0
local pendingUntil = 0
local ghost: Model? = nil
local ghostKind: string? = nil
local ghostHighlight: Highlight? = nil
local zoneOverlays: { BasePart } = {}
local zoneOverlayCategory: Category? = nil
local placedCache: { Placed } = {}
local placedSlopes: { PlacedSlope } = {}
local placedLifts: { StationRules.LiftEnds } = {}
local tracePoints: { Vector2 } = {} -- piste : points posés (du haut vers le bas)
local liftBottom: Vector2? = nil -- téléski : gare du bas posée
local evaluationKey = ""
local previewFolder: Folder? = nil
local previewSegments: { Part } = {}
local previewMarkers: { Part } = {}
local focus: Vector3? = nil
local distance = ZOOM_START
local savedHumanoid: { walkSpeed: number, jumpPower: number, jumpHeight: number }? = nil
local usingBuildCamera = false
local lastSignature = ""
local pointerBlocker: ((Vector2) -> boolean)? = nil
local tapRemoveArmed: { id: number, at: number }? = nil
local TAP_REMOVE_WINDOW = 3
local handlers: { [string]: () -> () } = {}

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
local stationParams = RaycastParams.new()
stationParams.FilterType = Enum.RaycastFilterType.Include

local function kind(): string
	return ENTRIES[kindIndex]
end

local function categoryOf(entry: string): Category
	if entry == "Slope" then
		return "Slope"
	elseif entry == "Lift" then
		return "Lift"
	end
	return "Building"
end

local function category(): Category
	return categoryOf(kind())
end

local function message(text: string, tone: Tone)
	BuildController.Message:Fire(text, tone)
end

local function errorText(code: string?, cost: number?, forKind: string?): string
	if code == "Funds" and cost then
		return Strings.FundsNeeded(Format.Money(cost))
	end
	local key = code or "Invalid"
	if forKind == "Slope" and (Strings.SlopeErrors :: any)[key] then
		return (Strings.SlopeErrors :: any)[key]
	end
	if forKind == "Lift" and (Strings.LiftErrors :: any)[key] then
		return (Strings.LiftErrors :: any)[key]
	end
	return (Strings.Errors :: any)[key] or Strings.Errors.Invalid
end

local function cents(): number?
	local value = player:GetAttribute(ATTR.Cents)
	return if typeof(value) == "number" then value else nil
end

function BuildController.DisplayName(entry: string?): string
	if entry == "Slope" then
		return Strings.Track.SlopeName
	elseif entry == "Lift" then
		return Strings.Track.LiftName
	end
	local spec = ConstructionRules.GetSpec(entry)
	return if spec then spec.displayName else "?"
end

-- ===== Objet visé (démolition) =====

-- Genre, identifiant, remboursement indicatif et niveau d'un objet posé (bâtiment, piste, téléski).
local function describePlaced(model: Model): (string?, number?, number?, number?)
	local paid = tonumber(model:GetAttribute(BATTR.Paid)) or 0
	local buildingId = model:GetAttribute(BATTR.BuildingId)
	if typeof(buildingId) == "number" then
		local buildingKind = model:GetAttribute(BATTR.Kind)
		local level = tonumber(model:GetAttribute(BATTR.Level)) or 1
		local refund = ConstructionRules.RefundFor({
			kind = if typeof(buildingKind) == "string" then buildingKind else "",
			level = level,
			paid = paid,
			gifted = model:GetAttribute(BATTR.Gifted) == true,
		})
		return if typeof(buildingKind) == "string" then buildingKind else nil, buildingId, refund, level
	end
	local slopeId = model:GetAttribute(SATTR.SlopeId)
	if typeof(slopeId) == "number" then
		return "Slope", slopeId, EconomyRules.RefundFor("Slope", 1, paid, false), 1
	end
	local liftId = model:GetAttribute(LATTR.LiftId)
	if typeof(liftId) == "number" then
		local level = tonumber(model:GetAttribute(LATTR.Level)) or 1
		return "Lift", liftId, EconomyRules.RefundFor("TBar", level, paid, false), level
	end
	return nil, nil, nil, nil
end

-- Prix indicatif de l'amélioration d'un objet posé (nil : piste, décoration, objet offert, niveau maximal).
local function upgradeCostOf(model: Model, placedKind: string?, level: number?): number?
	if placedKind == nil or level == nil or model:GetAttribute(BATTR.Gifted) == true then
		return nil
	end
	return EconomyRules.UpgradeCost(if placedKind == "Lift" then "TBar" else placedKind, level)
end

local function giftsPending(): number
	local value = player:GetAttribute(ATTR.GiftsPending)
	return if typeof(value) == "number" then value else 0
end

-- La pose de cette entrée serait-elle offerte (décoration et cadeau en attente) ?
local function isGift(entry: string): boolean
	local spec = Buildings.Specs[entry]
	return spec ~= nil and spec.category == "Decor" and giftsPending() > 0
end

-- ===== Statut publié au HUD =====

function BuildController.GetStatus(): Status
	local hoverKind: string?, hoverId: number?, hoverRefund: number?, hoverLevel: number? = nil, nil, nil, nil
	local hoverUpgradeCost: number? = nil
	local hovered = hoverModel
	if hovered then
		hoverKind, hoverId, hoverRefund, hoverLevel = describePlaced(hovered)
		hoverUpgradeCost = upgradeCostOf(hovered, hoverKind, hoverLevel)
	end
	return {
		ready = valley ~= nil,
		mode = mode,
		kind = kind(),
		category = category(),
		rot = rot,
		hasTarget = target ~= nil,
		valid = valid,
		reason = reason,
		cost = actionCost,
		track = trackStatus,
		slopeCount = #placedSlopes,
		liftCount = #placedLifts,
		hoverId = hoverId,
		hoverKind = hoverKind,
		hoverRefund = hoverRefund,
		hoverLevel = hoverLevel,
		hoverUpgradeCost = hoverUpgradeCost,
		gift = isGift(kind()),
		removeProgress = removeProgress,
		pending = os.clock() < pendingUntil,
	}
end

local function publishIfChanged()
	local status = BuildController.GetStatus()
	local track = status.track
	local signature = table.concat({
		tostring(status.ready),
		status.mode,
		status.kind,
		tostring(status.rot),
		tostring(status.hasTarget),
		tostring(status.valid),
		tostring(status.reason),
		tostring(status.cost),
		tostring(status.hoverId),
		tostring(status.hoverLevel),
		tostring(status.gift),
		string.format("%.2f", status.removeProgress),
		tostring(status.pending),
		tostring(status.slopeCount),
		tostring(status.liftCount),
		if track
			then `{track.placedPoints}:{math.floor((track.lengthMeters or 0) + 0.5)}:{track.cost}:{track.difficulty}:{track.ready}`
			else "-",
	}, "|")
	if signature ~= lastSignature then
		lastSignature = signature
		BuildController.StateChanged:Fire()
	end
end

-- ===== Vallée du joueur (données répliquées) =====

local function numberAttr(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

local function refreshPlacedCache()
	local list: { Placed } = {}
	local slopes: { PlacedSlope } = {}
	local lifts: { StationRules.LiftEnds } = {}
	local current = valley
	if current then
		for _, child in current.station:GetChildren() do
			local id = numberAttr(child, BATTR.BuildingId)
			local childKind = child:GetAttribute(BATTR.Kind)
			local x, z, r = numberAttr(child, BATTR.X), numberAttr(child, BATTR.Z), numberAttr(child, BATTR.Rot)
			if id and typeof(childKind) == "string" and x and z and r then
				table.insert(list, { id = id, kind = childKind, x = x, z = z, rot = r })
			end
			local slopeId = numberAttr(child, SATTR.SlopeId)
			local sx, sz = numberAttr(child, SATTR.StartX), numberAttr(child, SATTR.StartZ)
			local ex, ez = numberAttr(child, SATTR.EndX), numberAttr(child, SATTR.EndZ)
			if slopeId and sx and sz and ex and ez then
				table.insert(slopes, { id = slopeId, points = { Vector2.new(sx, sz), Vector2.new(ex, ez) } })
			end
			local liftId = numberAttr(child, LATTR.LiftId)
			local bx, bz = numberAttr(child, LATTR.BottomX), numberAttr(child, LATTR.BottomZ)
			local tx, tz = numberAttr(child, LATTR.TopX), numberAttr(child, LATTR.TopZ)
			if liftId and bx and bz and tx and tz then
				table.insert(lifts, { bottom = Vector2.new(bx, bz), top = Vector2.new(tx, tz) })
			end
		end
	end
	placedCache, placedSlopes, placedLifts = list, slopes, lifts
	evaluationKey = "" -- les règles dépendent des objets posés : réévaluer l'aperçu
end

local function loadValley(index: number): ValleyView?
	local map = Workspace:WaitForChild(World.MapName, 30)
	local container = if map then map:WaitForChild(World.ValleysFolderName, 10) else nil
	local model = if container then container:WaitForChild(World.ValleyPrefix .. index, 10) else nil
	if model == nil or not model:IsA("Model") then
		warn(`[Build] Vallée {index} introuvable côté client`)
		return nil
	end
	local station = model:WaitForChild(World.StationName, 10)
	local zonesContainer = model:WaitForChild(World.ZonesName, 10)
	local originAttr = model:GetAttribute(VATTR.OriginCFrame)
	local originPart = model:FindFirstChild(World.OriginName)
	local originCFrame = if typeof(originAttr) == "CFrame"
		then originAttr
		elseif originPart and originPart:IsA("BasePart") then originPart.CFrame
		else nil
	if station == nil or not station:IsA("Folder") or zonesContainer == nil or originCFrame == nil then
		warn(`[Build] Vallée {index} incomplète côté client (Station, Zones ou OriginCFrame)`)
		return nil
	end
	local zones: { [string]: { Zone } } = { Building = {}, Slope = {}, Lift = {} }
	local zoneParts: { [string]: { BasePart } } = { Building = {}, Slope = {}, Lift = {} }
	for _, descendant in zonesContainer:GetDescendants() do
		local zoneKind = if descendant:IsA("BasePart") then descendant:GetAttribute(ZATTR.ZoneKind) else nil
		if descendant:IsA("BasePart") and (zoneKind == "Building" or zoneKind == "Slope" or zoneKind == "Lift") then
			table.insert(zones[zoneKind], BuildGeometry.ZoneFromPart(originCFrame, descendant.CFrame, descendant.Size))
			table.insert(zoneParts[zoneKind], descendant)
		end
	end
	local boundsMin = model:GetAttribute(VATTR.BoundsMin)
	local boundsMax = model:GetAttribute(VATTR.BoundsMax)
	return {
		index = index,
		model = model,
		originCFrame = originCFrame,
		zones = zones,
		zoneParts = zoneParts,
		station = station,
		boundsMin = if typeof(boundsMin) == "Vector3" then boundsMin else Vector3.new(-200, 0, -120),
		boundsMax = if typeof(boundsMax) == "Vector3" then boundsMax else Vector3.new(200, 0, 440),
	}
end

-- ===== Rayons =====

local function pointerScreen(): Vector2
	local camera = Workspace.CurrentCamera
	if InputController.GetDevice() == "KeyboardMouse" then
		return UserInputService:GetMouseLocation()
	end
	return camera.ViewportSize / 2
end

local function castFromPointer(params: RaycastParams): RaycastResult?
	local camera = Workspace.CurrentCamera
	local screen = pointerScreen()
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	return Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
end

local function groundAt(current: ValleyView, p: Vector2): number?
	local flat = BuildGeometry.ToWorldFlat(current.originCFrame, p)
	local start = Vector3.new(flat.X, current.originCFrame.Y + World.RaycastHeight, flat.Z)
	local result = Workspace:Raycast(start, Vector3.new(0, -2 * World.RaycastHeight, 0), terrainParams)
	return if result then result.Position.Y else nil
end

local function characterLocal(current: ValleyView): Vector2?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	return BuildGeometry.ToLocal(current.originCFrame, root.Position)
end

local function worldAt(current: ValleyView, p: Vector2, height: number): Vector3
	local flat = BuildGeometry.ToWorldFlat(current.originCFrame, p)
	return Vector3.new(flat.X, height, flat.Z)
end

-- ===== Aperçu fantôme (bâtiments) =====

local function destroyGhost()
	if ghost then
		ghost:Destroy()
	end
	ghost, ghostKind, ghostHighlight = nil, nil, nil
end

local function ensureGhost(): Model?
	local wanted = kind()
	if ghost and ghostKind == wanted then
		return ghost
	end
	destroyGhost()
	local model = BuildingModels.Create(wanted)
	if model == nil then
		return nil
	end
	BuildingModels.MakeGhost(model)
	model.Name = "MET_BuildGhost"
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	ghost, ghostKind, ghostHighlight = model, wanted, highlight
	return model
end

-- ===== Aperçu de la piste et du téléski (Parts recyclées, locales au client) =====

local function ensurePreviewFolder(): Folder
	local folder = previewFolder
	if folder == nil or folder.Parent == nil then
		local newFolder = Instance.new("Folder")
		newFolder.Name = "MET_TrackPreview"
		newFolder.Parent = Workspace
		previewFolder = newFolder
		return newFolder
	end
	return folder
end

local function previewPart(pool: { Part }, index: number): Part
	local part = pool[index]
	if part == nil then
		local newPart = Instance.new("Part")
		newPart.Name = "Preview"
		newPart.Anchored = true
		newPart.CanCollide = false
		newPart.CanQuery = false
		newPart.CanTouch = false
		newPart.CastShadow = false
		newPart.Material = Enum.Material.Neon
		newPart.Transparency = 0.35
		pool[index] = newPart
		part = newPart
	end
	part.Parent = ensurePreviewFolder()
	return part
end

local function hidePool(pool: { Part }, fromIndex: number)
	for index = fromIndex, #pool do
		pool[index].Parent = nil
	end
end

local function clearPreview()
	hidePool(previewSegments, 1)
	hidePool(previewMarkers, 1)
end

-- Dessine une ligne brisée (monde) et des repères verticaux aux points donnés.
local function drawPreview(path: { Vector3 }, markers: { Vector3 }, color: Color3, width: number)
	local used = 0
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		local length = (b - a).Magnitude
		if length > 1e-3 then
			used += 1
			local part = previewPart(previewSegments, used)
			part.Color = color
			part.Size = Vector3.new(width, 0.4, length + 0.3)
			part.CFrame = CFrame.lookAt((a + b) / 2, b)
		end
	end
	hidePool(previewSegments, used + 1)
	for index, position in markers do
		local part = previewPart(previewMarkers, index)
		part.Color = color
		part.Size = Vector3.new(1, 6, 1)
		part.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
	end
	hidePool(previewMarkers, #markers + 1)
end

-- Points au sol (monde) d'une liste de points locaux ; hauteur de l'Origin si le terrain manque.
local function groundPoints(current: ValleyView, points: { Vector2 }, lift: number): { Vector3 }
	local list: { Vector3 } = {}
	for _, point in points do
		local height = groundAt(current, point) or current.originCFrame.Y
		table.insert(list, worldAt(current, point, height + lift))
	end
	return list
end

-- ===== Zones (tuiles posées sur le relief, seulement la zone de l'entrée choisie) =====

local function showZones(visible: boolean)
	for _, overlay in zoneOverlays do
		overlay:Destroy()
	end
	table.clear(zoneOverlays)
	zoneOverlayCategory = nil
	local current = valley
	if not visible or current == nil then
		return
	end
	local zoneKind: string = category()
	zoneOverlayCategory = category()
	local color = ZONE_COLORS[zoneKind]
	for _, zonePart in current.zoneParts[zoneKind] do
		local size = zonePart.Size
		local countX = math.max(1, math.ceil(size.X / ZONE_TILE))
		local countZ = math.max(1, math.ceil(size.Z / ZONE_TILE))
		local tileX, tileZ = size.X / countX, size.Z / countZ
		for i = 0, countX - 1 do
			for j = 0, countZ - 1 do
				local offsetX = -size.X / 2 + tileX * (i + 0.5)
				local offsetZ = -size.Z / 2 + tileZ * (j + 0.5)
				local back = zonePart.CFrame:PointToWorldSpace(Vector3.new(offsetX, 0, offsetZ - tileZ / 2))
				local front = zonePart.CFrame:PointToWorldSpace(Vector3.new(offsetX, 0, offsetZ + tileZ / 2))
				local backY = groundAt(current, BuildGeometry.ToLocal(current.originCFrame, back))
				local frontY = groundAt(current, BuildGeometry.ToLocal(current.originCFrame, front))
				if backY and frontY then
					local a = Vector3.new(back.X, backY + 0.3, back.Z)
					local b = Vector3.new(front.X, frontY + 0.3, front.Z)
					local overlay = Instance.new("Part")
					overlay.Name = "MET_ZoneOverlay"
					overlay.Anchored = true
					overlay.CanCollide = false
					overlay.CanQuery = false
					overlay.CanTouch = false
					overlay.CastShadow = false
					overlay.Material = Enum.Material.SmoothPlastic
					overlay.Color = color
					overlay.Transparency = 0.78
					overlay.Size = Vector3.new(math.max(1, tileX - 1), 0.2, math.max(1, (b - a).Magnitude - 1))
					overlay.CFrame = CFrame.lookAt((a + b) / 2, b)
					overlay.Parent = Workspace
					table.insert(zoneOverlays, overlay)
				end
			end
		end
	end
end

-- ===== Objet visé =====

local function setHover(model: Model?)
	if hoverModel == model then
		return
	end
	if hoverHighlight then
		hoverHighlight:Destroy()
		hoverHighlight = nil
	end
	hoverModel = model
	removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
	if model then
		local highlight = Instance.new("Highlight")
		highlight.FillColor = GHOST_INVALID
		highlight.FillTransparency = 0.75
		highlight.OutlineColor = GHOST_INVALID
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
		hoverHighlight = highlight
	end
end

-- ===== Caméra de construction et personnage =====

local function humanoid(): Humanoid?
	local character = player.Character
	local found = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return found
end

local function freezeCharacter(freeze: boolean)
	local h = humanoid()
	if freeze then
		if h and savedHumanoid == nil then
			savedHumanoid = { walkSpeed = h.WalkSpeed, jumpPower = h.JumpPower, jumpHeight = h.JumpHeight }
			h.WalkSpeed = 0
			h.JumpPower = 0
			h.JumpHeight = 0
		end
	else
		local saved = savedHumanoid
		if h and saved then
			h.WalkSpeed = saved.walkSpeed
			h.JumpPower = saved.jumpPower
			h.JumpHeight = saved.jumpHeight
		end
		savedHumanoid = nil
	end
end

local function clampFocus(current: ValleyView, world: Vector3): Vector3
	local p = BuildGeometry.ToLocal(current.originCFrame, world)
	local clamped = Vector2.new(
		math.clamp(p.X, current.boundsMin.X, current.boundsMax.X),
		math.clamp(p.Y, current.boundsMin.Z, current.boundsMax.Z)
	)
	local y = groundAt(current, clamped) or world.Y
	local flat = BuildGeometry.ToWorldFlat(current.originCFrame, clamped)
	return Vector3.new(flat.X, y, flat.Z)
end

local function startBuildCamera(current: ValleyView)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local start = if root and root:IsA("BasePart") then root.Position else current.originCFrame.Position
	focus = clampFocus(current, start)
	distance = ZOOM_START
	camera.CameraType = Enum.CameraType.Scriptable
	usingBuildCamera = true
end

local function stopBuildCamera()
	if not usingBuildCamera then
		return
	end
	usingBuildCamera = false
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local h = humanoid()
	if h then
		camera.CameraSubject = h
	end
end

local function updateCamera(current: ValleyView, dt: number)
	local currentFocus = focus
	if not usingBuildCamera or currentFocus == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local pan = InputController.GetState("CameraPan")
	local zoom = InputController.GetState("CameraZoom")
	if typeof(zoom) == "number" and zoom ~= 0 then
		distance = math.clamp(distance - zoom * ZOOM_SPEED * dt, ZOOM_MIN, ZOOM_MAX)
	end
	if typeof(pan) == "Vector2" and pan.Magnitude > 0.05 then
		local look = camera.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		local right = camera.CFrame.RightVector
		right = Vector3.new(right.X, 0, right.Z)
		if forward.Magnitude > 1e-3 and right.Magnitude > 1e-3 then
			local move = (right.Unit * pan.X + forward.Unit * pan.Y) * distance * PAN_SPEED * dt
			currentFocus = clampFocus(current, currentFocus + move)
			focus = currentFocus
		end
	end
	-- Vue fixe tournée vers le haut de la vallée (+Z local, le versant) : même cap pour les 6 vallées.
	local uphill = current.originCFrame:VectorToWorldSpace(Vector3.zAxis)
	local offset = -uphill * math.cos(PITCH) * distance + Vector3.yAxis * math.sin(PITCH) * distance
	camera.CFrame = CFrame.lookAt(currentFocus + offset, currentFocus)
end

-- ===== Évaluation de l'action en cours =====

local function slopeContext(current: ValleyView): SlopeRules.SlopeContext
	return {
		zones = current.zones.Slope,
		slopeCount = #placedSlopes,
		lifts = placedLifts,
		heightAt = function(p: Vector2): number?
			return groundAt(current, p)
		end,
		balance = cents(),
		checkReach = true,
		reachFrom = characterLocal(current),
	}
end

local function liftContext(current: ValleyView): LiftRules.LiftContext
	return {
		zones = current.zones.Lift,
		liftCount = #placedLifts,
		slopes = placedSlopes,
		heightAt = function(p: Vector2): number?
			return groundAt(current, p)
		end,
		balance = cents(),
		allowSwap = true,
		checkReach = true,
		reachFrom = characterLocal(current),
	}
end

local function updateBuildingTarget(current: ValleyView, p: Vector2, groundY: number)
	clearPreview()
	trackStatus = nil
	local model = ensureGhost()
	if model == nil then
		valid, reason, actionCost = false, "Invalid", nil
		return
	end
	local gift = isGift(kind())
	local ok, refusal, price = ConstructionRules.CheckPlacement({
		zones = current.zones.Building,
		buildings = placedCache,
		stationOpen = player:GetAttribute(ATTR.StationOpen) == true,
		balance = if gift then nil else cents(),
		checkReach = true,
		reachFrom = characterLocal(current),
	}, kind(), p.X, p.Y, rot)
	valid, reason, actionCost = ok, refusal, if gift then 0 else price
	model:PivotTo(BuildGeometry.ObjectCFrame(current.originCFrame, p, rot, groundY))
	model.Parent = Workspace
	local highlight = ghostHighlight
	if highlight then
		local color = if ok then GHOST_VALID else GHOST_INVALID
		highlight.FillColor = color
		highlight.OutlineColor = color
	end
end

-- Piste : aperçu = points posés + point visé ; « valide » = le point visé peut être ajouté.
local function updateSlopeTarget(current: ValleyView, p: Vector2)
	destroyGhost()
	local context = slopeContext(current)
	local draft = table.clone(tracePoints)
	local last = tracePoints[#tracePoints]
	if last == nil or (p - last).Magnitude >= World.TrackMinSegment then
		table.insert(draft, p)
	end
	local ok: boolean, refusal: string?, metrics: SlopeRules.SlopeMetrics?, price: number? = false, nil, nil, nil
	if #placedSlopes >= 1 then
		ok, refusal, metrics, price = false, "Cap", nil, nil
	elseif #draft >= 2 then
		ok, refusal, metrics, price = SlopeRules.Evaluate(context, draft, false)
	else
		-- Premier point : dans le couloir, sur le terrain, à portée.
		local inZone = BuildGeometry.PointInAnyZone(context.zones, p) and groundAt(current, p) ~= nil
		local inReach = ConstructionRules.WithinReach(context.reachFrom, { p })
		ok = inZone and inReach
		refusal = if not inZone then "OutOfZone" elseif not inReach then "TooFar" else nil
	end
	if #draft > Economy.Slope.MaxPoints then
		ok, refusal = false, "Invalid"
	end
	-- Tracé déjà posé (sans le point visé) : peut-il être validé ?
	local readyOk: boolean, readyReason: string? = false, "TooFewPoints"
	if #tracePoints >= Economy.Slope.MinPoints then
		local finalOk, finalReason = SlopeRules.Evaluate(context, tracePoints, true)
		readyOk, readyReason = finalOk, finalReason
	end
	valid, reason, actionCost = ok, refusal, price
	trackStatus = {
		category = "Slope",
		placedPoints = #tracePoints,
		lengthMeters = if metrics then metrics.lengthMeters else nil,
		cost = price,
		difficulty = if metrics then metrics.difficulty else nil,
		ready = readyOk,
		readyReason = readyReason,
	}
	local color = if ok and metrics
		then (TrackModels.DifficultyColors :: any)[metrics.difficulty] or GHOST_VALID
		elseif ok then GHOST_VALID
		else GHOST_INVALID
	local path: { Vector3 }
	if metrics then
		path = {}
		for index, sample in metrics.samples do
			table.insert(path, worldAt(current, sample, metrics.heights[index] + 0.4))
		end
	else
		path = groundPoints(current, draft, 0.4)
	end
	drawPreview(path, groundPoints(current, draft, 0), color, PREVIEW_LINE_WIDTH)
end

-- Téléski : avant la gare du bas, aperçu d'une gare ; ensuite, ligne gare du bas -> point visé.
local function updateLiftTarget(current: ValleyView, p: Vector2)
	destroyGhost()
	local context = liftContext(current)
	local bottom = liftBottom
	local ok: boolean, refusal: string?, metrics: LiftRules.LiftMetrics?, price: number? = false, nil, nil, nil
	if #placedLifts >= 1 then
		ok, refusal, price = false, "Cap", Economy.Lift.Cost
	elseif bottom == nil then
		local inZone = BuildGeometry.PointInAnyZone(context.zones, p) and groundAt(current, p) ~= nil
		local inReach = ConstructionRules.WithinReach(context.reachFrom, { p })
		ok = inZone and inReach
		refusal = if not inZone then "OutOfZone" elseif not inReach then "TooFar" else nil
		price = Economy.Lift.Cost
	else
		ok, refusal, metrics, price = LiftRules.Evaluate(context, bottom, p, true)
	end
	valid, reason, actionCost = ok, refusal, price
	trackStatus = {
		category = "Lift",
		placedPoints = if bottom then 1 else 0,
		lengthMeters = if metrics then metrics.lengthMeters else nil,
		cost = price,
		difficulty = nil,
		ready = bottom ~= nil and ok,
		readyReason = refusal,
	}
	local color = if ok then GHOST_VALID else GHOST_INVALID
	local ends = if bottom then { bottom, p } else { p }
	local markers = groundPoints(current, ends, 0)
	local cable: { Vector3 } = {}
	if bottom then
		cable = groundPoints(current, ends, CABLE_PREVIEW_HEIGHT)
	end
	drawPreview(cable, markers, color, PREVIEW_LINE_WIDTH)
end

local function updateTarget(current: ValleyView)
	local hit = castFromPointer(terrainParams)
	if hit == nil then
		target, valid, reason, actionCost = nil, false, "NoTarget", nil
		if ghost then
			ghost.Parent = nil
		end
		clearPreview()
		evaluationKey = ""
		return
	end
	local p = BuildGeometry.SnapPoint(BuildGeometry.ToLocal(current.originCFrame, hit.Position))
	local groundY = groundAt(current, p) or hit.Position.Y
	target = { p = p, groundY = groundY }
	-- Réévalue seulement si quelque chose a changé (les pistes mesurent le terrain : ~50 rayons).
	local key = table.concat({
		kind(),
		tostring(rot),
		tostring(p),
		tostring(#tracePoints),
		tostring(liftBottom),
		tostring(cents()),
		tostring(player:GetAttribute(ATTR.StationOpen)),
		tostring(characterLocal(current)),
	}, "|")
	if key == evaluationKey then
		return
	end
	evaluationKey = key
	local currentCategory = category()
	if currentCategory == "Slope" then
		updateSlopeTarget(current, p)
	elseif currentCategory == "Lift" then
		updateLiftTarget(current, p)
	else
		updateBuildingTarget(current, p, groundY)
	end
end

local function updateHover(current: ValleyView)
	stationParams.FilterDescendantsInstances = { current.station }
	local hit = castFromPointer(stationParams)
	local found: Model? = nil
	if hit then
		local instance: Instance? = hit.Instance
		while instance and instance ~= current.station do
			if
				instance:IsA("Model")
				and (
					instance:GetAttribute(BATTR.BuildingId) ~= nil
					or instance:GetAttribute(SATTR.SlopeId) ~= nil
					or instance:GetAttribute(LATTR.LiftId) ~= nil
				)
			then
				found = instance
				break
			end
			instance = instance.Parent
		end
	end
	if found and found:GetAttribute(BATTR.OwnerUserId) ~= player.UserId then
		found = nil
	end
	setHover(found)
end

local function sendRemove(model: Model)
	local placedKind, id = describePlaced(model)
	if id == nil then
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	message(Strings.Removing(BuildController.DisplayName(placedKind)), "info")
	if placedKind == "Slope" then
		Net.FireServer(Network.Names.SlopeRemove, id)
	elseif placedKind == "Lift" then
		Net.FireServer(Network.Names.LiftRemove, id)
	else
		Net.FireServer(Network.Names.BuildRemove, id)
	end
end

-- Jalon 5 : intention d'amélioration de l'objet visé (le serveur vérifie propriétaire, niveau, prix, fonds).
local function sendUpgrade()
	if mode ~= "Build" then
		return
	end
	local model = hoverModel
	if model == nil then
		message(Strings.Errors.NoUpgradeTarget, "error")
		return
	end
	local placedKind, id, _, level = describePlaced(model)
	if id == nil or placedKind == "Slope" then
		message(Strings.Errors.NoUpgradeTarget, "error")
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	local cost = upgradeCostOf(model, placedKind, level)
	if cost == nil then
		local spec = Buildings.Specs[placedKind or ""]
		local isDecor = spec ~= nil and spec.category == "Decor"
		message(if isDecor then Strings.UpgradeErrors.Invalid else Strings.UpgradeErrors.Cap, "error")
		return
	end
	local balance = cents()
	if balance ~= nil and balance < cost then
		message(Strings.FundsNeeded(Format.Money(cost)), "error")
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.BuildUpgrade, id)
end

local function hoveredId(model: Model): number?
	local _, id = describePlaced(model)
	return id
end

local function updateRemoveHold()
	local startedAt = removeStartedAt
	local model = hoverModel
	if startedAt == nil or model == nil then
		removeProgress = 0
		return
	end
	if hoveredId(model) ~= removeTargetId then
		removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		return
	end
	removeProgress = math.clamp((os.clock() - startedAt) / InputActions.RemoveHoldSeconds, 0, 1)
	if removeProgress >= 1 then
		removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		sendRemove(model)
	end
end

local function step(dt: number)
	local current = valley
	if current == nil or mode ~= "Build" then
		return
	end
	updateCamera(current, dt)
	updateTarget(current)
	updateHover(current)
	updateRemoveHold()
	publishIfChanged()
end

-- ===== Entrée / sortie du mode =====

local function resetDrafts()
	table.clear(tracePoints)
	liftBottom = nil
	trackStatus = nil
	evaluationKey = ""
	clearPreview()
end

local function enterBuild()
	local current = valley
	if current == nil or mode == "Build" then
		return
	end
	mode = "Build"
	refreshPlacedCache()
	InputController.SetContext("Build", true)
	if InputController.GetDevice() ~= "Touch" then
		freezeCharacter(true)
		startBuildCamera(current)
	end
	showZones(true)
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
	publishIfChanged()
end

local function exitBuild()
	if mode ~= "Build" then
		return
	end
	mode = "Explore"
	RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	InputController.SetContext("Build", false)
	InputController.ResetStates({ "CameraPan", "CameraZoom", "Remove", "Confirm" })
	destroyGhost()
	resetDrafts()
	setHover(nil)
	showZones(false)
	stopBuildCamera()
	freezeCharacter(false)
	target = nil
	publishIfChanged()
end

local function pointerOverInterface(): boolean
	if InputController.GetDevice() ~= "KeyboardMouse" then
		return false
	end
	local blocker = pointerBlocker
	if blocker == nil then
		return false
	end
	local inset = GuiService:GetGuiInset()
	return blocker(UserInputService:GetMouseLocation() - inset)
end

local function selectIndex(index: number)
	if index == kindIndex then
		return
	end
	kindIndex = index
	resetDrafts()
	if mode == "Build" and zoneOverlayCategory ~= category() then
		showZones(true)
	end
	publishIfChanged()
end

-- Piste : valider le tracé posé (R1).
local function validateTrace()
	if mode ~= "Build" or category() ~= "Slope" then
		return
	end
	local current = valley
	if current == nil then
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	if #tracePoints < Economy.Slope.MinPoints then
		message(Strings.SlopeErrors.TooFewPoints, "error")
		return
	end
	local ok, refusal, _, price = SlopeRules.Evaluate(slopeContext(current), tracePoints, true)
	if not ok then
		message(errorText(refusal, price, "Slope"), "error")
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.SlopePlace, SlopeRules.ToFlat(tracePoints))
	publishIfChanged()
end

-- Piste : retirer le dernier point (L1) ; téléski : reprendre la gare du bas.
local function undoTrackPoint()
	if category() == "Slope" and #tracePoints > 0 then
		table.remove(tracePoints)
	elseif category() == "Lift" then
		liftBottom = nil
	end
	evaluationKey = ""
	publishIfChanged()
end

local function confirm()
	if mode ~= "Build" or pointerOverInterface() then
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	local current = target
	if current == nil then
		message(Strings.Errors.NoTarget, "error")
		return
	end
	local entry = kind()
	if not valid then
		message(errorText(reason, actionCost, entry), "error")
		return
	end
	local currentCategory = category()
	if currentCategory == "Slope" then
		local last = tracePoints[#tracePoints]
		if last == nil or (current.p - last).Magnitude >= World.TrackMinSegment then
			table.insert(tracePoints, current.p)
			evaluationKey = ""
		end
	elseif currentCategory == "Lift" then
		local bottom = liftBottom
		if bottom == nil then
			liftBottom = current.p
			evaluationKey = ""
			message(Strings.Track.LiftTopNext, "info")
		else
			pendingUntil = os.clock() + PENDING_TIMEOUT
			Net.FireServer(Network.Names.LiftPlace, bottom.X, bottom.Y, current.p.X, current.p.Y)
		end
	else
		pendingUntil = os.clock() + PENDING_TIMEOUT
		Net.FireServer(Network.Names.BuildPlace, entry, current.p.X, current.p.Y, rot)
	end
	publishIfChanged()
end

-- ===== API =====

-- Texte lisible d'un refus (ActionError ou code local), avec le prix pour "Funds" ; textes propres à la piste et
-- au téléski si `forKind` vaut "Slope" ou "Lift".
function BuildController.ErrorText(code: string?, cost: number?, forKind: string?): string
	return errorText(code, cost, forKind)
end

function BuildController.SelectKind(wanted: string)
	for index, candidate in ENTRIES do
		if candidate == wanted then
			selectIndex(index)
			return
		end
	end
end

function BuildController.SetPointerBlocker(predicate: (Vector2) -> boolean)
	pointerBlocker = predicate
end

local RESULT_KINDS: { [string]: boolean } = {
	BuildPlace = true,
	BuildRemove = true,
	SlopePlace = true,
	SlopeRemove = true,
	LiftPlace = true,
	LiftRemove = true,
	BuildUpgrade = true,
}

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	if not RESULT_KINDS[result.action] then
		return
	end
	pendingUntil = 0
	local action = result.action
	local resultKind = if action == "SlopePlace" or action == "SlopeRemove"
		then "Slope"
		elseif action == "LiftPlace" or action == "LiftRemove" then "Lift"
		else result.kind
	local name = BuildController.DisplayName(resultKind)
	if result.ok and action == "SlopePlace" then
		table.clear(tracePoints)
		local difficulty = (Strings.Difficulty :: any)[result.difficulty or ""] or ""
		message(Strings.SlopePlaced(result.lengthMeters or 0, Format.Money(result.cost or 0), difficulty), "success")
	elseif result.ok and action == "LiftPlace" then
		liftBottom = nil
		message(Strings.LiftPlaced(result.lengthMeters or 0, Format.Money(result.cost or 0)), "success")
	elseif result.ok and action == "BuildPlace" and result.gifted then
		message(Strings.GiftPlaced(name), "success")
	elseif result.ok and action == "BuildPlace" then
		message(Strings.Placed(name, Format.Money(result.cost or 0)), "success")
	elseif result.ok and action == "BuildUpgrade" then
		message(Strings.Upgraded(name, result.level or 2, Format.Money(result.cost or 0)), "success")
	elseif result.ok then
		message(Strings.Removed(name, Format.Money(result.refund or 0)), "success")
	elseif action == "BuildUpgrade" and (Strings.UpgradeErrors :: any)[result.error or ""] then
		message((Strings.UpgradeErrors :: any)[result.error or ""], "error")
	else
		message(errorText(result.error, result.cost, resultKind), "error")
	end
	evaluationKey = ""
	publishIfChanged()
end

-- Repli tactile (si InputBinding.UIButton est refusé) : le HUD appelle Trigger(nom) au clic d'un bouton.
-- Démolir au toucher : deux appuis sur le même objet en moins de TAP_REMOVE_WINDOW s (confirmation).
function BuildController.Trigger(name: InputActions.ActionName)
	if name == "Remove" then
		local model = hoverModel
		local id = if model then hoveredId(model) else nil
		if model == nil or id == nil then
			message(Strings.Errors.NoRemoveTarget, "error")
			return
		end
		local armed = tapRemoveArmed
		if armed and armed.id == id and os.clock() - armed.at <= TAP_REMOVE_WINDOW then
			tapRemoveArmed = nil
			sendRemove(model)
		else
			tapRemoveArmed = { id = id, at = os.clock() }
			message(Strings.TapAgainToRemove, "info")
		end
		return
	end
	local handler = handlers[name]
	if handler then
		handler()
	end
end

local function connectActions()
	local function onPressed(name: InputActions.ActionName, callback: () -> ())
		handlers[name] = callback
		local action = InputController.GetAction(name)
		if action == nil then
			warn(`[Build] Action {name} absente`)
			return
		end
		action.Pressed:Connect(callback)
	end
	onPressed("ToggleBuild", function()
		if mode == "Build" then
			exitBuild()
		else
			enterBuild()
		end
	end)
	onPressed("Cancel", exitBuild)
	onPressed("Confirm", confirm)
	-- L1 / R1 : rotation des bâtiments ; piste : retirer le dernier point / valider ; téléski : reprendre la gare.
	onPressed("RotateLeft", function()
		if category() == "Building" then
			rot = BuildGeometry.RotateStep(rot, -1)
			publishIfChanged()
		else
			undoTrackPoint()
		end
	end)
	onPressed("RotateRight", function()
		if category() == "Building" then
			rot = BuildGeometry.RotateStep(rot, 1)
			publishIfChanged()
		elseif category() == "Slope" then
			validateTrace()
		end
	end)
	onPressed("SelectPrev", function()
		selectIndex((kindIndex - 2) % #ENTRIES + 1)
	end)
	onPressed("SelectNext", function()
		selectIndex(kindIndex % #ENTRIES + 1)
	end)
	onPressed("Upgrade", sendUpgrade)
	onPressed("Remove", function()
		if mode ~= "Build" then
			return
		end
		local model = hoverModel
		if model == nil then
			message(Strings.Errors.NoRemoveTarget, "error")
			return
		end
		removeStartedAt = os.clock()
		removeTargetId = hoveredId(model)
	end)
	local removeAction = InputController.GetAction("Remove")
	if removeAction then
		removeAction.Released:Connect(function()
			removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		end)
	end
end

-- Attend profil et vallée, puis active le contexte Explore. Rappelée si la vallée change.
local function bindValley()
	local index = player:GetAttribute(ATTR.ValleyIndex)
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	if typeof(index) ~= "number" or index < 1 or not loaded then
		return
	end
	if valley and valley.index == index then
		return
	end
	exitBuild()
	local current = loadValley(index)
	valley = current
	if current == nil then
		return
	end
	terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
	current.station.ChildAdded:Connect(function()
		task.defer(refreshPlacedCache)
	end)
	current.station.ChildRemoved:Connect(function()
		task.defer(refreshPlacedCache)
	end)
	refreshPlacedCache()
	InputController.SetContext("Explore", true)
	publishIfChanged()
end

function BuildController.Start()
	connectActions()
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	player:GetAttributeChangedSignal(ATTR.ValleyIndex):Connect(function()
		task.spawn(bindValley)
	end)
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(function()
		task.spawn(bindValley)
	end)
	player.CharacterAdded:Connect(function()
		-- Nouveau personnage (réapparition) : ses valeurs de déplacement sont neuves.
		savedHumanoid = nil
		if mode == "Build" and usingBuildCamera then
			freezeCharacter(true)
		end
	end)
	task.spawn(bindValley)
end

return BuildController
