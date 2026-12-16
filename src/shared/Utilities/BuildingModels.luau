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
-- 2026-12-07 (accord du créateur) : dameuse garée = CreateGroomer(false) (modèle de l'Art, repli greybox), toit du
-- garage relevé ; location = premier modèle importé de Config/Buildings `levelAssets[niveau]` puis `assets` (niv. 2 :
-- L2_V2 ; niv. 1 : V3, puis v1, puis greybox), enseignes « Location » écrites par le jeu (`signs`, face calculée),
-- vitres *_Glass marquées NightGlowTag (Neon la nuit : Controllers/LightingController depuis U3, DEC-082).
-- Les pièces texturées (SurfaceAppearance) ne portent aucun suffixe d'emplacement : jamais recolorées.
-- Lot P8 : petits endroits (point photo, casiers, vin chaud, luge) = modèle de l'Art (`assets`, repli greybox), enseigne
-- écrite par le jeu et collision limitée aux sols et plates-formes (`solidParts`, IsSolidPart).
-- DEC-056 (paliers visuels, docs/design/PALIERS_VISUELS.md) : un genre qui a `lookAssets` (Config/Buildings) est « à
-- versions » : Create(kind, level, version) ; version 1 = BLOCS (greybox du genre, y compris pour les décors du kit :
-- blocs simples ci-dessous au lieu de la boîte de repli), version 2 ou 3 = premier modèle importé de
-- `lookAssets[version]`, sinon celui de la version d'en dessous. Le niveau ne change plus le modèle de ces genres (la
-- location, sans `lookAssets`, garde son modèle par niveau). Même emprise et même pivot pour les 3 versions.
-- Lot V1 (nommage de l'Art : version 3 = nom sans suffixe, 2 = « _Look2 », 1 = « _Look1 », sinon blocs) : garage de
-- la dameuse en versions 2 et 3 (dameuse garée ajoutée par le code dans toutes les versions), petits endroits en
-- version 2, buvette L1 (version 2) et L2 (version 3).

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
-- Dameuse garée (ajoutée par BuildingModels.Create, en GARAGE_PARK) = BuildingModels.CreateGroomer(false) : modèle
-- de l'Art s'il est importé (13,60 x 11,11 x 25,55 studs, collisions telles qu'importées), sinon greybox (13 x 11,6
-- x 23,5). Poteaux et mur de 12 studs : le toit (dessous à 12,6) passe au-dessus de la cabine de l'Art (haut à
-- 0,6 + 11,11 = 11,71 ; avec les anciens 10 studs, il la traversait).
local GARAGE_WALL = 12
local GARAGE_PARK = CFrame.new(0, 0.6, -0.5)

local function buildGarage(model: Model, footprint: Vector2)
	local w, d = footprint.X, footprint.Y
	local wallY = 0.6 + GARAGE_WALL / 2
	addPart(model, "Slab", Vector3.new(w, 0.6, d), CFrame.new(0, 0.3, 0), COLORS.Stone, {
		material = Enum.Material.Slate,
	})
	slot(
		addPart(model, "BackWall", Vector3.new(w, GARAGE_WALL, 1), CFrame.new(0, wallY, d / 2 - 0.5), COLORS.WoodDark, {
			material = Enum.Material.WoodPlanks,
		}),
		1
	)
	for index, corner in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
		slot(
			addPart(
				model,
				`Pillar{index}`,
				Vector3.new(1.2, GARAGE_WALL, 1.2),
				CFrame.new(corner.X * (w / 2 - 0.6), wallY, corner.Y * (d / 2 - 0.6)),
				COLORS.WoodLight,
				{ material = Enum.Material.WoodPlanks }
			),
			2
		)
	end
	local roofY = 0.6 + GARAGE_WALL + 0.5
	addPart(model, "Roof", Vector3.new(w + 2, 1, d + 2), CFrame.new(0, roofY, 0), COLORS.Snow, {
		material = Enum.Material.Snow,
	})
	slot(addPart(model, "Fascia", Vector3.new(w, 1.2, 0.6), CFrame.new(0, roofY - 1.1, -d / 2 + 0.3), COLORS.Red), 3)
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

