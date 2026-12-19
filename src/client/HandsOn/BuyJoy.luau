--!strict
-- BuyJoy : fête d'un achat fait au PC, vue d'en haut (19/12). Le bâtiment acheté saute, rebondit, et lance des
-- étincelles. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- ÉTEINT par défaut (Config/HandsOnStart.BuyJoy) : proposé au créateur, pas encore validé.
-- - On anime une COPIE locale du modèle, l'original est caché pour ce joueur le temps du saut : le serveur peut refaire
--   le râtelier pendant l'effet, rien n'est déformé. Tout est rendu et détruit à la fin, même en cas d'erreur.
-- - « Réduire les mouvements » : l'appelant ne joue pas cet effet.
--
-- API : BuyJoy.Racks(anchors: { BasePart }) -> { Model }, BuyJoy.Eye(view, model) -> CFrame,
--       BuyJoy.Play(models: { Model }) (rend la main tout de suite)

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BuyJoy = {}

local SECONDS = 0.75
local HOP = 2.2 -- studs : hauteur du saut
local GROW = 0.28 -- part de grossissement au plus fort
local PAIR_ATTR = "Pair" -- posé par le serveur sur les skis d'un râtelier (Services/HandsOnService)
local MAX_ANCHOR_STUDS = 12 -- du repère au modèle
local EYE_STUDS = 30 -- recul de la caméra
local LIFE = 2.5 -- s : filet de sécurité des étincelles

-- Le modèle de râtelier posé sous chaque repère.
function BuyJoy.Racks(anchors: { BasePart }): { Model }
	local found: { Model } = {}
	for _, anchor in anchors do
		local best: Model?, near = nil, MAX_ANCHOR_STUDS
		for _, child in if anchor.Parent then anchor.Parent:GetChildren() else {} do
			if child:IsA("Model") and table.find(found, child) == nil then
				local away = ((child:GetPivot().Position - anchor.Position) * Vector3.new(1, 0, 1)).Magnitude
				local isRack = false
				for _, item in child:GetDescendants() do
					if item:GetAttribute(PAIR_ATTR) ~= nil then
						isRack = true
						break
					end
				end
				if isRack and away < near then
					best, near = child, away
				end
			end
		end
		if best then
			table.insert(found, best)
		end
	end
	return found
end

-- Vue de l'achat : de trois quarts, devant le modèle, du côté où la caméra se trouve déjà (pas de demi-tour).
function BuyJoy.Eye(view: CFrame, model: Model): CFrame
	local frame = model:GetBoundingBox()
	local face = model:GetPivot().LookVector * Vector3.new(1, 0, 1)
	local front = if face.Magnitude > 0.05 then face.Unit else Vector3.zAxis
	if front:Dot(view.LookVector) > 0 then
		front = -front
	end
	local side = front:Cross(Vector3.yAxis)
	if side:Dot(view.LookVector) > 0 then
		side = -side
	end
	local from = frame.Position + (front * 0.85 + side * 0.45 + Vector3.new(0, 0.5, 0)).Unit * EYE_STUDS
	return CFrame.lookAt(from, frame.Position)
end

local function emitter(parent: Instance, count: number, props: { [string]: any })
	local e = Instance.new("ParticleEmitter")
	for key, value in props do
		(e :: any)[key] = value
	end
	e.Enabled = false
	e.Parent = parent
	e:Emit(count)
end

local function sparkle(model: Model)
	local frame, size = model:GetBoundingBox()
	local box = Instance.new("Part")
	box.Name = "BuyJoySparkles"
	box.Anchored = true
	box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = false, false, false, false
	box.Transparency = 1
	box.Size = size
	box.CFrame = frame
	box.Parent = Workspace.CurrentCamera
	Debris:AddItem(box, LIFE)
	-- Éclats dorés qui montent, et un petit nuage de neige au sol à l'atterrissage.
	emitter(box, 46, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(Color3.fromHex("FFC21F"), Color3.fromHex("FF8A00")),
		LightEmission = 0,
		LightInfluence = 0,
		ZOffset = 2,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(0.25, 1.9),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Lifetime = NumberRange.new(0.7, 1.3),
		Speed = NumberRange.new(12, 24),
		SpreadAngle = Vector2.new(65, 65),
		Drag = 2.5,
		Acceleration = Vector3.new(0, -14, 0),
		RotSpeed = NumberRange.new(-160, 160),
		Rotation = NumberRange.new(0, 360),
	})
	emitter(box, 16, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Transparency = NumberSequence.new(0.35, 1),
		Size = NumberSequence.new(1.5, 5),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(8, 14),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(85, 85),
		Drag = 4,
	})
end

-- Saut puis rebonds amortis : (hauteur en studs, échelle) à l'instant t, de 0 à 1.
local function pose(t: number): (number, number)
	local fade = (1 - t) ^ 1.6
	local wave = math.sin(t * math.pi * 3)
	return HOP * fade * math.abs(wave), 1 + GROW * fade * math.sin(t * math.pi * 3)
end

local function bounce(model: Model)
	local shown: { [BasePart]: number } = {}
	local copy = model:Clone()
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanQuery, item.CanTouch = false, false, false
		end
	end
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			shown[item] = item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 1
		end
	end
	local home, scale = copy:GetPivot(), copy:GetScale()
	copy.Parent = Workspace.CurrentCamera
	pcall(function()
		local from = os.clock()
		while copy.Parent ~= nil do
			local t = (os.clock() - from) / SECONDS
			if t >= 1 then
				break
			end
			local up, grow = pose(t)
			copy:ScaleTo(scale * grow)
			copy:PivotTo(home + Vector3.new(0, up, 0))
			RunService.RenderStepped:Wait()
		end
	end)
	for item, before in shown do
		item.LocalTransparencyModifier = before
	end
	copy:Destroy()
end

function BuyJoy.Play(models: { Model })
	for _, model in models do
		task.spawn(bounce, model)
		sparkle(model)
	end
end

return BuyJoy
