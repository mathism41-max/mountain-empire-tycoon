--!strict
-- finish_collection_lotM4_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lotM4.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v7, lot M4
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_GearPogo", folder = "Collection", x = 1.39, y = 3.83, z = 0.26, parts = 5 }
--   FinishImport { name = "MET_Collection_GadgetCowbell", folder = "Collection", x = 0.73, y = 1.87, z = 0.53, parts = 5 }
--   FinishImport { name = "MET_Collection_GadgetCamera", folder = "Collection", x = 1.23, y = 1.26, z = 1.11, parts = 5 }
--   FinishImport { name = "MET_Collection_SpyglassBrass", folder = "Collection", x = 2.12, y = 5.29, z = 2.84, parts = 4 }
--   FinishImport { name = "MET_Collection_RadioVintage", folder = "Collection", x = 1.48, y = 4.2, z = 1.52, parts = 5 }
--   FinishImport { name = "MET_Collection_PosterAdvert", folder = "Collection", x = 2.6, y = 4.33, z = 1.77, parts = 5 }
--   FinishImport { name = "MET_Collection_RideBoardCarved", folder = "Collection", x = 1.22, y = 0.96, z = 5.35, parts = 3 }
--   FinishImport { name = "MET_Collection_SnowmobFlames", folder = "Collection", x = 3.95, y = 4.54, z = 12.2, parts = 4 }
--   FinishImport { name = "MET_Collection_PalOwlLantern", folder = "Collection", x = 1.02, y = 1.59, z = 1.83, parts = 4 }
--   FinishImport { name = "MET_Collection_TBarFresco", folder = "Collection", x = 12.98, y = 8.27, z = 12, parts = 6 }
--   FinishImport { name = "MET_Collection_ChairWoodRetro", folder = "Collection", x = 8.6, y = 8.85, z = 4.6, parts = 5 }
--   FinishImport { name = "MET_Collection_ChairRed", folder = "Collection", x = 8.6, y = 8.85, z = 4.6, parts = 6 }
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
	Forged = { color = "2A2D33", material = Enum.Material.Metal },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	LeatherDark = { color = "3E2C22", material = Enum.Material.Leather },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	PosterSky = { color = "8FB7D9", material = Enum.Material.SmoothPlastic },
	PaintRed = { color = "A8262C", material = Enum.Material.Wood },
	FrescoFir = { color = "2F5A43", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_GearPogo = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 3.36, -0), Vector3.new(0, 3.36, -1)),
			Grip_L = CFrame.lookAt(Vector3.new(-0.42, 3.36, -0), Vector3.new(-0.42, 3.36, -1)),
			Grip_R = CFrame.lookAt(Vector3.new(0.42, 3.36, -0), Vector3.new(0.42, 3.36, -1)),
			Feet = CFrame.lookAt(Vector3.new(0, 0.92, -0), Vector3.new(0, 0.92, -1)),
			Tip = CFrame.new(0, 0, -0),
			Lamp = CFrame.new(0, 3.58, -0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			HoldPose = "Pogo",
			CollectionId = "GearPogo",
			Rarity = "Epic",
			SlotType = "Hold",
		},
	},
	MET_Collection_GadgetCowbell = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 1.55, 0.006), Vector3.new(0, 1.55, -0.994)),
			Bell = CFrame.new(0, 0.33, 0.006),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			CollectionId = "GadgetCowbell",
			Rarity = "Epic",
			SlotType = "Instant",
		},
	},
	MET_Collection_GadgetCamera = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0.5775, 0.32, 0.324), Vector3.new(0.5775, 0.32, -0.676)),
			Lens = CFrame.lookAt(Vector3.new(0.1275, 0.32, -0.546), Vector3.new(0.1275, 0.32, -1.546)),
			Flash = CFrame.lookAt(Vector3.new(-0.4225, 1.08, 0.184), Vector3.new(-0.4225, 1.08, -0.816)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			HoldPose = "TwoHands",
			CollectionId = "GadgetCamera",
			Rarity = "Epic",
			SlotType = "Instant",
		},
	},
	MET_Collection_SpyglassBrass = {
		colliders = {
			{ name = "Tripod", cf = CFrame.new(-0.0048, 2.355, -0.0131, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 4.350, 1.500) },
		},
		markers = {
			Eyepiece = CFrame.lookAt(Vector3.new(-0.0048, 4.5285, 1.4052), Vector3.new(-0.0048, 4.5285, 2.4052)),
			Lens = CFrame.lookAt(Vector3.new(-0.0048, 5.1211, -1.3825), Vector3.new(-0.0048, 5.329, -2.3606)),
			Lamp = CFrame.new(-0.0048, 2.38, -0.0131),
			Star = CFrame.new(-0.0048, 5.98, -0.0131),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "SpyglassBrass",
			Rarity = "Epic",
			SlotType = "SmallDecor",
		},
	},
	MET_Collection_RadioVintage = {
		colliders = {
			{ name = "Table", cf = CFrame.new(0, 1.1197, 0.0179, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.440, 2.280, 1.440) },
			{ name = "Radio", cf = CFrame.new(0, 3.1097, 0.0179, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.440, 1.700, 0.800) },
		},
		markers = {
			Sound = CFrame.lookAt(Vector3.new(0, 3.1597, -0.3821), Vector3.new(0, 3.1597, -1.3821)),
			Dial = CFrame.lookAt(Vector3.new(0, 2.6597, -0.3521), Vector3.new(0, 2.6597, -1.3521)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "RadioVintage",
			Rarity = "Epic",
			SlotType = "SmallDecor",
		},
	},
	MET_Collection_PosterAdvert = {
		colliders = {
			{ name = "Board", cf = CFrame.new(0, 2.025, 0.3329, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.620, 4.050, 0.240) },
		},
		markers = {
			Front = CFrame.lookAt(Vector3.new(0, 2.35, 0.2329), Vector3.new(0, 2.35, -0.7671)),
			Lamp_L = CFrame.new(-0.73, 4, -0.6171),
			Lamp_R = CFrame.new(0.73, 4, -0.6171),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "PosterAdvert",
			Rarity = "Epic",
			SlotType = "Consumable",
		},
	},
	MET_Collection_RideBoardCarved = {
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
			OverlayOf = "MET_Glisse_Snowboard_A",
			CollectionId = "RideBoardCarved",
			Rarity = "Epic",
			SlotType = "Ride",
		},
	},
	MET_Collection_SnowmobFlames = {
		colliders = {
		},
		markers = {
			Spark_L = CFrame.new(-1.7, 1.9, -4.55),
			Spark_R = CFrame.new(1.7, 1.9, -4.55),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Vehicle_Snowmobile",
			CollectionId = "SnowmobFlames",
			Rarity = "Epic",
			SlotType = "SkinSnowmob",
		},
	},
	MET_Collection_PalOwlLantern = {
		colliders = {
		},
		markers = {
			Bail = CFrame.lookAt(Vector3.new(0, 1.1914, -0.3086), Vector3.new(0, 1.1914, -1.3086)),
			Lamp = CFrame.new(0, 0.7489, -0.78),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			AccessoryOf = "MET_Companion_Owl",
			AttachBone = "Head",
			CollectionId = "PalOwlLantern",
			Rarity = "Epic",
			SlotType = "Companion",
		},
	},
	MET_Collection_TBarFresco = {
		colliders = {
		},
		markers = {
			Lamp_1 = CFrame.new(6.35, 3.73, 4.62),
			Lamp_2 = CFrame.new(6.35, 3.73, 2.2),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Lift_StationBottom_A_Look1",
			CollectionId = "TBarFresco",
			Rarity = "Epic",
			SlotType = "SkinTBar",
		},
	},
	MET_Collection_ChairWoodRetro = {
		colliders = {
		},
		markers = {
			Grip = CFrame.new(0, 8.5, 0),
			Seat_1 = CFrame.lookAt(Vector3.new(-2.85, 1.9, -0.1), Vector3.new(-2.85, 1.9, -1.1)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.95, 1.9, -0.1), Vector3.new(-0.95, 1.9, -1.1)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.95, 1.9, -0.1), Vector3.new(0.95, 1.9, -1.1)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.85, 1.9, -0.1), Vector3.new(2.85, 1.9, -1.1)),
			Lamp_L = CFrame.new(-3.8, 5, 1.25),
			Lamp_R = CFrame.new(3.8, 5, 1.25),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ReplaceOf = "MET_KitChair_Seat_A",
			CollectionId = "ChairWoodRetro",
			Rarity = "Epic",
			SlotType = "SkinChair",
		},
	},
	MET_Collection_ChairRed = {
		colliders = {
		},
		markers = {
			Grip = CFrame.new(0, 8.5, 0),
			Seat_1 = CFrame.lookAt(Vector3.new(-2.85, 1.9, -0.1), Vector3.new(-2.85, 1.9, -1.1)),
			Seat_2 = CFrame.lookAt(Vector3.new(-0.95, 1.9, -0.1), Vector3.new(-0.95, 1.9, -1.1)),
			Seat_3 = CFrame.lookAt(Vector3.new(0.95, 1.9, -0.1), Vector3.new(0.95, 1.9, -1.1)),
			Seat_4 = CFrame.lookAt(Vector3.new(2.85, 1.9, -0.1), Vector3.new(2.85, 1.9, -1.1)),
			Lamp_L = CFrame.new(-3.8, 5, 1.25),
			Lamp_R = CFrame.new(3.8, 5, 1.25),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ReplaceOf = "MET_KitChair_Seat_A",
			CollectionId = "ChairRed",
			Rarity = "Epic",
			SlotType = "SkinChair",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v7, lot M4")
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
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] collection v7, lot M4 : {done} modèle(s) finis`)
