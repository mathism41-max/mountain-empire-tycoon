--!strict
-- ChestAura : brillance du coffre posé dans l'arène, qui monte avec sa rareté (créateur, 2026-12-11 : « de la brillance, des effets, une aura de coffre pour les plus rares ») : scintillement des ferrures, étincelles, paillettes, braises, plumes de lumière, éclats de cristal, aura (Highlight) qui pulse, lumière douce, rayons doux du Divin ; teintes irisées des pièces MET_ColorCycle (nacre du Divin, caméléon du Limited). Propriétaire : lead-luau-developer.
-- Piloté image par image par client/Controllers/ChestArenaController (aucune boucle ici). Valeurs : Config/ChestArena
-- (Aura, AuraBudget, SkinCycles) ; calculs purs : Utilities/ChestArenaRules (AuraPhase, AuraRates, AuraGlow,
-- AuraPulse, SkinCycleColor), testés par tests/unit/ChestArena.spec.
-- Tout est créé UNE fois par coffre (à sa première image) puis réutilisé : au plus 3 émetteurs de couche (+1 pour les
-- ferrures du couvercle), 1 Highlight, 1 PointLight sans ombre, 5 Beams (Divin). Visible dès que le coffre touche le
-- socle, plus fort à l'ouverture. Budget : Config.AuraBudget.maxAlive particules vivantes par coffre.
-- Réglages : effets Désactivés = rien ; Réduits = particules × reducedFactor ; qualité basse = particules ×
-- lowFactor, ni lumière ni rayons ; « Réduire les mouvements » = aucune particule, aura et teintes figées, rayons
-- immobiles ; « Réduire les flashs » = pulsation et montée d'ouverture adoucies.
-- Révélation (Play 2 du 2026-12-11, gros plan) : lumière d'appoint blanc chaud devant la caisse (SpotLight sans ombre,
-- Config.RevealLight) pour que bois et métal restent lisibles dans la phase sombre, et pièces Neon de la peau (hors lit
-- Glow, piloté par ArenaScene.LightChest) assombries : l'objet reste la vedette. Montée douce (aucun flash).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("ChestArena"))

local ArenaScene = require(script.Parent:WaitForChild("ArenaScene"))

type ChestRig = ArenaScene.ChestRig
type AuraSpec = ChestArena.AuraSpec
type AuraLayer = ChestArena.AuraLayer

export type AuraState = {
	phase: Types.AuraPhase,
	clock: number, -- horloge des pulsations et des teintes (s)
	reduced: boolean, -- « Réduire les mouvements »
	soft: boolean, -- « Réduire les flashs »
	effects: number, -- 0 Complets, 1 Réduits, 2 Désactivés
	low: boolean, -- mode performance
	reveal: number, -- 0..1 : révélation (ChestArenaRules.RevealLevel)
}

type Aura = {
	spec: AuraSpec?,
	holder: BasePart, -- Part invisible à la boîte du coffre (couvercle fermé), suit le pivot du coffre
	offset: CFrame,
	emitters: { { ParticleEmitter } }, -- par couche (ferrures : caisse et couvercle)
	rates: { number },
	highlight: Highlight?,
	light: PointLight?,
	rays: { Beam },
	rayEnds: { Attachment },
	rayOrigin: Vector3,
	rayLevel: number,
	fillT: number,
	outlineT: number,
	cycleAt: number,
	on: boolean,
	fill: SpotLight,
	neon: { BasePart }, -- pièces Neon de la peau hors lit et hors teintes animées
	neonColors: { Color3 },
	dim: number, -- dernier niveau de révélation appliqué aux pièces Neon
}

local METALS: { [Enum.Material]: boolean } = {
	[Enum.Material.Metal] = true,
	[Enum.Material.Foil] = true,
	[Enum.Material.DiamondPlate] = true,
	[Enum.Material.CorrodedMetal] = true,
}
local CYCLE_GAP = 1 / 20 -- teintes : 20 fois par seconde (cycle de 7 à 9 s : aucun saut visible)
local RATE_EPS = 0.05
local R = ChestArenaRules

