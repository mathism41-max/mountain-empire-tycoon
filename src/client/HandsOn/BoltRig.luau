--!strict
-- BoltRig : ce que l'on voit dans le gros plan de la réparation (« nouvelle boucle du début ») : le VRAI bras droit du joueur (copie de son avatar : peau et chemise), la clé de serrage de Marcel (HandsOn/MarcelWrench, la même partout) sur le boulon, le boulon rouillé du décor qui tourne, la rouille qui tombe, les étincelles. Sans collision. Propriétaire : lead-luau-developer.
--
-- Repère : celui du kit du téléski (pivot de la poulie, -Z vers l'aval, donc vers le joueur ; +X à droite). La clé est à
-- plat, mâchoire sur le boulon, poignée vers le joueur ; chaque appui la fait tourner d'un quart de tour dans le sens des
-- aiguilles d'une montre (vu du dessus), puis la main la soulève et la replace pour le tour suivant.
--
-- API :
--   BoltRig.New(kit, bolt, boltParts, scale, character?): Rig  -- sans personnage : la clé seule (sans plan de caméra)
--   BoltRig.Update(rig, pose, now)                         -- pose : Utilities/RepairLiftRules.Pose
--   BoltRig.Rust(rig, count), BoltRig.Sparks(rig, count)
--   BoltRig.Destroy(rig)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RepairLiftRules = require(Shared:WaitForChild("Utilities"):WaitForChild("RepairLiftRules"))
local MarcelWrench = require(script.Parent:WaitForChild("MarcelWrench"))
local Props = require(script.Parent.Parent:WaitForChild("Cinematic"):WaitForChild("Props"))

local BoltRig = {}

type Limb = { part: BasePart, offset: CFrame } -- depuis la main
type Turning = { part: BasePart, from: CFrame }
export type Rig = {
	folder: Model,
	key: MarcelWrench.Key,
	kit: CFrame,
	bolt: CFrame, -- tête du boulon, orientée comme le kit
	boltParts: { Turning },
	arm: { Limb },
	rust: ParticleEmitter,
	sparks: ParticleEmitter,
}

local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local START = math.rad(45) -- angle de la poignée avant un tour : le quart de tour est centré face au joueur
local SHOULDER = Vector3.new(2.6, 0.9, -3.4) -- l'épaule, depuis le boulon (repère du kit)
local SHOULDER_PULL = Vector3.new(0.25, 0.08, -0.35) -- elle recule pendant l'effort
local LIFT = 0.4 -- la clé quitte le boulon pour se replacer (studs)
local PALM = 0.15 -- du centre de la main à la poignée
local DROP = 0.14 -- la mâchoire descend autour de la tête du boulon (studs)

-- Bras droit d'une copie de l'avatar, bien droit ; tout le reste de la copie est invisible. Le Humanoid reste : sans lui,
-- la chemise du joueur ne se dessine pas. Avatar sans bras R15 : liste vide, la clé tourne seule.
local function buildArm(folder: Model, character: Model): { Limb }
	local copy = Props.AvatarCopy(character)
	if copy == nil then
		return {}
	end
	local function limb(name: string): BasePart?
		local item = copy:FindFirstChild(name)
		return if item and item:IsA("BasePart") then item else nil
	end
	local function joint(of: BasePart, name: string): CFrame?
		local item = of:FindFirstChild(name)
		return if item and item:IsA("Attachment") then item.CFrame else nil
	end
	local hand, lower, upper = limb("RightHand"), limb("RightLowerArm"), limb("RightUpperArm")
	if hand == nil or lower == nil or upper == nil then
		copy:Destroy()
		return {}
	end
	local wrist = joint(hand, "RightWristRigAttachment") or CFrame.new(0, hand.Size.Y / 2, 0)
	local lowerEnd = joint(lower, "RightWristRigAttachment") or CFrame.new(0, -lower.Size.Y / 2, 0)
	local elbow = joint(lower, "RightElbowRigAttachment") or CFrame.new(0, lower.Size.Y / 2, 0)
	local upperEnd = joint(upper, "RightElbowRigAttachment") or CFrame.new(0, -upper.Size.Y / 2, 0)
	local lowerAt = wrist * lowerEnd:Inverse()
	local arm: { Limb } = {
		{ part = hand, offset = CFrame.identity },
		{ part = lower, offset = lowerAt },
		{ part = upper, offset = lowerAt * elbow * upperEnd:Inverse() },
	}
	for _, item in copy:GetDescendants() do
		if item:IsA("Accessory") or item:IsA("JointInstance") or item:IsA("AnimationConstraint") then
			item:Destroy()
		elseif item:IsA("Decal") then
			item.Transparency = 1
		elseif item:IsA("BasePart") then
			item.LocalTransparencyModifier = 0
			item.CastShadow = false
			if item ~= hand and item ~= lower and item ~= upper then
				item.Transparency = 1
			end
		end
	end
	copy.Name = "PlayerArm"
	copy.Parent = folder
	return arm
end

local function emitter(parent: Instance, color: ColorSequence, glow: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARK_TEXTURE
	e.Color = color
	e.LightEmission = glow
	e.Rate = 0
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = parent
	return e
end

function BoltRig.New(kit: CFrame, bolt: Vector3, boltParts: { BasePart }, scale: number, character: Model?): Rig
	local folder = Instance.new("Model")
	folder.Name = "Prop_BoltRig"
	local key = MarcelWrench.New(folder, scale)
	local at = CFrame.new(bolt) * kit.Rotation
	local turning: { Turning } = {}
	for _, p in boltParts do
		table.insert(turning, { part = p, from = p.CFrame })
	end
	local holder = Instance.new("Part")
	holder.Name = "Effects"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Size = Vector3.one * 0.1
	holder.Transparency = 1
	holder.Parent = folder
	holder.CFrame = at * CFrame.new(0, 0.05, 0)
	local rust = emitter(holder, ColorSequence.new(Color3.fromHex("8A4B26"), Color3.fromHex("5B3018")), 0)
	rust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 0.05) })
	rust.Lifetime = NumberRange.new(0.5, 0.9)
	rust.Speed = NumberRange.new(0.6, 2.2)
	rust.Acceleration = Vector3.new(0, -14, 0)
	local sparks = emitter(holder, ColorSequence.new(Color3.fromHex("FFE2A0"), Color3.fromHex("FF8A3C")), 1)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.25, 0.6)
	sparks.Speed = NumberRange.new(5, 13)
	sparks.Acceleration = Vector3.new(0, -30, 0)
	local rig: Rig = {
		folder = folder,
		key = key,
		kit = kit,
		bolt = at,
		boltParts = turning,
		arm = if character then buildArm(folder, character) else {},
		rust = rust,
		sparks = sparks,
	}
	BoltRig.Update(rig, RepairLiftRules.Pose(0, 0), 0)
	folder.Parent = Workspace.CurrentCamera or Workspace
	return rig
