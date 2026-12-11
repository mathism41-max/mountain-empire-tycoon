--!strict
-- RarityFx : pose et anime, CÔTÉ CLIENT, l'échelle d'effets par rareté (DEC-149) sur n'importe quel objet porté ou suivi : éclats, lueur qui pulse, étincelles, braises, traînée, aurore Divine. Module commun réutilisable par toute la collection. Propriétaire : lead-luau-developer.
--
-- Utilisation :
--   local handle = RarityFx.Attach(host, rarity)   -- nil si la rareté n'a aucun effet
--   RarityFx.Detach(handle)                        -- retire tout ce qui a été ajouté, couleurs d'origine rendues
--   RarityFx.Start(contextFn)                      -- une fois par client (idempotent) : pas commun à UpdateHz
-- `host` décrit l'objet : pièce de référence (distance), repères des pointes et des talons, pièces d'accent (lueur),
-- pièces `_Aurora` (teinte Divine), paires de repères des rubans d'aurore et des traînées. Les Instances listées dans
-- host.owned (repères créés pour l'occasion) sont détruites avec le handle.
--
-- Règles (pures, testées) : Utilities/RarityFxRules ; valeurs : Config/RarityFx. Budget :
-- - un pas commun pour tous les objets (UpdateHz), propriétés écrites seulement si elles changent ;
-- - particules : MaxParticleObjects objets les plus proches (objet du joueur local d'abord), à moins de ParticleStuds,
--   taux ramenés sous MaxAlivePerObject particules vivantes par objet ;
-- - pulsation, teinte, défilement : à moins de AnimateStuds ; lumière, rubans et traînées : à moins de DrawStuds ;
-- - « réduire les mouvements » : aucune particule, lueur fixe, aurore figée (ruban immobile), traînée gardée ;
--   effets coupés (« Off ») : seulement les couleurs fixes.
-- Objets locaux seulement : rien n'est répliqué, aucune Remote, aucun argent.

local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local RarityFxConfig = require(script.Parent.Parent.Config.RarityFx)
local RarityFxRules = require(script.Parent.RarityFxRules)

export type Host = {
	ref: BasePart, -- position de l'objet (distance à la caméra) ; objet retiré du monde = effets éteints
	tips: { Attachment }, -- repères des pointes (éclats, étincelles)
	heels: { Attachment }, -- repères des talons (braises, poussière)
	glowParts: { BasePart }, -- pièces d'accent : leur couleur pulse vers la lueur
	auroraParts: { BasePart }, -- pièces `_Aurora` (Divin) : couleur qui parcourt l'aurore
	beams: { { Attachment } }, -- paires {début, fin} des rubans d'aurore (Divin)
	trails: { { Attachment } }, -- paires des traînées (Mythique et plus)
	lightAt: Attachment?, -- lueur (PointLight) ; défaut : ref
	priority: boolean?, -- objet du joueur local (particules en premier)
	owned: { Instance }, -- créés pour cet objet : détruits avec le handle
}

type Emitter = { emitter: ParticleEmitter, rate: number, written: number }

export type Handle = {
	host: Host,
	rarity: string,
	tier: RarityFxConfig.Tier,
	budget: number,
	emitters: { Emitter },
	light: PointLight?,
	beams: { Beam },
	trails: { Trail },
	glowBase: { [BasePart]: Color3 },
	auroraBase: { [BasePart]: Color3 },
	created: { Instance },
	staticDone: boolean,
	lastExtras: boolean?,
	lastAnimate: boolean?,
}

export type ContextFn = () -> (string, boolean) -- (niveau d'effets, réduire les mouvements)

local RarityFx = {}

local handles: { [Handle]: boolean } = {}
local contextFn: ContextFn? = nil
local started = false

local function sizeSequence(p: RarityFxConfig.Particle): NumberSequence
	local mid = (p.sizeMin + p.sizeMax) / 2
	local spread = (p.sizeMax - p.sizeMin) / 2
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, mid, spread),
		NumberSequenceKeypoint.new(1, mid * 0.3, spread * 0.3),
	})
end

local function makeEmitter(p: RarityFxConfig.Particle, parent: Attachment): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "MET_RarityFx"
	emitter.Texture = RarityFxConfig.Textures[p.texture] or ""
	emitter.Color = RarityFxRules.Sequence(p.colors)
	emitter.LightEmission = p.lightEmission
	emitter.LightInfluence = 0.2
	emitter.Lifetime = NumberRange.new(p.lifeMin, p.lifeMax)
	emitter.Size = sizeSequence(p)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.7, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Speed = NumberRange.new(p.speedMin, p.speedMax)
	emitter.Acceleration = Vector3.new(0, p.accelY, 0)
	emitter.Drag = 1
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-p.rotSpeed, p.rotSpeed)
	emitter.SpreadAngle = Vector2.new(p.spread, p.spread)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.ZOffset = 0.2
	emitter.Rate = 0
	emitter.Enabled = false
	emitter.Parent = parent
	return emitter
