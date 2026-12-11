--!strict
-- LegacyModels : apparence de la famille « Héritage de Steve » (DEC-147) : skin de rareté des skis portés, traînée de poudreuse, cabine-œuf ; modèle de l'Art s'il est importé, sinon remplaçant provisoire. SEUL point d'entrée des futurs modèles. Propriétaire : lead-luau-developer.
--
-- Modèles de l'Art attendus sous ReplicatedStorage.MET_Assets.SteveLegacy (Config/SteveLegacy.AssetsFolder) :
--   MET_SteveEggCabin     Model : cabine rouge des années 60, pivot au centre du socle, au sol, façade vers -Z ; une
--                         lumière nommée « NightLight » (PointLight / SpotLight / SurfaceLight) s'allume la nuit.
--   SkiSkin_<Rarity>      Folder (ou Model) de BasePart : chaque pièce donne Color, Material, Transparency et, pour une
--                         MeshPart, TextureID à la pièce DU MÊME NOM des skis portés (ex. MET_Skis_Emile_SkiTop).
--   Trail_<Rarity>        ParticleEmitter : copié sous les pieds du joueur à la place des particules provisoires.
-- Absents (aujourd'hui) : remplaçants provisoires, sans rien importer :
--   - skis : la bande (pièces dont le nom contient « Stripe » ou « SkiTop » ; à défaut toutes les pièces) prend la
--     couleur de la rareté (Config/Rarities) ; Légendaire et plus : matière Neon (brillant) ; Divin : or qui change
--     doucement de teinte (DivineColor, animé par Controllers/LegacyController, coupé par « réduire les mouvements ») ;
--   - traînée : particules de neige teintées de la rareté (texture du moteur), Divin en arc-en-ciel doré ;
--   - cabine : bloc simple (socle de pierre, œuf rouge, vitre, câble) et une lumière chaude éteinte le jour.
-- Toutes les pièces : sans masse ; skis et traînée sans collision ni requête ni contact (comme Utilities/SkiModels).
-- Purement visuel : aucun argent, aucune capacité.

local Rarities = require(script.Parent.Parent.Config.Rarities)
local SteveLegacy = require(script.Parent.Parent.Config.SteveLegacy)

local LegacyModels = {}

LegacyModels.CabinName = "MET_SteveEggCabin"
LegacyModels.NightLightName = "NightLight"
LegacyModels.TrailName = "MET_SteveTrail"
LegacyModels.SkinAttribute = "LegacySkin" -- rareté appliquée au modèle des skis portés ("" : aucune)
local ORIGINAL_COLOR = "LegacyOrigColor"
local ORIGINAL_MATERIAL = "LegacyOrigMaterial"
-- Texture du moteur (aucun contenu importé ni copié) : flocon doux pour la poudreuse.
local SNOW_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.fromRGB(245, 250, 255)

local SPECS: { [string]: Rarities.RaritySpec } = {}
for _, spec in Rarities.List do
	SPECS[spec.id] = spec
end

-- Fiche de rareté (Config/Rarities), nil si inconnue.
function LegacyModels.Rarity(rarity: string?): Rarities.RaritySpec?
	return if rarity then SPECS[rarity] else nil
end

-- Modèle de l'Art `name` sous ReplicatedStorage.MET_Assets.SteveLegacy (nil : pas encore importé).
function LegacyModels.Asset(assetsRoot: Instance?, name: string): Instance?
	local assets = if assetsRoot then assetsRoot:FindFirstChild("MET_Assets") else nil
	local folder = if assets then assets:FindFirstChild(SteveLegacy.AssetsFolder) else nil
	return if folder then folder:FindFirstChild(name) else nil
end

-- Or Divin qui tourne doucement (t en secondes) : or, rose, bleu glacier, puis or (période 6 s).
function LegacyModels.DivineColor(t: number): Color3
	local hue = (0.12 + 0.5 * (0.5 + 0.5 * math.sin(t * math.pi / 3))) % 1
	return Color3.fromHSV(hue, 0.55, 1)
end

-- ===== Skis portés =====

-- Pièces du skin : la bande et le dessus des skis ; à défaut, toutes les pièces visibles du modèle.
function LegacyModels.SkinParts(model: Instance): { BasePart }
	local stripes: { BasePart } = {}
	local all: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Transparency < 1 then
			table.insert(all, descendant)
			if string.find(descendant.Name, "Stripe", 1, true) or string.find(descendant.Name, "SkiTop", 1, true) then
				table.insert(stripes, descendant)
			end
		end
	end
	return if #stripes > 0 then stripes else all
end

local function remember(part: BasePart)
	if part:GetAttribute(ORIGINAL_COLOR) == nil then
		part:SetAttribute(ORIGINAL_COLOR, part.Color)
		part:SetAttribute(ORIGINAL_MATERIAL, part.Material.Name)
	end
end

local function restore(part: BasePart)
	local color = part:GetAttribute(ORIGINAL_COLOR)
	local material = part:GetAttribute(ORIGINAL_MATERIAL)
	if typeof(color) == "Color3" then
		part.Color = color
	end
	if typeof(material) == "string" then
		local ok, value = pcall(function(): Enum.Material
			return (Enum.Material :: any)[material]
		end)
		if ok and value then
			part.Material = value
		end
	end
end

-- Pose le skin `rarity` (nil ou "" : retire le skin, couleurs d'origine) sur le modèle des skis portés. Idempotent.
-- Renvoie les pièces teintées (le contrôleur anime celles du Divin).
function LegacyModels.ApplySkiSkin(model: Instance, rarity: string?, assetsRoot: Instance?): { BasePart }
	local spec = LegacyModels.Rarity(if rarity == "" then nil else rarity)
	local parts = LegacyModels.SkinParts(model)
	model:SetAttribute(LegacyModels.SkinAttribute, if spec then spec.id else "")
	if spec == nil then
		for _, part in parts do
			restore(part)
		end
		return {}
	end
	local art = LegacyModels.Asset(assetsRoot, `SkiSkin_{spec.id}`)
	local tinted: { BasePart } = {}
	for _, part in parts do
		remember(part)
		local source = if art then art:FindFirstChild(part.Name) else nil
		if source and source:IsA("BasePart") then
			-- Modèle de l'Art : la pièce du même nom donne son apparence.
			part.Color = source.Color
			part.Material = source.Material
			part.Transparency = source.Transparency
			if part:IsA("MeshPart") and source:IsA("MeshPart") then
				pcall(function()
					(part :: MeshPart).TextureID = (source :: MeshPart).TextureID
				end)
			end
		else
			part.Color = spec.color
			part.Material = if spec.style == "Solid" then Enum.Material.SmoothPlastic else Enum.Material.Neon
			table.insert(tinted, part)
		end
	end
	return tinted
end

-- ===== Traînée de poudreuse =====

local function trailColors(spec: Rarities.RaritySpec): ColorSequence
	if spec.style == "Rainbow" then
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 110)),
			ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 160, 210)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(150, 220, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 236, 170)),
		})
	end
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, WHITE),
		ColorSequenceKeypoint.new(0.4, spec.color),
		ColorSequenceKeypoint.new(1, spec.color),
	})
