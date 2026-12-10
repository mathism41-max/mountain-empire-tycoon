--!strict
-- finish_collection_lotM1_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lotM1.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v7, lot M1
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_BrazierSummit", folder = "Collection", x = 12.37, y = 17.01, z = 12.2, parts = 5 }
--   FinishImport { name = "MET_Collection_SnowWheel", folder = "Collection", x = 20.64, y = 27.56, z = 9.85, parts = 5 }
--   FinishImport { name = "MET_Collection_Montgolfiere", folder = "Collection", x = 13.76, y = 36, z = 13.76, parts = 5 }
--   FinishImport { name = "MET_Collection_ForgeEmber", folder = "Collection", x = 13.4, y = 13.67, z = 11.6, parts = 5 }
--   FinishImport { name = "MET_Collection_GearParaglider", folder = "Collection", x = 13.59, y = 12.07, z = 4.27, parts = 5 }
--   FinishImport { name = "MET_Collection_AuroraSpire", folder = "Collection", x = 11.58, y = 23.25, z = 12.6, parts = 5 }
--   FinishImport { name = "MET_Collection_GearAuroraBoard", folder = "Collection", x = 3.82, y = 1.34, z = 9.4, parts = 5 }
--   FinishImport { name = "MET_Collection_GadgetAuroraWand", folder = "Collection", x = 1.55, y = 1.55, z = 3.87, parts = 4 }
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
	Ember = { color = "E8343F", material = Enum.Material.Neon },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	EmberRed = { color = "B3202A", material = Enum.Material.Fabric },
	Frost = { color = "CFE6F5", material = Enum.Material.Ice },
	Crystal = { color = "BFE9FF", material = Enum.Material.Ice },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	Aurora = { color = "59E8B5", material = Enum.Material.Neon },
	Lacquer = { color = "1B2A4E", material = Enum.Material.SmoothPlastic },
	LeatherDark = { color = "3E2C22", material = Enum.Material.Leather },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_BrazierSummit = {
		colliders = {
			{ name = "Tier1", cf = CFrame.new(0.0553, 1.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.197, 0.800, 12.197) },
			{ name = "Tier1_45", cf = CFrame.new(0.0553, 1.2, 0, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(12.197, 0.800, 12.197) },
			{ name = "Tier2", cf = CFrame.new(0.0553, 1.95, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.164, 0.700, 10.164) },
			{ name = "Tier2_45", cf = CFrame.new(0.0553, 1.95, 0, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(10.164, 0.700, 10.164) },
			{ name = "Tier3", cf = CFrame.new(0.0553, 2.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.131, 0.600, 8.131) },
			{ name = "Tier3_45", cf = CFrame.new(0.0553, 2.6, 0, 0.7071, 0, 0.7071, 0, 1, 0, -0.7071, 0, 0.7071), size = Vector3.new(8.131, 0.600, 8.131) },
			{ name = "Bowl", cf = CFrame.new(0.0553, 7.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 8.800, 6.000) },
		},
		markers = {
			Fire = CFrame.new(0.0553, 12.4, 0),
			Arrival_1 = CFrame.lookAt(Vector3.new(4.2553, 0.8, -7.2746), Vector3.new(3.7553, 0.8, -6.4086)),
			Arrival_2 = CFrame.lookAt(Vector3.new(0.0553, 0.8, -8.4), Vector3.new(0.0553, 0.8, -7.4)),
			Arrival_3 = CFrame.lookAt(Vector3.new(-4.1447, 0.8, -7.2746), Vector3.new(-3.6447, 0.8, -6.4086)),
			Arrival_4 = CFrame.lookAt(Vector3.new(0.0553, 0.8, 8.4), Vector3.new(0.0553, 0.8, 7.4)),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(0.0553, 14.2, 0),
				Ember_2 = CFrame.new(0.9553, 13.2, -0.5),
				Ember_3 = CFrame.new(-0.7447, 13.6, 0.6),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "BrazierSummit",
			Rarity = "Mythic",
			SlotType = "Monument",
		},
	},
	MET_Collection_SnowWheel = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 0.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 0.600, 5.600) },
			{ name = "Step", cf = CFrame.new(0, 0.15, -3.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 0.300, 0.800) },
			{ name = "Sill_B", cf = CFrame.new(0, 0.25, 4.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.600, 0.500, 0.600) },
			{ name = "Leg_LB", cf = CFrame.new(-3.5, 8.85, 3.8, 0.9223, 0.3866, 0, -0.3866, 0.9223, 0, 0, 0, 1), size = Vector3.new(0.700, 18.178, 0.700) },
			{ name = "Leg_RB", cf = CFrame.new(3.5, 8.85, 3.8, 0.9223, -0.3866, 0, 0.3866, 0.9223, 0, 0, 0, 1), size = Vector3.new(0.700, 18.178, 0.700) },
			{ name = "Sill_F", cf = CFrame.new(0, 0.25, -4.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.600, 0.500, 0.600) },
			{ name = "Leg_LF", cf = CFrame.new(-3.5, 8.85, -3.8, 0.9223, 0.3866, 0, -0.3866, 0.9223, 0, 0, 0, 1), size = Vector3.new(0.700, 18.178, 0.700) },
			{ name = "Leg_RF", cf = CFrame.new(3.5, 8.85, -3.8, 0.9223, -0.3866, 0, 0.3866, 0.9223, 0, 0, 0, 1), size = Vector3.new(0.700, 18.178, 0.700) },
		},
		markers = {
			RotorPivot = CFrame.lookAt(Vector3.new(0, 17.2, 0), Vector3.new(0, 17.2, -1)),
			Board = CFrame.lookAt(Vector3.new(0, 0.6, -3.4), Vector3.new(0, 0.6, -2.4)),
			Cabin_1 = CFrame.lookAt(Vector3.new(0, 7.2, 0), Vector3.new(0, 7.2, -1)),
			Seat_1 = CFrame.lookAt(Vector3.new(0, 2, 0.75), Vector3.new(0, 2, -0.25)),
			Cabin_2 = CFrame.lookAt(Vector3.new(8.6603, 12.2, 0), Vector3.new(8.6603, 12.2, -1)),
			Seat_2 = CFrame.lookAt(Vector3.new(8.6603, 7, 0.75), Vector3.new(8.6603, 7, -0.25)),
			Cabin_3 = CFrame.lookAt(Vector3.new(8.6603, 22.2, 0), Vector3.new(8.6603, 22.2, -1)),
			Seat_3 = CFrame.lookAt(Vector3.new(8.6603, 17, 0.75), Vector3.new(8.6603, 17, -0.25)),
			Cabin_4 = CFrame.lookAt(Vector3.new(0, 27.2, 0), Vector3.new(0, 27.2, -1)),
			Seat_4 = CFrame.lookAt(Vector3.new(0, 22, 0.75), Vector3.new(0, 22, -0.25)),
			Cabin_5 = CFrame.lookAt(Vector3.new(-8.6603, 22.2, 0), Vector3.new(-8.6603, 22.2, -1)),
			Seat_5 = CFrame.lookAt(Vector3.new(-8.6603, 17, 0.75), Vector3.new(-8.6603, 17, -0.25)),
			Cabin_6 = CFrame.lookAt(Vector3.new(-8.6603, 12.2, 0), Vector3.new(-8.6603, 12.2, -1)),
			Seat_6 = CFrame.lookAt(Vector3.new(-8.6603, 7, 0.75), Vector3.new(-8.6603, 7, -0.25)),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(0, 17.2, -2.9),
				Ember_2 = CFrame.new(0, 17.2, 2.9),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CabinCount = 6,
			CollectionId = "SnowWheel",
			Rarity = "Mythic",
			SlotType = "Monument",
		},
	},
	MET_Collection_Montgolfiere = {
		colliders = {
			{ name = "Floor", cf = CFrame.new(0, 0.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 0.300, 5.000) },
			{ name = "Wall_X", cf = CFrame.new(2.35, 1.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 2.500, 5.000) },
			{ name = "Wall_x", cf = CFrame.new(-2.35, 1.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 2.500, 5.000) },
			{ name = "Wall_Y", cf = CFrame.new(0, 1.25, -2.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 2.500, 0.300) },
			{ name = "Wall_y", cf = CFrame.new(0, 1.25, 2.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 2.500, 0.300) },
		},
		markers = {
			Burner = CFrame.lookAt(Vector3.new(0, 6.2, 0), Vector3.new(0, 7.2, 0)),
			Board = CFrame.lookAt(Vector3.new(0, 0, -3.4), Vector3.new(0, 0, -2.4)),
			BalloonPivot = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
			Seat_1 = CFrame.lookAt(Vector3.new(-1.2, 0.3, -1.2), Vector3.new(-1.2, 0.3, -2.2)),
			Seat_2 = CFrame.lookAt(Vector3.new(1.2, 0.3, -1.2), Vector3.new(1.2, 0.3, -2.2)),
			Seat_3 = CFrame.lookAt(Vector3.new(-1.2, 0.3, 1.2), Vector3.new(-1.2, 0.3, 0.2)),
			Seat_4 = CFrame.lookAt(Vector3.new(1.2, 0.3, 1.2), Vector3.new(1.2, 0.3, 0.2)),
			TetherTop_1 = CFrame.new(2.55, 2.3, -2.55),
			Tether_1 = CFrame.new(6.6, 0, -6.6),
			TetherTop_2 = CFrame.new(-2.55, 2.3, -2.55),
			Tether_2 = CFrame.new(-6.6, 0, -6.6),
			TetherTop_3 = CFrame.new(-2.55, 2.3, 2.55),
			Tether_3 = CFrame.new(-6.6, 0, 6.6),
			TetherTop_4 = CFrame.new(2.55, 2.3, 2.55),
			Tether_4 = CFrame.new(6.6, 0, 6.6),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(0, 7, 0),
				Ember_2 = CFrame.new(0, 9.5, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "Montgolfiere",
			Rarity = "Mythic",
			SlotType = "Monument",
		},
	},
	MET_Collection_ForgeEmber = {
		colliders = {
			{ name = "Slab", cf = CFrame.new(0, 0.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(13.400, 0.500, 11.600) },
			{ name = "Hearth", cf = CFrame.new(-2.6, 1.95, 2.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.500, 2.900, 3.900) },
			{ name = "Chimney", cf = CFrame.new(-2.6, 10.4, 2.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 6.000, 1.400) },
			{ name = "AnvilBlock", cf = CFrame.new(2.6, 1.9, -1.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 2.800, 2.200) },
			{ name = "Bellows", cf = CFrame.new(-4.1, 1.9, -1.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 2.800, 3.000) },
		},
		markers = {
			HammerPivot = CFrame.lookAt(Vector3.new(0.3, 4.1, -1.7), Vector3.new(0.3, 4.1, -2.7)),
			Strike = CFrame.lookAt(Vector3.new(2.45, 3.75, -1.65), Vector3.new(2.45, 4.75, -1.65)),
			Fire = CFrame.lookAt(Vector3.new(-2.6, 3.5, 2.4), Vector3.new(-2.6, 4.5, 2.4)),
			SharpenCenter = CFrame.lookAt(Vector3.new(0, 0.5, -2.5), Vector3.new(0, 0.5, -3.5)),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(2.45, 3.85, -1.6),
				Ember_2 = CFrame.new(-2.6, 3.7, 2.4),
				Ember_3 = CFrame.new(-2.6, 13.8, 2.6),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "ForgeEmber",
			Rarity = "Mythic",
			SlotType = "Monument",
		},
	},
	MET_Collection_GearParaglider = {
		colliders = {
		},
		markers = {
			BodyBackAttachment = CFrame.lookAt(Vector3.new(0, 1.29, 0.2565), Vector3.new(0, 1.29, -0.7435)),
			WingCenter = CFrame.lookAt(Vector3.new(0, 11.49, -0.4435), Vector3.new(0, 11.49, -1.4435)),
		},
		hosts = {
			Embers = {
				Ember_L = CFrame.new(-6.6511, 9.1312, -1.1235),
				Ember_R = CFrame.new(6.6511, 9.1312, -1.1235),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			BodyAttach = "BodyBackAttachment",
			CollectionId = "GearParaglider",
			Rarity = "Mythic",
			SlotType = "Hold",
		},
	},
	MET_Collection_AuroraSpire = {
		colliders = {
			{ name = "Tier1_0", cf = CFrame.new(0.0606, 1.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.300, 0.800, 10.912) },
			{ name = "Tier1_1", cf = CFrame.new(0.0606, 1.15, 0, 0.5, 0, 0.866, 0, 1, 0, -0.866, 0, 0.5), size = Vector3.new(6.300, 0.800, 10.912) },
			{ name = "Tier1_2", cf = CFrame.new(0.0606, 1.15, 0, -0.5, 0, 0.866, 0, 1, 0, -0.866, 0, -0.5), size = Vector3.new(6.300, 0.800, 10.912) },
			{ name = "Tier2_0", cf = CFrame.new(0.0606, 1.95, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 0.800, 8.314) },
			{ name = "Tier2_1", cf = CFrame.new(0.0606, 1.95, 0, 0.5, 0, 0.866, 0, 1, 0, -0.866, 0, 0.5), size = Vector3.new(4.800, 0.800, 8.314) },
			{ name = "Tier2_2", cf = CFrame.new(0.0606, 1.95, 0, -0.5, 0, 0.866, 0, 1, 0, -0.866, 0, -0.5), size = Vector3.new(4.800, 0.800, 8.314) },
			{ name = "Tier3_0", cf = CFrame.new(0.0606, 2.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.500, 5.543) },
			{ name = "Tier3_1", cf = CFrame.new(0.0606, 2.6, 0, 0.5, 0, 0.866, 0, 1, 0, -0.866, 0, 0.5), size = Vector3.new(3.200, 0.500, 5.543) },
			{ name = "Tier3_2", cf = CFrame.new(0.0606, 2.6, 0, -0.5, 0, 0.866, 0, 1, 0, -0.866, 0, -0.5), size = Vector3.new(3.200, 0.500, 5.543) },
			{ name = "Spire", cf = CFrame.new(0.0606, 9.85, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 14.000, 2.500) },
		},
		markers = {
			Chime = CFrame.new(0.0606, 12.35, 0),
			AuroraCenter = CFrame.new(0.0606, 12.85, 0),
			Arrival_1 = CFrame.lookAt(Vector3.new(3.9606, 0.75, -6.755), Vector3.new(3.4606, 0.75, -5.889)),
			Arrival_2 = CFrame.lookAt(Vector3.new(0.0606, 0.75, -7.8), Vector3.new(0.0606, 0.75, -6.8)),
			Arrival_3 = CFrame.lookAt(Vector3.new(-3.8394, 0.75, -6.755), Vector3.new(-3.3394, 0.75, -5.889)),
			Arrival_4 = CFrame.lookAt(Vector3.new(0.0606, 0.75, 7.8), Vector3.new(0.0606, 0.75, 6.8)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0.0606, 23.05, 0),
			},
			Dust = {
				Dust_1 = CFrame.new(0.0606, 3.85, 0),
				Dust_2 = CFrame.new(0.0606, 17.85, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.25 },
		attrs = {
			CollectionId = "AuroraSpire",
			Rarity = "Divine",
			SlotType = "Monument",
		},
	},
	MET_Collection_GearAuroraBoard = {
		colliders = {
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 0.6, -1.6518), Vector3.new(1, 0.6, -1.6518)),
			Foot_Front = CFrame.lookAt(Vector3.new(0, 0.6, -2.6018), Vector3.new(1, 0.6, -2.6018)),
			Foot_Back = CFrame.lookAt(Vector3.new(0, 0.6, -0.7018), Vector3.new(1, 0.6, -0.7018)),
			Nose = CFrame.lookAt(Vector3.new(0, 1.1612, -4.7018), Vector3.new(0, 1.1612, -5.7018)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 0.65, -1.6518),
			},
			Trails = {
				Trail_L = CFrame.new(-0.6, 0.95, 4.6482),
				Trail_R = CFrame.new(0.6, 0.95, 4.6482),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.25 },
		attrs = {
			RidePose = "Board",
			CollectionId = "GearAuroraBoard",
			Rarity = "Divine",
			SlotType = "Hold",
		},
	},
	MET_Collection_GadgetAuroraWand = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 0.7761, 0.8663), Vector3.new(0, 0.7761, -0.1337)),
			Tip = CFrame.lookAt(Vector3.new(0, 0.7761, -1.4337), Vector3.new(0, 0.7761, -2.4337)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 0.7761, -1.4337),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.25 },
		attrs = {
			HoldAttach = "RightGripAttachment",
			CollectionId = "GadgetAuroraWand",
			Rarity = "Divine",
			SlotType = "Instant",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v7, lot M1")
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
-- Lot M1 : nacelles de la grande roue. Le FBX n'en contient qu'une (groupe `Cabin`, au repère `Cabin_1`) ; on la recopie
-- aux repères `Cabin_2` à `Cabin_6` (translation seule : la nacelle reste verticale ; même MeshId, une seule image du
-- maillage en mémoire). Ne refait rien si les copies existent déjà.
for _, root in Selection:Get() do
	if not (root:IsA("Model") and root.Name == "MET_Collection_SnowWheel") then
		continue
	end
	local markers = root:FindFirstChild("Markers")
	local a1 = markers and markers:FindFirstChild("Cabin_1")
	if not (a1 and a1:IsA("Attachment")) then
		warn("[MET] MET_Collection_SnowWheel : repère Cabin_1 introuvable, nacelles non recopiées")
		continue
	end
	local master: { MeshPart } = {}
	for _, d in root:GetDescendants() do
		if d:IsA("MeshPart") and string.find(d.Name, "_Cabin_", 1, true) then
			table.insert(master, d)
		end
	end
	local made = 0
	for k = 2, 6 do
		local ak = (markers :: Instance):FindFirstChild("Cabin_" .. k)
		if not (ak and ak:IsA("Attachment")) then
			warn(`[MET] MET_Collection_SnowWheel : repère Cabin_{k} introuvable`)
			continue
		end
		local delta = ak.WorldPosition - (a1 :: Attachment).WorldPosition
		for _, m in master do
			local newName = (string.gsub(m.Name, "_Cabin_", `_Cabin{k}_`))
			if root:FindFirstChild(newName, true) then
				continue
			end
			local c = m:Clone()
			c.Name = newName
			c.CFrame = m.CFrame + delta
			c.Parent = m.Parent
			made += 1
		end
	end
	print(`[MET] MET_Collection_SnowWheel : {made} MeshParts de nacelle recopiées ({#master} par nacelle)`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] collection v7, lot M1 : {done} modèle(s) finis`)
