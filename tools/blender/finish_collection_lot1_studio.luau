--!strict
-- finish_collection_lot1_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lot1.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v6, lot 1
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_PathLightLantern", folder = "Collection", x = 1.06, y = 3.95, z = 0.94, parts = 4 }
--   FinishImport { name = "MET_Collection_ParasolStripe", folder = "Collection", x = 7.76, y = 8.48, z = 7.76, parts = 5 }
--   FinishImport { name = "MET_Collection_SkiRackPainted", folder = "Collection", x = 7.32, y = 5.54, z = 2.91, parts = 5 }
--   FinishImport { name = "MET_Collection_LampCrown", folder = "Collection", x = 1.57, y = 12.94, z = 1.57, parts = 4 }
--   FinishImport { name = "MET_Collection_LightsGolden", folder = "Collection", x = 8.24, y = 2.64, z = 0.28, parts = 4 }
--   FinishImport { name = "MET_Collection_FlagGold", folder = "Collection", x = 6.78, y = 21.6, z = 1.62, parts = 5 }
--   FinishImport { name = "MET_Collection_ArchLantern", folder = "Collection", x = 30.6, y = 19.63, z = 4.74, parts = 5 }
--   FinishImport { name = "MET_Collection_InnGoldSign", folder = "Collection", x = 56, y = 32, z = 40, parts = 4 }
--   FinishImport { name = "MET_Collection_RestoChalet", folder = "Collection", x = 40, y = 27, z = 32, parts = 4 }
--   FinishImport { name = "MET_Collection_SnowmanSkier", folder = "Collection", x = 5.12, y = 6.02, z = 5.23, parts = 5 }
--   FinishImport { name = "MET_Collection_SnowmanFamily", folder = "Collection", x = 5.45, y = 5.14, z = 4.69, parts = 5 }
--   FinishImport { name = "MET_Collection_BigFirWool", folder = "Collection", x = 13.29, y = 28.07, z = 13.73, parts = 4 }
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
	Fresco = { color = "FFFFFF", material = Enum.Material.Plaster },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_PathLightLantern = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 1.28, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 2.560, 0.500) },
		},
		markers = {
			Light = CFrame.new(0, 3.01, 0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "PathLightLantern",
			Rarity = "Common",
			SlotType = "PathLight",
		},
	},
	MET_Collection_ParasolStripe = {
		colliders = {
			{ name = "Pole", cf = CFrame.new(0, 1.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 2.600, 1.000) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "ParasolStripe",
			Rarity = "Common",
			SlotType = "Parasol",
		},
	},
	MET_Collection_SkiRackPainted = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 2.45, -0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.300, 4.900, 3.000) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "SkiRackPainted",
			Rarity = "Common",
			SlotType = "SmallDecor",
		},
	},
	MET_Collection_LampCrown = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 9.000, 0.900) },
		},
		markers = {
			Light = CFrame.new(0, 11.1982, 0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "LampCrown",
			Rarity = "Common",
			SlotType = "Lamp",
		},
	},
	MET_Collection_LightsGolden = {
		colliders = {
		},
		markers = {
			Hook_L = CFrame.new(-4, 2.6, 0),
			Hook_R = CFrame.new(4, 2.6, 0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "LightsGolden",
			Rarity = "Common",
			SlotType = "Garland",
		},
	},
	MET_Collection_FlagGold = {
		colliders = {
			{ name = "Mast", cf = CFrame.new(-2.4107, 10.5, 0.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.640, 21.000, 0.640) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "FlagGold",
			Rarity = "Common",
			SlotType = "Flag",
		},
	},
	MET_Collection_ArchLantern = {
		colliders = {
			{ name = "PostL", cf = CFrame.new(-12.6, 7.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.300, 15.200, 2.300) },
			{ name = "PostR", cf = CFrame.new(12.6, 7.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.300, 15.200, 2.300) },
			{ name = "Beam", cf = CFrame.new(0, 14.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(28.600, 1.400, 1.300) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 16.45, -0.13), Vector3.new(0, 16.45, -1.13)),
			SignBack = CFrame.lookAt(Vector3.new(0, 16.45, 0.13), Vector3.new(0, 16.45, 1.13)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "ArchLantern",
			Rarity = "Common",
			SlotType = "Arch",
		},
	},
	MET_Collection_InnGoldSign = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(-20.72, 7.75, -8.476), Vector3.new(-19.72, 7.75, -8.476)),
			SignBack = CFrame.lookAt(Vector3.new(-20.88, 7.75, -8.476), Vector3.new(-21.88, 7.75, -8.476)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Village_Inn_1",
			CollectionId = "InnGoldSign",
			Rarity = "Common",
			SlotType = "Facade",
		},
	},
	MET_Collection_RestoChalet = {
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
			OverlayOf = "MET_Village_Resto_1",
			CollectionId = "RestoChalet",
			Rarity = "Common",
			SlotType = "Facade",
		},
	},
	MET_Collection_SnowmanSkier = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.3, 0.2672, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 4.600, 2.600) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "SnowmanSkier",
			Rarity = "Rare",
			SlotType = "Snowman",
		},
	},
	MET_Collection_SnowmanFamily = {
		colliders = {
			{ name = "Father", cf = CFrame.new(-1.5434, 1.3981, 1.1067, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.108, 2.796, 2.108) },
			{ name = "Mother", cf = CFrame.new(1.6766, 1.2423, 1.0067, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.870, 2.485, 1.870) },
			{ name = "Child", cf = CFrame.new(0.1066, 0.8774, -1.5232, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.326, 1.755, 1.326) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "SnowmanFamily",
			Rarity = "Rare",
			SlotType = "Snowman",
		},
	},
	MET_Collection_BigFirWool = {
		colliders = {
			{ name = "Trunk", cf = CFrame.new(0, 3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 6.000, 2.000) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionId = "BigFirWool",
			Rarity = "Rare",
			SlotType = "BigFir",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v6, lot 1")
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
print(`[MET] collection v6, lot 1 : {done} modèle(s) finis`)
