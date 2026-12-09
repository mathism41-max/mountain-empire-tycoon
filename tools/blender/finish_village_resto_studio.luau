--!strict
-- finish_village_resto_studio.luau : GÉNÉRÉ par tools/blender/model_village_resto.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- restaurant du village
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Resto_1", folder = "Village", x = 40, y = 27, z = 32, parts = 24 }
--   FinishImport { name = "MET_Village_Resto_2", folder = "Village", x = 40, y = 27, z = 32, parts = 12 }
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
	Slate = { color = "3B3F46", material = Enum.Material.Slate },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Village_Resto_1 = {
		colliders = {
			{ name = "Hall", cf = CFrame.new(0, 7, 6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 14.000, 16.000) },
			{ name = "Kitchen", cf = CFrame.new(15.5, 3.75, 8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 7.500, 11.000) },
			{ name = "Step", cf = CFrame.new(0, 0.3, -2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 0.600, 1.400) },
			{ name = "Firewood", cf = CFrame.new(15.5, 0.8, 14.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 1.600, 1.500) },
			{ name = "MenuBoard", cf = CFrame.new(17.2, 1.95, -3.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.900, 1.300) },
		},
		markers = {
			StoreyBase = CFrame.lookAt(Vector3.new(0, 14, 6), Vector3.new(0, 14, 5)),
			Smoke_1 = CFrame.new(-6, 24.2, 9.5),
			Sign = CFrame.lookAt(Vector3.new(0, 8.9, -2.465), Vector3.new(0, 8.9, -3.465)),
			Lights_1 = CFrame.new(-2.9, 4.5, -3.05),
			Lights_2 = CFrame.new(2.9, 4.5, -3.05),
			Steam = CFrame.new(15, 11, 9.5),
			Lights_3 = CFrame.new(15.3, 3.6, 2),
			Door = CFrame.lookAt(Vector3.new(0, 0, -4.2), Vector3.new(0, 0, -5.2)),
			Pile_1 = CFrame.lookAt(Vector3.new(9, 0, -9.5), Vector3.new(9, 0, -10.5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Village_Resto_2 = {
		colliders = {
			{ name = "RailFrontL", cf = CFrame.new(-10.5, 1.9, -14.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.200, 3.800, 0.400) },
			{ name = "RailFrontR", cf = CFrame.new(8.8, 1.9, -14.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.800, 3.800, 0.400) },
			{ name = "RailRight", cf = CFrame.new(15, 1.9, -8.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.800, 12.400) },
			{ name = "RailLeft", cf = CFrame.new(-18.4, 1.9, -12.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.800, 3.700) },
			{ name = "RailLeft2", cf = CFrame.new(-18.4, 1.9, -4.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 3.800, 3.900) },
			{ name = "Table_1", cf = CFrame.new(-9.2, 1.95, -6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 2.700, 2.200) },
			{ name = "Table_2", cf = CFrame.new(-9.2, 1.95, -11.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 2.700, 2.200) },
			{ name = "Table_3", cf = CFrame.new(8.8, 1.95, -6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 2.700, 2.200) },
			{ name = "Table_4", cf = CFrame.new(8.8, 1.95, -11.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 2.700, 2.200) },
			{ name = "Brazier_1", cf = CFrame.new(-4.6, 2.2, -8.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 3.200, 1.600) },
			{ name = "Brazier_2", cf = CFrame.new(4.6, 2.2, -8.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 3.200, 1.600) },
			{ name = "Fireplace", cf = CFrame.new(-16.8, 3, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 6.000, 4.600) },
			{ name = "Chimney", cf = CFrame.new(-17.15, 10.6, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 9.200, 3.000) },
			{ name = "Deck", cf = CFrame.new(-1.7, 0.3, -8.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(33.800, 0.600, 12.600) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-10.8, 2.3, -4.05), Vector3.new(-10.8, 2.3, -5.05)),
			Seat_2 = CFrame.lookAt(Vector3.new(-7.6, 2.3, -4.05), Vector3.new(-7.6, 2.3, -5.05)),
			Seat_3 = CFrame.lookAt(Vector3.new(-10.8, 2.3, -7.95), Vector3.new(-10.8, 2.3, -6.95)),
			Seat_4 = CFrame.lookAt(Vector3.new(-7.6, 2.3, -7.95), Vector3.new(-7.6, 2.3, -6.95)),
			Seat_5 = CFrame.lookAt(Vector3.new(-10.8, 2.3, -9.45), Vector3.new(-10.8, 2.3, -10.45)),
			Seat_6 = CFrame.lookAt(Vector3.new(-7.6, 2.3, -9.45), Vector3.new(-7.6, 2.3, -10.45)),
			Seat_7 = CFrame.lookAt(Vector3.new(-10.8, 2.3, -13.35), Vector3.new(-10.8, 2.3, -12.35)),
			Seat_8 = CFrame.lookAt(Vector3.new(-7.6, 2.3, -13.35), Vector3.new(-7.6, 2.3, -12.35)),
			Seat_9 = CFrame.lookAt(Vector3.new(7.2, 2.3, -4.05), Vector3.new(7.2, 2.3, -5.05)),
			Seat_10 = CFrame.lookAt(Vector3.new(10.4, 2.3, -4.05), Vector3.new(10.4, 2.3, -5.05)),
			Seat_11 = CFrame.lookAt(Vector3.new(7.2, 2.3, -7.95), Vector3.new(7.2, 2.3, -6.95)),
			Seat_12 = CFrame.lookAt(Vector3.new(10.4, 2.3, -7.95), Vector3.new(10.4, 2.3, -6.95)),
			Seat_13 = CFrame.lookAt(Vector3.new(7.2, 2.3, -9.45), Vector3.new(7.2, 2.3, -10.45)),
			Seat_14 = CFrame.lookAt(Vector3.new(10.4, 2.3, -9.45), Vector3.new(10.4, 2.3, -10.45)),
			Seat_15 = CFrame.lookAt(Vector3.new(7.2, 2.3, -13.35), Vector3.new(7.2, 2.3, -12.35)),
			Seat_16 = CFrame.lookAt(Vector3.new(10.4, 2.3, -13.35), Vector3.new(10.4, 2.3, -12.35)),
			Brazier_1 = CFrame.new(-4.6, 4.2, -8.7),
			Brazier_2 = CFrame.new(4.6, 4.2, -8.7),
			Smoke_2 = CFrame.new(-17.15, 15.6, -8.5),
			Lights_4 = CFrame.new(-15, 1.8, -8.5),
			Steps = CFrame.lookAt(Vector3.new(0, 0, -16.2), Vector3.new(0, 0, -15.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition restaurant du village")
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
print(`[MET] restaurant du village : {done} modèle(s) finis`)
