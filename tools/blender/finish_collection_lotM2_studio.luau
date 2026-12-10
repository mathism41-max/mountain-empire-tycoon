--!strict
-- finish_collection_lotM2_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lotM2.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v7, lot M2
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_LauncherMythKit", folder = "Collection", x = 1.53, y = 1.88, z = 4.12, parts = 6 }
--   FinishImport { name = "MET_Collection_GadgetCompass", folder = "Collection", x = 1.18, y = 1.28, z = 1.93, parts = 5 }
--   FinishImport { name = "MET_Collection_SnowmobileAurora", folder = "Collection", x = 4.52, y = 4.54, z = 12.2, parts = 4 }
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
	Ember = { color = "E8343F", material = Enum.Material.Neon },
	Fire = { color = "FF8A3A", material = Enum.Material.Neon },
	LacquerRed = { color = "A3161F", material = Enum.Material.SmoothPlastic },
	Obsidian = { color = "1A1617", material = Enum.Material.SmoothPlastic },
	Pearl = { color = "F4EEDD", material = Enum.Material.SmoothPlastic },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	GoldDark = { color = "B8862B", material = Enum.Material.Metal },
	Crystal = { color = "BFE9FF", material = Enum.Material.Ice },
	Aurora = { color = "59E8B5", material = Enum.Material.Neon },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_LauncherMythKit = {
		colliders = {
		},
		markers = {
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.25 },
		attrs = {
			CollectionKit = true,
		},
	},
	MET_Collection_GadgetCompass = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0, 0.018, -0.0728), Vector3.new(0, 0.018, -1.0728)),
			NeedlePivot = CFrame.lookAt(Vector3.new(0, 0.34, -0.0728), Vector3.new(0, 0.34, -1.0728)),
		},
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(0, 0.568, -0.1728),
				Ember_2 = CFrame.new(0, 0.8191, 0.6737),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			HoldAttach = "RightGripAttachment",
			CollectionId = "GadgetCompass",
			Rarity = "Mythic",
			SlotType = "Instant",
		},
	},
	MET_Collection_SnowmobileAurora = {
		colliders = {
		},
		markers = {
		},
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 1.33, -5.05),
			},
			Dust = {
				Dust_L = CFrame.new(-2.2, 2.8, -1),
				Dust_R = CFrame.new(2.2, 2.8, -1),
			},
			Trails = {
				Trail_L = CFrame.new(-0.6, 0.6, 5.9),
				Trail_R = CFrame.new(0.6, 0.6, 5.9),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = { Crystal = 0.25 },
		attrs = {
			OverlayOf = "MET_Vehicle_Snowmobile",
			CollectionId = "SnowmobileAurora",
			Rarity = "Divine",
			SlotType = "Ride",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v7, lot M2")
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
-- Lot M2 : LauncherEmber et LauncherAurora. Chaque variante = clone de MET_Collection_LauncherKit (lot 3, mêmes
-- MeshId : aucun nouvel envoi du corps) sans le groupe `Noel` ni `_Anchor`, clés recolorées (pièces renommées),
-- + le groupe d'ornements de la variante, recopié depuis MET_Collection_LauncherMythKit (mêmes MeshId) au même
-- pivot ; repères sur des Parts séparées ; attributs. Le lot 3 doit être importé et fini AVANT (même dossier).
-- Ne remplace jamais un modèle existant.
type MythKey = { key: string, color: string, material: Enum.Material, transp: number? }
type MythVariant = { name: string, group: string, keys: { [string]: MythKey }, attrs: { [string]: any },
	hosts: { [string]: { [string]: CFrame } } }
local MYTH_VARIANTS: { MythVariant } = {
	{
		name = "MET_Collection_LauncherEmber",
		group = "Ember",
		keys = {
			Pine = { key = "Obsidian", color = "1A1617", material = Enum.Material.SmoothPlastic },
			Forged = { key = "Ember", color = "E8343F", material = Enum.Material.Neon },
			GemViolet = { key = "Fire", color = "FF8A3A", material = Enum.Material.Neon },
		},
		attrs = { HoldAttach = "RightGripAttachment", HoldPose = "TwoHands", CollectionId = "LauncherEmber", Rarity = "Mythic", SlotType = "Hold" },
		hosts = {
			Embers = {
				Ember_1 = CFrame.new(0, 1.05, -1.885),
				Ember_2 = CFrame.new(0, 1.7, -0.585),
			},
		},
	},
	{
		name = "MET_Collection_LauncherAurora",
		group = "Aurora",
		keys = {
			Pine = { key = "Pearl", color = "F4EEDD", material = Enum.Material.SmoothPlastic },
			Forged = { key = "Gold", color = "E2B03C", material = Enum.Material.Metal },
			Iron = { key = "GoldDark", color = "B8862B", material = Enum.Material.Metal },
			GemViolet = { key = "Crystal", color = "BFE9FF", material = Enum.Material.Ice, transp = 0.25 },
		},
		attrs = { HoldAttach = "RightGripAttachment", HoldPose = "TwoHands", CollectionId = "LauncherAurora", Rarity = "Divine", SlotType = "Hold" },
		hosts = {
			Glint = {
				Glint = CFrame.new(0, 1.85, 0.415),
				Glint_2 = CFrame.new(0, 1.05, -1.455),
			},
			Dust = {
				Dust_L = CFrame.new(-1, 1.8, 1.165),
				Dust_R = CFrame.new(1, 1.8, 1.165),
			},
		},
	},
}
for _, root in Selection:Get() do
	if not (root:IsA("Model") and root.Name == "MET_Collection_LauncherMythKit") then
		continue
	end
	local orn = root :: Model
	local dest = orn.Parent
	local base = dest and dest:FindFirstChild("MET_Collection_LauncherKit")
	if not (dest and base and base:IsA("Model")) then
		warn("[MET] MET_Collection_LauncherKit (lot 3) introuvable à côté du kit M2 : importer et finir le lot 3 d'abord")
		continue
	end
	local kit = base :: Model
	local basePivot = kit:GetPivot()
	local ornPivot = orn:GetPivot()
	for _, v in MYTH_VARIANTS do
		if dest:FindFirstChild(v.name) then
			warn(`[MET] {v.name} existe déjà : non remplacé`)
			continue
		end
		local m = kit:Clone()
		m.Name = v.name
		for k in m:GetAttributes() do
			m:SetAttribute(k, nil)
		end
		local kept, dropped, added = 0, 0, 0
		for _, d in m:GetDescendants() do
			if not d:IsA("MeshPart") then
				continue
			end
			local part = d :: MeshPart
			local rest = string.sub(part.Name, #kit.Name + 2)
			local key = string.match(rest, "(%a+)$") or ""
			-- corps commun seulement : `_Anchor` et les groupes du lot 3 (`Noel_…`) sont retirés
			if key == "Anchor" or string.find(rest, "_", 1, true) ~= nil then
				part:Destroy()
				dropped += 1
				continue
			end
			local km = v.keys[key]
			if km then
				rest = km.key
				part.Color = Color3.fromHex(km.color)
				part.Material = km.material
				part.Transparency = km.transp or 0
				part.Reflectance = 0
				part.CastShadow = not (km.transp ~= nil or km.material == Enum.Material.Neon)
				local sa = part:FindFirstChildOfClass("SurfaceAppearance")
				if sa then
					sa:Destroy()
				end
			end
			part.Name = v.name .. "_" .. rest
			kept += 1
		end
		m.WorldPivot = basePivot
		-- ornements du groupe de la variante, au même endroit par rapport au pivot
		for _, d in orn:GetDescendants() do
			if not d:IsA("MeshPart") then
				continue
			end
			local rest = string.sub(d.Name, #orn.Name + 2)
			if string.sub(rest, 1, #v.group + 1) ~= v.group .. "_" then
				continue
			end
			local c = d:Clone()
			c.Name = v.name .. "_" .. rest
			c.CFrame = basePivot * ornPivot:ToObjectSpace((d :: MeshPart).CFrame)
			c.Parent = m
			added += 1
		end
		for hostName, marks in v.hosts do
			local host = Instance.new("Part")
			host.Name = hostName
			host.Anchored = true
			host.CanCollide = false
			host.CanQuery = false
			host.CanTouch = false
			host.CastShadow = false
			host.Transparency = 1
			host.Size = Vector3.new(0.2, 0.2, 0.2)
			host.CFrame = basePivot
			for nm, cf in marks do
				local att = Instance.new("Attachment")
				att.Name = nm
				att.CFrame = cf
				att.Parent = host
			end
			host.Parent = m
		end
		for k, val in v.attrs do
			m:SetAttribute(k, val)
		end
		m.Parent = dest
		print(`[MET] {v.name} : {kept} MeshParts du kit du lot 3 gardées, {dropped} retirées, {added} ornements ajoutés`)
	end
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] collection v7, lot M2 : {done} modèle(s) finis`)
