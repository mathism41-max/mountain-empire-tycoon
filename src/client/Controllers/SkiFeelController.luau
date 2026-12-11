--!strict
-- SkiFeelController : présentation du ski du joueur (DEC-094) : 3 animations publiées (position, chasse-neige, saut), inclinaison dans les virages et genoux plus fléchis à haute vitesse (Transform des joints en PreSimulation), gerbe de neige et traces derrière les skis. Propriétaire : lead-luau-developer.
--
-- Références : docs/Decisions.md DEC-094 ; docs/reports/animations-ski-2026-12-09.md ; Config/SkiFeel ; règles pures
-- Utilities/SkiFeelRules (testées par tests/unit/SkiFeel.spec). Lit SkiController.GetFeel() (état de l'image, lecture
-- seule) et ses signaux Jumped / Landed. N'écrit ni WalkSpeed, ni vitesse, ni Remote : présentation seulement.
-- - Animations (Animator du Humanoid ; le script Animate n'est PAS modifié) : position (boucle) et chasse-neige (boucle)
--   à la même priorité Movement, poids complémentaires (SkiFeelRules.AnimWeights, chasse-neige lissé) ; saut à la
--   priorité Action, joué une fois au décollage (il contient la réception). Sortie du mode Skis, mort ou nouveau
--   personnage : arrêt avec fondu, puis arrêt sec si une piste joue encore après STUCK_SECONDS (aucune animation
--   coincée). Les pistes jouées sur le personnage local se répliquent aux autres joueurs (Animator).
--   Animation qui ne charge pas (droits du compte, id) : avertissement unique après AnimLoadSeconds, attribut Anims.
-- - Pose procédurale (personnage LOCAL seulement : Transform n'est pas répliqué) : écrite en RunService.PreSimulation,
--   donc après l'Animator de l'image ; jamais C0 / C1 ; joints trouvés par NOM (Root, Waist, hanches, genoux, chevilles)
--   et par la présence d'une propriété Transform (Motor6D comme AnimationConstraint de l'Avatar Joint Upgrade, sans
--   IsA("Motor6D")). Composition sans accumulation : SkiFeelRules.BaseTransform. Inclinaison = roulis du joint Root
--   autour d'un pivot au niveau des pieds (SkiFeelRules.LeanTransform), lissée, bornée à MaxLean (≈ 20°), nulle en
--   l'air ; flexion = hanches + genoux + chevilles (+ un peu la taille), selon la vitesse et à la réception. Hors skis :
--   retour en douceur à zéro, puis pose animée rendue telle quelle.
-- - Effets (objets LOCAUX, aucun réseau) : pour chaque skieur (soi-même : GetFeel ; les autres : attribut SkisMode =
--   "Skis" et vitesse observée), UN ParticleEmitter (gerbe : virage serré ou freinage, SkiFeelRules.SprayRate) et UNE
--   Trail (ruban sous les skis) sur la HumanoidRootPart, créés à la demande, gardés désactivés, détruits avec le
--   personnage. Actifs seulement pour les FxMaxSkiers skieurs les plus proches à moins de FxRange de la caméra
--   (SkiFeelRules.FxRanks). Texture : SkiFeel.SprayTexture (image du projet MET_FX_Snowflake6, envoyée le
--   2026-12-09). Traînée de Steve portée (attribut LegacyTrail, DEC-147/149) : gerbe recolorée, rubans et particules
--   de rareté (Utilities/LegacyTrailFx), allumés aux mêmes conditions que les traces.
-- - Diagnostic : attributs LOCAUX du Player (SkiFeel.Diag : rotation max °/s, inclinaison max °, sauts, réceptions,
--   état des animations, effets actifs), écrits au plus toutes les DiagInterval s s'ils changent ; lisibles dans
--   l'Explorer en vue Client. Studio : attribut `Command` de ce ModuleScript : "Reset" (remet les maxima à zéro), "Dump"
--   (imprime l'état) ; remis à nil après lecture. Journaux `[SkiFeel]` : un par événement, jamais à chaque image.
--
-- API : SkiFeelController.GetDebug(): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local LegacyTrailFx = require(Utilities:WaitForChild("LegacyTrailFx"))
local SkiFeel = require(Config:WaitForChild("SkiFeel"))
local SkiFeelRules = require(Utilities:WaitForChild("SkiFeelRules"))
local SkiProbe = require(Utilities:WaitForChild("SkiProbe"))

local SkiController = require(script.Parent:WaitForChild("SkiController"))

local ATTR = ClientContract.PlayerAttributes
local DIAG = SkiFeel.Diag
local IS_STUDIO = RunService:IsStudio()
local STUCK_SECONDS = 1 -- s : piste qui joue encore après l'arrêt avec fondu -> arrêt sec
local POSE_EPSILON = math.rad(0.05) -- sous cet angle, la pose procédurale est nulle
local FX_NAME = "MET_SkiFx"
local JOINT_NAMES = { "Root", "Waist", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle" }
local ANIM_KEYS = { "Stance", "Brake", "Jump" }
local ANIM_IDS: { [string]: string } = table.freeze({
	Stance = SkiFeel.Animations.Stance,
	Brake = SkiFeel.Animations.Brake,
	Jump = SkiFeel.Animations.Jump,
})

local player = Players.LocalPlayer

type Tracks = {
	animator: Animator,
	byKey: { [string]: AnimationTrack },
	failed: { [string]: boolean },
	loadedAt: number,
	warned: { [string]: boolean },
}

-- `joint` : Motor6D ou AnimationConstraint (propriété Transform commune). Typé `any` : les deux classes n'ont pas
-- d'ancêtre commun qui porte Transform dans les types Luau ; seule la propriété Transform est lue et écrite.
type Slot = { joint: any, lastWritten: CFrame?, lastBase: CFrame? }

type Fx = {
	character: Model,
	root: BasePart,
	emitter: ParticleEmitter,
	trail: Trail,
	parts: { Instance },
	ground: number, -- décalage du sol sous la racine (studs, négatif)
	legacy: LegacyTrailFx.TrailFx?, -- skin « Héritage de Steve » de la traînée (DEC-147, DEC-149)
	legacyRarity: string,
	lastYaw: number?,
	yawRate: number,
	lastSpeed: number,
	brake: number,
	rate: number,
}

local SkiFeelController = {}

local animations: { [string]: Animation } = {}
local tracks: Tracks? = nil
local animActive = false
local inactiveSince = 0
local brakeWeight = 0
local slots: { [string]: Slot } = {}
local slotsCharacter: Model? = nil
local lean = 0
local knee = 0
local fxByPlayer: { [Player]: Fx } = {}
local stats = { yawRateMax = 0, leanMax = 0, jumps = 0, landings = 0, fxActive = 0, writtenAt = -math.huge }
local errors = { count = 0, logged = false, lastAt = -math.huge }

local function log(text: string)
	print(`[SkiFeel] {text}`)
end

-- ===== Animations =====

local function loadTrack(animator: Animator, key: string): AnimationTrack?
	local ok, result = pcall(function()
		return animator:LoadAnimation(animations[key])
	end)
	if not ok or result == nil then
		warn(`[SkiFeel] animation {key} impossible à charger ({result})`)
		return nil
	end
	local track = result :: AnimationTrack
	if key == "Jump" then
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
	else
		track.Priority = Enum.AnimationPriority.Movement
		track.Looped = true
	end
	return track
end

local function stopAll(fade: number)
	local current = tracks
	if current == nil then
		return
	end
	for _, track in current.byKey do
		if track.IsPlaying then
			track:Stop(fade)
		end
	end
end

local function ensureTracks(humanoid: Humanoid): Tracks?
	-- L'Animator vient du serveur (réplication des pistes) : on ne le crée jamais ici.
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator == nil then
		return nil
	end
	local current = tracks
	if current and current.animator == animator then
		return current
	end
	stopAll(0)
	local created: Tracks = { animator = animator, byKey = {}, failed = {}, loadedAt = os.clock(), warned = {} }
	for _, key in ANIM_KEYS do
		local track = loadTrack(animator, key)
		if track then
			created.byKey[key] = track
		else
			created.failed[key] = true
		end
	end
	tracks = created
	return created
end

-- Boucle jouée au poids voulu (poids réajusté seulement s'il change).
local function playLoop(track: AnimationTrack?, weight: number)
	if track == nil then
		return
	end
	if not track.IsPlaying then
		track:Play(SkiFeel.AnimFade, weight, 1)
	elseif math.abs(track.WeightTarget - weight) > 0.01 then
		track:AdjustWeight(weight, 0.1)
	end
end

-- "ok" (chargée), "loading", "missing" (échec ou toujours sans longueur après AnimLoadSeconds).
local function animStatus(key: string): string
	local current = tracks
	if current == nil then
		return "none"
	end
	local track = current.byKey[key]
	if current.failed[key] or track == nil then
		return "missing"
	end
	if track.Length > 0 then
		return "ok"
	end
	return if os.clock() - current.loadedAt >= SkiFeel.AnimLoadSeconds then "missing" else "loading"
end

local function checkLoaded()
	local current = tracks
	if current == nil then
		return
	end
	for _, key in ANIM_KEYS do
		if not current.warned[key] and animStatus(key) == "missing" then
			current.warned[key] = true
			warn(
				`[SkiFeel] animation {key} ({ANIM_IDS[key]}) non chargée après {SkiFeel.AnimLoadSeconds} s : `
					.. "droits du compte ou du groupe propriétaire du jeu à vérifier"
			)
		end
	end
end

local function stepAnimations(active: boolean, humanoid: Humanoid?, brake: number, dt: number)
	if active and humanoid then
		local current = ensureTracks(humanoid)
		if current == nil then
			return
		end
		animActive = true
		brakeWeight = SkiFeelRules.Smooth(brakeWeight, brake, SkiFeel.BrakeSmoothing, dt)
		local stanceWeight, brakeTrackWeight = SkiFeelRules.AnimWeights(brakeWeight)
		playLoop(current.byKey.Stance, stanceWeight)
		playLoop(current.byKey.Brake, brakeTrackWeight)
		checkLoaded()
		return
	end
	brakeWeight = 0
	if animActive then
		animActive = false
		inactiveSince = os.clock()
		stopAll(SkiFeel.AnimFade)
	elseif os.clock() - inactiveSince >= STUCK_SECONDS then
		-- Filet : rien ne doit jouer hors skis (fondu raté, piste relancée ailleurs).
		local current = tracks
		if current then
			for key, track in current.byKey do
				if track.IsPlaying then
					track:Stop(0)
					log(`piste {key} encore jouée hors skis : arrêtée`)
				end
			end
		end
	end
end

-- ===== Pose procédurale (personnage local) =====

local function readTransform(joint: any): CFrame?
	local ok, value = pcall(function()
		return joint.Transform
	end)
	return if ok and typeof(value) == "CFrame" then value else nil
end

-- Joints du personnage par nom ; un AnimationConstraint passe avant un autre objet du même nom (Avatar Joint Upgrade).
local function findSlots(character: Model)
	slots = {}
	slotsCharacter = character
	local wanted: { [string]: boolean } = {}
	for _, name in JOINT_NAMES do
		wanted[name] = true
	end
	for _, descendant in character:GetDescendants() do
		if wanted[descendant.Name] and readTransform(descendant) ~= nil then
			local existing = slots[descendant.Name]
			if existing == nil or descendant:IsA("AnimationConstraint") then
				slots[descendant.Name] = { joint = descendant, lastWritten = nil, lastBase = nil }
			end
		end
	end
end

-- Rend la pose animée (notre dernier ajout retiré là où l'Animator ne l'a pas réécrit).
local function restorePose()
	for _, slot in slots do
		local written, base = slot.lastWritten, slot.lastBase
		if written and base and slot.joint.Parent and readTransform(slot.joint) == written then
			slot.joint.Transform = base
		end
		slot.lastWritten = nil
		slot.lastBase = nil
	end
end

local function writeSlot(name: string, offset: CFrame, before: boolean)
	local slot = slots[name]
	if slot == nil or slot.joint.Parent == nil then
		return
	end
	local current = readTransform(slot.joint)
	if current == nil then
		return
	end
	local base = SkiFeelRules.BaseTransform(current, slot.lastWritten, slot.lastBase)
	local value = if before then offset * base else base * offset
	slot.joint.Transform = value
	slot.lastWritten = value
	slot.lastBase = base
end

-- Distance verticale de l'origine du joint Root au sol (pivot de l'inclinaison).
local function pivotDepth(root: BasePart, humanoid: Humanoid): number
	local attachment = root:FindFirstChild("RootRigAttachment")
	local offset = if attachment and attachment:IsA("Attachment") then attachment.Position.Y else 0
	return math.max(SkiProbe.GroundOffset(root, humanoid) + offset, 0)
end

local function stepPose(feel: SkiFeelRules.Feel, active: boolean, character: Model?, humanoid: Humanoid?, dt: number)
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if character == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		lean, knee = 0, 0
		slots = {}
		slotsCharacter = nil
		return
	end
	if slotsCharacter ~= character then
		restorePose()
		findSlots(character)
	end
	local leanTarget = if active and feel.grounded
		then SkiFeelRules.LeanTarget(feel.speed, feel.yawRate, Workspace.Gravity)
		else 0
	lean = SkiFeelRules.Smooth(lean, leanTarget, SkiFeel.LeanSmoothing, dt)
	knee =
		SkiFeelRules.Smooth(knee, if active then SkiFeelRules.KneeTarget(feel.speed) else 0, SkiFeel.KneeSmoothing, dt)
	local flex = knee + (if active then SkiFeelRules.LandingFlex(os.clock() - feel.landedAt) else 0)
	if not active and math.abs(lean) < POSE_EPSILON and flex < POSE_EPSILON then
		lean, knee = 0, 0
		restorePose()
		return
	end
	stats.leanMax = math.max(stats.leanMax, math.abs(math.deg(lean)))
	local sign = SkiFeel.KneeAxisSign
	writeSlot("Root", SkiFeelRules.LeanTransform(lean, pivotDepth(root, humanoid)), true)
	writeSlot("Waist", SkiFeelRules.LimbBend(-sign * flex / 3), false)
	writeSlot("LeftHip", SkiFeelRules.LimbBend(sign * flex / 2), false)
	writeSlot("RightHip", SkiFeelRules.LimbBend(sign * flex / 2), false)
	writeSlot("LeftKnee", SkiFeelRules.LimbBend(-sign * flex), false)
	writeSlot("RightKnee", SkiFeelRules.LimbBend(-sign * flex), false)
	writeSlot("LeftAnkle", SkiFeelRules.LimbBend(sign * flex / 2), false)
	writeSlot("RightAnkle", SkiFeelRules.LimbBend(sign * flex / 2), false)
end

-- ===== Effets : gerbe de neige et traces =====

local function destroyFx(target: Player)
	local fx = fxByPlayer[target]
	if fx == nil then
		return
	end
	fxByPlayer[target] = nil
	LegacyTrailFx.Destroy(fx.legacy)
	fx.legacy = nil
	for _, part in fx.parts do
		part:Destroy()
	end
end

-- Skin « Héritage de Steve » de la traînée (attribut Player LegacyTrail, publié par DailyGiftService) : refait quand la
-- rareté portée change ; gerbe recolorée ; rubans et particules de rareté (Utilities/LegacyTrailFx, DEC-149).
local function stepLegacy(fx: Fx, target: Player, on: boolean, speed: number)
	local value = target:GetAttribute(ATTR.LegacyTrail)
	local wanted = if typeof(value) == "string" then value else ""
	if wanted ~= fx.legacyRarity then
		fx.legacyRarity = wanted
		LegacyTrailFx.Destroy(fx.legacy)
		local ok, built = pcall(LegacyTrailFx.Build, fx.root, fx.ground, wanted, target == player)
		fx.legacy = if ok then built else nil
		if not ok then
			warn(`[SkiFeel] Traînée de Steve : {built}`)
		end
		local legacy = fx.legacy
		fx.emitter.Color = ColorSequence.new(if legacy then legacy.spray else SkiFeel.SprayColor)
	end
	local legacy = fx.legacy
	if legacy then
		LegacyTrailFx.Step(legacy, on, speed, os.clock())
	end
end

local function createFx(character: Model, root: BasePart, humanoid: Humanoid): Fx
	local ground = -SkiProbe.GroundOffset(root, humanoid)
	local sprayAt = Instance.new("Attachment")
	sprayAt.Name = FX_NAME
	sprayAt.Position = Vector3.new(0, ground + 0.3, 1.2)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = FX_NAME
	emitter.Texture = SkiFeel.SprayTexture
	emitter.Color = ColorSequence.new(SkiFeel.SprayColor)
	emitter.LightInfluence = 1
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Speed = NumberRange.new(8, 16)
	emitter.Lifetime = NumberRange.new(0.35, 0.7)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.6) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	emitter.Acceleration = Vector3.new(0, -35, 0)
	emitter.Drag = 2.5
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-90, 90)
	emitter.Parent = sprayAt
	local left = Instance.new("Attachment")
	left.Name = FX_NAME .. "_L"
	left.Position = Vector3.new(-SkiFeel.TrailHalfWidth, ground + 0.08, 0.8)
	local right = Instance.new("Attachment")
	right.Name = FX_NAME .. "_R"
	right.Position = Vector3.new(SkiFeel.TrailHalfWidth, ground + 0.08, 0.8)
	local trail = Instance.new("Trail")
	trail.Name = FX_NAME
	trail.Attachment0 = left
	trail.Attachment1 = right
	trail.FaceCamera = false
	trail.Lifetime = SkiFeel.TrailLifetime
	trail.MinLength = 0.2
	trail.LightInfluence = 1
	trail.Color = ColorSequence.new(SkiFeel.SprayColor)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, SkiFeel.TrailTransparency),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Enabled = false
	sprayAt.Parent = root
	left.Parent = root
	right.Parent = root
	trail.Parent = root
	return {
		character = character,
		root = root,
		emitter = emitter,
		trail = trail,
		parts = { sprayAt, left, right, trail },
		ground = ground,
		legacy = nil,
		legacyRarity = "",
		lastYaw = nil,
		yawRate = 0,
		lastSpeed = 0,
		brake = 0,
		rate = 0,
	}
