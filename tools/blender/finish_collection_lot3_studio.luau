--!strict
-- finish_collection_lot3_studio.luau : GÉNÉRÉ par tools/blender/model_collection_lot3.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- collection v6, lot 3
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Collection_LauncherKit", folder = "Collection", x = 0.85, y = 1.69, z = 3.27, parts = 8 }
--   FinishImport { name = "MET_Collection_PackKit", folder = "Collection", x = 2.2, y = 2.43, z = 2.43, parts = 10 }
--   FinishImport { name = "MET_Collection_MittensKit", folder = "Collection", x = 4.69, y = 1.44, z = 1.76, parts = 7 }
--   FinishImport { name = "MET_Collection_PinKit", folder = "Collection", x = 0.5, y = 0.51, z = 0.11, parts = 11 }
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
	Pine = { color = "C99A5B", material = Enum.Material.Wood },
	Forged = { color = "2A2D33", material = Enum.Material.Metal },
	GemViolet = { color = "9650C8", material = Enum.Material.Neon },
	Gold = { color = "E2B03C", material = Enum.Material.Metal },
	GoldDark = { color = "B8862B", material = Enum.Material.Metal },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	GoldLight = { color = "FFD27A", material = Enum.Material.Neon },
	NightIron = { color = "16161C", material = Enum.Material.Foil },
	Iris = { color = "4B2A7A", material = Enum.Material.Neon },
	Crystal = { color = "BFE9FF", material = Enum.Material.Ice },
	Holly = { color = "1F5A32", material = Enum.Material.SmoothPlastic },
	Canvas = { color = "8C7B57", material = Enum.Material.Fabric },
	LeatherDark = { color = "3E2C22", material = Enum.Material.Leather },
	WoolRed = { color = "B3262E", material = Enum.Material.Fabric },
	LeatherTan = { color = "8A5A36", material = Enum.Material.Leather },
	Fur = { color = "D8CBB0", material = Enum.Material.Fabric },
	Pewter = { color = "8F8B82", material = Enum.Material.Metal },
	EnamelNight = { color = "1B2A4E", material = Enum.Material.SmoothPlastic },
	EnamelSky = { color = "7FB2DA", material = Enum.Material.SmoothPlastic },
	EnamelFir = { color = "2F5A3E", material = Enum.Material.SmoothPlastic },
	Hide = { color = "7A5232", material = Enum.Material.SmoothPlastic },
	InkDark = { color = "2A2420", material = Enum.Material.SmoothPlastic },
}

