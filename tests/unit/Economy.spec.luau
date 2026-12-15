--!strict
-- Economy.spec : tests de Config/Economy (cohérence GDD v1.1, D11), ConfigChecks (E3-05, E5-02, E4-03), EconomyRules (débit, crédit, objectifs, prix de piste, prix payé borné E3-04 / E4-03) et Format.Money. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfigChecks = require(ReplicatedStorage.Shared.Utilities.ConfigChecks)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local Format = require(ReplicatedStorage.Shared.Utilities.Format)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PadRules = require(ReplicatedStorage.Shared.Utilities.PadRules)
local Refonte = require(ReplicatedStorage.Shared.Types.Refonte)
local StationLedger = require(ReplicatedStorage.Shared.Utilities.StationLedger)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

local function isPositiveInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value > 0
		and value ~= math.huge
		and math.floor(value) == value
end

local function isDeepFrozen(value: unknown): boolean
	if typeof(value) ~= "table" then
		return true
	end
	if not table.isfrozen(value :: any) then
		return false
	end
	for _, item in value :: any do
		if not isDeepFrozen(item) then
			return false
		end
	end
	return true
end

-- Séquence d'ObjectiveService.Complete (EconomyRules.CompleteObjective : vérifier, marquer, payer) avec un
-- paiement simulé par EconomyRules.ApplyCredit.
local function completeSim(completed: { [string]: number }, balance: number, id: unknown): (boolean, number, string?)
	local newBalance = balance
	local ok, refusal = EconomyRules.CompleteObjective(completed, id, NOW, function(objective)
		local credited, after = EconomyRules.ApplyCredit(newBalance, objective.reward)
		newBalance = after
		return credited
	end)
	return ok, newBalance, refusal
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config gelée en profondeur", function()
		True(isDeepFrozen(Economy))
		local ok = pcall(function()
			(Economy :: any).StartingBalance = 1
		end)
		Equal(ok, false, "écriture refusée")
	end)

	test("Config : tous les prix sont des centimes entiers > 0 (valeurs du GDD §6)", function()
		local prices = {
			StartingBalance = Economy.StartingBalance,
			SlopeBase = Economy.Slope.BaseCost,
			SlopePerMeter = Economy.Slope.CostPerMeter,
			Lift = Economy.Lift.Cost,
			Lift2 = Economy.Lift.Level2Cost,
			Rental = Economy.Rental.Cost,
			Rental2 = Economy.Rental.Level2Cost,
			Cafe = Economy.Cafe.Cost,
			Cafe2 = Economy.Cafe.Level2Cost,
			Tree = Economy.Decor.Tree,
			Bench = Economy.Decor.Bench,
			Lamp = Economy.Decor.Lamp,
			LiftPass = Economy.Prices.LiftPass,
			RentalPrice = Economy.Prices.Rental,
			CafePrice = Economy.Prices.Cafe,
			CafePrice2 = Economy.Prices.CafeLevel2,
		}
		for name, value in prices do
			True(isPositiveInteger(value), `{name} doit être un entier > 0`)
		end
		Equal(Economy.StartingBalance, 1_000, "10,00 € (DEC-108, ACCUEIL_10_MIN §12)")
		Equal(Economy.Slope.BaseCost, 4_000)
		Equal(Economy.Slope.CostPerMeter, 10)
		Equal(Economy.Lift.Cost, 10_000)
		Equal(Economy.Lift.Level2Cost, 15_000)
		Equal(Economy.Rental.Cost, 4_500)
		Equal(Economy.Rental.Level2Cost, 12_000)
		Equal(Economy.Cafe.Cost, 10_000)
		Equal(Economy.Cafe.Level2Cost, 10_000)
		Equal(Economy.Prices.LiftPass, 500)
		Equal(Economy.Prices.Rental, 300)
		Equal(Economy.Prices.Cafe, 200)
		Equal(Economy.Prices.CafeLevel2, 250)
		Equal(Economy.Decor.Tree + Economy.Decor.Bench + Economy.Decor.Lamp, 1_600)
	end)

	test(
		"Config : départ = 10 € et plaques OpenSlope / OpenTBar à 0 € (anti-blocage, ACCUEIL_10_MIN §12)",
		function()
			local longestSlope = Economy.Slope.BaseCost + Economy.Slope.CostPerMeter * Economy.Slope.MaxLength
			Equal(longestSlope, 8_000, "80,00 € (pose libre, hors accueil)")
			Equal(Economy.StartingBalance, 1_000)
			-- Anti-blocage : la piste et le téléski de l'accueil sont offerts ; une nouvelle partie n'a besoin d'aucun
			-- argent pour les poser (EconomyRules.IsValidPrice(0) : aucun débit, prix payé 0).
			local free = 0
			for _, pad in EconomyProgression.Pads do
				if pad.id == "OpenSlope" or pad.id == "OpenTBar" then
					free += 1
					Equal(pad.price, 0, `{pad.id} offert`)
					True(EconomyRules.IsValidPrice(pad.price), `{pad.id} : prix accepté par le serveur`)
				elseif pad.effect ~= "Notebook" then -- le carnet d'Émile n'est pas un achat (aucun objet)
					True(pad.price > 0, `{pad.id} : seules les plaques d'ouverture sont offertes`)
				end
			end
			Equal(free, 2, "OpenSlope et OpenTBar trouvées")
			-- QA m1 : liste fermée des plaques à 0 € (assert au chargement de la Config).
			local freePads: { string } = {}
			for id, isFree in EconomyProgression.FreePads do
				if isFree then
					table.insert(freePads, id)
				end
			end
			table.sort(freePads)
			Equal(table.concat(freePads, ","), "Notebook,OpenSlope,OpenTBar")
			-- QA m4 : le départ paie la 1re plaque PAYANTE de la voie Work (aujourd'hui RentalCabin, 8 €).
			local firstPaid: Refonte.PadSpec? = nil
			for _, pad in EconomyProgression.Pads do
				if pad.lane == "Work" and pad.price > 0 then
					firstPaid = pad
					break
				end
			end
			assert(firstPaid, "une plaque payante dans la voie Work")
			True(
				Economy.StartingBalance >= firstPaid.price,
				`départ {Economy.StartingBalance} >= 1re plaque payante {firstPaid.id} ({firstPaid.price})`
			)
		end
	)

	test("QA O1 : plaque « Offert » sans objet pendant le Réveil -> à reprendre (aucun blocage NoSlope)", function()
		Equal(#PadRules.LostGifts({}, 0, 0), 0, "rien d'acheté")
		Equal(#PadRules.LostGifts({ OpenSlope = 1, OpenTBar = 2 }, 1, 1), 0, "piste et téléski présents")
		Equal(table.concat(PadRules.LostGifts({ OpenSlope = 1 }, 0, 0), ","), "OpenSlope", "piste disparue")
		Equal(table.concat(PadRules.LostGifts({ OpenSlope = 1, OpenTBar = 2 }, 0, 1), ","), "OpenSlope")
		Equal(table.concat(PadRules.LostGifts({ OpenSlope = 1, OpenTBar = 2 }, 0, 0), ","), "OpenSlope,OpenTBar")
		Equal(table.concat(PadRules.LostGifts({ OpenSlope = 1, OpenTBar = 2 }, 1, 0), ","), "OpenTBar")
		-- Les deux plaques restent offertes : les reprendre ne coûte rien.
		for _, pad in EconomyProgression.Pads do
			if pad.id == "OpenSlope" or pad.id == "OpenTBar" then
				Equal(pad.price, 0)
			end
		end
	end)

	test("QA m1 / m3 : EconomyRules.PayDecision (0 seulement pour une plaque, prix invalides refusés)", function()
		Equal(EconomyRules.PayDecision(0, "Pad"), "Free", "plaque « Offert »")
		Equal(EconomyRules.PayDecision(0, "Slope"), "Refuse", "0 hors plaque : refusé")
		Equal(EconomyRules.PayDecision(0, "Lift"), "Refuse")
		Equal(EconomyRules.PayDecision(0, "Debug"), "Refuse")
		Equal(EconomyRules.PayDecision(0, nil), "Refuse")
		Equal(EconomyRules.PayDecision(800, "Pad"), "Debit")
		Equal(EconomyRules.PayDecision(1, "Slope"), "Debit")
		Equal(EconomyRules.PayDecision(-1, "Pad"), "Refuse", "négatif")
		Equal(EconomyRules.PayDecision(0 / 0, "Pad"), "Refuse", "NaN")
		Equal(EconomyRules.PayDecision(math.huge, "Pad"), "Refuse", "infini")
		Equal(EconomyRules.PayDecision(1.5, "Pad"), "Refuse", "décimal")
		Equal(EconomyRules.PayDecision("800", "Pad"), "Refuse", "chaîne")
		Equal(EconomyRules.PayDecision(Limits.MaxCents + 1, "Pad"), "Refuse", "au-delà du plafond")
		True(EconomyRules.IsValidPrice(0))
		True(EconomyRules.IsValidPrice(Limits.MaxCents))
		True(not EconomyRules.IsValidPrice(-0.5))
	end)

	test(
		"Config : 19 objectifs (GDD v1.3 §10.5 + V1-2 + V1-3 + V1-4 + DEC-068), primes, identifiants uniques et sauvegardables",
		function()
			-- V1-2 (DEC-066, CONTENU_V1 §3.1, §3.2) : 3e piste 800 €, école 2 500 € ; V1-3 : bar d'altitude 1 400 € ; V1-4 : hôtel 6 000 € (EconomyAlpha.V1).
			local expected = {
				500,
				1_000,
				500, -- BuildRental : DEC-108, ACCUEIL_10_MIN §12 (15 -> 5 €)
				4_000, -- BuildCafe : 30 -> 40 €
				4_000,
				4_000,
				5_000,
				6_000,
				5_000,
				8_000,
				0,
				9_000,
				11_000,
				80_000,
				250_000,
				140_000,
				600_000,
				20_000, -- DEC-068 : Star4
				40_000, -- DEC-068 : Star5
			}
			Equal(#Economy.Objectives, #expected)
			local seen: { [string]: boolean } = {}
			local total = 0
			for index, objective in Economy.Objectives do
				Equal(objective.reward, expected[index], `prime de l'objectif {index}`)
				if objective.gift ~= nil then
					Equal(objective.reward, 0, "récompense objet : aucun argent (DEC-027 point 3)")
				else
					True(isPositiveInteger(objective.reward))
				end
				Nil(seen[objective.id], `identifiant en double : {objective.id}`)
				seen[objective.id] = true
				True(#objective.id <= Limits.ObjectiveIdMaxLength, "identifiant trop long pour la sauvegarde")
				True(string.match(objective.id, "^%a[%w_]*$") ~= nil, "identifiant hors format de sauvegarde")
				True(#objective.text > 0)
				total += objective.reward
			end
			Equal(
				total,
				1_188_000,
				"580,00 € de la phase 3 + 3 300,00 € de la V1 (3e piste, école) + 1 400,00 € du bar + 6 000,00 € de l'hôtel + 600,00 € des étoiles 4 et 5 (DEC-068)"
			)
			Equal(Economy.Objectives[1].id, "TraceSlope", "premier objectif affiché")
			Equal(Economy.Objectives[9].id, "GroomSlope")
			Equal(Economy.Objectives[11].id, "PostcardStation")
			Equal(Economy.Objectives[11].gift, "WelcomeArch")
			Equal(Economy.Objectives[13].id, "Welcome200Skiers")
			Equal(Economy.Objectives[14].id, "ThirdSlope")
			Equal(Economy.Objectives[14].condition, "SlopeCount")
			Equal(Economy.Objectives[14].threshold, 3)
			Equal(Economy.Objectives[15].id, "OpenSkiSchool")
			Equal(Economy.Objectives[15].condition, "SchoolOpen")
			Equal(Economy.Objectives[16].id, "OpenAltBar", "V1-3")
			Equal(Economy.Objectives[16].condition, "AltBarOpen")
			Equal(Economy.Objectives[17].id, "OpenHotel", "V1-4")
			Equal(Economy.Objectives[17].condition, "HotelOpen")
			Equal(Economy.Objectives[18].id, "Star4", "DEC-068")
			Equal(Economy.Objectives[19].id, "Star5", "DEC-068")
		end
	)

	test("Config : seuils présents pour les conditions qui en ont besoin", function()
		local needsThreshold = {
			Reputation = true,
			LiftLevel = true,
			ChocolatesServed = true,
			SkiersWelcomed = true,
			SnowQuality = true,
			StationBeauty = true,
			SlopeCount = true, -- V1-2 : objectif ThirdSlope
		}
		for _, objective in Economy.Objectives do
			if needsThreshold[objective.condition] then
				True(isPositiveInteger(objective.threshold), `{objective.id} : seuil attendu`)
			else
				Nil(objective.threshold, `{objective.id} : pas de seuil`)
			end
		end
		local stars = Economy.Reputation.Stars
		Equal((EconomyRules.GetObjective("Star1") :: any).threshold, stars[1])
		Equal((EconomyRules.GetObjective("Star2") :: any).threshold, stars[2])
		Equal((EconomyRules.GetObjective("Star3") :: any).threshold, stars[3])
		Equal((EconomyRules.GetObjective("Star4") :: any).threshold, stars[4])
		Equal((EconomyRules.GetObjective("Star5") :: any).threshold, stars[5])
	end)

	test("Config D11 / DEC-013 : aucun revenu continu, gains hors ligne à 0", function()
		Equal(Economy.OfflineIncome.Rate, 0)
		Equal(Economy.OfflineIncome.MaxHours, 0)
		Nil((Economy :: any).CommuneIncomePerMinute, "aide de la commune supprimée (D11)")
		Equal(Economy.DemolishRefundPercent, 100)
		Equal(Economy.GiftedRefundPercent, 0)
	end)

	test(
		"Config : le seuil « gros crédit » dépasse tout crédit légitime unique (hors primes et hors ligne)",
		function()
			-- V1-2 : les primes d'objectif (montant de la Config, une fois par sauvegarde) et les gains hors ligne (bornés par
			-- OfflineRules) ne sont pas journalisés « largeCredit » (EconomyService) ; la prime de l'école vaut 2 500 €.
			local largest = Economy.StartingBalance
			largest = math.max(largest, Economy.Lift.Cost + Economy.Lift.Level2Cost) -- remboursement téléski niv. 2
			True(Economy.Guards.LargeCreditCents > largest)
		end
	)

	-- ===== Argent =====

	test("montant valide : entier > 0, fini, <= MaxCents", function()
		True(EconomyRules.IsValidAmount(1))
		True(EconomyRules.IsValidAmount(Limits.MaxCents))
		Equal(EconomyRules.IsValidAmount(0), false, "zéro")
		Equal(EconomyRules.IsValidAmount(-500), false, "négatif")
		Equal(EconomyRules.IsValidAmount(2.5), false, "non entier")
		Equal(EconomyRules.IsValidAmount(0 / 0), false, "NaN")
		Equal(EconomyRules.IsValidAmount(math.huge), false, "infini")
		Equal(EconomyRules.IsValidAmount("500"), false, "chaîne")
		Equal(EconomyRules.IsValidAmount(nil), false, "nil")
		Equal(EconomyRules.IsValidAmount(Limits.MaxCents + 1), false, "au-delà du plafond")
	end)

	test(
		"prix d'achat (plaques « Offert », ACCUEIL_10_MIN §12) : 0 accepté, jamais négatif ni décimal",
		function()
			True(EconomyRules.IsValidPrice(0), "offert")
			True(EconomyRules.IsValidPrice(1))
			True(EconomyRules.IsValidPrice(Limits.MaxCents))
			Equal(EconomyRules.IsValidPrice(-1), false, "négatif")
			Equal(EconomyRules.IsValidPrice(-0.5), false, "négatif décimal")
			Equal(EconomyRules.IsValidPrice(0.5), false, "non entier")
			Equal(EconomyRules.IsValidPrice(0 / 0), false, "NaN")
			Equal(EconomyRules.IsValidPrice(math.huge), false, "infini")
			Equal(EconomyRules.IsValidPrice("0"), false, "chaîne")
			Equal(EconomyRules.IsValidPrice(nil), false, "nil")
			Equal(EconomyRules.IsValidPrice(Limits.MaxCents + 1), false, "au-delà du plafond")
			-- Le MOUVEMENT d'argent reste > 0 : un prix 0 ne débite rien (EconomyService.TryPay ne passe pas par ApplyDebit).
			local ok, balance, refusal = EconomyRules.ApplyDebit(1_000, 0)
			Equal(ok, false)
			Equal(balance, 1_000, "solde inchangé")
			Equal(refusal, "InvalidAmount")
			-- Payé 0 : remboursement 0 à la démolition, et la démolition passe sans aucun crédit.
			Equal(EconomyRules.RefundFor("Slope", 1, 0, false), 0, "piste offerte : rien à rendre")
			Equal(EconomyRules.RefundFor("TBar", 1, 0, false), 0, "téléski offert : rien à rendre")
			local list = { { id = 1, paid = 0 } }
			local credited = 0
			local removed = StationLedger.RemoveThenRefund(list, list[1], 0, function(amount: number): boolean
				credited += amount
				return false -- un crédit appelé ici serait refusé : il ne doit pas l'être
			end)
			True(removed, "retiré sans crédit")
			Equal(#list, 0)
			Equal(credited, 0, "aucun crédit pour un objet offert")
		end
	)

	test("débit refusé si solde insuffisant, solde inchangé (pas de débit partiel)", function()
		local ok, balance, refusal = EconomyRules.ApplyDebit(1_000, 1_001)
		Equal(ok, false)
		Equal(balance, 1_000)
		Equal(refusal, "Insufficient")
		local okZero, balanceZero = EconomyRules.ApplyDebit(0, 1)
		Equal(okZero, false)
		Equal(balanceZero, 0)
	end)

	test("débit exact du solde -> 0 ; montant invalide refusé", function()
		local ok, balance = EconomyRules.ApplyDebit(1_000, 1_000)
		True(ok)
		Equal(balance, 0)
		local okNeg, balanceNeg, refusal = EconomyRules.ApplyDebit(1_000, -500)
		Equal(okNeg, false, "un débit négatif ne crédite pas")
		Equal(balanceNeg, 1_000)
		Equal(refusal, "InvalidAmount")
		local okNaN = EconomyRules.ApplyDebit(1_000, 0 / 0)
		Equal(okNaN, false)
	end)

	test("pas de solde négatif : 200 débits pseudo-aléatoires depuis 180,00 €", function()
		local rng = Random.new(42)
		local balance = Economy.StartingBalance
		local accepted = 0
		for _ = 1, 200 do
			local amount = rng:NextInteger(1, 9_000)
			local ok, newBalance = EconomyRules.ApplyDebit(balance, amount)
			if ok then
				Equal(newBalance, balance - amount)
				accepted += 1
			else
				Equal(newBalance, balance, "refus : solde inchangé")
				True(amount > balance, "refus seulement si insuffisant")
			end
			balance = newBalance
			True(balance >= 0, "solde jamais négatif")
		end
		True(accepted > 0)
	end)

	test("crédit : exact au centime, plafond MaxCents refusé sans modification", function()
		local ok, balance = EconomyRules.ApplyCredit(14_800, 250)
		True(ok)
		Equal(balance, 15_050)
		local okCap, balanceCap, refusal = EconomyRules.ApplyCredit(Limits.MaxCents - 10, 11)
		Equal(okCap, false)
		Equal(balanceCap, Limits.MaxCents - 10)
		Equal(refusal, "Cap")
		local okInvalid = EconomyRules.ApplyCredit(0, 0)
		Equal(okInvalid, false)
	end)

	test("statistiques : seuls clients et primes comptent comme gagnés ; debug jamais compté", function()
		True(EconomyRules.CountsAsEarned("Customer"))
		True(EconomyRules.CountsAsEarned("Objective"))
		True(EconomyRules.CountsAsEarned("StoryFind"), "trouvaille d'Émile (GDD v1.4 §11.3)")
		Equal(EconomyRules.CountsAsEarned("Starting"), false)
		Equal(EconomyRules.CountsAsEarned("Refund"), false)
		Equal(EconomyRules.CountsAsEarned("Debug"), false)
		True(EconomyRules.CountsAsSpent("Building"))
		Equal(EconomyRules.CountsAsSpent("Debug"), false)
	end)

	-- ===== Objectifs =====

	test("objectif : prime versée une seule fois", function()
		local completed: { [string]: number } = {}
		local ok, balance = completeSim(completed, 0, "BuildRental")
		True(ok)
		Equal(balance, 500)
		local again, balanceAgain, refusal = completeSim(completed, balance, "BuildRental")
		Equal(again, false)
		Equal(balanceAgain, 500, "aucune seconde prime")
		Equal(refusal, "AlreadyCompleted")
	end)

	test(
		"objectifs : ordre libre, chacun payé une fois, total 11 880,00 € (V1-2 à V1-4 et DEC-068 comprises)",
		function()
			local completed: { [string]: number } = {}
			local balance = 0
			-- Ordre inverse de l'affichage, puis une seconde passe complète.
			for pass = 1, 2 do
				for index = #Economy.Objectives, 1, -1 do
					local _, newBalance = completeSim(completed, balance, Economy.Objectives[index].id)
					balance = newBalance
				end
				Equal(balance, 1_188_000, `après la passe {pass}`)
			end
			Equal(EconomyRules.CompletedCount(completed), #Economy.Objectives)
			Nil(EconomyRules.CurrentObjective(completed), "tous réussis : plus d'objectif affiché")
		end
	)

	test("objectif inconnu ou mal typé refusé (Unknown)", function()
		local completed: { [string]: number } = {}
		for _, bad in { "Foo", "", 1, true, "traceslope" } :: { any } do
			local possible, refusal = EconomyRules.CanCompleteObjective(completed, bad)
			Equal(possible, false)
			Equal(refusal, "Unknown")
		end
		local possibleNil, refusalNil = EconomyRules.CanCompleteObjective(completed, nil)
		Equal(possibleNil, false)
		Equal(refusalNil, "Unknown")
	end)

	test("objectif affiché : premier non réussi dans l'ordre de la Config", function()
		local completed: { [string]: number } = {}
		Equal((EconomyRules.CurrentObjective(completed) :: any).id, "TraceSlope")
		completed.Star3 = NOW -- réussi hors ordre : ne change pas l'affichage
		Equal((EconomyRules.CurrentObjective(completed) :: any).id, "TraceSlope")
		completed.TraceSlope = NOW
		completed.OpenStation = NOW
		Equal((EconomyRules.CurrentObjective(completed) :: any).id, "BuildRental")
		Equal(EconomyRules.CompletedCount(completed), 3)
		completed.RetiredObjective = NOW
		Equal(EconomyRules.CompletedCount(completed), 3, "identifiant hors Config non compté")
	end)

	-- ===== Revue QA jalon 2 (docs/reports/security-jalon2.md) =====

	test("E2-01 : réentrance pendant le paiement -> AlreadyCompleted, prime versée une seule fois", function()
		local completed: { [string]: number } = {}
		local balance = 0
		local reentrantRefusal: string? = "pas appelé"
		local payments = 0
		local function pay(objective: any): boolean
			payments += 1
			local ok, after = EconomyRules.ApplyCredit(balance, objective.reward)
			balance = after
			-- Écouteur synchrone (comme BalanceChanged) qui rappelle Complete pour le même objectif.
			if payments == 1 then
				local again, refusal = EconomyRules.CompleteObjective(completed, "BuildCafe", NOW, pay)
				Equal(again, false, "l'appel réentrant ne doit pas réussir")
				reentrantRefusal = refusal
			end
			return ok
		end
		local ok = EconomyRules.CompleteObjective(completed, "BuildCafe", NOW, pay)
		True(ok)
		Equal(reentrantRefusal, "AlreadyCompleted")
		Equal(payments, 1, "un seul paiement")
		Equal(balance, 4_000, "40,00 € une seule fois")
		Equal(completed.BuildCafe, NOW)
	end)

	test("E2-01 : paiement refusé -> objectif démarqué (pourra être validé plus tard)", function()
		local completed: { [string]: number } = {}
		local ok, refusal = EconomyRules.CompleteObjective(completed, "Star1", NOW, function()
			return false
		end)
		Equal(ok, false)
		Equal(refusal, "PaymentFailed")
		Nil(completed.Star1, "marquage annulé")
		local _, newBalance = completeSim(completed, Limits.MaxCents - 100, "Star1")
		Equal(newBalance, Limits.MaxCents - 100, "plafond : prime refusée, solde inchangé")
		Nil(completed.Star1)
	end)

	test("E2-04 : Credit public refuse Starting et Objective, accepte Customer, Refund et Debug", function()
		Equal(EconomyRules.IsPublicCreditReason("Starting"), false)
		Equal(EconomyRules.IsPublicCreditReason("Objective"), false)
		Equal(EconomyRules.IsPublicCreditReason("StoryFind"), false, "trouvaille : StoryService seulement")
		True(EconomyRules.IsPublicCreditReason("Customer"))
		True(EconomyRules.IsPublicCreditReason("Refund"))
		True(EconomyRules.IsPublicCreditReason("Debug"))
		Equal(EconomyRules.IsPublicCreditReason("Slope"), false, "raison de débit")
		Equal(EconomyRules.IsPublicCreditReason(nil), false)
		Equal(EconomyRules.IsPublicCreditReason(42), false)
	end)

	-- ===== Jalon 4 : prix de piste, remboursements bornés (E3-04), pourcentages (E3-05) =====

	test("E3-05 : pourcentages de remboursement de la Config dans [0, 100], offert <= payé", function()
		Nil(ConfigChecks.RefundPercents(Economy.DemolishRefundPercent, Economy.GiftedRefundPercent), "Config actuelle")
		Equal(Economy.DemolishRefundPercent, 100, "GDD §5 : démolir rembourse 100 %")
		Equal(Economy.GiftedRefundPercent, 0, "GDD §5 : objet offert : 0 €")
		Nil(ConfigChecks.RefundPercents(0, 0))
		Nil(ConfigChecks.RefundPercents(50, 50))
		True(ConfigChecks.RefundPercents(110, 0) ~= nil, "110 % : argent infini par poser / démolir")
		True(ConfigChecks.RefundPercents(-1, 0) ~= nil, "négatif")
		True(ConfigChecks.RefundPercents(100, 101) ~= nil, "offert > 100 %")
		True(ConfigChecks.RefundPercents(50, 60) ~= nil, "offert > payé")
		True(ConfigChecks.RefundPercents(0 / 0, 0) ~= nil, "NaN")
		True(ConfigChecks.RefundPercents("100", 0) ~= nil, "chaîne")
		True(ConfigChecks.RefundPercents(100, nil) ~= nil, "absent")
	end)

	test("prix de piste : 40 € + 0,10 €/m, arrondi au mètre supérieur (GDD §5)", function()
		Equal(EconomyRules.SlopeCost(150), 5_500, "150 m = 55 €")
		Equal(EconomyRules.SlopeCost(150.0000001), 5_500, "bruit de calcul : pas de mètre en plus")
		Equal(EconomyRules.SlopeCost(150.2), 5_510, "150,2 m -> 151 m")
		Equal(EconomyRules.SlopeCost(250), 6_500, "250 m = 65 € (parcours conseillé)")
		Equal(EconomyRules.SlopeCost(400), 8_000, "400 m = 80 €")
		Equal(EconomyRules.SlopeCost(Economy.Slope.MaxLength), 8_000, "piste la plus longue (pose libre)")
	end)

	test("prix catalogue actuel par genre et niveau (FullPrice)", function()
		Equal(EconomyRules.FullPrice("Rental", 1), Economy.Rental.Cost)
		Equal(EconomyRules.FullPrice("Rental", 2), Economy.Rental.Cost + Economy.Rental.Level2Cost)
		Equal(EconomyRules.FullPrice("Rental", 8), Economy.Rental.Cost + Economy.Rental.Level2Cost, "niveau > définis")
		Equal(EconomyRules.FullPrice("Rental", 0), Economy.Rental.Cost, "niveau < 1 : niveau 1")
		Equal(EconomyRules.FullPrice("Cafe", 2), Economy.Cafe.Cost + Economy.Cafe.Level2Cost)
		Equal(EconomyRules.FullPrice("Tree", 3), Economy.Decor.Tree, "décoration : un seul niveau")
		Equal(EconomyRules.FullPrice("TBar", 1), Economy.Lift.Cost)
		Equal(EconomyRules.FullPrice("TBar", 2), Economy.Lift.Cost + Economy.Lift.Level2Cost)
		Equal(EconomyRules.FullPrice("Slope", 1), 8_000, "piste la plus longue")
		Nil(EconomyRules.FullPrice("Hotel", 1), "genre inconnu")
		Nil(EconomyRules.FullPrice(nil, 1))
	end)

	test(
		"E3-04 + E4-03 + DEC-054 : prix payé maximal = max(plafond historique, prix actuel, plafond calculé)",
		function()
			local ceilings = Economy.RefundCeilings :: any
			-- QA A1 (DEC-172, 2026-12-13) : le plafond des prix de l'échelle compte toujours (drapeau éteint compris).
			local function expected(kind: string, key: string, level: number): number
				return math.max(
					ceilings[key] or 0,
					EconomyRules.FullPrice(kind, level) :: number,
					EconomyRules.PaidCeiling(kind, level) :: number,
					EconomyRules.MultPaidCeiling(kind, level) or 0
				)
			end
			Equal(EconomyRules.MaxPaid("Rental", 1), expected("Rental", "Rental", 1), "borne du genre au niveau 1")
			Equal(EconomyRules.MaxPaid("Rental", 2), expected("Rental", "Rental", 2))
			True(
				(EconomyRules.MaxPaid("Rental", 2) :: number) > (EconomyRules.MaxPaid("Rental", 1) :: number),
				"DEC-054 : le niveau 2 ouvre son prix et la ligne Gear (minLevel 2)"
			)
			Equal(EconomyRules.MaxPaid("Cafe", 2), expected("Cafe", "Cafe", 2))
			Equal(EconomyRules.MaxPaid("Tree", 3), expected("Tree", "Tree", 3))
			Equal(EconomyRules.MaxPaid("Bench", 1), expected("Bench", "Bench", 1))
			Equal(EconomyRules.MaxPaid("Lamp", 1), expected("Lamp", "Lamp", 1))
			Equal(
				EconomyRules.MaxPaid("TBar", 1),
				expected("TBar", "Lift", 1),
				"téléski sauvegardé TBar -> clé Lift"
			)
			Equal(EconomyRules.MaxPaid("TBar", 2), expected("TBar", "Lift", 2))
			Equal(EconomyRules.MaxPaid("Slope", 1), expected("Slope", "Slope", 1))
			-- Le plafond historique reste un plancher (E4-03 : il ne peut que monter).
			for kind, key in { Rental = "Rental", Cafe = "Cafe", TBar = "Lift", Slope = "Slope" } do
				True((EconomyRules.MaxPaid(kind, 1) :: number) >= ceilings[key], `{kind} : borne >= plafond historique`)
			end
			-- Phase 3 : chaque décoration du kit a son plafond ; le repère offert n'en a pas (remboursement 0 €).
			for kind in Economy.Decor do
				Equal(EconomyRules.MaxPaid(kind, 1), expected(kind, kind, 1), `{kind} : borne du genre`)
			end
			Equal(EconomyRules.MaxPaid("WelcomeArch", 1), 0, "repère offert : borne 0")
			Equal(EconomyRules.RefundFor("WelcomeArch", 1, 50_000, true), 0, "repère offert : remboursé 0 €")
			Nil(EconomyRules.MaxPaid("Hotel", 1), "genre inconnu")
			Nil(EconomyRules.MaxPaid(nil, 1))
			local topLevels: { [string]: number } =
				{ Rental = 2, Cafe = 2, Tree = 1, Bench = 1, Lamp = 1, TBar = 2, Slope = 1 }
			for kind, level in topLevels do
				True(
					(EconomyRules.MaxPaid(kind, level) :: number) >= (EconomyRules.FullPrice(kind, level) :: number),
					`{kind} : borne >= prix complet actuel`
				)
			end
		end
	)

	test("E4-03 : plafonds historiques figés (ils ne peuvent que monter) et contrôlés au chargement", function()
		-- Valeurs validées (GDD v1.2 §6). Si ce test échoue parce qu'un plafond a BAISSÉ : interdit (règle E4-03).
		-- Un plafond qui MONTE est permis : relever alors le minimum ci-dessous.
		local minimums: { [string]: number } =
			{ Slope = 8_000, Lift = 25_000, Rental = 16_500, Cafe = 20_000, Tree = 300, Bench = 500, Lamp = 800 }
		local ceilings = Economy.RefundCeilings :: any
		for kind, minimum in minimums do
			True(typeof(ceilings[kind]) == "number" and ceilings[kind] >= minimum, `{kind} : plafond >= {minimum}`)
		end
		local full: { [string]: number } = {
			Slope = EconomyRules.SlopeCost(Economy.Slope.MaxLength),
			Lift = Economy.Lift.Cost + Economy.Lift.Level2Cost,
			Rental = Economy.Rental.Cost + Economy.Rental.Level2Cost,
			Cafe = Economy.Cafe.Cost + Economy.Cafe.Level2Cost,
			Tree = Economy.Decor.Tree,
			Bench = Economy.Decor.Bench,
			Lamp = Economy.Decor.Lamp,
		}
		Nil(ConfigChecks.RefundCeilings(ceilings, full), "Config actuelle")
		True(ConfigChecks.RefundCeilings({ Slope = 8_000 }, { Slope = 9_000 }) ~= nil, "plafond < prix complet")
		True(ConfigChecks.RefundCeilings({}, { Lift = 25_000 }) ~= nil, "plafond absent")
		True(ConfigChecks.RefundCeilings({ Lift = 0 / 0 }, { Lift = 1 }) ~= nil, "NaN")
		True(ConfigChecks.RefundCeilings({ Lift = 2.5 }, { Lift = 1 }) ~= nil, "non entier")
		True(ConfigChecks.RefundCeilings({ Lift = "25000" }, { Lift = 1 }) ~= nil, "chaîne")
		Nil(ConfigChecks.RefundCeilings({ Lift = 30_000 }, { Lift = 25_000 }), "plafond au-dessus : permis")
	end)

	test("E4-03 (GDD §8 critère 10) : après une baisse de prix, le prix payé reste remboursé en entier", function()
		-- Objet posé à 100 € (paid = 10 000), plafond historique 100 €, prix baissé à 80 € dans la Config.
		local bound = EconomyRules.RefundBound(10_000, 8_000)
		Equal(bound, 10_000, "la borne ne suit pas la baisse")
		local kept, corrected = EconomyRules.ClampToBound(10_000, bound)
		Equal(kept, 10_000, "démolir -> +100,00 €")
		Equal(corrected, false, "aucune anomalie paidClamped")
		Equal(EconomyRules.RefundBound(10_000, 12_000), 12_000, "hausse au-delà du plafond : prix actuel")
		Equal(EconomyRules.RefundBound(nil, 8_000), 8_000, "sans plafond : prix actuel")
		local clipped, clippedFlag = EconomyRules.ClampToBound(999_999, bound)
		Equal(clipped, 10_000, "sauvegarde corrompue : bornée")
		Equal(clippedFlag, true)
		local nan, nanFlag = EconomyRules.ClampToBound(0 / 0, bound)
		Equal(nan, 0)
		Equal(nanFlag, true)
	end)

	test("E5-02 : l'instantané des visiteurs tient dans un UnreliableRemoteEvent", function()
		Nil(ConfigChecks.SnapshotSize(Economy.Visitors.MaxSimulated, 13, 6, 900), "Config actuelle (253 octets)")
		Nil(ConfigChecks.SnapshotSize(147, 13, 6, 900), "147 visiteurs : 895 octets")
		True(ConfigChecks.SnapshotSize(148, 13, 6, 900) ~= nil, "148 visiteurs : 901 octets, jeté par Roblox")
		True(ConfigChecks.SnapshotSize(0, 13, 6, 900) ~= nil, "zéro")
		True(ConfigChecks.SnapshotSize(0 / 0, 13, 6, 900) ~= nil, "NaN")
	end)

	test("E3-04 : remboursement d'un prix payé corrompu borné au catalogue", function()
		Equal(
			EconomyRules.RefundFor("Bench", 1, 10_000_000, false),
			Economy.Decor.Bench,
			"banc à 100 000 € -> 5 €"
		)
		Equal(EconomyRules.RefundFor("Slope", 1, Limits.MaxCents, false), 8_000, "piste -> 80 € au plus")
		-- DEC-054 : la borne du téléski niv. 1 = pose + toutes ses pastilles (593,60 € aujourd'hui), jamais sous le
		-- plafond historique de 250 € ; un prix payé corrompu au-delà est ramené à la borne.
		local tbarBound = EconomyRules.MaxPaid("TBar", 1) :: number
		True(tbarBound >= Economy.RefundCeilings.Lift and tbarBound < Limits.MaxCents, "borne du téléski")
		Equal(EconomyRules.RefundFor("TBar", 1, Limits.MaxCents, false), tbarBound, "téléski corrompu -> borne")
		Equal(EconomyRules.RefundFor("Cafe", 1, 7_000, false), 7_000, "prix payé légitime inférieur : gardé")
		Equal(EconomyRules.RefundFor("Cafe", 1, -50, false), 0, "négatif -> 0")
		Equal(EconomyRules.RefundFor("Cafe", 1, 0 / 0, false), 0, "NaN -> 0")
		Equal(EconomyRules.RefundFor("Cafe", 1, Economy.Cafe.Cost, true), 0, "offert -> 0")
		Equal(EconomyRules.RefundFor("Hotel", 1, 5_000, false), 0, "genre inconnu -> 0")
		local fixed, corrected = EconomyRules.ClampPaid("Lamp", 1, 999_999)
		Equal(fixed, Economy.RefundCeilings.Lamp)
		Equal(corrected, true)
		local same, untouched = EconomyRules.ClampPaid("Lamp", 1, Economy.Decor.Lamp)
		Equal(same, Economy.Decor.Lamp)
		Equal(untouched, false)
	end)

	-- ===== Affichage =====

	test("Format.Money : euros entiers depuis DEC-126 (1 unité stockée = 1 €, plus de centimes)", function()
		Equal(Format.MoneyExact(18_000), "18 000 €")
		Equal(Format.MoneyExact(14_800), "14 800 €")
		Equal(Format.MoneyExact(250), "250 €")
		Equal(Format.MoneyExact(5), "5 €")
		Equal(Format.MoneyExact(0), "0 €")
		Equal(Format.MoneyExact(1_245_050), "1 245 050 €")
		Equal(Format.MoneyExact(100_000_000), "100 000 000 €", "MoneyExact n'abrège jamais")
		Equal(Format.MoneyExact(-300), "-300 €")
		Equal(Format.MoneyExact(0 / 0), "? €")
	end)

	-- ===== Attribut ObjectivesDone (journal de l'histoire, PHASE3_UI_HISTOIRE §7 point 7) =====

	test("ObjectivesDone : réussis dans l'ordre de la Config, exact dans le désordre, lecture méfiante", function()
		Equal(EconomyRules.CompletedList({}), "")
		local first, third = Economy.Objectives[1].id, Economy.Objectives[3].id
		-- Réussis dans le désordre (3e avant le 1er) et un identifiant retiré de la Config conservé en sauvegarde.
		local completed = { [third] = NOW, [first] = NOW + 5, OldRemovedObjective = NOW }
		local text = EconomyRules.CompletedList(completed)
		Equal(text, `{first},{third}`, "ordre de la Config, identifiant inconnu ignoré")
		local parsed = EconomyRules.ParseCompletedList(text)
		True(parsed[first] and parsed[third], "les deux réussis")
		Nil(parsed[Economy.Objectives[2].id], "le 2e n'est pas réussi alors que le 3e l'est")
		local all: { [string]: number } = {}
		for _, objective in Economy.Objectives do
			all[objective.id] = NOW
		end
		local full = EconomyRules.CompletedList(all)
		True(#full <= 200_000, "attribut de taille raisonnable")
		local count = 0
		for _ in EconomyRules.ParseCompletedList(full) do
			count += 1
		end
		Equal(count, #Economy.Objectives)
		Nil(next(EconomyRules.ParseCompletedList(nil)), "nil")
		for _, garbage in { 42, "", ",,,", "Inconnu,TraceSlope2", string.rep("x", 5000) } :: { any } do
			Nil(next(EconomyRules.ParseCompletedList(garbage)), tostring(garbage))
		end
		True(EconomyRules.ParseCompletedList(`,{first},,Inconnu`)[first], "séparateurs vides tolérés")
	end)
	test(
		"m-1 : l'argent d'un achat Robux (Pack) est écrêté au plafond, jamais refusé (courbe A comprise)",
		function()
			Equal(EconomyRules.ClipsAtCap("Pack"), true)
			-- QA A2 (DEC-172, 2026-12-13) : la recette client est rognée au plafond, plus refusée en entier.
			Equal(EconomyRules.ClipsAtCap("Customer"), true)
			for _, reason in { "Quest", "Vip", "Offline", "Refund", "Debug", "DailyGift" } :: { any } do
				Equal(EconomyRules.ClipsAtCap(reason), false, reason)
			end
			Equal(EconomyRules.CountsAsEarned("Pack"), false, "Pack : ni recette ni prime (classement, garde earnRate)")
			-- Sous le plafond : tout passe.
			local balance, credited, clipped = EconomyRules.ClipCredit(1_000, 500)
			Equal(balance, 1_500)
			Equal(credited, 500)
			Equal(clipped, false)
			-- Près du plafond : écrêté au plafond, jamais au-delà.
			balance, credited, clipped = EconomyRules.ClipCredit(Limits.MaxCents - 100, 50_000)
			Equal(balance, Limits.MaxCents)
			Equal(credited, 100)
			Equal(clipped, true)
			-- Au plafond : rien n'est crédité, mais le crédit n'est pas « refusé ».
			balance, credited, clipped = EconomyRules.ClipCredit(Limits.MaxCents, 50_000)
			Equal(balance, Limits.MaxCents)
			Equal(credited, 0)
			Equal(clipped, true)
			-- Montant invalide : rien.
			balance, credited = EconomyRules.ClipCredit(1_000, 0 / 0)
			Equal(balance, 1_000)
			Equal(credited, 0)
			-- ApplyCredit (chemin des autres raisons) refuse toujours au-delà du plafond.
			local ok = EconomyRules.ApplyCredit(Limits.MaxCents - 100, 50_000)
			Equal(ok, false)
		end
	)
end
