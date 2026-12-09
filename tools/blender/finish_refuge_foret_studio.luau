--!strict
-- finish_refuge_foret_studio.luau : GÉNÉRÉ par tools/blender/model_refuge_foret.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- refuge de la forêt (chalet 2)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Refuge_01_Foundation", folder = "Buildings", x = 72, y = 58, z = 56, parts = 9 }
--   FinishImport { name = "MET_Refuge_02_LogWalls", folder = "Buildings", x = 72, y = 58, z = 56, parts = 14 }
--   FinishImport { name = "MET_Refuge_03_Roof", folder = "Buildings", x = 72, y = 58, z = 56, parts = 9 }
--   FinishImport { name = "MET_Refuge_04_CommonRoom", folder = "Buildings", x = 72, y = 58, z = 56, parts = 11 }
--   FinishImport { name = "MET_Refuge_05_SnowshoeRelay", folder = "Buildings", x = 72, y = 58, z = 56, parts = 12 }
--   FinishImport { name = "MET_Refuge_06_Kennel", folder = "Buildings", x = 72, y = 58, z = 56, parts = 13 }
--   FinishImport { name = "MET_Chalet_TrailPost", folder = "Buildings", x = 8.4, y = 9.9, z = 5, parts = 9 }
--   FinishImport { name = "MET_Refuge_LogPile", folder = "Buildings", x = 14.28, y = 3.35, z = 4, parts = 4 }
--   FinishImport { name = "MET_Refuge_Style_Trapper", folder = "Buildings", x = 72, y = 58, z = 56, parts = 12 }
--   FinishImport { name = "MET_Refuge_Style_GrandLodge", folder = "Buildings", x = 72, y = 58, z = 56, parts = 7 }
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
	Hide = { color = "B48A5E", material = Enum.Material.Leather },
	Fur = { color = "6E5A46", material = Enum.Material.Fabric },
	Bone = { color = "D8CBB0", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Straw = { color = "C9A45E", material = Enum.Material.Fabric },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Refuge_01_Foundation = {
		colliders = {
			{ name = "Base", cf = CFrame.new(0, 1.8, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(52.800, 3.600, 34.800) },
			{ name = "Porch", cf = CFrame.new(0, 1.8, -16.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(22.000, 3.600, 5.900) },
			{ name = "Step_1", cf = CFrame.new(0, 1.35, -19.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 2.700, 1.100) },
			{ name = "Step_2", cf = CFrame.new(0, 0.9, -20.95, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.800, 1.100) },
			{ name = "Step_3", cf = CFrame.new(0, 0.45, -22.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.900, 1.100) },
			{ name = "Cheek_L", cf = CFrame.new(-4, 1.6, -20.95, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 3.200, 3.300) },
			{ name = "Cheek_R", cf = CFrame.new(4, 1.6, -20.95, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 3.200, 3.300) },
		},
		markers = {
			Scaffold_1 = CFrame.lookAt(Vector3.new(-14, 0, 23.4), Vector3.new(-14, 0, 22.4)),
			Scaffold_2 = CFrame.lookAt(Vector3.new(12, 0, 23.4), Vector3.new(12, 0, 22.4)),
			Scaffold_3 = CFrame.lookAt(Vector3.new(-28.4, 0, 8), Vector3.new(-27.4, 0, 8)),
			Scaffold_4 = CFrame.lookAt(Vector3.new(19, 0, -15.4), Vector3.new(19, 0, -14.4)),
			Piles_1 = CFrame.lookAt(Vector3.new(-20, 0, -21), Vector3.new(-20, 0, -22)),
			Piles_2 = CFrame.lookAt(Vector3.new(20.5, 0, -21.5), Vector3.new(20.5, 0, -22.5)),
			Plate_1 = CFrame.lookAt(Vector3.new(-8, 0, -25), Vector3.new(-8, 0, -26)),
			Plate_2 = CFrame.lookAt(Vector3.new(8, 0, -25), Vector3.new(8, 0, -26)),
			TrailPost = CFrame.lookAt(Vector3.new(-30, 0, -20), Vector3.new(-30, 0, -21)),
			Door = CFrame.lookAt(Vector3.new(0, 0, -21), Vector3.new(0, 0, -22)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 1,
		},
	},
	MET_Refuge_02_LogWalls = {
		colliders = {
			{ name = "Wall_F_L", cf = CFrame.new(-14.375, 13.5, -12.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(23.250, 19.800, 1.360) },
			{ name = "Wall_F_R", cf = CFrame.new(14.375, 13.5, -12.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(23.250, 19.800, 1.360) },
			{ name = "Wall_F_Top", cf = CFrame.new(0, 17.1, -12.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.500, 12.600, 1.360) },
			{ name = "Wall_B", cf = CFrame.new(0, 13.5, 20.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(52.000, 19.800, 1.360) },
			{ name = "Wall_L", cf = CFrame.new(-25.32, 13.5, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.360, 19.800, 34.000) },
			{ name = "Wall_R", cf = CFrame.new(25.32, 13.5, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.360, 19.800, 34.000) },
			{ name = "Loft_A", cf = CFrame.new(-5.32, 13, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(38.640, 1.200, 31.280) },
			{ name = "Loft_B", cf = CFrame.new(19.32, 13, 1.88, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.640, 1.200, 27.040) },
			{ name = "PorchPost_L", cf = CFrame.new(-10.4, 7.6, -18.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 8.000, 0.900) },
			{ name = "PorchPost_R", cf = CFrame.new(10.4, 7.6, -18.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 8.000, 0.900) },
			{ name = "PorchRoof_L", cf = CFrame.new(-6.1, 16.091, -16.2, 0.8192, -0.5736, 0, 0.5736, 0.8192, 0, 0, 0, 1), size = Vector3.new(14.893, 0.800, 8.000) },
			{ name = "PorchRoof_R", cf = CFrame.new(6.1, 16.091, -16.2, 0.8192, 0.5736, 0, -0.5736, 0.8192, 0, 0, 0, 1), size = Vector3.new(14.893, 0.800, 8.000) },
		},
		markers = {
			Lights_1 = CFrame.new(-3.9, 6.8, -14.05),
			Lights_2 = CFrame.new(3.9, 6.8, -14.05),
			Door_1 = CFrame.lookAt(Vector3.new(0, 3.6, -14.2), Vector3.new(0, 3.6, -15.2)),
			Sign = CFrame.lookAt(Vector3.new(0, 16, -19.3), Vector3.new(0, 16, -20.3)),
			Inside = CFrame.lookAt(Vector3.new(0, 3.6, -9), Vector3.new(0, 3.6, -8)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 2,
		},
	},
	MET_Refuge_03_Roof = {
		colliders = {
			{ name = "Roof_B", cf = CFrame.new(0, 30.4829, 13.8, 1, 0, 0, 0, 0.7431, -0.6691, 0, 0.6691, 0.7431), size = Vector3.new(58.000, 1.200, 26.374) },
			{ name = "Roof_F", cf = CFrame.new(0, 30.4829, -5.8, 1, 0, 0, 0, 0.7431, 0.6691, 0, -0.6691, 0.7431), size = Vector3.new(58.000, 1.200, 26.374) },
			{ name = "Chimney", cf = CFrame.new(5, 35.2, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.400, 18.400, 3.400) },
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(5, 45.2, 4), Vector3.new(5, 46.2, 4)),
			RoofTop = CFrame.lookAt(Vector3.new(0, 40.8599, 4), Vector3.new(0, 40.8599, 3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 3,
		},
	},
	MET_Refuge_04_CommonRoom = {
		colliders = {
			{ name = "Stove", cf = CFrame.new(5, 6.85, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 6.500, 5.200) },
			{ name = "StoveBench_L", cf = CFrame.new(1.4, 4.575, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.950, 5.200) },
			{ name = "StoveBench_R", cf = CFrame.new(8.6, 4.575, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.950, 5.200) },
			{ name = "Flue", cf = CFrame.new(5, 18.25, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 16.300, 2.600) },
			{ name = "Counter", cf = CFrame.new(-16, 5.425, 16.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.600, 3.650, 2.450) },
			{ name = "Stairs", cf = CFrame.new(16.8, 7.9, 17.9, 0.7704, -0.6376, 0, 0.6376, 0.7704, 0, 0, 0, 1), size = Vector3.new(15.057, 1.000, 3.400) },
		},
		markers = {
			Lights_1 = CFrame.new(-14, 8.85, -2),
			Lights_2 = CFrame.new(-14, 8.85, 8),
			Lights_3 = CFrame.new(16, 8.85, -3),
			Hearth = CFrame.lookAt(Vector3.new(5, 5.7, 1.4), Vector3.new(5, 5.7, 0.4)),
			Host = CFrame.lookAt(Vector3.new(-16, 3.6, 18.4), Vector3.new(-16, 3.6, 17.4)),
			Counter = CFrame.lookAt(Vector3.new(-16, 3.6, 13.9), Vector3.new(-16, 3.6, 14.9)),
			StairTop = CFrame.lookAt(Vector3.new(21.6, 13.6, 17.9), Vector3.new(22.6, 13.6, 17.9)),
			Spawn_Inside = CFrame.lookAt(Vector3.new(0, 3.6, -6), Vector3.new(0, 3.6, -5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 4,
		},
	},
	MET_Refuge_05_SnowshoeRelay = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(-30.7, 0.4, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.600, 0.800, 20.000) },
			{ name = "Post_1", cf = CFrame.new(-34.4, 5.1, 13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 8.600, 0.900) },
			{ name = "Post_2", cf = CFrame.new(-34.4, 5.1, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 8.600, 0.900) },
			{ name = "Post_3", cf = CFrame.new(-34.4, 5.1, -5.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 8.600, 0.900) },
			{ name = "Counter", cf = CFrame.new(-32.55, 2.6, 7.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.300, 3.600, 7.100) },
			{ name = "Bench", cf = CFrame.new(-28.2, 1.825, 9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 2.050, 7.000) },
			{ name = "Roof", cf = CFrame.new(-30.65, 12.1647, 4, 0.9437, -0.3308, 0, 0.3308, 0.9437, 0, 0, 0, 1), size = Vector3.new(10.491, 0.800, 21.800) },
		},
		markers = {
			Clerk = CFrame.lookAt(Vector3.new(-30, 0.8, 7.8), Vector3.new(-31, 0.8, 7.8)),
			Queue = CFrame.lookAt(Vector3.new(-35.2, 0, 7.8), Vector3.new(-34.2, 0, 7.8)),
			Trailhead = CFrame.lookAt(Vector3.new(-34, 0, -13), Vector3.new(-34.7, 0, -13.7)),
			Sign = CFrame.lookAt(Vector3.new(-35.2, 6.8, 4), Vector3.new(-36.2, 6.8, 4)),
			Lights_1 = CFrame.new(-35.3, 7.6, -5.4),
			Rack = CFrame.lookAt(Vector3.new(-26.65, 5, -1.4), Vector3.new(-27.65, 5, -1.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 5,
		},
	},
	MET_Refuge_06_Kennel = {
		colliders = {
			{ name = "Niche_1", cf = CFrame.new(33.4, 2.15, 23, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 4.300, 3.200) },
			{ name = "Niche_2", cf = CFrame.new(33.4, 2.15, 16.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 4.300, 3.200) },
			{ name = "Niche_3", cf = CFrame.new(33.4, 2.15, 10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 4.300, 3.200) },
			{ name = "Niche_4", cf = CFrame.new(33.4, 2.15, 3.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 4.300, 3.200) },
			{ name = "Sled", cf = CFrame.new(31.2, 0.7, -6.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 1.400, 6.400) },
			{ name = "Sign", cf = CFrame.new(33.6, 2.4, -9.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 4.800, 0.500) },
			{ name = "Barrel", cf = CFrame.new(35, 1, 26.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 2.000, 1.600) },
			{ name = "Straw", cf = CFrame.new(29.2, 0.65, 26.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 1.300, 1.600) },
			{ name = "Stake_1", cf = CFrame.new(29.6, 1.6, 25.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.200, 0.500) },
			{ name = "Stake_2", cf = CFrame.new(29.6, 1.6, 17, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.200, 0.500) },
			{ name = "Stake_3", cf = CFrame.new(29.6, 1.6, 8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.200, 0.500) },
			{ name = "Stake_4", cf = CFrame.new(29.6, 1.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.200, 0.500) },
			{ name = "Stake_5", cf = CFrame.new(29.6, 1.6, -6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.200, 0.500) },
		},
		markers = {
			Dog_1 = CFrame.lookAt(Vector3.new(30.5, 0, 23.3), Vector3.new(29.5, 0, 23.3)),
			Dog_2 = CFrame.lookAt(Vector3.new(29.95, 0, 15.6), Vector3.new(28.95, 0, 15.6)),
			Dog_3 = CFrame.lookAt(Vector3.new(30.5, 0, 10.3), Vector3.new(29.5, 0, 10.3)),
			Dog_4 = CFrame.lookAt(Vector3.new(29.95, 0, 3.8), Vector3.new(28.95, 0, 3.8)),
			Dog_5 = CFrame.lookAt(Vector3.new(30.4, 0, 19.5), Vector3.new(30.4, 0, 18.5)),
			Dog_6 = CFrame.lookAt(Vector3.new(30.4, 0, 13), Vector3.new(30.4, 0, 12)),
			Dog_7 = CFrame.lookAt(Vector3.new(30.4, 0, 6.75), Vector3.new(30.4, 0, 5.75)),
			Dog_8 = CFrame.lookAt(Vector3.new(30.4, 0, -0.75), Vector3.new(30.4, 0, -1.75)),
			Sled = CFrame.lookAt(Vector3.new(31.2, 0, -6.4), Vector3.new(31.2, 0, -7.4)),
			RideStart = CFrame.lookAt(Vector3.new(31.2, 0, -14), Vector3.new(31.2, 0, -15)),
			Musher = CFrame.lookAt(Vector3.new(33.6, 0, -3), Vector3.new(33.6, 0, -4)),
			Sign = CFrame.lookAt(Vector3.new(33.6, 3.6, -9.85), Vector3.new(33.6, 3.6, -10.85)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 6,
		},
	},
	MET_Chalet_TrailPost = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 9.000, 1.000) },
			{ name = "Base", cf = CFrame.new(0, 0.35, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 0.700, 3.000) },
		},
		markers = {
			Teleport = CFrame.lookAt(Vector3.new(0, 0, -3.2), Vector3.new(0, 0, -4.2)),
			Light = CFrame.new(-1.6, 6.2, 0),
			Sign = CFrame.lookAt(Vector3.new(2, 6.9, -0.12), Vector3.new(2, 6.9, -1.12)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Piece = 7,
		},
	},
	MET_Refuge_LogPile = {
		colliders = {
			{ name = "Pile", cf = CFrame.new(0, 1.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(13.600, 3.300, 3.800) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
		},
	},
	MET_Refuge_Style_Trapper = {
		colliders = {
			{ name = "Bench", cf = CFrame.new(-5.8, 4.575, -14.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 1.950, 1.000) },
			{ name = "Barrel", cf = CFrame.new(5.4, 4.6, -14.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 2.000, 1.600) },
			{ name = "Wood_L", cf = CFrame.new(-19, 1.3, -14.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.600, 1.600) },
			{ name = "Wood_R", cf = CFrame.new(19, 1.3, -14.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.600, 1.600) },
		},
		markers = {
			Lamp_1 = CFrame.new(-10.4, 9.9, -19.2),
			Lamp_2 = CFrame.new(10.4, 9.9, -19.2),
			Lamp_3 = CFrame.new(-25.2, 9.3, -14),
			Lamp_4 = CFrame.new(25.2, 9.3, -14),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Style = "Trapper",
		},
	},
	MET_Refuge_Style_GrandLodge = {
		colliders = {
			{ name = "Wall_F", cf = CFrame.new(0, 28.2, -12.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(52.000, 9.600, 1.360) },
			{ name = "Wall_B", cf = CFrame.new(0, 28.2, 20.32, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(52.000, 9.600, 1.360) },
			{ name = "Wall_L", cf = CFrame.new(-25.32, 28.2, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.360, 9.600, 34.000) },
			{ name = "Wall_R", cf = CFrame.new(25.32, 28.2, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.360, 9.600, 34.000) },
			{ name = "Floor_Up", cf = CFrame.new(0, 23.4, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(49.280, 0.400, 31.280) },
			{ name = "Bal_F", cf = CFrame.new(0, 23.55, -14.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(58.400, 0.900, 3.200) },
			{ name = "Bal_B", cf = CFrame.new(0, 23.55, 22.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(58.400, 0.900, 3.200) },
			{ name = "Bal_L", cf = CFrame.new(-27.6, 23.55, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.900, 34.000) },
			{ name = "Bal_R", cf = CFrame.new(27.6, 23.55, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.900, 34.000) },
			{ name = "Rail_F", cf = CFrame.new(0, 25.675, -15.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(58.000, 3.350, 0.600) },
			{ name = "Rail_B", cf = CFrame.new(0, 25.675, 23.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(58.000, 3.350, 0.600) },
			{ name = "Rail_L", cf = CFrame.new(-28.7, 25.675, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.350, 40.000) },
			{ name = "Rail_R", cf = CFrame.new(28.7, 25.675, 4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.350, 40.000) },
		},
		markers = {
			BayGlow = CFrame.lookAt(Vector3.new(0, 28.4, -12.4), Vector3.new(0, 28.4, -13.4)),
			Balcony_F = CFrame.lookAt(Vector3.new(0, 24, -14.6), Vector3.new(0, 24, -15.6)),
			Balcony_L = CFrame.lookAt(Vector3.new(-27.6, 24, 4), Vector3.new(-28.6, 24, 4)),
			Balcony_R = CFrame.lookAt(Vector3.new(27.6, 24, 4), Vector3.new(28.6, 24, 4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Refuge",
			Style = "GrandLodge",
			RoofLift = 9.6,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition refuge de la forêt (chalet 2)")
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
print(`[MET] refuge de la forêt (chalet 2) : {done} modèle(s) finis`)
