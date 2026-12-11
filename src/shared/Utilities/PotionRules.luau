--!strict
-- PotionRules : potions du catalogue v7 (COFFRES_V7 §5.1 à §5.4) : boire une charge, minuteurs, tasses actives, thermos et affiche, calcul PUR sur des COPIES. Propriétaire : lead-luau-developer.
-- Valeurs : Config/EconomyShop.Surprises (chocolat), Config/ItemCapabilities.Potions (thermos, affiche). Charges et fins
-- sauvegardées dans la collection (`pc`, `pa` : Utilities/CollectionSave). Testé : tests/unit/ItemsV7.spec.
--
-- Chocolat chaud (PotionLuckCocoa) : +25 % de chance de variantes 10 min par tasse ; 2 tasses actives au plus, chacune
--   son minuteur ; une 3e est REFUSÉE (« CupsFull ») et la charge n'est pas dépensée.
-- Thermos (PotionSpeed) : +10 % de vitesse hors course 10 min ; en boire un autre ajoute 10 min, 30 min au plus.
-- Affiche (PosterAdvert) : ×1,2 sur la recette « Customer » 15 min ; une autre ajoute 15 min, 30 min au plus.
-- Prolonger au-delà du plafond est REFUSÉ (« AtMax ») quand moins de 60 s seraient ajoutées : la charge reste.

local CollectionSave = require(script.Parent.CollectionSave)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local ItemCapabilities = require(script.Parent.Parent.Config.ItemCapabilities)

export type PotionEnds = CollectionSave.PotionEnds
export type DrinkError = "UnknownPotion" | "NoCharge" | "CupsFull" | "AtMax"
export type DrinkResult = { potions: { [string]: number }, ends: PotionEnds, effect: "Cocoa" | "Speed" | "Poster" }

local PotionRules = {}

PotionRules.CocoaId = "PotionLuckCocoa"
PotionRules.SpeedId = "PotionSpeed"
PotionRules.PosterId = "PosterAdvert"
PotionRules.AuroraId = "SkyAurora" -- aurore boréale (ItemsV7Service, AuroraRules) : pas une potion, même Remote

-- DEC-136 point 2 : identifiants acceptés par la Remote ConsumableUse (lancement HORS du sac).
local USABLE: { [string]: boolean } = {
	PotionLuckCocoa = true,
	PotionSpeed = true,
	PosterAdvert = true,
	SkyAurora = true,
}
PotionRules.Usable = table.freeze(USABLE)

-- Schéma de ConsumableUse : exactement 1 argument, identifiant de la liste fermée (jamais d'erreur).
function PotionRules.ValidUse(...: unknown): boolean
	if select("#", ...) ~= 1 then
		return false
	end
	local id = ...
	return typeof(id) == "string" and USABLE[id] == true
end

local MIN_GAIN = 60 -- s : en dessous, une prolongation est refusée (la charge reste)

local function extend(current: number, now: number, minutes: number, maxMinutes: number): number?
	local from = math.max(current, now)
	local target = math.min(from + minutes * 60, now + maxMinutes * 60)
	if target - from < MIN_GAIN then
		return nil
	end
	return target
end

-- Boire une charge de `itemId` (COPIES renvoyées ; les tables d'entrée ne sont jamais modifiées).
function PotionRules.Drink(
	potions: { [string]: number },
	ends: PotionEnds,
	itemId: string,
	now: number
): (DrinkResult?, DrinkError?)
	if table.find(CollectionSave.PotionIds, itemId) == nil then
		return nil, "UnknownPotion"
	end
	local charges = potions[itemId] or 0
	if charges < 1 then
		return nil, "NoCharge"
	end
	local nextEnds: PotionEnds = table.clone(ends)
	local effect: "Cocoa" | "Speed" | "Poster"
	local surprises = EconomyShop.Surprises
	local P = ItemCapabilities.Potions
	if itemId == PotionRules.CocoaId then
		local duration = surprises.CocoaMinutes * 60
		if nextEnds.cocoa1 <= now then
			nextEnds.cocoa1 = now + duration
		elseif nextEnds.cocoa2 <= now and surprises.CocoaMaxCups >= 2 then
			nextEnds.cocoa2 = now + duration
		else
			return nil, "CupsFull"
		end
		effect = "Cocoa"
	elseif itemId == PotionRules.SpeedId then
		local target = extend(nextEnds.speed, now, P.SpeedMinutes, P.SpeedMaxMinutes)
		if target == nil then
			return nil, "AtMax"
		end
		nextEnds.speed = target
		effect = "Speed"
	else
		local target = extend(nextEnds.poster, now, P.AffluenceMinutes, P.AffluenceMaxMinutes)
		if target == nil then
			return nil, "AtMax"
		end
		nextEnds.poster = target
		effect = "Poster"
	end
	local nextPotions = table.clone(potions)
	nextPotions[itemId] = charges - 1
	return { potions = nextPotions, ends = nextEnds, effect = effect }, nil
end

-- Tasses de chocolat actives (0, 1 ou 2).
function PotionRules.CocoaCups(ends: PotionEnds, now: number): number
	local cups = 0
	if ends.cocoa1 > now then
		cups += 1
	end
	if ends.cocoa2 > now then
		cups += 1
	end
	return math.min(cups, EconomyShop.Surprises.CocoaMaxCups)
end

function PotionRules.SpeedActive(ends: PotionEnds, now: number): boolean
	return ends.speed > now
end

function PotionRules.PosterActive(ends: PotionEnds, now: number): boolean
	return ends.poster > now
end

-- Vitesse hors course du thermos (fraction, 0 en course) : entre dans le plafond +50 % de CapabilityRules.
function PotionRules.SpeedBonus(ends: PotionEnds, now: number, racing: boolean): number
	if racing or not PotionRules.SpeedActive(ends, now) then
		return 0
	end
	return ItemCapabilities.Potions.SpeedPct / 100
end

return table.freeze(PotionRules)
