--!strict
-- HandsOnOpeningStation : décor LOCAL du plan large de l'ouverture (la station de Marcel finie, pleine de skieurs) : pose les modèles de Config/HandsOnOpeningStation pendant le noir, fait glisser les skieurs, cache la ruine et les vestiges, puis retire tout avant le plan sur Marcel. Propriétaire : lead-luau-developer.
--
-- PROVISOIRE : le plan sera refait après la refonte de la vallée ; ce module et sa Config se remplacent sans toucher à
-- la scène (HandsOnOpeningScene n'appelle que Build, Update et Destroy).
-- - Tout est posé sur CE client (Workspace.MET_CinematicProps) : pièces ancrées, sans collision, rayon ni contact ;
--   ombre portée sur les grands volumes seulement ; lumières, scripts, sons et pièces invisibles des modèles retirés.
-- - Construit pendant le noir, quelques objets par image (StepItems) ; au plus MaxInstances instances.
-- - Un modèle absent, ou une erreur sur un objet : il est sauté, le plan continue.
--
-- API :
--   HandsOnOpeningStation.Build(ctx, rigs): Decor        -- yield ; rigs = skieurs R15 de la scène (prêtés)
--   HandsOnOpeningStation.Update(decor, clock)           -- à chaque image du plan large
--   HandsOnOpeningStation.Destroy(decor)                 -- retire tout, rend ce qui était caché (sans effet 2 fois)

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingModels = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildingModels"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnOpeningRules"))
local StationConfig = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnOpeningStation"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))
local Props = require(script.Parent:WaitForChild("Props"))
local SequencePlayer = require(script.Parent:WaitForChild("SequencePlayer"))

type SceneContext = SequencePlayer.SceneContext

type Figure = { model: Model, hanger: { Part }? }

export type Decor = {
	ctx: SceneContext,
	folder: Folder,
	rigs: { R15Rig.Rig },
	rigsShown: boolean,
	skiers: { Figure },
	riders: { Figure },
	lift: { Vector3 }?, -- appuis du câble, d'aval en amont (nil : pas de remontée)
	liftPath: { Vector2 },
	hidden: { [Instance]: any },
	nextHide: number,
	instances: number,
	destroyed: boolean,
}

local CFG = StationConfig
local CABLE_WIDTH = 0.25
local HIDE_EVERY = 0.5 -- s : la ruine peut arriver (chargement) pendant le plan

local HandsOnOpeningStation = {}

-- ===== Pose =====

local function drawn(model: Model): number
	return #model:GetDescendants() + 1
end

-- Copie d'un modèle de l'Art, réduite à ce qui se voit ; nil s'il manque.
local function copyOf(path: string, shadow: boolean): Model?
	local asset = BuildingModels.FindAsset(path)
	if asset == nil then
		return nil
	end
	local clone = asset:Clone()
	local model: Model
	if clone:IsA("Model") then
		model = clone
	else
		model = Instance.new("Model")
		clone.Parent = model
		model.PrimaryPart = clone :: BasePart
	end
	-- Le pivot peut être porté par une pièce invisible (« _Anchor ») que l'on retire : il est gardé sur le Model.
	local pivot = model:GetPivot()
	for _, name in { "Colliders", "Markers" } do
		local extra = model:FindFirstChild(name, true)
		if extra then
			extra:Destroy()
		end
	end
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			if child.Transparency >= 1 or string.sub(child.Name, -7) == "_Anchor" then
				child:Destroy()
			else
				child.Anchored = true
				child.CanCollide = false
				child.CanQuery = false
				child.CanTouch = false
				child.CastShadow = shadow
			end
		elseif
			child:IsA("LuaSourceContainer")
			or child:IsA("Light")
			or child:IsA("Sound")
			or child:IsA("Attachment")
			or child:IsA("JointInstance")
			or child:IsA("Constraint")
			or child:IsA("ParticleEmitter")
			or child:IsA("ProximityPrompt")
		then
			child:Destroy()
		end
	end
	if model.PrimaryPart == nil or model.PrimaryPart.Parent == nil then
		model.PrimaryPart = nil
		model.WorldPivot = pivot
	end
	return model
