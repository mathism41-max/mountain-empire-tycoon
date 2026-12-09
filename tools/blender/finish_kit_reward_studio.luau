--!strict
-- finish_kit_reward_studio.luau : GÉNÉRÉ par tools/blender/model_kit_reward.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit des récompenses (lot K)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitReward_Chest_Pine", folder = "KitReward", x = 3.5, y = 2.73, z = 2.7, parts = 11 }
--   FinishImport { name = "MET_KitReward_Chest_Alpine", folder = "KitReward", x = 4.87, y = 3.25, z = 3.68, parts = 11 }
--   FinishImport { name = "MET_KitReward_Chest_Summit", folder = "KitReward", x = 5.47, y = 4.41, z = 4.08, parts = 13 }
--   FinishImport { name = "MET_KitReward_Chest_Glow", folder = "KitReward", x = 5.87, y = 5.35, z = 4.28, parts = 16 }
--   FinishImport { name = "MET_KitReward_Podium_A", folder = "KitReward", x = 19.73, y = 3.2, z = 7.9, parts = 6 }
--   FinishImport { name = "MET_KitReward_Trophy_Gold", folder = "KitReward", x = 2.76, y = 2.6, z = 1.85, parts = 4 }
--   FinishImport { name = "MET_KitReward_Trophy_Silver", folder = "KitReward", x = 2.34, y = 2.2, z = 1.56, parts = 4 }
--   FinishImport { name = "MET_KitReward_Trophy_Bronze", folder = "KitReward", x = 2.02, y = 1.9, z = 1.35, parts = 4 }
--   FinishImport { name = "MET_KitReward_TrophyTable_A", folder = "KitReward", x = 5.04, y = 2.6, z = 2.08, parts = 4 }
--   FinishImport { name = "MET_KitReward_Timer_A", folder = "KitReward", x = 4.2, y = 7.82, z = 3.04, parts = 6 }
--   FinishImport { name = "MET_KitReward_Barrier_8", folder = "KitReward", x = 8, y = 3.4, z = 2, parts = 3 }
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
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	Silver = { color = "D5DBE3", material = Enum.Material.Metal },
	Bronze = { color = "B0703A", material = Enum.Material.Metal },
	WoodRed = { color = "6E3222", material = Enum.Material.Wood },
	NightWood = { color = "1E2A4A", material = Enum.Material.Wood },
	Rarity = { color = "F2EBD3", material = Enum.Material.Neon },
	Aurora = { color = "59E8B5", material = Enum.Material.Neon },
	Crystal = { color = "BFE9FF", material = Enum.Material.Ice },
	Display = { color = "0E0F12", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	BannerNavy = { color = "1E3A78", material = Enum.Material.Fabric },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitReward_Chest_Pine = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.2812, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.400, 2.562, 2.300) },
		},
		markers = {
			Hinge = CFrame.new(0, 1.7, 1.15),
			Burst = CFrame.lookAt(Vector3.new(0, 1.5, 0), Vector3.new(0, 2.5, 0)),
			Light = CFrame.new(0, 2.3, 0),
			Reveal = CFrame.lookAt(Vector3.new(0, 5.1625, -0.4), Vector3.new(0, 5.1625, -1.4)),
			Sparkle_L = CFrame.new(-2, 2.5, -0.3),
			Sparkle_R = CFrame.new(2, 2.5, -0.3),
			Lock = CFrame.lookAt(Vector3.new(0, 1.18, -1.45), Vector3.new(0, 1.18, -2.45)),
			Cam = CFrame.lookAt(Vector3.new(0, 5.7625, -12.05), Vector3.new(0, 5.4825, -11.05)),
		},
		hidden = { "Shards" },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChestKind = "Pine",
			LidOpenDeg = 105,
		},
	},
	MET_KitReward_Chest_Alpine = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.56, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 3.120, 2.800) },
		},
		markers = {
			Hinge = CFrame.new(0, 2, 1.4),
			Burst = CFrame.lookAt(Vector3.new(0, 1.8, 0), Vector3.new(0, 2.8, 0)),
			Light = CFrame.new(0, 2.6, 0),
			Reveal = CFrame.lookAt(Vector3.new(0, 5.72, -0.4), Vector3.new(0, 5.72, -1.4)),
			Sparkle_L = CFrame.new(-2.4, 2.8, -0.3),
			Sparkle_R = CFrame.new(2.4, 2.8, -0.3),
			Lock = CFrame.lookAt(Vector3.new(0, 1.23, -1.7), Vector3.new(0, 1.23, -2.7)),
			Cam = CFrame.lookAt(Vector3.new(0, 6.32, -13.1), Vector3.new(0, 6.04, -12.1)),
		},
		hidden = { "Shards" },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChestKind = "Alpine",
			LidOpenDeg = 105,
		},
	},
	MET_KitReward_Chest_Summit = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.055, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.400, 4.110, 3.200) },
		},
		markers = {
			Hinge = CFrame.new(0, 2.75, 1.6),
			Burst = CFrame.lookAt(Vector3.new(0, 2.55, 0), Vector3.new(0, 3.55, 0)),
			Light = CFrame.new(0, 3.35, 0),
			Reveal = CFrame.lookAt(Vector3.new(0, 6.71, -0.4), Vector3.new(0, 6.71, -1.4)),
			Sparkle_L = CFrame.new(-2.7, 3.55, -0.3),
			Sparkle_R = CFrame.new(2.7, 3.55, -0.3),
			Lock = CFrame.lookAt(Vector3.new(0, 1.905, -1.9), Vector3.new(0, 1.905, -2.9)),
			Cam = CFrame.lookAt(Vector3.new(0, 7.31, -13.9), Vector3.new(0, 7.03, -12.9)),
		},
		hidden = { "Shards" },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChestKind = "Summit",
			LidOpenDeg = 105,
		},
	},
	MET_KitReward_Chest_Glow = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.24, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.800, 4.480, 3.400) },
		},
		markers = {
			Hinge = CFrame.new(0, 2.95, 1.7),
			Burst = CFrame.lookAt(Vector3.new(0, 2.75, 0), Vector3.new(0, 3.75, 0)),
			Light = CFrame.new(0, 3.55, 0),
			Reveal = CFrame.lookAt(Vector3.new(0, 7.08, -0.4), Vector3.new(0, 7.08, -1.4)),
			Sparkle_L = CFrame.new(-2.9, 3.75, -0.3),
			Sparkle_R = CFrame.new(2.9, 3.75, -0.3),
			Lock = CFrame.lookAt(Vector3.new(0, 2.105, -2), Vector3.new(0, 2.105, -3)),
			Cam = CFrame.lookAt(Vector3.new(0, 7.68, -14.4), Vector3.new(0, 7.4, -13.4)),
		},
		hidden = { "Shards" },
		sleepGlass = false,
		transp = {  },
		attrs = {
			ChestKind = "Glow",
			LidOpenDeg = 105,
		},
	},
	MET_KitReward_Podium_A = {
		colliders = {
			{ name = "Step_1", cf = CFrame.new(0, 1.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 3.200, 5.000) },
			{ name = "Step_2", cf = CFrame.new(6, 1.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 2.300, 5.000) },
			{ name = "Step_3", cf = CFrame.new(-6, 0.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.500, 5.000) },
			{ name = "Back_1", cf = CFrame.new(0, 0.625, 3.225, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.250, 1.450) },
			{ name = "Back_2", cf = CFrame.new(0, 1.8, 2.875, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 1.100, 0.750) },
			{ name = "Back_L", cf = CFrame.new(-6, 0.475, 3.125, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 0.950, 1.250) },
			{ name = "Back_R", cf = CFrame.new(6, 0.475, 3.125, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.000, 0.950, 1.250) },
		},
		markers = {
			Place_1 = CFrame.lookAt(Vector3.new(0, 3.2, -0.3), Vector3.new(0, 3.2, -1.3)),
			Place_2 = CFrame.lookAt(Vector3.new(6, 2.3, -0.3), Vector3.new(6, 2.3, -1.3)),
			Place_3 = CFrame.lookAt(Vector3.new(-6, 1.5, -0.3), Vector3.new(-6, 1.5, -1.3)),
			Trophy = CFrame.lookAt(Vector3.new(-11.5, 0, -2), Vector3.new(-11.5, 0, -3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitReward_Trophy_Gold = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.192, 2.600, 1.192) },
		},
		markers = {
			Plate = CFrame.lookAt(Vector3.new(0, 0.2708, -0.65), Vector3.new(0, 0.2708, -1.65)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitReward_Trophy_Silver = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.008, 2.200, 1.008) },
		},
		markers = {
			Plate = CFrame.lookAt(Vector3.new(0, 0.2292, -0.55), Vector3.new(0, 0.2292, -1.55)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitReward_Trophy_Bronze = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.95, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.871, 1.900, 0.871) },
		},
		markers = {
			Plate = CFrame.lookAt(Vector3.new(0, 0.1979, -0.475), Vector3.new(0, 0.1979, -1.475)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitReward_TrophyTable_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 2.600, 2.000) },
		},
		markers = {
			Trophy_1 = CFrame.lookAt(Vector3.new(0, 2.6, 0), Vector3.new(0, 2.6, -1)),
			Trophy_2 = CFrame.lookAt(Vector3.new(1.6, 2.6, 0), Vector3.new(1.6, 2.6, -1)),
			Trophy_3 = CFrame.lookAt(Vector3.new(-1.6, 2.6, 0), Vector3.new(-1.6, 2.6, -1)),
			Sign = CFrame.lookAt(Vector3.new(0, 2.05, -1.05), Vector3.new(0, 2.05, -2.05)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitReward_Timer_A = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 3.85, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.600, 7.700, 0.600) },
		},
		markers = {
			Display = CFrame.lookAt(Vector3.new(0, 6.95, -0.315), Vector3.new(0, 6.95, -1.315)),
			Display_Back = CFrame.lookAt(Vector3.new(0, 6.95, 0.315), Vector3.new(0, 6.95, 1.315)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitReward_Barrier_8 = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.000, 3.400, 0.400) },
		},
		markers = {
			End_L = CFrame.lookAt(Vector3.new(-4, 0, 0), Vector3.new(-5, 0, 0)),
			End_R = CFrame.lookAt(Vector3.new(4, 0, 0), Vector3.new(5, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit des récompenses (lot K)")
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
print(`[MET] kit des récompenses (lot K) : {done} modèle(s) finis`)
