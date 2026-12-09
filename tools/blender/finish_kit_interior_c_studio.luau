--!strict
-- finish_kit_interior_c_studio.luau : GÉNÉRÉ par tools/blender/model_kit_interior_c.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit intérieurs, suite (lot C)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitIn_Bed_Double", folder = "KitInterior", x = 7.04, y = 5.6, z = 9.84, parts = 6 }
--   FinishImport { name = "MET_KitIn_Nightstand_Lamp", folder = "KitInterior", x = 2.4, y = 4.33, z = 2.2, parts = 5 }
--   FinishImport { name = "MET_KitIn_Wardrobe", folder = "KitInterior", x = 5.4, y = 8.2, z = 2.8, parts = 5 }
--   FinishImport { name = "MET_KitIn_Skis_Wall", folder = "KitInterior", x = 1.2, y = 7.24, z = 1.76, parts = 4 }
--   FinishImport { name = "MET_KitIn_Frame_L", folder = "KitInterior", x = 2.4, y = 3.4, z = 0.46, parts = 5 }
--   FinishImport { name = "MET_KitIn_Frame_S", folder = "KitInterior", x = 1.6, y = 1.8, z = 0.46, parts = 5 }
--   FinishImport { name = "MET_KitIn_Plant_Pot", folder = "KitInterior", x = 4.25, y = 3.18, z = 4.23, parts = 4 }
--   FinishImport { name = "MET_KitIn_Sheepskin", folder = "KitInterior", x = 4.55, y = 0.2, z = 3.11, parts = 2 }
--   FinishImport { name = "MET_KitIn_Lantern_Storm", folder = "KitInterior", x = 1.16, y = 2.38, z = 1, parts = 4 }
--   FinishImport { name = "MET_KitIn_FloorLamp", folder = "KitInterior", x = 1.9, y = 7.4, z = 2.04, parts = 4 }
--   FinishImport { name = "MET_KitIn_Railing_Carved_8", folder = "KitInterior", x = 8, y = 3.55, z = 0.64, parts = 3 }
--   FinishImport { name = "MET_KitIn_Mezzanine_8", folder = "KitInterior", x = 9.1, y = 12.05, z = 8.2, parts = 4 }
--   FinishImport { name = "MET_KitIn_Mezzanine_Post", folder = "KitInterior", x = 4.77, y = 10.23, z = 1.1, parts = 2 }
--   FinishImport { name = "MET_KitIn_CheeseCellar_Rack", folder = "KitInterior", x = 6.76, y = 8.6, z = 2.76, parts = 5 }
--   FinishImport { name = "MET_KitIn_WaxBench", folder = "KitInterior", x = 7.2, y = 3.9, z = 2.72, parts = 7 }
--   FinishImport { name = "MET_KitIn_HelmetShelf", folder = "KitInterior", x = 5.04, y = 6.6, z = 1.5, parts = 9 }
--   FinishImport { name = "MET_KitIn_BootRack", folder = "KitInterior", x = 5.44, y = 3.23, z = 2.2, parts = 9 }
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
	Duvet = { color = "E8DEC9", material = Enum.Material.Fabric },
	Cushion = { color = "E6DCC6", material = Enum.Material.Fabric },
	Fleece = { color = "F1EADB", material = Enum.Material.Fabric },
	Leaf = { color = "4E7A3A", material = Enum.Material.Grass },
	Terracotta = { color = "B0643C", material = Enum.Material.SmoothPlastic },
	Sepia = { color = "8A7A62", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Cheese = { color = "E0A23E", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitIn_Bed_Double = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.35, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.040, 2.700, 9.840) },
		},
		markers = {
			Sleep = CFrame.lookAt(Vector3.new(0, 2.7, 1), Vector3.new(0, 2.7, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Nightstand_Lamp = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.29, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.400, 2.580, 2.200) },
		},
		markers = {
			Light = CFrame.new(0, 3.98, 0.15),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Wardrobe = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4.1, -0.075, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.400, 8.200, 2.650) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Skis_Wall = {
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
	MET_KitIn_Frame_L = {
		colliders = {
		},
		markers = {
			Picture = CFrame.lookAt(Vector3.new(0, 1.5, -0.12), Vector3.new(0, 1.5, -1.12)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Frame_S = {
		colliders = {
		},
		markers = {
			Picture = CFrame.lookAt(Vector3.new(0, 0.7, -0.12), Vector3.new(0, 0.7, -1.12)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Plant_Pot = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.725, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.900, 1.450, 1.900) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Sheepskin = {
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
	MET_KitIn_Lantern_Storm = {
		colliders = {
		},
		markers = {
			Light = CFrame.new(0, 0.95, 0),
			Handle = CFrame.lookAt(Vector3.new(0, 2.35, 0), Vector3.new(0, 2.35, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_FloorLamp = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 3.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 7.400, 0.600) },
		},
		markers = {
			Light = CFrame.new(0, 6.8, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Railing_Carved_8 = {
		colliders = {
			{ name = "Rail", cf = CFrame.new(0, 1.775, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.550, 0.640) },
		},
		markers = {
			Snap_L = CFrame.lookAt(Vector3.new(-4, 0, 0), Vector3.new(-4, 0, -1)),
			Snap_R = CFrame.lookAt(Vector3.new(4, 0, 0), Vector3.new(4, 0, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Mezzanine_8 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 11.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 0.500, 8.000) },
			{ name = "Post", cf = CFrame.new(-4, 5.1, -3.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 10.200, 0.900) },
		},
		markers = {
			Rail = CFrame.lookAt(Vector3.new(0, 12, -3.78), Vector3.new(0, 12, -4.78)),
			Floor = CFrame.new(0, 12, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Mezzanine_Post = {
		colliders = {
			{ name = "Post", cf = CFrame.new(0, 5.1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.900, 10.200, 0.900) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_CheeseCellar_Rack = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 8.600, 2.800) },
		},
		markers = {
			Shelf_1 = CFrame.lookAt(Vector3.new(0, 0.5, 0), Vector3.new(0, 0.5, -1)),
			Shelf_2 = CFrame.lookAt(Vector3.new(0, 2.1, 0), Vector3.new(0, 2.1, -1)),
			Shelf_3 = CFrame.lookAt(Vector3.new(0, 3.7, 0), Vector3.new(0, 3.7, -1)),
			Shelf_4 = CFrame.lookAt(Vector3.new(0, 5.3, 0), Vector3.new(0, 5.3, -1)),
			Shelf_5 = CFrame.lookAt(Vector3.new(0, 6.9, 0), Vector3.new(0, 6.9, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_WaxBench = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.400, 3.000, 2.400) },
		},
		markers = {
			Work = CFrame.lookAt(Vector3.new(0, 0, -1.6), Vector3.new(0, 0, -0.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_HelmetShelf = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 3.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.040, 6.600, 1.500) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_BootRack = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.45, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.440, 2.900, 2.200) },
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit intérieurs, suite (lot C)")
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
print(`[MET] kit intérieurs, suite (lot C) : {done} modèle(s) finis`)
