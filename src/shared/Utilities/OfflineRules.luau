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
--
-- DEC-107 J (2026-12-10, COFFRES_V7 §19 ; simulé : economy_robux_shop_sim.py H1 à H5) : de 2 h à 8 h.
--   - Heures de nuit : taux plein pendant Offline.FullRateSeconds (2 h), puis taux / Offline.NightRateDivisor (5) :
--     centimes = floor(référence × tauxPct × (5 × plein + nuit) / 30 000) (8 h à 25 % = 48 min de recette).
--   - Absence comptée au plus (MaxSecondsFor) : 2 h + Veilleur de nuit (donné par le palier, 5 h aux paliers 2 à 7)
--     + grand chalet achevé (30 min) + chalets 2 et 3 (15 min chacun), borné à Offline.AbsoluteMaxSeconds (8 h).
--   - Rien avant le carnet (palier < Offline.FromTier) : issue "Awakening", horodatage consommé quand même.
--   - Plafond d'un crédit (CreditCapFor) : Offline.CreditCapCentsByTier[palier] × facteur permanent (borné), SEULEMENT
--     pour un profil de la courbe B (`rn` présent) : les valeurs sont en centimes de la courbe B. Courbe actuelle : pas
--     de plafond de palier (comme avant), le reste s'applique.
-- A3 (DEC-148) : caisse hors ligne visible (BoxSeconds : temps pour la remplir ; BoxFull : pleine au retour).

local AfterChaletRules = require(script.Parent.AfterChaletRules)
local Alpha = require(script.Parent.Parent.Types.Alpha)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local EconomyOffline = require(script.Parent.Parent.Config.EconomyOffline)
local Limits = require(script.Parent.Parent.Config.Limits)
local Monetization = require(script.Parent.Parent.Config.Monetization)
local RenownRules = require(script.Parent.RenownRules)
local RenownTier = require(script.Parent.RenownTier)
local SummitRules = require(script.Parent.SummitRules)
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

-- DEC-107 J : gain avec heures de nuit (centimes entiers, arrondi en dessous). Taux plein pendant FullRateSeconds,
-- puis taux / NightRateDivisor. Égal à Payout tant que `seconds` <= FullRateSeconds.
function OfflineRules.NightPayout(
	refCents: number,
	ratePct: number,
	seconds: number,
	refCap: number?,
	c: OfflineConfig?
): number
	if not (isFinite(refCents) and isFinite(ratePct) and isFinite(seconds)) then
		return 0
	end
	local cfg = config(c)
	local cap = if refCap ~= nil and isFinite(refCap) then math.max(0, refCap) else Limits.MaxOfflineRefCents
	local ref = math.clamp(math.floor(refCents), 0, cap)
	local pct = math.max(0, math.floor(ratePct))
	local counted = math.max(0, math.floor(seconds))
	local divisor = math.max(1, math.floor(cfg.NightRateDivisor))
	local full = math.min(counted, math.max(0, math.floor(cfg.FullRateSeconds)))
	local night = counted - full
	-- floor(ref × pct × (plein + nuit / d) / 6 000) = floor(ref × pct × (d × plein + nuit) / (6 000 × d)), sans produit
	-- > 2^53 (MulDivFloor ; pct × (d × plein + nuit) <= 25 × 5 × 28 800 = 3,6e6).
	return RenownRules.MulDivFloor(ref, pct * (divisor * full + night), 6000 * divisor)
end

-- Secondes d'absence en plus données par le « Veilleur de nuit » au palier `tier` (somme des niveaux atteints).
function OfflineRules.NightWatchSeconds(tier: number, c: OfflineConfig?): number
	local cfg = config(c)
	local t = if isFinite(tier) then math.floor(tier) else 0
	local total = 0
	for _, level in cfg.NightWatch do
		if level.tier <= t then
			total += level.seconds
		end
	end
	return total
end