end

local function makeBeam(spec: RarityFxConfig.AuroraSpec, a0: Attachment, a1: Attachment): Beam
	local beam = Instance.new("Beam")
	beam.Name = "MET_RarityAurora"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Texture = RarityFxConfig.Textures.PowderTrail
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = spec.textureLength
	beam.TextureSpeed = 0
	beam.Width0 = spec.beamWidth
	beam.Width1 = spec.beamWidth
	beam.LightEmission = spec.lightEmission
	beam.LightInfluence = 0.2
	beam.Color = RarityFxRules.Sequence(RarityFxRules.AuroraKeys(0, 5, spec.period))
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.85),
		NumberSequenceKeypoint.new(0.15, spec.transparency),
		NumberSequenceKeypoint.new(0.85, spec.transparency),
		NumberSequenceKeypoint.new(1, 0.85),
	})
	beam.Enabled = false
	beam.Parent = a0
	return beam
end

local function makeTrail(spec: RarityFxConfig.TrailSpec, a0: Attachment, a1: Attachment): Trail
	local trail = Instance.new("Trail")
	trail.Name = "MET_RarityTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = false
	trail.Lifetime = spec.lifetime
	trail.MinLength = 0.1
	trail.LightEmission = spec.lightEmission
	trail.LightInfluence = 0.3
	trail.Color = RarityFxRules.Sequence(spec.colors)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, spec.transparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	trail.Parent = a0
	return trail
end

