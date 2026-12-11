--!strict
-- RefonteSave : défauts, codage compact et décodage défensif des 6 champs du schéma v9 (refonte DEC-040 à DEC-047 : onboarding, crew, upgrades, progress, boosts, daily), et champs posés par la migration v8 -> v9. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Appelé par Types/PlayerData (migration, assainissement, Encode). Contrats :
-- Types/Refonte (RefonteFields). Testé : tests/unit/SaveV9.spec.
--
-- Règles de décodage (mêmes principes que PlayerData J1-01 et AlphaSave) :
-- - Champ ABSENT : valeur par défaut, aucune correction.
-- - Nombre fini hors bornes ou non entier : BORNÉ ; valeur non numérique, NaN, infinie : défaut. Entrée invalide
--   (identifiant mal formé, poste inconnu, genre inconnu) : écartée. Chaque champ corrigé est compté (Fix) et
--   journalisé par PlayerDataService (anomalie "sanitized").
-- - Bornes de SCHÉMA larges (une baisse d'un plafond de jeu ne détruit jamais une sauvegarde) : le jeu applique ses
--   propres plafonds (Config/EconomyProgression) au moment de l'achat.
-- - Forme disque compacte (TechnicalArchitecture §8 octodecies) : compétences en liste triée d'identifiants (sans
--   horodatage ; relues avec la valeur 1), records en tables plates.

local LegacyRules = require(script.Parent.LegacyRules)
local Limits = require(script.Parent.Parent.Config.Limits)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local Station = require(script.Parent.Parent.Types.Station)

type RefonteFields = Refonte.RefonteFields

export type Fix = { field: string, fixed: number }

-- Forme codée (disque) : tables plates, clés courtes.
export type EncodedRefonteFields = {
	onboarding: { [string]: any },
	crew: { [string]: { number } },
	upgrades: { [string]: { [string]: number } },
	progress: { [string]: any },
	boosts: { [string]: any },
	daily: { [string]: any },
}

local INT_MAX = 2 ^ 53
local COUNTER_MAX = 2 ^ 31 - 1

