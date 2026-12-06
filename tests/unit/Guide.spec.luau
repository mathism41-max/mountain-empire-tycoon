--!strict
-- Guide.spec : tests du guide de prise en main (GuideRules : étape suivante et refus à expliquer, §8 sexies ; carte d'objectif : prix restant et minutes estimées). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local GuideRules = require(ReplicatedStorage.Shared.Utilities.GuideRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Nil = TestKit.Equal, TestKit.Nil

-- Joueur neuf en exploration, station fermée ; `overrides` remplace des champs.
local function input(overrides: { [string]: any }?): GuideRules.GuideInput
	local value: { [string]: any } = {
		loaded = true,
		open = false,
		justOpened = false,
		mode = "Explore",
		category = "Slope",
		advanced = false,
		slopeCount = 0,
		liftCount = 0,
		tracePoints = 0,
		traceReady = false,
		traceReason = nil,
		liftSuggested = false,
		liftBottomPlaced = false,
		hasTarget = true,
		valid = true,
		reason = nil,
		pending = false,
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

local function stepOf(overrides: { [string]: any }?): string
	return GuideRules.View(input(overrides)).step
end

return function(test: TestKit.TestFn)
	test(
		"parcours simple : construction, piste (départ, arrivée, valider), téléski conseillé, ouverture",
		function()
			Equal(stepOf(), "OpenBuild")
			Equal(stepOf({ mode = "Build", category = "Rental" }), "SelectSlope")
			Equal(stepOf({ mode = "Build" }), "SlopeStart")
			Equal(stepOf({ mode = "Build", tracePoints = 1 }), "SlopeFinish")
			Equal(stepOf({ mode = "Build", tracePoints = 5, traceReady = true }), "SlopeValidate")
			Equal(stepOf({ mode = "Build", slopeCount = 1 }), "SelectLift")
			Equal(stepOf({ mode = "Build", slopeCount = 1, category = "Lift", liftSuggested = true }), "LiftSuggested")
			Equal(stepOf({ open = true, justOpened = true, slopeCount = 1, liftCount = 1 }), "Opened")
			Equal(stepOf({ open = true, slopeCount = 1, liftCount = 1 }), "Hidden", "message final retiré")
		end
	)

	test("mode avancé : points un par un, gares une par une", function()
		Equal(stepOf({ mode = "Build", advanced = true, tracePoints = 2 }), "SlopePoints")
		Equal(stepOf({ mode = "Build", advanced = true, tracePoints = 3, traceReady = true }), "SlopeValidate")
		local lift: { [string]: any } = { mode = "Build", advanced = true, slopeCount = 1, category = "Lift" }
		Equal(stepOf(lift), "LiftBottom")
		lift.liftBottomPlaced = true
		Equal(stepOf(lift), "LiftTop")
	end)

	test("caché tant que le profil n'est pas chargé ; station ouverte au chargement : rien", function()
		Equal(stepOf({ loaded = false }), "Hidden")
		Equal(stepOf({ open = true, slopeCount = 1, liftCount = 1 }), "Hidden")
		Equal(stepOf({ mode = "Build", slopeCount = 1, liftCount = 1 }), "Finish", "les deux posés mais pas reliés")
	end)

	test(
		"refus expliqué : visée invalide, tracé posé refusé, silences (pas de cible, attente, validation)",
		function()
			local aimed = GuideRules.View(input({ mode = "Build", tracePoints = 1, valid = false, reason = "TooFar" }))
			Equal(aimed.refusal, "TooFar")
			Equal(aimed.refusalCategory, "Slope")
			local traced =
				GuideRules.View(input({ mode = "Build", advanced = true, tracePoints = 3, traceReason = "TooShort" }))
			Equal(traced.step, "SlopePoints")
			Equal(traced.refusal, "TooShort")
			Nil(GuideRules.View(input({ mode = "Build", valid = false, reason = "NoTarget" })).refusal, "pas de cible")
			Nil(
				GuideRules.View(input({ mode = "Build", valid = false, reason = "OutOfZone", pending = true })).refusal,
				"attente"
			)
			Nil(
				GuideRules.View(input({ mode = "Build", valid = false, reason = "OutOfZone", hasTarget = false })).refusal
			)
			local lift = GuideRules.View(input({
				mode = "Build",
				slopeCount = 1,
				category = "Lift",
				liftSuggested = true,
				hasTarget = false,
				valid = false,
				reason = "Funds",
			}))
			Equal(lift.step, "LiftSuggested")
			Equal(lift.refusal, "Funds", "téléski conseillé : refus même sans visée")
			Equal(lift.refusalCategory, "Lift")
			Nil(GuideRules.View(input({ valid = false, reason = "OutOfZone" })).refusal, "exploration : pas de refus")
		end
	)

	test("carte d'objectif : prix restant lu dans la Config, minutes estimées", function()
		local function price(id: string, slopeCount: number, liftCount: number): number?
			local objective = EconomyRules.GetObjective(id)
			assert(objective, id)
			return GuideRules.ObjectivePrice(objective, { slopeCount = slopeCount, liftCount = liftCount })
		end
		local shortest = EconomyRules.SlopeCost(Economy.Slope.MinLength)
		Equal(price("TraceSlope", 0, 0), shortest, "piste la plus courte")
		Equal(price("TraceSlope", 1, 0), 0)
		Equal(price("OpenStation", 0, 0), shortest + Economy.Lift.Cost)
		Equal(price("OpenStation", 1, 0), Economy.Lift.Cost)
		Equal(price("BuildRental", 1, 1), Economy.Rental.Cost)
		Equal(price("BuildCafe", 1, 1), Economy.Cafe.Cost)
		Equal(price("UpgradeLift", 1, 1), Economy.Lift.Level2Cost)
		Nil(price("Star1", 1, 1), "réputation : rien à acheter")
		Nil(price("Serve50Chocolates", 1, 1))
		Equal(GuideRules.MinutesToAfford(2_160, 3_700), 1, "21,60 € à 37 €/min : ~1 min")
		Equal(GuideRules.MinutesToAfford(10_000, 3_700), 3, "arrondi au-dessus")
		Nil(GuideRules.MinutesToAfford(2_160, 0), "aucun revenu : pas d'estimation")
		Nil(GuideRules.MinutesToAfford(0, 3_700), "rien ne manque")
		Nil(GuideRules.MinutesToAfford(0 / 0, 3_700), "NaN")
		Nil(GuideRules.MinutesToAfford(2_160, math.huge), "infini")
	end)
end
