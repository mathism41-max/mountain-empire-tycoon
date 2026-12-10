--!strict
-- SchoolController : vie de l'école de ski côté client (tapis qui défile et s'allume, stries de damage révélées à l'achat, élèves qui montent au tapis et descendent le terrain des débutants, moniteurs en bleu et file d'enfants), affichage seulement. Propriétaire : lead-luau-developer.
--
-- Lot V1-2 (DEC-066, CONTENU_V1 §3.2). Tout part des modèles posés par V1Service dans Valley_<i>/Station/V1 :
-- « Plate_SchoolGround » (terrain `MET_School_Ground_A` + tapis `MET_School_Carpet_A`, ou blocs gris) et
-- « Plate_School3 » (école finie). Repères de l'Art (Attachments sous `Markers`, Utilities/VillageMarkers) : tapis
-- `Belt_0..3`, `Queue_1`, `RideStart`, `RideEnd`, `Exit` ; terrain `Start`, `Beginner_1..4`, `Finish` ; école
-- `MeetingPoint`, `Instructor_1`, `Instructor_2`, `Kids_1..4`. Sans repère (modèles non importés) : positions des fiches
-- de l'Art (docs/reports/import-v1-*-2026-12-08.md), mêmes chiffres.
-- - Tapis : SlatCount lamelles locales (sans collision ni requête) défilent de `Belt_0` à `Belt_3` à BeltSpeedStuds
--   (la vitesse qui porte les avatars est posée par le SERVEUR sur les collisions). Achat récent (VillageAppearAt de
--   moins de AppearWindowSeconds) : bandeaux `*RailLight*` éteints puis allumés après RailLightAfter, stries
--   `*Groomed*` cachées puis révélées en fondu (GroomFadeSeconds) ; sinon tout est déjà visible.
-- - Élèves : V1Rules.StudentsShown(attribut SchoolStudents du propriétaire de la vallée, MaxStudents) silhouettes
--   d'enfants (modèle P9 Characters/MET_NPC_Child_A s'il est importé, sinon 2 pièces) sur une boucle : file, tapis,
--   replat du haut, descente en passant par les repères Beginner, arrivée. Au plus 4 (budget D3).
-- - École finie : moniteur 1 (bleu, Art Bible §29) qui fait une petite boucle devant le mât, la file des 4 enfants
--   qui le suit ; moniteur 2 immobile à son repère. Rien au-delà de CutStuds de la caméra ; « Mouvements réduits » :
--   figures immobiles, lamelles arrêtées.
-- - Règle du créateur (DEC-115, rappelée le 2026-12-10) : élèves, file d'enfants et moniteurs sont de vrais
--   personnages Roblox R15 (gabarits nommés « Child », réduit à 0,75 par le serveur, et « Instructor » ; veste repeinte
--   par copie), élèves sur leurs skis (clip Ski), moniteur et enfants à pied (Walk), moniteur 2 au repos (Idle) ;
--   animés seulement à moins de AnimateStuds de la caméra. Repli tant que les gabarits ne sont pas prêts : modèles P9.
-- - N'ENVOIE RIEN au serveur et ne décide rien. Pièces locales préfixées « School_ ».
--
-- API publique (client) :
--   SchoolController.GetDebug(): { [string]: any }   -- sites suivis, figures, lamelles (MET_Debug client)

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingModels = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildingModels"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local V1Look = require(Shared:WaitForChild("Config"):WaitForChild("V1Look"))
local V1Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("V1Rules"))
local Village = require(Shared:WaitForChild("Config"):WaitForChild("Village"))
local VillageMarkers = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageMarkers"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))

local R15Rig = require(script.Parent.Parent:WaitForChild("Characters"):WaitForChild("R15Rig"))

local PATTR = ClientContract.PlayerAttributes
local VALLEY_ATTR = ClientContract.ValleyAttributes
local VATTR = ClientContract.VillageAttributes
local LIFE = V1Look.Life
local PREFIX = "School_"
local SKIN = Color3.fromRGB(225, 190, 160)

