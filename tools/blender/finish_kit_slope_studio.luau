--!strict
-- finish_kit_slope_studio.luau : GÉNÉRÉ par tools/blender/model_kit_slope.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit des pistes (lot D)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitSlope_StartGate_A", folder = "KitSlope", x = 22.75, y = 19.11, z = 8.54, parts = 11 }
--   FinishImport { name = "MET_KitSlope_StartGate_A_Look2", folder = "KitSlope", x = 23.8, y = 18.31, z = 7.2, parts = 5 }
--   FinishImport { name = "MET_KitSlope_StartGate_A_Look1", folder = "KitSlope", x = 19.6, y = 13.3, z = 3.6, parts = 5 }
--   FinishImport { name = "MET_KitSlope_Turnstile_A", folder = "KitSlope", x = 5.28, y = 5.6, z = 3.2, parts = 9 }
--   FinishImport { name = "MET_KitSlope_Turnstile_A_Look2", folder = "KitSlope", x = 5.28, y = 3.56, z = 3.2, parts = 7 }
--   FinishImport { name = "MET_KitSlope_Turnstile_A_Look1", folder = "KitSlope", x = 5, y = 3.4, z = 3, parts = 4 }
--   FinishImport { name = "MET_KitSlope_QueuePost_Red", folder = "KitSlope", x = 1.2, y = 3.6, z = 1.2, parts = 4 }
--   FinishImport { name = "MET_KitSlope_QueueRope_8", folder = "KitSlope", x = 7.84, y = 3.12, z = 0.16, parts = 3 }
--   FinishImport { name = "MET_KitSlope_QueueRope_4", folder = "KitSlope", x = 3.84, y = 3.12, z = 0.16, parts = 3 }
--   FinishImport { name = "MET_KitSlope_BannerArch_A", folder = "KitSlope", x = 22.86, y = 13.05, z = 3.16, parts = 7 }
--   FinishImport { name = "MET_KitSlope_BannerPole_A", folder = "KitSlope", x = 5.4, y = 12.92, z = 1.6, parts = 7 }
--   FinishImport { name = "MET_KitSlope_SlalomGate_A", folder = "KitSlope", x = 3.28, y = 6.58, z = 0.28, parts = 4 }
--   FinishImport { name = "MET_KitSlope_Floodlight_A", folder = "KitSlope", x = 4.8, y = 15.69, z = 5.6, parts = 5 }
--   FinishImport { name = "MET_KitSlope_Torch_A", folder = "KitSlope", x = 1.84, y = 7.3, z = 1.84, parts = 7 }
--   FinishImport { name = "MET_KitSlope_LampBanner_A", folder = "KitSlope", x = 5.6, y = 10.55, z = 1.8, parts = 8 }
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
	BlockDark = { color = "6B4528", material = Enum.Material.SmoothPlastic },
	BlockLight = { color = "8A5A34", material = Enum.Material.SmoothPlastic },
	BlockTimber = { color = "4A3020", material = Enum.Material.SmoothPlastic },
	BlockStone = { color = "8C8C88", material = Enum.Material.SmoothPlastic },
	BannerNavy = { color = "1E3A78", material = Enum.Material.Fabric },
	Cord = { color = "9E1F27", material = Enum.Material.Fabric },
	Screen = { color = "4FA3D9", material = Enum.Material.Neon },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	Void = { color = "FF00FF", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitSlope_StartGate_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(-8.3, 1.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 3.800, 5.600) },
			{ name = "Body_2", cf = CFrame.new(8.3, 1.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 3.800, 5.600) },
			{ name = "Body_3", cf = CFrame.new(-8.3, 7.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 7.700, 4.800) },
			{ name = "Body_4", cf = CFrame.new(8.3, 7.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 7.700, 4.800) },
		},
		markers = {
			Gate_1 = CFrame.lookAt(Vector3.new(-4.6, 0, 0), Vector3.new(-4.6, 0, -1)),
			Gate_2 = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
			Gate_3 = CFrame.lookAt(Vector3.new(4.6, 0, 0), Vector3.new(4.6, 0, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 13.1, -2.7), Vector3.new(0, 13.1, -3.7)),
			Sign_B = CFrame.lookAt(Vector3.new(0, 9.45, -2.35), Vector3.new(0, 9.45, -3.35)),
			Lights_1 = CFrame.new(-6.4, 7, -2.1),
			Lights_2 = CFrame.new(6.4, 7, -2.1),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_StartGate_A_Look2 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(-8.3, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 11.500, 4.600) },
			{ name = "Body_2", cf = CFrame.new(8.3, 5.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 11.500, 4.600) },
		},
		markers = {
			Gate_1 = CFrame.lookAt(Vector3.new(-4.6, 0, 0), Vector3.new(-4.6, 0, -1)),
			Gate_2 = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
			Gate_3 = CFrame.lookAt(Vector3.new(4.6, 0, 0), Vector3.new(4.6, 0, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 9.5, -2.7), Vector3.new(0, 9.5, -3.7)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_StartGate_A_Look1 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(-8.3, 6.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 12.300, 3.000) },
			{ name = "Body_2", cf = CFrame.new(8.3, 6.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.000, 12.300, 3.000) },
		},
		markers = {
			Gate_1 = CFrame.lookAt(Vector3.new(-4.6, 0, 0), Vector3.new(-4.6, 0, -1)),
			Gate_2 = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
			Gate_3 = CFrame.lookAt(Vector3.new(4.6, 0, 0), Vector3.new(4.6, 0, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 11.4, -2.7), Vector3.new(0, 11.4, -3.7)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_Turnstile_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.575, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 3.150, 3.200) },
		},
		markers = {
			Pass = CFrame.lookAt(Vector3.new(2.3, 0, 0), Vector3.new(2.3, 0, 1)),
			Scan = CFrame.lookAt(Vector3.new(0, 5.15, -1.5), Vector3.new(0, 5.15, -2.5)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_Turnstile_A_Look2 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.625, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 3.250, 3.200) },
		},
		markers = {
			Pass = CFrame.lookAt(Vector3.new(2.3, 0, 0), Vector3.new(2.3, 0, 1)),
			Scan = CFrame.lookAt(Vector3.new(0, 3.45, -1), Vector3.new(0, 3.45, -2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_Turnstile_A_Look1 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 3.400, 3.000) },
		},
		markers = {
			Pass = CFrame.lookAt(Vector3.new(2.3, 0, 0), Vector3.new(2.3, 0, 1)),
			Scan = CFrame.lookAt(Vector3.new(0, 3.4, 0), Vector3.new(0, 3.4, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_QueuePost_Red = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 3.400, 0.600) },
		},
		markers = {
			Hook_E = CFrame.lookAt(Vector3.new(0.2, 3, 0), Vector3.new(1.2, 3, 0)),
			Hook_W = CFrame.lookAt(Vector3.new(-0.2, 3, 0), Vector3.new(-1.2, 3, 0)),
			Hook_N = CFrame.lookAt(Vector3.new(0, 3, 0.2), Vector3.new(0, 3, 1.2)),
			Hook_S = CFrame.lookAt(Vector3.new(0, 3, -0.2), Vector3.new(0, 3, -1.2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_QueueRope_8 = {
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
	MET_KitSlope_QueueRope_4 = {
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
	MET_KitSlope_BannerArch_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(-10, 6.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 12.800, 1.800) },
			{ name = "Body_2", cf = CFrame.new(10, 6.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 12.800, 1.800) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 11.4, -0.55), Vector3.new(0, 11.4, -1.55)),
			Sign_Back = CFrame.lookAt(Vector3.new(0, 11.4, 0.55), Vector3.new(0, 11.4, 1.55)),
			Finish = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_BannerPole_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.375, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 0.750, 1.600) },
			{ name = "Body_2", cf = CFrame.new(0, 6.375, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.400, 11.250, 0.400) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(1.47, 9.1, -0.05), Vector3.new(1.47, 9.1, -1.05)),
			Sign_Back = CFrame.lookAt(Vector3.new(1.47, 9.1, 0.05), Vector3.new(1.47, 9.1, 1.05)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_SlalomGate_A = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 4.95, -0.05), Vector3.new(0, 4.95, -1.05)),
			Pass = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, 0, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_Floodlight_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.5, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.600, 11.000, 4.600) },
		},
		markers = {
			Light_1 = CFrame.lookAt(Vector3.new(-0.85, 13.3, -0.9), Vector3.new(-0.85, 12.958, -1.8397)),
			Light_2 = CFrame.lookAt(Vector3.new(0.85, 13.3, -0.9), Vector3.new(0.85, 12.958, -1.8397)),
			Light_3 = CFrame.lookAt(Vector3.new(-0.85, 14.95, -0.9), Vector3.new(-0.85, 14.608, -1.8397)),
			Light_4 = CFrame.lookAt(Vector3.new(0.85, 14.95, -0.9), Vector3.new(0.85, 14.608, -1.8397)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_Torch_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.64, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.500, 1.280, 1.500) },
			{ name = "Body_2", cf = CFrame.new(0, 3.34, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 4.120, 0.600) },
		},
		markers = {
			Fire = CFrame.lookAt(Vector3.new(0, 6.4, 0), Vector3.new(0, 7.4, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitSlope_LampBanner_A = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.975, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.950, 1.600) },
			{ name = "Body_2", cf = CFrame.new(0, 5.975, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.700, 8.050, 0.700) },
		},
		markers = {
			Light = CFrame.new(2.4, 7.45, 0),
			Sign = CFrame.lookAt(Vector3.new(-1.22, 6.7, -0.05), Vector3.new(-1.22, 6.7, -1.05)),
			Sign_Back = CFrame.lookAt(Vector3.new(-1.22, 6.7, 0.05), Vector3.new(-1.22, 6.7, 1.05)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit des pistes (lot D)")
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
print(`[MET] kit des pistes (lot D) : {done} modèle(s) finis`)
