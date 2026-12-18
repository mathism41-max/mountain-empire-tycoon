--!strict
-- ArenaStory : ce que le scénario du 2026-12-18 ajoute aux ouvertures Mythique et Divin (docs/design/SCENARIO_MYTHIQUE_DIVIN.md) : braise dans le noir, fissures rouges du sol et des parois, éclats de glace qui montent puis se figent, braises autour de l'objet ; ombre d'une montagne sous les nuages, lever du jour, ciel d'aurore doré et arc-en-ciel depuis la porte. Propriétaire : lead-luau-developer.
-- Piloté image par image par ChestArenaController (aucune boucle ici) ; instants et avancements : ChestStoryRules (pures).
-- Construit une fois par scène (Mythique) ou par sommet (Divin), puis réutilisé. Budgets : 24 éclats sans ombre, braises
-- <= 14 par seconde, 3 rideaux d'aurore (Beam, aucune lumière). Jamais de halo, de rayons en étoile ni d'écran blanc.
-- « Réduire les mouvements » : pas d'éclats qui volent ; aurore et fissures apparaissent en fondu, immobiles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))
local ChestCracks = require(Shared:WaitForChild("Config"):WaitForChild("ChestCracks"))
local ChestStoryRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestStoryRules"))
local RarityFx = require(Shared:WaitForChild("Config"):WaitForChild("RarityFx"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("ChestArena"))

local ArenaLight = require(script.Parent:WaitForChild("ArenaLight"))
local ArenaScene = require(script.Parent:WaitForChild("ArenaScene"))

type Scene = ArenaScene.Scene
type Summit = ArenaScene.Summit
type Timeline = Types.Timeline

type Segment = { part: BasePart, a: Vector3, b: Vector3, from: number, to: number, width: number, wall: boolean }
type Shard = { part: BasePart, rest: CFrame, rise: number, spin: Vector3, out: Vector3, size: Vector3 }
type Mythic = {
	folder: Folder,
	segments: { Segment },
	shards: { Shard },
	ember: BasePart,
	emberLight: PointLight,
	embersPart: BasePart,
	embers: ParticleEmitter,
	shown: boolean,
	floorKey: number,
	wallKey: number,
}
type Column = {
	beam: Beam,
	low: Attachment,
	high: Attachment,
	at: Vector3,
	height: number,
	far: number,
	phase: number,
	edge: number,
}
type Divine = {
	folder: Folder,
	columns: { Column },
	puffs: { { part: BasePart, color: Color3, x: number, z: number } },
	shaded: boolean,
	shadow: { BasePart }, -- deux moitiés du triangle posé sur la mer de nuages
	spot: CFrame,
}

export type Context = {
	scene: Scene,
	summit: Summit?,
	timeline: Timeline,
	story: ChestStoryRules.Story,
	t: number,
	clock: number, -- horloge continue (mouvement lent de l'aurore)
	color: Color3, -- couleur du palier
	item: Vector3, -- où est l'objet
	reduced: boolean,
	effects: number,
	low: boolean,
}

local R = ChestStoryRules
local EMBER = Color3.fromHex("FF5A2C")
local SHADE = Color3.fromHex("4F6690")
local LAVA = Color3.fromHex("FF8A3A") -- cœur des fissures
local SHADOW_HALF, SHADOW_LONG = 130, 300 -- ombre de la montagne (studs)
-- Aurore « un peu dorée, arc-en-ciel » (Mathis, 18/12) : or en bas, puis la teinte de la colonne.
local GOLD = Color3.fromHex("FFCB5C")
local RAINBOW: { Color3 } = {
	Color3.fromHex("FFB347"),
	Color3.fromHex("FF7FA8"),
	Color3.fromHex("C583FF"),
	Color3.fromHex("6FA8FF"),
	Color3.fromHex("5FF0D0"),
	Color3.fromHex("9DF28A"),
	Color3.fromHex("FFD86B"),
}

local ArenaStory = {}

local mythics: { [Scene]: Mythic } = setmetatable({}, { __mode = "k" }) :: any
local divines: { [Instance]: Divine } = setmetatable({}, { __mode = "k" }) :: any

local function part(props: { [string]: any }, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- ===== Mythique : « la glace prend feu » =====

local function addLine(m: Mythic, origin: CFrame, points: { Vector3 }, from: number, width: number, wall: boolean)
	local total = 0
	for index = 1, #points - 1 do
		total += (points[index + 1] - points[index]).Magnitude
	end
	local done = 0
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local length = (b - a).Magnitude
		if length > 0.05 then
			local k0, k1 = done / total, (done + length) / total
			-- Elle s'affine en s'éloignant du coffre (ou en montant).
			local w = width * (1 - 0.65 * k0)
			local p = part({
				Name = if wall then "WallCrack" else "FloorCrack",
				Material = Enum.Material.Neon,
				Size = Vector3.new(w, w, 0.05),
				Transparency = 1,
			}, m.folder)
			table.insert(m.segments, {
				part = p,
				a = origin * a,
				b = origin * b,
				from = from + (1 - from) * k0,
				to = from + (1 - from) * k1,
				width = w,
				wall = wall,
			})
		end
		done += length
	end
end

local function buildMythic(s: Scene): Mythic
	local folder = Instance.new("Folder")
	folder.Name = "StoryMythic"
	local ember = part({
		Name = "Ember",
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = EMBER,
		Size = Vector3.new(0.5, 0.5, 0.5),
		CFrame = s.origin * CFrame.new(0.5, 0.62, -5.75),
		Transparency = 1,
	}, folder)
	local light = Instance.new("PointLight")
	light.Color = EMBER
	light.Brightness = 0
	light.Range = 7
	light.Shadows = false
	light.Parent = ember
	local embersPart = part({ Name = "Embers", Size = Vector3.new(5, 0.2, 3), Transparency = 1 }, folder)
	local embers = Instance.new("ParticleEmitter")
	embers.Name = "Embers"
	embers.Texture = RarityFx.Textures.FireworkSpark
	embers.Rate = 0
	embers.Lifetime = NumberRange.new(2.2, 3.4)
	embers.Speed = NumberRange.new(0.1, 0.5)
	embers.SpreadAngle = Vector2.new(180, 180)
	embers.Acceleration = Vector3.new(0, -0.9, 0)
	embers.Drag = 0.4
	embers.RotSpeed = NumberRange.new(-60, 60)
	embers.LightEmission = 0.9
	embers.LightInfluence = 0
	embers.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.2, 0.2),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	embers.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	embers.Color = ColorSequence.new(Color3.fromHex("FFB05A"), Color3.fromHex("E8342A"))
	embers.Parent = embersPart
	local m: Mythic = {
		folder = folder,
		segments = {},
		shards = {},
		ember = ember,
		emberLight = light,
		embersPart = embersPart,
		embers = embers,
		shown = false,
		floorKey = -1,
		wallKey = -1,
	}
	for _, branch in ChestCracks do
		local floor: { Vector3 } = {}
		for i = 1, #branch.floor, 3 do
			table.insert(floor, Vector3.new(branch.floor[i], branch.floor[i + 1] + 0.03, branch.floor[i + 2]))
		end
		-- Une fourche part du milieu d'une fissure : elle attend que celle-ci soit passée.
		local start = floor[1]
		local radius = Vector2.new(start.X, start.Z).Magnitude
		addLine(m, s.origin, floor, math.clamp((radius - 5.5) / 22, 0, 0.7), 0.42, false)
		local wall: { Vector3 } = {}
		for i = 1, #branch.wall, 6 do
			local n = Vector3.new(branch.wall[i + 3], branch.wall[i + 4], branch.wall[i + 5])
			table.insert(wall, Vector3.new(branch.wall[i], branch.wall[i + 1], branch.wall[i + 2]) + n * 0.12)
		end
		if #wall > 1 then
			addLine(m, s.origin, wall, 0, 0.6, true)
		end
	end
	-- Éclats de glace décollés du sol, tout autour du coffre, jamais entre lui et la caméra.
	local rng = Random.new(613)
	for index = 1, R.Shards do
		local side = if index % 2 == 0 then 1 else -1
		local angle = math.rad(rng:NextNumber(-25, 80))
		local radius = rng:NextNumber(6.5, 14)
		local at = Vector3.new(side * math.cos(angle) * radius, 0, math.sin(angle) * radius)
		local size = Vector3.new(rng:NextNumber(0.25, 0.5), rng:NextNumber(0.7, 1.7), rng:NextNumber(0.35, 0.9))
		local wedge = Instance.new(if index % 3 == 0 then "CornerWedgePart" else "WedgePart")
		wedge.Name = `Shard{index}`
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanQuery = false
		wedge.CanTouch = false
		wedge.CastShadow = false
		wedge.Material = Enum.Material.Glacier
		wedge.Color = Color3.fromHex("BFE3F5")
		wedge.Size = size
		wedge.Transparency = 1
		wedge.Parent = folder
		table.insert(m.shards, {
			part = wedge,
			rest = s.origin
				* CFrame.new(at - Vector3.new(0, size.Y * 0.5, 0))
				* CFrame.Angles(0, rng:NextNumber(0, 6.28), rng:NextNumber(-0.5, 0.5)),
			rise = rng:NextNumber(2.2, 9),
			spin = Vector3.new(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.3, 0.3)),
			out = at.Unit + Vector3.new(0, rng:NextNumber(0.1, 0.5), 0),
			size = size,
		})
	end
	return m
end

local function growLine(segments: { Segment }, wall: boolean, k: number, color: Color3, still: boolean)
	for _, s in segments do
		if s.wall ~= wall then
			continue
		end
		local u = if still then 1 else math.clamp((k - s.from) / math.max(s.to - s.from, 1e-3), 0, 1)
		if u <= 0 or k <= 0 then
			s.part.Transparency = 1
		else
			local tip = s.a:Lerp(s.b, u)
			local length = math.max((tip - s.a).Magnitude, 0.05)
			s.part.Size = Vector3.new(s.width, s.width * 0.5, length + s.width * 0.4)
			s.part.CFrame = CFrame.lookAt(s.a:Lerp(tip, 0.5), tip + Vector3.new(0, 0, 1e-4))
			s.part.Color = color
			s.part.Transparency = if still then 1 - k else 0
		end
	end
end

local function hideMythic(m: Mythic)
	if not m.shown then
		return
	end
	m.shown = false
	m.floorKey, m.wallKey = -1, -1
	m.embers.Rate = 0
	m.embers:Clear()
	m.folder.Parent = nil
	for _, s in m.segments do
		s.part.Transparency = 1
	end
	for _, shard in m.shards do
		shard.part.Transparency = 1
	end
end

local function stepMythic(c: Context)
	local m = mythics[c.scene]
	if m == nil then
		m = buildMythic(c.scene)
		mythics[c.scene] = m
	end
	local tl, t = c.timeline, c.t
	if not m.shown then
		m.shown = true
		m.folder.Parent = c.scene.root
	end
	local ember = R.Ember(tl, t)
	m.ember.Transparency = 1 - ember
	m.emberLight.Brightness = 2.4 * ember
	-- Lumière rouge qui passe par la glace fendue ; écrite seulement quand la fissure avance.
	local neon = ChestArenaRules.NeonColor(c.color:Lerp(LAVA, 0.8))
	local floor = math.floor(R.FloorCracks(tl, t) * 200 + 0.5) / 200
	if floor ~= m.floorKey then
		m.floorKey = floor
		growLine(m.segments, false, floor, neon, c.reduced)
	end
	local wall = math.floor(R.WallCracks(tl, t) * 200 + 0.5) / 200
	if wall ~= m.wallKey then
		m.wallKey = wall
		growLine(m.segments, true, wall, neon, c.reduced)
	end
	for index, shard in m.shards do
		local rise, age, out = R.Shard(tl, t, index, #m.shards)
		if c.reduced or rise <= 0 or out >= 1 or (c.low and index % 2 == 0) then
			shard.part.Transparency = 1
		else
			local turn = shard.spin * age
			local up = shard.rise * rise + shard.size.Y * 0.6 * rise
			shard.part.CFrame = (shard.rest + Vector3.new(0, up, 0) + shard.out * (16 * out))
				* CFrame.Angles(turn.X, turn.Y, turn.Z)
			shard.part.Transparency = 0.12 + 0.88 * out ^ 2
		end
	end
	local falling = t >= tl.openAt + 0.3 and c.effects ~= 2
	local rate = if not falling then 0 elseif c.low or c.effects == 1 then 6 else 14
	if m.embers.Rate ~= rate then
		m.embers.Rate = rate
	end
	if falling then
		m.embersPart.CFrame = CFrame.new(c.item + Vector3.new(0, 2.6, 0.6))
	end
end

-- ===== Divin : « la montagne s'ouvre » =====

local function rainbow(x: number): Color3
	local n = #RAINBOW - 1
	local at = math.clamp(x, 0, 1) * n
	local index = math.min(n, math.floor(at) + 1)
	return RAINBOW[index]:Lerp(RAINBOW[index + 1], at - (index - 1))
end

-- Un rideau : colonnes verticales qui se chevauchent le long d'une ligne ondulée (Beam face à la caméra).
local function addCurtain(
	d: Divine,
	spot: CFrame,
	holder: BasePart,
	count: number,
	depth: number,
	base: number,
	height: number,
	span: number,
	phase: number,
	hue: number
)
	for index = 1, count do
		local u = (index - 1) / (count - 1) -- 0 : gauche, 1 : droite
		local x = (u - 0.5) * span
		local z = depth + 45 * math.sin(u * 7 + phase) + 20 * math.sin(u * 17 + phase * 2)
		local low = Instance.new("Attachment")
		local high = Instance.new("Attachment")
		low.Parent = holder
		high.Parent = holder
		local tall = height * (0.75 + 0.25 * math.sin(u * 11 + phase * 3))
		local top = rainbow((u * 0.8 + hue) % 1)
		local beam = Instance.new("Beam")
		beam.Attachment0 = low
		beam.Attachment1 = high
		beam.FaceCamera = true
		beam.Segments = 10
		beam.LightEmission = 1
		beam.LightInfluence = 0
		local width = span / (count - 1) * 1.5
		beam.Width0 = width
		beam.Width1 = width * 1.25
		beam.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, GOLD),
			ColorSequenceKeypoint.new(0.22, GOLD:Lerp(top, 0.35)),
			ColorSequenceKeypoint.new(0.55, top),
			ColorSequenceKeypoint.new(1, rainbow((u * 0.8 + hue + 0.2) % 1)),
		})
		beam.Transparency = NumberSequence.new(1)
		beam.Enabled = false
		beam.Parent = holder
		table.insert(d.columns, {
			beam = beam,
			low = low,
			high = high,
			at = spot:PointToWorldSpace(Vector3.new(x, base, z)),
			height = tall,
			far = math.clamp(math.abs(u - 0.5) * 1.5 + (depth - 150) / 700, 0, 1),
			phase = phase + u * 9,
			edge = math.clamp((0.5 - math.abs(u - 0.5)) / 0.2, 0, 1), -- les bouts du rideau s'effacent
		})
	end
