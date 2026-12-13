--!strict
-- StationBuyAll.spec : « Tout acheter » de la station (DEC-172 §4, lot 4) : plan pur UpgradeRules.PlanStation (moins chère d'abord, au plus 200, jamais au-delà du solde, arrêt "Funds" / "Max" / "Done"), prix d'une ligne UpgradeRules.StationLinePrices (= achats un par un de CheckStep), Remote StationBuyAll (aucun argument, 1 toutes les 3 s), règle du Réveil (carnet). Propriétaire : lead-luau-developer.
-- Le serveur (UpgradeService.BuyAllStation) refait chaque achat par BuyStep et renvoie UNE réponse : vérifié en Play
-- (procédure du rapport), pas ici (aucun service dans une spec).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local MultRules = require(ReplicatedStorage.Shared.Utilities.MultRules)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local RefonteRequests = require(ReplicatedStorage.Shared.Utilities.RefonteRequests)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)

local Equal, True = TestKit.Equal, TestKit.True

local NAN = 0 / 0
local BIG = 2 ^ 52

local CONFIG: any = {
	Upgrades = {
		Test = {
			family = "None",
			levels = {},
			lines = {
				{ id = "A", effect = "Arrivals", steps = { 100, 200, 300, 400, 500 } },
				{ id = "Gated", effect = "Arrivals", steps = { 10, 10, 10, 10 }, playerLevels = { 1, 1, 5, 5 } },
				{ id = "Long", effect = "Arrivals", steps = table.create(300, 10) },
			},
		},
	},
}

local function context(line: string, current: number?): UpgradeRules.StepContext
	return { kind = "Test", line = line, current = current or 0, level = 1, stars = 0, discount = 0, playerLevel = 1 }
end

local function sum(picks: { UpgradeRules.StationPick }): number
	local total = 0
	for _, pick in picks do
		total += pick.price
	end
	return total
end

