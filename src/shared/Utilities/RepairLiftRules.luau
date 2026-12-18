--!strict
-- RepairLiftRules : règles pures de la réparation du téléski de la « nouvelle boucle du début » (Config/RepairLift) : quel décor montrer sur la ligne fixe, où passe cette ligne, geste en 3 appuis « clic, clic, CLAC », réglages des cadres, câble détendu, lampes. Pur. Propriétaire : lead-luau-developer.
--
-- API :
--   RepairLiftRules.Stage(input): "None" | "Rusty" | "Repaired"
--   RepairLiftRules.LineMeters(path?, bottom, top): (Vector2, Vector2)   -- même ligne que le vrai téléski
--   RepairLiftRules.Near(distance?, shown): boolean                       -- la bulle est-elle à portée ?
--   RepairLiftRules.NewGesture(), Press(gesture, now): (Gesture, number?) -- n° d'appui accepté, nil s'il est ignoré
--   RepairLiftRules.Pose(click, t): Pose                                  -- pose du geste `t` s après l'appui
--   RepairLiftRules.StrikeAt(click): number                               -- temps fort (son, vibration, envoi)
--   RepairLiftRules.Shake(t, pixels, fov): (number, number)               -- choc de caméra (radians)
--   RepairLiftRules.TuneAttribute(key), Default(key), Value(key, override)
--   RepairLiftRules.Sag(a, b, sag, segments): { Vector3 }, SagAt(a, b, sag, x)
--   RepairLiftRules.Tilt(index): (number, number)                         -- perche de travers (radians)
--   RepairLiftRules.LampTimes(count): { number }
--   RepairLiftRules.SpinUp(t): number                                     -- part de la vitesse, 0 à 1
--   RepairLiftRules.Fade(distance): number                                -- personnage trop près de la caméra

local Config = require(script.Parent.Parent.Config.RepairLift)
local Economy = require(script.Parent.Parent.Config.Economy)
local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)
local HandsOnTrack = require(script.Parent.HandsOnTrack)

local RepairLiftRules = {}

