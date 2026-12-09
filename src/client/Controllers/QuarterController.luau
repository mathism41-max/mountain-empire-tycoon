--!strict
-- QuarterController : maisons des quartiers de renommée (DEC-098 §9 bis, point 6.6), posées par CHAQUE client dans chaque vallée d'après les attributs du serveur (QuarterTier, QuarterModel), en version proche ou lointaine selon la distance de la caméra (bascule vers 60 m), avec la sortie de la neige en 3 s. Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Affichage LOCAL seulement (aucune Remote, rien d'envoyé) : le serveur décide quels quartiers sont ouverts
--   (Services/QuarterService). Aucun attribut (ou 0) : aucune maison.
-- - Modèles : ReplicatedStorage.MET_Assets.Village.Quarters (QuarterRules.AssetName). Version proche absente : la
--   lointaine est montrée ; les deux absentes : rien, un seul avertissement par modèle.
-- - Une seule version par maison dans le monde à la fois (l'autre est gardée hors du monde) : au plus 40 maisons par
--   vallée ; les maisons lointaines (environ 10 instances chacune) remplacent les proches au-delà de 60 m (+/- 5 m).
-- - Hauteur : rayon sur le Terrain sous chaque maison ; terrain pas encore chargé (streaming) : nouvel essai toutes
--   les secondes, la maison n'apparaît qu'une fois posée au sol.
-- - Sortie de la neige : seulement pour un quartier ouvert PENDANT la session (attribut qui monte) ; au chargement et
--   avec « Réduire les mouvements », les maisons sont debout tout de suite.
--
-- API publique :
--   QuarterController.GetDebugState(): { [string]: any }   -- maisons par vallée, versions, en attente de sol

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local QuarterRules = require(Utilities:WaitForChild("QuarterRules"))
local StationModelsConfig = require(Config:WaitForChild("StationModels"))
local World = require(Config:WaitForChild("World"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))

local VATTR = ClientContract.ValleyAttributes
local FOLDER_NAME = "MET_LocalQuarters"
local LOD_SECONDS = 0.25
local GROUND_RETRY_SECONDS = 1
local RISE_DEPTH = 24 -- studs sous le sol au départ (hauteur d'une maison : 20)
local RAY_HEIGHT = 600

type House = QuarterRules.House
type Placed = {
	house: House,
	valley: number,
	base: CFrame?, -- nil : sol pas encore trouvé
	near: Model?,
	far: Model?,
	isFar: boolean,
	shown: Model?,
	riseAt: number?, -- os.clock() de départ (sortie de la neige)
	riseFor: number,
}
type ValleyState = { model: Model, tier: number, plan: number, houses: { [string]: Placed }, seen: boolean }

local QuarterController = {}

local valleys: { [number]: ValleyState } = {}
local warned: { [string]: boolean } = {}
local folder: Folder? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Workspace.Terrain }

local function localFolder(): Folder
	local current = folder
	if current and current.Parent == Workspace then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

local function template(name: string?): Model?
	if name == nil then
		return nil
	end
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local village = if root then root:FindFirstChild("Village") else nil
	local quarters = if village then village:FindFirstChild("Quarters") else nil
	local found = if quarters then quarters:FindFirstChild(name) else nil
	return if found and found:IsA("Model") then found else nil
end

local function cloneOf(variant: string, far: boolean): Model?
	local source = template(QuarterRules.AssetName(variant, far))
	if source == nil then
		return nil
	end
	local model = source:Clone()
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanTouch = false
			if far then
				descendant.CanCollide = false -- loin : jamais touchée
			end
		end
	end
	return model
end

local function warnOnce(variant: string)
	if warned[variant] then
		return
	end
	warned[variant] = true
	warn(
		`[Quarter] modèles absents pour {variant} : MET_Assets.Village.Quarters.{QuarterRules.AssetName(variant, false)}`
			.. " et _Far (aucune maison posée ; avertissement unique)"
	)
end

local function reducedMotion(): boolean
	local ok, value = pcall(CinematicController.IsReducedMotion)
	return ok and value == true
end

local function originOf(model: Model): CFrame?
	local attr = model:GetAttribute(VATTR.OriginCFrame)
	if typeof(attr) == "CFrame" then
		return attr
	end
	local part = model:FindFirstChild(World.OriginName)
	return if part and part:IsA("BasePart") then part.CFrame else nil
end

local function findBase(state: ValleyState, house: House): CFrame?
	local origin = originOf(state.model)
	if origin == nil then
		return nil
	end
	local flat = BuildGeometry.ToWorldFlat(origin, Vector2.new(house.x, house.z))
	local hit = Workspace:Raycast(
		Vector3.new(flat.X, origin.Y + RAY_HEIGHT, flat.Z),
		Vector3.new(0, -2 * RAY_HEIGHT, 0),
		rayParams
	)
	if hit == nil then
		return nil
	end
	return BuildGeometry.ObjectCFrame(origin, Vector2.new(house.x, house.z), house.rot, hit.Position.Y)
end

local function riseOffset(placed: Placed, now: number): number
	local start = placed.riseAt
	if start == nil then
		return 0
	end
	local t = (now - start) / placed.riseFor
	if t >= 1 then
		placed.riseAt = nil
		return 0
	end
	if t <= 0 then
		return -RISE_DEPTH
	end
	local eased = 1 - (1 - t) ^ 3
	return -RISE_DEPTH * (1 - eased)
end

-- Montre la version voulue (proche / lointaine), crée les clones à la demande.
local function show(placed: Placed, wantFar: boolean, now: number)
	local base = placed.base
	if base == nil then
		return
	end
	local target: Model? = nil
	if wantFar then
		placed.far = placed.far or cloneOf(placed.house.variant, true)
		target = placed.far or placed.near or cloneOf(placed.house.variant, false)
		if target and target ~= placed.far then
			placed.near = target
		end
	else
		placed.near = placed.near or cloneOf(placed.house.variant, false)
		target = placed.near or placed.far or cloneOf(placed.house.variant, true)
		if target and target ~= placed.near then
			placed.far = target
		end
	end
	if target == nil then
		warnOnce(placed.house.variant)
		return
	end
	placed.isFar = wantFar
	if placed.shown ~= target then
		if placed.shown then
			placed.shown.Parent = nil
		end
		target:PivotTo(base * CFrame.new(0, riseOffset(placed, now), 0))
		target.Parent = localFolder()
		placed.shown = target
	end
end

local function destroyPlaced(placed: Placed)
	for _, model in { placed.near, placed.far } do
		if model then
			model:Destroy()
		end
	end
	placed.near, placed.far, placed.shown = nil, nil, nil
end

local function cameraPosition(): Vector3?
	local camera = Workspace.CurrentCamera
	return if camera then camera.CFrame.Position else nil
end

-- Attributs de la vallée -> maisons voulues ; `animate` : les nouvelles sortent de la neige.
local function refreshValley(index: number, state: ValleyState)
	local tierAttr = state.model:GetAttribute(VATTR.QuarterTier)
	local planAttr = state.model:GetAttribute(VATTR.QuarterModel)
	local tier = if typeof(tierAttr) == "number" then tierAttr else 0
	local plan = if typeof(planAttr) == "number" then planAttr else 1
	local animate = state.seen and plan == state.plan and tier > state.tier and not reducedMotion()
	-- Attribut absent (vallée libre, ou pas encore reçu) : la prochaine valeur est un CHARGEMENT (maisons debout).
	state.seen = tierAttr ~= nil
	state.tier, state.plan = tier, plan
	local spec = StationModelsConfig.ByOrder[plan] or StationModelsConfig.ByOrder[1]
	local wanted: { [string]: House } = {}
	local fresh: { [number]: { House } } = {}
	for _, house in QuarterRules.Houses(spec, tier) do
		wanted[house.key] = house
		if state.houses[house.key] == nil then
			local list = fresh[house.tier] or {}
			table.insert(list, house)
			fresh[house.tier] = list
		end
	end
	for key, placed in state.houses do
		if wanted[key] == nil then
			destroyPlaced(placed)
			state.houses[key] = nil
		end
	end
	local now = os.clock()
	local camera = cameraPosition()
	for _, list in fresh do
		for position, house in list do
			local placed: Placed = {
				house = house,
				valley = index,
				base = nil,
				near = nil,
				far = nil,
				isFar = true,
				shown = nil,
				riseAt = nil,
				riseFor = 0,
			}
			if animate then
				local delay, duration = QuarterRules.Rise(position, #list)
				placed.riseAt, placed.riseFor = now + delay, duration
			end
			placed.base = findBase(state, house)
			state.houses[house.key] = placed
			if placed.base and camera then
				show(placed, QuarterRules.WantFar((placed.base.Position - camera).Magnitude, true), now)
			end
		end
	end
end

local function watchValley(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local index = model:GetAttribute(VATTR.ValleyIndex)
	if typeof(index) ~= "number" then
		index = tonumber(string.match(model.Name, "(%d+)$"))
	end
	if typeof(index) ~= "number" or valleys[index] ~= nil then
		return
	end
	local state: ValleyState = { model = model, tier = 0, plan = 1, houses = {}, seen = false }
	valleys[index] = state
	local function changed()
		local ok, err = pcall(refreshValley, index, state)
		if not ok then
			warn(`[Quarter] vallée {index} : {err}`)
		end
	end
	model:GetAttributeChangedSignal(VATTR.QuarterTier):Connect(changed)
	model:GetAttributeChangedSignal(VATTR.QuarterModel):Connect(changed)
	changed()
end

-- Bascule proche / lointaine, sol en attente, sortie de la neige.
local lodAt, groundAt = 0, 0
local function step()
	local now = os.clock()
	local camera = cameraPosition()
	local checkLod = now >= lodAt
	local checkGround = now >= groundAt
	if checkLod then
		lodAt = now + LOD_SECONDS
	end
	if checkGround then
		groundAt = now + GROUND_RETRY_SECONDS
	end
	for _, state in valleys do
		for _, placed in state.houses do
			if placed.base == nil then
				if checkGround then
					placed.base = findBase(state, placed.house)
					if placed.base and camera then
						show(placed, QuarterRules.WantFar((placed.base.Position - camera).Magnitude, true), now)
					end
				end
				continue
			end
			local base = placed.base :: CFrame
			if checkLod and camera then
				show(placed, QuarterRules.WantFar((base.Position - camera).Magnitude, placed.isFar), now)
			end
			if placed.riseAt ~= nil and placed.shown then
				placed.shown:PivotTo(base * CFrame.new(0, riseOffset(placed, now), 0))
			end
		end
	end
end

function QuarterController.GetDebugState(): { [string]: any }
	local out: { [string]: any } = {}
	for index, state in valleys do
		local near, far, waiting = 0, 0, 0
		for _, placed in state.houses do
			if placed.base == nil then
				waiting += 1
			elseif placed.shown and placed.shown == placed.far then
				far += 1
			elseif placed.shown then
				near += 1
			end
		end
		out[`Valley_{index}`] = { tier = state.tier, plan = state.plan, near = near, far = far, noGround = waiting }
	end
	return out
end

function QuarterController.Init() end

function QuarterController.Start()
	task.spawn(function()
		local map = Workspace:WaitForChild(World.MapName, 60)
		local container = if map then map:WaitForChild(World.ValleysFolderName, 30) else nil
		if container == nil then
			warn("[Quarter] MET_Map.Valleys introuvable : aucun quartier affiché")
			return
		end
		for _, child in container:GetChildren() do
			watchValley(child)
		end
		container.ChildAdded:Connect(watchValley)
	end)
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn(`[Quarter] {err}`)
		end
	end)
end

return QuarterController
