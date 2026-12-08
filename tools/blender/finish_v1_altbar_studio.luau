--!strict
-- finish_v1_altbar_studio.luau : GÉNÉRÉ par tools/blender/model_v1_altbar.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- bar d'altitude
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_AltBar_1", folder = "AltBar", x = 32, y = 22, z = 24, parts = 11 }
--   FinishImport { name = "MET_AltBar_2", folder = "AltBar", x = 32, y = 22, z = 24, parts = 20 }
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
	MET_AltBar_1 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 0.4, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(32.000, 0.800, 16.000) },
			{ name = "StepR", cf = CFrame.new(9.5, 0.2, -4.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 0.400, 1.000) },
			{ name = "StepL", cf = CFrame.new(-11.5, 0.2, -4.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 0.400, 1.000) },
			{ name = "Rail_1", cf = CFrame.new(15.8, 2.5, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.400, 16.000) },
			{ name = "Rail_2", cf = CFrame.new(8.65, 2.5, 11.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.700, 3.400, 0.400) },
			{ name = "Rail_3", cf = CFrame.new(0.3, 2.5, -3.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.600, 3.400, 0.400) },
			{ name = "Rail_4", cf = CFrame.new(14.7, 2.5, -3.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 3.400, 0.400) },
			{ name = "Counter", cf = CFrame.new(8.5, 2.6, 8.675, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.600, 3.600, 2.250) },
			{ name = "Shelf", cf = CFrame.new(8.5, 3.8, 11.225, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.000, 6.000, 1.050) },
			{ name = "Table_1", cf = CFrame.new(-8.5, 2.15, -1.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 2.700, 2.200) },
			{ name = "Table_2", cf = CFrame.new(7.5, 2.15, 1.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 2.700, 2.200) },
		},
		markers = {
			Lights_1 = CFrame.new(12.2, 4.8, 8.4),
			Pile_1 = CFrame.lookAt(Vector3.new(-11, 0.8, 6.5), Vector3.new(-11, 0.8, 5.5)),
			Pile_2 = CFrame.lookAt(Vector3.new(-3.5, 0.8, 7), Vector3.new(-3.5, 0.8, 6)),
			Counter = CFrame.lookAt(Vector3.new(8.5, 0.8, 6.4), Vector3.new(8.5, 0.8, 7.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_AltBar_2 = {
		colliders = {
			{ name = "Chalet", cf = CFrame.new(-6.3, 5.15, 6.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 8.700, 9.000) },
			{ name = "Roof", cf = CFrame.new(-6.3, 11.8008, 6.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(17.800, 4.602, 10.800) },
			{ name = "ServiceShelf", cf = CFrame.new(-6.3, 3.45, 1.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.200, 0.300, 1.300) },
			{ name = "DoorStep", cf = CFrame.new(2.4, 1.4, 7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 1.200, 3.800) },
			{ name = "Brazier_1", cf = CFrame.new(2.5, 2.2, -1.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 2.800, 2.200) },
			{ name = "Brazier_2", cf = CFrame.new(13.2, 2.2, 3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 2.800, 2.200) },
			{ name = "GarlandPost", cf = CFrame.new(15.625, 4.9, -3.625, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.450, 8.200, 0.450) },
			{ name = "Skis", cf = CFrame.new(9.7, 2.8, -6.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.400, 5.600, 1.500) },
		},
		markers = {
			Lights_2 = CFrame.new(-11.9, 4.925, 0.95),
			Lights_3 = CFrame.new(-0.7, 4.925, 0.95),
			Sign = CFrame.lookAt(Vector3.new(-6.3, 11.05, 1.68), Vector3.new(-6.3, 11.05, 0.68)),
			Smoke_1 = CFrame.new(-10.8, 16.6, 8),
			Steam_1 = CFrame.new(5.6, 5.6, 8.8),
			Fire_1 = CFrame.new(2.5, 4, -1.8),
			Fire_2 = CFrame.new(13.2, 4, 3.6),
			Lights_4 = CFrame.new(8.85, 7.8, -1),
			Skier_1 = CFrame.lookAt(Vector3.new(4.6, 0.8, -0.6), Vector3.new(3.6, 0.8, -0.6)),
			Skier_2 = CFrame.lookAt(Vector3.new(11, 0.8, 1.5), Vector3.new(11, 0.8, 2.5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition bar d'altitude")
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
print(`[MET] bar d'altitude : {done} modèle(s) finis`)
