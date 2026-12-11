--!strict
-- SnowmobileSkinRules : règles PURES de l'écran des habillages de la motoneige (liste fermée des choix, schéma de la Remote SnowmobileSkinEquip, possession, règle d'équipement, habillage en vigueur, attributs publiés, état des cartes). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance), testé par tests/unit/SnowmobileSkins.spec. Valeurs : Config/Snowmobile
-- (SkinCards, OriginSkin, Skins, OwnedSkinOrder). Appliqué par Services/SnowmobileService (serveur, AUTORITÉ) ; lu
-- par UI/SnowmobileUi (cartes) à travers les attributs Player SnowmobileSkinChoice / SnowmobileSkinActive /
-- SnowmobileSkinsOwned.
--
-- Choix sauvegardé : collection.snowSkin (sous-clé disque `ms`, Utilities/CollectionSave) :
--   ""        : automatique (le plus rare possédé, SnowmobileRules.SkinOf règles 1 à 4) ; c'est le défaut ;
--   "Origin"  : la motoneige d'origine, même si le joueur possède des habillages ;
--   <id>      : un habillage peint de Config/Snowmobile.Skins, POSSÉDÉ.
-- Le client n'envoie qu'une INTENTION : (skinId?) ; nil = automatique. Le serveur vérifie la liste fermée et la
-- possession (lue dans le profil), jamais une valeur du client.

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Snowmobile = require(script.Parent.Parent.Config.Snowmobile)
local SnowmobileRules = require(script.Parent.SnowmobileRules)

type Config = Snowmobile.SnowmobileConfig

export type Refusal = "Invalid" | "Locked"
export type CardState = "Active" | "Owned" | "Locked"
-- Ce que le client relit dans les attributs : choix sauvegardé ("" automatique), habillage en vigueur au prochain
-- départ ("Origin" si aucun), habillages possédés (origine comprise).
export type View = { choice: string, active: string, owned: { [string]: boolean } }

local SnowmobileSkinRules = {}

SnowmobileSkinRules.Auto = "" -- choix automatique (le plus rare possédé)
SnowmobileSkinRules.MaxIdLength = 32
SnowmobileSkinRules.Separator = ","

-- Identifiant de la liste fermée (cartes de Config/Snowmobile.SkinCards, origine comprise) ?
function SnowmobileSkinRules.IsCard(id: unknown, config: Config?): boolean
	local c = config or Snowmobile
	return typeof(id) == "string"
		and #id >= 1
		and #id <= SnowmobileSkinRules.MaxIdLength
		and table.find(c.SkinCards, id) ~= nil
end

-- Arguments de la Remote SnowmobileSkinEquip : (skinId?) : nil (automatique) ou identifiant de la liste fermée.
-- Rien d'autre (aucun second argument, aucune table, aucun nombre).
function SnowmobileSkinRules.IsValidRequest(skinId: unknown, ...: unknown): boolean
	return select("#", ...) == 0 and (skinId == nil or SnowmobileSkinRules.IsCard(skinId))
end

-- Possession lue dans le profil (collection.owned = { [id] = true }) : l'origine toujours ; un habillage peint s'il est
-- de la liste fermée, au catalogue et POSSÉDÉ. Toute autre forme : non.
function SnowmobileSkinRules.Owns(collection: unknown, id: unknown, config: Config?): boolean
	local c = config or Snowmobile
	if id == c.OriginSkin then
		return true
	end
	if not SnowmobileSkinRules.IsCard(id, c) or c.Skins[id :: string] == nil or Catalog.ById[id :: string] == nil then
		return false
	end
	local owned = if typeof(collection) == "table" then (collection :: any).owned else nil
	return typeof(owned) == "table" and owned[id] == true
end

