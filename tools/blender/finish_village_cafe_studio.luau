--!strict
-- finish_village_cafe_studio.luau : GÉNÉRÉ par tools/blender/model_village_cafe.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- café du village
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Cafe", folder = "Village", x = 28, y = 24, z = 22.11, parts = 19 }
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
	attrs: { [string]: any } }
local SPECS: { [string]: Spec } = {
	MET_Village_Cafe = {
		colliders = {
			{ name = "PlanterL", cf = CFrame.new(-7.9, 1.1, -10.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.400, 2.200, 0.900) },
			{ name = "DeckEndL", cf = CFrame.new(-13.4, 1, -5.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 2.000, 7.700) },
			{ name = "PlanterR", cf = CFrame.new(7.9, 1.1, -10.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.400, 2.200, 0.900) },
			{ name = "DeckEndR", cf = CFrame.new(13.4, 1, -5.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 2.000, 7.700) },
			{ name = "Table_1", cf = CFrame.new(-8.6, 1.9, -6.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 2.600, 1.600) },
			{ name = "Table_2", cf = CFrame.new(8.6, 1.9, -6.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 2.600, 1.600) },
			{ name = "MastL", cf = CFrame.new(-12.8, 4.6, -9.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 9.200, 0.400) },
			{ name = "MastR", cf = CFrame.new(12.8, 4.6, -9.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 9.200, 0.400) },
			{ name = "Body", cf = CFrame.new(0, 6.3, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 12.600, 11.200) },
			{ name = "Deck", cf = CFrame.new(0, 0.3, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(27.200, 0.600, 9.000) },
			{ name = "Firewood", cf = CFrame.new(10.75, 0.8, 5.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 1.600, 5.000) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 8.9, -2.045), Vector3.new(0, 8.9, -3.045)),
			Lights_1 = CFrame.new(-2.6, 4.5, -2.65),
			Lights_2 = CFrame.new(2.6, 4.5, -2.65),
			Seat_1 = CFrame.lookAt(Vector3.new(-7.2211, 2.35, -7.7789), Vector3.new(-7.9282, 2.35, -7.0718)),
			Seat_2 = CFrame.lookAt(Vector3.new(-9.9789, 2.35, -7.7789), Vector3.new(-9.2718, 2.35, -7.0718)),
			Seat_3 = CFrame.lookAt(Vector3.new(-9.9789, 2.35, -5.0211), Vector3.new(-9.2718, 2.35, -5.7282)),
			Seat_4 = CFrame.lookAt(Vector3.new(-7.2211, 2.35, -5.0211), Vector3.new(-7.9282, 2.35, -5.7282)),
			Seat_5 = CFrame.lookAt(Vector3.new(9.9789, 2.35, -7.7789), Vector3.new(9.2718, 2.35, -7.0718)),
			Seat_6 = CFrame.lookAt(Vector3.new(7.2211, 2.35, -7.7789), Vector3.new(7.9282, 2.35, -7.0718)),
			Seat_7 = CFrame.lookAt(Vector3.new(7.2211, 2.35, -5.0211), Vector3.new(7.9282, 2.35, -5.7282)),
			Seat_8 = CFrame.lookAt(Vector3.new(9.9789, 2.35, -5.0211), Vector3.new(9.2718, 2.35, -5.7282)),
			Steam = CFrame.new(-8.6, 3.4, -6.4),
			Lights_3 = CFrame.new(0, 7.1, -9.2),
			Smoke_1 = CFrame.new(-5, 22, 5.5),
			Door = CFrame.lookAt(Vector3.new(0, 0.6, -3.6), Vector3.new(0, 0.6, -4.6)),
		},
		hidden = {  },
		sleepGlass = false,
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition café du village")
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
print(`[MET] café du village : {done} modèle(s) finis`)
