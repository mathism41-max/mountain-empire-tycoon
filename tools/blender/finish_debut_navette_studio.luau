--!strict
-- finish_debut_navette_studio.luau : GÉNÉRÉ par tools/blender/model_debut_navette.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- navette du nouveau début
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Debut_Shuttle_Minibus", folder = "Shuttle", x = 8.62, y = 10.93, z = 19.04, parts = 10 }
--   FinishImport { name = "MET_Debut_Shuttle_Coach", folder = "Shuttle", x = 10.22, y = 13.7, z = 40, parts = 10 }
--   FinishImport { name = "MET_Debut_Shuttle_RackTrain", folder = "Shuttle", x = 10.7, y = 15.4, z = 19.2, parts = 9 }
--   FinishImport { name = "MET_Place_ShuttleQuay_A", folder = "Place", x = 100, y = 3.37, z = 15, parts = 6 }
--   FinishImport { name = "MET_Place_RackTrack_7", folder = "Place", x = 10, y = 0.85, z = 25, parts = 5 }
--   FinishImport { name = "MET_Place_RackTrack_End", folder = "Place", x = 8.4, y = 5.8, z = 6.67, parts = 5 }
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
	CarBlue = { color = "2C5AA0", material = Enum.Material.SmoothPlastic },
	Screen = { color = "8FD3F5", material = Enum.Material.Neon },
	Chalk = { color = "2E3833", material = Enum.Material.SmoothPlastic },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Debut_Shuttle_Minibus = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 4.75, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(7.200, 8.100, 19.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(5.1, 0, -2.4), Vector3.new(6.1, 0, -2.4)),
			Lights_FL = CFrame.lookAt(Vector3.new(-2, 3.8, -9.3), Vector3.new(-2, 3.8, -10.3)),
			Lights_FR = CFrame.lookAt(Vector3.new(2, 3.8, -9.3), Vector3.new(2, 3.8, -10.3)),
			Exhaust = CFrame.lookAt(Vector3.new(-2.2, 1.25, 9.55), Vector3.new(-2.2, 1.25, 10.55)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 9.5,
		},
	},
	MET_Debut_Shuttle_Coach = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 6.65, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.800, 11.900, 40.000) },
		},
		markers = {
			Door_1 = CFrame.lookAt(Vector3.new(5.9, 0, -17.95), Vector3.new(6.9, 0, -17.95)),
			Lights_FL = CFrame.lookAt(Vector3.new(-3.4, 2.8, -19.8), Vector3.new(-3.4, 2.8, -20.8)),
			Lights_FR = CFrame.lookAt(Vector3.new(3.4, 2.8, -19.8), Vector3.new(3.4, 2.8, -20.8)),
			Exhaust = CFrame.lookAt(Vector3.new(-3, 1.35, 20.05), Vector3.new(-3, 1.35, 21.05)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 20,
		},
	},
	MET_Debut_Shuttle_RackTrain = {
		colliders = {
		},
		markers = {
			Lights_5 = CFrame.lookAt(Vector3.new(-3, 4.9, 8.8), Vector3.new(-3, 4.9, 9.8)),
			Lights_6 = CFrame.lookAt(Vector3.new(3, 4.9, 8.8), Vector3.new(3, 4.9, 9.8)),
			Lights_4 = CFrame.lookAt(Vector3.new(0, 11.75, 8.8), Vector3.new(0, 11.75, 9.8)),
			Lights_2 = CFrame.lookAt(Vector3.new(-3, 4.9, -8.8), Vector3.new(-3, 4.9, -9.8)),
			Lights_3 = CFrame.lookAt(Vector3.new(3, 4.9, -8.8), Vector3.new(3, 4.9, -9.8)),
			Lights_1 = CFrame.lookAt(Vector3.new(0, 11.75, -8.8), Vector3.new(0, 11.75, -9.8)),
			Coupler_Front = CFrame.lookAt(Vector3.new(0, 3.05, -9.6), Vector3.new(0, 3.05, -10.6)),
			Coupler_Rear = CFrame.lookAt(Vector3.new(0, 3.05, 9.6), Vector3.new(0, 3.05, 10.6)),
			Door_1 = CFrame.lookAt(Vector3.new(6, 0, -4.9), Vector3.new(7, 0, -4.9)),
			Door_2 = CFrame.lookAt(Vector3.new(-6, 0, -4.9), Vector3.new(-7, 0, -4.9)),
			Door_3 = CFrame.lookAt(Vector3.new(6, 0, 4.9), Vector3.new(7, 0, 4.9)),
			Door_4 = CFrame.lookAt(Vector3.new(-6, 0, 4.9), Vector3.new(-7, 0, 4.9)),
			Pinion = CFrame.new(0, 0.5, 0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HalfLength = 9.6,
			Gauge = 4,
		},
	},
	MET_Place_ShuttleQuay_A = {
		colliders = {
			{ name = "Sidewalk", cf = CFrame.new(0, 0.3, 4.75, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(96.000, 0.600, 5.500) },
		},
		markers = {
			Stop = CFrame.lookAt(Vector3.new(0, 0, -3), Vector3.new(1, 0, -3)),
			DropOff = CFrame.lookAt(Vector3.new(10, 0.55, 4.5), Vector3.new(10, 0.55, 5.5)),
			PickUp = CFrame.lookAt(Vector3.new(-10, 0.55, 4.5), Vector3.new(-10, 0.55, 3.5)),
			Exit_N1 = CFrame.lookAt(Vector3.new(10, 0.55, 7.5), Vector3.new(10, 0.55, 8.5)),
			Exit_N4 = CFrame.lookAt(Vector3.new(-10, 0.55, 7.5), Vector3.new(-10, 0.55, 6.5)),
			Shelter = CFrame.lookAt(Vector3.new(-30, 0.55, 5), Vector3.new(-30, 0.55, 4)),
			Lamp_1 = CFrame.lookAt(Vector3.new(-40, 0.55, 6.5), Vector3.new(-40, 0.55, 5.5)),
			Lamp_2 = CFrame.lookAt(Vector3.new(-20, 0.55, 6.5), Vector3.new(-20, 0.55, 5.5)),
			Lamp_3 = CFrame.lookAt(Vector3.new(20, 0.55, 6.5), Vector3.new(20, 0.55, 5.5)),
			Lamp_4 = CFrame.lookAt(Vector3.new(40, 0.55, 6.5), Vector3.new(40, 0.55, 5.5)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			SidewalkTop = 0.6,
		},
	},
	MET_Place_RackTrack_7 = {
		colliders = {
			{ name = "Ballast", cf = CFrame.new(0, 0.225, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(10.000, 0.450, 25.000) },
		},
		markers = {
			Joint_Front = CFrame.lookAt(Vector3.new(0, 0.85, -12.5), Vector3.new(0, 0.85, -13.5)),
			Joint_Rear = CFrame.lookAt(Vector3.new(0, 0.85, 12.5), Vector3.new(0, 0.85, 13.5)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			RailTop = 0.85,
			Gauge = 4,
			Length = 25,
		},
	},
	MET_Place_RackTrack_End = {
		colliders = {
			{ name = "Stop", cf = CFrame.new(0, 2, 1.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.400, 4.000, 4.300) },
		},
		markers = {
			Lamp = CFrame.lookAt(Vector3.new(0, 5.45, -0.3), Vector3.new(0, 5.45, -1.3)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition navette du nouveau début")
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
print(`[MET] navette du nouveau début : {done} modèle(s) finis`)