end

local function plainPart(name: string, size: Vector3, cframe: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Metal
	part.Color = color
	part.Size = size
	part.CFrame = cframe
	part.Parent = parent
	return part
end

-- Un vrai objet de la station du joueur est-il déjà à moins de `meters` de (x, z) ? (scène rejouée en Studio)
local function occupied(ctx: SceneContext, x: number, z: number, meters: number): boolean
	local station = ctx.world.station
	local s = ctx.world.studsPerMeter -- les attributs X, Z des bâtiments sont en studs
	if station == nil then
		return false
	end
	local attributes = ClientContract.BuildingAttributes
	for _, child in station:GetChildren() do
		local cx, cz = child:GetAttribute(attributes.X), child:GetAttribute(attributes.Z)
		if typeof(cx) == "number" and typeof(cz) == "number" then
			if (Vector2.new(cx, cz) - Vector2.new(x, z) * s).Magnitude < meters * s then
				return true
			end
		end
	end
	return false
end

local function heading(ctx: SceneContext, direction: Vector2): Vector3
	local world = ctx.world.origin:VectorToWorldSpace(Vector3.new(direction.X, 0, direction.Y))
	local flat = Vector3.new(world.X, 0, world.Z)
	return if flat.Magnitude > 1e-4 then flat.Unit else -Vector3.zAxis
end

-- ===== Monde caché (ruine, vestiges), rendu tel quel =====

local function hideOne(decor: Decor, item: Instance)
	if item:IsA("BasePart") or item:IsA("Decal") then
		if decor.hidden[item] == nil then
			decor.hidden[item] = (item :: any).LocalTransparencyModifier
		end
		(item :: any).LocalTransparencyModifier = 1
	elseif
		item:IsA("Light")
		or item:IsA("ParticleEmitter")
		or item:IsA("Beam")
		or item:IsA("BillboardGui")
		or item:IsA("SurfaceGui")
	then
		if decor.hidden[item] == nil then
			decor.hidden[item] = (item :: any).Enabled
		end
		(item :: any).Enabled = false
	end
end

local function hideOld(decor: Decor)
	local valley = decor.ctx.world.valley
	for _, name in CFG.HideNames do
		local root = valley:FindFirstChild(name, true) or Workspace:FindFirstChild(name)
		if root then
			hideOne(decor, root)
			for _, item in root:GetDescendants() do
				hideOne(decor, item)
			end
		end
	end
end

local function restoreOld(decor: Decor)
	for item, value in decor.hidden do
		pcall(function()
			if item:IsA("BasePart") or item:IsA("Decal") then
				(item :: any).LocalTransparencyModifier = value
			else
				(item :: any).Enabled = value
			end
		end)
	end
	table.clear(decor.hidden)
end

-- ===== Skieurs =====

-- Câble côté montée au-dessus d'un point de la ligne (part 0..1 de sa longueur).
local function cableAt(supports: { Vector3 }, share: number): Vector3
	local scaled = math.clamp(share, 0, 1) * (#supports - 1)
	local index = math.min(math.floor(scaled), #supports - 2)
	return supports[index + 1]:Lerp(supports[index + 2], scaled - index)
end

local function moveFigures(decor: Decor, clock: number)
	local ctx = decor.ctx
	local function ground(group: Rules.FigureGroup, index: number, count: number): CFrame
		local point, direction = Rules.Figure(group, index, count, clock)
		local position = ctx.toWorld(point.X, point.Y)
		return CFrame.lookAt(position, position + heading(ctx, direction))
	end
	local slope = CFG.Slope
	for index, figure in decor.skiers do
		figure.model:PivotTo(ground(slope, index, #decor.skiers))
	end
	local supports = decor.lift
	if supports then
		local riders = CFG.Riders
		local length = math.max(Rules.PathLength(decor.liftPath), 1)
		for index, figure in decor.riders do
			local share = if #decor.riders > 1 then (index - 1) / (#decor.riders - 1) else 0
			local distance = (riders.from + (riders.to - riders.from) * share + riders.speed * clock) % length
			local point, direction = Rules.PathAt(decor.liftPath, distance)
			local along = heading(ctx, direction)
			local side = along:Cross(Vector3.yAxis) * CFG.Lift.cableSide
			local feet = ctx.toWorld(point.X, point.Y) + side
			figure.model:PivotTo(CFrame.lookAt(feet, feet + along))
			local hanger = figure.hanger
			if hanger then
				local bar = feet - along * 0.8 + Vector3.yAxis * CFG.Lift.barHeight
				local cable = cableAt(supports, distance / length) + side
				local middle = (bar + cable) / 2
				hanger[1].Size = Vector3.new(0.15, 0.15, math.max((cable - bar).Magnitude, 0.2))
				hanger[1].CFrame = CFrame.lookAt(middle, cable)
				hanger[2].CFrame = CFrame.lookAt(bar, bar + along)
			end
		end
	end
	local show = not decor.rigsShown
	decor.rigsShown = true
	for index, rig in decor.rigs do
		if show then
			rig.holder.Parent = decor.folder
			R15Rig.Play(rig, "Ski", 1)
		end
		R15Rig.Place(rig, ground(CFG.Front, index, #decor.rigs), true)
	end
end

-- ===== Construction =====

local function preload()
	local assets: { Instance } = {}
	local seen: { [string]: boolean } = {}
	local function want(path: string)
		local asset = if seen[path] then nil else BuildingModels.FindAsset(path)
		seen[path] = true
		if asset then
			table.insert(assets, asset)
		end
	end
	for _, list in { CFG.Buildings, CFG.Dressing } do
		for _, entry in list do
			want(entry.model)
		end
	end
	for _, path in { CFG.Lift.pylon, CFG.Lift.stationBottom, CFG.Lift.stationTop } do
		want(path)
	end
	for _, list in { CFG.Riders.models, CFG.Slope.models } do
		for _, path in list do
			want(path)
		end
	end
	local finished = false
	task.spawn(function()
		local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, assets)
		if not ok then
			warn(`[HandsOn] ouverture : modèles de la station non préchargés : {err}`)
		end
		finished = true
	end)
	return function(): boolean
		return finished
	end
end

function HandsOnOpeningStation.Build(ctx: SceneContext, rigs: { R15Rig.Rig }): Decor
	local folder = Instance.new("Folder")
	folder.Name = "HandsOnStation"
	folder.Parent = Props.Folder()
	local bottom, top = NewStartLayout.LiftLine()
	local decor: Decor = {
		ctx = ctx,
		folder = folder,
		rigs = rigs,
		rigsShown = false,
		skiers = {},
		riders = {},
		lift = nil,
		liftPath = { bottom or CFG.Lift.bottom, top or CFG.Lift.top },
		hidden = {},
		nextHide = 0,
		instances = 1,
		destroyed = false,
	}
	local startedAt = os.clock()
	local loaded = preload()
	local missing: { [string]: boolean } = {}
	local skipped = 0
	local steps = 0
	local function breathe()
		steps += 1
		if steps % CFG.StepItems == 0 then
			task.wait()
		end
	end
	-- Copie comptée et rangée dans le dossier ; nil : modèle absent, ou plafond atteint.
	local function add(path: string, shadow: boolean): Model?
		local ok, made = pcall(copyOf, path, shadow)
		if not ok or made == nil then
			missing[path] = true
			return nil
		end
		local model = made :: Model
		local size = drawn(model)
		if decor.instances + size > CFG.MaxInstances then
			skipped += 1
			model:Destroy()
			return nil
		end
		decor.instances += size
		model.Parent = folder
		breathe()
		return model
	end
	local rotation = ctx.world.origin.Rotation
	local function place(list: { StationConfig.Item })
		for _, entry in list do
			local near = entry.skipNear
			if near == nil or not occupied(ctx, entry.x, entry.z, near) then
				local model = add(entry.model, entry.shadow == true)
				if model then
					local turn = CFrame.Angles(0, math.rad(15 * entry.rot), 0)
					model:PivotTo(CFrame.new(ctx.toWorld(entry.x, entry.z)) * rotation * turn)
				end
			end
		end
	end

	place(CFG.Buildings)

	-- Remontée : gares, pylônes, deux câbles droits d'un appui à l'autre.
	local lift = CFG.Lift
	local from, to = decor.liftPath[1], decor.liftPath[2]
	local up = heading(ctx, to - from)
	local right = up:Cross(Vector3.yAxis)
	local supports: { Vector3 } = {}
	for index = 0, lift.pylons + 1 do
		local p = from:Lerp(to, index / (lift.pylons + 1))
		local ground = ctx.toWorld(p.X, p.Y)
		local isStation = index == 0 or index == lift.pylons + 1
		local path = if index == 0 then lift.stationBottom elseif isStation then lift.stationTop else lift.pylon
		local model = add(path, true)
		if model then
			model:PivotTo(CFrame.lookAt(ground, ground + up))
		end
		table.insert(
			supports,
			ground + Vector3.yAxis * (if isStation then lift.stationCableHeight else lift.cableHeight)
		)
	end
	for index = 2, #supports do
		for _, side in { -1, 1 } do
			local a = supports[index - 1] + right * (side * lift.cableSide)
			local b = supports[index] + right * (side * lift.cableSide)
			local size = Vector3.new(CABLE_WIDTH, CABLE_WIDTH, (b - a).Magnitude)
			plainPart("Cable", size, CFrame.lookAt((a + b) / 2, b), lift.cableColor, folder)
			decor.instances += 1
		end
	end
	decor.lift = supports

	for index = 1, CFG.Slope.count do
		local model = add(CFG.Slope.models[(index - 1) % #CFG.Slope.models + 1], false)
		if model then
			table.insert(decor.skiers, { model = model, hanger = nil })
		end
	end
	for index = 1, CFG.Riders.count do
		local model = add(CFG.Riders.models[(index - 1) % #CFG.Riders.models + 1], false)
		if model then
			local hanger = {
				plainPart("Stem", Vector3.new(0.15, 0.15, 6), CFrame.identity, lift.cableColor, folder),
				plainPart("Bar", Vector3.new(1.8, 0.3, 0.3), CFrame.identity, lift.barColor, folder),
			}
			decor.instances += #hanger
			table.insert(decor.riders, { model = model, hanger = hanger })
		end
	end

	place(CFG.Dressing)

	local deadline = startedAt + CFG.PreloadSeconds
	while not loaded() and os.clock() < deadline do
		task.wait(0.05)
	end
	moveFigures(decor, 0) -- la ruine et les vestiges ne sont cachés qu'à la 1re image (Update) : rien à rendre en cas d'échec
	local absent: { string } = {}
	for path in missing do
		table.insert(absent, path)
	end
	table.sort(absent)
	print(
		string.format(
			"[HandsOn] ouverture : station vivante posée en %.1f s, %d instances (plafond %d, %d objets laissés), %d skieurs, %d sur la remontée, absents : %s",
			os.clock() - startedAt,
			decor.instances,
			CFG.MaxInstances,
			skipped,
			#decor.skiers + #rigs,
			#decor.riders,
			if #absent > 0 then table.concat(absent, ", ") else "aucun"
		)
	)
	return decor
end

function HandsOnOpeningStation.Update(decor: Decor, clock: number)
	if decor.destroyed then
		return
	end
	local now = os.clock()
	if now >= decor.nextHide then
		decor.nextHide = now + HIDE_EVERY
		hideOld(decor)
	end
	moveFigures(decor, clock)
end

function HandsOnOpeningStation.Destroy(decor: Decor)
	if decor.destroyed then
		return
	end
	decor.destroyed = true
	for _, rig in decor.rigs do
		rig.holder.Parent = nil -- prêtés par la scène : elle les reprend pour le plan sur Marcel
	end
	restoreOld(decor)
	decor.folder:Destroy()
end

return HandsOnOpeningStation