end

local function setFx(fx: Fx, rate: number, trailOn: boolean)
	if math.abs(fx.rate - rate) >= 1 or (rate == 0) ~= (fx.rate == 0) then
		fx.rate = rate
		fx.emitter.Rate = rate
		fx.emitter.Enabled = rate > 0
	end
	if fx.trail.Enabled ~= trailOn then
		fx.trail.Enabled = trailOn
	end
end

-- Mesure d'un autre skieur depuis sa vitesse observée (taux de rotation, freinage par la décélération).
local function observe(fx: Fx, dt: number): (number, number, number)
	local velocity = fx.root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	if speed > 2 and dt > 0 then
		local yaw = SkiFeelRules.YawOf(velocity.X, velocity.Z)
		local last = fx.lastYaw
		local rate = if last then SkiFeelRules.WrapAngle(yaw - last) / dt else 0
		fx.yawRate = SkiFeelRules.Smooth(fx.yawRate, rate, 0.12, dt)
		fx.lastYaw = yaw
	else
		fx.yawRate = 0
		fx.lastYaw = nil
	end
	local decel = if dt > 0 then (fx.lastSpeed - speed) / dt else 0
	fx.brake = SkiFeelRules.Smooth(fx.brake, math.clamp(decel / SkiFeel.SprayBrakeDecel, 0, 1), 0.15, dt)
	fx.lastSpeed = speed
	return speed, fx.yawRate, fx.brake