end

local function buildDivine(summit: Summit): Divine
	local folder = Instance.new("Folder")
	folder.Name = "StoryDivine"
	local d: Divine = { folder = folder, columns = {}, puffs = {}, shaded = false, shadow = {}, spot = summit.spot }
	for _, puff in summit.puffs do
		local at = summit.spot:PointToObjectSpace(puff.Position)
		table.insert(d.puffs, { part = puff, color = puff.Color, x = at.X, z = at.Z })
	end
	for side = 1, 2 do
		local wedge = Instance.new("WedgePart")
		wedge.Name = "MountainShadow"
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanQuery = false
		wedge.CanTouch = false
		wedge.CastShadow = false
		wedge.Material = Enum.Material.SmoothPlastic
		wedge.Color = SHADE
		wedge.Transparency = 1
		wedge.Size = Vector3.new(0.3, SHADOW_HALF, SHADOW_LONG)
		wedge.Parent = folder
		d.shadow[side] = wedge
	end
	local holder = part({ Name = "Aurora", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, folder)
	holder.CFrame = summit.spot
	addCurtain(d, summit.spot, holder, 44, 200, 26, 110, 640, 0.4, 0)
	addCurtain(d, summit.spot, holder, 36, 290, 60, 150, 900, 2.1, 0.35)
	addCurtain(d, summit.spot, holder, 26, 370, 100, 190, 1100, 4.2, 0.65)
	folder.Parent = summit.root
	return d
end

local function shade(d: Divine, progress: number?)
	if progress == nil then
		if d.shaded then
			d.shaded = false
			for _, puff in d.puffs do
				puff.part.Color = puff.color
			end
			for _, wedge in d.shadow do
				wedge.Transparency = 1
			end
		end
		return
	end
	d.shaded = true
	-- Silhouette de montagne (large au pied, pointue au loin) qui glisse de gauche à droite de l'image.
	local center = 330 - 660 * progress
	local y = ChestArena.Summit.cloudY - 2.1
	for side, wedge in d.shadow do
		-- Coin couché : angle droit au pied et au milieu, la pointe au loin (+Z du sommet).
		local way = if side == 1 then 1 else -1
		wedge.CFrame = d.spot
			* CFrame.fromMatrix(
				Vector3.new(center + way * SHADOW_HALF / 2, y, 10 + SHADOW_LONG / 2),
				Vector3.new(0, way, 0),
				Vector3.new(way, 0, 0),
				Vector3.new(0, 0, -1)
			)
		wedge.Transparency = 0.35 + 0.65 * math.abs(progress * 2 - 1) ^ 4
	end
	for _, puff in d.puffs do
		local v = math.clamp((puff.z - 10) / SHADOW_LONG, -0.2, 1.2)
		local half = SHADOW_HALF * (1 - v)
		local inside = math.clamp((half - math.abs(puff.x - center)) / 35, 0, 1)
		if v < 0 then
			inside *= math.clamp(1 + v * 5, 0, 1)
		end
		puff.part.Color = puff.color:Lerp(SHADE, 0.8 * inside)
	end
end

local function stepDivine(c: Context)
	local summit = c.summit
	if summit == nil or c.t < c.timeline.summitAt then
		return
	end
	local d = divines[summit.root]
	if d == nil then
		d = buildDivine(summit)
		divines[summit.root] = d
	end
	local tl, t = c.timeline, c.t
	if c.effects ~= 2 then
		shade(d, R.Shadow(tl, t))
	end
	local aurora = R.Aurora(tl, t)
	ArenaLight.SetSkyBlend(R.Sunrise(tl, t), ChestArenaRules.Ease("InOutSine", math.min(1, aurora * 1.6)))
	if aurora <= 0 then
		return
	end
	local clock = if c.reduced then 0 else c.clock
	local growing = aurora < 1
	local strength = if c.effects == 1 or c.low then 0.75 else 1
	for index, col in d.columns do
		if c.low and index % 2 == 0 then
			continue
		end
		local on = if c.reduced then ChestArenaRules.Ease("InOutSine", aurora) else R.AuroraColumn(aurora, col.far)
		if on <= 0 then
			continue
		end
		col.beam.Enabled = true
		-- Le rideau ondule lentement ; la lumière passe d'une colonne à l'autre.
		local sway = Vector3.new(
			6 * math.sin(clock * 0.35 + col.phase),
			3 * math.sin(clock * 0.5 + col.phase * 1.3),
			10 * math.sin(clock * 0.28 + col.phase * 0.8)
		)
		local tall = col.height * (0.35 + 0.65 * on)
		col.low.WorldPosition = col.at + sway
		col.high.WorldPosition = col.at + sway * 1.6 + Vector3.new(8 * math.sin(col.phase), tall, 0)
		local k = if growing or not c.reduced then 1 else 0
		if k == 1 then
			local shine = strength * on * col.edge * (0.75 + 0.25 * math.sin(clock * 0.9 + col.phase * 2.3))
			col.beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.16, 1 - 0.26 * shine),
				NumberSequenceKeypoint.new(0.4, 1 - 0.2 * shine),
				NumberSequenceKeypoint.new(0.72, 1 - 0.08 * shine),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
	end
end

-- ===== API =====

-- Construit d'avance, sous l'écran noir (aucun à-coup pendant la scène).
function ArenaStory.Prepare(scene: Scene, summit: Summit?, story: ChestStoryRules.Story)
	if story == "Mythic" then
		if mythics[scene] == nil then
			mythics[scene] = buildMythic(scene)
		end
	elseif story == "Divine" and summit and divines[summit.root] == nil then
		divines[summit.root] = buildDivine(summit)
	end
end

function ArenaStory.Step(c: Context)
	if c.story == "Mythic" then
		stepMythic(c)
	elseif c.story == "Divine" then
		stepDivine(c)
	end
end

-- Tout rangé (début et fin de scène, « Passer », coffre suivant). Le décor du sommet est détruit par ArenaScene.Hide.
function ArenaStory.Reset(scene: Scene)
	local m = mythics[scene]
	if m then
		hideMythic(m)
	end
	for _, d in divines do
		for _, col in d.columns do
			col.beam.Enabled = false
		end
	end
end

return ArenaStory
