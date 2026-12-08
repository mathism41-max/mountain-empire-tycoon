--!strict
-- finish_v1_hotel_l2_studio.luau : GÉNÉRÉ par tools/blender/model_v1_hotel_l2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- annexe de l'hôtel niv. 2
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Hotel_Annex_1", folder = "Hotel", x = 48, y = 42, z = 36, parts = 14 }
--   FinishImport { name = "MET_Hotel_Annex_2", folder = "Hotel", x = 48, y = 42, z = 36, parts = 15 }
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
	MET_Hotel_Annex_1 = {
		colliders = {
			{ name = "Balcony1", cf = CFrame.new(0, 14.125, -7.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(33.200, 3.950, 3.000) },
			{ name = "Balcony2", cf = CFrame.new(0, 23.925, -7.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(33.200, 3.950, 3.000) },
			{ name = "Body", cf = CFrame.new(0, 15.9, 4.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(41.600, 31.800, 23.600) },
			{ name = "Socle", cf = CFrame.new(0, 0.5, 4.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(42.000, 1.000, 24.000) },
			{ name = "Step", cf = CFrame.new(0, 0.25, -7.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.200, 0.500, 1.100) },
			{ name = "Roof", cf = CFrame.new(0, 35.5993, 4.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(42.400, 7.599, 24.400) },
			{ name = "FrontGable", cf = CFrame.new(0, 34.427, -2.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 5.254, 8.800) },
		},
		markers = {
			Lights_1 = CFrame.new(-3.9, 5.55, -7.25),
			Lights_2 = CFrame.new(3.9, 5.55, -7.25),
			Lights_3 = CFrame.new(0, 16.6, -4.2),
			Lights_4 = CFrame.new(0, 26.4, -4.2),
			Lights_5 = CFrame.new(0, 21.2, -7.8),
			Smoke_1 = CFrame.new(-11, 39.6368, 10.3),
			Smoke_2 = CFrame.new(11, 39.6368, 10.3),
			Door = CFrame.lookAt(Vector3.new(0, 0, -9.2), Vector3.new(0, 0, -10.2)),
			Guest_1 = CFrame.lookAt(Vector3.new(-2, 0, -9.4), Vector3.new(-2, 0, -8.4)),
		},
		hidden = {  },
		sleepGlass = true,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Hotel_Annex_2 = {
		colliders = {
			{ name = "Deck_1", cf = CFrame.new(-19.4, 0.3, -11, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 0.600, 6.000) },
			{ name = "Tub_1", cf = CFrame.new(-19.4, 2.15, -11, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 3.100, 4.000) },
			{ name = "Stove_1", cf = CFrame.new(-19.6, 1.4, -8.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 1.600, 1.000) },
			{ name = "Deck_2", cf = CFrame.new(19.4, 0.3, -11, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 0.600, 6.000) },
			{ name = "Tub_2", cf = CFrame.new(19.4, 2.15, -11, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 3.100, 4.000) },
			{ name = "Stove_2", cf = CFrame.new(19.6, 1.4, -8.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 1.600, 1.000) },
			{ name = "Veranda", cf = CFrame.new(0, 4.6, -10.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(25.400, 9.200, 8.900) },
			{ name = "GlassRoof", cf = CFrame.new(0, 10.0652, -10.7399, 1, 0, 0, 0, 0.9797, 0.2004, 0, -0.2004, 0.9797), size = Vector3.new(25.800, 0.600, 9.390) },
			{ name = "Step", cf = CFrame.new(0, 0.35, -15.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 0.700, 1.200) },
			{ name = "Sign", cf = CFrame.new(0, 10.2, -14.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 2.000, 0.500) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 10.3, -14.91), Vector3.new(0, 10.3, -15.91)),
			Lights_1 = CFrame.new(-5, 6.6, -10.1),
			Lights_2 = CFrame.new(0, 6.6, -10.1),
			Lights_3 = CFrame.new(5, 6.6, -10.1),
			Lights_4 = CFrame.new(0, 8.6, -14.8),
			Seat_1 = CFrame.lookAt(Vector3.new(-10.8, 2.4, -10.9), Vector3.new(-10.8, 2.4, -11.9)),
			Seat_2 = CFrame.lookAt(Vector3.new(-8.6, 2.4, -10.9), Vector3.new(-8.6, 2.4, -11.9)),
			Seat_3 = CFrame.lookAt(Vector3.new(8.6, 2.4, -10.9), Vector3.new(8.6, 2.4, -11.9)),
			Seat_4 = CFrame.lookAt(Vector3.new(10.8, 2.4, -10.9), Vector3.new(10.8, 2.4, -11.9)),
			Smoke_1 = CFrame.new(-19.6, 7.1, -8.25),
			Steam_1 = CFrame.new(-19.4, 4, -11),
			Bather_1 = CFrame.lookAt(Vector3.new(-19.4, 2, -11.6), Vector3.new(-19.4, 2, -12.6)),
			Smoke_2 = CFrame.new(19.6, 7.1, -8.25),
			Steam_2 = CFrame.new(19.4, 4, -11),
			Bather_2 = CFrame.lookAt(Vector3.new(19.4, 2, -11.6), Vector3.new(19.4, 2, -12.6)),
			Door = CFrame.lookAt(Vector3.new(0, 0, -17.2), Vector3.new(0, 0, -18.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { GlassDark = 0.45 },
		attrs = {
			Stage = 2,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition annexe de l'hôtel niv. 2")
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
print(`[MET] annexe de l'hôtel niv. 2 : {done} modèle(s) finis`)
