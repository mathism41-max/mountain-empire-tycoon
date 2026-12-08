--!strict
-- GroomGoalRules : règles PURES de l'avancement de la mission 7.2 « toutes les pistes damées » et de la piste que la dameuse va prendre (lot U0-B, P3 ; ui-ux). Propriétaire : ui-ux.
-- Lecture seule des attributs du Player posés par le serveur (ClientContract : SlopesGroomed, SlopesTotal,
-- GroomerNextSlope / GroomerNextColor, GroomerSlope / GroomerColor ; StoryMissions « Ch07M2=Open »). Aucun service,
-- aucune Instance : testé par tests/unit/U1Ui2.spec.luau.
--
-- - Ligne d'objectif (UI/RefonteHud.SetStoryGoal) : seulement mission 7.2 ouverte, profil chargé, pas pendant la
--   conduite (l'écran de conduite UI/GroomerScreen occupe le haut de l'écran et dit la piste en cours).
-- - Compte : entiers >= 0, damées bornées au total ; « prêt » quand toutes les pistes (au moins une) sont damées.
-- - Piste : pendant la conduite, la piste du passage EN COURS (GroomerSlope / GroomerColor) ; à pied, celle de la
--   PROCHAINE sortie (GroomerNextSlope / GroomerNextColor). Identifiant 0 ou couleur inconnue : aucune piste.

export type Count = { groomed: number, total: number, share: number, ready: boolean }

local MISSION = "Ch07M2"
local COLORS: { [string]: boolean } = { Green = true, Blue = true, Red = true, Black = true }

local GroomGoalRules = {}

GroomGoalRules.Mission = MISSION

local function whole(value: unknown): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return 0
	end
	return math.max(0, math.floor(value :: number))
end

function GroomGoalRules.MissionOpen(missions: { [string]: string }?): boolean
	return missions ~= nil and missions[MISSION] == "Open"
end

function GroomGoalRules.Count(groomed: unknown, total: unknown): Count
	local all = whole(total)
	local done = math.min(whole(groomed), all)
	return {
		groomed = done,
		total = all,
		share = if all > 0 then done / all else 0,
		ready = all > 0 and done >= all,
	}
end

-- Couleur ("Green"…) de la piste à montrer, nil si aucune.
function GroomGoalRules.SlopeColor(
	driving: boolean,
	slope: unknown,
	color: unknown,
	nextSlope: unknown,
	nextColor: unknown
): string?
	local id = if driving then slope else nextSlope
	local value = if driving then color else nextColor
	if whole(id) <= 0 or typeof(value) ~= "string" or not COLORS[value :: string] then
		return nil
	end
	return value :: string
end

-- Ligne d'objectif à montrer ? (mission ouverte, profil chargé, pas en conduite).
function GroomGoalRules.ShowGoal(missionOpen: boolean, loaded: boolean, driving: boolean): boolean
	return missionOpen and loaded and not driving
end

return table.freeze(GroomGoalRules)
