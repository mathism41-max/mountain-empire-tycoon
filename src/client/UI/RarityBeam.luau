--!strict
-- RarityBeam : rayon de lumière au-dessus d'un joueur qui ouvre un objet Légendaire ou mieux (DEC-097 point 23.5), et grand rayon au-dessus de la station pour un diamant givré (point 23.4). Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §6. Valeurs (hauteur, largeur, durée, portée) : UI/ChestOpeningRules.BeamSpec.
-- - Effet LOCAL : chaque client dessine les rayons qu'on lui annonce. Le joueur qui ouvre le coffre voit le sien par
--   UI/ChestOpening (au moment de l'ouverture) ; les AUTRES joueurs le voient quand le serveur le leur annonce
--   (Remote à brancher par le Lead : RarityBeam.Show(joueur, rareté, diamant, délai)).
-- - Rien n'est répliqué : instances créées par ce client seulement (pièce invisible, deux Beam, une PointLight), sans
--   collision, sans requête, sans ombre. 4 rayons au plus à la fois (le plus ancien part), aucun au-delà de la portée.
-- - Légendaire (créateur, 19/12 : colonne « moche », avant/après validé) : pas de colonne. Deux rubans dorés montent
--   autour du joueur, de petites étoiles s'élèvent, lueur douce. Réduire les mouvements : étoiles sans rubans ; Effets
--   visuels désactivés : rubans sans étoiles ni lueur.
-- - Réglages : Effets visuels (Désactivés : rayon plus fin, sans lumière ni pulsation), Réduire les mouvements (ni
--   pulsation, ni couleur qui tourne), Confort « moins de flashs » (apparition douce).
--
-- API :
--   RarityBeam.Show(target, rarity, diamond?, delay?)  -- target : Player | Model (personnage) | BasePart | Vector3
--   RarityBeam.Clear()
--   RarityBeam.Count(): number

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RarityFx = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RarityFx"))

local FOLDER_NAME = "MET_ClientBeams"
local DIAMOND = Color3.fromHex("DDF3FF")
local GOLD = Color3.fromHex("F0C85A")
local FADE_OUT = 1.0 -- s

-- Rubans du Légendaire.
local SWIRL_GOLD = Color3.fromHex("FFC23D")
local SWIRL_DEEP = Color3.fromHex("F29A1F")
local SWIRL_PALE = Color3.fromHex("FFF0C4")
local SWIRL_LIGHT = Color3.fromHex("FFB347")
local SWIRL_BRIGHTNESS = 0.9
local SWIRL_FOOT = CFrame.new(0, -2.8, 0) -- sous le HumanoidRootPart
local SWIRL_CLIMB = 3 -- s : une seule montée, puis les rubans s'effacent
local SWIRL_TURNS = 2
local SWIRL_HEIGHT = 6.6 -- studs
local STAR_LIFE = 1.8 -- s : les étoiles s'arrêtent de naître assez tôt pour finir avant la fin

type Swirl = {
	part: Part,
	root: BasePart,
	ribbons: { { a: Attachment, b: Attachment, trail: Trail, angle: number } },
	emitters: { ParticleEmitter },
}

type Entry = {
	spec: ChestOpeningRules.BeamSpec,
	color: Color3,
	started: number,
	holder: Instance, -- pièce posée (position fixe) ou attachements sur le personnage
	outer: Beam?, -- absents : rubans du Légendaire
	inner: Beam?,
	swirl: Swirl?,
	light: PointLight?,
	cleanup: { Instance },
	alive: boolean,
}

local RarityBeam = {}

local active: { Entry } = {}
local stepConnection: RBXScriptConnection? = nil

local function folder(): Instance
	local existing = Workspace:FindFirstChild(FOLDER_NAME)
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	return created
end

local function rootOf(target: any): BasePart?
	if typeof(target) ~= "Instance" then
		return nil
	end
	if target:IsA("Player") then
		local character = target.Character
		return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	elseif target:IsA("Model") then
		local root = target:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root
		end
		return target.PrimaryPart
	elseif target:IsA("BasePart") then
		return target
	end
	return nil
end

local function remove(entry: Entry)
	if not entry.alive then
		return
	end
	entry.alive = false
	for _, instance in entry.cleanup do
		instance:Destroy()
	end
	local index = table.find(active, entry)
	if index then
		table.remove(active, index)
	end
	if #active == 0 and stepConnection then
		stepConnection:Disconnect()
		stepConnection = nil
	end
end

local function widthAt(entry: Entry, now: number): number
	local spec = entry.spec
	local t = now - entry.started
	local share = 1
	if t < spec.fadeIn then
		share = t / math.max(0.01, spec.fadeIn)
	elseif t > spec.seconds - FADE_OUT then
		share = math.max(0, (spec.seconds - t) / FADE_OUT)
	end
	local pulse = if spec.pulse then 1 + 0.12 * math.sin(t * 5) else 1
	return spec.width * share * pulse
end

local function placeRibbons(swirl: Swirl, t: number)
	local share = math.clamp(t / SWIRL_CLIMB, 0, 1)
	for _, ribbon in swirl.ribbons do
		local angle = ribbon.angle + share * SWIRL_TURNS * 2 * math.pi
		local radius = 2.9 - share
		local at = Vector3.new(math.cos(angle) * radius, share * SWIRL_HEIGHT, math.sin(angle) * radius)
		ribbon.a.Position = at
		ribbon.b.Position = at + Vector3.new(0, 0.34, 0)
	end
end

local function stepSwirl(entry: Entry, swirl: Swirl, now: number)
	local t = now - entry.started
	swirl.part.CFrame = swirl.root.CFrame * SWIRL_FOOT
	placeRibbons(swirl, t)
	if t >= SWIRL_CLIMB then
		for _, ribbon in swirl.ribbons do
			ribbon.trail.Enabled = false
		end
	end
	if t >= entry.spec.seconds - STAR_LIFE then
		for _, emitter in swirl.emitters do
			emitter.Enabled = false
		end
	end
	local light = entry.light
	if light then
		light.Brightness = SWIRL_BRIGHTNESS
			* math.min(1, t / math.max(0.01, entry.spec.fadeIn), math.max(0, entry.spec.seconds - t) / FADE_OUT)
	end
end

local function step()
	local now = os.clock()
	for index = #active, 1, -1 do
		local entry = active[index]
		if now - entry.started >= entry.spec.seconds or entry.holder.Parent == nil then
			remove(entry)
		elseif entry.swirl then
			stepSwirl(entry, entry.swirl, now)
		elseif entry.outer and entry.inner then
			local width = widthAt(entry, now)
			entry.outer.Width0 = width
			entry.outer.Width1 = width * 0.55
			entry.inner.Width0 = width * 0.35
			entry.inner.Width1 = width * 0.2
			if entry.spec.rainbow then
				local hue = ((now - entry.started) * 0.15) % 1
				local color = GOLD:Lerp(Color3.fromHSV(hue, 0.6, 1), 0.55)
				entry.outer.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
				local light = entry.light
				if light then
					light.Color = color
				end
			end
			local light = entry.light
			if light then
				light.Brightness = 3 * math.clamp(width / math.max(0.01, entry.spec.width), 0, 1.2)
			end
		end
	end
end

local function makeBeam(
	parent: Instance,
	a0: Attachment,
	a1: Attachment,
	color: Color3,
	transparency: NumberSequence
): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Segments = 1
	beam.Width0 = 0
	beam.Width1 = 0
	beam.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	beam.Transparency = transparency
	beam.Parent = parent
	return beam
end

local function makeStars(parent: Instance, texture: string, color: ColorSequence, rate: number, size: NumberSequence)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Color = color
	emitter.Size = size
	emitter.Rate = rate
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0
	emitter.Brightness = 2
	emitter.Lifetime = NumberRange.new(1.2, STAR_LIFE)
	emitter.Speed = NumberRange.new(2, 4)
	emitter.SpreadAngle = Vector2.new(4, 4)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Shape = Enum.ParticleEmitterShape.Cylinder
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.12, 0),
		NumberSequenceKeypoint.new(0.7, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-50, 50)
	emitter.Parent = parent
	return emitter
