--!strict
-- finish_village_rescue_levels_studio.luau : GÉNÉRÉ par tools/blender/model_village_rescue_levels.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- poste de secours niveaux 2 et 3
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Rescue_2", folder = "Village", x = 28, y = 22, z = 22, parts = 20 }
--   FinishImport { name = "MET_Village_Rescue_3", folder = "Village", x = 32, y = 30, z = 24, parts = 20 }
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
	PaintBlue = { color = "2F6FD6", material = Enum.Material.Wood },
	Water = { color = "3E8DAE", material = Enum.Material.Glass },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Village_Rescue_2 = {
		colliders = {
			{ name = "ShedPostF", cf = CFrame.new(13.6, 2.55, -1.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 5.100, 0.600) },
			{ name = "ShedPostB", cf = CFrame.new(13.6, 2.55, 8.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 5.100, 0.600) },
			{ name = "Bench", cf = CFrame.new(-9.15, 0.875, -4.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 1.750, 0.900) },
			{ name = "Sled", cf = CFrame.new(12.45, 0.65, 3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.300, 1.300, 7.000) },
			{ name = "Body", cf = CFrame.new(-4, 5.5, 2.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.000, 11.000, 12.400) },
			{ name = "Garage", cf = CFrame.new(7, 3.5, 3.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 7.000, 11.400) },
			{ name = "Step", cf = CFrame.new(-4, 0.25, -4.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 0.500, 1.800) },
		},
		markers = {
			Lights_CrossRoof = CFrame.new(0.4313, 16.9282, 3.4),
			Lights_Cross = CFrame.lookAt(Vector3.new(-4, 13.5, -4.9), Vector3.new(-4, 13.5, -5.9)),
			Lights_1 = CFrame.new(-7.06, 4.8, -4.45),
			Sign = CFrame.lookAt(Vector3.new(-4, 7.98, -5.3), Vector3.new(-4, 7.98, -6.3)),
			Smoke_1 = CFrame.new(-8, 19.4, 6),
			Lights_2 = CFrame.new(7, 6.05, -2.85),
			Garage_1 = CFrame.lookAt(Vector3.new(7, 0, -5.4), Vector3.new(7, 0, -6.4)),
			Sled = CFrame.lookAt(Vector3.new(12.45, 0, 3.6), Vector3.new(12.45, 0, 2.6)),
			Door = CFrame.lookAt(Vector3.new(-4, 0, -6.2), Vector3.new(-4, 0, -7.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CrossLit = false,
			RescueLevel = 2,
		},
	},
	MET_Village_Rescue_3 = {
		colliders = {
			{ name = "ShedPostF", cf = CFrame.new(-15.15, 2.75, -2.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 5.500, 0.600) },
			{ name = "ShedPostB", cf = CFrame.new(-15.15, 2.75, 3.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 5.500, 0.600) },
			{ name = "Kennel", cf = CFrame.new(-14.2, 1.3, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.600, 2.600) },
			{ name = "Bench", cf = CFrame.new(-10.9, 0.875, -4.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 1.750, 0.900) },
			{ name = "Sled", cf = CFrame.new(-14.5, 0.65, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.300, 1.300, 7.000) },
			{ name = "Tower", cf = CFrame.new(-10.7, 9.5, 7.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 19.000, 5.200) },
			{ name = "Body", cf = CFrame.new(-5, 6, 3.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 12.000, 13.400) },
			{ name = "Garage", cf = CFrame.new(8.5, 3.6, 3.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.000, 7.200, 12.400) },
			{ name = "Step", cf = CFrame.new(-5, 0.25, -4.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 0.500, 1.800) },
		},
		markers = {
			Lights_CrossRoof = CFrame.new(-0.0887, 18.3345, 3.9),
			Lights_Cross = CFrame.lookAt(Vector3.new(-5, 14.8, -4.9), Vector3.new(-5, 14.8, -5.9)),
			Lights_1 = CFrame.new(-8.25, 4.8, -4.45),
			Sign = CFrame.lookAt(Vector3.new(-5, 7.98, -5.3), Vector3.new(-5, 7.98, -6.3)),
			Smoke_1 = CFrame.new(-1, 21, 7.5),
			Lights_2 = CFrame.new(5.85, 6.05, -2.85),
			Garage_1 = CFrame.lookAt(Vector3.new(5.85, 0, -5.4), Vector3.new(5.85, 0, -6.4)),
			Lights_3 = CFrame.new(11.15, 6.05, -2.85),
			Garage_2 = CFrame.lookAt(Vector3.new(11.15, 0, -5.4), Vector3.new(11.15, 0, -6.4)),
			Kennel = CFrame.lookAt(Vector3.new(-14.2, 0, 6), Vector3.new(-14.2, 0, 5)),
			Sled = CFrame.lookAt(Vector3.new(-14.5, 0, 0.5), Vector3.new(-14.5, 0, -0.5)),
			Lights_Tower = CFrame.new(-10.7, 21, 7.7),
			Windsock = CFrame.lookAt(Vector3.new(-10.7, 29.15, 7.7), Vector3.new(-9.7, 29.15, 7.7)),
			Door = CFrame.lookAt(Vector3.new(-5, 0, -6.2), Vector3.new(-5, 0, -7.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CrossLit = false,
			RescueLevel = 3,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition poste de secours niveaux 2 et 3")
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
print(`[MET] poste de secours niveaux 2 et 3 : {done} modèle(s) finis`)
