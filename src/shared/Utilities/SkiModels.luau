--!strict
-- SkiModels : modèle des skis d'Émile (modèle de l'Art s'il est importé, sinon greybox) : portés aux pieds, à l'épaule, ou plantés dans la neige (objet local de la scène du chapitre 2). Propriétaire : lead-luau-developer.
--
-- - Modèle de l'Art attendu : ReplicatedStorage.MET_Assets.Skis.MET_Skis_Emile (Model, pivot au centre de la
--   chaussure, 0,05 stud au-dessus de la semelle, à plat, spatules vers -Z ; attributs SkiLength / SkiGap ; fiche
--   docs/reports/import-skis-emile-2026-12-09.md ; SCENE_CH02_SKIS_D_EMILE §7). Absent (pas encore importé) :
--   greybox (deux skis en bois miel avec bande rouge et spatule relevée), repli gardé. Bâton MET_Skis_Emile_Pole
--   (repère Grip) : pas encore utilisé.
-- - Toutes les pièces : sans collision, sans masse, ni rayon ni contact (CanQuery / CanTouch faux) : les skis ne
--   gênent ni le personnage, ni la visée de construction, ni les rayons du sol (SkiController, SkiService).
-- - Portés (Attach) : soudés à la HumanoidRootPart (pas aux pieds : les skis restent à plat et parallèles pendant
--   l'animation de marche ; une animation de glisse demandera une publication manuelle). "Skis" : sous les pieds ;
--   "Carry" ou "Foot" : en travers du dos, spatules vers le haut. Modèle nommé SkiModels.WornName dans le personnage.
-- - Plantés (Planted) : debout dans la neige, ancrés ; nom `Ch02_Skis` (SCENE_CH02 §9 : objet local, nom neutre).

local SkiModels = {}

SkiModels.AssetsFolder = "MET_Assets"
SkiModels.AssetPath = "Skis/MET_Skis_Emile"
SkiModels.WornName = "MET_PlayerSkis"
SkiModels.PlantedName = "Ch02_Skis"
SkiModels.ModeAttribute = "SkiMode" -- attribut du modèle porté : "Skis" | "Carry"

local WOOD = Color3.fromRGB(196, 142, 74) -- miel
local STRIPE = Color3.fromRGB(186, 32, 38) -- rouge signal
local LENGTH = 4.4 -- studs (≈ 1,75 m à 2,5 studs par mètre) ; greybox, et repli si SkiLength manque
local PLANT_SINK = 0.6 -- studs : talon enfoncé dans la neige (skis plantés)
local SKI_LENGTH_ATTRIBUTE = "SkiLength" -- attribut du modèle de l'Art (longueur d'un ski, studs ; fiche du 2026-12-09)
local WIDTH = 0.32
local THICKNESS = 0.1
local GAP = 0.55 -- écart entre les deux skis (centre à centre)

