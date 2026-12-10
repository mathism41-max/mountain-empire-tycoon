--!strict
-- BoostRules : règles PURES des boosts gratuits (Fête de la station ×2 sur la dépense des clients, Vitesse ×2 de l'avatar, DEC-061 ; ARBRE §3.2, D11 : aucun Robux) : jour réel, durée, stock, plafonds, activation, attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par BoostService (horloge SERVEUR seulement).
-- Jour réel = jour UTC du serveur (math.floor(os.time() / 86400)) : proposition DEC-047, à confirmer par l'économie.
-- Aucune fonction ne crée d'argent ni d'XP : la Fête multiplie seulement ce que paient les clients servis.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type BoostData = Refonte.BoostData

local BoostRules = {}

local DEFAULT = EconomyProgression
local DAY_SECONDS = 86400

function BoostRules.Day(now: number): number
	return math.floor(now / DAY_SECONDS)
end

local function cfg(kind: string, config: ProgressionConfig?): Refonte.BoostConfig
	return (config or DEFAULT).Boosts[kind]
end

-- Durée d'un boost : Config + arbre (PartyDuration / SpeedDuration, totaux déjà plafonnés).
function BoostRules.Duration(kind: string, totals: { [string]: number }, config: ProgressionConfig?): number
	local extra = if kind == "Party" then totals.PartyDuration or 0 else totals.SpeedDuration or 0
	return cfg(kind, config).DurationSeconds + math.max(0, extra)
end

function BoostRules.StockMax(kind: string, totals: { [string]: number }, config: ProgressionConfig?): number
	return cfg(kind, config).StockMax + math.max(0, math.floor(totals.BoostStock or 0))
end

-- Plafond quotidien de Fête active (s) : Config + arbre (PartyDailyCap) ; nil pour la Vitesse.
function BoostRules.DailyCap(kind: string, totals: { [string]: number }, config: ProgressionConfig?): number?
	local base = cfg(kind, config).DailyCapSeconds
	if base == nil then
		return nil
	end
	return base + math.max(0, totals.PartyDailyCap or 0)
end

function BoostRules.EndsAt(data: BoostData, kind: string): number
	return if kind == "Party" then data.partyEndsAt else data.speedEndsAt
end

function BoostRules.IsActive(data: BoostData, kind: string, now: number): boolean
	return BoostRules.EndsAt(data, kind) > now
end

-- Secondes de Fête déjà activées aujourd'hui (0 si le compteur date d'un autre jour).
function BoostRules.UsedToday(data: BoostData, now: number): number
	return if data.partyDay == BoostRules.Day(now) then data.partyUsedToday else 0
end

function BoostRules.PartyLeftToday(
	data: BoostData,
	now: number,
	totals: { [string]: number },
	config: ProgressionConfig?
): number
	local cap = BoostRules.DailyCap("Party", totals, config) or 0
	return math.max(0, cap - BoostRules.UsedToday(data, now))
end

-- Multiplicateur de la dépense des clients : Party.Multiplier (2) pendant une Fête, 1 sinon. Jamais plus.
function BoostRules.SpendMultiplier(data: BoostData, now: number, config: ProgressionConfig?): number
	if BoostRules.IsActive(data, "Party", now) then
		return math.clamp(cfg("Party", config).Multiplier, 1, 2)
	end
	return 1
end