RepairLiftRules.RuinName = "HeritageRuin" -- décor abîmé (nom convenu avec la cinématique d'ouverture, qui le cache)
RepairLiftRules.RepairedName = "HeritageRepaired" -- réparé, en attendant que le vrai téléski soit accordé
RepairLiftRules.HoldAttribute = "RepairViewHold" -- MET_Debug « RepairView » : "Close" | "Back"

export type Stage = "None" | "Rusty" | "Repaired"
export type StageInput = {
	on: boolean, -- nouveau début ET boucle allumée pour ce joueur
	awakening: boolean, -- Réveil en cours
	pending: boolean, -- réparation en attente (même règle que l'attribut HeritageBoltPending)
	repaired: boolean, -- boulon serré (« Heritage » vu)
	lifts: number, -- remontées déjà posées dans sa station
}

-- « Rusty » : abîmé, tant que la réparation attend. « Repaired » : réparé mais pas encore accordé (le serveur attend la
-- 1re piste) : sans lui la ligne redeviendrait vide sous les yeux du joueur. Dès qu'un vrai téléski existe : rien.
function RepairLiftRules.Stage(input: StageInput): Stage
	if not input.on or not input.awakening or input.lifts > 0 then
		return "None"
	elseif input.pending then
		return "Rusty"
	end
	return if input.repaired then "Repaired" else "None"
end

-- Ligne (mètres) où le vrai téléski sera posé : celle de PadService pour la boucle du début. `path` : 1re piste posée
-- (mètres) ; nil = pas encore de piste, donc la verte A que le PC va poser (les formes gardent ses deux bouts).
function RepairLiftRules.LineMeters(path: { Vector2 }?, bottom: Vector2, top: Vector2): (Vector2, Vector2)
	return bottom,
		HandsOnTrack.LiftTop(
			path or HandsOnStart.GreenAPath,
			bottom,
			top,
			HandsOnStart.LiftTopShare,
			Economy.Lift.MinLength,
			Economy.Slope.StationReach - 1 -- 1 m de marge : les gares sont arrondies à la pose
		)
end

local function finite(x: unknown): boolean
	return typeof(x) == "number" and x == x and math.abs(x :: number) ~= math.huge
end

function RepairLiftRules.Near(distance: number?, shown: boolean): boolean
	if distance == nil or not finite(distance) then
		return false
	end
	return distance <= (if shown then Config.OfferLeaveStuds else Config.OfferStuds)
end

-- ===== Geste : 3 appuis =====

export type Gesture = { clicks: number, busyUntil: number }

function RepairLiftRules.NewGesture(): Gesture
	return { clicks = 0, busyUntil = -math.huge }
end

-- Appui à l'instant `now` : accepté (n° 1 à 3) ou ignoré (animation en cours, geste déjà fini). `delay` : l'animation
-- de cet appui ne part qu'après (la caméra arrive d'abord).
function RepairLiftRules.Press(gesture: Gesture, now: number, delay: number?): (Gesture, number?)
	if gesture.clicks >= Config.Clicks or now < gesture.busyUntil then
		return gesture, nil
	end
	local click = gesture.clicks + 1
	return { clicks = click, busyUntil = now + (delay or 0) + Config.ClickSeconds }, click
end

export type Pose = {
	turn: number, -- angle total du boulon (radians)
	grip: number, -- angle du gant autour de la clé (il revient se placer pour le tour suivant)
	pull: number, -- 0..1 : l'épaule recule
	lift: number, -- 0..1 : le gant se desserre et se soulève
	tremble: number, -- 0..1 : la clé tremble
}

-- Temps (s) du tour de chaque appui : [début, fin] ; avant : élan ; après : le gant se replace.
local TURN = { { 0.05, 0.34 }, { 0.14, 0.46 }, { 0.2, 0.27 } }
local WINDUP = { 0, math.rad(5), math.rad(11) } -- élan en arrière avant le tour
local PULL = { 0.25, 1, 0.75 }
local QUARTER = math.pi / 2

local function ratio(t: number, from: number, to: number): number
	return math.clamp((t - from) / math.max(to - from, 1e-6), 0, 1)
end

local function sineInOut(p: number): number
	return (1 - math.cos(math.pi * p)) / 2
end

function RepairLiftRules.StrikeAt(click: number): number
	local span = TURN[math.clamp(click, 1, #TURN)]
	return if click >= Config.Clicks then span[2] else span[1]
end

function RepairLiftRules.Pose(click: number, t: number): Pose
	if click <= 0 then
		return { turn = 0, grip = 0, pull = 0, lift = 0, tremble = 0 }
	end
	local index = math.min(click, #TURN)
	local from, to = TURN[index][1], TURN[index][2]
	local done = (index - 1) * QUARTER
	local windup = WINDUP[index] * sineInOut(ratio(t, 0, from))
	local p = ratio(t, from, to)
	-- 1 : facile (Cubic Out) ; 2 : ça résiste puis ça cède (démarrage lent) ; 3 : coup sec.
	local eased = if index == 1 then 1 - (1 - p) ^ 3 elseif index == 2 then p * p * (3 - 2 * p) else 1 - (1 - p) ^ 2
	local quarter = -windup * (1 - eased) + QUARTER * eased
	-- Le gant se desserre et revient en arrière ; après le CLAC il reste serré.
	local back = if index < Config.Clicks then sineInOut(ratio(t, to + 0.02, Config.ClickSeconds)) else 0
	local pull = PULL[index] * math.sin(math.pi * ratio(t, 0, Config.ClickSeconds))
	local tremble = if index == 2 then math.sin(math.pi * ratio(t, 0.06, to)) else 0
	return {
		turn = done + quarter,
		grip = quarter * (1 - back),
		pull = pull,
		lift = math.sin(math.pi * back),
		tremble = tremble,
	}
end

-- Choc de caméra du CLAC : `pixels` sur un écran de 1080 de haut, amorti ; (lacet, tangage) en radians.
function RepairLiftRules.Shake(t: number, pixels: number, fov: number): (number, number)
	if t < 0 or t >= Config.ShakeSeconds or pixels <= 0 then
		return 0, 0
	end
	local amplitude = math.rad(fov) * pixels / 1080 * (1 - t / Config.ShakeSeconds)
	return amplitude * 0.6 * math.sin(t * 95), -amplitude * math.cos(t * 80)
end

-- ===== Réglages des cadres (MET_Debug « RepairView ») =====

RepairLiftRules.TuneKeys = table.freeze({
	"CloseX",
	"CloseY",
	"CloseZ",
	"CloseLookX",
	"CloseLookY",
	"CloseLookZ",
	"CloseFov",
	"BackX",
	"BackY",
	"BackZ",
	"BackLookX",
	"BackLookY",
	"BackLookZ",
	"BackFov",
	"ToolScale",
})

function RepairLiftRules.TuneAttribute(key: string): string
	return "RepairTune_" .. key
end

function RepairLiftRules.Default(key: unknown): number?
	if typeof(key) ~= "string" or not table.find(RepairLiftRules.TuneKeys, key) then
		return nil
	end
	return (Config.View :: any)[key]
end

function RepairLiftRules.Value(key: string, override: unknown): number
	local default = RepairLiftRules.Default(key)
	if default == nil then
		return 0
	elseif not finite(override) then
		return default
	end
	local value = override :: number
	if key == "CloseFov" or key == "BackFov" then
		return math.clamp(value, 20, 110)
	elseif key == "ToolScale" then
		return math.clamp(value, 0.3, 3)
	end
	return math.clamp(value, -80, 80)
end

-- ===== Décor abîmé =====

-- Hauteur perdue par un câble détendu à la part `x` (0 à 1) de la portée.
function RepairLiftRules.SagAt(sag: number, x: number): number
	local p = math.clamp(x, 0, 1)
	return 4 * sag * p * (1 - p)
end

-- Points d'un câble détendu entre `a` et `b` (bouts compris), affaissé de `sag` studs au milieu.
function RepairLiftRules.Sag(a: Vector3, b: Vector3, sag: number, segments: number): { Vector3 }
	local n = math.max(1, math.floor(segments))
	local points = table.create(n + 1)
	for index = 0, n do
		local x = index / n
		points[index + 1] = a + (b - a) * x - Vector3.new(0, RepairLiftRules.SagAt(sag, x), 0)
	end
	return points
end

-- Perche `index` de travers : angle en travers de la ligne puis le long d'elle (radians). Toujours le même.
function RepairLiftRules.Tilt(index: number): (number, number)
	local ruin = Config.Ruin
	local roll = (index * 0.618034) % 1
	local size = math.rad(ruin.HangerTiltMin + (ruin.HangerTiltMax - ruin.HangerTiltMin) * roll)
	local side = if index % 2 == 0 then 1 else -1
	return side * size, (if index % 3 == 0 then -0.6 else 0.45) * size
end

-- ===== Recul =====

-- Instants (s depuis le début du recul) des `count` lampes : toutes allumées avant la fin du recul.
function RepairLiftRules.LampTimes(count: number): { number }
	local n = if finite(count) then math.clamp(math.floor(count), 0, 24) else 0
	local times = table.create(n)
	local first, last = Config.LampFirstDelay, Config.LampLast
	for index = 1, n do
		times[index] = if n == 1 then first else first + (last - first) * (index - 1) / (n - 1)
	end
	return times
end

function RepairLiftRules.SpinUp(t: number): number
	return sineInOut(math.clamp(t / Config.SpinUpSeconds, 0, 1))
end

-- Transparence locale du personnage selon sa distance à la caméra (studs) : jamais une tête en travers de l'image.
function RepairLiftRules.Fade(distance: number): number
	return 1 - ratio(distance, 3.5, 7)
end

return table.freeze(RepairLiftRules)
