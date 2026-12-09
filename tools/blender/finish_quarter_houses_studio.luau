--!strict
-- finish_quarter_houses_studio.luau : GÉNÉRÉ par tools/blender/model_quarter_houses.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- maisons des quartiers de renommée
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Village_Quarter6_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }
--   FinishImport { name = "MET_Village_Quarter6_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter6_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }
--   FinishImport { name = "MET_Village_Quarter6_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter7_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }
--   FinishImport { name = "MET_Village_Quarter7_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter7_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }
--   FinishImport { name = "MET_Village_Quarter7_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter8_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 13 }
--   FinishImport { name = "MET_Village_Quarter8_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter8_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 13 }
--   FinishImport { name = "MET_Village_Quarter8_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter9_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 11 }
--   FinishImport { name = "MET_Village_Quarter9_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 4 }
--   FinishImport { name = "MET_Village_Quarter9_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 11 }
--   FinishImport { name = "MET_Village_Quarter9_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 4 }
--   FinishImport { name = "MET_Village_Quarter10_A", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }
--   FinishImport { name = "MET_Village_Quarter10_A_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
--   FinishImport { name = "MET_Village_Quarter10_B", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 12 }
--   FinishImport { name = "MET_Village_Quarter10_B_Far", folder = "Village/Quarters", x = 24, y = 20, z = 24, parts = 5 }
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
	PaintSorb = { color = "A8322A", material = Enum.Material.Wood },
	PaintBerry = { color = "44507E", material = Enum.Material.Wood },
	PaintMeadow = { color = "4E7347", material = Enum.Material.Wood },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Village_Quarter6_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.000, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(3.375, 20.2, 2.275),
			Door = CFrame.lookAt(Vector3.new(-4.5, 0, -8.7), Vector3.new(-4.5, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 6,
			Variant = "A",
		},
	},
	MET_Village_Quarter6_A_Far = {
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
			Quarter = 6,
			Variant = "A",
			Lod = "Far",
		},
	},
	MET_Village_Quarter6_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.000, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(2.625, 20.2, 2.925),
			Door = CFrame.lookAt(Vector3.new(0, 0, -8.7), Vector3.new(0, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 6,
			Variant = "B",
		},
	},
	MET_Village_Quarter6_B_Far = {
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
			Quarter = 6,
			Variant = "B",
			Lod = "Far",
		},
	},
	MET_Village_Quarter7_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.500, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(3.375, 20.2, 2.275),
			Door = CFrame.lookAt(Vector3.new(-4.5, 0, -8.7), Vector3.new(-4.5, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 7,
			Variant = "A",
		},
	},
	MET_Village_Quarter7_A_Far = {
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
			Quarter = 7,
			Variant = "A",
			Lod = "Far",
		},
	},
	MET_Village_Quarter7_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.500, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(2.625, 20.2, 2.925),
			Door = CFrame.lookAt(Vector3.new(0, 0, -8.7), Vector3.new(0, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 7,
			Variant = "B",
		},
	},
	MET_Village_Quarter7_B_Far = {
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
			Quarter = 7,
			Variant = "B",
			Lod = "Far",
		},
	},
	MET_Village_Quarter8_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.000, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(3.375, 20.2, 2.275),
			Door = CFrame.lookAt(Vector3.new(-4.5, 0, -8.7), Vector3.new(-4.5, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 8,
			Variant = "A",
		},
	},
	MET_Village_Quarter8_A_Far = {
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
			Quarter = 8,
			Variant = "A",
			Lod = "Far",
		},
	},
	MET_Village_Quarter8_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.000, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(2.625, 20.2, 2.925),
			Door = CFrame.lookAt(Vector3.new(0, 0, -8.7), Vector3.new(0, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 8,
			Variant = "B",
		},
	},
	MET_Village_Quarter8_B_Far = {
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
			Quarter = 8,
			Variant = "B",
			Lod = "Far",
		},
	},
	MET_Village_Quarter9_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.500, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(3.375, 20.2, 2.275),
			Door = CFrame.lookAt(Vector3.new(-4.5, 0, -8.7), Vector3.new(-4.5, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 9,
			Variant = "A",
		},
	},
	MET_Village_Quarter9_A_Far = {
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
			Quarter = 9,
			Variant = "A",
			Lod = "Far",
		},
	},
	MET_Village_Quarter9_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(15.000, 12.500, 13.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(2.625, 20.2, 2.925),
			Door = CFrame.lookAt(Vector3.new(0, 0, -8.7), Vector3.new(0, 0, -9.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 9,
			Variant = "B",
		},
	},
	MET_Village_Quarter9_B_Far = {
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
			Quarter = 9,
			Variant = "B",
			Lod = "Far",
		},
	},
	MET_Village_Quarter10_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(18.000, 8.000, 12.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(4.05, 14.9691, 2.1),
			Door = CFrame.lookAt(Vector3.new(-6, 0, -8.2), Vector3.new(-6, 0, -9.2)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 10,
			Variant = "A",
		},
	},
	MET_Village_Quarter10_A_Far = {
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
			Quarter = 10,
			Variant = "A",
			Lod = "Far",
		},
	},
	MET_Village_Quarter10_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.000, 8.000, 15.000) },
		},
		markers = {
			Smoke_1 = CFrame.new(2.45, 15.5465, 3.375),
			Door = CFrame.lookAt(Vector3.new(0, 0, -9.7), Vector3.new(0, 0, -10.7)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Quarter = 10,
			Variant = "B",
		},
	},
	MET_Village_Quarter10_B_Far = {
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
			Quarter = 10,
			Variant = "B",
			Lod = "Far",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition maisons des quartiers de renommée")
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
print(`[MET] maisons des quartiers de renommée : {done} modèle(s) finis`)
