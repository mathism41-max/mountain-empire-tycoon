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
-- - Audit C-06 (2026-12-11, docs/reports/perf-chargement-fable-2026-12-11.md) : plus aucun clone posé hors de la boucle
--   par image ; les clones sont faits au plus Streaming.Appear.BudgetMs ms par image (BudgetMsTouch sur téléphone,
--   StreamingRules.SliceContinue : au moins un par image), les maisons restantes attendent l'image suivante. Apparition
--   et bascule proche / lointaine en fondu court (LocalTransparencyModifier, Streaming.Appear.FadeSeconds ; 0,15 s avec
--   « Réduire les mouvements », sans aucun mouvement) ; au plus MaxFading maisons en fondu à la fois, les autres
--   s'affichent directement. Une maison qui sort de la neige n'a pas de fondu (elle monte déjà du sol).
--
-- API publique :
--   QuarterController.GetDebugState(): { [string]: any }   -- maisons par vallée, versions, en attente de sol

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")

local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local QuarterRules = require(Utilities:WaitForChild("QuarterRules"))
local StationModelsConfig = require(Config:WaitForChild("StationModels"))
local StreamingRules = require(Utilities:WaitForChild("StreamingRules"))
local World = require(Config:WaitForChild("World"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local Streaming = require(Config:WaitForChild("Streaming"))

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
	fadeIn: Model?, -- audit C-06 : version qui apparaît en fondu
	fadeOut: Model?, -- version qui disparaît en fondu (retirée du monde à la fin)
	fadeAt: number?, -- os.clock() de départ du fondu
	fadeFor: number,
	noModel: boolean, -- aucun modèle du kit : plus essayée qu'aux contrôles LOD (pas à chaque image)
}
type ValleyState = { model: Model, tier: number, plan: number, houses: { [string]: Placed }, seen: boolean }

local QuarterController = {}

local valleys: { [number]: ValleyState } = {}
local warned: { [string]: boolean } = {}
local folder: Folder? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { Workspace.Terrain }
-- Audit C-06 : budget de clonage de l'image en cours (remis à zéro au début de chaque step) et fondus en cours.
local frameStart = 0
local clonesThisFrame = 0
local budgetMs = 2
local fading = 0
local fadeParts: { [Model]: { Instance } } = setmetatable({}, { __mode = "k" }) :: any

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

-- Clone budgété : (modèle, différé). Modèle absent du kit : (nil, false), sans rien dépenser.
local function cloneBudgeted(variant: string, far: boolean): (Model?, boolean)
	if template(QuarterRules.AssetName(variant, far)) == nil then
		return nil, false
	end
	if not StreamingRules.SliceContinue(clonesThisFrame, (os.clock() - frameStart) * 1000, budgetMs) then
		return nil, true
	end
	clonesThisFrame += 1
	return cloneOf(variant, far), false
end

-- Pièces et décalques d'un modèle (fondu par LocalTransparencyModifier : l'aspect du modèle n'est jamais écrit).
local function partsOf(model: Model): { Instance }
	local list = fadeParts[model]
	if list == nil then
		local found: { Instance } = {}
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") or descendant:IsA("Decal") then
				table.insert(found, descendant)
			end
		end
		fadeParts[model] = found
		list = found
	end
	return list :: { Instance }
end

local function setModifier(model: Model?, value: number)
	if model == nil then
		return
	end
	for _, item in partsOf(model) do
		(item :: any).LocalTransparencyModifier = value
	end
end

-- Fin (ou arrêt) d'un fondu : version entrante pleinement visible, version sortante retirée du monde.
local function endFade(placed: Placed)
	if placed.fadeAt == nil then
		return
	end
	setModifier(placed.fadeIn, 0)
	local out = placed.fadeOut
	if out and out ~= placed.shown then
		out.Parent = nil
		setModifier(out, 0)
	end
	placed.fadeIn, placed.fadeOut, placed.fadeAt = nil, nil, nil
	fading = math.max(fading - 1, 0)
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

-- Montre la version voulue (proche / lointaine), crée les clones à la demande, dans le budget de l'image (audit
-- C-06 : budget dépassé = rien ne change, nouvel essai à l'image suivante).
local function show(placed: Placed, wantFar: boolean, now: number)
	local base = placed.base
	if base == nil then
		return
	end
	local variant = placed.house.variant
	local target: Model? = nil
	if wantFar then
		if placed.far == nil then
			local made, deferred = cloneBudgeted(variant, true)
			if deferred then
				return
			end
			placed.far = made
		end
		target = placed.far or placed.near
		if target == nil then
			local made, deferred = cloneBudgeted(variant, false)
			if deferred then
				return
			end
			placed.near = made
			target = made
		end
	else
		if placed.near == nil then
			local made, deferred = cloneBudgeted(variant, false)
			if deferred then
				return
			end
			placed.near = made
		end
		target = placed.near or placed.far
		if target == nil then
			local made, deferred = cloneBudgeted(variant, true)
			if deferred then
				return
			end
			placed.far = made
			target = made
		end
	end
	if target == nil then
		placed.noModel = true
		warnOnce(variant)
		return
	end
	placed.noModel = false
	placed.isFar = wantFar
	if placed.shown ~= target then
		endFade(placed) -- bascule pendant un fondu : le fondu précédent est fini d'un coup
		local previous = placed.shown
		target:PivotTo(base * CFrame.new(0, riseOffset(placed, now), 0))
		local duration = StreamingRules.FadeSeconds(reducedMotion())
		if placed.riseAt == nil and duration > 0 and fading < Streaming.Appear.MaxFading then
			setModifier(target, 1)
			target.Parent = localFolder()
			placed.fadeIn, placed.fadeOut, placed.fadeAt, placed.fadeFor = target, previous, now, duration
			fading += 1
		else
			target.Parent = localFolder()
			if previous then
				previous.Parent = nil
			end
		end
		placed.shown = target
	end
end

-- Fondu en cours : entrante de 1 à 0, sortante de 0 à 1 (fondu croisé), puis fin.
local function stepFade(placed: Placed, now: number)
	local startedAt = placed.fadeAt
	if startedAt == nil then
		return
	end
	local alpha = StreamingRules.FadeIn(now - startedAt, placed.fadeFor)
	if alpha <= 0 then
		endFade(placed)
		return
	end
	setModifier(placed.fadeIn, alpha)
	setModifier(placed.fadeOut, 1 - alpha)
end

local function destroyPlaced(placed: Placed)
	endFade(placed)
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
				fadeIn = nil,
				fadeOut = nil,
				fadeAt = nil,
				fadeFor = 0,
				noModel = false,
			}
			if animate then
				local delay, duration = QuarterRules.Rise(position, #list)
				placed.riseAt, placed.riseFor = now + delay, duration
			end
			placed.base = findBase(state, house)
			state.houses[house.key] = placed
			-- Audit C-06 : la maison est montrée par step, dans le budget de clonage de l'image.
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
	frameStart, clonesThisFrame = now, 0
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
				end
				if placed.base == nil then
					continue
				end
			end
			local base = placed.base :: CFrame
			-- Pas encore montrée (nouvelle, sol trouvé, ou clone remis à plus tard) : essai à chaque image ; sinon
			-- bascule proche / lointaine toutes les LOD_SECONDS.
			if camera and ((placed.shown == nil and not placed.noModel) or checkLod) then
				local hysteresis = if placed.shown == nil then true else placed.isFar
				show(placed, QuarterRules.WantFar((base.Position - camera).Magnitude, hysteresis), now)
			end
			stepFade(placed, now)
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
	budgetMs = StreamingRules.BudgetMs(
		StreamingRules.IsTouchOnly(
			UserInputService.TouchEnabled,
			UserInputService.KeyboardEnabled,
			UserInputService.GamepadEnabled
		)
	)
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