local function quiet(part: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = true
end

local function piece(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = Enum.Material.Wood
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	quiet(part)
	part.Parent = parent
	return part
end

-- Greybox : paire à plat, centrée sur l'origine, spatules vers -Z.
local function greybox(): Model
	local model = Instance.new("Model")
	for index, side in { -1, 1 } do
		local x = side * GAP / 2
		local base = piece(model, `Ski_{index}`, Vector3.new(WIDTH, THICKNESS, LENGTH), CFrame.new(x, 0, 0), WOOD)
		piece(
			model,
			`Stripe_{index}`,
			Vector3.new(WIDTH * 0.3, 0.02, LENGTH * 0.8),
			CFrame.new(x, THICKNESS / 2 + 0.01, 0.1),
			STRIPE
		)
		-- Spatule relevée (≈ 25°).
		piece(
			model,
			`Tip_{index}`,
			Vector3.new(WIDTH, THICKNESS, 0.5),
			CFrame.new(x, 0.09, -LENGTH / 2 - 0.2) * CFrame.Angles(math.rad(25), 0, 0),
			WOOD
		)
		if index == 1 then
			model.PrimaryPart = base
		end
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Modèle de l'Art « Skis/MET_Skis_Emile » sous `root` (ReplicatedStorage), nil s'il est absent.
local function artModel(root: Instance?): Model?
	local folder = if root then root:FindFirstChild(SkiModels.AssetsFolder) else nil
	local skis = if folder then folder:FindFirstChild("Skis") else nil
	local model = if skis then skis:FindFirstChild("MET_Skis_Emile") else nil
	if model and model:IsA("Model") then
		return model
	end
	return nil
end

-- Paire neuve (copie du modèle de l'Art, ou greybox), pièces rendues silencieuses, pivot à l'origine.
function SkiModels.Create(assetsRoot: Instance?): Model
	local source = artModel(assetsRoot)
	local model: Model
	if source then
		model = source:Clone()
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				quiet(descendant)
			end
		end
		model:PivotTo(CFrame.new())
	else
		model = greybox()
	end
	return model
end

-- Décalage de la paire par rapport à la HumanoidRootPart : sous les pieds ("Skis") ou en travers du dos.
function SkiModels.WornOffset(mode: "Skis" | "Carry", rootHalfHeight: number, hipHeight: number): CFrame
	if mode == "Skis" then
		return CFrame.new(0, -(rootHalfHeight + hipHeight) + THICKNESS / 2, 0)
	end
	-- Dos : debout, spatules vers le haut, légèrement en biais.
	return CFrame.new(0, 0.4, 0.75) * CFrame.Angles(math.rad(90), 0, math.rad(20))
end

local function weldAll(model: Model, root: BasePart)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = root
			weld.Part1 = descendant
			weld.Parent = descendant
		end
	end
end

-- Pose (ou retire, mode nil) la paire portée sur le personnage. Idempotent ; renvoie le modèle porté.
function SkiModels.Attach(character: Model, mode: ("Skis" | "Carry")?, assetsRoot: Instance?): Model?
	local existing = character:FindFirstChild(SkiModels.WornName)
	if mode == nil then
		if existing then
			existing:Destroy()
		end
		return nil
	end
	if existing and existing:IsA("Model") and existing:GetAttribute(SkiModels.ModeAttribute) == mode then
		return existing
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil then
		return nil
	end
	if existing then
		existing:Destroy()
	end
	local model = SkiModels.Create(assetsRoot)
	model.Name = SkiModels.WornName
	model:SetAttribute(SkiModels.ModeAttribute, mode)
	-- R6 : HipHeight vaut 0 et les jambes (2 studs) portent la racine.
	local hip = if humanoid.RigType == Enum.HumanoidRigType.R6 then 2 else humanoid.HipHeight
	model:PivotTo(root.CFrame * SkiModels.WornOffset(mode, root.Size.Y / 2, hip))
	weldAll(model, root)
	model.Parent = character
	return model
end

-- Hauteur dont on lève le pivot d'une paire plantée debout pour que le talon s'enfonce de PLANT_SINK. `heel` :
-- distance pivot -> talon mesurée sur le modèle (le pivot de l'Art est au centre de la chaussure, pas au milieu du
-- ski) ; `skiLength` : attribut SkiLength du modèle de l'Art. Valeur absurde : moitié de la longueur (greybox 4,4).
function SkiModels.PlantLift(heel: number?, skiLength: number?): number
	local length = if typeof(skiLength) == "number"
			and skiLength == skiLength
			and skiLength > 1
			and skiLength < 20
		then skiLength
		else LENGTH
	local distance = if typeof(heel) == "number"
			and heel == heel
			and heel >= 0.25 * length
			and heel <= length
		then heel
		else length / 2
	return distance - PLANT_SINK
end

-- Paire plantée debout dans la neige en `ground` (point du sol), face à `facing` (horizontal). Ancrée.
function SkiModels.Planted(ground: Vector3, facing: Vector3, assetsRoot: Instance?): Model
	local model = SkiModels.Create(assetsRoot)
	model.Name = SkiModels.PlantedName
	local flat = Vector3.new(facing.X, 0, facing.Z)
	local look = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	-- Talon : plus grand Z du monde atteint par les pièces (pivot à l'origine après Create, paire à plat, spatules
	-- vers -Z) ; mesuré pièce par pièce (GetBoundingBox suit l'orientation de la PrimaryPart, pas celle du monde).
	local heel: number? = nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Transparency < 1 then
			local cf, half = descendant.CFrame, descendant.Size / 2
			local reach = math.abs(cf.RightVector.Z) * half.X
				+ math.abs(cf.UpVector.Z) * half.Y
				+ math.abs(cf.LookVector.Z) * half.Z
			heel = math.max(heel or -math.huge, cf.Position.Z + reach)
		end
	end
	local skiLength = model:GetAttribute(SKI_LENGTH_ATTRIBUTE)
	local lift = SkiModels.PlantLift(heel, if typeof(skiLength) == "number" then skiLength else nil)
	-- Debout : l'axe long (Z du modèle) passe à la verticale, spatules en haut, talon enfoncé de PLANT_SINK.
	local base = CFrame.lookAt(ground, ground + look)
	model:PivotTo(base * CFrame.new(0, lift, 0) * CFrame.Angles(math.rad(90), 0, 0))
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true -- toujours sans collision ni rayon (le rayon du sol du client l'ignore)
		end
	end
	return model
end

return table.freeze(SkiModels)
