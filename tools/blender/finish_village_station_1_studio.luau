--!strict
-- finish_village_station_1_studio.luau : GÉNÉRÉ par tools/blender/model_village_station1.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- gare du village, étape 1
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Station_1", folder = "Village", x = 64, y = 32, z = 28, parts = 16 }
-- puis sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets et coller ce fichier dans la barre
-- de commande. Pour chaque Model : 1. aucune MeshPart ne collisionne (collisions = Parts simples), ancrage ;
-- 2. repère `_Anchor` invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées, aucun nouvel envoi) sur `_WoodDark`,
-- `_WoodLight`, `_Stone` ; 4. couleurs hors palette (`_Cream`) ; 5. dossier `Colliders` ; 6. Part invisible `Markers`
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
}

type Box = { name: string, cf: CFrame, size: Vector3 }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any } }
local SPECS: { [string]: Spec } = {
	MET_Village_Station_1 = {
		colliders = {
			{ name = "Platform", cf = CFrame.new(0, 1, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(64.000, 2.000, 12.000) },
			{ name = "Step1", cf = CFrame.new(-18, 0.68, 1.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.360, 1.200) },
			{ name = "Step2", cf = CFrame.new(-18, 0.35, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 0.700, 1.200) },
			{ name = "CheekL", cf = CFrame.new(-21.4, 0.875, 0.575, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 1.750, 2.850) },
			{ name = "CheekR", cf = CFrame.new(-14.6, 0.875, 0.575, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 1.750, 2.850) },
			{ name = "Ramp", cf = CFrame.new(21, 0.5097, -2.9019, 1, 0, 0, 0, 0.9806, 0.1961, 0, -0.1961, 0.9806), size = Vector3.new(8.000, 1.000, 10.198) },
			{ name = "RampRailL", cf = CFrame.new(17.25, 2.6, -3, 1, 0, 0, 0, 0.9806, 0.1961, 0, -0.1961, 0.9806), size = Vector3.new(0.400, 3.200, 10.198) },
			{ name = "RampRailR", cf = CFrame.new(24.75, 2.6, -3, 1, 0, 0, 0, 0.9806, 0.1961, 0, -0.1961, 0.9806), size = Vector3.new(0.400, 3.200, 10.198) },
			{ name = "EndRailL", cf = CFrame.new(-31.75, 3.7, 7.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.400, 9.500) },
			{ name = "EndRailR", cf = CFrame.new(31.75, 3.7, 7.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.400, 9.500) },
			{ name = "ShelterBack", cf = CFrame.new(-26.5, 5.7, 5.31, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.000, 7.400, 0.620) },
			{ name = "ShelterSideL", cf = CFrame.new(-30.65, 3.925, 8.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 3.850, 6.400) },
			{ name = "ShelterSideR", cf = CFrame.new(-22.35, 3.925, 8.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 3.850, 6.400) },
			{ name = "ShelterPostL", cf = CFrame.new(-30.65, 5.7, 11.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 7.400, 0.700) },
			{ name = "ShelterPostR", cf = CFrame.new(-22.35, 5.7, 11.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 7.400, 0.700) },
			{ name = "ShelterBench", cf = CFrame.new(-26.5, 3.025, 6.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 2.050, 1.450) },
			{ name = "Lamp2", cf = CFrame.new(-13.5, 6, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 8.000, 1.100) },
			{ name = "Lamp3", cf = CFrame.new(13.5, 6, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 8.000, 1.100) },
			{ name = "Bench", cf = CFrame.new(6.5, 3.025, 4.525, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.050, 1.450) },
			{ name = "Cart", cf = CFrame.new(-7, 3.325, 7.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 2.650, 2.600) },
		},
		markers = {
			Lights_1 = CFrame.new(-26.5, 7.7, 8.2),
			Sign = CFrame.lookAt(Vector3.new(-26.5, 8, 4.845), Vector3.new(-26.5, 8, 3.845)),
			Lights_2 = CFrame.new(-13.5, 8.5, 5.6),
			Lights_3 = CFrame.new(13.5, 8.5, 5.6),
			TrackAxis = CFrame.lookAt(Vector3.new(0, 0, 20.4), Vector3.new(1, 0, 20.4)),
			Alight_1 = CFrame.lookAt(Vector3.new(-4, 2, 10.5), Vector3.new(-4, 2, 9.5)),
			Alight_2 = CFrame.lookAt(Vector3.new(0, 2, 10.5), Vector3.new(0, 2, 9.5)),
			Alight_3 = CFrame.lookAt(Vector3.new(4, 2, 10.5), Vector3.new(4, 2, 9.5)),
			Exit_Stairs = CFrame.lookAt(Vector3.new(-18, 0, -1.5), Vector3.new(-18, 0, -2.5)),
			Exit_Ramp = CFrame.lookAt(Vector3.new(21, 0, -9), Vector3.new(21, 0, -10)),
		},
		hidden = {  },
		sleepGlass = false,
		attrs = {
			Stage = 1,
			CommonBox = Vector3.new(64, 32, 28),
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition gare du village, étape 1")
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
print(`[MET] gare du village, étape 1 : {done} modèle(s) finis`)
