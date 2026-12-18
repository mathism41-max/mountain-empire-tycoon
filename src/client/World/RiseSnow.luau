--!strict
-- RiseSnow : neige projetée autour d'un bâtiment qui sort du sol (demande du créateur, 2026-12-18), affichage seulement. Propriétaire : lead-luau-developer.
--
-- - À la sortie : une gerbe de mottes et de poudreuse le long des quatre côtés, vers le haut et l'extérieur, qui retombe.
-- - À la retombée (RiseRules.LandAt) : un souffle de poudreuse au ras du sol.
-- - Quantités : RiseRules.SnowCounts (longueur du côté, niveau d'effets de SnowLifeController ; « Off » : rien).
-- - Pièces d'émission locales, invisibles, sans collision, détruites après la dernière particule.
--
-- API : RiseSnow.Play(center, size) -- repère au sol, au centre de l'emprise ; taille du bâtiment (studs)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local RiseRules = require(Shared:WaitForChild("Utilities"):WaitForChild("RiseRules"))
local SnowLife = require(Shared:WaitForChild("Config"):WaitForChild("SnowLife"))

local CFG = SnowLife.TreeSnow
local TILT = math.rad(28) -- la gerbe part un peu vers l'extérieur
local CLEANUP_SECONDS = 3
local SHADE = Color3.fromHex("C3D6EE") -- neige à l'ombre : se détache du sol blanc

local RiseSnow = {}

local function keys(...: number): NumberSequence
	local list = { ... }
	local points = {}
	for k = 1, #list, 2 do
		table.insert(points, NumberSequenceKeypoint.new(list[k], list[k + 1]))
	end
	return NumberSequence.new(points)
end

local function emitter(part: BasePart, name: string, texture: string): ParticleEmitter
	local made = Instance.new("ParticleEmitter")
	made.Name = name
	made.Texture = texture
	made.Rate = 0
	made.EmissionDirection = Enum.NormalId.Top
	made.Color = ColorSequence.new(CFG.SnowColor)
	made.Rotation = NumberRange.new(0, 360)
	made.LightInfluence = 0.8
	made.Parent = part
	return made
end

local function edge(
	parent: Instance,
	frame: CFrame,
	length: number
): (ParticleEmitter, ParticleEmitter, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = "Edge"
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(length, 0.4, 1)
	part.CFrame = frame

	-- Petites mottes de neige : montent haut, retombent vite.
	local flakes = emitter(part, "Clods", CFG.PowderTexture)
	flakes.Color = ColorSequence.new(CFG.SnowColor, SHADE)
	flakes.Lifetime = NumberRange.new(0.7, 1.2)
	flakes.Speed = NumberRange.new(16, 34)
	flakes.SpreadAngle = Vector2.new(24, 24)
	flakes.Acceleration = Vector3.new(0, -60, 0)
	flakes.Drag = 0.6
	flakes.RotSpeed = NumberRange.new(-200, 200)
	flakes.Size = keys(0, 1.1, 1, 0.6)
	flakes.Transparency = keys(0, 0, 0.8, 0.1, 1, 1)

	-- Gerbe de poudreuse : épaisse au départ, gonfle, puis se dissipe.
	local powder = emitter(part, "Powder", CFG.PowderTexture)
	powder.Color = ColorSequence.new(CFG.SnowColor, SHADE)
	powder.Lifetime = NumberRange.new(0.7, 1.4)
	powder.Speed = NumberRange.new(12, 30)
	powder.SpreadAngle = Vector2.new(22, 22)
	powder.Acceleration = Vector3.new(0, -12, 0)
	powder.Drag = 3
	powder.RotSpeed = NumberRange.new(-60, 60)
	powder.Size = keys(0, 1.6, 0.3, 3.6, 1, 5.5)
	powder.Transparency = keys(0, 0.1, 0.4, 0.35, 1, 1)

	local ground = emitter(part, "Ground", CFG.PowderTexture)
	ground.EmissionDirection = Enum.NormalId.Back -- +Z de la pièce : l'extérieur
	ground.Color = ColorSequence.new(SHADE)
	ground.Lifetime = NumberRange.new(0.6, 1.2)
	ground.Speed = NumberRange.new(10, 20)
	ground.SpreadAngle = Vector2.new(20, 10)
	ground.Drag = 3.5
	ground.RotSpeed = NumberRange.new(-30, 30)
	ground.Size = keys(0, 1.2, 1, 4)
	ground.Transparency = keys(0, 0.3, 1, 1)

	part.Parent = parent
	return flakes, powder, ground
end

function RiseSnow.Play(center: CFrame, size: Vector3)
	-- Chargé ici, pas en tête : SnowLifeController -> CinematicController -> VillageController -> RiseSnow (boucle).
	local level = (require(script.Parent.Parent.Controllers.SnowLifeController) :: any).GetLevel()
	if level == "Off" then
		return
	end
	local startedAt = os.clock()
	local model = Instance.new("Model")
	model.Name = "MET_RiseSnow"
	local sides: { { flakes: ParticleEmitter, powder: ParticleEmitter, ground: ParticleEmitter, length: number } } = {}
	for k = 0, 3 do
		local along = k % 2 == 0
		local length = math.max(if along then size.X else size.Z, 1)
		local out = (if along then size.Z else size.X) / 2
		local frame = center
			* CFrame.Angles(0, k * math.pi / 2, 0)
			* CFrame.new(0, 0.2, out)
			* CFrame.Angles(TILT, 0, 0)
		local flakes, powder, ground = edge(model, frame, length)
		table.insert(sides, { flakes = flakes, powder = powder, ground = ground, length = length })
	end
	model.Parent = Workspace
	task.spawn(function()
		RunService.Heartbeat:Wait() -- Emit dans l'image de la création peut ne rien afficher
		for _, side in sides do
			local flakes, powder = RiseRules.SnowCounts(side.length, level == "Reduced")
			side.flakes:Emit(flakes)
			side.powder:Emit(powder)
		end
		task.wait(math.max(RiseRules.LandAt - (os.clock() - startedAt), 0))
		for _, side in sides do
			local _, powder = RiseRules.SnowCounts(side.length, level == "Reduced")
			side.ground:Emit(powder)
		end
		task.wait(CLEANUP_SECONDS)
		model:Destroy()
	end)
end

return table.freeze(RiseSnow)
