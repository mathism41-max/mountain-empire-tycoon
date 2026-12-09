--!strict
-- finish_lac_gele_studio.luau : GÉNÉRÉ par tools/blender/model_lac_gele.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- chalet du lac gelé (chalet 3)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_LakeChalet_01_Stilts", folder = "Buildings", x = 84, y = 60, z = 64, parts = 8 }
--   FinishImport { name = "MET_LakeChalet_02_Walls", folder = "Buildings", x = 84, y = 60, z = 64, parts = 11 }
--   FinishImport { name = "MET_LakeChalet_03_Roof", folder = "Buildings", x = 84, y = 60, z = 64, parts = 8 }
--   FinishImport { name = "MET_LakeChalet_04_Pontoon", folder = "Buildings", x = 84, y = 60, z = 64, parts = 11 }
--   FinishImport { name = "MET_LakeChalet_05_FishingHuts", folder = "Buildings", x = 84, y = 60, z = 64, parts = 12 }
--   FinishImport { name = "MET_LakeChalet_06_Salon", folder = "Buildings", x = 84, y = 60, z = 64, parts = 12 }
--   FinishImport { name = "MET_LakeChalet_Style_GlassHouse", folder = "Buildings", x = 84, y = 60, z = 64, parts = 9 }
--   FinishImport { name = "MET_LakeChalet_Style_Manor", folder = "Buildings", x = 84, y = 60, z = 64, parts = 11 }
--   FinishImport { name = "MET_KitIn_Fireplace_Hanging", folder = "KitInterior", x = 5.2, y = 10, z = 5.2, parts = 4 }
--   FinishImport { name = "MET_KitIn_Chandelier_Crystal", folder = "KitInterior", x = 4.83, y = 4.9, z = 4.83, parts = 6 }
--   FinishImport { name = "MET_KitIn_Oars_Net", folder = "KitInterior", x = 7.69, y = 6.09, z = 1.11, parts = 6 }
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
	Pane = { color = "CFE3F0", material = Enum.Material.Glass },
	Oxblood = { color = "7B3328", material = Enum.Material.Wood },
	PaintFir = { color = "3C6B4E", material = Enum.Material.Wood },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	Crystal = { color = "E4F1FA", material = Enum.Material.Glass },
	RugRed = { color = "7E2E28", material = Enum.Material.Fabric },
	Float = { color = "C8282E", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_LakeChalet_01_Stilts = {
		colliders = {
			{ name = "Platform", cf = CFrame.new(0, 5.4, -0.375, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(57.200, 2.000, 40.750) },
			{ name = "ShoreWall", cf = CFrame.new(0, 2.725, 20.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(56.800, 5.450, 1.400) },
			{ name = "Step_1", cf = CFrame.new(0, 2.8, 21.66, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 5.600, 0.920) },
			{ name = "Step_2", cf = CFrame.new(0, 2.4, 22.58, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 4.800, 0.920) },
			{ name = "Step_3", cf = CFrame.new(0, 2, 23.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 4.000, 0.920) },
			{ name = "Step_4", cf = CFrame.new(0, 1.6, 24.42, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.200, 0.920) },
			{ name = "Step_5", cf = CFrame.new(0, 1.2, 25.34, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 2.400, 0.920) },
			{ name = "Step_6", cf = CFrame.new(0, 0.8, 26.26, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.600, 0.920) },
			{ name = "Step_7", cf = CFrame.new(0, 0.4, 27.18, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 0.920) },
		},
		markers = {
			Scaffold_1 = CFrame.lookAt(Vector3.new(-14, 0, 23.6), Vector3.new(-14, 0, 22.6)),
			Scaffold_2 = CFrame.lookAt(Vector3.new(14, 0, 23.6), Vector3.new(14, 0, 22.6)),
			Scaffold_3 = CFrame.lookAt(Vector3.new(-30.4, 0, 6), Vector3.new(-29.4, 0, 6)),
			Scaffold_4 = CFrame.lookAt(Vector3.new(30.4, 0, -6), Vector3.new(29.4, 0, -6)),
			Piles_1 = CFrame.lookAt(Vector3.new(-22, 0, 27.5), Vector3.new(-22, 0, 26.5)),
			Piles_2 = CFrame.lookAt(Vector3.new(22, 0, 27.5), Vector3.new(22, 0, 26.5)),
			Plate_1 = CFrame.lookAt(Vector3.new(-9, 0, 29), Vector3.new(-9, 0, 30)),
			Plate_2 = CFrame.lookAt(Vector3.new(9, 0, 29), Vector3.new(9, 0, 30)),
			TrailPost = CFrame.lookAt(Vector3.new(-36, 0, 24), Vector3.new(-36, 0, 25)),
			Arrive = CFrame.lookAt(Vector3.new(0, 0, 29), Vector3.new(0, 0, 28)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Lake",
			Piece = 1,
		},
	},
	MET_LakeChalet_02_Walls = {
		colliders = {
			{ name = "Wall_B_L", cf = CFrame.new(-15.2, 16.7, 19.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(25.600, 20.600, 1.200) },
			{ name = "Wall_B_R", cf = CFrame.new(15.2, 16.7, 19.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(25.600, 20.600, 1.200) },
			{ name = "Wall_B_Top", cf = CFrame.new(0, 20.4, 19.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 13.200, 1.200) },
			{ name = "Wall_L", cf = CFrame.new(-27.4, 16.7, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 20.600, 34.000) },
			{ name = "Wall_R", cf = CFrame.new(27.4, 16.7, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 20.600, 34.000) },
			{ name = "Wall_F_L", cf = CFrame.new(-25.75, 16.7, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.500, 20.600, 1.200) },
			{ name = "Wall_F_ML", cf = CFrame.new(-18.25, 16.7, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 20.600, 1.200) },
			{ name = "Wall_F_MR", cf = CFrame.new(18.25, 16.7, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 20.600, 1.200) },
			{ name = "Wall_F_R", cf = CFrame.new(25.75, 16.7, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.500, 20.600, 1.200) },
			{ name = "Wall_F_CL", cf = CFrame.new(-11.5, 11.4, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 10.000, 1.200) },
			{ name = "Wall_F_CR", cf = CFrame.new(11.5, 11.4, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 10.000, 1.200) },
			{ name = "Wall_F_Up", cf = CFrame.new(0, 21.7, -13.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(56.000, 10.600, 1.200) },
			{ name = "Floor_Up_A", cf = CFrame.new(-21.4, 16.6, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.800, 0.800, 31.600) },
			{ name = "Floor_Up_B", cf = CFrame.new(5.4, 16.6, 0.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(42.800, 0.800, 27.200) },
			{ name = "Chimney", cf = CFrame.new(-29.85, 23.8, 3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.500, 47.600, 5.200) },
			{ name = "Stairs", cf = CFrame.new(-20.1, 11.4, 16.7, 0.7323, -0.6809, 0, 0.6809, 0.7323, 0, 0, 0, 1), size = Vector3.new(15.567, 1.000, 4.000) },
			{ name = "Rail_F", cf = CFrame.new(0, 8.1, -20.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(56.800, 3.400, 0.600) },
		},
		markers = {
			Lights_1 = CFrame.new(-18.2, 10.8, -15.05),
			Lights_2 = CFrame.new(18.2, 10.8, -15.05),
			Lights_3 = CFrame.new(3.4, 10.4, 21.05),
			Smoke_1 = CFrame.lookAt(Vector3.new(-29.7, 48.4, 3), Vector3.new(-29.7, 49.4, 3)),
			Door_Shore = CFrame.lookAt(Vector3.new(0, 6.4, 21), Vector3.new(0, 6.4, 22)),
			Door_Lake = CFrame.lookAt(Vector3.new(0, 6.4, -16), Vector3.new(0, 6.4, -17)),
			Inside = CFrame.lookAt(Vector3.new(0, 6.4, 0), Vector3.new(0, 6.4, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Lake",
			Piece = 2,
		},
	},
	MET_LakeChalet_03_Roof = {
		colliders = {
			{ name = "Roof_B", cf = CFrame.new(0, 35.3, 12.7, 1, 0, 0, 0, 0.7071, -0.7071, 0, 0.7071, 0.7071), size = Vector3.new(61.200, 1.200, 27.436) },
			{ name = "Roof_F", cf = CFrame.new(0, 35.3, -6.7, 1, 0, 0, 0, 0.7071, 0.7071, 0, -0.7071, 0.7071), size = Vector3.new(61.200, 1.200, 27.436) },
			{ name = "Verriere", cf = CFrame.new(0, 16.9, -13.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 21.000, 0.300) },
		},
		markers = {
			RoofTop = CFrame.lookAt(Vector3.new(0, 46.6627, 3), Vector3.new(0, 46.6627, 2)),
			Verriere = CFrame.lookAt(Vector3.new(0, 16, -13.6), Vector3.new(0, 16, -14.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
			ChaletId = "Lake",
			Piece = 3,
		},
	},
	MET_LakeChalet_04_Pontoon = {
		colliders = {
			{ name = "StairJ_1", cf = CFrame.new(11, 2.875, -20.975, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 5.750, 0.950) },
			{ name = "StairR_1", cf = CFrame.new(-25, 2.825, -20.975, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 5.650, 0.950) },
			{ name = "StairJ_2", cf = CFrame.new(11, 2.55, -21.925, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 5.100, 0.950) },
			{ name = "StairR_2", cf = CFrame.new(-25, 2.45, -21.925, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 4.900, 0.950) },
			{ name = "StairJ_3", cf = CFrame.new(11, 2.225, -22.875, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 4.450, 0.950) },
			{ name = "StairR_3", cf = CFrame.new(-25, 2.075, -22.875, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 4.150, 0.950) },
			{ name = "StairJ_4", cf = CFrame.new(11, 1.9, -23.825, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 3.800, 0.950) },
			{ name = "StairR_4", cf = CFrame.new(-25, 1.7, -23.825, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 3.400, 0.950) },
			{ name = "StairJ_5", cf = CFrame.new(11, 1.575, -24.775, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 3.150, 0.950) },
			{ name = "StairR_5", cf = CFrame.new(-25, 1.325, -24.775, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 2.650, 0.950) },
			{ name = "StairJ_6", cf = CFrame.new(11, 1.25, -25.725, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.500, 0.950) },
			{ name = "StairR_6", cf = CFrame.new(-25, 0.95, -25.725, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.900, 0.950) },
			{ name = "StairJ_7", cf = CFrame.new(11, 0.925, -26.675, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.850, 0.950) },
			{ name = "StairR_7", cf = CFrame.new(-25, 0.575, -26.675, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.150, 0.950) },
			{ name = "Jetty", cf = CFrame.new(11, 0.6, -26.575, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.200, 1.150) },
			{ name = "JettyEnd", cf = CFrame.new(13, 0.6, -28.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.000, 1.200, 5.600) },
			{ name = "Kiosk_Back", cf = CFrame.new(17.1, 4.4, -30.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 6.400, 0.300) },
			{ name = "Kiosk_Side", cf = CFrame.new(19.45, 4.4, -28.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 6.400, 4.000) },
			{ name = "Kiosk_Counter", cf = CFrame.new(14.7, 2.975, -28.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 3.550, 4.000) },
		},
		markers = {
			Barista = CFrame.lookAt(Vector3.new(17, 1.2, -28.6), Vector3.new(16, 1.2, -28.6)),
			Counter = CFrame.lookAt(Vector3.new(13, 1.2, -28.6), Vector3.new(14, 1.2, -28.6)),
			SkateRental = CFrame.lookAt(Vector3.new(17.6, 1.2, -28.6), Vector3.new(17.6, 1.2, -27.6)),
			Rink = CFrame.lookAt(Vector3.new(-23, 0.06, -26.4), Vector3.new(-23, 0.06, -27.4)),
			RinkEntry = CFrame.lookAt(Vector3.new(-25, 0.06, -22.4), Vector3.new(-25, 0.06, -23.4)),
			Sign = CFrame.lookAt(Vector3.new(17.1, 6.2, -26.2), Vector3.new(17.1, 6.2, -25.2)),
			Skater_1 = CFrame.lookAt(Vector3.new(-30, 0.06, -26.4), Vector3.new(-30, 0.06, -27.4)),
			Skater_2 = CFrame.lookAt(Vector3.new(-17, 0.06, -27.4), Vector3.new(-17, 0.06, -26.4)),
			Skater_3 = CFrame.lookAt(Vector3.new(-23, 0.06, -23.4), Vector3.new(-22, 0.06, -23.4)),
			Seat_1 = CFrame.lookAt(Vector3.new(-33, 1.6, -21.25), Vector3.new(-33, 1.6, -22.25)),
			Seat_2 = CFrame.lookAt(Vector3.new(-15, 1.6, -21.25), Vector3.new(-15, 1.6, -22.25)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Lake",
			Piece = 4,
		},
	},
	MET_LakeChalet_05_FishingHuts = {
		colliders = {
			{ name = "Hut_1", cf = CFrame.new(25, 2.4, -24, 0.9848, 0, -0.1736, 0, 1, 0, 0.1736, 0, 0.9848), size = Vector3.new(4.000, 4.800, 5.000) },
			{ name = "Hut_2", cf = CFrame.new(33.5, 2.4, -27, 0.9903, 0, 0.1392, 0, 1, 0, -0.1392, 0, 0.9903), size = Vector3.new(4.000, 4.800, 5.000) },
			{ name = "Hut_3", cf = CFrame.new(38, 2.4, -18.5, 0.9063, 0, -0.4226, 0, 1, 0, 0.4226, 0, 0.9063), size = Vector3.new(4.000, 4.800, 5.000) },
			{ name = "Crate", cf = CFrame.new(30, 0.7, -20.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.400, 1.200) },
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(26.4596, 7.3, -25.3673), Vector3.new(26.4596, 8.3, -25.3673)),
			Fisher_1 = CFrame.lookAt(Vector3.new(23.367, 1.3, -19.9216), Vector3.new(23.367, 1.3, -18.9216)),
			Hole_1 = CFrame.new(24.7921, 0, -19.3657),
			HutDoor_1 = CFrame.lookAt(Vector3.new(24.4096, 0.35, -20.6517), Vector3.new(24.4096, 0.35, -19.6517)),
			Smoke_2 = CFrame.lookAt(Vector3.new(34.4656, 7.3, -28.7514), Vector3.new(34.4656, 8.3, -28.7514)),
			Fisher_2 = CFrame.lookAt(Vector3.new(33.2072, 1.3, -22.6166), Vector3.new(33.2072, 1.3, -21.6166)),
			Hole_2 = CFrame.new(34.7344, 0, -22.5283),
			HutDoor_2 = CFrame.lookAt(Vector3.new(33.9732, 0.35, -23.6331), Vector3.new(33.9732, 0.35, -22.6331)),
			Smoke_3 = CFrame.lookAt(Vector3.new(39.7638, 7.3, -19.443), Vector3.new(39.7638, 8.3, -19.443)),
			Fisher_3 = CFrame.lookAt(Vector3.new(35.3671, 1.3, -14.9832), Vector3.new(35.3671, 1.3, -13.9832)),
			Hole_3 = CFrame.new(36.5997, 0, -14.0774),
			HutDoor_3 = CFrame.lookAt(Vector3.new(36.5631, 0.35, -15.4186), Vector3.new(36.5631, 0.35, -14.4186)),
			Sign = CFrame.lookAt(Vector3.new(30, 3.2, -21.55), Vector3.new(30, 3.2, -22.55)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Lake",
			Piece = 5,
		},
	},
	MET_LakeChalet_06_Salon = {
		colliders = {
			{ name = "SalonFloor", cf = CFrame.new(35, 5.9, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.400, 1.000, 12.400) },
			{ name = "Bridge", cf = CFrame.new(28.736, 5.9, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.472, 1.000, 5.600) },
			{ name = "Table", cf = CFrame.new(35, 7.95, 8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 3.100, 4.800) },
			{ name = "Glass_1", cf = CFrame.new(39.0503, 11.4, 3.9497, -0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, -0.7071), size = Vector3.new(4.745, 10.000, 0.500) },
			{ name = "Glass_2", cf = CFrame.new(35, 11.4, 2.2719, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(4.745, 10.000, 0.500) },
			{ name = "Glass_3", cf = CFrame.new(30.9497, 11.4, 3.9497, -0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, -0.7071), size = Vector3.new(4.745, 10.000, 0.500) },
			{ name = "Glass_5", cf = CFrame.new(30.9497, 11.4, 12.0503, 0.7071, 0, -0.7071, 0, 1, 0, 0.7071, 0, 0.7071), size = Vector3.new(4.745, 10.000, 0.500) },
			{ name = "Glass_6", cf = CFrame.new(35, 11.4, 13.7281, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.745, 10.000, 0.500) },
			{ name = "Glass_7", cf = CFrame.new(39.0503, 11.4, 12.0503, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(4.745, 10.000, 0.500) },
			{ name = "Glass_8", cf = CFrame.new(40.7281, 11.4, 8, 0, 0, 1, 0, 1, 0, -1, 0, 0), size = Vector3.new(4.745, 10.000, 0.500) },
		},
		markers = {
			Banner_1 = CFrame.lookAt(Vector3.new(40.0281, 12.8, 8), Vector3.new(39.0281, 12.8, 8)),
			Banner_2 = CFrame.lookAt(Vector3.new(38.5554, 12.8, 4.4446), Vector3.new(37.8483, 12.8, 5.1517)),
			Banner_3 = CFrame.lookAt(Vector3.new(35, 12.8, 2.9719), Vector3.new(35, 12.8, 3.9719)),
			SalonCenter = CFrame.lookAt(Vector3.new(35, 6.4, 8), Vector3.new(35, 6.4, 7)),
			Lantern = CFrame.new(35, 24.5, 8),
			TrailPost_Lake = CFrame.lookAt(Vector3.new(38, 0, 22), Vector3.new(38, 0, 23)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
			ChaletId = "Lake",
			Piece = 6,
		},
	},
	MET_LakeChalet_Style_GlassHouse = {
		colliders = {
			{ name = "FlatRoof", cf = CFrame.new(0, 28.4, 2.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(61.200, 2.000, 40.000) },
			{ name = "Verriere", cf = CFrame.new(0, 16.9, -13.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 21.000, 0.400) },
		},
		markers = {
			LakeLight_1 = CFrame.new(-6, 0.1, -23.5),
			LakeLight_2 = CFrame.new(0, 0.1, -23.5),
			LakeLight_3 = CFrame.new(6, 0.1, -23.5),
			LakeLight_4 = CFrame.new(20, 0.1, -23.5),
			LakeLight_5 = CFrame.new(26, 0.1, -23.5),
			LakeLight_6 = CFrame.new(-4, 0.1, -27.5),
			LakeLight_7 = CFrame.new(3, 0.1, -27.5),
			LakeLight_8 = CFrame.new(22, 0.1, -27.5),
			LakeLight_9 = CFrame.new(28, 0.1, -27.5),
			LakeLight_10 = CFrame.new(-1, 0.1, -31),
			LakeLight_11 = CFrame.new(4, 0.1, -31),
			LakeLight_12 = CFrame.new(24.5, 0.1, -31),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
			ChaletId = "Lake",
			Style = "GlassHouse",
			HidePieces = "MET_LakeChalet_03_Roof",
		},
	},
	MET_LakeChalet_Style_Manor = {
		colliders = {
			{ name = "Turret_L", cf = CFrame.new(-29.2, 16.5, -15.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 33.000, 6.800) },
			{ name = "Turret_R", cf = CFrame.new(29.2, 16.5, -15.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 33.000, 6.800) },
			{ name = "Rail_JL", cf = CFrame.new(8.2, 2.8, -26.575, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.200, 1.150) },
			{ name = "Rail_JR", cf = CFrame.new(13.8, 2.8, -26.575, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.200, 1.150) },
			{ name = "Rail_End", cf = CFrame.new(10.2, 2.8, -31.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.600, 3.200, 0.600) },
		},
		markers = {
			Lights_1 = CFrame.new(6.2, 6.85, -31.4),
			Lights_2 = CFrame.new(8.2, 6.85, -27.15),
			Lights_3 = CFrame.new(13.8, 6.85, -27.15),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChaletId = "Lake",
			Style = "Manor",
		},
	},
	MET_KitIn_Fireplace_Hanging = {
		colliders = {
			{ name = "Hearth", cf = CFrame.new(0, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 3.400, 3.200) },
		},
		markers = {
			Fire = CFrame.new(0, 2.9, 0),
			Mount = CFrame.lookAt(Vector3.new(0, 10, 0), Vector3.new(0, 10, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Chandelier_Crystal = {
		colliders = {
		},
		markers = {
			Mount = CFrame.lookAt(Vector3.new(0, 4.9, 0), Vector3.new(0, 4.9, -1)),
			Light = CFrame.new(0, 1.4, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.3 },
		attrs = {
		},
	},
	MET_KitIn_Oars_Net = {
		colliders = {
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition chalet du lac gelé (chalet 3)")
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
print(`[MET] chalet du lac gelé (chalet 3) : {done} modèle(s) finis`)