end

local function makeSwirl(
	root: BasePart,
	spec: ChestOpeningRules.BeamSpec,
	visual: string?,
	still: boolean
): (Swirl, PointLight?)
	local part = Instance.new("Part")
	part.Name = "MET_Swirl"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(6, 0.2, 6)
	part.CFrame = root.CFrame * SWIRL_FOOT
	local swirl: Swirl = { part = part, root = root, ribbons = {}, emitters = {} }
	if not still then
		for index = 0, 1 do
			local a = Instance.new("Attachment")
			local b = Instance.new("Attachment")
			a.Parent = part
			b.Parent = part
			local trail = Instance.new("Trail")
			trail.Attachment0 = a
			trail.Attachment1 = b
			trail.Lifetime = 0.85
			trail.LightEmission = 0.35
			trail.LightInfluence = 0
			trail.Brightness = 2
			trail.FaceCamera = true
			trail.Color = ColorSequence.new(SWIRL_GOLD, SWIRL_DEEP)
			trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.05),
				NumberSequenceKeypoint.new(0.5, 0.35),
				NumberSequenceKeypoint.new(1, 1),
			})
			trail.WidthScale = NumberSequence.new(1, 0)
			table.insert(swirl.ribbons, { a = a, b = b, trail = trail, angle = index * math.pi })
			trail.Parent = part
		end
		placeRibbons(swirl, 0)
	end
	if visual ~= "Off" or still then
		local share = if visual == "Full" then 1 else 0.5
		local star = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.3, 0.6),
			NumberSequenceKeypoint.new(1, 0),
		})
		local pale = ColorSequence.new(SWIRL_PALE, SWIRL_GOLD)
		local textures = RarityFx.Textures
		table.insert(swirl.emitters, makeStars(part, textures.FrostSparkle, pale, 34 * share, star))
		local dust = NumberSequence.new(0.12, 0.04)
		table.insert(swirl.emitters, makeStars(part, textures.Orb, ColorSequence.new(SWIRL_GOLD), 22 * share, dust))
	end
	local light: PointLight? = nil
	if spec.light then
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(0, 2, 0)
		at.Parent = part
		local glow = Instance.new("PointLight")
		glow.Color = SWIRL_LIGHT
		glow.Range = 10
		glow.Brightness = 0
		glow.Shadows = false
		glow.Parent = at
		light = glow
	end
	part.Parent = folder()
	return swirl, light