end

local function stepFx(feel: SkiFeelRules.Feel, dt: number)
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else nil
	local skiers: { { player: Player, character: Model, root: BasePart, humanoid: Humanoid } } = {}
	local distances: { number } = {}
	for _, other in Players:GetPlayers() do
		local skiing = if other == player then feel.active else other:GetAttribute(ATTR.SkisMode) == "Skis"
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
		local fx = fxByPlayer[other]
		if fx and (fx.character ~= character or fx.root.Parent == nil) then
			destroyFx(other)
			fx = nil
		end
		if skiing and character and humanoid and root and root:IsA("BasePart") and eye then
			table.insert(skiers, { player = other, character = character, root = root, humanoid = humanoid })
			table.insert(distances, (root.Position - eye).Magnitude)
		elseif fx then
			setFx(fx, 0, false)
			stepLegacy(fx, other, false, 0)
		end
	end
	local active = SkiFeelRules.FxRanks(distances)
	local count = 0
	for index, skier in skiers do
		local fx = fxByPlayer[skier.player]
		if not active[index] then
			if fx then
				setFx(fx, 0, false)
				stepLegacy(fx, skier.player, false, 0)
			end
			continue
		end
		if fx == nil then
			fx = createFx(skier.character, skier.root, skier.humanoid)
			fxByPlayer[skier.player] = fx
		end
		local current = fx :: Fx
		count += 1
		local speed: number, yawRate: number, brake: number, grounded: boolean
		if skier.player == player then
			speed, yawRate, brake, grounded = feel.speed, feel.yawRate, feel.brake, feel.grounded
		else
			speed, yawRate, brake = observe(current, dt)
			local state = skier.humanoid:GetState()
			grounded = state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping
		end
		local rate = if grounded then SkiFeelRules.SprayRate(speed, yawRate, brake) else 0
		local trailOn = SkiFeelRules.TrailOn(speed, grounded)
		setFx(current, rate, trailOn)
		stepLegacy(current, skier.player, trailOn, speed)
	end
	stats.fxActive = count