local ChestAura = {}

local cache: { [ChestRig]: Aura } = setmetatable({}, { __mode = "k" }) :: any

-- ===== Construction =====

local function sequence(colors: { Color3 }): ColorSequence
	if #colors <= 1 then
		return ColorSequence.new(colors[1] or Color3.new(1, 1, 1))
	end
	local keys: { ColorSequenceKeypoint } = {}
	for index, color in colors do
		table.insert(keys, ColorSequenceKeypoint.new((index - 1) / (#colors - 1), color))
	end
	return ColorSequence.new(keys)
end

local function makeEmitter(l: AuraLayer, parent: Instance, surface: boolean): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = `MET_Aura{l.name}`
	e.Texture = l.texture
	e.Rate = 0
	e.Enabled = true
	e.LightEmission = l.lightEmission
	e.LightInfluence = 0
	e.Lifetime = NumberRange.new(l.lifeMin, l.lifeMax)
	e.Speed = NumberRange.new(l.speedMin, l.speedMax)
	e.SpreadAngle = Vector2.new(l.spread, l.spread)
	e.EmissionDirection = Enum.NormalId.Top
	e.Acceleration = Vector3.new(0, l.accelY, 0)
	e.Drag = l.drag
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-l.rotSpeed, l.rotSpeed)
	e.ZOffset = l.zOffset
	-- Apparition douce, plein, extinction (aucun pop) ; taille au hasard entre sizeMin et sizeMax (enveloppe).
	local mid = (l.sizeMin + l.sizeMax) / 2
	local env = (l.sizeMax - l.sizeMin) / 2
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, mid * 0.3, env * 0.3),
		NumberSequenceKeypoint.new(0.35, mid, env),
		NumberSequenceKeypoint.new(1, mid * l.sizeEnd, env * l.sizeEnd),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, l.transparency),
		NumberSequenceKeypoint.new(0.7, l.transparency + (1 - l.transparency) * 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Color = sequence(l.colors)
	if surface then
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	end
	e.Parent = parent
	return e
end

-- Ferrures : la plus grande pièce Metal / Foil de la caisse et celle du couvercle (le scintillement suit le
-- couvercle qui s'ouvre). Aucune : la boîte du coffre.
local function metalParts(rig: ChestRig): { BasePart }
	local lid = rig.lid
	local best: { [string]: BasePart } = {}
	local volume: { [string]: number } = {}
	for _, d in rig.model:GetDescendants() do
		if
			d:IsA("BasePart")
			and d.Transparency < 1
			and (METALS[d.Material] or d:GetAttribute("MET_WasMetal") == true)
		then
			local slot = if lid and d:IsDescendantOf(lid) then "Lid" else "Base"
			local v = d.Size.X * d.Size.Y * d.Size.Z
			if v > (volume[slot] or 0) then
				volume[slot] = v
				best[slot] = d
			end
		end
	end
	local out: { BasePart } = {}
	for _, slot in { "Base", "Lid" } do
		local p = best[slot]
		if p then
			table.insert(out, p)
		end
	end
	return out
end

local function build(rig: ChestRig): Aura
	local spec = ChestArena.Aura[rig.rarity]
	local size = rig.metrics.size
	local holder = Instance.new("Part")
	holder.Name = `MET_ChestAura_{rig.rarity}`
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(math.max(size.X, 0.2), math.max(size.Y, 0.2), math.max(size.Z, 0.2))
	local offset = CFrame.new(rig.boxCenter)
	holder.CFrame = rig.model:GetPivot() * offset
	local aura: Aura = {
		spec = spec,
		holder = holder,
		offset = offset,
		emitters = {},
		rates = {},
		highlight = nil,
		light = nil,
		rays = {},
		rayEnds = {},
		rayOrigin = Vector3.new(0, size.Y * 0.15, size.Z * 0.25),
		rayLevel = -1,
		fillT = 1,
		outlineT = 1,
		cycleAt = -math.huge,
		on = false,
		fill = Instance.new("SpotLight"),
		neon = {},
		neonColors = {},
		dim = 0,
	}
	-- Lumière d'appoint : devant la caisse (façade vers -Z), un peu au-dessus, tournée vers son centre.
	local r = ChestArena.RevealLight
	local fillAt = Instance.new("Attachment")
	fillAt.Name = "RevealFill"
	fillAt.CFrame = CFrame.lookAt(Vector3.new(0, r.up, -(size.Z / 2 + r.distance)), Vector3.zero)
	fillAt.Parent = holder
	local fill = aura.fill
	fill.Name = "MET_RevealFill"
	fill.Face = Enum.NormalId.Front
	fill.Color = r.color
	fill.Range = r.range
	fill.Angle = r.angle
	fill.Brightness = 0
	fill.Shadows = false
	fill.Enabled = false
	fill.Parent = fillAt
	local skip: { [BasePart]: boolean } = {}
	for _, g in rig.glow do
		skip[g] = true
	end
	for _, c in rig.cycles do
		skip[c] = true
	end
	for _, d in rig.model:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Transparency < 1 and not skip[d] then
			table.insert(aura.neon, d)
			table.insert(aura.neonColors, d.Color)
		end
	end
	if spec then
		local center = Instance.new("Attachment")
		center.Name = "AuraCenter"
		center.Parent = holder
		local metals = metalParts(rig)
		for index, l in spec.layers do
			local list: { ParticleEmitter } = {}
			if l.source == "Metal" and #metals > 0 then
				for _, p in metals do
					table.insert(list, makeEmitter(l, p, true))
				end
			elseif l.source == "Center" then
				table.insert(list, makeEmitter(l, center, false))
			else
				table.insert(list, makeEmitter(l, holder, true))
			end
			aura.emitters[index] = list
			aura.rates[index] = 0
		end
		local g = spec.glow
		if g then
			local h = Instance.new("Highlight")
			h.Name = "MET_ChestAura"
			h.DepthMode = Enum.HighlightDepthMode.Occluded
			h.FillColor = g.fill
			h.OutlineColor = g.outline
			h.FillTransparency = 1
			h.OutlineTransparency = 1
			h.Enabled = false
			h.Adornee = rig.model
			h.Parent = rig.model
			aura.highlight = h
		end
		local lightSpec = spec.light
		if lightSpec then
			local light = Instance.new("PointLight")
			light.Name = "AuraLight"
			light.Color = lightSpec.color
			light.Range = lightSpec.range
			light.Brightness = 0
			light.Shadows = false
			light.Parent = holder
			aura.light = light
		end
		local raySpec = spec.rays
		if raySpec then
			local origin = Instance.new("Attachment")
			origin.Name = "RayOrigin"
			origin.Position = aura.rayOrigin
			origin.Parent = holder
			for index = 1, raySpec.count do
				local finish = Instance.new("Attachment")
				finish.Name = `RayEnd{index}`
				finish.Position = aura.rayOrigin + Vector3.new(0, raySpec.length, 0)
				finish.Parent = holder
				local beam = Instance.new("Beam")
				beam.Name = `AuraRay{index}`
				beam.Attachment0 = origin
				beam.Attachment1 = finish
				beam.FaceCamera = true
				beam.Segments = 1
				beam.Width0 = raySpec.width0
				beam.Width1 = raySpec.width1
				beam.LightEmission = raySpec.lightEmission
				beam.LightInfluence = 0
				beam.Transparency = NumberSequence.new(1)
				beam.Enabled = false
				beam.Parent = holder
				table.insert(aura.rays, beam)
				table.insert(aura.rayEnds, finish)
			end
		end
	end
	holder.Parent = rig.model.Parent
	return aura
end

local function get(rig: ChestRig): Aura
	local existing = cache[rig]
	if existing and existing.holder.Parent ~= nil then
		return existing
	end
	local aura = build(rig)
	cache[rig] = aura
	return aura
end

-- ===== Image par image =====

local function setRates(aura: Aura, rates: { number })
	for index, list in aura.emitters do
		local rate = (rates[index] or 0) / math.max(#list, 1)
		local last = aura.rates[index] or 0
		if math.abs(rate - last) > RATE_EPS or (rate == 0 and last ~= 0) then
			aura.rates[index] = rate
			for _, e in list do
				e.Rate = rate
			end
		end
	end
end

local function cycleColors(rig: ChestRig, aura: Aura, clock: number, reduced: boolean, force: boolean)
	if #rig.cycles == 0 or (clock - aura.cycleAt < CYCLE_GAP and not force) then
		return
	end
	aura.cycleAt = clock
	for index, p in rig.cycles do
		local color = R.SkinCycleColor(rig.cycleKeys[index], clock, reduced)
		if color then
			p.Color = if aura.dim > 0 then R.RevealDim(color, aura.dim) else color
		end
	end
end

-- Révélation : lumière d'appoint et pièces Neon assombries (écrites seulement quand le niveau change).
local function stepReveal(aura: Aura, spec: AuraSpec?, level: number): boolean
	local k = math.clamp(level, 0, 1)
	local brightness = ChestArena.RevealLight.brightness * (if spec and spec.fill then spec.fill else 1) * k
	if math.abs(aura.fill.Brightness - brightness) > 0.01 or (brightness == 0 and aura.fill.Enabled) then
		aura.fill.Brightness = brightness
		aura.fill.Enabled = brightness > 0
	end
	if math.abs(k - aura.dim) < 0.01 and not (k == 0 and aura.dim ~= 0) then
		return false
	end
	aura.dim = k
	for index, p in aura.neon do
		p.Color = R.RevealDim(aura.neonColors[index], k)
	end
	return true
end

local function stepGlow(aura: Aura, spec: AuraSpec, state: AuraState, off: boolean)
	local h = aura.highlight
	local g = spec.glow
	if h == nil or g == nil then
		return
	end
	local fillT, outlineT = 1, 1
	if not off then
		fillT, outlineT = R.AuraGlow(g, state.phase, state.clock, state.soft, state.reduced)
	end
	local visible = fillT < 0.995 or outlineT < 0.995
	if h.Enabled ~= visible then
		h.Enabled = visible
	end
	if not visible then
		return
	end
	if math.abs(fillT - aura.fillT) > 0.004 or math.abs(outlineT - aura.outlineT) > 0.004 then
		aura.fillT, aura.outlineT = fillT, outlineT
		h.FillTransparency = fillT
		h.OutlineTransparency = outlineT
	end
	local cycle = R.SkinCycleColor(g.cycle, state.clock, state.reduced)
	if cycle then
		h.OutlineColor = g.outline:Lerp(cycle, 0.6)
		h.FillColor = g.fill:Lerp(cycle, g.cycleFill)
	end
end

local function stepLight(aura: Aura, spec: AuraSpec, state: AuraState, off: boolean)
	local light = aura.light
	local l = spec.light
	if light == nil or l == nil then
		return
	end
	local brightness = 0
	if not off and not state.low then
		local g = spec.glow
		local pulse = if g then R.AuraPulse(g.period, g.depth, state.clock, state.soft, state.reduced) else 1
		local open = math.clamp(state.phase.open, 0, 1)
		brightness = (l.idle + (l.open - l.idle) * open) * math.clamp(state.phase.posed, 0, 1) * pulse
	end
	if math.abs(light.Brightness - brightness) > 0.01 then
		light.Brightness = brightness
	end
end

local function stepRays(aura: Aura, spec: AuraSpec, state: AuraState, off: boolean)
	local r = spec.rays
	if r == nil or #aura.rays == 0 then
		return
	end
	local posed = math.clamp(state.phase.posed, 0, 1)
	local show = not off and not state.low and posed > 0
	local level = 0
	if show then
		local open = math.clamp(state.phase.open, 0, 1)
		local boost = if state.soft then 0.25 else 0.5
		level = posed * (0.5 + boost * open)
	end
	if math.abs(level - aura.rayLevel) > 0.02 then
		aura.rayLevel = level
		local t = 1 - (1 - r.transparency) * level
		local seq = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, t),
			NumberSequenceKeypoint.new(0.65, t + (1 - t) * 0.5),
			NumberSequenceKeypoint.new(1, 1),
		})
		for _, beam in aura.rays do
			beam.Transparency = seq
			beam.Enabled = level > 0
		end
	end
	if level <= 0 then
		return
	end
	-- Éventail derrière le coffre, qui se balance lentement (InOut Sine) ; figé avec « Réduire les mouvements ».
	local n = #aura.rays
	local sway = if state.reduced then 0 else r.swayDeg
	local cycle = R.SkinCycleColor(r.cycle, state.clock, state.reduced)
	for index, finish in aura.rayEnds do
		local share = if n > 1 then (index - 1) / (n - 1) else 0.5
		local deg = -r.spreadDeg / 2
			+ r.spreadDeg * share
			+ sway * math.sin(2 * math.pi * state.clock / r.period + index)
		local a = math.rad(deg)
		local dir = Vector3.new(math.sin(a), math.cos(a), 0.35).Unit
		local length = r.length * (if index % 2 == 0 then 0.75 else 1)
		finish.Position = aura.rayOrigin + dir * length
		if cycle then
			-- Chaque rayon décalé dans le cycle : éventail irisé.
			local own = R.SkinCycleColor(r.cycle, state.clock + index * 1.3, state.reduced) or cycle
			aura.rays[index].Color = ColorSequence.new(own)
		end
	end
