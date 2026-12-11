--!strict
-- finish_rarity_chests_studio.luau : GÉNÉRÉ par tools/blender/model_rarity_chests.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Les 7 coffres par rareté (peau du coffre acheté, DEC-160 point 6), même contrat que finish_chests_studio.luau.
-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :
--   0. créer le dossier ReplicatedStorage.MET_Assets.RarityChests s'il n'existe pas ;
--   1. envoi Open Cloud (un envoi par FBX), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :
--      FinishImport { name = "MET_ChestRarity_Common_A", folder = "RarityChests", x = 4.95, y = 4, z = 3.58, parts = 7 }
--      FinishImport { name = "MET_ChestRarity_Rare_A", folder = "RarityChests", x = 5.2, y = 4.23, z = 3.67, parts = 6 }
--      FinishImport { name = "MET_ChestRarity_Epic_A", folder = "RarityChests", x = 5.74, y = 4.65, z = 4.08, parts = 6 }
--      FinishImport { name = "MET_ChestRarity_Legendary_A", folder = "RarityChests", x = 6.16, y = 5.27, z = 4.25, parts = 6 }
--      FinishImport { name = "MET_ChestRarity_Mythic_A", folder = "RarityChests", x = 7.27, y = 5.74, z = 5.17, parts = 7 }
--      FinishImport { name = "MET_ChestRarity_Divine_A", folder = "RarityChests", x = 8.43, y = 6.39, z = 4.54, parts = 6 }
--      FinishImport { name = "MET_ChestRarity_Limited_A", folder = "RarityChests", x = 6.84, y = 6.08, z = 4.75, parts = 8 }
--   2. sélectionner les Models rangés dans ReplicatedStorage.MET_Assets.RarityChests et coller ce fichier dans la
--      barre de commande.
-- Pour chaque coffre : MeshParts ancrées, sans collision ; couleur, matière et Reflectance des clés du lot (EXTRA,
-- absentes de la copie Studio d'ApplyPalette) ; SurfaceAppearance (images DÉJÀ envoyées) sur WoodLight ; pièces
-- renommées ; PrimaryPart `Base` (pivot inchangé : au sol, au centre, façade vers -Z) ; Attachment `Hinge` sous
-- `Base` (charnière, axe X, angle positif = ouverture) ; Model `Lid` (pivot sur la charnière) ; `Glow` en Neon
-- éteint + PointLight `LidLight` (Brightness 0, MET_OpenBrightness et Range par rareté) ; attribut MET_ColorCycle
-- sur Prism (Divine) et Violet (Limited) ; Part invisible `Markers` (LidHinge, GlowCenter, BeamOrigin) ; dossier
-- `Colliders`. Le Model prend le nom de sa rareté (Common … Limited), comme ArenaScene.Chest le cherche ;
-- nom d'origine dans `MET_AssetName`. Ne refait rien sur un coffre déjà fini. Annulable (Ctrl+Z).
-- Statut : généré, NON exécuté.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local RENAME_TO_RARITY = true
local GLOW_REST = Color3.fromHex("16171D")
local LID_OPEN_DEG = 105

local MAPS: { [string]: { string } } = {
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood, 1 image = 1.0 m
}
type Extra = { color: string, material: Enum.Material, reflectance: number }
local EXTRA: { [string]: Extra } = {
	WoodGreen = { color = "5E9447", material = Enum.Material.Wood, reflectance = 0 },
	IronBlue = { color = "3E6FB8", material = Enum.Material.Metal, reflectance = 0 },
	IronViolet = { color = "8C4FCB", material = Enum.Material.Metal, reflectance = 0 },
	Gilt = { color = "E9B949", material = Enum.Material.Metal, reflectance = 0.1 },
	GiltDeep = { color = "B8862C", material = Enum.Material.Metal, reflectance = 0 },
	Ruby = { color = "9B1426", material = Enum.Material.Glass, reflectance = 0.15 },
	RubyLight = { color = "D8343E", material = Enum.Material.Metal, reflectance = 0 },
	RubyGlow = { color = "FF4A3A", material = Enum.Material.Neon, reflectance = 0 },
	Nacre = { color = "EEE6F3", material = Enum.Material.Glass, reflectance = 0.25 },
	Prism = { color = "D9C8F5", material = Enum.Material.Neon, reflectance = 0 },
	ObsidianDark = { color = "1B1724", material = Enum.Material.Glass, reflectance = 0.25 },
	IronNight = { color = "2E2B3B", material = Enum.Material.Metal, reflectance = 0 },
	Violet = { color = "9A5CFF", material = Enum.Material.Neon, reflectance = 0 },
	Amethyst = { color = "A77BFF", material = Enum.Material.Neon, reflectance = 0 },
}
local CYCLE: { [string]: string } = {
	Prism = "Divine",
	Violet = "Limited",
}

type Box = { name: string, cf: CFrame, size: Vector3 }
type Spec = { rarity: string, baseKey: string, lidKey: string, bright: number, range: number, hinge: CFrame, markers: { [string]: CFrame }, colliders: { Box } }
local SPECS: { [string]: Spec } = {
	MET_ChestRarity_Common_A = {
		rarity = "Common",
		baseKey = "WoodGreen",
		lidKey = "WoodGreen",
		bright = 1.0,
		range = 8,
		hinge = CFrame.new(-0.015, 2.37, 1.69),
		markers = {
			LidHinge = CFrame.new(-0.015, 2.37, 1.69),
			GlowCenter = CFrame.new(-0.015, 2.08, 0.03),
			BeamOrigin = CFrame.lookAt(Vector3.new(-0.015, 2.65, 0.03), Vector3.new(-0.015, 3.65, 0.03)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(-0.015, 1.9986, 0.03, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.900, 3.997, 3.300) },
		},
	},
	MET_ChestRarity_Rare_A = {
		rarity = "Rare",
		baseKey = "WoodLight",
		lidKey = "WoodLight",
		bright = 1.5,
		range = 9,
		hinge = CFrame.new(0, 2.49, 1.7159),
		markers = {
			LidHinge = CFrame.new(0, 2.49, 1.7159),
			GlowCenter = CFrame.new(0, 2.2, 0.0059),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 2.77, 0.0059), Vector3.new(0, 3.77, 0.0059)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.1072, 0.0059, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 4.214, 3.500) },
		},
	},
	MET_ChestRarity_Epic_A = {
		rarity = "Epic",
		baseKey = "WoodLight",
		lidKey = "WoodLight",
		bright = 2.0,
		range = 10,
		hinge = CFrame.new(0, 2.77, 1.88),
		markers = {
			LidHinge = CFrame.new(0, 2.77, 1.88),
			GlowCenter = CFrame.new(0, 2.48, 0.07),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 3.05, 0.07), Vector3.new(0, 4.05, 0.07)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.3128, 0.07, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 4.626, 4.000) },
		},
	},
	MET_ChestRarity_Legendary_A = {
		rarity = "Legendary",
		baseKey = "GiltDeep",
		lidKey = "GiltDeep",
		bright = 2.5,
		range = 12,
		hinge = CFrame.new(0, 2.92, 1.905),
		markers = {
			LidHinge = CFrame.new(0, 2.92, 1.905),
			GlowCenter = CFrame.new(0, 2.63, 0.045),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 3.2, 0.045), Vector3.new(0, 4.2, 0.045)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.4214, 0.045, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 4.843, 4.200) },
		},
	},
	MET_ChestRarity_Mythic_A = {
		rarity = "Mythic",
		baseKey = "Ruby",
		lidKey = "Ruby",
		bright = 3.0,
		range = 13,
		hinge = CFrame.new(0, 3.02, 1.91),
		markers = {
			LidHinge = CFrame.new(0, 3.02, 1.91),
			GlowCenter = CFrame.new(0, 2.73, 0),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 3.3, 0), Vector3.new(0, 4.3, 0)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.4959, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.500, 4.992, 4.400) },
		},
	},
	MET_ChestRarity_Divine_A = {
		rarity = "Divine",
		baseKey = "Nacre",
		lidKey = "Nacre",
		bright = 4.0,
		range = 16,
		hinge = CFrame.new(0, 3.12, 2.0096),
		markers = {
			LidHinge = CFrame.new(0, 3.12, 2.0096),
			GlowCenter = CFrame.new(0, 2.83, 0.0496),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 3.4, 0.0496), Vector3.new(0, 4.4, 0.0496)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.541, 0.0496, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 5.082, 4.600) },
		},
	},
	MET_ChestRarity_Limited_A = {
		rarity = "Limited",
		baseKey = "ObsidianDark",
		lidKey = "ObsidianDark",
		bright = 4.0,
		range = 16,
		hinge = CFrame.new(0, 3.12, 2.1146),
		markers = {
			LidHinge = CFrame.new(0, 3.12, 2.1146),
			GlowCenter = CFrame.new(0, 2.83, 0.1046),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 3.4, 0.1046), Vector3.new(0, 4.4, 0.1046)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.5647, 0.1046, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 5.129, 4.700) },
		},
	},
}

