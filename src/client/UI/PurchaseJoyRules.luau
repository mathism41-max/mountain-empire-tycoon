--!strict
-- PurchaseJoyRules : règles PURES des retours d'achat « satisfaisants » (DEC-095) : montants courts et précis (ARGENT §6), gain « +x €/min », effet dans son unité, hauteur du « tic » des achats enchaînés, prochaine étoile et prochain grand palier d'une ligne sans fin, résumé « Acheter tout », jalons d'achats, niveau du moment. Propriétaire : ui-ux.
-- Spécification : docs/design/ACHATS_SATISFAISANTS.md §3, §8 (U1 à U11) ; docs/ui/ACHATS_SATISFAISANTS_UI.md.
-- Aucun service, aucune Instance : l'appelant (UI/PurchaseJoy) passe les valeurs. Testé par tests/unit/PurchaseJoy.spec.
-- Le client ne calcule AUCUN gain : chaque montant vient du serveur (événements L1 à L9, §7). Ici, on ne fait que les
-- mettre en forme ; un événement mal formé est ignoré (jamais d'erreur, jamais de « nan € »).
--
-- API :
--   PurchaseJoyRules.MoneyShort(cents): string        -- « 6,50 € », « 12 450 € », « 1,23 M € », « 25,9 Md € » (vers le bas)
--   PurchaseJoyRules.MoneyPrecise(cents): string      -- 4 chiffres dès 1 M € : « 25,93 Md € » (U2)
--   PurchaseJoyRules.Gain(cents): string              -- « +37,9 M €/min » ("" si rien)
--   PurchaseJoyRules.Effect(effect, value): string    -- « +12 s de patience » ("" si inconnu)
--   PurchaseJoyRules.TicStep(times, now): (number, { number }) -- demi-tons 0..6 (puis retour à 0) et achats récents
--   PurchaseJoyRules.Pitch(semitones): number         -- 2^(n/12)
--   PurchaseJoyRules.NextStarIn(level, phase, every?): number   -- niveaux avant la prochaine étoile (1..every)
--   PurchaseJoyRules.NextGrandAt(level, phase, every?): number  -- niveau du prochain grand palier
--   PurchaseJoyRules.GrandDecor(n): string            -- élément de décor du grand palier n (1..8, puis en boucle)
--   PurchaseJoyRules.LineName(id): string
--   PurchaseJoyRules.BuyAll(levels, gain, stars): string        -- « 12 niveaux · +410 M €/min · 2 ★ » (U8)
--   PurchaseJoyRules.Milestone(count, chest): (string, string)  -- (« 500e achat ! », « Coffre du sommet offert »)
--   PurchaseJoyRules.Clean(event): Event?             -- événement nettoyé (nombres finis, entiers) ou nil
--   PurchaseJoyRules.Moment(event): number            -- 1, 2 ou 3 (celui du serveur s'il est donné)
--   PurchaseJoyRules.Kinds                            -- genres d'événements traités

local Strings = require(script.Parent:WaitForChild("Strings"))

local J = Strings.Joy

export type Event = {
	kind: string,
	family: string?,
	key: string?,
	line: string?,
	cents: number?,
	gain: number, -- centimes par minute (0 si aucun)
	income: number?, -- recette théorique après l'achat (centimes / min), proposée au Lead pour U2
	lineIncome: number?, -- part de la ligne (lineCentsPerMin)
	effect: string?,
	effectValue: number?,
	beautyDelta: number?,
	moment: number?,
	level: number?,
	levels: number?,
	star: boolean,
	stars: number?,
	starPhase: number?,
	grand: number,
	grandPhase: number?,
	tier: number?,
	name: string?,
	clientsMult: number?,
	chalet: number?,
	piece: string?,
	count: number?,
	total: number?,
	opened: boolean,
	side: string?,
	style: string?,
	owned: number?,
	n: number?,
	part: number?,
	parts: number?,
	chest: string?,
	worldPosition: Vector3?,
}

-- Genres traités (ACHATS_SATISFAISANTS §7, L2 à L9 ; noms proposés au Lead, à confirmer dans Types/Refonte).
local KINDS: { [string]: boolean } = table.freeze({
	Bought = true,
	EndlessLevel = true,
	RenownTier = true,
	ChaletPiece = true,
	ChaletStyle = true,
	Exception = true,
	EndlessPartOpened = true,
	PurchaseMilestone = true,
})

-- Valeurs provisoires (L4 : entreront dans Config/EconomyRenown avec un contrôle Config ↔ sim) : l'événement peut
-- porter `starPhase` / `grandPhase` ; sinon, ces valeurs de la spec sont utilisées par ligne.
local STAR_EVERY = 5
local GRAND_EVERY = 50
local STAR_PHASE: { [string]: number } =
	table.freeze({ WelcomeSign = 0, TBar = 1, Chair = 1, Counter = 2, Rental = 3, Cafe = 3 })
local GRAND_PHASE: { [string]: number } =
	table.freeze({ WelcomeSign = 0, TBar = 8, Chair = 16, Counter = 24, Rental = 33, Cafe = 41 })
local RECENT_SECONDS = 5
local MAX_SEMITONES = 6
local MAX_SAFE = 2 ^ 53

local PurchaseJoyRules = {}

PurchaseJoyRules.Kinds = KINDS
PurchaseJoyRules.StarEvery = STAR_EVERY
PurchaseJoyRules.GrandEvery = GRAND_EVERY

local function finite(value: any): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

-- Entier >= 0 borné à 2^53, ou nil.
local function count(value: any): number?
	local n = finite(value)
	if n == nil or n < 0 then
		return nil
	end
	return math.min(math.floor(n), MAX_SAFE)
end

local function fill(template: string, values: { [string]: string | number }): string
	return Strings.Fill(template, values)
end

-- ===== Montants (ARGENT_QUI_ACCELERE §6 : toujours arrondis vers le bas) =====

local function group(digits: string): string
	local formatted = digits:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	if formatted:sub(1, 1) == " " then
		formatted = formatted:sub(2)
	end
	return formatted
end

local UNITS: { { cents: number, suffix: string } } = {
	{ cents = 1e14, suffix = "Bn" }, -- billion français : 10^12 €
	{ cents = 1e11, suffix = "Md" }, -- milliard : 10^9 €
	{ cents = 1e8, suffix = "M" }, -- million : 10^6 €
}

-- `digits` chiffres significatifs (3 court, 4 précis), en entiers seulement (aucune erreur d'arrondi des flottants).
local function scaled(cents: number, digits: number): string?
	for _, unit in UNITS do
		if cents >= unit.cents then
			local whole = cents // unit.cents
			local length = #string.format("%d", whole)
			local decimals = math.max(0, digits - length)
			local step = unit.cents / (10 ^ decimals)
			local value = cents // step -- entier : unités × 10^decimals
			local text = string.format("%d", value)
			if decimals > 0 then
				local integer = string.sub(text, 1, #text - decimals)
				local fraction = string.sub(text, #text - decimals + 1)
				text = `{group(integer)},{fraction}`
			else
				text = group(text)
			end
			return `{text} {unit.suffix} €`
		end
	end
	return nil
end

local function money(cents: any, digits: number): string
	local value = finite(cents)
	if value == nil then
		return "? €"
	end
	local negative = value < 0
	local absolute = math.min(math.floor(math.abs(value)), MAX_SAFE)
	local text: string
	local big = scaled(absolute, digits)
	if big then
		text = big
	elseif absolute >= 100_000 then
		text = `{group(string.format("%d", absolute // 100))} €`
	else
		text = `{group(string.format("%d", absolute // 100))},{string.format("%02d", absolute % 100)} €`
	end
	return if negative then "-" .. text else text
end

function PurchaseJoyRules.MoneyShort(cents: any): string
	return money(cents, 3)
end

function PurchaseJoyRules.MoneyPrecise(cents: any): string
	return money(cents, 4)
end

function PurchaseJoyRules.Gain(cents: any): string
	local value = count(cents)
	if value == nil or value <= 0 then
		return ""
	end
	return fill(J.Gain, { amount = PurchaseJoyRules.MoneyShort(value) })
end

-- Effet dans son unité (achat sans gain de recette, L1) : « +12 s de patience », « Nouveau style ».
function PurchaseJoyRules.Effect(effect: any, value: any): string
	if typeof(effect) ~= "string" then
		return ""
	end
	local template = (J.Effects :: any)[effect]
	if typeof(template) ~= "string" then
		return ""
	end
	if not string.find(template, "{value}", 1, true) then
		return template
	end
	local n = finite(value)
	if n == nil or n <= 0 then
		return ""
	end
	local shown = if n == math.floor(n) then tostring(n) else (string.gsub(string.format("%.1f", n), "%.", ","))
	return fill(template, { value = shown })
end

-- ===== Achats enchaînés (U1) =====

-- Demi-tons du « tic » : +1 par achat dans les 5 dernières secondes, au plus 6, puis retour au départ.
-- Renvoie aussi la liste des instants récents (achat courant compris) à garder pour le prochain appel.
function PurchaseJoyRules.TicStep(times: { number }, now: number): (number, { number })
	local kept: { number } = {}
	for _, t in times do
		if typeof(t) == "number" and t <= now and now - t < RECENT_SECONDS then
			table.insert(kept, t)
		end
	end
	local semitones = #kept % (MAX_SEMITONES + 1)
	table.insert(kept, now)
	if #kept > MAX_SEMITONES + 1 then
		table.remove(kept, 1)
	end
	return semitones, kept
end

function PurchaseJoyRules.Pitch(semitones: number): number
	return 2 ^ (math.clamp(semitones, 0, 12) / 12)
end

-- ===== Étoiles et grands paliers (§3.2, §3.3) =====

local function nextAt(level: number, phase: number, every: number): number
	local l = math.max(0, math.floor(level))
	local p = math.floor(phase) % every
	local candidate = l + 1 + ((p - (l + 1)) % every)
	return candidate
end

function PurchaseJoyRules.StarPhase(line: any): number
	return if typeof(line) == "string" and STAR_PHASE[line] then STAR_PHASE[line] else 0
end

function PurchaseJoyRules.GrandPhase(line: any): number
	return if typeof(line) == "string" and GRAND_PHASE[line] then GRAND_PHASE[line] else 0
end

function PurchaseJoyRules.NextStarIn(level: number, phase: number, every: number?): number
	local e = every or STAR_EVERY
	return nextAt(level, phase, e) - math.max(0, math.floor(level))
end

function PurchaseJoyRules.NextGrandAt(level: number, phase: number, every: number?): number
	return nextAt(level, phase, every or GRAND_EVERY)
end

function PurchaseJoyRules.GrandDecor(n: number): string
	local list = J.Grand :: { string }
	local index = ((math.max(1, math.floor(n)) - 1) % #list) + 1
	return list[index]
end

function PurchaseJoyRules.LineName(id: any): string
	local name = if typeof(id) == "string" then (J.Lines :: any)[id] else nil
	return if typeof(name) == "string" then name else ""
end

-- ===== Résumés =====

function PurchaseJoyRules.BuyAll(levels: number, gain: number, stars: number?): string
	local g = PurchaseJoyRules.Gain(gain)
	local s = count(stars) or 0
	local l = count(levels) or 0
	if s > 0 then
		return fill(J.BuyAllStars, { levels = l, gain = g, stars = s })
	end
	return fill(J.BuyAll, { levels = l, gain = g })
end

-- Jalon (U9) : jamais de compte à rebours ni de « plus que n achats ».
function PurchaseJoyRules.Milestone(n: any, chest: any): (string, string)
	local c = count(n) or 0
	local title = fill(J.MilestoneTitle, { count = c })
	local chestName = if typeof(chest) == "string" then (J.Chests :: any)[chest] else nil
	if typeof(chestName) ~= "string" then
		return title, ""
	end
	return title, fill(J.MilestoneChest, { chest = chestName })
end

-- ===== Événements =====

local function str(value: any): string?
	return if typeof(value) == "string" and value ~= "" and #value <= 64 then value else nil
end

function PurchaseJoyRules.Clean(raw: any): Event?
	if typeof(raw) ~= "table" or typeof(raw.kind) ~= "string" or not KINDS[raw.kind] then
		return nil
	end
	local gain = count(raw.gainCentsPerMin) or 0
	local position = if typeof(raw.worldPosition) == "Vector3" then raw.worldPosition else nil
	local event: Event = {
		kind = raw.kind,
		family = str(raw.family),
		key = str(raw.key),
		line = str(raw.line),
		cents = count(raw.cents),
		gain = gain,
		income = count(raw.incomeCentsPerMin),
		lineIncome = count(raw.lineCentsPerMin),
		effect = str(raw.effect),
		effectValue = finite(raw.effectValue),
		beautyDelta = finite(raw.beautyDelta),
		moment = if raw.moment == 1 or raw.moment == 2 or raw.moment == 3 then raw.moment else nil,
		level = count(raw.level),
		levels = count(raw.levels),
		star = raw.star == true,
		stars = count(raw.stars),
		starPhase = count(raw.starPhase),
		grand = math.clamp(count(raw.grand) or 0, 0, 1000),
		grandPhase = count(raw.grandPhase),
		tier = count(raw.tier),
		name = str(raw.name),
		clientsMult = finite(raw.clientsMult),
		chalet = count(raw.chalet),
		piece = str(raw.piece),
		count = count(raw.count),
		total = count(raw.total),
		opened = raw.opened == true,
		side = str(raw.side),
		style = str(raw.style),
		owned = count(raw.owned),
		n = count(raw.n),
		part = count(raw.part),
		parts = count(raw.parts),
		chest = str(raw.chest),
		worldPosition = position,
	}
	return event
end

-- Niveau du retour (§1) : celui du serveur s'il est donné ; sinon déduit du genre (repli, jamais plus fort que prévu).
function PurchaseJoyRules.Moment(event: Event): number
	if event.moment then
		return event.moment
	end
	local kind = event.kind
	if kind == "EndlessLevel" then
		if event.grand > 0 then
			return 3
		end
		return if event.star or (event.stars or 0) > 0 then 2 else 1
	elseif kind == "RenownTier" or kind == "ChaletPiece" or kind == "ChaletStyle" or kind == "Exception" then
		return 3
	elseif kind == "PurchaseMilestone" or kind == "EndlessPartOpened" then
		return 2
	end
	return 1
end

return table.freeze(PurchaseJoyRules)
