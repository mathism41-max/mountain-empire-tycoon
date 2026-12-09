--!strict
-- finish_groomer_kit_studio.luau : GÉNÉRÉ par tools/blender/model_groomer_kit.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- kit de la dameuse
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_GroomerKit_TrackCleats", folder = "Vehicles", x = 13.6, y = 3.47, z = 25.54, parts = 2 }
--   FinishImport { name = "MET_GroomerKit_TillerFast", folder = "Vehicles", x = 13.6, y = 5.87, z = 31.83, parts = 5 }
--   FinishImport { name = "MET_GroomerKit_V8Exhaust", folder = "Vehicles", x = 13.6, y = 10.6, z = 25.54, parts = 4 }
--   FinishImport { name = "MET_GroomerKit_BladeWide", folder = "Vehicles", x = 16.17, y = 4.61, z = 26.91, parts = 5 }
--   FinishImport { name = "MET_GroomerKit_TillerWings", folder = "Vehicles", x = 22, y = 3.09, z = 25.54, parts = 9 }
--   FinishImport { name = "MET_GroomerKit_FinisherWide", folder = "Vehicles", x = 21.86, y = 2.28, z = 26.72, parts = 11 }
--   FinishImport { name = "MET_GroomerKit_CabHeated", folder = "Vehicles", x = 13.6, y = 13.78, z = 25.54, parts = 10 }
--   FinishImport { name = "MET_GroomerKit_CabPanorama", folder = "Vehicles", x = 13.6, y = 11.25, z = 25.54, parts = 5 }
--   FinishImport { name = "MET_GroomerKit_Tracks_W16", folder = "Vehicles", x = 15.95, y = 0.23, z = 16, parts = 2 }
--   FinishImport { name = "MET_GroomerKit_Tracks_W19", folder = "Vehicles", x = 18.95, y = 0.23, z = 16, parts = 2 }
--   FinishImport { name = "MET_GroomerKit_Tracks_W22", folder = "Vehicles", x = 21.95, y = 0.23, z = 16, parts = 2 }
--   FinishImport { name = "MET_GroomerKit_Tracks_W25", folder = "Vehicles", x = 24.95, y = 0.23, z = 16, parts = 2 }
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
	Groom = { "rbxassetid://89733793488346", "rbxassetid://116960762862147", "rbxassetid://105378263032606" }, -- groom_tracks (couleur, normale OpenGL, rugosité), 1 image = 2.24 m
}
-- Clés absentes de la copie Studio d'ApplyPalette (ajoutées à met_kit.PALETTE pour le village)
local EXTRA: { [string]: { color: string, material: Enum.Material } } = {
	Cream = { color = "E6DCC3", material = Enum.Material.SmoothPlastic },
	Ice = { color = "B4D7EC", material = Enum.Material.Ice },
	Rope = { color = "9C8560", material = Enum.Material.Fabric },
	PaintBlue = { color = "2F6FD6", material = Enum.Material.Wood },
	Water = { color = "3E8DAE", material = Enum.Material.Glass },
	Primary = { color = "C8282E", material = Enum.Material.SmoothPlastic },
	Accent = { color = "3A3E44", material = Enum.Material.Metal },
	Chrome = { color = "D5D9DE", material = Enum.Material.Metal },
	LedWhite = { color = "EEF4FF", material = Enum.Material.Neon },
	Fog = { color = "E8EEF3", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Groom = { color = "F4F7FB", material = Enum.Material.Snow },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_GroomerKit_TrackCleats = {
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
	MET_GroomerKit_TillerFast = {
		colliders = {
		},
		markers = {
			Spray_1 = CFrame.lookAt(Vector3.new(-3.5714, 1.9643, 12.4836), Vector3.new(-3.5714, 2.7643, 13.0836)),
			Spray_2 = CFrame.lookAt(Vector3.new(0, 1.9643, 12.4836), Vector3.new(0, 2.7643, 13.0836)),
			Spray_3 = CFrame.lookAt(Vector3.new(3.5714, 1.9643, 12.4836), Vector3.new(3.5714, 2.7643, 13.0836)),
		},
		hidden = { "Spray" },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_GroomerKit_V8Exhaust = {
		colliders = {
		},
		markers = {
			Smoke_1 = CFrame.lookAt(Vector3.new(-2.5, 10.4643, -2.0879), Vector3.new(-2.5, 11.4643, -2.0879)),
			Smoke_2 = CFrame.lookAt(Vector3.new(2.5, 10.4643, -2.0879), Vector3.new(2.5, 11.4643, -2.0879)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_GroomerKit_BladeWide = {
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
	MET_GroomerKit_TillerWings = {
		colliders = {
		},
		markers = {
			Hinge_L = CFrame.lookAt(Vector3.new(-5.7143, 2.6429, 10.5193), Vector3.new(-5.7143, 2.6429, 9.5193)),
			Hinge_R = CFrame.lookAt(Vector3.new(5.7143, 2.6429, 10.5193), Vector3.new(5.7143, 2.6429, 9.5193)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			FoldDegrees = 90,
		},
	},
	MET_GroomerKit_FinisherWide = {
		colliders = {
		},
		markers = {
			Hinge_L = CFrame.lookAt(Vector3.new(-5.7143, 2.6429, 10.5193), Vector3.new(-5.7143, 2.6429, 9.5193)),
			Hinge_R = CFrame.lookAt(Vector3.new(5.7143, 2.6429, 10.5193), Vector3.new(5.7143, 2.6429, 9.5193)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			FoldDegrees = 90,
		},
	},
	MET_GroomerKit_CabHeated = {
		colliders = {
		},
		markers = {
			Radio = CFrame.lookAt(Vector3.new(0, 9.6429, -7.195), Vector3.new(0, 9.6429, -6.195)),
			Voyant = CFrame.new(1.4286, 5.8571, -8.0164),
			Antenna = CFrame.new(2.6786, 13.7857, -2.695),
		},
		hidden = { "Fog" },
		sleepGlass = false,
		transp = { Fog = 0.55 },
		attrs = {
		},
	},
	MET_GroomerKit_CabPanorama = {
		colliders = {
		},
		markers = {
			LedBar = CFrame.lookAt(Vector3.new(0, 11.1071, -8.945), Vector3.new(0, 11.1071, -9.945)),
			RearLeds = CFrame.lookAt(Vector3.new(0, 10.2143, -2.6593), Vector3.new(0, 10.2143, -1.6593)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_GroomerKit_Tracks_W16 = {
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
	MET_GroomerKit_Tracks_W19 = {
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
	MET_GroomerKit_Tracks_W22 = {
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
	MET_GroomerKit_Tracks_W25 = {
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
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition kit de la dameuse")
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
print(`[MET] kit de la dameuse : {done} modèle(s) finis`)
