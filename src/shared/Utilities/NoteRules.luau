--!strict
-- NoteRules : règles PURES de la note de service et de la note globale de la station (affichage seulement : aucun effet propre, aucun argent). Propriétaire : lead-luau-developer.
-- Module PUR, testé hors Studio par tests/unit/Beauty.spec (critère §10.8 n° 11).
-- Référence : GDD v1.3 §10.3 ; miroir de tools/validation/economy_phase3_sim.py (mean_recent_wait, service_note,
-- global_note). Écart de formulation assumé, aligné sur le script (modèle exécutable du designer) : le critère
-- Attente utilise le malus de l'attente MOYENNE des WaitWindow derniers clients servis (WaitMalus(moyenne)).
-- Les mêmes termes sont déjà dans la satisfaction (pas de double compte) : ces notes ne modifient RIEN.

local BeautyRules = require(script.Parent.BeautyRules)
local Economy = require(script.Parent.Parent.Config.Economy)
local SnowRules = require(script.Parent.SnowRules)

local NOTES = Economy.Notes
local SAT = Economy.Satisfaction
local SLOPE = Economy.Slope

-- Entrées des notes (VisitorService les assemble chaque seconde à partir de l'environnement et de la simulation).
export type NoteInput = {
	open: boolean, -- station ouverte (note globale 0 sinon)
	slopeLengthMeters: number,
	snowQuality: number, -- qualité moyenne de la neige 0..100
	stationBeauty: number, -- 0..100
	rentalLevel: number, -- 0 = aucune location
	cafeLevel: number, -- 0 = aucun café
	meanWait: number, -- attente moyenne (s) au téléski des WaitWindow derniers clients servis (0 sans client)
}

export type ServiceDetail = {
	wait: number, -- critère Attente 0..100
	welcome: number, -- critère Accueil
	food: number, -- critère Restauration
	upkeep: number, -- critère Entretien (qualité moyenne de la neige)
	note: number, -- moyenne arrondie 0..100
}

local NoteRules = {}

local function halfUp(value: number): number
	return math.floor(value + 0.5)
end

-- Malus d'attente (même règle que VisitorRules.WaitMalus, recopiée pour éviter un require circulaire).
function NoteRules.WaitMalus(waitSeconds: number): number
	if waitSeconds ~= waitSeconds or waitSeconds <= SAT.WaitFreeSeconds then
		return 0
	end
	return math.min(SAT.WaitMalusMax, math.floor((waitSeconds - SAT.WaitFreeSeconds) / SAT.WaitStepSeconds))
end

-- Attente moyenne des `window` dernières valeurs de `waits` (fin de liste = plus récentes) ; 0 si vide.
function NoteRules.MeanWait(waits: { number }, window: number?): number
	local size = window or NOTES.WaitWindow
	local count = math.min(size, #waits)
	if count <= 0 then
		return 0
	end
	local total = 0
	for index = #waits - count + 1, #waits do
		total += waits[index]
	end
	return total / count
end

-- Note de service (0..100) = moyenne arrondie de Attente, Accueil, Restauration, Entretien (le critère Prix est
-- masqué tant que le réglage des prix est hors périmètre).
function NoteRules.ServiceDetail(input: NoteInput): ServiceDetail
	local wait = math.max(0, 100 - NOTES.WaitPointsPerMalus * NoteRules.WaitMalus(input.meanWait))
	local welcome = if input.rentalLevel > 0 then NOTES.AccueilWithRental else NOTES.AccueilWithoutRental
	local food = if input.cafeLevel >= 2
		then NOTES.Restauration.Level2
		elseif input.cafeLevel >= 1 then NOTES.Restauration.Level1
		else NOTES.Restauration.None
	local upkeep = math.clamp(input.snowQuality, 0, 100)
	return {
		wait = wait,
		welcome = welcome,
		food = food,
		upkeep = upkeep,
		note = math.clamp(halfUp((wait + welcome + food + upkeep) / 4), 0, 100),
	}
end

function NoteRules.ServiceNote(input: NoteInput): number
	return NoteRules.ServiceDetail(input).note
end

-- Attribut Player « ServiceDetail » (affichage seulement, panneau de la station de l'ui-ux) : les 4 critères en
-- entiers 0..100 arrondis, « attente,accueil,restauration,entretien » (ex. « 90,100,70,0 »).
function NoteRules.ServiceDetailAttribute(detail: ServiceDetail): string
	local parts: { string } = {}
	for _, value in { detail.wait, detail.welcome, detail.food, detail.upkeep } do
		local safe = if value == value then value else 0
		table.insert(parts, tostring(math.clamp(halfUp(safe), 0, 100)))
	end
	return table.concat(parts, ",")
end

-- Note globale (0..100) = satisfaction prévue d'un visiteur moyen : Base + piste + neige + beauté + café (+10, +15
-- au niv. 2, NoCafe sans café) + RentalLevel2Bonus x part des clients qui louent (location niv. 2) - malus de
-- l'attente moyenne ; 0 station fermée. La réputation tend vers cette note.
function NoteRules.GlobalNote(input: NoteInput): number
	if not input.open then
		return 0
	end
	local span = SLOPE.MaxLength - SLOPE.MinLength
	local slope = if span > 0
		then math.clamp(
			halfUp(SAT.SlopeBonusMax * (input.slopeLengthMeters - SLOPE.MinLength) / span),
			0,
			SAT.SlopeBonusMax
		)
		else 0
	local cafe = if input.cafeLevel >= 2
		then SAT.CafeServedLevel2
		elseif input.cafeLevel >= 1 then SAT.CafeServed
		else SAT.NoCafe
	local rental2 = if input.rentalLevel >= 2 then SAT.RentalLevel2Bonus * Economy.Visitors.NoGearShare else 0
	local note = SAT.Base
		+ slope
		+ SnowRules.SnowTerm(input.snowQuality)
		+ BeautyRules.BeautyTerm(input.stationBeauty)
		+ cafe
		+ rental2
		- NoteRules.WaitMalus(input.meanWait)
	return math.clamp(halfUp(note), 0, 100)
end

return table.freeze(NoteRules)