-- Enseignes écrites par le jeu (Config/Buildings `signs`) : SurfaceGui sur la pièce nommée, texte crème sur le bois,
-- à l'échelle de la planche. Face calculée : celle dont la normale (après montage, repère du Model) s'aligne le mieux
-- sur `facing` (les planches importées peuvent être tournées d'un demi-tour : face Back, ou Left pour l'enseigne du
-- guichet du niveau 2). Pièce absente (autre modèle, repli) : rien.
local SIGN_GUI = "SignText"
local SIGN_TEXT_COLOR = Color3.fromHex("F4E9D8")
local SIGN_STROKE_COLOR = Color3.fromHex("3A2616")
local SIGN_FACES = {
	Enum.NormalId.Front,
	Enum.NormalId.Back,
	Enum.NormalId.Left,
	Enum.NormalId.Right,
	Enum.NormalId.Top,
	Enum.NormalId.Bottom,
}

-- Face d'une pièce dont la normale monde s'aligne le mieux sur `direction` (monde).
function BuildingModels.FaceToward(part: BasePart, direction: Vector3): Enum.NormalId
	local best, bestDot = Enum.NormalId.Front, -math.huge
	for _, face in SIGN_FACES do
		local dot = part.CFrame:VectorToWorldSpace(Vector3.FromNormalId(face)):Dot(direction)
		if dot > bestDot then
			best, bestDot = face, dot
		end
	end
	return best
end

