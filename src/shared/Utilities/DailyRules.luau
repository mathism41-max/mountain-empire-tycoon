--!strict
-- DailyRules : règles PURES du cadeau du jour sur 7 jours (ARBRE §3.1 ; remplace la récompense de retour de DEC-029 point 6, DEC-047) : prêt ou non, contenu du jour, montant (minutes du revenu de référence, plancher, arrondi à 0,50 € en dessous), jour suivant, revenu de référence. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par DailyGiftService (horloge SERVEUR).
-- Jour manqué : RIEN n'est perdu, rien ne repart à zéro (on reprend au jour suivant du cycle ; la série ne baisse jamais).
-- Aucune XP, aucun achat, aucun « passer un jour » (D11, DEC-009).

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type DailyData = Refonte.DailyData
type DailyGiftResult = Refonte.DailyGiftResult

local DailyRules = {}

local DEFAULT = EconomyProgression

-- Secondes UNIX serveur où le cadeau sera prêt (0 = prêt : jamais ouvert).
function DailyRules.ReadyAt(daily: DailyData, config: ProgressionConfig?): number
	if daily.lastAt <= 0 then
		return 0
	end
	return daily.lastAt + (config or DEFAULT).Daily.CooldownSeconds
end

function DailyRules.IsReady(daily: DailyData, now: number, config: ProgressionConfig?): boolean
	return now >= DailyRules.ReadyAt(daily, config)
end

-- Argent d'un jour : minutes × revenu de référence, au moins le plancher, arrondi à RoundDownCents en dessous.
-- Le TOUT PREMIER jour 1 du profil (jamais rien ouvert) vaut FirstEverDay1Cents (cagnotte d'Émile).
function DailyRules.MoneyFor(
	spec: Refonte.DailyDaySpec,
	refCentsPerMin: number,
	firstEver: boolean,
	config: ProgressionConfig?
): number
	local c = (config or DEFAULT).Daily
	if firstEver and spec.day == 1 then
		return c.FirstEverDay1Cents
	end
	local minutes = spec.moneyMinutes
	if minutes == nil then
		return 0
	end
	local ref = if refCentsPerMin == refCentsPerMin then math.max(0, refCentsPerMin) else 0
	local raw = math.max(ref * minutes, spec.moneyMinCents or 0)
	local step = math.max(1, c.RoundDownCents)
	return math.floor(raw / step) * step
end

-- Ouverture : (accepté, refus "NotReady", nouvel état, contenu). L'état d'entrée n'est pas modifié.
function DailyRules.Open(
	daily: DailyData,
	now: number,
	config: ProgressionConfig?
): (boolean, string?, DailyData?, DailyGiftResult?)
	local c = config or DEFAULT
	if not DailyRules.IsReady(daily, now, c) then
		return false, "NotReady", nil, nil
	end
	local dayIndex = math.clamp(math.floor(daily.nextDay), 1, #c.Daily.Days)
	local spec = c.Daily.Days[dayIndex]
	local firstEver = daily.lastAt <= 0 and daily.streak <= 0
	local result: DailyGiftResult = {
		day = dayIndex,
		cents = DailyRules.MoneyFor(spec, daily.refCentsPerMin, firstEver, c),
		party = if spec.partySeconds then 1 else 0,
		speed = if spec.speedSeconds then 1 else 0,
		decor = spec.decor,
	}
	local wraps = dayIndex >= #c.Daily.Days
	local out: DailyData = {
		nextDay = if wraps then 1 else dayIndex + 1,
		cycle = daily.cycle + (if wraps then 1 else 0),
		streak = daily.streak + 1,
		lastAt = now,
		refCentsPerMin = daily.refCentsPerMin,
		decorsOwed = table.clone(daily.decorsOwed),
	}
	return true, nil, out, result
end

-- Revenu de référence (centimes/min) d'une fenêtre : `cents` payés par les clients pendant `seconds` secondes de
-- station ouverte hors Fête. nil si la fenêtre est trop courte (moins d'une minute : on garde l'ancienne valeur).
function DailyRules.RefFromWindow(cents: number, seconds: number): number?
	if seconds < 60 or cents ~= cents or cents < 0 then
		return nil
	end
	return math.floor(cents * 60 / seconds)
end

return table.freeze(DailyRules)
