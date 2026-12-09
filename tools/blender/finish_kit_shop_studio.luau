--!strict
-- finish_kit_shop_studio.luau : GÉNÉRÉ par tools/blender/model_kit_shop.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit étals et vitrines
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_KitShop_SkiRack_A", folder = "KitShop", x = 6.57, y = 5.82, z = 2.7, parts = 12 }
--   FinishImport { name = "MET_KitShop_SkiRack_A_Look2", folder = "KitShop", x = 4.7, y = 4.93, z = 2.15, parts = 7 }
--   FinishImport { name = "MET_KitShop_SkiRack_A_Look1", folder = "KitShop", x = 4.9, y = 4.4, z = 1.4, parts = 6 }
--   FinishImport { name = "MET_KitShop_SouvenirRack_A", folder = "KitShop", x = 5.48, y = 5.3, z = 1.8, parts = 11 }
--   FinishImport { name = "MET_KitShop_SouvenirRack_A_Look2", folder = "KitShop", x = 4.72, y = 4.31, z = 2.02, parts = 9 }
--   FinishImport { name = "MET_KitShop_SouvenirRack_A_Look1", folder = "KitShop", x = 3.4, y = 2.82, z = 1.6, parts = 6 }
--   FinishImport { name = "MET_KitShop_PostcardSpinner_A", folder = "KitShop", x = 1.67, y = 5.7, z = 1.67, parts = 8 }
--   FinishImport { name = "MET_KitShop_CheeseShelf_A", folder = "KitShop", x = 6.14, y = 6.7, z = 5.2, parts = 7 }
--   FinishImport { name = "MET_KitShop_BreadShelf_A", folder = "KitShop", x = 6.14, y = 6.7, z = 5.2, parts = 7 }
--   FinishImport { name = "MET_KitShop_CowBells_8", folder = "KitShop", x = 7.98, y = 1.7, z = 1.6, parts = 5 }
--   FinishImport { name = "MET_KitShop_CheeseStall_A", folder = "KitShop", x = 8.66, y = 3.97, z = 2.3, parts = 11 }
--   FinishImport { name = "MET_KitShop_SignOrnate_A", folder = "KitShop", x = 0.64, y = 4.05, z = 8.5, parts = 7 }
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
	Cheese = { color = "E0A23E", material = Enum.Material.SmoothPlastic },
	Bread = { color = "DDA35C", material = Enum.Material.SmoothPlastic },
	BreadDark = { color = "B8742F", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	KnitRed = { color = "C8282E", material = Enum.Material.Fabric },
	KnitBlue = { color = "2F6FD6", material = Enum.Material.Fabric },
	KnitYellow = { color = "E0B33A", material = Enum.Material.Fabric },
	KnitGreen = { color = "2F8A6A", material = Enum.Material.Fabric },
	Plush = { color = "9A6A3E", material = Enum.Material.Fabric },
	PlushCream = { color = "EDE3CF", material = Enum.Material.Fabric },
	CardSky = { color = "6E9BDA", material = Enum.Material.SmoothPlastic },
	Jam = { color = "7E2430", material = Enum.Material.Glass },
	Honey = { color = "D9952B", material = Enum.Material.Glass },
	Chalk = { color = "2E3833", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_KitShop_SkiRack_A = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 2.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.500, 4.600, 2.700) },
		},
		markers = {
			Front = CFrame.lookAt(Vector3.new(0, 0, -1.4), Vector3.new(0, 0, -2.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_SkiRack_A_Look2 = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 1.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 3.600, 2.000) },
		},
		markers = {
			Front = CFrame.lookAt(Vector3.new(0, 0, -1.1), Vector3.new(0, 0, -2.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_SkiRack_A_Look1 = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 1.3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 2.600, 1.400) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_SouvenirRack_A = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 2.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.300, 5.200, 1.800) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_SouvenirRack_A_Look2 = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 2.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.900, 4.300, 1.900) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_SouvenirRack_A_Look1 = {
		colliders = {
			{ name = "Rack", cf = CFrame.new(0, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.400, 2.000, 1.600) },
		},
		markers = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_PostcardSpinner_A = {
		colliders = {
			{ name = "Stand", cf = CFrame.new(0, 2.85, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.100, 5.700, 1.100) },
		},
		markers = {
			Spin = CFrame.lookAt(Vector3.new(0, 0.3, 0), Vector3.new(0, 1.3, 0)),
			Sign = CFrame.lookAt(Vector3.new(0, 5.45, -0.04), Vector3.new(0, 5.45, -1.04)),
			Sign_B = CFrame.lookAt(Vector3.new(0, 5.45, 0.04), Vector3.new(0, 5.45, 1.04)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_CheeseShelf_A = {
		colliders = {
		},
		markers = {
			Shelf_1 = CFrame.lookAt(Vector3.new(0, 1.85, 1.8), Vector3.new(0, 1.85, 0.8)),
			Shelf_2 = CFrame.lookAt(Vector3.new(0, 3.45, 1.8), Vector3.new(0, 3.45, 0.8)),
			Shelf_3 = CFrame.lookAt(Vector3.new(0, 5.05, 1.8), Vector3.new(0, 5.05, 0.8)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_BreadShelf_A = {
		colliders = {
		},
		markers = {
			Shelf_1 = CFrame.lookAt(Vector3.new(0, 1.85, 1.8), Vector3.new(0, 1.85, 0.8)),
			Shelf_2 = CFrame.lookAt(Vector3.new(0, 3.45, 1.8), Vector3.new(0, 3.45, 0.8)),
			Shelf_3 = CFrame.lookAt(Vector3.new(0, 5.05, 1.8), Vector3.new(0, 5.05, 0.8)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_CowBells_8 = {
		colliders = {
		},
		markers = {
			Snap_L = CFrame.new(-4, 0, 0),
			Snap_R = CFrame.new(4, 0, 0),
			Mount = CFrame.lookAt(Vector3.new(0, 1.46, 0), Vector3.new(0, 1.46, -1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_CheeseStall_A = {
		colliders = {
			{ name = "Table", cf = CFrame.new(0, 1.375, -0.035, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 2.750, 2.170) },
			{ name = "Slate", cf = CFrame.new(-3.6, 1.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 3.200, 0.800) },
		},
		markers = {
			Seller = CFrame.lookAt(Vector3.new(0, 0, 2.1), Vector3.new(0, 0, 1.1)),
			Customer = CFrame.lookAt(Vector3.new(0, 0, -2.4), Vector3.new(0, 0, -1.4)),
			Sign = CFrame.lookAt(Vector3.new(-3.6, 2.25, -0.25), Vector3.new(-3.6, 2.25, -1.25)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_KitShop_SignOrnate_A = {
		colliders = {
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0.17, 1.15, -2.05), Vector3.new(1.17, 1.15, -2.05)),
			Sign_B = CFrame.lookAt(Vector3.new(-0.17, 1.15, -2.05), Vector3.new(-1.17, 1.15, -2.05)),
			Mount = CFrame.lookAt(Vector3.new(0, 2.8, 0), Vector3.new(0, 2.8, -1)),
		},
		hidden = { "CrestBread" },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit étals et vitrines")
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
print(`[MET] kit étals et vitrines : {done} modèle(s) finis`)
