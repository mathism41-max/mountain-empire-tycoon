--!strict
-- finish_kit_story_studio.luau : GÉNÉRÉ par tools/blender/model_kit_story.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- objets de l'histoire (lot J)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Story_Envelope", folder = "Story", x = 1.5, y = 0.13, z = 1, parts = 3 }
--   FinishImport { name = "MET_Story_Letter", folder = "Story", x = 1.3, y = 0.08, z = 1.75, parts = 3 }
--   FinishImport { name = "MET_Story_Journal", folder = "Story", x = 1.59, y = 0.5, z = 2.27, parts = 5 }
--   FinishImport { name = "MET_Story_Map", folder = "Story", x = 2.39, y = 0.08, z = 1.96, parts = 3 }
--   FinishImport { name = "MET_Story_Photo", folder = "Story", x = 1.5, y = 0.1, z = 1.05, parts = 3 }
--   FinishImport { name = "MET_Story_LanternBrass", folder = "Story", x = 0.72, y = 1.47, z = 0.72, parts = 4 }
--   FinishImport { name = "MET_Story_OldCabin_1", folder = "Story", x = 8.63, y = 13.55, z = 10.96, parts = 8 }
--   FinishImport { name = "MET_Story_Pulley_Bent", folder = "Story", x = 4.9, y = 4.86, z = 2.57, parts = 4 }
--   FinishImport { name = "MET_Story_Motor_Rusty", folder = "Story", x = 5.41, y = 2.25, z = 3.8, parts = 6 }
--   FinishImport { name = "MET_Story_GlowBeacon", folder = "Story", x = 4.18, y = 6.38, z = 3.8, parts = 6 }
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
	PaperOld = { color = "E3D3B0", material = Enum.Material.SmoothPlastic },
	Wax = { color = "9E1E22", material = Enum.Material.SmoothPlastic },
	LetterPaper = { color = "E8DCC0", material = Enum.Material.SmoothPlastic },
	MapPaper = { color = "E0CFA6", material = Enum.Material.SmoothPlastic },
	PhotoPrint = { color = "D9CCB0", material = Enum.Material.SmoothPlastic },
	LeatherTan = { color = "7A4A2A", material = Enum.Material.Leather },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	LampGlass = { color = "F6E7C2", material = Enum.Material.Glass },
	PaintGreen = { color = "3C6B4E", material = Enum.Material.SmoothPlastic },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Story_Envelope = {
		colliders = {
		},
		markers = {
			Seal = CFrame.lookAt(Vector3.new(0, 0.121, 0.1), Vector3.new(0, 1.121, 0.1)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Story_Letter = {
		colliders = {
		},
		markers = {
			Text = CFrame.lookAt(Vector3.new(0, 0.05, 0), Vector3.new(0, 1.05, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Story_Journal = {
		colliders = {
		},
		markers = {
			Cover = CFrame.lookAt(Vector3.new(0, 0.5, 0), Vector3.new(0, 1.5, 0)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Story_Map = {
		colliders = {
		},
		markers = {
			Snowflake = CFrame.lookAt(Vector3.new(0.648, 0.06, -0.666), Vector3.new(0.648, 1.06, -0.666)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Story_Photo = {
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
	MET_Story_LanternBrass = {
		colliders = {
		},
		markers = {
			Light = CFrame.new(0, 0.5, 0),
			Handle = CFrame.new(0, 1.45, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { LampGlass = 0.45 },
		attrs = {
		},
	},
	MET_Story_OldCabin_1 = {
		colliders = {
			{ name = "Body_1", cf = CFrame.new(0, 0.275, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.400, 0.550, 10.800) },
			{ name = "Body_2", cf = CFrame.new(0, 6.86, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.400, 1.120, 10.800) },
		},
		markers = {
			TrackCable = CFrame.lookAt(Vector3.new(0, 12.45, 0), Vector3.new(0, 12.45, -1)),
			HaulCable = CFrame.lookAt(Vector3.new(0, 12.1, 0), Vector3.new(0, 12.1, -1)),
			Door = CFrame.lookAt(Vector3.new(4.8, 0.55, 0), Vector3.new(5.8, 0.55, 0)),
			Seat_L = CFrame.new(-3.4, 1.95, 0),
			Seat_R = CFrame.new(3.4, 1.95, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = { GlassDark = 0.4 },
		attrs = {
		},
	},
	MET_Story_Pulley_Bent = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 2.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.000, 4.800, 1.000) },
		},
		markers = {
			Fix = CFrame.lookAt(Vector3.new(0, 2.3, 0.4), Vector3.new(0, 2.3, 1.4)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Story_Motor_Rusty = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 1.05, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.200, 2.100, 1.900) },
		},
		markers = {
			Fix = CFrame.lookAt(Vector3.new(0, 1.2, 1), Vector3.new(0, 1.2, 2)),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Story_GlowBeacon = {
		colliders = {
			{ name = "Body", cf = CFrame.new(0, 0.8, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.600, 1.600, 2.200) },
		},
		markers = {
			Light = CFrame.new(0, 5.55, 0),
			Halo = CFrame.new(0, 5.55, 0),
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition objets de l'histoire (lot J)")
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
print(`[MET] objets de l'histoire (lot J) : {done} modèle(s) finis`)