-- Reflectance (Limited, Art Bible §47.3 : fer noirci irisé ; à vérifier en qualité basse)
local REFLECT: { [string]: number } = {
	NightIron = 0.25,
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Collection_LauncherKit = {
		colliders = {
		},
		markers = {
			Grip = CFrame.lookAt(Vector3.new(0.0119, 0.4, 0.37), Vector3.new(0.0119, 0.4, -0.63)),
			SupportGrip = CFrame.lookAt(Vector3.new(0.0119, 0.48, -0.81), Vector3.new(0.0119, 0.48, -1.81)),
			Muzzle = CFrame.lookAt(Vector3.new(0.0119, 1.05, -1.675), Vector3.new(0.0119, 1.05, -2.675)),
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
	MET_Collection_PackKit = {
		colliders = {
		},
		markers = {
			BodyBackAttachment = CFrame.lookAt(Vector3.new(0.0614, 1.1, -0.115), Vector3.new(0.0614, 1.1, -1.115)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionKit = true,
		},
	},
	MET_Collection_MittensKit = {
		colliders = {
		},
		markers = {
			RightGripAttachment = CFrame.new(1.5, 0.45, 0) * CFrame.Angles(math.rad(-90), 0, 0),
			LeftGripAttachment = CFrame.new(-1.5, 0.45, 0) * CFrame.Angles(math.rad(-90), 0, 0),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionKit = true,
		},
	},
	MET_Collection_PinKit = {
		colliders = {
		},
		markers = {
			BodyFrontAttachment = CFrame.lookAt(Vector3.new(0.5, -0.09, 0.054), Vector3.new(0.5, -0.09, -0.946)),
			PinBack = CFrame.lookAt(Vector3.new(0, 0.26, 0.054), Vector3.new(0, 0.26, -0.946)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			CollectionKit = true,
		},
	},
}

-- Objets de la collection tirés des kits (lot 3) : clone du kit fini, groupes des autres variantes et `_Anchor`
-- retirés, clés recolorées (pièces renommées), repères en plus (`Glint` sur une Part séparée), attributs.
-- Les clones gardent les MeshId du kit (un seul envoi Open Cloud par kit). Ne remplace jamais un modèle existant.
type KeyMap = { key: string, color: string, material: Enum.Material, transp: number?, refl: number? }
type Variant = { name: string, drop: { string }, keys: { [string]: KeyMap }, attrs: { [string]: any },
	hosts: { [string]: { [string]: CFrame } } }
local VARIANTS: { [string]: { Variant } } = {
	MET_Collection_LauncherKit = {
		{
			name = "MET_Collection_LauncherPine",
			drop = { "Noel" },
			-- Épique = violet (planche 182g, choix du créateur du 2026-12-09) : corps violet, pierre plus claire.
			keys = {
				Pine = { key = "Violet", color = "7B3FB0", material = Enum.Material.SmoothPlastic },
				GemViolet = { key = "VioletLight", color = "D2A8FF", material = Enum.Material.Neon },
			},
			attrs = { HoldAttach = "RightGripAttachment", HoldPose = "TwoHands", CollectionId = "LauncherPine", Rarity = "Epic", SlotType = "Hold" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_LauncherGold",
			drop = { "Noel" },
			keys = {
				Pine = { key = "Gold", color = "E2B03C", material = Enum.Material.Metal },
				Forged = { key = "Brass", color = "B08D57", material = Enum.Material.Metal },
				Iron = { key = "GoldDark", color = "B8862B", material = Enum.Material.Metal },
				GemViolet = { key = "GoldLight", color = "FFD27A", material = Enum.Material.Neon },
			},
			attrs = { HoldAttach = "RightGripAttachment", HoldPose = "TwoHands", CollectionId = "LauncherGold", Rarity = "Legendary", SlotType = "Hold" },
			hosts = {
				Glint = {
					Glint = CFrame.new(0.0119, 1.5, 0.265),
				},
			},
		},
		{
			name = "MET_Collection_LtdNoelLauncher",
			drop = {  },
			keys = {
				Pine = { key = "NightIron", color = "16161C", material = Enum.Material.Foil, refl = 0.25 },
				Forged = { key = "Iris", color = "4B2A7A", material = Enum.Material.Neon },
				GemViolet = { key = "Crystal", color = "BFE9FF", material = Enum.Material.Ice, transp = 0.25 },
			},
			attrs = { HoldAttach = "RightGripAttachment", HoldPose = "TwoHands", CollectionId = "LtdNoelLauncher", Rarity = "Limited", SlotType = "Hold" },
			hosts = {
				Glint = {
					Glint = CFrame.new(0.0119, 1.52, -0.955),
				},
			},
		},
	},
	MET_Collection_PackKit = {
		{
			name = "MET_Collection_PackGuide",
			drop = { "Snowshoes", "IceAxe" },
			keys = {
			},
			attrs = { BodyAttach = "BodyBackAttachment", CollectionId = "PackGuide", Rarity = "Epic", SlotType = "Back" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_PackSnowshoe",
			drop = { "Rope", "IceAxe" },
			keys = {
			},
			attrs = { BodyAttach = "BodyBackAttachment", CollectionId = "PackSnowshoe", Rarity = "Epic", SlotType = "Back" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_PackIceAxe",
			drop = { "Rope", "Snowshoes" },
			keys = {
			},
			attrs = { BodyAttach = "BodyBackAttachment", CollectionId = "PackIceAxe", Rarity = "Epic", SlotType = "Back" },
			hosts = {
			},
		},
	},
	MET_Collection_MittensKit = {
		{
			name = "MET_Collection_MittensKnit",
			drop = { "LeftFur", "RightFur" },
			keys = {
			},
			attrs = { BodyAttach = "LeftGripAttachment,RightGripAttachment", CollectionId = "MittensKnit", Rarity = "Rare", SlotType = "Hands" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_MittensLeather",
			drop = { "LeftKnit", "RightKnit" },
			keys = {
				WoolRed = { key = "LeatherTan", color = "8A5A36", material = Enum.Material.Leather },
			},
			attrs = { BodyAttach = "LeftGripAttachment,RightGripAttachment", CollectionId = "MittensLeather", Rarity = "Rare", SlotType = "Hands" },
			hosts = {
			},
		},
	},
	MET_Collection_PinKit = {
		{
			name = "MET_Collection_PinFlake",
			drop = { "Chamois", "Chairlift", "Edelweiss" },
			keys = {
			},
			attrs = { BodyAttach = "BodyFrontAttachment", CollectionId = "PinFlake", Rarity = "Common", SlotType = "Badge" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_PinChamois",
			drop = { "Flake", "Chairlift", "Edelweiss" },
			keys = {
				EnamelNight = { key = "Cream", color = "E6DCC3", material = Enum.Material.SmoothPlastic },
			},
			attrs = { BodyAttach = "BodyFrontAttachment", CollectionId = "PinChamois", Rarity = "Common", SlotType = "Badge" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_PinChairlift",
			drop = { "Flake", "Chamois", "Edelweiss" },
			keys = {
				EnamelNight = { key = "EnamelSky", color = "7FB2DA", material = Enum.Material.SmoothPlastic },
			},
			attrs = { BodyAttach = "BodyFrontAttachment", CollectionId = "PinChairlift", Rarity = "Common", SlotType = "Badge" },
			hosts = {
			},
		},
		{
			name = "MET_Collection_PinEdelweiss",
			drop = { "Flake", "Chamois", "Chairlift" },
			keys = {
				EnamelNight = { key = "EnamelFir", color = "2F5A3E", material = Enum.Material.SmoothPlastic },
			},
			attrs = { BodyAttach = "BodyFrontAttachment", CollectionId = "PinEdelweiss", Rarity = "Common", SlotType = "Badge" },
			hosts = {
			},
		},
	},
}

local function makeVariants(kit: Model): number
	local list = VARIANTS[kit.Name]
	if not list then
		return 0
	end
	local dest = kit.Parent
	local pivot = kit:GetPivot()
	local made = 0
	for _, v in list do
		if dest and dest:FindFirstChild(v.name) then
			warn(`[MET] {v.name} existe déjà : non remplacé`)
			continue
		end
		local m = kit:Clone()
		m.Name = v.name
		for k in m:GetAttributes() do
			m:SetAttribute(k, nil)
		end
		local kept, dropped = 0, 0
		for _, d in m:GetDescendants() do
			if not d:IsA("MeshPart") then
				continue
			end
			local part = d :: MeshPart
			local rest = string.sub(part.Name, #kit.Name + 2)
			local key = string.match(rest, "(%a+)$") or ""
			local drop = key == "Anchor"
			for _, g in v.drop do
				if string.sub(rest, 1, #g + 1) == g .. "_" then
					drop = true
				end
			end
			if drop then
				part:Destroy()
				dropped += 1
				continue
			end
			local km = v.keys[key]
			if km then
				rest = string.sub(rest, 1, #rest - #key) .. km.key
				part.Color = Color3.fromHex(km.color)
				part.Material = km.material
				part.Transparency = km.transp or 0
				part.Reflectance = km.refl or 0
				part.CastShadow = not (km.transp ~= nil or km.material == Enum.Material.Neon)
				local sa = part:FindFirstChildOfClass("SurfaceAppearance")
				if sa then
					sa:Destroy()
				end
			end
			part.Name = v.name .. "_" .. rest
			kept += 1
		end
		m.WorldPivot = pivot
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
			host.CFrame = pivot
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
		made += 1
		print(`[MET] {v.name} : {kept} MeshParts gardées, {dropped} retirées (kit {kit.Name})`)
	end
	return made
end

local recording = ChangeHistoryService:TryBeginRecording("MET : finition collection v6, lot 3")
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
			local refl = REFLECT[key]
			if refl then
				part.Reflectance = refl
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
	local nVariants = makeVariants(model)
	print(`[MET] {model.Name} : {nVariants} objet(s) de la collection créé(s)`)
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
print(`[MET] collection v6, lot 3 : {done} modèle(s) finis`)
