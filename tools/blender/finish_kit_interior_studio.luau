--!strict
-- finish_kit_interior_studio.luau : GÉNÉRÉ par tools/blender/model_kit_interior.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit intérieurs
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitIn_Fireplace_Stone", folder = "KitInterior", x = 10.6, y = 12, z = 4.4, parts = 10 }
--   FinishImport { name = "MET_KitIn_Stove_Iron", folder = "KitInterior", x = 4.85, y = 10.25, z = 2.44, parts = 7 }
--   FinishImport { name = "MET_KitIn_Armchair_Club", folder = "KitInterior", x = 3.32, y = 3.35, z = 2.97, parts = 3 }
--   FinishImport { name = "MET_KitIn_Sofa_Plaid", folder = "KitInterior", x = 7.42, y = 3.6, z = 3, parts = 6 }
--   FinishImport { name = "MET_KitIn_CoffeeTable", folder = "KitInterior", x = 4.2, y = 2.2, z = 2.6, parts = 7 }
--   FinishImport { name = "MET_KitIn_Rug_8", folder = "KitInterior", x = 8, y = 0.09, z = 6.3, parts = 3 }
--   FinishImport { name = "MET_KitIn_Bookcase", folder = "KitInterior", x = 5.5, y = 8.4, z = 1.82, parts = 8 }
--   FinishImport { name = "MET_KitIn_TableLong", folder = "KitInterior", x = 10, y = 3.72, z = 3.5, parts = 7 }
--   FinishImport { name = "MET_KitIn_BenchLong", folder = "KitInterior", x = 9.2, y = 1.95, z = 1.3, parts = 4 }
--   FinishImport { name = "MET_KitIn_Chair_Inn", folder = "KitInterior", x = 1.7, y = 4.58, z = 1.7, parts = 3 }
--   FinishImport { name = "MET_KitIn_Buffet", folder = "KitInterior", x = 6.6, y = 4.55, z = 2.36, parts = 8 }
--   FinishImport { name = "MET_KitIn_Chandelier_Antler", folder = "KitInterior", x = 4.9, y = 4.37, z = 5.12, parts = 6 }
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
	LeatherTan = { color = "8A4A2A", material = Enum.Material.Leather },
	Plaid = { color = "A3322B", material = Enum.Material.Fabric },
	PlaidDark = { color = "3B4A3A", material = Enum.Material.Fabric },
	Cushion = { color = "E6DCC6", material = Enum.Material.Fabric },
	RugRed = { color = "7E2E28", material = Enum.Material.Fabric },
	BookRed = { color = "7B3328", material = Enum.Material.SmoothPlastic },
	BookGreen = { color = "3C6B4E", material = Enum.Material.SmoothPlastic },
	BookNavy = { color = "2E3B5C", material = Enum.Material.SmoothPlastic },
	Bone = { color = "D8CBB0", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitIn_Fireplace_Stone = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 6, 0.2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.000, 12.000, 2.800) },
		},
		markers = {
			Fire = CFrame.lookAt(Vector3.new(0, 1.2, 0.1), Vector3.new(0, 1.2, -0.9)),
			Hearth = CFrame.lookAt(Vector3.new(0, 0.4, -2), Vector3.new(0, 0.4, -3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Stove_Iron = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 5.125, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.800, 10.250, 2.200) },
		},
		markers = {
			Fire = CFrame.lookAt(Vector3.new(0, 1.6, -0.6), Vector3.new(0, 1.6, -1.6)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Armchair_Club = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 3.300, 2.900) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 1.8, -0.3), Vector3.new(0, 1.8, -1.3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Sofa_Plaid = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.300, 3.300, 2.900) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-2.1, 1.8, -0.3), Vector3.new(-2.1, 1.8, -1.3)),
			Seat_2 = CFrame.lookAt(Vector3.new(0, 1.8, -0.3), Vector3.new(0, 1.8, -1.3)),
			Seat_3 = CFrame.lookAt(Vector3.new(2.1, 1.8, -0.3), Vector3.new(2.1, 1.8, -1.3)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_CoffeeTable = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 1.600, 2.600) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Rug_8 = {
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
	MET_KitIn_Bookcase = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 4.2, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 8.400, 1.500) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_TableLong = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.425, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.000, 2.850, 3.500) },
		},
		markers = {
			Head = CFrame.lookAt(Vector3.new(6.5, 0, 0), Vector3.new(5.5, 0, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_BenchLong = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.9, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.200, 1.800, 1.300) },
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(-3, 1.95, 0), Vector3.new(-3, 1.95, -1)),
			Seat_2 = CFrame.lookAt(Vector3.new(-1, 1.95, 0), Vector3.new(-1, 1.95, -1)),
			Seat_3 = CFrame.lookAt(Vector3.new(1, 1.95, 0), Vector3.new(1, 1.95, -1)),
			Seat_4 = CFrame.lookAt(Vector3.new(3, 1.95, 0), Vector3.new(3, 1.95, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Chair_Inn = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.29, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.700, 4.580, 1.700) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 1.82, -0.1), Vector3.new(0, 1.82, -1.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Buffet = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.825, -0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.600, 3.650, 2.200) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitIn_Chandelier_Antler = {
		colliders = {
		},
		markers = {
			Mount = CFrame.lookAt(Vector3.new(0, 4.37, 0), Vector3.new(0, 5.37, 0)),
			Light = CFrame.new(0, 2.2, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit intérieurs")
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
print(`[MET] kit intérieurs : {done} modèle(s) finis`)
