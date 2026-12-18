--!strict
-- MarcelWrench : la clé de serrage que Marcel donne au joueur (créateur, 18/12 : une clé faite pour serrer un boulon, plus une clé de porte dorée) ; la MÊME dans l'ouverture (client/Cinematic/HandsOnOpeningScene), dans la main (Controllers/HandsOnRepairController) et sur le boulon (HandsOn/BoltRig). Propriétaire : lead-luau-developer.
--
-- Modèle de l'Art Story/MET_Story_MarcelWrench s'il est importé ; sinon la même forme en pièces simples.
-- Repère : origine = milieu de la poignée de cuir ; la mâchoire est vers -Y ; l'anneau vers +Y ; à plat dans le plan XY.
-- Lueur : PointLight et petites étincelles (SetGlow 0..1), aucune coque floue.
--
-- API :
--   MarcelWrench.Preload()                     -- charge la forme d'avance (sinon la clé est invisible à sa 1re apparition)
--   MarcelWrench.Name                          -- nom du modèle (les copies de l'avatar le retirent)
--   MarcelWrench.New(parent, scale): Key       -- pièces ancrées, sans collision ; Key.jaw = centre de la mâchoire
--   MarcelWrench.Place(key, at: CFrame)        -- milieu de la poignée en `at`
--   MarcelWrench.Grip(hand: BasePart): CFrame  -- au creux de la main, la mâchoire vers l'avant de la main (-Z)
--   MarcelWrench.GripAlong(hand: BasePart): CFrame  -- couchée dans le prolongement du bras (main tendue)
--   MarcelWrench.SetGlow(key, glow), MarcelWrench.Burst(key, count)
--   MarcelWrench.WeldTo(key, hand)             -- posée à la prise et soudée à la main (pièces libres, sans masse)

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Utilities = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))

local MarcelWrench = {}

MarcelWrench.Name = "Prop_MarcelWrench"

export type Key = {
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	jaw: Vector3,
	light: PointLight,
	sparkle: ParticleEmitter,
}

local ASSET = "Story/MET_Story_MarcelWrench"
local ASSET_SCALE = 1.15 -- le modèle de l'Art est plus court que les pièces simples
local STEEL = Color3.fromHex("C3C7CA")
local STEEL_DARK = Color3.fromHex("8C9398")
local LEATHER = Color3.fromHex("8A5A34")
local LEATHER_DARK = Color3.fromHex("6E4527")
local BRASS = Color3.fromHex("C9962E")
local GLOW = Color3.fromHex("FFD27A")
local JAW = Vector3.new(0, -1.36, 0)
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

