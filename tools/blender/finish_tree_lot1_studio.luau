--!strict
-- finish_tree_lot1_studio.luau : GÉNÉRÉ par tools/blender/model_tree_lot1.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- arbre v2 lot 1
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Tree_EmileBus", folder = "Tree", x = 9.42, y = 12.75, z = 32, parts = 11 }
--   FinishImport { name = "MET_Tree_Coach", folder = "Tree", x = 10.22, y = 13.7, z = 40, parts = 9 }
--   FinishImport { name = "MET_Tree_ShuttleBus", folder = "Tree", x = 10.32, y = 11.4, z = 34, parts = 9 }
--   FinishImport { name = "MET_Tree_Minibus", folder = "Tree", x = 8.62, y = 10, z = 19.04, parts = 9 }
--   FinishImport { name = "MET_Tree_RushLever", folder = "Tree", x = 1.78, y = 7.23, z = 2.95, parts = 8 }
--   FinishImport { name = "MET_Tree_Beacon", folder = "Tree", x = 1, y = 1.74, z = 1, parts = 3 }
--   FinishImport { name = "MET_Tree_PisteLamp", folder = "Tree", x = 1.9, y = 17, z = 6.24, parts = 6 }
--   FinishImport { name = "MET_Tree_CounterBell", folder = "Tree", x = 1.4, y = 8.25, z = 5.62, parts = 8 }
--   FinishImport { name = "MET_Tree_TouristKiosk", folder = "Tree", x = 9.9, y = 18.6, z = 9.1, parts = 15 }
--   FinishImport { name = "MET_Tree_TicketKiosks", folder = "Tree", x = 5.5, y = 5.42, z = 1.74, parts = 11 }
--   FinishImport { name = "MET_Tree_DishBoard", folder = "Tree", x = 4.7, y = 7.85, z = 1.8, parts = 9 }
--   FinishImport { name = "MET_Tree_MulledCauldron", folder = "Tree", x = 8.4, y = 7.7, z = 5.2, parts = 13 }
--   FinishImport { name = "MET_Tree_SnowCannon", folder = "Tree", x = 7.26, y = 9.41, z = 7.49, parts = 13 }
--   FinishImport { name = "MET_Tree_ViewTable", folder = "Tree", x = 4.27, y = 4.46, z = 3.87, parts = 7 }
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
	CarBlue = { color = "2C5AA0", material = Enum.Material.SmoothPlastic },
	Screen = { color = "8FD3F5", material = Enum.Material.Neon },
	Chalk = { color = "2E3833", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Tree_EmileBus = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 5.95, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 10.500, 32.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(5.5, 0, -6.3), Vector3.new(6.5, 0, -6.3)),
			Lights_FL = CFrame.lookAt(Vector3.new(-3.1, 4.7, -13.9), Vector3.new(-3.1, 4.7, -14.9)),
			Lights_FR = CFrame.lookAt(Vector3.new(3.1, 4.7, -13.9), Vector3.new(3.1, 4.7, -14.9)),
			Exhaust = CFrame.lookAt(Vector3.new(-2.5, 1.57, 16), Vector3.new(-2.5, 1.57, 17)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 16,
		},
	},
	MET_Tree_Coach = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 6.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.800, 11.900, 40.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(5.9, 0, -17.95), Vector3.new(6.9, 0, -17.95)),
			Lights_FL = CFrame.lookAt(Vector3.new(-3.4, 2.8, -19.8), Vector3.new(-3.4, 2.8, -20.8)),
			Lights_FR = CFrame.lookAt(Vector3.new(3.4, 2.8, -19.8), Vector3.new(3.4, 2.8, -20.8)),
			Exhaust = CFrame.lookAt(Vector3.new(-3, 1.35, 20.05), Vector3.new(-3, 1.35, 21.05)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 20,
		},
	},
	MET_Tree_ShuttleBus = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 5.55, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.600, 9.700, 34.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(5.8, 0, -14.55), Vector3.new(6.8, 0, -14.55)),
			Lights_FL = CFrame.lookAt(Vector3.new(-3.3, 2.3, -16.8), Vector3.new(-3.3, 2.3, -17.8)),
			Lights_FR = CFrame.lookAt(Vector3.new(3.3, 2.3, -16.8), Vector3.new(3.3, 2.3, -17.8)),
			Exhaust = CFrame.lookAt(Vector3.new(-3, 1.15, 17.05), Vector3.new(-3, 1.15, 18.05)),
			Door_2 = CFrame.lookAt(Vector3.new(5.8, 0, 0), Vector3.new(6.8, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 17,
		},
	},
	MET_Tree_Minibus = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 4.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.200, 8.100, 19.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(5.1, 0, -2.4), Vector3.new(6.1, 0, -2.4)),
			Lights_FL = CFrame.lookAt(Vector3.new(-2, 3.8, -9.3), Vector3.new(-2, 3.8, -10.3)),
			Lights_FR = CFrame.lookAt(Vector3.new(2, 3.8, -9.3), Vector3.new(2, 3.8, -10.3)),
			Exhaust = CFrame.lookAt(Vector3.new(-2.2, 1.25, 9.55), Vector3.new(-2.2, 1.25, 10.55)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 9.5,
		},
	},
	MET_Tree_RushLever = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 2.54, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.700, 5.080, 1.600) },
		},
		markers = {
			LeverPivot = CFrame.lookAt(Vector3.new(0, 3.95, -0.72), Vector3.new(1, 3.95, -0.72)),
			LeverTip = CFrame.new(0, 5.4, -1.27),
			Beacon_1 = CFrame.new(0.55, 6.8, 0.2),
			Prompt = CFrame.lookAt(Vector3.new(0, 0, -2.3), Vector3.new(0, 0, -1.3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_Beacon = {
		colliders = {
		},
		markers = {
			Beacon_1 = CFrame.new(0, 1.25, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_PisteLamp = {
		colliders = {
			{ name = "Mast", cf = CFrame.new(0, 8.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 16.800, 0.700) },
		},
		markers = {
			Light_1 = CFrame.lookAt(Vector3.new(0, 15.5, -2.55), Vector3.new(0, 14.5, -2.9)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_CounterBell = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 3.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 7.600, 1.200) },
		},
		markers = {
			BellPivot = CFrame.lookAt(Vector3.new(0, 7.05, -1.8), Vector3.new(1, 7.05, -1.8)),
			Ring_1 = CFrame.new(0, 6.45, -1.8),
			Prompt = CFrame.lookAt(Vector3.new(0, 0, -3.2), Vector3.new(0, 0, -2.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_TouristKiosk = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 3.8, 0.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.200, 7.600, 6.100) },
			{ name = "Counter", cf = CFrame.new(0, 1.925, -3.125, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.400, 3.850, 0.450) },
			{ name = "Pole", cf = CFrame.new(-4.3, 9.1, 2.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 18.200, 0.500) },
		},
		markers = {
			Light_1 = CFrame.new(2.85, 4.65, -3.95),
			Visitor = CFrame.lookAt(Vector3.new(0, 0, -4.6), Vector3.new(0, 0, -3.6)),
			Flag_1 = CFrame.new(-4.3, 18.2, 2.3),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_TicketKiosks = {
		colliders = {
			{ name = "Kiosk1", cf = CFrame.new(-1.8, 2.61, -0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 5.220, 1.600) },
			{ name = "Kiosk2", cf = CFrame.new(1.8, 2.61, -0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 5.220, 1.600) },
		},
		markers = {
			Screen_1 = CFrame.lookAt(Vector3.new(-1.8, 3.86, -0.76), Vector3.new(-1.8, 4.1188, -1.7259)),
			Visitor_1 = CFrame.lookAt(Vector3.new(-1.8, 0, -2.2), Vector3.new(-1.8, 0, -1.2)),
			Screen_2 = CFrame.lookAt(Vector3.new(1.8, 3.86, -0.76), Vector3.new(1.8, 4.1188, -1.7259)),
			Visitor_2 = CFrame.lookAt(Vector3.new(1.8, 0, -2.2), Vector3.new(1.8, 0, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_DishBoard = {
		colliders = {
			{ name = "Board", cf = CFrame.new(0, 3.5, 0.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 7.000, 1.500) },
		},
		markers = {
			Board = CFrame.lookAt(Vector3.new(0, 3.35, -0.2), Vector3.new(0, 3.35, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_MulledCauldron = {
		colliders = {
			{ name = "Pot", cf = CFrame.new(0, 1.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 3.200, 2.800) },
			{ name = "Table", cf = CFrame.new(3.2, 1.375, 0.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 2.750, 1.400) },
			{ name = "Post1", cf = CFrame.new(-3.9, 3.7, -1.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 7.400, 0.300) },
			{ name = "Post2", cf = CFrame.new(3.9, 3.7, -1.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 7.400, 0.300) },
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(0, 3.3, 0), Vector3.new(0, 4.3, 0)),
			Fire_1 = CFrame.new(0, 0.4, 0),
			Garland_1 = CFrame.new(0, 5.792, -1.6),
			Server = CFrame.lookAt(Vector3.new(0, 0, 2.6), Vector3.new(0, 0, 1.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_SnowCannon = {
		colliders = {
			{ name = "Tower", cf = CFrame.new(0, 2.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 4.800, 5.800) },
			{ name = "Head", cf = CFrame.new(0, 7.1, -0.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.800, 4.600, 5.600) },
		},
		markers = {
			HeadPivot = CFrame.lookAt(Vector3.new(0, 4.8, 0), Vector3.new(0, 4.8, -1)),
			Nozzle = CFrame.lookAt(Vector3.new(0, 8.0782, -3.091), Vector3.new(0, 8.337, -4.0569)),
			FanAxis = CFrame.lookAt(Vector3.new(0, 7.9178, -2.4921), Vector3.new(0, 8.1766, -3.458)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_ViewTable = {
		colliders = {
			{ name = "Table", cf = CFrame.new(0, 2.1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.400, 4.200, 3.400) },
		},
		markers = {
			Viewer = CFrame.lookAt(Vector3.new(0, 0, -3), Vector3.new(0, 0, -2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition arbre v2 lot 1")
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
print(`[MET] arbre v2 lot 1 : {done} modèle(s) finis`)
