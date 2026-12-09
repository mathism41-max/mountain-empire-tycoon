--!strict
-- finish_heritage_cine_studio.luau : GÉNÉRÉ par tools/blender/model_heritage_cine.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- cinématique « L'héritage d'Émile » : accessoires
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Cine_Pulley_New", folder = "Cinematic", x = 9.2, y = 5.2, z = 17.2, parts = 7 }
--   FinishImport { name = "MET_Cine_Pulley_Rusty", folder = "Cinematic", x = 9.2, y = 5.2, z = 17.2, parts = 10 }
--   FinishImport { name = "MET_Cine_Lever_New", folder = "Cinematic", x = 6.8, y = 8, z = 7.2, parts = 9 }
--   FinishImport { name = "MET_Cine_Lever_Rusty", folder = "Cinematic", x = 6.8, y = 8, z = 7.2, parts = 10 }
--   FinishImport { name = "MET_Cine_ChaletWindow_Lit", folder = "Cinematic", x = 8, y = 8, z = 3.6, parts = 8 }
--   FinishImport { name = "MET_Cine_Perche_New", folder = "Cinematic", x = 0.8, y = 18.21, z = 0.9, parts = 4 }
--   FinishImport { name = "MET_Cine_LeverCabin_New", folder = "Cinematic", x = 7.28, y = 9.58, z = 9.04, parts = 14 }
--   FinishImport { name = "MET_Cine_Booth_Closed", folder = "Cinematic", x = 7.88, y = 7.62, z = 5.27, parts = 12 }
--   FinishImport { name = "MET_Cine_Bench_Old", folder = "Cinematic", x = 4.9, y = 3.47, z = 2.27, parts = 4 }
-- puis sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets et coller ce fichier dans la barre
-- de commande. Pour chaque Model : 1. aucune MeshPart ne collisionne (collisions = Parts simples), ancrage ;
-- 2. repère `_Anchor` invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées, aucun nouvel envoi) sur `_WoodDark`,
-- `_WoodLight`, `_Stone` ; 4. couleurs hors palette (table EXTRA) ; 5. dossier `Colliders` ; 6. Part invisible `Markers`
-- au pivot avec les Attachments nommés pour le code ; 7. état par défaut (groupes cachés, vitres éteintes), attributs.
-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.
-- Lot v3 (2026-12-09) : entrées MET_Cine_LeverCabin_New, MET_Cine_Booth_Closed, MET_Cine_Bench_Old ajoutées par tools/blender/model_heritage_cine_v3.py.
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
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Cine_Pulley_New = {
		colliders = {
		},
		markers = {
			HubAxis = CFrame.new(0, 3.75, 0),
			BoltTop = CFrame.lookAt(Vector3.new(0, 4.37, -3.55), Vector3.new(0, 5.37, -3.55)),
			HandLeft = CFrame.new(-0.34, 4.17, -3.6),
			HandRight = CFrame.new(0.34, 4.17, -3.6),
			CableDropLeft = CFrame.new(-4.13, 3.95, 4.5),
			CableDropRight = CFrame.new(4.13, 3.95, 4.5),
			CamBolt = CFrame.lookAt(Vector3.new(1.3, 5.35, -5.75), Vector3.new(0, 4.35, -3.55)),
			Stand = CFrame.lookAt(Vector3.new(0, 0, -5.5143), Vector3.new(0, 0, -4.5143)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "New",
			MET_RotatingGroups = "Wheel,Bolt",
			MET_HideOnSnowFall = "",
		},
	},
	MET_Cine_Pulley_Rusty = {
		colliders = {
		},
		markers = {
			HubAxis = CFrame.new(0, 3.75, 0),
			BoltTop = CFrame.lookAt(Vector3.new(0, 4.37, -3.55), Vector3.new(0, 5.37, -3.55)),
			HandLeft = CFrame.new(-0.34, 4.17, -3.6),
			HandRight = CFrame.new(0.34, 4.17, -3.6),
			CableDropLeft = CFrame.new(-4.13, 3.95, 4.5),
			CableDropRight = CFrame.new(4.13, 3.95, 4.5),
			CamBolt = CFrame.lookAt(Vector3.new(1.3, 5.35, -5.75), Vector3.new(0, 4.35, -3.55)),
			Stand = CFrame.lookAt(Vector3.new(0, 0, -5.5143), Vector3.new(0, 0, -4.5143)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "Rusty",
			MET_RotatingGroups = "Wheel,Bolt",
			MET_HideOnSnowFall = "CableSnow",
		},
	},
	MET_Cine_Lever_New = {
		colliders = {
		},
		markers = {
			LeverAxis = CFrame.new(0.32, 3.6, -0.62),
			LeverGrip = CFrame.new(0.32, 5.1161, -0.2977),
			Gauge = CFrame.lookAt(Vector3.new(-0.85, 4.45, -0.9), Vector3.new(-0.85, 4.45, -1.9)),
			LampBulb = CFrame.new(1.7, 7.1, -0.75),
			PilotLamp = CFrame.new(-1, 4.95, -0.85),
			Stand = CFrame.lookAt(Vector3.new(1.0714, 0.18, -2.5), Vector3.new(1.0714, 0.18, -1.5)),
			CamLever = CFrame.lookAt(Vector3.new(2.6, 5, -3.2), Vector3.new(0.2, 4.2, -0.6)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "New",
			MET_LeverModeled = "On",
			MET_LeverOnToOffDeg = -70,
			MET_LightGroups = "Lamp",
		},
	},
	MET_Cine_Lever_Rusty = {
		colliders = {
		},
		markers = {
			LeverAxis = CFrame.new(0.32, 3.6, -0.62),
			LeverGrip = CFrame.new(0.32, 4.4214, -1.9345),
			Gauge = CFrame.lookAt(Vector3.new(-0.85, 4.45, -0.9), Vector3.new(-0.85, 4.45, -1.9)),
			LampBulb = CFrame.new(1.7, 7.1, -0.75),
			PilotLamp = CFrame.new(-1, 4.95, -0.85),
			Stand = CFrame.lookAt(Vector3.new(1.0714, 0.18, -2.5), Vector3.new(1.0714, 0.18, -1.5)),
			CamLever = CFrame.lookAt(Vector3.new(2.6, 5, -3.2), Vector3.new(0.2, 4.2, -0.6)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "Rusty",
			MET_LeverModeled = "Off",
			MET_LeverOnToOffDeg = -70,
			MET_LightGroups = "Lamp",
		},
	},
	MET_Cine_ChaletWindow_Lit = {
		colliders = {
		},
		markers = {
			RoomLight = CFrame.lookAt(Vector3.new(0, 4.3, 1.3), Vector3.new(0, 4.3, 0.3)),
			WindowCenter = CFrame.lookAt(Vector3.new(0, 4.2, 0), Vector3.new(0, 4.2, -1)),
			SilhouetteHead = CFrame.new(-0.1, 4.6, 1.12),
			CamWindow = CFrame.lookAt(Vector3.new(0.6, 3.6, -9), Vector3.new(0, 4.2, 0)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Glass = 0.35 },
		attrs = {
			MET_SilhouetteGroup = "Silhouette",
			MET_LightGroups = "Room",
		},
	},
	MET_Cine_Perche_New = {
		colliders = {
		},
		markers = {
			Clamp = CFrame.new(0, 19.54, 0),
			Disc = CFrame.lookAt(Vector3.new(0, 1.8, 0), Vector3.new(0, 2.8, 0)),
			Grip = CFrame.new(0, 2.75, 0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "New",
		},
	},
	MET_Cine_LeverCabin_New = {
		colliders = {
		},
		markers = {
			LeverAxis = CFrame.new(0.32, 3.6, -0.62),
			LeverGrip = CFrame.new(0.32, 5.1161, -0.2977),
			Gauge = CFrame.lookAt(Vector3.new(-0.85, 4.45, -0.9), Vector3.new(-0.85, 4.45, -1.9)),
			LampBulb = CFrame.new(1.7, 7.1, -0.75),
			PilotLamp = CFrame.new(-1, 4.95, -0.85),
			Stand = CFrame.lookAt(Vector3.new(1.0714, 0.18, -2.5), Vector3.new(1.0714, 0.18, -1.5)),
			CamLever = CFrame.lookAt(Vector3.new(2.6, 5, -3.2), Vector3.new(0.2, 4.2, -0.6)),
			ChimneySmoke = CFrame.lookAt(Vector3.new(-1.55, 9.62, 2.5), Vector3.new(-1.55, 10.62, 2.5)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "New",
			MET_LeverModeled = "On",
			MET_LeverOnToOffDeg = -70,
			MET_LightGroups = "Lamp",
		},
	},
	MET_Cine_Booth_Closed = {
		colliders = {
		},
		markers = {
			Counter = CFrame.lookAt(Vector3.new(0, 2.95, -1.95), Vector3.new(0, 2.95, -2.95)),
			Sign = CFrame.lookAt(Vector3.new(0, 5.275, -1.9), Vector3.new(0, 5.275, -2.9)),
			Shutter = CFrame.lookAt(Vector3.new(0, 3.725, -1.6), Vector3.new(0, 3.725, -2.6)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "Closed",
		},
	},
	MET_Cine_Bench_Old = {
		colliders = {
		},
		markers = {
			Seat_1 = CFrame.lookAt(Vector3.new(0, 1.5571, -0.03), Vector3.new(0, 1.5571, -1.03)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			MET_State = "Old",
			MET_SeatHeight = 1.557,
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition cinématique « L'héritage d'Émile » : accessoires")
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
print(`[MET] cinématique « L'héritage d'Émile » : accessoires : {done} modèle(s) finis`)
