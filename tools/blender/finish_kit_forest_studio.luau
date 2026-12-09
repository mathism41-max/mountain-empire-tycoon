--!strict
-- finish_kit_forest_studio.luau : GÉNÉRÉ par tools/blender/model_kit_forest.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit de la forêt et des rochers (lot I)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitForest_Rock_S_A", folder = "KitForest", x = 3.12, y = 1.54, z = 2.61, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_S_B", folder = "KitForest", x = 3.65, y = 1.21, z = 2.33, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_S_C", folder = "KitForest", x = 2.74, y = 1.86, z = 2.61, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_M_A", folder = "KitForest", x = 5.55, y = 2.81, z = 4.39, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_M_B", folder = "KitForest", x = 6.6, y = 2.37, z = 3.63, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_M_C", folder = "KitForest", x = 5.07, y = 3.22, z = 4.85, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_L_A", folder = "KitForest", x = 9.98, y = 5.14, z = 7.55, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_L_B", folder = "KitForest", x = 11.37, y = 4.09, z = 6.49, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_L_C", folder = "KitForest", x = 7.74, y = 6.09, z = 8.75, parts = 3 }
--   FinishImport { name = "MET_KitForest_Rock_Cluster", folder = "KitForest", x = 9.79, y = 4.49, z = 7.87, parts = 3 }
--   FinishImport { name = "MET_KitForest_Cliff_Straight_A", folder = "KitForest", x = 16.22, y = 12.14, z = 7.07, parts = 3 }
--   FinishImport { name = "MET_KitForest_Cliff_Straight_B", folder = "KitForest", x = 16.22, y = 11.99, z = 8.04, parts = 3 }
--   FinishImport { name = "MET_KitForest_Cliff_Corner_A", folder = "KitForest", x = 16.23, y = 12.45, z = 16.21, parts = 3 }
--   FinishImport { name = "MET_KitForest_Cliff_Corner_B", folder = "KitForest", x = 16, y = 11.71, z = 16.16, parts = 3 }
--   FinishImport { name = "MET_KitForest_Spur_A", folder = "KitForest", x = 8.73, y = 14.2, z = 4.54, parts = 3 }
--   FinishImport { name = "MET_KitForest_Log_Fallen", folder = "KitForest", x = 8.95, y = 2.05, z = 2.79, parts = 5 }
--   FinishImport { name = "MET_KitForest_Bush_S", folder = "KitForest", x = 3.65, y = 1.7, z = 3.06, parts = 3 }
--   FinishImport { name = "MET_KitForest_Bush_M", folder = "KitForest", x = 5.3, y = 2.44, z = 4.48, parts = 3 }
--   FinishImport { name = "MET_KitForest_Bush_L", folder = "KitForest", x = 6.09, y = 3.19, z = 7.13, parts = 3 }
--   FinishImport { name = "MET_KitForest_Stump_Split", folder = "KitForest", x = 3.06, y = 2.3, z = 3.2, parts = 4 }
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
	RockFlat = { color = "8C8C88", material = Enum.Material.Rock },
	EndGrain = { color = "C99A62", material = Enum.Material.Wood },
	Shrub = { color = "2C4A33", material = Enum.Material.Grass },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitForest_Rock_S_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.1135, 0.6572, -0.0846, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.271, 1.314, 1.916) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_S_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.0111, 0.5127, 0.0795, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.894, 1.025, 1.708) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_S_C = {
		colliders = {
			{ name = "Body", cf = CFrame.new(-0.0475, 0.8035, -0.0402, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.096, 1.607, 2.010) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_M_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.0611, 1.2287, -0.0812, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.315, 2.457, 3.349) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_M_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.0405, 1.0366, -0.0058, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.202, 2.073, 2.889) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_M_C = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.097, 1.4045, -0.1088, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.863, 2.809, 3.660) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_L_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.2104, 2.2411, -0.0405, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.561, 4.482, 5.738) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_L_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(-0.0147, 1.7918, -0.112, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.068, 3.584, 4.970) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_L_C = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0.03, 2.6579, -0.1624, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.133, 5.316, 6.674) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Rock_Cluster = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 4.000, 3.800) },
			{ name = "Body_2", cf = CFrame.new(0, 1, -0.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.600, 2.000, 2.600) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Cliff_Straight_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 11.400, 6.000) },
		},
		markers = {
			End_L = CFrame.lookAt(Vector3.new(-8, 0, 0), Vector3.new(-9, 0, 0)),
			End_R = CFrame.lookAt(Vector3.new(8, 0, 0), Vector3.new(9, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Cliff_Straight_B = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(16.000, 11.400, 6.000) },
		},
		markers = {
			End_L = CFrame.lookAt(Vector3.new(-8, 0, 0), Vector3.new(-9, 0, 0)),
			End_R = CFrame.lookAt(Vector3.new(8, 0, 0), Vector3.new(9, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Cliff_Corner_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(-2.5, 5.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.000, 11.400, 6.000) },
			{ name = "Body_2", cf = CFrame.new(0, 5.7, -2.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 11.400, 11.000) },
		},
		markers = {
			End_L = CFrame.lookAt(Vector3.new(-8, 0, 0), Vector3.new(-9, 0, 0)),
			End_R = CFrame.lookAt(Vector3.new(0, 0, -8), Vector3.new(0, 0, -9)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Cliff_Corner_B = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(-2.5, 5.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(11.000, 11.400, 6.000) },
			{ name = "Body_2", cf = CFrame.new(0, 5.7, -2.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 11.400, 11.000) },
		},
		markers = {
			End_L = CFrame.lookAt(Vector3.new(-8, 0, 0), Vector3.new(-9, 0, 0)),
			End_R = CFrame.lookAt(Vector3.new(0, 0, -8), Vector3.new(0, 0, -9)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Spur_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 9.000, 4.000) },
		},
		markers = {
			Peak = CFrame.new(0.9, 14, 0.2),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Log_Fallen = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 1.500, 1.500) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitForest_Bush_S = {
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
	MET_KitForest_Bush_M = {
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
	MET_KitForest_Bush_L = {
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
	MET_KitForest_Stump_Split = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 1.500, 2.000) },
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit de la forêt et des rochers (lot I)")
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
print(`[MET] kit de la forêt et des rochers (lot I) : {done} modèle(s) finis`)
