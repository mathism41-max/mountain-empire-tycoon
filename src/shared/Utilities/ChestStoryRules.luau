--!strict
-- ChestStoryRules : règles PURES des mises en scène « la glace prend feu » (Mythique) et « la montagne s'ouvre » (Divin, Limité en attendant la sienne), docs/design/SCENARIO_MYTHIQUE_DIVIN.md : instants, avancements 0..1, hauteurs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance. Tout part des repères du déroulé (ChestArenaRules.Timeline) : aucune durée n'est changée, le
-- tirage et les chances non plus. Versions rapides, lots, « Passer » et faux bug : "None" (aucun de ces ajouts).

local ChestArenaRules = require(script.Parent.ChestArenaRules)
local Types = require(script.Parent.Parent.Types.ChestArena)

type Timeline = Types.Timeline

export type Story = "None" | "Mythic" | "Divine"

local ChestStoryRules = {}

local INF = math.huge
local window = ChestArenaRules.Window
local ease = ChestArenaRules.Ease

-- Mythique : secondes après le retour de la lumière (falseEndUntil), sauf mention.
local EMBER_AFTER = 0.7 -- après la fausse fin
local FLOOR_SECONDS = 1.4
local WALL_FROM, WALL_SECONDS = 1.4, 2
local FLOAT_FROM, FLOAT_SPREAD, FLOAT_SECONDS = 3.4, 1.4, 1.8
local LIFT_FROM, LIFT_SECONDS = 5.4, 0.9
local FREEZE_BEFORE = 0.5 -- avant l'ouverture : plus un mouvement
ChestStoryRules.ChestLiftStuds = 1.2
ChestStoryRules.Shards = 24 -- au plus (budget du scénario §5)
-- Divin : secondes après le sommet (summitAt), sauf mention.
local SHADOW_FROM, SHADOW_TO = 2, 5
local DOOR_GAP = 0.3
local SINK_SECONDS = 0.7
local AURORA_SECONDS = 3 -- de la porte à l'horizon

function ChestStoryRules.Of(timeline: Timeline, enabled: boolean): Story
	if not enabled or timeline.mode ~= "Full" then
		return "None"
	end
	if timeline.rarity == "Mythic" then
		return "Mythic"
	end
	return if timeline.sequence == "C" then "Divine" else "None"
end

-- ===== Mythique =====

-- Braise sous le socle, seule dans le noir (0..1) ; elle disparaît dans la lumière quand ça repart.
function ChestStoryRules.Ember(tl: Timeline, t: number): number
	if tl.falseEnd == INF then
		return 0
	end
	local from = tl.falseEnd + EMBER_AFTER
	return ease("InOutSine", window(t, from, from + 0.5)) * (1 - window(t, tl.falseEndUntil, tl.falseEndUntil + 0.4))
end

function ChestStoryRules.FloorCracks(tl: Timeline, t: number): number
	return ease("OutCubic", window(t, tl.falseEndUntil, tl.falseEndUntil + FLOOR_SECONDS))
end

function ChestStoryRules.WallCracks(tl: Timeline, t: number): number
	local from = tl.falseEndUntil + WALL_FROM
	return ease("OutCubic", window(t, from, from + WALL_SECONDS))
end

-- Noir presque complet autour de la braise (0..1), jusqu'au retour de la lumière.
function ChestStoryRules.Blackout(tl: Timeline, t: number): number
	if tl.falseEnd == INF or t >= tl.falseEndUntil then
		return 0
	end
	return ease("InOutSine", window(t, tl.falseEnd + 0.3, tl.falseEnd + EMBER_AFTER))
end

-- Grotte qui retombe dans la pénombre après l'éclat rouge du palier : seules les fissures éclairent (0..1).
function ChestStoryRules.Gloom(tl: Timeline, t: number): number
	if tl.falseEndUntil == INF then
		return 0
	end
	return ease("InOutSine", window(t, tl.falseEndUntil + 0.5, tl.falseEndUntil + 1.7))
