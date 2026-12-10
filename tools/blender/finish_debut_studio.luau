--!strict
-- finish_debut_studio.luau : GÉNÉRÉ par tools/blender/model_debut_premium.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- debut premium (gare du teleski, guichet niveau 1, panneau d'accueil v1)
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Lift_StationBottom_A_Look1", folder = "Lift", x = 12.06, y = 8.27, z = 12, parts = 9 }
--   FinishImport { name = "MET_Lift_StationTop_A_Look1", folder = "Lift", x = 9, y = 8.26, z = 9, parts = 6 }
--   FinishImport { name = "MET_Building_Counter_L1", folder = "Buildings", x = 8.5, y = 9.25, z = 9.4, parts = 10 }
--   FinishImport { name = "MET_Building_Counter_Mat_L1", folder = "Buildings", x = 4, y = 0.2, z = 3, parts = 2 }
--   FinishImport { name = "MET_Sign_Welcome_A_Look1", folder = "Signage", x = 8.9, y = 8.58, z = 1.4, parts = 6 }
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
	BlockIron = { color = "2A2D33", material = Enum.Material.SmoothPlastic },
	Pane = { color = "CFE3F0", material = Enum.Material.Glass },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Lift_StationBottom_A_Look1 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 0.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.000, 0.800, 12.000) },
			{ name = "Mast", cf = CFrame.new(0, 4.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 6.700, 1.800) },
			{ name = "Shelter", cf = CFrame.new(3.75, 3.6, 3.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 5.600, 4.300) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 8, 0),
			CableUp = CFrame.new(-2.5, 8, 0),
			CableDown = CFrame.new(2.5, 8, 0),
			Boarding = CFrame.lookAt(Vector3.new(-2.5, 0.8, 2), Vector3.new(-2.5, 0.8, 1)),
			Operator = CFrame.lookAt(Vector3.new(3.75, 0.8, 3.6), Vector3.new(2.75, 0.8, 3.6)),
			WindowGlow = CFrame.lookAt(Vector3.new(3.75, 3.9, 5.9), Vector3.new(3.75, 3.9, 6.9)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
		},
	},
	MET_Lift_StationTop_A_Look1 = {
		colliders = {
			{ name = "Deck", cf = CFrame.new(0, 0.4, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.000, 0.800, 9.000) },
			{ name = "Mast", cf = CFrame.new(0, 4.15, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 6.700, 1.000) },
			{ name = "Frame", cf = CFrame.new(0, 3.95, -3.55, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.700, 6.300, 0.500) },
		},
		markers = {
			Bullwheel = CFrame.new(0, 8, 0),
			CableUp = CFrame.new(-2.5, 8, 0),
			CableDown = CFrame.new(2.5, 8, 0),
			Unload = CFrame.lookAt(Vector3.new(-2.5, 0.8, 2.5), Vector3.new(-2.5, 0.8, 3.5)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Building_Counter_L1 = {
		colliders = {
			{ name = "Desk", cf = CFrame.new(0, 1.425, -0.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.500, 2.850, 1.500) },
			{ name = "SideL", cf = CFrame.new(-4.1, 3.8, 1.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 7.600, 5.500) },
			{ name = "SideR", cf = CFrame.new(4.1, 3.8, 1.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 7.600, 5.500) },
		},
		markers = {
			Staff = CFrame.lookAt(Vector3.new(0, 0.2, 2.375), Vector3.new(0, 0.2, 1.375)),
			TicketSlot = CFrame.lookAt(Vector3.new(0, 3.2, -1.3), Vector3.new(0, 3.2, -2.3)),
			Sign = CFrame.lookAt(Vector3.new(0, 7.025, -1.4), Vector3.new(0, 7.025, -2.4)),
			Calendar = CFrame.lookAt(Vector3.new(4.28, 4, 0), Vector3.new(5.28, 4, 0)),
			Lamp = CFrame.new(-3.95, 5.6, -1.9),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Pane = 0.45 },
		attrs = {
		},
	},
	MET_Building_Counter_Mat_L1 = {
		colliders = {
		},
		markers = {
			Stand = CFrame.lookAt(Vector3.new(0, 0.2, 0), Vector3.new(0, 0.2, -1)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Sign_Welcome_A_Look1 = {
		colliders = {
			{ name = "PostL", cf = CFrame.new(-3.85, 4.15, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 8.300, 1.000) },
			{ name = "PostR", cf = CFrame.new(3.85, 4.15, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 8.300, 1.000) },
			{ name = "Board", cf = CFrame.new(0, 5.4, 0.05, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(6.800, 3.000, 0.300) },
		},
		markers = {
			Sign = CFrame.lookAt(Vector3.new(0, 5.4, -0.1), Vector3.new(0, 5.4, -1.1)),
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition debut premium (gare du teleski, guichet niveau 1, panneau d'accueil v1)")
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
print(`[MET] debut premium (gare du teleski, guichet niveau 1, panneau d'accueil v1) : {done} modèle(s) finis`)
