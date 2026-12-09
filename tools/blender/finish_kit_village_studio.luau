--!strict
-- finish_kit_village_studio.luau : GÉNÉRÉ par tools/blender/model_kit_village.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit village 1
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitV_Wall_Wood_Plain8", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Wood_Plain4", folder = "KitVillage", x = 3.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Wood_Window", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Wood_Door", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Stone_Plain8", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 2 }
--   FinishImport { name = "MET_KitV_Wall_Stone_Plain4", folder = "KitVillage", x = 3.99, y = 10, z = 2, parts = 2 }
--   FinishImport { name = "MET_KitV_Wall_Stone_Window", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Stone_Door", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Plaster_Plain8", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Plaster_Plain4", folder = "KitVillage", x = 3.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Plaster_Window", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Plaster_Door", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Wood_Shop", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Plaster_Shop", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Corner_Timber", folder = "KitVillage", x = 2, y = 10, z = 2, parts = 2 }
--   FinishImport { name = "MET_KitV_Corner_Stone", folder = "KitVillage", x = 4.4, y = 10, z = 4.4, parts = 3 }
--   FinishImport { name = "MET_KitV_Plinth_8", folder = "KitVillage", x = 7.99, y = 1.66, z = 2, parts = 4 }
--   FinishImport { name = "MET_KitV_Plinth_4", folder = "KitVillage", x = 3.99, y = 1.66, z = 2, parts = 4 }
--   FinishImport { name = "MET_KitV_Plinth_Corner", folder = "KitVillage", x = 2, y = 1.68, z = 2, parts = 4 }
--   FinishImport { name = "MET_KitV_Band_8", folder = "KitVillage", x = 7.99, y = 0.72, z = 0.6, parts = 3 }
--   FinishImport { name = "MET_KitV_Band_4", folder = "KitVillage", x = 3.99, y = 0.72, z = 0.6, parts = 3 }
--   FinishImport { name = "MET_KitV_Window_A", folder = "KitVillage", x = 4.2, y = 8.72, z = 1.1, parts = 6 }
--   FinishImport { name = "MET_KitV_Window_Shop", folder = "KitVillage", x = 7.2, y = 8.8, z = 1.9, parts = 6 }
--   FinishImport { name = "MET_KitV_Shutters_A", folder = "KitVillage", x = 6.68, y = 8.05, z = 0.88, parts = 2 }
--   FinishImport { name = "MET_KitV_Door_Plank", folder = "KitVillage", x = 5.2, y = 8.25, z = 1, parts = 6 }
--   FinishImport { name = "MET_KitV_Door_Glazed", folder = "KitVillage", x = 5.2, y = 8.25, z = 1, parts = 6 }
--   FinishImport { name = "MET_KitV_FlowerBox", folder = "KitVillage", x = 3.6, y = 4.45, z = 2.7, parts = 5 }
--   FinishImport { name = "MET_KitV_Gable_S16_Wood", folder = "KitVillage", x = 15.99, y = 5.95, z = 2, parts = 7 }
--   FinishImport { name = "MET_KitV_Gable_S16_Plaster", folder = "KitVillage", x = 15.99, y = 5.95, z = 2, parts = 7 }
--   FinishImport { name = "MET_KitV_Roof_S16_Mid8", folder = "KitVillage", x = 19.9, y = 9.29, z = 7.99, parts = 5 }
--   FinishImport { name = "MET_KitV_Roof_S16_Mid4", folder = "KitVillage", x = 19.9, y = 9.29, z = 3.99, parts = 5 }
--   FinishImport { name = "MET_KitV_Roof_S16_End", folder = "KitVillage", x = 19.9, y = 9.29, z = 3.5, parts = 5 }
--   FinishImport { name = "MET_KitV_Gable_S24_Wood", folder = "KitVillage", x = 23.99, y = 8.75, z = 2, parts = 7 }
--   FinishImport { name = "MET_KitV_Gable_S24_Plaster", folder = "KitVillage", x = 23.99, y = 8.75, z = 2, parts = 7 }
--   FinishImport { name = "MET_KitV_Roof_S24_Mid8", folder = "KitVillage", x = 27.9, y = 12.1, z = 7.99, parts = 5 }
--   FinishImport { name = "MET_KitV_Roof_S24_Mid4", folder = "KitVillage", x = 27.9, y = 12.1, z = 3.99, parts = 5 }
--   FinishImport { name = "MET_KitV_Roof_S24_End", folder = "KitVillage", x = 27.9, y = 12.1, z = 3.5, parts = 5 }
--   FinishImport { name = "MET_KitV_Roof_S16_Hip", folder = "KitVillage", x = 19.9, y = 9.29, z = 16.65, parts = 4 }
--   FinishImport { name = "MET_KitV_Roof_LeanTo_8", folder = "KitVillage", x = 7.99, y = 4.43, z = 14.46, parts = 5 }
--   FinishImport { name = "MET_KitV_Chimney_Stone", folder = "KitVillage", x = 2.8, y = 9.15, z = 2.8, parts = 4 }
--   FinishImport { name = "MET_KitV_Chimney_Stove", folder = "KitVillage", x = 1.6, y = 5.92, z = 1.52, parts = 3 }
--   FinishImport { name = "MET_KitV_Steps_Stone", folder = "KitVillage", x = 5.28, y = 1.5, z = 6, parts = 3 }
--   FinishImport { name = "MET_KitV_Stairs_Wood", folder = "KitVillage", x = 17.77, y = 14.92, z = 5.79, parts = 5 }
--   FinishImport { name = "MET_KitV_Balcony_8", folder = "KitVillage", x = 7.99, y = 2.15, z = 8, parts = 4 }
--   FinishImport { name = "MET_KitV_Railing_8", folder = "KitVillage", x = 8.48, y = 3.66, z = 0.48, parts = 4 }
--   FinishImport { name = "MET_KitV_Railing_4", folder = "KitVillage", x = 4.48, y = 3.66, z = 0.48, parts = 4 }
--   FinishImport { name = "MET_KitV_Deck_4x4", folder = "KitVillage", x = 3.99, y = 1.5, z = 3.99, parts = 4 }
--   FinishImport { name = "MET_KitV_Deck_8x4", folder = "KitVillage", x = 7.99, y = 1.5, z = 3.99, parts = 4 }
--   FinishImport { name = "MET_KitV_Stilt_10", folder = "KitVillage", x = 1.3, y = 10, z = 1.3, parts = 4 }
--   FinishImport { name = "MET_KitV_Post_Timber", folder = "KitVillage", x = 3.64, y = 8.04, z = 1.2, parts = 3 }
--   FinishImport { name = "MET_KitV_Fence_Rail_8", folder = "KitVillage", x = 8.68, y = 3.4, z = 0.68, parts = 4 }
--   FinishImport { name = "MET_KitV_Fence_Picket_8", folder = "KitVillage", x = 8.48, y = 3.56, z = 0.68, parts = 4 }
--   FinishImport { name = "MET_KitV_Fence_Gate_4", folder = "KitVillage", x = 4.6, y = 4.28, z = 0.72, parts = 5 }
--   FinishImport { name = "MET_KitV_Fence_Pillar_Stone", folder = "KitVillage", x = 1.9, y = 4.15, z = 1.9, parts = 4 }
--   FinishImport { name = "MET_KitV_Sign_Board", folder = "KitVillage", x = 6.32, y = 2.22, z = 0.89, parts = 5 }
--   FinishImport { name = "MET_KitV_Sign_Hanging", folder = "KitVillage", x = 0.7, y = 3.9, z = 6.97, parts = 5 }
--   FinishImport { name = "MET_KitV_Sign_Lit", folder = "KitVillage", x = 7.32, y = 3, z = 3.74, parts = 6 }
--   FinishImport { name = "MET_KitV_Lamp_Street", folder = "KitVillage", x = 2.01, y = 11.96, z = 1.24, parts = 4 }
--   FinishImport { name = "MET_KitV_Lamp_Wall", folder = "KitVillage", x = 0.69, y = 1.95, z = 2.79, parts = 3 }
--   FinishImport { name = "MET_KitV_Table_Terrace", folder = "KitVillage", x = 4.2, y = 2.65, z = 2.36, parts = 3 }
--   FinishImport { name = "MET_KitV_Chair_Terrace", folder = "KitVillage", x = 1.7, y = 3.4, z = 1.6, parts = 3 }
--   FinishImport { name = "MET_KitV_Bench_Wood", folder = "KitVillage", x = 5.6, y = 3.42, z = 2.26, parts = 4 }
--   FinishImport { name = "MET_KitV_Parasol", folder = "KitVillage", x = 6.28, y = 8.15, z = 6.28, parts = 6 }
--   FinishImport { name = "MET_KitV_Brasero", folder = "KitVillage", x = 2.4, y = 3.12, z = 2.4, parts = 4 }
--   FinishImport { name = "MET_KitV_Plaid", folder = "KitVillage", x = 1.32, y = 1.6, z = 0.64, parts = 3 }
--   FinishImport { name = "MET_KitV_Garland_8", folder = "KitVillage", x = 8.16, y = 1.75, z = 0.37, parts = 3 }
--   FinishImport { name = "MET_KitV_Awning_8", folder = "KitVillage", x = 8, y = 2.67, z = 8.12, parts = 5 }
--   FinishImport { name = "MET_KitV_Veranda_Post", folder = "KitVillage", x = 1.2, y = 10, z = 1.2, parts = 3 }
--   FinishImport { name = "MET_KitV_Veranda_Panel_4", folder = "KitVillage", x = 3.2, y = 10, z = 0.6, parts = 4 }
--   FinishImport { name = "MET_KitV_Veranda_Roof_4", folder = "KitVillage", x = 4.1, y = 3.14, z = 17.36, parts = 5 }
--   FinishImport { name = "MET_KitV_Woodpile_4", folder = "KitVillage", x = 4.54, y = 2, z = 2.46, parts = 4 }
--   FinishImport { name = "MET_KitV_Wall_Look1_Plain8", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 2 }
--   FinishImport { name = "MET_KitV_Wall_Look1_Plain4", folder = "KitVillage", x = 3.99, y = 10, z = 2, parts = 2 }
--   FinishImport { name = "MET_KitV_Wall_Look1_Window", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Wall_Look1_Door", folder = "KitVillage", x = 7.99, y = 10, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Corner_Look1", folder = "KitVillage", x = 2, y = 10, z = 2, parts = 2 }
--   FinishImport { name = "MET_KitV_Plinth_Look1_8", folder = "KitVillage", x = 7.99, y = 1.66, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Plinth_Look1_Corner", folder = "KitVillage", x = 2, y = 1.68, z = 2, parts = 3 }
--   FinishImport { name = "MET_KitV_Roof_Look1_S24_Mid8", folder = "KitVillage", x = 27, y = 3.1, z = 7.99, parts = 4 }
--   FinishImport { name = "MET_KitV_Roof_Look1_S24_End", folder = "KitVillage", x = 27, y = 1.45, z = 3, parts = 3 }
--   FinishImport { name = "MET_KitV_House_A", folder = "KitVillage", x = 30, y = 21.55, z = 26.08, parts = 12 }
--   FinishImport { name = "MET_KitV_House_B", folder = "KitVillage", x = 38.46, y = 20.65, z = 22, parts = 13 }
--   FinishImport { name = "MET_KitV_House_C", folder = "KitVillage", x = 33.28, y = 30.65, z = 28.77, parts = 14 }
--   FinishImport { name = "MET_KitV_House_A_Look1", folder = "KitVillage", x = 27, y = 14.6, z = 22, parts = 8 }
--   FinishImport { name = "MET_KitV_Storey_W20", folder = "KitVillage", x = 23.5, y = 20.42, z = 24.48, parts = 10 }
--   FinishImport { name = "MET_KitV_Storey_W24", folder = "KitVillage", x = 27.5, y = 20.42, z = 24.48, parts = 10 }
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
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitV_Wall_Wood_Plain8 = {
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
	MET_KitV_Wall_Wood_Plain4 = {
		colliders = {
			{ name = "Wall", cf = CFrame.new(0, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 10.000, 1.000) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Wall_Wood_Window = {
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
	MET_KitV_Wall_Wood_Door = {
		colliders = {
			{ name = "Wall_L", cf = CFrame.new(-3, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 10.000, 1.000) },
			{ name = "Wall_R", cf = CFrame.new(3, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 10.000, 1.000) },
			{ name = "Wall_T", cf = CFrame.new(0, 8.75, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 2.500, 1.000) },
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
	MET_KitV_Wall_Stone_Plain8 = {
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
	MET_KitV_Wall_Stone_Plain4 = {
		colliders = {
			{ name = "Wall", cf = CFrame.new(0, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 10.000, 1.000) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Wall_Stone_Window = {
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
	MET_KitV_Wall_Stone_Door = {
		colliders = {
			{ name = "Wall_L", cf = CFrame.new(-3, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 10.000, 1.000) },
			{ name = "Wall_R", cf = CFrame.new(3, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 10.000, 1.000) },
			{ name = "Wall_T", cf = CFrame.new(0, 8.75, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 2.500, 1.000) },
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
	MET_KitV_Wall_Plaster_Plain8 = {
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
	MET_KitV_Wall_Plaster_Plain4 = {
		colliders = {
			{ name = "Wall", cf = CFrame.new(0, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 10.000, 1.000) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Wall_Plaster_Window = {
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
	MET_KitV_Wall_Plaster_Door = {
		colliders = {
			{ name = "Wall_L", cf = CFrame.new(-3, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 10.000, 1.000) },
			{ name = "Wall_R", cf = CFrame.new(3, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 10.000, 1.000) },
			{ name = "Wall_T", cf = CFrame.new(0, 8.75, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 2.500, 1.000) },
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
	MET_KitV_Wall_Wood_Shop = {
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
	MET_KitV_Wall_Plaster_Shop = {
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
	MET_KitV_Corner_Timber = {
		colliders = {
		},
		markers = {
			Corner = CFrame.new(0, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Corner_Stone = {
		colliders = {
		},
		markers = {
			Corner = CFrame.new(0, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Plinth_8 = {
		colliders = {
			{ name = "Plinth", cf = CFrame.new(0, 0.75, 0.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.500, 1.300) },
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 1.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Plinth_4 = {
		colliders = {
			{ name = "Plinth", cf = CFrame.new(0, 0.75, 0.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.300) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 1.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Plinth_Corner = {
		colliders = {
		},
		markers = {
			Corner = CFrame.new(0, 0, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Band_8 = {
		colliders = {
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 0.6, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Band_4 = {
		colliders = {
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 0.6, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Window_A = {
		colliders = {
		},
		markers = {
			Glow = CFrame.lookAt(Vector3.new(0, 5.75, 0.4), Vector3.new(0, 5.75, -0.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Window_Shop = {
		colliders = {
		},
		markers = {
			Glow = CFrame.lookAt(Vector3.new(0, 4.75, 0.5), Vector3.new(0, 4.75, -0.5)),
			Display = CFrame.lookAt(Vector3.new(0, 1.85, 0.8), Vector3.new(0, 1.85, -0.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Shutters_A = {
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
	MET_KitV_Door_Plank = {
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
	MET_KitV_Door_Glazed = {
		colliders = {
		},
		markers = {
			Door = CFrame.lookAt(Vector3.new(0, 0, -0.6), Vector3.new(0, 0, -1.6)),
			Glow = CFrame.lookAt(Vector3.new(0, 4.6, 0.4), Vector3.new(0, 4.6, -0.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_FlowerBox = {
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
	MET_KitV_Gable_S16_Wood = {
		colliders = {
		},
		markers = {
			Snap_Base = CFrame.new(0, 0, 0),
			Glow = CFrame.lookAt(Vector3.new(0, 2.45, -0.2), Vector3.new(0, 2.45, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Gable_S16_Plaster = {
		colliders = {
		},
		markers = {
			Snap_Base = CFrame.new(0, 0, 0),
			Glow = CFrame.lookAt(Vector3.new(0, 2.45, -0.2), Vector3.new(0, 2.45, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S16_Mid8 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 8.9948, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S16_Mid4 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 8.9948, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S16_End = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 8.9948, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Gable_S24_Wood = {
		colliders = {
		},
		markers = {
			Snap_Base = CFrame.new(0, 0, 0),
			Glow = CFrame.lookAt(Vector3.new(0, 3, -0.2), Vector3.new(0, 3, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Gable_S24_Plaster = {
		colliders = {
		},
		markers = {
			Snap_Base = CFrame.new(0, 0, 0),
			Glow = CFrame.lookAt(Vector3.new(0, 3, -0.2), Vector3.new(0, 3, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S24_Mid8 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 11.7957, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S24_Mid4 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 11.7957, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S24_End = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 11.7957, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_S16_Hip = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.0503, 0),
			Ridge = CFrame.new(0, 8.9948, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_LeanTo_8 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 3.475, 0),
			PostTop_L = CFrame.new(-3.6, 0.4912, -6),
			PostTop_R = CFrame.new(3.6, 0.4912, -6),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Chimney_Stone = {
		colliders = {
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(0, 8.4, 0), Vector3.new(0, 9.4, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Chimney_Stove = {
		colliders = {
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(0, 5.15, 0), Vector3.new(0, 6.15, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Steps_Stone = {
		colliders = {
			{ name = "Step_1", cf = CFrame.new(0, 0.25, -1.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.5, -1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3", cf = CFrame.new(0, 0.75, -0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
		},
		markers = {
			Top = CFrame.lookAt(Vector3.new(0, 1.5, -0.5), Vector3.new(0, 1.5, -1.5)),
			Bottom = CFrame.lookAt(Vector3.new(0, 0, -3.4), Vector3.new(0, 0, -2.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Stairs_Wood = {
		colliders = {
			{ name = "Ramp", cf = CFrame.new(0, 5.75, 0, 0.7936, -0.6084, 0, 0.6084, 0.7936, 0, 0, 0, 1), size = Vector3.new(18.901, 0.400, 3.600) },
		},
		markers = {
			Bottom = CFrame.lookAt(Vector3.new(-8.1, 0.25, 0), Vector3.new(-9.1, 0.25, 0)),
			Top = CFrame.lookAt(Vector3.new(7.5, 11.5, 0), Vector3.new(8.5, 11.5, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Balcony_8 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 1.6, -2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 4.000) },
		},
		markers = {
			Floor = CFrame.new(0, 2, -2),
			Rail_Front = CFrame.new(0, 2, -3.75),
			Rail_L = CFrame.new(-3.75, 2, -2),
			Rail_R = CFrame.new(3.75, 2, -2),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Railing_8 = {
		colliders = {
			{ name = "Rail", cf = CFrame.new(0, 1.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.500, 0.500) },
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 3.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Railing_4 = {
		colliders = {
			{ name = "Rail", cf = CFrame.new(0, 1.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 3.500, 0.500) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 3.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Deck_4x4 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 4.000) },
		},
		markers = {
			Floor = CFrame.new(0, 1.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Deck_8x4 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.500, 4.000) },
		},
		markers = {
			Floor = CFrame.new(0, 1.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Stilt_10 = {
		colliders = {
			{ name = "Stilt", cf = CFrame.new(0, 5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 10.000, 1.300) },
		},
		markers = {
			Top = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Post_Timber = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 8.000, 1.200) },
		},
		markers = {
			Top = CFrame.new(0, 8, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Fence_Rail_8 = {
		colliders = {
			{ name = "Fence", cf = CFrame.new(0, 1.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.200, 0.700) },
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 3.2, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Fence_Picket_8 = {
		colliders = {
			{ name = "Fence", cf = CFrame.new(0, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.400, 0.700) },
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 3.4, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Fence_Gate_4 = {
		colliders = {
			{ name = "Gate", cf = CFrame.new(0, 1.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.500, 3.800, 0.700) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 3.8, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Fence_Pillar_Stone = {
		colliders = {
			{ name = "Pillar", cf = CFrame.new(0, 1.95, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 3.900, 1.600) },
		},
		markers = {
			Rail_L = CFrame.new(-0.8, 0, 0),
			Rail_R = CFrame.new(0.8, 0, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Sign_Board = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 1.1, -0.325), Vector3.new(0, 1.1, -1.325)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Sign_Hanging = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0.11, 1, -1.8), Vector3.new(1.11, 1, -1.8)),
			Sign_B = CFrame.lookAt(Vector3.new(-0.11, 1, -1.8), Vector3.new(-1.11, 1, -1.8)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Sign_Lit = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 1, -0.325), Vector3.new(0, 1, -1.325)),
			Light_1 = CFrame.lookAt(Vector3.new(-2.2, 2.2, -1.45), Vector3.new(-2.2, 1.2, -0.85)),
			Light_2 = CFrame.lookAt(Vector3.new(2.2, 2.2, -1.45), Vector3.new(2.2, 1.2, -0.85)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Lamp_Street = {
		colliders = {
			{ name = "Pole", cf = CFrame.new(0, 5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 10.000, 1.200) },
		},
		markers = {
			Light_1 = CFrame.new(0, 10.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Lamp_Wall = {
		colliders = {
		},
		markers = {
			Light_1 = CFrame.new(0, 0.55, -1.05),
			Mount = CFrame.lookAt(Vector3.new(0, 1, 0), Vector3.new(0, 1, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Table_Terrace = {
		colliders = {
			{ name = "Table", cf = CFrame.new(0, 1.325, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 2.650, 2.400) },
		},
		markers = {
			Top = CFrame.new(0, 2.65, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Chair_Terrace = {
		colliders = {
			{ name = "Seat", cf = CFrame.new(0, 0.875, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.700, 1.750, 1.600) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 1.75, 0), Vector3.new(0, 1.75, -1)),
			Plaid = CFrame.lookAt(Vector3.new(0, 3.4, 0.69), Vector3.new(0, 3.4, -0.31)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Bench_Wood = {
		colliders = {
			{ name = "Seat", cf = CFrame.new(0, 0.875, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.600, 1.750, 1.300) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-1.2, 1.75, 0.2), Vector3.new(-1.2, 1.75, -0.8)),
			Seat_2 = CFrame.lookAt(Vector3.new(1.2, 1.75, 0.2), Vector3.new(1.2, 1.75, -0.8)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Parasol = {
		colliders = {
			{ name = "Mast", cf = CFrame.new(0, 3.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 7.400, 1.000) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Brasero = {
		colliders = {
			{ name = "Brasero", cf = CFrame.new(0, 1.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.200, 2.800, 2.200) },
		},
		markers = {
			Fire_1 = CFrame.lookAt(Vector3.new(0, 3.1, 0), Vector3.new(0, 4.1, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Plaid = {
		colliders = {
		},
		markers = {
			Hang = CFrame.new(0, 1.4, 0.05),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Garland_8 = {
		colliders = {
		},
		markers = {
			Hook_L = CFrame.new(-4, 1.6, 0),
			Hook_R = CFrame.new(4, 1.6, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Awning_8 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.5161, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Veranda_Post = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 10.000, 1.200) },
		},
		markers = {
			Top = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Veranda_Panel_4 = {
		colliders = {
			{ name = "Panel", cf = CFrame.new(0, 5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 10.000, 0.500) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
		},
	},
	MET_KitV_Veranda_Roof_4 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 2.728, 0),
			FrontBeam = CFrame.new(0, 0.55, -8.2),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
		},
	},
	MET_KitV_Woodpile_4 = {
		colliders = {
			{ name = "Pile", cf = CFrame.new(0, 0.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 1.800, 2.000) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Wall_Look1_Plain8 = {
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
	MET_KitV_Wall_Look1_Plain4 = {
		colliders = {
			{ name = "Wall", cf = CFrame.new(0, 5, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 10.000, 1.000) },
		},
		markers = {
			Snap_L = CFrame.new(-2, 0, 0),
			Snap_R = CFrame.new(2, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Wall_Look1_Window = {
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
	MET_KitV_Wall_Look1_Door = {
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
	MET_KitV_Corner_Look1 = {
		colliders = {
		},
		markers = {
			Corner = CFrame.new(0, 0, 0),
			Snap_Up = CFrame.new(0, 10, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Plinth_Look1_8 = {
		colliders = {
			{ name = "Plinth", cf = CFrame.new(0, 0.75, 0.35, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.500, 1.300) },
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Snap_Up = CFrame.new(0, 1.5, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Plinth_Look1_Corner = {
		colliders = {
		},
		markers = {
			Corner = CFrame.new(0, 0, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_Look1_S24_Mid8 = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 0, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Roof_Look1_S24_End = {
		colliders = {
		},
		markers = {
			WallTop = CFrame.new(0, 0, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_House_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 11.500, 16.000) },
			{ name = "Porch", cf = CFrame.new(0, 0.75, -10.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 1.500, 4.400) },
			{ name = "PorchRail", cf = CFrame.new(0, 3.25, -12.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 3.500, 0.500) },
			{ name = "PorchRail_L", cf = CFrame.new(-11.75, 3.25, -10.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.500, 4.400) },
			{ name = "Step_1", cf = CFrame.new(13.5, 0.25, -10.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 0.500, 4.000) },
			{ name = "Step_2", cf = CFrame.new(13, 0.5, -10.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 1.000, 4.000) },
			{ name = "Step_3", cf = CFrame.new(12.5, 0.75, -10.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 1.500, 4.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 1.5, -9.2), Vector3.new(0, 1.5, -10.2)),
			Smoke_1 = CFrame.lookAt(Vector3.new(5, 19.9, 3), Vector3.new(5, 20.9, 3)),
			Lights_1 = CFrame.new(3.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_House_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 11.500, 16.000) },
			{ name = "Step_1", cf = CFrame.new(0, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3", cf = CFrame.new(0, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
			{ name = "Post_N", cf = CFrame.new(18, 4, -3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 8.000, 1.200) },
			{ name = "Post_S", cf = CFrame.new(18, 4, 3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 8.000, 1.200) },
			{ name = "Woodpile", cf = CFrame.new(15, 0.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 1.800, 4.400) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 0, -11.4), Vector3.new(0, 0, -12.4)),
			Smoke_1 = CFrame.lookAt(Vector3.new(-6, 19.9, 2), Vector3.new(-6, 20.9, 2)),
			Lights_1 = CFrame.new(3.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_House_C = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 10.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 21.500, 16.000) },
			{ name = "Balcony", cf = CFrame.new(0, 11.1, -10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 4.000) },
			{ name = "BalconyRail", cf = CFrame.new(0, 13.25, -11.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.500, 0.500) },
			{ name = "Landing", cf = CFrame.new(-14.4, 11.35, -4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.300, 4.000) },
			{ name = "LandingRail_W", cf = CFrame.new(-16.15, 13.25, -4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 3.500, 4.000) },
			{ name = "LandingRail_N", cf = CFrame.new(-14.4, 13.25, -5.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 3.500, 0.500) },
			{ name = "StairRamp", cf = CFrame.new(-14.4, 5.75, 5.5, 0, -0, 1, 0.6084, 0.7936, 0, -0.7936, 0.6084, 0), size = Vector3.new(18.901, 0.400, 3.600) },
			{ name = "Stilt_WS", cf = CFrame.new(-15.7, 5.6, -2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 11.200, 1.200) },
			{ name = "Stilt_WN", cf = CFrame.new(-15.7, 5.6, -5.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 11.200, 1.200) },
			{ name = "Stilt_ES", cf = CFrame.new(-13.1, 5.6, -2.7, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 11.200, 1.200) },
			{ name = "Stilt_EN", cf = CFrame.new(-13.1, 5.6, -5.3, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 11.200, 1.200) },
			{ name = "Step_1", cf = CFrame.new(0, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3", cf = CFrame.new(0, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 0, -11.4), Vector3.new(0, 0, -12.4)),
			Door_2 = CFrame.lookAt(Vector3.new(-14.4, 11.5, -4), Vector3.new(-13.4, 11.5, -4)),
			Stairs_Bottom = CFrame.lookAt(Vector3.new(-14.4, 0, 13.6), Vector3.new(-14.4, 0, 14.6)),
			Balcony = CFrame.lookAt(Vector3.new(0, 11.5, -10), Vector3.new(0, 11.5, -11)),
			Smoke_1 = CFrame.lookAt(Vector3.new(2, 29.9, 3), Vector3.new(2, 30.9, 3)),
			Lights_1 = CFrame.new(3.3, 6.75, -9),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_House_A_Look1 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 11.500, 16.000) },
			{ name = "Step_1", cf = CFrame.new(0, 0.25, -9.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.500, 3.000) },
			{ name = "Step_2", cf = CFrame.new(0, 0.5, -9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.000, 2.000) },
			{ name = "Step_3", cf = CFrame.new(0, 0.75, -8.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 1.500, 1.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(0, 0, -11.4), Vector3.new(0, 0, -12.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Storey_W20 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(20.000, 10.000, 16.000) },
			{ name = "Balcony", cf = CFrame.new(2, 1.6, -10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 4.000) },
			{ name = "BalconyRail", cf = CFrame.new(2, 3.75, -11.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.500, 0.500) },
		},
		markers = {
			Base = CFrame.lookAt(Vector3.new(0, 2, 0), Vector3.new(0, 2, -1)),
			Balcony = CFrame.lookAt(Vector3.new(2, 2, -10), Vector3.new(2, 2, -11)),
			Smoke_1 = CFrame.lookAt(Vector3.new(-5, 19.6, 3), Vector3.new(-5, 20.6, 3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitV_Storey_W24 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(24.000, 10.000, 16.000) },
			{ name = "Balcony", cf = CFrame.new(0, 1.6, -10, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.800, 4.000) },
			{ name = "BalconyRail", cf = CFrame.new(0, 3.75, -11.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.500, 0.500) },
		},
		markers = {
			Base = CFrame.lookAt(Vector3.new(0, 2, 0), Vector3.new(0, 2, -1)),
			Balcony = CFrame.lookAt(Vector3.new(0, 2, -10), Vector3.new(0, 2, -11)),
			Smoke_1 = CFrame.lookAt(Vector3.new(-7, 19.6, 3), Vector3.new(-7, 20.6, 3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit village 1")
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
print(`[MET] kit village 1 : {done} modèle(s) finis`)
