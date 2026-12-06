--!strict
-- EconomyMath.spec : tests des calculs purs de l'économie (docs/ECONOMY_DESIGN.md §2 et §4). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyMath = require(ReplicatedStorage.Shared.Utilities.EconomyMath)
local Format = require(ReplicatedStorage.Shared.Utilities.Format)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local function zeroLevels(): { [string]: number }
	local levels = {}
	for _, id in Economy.ElementOrder do
		levels[id] = 0
	end
	return levels
end

local function maxLevels(): { [string]: number }
	local levels = {}
	for _, id in Economy.ElementOrder do
		levels[id] = #Economy.Elements[id].Levels
	end
	return levels
end

return function(test: TestKit.TestFn)
	-- R1 : revenu par minute
	test("revenu de base seul quand tout est à 0", function()
		Equal(EconomyMath.IncomePerMinute(Economy, zeroLevels()), 10)
	end)

	test("le niveau 2 remplace le niveau 1 (pas de cumul)", function()
		local levels = zeroLevels()
		levels.ticketBooth = 1
		Equal(EconomyMath.IncomePerMinute(Economy, levels), 35)
		levels.ticketBooth = 2
		Equal(EconomyMath.IncomePerMinute(Economy, levels), 80)
	end)

	test("le multiplicateur du parking s'applique aussi au revenu de base", function()
		local levels = zeroLevels()
		levels.parkingLot = 1
		Near(EconomyMath.IncomePerMinute(Economy, levels), 11, 1e-9)
		Equal(EconomyMath.DisplayIncomePerMinute(EconomyMath.IncomePerMinute(Economy, levels)), 11)
	end)

	test("station complète = 1 075 €/min", function()
		Near(EconomyMath.IncomePerMinute(Economy, maxLevels()), 1075, 1e-9)
	end)

	test("niveaux hors bornes et éléments inconnus ignorés", function()
		local levels = zeroLevels()
		levels.ticketBooth = 3
		levels.casino = 1
		Equal(EconomyMath.IncomePerMinute(Economy, levels), 10)
	end)

	test("affichage : partie entière, 0 si invalide", function()
		Equal(EconomyMath.DisplayIncomePerMinute(71.50000000000001), 71)
		Equal(EconomyMath.DisplayIncomePerMinute(0 / 0), 0)
		Equal(EconomyMath.DisplayIncomePerMinute(-5), 0)
	end)

	-- R2 : versement avec report
	test("versement : 35 €/min toutes les 2 s -> 1 € puis report", function()
		local credit, carry = EconomyMath.Payout(35, 2, 0)
		Equal(credit, 1)
		Near(carry, 35 * 2 / 60 - 1, 1e-9)
	end)

	test("versement : sur 60 s, le total crédité = partie entière du revenu/min, reste dans [0, 1[", function()
		for _, rate in { 10, 11.000000000000002, 35, 65 * 1.1, 374, 478.5, 1075 } do
			local total, carry = 0, 0
			for _ = 1, 30 do
				local credit
				credit, carry = EconomyMath.Payout(rate, 2, carry)
				True(credit >= 0 and math.floor(credit) == credit, `crédit entier ({rate})`)
				True(carry >= 0 and carry < 1, `reste borné ({rate})`)
				total += credit
			end
			Equal(total, math.floor(rate + 1e-9), `total sur 60 s pour {rate} €/min`)
		end
	end)

	test("versement : entrées invalides -> rien", function()
		local credit, carry = EconomyMath.Payout(0 / 0, 2, 0.5)
		Equal(credit, 0)
		Equal(carry, 0)
		credit, carry = EconomyMath.Payout(0, 2, 0.5)
		Equal(credit, 0)
		Equal(carry, 0.5)
		credit = EconomyMath.Payout(math.huge, 2, 0)
		Equal(credit, 0)
	end)

	-- R5 : hors ligne
	test("hors ligne : exemples de ECONOMY_DESIGN §4", function()
		Equal((EconomyMath.OfflineEarnings(65, 7200, Economy.OfflineIncome)), 1950)
		Equal((EconomyMath.OfflineEarnings(478.5, 7200, Economy.OfflineIncome)), 14355)
		Equal((EconomyMath.OfflineEarnings(1075, 7200, Economy.OfflineIncome)), 32250)
	end)

	test("hors ligne : plafonné à MaxSeconds", function()
		local gain, counted = EconomyMath.OfflineEarnings(1075, 10 * 3600, Economy.OfflineIncome)
		Equal(gain, 32250)
		Equal(counted, 7200)
	end)

	test("hors ligne : arrondi à l'inférieur", function()
		-- 100 s × 35 €/min × 25 % = 14,58 €
		Equal((EconomyMath.OfflineEarnings(35, 100, Economy.OfflineIncome)), 14)
	end)

	test("hors ligne : durée nulle, négative ou incohérente -> 0", function()
		for _, elapsed in { 0, -5, 0 / 0, math.huge, -math.huge } do
			local gain, counted = EconomyMath.OfflineEarnings(1075, elapsed, Economy.OfflineIncome)
			Equal(gain, 0, `gain pour {elapsed}`)
			Equal(counted, 0, `durée comptée pour {elapsed}`)
		end
	end)

	-- R4 : temps estimé
	test("temps estimé : buvette N1 après le guichet = 86 s (1 min 26 s)", function()
		Equal(EconomyMath.SecondsToAfford(100, 50, 35), 86)
		Equal(EconomyMath.SecondsToAfford(100, 100, 35), 0)
		Equal(EconomyMath.SecondsToAfford(100, 0, 0), math.huge)
	end)

	-- R4 + R7 : évaluation d'achat
	test("achat : premier guichet abordable avec le solde de départ", function()
		local evaluation = EconomyMath.EvaluatePurchase(Economy, zeroLevels(), Economy.StartingBalance, "ticketBooth")
		Equal(evaluation.status, "Ok")
		Equal(evaluation.nextLevel, 1)
		Equal(evaluation.cost, 100)
	end)

	test("achat : fonds insuffisants -> montant manquant", function()
		local evaluation = EconomyMath.EvaluatePurchase(Economy, zeroLevels(), 150, "rentalShop")
		Equal(evaluation.status, "InsufficientFunds")
		Equal(evaluation.missing, 200)
	end)

	test("achat : niveau max = #Levels (panneau 1, autres 2)", function()
		local levels = zeroLevels()
		levels.entranceSign = 1
		levels.ticketBooth = 2
		Equal(EconomyMath.EvaluatePurchase(Economy, levels, 1e9, "entranceSign").status, "MaxLevel")
		Equal(EconomyMath.EvaluatePurchase(Economy, levels, 1e9, "ticketBooth").status, "MaxLevel")
		Equal(EconomyMath.MaxLevel(Economy, "entranceSign"), 1)
		Equal(EconomyMath.MaxLevel(Economy, "ticketBooth"), 2)
		Equal(EconomyMath.MaxLevel(Economy, "casino"), 0)
	end)

	test("achat : élément inconnu ou niveau stocké invalide refusés", function()
		Equal(EconomyMath.EvaluatePurchase(Economy, zeroLevels(), 1e9, "casino").status, "UnknownElement")
		for _, bad in { -1, 1.5, 3 } do
			local levels = zeroLevels()
			levels.snackBar = bad
			Equal(EconomyMath.EvaluatePurchase(Economy, levels, 1e9, "snackBar").status, "InvalidLevel", `niveau {bad}`)
		end
	end)

	test("coût du niveau suivant", function()
		Equal(EconomyMath.NextLevelCost(Economy, "ticketBooth", 0), 100)
		Equal(EconomyMath.NextLevelCost(Economy, "ticketBooth", 1), 600)
		Nil(EconomyMath.NextLevelCost(Economy, "ticketBooth", 2))
		Nil(EconomyMath.NextLevelCost(Economy, "entranceSign", 1))
		Nil(EconomyMath.NextLevelCost(Economy, "casino", 0))
	end)

	-- Intégration des règles : parcours glouton de ECONOMY_DESIGN §4 (48 min 56 s, attente max 12 min).
	test("parcours glouton : 2 936 s au total, attente max 720 s, 1 075 €/min", function()
		local order = {
			{ "ticketBooth", 1 },
			{ "snackBar", 1 },
			{ "rentalShop", 1 },
			{ "surfaceLift", 1 },
			{ "ticketBooth", 2 },
			{ "parkingLot", 1 },
			{ "snackBar", 2 },
			{ "rentalShop", 2 },
			{ "surfaceLift", 2 },
			{ "parkingLot", 2 },
			{ "entranceSign", 1 },
		}
		local levels = zeroLevels()
		local balance, carry, t, lastT, maxWait = Economy.StartingBalance, 0, 0, 0, 0
		for _, step in order do
			local elementId, wanted = step[1] :: string, step[2] :: number
			local evaluation = EconomyMath.EvaluatePurchase(Economy, levels, balance, elementId)
			while evaluation.status == "InsufficientFunds" do
				t += Economy.IncomeIntervalSeconds
				local credit
				credit, carry = EconomyMath.Payout(
					EconomyMath.IncomePerMinute(Economy, levels),
					Economy.IncomeIntervalSeconds,
					carry
				)
				balance += credit
				evaluation = EconomyMath.EvaluatePurchase(Economy, levels, balance, elementId)
			end
			Equal(evaluation.status, "Ok", elementId)
			Equal(evaluation.nextLevel, wanted, elementId)
			balance -= evaluation.cost
			levels[elementId] = evaluation.nextLevel
			maxWait = math.max(maxWait, t - lastT)
			lastT = t
		end
		Equal(t, 2936, "durée totale")
		Equal(maxWait, 720, "attente max")
		Near(EconomyMath.IncomePerMinute(Economy, levels), 1075, 1e-9)
	end)

	-- Format d'affichage (spec §5)
	test("format euros", function()
		Equal(Format.Euros(0), "0 €")
		Equal(Format.Euros(150), "150 €")
		Equal(Format.Euros(999), "999 €")
		Equal(Format.Euros(1000), "1 000 €")
		Equal(Format.Euros(12450), "12 450 €")
		Equal(Format.Euros(100000), "100 000 €")
		Equal(Format.Euros(1234567), "1 234 567 €")
		Equal(Format.Euros(-150), "-150 €")
		Equal(Format.Euros(-1500), "-1 500 €")
	end)
end
