--!strict
-- finish_v1_treehouse_studio.luau : GÉNÉRÉ par tools/blender/model_v1_treehouse.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- cabane dans les arbres
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Treehouse_1", folder = "Treehouse", x = 24, y = 46, z = 24, parts = 17 }
--   FinishImport { name = "MET_Treehouse_2", folder = "Treehouse", x = 24, y = 46, z = 24, parts = 16 }
-- puis sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets et coller ce fichier dans la barre
-- de commande. Pour chaque Model : 1. aucune MeshPart ne collisionne (collisions = Parts simples), ancrage ;
-- 2. repère `_Anchor` invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées, aucun nouvel envoi) sur `_WoodDark`,
-- `_WoodLight`, `_Stone` ; 4. couleurs hors palette (table EXTRA) ; 5. dossier `Colliders` ; 6. Part invisible `Markers`
-- au pivot avec les Attachments nommés pour le code ; 7. état par défaut (groupes cachés, vitres éteintes), attributs.
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)
local MAPS: { [string]: { string } } = {
	WoodDark = { "rbxassetid://117065670730789", "rbxassetid://112264497717864", "rbxassetid://74853260293236" }, -- wood_plank_wall, 1 image = 2.33 m
	WoodLight = { "rbxassetid://74725062607424", "rbxassetid://137362725913208", "rbxassetid://76947827820908" }, -- rough_wood, 1 image = 1.0 m
	Stone = { "rbxassetid://130650596302026", "rbxassetid://133584089845373", "rbxassetid://82038028687924" }, -- rustic_stone_wall_02, 1 image = 1.5 m
}
-- Clés absentes de la copie Studio d'ApplyPalette (ajoutées à met_kit.PALETTE pour le village)
local EXTRA: { [string]: { color: string, material: Enum.Material } } = {
	Cream = { color = "E6DCC3", material = Enum.Material.SmoothPlastic },
	Ice = { color = "B4D7EC", material = Enum.Material.Ice },
	Rope = { color = "9C8560", material = Enum.Material.Fabric },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Treehouse_1 = {
		colliders = {
			{ name = "Trunk_1", cf = CFrame.new(-8.4, 12.5, 8.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 25.000, 1.200) },
			{ name = "Trunk_2", cf = CFrame.new(8.4, 12.5, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 25.000, 1.200) },
			{ name = "Trunk_3", cf = CFrame.new(-8.4, 12.5, -3.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 25.000, 1.200) },
			{ name = "Stilt", cf = CFrame.new(8.6, 5.275, -3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 10.550, 0.900) },
			{ name = "Deck", cf = CFrame.new(0, 10.65, 2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 0.700, 14.600) },
			{ name = "Rail_B", cf = CFrame.new(0, 12.8, 9.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.100, 3.600, 0.500) },
			{ name = "Rail_L", cf = CFrame.new(-9.8, 12.8, 2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.600, 14.700) },
			{ name = "Rail_R", cf = CFrame.new(9.8, 12.8, 2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.600, 14.700) },
			{ name = "Rail_F1", cf = CFrame.new(-2.3, 12.8, -4.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.500, 3.600, 0.500) },
			{ name = "Rail_F2", cf = CFrame.new(8.9, 12.8, -4.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.300, 3.600, 0.500) },
			{ name = "LadderTruss", cf = CFrame.new(6.6, 6, -5.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 12.000, 2.000), truss = true },
		},
		markers = {
			Lights_1 = CFrame.new(-6.8, 16.35, -3.4),
			LadderBottom = CFrame.lookAt(Vector3.new(6.6, 0, -6.2), Vector3.new(6.6, 0, -5.2)),
			LadderTop = CFrame.lookAt(Vector3.new(6.6, 11, -3.6), Vector3.new(6.6, 11, -4.6)),
			Platform = CFrame.lookAt(Vector3.new(-1, 11, -2.4), Vector3.new(-1, 11, -3.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Treehouse_2 = {
		colliders = {
			{ name = "WallF_1", cf = CFrame.new(-5.35, 14.75, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 7.500, 0.450) },
			{ name = "WallF_2", cf = CFrame.new(-3.6, 12.5, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 3.000, 0.450) },
			{ name = "WallF_3", cf = CFrame.new(-3.6, 17.45, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 2.100, 0.450) },
			{ name = "WallF_4", cf = CFrame.new(-1.8, 14.75, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 7.500, 0.450) },
			{ name = "WallF_5", cf = CFrame.new(0.4, 18.2, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 0.600, 0.450) },
			{ name = "WallF_6", cf = CFrame.new(2.95, 14.75, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.100, 7.500, 0.450) },
			{ name = "WallB_1", cf = CFrame.new(-1, 14.75, 7.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.000, 7.500, 0.450) },
			{ name = "WallL_7", cf = CFrame.new(-5.775, 14.75, 3.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 7.500, 7.100) },
			{ name = "WallR_8", cf = CFrame.new(3.775, 14.75, 6.025, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 7.500, 2.050) },
			{ name = "WallR_9", cf = CFrame.new(3.775, 12.6, 3.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 3.200, 2.400) },
			{ name = "WallR_10", cf = CFrame.new(3.775, 17.35, 3.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 2.300, 2.400) },
			{ name = "WallR_11", cf = CFrame.new(3.775, 14.75, 1.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 7.500, 2.650) },
			{ name = "Stove", cf = CFrame.new(-4.7, 12.3, 6.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 2.600, 1.600) },
			{ name = "Chest", cf = CFrame.new(1.4, 12.05, 6.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 2.100, 1.800) },
			{ name = "Table", cf = CFrame.new(-3.3, 12.3, 3.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 2.600, 1.800) },
			{ name = "Firewood", cf = CFrame.new(-7.3, 12, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 2.000, 4.500) },
			{ name = "Barrel", cf = CFrame.new(-7.8, 12.1, -2.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 2.200, 1.600) },
			{ name = "Roof", cf = CFrame.new(-1, 20.1978, 3.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.800, 3.395, 9.800) },
		},
		markers = {
			Lights_2 = CFrame.new(2.9, 15.725, -1.55),
			Lights_3 = CFrame.new(-1.8, 16.25, 4.1),
			Smoke_1 = CFrame.new(-4.7, 25.3, 6.2),
			Chest = CFrame.lookAt(Vector3.new(1.4, 12.3, 5.05), Vector3.new(1.4, 12.3, 4.05)),
			Cocoa = CFrame.lookAt(Vector3.new(-3.7, 14.2, 3.2), Vector3.new(-3.7, 14.2, 2.2)),
			Spawn = CFrame.lookAt(Vector3.new(0.4, 11, -2.6), Vector3.new(0.4, 11, -3.6)),
			Door = CFrame.lookAt(Vector3.new(0.4, 11, -1.1), Vector3.new(0.4, 11, -2.1)),
			InsideZone = CFrame.new(-1, 14.75, 3.7),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
			InsideSize = Vector3.new(8.90, 7.30, 6.90),
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition cabane dans les arbres")
local done = 0
for _, root in Selection:Get() do
	local spec = SPECS[root.Name]
	if not (root:IsA("Model") and spec) then
		warn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local pivot = model:GetPivot()
	local maps, hiddenCount, glassCount = 0, 0, 0
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			local key = string.match(part.Name, "_(%a+)$") or ""
			part.Anchored = true
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			if key == "Anchor" then
				part.Transparency = 1
				part.CastShadow = false
			elseif key == "Glass" or key == "Light" then
				part.CastShadow = false
			end
			local extra = EXTRA[key]
			if extra then
				part.Color = Color3.fromHex(extra.color)
				part.Material = extra.material
			end
			local tr = spec.transp[key]
			if tr then
				part.Transparency = tr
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
			-- état par défaut : groupes cachés (volets ouverts, etc.), vitres éteintes (lueur #FFB65C rangée en attribut)
			for _, g in spec.hidden do
				if string.find(part.Name, "_" .. g .. "_", 1, true) then
					part.Transparency = 1
					part.CastShadow = false
					hiddenCount += 1
				end
			end
			if spec.sleepGlass and key == "Glass" then
				part:SetAttribute("GlowColor", Color3.fromHex("FFB65C"))
				part.Color = Color3.fromHex("2B3A4F")
				part.Material = Enum.Material.Glass
				glassCount += 1
			end
		end
	end
	if not model:FindFirstChild("Colliders") then
		local folder = Instance.new("Folder")
		folder.Name = "Colliders"
		for _, b in spec.colliders do
			local p: BasePart = if b.truss then Instance.new("TrussPart") else Instance.new("Part")
			p.Name = b.name
			p.Anchored = true
			p.CanCollide = true
			p.CanQuery = true
			p.CanTouch = false
			p.CastShadow = false
			p.Transparency = 1
			p.Size = b.size
			p.CFrame = pivot * b.cf
			p.Parent = folder
		end
		folder.Parent = model
	end
	if not model:FindFirstChild("Markers") then
		local host = Instance.new("Part")
		host.Name = "Markers"
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.CastShadow = false
		host.Transparency = 1
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.CFrame = pivot
		for nm, cf in spec.markers do
			local att = Instance.new("Attachment")
			att.Name = nm
			att.CFrame = cf
			att.Parent = host
		end
		host.Parent = model
	end
	for k, v in spec.attrs do
		model:SetAttribute(k, v)
	end
	done += 1
	local nMarkers = 0
	for _ in spec.markers do
		nMarkers += 1
	end
	print(`[MET] {model.Name} : {maps} SurfaceAppearance, {#spec.colliders} Parts de collision, {nMarkers} repères, {hiddenCount} pièces cachées, {glassCount} vitres éteintes`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] cabane dans les arbres : {done} modèle(s) finis`)