-- Repères des fiches de l'Art (repli sans modèle importé), repère du pivot de chaque modèle.
local CARPET_MARKS: { [string]: Vector3 } = {
	Belt_0 = Vector3.new(0, 0.87, -59),
	Belt_1 = Vector3.new(0, 1.05, -49),
	Belt_2 = Vector3.new(0, 9.19, 53),
	Belt_3 = Vector3.new(0, 9.51, 61),
	RideStart = Vector3.new(0, 0.85, -58),
	RideEnd = Vector3.new(0, 9.49, 60.5),
	Exit = Vector3.new(-5, 8.89, 63),
	Queue_1 = Vector3.new(0, 0.25, -63.4),
}
local GROUND_MARKS: { [string]: Vector3 } = {
	Start = Vector3.new(-10, 8.89, 56),
	Beginner_4 = Vector3.new(4, 6.49, 20),
	Beginner_3 = Vector3.new(-10, 5.21, 4),
	Beginner_2 = Vector3.new(0, 3.13, -22),
	Beginner_1 = Vector3.new(-14, 2.01, -36),
	Finish = Vector3.new(-6, 0.25, -64),
}
local SCHOOL_MARKS: { [string]: Vector3 } = {
	MeetingPoint = Vector3.new(14.5, 0, -14.5),
	Instructor_2 = Vector3.new(-10, 0, -13.5),
}

-- `rig` : vrai personnage Roblox R15 (DEC-115, 2026-12-10) ; nil : modèle de l'Art ou silhouette (repli).
type Figure = { model: Model, colored: boolean, rig: R15Rig.Rig?, onSkis: boolean }
type Site = {
	valley: Instance,
	ground: Model,
	frame: CFrame, -- pivot du terrain (monde)
	carpetFrame: CFrame, -- pivot du tapis (monde)
	belt: V1Rules.Route, -- lamelles (monde)
	route: V1Rules.Route, -- boucle des élèves (monde)
	slats: { BasePart },
	students: { Figure },
	school: Model?, -- Plate_School3
	instructors: { Figure },
	kids: { Figure },
	near: boolean,
}

local SchoolController = {}

local sites: { [Model]: Site } = {}
local watched: { [Instance]: boolean } = {}
local folder: Folder? = nil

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

local function localFolder(): Folder
	local existing = folder
	if existing and existing.Parent then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "MET_SchoolLife"
	created.Parent = Workspace
	folder = created
	return created
end

local function cameraDistance(at: Vector3): number
	local camera = Workspace.CurrentCamera
	return if camera then (camera.CFrame.Position - at).Magnitude else math.huge
end

local function isFresh(container: Model): boolean
	local at = container:GetAttribute(VATTR.AppearAt)
	if typeof(at) ~= "number" or at <= 0 then
		return false
	end
	local age = Workspace:GetServerTimeNow() - at
	return age >= 0 and age <= Village.AppearWindowSeconds and not reducedMotion()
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

-- Pièces dont le nom contient `key` (descendants BasePart).
local function named(root: Instance, key: string): { BasePart }
	local list: { BasePart } = {}
	for _, descendant in root:GetDescendants() do
		if descendant:IsA("BasePart") and string.find(descendant.Name, key, 1, true) then
			table.insert(list, descendant)
		end
	end
	return list
end

-- Repère `name` (monde) : Attachment de l'Art, sinon position de la fiche dans le repère `frame`.
local function mark(root: Instance?, frame: CFrame, name: string, fallback: { [string]: Vector3 }): Vector3
	local found = if root then VillageMarkers.Find(root, name) else nil
	if found then
		return found.WorldPosition
	end
	return frame:PointToWorldSpace(fallback[name] or Vector3.zero)
end

-- Règle du créateur (DEC-115, rappelée le 2026-12-10) : vrai personnage Roblox R15 (gabarit nommé `named` :
-- « Child » réduit à 0,75 sur le serveur, « Instructor »), veste repeinte à `color` ; skis seulement pour les élèves.
-- Repli (gabarit pas prêt) : modèle P9 de l'Art (ancré, sans collision) ou 2 pièces ; veste à la couleur donnée.
local function makeFigure(path: string, color: Color3, scale: number, named: string, onSkis: boolean): Figure
	local paint = R15Rules.NamedLook(named, color)
	local rig = if paint then R15Rig.NewNamed(named, paint) else nil
	if rig then
		if not onSkis then
			R15Rig.RemoveSkis(rig)
		end
		rig.holder.Name = PREFIX .. "Figure"
		rig.holder.Parent = localFolder()
		return { model = rig.holder, colored = true, rig = rig, onSkis = onSkis }
	end
	local asset = BuildingModels.FindAsset(path)
	if asset and asset:IsA("Model") then
		local ok, copy = pcall(function()
			return (asset :: Model):Clone()
		end)
		if ok and copy then
			local model = copy :: Model
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("BasePart") then
					descendant.Anchored = true
					descendant.CanCollide = false
					descendant.CanQuery = false
					descendant.CanTouch = false
					descendant.CastShadow = false
				elseif descendant:IsA("Script") or descendant:IsA("LocalScript") then
					descendant:Destroy()
				end
			end
			local jacket = model:FindFirstChild("Jacket", true)
			if jacket and jacket:IsA("BasePart") then
				jacket.Color = color
			end
			model.Name = PREFIX .. "Figure"
			model.Parent = localFolder()
			return { model = model, colored = true, rig = nil, onSkis = onSkis }
		end
	end
	local model = Instance.new("Model")
	model.Name = PREFIX .. "Figure"
	local height = 3.2 * scale
	local body = localPart("Body", Vector3.new(1.8, height, 1.1) * Vector3.new(scale, 1, scale), color, model)
	body.CFrame = CFrame.new(0, height / 2, 0)
	local head = localPart("Head", Vector3.one * 1.3 * scale, SKIN, model)
	head.Shape = Enum.PartType.Ball
	head.CFrame = CFrame.new(0, height + 0.65 * scale, 0)
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()
	model.Parent = localFolder()
	return { model = model, colored = false, rig = nil, onSkis = onSkis }