return function(test: TestKit.TestFn)
	test("moins chère d'abord, chaque ligne dans son ordre, égalité : plus petit objet puis nom de ligne", function()
		local lines: { UpgradeRules.StationLine } = {
			{ id = 7, line = "B", prices = { 50, 60, 500 } },
			{ id = 3, line = "Z", prices = { 50, 55 } },
			{ id = 3, line = "A", prices = { 50 } },
			{ id = 9, line = "C", prices = { 400, 10 } }, -- la 2e (10) n'arrive qu'après la 1re (400)
		}
		local picks, total, stop, refused = UpgradeRules.PlanStation(lines, BIG)
		local order: { string } = {}
		for _, pick in picks do
			table.insert(order, `{pick.id}/{pick.line}:{pick.price}`)
		end
		Equal(table.concat(order, " "), "3/A:50 3/Z:50 7/B:50 3/Z:55 7/B:60 9/C:400 9/C:10 7/B:500", "ordre du plan")
		Equal(total, 1175)
		Equal(stop, "Done", "tout ce qui était ouvert est acheté")
		Equal(refused, nil)
	end)

	test('jamais au-delà du solde : arrêt "Funds" sur la moins chère, avec son prix', function()
		local lines: { UpgradeRules.StationLine } = {
			{ id = 1, line = "A", prices = { 100, 200, 300 } },
			{ id = 2, line = "A", prices = { 150, 250 } },
		}
		local picks, total, stop, refused = UpgradeRules.PlanStation(lines, 460)
		Equal(#picks, 3, "100 + 150 + 200 = 450")
		Equal(total, 450)
		Equal(stop, "Funds")
		Equal(refused, 250, "moins chère restante")
		picks, total, stop, refused = UpgradeRules.PlanStation(lines, 99)
		Equal(#picks, 0)
		Equal(total, 0)
		Equal(stop, "Funds")
		Equal(refused, 100)
		-- Solde abîmé : rien.
		for _, bad in { NAN, -5 } do
			picks, total, stop = UpgradeRules.PlanStation(lines, bad)
			Equal(#picks, 0, "solde abîmé")
			Equal(stop, "Funds")
		end
		-- Hasard à graine fixe : le total ne dépasse jamais le solde, et il égale la somme des achats.
		local rng = Random.new(172)
		for _ = 1, 200 do
			local generated: { UpgradeRules.StationLine } = {}
			for id = 1, rng:NextInteger(0, 12) do
				local prices: { number } = {}
				for _ = 1, rng:NextInteger(0, 40) do
					table.insert(prices, rng:NextInteger(0, 5_000) * 10)
				end
				table.insert(generated, { id = id, line = "L", prices = prices })
			end
			local cents = rng:NextInteger(0, 400_000)
			local plan, spent = UpgradeRules.PlanStation(generated, cents)
			True(spent <= cents, "total <= solde")
			Equal(spent, sum(plan), "total = somme du plan")
			True(#plan <= UpgradeRules.StationBuyMax, "<= 200")
		end
	end)

	test("au plus 200 achats par pression, borne non contournable", function()
		Equal(UpgradeRules.StationBuyMax, 200)
		local lines: { UpgradeRules.StationLine } = {
			{ id = 1, line = "A", prices = table.create(150, 10) },
			{ id = 2, line = "A", prices = table.create(150, 10) },
		}
		local picks, total, stop = UpgradeRules.PlanStation(lines, BIG)
		Equal(#picks, 200)
		Equal(total, 2_000)
		Equal(stop, "Max")
		for _, asked in { 1_000_000, math.huge, NAN } do
			picks = UpgradeRules.PlanStation(lines, BIG, asked)
			Equal(#picks, 200, `demande {asked}`)
		end
		picks, _, stop = UpgradeRules.PlanStation(lines, BIG, 3)
		Equal(#picks, 3)
		Equal(stop, "Max")
		picks, _, stop = UpgradeRules.PlanStation(lines, BIG, -4)
		Equal(#picks, 0)
		Equal(stop, "Max")
	end)

	test("prix abîmé : la ligne s'arrête là, les autres continuent", function()
		local lines: { UpgradeRules.StationLine } = {
			{ id = 1, line = "A", prices = { 10, NAN, 10 } },
			{ id = 2, line = "A", prices = { 20, -1 } },
			{ id = 3, line = "A", prices = { 15.5 } },
			{ id = 4, line = "A", prices = { math.huge } },
			{ id = 5, line = "A", prices = {} },
			{ id = 6, line = "A", prices = { 30 } },
		}
		local picks, total, stop = UpgradeRules.PlanStation(lines, BIG)
		Equal(#picks, 3, "10, 20, 30")
		Equal(total, 60)
		Equal(stop, "Done")
		local empty, nothing, why = UpgradeRules.PlanStation({}, BIG)
		Equal(#empty, 0)
		Equal(nothing, 0)
		Equal(why, "Done", "rien à acheter")
	end)

	test(
		"prix d'une ligne = achats un par un (CheckStep), + la 1re qui ne tient plus, portes et fin de ligne",
		function()
			local prices = UpgradeRules.StationLinePrices(context("A"), BIG, CONFIG)
			Equal(table.concat(prices, ","), "100,200,300,400,500", "ligne pleine : Cap")
			prices = UpgradeRules.StationLinePrices(context("A"), 350, CONFIG)
			Equal(table.concat(prices, ","), "100,200,300", "100 + 200 tiennent, 300 est la 1re qui ne tient plus")
			prices = UpgradeRules.StationLinePrices(context("A", 3), BIG, CONFIG)
			Equal(table.concat(prices, ","), "400,500", "à partir de la pastille suivante")
			prices = UpgradeRules.StationLinePrices(context("Gated"), BIG, CONFIG)
			Equal(#prices, 2, "porte du niveau 5 : tranche ouverte seulement")
			MultPrices.WithEnabled(false, function()
				prices = UpgradeRules.StationLinePrices(context("Long"), BIG, CONFIG)
				Equal(#prices, UpgradeRules.StationBuyMax, "drapeau éteint : au plus 200 lus")
			end)
			MultPrices.WithEnabled(true, function()
				prices = UpgradeRules.StationLinePrices(context("Long"), BIG, CONFIG)
				Equal(#prices, UpgradeRules.MaxStepsPerLine, "drapeau allumé : la sauvegarde garde 64 pastilles")
			end)
			prices = UpgradeRules.StationLinePrices(context("Inconnue"), BIG, CONFIG)
			Equal(#prices, 0)
			prices = UpgradeRules.StationLinePrices(context("A"), NAN, CONFIG)
			Equal(table.concat(prices, ","), "100", "solde abîmé = 0 : seulement le prix refusé")
			-- Même argent que l'achat ligne par ligne (PlanBuyAll) : aucune remise de lot.
			for _, cents in { 0, 99, 100, 350, 1_499, 1_500, BIG } do
				local levels, total = UpgradeRules.PlanBuyAll(context("A"), cents, nil, CONFIG)
				local lines =
					{ { id = 1, line = "A", prices = UpgradeRules.StationLinePrices(context("A"), cents, CONFIG) } }
				local picks, spent = UpgradeRules.PlanStation(lines, cents)
				Equal(#picks, levels, `pastilles à {cents}`)
				Equal(spent, total, `total à {cents}`)
			end
		end
	)

	test("Remote StationBuyAll : aucun argument, 1 jeton, 1 toutes les 3 s", function()
		local spec = Network.Remotes.StationBuyAll
		assert(spec, "StationBuyAll absente du catalogue")
		Equal(spec.kind, "RemoteEvent")
		Equal(spec.direction, "ToServer")
		local rate = spec.rateLimit :: any
		Equal(rate.capacity, 1)
		True(math.abs(rate.refillPerSecond - 1 / 3) < 1e-9, "1 toutes les 3 s")
		local validate = RefonteRequests.Validators.StationBuyAll
		True(validate(), "aucun argument : accepté")
		Equal(validate(nil), false, "un argument (même nil) : refusé")
		Equal(validate(200), false, "jamais un nombre de pastilles")
		Equal(validate(12, "Poles"), false, "jamais un objet ni une ligne")
	end)

	test("Réveil : refusé tant que le carnet n'est pas acheté (règle du serveur, MultRules.OwnsKey)", function()
		Equal(MultRules.OwnsKey({ onboarding = { phase = "Awakening" } }, "CARNET"), false, "Réveil")
		Equal(MultRules.OwnsKey({}, "CARNET"), false, "profil sans onboarding")
		Equal(MultRules.OwnsKey({ onboarding = { phase = "FreeBuild" } }, "CARNET"), true, "après le carnet")
	end)
end
