--!strict
-- XpRules : règles PURES de l'XP du joueur (niveau, XP d'une source « % », points ❄, règle du record anti-abus, paliers de recettes, niveau affiché d'un employé). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/Refonte.spec. Le serveur (ProgressService, B2) est le SEUL à
-- appeler AddXp ; aucune Remote ne donne d'XP. Référence : docs/design/ARBRE_COMPETENCES_XP.md §1 et §5.
-- Configuration injectable (tests) ; par défaut Config/EconomyProgression.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type XpRecords = Refonte.XpRecords
type XpGain = Refonte.XpGain

local XpRules = {}

local DEFAULT = EconomyProgression

-- Garde technique : un gain d'XP absurde (bug, valeur corrompue) ne doit pas faire boucler AddXp sans fin.
local MAX_LEVELS_PER_GAIN = 1000

-- XP pour passer du niveau n au niveau n + 1 : R(n) = arrondi à RoundTo de (A × n^B + C). n entier >= 1.
function XpRules.LevelRequired(level: number, config: EconomyProgression.LevelConfig?): number
	local c = config or DEFAULT.Level
	local n = math.max(1, math.floor(level))
	local raw = c.A * n ^ c.B + c.C
	return math.floor(raw / c.RoundTo + 0.5) * c.RoundTo
end