end

local function clearFigures(list: { Figure })
	for _, figure in list do
		figure.model:Destroy()
	end
	table.clear(list)
end

-- Pose au sol (pieds en `at`, regard `direction` à plat) ; personnage R15 : clip `clip` à `speed` près de la caméra
-- (R15Rules.NpcAnimated : AnimateStuds, jamais avec « réduire les mouvements »), pose de repos sinon.
local function pose(
	figure: Figure,
	at: Vector3,
	direction: Vector3,
	clip: R15Rules.ClipKey,
	speed: number,
	still: boolean
)
	local flat = Vector3.new(direction.X, 0, direction.Z)
	local look = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local frame = CFrame.lookAt(at, at + look)
	local rig = figure.rig
	if rig == nil then
		figure.model:PivotTo(frame)
		return
	end
	R15Rig.Place(rig, frame, figure.onSkis)
	if R15Rules.NpcAnimated(cameraDistance(at), still) then
		R15Rig.Play(rig, clip, speed)
	else
		R15Rig.Freeze(rig)
	end
end

-- ===== Terrain, tapis =====

local function ownerOf(valley: Instance): Player?
	local userId = valley:GetAttribute(VALLEY_ATTR.OwnerUserId)
	return if typeof(userId) == "number" and userId > 0 then Players:GetPlayerByUserId(userId) else nil
end

local function stepsOf(valley: Instance): number
	local owner = ownerOf(valley)
	local v1 = if owner then owner:GetAttribute(PATTR.V1State) else nil
	return if typeof(v1) == "number" then V1Rules.StepsOwned(v1, "School") else 1
end

local function carpetOf(ground: Model): Instance?
	return ground:FindFirstChild("Carpet")
end

local function terrainOf(ground: Model): Instance?
	return ground:FindFirstChild("Ground")
end

-- Routes en coordonnées MONDE (le conteneur ne bouge plus après la « sortie de neige »).
local function buildRoutes(site: Site)
	local carpet = carpetOf(site.ground)
	local terrain = terrainOf(site.ground)
	local cf, gf = site.carpetFrame, site.frame
	local function c(name: string): Vector3
		return mark(carpet, cf, name, CARPET_MARKS)
	end
	local function g(name: string): Vector3
		return mark(terrain, gf, name, GROUND_MARKS)
	end
	local lift = Vector3.new(0, 0.08, 0) -- lamelles au ras de la bande
	site.belt = V1Rules.Route(
		{ c("Belt_0") + lift, c("Belt_1") + lift, c("Belt_2") + lift, c("Belt_3") + lift },
		{ V1Look.BeltSpeedStuds, V1Look.BeltSpeedStuds, V1Look.BeltSpeedStuds, 0 }
	)
	local walk, ski, belt = LIFE.WalkStuds, LIFE.SkiStuds, V1Look.BeltSpeedStuds
	site.route = V1Rules.Route({
		c("Queue_1"),
		c("RideStart"),
		c("Belt_1"),
		c("Belt_2"),
		c("RideEnd"),
		c("Exit"),
		g("Start"),
		g("Beginner_4"),
		g("Beginner_3"),
		g("Beginner_2"),
		g("Beginner_1"),
		g("Finish"),
	}, { walk, belt, belt, belt, walk, walk, ski, ski, ski, ski, ski, walk })