local function invisiblePart(name: string, cf: CFrame, size: Vector3, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	return p
end

local recording = ChangeHistoryService:TryBeginRecording("MET : finition des coffres de rareté")
local done = 0
for _, root in Selection:Get() do
	if not root:IsA("Model") then
		warn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local stored = model:GetAttribute("MET_AssetName")
	local assetName = if typeof(stored) == "string" then stored else model.Name
	local spec = SPECS[assetName]
	if spec == nil then
		warn(`[MET] Ignoré (coffre inconnu) : {model:GetFullName()}`)
		continue
	end
	if model:FindFirstChild("Markers") then
		warn(`[MET] Déjà fini, rien refait : {model:GetFullName()}`)
		continue
	end
	local pivot = model:GetPivot()
	local meshes: { MeshPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(meshes, d)
		end
	end
	local base: MeshPart? = nil
	local lidMain: MeshPart? = nil
	local glow: MeshPart? = nil
	local lidParts: { MeshPart } = {}
	local maps = 0
	for _, part in meshes do
		local group, key = string.match(part.Name, "_(%a+)_(%a+)$")
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		if group == nil or key == nil then
			warn(`[MET] Pièce sans groupe ni clé : {part:GetFullName()}`)
			continue
		end
		part:SetAttribute("MET_Group", group)
		part:SetAttribute("MET_Key", key)
		local extra = EXTRA[key]
		if extra then
			part.Color = Color3.fromHex(extra.color)
			part.Material = extra.material
			part.Reflectance = extra.reflectance
			if extra.material == Enum.Material.Neon then
				part.CastShadow = false
			end
		end
		local cycle = CYCLE[key]
		if cycle then
			part:SetAttribute("MET_ColorCycle", cycle)
		end
		local ids = MAPS[key]
		if ids and not part:FindFirstChildOfClass("SurfaceAppearance") then
			local ok, err = pcall(function()
				local sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = ids[1]
				sa.NormalMap = ids[2]
				sa.RoughnessMap = ids[3]
				sa.Parent = part
			end)
			if ok then
				maps += 1
			else
				warn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)
			end
		end
		if group == "Glow" then
			part.Name = "Glow"
			part.Material = Enum.Material.Neon
			part.Color = GLOW_REST
			part.CastShadow = false
			glow = part
		elseif group == "Base" and key == spec.baseKey then
			part.Name = "Base"
			base = part
		elseif group == "Lid" then
			part.Name = "Lid" .. key
			table.insert(lidParts, part)
			if key == spec.lidKey then
				lidMain = part
			end
		else
			part.Name = group .. key
		end
	end
	if base == nil or lidMain == nil or glow == nil then
		warn(`[MET] {assetName} : Base, couvercle ou Glow introuvable, coffre non fini`)
		continue
	end
	local basePart = base :: MeshPart
	local lidPart = lidMain :: MeshPart
	local glowPart = glow :: MeshPart
	model.PrimaryPart = basePart
	basePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)
	local hingeWorld = pivot * spec.hinge
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Parent = basePart
	hinge.WorldCFrame = hingeWorld
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	for _, p in lidParts do
		p.Parent = lid
	end
	lid.PrimaryPart = lidPart
	lidPart.PivotOffset = lidPart.CFrame:ToObjectSpace(hingeWorld)
	lid.Parent = model
	local light = Instance.new("PointLight")
	light.Name = "LidLight"
	light.Brightness = 0
	light.Range = spec.range
	light.Shadows = false
	light:SetAttribute("MET_OpenBrightness", spec.bright)
	light.Parent = glowPart
	local folder = Instance.new("Folder")
	folder.Name = "Colliders"
	for _, b in spec.colliders do
		invisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder
	end
	folder.Parent = model
	local host = invisiblePart("Markers", pivot, Vector3.new(0.2, 0.2, 0.2), false)
	local nMarkers = 0
	for nm, cf in spec.markers do
		local att = Instance.new("Attachment")
		att.Name = nm
		att.CFrame = cf
		att.Parent = host
		nMarkers += 1
	end
	host.Parent = model
	model:SetAttribute("ChestRarity", spec.rarity)
	model:SetAttribute("MET_AssetName", assetName)
	model:SetAttribute("LidOpenDeg", LID_OPEN_DEG)
	if RENAME_TO_RARITY then
		local parent = model.Parent
		if parent and parent:FindFirstChild(spec.rarity) == nil then
			model.Name = spec.rarity
		else
			warn(`[MET] {assetName} : un « {spec.rarity} » existe déjà dans {if parent then parent:GetFullName() else "?"}, nom gardé`)
		end
	end
	done += 1
	print(`[MET] {assetName} -> {model.Name} : {#meshes} MeshParts, {maps} SurfaceAppearance, couvercle {#lidParts} pièce(s), {#spec.colliders} Part(s) de collision, {nMarkers} repères`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Coffres de rareté : {done} modèle(s) finis`)
