--!strict
-- VillageController : petit train de chaque vallée (sans réseau) et effet « sortie de neige » des étapes du village, côté client, affichage seulement. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/VILLAGE.md v1.1 §3.2 (apparition), §6 (train). Règles pures : Utilities/VillageRules
-- (TrainDistance, TrainCars) ; aspect : Config/Village.Train ; positions : Config/ValleyTemplate.Village et Sculpt.
-- - Train : AUCUN trafic réseau. Pour chaque vallée, la phase vient de workspace:GetServerTimeNow() et du numéro de la
--   vallée (décalage Train.PhasePerValley) : tous les joueurs voient le même train au même endroit. Un passage toutes
--   les PeriodSeconds, de +X vers -X le long de la voie (Sculpt.RailFrom -> RailTo, hauteur : attribut
--   VillageRailLocalY de Valley_<i>/Village mesuré par le serveur, repli Sculpt.RailHeight). Arrêt de StopSeconds à la
--   gare si l'occupant de la vallée possède sa 1re étape (attribut joueur VillageState), freinage uniforme ; 2 voitures,
--   3 après l'étape CarsAfterPlate. Voiture masquée à HideBehindStuds derrière la façade d'un portail ; train entier
--   masqué au-delà de VisibleStuds de la caméra. Modèles de l'Art `MET_Assets.Village.MET_Village_Train_Loco` et
--   `MET_Village_Train_Car` s'ils existent tous les deux (pivot au haut du rail, attribut HalfLength, jeu 0 ; lot 3),
--   sinon locomotive et voitures grises sans collision ni requête.
-- - Apparition : une étape posée par VillageService (Model avec l'attribut VillageAppearAt récent, moins de
--   AppearWindowSeconds) monte de sa hauteur (« Rise ») ou descend de AppearDropStuds (« Drop ») en AppearSeconds, en
--   déplaçant LOCALEMENT sa copie ; mouvements réduits : aucun effet. Reconstruction (AppearAt = 0) : aucun effet.
-- - Contenu V1 (lot V1-2) : les étapes posées par V1Service dans Station/V1 ont le même effet d'apparition.
-- - N'ENVOIE RIEN au serveur et ne décide rien.
--
-- API publique (client) :
--   VillageController.GetTrainDebug(index): { [string]: any }?   -- position du train d'une vallée (MET_Debug client)
--   VillageController.TrainArrived : Signal<(index, origin, stationX, railY, vg)>  -- arrêt à la gare (lot 2)
--   VillageController.SetTrainHidden(index, hidden)   -- cinématiques du village (lot 3) : vrai train masqué
--   VillageController.BuildTrainCopy(cars): (Model, number)  -- copie locale pour VillageScene
--   VillageController.RailOf(valley): (railY?, railZ)
-- Lot 2 (§3.1, n° 2) : à l'achat de la 1re étape de la gare (attribut VillageState de l'occupant), le train de la
-- vallée fait une arrivée spéciale (il sort du tunnel tout de suite, arrêt 15 à 27 s plus tard selon le site), puis
-- reprend son horaire au passage suivant.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local ValleyTemplate = require(Shared:WaitForChild("Config"):WaitForChild("ValleyTemplate"))
local V1Look = require(Shared:WaitForChild("Config"):WaitForChild("V1Look"))
local Village = require(Shared:WaitForChild("Config"):WaitForChild("Village"))
local RiseRules = require(Shared:WaitForChild("Utilities"):WaitForChild("RiseRules"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local RiseSnow = require(script.Parent.Parent.World.RiseSnow)

local PATTR = ClientContract.PlayerAttributes
local VALLEY_ATTR = ClientContract.ValleyAttributes
local VATTR = ClientContract.VillageAttributes
local BATTR = ClientContract.BuildingAttributes
local TRAIN = Village.Train
local S = World.StudsPerMeter
local SCULPT = ValleyTemplate.Sculpt
local FACADE_X = math.max(math.abs(SCULPT.RailFrom.X), math.abs(SCULPT.RailTo.X)) * S -- plan de façade des portails
local RAIL_Z = SCULPT.RailFrom.Y * S
local FOLDER_NAME = "MET_VillageTrains"
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- -Z d'un véhicule tourné vers -X local (sens de la marche)
local MOTION: VillageRules.TrainMotion =
	{ speed = TRAIN.SpeedStuds, brake = TRAIN.BrakeStuds, stopSeconds = TRAIN.StopSeconds }

type Car = { model: Model, length: number, hidden: boolean, lift: number } -- lift : pivot au-dessus du haut du rail
type Train = {
	index: number,
	root: Model, -- conteneur (parent nil quand le train est loin ou dans le tunnel)
	cars: { Car }, -- [1] = locomotive, puis CarsBase + 1 voitures
	asset: boolean, -- modèles de l'Art (jeu 0) ou greybox (jeu TRAIN.Gap)
	carCount: number,
	-- Cache (M5, revue QA du 2026-12-08) : vallée, repère, rail et occupant trouvés par la recherche toutes les 2 s ;
	-- voitures, longueur, trajet et arrêt recalculés SEULEMENT quand l'attribut VillageState de l'occupant ou
	-- l'occupant change (`dirty`). Rien n'est décodé ni cherché à chaque image.
	model: Instance?,
	origin: CFrame?,
	railY: number?,
	owner: Player?,
	ownerConn: RBXScriptConnection?,
	dirty: boolean,
	count: number,
	length: number,
	startX: number,
	path: number,
	stopAt: number?,
	stationX: number, -- studs (repère de la vallée) : x du centre de la gare, 0 sans gare
	vg: number, -- dernier `vg` lu (refresh)
	vgKnown: boolean, -- M1 (revue QA) : un `vg` numérique a déjà été lu pour cet occupant
	watchForce: boolean, -- l'attribut de l'occupant vient de changer : comparer l'ancien et le nouveau `vg`
	pendingForce: boolean, -- 1re étape de la gare achetée à l'instant : arrivée spéciale à programmer
	forcedAt: number?, -- départ de l'arrivée spéciale (heure du serveur) ; nil : horaire normal
	suppress: boolean, -- après l'arrivée spéciale : caché jusqu'au début du prochain passage normal
	lastPhase: number,
	lastDistance: number,
	stopped: boolean,
}
-- `rise` : hauteur du modèle qui sort de la neige (RiseRules) ; nil : il descend (« Drop »).
type Appearing = { model: Model, target: CFrame, from: CFrame, rise: number?, startedAt: number }

local VillageController = {}

-- Arrêt du train à la gare (front montant) : (vallée, repère de la vallée, x de la gare en studs, hauteur du rail en
-- studs dans le repère, `vg` de l'occupant). Écouté par VillageLifeController (voyageurs). Côté client seul.
VillageController.TrainArrived = Signal.new() :: Signal.Signal<number, CFrame, number, number, number>

local folder: Folder? = nil
local trains: { [number]: Train } = {}
local hiddenTrains: { [number]: boolean } = {} -- vallées dont le vrai train est masqué (cinématique du village)
local appearing: { Appearing } = {}
local watched: { [Instance]: boolean } = {}

-- ===== Outils =====

local function valleyModel(index: number): Instance?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	return if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
end

local function valleyOrigin(model: Instance): CFrame?
	local attr = model:GetAttribute(VALLEY_ATTR.OriginCFrame)
	if typeof(attr) == "CFrame" then
		return attr
	end
	local part = model:FindFirstChild(World.OriginName)
	return if part and part:IsA("BasePart") then part.CFrame else nil
end

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function greyBlock(name: string, size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function findAsset(path: string): Model?
	local root = ReplicatedStorage:FindFirstChild("MET_Assets")
	local assets = if root then root:FindFirstChild("Village") else nil
	local name = string.match(path, "/([%w_]+)$")
	local asset = if assets and name then assets:FindFirstChild(name) else nil
	return if asset and asset:IsA("Model") then asset else nil
end

-- ===== Construction d'un train =====

-- Copie d'un véhicule de l'Art (sans collision ni requête) ; longueur = 2 × HalfLength (repli : boîte englobante).
local function artCar(asset: Model, name: string, parent: Instance): Car
	local copy = asset:Clone()
	copy.Name = name
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	local half = copy:GetAttribute("HalfLength")
	local length = if typeof(half) == "number" and half > 0 then 2 * half else copy:GetExtentsSize().Z
	copy.Parent = parent
	return { model = copy, length = length, hidden = false, lift = 0 }
end

local function greyCar(name: string, size: Vector3, color: Color3, parent: Instance): Car
	local model = Instance.new("Model")
	model.Name = name
	local body = greyBlock("Body", size, color, model)
	model.PrimaryPart = body
	model.Parent = parent
	return { model = model, length = size.Z, hidden = false, lift = size.Y / 2 }
end

-- Locomotive + `count` voitures sous `parent` : modèles de l'Art si les DEUX existent (jeu 0), sinon greybox.
local function makeCars(parent: Instance, count: number): ({ Car }, boolean)
	local cars: { Car } = {}
	local loco, car = findAsset(TRAIN.LocoAsset), findAsset(TRAIN.CarAsset)
	if loco and car then
		table.insert(cars, artCar(loco, "Loco", parent))
		for k = 1, count do
			table.insert(cars, artCar(car, `Car{k}`, parent))
		end
		return cars, true
	end
	table.insert(cars, greyCar("Loco", TRAIN.LocoSize, Color3.fromRGB(150, 40, 40), parent))
	for k = 1, count do
		table.insert(cars, greyCar(`Car{k}`, TRAIN.CarSize, Color3.fromRGB(110, 80, 60), parent))
	end
	return cars, false
end

local function buildTrain(index: number): Train
	local root = Instance.new("Model")
	root.Name = `Train_{index}`
	local cars, art = makeCars(root, TRAIN.CarsBase + 1)
	return {
		index = index,
		root = root,
		cars = cars,
		asset = art,
		carCount = #cars,
		model = nil,
		origin = nil,
		railY = nil,
		owner = nil,
		ownerConn = nil,
		dirty = true,
		count = 0,
		length = 0,
		startX = 0,
		path = 0,
		stopAt = nil,
		stationX = 0,
		vg = 0,
		vgKnown = false,
		watchForce = false,
		pendingForce = false,
		forcedAt = nil,
		suppress = false,
		lastPhase = 0,
		lastDistance = -1,
		stopped = false,
	}
end

local function setCarHidden(car: Car, hidden: boolean)
	if car.hidden == hidden then
		return
	end
	car.hidden = hidden
	for _, descendant in car.model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
end

local function gapOf(art: boolean): number
	return if art then 0 else TRAIN.Gap
end

-- Longueur du train (studs) avec `count` voitures derrière la locomotive.
local function trainLength(train: Train, count: number): number
	local gap = gapOf(train.asset)
	local total = train.cars[1].length
	for k = 2, math.min(1 + count, #train.cars) do
		total += gap + train.cars[k].length
	end
	return total
end

-- Occupant de la vallée (attribut OwnerUserId) : écoute de SON attribut VillageState, train à recalculer.
local function bindOwner(train: Train)
	local model = train.model
	local userId = if model then model:GetAttribute(VALLEY_ATTR.OwnerUserId) else nil
	local owner = if typeof(userId) == "number" and userId > 0 then Players:GetPlayerByUserId(userId) else nil
	if owner ~= train.owner then
		if train.ownerConn then
			train.ownerConn:Disconnect()
			train.ownerConn = nil
		end
		train.owner = owner
		if owner then
			train.ownerConn = owner:GetAttributeChangedSignal(PATTR.VillageState):Connect(function()
				train.watchForce = true
				train.dirty = true
			end)
		end
		train.watchForce = false -- nouvel occupant : pas d'arrivée spéciale
		train.vgKnown = false
	end
	train.dirty = true
end

-- Voitures, longueur, trajet et arrêt d'après le `vg` de l'occupant (0 sans occupant ou avant publication).
local function refresh(train: Train)
	train.dirty = false
	local owner = train.owner
	local raw = if owner then owner:GetAttribute(PATTR.VillageState) else nil
	local vg = if typeof(raw) == "number" then raw else 0
	-- M1 (revue QA) : la 1re valeur publiée (connexion, nil -> vg) n'est pas un achat : pas d'arrivée spéciale.
	if not train.vgKnown then
		train.watchForce = false
	end
	train.vgKnown = typeof(raw) == "number"
	local count = VillageRules.TrainCars(vg, TRAIN.CarsBase, TRAIN.CarsAfterPlate)
	local length = trainLength(train, count)
	-- Trajet : tête partie de +X (train entier caché derrière la façade est), jusqu'à -X (caché derrière l'ouest).
	local startX = FACADE_X + TRAIN.HideBehindStuds + length
	local stopAt: number? = nil
	local stationX = 0
	if VillageRules.HasId(vg, "Station1") then
		local sites = ValleyTemplate.Village.Buildings.Station.sites
		local site = sites[VillageRules.SiteOf(vg, "Station")] or sites[1]
		stationX = site.x * S
		-- Centre du train face au centre de la gare : la tête est à (x de la gare - longueur / 2).
		stopAt = startX - (stationX - length / 2)
		-- §3.1 (n° 2) : 1re étape de la gare achetée à l'instant -> le train arrive tout de suite (arrivée spéciale).
		if train.watchForce and not VillageRules.HasId(train.vg, "Station1") then
			train.pendingForce = true
		end
	end
	train.watchForce = false
	train.vg = vg
	train.stationX = stationX
	train.count = count
	train.length = length
	train.startX = startX
	train.path = 2 * startX
	train.stopAt = stopAt
end

-- ===== Mouvement (chaque image : aucune recherche, aucun décodage, aucune table créée) =====

local function updateTrain(train: Train, now: number, camera: Vector3?)
	local origin, railY = train.origin, train.railY
	if origin == nil or railY == nil then
		train.root.Parent = nil
		return
	end
	if train.dirty then
		refresh(train)
	end
	local count, length, startX, path = train.count, train.length, train.startX, train.path
	local stopAt = train.stopAt
	if train.pendingForce then
		train.pendingForce = false
		if stopAt then
			-- Arrivée spéciale : le train sort tout de suite du portail est (tête au plan de masquage), jamais de saut
			-- en pleine voie ; arrêt ≈ 15 s (gare B) à 27 s (gare A) plus tard (vitesse et freinage inchangés).
			train.forcedAt = now - length / TRAIN.SpeedStuds
			train.suppress = false
		end
	end
	local regular = (now + train.index * TRAIN.PhasePerValley) % TRAIN.PeriodSeconds
	local phase = regular
	local forcedAt = train.forcedAt
	if forcedAt then
		local t = now - forcedAt
		if t < VillageRules.TrainDuration(path, stopAt, MOTION) then
			phase = t
		else
			-- Fin de l'arrivée spéciale : caché jusqu'au début du prochain passage normal (jamais de saut visible).
			train.forcedAt = nil
			train.suppress = true
			train.lastPhase = regular
		end
	end
	if train.forcedAt == nil and train.suppress then
		if regular < train.lastPhase then
			train.suppress = false
		else
			train.lastPhase = regular
			train.root.Parent = nil
			return
		end
	end
	local distance, stopped = VillageRules.TrainDistance(phase, path, stopAt, MOTION)
	train.lastDistance = distance
	local hidden = hiddenTrains[train.index] == true
	-- C8 (CINEMATIQUES_VILLAGE) : `stopped` n'est vrai qu'avec un arrêt, donc avec la 1re étape de la gare ; jamais
	-- d'arrivée pendant que le vrai train est masqué (la cinématique montre sa copie et ses voyageurs).
	if stopped and not train.stopped and not hidden then
		VillageController.TrainArrived:Fire(train.index, origin, train.stationX, railY, train.vg)
	end
	train.stopped = stopped
	if hidden then
		train.root.Parent = nil
		return
	end
	local headX = startX - distance
	if distance >= path or headX > FACADE_X + TRAIN.HideBehindStuds then
		train.root.Parent = nil -- dans un tunnel
		return
	end
	local center = origin * CFrame.new(headX + length / 2, railY, RAIL_Z)
	if camera and (camera - center.Position).Magnitude > TRAIN.VisibleStuds then
		train.root.Parent = nil
		return
	end
	-- Le train regarde -X local (sens de la marche) ; chaque véhicule posé par son milieu, au haut du rail (+ lift).
	local x = headX
	local gap = gapOf(train.asset)
	local top = railY + Village.RailSize.Y
	for k, car in train.cars do
		local active = k <= 1 + count
		local mid = x + car.length / 2
		local hidden = not active or math.abs(mid) > FACADE_X + TRAIN.HideBehindStuds
		setCarHidden(car, hidden)
		if active then
			car.model:PivotTo(origin * CFrame.new(mid, top + car.lift, RAIL_Z) * FACING)
			x += car.length + gap
		end
	end
	train.root.Parent = folder
end

-- ===== Apparition des étapes (« sortie de neige ») =====

local function heightOf(model: Model): number
	local ok, size = pcall(function()
		return model:GetExtentsSize()
	end)
	return if ok then size.Y else 0
end

local function tryAppear(instance: Instance)
	if not instance:IsA("Model") then
		return
	end
	local at = instance:GetAttribute(VATTR.AppearAt) or instance:GetAttribute(BATTR.AppearAt)
	if typeof(at) ~= "number" or at <= 0 then
		return
	end
	local age = Workspace:GetServerTimeNow() - at
	if age < 0 or age > Village.AppearWindowSeconds or reducedMotion() then
		return
	end
	local target = instance:GetPivot()
	local rise = if instance:GetAttribute(VATTR.Appear) == "Drop" then nil else heightOf(instance)
	local offset = if rise then RiseRules.Offset(0, rise) else Village.AppearDropStuds
	local from = target + Vector3.new(0, offset, 0)
	if rise then
		-- Emprise mesurée à sa place, avant de l'enfouir ; sol = pivot (au sol par convention), sinon bas de la boîte.
		local box, size = instance:GetBoundingBox()
		local bottom = box.Position.Y - size.Y / 2
		local ground = math.clamp(target.Position.Y, bottom, box.Position.Y)
		RiseSnow.Play(box.Rotation + Vector3.new(box.Position.X, ground, box.Position.Z), size)
	end
	instance:PivotTo(from)
	table.insert(appearing, { model = instance, target = target, from = from, rise = rise, startedAt = os.clock() })
end

local function stepAppearing()
	for k = #appearing, 1, -1 do
		local entry = appearing[k]
		local elapsed = os.clock() - entry.startedAt
		local alpha = math.clamp(elapsed / Village.AppearSeconds, 0, 1)
		if entry.model.Parent == nil then
			table.remove(appearing, k)
		elseif entry.rise then
			entry.model:PivotTo(entry.target + Vector3.new(0, RiseRules.Offset(elapsed, entry.rise), 0))
			if elapsed >= RiseRules.Seconds then
				table.remove(appearing, k)
			end
		else
			local eased = 1 - (1 - alpha) * (1 - alpha) -- ralentit à l'arrivée
			entry.model:PivotTo(entry.from:Lerp(entry.target, eased))
			if alpha >= 1 then
				table.remove(appearing, k)
			end
		end
	end
end

-- Surveille les étapes ajoutées sous Valley_<i> (Station/Village/Plate_<id>), sans parcourir tout Workspace.
local function watchValley(model: Instance)
	if watched[model] then
		return
	end
	watched[model] = true
	model.DescendantAdded:Connect(function(instance: Instance)
		-- V1-2 : les étapes de la V1 (Station/V1, V1Service) ont les mêmes attributs et le même effet.
		local parent = instance.Parent
		if
			instance:IsA("Model")
			and parent
			and (
				parent.Name == Village.FolderName
				or parent.Name == V1Look.FolderName
				or instance:GetAttribute(BATTR.AppearAt) ~= nil -- bâtiment acheté (ConstructionService)
			)
		then
			tryAppear(instance)
		end
	end)
end

-- Recherche (toutes les 2 s) : vallée, repère, décor (hauteur du rail mesurée par le serveur), occupant.
local function attach(train: Train)
	local model = train.model
	if model == nil or model.Parent == nil then
		model = valleyModel(train.index)
		if model then
			train.model = model
			train.origin = nil
			watchValley(model)
			model:GetAttributeChangedSignal(VALLEY_ATTR.OwnerUserId):Connect(function()
				bindOwner(train)
			end)
			bindOwner(train)
		end
	end
	if model == nil then
		return
	end
	if train.origin == nil then
		train.origin = valleyOrigin(model)
	end
	if train.railY == nil then
		local decor = model:FindFirstChild(Village.FolderName)
		if decor then
			local rail = decor:GetAttribute(VATTR.RailLocalY)
			train.railY = if typeof(rail) == "number" then rail else SCULPT.RailHeight * S
		end
	end
end

-- ===== Cinématiques du village (VillageScene) =====

-- Masque (ou rend) LOCALEMENT le vrai train de la vallée `index` ; aucune arrivée n'est signalée pendant ce temps.
function VillageController.SetTrainHidden(index: number, hidden: boolean)
	hiddenTrains[index] = if hidden then true else nil
end

-- Copie locale du train (non rangée) : locomotive et `cars` voitures (2 ou 3), modèles de l'Art s'ils existent, sinon
-- greybox. Repère : tête (avant de la locomotive) à l'origine, sens de la marche -Z, haut du rail (bas des roues) à
-- y = 0 ; PivotTo(cadre) pose la tête au cadre. Renvoie (modèle, longueur en studs).
function VillageController.BuildTrainCopy(cars: number): (Model, number)
	local model = Instance.new("Model")
	model.Name = "VillageTrainCopy"
	local list, art = makeCars(model, math.max(0, cars))
	local gap = gapOf(art)
	local z = 0
	for _, car in list do
		car.model:PivotTo(CFrame.new(0, car.lift, z + car.length / 2))
		z += car.length + gap
	end
	model.WorldPivot = CFrame.identity
	return model, z - gap
end

-- Bas des rails (studs, repère de la vallée ; haut = + Village.RailSize.Y) et z de la voie (studs) ; nil si le décor
-- n'est pas encore là.
function VillageController.RailOf(valley: Instance): (number?, number)
	local decor = valley:FindFirstChild(Village.FolderName)
	local rail = if decor then decor:GetAttribute(VATTR.RailLocalY) else nil
	return if typeof(rail) == "number" then rail else nil, RAIL_Z
end

-- ===== Debug =====

function VillageController.GetTrainDebug(index: number): { [string]: any }?
	local train = trains[index]
	if train == nil then
		return nil
	end
	return {
		distance = math.round(train.lastDistance),
		stopped = train.stopped,
		visible = train.root.Parent ~= nil,
		asset = train.asset,
	}
end

-- ===== Init / Start =====

function VillageController.Init() end

function VillageController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	for index = 1, World.ValleyCount do
		trains[index] = buildTrain(index)
	end
	-- Vallées (la carte peut arriver après le client avec le streaming) : contrôle léger toutes les 2 s.
	task.spawn(function()
		while true do
			for _, train in trains do
				attach(train)
			end
			task.wait(2)
		end
	end)
	-- L'occupant peut arriver après l'attribut de la vallée (ou partir) : occupants relus.
	local function rebindAll()
		for _, train in trains do
			bindOwner(train)
		end
	end
	Players.PlayerAdded:Connect(rebindAll)
	Players.PlayerRemoving:Connect(function()
		task.defer(rebindAll)
	end)
	RunService.Heartbeat:Connect(function()
		local now = Workspace:GetServerTimeNow()
		local camera = Workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else nil
		for _, train in trains do
			updateTrain(train, now, eye)
		end
		if #appearing > 0 then
			stepAppearing()
		end
	end)
end

return VillageController
