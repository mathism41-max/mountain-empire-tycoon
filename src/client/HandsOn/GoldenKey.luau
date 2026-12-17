--!strict
-- GoldenKey : la clé dorée du nouveau début (anneau, tige, collier, panneton à deux dents) en pièces simples locales, tenue par l'anneau dans la main droite ; partagée par l'ouverture (client/Cinematic/HandsOnOpeningScene) et la clé en main (Controllers/HandsOnRepairController) pour un raccord exact. Propriétaire : lead-luau-developer.
--
-- Repère de la clé : origine = centre de l'anneau ; la tige descend vers -Y ; dents vers +X ; à plat dans le plan XY.
-- Prise : GoldenKey.Grip(main) = anneau au creux de la main, la tige qui sort vers l'avant de la main (-Z de la main).
-- Lueur : PointLight et petites étincelles dorées (SetGlow 0..1), aucune coque floue.
--
-- API :
--   GoldenKey.New(parent, scale): Key       -- pièces ancrées, sans collision
--   GoldenKey.Place(key, at: CFrame)        -- origine de la clé en `at`
--   GoldenKey.Grip(hand: BasePart): CFrame
--   GoldenKey.GripAlong(hand: BasePart): CFrame  -- clé couchée dans le prolongement du bras (main tendue)
--   GoldenKey.SetGlow(key, glow)
--   GoldenKey.Burst(key, count)             -- gerbe d'étincelles (arrivée dans la main)
--   GoldenKey.WeldTo(key, hand)             -- posée à la prise et soudée à la main (pièces libres, sans masse)

local GoldenKey = {}

export type Key = {
	model: Model,
	parts: { BasePart },
	offsets: { CFrame },
	light: PointLight,
	sparkle: ParticleEmitter,
}

local GOLD = Color3.fromHex("F2C14E")
local GOLD_DARK = Color3.fromHex("C9962E")
local GLOW = Color3.fromHex("FFD27A")
local RING_SEGMENTS = 10
local RING_RADIUS = 0.3
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"

local function piece(model: Model, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = "KeyPiece"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Metal
	p.Reflectance = 0.12
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

function GoldenKey.New(parent: Instance?, scale: number): Key
	local s = if scale > 0 then scale else 1
	local model = Instance.new("Model")
	model.Name = "Prop_GoldenKey"
	local parts: { BasePart } = {}
	local offsets: { CFrame } = {}
	local function add(size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?): Part
		local p = piece(model, size * s, color, shape)
		table.insert(parts, p)
		table.insert(offsets, CFrame.new(offset.Position * s) * offset.Rotation)
		return p
	end
	-- Anneau : segments tangents autour du centre.
	local segment = 2 * math.pi * RING_RADIUS / RING_SEGMENTS * 1.2
	local ring: Part? = nil
	for index = 0, RING_SEGMENTS - 1 do
		local angle = index / RING_SEGMENTS * 2 * math.pi
		local p = add(
			Vector3.new(segment, 0.09, 0.09),
			CFrame.new(RING_RADIUS * math.sin(angle), RING_RADIUS * math.cos(angle), 0) * CFrame.Angles(0, 0, -angle),
			GOLD
		)
		if ring == nil then
			ring = p
		end
	end
	-- Collier, tige ronde, panneton et ses deux dents.
	add(Vector3.new(0.22, 0.08, 0.15), CFrame.new(0, -0.36, 0), GOLD_DARK)
	add(
		Vector3.new(1.1, 0.1, 0.1),
		CFrame.new(0, -0.9, 0) * CFrame.Angles(0, 0, math.rad(90)),
		GOLD,
		Enum.PartType.Cylinder
	)
	add(Vector3.new(0.26, 0.32, 0.07), CFrame.new(0.17, -1.26, 0), GOLD)
	add(Vector3.new(0.1, 0.09, 0.07), CFrame.new(0.35, -1.18, 0), GOLD_DARK)
	add(Vector3.new(0.1, 0.11, 0.07), CFrame.new(0.35, -1.36, 0), GOLD_DARK)
	local holder = ring or parts[1]
	local light = Instance.new("PointLight")
	light.Color = GLOW
	light.Range = 6
	light.Brightness = 0
	light.Shadows = false
	light.Parent = holder
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = SPARK_TEXTURE
	sparkle.Color = ColorSequence.new(GLOW, Color3.fromHex("FF9A3C"))
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22 * s), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.3, 0.6)
	sparkle.Speed = NumberRange.new(1, 4)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Rate = 0
	sparkle.Parent = holder
	model.Parent = parent
	return { model = model, parts = parts, offsets = offsets, light = light, sparkle = sparkle }
end

function GoldenKey.Place(key: Key, at: CFrame)
	for index, p in key.parts do
		p.CFrame = at * key.offsets[index]
	end
end

function GoldenKey.Grip(hand: BasePart): CFrame
	return hand.CFrame * CFrame.new(0, -0.25, 0) * CFrame.Angles(math.rad(90), 0, 0)
end

-- Prise « tendue » : clé couchée dans le prolongement de l'avant-bras (tige vers -Y de la main, plan de la clé à plat
-- quand le bras est à l'horizontale), anneau dans le poing.
function GoldenKey.GripAlong(hand: BasePart): CFrame
	return hand.CFrame * CFrame.new(0, -0.1, 0)
end

function GoldenKey.SetGlow(key: Key, glow: number)
	local g = math.clamp(if glow == glow then glow else 0, 0, 1)
	key.light.Brightness = 3 * g
	key.sparkle.Rate = 14 * g
end

function GoldenKey.Burst(key: Key, count: number)
	key.sparkle:Emit(count)
end

function GoldenKey.WeldTo(key: Key, hand: BasePart)
	GoldenKey.Place(key, GoldenKey.Grip(hand))
	for _, p in key.parts do
		p.Anchored = false
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hand
		weld.Part1 = p
		weld.Parent = p
	end
end

return GoldenKey
