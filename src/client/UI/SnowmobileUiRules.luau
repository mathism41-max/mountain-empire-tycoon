--!strict
-- SnowmobileUiRules : règles PURES de l'interface de la motoneige (DEC-097 points 12, 14 et 27 ; relecture QA m6 et m11) : quel écran montrer (invite « Monter derrière », conduite, passager), vitesse en km/h, aides de touches. Propriétaire : ui-ux.
-- Spécification : docs/ui/MOTONEIGE_UI.md. Testé par tests/unit/SnowmobileUi.spec. Aucun service, aucune Instance.
--
-- API :
--   SnowmobileUiRules.Mode(status?, hidden): Mode     -- "None" | "Board" | "Drive" | "Passenger"
--   SnowmobileUiRules.KmH(studsPerSecond): number      -- vitesse affichée (1 stud = 0,28 m), toujours positive
--   SnowmobileUiRules.SpeedShare(speed, max): number   -- 0..1 (barre de vitesse)
--   SnowmobileUiRules.Hints(mode): { Hint }            -- aides de touches de l'écran (action + mot)
--   SnowmobileUiRules.MetersPerStud

export type Mode = "None" | "Board" | "Drive" | "Passenger"

-- Ce que l'écran lit dans SnowmobileController.GetStatus() (mêmes champs).
export type Status = {
	ready: boolean?,
	state: string?, -- "" | "Driving" | "Passenger"
	speed: number?,
	pending: boolean?,
	boardTarget: number?,
}

export type Hint = { action: string, word: string } -- action : Config/InputActions ; word : clé de Strings.Snowmobile

local SnowmobileUiRules = {}

SnowmobileUiRules.MetersPerStud = 0.28 -- échelle du projet (skill import-blender-roblox)

-- En balade : toujours l'écran de la balade (les fenêtres le cachent à l'affichage, pas ici). À pied : l'invite
-- « Monter derrière <nom> » seulement si une place est proposée, rien n'attend de réponse et rien ne la cache.
function SnowmobileUiRules.Mode(status: Status?, hidden: boolean): Mode
	if typeof(status) ~= "table" then
		return "None"
	end
	if status.state == "Driving" then
		return "Drive"
	elseif status.state == "Passenger" then
		return "Passenger"
	end
	local target = status.boardTarget
	if not hidden and status.pending ~= true and typeof(target) == "number" and target > 0 then
		return "Board"
	end
	return "None"
end

function SnowmobileUiRules.KmH(speed: any): number
	if typeof(speed) ~= "number" or speed ~= speed or math.abs(speed) == math.huge then
		return 0
	end
	return math.floor(math.abs(speed) * SnowmobileUiRules.MetersPerStud * 3.6 + 0.5)
end

function SnowmobileUiRules.SpeedShare(speed: any, max: any): number
	if typeof(speed) ~= "number" or typeof(max) ~= "number" or speed ~= speed or max ~= max or max <= 0 then
		return 0
	end
	return math.clamp(math.abs(speed) / max, 0, 1)
end

local DRIVE_HINTS: { Hint } = table.freeze({
	table.freeze({ action = "SnowmobileThrottle", word = "Throttle" }),
	table.freeze({ action = "SnowmobileBrake", word = "Brake" }),
	table.freeze({ action = "SnowmobileSteer", word = "Steer" }),
	table.freeze({ action = "SnowmobileExit", word = "Exit" }),
})
local PASSENGER_HINTS: { Hint } = table.freeze({
	table.freeze({ action = "SnowmobileExit", word = "Exit" }),
})
local BOARD_HINTS: { Hint } = table.freeze({
	table.freeze({ action = "SnowmobileSummon", word = "Board" }),
})
local NO_HINTS: { Hint } = table.freeze({})

function SnowmobileUiRules.Hints(mode: Mode): { Hint }
	if mode == "Drive" then
		return DRIVE_HINTS
	elseif mode == "Passenger" then
		return PASSENGER_HINTS
	elseif mode == "Board" then
		return BOARD_HINTS
	end
	return NO_HINTS
end

return table.freeze(SnowmobileUiRules)