end

-- ===== Diagnostic =====

local function animsLine(): string
	local parts = {}
	for _, key in ANIM_KEYS do
		table.insert(parts, `{key}={animStatus(key)}`)
	end
	return table.concat(parts, " ")
end

local function setIfChanged(name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function publishDiag(force: boolean)
	local now = os.clock()
	if not force and now - stats.writtenAt < SkiFeel.DiagInterval then
		return
	end
	stats.writtenAt = now
	setIfChanged(DIAG.YawRateMax, math.round(stats.yawRateMax * 10) / 10)
	setIfChanged(DIAG.LeanMax, math.round(stats.leanMax * 10) / 10)
	setIfChanged(DIAG.Jumps, stats.jumps)
	setIfChanged(DIAG.Landings, stats.landings)
	setIfChanged(DIAG.Anims, animsLine())
	setIfChanged(DIAG.FxActive, stats.fxActive)
end

local function stateLine(): string
	return string.format(
		"yawRateMax=%.1f°/s leanMax=%.1f° lean=%.1f° knee=%.1f° jumps=%d landings=%d brake=%.2f fx=%d anims=[%s] joints=%d errors=%d",
		stats.yawRateMax,
		stats.leanMax,
		math.deg(lean),
		math.deg(knee),
		stats.jumps,
		stats.landings,
		brakeWeight,
		stats.fxActive,
		animsLine(),
		(function()
			local n = 0
			for _ in slots do
				n += 1
			end
			return n
		end)(),
		errors.count
	)
end

-- ===== Pas par image (PreSimulation : après l'Animator, avant la physique) =====

local function step(dt: number)
	local feel = SkiController.GetFeel()
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local active = feel.active and humanoid ~= nil and humanoid.Health > 0
	if active then
		stats.yawRateMax = math.max(stats.yawRateMax, math.abs(math.deg(feel.yawRate)))
	end
	stepAnimations(active, humanoid, feel.brake, dt)
	stepPose(feel, active, character, humanoid, dt)
	stepFx(feel, dt)
	publishDiag(false)
end

local function guardedStep(dt: number)
	local ok, err = xpcall(step, debug.traceback, dt)
	if ok then
		return
	end
	errors.count += 1
	if not errors.logged then
		errors.logged = true
		errors.lastAt = os.clock()
		warn(`[SkiFeel] erreur dans le pas : {err}`)
	elseif os.clock() - errors.lastAt >= 5 then
		errors.lastAt = os.clock()
		warn(`[SkiFeel] erreur dans le pas ({errors.count} en tout) : {err}`)
	end
end

local function onJumped()
	stats.jumps += 1
	local current = tracks
	local track = if current then current.byKey.Jump else nil
	if track and animActive then
		track:Play(0.1, 1, 1)
	end
end

local function onLanded(_airSeconds: number)
	stats.landings += 1
	local fx = fxByPlayer[player]
	local feel = SkiController.GetFeel()
	if fx and feel.onSnow then
		fx.emitter:Emit(SkiFeel.LandingBurst)
	end
end

local function onCommand()
	local command = script:GetAttribute("Command")
	if command == nil then
		return
	end
	script:SetAttribute("Command", nil)
	if command == "Reset" then
		stats.yawRateMax, stats.leanMax, stats.jumps, stats.landings = 0, 0, 0, 0
		log("commande Reset : maxima et compteurs remis à zéro")
	elseif command == "Dump" then
		log(stateLine())
	else
		warn(`[SkiFeel] commande inconnue : {command} (Reset, Dump)`)
	end
	publishDiag(true)
end

-- ===== API =====

function SkiFeelController.GetDebug(): { [string]: any }
	return {
		line = stateLine(),
		yawRateMax = stats.yawRateMax,
		leanMax = stats.leanMax,
		lean = math.deg(lean),
		knee = math.deg(knee),
		jumps = stats.jumps,
		landings = stats.landings,
		fxActive = stats.fxActive,
		anims = animsLine(),
		errors = errors.count,
	}
end

function SkiFeelController.Init()
	for _, key in ANIM_KEYS do
		local animation = Instance.new("Animation")
		animation.Name = `MET_Ski{key}`
		animation.AnimationId = ANIM_IDS[key]
		animations[key] = animation
	end
end

function SkiFeelController.Start()
	RunService.PreSimulation:Connect(guardedStep)
	SkiController.Jumped:Connect(onJumped)
	SkiController.Landed:Connect(onLanded)
	player.CharacterAdded:Connect(function()
		-- Nouveau personnage : pistes de l'ancien Animator oubliées (détruites avec lui), joints relus.
		stopAll(0)
		tracks = nil
		animActive = false
		slots = {}
		slotsCharacter = nil
		lean, knee = 0, 0
	end)
	Players.PlayerRemoving:Connect(destroyFx)
	if IS_STUDIO then
		script:GetAttributeChangedSignal("Command"):Connect(onCommand)
	end
	publishDiag(true)
end

return SkiFeelController
