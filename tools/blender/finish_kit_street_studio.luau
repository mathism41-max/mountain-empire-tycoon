--!strict
-- finish_kit_street_studio.luau : GÉNÉRÉ par tools/blender/model_kit_street.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit de la rue (lot F)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitStreet_Lamp_Classic", folder = "KitStreet", x = 5.41, y = 12.87, z = 2.44, parts = 7 }
--   FinishImport { name = "MET_KitStreet_Lamp_Double", folder = "KitStreet", x = 6.64, y = 13.45, z = 2.84, parts = 7 }
--   FinishImport { name = "MET_KitStreet_Lamp_Alpine", folder = "KitStreet", x = 7.32, y = 11.3, z = 2.64, parts = 8 }
--   FinishImport { name = "MET_KitStreet_Lamp_Low", folder = "KitStreet", x = 1.2, y = 5.71, z = 1.2, parts = 6 }
--   FinishImport { name = "MET_KitStreet_Planter_Long", folder = "KitStreet", x = 6.12, y = 3.73, z = 2.81, parts = 8 }
--   FinishImport { name = "MET_KitStreet_Planter_Square", folder = "KitStreet", x = 2.92, y = 3.8, z = 3.01, parts = 7 }
--   FinishImport { name = "MET_KitStreet_Bench_Cast", folder = "KitStreet", x = 7, y = 3.72, z = 2.53, parts = 4 }
--   FinishImport { name = "MET_KitStreet_Bin_Wood", folder = "KitStreet", x = 2.08, y = 3.26, z = 2.08, parts = 4 }
--   FinishImport { name = "MET_KitStreet_Path_Straight_8", folder = "KitStreet", x = 8, y = 0.45, z = 7.99, parts = 3 }
--   FinishImport { name = "MET_KitStreet_Path_Paved_8", folder = "KitStreet", x = 8, y = 0.45, z = 7.99, parts = 4 }
--   FinishImport { name = "MET_KitStreet_Path_Curve_8", folder = "KitStreet", x = 12, y = 0.45, z = 12, parts = 3 }
--   FinishImport { name = "MET_KitStreet_Path_Cross_8", folder = "KitStreet", x = 15.99, y = 0.5, z = 15.99, parts = 3 }
--   FinishImport { name = "MET_KitStreet_Curb_Snow_8", folder = "KitStreet", x = 7.99, y = 1.05, z = 1.23, parts = 4 }
--   FinishImport { name = "MET_KitStreet_Wall_Stone_8", folder = "KitStreet", x = 7.99, y = 2.6, z = 2.32, parts = 5 }
--   FinishImport { name = "MET_KitStreet_Steps_Stone_5", folder = "KitStreet", x = 8.2, y = 6.11, z = 21.63, parts = 4 }
--   FinishImport { name = "MET_KitStreet_Bridge_Stone", folder = "KitStreet", x = 44.04, y = 14.74, z = 10.3, parts = 7 }
--   FinishImport { name = "MET_KitStreet_Torrent_16", folder = "KitStreet", x = 24, y = 5, z = 15.99, parts = 6 }
--   FinishImport { name = "MET_KitStreet_Mailbox_A", folder = "KitStreet", x = 1.91, y = 5.69, z = 2.53, parts = 7 }
--   FinishImport { name = "MET_KitStreet_WoodShed_A", folder = "KitStreet", x = 14.45, y = 8.36, z = 8.4, parts = 9 }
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
	EndGrain = { color = "C99A62", material = Enum.Material.Wood },
	Berry = { color = "9E1F27", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitStreet_Lamp_Classic = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.875, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 1.750, 2.200) },
			{ name = "Body_2", cf = CFrame.new(0, 5.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 7.800, 1.200) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(1.45, 6.125, -0.05), Vector3.new(1.45, 6.125, -1.05)),
			Sign_Back = CFrame.lookAt(Vector3.new(1.45, 6.125, 0.05), Vector3.new(1.45, 6.125, 1.05)),
			Light = CFrame.new(0, 11.0804, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Lamp_Double = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 1.225, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 2.450, 2.600) },
			{ name = "Body_2", cf = CFrame.new(0, 7.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 9.600, 1.400) },
		},
		markers = {
			Light_1 = CFrame.new(-2.6, 11.274, 0),
			Light_2 = CFrame.new(2.6, 11.274, 0),
			Sign = CFrame.lookAt(Vector3.new(1.4, 5.875, -0.05), Vector3.new(1.4, 5.875, -1.05)),
			Sign_Back = CFrame.lookAt(Vector3.new(1.4, 5.875, 0.05), Vector3.new(1.4, 5.875, 1.05)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Lamp_Alpine = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 1.125, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.250, 2.400) },
			{ name = "Body_2", cf = CFrame.new(0, 6.625, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 8.750, 0.900) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(1.35, 5.55, -0.05), Vector3.new(1.35, 5.55, -1.05)),
			Sign_Back = CFrame.lookAt(Vector3.new(1.35, 5.55, 0.05), Vector3.new(1.35, 5.55, 1.05)),
			Light = CFrame.new(2.9, 8.57, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Lamp_Low = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.95, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 3.900, 1.100) },
		},
		markers = {
			Light = CFrame.new(0, 4.5624, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Planter_Long = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.300, 2.600) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 1.05, -1.41), Vector3.new(0, 1.05, -2.41)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Planter_Square = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 2.500, 2.800) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Bench_Cast = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.85, -0.025, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 1.700, 1.850) },
			{ name = "Body_2", cf = CFrame.new(0, 2.65, 0.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.000, 1.900, 0.600) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-1.7, 1.75, -0.2), Vector3.new(-1.7, 1.75, -1.2)),
			Seat_2 = CFrame.lookAt(Vector3.new(0, 1.75, -0.2), Vector3.new(0, 1.75, -1.2)),
			Seat_3 = CFrame.lookAt(Vector3.new(1.7, 1.75, -0.2), Vector3.new(1.7, 1.75, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Bin_Wood = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.000, 2.000) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Path_Straight_8 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.300, 8.000) },
		},
		markers = {
			Snap_F = CFrame.lookAt(Vector3.new(0, 0, -4), Vector3.new(0, 0, -5)),
			Snap_B = CFrame.lookAt(Vector3.new(0, 0, 4), Vector3.new(0, 0, 5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Path_Paved_8 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.300, 8.000) },
		},
		markers = {
			Snap_F = CFrame.lookAt(Vector3.new(0, 0, -4), Vector3.new(0, 0, -5)),
			Snap_B = CFrame.lookAt(Vector3.new(0, 0, 4), Vector3.new(0, 0, 5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Path_Curve_8 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(1.8463, 0.15, 4.4393, -0.1951, 0, 0.9808, 0, 1, 0, -0.9808, 0, -0.1951), size = Vector3.new(4.800, 0.300, 8.000) },
			{ name = "Body_2", cf = CFrame.new(0.6518, 0.15, 1.5554, -0.5556, 0, 0.8315, 0, 1, 0, -0.8315, 0, -0.5556), size = Vector3.new(4.800, 0.300, 8.000) },
			{ name = "Body_3", cf = CFrame.new(-1.5554, 0.15, -0.6518, -0.8315, 0, 0.5556, 0, 1, 0, -0.5556, 0, -0.8315), size = Vector3.new(4.800, 0.300, 8.000) },
			{ name = "Body_4", cf = CFrame.new(-4.4393, 0.15, -1.8463, -0.9808, 0, 0.1951, 0, 1, 0, -0.1951, 0, -0.9808), size = Vector3.new(4.800, 0.300, 8.000) },
		},
		markers = {
			Snap_A = CFrame.lookAt(Vector3.new(2, 0, 6), Vector3.new(2, 0, 7)),
			Snap_B = CFrame.lookAt(Vector3.new(-6, 0, -2), Vector3.new(-7, 0, -2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Path_Cross_8 = {
		colliders = {
			{ name = "Body_X", cf = CFrame.new(0, 0.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 0.300, 8.000) },
			{ name = "Body_Y", cf = CFrame.new(0, 0.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.300, 16.000) },
		},
		markers = {
			Snap_F = CFrame.lookAt(Vector3.new(0, 0, -8), Vector3.new(0, 0, -9)),
			Snap_B = CFrame.lookAt(Vector3.new(0, 0, 8), Vector3.new(0, 0, 9)),
			Snap_R = CFrame.lookAt(Vector3.new(8, 0, 0), Vector3.new(9, 0, 0)),
			Snap_L = CFrame.lookAt(Vector3.new(-8, 0, 0), Vector3.new(-9, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Curb_Snow_8 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.000, 1.000) },
		},
		markers = {
			Snap_L = CFrame.lookAt(Vector3.new(-4, 0, 0), Vector3.new(-5, 0, 0)),
			Snap_R = CFrame.lookAt(Vector3.new(4, 0, 0), Vector3.new(5, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Wall_Stone_8 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 2.600, 1.500) },
		},
		markers = {
			Snap_L = CFrame.lookAt(Vector3.new(-4, 0, 0), Vector3.new(-5, 0, 0)),
			Snap_R = CFrame.lookAt(Vector3.new(4, 0, 0), Vector3.new(5, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Steps_Stone_5 = {
		colliders = {
			{ name = "Step_1", cf = CFrame.new(0, 0.5, -5.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 1.000, 10.150) },
			{ name = "Step_2", cf = CFrame.new(0, 1, -4.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 2.000, 8.150) },
			{ name = "Step_3", cf = CFrame.new(0, 1.5, -3.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 3.000, 6.150) },
			{ name = "Step_4", cf = CFrame.new(0, 2, -2.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 4.000, 4.150) },
			{ name = "Step_5", cf = CFrame.new(0, 2.5, -1.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 5.000, 2.150) },
			{ name = "Cheek_L", cf = CFrame.new(-3.6, 2.85, -5.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 5.700, 10.600) },
			{ name = "Cheek_R", cf = CFrame.new(3.6, 2.85, -5.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.800, 5.700, 10.600) },
		},
		markers = {
			Top = CFrame.lookAt(Vector3.new(0, 5, -1), Vector3.new(0, 5, -2)),
			Bottom = CFrame.lookAt(Vector3.new(0, 0, -11), Vector3.new(0, 0, -10)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Bridge_Stone = {
		colliders = {
			{ name = "Deck_1", cf = CFrame.new(-19.0226, 5.1603, 0, 0.9529, -0.3032, 0, 0.3032, 0.9529, 0, 0, 0, 1), size = Vector3.new(5.822, 1.500, 7.800) },
			{ name = "Deck_2", cf = CFrame.new(-13.5838, 6.6437, 0, 0.9751, -0.2216, 0, 0.2216, 0.9751, 0, 0, 0, 1), size = Vector3.new(5.690, 1.500, 7.800) },
			{ name = "Deck_3", cf = CFrame.new(-8.1487, 7.6319, 0, 0.9908, -0.1351, 0, 0.1351, 0.9908, 0, 0, 0, 1), size = Vector3.new(5.601, 1.500, 7.800) },
			{ name = "Deck_4", cf = CFrame.new(-2.7159, 8.1258, 0, 0.999, -0.0454, 0, 0.0454, 0.999, 0, 0, 0, 1), size = Vector3.new(5.556, 1.500, 7.800) },
			{ name = "Deck_5", cf = CFrame.new(2.7159, 8.1258, 0, 0.999, 0.0454, 0, -0.0454, 0.999, 0, 0, 0, 1), size = Vector3.new(5.556, 1.500, 7.800) },
			{ name = "Deck_6", cf = CFrame.new(8.1487, 7.6319, 0, 0.9908, 0.1351, 0, -0.1351, 0.9908, 0, 0, 0, 1), size = Vector3.new(5.601, 1.500, 7.800) },
			{ name = "Deck_7", cf = CFrame.new(13.5838, 6.6437, 0, 0.9751, 0.2216, 0, -0.2216, 0.9751, 0, 0, 0, 1), size = Vector3.new(5.690, 1.500, 7.800) },
			{ name = "Deck_8", cf = CFrame.new(19.0226, 5.1603, 0, 0.9529, 0.3032, 0, -0.3032, 0.9529, 0, 0, 0, 1), size = Vector3.new(5.822, 1.500, 7.800) },
			{ name = "Parapet_S1", cf = CFrame.new(-9.475, 9.6247, 4.35, 0.988, -0.1547, 0, 0.1547, 0.988, 0, 0, 0, 1), size = Vector3.new(6.427, 3.500, 0.900) },
			{ name = "Parapet_S2", cf = CFrame.new(-3.15, 10.286, 4.35, 0.9986, -0.052, 0, 0.052, 0.9986, 0, 0, 0, 1), size = Vector3.new(6.309, 3.500, 0.900) },
			{ name = "Parapet_S3", cf = CFrame.new(3.15, 10.286, 4.35, 0.9986, 0.052, 0, -0.052, 0.9986, 0, 0, 0, 1), size = Vector3.new(6.309, 3.500, 0.900) },
			{ name = "Parapet_S4", cf = CFrame.new(9.475, 9.6247, 4.35, 0.988, 0.1547, 0, -0.1547, 0.988, 0, 0, 0, 1), size = Vector3.new(6.427, 3.500, 0.900) },
			{ name = "Pillar_SW", cf = CFrame.new(-13.6, 9.3464, 4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 4.950, 1.300) },
			{ name = "Wing_SW", cf = CFrame.new(-18.225, 7.3357, 4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.350, 4.671, 0.900) },
			{ name = "Pillar_SE", cf = CFrame.new(13.6, 9.3464, 4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 4.950, 1.300) },
			{ name = "Wing_SE", cf = CFrame.new(18.225, 7.3357, 4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.350, 4.671, 0.900) },
			{ name = "Parapet_N1", cf = CFrame.new(-9.475, 9.6247, -4.35, 0.988, -0.1547, 0, 0.1547, 0.988, 0, 0, 0, 1), size = Vector3.new(6.427, 3.500, 0.900) },
			{ name = "Parapet_N2", cf = CFrame.new(-3.15, 10.286, -4.35, 0.9986, -0.052, 0, 0.052, 0.9986, 0, 0, 0, 1), size = Vector3.new(6.309, 3.500, 0.900) },
			{ name = "Parapet_N3", cf = CFrame.new(3.15, 10.286, -4.35, 0.9986, 0.052, 0, -0.052, 0.9986, 0, 0, 0, 1), size = Vector3.new(6.309, 3.500, 0.900) },
			{ name = "Parapet_N4", cf = CFrame.new(9.475, 9.6247, -4.35, 0.988, 0.1547, 0, -0.1547, 0.988, 0, 0, 0, 1), size = Vector3.new(6.427, 3.500, 0.900) },
			{ name = "Pillar_NW", cf = CFrame.new(-13.6, 9.3464, -4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 4.950, 1.300) },
			{ name = "Wing_NW", cf = CFrame.new(-18.225, 7.3357, -4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.350, 4.671, 0.900) },
			{ name = "Pillar_NE", cf = CFrame.new(13.6, 9.3464, -4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 4.950, 1.300) },
			{ name = "Wing_NE", cf = CFrame.new(18.225, 7.3357, -4.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.350, 4.671, 0.900) },
			{ name = "Abutment_W", cf = CFrame.new(-16, 2.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 4.500, 10.000) },
			{ name = "Abutment_E", cf = CFrame.new(16, 2.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 4.500, 10.000) },
		},
		markers = {
			Light_1 = CFrame.new(-13.6, 12.9834, 4.35),
			Light_2 = CFrame.new(13.6, 12.9834, 4.35),
			Light_3 = CFrame.new(-13.6, 12.9834, -4.35),
			Light_4 = CFrame.new(13.6, 12.9834, -4.35),
			Bank_W = CFrame.lookAt(Vector3.new(-22, 5, 0), Vector3.new(-23, 5, 0)),
			Bank_E = CFrame.lookAt(Vector3.new(22, 5, 0), Vector3.new(23, 5, 0)),
			Crown = CFrame.lookAt(Vector3.new(0, 9, 0), Vector3.new(1, 9, 0)),
			Water = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_Torrent_16 = {
		colliders = {
			{ name = "Bed", cf = CFrame.new(0, 0.24, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(19.200, 0.480, 16.000) },
			{ name = "Ice_W", cf = CFrame.new(-7.55, 0.575, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.300, 0.550, 16.000) },
			{ name = "Bank_W", cf = CFrame.new(-10.8, 2.6, 0, 0.5006, 0.8657, 0, -0.8657, 0.5006, 0, 0, 0, 1), size = Vector3.new(4.794, 0.600, 16.000) },
			{ name = "Ice_E", cf = CFrame.new(7.55, 0.575, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.300, 0.550, 16.000) },
			{ name = "Bank_E", cf = CFrame.new(10.8, 2.6, 0, 0.5006, -0.8657, 0, 0.8657, 0.5006, 0, 0, 0, 1), size = Vector3.new(4.794, 0.600, 16.000) },
		},
		markers = {
			Flow = CFrame.lookAt(Vector3.new(0, 0.5, 0), Vector3.new(0, 0.5, 1)),
			Snap_F = CFrame.lookAt(Vector3.new(0, 0, -8), Vector3.new(0, 0, -9)),
			Snap_B = CFrame.lookAt(Vector3.new(0, 0, 8), Vector3.new(0, 0, 9)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Water = 0.25 },
		attrs = {
		},
	},
	MET_KitStreet_Mailbox_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 1.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.500, 0.600) },
			{ name = "Body_2", cf = CFrame.new(0, 4.025, -0.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.150, 1.300) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 3.83, -1.02), Vector3.new(0, 3.83, -2.02)),
			Mail = CFrame.lookAt(Vector3.new(0, 4.3, -1.05), Vector3.new(0, 4.3, -2.05)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitStreet_WoodShed_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 3.8, 0.025, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.200, 7.600, 3.950) },
			{ name = "Block", cf = CFrame.new(5.6, 0.7, -2.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 1.400, 1.500) },
		},
		markers = {
			Axe = CFrame.new(5.5, 1.6, -2.05),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit de la rue (lot F)")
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
print(`[MET] kit de la rue (lot F) : {done} modèle(s) finis`)
