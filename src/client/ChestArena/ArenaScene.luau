--!strict
-- ArenaScene : construit UNE seule fois l'arène 3D des coffres (DEC-133) côté client, depuis les modèles de l'Art (ReplicatedStorage.MET_Assets.ChestArena) ou, à défaut, en greybox (Parts simples aux bonnes tailles et couleurs), puis la réutilise à chaque ouverture : look glace / obsidienne, couleur de rareté, coffres par rareté, socles, objets, rayons, particules, lumières ; DEC-160 : onde d'obsidienne (SpreadLook, pièces triées par distance au coffre) et objet gagné en 3D (Hero : modèle de la Collection, ou médaillon de glace de repli). Propriétaire : lead-luau-developer.
-- Piloté par client/Controllers/ChestArenaController (aucune logique de déroulé ici). Valeurs : Config/ChestArena.
-- Coffre posé (DEC-160 point 6) : peau du coffre ACHETÉ, MET_Assets.RarityChests.<Rareté> (fiche
-- docs/reports/import-coffres-rarete-2026-12-11.md : Base + Hinge, Lid, Glow + LidLight, MET_ColorCycle, Markers,
-- Colliders), puis l'ancien kit MET_Assets.ChestArena.Chests, puis le coffre procédural. Mesuré une fois (caisse et
-- couvercle sur toute son ouverture) pour le cadrage et la marge des socles. Brillance : ChestAura.
-- Contrat des modèles (fiche docs/reports/import-arene-coffres-2026-12-10.md) : on lit des NOMS et des REPÈRES
-- (Attachments sous la Part `Markers`, attributs MET_RarityColor, MET_Obsidian_*, MET_IceColor / MET_ObsidianColor,
-- Hinge, Lid, LidLight, MET_OpenBrightness, MET_ColorCycle), jamais des formes : la V2 de l'Art se branche sans code.
-- Performances (PS5 et mobile) : tout est créé à la première ouverture (ou à Preload) puis réutilisé ; entre deux
-- ouvertures, l'arène est retirée du Workspace (Parent = nil) ; une seule lumière avec ombres (KeyLight) ; particules
-- par Emit() d'émetteurs réutilisés.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChestArena = require(Shared:WaitForChild("Config"):WaitForChild("ChestArena"))
local ChestArenaMotion = require(Shared:WaitForChild("Config"):WaitForChild("ChestArenaMotion"))
local ChestArenaRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestArenaRules"))
local StationDecorRules = require(Shared:WaitForChild("Utilities"):WaitForChild("StationDecorRules"))
local Types = require(Shared:WaitForChild("Types"):WaitForChild("ChestArena"))

local Icons = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Icons"))

type ArenaLook = Types.ArenaLook
type LookColors = ChestArena.LookColors

