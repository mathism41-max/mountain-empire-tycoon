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
-- - Facteur = produit des Jump des paliers ouverts × produit des (1 + Gains[clé]) des achats possédés de ces paliers
--   (Gain du palier si la clé n'a pas de valeur propre), borné à [1, MAX_FACTOR], jamais NaN ni infini (Jump <= 1, gain
--   négatif ou non fini : ignorés).
-- - Configuration injectable (tests) ; par défaut Config/EconomyMult (Version 2, lot 0 bis : Opener, Keys, Gains). Un
--   palier sans Opener reste fermé.
--
-- API (pure) :
--   MultRules.OwnsKey(data, key): boolean
--   MultRules.TierOf(data, config?): number
--   MultRules.Compute(data, config?): MultInfo
--   MultRules.Factor(data, config?): number
--   MultRules.Slot(key, config?): MultSlot?            -- place d'une clé (palier, rang, prix, multiplicateur)
--   MultRules.PriceFor(key, config?): number?          -- prix de la Config (nil : clé inconnue)
--   MultRules.Gain(revenue, key, config?): number      -- € par seconde ajoutés par cet achat (affichage, arrondi bas)
--   MultRules.CustomerCredit(cents, renown?, spend, mult): number -- lot 2 : crédit client (VisitorService)
--   MultRules.ApplyFactor(cents, mult): number         -- lot 2 : nuit d'hôtel, hôte VIP, « +x € » affichés
--   MultRules.OpenTier(data): number?                  -- test PS5 14/12 : palier ouvert (nil drapeau éteint)
--   MultRules.Sellable(data, key): boolean             -- test PS5 14/12 : clé d'un palier fermé ni vendue ni montrée
-- Lot 2 : le serveur lit le facteur par EconomyService.GetMultFactor (cache) ; l'interrupteur et les prix sont dans
-- Utilities/MultPrices (sans dépendance : lu par les règles de prix, lot 3).

local AfterChalet = require(script.Parent.Parent.Config.AfterChalet)
local AfterChaletRules = require(script.Parent.AfterChaletRules)
local EconomyMult = require(script.Parent.Parent.Config.EconomyMult)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultPrices = require(script.Parent.MultPrices)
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

-- Lot 5 (point 1 du Studio Director, 2026-12-13) : l'objet `id` est-il le PREMIER de son genre (plus petit identifiant
-- parmi bâtiments et remontées) ? Seul le premier porte les clés « UP: » et « LVL: » du bonus : les autres objets du
-- genre paient le prix d'avant (UpgradeRules.CheckStep `secondary`, EconomyRules.UpgradeCost).
function MultRules.IsFirstOfKind(data: any, kind: unknown, id: unknown): boolean
	if typeof(data) ~= "table" or typeof(kind) ~= "string" or typeof(id) ~= "number" then
		return false
	end
	local object = firstObject(data, kind)
	return object ~= nil and object.id == id
end

-- Autre objet du genre `kind` que `id` dans la station ? (prix de reconstruction : l'objet rebâti après une
-- démolition ne serait pas le premier s'il en reste un autre).
function MultRules.HasOtherOfKind(data: any, kind: unknown, id: unknown): boolean
	if typeof(data) ~= "table" or typeof(kind) ~= "string" then
		return false
	end
	local station = tableOr(data.station)
	for _, list in { tableOr(station.buildings), tableOr(station.lifts) } do
		for _, object in list do
			if typeof(object) == "table" and object.kind == kind and object.id ~= id then
				return true
			end
		end
	end
	return false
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
		local post, what = string.match(rest, "^(%w+)/(%w+)")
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

-- DEC-183 : une clé du grand chalet ou de l'après-chalet ne compte pas dans la part qui ouvre le palier suivant (le chalet ne
-- bloque plus rien).
local function countsForShare(key: string): boolean
	local prefix = string.sub(key, 1, 3)
	return prefix ~= "GC:" and prefix ~= "AC:"
end

