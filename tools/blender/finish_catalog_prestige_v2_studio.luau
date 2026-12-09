--!strict
-- finish_catalog_prestige_v2_studio.luau : GÉNÉRÉ par tools/blender/model_catalog_prestige_v2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- catalogue, Rare et Épique relevés (V2)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Decor_Deckchair_Plaid_V2", folder = "Catalog", x = 2.52, y = 3.07, z = 4.24, parts = 7 }
--   FinishImport { name = "MET_Facade_CafeAlpine_L1_V2", folder = "Catalog", x = 21.78, y = 16.51, z = 14.32, parts = 7 }
--   FinishImport { name = "MET_Facade_CafeAlpine_L2_V2", folder = "Catalog", x = 24.72, y = 15.85, z = 15.94, parts = 7 }
--   FinishImport { name = "MET_Facade_GroomerHangar_V2", folder = "Catalog", x = 20, y = 20, z = 28.07, parts = 6 }
--   FinishImport { name = "MET_Acc_HatFur_V2", folder = "Catalog", x = 1.72, y = 1.78, z = 2.35, parts = 6 }
--   FinishImport { name = "MET_Sign_PisteIron_Frame_V2", folder = "Catalog", x = 4.24, y = 8.01, z = 0.88, parts = 3 }
--   FinishImport { name = "MET_Decor_ArchGarland_V2", folder = "Catalog", x = 27.28, y = 14.3, z = 3.61, parts = 4 }
--   FinishImport { name = "MET_Decor_PlanterGarland_A", folder = "Catalog", x = 6.34, y = 3.72, z = 3.43, parts = 4 }
--   FinishImport { name = "MET_Decor_BannerTrim_A", folder = "Catalog", x = 5.4, y = 14.18, z = 1.6, parts = 6 }
--   FinishImport { name = "MET_Skis_Glacier_Kit", folder = "Catalog", x = 1.34, y = 0.64, z = 5.22, parts = 3 }
--   FinishImport { name = "MET_Skis_Carbon_Kit", folder = "Catalog", x = 1.3, y = 0.72, z = 5.3, parts = 4 }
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
	PlaidRed = { color = "9E2B2B", material = Enum.Material.Fabric },
	PlaidGreen = { color = "2F4F3A", material = Enum.Material.Fabric },
	FurHat = { color = "8A6A4E", material = Enum.Material.Fabric },
	LeatherDark = { color = "3E2C22", material = Enum.Material.Leather },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Curtain = { color = "8E2A2A", material = Enum.Material.Fabric },
	IceLight = { color = "BFE6FF", material = Enum.Material.Neon },
	Leather = { color = "6B4226", material = Enum.Material.Leather },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	GoldLight = { color = "FFD27A", material = Enum.Material.Neon },
	Fresco = { color = "FFFFFF", material = Enum.Material.Plaster },
	Loden = { color = "3F4A3A", material = Enum.Material.Fabric },
	Feather = { color = "8C6A44", material = Enum.Material.Fabric },
	Horn = { color = "D8CBB0", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Decor_Deckchair_Plaid_V2 = {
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
		},
	},
	MET_Facade_CafeAlpine_L1_V2 = {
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
			OverlayOf = "MET_Building_Cafe_L1",
		},
	},
	MET_Facade_CafeAlpine_L2_V2 = {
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
			OverlayOf = "MET_Building_Cafe_L2",
		},
	},
	MET_Facade_GroomerHangar_V2 = {
		colliders = {
			{ name = "DoorL", cf = CFrame.new(-9.5, 5.45, -8.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 10.900, 7.600) },
			{ name = "DoorR", cf = CFrame.new(9.5, 5.45, -8.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 10.900, 7.600) },
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Building_GroomerGarage_A",
			WoodTint = "4A3B33",
		},
	},
	MET_Acc_HatFur_V2 = {
		colliders = {
		},
		markers = {
			HatAttachment = CFrame.lookAt(Vector3.new(0, 1.1, 0), Vector3.new(0, 1.1, -1)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Sign_PisteIron_Frame_V2 = {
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
			OverlayOf = "MET_Sign_Piste_*",
		},
	},
	MET_Decor_ArchGarland_V2 = {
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
		},
	},
	MET_Decor_PlanterGarland_A = {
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
			OverlayOf = "MET_KitStreet_Planter_Long",
		},
	},
	MET_Decor_BannerTrim_A = {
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
			OverlayOf = "MET_KitSlope_BannerPole_A",
		},
	},
	MET_Skis_Glacier_Kit = {
		colliders = {
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Ice = 0.3 },
		attrs = {
		},
	},
	MET_Skis_Carbon_Kit = {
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
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition catalogue, Rare et Épique relevés (V2)")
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
print(`[MET] catalogue, Rare et Épique relevés (V2) : {done} modèle(s) finis`)
