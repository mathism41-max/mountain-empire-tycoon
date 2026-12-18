--!strict
-- Props : accessoires LOCAUX des cinématiques v2 (personnages, rideau, plaque, lettre, carnet, lampadaires, Lueur, siège, pièce, contours d'emplacement, copie de l'avatar), avec une table de correspondance vers les futurs modèles de l'Art et des remplaçants simples. Propriétaire : lead-luau-developer.
--
-- Règles (CINEMATIQUE_OUVERTURE_V2.md §1.6) :
-- - Tout est créé sur CE client (dossier Workspace.MET_CinematicProps) et retiré à la fin : personne d'autre ne voit
--   rien. Aucune pièce ne collisionne, ne reçoit de rayon (CanQuery) ni de contact (CanTouch).
-- - Le vrai personnage n'est JAMAIS déplacé : AvatarCopy() en fait une copie locale ancrée (ouverture, plan 5 : elle
--   marche avec les animations du personnage, Props.Animate).
-- - Table ASSETS : nom d'accessoire -> "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets. Quand l'Art livre un
--   modèle à ce chemin, il remplace le remplaçant sans toucher au code. Pivot attendu : aux pieds (personnages) ou
--   au centre de la base, face avant = -Z. Pour les poses, nommer les bras "RightArm" / "LeftArm" (pivot à l'épaule
--   inutile : la pose recalcule la place depuis la position d'origine) ; sans ces pièces, le modèle reste immobile.
-- - Remplaçants : « mannequins » aux proportions d'un avatar R15 (tête, torse, bras, jambes en pièces simples) et
--   pièces basiques. Couleurs de l'Art Bible §2 (bois, neige, rouge d'Émile), lueur bleue de la charte (Glow).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BuildingModels = require(Shared:WaitForChild("Utilities"):WaitForChild("BuildingModels"))
local RigAccessories = require(Shared:WaitForChild("Utilities"):WaitForChild("RigAccessories"))

local FOLDER_NAME = "MET_CinematicProps"

