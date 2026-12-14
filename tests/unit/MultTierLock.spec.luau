--!strict
-- MultTierLock.spec : test PS5 du 14/12, option A cachée (créateur) : une clé de l'échelle (Config/EconomyMult) dont le palier n'est pas ouvert n'est NI vendue NI affichée. Règle partagée MultPrices.Sellable / SaleTier / TierFromAttribute, MultRules.OpenTier / Sellable ; refus "Locked" sans prix des règles lues par le serveur ET le client (pastilles, « Tout acheter », plaques du village, du sommet, de l'après-chalet, lotissements). Propriétaire : lead-luau-developer.
-- Remboursement <= 5 min aux €/s du simulateur : tools/code/tier_lock_payback_check.py (Python, hors Studio).
-- Écrite le 2026-12-14, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : RunAll dans Studio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local SummitRules = require(Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local VillageRules = require(Shared.Utilities.VillageRules)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local COMFORT = "UP:Counter/QueueComfort#1" -- « Confort de la file », rangée au palier 4 (2,15 Md au test du 14/12)

local function stepContext(kind: string, line: string, current: number, openTier: number?): UpgradeRules.StepContext
	return {
		kind = kind,
		line = line,
		current = current,
		level = 1,
		stars = 5,
		discount = 0,
		playerLevel = 1000,
		openTier = openTier,
	}
end

-- Profil au palier 2 : carnet, télésiège posé, 2 sections.
local function tier2Profile(): any
	return {
		onboarding = { phase = "FreeBuild" },
		station = { buildings = {}, lifts = { { id = 5, kind = "Chair", level = 1 } } },
		upgrades = { o5 = { Sections = 2 } },
		crew = { Tickets = { hired = true, paid = 0, traits = {} } },
		v1 = 0,
		gc = 0,
		ac = 0,
		vg = 0,
		vn = 0,
		vl = 0,
	}
end

return function(test: TestKit.TestFn)
	test("SaleTier : ouvreur du palier p -> p - 1, achat du palier p -> p, hors échelle -> nil", function()
		Equal(MultPrices.SaleTier("CARNET"), 0)
		Equal(MultPrices.SaleTier("UP:Chair/Sections#2"), 1, "ouvreur du palier 2")
		Equal(MultPrices.SaleTier("UP:Chair/Sections#1"), 1)
		Equal(MultPrices.SaleTier(COMFORT), 4)
		Nil(MultPrices.SaleTier("UP:Counter/Equipment#1"), "hors échelle")
	end)

	test(
		"Sellable : palier fermé faux (drapeau allumé), sinon vrai ; drapeau éteint ou palier nil : rien ne change",
		function()
			MultPrices.WithEnabled(true, function()
				True(not MultPrices.Sellable(COMFORT, 2), "palier 2 : la clé du palier 4 n'est pas vendue")
				True(not MultPrices.Sellable(COMFORT, 3))
				True(MultPrices.Sellable(COMFORT, 4), "palier 4 ouvert")
				True(MultPrices.Sellable(COMFORT, nil), "appelant d'avant (aucun palier) : aucun filtre")
				True(MultPrices.Sellable("UP:Counter/Equipment#1", 0), "hors échelle : toujours vendue")
				True(not MultPrices.Sellable(COMFORT, 0 / 0), "palier NaN : fermé")
				True(MultPrices.Sellable("UP:Chair/Sections#2", 1), "l'ouvreur du palier 2 se vend au palier 1")
				local data = tier2Profile()
				Equal(MultRules.OpenTier(data), 2)
				True(not MultRules.Sellable(data, COMFORT), "MultRules : même règle, palier lu dans le profil")
				True(MultRules.Sellable(data, "UP:Rental/Gear#5"), "clé du palier 2 : vendue")
				Equal(MultPrices.TierFromAttribute(nil), 0, "client : attribut absent -> fermé")
				Equal(MultPrices.TierFromAttribute("3"), 0, "client : attribut abîmé -> fermé")
				Equal(MultPrices.TierFromAttribute(3.7), 3)
			end)
			MultPrices.WithEnabled(false, function()
				True(MultPrices.Sellable(COMFORT, 0), "drapeau éteint : tout se vend comme avant")
				Nil(MultRules.OpenTier(tier2Profile()), "drapeau éteint : aucun palier passé")
				Nil(MultPrices.TierFromAttribute(2), "drapeau éteint : aucun filtre côté client")
			end)
		end
	)

	test(
		'Serveur et client : pastille d\'un palier fermé refusée "Locked" SANS prix (ni vendue ni affichée)',
		function()
			MultPrices.WithEnabled(true, function()
				local ok, refusal, price = UpgradeRules.CheckStep(stepContext("Counter", "QueueComfort", 0, 2))
				True(not ok)
				Equal(refusal, "Locked")
				Nil(price, "aucun prix montré")
				local _, _, open = UpgradeRules.CheckStep(stepContext("Counter", "QueueComfort", 0, 4))
				Equal(open, MultPrices.Lookup(COMFORT), "palier 4 ouvert : prix de l'échelle")
				local _, _, before = UpgradeRules.CheckStep(stepContext("Counter", "QueueComfort", 0, nil))
				Equal(before, MultPrices.Lookup(COMFORT), "sans palier (appelant d'avant) : comportement d'avant")
				-- 2e objet du genre (prix d'avant, hors échelle) : jamais filtré.
				local second = stepContext("Counter", "QueueComfort", 0, 2)
				second.secondary = true
				local okSecond, _, priceSecond = UpgradeRules.CheckStep(second)
				True(
					okSecond and priceSecond ~= nil and priceSecond < MultPrices.Lookup(COMFORT) :: number,
					"prix d'avant"
				)
			end)
		end
	)

	test("« Tout acheter » d'une ligne : s'arrête à la dernière pastille du palier ouvert (\"Locked\")", function()
		MultPrices.WithEnabled(true, function()
			-- Panneau d'accueil, Publicité : n° 5 à 7 au palier 1, n° 8 au palier 2.
			local levels, _, stop = UpgradeRules.PlanBuyAll(stepContext("WelcomeSign", "Ads", 4, 1), 1e15)
			Equal(levels, 3, "n° 5, 6, 7 seulement")
			Equal(stop, "Locked")
			local open = UpgradeRules.StationLinePrices(stepContext("WelcomeSign", "Ads", 4, 1), 1e15)
			Equal(#open, 3, "« Tout acheter » de la station : mêmes pastilles")
		end)
	end)

	test("Client : SellableSteps arrête la ligne à la dernière pastille achetable du palier ouvert", function()
		MultPrices.WithEnabled(true, function()
			Equal(MultPrices.SellableSteps("WelcomeSign", "Ads", 4, 20, 1), 7, "n° 8 au palier 2")
			Equal(MultPrices.SellableSteps("Counter", "QueueComfort", 0, 10, 2), 0, "ligne vide : masquée")
			Equal(MultPrices.SellableSteps("WelcomeSign", "Ads", 4, 20, nil), 20, "sans palier : tout")
			Equal(MultPrices.SellableSteps("Counter", "Equipment", 0, 5, 0), 5, "hors échelle : tout")
		end)
		MultPrices.WithEnabled(false, function()
			Equal(MultPrices.SellableSteps("Counter", "QueueComfort", 0, 10, 2), 10, "drapeau éteint : tout")
		end)
		Equal(MultPrices.TierAttribute, "MultTier", "même nom que ClientContract.PlayerAttributes.MultTier")
	end)

	test("Plaques : village, lotissements, sommet et après-chalet d'un palier fermé ni montrés ni vendus", function()
		MultPrices.WithEnabled(true, function()
			local vg = VillageRules.WithOpen(0)
			Equal(#VillageRules.Visible(vg, 2), 0, "palier 2 : aucune plaque du village (palier 3 et plus)")
			True(#VillageRules.Visible(vg, 3) > 0, "palier 3 : plaques visibles")
			True(#VillageRules.Visible(vg, nil) > 0, "sans palier : comportement d'avant")
			Nil(VillageRules.Cheapest(vg, 2))
			local first = VillageRules.Visible(vg, 3)[1]
			local ok, refusal, price = VillageRules.CheckBuy(vg, first.index, first.site, 1e15, 2)
			True(not ok and refusal == "Locked" and price == nil, "achat refusé sans prix au palier 2")
			local gc = SummitRules.WithDiscovered(0)
			Equal(#SummitRules.Visible(gc, 2), 0, "sommet : fondations au palier 3")
			True(#SummitRules.Visible(gc, 3) > 0)
			local okGc, refusalGc = SummitRules.CheckBuy(gc, 1, 1, 1e15, 2)
			True(not okGc and refusalGc == "Locked")
			Equal(#AfterChaletRules.Visible(0, true, 6), 0, "après-chalet : palier 7")
			True(#AfterChaletRules.Visible(0, true, 7) > 0)
			local okAc, refusalAc = AfterChaletRules.CheckBuy(0, 1, 1, true, 1e15, 6)
			True(not okAc and refusalAc == "Locked")
		end)
	end)
end
