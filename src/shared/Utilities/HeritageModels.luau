--!strict
-- HeritageModels : modèles greybox des vestiges d'Émile (gare historique, panneau « Station fermée », vieille buvette, clôture, vieux télésiège, vieux panneaux de piste), générés en code. Propriétaire : lead-luau-developer.
-- Partagé (aucun service) : le serveur crée les modèles dans la vallée du joueur (HeritageService). Modèles PROVISOIRES,
-- remplacés par ceux de l'Art (DEC-030 : liste des modèles manquants dans le rapport du Lead) : si
-- ReplicatedStorage.MET_Assets.<Config.asset> existe, il est copié (pivot au sol, au centre de l'emprise) ; sinon greybox.
-- Pivot du Model = centre de l'emprise au niveau du sol, axes locaux = ceux de l'emprise (Config/Heritage : size X, Z).
-- Toutes les pièces sont ancrées, SANS collision, contact ni requête (aucun avatar coincé, aucun rayon du jeu ne les touche).
-- Palette : docs/ART_BIBLE.md §2 (couleurs « usées » : bois gris, métal rouillé). Aucun mesh, aucune texture, aucun son.
--
-- API :
--   HeritageModels.Create(id, open, groundOffset?): Model?   -- nil si identifiant inconnu ; non parenté
--       groundOffset(localX, localZ) : hauteur du sol (studs) sous ce point du modèle, relative au pivot (pylônes du
--       vieux télésiège) ; nil = sol plat.
--   HeritageModels.SetOpen(model, open)                       -- gare : rideau levé ; panneau : « STATION OUVERTE »
--   HeritageModels.SignText(open): string                      -- texte greybox du panneau (repli, l'Art fournira le sien)

local Heritage = require(script.Parent.Parent.Config.Heritage)
local BuildingModels = require(script.Parent.BuildingModels)

type GroundOffset = (localX: number, localZ: number) -> number

local COLORS = table.freeze({
	OldWood = Color3.fromHex("6E5E4E"),
	GreyWood = Color3.fromHex("857A6C"),
	DarkWood = Color3.fromHex("4A3B2C"),
	Stone = Color3.fromHex("7D7B76"),
	Rust = Color3.fromHex("7A4A2E"),
	Shutter = Color3.fromHex("5C4A3A"),
	Roof = Color3.fromHex("3F3A36"),
	Snow = Color3.fromHex("F4F7FB"),
	Cable = Color3.fromHex("2E2E2E"),
	SignBoard = Color3.fromHex("E9E1CF"),
	SignText = Color3.fromHex("2A2420"),
	Green = Color3.fromHex("3E7A4A"),
	Blue = Color3.fromHex("2F5D8C"),
	Red = Color3.fromHex("A33A32"),
})

local CURTAIN = "Curtain"
local SIGN_LABEL = "SignLabel"
local OPEN_ATTRIBUTE = "Open"

local HeritageModels = {}

local function addPart(
	model: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.Parent = model
	return part
end

local function addWedge(model: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): WedgePart
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanTouch = false
	wedge.Size = size
	wedge.CFrame = cframe
	wedge.Color = color
	wedge.Material = Enum.Material.Slate
	wedge.Parent = model
	return wedge
end

-- Toit à deux pans (faîtage le long de Z local) posé à `wallTop`.
local function addRoof(model: Model, width: number, depth: number, wallTop: number, rise: number)
	local half = width / 2 + 0.6
	addWedge(
		model,
		"RoofLeft",
		Vector3.new(depth + 1.2, rise, half),
		CFrame.new(-half / 2, wallTop + rise / 2, 0) * CFrame.Angles(0, math.rad(90), 0),
		COLORS.Roof
	)
	addWedge(
		model,
		"RoofRight",
		Vector3.new(depth + 1.2, rise, half),
		CFrame.new(half / 2, wallTop + rise / 2, 0) * CFrame.Angles(0, math.rad(-90), 0),
		COLORS.Roof
	)
	-- Neige sur le toit.
	addPart(
		model,
		"RoofSnow",
		Vector3.new(width * 0.8, 0.3, depth * 0.9),
		CFrame.new(0, wallTop + rise * 0.55, 0),
		COLORS.Snow,
		Enum.Material.Snow
	)
end

-- ===== Gare historique (24 x 36, rideau sur la face +X, tournée vers le front de neige) =====

local function buildStation(model: Model, size: Vector2, height: number)
	local w, d = size.X, size.Y
	local wallTop = height * 0.62
	addPart(
		model,
		"Base",
		Vector3.new(w + 1, 1.2, d + 1),
		CFrame.new(0, 0.6, 0),
		COLORS.Stone,
		Enum.Material.Cobblestone
	)
	-- Murs : fond (-X), deux pignons (±Z), face avant (+X) en deux montants autour de l'ouverture.
	local t = 0.8
	addPart(
		model,
		"WallBack",
		Vector3.new(t, wallTop, d),
		CFrame.new(-w / 2 + t / 2, 1.2 + wallTop / 2, 0),
		COLORS.OldWood,
		Enum.Material.WoodPlanks
	)
	for _, sign in { -1, 1 } do
		addPart(
			model,
			if sign < 0 then "WallFront" else "WallRear",
			Vector3.new(w, wallTop, t),
			CFrame.new(0, 1.2 + wallTop / 2, sign * (d / 2 - t / 2)),
			COLORS.OldWood,
			Enum.Material.WoodPlanks
		)
		addPart(
			model,
			"Jamb",
			Vector3.new(t, wallTop, d * 0.2),
			CFrame.new(w / 2 - t / 2, 1.2 + wallTop / 2, sign * d * 0.4),
			COLORS.GreyWood,
			Enum.Material.WoodPlanks
		)
	end
	-- Rideau métallique (baissé : station fermée).
	addPart(
		model,
		CURTAIN,
		Vector3.new(0.4, wallTop - 0.4, d * 0.6),
		CFrame.new(w / 2 - t / 2, 1.2 + (wallTop - 0.4) / 2, 0),
		COLORS.Shutter,
		Enum.Material.CorrodedMetal
	)
	addRoof(model, w, d, 1.2 + wallTop, height - wallTop - 1.2)
	-- Grande poulie du vieux télésiège sur la face amont (+Z), rouillée.
	addPart(
		model,
		"Bullwheel",
		Vector3.new(0.8, 9, 9),
		CFrame.new(0, wallTop * 0.7, d / 2 + 2.5) * CFrame.Angles(0, 0, math.rad(90)),
		COLORS.Rust,
		Enum.Material.CorrodedMetal,
		Enum.PartType.Cylinder
	)
end

-- ===== Panneau « Station fermée » (8 x 2, face avant -Z locale) =====

function HeritageModels.SignText(open: boolean): string
	return if open then "STATION OUVERTE" else "STATION FERMÉE"
end

local function buildSign(model: Model, size: Vector2, height: number)
	for _, sign in { -1, 1 } do
		addPart(
			model,
			"Post",
			Vector3.new(0.5, height, 0.5),
			CFrame.new(sign * (size.X / 2 - 0.6), height / 2, 0),
			COLORS.DarkWood,
			Enum.Material.Wood
		)
	end
	local board = addPart(
		model,
		"Board",
		Vector3.new(size.X - 0.4, 3, 0.3),
		CFrame.new(0, height - 2.2, 0) * CFrame.Angles(0, 0, math.rad(-3)),
		COLORS.SignBoard,
		Enum.Material.WoodPlanks
	)
	local gui = Instance.new("SurfaceGui")
	gui.Name = SIGN_LABEL
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 1
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = COLORS.SignText
	label.Text = HeritageModels.SignText(false)
	label.Parent = gui
	gui.Parent = board
end

-- ===== Vieille buvette en ruine (emprise du café) =====

local function buildBuvette(model: Model, size: Vector2, height: number)
	local w, d = size.X, size.Y
	addPart(model, "Base", Vector3.new(w, 0.8, d), CFrame.new(0, 0.4, 0), COLORS.Stone, Enum.Material.Cobblestone)
	-- Trois murs de hauteurs inégales (le quatrième est tombé).
	addPart(
		model,
		"WallBack",
		Vector3.new(w, height * 0.7, 0.7),
		CFrame.new(0, 0.8 + height * 0.35, d / 2 - 0.35),
		COLORS.GreyWood,
		Enum.Material.WoodPlanks
	)
	addPart(
		model,
		"WallLeft",
		Vector3.new(0.7, height * 0.55, d * 0.8),
		CFrame.new(-w / 2 + 0.35, 0.8 + height * 0.275, d * 0.1),
		COLORS.OldWood,
		Enum.Material.WoodPlanks
	)
	addPart(
		model,
		"WallRight",
		Vector3.new(0.7, height * 0.35, d * 0.5),
		CFrame.new(w / 2 - 0.35, 0.8 + height * 0.175, d * 0.25),
		COLORS.OldWood,
		Enum.Material.WoodPlanks
	)
	-- Toit effondré, penché sur l'avant.
	addPart(
		model,
		"FallenRoof",
		Vector3.new(w * 0.9, 0.5, d * 0.7),
		CFrame.new(0, height * 0.35, d * 0.05) * CFrame.Angles(math.rad(22), 0, math.rad(4)),
		COLORS.Roof,
		Enum.Material.Slate
	)
	-- Planches au sol et vieux comptoir.
	for index = 1, 3 do
		addPart(
			model,
			"Plank",
			Vector3.new(0.4, 0.3, 5),
			CFrame.new(-w * 0.3 + index * 2.4, 1.0, -d * 0.35) * CFrame.Angles(0, math.rad(index * 25), 0),
			COLORS.DarkWood,
			Enum.Material.Wood
		)
	end
	addPart(
		model,
		"Counter",
		Vector3.new(w * 0.5, 2.6, 1.2),
		CFrame.new(-w * 0.15, 0.8 + 1.3, d * 0.2),
		COLORS.DarkWood,
		Enum.Material.Wood
	)
end

-- ===== Clôture (30 x 2) =====

local function buildFence(model: Model, size: Vector2, height: number)
	local count = math.max(2, math.floor(size.X / 5) + 1)
	local step = size.X / (count - 1)
	for index = 0, count - 1 do
		local x = -size.X / 2 + index * step
		local lean = if index == count - 2 then math.rad(18) else 0
		addPart(
			model,
			"Post",
			Vector3.new(0.4, height, 0.4),
			CFrame.new(x, height / 2, 0) * CFrame.Angles(0, 0, lean),
			COLORS.DarkWood,
			Enum.Material.Wood
		)
	end
	for _, y in { height * 0.4, height * 0.8 } do
		addPart(
			model,
			"Rail",
			Vector3.new(size.X * 0.7, 0.3, 0.2),
			CFrame.new(-size.X * 0.15, y, 0),
			COLORS.GreyWood,
			Enum.Material.WoodPlanks
		)
	end
	-- Rail cassé, tombé dans la neige.
	addPart(
		model,
		"BrokenRail",
		Vector3.new(size.X * 0.28, 0.3, 0.2),
		CFrame.new(size.X * 0.34, 0.5, 0.4) * CFrame.Angles(0, math.rad(8), math.rad(12)),
		COLORS.GreyWood,
		Enum.Material.WoodPlanks
	)
end

-- ===== Vieux télésiège (bande 8 x 500 le long de Z locale) =====

local PYLON_SPACING = 100

local function buildChairlift(model: Model, size: Vector2, height: number, groundOffset: GroundOffset)
	local count = math.max(2, math.floor(size.Y / PYLON_SPACING) + 1)
	local step = size.Y / (count - 1)
	local tops: { Vector3 } = {}
	for index = 0, count - 1 do
		local z = -size.Y / 2 + index * step
		local ground = groundOffset(0, z)
		-- Un pylône sur trois légèrement penché (rouillé, abandonné).
		local lean = if index % 3 == 1 then math.rad(4) else 0
		local pylon = CFrame.new(0, ground, z) * CFrame.Angles(lean, 0, 0)
		addPart(
			model,
			"Pylon",
			Vector3.new(1.4, height, 1.4),
			pylon * CFrame.new(0, height / 2, 0),
			COLORS.Rust,
			Enum.Material.CorrodedMetal
		)
		addPart(
			model,
			"Crossbar",
			Vector3.new(size.X, 0.8, 0.8),
			pylon * CFrame.new(0, height - 0.6, 0),
			COLORS.Rust,
			Enum.Material.CorrodedMetal
		)
		addPart(
			model,
			"Footing",
			Vector3.new(3, 1, 3),
			CFrame.new(0, ground + 0.3, z),
			COLORS.Stone,
			Enum.Material.Concrete
		)
		table.insert(tops, (pylon * CFrame.new(0, height - 1.2, 0)).Position)
	end
	-- Câbles (deux brins) entre les sommets, avec un siège qui pend sur la deuxième portée.
	for index = 2, #tops do
		local a, b = tops[index - 1], tops[index]
		for _, side in { -1, 1 } do
			local offset = Vector3.new(side * (size.X / 2 - 0.6), 0, 0)
			local from, to = a + offset, b + offset
			local length = (to - from).Magnitude
			addPart(
				model,
				"Cable",
				Vector3.new(0.18, 0.18, length),
				CFrame.lookAt((from + to) / 2, to),
				COLORS.Cable,
				Enum.Material.Metal
			)
		end
		if index == 3 then
			local mid = (a + b) / 2 + Vector3.new(size.X / 2 - 0.6, 0, 0)
			addPart(
				model,
				"ChairHanger",
				Vector3.new(0.25, 6, 0.25),
				CFrame.new(mid - Vector3.new(0, 3, 0)) * CFrame.Angles(0, 0, math.rad(10)),
				COLORS.Rust,
				Enum.Material.CorrodedMetal
			)
			addPart(
				model,
				"ChairSeat",
				Vector3.new(3, 0.4, 1.6),
				CFrame.new(mid - Vector3.new(0.6, 6, 0)) * CFrame.Angles(math.rad(-8), 0, math.rad(14)),
				COLORS.Rust,
				Enum.Material.CorrodedMetal
			)
		end
	end
end

-- ===== Vieux panneau de piste (4 x 2) =====

local function buildTrailSign(model: Model, height: number, color: Color3)
	local post = CFrame.Angles(math.rad(6), 0, math.rad(-9))
	addPart(
		model,
		"Post",
		Vector3.new(0.35, height, 0.35),
		post * CFrame.new(0, height / 2, 0),
		COLORS.DarkWood,
		Enum.Material.Wood
	)
	addPart(
		model,
		"Plate",
		Vector3.new(2.4, 2.4, 0.2),
		post * CFrame.new(0, height - 1.4, -0.3) * CFrame.Angles(0, 0, math.rad(45)),
		color,
		Enum.Material.CorrodedMetal
	)
	-- Neige au pied.
	addPart(
		model,
		"Snow",
		Vector3.new(1.6, 0.6, 1.6),
		CFrame.new(0, 0.2, 0),
		COLORS.Snow,
		Enum.Material.Snow,
		Enum.PartType.Ball
	)
end

local SIGN_COLORS: { [string]: Color3 } = {
	OldSignGreen = COLORS.Green,
	OldSignBlue = COLORS.Blue,
	OldSignRed = COLORS.Red,
}

-- Copie du modèle de l'Art : pièces ancrées, sans collision ni contact.
local function fromAsset(model: Model, asset: Instance)
	local copy = asset:Clone()
	local parts: { BasePart } = {}
	if copy:IsA("BasePart") then
		table.insert(parts, copy)
	end
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	for _, part in parts do
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
	end
	if copy:IsA("Model") then
		copy:PivotTo(CFrame.new())
	elseif copy:IsA("BasePart") then
		copy.CFrame = CFrame.new(0, copy.Size.Y / 2, 0)
	end
	copy.Name = "Asset"
	copy.Parent = model
end

function HeritageModels.Create(id: string, open: boolean, groundOffset: GroundOffset?): Model?
	local spec = Heritage.Specs[id]
	if spec == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = `Heritage_{id}`
	local asset = if spec.asset then BuildingModels.FindAsset(spec.asset) else nil
	if asset then
		fromAsset(model, asset)
	elseif spec.role == "Station" then
		buildStation(model, spec.size, spec.height)
	elseif spec.role == "ClosedSign" then
		buildSign(model, spec.size, spec.height)
	elseif spec.role == "Buvette" then
		buildBuvette(model, spec.size, spec.height)
	elseif spec.role == "Fence" then
		buildFence(model, spec.size, spec.height)
	elseif spec.role == "Chairlift" then
		buildChairlift(model, spec.size, spec.height, groundOffset or function(_: number, _: number): number
			return 0
		end)
	elseif spec.role == "TrailSign" then
		buildTrailSign(model, spec.height, SIGN_COLORS[id] or COLORS.GreyWood)
	end
	model.WorldPivot = CFrame.new()
	HeritageModels.SetOpen(model, open)
	return model
end

-- Gare : rideau levé (invisible) quand la station est ouverte ; panneau : texte retourné. Un modèle de l'Art peut
-- nommer ses pièces "Curtain" et "SignLabel" (SurfaceGui avec un TextLabel "Text") pour suivre la même règle, ou
-- lire l'attribut "Open" du Model.
function HeritageModels.SetOpen(model: Model, open: boolean)
	model:SetAttribute(OPEN_ATTRIBUTE, open)
	for _, descendant in model:GetDescendants() do
		if descendant.Name == CURTAIN and descendant:IsA("BasePart") then
			descendant.Transparency = if open then 1 else 0
		elseif descendant.Name == SIGN_LABEL and descendant:IsA("SurfaceGui") then
			local label = descendant:FindFirstChild("Text")
			if label and label:IsA("TextLabel") then
				label.Text = HeritageModels.SignText(open)
			end
		end
	end
end

return table.freeze(HeritageModels)