-- Modèles de l'Art. Importés (P7, docs/reports/import-p7-2026-12-07.md) : Émile, Marcel (pivot entre les pieds, face
-- -Z ; bras LeftArm / RightArm, pièces tenues avec l'attribut HeldBy) et le siège du vieux télésiège (pivot sur le
-- câble, dans la pince). Les autres attendent encore l'Art : remplaçants.
local ASSETS: { [string]: string } = table.freeze({
	Emile = "Characters/MET_Char_Emile_A",
	Marcel = "Characters/MET_Char_Marcel_A",
	Skier = "Characters/MET_NPC_Skier_A",
	Curtain = "Props/MET_Prop_MetalCurtain",
	Letter = "Props/MET_Prop_EmileLetter",
	Notebook = "Props/MET_Prop_EmileNotebook",
	Plaque = "Props/MET_Prop_PadPlate_8",
	StreetLamp = "Props/MET_Prop_OldStreetLamp",
	HangingSeat = "Lift/MET_Lift_ChairSeat_A",
	Coin = "Props/MET_Prop_Coin",
	-- « L'héritage d'Émile » (import du 2026-12-09, docs/reports/import-heritage-cine-2026-12-09.md) : rigs R15
	-- (HumanoidRootPart + Humanoid + Animator, 15 Motor6D, pivot au sol entre les pieds, face -Z) et accessoires (Part
	-- `Markers` et ses Attachments ; versions neuve et rouillée au même pivot).
	EmileOld = "Characters/MET_Char_EmileOld_R15",
	EmileYoung = "Characters/MET_Char_EmileYoung_R15",
	ChildPerche = "Characters/MET_Char_ChildPerche_R15",
	PulleyNew = "Cinematic/MET_Cine_Pulley_New",
	PulleyRusty = "Cinematic/MET_Cine_Pulley_Rusty",
	LeverNew = "Cinematic/MET_Cine_Lever_New",
	LeverRusty = "Cinematic/MET_Cine_Lever_Rusty",
	ChaletWindow = "Cinematic/MET_Cine_ChaletWindow_Lit",
	Perche = "Cinematic/MET_Cine_Perche_New",
	-- Lot v3 (2026-12-09, retour du créateur : décors « cubiques », tête d'Émile) : préférés aux anciens s'ils existent.
	EmileOldV2 = "Characters/MET_Char_EmileOld_R15_v2",
	EmileYoungV2 = "Characters/MET_Char_EmileYoung_R15_v2",
	LeverCabinNew = "Cinematic/MET_Cine_LeverCabin_New",
	BoothClosed = "Cinematic/MET_Cine_Booth_Closed",
	BenchOld = "Cinematic/MET_Cine_Bench_Old",
	-- Kit du début (DEC-110 §1) : la clé de Steve au ruban rouge (repères Grip, Jaw, Shine), revue aux plans 2 et 5.
	SteveKey = "Story/MET_Story_SteveKey",
})

local COLORS = table.freeze({
	Skin = Color3.fromRGB(234, 192, 160),
	SkinOld = Color3.fromRGB(222, 178, 150),
	Navy = Color3.fromHex("2B3A55"),
	Charcoal = Color3.fromHex("3A3A40"),
	Brown = Color3.fromHex("6B4528"),
	Wood = Color3.fromHex("8A5A33"),
	WoodLight = Color3.fromHex("B9824F"),
	Red = Color3.fromHex("C8282E"),
	White = Color3.fromHex("F4F7FB"),
	Paper = Color3.fromHex("EDE3CF"),
	Iron = Color3.fromHex("3A3A3A"),
	Rust = Color3.fromHex("8B4A2B"),
	Shutter = Color3.fromHex("7A8088"),
	Warm = Color3.fromHex("FFB65C"),
	Gold = Color3.fromHex("FFC857"),
	Glow = Color3.fromHex("6FD0FF"),
	Glacier = Color3.fromHex("8FD3FF"),
	Green = Color3.fromHex("6EE09A"),
	Pencil = Color3.fromHex("5A5A66"),
})

export type Rig = {
	model: Model,
	parts: { [string]: BasePart },
	base: { [string]: CFrame }, -- place de chaque pièce dans le repère du pivot (pieds)
	pivot: CFrame,
}

export type MannequinStyle = {
	skin: Color3?,
	coat: Color3?,
	pants: Color3?,
	hat: Color3?,
	scarf: Color3?,
	moustache: boolean?,
	lantern: boolean?,
	notebook: boolean?, -- carnet ficelé d'un cordon rouge sous le bras gauche
	skis: boolean?, -- skis sur l'épaule
}

local Props = {}

Props.Colors = COLORS
Props.Assets = ASSETS

local folder: Folder? = nil

function Props.Folder(): Folder
	local current = folder
	if current and current.Parent then
		return current
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

function Props.ClearAll()
	local current = folder
	if current then
		current:Destroy()
	end
	folder = nil
end

-- Pièce locale inerte (ancrée, sans collision, sans rayon ni contact, sans ombre portée pour les petites).
function Props.Part(
	parent: Instance,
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
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		part.Shape = shape
	end
	part.CastShadow = size.Magnitude > 3
	part.Parent = parent
	return part
end

local function inert(model: Instance)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		elseif descendant:IsA("Script") or descendant:IsA("LocalScript") or descendant:IsA("ForceField") then
			descendant:Destroy()
		end
	end
end

-- Copie d'un modèle de l'Art (nil s'il n'est pas importé).
function Props.FromAsset(name: string): Model?
	local path = ASSETS[name]
	local asset = if path then BuildingModels.FindAsset(path) else nil
	if asset == nil then
		return nil
	end
	local ok, copy = pcall(function(): Instance
		return asset:Clone()
	end)
	if not ok or copy == nil then
		return nil
	end
	local model: Model
	if copy:IsA("Model") then
		model = copy
	else
		model = Instance.new("Model")
		copy.Parent = model
	end
	inert(model)
	model.Name = `Prop_{name}`
	return model
end

local function rigFrom(model: Model): Rig
	local pivot = model:GetPivot()
	local parts: { [string]: BasePart } = {}
	local base: { [string]: CFrame } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			parts[descendant.Name] = descendant
			base[descendant.Name] = pivot:ToObjectSpace(descendant.CFrame)
		end
	end
	return { model = model, parts = parts, base = base, pivot = pivot }
end

-- Place le personnage (pieds) ; les pièces gardent leur pose relative.
function Props.Place(rig: Rig, cframe: CFrame)
	rig.pivot = cframe
	rig.model:PivotTo(cframe)
end

-- Lève un bras (degrés : 0 = le long du corps, 90 = tendu devant), autour de l'épaule.
function Props.PoseArm(rig: Rig, side: "Right" | "Left", degrees: number)
	local name = `{side}Arm`
	local part, rest = rig.parts[name], rig.base[name]
	if part == nil or rest == nil then
		return
	end
	local shoulder = rest * CFrame.new(0, part.Size.Y / 2, 0)
	local pose = shoulder * CFrame.Angles(math.rad(degrees), 0, 0) * CFrame.new(0, -part.Size.Y / 2, 0)
	part.CFrame = rig.pivot * pose
	-- Ce qui est tenu dans la main suit le bras (lanterne, lettre attachées au nom du bras).
	for childName, held in rig.parts do
		local attached = held:GetAttribute("HeldBy")
		if attached == name then
			local offset = rig.base[childName]
			if offset then
				held.CFrame = rig.pivot * pose * rest:ToObjectSpace(offset)
			end
		end
	end
end

-- Position de la main d'un bras levé de `degrees` (même calcul que PoseArm, sans rien bouger) : la pièce
-- "<Side>Hand" tenue par le bras si le modèle en a une (modèles P7), sinon le bout du bras.
function Props.HandOf(rig: Rig, side: "Right" | "Left", degrees: number): Vector3
	local name = `{side}Arm`
	local part, rest = rig.parts[name], rig.base[name]
	if part == nil or rest == nil then
		local sign = if side == "Right" then 1 else -1
		return (rig.pivot * CFrame.new(sign * 1.42, 4.2, 0) * CFrame.Angles(math.rad(degrees), 0, 0) * CFrame.new(
			0,
			-2.1,
			0
		)).Position
	end
	local shoulder = rest * CFrame.new(0, part.Size.Y / 2, 0)
	local pose = shoulder * CFrame.Angles(math.rad(degrees), 0, 0) * CFrame.new(0, -part.Size.Y / 2, 0)
	local hand, handRest = rig.parts[`{side}Hand`], rig.base[`{side}Hand`]
	if hand and handRest and hand:GetAttribute("HeldBy") == name then
		return (rig.pivot * pose * rest:ToObjectSpace(handRest)).Position
	end
	return (rig.pivot * pose * CFrame.new(0, -part.Size.Y / 2, 0)).Position
end

-- Modèle de l'Art : cache les accessoires que la scène ne veut pas (lanterne de Marcel au carnet, carnet). Les pièces
-- restent (PoseArm les déplace) mais sont invisibles et leur lumière éteinte.
local function hideUnwanted(model: Model, style: MannequinStyle)
	local hidden: { [string]: boolean } = {}
	if not style.lantern then
		hidden.Lantern, hidden.LanternFrame = true, true
	end
	if not style.notebook then
		hidden.Notebook, hidden.NotebookPages, hidden.Cord = true, true, true
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and hidden[descendant.Name] then
			descendant.Transparency = 1
			for _, light in descendant:GetDescendants() do
				if light:IsA("Light") then
					light.Enabled = false
				end
			end
		end
	end
end

-- ===== Personnages =====

-- Mannequin aux proportions R15 (≈ 5,3 studs), pivot aux pieds, face avant = -Z.
function Props.Mannequin(name: string, style: MannequinStyle): Rig
	local asset = Props.FromAsset(name)
	if asset then
		hideUnwanted(asset, style)
		asset.Parent = Props.Folder()
		return rigFrom(asset)
	end
	local model = Instance.new("Model")
	model.Name = `Prop_{name}`
	local skin = style.skin or COLORS.Skin
	local coat = style.coat or COLORS.Navy
	local pants = style.pants or COLORS.Charcoal
	local root = CFrame.identity
	for _, sign in { -1, 1 } do
		Props.Part(
			model,
			if sign < 0 then "LeftLeg" else "RightLeg",
			Vector3.new(0.9, 2.2, 0.95),
			root * CFrame.new(sign * 0.5, 1.1, 0),
			pants
		)
		Props.Part(
			model,
			if sign < 0 then "LeftBoot" else "RightBoot",
			Vector3.new(0.95, 0.5, 1.25),
			root * CFrame.new(sign * 0.5, 0.25, -0.12),
			COLORS.Brown
		)
		Props.Part(
			model,
			if sign < 0 then "LeftArm" else "RightArm",
			Vector3.new(0.8, 2.1, 0.8),
			root * CFrame.new(sign * 1.42, 3.15, 0),
			coat
		)
	end
	Props.Part(model, "Torso", Vector3.new(2.05, 2.1, 1.05), root * CFrame.new(0, 3.25, 0), coat)
	Props.Part(
		model,
		"Head",
		Vector3.new(1.25, 1.25, 1.25),
		root * CFrame.new(0, 4.95, 0),
		skin,
		nil,
		Enum.PartType.Ball
	)
	if style.hat then
		Props.Part(
			model,
			"Hat",
			Vector3.new(1.3, 0.7, 1.3),
			root * CFrame.new(0, 5.5, 0),
			style.hat,
			Enum.Material.Fabric
		)
	end
	if style.scarf then
		Props.Part(
			model,
			"Scarf",
			Vector3.new(1.5, 0.45, 1.25),
			root * CFrame.new(0, 4.35, 0),
			style.scarf,
			Enum.Material.Fabric
		)
		Props.Part(
			model,
			"ScarfEnd",
			Vector3.new(0.35, 1.1, 0.12),
			root * CFrame.new(0.35, 3.75, 0.6),
			style.scarf,
			Enum.Material.Fabric
		)
	end
	if style.moustache then
		Props.Part(
			model,
			"Moustache",
			Vector3.new(0.8, 0.18, 0.2),
			root * CFrame.new(0, 4.75, -0.6),
			COLORS.White,
			Enum.Material.Fabric
		)
	end
	if style.lantern then
		local lantern = Props.Part(
			model,
			"Lantern",
			Vector3.new(0.45, 0.6, 0.45),
			root * CFrame.new(-1.42, 1.85, -0.1),
			COLORS.Warm,
			Enum.Material.Neon
		)
		lantern:SetAttribute("HeldBy", "LeftArm")
		local light = Instance.new("PointLight")
		light.Color = COLORS.Warm
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = lantern
	end
	if style.notebook then
		local book = Props.Part(
			model,
			"Notebook",
			Vector3.new(0.25, 1.9, 1.5),
			root * CFrame.new(-1.0, 3.3, 0.2),
			COLORS.Brown,
			Enum.Material.Fabric
		)
		book:SetAttribute("HeldBy", "LeftArm")
		local cord = Props.Part(
			model,
			"Cord",
			Vector3.new(0.3, 0.12, 1.55),
			root * CFrame.new(-1.0, 3.3, 0.2),
			COLORS.Red,
			Enum.Material.Fabric
		)
		cord:SetAttribute("HeldBy", "LeftArm")
	end
	if style.skis then
		for _, offset in { -0.15, 0.15 } do
			Props.Part(
				model,
				"Ski",
				Vector3.new(0.18, 0.08, 6),
				root * CFrame.new(1.25 + offset, 4.3, 0) * CFrame.Angles(math.rad(35), 0, 0),
				COLORS.Red
			)
		end
	end
	model.WorldPivot = root
	model.Parent = Props.Folder()
	return rigFrom(model)
end

-- Copie locale de l'avatar du joueur (ancrée, inerte, scripts retirés). Renvoie aussi la hauteur pieds -> racine.
-- nil si le personnage ne se copie pas (repli : mannequin).
function Props.AvatarCopy(character: Model?): (Model?, number)
	if character == nil then
		return nil, 3
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") then
		return nil, 3
	end
	local rootHeight = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2
	local archivable = character.Archivable
	character.Archivable = true
	local ok, copy = pcall(function(): Instance
		return character:Clone()
	end)
	character.Archivable = archivable
	if not ok or copy == nil or not copy:IsA("Model") then
		return nil, rootHeight
	end
	-- Objet local tenu par le joueur (clé de Marcel) : la copie arrive toujours les mains vides.
	for _, item in copy:GetChildren() do
		if item:IsA("Model") and string.sub(item.Name, 1, 5) == "Prop_" then
			item:Destroy()
		end
	end
	inert(copy)
	-- Test PS5 du 2026-12-10 (écharpes qui volent) : chaque accessoire de la copie soudé au corps, sinon retiré.
	pcall(RigAccessories.Secure, copy)
	copy.Name = "Prop_Avatar"
	local copyHumanoid = copy:FindFirstChildOfClass("Humanoid")
	if copyHumanoid then
		copyHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		copyHumanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		copyHumanoid.NameDisplayDistance = 0
	end
	local copyRoot = copy:FindFirstChild("HumanoidRootPart")
	if copyRoot and copyRoot:IsA("BasePart") then
		copy.PrimaryPart = copyRoot
		copyRoot.Transparency = 1
	end
	copy.Parent = Props.Folder()
	return copy, rootHeight
end

-- Identifiants des animations de marche et d'attente du personnage (enfants du script Animate de Roblox, lus sur le
-- VRAI personnage : la copie perd ses scripts). Table vide si le personnage n'en a pas.
function Props.AnimationIds(character: Model?): { [string]: string }
	local ids: { [string]: string } = {}
	local animate = if character then character:FindFirstChild("Animate") else nil
	if animate == nil then
		return ids
	end
	for _, name in { "walk", "idle" } do
		local holder = animate:FindFirstChild(name)
		local animation = if holder then holder:FindFirstChildWhichIsA("Animation") else nil
		if animation and animation.AnimationId ~= "" then
			ids[name] = animation.AnimationId
		end
	end
	return ids
end

-- Rend une copie d'avatar animable : racine ancrée (la scène la déplace par PivotTo), membres libres reliés par leurs
-- articulations (toujours sans collision), machine d'états du Humanoid coupée ; charge les animations demandées.
-- Renvoie les pistes chargées (vide si impossible : la copie reste figée, rien d'autre ne change).
function Props.Animate(copy: Model, ids: { [string]: string }): { [string]: AnimationTrack }
	local tracks: { [string]: AnimationTrack } = {}
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	local root = copy:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or root == nil or not root:IsA("BasePart") or next(ids) == nil then
		return tracks
	end
	for _, descendant in copy:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= root then
			descendant.Anchored = false
		end
	end
	root.Anchored = true
	pcall(function()
		humanoid.EvaluateStateMachine = false
	end)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator == nil then
		local created = Instance.new("Animator")
		created.Parent = humanoid
		animator = created
	end
	local target = animator :: Animator
	for name, id in ids do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local ok, track = pcall(function(): AnimationTrack
			return target:LoadAnimation(animation)
		end)
		if ok and track then
			tracks[name] = track
		end
	end
	return tracks
end

-- ===== Objets =====

-- Rideau métallique (taille réglée par la scène ; pivot au bord HAUT, il « descend » en grandissant).
function Props.Curtain(): Part
	local model = Props.FromAsset("Curtain")
	if model then
		model.Parent = Props.Folder()
		local part = model:FindFirstChildWhichIsA("BasePart", true)
		if part and part:IsA("Part") then
			return part
		end
	end
	return Props.Part(
		Props.Folder(),
		"Prop_Curtain",
		Vector3.new(0.4, 1, 1),
		CFrame.identity,
		COLORS.Shutter,
		Enum.Material.CorrodedMetal
	)
end

-- Plaque d'Émile (DEC-050 : dalle carrée de bois cerclée de fer, 8 x 8, anneau vert « disponible », lanterne).
function Props.Plaque(at: CFrame): Model
	local model = Props.FromAsset("Plaque")
	if model then
		model:PivotTo(at)
		model.Parent = Props.Folder()
		return model
	end
	model = Instance.new("Model")
	model.Name = "Prop_Plaque"
	Props.Part(
		model,
		"Slab",
		Vector3.new(8, 0.5, 8),
		at * CFrame.new(0, 0.25, 0),
		COLORS.Wood,
		Enum.Material.WoodPlanks
	)
	for _, side in { { 0, 3.85, 8, 0.3 }, { 0, -3.85, 8, 0.3 }, { 3.85, 0, 0.3, 8 }, { -3.85, 0, 0.3, 8 } } do
		Props.Part(
			model,
			"Iron",
			Vector3.new(side[3], 0.6, side[4]),
			at * CFrame.new(side[1], 0.3, side[2]),
			COLORS.Iron,
			Enum.Material.Metal
		)
	end
	Props.Part(
		model,
		"Ring",
		Vector3.new(0.2, 4.6, 4.6),
		at * CFrame.new(0, 0.52, 0) * CFrame.Angles(0, 0, math.rad(90)),
		COLORS.Green,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	Props.Part(
		model,
		"Post",
		Vector3.new(0.3, 3, 0.3),
		at * CFrame.new(3.6, 1.5, 3.6),
		COLORS.Iron,
		Enum.Material.Metal
	)
	Props.Part(
		model,
		"Lamp",
		Vector3.new(0.6, 0.7, 0.6),
		at * CFrame.new(3.6, 3.2, 3.6),
		COLORS.Warm,
		Enum.Material.Neon
	)
	model.WorldPivot = at
	model.Parent = Props.Folder()
	return model
end

-- Lettre d'Émile (feuille debout, face avant -Z : tournée vers la caméra). `text` nil (ouverture, Play du 2026-12-10 :
-- texte illisible à la distance du plan, « Sur la valeur… ») : SANS texte, quelques lignes d'encre et le sceau bleu de
-- la Lueur (lisible sans lire). Sinon : le texte écrit à la main.
function Props.Letter(text: string?): Part
	local paper = Props.Part(
		Props.Folder(),
		"Prop_Letter",
		Vector3.new(1.7, 2.3, 0.05),
		CFrame.identity,
		COLORS.Paper,
		Enum.Material.Fabric
	)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.PixelsPerStud = 90
	surface.LightInfluence = 0.6
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.Parent = paper
	if text == nil then
		-- Lignes d'encre (écriture suggérée), puis le sceau de cire bleu de la Lueur en bas.
		local widths = { 0.78, 0.7, 0.8, 0.62, 0.74, 0.5 }
		for index, width in widths do
			local ink = Instance.new("Frame")
			ink.Name = `Ink{index}`
			ink.BorderSizePixel = 0
			ink.BackgroundColor3 = Color3.fromHex("1E2A4A")
			ink.BackgroundTransparency = 0.35
			ink.AnchorPoint = Vector2.new(0, 0.5)
			ink.Position = UDim2.fromScale(0.11, 0.14 + (index - 1) * 0.085)
			ink.Size = UDim2.fromScale(width, 0.014)
			ink.Parent = surface
		end
		local seal = Instance.new("Frame")
		seal.Name = "Seal"
		seal.BorderSizePixel = 0
		seal.BackgroundColor3 = COLORS.Glow
		seal.AnchorPoint = Vector2.new(0.5, 0.5)
		seal.Position = UDim2.fromScale(0.5, 0.8)
		seal.Size = UDim2.fromScale(0.3, 0.3 * 1.7 / 2.3)
		seal.Parent = surface
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = seal
		local rim = Instance.new("UIStroke")
		rim.Color = Color3.fromHex("2E6FA8")
		rim.Thickness = 3
		rim.Parent = seal
		return paper
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.86, 0.5)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.42)
	label.Font = Enum.Font.IndieFlower
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = Color3.fromHex("1E2A4A")
	label.Text = text
	label.Parent = surface
	return paper
