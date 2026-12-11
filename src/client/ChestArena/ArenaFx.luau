--!strict
-- ArenaFx : effets de la nouvelle ouverture des coffres (DEC-160, storyboard plans 5 à 11) : colonne de lumière du couvercle, anneau de couleur au sol de l'escalier, aurore du Divin (2 Beams), explosion propre à chaque rareté (givre, étoile, spirale, pluie d'or, onde de choc et braises, prisme, implosion d'obsidienne), séquences spéciales sans avatar (braise, aurore, éclipse), ralenti des particules. Propriétaire : lead-luau-developer.
-- Piloté image par image par client/Controllers/ChestArenaController (aucune boucle ici). Tout est créé UNE fois sous
-- l'arène (Fx) puis réutilisé : 16 segments d'anneau, 1 colonne, 2 Beams, 2 émetteurs en plus de ceux de la scène.
-- Budget PS5 et mobile (Art Bible §55.3, storyboard §6) : une émission ≤ 60 particules (Config.Particles.maxBurst),
-- 12 rayons au plus (pièces de la scène), 2 Beams ; aurore coupée en qualité basse ; « Réduire les flashs » : couleurs,
-- jamais de blanc ; « Réduire les mouvements » : aucune orbite.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))

local ArenaScene = require(script.Parent:WaitForChild("ArenaScene"))

type Scene = ArenaScene.Scene

