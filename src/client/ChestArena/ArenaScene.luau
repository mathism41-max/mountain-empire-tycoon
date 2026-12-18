--!strict
-- ArenaScene : construit UNE seule fois l'arène 3D des coffres (DEC-133) côté client, depuis les modèles de l'Art (ReplicatedStorage.MET_Assets.ChestArena) ou, à défaut, en greybox (Parts simples aux bonnes tailles et couleurs), puis la réutilise à chaque ouverture : look glace / obsidienne, couleur du palier (pièces de rareté, lumières, parois teintées : DEC-188), coffres par rareté, lumière par en dessous, poussière de givre, objet gagné en 3D (Hero : modèle de la Collection, ou médaillon de glace de repli) ; séquence C : sommet au-dessus des nuages et ses portes, construit à la demande et détruit à la fin. Propriétaire : lead-luau-developer.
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
local RarityFx = require(Shared:WaitForChild("Config"):WaitForChild("RarityFx"))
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
	-- Pièces repeintes à chaque palier (Config.ChestFinishes) et leur finition d'origine.
	finish: { { part: BasePart, key: string, color: Color3, material: Enum.Material, reflectance: number } },
	finishRarity: string,
}

export type Animated = { target: PVInstance, rest: CFrame } -- pièce ou modèle animé (éclats flottants)