local function quiet(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
end

-- Modèle de l'Art : l'axe Grip -> Jaw devient -Y, le dessus du modèle devient +Z.
local function fromAsset(model: Model, s: number): ({ BasePart }, { CFrame }, Vector3)
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local asset = BuildingModels.FindAsset(ASSET)
	if asset == nil then
		return parts, offsets, JAW * s
	end
	local copy = asset:Clone() :: Model
	copy:ScaleTo(copy:GetScale() * ASSET_SCALE * s)
	local grip = copy:FindFirstChild("Grip", true)
	local jaw = copy:FindFirstChild("Jaw", true)
	if not (grip and grip:IsA("Attachment") and jaw and jaw:IsA("Attachment")) then
		copy:Destroy()
		return parts, offsets, JAW * s
	end
	local from, to = grip.WorldPosition, jaw.WorldPosition
	local frame = CFrame.fromMatrix(
		from,
		(from - to).Unit:Cross(copy:GetPivot().UpVector),
		(from - to).Unit,
		copy:GetPivot().UpVector
	)
	for _, item in copy:GetDescendants() do
		if item:IsA("MeshPart") and item.Transparency < 1 then
			table.insert(parts, item)
			table.insert(offsets, frame:ToObjectSpace(item.CFrame))
		end
	end
	for _, p in parts do
		quiet(p)
		p.Parent = model
	end
	copy:Destroy()
	return parts, offsets, frame:PointToObjectSpace(to)
end

-- Même forme en pièces simples : mâchoire ouverte inclinée, manche, poignée de cuir, anneau.
local function simple(model: Model, s: number): ({ BasePart }, { CFrame }, Vector3)
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local function add(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material, round: boolean?)
		local p = Instance.new("Part")
		p.Name = "WrenchPiece"
		quiet(p)
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = material
		p.Color = color
		if round then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Size = size * s
		p.Parent = model
		table.insert(parts, p)
		table.insert(offsets, CFrame.new(offset.Position * s) * offset.Rotation)
	end
	local metal, leather = Enum.Material.Metal, Enum.Material.Leather
	local facing = CFrame.Angles(0, math.rad(90), 0) -- disque : axe du cylindre vers Z
	add(Vector3.new(0.22, 1.5, 0.13), CFrame.new(0, -0.22, 0), STEEL, metal)
	add(Vector3.new(0.08, 0.42, 0.15), CFrame.new(0, -0.6, 0), STEEL_DARK, metal)
	for turn = 0, 4 do
		add(
			Vector3.new(0.31, 0.15, 0.2),
			CFrame.new(0, 0.29 - turn * 0.145, 0) * CFrame.Angles(0, 0, math.rad(9)),
			if turn % 2 == 0 then LEATHER else LEATHER_DARK,
			leather
		)
	end
	add(Vector3.new(0.23, 0.1, 0.1), CFrame.new(0, -0.29, 0) * facing, BRASS, metal, true)
	-- Tête : un disque et deux becs, inclinés de 15° autour du centre de la mâchoire.
	local head = CFrame.new(JAW) * CFrame.Angles(0, 0, math.rad(15))
	add(Vector3.new(0.21, 0.62, 0.62), head * CFrame.new(0, 0.4, 0) * facing, STEEL, metal, true)
	for side = -1, 1, 2 do
		add(Vector3.new(0.2, 0.5, 0.21), head * CFrame.new(side * 0.31, 0.08, 0), STEEL, metal)
		add(
			Vector3.new(0.2, 0.2, 0.2),
			head * CFrame.new(side * 0.3, -0.19, 0) * CFrame.Angles(0, 0, math.rad(45)),
			STEEL,
			metal
		)
	end
	local count, radius = 12, 0.25
	for index = 0, count - 1 do
		local angle = index / count * 2 * math.pi
		add(
			Vector3.new(2 * math.pi * radius / count * 1.3, 0.16, 0.18),
			CFrame.new(radius * math.sin(angle), 0.74 + radius * math.cos(angle), 0) * CFrame.Angles(0, 0, -angle),
			STEEL,
			metal
		)
	end
	return parts, offsets, JAW * s
end

local preloaded = false
function MarcelWrench.Preload()
	local asset = BuildingModels.FindAsset(ASSET)
	if preloaded or asset == nil then
		return
	end
	preloaded = true
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, asset:GetDescendants())
	end)
end

function MarcelWrench.New(parent: Instance?, scale: number): Key
	local s = if scale > 0 then scale else 1
	local model = Instance.new("Model")
	model.Name = MarcelWrench.Name
	local parts, offsets, jaw = fromAsset(model, s)
	if #parts == 0 then
		parts, offsets, jaw = simple(model, s)
	end
	local light = Instance.new("PointLight")
	light.Color = GLOW
	light.Range = 6
	light.Brightness = 0
	light.Shadows = false
	light.Parent = parts[1]
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = SPARK_TEXTURE
	sparkle.Color = ColorSequence.new(GLOW, Color3.fromHex("FF9A3C"))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22 * s), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.3, 0.6)
	sparkle.Speed = NumberRange.new(1, 4)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Rate = 0
	sparkle.Parent = parts[1]
	model.Parent = parent
	return { model = model, parts = parts, offsets = offsets, jaw = jaw, light = light, sparkle = sparkle }
end

function MarcelWrench.Place(key: Key, at: CFrame)
	for index, p in key.parts do
		p.CFrame = at * key.offsets[index]
	end
end

function MarcelWrench.Grip(hand: BasePart): CFrame
	return hand.CFrame * CFrame.new(0, -0.15, 0) * CFrame.Angles(math.rad(90), 0, 0)
end

-- Prise « tendue » : couchée dans le prolongement de l'avant-bras (mâchoire vers -Y de la main).
function MarcelWrench.GripAlong(hand: BasePart): CFrame
	return hand.CFrame * CFrame.new(0, -0.1, 0)
end

function MarcelWrench.SetGlow(key: Key, glow: number)
	local g = math.clamp(if glow == glow then glow else 0, 0, 1)
	key.light.Brightness = 3 * g
	key.sparkle.Rate = 14 * g
end

function MarcelWrench.Burst(key: Key, count: number)
	key.sparkle:Emit(count)
end

function MarcelWrench.WeldTo(key: Key, hand: BasePart)
	MarcelWrench.Place(key, MarcelWrench.Grip(hand))
	for _, p in key.parts do
		p.Anchored = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = p
		weld.Parent = p
	end
end

return MarcelWrench
