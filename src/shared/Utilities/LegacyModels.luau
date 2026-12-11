--!strict
-- LegacyModels : apparence de la famille « Héritage de Steve » (DEC-147, DEC-149) : skin de rareté des skis portés (images de l'Art, bande, surcouche Divine), repères des effets de rareté sur les skis, cabine-œuf (modèle de l'Art ou bloc provisoire) et son allumage de nuit. SEUL point d'entrée des modèles de la famille. Propriétaire : lead-luau-developer.
--
-- Modèles de l'Art (chemins : Config/SteveLegacy.Assets, sous ReplicatedStorage.MET_Assets ; jamais déplacés) :
--   Skis.MET_SkiSkins_Steve.<id>  Configuration, attribut Rarity : dessus des skis = clone de sa SurfaceAppearance
--                                 « SkiTop » (Légendaire et plus) ou son attribut TextureID (Rare, Épique ; pièce en
--                                 blanc) sur la pièce `*SkiTop*` des skis portés ; bandes `*Stripe*` = StripeColor,
--                                 StripeMaterial ; Overlay non vide = surcouche posée par-dessus (Divin).
--   Skis.MET_Skis_Steve_Aurora    surcouche Divine : même boîte `_Anchor` que les skis (alignée pièce `_Anchor` sur
--                                 pièce `_Anchor`), soudée, silencieuse ; pièce `_Aurora` animée (Utilities/RarityFx).
--   Heritage.MET_Heritage_EggCabin cabine-œuf : copie ancrée ; la nuit, ampoules `_Light` en Neon et lumière douce au
--                                 repère LampIn ; les vitres `_Glass` (attribut GlowColor) sont allumées par
--                                 Controllers/LightingController (filet « toute vitre `*_Glass` d'une vallée »).
-- Absents : remplaçants provisoires (bande à la couleur de la rareté ; bloc de cabine), sans rien importer.
-- Toutes les pièces ajoutées aux skis : sans masse, sans collision, ni requête ni contact (comme Utilities/SkiModels).
-- Purement visuel : aucun argent, aucune capacité.

local Rarities = require(script.Parent.Parent.Config.Rarities)
local RarityFx = require(script.Parent.RarityFx)
local SteveLegacy = require(script.Parent.Parent.Config.SteveLegacy)

local LegacyModels = {}

LegacyModels.CabinName = "MET_SteveEggCabin"
LegacyModels.NightLightName = "NightLight"
LegacyModels.OverlayName = "MET_LegacyOverlay"
LegacyModels.SkinAttribute = "LegacySkin" -- rareté appliquée au modèle des skis portés ("" : aucune)
local ORIGINAL_COLOR = "LegacyOrigColor"
local ORIGINAL_MATERIAL = "LegacyOrigMaterial"
local ORIGINAL_TEXTURE = "LegacyOrigTexture"
local SKIN_MARK = "LegacySkinPiece" -- SurfaceAppearance posée par le skin
local WHITE = Color3.new(1, 1, 1)
local LANTERN_OFF = Color3.fromRGB(58, 52, 46)
local LANTERN_ON = Color3.fromHex("FFB65C")
-- Talon d'un ski depuis le repère Boot_* (fiche HS-1 : + (0 ; 0,15 ; +2,30)).
local HEEL_FROM_BOOT = CFrame.new(0, 0.15, 2.3)

local SPECS: { [string]: Rarities.RaritySpec } = {}
for _, spec in Rarities.List do
	SPECS[spec.id] = spec
end

-- Fiche de rareté (Config/Rarities), nil si inconnue.
function LegacyModels.Rarity(rarity: string?): Rarities.RaritySpec?
	return if rarity then SPECS[rarity] else nil
end

-- Modèle de l'Art au chemin `path` (Config/SteveLegacy.Assets) sous `assetsRoot`.MET_Assets ; nil s'il manque.
function LegacyModels.Find(assetsRoot: Instance?, path: SteveLegacy.AssetPath): Instance?
	local assets = if assetsRoot then assetsRoot:FindFirstChild("MET_Assets") else nil
	local folder = if assets then assets:FindFirstChild(path.folder) else nil
	return if folder then folder:FindFirstChild(path.name) else nil
end

-- Configuration du skin des skis de rareté `rarity` (attribut Rarity), nil si absente.
function LegacyModels.SkinConfig(assetsRoot: Instance?, rarity: string): Configuration?
	local holder = LegacyModels.Find(assetsRoot, SteveLegacy.Assets.SkiSkins)
	if holder == nil then
		return nil
	end
	for _, child in holder:GetChildren() do
		if child:IsA("Configuration") and child:GetAttribute("Rarity") == rarity then
			return child
		end
	end
	return nil
end

local function quiet(part: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function findPart(model: Instance, needle: string): BasePart?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and string.find(descendant.Name, needle, 1, true) then
			return descendant
		end
	end
	return nil
end

local function anchorPart(model: Instance): BasePart?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and string.sub(descendant.Name, -7) == "_Anchor" then
			return descendant
		end
	end
	return nil
end

local function findAttachment(model: Instance, name: string): Attachment?
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Attachment") and descendant.Name == name then
			return descendant
		end
	end
	return nil
end

-- ===== Skis portés =====

export type SkinResult = {
	rarity: string, -- "" : aucun skin
	art: boolean, -- Configuration de l'Art trouvée
	top: BasePart?, -- dessus des skis
	stripes: { BasePart }, -- bandes visibles
	overlay: Model?, -- surcouche Divine posée
}

-- Pièces de la bande (nom contenant « Stripe », visibles) ; à défaut (modèle inconnu), toutes les pièces visibles.
function LegacyModels.SkinParts(model: Instance): { BasePart }
	local stripes: { BasePart } = {}
	local all: { BasePart } = {}
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Transparency < 1 then
			if descendant:FindFirstAncestor(LegacyModels.OverlayName) then
				continue
			end
			table.insert(all, descendant)
			if string.find(descendant.Name, "Stripe", 1, true) then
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
		if part:IsA("MeshPart") then
			part:SetAttribute(ORIGINAL_TEXTURE, (part :: MeshPart).TextureID)
		end
	end
end

local function materialOf(name: unknown): Enum.Material?
	if typeof(name) ~= "string" then
		return nil
	end
	local ok, value = pcall(function(): Enum.Material
		return (Enum.Material :: any)[name]
	end)
	return if ok then value else nil
end

local function restore(part: BasePart)
	local color = part:GetAttribute(ORIGINAL_COLOR)
	if typeof(color) == "Color3" then
		part.Color = color
	end
	local material = materialOf(part:GetAttribute(ORIGINAL_MATERIAL))
	if material then
		part.Material = material
	end
	local texture = part:GetAttribute(ORIGINAL_TEXTURE)
	if typeof(texture) == "string" and part:IsA("MeshPart") then
		pcall(function()
			(part :: MeshPart).TextureID = texture
		end)
	end
	for _, child in part:GetChildren() do
		if child:IsA("SurfaceAppearance") and child:GetAttribute(SKIN_MARK) == true then
			child:Destroy()
		end
	end
end

-- Surcouche (Divin) posée sur les skis : alignée pièce `_Anchor` sur pièce `_Anchor` (même boîte, même pivot), soudée.
local function attachOverlay(model: Model, source: Instance): Model?
	if not source:IsA("Model") then
		return nil
	end
	local overlay = source:Clone()
	overlay.Name = LegacyModels.OverlayName
	local weldTo = anchorPart(model) or model.PrimaryPart or findPart(model, "SkiTop")
	if weldTo == nil then
		overlay:Destroy()
		return nil
	end
	local own = anchorPart(overlay)
	local skisAnchor = anchorPart(model)
	if own and skisAnchor then
		overlay:PivotTo(skisAnchor.CFrame * own.CFrame:ToObjectSpace(overlay:GetPivot()))
	else
		overlay:PivotTo(weldTo.CFrame)
	end
	for _, descendant in overlay:GetDescendants() do
		if descendant:IsA("LuaSourceContainer") then
			descendant:Destroy()
		elseif descendant:IsA("BasePart") then
			quiet(descendant)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = weldTo
			weld.Part1 = descendant
			weld.Parent = descendant
		end
	end
	overlay.Parent = model
	return overlay
end

-- Pose le skin `rarity` (nil ou "" : retire le skin, apparence d'origine) sur le modèle des skis portés. Idempotent.
function LegacyModels.ApplySkiSkin(model: Instance, rarity: string?, assetsRoot: Instance?): SkinResult
	local spec = LegacyModels.Rarity(if rarity == "" then nil else rarity)
	-- Retour à l'état d'origine avant tout nouveau skin.
	local old = model:FindFirstChild(LegacyModels.OverlayName)
	if old then
		old:Destroy()
	end
	local top = findPart(model, "SkiTop")
	local stripes = LegacyModels.SkinParts(model)
	if top then
		restore(top)
	end
	for _, part in stripes do
		restore(part)
	end
	model:SetAttribute(LegacyModels.SkinAttribute, if spec then spec.id else "")
	local result: SkinResult = { rarity = "", art = false, top = top, stripes = stripes, overlay = nil }
	if spec == nil then
		return result
	end
	result.rarity = spec.id
	local config = LegacyModels.SkinConfig(assetsRoot, spec.id)
	if config == nil then
		-- Remplaçant provisoire : la bande prend la couleur de la rareté (Neon dès Légendaire).
		for _, part in stripes do
			remember(part)
			part.Color = spec.color
			part.Material = if spec.style == "Solid" then Enum.Material.SmoothPlastic else Enum.Material.Neon
		end
		return result
	end
	result.art = true
	if top then
		remember(top)
		local appearance = config:FindFirstChild("SkiTop")
		local texture = config:GetAttribute("TextureID")
		if appearance and appearance:IsA("SurfaceAppearance") then
			local copy = appearance:Clone()
			copy:SetAttribute(SKIN_MARK, true)
			copy.Parent = top
			top.Color = WHITE
		elseif typeof(texture) == "string" and texture ~= "" and top:IsA("MeshPart") then
			pcall(function()
				(top :: MeshPart).TextureID = texture
			end)
			top.Color = WHITE
		end
	end
	local stripeColor = config:GetAttribute("StripeColor")
	local stripeMaterial = materialOf(config:GetAttribute("StripeMaterial"))
	for _, part in stripes do
		if part == top then
			continue
		end
		remember(part)
		if typeof(stripeColor) == "Color3" then
			part.Color = stripeColor
		end
		if stripeMaterial then
			part.Material = stripeMaterial
		end
	end
	local overlayName = config:GetAttribute("Overlay")
	if typeof(overlayName) == "string" and overlayName ~= "" and model:IsA("Model") then
		local source =
			LegacyModels.Find(assetsRoot, { folder = SteveLegacy.Assets.SkiOverlay.folder, name = overlayName })
		if source then
			result.overlay = attachOverlay(model :: Model, source)
		end
	end
	return result
end

-- Repère créé à côté d'un repère existant (mêmes parent et CFrame, puis `offset`), rangé dans `owned`.
local function makeAnchor(near: Attachment, name: string, offset: CFrame, owned: { Instance }): Attachment?
	local parent = near.Parent
	if parent == nil or not parent:IsA("BasePart") then
		return nil
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = near.CFrame * offset
	attachment.Parent = parent
	table.insert(owned, attachment)
	return attachment
end

local function makeAnchorOn(part: BasePart, name: string, cframe: CFrame, owned: { Instance }): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = name
	attachment.CFrame = cframe
	attachment.Parent = part
	table.insert(owned, attachment)
	return attachment
end

-- Description des skis portés pour Utilities/RarityFx (repères des pointes, des talons, rubans d'aurore, traînées,
-- pièces d'accent). nil : skin sans effet ou modèle sans pièce. `isLocal` : skis du joueur local (prioritaires).
function LegacyModels.SkiFxHost(model: Instance, skin: SkinResult, isLocal: boolean): RarityFx.Host?
	if skin.rarity == "" then
		return nil
	end
	local owned: { Instance } = {}
	local tips: { Attachment } = {}
	local heels: { Attachment } = {}
	local beams: { { Attachment } } = {}
	local trails: { { Attachment } } = {}
	local overlay = skin.overlay
	local ref: BasePart? = anchorPart(model) or (if model:IsA("Model") then (model :: Model).PrimaryPart else nil)
	for _, side in { "L", "R" } do
		local boot = findAttachment(model, `Boot_{side}`)
		local tip = (if overlay then findAttachment(overlay, `Glint_{side}`) else nil)
			or findAttachment(model, `Tip_{side}`)
		local dust = if overlay then findAttachment(overlay, `Dust_{side}`) else nil
		if tip then
			local a = makeAnchor(tip, `Fx_Tip_{side}`, CFrame.identity, owned)
			if a then
				table.insert(tips, a)
			end
		end
		if dust then
			local a = makeAnchor(dust, `Fx_Heel_{side}`, CFrame.identity, owned)
			if a then
				table.insert(heels, a)
			end
		elseif boot then
			local a = makeAnchor(boot, `Fx_Heel_{side}`, HEEL_FROM_BOOT, owned)
			if a then
				table.insert(heels, a)
			end
		end
		if boot then
			-- Rubans d'aurore enroulés le long du ski (talon -> spatule), axe X des repères vers le haut (courbe en S) ;
			-- traînée de deux repères au talon.
			local up = CFrame.Angles(0, 0, math.rad(90))
			local a0 = makeAnchor(boot, `Fx_Beam0_{side}`, CFrame.new(0, 0.25, 2.3) * up, owned)
			local a1 = makeAnchor(boot, `Fx_Beam1_{side}`, CFrame.new(0, 0.25, -2.3) * up, owned)
			if a0 and a1 then
				table.insert(beams, { a0, a1 })
			end
			local t0 = makeAnchor(boot, `Fx_Trail0_{side}`, CFrame.new(-0.08, -0.06, 2.4), owned)
			local t1 = makeAnchor(boot, `Fx_Trail1_{side}`, CFrame.new(0.08, -0.06, 2.4), owned)
			if t0 and t1 then
				table.insert(trails, { t0, t1 })
			end
		end
		if ref == nil then
			local host = (boot or tip) :: Attachment?
			local parent = if host then host.Parent else nil
			ref = if parent and parent:IsA("BasePart") then parent else nil
		end
	end
	-- Greybox (aucun repère) : pointes et talons tirés des pièces Ski_1 / Ski_2.
	if #tips == 0 and #heels == 0 then
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("BasePart") and string.sub(descendant.Name, 1, 4) == "Ski_" then
				local half = descendant.Size.Z / 2
				table.insert(tips, makeAnchorOn(descendant, "Fx_Tip", CFrame.new(0, 0.1, -half), owned))
				table.insert(heels, makeAnchorOn(descendant, "Fx_Heel", CFrame.new(0, 0.1, half), owned))
				ref = ref or descendant
			end
		end
	end
	ref = ref or findPart(model, "")
	if ref == nil then
		for _, instance in owned do
			instance:Destroy()
		end
		return nil
	end
	local refPart = ref :: BasePart
	local lightAt = makeAnchorOn(refPart, "Fx_Glow", CFrame.new(0, 0.4, 0), owned)
	local auroraParts: { BasePart } = {}
	if overlay then
		for _, descendant in overlay:GetDescendants() do
			if descendant:IsA("BasePart") and string.sub(descendant.Name, -7) == "_Aurora" then
				table.insert(auroraParts, descendant)
			end
		end
	end
	return {
		adornee = model,
		ref = refPart,
		tips = tips,
		heels = heels,
		glowParts = table.clone(skin.stripes),
		auroraParts = auroraParts,
		beams = beams,
		trails = trails,
		lightAt = lightAt,
		priority = isLocal,
		owned = owned,
		scale = nil,
	}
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

-- Lumière douce du plafonnier (choix du Lead, fiche HS-3) au repère LampIn de la cabine de l'Art.
local function addLampLight(model: Model)
	local lamp = findAttachment(model, "LampIn")
	if lamp == nil or lamp:FindFirstChild(LegacyModels.NightLightName) then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = LegacyModels.NightLightName
	light.Color = Color3.fromRGB(255, 190, 120)
	light.Brightness = 1.2
	light.Range = 14
	light.Shadows = false
	light.Enabled = false
	light.Parent = lamp
end

-- Cabine-œuf (copie du modèle de l'Art Heritage.MET_Heritage_EggCabin, sinon remplaçant), pivot à l'origine.
function LegacyModels.Cabin(assetsRoot: Instance?): Model
	local art = LegacyModels.Find(assetsRoot, SteveLegacy.Assets.Cabin)
	local model: Model
	if art and art:IsA("Model") then
		model = art:Clone()
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("LuaSourceContainer") then
				descendant:Destroy()
			elseif descendant:IsA("BasePart") then
				descendant.Anchored = true
				descendant.CanTouch = false
			end
		end
		model:PivotTo(CFrame.new())
		addLampLight(model)
	else
		model = placeholderCabin()
	end
	model.Name = LegacyModels.CabinName
	return model
end

-- Allume (nuit) ou éteint (jour) la cabine : lumière « NightLight », ampoules `_Light` (lanternes, plafonnier) en Neon
-- la nuit, verre sombre le jour. Vitres `_Glass` : LightingController (client).
function LegacyModels.SetCabinLit(model: Instance, lit: boolean)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Light") and descendant.Name == LegacyModels.NightLightName then
			descendant.Enabled = lit
		elseif descendant:IsA("BasePart") and string.sub(descendant.Name, -6) == "_Light" then
			descendant.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			descendant.Color = if lit then LANTERN_ON else LANTERN_OFF
		end
	end
end

return table.freeze(LegacyModels)
