--!strict
-- finish_kit_town_studio.luau : GÉNÉRÉ par tools/blender/model_kit_town.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- bâtiments du village (lot G)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitTown_Belfry", folder = "KitTown", x = 5.26, y = 10.02, z = 4.7, parts = 10 }
--   FinishImport { name = "MET_KitTown_Clock_Face", folder = "KitTown", x = 2.21, y = 2.3, z = 0.96, parts = 7 }
--   FinishImport { name = "MET_KitTown_Notice_Board", folder = "KitTown", x = 5, y = 6.42, z = 2.85, parts = 8 }
--   FinishImport { name = "MET_KitTown_Flag_Wall", folder = "KitTown", x = 0.6, y = 3.84, z = 6.97, parts = 4 }
--   FinishImport { name = "MET_KitTown_Perron_8", folder = "KitTown", x = 10.43, y = 5.7, z = 8.02, parts = 7 }
--   FinishImport { name = "MET_KitTown_Door_Double", folder = "KitTown", x = 5.2, y = 8.25, z = 1, parts = 5 }
--   FinishImport { name = "MET_KitTown_Wall_Stone_Shop", folder = "KitTown", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitTown_TownHall", folder = "KitTown", x = 30.97, y = 38.72, z = 26.85, parts = 30 }
--   FinishImport { name = "MET_KitTown_ShopChalet_A", folder = "KitTown", x = 27.9, y = 31.55, z = 24.48, parts = 24 }
--   FinishImport { name = "MET_KitTown_ShopChalet_B", folder = "KitTown", x = 23.5, y = 30.65, z = 24.48, parts = 26 }
--   FinishImport { name = "MET_KitTown_House_D", folder = "KitTown", x = 20.66, y = 20.65, z = 30.46, parts = 22 }
--   FinishImport { name = "MET_KitTown_House_E", folder = "KitTown", x = 27.5, y = 20.65, z = 22, parts = 22 }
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
	Stripe = { color = "C8282E", material = Enum.Material.Fabric },
	Pane = { color = "CFE3F0", material = Enum.Material.Glass },
	Oxblood = { color = "7B3328", material = Enum.Material.Wood },
	PaintFir = { color = "3C6B4E", material = Enum.Material.Wood },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	BlockDark = { color = "6B4528", material = Enum.Material.SmoothPlastic },
	BlockLight = { color = "8A5A34", material = Enum.Material.SmoothPlastic },
	BlockTimber = { color = "4A3020", material = Enum.Material.SmoothPlastic },
	BlockStone = { color = "8C8C88", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Cork = { color = "A8784A", material = Enum.Material.Fabric },
	BannerNavy = { color = "1E3A78", material = Enum.Material.Fabric },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitTown_Belfry = {
		colliders = {
		},
		markers = {
			Bell = CFrame.lookAt(Vector3.new(0, 6.15, 0), Vector3.new(0, 6.15, -1)),
			Top = CFrame.new(0, 9.6244, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_Clock_Face = {
		colliders = {
		},
		markers = {
			Clock = CFrame.lookAt(Vector3.new(0, 1.105, -0.45), Vector3.new(0, 1.105, -1.45)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_Notice_Board = {
		colliders = {
			{ name = "Board", cf = CFrame.new(0, 2.8, -0.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.500, 5.600, 0.750) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 3.45, -0.18), Vector3.new(0, 3.45, -1.18)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_Flag_Wall = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0.05, 0.5875, -2.0375), Vector3.new(1.05, 0.5875, -2.0375)),
			Sign_Back = CFrame.lookAt(Vector3.new(-0.05, 0.5875, -2.0375), Vector3.new(-1.05, 0.5875, -2.0375)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_Perron_8 = {
		colliders = {
			{ name = "Step_1", cf = CFrame.new(0, 0.25, -1.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.500, 3.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.5, -1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.000, 2.000) },
			{ name = "Step_3", cf = CFrame.new(0, 0.75, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.500, 1.000) },
			{ name = "Rail_L", cf = CFrame.new(-4.35, 2.5, -1.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 5.000, 3.300) },
			{ name = "Rail_R", cf = CFrame.new(4.35, 2.5, -1.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 5.000, 3.300) },
		},
		markers = {
			Top = CFrame.lookAt(Vector3.new(0, 1.5, -0.5), Vector3.new(0, 1.5, -1.5)),
			Bottom = CFrame.lookAt(Vector3.new(0, 0, -3.6), Vector3.new(0, 0, -2.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_Door_Double = {
		colliders = {
		},
		markers = {
			Door = CFrame.lookAt(Vector3.new(0, 0, -0.6), Vector3.new(0, 0, -1.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_Wall_Stone_Shop = {
		colliders = {
			{ name = "Wall", cf = CFrame.new(0, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 10.000, 1.000) },
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_TownHall = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 10.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 21.500, 16.000) },
			{ name = "Balcony", cf = CFrame.new(0, 11.1, -10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 4.000) },
			{ name = "BalconyRail", cf = CFrame.new(0, 13.25, -11.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.500, 0.500) },
			{ name = "Step_1", cf = CFrame.new(0, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.500, 3.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.000, 2.000) },
			{ name = "Step_3", cf = CFrame.new(0, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.500, 1.000) },
			{ name = "PerronRail_L", cf = CFrame.new(-4.35, 2.5, -9.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 5.000, 3.300) },
			{ name = "PerronRail_R", cf = CFrame.new(4.35, 2.5, -9.65, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 5.000, 3.300) },
			{ name = "Notice", cf = CFrame.new(-8.5, 2.8, -12.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.500, 5.600, 0.750) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 0, -11.6), Vector3.new(0, 0, -12.6)),
			StoreyBase = CFrame.lookAt(Vector3.new(0, 21.5, 0), Vector3.new(0, 21.5, -1)),
			Smoke_1 = CFrame.lookAt(Vector3.new(6, 29.9, 4), Vector3.new(6, 30.9, 4)),
			Clock = CFrame.lookAt(Vector3.new(0, 27.45, -8.45), Vector3.new(0, 27.45, -9.45)),
			Bell = CFrame.lookAt(Vector3.new(0, 34.85, -2.5), Vector3.new(0, 34.85, -3.5)),
			Notice = CFrame.lookAt(Vector3.new(-8.5, 3.45, -12.18), Vector3.new(-8.5, 3.45, -13.18)),
			Balcony = CFrame.lookAt(Vector3.new(0, 11.5, -10), Vector3.new(0, 11.5, -11)),
			Lights_1 = CFrame.new(-3.3, 6.75, -9),
			Lights_2 = CFrame.new(3.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_ShopChalet_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 10.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 21.500, 16.000) },
			{ name = "Balcony", cf = CFrame.new(0, 11.1, -10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 0.800, 4.000) },
			{ name = "BalconyRail", cf = CFrame.new(0, 13.25, -11.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 3.500, 0.500) },
			{ name = "Step_1_50", cf = CFrame.new(0, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2_50", cf = CFrame.new(0, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3_50", cf = CFrame.new(0, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 0, -11.4), Vector3.new(0, 0, -12.4)),
			StoreyBase = CFrame.lookAt(Vector3.new(0, 21.5, 0), Vector3.new(0, 21.5, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 10.55, -8.33), Vector3.new(0, 10.55, -9.33)),
			Display_1 = CFrame.lookAt(Vector3.new(-8, 3.35, -7.2), Vector3.new(-8, 3.35, -8.2)),
			Display_2 = CFrame.lookAt(Vector3.new(8, 3.35, -7.2), Vector3.new(8, 3.35, -8.2)),
			Balcony = CFrame.lookAt(Vector3.new(0, 11.5, -10), Vector3.new(0, 11.5, -11)),
			Smoke_1 = CFrame.lookAt(Vector3.new(-5, 29.9, 3), Vector3.new(-5, 30.9, 3)),
			Lights_1 = CFrame.new(-3.3, 6.75, -9),
			Lights_2 = CFrame.new(3.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_ShopChalet_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 10.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 21.500, 16.000) },
			{ name = "Balcony", cf = CFrame.new(2, 11.1, -10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 4.000) },
			{ name = "BalconyRail", cf = CFrame.new(2, 13.25, -11.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.500, 0.500) },
			{ name = "Step_1_52", cf = CFrame.new(2, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2_52", cf = CFrame.new(2, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3_52", cf = CFrame.new(2, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(2, 0, -11.4), Vector3.new(2, 0, -12.4)),
			StoreyBase = CFrame.lookAt(Vector3.new(0, 21.5, 0), Vector3.new(0, 21.5, -1)),
			Sign = CFrame.lookAt(Vector3.new(7.31, 8.1, -9.8), Vector3.new(8.31, 8.1, -9.8)),
			Sign_B = CFrame.lookAt(Vector3.new(7.09, 8.1, -9.8), Vector3.new(6.09, 8.1, -9.8)),
			Display_1 = CFrame.lookAt(Vector3.new(-6, 3.35, -7.2), Vector3.new(-6, 3.35, -8.2)),
			Balcony = CFrame.lookAt(Vector3.new(2, 11.5, -10), Vector3.new(2, 11.5, -11)),
			Smoke_1 = CFrame.lookAt(Vector3.new(-5, 29.9, 2), Vector3.new(-5, 30.9, 2)),
			Lights_1 = CFrame.new(5.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_House_D = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 11.500, 16.000) },
			{ name = "Post_W", cf = CFrame.new(0.4, 4, -14, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 8.000, 1.200) },
			{ name = "Post_E", cf = CFrame.new(7.6, 4, -14, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 8.000, 1.200) },
			{ name = "Step_1_54", cf = CFrame.new(4, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2_54", cf = CFrame.new(4, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3_54", cf = CFrame.new(4, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
			{ name = "Woodpile", cf = CFrame.new(-9.1, 0.9, 2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 1.800, 4.400) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(4, 0, -11.4), Vector3.new(4, 0, -12.4)),
			StoreyBase = CFrame.lookAt(Vector3.new(0, 11.5, 0), Vector3.new(0, 11.5, -1)),
			Smoke_1 = CFrame.lookAt(Vector3.new(-3.5, 19.9, 3), Vector3.new(-3.5, 20.9, 3)),
			Lights_1 = CFrame.new(0.7, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitTown_House_E = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 11.500, 16.000) },
			{ name = "Step_1_50", cf = CFrame.new(0, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2_50", cf = CFrame.new(0, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3_50", cf = CFrame.new(0, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 0, -11.4), Vector3.new(0, 0, -12.4)),
			StoreyBase = CFrame.lookAt(Vector3.new(0, 11.5, 0), Vector3.new(0, 11.5, -1)),
			Garden = CFrame.lookAt(Vector3.new(0, 0, -15), Vector3.new(0, 0, -16)),
			Smoke_1 = CFrame.lookAt(Vector3.new(6, 19.9, 2), Vector3.new(6, 20.9, 2)),
			Lights_1 = CFrame.new(3.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition bâtiments du village (lot G)")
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
print(`[MET] bâtiments du village (lot G) : {done} modèle(s) finis`)
