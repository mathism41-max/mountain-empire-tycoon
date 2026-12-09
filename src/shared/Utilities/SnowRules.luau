--!strict
-- SnowRules : règles PURES de la neige de la piste (tronçons de 20 m, usure à chaque descente, damage par tronçon, qualité moyenne, terme Neige, états affichés, forme sauvegardée). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance), testé hors Studio par tests/unit/Snow.spec.
-- Référence : GDD v1.3 §10.2, §10.6, critères §10.8 n° 1, 4 et 13 ; miroir de tools/validation/economy_phase3_sim.py
-- (fresh_snow, snow_mean, snow_term, usure dans tick_visitors).
-- Qualité d'un tronçon : 0..100 par pas de 1/16 en mémoire (Economy.Snow.WearPerDescent = 1/16 depuis le 2026-12-08 :
-- exact en virgule flottante) ; sauvegardée au demi-point (EncodeQuality, écart ≤ 0,25 au rechargement).
-- Piste neuve ou retracée : Economy.Snow.Start (0, neige naturelle). Chaque descente d'un skieur use CHAQUE tronçon
-- de WearPerDescent (plancher 0). Station fermée : aucun skieur, donc aucune usure. Le terme Neige est un BONUS qui
-- s'use (0..Satisfaction.SnowMax), jamais un malus : une piste jamais damée donne l'économie de la v1.2.
-- Seul SlopeService écrit la neige sauvegardée ; VisitorRules use une COPIE de travail pendant les pas simulés.

local Economy = require(script.Parent.Parent.Config.Economy)
local Limits = require(script.Parent.Parent.Config.Limits)

local SNOW = Economy.Snow
local SNOW_MAX = Economy.Satisfaction.SnowMax
local EPSILON = 1e-9

export type SnowState = "Groomed" | "Marked" | "Tracked" -- « Damée », « Marquée », « Tracée » (affichage)

local SnowRules = {}

local function halfUp(value: number): number
	return math.floor(value + 0.5)
end

-- Qualité bornée 0..100, arrondie au 1/16 (pas de l'usure : une neige usée en cours de partie n'est pas « recalée »
-- par Resize ; la forme sauvegardée reste au demi-point, EncodeQuality).
local function clampQuality(value: number): number
	if value ~= value then
		return SNOW.Start
	end
	return math.clamp(math.round(value * 16) / 16, 0, 100)
end

-- Nombre de tronçons d'une piste de `lengthMeters` (au moins 1, au plus Limits.SchemaMaxSnowSections).
function SnowRules.SectionCount(lengthMeters: number): number
	if lengthMeters ~= lengthMeters or lengthMeters <= 0 then
		return 1
	end
	local count = math.ceil(lengthMeters / SNOW.SectionLength - EPSILON)
	return math.clamp(count, 1, Limits.SchemaMaxSnowSections)
end

-- Neige d'une piste neuve ou retracée : tous les tronçons à Snow.Start.
function SnowRules.Fresh(lengthMeters: number): { number }
	return table.create(SnowRules.SectionCount(lengthMeters), SNOW.Start)
end

