--!strict
-- finish_collection_lotM3_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lotM3.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v7, lot M3
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_GadgetTorch", folder = "Collection", x = 0.91, y = 3.57, z = 0.91, parts = 5 }
--   FinishImport { name = "MET_Collection_GroomerGold", folder = "Collection", x = 13.6, y = 11.55, z = 25.54, parts = 4 }
--   FinishImport { name = "MET_Collection_SnowCannonGold", folder = "Collection", x = 3.7, y = 6.06, z = 4.92, parts = 5 }
--   FinishImport { name = "MET_Collection_GadgetSkyLantern", folder = "Collection", x = 1.44, y = 2.63, z = 1.44, parts = 3 }
--   FinishImport { name = "MET_Collection_RideSledTrain", folder = "Collection", x = 1.86, y = 2.71, z = 6.8, parts = 5 }
--   FinishImport { name = "MET_Collection_HornGold", folder = "Collection", x = 1.4, y = 4.36, z = 9.58, parts = 3 }
--   FinishImport { name = "MET_Collection_GearGrapple", folder = "Collection", x = 0.74, y = 1.23, z = 3.06, parts = 5 }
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
	LacquerRed = { color = "A3161F", material = Enum.Material.SmoothPlastic },
	Obsidian = { color = "1A1617", material = Enum.Material.SmoothPlastic },
	Pearl = { color = "F4EEDD", material = Enum.Material.SmoothPlastic },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	GoldLight = { color = "FFD27A", material = Enum.Material.Neon },
	PaperGold = { color = "F5C878", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_GadgetTorch = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 1.04, 0), Vector3.new(0, 1.04, -1)),
			Fire = CFrame.new(0, 3.04, 0),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(0, 3.49, 0),
				Ember_2 = CFrame.new(0.2, 2.94, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			CollectionId = "GadgetTorch",
			Rarity = "Mythic",
			SlotType = "Hold",
		},
	},
	MET_Collection_GroomerGold = {
		colliders = {
		},
		markers = {
			Beam_1 = CFrame.lookAt(Vector3.new(-2.2, 11.0486, -3.9536), Vector3.new(-2.2, 11.0486, -4.9536)),
			Beam_2 = CFrame.lookAt(Vector3.new(0, 11.0486, -3.9536), Vector3.new(0, 11.0486, -4.9536)),
			Beam_3 = CFrame.lookAt(Vector3.new(2.2, 11.0486, -3.9536), Vector3.new(2.2, 11.0486, -4.9536)),
			Passenger_1 = CFrame.lookAt(Vector3.new(-2.3, 5.0357, 5), Vector3.new(-2.3, 5.0357, 4)),
			Passenger_2 = CFrame.lookAt(Vector3.new(0, 5.0357, 5.6), Vector3.new(0, 5.0357, 4.6)),
			Passenger_3 = CFrame.lookAt(Vector3.new(2.3, 4.8214, 5), Vector3.new(2.3, 4.8214, 4)),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(-2.2, 11.6286, -3.5736),
				Ember_2 = CFrame.new(2.2, 11.6286, -3.5736),
				Ember_3 = CFrame.new(0, 2.1, -11.3225),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Vehicle_Groomer_A",
			CollectionId = "GroomerGold",
			Rarity = "Mythic",
			SlotType = "SkinGroomer",
		},
	},
	MET_Collection_SnowCannonGold = {
		colliders = {
			{ name = "Base", cf = CFrame.new(0, 0.2469, 0.0593, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.700, 0.550, 5.000) },
			{ name = "Mast", cf = CFrame.new(0, 1.8219, 0.1593, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 2.700, 0.700) },
			{ name = "Barrel", cf = CFrame.new(0, 4.4219, 0.0093, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.900, 2.900, 3.500) },
		},
		markers = {
			Spray = CFrame.lookAt(Vector3.new(0, 5.0115, -1.4268), Vector3.new(0, 5.4341, -2.3331)),
			FanPivot = CFrame.lookAt(Vector3.new(0, 3.5957, 1.6094), Vector3.new(0, 4.0184, 0.7031)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 4.0557, -1.8614),
				Glint_2 = CFrame.new(-1.62, 4.8319, 0.1593),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "SnowCannonGold",
			Rarity = "Legendary",
			SlotType = "SnowCannon",
		},
	},
	MET_Collection_GadgetSkyLantern = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 0.45, 0.0366), Vector3.new(0, 0.45, -0.9634)),
			Flame = CFrame.new(0, 0.45, 0.0366),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 2.3, 0.0366),
				Glint_2 = CFrame.new(0, 0.36, 0.0366),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			CollectionId = "GadgetSkyLantern",
			Rarity = "Legendary",
			SlotType = "Instant",
		},
	},
	MET_Collection_RideSledTrain = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 0.6701, 0.2761, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.840, 1.300, 5.400) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 0.9401, 0.8761), Vector3.new(0, 0.9401, -0.1239)),
			Runner_FL = CFrame.lookAt(Vector3.new(-0.78, 0.0201, -1.4239), Vector3.new(-0.78, 0.0201, -2.4239)),
			Runner_FR = CFrame.lookAt(Vector3.new(0.78, 0.0201, -1.4239), Vector3.new(0.78, 0.0201, -2.4239)),
			Runner_BL = CFrame.lookAt(Vector3.new(-0.78, 0.0201, 2.1761), Vector3.new(-0.78, 0.0201, 1.1761)),
			Runner_BR = CFrame.lookAt(Vector3.new(0.78, 0.0201, 2.1761), Vector3.new(0.78, 0.0201, 1.1761)),
			Rope = CFrame.new(0, 0.0701, -3.3739),
			Trail = CFrame.new(0, 0.0701, 2.9261),
			Hitch = CFrame.lookAt(Vector3.new(0, 0.5701, 3.2061), Vector3.new(0, 0.5701, 4.2061)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 2.4201, -1.9239),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			RidePose = "Sled",
			CollectionId = "RideSledTrain",
			Rarity = "Legendary",
			SlotType = "Ride",
		},
	},
	MET_Collection_HornGold = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 3.7264, 3.6469), Vector3.new(0, 3.7264, 2.6469)),
			Mouth = CFrame.lookAt(Vector3.new(0, 4.2123, 4.5969), Vector3.new(0, 4.2123, 3.5969)),
			Bell = CFrame.lookAt(Vector3.new(0, 0.8528, -4.4212), Vector3.new(0, 1.402, -5.2569)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 1.3934, -4.0421),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			HoldPose = "Horn",
			CollectionId = "HornGold",
			Rarity = "Legendary",
			SlotType = "Instant",
		},
	},
	MET_Collection_GearGrapple = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(-0.0522, 0.4, 0.9103), Vector3.new(-0.0522, 0.4, -0.0897)),
			Muzzle = CFrame.lookAt(Vector3.new(-0.0522, 0.86, -0.7997), Vector3.new(-0.0522, 0.86, -1.7997)),
			HookPivot = CFrame.lookAt(Vector3.new(-0.0522, 0.86, -0.7997), Vector3.new(-0.0522, 0.86, -1.7997)),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(-0.0522, 0.86, -1.4197),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			CollectionId = "GearGrapple",
			Rarity = "Legendary",
			SlotType = "Hold",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v7, lot M3")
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
print(`[MET] collection v7, lot M3 : {done} modèle(s) finis`)
