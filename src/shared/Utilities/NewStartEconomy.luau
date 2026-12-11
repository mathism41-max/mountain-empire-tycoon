--!strict
-- NewStartEconomy : valeurs d'argent du nouveau début validées par le créateur (DEC-143, 2026-12-11) lues dans Config/EconomyNewStart : primes des objectifs (café 1 500 €, nouvel objectif « Embauche ta 1re employée » +2 500 €), prix de la buvette (9 000 €). Propriétaire : lead-luau-developer.
--
-- DERRIÈRE LE DRAPEAU : chaque fonction reçoit `on` (Utilities/NewStartLayout.IsOn(), passé par l'appelant : module
-- pur, testé par tests/unit/NewStart.spec). Éteint : rien ne change (Config/Economy.Objectives seule).
-- Config/EconomyNewStart appartient au game-economy-designer : LECTURE SEULE ici.
-- Aucune nouvelle clé de sauvegarde : l'objectif HireFirst s'inscrit dans l'ensemble existant `objectivesCompleted`
-- (identifiant SAUVEGARDÉ : ne jamais le renommer), avec la même règle « une seule prime par sauvegarde ».
-- Le total des primes ne change pas (4 000 € -> 1 500 € + 2 500 €, NOUVEAU_DEBUT_ECONOMIE §4) : HireFirst est refusé à un
-- profil dont le café a été payé 4 000 € (CafePaidOldRate, lot 4).

local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyNewStart = require(script.Parent.Parent.Config.EconomyNewStart)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)

type ObjectiveSpec = EconomyTypes.ObjectiveSpec

local NewStartEconomy = {}

NewStartEconomy.HireFirstId = "HireFirst"

-- Texte de repli de l'objectif (le texte affiché vient de UI/Strings, clé proposée Objectives.HireFirst : ui-ux).
local HIRE_FIRST_TEXT = "Embauche ta 1re employée"

local BY_ID: { [string]: ObjectiveSpec } = {}
for _, spec in Economy.Objectives do
	local reward = (EconomyNewStart.Objectives :: any)[spec.id]
	if typeof(reward) == "number" and reward ~= spec.reward then
		local copy = table.clone(spec)
		copy.reward = reward
		BY_ID[spec.id] = table.freeze(copy)
	end
end
BY_ID[NewStartEconomy.HireFirstId] = table.freeze({
	id = "HireFirst",
	text = HIRE_FIRST_TEXT,
	reward = EconomyNewStart.Objectives.HireFirst,
	condition = "StaffHired",
} :: ObjectiveSpec)
table.freeze(BY_ID)

-- Objectif tel qu'il vaut dans le nouveau début (prime remplacée, ou HireFirst), nil = règle d'aujourd'hui.
function NewStartEconomy.Objective(id: unknown, on: boolean): ObjectiveSpec?
	if not on or typeof(id) ~= "string" then
		return nil
	end
	return BY_ID[id]
end

-- Objectif tel qu'il s'AFFICHE (HUD, carnet, messages) : celui du nouveau début s'il existe, sinon Config/Economy ; nil
-- si inconnu. Drapeau éteint : exactement EconomyRules.GetObjective (prime du café 4 000 €, pas de HireFirst).
function NewStartEconomy.DisplayObjective(id: unknown, on: boolean): ObjectiveSpec?
	local override = NewStartEconomy.Objective(id, on)
	if override then
		return override
	end
	if typeof(id) ~= "string" then
		return nil
	end
	for _, spec in Economy.Objectives do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

-- ===== HireFirst réservé aux nouveaux départs (lot 4, QA 2026-12-11 §3 point 1) =====
-- Repère SAUVEGARDÉ dans l'ensemble existant `objectivesCompleted` (identifiant inconnu de la Config : gardé par
-- Types/PlayerData.sanitizeObjectives, jamais payé, jamais compté ni affiché) : « la prime du café a été versée au tarif
-- du nouveau départ (1 500 €) ». Écrit par Services/ObjectiveService au même pas que BuildCafe, drapeau allumé. Un
-- profil qui a BuildCafe SANS ce repère a touché les 4 000 € d'avant : il ne reçoit pas HireFirst (total 6 000 €).
-- Ne jamais renommer.
NewStartEconomy.CafeMarkerId = "NewStartCafe"

-- Repère à inscrire avec l'objectif `id` réussi (nil : aucun).
function NewStartEconomy.MarkerAfter(id: unknown, on: boolean): string?
	if on and id == "BuildCafe" then
		return NewStartEconomy.CafeMarkerId
	end
	return nil
end

-- Prime du café déjà versée au tarif d'AVANT (4 000 €) ? (BuildCafe réussi sans le repère du nouveau départ.)
function NewStartEconomy.CafePaidOldRate(completed: { [string]: any }): boolean
	return completed.BuildCafe ~= nil and completed[NewStartEconomy.CafeMarkerId] == nil
end

-- Prix de pose de la buvette de la place (genre MulledWineStand) pour un nouveau départ ; nil drapeau éteint
-- (prix du catalogue). Lu par la plaque de la buvette (lot 4 : plaque, emplacement et modèle MET_Place_Buvette_A).
function NewStartEconomy.BuvettePrice(on: boolean): number?
	return if on then EconomyNewStart.PadPrices.MulledWineStand else nil
end

return table.freeze(NewStartEconomy)
