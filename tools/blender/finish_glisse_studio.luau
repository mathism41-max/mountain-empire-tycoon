--!strict
-- finish_glisse_studio.luau : GÉNÉRÉ par tools/blender/model_glisse.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- échelle de la glisse
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Glisse_Luge_A", folder = "Glisse", x = 1.42, y = 1.52, z = 4.5, parts = 5 }
--   FinishImport { name = "MET_Glisse_Snowboard_A", folder = "Glisse", x = 1.22, y = 0.96, z = 5.35, parts = 8 }
--   FinishImport { name = "MET_Glisse_DogSled_A", folder = "Glisse", x = 2.54, y = 3.75, z = 27.07, parts = 10 }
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
	Primary = { color = "C9A574", material = Enum.Material.Wood },
	Secondary = { color = "B3262E", material = Enum.Material.Fabric },
	BoardTop = { color = "7A5234", material = Enum.Material.SmoothPlastic },
	BoardBase = { color = "1E1B1A", material = Enum.Material.SmoothPlastic },
	LeatherDark = { color = "3E2C22", material = Enum.Material.Leather },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	Fur = { color = "6E5A46", material = Enum.Material.Fabric },
	Ember = { color = "E8343F", material = Enum.Material.Neon },
}
-- Images DÉJÀ envoyées, posées en TextureID (couleur blanche pour ne pas teinter l'image)
local TEXIDS: { [string]: string } = {
	BoardTop = "rbxassetid://109238290921235", -- MET_BoardTop_Artisan.png, envoyée le 2026-12-09
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Glisse_Luge_A = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 0.57, 0.065, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.440, 1.140, 3.630) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 1.14, 0.4), Vector3.new(0, 1.14, -0.6)),
			Runner_FL = CFrame.lookAt(Vector3.new(-0.62, 0, -0.95), Vector3.new(-0.62, 0, -1.95)),
			Runner_FR = CFrame.lookAt(Vector3.new(0.62, 0, -0.95), Vector3.new(0.62, 0, -1.95)),
			Runner_BL = CFrame.lookAt(Vector3.new(-0.62, 0, 1.7), Vector3.new(-0.62, 0, 0.7)),
			Runner_BR = CFrame.lookAt(Vector3.new(0.62, 0, 1.7), Vector3.new(0.62, 0, 0.7)),
			Rope = CFrame.lookAt(Vector3.new(0, 0.05, -2.22), Vector3.new(0, 0.05, -3.22)),
			Trail = CFrame.lookAt(Vector3.new(0, 0.05, 1.85), Vector3.new(0, 0.05, 2.85)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			RidePose = "Sit",
			Rarity = "Rare",
			SpeedBonus = 0.05,
		},
	},
	MET_Glisse_Snowboard_A = {
		colliders = {
			{ name = "Board", cf = CFrame.new(0, 0.13, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.040, 0.260, 5.360) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 0.06, 0), Vector3.new(1, 0.06, 0)),
			Foot_Front = CFrame.lookAt(Vector3.new(0, 0.12, -0.93), Vector3.new(1, 0.12, -0.93)),
			Foot_Back = CFrame.lookAt(Vector3.new(0, 0.12, 0.93), Vector3.new(1, 0.12, 0.93)),
			Nose = CFrame.lookAt(Vector3.new(0, 0.12, -2.6), Vector3.new(0, 0.12, -3.6)),
			Trail = CFrame.lookAt(Vector3.new(0, 0.05, 2.4), Vector3.new(0, 0.05, 3.4)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			RidePose = "Board",
			Rarity = "Epic",
			SpeedBonus = 0.10,
		},
	},
	MET_Glisse_DogSled_A = {
		colliders = {
			{ name = "Hull", cf = CFrame.new(0, 0.9, -0.4, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.500, 1.800, 9.900) },
			{ name = "Bow", cf = CFrame.new(0, 2.75, 3.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.100, 1.900, 0.500) },
		},
		markers = {
			Seat = CFrame.lookAt(Vector3.new(0, 0.36, 3.55), Vector3.new(0, 0.36, 2.55)),
			Passenger = CFrame.lookAt(Vector3.new(0, 1.18, 1.3), Vector3.new(0, 1.18, 0.3)),
			Runner_FL = CFrame.lookAt(Vector3.new(-1.1, 0, -3), Vector3.new(-1.1, 0, -4)),
			Runner_FR = CFrame.lookAt(Vector3.new(1.1, 0, -3), Vector3.new(1.1, 0, -4)),
			Runner_BL = CFrame.lookAt(Vector3.new(-1.1, 0, 4.2), Vector3.new(-1.1, 0, 3.2)),
			Runner_BR = CFrame.lookAt(Vector3.new(1.1, 0, 4.2), Vector3.new(1.1, 0, 3.2)),
			Bridle = CFrame.lookAt(Vector3.new(0, 1.05, -5.6), Vector3.new(0, 1.05, -6.6)),
			Dog_WL = CFrame.lookAt(Vector3.new(-0.85, 0, -8.3), Vector3.new(-0.85, 0, -9.3)),
			Tug_WL = CFrame.lookAt(Vector3.new(-0.85, 1.84, -7.85), Vector3.new(-0.85, 1.84, -6.85)),
			Dog_WR = CFrame.lookAt(Vector3.new(0.85, 0, -8.3), Vector3.new(0.85, 0, -9.3)),
			Tug_WR = CFrame.lookAt(Vector3.new(0.85, 1.84, -7.85), Vector3.new(0.85, 1.84, -6.85)),
			Dog_LL = CFrame.lookAt(Vector3.new(-0.85, 0, -12.6), Vector3.new(-0.85, 0, -13.6)),
			Tug_LL = CFrame.lookAt(Vector3.new(-0.85, 1.84, -12.15), Vector3.new(-0.85, 1.84, -11.15)),
			Dog_LR = CFrame.lookAt(Vector3.new(0.85, 0, -12.6), Vector3.new(0.85, 0, -13.6)),
			Tug_LR = CFrame.lookAt(Vector3.new(0.85, 1.84, -12.15), Vector3.new(0.85, 1.84, -11.15)),
		},
		hosts = {
			Embers = {
				Embers_L = CFrame.lookAt(Vector3.new(-1.1, 0.25, 4.5), Vector3.new(-1.1, 0.25, 5.5)),
				Embers_R = CFrame.lookAt(Vector3.new(1.1, 0.25, 4.5), Vector3.new(1.1, 0.25, 5.5)),
				Embers_Lantern = CFrame.new(0, 2.6, 3.05),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			RidePose = "Stand",
			Rarity = "Mythic",
			SpeedBonus = 0.20,
			DogModel = "MET_Animal_SledDog_Run",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition échelle de la glisse")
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
			local tex = TEXIDS[key]
			if tex then
				part.TextureID = tex
				part.Color = Color3.new(1, 1, 1)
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
print(`[MET] échelle de la glisse : {done} modèle(s) finis`)
