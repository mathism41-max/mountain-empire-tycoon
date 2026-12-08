--!strict
-- finish_v1_beginner_studio.luau : GÉNÉRÉ par tools/blender/model_v1_beginner.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- terrain des débutants et tapis
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_School_Ground_A", folder = "School", x = 100, y = 14, z = 150, parts = 14 }
--   FinishImport { name = "MET_School_Carpet_A", folder = "School", x = 11, y = 14, z = 134, parts = 9 }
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
}

type Box = { name: string, cf: CFrame, size: Vector3 }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_School_Ground_A = {
		colliders = {
			{ name = "Slope_1", cf = CFrame.new(0, 0.4716, -48.9601, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(99.000, 1.000, 18.058) },
			{ name = "Slope_2", cf = CFrame.new(0, 1.9116, -30.9601, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(95.544, 1.000, 18.058) },
			{ name = "BankL_2", cf = CFrame.new(-48.8159, 0.4609, -31, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(2.249, 1.000, 18.000) },
			{ name = "BankR_2", cf = CFrame.new(48.8159, 0.4609, -31, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(2.249, 1.000, 18.000) },
			{ name = "Slope_3", cf = CFrame.new(0, 3.3516, -12.9601, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(92.088, 1.000, 18.058) },
			{ name = "BankL_3", cf = CFrame.new(-47.9519, 1.1809, -13, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(4.499, 1.000, 18.000) },
			{ name = "BankR_3", cf = CFrame.new(47.9519, 1.1809, -13, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(4.499, 1.000, 18.000) },
			{ name = "Slope_4", cf = CFrame.new(0, 4.7916, 5.0399, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(88.632, 1.000, 18.058) },
			{ name = "BankL_4", cf = CFrame.new(-47.0879, 1.9009, 5, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(6.748, 1.000, 18.000) },
			{ name = "BankR_4", cf = CFrame.new(47.0879, 1.9009, 5, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(6.748, 1.000, 18.000) },
			{ name = "Slope_5", cf = CFrame.new(0, 6.2316, 23.0399, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(85.176, 1.000, 18.058) },
			{ name = "BankL_5", cf = CFrame.new(-46.2239, 2.6209, 23, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(8.997, 1.000, 18.000) },
			{ name = "BankR_5", cf = CFrame.new(46.2239, 2.6209, 23, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(8.997, 1.000, 18.000) },
			{ name = "Slope_6", cf = CFrame.new(0, 7.6716, 41.0399, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(81.720, 1.000, 18.058) },
			{ name = "BankL_6", cf = CFrame.new(-45.3599, 3.3409, 41, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(11.247, 1.000, 18.000) },
			{ name = "BankR_6", cf = CFrame.new(45.3599, 3.3409, 41, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(11.247, 1.000, 18.000) },
			{ name = "Top", cf = CFrame.new(0, 8.39, 56.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(78.264, 1.000, 13.000) },
			{ name = "BankL_Top", cf = CFrame.new(-44.4959, 4.0609, 56.5, 0.7682, -0.6402, 0, 0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(13.496, 1.000, 13.000) },
			{ name = "BankR_Top", cf = CFrame.new(44.4959, 4.0609, 56.5, 0.7682, 0.6402, 0, -0.6402, 0.7682, 0, 0, 0, 1), size = Vector3.new(13.496, 1.000, 13.000) },
			{ name = "BankBack", cf = CFrame.new(0, 4.0392, 68.7078, 1, 0, 0, 0, 0.8115, -0.5843, 0, 0.5843, 0.8115), size = Vector3.new(78.264, 1.000, 14.787) },
			{ name = "Arch_1L", cf = CFrame.new(-7, 0.35, -69, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 0.700, 1.000) },
			{ name = "Arch_1R", cf = CFrame.new(7, 0.35, -69, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 0.700, 1.000) },
			{ name = "Arch_2L", cf = CFrame.new(-12.5, 2.06, -14, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 4.120, 1.000) },
			{ name = "Arch_2R", cf = CFrame.new(-1.5, 2.06, -14, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 4.120, 1.000) },
			{ name = "SignPosts", cf = CFrame.new(-22, 3.2, -71, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.400, 6.400, 0.600) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(-22, 4.6, -71.21), Vector3.new(-22, 4.6, -72.21)),
			Carpet_1 = CFrame.lookAt(Vector3.new(33, 0, -7), Vector3.new(33, 0, -8)),
			Carpet_2 = CFrame.lookAt(Vector3.new(-33, 0, -7), Vector3.new(-33, 0, -8)),
			Entrance = CFrame.lookAt(Vector3.new(0, 0.25, -74), Vector3.new(0, 0.25, -75)),
			Start = CFrame.lookAt(Vector3.new(-10, 8.89, 56), Vector3.new(-10, 8.89, 55)),
			Finish = CFrame.lookAt(Vector3.new(-6, 0.25, -64), Vector3.new(-6, 0.25, -65)),
			Beginner_1 = CFrame.lookAt(Vector3.new(-14, 2.01, -36), Vector3.new(-14, 2.01, -37)),
			Beginner_2 = CFrame.lookAt(Vector3.new(0, 3.13, -22), Vector3.new(0, 3.13, -23)),
			Beginner_3 = CFrame.lookAt(Vector3.new(-10, 5.21, 4), Vector3.new(-10, 5.21, 3)),
			Beginner_4 = CFrame.lookAt(Vector3.new(4, 6.49, 20), Vector3.new(4, 6.49, 19)),
			Instructor = CFrame.lookAt(Vector3.new(-4, 0.89, -50), Vector3.new(-4, 0.89, -49)),
			GroomFrom = CFrame.lookAt(Vector3.new(0, 0.25, -73), Vector3.new(0, 0.25, -72)),
			GroomTo = CFrame.lookAt(Vector3.new(0, 8.89, 63), Vector3.new(0, 8.89, 64)),
			Lights_1 = CFrame.new(-22, 6, -72.5),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_School_Carpet_A = {
		colliders = {
			{ name = "Belt_1", cf = CFrame.new(0, 0.55, -55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.600, 8.000) },
			{ name = "KerbL_1", cf = CFrame.new(-1.85, 0.75, -55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 1.000, 8.000) },
			{ name = "KerbR_1", cf = CFrame.new(1.85, 0.75, -55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 1.000, 8.000) },
			{ name = "Belt_2", cf = CFrame.new(0, 4.871, 3.0239, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(3.200, 0.600, 108.345) },
			{ name = "KerbL_2", cf = CFrame.new(-1.85, 5.071, 3.0239, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(0.500, 1.000, 108.345) },
			{ name = "KerbR_2", cf = CFrame.new(1.85, 5.071, 3.0239, 1, 0, 0, 0, 0.9968, 0.0797, 0, -0.0797, 0.9968), size = Vector3.new(0.500, 1.000, 108.345) },
			{ name = "Belt_3", cf = CFrame.new(0, 9.19, 59, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.600, 4.000) },
			{ name = "KerbL_3", cf = CFrame.new(-1.85, 9.39, 59, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 1.000, 4.000) },
			{ name = "KerbR_3", cf = CFrame.new(1.85, 9.39, 59, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 1.000, 4.000) },
			{ name = "HousingBottom", cf = CFrame.new(0, 0.775, -60.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.600, 1.550, 3.400) },
			{ name = "HousingTop", cf = CFrame.new(0, 5.095, 62.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.600, 10.190, 3.000) },
			{ name = "Console", cf = CFrame.new(4.8, 1.75, -61, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 3.500, 0.900) },
		},
		markers = {
			Belt_0 = CFrame.new(0, 0.87, -59),
			Belt_1 = CFrame.new(0, 1.05, -49),
			Belt_2 = CFrame.new(0, 9.19, 53),
			Belt_3 = CFrame.new(0, 9.51, 61),
			RideStart = CFrame.lookAt(Vector3.new(0, 0.85, -58), Vector3.new(0, 0.85, -57)),
			RideEnd = CFrame.lookAt(Vector3.new(0, 9.49, 60.5), Vector3.new(0, 9.49, 61.5)),
			Exit = CFrame.lookAt(Vector3.new(-5, 8.89, 63), Vector3.new(-6, 8.89, 63)),
			Queue_1 = CFrame.lookAt(Vector3.new(0, 0.25, -63.4), Vector3.new(0, 0.25, -62.4)),
			Queue_2 = CFrame.lookAt(Vector3.new(0, 0.25, -65.2), Vector3.new(0, 0.25, -64.2)),
			Queue_3 = CFrame.lookAt(Vector3.new(0, 0.25, -66.8), Vector3.new(0, 0.25, -65.8)),
			Lights_1 = CFrame.new(0, 2.85, -60.6),
			Lights_2 = CFrame.new(0, 11.49, 62.5),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition terrain des débutants et tapis")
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
			local p = Instance.new("Part")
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
print(`[MET] terrain des débutants et tapis : {done} modèle(s) finis`)
