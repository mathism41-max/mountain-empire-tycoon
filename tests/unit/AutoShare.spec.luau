--!strict
-- AutoShare.spec : DEC-163, part automatique au guichet (Config/EconomyNewStart.AutoShare, NOUVEAU_DEBUT_ECONOMIE §13) : validation (NewStartRules.AutoShare), part versée à l'arrivée et reste à l'encaissement (VisitorRules), file plafonnée avant Léa (queueCap), compteur par minute, garde earnRate, conseil de Marcel (MarcelRules N11). Propriétaire : lead-luau-developer.
-- Pur (aucun service) : les environnements du guichet sont construits à la main, comme RefonteB2.spec. Lancé avec
-- l'ancien début forcé par RunAll : rien ici ne lit le drapeau NewStart (part passée explicitement).
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Config.Economy)
local EconomyNewStart = require(Shared.Config.EconomyNewStart)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local MarcelRules = require(Shared.Utilities.MarcelRules)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local PASS = Economy.Prices.LiftPass
local RENTAL = 300
local QUEUE_MAX = 12

local function stationEnv(counter: VisitorTypes.CounterEnv?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = counter
	return env
end

-- Guichet avant Léa : sans `auto`, comportement d'avant (pause à 12) ; avec, part automatique et file plafonnée.
local function counterEnv(auto: number?, overrides: { [string]: any }?): VisitorTypes.CounterEnv
	local value: { [string]: any } = {
		arrivalsPerMinute = 0,
		staffPerMinute = 0,
		patienceSeconds = 0,
		pauseAt = if auto == nil then QUEUE_MAX else nil,
		autoShare = auto,
		queueCap = if auto == nil then nil else QUEUE_MAX,
		spendMultiplier = 1,
		rentalPrice = RENTAL,
	}
	for key, item in overrides or {} do
		value[key] = item
	end
	return value :: any
end

local function run(state: VisitorTypes.SimState, env: VisitorTypes.StationEnv, steps: number): VisitorTypes.StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	return report
end

-- Un client équipé (forfait seul) arrive au guichet au 1er pas.
local function oneClient(env: VisitorTypes.StationEnv): (VisitorTypes.SimState, VisitorTypes.StepReport)
	local state = VisitorRules.NewState(50, 0)
	Equal(VisitorRules.AddOpeningSkiers(state, { 1 }), 1)
	local report = run(state, env, 1)
	Equal(#state.ticketQueue, 1, "le client est dans la file du guichet")
	return state, report
end

local function marcelInput(now: number, overrides: { [string]: any }?): MarcelRules.Input
	local input: { [string]: any } = {
		now = now,
		blocked = false,
		awakening = true,
		openingDone = true,
		padsBought = 0,
		affordable = false,
		leaHired = false,
		leaPadVisible = false,
		queue = 2,
		frontWait = 30,
		staffed = false,
		newStart = true,
		padsVisible = {},
		welcomeOver = true,
		autoShare = true,
	}
	for key, value in overrides or {} do
		input[key] = value
	end
	return input :: any
end

return function(test: TestKit.TestFn)
	test("NewStartRules.AutoShare : drapeau, valeur de la Config, valeurs invalides", function()
		local config = (EconomyNewStart :: any).AutoShare
		True(typeof(config) == "number" and config >= 0.3 and config <= 0.4, "Config : fourchette du créateur")
		Equal(NewStartRules.AutoShare(true), config, "drapeau allumé : la Config")
		Nil(NewStartRules.AutoShare(false), "drapeau éteint : comportement d'avant")
		Equal(NewStartRules.AutoShare(true, 0), 0)
		Equal(NewStartRules.AutoShare(true, 1), 1)
		Nil(NewStartRules.AutoShare(true, 0 / 0), "NaN")
		Nil(NewStartRules.AutoShare(true, -0.1), "négatif")
		Nil(NewStartRules.AutoShare(true, 1.5), "plus que tout")
		Nil(NewStartRules.AutoShare(true, "0.4"), "pas un nombre")
		Nil(NewStartRules.AutoShare(true, math.huge), "infini")
	end)

	test("Client non servi : 40 % à l'arrivée, crédité tout de suite et compté par minute", function()
		local env = stationEnv(counterEnv(0.4))
		local state, report = oneClient(env)
		local auto = math.floor(0.4 * PASS + 0.5)
		Equal(VisitorRules.AutoPaid(env, false), auto)
		Equal(report.autoCents, auto, "part automatique")
		Equal(report.earned, auto, "créditée dans la recette du pas (« Customer »)")
		Equal(state.ticketQueue[1].autoPaid, auto, "gardée sur le client")
		Equal(VisitorRules.IncomePerMinute(state), auto, "compteur : l'argent réellement versé")
		-- Coup de pouce et Fête : par spendMultiplier, comme TicketPrice.
		local boosted = stationEnv(counterEnv(0.4, { spendMultiplier = 2 }))
		Equal(VisitorRules.AutoPaid(boosted, true), math.floor(0.4 * (PASS + RENTAL) * 2 + 0.5))
	end)

	test("Encaissement : le reste seulement, aucun double compte (joueur)", function()
		local env = stationEnv(counterEnv(0.4))
		local state, first = oneClient(env)
		local serve = VisitorRules.NewReport()
		local rest = VisitorRules.ServeTicket(state, env, serve)
		Equal(rest, PASS - (first.autoCents or 0), "reste = recette − part")
		Equal((first.autoCents or 0) + (rest or 0), PASS, "le client paie exactement sa recette")
		Equal(serve.passes, 1)
		Equal(VisitorRules.IncomePerMinute(state), PASS, "servir fait monter le compteur du reste")
		Nil(VisitorRules.ServeTicket(state, env, serve), "plus personne")
		-- Drapeau éteint (aucune part) : tout au service, compteur d'avant (client compté à son arrivée, DEC-162).
		local oldEnv = stationEnv(counterEnv(nil))
		local old, oldFirst = oneClient(oldEnv)
		Equal(oldFirst.earned, 0, "avant : rien à l'arrivée")
		Equal(oldFirst.autoCents, 0)
		Equal(VisitorRules.IncomePerMinute(old), PASS, "avant : compté à l'arrivée")
		Equal(VisitorRules.ServeTicket(old, oldEnv, VisitorRules.NewReport()), PASS, "avant : tout au service")
		Equal(VisitorRules.IncomePerMinute(old), PASS, "avant : jamais deux fois")
	end)

	test("Avant Léa : plus de pause, file plafonnée à 12, le plus ancien part skier avec sa part", function()
		local env = stationEnv(counterEnv(0.4, { arrivalsPerMinute = 60 }))
		local state = VisitorRules.NewState(50, 0)
		local report = VisitorRules.NewReport()
		for _ = 1, 180 do
			VisitorRules.Step(state, env, report)
			True(#state.ticketQueue <= QUEUE_MAX, "file jamais au-delà de 12")
		end
		True(report.arrivals >= 170, `arrivées jamais en pause ({report.arrivals})`)
		True((report.autoLeft or 0) > 100, `clients partis skier sans service ({report.autoLeft})`)
		Equal(report.counterLeft, 0, "ni counterLeft")
		Equal(report.lost, 0, "ni LostVisitor")
		Equal(report.passes, 0, "aucun encaissement")
		Equal(report.earned, report.autoCents, "seule la part automatique est versée")
		-- Les clients partis skier finissent leur journée comme des clients servis (satisfaction normale).
		local later = run(state, stationEnv(counterEnv(0.4, { arrivalsPerMinute = 0 })), 900)
		True(later.departures > 0, "départs normaux")
		Equal(later.lost, 0, "aucun départ « perdu » (satisfaction LostVisitor)")
		Equal(later.counterLeft, 0)
		-- Avant DEC-163 (pause à 12) : les arrivées s'arrêtent, rien n'est versé.
		local oldState = VisitorRules.NewState(50, 0)
		local old = run(oldState, stationEnv(counterEnv(nil, { arrivalsPerMinute = 60 })), 180)
		True(old.arrivals <= QUEUE_MAX + 1, `avant : arrivées en pause ({old.arrivals})`)
		Equal(old.earned, 0, "avant : rien sans service")
	end)

	test("Compteur par minute = argent versé ; un client parti sans service n'est pas décompté", function()
		local env = stationEnv(counterEnv(0.4, { arrivalsPerMinute = 30 }))
		local state = VisitorRules.NewState(50, 0)
		run(state, env, 240)
		local window = run(state, env, VisitorRules.IncomeWindow)
		True((window.autoLeft or 0) > 0, "des clients partent sans service dans la fenêtre")
		Equal(VisitorRules.IncomePerMinute(state), window.earned, "compteur = recette versée sur 60 s")
		Equal(window.earned, window.autoCents, "aucun reste sans service")
	end)

	test("Après Léa : elle encaisse le reste, tout est payé", function()
		local counter = counterEnv(0.4, { arrivalsPerMinute = 30, staffPerMinute = 120, patienceSeconds = 60 })
		counter.queueCap = nil -- Léa embauchée : plus de plafond (VisitorService)
		local env = stationEnv(counter)
		local state = VisitorRules.NewState(50, 0)
		local report = run(state, env, 300)
		True(report.servedStaff > 50, `Léa encaisse ({report.servedStaff})`)
		Equal(report.counterLeft, 0, "personne ne part sans le reste")
		Equal(report.autoLeft or 0, 0, "pas de file plafonnée après Léa")
		local waiting = 0
		for _, visitor in state.ticketQueue do
			waiting += visitor.autoPaid or 0
		end
		Equal(
			report.earned,
			report.passes * PASS + report.rentals * RENTAL + waiting,
			"recette = prix plein des clients encaissés + parts de ceux qui attendent encore"
		)
		Equal(report.staffCents, report.earned - (report.autoCents or 0), "Léa verse le reste, la part est déjà là")
	end)

	test("Part invalide (NaN, > 1) : comportement d'avant, à l'identique", function()
		local function scenario(counter: VisitorTypes.CounterEnv): (VisitorTypes.StepReport, number, number)
			local env = stationEnv(counter)
			local state = VisitorRules.NewState(50, 0)
			local report = VisitorRules.NewReport()
			local hand = 0
			for step = 1, 240 do
				VisitorRules.Step(state, env, report)
				if step % 3 == 0 then
					hand += VisitorRules.ServeTicket(state, env, report) or 0
				end
			end
			return report, hand, VisitorRules.IncomePerMinute(state)
		end
		local base, baseHand, baseIncome = scenario(counterEnv(nil, { arrivalsPerMinute = 30 }))
		for _, bad in { 0 / 0, 1.5, -1 } do
			local report, hand, income =
				scenario(counterEnv(nil, { arrivalsPerMinute = 30, autoShare = bad, queueCap = QUEUE_MAX }))
			Equal(report.arrivals, base.arrivals, "arrivées (pause à 12 gardée)")
			Equal(report.earned, base.earned)
			Equal(hand, baseHand, "encaissements à la main")
			Equal(income, baseIncome, "compteur par minute")
			Equal(report.autoCents, 0)
			Equal(report.autoLeft, 0)
		end
	end)

	test("Garde earnRate : pas déclenchée (joueur qui sert tout, coup de pouce ×2, arrivées fortes)", function()
		local threshold = EconomyRules.EarnRateThresholdCents({
			level = 1,
			treeShare = 0,
			spendMultiplier = 2,
			night = false,
			rush = false,
			bus = false,
		})
		for _, auto in { 0.4, 1 } do
			local env = stationEnv(counterEnv(auto, { arrivalsPerMinute = 40, spendMultiplier = 2 }))
			local state = VisitorRules.NewState(50, 0)
			local ring = table.create(60, 0)
			local sum, peak, total, served = 0, 0, 0, 0
			for step = 1, 600 do
				local report = VisitorRules.NewReport()
				VisitorRules.Step(state, env, report)
				local credited = report.earned
				-- À la main : au plus un client toutes les 2,5 s (WelcomeRules.HandServeSeconds) ; ici toutes les 3 s.
				if step % 3 == 0 then
					local rest = VisitorRules.ServeTicket(state, env, report)
					if rest then
						credited += rest
						served += 1
					end
				end
				local slot = step % 60 + 1
				sum += credited - ring[slot]
				ring[slot] = credited
				peak = math.max(peak, sum)
				total += credited
			end
			True(served > 150, `le joueur sert ({served})`)
			True(peak < threshold, `part {auto} : pic {peak} sur 60 s < seuil {threshold}`)
			True(total > 0)
		end
	end)

	test(
		"Marcel N11 : 60 s sans client servi, une fois puis toutes les 3 min ; jamais sans part ni après Léa",
		function()
			local memory = MarcelRules.NewMemory(0, 0)
			memory.said.N1 = true
			memory.said.N4 = true
			memory.welcomeOverAtStart = true
			memory.lastAt = 0
			True(MarcelRules.Next(marcelInput(30), memory) ~= "N11", "30 s seulement")
			Equal(MarcelRules.Next(marcelInput(61), memory), "N11", "60 s sans servir, des clients attendent")
			True(MarcelRules.Next(marcelInput(90), memory) ~= "N11", "pas deux fois de suite")
			True(MarcelRules.Next(marcelInput(150), memory) ~= "N11", "pas avant 3 min")
			Equal(MarcelRules.Next(marcelInput(245), memory), "N11", "3 min après")
			-- Servi récemment : rien.
			local served = MarcelRules.NewMemory(0, 0)
			served.said.N1, served.said.N4, served.welcomeOverAtStart = true, true, true
			True(MarcelRules.Next(marcelInput(100, { lastServedAt = 70 }), served) ~= "N11", "servi il y a 30 s")
			Equal(MarcelRules.Next(marcelInput(131, { lastServedAt = 70 }), served), "N11", "servi il y a 61 s")
			-- Sans part automatique, après Léa, file vide, client qui vient d'arriver : jamais.
			local function never(overrides: { [string]: any })
				local fresh = MarcelRules.NewMemory(0, 0)
				fresh.said.N1, fresh.said.N4, fresh.welcomeOverAtStart = true, true, true
				True(MarcelRules.Next(marcelInput(100, overrides), fresh) ~= "N11")
			end
			never({ autoShare = false })
			never({ leaHired = true })
			never({ queue = 0, frontWait = 0 })
			never({ frontWait = 5 })
		end
	)
end
