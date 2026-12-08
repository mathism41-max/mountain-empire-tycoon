--!strict
-- finish_v1_school_l2_studio.luau : GÉNÉRÉ par tools/blender/model_v1_school_l2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- annexe de l'école niv. 2
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_School_Annex_1", folder = "School", x = 40, y = 17, z = 28, parts = 22 }
--   FinishImport { name = "MET_School_Annex_2", folder = "School", x = 40, y = 17, z = 28, parts = 18 }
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
	MET_School_Annex_1 = {
		colliders = {
			{ name = "Hedge_1", cf = CFrame.new(-14.1, 1.17, -12.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.800, 2.340, 1.800) },
			{ name = "Hedge_2", cf = CFrame.new(16, 1.17, -12.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 2.340, 1.800) },
			{ name = "Hedge_3", cf = CFrame.new(18.9, 1.17, -6.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 2.340, 10.200) },
			{ name = "Snowman", cf = CFrame.new(-16.6, 2.6, -10.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 5.200, 2.200) },
			{ name = "Blocks", cf = CFrame.new(-0.15, 1.55, -4.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.100, 3.100, 3.400) },
			{ name = "ArchL", cf = CFrame.new(-15.2, 0.6367, -6.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 1.273, 0.800) },
			{ name = "ArchR", cf = CFrame.new(-8.8, 0.6367, -6.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 1.273, 0.800) },
			{ name = "SignPosts", cf = CFrame.new(10.2, 2.75, -12.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 5.500, 0.600) },
			{ name = "LampPost_1", cf = CFrame.new(-8.4, 2.8, -12.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 5.600, 0.700) },
			{ name = "LampPost_2", cf = CFrame.new(7, 2.8, -12.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 5.600, 0.700) },
			{ name = "Slab", cf = CFrame.new(0, 0.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(40.000, 0.800, 28.000) },
			{ name = "MoundTop", cf = CFrame.new(-9.9, 2.3, 9.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.200, 1.000, 4.500) },
			{ name = "MoundSlope", cf = CFrame.new(-9.9, 1.3044, 0.0661, 1, 0, 0, 0, 0.9912, 0.1322, 0, -0.1322, 0.9912), size = Vector3.new(16.200, 1.000, 15.133) },
			{ name = "MoundBack", cf = CFrame.new(-9.9, 1.4556, 12.5875, 1, 0, 0, 0, 0.6887, -0.725, 0, 0.725, 0.6887), size = Vector3.new(16.200, 1.000, 2.759) },
			{ name = "MoundL", cf = CFrame.new(-18.2799, 1.4159, 9.75, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(3.124, 1.000, 4.500) },
			{ name = "MoundR", cf = CFrame.new(-1.5201, 1.4159, 9.75, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(3.124, 1.000, 4.500) },
			{ name = "Belt_1", cf = CFrame.new(-4.8, 1, -8.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.500, 1.700) },
			{ name = "KerbL_1", cf = CFrame.new(-6.62, 1.2, -8.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 0.900, 1.700) },
			{ name = "KerbR_1", cf = CFrame.new(-2.98, 1.2, -8.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 0.900, 1.700) },
			{ name = "Belt_2", cf = CFrame.new(-4.8, 2.0022, 0.033, 1, 0, 0, 0, 0.9912, 0.1322, 0, -0.1322, 0.9912), size = Vector3.new(3.200, 0.500, 15.133) },
			{ name = "KerbL_2", cf = CFrame.new(-6.62, 2.2022, 0.033, 1, 0, 0, 0, 0.9912, 0.1322, 0, -0.1322, 0.9912), size = Vector3.new(0.450, 0.900, 15.133) },
			{ name = "KerbR_2", cf = CFrame.new(-2.98, 2.2022, 0.033, 1, 0, 0, 0, 0.9912, 0.1322, 0, -0.1322, 0.9912), size = Vector3.new(0.450, 0.900, 15.133) },
			{ name = "Belt_3", cf = CFrame.new(-4.8, 3, 8.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.500, 2.100) },
			{ name = "KerbL_3", cf = CFrame.new(-6.62, 3.2, 8.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 0.900, 2.100) },
			{ name = "KerbR_3", cf = CFrame.new(-2.98, 3.2, 8.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 0.900, 2.100) },
			{ name = "HousingBottom", cf = CFrame.new(-4.8, 0.925, -10.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 1.850, 2.200) },
			{ name = "HousingTop", cf = CFrame.new(-4.8, 1.925, 10.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 3.850, 2.000) },
			{ name = "Console", cf = CFrame.new(-0.8, 1.81, -10.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 3.620, 0.800) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(10.2, 3.9, -13.1), Vector3.new(10.2, 3.9, -14.1)),
			Lights_1 = CFrame.new(-8.4, 5.975, -12.9),
			Lights_2 = CFrame.new(7, 5.975, -12.9),
			Belt_0 = CFrame.new(-4.8, 1.25, -9.2),
			Belt_1 = CFrame.new(-4.8, 1.25, -7.5),
			Belt_2 = CFrame.new(-4.8, 3.25, 7.5),
			Belt_3 = CFrame.new(-4.8, 3.25, 9.6),
			RideStart = CFrame.lookAt(Vector3.new(-4.8, 1.25, -8.6), Vector3.new(-4.8, 1.25, -7.6)),
			RideEnd = CFrame.lookAt(Vector3.new(-4.8, 3.25, 9.1), Vector3.new(-4.8, 3.25, 10.1)),
			Exit = CFrame.lookAt(Vector3.new(-8.8, 2.8, 10.2), Vector3.new(-9.8, 2.8, 10.2)),
			Queue_1 = CFrame.lookAt(Vector3.new(-4.8, 0.8, -13), Vector3.new(-4.8, 0.8, -12)),
			Queue_2 = CFrame.lookAt(Vector3.new(-4.8, 0.8, -14.2), Vector3.new(-4.8, 0.8, -13.2)),
			Lights_3 = CFrame.new(-4.8, 2.6, -10.3),
			Lights_4 = CFrame.new(-4.8, 4.6, 10.6),
			Kids_1 = CFrame.lookAt(Vector3.new(-12.5, 1.2, -4.5), Vector3.new(-12.5, 1.2, -5.5)),
			Kids_2 = CFrame.lookAt(Vector3.new(-11, 2.0667, 2), Vector3.new(-11, 2.0667, 1)),
			Kids_3 = CFrame.lookAt(Vector3.new(-14, 2.8, 9.5), Vector3.new(-14, 2.8, 8.5)),
			Kids_4 = CFrame.lookAt(Vector3.new(-11.6, 0.8, -10), Vector3.new(-11.6, 0.8, -11)),
			Instructor = CFrame.lookAt(Vector3.new(-7.6, 0.8, -9.4), Vector3.new(-8.6, 0.8, -9.4)),
			Entrance = CFrame.lookAt(Vector3.new(-1, 0.8, -13.2), Vector3.new(-1, 0.8, -12.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_School_Annex_2 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(9.8, 4.8, 6.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.900, 9.600, 12.300) },
			{ name = "Roof", cf = CFrame.new(9.8, 12.311, 6.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(18.800, 5.422, 14.200) },
			{ name = "Step", cf = CFrame.new(9.8, 0.8, -0.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.600, 1.400) },
			{ name = "Canopy", cf = CFrame.new(9.8, 9.875, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 2.150, 2.200) },
			{ name = "Bench", cf = CFrame.new(4.7, 1.85, -0.225, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 3.700, 1.350) },
			{ name = "SkiRack", cf = CFrame.new(15.2, 2.7, -0.825, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 5.400, 0.950) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(9.8, 10.2, -1.56), Vector3.new(9.8, 10.2, -2.56)),
			Lights_1 = CFrame.new(9.8, 10.65, -2.2),
			Lights_2 = CFrame.new(9.8, 8.25, -0.5),
			Lights_3 = CFrame.new(9.8, 5.5, 2.6),
			Picto = CFrame.lookAt(Vector3.new(9.8, 12.3, 0.22), Vector3.new(9.8, 12.3, -0.78)),
			Smoke_1 = CFrame.new(5.6, 14.3671, 9.1),
			Door = CFrame.lookAt(Vector3.new(9.8, 0.8, -2.4), Vector3.new(9.8, 0.8, -3.4)),
			Instructor_1 = CFrame.lookAt(Vector3.new(7.2, 0.8, -2.8), Vector3.new(7.2, 0.8, -3.8)),
			Instructor_2 = CFrame.lookAt(Vector3.new(15.2, 0.8, -2.6), Vector3.new(14.2, 0.8, -2.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition annexe de l'école niv. 2")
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
print(`[MET] annexe de l'école niv. 2 : {done} modèle(s) finis`)
