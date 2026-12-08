--!strict
-- finish_v1_hotel_studio.luau : GÉNÉRÉ par tools/blender/model_v1_hotel.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- hôtel
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Hotel_1", folder = "Hotel", x = 64, y = 66, z = 44, parts = 17 }
--   FinishImport { name = "MET_Hotel_2", folder = "Hotel", x = 64, y = 66, z = 44, parts = 8 }
--   FinishImport { name = "MET_Hotel_3", folder = "Hotel", x = 64, y = 66, z = 44, parts = 19 }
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
	MET_Hotel_1 = {
		colliders = {
			{ name = "CraneBase", cf = CFrame.new(27, 1.3, 16.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 2.600, 5.000) },
			{ name = "CraneMast", cf = CFrame.new(27, 30.3, 16.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 55.400, 2.600) },
			{ name = "Ground", cf = CFrame.new(0, 7, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(45.600, 14.000, 27.600) },
			{ name = "Porch", cf = CFrame.new(0, 0.5, -10.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(13.000, 1.000, 4.800) },
			{ name = "Step", cf = CFrame.new(0, 0.25, -13.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.000, 0.500, 1.100) },
		},
		markers = {
			Lights_1 = CFrame.new(-20.6, 7.675, -9.9),
			Lights_2 = CFrame.new(20.6, 7.675, -9.9),
			Scaffold_1 = CFrame.lookAt(Vector3.new(-24.92, 0, 11), Vector3.new(-23.92, 0, 11)),
			Scaffold_2 = CFrame.lookAt(Vector3.new(-24.92, 0, 3), Vector3.new(-23.92, 0, 3)),
			Scaffold_3 = CFrame.lookAt(Vector3.new(-8, 0, 20.12), Vector3.new(-8, 0, 19.12)),
			Scaffold_4 = CFrame.lookAt(Vector3.new(4, 0, 20.12), Vector3.new(4, 0, 19.12)),
			Pile_1 = CFrame.lookAt(Vector3.new(-24, 0, -15.5), Vector3.new(-24, 0, -16.5)),
			Pile_2 = CFrame.lookAt(Vector3.new(24, 0, -15.5), Vector3.new(24, 0, -16.5)),
			Door = CFrame.lookAt(Vector3.new(0, 0, -14.8), Vector3.new(0, 0, -15.8)),
			CraneHook = CFrame.new(-4, 25.6, 16.5),
		},
		hidden = {  },
		sleepGlass = true,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Hotel_2 = {
		colliders = {
			{ name = "Balcony1_1", cf = CFrame.new(-12.4, 15.525, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.000, 3.950, 3.000) },
			{ name = "Balcony1_2", cf = CFrame.new(12.4, 15.525, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.000, 3.950, 3.000) },
			{ name = "Balcony2_1", cf = CFrame.new(0, 26.525, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(34.800, 3.950, 3.000) },
			{ name = "Floors", cf = CFrame.new(0, 24.7, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(45.600, 21.400, 27.600) },
		},
		markers = {
			Lights_3 = CFrame.new(0, 18, -6),
			Lights_4 = CFrame.new(0, 29, -6),
		},
		hidden = {  },
		sleepGlass = true,
		transp = {  },
		attrs = {
			Stage = 2,
		},
	},
	MET_Hotel_3 = {
		colliders = {
			{ name = "AtticBalcony", cf = CFrame.new(0, 37.25, -9.115, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(17.200, 3.700, 2.250) },
			{ name = "PorchPostL", cf = CFrame.new(-5.6, 5.8, -11.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 9.600, 1.600) },
			{ name = "PorchPostR", cf = CFrame.new(5.6, 5.8, -11.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 9.600, 1.600) },
			{ name = "PorchRoof", cf = CFrame.new(0, 13.3457, -10.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.000, 5.491, 5.100) },
			{ name = "Luggage", cf = CFrame.new(-4.2, 2.15, -10.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 2.300, 1.800) },
			{ name = "Planter_5", cf = CFrame.new(-8, 0.65, -12.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.300, 1.600) },
			{ name = "Planter_6", cf = CFrame.new(8, 0.65, -12.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.300, 1.600) },
			{ name = "Planter_7", cf = CFrame.new(-18.5, 0.65, -12.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.300, 1.600) },
			{ name = "Planter_8", cf = CFrame.new(18.5, 0.65, -12.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.300, 1.600) },
			{ name = "TerraceRail_9", cf = CFrame.new(31.4, 2.3, -1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.400, 18.100) },
			{ name = "TerraceRail_10", cf = CFrame.new(27.4, 2.3, 7.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.500, 3.400, 0.500) },
			{ name = "TerraceRail_11", cf = CFrame.new(28.8, 2.3, -9.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.700, 3.400, 0.500) },
			{ name = "Terrace", cf = CFrame.new(27.4, 0.3, -1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.400, 0.600, 18.000) },
			{ name = "Table_1", cf = CFrame.new(27.6, 1.95, -4.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.700, 2.400) },
			{ name = "Table_2", cf = CFrame.new(27.6, 1.95, 3.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.700, 2.400) },
			{ name = "Roof", cf = CFrame.new(0, 42.6361, 5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(48.000, 14.472, 30.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(-11, 47.8736, 6),
			Smoke_2 = CFrame.new(12, 46.8487, 13),
			Lights_5 = CFrame.new(0, 23.8, -9.6),
			Lights_6 = CFrame.new(-3.9, 5.775, -9.05),
			Lights_7 = CFrame.new(3.9, 5.775, -9.05),
			Lights_8 = CFrame.new(-5.6, 4.35, -11.7),
			Lights_9 = CFrame.new(5.6, 4.35, -11.7),
			Sign = CFrame.lookAt(Vector3.new(20.6, 19.1, -11.31), Vector3.new(20.6, 19.1, -12.31)),
			Lights_10 = CFrame.new(18, 18.1, -9.85),
			Seat_1 = CFrame.lookAt(Vector3.new(27.6, 2.35, -6.75), Vector3.new(27.6, 2.35, -5.75)),
			Seat_2 = CFrame.lookAt(Vector3.new(25.9113, 2.35, -3.825), Vector3.new(26.7773, 2.35, -4.325)),
			Guest_1 = CFrame.lookAt(Vector3.new(-2.2, 0, -15.3), Vector3.new(-2.2, 0, -14.3)),
			Guest_2 = CFrame.lookAt(Vector3.new(2.4, 0, -15.8), Vector3.new(2.4, 0, -14.8)),
		},
		hidden = {  },
		sleepGlass = true,
		transp = {  },
		attrs = {
			Stage = 3,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition hôtel")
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
print(`[MET] hôtel : {done} modèle(s) finis`)
