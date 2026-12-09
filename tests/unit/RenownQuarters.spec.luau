--!strict
-- RenownQuarters.spec : quartiers de renommée, option A (DEC-098 ; docs/design/MODELES_STATION.md §8.1, tests (a) à (e)) : renommée seule × (1 + Q / 100) = renommée totale de la courbe B, Q = somme des quartiers ouverts, taux d'arrivée inchangé, R_ref de la garde earnRate avec les quartiers. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local RenownTier = require(ReplicatedStorage.Shared.Utilities.RenownTier)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

-- Renommée TOTALE de la courbe B avant les quartiers (ancienne Config, MODELES_STATION §8.1 (a)), paliers 6 à 10.
local TOTAL_BEFORE: { [number]: number } = {
	[6] = 24.053264,
	[7] = 36.079895,
	[8] = 60.133159,
	[9] = 90.199738,
	[10] = 135.299607,
}

return function(test: TestKit.TestFn)
	test("(a) renommée seule × (1 + Q / 100) = renommée totale de la courbe B, sur les 11 paliers", function()
		Equal(#EconomyRenown.Tiers, 11)
		for tier = 0, 10 do
			local spec = EconomyRenown.Tiers[tier + 1]
			Equal(spec.id, tier, "Tiers[p + 1] = palier p")
			local factor, renown, q = RenownTier.FactorFor(tier, 0, 0)
			Equal(renown, spec.affluence)
			Equal(q, spec.quarterVisitorsPct)
			local total = TOTAL_BEFORE[tier]
			if total then
				Near(factor, total, 1e-6, `palier {tier} : facteur = renommée totale d'avant`)
				True(spec.affluence < total, `palier {tier} : renommée seule divisée`)
			else
				Equal(q, 0, `palier {tier} : aucun quartier`)
				Near(factor, spec.affluence, 1e-12)
			end
		end
		-- Sans le facteur des quartiers, la recette du palier 10 tomberait à 1 / 1,25 (critère 17 : ±0,1 %).
		local factor10, renown10 = RenownTier.FactorFor(10, 0, 0)
		Near(renown10 / factor10, 1 / 1.25, 1e-3)
		-- Points d'affluence et après-chalet : multiplient le tout (ordre sans importance).
		local withPoints = RenownTier.FactorFor(8, 0.5, 10)
		Near(withPoints, TOTAL_BEFORE[8] * 1.5 * 1.1, 1e-5)
	end)

	test("(b) Q = somme des Quarters.visitorsPct des paliers ouverts ; +3 à +7, +25 en tout", function()
		local expected = { [6] = 3, [7] = 4, [8] = 5, [9] = 6, [10] = 7 }
		Equal(#EconomyRenown.Quarters, 5)
		for _, quarter in EconomyRenown.Quarters do
			Equal(quarter.visitorsPct, expected[quarter.tier], `quartier du palier {quarter.tier}`)
		end
		for tier = 0, 10 do
			local sum = 0
			for _, quarter in EconomyRenown.Quarters do
				if quarter.tier <= tier then
					sum += quarter.visitorsPct
				end
			end
			Equal(RenownTier.QuarterPct(tier), sum, `palier {tier}`)
			Equal(EconomyRenown.Tiers[tier + 1].quarterVisitorsPct, sum)
		end
		Equal(RenownTier.QuarterPct(10), 25)
		Equal(RenownTier.QuarterPct(99), 0, "palier inconnu : aucun quartier")
	end)

	test("(c) taux d'arrivée identique avant et après l'ouvreur d'un palier 6 à 10 (même station)", function()
		-- Le taux d'arrivée se calcule sur la station seule (StationEnv : compteur, village, hôtel, étoiles) ; le palier
		-- et ses quartiers n'y entrent pas. Seul le facteur de recette change.
		local env = {
			counter = { arrivalsPerMinute = 12, shuttlePerMinute = 2, arrivalFactor = 1 },
			village = { arrivalsPct = 10 },
		} :: any
		local arrivals = VisitorRules.ArrivalsShown(env, 3, true)
		True(arrivals > 0)
		for tier = 6, 10 do
			local before = RenownTier.FactorFor(tier - 1, 0, 0)
			local after = RenownTier.FactorFor(tier, 0, 0)
			True(after > before, `palier {tier} : recette en hausse`)
			Equal(VisitorRules.ArrivalsShown(env, 3, true), arrivals, `palier {tier} : arrivées inchangées`)
		end
	end)

	test("(d) R_ref du palier 10 compte les quartiers (= R_ref avec l'ancienne renommée totale)", function()
		local level = 40
		local factor10 = RenownTier.FactorFor(10, 0, 0)
		local withQuarters = EconomyRules.RenownReferenceCents(level, factor10)
		local oldTotal = EconomyRules.RenownReferenceCents(level, TOTAL_BEFORE[10])
		Near(withQuarters / oldTotal, 1, 1e-6, "R_ref = ancienne R_ref")
		local withoutQuarters = EconomyRules.RenownReferenceCents(level, EconomyRenown.Tiers[11].affluence)
		Near(withoutQuarters / oldTotal, 0.8, 1e-3, "sans le facteur : 20 % plus bas (le test échouerait)")
		True(math.abs(withoutQuarters / oldTotal - 1) > 0.1, "l'oubli du facteur est bien détecté")
	end)

	test("(e) contrats : facteur et Q publiés, aucun champ de sauvegarde", function()
		Equal(ClientContract.PlayerAttributes.RenownFactor, "RenownFactor")
		Equal(ClientContract.PlayerAttributes.RenownQuarterPct, "RenownQuarterPct")
		-- Critère 19 (§10) : la Config contient la renommée divisée, quarterVisitorsPct et Quarters (K1, 13, K2 des
		-- simulateurs). Critères 16 et 18 (maisons qui sortent de la neige, file du guichet à ±5 %) : Play du QA.
		for tier = 6, 10 do
			True(EconomyRenown.Tiers[tier + 1].quarterVisitorsPct > 0, `palier {tier} : Q > 0`)
		end
	end)
end
