--!strict
-- finish_collection_lot2_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lot2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v6, lot 2
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_DeckchairPlaid", folder = "Collection", x = 2.13, y = 2.7, z = 4.08, parts = 3 }
--   FinishImport { name = "MET_Collection_RentalShutRed_L1", folder = "Collection", x = 16.49, y = 14.66, z = 12.46, parts = 6 }
--   FinishImport { name = "MET_Collection_RentalShutRed_L2", folder = "Collection", x = 19.68, y = 17.83, z = 13.9, parts = 6 }
--   FinishImport { name = "MET_Collection_IglooLantern", folder = "Collection", x = 9, y = 7.55, z = 10.02, parts = 7 }
--   FinishImport { name = "MET_Collection_IglooForged", folder = "Collection", x = 9, y = 7.6, z = 10.6, parts = 7 }
--   FinishImport { name = "MET_Collection_BigFirLantern", folder = "Collection", x = 12.9, y = 29.16, z = 13.33, parts = 6 }
--   FinishImport { name = "MET_Collection_LtdNoelSleigh", folder = "Collection", x = 12.55, y = 10, z = 12.32, parts = 12 }
--   FinishImport { name = "MET_Collection_StatueChamois", folder = "Collection", x = 12.4, y = 15.98, z = 12.4, parts = 7 }
--   FinishImport { name = "MET_Collection_ClockAutomaton", folder = "Collection", x = 10.6, y = 28.25, z = 11.35, parts = 14 }
--   FinishImport { name = "MET_Collection_Carousel", folder = "Collection", x = 13.74, y = 19.2, z = 13.82, parts = 8 }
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
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	GoldLight = { color = "FFD27A", material = Enum.Material.Neon },
	PlaidRed = { color = "9E2B2B", material = Enum.Material.Fabric },
	PlaidGreen = { color = "2F4F3A", material = Enum.Material.Fabric },
	PaintRed = { color = "A8322D", material = Enum.Material.Wood },
	Fur = { color = "D8CBB0", material = Enum.Material.Fabric },
	FurBrown = { color = "8A6A4E", material = Enum.Material.Fabric },
	Crystal = { color = "BFE9FF", material = Enum.Material.Ice },
	NightIron = { color = "16161C", material = Enum.Material.Foil },
	Iris = { color = "4B2A7A", material = Enum.Material.Neon },
	Velvet = { color = "3A1F4F", material = Enum.Material.Fabric },
	GiftViolet = { color = "4B2A7A", material = Enum.Material.Fabric },
	GiftTeal = { color = "0F6B6B", material = Enum.Material.Fabric },
	Copper = { color = "B06A3B", material = Enum.Material.Metal },
}

