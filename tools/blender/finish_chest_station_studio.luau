--!strict
-- finish_chest_station_studio.luau : GÉNÉRÉ par tools/blender/model_chest_station.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Coffre de la station (un seul coffre pour toutes les raretés, demande du créateur du 17/12), même contrat que
-- finish_rarity_chests_studio.luau (Base, Hinge, Lid, Glow + LidLight, Markers, Colliders).
-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :
--   1. envoi Open Cloud (1 envoi), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :
--      FinishImport { name = "MET_ChestStation_A", folder = "RarityChests", x = 4.89, y = 4, z = 3.51, parts = 7 }
--   2. (retour arrière) renommer l'ancien ReplicatedStorage.MET_Assets.RarityChests.Common en « Common_Old » ;
--   3. sélectionner ReplicatedStorage.MET_Assets.RarityChests.MET_ChestStation_A et coller ce fichier dans la barre de commande.
-- MeshParts ancrées, sans collision ; couleur et matière des clés (EXTRA) ; SurfaceAppearance `rough_wood` (images
-- DÉJÀ envoyées) sur WoodLight ; attributs MET_Group / MET_Key ; PrimaryPart `Base` ; Attachment `Hinge` sous `Base` ;
-- Model `Lid` (pivot sur la charnière) ; `Glow` en Neon éteint + PointLight `LidLight` ; Part invisible `Markers` ;
-- dossier `Colliders`. Le Model prend le nom « Common » s'il est libre (sinon nom gardé + avertissement).
-- Ne refait rien sur un coffre déjà fini. Annulable (Ctrl+Z). Statut : généré, NON exécuté.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local ASSET_NAME = "MET_ChestStation_A"
local TARGET = "Common"
local RARITY = "Common"
local GLOW_REST = Color3.fromHex("16171D")
local LID_OPEN_DEG = 105
local BASE_KEY = "WoodLight"
local LID_KEY = "WoodLight"
local OPEN_BRIGHTNESS = 1.0
local LIGHT_RANGE = 8
local WOOD_MAPS = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" } -- rough_wood, 1 image = 1 m
-- Teinte chaude de la ColorMap (SurfaceAppearance.Color). Si la propriété est refusée, le bois reste en rough_wood
-- brut (plus pâle) : passer USE_WOOD_TEXTURE à false donne un bois brun uni (matière Wood, couleur EXTRA.WoodLight).
local WOOD_TINT = Color3.fromHex("E8A86A")
local USE_WOOD_TEXTURE = true

type Extra = { color: string, material: Enum.Material }
local EXTRA: { [string]: Extra } = {
	WoodLight = { color = "8A5A34", material = Enum.Material.Wood },
	Timber = { color = "4A3020", material = Enum.Material.Wood },
	Iron = { color = "2A2D33", material = Enum.Material.Metal },
	Brass = { color = "B08840", material = Enum.Material.Metal },
}
local HINGE = CFrame.new(-0.0073, 2.35, 1.6575)
local MARKERS: { [string]: CFrame } = {
	LidHinge = CFrame.new(-0.0073, 2.35, 1.6575),
	GlowCenter = CFrame.new(-0.0073, 2.06, 0.0375),
	BeamOrigin = CFrame.lookAt(Vector3.new(-0.0073, 2.63, 0.0375), Vector3.new(-0.0073, 3.63, 0.0375)),
}
type Box = { name: string, cf: CFrame, size: Vector3 }
local COLLIDERS: { Box } = {
	{ name = "Body", cf = CFrame.new(-0.0073, 1.9783, 0.0375, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.760, 3.957, 3.160) },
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition du coffre de la station")
local done = 0
for _, root in Selection:Get() do
	if not root:IsA("Model") then
		warn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local stored = model:GetAttribute("MET_AssetName")
	local assetName = if typeof(stored) == "string" then stored else model.Name
	if assetName ~= ASSET_NAME then
		warn(`[MET] Ignoré (pas le coffre de la station) : {model:GetFullName()}`)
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
			part.Reflectance = 0
		end
		if USE_WOOD_TEXTURE and key == "WoodLight" and not part:FindFirstChildOfClass("SurfaceAppearance") then
			local sa = Instance.new("SurfaceAppearance")
			local ok, err = pcall(function()
				sa.ColorMap = WOOD_MAPS[1]
				sa.NormalMap = WOOD_MAPS[2]
				sa.RoughnessMap = WOOD_MAPS[3]
			end)
			if ok then
				local tinted = pcall(function()
					(sa :: any).Color = WOOD_TINT
				end)
				if not tinted then
					warn("[MET] SurfaceAppearance.Color refusée : bois rough_wood non teinté (voir USE_WOOD_TEXTURE)")
				end
				sa.Parent = part
				maps += 1
			else
				sa:Destroy()
				warn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)
			end
		end
		if group == "Glow" then
			part.Name = "Glow"
			part.Material = Enum.Material.Neon
			part.Color = GLOW_REST
			part.CastShadow = false
			glow = part
		elseif group == "Base" and key == BASE_KEY then
			part.Name = "Base"
			base = part
		elseif group == "Lid" then
			part.Name = "Lid" .. key
			table.insert(lidParts, part)
			if key == LID_KEY then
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
	local hingeWorld = pivot * HINGE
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
	light.Range = LIGHT_RANGE
	light.Shadows = false
	light:SetAttribute("MET_OpenBrightness", OPEN_BRIGHTNESS)
	light.Parent = glowPart
	local folder = Instance.new("Folder")
	folder.Name = "Colliders"
	for _, b in COLLIDERS do
		invisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder
	end
	folder.Parent = model
	local host = invisiblePart("Markers", pivot, Vector3.new(0.2, 0.2, 0.2), false)
	local nMarkers = 0
	for nm, cf in MARKERS do
		local att = Instance.new("Attachment")
		att.Name = nm
		att.CFrame = cf
		att.Parent = host
		nMarkers += 1
	end
	host.Parent = model
	model:SetAttribute("ChestRarity", RARITY)
	model:SetAttribute("MET_AssetName", assetName)
	model:SetAttribute("LidOpenDeg", LID_OPEN_DEG)
	local parent = model.Parent
	if parent and parent:FindFirstChild(TARGET) == nil then
		model.Name = TARGET
	else
		warn(`[MET] {assetName} : un « {TARGET} » existe déjà dans {if parent then parent:GetFullName() else "?"}, nom gardé`)
	end
	done += 1
	print(`[MET] {assetName} -> {model.Name} : {#meshes} MeshParts, {maps} SurfaceAppearance, couvercle {#lidParts} pièce(s), {#COLLIDERS} Part(s) de collision, {nMarkers} repères`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Coffre de la station : {done} modèle(s) fini(s)`)
