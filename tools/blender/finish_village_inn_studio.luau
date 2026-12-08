--!strict
-- finish_village_inn_studio.luau : GÉNÉRÉ par tools/blender/model_village_inn.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- auberge du village
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Inn_1", folder = "Village", x = 56, y = 32, z = 40, parts = 15 }
--   FinishImport { name = "MET_Village_Inn_2", folder = "Village", x = 56, y = 32, z = 40, parts = 8 }
--   FinishImport { name = "MET_Village_Inn_3", folder = "Village", x = 56, y = 32, z = 40, parts = 14 }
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
	MET_Village_Inn_1 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.175, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 10.350, 18.000) },
			{ name = "Step", cf = CFrame.new(0, 0.35, -6.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 0.700, 1.600) },
			{ name = "SkiRack", cf = CFrame.new(10, 2.15, -7.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 4.300, 1.800) },
			{ name = "Firewood", cf = CFrame.new(17, 0.8, 12.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 1.600, 1.500) },
		},
		markers = {
			Lights_1 = CFrame.new(-3, 4.6, -7.05),
			Lights_2 = CFrame.new(3, 4.6, -7.05),
			Scaffold_1 = CFrame.lookAt(Vector3.new(-8, 0, 14.12), Vector3.new(-8, 0, 13.12)),
			Scaffold_2 = CFrame.lookAt(Vector3.new(8, 0, 14.12), Vector3.new(8, 0, 13.12)),
			Scaffold_3 = CFrame.lookAt(Vector3.new(-24.12, 0, 5), Vector3.new(-23.12, 0, 5)),
			Scaffold_4 = CFrame.lookAt(Vector3.new(24.12, 0, 5), Vector3.new(23.12, 0, 5)),
			Pile_1 = CFrame.lookAt(Vector3.new(-17.5, 0, -14.5), Vector3.new(-17.5, 0, -15.5)),
			Pile_2 = CFrame.lookAt(Vector3.new(17.5, 0, -14.5), Vector3.new(17.5, 0, -15.5)),
			Door = CFrame.lookAt(Vector3.new(0, 0, -8.4), Vector3.new(0, 0, -9.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Village_Inn_2 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 15.275, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(44.000, 9.850, 18.000) },
			{ name = "BalconyDeck", cf = CFrame.new(0, 10.575, -7.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(43.200, 0.450, 3.000) },
			{ name = "BalconyRail", cf = CFrame.new(0, 12.575, -8.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(43.200, 3.550, 0.400) },
		},
		markers = {
			Balcony = CFrame.lookAt(Vector3.new(0, 10.8, -7.5), Vector3.new(0, 10.8, -8.5)),
			Lights_3 = CFrame.new(-12.1, 14, -6.6),
			Lights_4 = CFrame.new(12.1, 14, -6.6),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
	MET_Village_Inn_3 = {
		colliders = {
			{ name = "PorchPostL", cf = CFrame.new(-4, 3.8, -12.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 7.600, 0.700) },
			{ name = "PorchPostR", cf = CFrame.new(4, 3.8, -12.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 7.600, 0.700) },
			{ name = "Roof", cf = CFrame.new(0, 24.1558, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(47.200, 7.912, 21.200) },
			{ name = "Porch", cf = CFrame.new(0, 9.3, -11.475, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.700, 3.400, 3.950) },
		},
		markers = {
			Lights_5 = CFrame.new(-11, 24.6, -4.5),
			Lights_6 = CFrame.new(11, 24.6, -4.5),
			Smoke_1 = CFrame.new(-14, 29.8, 7),
			Smoke_2 = CFrame.new(14, 29.8, 7),
			Sign = CFrame.lookAt(Vector3.new(0, 8.65, -13.46), Vector3.new(0, 8.65, -14.46)),
			Lights_7 = CFrame.new(-4, 5.175, -13.85),
			Lights_8 = CFrame.new(4, 5.175, -13.85),
			Lights_9 = CFrame.new(0, 17.7499, -7),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 3,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition auberge du village")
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
print(`[MET] auberge du village : {done} modèle(s) finis`)
