--!strict
-- RenownRules : règles PURES de la courbe B (DEC-093, DEC-095, DEC-096) : crédit écrêté au plafond, cumuls en euros entiers, arithmétique entière sans produit > 2^53, migration v17 -> v18 et restauration, niveaux sans fin, boosts gagnés, gardes, plafonds par palier, codage du champ `rn`. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Valeurs : Config/EconomyRenown (game-economy-designer, fichier généré).
-- Référence : docs/design/ARGENT_QUI_ACCELERE.md v2.1 §19 à §26, docs/reports/qa-courbe-b-2026-12-09.md (MA1 à MA6,
-- m1 à m4), référence exécutable `migrate_profile` de tools/validation/economy_curve_b_sim.py.
-- Tests : tests/unit/CourbeB.spec (cas TC-CB-01 à 10, règles pures).
--
-- CONTRAT : tant que EconomyRenown.Enabled = false, aucun profil n'est en v18 (`rn` = nil) et les services suivent
-- exactement leur chemin d'avant. Les fonctions de ce module restent appelables (tests, MET_Debug « RenownDryRun »).
-- Le schéma v17 est pris par `ac` (chalets 2 et 3) : la courbe B est le schéma v18 (EconomyRenown.Migration.SchemaFrom
-- et SchemaTo, écrits 16 et 17 par le simulateur avant DEC-092, ne sont PAS lus ici : voir Types/Renown).

local EconomyRenown = require(script.Parent.Parent.Config.EconomyRenown)
local Limits = require(script.Parent.Parent.Config.Limits)
local Renown = require(script.Parent.Parent.Types.Renown)

type RenownData = Renown.RenownData
type EarnedBoosts = Renown.EarnedBoosts
type MoneyBefore = Renown.MoneyBefore
type MoneyAfter = Renown.MoneyAfter

local RenownRules = {}

RenownRules.Enabled = EconomyRenown.Enabled == true
RenownRules.SchemaVersion = Renown.SchemaVersion -- 18
RenownRules.SchemaFrom = Renown.SchemaFrom -- 17
-- Plus grand entier exact en double précision : plafond des cumuls (MA1) et de tout produit intermédiaire (m1).
RenownRules.MaxSafe = 9_007_199_254_740_991 -- 2^53 - 1
-- Plafonds d'argent de l'économie actuelle (avant la courbe B), pour un profil v17.
RenownRules.LegacyMaxCents = 1e14
RenownRules.MaxBoostStock = 99 -- = RefonteSave.Schema.MaxBoostStock (réserve des boosts)
RenownRules.LineCount = #EconomyRenown.EndlessLines

local MAX_SAFE = RenownRules.MaxSafe
local G = EconomyRenown.Guards
local DAY_SECONDS = 86_400

-- ===== Nombres =====

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Entier borné : partie entière dans [min, max] ; valeur non numérique, NaN ou infinie -> repli.
local function toInt(value: unknown, min: number, max: number, fallback: number): number
	if not isFinite(value) then
		return fallback
	end
	return math.clamp(math.floor(value :: number), min, max)
end
RenownRules.ToInt = toInt