-- Bornes de schéma (larges, voir l'en-tête).
local SCHEMA = table.freeze({
	MaxPads = 256,
	PadIdMax = 24,
	MaxUpgradeObjects = 512,
	ObjectKeyMax = 24,
	MaxLinesPerObject = 16,
	LineIdMax = 16,
	MaxStepsPerLine = 64,
	MaxTraitSteps = 16,
	MaxLevel = 100000,
	MaxPointsBonus = 1000,
	MaxSkills = 512,
	SkillIdMax = 16,
	MaxMastery = 100000,
	MaxRecordKeys = 1024,
	RecordKeyMax = 48,
	MaxRevenueRank = 200,
	MaxBoostStock = 99,
	MaxDecorsOwed = 32,
	MaxFunnel = 2 ^ 14 - 1, -- DEC-107 G : Utilities/FunnelRules.MaxEncoded (même valeur, vérifiée par Analytics.spec)
	MaxMoments = 3, -- U1 : Utilities/EarlyMomentRules.MaxEncoded (même valeur, vérifiée par EarlyMoments.spec)
	-- Relecture QA MA6 : plus de copie en dur (1e14) : suit Limits.MaxCents (9e15 quand la courbe B est active).
	MaxCents = Limits.MaxCents,
})

local RefonteSave = {}

RefonteSave.Schema = SCHEMA
-- Champs du schéma v9, dans l'ordre de Types/Refonte.RefonteFields.
RefonteSave.V9Fields = table.freeze({ "onboarding", "crew", "upgrades", "progress", "boosts", "daily" })

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Identifiant sauvegardé : lettre puis lettres, chiffres, _ ; longueur 1..max.
function RefonteSave.IsId(value: unknown, max: number): boolean
	return typeof(value) == "string" and #value >= 1 and #value <= max and string.match(value, "^%a[%w_]*$") ~= nil
end

-- Clé de record : "<genre>", "<genre>#<rang>", "<genre>#<rang>/<ligne>", "Crew#<poste>/<qualité>".
local function isRecordKey(value: unknown): boolean
	return typeof(value) == "string"
		and #value >= 1
		and #value <= SCHEMA.RecordKeyMax
		and string.match(value, "^%a[%w_#/]*$") ~= nil
end

-- ===== Défauts =====

function RefonteSave.NewProgress(): Refonte.ProgressData
	return {
		level = 1,
		xp = 0,
		xpTotal = 0,
		pointsBonus = 0,
		skills = {},
		mastery = {},
		records = { copies = {}, steps = {}, levels = {}, beauty = {}, revenue = 0 },
	}
end

function RefonteSave.NewBoosts(): Refonte.BoostData
	return { stock = {}, partyEndsAt = 0, speedEndsAt = 0, partyDay = 0, partyUsedToday = 0, freePartyDay = 0 }
end

function RefonteSave.NewDaily(): Refonte.DailyData
	return { nextDay = 1, cycle = 0, streak = 0, lastAt = 0, refCentsPerMin = 0, decorsOwed = {} }
end

-- Profil NEUF : Réveil de la station (boutons au sol), personne d'embauché, niveau 1, cadeau du jour 1 prêt.
function RefonteSave.Defaults(): RefonteFields
	return {
		onboarding = { phase = "Awakening", pads = {}, servedByHand = 0 },
		crew = {},
		upgrades = {},
		progress = RefonteSave.NewProgress(),
		boosts = RefonteSave.NewBoosts(),
		daily = RefonteSave.NewDaily(),
	}
end

-- ===== Codage =====

local function sortedKeys(map: { [string]: any }): { string }
	local keys: { string } = {}
	for key in map do
		table.insert(keys, key)
	end
	table.sort(keys)
	return keys
end

local function cloneCounts(map: { [string]: number }): { [string]: number }
	local out: { [string]: number } = {}
	for key, value in map do
		out[key] = value
	end
	return out
end

function RefonteSave.Encode(fields: RefonteFields): EncodedRefonteFields
	local onboarding = fields.onboarding
	local crew: { [string]: { number } } = {}
	for post, record in fields.crew do
		local traits = record.traits
		crew[post] = {
			if record.hired then 1 else 0,
			record.paid,
			traits.Speed or 0,
			traits.Kindness or 0,
			traits.Extra or 0,
		}
	end
	local upgrades: { [string]: { [string]: number } } = {}
	for key, lines in fields.upgrades do
		upgrades[key] = cloneCounts(lines)
	end
	local progress = fields.progress
	local records = progress.records
	local boosts = fields.boosts
	local daily = fields.daily
	local legacyBits, legacyWorn = LegacyRules.Encode(daily.legacy)
	return {
		onboarding = {
			ph = if onboarding.phase == "FreeBuild" then 1 else 0,
			pads = cloneCounts(onboarding.pads),
			sh = onboarding.servedByHand,
			-- DEC-107 G : drapeau de l'entonnoir, écrit seulement s'il est posé (profils d'avant : clé absente).
			af = if onboarding.funnel and onboarding.funnel > 0 then onboarding.funnel else nil,
			-- U1 : moments uniques (EarlyMomentRules), écrits seulement s'ils sont posés.
			mo = if onboarding.moments and onboarding.moments > 0 then onboarding.moments else nil,
		},
		crew = crew,
		upgrades = upgrades,
		progress = {
			lv = progress.level,
			xp = progress.xp,
			xt = progress.xpTotal,
			pb = progress.pointsBonus,
			sk = sortedKeys(progress.skills),
			ms = cloneCounts(progress.mastery),
			-- DEC-136 point 3 : dernière réattribution, écrite seulement si posée (profils d'avant : clé absente).
			ra = if progress.respecAt and progress.respecAt > 0 then progress.respecAt else nil,
			rc = {
				c = cloneCounts(records.copies),
				s = cloneCounts(records.steps),
				l = cloneCounts(records.levels),
				b = cloneCounts(records.beauty),
				r = records.revenue,
			},
		},
		boosts = {
			st = cloneCounts(boosts.stock),
			pe = boosts.partyEndsAt,
			se = boosts.speedEndsAt,
			pd = boosts.partyDay,
			pu = boosts.partyUsedToday,
			fd = boosts.freePartyDay,
		},
		daily = {
			nd = daily.nextDay,
			cy = daily.cycle,
			sr = daily.streak,
			la = daily.lastAt,
			rr = daily.refCentsPerMin,
			dw = table.clone(daily.decorsOwed),
			-- DEC-147 : cosmétiques « Héritage de Steve » (bits `lo`, choix `lw`), écrits seulement s'ils existent.
			lo = legacyBits,
			lw = legacyWorn,
		},
	}
end

-- ===== Décodage =====

type Tally = { count: number }

local function clampInt(value: unknown, min: number, max: number, fallback: number, tally: Tally): number
	local result = if isFinite(value) then math.clamp(math.floor(value :: number), min, max) else fallback
	if value ~= nil and value ~= result then
		tally.count += 1
	end
	return result
end

local function asTable(value: unknown, tally: Tally): { [any]: any }
	if typeof(value) == "table" then
		return value :: any
	end
	if value ~= nil then
		tally.count += 1
	end
	return {}
end

-- Ensemble « identifiant -> entier » : clés valides (`isKey`), valeurs entières bornées, au plus `maxEntries` clés
-- (ordre alphabétique : les clés en surplus sont écartées). Une valeur hors bornes est bornée (comptée).
local function decodeCounts(
	raw: unknown,
	isKey: (unknown) -> boolean,
	min: number,
	max: number,
	maxEntries: number,
	tally: Tally
): { [string]: number }
	local t = asTable(raw, tally)
	local keys: { string } = {}
	for key, value in t do
		if isKey(key) and isFinite(value) then
			table.insert(keys, key :: string)
		else
			tally.count += 1
		end
	end
	table.sort(keys)
	local out: { [string]: number } = {}
	for index, key in keys do
		if index > maxEntries then
			tally.count += 1
			continue
		end
		out[key] = clampInt(t[key], min, max, min, tally)
	end
	return out
end

local function padKey(value: unknown): boolean
	return RefonteSave.IsId(value, SCHEMA.PadIdMax)
end

local function lineKey(value: unknown): boolean
	return RefonteSave.IsId(value, SCHEMA.LineIdMax)
end

local function objectKey(value: unknown): boolean
	return RefonteSave.IsId(value, SCHEMA.ObjectKeyMax)
end

local function branchKey(value: unknown): boolean
	return typeof(value) == "string" and Refonte.SkillBranches[value] == true
end

local function kindKey(value: unknown): boolean
	return typeof(value) == "string" and Refonte.BoostKinds[value] == true
end

local function decodeOnboarding(raw: unknown, tally: Tally): Refonte.OnboardingData
	local r = asTable(raw, tally)
	local phaseCode = clampInt(r.ph, 0, 1, 0, tally)
	return {
		phase = if phaseCode == 1 then "FreeBuild" else "Awakening",
		pads = decodeCounts(r.pads, padKey, 0, INT_MAX, SCHEMA.MaxPads, tally),
		servedByHand = clampInt(r.sh, 0, COUNTER_MAX, 0, tally),
		-- DEC-107 G : absent = nil (pas encore évalué) ; hors bornes = borné (compté).
		funnel = if r.af == nil then nil else clampInt(r.af, 0, SCHEMA.MaxFunnel, 0, tally),
		-- U1 : moments uniques (EarlyMomentRules.MaxEncoded) ; absent = nil.
		moments = if r.mo == nil then nil else clampInt(r.mo, 0, SCHEMA.MaxMoments, 0, tally),
	}
end

local function decodeCrew(raw: unknown, tally: Tally): Refonte.CrewData
	local r = asTable(raw, tally)
	local crew: Refonte.CrewData = {}
	for post, entry in r do
		if typeof(post) ~= "string" or Refonte.StaffPosts[post] ~= true or typeof(entry) ~= "table" then
			tally.count += 1
			continue
		end
		local e = entry :: { any }
		local hired = clampInt(e[1], 0, 1, 0, tally) == 1
		crew[post] = {
			hired = hired,
			paid = clampInt(e[2], 0, SCHEMA.MaxCents, 0, tally),
			traits = {
				Speed = clampInt(e[3], 0, SCHEMA.MaxTraitSteps, 0, tally),
				Kindness = clampInt(e[4], 0, SCHEMA.MaxTraitSteps, 0, tally),
				Extra = clampInt(e[5], 0, SCHEMA.MaxTraitSteps, 0, tally),
			},
		}
	end
	return crew
end

local function decodeUpgrades(raw: unknown, tally: Tally): Refonte.UpgradeData
	local r = asTable(raw, tally)
	local keys: { string } = {}
	for key, lines in r do
		if objectKey(key) and typeof(lines) == "table" then
			table.insert(keys, key :: string)
		else
			tally.count += 1
		end
	end
	table.sort(keys)
	local out: Refonte.UpgradeData = {}
	for index, key in keys do
		if index > SCHEMA.MaxUpgradeObjects then
			tally.count += 1
			continue
		end
		local lines = decodeCounts(r[key], lineKey, 0, SCHEMA.MaxStepsPerLine, SCHEMA.MaxLinesPerObject, tally)
		if next(lines) ~= nil then
			out[key] = lines
		end
	end
	return out
end

local function decodeProgress(raw: unknown, tally: Tally): Refonte.ProgressData
	local r = asTable(raw, tally)
	local skills: { [string]: number } = {}
	local count = 0
	for _, id in ipairs(asTable(r.sk, tally)) do
		if RefonteSave.IsId(id, SCHEMA.SkillIdMax) and skills[id] == nil and count < SCHEMA.MaxSkills then
			skills[id] = 1
			count += 1
		else
			tally.count += 1
		end
	end
	local rc = asTable(r.rc, tally)
	return {
		level = clampInt(r.lv, 1, SCHEMA.MaxLevel, 1, tally),
		xp = clampInt(r.xp, 0, COUNTER_MAX, 0, tally),
		xpTotal = clampInt(r.xt, 0, INT_MAX, 0, tally),
		pointsBonus = clampInt(r.pb, 0, SCHEMA.MaxPointsBonus, 0, tally),
		skills = skills,
		mastery = decodeCounts(r.ms, branchKey, 0, SCHEMA.MaxMastery, 8, tally),
		records = {
			copies = decodeCounts(rc.c, isRecordKey, 0, COUNTER_MAX, SCHEMA.MaxRecordKeys, tally),
			steps = decodeCounts(rc.s, isRecordKey, 0, COUNTER_MAX, SCHEMA.MaxRecordKeys, tally),
			levels = decodeCounts(rc.l, isRecordKey, 0, COUNTER_MAX, SCHEMA.MaxRecordKeys, tally),
			beauty = decodeCounts(rc.b, isRecordKey, 0, 100, SCHEMA.MaxRecordKeys, tally),
			revenue = clampInt(rc.r, 0, SCHEMA.MaxRevenueRank, 0, tally),
		},
		-- DEC-136 point 3 : absent = nil (jamais : 1re réattribution permise) ; hors bornes = borné (compté). Une date
		-- dans le futur est gardée telle quelle : SkillTreeRules.RespecWait la ramène à « maintenant ».
		respecAt = if r.ra == nil then nil else clampInt(r.ra, 0, INT_MAX, 0, tally),
	}
end

local function decodeBoosts(raw: unknown, tally: Tally): Refonte.BoostData
	local r = asTable(raw, tally)
	return {
		stock = decodeCounts(r.st, kindKey, 0, SCHEMA.MaxBoostStock, 8, tally),
		partyEndsAt = clampInt(r.pe, 0, INT_MAX, 0, tally),
		speedEndsAt = clampInt(r.se, 0, INT_MAX, 0, tally),
		partyDay = clampInt(r.pd, 0, COUNTER_MAX, 0, tally),
		partyUsedToday = clampInt(r.pu, 0, 86400, 0, tally),
		freePartyDay = clampInt(r.fd, 0, COUNTER_MAX, 0, tally),
	}
end

local function decodeDaily(raw: unknown, tally: Tally): Refonte.DailyData
	local r = asTable(raw, tally)
	local decors: { string } = {}
	for _, kind in ipairs(asTable(r.dw, tally)) do
		if typeof(kind) == "string" and Station.BuildingKinds[kind] == true and #decors < SCHEMA.MaxDecorsOwed then
			table.insert(decors, kind)
		else
			tally.count += 1
		end
	end
	-- DEC-147 : absent = aucun cosmétique ; bits inconnus ou choix invalides écartés (comptés).
	local legacy, legacyFixes = LegacyRules.Decode(r.lo, r.lw)
	tally.count += legacyFixes
	return {
		nextDay = clampInt(r.nd, 1, 7, 1, tally),
		cycle = clampInt(r.cy, 0, COUNTER_MAX, 0, tally),
		streak = clampInt(r.sr, 0, COUNTER_MAX, 0, tally),
		lastAt = clampInt(r.la, 0, INT_MAX, 0, tally),
		refCentsPerMin = clampInt(r.rr, 0, SCHEMA.MaxCents, 0, tally),
		decorsOwed = decors,
		legacy = legacy,
	}
end

-- Décode les 6 champs v9 d'un enregistrement (forme codée) ; champs absents -> défauts sans correction.
function RefonteSave.Decode(raw: { [string]: any }): (RefonteFields, { Fix })
	local fixes: { Fix } = {}
	local function run<T>(field: string, decoder: (unknown, Tally) -> T): T
		local tally: Tally = { count = 0 }
		local value = decoder(raw[field], tally)
		if tally.count > 0 then
			table.insert(fixes, { field = field, fixed = tally.count })
		end
		return value
	end
	local fields: RefonteFields = {
		onboarding = run("onboarding", decodeOnboarding),
		crew = run("crew", decodeCrew),
		upgrades = run("upgrades", decodeUpgrades),
		progress = run("progress", decodeProgress),
		boosts = run("boosts", decodeBoosts),
		daily = run("daily", decodeDaily),
	}
	return fields, fixes
end

-- ===== Migration v8 -> v9 (DEC-047 : profils de test _DEV, seuls profils existants) =====
-- Construction libre (ils ont déjà une station), Léa DÉJÀ embauchée au guichet (aucun débit : paid = 0), niveau 1,
-- XP 0, AUCUNE XP rétroactive (les records sont alignés EN SILENCE sur la station au chargement par ProgressService :
-- reconstruire un objet existant ne paie pas d'XP), boosts vides, cadeau du jour 1 prêt, aucune pastille. Le niveau
-- actuel des objets est gardé (téléski déjà niveau 2 : il garde son niveau 2 et sa cadence de 5 s comme base, ses
-- pastilles partent de 0 ; voir docs/TechnicalArchitecture.md §8 novodecies).
function RefonteSave.MigratedFields(): RefonteFields
	local fields = RefonteSave.Defaults()
	fields.onboarding = { phase = "FreeBuild", pads = {}, servedByHand = 0 }
	fields.crew = { Tickets = { hired = true, paid = 0, traits = { Speed = 0, Kindness = 0, Extra = 0 } } }
	return fields
end

return table.freeze(RefonteSave)
