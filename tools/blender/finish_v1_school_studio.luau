--!strict
-- finish_v1_school_studio.luau : GÉNÉRÉ par tools/blender/model_v1_school.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- école de ski
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_School_Building_1", folder = "School", x = 48, y = 30, z = 40, parts = 11 }
--   FinishImport { name = "MET_School_Building_2", folder = "School", x = 48, y = 30, z = 40, parts = 16 }
--   FinishImport { name = "MET_School_Building_3", folder = "School", x = 48, y = 30, z = 40, parts = 22 }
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
	MET_School_Building_1 = {
		colliders = {
			{ name = "Base", cf = CFrame.new(0, 1.4, 4.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(28.800, 2.800, 22.800) },
			{ name = "Step_1", cf = CFrame.new(0, 0.4667, -9.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 0.933, 1.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.9333, -8.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.867, 1.000) },
			{ name = "Step_3", cf = CFrame.new(0, 1.4, -7.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.800, 1.000) },
			{ name = "Post_1", cf = CFrame.new(-14, 7.6, 15.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 9.600, 0.900) },
			{ name = "Post_2", cf = CFrame.new(14, 7.6, 15.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 9.600, 0.900) },
			{ name = "Post_3", cf = CFrame.new(-14, 7.6, -6.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 9.600, 0.900) },
			{ name = "Post_4", cf = CFrame.new(14, 7.6, -6.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 9.600, 0.900) },
			{ name = "Planks", cf = CFrame.new(8.5, 3.75, 10.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 1.900, 2.500) },
		},
		markers = {
			Lights_1 = CFrame.new(-14, 6.475, -7.9),
			Lights_2 = CFrame.new(14, 6.475, -7.9),
			Scaffold_1 = CFrame.lookAt(Vector3.new(-7, 0, 17.62), Vector3.new(-7, 0, 16.62)),
			Scaffold_2 = CFrame.lookAt(Vector3.new(7, 0, 17.62), Vector3.new(7, 0, 16.62)),
			Scaffold_3 = CFrame.lookAt(Vector3.new(-16.12, 0, 10), Vector3.new(-15.12, 0, 10)),
			Scaffold_4 = CFrame.lookAt(Vector3.new(-16.12, 0, 2), Vector3.new(-15.12, 0, 2)),
			Pile_1 = CFrame.lookAt(Vector3.new(-18.5, 0, -14.5), Vector3.new(-18.5, 0, -15.5)),
			Pile_2 = CFrame.lookAt(Vector3.new(18.5, 0, -14.5), Vector3.new(18.5, 0, -15.5)),
			Door = CFrame.lookAt(Vector3.new(0, 0, -10.5), Vector3.new(0, 0, -11.5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_School_Building_2 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 7.9, 4.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(28.000, 10.200, 22.000) },
			{ name = "Lockers", cf = CFrame.new(17.9, 3.625, 5.325, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 6.550, 2.150) },
			{ name = "LeanToRoof", cf = CFrame.new(18.5, 9, 0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.000, 2.800, 12.000) },
			{ name = "LeanToPostF", cf = CFrame.new(21.9, 3.975, -4.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 7.250, 0.600) },
			{ name = "LeanToPostB", cf = CFrame.new(21.9, 3.975, 5.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 7.250, 0.600) },
			{ name = "Bench", cf = CFrame.new(18, 1.05, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.400, 1.200) },
			{ name = "Flag_1", cf = CFrame.new(-21, 7.5, -7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 15.000, 1.000) },
			{ name = "Flag_2", cf = CFrame.new(-21, 7.5, -4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 15.000, 1.000) },
			{ name = "Flag_3", cf = CFrame.new(-21, 7.5, -1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 15.000, 1.000) },
		},
		markers = {
			Lights_3 = CFrame.new(0, 7, -4.5),
			Lights_4 = CFrame.new(18, 6, 1),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
	MET_School_Building_3 = {
		colliders = {
			{ name = "Roof", cf = CFrame.new(0, 18.909, 4.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(31.000, 11.818, 25.000) },
			{ name = "BalconyDeck", cf = CFrame.new(0, 12.8, -7.95, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 0.400, 2.900) },
			{ name = "BalconyRail", cf = CFrame.new(0, 14.75, -9.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 3.500, 0.400) },
			{ name = "BalconyPostL", cf = CFrame.new(-9.6, 6.3, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 12.600, 1.100) },
			{ name = "BalconyPostR", cf = CFrame.new(9.6, 6.3, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 12.600, 1.100) },
			{ name = "SkiRack", cf = CFrame.new(6.6, 1.95, -7.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 3.900, 1.000) },
			{ name = "Bench", cf = CFrame.new(-8.5, 0.875, -7.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 1.750, 1.100) },
			{ name = "Mast", cf = CFrame.new(16, 6.5, -13, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 13.000, 1.200) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 14.75, -9.64), Vector3.new(0, 14.75, -10.64)),
			Lights_5 = CFrame.new(0, 11.8, -9.4),
			Lights_6 = CFrame.new(-3.9, 6.75, -7.55),
			Lights_7 = CFrame.new(3.9, 6.75, -7.55),
			Lights_8 = CFrame.new(0, 15.6, -7.09),
			Smoke_1 = CFrame.new(-6, 26.4, 10),
			MeetPanel = CFrame.lookAt(Vector3.new(16, 9.5, -13.3), Vector3.new(16, 9.5, -14.3)),
			MeetingPoint = CFrame.lookAt(Vector3.new(14.5, 0, -14.5), Vector3.new(14.5, 0, -15.5)),
			Instructor_1 = CFrame.lookAt(Vector3.new(13.5, 0, -15), Vector3.new(14.5, 0, -15)),
			Instructor_2 = CFrame.lookAt(Vector3.new(-10, 0, -13.5), Vector3.new(-10, 0, -14.5)),
			Kids_1 = CFrame.lookAt(Vector3.new(18.5, 0, -15.5), Vector3.new(17.5, 0, -15.5)),
			Kids_2 = CFrame.lookAt(Vector3.new(20.1, 0, -16.1), Vector3.new(19.1, 0, -16.1)),
			Kids_3 = CFrame.lookAt(Vector3.new(21.7, 0, -16.7), Vector3.new(20.7, 0, -16.7)),
			Kids_4 = CFrame.lookAt(Vector3.new(23.3, 0, -17.3), Vector3.new(22.3, 0, -17.3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 3,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition école de ski")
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
print(`[MET] école de ski : {done} modèle(s) finis`)
