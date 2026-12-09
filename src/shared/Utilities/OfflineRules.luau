--!strict
-- OfflineRules : règles PURES des gains hors ligne plafonnés (D11, DEC-029 point 5, DEC-066 point 8 ; CONTENU_V1 §3.7, PHASE4 B1) : taux, absence comptée, gain, règlement unique au chargement, fenêtre du revenu de référence sans boost. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/V1Offline.spec. Appliqué par OfflineService (horloge SERVEUR).
--
-- Gain = référence (centimes / min) x taux x min(absence, plafond), en ENTIERS :
--   centimes = floor(référence x tauxPct x secondes comptées / 6 000)
--   (1 h, 100 €/min, 1 poste : 10 000 x 20 x 3 600 / 6 000 = 120 000 centimes = 1 200,00 € exactement).
-- Taux : Offline.Rate + Offline.PerRole par poste embauché, au plus Offline.MaxRate (en points entiers : 15, 20, 25).
-- Rien si : aucun départ connu (déjà versé), téléportation « Jouer seul », station fermée au départ, date de départ
-- future, absence < Offline.MinAbsenceSeconds, référence nulle.
-- Référence : moyenne par minute des secondes de station OUVERTE de la fenêtre (Offline.RefWindowSeconds = 10 min),
-- chaque recette client divisée par le multiplicateur de dépense actif à son encaissement (Fête x2) : partir pendant
-- un boost ne double rien. Au moins 60 s ouvertes pour une nouvelle référence (sinon la précédente est gardée).
-- Bornée par Limits.MaxOfflineRefCents (garde-fou, 15 000 €/min, DEC-066). Courbe B (profil v18, relecture QA MA6) :
-- l'appelant passe le plafond du palier (RenownTier.OfflineRefCap : Tiers[p].offlineRefCapCents) en `refCap` ; sans
-- `refCap`, le garde-fou d'avant (aucun changement pour un profil v17). m1 : calculs ENTIERS sans produit intermédiaire
-- au-delà de 2^53 (RenownRules.MulDivFloor), mêmes valeurs qu'avant partout où l'ancien calcul était exact.

local Alpha = require(script.Parent.Parent.Types.Alpha)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local Limits = require(script.Parent.Parent.Config.Limits)
local RenownRules = require(script.Parent.RenownRules)
local V1 = require(script.Parent.Parent.Types.V1)

type AwayData = Alpha.AwayData
type OfflineConfig = EconomyAlpha.OfflineConfig
type OfflineSettlement = V1.OfflineSettlement

-- Fenêtre glissante : une entrée par seconde de station ouverte (centimes sans boost, fractionnaires possibles).
export type Window = { values: { number }, size: number, nextIndex: number, count: number }

local MIN_REF_SECONDS = 60

local OfflineRules = {}

-- Postes comptés au plus (format de `away.roles`, Types/Alpha : 0..3).
OfflineRules.MaxRoles = #Alpha.StaffRoleList

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function config(c: OfflineConfig?): OfflineConfig
	return c or EconomyAlpha.Offline
end

-- Taux en points de pourcentage entiers (15, 20, 25) : évite les sommes de fractions (0,15 + 0,05).
function OfflineRules.RatePct(posts: number, c: OfflineConfig?): number
	local cfg = config(c)
	local base = math.round(cfg.Rate * 100)
	local per = math.round(cfg.PerRole * 100)
	local max = math.round(cfg.MaxRate * 100)
	local count = if isFinite(posts) then math.max(0, math.floor(posts)) else 0
	return math.min(base + per * count, max)
end

