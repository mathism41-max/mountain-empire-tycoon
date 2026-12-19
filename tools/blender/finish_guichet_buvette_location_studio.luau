--!strict
-- finish_guichet_buvette_location_studio.luau : GÉNÉRÉ par tools/blender/model_guichet_buvette_location.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- guichet et buvette, style de la location, version 2 texturée
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Building_Counter_L1", folder = "Buildings", x = 9.78, y = 10.34, z = 9.4, parts = 9 }
--   FinishImport { name = "MET_Place_Buvette_A", folder = "Place", x = 25.39, y = 14.63, z = 16.79, parts = 12 }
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
	BlockSand = { color = "C4A06E", material = Enum.Material.SmoothPlastic },
	Primary = { color = "5A3B26", material = Enum.Material.SmoothPlastic },
	Secondary = { color = "A27A52", material = Enum.Material.SmoothPlastic },
}

-- Textures de ce lot, par fin de nom : image, teinte (SurfaceAppearance.Color, multiplie l'image), couleur et matière de repli
type Surf = { maps: string, tint: string, color: string, material: Enum.Material }
local SURF: { [string]: Surf } = {
	BlockDark = { maps = "WoodDark", tint = "FFFFFF", color = "6B4528", material = Enum.Material.WoodPlanks },
	BlockTimber = { maps = "WoodLight", tint = "8E7C72", color = "4A3020", material = Enum.Material.Wood },
	Sign_BlockLight = { maps = "WoodLight", tint = "A68C78", color = "5A3B26", material = Enum.Material.Wood },
	Sign_WoodLight = { maps = "WoodLight", tint = "A68C78", color = "5A3B26", material = Enum.Material.Wood },
	Stone = { maps = "Stone", tint = "FFFFFF", color = "8C8C88", material = Enum.Material.Cobblestone },
	Timber = { maps = "WoodLight", tint = "8E7C72", color = "4A3020", material = Enum.Material.Wood },
	WoodDark = { maps = "WoodDark", tint = "FFFFFF", color = "6B4528", material = Enum.Material.WoodPlanks },
	WoodLight = { maps = "WoodLight", tint = "FFFFFF", color = "8A5A34", material = Enum.Material.Wood },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Building_Counter_L1 = {
		colliders = {
			{ name = "Desk", cf = CFrame.new(0, 1.425, -0.85, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(8.500, 2.850, 1.500) },
			{ name = "SideL", cf = CFrame.new(-4.1, 3.8, 1.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 7.600, 5.500) },
			{ name = "SideR", cf = CFrame.new(4.1, 3.8, 1.45, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.300, 7.600, 5.500) },
		},
		markers = {
			Staff = CFrame.lookAt(Vector3.new(0, 0.2, 2.375), Vector3.new(0, 0.2, 1.375)),
			TicketSlot = CFrame.lookAt(Vector3.new(0, 3.2, -1.3), Vector3.new(0, 3.2, -2.3)),
			Sign = CFrame.lookAt(Vector3.new(0, 7.86, -1.55), Vector3.new(0, 7.86, -2.55)),
			Calendar = CFrame.lookAt(Vector3.new(4.28, 4, 0), Vector3.new(5.28, 4, 0)),
			Lamp = CFrame.new(-3.95, 5.51, -2.02),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
		},
	},
	MET_Place_Buvette_A = {
		colliders = {
			{ name = "Stool_1", cf = CFrame.new(-4.2, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Stool_2", cf = CFrame.new(-1.4, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Stool_3", cf = CFrame.new(1.4, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Stool_4", cf = CFrame.new(4.2, 1.4, -6.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.300, 2.800, 1.300) },
			{ name = "Barrel_4", cf = CFrame.new(-8.6, 1.55, -4.1, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(2.000, 3.100, 2.000) },
			{ name = "Barrel_5", cf = CFrame.new(-8.8, 1.35, -1.5, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.800, 2.700, 1.800) },
			{ name = "Deck", cf = CFrame.new(0, 0.25, 0.6, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.400, 0.500, 8.800) },
			{ name = "Back", cf = CFrame.new(0, 5, 3.9, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(14.200, 10.000, 2.400) },
			{ name = "SideR", cf = CFrame.new(6.6, 5, 0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.000, 10.000, 8.500) },
			{ name = "SideL", cf = CFrame.new(-6.8, 2, 0.25, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.400, 4.000, 8.500) },
			{ name = "Counter", cf = CFrame.new(0, 1.975, -4.15, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(12.600, 3.950, 1.700) },
			{ name = "Shed", cf = CFrame.new(9.05, 4, 2, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.300, 8.000, 5.400) },
		},
		markers = {
			Steam = CFrame.new(3.6, 5.9, 3.5),
			Sign = CFrame.lookAt(Vector3.new(0, 9.95, -4.12), Vector3.new(0, 9.95, -5.12)),
			Lights_1 = CFrame.new(-6.6, 6.21, -4.62),
			Lights_2 = CFrame.new(6.6, 6.21, -4.62),
			Smoke_1 = CFrame.new(4.6, 14.984, 3.6),
			Vendor = CFrame.lookAt(Vector3.new(0, 0.5, -1.9), Vector3.new(0, 0.5, -2.9)),
			Order_1 = CFrame.lookAt(Vector3.new(-4.2, 2.75, -6.1), Vector3.new(-4.2, 2.75, -5.1)),
			Order_2 = CFrame.lookAt(Vector3.new(-1.4, 2.75, -6.1), Vector3.new(-1.4, 2.75, -5.1)),
			Order_3 = CFrame.lookAt(Vector3.new(1.4, 2.75, -6.1), Vector3.new(1.4, 2.75, -5.1)),
			Order_4 = CFrame.lookAt(Vector3.new(4.2, 2.75, -6.1), Vector3.new(4.2, 2.75, -5.1)),
			Garland = CFrame.new(0, 12.4093, -5.08),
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

local recording = ChangeHistoryService:TryBeginRecording("MET : finition guichet et buvette, style de la location, version 2 texturée")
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
			local surf: Surf? = SURF[string.match(part.Name, "_(%a+_%a+)$") or ""] or SURF[key]
			local extra = surf or EXTRA[key]
			if extra then
				part.Color = Color3.fromHex(extra.color)
				part.Material = extra.material
			end
			local tr = spec.transp[key]
			if tr then
				part.Transparency = tr
				part.CastShadow = false
			end
			local ids = MAPS[if surf then surf.maps else key]
			if ids and not part:FindFirstChildOfClass("SurfaceAppearance") then
				local ok, err = pcall(function()
					local sa = Instance.new("SurfaceAppearance")
					sa.ColorMap = ids[1]
					sa.NormalMap = ids[2]
					sa.RoughnessMap = ids[3]
					sa.Parent = part
					if surf then
						(sa :: any).Color = Color3.fromHex(surf.tint)
					end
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
print(`[MET] guichet et buvette, style de la location, version 2 texturée : {done} modèle(s) finis`)