end

-- Pièce qui éclaire : « Head » (repli en pièces simples) ou « *_Light » (modèle de l'Art, MET_Prop_OldStreetLamp :
-- _Timber, _Iron, _GlassDark, _Light ; aucune PointLight livrée).
local function isLampPiece(part: BasePart): boolean
	return part.Name == "Head" or string.sub(part.Name, -6) == "_Light"
end

-- Vieux lampadaire de l'ancienne piste (allumé ; Props.SetLight pour l'éteindre).
function Props.StreetLamp(at: CFrame): Model
	local model = Props.FromAsset("StreetLamp")
	if model then
		model:PivotTo(at)
		-- Modèle de l'Art : la PointLight est posée ici, sur la pièce « *_Light » (sinon l'allumage n'éclaire rien).
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") and isLampPiece(descendant) then
				if descendant:FindFirstChildWhichIsA("PointLight") == nil then
					local light = Instance.new("PointLight")
					light.Color = COLORS.Warm
					light.Range = 45
					light.Brightness = 3
					light.Shadows = false
					light.Parent = descendant
				end
				break
			end
		end
		model.Parent = Props.Folder()
		return model
	end
	model = Instance.new("Model")
	model.Name = "Prop_StreetLamp"
	Props.Part(model, "Post", Vector3.new(0.7, 16, 0.7), at * CFrame.new(0, 8, 0), COLORS.Iron, Enum.Material.Metal)
	local head = Props.Part(
		model,
		"Head",
		Vector3.new(2.4, 2, 2.4),
		at * CFrame.new(0, 16.8, 0),
		COLORS.Warm,
		Enum.Material.Neon
	)
	local light = Instance.new("PointLight")
	light.Color = COLORS.Warm
	light.Range = 45
	light.Brightness = 3
	light.Parent = head
	model.WorldPivot = at
	model.Parent = Props.Folder()
	return model