-- Règle d'équipement (serveur) : (valeur à sauvegarder dans collection.snowSkin, nil) ou (nil, refus).
--   nil        -> "" (automatique, toujours permis) ;
--   inconnu    -> "Invalid" (hors liste fermée, mauvais type) ;
--   non possédé -> "Locked".
function SnowmobileSkinRules.Check(collection: unknown, skinId: unknown, config: Config?): (string?, Refusal?)
	local c = config or Snowmobile
	if skinId == nil then
		return SnowmobileSkinRules.Auto, nil
	end
	if not SnowmobileSkinRules.IsCard(skinId, c) then
		return nil, "Invalid"
	end
	if not SnowmobileSkinRules.Owns(collection, skinId, c) then
		return nil, "Locked"
	end
	return skinId :: string, nil
end

-- Choix sauvegardé relu prudemment : identifiant de la liste fermée encore possédé, sinon "" (automatique).
function SnowmobileSkinRules.ChoiceOf(collection: unknown, config: Config?): string
	local c = config or Snowmobile
	local value = if typeof(collection) == "table" then (collection :: any).snowSkin else nil
	if SnowmobileSkinRules.IsCard(value, c) and SnowmobileSkinRules.Owns(collection, value, c) then
		return value :: string
	end
	return SnowmobileSkinRules.Auto
end

-- Habillage posé au PROCHAIN départ (SnowmobileRules.SkinOf, même règle que le service), "Origin" s'il n'y en a aucun.
function SnowmobileSkinRules.ActiveOf(collection: unknown, config: Config?): string
	local c = config or Snowmobile
	local skin = SnowmobileRules.SkinOf(collection, c)
	return if skin ~= nil and SnowmobileSkinRules.IsCard(skin, c) then skin else c.OriginSkin
end

-- Habillages possédés dans l'ordre des cartes (origine en tête).
function SnowmobileSkinRules.OwnedList(collection: unknown, config: Config?): { string }
	local c = config or Snowmobile
	local list: { string } = {}
	for _, id in c.SkinCards do
		if SnowmobileSkinRules.Owns(collection, id, c) then
			table.insert(list, id)
		end
	end
	return list
end

-- Valeurs des attributs Player publiés par le serveur : (choix, en vigueur, possédés séparés par des virgules).
function SnowmobileSkinRules.Publish(collection: unknown, config: Config?): (string, string, string)
	local c = config or Snowmobile
	return SnowmobileSkinRules.ChoiceOf(collection, c),
		SnowmobileSkinRules.ActiveOf(collection, c),
		table.concat(SnowmobileSkinRules.OwnedList(collection, c), SnowmobileSkinRules.Separator)
end

-- Client : relit les attributs (valeurs inconnues ignorées, origine toujours possédée).
function SnowmobileSkinRules.Parse(choice: unknown, active: unknown, owned: unknown, config: Config?): View
	local c = config or Snowmobile
	local set: { [string]: boolean } = { [c.OriginSkin] = true }
	if typeof(owned) == "string" then
		for id in string.gmatch(owned, "[^,]+") do
			if SnowmobileSkinRules.IsCard(id, c) then
				set[id] = true
			end
		end
	end
	local chosen = if SnowmobileSkinRules.IsCard(choice, c) and set[choice :: string] then choice :: string else ""
	local current = if SnowmobileSkinRules.IsCard(active, c) and set[active :: string]
		then active :: string
		else c.OriginSkin
	return { choice = chosen, active = current, owned = set }
end

-- État d'une carte : "Active" (habillage en vigueur au prochain départ : repère), "Owned" (bouton « Équiper »),
-- "Locked" (pas encore gagné : grisé, cadenas).
function SnowmobileSkinRules.CardState(view: View, id: string): CardState
	if not view.owned[id] then
		return "Locked"
	end
	return if view.active == id then "Active" else "Owned"
end

-- Le choix automatique est-il celui du joueur ?
function SnowmobileSkinRules.IsAuto(view: View): boolean
	return view.choice == SnowmobileSkinRules.Auto
end

return table.freeze(SnowmobileSkinRules)
