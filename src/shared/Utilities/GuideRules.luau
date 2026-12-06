--!strict
-- GuideRules : règle PURE du guide de prise en main (étape suivante affichée en bas de l'écran tant que la station n'est pas ouverte, et refus à expliquer). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : l'état est fourni par HudController (statut de BuildController + attributs
-- répliqués). Testé par tests/unit/Guide.spec. docs/TechnicalArchitecture.md §8 sexies.
-- Carte d'objectif (docs/ui/HUD.md §3 point 1) : prix de ce qui reste à acheter pour l'objectif affiché
-- (ObjectivePrice) et minutes estimées au revenu actuel (MinutesToAfford). Affichage seulement : aucune décision.
--
-- Parcours (mode simple par défaut) : Ouvre la construction -> Choisis Piste -> Pose le départ (ou R1 : piste
-- conseillée) -> Pose l'arrivée (le tracé est calculé) -> Valide -> Choisis Téléski -> Pose le téléski conseillé
-- -> Station ouverte. Mode avancé : points un par un (piste) et gares une par une (téléski).

local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyRules = require(script.Parent.EconomyRules)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)

export type StepId =
	"Hidden"
	| "OpenBuild"
	| "SelectSlope"
	| "SlopeStart"
	| "SlopeFinish"
	| "SlopePoints"
	| "SlopeValidate"
	| "SelectLift"
	| "LiftSuggested"
	| "LiftBottom"
	| "LiftTop"
	| "Finish"
	| "Opened"

export type GuideInput = {
	loaded: boolean, -- profil chargé et vallée connue
	open: boolean, -- attribut StationOpen
	justOpened: boolean, -- la station vient de s'ouvrir pendant la session (message final temporaire)
	mode: "Explore" | "Build",
	category: "Building" | "Slope" | "Lift",
	advanced: boolean, -- mode avancé (points un par un, gares une par une)
	slopeCount: number,
	liftCount: number,
	tracePoints: number, -- piste : points posés (simple : 0 départ, 1 départ posé, >= 3 tracé calculé)
	traceReady: boolean, -- piste : le tracé posé peut être validé
	traceReason: string?, -- piste : refus du tracé posé
	liftSuggested: boolean, -- téléski : le téléski conseillé est proposé (mode simple)
	liftBottomPlaced: boolean, -- téléski (mode avancé) : gare du bas posée
	hasTarget: boolean,
	valid: boolean, -- validité de l'action Confirm
	reason: string?, -- refus de l'action Confirm
	pending: boolean,
}

export type GuideView = {
	step: StepId,
	refusal: string?, -- code de refus à expliquer à la place de l'étape (ActionError ou code local)
	refusalCategory: "Slope" | "Lift" | nil,
}

local GuideRules = {}

local SLOPE_STEPS: { [StepId]: boolean } = {
	SlopeStart = true,
	SlopeFinish = true,
	SlopePoints = true,
	SlopeValidate = true,
}
local LIFT_STEPS: { [StepId]: boolean } = { LiftSuggested = true, LiftBottom = true, LiftTop = true }
-- Refus que l'aperçu ne doit pas répéter (pas de cible, attente).
local SILENT: { [string]: boolean } = { NoTarget = true, TooFewPoints = true }

local function stepOf(input: GuideInput): StepId
	if not input.loaded then
		return "Hidden"
	end
	if input.open then
		return if input.justOpened then "Opened" else "Hidden"
	end
	if input.mode ~= "Build" then
		return "OpenBuild"
	end
	if input.slopeCount <= 0 then
		if input.category ~= "Slope" then
			return "SelectSlope"
		elseif input.tracePoints <= 0 then
			return "SlopeStart"
		elseif input.traceReady then
			return "SlopeValidate"
		end
		return if input.advanced then "SlopePoints" else "SlopeFinish"
	end
	if input.liftCount <= 0 then
		if input.category ~= "Lift" then
			return "SelectLift"
		elseif input.liftSuggested then
			return "LiftSuggested"
		end
		return if input.liftBottomPlaced then "LiftTop" else "LiftBottom"
	end
	return "Finish"
end

-- Étape à afficher et, éventuellement, refus à expliquer à sa place.
function GuideRules.View(input: GuideInput): GuideView
	local step = stepOf(input)
	local category: "Slope" | "Lift" | nil = if SLOPE_STEPS[step]
		then "Slope"
		elseif LIFT_STEPS[step] then "Lift"
		else nil
	if category == nil or input.pending or step == "SlopeValidate" then
		return { step = step, refusal = nil, refusalCategory = nil }
	end
	local reason = input.reason
	local aimMatters = input.hasTarget or step == "LiftSuggested"
	if aimMatters and not input.valid and reason ~= nil and not SILENT[reason] then
		return { step = step, refusal = reason, refusalCategory = category }
	end
	local traceReason = input.traceReason
	local traced = if input.advanced then input.tracePoints >= Economy.Slope.MinPoints else input.tracePoints >= 2
	if category == "Slope" and traced and traceReason ~= nil and not SILENT[traceReason] then
		return { step = step, refusal = traceReason, refusalCategory = category }
	end
	return { step = step, refusal = nil, refusalCategory = nil }
end

-- ===== Carte d'objectif =====

export type ObjectiveState = {
	slopeCount: number,
	liftCount: number,
}

-- Prix (centimes) de ce qui reste à acheter pour atteindre l'objectif ; nil si l'objectif ne s'achète pas
-- (réputation, chocolats, skieurs). Piste : la plus courte (prix « dès »). Lu dans Config/Economy uniquement.
function GuideRules.ObjectivePrice(objective: EconomyTypes.ObjectiveSpec, state: ObjectiveState): number?
	local condition = objective.condition
	local slope = if state.slopeCount > 0 then 0 else EconomyRules.SlopeCost(Economy.Slope.MinLength)
	local lift = if state.liftCount > 0 then 0 else Economy.Lift.Cost
	if condition == "SlopePlaced" then
		return slope
	elseif condition == "StationOpen" then
		return slope + lift
	elseif condition == "RentalPlaced" then
		return Economy.Rental.Cost
	elseif condition == "CafePlaced" then
		return Economy.Cafe.Cost
	elseif condition == "LiftLevel" then
		return lift + Economy.Lift.Level2Cost
	end
	return nil
end

-- Minutes (entier >= 1) pour gagner `missing` centimes au revenu `perMinute` (centimes par minute) ; nil si
-- rien ne manque, si le revenu est nul ou si une valeur n'est pas un nombre fini.
function GuideRules.MinutesToAfford(missing: number, perMinute: number): number?
	if missing ~= missing or perMinute ~= perMinute or missing <= 0 or perMinute <= 0 then
		return nil
	end
	if missing == math.huge or perMinute == math.huge then
		return nil
	end
	return math.max(1, math.ceil(missing / perMinute))
end

return table.freeze(GuideRules)