end

-- Éclat du coffre posé (à appeler à chaque image pendant la scène, après sa pose).
function ChestAura.Step(rig: ChestRig, state: AuraState)
	local aura = get(rig)
	aura.holder.CFrame = rig.model:GetPivot() * aura.offset
	local dimmed = stepReveal(aura, aura.spec, state.reveal)
	cycleColors(rig, aura, state.clock, state.reduced, dimmed)
	local spec = aura.spec
	if spec == nil then
		return
	end
	local off = state.effects == 2
	aura.on = state.phase.posed > 0
	setRates(aura, R.AuraRates(spec, state.phase, state.effects, state.low, state.reduced))
	stepGlow(aura, spec, state, off)
	stepLight(aura, spec, state, off)
	stepRays(aura, spec, state, off)
end

-- Éteint tout (coffre rangé, envol d'un lot, fin de la scène) ; particules en vol effacées.
function ChestAura.Off(rig: ChestRig)
	local aura = cache[rig]
	if aura == nil then
		return
	end
	aura.on = false
	for index, list in aura.emitters do
		aura.rates[index] = 0
		for _, e in list do
			e.Rate = 0
			e:Clear()
		end
	end
	local h = aura.highlight
	if h then
		h.Enabled = false
	end
	aura.fillT, aura.outlineT = 1, 1
	local light = aura.light
	if light then
		light.Brightness = 0
	end
	aura.rayLevel = -1
	for _, beam in aura.rays do
		beam.Enabled = false
	end
	stepReveal(aura, nil, 0)
end

-- Journal de la révélation (Studio, MET_DebugArena) : état de la lumière d'appoint et des pièces Neon.
function ChestAura.Debug(rig: ChestRig): { [string]: any }?
	local aura = cache[rig]
	if aura == nil then
		return nil
	end
	local fill = aura.fill
	local at = fill.Parent
	local h = aura.highlight
	return {
		fillEnabled = fill.Enabled,
		fillBrightness = fill.Brightness,
		fillRange = fill.Range,
		fillAt = if at and at:IsA("Attachment") then at.WorldPosition else nil,
		neon = #aura.neon,
		dim = aura.dim,
		light = if aura.light then aura.light.Brightness else nil,
		highlight = if h and h.Enabled then `{h.FillTransparency}/{h.OutlineTransparency}` else "off",
	}
end

function ChestAura.OffAll()
	for rig in cache do
		ChestAura.Off(rig)
	end
end

return ChestAura
