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
-- - Coup de tampon : Staff_TicketHandover (Animations.PlayerHandover, déjà publiée) est ESSAYÉE sur le joueur pour le
--   bras droit ; le bras gauche (le tampon) est joué par le code tant que Player_StampPass n'est pas publiée. Piste
--   absente ou pas chargée : les deux bras par le code.
-- - Accessoires du tampon : forfait de l'Art (Config Models.Pass, attribut HandOffset) soudé à la main droite, petit
--   tampon en bois soudé à la main gauche, écrasé à la frappe (HandsOnPoses.Squash), trace d'encre rouge qui « pope »
--   sur le forfait. LOCAUX (le temps du geste) : les autres joueurs voient les skis (serveur) et les animations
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
local PHASE_ATTR = "HandsOnPhase"

local FAR_STUDS = 140 -- au-delà : aucun geste de client
local CARRY_BLEND = 6 -- /s : le bras prend (ou rend) la pose de port en ≈ 0,2 s
local INK_SECONDS = 0.22
local DEFAULT_HAND = CFrame.new(0, -0.02, 0) * CFrame.Angles(math.pi, 0, 0) -- comme KidPassController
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
local props: { pass: Model?, stamp: BasePart?, stampSize: Vector3, ink: BasePart?, inkSize: Vector3 }? = nil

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
		if current.pass then
			current.pass:Destroy()
		end
		if current.stamp then
			current.stamp:Destroy()
		end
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

local function weldTo(hand: BasePart, item: BasePart, offset: CFrame)
	local weld = Instance.new("Weld")
	weld.Part0 = hand
	weld.Part1 = item
	weld.C0 = offset
	weld.Parent = item
end

-- Forfait dans la main droite, tampon dans la gauche, trace d'encre (cachée jusqu'à la frappe).
local function buildProps(character: Model)
	clearProps()
	local rightHand = character:FindFirstChild("RightHand")
	local leftHand = character:FindFirstChild("LeftHand")
	if not (rightHand and rightHand:IsA("BasePart") and leftHand and leftHand:IsA("BasePart")) then
		return
	end
	local built = {
		pass = nil :: Model?,
		stamp = nil :: BasePart?,
		stampSize = Vector3.one,
		ink = nil :: BasePart?,
		inkSize = Vector3.one,
	}
	local template = BuildingModels.FindAsset(HandsOnStart.Models.Pass)
	if template and template:IsA("Model") then
		local pass = template:Clone()
		pass.Name = "HandsOnPass"
		local main = pass.PrimaryPart or pass:FindFirstChildWhichIsA("BasePart", true)
		if main then
			pass:ScaleTo(KidPassRules.PassScaleFor(template:GetScale(), HandsOnStart.PassScale))
			for _, item in pass:GetDescendants() do
				if item:IsA("BasePart") then
					loose(item)
					if item ~= main then
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = main
						weld.Part1 = item
						weld.Parent = item
					end
				end
			end
			local offset = pass:GetAttribute("HandOffset")
			local hold = if typeof(offset) == "CFrame" then offset else DEFAULT_HAND
			-- Trace d'encre : petite plaque rouge au centre du forfait, à peine plus épaisse que lui (les deux faces).
			local box, size = pass:GetBoundingBox()
			local thin = math.min(size.X, size.Y, size.Z)
			local wide = math.max(size.X, size.Y, size.Z)
			local mark = wide * 0.3
			local inkSize = Vector3.new(
				if size.X == thin then thin + 0.02 else mark,
				if size.Y == thin and size.X ~= thin then thin + 0.02 else mark,
				if size.Z == thin and size.X ~= thin and size.Y ~= thin then thin + 0.02 else mark
			)
			local ink = Instance.new("Part")
			ink.Name = "Ink"
			ink.Material = Enum.Material.SmoothPlastic
			ink.Color = INK
			ink.Size = inkSize
			ink.CFrame = box
			ink.Transparency = 1
			loose(ink)
			local inkWeld = Instance.new("WeldConstraint")
			inkWeld.Part0 = main
			inkWeld.Part1 = ink
			inkWeld.Parent = ink
			ink.Parent = pass
			weldTo(rightHand, main, hold * main.CFrame:ToObjectSpace(pass:GetPivot()):Inverse())
			pass.Parent = character
			built.pass = pass
			built.ink = ink
			built.inkSize = inkSize
		else
			pass:Destroy()
		end
	end
	local stamp = Instance.new("Part")
	stamp.Name = "HandsOnStamp"
	stamp.Material = Enum.Material.Wood
	stamp.Color = WOOD
	stamp.Size = Vector3.new(0.42, 0.7, 0.42)
	loose(stamp)
	weldTo(leftHand, stamp, CFrame.new(0, -0.45, 0))
	stamp.Parent = character
	built.stamp = stamp
	built.stampSize = stamp.Size
	props = built
end

local function stepProps(t: number, reduced: boolean)
	local current = props
	if current == nil then
		return
	end
	local stamp = current.stamp
	if stamp then
		local squash = if reduced then 1 else HandsOnPoses.Squash(t)
		local size = current.stampSize
		-- Écrasé en hauteur, élargi d'autant (volume gardé).
		local wide = 1 / math.sqrt(math.max(squash, 0.3))
		stamp.Size = Vector3.new(size.X * wide, size.Y * squash, size.Z * wide)
	end
	local ink = current.ink
	if ink and t >= HandsOnPoses.StampImpact then
		local a = math.clamp((t - HandsOnPoses.StampImpact) / INK_SECONDS, 0, 1)
		-- Rebond léger (Back Out) : la tache dépasse sa taille puis s'y pose.
		local pop = if reduced then 1 else 1 + 1.4 * (1 - a) * a * 1.6
		ink.Transparency = 1 - a
		ink.Size = current.inkSize * math.max(pop * math.min(1, a * 2.5), 0.05)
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
		if t < HandsOnPoses.StampSeconds then
			busy = true
			addPose(wanted, HandsOnPoses.Stamp(t, reduced), stampArms, true)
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
			addPose(wanted, HandsOnPoses.Give(t, reduced), true, true)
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
		-- Il repart avec sa paire : le bras droit la tient contre l'épaule.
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
		-- Piste publiée du coup de tampon ; sinon Staff_TicketHandover pour le bras droit et le code pour le gauche ;
		-- aucune piste chargée : les deux bras par le code.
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