-- Paroi de la grotte qui prend la couleur du palier (DEC-188 point 3 : une couleur domine l'écran) : couleur du look en
-- cours (notée par SetLook), mélangée à la couleur du palier par TintWalls.
export type Wall = { part: BasePart, base: Color3 }

-- Porte du sommet (séquence C) : cadre fixe, battant qui pivote sur sa charnière, liseré Neon de la couleur, numéro.
export type Door = {
	model: Model,
	rest: CFrame, -- pivot du cadre, porte sortie (monde)
	panel: BasePart,
	panelRest: CFrame, -- battant fermé, dans le repère de la charnière
	hinge: CFrame, -- charnière dans le repère du pivot du cadre
	rim: { BasePart },
	light: PointLight,
	center: CFrame, -- centre de l'ouverture (monde, porte sortie)
}

-- Sommet au-dessus des nuages (séquence C) : construit à la demande, DÉTRUIT à la fin de la scène (Hide).
export type Summit = {
	root: Model,
	spot: CFrame, -- repère du coffre (monde), face vers la caméra (-Z)
	doors: { Door },
	clouds: ParticleEmitter,
	puffs: { BasePart },
}

export type Scene = {
	root: Model,
	greybox: boolean,
	origin: CFrame,
	markers: { [string]: CFrame }, -- repères dans le MONDE (après placement)
	fov: { Start: number, Chest: number, Zoom: number },
	chests: { [string]: ChestRig },
	chestHome: CFrame, -- pivot des coffres rangés (hors champ)
	rarityParts: { BasePart },
	rarityLights: { Light },
	looks: { LookEntry },
	walls: { Wall },
	wallKey: string, -- dernière teinte écrite (aucune écriture inutile)
	ambientLights: { Light },
	floats: { Animated },
	fxPart: BasePart, -- Part invisible qui porte la lumière par en dessous (sous le coffre, puis sous l'objet)
	chestEmitter: ParticleEmitter,
	chestEmitterAttachment: Attachment,
	dust: { ParticleEmitter },
	flash: PointLight, -- lumière par en dessous, couleur du palier (jamais blanche, jamais en bulle qui grossit)
	winnerLight: PointLight,
	-- Lumière douce devant le coffre (Play du 16/12 : coffre noir au début de la montée). Brillance posée par le
	-- contrôleur ; aucune ombre.
	keyLight: PointLight,
	grade: ColorCorrectionEffect,
	look: ArenaLook,
	hero: Hero?,
	summit: Summit?,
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
): (Model, { Animated })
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
	return cave, floats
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
	table.insert(s.rarityLights, point("HaloLight", Vector3.new(0, 10.5, 13.5), nil, nil, 3, 24)) -- couleur du palier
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
): { Animated }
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
	-- Halo de l'Art (anneau lumineux derrière le coffre) : caché (DEC-188 point 9 : plus de halo ni de bulle de lumière).
	-- La grotte A de l'Art livre le halo en pièces séparées (HaloRunes, HaloGold, HaloGoldGlow, HaloRarity) et non dans
	-- un dossier « Halo » : tout ce dont le nom commence par « Halo » est caché (Play du 16/12 : cadre à runes resté).
	local function hide(d: Instance)
		if d:IsA("BasePart") then
			d.Transparency = 1
			local at = table.find(s.rarityParts, d)
			if at then
				table.remove(s.rarityParts, at)
			end
			-- Sorti aussi des looks : SetLook rendrait sinon sa transparence d'origine.
			for index = #s.looks, 1, -1 do
				if s.looks[index].target == d then
					table.remove(s.looks, index)
				end
			end
		end
	end
	for _, d in cave:GetDescendants() do
		if string.sub(d.Name, 1, 4) == "Halo" then
			hide(d)
			for _, inner in d:GetDescendants() do
				hide(inner)
			end
		end
	end
	local floats: { Animated } = {}
	for _, name in { "FloatA", "FloatB" } do
		local f = cave:FindFirstChild(name, true)
		if f and f:IsA("PVInstance") then
			table.insert(floats, { target = f, rest = f:GetPivot() })
		end
	end
	return floats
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
	local rank = ChestArenaRules.Rank(rarity)
	light.Range = 8 + rank
	light.Shadows = false
	light.Parent = glow
	glow:SetAttribute("MET_OpenBrightness", 1 + 0.25 * rank)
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
	local finish = {}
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
			local fkey = d:GetAttribute("MET_Key")
			if typeof(fkey) == "string" and (fkey == "Iron" or fkey == "Brass" or fkey == "Timber") then
				table.insert(
					finish,
					{ part = d, key = fkey, color = d.Color, material = d.Material, reflectance = d.Reflectance }
				)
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
		finish = finish,
		finishRarity = "",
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

-- Parois teintées par le palier : toutes les pièces visibles de la grotte, sauf celles de la couleur de rareté (Neon de
-- l'Art, déjà teintées par SetRarityColor) et les repères invisibles.
local function collectWalls(cave: Instance, rarityParts: { BasePart }): { Wall }
	local skip: { [BasePart]: boolean } = {}
	for _, p in rarityParts do
		skip[p] = true
	end
	local walls: { Wall } = {}
	for _, d in cave:GetDescendants() do
		if d:IsA("BasePart") and not skip[d] and d.Transparency < 1 then
			local parentName = if d.Parent then d.Parent.Name else ""
			if parentName ~= "Markers" and d.Name ~= "Markers" then
				table.insert(walls, { part = d, base = d.Color })
			end
		end
	end
	return walls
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
	local floats: { Animated } = {}
	local localMarkers: { [string]: CFrame }
	if not greybox then
		cave = (caveTemplate :: Model):Clone()
		cave:PivotTo(CFrame.new())
		localMarkers = readMarkers(cave, CFrame.new())
		cave.Parent = root
		floats = adoptArtCave(cave, s)
	else
		cave, floats = buildGreyboxCave(root, s)
		localMarkers = readMarkers(nil, CFrame.new())
		buildGreyboxLights(cave, localMarkers, s)
	end
	local fovs = {
		Start = fov(if greybox then nil else cave, "CameraStartFov", ChestArena.Fov.Start),
		Chest = fov(if greybox then nil else cave, "CameraChestFov", ChestArena.Fov.Chest),
		Zoom = fov(if greybox then nil else cave, "CameraZoomFov", ChestArena.Fov.Zoom),
	}
	local walls = collectWalls(cave, s.rarityParts)
	-- Effets : Part invisible qui porte la lumière par en dessous (sous le coffre, puis sous l'objet).
	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	fx.Parent = root
	local fxPart = part({ Name = "FxCenter", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, fx)
	local flash = Instance.new("PointLight")
	flash.Name = "UnderLight"
	flash.Brightness = 0
	flash.Range = 14
	flash.Shadows = false
	flash.Parent = fxPart
	local winnerLight = Instance.new("PointLight")
	winnerLight.Name = "WinnerLight"
	winnerLight.Brightness = 0
	winnerLight.Range = 10
	winnerLight.Shadows = false
	winnerLight.Parent = fxPart
	local keyAt = (localMarkers.ChestSpot or CFrame.new()) * CFrame.new(0, 3.2, -4.5)
	local keyPart = part({ Name = "ChestKey", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CFrame = keyAt }, fx)
	local keyLight = Instance.new("PointLight")
	keyLight.Name = "ChestKeyLight"
	keyLight.Brightness = 0
	keyLight.Range = 9
	keyLight.Shadows = false
	keyLight.Parent = keyPart
	local chestFx = part({ Name = "ChestFx", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, fx)
	local chestAttachment = Instance.new("Attachment")
	chestAttachment.Name = "LidSpark"
	chestAttachment.Parent = chestFx
	local chestEmitter = emitter(chestAttachment, "LidSpark")
	chestEmitter.Speed = NumberRange.new(4, 9)
	chestEmitter.SpreadAngle = Vector2.new(35, 35)
	chestEmitter.EmissionDirection = Enum.NormalId.Top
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
	for _, f in floats do
		f.rest = f.target:GetPivot()
	end
	local markers: { [string]: CFrame } = {}
	for name, value in localMarkers do
		markers[name] = origin * value
	end
	local chestHome = origin * CFrame.new(0, -60, 0)
	return {
		root = root,
		greybox = greybox,
		origin = origin,
		markers = markers,
		fov = fovs,
		chests = {},
		chestHome = chestHome,
		rarityParts = s.rarityParts,
		rarityLights = s.rarityLights,
		looks = s.looks,
		walls = walls,
		wallKey = "",
		ambientLights = s.ambientLights,
		floats = floats,
		fxPart = fxPart,
		chestEmitter = chestEmitter,
		chestEmitterAttachment = chestAttachment,
		dust = dust,
		flash = flash,
		winnerLight = winnerLight,
		keyLight = keyLight,
		grade = grade,
		look = "Ice",
		hero = nil,
		summit = nil,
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

-- Finition du coffre selon la rareté atteinte (le coffre s'embellit à chaque palier, Mathis 17/12) ; une rareté sans
-- entrée dans Config.ChestFinishes rend la finition d'origine. N'écrit que si la rareté change.
function ArenaScene.ChestFinish(r: ChestRig, rarity: string)
	if r.finishRarity == rarity then
		return
	end
	r.finishRarity = rarity
	local set = ChestArena.ChestFinishes[rarity]
	for _, f in r.finish do
		local o = if set then set[f.key] else nil
		f.part.Color = if o then o.color else f.color
		f.part.Material = if o then o.material else f.material
		f.part.Reflectance = if o then o.reflectance else f.reflectance
	end
end

-- Éclaircie du coffre avant le 1er palier (`level` 0..1) : un voile de couleur bois, qui ne dépend d'aucune lampe (elles
-- mettent 2 à 3 s à s'afficher en arrivant : coffre presque noir, 2026-12-18). Éteinte et détachée à 0.
function ArenaScene.StartFill(r: ChestRig, level: number)
	local h = r.model:FindFirstChild("MET_StartFill") :: Highlight?
	if level <= 0 then
		if h and h.Enabled then
			h.Enabled = false
		end
		return
	end
	if h == nil then
		local made = Instance.new("Highlight")
		made.Name = "MET_StartFill"
		made.DepthMode = Enum.HighlightDepthMode.Occluded
		made.FillColor = ChestArena.Lighting.StartFillColor
		made.OutlineTransparency = 1
		made.Adornee = r.model
		made.Parent = r.model
		h = made
	end
	local fill = h :: Highlight
	fill.Enabled = true
	fill.FillTransparency = 1 - ChestArena.Lighting.StartFill * math.clamp(level, 0, 1)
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

-- Parois rendues à leur couleur du look (aucune teinte de palier).
local function untintWalls(s: Scene)
	if s.wallKey == "" then
		return
	end
	for _, w in s.walls do
		w.part.Color = w.base
	end
	s.wallKey = ""
end

function ArenaScene.SetLook(s: Scene, look: ArenaLook)
	untintWalls(s)
	for _, entry in s.looks do
		applyState(entry.target, if look == "Obsidian" then entry.obsidian else entry.ice)
	end
	lookColors(s, look)
	for _, w in s.walls do
		w.base = w.part.Color
	end
end

-- Parois de la grotte teintées de la couleur du palier (`mix` 0..1 : part de la couleur ; 0 = couleur du look). Écrit
-- seulement quand la teinte change (couleur au 1/255, part au centième).
function ArenaScene.TintWalls(s: Scene, color: Color3, mix: number)
	local k = math.clamp(math.floor(mix * 100 + 0.5) / 100, 0, 1)
	if k <= 0 then
		untintWalls(s)
		return
	end
	local key = `{color:ToHex()}|{k}`
	if key == s.wallKey then
		return
	end
	s.wallKey = key
	-- Cible : teinte et saturation de la rareté, luminosité de la pièce d'origine (le relief de la glace reste lisible) ;
	-- un mélange direct bleu -> or passait par un jaune-vert terne (Play du 17/12).
	local h, sat = color:ToHSV()
	for _, w in s.walls do
		local _, _, v = w.base:ToHSV()
		local target = Color3.fromHSV(h, math.max(sat, 0.55), math.clamp(v * 1.05, 0.25, 1))
		w.part.Color = w.base:Lerp(target, k)
	end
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

-- ===== Sommet au-dessus des nuages (séquence C, DEC-188 point 6) =====

local SNOW = Color3.fromHex("F2F6FB")
local ROCK = Color3.fromHex("6B6F78")
local CLOUD = Color3.fromHex("F4F8FF")
local CLOUD_DEEP = Color3.fromHex("A9BDD8") -- creux de la mer de nuages
local DOOR_FRAME = Color3.fromHex("C9E6FF")
local DOOR_PANEL = Color3.fromHex("E6EDF5")

-- Sommet lointain qui perce la mer de nuages : pyramide de 4 coins (CornerWedgePart) dont la pointe se rejoint au
-- centre, coiffe de neige faite pareil (Play du 16/12 : les blocs tournés de 45° se lisaient comme des cubes).
local function pyramid(parent: Instance, base: CFrame, width: number, height: number, color: Color3, mat: Enum.Material)
	local a = width / 2
	for i = 0, 3 do
		local w = Instance.new("CornerWedgePart")
		w.Anchored = true
		w.CanCollide = false
		w.CanQuery = false
		w.CanTouch = false
		w.CastShadow = false
		w.Material = mat
		w.Color = color
		w.Size = Vector3.new(a, height, a)
		-- Pointe d'un CornerWedgePart : coin (+X, haut, -Z) ; chaque quart est posé pour que sa pointe tombe au centre.
		w.CFrame = base * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(-a / 2, height / 2, a / 2)
		w.Parent = parent
	end
end

local function farPeak(parent: Instance, at: Vector3, size: number, yaw: number)
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	local height = size * 1.1
	pyramid(parent, base, size * 1.5, height, ROCK, Enum.Material.Slate)
	-- Épaule plus basse à côté : un massif, pas une pyramide seule.
	pyramid(
		parent,
		base * CFrame.new(size * 0.7, -height * 0.25, size * 0.2),
		size,
		height * 0.75,
		ROCK,
		Enum.Material.Slate
	)
	local cap = 0.36
	pyramid(
		parent,
		base * CFrame.new(0, height * (1 - cap) + 0.2, 0),
		size * 1.5 * cap + 0.8,
		height * cap,
		SNOW,
		Enum.Material.Snow
	)
end

local function buildDoor(parent: Instance, base: CFrame, index: number): Door
	local spec = ChestArena.Summit
	local size = spec.doorSize
	local w, h, d = size.X, size.Y, size.Z
	local model = Instance.new("Model")
	model.Name = `Door{index}`
	local rims: { BasePart } = {}
	local post = 0.5
	for _, side in { -1, 1 } do
		part({
			Name = "Post",
			Size = Vector3.new(post, h + post, d + 0.3),
			CFrame = base * CFrame.new(side * (w / 2 + post / 2), (h + post) / 2, 0),
			Material = Enum.Material.Glacier,
			Color = DOOR_FRAME,
		}, model)
		table.insert(
			rims,
			part({
				Name = "Rim",
				Size = Vector3.new(0.12, h, 0.12),
				CFrame = base * CFrame.new(side * (w / 2 - 0.02), h / 2, -d / 2 - 0.12),
				Material = Enum.Material.Neon,
				Color = ChestArena.Neutral,
				Transparency = 0.5,
			}, model)
		)
	end
	part({
		Name = "Lintel",
		Size = Vector3.new(w + 2 * post, post, d + 0.3),
		CFrame = base * CFrame.new(0, h + post / 2, 0),
		Material = Enum.Material.Glacier,
		Color = DOOR_FRAME,
	}, model)
	table.insert(
		rims,
		part({
			Name = "Rim",
			Size = Vector3.new(w, 0.12, 0.12),
			CFrame = base * CFrame.new(0, h - 0.02, -d / 2 - 0.12),
			Material = Enum.Material.Neon,
			Color = ChestArena.Neutral,
			Transparency = 0.5,
		}, model)
	)
	-- Battant : face avant (Front = -Z) vers la caméra ; charnière à gauche de l'image (+X).
	local panel = part({
		Name = "Panel",
		Size = Vector3.new(w - 0.1, h - 0.1, d),
		CFrame = base * CFrame.new(0, h / 2, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = DOOR_PANEL,
		Reflectance = 0.05,
	}, model)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0.4
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(200, 350)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.5)
	label.Position = UDim2.fromScale(0, 0.18)
	label.Text = (string.gsub(ChestArena.Texts.DoorNumber, "{n}", tostring(index)))
	label.TextScaled = true
	label.TextColor3 = Color3.fromHex("5C7896")
	label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Heavy)
	label.Parent = gui
	gui.Parent = panel
	local holder = part({
		Name = "DoorLight",
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = base * CFrame.new(0, h * 0.55, d / 2 + 1.5),
		Transparency = 1,
	}, model)
	local light = Instance.new("PointLight")
	light.Brightness = 0
	light.Range = 10
	light.Shadows = false
	light.Parent = holder
	model.WorldPivot = base
	model.Parent = parent
	local hinge = CFrame.new(w / 2, h / 2, 0)
	return {
		model = model,
		rest = base,
		panel = panel,
		panelRest = hinge:Inverse() * CFrame.new(0, h / 2, 0),
		hinge = hinge,
		rim = rims,
		light = light,
		center = base * CFrame.new(0, h / 2, 0),
	}
end

-- Scénario Divin : vraies montagnes du kit d'horizon (déjà dans le jeu) à la place des pyramides.
local function realPeaks(root: Instance, at: (number, number, number) -> CFrame): boolean
	local kit = ReplicatedStorage:FindFirstChild(ChestArena.Assets.Root)
	local horizon = if kit then kit:FindFirstChild("Horizon") else nil
	if horizon == nil then
		return false
	end
	local made = false
	for _, spec in ChestArena.SummitPeaks do
		local template = horizon:FindFirstChild(spec.model)
		if template and template:IsA("Model") then
			local peak = template:Clone()
			local _, size = peak:GetBoundingBox()
			peak:ScaleTo(peak:GetScale() * spec.width / math.max(size.X, size.Z, 1))
			for _, d in peak:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
					d.CastShadow = false
				end
			end
			peak:PivotTo(
				at(spec.at.X, ChestArena.Summit.cloudY + spec.at.Y, spec.at.Z) * CFrame.Angles(0, math.rad(spec.yaw), 0)
			)
			peak.Parent = root
			made = true
		end
	end
	return made
end

-- Boule aplatie : une Part « Ball » garde son plus petit côté ; le SpecialMesh suit la taille demandée.
local function flatBall(props: { [string]: any }, parent: Instance): BasePart
	local p = part(props, parent)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Le sommet lui-même : une montagne du kit, très aplatie, et des bosses de neige qui se fondent (plus d'étages ronds).
local function realGround(root: Instance, at: (number, number, number) -> CFrame): boolean
	local kit = ReplicatedStorage:FindFirstChild(ChestArena.Assets.Root)
	local horizon = if kit then kit:FindFirstChild("Horizon") else nil
	local template = if horizon then horizon:FindFirstChild("MET_Horizon_Peak_B") else nil
	if template == nil or not template:IsA("Model") then
		return false
	end
	local frame, size = template:GetBoundingBox()
	local want = Vector3.new(280, -ChestArena.Summit.cloudY + 6, 280)
	local k = want / size
	for _, d in template:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local p = d:Clone()
			local rel = frame:ToObjectSpace(d.CFrame)
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Size = d.Size * k
			p.CFrame = at(0, -2.5 - want.Y / 2, 4) * (rel.Rotation + rel.Position * k)
			p.Parent = root
		end
	end
	local rng = Random.new(77)
	local function mound(x: number, z: number, width: number, height: number, top: number)
		flatBall({
			Name = "Mound",
			Size = Vector3.new(width, height, width),
			CFrame = at(x, top - height / 2, z),
			Material = Enum.Material.Snow,
			Color = SNOW,
		}, root)
	end
	mound(0, 3, 74, 13, 0.1)
	for index = 1, 9 do
		local angle = (index + rng:NextNumber(-0.3, 0.3)) / 9 * 2 * math.pi
		local radius = rng:NextNumber(24, 38)
		mound(
			math.sin(angle) * radius,
			4 + math.cos(angle) * radius,
			rng:NextNumber(26, 44),
			rng:NextNumber(9, 15),
			-3.2 - (radius - 24) * 0.22
		)
	end
	return true
end

local function buildSummit(s: Scene, real: boolean?): Summit
	local spec = ChestArena.Summit
	local root = Instance.new("Model")
	root.Name = "MET_ChestArena_Summit"
	-- Repère du coffre : face vers la caméra (-Z), comme ChestSpot dans la grotte.
	local spot = CFrame.new(s.origin.Position + spec.offset)
	local at = function(x: number, y: number, z: number): CFrame
		return spot * CFrame.new(x, y, z)
	end
	-- Pic : plateau de neige, puis des anneaux de roche de plus en plus larges jusque dans les nuages (Play du 16/12 :
	-- plus de blocs cubiques, le sommet doit dépasser nettement de la mer de nuages).
	local ground = real == true and realGround(root, at)
	local tiers = if ground then 0 else spec.peakTiers
	if not ground then
		local plateau = cylinder("Plateau", at(0, -1.5, 3), 30, 3, root)
		plateau.Material = Enum.Material.Snow
		plateau.Color = SNOW
	end
	for index = 1, tiers do
		local k = index / tiers
		local top = -3 - (index - 1) * (-spec.cloudY - 3) / tiers
		local height = (-spec.cloudY - 3) / tiers + 1
		local ring = cylinder(`Slope{index}`, at(0, top - height / 2, 4 + index * 1.5), 32 + k * 80, height, root)
		ring.Material = Enum.Material.Slate
		ring.Color = ROCK:Lerp(SNOW, 0.15 * (1 - k))
		local skirt = cylinder(`SlopeSnow{index}`, at(0, top + 0.2, 4 + index * 1.5), 28 + k * 76, 0.8, root)
		skirt.Material = Enum.Material.Snow
		skirt.Color = SNOW
	end
	local rng = Random.new(4242)
	-- Mer de nuages : nappe légèrement bleutée, puis des boules blanches qui se chevauchent (moutonnement), quelques
	-- unes plus hautes près du pic. Pas d'ombres, pas de collisions.
	part({
		Name = "CloudSea",
		Size = Vector3.new(2048, 1, 2048),
		CFrame = at(0, spec.cloudY - 3, 0),
		Material = Enum.Material.SmoothPlastic,
		Color = CLOUD_DEEP,
	}, root)
	local puffs: { BasePart } = {}
	-- Amas de 3 boules aplaties de tailles différentes (un nuage = plusieurs bosses, pas un dôme seul).
	for index = 1, spec.cloudPuffs do
		local angle = rng:NextNumber() * 2 * math.pi
		local radius = 45 + rng:NextNumber() ^ 0.8 * 300
		local center = Vector3.new(math.sin(angle) * radius, 0, math.cos(angle) * radius)
		-- Plus gros au loin (ils gardent la même taille à l'écran) : la nappe entière moutonne. Tout reste à moins de
		-- ~500 studs (Play du 16/12 : objets lointains qui disparaissaient, coupés par la qualité graphique).
		local d = (34 + rng:NextNumber() * 40) * (1 + radius / 300)
		for bump = 1, 3 do
			local k = if bump == 1 then 1 else 0.55 + rng:NextNumber() * 0.3
			local offset = if bump == 1
				then Vector3.zero
				else Vector3.new((rng:NextNumber() - 0.5) * d, 0, (rng:NextNumber() - 0.5) * d * 0.6)
			local size = d * k
			local shade = CLOUD_DEEP:Lerp(CLOUD, 0.6 + rng:NextNumber() * 0.4)
			local where = center + offset
			table.insert(
				puffs,
				(if real == true then flatBall else part)({
					Name = `CloudPuff{index}_{bump}`,
					Shape = if real == true then Enum.PartType.Block else Enum.PartType.Ball,
					Size = Vector3.new(size, size * (if real == true then 0.42 else 0.6), size),
					CFrame = at(where.X, spec.cloudY - size * 0.05, where.Z),
					Material = Enum.Material.SmoothPlastic,
					Color = shade,
				}, root)
			)
		end
	end
	if not (real == true and realPeaks(root, at)) then
		farPeak(root, at(-170, spec.cloudY - 20, 340).Position, 80, 0.4)
		farPeak(root, at(200, spec.cloudY - 25, 400).Position, 110, -0.3)
		farPeak(root, at(20, spec.cloudY - 30, 500).Position, 150, 0.1)
	end
	-- Volutes au ras des nuages (budget : Rate × durée de vie ≈ 30 particules).
	local layer = part({
		Name = "CloudLayer",
		Size = Vector3.new(300, 1, 300),
		CFrame = at(0, spec.cloudY + 1.5, 60),
		Transparency = 1,
	}, root)
	local clouds = Instance.new("ParticleEmitter")
	clouds.Name = "Clouds"
	clouds.Texture = RarityFx.Textures.Smoke
	clouds.Rate = spec.cloudRate
	clouds.Lifetime = NumberRange.new(8, 12)
	clouds.Speed = NumberRange.new(0.5, 1.5)
	clouds.EmissionDirection = Enum.NormalId.Top
	clouds.SpreadAngle = Vector2.new(20, 20)
	clouds.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 14),
		NumberSequenceKeypoint.new(1, 26),
	})
	clouds.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	clouds.Color = ColorSequence.new(CLOUD)
	clouds.LightEmission = 0
	clouds.LightInfluence = 1
	clouds.Enabled = false
	clouds.Parent = layer
	-- Portes : derrière le coffre, de gauche à droite à l'image (la caméra regarde +Z : sa droite est -X).
	local doors: { Door } = {}
	local count = math.clamp(math.floor(ChestArena.Doors.count), 2, 3)
	for index = 1, count do
		local x = ((count + 1) / 2 - index) * spec.doorSpacing
		table.insert(doors, buildDoor(root, at(x, if ground then -0.3 else 0, spec.doorDepth), index))
	end
	root.WorldPivot = spot
	root.Parent = s.root
	return { root = root, spot = spot, doors = doors, clouds = clouds, puffs = puffs }
end

-- Sommet de la scène (construit à la première demande de l'ouverture, détruit par Hide).
function ArenaScene.Summit(s: Scene, real: boolean?): Summit
	local existing = s.summit
	if existing and existing.root.Parent ~= nil then
		return existing
	end
	local made = buildSummit(s, real)
	s.summit = made
	return made
end

-- Pose d'une porte : `rise` 0..1 (sort de la neige), `open` 0..1 (battant ouvert), `pop` studs vers la caméra (porte
-- choisie), liseré de la couleur `color` (`glow` 0..1), lumière derrière le battant `light` (0..1).
function ArenaScene.PoseDoor(
	door: Door,
	rise: number,
	open: number,
	pop: number,
	color: Color3,
	glow: number,
	light: number
)
	local h = ChestArena.Summit.doorSize.Y
	local base = door.rest * CFrame.new(0, -(h + 1.5) * (1 - math.clamp(rise, 0, 1)), -pop)
	door.model:PivotTo(base)
	local angle = math.rad(ChestArena.Summit.doorOpenDeg) * math.clamp(open, 0, 1)
	door.panel.CFrame = base * door.hinge * CFrame.Angles(0, angle, 0) * door.panelRest
	local neon = ChestArenaRules.NeonColor(color)
	local transparency = 0.7 - 0.6 * math.clamp(glow, 0, 1)
	for _, rim in door.rim do
		if rim.Color ~= neon then
			rim.Color = neon
		end
		rim.Transparency = transparency
	end
	door.light.Color = color
	door.light.Brightness = 2.5 * math.clamp(light, 0, 1)
end

-- Centre de l'ouverture d'une porte à son pivot actuel (monde).
function ArenaScene.DoorCenter(door: Door): CFrame
	return door.model:GetPivot() * door.rest:ToObjectSpace(door.center)
end

-- Affiche l'arène (Workspace) et son étalonnage (sous la caméra), ou la range (Parent = nil ; le sommet est DÉTRUIT).
function ArenaScene.Show(s: Scene, camera: Camera?)
	s.root.Parent = Workspace
	s.grade.Parent = camera
end

function ArenaScene.Hide(s: Scene)
	for _, e in s.dust do
		e.Enabled = false
		e:Clear()
	end
	s.chestEmitter:Clear()
	s.flash.Brightness = 0
	s.winnerLight.Brightness = 0
	s.keyLight.Brightness = 0
	for _, r in s.chests do
		r.model:PivotTo(s.chestHome)
	end
	ArenaScene.HideHero(s)
	untintWalls(s)
	local summit = s.summit
	if summit then
		s.summit = nil
		summit.root:Destroy()
	end
	s.grade.TintColor = Color3.new(1, 1, 1)
	s.grade.Brightness = 0
	s.grade.Parent = nil
	s.root.Parent = nil
end

return ArenaScene
