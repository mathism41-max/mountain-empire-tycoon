--!strict
-- GadgetEffectService : effets VISUELS seuls des objets du sac sans capacité (Thermos : vapeur ; Pelle : gerbe de neige devant le joueur), branchés sur BagService.RegisterItemUse. Propriétaire : lead-luau-developer.
-- DEC-097 point 30 (J8 du rapport QA du jalon) : aucun effet de jeu, aucun argent, aucune XP, aucune réputation, aucune
-- collision. La recharge est celle de BagService (BagRules.InstantCooldown, 3 s au moins). Les particules sont créées
-- par le serveur (vues par tous les joueurs proches), bornées en nombre et détruites après EFFECT_SECONDS.
-- Limite : le geste « boire » de l'avatar demande une animation publiée sur le compte du créateur (DEC-025) : pas
-- d'animation tant qu'elle n'existe pas, seulement la vapeur au-dessus de la tête.
--
-- API publique : aucune (les effets passent par la Remote BagUse de BagService).

local Debris = game:GetService("Debris")

local BagService = require(script.Parent.BagService)

local THERMOS_ID = "GadgetThermos"
local SHOVEL_ID = "GadgetShovel"
local EFFECT_SECONDS = 3
local SHOVEL_REACH = 4 -- studs devant le joueur
local SHOVEL_PARTICLES = 40
local SNOW = Color3.fromRGB(245, 248, 255)
local STEAM = Color3.fromRGB(235, 235, 235)

local GadgetEffectService = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

local function emitter(color: Color3, speed: NumberRange, size: number, rate: number): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Color = ColorSequence.new(color)
	particles.Lifetime = NumberRange.new(0.8, 1.4)
	particles.Speed = speed
	particles.SpreadAngle = Vector2.new(20, 20)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.4),
		NumberSequenceKeypoint.new(1, size),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.Rate = rate
	particles.LightEmission = 0
	return particles
end

-- Thermos : vapeur légère au-dessus de la tête pendant EFFECT_SECONDS.
local function thermos(player: Player, _itemId: string): boolean
	local character = player.Character
	local head = if character then character:FindFirstChild("Head") else nil
	if head == nil or not head:IsA("BasePart") then
		return false
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "MET_ThermosSteam"
	attachment.Position = Vector3.new(0, 0.4, -0.6)
	local steam = emitter(STEAM, NumberRange.new(0.6, 1.2), 0.6, 12)
	steam.Acceleration = Vector3.new(0, 1.5, 0)
	steam.Parent = attachment
	attachment.Parent = head
	task.delay(EFFECT_SECONDS - 1, function()
		steam.Enabled = false
	end)
	Debris:AddItem(attachment, EFFECT_SECONDS + 1)
	return true
end

-- Pelle : une gerbe de neige soulevée devant le joueur (une rafale, aucune pièce, aucune collision).
local function shovel(player: Player, _itemId: string): boolean
	local root = rootOf(player)
	if root == nil then
		return false
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "MET_ShovelSnow"
	attachment.Position = Vector3.new(0, -2.5, -SHOVEL_REACH)
	local snow = emitter(SNOW, NumberRange.new(6, 10), 0.5, 0)
	snow.EmissionDirection = Enum.NormalId.Top
	snow.Acceleration = Vector3.new(0, -18, 0)
	snow.SpreadAngle = Vector2.new(35, 35)
	snow.Parent = attachment
	attachment.Parent = root
	snow:Emit(SHOVEL_PARTICLES)
	Debris:AddItem(attachment, EFFECT_SECONDS)
	return true
end

function GadgetEffectService.Init()
	BagService.RegisterItemUse(THERMOS_ID, thermos)
	BagService.RegisterItemUse(SHOVEL_ID, shovel)
end

return GadgetEffectService