-- Part (0..1) des achats hors chalet de `spec` que le profil possède ; 1 si le palier n'en a aucun.
local function ownedShare(data: any, spec: MultTierSpec): number
	local total, owned = 0, 0
	for _, key in spec.Keys or {} do
		if countsForShare(key) then
			total += 1
			if MultRules.OwnsKey(data, key) then
				owned += 1
			end
		end
	end
	return if total == 0 then 1 else owned / total
end

-- DEC-187 (Q3, 16/12) : palier suivant ouvert par une part d'achats (OpenShare) : achats comptés possédés du palier
-- ouvert et nombre qu'il en faut (« 72 / 90 achats »). nil si le palier suivant a un ouvreur, ou s'il n'y en a plus.
function MultRules.NextShare(data: any, config: EconomyMultConfig?): (number?, number?)
	local source = config or DEFAULT
	local tier = MultRules.TierOf(data, source)
	local current: MultTierSpec? = nil
	for _, spec in source.Tiers do
		if spec.Tier == tier then
			current = spec
		elseif spec.Tier == tier + 1 then
			local share = spec.OpenShare
			if current == nil or spec.Opener ~= nil or not finite(share) or (share :: number) <= 0 then
				return nil, nil
			end
			local total, owned = 0, 0
			for _, key in (current :: MultTierSpec).Keys or {} do
				if countsForShare(key) then
					total += 1
					if MultRules.OwnsKey(data, key) then
						owned += 1
					end
				end
			end
			return owned, math.ceil(total * (share :: number) - 1e-9)
		end
	end
	return nil, nil
end

-- Palier : dernier palier d'une suite CONSÉCUTIVE de paliers ouverts (0 au départ). Un palier s'ouvre par son ouvreur
-- possédé ou, sans ouvreur (DEC-183), quand OpenShare des achats hors chalet du palier d'avant sont possédés.
function MultRules.TierOf(data: any, config: EconomyMultConfig?): number
	local tier = 0
	local previous: MultTierSpec? = nil
	for _, spec in (config or DEFAULT).Tiers do
		local opener = spec.Opener
		local open
		if opener ~= nil then
			open = MultRules.OwnsKey(data, opener)
		else
			local share = spec.OpenShare
			open = previous ~= nil
				and finite(share)
				and (share :: number) > 0
				and ownedShare(data, previous) >= (share :: number)
		end
		if not open then
			break
		end
		tier = spec.Tier
		previous = spec
	end
	return tier
end

-- DEC-183 : multiplicateur des étages du grand chalet possédés (produit des Multiplier valides).
local function chaletFactor(data: any, source: EconomyMultConfig): number
	local factor = 1
	for _, floor in source.Chalet or {} do
		if finite(floor.Multiplier) and floor.Multiplier > 1 and MultRules.OwnsKey(data, floor.Key) then
			factor *= floor.Multiplier
		end
	end
	return factor
end

-- Multiplicateur valide d'un saut (> 1, fini) ou d'un bonus (1 + Gain, Gain >= 0 fini) ; 1 sinon.
local function jumpOf(spec: MultTierSpec): number
	return if finite(spec.Jump) and spec.Jump > 1 then spec.Jump else 1
end

