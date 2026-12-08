--!strict
-- VillageLifeController : effets vivants du village de montagne (enseignes, fenêtres chaudes, fumée, volets, lampadaires, guirlandes du sapin, voyageurs du train), côté client, affichage seulement. Propriétaire : lead-luau-developer.
--
-- Spec : docs/design/VILLAGE.md v1.1 §3.1 (dernière colonne), §6 (train), §9 (repères de l'Art), §10 (budgets).
-- Réglages : Config/Village.Life. AUCUN trafic réseau en plus : tout vient des modèles posés par VillageService
-- (Valley_<i>/Station/Village/Plate_<id>, attributs VillagePlate et VillageAppearAt), des maisons endormies
-- (Valley_<i>/Village/Houses/House_<k>, attribut VillageAwake) et du signal VillageController.TrainArrived.
-- - Achat récent (VillageAppearAt de moins de AppearWindowSeconds) : l'effet se joue dans les ShowSeconds (10 s) :
--   enseigne après la « sortie de neige », volets puis fenêtres chaudes à +1 s, fumée à +2 s, lampadaires allumés un
--   par un (LampStepSeconds) en descendant la rue, guirlande du sapin de bas en haut (Garland.Seconds). Sinon
--   (reconstruction, arrivée en streaming) ou « Mouvements réduits » : tout est allumé d'un coup.
-- - Repères de l'Art (§9) : `Sign` (BasePart : SurfaceGui posé dessus, face avant), `Smoke_*`, `Lights_*`,
--   `Garland*`, `ShuttersClosed` / `ShuttersOpen`. Sans eux (greybox, VillagePlaceholder) : panneau en haut de la
--   façade (-Z du repère de l'étape), bande lumineuse sur la façade, fumée au-dessus du toit, ampoules en spirale.
-- - Budgets PAR VALLÉE (§10) : au plus MaxLights PointLight (sans ombre, portée LightRange) et MaxEmitters émetteurs
--   (SmokeRate particules/s) créés ici ; au-delà, l'effet garde sa lueur (néon) sans lumière ni fumée. Lumières
--   coupées au-delà de LightsCutStuds de la caméra, fumée au-delà de ParticlesCutStuds (contrôle toutes les secondes).
-- - Voyageurs : à l'arrêt du train (front montant), si la caméra est à moins de Travellers.CutStuds de la gare,
--   min(Max, Base + étapes de la gare) silhouettes (2 pièces, ni collision ni requête) sortent de la gare, rejoignent
--   la Grand-Rue et la montent jusqu'à la porte, puis disparaissent ; jamais plus de Max par vallée à la fois.
-- - Cinématiques du village : point d'accroche PlayMilestone("Open" à VillageOpened, "Complete" à 25/25), qui ne
--   fait rien pour l'instant (scénarios à écrire par le narrative-designer).
-- - N'ENVOIE RIEN au serveur et ne décide rien ; les pièces créées ici sont locales (préfixe « Life_ »).
--
-- API publique (client) :
--   VillageLifeController.PlayMilestone(kind: "Open" | "Complete")   -- accroche des cinématiques (vide)
--   VillageLifeController.GetDebug(): { [string]: any }               -- budgets utilisés, voyageurs (MET_Debug)

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))
local ValleyTemplate = require(Shared:WaitForChild("Config"):WaitForChild("ValleyTemplate"))
local Village = require(Shared:WaitForChild("Config"):WaitForChild("Village"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local VillageController = require(script.Parent:WaitForChild("VillageController"))

local VATTR = ClientContract.VillageAttributes
local LIFE = Village.Life
local GARLAND = LIFE.Garland
local TRAVEL = LIFE.Travellers
local S = World.StudsPerMeter
local LAMP_COUNT = #ValleyTemplate.Village.Lamps
local PREFIX = "Life_" -- pièces locales créées ici (ignorées dans les mesures)
local FOLDER_NAME = "MET_VillageLife"
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local OFF_COLOR = Color3.fromRGB(60, 55, 50) -- ampoule éteinte (avant l'allumage)
local SKIN = Color3.fromRGB(225, 190, 160)

export type Milestone = "Open" | "Complete"

type Budget = { lights: number, emitters: number }
type Effect = { inst: Light | ParticleEmitter, budget: Budget, light: boolean, on: boolean }
type Walker = {
	model: Model,
	points: { Vector3 }, -- monde
	marks: { number }, -- distance cumulée à chaque point
	total: number,
	startedAt: number, -- os.clock()
	segment: number,
}

local VillageLifeController = {}

local budgets: { [Instance]: Budget } = {}
local effects: { Effect } = {}
local walkers: { [number]: { Walker } } = {}
local done: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local watched: { [Instance]: boolean } = {}
local paths: { [string]: { Vector3 } } = {} -- chemin des voyageurs (repère de la vallée), par vallée et gare
local folder: Folder? = nil
local eye: Vector3? = nil
local calm = false -- « Mouvements réduits » (relu chaque seconde)
local lastMilestone: Milestone? = nil

-- ===== Outils =====

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

local function valleyModel(index: number): Instance?
	local map = Workspace:FindFirstChild(World.MapName)
	local container = if map then map:FindFirstChild(World.ValleysFolderName) else nil
	return if container then container:FindFirstChild(World.ValleyPrefix .. index) else nil
end

local function budgetOf(valley: Instance): Budget
	local budget = budgets[valley]
	if budget == nil then
		budget = { lights = 0, emitters = 0 }
		budgets[valley] = budget
	end
	return budget
end

local function isMine(instance: Instance): boolean
	return string.sub(instance.Name, 1, #PREFIX) == PREFIX
end

local function startsWith(name: string, prefix: string): boolean
	return string.sub(name, 1, #prefix) == prefix
end

-- Repères de l'Art dont le nom commence par `prefix` (pièces locales exclues).
local function anchors(model: Instance, prefix: string): { Instance }
	local list = {}
	for _, descendant in model:GetDescendants() do
		if startsWith(descendant.Name, prefix) and not isMine(descendant) then
			table.insert(list, descendant)
		end
	end
	return list
end

local function worldPosition(instance: Instance): Vector3?
	if instance:IsA("BasePart") then
		return instance.Position
	elseif instance:IsA("Attachment") then
		return instance.WorldPosition
	end
	return nil
end

-- Boîte englobante (min, max) des pièces de `model` dans le repère `pivot` (pièces locales exclues).
local function localBounds(model: Instance, pivot: CFrame): (Vector3?, Vector3?)
	local low: Vector3? = nil
	local high: Vector3? = nil
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			local cf = pivot:ToObjectSpace(part.CFrame)
			local h = part.Size / 2
			local x, y, z = cf.XVector, cf.YVector, cf.ZVector
			local extent = Vector3.new(
				math.abs(x.X) * h.X + math.abs(y.X) * h.Y + math.abs(z.X) * h.Z,
				math.abs(x.Y) * h.X + math.abs(y.Y) * h.Y + math.abs(z.Y) * h.Z,
				math.abs(x.Z) * h.X + math.abs(y.Z) * h.Y + math.abs(z.Z) * h.Z
			)
			local a, b = cf.Position - extent, cf.Position + extent
			low = if low then low:Min(a) else a
			high = if high then high:Max(b) else b
		end
	end
	return low, high
end

local function largestPart(model: Instance): BasePart?
	local best: BasePart? = nil
	local volume = -1
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			local v = part.Size.X * part.Size.Y * part.Size.Z
			if v > volume then
				best, volume = part, v
			end
		end
	end
	return best
end

local function localPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	neon: boolean,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = PREFIX .. name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Color = color
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Attachment local posé au point monde `at`, sur la plus grande pièce du modèle (support des lumières et fumées).
local function attachAt(model: Instance, at: Vector3, name: string): Attachment?
	local part = largestPart(model)
	if part == nil then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = PREFIX .. name
	attachment.Parent = part
	attachment.WorldCFrame = CFrame.new(at)
	return attachment
end

-- Support d'un effet : le repère lui-même (BasePart ou Attachment), sinon nil.
local function holder(anchor: Instance): Instance?
	return if anchor:IsA("BasePart") or anchor:IsA("Attachment") then anchor else nil
end

-- ===== Lumières et fumées (budgets §10, coupure à distance) =====

local function apply(effect: Effect)
	local parent = effect.inst.Parent
	local at = if parent then worldPosition(parent) else nil
	local cut = if effect.light then LIFE.LightsCutStuds else LIFE.ParticlesCutStuds
	local near = false
	if eye and at then
		near = (eye - at).Magnitude <= cut
	end
	effect.inst.Enabled = effect.on and near
end

local function addLight(valley: Instance, parent: Instance, on: boolean): Effect?
	local budget = budgetOf(valley)
	if budget.lights >= LIFE.MaxLights then
		return nil
	end
	budget.lights += 1
	local light = Instance.new("PointLight")
	light.Name = PREFIX .. "Light"
	light.Color = LIFE.WarmColor
	light.Range = LIFE.LightRange
	light.Brightness = LIFE.LightBrightness
	light.Shadows = false
	light.Enabled = false
	light.Parent = parent
	local effect: Effect = { inst = light, budget = budget, light = true, on = on }
	table.insert(effects, effect)
	apply(effect)
	return effect
end

local function addSmoke(valley: Instance, parent: Instance, on: boolean): Effect?
	local budget = budgetOf(valley)
	if budget.emitters >= LIFE.MaxEmitters then
		return nil
	end
	budget.emitters += 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = PREFIX .. "Smoke"
	emitter.Texture = SMOKE_TEXTURE
	emitter.Rate = LIFE.SmokeRate
	emitter.Lifetime = NumberRange.new(4, 6)
	emitter.Speed = NumberRange.new(2, 3)
	emitter.SpreadAngle = Vector2.new(8, 8)
	emitter.Acceleration = Vector3.new(0.6, 0.2, 0)
	emitter.RotSpeed = NumberRange.new(-10, 10)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Color = ColorSequence.new(Color3.fromRGB(225, 225, 228))
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	emitter.LightEmission = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
	emitter.Parent = parent
	local effect: Effect = { inst = emitter, budget = budget, light = false, on = on }
	table.insert(effects, effect)
	apply(effect)
	return effect
end

local function setOn(effect: Effect?, on: boolean)
	if effect then
		effect.on = on
		apply(effect)
	end
end

-- Contrôle d'une seconde : effets détruits retirés (budget rendu), coupure à distance, voyageurs loin masqués.
local function cullTick()
	local camera = Workspace.CurrentCamera
	eye = if camera then camera.CFrame.Position else nil
	calm = reducedMotion()
	for k = #effects, 1, -1 do
		local effect = effects[k]
		if not effect.inst:IsDescendantOf(Workspace) then
			if effect.light then
				effect.budget.lights -= 1
			else
				effect.budget.emitters -= 1
			end
			table.remove(effects, k)
		else
			apply(effect)
		end
	end
end

-- ===== Volets (repères ShuttersClosed / ShuttersOpen de l'Art) =====

local function showBranch(root: Instance, visible: boolean)
	local modifier = if visible then 0 else 1
	if root:IsA("BasePart") then
		root.LocalTransparencyModifier = modifier
	end
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.LocalTransparencyModifier = modifier
		end
	end
end

local function setShutters(model: Instance, open: boolean)
	for _, closed in anchors(model, "ShuttersClosed") do
		showBranch(closed, not open)
	end
	for _, opened in anchors(model, "ShuttersOpen") do
		showBranch(opened, open)
	end
end

-- ===== Enseigne (§3.1 : SurfaceGui sur le repère `Sign`, sinon panneau greybox en haut de la façade) =====

local function signGui(part: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Name = PREFIX .. "SignGui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.MaxDistance = LIFE.ParticlesCutStuds
	gui.Adornee = part
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = LIFE.SignTextColor
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0.06, 0)
	padding.PaddingRight = UDim.new(0.06, 0)
	padding.PaddingTop = UDim.new(0.12, 0)
	padding.PaddingBottom = UDim.new(0.12, 0)
	padding.Parent = label
	label.Parent = gui
	gui.Parent = part
end

local function setupSign(model: Model, text: string)
	for _, anchor in anchors(model, "Sign") do
		if anchor.Name == "Sign" and anchor:IsA("BasePart") then
			signGui(anchor, text)
			return
		end
	end
	local pivot = model:GetPivot()
	local low, high = localBounds(model, pivot)
	if low == nil or high == nil then
		return
	end
	local size = LIFE.SignSize
	local height = high.Y - low.Y
	local cx = (low.X + high.X) / 2
	local y = if height < 6 then low.Y + 4 else low.Y + height * 0.72
	local z = low.Z - 0.2
	local board = localPart(
		"Sign",
		Vector3.new(math.min(size.X, high.X - low.X), size.Y, 0.3),
		pivot * CFrame.new(cx, y, z),
		LIFE.SignBackColor,
		false,
		model
	)
	if height < 6 then
		-- Terrain plat (patinoire) : panneau sur un poteau.
		localPart(
			"SignPost",
			Vector3.new(0.5, y - low.Y, 0.5),
			pivot * CFrame.new(cx, (low.Y + y) / 2, z + 0.4),
			LIFE.SignBackColor,
			false,
			model
		)
	end
	signGui(board, text)
end

-- ===== Fenêtres chaudes et fumée =====

local function setupWarm(model: Model, valley: Instance)
	local lights = anchors(model, "Lights_")
	if #lights > 0 then
		for _, anchor in lights do
			local parent = holder(anchor)
			if parent then
				addLight(valley, parent, true)
			end
		end
		return
	end
	-- Repli : façade (-Z) de la plus grande pièce ; bande lumineuse en greybox seulement.
	local pivot = model:GetPivot()
	local best: Instance? = nil
	local bestLow: Vector3?, bestHigh: Vector3?, volume = nil, nil, -1
	for _, child in model:GetChildren() do
		if child:IsA("Model") and not isMine(child) then
			local low, high = localBounds(child, pivot)
			if low and high then
				local d = high - low
				if d.X * d.Y * d.Z > volume then
					best, bestLow, bestHigh, volume = child, low, high, d.X * d.Y * d.Z
				end
			end
		end
	end
	if best == nil or bestLow == nil or bestHigh == nil then
		return
	end
	local height = bestHigh.Y - bestLow.Y
	local at = pivot * CFrame.new((bestLow.X + bestHigh.X) / 2, bestLow.Y + height * 0.35, bestLow.Z - 0.15)
	if model:GetAttribute(VATTR.Placeholder) == true and height >= 4 then
		local strip = localPart(
			"Windows",
			Vector3.new((bestHigh.X - bestLow.X) * 0.6, math.min(3, height * 0.2), 0.2),
			at,
			LIFE.WarmColor,
			true,
			model
		)
		addLight(valley, strip, true)
		return
	end
	local attachment = attachAt(model, (at * CFrame.new(0, 0, -1.5)).Position, "Warm")
	if attachment then
		addLight(valley, attachment, true)
	end
end

local function setupSmoke(model: Instance, valley: Instance): { Effect }
	local list: { Effect } = {}
	local marks = anchors(model, "Smoke_")
	for _, anchor in marks do
		local parent = holder(anchor)
		local effect = if parent then addSmoke(valley, parent, true) else nil
		if effect then
			table.insert(list, effect)
		end
	end
	if #marks > 0 then
		return list
	end
	local pivot = model:GetPivot()
	local low, high = localBounds(model, pivot)
	if low == nil or high == nil then
		return list
	end
	-- Repli : au-dessus du toit, vers l'arrière (une cheminée en greybox).
	local top = pivot
		* Vector3.new(
			(low.X + high.X) / 2 + (high.X - low.X) * 0.2,
			high.Y + 0.5,
			(low.Z + high.Z) / 2 + (high.Z - low.Z) * 0.2
		)
	local attachment = attachAt(model, top, "Smoke")
	local effect = if attachment then addSmoke(valley, attachment, true) else nil
	if effect then
		table.insert(list, effect)
	end
	return list
end

-- ===== Lampadaires (allumés un par un en descendant la rue) =====

type Bulb = { part: BasePart, color: Color3, material: Enum.Material }
type Lamp = { k: number, bulbs: { Bulb }, light: Effect? }

local function lampIndex(name: string): number?
	local digits = string.match(name, "^Lamp(%d+)$")
	return if digits then tonumber(digits) else nil
end

local function bulbsOf(lamp: Instance): { Bulb }
	local list: { Bulb } = {}
	for _, part in lamp:GetDescendants() do
		if part:IsA("BasePart") and not isMine(part) then
			if part.Material == Enum.Material.Neon or startsWith(part.Name, "Lights_") then
				table.insert(list, { part = part, color = part.Color, material = part.Material })
			end
		end
	end
	return list
end

local function setBulbs(bulbs: { Bulb }, on: boolean)
	for _, bulb in bulbs do
		if bulb.part.Parent then
			bulb.part.Color = if on then bulb.color else OFF_COLOR
			bulb.part.Material = if on then bulb.material else Enum.Material.SmoothPlastic
		end
	end
end

local function setupLamps(model: Model, valley: Instance, fresh: boolean, delay: number)
	local lamps: { Lamp } = {}
	for _, child in model:GetChildren() do
		local k = lampIndex(child.Name)
		if k then
			local bulbs = bulbsOf(child)
			if fresh then
				setBulbs(bulbs, false)
			end
			local light: Effect? = nil
			if k % LIFE.LampLightEvery == 0 then
				local lightAnchor = anchors(child, "Lights_")[1]
				local parent = if lightAnchor then holder(lightAnchor) elseif bulbs[1] then bulbs[1].part else nil
				if parent then
					light = addLight(valley, parent, not fresh)
				end
			end
			table.insert(lamps, { k = k, bulbs = bulbs, light = light })
		end
	end
	if not fresh then
		return
	end
	table.sort(lamps, function(a: Lamp, b: Lamp): boolean
		return a.k < b.k
	end)
	for _, lamp in lamps do
		task.delay(delay + (lamp.k - 1) * LIFE.LampStepSeconds, function()
			setBulbs(lamp.bulbs, true)
			setOn(lamp.light, true)
		end)
	end
end

-- ===== Grand sapin (guirlande de bas en haut, étoile) =====

local function setupTree(model: Model, valley: Instance, fresh: boolean, delay: number)
	local garland: { BasePart } = {}
	for _, anchor in anchors(model, "Garland") do
		if anchor:IsA("BasePart") then
			table.insert(garland, anchor)
		end
	end
	local pivot = model:GetPivot()
	local low, high = localBounds(model, pivot)
	if low == nil or high == nil then
		return
	end
	local star: BasePart? = nil
	if #garland == 0 then
		-- Repli : ampoules en spirale (autour de la boîte en greybox, sur un cône pour un modèle de l'Art).
		local placeholder = model:GetAttribute(VATTR.Placeholder) == true
		local half = math.min(high.X - low.X, high.Z - low.Z) / 2
		local cx, cz = (low.X + high.X) / 2, (low.Z + high.Z) / 2
		local bottom = low.Y + (high.Y - low.Y) * 0.2
		local span = high.Y - bottom
		for b = 1, GARLAND.Bulbs do
			local t = (b - 0.5) / GARLAND.Bulbs
			local radius = if placeholder then half * math.sqrt(2) + 0.4 else half * (1 - t * 0.85) + 0.3
			local angle = t * GARLAND.Turns * 2 * math.pi
			local at = pivot
				* CFrame.new(cx + math.cos(angle) * radius, bottom + t * span, cz + math.sin(angle) * radius)
			local color = GARLAND.Colors[(b - 1) % #GARLAND.Colors + 1]
			local bulb = localPart(`Bulb{b}`, Vector3.one * GARLAND.BulbSize, at, color, true, model)
			bulb.Shape = Enum.PartType.Ball
			table.insert(garland, bulb)
		end
		local top =
			localPart("Star", Vector3.one * 1.8, pivot * CFrame.new(cx, high.Y + 1, cz), GARLAND.StarColor, true, model)
		top.Shape = Enum.PartType.Ball
		star = top
	end
	local glowParent: BasePart? = star or garland[#garland] or largestPart(model)
	local glow = if glowParent then addLight(valley, glowParent, not fresh) else nil
	if not fresh then
		return
	end
	table.sort(garland, function(a: BasePart, b: BasePart): boolean
		return a.Position.Y < b.Position.Y
	end)
	for _, bulb in garland do
		bulb.LocalTransparencyModifier = 1
	end
	if star then
		star.LocalTransparencyModifier = 1
	end
	local step = GARLAND.Seconds / math.max(1, #garland)
	for k, bulb in garland do
		task.delay(delay + (k - 1) * step, function()
			bulb.LocalTransparencyModifier = 0
		end)
	end
	task.delay(delay + GARLAND.Seconds, function()
		if star then
			star.LocalTransparencyModifier = 0
		end
		setOn(glow, true)
	end)
end

-- ===== Étapes du joueur =====

local function setupPlate(model: Model, valley: Instance)
	if done[model] then
		return
	end
	done[model] = true
	local id = model:GetAttribute(VATTR.Plate)
	if typeof(id) ~= "string" then
		return
	end
	local appearAt = model:GetAttribute(VATTR.AppearAt)
	local age = if typeof(appearAt) == "number" and appearAt > 0
		then Workspace:GetServerTimeNow() - appearAt
		else math.huge
	local fresh = age >= 0 and age <= Village.AppearWindowSeconds and not reducedMotion()
	-- Effet joué après la « sortie de neige » (le modèle est à sa place) ; sinon tout de suite.
	local base = if fresh then Village.AppearSeconds + 0.2 else 0.1
	local function later(seconds: number, callback: () -> ())
		task.delay(base + (if fresh then seconds else 0), function()
			if model.Parent then
				callback()
			end
		end)
	end
	if id == "StreetLights" then
		setupLamps(model, valley, fresh, base)
		return
	end
	if id == "XmasTree" then
		if fresh then
			for _, anchor in anchors(model, "Garland") do
				if anchor:IsA("BasePart") then
					anchor.LocalTransparencyModifier = 1 -- éteinte jusqu'à l'allumage
				end
			end
		end
		later(0, function()
			setupTree(model, valley, fresh, 0)
		end)
		return
	end
	if fresh then
		setShutters(model, false)
	end
	local sign = LIFE.Signs[id]
	if sign then
		later(0, function()
			setupSign(model, sign)
		end)
	end
	later(1, function()
		setShutters(model, true)
		if LIFE.Warm[id] then
			setupWarm(model, valley)
		end
	end)
	if LIFE.Smoke[id] then
		later(2, function()
			setupSmoke(model, valley)
		end)
	end
end

-- ===== Maisons endormies (volets, fumée quand elles se réveillent) =====

local function watchHouse(model: Model, valley: Instance)
	if done[model] then
		return
	end
	done[model] = true
	local smoke: { Effect } = {}
	local function update()
		local awake = model:GetAttribute(VATTR.Awake) == true
		setShutters(model, awake)
		if awake and #smoke == 0 then
			smoke = setupSmoke(model, valley)
		elseif not awake and #smoke > 0 then
			for _, effect in smoke do
				effect.inst:Destroy() -- budget rendu au prochain contrôle
			end
			smoke = {}
		end
	end
	model:GetAttributeChangedSignal(VATTR.Awake):Connect(update)
	task.defer(update)
end

local function consider(instance: Instance, valley: Instance)
	if not instance:IsA("Model") then
		return
	end
	local parent = instance.Parent
	if parent == nil then
		return
	end
	if parent.Name == Village.FolderName and startsWith(instance.Name, "Plate_") then
		setupPlate(instance, valley)
	elseif parent.Name == "Houses" and parent.Parent and parent.Parent.Name == Village.FolderName then
		watchHouse(instance, valley)
	end
end

-- Étapes et maisons sous Valley_<i> (DescendantAdded de la vallée seulement, jamais tout Workspace).
local function watchValley(valley: Instance)
	if watched[valley] then
		return
	end
	watched[valley] = true
	valley.DescendantAdded:Connect(function(instance: Instance)
		consider(instance, valley)
	end)
	for _, instance in valley:GetDescendants() do
		consider(instance, valley)
	end
end

-- ===== Voyageurs du train (§6) =====

local function groundY(origin: CFrame, x: number, z: number, fallback: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { Workspace.Terrain }
	local from = origin:PointToWorldSpace(Vector3.new(x, fallback + 200, z))
	local hit = Workspace:Raycast(from, origin:VectorToWorldSpace(Vector3.new(0, -400, 0)), params)
	return if hit then origin:PointToObjectSpace(hit.Position).Y else fallback
end

-- Chemin (repère de la vallée) : sortie de la gare -> Grand-Rue -> porte ; hauteurs mesurées une fois par gare.
local function pathFor(index: number, origin: CFrame, stationX: number, railY: number): { Vector3 }
	local key = `{index}:{math.round(stationX)}`
	local cached = paths[key]
	if cached then
		return cached
	end
	-- Étapes (studs) : sortie de la gare -> Grand-Rue -> contournement de la fontaine (est) -> porte.
	local doorZ, gateZ = TRAVEL.DoorMeters * S, TRAVEL.GateMeters * S
	local plazaZ = ValleyTemplate.Village.PlazaCenter.Y * S
	local detour, span = TRAVEL.PlazaDetourMeters * S, TRAVEL.PlazaDetourSpanMeters * S
	local waypoints = {
		Vector2.new(stationX, doorZ),
		Vector2.new(0, doorZ),
		Vector2.new(0, plazaZ - span),
		Vector2.new(detour, plazaZ - span / 2),
		Vector2.new(detour, plazaZ + span / 2),
		Vector2.new(0, plazaZ + span),
		Vector2.new(0, gateZ),
	}
	local points: { Vector3 } = {}
	local last = railY
	local function add(p: Vector2)
		last = groundY(origin, p.X, p.Y, last)
		table.insert(points, Vector3.new(p.X, last, p.Y))
	end
	add(waypoints[1])
	for w = 2, #waypoints do
		local a, b = waypoints[w - 1], waypoints[w]
		local steps = math.max(1, math.ceil((b - a).Magnitude / TRAVEL.SampleStuds))
		for k = 1, steps do
			add(a:Lerp(b, k / steps))
		end
	end
	paths[key] = points
	return points
end

local function buildWalker(color: Color3): Model
	local model = Instance.new("Model")
	model.Name = PREFIX .. "Traveller"
	local body = localPart("Body", Vector3.new(1.8, 3.2, 1.1), CFrame.new(0, 1.6, 0), color, false, model)
	body.CastShadow = true
	local head = localPart("Head", Vector3.one * 1.3, CFrame.new(0, 3.85, 0), SKIN, false, model)
	head.Shape = Enum.PartType.Ball
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()
	return model
end

local function onTrainArrived(index: number, origin: CFrame, stationX: number, railY: number, vg: number)
	local camera = Workspace.CurrentCamera
	local door = origin:PointToWorldSpace(Vector3.new(stationX, railY, TRAVEL.DoorMeters * S))
	if camera == nil or (camera.CFrame.Position - door).Magnitude > TRAVEL.CutStuds then
		return
	end
	local list = walkers[index] or {}
	walkers[index] = list
	local count = math.min(TRAVEL.Max - #list, TRAVEL.Base + VillageRules.StepsOwned(vg, "Station"))
	if count <= 0 then
		return
	end
	local path = pathFor(index, origin, stationX, railY)
	local lanes = { -2.5, 2.5, -1, 1 }
	for k = 1, count do
		local lane = lanes[(#list + k - 1) % #lanes + 1]
		local points: { Vector3 } = {}
		local marks: { number } = {}
		local total = 0
		for p, at in path do
			local world = origin:PointToWorldSpace(at + Vector3.new(lane, 0, lane * 0.5))
			if p > 1 then
				total += (world - points[p - 1]).Magnitude
			end
			points[p] = world
			marks[p] = total
		end
		local color = TRAVEL.Colors[(k - 1) % #TRAVEL.Colors + 1]
		table.insert(list, {
			model = buildWalker(color),
			points = points,
			marks = marks,
			total = total,
			startedAt = os.clock() + (k - 1) * TRAVEL.SpawnGapSeconds,
			segment = 1,
		})
	end
end

local function stepWalkers(now: number, calm: boolean)
	local camera = Workspace.CurrentCamera
	local view = if camera then camera.CFrame.Position else nil
	for _, list in walkers do
		for k = #list, 1, -1 do
			local walker = list[k]
			local d = (now - walker.startedAt) * TRAVEL.SpeedStuds
			if d >= walker.total then
				walker.model:Destroy()
				table.remove(list, k)
			elseif d < 0 then
				walker.model.Parent = nil
			else
				local s = walker.segment
				while s < #walker.points - 1 and walker.marks[s + 1] < d do
					s += 1
				end
				walker.segment = s
				local a, b = walker.points[s], walker.points[s + 1]
				local span = walker.marks[s + 1] - walker.marks[s]
				local alpha = if span > 0 then (d - walker.marks[s]) / span else 1
				local at = a:Lerp(b, alpha)
				local bob = if calm then 0 else math.abs(math.sin(now * 8)) * 0.15
				local ahead = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local frame = if ahead.Magnitude > 0.01 then CFrame.lookAt(at, at + ahead) else CFrame.new(at)
				walker.model:PivotTo(frame + Vector3.new(0, bob, 0))
				local near = view ~= nil and (view - at).Magnitude <= TRAVEL.CutStuds
				walker.model.Parent = if near then folder else nil
			end
		end
	end
end

-- ===== Cinématiques (accroche) =====

-- Point d'accroche des cinématiques du village : "Open" (VillageOpened), "Complete" (25/25). Ne fait rien pour
-- l'instant : les scénarios seront écrits par le narrative-designer (VILLAGE.md §7), puis joués ici.
function VillageLifeController.PlayMilestone(kind: Milestone)
	lastMilestone = kind
end

-- ===== Debug =====

function VillageLifeController.GetDebug(): { [string]: any }
	local lights, emitters, travellers = 0, 0, 0
	for _, budget in budgets do
		lights += budget.lights
		emitters += budget.emitters
	end
	for _, list in walkers do
		travellers += #list
	end
	return {
		lights = lights,
		emitters = emitters,
		travellers = travellers,
		lamps = LAMP_COUNT,
		milestone = lastMilestone,
	}
end

-- ===== Init / Start =====

function VillageLifeController.Init() end

function VillageLifeController.Start()
	local container = Instance.new("Folder")
	container.Name = FOLDER_NAME
	container.Parent = Workspace
	folder = container
	VillageController.TrainArrived:Connect(function(index: number, origin: CFrame, x: number, y: number, vg: number)
		local ok, err = pcall(onTrainArrived, index, origin, x, y, vg)
		if not ok then
			warn(`[VillageLife] Voyageurs non créés : {err}`)
		end
	end)
	local okEvent, errEvent = pcall(Net.OnClientEvent, Network.Names.ProgressEvent, function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		local event = payload :: any
		if event.kind == "VillageOpened" then
			VillageLifeController.PlayMilestone("Open")
		elseif event.kind == "VillagePlate" and event.count == VillageRules.PlateCount then
			VillageLifeController.PlayMilestone("Complete")
		end
	end)
	if not okEvent then
		warn(`[VillageLife] ProgressEvent non suivi : {errEvent}`)
	end
	-- Vallées (streaming) et coupure à distance : contrôle léger toutes les secondes (vallées toutes les 2 s).
	task.spawn(function()
		local round = 0
		while true do
			if round % 2 == 0 then
				for index = 1, World.ValleyCount do
					local valley = valleyModel(index)
					if valley then
						watchValley(valley)
					end
				end
			end
			round += 1
			cullTick()
			task.wait(1)
		end
	end)
	RunService.Heartbeat:Connect(function()
		local any = false
		for _, list in walkers do
			if #list > 0 then
				any = true
				break
			end
		end
		if any then
			stepWalkers(os.clock(), calm)
		end
	end)
end

return VillageLifeController
