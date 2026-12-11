--!strict
-- finish_heritage_steve_studio.luau : GÉNÉRÉ par tools/blender/model_heritage_steve.py (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Héritage de Steve : cabine-œuf et carres d'aurore des skis Divins
-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :
--   FinishImport { name = "MET_Heritage_EggCabin", folder = "Heritage", x = 9.26, y = 14.61, z = 10.8, parts = 14 }
--   FinishImport { name = "MET_Skis_Steve_Aurora", folder = "Skis", x = 1.3, y = 0.64, z = 5.22, parts = 2, groundOffset = -0.05 }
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
	SkiWood = { color = "C48A48", material = Enum.Material.Wood },
	SkiTop = { color = "D29A55", material = Enum.Material.SmoothPlastic },
	SkiSole = { color = "3B2A1E", material = Enum.Material.Wood },
	SkiEngrave = { color = "D8B07A", material = Enum.Material.Wood },
	Brass = { color = "B08D57", material = Enum.Material.Metal },
	CabinRed = { color = "B8262E", material = Enum.Material.SmoothPlastic },
	PhotoPrint = { color = "D9CCB0", material = Enum.Material.SmoothPlastic },
	Aurora = { color = "F0C85A", material = Enum.Material.Neon },
	Ember = { color = "E8343F", material = Enum.Material.Neon },
	DogCoat = { color = "7E3B27", material = Enum.Material.Fabric },
	DogLight = { color = "F1E6D6", material = Enum.Material.Fabric },
	DogNose = { color = "1E1B1A", material = Enum.Material.SmoothPlastic },
	Fabric = { color = "5E1A1E", material = Enum.Material.Leather },
}

type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }
type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },
	hidden: { string }, sleepGlass: boolean,
	attrs: { [string]: any }, transp: { [string]: number } }