end

local function startStepping()
	if stepConnection == nil then
		stepConnection = RunService.Heartbeat:Connect(function()
			local ok, err = pcall(step)
			if not ok then
				warn(`[RarityBeam] {err}`)
				RarityBeam.Clear()
			end
		end)
	end
end

local function show(target: any, rarity: string, diamond: boolean)
	local options = Feedback.VisualOptions()
	local spec = ChestOpeningRules.BeamSpec(rarity, diamond, {
		reducedMotion = options.reducedMotion,
		visualEffects = options.visualEffects,
		reduceFlashes = options.reduceFlashes,
	})
	if spec == nil then
		return
	end
	local s: ChestOpeningRules.BeamSpec = spec
	local camera = Workspace.CurrentCamera
	local root = rootOf(target)
	local position: Vector3? = if root then root.Position elseif typeof(target) == "Vector3" then target else nil
	if position == nil then
		return
	end
	if camera and not ChestOpeningRules.BeamVisible(s, (camera.CFrame.Position - position).Magnitude) then
		return
	end
	-- 4 rayons au plus : le plus ancien laisse sa place (jamais un rayon de diamant pour un rayon ordinaire).
	if #active >= ChestOpeningRules.MaxBeams then
		local oldest: Entry? = nil
		for _, entry in active do
			if not entry.spec.diamond and (oldest == nil or entry.started < oldest.started) then
				oldest = entry
			end
		end
		if oldest == nil then
			return -- que des rayons de diamant : celui-ci attendra une autre fois
		end
		remove(oldest :: Entry)
	end
	if s.swirl and root then
		local swirl, light = makeSwirl(root, s, options.visualEffects, options.reducedMotion == true)
		table.insert(active, {
			spec = s,
			color = SWIRL_GOLD,
			started = os.clock(),
			holder = root,
			outer = nil,
			inner = nil,
			swirl = swirl,
			light = light,
			cleanup = { swirl.part },
			alive = true,
		})
		startStepping()
		return
	end
	local cleanup: { Instance } = {}
	local holder: Instance
	local base: Attachment
	local top: Attachment
	if root then
		-- Sur le personnage : le rayon suit le joueur sans mise à jour par image.
		base = Instance.new("Attachment")
		base.Name = "MET_BeamBase"
		base.Position = Vector3.new(0, -2.5, 0)
		base.Parent = root
		top = Instance.new("Attachment")
		top.Name = "MET_BeamTop"
		top.Position = Vector3.new(0, s.height, 0)
		top.Parent = root
		holder = base
		table.insert(cleanup, base)
		table.insert(cleanup, top)
	else
		local part = Instance.new("Part")
		part.Name = "MET_Beam"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.new(1, 1, 1)
		part.CFrame = CFrame.new(position :: Vector3)
		base = Instance.new("Attachment")
		base.Parent = part
		top = Instance.new("Attachment")
		top.Position = Vector3.new(0, s.height, 0)
		top.Parent = part
		part.Parent = folder()
		holder = part
		table.insert(cleanup, part)
	end
	local color = if s.diamond then DIAMOND else RarityRevealRules.Color(rarity)
	local outer = makeBeam(
		base,
		base,
		top,
		color,
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.6, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
	)
	local inner = makeBeam(
		base,
		base,
		top,
		Color3.new(1, 1, 1),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.5, 0.4),
			NumberSequenceKeypoint.new(1, 1),
		})
	)
	table.insert(cleanup, outer)
	table.insert(cleanup, inner)
	local light: PointLight? = nil
	if s.light then
		local pointLight = Instance.new("PointLight")
		pointLight.Color = color
		pointLight.Range = if s.diamond then 24 else 14
		pointLight.Brightness = 0
		pointLight.Shadows = false
		pointLight.Parent = base
		light = pointLight
		table.insert(cleanup, pointLight)
	end
	local entry: Entry = {
		spec = s,
		color = color,
		started = os.clock(),
		holder = holder,
		outer = outer,
		inner = inner,
		light = light,
		cleanup = cleanup,
		alive = true,
	}
	table.insert(active, entry)
	startStepping()
end

-- target : le joueur (ou son personnage) pour un rayon Légendaire ou mieux ; une position (Vector3) pour le grand rayon
-- du diamant givré au-dessus de la station. delay : secondes avant l'apparition (aligner sur l'ouverture du coffre).
function RarityBeam.Show(target: any, rarity: string, diamond: boolean?, delay: number?)
	if not RunService:IsClient() or Players.LocalPlayer == nil then
		return
	end
	local seconds = if typeof(delay) == "number" and delay == delay then math.clamp(delay, 0, 15) else 0
	if seconds > 0 then
		task.delay(seconds, show, target, rarity, diamond == true)
	else
		show(target, rarity, diamond == true)
	end
end

function RarityBeam.Clear()
	for index = #active, 1, -1 do
		remove(active[index])
	end
end

function RarityBeam.Count(): number
	return #active
end

return RarityBeam