-- Apparence d'une pièce ou d'une lumière dans chaque look (glace / obsidienne).
type LookState = ChestArenaRules.LookState
-- `distance` : distance au coffre (onde d'obsidienne de la 7e marche, pièce par pièce, DEC-160).
type LookEntry = { target: Instance, ice: LookState, obsidian: LookState, distance: number, fixed: number? }

-- Objet gagné en 3D (storyboard plan 12) : modèle du catalogue de l'Art (MET_Assets.Collection.MET_Collection_<Id>)
-- cloné sur son socle, ou, à défaut, médaillon de glace à deux faces avec l'image de l'objet.
export type Hero = {
	root: PVInstance,
	model: Model?,
	medallion: BasePart?,
	rim: BasePart?,
	core: BasePart?, -- cœur lumineux du médaillon sans image ni icône
	extent: number, -- plus grande dimension à l'échelle 1 (studs)
	center: CFrame, -- centre de la boîte englobante dans le repère du pivot (échelle 1)
	size: number, -- taille posée (studs)
	id: string?,
}

-- Objet d'un socle (planche du 2026-12-11 : plus de paquet cadeau générique en image plate) : médaillon de glace à deux
-- faces (storyboard §7 point 11, repli sans modèle 3D), liseré Neon de la couleur, cœur lumineux visible à travers la
-- glace quand l'objet n'a ni image ni icône connue (ChestArenaRules.MedallionFace).
export type ItemDisplay = {
	plinth: Model,
	glow: { BasePart },
	gem: BasePart, -- cœur lumineux (au centre du médaillon)
	disc: BasePart, -- disque de glace (cylindre : axe X = axe de visée)
	rim: BasePart, -- liseré Neon
	faces: { SurfaceGui }, -- une par face (image ou icône) ; éteintes si le cœur suffit
	images: { ImageLabel },
	icons: { Frame },
	content: "Image" | "Icon" | "Core",
	shown: boolean, -- dernier état visible posé (aucune écriture inutile)
	spot: Vector3, -- dessus du socle (ItemSpot) dans le repère du pivot du socle
}

export type ChestRig = {
	model: Model,
	rarity: string, -- peau posée (rareté du coffre ACHETÉ, DEC-160 point 6)
	source: "Skin" | "Kit" | "Greybox", -- MET_Assets.RarityChests, ancien kit ChestArena.Chests, ou procédural
	lid: Model?,
	hingeLocal: CFrame, -- charnière dans le repère du pivot du coffre (au repos)
	lidRestLocal: CFrame, -- pivot du couvercle dans le repère de la charnière (au repos)
	glow: { BasePart },
	lidLight: PointLight?,
	openBrightness: number,
	cycles: { BasePart }, -- pièces à teinte animée (MET_ColorCycle)
	cycleKeys: { string }, -- valeur de MET_ColorCycle de chaque pièce de `cycles` ("Divine", "Limited")
	burst: Vector3, -- point de l'étincelle du couvercle (repère du pivot)
	boxCenter: Vector3, -- centre de la boîte des pièces visibles, couvercle fermé (repère du pivot)
	metrics: Types.ChestMetrics,
}

export type Animated = { target: PVInstance, rest: CFrame } -- pièce ou modèle animé (halo, éclats flottants)

export type Scene = {
	root: Model,
	greybox: boolean,
	origin: CFrame,
	markers: { [string]: CFrame }, -- repères dans le MONDE (après placement)
	fov: { Start: number, Chest: number, Zoom: number },
	slots: { ItemDisplay },
	chests: { [string]: ChestRig },
	chestHome: CFrame, -- pivot des coffres rangés (hors champ)
	rarityParts: { BasePart },
	rarityLights: { Light },
	looks: { LookEntry },
	ambientLights: { Light },
	halo: Animated?,
	floats: { Animated },
	rays: { BasePart },
	fxPart: BasePart, -- Part invisible qui porte les émetteurs et lumières de l'effet (déplacée sur l'objet gagné)
	burstEmitter: ParticleEmitter,
	chestEmitter: ParticleEmitter,
	chestEmitterAttachment: Attachment,
	dust: { ParticleEmitter },
	flash: PointLight,
	winnerLight: PointLight,
	grade: ColorCorrectionEffect,
	look: ArenaLook,
	lookOrder: { LookEntry }, -- pièces triées par distance au coffre (onde d'obsidienne)
	spreadLook: ArenaLook,
	spreadCursor: number,
	hero: Hero?,
}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds" -- texture intégrée au moteur Roblox
local DARK_GLOW = Color3.fromHex("16171D") -- lueur éteinte du coffre (fiche de l'Art)
local METAL = Color3.fromHex("2A2D33")

local ArenaScene = {}

local scene: Scene? = nil

-- ===== Outils =====

local function part(props: { [string]: any }, parent: Instance): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function cylinder(name: string, at: CFrame, diameter: number, height: number, parent: Instance): BasePart
	-- L'axe d'un cylindre Roblox est X : on le couche sur Y.
	return part({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, diameter, diameter),
		CFrame = at * CFrame.Angles(0, 0, math.pi / 2),
	}, parent)
end

local function attr(instance: Instance, name: string): any
	return instance:GetAttribute(name)
end

local function stateOf(target: Instance): LookState
	if target:IsA("BasePart") then
		return {
			color = target.Color,
			material = target.Material,
			transparency = target.Transparency,
			reflectance = target.Reflectance,
		}
	elseif target:IsA("Light") then
		return { color = target.Color }
	end
	return {}
end

local function applyState(target: Instance, state: LookState)
	if target:IsA("BasePart") then
		if state.color then
			target.Color = state.color
		end
		if state.material then
			target.Material = state.material
		end
		if state.transparency then
			target.Transparency = state.transparency
		end
		if state.reflectance then
			target.Reflectance = state.reflectance
		end
	elseif target:IsA("Light") and state.color then
		target.Color = state.color
	end
end

local function lookEntry(target: Instance, obsidian: LookState, fixed: number?): LookEntry
	return { target = target, ice = stateOf(target), obsidian = obsidian, distance = 0, fixed = fixed }
end

-- Position d'une pièce ou d'une lumière (son support) dans le monde, pour l'onde d'obsidienne.
local function worldPosition(target: Instance): Vector3?
	if target:IsA("BasePart") then
		return target.Position
	end
	local parent = target.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	end
	return nil
end

-- Look obsidienne porté par les attributs MET_Obsidian_* (contrat de la finition de l'Art ; la greybox les pose aussi).
-- Couleur en Color3 (greybox) ou en texte hexadécimal (finition de l'Art) : ChestArenaRules.LookFromAttributes.
local function obsidianOf(target: BasePart): LookState?
	return ChestArenaRules.LookFromAttributes(
		target:GetAttribute("MET_Obsidian_Color"),
		target:GetAttribute("MET_Obsidian_Material"),
		target:GetAttribute("MET_Obsidian_Transparency"),
		target:GetAttribute("MET_Obsidian_Reflectance")
	)
end

local function setObsidian(target: BasePart, color: Color3, materialName: string, transparency: number?)
	target:SetAttribute("MET_Obsidian_Color", color)
	target:SetAttribute("MET_Obsidian_Material", materialName)
	if transparency then
		target:SetAttribute("MET_Obsidian_Transparency", transparency)
	end
end

local function assets(): Folder?
	local root = ReplicatedStorage:FindFirstChild(ChestArena.Assets.Root)
	local folder = if root then root:FindFirstChild(ChestArena.Assets.Folder) else nil
	return if folder and (folder:IsA("Folder") or folder:IsA("Model")) then folder :: any else nil
end

local function fov(model: Instance?, name: string, fallback: number): number
	local holder = if model then model:FindFirstChild("Markers", true) else nil
	local value = if holder then holder:GetAttribute(name) else nil
	return if typeof(value) == "number" and value > 1 and value < 120 then value else fallback
end

-- Repères du modèle (Attachments sous `Markers`), dans le repère de `pivot` ; secours : Config.Markers.
local function readMarkers(model: Instance?, pivot: CFrame): { [string]: CFrame }
	local out: { [string]: CFrame } = {}
	for name, value in ChestArena.Markers :: any do
		out[name] = value
	end
	local holder = if model then model:FindFirstChild("Markers", true) else nil
	if holder then
		for _, child in holder:GetDescendants() do
			if child:IsA("Attachment") then
				out[child.Name] = pivot:ToObjectSpace(child.WorldCFrame)
			end
		end
	end
	return out
end

-- ===== Greybox de la grotte =====

local function buildGreyboxCave(
	root: Model,
	s: { looks: { LookEntry }, rarityParts: { BasePart } }
): (Model, Animated, { Animated })
	local cave = Instance.new("Model")
	cave.Name = "MET_ChestArena_Greybox"
	local ice: LookColors = ChestArena.Looks.Ice
	local obs: LookColors = ChestArena.Looks.Obsidian
	local function tracked(p: BasePart, obsColor: Color3, obsMaterial: Enum.Material?, obsTransparency: number?)
		table.insert(
			s.looks,
			lookEntry(
				p,
				{ color = obsColor, material = obsMaterial, transparency = obsTransparency, reflectance = 0.15 }
			)
		)
	end
	-- Sol et coque fermée (60 x 23 studs utiles).
	local floor = part({
		Name = "Floor",
		Size = Vector3.new(64, 1, 64),
		CFrame = CFrame.new(0, -0.5, 0),
		Material = Enum.Material.Ice,
		Color = ice.floor,
		Reflectance = 0.05,
	}, cave)
	tracked(floor, obs.floor, Enum.Material.Glass)
	local walls = {
		{ Vector3.new(64, 24, 2), CFrame.new(0, 12, 32) },
		{ Vector3.new(64, 24, 2), CFrame.new(0, 12, -32) },
		{ Vector3.new(2, 24, 64), CFrame.new(32, 12, 0) },
		{ Vector3.new(2, 24, 64), CFrame.new(-32, 12, 0) },
		{ Vector3.new(64, 2, 64), CFrame.new(0, 24, 0) },
	}
	for index, wall in walls do
		local p = part({
			Name = `Shell{index}`,
			Size = wall[1],
			CFrame = wall[2],
			Material = Enum.Material.Glacier,
			Color = ice.cave,
		}, cave)
		tracked(p, obs.cave, Enum.Material.Glass)
	end
	-- Stalactites et cristaux des parois (translucides).
	local rng = Random.new(1333)
	for index = 1, 14 do
		local angle = (index / 14) * 2 * math.pi
		local radius = 22 + rng:NextNumber() * 6
		local height = 3 + rng:NextNumber() * 4
		local p = part({
			Name = `Spike{index}`,
			Size = Vector3.new(1.2, height, 1.2),
			CFrame = CFrame.new(math.sin(angle) * radius, 23 - height / 2, math.cos(angle) * radius)
				* CFrame.Angles(0, angle, math.rad(rng:NextNumber() * 10 - 5)),
			Material = Enum.Material.Glass,
			Color = ice.clearIce,
			Transparency = 0.3,
		}, cave)
		tracked(p, obs.clearIce, Enum.Material.Glass, 0.25)
	end
	-- 4 grappes de cristaux lumineux (sources motivées des contre-jours).
	for index, at in
		{
			Vector3.new(-13.95, 0, 12.09),
			Vector3.new(13.95, 0, 12.09),
			Vector3.new(-18.6, 0, -3.72),
			Vector3.new(18.6, 0, -3.72),
		}
	do
		for k = 1, 3 do
			local h = 2.5 + k
			local p = part({
				Name = `Crystal{index}_{k}`,
				Size = Vector3.new(0.9, h, 0.9),
				CFrame = CFrame.new(at + Vector3.new((k - 2) * 0.9, h / 2, (k % 2) * 0.6))
					* CFrame.Angles(math.rad((k - 2) * 12), 0, math.rad((2 - k) * 9)),
				Material = Enum.Material.Neon,
				Color = ice.crystal,
			}, cave)
			tracked(p, obs.crystal, Enum.Material.Neon)
		end
	end
	-- Socle hexagonal (approché par des cylindres) : pierre, dalle de glace, lueurs de rareté.
	local stone = cylinder("PedestalStone", CFrame.new(0, 0.6, 0), 9, 1.2, cave)
	stone.Material = Enum.Material.Slate
	stone.Color = ice.pedStone
	tracked(stone, obs.pedStone, Enum.Material.Basalt)
	local slab = cylinder("PedestalIce", CFrame.new(0, 1.45, 0), 7.5, 0.5, cave)
	slab.Material = Enum.Material.Glass
	slab.Color = ice.pedIce
	slab.Transparency = 0.35
	tracked(slab, obs.pedIce, Enum.Material.Glass, 0.3)
	local pedGlow = cylinder("PedGlow", CFrame.new(0, 0.08, 0), 9.6, 0.16, cave)
	pedGlow.Material = Enum.Material.Neon
	table.insert(s.rarityParts, pedGlow)
	local pedInner = cylinder("PedGlowInner", CFrame.new(0, 1.18, 0), 7.8, 0.06, cave)
	pedInner.Material = Enum.Material.Neon
	table.insert(s.rarityParts, pedInner)
	-- Anneau lumineux au sol sous le cercle des socles (24 segments).
	local ringRadius = ChestArena.RingRadius
	for index = 1, 24 do
		local angle = (index / 24) * 2 * math.pi
		local seg = part({
			Name = `Orbit{index}`,
			Size = Vector3.new(0.25, 0.06, 2 * math.pi * ringRadius / 24 + 0.05),
			CFrame = CFrame.new(math.sin(angle) * ringRadius, 0.03, math.cos(angle) * ringRadius)
				* CFrame.Angles(0, angle + math.pi / 2, 0),
			Material = Enum.Material.Neon,
		}, cave)
		table.insert(s.rarityParts, seg)
	end
	-- Halo derrière le coffre : 12 segments dans le plan vertical, tourne autour de HaloCenter.
	local halo = Instance.new("Model")
	halo.Name = "Halo"
	local hc: CFrame = ChestArena.Markers.HaloCenter
	for index = 1, 12 do
		local angle = (index / 12) * 2 * math.pi
		local seg = part({
			Name = `Halo{index}`,
			Size = Vector3.new(2.7, 0.3, 0.3),
			CFrame = hc * CFrame.Angles(0, 0, angle) * CFrame.new(0, 5, 0),
			Material = Enum.Material.Neon,
		}, halo)
		table.insert(s.rarityParts, seg)
	end
	local haloCore = part({ Name = "HaloRoot", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = hc, Transparency = 1 }, halo)
	halo.PrimaryPart = haloCore
	halo.Parent = cave
	-- Éclats flottants (2 groupes en phases opposées).
	local floats: { Animated } = {}
	for group = 1, 2 do
		local model = Instance.new("Model")
		model.Name = if group == 1 then "FloatA" else "FloatB"
		for index = 1, 8 do
			local angle = ((index + (group - 1) * 0.5) / 8) * 2 * math.pi
			local radius = 15 + (index % 3) * 2
			local p = part({
				Name = `Shard{index}`,
				Size = Vector3.new(0.5, 1.4, 0.5),
				CFrame = CFrame.new(math.sin(angle) * radius, 6 + (index % 4) * 2, math.cos(angle) * radius)
					* CFrame.Angles(math.rad(index * 23), math.rad(index * 41), math.rad(index * 17)),
				Material = Enum.Material.Glass,
				Color = ice.clearIce,
				Transparency = 0.3,
			}, model)
			tracked(p, obs.clearIce, Enum.Material.Glass, 0.25)
		end
		local anchor = part(
			{ Name = "FloatRoot", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(), Transparency = 1 },
			model
		)
		model.PrimaryPart = anchor
		model.Parent = cave
		table.insert(floats, { target = model, rest = model:GetPivot() })
	end
	cave.Parent = root
	return cave, { target = halo, rest = halo:GetPivot() }, floats
end

-- Lumières de la greybox (repères de la fiche ; couleurs du look glace, posées ensuite par SetLook).
local function buildGreyboxLights(
	cave: Model,
	markers: { [string]: CFrame },
	s: { looks: { LookEntry }, rarityLights: { Light }, ambientLights: { Light } }
)
	local ice: LookColors = ChestArena.Looks.Ice
	local obs: LookColors = ChestArena.Looks.Obsidian
	local chest = markers.ChestSpot.Position
	local function holder(name: string, at: CFrame): BasePart
		return part({ Name = name, Size = Vector3.new(0.2, 0.2, 0.2), CFrame = at, Transparency = 1 }, cave)
	end
	local function spot(
		name: string,
		at: Vector3,
		color: Color3,
		obsColor: Color3,
		brightness: number,
		range: number,
		angle: number,
		shadows: boolean
	)
		local h = holder(name, CFrame.lookAt(at, chest))
		local light = Instance.new("SpotLight")
		light.Face = Enum.NormalId.Front
		light.Color = color
		light.Brightness = brightness
		light.Range = range
		light.Angle = angle
		light.Shadows = shadows
		light.Parent = h
		table.insert(s.looks, lookEntry(light, { color = obsColor }))
	end
	local function point(
		name: string,
		at: Vector3,
		color: Color3?,
		obsColor: Color3?,
		brightness: number,
		range: number
	): PointLight
		local h = holder(name, CFrame.new(at))
		local light = Instance.new("PointLight")
		light.Brightness = brightness
		light.Range = range
		light.Shadows = false
		if color then
			light.Color = color
		end
		light.Parent = h
		if color and obsColor then
			table.insert(s.looks, lookEntry(light, { color = obsColor }))
		end
		return light
	end
	spot("KeyLight", Vector3.new(0, 17, -14), ice.key, obs.key, 3, 40, 55, true)
	spot("RimLight_L", Vector3.new(-12, 12, 12), ice.rimL, obs.rimL, 4, 34, 45, false)
	spot("RimLight_R", Vector3.new(12, 12, 12), ice.rimR, obs.rimR, 4, 34, 45, false)
	table.insert(s.rarityLights, point("HaloLight", Vector3.new(0, 10.5, 13.5), nil, nil, 3, 24))
	table.insert(s.rarityLights, point("PedestalLight", markers.PedestalLight.Position, nil, nil, 2, 14))
	table.insert(s.ambientLights, point("FillLight", Vector3.new(0, 2.5, -12), ice.fill, obs.fill, 0.8, 28))
	for index, at in
		{
			Vector3.new(-13.95, 5.5, 12.09),
			Vector3.new(13.95, 5.5, 12.09),
			Vector3.new(-18.6, 5.5, -3.72),
			Vector3.new(18.6, 5.5, -3.72),
		}
	do
		table.insert(s.ambientLights, point(`CrystalLight_{index}`, at, ice.crystal, obs.crystal, 1.2, 16))
	end
end

-- ===== Grotte de l'Art =====

local function adoptArtCave(
	cave: Model,
	s: {
		looks: { LookEntry },
		rarityParts: { BasePart },
		rarityLights: { Light },
		ambientLights: { Light },
	}
): (Animated?, { Animated })
	for _, d in cave:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			if attr(d, "MET_RarityColor") == true then
				table.insert(s.rarityParts, d)
			end
			local obsidian = obsidianOf(d)
			if obsidian then
				table.insert(s.looks, lookEntry(d, obsidian))
			end
		elseif d:IsA("Light") then
			if attr(d, "MET_RarityColor") == true then
				table.insert(s.rarityLights, d)
			else
				-- Couleurs des lumières de l'Art : MET_IceColor / MET_ObsidianColor (texte hexadécimal ou Color3).
				local obsColor = ChestArenaRules.LookColor(attr(d, "MET_ObsidianColor"))
				if obsColor then
					local entry = lookEntry(d, { color = obsColor })
					local iceColor = ChestArenaRules.LookColor(attr(d, "MET_IceColor"))
					if iceColor then
						entry.ice = { color = iceColor }
					end
					table.insert(s.looks, entry)
				end
				local parentName = if d.Parent then d.Parent.Name else ""
				if string.sub(parentName, 1, 12) == "CrystalLight" or parentName == "FillLight" then
					table.insert(s.ambientLights, d)
				end
			end
		end
	end
	local haloInstance = cave:FindFirstChild("Halo", true)
	local halo: Animated? = if haloInstance and haloInstance:IsA("PVInstance")
		then { target = haloInstance, rest = haloInstance:GetPivot() }
		else nil
	local floats: { Animated } = {}
	for _, name in { "FloatA", "FloatB" } do
		local f = cave:FindFirstChild(name, true)
		if f and f:IsA("PVInstance") then
			table.insert(floats, { target = f, rest = f:GetPivot() })
		end
	end
	return halo, floats
end

-- ===== Socles et objets =====

local function greyboxPlinth(): Model
	local model = Instance.new("Model")
	model.Name = "MET_ChestArena_Plinth_Greybox"
	local ice: LookColors = ChestArena.Looks.Ice
	local body = cylinder("Body", CFrame.new(0, 0.5, 0), 2.6, 1.0, model)
	body.Material = Enum.Material.Slate
	body.Color = ice.pedStone
	setObsidian(body, ChestArena.Looks.Obsidian.pedStone, "Basalt")
	local top = cylinder("Top", CFrame.new(0, 1.12, 0), 2.4, 0.25, model)
	top.Material = Enum.Material.Glass
	top.Color = ice.pedIce
	top.Transparency = 0.35
	setObsidian(top, ChestArena.Looks.Obsidian.pedIce, "Glass", 0.3)
	local glow = cylinder("Glow", CFrame.new(0, 0.98, 0), 2.8, 0.08, model)
	glow.Material = Enum.Material.Neon
	glow:SetAttribute("MET_RarityColor", true)
	local base =
		part({ Name = "Base", Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(), Transparency = 1 }, model)
	local spot = Instance.new("Attachment")
	spot.Name = "ItemSpot"
	spot.Position = Vector3.new(0, ChestArena.PlinthHeight, 0)
	spot.Parent = base
	model.PrimaryPart = base
	return model
end

local function makeDisplay(template: Model, index: number, parent: Instance, looks: { LookEntry }): ItemDisplay
	local plinth = template:Clone()
	plinth.Name = `Slot_{string.format("%02d", index)}`
	local pivot = plinth:GetPivot()
	local glow: { BasePart } = {}
	local spot = Vector3.new(0, ChestArena.PlinthHeight, 0)
	for _, d in plinth:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			if d:GetAttribute("MET_RarityColor") == true then
				table.insert(glow, d)
			end
			local obsidian = obsidianOf(d)
			if obsidian then
				table.insert(looks, lookEntry(d, obsidian, ChestArena.RingRadius))
			end
		elseif d:IsA("Attachment") and d.Name == "ItemSpot" then
			spot = pivot:PointToObjectSpace(d.WorldPosition)
		end
	end
	local m = ChestArena.Medallion
	local at = pivot * CFrame.new(spot + Vector3.new(0, 0.5 + ChestArena.ItemHover, 0))
	local disc = part({
		Name = "ItemMedallion",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.14 * m.diameter / 2, m.diameter, m.diameter),
		CFrame = at,
		Material = Enum.Material.Glass,
		Color = ChestArena.Looks.Ice.pedIce,
		Transparency = 1,
		Reflectance = 0.1,
		CastShadow = false,
	}, plinth)
	local rim = part({
		Name = "ItemRim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.09 * m.diameter / 2, m.diameter * 1.08, m.diameter * 1.08),
		CFrame = at,
		Material = Enum.Material.Neon,
		Transparency = 1,
		CastShadow = false,
	}, plinth)
	local gem = part({
		Name = "ItemGem",
		Size = Vector3.new(m.core, m.core, m.core),
		CFrame = at * CFrame.Angles(math.rad(45), 0, math.rad(45)),
		Material = Enum.Material.Neon,
		Transparency = 1,
		CastShadow = false,
	}, plinth)
	local faces: { SurfaceGui } = {}
	local images: { ImageLabel } = {}
	local icons: { Frame } = {}
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local gui = Instance.new("SurfaceGui")
		gui.Name = `Face{face.Name}`
		gui.Face = face
		gui.LightInfluence = 0
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(128, 128)
		gui.Enabled = false
		local image = Instance.new("ImageLabel")
		image.Name = "Image"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(0.8, 0.8)
		image.Position = UDim2.fromScale(0.1, 0.1)
		image.ScaleType = Enum.ScaleType.Fit
		image.Visible = false
		image.Parent = gui
		local icon = Icons.Make(gui, "Flake", {
			Name = "IconHolder",
			Size = UDim2.fromScale(0.7, 0.7),
			Position = UDim2.fromScale(0.15, 0.15),
		})
		icon.Visible = false
		gui.Parent = disc
		table.insert(faces, gui)
		table.insert(images, image)
		table.insert(icons, icon)
	end
	plinth.Parent = parent
	return {
		plinth = plinth,
		glow = glow,
		gem = gem,
		disc = disc,
		rim = rim,
		faces = faces,
		images = images,
		icons = icons,
		content = "Core",
		shown = false,
		spot = spot,
	}
end

-- ===== Coffres =====

local function greyboxChest(rarity: string): Model
	local model = Instance.new("Model")
	model.Name = rarity
	local body = ChestArena.ChestBody[rarity] or ChestArena.ChestBody.Common
	local trimColor = if rarity == "Legendary" or rarity == "Divine" then Color3.fromHex("EFD488") else METAL
	local base = part({
		Name = "Base",
		Size = Vector3.new(4.4, 2.2, 3.0),
		CFrame = CFrame.new(0, 1.1, 0),
		Material = if rarity == "Common" then Enum.Material.Wood else Enum.Material.SmoothPlastic,
		Color = body,
		Reflectance = if rarity == "Common" then 0 else 0.1,
	}, model)
	part({
		Name = "Trim",
		Size = Vector3.new(4.5, 0.3, 3.1),
		CFrame = CFrame.new(0, 2.05, 0),
		Material = Enum.Material.Metal,
		Color = trimColor,
	}, model)
	part({
		Name = "Lock",
		Size = Vector3.new(0.6, 0.7, 0.2),
		CFrame = CFrame.new(0, 1.7, -1.55),
		Material = Enum.Material.Metal,
		Color = trimColor,
	}, model)
	local glow = part({
		Name = "Glow",
		Size = Vector3.new(4.0, 0.08, 2.6),
		CFrame = CFrame.new(0, 2.19, 0),
		Material = Enum.Material.Neon,
		Color = DARK_GLOW,
	}, model)
	glow:SetAttribute("MET_RarityColor", true)
	local light = Instance.new("PointLight")
	light.Name = "LidLight"
	light.Brightness = 0
	light.Range = 8 + 8 * math.clamp((ChestArena.Flash.peak[rarity] or 2) / 6, 0, 1)
	light.Shadows = false
	light.Parent = glow
	glow:SetAttribute("MET_OpenBrightness", 1 + 3 * math.clamp(((ChestArena.Flash.peak[rarity] or 2) - 2) / 4, 0, 1))
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Position = Vector3.new(0, 1.1, 1.5) -- arrière, haut de la caisse (repère de Base, au centre de la caisse)
	hinge.Parent = base
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	local shell = part({
		Name = "LidShell",
		Size = Vector3.new(4.4, 0.9, 3.0),
		CFrame = CFrame.new(0, 2.65, 0),
		Material = base.Material,
		Color = body,
	}, lid)
	part({
		Name = "LidTrim",
		Size = Vector3.new(4.5, 0.25, 3.1),
		CFrame = CFrame.new(0, 2.7, 0),
		Material = Enum.Material.Metal,
		Color = trimColor,
	}, lid)
	if ChestArena.Cycles[rarity] then
		local aura = part({
			Name = "LidAura",
			Size = Vector3.new(1.2, 0.5, 1.2),
			CFrame = CFrame.new(0, 3.3, -0.4) * CFrame.Angles(0, math.rad(45), 0),
			Material = Enum.Material.Neon,
			Color = ChestArena.RarityGlow[rarity],
		}, lid)
		aura:SetAttribute("MET_ColorCycle", rarity)
	end
	lid.PrimaryPart = shell
	lid.WorldPivot = CFrame.new(0, 2.2, 1.5) -- sur la charnière
	lid.Parent = model
	model.PrimaryPart = base
	model.WorldPivot = CFrame.new() -- pivot au sol, au centre, face avant vers -Z
	return model
end

-- Charnière du coffre dans le monde : Attachment `Hinge` (sous Base), sinon `LidHinge` (Markers), sinon pivot du
-- couvercle, sinon pivot du coffre (même règle que rig).
local function hingeWorld(model: Model): CFrame
	local fallback: Attachment? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") then
			if d.Name == "Hinge" then
				return d.WorldCFrame
			elseif d.Name == "LidHinge" and fallback == nil then
				fallback = d
			end
		end
	end
	if fallback then
		return fallback.WorldCFrame
	end
	local lid = model:FindFirstChild("Lid")
	return if lid and lid:IsA("Model") then lid:GetPivot() else model:GetPivot()
end

local CORNERS = {
	Vector3.new(-1, -1, -1),
	Vector3.new(-1, -1, 1),
	Vector3.new(-1, 1, -1),
	Vector3.new(-1, 1, 1),
	Vector3.new(1, -1, -1),
	Vector3.new(1, -1, 1),
	Vector3.new(1, 1, -1),
	Vector3.new(1, 1, 1),
}

-- Coins (repère `frame`) des pièces VISIBLES sous `root` (les Parts invisibles Colliders / Markers sont ignorées).
local function visibleCorners(root: Instance, frame: CFrame, out: { Vector3 }): { Vector3 }
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local half = d.Size / 2
			for _, c in CORNERS do
				table.insert(out, frame:PointToObjectSpace(d.CFrame:PointToWorldSpace(half * c)))
			end
		end
	end
	return out
end

-- Mesures du coffre posé au pivot (repère du pivot) : boîte des pièces visibles (couvercle fermé) et balayage du
-- couvercle sur toute son ouverture, dépassement de l'OutBack compris (Config.ChestFit, ChestArenaRules.LidSweep).
local function measure(model: Model): (Types.ChestMetrics, Vector3)
	local pivot = model:GetPivot()
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, p in visibleCorners(model, pivot, {}) do
		lo = lo:Min(p)
		hi = hi:Max(p)
	end
	if lo.X > hi.X then
		lo, hi = Vector3.zero, Vector3.zero
	end
	local hinge = hingeWorld(model)
	local hingeLocal = pivot:ToObjectSpace(CFrame.new(hinge.Position) * pivot.Rotation)
	local lid = model:FindFirstChild("Lid")
	local corners = if lid then visibleCorners(lid, pivot * hingeLocal, {}) else {}
	local fit = ChestArena.ChestFit
	local reach, top, bottom, back =
		ChestArenaRules.LidSweep(hingeLocal, corners, ChestArenaMotion.LidOpenDeg * fit.lidOvershoot, fit.sweepSteps)
	local size = hi - lo
	return {
		size = size,
		reach = reach,
		top = math.max(top, hi.Y),
		bottom = if #corners > 0 then bottom else hi.Y,
		back = if #corners > 0 then math.max(back, hi.Z) else hi.Z,
		scale = 1, -- posé par ArenaScene.Chest (mise à l'échelle de sécurité appliquée)
	},
		(lo + hi) / 2
end

local function rig(model: Model, rarity: string, source: "Skin" | "Kit" | "Greybox"): ChestRig
	local pivot = model:GetPivot()
	local hinge: Attachment? = nil
	local glow: { BasePart } = {}
	local cycles: { BasePart } = {}
	local cycleKeys: { string } = {}
	local lidLight: PointLight? = nil
	local burst = Vector3.new(0, 2.6, 0)
	local metrics, boxCenter = measure(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			local isGlow = d.Name == "Glow" or string.sub(d.Name, -5) == "_Glow"
			if isGlow then
				table.insert(glow, d)
			end
			local cycle = d:GetAttribute("MET_ColorCycle")
			if cycle ~= nil then
				table.insert(cycles, d)
				table.insert(cycleKeys, if typeof(cycle) == "string" then cycle else rarity)
			end
		elseif d:IsA("Attachment") then
			if d.Name == "Hinge" or (hinge == nil and d.Name == "LidHinge") then
				hinge = d
			elseif d.Name == "Burst" or d.Name == "GlowCenter" then
				burst = pivot:PointToObjectSpace(d.WorldPosition)
			end
		elseif d:IsA("PointLight") and d.Name == "LidLight" then
			lidLight = d
		end
	end
	local lidInstance = model:FindFirstChild("Lid")
	local lid: Model? = if lidInstance and lidInstance:IsA("Model") then lidInstance else nil
	local hingeAt = if hinge then hinge.WorldCFrame else (if lid then lid:GetPivot() else pivot)
	local hingeLocal = pivot:ToObjectSpace(CFrame.new(hingeAt.Position) * pivot.Rotation)
	local lidRestLocal = if lid then (pivot * hingeLocal):ToObjectSpace(lid:GetPivot()) else CFrame.new()
	local openBrightness = 2
	-- (Play du 2026-12-11 : une locale `source` masquait le paramètre `source` du même nom : la source rendue était
	-- la pièce Glow. Nom distinct.)
	local lightHolder: Instance? = if lidLight then lidLight.Parent else nil
	local value = (if lidLight then lidLight:GetAttribute("MET_OpenBrightness") else nil)
		or (if lightHolder then lightHolder:GetAttribute("MET_OpenBrightness") else nil)
	if typeof(value) == "number" then
		openBrightness = value
	end
	-- Lueur éteinte au repos (la couleur n'apparaît qu'à l'ouverture, Art Bible §47.1).
	for _, g in glow do
		g.Color = DARK_GLOW
	end
	if lidLight then
		lidLight.Brightness = 0
	end
	-- Parts invisibles inutiles dans l'arène (repères déjà lus, collisions coupées) : retirées pour que l'aura
	-- (Highlight du modèle) ne dessine jamais leur boîte.
	for _, name in { "Colliders", "Markers" } do
		local child = model:FindFirstChild(name)
		if child then
			child:Destroy()
		end
	end
	return {
		model = model,
		rarity = rarity,
		source = source,
		lid = lid,
		hingeLocal = hingeLocal,
		lidRestLocal = lidRestLocal,
		glow = glow,
		lidLight = lidLight,
		openBrightness = openBrightness,
		cycles = cycles,
		cycleKeys = cycleKeys,
		burst = burst,
		boxCenter = boxCenter,
		metrics = metrics,
	}
end

-- ===== Construction =====

local function emitter(parent: Instance, name: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = SPARKLE
	e.Rate = 0
	e.Enabled = true
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(8, 14)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 3
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = parent
	return e
end

local function build(): Scene
	local root = Instance.new("Model")
	root.Name = "MET_ChestArena"
	local origin: CFrame = ChestArena.HiddenOrigin
	local s = {
		looks = {} :: { LookEntry },
		rarityParts = {} :: { BasePart },
		rarityLights = {} :: { Light },
		ambientLights = {} :: { Light },
	}
	local folder = assets()
	local caveTemplate = if folder then folder:FindFirstChild(ChestArena.Assets.Cave) else nil
	local greybox = caveTemplate == nil or not caveTemplate:IsA("Model")
	local cave: Model
	local halo: Animated? = nil
	local floats: { Animated } = {}
	local localMarkers: { [string]: CFrame }
	if not greybox then
		cave = (caveTemplate :: Model):Clone()
		cave:PivotTo(CFrame.new())
		localMarkers = readMarkers(cave, CFrame.new())
		cave.Parent = root
		halo, floats = adoptArtCave(cave, s)
	else
		local h: Animated
		cave, h, floats = buildGreyboxCave(root, s)
		halo = h
		localMarkers = readMarkers(nil, CFrame.new())
		buildGreyboxLights(cave, localMarkers, s)
	end
	local fovs = {
		Start = fov(if greybox then nil else cave, "CameraStartFov", ChestArena.Fov.Start),
		Chest = fov(if greybox then nil else cave, "CameraChestFov", ChestArena.Fov.Chest),
		Zoom = fov(if greybox then nil else cave, "CameraZoomFov", ChestArena.Fov.Zoom),
	}
	-- Socles et objets (N clones du même socle).
	local plinthTemplate = if folder then folder:FindFirstChild(ChestArena.Assets.Plinth) else nil
	local template: Model = if plinthTemplate and plinthTemplate:IsA("Model")
		then plinthTemplate:Clone()
		else greyboxPlinth()
	template:PivotTo(CFrame.new())
	local wheel = Instance.new("Folder")
	wheel.Name = "Wheel"
	wheel.Parent = root
	local slots: { ItemDisplay } = {}
	for index = 1, ChestArena.SlotCount do
		table.insert(slots, makeDisplay(template, index, wheel, s.looks))
	end
	template:Destroy()
	-- Effets : Part invisible déplacée sur l'objet gagné (émetteur, éclair, lumière de l'objet), rayons réutilisés.
	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	fx.Parent = root
	local fxPart = part({ Name = "FxCenter", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, fx)
	local burstEmitter = emitter(fxPart, "Burst")
	local flash = Instance.new("PointLight")
	flash.Name = "Flash"
	flash.Brightness = 0
	flash.Range = 30
	flash.Shadows = false
	flash.Parent = fxPart
	local winnerLight = Instance.new("PointLight")
	winnerLight.Name = "WinnerLight"
	winnerLight.Brightness = 0
	winnerLight.Range = 10
	winnerLight.Shadows = false
	winnerLight.Parent = fxPart
	local chestFx = part({ Name = "ChestFx", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, fx)
	local chestAttachment = Instance.new("Attachment")
	chestAttachment.Name = "LidSpark"
	chestAttachment.Parent = chestFx
	local chestEmitter = emitter(chestAttachment, "LidSpark")
	chestEmitter.Speed = NumberRange.new(4, 9)
	chestEmitter.SpreadAngle = Vector2.new(35, 35)
	chestEmitter.EmissionDirection = Enum.NormalId.Top
	local rays: { BasePart } = {}
	for index = 1, ChestArena.MaxRays do
		table.insert(
			rays,
			part({
				Name = `Ray{index}`,
				Size = Vector3.new(0.22, 0.22, 1),
				Material = Enum.Material.Neon,
				Transparency = 1,
			}, fx)
		)
	end
	-- Poussière de givre (2 émetteurs, débit faible).
	local dust: { ParticleEmitter } = {}
	for _, name in { "DustEmitter_1", "DustEmitter_2" } do
		local at = localMarkers[name] or CFrame.new()
		local holder = part({ Name = name, Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = at }, fx)
		local e = emitter(holder, "Frost")
		e.Speed = NumberRange.new(0.2, 0.4)
		e.Lifetime = NumberRange.new(4, 6)
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.LightEmission = 0.6
		e.Drag = 0
		e.Acceleration = Vector3.new(0, -0.2, 0)
		e.Enabled = false
		e.Rate = ChestArena.Particles.dustRate
		table.insert(dust, e)
	end
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "MET_ChestArenaGrade"
	grade.Contrast = ChestArena.Lighting.GradeContrast
	grade.Saturation = ChestArena.Lighting.GradeSaturation
	grade.Enabled = true
	-- Placement : tout le modèle passe à HiddenOrigin (repères recalculés dans le monde).
	root.WorldPivot = CFrame.new() -- tout a été construit autour de l'origine : pivot explicite (aucune boîte englobante)
	root:PivotTo(origin)
	if halo then
		halo.rest = halo.target:GetPivot()
	end
	for _, f in floats do
		f.rest = f.target:GetPivot()
	end
	local markers: { [string]: CFrame } = {}
	for name, value in localMarkers do
		markers[name] = origin * value
	end
	local chestHome = origin * CFrame.new(0, -60, 0)
	-- Ordre de l'onde d'obsidienne : distance de chaque pièce au coffre (repère ChestSpot), une fois pour toutes.
	local chestAt = (markers.ChestSpot or origin).Position
	for _, entry in s.looks do
		local at = worldPosition(entry.target)
		entry.distance = entry.fixed or (if at then (at - chestAt).Magnitude else 0)
	end
	local lookOrder = table.clone(s.looks)
	table.sort(lookOrder, function(a, b)
		return a.distance < b.distance
	end)
	return {
		root = root,
		greybox = greybox,
		origin = origin,
		markers = markers,
		fov = fovs,
		slots = slots,
		chests = {},
		chestHome = chestHome,
		rarityParts = s.rarityParts,
		rarityLights = s.rarityLights,
		looks = s.looks,
		ambientLights = s.ambientLights,
		halo = halo,
		floats = floats,
		rays = rays,
		fxPart = fxPart,
		burstEmitter = burstEmitter,
		chestEmitter = chestEmitter,
		chestEmitterAttachment = chestAttachment,
		dust = dust,
		flash = flash,
		winnerLight = winnerLight,
		grade = grade,
		look = "Ice",
		lookOrder = lookOrder,
		spreadLook = "Ice",
		spreadCursor = #lookOrder,
		hero = nil,
	}
end

-- ===== API =====

-- L'arène (construite à la première demande). Erreur rattrapée par l'appelant.
function ArenaScene.Get(): Scene
	local current = scene
	if current and current.root ~= nil then
		return current
	end
	local created = build()
	scene = created
	return created
end

function ArenaScene.IsBuilt(): boolean
	return scene ~= nil
end

-- Modèle du coffre d'une rareté : peau du coffre acheté (MET_Assets.RarityChests.<Rareté>, DEC-160 point 6), sinon
-- ancien kit de l'arène (MET_Assets.ChestArena.Chests.<Rareté>), sinon nil (coffre procédural).
local function chestTemplate(rarity: string): (Model?, "Skin" | "Kit" | "Greybox")
	local root = ReplicatedStorage:FindFirstChild(ChestArena.Assets.Root)
	local skins = if root then root:FindFirstChild(ChestArena.Assets.RarityChests) else nil
	local skin = if skins then skins:FindFirstChild(rarity) else nil
	if skin and skin:IsA("Model") then
		return skin, "Skin"
	end
	local folder = assets()
	local kit = if folder then folder:FindFirstChild(ChestArena.Assets.Chests) else nil
	local template = if kit then kit:FindFirstChild(rarity) else nil
	if template and template:IsA("Model") then
		return template, "Kit"
	end
	return nil, "Greybox"
end

local warned: { [string]: boolean } = {}

-- Coffre d'une rareté (cloné une fois, puis réutilisé), rangé hors champ. Pose : pivot au sol sur ChestSpot. Taille :
-- celle de l'Art, sauf si la caisse ou le couvercle ouvert sortait de Config.ChestFit (socles du cercle, cadre de la
-- caméra) : mise à l'échelle de sécurité (avertissement une fois en Studio).
function ArenaScene.Chest(s: Scene, rarity: string): ChestRig
	local existing = s.chests[rarity]
	if existing then
		return existing
	end
	local template, source = chestTemplate(rarity)
	local model: Model = if template then template:Clone() else greyboxChest(rarity)
	model.Name = `Chest_{rarity}`
	model:PivotTo(CFrame.new())
	-- Matières remplacées sur le CLONE seulement (Config.SkinOverrides, attribut MET_Key de la finition) : nacre
	-- du Divin brûlée en blanc au gros plan (Play 2 du 2026-12-11).
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local key = d:GetAttribute("MET_Key")
			local override = if typeof(key) == "string" then ChestArena.SkinOverrides[key] else nil
			if override then
				local was = d.Material
				if
					was == Enum.Material.Metal
					or was == Enum.Material.Foil
					or was == Enum.Material.DiamondPlate
					or was == Enum.Material.CorrodedMetal
				then
					d:SetAttribute("MET_WasMetal", true)
				end
				d.Color = override.color
				d.Material = override.material
				d.Reflectance = override.reflectance
			end
		end
	end
	local first = measure(model)
	local k = ChestArenaRules.ChestFitScale(first.size, first.reach, first.top)
	local applied = 1
	if k < 0.999 then
		pcall(function()
			local before = model:GetScale()
			model:ScaleTo(before * k)
			applied = model:GetScale() / before
		end)
	end
	local r = rig(model, rarity, source)
	local m = r.metrics
	m.scale = applied
	-- Lumière du lit du coffre : facteur de la brillance (nacre du Divin brûlée en blanc au Play du 2026-12-11).
	local spec = ChestArena.Aura[rarity]
	local lidFactor = if spec then spec.lidLight else nil
	if lidFactor then
		r.openBrightness *= lidFactor
	end
	if RunService:IsStudio() and not warned[rarity] then
		local fit = ChestArena.ChestFit
		local reach = math.max(m.reach, math.sqrt((m.size.X / 2) ^ 2 + (m.size.Z / 2) ^ 2))
		if k < 0.999 or reach > fit.maxReach + 0.01 or m.bottom < fit.minBottom then
			warned[rarity] = true
			warn(
				`[ChestArena] coffre {rarity} ({source}) : échelle {string.format("%.2f", m.scale)}, portée `
					.. `{string.format("%.2f", reach)} (max {fit.maxReach}), haut {string.format("%.2f", m.top)}, `
					.. `bas du couvercle {string.format("%.2f", m.bottom)} (min {fit.minBottom})`
			)
		end
	end
	model:PivotTo(s.chestHome)
	model.Parent = s.root
	s.chests[rarity] = r
	return r
end

-- Lueur du coffre : éteinte (level 0) ou allumée de la couleur donnée (level 0..1 de MET_OpenBrightness).
function ArenaScene.LightChest(r: ChestRig, color: Color3?, level: number)
	local on = color ~= nil and level > 0
	for _, g in r.glow do
		g.Color = if on then color :: Color3 else DARK_GLOW
	end
	local light = r.lidLight
	if light then
		light.Brightness = if on then r.openBrightness * math.clamp(level, 0, 1) else 0
		if on then
			light.Color = color :: Color3
		end
	end
end

local function lookColors(s: Scene, look: ArenaLook)
	local colors: LookColors = if look == "Obsidian" then ChestArena.Looks.Obsidian else ChestArena.Looks.Ice
	s.grade.TintColor = colors.grade
	for _, e in s.dust do
		e.Color = ColorSequence.new(colors.dust)
	end
	s.look = look
end

function ArenaScene.SetLook(s: Scene, look: ArenaLook)
	for _, entry in s.looks do
		applyState(entry.target, if look == "Obsidian" then entry.obsidian else entry.ice)
	end
	lookColors(s, look)
	s.spreadLook = look
	s.spreadCursor = #s.lookOrder
end

-- Onde de look (7e marche, DEC-160) : chaque pièce à moins de `radius` studs du coffre prend le look `look`, dans
-- l'ordre des distances ; seules les pièces nouvellement atteintes sont écrites (aucun travail inutile par image).
function ArenaScene.SpreadLook(s: Scene, look: ArenaLook, radius: number)
	if look ~= s.spreadLook then
		s.spreadLook = look
		s.spreadCursor = 0
	end
	local order = s.lookOrder
	local cursor = s.spreadCursor
	while cursor < #order and order[cursor + 1].distance <= radius do
		cursor += 1
		local entry = order[cursor]
		applyState(entry.target, if look == "Obsidian" then entry.obsidian else entry.ice)
	end
	s.spreadCursor = cursor
	if s.look ~= look and (cursor >= #order or radius >= ChestArena.Climb.waveRadius) then
		lookColors(s, look)
	end
end

-- Rayon qui couvre toute la grotte (fin de l'onde).
function ArenaScene.LookRadius(s: Scene): number
	local last = s.lookOrder[#s.lookOrder]
	return if last then last.distance + 1 else 0
end

function ArenaScene.SetRarityColor(s: Scene, color: Color3)
	-- Pièces Neon : luminance retenue (planche du 2026-12-11 : le Bloom brûlait l'anneau et les runes en blanc).
	local neon = ChestArenaRules.NeonColor(color)
	for _, p in s.rarityParts do
		p.Color = neon
	end
	for _, light in s.rarityLights do
		light.Color = color
	end
end

-- Objet d'une place (caché jusqu'à sa sortie du coffre) : faces du médaillon (image, sinon icône connue, sinon le cœur
-- seul, ChestArenaRules.MedallionFace), couleur de départ.
function ArenaScene.SetItem(display: ItemDisplay, item: Types.ArenaItem, color: Color3)
	local content, value = ChestArenaRules.MedallionFace(item, Icons.Has)
	display.content = content
	for index in display.faces do
		local image = display.images[index]
		local icon = display.icons[index]
		image.Visible = content == "Image"
		icon.Visible = content == "Icon"
		if content == "Image" then
			image.Image = value :: string
		elseif content == "Icon" then
			Icons.Set(icon, value)
		end
	end
	ArenaScene.ShowItem(display, false)
	ArenaScene.TintItem(display, color, 0)
end

-- Médaillon visible ou caché (écrit seulement au changement).
function ArenaScene.ShowItem(display: ItemDisplay, visible: boolean)
	if display.shown == visible then
		return
	end
	display.shown = visible
	local withFace = visible and display.content ~= "Core"
	for _, gui in display.faces do
		gui.Enabled = withFace
	end
	if not visible then
		display.disc.Transparency = 1
		display.rim.Transparency = 1
		display.gem.Transparency = 1
	end
end

-- Couleur et pâleur (`fade` 0..1 : socles dépassés, autres objets à la plongée) : liseré et cœur de la couleur
-- (luminance retenue, ChestArenaRules.NeonColor), glace légèrement teintée.
function ArenaScene.TintItem(display: ItemDisplay, color: Color3, fade: number)
	for _, g in display.glow do
		g.Color = ChestArenaRules.NeonColor(color)
		g.Transparency = fade
	end
	local m = ChestArena.Medallion
	local neon = ChestArenaRules.NeonColor(color)
	display.rim.Color = neon
	display.gem.Color = neon
	display.disc.Color = ChestArena.Looks.Ice.pedIce:Lerp(color, m.tint)
	if display.shown then
		display.disc.Transparency = 0.2 + 0.6 * fade
		display.rim.Transparency = 0.1 + 0.8 * fade
		display.gem.Transparency = if display.content == "Core" then 0.1 + 0.8 * fade else 1
	end
end

-- Pose le médaillon : centre `at`, face tournée vers `eye` (lacet seulement) avec un balancement de `swayDeg`,
-- diamètre × `scale` (vol depuis le coffre).
function ArenaScene.PlaceItem(display: ItemDisplay, at: Vector3, eye: Vector3, swayDeg: number, scale: number)
	local flat = Vector3.new(eye.X, at.Y, eye.Z)
	local face = if (flat - at).Magnitude > 1e-3 then CFrame.lookAt(at, flat) else CFrame.new(at)
	local cf = face * CFrame.Angles(0, math.rad(swayDeg) + math.pi / 2, 0)
	local m = ChestArena.Medallion
	local d = m.diameter * math.clamp(scale, 0.05, 1.5)
	local discSize = Vector3.new(0.14 * d / 2, d, d)
	if (display.disc.Size - discSize).Magnitude > 0.01 then
		display.disc.Size = discSize
		display.rim.Size = Vector3.new(0.09 * d / 2, d * 1.08, d * 1.08)
		local core = m.core * math.clamp(scale, 0.05, 1.5)
		display.gem.Size = Vector3.new(core, core, core)
	end
	display.disc.CFrame = cf
	display.rim.CFrame = cf
	display.gem.CFrame = CFrame.new(at) * CFrame.Angles(math.rad(45), math.rad(swayDeg * 2), math.rad(45))
end

function ArenaScene.SetLowQuality(s: Scene, low: boolean)
	for _, light in s.ambientLights do
		light.Enabled = not low
	end
end

-- ===== Objet gagné en 3D =====

local function quiet(model: Instance)
	for _, d in model:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("ModuleScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
end

local function medallion(item: Types.ArenaItem, color: Color3): (BasePart, BasePart, BasePart?)
	-- Disque de glace (l'axe d'un cylindre Roblox est X : les deux faces regardent ±X), image sur chaque face.
	local holder = Instance.new("Folder")
	local disc = part({
		Name = "HeroMedallion",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.16, 2, 2),
		Material = Enum.Material.Glass,
		Color = ChestArena.Looks.Ice.pedIce,
		Transparency = 0.15,
		Reflectance = 0.1,
	}, holder)
	disc.Parent = nil
	holder:Destroy()
	-- Glace teintée de la rareté, liseré Neon (luminance retenue) : même médaillon que sur les socles.
	disc.Color = ChestArena.Looks.Ice.pedIce:Lerp(color, ChestArena.Medallion.tint)
	local neon = ChestArenaRules.NeonColor(color)
	local rim = part({
		Name = "HeroRim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.1, 2.15, 2.15),
		Material = Enum.Material.Neon,
		Color = neon,
	}, disc)
	local content, value = ChestArenaRules.MedallionFace(item, Icons.Has)
	local core: BasePart? = nil
	if content == "Core" then
		-- Ni image ni icône connue : cœur lumineux de la rareté (jamais le paquet cadeau générique).
		core = part({
			Name = "HeroCore",
			Size = Vector3.new(0.5, 0.5, 0.5),
			Material = Enum.Material.Neon,
			Color = neon,
		}, disc)
	end
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		if content == "Core" then
			break
		end
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.LightInfluence = 0
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(256, 256)
		gui.Parent = disc
		if content == "Image" then
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency = 1
			image.Size = UDim2.fromScale(0.8, 0.8)
			image.Position = UDim2.fromScale(0.1, 0.1)
			image.ScaleType = Enum.ScaleType.Fit
			image.Image = value :: string
			image.Parent = gui
		else
			Icons.Make(gui, value, {
				Name = "Icon",
				Size = UDim2.fromScale(0.7, 0.7),
				Position = UDim2.fromScale(0.15, 0.15),
			})
		end
	end
	return disc, rim, core
end

-- Objet gagné en 3D (un seul à la fois ; l'ancien est détruit). Modèle de l'Art s'il existe, sinon médaillon.
function ArenaScene.Hero(s: Scene, item: Types.ArenaItem, color: Color3): Hero
	ArenaScene.HideHero(s)
	local folder = ReplicatedStorage:FindFirstChild(ChestArena.Assets.Root)
	local collection = if folder then folder:FindFirstChild(ChestArena.Assets.Collection) else nil
	local id = item.id
	local template = if collection and typeof(id) == "string"
		then collection:FindFirstChild(StationDecorRules.CollectionAssetName(id))
		else nil
	local hero: Hero
	if template and template:IsA("Model") then
		local model = template:Clone()
		quiet(model)
		model:PivotTo(CFrame.new())
		local box, size = model:GetBoundingBox()
		hero = {
			root = model,
			model = model,
			medallion = nil,
			rim = nil,
			core = nil,
			extent = math.max(size.X, size.Y, size.Z, 0.1),
			center = box,
			size = 0,
			id = id,
		}
	else
		local disc, rim, core = medallion(item, color)
		hero = {
			root = disc,
			model = nil,
			medallion = disc,
			rim = rim,
			core = core,
			extent = 2,
			center = CFrame.new(),
			size = 0,
			id = id,
		}
	end
	hero.root.Parent = s.root
	s.hero = hero
	return hero
end

-- Pose l'objet gagné : centre de sa boîte en `cframe`, plus grande dimension = `size` studs (mise à l'échelle
-- seulement quand la taille change de plus de 2 % : ScaleTo n'est pas appelé à chaque image).
function ArenaScene.PlaceHero(hero: Hero, cframe: CFrame, size: number)
	local model = hero.model
	local disc = hero.medallion
	if math.abs(size - hero.size) > 0.02 * math.max(size, 0.1) then
		hero.size = size
		if model then
			pcall(function()
				model:ScaleTo(size / hero.extent)
			end)
		elseif disc then
			disc.Size = Vector3.new(0.16 * size / 2, size, size)
			local rim = hero.rim
			if rim then
				rim.Size = Vector3.new(0.1 * size / 2, size * 1.075, size * 1.075)
			end
			local core = hero.core
			if core then
				local c = size * ChestArena.Medallion.core / ChestArena.Medallion.diameter
				core.Size = Vector3.new(c, c, c)
			end
		end
	end
	if model then
		local scale = model:GetScale()
		local center = hero.center
		local offset = CFrame.new(center.Position * scale) * center.Rotation
		model:PivotTo(cframe * offset:Inverse())
	elseif disc then
		-- Le disque regarde la caméra de face (axe X du cylindre = axe de visée).
		disc.CFrame = cframe * CFrame.Angles(0, math.pi / 2, 0)
		local rim = hero.rim
		if rim then
			rim.CFrame = disc.CFrame
		end
		local core = hero.core
		if core then
			core.CFrame = cframe * CFrame.Angles(math.rad(45), 0, math.rad(45))
		end
	end
end

function ArenaScene.HideHero(s: Scene)
	local hero = s.hero
	if hero then
		hero.root:Destroy()
		s.hero = nil
	end
end

-- Affiche l'arène (Workspace) et son étalonnage (sous la caméra), ou la range (Parent = nil, rien n'est détruit).
function ArenaScene.Show(s: Scene, camera: Camera?)
	s.root.Parent = Workspace
	s.grade.Parent = camera
end

function ArenaScene.Hide(s: Scene)
	for _, e in s.dust do
		e.Enabled = false
		e:Clear()
	end
	s.burstEmitter:Clear()
	s.chestEmitter:Clear()
	s.flash.Brightness = 0
	s.winnerLight.Brightness = 0
	for _, ray in s.rays do
		ray.Transparency = 1
	end
	for _, r in s.chests do
		r.model:PivotTo(s.chestHome)
	end
	ArenaScene.HideHero(s)
	s.grade.Parent = nil
	s.root.Parent = nil
end

return ArenaScene
