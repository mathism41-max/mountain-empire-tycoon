--!strict
-- RaritySkinRules : habillage de rareté d'une glisse (Config/RaritySkins) : quel habillage pour quel objet, contrôle de la Config, pose sur la pièce (image, SurfaceAppearance préparée dans Studio, ou peinture de repli). Propriétaire : lead-luau-developer.
--
-- API :
--   RaritySkinRules.LookFor(itemId, config?): (string?, string?, Look?)     -- famille, clé, habillage (nil : aucun)
--   RaritySkinRules.AppearanceName(family, key): string                      -- nom de la SurfaceAppearance préparée
--   RaritySkinRules.Holder(root, config?): Instance?                          -- dossier des SurfaceAppearance préparées
--   RaritySkinRules.Dress(piece, look, prepared?): "Texture" | "Surface" | "Fallback"
--   RaritySkinRules.PaintParts(model, look): number                           -- pièces sans image recolorées
--   RaritySkinRules.Problems(config?, catalog?): { string }                   -- vide = Config cohérente
-- Les cartes d'une SurfaceAppearance ne s'écrivent que depuis Studio (Config/RaritySkins) : Dress CLONE la préparée et
-- n'écrit que ce que le jeu a le droit d'écrire (AlphaMode, EmissiveTint, EmissiveStrength, MeshPart.TextureID).

local Catalog = require(script.Parent.Parent.Config.Catalog)
local RaritySkins = require(script.Parent.Parent.Config.RaritySkins)

type Config = RaritySkins.RaritySkinsConfig
type Look = RaritySkins.Look

local RaritySkinRules = {}

local WHITE = Color3.new(1, 1, 1)
local ASSET_PATTERN = "^rbxassetid://%d+$"
local MAP_KEYS: { [string]: boolean } = table.freeze({
	Color = true,
	Metal = true,
	Rough = true,
	Normal = true,
	Emissive = true,
})

function RaritySkinRules.LookFor(itemId: unknown, config: Config?): (string?, string?, Look?)
	if typeof(itemId) ~= "string" then
		return nil, nil, nil
	end
	local c = config or RaritySkins
	for familyKey, family in c.Families do
		local key = family.items[itemId]
		if key ~= nil then
			return familyKey, key, family.looks[key]
		end
	end
	return nil, nil, nil
end

function RaritySkinRules.AppearanceName(family: string, key: string): string
	return `{family}_{key}`
end

function RaritySkinRules.Holder(root: Instance?, config: Config?): Instance?
	local c = config or RaritySkins
	local assets = if root then root:FindFirstChild(c.AssetsFolder) else nil
	return if assets then assets:FindFirstChild(c.Holder) else nil
end

local function clearSurfaces(piece: BasePart)
	for _, child in piece:GetChildren() do
		if child:IsA("SurfaceAppearance") then
			child:Destroy()
		end
	end
end

-- Pose l'habillage sur la pièce (`prepared` : SurfaceAppearance préparée dans Studio, cherchée par l'appelant avec
-- Holder + AppearanceName ; nil : repli). Retourne ce qui a été posé.
function RaritySkinRules.Dress(piece: BasePart, look: Look, prepared: Instance?): "Texture" | "Surface" | "Fallback"
	if look.mode == "TextureID" and piece:IsA("MeshPart") and look.maps.Color ~= nil then
		clearSurfaces(piece)
		local meshPart = piece :: MeshPart
		meshPart.TextureID = look.maps.Color :: string
		piece.Color = WHITE
		return "Texture"
	end
	if look.mode == "Surface" and prepared ~= nil and prepared:IsA("SurfaceAppearance") then
		clearSurfaces(piece)
		local surface = prepared:Clone()
		if look.overlay then
			surface.AlphaMode = Enum.AlphaMode.Overlay
		end
		-- Lueur : propriétés écrites par le jeu (aucune restriction) ; pcall si le moteur ne les a pas encore.
		if look.emissiveStrength ~= nil then
			local glow = surface :: any
			pcall(function()
				glow.EmissiveStrength = look.emissiveStrength
				glow.EmissiveTint = look.emissiveTint or WHITE
			end)
		end
		surface.Parent = piece
		piece.Color = look.tint or WHITE
		return "Surface"
	end
	piece.Color = look.fallback.color
	piece.Material = look.fallback.material
	return "Fallback"
