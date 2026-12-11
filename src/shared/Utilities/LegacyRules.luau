--!strict
-- LegacyRules : règles PURES de la famille « Héritage de Steve » (DEC-147) : cosmétiques d'un cadeau, remise unique, montée des skins, choix du skin porté, codage de la sauvegarde (bits hors de l'ordre des coffres), progression d'un objet. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/SteveLegacy.spec. Appliqué par DailyRules (ouverture, migration) et
-- DailyGiftService (choix du skin porté, attributs). Config : Config/SteveLegacy (objets, raretés), Config/Rarities (rang).
-- Toutes les fonctions rendent des COPIES : l'entrée n'est jamais modifiée.

local Rarities = require(script.Parent.Parent.Config.Rarities)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local SteveLegacy = require(script.Parent.Parent.Config.SteveLegacy)

type LegacyData = Refonte.LegacyData
type DaySpec = Refonte.DailyDaySpec
type LegacyItem = SteveLegacy.LegacyItem

local LegacyRules = {}

LegacyRules.MaxItems = 48 -- bits sauvegardés au plus (entier sûr < 2^53)
LegacyRules.Off = "Off" -- choix « ne rien porter » pour un objet
LegacyRules.Auto = "Auto" -- choix « le plus haut skin possédé » (rien n'est sauvegardé)
LegacyRules.MaxChoiceLength = 32

local BY_ID: { [string]: LegacyItem } = {}
local INDEX: { [string]: number } = {}
for index, entry in SteveLegacy.Items do
	BY_ID[entry.id] = entry
	INDEX[entry.id] = index
end
local RANK: { [string]: number } = {}
for index, spec in Rarities.List do
	RANK[spec.id] = index
end

-- Fiche d'un objet (nil : inconnu).
function LegacyRules.Spec(id: unknown): LegacyItem?
	if typeof(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

-- Vrai si `id` est un objet de la famille Héritage (même retiré).
function LegacyRules.IsLegacy(id: unknown): boolean
	return LegacyRules.Spec(id) ~= nil
end

-- Rang de rareté d'un objet : position de sa rareté dans Config/Rarities.List (0 : monument ou inconnu).
function LegacyRules.RankOf(id: unknown): number
	local spec = LegacyRules.Spec(id)
	local rarity = if spec then spec.rarity else nil
	return if rarity then RANK[rarity] or 0 else 0
end

-- Rareté d'un objet (identifiant de Config/Rarities), nil pour un monument.
function LegacyRules.RarityOf(id: unknown): string?
	local spec = LegacyRules.Spec(id)
	return if spec then spec.rarity else nil
end

-- Skins d'un objet, du rang le plus bas au plus haut (objets retirés exclus).
function LegacyRules.Ladder(object: string): { string }
	local out: { string } = {}
	for _, entry in SteveLegacy.Items do
		if entry.object == object and entry.retired ~= true then
			table.insert(out, entry.id)
		end
	end
	table.sort(out, function(a: string, b: string): boolean
		local ra, rb = LegacyRules.RankOf(a), LegacyRules.RankOf(b)
		if ra ~= rb then
			return ra < rb
		end
		return INDEX[a] < INDEX[b]
	end)
	return out
end

-- Cosmétiques du cadeau à donner (DEC-148 : à tous, aucune piste payante). Identifiants inconnus ou retirés : ignorés.
function LegacyRules.CosmeticsOf(spec: DaySpec?): { string }
	local give: { string } = {}
	local list = if spec then spec.cosmetics else nil
	for _, id in list or {} do
		local known = LegacyRules.Spec(id)
		if known ~= nil and known.retired ~= true then
			table.insert(give, id)
		end
	end
	return give
end

local function copy(legacy: LegacyData?): LegacyData
	if legacy == nil then
		return { owned = {}, worn = {} }
	end
	return { owned = table.clone(legacy.owned), worn = table.clone(legacy.worn) }
end

-- Remise : ajoute les objets pas encore possédés. Renvoie (nouvel état, objets RÉELLEMENT donnés, dans l'ordre).
-- Un objet déjà possédé n'est jamais redonné. Un skin plus haut que celui choisi pour son objet remplace le précédent
-- (le choix revient à « le plus haut ») ; un objet mis sur « rien » (Off) le reste.
function LegacyRules.Grant(legacy: LegacyData?, ids: { string }): (LegacyData?, { string })
	local granted: { string } = {}
	local out = copy(legacy)
	for _, id in ids do
		local spec = LegacyRules.Spec(id)
		if spec == nil or out.owned[id] == true then
			continue
		end
		out.owned[id] = true
		table.insert(granted, id)
		local choice = out.worn[spec.object]
		if choice ~= nil and choice ~= LegacyRules.Off and LegacyRules.RankOf(id) > LegacyRules.RankOf(choice) then
			out.worn[spec.object] = nil
		end
	end
	if #granted == 0 then
		return legacy, granted
	end
	return out, granted
end

-- Objet porté pour `object` : le choix du joueur s'il est possédé, rien si "Off", sinon le plus haut skin possédé.
function LegacyRules.Worn(legacy: LegacyData?, object: string): string?
	if legacy == nil then
		return nil
	end
	local choice = legacy.worn[object]
	if choice == LegacyRules.Off then
		return nil
	end
	if choice ~= nil and legacy.owned[choice] == true then
		local spec = LegacyRules.Spec(choice)
		if spec and spec.object == object and spec.retired ~= true then
			return choice
		end
	end
	local best: string? = nil
	for _, id in LegacyRules.Ladder(object) do
		if legacy.owned[id] == true then
			best = id -- échelle croissante : le dernier possédé est le plus haut
		end
	end
	return best
end

-- Objets possédés d'un objet (dans l'ordre de l'échelle), et taille de l'échelle (barre « 1/5 »).
function LegacyRules.Progress(legacy: LegacyData?, object: string): (number, number)
	local ladder = LegacyRules.Ladder(object)
	local count = 0
	for _, id in ladder do
		if legacy and legacy.owned[id] == true then
			count += 1
		end
	end
	return count, #ladder
end

-- Choix des options d'un objet pour l'écran : skins possédés (échelle croissante) puis "Off".
function LegacyRules.Choices(legacy: LegacyData?, object: string): { string }
	local out: { string } = {}
	for _, id in LegacyRules.Ladder(object) do
		if legacy and legacy.owned[id] == true then
			table.insert(out, id)
		end
	end
	if #out > 0 then
		table.insert(out, LegacyRules.Off)
	end
	return out
end

-- Intention du client LegacyWear(object, choice) : deux chaînes courtes, objet connu (forme seulement).
function LegacyRules.IsValidWearRequest(...: unknown): boolean
	if select("#", ...) ~= 2 then
		return false
	end
	local object, choice = ...
	return typeof(object) == "string"
		and SteveLegacy.Objects[object] ~= nil
		and typeof(choice) == "string"
		and #choice >= 1
		and #choice <= LegacyRules.MaxChoiceLength
		and string.match(choice, "^%a[%w]*$") ~= nil
end

-- Choix du skin porté : (accepté, refus, nouvel état). `choice` : un objet POSSÉDÉ de cet objet, "Off" ou "Auto".
-- Refus : "Invalid" (objet inconnu ou non choisissable, choix d'un autre objet), "NotOwned" (rien possédé, ou skin
-- pas possédé). Rien ne s'achète ici.
function LegacyRules.Choose(legacy: LegacyData?, object: string, choice: string): (boolean, string?, LegacyData?)
	local objectSpec = SteveLegacy.Objects[object]
	if objectSpec == nil or not objectSpec.choosable then
		return false, "Invalid", nil
	end
	local count = LegacyRules.Progress(legacy, object)
	if legacy == nil or count == 0 then
		return false, "NotOwned", nil
	end
	local out = copy(legacy)
	if choice == LegacyRules.Auto then
		out.worn[object] = nil
	elseif choice == LegacyRules.Off then
		out.worn[object] = LegacyRules.Off
	else
		local spec = LegacyRules.Spec(choice)
		if spec == nil or spec.object ~= object or spec.retired == true then
			return false, "Invalid", nil
		end
		if legacy.owned[choice] ~= true then
			return false, "NotOwned", nil
		end
		-- Le plus haut possédé = « automatique » : rien à sauvegarder (les skins suivants le remplaceront).
		local best: string? = nil
		for _, id in LegacyRules.Ladder(object) do
			if legacy.owned[id] == true then
				best = id
			end
		end
		out.worn[object] = if choice == best then nil else choice
	end
	return true, nil, out
end

-- ===== Sauvegarde (champ daily : `lo` = bits des objets possédés, `lw` = choix non automatiques) =====

-- (bits, choix) ; (nil, nil) si rien n'est possédé (clés absentes sur le disque).
function LegacyRules.Encode(legacy: LegacyData?): (number?, { [string]: string }?)
	if legacy == nil then
		return nil, nil
	end
	local bits = 0
	for id in legacy.owned do
		local index = INDEX[id]
		if index ~= nil and index <= LegacyRules.MaxItems then
			bits += 2 ^ (index - 1)
		end
	end
	if bits == 0 then
		return nil, nil
	end
	local worn: { [string]: string } = {}
	local any = false
	for object, choice in legacy.worn do
		if SteveLegacy.Objects[object] ~= nil then
			worn[object] = choice
			any = true
		end
	end
	return bits, if any then worn else nil
end

-- Décodage défensif : bits hors de la liste ou valeur illisible écartés ; choix d'un objet inconnu, d'un skin non
-- possédé ou d'un autre objet écartés. Renvoie (état ou nil, corrections).
function LegacyRules.Decode(bitsRaw: unknown, wornRaw: unknown): (LegacyData?, number)
	local fixes = 0
	if bitsRaw == nil then
		if wornRaw ~= nil then
			fixes += 1
		end
		return nil, fixes
	end
	if typeof(bitsRaw) ~= "number" or bitsRaw ~= bitsRaw or bitsRaw < 0 or bitsRaw >= 2 ^ LegacyRules.MaxItems then
		return nil, fixes + 1
	end
	local bits = math.floor(bitsRaw :: number)
	if bits ~= bitsRaw then
		fixes += 1
	end
	local owned: { [string]: boolean } = {}
	local index = 1
	local rest = bits
	while rest > 0 do
		if rest % 2 == 1 then
			local entry = SteveLegacy.Items[index]
			if entry then
				owned[entry.id] = true
			else
				fixes += 1 -- bit d'un objet inconnu (serveur plus récent ?) : écarté
			end
		end
		rest = rest // 2
		index += 1
	end
	local worn: { [string]: string } = {}
	if typeof(wornRaw) == "table" then
		for object, choice in wornRaw :: { [any]: any } do
			local spec = LegacyRules.Spec(choice)
			local valid = typeof(object) == "string"
				and SteveLegacy.Objects[object] ~= nil
				and (choice == LegacyRules.Off or (spec ~= nil and spec.object == object and owned[choice] == true))
			if valid then
				worn[object] = choice
			else
				fixes += 1
			end
		end
	elseif wornRaw ~= nil then
		fixes += 1
	end
	if next(owned) == nil then
		return nil, fixes
	end
	return { owned = owned, worn = worn }, fixes
end

-- ===== Attributs Player (affichage chez tous les clients ; jamais une autorité) =====
export type Published = {
	owned: string, -- identifiants possédés, séparés par des virgules (ordre de la Config)
	skis: string, -- rareté du skin des skis porté ("" : rien)
	trail: string, -- rareté de la traînée portée ("" : rien)
	dog: string, -- rareté du chien porté ("" : rien ; compagnon animé à venir avec l'Art)
	cabin: boolean, -- cabine-œuf possédée (posée à sa place fixe)
}

function LegacyRules.Publish(legacy: LegacyData?): Published
	local owned: { string } = {}
	for _, entry in SteveLegacy.Items do
		if legacy and legacy.owned[entry.id] == true and entry.retired ~= true then
			table.insert(owned, entry.id)
		end
	end
	local function rarity(object: string): string
		return LegacyRules.RarityOf(LegacyRules.Worn(legacy, object)) or ""
	end
	return {
		owned = table.concat(owned, ","),
		skis = rarity("SteveSkis"),
		trail = rarity("SteveTrail"),
		dog = rarity("SteveDog"),
		cabin = legacy ~= nil and legacy.owned.SteveEggCabin == true,
	}
end

-- Liste des identifiants possédés lue dans l'attribut (client) ; identifiants inconnus écartés.
function LegacyRules.ParseOwned(text: unknown): LegacyData?
	if typeof(text) ~= "string" or text == "" then
		return nil
	end
	local owned: { [string]: boolean } = {}
	for id in string.gmatch(text :: string, "[^,]+") do
		if BY_ID[id] then
			owned[id] = true
		end
	end
	return if next(owned) then { owned = owned, worn = {} } else nil
end

return table.freeze(LegacyRules)