-- Gain brut (centimes entiers, arrondi en dessous) pour une référence, un taux et des secondes comptées. `refCap` :
-- plafond de la référence (défaut : Limits.MaxOfflineRefCents).
function OfflineRules.Payout(refCents: number, ratePct: number, seconds: number, refCap: number?): number
	if not (isFinite(refCents) and isFinite(ratePct) and isFinite(seconds)) then
		return 0
	end
	local cap = if refCap ~= nil and isFinite(refCap) then math.max(0, refCap) else Limits.MaxOfflineRefCents
	local ref = math.clamp(math.floor(refCents), 0, cap)
	local pct = math.max(0, math.floor(ratePct))
	local counted = math.max(0, math.floor(seconds))
	-- m1 : floor(ref × pct × secondes / 6 000) sans produit > 2^53 (ref jusqu'à 5,4e12 au palier 10).
	return RenownRules.MulDivFloor(ref, pct * counted, 6000)
end

-- Règlement au chargement : (résultat, nouvel `away` CONSOMMÉ). Le nouvel `away` a departedAt = 0 et teleport = false
-- (un second règlement ne verse rien) ; il garde refCents (référence reprise si la prochaine session est trop courte).
-- `away` n'est pas modifié. maxSeconds : plafond d'absence (SummitRules.OfflineMaxSeconds : 2 h, 2 h 30 avec le chalet).
function OfflineRules.Settle(
	away: AwayData,
	now: number,
	maxSeconds: number,
	c: OfflineConfig?,
	refCap: number?
): (OfflineSettlement, AwayData)
	local cfg = config(c)
	local consumed: AwayData = table.clone(away)
	consumed.departedAt = 0
	consumed.teleport = false
	local ratePct = OfflineRules.RatePct(away.roles, cfg)
	local result: OfflineSettlement =
		{ outcome = "None", cents = 0, seconds = 0, absenceSeconds = 0, ratePct = ratePct }
	if not isFinite(away.departedAt) or away.departedAt <= 0 or not isFinite(now) then
		return result, consumed
	end
	if away.teleport then
		result.outcome = "Teleport"
		return result, consumed
	end
	local absence = now - away.departedAt
	if absence < 0 then
		result.outcome = "Future"
		return result, consumed
	end
	result.absenceSeconds = math.floor(absence)
	if not away.wasOpen then
		result.outcome = "Closed"
		return result, consumed
	end
	if absence < cfg.MinAbsenceSeconds then
		result.outcome = "TooShort"
		return result, consumed
	end
	if not isFinite(away.refCents) or away.refCents <= 0 then
		result.outcome = "NoReference"
		return result, consumed
	end
	local cap = if isFinite(maxSeconds) then math.max(0, math.floor(maxSeconds)) else cfg.MaxSeconds
	local seconds = math.min(result.absenceSeconds, cap)
	result.seconds = seconds
	result.cents = OfflineRules.Payout(away.refCents, ratePct, seconds, refCap)
	result.outcome = if result.cents > 0 then "Paid" else "NoReference"
	return result, consumed
end

-- ===== Revenu de référence =====

-- Recette sans l'effet du boost : centimes / multiplicateur de dépense (Fête x2 -> moitié). Multiplicateur < 1 ou
-- invalide : 1 (jamais de hausse) ; recette invalide ou négative : 0.
function OfflineRules.Unboosted(cents: number, multiplier: number): number
	if not isFinite(cents) or cents <= 0 then
		return 0
	end
	local m = if isFinite(multiplier) and multiplier > 1 then multiplier else 1
	return cents / m
end

function OfflineRules.NewWindow(size: number?): Window
	local n = math.max(MIN_REF_SECONDS, math.floor(size or EconomyAlpha.Offline.RefWindowSeconds))
	return { values = table.create(n, 0), size = n, nextIndex = 1, count = 0 }
end

-- Ajoute UNE seconde de station ouverte (centimes déjà sans boost). La plus ancienne sort quand la fenêtre est pleine.
function OfflineRules.Push(window: Window, cents: number)
	window.values[window.nextIndex] = if isFinite(cents) and cents > 0 then cents else 0
	window.nextIndex = window.nextIndex % window.size + 1
	window.count = math.min(window.count + 1, window.size)
end

-- Référence (centimes par minute, entier) ; nil si moins de 60 s ouvertes (garder la référence précédente). `refCap` :
-- plafond (défaut : Limits.MaxOfflineRefCents ; courbe B : plafond du palier).
function OfflineRules.Reference(window: Window, refCap: number?): number?
	if window.count < MIN_REF_SECONDS then
		return nil
	end
	local total = 0
	for index = 1, window.count do
		total += window.values[index]
	end
	local cap = if refCap ~= nil and isFinite(refCap) then math.max(0, refCap) else Limits.MaxOfflineRefCents
	-- m1 : floor(total × 60 / n) sans produit > 2^53. total = q × n + reste (reste < n, fraction des recettes sans boost
	-- comprise) : 60 × q + floor(60 × reste / n).
	local n = window.count
	local q = math.floor(total) // n
	local perMinute = q * 60 + math.floor((total - q * n) * 60 / n)
	return math.clamp(perMinute, 0, cap)
end

return table.freeze(OfflineRules)
