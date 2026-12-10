--!strict
-- finish_palier1_bois_studio.luau : GÉNÉRÉ par tools/blender/model_palier1_bois.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- paliers manquants de la V1 (tapis roulant, canon a neige, location)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_School_Carpet_A_Look1", folder = "School", x = 11, y = 14, z = 134, parts = 11 }
--   FinishImport { name = "MET_Equip_SnowCannon_A_Look1", folder = "Equipment", x = 5.6, y = 9.51, z = 7.47, parts = 12 }
--   FinishImport { name = "MET_Building_Rental_L1_Look1", folder = "Buildings", x = 17.34, y = 13.22, z = 13.49, parts = 13 }
--   FinishImport { name = "MET_School_Carpet_A_Look3", folder = "School", x = 11, y = 14, z = 134, parts = 14 }
--   FinishImport { name = "MET_Lift_Pylon_A_Look1", folder = "Lift", x = 6.6, y = 12.18, z = 2.8, parts = 7 }
--   FinishImport { name = "MET_Lift_TBarHanger_A_Look1", folder = "Lift", x = 1.8, y = 5.4, z = 0.6, parts = 4 }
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
	BlockDark = { color = "6B4528", material = Enum.Material.SmoothPlastic },
	BlockLight = { color = "8A5A34", material = Enum.Material.SmoothPlastic },
	BlockTimber = { color = "4A3020", material = Enum.Material.SmoothPlastic },
	BlockStone = { color = "8C8C88", material = Enum.Material.SmoothPlastic },
	BlockIron = { color = "2A2D33", material = Enum.Material.SmoothPlastic },
	Pane = { color = "CFE3F0", material = Enum.Material.Glass },
	BlockSand = { color = "C4A06E", material = Enum.Material.SmoothPlastic },
	Primary = { color = "5A3B26", material = Enum.Material.SmoothPlastic },
	Secondary = { color = "A27A52", material = Enum.Material.SmoothPlastic },
	Accent = { color = "4A3020", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_School_Carpet_A_Look1 = {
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
			{ name = "PortalL", cf = CFrame.new(-3.45, 4.8, -64.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 9.600, 2.000) },
			{ name = "PortalR", cf = CFrame.new(3.45, 4.8, -64.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 9.600, 2.000) },
			{ name = "PortalTop", cf = CFrame.new(0, 10.1, -64.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.200, 1.000, 1.600) },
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
			Sign = CFrame.lookAt(Vector3.new(0, 9.95, -65.9), Vector3.new(0, 9.95, -66.9)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Stage = 1,
		},
	},
	MET_Equip_SnowCannon_A_Look1 = {
		colliders = {
			{ name = "Tower", cf = CFrame.new(0, 2.45, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.600, 4.900, 4.600) },
			{ name = "Head", cf = CFrame.new(0, 7.15, -0.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 4.500, 5.900) },
		},
		markers = {
			HeadPivot = CFrame.lookAt(Vector3.new(0, 4.9, 0), Vector3.new(0, 4.9, -1)),
			Nozzle = CFrame.lookAt(Vector3.new(0, 8.3094, -4.0671), Vector3.new(0, 8.5682, -5.033)),
			FanAxis = CFrame.lookAt(Vector3.new(0, 8.0118, -2.9563), Vector3.new(0, 8.2706, -3.9222)),
			Beacon = CFrame.new(0, 8.6091, 1.1896),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Building_Rental_L1_Look1 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4.15, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 8.300, 9.600) },
			{ name = "Counter", cf = CFrame.new(2.75, 1.7, -5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 3.400, 1.000) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 9.4, -4.85), Vector3.new(0, 9.4, -5.85)),
			Door = CFrame.lookAt(Vector3.new(-3.8, 0, -6.1), Vector3.new(-3.8, 0, -7.1)),
			Customer = CFrame.lookAt(Vector3.new(2.75, 0, -6.7), Vector3.new(2.75, 0, -5.7)),
			Staff = CFrame.lookAt(Vector3.new(2.75, 0.7, -2.3), Vector3.new(2.75, 0.7, -3.3)),
			Lamp = CFrame.new(-6.15, 6.47, -5),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_School_Carpet_A_Look3 = {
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
			{ name = "PortalL", cf = CFrame.new(-3.6, 4.2, -64.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 8.400, 2.200) },
			{ name = "PortalR", cf = CFrame.new(3.6, 4.2, -64.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 8.400, 2.200) },
			{ name = "PortalTop", cf = CFrame.new(0, 8.7, -64.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.200, 0.600, 1.500) },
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
			Sign = CFrame.lookAt(Vector3.new(0, 10, -66.55), Vector3.new(0, 10, -67.55)),
			Lantern_L = CFrame.new(-3.6, 5.85, -65.95),
			Lantern_R = CFrame.new(3.6, 5.85, -65.95),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
			Stage = 1,
		},
	},
	MET_Lift_Pylon_A_Look1 = {
		colliders = {
			{ name = "Mast", cf = CFrame.new(0, 5.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.700, 11.300, 1.700) },
			{ name = "Footing", cf = CFrame.new(0, 0.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 0.800, 2.600) },
		},
		markers = {
			CableUp = CFrame.lookAt(Vector3.new(-2.5, 12.3, 0), Vector3.new(-2.5, 12.3, -1)),
			CableDown = CFrame.lookAt(Vector3.new(2.5, 12.3, 0), Vector3.new(2.5, 12.3, -1)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 12.3,
		},
	},
	MET_Lift_TBarHanger_A_Look1 = {
		colliders = {
		},
		markers = {
			Cable = CFrame.new(0, 5.15, 0),
			Bar = CFrame.lookAt(Vector3.new(0, 0.15, 0), Vector3.new(0, 0.15, -1)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition paliers manquants de la V1 (tapis roulant, canon a neige, location)")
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
print(`[MET] paliers manquants de la V1 (tapis roulant, canon a neige, location) : {done} modèle(s) finis`)