-- Activation d'un boost du stock : (accepté, refus, nouvel état, nouvelle fin). Refus : "Invalid" (genre inconnu),
-- "NoStock", "Cap" (reste au-delà de MaxRemainingSeconds, ou plafond quotidien de la Fête). Reprendre un boost actif
-- prolonge sa fin. L'état d'entrée n'est pas modifié.
function BoostRules.Activate(
	data: BoostData,
	kind: string,
	now: number,
	totals: { [string]: number },
	config: ProgressionConfig?
): (boolean, string?, BoostData?, number?)
	if Refonte.BoostKinds[kind] ~= true then
		return false, "Invalid", nil, nil
	end
	local c = cfg(kind, config)
	if (data.stock[kind] or 0) <= 0 then
		return false, "NoStock", nil, nil
	end
	local duration = BoostRules.Duration(kind, totals, config)
	local from = math.max(now, BoostRules.EndsAt(data, kind))
	local endsAt = from + duration
	if endsAt - now > c.MaxRemainingSeconds then
		return false, "Cap", nil, nil
	end
	local used = BoostRules.UsedToday(data, now)
	local cap = BoostRules.DailyCap(kind, totals, config)
	if cap ~= nil and used + duration > cap then
		return false, "Cap", nil, nil
	end
	local stock = table.clone(data.stock)
	stock[kind] = (stock[kind] or 0) - 1
	local out: BoostData = {
		stock = stock,
		partyEndsAt = if kind == "Party" then endsAt else data.partyEndsAt,
		speedEndsAt = if kind == "Speed" then endsAt else data.speedEndsAt,
		partyDay = if kind == "Party" then BoostRules.Day(now) else data.partyDay,
		partyUsedToday = if kind == "Party" then used + duration else data.partyUsedToday,
		freePartyDay = data.freePartyDay,
	}
	return true, nil, out, endsAt
end

-- CALENDRIER_CADEAUX §11 (cadeau du jour 1, option A) : lance tout de suite `seconds` de boost, HORS réserve (le stock
-- n'est pas touché) et SANS bonus de l'arbre (durée exacte). Prolonge un boost en cours ; borné par MaxRemainingSeconds
-- et, pour la Fête, par le reste du plafond quotidien (le temps donné y est compté). Le surplus est perdu (même règle
-- qu'un boost offert réserve pleine). Renvoie (nouvel état, nouvelle fin, secondes réellement données) ; given = 0 :
-- rien n'a pu démarrer, l'état d'entrée est rendu tel quel. L'état d'entrée n'est jamais modifié.
function BoostRules.StartTimed(
	data: BoostData,
	kind: string,
	seconds: number,
	now: number,
	totals: { [string]: number },
	config: ProgressionConfig?
): (BoostData, number, number)
	if Refonte.BoostKinds[kind] ~= true or typeof(seconds) ~= "number" or seconds ~= seconds or seconds < 1 then
		return data, BoostRules.EndsAt(data, kind), 0
	end
	local c = cfg(kind, config)
	local from = math.max(now, BoostRules.EndsAt(data, kind))
	local given = math.min(math.floor(seconds), now + c.MaxRemainingSeconds - from)
	local used = BoostRules.UsedToday(data, now)
	local cap = BoostRules.DailyCap(kind, totals, config)
	if cap ~= nil then
		given = math.min(given, cap - used)
	end
	if given < 1 then
		return data, BoostRules.EndsAt(data, kind), 0
	end
	local endsAt = from + given
	local out: BoostData = {
		stock = table.clone(data.stock),
		partyEndsAt = if kind == "Party" then endsAt else data.partyEndsAt,
		speedEndsAt = if kind == "Speed" then endsAt else data.speedEndsAt,
		partyDay = if kind == "Party" then BoostRules.Day(now) else data.partyDay,
		partyUsedToday = if kind == "Party" then used + given else data.partyUsedToday,
		freePartyDay = data.freePartyDay,
	}
	return out, endsAt, given
end

-- Ajoute `count` boosts au stock, borné à StockMax (le surplus est perdu : règle à confirmer par l'économie, DEC-047).
-- Renvoie (nouvel état, boosts réellement ajoutés).
function BoostRules.Grant(
	data: BoostData,
	kind: string,
	count: number,
	totals: { [string]: number },
	config: ProgressionConfig?
): (BoostData, number)
	if Refonte.BoostKinds[kind] ~= true or count ~= count or count <= 0 then
		return data, 0
	end
	local current = data.stock[kind] or 0
	local max = BoostRules.StockMax(kind, totals, config)
	local added = math.max(0, math.min(math.floor(count), max - current))
	if added == 0 then
		return data, 0
	end
	local out = table.clone(data)
	out.stock = table.clone(data.stock)
	out.stock[kind] = current + added
	return out, added
end

-- Attribut BoostStock : « Party=n,Speed=n ».
function BoostRules.StockAttribute(stock: { [string]: number }): string
	return `Party={stock.Party or 0},Speed={stock.Speed or 0}`
end

return table.freeze(BoostRules)