end

-- Émetteur de la traînée `rarity` (copie du modèle de l'Art Trail_<Rarity>, sinon particules provisoires), éteint ;
-- nil si la rareté est inconnue. `reduced` : « réduire les mouvements » ou effets réduits (moins de particules, plus
-- courtes, sans dispersion).
function LegacyModels.TrailEmitter(rarity: string?, assetsRoot: Instance?, reduced: boolean): ParticleEmitter?
	local spec = LegacyModels.Rarity(rarity)
	if spec == nil then
		return nil
	end
	local art = LegacyModels.Asset(assetsRoot, `Trail_{spec.id}`)
	local emitter: ParticleEmitter
	if art and art:IsA("ParticleEmitter") then
		emitter = art:Clone()
	else
		emitter = Instance.new("ParticleEmitter")
		emitter.Texture = SNOW_TEXTURE
		emitter.Color = trailColors(spec)
		emitter.LightEmission = if spec.style == "Solid" then 0.25 else 0.7
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(1.5, 3.5)
		emitter.SpreadAngle = Vector2.new(35, 35)
		emitter.Acceleration = Vector3.new(0, -6, 0)
		emitter.Drag = 2
		emitter.EmissionDirection = Enum.NormalId.Back
		emitter.Rate = 28
	end
	emitter.Name = LegacyModels.TrailName
	if reduced then
		emitter.Rate = math.min(emitter.Rate, 10)
		emitter.SpreadAngle = Vector2.new(10, 10)
		emitter.Lifetime = NumberRange.new(emitter.Lifetime.Min * 0.6, emitter.Lifetime.Max * 0.6)
	end
	emitter.Enabled = false
	return emitter
end

-- ===== Cabine-œuf =====

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Remplaçant provisoire : socle de pierre, œuf rouge (sphère étirée), vitre, câble sur un mât. Pivot au centre du socle,
-- au sol ; façade (vitre) vers -Z. Taille : Config/SteveLegacy.Cabin (emprise et hauteur en studs).
local function placeholderCabin(): Model
	local spot = SteveLegacy.Cabin
	local model = Instance.new("Model")
	local w, d, h = spot.size.X, spot.size.Y, spot.height
	local plinth = block(
		model,
		"Plinth",
		Vector3.new(w, 1, d),
		CFrame.new(0, 0.5, 0),
		Color3.fromRGB(122, 118, 112),
		Enum.Material.Slate
	)
	local eggHeight = math.max(4, h - 4)
	local egg = block(
		model,
		"Egg",
		Vector3.new(w * 0.55, eggHeight, d * 0.55),
		CFrame.new(0, 1 + eggHeight / 2, 0),
		Color3.fromRGB(178, 34, 34),
		Enum.Material.SmoothPlastic
	)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = egg
	local window = block(
		model,
		"Window",
		Vector3.new(w * 0.4, eggHeight * 0.32, 0.4),
		CFrame.new(0, 1 + eggHeight * 0.6, -d * 0.26),
		Color3.fromRGB(170, 215, 235),
		Enum.Material.Glass
	)
	window.Transparency = 0.35
	window.CanCollide = false
	block(
		model,
		"Hanger",
		Vector3.new(0.4, 3, 0.4),
		CFrame.new(0, 1 + eggHeight + 1.5, 0),
		Color3.fromRGB(70, 70, 76),
		Enum.Material.Metal
	).CanCollide =
		false
	local light = Instance.new("PointLight")
	light.Name = LegacyModels.NightLightName
	light.Color = Color3.fromRGB(255, 196, 120)
	light.Brightness = 1.4
	light.Range = 18
	light.Shadows = false
	light.Enabled = false
	light.Parent = egg
	model.PrimaryPart = plinth
	model.WorldPivot = CFrame.new()
	return model
end

-- Cabine-œuf (copie du modèle de l'Art, sinon remplaçant), pivot à l'origine.
function LegacyModels.Cabin(assetsRoot: Instance?): Model
	local art = LegacyModels.Asset(assetsRoot, LegacyModels.CabinName)
	local model: Model
	if art and art:IsA("Model") then
		model = art:Clone()
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanTouch = false
			end
		end
		model:PivotTo(CFrame.new())
	else
		model = placeholderCabin()
	end
	model.Name = LegacyModels.CabinName
	return model
end

-- Allume (nuit) ou éteint (jour) la lumière « NightLight » de la cabine.
function LegacyModels.SetCabinLit(model: Instance, lit: boolean)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") and descendant.Name == LegacyModels.NightLightName then
			descendant.Enabled = lit
		end
	end
end

return table.freeze(LegacyModels)