-- Absence comptée au plus pour un profil (lecture seule) : 2 h + Veilleur (palier) + grand chalet achevé + chalets 2
-- et 3, bornée par AbsoluteMaxSeconds. `data` : PlayerData (any, comme RenownTier, pour éviter un cycle de types).
function OfflineRules.MaxSecondsFor(data: any, c: OfflineConfig?): number
	local cfg = config(c)
	local total = SummitRules.OfflineMaxSeconds(data.gc, cfg.MaxSeconds)
		+ AfterChaletRules.OfflineExtraSeconds(data.ac)
		+ OfflineRules.NightWatchSeconds(RenownTier.TierOf(data), cfg)
	return math.min(total, cfg.AbsoluteMaxSeconds)
end

-- DEC-185 : absence comptée au plus avec l'économie multiplicative (Config/EconomyOffline) : 2 h, +30 min par palier
-- d'achats à partir du palier 4, 4 h au plus. `tier` : palier ouvert (MultRules.OpenTier).
function OfflineRules.MultMaxSeconds(tier: number): number
	local cfg = EconomyOffline
	local t = if isFinite(tier) then math.floor(tier) else 0
	local extra = math.max(0, t - cfg.FromTier + 1) * cfg.PerTierSeconds
	return math.min(cfg.BaseSeconds + extra, cfg.MaxSeconds)
end

-- DEC-185 : réglage hors ligne de l'économie multiplicative : taux fixe (10 %, aucun bonus par poste), taux plein sur
-- toute l'absence comptée (pas d'heures de nuit). Même forme qu'EconomyAlpha.Offline (passée en `c` à Settle).
function OfflineRules.MultConfig(): OfflineConfig
	local cfg = table.clone(EconomyAlpha.Offline) :: any
	cfg.Rate = EconomyOffline.Rate
	cfg.PerRole = 0
	cfg.MaxRate = EconomyOffline.Rate
	cfg.MaxSeconds = EconomyOffline.BaseSeconds
	cfg.FullRateSeconds = EconomyOffline.MaxSeconds
	cfg.AbsoluteMaxSeconds = EconomyOffline.MaxSeconds
	return cfg
end

