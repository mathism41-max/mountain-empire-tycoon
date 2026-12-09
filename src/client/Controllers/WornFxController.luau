--!strict
-- WornFxController : auras portées par les joueurs et impacts de boule de neige (Statue de glace, Mini-avalanche) du catalogue v7, côté client ; affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Lit les attributs Player Aura et Impact posés par Services/WornV7Service (absents : drapeau ItemsV7 éteint, rien
--   n'est dessiné). Valeurs visuelles : Config/WornFx (échelle de prestige DEC-097 : Rare et Épique fixes et sans
--   particule, mouvement dès Légendaire, particules dès Légendaire).
-- - Auras : au plus WornFx.MaxAuras (les plus proches de la caméra, à moins de DrawStuds), pièces locales ancrées sans
--   collision ni requête ni ombre, déplacées en un seul Workspace:BulkMoveTo par image. Particules à moins de
--   ParticleStuds et en qualité graphique suffisante. « Réduire les mouvements » (CinematicController.IsReducedMotion) :
--   ni rotation, ni étoile qui flotte, ni particules (anneaux et lueur gardés).
-- - Impacts : à l'arrivée d'une boule (SnowballController.Flight, trajet décidé par le serveur) dont le lanceur porte un
--   impact connu ; 2 s au plus ; au plus MaxImpacts à la fois. Aucune conséquence de jeu. « Réduire les mouvements » :
--   pas d'éclats projetés ni de montée de la neige, un simple fondu.
-- - Modèles de l'Art (facultatifs, plus tard) : textures d'anneau et de particules (voir le rapport du Lead) ; en
--   attendant, formes simples en code.
--
-- API : aucune (contrôleur autonome).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Gadget = require(Shared:WaitForChild("Types"):WaitForChild("Gadget"))
local WornFx = require(Shared:WaitForChild("Config"):WaitForChild("WornFx"))

local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local SnowballController = require(script.Parent:WaitForChild("SnowballController"))

local PATTR = ClientContract.PlayerAttributes
local FOLDER_NAME = "MET_WornFx"
local SELECT_SECONDS = 0.25 -- choix des auras dessinées (distance) quatre fois par seconde
local RING_THICKNESS = 0.05
local CROWN_HEIGHT = 2.2 -- studs au-dessus des pieds
local STAR_HEIGHT = 7.2
local MAX_SHARDS = 8

type AuraSpec = WornFx.AuraSpec
type ImpactSpec = WornFx.ImpactSpec

type Aura = {
	id: string,
	model: Folder,
	rings: { BasePart },
	crown: { BasePart },
	star: BasePart?,
	emitter: ParticleEmitter?,
	spec: AuraSpec,
}

type Impact = {
	parts: { BasePart },
	velocities: { Vector3 },
	main: BasePart?,
	spec: ImpactSpec,
	startedAt: number,
	base: CFrame,
	size: Vector3,
	reduced: boolean,
}

local WornFxController = {}

local folder: Folder? = nil
local auras: { [Player]: Aura } = {}
local drawn: { [Player]: boolean } = {}
local impacts: { Impact } = {}
local selectAt = 0
local reducedAt = 0
local reduced = false

-- ===== Outils =====

local function fxFolder(): Folder
	local existing = folder
	if existing ~= nil and existing.Parent ~= nil then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

local function newPart(name: string, shape: Enum.PartType, size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function qualityAllowsParticles(): boolean
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel
	end)
	if not ok or typeof(level) ~= "EnumItem" or level == Enum.SavedQualitySetting.Automatic then
		return true
	end
	return level.Value >= WornFx.MinQualityParticles
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root ~= nil and root:IsA("BasePart") then root else nil
end

