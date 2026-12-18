--!strict
-- BoltRig : ce que l'on voit dans le gros plan de la réparation (« nouvelle boucle du début ») : le gant du joueur, la clé dorée de Marcel (HandsOn/GoldenKey, la même partout) plantée sur le boulon, le boulon rouillé du décor qui tourne, la rouille qui tombe, les étincelles. Pièces simples locales, sans collision. Propriétaire : lead-luau-developer.
--
-- Repère : celui du kit du téléski (pivot de la poulie, -Z vers l'aval, donc vers le joueur). La clé est debout sur le
-- boulon (tige vers le bas) et tourne autour de la verticale ; l'avant-bras vient du bas de l'image, à droite.
--
-- API :
--   BoltRig.New(kit, bolt, boltParts, scale, glove): Rig  -- `glove` faux : la clé seule (sans plan de caméra)
--   BoltRig.Update(rig, pose, now)                         -- pose : Utilities/RepairLiftRules.Pose
--   BoltRig.Rust(rig, count), BoltRig.Sparks(rig, count)
--   BoltRig.Destroy(rig)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RepairLiftRules = require(Shared:WaitForChild("Utilities"):WaitForChild("RepairLiftRules"))
local GoldenKey = require(script.Parent:WaitForChild("GoldenKey"))

local BoltRig = {}

type Piece = { part: BasePart, offset: CFrame, open: number }
type Turning = { part: BasePart, from: CFrame }
export type Rig = {
	folder: Model,
	key: GoldenKey.Key,
	kit: CFrame,
	bolt: CFrame, -- tête du boulon, orientée comme le kit
	boltParts: { Turning },
	glove: { Piece },
	sleeve: BasePart?,
	scale: number,
	rust: ParticleEmitter,
	sparks: ParticleEmitter,
}

local LEATHER = Color3.fromHex("8A5A34")
local LEATHER_DARK = Color3.fromHex("6E4527")
local FUR = Color3.fromHex("EFE8DC")
local SLEEVE = Color3.fromHex("2F4A6B")
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local KEY_HEIGHT = 1.4 -- de l'anneau au bout de la clé (échelle 1), un peu enfoncé dans le boulon
local ELBOW = Vector3.new(-1.5, -0.85, -2.2) -- depuis l'anneau, au repos (repère du kit)
local ELBOW_PULL = Vector3.new(-0.3, 0.12, -0.45) -- l'épaule recule
local WRIST = 0.62 -- de l'anneau au poignet

local function part(parent: Instance, name: string, size: Vector3, color: Color3, round: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Fabric
	p.Size = size
	p.Color = color
	if round then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	p.Parent = parent
	return p
end

-- Gant : -Z vers l'anneau (origine), paume derrière, quatre doigts d'un côté et le pouce de l'autre.
local function buildGlove(folder: Model, s: number): { Piece }
	local pieces: { Piece } = {}
	local function add(name: string, size: Vector3, at: CFrame, color: Color3, round: boolean, open: number)
		local p = part(folder, name, size * s, color, round)
		table.insert(pieces, { part = p, offset = CFrame.new(at.Position * s) * at.Rotation, open = open * s })
	end
	add("Palm", Vector3.new(0.5, 0.72, 0.62), CFrame.new(0, -0.02, 0.36), LEATHER, true, 0)
	for finger = 0, 3 do
		local y = 0.23 - finger * 0.15
		local reach = if finger == 0 or finger == 3 then 0.02 else 0.07
		add(
			"Finger",
			Vector3.new(0.17, 0.17, 0.5),
			CFrame.new(-0.14, y, 0.03 - reach) * CFrame.Angles(0, math.rad(-8), 0),
			LEATHER,
			true,
			-1
		)
		add("Tip", Vector3.new(0.2, 0.15, 0.16), CFrame.new(-0.06, y, -0.2 - reach), LEATHER_DARK, true, -1)
	end
	add(
		"Thumb",
		Vector3.new(0.19, 0.2, 0.5),
		CFrame.new(0.15, 0.12, 0.05) * CFrame.Angles(0, math.rad(14), 0),
		LEATHER,
		true,
		1
	)
	add("Cuff", Vector3.new(0.66, 0.66, 0.3), CFrame.new(0, -0.02, WRIST), FUR, true, 0)
	return pieces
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

function BoltRig.New(kit: CFrame, bolt: Vector3, boltParts: { BasePart }, scale: number, glove: boolean): Rig
	local folder = Instance.new("Model")
	folder.Name = "Prop_BoltRig"
	local key = GoldenKey.New(folder, scale)
	local at = CFrame.new(bolt) * kit.Rotation
	local turning: { Turning } = {}
	for _, p in boltParts do
		table.insert(turning, { part = p, from = p.CFrame })
	end
	local holder = part(folder, "Effects", Vector3.one * 0.1, LEATHER, false)
	holder.Transparency = 1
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
	-- Le gant garde la proportion de la clé (clé de l'ouverture : échelle 0,75).
	local gloveScale = scale / 0.75
	local sleeve: BasePart? = nil
	if glove then
		local p = part(folder, "Sleeve", Vector3.new(2, 0.52, 0.52) * gloveScale, SLEEVE, false)
		p.Shape = Enum.PartType.Cylinder
		sleeve = p
	end
	local rig: Rig = {
		folder = folder,
		key = key,
		kit = kit,
		bolt = at,
		boltParts = turning,
		glove = if glove then buildGlove(folder, gloveScale) else {},
		sleeve = sleeve,
		scale = scale,
		rust = rust,
		sparks = sparks,
	}
	BoltRig.Update(rig, RepairLiftRules.Pose(0, 0), 0)
	folder.Parent = Workspace.CurrentCamera or Workspace
	return rig
end

function BoltRig.Update(rig: Rig, pose: RepairLiftRules.Pose, now: number)
	local shiver = pose.tremble * math.rad(1.6) * math.sin(now * 140)
	local turn = pose.turn + shiver
	for _, piece in rig.boltParts do
		-- Autour de la verticale qui passe par la tête du boulon.
		piece.part.CFrame = rig.bolt * CFrame.Angles(0, turn, 0) * rig.bolt:ToObjectSpace(piece.from)
	end
	local height = KEY_HEIGHT * rig.scale
	GoldenKey.Place(rig.key, rig.bolt * CFrame.Angles(0, turn, 0) * CFrame.new(0, height, 0))
	local sleeve = rig.sleeve
	if sleeve == nil then
		return
	end
	local s = rig.scale / 0.75
	local ring = (rig.bolt * CFrame.new(0, height + 0.12 * pose.lift * s, 0)).Position
	local elbow = ring + rig.kit:VectorToWorldSpace((ELBOW + ELBOW_PULL * pose.pull) * s)
	-- Le poignet accompagne le tour ; la manche relie le poignet au coude, hors de l'image.
	local aim = CFrame.lookAt(ring, ring + (ring - elbow))
	local hand = CFrame.new(ring) * CFrame.Angles(0, pose.grip * 0.55 + shiver, 0) * aim.Rotation
	for _, piece in rig.glove do
		piece.part.CFrame = hand * CFrame.new(piece.open * 0.09 * pose.lift, 0, 0) * piece.offset
	end
	local wrist = (hand * CFrame.new(0, 0, WRIST * s)).Position
	local span = elbow - wrist
	sleeve.Size = Vector3.new(span.Magnitude, sleeve.Size.Y, sleeve.Size.Z)
	sleeve.CFrame = CFrame.lookAt(wrist + span / 2, elbow) * CFrame.Angles(0, math.rad(90), 0)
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