-- Plafond d'un crédit (centimes) pour un palier et un facteur permanent (pass ×2, radio ; borné à [1,
-- CreditCapFactorMax]). Palier hors table : borné au premier ou au dernier.
function OfflineRules.CreditCap(tier: number, permanentFactor: number?, c: OfflineConfig?): number
	local cfg = config(c)
	local caps = cfg.CreditCapCentsByTier
	local index = math.clamp(if isFinite(tier) then math.floor(tier) else 0, 0, #caps - 1) + 1
	local factor = math.clamp(
		if permanentFactor ~= nil and isFinite(permanentFactor) then permanentFactor else 1,
		1,
		cfg.CreditCapFactorMax
	)
	return math.floor(caps[index] * factor)
end

-- Plafond d'un crédit pour un profil : nil (aucun plafond de palier) pour un profil de la courbe actuelle (`rn` absent),
-- car les valeurs sont en centimes de la courbe B.
function OfflineRules.CreditCapFor(data: any, permanentFactor: number?, c: OfflineConfig?): number?
	if data.rn == nil then
		return nil
	end
	return OfflineRules.CreditCap(RenownTier.TierOf(data), permanentFactor, c)
end

-- Vrai si le profil a passé le carnet (palier >= FromTier) : sinon aucun gain hors ligne.
function OfflineRules.EligibleFor(data: any, c: OfflineConfig?): boolean
	return RenownTier.TierOf(data) >= config(c).FromTier
end

-- Règlement au chargement : (résultat, nouvel `away` CONSOMMÉ). Le nouvel `away` a departedAt = 0 et teleport = false
-- (un second règlement ne verse rien) ; il garde refCents (référence reprise si la prochaine session est trop courte).
-- `away` n'est pas modifié. maxSeconds : plafond d'absence (MaxSecondsFor : 2 h à 8 h). DEC-107 J : heures de nuit
-- (NightPayout) ; `creditCap` : plafond du crédit (nil : aucun) ; `eligible` = false (avant le carnet) : "Awakening".
function OfflineRules.Settle(
	away: AwayData,
	now: number,
	maxSeconds: number,
	c: OfflineConfig?,
	refCap: number?,
	creditCap: number?,
	eligible: boolean?
): (OfflineSettlement, AwayData)
	local cfg = config(c)
	local consumed: AwayData = table.clone(away)
	consumed.departedAt = 0
	consumed.teleport = false
	local ratePct = OfflineRules.RatePct(away.roles, cfg)
	local result: OfflineSettlement =
		{ outcome = "None", cents = 0, seconds = 0, absenceSeconds = 0, ratePct = ratePct, capped = false }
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
	if eligible == false then
		result.outcome = "Awakening"
		return result, consumed
	end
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
	local seconds = math.min(result.absenceSeconds, cap, cfg.AbsoluteMaxSeconds)
	result.seconds = seconds
	local cents = OfflineRules.NightPayout(away.refCents, ratePct, seconds, refCap, cfg)
	if creditCap ~= nil and isFinite(creditCap) and cents > math.max(0, math.floor(creditCap)) then
		cents = math.max(0, math.floor(creditCap))
		result.capped = true
	end
	result.cents = cents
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

-- Relecture QA ItemsV7 (2026-12-11) : COFFRES_V7 §19.1 / §22 : la référence hors ligne est la recette de base SANS
-- AUCUN temporaire, avec les permanents (radio, pass). Une recette « Customer » créditée vaut base × groupe (Fête, Coup
-- de feu, boost gagné, ×2 du pack : BoostService.GetSpendMultiplier) × temporaire (affiche × soir, déjà réduit par la
-- limite ×2,40 : CustomerSpend.Temporary) × permanents : on divise par groupe × temporaire. Chaque facteur < 1 ou
-- invalide compte pour 1 (jamais de hausse). Même règle que le cadeau du jour (m4, DailyGiftService).
function OfflineRules.BaseCustomer(cents: number, group: number, temporary: number): number
	local g = if isFinite(group) and group > 1 then group else 1
	local t = if isFinite(temporary) and temporary > 1 then temporary else 1
	return OfflineRules.Unboosted(cents, g * t)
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

-- Relecture QA M3 : le règlement peut-il partir ? Le plafond du crédit compte le pass ×2 (CustomerSpend.Permanent) :
-- on attend que sa possession soit CONNUE (`passKnown` : boutique éteinte pour ce joueur, ou RobuxPasses.IsKnown), au
-- plus `maxWait` secondes (défaut Monetization.OfflinePassWaitSeconds) ; au-delà, règlement sans le pass (prudent).
function OfflineRules.PassWaitOver(passKnown: boolean, waitedSeconds: number, maxWait: number?): boolean
	if passKnown then
		return true
	end
	local limit = maxWait or Monetization.OfflinePassWaitSeconds
	local waited = if typeof(waitedSeconds) == "number" and waitedSeconds == waitedSeconds
		then waitedSeconds
		else math.huge
	return waited >= limit
end

-- ===== A3 (DEC-148 point 3) : caisse hors ligne visible =====

-- Secondes pour remplir la caisse si le joueur part MAINTENANT : l'absence comptée au plus (MaxSecondsFor), mais 0 si
-- rien ne se remplirait (avant le carnet, station fermée, aucune référence). Lecture seule, rien n'est versé ici.
function OfflineRules.BoxSeconds(eligible: boolean, open: boolean, refCents: unknown, maxSeconds: number): number
	if not eligible or not open or not isFinite(refCents) or (refCents :: number) <= 0 or not isFinite(maxSeconds) then
		return 0
	end
	return math.max(0, math.floor(maxSeconds))
end

-- Caisse pleine au retour ? (versement fait et absence réelle au moins égale à l'absence comptée au plus)
function OfflineRules.BoxFull(settlement: OfflineSettlement, maxSeconds: number): boolean
	return settlement.outcome == "Paid"
		and isFinite(maxSeconds)
		and maxSeconds > 0
		and settlement.absenceSeconds >= maxSeconds
end

return table.freeze(OfflineRules)