end

-- Allume / éteint les lumières (PointLight, SpotLight) d'un modèle et leur pièce : « Head » (repli : Neon -> métal)
-- ou « *_Light » (modèle de l'Art : Neon chaud allumé, sa matière et sa couleur d'origine éteint, gardées en attributs).
function Props.SetLight(model: Instance, on: boolean)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("PointLight") or descendant:IsA("SpotLight") then
			descendant.Enabled = on
		elseif descendant:IsA("BasePart") and descendant.Name == "Head" then
			descendant.Material = if on then Enum.Material.Neon else Enum.Material.Metal
			descendant.Color = if on then COLORS.Warm else COLORS.Iron
		elseif descendant:IsA("BasePart") and isLampPiece(descendant) then
			if descendant:GetAttribute("MET_OffMaterial") == nil then
				descendant:SetAttribute("MET_OffMaterial", descendant.Material.Name)
				descendant:SetAttribute("MET_OffColor", descendant.Color)
			end
			if on then
				descendant.Material = Enum.Material.Neon
				descendant.Color = COLORS.Warm
			else
				local name = descendant:GetAttribute("MET_OffMaterial")
				local color = descendant:GetAttribute("MET_OffColor")
				local ok, material = pcall(function(): Enum.Material
					return (Enum.Material :: any)[name]
				end)
				descendant.Material = if ok and material then material else Enum.Material.Glass
				if typeof(color) == "Color3" then
					descendant.Color = color
				end
			end
		end
	end
