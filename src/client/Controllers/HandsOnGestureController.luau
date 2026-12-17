--!strict
-- HandsOnGestureController : gestes VISIBLES de « servir un client » (nouvelle boucle du début, passe de finition du 2026-12-17 ; Features.HandsOnStart éteint par défaut) : coup de tampon du joueur (forfait dans la main droite, tampon dans la gauche, écrasement et trace d'encre), skis tenus, remise des skis ; clients qui montrent le râtelier, lèvent le pouce, tapent du pied. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici : le serveur dit ce qui se passe (attributs Player HandsOnPaidSeq / HandsOnPaidKind /
--   HandsOnCarry ; attributs HandsOnPhase / HandsOnCarry de chaque client taggé HandsOnCustomer, Services/HandsOnService).
-- - Animation ou code : chaque geste a un identifiant dans Config/HandsOnStart.Animations. Identifiant > 0 : la piste
--   publiée est jouée. 0 (pas encore publiée) : le geste est joué PAR LE CODE (Utilities/HandsOnPoses), écrit dans
--   `Transform` des joints en PreSimulation (après l'Animator), comme AutoServeController ; jamais « rien du tout ».
--   Bras : la pose REMPLACE celle de l'animation (les skis ne se balancent pas avec la marche) ; buste, racine et
--   cheville : la pose s'AJOUTE. Rendu quand le geste finit (SkiFeelRules.BaseTransform : aucune accumulation).
-- - Coup de tampon (17/12, « une vraie tâche ») : le forfait de l'Art (Config Models.Pass) est POSÉ à plat sur le
--   plateau du comptoir (ancre HandsOnTray du serveur), devant l'épaule droite du joueur. Le tampon en bois est dans
--   la MAIN DROITE (repère de l'Art, Player_StampPass) ; la main est guidée vers le forfait par un IKControl
--   (HandsOnPoses.StampHand : levée, frappe, retour) : le tampon touche vraiment le forfait, quelle que soit la taille
--   de l'avatar. Écrasement à la frappe (HandsOnPoses.Squash), trace d'encre rouge qui « pope » sur le forfait, gardée
--   un instant. La main gauche tient le forfait (pose par code). Sans ancre ou sans IKControl : les deux bras par le
--   code (HandsOnPoses.Stamp). Animations.PlayerHandover vaut 0 (elle tend le forfait de la main droite).
--   Tout cela est LOCAL (le temps du geste) : les autres joueurs voient les skis (serveur) et les animations
--   publiées, pas le repli par code ni le tampon. Personnage R6 : aucun geste par code (les skis restent en main).
-- - « Réduire les mouvements » (Feedback.VisualOptions) : gestes deux fois plus petits, aucun saut, encre sans rebond.
-- - Budget : une boucle PreSimulation, seulement pendant qu'un geste est en cours ; clients à plus de FarStuds de la
--   caméra : aucun geste ; au plus QueueMax clients par joueur.
--
-- API publique : aucune.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local HandsOnPoses = require(Utilities:WaitForChild("HandsOnPoses"))
local HandsOnRules = require(Utilities:WaitForChild("HandsOnRules"))
local HandsOnStart = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnStart"))
local KidPassRules = require(Utilities:WaitForChild("KidPassRules"))
local SkiFeelRules = require(Utilities:WaitForChild("SkiFeelRules"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))

local HandsOnGestureController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_CARRY = "HandsOnCarry"
local ATTR_PAID_SEQ = "HandsOnPaidSeq"
local ATTR_PAID_KIND = "HandsOnPaidKind"
local ATTR_CAMERA = "HandsOnCamera"
local CUSTOMER_TAG = "HandsOnCustomer"
local RACK_TAG = "HandsOnRack"
local TRAY_TAG = "HandsOnTray" -- plateau du comptoir (LookVector = de l'employé vers le client)
local PHASE_ATTR = "HandsOnPhase"

local FAR_STUDS = 140 -- au-delà : aucun geste de client
local CARRY_BLEND = 6 -- /s : le bras prend (ou rend) la pose de port en ≈ 0,2 s
local INK_SECONDS = 0.22
local INK_LINGER = 0.6 -- s : le forfait tamponné reste posé un instant après le geste
local STAMP_IN_HAND = CFrame.new(0, -0.33, 0) -- repère de l'Art (Player_StampPass) : tampon sous la main droite
local STAMP_SIZE = Vector3.new(0.42, 0.7, 0.42)
local STAMP_LIFT = 1.1 -- studs : hauteur du tampon levé au-dessus du forfait
local PASS_RIGHT = 0.5 -- studs : le forfait est posé devant l'épaule droite
local WOOD = Color3.fromHex("8A5A32")
local INK = Color3.fromHex("C0392B")

local JOINT_NAMES = { "RightShoulder", "RightElbow", "LeftShoulder", "LeftElbow", "Waist", "Root", "RightAnkle" }
local ARM_JOINTS = { RightShoulder = true, RightElbow = true, LeftShoulder = true, LeftElbow = true }

type Last = { written: CFrame, base: CFrame }
type Rig = {
	model: Model,
	joints: { [string]: any }, -- Motor6D ou AnimationConstraint (propriété Transform commune)
	last: { [string]: Last },
	tracks: { [number]: AnimationTrack },
}
-- Ce qu'un joint doit montrer à cette image : `weight` 0..1 pour un bras (remplace), ignoré pour le reste (ajout).
type Wanted = { [string]: { cf: CFrame, weight: number } }

type Customer = {
	rig: Rig,
	phase: string,
	since: number, -- os.clock() du dernier changement de phase
	gesture: "Point" | "Happy" | nil,
	gestureAt: number,
	turn: number,
	rigAt: number, -- os.clock() du dernier relevé des joints (refait tant qu'ils ne sont pas tous arrivés)
}

local connection: RBXScriptConnection? = nil
local playerRig: Rig? = nil
local customers: { [Model]: Customer } = {}
local lastSeq = 0
local stampAt: number? = nil
local stampArms = true -- faux : le bras droit est laissé à la piste Staff_TicketHandover
local giveAt: number? = nil
local carryWeight = 0
type Props = {
	holder: Model, -- tout ce qui est posé pour le geste (rangé sous la caméra : local)
	stamp: BasePart?,
	ink: BasePart?,
	inkSize: Vector3,
	target: BasePart?, -- cible de la main droite
	contact: CFrame, -- place de la main quand le tampon touche le forfait
	ik: IKControl?,
}
local props: Props? = nil

local function readTransform(joint: any): CFrame?
	local ok, value = pcall(function()
		return joint.Transform
	end)
	return if ok and typeof(value) == "CFrame" then value else nil
end

-- Joints d'un personnage R15 par nom (un AnimationConstraint passe avant un Motor6D du même nom).
local function newRig(model: Model): Rig
	local joints: { [string]: any } = {}
	local wanted: { [string]: boolean } = {}
	for _, name in JOINT_NAMES do
		wanted[name] = true
	end
	for _, descendant in model:GetDescendants() do
		if wanted[descendant.Name] and readTransform(descendant) ~= nil then
			if joints[descendant.Name] == nil or descendant:IsA("AnimationConstraint") then
				joints[descendant.Name] = descendant
			end
		end
	end
	return { model = model, joints = joints, last = {}, tracks = {} }
end

-- Écrit la pose de l'image ; un joint qui n'est plus demandé retrouve la pose de l'animation.
local function apply(rig: Rig, wanted: Wanted)
	for name, joint in rig.joints do
		local current = readTransform(joint)
		if current == nil or joint.Parent == nil then
			continue
		end
		local last = rig.last[name]
		local base =
			SkiFeelRules.BaseTransform(current, if last then last.written else nil, if last then last.base else nil)
		local entry = wanted[name]
		if entry and (not ARM_JOINTS[name] or entry.weight > 0.001) then
			local out = if ARM_JOINTS[name] then base:Lerp(entry.cf, entry.weight) else base * entry.cf
			joint.Transform = out
			rig.last[name] = { written = out, base = base }
		elseif last then
			if current == last.written then
				joint.Transform = last.base
			end
			rig.last[name] = nil
		end
	end
end

local function release(rig: Rig)
	apply(rig, {})
end

-- Poids d'un bras d'après ses angles : 0 au repos, 1 dès que le geste est engagé (les poses partent de 0 en douceur).
local function armWeight(a: number, b: number, c: number): number
	return math.clamp((math.abs(a) + math.abs(b) + math.abs(c)) / math.rad(14), 0, 1)
end

local function addPose(wanted: Wanted, pose: HandsOnPoses.Pose, right: boolean, left: boolean)
	local transforms = HandsOnPoses.Transforms(pose)
	if right then
		local weight = armWeight(pose.rShoulder, pose.rOut, pose.rElbow)
		wanted.RightShoulder = { cf = transforms.RightShoulder, weight = weight }
		wanted.RightElbow = { cf = transforms.RightElbow, weight = weight }
	end
	if left then
		local weight = armWeight(pose.lShoulder, pose.lOut, pose.lElbow)
		wanted.LeftShoulder = { cf = transforms.LeftShoulder, weight = weight }
		wanted.LeftElbow = { cf = transforms.LeftElbow, weight = weight }
	end
	if pose.waist ~= 0 then
		wanted.Waist = { cf = transforms.Waist, weight = 1 }
	end
	if pose.hop ~= 0 then
		wanted.Root = { cf = transforms.Root, weight = 1 }
	end
	if pose.foot ~= 0 then
		wanted.RightAnkle = { cf = transforms.RightAnkle, weight = 1 }
	end
end

-- Piste publiée (identifiant > 0) jouée sur l'Animator du modèle ; nil : pas publiée, pas d'Animator ou pas chargée.
local function playTrack(rig: Rig, key: string, looped: boolean, speed: number?): AnimationTrack?
	local id = HandsOnStart.Animations[key]
	if id == nil or id <= 0 then
		return nil
	end
	local track = rig.tracks[id]
	if track == nil then
		local animator = rig.model:FindFirstChildWhichIsA("Animator", true)
		if animator == nil then
			return nil
		end
		local animation = Instance.new("Animation")
		animation.AnimationId = `rbxassetid://{id}`
		local ok, loaded = pcall(function()
			return animator:LoadAnimation(animation)
		end)
		if not ok or loaded == nil then
			return nil
		end
		track = loaded :: AnimationTrack
		track.Priority = Enum.AnimationPriority.Action
		rig.tracks[id] = track
	end
	if track.Length <= 0 then
		return nil -- pas encore chargée (ou refusée) : le code joue le geste cette fois-ci
	end
	track.Looped = looped
	if not track.IsPlaying then
		track:Play(0.12, 1, speed or 1)
	end
	return track
end

local function stopTrack(rig: Rig, key: string)
	local id = HandsOnStart.Animations[key]
	local track = if id then rig.tracks[id] else nil
	if track and track.IsPlaying then
		track:Stop(0.15)
	end
end

-- ===== Accessoires du coup de tampon (locaux) =====

local function clearProps()
	local current = props
	props = nil
	if current then
		if current.ik then
			current.ik:Destroy()
		end
		if current.stamp then
			current.stamp:Destroy()
		end
		current.holder:Destroy()
	end
end

local function loose(item: BasePart)
	item.Anchored = false
	item.Massless = true
	item.CanCollide = false
	item.CanQuery = false
	item.CanTouch = false
	item.CastShadow = false
end

local function placed(item: BasePart)
	loose(item)
	item.Anchored = true
end

local function ownTray(): BasePart?
	for _, instance in CollectionService:GetTagged(TRAY_TAG) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

-- Forfait posé à plat sur le plateau, trace d'encre dessus (cachée jusqu'à la frappe). Rend le dessus du forfait.
local function layPass(holder: Model, base: CFrame): Vector3
	local template = BuildingModels.FindAsset(HandsOnStart.Models.Pass)
	local thin = 0.04
	local wide = 0.9
	if template and template:IsA("Model") then
		local pass = template:Clone()
		pass.Name = "Pass"
		pass:ScaleTo(KidPassRules.PassScaleFor(template:GetScale(), HandsOnStart.PassScale))
		local box, size = pass:GetBoundingBox()
		thin = math.min(size.X, size.Y, size.Z)
		wide = math.max(size.X, size.Y, size.Z)
		-- Le côté le plus mince du forfait devient la verticale.
		local flat = if size.X == thin
			then CFrame.Angles(0, 0, math.pi / 2)
			elseif size.Z == thin then CFrame.Angles(-math.pi / 2, 0, 0)
			else CFrame.identity
		local wantedBox = (base + Vector3.new(0, thin / 2, 0)) * flat
		pass:PivotTo(wantedBox * box:Inverse() * pass:GetPivot())
		for _, item in pass:GetDescendants() do
			if item:IsA("BasePart") then
				placed(item)
			end
		end
		pass.Parent = holder
	end
	local mark = wide * 0.32
	local ink = Instance.new("Part")
	ink.Name = "Ink"
	ink.Material = Enum.Material.SmoothPlastic
	ink.Color = INK
	ink.Size = Vector3.new(mark, 0.02, mark)
	ink.CFrame = base + Vector3.new(0, thin + 0.012, 0)
	ink.Transparency = 1
	placed(ink)
	ink.Parent = holder
	return base.Position + Vector3.new(0, thin, 0)
end

-- Accessoires du geste : tampon dans la main droite ; forfait posé sur le plateau et main guidée vers lui (si le
-- plateau est connu). Sans plateau : le tampon seul, bras par le code.
local function buildProps(character: Model)
	clearProps()
	local rightHand = character:FindFirstChild("RightHand")
	local upperArm = character:FindFirstChild("RightUpperArm")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not (rightHand and rightHand:IsA("BasePart")) then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "ServeProps"
	local built: Props = {
		holder = holder,
		stamp = nil,
		ink = nil,
		inkSize = Vector3.one,
		target = nil,
		contact = CFrame.identity,
		ik = nil,
	}
	local stamp = Instance.new("Part")
	stamp.Name = "HandsOnStamp"
	stamp.Material = Enum.Material.Wood
	stamp.Color = WOOD
	stamp.Size = STAMP_SIZE
	loose(stamp)
	local weld = Instance.new("Weld")
	weld.Part0 = rightHand
	weld.Part1 = stamp
	weld.C0 = STAMP_IN_HAND
	weld.Parent = stamp
	stamp.Parent = character
	built.stamp = stamp

	local tray = ownTray()
	if tray then
		-- Devant l'épaule droite du joueur tourné vers le client.
		local facing = tray.CFrame.LookVector * Vector3.new(1, 0, 1)
		if facing.Magnitude > 1e-3 then
			facing = facing.Unit
			local right = facing:Cross(Vector3.yAxis)
			local at = tray.Position + right * PASS_RIGHT
			local base = CFrame.lookAt(at, at + facing)
			local top = layPass(holder, base)
			local ink = holder:FindFirstChild("Ink")
			if ink and ink:IsA("BasePart") then
				built.ink = ink
				built.inkSize = ink.Size
			end
			-- Main au contact : le tampon (sous la main) repose sur le forfait ; main droite, doigts vers le bas.
			local handUp = -STAMP_IN_HAND.Position.Y + STAMP_SIZE.Y / 2
			built.contact = base.Rotation + (top + Vector3.new(0, handUp, 0))
			if humanoid and upperArm and upperArm:IsA("BasePart") then
				local target = Instance.new("Part")
				target.Name = "HandTarget"
				target.Size = Vector3.new(0.2, 0.2, 0.2)
				target.Transparency = 1
				target.CFrame = built.contact + Vector3.new(0, STAMP_LIFT, 0)
				placed(target)
				target.Parent = holder
				local ok, ik = pcall(function(): IKControl
					local control = Instance.new("IKControl")
					control.Name = "HandsOnStampIK"
					control.Type = Enum.IKControlType.Transform
					control.EndEffector = rightHand
					control.ChainRoot = upperArm
					control.Target = target
					control.SmoothTime = 0
					control.Weight = 0
					control.Parent = humanoid
					return control
				end)
				if ok then
					built.target = target
					built.ik = ik
				end
			end
		end
	end
	holder.Parent = Workspace.CurrentCamera or character
	props = built
end

local function stepProps(t: number, reduced: boolean)
	local current = props
	if current == nil then
		return
	end
	local stamp = current.stamp
	if stamp then
		if t >= HandsOnPoses.StampSeconds then
			stamp.Transparency = 1 -- geste fini : seul le forfait tamponné reste un instant
		else
			local squash = if reduced then 1 else HandsOnPoses.Squash(t)
			-- Écrasé en hauteur, élargi d'autant (volume gardé).
			local wide = 1 / math.sqrt(math.max(squash, 0.3))
			stamp.Size = Vector3.new(STAMP_SIZE.X * wide, STAMP_SIZE.Y * squash, STAMP_SIZE.Z * wide)
		end
	end
	local ik, target = current.ik, current.target
	if ik and target then
		local height, weight = HandsOnPoses.StampHand(t)
		target.CFrame = current.contact + Vector3.new(0, STAMP_LIFT * height, 0)
		ik.Weight = weight
		ik.Enabled = weight > 0
	end
	local ink = current.ink
	if ink and t >= HandsOnPoses.StampImpact then
		local a = math.clamp((t - HandsOnPoses.StampImpact) / INK_SECONDS, 0, 1)
		-- Rebond léger (Back Out) : la tache dépasse sa taille puis s'y pose.
		local pop = if reduced then 1 else 1 + 1.4 * (1 - a) * a * 1.6
		local scale = math.max(pop * math.min(1, a * 2.5), 0.05)
		ink.Transparency = 1 - a
		ink.Size = Vector3.new(current.inkSize.X * scale, current.inkSize.Y, current.inkSize.Z * scale)
	end
end

-- ===== Joueur =====

local function rigOfPlayer(): Rig?
	local character = player.Character
	if character == nil then
		playerRig = nil
		return nil
	end
	local current = playerRig
	if current == nil or current.model ~= character then
		clearProps()
		current = newRig(character)
		playerRig = current
	end
	return current
end

local function carryCount(): number
	local value = player:GetAttribute(ATTR_CARRY)
	return if typeof(value) == "number" and value == value then value else 0
end

-- Vrai tant que le joueur a un geste en cours (ou un bras à rendre).
local function stepPlayer(now: number, dt: number, reduced: boolean): boolean
	local rig = rigOfPlayer()
	if rig == nil then
		return false
	end
	local wanted: Wanted = {}
	local busy = false

	-- Skis tenus : pose de port du bras droit (ou la piste Player_CarrySkis une fois publiée).
	local look = if player:GetAttribute(ATTR_ON) == true then HandsOnRules.CarryLook(carryCount()) else "None"
	local carrying = look ~= "None"
	local carryTrack = if carrying then playTrack(rig, "PlayerCarry", true) else nil
	if not carrying then
		stopTrack(rig, "PlayerCarry")
	end
	local target = if carrying and carryTrack == nil then 1 else 0
	carryWeight += math.clamp(target - carryWeight, -dt * CARRY_BLEND, dt * CARRY_BLEND)
	if carryWeight > 0.001 then
		busy = true
		local pose = HandsOnPoses.Transforms(HandsOnPoses.Carry(if carrying then look else "Pair"))
		wanted.RightShoulder = { cf = pose.RightShoulder, weight = carryWeight }
		wanted.RightElbow = { cf = pose.RightElbow, weight = carryWeight }
	end

	-- Coup de tampon.
	local stampStart = stampAt
	if stampStart then
		local t = now - stampStart
		if t < HandsOnPoses.StampSeconds + INK_LINGER then
			busy = true
			-- Main droite guidée vers le forfait posé (IKControl) : le code ne joue alors que la main gauche.
			local held = props
			local guided = held ~= nil and held.ik ~= nil
			addPose(wanted, HandsOnPoses.Stamp(t, reduced), stampArms and not guided, true)
			stepProps(t, reduced)
		else
			stampAt = nil
			clearProps()
		end
	end

	-- Remise des skis.
	local giveStart = giveAt
	if giveStart then
		local t = now - giveStart
		if t < HandsOnPoses.GiveSeconds then
			busy = true
			-- La paire donnée est tendue debout devant le joueur (posée par le serveur). S'il lui en reste en main, son
			-- bras droit les garde le long du corps (elles resteraient debout) : il tend la main gauche seule.
			addPose(wanted, HandsOnPoses.Give(t, reduced), not carrying, true)
		else
			giveAt = nil
		end
	end

	apply(rig, wanted)
	return busy
end

-- ===== Clients =====

local function rackTurn(model: Model): number
	local pivot = model:GetPivot()
	local best: Vector3? = nil
	local bestGap = math.huge
	for _, instance in CollectionService:GetTagged(RACK_TAG) do
		if instance:IsA("BasePart") and instance.Parent == model.Parent then
			local gap = (instance.Position - pivot.Position).Magnitude
			if gap < bestGap then
				best, bestGap = instance.Position, gap
			end
		end
	end
	if best == nil then
		return 0
	end
	local offset = pivot:PointToObjectSpace(best)
	return math.atan2(-offset.X, -offset.Z) -- > 0 : le râtelier est à gauche du client
end

local function stepCustomer(model: Model, customer: Customer, now: number, reduced: boolean, eye: Vector3): boolean
	if (model:GetPivot().Position - eye).Magnitude > FAR_STUDS then
		release(customer.rig)
		return false
	end
	if next(customer.rig.joints) == nil and now - customer.rigAt > 0.5 then
		customer.rig = newRig(model) -- le modèle n'était pas encore arrivé en entier
		customer.rigAt = now
	end
	local rig = customer.rig
	local wanted: Wanted = {}
	local busy = false
	local gesture = customer.gesture
	if gesture == "Point" then
		local t = now - customer.gestureAt
		if t < HandsOnPoses.PointSeconds then
			busy = true
			addPose(wanted, HandsOnPoses.Point(t, customer.turn), true, false)
		else
			customer.gesture = nil
		end
	elseif gesture == "Happy" then
		local t = now - customer.gestureAt
		if t < HandsOnPoses.HappySeconds then
			busy = true
			if playTrack(rig, "CustomerHappy", false) == nil then
				-- Sa paire est dans la main droite : le pouce se lève de la main GAUCHE (pose en miroir).
				local pose = HandsOnPoses.Happy(t, reduced)
				pose.lShoulder, pose.lOut, pose.lElbow = pose.rShoulder, pose.rOut, pose.rElbow
				addPose(wanted, pose, false, true)
			end
		else
			customer.gesture = nil
		end
	end
	if customer.gesture == nil then
		local waited = now - customer.since
		if HandsOnRules.Impatient(customer.phase, waited) then
			busy = true
			if playTrack(rig, "CustomerTapFoot", true) == nil and not reduced then
				-- La main vient sur la hanche en 0,3 s (pas de saut de pose).
				local ease = math.clamp((waited - HandsOnStart.ImpatientSeconds) / 0.3, 0, 1)
				local pose = HandsOnPoses.TapFoot(waited)
				pose.lShoulder *= ease
				pose.lElbow *= ease
				pose.lOut *= ease
				addPose(wanted, pose, false, true)
			end
		else
			stopTrack(rig, "CustomerTapFoot")
		end
		-- Il repart avec sa paire : debout dans sa main droite, le bras le long du corps.
		if model:GetAttribute(ATTR_CARRY) == "Pair" then
			busy = true
			local pose = HandsOnPoses.Transforms(HandsOnPoses.Carry("Pair"))
			wanted.RightShoulder = { cf = pose.RightShoulder, weight = 1 }
			wanted.RightElbow = { cf = pose.RightElbow, weight = 1 }
		end
	end
	apply(rig, wanted)
	-- Un client qui attend sera peut-être impatient plus tard : la boucle reste en vie tant qu'il y en a un.
	return busy or customer.phase == "WaitStamp" or customer.phase == "WaitSkis"
end

local function step(dt: number)
	local now = os.clock()
	local reduced = Feedback.VisualOptions().reducedMotion == true
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	local busy = stepPlayer(now, dt, reduced)
	for model, customer in customers do
		if model.Parent == nil then
			customers[model] = nil
		elseif stepCustomer(model, customer, now, reduced, eye) then
			busy = true
		end
	end
	if not busy and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function wake()
	if connection == nil then
		connection = RunService.PreSimulation:Connect(step)
	end
end

local function onPhase(model: Model)
	local customer = customers[model]
	local phase = model:GetAttribute(PHASE_ATTR)
	if customer == nil or typeof(phase) ~= "string" or phase == customer.phase then
		return
	end
	local now = os.clock()
	if customer.phase == "WaitStamp" and phase == "WaitSkis" then
		customer.gesture = "Point" -- « mes skis ! » : il montre le râtelier
		customer.gestureAt = now
		customer.turn = rackTurn(model)
	elseif phase == "Leaving" then
		customer.gesture = "Happy"
		customer.gestureAt = now
	end
	customer.phase = phase
	customer.since = now
	wake()
end

local function addCustomer(instance: Instance)
	if not instance:IsA("Model") or customers[instance] ~= nil then
		return
	end
	local phase = instance:GetAttribute(PHASE_ATTR)
	customers[instance] = {
		rig = newRig(instance),
		phase = if typeof(phase) == "string" then phase else "Arriving",
		since = os.clock(),
		gesture = nil,
		gestureAt = 0,
		turn = 0,
		rigAt = os.clock(),
	}
	instance:GetAttributeChangedSignal(PHASE_ATTR):Connect(function()
		onPhase(instance)
	end)
	instance:GetAttributeChangedSignal(ATTR_CARRY):Connect(wake)
	wake()
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	local fresh = seq > lastSeq
	lastSeq = seq
	if not fresh then
		return
	end
	local kind = player:GetAttribute(ATTR_PAID_KIND)
	local rig = rigOfPlayer()
	if rig == nil then
		return
	end
	if kind == "Stamp" then
		stampAt = os.clock()
		-- Piste publiée du coup de tampon (Player_StampPass) ; sinon le geste par code, main droite guidée vers le
		-- forfait posé. PlayerHandover vaut 0 (main contraire à celle de l'Art) : jamais jouée aujourd'hui.
		local full = playTrack(rig, "PlayerStamp", false)
		local handover = if full == nil
			then playTrack(rig, "PlayerHandover", false, HandsOnStart.PlayerHandoverSpeed)
			else nil
		stampArms = full == nil and handover == nil
		if full ~= nil then
			stampAt = nil -- la piste fait tout le geste ; pas d'accessoire local à synchroniser
		elseif player:GetAttribute(ATTR_CAMERA) ~= "A" then -- la vue A a ses propres objets
			buildProps(rig.model)
		end
	elseif kind == "Give" then
		if playTrack(rig, "PlayerGive", false) == nil then
			giveAt = os.clock()
		end
	end
	wake()
end

function HandsOnGestureController.Init() end

function HandsOnGestureController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	player:GetAttributeChangedSignal(ATTR_CARRY):Connect(wake)
	CollectionService:GetInstanceAddedSignal(CUSTOMER_TAG):Connect(addCustomer)
	CollectionService:GetInstanceRemovedSignal(CUSTOMER_TAG):Connect(function(instance)
		if instance:IsA("Model") then
			customers[instance] = nil
		end
	end)
	for _, instance in CollectionService:GetTagged(CUSTOMER_TAG) do
		addCustomer(instance)
	end
end

return HandsOnGestureController