end

-- Recolore les pièces sans image (nom qui CONTIENT une clé de look.parts ; la 1re clé trouvée dans l'ordre alphabétique).
function RaritySkinRules.PaintParts(model: Instance, look: Look): number
	local keys: { string } = {}
	for key in look.parts do
		table.insert(keys, key)
	end
	table.sort(keys)
	local painted = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			for _, key in keys do
				if string.find(d.Name, key, 1, true) ~= nil then
					local p = look.parts[key]
					d.Color = p.color
					d.Material = p.material
					painted += 1
					break
				end
			end
		end
	end
	return painted
end

local function checkLook(where: string, look: Look, problems: { string })
	local maps = look.maps :: { [string]: string }
	if typeof(maps.Color) ~= "string" then
		table.insert(problems, `{where} : image de couleur manquante`)
	end
	for key, value in maps do
		if not MAP_KEYS[key] then
			table.insert(problems, `{where} : carte inconnue {key}`)
		elseif typeof(value) ~= "string" or string.match(value, ASSET_PATTERN) == nil then
			table.insert(problems, `{where}.{key} : identifiant invalide`)
		end
	end
	if look.mode == "TextureID" then
		for key in maps do
			if key ~= "Color" then
				table.insert(problems, `{where} : TextureID ne porte qu'une image ({key} en trop)`)
			end
		end
		if look.overlay or look.emissiveStrength ~= nil then
			table.insert(problems, `{where} : lueur ou zone couleur sans SurfaceAppearance`)
		end
	elseif look.mode ~= "Surface" then
		table.insert(problems, `{where} : pose inconnue`)
	end
	if (maps.Emissive ~= nil) ~= (look.emissiveStrength ~= nil) then
		table.insert(problems, `{where} : masque de lueur et EmissiveStrength vont ensemble`)
	end
	local strength = look.emissiveStrength
	if strength ~= nil and (strength ~= strength or strength <= 0 or strength > 5) then
		table.insert(problems, `{where} : EmissiveStrength hors de ]0, 5]`)
	end
	if look.overlay and look.tint == nil then
		table.insert(problems, `{where} : zone couleur (Overlay) sans tint`)
	end
end

function RaritySkinRules.Problems(config: Config?, catalog: any?): { string }
	local c = config or RaritySkins
	local cat = catalog or Catalog
	local problems: { string } = {}
	local seenItem: { [string]: string } = {}
	for familyKey, family in c.Families do
		if typeof(family.model) ~= "string" or typeof(family.piece) ~= "string" then
			table.insert(problems, `{familyKey} : modèle ou pièce manquant`)
		end
		for key, look in family.looks do
			checkLook(`{familyKey}.{key}`, look, problems)
		end
		for itemId, key in family.items do
			local look = family.looks[key]
			local entry = cat.ById[itemId]
			if seenItem[itemId] ~= nil then
				table.insert(problems, `{itemId} : dans deux familles ({seenItem[itemId]}, {familyKey})`)
			end
			seenItem[itemId] = familyKey
			if look == nil then
				table.insert(problems, `{itemId} : habillage {key} inconnu dans {familyKey}`)
			elseif entry == nil then
				table.insert(problems, `{itemId} : absent de Config/Catalog`)
			elseif entry.rarity ~= look.rarity then
				table.insert(problems, `{itemId} : rareté {entry.rarity} contre {look.rarity} pour l'habillage`)
			end
		end
	end
	return problems
end

return RaritySkinRules
