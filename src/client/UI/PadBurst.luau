--!strict
-- PadBurst : une plaque achetée disparaît dans des étincelles (nouveau début, lot 3 ; DEC-141 point 3 ; planche 229, case 3) : éclat vert, étincelles vertes et dorées, morceaux de planche qui s'écartent, la plaque s'efface ; « réduire les mouvements » : un simple éclat vert qui s'éteint en 0,15 s. Propriétaire : ui-ux.
-- Spécification : docs/ui/NOUVEAU_DEBUT_FLECHE.md §4. Regard : UI/UpgradeHintRules.BurstLook. Appelé par UI/PadGuide
-- (réponse PadBuy acceptée, drapeau NewStart allumé seulement).
--
-- Règles :
-- - Client seulement, décor local (dossier Workspace « MET_PadBurstClient ») : rien n'est envoyé au serveur ; la plaque
--   est effacée LOCALEMENT (transparence) le temps que le serveur la retire. Tout est détruit après 1,6 s.
-- - Budget (Art Bible §55.3) : une émission unique de 36 + 12 particules, 1 lumière de 0,45 s, 5 pièces ; aucune
--   boucle par image (TweenService).
-- - Monde vivant (DEC-103) : le son reste celui de l'achat (Feedback « Purchase », puis « BuildRise ») : pas de second
--   son ici.
--
-- API :
--   PadBurst.Play(cframe, half, padModel?)   -- pivot de la plaque (centre de la dalle), demi-côté (studs)

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Components = require(script.Parent:WaitForChild("Components"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local UpgradeHintRules = require(script.Parent:WaitForChild("UpgradeHintRules"))

local make = Components.make

local FOLDER = "MET_PadBurstClient"
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds" -- texture intégrée au moteur Roblox
local GREEN = Color3.fromHex("6EE09A") -- vert Sapin de l'anneau des plaques (UI/PadGuide)
local GREEN_DEEP = Color3.fromHex("3FBF5F")
local GOLD = Color3.fromHex("F2C04A")
local WOOD = Color3.fromHex("8A5A35")
local LIFETIME = 1.6 -- s : tout est détruit ensuite
local SHARDS = 4
local RESTORE_AFTER = 3 -- s : plaque toujours là (gardée par le serveur) -> remise comme avant

local PadBurst = {}

local folder: Folder? = nil

local function clientFolder(): Folder
	if folder == nil or folder.Parent == nil then
		folder = make("Folder", { Name = FOLDER }, Workspace)
	end
	return folder :: Folder
end

local function tween(
	instance: Instance,
	seconds: number,
	style: Enum.EasingStyle,
	direction: Enum.EasingDirection,
	goal: { [string]: any }
)
	local playing = TweenService:Create(instance, TweenInfo.new(seconds, style, direction), goal)
	playing:Play()
end

local function part(name: string, props: { [string]: any }): Part
	local created = make("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	}, nil) :: Part
	for key, value in props do
		(created :: any)[key] = value
	end
	created.Parent = clientFolder()
	return created
end

-- La plaque s'efface localement (le serveur la retire juste après) : pièces, décalcomanies, lumières, panneaux. Filet :
-- si le modèle est encore là après RESTORE_AFTER s (plaque gardée par le serveur), tout est remis comme avant.
local function fadeModel(model: Instance?, seconds: number)
	if model == nil or model.Parent == nil then
		return
	end
	local target = model :: Instance
	local saved: { [Instance]: { [string]: any } } = {}
	for _, item in target:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then -- Decal couvre aussi Texture (classe fille)
			saved[item] = { Transparency = (item :: any).Transparency }
			tween(item, seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Transparency = 1 })
		elseif item:IsA("Light") then
			saved[item] = { Brightness = item.Brightness }
			tween(item, seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Brightness = 0 })
		elseif item:IsA("BillboardGui") or item:IsA("SurfaceGui") then
			saved[item] = { Enabled = item.Enabled }
			item.Enabled = false
		end
	end
	task.delay(RESTORE_AFTER, function()
		if target.Parent == nil then
			return
		end
		for item, values in saved do
			if item.Parent then
				for key, value in values do
					(item :: any)[key] = value
				end
			end
		end
	end)
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local created = make("ParticleEmitter", {
		Texture = SPARKLE,
		Enabled = false,
		LightEmission = 1,
		LightInfluence = 0,
		Rate = 0,
		SpreadAngle = Vector2.new(70, 70),
		EmissionDirection = Enum.NormalId.Top,
		RotSpeed = NumberRange.new(-180, 180),
		Rotation = NumberRange.new(0, 360),
		Drag = 2.5,
	}, parent) :: ParticleEmitter
	for key, value in props do
		(created :: any)[key] = value
	end
	return created
end

function PadBurst.Play(cframe: CFrame, half: number, padModel: Instance?)
	local look = UpgradeHintRules.BurstLook(Motion.IsCalm())
	local side = math.max(2, half * 2)
	local top = cframe * CFrame.new(0, 0.4, 0)
	fadeModel(padModel, look.fadeSeconds)

	-- Éclat : dalle de lumière verte posée sur la plaque (case 3 : contour vert lumineux), qui grandit puis s'éteint.
	local flash = part("Flash", {
		Size = Vector3.new(side, 0.1, side),
		CFrame = top,
		Material = Enum.Material.Neon,
		Color = GREEN,
		Transparency = 0.25,
	})
	if look.ring then
		tween(flash, look.flashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
			Size = Vector3.new(side * 1.5, 0.1, side * 1.5),
			Transparency = 1,
		})
	else
		tween(flash, look.flashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
	end
	Debris:AddItem(flash, LIFETIME)
	if look.sparks <= 0 then
		return
	end

	-- Lumière brève (une seule, 0,45 s).
	local core = part("Core", { Size = Vector3.new(0.2, 0.2, 0.2), CFrame = top, Transparency = 1 })
	local light = make("PointLight", { Color = GREEN, Range = 14, Brightness = 3, Shadows = false }, core) :: PointLight
	tween(light, look.flashSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Brightness = 0 })
	-- Étincelles vertes (gerbe qui monte) et éclats dorés (plus rapides), émis une seule fois.
	local sparks = emitter(core, {
		Color = ColorSequence.new(GREEN, GREEN_DEEP),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(8, 16),
		Acceleration = Vector3.new(0, -6, 0),
	})
	local gold = emitter(core, {
		Color = ColorSequence.new(GOLD),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.4, 0.8),
		Speed = NumberRange.new(14, 24),
		Acceleration = Vector3.new(0, -12, 0),
		SpreadAngle = Vector2.new(85, 85),
	})
	sparks:Emit(look.sparks)
	gold:Emit(math.floor(look.sparks / 3))
	Debris:AddItem(core, LIFETIME)

	-- Morceaux de planche (case 3) : quatre éclats qui s'écartent, montent un peu et s'effacent.
	if look.shards then
		for index = 1, SHARDS do
			local angle = (index - 0.5) / SHARDS * math.pi * 2
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local shard = part("Shard", {
				Size = Vector3.new(side * 0.32, 0.25, side * 0.14),
				CFrame = top * CFrame.new(out * side * 0.2) * CFrame.Angles(0, -angle, 0),
				Material = Enum.Material.Wood,
				Color = WOOD,
			})
			local goal = CFrame.new(shard.Position + out * side * 0.55 + Vector3.new(0, 1.2, 0))
				* CFrame.Angles(math.rad(35), -angle, math.rad(25))
			tween(shard, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { CFrame = goal })
			task.delay(0.2, function()
				if shard.Parent then
					tween(shard, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Transparency = 1 })
				end
			end)
			Debris:AddItem(shard, LIFETIME)
		end
	end
end

return PadBurst