-- m1 : floor(a × b / d) EXACT pour des entiers a >= 0, b >= 0, d > 0, sans produit intermédiaire au-delà de 2^53 tant
-- que (a // d) × b et (d - 1) × b y restent : a = q × d + r, donc a × b / d = q × b + r × b / d. Utilisé par les gains
-- hors ligne (référence × taux × secondes / 6 000), le remboursement (prix payé × pourcentage / 100), la moyenne de la
-- fenêtre de référence et le plafond D11 des primes. Identique à floor(a × b / d) partout où ce dernier était exact.
function RenownRules.MulDivFloor(a: number, b: number, d: number): number
	if a <= 0 or b <= 0 or d <= 0 then
		return 0
	end
	local q = a // d
	local r = a - q * d
	return q * b + (r * b) // d
end

-- Addition plafonnée : min(a + b, cap) pour a, b >= 0. Au-delà de 2^53 la somme flottante peut être inexacte, mais elle
-- reste >= cap (arrondi monotone) : le résultat est alors exactement `cap`.
function RenownRules.AddCapped(a: number, b: number, cap: number): number
	local sum = a + b
	return if sum >= cap then cap else sum
end

-- Plafond du solde (centimes) pour un profil de ce schéma : courbe B (v18, v20) -> Guards.MaxCents (9e15) ;
-- sinon (v17, v19 et avant) -> 1e14.
function RenownRules.MaxCentsFor(schemaVersion: number): number
	return if Renown.IsCurveB(schemaVersion) then G.MaxCents else RenownRules.LegacyMaxCents
end

-- ===== MA1 : crédit écrêté (jamais refusé) =====

-- Crédit au plafond : renvoie (nouveau solde, montant réellement crédité, écrêté ?). Le solde ne dépasse jamais
-- maxCents ; un crédit qui ferait dépasser est ÉCRÊTÉ (Guards.ClipCreditAtMaxCents), jamais refusé. Un solde déjà au-delà
-- du plafond (impossible après le chargement, qui le borne) reste inchangé.
function RenownRules.ClipCredit(balance: number, cents: number, maxCents: number): (number, number, boolean)
	if balance >= maxCents then
		return balance, 0, cents > 0
	end
	local newBalance = RenownRules.AddCapped(balance, cents, maxCents)
	local credited = newBalance - balance
	return newBalance, credited, credited < cents
end

-- ===== MA1 : cumuls en euros entiers =====

-- Ajoute `cents` à un cumul tenu en EUROS entiers + reste en centimes (0..99). Renvoie (euros, reste). Addition plafonnée
-- à 2^53 - 1 euros (le reste n'est plus compté au plafond).
function RenownRules.AddEarned(euros: number, rest: number, cents: number): (number, number)
	if not isFinite(cents) or cents <= 0 then
		return euros, rest
	end
	local unit = G.StatsUnitCents
	local carried = rest + math.floor(cents)
	local addEuros = carried // unit
	local newRest = carried - addEuros * unit
	local newEuros = RenownRules.AddCapped(euros, addEuros, MAX_SAFE)
	if newEuros >= MAX_SAFE then
		return MAX_SAFE, 0
	end
	return newEuros, newRest
end

-- Valeur en CENTIMES d'un cumul en euros + reste, plafonnée à 2^53 - 1 (lecteurs qui comparent à des seuils en
-- centimes : plafond D11 des primes, paliers de recette de l'XP).
function RenownRules.StatCents(euros: number, rest: number): number
	return RenownRules.AddCapped(math.min(euros, MAX_SAFE) * G.StatsUnitCents, rest, MAX_SAFE)
end

-- Cumul `field` ("totalEarned" | "customerEarned" | "bonusEarned") d'un profil, en CENTIMES : tel quel en v17 ; en v18
-- (rn présent), euros × 100 + reste, plafonné à 2^53 - 1. `data` : PlayerData (any : évite un cycle de types).
local REST_KEY: { [string]: string } = { totalEarned = "total", customerEarned = "customer", bonusEarned = "bonus" }

function RenownRules.EarnedCents(data: any, field: string): number
	local value = data.stats[field]
	local rn = data.rn
	if rn == nil then
		return value
	end
	return RenownRules.StatCents(value, rn.rest[REST_KEY[field]] or 0)
end

-- ===== Migration v17 -> v18 (ARGENT §23, relecture QA MA2 à MA4) =====

local ROWS = EconomyRenown.Migration.Rows

-- (t équivalent en minutes, facteur F, nouveau cumul en centimes, flottant) pour un totalEarned v17 (centimes). t est
-- BORNÉ à la table : au-delà de la dernière ligne, la dernière ligne (aucune extrapolation). Interpolation linéaire de t
-- et log-linéaire du facteur et du cumul (comme `migration_values` du simulateur).
function RenownRules.MigrationPoint(oldCumCents: number): (number, number, number)
	local first = ROWS[1]
	if not isFinite(oldCumCents) or oldCumCents <= first.oldCumCents then
		return first.t, first.balanceFactor, first.newCumCents
	end
	for index = 1, #ROWS - 1 do
		local a, b = ROWS[index], ROWS[index + 1]
		if oldCumCents <= b.oldCumCents then
			local u = (oldCumCents - a.oldCumCents) / (b.oldCumCents - a.oldCumCents)
			local t = a.t + (b.t - a.t) * u
			local f = a.balanceFactor * (b.balanceFactor / a.balanceFactor) ^ u
			local nc = if a.newCumCents > 0 and b.newCumCents > 0
				then a.newCumCents * (b.newCumCents / a.newCumCents) ^ u
				else a.newCumCents + (b.newCumCents - a.newCumCents) * u
			return t, f, nc
		end
	end
	local last = ROWS[#ROWS]
	return last.t, last.balanceFactor, last.newCumCents
end

-- Conversion de l'argent d'un profil v17 (entrées en centimes, déjà assainies : entiers >= 0). Règles §23 :
-- - totalEarned = max(ancien, floor(nouveau cumul)) ;
-- - solde = min(floor(solde × F), max(solde, nouveau totalEarned), MaxCents), jamais sous l'ancien solde (borné à
--   MaxCents) ; la borne est appliquée AVANT floor (solde × F peut dépasser 2^53) ;
-- - customerEarned et bonusEarned × le même rapport (floor) : la part des primes (plafond D11) ne change pas ;
-- - puis les 3 cumuls passent en EUROS entiers (reste en centimes gardé à part).
function RenownRules.MigrateMoney(before: MoneyBefore): MoneyAfter
	local maxCents = G.MaxCents
	local oldTotal = toInt(before.totalEarned, 0, MAX_SAFE, 0)
	local balance = toInt(before.cents, 0, MAX_SAFE, 0)
	local minutes, factor, newCum = RenownRules.MigrationPoint(oldTotal)
	factor = math.max(1, factor)
	local totalNew = math.max(oldTotal, math.floor(math.min(newCum, MAX_SAFE)))
	local cap = math.min(math.max(balance, totalNew), maxCents)
	local scaled = math.floor(math.min(balance * factor, cap))
	local cents = math.max(scaled, math.min(balance, maxCents))
	local ratio = if oldTotal > 0 then totalNew / oldTotal else 1
	local customerCents = math.floor(math.min(toInt(before.customerEarned, 0, MAX_SAFE, 0) * ratio, MAX_SAFE))
	local bonusCents = math.floor(math.min(toInt(before.bonusEarned, 0, MAX_SAFE, 0) * ratio, MAX_SAFE))
	local unit = G.StatsUnitCents
	return {
		cents = cents,
		totalEarned = totalNew // unit,
		customerEarned = customerCents // unit,
		bonusEarned = bonusCents // unit,
		rest = { total = totalNew % unit, customer = customerCents % unit, bonus = bonusCents % unit },
		factor = factor,
		minutes = minutes,
		totalCents = totalNew,
	}
end

-- §23.6 : prix payé d'un objet après migration = min(floor(paid × F), plafond B de ce qui est possédé sur l'objet).
-- Plafond inconnu (nil) : prix payé inchangé (aucun gain possible). Jamais négatif.
function RenownRules.MigratePaid(paid: number, factor: number, ceiling: number?): number
	local base = toInt(paid, 0, MAX_SAFE, 0)
	if ceiling == nil then
		return base
	end
	local scaled = math.floor(math.min(base * math.max(1, factor), MAX_SAFE))
	return math.max(0, math.min(scaled, ceiling))
end

-- Restauration d'un prix payé : inverse exact de floor(p × F) quand F > 1 et que le plafond n'a pas mordu
-- (p < (floor(p × F) + 1) / F < p + 1). Si le plafond a mordu, le résultat est plus bas que l'original : jamais de gain.
function RenownRules.RestorePaid(paidB: number, factor: number): number
	local base = toInt(paidB, 0, MAX_SAFE, 0)
	if not isFinite(factor) or factor <= 1 then
		return base
	end
	return math.max(0, math.floor((base + 1) / factor))
end

-- ===== Codage du champ `rn` (schéma v18) =====

function RenownRules.DefaultBoosts(): EarnedBoosts
	return { stock = table.create(#EconomyRenown.Boosts.Earned, 0), active = 0, endsAt = 0, day = 0, used = 0 }
end

function RenownRules.Defaults(): RenownData
	return {
		migratedAt = 0,
		backup = nil,
		rest = { total = 0, customer = 0, bonus = 0 },
		tier = 0,
		endless = table.create(RenownRules.LineCount, 0),
		boosts = RenownRules.DefaultBoosts(),
	}
end

-- Forme disque compacte : { m = migratedAt, b = { cents, total, customer, bonus, version, factor }?, r = { 3 restes },
-- t = palier affiché, e = { niveaux sans fin par ligne }, k = { réserve ×3, ×4, ×5, actif, fin, jour, utilisé } }.
function RenownRules.Encode(rn: RenownData): { [string]: any }
	local out: { [string]: any } = {
		m = rn.migratedAt,
		r = { rn.rest.total, rn.rest.customer, rn.rest.bonus },
		t = rn.tier,
		e = table.clone(rn.endless),
		k = {},
	}
	local backup = rn.backup
	if backup then
		out.b = {
			backup.cents,
			backup.totalEarned,
			backup.customerEarned,
			backup.bonusEarned,
			backup.version,
			backup.factor,
		}
	end
	local k = out.k
	for _, count in rn.boosts.stock do
		table.insert(k, count)
	end
	table.insert(k, rn.boosts.active)
	table.insert(k, rn.boosts.endsAt)
	table.insert(k, rn.boosts.day)
	table.insert(k, rn.boosts.used)
	return out
end

-- Décodage tolérant : absent -> défauts ; valeur invalide bornée ou remise à défaut. Renvoie (données, corrections).
function RenownRules.Decode(raw: unknown): (RenownData, number)
	local data = RenownRules.Defaults()
	if raw == nil then
		return data, 0
	end
	if typeof(raw) ~= "table" then
		return data, 1
	end
	local r = raw :: { [string]: any }
	local fixed = 0
	local function int(value: unknown, min: number, max: number, fallback: number): number
		local result = toInt(value, min, max, fallback)
		if value ~= result then
			fixed += 1
		end
		return result
	end
	data.migratedAt = int(r.m, 0, MAX_SAFE, 0)
	local rest = if typeof(r.r) == "table" then r.r else {}
	data.rest = {
		total = int(rest[1], 0, G.StatsUnitCents - 1, 0),
		customer = int(rest[2], 0, G.StatsUnitCents - 1, 0),
		bonus = int(rest[3], 0, G.StatsUnitCents - 1, 0),
	}
	data.tier = int(r.t, 0, #EconomyRenown.Tiers - 1, 0)
	local endless = if typeof(r.e) == "table" then r.e else {}
	for line = 1, RenownRules.LineCount do
		data.endless[line] = int(endless[line], 0, RenownRules.MaxEndlessLevels(), 0)
	end
	if typeof(r.b) == "table" then
		local b = r.b
		data.backup = {
			cents = int(b[1], 0, MAX_SAFE, 0),
			totalEarned = int(b[2], 0, MAX_SAFE, 0),
			customerEarned = int(b[3], 0, MAX_SAFE, 0),
			bonusEarned = int(b[4], 0, MAX_SAFE, 0),
			version = int(b[5], 1, Renown.CurrentSchemaFrom, RenownRules.SchemaFrom),
			factor = if isFinite(b[6]) and b[6] >= 1 then b[6] else 1,
		}
	end
	local k = if typeof(r.k) == "table" then r.k else {}
	local earnedCount = #EconomyRenown.Boosts.Earned
	for index = 1, earnedCount do
		data.boosts.stock[index] = int(k[index], 0, RenownRules.MaxBoostStock, 0)
	end
	local active = int(k[earnedCount + 1], 0, EconomyRenown.Boosts.MaxMultiplier, 0)
	data.boosts.active = if active == 0 or RenownRules.EarnedSpec(active) ~= nil then active else 0
	data.boosts.endsAt = int(k[earnedCount + 2], 0, MAX_SAFE, 0)
	data.boosts.day = int(k[earnedCount + 3], 0, MAX_SAFE, 0)
	data.boosts.used = int(k[earnedCount + 4], 0, EconomyRenown.Boosts.DailyCapSeconds, 0)
	return data, fixed
end

-- Restauration d'un profil migré (relecture QA MA4, TC-CB-09) à partir de SA copie `rn.b` : forme disque v18 -> forme
-- disque v17, ou v20 -> v19 depuis le schéma v19 (la copie garde la version d'avant) : solde, 3 cumuls en centimes,
-- version, `rn` retiré, prix payés de la station ramenés par RestorePaid (jamais au-dessus de l'original). Renvoie nil si le profil n'a pas de copie (créé en v18 ou déjà restauré).
-- Procédure complète (copie OU version du DataStore) : docs/TechnicalArchitecture.md, section « Courbe B : branchement serveur ».
function RenownRules.Restore(encoded: { [string]: any }): { [string]: any }?
	local rn = encoded.rn
	local version = encoded.schemaVersion
	if
		typeof(rn) ~= "table"
		or typeof(rn.b) ~= "table"
		or typeof(version) ~= "number"
		or not Renown.IsCurveB(version)
	then
		return nil
	end
	local decoded = RenownRules.Decode(rn)
	local backup = decoded.backup
	if backup == nil then
		return nil
	end
	local out = table.clone(encoded)
	out.rn = nil
	-- QA security-chests-v19 m11 : version de la PAIRE sans courbe B (18 -> 17, 20 -> 19, 22 -> 21), jamais plus
	-- ancienne : un v20 issu d'un v18 revient en v19 (collection protégée), pas en v17.
	out.schemaVersion = version - 1
	out.cents = backup.cents
	local stats = if typeof(encoded.stats) == "table" then table.clone(encoded.stats) else {}
	stats.totalEarned = backup.totalEarned
	stats.customerEarned = backup.customerEarned
	stats.bonusEarned = backup.bonusEarned
	out.stats = stats
	local station = encoded.station
	if typeof(station) == "table" then
		out.station = RenownRules.MapStationPaid(
			station,
			function(_kind: unknown, _level: unknown, paid: number): number
				return RenownRules.RestorePaid(paid, backup.factor)
			end
		)
	end
	return out
end

-- Applique `map(genre, niveau, paid)` au prix payé de chaque objet de la station CODÉE (StationCodec : bâtiment
-- { id, genre, x, z, rot, niveau, paid, ... }, piste { id, largeur, paid, ... }, remontée { id, genre, bx, bz, tx, tz,
-- niveau, paid, ... }). Les entrées de forme inattendue sont recopiées telles quelles (le décodage les écartera).
local PAID_INDEX = { b = 7, s = 3, l = 8 }

function RenownRules.MapStationPaid(
	station: { [string]: any },
	map: (kind: unknown, level: unknown, paid: number) -> number
): { [string]: any }
	local out = table.clone(station)
	for key, paidIndex in PAID_INDEX do
		local list = station[key]
		if typeof(list) == "table" then
			local mapped = {}
			for index, entry in list do
				if typeof(entry) == "table" and isFinite(entry[paidIndex]) and entry[paidIndex] >= 0 then
					local copy = table.clone(entry)
					local kind = if key == "s" then "Slope" else entry[2]
					local level = if key == "b" then entry[6] elseif key == "l" then entry[7] else 1
					copy[paidIndex] = map(kind, level, math.floor(entry[paidIndex]))
					mapped[index] = copy
				else
					mapped[index] = entry
				end
			end
			out[key] = mapped
		end
	end
	return out
end

-- ===== m3 : niveaux sans fin (prix calculés par le SERVEUR) =====

local BANDS = EconomyRenown.Endless
local BAND_STARTS: { number } = {}
local MAX_ENDLESS_LEVELS = 0
for index, band in BANDS do
	BAND_STARTS[index] = MAX_ENDLESS_LEVELS
	MAX_ENDLESS_LEVELS += band.levelsPerLine
end

-- Nombre total de niveaux sans fin d'une ligne (toutes les tranches).
function RenownRules.MaxEndlessLevels(): number
	return MAX_ENDLESS_LEVELS
end

-- Arrondi à RoundSignificant chiffres significatifs des euros (au moins 0,10 €), en centimes entiers (`nice` du
-- simulateur ; demi arrondi vers le haut au lieu de « au pair » : écart possible d'un pas sur un demi exact).
function RenownRules.RoundPrice(cents: number): number
	if not isFinite(cents) or cents <= 10 then
		return 10
	end
	local euros = cents / 100
	local magnitude = 10 ^ (math.floor(math.log10(euros)) - (EconomyRenown.RoundSignificant - 1))
	local step = math.max(magnitude, 0.10)
	return math.floor(math.floor(euros / step + 0.5) * step * 100 + 0.5)
end

-- Tranche (index dans EconomyRenown.Endless) et rang dans la tranche du niveau `level` (0 = 1er niveau de la ligne).
-- nil au-delà de la dernière tranche.
function RenownRules.EndlessBandOf(level: number): (number?, number)
	for index = #BANDS, 1, -1 do
		if level >= BAND_STARTS[index] then
			if level - BAND_STARTS[index] >= BANDS[index].levelsPerLine then
				return nil, 0
			end
			return index, level - BAND_STARTS[index]
		end
	end
	return nil, 0
end

-- Prix (centimes) du niveau `level` (0 = 1er) de la ligne `line` (1..6, ordre EndlessLines) : premier prix de la tranche
-- × raison^(6 j + i), arrondi. nil si le niveau n'existe pas.
function RenownRules.EndlessPrice(line: number, level: number): number?
	if line < 1 or line > RenownRules.LineCount then
		return nil
	end
	local bandIndex, j = RenownRules.EndlessBandOf(level)
	if bandIndex == nil then
		return nil
	end
	local band = BANDS[bandIndex]
	return RenownRules.RoundPrice(band.firstPriceCents * band.growth ^ (RenownRules.LineCount * j + line - 1))
end

export type EndlessRefusal = "Line" | "Max" | "Tier" | "Funds"

-- Achat du niveau suivant de la ligne `line` : (possible, refus, prix). Plafonné à la tranche du palier en cours
-- (« Tier » : la tranche suivante s'ouvre avec le palier suivant). Le prix vient d'EndlessPrice (jamais du client).
function RenownRules.CanBuyEndless(
	levels: { number },
	line: number,
	tier: number,
	cents: number
): (boolean, EndlessRefusal?, number?)
	local current = levels[line]
	if current == nil then
		return false, "Line", nil
	end
	local bandIndex = RenownRules.EndlessBandOf(current)
	local price = RenownRules.EndlessPrice(line, current)
	if bandIndex == nil or price == nil then
		return false, "Max", nil
	end
	if BANDS[bandIndex].tier > tier then
		return false, "Tier", price
	end
	if not isFinite(cents) or cents < price then
		return false, "Funds", price
	end
	return true, nil, price
end

-- « L'ouvreur demande la tranche complète » (§24.7) : toutes les lignes ont fini la tranche du palier `tier`.
function RenownRules.BandComplete(levels: { number }, tier: number): boolean
	for index, band in BANDS do
		if band.tier == tier then
			local finish = BAND_STARTS[index] + band.levelsPerLine
			for line = 1, RenownRules.LineCount do
				if (levels[line] or 0) < finish then
					return false
				end
			end
			return true
		end
	end
	return true -- aucune tranche pour ce palier (palier 0)
end

-- Points d'affluence des niveaux possédés (somme géométrique fermée par tranche, même raison que le prix).
function RenownRules.EndlessPoints(levels: { number }): number
	local total = 0
	local count = RenownRules.LineCount
	for line = 1, count do
		local owned = levels[line] or 0
		for index, band in BANDS do
			local m = math.clamp(owned - BAND_STARTS[index], 0, band.levelsPerLine)
			if m > 0 then
				local g = band.affluenceGrowth
				local g6 = g ^ count
				local series = if math.abs(g6 - 1) < 1e-12 then m else (g6 ^ m - 1) / (g6 - 1)
				total += band.firstAffluence * g ^ (line - 1) * series
			end
		end
	end
	return total
end

-- ===== m2 : boosts gagnés et multiplicateur appliqué =====

function RenownRules.EarnedIndex(multiplier: number): number?
	for index, spec in EconomyRenown.Boosts.Earned do
		if spec.multiplier == multiplier then
			return index
		end
	end
	return nil
end

-- Fiche du boost gagné ×multiplier (durée lue dans la Config, jamais écrite en dur) ; nil si inconnu.
function RenownRules.EarnedSpec(multiplier: number): { multiplier: number, seconds: number }?
	local index = RenownRules.EarnedIndex(multiplier)
	return if index then EconomyRenown.Boosts.Earned[index] else nil
end

-- Multiplicateur appliqué à la dépense des clients = max(Fête, Coup de feu, boost gagné), JAMAIS leur produit, au plus
-- Boosts.MaxMultiplier (×5). Entrées invalides ou < 1 : 1.
function RenownRules.AppliedMultiplier(party: number, rush: number, earned: number): number
	local function m(value: number): number
		return if isFinite(value) and value > 1 then value else 1
	end
	return math.min(math.max(m(party), m(rush), m(earned)), EconomyRenown.Boosts.MaxMultiplier)
end

-- Multiplicateur du boost gagné en cours à `now` (1 si aucun).
function RenownRules.ActiveEarned(boosts: EarnedBoosts, now: number): number
	if boosts.active > 1 and boosts.endsAt > now then
		return boosts.active
	end
	return 1
end

-- Ajoute `count` boosts ×multiplier à la réserve (bornée). Renvoie (nouvel état, ajoutés).
function RenownRules.GrantEarned(boosts: EarnedBoosts, multiplier: number, count: number): (EarnedBoosts, number)
	local index = RenownRules.EarnedIndex(multiplier)
	if index == nil or not isFinite(count) or count < 1 then
		return boosts, 0
	end
	local out = table.clone(boosts)
	out.stock = table.clone(boosts.stock)
	local before = out.stock[index] or 0
	out.stock[index] = math.min(RenownRules.MaxBoostStock, before + math.floor(count))
	return out, out.stock[index] - before
end

export type EarnedRefusal = "Unknown" | "Empty" | "Busy" | "DailyCap"

-- Lance un boost gagné de la réserve : (possible, refus, nouvel état, fin). Un seul boost gagné à la fois (« les autres
-- attendent ») ; durée = min(durée de la Config, reste du plafond du jour UTC).
function RenownRules.ActivateEarned(
	boosts: EarnedBoosts,
	multiplier: number,
	now: number
): (boolean, EarnedRefusal?, EarnedBoosts, number?)
	local index = RenownRules.EarnedIndex(multiplier)
	if index == nil then
		return false, "Unknown", boosts, nil
	end
	if (boosts.stock[index] or 0) < 1 then
		return false, "Empty", boosts, nil
	end
	if RenownRules.ActiveEarned(boosts, now) > 1 then
		return false, "Busy", boosts, nil
	end
	local day = now // DAY_SECONDS
	local used = if boosts.day == day then boosts.used else 0
	local left = EconomyRenown.Boosts.DailyCapSeconds - used
	if left <= 0 then
		return false, "DailyCap", boosts, nil
	end
	local seconds = math.min(EconomyRenown.Boosts.Earned[index].seconds, left)
	local out = table.clone(boosts)
	out.stock = table.clone(boosts.stock)
	out.stock[index] -= 1
	out.active = multiplier
	out.endsAt = now + seconds
	out.day = day
	out.used = used + seconds
	return true, nil, out, out.endsAt
end

-- ===== Plafonds par palier (MA6, §20) =====

local function tierSpec(tier: number): any
	local tiers = EconomyRenown.Tiers
	return tiers[math.clamp(math.floor(if isFinite(tier) then tier else 0), 0, #tiers - 1) + 1]
end

-- Plafond de la référence hors ligne (centimes / min) du palier (remplace Limits.MaxOfflineRefCents en v18).
function RenownRules.OfflineRefCap(tier: number): number
	return tierSpec(tier).offlineRefCapCents
end

-- Borne de DÉCODAGE de away.refCents (AlphaSave) : le décodeur ne connaît pas le palier ; il borne au plus grand
-- plafond des paliers quand la courbe B est active (le plafond du palier s'applique au calcul, OfflineRules), sinon au
-- garde-fou actuel.
local MAX_TIER_OFFLINE_CAP = 0
for _, spec in EconomyRenown.Tiers do
	MAX_TIER_OFFLINE_CAP = math.max(MAX_TIER_OFFLINE_CAP, spec.offlineRefCapCents)
end

function RenownRules.OfflineRefDecodeCap(): number
	return if RenownRules.Enabled then MAX_TIER_OFFLINE_CAP else Limits.MaxOfflineRefCents
end

-- Référence des quêtes (centimes / min) du palier : remplace EconomyShop.Quests.RefCapPerLevelCents × niveau en v18.
function RenownRules.QuestRefCap(tier: number): number
	return tierSpec(tier).questRefCapCents
end

-- Prix d'un coffre ou de la vitrine en v18 : minutes × revenu de début du palier, arrondi à 2 chiffres significatifs.
function RenownRules.ShopPriceCents(minutes: number, tier: number): number
	local raw = minutes * tierSpec(tier).refStartCents
	if not isFinite(raw) or raw <= 0 then
		return 0
	end
	local magnitude = 10 ^ (math.floor(math.log10(raw)) - 1)
	return math.max(1, math.floor(math.floor(raw / magnitude + 0.5) * magnitude + 0.5))
end

-- Prix répétables et primes fixes en v18 : valeur actuelle × TierScale du palier (entier, arrondi en dessous).
function RenownRules.Scaled(cents: number, tier: number): number
	return math.floor(math.min(cents * tierSpec(tier).scale, G.MaxCents))
end

-- ===== Gardes (§22, MA5) =====

-- largeCredit en v18 : max(300 €, LargeCreditMinutes × R_ref).
function RenownRules.LargeCreditCents(refCents: number): number
	local ref = if isFinite(refCents) and refCents > 0 then refCents else 0
	return math.max(G.LargeCreditFloorCents, math.floor(math.min(G.LargeCreditMinutes * ref, MAX_SAFE)))
end

-- MA5 : R_ref plausible ? (au plus RefPlausibleTierEndFactor × revenu de fin du palier ; au-delà : anomalie).
function RenownRules.RefPlausible(refCents: number, tier: number): boolean
	return isFinite(refCents) and refCents <= G.RefPlausibleTierEndFactor * tierSpec(tier).refEndCents
end

-- MA5 : la pastille `index` de la ligne `line` d'un objet `kind` est-elle la part d'un OUVREUR de palier (jamais dans
-- `paid`, jamais remboursée : Refunds.TierOpeners = false) ? Ouvreurs « UP:Genre/Ligne#n » de la Config.
local OPENER_STEPS: { [string]: boolean } = {}
for _, spec in EconomyRenown.Tiers do
	local opener = spec.opener
	if opener and opener:sub(1, 3) == "UP:" then
		OPENER_STEPS[opener:sub(4)] = true
	end
end

function RenownRules.IsOpenerStep(kind: string, line: string, index: number): boolean
	return EconomyRenown.Refunds.TierOpeners == false and OPENER_STEPS[`{kind}/{line}#{index}`] == true
end

-- Contrôles de forme au chargement (erreur explicite plutôt qu'une économie fausse).
do
	local boosts = EconomyRenown.Boosts
	for _, spec in boosts.Earned do
		assert(
			spec.multiplier > 1 and spec.multiplier <= boosts.MaxMultiplier and spec.seconds > 0,
			"[RenownRules] boost gagné : ×1 < multiplicateur <= MaxMultiplier, durée > 0"
		)
	end
	assert(G.MaxCents < 2 ^ 53, "[RenownRules] Guards.MaxCents doit rester sous 2^53")
	assert(G.StatsUnitCents == 100, "[RenownRules] cumuls en euros entiers (StatsUnitCents = 100)")
	assert(#ROWS >= 2, "[RenownRules] table de migration vide")
	assert(#EconomyRenown.Tiers == 11, "[RenownRules] 11 paliers attendus (0 à 10)")
end

return table.freeze(RenownRules)
