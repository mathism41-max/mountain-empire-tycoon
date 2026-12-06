--!strict
-- BuildGreybox : outil Studio (mode Édition) qui crée la carte greybox Workspace.MET_Map (massif central + 6 vallées identiques) et son terrain enneigé. Propriétaire : lead-luau-developer.
--
-- USAGE : coller tout ce fichier dans execute_luau (contexte plugin, mode Édition, place de test MET_Sandbox),
-- attendre la ligne de résumé, puis ENREGISTRER la place (la carte vit dans la place, pas dans Rojo).
-- Autonome : aucun require des modules du jeu (les noms ci-dessous recopient src/shared/Config/World.luau et
-- src/shared/Types/ClientContract.luau : à garder alignés). Découpé en blocs avec task.wait() : Studio ne gèle pas.
-- Idempotent : supprime et recrée SEULEMENT Workspace.MET_Map, et remet en air la région de terrain qu'il avait
-- remplie (attributs TerrainMin / TerrainMax de l'ancienne MET_Map) avant de réécrire la sienne.
-- ATTENTION : la région TERRAIN_MIN..TERRAIN_MAX ci-dessous est entièrement réécrite (tout terrain qui s'y
-- trouvait est remplacé). Rien d'autre n'est touché (Baseplate, banc, MCP_Test… restent en place).
--
-- ===== Dimensions choisies (studs ; échelle provisoire 1 m de jeu = 1 stud, Config/World.StudsPerMeter) =====
-- Carte entière   : X [-600, 600] x Z [-880, 880] (1 200 x 1 760 studs), terrain de Y = -12 à Y = 264.
-- Vallée (gabarit): X local [-200, 200] x Z local [-120, 440] (400 x 560), repère Origin au sol du fond plat.
--   Fond plat constructible : Z local [-120, 40], hauteur 0.
--   Versant (future piste)   : Z local [40, 400], monte de 0 à 68 studs : 13 %, puis 26 %, puis 16 %
--                              (pente moyenne 19 %, « bleue ») ; longueur au sol ~366 studs (366 m).
--   Replat sommital           : Z local [400, 440], hauteur 68 (future gare amont).
--   Crêtes latérales          : |X local| de 160 à 196, +28 studs (séparent les vallées voisines).
--   Zones (Parts invisibles, tag MET_BuildZone) :
--     Building : X [-150, 150] x Z [-112, -8]  (300 x 104, front de neige)
--     Slope    : X [-150, 20]  x Z [0, 432]    (couloir de piste)
--     Lift     : X [40, 100]   x Z [0, 432]    (couloir de remontée)
--   Spawn : (0, 3, -100) local, regard vers +Z (le versant).
-- Placement (TRANSLATION SEULE, DEC-011 : relief identique, sauvegarde en coordonnées locales) :
--   Vallées 1-3 au sud du massif (Origin Z = -760, X = -400 / 0 / 400) : le versant monte vers le massif.
--   Vallées 4-6 au nord (Origin Z = 440, X = -400 / 0 / 400) : même orientation, le fond touche le pied nord.
--   Conséquence assumée de « translation seule » : au nord, le massif est dans le dos du joueur.
-- Massif central  : X [-600, 600] x Z [-320, 320], crête à 180 studs + deux sommets (230 et 220).
-- Terrain : croûte de 24 studs sous la surface (intérieur vide, invisible en jeu) pour le budget mémoire
--   mobile ; ~1 million de voxels non vides. Matière : Snow (Rock au-dessus de 165 studs sur le massif).
-- Hauteur du sol : Y = 4 (au-dessus d'une Baseplate par défaut, qui reste cachée sous la neige).

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

-- ===== Noms (alignés sur Config/World et ClientContract) =====
local MAP_NAME = "MET_Map"
local VALLEYS_FOLDER = "Valleys"
local VALLEY_PREFIX = "Valley_"
local ZONE_TAG = "MET_BuildZone"
local VERSION = "greybox-1"

-- ===== Dimensions =====
local GROUND_Y = 4
local RES = 4 -- résolution du terrain (studs par voxel)
local TERRAIN_MIN = Vector3.new(-600, GROUND_Y - 16, -880)
local TERRAIN_MAX = Vector3.new(600, GROUND_Y + 260, 880)
local CHUNK_VOXELS = 64 -- 256 studs par bloc d'écriture
local CRUST = 24

local VALLEY_MIN = Vector3.new(-200, 0, -120) -- coin min du gabarit (repère local)
local VALLEY_MAX = Vector3.new(200, 0, 440)
-- Profil du versant : { z local, hauteur } (interpolation linéaire).
local PROFILE = { { -120, 0 }, { 40, 0 }, { 160, 16 }, { 300, 52 }, { 400, 68 }, { 440, 68 } }
local RIDGE_INNER, RIDGE_OUTER, RIDGE_HEIGHT = 160, 196, 28

local VALLEY_ORIGINS = {
	Vector3.new(-400, GROUND_Y, -760),
	Vector3.new(0, GROUND_Y, -760),
	Vector3.new(400, GROUND_Y, -760),
	Vector3.new(-400, GROUND_Y, 440),
	Vector3.new(0, GROUND_Y, 440),
	Vector3.new(400, GROUND_Y, 440),
}

local MASSIF_Z_MIN, MASSIF_Z_MAX = -320, 320
local MASSIF_SOUTH_EDGE = 68 -- = hauteur du replat sommital des vallées sud (raccord sans marche)
local MASSIF_RIDGE = 180
local PEAKS = { { x = -220, z = -20, height = 50, radius = 200 }, { x = 230, z = 30, height = 40, radius = 170 } }
local ROCK_ABOVE = 165

local ZONES = {
	{ kind = "Building", center = Vector3.new(0, 20, -60), size = Vector3.new(300, 40, 104) },
	{ kind = "Slope", center = Vector3.new(-65, 60, 216), size = Vector3.new(170, 160, 432) },
	{ kind = "Lift", center = Vector3.new(70, 60, 216), size = Vector3.new(60, 160, 432) },
}
local SPAWN_LOCAL = Vector3.new(0, 3, -100)

-- ===== Relief =====

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function profileHeight(z: number): number
	if z <= PROFILE[1][1] then
		return PROFILE[1][2]
	end
	for i = 2, #PROFILE do
		local z0, h0 = PROFILE[i - 1][1], PROFILE[i - 1][2]
		local z1, h1 = PROFILE[i][1], PROFILE[i][2]
		if z <= z1 then
			return h0 + (h1 - h0) * (z - z0) / (z1 - z0)
		end
	end
	return PROFILE[#PROFILE][2]
end

local function valleyHeight(lx: number, lz: number): number
	local ridge = smooth((math.abs(lx) - RIDGE_INNER) / (RIDGE_OUTER - RIDGE_INNER)) * RIDGE_HEIGHT
	return profileHeight(lz) + ridge
end

local function massifHeight(x: number, z: number): number
	local base: number
	if z <= 0 then
		base = MASSIF_SOUTH_EDGE + (MASSIF_RIDGE - MASSIF_SOUTH_EDGE) * smooth((z - MASSIF_Z_MIN) / -MASSIF_Z_MIN)
	else
		base = MASSIF_RIDGE * smooth(1 - z / MASSIF_Z_MAX)
	end
	for _, peak in PEAKS do
		local dx, dz = (x - peak.x) / peak.radius, (z - peak.z) / (peak.radius * 0.8)
		base += peak.height * math.max(0, 1 - dx * dx - dz * dz)
	end
	return base
end

-- Hauteur de surface (relative à GROUND_Y) au point du monde (x, z), et indicateur « massif ».
local function surfaceAt(x: number, z: number): (number?, boolean)
	if z >= MASSIF_Z_MIN and z <= MASSIF_Z_MAX then
		return massifHeight(x, z), true
	end
	for _, origin in VALLEY_ORIGINS do
		local lx, lz = x - origin.X, z - origin.Z
		if lx >= VALLEY_MIN.X and lx <= VALLEY_MAX.X and lz >= VALLEY_MIN.Z and lz <= VALLEY_MAX.Z then
			return valleyHeight(lx, lz), false
		end
	end
	return nil, false
end

-- ===== Terrain =====

local function regionChunks(min: Vector3, max: Vector3): { { min: Vector3, max: Vector3 } }
	local chunks = {}
	local step = CHUNK_VOXELS * RES
	local x = min.X
	while x < max.X do
		local z = min.Z
		while z < max.Z do
			table.insert(chunks, {
				min = Vector3.new(x, min.Y, z),
				max = Vector3.new(math.min(x + step, max.X), max.Y, math.min(z + step, max.Z)),
			})
			z += step
		end
		x += step
	end
	return chunks
end

local function clearRegion(terrain: Terrain, min: Vector3, max: Vector3)
	for _, chunk in regionChunks(min, max) do
		terrain:FillRegion(Region3.new(chunk.min, chunk.max):ExpandToGrid(RES), RES, Enum.Material.Air)
		task.wait()
	end
end

local function writeChunk(terrain: Terrain, min: Vector3, max: Vector3): number
	local sx = math.floor((max.X - min.X) / RES + 0.5)
	local sy = math.floor((max.Y - min.Y) / RES + 0.5)
	local sz = math.floor((max.Z - min.Z) / RES + 0.5)
	local materials: { { { Enum.Material } } } = table.create(sx)
	local occupancy: { { { number } } } = table.create(sx)
	local filled = 0
	for ix = 1, sx do
		local matX: { { Enum.Material } } = table.create(sy)
		local occX: { { number } } = table.create(sy)
		for iy = 1, sy do
			matX[iy] = table.create(sz, Enum.Material.Air)
			occX[iy] = table.create(sz, 0)
		end
		local cx = min.X + (ix - 0.5) * RES
		for iz = 1, sz do
			local cz = min.Z + (iz - 0.5) * RES
			local height, isMassif = surfaceAt(cx, cz)
			if height then
				local surface = GROUND_Y + height
				local material = if isMassif and height > ROCK_ABOVE then Enum.Material.Rock else Enum.Material.Snow
				for iy = 1, sy do
					local y0 = min.Y + (iy - 1) * RES
					if y0 + RES > surface - CRUST then
						local value = math.clamp((surface - y0) / RES, 0, 1)
						if value > 0 then
							occX[iy][iz] = value
							matX[iy][iz] = material
							filled += 1
						end
					end
				end
			end
		end
		materials[ix] = matX
		occupancy[ix] = occX
	end
	terrain:WriteVoxels(Region3.new(min, max), RES, materials, occupancy)
	return filled
end

-- ===== Instances =====

local function newPart(name: string, size: Vector3, cframe: CFrame, parent: Instance, props: { [string]: any }?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	if props then
		for key, value in props do
			(part :: any)[key] = value
		end
	end
	part.Parent = parent
	return part
end

local INVISIBLE = { Transparency = 1, CanCollide = false, CanQuery = false, CastShadow = false }

local function buildDressing(parent: Model, origin: CFrame)
	local dressing = Instance.new("Model")
	dressing.Name = "Dressing_Abandoned"
	local wood = { Color = Color3.fromHex("5A4A3C"), Material = Enum.Material.WoodPlanks }
	local metal = { Color = Color3.fromHex("6E6A66"), Material = Enum.Material.CorrodedMetal }
	local function at(x: number, y: number, z: number): CFrame
		return origin * CFrame.new(x, y, z)
	end
	-- Cabane effondrée (front de neige).
	newPart("HutFloor", Vector3.new(16, 1, 12), at(60, 0.5, -70), dressing, wood)
	newPart("HutBack", Vector3.new(16, 8, 1), at(60, 4, -64.5), dressing, wood)
	newPart("HutSide", Vector3.new(1, 8, 12), at(52.5, 4, -70), dressing, wood)
	newPart("HutBroken", Vector3.new(1, 4, 6), at(67.5, 2, -67), dressing, wood)
	newPart("HutRoof", Vector3.new(18, 0.8, 9), at(60, 5.5, -71) * CFrame.Angles(0.15, 0, 0.35), dressing, wood)
	-- Ancien pylône de téléski penché (couloir de remontée).
	newPart("OldPylon", Vector3.new(2, 28, 2), at(70, 14, 60) * CFrame.Angles(0, 0, math.rad(8)), dressing, metal)
	newPart("OldPylonArm", Vector3.new(10, 1, 1), at(68, 27.5, 60) * CFrame.Angles(0, 0, math.rad(8)), dressing, metal)
	-- Clôture à moitié couchée.
	for i = 0, 4 do
		local tilt = if i % 2 == 0 then 0 else math.rad(25)
		newPart(
			`FencePost{i + 1}`,
			Vector3.new(0.6, 3, 0.6),
			at(-80 + i * 10, 1.5, -20) * CFrame.Angles(tilt, 0, 0),
			dressing,
			wood
		)
	end
	newPart("FenceRail", Vector3.new(42, 0.4, 0.4), at(-60, 2.2, -20), dressing, wood)
	-- Panneau « station fermée ».
	newPart("SignPost", Vector3.new(0.6, 5, 0.6), at(-20, 2.5, -100), dressing, wood)
	local board = newPart("SignBoard", Vector3.new(9, 3, 0.4), at(-20, 5.5, -100.4), dressing, {
		Color = Color3.fromHex("8E3B3B"),
		Material = Enum.Material.WoodPlanks,
	})
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(300, 100)
	surface.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "STATION FERMÉE"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = Color3.fromHex("F4F7FB")
	label.Parent = surface
	dressing.Parent = parent
end

local function buildValley(index: number, originPosition: Vector3, parent: Folder)
	local valley = Instance.new("Model")
	valley.Name = VALLEY_PREFIX .. index
	local originCFrame = CFrame.new(originPosition)
	local origin = newPart("Origin", Vector3.new(2, 2, 2), originCFrame, valley, INVISIBLE)
	newPart(
		"Spawn",
		Vector3.new(6, 1, 6),
		CFrame.lookAt(originPosition + SPAWN_LOCAL, originPosition + SPAWN_LOCAL + Vector3.zAxis),
		valley,
		INVISIBLE
	)
	local station = Instance.new("Folder")
	station.Name = "Station"
	station.Parent = valley
	local zones = Instance.new("Model")
	zones.Name = "Zones"
	zones.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- le client lit les zones (aperçu)
	for _, zone in ZONES do
		local part = newPart(`{zone.kind}_1`, zone.size, originCFrame * CFrame.new(zone.center), zones, INVISIBLE)
		part:SetAttribute("ZoneKind", zone.kind)
		part:SetAttribute("ValleyIndex", index)
		CollectionService:AddTag(part, ZONE_TAG)
	end
	zones.Parent = valley
	buildDressing(valley, originCFrame)
	valley.PrimaryPart = origin
	valley:SetAttribute("ValleyIndex", index)
	valley:SetAttribute("OriginCFrame", originCFrame)
	valley:SetAttribute("BoundsMin", VALLEY_MIN)
	valley:SetAttribute("BoundsMax", VALLEY_MAX)
	valley:SetAttribute("State", "Free")
	valley:SetAttribute("OwnerUserId", 0)
	valley:SetAttribute("OwnerName", "")
	valley.Parent = parent
end

-- ===== Exécution =====

local startedAt = os.clock()
local terrain = Workspace.Terrain

local old = Workspace:FindFirstChild(MAP_NAME)
local clearedOld = false
if old then
	local oldMin, oldMax = old:GetAttribute("TerrainMin"), old:GetAttribute("TerrainMax")
	if typeof(oldMin) == "Vector3" and typeof(oldMax) == "Vector3" then
		clearRegion(terrain, oldMin, oldMax)
		clearedOld = true
	end
	old:Destroy()
end

local filled = 0
local chunks = regionChunks(TERRAIN_MIN, TERRAIN_MAX)
for _, chunk in chunks do
	filled += writeChunk(terrain, chunk.min, chunk.max)
	task.wait()
end

local map = Instance.new("Model")
map.Name = MAP_NAME
map:SetAttribute("Version", VERSION)
map:SetAttribute("TerrainMin", TERRAIN_MIN)
map:SetAttribute("TerrainMax", TERRAIN_MAX)
map:SetAttribute("StudsPerMeter", 1)
map:SetAttribute("GroundY", GROUND_Y)

local massif = Instance.new("Model")
massif.Name = "Massif"
local summitHeight = massifHeight(PEAKS[1].x, PEAKS[1].z)
newPart("Summit", Vector3.new(4, 4, 4), CFrame.new(PEAKS[1].x, GROUND_Y + summitHeight, PEAKS[1].z), massif, INVISIBLE)
massif.Parent = map

local valleysFolder = Instance.new("Folder")
valleysFolder.Name = VALLEYS_FOLDER
valleysFolder.Parent = map
for index, originPosition in VALLEY_ORIGINS do
	buildValley(index, originPosition, valleysFolder)
	task.wait()
end
map.Parent = Workspace

local notes = {}
if clearedOld then
	table.insert(notes, "ancienne carte remplacée")
end
if Workspace:FindFirstChild("Baseplate") then
	table.insert(notes, "Baseplate présente (cachée sous la neige, à supprimer si gênante)")
end
if not Workspace.StreamingEnabled then
	table.insert(notes, "StreamingEnabled désactivé (à activer : §6)")
end
return string.format(
	"MET_Map %s créée : 6 vallées 400x560 + massif, terrain X[%d,%d] Z[%d,%d] Y[%d,%d], %d blocs, %d voxels, %.1f s%s",
	VERSION,
	TERRAIN_MIN.X,
	TERRAIN_MAX.X,
	TERRAIN_MIN.Z,
	TERRAIN_MAX.Z,
	TERRAIN_MIN.Y,
	TERRAIN_MAX.Y,
	#chunks,
	filled,
	os.clock() - startedAt,
	if #notes > 0 then " ; " .. table.concat(notes, " ; ") else ""
)