-- Reflectance (Limited, Art Bible §47.3 : fer noirci irisé ; à vérifier en qualité basse)
local REFLECT: { [string]: number } = {
	NightIron = 0.25,
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_DeckchairPlaid = {
		colliders = {
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "DeckchairPlaid",
			Rarity = "Common",
			SlotType = "Deckchair",
		},
	},
	MET_Collection_RentalShutRed_L1 = {
		colliders = {
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Building_Rental_L1_V3",
			CollectionId = "RentalShutRed",
			Rarity = "Common",
			SlotType = "Facade",
		},
	},
	MET_Collection_RentalShutRed_L2 = {
		colliders = {
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Building_Rental_L2_V2",
			CollectionId = "RentalShutRed",
			Rarity = "Common",
			SlotType = "Facade",
		},
	},
	MET_Collection_IglooLantern = {
		colliders = {
			{ name = "Wall_1", cf = CFrame.new(-2.3511, 1.5, -2.7261, 0.809, 0, 0.5878, 0, 1, 0, -0.5878, 0, 0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_2", cf = CFrame.new(-3.8042, 1.5, -0.7261, 0.309, 0, 0.9511, 0, 1, 0, -0.9511, 0, 0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_3", cf = CFrame.new(-3.8042, 1.5, 1.7461, -0.309, 0, 0.9511, 0, 1, 0, -0.9511, 0, -0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_4", cf = CFrame.new(-2.3511, 1.5, 3.7461, -0.809, 0, 0.5878, 0, 1, 0, -0.5878, 0, -0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_5", cf = CFrame.new(0, 1.5, 4.51, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_6", cf = CFrame.new(2.3511, 1.5, 3.7461, -0.809, 0, -0.5878, 0, 1, 0, 0.5878, 0, -0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_7", cf = CFrame.new(3.8042, 1.5, 1.7461, -0.309, 0, -0.9511, 0, 1, 0, 0.9511, 0, -0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_8", cf = CFrame.new(3.8042, 1.5, -0.7261, 0.309, 0, -0.9511, 0, 1, 0, 0.9511, 0, 0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_9", cf = CFrame.new(2.3511, 1.5, -2.7261, 0.809, 0, -0.5878, 0, 1, 0, 0.5878, 0, 0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "WallHigh_1", cf = CFrame.new(-3.2336, 4, -0.5407, 0.309, 0, 0.9511, 0, 1, 0, -0.9511, 0, 0.309), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "WallHigh_2", cf = CFrame.new(-1.9985, 4, 3.2607, -0.809, 0, 0.5878, 0, 1, 0, -0.5878, 0, -0.809), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "WallHigh_3", cf = CFrame.new(1.9985, 4, 3.2607, -0.809, 0, -0.5878, 0, 1, 0, 0.5878, 0, -0.809), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "WallHigh_4", cf = CFrame.new(3.2336, 4, -0.5407, 0.309, 0, -0.9511, 0, 1, 0, 0.9511, 0, 0.309), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "PorchL", cf = CFrame.new(-1.65, 2.2, -4.0369, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 4.400, 1.806) },
			{ name = "PorchR", cf = CFrame.new(1.65, 2.2, -4.0369, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 4.400, 1.806) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-2.4281, 1.7, 1.801), Vector3.new(-1.5452, 1.7, 1.3316)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.9855, 1.7, 3.0773), Vector3.new(-0.6271, 1.7, 2.1438)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.9855, 1.7, 3.0773), Vector3.new(0.6271, 1.7, 2.1438)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.4281, 1.7, 1.801), Vector3.new(1.5452, 1.7, 1.3316)),
			Entrance = CFrame.lookAt(Vector3.new(0, 0, -5.94), Vector3.new(0, 0, -6.94)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "IglooLantern",
			Rarity = "Epic",
			SlotType = "Igloo",
		},
	},
	MET_Collection_IglooForged = {
		colliders = {
			{ name = "Wall_1", cf = CFrame.new(-2.3511, 1.5, -2.4339, 0.809, 0, 0.5878, 0, 1, 0, -0.5878, 0, 0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_2", cf = CFrame.new(-3.8042, 1.5, -0.4339, 0.309, 0, 0.9511, 0, 1, 0, -0.9511, 0, 0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_3", cf = CFrame.new(-3.8042, 1.5, 2.0382, -0.309, 0, 0.9511, 0, 1, 0, -0.9511, 0, -0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_4", cf = CFrame.new(-2.3511, 1.5, 4.0382, -0.809, 0, 0.5878, 0, 1, 0, -0.5878, 0, -0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_5", cf = CFrame.new(0, 1.5, 4.8022, -1, 0, 0, 0, 1, 0, -0, 0, -1), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_6", cf = CFrame.new(2.3511, 1.5, 4.0382, -0.809, 0, -0.5878, 0, 1, 0, 0.5878, 0, -0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_7", cf = CFrame.new(3.8042, 1.5, 2.0382, -0.309, 0, -0.9511, 0, 1, 0, 0.9511, 0, -0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_8", cf = CFrame.new(3.8042, 1.5, -0.4339, 0.309, 0, -0.9511, 0, 1, 0, 0.9511, 0, 0.309), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "Wall_9", cf = CFrame.new(2.3511, 1.5, -2.4339, 0.809, 0, -0.5878, 0, 1, 0, 0.5878, 0, 0.809), size = Vector3.new(2.749, 3.000, 0.700) },
			{ name = "WallHigh_1", cf = CFrame.new(-3.2336, 4, -0.2485, 0.309, 0, 0.9511, 0, 1, 0, -0.9511, 0, 0.309), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "WallHigh_2", cf = CFrame.new(-1.9985, 4, 3.5528, -0.809, 0, 0.5878, 0, 1, 0, -0.5878, 0, -0.809), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "WallHigh_3", cf = CFrame.new(1.9985, 4, 3.5528, -0.809, 0, -0.5878, 0, 1, 0, 0.5878, 0, -0.809), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "WallHigh_4", cf = CFrame.new(3.2336, 4, -0.2485, 0.309, 0, -0.9511, 0, 1, 0, 0.9511, 0, 0.309), size = Vector3.new(5.040, 2.000, 0.700) },
			{ name = "PorchL", cf = CFrame.new(-1.65, 2.2, -3.7447, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 4.400, 1.806) },
			{ name = "PorchR", cf = CFrame.new(1.65, 2.2, -3.7447, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 4.400, 1.806) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-2.384, 1.5, 2.0698), Vector3.new(-1.501, 1.5, 1.6003)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.9676, 1.5, 3.3228), Vector3.new(-0.6092, 1.5, 2.3893)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.9676, 1.5, 3.3228), Vector3.new(0.6092, 1.5, 2.3893)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.384, 1.5, 2.0698), Vector3.new(1.501, 1.5, 1.6003)),
			Entrance = CFrame.lookAt(Vector3.new(0, 0, -5.6478), Vector3.new(0, 0, -6.6478)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "IglooForged",
			Rarity = "Epic",
			SlotType = "Igloo",
		},
	},
	MET_Collection_BigFirLantern = {
		colliders = {
			{ name = "Trunk", cf = CFrame.new(0, 3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 6.000, 2.000) },
		},
		markers = {
			Meet = CFrame.lookAt(Vector3.new(0, 0, -7.5), Vector3.new(0, 0, -8.5)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "BigFirLantern",
			Rarity = "Epic",
			SlotType = "BigFir",
		},
	},
	MET_Collection_LtdNoelSleigh = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 1.8, 1.1092, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 3.600, 8.400) },
			{ name = "Runners", cf = CFrame.new(0, 0.3, 0.1092, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.100, 0.600, 11.600) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-1.25, 2.85, -0.9908), Vector3.new(-1.25, 2.85, -1.9908)),
			Seat_2 = CFrame.lookAt(Vector3.new(1.25, 2.85, -0.9908), Vector3.new(1.25, 2.85, -1.9908)),
			Seat_3 = CFrame.lookAt(Vector3.new(-1.25, 2.85, 2.1092), Vector3.new(-1.25, 2.85, 1.1092)),
			Seat_4 = CFrame.lookAt(Vector3.new(1.25, 2.85, 2.1092), Vector3.new(1.25, 2.85, 1.1092)),
			StarPivot = CFrame.lookAt(Vector3.new(0, 8.95, -4.2908), Vector3.new(0, 8.95, -5.2908)),
			Board = CFrame.lookAt(Vector3.new(-3.95, 0, 0.1092), Vector3.new(-3.95, 0, -0.8908)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 9.55, -4.2908),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.25 },
		attrs = {
			CollectionId = "LtdNoelSleigh",
			Rarity = "Limited",
			SlotType = "Monument",
		},
	},
	MET_Collection_StatueChamois = {
		colliders = {
			{ name = "Plinth", cf = CFrame.new(0, 0.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.400, 0.800, 12.400) },
			{ name = "Die", cf = CFrame.new(0, 2.55, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.400, 3.500, 10.400) },
			{ name = "Rock", cf = CFrame.new(0, 5.035, 0.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 1.470, 5.700) },
		},
		markers = {
			Spawn = CFrame.lookAt(Vector3.new(0, 0, -8.5), Vector3.new(0, 0, -9.5)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0.9145, 14.84, -3.1177),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "StatueChamois",
			Rarity = "Legendary",
			SlotType = "Monument",
		},
	},
	MET_Collection_ClockAutomaton = {
		colliders = {
			{ name = "Plinth", cf = CFrame.new(0, 0.83, 0.375, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.600, 1.650, 8.600) },
			{ name = "Tower", cf = CFrame.new(0, 9.2, 0.375, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 15.100, 6.400) },
		},
		markers = {
			HandsPivot = CFrame.lookAt(Vector3.new(0, 13.7, -3.025), Vector3.new(0, 13.7, -4.025)),
			AutomatonPivot = CFrame.lookAt(Vector3.new(0, 9.3, -3.425), Vector3.new(0, 9.3, -4.425)),
			BellPivot = CFrame.lookAt(Vector3.new(0, 24.45, 0.375), Vector3.new(0, 24.45, -0.625)),
			Gather = CFrame.lookAt(Vector3.new(0, 0, -8.625), Vector3.new(0, 0, -7.625)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 16.4, -3.225),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "ClockAutomaton",
			Rarity = "Legendary",
			SlotType = "Monument",
		},
	},
	MET_Collection_Carousel = {
		colliders = {
			{ name = "Base", cf = CFrame.new(0, 0.575, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.700, 1.150, 9.700) },
			{ name = "Base45", cf = CFrame.new(0, 0.575, 0, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(9.700, 1.150, 9.700) },
			{ name = "Column", cf = CFrame.new(0, 6.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 10.100, 2.600) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(0, 4.836, -5), Vector3.new(1, 4.836, -5)),
			Seat_2 = CFrame.lookAt(Vector3.new(-4.3301, 5.336, -2.5), Vector3.new(-3.8301, 5.336, -3.366)),
			Seat_3 = CFrame.lookAt(Vector3.new(-4.3301, 4.836, 2.5), Vector3.new(-4.8301, 4.836, 1.634)),
			Seat_4 = CFrame.lookAt(Vector3.new(0, 5.336, 5), Vector3.new(-1, 5.336, 5)),
			Seat_5 = CFrame.lookAt(Vector3.new(4.3301, 4.836, 2.5), Vector3.new(3.8301, 4.836, 3.366)),
			Seat_6 = CFrame.lookAt(Vector3.new(4.3301, 5.336, -2.5), Vector3.new(4.8301, 5.336, -1.634)),
			RotorPivot = CFrame.lookAt(Vector3.new(0, 0.85, 0), Vector3.new(0, 0.85, -1)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 17.3, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "Carousel",
			Rarity = "Legendary",
			SlotType = "Monument",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v6, lot 2")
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
			local refl = REFLECT[key]
			if refl then
				part.Reflectance = refl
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
print(`[MET] collection v6, lot 2 : {done} modèle(s) finis`)