end

-- Achat récent : bandeaux éteints puis allumés, stries cachées puis révélées en fondu.
local function playPurchase(ground: Model)
	local rails: { { part: BasePart, color: Color3, material: Enum.Material } } = {}
	for _, part in named(ground, "RailLight") do
		table.insert(rails, { part = part, color = part.Color, material = part.Material })
		part.Material = Enum.Material.SmoothPlastic
		part.Color = Color3.fromRGB(43, 58, 79)
	end
	local groomed = named(ground, "Groomed")
	for _, part in groomed do
		part.LocalTransparencyModifier = 1
	end
	task.delay(Village.AppearSeconds + LIFE.RailLightAfter, function()
		for _, entry in rails do
			if entry.part.Parent then
				entry.part.Material = entry.material
				entry.part.Color = entry.color
			end
		end
	end)
	task.delay(Village.AppearSeconds + 0.2, function()
		local started = os.clock()
		while true do
			local alpha = math.clamp((os.clock() - started) / LIFE.GroomFadeSeconds, 0, 1)
			for _, part in groomed do
				if part.Parent then
					part.LocalTransparencyModifier = 1 - alpha
				end
			end
			if alpha >= 1 then
				break
			end
			task.wait()
		end
	end)
end

local function track(ground: Model, valley: Instance)
	if sites[ground] then
		return
	end
	local fresh = isFresh(ground)
	if fresh then
		playPurchase(ground)
	end
	local frame = ground:GetPivot()
	local carpet = carpetOf(ground)
	local carpetFrame = if carpet and carpet:IsA("Model")
		then carpet:GetPivot()
		else frame * V1Look.Buildings.School.ground.carpetFallback
	local site: Site = {
		valley = valley,
		ground = ground,
		frame = frame,
		carpetFrame = carpetFrame,
		belt = V1Rules.Route({}, {}),
		route = V1Rules.Route({}, {}),
		slats = {},
		students = {},
		school = nil,
		instructors = {},
		kids = {},
		near = false,
	}
	sites[ground] = site
	-- Après la « sortie de neige » (le conteneur est à sa place) : routes en coordonnées monde.
	task.delay(if fresh then Village.AppearSeconds + 0.1 else 0, function()
		if ground.Parent then
			site.frame = ground:GetPivot()
			local placed = carpetOf(ground)
			site.carpetFrame = if placed and placed:IsA("Model")
				then placed:GetPivot()
				else site.frame * V1Look.Buildings.School.ground.carpetFallback
			buildRoutes(site)
		end
	end)
	ground.AncestryChanged:Connect(function()
		if ground.Parent == nil then
			local entry = sites[ground]
			if entry then
				for _, slat in entry.slats do
					slat:Destroy()
				end
				clearFigures(entry.students)
				clearFigures(entry.instructors)
				clearFigures(entry.kids)
			end
			sites[ground] = nil
		end
	end)
end

-- ===== Mise à jour =====

local function ensureSlats(site: Site, near: boolean)
	if not near then
		for _, slat in site.slats do
			slat:Destroy()
		end
		table.clear(site.slats)
		return
	end
	if #site.slats == 0 and site.belt.total > 0 then
		for k = 1, LIFE.SlatCount do
			table.insert(
				site.slats,
				localPart(`Slat{k}`, Vector3.new(3, 0.06, 0.35), Color3.fromRGB(58, 60, 64), localFolder())
			)
		end
	end
end