end

-- La Lueur bleue au sommet : sphère lumineuse et halo (BillboardGui), invisible au départ.
function Props.Glow(at: Vector3): (Model, BillboardGui)
	local model = Instance.new("Model")
	model.Name = "Prop_Glow"
	local core = Props.Part(
		model,
		"Core",
		Vector3.new(14, 14, 14),
		CFrame.new(at),
		COLORS.Glow,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	core.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = COLORS.Glow
	light.Range = 60
	light.Brightness = 6
	light.Enabled = false
	light.Parent = core
	local halo = Instance.new("BillboardGui")
	halo.Name = "Halo"
	halo.Size = UDim2.fromOffset(260, 260)
	halo.LightInfluence = 0
	halo.AlwaysOnTop = false
	halo.Enabled = false
	halo.Parent = core
	for index, ring in { { 1, 0.75 }, { 0.62, 0.55 }, { 0.32, 0.2 } } do
		local circle = Instance.new("Frame")
		circle.Name = `Ring{index}`
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromScale(ring[1], ring[1])
		circle.BackgroundColor3 = if index == 3 then COLORS.White else COLORS.Glow
		circle.BackgroundTransparency = ring[2]
		circle.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = circle
		circle.Parent = halo
	end
	model.Parent = Props.Folder()
	return model, halo
end

-- Vieux siège du télésiège d'Émile suspendu à un câble entre un pylône rouillé et la gare (le siège se balance).
-- Renvoie le modèle, la pièce « Seat » et le point d'accroche (pivot du balancement). Modèle de l'Art (P7) : pivot
-- sur le câble, face -Z le long du câble ; posé par PivotTo(point du câble), balancé autour de ce point. Toutes les
-- pièces du modèle autres que "Cable" et "Pylon" se balancent (OpeningScene).
function Props.HangingSeat(anchorA: Vector3, anchorB: Vector3, groundA: number): (Model, BasePart, Vector3)
	local model = Instance.new("Model")
	model.Name = "Prop_HangingSeat"
	local middle = (anchorA + anchorB) / 2 - Vector3.new(0, 1.2, 0)
	local span = (anchorB - anchorA).Magnitude
	Props.Part(
		model,
		"Cable",
		Vector3.new(0.18, 0.18, span),
		CFrame.lookAt(anchorA:Lerp(anchorB, 0.5), anchorB),
		COLORS.Iron,
		Enum.Material.Metal
	)
	local pylonHeight = math.max(anchorA.Y - groundA, 2)
	Props.Part(
		model,
		"Pylon",
		Vector3.new(1.2, pylonHeight, 1.2),
		CFrame.new(anchorA - Vector3.new(0, pylonHeight / 2, 0)),
		COLORS.Rust,
		Enum.Material.CorrodedMetal
	)
	local seatModel = Props.FromAsset("HangingSeat")
	local found = if seatModel
		then (seatModel:FindFirstChild("Seat", true) or seatModel:FindFirstChildWhichIsA("BasePart", true))
		else nil
	local seat: BasePart
	if seatModel and found and found:IsA("BasePart") then
		-- Point du câble au milieu de la portée ; face avant le long du câble, à plat (siège droit au repos).
		local onCable = anchorA:Lerp(anchorB, 0.5)
		local along = Vector3.new(anchorB.X - anchorA.X, 0, anchorB.Z - anchorA.Z)
		local facing = if along.Magnitude > 1e-3 then CFrame.lookAt(onCable, onCable + along) else CFrame.new(onCable)
		seatModel:PivotTo(facing)
		seatModel.Name = "Chair"
		seatModel.Parent = model
		seat = found
		middle = onCable
	else
		seat = Props.Part(
			model,
			"Seat",
			Vector3.new(4.2, 0.4, 1.6),
			CFrame.new(middle - Vector3.new(0, 4, 0)),
			COLORS.Rust,
			Enum.Material.CorrodedMetal
		)
		Props.Part(
			model,
			"Hanger",
			Vector3.new(0.2, 4, 0.2),
			CFrame.new(middle - Vector3.new(0, 2, 0)),
			COLORS.Iron,
			Enum.Material.Metal
		)
	end
	model.Parent = Props.Folder()
	return model, seat, middle
end

-- Pièce du guichet (disque doré), sans chiffre (§1.3, 4c).
function Props.Coin(): BasePart
	local model = Props.FromAsset("Coin")
	if model then
		model.Parent = Props.Folder()
		local part = model:FindFirstChildWhichIsA("BasePart", true)
		if part then
			return part
		end
	end
	return Props.Part(
		Props.Folder(),
		"Prop_Coin",
		Vector3.new(0.18, 1.1, 1.1),
		CFrame.identity,
		COLORS.Gold,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
end

-- Gerbe de poudreuse (émetteur local, déclenché par Emit ; vitesse suivie par TimeScale pendant le ralenti).
function Props.Powder(at: CFrame, color: Color3?): (Part, ParticleEmitter)
	local holder = Props.Part(Props.Folder(), "Prop_Powder", Vector3.new(1, 1, 1), at, COLORS.White)
	holder.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(color or COLORS.White)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.6, 1.1)
	emitter.Speed = NumberRange.new(6, 14)
	emitter.SpreadAngle = Vector2.new(70, 70)
	emitter.Acceleration = Vector3.new(0, -18, 0)
	emitter.Rate = 0
	emitter.Parent = holder
	return holder, emitter
end

-- Tempête de neige qui suit la caméra (émetteur dans une pièce placée devant elle).
function Props.Snowstorm(): (Part, ParticleEmitter)
	local holder = Props.Part(Props.Folder(), "Prop_Snowstorm", Vector3.new(60, 30, 4), CFrame.identity, COLORS.White)
	holder.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Color = ColorSequence.new(COLORS.White)
	emitter.LightEmission = 0.2
	emitter.Size = NumberSequence.new(0.18)
	emitter.Lifetime = NumberRange.new(1.2, 2)
	emitter.Rate = 450
	emitter.Speed = NumberRange.new(12, 22)
	emitter.EmissionDirection = Enum.NormalId.Back
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.Acceleration = Vector3.new(14, -10, 0)
	emitter.Parent = holder
	return holder, emitter
end

-- Contour d'emplacement au sol (4 côtés lumineux bleu glacier) et silhouette fantôme du bâtiment, cachés au départ.
function Props.SpotOutline(
	parent: Instance,
	at: CFrame,
	size: Vector2,
	ghostHeight: number
): { sides: { BasePart }, ghost: BasePart }
	local model = Instance.new("Model")
	model.Name = "Prop_Spot"
	local sides: { BasePart } = {}
	local w, d, t = size.X, size.Y, 1.2 -- 1,2 stud : environ 3 pixels vus de K3 (≈ 280 studs)
	for _, side in { { 0, -d / 2, w, t }, { w / 2, 0, t, d }, { 0, d / 2, w, t }, { -w / 2, 0, t, d } } do
		local part = Props.Part(
			model,
			"Side",
			Vector3.new(side[3], 0.25, side[4]),
			at * CFrame.new(side[1], 0.2, side[2]),
			COLORS.Glacier,
			Enum.Material.Neon
		)
		part.Transparency = 1
		table.insert(sides, part)
	end
	local ghost = Props.Part(
		model,
		"Ghost",
		Vector3.new(w - 1, ghostHeight, d - 1),
		at * CFrame.new(0, ghostHeight / 2, 0),
		COLORS.Glacier,
		Enum.Material.SmoothPlastic
	)
	ghost.Transparency = 1
	ghost.CastShadow = false
	model.Parent = parent
	return { sides = sides, ghost = ghost }
end

return table.freeze(Props)
