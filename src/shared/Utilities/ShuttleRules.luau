--!strict
-- ShuttleRules : règles PURES de la navette du nouveau début (lot 1, planche 224) : niveau visible de l'arche, taille du véhicule, voie à crémaillère, horaire d'un passage, nombre de skieurs montrés. Propriétaire : lead-luau-developer.
--
-- AFFICHAGE SEULEMENT (Controllers/ShuttleStopController) : le débit de clients ne change pas (accumulateur des
-- arrivées de VisitorService, inchangé) ; aucune Remote, rien de sauvegardé. Testé par tests/unit/NewStart.spec.
-- Unités : mètres du repère local de la vallée, secondes.

local NewStartTypes = require(script.Parent.Parent.Types.NewStart)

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

-- Voie à crémaillère visible (Studio Director, 2026-12-11 : seulement avec le petit train, niveau 9).
function ShuttleRules.TrackVisible(display: ShuttleDisplay, level: number): boolean
	return level >= display.trackFromLevel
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

return table.freeze(ShuttleRules)
