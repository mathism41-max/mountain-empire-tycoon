--!strict
-- DayCycleRules : cycle jour / nuit de l'alpha (20 min : 15 de jour, 5 de nuit), calcul pur à partir d'une heure injectée. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance) : même formule au serveur (os.time(), autorité) et au client
-- (workspace:GetServerTimeNow(), affichage seulement). Testé : tests/unit/DayCycle.spec.
-- Repère COMMUN à tous les serveurs : jour n = [AnchorOffset + n x cycle, AnchorOffset + (n + 1) x cycle[, l'aube au
-- début. Un changement de serveur (« Jouer seul ») ne fait donc gagner aucune aube (R4) ; l'indice du jour sert à payer
-- les nuitées une seule fois (Types/Alpha.DomainData.lastDawnPaid).
-- Référence : docs/design/PHASE4_ALPHA_SPEC.md §3 A2 (jour et nuit, DEC-029 point 4), TechnicalArchitecture §8 quindecies.

local Alpha = require(script.Parent.Parent.Types.Alpha)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)

type DayCycleState = Alpha.DayCycleState
type DayCycleConfig = EconomyAlpha.DayCycleConfig

local DayCycleRules = {}

DayCycleRules.Default = EconomyAlpha.DayCycle

-- Durée d'un jour de jeu complet (jour + nuit), en secondes.
function DayCycleRules.CycleSeconds(config: DayCycleConfig?): number
	local c = config or EconomyAlpha.DayCycle
	return c.DaySeconds + c.NightSeconds
end

-- Indice du jour de jeu contenant l'instant `now` (secondes Unix, fraction acceptée). Valeur non finie -> 0.
function DayCycleRules.DayIndex(now: number, config: DayCycleConfig?): number
	local c = config or EconomyAlpha.DayCycle
	if now ~= now or now == math.huge or now == -math.huge then
		return 0
	end
	return math.floor((now - c.AnchorOffset) / DayCycleRules.CycleSeconds(c))
end

-- Instant (secondes Unix) de l'aube du jour `dayIndex`.
function DayCycleRules.DawnAt(dayIndex: number, config: DayCycleConfig?): number
	local c = config or EconomyAlpha.DayCycle
	return c.AnchorOffset + dayIndex * DayCycleRules.CycleSeconds(c)
end

-- Heure affichable 0..24 : le jour va de DawnClock à DuskClock, la nuit de DuskClock à DawnClock (+ 24).
local function clockFor(phase: Alpha.DayPhase, fraction: number, c: DayCycleConfig): number
	local clock: number
	if phase == "Day" then
		clock = c.DawnClock + (c.DuskClock - c.DawnClock) * fraction
	else
		clock = c.DuskClock + (24 - c.DuskClock + c.DawnClock) * fraction
	end
	return clock % 24
end

-- État complet à l'instant `now`. Pur : mêmes entrées -> même état.
function DayCycleRules.State(now: number, config: DayCycleConfig?): DayCycleState
	local c = config or EconomyAlpha.DayCycle
	local cycle = DayCycleRules.CycleSeconds(c)
	local safeNow = if now ~= now or now == math.huge or now == -math.huge then c.AnchorOffset else now
	local dayIndex = math.floor((safeNow - c.AnchorOffset) / cycle)
	local into = (safeNow - c.AnchorOffset) - dayIndex * cycle -- 0 <= into < cycle
	local phase: Alpha.DayPhase
	local intoPhase, phaseLength
	if into < c.DaySeconds then
		phase, intoPhase, phaseLength = "Day", into, c.DaySeconds
	else
		phase, intoPhase, phaseLength = "Night", into - c.DaySeconds, c.NightSeconds
	end
	return {
		dayIndex = dayIndex,
		phase = phase,
		secondsIntoPhase = intoPhase,
		secondsLeft = phaseLength - intoPhase,
		progress = into / cycle,
		clockTime = clockFor(phase, intoPhase / phaseLength, c),
	}
end

-- Facteur d'arrivées (spec A2) : la nuit sans éclairage, NightArrivalFactor (0,6) ; sinon 1. « Réduire les
-- mouvements » et les réglages d'affichage n'y changent rien (décision serveur).
function DayCycleRules.ArrivalFactor(phase: Alpha.DayPhase, nightLights: boolean, config: DayCycleConfig?): number
	local c = config or EconomyAlpha.DayCycle
	if phase == "Night" and not nightLights then
		return c.NightArrivalFactor
	end
	return 1
end

-- Changement observé entre deux états (boucle serveur à 1 Hz) : nouvelle phase et/ou nouvelle aube. Un saut d'horloge
-- de plusieurs jours ne compte qu'UNE aube (les nuitées se paient par indice de jour, jamais en rafale).
function DayCycleRules.Transition(previous: DayCycleState?, current: DayCycleState): (boolean, boolean)
	if previous == nil then
		return true, false
	end
	local phaseChanged = previous.phase ~= current.phase or previous.dayIndex ~= current.dayIndex
	local dawn = current.dayIndex > previous.dayIndex
	return phaseChanged, dawn
end

return table.freeze(DayCycleRules)
