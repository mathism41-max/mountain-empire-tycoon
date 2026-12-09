--!strict
-- finish_kit_village_props_studio.luau : GÉNÉRÉ par tools/blender/model_kit_village_props.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit village, accessoires de rue
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Prop_Barrel_A", folder = "KitVillageProps", x = 2.72, y = 3.34, z = 2.75, parts = 2 }
--   FinishImport { name = "MET_Prop_Crate_A", folder = "KitVillageProps", x = 2.92, y = 1.38, z = 1.45, parts = 2 }
--   FinishImport { name = "MET_Prop_Crate_B", folder = "KitVillageProps", x = 1.89, y = 1.8, z = 4.15, parts = 2 }
--   FinishImport { name = "MET_Prop_Bucket_A", folder = "KitVillageProps", x = 1.26, y = 1.95, z = 1.21, parts = 1 }
--   FinishImport { name = "MET_Prop_CheeseBoxes_A", folder = "KitVillageProps", x = 1.21, y = 0.81, z = 0.73, parts = 2 }
--   FinishImport { name = "MET_Prop_Sled_A", folder = "KitVillageProps", x = 2.57, y = 1.54, z = 4.11, parts = 4 }
--   FinishImport { name = "MET_Prop_HandCart_A", folder = "KitVillageProps", x = 4.65, y = 3.55, z = 7.12, parts = 5 }
--   FinishImport { name = "MET_Prop_LogHorse_A", folder = "KitVillageProps", x = 6.85, y = 3.54, z = 4.65, parts = 5 }
--   FinishImport { name = "MET_Prop_CrateStack_A", folder = "KitVillageProps", x = 6.93, y = 3.32, z = 4.1, parts = 2 }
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
	Scan = { "rbxassetid://107458899485818", "rbxassetid://82513019672286", "rbxassetid://136070703745149", "rbxassetid://75779707029676" }, -- met_props_atlas (couleur, normale OpenGL, rugosité, métal)
}
-- Clés absentes de la copie Studio d'ApplyPalette (ajoutées à met_kit.PALETTE pour le village)
local EXTRA: { [string]: { color: string, material: Enum.Material } } = {
	Cream = { color = "E6DCC3", material = Enum.Material.SmoothPlastic },
	Ice = { color = "B4D7EC", material = Enum.Material.Ice },
	Rope = { color = "9C8560", material = Enum.Material.Fabric },
	PaintBlue = { color = "2F6FD6", material = Enum.Material.Wood },
	Water = { color = "3E8DAE", material = Enum.Material.Glass },
	Scan = { color = "8A5A34", material = Enum.Material.Wood },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Prop_Barrel_A = {
		colliders = {
			{ name = "Barrel", cf = CFrame.new(0, 1.5839, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.718, 3.168, 2.746) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_Crate_A = {
		colliders = {
			{ name = "Crate", cf = CFrame.new(0, 0.6179, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.925, 1.236, 1.446) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_Crate_B = {
		colliders = {
			{ name = "Crate", cf = CFrame.new(0, 0.8286, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.889, 1.657, 4.146) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_Bucket_A = {
		colliders = {
			{ name = "Bucket", cf = CFrame.new(0, 0.7326, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.200, 1.465, 1.200) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_CheeseBoxes_A = {
		colliders = {
			{ name = "Stack", cf = CFrame.new(0, 0.4071, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.264, 0.814, 0.779) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_Sled_A = {
		colliders = {
			{ name = "Sled", cf = CFrame.new(0, 0.7701, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.571, 1.540, 4.107) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_HandCart_A = {
		colliders = {
			{ name = "Cart", cf = CFrame.new(0, 1.475, -0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 2.950, 7.000) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_LogHorse_A = {
		colliders = {
			{ name = "Horse", cf = CFrame.new(0.0657, 1.7, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 3.400, 4.600) },
			{ name = "Block", cf = CFrame.new(2.6657, 0.65, -0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.600, 1.300, 1.600) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Prop_CrateStack_A = {
		colliders = {
			{ name = "Crates", cf = CFrame.new(-1.3923, 1.4464, 0.5166, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.146, 2.893, 1.889) },
			{ name = "Barrel", cf = CFrame.new(2.1077, 1.5839, 0.6951, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.718, 3.168, 2.746) },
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit village, accessoires de rue")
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
			if ids and ids[1] == "" then
				warn(`[MET] {part.Name} : images de la clé {key} pas encore envoyées (IDs vides dans MAPS)`)
			elseif ids and not part:FindFirstChildOfClass("SurfaceAppearance") then
				local ok, err = pcall(function()
					local sa = Instance.new("SurfaceAppearance")
					sa.ColorMap = ids[1]
					sa.NormalMap = ids[2]
					sa.RoughnessMap = ids[3]
					if ids[4] and ids[4] ~= "" then
						sa.MetalnessMap = ids[4]
					end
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
print(`[MET] kit village, accessoires de rue : {done} modèle(s) finis`)
