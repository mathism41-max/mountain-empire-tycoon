--!strict
-- finish_chests_studio.luau : GÉNÉRÉ par tools/blender/model_chests.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Les 4 coffres de la boutique v2 (ouverture dans le monde, docs/ui/OUVERTURE_COFFRE.md §2 et §12).
-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :
--   0. créer le dossier ReplicatedStorage.MET_Assets.Chests s'il n'existe pas ;
--   1. envoi Open Cloud (un envoi par FBX), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :
--      FinishImport { name = "MET_Chest_Pine_A", folder = "Chests", x = 3.52, y = 3.02, z = 2.65, parts = 4 }
--      FinishImport { name = "MET_Chest_Alpine_A", folder = "Chests", x = 4.56, y = 3.36, z = 2.86, parts = 6 }
--      FinishImport { name = "MET_Chest_Summit_A", folder = "Chests", x = 4.9, y = 3.8, z = 3.5, parts = 6 }
--      FinishImport { name = "MET_Chest_Glow_A", folder = "Chests", x = 5.06, y = 4.01, z = 3.47, parts = 6 }
--   2. sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets.Chests et coller ce fichier dans la
--      barre de commande.
-- Pour chaque coffre : MeshParts ancrées, sans collision ; couleurs hors palette (EXTRA) ; SurfaceAppearance (images
-- DÉJÀ envoyées) sur le bois et la pierre ; pièces renommées pour le code ; PrimaryPart `Base` (pivot du modèle
-- inchangé : au sol, au centre, face avant vers -Z) ; Attachment `Hinge` sous `Base` (charnière, axe X, angle
-- positif = ouverture) ; Model `Lid` dont le pivot est sur la charnière ; `Glow` en Neon éteint (couleur posée
-- par ChestOpening) avec une PointLight `LidLight` à 0 ; Part invisible `Markers` (LidHinge, GlowCenter,
-- BeamOrigin) ; dossier `Colliders` ; attributs. Enfin le Model prend le nom de son genre (Pine, Alpine, Summit,
-- Glow), comme l'attend ChestOpening (MET_Assets.Chests.<genre>) ; son nom d'origine reste dans `MET_AssetName`.
-- Ne refait rien sur un coffre déjà fini (Markers présent). Annulable (Ctrl+Z). Statut : généré, NON exécuté.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local RENAME_TO_KIND = true -- false : garder MET_Chest_<Genre>_A (ChestOpening ne le trouverait pas)
local GLOW_REST = Color3.fromHex("16171D") -- Neon éteint : lit et fente sombres au repos
local LID_OPEN_DEG = 105

-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall, 1 image = 2.33 m
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood, 1 image = 1.0 m
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02, 1 image = 1.5 m
}
-- Clés absentes de la copie Studio d'ApplyPalette (mêmes valeurs que le kit des récompenses, Art Bible §46)
local EXTRA: { [string]: { color: string, material: Enum.Material } } = {
	Silver = { color = "D5DBE3", material = Enum.Material.Metal },
	NightWood = { color = "1E2A4A", material = Enum.Material.Wood },
	Crystal = { color = "BFE9FF", material = Enum.Material.Ice },
	Aurora = { color = "59E8B5", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3 }
type Spec = { kind: string, baseKey: string, lidKey: string, hinge: CFrame, markers: { [string]: CFrame }, colliders: { Box } }
local SPECS: { [string]: Spec } = {
	MET_Chest_Pine_A = {
		kind = "Pine",
		baseKey = "WoodLight",
		lidKey = "WoodLight",
		hinge = CFrame.new(0, 2.49, 1.235),
		markers = {
			LidHinge = CFrame.new(0, 2.49, 1.235),
			GlowCenter = CFrame.new(0, 2.2, 0.025),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 2.77, 0.025), Vector3.new(0, 3.77, 0.025)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.51, 0.025, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 3.020, 2.500) },
		},
	},
	MET_Chest_Alpine_A = {
		kind = "Alpine",
		baseKey = "WoodDark",
		lidKey = "WoodDark",
		hinge = CFrame.new(0, 2.37, 1.34),
		markers = {
			LidHinge = CFrame.new(0, 2.37, 1.34),
			GlowCenter = CFrame.new(0, 2.08, 0.03),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 2.65, 0.03), Vector3.new(0, 3.65, 0.03)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.6473, 0.03, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.300, 3.295, 2.700) },
		},
	},
	MET_Chest_Summit_A = {
		kind = "Summit",
		baseKey = "WoodDark",
		lidKey = "WoodDark",
		hinge = CFrame.new(0, 2.52, 1.41),
		markers = {
			LidHinge = CFrame.new(0, 2.52, 1.41),
			GlowCenter = CFrame.new(0, 2.23, 0),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 2.8, 0), Vector3.new(0, 3.8, 0)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.8376, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.900, 3.675, 3.500) },
		},
	},
	MET_Chest_Glow_A = {
		kind = "Glow",
		baseKey = "NightWood",
		lidKey = "Crystal",
		hinge = CFrame.new(0, 2.52, 1.485),
		markers = {
			LidHinge = CFrame.new(0, 2.52, 1.485),
			GlowCenter = CFrame.new(0, 2.23, 0),
			BeamOrigin = CFrame.lookAt(Vector3.new(0, 2.8, 0), Vector3.new(0, 3.8, 0)),
		},
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.005, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.300, 4.010, 3.800) },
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition des coffres")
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
		end
		if key == "Light" or key == "Aurora" then
			part.CastShadow = false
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
		-- noms pour le code : Base, Glow, Lid<Clé>, <Groupe><Clé> (aucune autre pièce ne s'appelle Lid ou Hinge)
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
	-- PrimaryPart Base, sans déplacer le pivot du modèle (au sol, au centre, LookVector = face avant)
	model.PrimaryPart = basePart
	basePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)
	local hingeWorld = pivot * spec.hinge
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Parent = basePart
	hinge.WorldCFrame = hingeWorld
	-- Couvercle : Model `Lid`, pivot sur la charnière (PrimaryPart = pièce principale du couvercle)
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
	light.Range = 12
	light.Shadows = false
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
	model:SetAttribute("ChestKind", spec.kind)
	model:SetAttribute("MET_AssetName", assetName)
	model:SetAttribute("LidOpenDeg", LID_OPEN_DEG)
	if RENAME_TO_KIND then
		local parent = model.Parent
		if parent and parent:FindFirstChild(spec.kind) == nil then
			model.Name = spec.kind
		else
			warn(`[MET] {assetName} : un « {spec.kind} » existe déjà dans {if parent then parent:GetFullName() else "?"}, nom gardé`)
		end
	end
	done += 1
	print(`[MET] {assetName} -> {model.Name} : {#meshes} MeshParts, {maps} SurfaceAppearance, couvercle {#lidParts} pièce(s), {#spec.colliders} Part(s) de collision, {nMarkers} repères`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Coffres de la boutique v2 : {done} modèle(s) finis`)