-- Ajuste une neige relue au nombre de tronçons de la piste mesurée : tronçons en trop retirés, manquants ajoutés à
-- Snow.Start, valeurs bornées 0..100 au demi-point. Renvoie (neige, modifiée ?). `sections` absent : neige neuve.
function SnowRules.Resize(sections: { number }?, lengthMeters: number): ({ number }, boolean)
	local count = SnowRules.SectionCount(lengthMeters)
	if sections == nil then
		return SnowRules.Fresh(lengthMeters), true
	end
	local result = table.create(count, SNOW.Start)
	local changed = #sections ~= count
	for index = 1, math.min(count, #sections) do
		local value = sections[index]
		local fixed = if typeof(value) == "number" then clampQuality(value) else SNOW.Start
		result[index] = fixed
		if fixed ~= value then
			changed = true
		end
	end
	return result, changed
end

-- Usure EN PLACE de `descents` descentes (WearPerDescent par descente et par tronçon, plancher 0). Équivaut à
-- `descents` usures successives (le plancher est monotone). Renvoie la table.
-- Arbre v2 (DEC-074) : `descents` peut être fractionnaire (usure × (1 − SnowWear) de l'arbre) ; `floor` (PIS_SA, neige
-- de culture : 60) : après le passage, aucun tronçon ne reste sous `floor` (les canons couvrent toute la piste).
function SnowRules.WearInPlace(sections: { number }, descents: number, floor: number?): { number }
	if descents ~= descents or descents <= 0 then
		return sections
	end
	-- Arrondi au 1/256 (exact en virgule flottante ; inchangé pour un nombre entier de descentes, pas de 1/16).
	local wear = math.floor(SNOW.WearPerDescent * descents * 256 + 0.5) / 256
	local minimum = if floor ~= nil and floor == floor then math.clamp(floor, 0, 100) else 0
	for index, value in sections do
		sections[index] = math.max(minimum, value - wear)
	end
	return sections
end

-- Usure sur une COPIE (la table d'origine n'est pas modifiée).
function SnowRules.Wear(sections: { number }, descents: number): { number }
	return SnowRules.WearInPlace(table.clone(sections), descents)
end

-- Damage d'un tronçon (tranche B : la dameuse traverse le tronçon) : qualité -> Snow.Groomed. Refus (false, rien
-- changé) si l'indice n'est pas un entier dans 1..#sections (« tronçon hors piste », critère 15).
function SnowRules.Groom(sections: { number }, index: unknown): boolean
	if typeof(index) ~= "number" or index ~= index or math.floor(index) ~= index then
		return false
	end
	if index < 1 or index > #sections then
		return false
	end
	sections[index] = SNOW.Groomed
	return true
end

-- Tronçon traversé à `distanceMeters` du départ de la piste (1..#sections), nil hors piste.
function SnowRules.SectionAt(sectionCount: number, distanceMeters: number): number?
	if distanceMeters ~= distanceMeters or distanceMeters < 0 then
		return nil
	end
	local index = math.floor(distanceMeters / SNOW.SectionLength) + 1
	if index > sectionCount then
		return nil
	end
	return index
end

-- Qualité moyenne (0..100) ; 0 sans tronçon.
function SnowRules.Mean(sections: { number }): number
	local count = #sections
	if count == 0 then
		return 0
	end
	local total = 0
	for _, value in sections do
		total += value
	end
	return total / count
end

-- Phase 3, tranche B (rendu du ruban) : qualité moyenne sur la portion [fromFraction, toFraction] de la piste
-- (0 = départ en haut, 1 = arrivée), pondérée par la longueur couverte de chaque tronçon (tronçons de même
-- longueur au rendu). 0 sans tronçon ; portion vide : tronçon qui la contient.
function SnowRules.MeanOver(sections: { number }, fromFraction: number, toFraction: number): number
	local count = #sections
	if count == 0 then
		return 0
	end
	local a = math.clamp(math.min(fromFraction, toFraction), 0, 1) * count
	local b = math.clamp(math.max(fromFraction, toFraction), 0, 1) * count
	if b - a < EPSILON then
		local index = math.clamp(math.floor(a) + 1, 1, count)
		return sections[index]
	end
	local total = 0
	for index = math.max(1, math.floor(a) + 1), math.min(count, math.ceil(b)) do
		local covered = math.min(b, index) - math.max(a, index - 1)
		if covered > 0 then
			total += sections[index] * covered
		end
	end
	return total / (b - a)
end

-- Terme Neige de la satisfaction : arrondi(qualité moyenne x SnowMax / 100), 0..SnowMax, jamais négatif.
function SnowRules.SnowTerm(meanQuality: number): number
	if meanQuality ~= meanQuality then
		return 0
	end
	return math.clamp(halfUp(meanQuality * SNOW_MAX / 100), 0, SNOW_MAX)
end

-- État affiché (ruban, panneau) : >= GroomedLabel « Damée », >= TrackedLabel « Marquée », sinon « Tracée ».
function SnowRules.StateOf(meanQuality: number): SnowState
	if meanQuality >= SNOW.GroomedLabel then
		return "Groomed"
	elseif meanQuality >= SNOW.TrackedLabel then
		return "Marked"
	end
	return "Tracked"
end

-- ===== Forme sauvegardée (StationCodec) : demi-points entiers 0..200 =====

function SnowRules.EncodeQuality(value: number): number
	return math.clamp(math.round(clampQuality(value) * 2), 0, 200)
end

function SnowRules.DecodeQuality(half: number): number
	return math.clamp(half, 0, 200) / 2
end

return table.freeze(SnowRules)