end

function BoltRig.Update(rig: Rig, pose: RepairLiftRules.Pose, now: number)
	local shiver = pose.tremble * math.rad(1.6) * math.sin(now * 140)
	for _, piece in rig.boltParts do
		-- Autour de la verticale qui passe par la tête du boulon, dans le sens du serrage.
		piece.part.CFrame = rig.bolt * CFrame.Angles(0, -(pose.turn + shiver), 0) * rig.bolt:ToObjectSpace(piece.from)
	end
	-- La poignée : `back` va du boulon vers la main.
	local up = rig.bolt.UpVector
	local back = (rig.bolt * CFrame.Angles(0, START - pose.grip - shiver, 0)).LookVector
	local jaw = rig.bolt.Position + up * (LIFT * pose.lift - DROP)
	local key = CFrame.fromMatrix(Vector3.zero, back:Cross(up), back, up)
	key = key + (jaw - key:VectorToWorldSpace(rig.key.jaw))
	MarcelWrench.Place(rig.key, key)
	if #rig.arm == 0 then
		return
	end
	-- Le bras part de la poignée vers l'épaule, hors de l'image ; les doigts se ferment autour du manche.
	local shoulder = rig.bolt.Position + rig.kit:VectorToWorldSpace(SHOULDER + SHOULDER_PULL * pose.pull)
	local along = (shoulder - key.Position).Unit
	local side = along:Cross(back)
	side = if side.Magnitude > 0.05 then side.Unit else up
	local hand = CFrame.fromMatrix(key.Position + along * PALM, side, along)
	for _, limb in rig.arm do
		limb.part.CFrame = hand * limb.offset
	end
end

function BoltRig.Rust(rig: Rig, count: number)
	rig.rust:Emit(count)
end

function BoltRig.Sparks(rig: Rig, count: number)
	rig.sparks:Emit(count)
end

-- Le boulon du décor est rendu tel qu'il était (geste abandonné) ; s'il est déjà remplacé, rien à rendre.
function BoltRig.Destroy(rig: Rig)
	for _, piece in rig.boltParts do
		if piece.part.Parent ~= nil then
			piece.part.CFrame = piece.from
		end
	end
	rig.folder:Destroy()
end

return BoltRig