local SPECS: { [string]: Spec } = {
	MET_Heritage_EggCabin = {
		colliders = {
			{ name = "Plinth", cf = CFrame.new(0, 0.6, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(9.200, 1.200, 8.400) },
			{ name = "Step", cf = CFrame.new(0, 0.3, -4.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.200, 0.600, 1.200) },
			{ name = "Floor", cf = CFrame.new(0, 1.498, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.000, 0.596, 4.800) },
			{ name = "WallL", cf = CFrame.new(-2.825, 4.682, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.550, 5.772, 5.200) },
			{ name = "WallR", cf = CFrame.new(2.825, 4.682, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.550, 5.772, 5.200) },
			{ name = "WallBack", cf = CFrame.new(0, 4.682, 3.025, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(5.200, 5.772, 0.550) },
			{ name = "WallFrontL", cf = CFrame.new(-1.925, 4.682, -2.975, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.350, 5.772, 0.650) },
			{ name = "WallFrontR", cf = CFrame.new(1.925, 4.682, -2.975, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(1.350, 5.772, 0.650) },
			{ name = "Roof", cf = CFrame.new(0, 8.234, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(4.800, 1.332, 5.200) },
			{ name = "Bench", cf = CFrame.new(0, 2.571, 1.8, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(3.400, 1.550, 1.200) },
			{ name = "PostL", cf = CFrame.new(-4.1, 7.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 12.100, 0.500) },
			{ name = "PostR", cf = CFrame.new(4.1, 7.25, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1), size = Vector3.new(0.500, 12.100, 0.500) },
		},
		markers = {
			Seat_L = CFrame.lookAt(Vector3.new(-0.8, 3.346, 1.75), Vector3.new(-0.8, 3.346, 0.75)),
			Seat_R = CFrame.lookAt(Vector3.new(0.8, 3.346, 1.75), Vector3.new(0.8, 3.346, 0.75)),
			Door = CFrame.lookAt(Vector3.new(0, 0.6, -4.8), Vector3.new(0, 0.6, -3.8)),
			Plaque = CFrame.lookAt(Vector3.new(2.55, 0.63, -4.26), Vector3.new(2.55, 0.63, -5.26)),
			Initials = CFrame.lookAt(Vector3.new(0, 4.896, 2.36), Vector3.new(0, 4.896, 1.36)),
			Photo = CFrame.lookAt(Vector3.new(0, 5.85, 2.755), Vector3.new(0, 5.85, 1.755)),
			LampIn = CFrame.lookAt(Vector3.new(0, 8.26, 0), Vector3.new(0, 7.26, 0)),
			Lantern_L = CFrame.new(-4.1, 13.725, 0),
			Lantern_R = CFrame.new(4.1, 13.725, 0),
			Grip = CFrame.lookAt(Vector3.new(0, 12.6, 0), Vector3.new(1, 12.6, 0)),
			PhotoSpot = CFrame.lookAt(Vector3.new(0, 0, -12.2), Vector3.new(0, 0, -11.2)),
		},
		hosts = {
		},
		hidden = {  },
		sleepGlass = true,
		transp = { Glass = 0.45 },
		attrs = {
			Monument = "SteveEggCabin",
			Family = "SteveHeritage",
			NightLights = true,
		},
	},
	MET_Skis_Steve_Aurora = {
		colliders = {
		},
		markers = {
		},
		hosts = {
			Glint = {
				Glint_L = CFrame.lookAt(Vector3.new(-0.45, 0.5311, -2.4412), Vector3.new(-0.45, 0.5311, -3.4412)),
				Dust_L = CFrame.lookAt(Vector3.new(-0.45, 0.133, 2.35), Vector3.new(-0.45, 0.133, 3.35)),
				Glint_R = CFrame.lookAt(Vector3.new(0.45, 0.5311, -2.4412), Vector3.new(0.45, 0.5311, -3.4412)),
				Dust_R = CFrame.lookAt(Vector3.new(0.45, 0.133, 2.35), Vector3.new(0.45, 0.133, 3.35)),
			},
		},
		hidden = {  },
		sleepGlass = false,
		transp = {  },
		attrs = {
			Rarity = "Divine",
			OverlayOf = "MET_Skis_Emile",
		},
	},
}

local recording = ChangeHistoryService:TryBeginRecording("MET : finition Héritage de Steve : cabine-œuf et carres d'aurore des skis Divins")
local done = 0
for _, root in Selection:Get() do
	local spec = SPECS[root.Name]
	if not (root:IsA("Model") and spec) then
		if root.Name ~= "MET_Companion_SteveDog" then
			warn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)
		end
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
print(`[MET] Héritage de Steve : cabine-œuf et carres d'aurore des skis Divins : {done} modèle(s) finis`)

-- =====================================================================================================
-- Chien de Steve (MET_Companion_SteveDog, compagnon Mythique, squelette de 17 os = celui de MET_Animal_SledDog_Run).
-- Skill import-blender-roblox §2 bis : PAS de FinishImport. Avant : Model:ScaleTo(1 / 0.28) si le modèle arrive à
-- 1 m = 1 stud ; le sélectionner avec les autres modèles. Demi-tour AUTOMATIQUE si la tête arrive vers +Z (os de
-- repère mesuré), pivot au sol au milieu du corps, couleurs, tout ancré et sans collision, `_Anchor` invisible,
-- AnimationController + Animator, dossier `Animations` : Idle, Walk, Run = animations DÉJÀ envoyées du chien de
-- traîneau (mêmes os) ; Sit et Joy : IDs à remplir après l'envoi (type Animation) des 2 FBX neufs.
do
	local NAME = "MET_Companion_SteveDog"
	local COLORS: { [string]: { color: string, material: Enum.Material } } = {
		DogCoat = { color = "7E3B27", material = Enum.Material.Fabric },
		DogLight = { color = "F1E6D6", material = Enum.Material.Fabric },
		DogNose = { color = "1E1B1A", material = Enum.Material.SmoothPlastic },
		Fabric = { color = "5E1A1E", material = Enum.Material.Leather },
		Ember = { color = "E8343F", material = Enum.Material.Neon },
	}
	local ANIMS: { [string]: string } = {
		Idle = "rbxassetid://76309488601937", -- déjà envoyée (MET_Anim_SledDog_Idle, Approved)
		Walk = "rbxassetid://110233750580544", -- déjà envoyée (MET_Anim_SledDog_Walk, Approved)
		Run = "rbxassetid://122673191710625", -- déjà envoyée (MET_Anim_SledDog_Run, Approved)
		Sit = "rbxassetid://124162505284303", -- rbxassetid:// de assets/models/heritage_steve/anim_steve_dog_sit.fbx (à envoyer)
		Joy = "rbxassetid://74990050457350", -- rbxassetid:// de assets/models/heritage_steve/anim_steve_dog_joy.fbx (à envoyer)
	}
	local MARKERS: { [string]: CFrame } = {
		Head = CFrame.lookAt(Vector3.new(0, 2.08, -1.16), Vector3.new(0, 2.08, -2.16)),
		Medallion = CFrame.lookAt(Vector3.new(-0.004, 1.428, -1.217), Vector3.new(-0.004, 1.428, -2.217)),
	}
	local FRONT = { bone = "Tail2", z = 1.15 }
	-- Orientation (skill import-blender-roblox §2 bis) : la tête doit regarder −Z du pivot. Le 3D Importer ne donne pas
	-- toujours le même sens aux modèles animés (animaux de décor : −Z ; compagnons et chien du 2026-12-09 : +Z) : on MESURE
	-- la position d'un os de repère par rapport à l'origine au sol, et on fait le demi-tour seulement si elle est inversée.
	-- Puis pivot au sol, au milieu du corps, avec son sens d'origine : GetPivot().LookVector = avant de l'animal.
	local function orientHead(model: Model, boneName: string, expectedZ: number, origin: Vector3): string
		local pivot = model:GetPivot()
		local msg = ""
		local bone: Bone? = nil
		for _, d in model:GetDescendants() do
			if d:IsA("Bone") and d.Name == boneName then
				bone = d :: Bone
				break
			end
		end
		if model:GetAttribute("MET_FacadeFix") == "180" then
			msg = "demi-tour déjà fait"
		elseif not bone then
			msg = `os {boneName} introuvable : CONTRÔLE VISUEL`
		else
			local z = pivot.Rotation:PointToObjectSpace((bone :: Bone).WorldPosition - origin).Z
			local zr = math.floor(z * 100 + 0.5) / 100
			if math.abs(z) < 0.02 then
				msg = `os {boneName} au centre (z = {zr}) : CONTRÔLE VISUEL`
			elseif z * expectedZ > 0 then
				msg = `sens juste ({boneName} z = {zr}, attendu {expectedZ})`
			else
				local around = CFrame.new(origin) * pivot.Rotation
				model:PivotTo(around * CFrame.Angles(0, math.pi, 0) * around:Inverse() * pivot)
				model:SetAttribute("MET_FacadeFix", "180")
				msg = `demi-tour fait ({boneName} était à z = {zr}, attendu {expectedZ})`
			end
		end
		local target = CFrame.new(origin) * pivot.Rotation
		local pp = model.PrimaryPart
		if pp then
			pp.PivotOffset = pp.CFrame:Inverse() * target
		else
			model.WorldPivot = target
		end
		return msg
	end
	for _, model in Selection:Get() do
		if not (model:IsA("Model") and model.Name == NAME) then
			continue
		end
		local origin = model:GetPivot().Position
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and string.sub(p.Name, -7) == "_Anchor" then
				origin = (p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)).Position -- origine au sol, au milieu du corps
			end
		end
		local orient = orientHead(model, FRONT.bone, FRONT.z, origin)
		local pivot = model:GetPivot()
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				local key = string.match(p.Name, "_(%a+)$") or ""
				local c = COLORS[key]
				if c then
					p.Color = Color3.fromHex(c.color)
					p.Material = c.material
				end
				if key == "Anchor" then
					p.Transparency = 1
					p.CastShadow = false
				elseif key == "Ember" then
					p.CastShadow = false
				end
			end
		end
		local ac = model:FindFirstChildOfClass("AnimationController")
		if not ac then
			ac = Instance.new("AnimationController")
			ac.Parent = model
		end
		if not (ac :: AnimationController):FindFirstChildOfClass("Animator") then
			Instance.new("Animator").Parent = ac -- le 3D Importer crée l'AnimationController sans Animator
		end
		local folder = model:FindFirstChild("Animations") or Instance.new("Folder")
		folder.Name = "Animations"
		folder.Parent = model
		for n, id in ANIMS do
			if id ~= "" and not folder:FindFirstChild(n) then
				local an = Instance.new("Animation")
				an.Name = n
				an.AnimationId = id
				an.Parent = folder
			elseif id == "" then
				warn(`[MET] {NAME} : animation {n} sans ID (envoyer le FBX puis remplir ANIMS)`)
			end
		end
		if not model:FindFirstChild("Markers") then
			local host = Instance.new("Part")
			host.Name = "Markers"
			host.Size = Vector3.new(0.2, 0.2, 0.2)
			host.Transparency = 1
			host.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.CastShadow = true, false, false, false, false
			host.CFrame = pivot
			for n, cf in MARKERS do
				local att = Instance.new("Attachment")
				att.Name = n
				att.CFrame = cf
				att.Parent = host
			end
			host.Parent = model
		end
		model:SetAttribute("Rarity", "Mythic")
		model:SetAttribute("Family", "SteveHeritage")
		model:SetAttribute("EmberBone", "Neck") -- os qui porte l'émetteur de braises (médaillon), voir la fiche
		local bones = 0
		for _, d in model:GetDescendants() do
			if d:IsA("Bone") then
				bones += 1
			end
		end
		print(`[MET] {model.Name} : {bones} os, {#folder:GetChildren()} animations, sens : {orient}`)
	end
end

-- =====================================================================================================
-- Skins de rareté des skis de Steve : dossier ReplicatedStorage.MET_Assets.Skis.MET_SkiSkins_Steve (5 Configuration).
-- MET_Skis_Emile n'est PAS modifié : le code (Lead) lit ces configurations et pose, sur la pièce
-- MET_Skis_Emile_SkiTop, l'image (TextureID pour Rare et Épique) ou un CLONE de la SurfaceAppearance rangée ici
-- (Légendaire, Mythique, Divin : couleur + métal + rugosité), puis la couleur et la matière de la bande `Stripe`.
-- À lancer APRÈS l'envoi des images (type Image) et le report de leurs IDs ci-dessous. Ne refait rien si le dossier
-- existe déjà (le supprimer à la main pour le régénérer).
do
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	type Skin = { id: string, rarity: string, stripe: string, stripeMaterial: Enum.Material, texture: string,
		colorMap: string, metalMap: string, roughMap: string, fx: string, overlay: string }
	local SKINS: { Skin } = {
		{ id = "SteveSkisRare", rarity = "Rare", stripe = "E6DCC3", stripeMaterial = Enum.Material.SmoothPlastic, texture = "rbxassetid://128921238009920" --[[ rbxassetid:// de MET_SkiTop_SteveRare.png ]],
			colorMap = "", metalMap = "", roughMap = "",
			fx = "", overlay = "" },
		{ id = "SteveSkisEpic", rarity = "Epic", stripe = "B08D57", stripeMaterial = Enum.Material.Metal, texture = "rbxassetid://79911397736480" --[[ rbxassetid:// de MET_SkiTop_SteveEpic.png ]],
			colorMap = "", metalMap = "", roughMap = "",
			fx = "", overlay = "" },
		{ id = "SteveSkisLegendary", rarity = "Legendary", stripe = "E2B03C", stripeMaterial = Enum.Material.Metal, texture = "",
			colorMap = "rbxassetid://91261694392351", metalMap = "rbxassetid://102611788775940", roughMap = "rbxassetid://100673253272873", --[[ MET_SkiTop_SteveLegendary.png, _Metal.png, _Rough.png ]]
			fx = "Glint", overlay = "" },
		{ id = "SteveSkisMythic", rarity = "Mythic", stripe = "E8343F", stripeMaterial = Enum.Material.Neon, texture = "",
			colorMap = "rbxassetid://95598618789561", metalMap = "rbxassetid://77691311544177", roughMap = "rbxassetid://140315459935659", --[[ MET_SkiTop_SteveMythic.png, _Metal.png, _Rough.png ]]
			fx = "Embers", overlay = "" },
		{ id = "SteveSkisDivine", rarity = "Divine", stripe = "E9BF52", stripeMaterial = Enum.Material.Metal, texture = "",
			colorMap = "rbxassetid://81794108829502", metalMap = "rbxassetid://88947509596285", roughMap = "rbxassetid://111556635314598", --[[ MET_SkiTop_SteveDivine.png, _Metal.png, _Rough.png ]]
			fx = "CrystalDust", overlay = "MET_Skis_Steve_Aurora" },
	}
	local assets = ReplicatedStorage:FindFirstChild("MET_Assets")
	if not assets then
		warn("[MET] ReplicatedStorage.MET_Assets introuvable : skins des skis non créés")
	else
		local skisFolder = assets:FindFirstChild("Skis")
		if not skisFolder then
			skisFolder = Instance.new("Folder")
			skisFolder.Name = "Skis"
			skisFolder.Parent = assets
		end
		local skisF = skisFolder :: Instance
		if skisF:FindFirstChild("MET_SkiSkins_Steve") then
			print("[MET] MET_SkiSkins_Steve existe déjà : rien refait")
		else
			local holder = Instance.new("Folder")
			holder.Name = "MET_SkiSkins_Steve"
			local missing = 0
			for i, s in SKINS do
				local cfg = Instance.new("Configuration")
				cfg.Name = s.id
				cfg:SetAttribute("Rarity", s.rarity)
				cfg:SetAttribute("Order", i)
				cfg:SetAttribute("StripeColor", Color3.fromHex(s.stripe))
				cfg:SetAttribute("StripeMaterial", s.stripeMaterial.Name)
				cfg:SetAttribute("Fx", s.fx)
				cfg:SetAttribute("Overlay", s.overlay)
				cfg:SetAttribute("TextureID", s.texture)
				if s.colorMap ~= "" and s.metalMap ~= "" and s.roughMap ~= "" then
					local ok, err = pcall(function()
						local sa = Instance.new("SurfaceAppearance")
						sa.Name = "SkiTop"
						sa.ColorMap = s.colorMap
						sa.MetalnessMap = s.metalMap
						sa.RoughnessMap = s.roughMap
						sa.Parent = cfg
					end)
					if not ok then
						warn(`[MET] SurfaceAppearance refusée pour {s.id} : {err}`)
					end
				elseif s.texture == "" then
					missing += 1
				end
				cfg.Parent = holder
			end
			holder.Parent = skisF
			print(`[MET] MET_SkiSkins_Steve : {#SKINS} skins, {missing} sans image (IDs à remplir)`)
		end
	end
end
