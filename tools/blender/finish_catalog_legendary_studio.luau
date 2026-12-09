--!strict
-- finish_catalog_legendary_studio.luau : GÉNÉRÉ par tools/blender/model_catalog_legendary.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- catalogue, objets Légendaires
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Decor_FirGoldStar", folder = "Catalog", x = 14.41, y = 31.17, z = 14.62, parts = 5 }
--   FinishImport { name = "MET_Decor_LampCrown", folder = "Catalog", x = 3.47, y = 13.94, z = 1.57, parts = 6 }
--   FinishImport { name = "MET_Facade_RestoChalet", folder = "Catalog", x = 40, y = 27, z = 32, parts = 9 }
--   FinishImport { name = "MET_Facade_InnGoldSign", folder = "Catalog", x = 56, y = 32, z = 40, parts = 7 }
--   FinishImport { name = "MET_Acc_GuideStaff", folder = "Catalog", x = 2.79, y = 6.33, z = 0.96, parts = 10 }
--   FinishImport { name = "MET_Acc_HatTyrol", folder = "Catalog", x = 2.81, y = 1.56, z = 2.3, parts = 9 }
--   FinishImport { name = "MET_Skis_Gold_Kit", folder = "Catalog", x = 1.3, y = 0.87, z = 5.22, parts = 5 }
--   FinishImport { name = "MET_Decor_Garland_Star", folder = "Catalog", x = 8.24, y = 2.64, z = 0.34, parts = 5 }
--   FinishImport { name = "MET_Landmark_WelcomeArch_Lantern", folder = "Catalog", x = 30.8, y = 21.91, z = 5.95, parts = 15 }
--   FinishImport { name = "MET_Decor_FlagPole_GoldTop", folder = "Catalog", x = 6.67, y = 25.07, z = 1.9, parts = 4 }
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
	GoldLight = { color = "FFD27A", material = Enum.Material.Neon },
	Fresco = { color = "FFFFFF", material = Enum.Material.Plaster },
	Loden = { color = "3F4A3A", material = Enum.Material.Fabric },
	Feather = { color = "8C6A44", material = Enum.Material.Fabric },
	Horn = { color = "D8CBB0", material = Enum.Material.SmoothPlastic },
	LeatherDark = { color = "3E2C22", material = Enum.Material.Leather },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Decor_FirGoldStar = {
		colliders = {
		},
		markers = {
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 29.8214, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Tree_Fir_L",
		},
	},
	MET_Decor_LampCrown = {
		colliders = {
		},
		markers = {
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 11.1071, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Decor_Lamp_A",
		},
	},
	MET_Facade_RestoChalet = {
		colliders = {
		},
		markers = {
			HangSign = CFrame.lookAt(Vector3.new(-10.6, 11.05, -4.68), Vector3.new(-9.6, 11.05, -4.68)),
			Lights_G1 = CFrame.new(-10.35, 5.75, -3.05),
			Lights_G2 = CFrame.new(10.35, 5.75, -3.05),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 20, -2.3),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Village_Resto_1",
		},
	},
	MET_Facade_InnGoldSign = {
		colliders = {
		},
		markers = {
			HangSign = CFrame.lookAt(Vector3.new(-20.8, 7.65, -8.8), Vector3.new(-19.8, 7.65, -8.8)),
			Lights_G1 = CFrame.new(-21.1, 5.1, -7.17),
			Lights_G2 = CFrame.new(21.1, 5.1, -7.17),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(-20.8, 9, -8.8),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Village_Inn_1",
		},
	},
	MET_Acc_GuideStaff = {
		colliders = {
		},
		markers = {
			BodyBackAttachment = CFrame.lookAt(Vector3.new(0, 3.4, 0), Vector3.new(0, 3.4, -1)),
			LanternHook = CFrame.new(-0.4494, 5.7834, 0.35),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(-0.2888, 5.439, 0.35),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Acc_HatTyrol = {
		colliders = {
		},
		markers = {
			HatAttachment = CFrame.lookAt(Vector3.new(0, 0.55, 0), Vector3.new(0, 0.55, -1)),
			FeatherPivot = CFrame.new(-0.76, 0.36, 0.2),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(-0.74, 0.42, -0.18),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Skis_Gold_Kit = {
		colliders = {
		},
		markers = {
			StarL = CFrame.lookAt(Vector3.new(-0.45, 0.74, -2.585), Vector3.new(-0.45, 0.74, -3.585)),
			StarR = CFrame.lookAt(Vector3.new(0.45, 0.74, -2.585), Vector3.new(0.45, 0.74, -3.585)),
		},
		hosts = {
			Glint = {
				Glint_L = CFrame.new(-0.45, 0.2, -1.25),
				Glint_R = CFrame.new(0.45, 0.2, -1.25),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Decor_Garland_Star = {
		colliders = {
		},
		markers = {
			Hook_L = CFrame.new(-4, 2.6, 0),
			Hook_R = CFrame.new(4, 2.6, 0),
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 0.7, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Landmark_WelcomeArch_Lantern = {
		colliders = {
			{ name = "PillarL", cf = CFrame.new(-13, 8.925, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 17.850, 4.100) },
			{ name = "PillarR", cf = CFrame.new(13, 8.925, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.400, 17.850, 4.100) },
			{ name = "Beam", cf = CFrame.new(0, 14.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(30.800, 3.600, 3.400) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 14.6, -1.79), Vector3.new(0, 14.6, -2.79)),
			SignBack = CFrame.lookAt(Vector3.new(0, 14.6, 1.79), Vector3.new(0, 14.6, 2.79)),
			AltitudeSign = CFrame.lookAt(Vector3.new(13, 10.7, -1.82), Vector3.new(13, 10.7, -2.82)),
		},
		hosts = {
			Glint = {
				Glint_1 = CFrame.new(-13, 18.85, 0),
				Glint_2 = CFrame.new(13, 18.85, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Decor_FlagPole_GoldTop = {
		colliders = {
		},
		markers = {
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 23.3714, 0),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			OverlayOf = "MET_Decor_FlagPole_A",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition catalogue, objets Légendaires")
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
print(`[MET] catalogue, objets Légendaires : {done} modèle(s) finis`)