-- Bonus pur d'un achat (lot 0 bis, Config Version 2) : Gains[clé] s'il existe, sinon Gain du palier (repli) ; nil si
-- la valeur est invalide (non finie ou négative : l'achat ne compte alors pour rien).
local function bonusOf(spec: MultTierSpec, key: string): number?
	local gains = spec.Gains
	local value: unknown = if typeof(gains) == "table" then (gains :: any)[key] else nil
	if value == nil then
		value = spec.Gain
	end
	return if finite(value) and (value :: number) >= 0 then value :: number else nil
end

-- Palier ouvert, facteur borné et nombre d'achats comptés.
function MultRules.Compute(data: any, config: EconomyMultConfig?): MultInfo
	local source = config or DEFAULT
	local tier = MultRules.TierOf(data, source)
	local factor, owned, floor = 1, 0, 0
	for _, spec in source.Tiers do
		if spec.Tier > tier then
			break
		end
		factor *= jumpOf(spec)
		local ownedHere = 0
		for _, key in spec.Keys or {} do
			if MultRules.OwnsKey(data, key) then
				owned += 1
				ownedHere += 1
				factor *= 1 + (bonusOf(spec, key) or 0)
			end
		end
		if spec.Tier == tier then
			-- DEC-183 : plancher = prix de l'échelle au rang atteint dans le palier ouvert (1er prix au début du palier).
			local prices = spec.Prices or {}
			local price = prices[math.clamp(ownedHere, 1, math.max(1, #prices))]
			floor = if finite(price) and (price :: number) > 0 then math.floor(price :: number) else 0
		end
		if factor >= MAX_FACTOR then
			factor = MAX_FACTOR
		end
	end
	factor *= chaletFactor(data, source)
	if not finite(factor) or factor < 1 then
		factor = 1
	end
	return { tier = tier, factor = math.min(factor, MAX_FACTOR), owned = owned, floor = floor }
end

-- Test PS5 du 14/12 (option A cachée, créateur) : palier ouvert à passer aux règles de prix et de plaques (`openTier`) ;
-- nil drapeau éteint (aucun filtre : comportement d'avant).
function MultRules.OpenTier(data: any): number?
	if not MultPrices.Enabled() then
		return nil
	end
	return MultRules.TierOf(data)
end

-- La clé `key` peut-elle être vendue (et montrée) à ce profil ? Faux seulement drapeau allumé, clé de l'échelle et palier
-- pas encore ouvert (MultPrices.Sellable : ouvreur du palier p -> palier p - 1 ouvert ; achat du palier p -> palier p).
function MultRules.Sellable(data: any, key: string): boolean
	return MultPrices.Sellable(key, MultRules.OpenTier(data))
end

function MultRules.Factor(data: any, config: EconomyMultConfig?): number
	return MultRules.Compute(data, config).factor
end

-- Place d'une clé dans la Config (ouvreur : rang 0, prix OpenerPrice, multiplicateur Jump), nil si inconnue.
function MultRules.Slot(key: string, config: EconomyMultConfig?): MultSlot?
	if typeof(key) ~= "string" then
		return nil
	end
	local source = config or DEFAULT
	for _, floor in source.Chalet or {} do
		if floor.Key == key then
			local mult = if finite(floor.Multiplier) and floor.Multiplier > 1 then floor.Multiplier else 1
			return { tier = floor.SaleTier, index = 0, price = floor.Price, multiplier = mult, bonus = mult - 1 }
		end
	end
	for _, spec in source.Tiers do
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
				local bonus = bonusOf(spec, key) or 0
				return { tier = spec.Tier, index = index, price = price, multiplier = 1 + bonus, bonus = bonus }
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

-- Lot 2 : crédit « Customer » de VisitorService : recette × renommée (nil en v17) × dépense (CustomerSpend.Factor) ×
-- achats multiplicatifs, entier arrondi en dessous, borné à Limits.MaxCents. `mult` = 1 (drapeau éteint) : EXACTEMENT
-- le calcul d'avant (mêmes opérations, même ordre : valeurs au centime près, MultRules.spec).
function MultRules.CustomerCredit(cents: number, renownFactor: number?, spend: number, mult: number): number
	if finite(mult) and mult > 1 and cents > 0 then
		return math.floor(math.min(cents * (renownFactor or 1) * spend * mult, Limits.MaxCents))
	end
	if (renownFactor == nil and spend == 1) or cents <= 0 then
		return cents
	end
	return math.floor(math.min(cents * (renownFactor or 1) * spend, Limits.MaxCents))
end

-- Lot 2 : facteur des achats appliqué à un montant déjà calculé (nuit d'hôtel, hôte VIP, « +x € » affichés), arrondi en
-- dessous, borné à Limits.MaxCents. `mult` <= 1 ou invalide, montant <= 0 ou invalide : montant rendu tel quel.
function MultRules.ApplyFactor(cents: number, mult: number): number
	if not (finite(mult) and mult > 1) or not finite(cents) or cents <= 0 then
		return cents
	end
	return math.floor(math.min(cents * mult, Limits.MaxCents))
end

return table.freeze(MultRules)
