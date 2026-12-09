--!strict
-- finish_tree_lot2_studio.luau : GÉNÉRÉ par tools/blender/model_tree_lot2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- arbre v2 lot 2
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Tree_CashRegister", folder = "Tree", x = 3.5, y = 5.1, z = 2.7, parts = 9 }
--   FinishImport { name = "MET_Tree_TeaThermos", folder = "Tree", x = 2, y = 4.98, z = 2, parts = 8 }
--   FinishImport { name = "MET_Tree_PassDisplay", folder = "Tree", x = 2.2, y = 5.4, z = 1.4, parts = 6 }
--   FinishImport { name = "MET_Tree_PaintedPoles", folder = "Tree", x = 3.6, y = 8.58, z = 2.18, parts = 10 }
--   FinishImport { name = "MET_Tree_Loudspeaker", folder = "Tree", x = 4.24, y = 9.18, z = 3.38, parts = 7 }
--   FinishImport { name = "MET_Tree_OilDrum", folder = "Tree", x = 3.6, y = 4.03, z = 3.2, parts = 8 }
--   FinishImport { name = "MET_Tree_QueueShelter", folder = "Tree", x = 14.99, y = 13.32, z = 10.6, parts = 10 }
--   FinishImport { name = "MET_Tree_LiftMotor", folder = "Tree", x = 5.9, y = 2.97, z = 4.13, parts = 10 }
--   FinishImport { name = "MET_Tree_ServicePlatform", folder = "Tree", x = 5.13, y = 9.4, z = 7.6, parts = 7 }
--   FinishImport { name = "MET_Tree_EmilePlans", folder = "Tree", x = 4.9, y = 7.2, z = 1.8, parts = 8 }
--   FinishImport { name = "MET_Tree_ControlDesk", folder = "Tree", x = 2.5, y = 5.41, z = 1.9, parts = 11 }
--   FinishImport { name = "MET_Tree_RedCushions", folder = "Tree", x = 4.12, y = 2.96, z = 3.2, parts = 6 }
--   FinishImport { name = "MET_Tree_PartsCrates", folder = "Tree", x = 4.72, y = 2.76, z = 3.4, parts = 7 }
--   FinishImport { name = "MET_Tree_StoveChimney", folder = "Tree", x = 5.42, y = 13.04, z = 2.1, parts = 8 }
--   FinishImport { name = "MET_Tree_CocoaTable", folder = "Tree", x = 2.7, y = 3.98, z = 2.7, parts = 8 }
--   FinishImport { name = "MET_Tree_CrepeStand", folder = "Tree", x = 6, y = 9.05, z = 3.58, parts = 14 }
--   FinishImport { name = "MET_Tree_Lockers", folder = "Tree", x = 5.9, y = 6.93, z = 2.55, parts = 8 }
--   FinishImport { name = "MET_Tree_PhotoTripod", folder = "Tree", x = 2.54, y = 6.55, z = 2.8, parts = 10 }
--   FinishImport { name = "MET_Tree_DeliveryTruck", folder = "Tree", x = 7.92, y = 7.4, z = 17.24, parts = 12 }
--   FinishImport { name = "MET_Tree_HelmetShelf", folder = "Tree", x = 6.3, y = 6.33, z = 2, parts = 10 }
--   FinishImport { name = "MET_Tree_StampDesk", folder = "Tree", x = 2.6, y = 4.11, z = 1.83, parts = 8 }
--   FinishImport { name = "MET_Tree_EmileNotebook", folder = "Tree", x = 3.29, y = 4.16, z = 1.83, parts = 8 }
--   FinishImport { name = "MET_Tree_WaiterTray", folder = "Tree", x = 1.6, y = 0.49, z = 1.6, parts = 6 }
--   FinishImport { name = "MET_Tree_PackedSnow", folder = "Tree", x = 10.08, y = 0.09, z = 14.84, parts = 3 }
--   FinishImport { name = "MET_Tree_GroomTracks", folder = "Tree", x = 10, y = 0.32, z = 16, parts = 3 }
--   FinishImport { name = "MET_Tree_Moguls", folder = "Tree", x = 13.09, y = 1.1, z = 13.4, parts = 2 }
--   FinishImport { name = "MET_Tree_EngineHeater", folder = "Tree", x = 3.13, y = 5.78, z = 6, parts = 6 }
--   FinishImport { name = "MET_Tree_GroomerWinch", folder = "Tree", x = 4.13, y = 4.29, z = 5.7, parts = 7 }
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
	Screen = { color = "8FD3F5", material = Enum.Material.Neon },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	PaintGreen = { color = "3C6B4E", material = Enum.Material.SmoothPlastic },
	Cocoa = { color = "5C3A24", material = Enum.Material.SmoothPlastic },
	Crepe = { color = "D9A55B", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Tree_CashRegister = {
		colliders = {
			{ name = "Stand", cf = CFrame.new(0, 2.175, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.100, 4.350, 2.700) },
		},
		markers = {
			Coins_1 = CFrame.lookAt(Vector3.new(0, 3.75, -1.08), Vector3.new(0, 4.75, -1.08)),
			DrawerSlide = CFrame.lookAt(Vector3.new(0, 3.45, -0.8), Vector3.new(0, 3.45, -1.8)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_TeaThermos = {
		colliders = {
			{ name = "Table", cf = CFrame.new(0, 1.525, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.050, 2.000) },
		},
		markers = {
			Steam_1 = CFrame.lookAt(Vector3.new(-0.25, 4.6, -0.5), Vector3.new(-0.25, 5.6, -0.5)),
			Steam_2 = CFrame.lookAt(Vector3.new(0.45, 3.46, -0.4), Vector3.new(0.45, 4.46, -0.4)),
			Steam_3 = CFrame.lookAt(Vector3.new(-0.15, 3.46, -0.6), Vector3.new(-0.15, 4.46, -0.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_PassDisplay = {
		colliders = {
			{ name = "Display", cf = CFrame.new(0, 2.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 5.000, 1.400) },
		},
		markers = {
			Display = CFrame.lookAt(Vector3.new(0, 4.1276, -0.1898), Vector3.new(0, 4.3865, -1.1557)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_PaintedPoles = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 4.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 8.400, 1.000) },
		},
		markers = {
			Shine_1 = CFrame.new(0, 4, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_Loudspeaker = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 9.000, 1.400) },
		},
		markers = {
			Notes = CFrame.lookAt(Vector3.new(0, 9.8, -0.6), Vector3.new(0, 10.8, -0.6)),
			Sound_1 = CFrame.lookAt(Vector3.new(0, 7.8, -0.5), Vector3.new(0, 7.8, -1.5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_OilDrum = {
		colliders = {
			{ name = "Drum", cf = CFrame.new(0, 1.725, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 3.450, 3.200) },
		},
		markers = {
			Shine_1 = CFrame.new(-0.35, 3.65, 0.2),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_QueueShelter = {
		colliders = {
			{ name = "Post1", cf = CFrame.new(-6.2, 4.5, 4.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 9.000, 1.000) },
			{ name = "Post2", cf = CFrame.new(-6.2, 4.5, -4.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 9.000, 1.000) },
			{ name = "Post3", cf = CFrame.new(6.2, 4.5, 4.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 9.000, 1.000) },
			{ name = "Post4", cf = CFrame.new(6.2, 4.5, -4.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 9.000, 1.000) },
			{ name = "Roof", cf = CFrame.new(0, 9.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.800, 1.200, 10.600) },
		},
		markers = {
			Light_1 = CFrame.new(0, 8.15, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_LiftMotor = {
		colliders = {
			{ name = "Motor", cf = CFrame.new(-0.05, 1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.900, 3.000, 2.600) },
		},
		markers = {
			Sound = CFrame.new(-0.9, 1.85, 0),
			WheelAxis = CFrame.lookAt(Vector3.new(2.2, 1.85, 0), Vector3.new(3.2, 1.85, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_ServicePlatform = {
		colliders = {
			{ name = "Tower", cf = CFrame.new(0, 3.45, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.700, 6.900, 3.900) },
			{ name = "RailF", cf = CFrame.new(0, 8.15, -1.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.500, 2.500, 0.200) },
			{ name = "RailL", cf = CFrame.new(-1.6, 8.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.200, 2.500, 3.500) },
			{ name = "RailR", cf = CFrame.new(1.6, 8.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.200, 2.500, 3.500) },
		},
		markers = {
			Stand = CFrame.lookAt(Vector3.new(0, 6.9, -0.2), Vector3.new(0, 6.9, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_EmilePlans = {
		colliders = {
			{ name = "Board", cf = CFrame.new(0, 3.5, 0.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.600, 7.000, 1.500) },
		},
		markers = {
			Board = CFrame.lookAt(Vector3.new(0, 3.65, -0.2), Vector3.new(0, 3.65, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_ControlDesk = {
		colliders = {
			{ name = "Desk", cf = CFrame.new(0, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 3.400, 1.700) },
		},
		markers = {
			Screen_1 = CFrame.lookAt(Vector3.new(0, 4.1, 0.2), Vector3.new(0, 4.2736, -0.7848)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_RedCushions = {
		colliders = {
			{ name = "Bench", cf = CFrame.new(0, 1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.600, 3.000, 1.700) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_PartsCrates = {
		colliders = {
			{ name = "Crates", cf = CFrame.new(0, 1.375, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 2.750, 3.000) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_StoveChimney = {
		colliders = {
			{ name = "Stove", cf = CFrame.new(0, 1.31, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 2.620, 2.000) },
			{ name = "Pipe", cf = CFrame.new(0.3, 7.61, 0.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 9.980, 1.200) },
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(0.3, 13, 0.15), Vector3.new(0.3, 14, 0.15)),
			Fire_1 = CFrame.new(0, 1.6, -0.75),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_CocoaTable = {
		colliders = {
			{ name = "Table", cf = CFrame.new(0, 1.675, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.700, 3.350, 2.700) },
		},
		markers = {
			Steam_1 = CFrame.lookAt(Vector3.new(-0.55, 3.76, -0.35), Vector3.new(-0.55, 4.76, -0.35)),
			Steam_2 = CFrame.lookAt(Vector3.new(0.45, 3.76, -0.5), Vector3.new(0.45, 4.76, -0.5)),
			Steam_3 = CFrame.lookAt(Vector3.new(0.5, 3.76, 0.45), Vector3.new(0.5, 4.76, 0.45)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_CrepeStand = {
		colliders = {
			{ name = "Counter", cf = CFrame.new(0, 1.65, -0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 3.300, 2.500) },
			{ name = "Back", cf = CFrame.new(0, 6.1, 1.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 5.600, 0.300) },
		},
		markers = {
			Steam_1 = CFrame.lookAt(Vector3.new(-1.6, 3.9, -0.07), Vector3.new(-1.6, 4.9, -0.07)),
			Steam_2 = CFrame.lookAt(Vector3.new(-0.1, 3.9, -0.07), Vector3.new(-0.1, 4.9, -0.07)),
			Server = CFrame.lookAt(Vector3.new(0, 0, 2.2), Vector3.new(0, 0, 1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_Lockers = {
		colliders = {
			{ name = "Lockers", cf = CFrame.new(0, 3.3, -0.025, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.700, 6.600, 1.950) },
		},
		markers = {
			Number_1 = CFrame.lookAt(Vector3.new(-1.75, 5.92, -0.96), Vector3.new(-1.75, 5.92, -1.96)),
			Number_2 = CFrame.lookAt(Vector3.new(0, 5.92, -0.96), Vector3.new(0, 5.92, -1.96)),
			Number_3 = CFrame.lookAt(Vector3.new(1.75, 5.92, -0.96), Vector3.new(1.75, 5.92, -1.96)),
			Number_4 = CFrame.lookAt(Vector3.new(-1.75, 3.92, -0.96), Vector3.new(-1.75, 3.92, -1.96)),
			Number_5 = CFrame.lookAt(Vector3.new(0, 3.92, -0.96), Vector3.new(0, 3.92, -1.96)),
			Number_6 = CFrame.lookAt(Vector3.new(1.75, 3.92, -0.96), Vector3.new(1.75, 3.92, -1.96)),
			Number_7 = CFrame.lookAt(Vector3.new(-1.75, 1.92, -0.96), Vector3.new(-1.75, 1.92, -1.96)),
			Number_8 = CFrame.lookAt(Vector3.new(0, 1.92, -0.96), Vector3.new(0, 1.92, -1.96)),
			Number_9 = CFrame.lookAt(Vector3.new(1.75, 1.92, -0.96), Vector3.new(1.75, 1.92, -1.96)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_PhotoTripod = {
		colliders = {
			{ name = "Tripod", cf = CFrame.new(0, 2.65, -0.275, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 5.300, 1.850) },
		},
		markers = {
			Stand = CFrame.lookAt(Vector3.new(0, 0, 1.7), Vector3.new(0, 0, 0.7)),
			Flash_1 = CFrame.lookAt(Vector3.new(0.34, 6.1, -0.15), Vector3.new(0.34, 6.1, -1.15)),
			Lens_1 = CFrame.lookAt(Vector3.new(0, 4.85, -1.3), Vector3.new(0, 4.85, -2.3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_DeliveryTruck = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 4.05, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.600, 6.700, 17.200) },
		},
		markers = {
			Lights_FL = CFrame.lookAt(Vector3.new(-2.35, 3.4, -8.45), Vector3.new(-2.35, 3.4, -9.45)),
			Lights_FR = CFrame.lookAt(Vector3.new(2.35, 3.4, -8.45), Vector3.new(2.35, 3.4, -9.45)),
			Exhaust = CFrame.lookAt(Vector3.new(-2.5, 1.2, -2.35), Vector3.new(-2.5, 1.2, -1.35)),
			Unload = CFrame.lookAt(Vector3.new(0, 0, 10.6), Vector3.new(0, 0, 9.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 8.6,
		},
	},
	MET_Tree_HelmetShelf = {
		colliders = {
			{ name = "Shelf", cf = CFrame.new(0, 3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.200, 6.000, 1.500) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_StampDesk = {
		colliders = {
			{ name = "Desk", cf = CFrame.new(0, 1.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 3.600, 2.000) },
		},
		markers = {
			StampPivot = CFrame.lookAt(Vector3.new(0.75, 3.3474, -0.2898), Vector3.new(0.75, 4.3133, -0.5486)),
			Invoice = CFrame.lookAt(Vector3.new(-0.3, 3.528, -0.0794), Vector3.new(-0.3, 4.4939, -0.3382)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_EmileNotebook = {
		colliders = {
			{ name = "Desk", cf = CFrame.new(0, 1.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 3.600, 2.000) },
		},
		markers = {
			Notebook = CFrame.lookAt(Vector3.new(0, 3.5506, -0.0336), Vector3.new(0, 4.5165, -0.2925)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_WaiterTray = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
			Steam_1 = CFrame.lookAt(Vector3.new(-0.35, 0.51, -0.25), Vector3.new(-0.35, 1.51, -0.25)),
			Steam_2 = CFrame.lookAt(Vector3.new(0.25, 0.51, -0.35), Vector3.new(0.25, 1.51, -0.35)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_PackedSnow = {
		colliders = {
		},
		markers = {
			Shine_1 = CFrame.lookAt(Vector3.new(0, 0.1, 0), Vector3.new(0, 1.1, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Ice = 0.35 },
		attrs = {
		},
	},
	MET_Tree_GroomTracks = {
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
	MET_Tree_Moguls = {
		colliders = {
			{ name = "Moguls", cf = CFrame.new(0, 0.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.000, 0.600, 14.000) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_EngineHeater = {
		colliders = {
			{ name = "Heater", cf = CFrame.new(0, 1.2, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 2.400, 2.600) },
			{ name = "Stack", cf = CFrame.new(0.6, 3.95, 0.775, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.100, 0.550) },
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(0.6, 5.75, 0.8), Vector3.new(0.6, 6.75, 0.8)),
			Hose_1 = CFrame.lookAt(Vector3.new(-0.5, 0.6, -3), Vector3.new(-0.5, 0.6, -4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Tree_GroomerWinch = {
		colliders = {
			{ name = "Winch", cf = CFrame.new(0.05, 1.7, 0.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.100, 3.400, 4.200) },
		},
		markers = {
			DrumAxis = CFrame.lookAt(Vector3.new(0, 2.2, 0), Vector3.new(1, 2.2, 0)),
			Hook = CFrame.new(0, 0.6, -2.6),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition arbre v2 lot 2")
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
print(`[MET] arbre v2 lot 2 : {done} modèle(s) finis`)