-- Pieds du personnage (sous la HumanoidRootPart, d'après la hauteur des hanches).
local function feetOf(player: Player, root: BasePart): Vector3
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local hip = if humanoid then humanoid.HipHeight else 2
	return root.Position - Vector3.new(0, hip + root.Size.Y / 2, 0)
end

-- ===== Auras =====

local function particleSetup(emitter: ParticleEmitter, spec: AuraSpec)
	emitter.Texture = WornFx.SparkleTexture
	emitter.Rate = spec.particles
	emitter.LightEmission = 0.6
	emitter.Color = ColorSequence.new(spec.accent, spec.color)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	if spec.particleKind == "Snow" then
		emitter.Size = NumberSequence.new(0.25, 0.1)
		emitter.Lifetime = NumberRange.new(1.4, 2.2)
		emitter.Speed = NumberRange.new(2, 4)
		emitter.SpreadAngle = Vector2.new(35, 35)
		emitter.Acceleration = Vector3.new(0, -1.5, 0)
		emitter.RotSpeed = NumberRange.new(-180, 180)
	elseif spec.particleKind == "Ember" then
		emitter.Size = NumberSequence.new(0.18, 0.05)
		emitter.Lifetime = NumberRange.new(1, 1.6)
		emitter.Speed = NumberRange.new(1.5, 3)
		emitter.SpreadAngle = Vector2.new(15, 15)
		emitter.Acceleration = Vector3.new(0, 1, 0)
	else
		emitter.Size = NumberSequence.new(0.3, 0)
		emitter.Lifetime = NumberRange.new(0.8, 1.4)
		emitter.Speed = NumberRange.new(0.5, 1.5)
		emitter.SpreadAngle = Vector2.new(60, 60)
	end
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Enabled = false
end

local function buildAura(player: Player, id: string, spec: AuraSpec): Aura
	local model = Instance.new("Folder")
	model.Name = `Aura_{player.UserId}`
	model.Parent = fxFolder()
	local rings: { BasePart } = {}
	for index = 1, spec.rings do
		local radius = spec.ringRadius * (if index == 1 then 1 else 0.7)
		local ring = newPart(
			`Ring{index}`,
			Enum.PartType.Cylinder,
			Vector3.new(RING_THICKNESS, radius * 2, radius * 2),
			if index == 1 then spec.color else spec.accent,
			model
		)
		ring.Transparency = if index == 1 then 0.72 else 0.82
		table.insert(rings, ring)
	end
	if spec.light > 0 then
		local light = Instance.new("PointLight")
		light.Color = spec.color
		light.Brightness = spec.light
		light.Range = spec.lightRange
		light.Shadows = false
		light.Parent = rings[1]
	end
	local crown: { BasePart } = {}
	for index = 1, spec.crown do
		local crystal =
			newPart(`Crystal{index}`, Enum.PartType.Block, Vector3.new(0.18, 0.55, 0.18), spec.accent, model)
		crystal.Transparency = 0.35
		table.insert(crown, crystal)
	end
	local star: BasePart? = nil
	if spec.star then
		local part = newPart("Star", Enum.PartType.Ball, Vector3.one * 0.7, spec.color, model)
		part.Transparency = 0.15
		star = part
	end
	local emitter: ParticleEmitter? = nil
	if spec.particles > 0 then
		local created = Instance.new("ParticleEmitter")
		particleSetup(created, spec)
		created.Parent = rings[1]
		emitter = created
	end
	return { id = id, model = model, rings = rings, crown = crown, star = star, emitter = emitter, spec = spec }
end

local function dropAura(player: Player)
	local aura = auras[player]
	if aura then
		aura.model:Destroy()
		auras[player] = nil
	end
end

-- Choisit les auras dessinées (les plus proches de la caméra) et crée ou retire leurs pièces.
local function selectAuras(cameraPosition: Vector3)
	local candidates: { { player: Player, distance: number } } = {}
	for _, player in Players:GetPlayers() do
		local id = player:GetAttribute(PATTR.Aura)
		local root = rootOf(player)
		if typeof(id) == "string" and WornFx.Auras[id] ~= nil and root ~= nil then
			local distance = (root.Position - cameraPosition).Magnitude
			if distance <= WornFx.DrawStuds then
				table.insert(candidates, { player = player, distance = distance })
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.distance < b.distance
	end)
	table.clear(drawn)
	for index = 1, math.min(#candidates, WornFx.MaxAuras) do
		drawn[candidates[index].player] = true
	end
	for player in auras do
		local id = player:GetAttribute(PATTR.Aura)
		if not drawn[player] or player.Parent ~= Players or auras[player].id ~= id then
			dropAura(player)
		end
	end
	local particlesOk = qualityAllowsParticles() and not reduced
	for player in drawn do
		local id = player:GetAttribute(PATTR.Aura) :: string
		local aura = auras[player]
		if aura == nil then
			aura = buildAura(player, id, WornFx.Auras[id])
			auras[player] = aura
		end
		local emitter = aura.emitter
		if emitter then
			local root = rootOf(player)
			local near = root ~= nil and (root.Position - cameraPosition).Magnitude <= WornFx.ParticleStuds
			emitter.Enabled = particlesOk and near
		end
	end
end

local movedParts: { BasePart } = {}
local movedFrames: { CFrame } = {}

local function moveAuras(now: number)
	table.clear(movedParts)
	table.clear(movedFrames)
	for player, aura in auras do
		local root = rootOf(player)
		if root == nil then
			continue
		end
		local feet = feetOf(player, root)
		local spec = aura.spec
		local spin = if reduced then 0 else spec.spin * now * 2 * math.pi
		for index, ring in aura.rings do
			local turn = if index == 1 then spin else -spin * 0.6
			table.insert(movedParts, ring)
			-- Cylindre couché : axe X vers le haut.
			table.insert(
				movedFrames,
				CFrame.new(feet + Vector3.new(0, 0.06 * index, 0)) * CFrame.Angles(0, turn, math.rad(90))
			)
		end
		local count = #aura.crown
		for index, crystal in aura.crown do
			local angle = (index / count) * 2 * math.pi + spin * 0.5
			local radius = spec.ringRadius * 0.55
			local at = feet
				+ Vector3.new(math.cos(angle) * radius, CROWN_HEIGHT + (index % 2) * 0.5, math.sin(angle) * radius)
			table.insert(movedParts, crystal)
			table.insert(movedFrames, CFrame.new(at) * CFrame.Angles(0, -angle, math.rad(12)))
		end
		local star = aura.star
		if star then
			local bob = if reduced then 0 else math.sin(now * 1.6) * 0.25
			table.insert(movedParts, star)
			table.insert(
				movedFrames,
				CFrame.new(feet + Vector3.new(0, STAR_HEIGHT + bob, 0)) * CFrame.Angles(0, spin, 0)
			)
		end
	end
	if #movedParts > 0 then
		Workspace:BulkMoveTo(movedParts, movedFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- ===== Impacts =====

local function characterOf(userId: number): Model?
	local player = Players:GetPlayerByUserId(userId)
	return if player then player.Character else nil
end

local function startImpact(spec: ImpactSpec, point: Vector3, target: Model?)
	if #impacts >= WornFx.MaxImpacts then
		return
	end
	local base: CFrame
	local size: Vector3
	if target ~= nil then
		local pivot = target:GetPivot()
		local extents = target:GetExtentsSize()
		size = Vector3.new(math.min(extents.X, 5), math.min(extents.Y, 7), math.min(extents.Z, 5))
		base = CFrame.new(pivot.Position - Vector3.new(0, size.Y / 2, 0)) * pivot.Rotation
	else
		size = Vector3.new(3, 5.5, 3) -- visiteur ou décor : statue de la taille d'un figurant
		-- Posée au sol sous le point d'impact (une boule touche un figurant entre les pieds et la tête).
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		local hit = Workspace:Raycast(point + Vector3.new(0, 1, 0), Vector3.new(0, -10, 0), params)
		base = CFrame.new(if hit then hit.Position else point - Vector3.new(0, 0.5, 0))
	end
	local impact: Impact = {
		parts = {},
		velocities = {},
		main = nil,
		spec = spec,
		startedAt = os.clock(),
		base = base,
		size = size,
		reduced = reduced,
	}
	local parent = fxFolder()
	if spec.kind == "IceStatue" then
		local block = newPart("IceStatue", Enum.PartType.Block, size + Vector3.new(0.4, 0.4, 0.4), spec.color, parent)
		block.Material = Enum.Material.Ice
		block.Transparency = 0.35
		block.CFrame = base * CFrame.new(0, size.Y / 2, 0)
		impact.main = block
	else
		local mound = newPart("Avalanche", Enum.PartType.Ball, Vector3.one * 0.5, spec.color, parent)
		mound.Material = Enum.Material.Snow
		mound.CFrame = base
		impact.main = mound
		if not reduced then
			local emitter = Instance.new("ParticleEmitter")
			emitter.Texture = WornFx.SparkleTexture
			emitter.Color = ColorSequence.new(spec.color)
			emitter.Size = NumberSequence.new(0.5, 0.2)
			emitter.Lifetime = NumberRange.new(0.6, 1)
			emitter.Speed = NumberRange.new(6, 10)
			emitter.SpreadAngle = Vector2.new(70, 70)
			emitter.Acceleration = Vector3.new(0, -20, 0)
			emitter.EmissionDirection = Enum.NormalId.Top
			emitter.Enabled = false
			emitter.Parent = mound
			emitter:Emit(18)
		end
	end
	table.insert(impacts, impact)
end

local function shatter(impact: Impact)
	local main = impact.main
	if main == nil then
		return
	end
	local center = main.Position
	if not impact.reduced then
		local parent = fxFolder()
		for index = 1, MAX_SHARDS do
			local shard = newPart("Shard", Enum.PartType.Block, Vector3.new(0.6, 0.9, 0.4), impact.spec.color, parent)
			shard.Material = Enum.Material.Ice
			shard.Transparency = 0.25
			local angle = index / MAX_SHARDS * 2 * math.pi
			local offset = Vector3.new(math.cos(angle), 0.3 + (index % 3) * 0.4, math.sin(angle))
			shard.CFrame = CFrame.new(center + offset * impact.size.X * 0.3) * CFrame.Angles(angle, angle * 2, 0)
			table.insert(impact.parts, shard)
			table.insert(impact.velocities, offset * 14 + Vector3.new(0, 6, 0))
		end
	end
	main:Destroy()
	impact.main = nil
end

local function stepImpacts(now: number, dt: number)
	for index = #impacts, 1, -1 do
		local impact = impacts[index]
		local spec = impact.spec
		local age = now - impact.startedAt
		local alpha = math.clamp(age / spec.seconds, 0, 1)
		local main = impact.main
		if spec.kind == "IceStatue" then
			-- Statue 60 % du temps, puis éclats (fondu seul avec « réduire les mouvements »).
			if main ~= nil then
				if alpha >= 0.6 then
					shatter(impact)
				elseif impact.reduced then
					main.Transparency = 0.35 + 0.5 * (alpha / 0.6)
				end
			end
			local fade = math.clamp((alpha - 0.6) / 0.4, 0, 1)
			for shardIndex, shard in impact.parts do
				local velocity = impact.velocities[shardIndex] + Vector3.new(0, -40 * dt, 0)
				impact.velocities[shardIndex] = velocity
				shard.CFrame = (shard.CFrame + velocity * dt) * CFrame.Angles(dt * 6, dt * 4, 0)
				shard.Transparency = 0.25 + 0.75 * fade
			end
		elseif main ~= nil then
			-- Mini-avalanche : la neige monte jusqu'au cou, tient, puis retombe.
			local height = impact.size.Y * 0.8
			local grow = if impact.reduced then 1 else math.clamp(alpha / 0.2, 0, 1)
			local sink = math.clamp((alpha - 0.75) / 0.25, 0, 1)
			local scale = grow * (1 - (if impact.reduced then 0 else sink))
			local width = math.max(impact.size.X, impact.size.Z) + 1.5
			main.Size = Vector3.new(
				width * math.max(scale, 0.05),
				height * 1.4 * math.max(scale, 0.05),
				width * math.max(scale, 0.05)
			)
			main.CFrame = impact.base * CFrame.new(0, main.Size.Y * 0.25, 0)
			main.Transparency = if impact.reduced then sink else sink * 0.6
		end
		if age >= spec.seconds then
			if impact.main then
				impact.main:Destroy()
			end
			for _, shard in impact.parts do
				shard:Destroy()
			end
			table.remove(impacts, index)
		end
	end
end

local function onFlight(flight: Gadget.SnowballFlight)
	local thrower = Players:GetPlayerByUserId(flight.thrower)
	local id = if thrower then thrower:GetAttribute(PATTR.Impact) else nil
	local spec = if typeof(id) == "string" then WornFx.Impacts[id] else nil
	if spec == nil then
		return
	end
	for _, ball in flight.balls do
		if ball.kind ~= "None" and ball.kind ~= "Melt" then
			local delay = math.clamp(ball.delay or 0, 0, 1) + math.clamp(ball.time, 0, 5)
			local target = if ball.kind == "Player" then characterOf(ball.target) else nil
			task.delay(delay, startImpact, spec, ball.point, target)
		end
	end
end

-- ===== Cycle de vie =====

function WornFxController.Init() end

function WornFxController.Start()
	SnowballController.Flight:Connect(function(flight: Gadget.SnowballFlight)
		local ok, err = pcall(onFlight, flight)
		if not ok then
			warn(`[WornFx] Impact : {err}`)
		end
	end)
	Players.PlayerRemoving:Connect(dropAura)
	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		if now >= reducedAt then
			reducedAt = now + 1
			local ok, value = pcall(CinematicController.IsReducedMotion)
			reduced = ok and value == true
		end
		local camera = Workspace.CurrentCamera
		if camera and now >= selectAt then
			selectAt = now + SELECT_SECONDS
			local ok, err = pcall(selectAuras, camera.CFrame.Position)
			if not ok then
				warn(`[WornFx] Auras : {err}`)
			end
		end
		if next(auras) ~= nil then
			moveAuras(now)
		end
		if #impacts > 0 then
			stepImpacts(now, dt)
		end
	end)
end

return WornFxController
