--!strict
-- PoseRig : personnages R15 de « L'héritage d'Émile » tenus dans une POSE (Motor6D.Transform posés à la main) au lieu d'animations faites sur un autre mannequin ; ancrage sûr (seule la racine est ancrée, membres reliés par Motor6D, sans masse ni collision) ; cinématique directe pour poser une main sur un repère ou des hanches sur une assise. Propriétaire : lead-luau-developer.
--
-- Pourquoi (retour du créateur sur la v1, 2026-12-09) : les animations générées sur le mannequin standard de Studio
-- donnaient des articulations fausses sur nos rigs rigides. Une pose tenue, lisible et stable, avec une légère
-- respiration, vaut mieux qu'une animation cassée. Les animations restent possibles (mode « Anim », AnimationBank).
--
-- Repère des articulations R15 (C0 et C1 sans rotation sur les rigs de l'Art et les avatars R15) : x à droite, y en
-- haut, z derrière ; une rotation x POSITIVE porte un bras ou une jambe vers l'avant, le buste et la tête en arrière.
-- Cinématique directe : Part1 = Part0 * C0 * Transform * C1⁻¹, depuis la racine (ancrée, placée par PivotTo). Calculée
-- par le code (jamais lue sur les pièces) : aucune image de retard entre une main et un objet qui la suit.
--
-- API :
--   PoseRig.Prepare(model): Rig?              -- nil si le modèle n'est pas un R15 (pas de Motor6D « Root » / « Waist »)
--   PoseRig.FromDegrees(def): Pose ; PoseRig.With(pose, joint, cframe): Pose
--   PoseRig.Apply(rig, pose)                  -- Transform de chaque Motor6D (absent : droit)
--   PoseRig.Place(rig, pivot)                 -- PivotTo + racine
--   PoseRig.PartCFrame(rig, partName, pose?, pivot?): CFrame?   -- pose nil : Transform actuels (mode « Anim »)
--   PoseRig.JointPosition(rig, jointName, pose?, pivot?): Vector3?
--   PoseRig.SolveReach(rig, pose, pivot, target, maxShift, opts?): (Pose, CFrame, number)
--   PoseRig.SolveSit(rig, pose, pivot, seat, groundY): (Pose, CFrame)
--   PoseRig.Limbs(rig): { [BasePart]: boolean }  -- pièces laissées libres (le reste est ancré)

export type Pose = { [string]: CFrame }
export type Rig = {
	model: Model,
	root: BasePart,
	rootOffset: CFrame, -- pivot -> racine
	motors: { [string]: Motor6D },
	parentOf: { [BasePart]: Motor6D },
	parts: { [string]: BasePart },
	limbs: { [BasePart]: boolean },
}

local PoseRig = {}

local function isJoint(item: Instance): boolean
	return item:IsA("JointInstance") or item:IsA("WeldConstraint") or item:IsA("RigidConstraint")
end

local function ends(item: Instance): (BasePart?, BasePart?)
	if item:IsA("JointInstance") then
		return item.Part0, item.Part1
	elseif item:IsA("WeldConstraint") then
		return item.Part0, item.Part1
	elseif item:IsA("RigidConstraint") then
		local a0, a1 = item.Attachment0, item.Attachment1
		local p0 = if a0 and a0.Parent and a0.Parent:IsA("BasePart") then a0.Parent else nil
		local p1 = if a1 and a1.Parent and a1.Parent:IsA("BasePart") then a1.Parent else nil
		return p0, p1
	end
	return nil, nil
end

function PoseRig.Prepare(model: Model): Rig?
	local found = model:FindFirstChild("HumanoidRootPart")
	local root: BasePart? = if found and found:IsA("BasePart") then found else model.PrimaryPart
	if root == nil then
		return nil
	end
	-- Avatars à articulations AnimationConstraint (mise à niveau des articulations Roblox) : chaque AnimationConstraint
	-- est remplacée par un Motor6D équivalent (C0/C1 = repères des deux Attachments) sur la COPIE de la cinématique,
	-- pour que la pose et la cinématique directe ci-dessous s'appliquent comme sur nos mannequins (Studio Director).
	for _, item in model:GetDescendants() do
		if item:IsA("AnimationConstraint") then
			local a0, a1 = item.Attachment0, item.Attachment1
			local p0 = if a0 and a0.Parent and a0.Parent:IsA("BasePart") then a0.Parent else nil
			local p1 = if a1 and a1.Parent and a1.Parent:IsA("BasePart") then a1.Parent else nil
			if a0 and a1 and p0 and p1 then
				local motor = Instance.new("Motor6D")
				motor.Name = item.Name
				motor.Part0 = p0
				motor.Part1 = p1
				motor.C0 = a0.CFrame
				motor.C1 = a1.CFrame
				motor.Parent = p1
				item:Destroy()
			end
		elseif item:IsA("BallSocketConstraint") or item:IsA("HingeConstraint") then
			item.Enabled = false
		end
	end
	local motors: { [string]: Motor6D } = {}
	local parentOf: { [BasePart]: Motor6D } = {}
	local parts: { [string]: BasePart } = {}
	local links: { [BasePart]: { BasePart } } = {}
	local function link(a: BasePart, b: BasePart)
		links[a] = links[a] or {}
		links[b] = links[b] or {}
		table.insert(links[a], b)
		table.insert(links[b], a)
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			if parts[item.Name] == nil then
				parts[item.Name] = item
			end
		end
		if isJoint(item) then
			local p0, p1 = ends(item)
			if p0 and p1 and p0:IsDescendantOf(model) and p1:IsDescendantOf(model) then
				link(p0, p1)
				if item:IsA("Motor6D") then
					motors[item.Name] = item
					parentOf[p1] = item
				end
			end
		end
	end
	if motors.Root == nil or motors.Waist == nil then
		return nil -- pas un R15 (R6 : « RootJoint ») : le personnage reste droit (repli de la scène)
	end
	-- Pièces reliées à la racine par des articulations : libres, sans masse (l'ensemble est ancré par la racine) ;
	-- toutes les autres pièces sont ANCRÉES. Aucune collision, aucun contact, aucun rayon.
	local limbs: { [BasePart]: boolean } = {}
	local queue: { BasePart } = { root :: BasePart }
	limbs[root :: BasePart] = true
	local head = 1
	while head <= #queue do
		local part = queue[head]
		head += 1
		for _, other in links[part] or {} do
			if not limbs[other] then
				limbs[other] = true
				table.insert(queue, other)
			end
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanTouch = false
			item.CanQuery = false
			if item == root then
				item.Anchored = true
			elseif limbs[item] then
				item.Anchored = false
				item.Massless = true
			else
				item.Anchored = true
			end
		end
	end
	limbs[root :: BasePart] = nil
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		pcall(function()
			humanoid.EvaluateStateMachine = false
		end)
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	return {
		model = model,
		root = root :: BasePart,
		rootOffset = model:GetPivot():ToObjectSpace((root :: BasePart).CFrame),
		motors = motors,
		parentOf = parentOf,
		parts = parts,
		limbs = limbs,
	}
end

function PoseRig.Limbs(rig: Rig): { [BasePart]: boolean }
	return rig.limbs
end

function PoseRig.FromDegrees(def: { [string]: { number } }): Pose
	local pose: Pose = {}
	for joint, angles in def do
		pose[joint] = CFrame.Angles(math.rad(angles[1] or 0), math.rad(angles[2] or 0), math.rad(angles[3] or 0))
	end
	return pose
end

function PoseRig.With(pose: Pose, joint: string, value: CFrame): Pose
	local out = table.clone(pose)
	out[joint] = value
	return out
end

function PoseRig.Apply(rig: Rig, pose: Pose)
	for name, motor in rig.motors do
		local value = pose[name] or CFrame.identity
		if motor.Transform ~= value then
			motor.Transform = value
		end
	end
end

function PoseRig.Place(rig: Rig, pivot: CFrame)
	rig.model:PivotTo(pivot)
end

local function partFrame(rig: Rig, part: BasePart, pose: Pose?, rootFrame: CFrame, depth: number): CFrame
	if part == rig.root or depth > 20 then
		return rootFrame
	end
	local motor = rig.parentOf[part]
	if motor == nil or motor.Part0 == nil then
		return rootFrame * rig.root.CFrame:ToObjectSpace(part.CFrame)
	end
	local transform = if pose then (pose[motor.Name] or CFrame.identity) else motor.Transform
	local parent = partFrame(rig, motor.Part0 :: BasePart, pose, rootFrame, depth + 1)
	return parent * motor.C0 * transform * motor.C1:Inverse()
end

local function rootFrameOf(rig: Rig, pivot: CFrame?): CFrame
	return if pivot then pivot * rig.rootOffset else rig.root.CFrame
end

function PoseRig.PartCFrame(rig: Rig, partName: string, pose: Pose?, pivot: CFrame?): CFrame?
	local part = rig.parts[partName]
	if part == nil then
		return nil
	end
	return partFrame(rig, part, pose, rootFrameOf(rig, pivot), 0)
end

function PoseRig.JointPosition(rig: Rig, jointName: string, pose: Pose?, pivot: CFrame?): Vector3?
	local motor = rig.motors[jointName]
	if motor == nil or motor.Part0 == nil then
		return nil
	end
	local transform = if pose then (pose[motor.Name] or CFrame.identity) else motor.Transform
	local parent = partFrame(rig, motor.Part0 :: BasePart, pose, rootFrameOf(rig, pivot), 0)
	return (parent * motor.C0 * transform).Position
end

-- Paume de la main (un peu sous le centre de la pièce, le long du bras).
function PoseRig.PalmPosition(rig: Rig, side: "Right" | "Left", pose: Pose?, pivot: CFrame?): Vector3?
	local hand = rig.parts[`{side}Hand`]
	local frame = PoseRig.PartCFrame(rig, `{side}Hand`, pose, pivot)
	if hand == nil or frame == nil then
		return nil
	end
	return (frame * CFrame.new(0, -hand.Size.Y * 0.3, 0)).Position
end

export type ReachOptions = { side: ("Right" | "Left")?, yaw: number?, minDeg: number?, maxDeg: number? }

-- Bras tendu vers `target` : l'angle avant de l'épaule (pas de 2°) qui met la paume à la hauteur de la cible, puis le
-- personnage glisse à l'horizontale (au plus `maxShift` studs) pour que la paume tombe dessus. Renvoie la pose, le
-- nouveau pivot et l'écart restant (studs).
function PoseRig.SolveReach(
	rig: Rig,
	pose: Pose,
	pivot: CFrame,
	target: Vector3,
	maxShift: number,
	opts: ReachOptions?
): (Pose, CFrame, number)
	local side = if opts and opts.side then opts.side else "Right"
	local yaw = math.rad(if opts and opts.yaw then opts.yaw else 0)
	local minDeg = if opts and opts.minDeg then opts.minDeg else 0
	local maxDeg = if opts and opts.maxDeg then opts.maxDeg else 150
	local joint = `{side}Shoulder`
	local base = pose[joint] or CFrame.identity
	local _, baseY, baseZ = base:ToEulerAnglesXYZ()
	local bestPose, bestError = pose, math.huge
	for degrees = minDeg, maxDeg, 2 do
		local candidate =
			PoseRig.With(pose, joint, CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(degrees), baseY, baseZ))
		local palm = PoseRig.PalmPosition(rig, side, candidate, pivot)
		if palm then
			local err = math.abs(palm.Y - target.Y)
			if err < bestError then
				bestPose, bestError = candidate, err
			end
		end
	end
	local palm = PoseRig.PalmPosition(rig, side, bestPose, pivot)
	if palm == nil then
		return pose, pivot, math.huge
	end
	local delta = Vector3.new(target.X - palm.X, 0, target.Z - palm.Z)
	if delta.Magnitude > maxShift then
		delta = delta.Unit * maxShift
	end
	local moved = pivot + delta
	local finalPalm = PoseRig.PalmPosition(rig, side, bestPose, moved) or palm
	return bestPose, moved, (finalPalm - target).Magnitude
end

-- Assis : hanches au-dessus de l'assise (`seat` = point de l'assise, face du personnage = LookVector du pivot), angle
-- des hanches (genoux à l'opposé : tibias verticaux) choisi pour que les semelles touchent le sol. Le personnage est
-- déplacé (3 axes) pour que le milieu des hanches tombe sur l'assise, un peu en arrière de son bord.
function PoseRig.SolveSit(rig: Rig, pose: Pose, pivot: CFrame, seat: Vector3, groundY: number): (Pose, CFrame)
	local thigh = rig.parts.LeftUpperLeg
	local lift = if thigh then math.min(thigh.Size.Z, thigh.Size.X) * 0.45 else 0.45
	local back = -pivot.LookVector * 0.15
	local target = seat + Vector3.new(0, lift, 0) + back
	local bestPose, bestPivot, bestCost = pose, pivot, math.huge
	for degrees = 40, 95, 1 do
		local candidate = table.clone(pose)
		local hip = CFrame.Angles(math.rad(degrees), 0, 0)
		local knee = CFrame.Angles(math.rad(-degrees), 0, 0)
		candidate.LeftHip, candidate.RightHip = hip, hip
		candidate.LeftKnee, candidate.RightKnee = knee, knee
		local left = PoseRig.JointPosition(rig, "LeftHip", candidate, pivot)
		local right = PoseRig.JointPosition(rig, "RightHip", candidate, pivot)
		if left == nil or right == nil then
			break
		end
		local moved = pivot + (target - (left + right) / 2)
		local sole = math.huge
		for _, name in { "LeftFoot", "RightFoot" } do
			local foot = rig.parts[name]
			local frame = PoseRig.PartCFrame(rig, name, candidate, moved)
			if foot and frame then
				sole = math.min(sole, frame.Position.Y - foot.Size.Y / 2)
			end
		end
		if sole == math.huge then
			sole = groundY
		end
		local gap = sole - groundY
		local cost = if gap < 0 then -gap * 3 else gap
		if cost < bestCost then
			bestPose, bestPivot, bestCost = candidate, moved, cost
		end
	end
	return bestPose, bestPivot
end

return PoseRig
