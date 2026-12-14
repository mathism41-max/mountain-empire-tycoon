--!strict
-- BuyAll.spec : bouton « Tout acheter » d'une ligne d'amélioration (DEC-144 point 4, NOUVEAU_DEBUT_ECONOMIE §11.5) : plan pur UpgradeRules.PlanBuyAll (vrais prix un par un, arrêt au solde, à la fin de la tranche ouverte, à la ligne pleine ou après 100), Remote StepBuyAll (schéma, débit). Propriétaire : lead-luau-developer.
-- Le serveur (UpgradeService.BuyAll) répète BuyStep, le chemin de l'achat à l'unité : vérifié en Play (procédure du
-- rapport), pas ici (aucun service dans une spec).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local RefonteRequests = require(ReplicatedStorage.Shared.Utilities.RefonteRequests)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)

local Equal, True = TestKit.Equal, TestKit.True

local BIG = 2 ^ 52

local CONFIG: any = {
	Upgrades = {
		Test = {
			family = "None",
			levels = {},
			lines = {
				{ id = "A", effect = "Arrivals", steps = { 100, 200, 300, 400, 500 } },
				-- Porte de niveau du joueur sur les pastilles 3 et 4 : la tranche ouverte s'arrête à 2.
				{ id = "Gated", effect = "Arrivals", steps = { 10, 10, 10, 10 }, playerLevels = { 1, 1, 5, 5 } },
				{ id = "Star", effect = "Arrivals", steps = { 10 }, stars = 2 },
				{ id = "Long", effect = "Arrivals", steps = table.create(150, 10) },
			},
		},
	},
}

local function context(line: string, current: number?, discount: number?): UpgradeRules.StepContext
	return {
		kind = "Test",
		line = line,
		current = current or 0,
		level = 1,
		stars = 0,
		discount = discount or 0,
		playerLevel = 1,
	}
end

-- Somme des achats UN PAR UN (CheckStep) : la référence de « sans remise de lot ».
local function oneByOne(ctx: UpgradeRules.StepContext, cents: number, config: any?): (number, number)
	local step = table.clone(ctx)
	local levels, total = 0, 0
	while levels < UpgradeRules.BuyAllMax do
		local ok, _, price, nextSteps = UpgradeRules.CheckStep(step, config)
		if not ok or price == nil or nextSteps == nil or cents - total < price then
			break
		end
		total += price
		levels += 1
		step.current = nextSteps
	end
	return levels, total
end

