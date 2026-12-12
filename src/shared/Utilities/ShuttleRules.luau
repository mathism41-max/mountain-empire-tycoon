--!strict
-- ShuttleRules : règles PURES de la navette du nouveau début (lot 1, planche 224) : niveau visible de l'arche, taille du véhicule, voie à crémaillère, horaire d'un passage, nombre de skieurs montrés. Propriétaire : lead-luau-developer.
--
-- AFFICHAGE SEULEMENT (Controllers/ShuttleStopController) : le débit de clients ne change pas (accumulateur des
-- arrivées de VisitorService, inchangé) ; aucune Remote, rien de sauvegardé. Testé par tests/unit/NewStart.spec et
-- tests/unit/ShuttleR15.spec (passagers R15).
-- Unités : mètres du repère local de la vallée, secondes.

local NewStartTypes = require(script.Parent.Parent.Types.NewStart)
local R15Rules = require(script.Parent.R15Rules)

type ShuttleDisplay = NewStartTypes.ShuttleDisplay
type ShuttleStep = NewStartTypes.ShuttleStep

export type Phase = "Away" | "Arriving" | "Stopped" | "Leaving"

local ShuttleRules = {}

-- Pastilles achetées de l'arche d'après l'attribut Steps du panneau d'accueil (UpgradeRules.StepsAttribute :
-- « Ads=3,Partners=1,Transport=2 ») ; niveau visible = min(10, total) (plan précis §5.1).
function ShuttleRules.ArchLevel(steps: unknown, maxLevel: number): number
	if typeof(steps) ~= "string" then
		return 0
	end
	local total = 0
	for _, part in string.split(steps, ",") do
		local count = tonumber(string.match(part, "=(%d+)$"))
		if count then
			total += count
		end
	end
	return math.clamp(total, 0, maxLevel)
end

-- Taille de la navette au niveau `level` : la dernière étape dont fromLevel <= level (la 1re sinon).
function ShuttleRules.StepFor(display: ShuttleDisplay, level: number): ShuttleStep
	local chosen = display.steps[1]
	for _, step in display.steps do
		if level >= step.fromLevel then
			chosen = step
		end
	end
	return chosen
end

-- Voie à crémaillère visible (Studio Director, 2026-12-11 : seulement avec le petit train) : dès trackFromLevel ET si
-- le palier du moment est un train. Créateur (2026-12-12) : plus de train devant l'arche, aucun palier RackTrain, donc
-- jamais de rails (des rails sous un car ne voudraient rien dire).
function ShuttleRules.TrackVisible(display: ShuttleDisplay, level: number): boolean
	return level >= display.trackFromLevel and ShuttleRules.StepFor(display, level).size == "RackTrain"
end

-- Durée d'un trajet (arrivée ou départ), en secondes.
function ShuttleRules.DriveSeconds(display: ShuttleDisplay): number
	return display.approachMeters / math.max(display.speedMetersPerSecond, 0.1)
end

-- Phase et abscisse (m, le long de la voie) `t` secondes après le début d'un passage : le véhicule arrive par -X,
-- s'arrête en `stopX`, repart vers +X ; ensuite "Away" (rien n'est montré) jusqu'au passage suivant.
function ShuttleRules.Pose(display: ShuttleDisplay, stopX: number, t: number): (Phase, number)
	local drive = ShuttleRules.DriveSeconds(display)
	if t < 0 then
		return "Away", stopX - display.approachMeters
	elseif t < drive then
		local k = t / drive
		local eased = 1 - (1 - k) * (1 - k) -- freine à l'approche
		return "Arriving", stopX - display.approachMeters * (1 - eased)
	elseif t < drive + display.stopSeconds then
		return "Stopped", stopX
	elseif t < 2 * drive + display.stopSeconds then
		local k = (t - drive - display.stopSeconds) / drive
		return "Leaving", stopX + display.approachMeters * k * k -- démarre doucement
	end
	return "Away", stopX + display.approachMeters
end

-- Skieurs montrés qui descendent : les arrivées attendues pendant un intervalle (skieurs/min publiés par le serveur),
-- au plus `seats`, au moins 1 dès que des skieurs arrivent. 0 : aucun passage (station sans arrivées).
function ShuttleRules.SkiersShown(display: ShuttleDisplay, step: ShuttleStep, perMinute: unknown): number
	if typeof(perMinute) ~= "number" or perMinute ~= perMinute or perMinute <= 0 then
		return 0
	end
	local expected = math.floor(perMinute * display.intervalSeconds / 60 + 0.5)
	return math.clamp(expected, 1, step.seats)
end

-- ===== Passagers en vrais personnages R15 (test PS5 du 2026-12-12 midi, DEC-165 ; DEC-115) =====

local function finite(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

-- Identifiants des visiteurs : 1..MAX_VISITOR_ID puis 1 (Utilities/VisitorRules, MAX_VISITOR_ID, 2 octets).
ShuttleRules.MaxVisitorId = 65535

-- Apparences (gabarits R15 de la foule, 1..r15Count) des `count` passagers : le k-ième prend celle du visiteur qui
-- arrivera k-ième après `newestId` (identifiants consécutifs ; R15Rules.AppearanceOf, la règle de VisitorController) :
-- le passager qui descend a la tête du visiteur dessiné ensuite à la descente. `newestId` 0 : aucun visiteur connu.
-- Liste vide si aucun gabarit (repli de l'appelant).
function ShuttleRules.PassengerLooks(newestId: number, count: number, r15Count: number): { number }
	local looks: { number } = {}
	if not finite(count) or not finite(r15Count) or r15Count < 1 or count < 1 then
		return looks
	end
	local base = if finite(newestId) then math.max(0, math.floor(newestId)) % ShuttleRules.MaxVisitorId else 0
	for k = 1, math.floor(count) do
		local id = (base + k - 1) % ShuttleRules.MaxVisitorId + 1
		table.insert(looks, R15Rules.AppearanceOf(id, r15Count))
	end
	return looks
end

-- Écart (s) entre deux passagers : passengerStaggerSeconds au plus, resserré pour que le dernier ait fini (marche et
-- fondu) avant le départ du véhicule.
function ShuttleRules.PassengerStagger(display: ShuttleDisplay, count: number): number
	if not finite(count) or count <= 1 then
		return 0
	end
	local room = display.stopSeconds - display.passengerWalkSeconds - display.passengerFadeSeconds
	return math.clamp(room / (math.floor(count) - 1), 0, display.passengerStaggerSeconds)
end

-- Pas du passager `index` (1..count), `since` secondes après l'arrêt du véhicule : (avancement 0..1 de la porte à la
-- descente, nil s'il est encore dans le véhicule ; transparence 0..1 : fondu à la porte puis à la descente, où les
-- visiteurs prennent le relais ; fini).
function ShuttleRules.PassengerStep(
	display: ShuttleDisplay,
	index: number,
	count: number,
	since: number
): (number?, number, boolean)
	local walk = math.max(display.passengerWalkSeconds, 0.1)
	local fade = math.max(display.passengerFadeSeconds, 0)
	local own = since - (index - 1) * ShuttleRules.PassengerStagger(display, count)
	if not finite(own) or own < 0 then
		return nil, 1, false
	end
	if own >= walk + fade then
		return 1, 1, true
	end
	local alpha = 0
	if fade > 0 and own < fade then
		alpha = 1 - own / fade
	elseif fade > 0 and own > walk then
		alpha = (own - walk) / fade
	end
	return math.clamp(own / walk, 0, 1), math.clamp(alpha, 0, 1), false
end

return table.freeze(ShuttleRules)
