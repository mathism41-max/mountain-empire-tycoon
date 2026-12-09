--!strict
-- Rarities (Config) : liste ORDONNÉE des raretés de la collection (identifiant, nom affiché, couleur, style, où on les trouve) (lot G1, DEC-089 à DEC-091). Propriétaire : lead-luau-developer (forme) ; liste et noms : décision du créateur, valeurs : game-economy-designer.
--
-- SEULE source de la liste des raretés : Types/Alpha.Rarities / RarityList en sont dérivées, et aucun type ni codec
-- ne fige leur nombre (Types/Alpha.CosmeticRarity = identifiant de cette table). La sauvegarde ne contient jamais une
-- rareté : seulement des identifiants d'objets (collection.owned), des compteurs de pitié par RÈGLE (Config/EconomyShop)
-- et des bits de pages d'album (indice de la liste Config/EconomyShop.Album). Changer la liste (DEC-091 : 8 -> 7) = modifier cette
-- table et les tables de Config/EconomyShop indexées par rareté (chances, éclats, prix, pages), puis relancer
-- Utilities/LiveChecks (tests/unit/LiveContracts.spec) ; à faire AVANT le lancement (ordre des pages = bits sauvegardés).
--
-- Liste en vigueur : DEC-091 (créateur, 2026-12-09) : 7 raretés. Basique fusionnée dans Commun ; Divine remplace
-- Céleste ; Limited remplace Aurore (objets d'ÉVÉNEMENTS seulement : jamais en coffre ni en vitrine, aucun compte à
-- rebours). Couleurs et styles du créateur ; teintes exactes à ajuster par ui-ux (Mythique « à ajuster »).
-- Le nom affiché est ici une valeur par défaut : le texte de l'interface reste dans UI/Strings (ui-ux).

export type RarityStyle = "Solid" | "Shine" | "Rainbow" | "Chameleon"

export type RaritySpec = {
	id: string, -- identifiant publié et lu dans la Config (jamais sauvegardé) ; lettres seulement
	name: string, -- nom affiché par défaut (français)
	color: Color3,
	style: RarityStyle, -- rendu du cadre (Solid, Shine = brillant, Rainbow = arc-en-ciel, Chameleon = caméléon)
	inChests: boolean, -- peut sortir d'un coffre (chances > 0 autorisées)
	inShop: boolean, -- peut être vendue dans la vitrine du jour
}

local function rarity(
	id: string,
	name: string,
	color: Color3,
	style: RarityStyle,
	inChests: boolean,
	inShop: boolean
): RaritySpec
	return table.freeze({ id = id, name = name, color = color, style = style, inChests = inChests, inShop = inShop })
end

-- Ordre = rang (du plus courant au plus rare). Couleurs : valeurs de départ pour la charte (ui-ux, DEC-076).
local LIST: { RaritySpec } = table.freeze({
	rarity("Common", "Commun", Color3.fromRGB(96, 186, 96), "Solid", true, true), -- vert
	rarity("Rare", "Rare", Color3.fromRGB(70, 130, 220), "Solid", true, true), -- bleu
	rarity("Epic", "Épique", Color3.fromRGB(150, 80, 200), "Solid", true, true), -- violet
	rarity("Legendary", "Légendaire", Color3.fromRGB(226, 176, 60), "Shine", true, true), -- or
	rarity("Mythic", "Mythique", Color3.fromRGB(220, 50, 60), "Shine", true, true), -- rouge brillant (à ajuster)
	rarity("Divine", "Divine", Color3.fromRGB(240, 200, 90), "Rainbow", true, false), -- arc-en-ciel doré
	rarity("Limited", "Limitée", Color3.fromRGB(20, 20, 24), "Chameleon", false, false), -- noir caméléon brillant
})

local seen: { [string]: boolean } = {}
for _, spec in LIST do
	assert(string.match(spec.id, "^%a+$") ~= nil, `[Config.Rarities] identifiant invalide {spec.id}`)
	assert(not seen[spec.id], `[Config.Rarities] identifiant en double {spec.id}`)
	seen[spec.id] = true
end
assert(#LIST >= 2 and #LIST <= 16, "[Config.Rarities] 2 à 16 raretés")

return table.freeze({
	List = LIST,
})
