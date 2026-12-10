--!strict
-- R15Fx : petites particules des clips R15 du lot 2 (DEC-103, « monde vivant ») : bouffée de neige quand un skieur tombe et s'époussette, buée devant les mains froides, vapeur légère au-dessus du chocolat. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- Budget PS5 et mobile (Art Bible §55.3) : UN point d'émission réutilisé (Part invisible déplacée, Emit() seulement :
-- aucun débit continu) pour la neige et la buée ; vapeur : un émetteur lent (Rate 1,5) par gobelet MONTRÉ, coupé quand
-- le gobelet est caché. Rien avec « réduire les mouvements » ni avec les effets visuels désactivés : c'est l'appelant
-- qui passe `allowed` (Characters/VisitorExtras).
--
-- API : R15Fx.Puff(kind: "Snow" | "Breath", position: Vector3, allowed: boolean) ; R15Fx.Steam(cup: BasePart, on: boolean)

local Workspace = game:GetService("Workspace")

local R15Fx = {}

local SNOW_TEXTURE = "rbxasset://textures/particles/smoke_main.dds" -- texture intégrée au moteur Roblox
local SNOW_COUNT = 7
local BREATH_COUNT = 4

local holder: BasePart? = nil
local emitters: { [string]: ParticleEmitter } = {}
local steams: { [BasePart]: ParticleEmitter } = setmetatable({}, { __mode = "k" }) :: any

local function emitter(parent: Instance, name: string, color: Color3, size: number, life: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = SNOW_TEXTURE
	e.Rate = 0
	e.Color = ColorSequence.new(color)
	e.LightInfluence = 1
	e.Lifetime = NumberRange.new(life * 0.7, life)
	e.Speed = NumberRange.new(1, 2.5)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Drag = 3
	e.Acceleration = Vector3.new(0, -1.5, 0)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.6),
		NumberSequenceKeypoint.new(1, size),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = parent
	return e
end

local function point(): BasePart
	local existing = holder
	if existing and existing.Parent then
		return existing
	end
	local part = Instance.new("Part")
	part.Name = "MET_R15Fx"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	emitters.Snow = emitter(part, "Snow", Color3.fromHex("F4F7FB"), 1.4, 0.9)
	local breath = emitter(part, "Breath", Color3.fromHex("FFFFFF"), 0.9, 1.1)
	breath.Acceleration = Vector3.new(0, 0.6, 0)
	breath.Speed = NumberRange.new(0.6, 1.2)
	breath.SpreadAngle = Vector2.new(20, 20)
	emitters.Breath = breath
	part.Parent = Workspace
	holder = part
	return part
end

function R15Fx.Puff(kind: "Snow" | "Breath", position: Vector3, allowed: boolean)
	if not allowed then
		return
	end
	local part = point()
	part.CFrame = CFrame.new(position)
	local e = emitters[kind]
	if e then
		e:Emit(if kind == "Snow" then SNOW_COUNT else BREATH_COUNT)
	end
end

-- Vapeur au-dessus d'un gobelet montré (créée une fois par gobelet, puis seulement allumée ou éteinte).
function R15Fx.Steam(cup: BasePart, on: boolean)
	local e = steams[cup]
	if e == nil then
		if not on then
			return
		end
		local attachment = Instance.new("Attachment")
		attachment.Name = "Steam"
		-- Le gobelet est un cylindre couché sur son axe X (Characters/R15Rig.SetProp) : le haut est +X.
		attachment.Position = Vector3.new(cup.Size.X / 2, 0, 0)
		attachment.Parent = cup
		local made = emitter(attachment, "Steam", Color3.fromHex("F2F2F2"), 0.35, 1.6)
		made.Acceleration = Vector3.new(0, 0.8, 0)
		made.Speed = NumberRange.new(0.3, 0.6)
		made.SpreadAngle = Vector2.new(10, 10)
		made.Drag = 0
		made.Rate = 1.5
		steams[cup] = made
		e = made
	end
	local s = e :: ParticleEmitter
	if s.Enabled ~= on then
		s.Enabled = on
	end
end

return R15Fx
