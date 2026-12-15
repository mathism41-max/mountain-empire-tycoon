--!strict
-- MoneyFormat.spec : DEC-126 (prix et gains ×100 à l'écran, plus de centimes) : Config/MoneyDisplay (UnitsPerEuro = 1, seuils des fêtes « 1er million » / « 1er milliard » au montant AFFICHÉ) et Utilities/Format (Money, MoneyCompact, MoneyShort, MoneyPrecise, Group), bornes 0, 999, 1 000, 999 999, 1 000 000 et 2^53 - 1 ; aucun « ,00 » ; arrondi vers le bas ; PadModels.PriceText. Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : à lancer dans Studio par
-- require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Utilities.Format)
local MoneyDisplay = require(Shared.Config.MoneyDisplay)
local PadModels = require(Shared.Utilities.PadModels)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local MAX_EXACT = 2 ^ 53 - 1

return function(test: TestKit.TestFn)
	test("Config/MoneyDisplay : 1 unité stockée = 1 €, aucune décimale, fêtes au montant affiché", function()
		Equal(MoneyDisplay.UnitsPerEuro, 1, "DEC-126 (retour en arrière : 100)")
		Equal(MoneyDisplay.Decimals, 0)
		Equal(Format.UnitsPerEuro, MoneyDisplay.UnitsPerEuro, "Format lit le même réglage")
		Equal(Format.Decimals, 0)
		Equal(MoneyDisplay.FirstMillionUnits, 1_000_000, "1er million : 1 000 000 unités stockées")
		Equal(MoneyDisplay.FirstBillionUnits, 1_000_000_000, "1er milliard : 1 000 000 000 unités stockées")
		Equal(MoneyDisplay.AnalyticsUnit, "euro-v2")
		True(table.isfrozen(MoneyDisplay), "Config gelée")
	end)

	test("Format.MoneyExact : bornes 0, 999, 1 000, 999 999, 1 000 000, 2^53 - 1 (exact, jamais abrégé)", function()
		Equal(Format.MoneyExact(0), "0 €")
		Equal(Format.MoneyExact(999), "999 €")
		Equal(Format.MoneyExact(1_000), "1 000 €")
		Equal(Format.MoneyExact(999_999), "999 999 €")
		Equal(Format.MoneyExact(1_000_000), "1 000 000 €")
		Equal(Format.MoneyExact(MAX_EXACT), "9 007 199 254 740 991 €")
		Equal(Format.MoneyExact(1_234.9), "1 234 €", "fraction : vers le bas")
		Equal(Format.MoneyExact(-1_234_567), "-1 234 567 €")
		Equal(Format.MoneyExact(0 / 0), "? €")
		Equal(Format.MoneyExact(math.huge), "? €")
	end)

	-- Demande du créateur (15/12) : tout montant affiché est abrégé, un seul formateur partout.
	test("Format.Money, MoneyCompact, MoneyPrecise : la même écriture courte que MoneyShort", function()
		for _, value in { 0, 999, 1_000, 2_500, 999_999, 1_000_000, MAX_EXACT, 7_160, -300, 0 / 0 } do
			Equal(Format.Money(value), Format.MoneyShort(value), `Money({value})`)
			Equal(Format.MoneyCompact(value), Format.MoneyShort(value), `MoneyCompact({value})`)
			Equal(Format.MoneyPrecise(value), Format.MoneyShort(value), `MoneyPrecise({value})`)
		end
	end)

	-- DEC-144 point 2 (NOUVEAU_DEBUT_ECONOMIE §11.5) : mêmes chaînes que `money_short_k` de economy_curve_b_sim.py
	-- (contrôle 11b), recopiées telles quelles. Ne pas les adapter au code : un écart doit faire échouer la spec.
	test(
		"Format.MoneyShort : K, M, Md, Bn, Bd dès 1 000 €, une décimale au plus, vers le bas (référence 11b)",
		function()
			local reference: { { any } } = {
				{ 650, "650 €" },
				{ 999, "999 €" },
				{ 1_000, "1 K €" },
				{ 2_500, "2,5 K €" },
				{ 4_529, "4,5 K €" },
				{ 12_450, "12,4 K €" },
				{ 999_999, "999 K €" },
				{ 1_000_000, "1 M €" },
				{ 9_999_999, "9,9 M €" },
				{ 987_654_321, "987 M €" },
				{ 1_250_000_000, "1,2 Md €" },
				{ 4_200_000_000_000, "4,2 Bn €" },
				{ 999_999_999_999_999, "999 Bn €" },
				{ 9_000_000_000_000_000, "9 Bd €" },
				{ -1_500, "-1,5 K €" },
			}
			for _, case in reference do
				Equal(Format.MoneyShort(case[1]), case[2], `MoneyShort({case[1]})`)
			end
			Equal(Format.MoneyShortEn(12_450), "€12.4K")
			Equal(Format.MoneyShortEn(1_250_000_000), "€1.2B")
			Equal(Format.MoneyShortEn(4_200_000_000_000), "€4.2T")
			Equal(Format.MoneyShortEn(9_000_000_000_000_000), "€9Qa")
			Equal(Format.MoneyShortEn(650), "€650")
			Equal(Format.MoneyShort(0), "0 €")
			Equal(Format.MoneyShort(1_999_999), "1,9 M €", "vers le bas, jamais « 2 M € »")
			Equal(Format.MoneyShort(MAX_EXACT), "9 Bd €", "plus grand montant exact")
			Equal(Format.MoneyShort(999_999_999_999), "999 Md €")
			Equal(Format.MoneyShort(12.9), "12 €", "valeur non entière : vers le bas")
			Equal(Format.MoneyShort(0 / 0), "? €")
			Equal(Format.MoneyShort(math.huge), "? €")
			Equal(Format.MoneyShortEn(0 / 0), "€?")
		end
	)

	test("court : aucun « ,0 », au plus 3 chiffres avant le suffixe, jamais « e+ »", function()
		local value = 1
		while value <= MAX_EXACT do
			for _, sample in { value, value * 3 - 1, value * 7 } do
				if sample <= MAX_EXACT then
					local short = Format.MoneyShort(sample)
					True(not string.find(short, ",0 ", 1, true), `pas de « ,0 » : {short}`)
					True(not string.find(short, "e+", 1, true), `pas de notation e+ : {short}`)
					local number = string.match(short, "^%-?([%d,]+) ") or ""
					True(#(string.gsub(number, ",", "")) <= 3, `au plus 3 chiffres : {short}`)
				end
			end
			value *= 10
		end
	end)

	test("Format.Group : entier groupé sans unité", function()
		Equal(Format.Group(0), "0")
		Equal(Format.Group(999), "999")
		Equal(Format.Group(1_000), "1 000")
		Equal(Format.Group(1_234_567), "1 234 567")
		Equal(Format.Group(MAX_EXACT), "9 007 199 254 740 991")
		Equal(Format.Group(0 / 0), "?")
	end)

	test("prix des plaques au sol (PadModels.PriceText) : « Offert », puis montant court", function()
		Equal(PadModels.PriceText(0), PadModels.OfferedText)
		Equal(PadModels.PriceText(800), "800 €")
		Equal(PadModels.PriceText(3_000), "3 K €")
		Equal(PadModels.PriceText(7_160), "7,1 K €")
	end)
end