return function(test: TestKit.TestFn)
	test(
		"vrais prix un par un tant que le solde couvre la suivante ; arrêt « Funds » avec le prix refusé",
		function()
			local levels, total, stop, refused = UpgradeRules.PlanBuyAll(context("A"), 650, nil, CONFIG)
			Equal(levels, 3, "100 + 200 + 300")
			Equal(total, 600)
			Equal(stop, "Funds")
			Equal(refused, 400)
			levels, total, stop = UpgradeRules.PlanBuyAll(context("A", 2), 299, nil, CONFIG)
			Equal(levels, 0, "pas assez pour la suivante : rien")
			Equal(total, 0)
			Equal(stop, "Funds")
			levels, total = UpgradeRules.PlanBuyAll(context("A", 1), 500, nil, CONFIG)
			Equal(levels, 2, "reprend à la pastille suivante : 200 + 300")
			Equal(total, 500, "solde exactement égal : acheté")
		end
	)

	test("ligne pleine (« Cap »), fin de la tranche ouverte (« Locked ») : jamais au-delà", function()
		local levels, total, stop = UpgradeRules.PlanBuyAll(context("A"), BIG, nil, CONFIG)
		Equal(levels, 5)
		Equal(total, 1500)
		Equal(stop, "Cap")
		levels, total, stop = UpgradeRules.PlanBuyAll(context("Gated"), BIG, nil, CONFIG)
		Equal(levels, 2, "pastilles 3 et 4 derrière la porte du niveau 5")
		Equal(total, 20)
		Equal(stop, "Locked")
		levels, _, stop = UpgradeRules.PlanBuyAll(context("Star"), BIG, nil, CONFIG)
		Equal(levels, 0, "ligne à étoiles fermée")
		Equal(stop, "Locked")
		levels, _, stop = UpgradeRules.PlanBuyAll(context("Inconnue"), BIG, nil, CONFIG)
		Equal(levels, 0)
		Equal(stop, "Invalid")
	end)

	test("borne de sûreté : 100 pastilles au plus par intention, même si on en demande plus", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			Equal(UpgradeRules.BuyAllMax, 100)
			local levels, total, stop = UpgradeRules.PlanBuyAll(context("Long"), BIG, nil, CONFIG)
			Equal(levels, 100)
			Equal(total, 1000)
			Equal(stop, "Max")
			levels = UpgradeRules.PlanBuyAll(context("Long"), BIG, 1_000_000, CONFIG)
			Equal(levels, 100, "borne non contournable")
			levels, _, stop = UpgradeRules.PlanBuyAll(context("Long"), BIG, 3, CONFIG)
			Equal(levels, 3)
			Equal(stop, "Max")
			levels = UpgradeRules.PlanBuyAll(context("Long", 120), BIG, nil, CONFIG)
			Equal(levels, 30, "reste de la ligne")
		end)
		-- Drapeau allumé : la ligne s'arrête à la borne de la sauvegarde (64 pastilles, « Cap »), avant celle de l'intention.
		MultPrices.WithEnabled(true, function()
			local levels, total, stop = UpgradeRules.PlanBuyAll(context("Long"), BIG, nil, CONFIG)
			Equal(levels, UpgradeRules.MaxStepsPerLine, "allumé : 64 pastilles au plus par ligne")
			Equal(total, 10 * UpgradeRules.MaxStepsPerLine, "allumé : total des 64 pastilles")
			Equal(stop, "Cap", "allumé : ligne pleine")
		end)
	end)

	test("sans remise de lot : même total que les achats un par un (remise de l'arbre comprise)", function()
		for _, discount in { 0, 0.25, 0.5, 0.9 } do
			for _, cents in { 0, 99, 650, 1_499, 1_500, BIG } do
				local levels, total = UpgradeRules.PlanBuyAll(context("A", 0, discount), cents, nil, CONFIG)
				local refLevels, refTotal = oneByOne(context("A", 0, discount), cents, CONFIG)
				Equal(levels, refLevels, `pastilles (remise {discount}, solde {cents})`)
				Equal(total, refTotal, `total (remise {discount}, solde {cents})`)
				True(total <= cents, "jamais plus que le solde")
			end
		end
	end)

	test("Config réelle : chaque ligne de chaque objet, plan = achats un par un", function()
		local lines = 0
		for kind, target in EconomyProgression.Upgrades :: any do
			for _, line in target.lines do
				local ctx: UpgradeRules.StepContext = {
					kind = kind,
					line = line.id,
					current = 0,
					level = 99,
					stars = 99,
					discount = 0,
					playerLevel = 999,
				}
				local levels, total, stop = UpgradeRules.PlanBuyAll(ctx, BIG)
				local refLevels, refTotal = oneByOne(ctx, BIG)
				Equal(levels, refLevels, `{kind}/{line.id}`)
				Equal(total, refTotal, `{kind}/{line.id}`)
				True(levels <= UpgradeRules.BuyAllMax)
				True(stop == "Cap" or stop == "Max", `{kind}/{line.id} : arrêt {stop}`)
				lines += 1
			end
		end
		True(lines > 0, "au moins une ligne dans la Config")
	end)

	test("valeurs absurdes : solde NaN ou négatif, aucune pastille", function()
		local levels, total, stop = UpgradeRules.PlanBuyAll(context("A"), 0 / 0, nil, CONFIG)
		Equal(levels, 0)
		Equal(total, 0)
		Equal(stop, "Funds")
		levels = UpgradeRules.PlanBuyAll(context("A"), -5, nil, CONFIG)
		Equal(levels, 0)
		levels = UpgradeRules.PlanBuyAll(context("A"), BIG, 0, CONFIG)
		Equal(levels, 0, "borne 0 : rien")
	end)

	test("Remote StepBuyAll : intention seulement (objet, ligne), débit borné, une par 2 s", function()
		local spec = Network.Remotes.StepBuyAll
		assert(spec, "StepBuyAll absente du catalogue")
		Equal(spec.kind, "RemoteEvent")
		Equal(spec.direction, "ToServer")
		local rate = spec.rateLimit :: any
		True(rate ~= nil and rate.capacity <= 2 and rate.refillPerSecond <= 0.5, "au plus 1 toutes les 2 s")
		Equal((Network.Names :: any).StepBuyAll, "StepBuyAll")
		local validate = RefonteRequests.Validators.StepBuyAll
		True(validate(12, "Poles"))
		Equal(validate(12, "Poles", 100), false, "aucun nombre de pastilles du client")
		Equal(validate(12), false)
	end)
end