end

function ChestStoryRules.IsFrozen(tl: Timeline, t: number): boolean
	return t >= tl.openAt - FREEZE_BEFORE and t < tl.openAt
end

-- Éclat `index` sur `count` : (montée 0..1, secondes depuis qu'il flotte, éjection 0..1 après l'ouverture).
function ChestStoryRules.Shard(tl: Timeline, t: number, index: number, count: number): (number, number, number)
	local from = tl.falseEndUntil + FLOAT_FROM + FLOAT_SPREAD * (index - 1) / math.max(1, count - 1)
	local held = math.min(t, tl.openAt - FREEZE_BEFORE)
	local rise = ease("InOutSine", window(held, from, from + FLOAT_SECONDS))
	return rise, math.max(0, held - from), ease("OutCubic", window(t, tl.openAt, tl.openAt + 0.8))
end

-- Coffre soulevé d'un demi-mètre avant l'ouverture, reposé d'un coup quand le couvercle saute (studs).
function ChestStoryRules.ChestLift(tl: Timeline, t: number, reduced: boolean?): number
	if reduced == true then
		return 0
	end
	local from = tl.falseEndUntil + LIFT_FROM
	return ChestStoryRules.ChestLiftStuds
		* ease("InOutSine", window(t, from, from + LIFT_SECONDS))
		* (1 - ease("InQuad", window(t, tl.openAt, tl.openAt + 0.25)))
end

-- ===== Divin =====

-- Compteur qui s'arrête puis s'efface quand la grotte blanchit (1 = visible).
function ChestStoryRules.CounterAlpha(tl: Timeline, t: number): number
	if tl.falseEndUntil == INF or t < tl.falseEndUntil or t >= tl.riseEnd then
		return 1
	end
	return 1 - window(t, tl.falseEndUntil + 0.5, tl.falseEndUntil + 1.1)
end

-- Ombre d'une montagne qui passe sous les nuages : avancement 0..1, nil hors du passage.
function ChestStoryRules.Shadow(tl: Timeline, t: number): number?
	local from, to = tl.summitAt + SHADOW_FROM, tl.summitAt + SHADOW_TO
	if t < from or t > to then
		return nil
	end
	return (t - from) / (to - from)
end

-- Lever du jour au sommet : 0 (soleil caché) -> 1 quand les portes sortent.
function ChestStoryRules.Sunrise(tl: Timeline, t: number): number
	return ease("InOutSine", window(t, tl.summitAt + SHADOW_TO - 0.5, tl.doorsAt))
end

-- Porte `index` : sortie de la neige 0..1 (une par une), puis les portes non choisies s'enfoncent.
function ChestStoryRules.DoorRise(tl: Timeline, t: number, index: number, rise: number, sinks: boolean): number
	local from = tl.doorsAt + DOOR_GAP * (index - 1)
	local up = ease("OutCubic", window(t, from, from + rise))
	if sinks then
		up *= 1 - ease("InQuad", window(t, tl.doorPick, tl.doorPick + SINK_SECONDS))
	end
	return up
end

-- Toutes les portes sont sorties : le titre et l'aide du choix peuvent s'afficher.
function ChestStoryRules.DoorsReady(tl: Timeline, t: number, rise: number, count: number): boolean
	return t >= tl.doorsAt + DOOR_GAP * (count - 1) + rise
end

-- Aurore : avancement 0..1 de la porte (0) à l'horizon (1). Part de l'ouverture, donc du choix du joueur.
function ChestStoryRules.Aurora(tl: Timeline, t: number): number
	return window(t, tl.openAt, tl.openAt + AURORA_SECONDS)
end

-- Colonne d'aurore à la distance `far` (0 = au-dessus de la porte, 1 = horizon) : présence 0..1.
function ChestStoryRules.AuroraColumn(progress: number, far: number): number
	return ease("InOutSine", window(progress, far * 0.7, far * 0.7 + 0.3))
end

return ChestStoryRules
