--!strict
-- WarmStart.spec : retour sur sa station (demande du créateur, 2026-12-12) : station peuplée au retour, nouveau profil vide, aucun crédit d'argent à l'apparition (forfait jamais repayé), plafonds respectés, guichet vide (VisitorRules.ShouldWarmStart, VisitorRules.WarmStart). Propriétaire : lead-luau-developer.
-- Pur (aucun service) : environnements du guichet construits à la main, comme AutoShare.spec.
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Config.Economy)
local SnowRules = require(Shared.Utilities.SnowRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local S = VisitorTypes.Stages
local PASS = Economy.Prices.LiftPass
local SLOPE_METERS = 315.8

-- Station ouverte : téléski, piste, location et café ; guichet tenu par `staff` clients/min (0 = personne).
local function stationEnv(staff: number, overrides: { [string]: any }?): VisitorTypes.StationEnv
	local counter: { [string]: any } = {
		arrivalsPerMinute = 20,
		staffPerMinute = staff,
		patienceSeconds = if staff > 0 then 60 else 0,
		pauseAt = if staff > 0 then nil else 12,
		spendMultiplier = 1,
		rentalPrice = 300,
		liftPerMinute = 60,
	}
	for key, value in overrides or {} do
		counter[key] = value
	end
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = SLOPE_METERS
	env.rentalLevel = 1
	env.cafeLevel = 1
	env.snow = SnowRules.Fresh(SLOPE_METERS)
	env.counter = counter :: any
	return env
end

local function countStages(state: VisitorTypes.SimState, stages: { number }): number
	local count = 0
	for _, visitor in state.visitors do
		if table.find(stages, visitor.stage) ~= nil then
			count += 1
		end
	end
	return count
end

-- Aucun client gardé ne doit encore payer son forfait : ni marcheur, ni file du guichet, ni location, ni demi-tour.
local function noneBeforePass(state: VisitorTypes.SimState, label: string)
	Equal(countStages(state, { S.WalkIn, S.TicketQueue, S.RentalQueue, S.Renting, S.LeaveLost }), 0, label)
	Equal(VisitorRules.CounterWalkers(state), 0, `{label} : aucun marcheur agrégé`)
	Equal(#state.ticketQueue, 0, `{label} : file du guichet vide`)
end

return function(test: TestKit.TestFn)
	test("ShouldWarmStart : profil qui revient seulement, dans la fenêtre, valeurs invalides refusées", function()
		True(VisitorRules.ShouldWarmStart(1, 0), "a déjà accueilli un skieur")
		True(VisitorRules.ShouldWarmStart(5000, VisitorRules.WarmStartWindow), "fin de la fenêtre comprise")
		True(not VisitorRules.ShouldWarmStart(0, 0), "nouveau profil : vide")
		True(not VisitorRules.ShouldWarmStart(5000, VisitorRules.WarmStartWindow + 1), "fenêtre passée")
		True(not VisitorRules.ShouldWarmStart(5000, -1), "horloge négative")
		True(not VisitorRules.ShouldWarmStart(0 / 0, 0), "NaN")
		True(not VisitorRules.ShouldWarmStart("12", 0), "pas un nombre")
		True(not VisitorRules.ShouldWarmStart(5000, 0 / 0), "session NaN")
	end)

	test(
		"Retour : station peuplée (remontée, piste), réputation et étoiles inchangées, débit affiché",
		function()
			local env = stationEnv(30)
			local state = VisitorRules.NewState(60, 1)
			VisitorRules.SetArrivalDebt(state, 7)
			local placed = VisitorRules.WarmStart(state, env)
			True(placed > 0, "des skieurs simulés")
			Equal(placed, #state.visitors)
			True(countStages(state, { S.LiftQueue, S.Lift, S.Descent }) > 0, "sur la remontée et la piste")
			Equal(state.reputation, 60, "réputation inchangée")
			Equal(state.stars, 1, "étoiles inchangées")
			Equal(VisitorRules.ArrivalDebt(state), 7, "dette du car d'Émile gardée")
			True(VisitorRules.Present(state) >= placed, "présents affichés")
			-- 20 arrivées/min, guichet à 30/min : ~20 clients encaissés sur la dernière minute, au moins le forfait chacun.
			True(VisitorRules.IncomePerMinute(state) >= 15 * PASS, "compteur €/s au régime tout de suite")
			noneBeforePass(state, "retour")
		end
	)

	test("Nouveau profil : vide ; station fermée : rien ; jamais deux fois", function()
		True(not VisitorRules.ShouldWarmStart(0, 0), "nouveau profil")
		local empty = VisitorRules.NewState(50, 0)
		Equal(#empty.visitors, 0)
		Equal(VisitorRules.IncomePerMinute(empty), 0, "nouveau profil : compteur à 0 comme avant")
		local closed = stationEnv(30)
		closed.open = false
		local state = VisitorRules.NewState(50, 0)
		Equal(VisitorRules.WarmStart(state, closed), 0, "station fermée")
		Equal(#state.visitors, 0)
		Equal(state.tick, 0, "aucun pas simulé")
		local liftClosed = stationEnv(30)
		liftClosed.liftClosed = true
		Equal(VisitorRules.WarmStart(state, liftClosed), 0, "téléski pas encore accordé")
		local env = stationEnv(30)
		True(VisitorRules.WarmStart(state, env) > 0)
		local tick = state.tick
		Equal(VisitorRules.WarmStart(state, env), 0, "déjà peuplée")
		Equal(state.tick, tick, "aucun pas de plus")
	end)

	test("Aucun crédit à l'apparition : forfait jamais repayé, seules les dépenses à venir", function()
		local env = stationEnv(30)
		local state = VisitorRules.NewState(60, 1)
		True(VisitorRules.WarmStart(state, env) > 0)
		-- Les nouveaux arrivants marchent 20 s avant le guichet : sur 15 pas, tout argent vient des skieurs posés.
		local report = VisitorRules.NewReport()
		for _ = 1, 15 do
			VisitorRules.Step(state, env, report)
		end
		Equal(report.passes, 0, "aucun forfait payé")
		Equal(report.rentals, 0, "aucune location payée")
		Equal(report.servedStaff, 0, "personne encaissé")
		Equal(report.autoCents or 0, 0, "aucune part au guichet")
		Equal(report.earned, report.cocoaCents, "seulement le café (dépense à venir)")
	end)

	test("Plafond : skieurs simulés <= maxSimulated, aucun marcheur, agrégés présents", function()
		local env = stationEnv(240, { arrivalsPerMinute = 120 })
		env.maxSimulated = 8
		local state = VisitorRules.NewState(60, 1)
		local placed = VisitorRules.WarmStart(state, env)
		True(placed > 0 and placed <= 8, "plafond simulé")
		True(VisitorRules.Present(state) > placed, "au-delà : agrégés (présents, jamais simulés)")
		noneBeforePass(state, "plafond")
		-- Réchauffage borné.
		local long = VisitorRules.NewState(60, 1)
		VisitorRules.WarmStart(long, stationEnv(30), 1e9)
		True(long.tick <= 600, "au plus 600 pas")
		local nan = VisitorRules.NewState(60, 1)
		VisitorRules.WarmStart(nan, stationEnv(30), 0 / 0)
		Equal(nan.tick, VisitorRules.WarmStartSteps, "NaN : valeur par défaut")
	end)

	test("Avant la 1re embauche : skieurs posés, guichet vide, environnement intact", function()
		local env = stationEnv(0)
		local snowBefore = table.clone(env.snow)
		local state = VisitorRules.NewState(60, 1)
		local placed = VisitorRules.WarmStart(state, env)
		True(placed > 0, "le guichet a été tenu pendant le réchauffage")
		noneBeforePass(state, "avant Léa")
		local counter = env.counter :: VisitorTypes.CounterEnv
		Equal(counter.staffPerMinute, 0, "environnement réel non modifié")
		for index, quality in snowBefore do
			Equal(env.snow[index], quality, `neige du tronçon {index} non usée`)
		end
		-- Dameuse en route au retour : réchauffage remontées en marche, environnement réel intact.
		local groomed = stationEnv(30)
		groomed.liftsPaused = true
		True(VisitorRules.WarmStart(VisitorRules.NewState(60, 1), groomed) > 0)
		Equal(groomed.liftsPaused, true)
	end)
end
