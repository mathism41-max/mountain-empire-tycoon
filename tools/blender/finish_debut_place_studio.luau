--!strict
-- finish_debut_place_studio.luau : GÉNÉRÉ par tools/blender/model_debut_place.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- place du nouveau début
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Place_BigTree_A", folder = "Place", x = 11.87, y = 33.8, z = 11.97, parts = 12 }
--   FinishImport { name = "MET_Place_Campfire_A", folder = "Place", x = 13.43, y = 2.95, z = 12.72, parts = 7 }
--   FinishImport { name = "MET_Place_LogBench_A", folder = "Place", x = 6.4, y = 2.59, z = 1.56, parts = 3 }
--   FinishImport { name = "MET_Place_Buvette_A", folder = "Place", x = 25.39, y = 14.63, z = 16.79, parts = 11 }
--   FinishImport { name = "MET_Place_ShuttleShelter_A", folder = "Place", x = 18.3, y = 11.4, z = 8.33, parts = 14 }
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
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Place_BigTree_A = {
		colliders = {
			{ name = "Trunk", cf = CFrame.new(0, 6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 12.000, 2.800) },
			{ name = "Gifts", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.400, 1.000, 10.400) },
		},
		markers = {
			Garland_1 = CFrame.new(0, 7.42, 0),
			Garland_2 = CFrame.new(0, 16.12, 0),
			Garland_3 = CFrame.new(0, 24.82, 0),
			Star = CFrame.new(0, 32.65, 0),
			Gifts = CFrame.lookAt(Vector3.new(0, 0, -4.6), Vector3.new(0, 0, -5.6)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Place_Campfire_A = {
		colliders = {
			{ name = "Bench_1", cf = CFrame.new(-4.06, 1.18, -3.4068, -0.6428, 0, -0.766, 0, 1, 0, 0.766, 0, -0.6428), size = Vector3.new(6.400, 2.360, 1.700) },
			{ name = "Bench_2", cf = CFrame.new(-4.06, 1.18, 3.4068, 0.6428, 0, -0.766, 0, 1, 0, 0.766, 0, 0.6428), size = Vector3.new(6.400, 2.360, 1.700) },
			{ name = "FireRing", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 1.000, 6.200) },
		},
		markers = {
			Fire = CFrame.new(0, 1.2, 0),
			Smoke_1 = CFrame.new(0, 3.2, 0),
			Seat_1_1 = CFrame.lookAt(Vector3.new(-2.9673, 2.35, -4.7091), Vector3.new(-2.4342, 2.35, -3.863)),
			Seat_1_2 = CFrame.lookAt(Vector3.new(-5.1528, 2.35, -2.1045), Vector3.new(-4.227, 2.35, -1.7264)),
			Seat_2_1 = CFrame.lookAt(Vector3.new(-5.1528, 2.35, 2.1045), Vector3.new(-4.227, 2.35, 1.7264)),
			Seat_2_2 = CFrame.lookAt(Vector3.new(-2.9673, 2.35, 4.7091), Vector3.new(-2.4342, 2.35, 3.863)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Place_LogBench_A = {
		colliders = {
			{ name = "Bench", cf = CFrame.new(0, 1.18, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 2.360, 1.700) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-1.7, 2.35, 0), Vector3.new(-1.4274, 2.35, -0.9621)),
			Seat_2 = CFrame.lookAt(Vector3.new(1.7, 2.35, 0), Vector3.new(1.4274, 2.35, -0.9621)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Place_Buvette_A = {
		colliders = {
			{ name = "Stool_1", cf = CFrame.new(-4.2, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Stool_2", cf = CFrame.new(-1.4, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Stool_3", cf = CFrame.new(1.4, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Stool_4", cf = CFrame.new(4.2, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Barrel_4", cf = CFrame.new(-8.6, 1.55, -4.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.100, 2.000) },
			{ name = "Barrel_5", cf = CFrame.new(-8.8, 1.35, -1.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 2.700, 1.800) },
			{ name = "Deck", cf = CFrame.new(0, 0.25, 0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.400, 0.500, 8.800) },
			{ name = "Back", cf = CFrame.new(0, 5, 3.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.200, 10.000, 2.400) },
			{ name = "SideR", cf = CFrame.new(6.6, 5, 0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 10.000, 8.500) },
			{ name = "SideL", cf = CFrame.new(-6.8, 2, 0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 4.000, 8.500) },
			{ name = "Counter", cf = CFrame.new(0, 1.975, -4.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.600, 3.950, 1.700) },
			{ name = "Shed", cf = CFrame.new(9.05, 4, 2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.300, 8.000, 5.400) },
		},
		markers = {
			Steam = CFrame.new(3.6, 5.9, 3.5),
			Sign = CFrame.lookAt(Vector3.new(0, 8.25, -4.375), Vector3.new(0, 8.25, -5.375)),
			Lights_1 = CFrame.new(-7.9, 6.95, -3.5),
			Lights_2 = CFrame.new(7.9, 6.95, -3.5),
			Smoke_1 = CFrame.new(4.6, 14.9845, 3.6),
			Vendor = CFrame.lookAt(Vector3.new(0, 0.5, -1.9), Vector3.new(0, 0.5, -2.9)),
			Order_1 = CFrame.lookAt(Vector3.new(-4.2, 2.75, -6.1), Vector3.new(-4.2, 2.75, -5.1)),
			Order_2 = CFrame.lookAt(Vector3.new(-1.4, 2.75, -6.1), Vector3.new(-1.4, 2.75, -5.1)),
			Order_3 = CFrame.lookAt(Vector3.new(1.4, 2.75, -6.1), Vector3.new(1.4, 2.75, -5.1)),
			Order_4 = CFrame.lookAt(Vector3.new(4.2, 2.75, -6.1), Vector3.new(4.2, 2.75, -5.1)),
			Garland = CFrame.new(0, 7.8414, -5.8),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Place_ShuttleShelter_A = {
		colliders = {
			{ name = "Floor", cf = CFrame.new(0, 0.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(13.600, 0.400, 5.000) },
			{ name = "Back", cf = CFrame.new(0, 4.2, 2.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.800, 8.400, 0.650) },
			{ name = "SideL", cf = CFrame.new(6, 4.2, 0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 8.400, 3.500) },
			{ name = "Bench", cf = CFrame.new(0, 1.125, 1.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.400, 2.250, 1.200) },
			{ name = "Post_R", cf = CFrame.new(-6, 4.2, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 8.400, 0.800) },
			{ name = "Post_L", cf = CFrame.new(6, 4.2, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 8.400, 0.800) },
			{ name = "StopPost", cf = CFrame.new(8, 3.6, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 7.200, 0.400) },
		},
		markers = {
			Timetable = CFrame.lookAt(Vector3.new(5.55, 5, -0.3), Vector3.new(5.55, 5, -1.3)),
			Map = CFrame.lookAt(Vector3.new(-2.6, 5.6, 1.55), Vector3.new(-2.6, 5.6, 0.55)),
			Lights_1 = CFrame.new(0, 6.65, -2),
			StopSign = CFrame.lookAt(Vector3.new(8, 6.1, -1), Vector3.new(8, 6.1, -2)),
			Wait_1 = CFrame.lookAt(Vector3.new(-3, 2.3, 1.1), Vector3.new(-3, 2.3, 0.1)),
			Wait_2 = CFrame.lookAt(Vector3.new(-0.5, 2.3, 1.1), Vector3.new(-0.5, 2.3, 0.1)),
			Wait_3 = CFrame.lookAt(Vector3.new(2, 2.3, 1.1), Vector3.new(2, 2.3, 0.1)),
			Stop = CFrame.lookAt(Vector3.new(0, 0, -9.5), Vector3.new(1, 0, -9.5)),
		},
		hosts = {
		},
		hidden = { "Decor" },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition place du nouveau début")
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
	for hostName, marks in spec.hosts do
		if model:FindFirstChild(hostName) then
			continue
		end
		local host = Instance.new("Part")
		host.Name = hostName
		host.Anchored = true
		host.CanCollide = false
		host.CanQuery = false
		host.CanTouch = false
		host.CastShadow = false
		host.Transparency = 1
		host.Size = Vector3.new(0.2, 0.2, 0.2)
		host.CFrame = pivot
		for nm, cf in marks do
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
print(`[MET] place du nouveau début : {done} modèle(s) finis`)