-- XP d'une source « % » : arrondi au-dessus (part × R(niveau)), minimum 1. Calcul ENTIER en points de base
-- (part × 10 000 arrondie) pour éviter les erreurs de virgule flottante (0,2 × 995 doit donner 199, pas 200).
function XpRules.PercentXp(share: number, level: number, config: EconomyProgression.LevelConfig?): number
	if share ~= share or share <= 0 then
		return 0
	end
	local basisPoints = math.floor(share * 10000 + 0.5)
	local required = XpRules.LevelRequired(level, config)
	return math.max(1, (basisPoints * required + 9999) // 10000)
end

-- XP de la source `source` au niveau `level` (fixes : ClientStaff / ClientManual ; « % » : Xp.Pct). 0 si inconnue.
function XpRules.SourceXp(
	source: Refonte.XpSource,
	level: number,
	config: EconomyProgression.ProgressionConfig?
): number
	local c = config or DEFAULT
	if source == "ClientStaff" then
		return c.Xp.ClientStaff
	elseif source == "ClientManual" then
		return c.Xp.ClientManual
	end
	local share = c.Xp.Pct[source]
	if share == nil then
		return 0
	end
	return XpRules.PercentXp(share, level, c.Level)
end

-- ❄ gagnés en passant AU niveau `level` (depuis level − 1) : PerLevel, + 1 aux niveaux multiples de BonusEvery.
function XpRules.PointsForLevel(level: number, config: EconomyProgression.PointsConfig?): number
	local c = config or DEFAULT.Points
	if level < 2 then
		return 0
	end
	return c.PerLevel + (if level % c.BonusEvery == 0 then 1 else 0)
end

-- ❄ gagnés par les niveaux, du niveau 1 au niveau `level` (hors chapitres) : (level − 1) + floor(level / 10).
function XpRules.PointsEarned(level: number, config: EconomyProgression.PointsConfig?): number
	local c = config or DEFAULT.Points
	local n = math.max(1, math.floor(level))
	return (n - 1) * c.PerLevel + n // c.BonusEvery
end

-- Ajoute `amount` XP (entier >= 0) à l'état (level, xp dans le niveau, xpTotal). Passe autant de niveaux que
-- nécessaire. Pas de niveau maximum. Une XP négative, NaN ou non entière est ignorée (gain nul).
function XpRules.AddXp(
	level: number,
	xp: number,
	xpTotal: number,
	amount: number,
	config: EconomyProgression.ProgressionConfig?
): XpGain
	local c = config or DEFAULT
	if amount ~= amount or amount <= 0 or amount ~= math.floor(amount) then
		return { level = level, xp = xp, xpTotal = xpTotal, levelsGained = 0, pointsGained = 0 }
	end
	-- Calcul sur des locales (le résultat est une table neuve : rien n'est écrit dans le profil ici).
	local newLevel, newXp, levelsGained, pointsGained = level, xp + amount, 0, 0
	while levelsGained < MAX_LEVELS_PER_GAIN do
		local required = XpRules.LevelRequired(newLevel, c.Level)
		if newXp < required then
			break
		end
		newXp -= required
		newLevel += 1
		levelsGained += 1
		pointsGained += XpRules.PointsForLevel(newLevel, c.Points)
	end
	return {
		level = newLevel,
		xp = newXp,
		xpTotal = xpTotal + amount,
		levelsGained = levelsGained,
		pointsGained = pointsGained,
	}
end

-- ===== Règle du record (ARBRE §1.3) =====

function XpRules.NewRecords(): XpRecords
	return { copies = {}, steps = {}, levels = {}, beauty = {}, revenue = 0 }
end

-- Compteur générique : renvoie le nombre d'unités NOUVELLES (au-dessus du record, plafonné à `cap` si donné) et
-- met le record à jour. Un compte qui baisse (démolition) ne change rien ; un compte NaN ou négatif vaut 0.
function XpRules.Bump(map: { [string]: number }, key: string, count: number, cap: number?): number
	local value = if count == count and count > 0 then math.floor(count) else 0
	if cap ~= nil then
		value = math.min(value, cap)
	end
	local best = map[key] or 0
	if value <= best then
		return 0
	end
	map[key] = value
	return value - best
end

-- Nouvel objet : `count` = nombre ACTUEL d'objets de ce genre dans la station (après la pose). Renvoie les copies
-- qui donnent de l'XP « Build » (0 ou 1 en pratique, au plus MaxCopiesPerType au total sur toute la vie du profil).
function XpRules.RecordCopies(
	records: XpRecords,
	kind: string,
	count: number,
	config: EconomyProgression.XpConfig?
): number
	local c = config or DEFAULT.Xp
	return XpRules.Bump(records.copies, kind, count, c.MaxCopiesPerType)
end

-- Clé de pastille : "<genre>#<rang>/<ligne>" (rang 1..MaxCopiesPerType : position de l'objet parmi ceux de son genre,
-- triés par identifiant). nil si le rang dépasse le plafond (aucune XP).
function XpRules.StepKey(kind: string, rank: number, line: string, config: EconomyProgression.XpConfig?): string?
	local c = config or DEFAULT.Xp
	if rank ~= rank or rank < 1 or rank > c.MaxCopiesPerType or rank ~= math.floor(rank) then
		return nil
	end
	return `{kind}#{rank}/{line}`
end

-- Pastilles : `steps` = pastilles ACTUELLES de la ligne pour cet objet. Renvoie les pastilles nouvelles payées en XP.
function XpRules.RecordSteps(records: XpRecords, key: string?, steps: number): number
	if key == nil then
		return 0
	end
	return XpRules.Bump(records.steps, key, steps, nil)
end

-- Niveau de bâtiment : `level` = niveau ACTUEL (1 = aucun niveau gagné). Renvoie les niveaux nouveaux payés en XP.
function XpRules.RecordLevel(
	records: XpRecords,
	kind: string,
	rank: number,
	level: number,
	config: EconomyProgression.XpConfig?
): number
	local c = config or DEFAULT.Xp
	if rank ~= rank or rank < 1 or rank > c.MaxCopiesPerType then
		return 0
	end
	-- Le niveau 1 ne paie rien : on compte les niveaux GAGNÉS (level − 1).
	return XpRules.Bump(records.levels, `{kind}#{math.floor(rank)}`, level - 1, nil)
end

-- Beauté d'un lieu : renvoie les points de beauté au-dessus du record (plafond 100).
function XpRules.RecordBeauty(records: XpRecords, place: string, beauty: number): number
	return XpRules.Bump(records.beauty, place, beauty, 100)
end

-- Palier n° `rank` (1 = 100 €, 2 = 200 €, 3 = 500 €, 4 = 1 000 €…) en centimes.
function XpRules.RevenueMilestoneCents(rank: number, config: EconomyProgression.XpConfig?): number
	local c = config or DEFAULT.Xp
	local series = c.RevenueSeries
	local decade = (rank - 1) // #series
	local position = (rank - 1) % #series + 1
	return c.RevenueFirstCents * series[position] * 10 ^ decade
end

-- Paliers franchis par le cumul des euros payés par les skieurs (`earnedCents`, ne baisse jamais) : renvoie le nombre
-- de NOUVEAUX paliers et met `records.revenue` à jour. Borné (au plus 60 paliers par appel : 10^20 centimes).
function XpRules.RecordRevenue(records: XpRecords, earnedCents: number, config: EconomyProgression.XpConfig?): number
	if earnedCents ~= earnedCents or earnedCents <= 0 then
		return 0
	end
	local start = records.revenue
	local rank = start
	while rank - start < 60 and earnedCents >= XpRules.RevenueMilestoneCents(rank + 1, config) do
		rank += 1
	end
	records.revenue = rank
	return rank - start
end

-- ===== Employés =====

-- Niveau affiché (« Léa Niv. 2 ») = 1 + floor(pastilles achetées / 2), au plus StaffLevelMax.
function XpRules.StaffLevel(traits: { [string]: number }, config: EconomyProgression.ProgressionConfig?): number
	local c = config or DEFAULT
	local total = 0
	for _, steps in traits do
		if steps == steps and steps > 0 then
			total += math.floor(steps)
		end
	end
	return math.min(c.StaffLevelMax, 1 + total // 2)
end

return table.freeze(XpRules)