local function ensureStudents(site: Site, near: boolean)
	local want = 0
	if near then
		local owner = ownerOf(site.valley)
		local recent = if owner then owner:GetAttribute(PATTR.SchoolStudents) else nil
		want = V1Rules.StudentsShown(recent, stepsOf(site.valley), LIFE.MaxStudents)
	end
	while #site.students > want do
		local figure = table.remove(site.students) :: Figure
		figure.model:Destroy()
	end
	while #site.students < want do
		local k = #site.students + 1
		table.insert(
			site.students,
			makeFigure(LIFE.ChildModel, LIFE.StudentColors[(k - 1) % #LIFE.StudentColors + 1], 0.75, "Child", true)
		)
	end
end

-- École finie (Plate_School3 dans le même dossier) : 2 moniteurs et la file de 4 enfants.
local function ensureTeachers(site: Site, near: boolean)
	local parent = site.ground.Parent
	local school = if parent then parent:FindFirstChild("Plate_School3") else nil
	local want = near and school ~= nil and school:IsA("Model")
	if not want then
		clearFigures(site.instructors)
		clearFigures(site.kids)
		site.school = nil
		return
	end
	site.school = school :: Model
	if #site.instructors == 0 then
		for _ = 1, 2 do
			table.insert(
				site.instructors,
				makeFigure(LIFE.InstructorModel, LIFE.InstructorColor, 1, "Instructor", false)
			)
		end
	end
	if #site.kids == 0 then
		for k = 1, 4 do
			table.insert(
				site.kids,
				makeFigure(LIFE.ChildModel, LIFE.StudentColors[(k - 1) % #LIFE.StudentColors + 1], 0.75, "Child", false)
			)
		end
	end
end

local function cull()
	for _, site in sites do
		local near = cameraDistance(site.frame.Position) <= LIFE.CutStuds
		site.near = near
		ensureSlats(site, near)
		ensureStudents(site, near)
		ensureTeachers(site, near)
	end
end

local function animate(now: number)
	local still = reducedMotion()
	local t = if still then 0 else now
	for _, site in sites do
		if not site.near then
			continue
		end
		-- Lamelles : réparties sur la bande, défilent vers le haut.
		local belt = site.belt
		if belt.total > 0 then
			local length = belt.total * V1Look.BeltSpeedStuds
			for k, slat in site.slats do
				local offset = ((k - 1) * LIFE.SlatSpacing) % math.max(length, 1)
				local at, dir = V1Rules.RouteAt(belt, t + offset / V1Look.BeltSpeedStuds)
				slat.CFrame = CFrame.lookAt(at, at + dir)
			end
		end
		-- Élèves : même boucle, décalés d'une fraction de tour.
		local route = site.route
		if route.total > 0 then
			for k, figure in site.students do
				local at, dir = V1Rules.RouteAt(route, t + (k - 1) * route.total / math.max(1, #site.students))
				pose(figure, at, dir, "Ski", 1, still) -- sur les skis : position de glisse (repli Idle)
			end
		end
		-- Moniteur 1 en petite boucle devant le mât, file des enfants derrière lui ; moniteur 2 immobile.
		local school = site.school
		if school and #site.instructors >= 2 then
			local frame = school:GetPivot()
			local meet = mark(school, frame, "MeetingPoint", SCHOOL_MARKS)
			local radius = LIFE.InstructorLoopStuds
			local center = meet + frame:VectorToWorldSpace(Vector3.new(0, 0, -(radius + 1)))
			local speed = LIFE.WalkStuds * 0.5
			local angle = t * speed / radius
			local function onLoop(a: number): (Vector3, Vector3)
				local at = center + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
				local dir = Vector3.new(-math.sin(a), 0, math.cos(a))
				return at, dir
			end
			local at, dir = onLoop(angle)
			local walk = R15Rules.WalkSpeed(speed)
			pose(site.instructors[1], at, dir, "Walk", walk, still)
			for k, kid in site.kids do
				local kidAt, kidDir = onLoop(angle - k * LIFE.KidsSpacing / radius)
				pose(kid, kidAt, kidDir, "Walk", walk, still)
			end
			local other = mark(school, frame, "Instructor_2", SCHOOL_MARKS)
			pose(site.instructors[2], other, frame.LookVector, "Idle", 1, still)
		end
	end
end

-- ===== Vallées =====

local function consider(instance: Instance, valley: Instance)
	if
		instance:IsA("Model")
		and instance.Name == `Plate_{V1Look.GroundPlate}`
		and instance.Parent
		and instance.Parent.Name == V1Look.FolderName
	then
		track(instance, valley)
	end
end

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

function SchoolController.GetDebug(): { [string]: any }
	local list: { { [string]: any } } = {}
	for _, site in sites do
		table.insert(list, {
			valley = site.valley.Name,
			near = site.near,
			slats = #site.slats,
			students = #site.students,
			instructors = #site.instructors,
			kids = #site.kids,
			beltSeconds = site.belt.total,
			routeSeconds = site.route.total,
		})
	end
	return { sites = list }
end

function SchoolController.Init() end

function SchoolController.Start()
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
			local ok, err = pcall(cull)
			if not ok then
				warn(`[School] {err}`)
			end
			task.wait(1)
		end
	end)
	RunService.Heartbeat:Connect(function()
		if next(sites) == nil then
			return
		end
		local ok, err = pcall(animate, os.clock())
		if not ok then
			warn(`[School] {err}`)
		end
	end)
end

return SchoolController