local function addSign(model: Model, sign: Buildings.BuildingSign)
	local part = model:FindFirstChild(sign.part, true)
	if part == nil or not part:IsA("BasePart") or part:FindFirstChild(SIGN_GUI) then
		return
	end
	-- Appelé avant tout PivotTo du Model (copie de l'Art pivotée sur CFrame.new()) : repère du Model = repère monde.
	local surface = Instance.new("SurfaceGui")
	surface.Name = SIGN_GUI
	surface.Face = BuildingModels.FaceToward(part, sign.facing)
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.LightInfluence = 1
	surface.Parent = part
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.Position = UDim2.fromScale(0.05, 0.1)
	label.Font = Enum.Font.SourceSansBold
	label.TextScaled = true
	label.TextColor3 = SIGN_TEXT_COLOR
	label.TextStrokeColor3 = SIGN_STROKE_COLOR
	label.TextStrokeTransparency = 0.4
	label.Text = sign.text
	label.Parent = surface
end

-- 2026-12-10 : enseigne d'une pièce de l'Art posée hors catalogue (tapis de l'école, V1Service). `sign.facing` en
-- MONDE ici (le modèle peut être déjà placé) ; rien si la pièce manque ou porte déjà son texte.
function BuildingModels.AddSign(model: Model, sign: Buildings.BuildingSign)
	addSign(model, sign)
end

-- Vitres chaudes d'un modèle de l'Art (pièce *_Glass) : marquées pour l'éclairage de nuit. Lu côté client par
-- Controllers/LightingController (U3, DEC-082) : néon ambre la nuit, allumées une à une au crépuscule.
BuildingModels.NightGlowTag = "MET_NightGlow"

local function tagNightGlow(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and string.sub(descendant.Name, -6) == "_Glass" then
			descendant:AddTag(BuildingModels.NightGlowTag)
		end
	end
end

-- Lot P8 (Config/Buildings `solidParts`) : une pièce garde sa collision si son nom finit par « _<suffixe> » pour un
-- des suffixes (« WoodDark » vise « MET_Bld_PhotoSpot_A_WoodDark ») ; pas de liste = collision telle qu'importée.
function BuildingModels.IsSolidPart(name: string, solidParts: { string }?): boolean
	if solidParts == nil then
		return true
	end
	for _, suffix in solidParts do
		local tail = "_" .. suffix
		if #name > #tail and string.sub(name, -#tail) == tail then
			return true
		end
	end
	return false
end

-- Applique `solidParts` à la copie de l'Art : les autres pièces deviennent traversables (CanQuery gardé : visée et
-- rayons de la construction inchangés).
local function applySolidParts(model: Model, solidParts: { string }?)
	if solidParts == nil then
		return
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and not BuildingModels.IsSolidPart(descendant.Name, solidParts) then
			descendant.CanCollide = false
		end
	end
end

-- Premier modèle de l'Art importé parmi `paths` (ordre de la liste) et son chemin, nil si aucun.
local function findFirstAsset(paths: { string }?): (Instance?, string?)
	for _, path in paths or {} do
		local asset = BuildingModels.FindAsset(path)
		if asset then
			return asset, path
		end
	end
	return nil, nil
end

-- Modèle de l'Art d'un genre à un niveau et son chemin « Dossier/Nom » (nil, nil : greybox). Genre à versions
-- (DEC-056, `lookAssets`) : `lookAssets[version]`, puis les versions inférieures jusqu'à 2 ; version 1 : greybox.
-- Sinon : `asset`, puis `levelAssets[niveau]`, `levelAssets[niveau - 1]`… jusqu'au niveau 2, puis `assets`.
local function assetFor(spec: Buildings.BuildingSpec, level: number?, version: number?): (Instance?, string?)
	local byVersion = spec.lookAssets
	if byVersion then
		local wanted = math.clamp(math.floor(version or 1), 1, 3)
		-- Lot V1 : `_Look1` (version 1 de l'Art, rare) seulement s'il est listé en `lookAssets[1]` ; sinon blocs.
		for index = wanted, 1, -1 do
			local asset, path = findFirstAsset(byVersion[index])
			if asset then
				return asset, path
			end
		end
		return nil, nil
	end
	if spec.asset then
		local asset = BuildingModels.FindAsset(spec.asset)
		return asset, if asset then spec.asset else nil
	end
	local byLevel = spec.levelAssets
	if byLevel and level then
		for wanted = math.floor(level), 2, -1 do
			local asset, path = findFirstAsset(byLevel[wanted])
			if asset then
				return asset, path
			end
		end
	end
	return findFirstAsset(spec.assets)
end

-- Chemin du modèle de l'Art qu'aurait ce genre à ce niveau et à cette version (nil : greybox ou genre inconnu). Le
-- serveur compare avant / après une amélioration pour savoir s'il doit remplacer le modèle (ConstructionService).
function BuildingModels.AssetPathFor(kind: string, level: number?, version: number?): string?
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return nil
	end
	local _, path = assetFor(spec, level, version)
	return path
end

-- DEC-056 : vrai si un modèle de l'Art « Dossier/Nom » est importé (LookRules.ModelAvailable).
function BuildingModels.HasAsset(path: string): boolean
	return BuildingModels.FindAsset(path) ~= nil
end

-- DEC-056, lot V1 : modèle de l'Art d'une installation fixe hors catalogue (panneau d'accueil, CounterService) :
-- premier modèle importé de `paths` (ordre de la liste), mêmes traitements qu'un genre (ancrage, `solidParts`,
-- enseignes, vitres). nil si aucun n'est importé (l'appelant garde sa greybox). Pivot au sol, non parenté.
function BuildingModels.CreateFromAsset(
	name: string,
	paths: { string },
	signs: { Buildings.BuildingSign }?,
	solidParts: { string }?
): Model?
	local asset = findFirstAsset(paths)
	if asset == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = name
	buildFromAsset(model, asset)
	applySolidParts(model, solidParts)
	for _, sign in signs or {} do
		addSign(model, sign)
	end
	tagNightGlow(model)
	model.WorldPivot = CFrame.new()
	return model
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

-- B6 : petit commerce greybox (point photo, casiers, vin chaud) : socle, comptoir ou casiers, auvent et enseigne
-- lumineuse côté façade (-Z), dans l'emprise de la fiche. Couleur d'enseigne propre au genre (lecture d'un coup d'œil).
local SMALL_SIGN: { [string]: Color3 } = {
	PhotoSpot = COLORS.Red,
	SkiLockers = COLORS.WoodDark,
	MulledWineStand = COLORS.WarmLight,
}
local function buildSmallShop(model: Model, kind: string, footprint: Vector2, height: number)
	local w, d = footprint.X, footprint.Y
	addPart(model, "Base", Vector3.new(w, 0.6, d), CFrame.new(0, 0.3, 0), COLORS.WoodDark, {
		material = Enum.Material.WoodPlanks,
	})
	slot(
		addPart(
			model,
			"Body",
			Vector3.new(w - 1, height * 0.45, d * 0.5),
			CFrame.new(0, 0.6 + height * 0.225, d * 0.2),
			COLORS.WoodLight,
			{
				material = Enum.Material.WoodPlanks,
			}
		),
		1
	)
	for index, x in { -w / 2 + 0.6, w / 2 - 0.6 } do
		addPart(
			model,
			`Post{index}`,
			Vector3.new(0.6, height - 1, 0.6),
			CFrame.new(x, (height - 1) / 2, -d / 2 + 0.6),
			COLORS.WoodDark
		)
	end
	slot(addPart(model, "Roof", Vector3.new(w, 0.6, d), CFrame.new(0, height - 0.7, 0), COLORS.Red), 2)
	slot(
		addPart(
			model,
			"Sign",
			Vector3.new(w * 0.6, 1.4, 0.3),
			CFrame.new(0, height - 1.8, -d / 2 + 0.2),
			SMALL_SIGN[kind] or COLORS.WarmLight,
			{
				material = Enum.Material.Neon,
			}
		),
		3
	)
end

-- B6 : piste de luge des enfants greybox : butte de neige qui descend vers la façade (-Z, bas de la piste), départ en
-- haut (+Z), barrières de bois. Parts simples (repli greybox).
local function buildSledRun(model: Model, footprint: Vector2, height: number)
	local w, d = footprint.X, footprint.Y
	local tilt = CFrame.Angles(-math.atan2(height, d), 0, 0) -- +Z en haut, -Z en bas
	local mid = CFrame.new(0, height / 2, 0) * tilt
	addPart(model, "Ramp", Vector3.new(w - 4, 1, d), mid, COLORS.Snow, { material = Enum.Material.Snow })
	for index, x in { -w / 2 + 1, w / 2 - 1 } do
		slot(addPart(model, `Rail{index}`, Vector3.new(0.4, 1.2, d), mid * CFrame.new(x, 1.1, 0), COLORS.WoodLight), 1)
	end
	slot(addPart(model, "Start", Vector3.new(w, 0.8, 3), CFrame.new(0, height + 0.4, d / 2 - 1.5), COLORS.WoodDark), 2)
end

-- DEC-056 : version 1 (« blocs ») des décors du kit et du repère, qui n'avaient qu'une boîte de repli (PALIERS_VISUELS
-- §5 point 1). Parts simples dans l'emprise et la hauteur de la fiche, palette de l'Art Bible ; les pièces en hauteur
-- (feuillage, toile, drapeau) sont traversables.
local function buildFir(model: Model, footprint: Vector2, height: number, snowy: boolean)
	local width = math.min(footprint.X, footprint.Y)
	local trunk = math.max(1, height * 0.18)
	addPart(
		model,
		"Trunk",
		Vector3.new(width * 0.18, trunk, width * 0.18),
		CFrame.new(0, trunk / 2, 0),
		COLORS.WoodDark
	)
	local layers = 4
	local layerHeight = (height - trunk) / layers
	for index = 1, layers do
		local size = width * (1 - (index - 1) * 0.22)
		local y = trunk + layerHeight * (index - 0.5)
		addPart(
			model,
			`Foliage{index}`,
			Vector3.new(size, layerHeight * 1.1, size),
			CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(if index % 2 == 0 then 45 else 0), 0),
			COLORS.Fir,
			{ collide = false }
		)
		if snowy then
			addPart(
				model,
				`Snow{index}`,
				Vector3.new(size * 0.9, 0.4, size * 0.9),
				CFrame.new(0, y + layerHeight * 0.55, 0),
				COLORS.Snow,
				{ collide = false, material = Enum.Material.Snow }
			)
		end
	end
end

local function buildKitBlocks(model: Model, kind: string, footprint: Vector2, height: number): boolean
	local w, d = footprint.X, footprint.Y
	if kind == "FirSmall" or kind == "FirLarge" then
		buildFir(model, footprint, height, false)
	elseif kind == "FirSnow" then
		buildFir(model, footprint, height, true)
	elseif kind == "Deckchair" then
		slot(addPart(model, "Frame", Vector3.new(w, 0.4, d), CFrame.new(0, 1, 0), COLORS.WoodLight), 2)
		slot(
			addPart(
				model,
				"Back",
				Vector3.new(w * 0.9, 0.3, d * 0.45),
				CFrame.new(0, 1.9, d * 0.3) * CFrame.Angles(math.rad(50), 0, 0),
				COLORS.Red,
				{ collide = false }
			),
			1
		)
	elseif kind == "Parasol" then
		slot(addPart(model, "Pole", Vector3.new(0.4, height, 0.4), CFrame.new(0, height / 2, 0), COLORS.WoodLight), 2)
		slot(
			addPart(
				model,
				"Canopy",
				Vector3.new(7, 0.6, 7),
				CFrame.new(0, height - 0.3, 0),
				COLORS.Red,
				{ collide = false }
			),
			1
		)
	elseif kind == "SkiRack" then
		slot(addPart(model, "Rail", Vector3.new(w, 0.4, 0.6), CFrame.new(0, height * 0.6, 0), COLORS.WoodDark), 1)
		for index, x in { -w / 2 + 0.4, w / 2 - 0.4 } do
			addPart(
				model,
				`Leg{index}`,
				Vector3.new(0.4, height * 0.6, d * 0.8),
				CFrame.new(x, height * 0.3, 0),
				COLORS.WoodDark
			)
		end
		for index = 1, 5 do
			addPart(
				model,
				`Ski{index}`,
				Vector3.new(0.3, height * 0.95, 0.2),
				CFrame.new(-w / 2 + index * w / 6, height * 0.48, 0),
				if index % 2 == 0 then COLORS.Red else COLORS.Snow,
				{ collide = false }
			)
		end
	elseif kind == "BollardLight" then
		slot(
			addPart(
				model,
				"Post",
				Vector3.new(w * 0.8, height - 0.5, d * 0.8),
				CFrame.new(0, (height - 0.5) / 2, 0),
				COLORS.Metal
			),
			1
		)
		addPart(
			model,
			"Lamp",
			Vector3.new(w * 0.8, 0.5, d * 0.8),
			CFrame.new(0, height - 0.25, 0),
			COLORS.WarmLight,
			{ material = Enum.Material.Neon, collide = false }
		)
	elseif kind == "Snowman" then
		local base = math.min(w, d)
		for index, ratio in { 1, 0.75, 0.5 } do
			local size = base * ratio
			local y = ({ 0.5, 1.35, 2.0 })[index] * height / 2.4
			addPart(
				model,
				`Ball{index}`,
				Vector3.new(size, size, size),
				CFrame.new(0, y, 0),
				COLORS.Snow,
				{ shape = Enum.PartType.Ball, material = Enum.Material.Snow, collide = index == 1 }
			)
		end
	elseif kind == "SledWood" then
		for index, x in { -w / 2 + 0.25, w / 2 - 0.25 } do
			addPart(model, `Runner{index}`, Vector3.new(0.25, 0.3, d), CFrame.new(x, 0.15, 0), COLORS.Metal)
		end
		slot(addPart(model, "Deck", Vector3.new(w, 0.3, d * 0.8), CFrame.new(0, 0.6, 0), COLORS.WoodLight), 1)
	elseif kind == "Woodpile" then
		for row = 1, 3 do
			addPart(
				model,
				`Logs{row}`,
				Vector3.new(w * (1 - (row - 1) * 0.15), height / 3, d),
				CFrame.new(0, height / 3 * (row - 0.5), 0),
				if row % 2 == 0 then COLORS.WoodLight else COLORS.WoodDark,
				{ material = Enum.Material.Wood }
			)
		end
	elseif kind == "FlagPole" then
		addPart(model, "Foot", Vector3.new(1.4, 0.6, 1.4), CFrame.new(-w / 2 + 0.7, 0.3, 0), COLORS.Stone)
		slot(
			addPart(model, "Pole", Vector3.new(0.4, height, 0.4), CFrame.new(-w / 2 + 0.7, height / 2, 0), COLORS.Metal),
			2
		)
		slot(
			addPart(
				model,
				"Flag",
				Vector3.new(w - 1.2, 3, 0.15),
				CFrame.new(0.6, height - 2, 0),
				COLORS.Red,
				{ collide = false }
			),
			1
		)
	elseif kind == "WelcomeArch" then
		for index, x in { -w / 2 + 1, w / 2 - 1 } do
			slot(
				addPart(
					model,
					`Post{index}`,
					Vector3.new(2, height - 2, d * 0.5),
					CFrame.new(x, (height - 2) / 2, 0),
					COLORS.WoodDark
				),
				1
			)
		end
		slot(addPart(model, "Beam", Vector3.new(w, 2, d * 0.6), CFrame.new(0, height - 1, 0), COLORS.WoodLight), 2)
		slot(
			addPart(
				model,
				"Sign",
				Vector3.new(w * 0.5, 2.4, 0.4),
				CFrame.new(0, height - 3.6, -d * 0.3 - 0.2),
				COLORS.Red
			),
			3
		)
	else
		return false
	end
	return true
end

-- Crée le modèle d'un genre (nil si genre inconnu) : greybox du prototype, ou copie du modèle de l'Art (phase 3,
-- repli greybox). `level` (nil = 1) : modèle propre au niveau s'il existe (Config/Buildings `levelAssets`).
-- `version` (DEC-056, nil = 1) : version du modèle d'un genre à versions (`lookAssets`). Pivot au sol, au centre de
-- l'emprise, non parenté.
function BuildingModels.Create(kind: string, level: number?, version: number?): Model?
	local spec = Buildings.Specs[kind]
	if spec == nil then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = kind
	local asset = assetFor(spec, level, version)
	if asset then
		buildFromAsset(model, asset)
		applySolidParts(model, spec.solidParts)
		for _, sign in spec.signs or {} do
			addSign(model, sign)
		end
		tagNightGlow(model)
		if kind == "Groomer" then
			-- Lot V1 : garage de l'Art (versions 2 et 3) sans dameuse ; elle reste réaliste et garée en GARAGE_PARK.
			local groomer = BuildingModels.CreateGroomer(false)
			groomer:PivotTo(GARAGE_PARK)
			groomer.Parent = model
		end
	elseif spec.asset then
		-- DEC-056 : décor du kit à versions -> version 1 en blocs ; sinon (ou genre sans blocs) boîte de repli.
		if spec.lookAssets == nil or not buildKitBlocks(model, kind, spec.footprint, spec.height) then
			buildFallback(model, spec.footprint, spec.height)
		end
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
		local groomer = BuildingModels.CreateGroomer(false)
		groomer:PivotTo(GARAGE_PARK)
		groomer.Parent = model
	elseif kind == "KidsSledRun" then
		buildSledRun(model, spec.footprint, spec.height)
	elseif SMALL_SIGN[kind] ~= nil then
		buildSmallShop(model, kind, spec.footprint, spec.height)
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
local SHOW_LEVEL_BADGE = false

function BuildingModels.AddLevelBadge(model: Model, level: number, at: Vector3?)
	local existing = model:FindFirstChild(BADGE_NAME)
	if existing then
		existing:Destroy()
	end
	-- Test du 16/12 (Mathis) : plus de pancarte « NIV. n » au-dessus des bâtiments (le niveau se lit dans le menu) ;
	-- l'ancienne est retirée, rien n'est reposé. La suite est gardée, désactivée (règle : désactiver, pas supprimer).
	if level < 2 or SHOW_LEVEL_BADGE ~= true then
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
