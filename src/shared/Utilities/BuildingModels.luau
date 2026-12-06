--!strict
-- BuildingModels : modèles greybox des bâtiments et décorations, générés en code (Parts simples, ancrées). Propriétaire : lead-luau-developer.
-- Partagé : le serveur crée les vrais bâtiments (ConstructionService), le client crée l'aperçu fantôme
-- (BuildController, MakeGhost). Modèles provisoires, remplacés par les assets de l'Art (3D Importer, D7).
-- Pivot du Model = centre de l'emprise au niveau du sol, axes locaux = ceux de l'emprise (Config/Buildings).
-- Palette : docs/ART_BIBLE.md §2. Aucun mesh, aucune texture, aucun son.
-- Phase 3 : un genre qui a un `asset` (Config/Buildings : décorations du kit, arche d'accueil) est une COPIE du
-- modèle de l'Art importé à ReplicatedStorage.MET_Assets.<Dossier>.<Nom> (pivot au sol, au centre de l'emprise :
-- docs/reports/import-kit-phase3-2026-12-06.md) ; s'il n'est pas importé, repli sur une boîte greybox.
-- Phase 3, tranche B (GDD v1.3 §10.2, §10.4) :
-- - Garage de la dameuse ("Groomer") : hangar OUVERT sur l'avant et les deux côtés (dalle, mur du fond, 4 poteaux,
--   toit, bandeau), dameuse garée dedans (sous-Model "Groomer", collidable, 3,5 studs de passage de chaque côté) :
--   un avatar ne peut pas y rester coincé. Dameuse en route : CreateGroomer(true) (sans collision : elle traverse
--   les avatars et les figurants, rien n'est poussé ni bloqué). Modèles de l'Art attendus :
--   MET_Assets.Vehicles.MET_Vehicle_Groomer_A et MET_Assets.Buildings.MET_Building_GroomerGarage_A (repli greybox).
-- - Couleurs : chaque pièce recolorable porte l'attribut CustomizeRules.SlotAttribute (1 principal, 2 secondaire,
--   3 accent) et sa couleur d'origine (BaseColorAttribute) ; un modèle de l'Art peut aussi nommer ses pièces
--   *_Primary / *_Secondary / *_Accent. ApplyColors applique les 3 indices de palette (0 = couleur d'origine).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(script.Parent.Parent.Config.Buildings)
local CustomizeRules = require(script.Parent.CustomizeRules)
local World = require(script.Parent.Parent.Config.World)

local COLORS = table.freeze({
	Snow = Color3.fromHex("F4F7FB"),
	WoodDark = Color3.fromHex("6B4528"),
	WoodLight = Color3.fromHex("8A5A34"),
	Stone = Color3.fromHex("8C8C88"),
	WarmLight = Color3.fromHex("FFB65C"),
	Fir = Color3.fromHex("1F3B2D"),
	Red = Color3.fromHex("C8282E"),
	Metal = Color3.fromHex("3A3A3A"),
	Door = Color3.fromHex("3B2716"),
	Cream = Color3.fromHex("EDE3CF"),
	Glass = Color3.fromHex("2A3440"),
	Track = Color3.fromHex("26282C"),
	Blade = Color3.fromHex("9A9EA4"),
})

type PartOptions = {
	material: Enum.Material?,
	collide: boolean?,
	shape: Enum.PartType?,
}

local BuildingModels = {}

BuildingModels.Colors = COLORS

local function addPart(
	model: Model,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	options: PartOptions?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = if options and options.material then options.material else Enum.Material.SmoothPlastic
	part.CanCollide = if options and options.collide ~= nil then options.collide else true
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if options and options.shape then
		part.Shape = options.shape
	end
	part.Parent = model
	return part
end

-- Tranche B : pièce recolorable (emplacement 1..3) ; mémorise sa couleur d'origine.
local function slot<T>(part: T, index: number): T
	local instance = part :: any
	instance:SetAttribute(CustomizeRules.SlotAttribute, index)
	instance:SetAttribute(CustomizeRules.BaseColorAttribute, instance.Color)
	return part
end

-- Toit à deux pans (faîtage le long de X) au-dessus de murs de hauteur wallTop, emprise (width, depth).
local function addGableRoof(model: Model, width: number, depth: number, wallTop: number, pitchDegrees: number)
	local pitch = math.rad(pitchDegrees)
	local halfSpan = depth / 2 + 1 -- débord de 1 stud
	local length = halfSpan / math.cos(pitch)
	local rise = math.tan(pitch) * halfSpan
	local size = Vector3.new(width + 2, 0.8, length)
	local y = wallTop + rise / 2 + 0.4
	-- Pan avant (z < 0) : son bord +Z (faîtage) est le plus haut -> rotation négative autour de X.
	addPart(
		model,
		"RoofFront",
		size,
		CFrame.new(0, y, -halfSpan / 2) * CFrame.Angles(-pitch, 0, 0),
		COLORS.Snow,
		{ material = Enum.Material.Snow }
	)
	addPart(
		model,
		"RoofBack",
		size,
		CFrame.new(0, y, halfSpan / 2) * CFrame.Angles(pitch, 0, 0),
		COLORS.Snow,
		{ material = Enum.Material.Snow }
	)
	-- Pignons : remplissage simple sous le toit.
	addPart(
		model,
		"Gable",
		Vector3.new(width - 1, rise * 0.9, depth * 0.45),
		CFrame.new(0, wallTop + rise * 0.45, 0),
		COLORS.WoodDark
	)
end

local function buildRental(model: Model, footprint: Vector2)
	local w, d = footprint.X, footprint.Y
	addPart(
		model,
		"Base",
		Vector3.new(w, 1.5, d),
		CFrame.new(0, 0.75, 0),
		COLORS.Stone,
		{ material = Enum.Material.Slate }
	)
	slot(
		addPart(
			model,
			"Walls",
			Vector3.new(w - 1, 6.5, d - 1),
			CFrame.new(0, 4.75, 0),
			COLORS.WoodDark,
			{ material = Enum.Material.WoodPlanks }
		),
		1
	)
	addGableRoof(model, w, d, 8, 28)
	local front = -d / 2 + 0.3
	slot(addPart(model, "Door", Vector3.new(3.5, 5, 0.4), CFrame.new(-w / 4, 4, front - 0.3), COLORS.Door), 2)
	addPart(
		model,
		"Window",
		Vector3.new(5, 2.5, 0.3),
		CFrame.new(w / 5, 5, front - 0.3),
		COLORS.WarmLight,
		{ material = Enum.Material.Neon }
	)
	slot(addPart(model, "Sign", Vector3.new(w * 0.55, 1.6, 0.4), CFrame.new(0, 7.4, front - 0.5), COLORS.Red), 3)
	-- Skis exposés devant la façade.
	for index, color in { COLORS.Red, Color3.fromHex("2F6FD6"), COLORS.Snow } do
		addPart(
			model,
			`Ski{index}`,
			Vector3.new(0.4, 5, 0.2),
			CFrame.new(w / 2 - 1 - index * 0.8, 2.6, front - 1.2) * CFrame.Angles(math.rad(-12), 0, 0),
			color,
			{ collide = false }
		)
	end
end

local function buildCafe(model: Model, footprint: Vector2)
	local w, d = footprint.X, footprint.Y
	addPart(
		model,
		"Base",
		Vector3.new(w, 1.5, d),
		CFrame.new(0, 0.75, 0),
		COLORS.Stone,
		{ material = Enum.Material.Slate }
	)
	slot(
		addPart(
			model,
			"Walls",
			Vector3.new(w - 1, 6.5, d - 1),
			CFrame.new(0, 4.75, 0),
			COLORS.WoodLight,
			{ material = Enum.Material.WoodPlanks }
		),
		1
	)
	addGableRoof(model, w, d, 8, 25)
	local front = -d / 2 + 0.3
	slot(addPart(model, "Door", Vector3.new(3.5, 5, 0.4), CFrame.new(0, 4, front - 0.3), COLORS.Door), 2)
	for index, x in { -w / 3, w / 3 } do
		addPart(
			model,
			`Window{index}`,
			Vector3.new(4.5, 3, 0.3),
			CFrame.new(x, 5, front - 0.3),
			COLORS.WarmLight,
			{ material = Enum.Material.Neon }
		)
	end
	addPart(
		model,
		"Chimney",
		Vector3.new(2, 8, 2),
		CFrame.new(w / 3, 12, d / 4),
		COLORS.Stone,
		{ material = Enum.Material.Slate }
	)
	slot(addPart(model, "Sign", Vector3.new(w * 0.4, 1.6, 0.4), CFrame.new(0, 7.4, front - 0.5), COLORS.WarmLight), 3)
end

local function buildTree(model: Model)
	addPart(model, "Trunk", Vector3.new(1.2, 3.5, 1.2), CFrame.new(0, 1.75, 0), COLORS.WoodDark)
	local layers = { { 6, 4, 5 }, { 4.6, 4, 8.5 }, { 3.2, 3.6, 11.8 }, { 1.8, 3, 14.8 } }
	for index, layer in layers do
		addPart(
			model,
			`Foliage{index}`,
			Vector3.new(layer[1], layer[2], layer[1]),
			CFrame.new(0, layer[3], 0) * CFrame.Angles(0, math.rad(if index % 2 == 0 then 45 else 0), 0),
			COLORS.Fir,
			{ collide = false }
		)
	end
	addPart(
		model,
		"SnowCap",
		Vector3.new(1.4, 0.6, 1.4),
		CFrame.new(0, 16.6, 0),
		COLORS.Snow,
		{ collide = false, material = Enum.Material.Snow }
	)
end

local function buildBench(model: Model, footprint: Vector2)
	local w = footprint.X
	slot(
		addPart(
			model,
			"Seat",
			Vector3.new(w, 0.4, 1.6),
			CFrame.new(0, 1.5, -0.3),
			COLORS.WoodLight,
			{ material = Enum.Material.WoodPlanks }
		),
		1
	)
	slot(
		addPart(
			model,
			"Back",
			Vector3.new(w, 1.4, 0.3),
			CFrame.new(0, 2.5, 0.75),
			COLORS.WoodLight,
			{ material = Enum.Material.WoodPlanks }
		),
		2
	)
	for index, x in { -w / 2 + 0.6, w / 2 - 0.6 } do
		slot(addPart(model, `Leg{index}`, Vector3.new(0.4, 1.3, 1.6), CFrame.new(x, 0.65, -0.3), COLORS.Metal), 3)
	end
end

local function buildLamp(model: Model)
	slot(addPart(model, "Foot", Vector3.new(1.2, 0.4, 1.2), CFrame.new(0, 0.2, 0), COLORS.Metal), 2)
	slot(addPart(model, "Pole", Vector3.new(0.5, 11, 0.5), CFrame.new(0, 5.9, 0), COLORS.Metal), 1)
	local head = addPart(
		model,
		"Head",
		Vector3.new(1.4, 0.8, 1.4),
		CFrame.new(0, 11.6, 0),
		COLORS.WarmLight,
		{ material = Enum.Material.Neon, collide = false }
	)
	local light = Instance.new("PointLight")
	light.Color = COLORS.WarmLight
	light.Range = 18
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = head
end

-- ===== Phase 3, tranche B : dameuse et garage =====

-- Dameuse greybox (échelle du kit) posée dans `model`, repère `at` (pivot au sol, avant vers -Z). Longueur 24 studs
-- (lame à -11, fraise à +12,5), largeur 13. `ghost` : aucune collision ni rayon (dameuse en route).
-- Attachment "DriverSeat" dans la cabine : place du conducteur (GroomerService).
local function buildGroomer(model: Model, at: CFrame, ghost: boolean)
	local parts: { Part } = {}
	local function add(name: string, size: Vector3, offset: CFrame, color: Color3, extra: PartOptions?): Part
		local merged: PartOptions = { collide = if ghost then false else true }
		if extra then
			merged.material = extra.material
			merged.shape = extra.shape
			if extra.collide ~= nil and not ghost then
				merged.collide = extra.collide
			end
		end
		local part = addPart(model, name, size, at * offset, color, merged)
		table.insert(parts, part)
		return part
	end
	for index, x in { -5, 5 } do
		add(`Track{index}`, Vector3.new(3, 3, 18), CFrame.new(x, 1.5, 0), COLORS.Track)
	end
	slot(add("Body", Vector3.new(9, 3, 14), CFrame.new(0, 4.5, 2), COLORS.Red), 1)
	local cabin = slot(add("Cabin", Vector3.new(8, 5, 7), CFrame.new(0, 8.5, -3), COLORS.Cream), 2)
	add(
		"WindowFront",
		Vector3.new(7, 3, 0.2),
		CFrame.new(0, 9, -6.55),
		COLORS.Glass,
		{ material = Enum.Material.Glass }
	)
	for index, x in { -4.05, 4.05 } do
		add(`WindowSide{index}`, Vector3.new(0.2, 3, 5), CFrame.new(x, 9, -3), COLORS.Glass, {
			material = Enum.Material.Glass,
		})
	end
	add("Beacon", Vector3.new(4, 0.6, 1), CFrame.new(0, 11.3, -3), COLORS.WarmLight, {
		material = Enum.Material.Neon,
		collide = false,
	})
	slot(
		add("Blade", Vector3.new(13, 3, 1), CFrame.new(0, 2.2, -10.5), COLORS.Blade, {
			material = Enum.Material.Metal,
		}),
		3
	)
	for index, x in { -3, 3 } do
		add(`BladeArm{index}`, Vector3.new(0.6, 0.6, 2.5), CFrame.new(x, 2.6, -9.2), COLORS.Track)
	end
	add("Tiller", Vector3.new(11, 2, 3), CFrame.new(0, 1.6, 11), COLORS.Track)
	for _, part in parts do
		part.CanTouch = false
		if ghost then
			part.CanQuery = false
		end
	end
	local seat = Instance.new("Attachment")
	seat.Name = "DriverSeat"
	seat.Position = Vector3.new(0, -1, 0.5)
	seat.Parent = cabin
end

-- Garage de la dameuse : hangar ouvert sur l'avant (-Z) et les côtés, dameuse garée dedans (sous-Model "Groomer").
local function buildGarage(model: Model, footprint: Vector2)
	local w, d = footprint.X, footprint.Y
	addPart(model, "Slab", Vector3.new(w, 0.6, d), CFrame.new(0, 0.3, 0), COLORS.Stone, {
		material = Enum.Material.Slate,
	})
	slot(
		addPart(model, "BackWall", Vector3.new(w, 10, 1), CFrame.new(0, 5.6, d / 2 - 0.5), COLORS.WoodDark, {
			material = Enum.Material.WoodPlanks,
		}),
		1
	)
	for index, corner in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
		slot(
			addPart(
				model,
				`Pillar{index}`,
				Vector3.new(1.2, 10, 1.2),
				CFrame.new(corner.X * (w / 2 - 0.6), 5.6, corner.Y * (d / 2 - 0.6)),
				COLORS.WoodLight,
				{ material = Enum.Material.WoodPlanks }
			),
			2
		)
	end
	addPart(model, "Roof", Vector3.new(w + 2, 1, d + 2), CFrame.new(0, 11.1, 0), COLORS.Snow, {
		material = Enum.Material.Snow,
	})
	slot(addPart(model, "Fascia", Vector3.new(w, 1.2, 0.6), CFrame.new(0, 10, -d / 2 + 0.3), COLORS.Red), 3)
	local groomer = Instance.new("Model")
	groomer.Name = "Groomer"
	buildGroomer(groomer, CFrame.new(0, 0.6, -0.5), false)
	groomer.WorldPivot = CFrame.new(0, 0.6, -0.5)
	groomer.Parent = model
end

local ASSETS_FOLDER = "MET_Assets"

-- Modèle de l'Art « Dossier/Nom » sous ReplicatedStorage.MET_Assets (Model ou BasePart), nil s'il est absent.
function BuildingModels.FindAsset(path: string): Instance?
	local folderName, assetName = string.match(path, "^([%w_]+)/([%w_]+)$")
	if folderName == nil or assetName == nil then
		return nil
	end
	local root = ReplicatedStorage:FindFirstChild(ASSETS_FOLDER)
	local folder = if root then root:FindFirstChild(folderName) else nil
	local asset = if folder then folder:FindFirstChild(assetName) else nil
	if asset and (asset:IsA("Model") or asset:IsA("BasePart")) then
		return asset
	end
	return nil
end

-- Copie d'un modèle du kit dans `model` : pièces ancrées, sans contact (collision gardée telle qu'importée).
local function buildFromAsset(model: Model, asset: Instance)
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

-- Repli greybox d'une décoration du kit non importée : une boîte de l'emprise et de la hauteur de la fiche.
local function buildFallback(model: Model, footprint: Vector2, height: number)
	addPart(
		model,
		"Box",
		Vector3.new(footprint.X, height, footprint.Y),
		CFrame.new(0, height / 2, 0),
		COLORS.WoodLight,
		{ material = Enum.Material.WoodPlanks }
	)
end

-- Crée le modèle d'un genre (nil si genre inconnu) : greybox du prototype, ou copie du modèle de l'Art (phase 3,
-- repli greybox). Pivot au sol, au centre de l'emprise, non parenté.
function BuildingModels.Create(kind: string): Model?
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = kind
	local asset = if spec.asset then BuildingModels.FindAsset(spec.asset) else nil
	if asset then
		buildFromAsset(model, asset)
	elseif spec.asset then
		buildFallback(model, spec.footprint, spec.height)
	elseif kind == "Rental" then
		buildRental(model, spec.footprint)
	elseif kind == "Cafe" then
		buildCafe(model, spec.footprint)
	elseif kind == "Tree" then
		buildTree(model)
	elseif kind == "Bench" then
		buildBench(model, spec.footprint)
	elseif kind == "Lamp" then
		buildLamp(model)
	elseif kind == "Groomer" then
		buildGarage(model, spec.footprint)
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Critère 19c (R3) : fondation de pierre sous un bâtiment posé en léger dévers (ConstructionRules.FootingFrom).
-- `depth` : profondeur sous le pivot (studs) ; rien si depth <= 0. La fondation remonte de
-- World.FoundationOverlap DANS la base (aucun joint visible) et reste 0,2 stud en retrait de chaque bord (pas de
-- scintillement avec les faces du socle). Ancrée, collidable comme le socle. Remplace une fondation existante.
local FOUNDATION_NAME = "Foundation"
local FOUNDATION_OVERLAP = World.FoundationOverlap

function BuildingModels.AddFoundation(model: Model, kind: string, depth: number)
	local existing = model:FindFirstChild(FOUNDATION_NAME)
	if existing then
		existing:Destroy()
	end
	local spec = Buildings.Specs[kind]
	if spec == nil or not (depth > 0) then
		return
	end
	local pivot = model:GetPivot()
	local height = depth + FOUNDATION_OVERLAP
	addPart(
		model,
		FOUNDATION_NAME,
		Vector3.new(math.max(spec.footprint.X - 0.4, 0.4), height, math.max(spec.footprint.Y - 0.4, 0.4)),
		pivot * CFrame.new(0, FOUNDATION_OVERLAP - height / 2, 0),
		COLORS.Stone,
		{ material = Enum.Material.Slate }
	)
end

-- Jalon 5 : panneau doré « NIV. n » au-dessus d'un objet amélioré (bâtiment, téléski). Remplace un panneau
-- existant ; rien au niveau 1. `at` (monde) : position du panneau ; par défaut, au-dessus de la boîte du modèle.
-- Greybox provisoire (une Part + un SurfaceGui), remplacé par l'Art.
local BADGE_NAME = "LevelBadge"

function BuildingModels.AddLevelBadge(model: Model, level: number, at: Vector3?)
	local existing = model:FindFirstChild(BADGE_NAME)
	if existing then
		existing:Destroy()
	end
	if level < 2 then
		return
	end
	local position = at
	if position == nil then
		local boxCFrame, boxSize = model:GetBoundingBox()
		position = boxCFrame.Position + Vector3.new(0, boxSize.Y / 2 + 1.6, 0)
	end
	local badge = addPart(
		model,
		BADGE_NAME,
		Vector3.new(4, 1.6, 0.3),
		CFrame.new(position :: Vector3) * CFrame.Angles(0, math.rad(180), 0),
		COLORS.WarmLight,
		{ collide = false }
	)
	badge.CastShadow = false
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new("SurfaceGui")
		surface.Face = face
		surface.PixelsPerStud = 40
		surface.Parent = badge
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = COLORS.Door
		label.Text = `NIV. {level}`
		label.Parent = surface
	end
end

-- Phase 3, tranche B : dameuse seule (pivot au sol, avant vers -Z). `ghost` = true pour la dameuse en route (ni
-- collision ni rayon : elle traverse avatars et figurants). Modèle de l'Art MET_Assets.Vehicles.MET_Vehicle_Groomer_A
-- s'il est importé (il doit contenir une Attachment "DriverSeat"), sinon greybox.
BuildingModels.GroomerAsset = "Vehicles/MET_Vehicle_Groomer_A"

function BuildingModels.CreateGroomer(ghost: boolean): Model
	local model = Instance.new("Model")
	model.Name = "Groomer"
	local asset = BuildingModels.FindAsset(BuildingModels.GroomerAsset)
	if asset and asset:FindFirstChild("DriverSeat", true) then
		buildFromAsset(model, asset)
		if ghost then
			for _, descendant in model:GetDescendants() do
				if descendant:IsA("BasePart") then
					descendant.CanCollide = false
					descendant.CanQuery = false
				end
			end
		end
	else
		buildGroomer(model, CFrame.new(), ghost)
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Phase 3, tranche B : applique les 3 couleurs (indices de palette, 0 = couleur d'origine) aux pièces recolorables
-- de `model` (attribut CustomizeRules.SlotAttribute ou suffixe de nom _Primary / _Secondary / _Accent). La couleur
-- d'origine est mémorisée sur la pièce au premier passage. Renvoie le nombre de pièces recolorables trouvées.
function BuildingModels.ApplyColors(model: Instance, colors: { number }?): number
	local count = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			local slotValue = descendant:GetAttribute(CustomizeRules.SlotAttribute)
			local slotIndex = if typeof(slotValue) == "number"
				then slotValue
				else CustomizeRules.SlotOfName(descendant.Name)
			if slotIndex then
				local base = descendant:GetAttribute(CustomizeRules.BaseColorAttribute)
				if typeof(base) ~= "Color3" then
					base = descendant.Color
					descendant:SetAttribute(CustomizeRules.BaseColorAttribute, base)
				end
				descendant.Color = CustomizeRules.DisplayColor(colors, slotIndex, base :: Color3)
				count += 1
			end
		end
	end
	return count
end

-- Transforme un modèle en aperçu fantôme LOCAL (client) : semi-transparent, sans collision ni requête ni lumière.
function BuildingModels.MakeGhost(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = math.max(descendant.Transparency, 0.45)
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
		elseif descendant:IsA("Light") then
			descendant:Destroy()
		end
	end
end

return table.freeze(BuildingModels)
