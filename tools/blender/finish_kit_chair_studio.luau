--!strict
-- finish_kit_chair_studio.luau : GÉNÉRÉ par tools/blender/model_kit_chair.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit du télésiège (lot H)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitChair_Seat_A", folder = "KitChair", x = 8.6, y = 8.85, z = 4.6, parts = 8 }
--   FinishImport { name = "MET_KitChair_Seat_A_Look2", folder = "KitChair", x = 8.3, y = 8.85, z = 2.9, parts = 4 }
--   FinishImport { name = "MET_KitChair_Seat_A_Look1", folder = "KitChair", x = 8.6, y = 8.8, z = 3.2, parts = 3 }
--   FinishImport { name = "MET_KitChair_Pylon_A", folder = "KitChair", x = 11.6, y = 19.97, z = 5.6, parts = 9 }
--   FinishImport { name = "MET_KitChair_Pylon_A_Look2", folder = "KitChair", x = 11.2, y = 20, z = 2.9, parts = 5 }
--   FinishImport { name = "MET_KitChair_Pylon_A_Look1", folder = "KitChair", x = 11.6, y = 20, z = 2.6, parts = 3 }
--   FinishImport { name = "MET_KitChair_StationBottom_A", folder = "KitChair", x = 30.53, y = 21.34, z = 18.85, parts = 23 }
--   FinishImport { name = "MET_KitChair_StationBottom_A_Look2", folder = "KitChair", x = 30.19, y = 20.71, z = 18.6, parts = 18 }
--   FinishImport { name = "MET_KitChair_StationBottom_A_Look1", folder = "KitChair", x = 27.8, y = 15.4, z = 17.2, parts = 8 }
--   FinishImport { name = "MET_KitChair_StationTop_A", folder = "KitChair", x = 18.03, y = 18.99, z = 14.85, parts = 12 }
--   FinishImport { name = "MET_KitChair_StationTop_A_Look2", folder = "KitChair", x = 17.36, y = 18.36, z = 14.6, parts = 9 }
--   FinishImport { name = "MET_KitChair_StationTop_A_Look1", folder = "KitChair", x = 14, y = 14.4, z = 13.2, parts = 5 }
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
	Cushion = { color = "C8282E", material = Enum.Material.Fabric },
	CushionDark = { color = "1E1F24", material = Enum.Material.Leather },
	Screen = { color = "4FA3D9", material = Enum.Material.Neon },
	Void = { color = "FF00FF", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitChair_Seat_A = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 8.5, 0), Vector3.new(0, 8.5, -1)),
			Seat_1 = CFrame.lookAt(Vector3.new(-2.85, 1.9, -0.1), Vector3.new(-2.85, 1.9, -1.1)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.95, 1.9, -0.1), Vector3.new(-0.95, 1.9, -1.1)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.95, 1.9, -0.1), Vector3.new(0.95, 1.9, -1.1)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.85, 1.9, -0.1), Vector3.new(2.85, 1.9, -1.1)),
			BarHinge = CFrame.new(0, 5.4, 1.3),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			GripDrop = 8.5,
			BarOpenDeg = 100,
		},
	},
	MET_KitChair_Seat_A_Look2 = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 8.5, 0), Vector3.new(0, 8.5, -1)),
			Seat_1 = CFrame.lookAt(Vector3.new(-2.85, 1.9, -0.1), Vector3.new(-2.85, 1.9, -1.1)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.95, 1.9, -0.1), Vector3.new(-0.95, 1.9, -1.1)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.95, 1.9, -0.1), Vector3.new(0.95, 1.9, -1.1)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.85, 1.9, -0.1), Vector3.new(2.85, 1.9, -1.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			GripDrop = 8.5,
		},
	},
	MET_KitChair_Seat_A_Look1 = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 8.5, 0), Vector3.new(0, 8.5, -1)),
			Seat_1 = CFrame.lookAt(Vector3.new(-2.85, 1.9, -0.1), Vector3.new(-2.85, 1.9, -1.1)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.95, 1.9, -0.1), Vector3.new(-0.95, 1.9, -1.1)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.95, 1.9, -0.1), Vector3.new(0.95, 1.9, -1.1)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.85, 1.9, -0.1), Vector3.new(2.85, 1.9, -1.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			GripDrop = 8.5,
		},
	},
	MET_KitChair_Pylon_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.400, 0.500, 3.400) },
			{ name = "Body_2", cf = CFrame.new(0, 9.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 17.500, 1.600) },
		},
		markers = {
			Cable_L = CFrame.lookAt(Vector3.new(-5, 20, 0), Vector3.new(-5, 20, -1)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 20, 0), Vector3.new(5, 20, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 20.0,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_Pylon_A_Look2 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 0.600, 2.800) },
			{ name = "Body_2", cf = CFrame.new(0, 9.375, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.240, 17.550, 1.240) },
		},
		markers = {
			Cable_L = CFrame.lookAt(Vector3.new(-5, 20, 0), Vector3.new(-5, 20, -1)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 20, 0), Vector3.new(5, 20, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 20.0,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_Pylon_A_Look1 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 9.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 19.200, 2.600) },
		},
		markers = {
			Cable_L = CFrame.lookAt(Vector3.new(-5, 20, 0), Vector3.new(-5, 20, -1)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 20, 0), Vector3.new(5, 20, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 20.0,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_StationBottom_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 1.000, 16.000) },
			{ name = "Body_2", cf = CFrame.new(11, 3.5, 2.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 7.000, 5.600) },
			{ name = "Body_3", cf = CFrame.new(0, 4.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 7.500, 1.300) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 9.7, 0),
			Cable_L = CFrame.lookAt(Vector3.new(-5, 9.7, -8), Vector3.new(-5, 9.7, -9)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 9.7, -8), Vector3.new(5, 9.7, -9)),
			Board = CFrame.lookAt(Vector3.new(5, 1, -0.5), Vector3.new(5, 1, -1.5)),
			Queue = CFrame.lookAt(Vector3.new(4.5, 0, 12), Vector3.new(4.5, 0, 11)),
			Sign = CFrame.lookAt(Vector3.new(0, 14.9, 8.1), Vector3.new(0, 14.9, 9.1)),
			Light_1 = CFrame.new(-7.4, 11.45, 7.55),
			Light_2 = CFrame.new(7.4, 11.45, 7.55),
			Light_3 = CFrame.new(12.9, 4.8, 5.85),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 9.7,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_StationBottom_A_Look2 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 1.000, 16.000) },
			{ name = "Body_2", cf = CFrame.new(11, 3.5, 2.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 7.000, 5.600) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 9.7, 0),
			Cable_L = CFrame.lookAt(Vector3.new(-5, 9.7, -8), Vector3.new(-5, 9.7, -9)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 9.7, -8), Vector3.new(5, 9.7, -9)),
			Board = CFrame.lookAt(Vector3.new(5, 1, -0.5), Vector3.new(5, 1, -1.5)),
			Queue = CFrame.lookAt(Vector3.new(4.5, 0, 12), Vector3.new(4.5, 0, 11)),
			Sign = CFrame.lookAt(Vector3.new(0, 14.9, 8.1), Vector3.new(0, 14.9, 9.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 9.7,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_StationBottom_A_Look1 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 1.000, 16.000) },
			{ name = "Body_2", cf = CFrame.new(11, 3.5, 2.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 7.000, 5.600) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 9.7, 0),
			Cable_L = CFrame.lookAt(Vector3.new(-5, 9.7, -8), Vector3.new(-5, 9.7, -9)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 9.7, -8), Vector3.new(5, 9.7, -9)),
			Board = CFrame.lookAt(Vector3.new(5, 1, -0.5), Vector3.new(5, 1, -1.5)),
			Queue = CFrame.lookAt(Vector3.new(4.5, 0, 12), Vector3.new(4.5, 0, 11)),
			Sign = CFrame.lookAt(Vector3.new(0, 14.3, 8.7), Vector3.new(0, 14.3, 9.7)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 9.7,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_StationTop_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 1.000, 12.000) },
			{ name = "Body_2", cf = CFrame.new(0, 4.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 7.500, 1.300) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 9.7, 0),
			Cable_L = CFrame.lookAt(Vector3.new(-5, 9.7, 6), Vector3.new(-5, 9.7, 7)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 9.7, 6), Vector3.new(5, 9.7, 7)),
			Unload = CFrame.lookAt(Vector3.new(5, 1, -1), Vector3.new(6, 1, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 13.9, 6.1), Vector3.new(0, 13.9, 7.1)),
			Light_1 = CFrame.new(-5.4, 10.45, 5.55),
			Light_2 = CFrame.new(5.4, 10.45, 5.55),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 9.7,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_StationTop_A_Look2 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 1.000, 12.000) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 9.7, 0),
			Cable_L = CFrame.lookAt(Vector3.new(-5, 9.7, 6), Vector3.new(-5, 9.7, 7)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 9.7, 6), Vector3.new(5, 9.7, 7)),
			Unload = CFrame.lookAt(Vector3.new(5, 1, -1), Vector3.new(6, 1, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 13.9, 6.1), Vector3.new(0, 13.9, 7.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 9.7,
			CableOffset = 5.0,
		},
	},
	MET_KitChair_StationTop_A_Look1 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 1.000, 12.000) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 9.7, 0),
			Cable_L = CFrame.lookAt(Vector3.new(-5, 9.7, 6), Vector3.new(-5, 9.7, 7)),
			Cable_R = CFrame.lookAt(Vector3.new(5, 9.7, 6), Vector3.new(5, 9.7, 7)),
			Unload = CFrame.lookAt(Vector3.new(5, 1, -1), Vector3.new(6, 1, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 13.3, 6.7), Vector3.new(0, 13.3, 7.7)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CableHeight = 9.7,
			CableOffset = 5.0,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit du télésiège (lot H)")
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
print(`[MET] kit du télésiège (lot H) : {done} modèle(s) finis`)