-- Pose les effets de `rarity` sur l'objet décrit par `host` (éteints jusqu'au prochain pas). nil : aucun effet.
function RarityFx.Attach(host: Host, rarity: string?): Handle?
	if not RarityFxRules.HasFx(rarity) then
		for _, instance in host.owned do
			instance:Destroy()
		end
		return nil
	end
	local tier = RarityFxRules.Tier(rarity)
	local handle: Handle = {
		host = host,
		rarity = rarity :: string,
		tier = tier,
		budget = RarityFxRules.BudgetFactor(tier, #host.tips, #host.heels),
		emitters = {},
		light = nil,
		beams = {},
		trails = {},
		glowBase = {},
		auroraBase = {},
		created = {},
		staticDone = false,
		lastExtras = nil,
		lastAnimate = nil,
	}
	for _, p in tier.particles do
		local anchors = if p.slot == "Tip" then host.tips else host.heels
		for _, anchor in anchors do
			local emitter = makeEmitter(p, anchor)
			table.insert(handle.emitters, { emitter = emitter, rate = p.rate, written = -1 })
			table.insert(handle.created, emitter)
		end
	end
	local pulse = tier.pulse
	if pulse and pulse.light > 0 then
		local light = Instance.new("PointLight")
		light.Name = "MET_RarityGlow"
		light.Color = pulse.color
		light.Range = pulse.range
		light.Brightness = 0
		light.Shadows = false
		light.Enabled = false
		light.Parent = host.lightAt or host.ref
		handle.light = light
		table.insert(handle.created, light)
	end
	if pulse then
		for _, part in host.glowParts do
			handle.glowBase[part] = part.Color
		end
	end
	local aurora = tier.aurora
	if aurora then
		for _, pair in host.beams do
			if pair[1] and pair[2] then
				local beam = makeBeam(aurora, pair[1], pair[2])
				table.insert(handle.beams, beam)
				table.insert(handle.created, beam)
			end
		end
		for _, part in host.auroraParts do
			handle.auroraBase[part] = part.Color
		end
	end
	local trailSpec = tier.trail
	if trailSpec then
		for _, pair in host.trails do
			if pair[1] and pair[2] then
				local trail = makeTrail(trailSpec, pair[1], pair[2])
				table.insert(handle.trails, trail)
				table.insert(handle.created, trail)
			end
		end
	end
	handles[handle] = true
	return handle
end

-- Retire les effets ajoutés et rend les couleurs d'origine. Sans effet sur un handle déjà retiré.
function RarityFx.Detach(handle: Handle?)
	if handle == nil or handles[handle] == nil then
		return
	end
	handles[handle] = nil
	for _, instance in handle.created do
		instance:Destroy()
	end
	for _, instance in handle.host.owned do
		instance:Destroy()
	end
	for part, color in handle.glowBase do
		if part.Parent ~= nil then
			part.Color = color
		end
	end
	for part, color in handle.auroraBase do
		if part.Parent ~= nil then
			part.Color = color
		end
	end
	table.clear(handle.created)
end

local function apply(handle: Handle, plan: RarityFxRules.Plan, now: number)
	local tier = handle.tier
	-- Particules (écrites seulement quand le taux change).
	for _, entry in handle.emitters do
		local rate = entry.rate * plan.particles * handle.budget
		if rate ~= entry.written then
			entry.written = rate
			entry.emitter.Rate = rate
			entry.emitter.Enabled = rate > 0
		end
	end
	local aurora = tier.aurora
	local pulse = tier.pulse
	local animate = plan.animate
	-- Une écriture de plus pour figer l'état quand l'animation s'arrête.
	local animateChanged = handle.lastAnimate ~= animate
	handle.lastAnimate = animate
	local needWrite = animate or animateChanged or not handle.staticDone
	if needWrite then
		handle.staticDone = true
		local alpha = if animate and pulse then RarityFxRules.Pulse(now, pulse.period) else 0.5
		local hue = if aurora
			then (if animate
				then RarityFxRules.AuroraColor(now, aurora.period)
				else RarityFxConfig.AuroraColors[1])
			else nil
		if pulse then
			local glow = hue or pulse.color
			for part, base in handle.glowBase do
				if part.Parent ~= nil then
					part.Color = base:Lerp(glow, pulse.mix * alpha)
				end
			end
			local light = handle.light
			if light then
				light.Brightness = pulse.light * (0.35 + 0.65 * alpha)
				light.Color = glow
			end
		end
		if hue then
			for part in handle.auroraBase do
				if part.Parent ~= nil then
					part.Color = hue
				end
			end
		end
		if aurora then
			local keys = RarityFxRules.Sequence(
				RarityFxRules.AuroraKeys(if animate then now else 0, 5, aurora.period)
			)
			for _, beam in handle.beams do
				beam.Color = keys
				beam.TextureSpeed = if animate then aurora.textureSpeed else 0
			end
			local trailSpec = tier.trail
			if trailSpec and animate then
				for _, trail in handle.trails do
					trail.Color = keys
				end
			end
		end
	end
	if handle.light then
		local on = plan.light
		if handle.light.Enabled ~= on then
			handle.light.Enabled = on
		end
	end
	if handle.lastExtras ~= plan.extras then
		handle.lastExtras = plan.extras
		for _, beam in handle.beams do
			beam.Enabled = plan.extras
		end
		for _, trail in handle.trails do
			trail.Enabled = plan.extras
		end
	end
end

local function off(handle: Handle)
	apply(handle, { particles = 0, animate = false, light = false, extras = false }, 0)
end

-- Un pas pour tous les objets : classement par distance, plan, écritures.
function RarityFx.Step(now: number, eye: Vector3?, level: string, reducedMotion: boolean)
	local list: { Handle } = {}
	local distances: { number } = {}
	local priority: { [number]: boolean } = {}
	for handle in handles do
		local ref = handle.host.ref
		if ref.Parent == nil or not ref:IsDescendantOf(Workspace) or eye == nil then
			off(handle)
			continue
		end
		table.insert(list, handle)
		table.insert(distances, (ref.Position - eye).Magnitude)
		if handle.host.priority then
			priority[#list] = true
		end
	end
	local slots = RarityFxRules.Ranks(distances, priority)
	for index, handle in list do
		local plan = RarityFxRules.Plan({
			distance = distances[index],
			level = level,
			reducedMotion = reducedMotion,
			particleSlot = slots[index] == true,
		})
		apply(handle, plan, now)
	end
end

-- Nombre d'objets suivis (MET_Debug, diagnostic).
function RarityFx.Count(): number
	local n = 0
	for _ in handles do
		n += 1
	end
	return n
end

-- Démarre le pas commun (client seulement, une fois). `context` donne le niveau d'effets et « réduire les mouvements ».
function RarityFx.Start(context: ContextFn)
	if contextFn == nil then
		contextFn = context
	end
	if started or not RunService:IsClient() then
		return
	end
	started = true
	local acc = 0
	RunService.Heartbeat:Connect(function(dt: number)
		acc += dt
		if acc < 1 / RarityFxConfig.UpdateHz or next(handles) == nil then
			return
		end
		acc = 0
		local level, reduced = "Full", false
		local read = contextFn
		if read then
			local ok, l, r = pcall(read)
			if ok then
				level = if typeof(l) == "string" then l else "Full"
				reduced = r == true
			end
		end
		local camera = Workspace.CurrentCamera
		local ok, err = pcall(RarityFx.Step, os.clock(), if camera then camera.CFrame.Position else nil, level, reduced)
		if not ok then
			warn(`[RarityFx] {err}`)
		end
	end)
end

return table.freeze(RarityFx)
