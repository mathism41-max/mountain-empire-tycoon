--!strict
-- MultRules : règles PURES des achats qui multiplient la recette (DEC-172, DEC-173 variante D(a)) : palier ouvert, facteur de recette déduit du profil, prix d'un achat, gain affiché. Propriétaire : lead-luau-developer.
--
-- Lot 1 de docs/design/BRANCHEMENT_DEC172.md : AUCUN service ne l'appelle (Features.MultiplicativeBuys = false).
-- Aucun service ni Instance : testé par tests/unit/MultRules.spec. Contrat : Types/Mult (clés d'achat, forme de la
-- Config). Valeurs : Config/EconomyMult (générée par l'économie, jamais modifiée ici).
-- - Le facteur se DÉDUIT du profil (upgrades, crew, station, v1, gc, ac, vg, vn, vl, onboarding) : aucun champ
--   sauvegardé en plus ; démolir ou retirer un objet retire son bonus au calcul suivant.
-- - Paliers consécutifs (comme RenownTier) : le palier p est ouvert si son ouvreur est possédé ET les paliers 1..p-1 le
--   sont. Ouvreur absent de la Config : palier FERMÉ (fermé par défaut). Un achat d'un palier encore fermé ne compte pas.
-- - Facteur = produit des Jump des paliers ouverts × produit des (1 + Gain) des achats possédés de ces paliers, borné à
--   [1, MAX_FACTOR], jamais NaN ni infini (Jump <= 1 ou Gain < 0 ou non fini : ignorés).
-- - Configuration injectable (tests) ; par défaut Config/EconomyMult. Sans Opener ni Keys (Config du 2026-12-13) :
--   facteur 1 pour tout profil.
--
-- API (pure) :
--   MultRules.OwnsKey(data, key): boolean
--   MultRules.TierOf(data, config?): number
--   MultRules.Compute(data, config?): MultInfo
--   MultRules.Factor(data, config?): number
--   MultRules.Slot(key, config?): MultSlot?            -- place d'une clé (palier, rang, prix, multiplicateur)
--   MultRules.PriceFor(key, config?): number?          -- prix de la Config (nil : clé inconnue)
--   MultRules.Gain(revenue, key, config?): number      -- € par seconde ajoutés par cet achat (affichage, arrondi bas)

local AfterChalet = require(script.Parent.Parent.Config.AfterChalet)
local AfterChaletRules = require(script.Parent.AfterChaletRules)
local EconomyMult = require(script.Parent.Parent.Config.EconomyMult)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultTypes = require(script.Parent.Parent.Types.Mult)
local SummitRules = require(script.Parent.SummitRules)
local UpgradeRules = require(script.Parent.UpgradeRules)
local V1Save = require(script.Parent.V1Save)
local VillageLevelRules = require(script.Parent.VillageLevelRules)
local VillageRules = require(script.Parent.VillageRules)

type EconomyMultConfig = MultTypes.EconomyMultConfig
type MultTierSpec = MultTypes.MultTierSpec
type MultSlot = MultTypes.MultSlot
type MultInfo = MultTypes.MultInfo

local MultRules = {}

local MAX_FACTOR = 1e12
MultRules.MaxFactor = MAX_FACTOR

-- La Config générée n'a pas d'annotation de type : forme vérifiée à son chargement (asserts de Config/EconomyMult).
local DEFAULT: EconomyMultConfig = (EconomyMult :: any) :: EconomyMultConfig

-- Entier >= 0 fini, sinon 0 (champ de sauvegarde abîmé).
local function count(value: unknown): number
	return if typeof(value) == "number"
			and value == value
			and value >= 0
			and value < math.huge
		then math.floor(value)
		else 0
end

local function tableOr(value: unknown): { [any]: any }
	return if typeof(value) == "table" then value :: any else {}
end

-- Nombre fini (ni NaN ni infini).
local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

-- Premier objet (plus petit identifiant) du genre `kind` parmi les bâtiments et les remontées de la station.
local function firstObject(data: any, kind: string): any?
	local station = tableOr(data.station)
	local best: any = nil
	for _, list in { tableOr(station.buildings), tableOr(station.lifts) } do
		for _, object in list do
			if
				typeof(object) == "table"
				and object.kind == kind
				and typeof(object.id) == "number"
				and (best == nil or object.id < best.id)
			then
				best = object
			end
		end
	end
	return best
end

-- Pastilles de la ligne `line` : installation fixe sous sa clé (genre), sinon premier objet du genre.
local function lineSteps(data: any, kind: string, line: string): number
	local upgrades = tableOr(data.upgrades)
	local key: string? = nil
	if UpgradeRules.FixtureIds[kind] ~= nil then
		key = kind
	else
		local object = firstObject(data, kind)
		if object then
			key = UpgradeRules.KeyFor(object.id)
		end
	end
	if key == nil then
		return 0
	end
	return count(tableOr(upgrades[key])[line])
end

local CHALET_INDEX: { [string]: number } = {}
for index, id in AfterChalet.Order do
	CHALET_INDEX[id] = index
end

-- La clé d'achat `key` (Types/Mult) est-elle possédée par ce profil ? Clé inconnue ou mal formée : false.
function MultRules.OwnsKey(data: any, key: string): boolean
	if typeof(data) ~= "table" or typeof(key) ~= "string" then
		return false
	end
	if key == "CARNET" then
		local onboarding = data.onboarding
		return typeof(onboarding) == "table" and onboarding.phase == "FreeBuild"
	end
	local prefix, rest = string.match(key, "^(%u+%d?):(.+)$")
	if prefix == nil or rest == nil then
		return false
	end
	if prefix == "UP" then
		local kind, line, n = string.match(rest, "^(%w+)/(%w+)#(%d+)$")
		return kind ~= nil and line ~= nil and lineSteps(data, kind, line) >= (tonumber(n) :: number)
	elseif prefix == "LVL" then
		local kind, n = string.match(rest, "^(%w+)#(%d+)$")
		local object = if kind then firstObject(data, kind) else nil
		return object ~= nil and count(object.level) >= (tonumber(n) :: number)
	elseif prefix == "CREW" then
		local post, what = string.match(rest, "^(%w+)/(%w+)$")
		local record = if post then tableOr(tableOr(data.crew)[post]) else {}
		if what == "Hire" then
			return record.hired == true
		end
		local trait, n = string.match(rest, "^%w+/(%w+)#(%d+)$")
		return trait ~= nil and record.hired == true and count(tableOr(record.traits)[trait]) >= (tonumber(n) :: number)
	elseif prefix == "BUILD" then
		for _, object in tableOr(tableOr(data.station).buildings) do
			if typeof(object) == "table" and object.kind == rest then
				return true
			end
		end
		return false
	elseif prefix == "V1" then
		return V1Save.HasPlate(count(data.v1), rest :: any)
	elseif prefix == "GC" then
		return SummitRules.HasId(count(data.gc), rest)
	elseif prefix == "AC" then
		local chalet, n = string.match(rest, "^(%a+)#(%d+)$")
		local index = if chalet then CHALET_INDEX[chalet] else nil
		local piece = tonumber(n)
		if index == nil or piece == nil or piece < 1 or piece > AfterChaletRules.PieceCount(index) then
			return false
		end
		return AfterChaletRules.Has(count(data.ac), index, piece)
	elseif prefix == "VIL" then
		return VillageRules.HasId(count(data.vg), rest)
	elseif prefix == "VLV" then
		local index = VillageLevelRules.IndexOf(rest)
		return index ~= nil and VillageLevelRules.Has(count(data.vn), index)
	elseif prefix == "LOT" then
		local n = tonumber(rest)
		return n ~= nil and VillageRules.HasLot(count(data.vl), n)
	end
	return false
end

-- Palier : dernier palier d'une suite CONSÉCUTIVE d'ouvreurs possédés (0 au départ ou sans ouvreur dans la Config).
function MultRules.TierOf(data: any, config: EconomyMultConfig?): number
	local tier = 0
	for _, spec in (config or DEFAULT).Tiers do
		local opener = spec.Opener
		if opener == nil or not MultRules.OwnsKey(data, opener) then
			break
		end
		tier = spec.Tier
	end
	return tier
end

-- Multiplicateur valide d'un saut (> 1, fini) ou d'un bonus (1 + Gain, Gain >= 0 fini) ; 1 sinon.
local function jumpOf(spec: MultTierSpec): number
	return if finite(spec.Jump) and spec.Jump > 1 then spec.Jump else 1
end

local function gainOf(spec: MultTierSpec): number
	return if finite(spec.Gain) and spec.Gain >= 0 then 1 + spec.Gain else 1
end

-- Palier ouvert, facteur borné et nombre d'achats comptés.
function MultRules.Compute(data: any, config: EconomyMultConfig?): MultInfo
	local source = config or DEFAULT
	local tier = MultRules.TierOf(data, source)
	local factor, owned = 1, 0
	for _, spec in source.Tiers do
		if spec.Tier > tier then
			break
		end
		factor *= jumpOf(spec)
		local step = gainOf(spec)
		for _, key in spec.Keys or {} do
			if MultRules.OwnsKey(data, key) then
				owned += 1
				factor *= step
			end
		end
		if factor >= MAX_FACTOR then
			factor = MAX_FACTOR
		end
	end
	if not finite(factor) or factor < 1 then
		factor = 1
	end
	return { tier = tier, factor = math.min(factor, MAX_FACTOR), owned = owned }
end

function MultRules.Factor(data: any, config: EconomyMultConfig?): number
	return MultRules.Compute(data, config).factor
end

-- Place d'une clé dans la Config (ouvreur : rang 0, prix OpenerPrice, multiplicateur Jump), nil si inconnue.
function MultRules.Slot(key: string, config: EconomyMultConfig?): MultSlot?
	if typeof(key) ~= "string" then
		return nil
	end
	for _, spec in (config or DEFAULT).Tiers do
		if spec.Opener == key then
			local jump = jumpOf(spec)
			return { tier = spec.Tier, index = 0, price = spec.OpenerPrice, multiplier = jump, bonus = jump - 1 }
		end
		for index, candidate in spec.Keys or {} do
			if candidate == key then
				local price = spec.Prices[index]
				if price == nil then
					return nil
				end
				local step = gainOf(spec)
				return {
					tier = spec.Tier,
					index = index,
					price = price,
					multiplier = step,
					bonus = if step > 1 then spec.Gain else 0,
				}
			end
		end
	end
	return nil
end

-- Prix d'un achat lu dans la Config (jamais chez le client) ; nil : clé inconnue (le serveur garde alors son prix d'avant).
function MultRules.PriceFor(key: string, config: EconomyMultConfig?): number?
	local slot = MultRules.Slot(key, config)
	if slot == nil or not finite(slot.price) or slot.price < 0 then
		return nil
	end
	return math.floor(slot.price)
end

-- € par seconde AJOUTÉS par l'achat `key` à une recette de `revenue` € par seconde (affichage seulement, lot 5) :
-- recette × part ajoutée (Gain, ou Jump − 1 pour un ouvreur), arrondi vers le bas, dans [0, Limits.MaxCents].
-- 0 : clé inconnue ou recette invalide.
function MultRules.Gain(revenue: number, key: string, config: EconomyMultConfig?): number
	local slot = MultRules.Slot(key, config)
	if slot == nil or not finite(revenue) or revenue <= 0 then
		return 0
	end
	local gain = revenue * slot.bonus
	if not finite(gain) or gain <= 0 then
		return 0
	end
	return math.min(math.floor(gain), Limits.MaxCents)
end

return table.freeze(MultRules)
