--!strict
-- BuildController : mode construction côté client (aperçu fantôme, rotation par crans, caméra de construction, pose, démolition maintenue) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Principes (D6, GDD §5 et §7 ; docs/TechnicalArchitecture.md §4 et §7) :
-- - Le client n'envoie que des INTENTIONS : BuildPlace(kind, x, z locaux, cran) et BuildRemove(id). Le serveur
--   décide (ConstructionService) et répond par ActionResult. La validité affichée (vert / rouge) est INDICATIVE :
--   mêmes règles pures (ConstructionRules) appliquées aux données répliquées (zones, bâtiments, solde, ouverture).
-- - Entrées par l'Input Action System seulement (InputController) : contexte Explore (ToggleBuild) et Build
--   (Confirm, Cancel, RotateLeft/Right, SelectPrev/Next, Remove maintenu, CameraPan, CameraZoom).
-- - Visée : manette et tactile -> centre de l'écran ; clavier-souris -> position de la souris (lue, non liée).
-- - Caméra de construction (manette, clavier-souris) : vue plongeante à 55°, déplacement CameraPan, zoom
--   CameraZoom, bornée au gabarit de la vallée ; personnage immobilisé. Tactile (minimal) : caméra normale,
--   le joueur marche avec le stick à l'écran et vise au centre.
--
-- API (pour HudController) :
--   BuildController.StateChanged : Signal<()>             -- relire GetStatus()
--   BuildController.Message : Signal<(string, Tone)>       -- texte à afficher (succès, refus, info)
--   BuildController.GetStatus(): Status
--   BuildController.SelectKind(kind)                       -- clic sur le catalogue du HUD
--   BuildController.SetPointerBlocker(predicate)           -- le HUD dit si la souris est sur l'interface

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
local Format = require(Utilities:WaitForChild("Format"))
local InputActions = require(Config:WaitForChild("InputActions"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local World = require(Config:WaitForChild("World"))

local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local InputController = require(script.Parent:WaitForChild("InputController"))

type Zone = BuildGeometry.Zone
type Placed = ConstructionRules.Placed

export type Mode = "Explore" | "Build"
export type Tone = "success" | "error" | "info"
export type Status = {
	ready: boolean, -- profil chargé et vallée connue
	mode: Mode,
	kind: string, -- genre sélectionné
	rot: number, -- cran 0..23
	hasTarget: boolean, -- le pointeur vise le sol de la vallée
	valid: boolean, -- validité locale indicative
	reason: string?, -- ActionError local si invalide
	hoverId: number?, -- bâtiment visé (démolition)
	hoverKind: string?,
	hoverRefund: number?, -- remboursement attendu (centimes) du bâtiment visé, indicatif
	removeProgress: number, -- 0..1 pendant le maintien de Remove
	pending: boolean, -- une intention attend sa réponse
}

type ValleyView = {
	index: number,
	model: Model,
	originCFrame: CFrame,
	zones: { Zone },
	zoneParts: { BasePart },
	station: Folder,
	boundsMin: Vector3,
	boundsMax: Vector3,
}

local RENDER_STEP_NAME = "MET_Build"
local PITCH = math.rad(55)
local ZOOM_MIN, ZOOM_MAX, ZOOM_START = 30, 260, 110
local PAN_SPEED = 1.2 -- fraction de la distance de caméra par seconde
local ZOOM_SPEED = 160 -- studs par seconde
local PENDING_TIMEOUT = 3
local GHOST_VALID = Color3.fromRGB(70, 210, 110)
local GHOST_INVALID = Color3.fromRGB(230, 70, 70)
local ZONE_COLOR = Color3.fromRGB(120, 220, 150)

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local BATTR = ClientContract.BuildingAttributes
local ZATTR = ClientContract.ZoneAttributes

local BuildController = {}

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
local placedCache: { Placed } = {}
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
	return Buildings.Order[kindIndex]
end

local function message(text: string, tone: Tone)
	BuildController.Message:Fire(text, tone)
end

local function errorText(code: string?, cost: number?): string
	if code == "Funds" and cost then
		return Strings.FundsNeeded(Format.Money(cost))
	end
	return (Strings.Errors :: any)[code or "Invalid"] or Strings.Errors.Invalid
end

-- ===== Statut publié au HUD =====

function BuildController.GetStatus(): Status
	return {
		ready = valley ~= nil,
		mode = mode,
		kind = kind(),
		rot = rot,
		hasTarget = target ~= nil,
		valid = valid,
		reason = reason,
		hoverId = if hoverModel then hoverModel:GetAttribute(BATTR.BuildingId) :: number? else nil,
		hoverKind = if hoverModel then hoverModel:GetAttribute(BATTR.Kind) :: string? else nil,
		hoverRefund = if hoverModel
			then ConstructionRules.RefundFor({
				paid = tonumber(hoverModel:GetAttribute(BATTR.Paid)) or 0,
				gifted = hoverModel:GetAttribute(BATTR.Gifted) == true,
			})
			else nil,
		removeProgress = removeProgress,
		pending = os.clock() < pendingUntil,
	}
end

local function publishIfChanged()
	local status = BuildController.GetStatus()
	local signature = table.concat({
		tostring(status.ready),
		status.mode,
		status.kind,
		tostring(status.rot),
		tostring(status.hasTarget),
		tostring(status.valid),
		tostring(status.reason),
		tostring(status.hoverId),
		string.format("%.2f", status.removeProgress),
		tostring(status.pending),
	}, "|")
	if signature ~= lastSignature then
		lastSignature = signature
		BuildController.StateChanged:Fire()
	end
end

-- ===== Vallée du joueur (données répliquées) =====

local function refreshPlacedCache()
	local list: { Placed } = {}
	local current = valley
	if current then
		for _, child in current.station:GetChildren() do
			local id = child:GetAttribute(BATTR.BuildingId)
			local childKind = child:GetAttribute(BATTR.Kind)
			local x, z, r = child:GetAttribute(BATTR.X), child:GetAttribute(BATTR.Z), child:GetAttribute(BATTR.Rot)
			if
				typeof(id) == "number"
				and typeof(childKind) == "string"
				and typeof(x) == "number"
				and typeof(z) == "number"
				and typeof(r) == "number"
			then
				table.insert(list, { id = id, kind = childKind, x = x, z = z, rot = r })
			end
		end
	end
	placedCache = list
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
	local zones: { Zone } = {}
	local zoneParts: { BasePart } = {}
	for _, descendant in zonesContainer:GetDescendants() do
		if descendant:IsA("BasePart") and descendant:GetAttribute(ZATTR.ZoneKind) == "Building" then
			table.insert(zones, BuildGeometry.ZoneFromPart(originCFrame, descendant.CFrame, descendant.Size))
			table.insert(zoneParts, descendant)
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

-- ===== Aperçu fantôme =====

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

local function showZones(visible: boolean)
	for _, overlay in zoneOverlays do
		overlay:Destroy()
	end
	table.clear(zoneOverlays)
	local current = valley
	if not visible or current == nil then
		return
	end
	-- Surfaces translucides LOCALES au ras de la neige (les Parts de zone, invisibles, ne changent pas).
	for _, zonePart in current.zoneParts do
		local center = BuildGeometry.ToLocal(current.originCFrame, zonePart.Position)
		local groundY = groundAt(current, center) or current.originCFrame.Y
		local overlay = Instance.new("Part")
		overlay.Name = "MET_ZoneOverlay"
		overlay.Anchored = true
		overlay.CanCollide = false
		overlay.CanQuery = false
		overlay.CanTouch = false
		overlay.CastShadow = false
		overlay.Material = Enum.Material.SmoothPlastic
		overlay.Color = ZONE_COLOR
		overlay.Transparency = 0.8
		overlay.Size = Vector3.new(zonePart.Size.X, 0.2, zonePart.Size.Z)
		overlay.CFrame = zonePart.CFrame.Rotation
			+ Vector3.new(zonePart.Position.X, groundY + 0.15, zonePart.Position.Z)
		overlay.Parent = Workspace
		table.insert(zoneOverlays, overlay)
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
	-- Vue fixe tournée vers le haut de la vallée (+Z local, la future piste) : la vallée est placée par
	-- translation seule, ce cap est le même pour les 6 vallées.
	local uphill = current.originCFrame:VectorToWorldSpace(Vector3.zAxis)
	local offset = -uphill * math.cos(PITCH) * distance + Vector3.yAxis * math.sin(PITCH) * distance
	camera.CFrame = CFrame.lookAt(currentFocus + offset, currentFocus)
end

-- ===== Boucle du mode construction =====

local function updateTarget(current: ValleyView)
	local hit = castFromPointer(terrainParams)
	local model = ensureGhost()
	if hit == nil or model == nil then
		target, valid, reason = nil, false, "NoTarget"
		if model then
			model.Parent = nil
		end
		return
	end
	local p = BuildGeometry.SnapPoint(BuildGeometry.ToLocal(current.originCFrame, hit.Position))
	local groundY = groundAt(current, p) or hit.Position.Y
	target = { p = p, groundY = groundY }
	local cents = player:GetAttribute(ATTR.Cents)
	local ok, refusal = ConstructionRules.CheckPlacement({
		zones = current.zones,
		buildings = placedCache,
		stationOpen = player:GetAttribute(ATTR.StationOpen) == true,
		balance = if typeof(cents) == "number" then cents else nil,
	}, kind(), p.X, p.Y, rot)
	valid, reason = ok, refusal
	model:PivotTo(BuildGeometry.ObjectCFrame(current.originCFrame, p, rot, groundY))
	model.Parent = Workspace
	local highlight = ghostHighlight
	if highlight then
		local color = if ok then GHOST_VALID else GHOST_INVALID
		highlight.FillColor = color
		highlight.OutlineColor = color
	end
end

local function updateHover(current: ValleyView)
	stationParams.FilterDescendantsInstances = { current.station }
	local hit = castFromPointer(stationParams)
	local found: Model? = nil
	if hit then
		local instance: Instance? = hit.Instance
		while instance and instance ~= current.station do
			if instance:IsA("Model") and instance:GetAttribute(BATTR.BuildingId) ~= nil then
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
	local id = model:GetAttribute(BATTR.BuildingId)
	if typeof(id) ~= "number" then
		return
	end
	local spec = ConstructionRules.GetSpec(model:GetAttribute(BATTR.Kind))
	pendingUntil = os.clock() + PENDING_TIMEOUT
	message(Strings.Removing(if spec then spec.displayName else "?"), "info")
	Net.FireServer(Network.Names.BuildRemove, id)
end

local function updateRemoveHold()
	local startedAt = removeStartedAt
	local model = hoverModel
	if startedAt == nil or model == nil then
		removeProgress = 0
		return
	end
	if model:GetAttribute(BATTR.BuildingId) ~= removeTargetId then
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
	if not valid then
		local spec = Buildings.Specs[kind()]
		message(errorText(reason, if spec then spec.cost else nil), "error")
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.BuildPlace, kind(), current.p.X, current.p.Y, rot)
	publishIfChanged()
end

-- ===== API =====

-- Texte lisible d'un refus (ActionError ou code local), avec le prix pour "Funds".
function BuildController.ErrorText(code: string?, cost: number?): string
	return errorText(code, cost)
end

function BuildController.SelectKind(wanted: string)
	for index, candidate in Buildings.Order do
		if candidate == wanted then
			kindIndex = index
			publishIfChanged()
			return
		end
	end
end

function BuildController.SetPointerBlocker(predicate: (Vector2) -> boolean)
	pointerBlocker = predicate
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	if result.action ~= "BuildPlace" and result.action ~= "BuildRemove" then
		return
	end
	pendingUntil = 0
	local spec = ConstructionRules.GetSpec(result.kind)
	local name = if spec then spec.displayName else "?"
	if result.ok and result.action == "BuildPlace" then
		message(Strings.Placed(name, Format.Money(result.cost or 0)), "success")
	elseif result.ok then
		message(Strings.Removed(name, Format.Money(result.refund or 0)), "success")
	else
		message(errorText(result.error, result.cost), "error")
	end
	publishIfChanged()
end

-- Repli tactile (si InputBinding.UIButton est refusé) : le HUD appelle Trigger(nom) au clic d'un bouton.
-- Démolir au toucher : deux appuis sur le même bâtiment en moins de TAP_REMOVE_WINDOW s (confirmation).
function BuildController.Trigger(name: InputActions.ActionName)
	if name == "Remove" then
		local model = hoverModel
		local id = if model then model:GetAttribute(BATTR.BuildingId) else nil
		if model == nil or typeof(id) ~= "number" then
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
	onPressed("RotateLeft", function()
		rot = BuildGeometry.RotateStep(rot, -1)
		publishIfChanged()
	end)
	onPressed("RotateRight", function()
		rot = BuildGeometry.RotateStep(rot, 1)
		publishIfChanged()
	end)
	onPressed("SelectPrev", function()
		kindIndex = (kindIndex - 2) % #Buildings.Order + 1
		publishIfChanged()
	end)
	onPressed("SelectNext", function()
		kindIndex = kindIndex % #Buildings.Order + 1
		publishIfChanged()
	end)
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
		removeTargetId = model:GetAttribute(BATTR.BuildingId) :: number?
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
