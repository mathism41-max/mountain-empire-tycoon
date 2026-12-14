--!strict
-- MultIncome.spec : lot 2 de DEC-172 / DEC-173 (recette et gardes) : crédit client et montants « items » × facteur des achats, garde earnRate et largeCredit avec ce facteur ; drapeau éteint = calculs d'avant au centime près. Propriétaire : lead-luau-developer.
-- Les formules « d'avant » sont recopiées ICI telles qu'elles étaient avant le lot 2 (commit 3bdda3cf) : le test compare
-- le nouveau code à cette copie, entrée par entrée.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Features = require(Shared.Config.Features)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local RenownRules = require(Shared.Utilities.RenownRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function finiteOr(value: number, fallback: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

-- Copie de VisitorService.renownRevenue AVANT le lot 2.
local function oldCredit(cents: number, renownFactor: number?, spend: number): number
	if (renownFactor == nil and spend == 1) or cents <= 0 then
		return cents
	end
	return math.floor(math.min(cents * (renownFactor or 1) * spend, Limits.MaxCents))
end

-- Copie d'EconomyRules.EarnRateThresholdCents (profil v17) AVANT le lot 2. `rawPart` : rend G.Margin × peak (partie
-- « recette » du seuil, sans plancher ni primes ni arrondi).
local function oldThreshold(input: EconomyRules.EarnRateInput, rawPart: boolean?): number
	local G = Economy.Guards.EarnRate
	local level = math.clamp(math.floor(finiteOr(input.level, 1)), 1, 10_000)
	local a = 1 + G.TreeMaxGain * math.clamp(finiteOr(input.treeShare, 0), 0, 1)
	local f = math.clamp(finiteOr(input.spendMultiplier, 1), 1, G.SpendMax) * EconomyRules.TempSpendFactor(input)
	local nu = if input.night == true then G.NightFactor else 1
	local h = if input.rush == true then G.RushFactor else 1
	local permanent = EconomyRules.PermanentSpendFactor(input) * EconomyRules.NewStartSpendFactor(input)
	local reference = G.PerLevelCents * level * permanent
	local spend = (G.SpendBaseCents + G.SpendPerLevelCents * level) * permanent
	local peak = reference * a * f * nu * h + (if input.bus == true then G.BusSkiers * spend * a * f else 0)
	if rawPart then
		return G.Margin * peak
	end
	return math.max(Economy.Guards.EarnedPerMinuteWarnCents, math.floor(G.Margin * peak + G.PrimesCents + 0.5))
end

-- Toutes les combinaisons d'entrées de la garde : 5 niveaux × 3 parts d'arbre × 2 dépenses × 8 (nuit, pointe, car) ×
-- 3 facteurs de boutique × 2 temporaires × 2 nouveaux débuts = 2 880, `extra` ajouté à chacune.
local function eachInput(extra: { [string]: any }, body: (EconomyRules.EarnRateInput) -> ())
	for _, level in { 1, 7, 30, 100, 9_999 } do
		for _, tree in { 0, 0.5, 1 } do
			for _, spendMul in { 1, 2 } do
				for _, flags in { 0, 1, 2, 3, 4, 5, 6, 7 } do
					for _, permanent in { 0, 1.1, 2.2 } do
						for _, temp in { 0, 1.5 } do
							for _, newStart in { 0, 2 } do
								local input: any = {
									level = level,
									treeShare = tree,
									spendMultiplier = spendMul,
									night = flags % 2 == 1,
									rush = (flags // 2) % 2 == 1,
									bus = (flags // 4) % 2 == 1,
									permanentFactor = if permanent > 0 then permanent else nil,
									tempFactor = if temp > 0 then temp else nil,
									newStartFactor = if newStart > 0 then newStart else nil,
								}
								for key, value in extra do
									input[key] = value
								end
								body(input)
							end
						end
					end
				end
			end
		end
	end
end

return function(test: TestKit.TestFn)
	-- DEC-178 : le drapeau est allumé dans le dépôt ; ce test ne suppose plus sa valeur, il vérifie que l'interrupteur
	-- suit la Config et que WithEnabled rend toujours la valeur d'avant (dans les deux sens).
	test("interrupteur = drapeau de la Config ; WithEnabled rend la valeur d'avant, même après une erreur", function()
		local configured = Features.MultiplicativeBuys == true
		Equal(MultPrices.Enabled(), configured, "interrupteur = Config")
		for _, forced in { true, false } do
			MultPrices.WithEnabled(forced, function()
				Equal(MultPrices.Enabled(), forced, `forcé {forced}`)
				MultPrices.WithEnabled(not forced, function()
					Equal(MultPrices.Enabled(), not forced, "imbriqué")
				end)
				Equal(MultPrices.Enabled(), forced, "rendu après l'imbriqué")
			end)
			Equal(MultPrices.Enabled(), configured, `rendu après forcé {forced}`)
			local ok = pcall(MultPrices.WithEnabled, forced, function()
				error("échec voulu")
			end)
			True(not ok, "l'erreur remonte")
			Equal(MultPrices.Enabled(), configured, "rendu après l'erreur")
		end
	end)

	test("crédit client : facteur 1 (drapeau éteint) = calcul d'avant, au centime près", function()
		local cents = { -5, 0, 1, 7, 99, 725, 12_345, 4_000_000, 9e13, 2e14 }
		local renowns: { number | false } = { false, 1, 1.5, 37.25, 1e9 }
		local spends = { 1, 1.1, 2, 2.2, 4.4 }
		local checked = 0
		for _, c in cents do
			for _, r in renowns do
				for _, s in spends do
					local renown: number? = if r == false then nil else r :: number
					Equal(MultRules.CustomerCredit(c, renown, s, 1), oldCredit(c, renown, s), `{c} {r} {s}`)
					for _, bad in { 0 / 0, math.huge, -3, 0.5 } do
						Equal(MultRules.CustomerCredit(c, renown, s, bad), oldCredit(c, renown, s), "facteur invalide")
					end
					checked += 1
				end
			end
		end
		True(checked == 250, "250 combinaisons")
	end)

	test("crédit client avec achats : arrondi en dessous, borné, jamais NaN", function()
		Equal(MultRules.CustomerCredit(725, nil, 2, 1.5), 2_175)
		Equal(MultRules.CustomerCredit(100, nil, 1, 1.0306), 103, "arrondi en dessous")
		Equal(MultRules.CustomerCredit(1_000, nil, 2, 1e12), Limits.MaxCents, "borné")
		Equal(MultRules.CustomerCredit(0, nil, 2, 1e6), 0, "rien à créditer")
		local value = MultRules.CustomerCredit(5, 3, 2, 1e9)
		True(value == value and value == math.floor(value), "entier")
	end)

	test("montants items (nuit d'hôtel, hôte VIP) : ApplyFactor 1 = inchangé, sinon × facteur borné", function()
		for _, c in { -1, 0, 3, 13_500, 1e13 } do
			Equal(MultRules.ApplyFactor(c, 1), c, "facteur 1")
			Equal(MultRules.ApplyFactor(c, 0 / 0), c, "NaN")
			Equal(MultRules.ApplyFactor(c, 0.2), c, "facteur < 1")
		end
		Equal(MultRules.ApplyFactor(13_500, 2.5), 33_750)
		Equal(MultRules.ApplyFactor(13_500, 1e12), Limits.MaxCents, "borné")
		local nan = MultRules.ApplyFactor(0 / 0, 2)
		True(nan ~= nan, "montant NaN rendu tel quel (NaN ~= NaN : comparé par x ~= x)")
	end)

	test("garde earnRate : multFactor absent ou 1 = formule d'avant, au centime près (2 880 entrées)", function()
		local count = 0
		eachInput({}, function(input)
			local expected = oldThreshold(input)
			Equal(EconomyRules.EarnRateThresholdCents(input), expected, "absent")
			local withOne = table.clone(input :: any)
			withOne.multFactor = 1
			Equal(EconomyRules.EarnRateThresholdCents(withOne), expected, "1")
			local invalid = table.clone(input :: any)
			invalid.multFactor = 0 / 0
			Equal(EconomyRules.EarnRateThresholdCents(invalid), expected, "NaN")
			count += 1
		end)
		Equal(count, 2_880, "5 × 3 × 2 × 8 × 3 × 2 × 2")
	end)

	test("garde earnRate avec achats : le seuil suit le facteur, fini, <= 2^53 - 1", function()
		for _, mult in { 1.0306, 37, 2.6e5, 1e9, 1e12 } do
			eachInput({ multFactor = mult }, function(input)
				local after = EconomyRules.EarnRateThresholdCents(input)
				True(after == after and after <= RenownRules.MaxSafe + 1, "fini, borné")
				-- Partie « recette » du seuil d'avant (sans plancher ni primes) multipliée par le facteur (borne 2^53).
				local wanted = math.min(oldThreshold(input, true) * mult, RenownRules.MaxSafe)
				True(after >= wanted * (1 - 1e-9), `seuil × {mult}`)
			end)
		end
	end)

	test(
		"largeCredit (profil v17, achats allumés) : 40 × R_ref, jamais sous le seuil fixe, R_ref invalide -> fixe",
		function()
			local fixed = Economy.Guards.LargeCreditCents
			for _, bad in { 0, -5, 0 / 0, math.huge * 0 } do
				Equal(EconomyRules.MultLargeCreditCents(bad), fixed, `R_ref {bad}`)
			end
			Equal(EconomyRules.MultLargeCreditCents(1), fixed, "petit R_ref")
			Equal(EconomyRules.MultLargeCreditCents(1e9), 40e9, "40 minutes")
			Equal(EconomyRules.MultLargeCreditCents(1e300), RenownRules.MaxSafe, "borné")
			Equal(EconomyRules.MultLargeCreditCents(math.huge), fixed, "infini -> fixe")
			local ref = EconomyRules.MultReferenceCents(30, 2.6e5)
			Equal(ref, Economy.Guards.EarnRate.PerLevelCents * 30 * 2.6e5, "R(N) × facteur")
			Equal(EconomyRules.MultReferenceCents(30, 0 / 0), Economy.Guards.EarnRate.PerLevelCents * 30, "facteur NaN")
			Equal(EconomyRules.MultReferenceCents(10_000, 1e300), RenownRules.MaxSafe, "borné")
		end
	)
end