export type Fx = {
	folder: Folder,
	column: BasePart,
	wave: { BasePart },
	auroraPart: BasePart,
	aurora: { Beam },
	auroraAttachments: { Attachment },
	burstAttachment: Attachment, -- émission dirigée (spirale de l'Épique)
	ember: ParticleEmitter, -- braises qui montent (Mythique)
	implodeHolder: BasePart, -- sphère invisible : éclats aspirés vers le centre (Limited)
	implode: ParticleEmitter,
	pending: { { at: number, count: number, angle: number } }, -- émissions différées (spirale)
	clock: number,
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local WAVE_SEGMENTS = 16
local TAU = 2 * math.pi

local ArenaFx = {}

local cache: { [Scene]: Fx } = setmetatable({}, { __mode = "k" }) :: any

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

local function emitter(parent: Instance, name: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = SPARKLE
	e.Rate = 0
	e.Enabled = true
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = parent
	return e
end

local function build(scene: Scene): Fx
	local folder = Instance.new("Folder")
	folder.Name = "StoryFx"
	local column = part({
		Name = "LightColumn",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(18, 1.2, 1.2),
		Material = Enum.Material.Neon,
		Color = ChestArena.Neutral,
		Transparency = 1,
	}, folder)
	local wave: { BasePart } = {}
	for index = 1, WAVE_SEGMENTS do
		table.insert(
			wave,
			part({
				Name = `Wave{index}`,
				Size = Vector3.new(0.3, 0.06, 1),
				Material = Enum.Material.Neon,
				Transparency = 1,
			}, folder)
		)
	end
	-- Aurore : 2 Beams ondulants au plafond (Divin).
	local auroraPart = part({ Name = "Aurora", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, folder)
	local attachments: { Attachment } = {}
	for index = 1, 4 do
		local a = Instance.new("Attachment")
		a.Name = `Aurora{index}`
		a.Parent = auroraPart
		table.insert(attachments, a)
	end
	local colors = ChestArena.Cycles.Divine.colors
	local keys: { ColorSequenceKeypoint } = {}
	for index, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / math.max(#colors - 1, 1), color))
	end
	local beams: { Beam } = {}
	for index = 1, 2 do
		local beam = Instance.new("Beam")
		beam.Name = `AuroraBeam{index}`
		beam.Attachment0 = attachments[index * 2 - 1]
		beam.Attachment1 = attachments[index * 2]
		beam.Color = ColorSequence.new(keys)
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.FaceCamera = true
		beam.Segments = 24
		beam.Width0 = 3
		beam.Width1 = 3
		beam.Transparency = NumberSequence.new(1)
		beam.Enabled = false
		beam.Parent = auroraPart
		table.insert(beams, beam)
	end
	local burstAttachment = Instance.new("Attachment")
	burstAttachment.Name = "BurstDir"
	burstAttachment.Parent = scene.fxPart
	local ember = emitter(scene.fxPart, "Embers")
	ember.Acceleration = Vector3.new(0, 7, 0)
	ember.Drag = 1.5
	ember.Speed = NumberRange.new(1.5, 4)
	ember.Lifetime = NumberRange.new(1.2, 1.8)
	ember.Color = ColorSequence.new(Color3.fromHex("FFB347"), Color3.fromHex("E8402A"))
	local implodeHolder = part({
		Name = "Implode",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(9, 9, 9),
		Transparency = 1,
	}, folder)
	local implode = emitter(implodeHolder, "Implode")
	implode.Shape = Enum.ParticleEmitterShape.Sphere
	implode.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	implode.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	implode.Speed = NumberRange.new(18, 22)
	implode.Lifetime = NumberRange.new(0.2, 0.25)
	implode.Color = ColorSequence.new(Color3.fromHex("2A1E46"), Color3.fromHex("9B5CFF"))
	implode.LightEmission = 0.6
	folder.Parent = scene.root
	return {
		folder = folder,
		column = column,
		wave = wave,
		auroraPart = auroraPart,
		aurora = beams,
		auroraAttachments = attachments,
		burstAttachment = burstAttachment,
		ember = ember,
		implodeHolder = implodeHolder,
		implode = implode,
		pending = {},
		clock = 0,
	}
end

function ArenaFx.Get(scene: Scene): Fx
	local fx = cache[scene]
	if fx and fx.folder.Parent ~= nil then
		return fx
	end
	local created = build(scene)
	cache[scene] = created
	return created
end

-- Tout éteint (début d'une ouverture, coffre suivant d'un lot, fermeture).
function ArenaFx.Reset(fx: Fx, scene: Scene)
	fx.column.Transparency = 1
	for _, seg in fx.wave do
		seg.Transparency = 1
	end
	for _, beam in fx.aurora do
		beam.Enabled = false
	end
	fx.ember.Rate = 0
	fx.ember:Clear()
	fx.implode:Clear()
	table.clear(fx.pending)
	for _, e in { scene.burstEmitter, scene.chestEmitter, fx.ember, fx.implode } do
		e.TimeScale = 1
	end
end

-- ===== Colonne de lumière (plan 5) =====

-- Colonne qui jaillit du coffre jusqu'au plafond : `alpha` 0..1 (0 = invisible), couleur de la marche en cours.
function ArenaFx.Column(fx: Fx, base: Vector3, color: Color3, alpha: number, pulse: number)
	local a = math.clamp(alpha, 0, 1)
	if a <= 0.001 then
		fx.column.Transparency = 1
		return
	end
	local height = 18
	local width = 1.2 * (0.85 + 0.15 * pulse)
	fx.column.Size = Vector3.new(height, width, width)
	fx.column.CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	-- Planche du 2026-12-11 : colonne moins opaque et Neon retenu (elle blanchissait le centre de l'image).
	fx.column.Color = ChestArenaRules.NeonColor(color)
	fx.column.Transparency = 1 - a * ChestArena.Lighting.ColumnOpacity
end

-- ===== Anneau de couleur au sol (plan 7, chaque marche ; onde de choc du Mythique) =====

-- Anneau de `radius` studs autour de `center` (au sol), couleur et opacité 0..1. Segments réutilisés.
function ArenaFx.Wave(fx: Fx, center: Vector3, radius: number, color: Color3, alpha: number)
	local a = math.clamp(alpha, 0, 1)
	local n = #fx.wave
	for index, seg in fx.wave do
		if a <= 0.001 or radius <= 0.05 then
			seg.Transparency = 1
		else
			local angle = (index / n) * TAU
			local length = TAU * radius / n + 0.05
			seg.Size = Vector3.new(0.35, 0.06, length)
			seg.CFrame = CFrame.new(center + Vector3.new(math.sin(angle) * radius, 0.06, math.cos(angle) * radius))
				* CFrame.Angles(0, angle + math.pi / 2, 0)
			seg.Color = color
			seg.Transparency = 1 - a
		end
	end
end

-- ===== Aurore (Divin : explosion, séquence spéciale) =====

-- `level` 0..1 (opacité), `descend` 0..1 (l'aurore balaie le plafond puis descend sur l'objet), `clock` : ondulation.
function ArenaFx.Aurora(fx: Fx, ceiling: Vector3, target: Vector3, level: number, descend: number, clock: number)
	local on = level > 0.01
	for index, beam in fx.aurora do
		beam.Enabled = on
		if on then
			local sway = math.sin(clock * 1.3 + index) * 3
			beam.CurveSize0 = 4 * math.sin(clock * 0.9 + index * 1.7)
			beam.CurveSize1 = -4 * math.sin(clock * 0.7 + index)
			beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.2, 1 - 0.7 * level),
				NumberSequenceKeypoint.new(0.8, 1 - 0.7 * level),
				NumberSequenceKeypoint.new(1, 1),
			})
			local k = math.clamp(descend, 0, 1)
			local spread = 14 * (1 - 0.8 * k)
			local high = ceiling + Vector3.new(0, 0, (index - 1.5) * 4 + sway)
			local center = high:Lerp(target + Vector3.new(0, 1.5, 0), k)
			fx.auroraAttachments[index * 2 - 1].WorldPosition = center + Vector3.new(-spread, 0, 0)
			fx.auroraAttachments[index * 2].WorldPosition = center + Vector3.new(spread, 0, 0)
			beam.Width0 = 3 * (1 - 0.6 * k)
			beam.Width1 = 3 * (1 - 0.6 * k)
		end
	end
end

-- ===== Explosion propre à chaque rareté (plan 10) =====

local function recolor(e: ParticleEmitter, from: Color3, to: Color3)
	e.Color = ColorSequence.new(from, to)
end

-- Règle l'émetteur d'explosion pour une recette, puis émet `count` particules (déjà réduites par l'appelant).
-- `soft` (« Réduire les flashs ») : pas de cœur blanc. Retourne vrai si l'anneau au sol doit partir (givre, onde).
function ArenaFx.Burst(
	fx: Fx,
	scene: Scene,
	recipe: string,
	color: Color3,
	count: number,
	center: Vector3,
	soft: boolean
): boolean
	local e = scene.burstEmitter
	scene.fxPart.CFrame = CFrame.new(center)
	local core = if soft then color else Color3.new(1, 1, 1)
	e.Acceleration = Vector3.zero
	e.Drag = 3
	e.SpreadAngle = Vector2.new(180, 180)
	e.Speed = NumberRange.new(8, 14)
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Orientation = Enum.ParticleOrientation.FacingCamera
	e.LightEmission = 1
	e.Squash = NumberSequence.new(0)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	recolor(e, core, color)
	local ring = false
	if recipe == "Frost" then
		-- Petite gerbe de flocons + anneau de givre au sol.
		e.Speed = NumberRange.new(5, 9)
		e.Acceleration = Vector3.new(0, -6, 0)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) })
		ring = true
	elseif recipe == "Star" then
		-- Éclats de glace bleue qui partent en ligne droite (traits).
		e.Speed = NumberRange.new(18, 24)
		e.Drag = 1
		e.Lifetime = NumberRange.new(0.35, 0.55)
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(-1.5)
	elseif recipe == "Spiral" then
		-- Spirale montante à 2 bras : 6 émissions dirigées en 0,3 s (Step).
		local per = math.max(1, count // 6)
		for k = 0, 5 do
			table.insert(fx.pending, { at = fx.clock + k * 0.05, count = per, angle = k * math.rad(60) })
		end
		e.Acceleration = Vector3.new(0, 6, 0)
		e.SpreadAngle = Vector2.new(12, 12)
		e.Speed = NumberRange.new(7, 10)
		return false
	elseif recipe == "Gold" then
		-- Pluie de paillettes d'or qui retombe.
		e.Speed = NumberRange.new(14, 20)
		e.SpreadAngle = Vector2.new(60, 60)
		e.Acceleration = Vector3.new(0, -24, 0)
		e.Drag = 0.5
		e.Lifetime = NumberRange.new(1.2, 1.6)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.1) })
	elseif recipe == "Shock" then
		-- Onde de choc rouge au sol + braises qui montent.
		e.Speed = NumberRange.new(3, 6)
		e.Acceleration = Vector3.new(0, 8, 0)
		e.Lifetime = NumberRange.new(1.2, 1.8)
		recolor(e, Color3.fromHex("FFB347"), color)
		ring = true
	elseif recipe == "Prism" then
		-- Paillettes pastel (les rayons arc-en-ciel tournent, l'aurore ondule : contrôleur).
		local colors = ChestArena.Cycles.Divine.colors
		local keys: { ColorSequenceKeypoint } = {}
		for index, c in colors do
			table.insert(keys, ColorSequenceKeypoint.new((index - 1) / math.max(#colors - 1, 1), c))
		end
		e.Color = ColorSequence.new(keys)
		e.Speed = NumberRange.new(6, 12)
	elseif recipe == "Eclipse" then
		-- Explosion après l'implosion : éclats d'obsidienne aux reflets caméléon.
		local colors = ChestArena.Cycles.Limited.colors
		e.Color = ColorSequence.new(colors[1], colors[2])
		e.Speed = NumberRange.new(12, 18)
		e.LightEmission = 0.7
	end
	if count > 0 and recipe ~= "Spiral" then
		e:Emit(count)
	end
	return ring
end

-- Implosion du Limited (0,2 s avant l'explosion) : éclats aspirés vers l'objet.
function ArenaFx.Implode(fx: Fx, center: Vector3, count: number)
	fx.implodeHolder.CFrame = CFrame.new(center)
	if count > 0 then
		fx.implode:Emit(count)
	end
end

-- Braises continues (séquence spéciale du Mythique) : débit par seconde (0 = arrêt).
function ArenaFx.Embers(fx: Fx, rate: number)
	fx.ember.Rate = math.max(0, rate)
end

-- Ralenti : vitesse des particules (Config.SlowmoScale .. 1 ; 0 = arrêt sur image).
function ArenaFx.SetTimeScale(fx: Fx, scene: Scene, k: number)
	local value = math.clamp(k, 0, 1)
	for _, e in { scene.burstEmitter, scene.chestEmitter, fx.ember, fx.implode } do
		if math.abs(e.TimeScale - value) > 0.01 then
			e.TimeScale = value
		end
	end
end

-- Émissions différées (spirale) ; `dt` en temps des effets (ralenti compris).
function ArenaFx.Step(fx: Fx, scene: Scene, dt: number)
	fx.clock += dt
	if #fx.pending == 0 then
		return
	end
	local e = scene.burstEmitter
	for index = #fx.pending, 1, -1 do
		local entry = fx.pending[index]
		if fx.clock >= entry.at then
			table.remove(fx.pending, index)
			-- Deux bras opposés : l'émetteur suit l'orientation de la pièce fxPart (vers le haut, tournée).
			local up = scene.fxPart.CFrame
			for arm = 0, 1 do
				local a = entry.angle + arm * math.pi
				scene.fxPart.CFrame = CFrame.new(up.Position)
					* CFrame.Angles(math.rad(35) * math.cos(a), 0, math.rad(35) * math.sin(a))
				e.EmissionDirection = Enum.NormalId.Top
				e:Emit(math.max(1, entry.count // 2))
			end
			scene.fxPart.CFrame = CFrame.new(up.Position)
			e.EmissionDirection = Enum.NormalId.Top
		end
	end
	if #fx.pending == 0 then
		e.SpreadAngle = Vector2.new(180, 180)
	end
end

-- ===== Séquences spéciales sans avatar (plan 11, repli validé : braise, aurore, éclipse) =====

-- Les rayons de la scène servent d'orbiteurs (12 pièces réutilisées) : braises (Mythique), paillettes pastel (Divin),
-- éclats d'obsidienne (Limited). `x` : 0..1 dans la séquence ; `hit` : 0..1 après le coup final (convergence).
function ArenaFx.Orbiters(
	scene: Scene,
	recipe: string,
	center: Vector3,
	x: number,
	clock: number,
	color: Color3,
	reduced: boolean
)
	local rays = scene.rays
	local n = #rays
	local k = math.clamp(x, 0, 1)
	-- Entrée (0..0,25), tour (0,25..0,8), convergence sur l'objet (0,8..1).
	local appear = math.clamp(k / 0.25, 0, 1)
	local converge = math.clamp((k - 0.8) / 0.2, 0, 1)
	for index, ray in rays do
		if k <= 0 or k >= 1 then
			ray.Transparency = 1
		else
			local phase = (index / n) * TAU
			local spin = if reduced then 0 else clock * (if recipe == "Eclipse" then 2.4 else 1.6)
			local radius = (if recipe == "Shock" then 2.2 else 2.8) * (1 - converge)
			local rise = if recipe == "Shock" then -1.2 + 2.8 * k else (if recipe == "Prism" then 1.2 - 1.2 * k else 0)
			local wobble = if recipe == "Eclipse" then 0.4 * math.sin(clock * 5 + index) else 0
			local at = center
				+ Vector3.new(
					math.cos(phase + spin) * radius,
					rise + wobble + 0.3 * math.sin(phase * 2 + clock * 3),
					math.sin(phase + spin) * radius
				)
			local size = if recipe == "Eclipse" then 0.45 else 0.22
			ray.Size = Vector3.new(size, size, size * (if recipe == "Eclipse" then 2.2 else 1))
			ray.CFrame = CFrame.lookAt(at, center)
			if recipe == "Prism" then
				local colors = ChestArena.Cycles.Divine.colors
				ray.Color = colors[(index - 1) % #colors + 1]
			elseif recipe == "Eclipse" then
				ray.Color = Color3.fromHex("1A1622"):Lerp(color, 0.25 + 0.25 * math.sin(clock * 4 + index))
			else
				ray.Color = Color3.fromHex("FFB347"):Lerp(color, (index % 3) / 3)
			end
			ray.Transparency = 1 - appear * (1 - 0.3 * converge)
		end
	end
end

return ArenaFx
