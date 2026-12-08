--!strict
-- Visitor.spec : tests de la simulation des visiteurs (VisitorRules : arrivées, location, forfait, téléski, descentes, café, satisfaction, réputation, étoiles, objectifs, revenus, plafond) et de l'instantané répliqué (VisitorCodec, sélection des figurants). Propriétaire : lead-luau-developer.
-- Station de référence = procédure MET_Debug (TechnicalArchitecture §8 quater et quinquies) : piste ~315,8 m
-- (descente 40 s, bonus de piste 7), téléski ~290 m (montée 73 s). Chiffres attendus calculés par un miroir Python
-- du même algorithme (pas de 1 s, ordre : arrivées, perche, guichets, visiteurs dans l'ordre d'arrivée).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local TestKit = require(script.Parent.TestKit)
local VisitorCodec = require(ReplicatedStorage.Shared.Utilities.VisitorCodec)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

type StationEnv = VisitorTypes.StationEnv
type SimState = VisitorTypes.SimState
type StepReport = VisitorTypes.StepReport
type SnapshotVisitor = VisitorTypes.SnapshotVisitor

local S = VisitorTypes.Stages
local B = VisitorTypes.Bubbles

local SLOPE_METERS = 315.8
local LIFT_METERS = 290

local function env(overrides: { [string]: any }?): StationEnv
	local value: { [string]: any } = {
		open = true,
		liftLevel = 1,
		liftLengthMeters = LIFT_METERS,
		slopeLengthMeters = SLOPE_METERS,
		rentalLevel = 0,
		cafeLevel = 0,
		stationBeauty = 0, -- phase 3 : beauté calculée par le serveur (BeautyService)
		cafeBeauty = 0,
		snow = {}, -- phase 3 : copie de travail de la neige (vide : terme Neige 0, aucune usure)
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

local function run(state: SimState, stationEnv: StationEnv, steps: number): StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, stationEnv, report)
	end
	return report
end

local function visitor(overrides: { [string]: any }?): VisitorTypes.VisitorRecord
	local value: { [string]: any } = {
		id = 1,
		stage = S.WalkOut,
		timer = 1,
		duration = 15,
		needsRental = false,
		lapsLeft = 0,
		wait = 0,
		satExtra = 0,
		noCafe = false,
	}
	if overrides then
		for key, item in overrides do
			value[key] = item
		end
	end
	return value :: any
end

local function objective(id: string): any
	for _, spec in Economy.Objectives do
		if spec.id == id then
			return spec
		end
	end
	error(`objectif {id} absent de la Config`)
end

return function(test: TestKit.TestFn)
	-- ===== Valeurs dérivées de la Config (GDD §5) =====

	test("arrivées : 2 + 0,04 x réputation par minute ; 1 visiteur sur 2 sans matériel (2e, 4e, 6e…)", function()
		Near(VisitorRules.ArrivalsPerMinute(0), 2, 1e-9)
		Near(VisitorRules.ArrivalsPerMinute(40), 3.6, 1e-9)
		Near(VisitorRules.ArrivalsPerMinute(100), 6, 1e-9)
		local pattern = {}
		for n = 1, 6 do
			table.insert(pattern, if VisitorRules.NeedsRental(n) then "L" else "-")
		end
		Equal(table.concat(pattern), "-L-L-L")
	end)

	test("durées : perche 9 s / 5 s, montée à 4 m/s, descente à 8 m/s, guichets selon le niveau", function()
		Equal(VisitorRules.LiftInterval(1), 9)
		Equal(VisitorRules.LiftInterval(2), 5)
		Equal(VisitorRules.LiftRideSeconds(LIFT_METERS), 73)
		Equal(VisitorRules.LiftRideSeconds(0), 1, "au moins 1 s")
		Equal(VisitorRules.DescentSeconds(SLOPE_METERS), 40)
		Equal(VisitorRules.DescentSeconds(400), 50)
		Equal(VisitorRules.RentalServiceSeconds(1), 10)
		Equal(VisitorRules.RentalServiceSeconds(2), 6)
		Equal(VisitorRules.CafeServiceSeconds(1), 8)
		Equal(VisitorRules.CafeServiceSeconds(2), 5)
		Equal(VisitorRules.CafePrice(1), 200)
		Equal(VisitorRules.CafePrice(2), 250)
	end)

	test("satisfaction : base 60 + piste + Beauté + Neige - attente + bonus de route, bornée 0..100", function()
		Equal(VisitorRules.SlopeBonus(150), 0)
		Equal(VisitorRules.SlopeBonus(SLOPE_METERS), 7)
		Equal(VisitorRules.SlopeBonus(275), 5)
		Equal(VisitorRules.SlopeBonus(400), 10)
		Equal(VisitorRules.SlopeBonus(900), 10, "borné")
		Equal(VisitorRules.WaitMalus(30), 0, "30 s gratuites")
		Equal(VisitorRules.WaitMalus(32), 0)
		Equal(VisitorRules.WaitMalus(33), 1, "-1 par 3 s au-delà")
		Equal(VisitorRules.WaitMalus(60), 10)
		Equal(VisitorRules.WaitMalus(10_000), 40, "malus maximal")
		-- Phase 3 : le terme Beauté (beauté de la station / 10, au plus 10) remplace « +1 par décoration ».
		Equal(VisitorRules.BeautyBonus(env({ stationBeauty = 31 })), 3)
		Equal(VisitorRules.BeautyBonus(env({ stationBeauty = 100 })), 10, "Beauté plafonnée")
		Equal(VisitorRules.SnowBonus(env({ snow = { 100, 100 } })), 5)
		Equal(VisitorRules.SnowBonus(env()), 0, "sans neige mesurée : 0")
		local stationEnv = env({ stationBeauty = 31 })
		Equal(VisitorRules.Satisfaction(visitor({ wait = 36, satExtra = 10 }), stationEnv), 78, "60 + 7 + 3 - 2 + 10")
		Equal(VisitorRules.Satisfaction(visitor({ satExtra = 100 }), stationEnv), 100, "borné à 100")
		Equal(VisitorRules.Satisfaction(visitor({ wait = 10_000, satExtra = -50 }), env()), 0, "borné à 0")
	end)

	test("réputation lissée (5 %) et paliers 50 / 65 / 80 qui ne redescendent jamais", function()
		Near(VisitorRules.NextReputation(40, 80), 42, 1e-9)
		Near(VisitorRules.NextReputation(40, 30), 39.5, 1e-9)
		Equal(VisitorRules.NextReputation(100, 100), 100)
		Equal(VisitorRules.ClampReputation(0 / 0), Economy.Reputation.Start, "NaN -> départ")
		Equal(VisitorRules.ClampReputation(-5), 0)
		Equal(VisitorRules.StarsFor(49.99, 0), 0)
		Equal(VisitorRules.StarsFor(50, 0), 1)
		Equal(VisitorRules.StarsFor(65, 1), 2)
		Equal(VisitorRules.StarsFor(80, 0), 3)
		Equal(VisitorRules.StarsFor(10, 2), 2, "jamais moins que le palier déjà atteint")
	end)

	test(
		"DEC-068 : 5 paliers 50 / 65 / 80 / 88 / 95, primes Star4 200 € et Star5 400 €, arrivées +1 % puis +3 %",
		function()
			local stars = Economy.Reputation.Stars
			Equal(#stars, 5)
			Equal(stars[4], 88)
			Equal(stars[5], 95)
			Equal(VisitorRules.StarsFor(87.99, 3), 3)
			Equal(VisitorRules.StarsFor(88, 3), 4)
			Equal(VisitorRules.StarsFor(94.9, 0), 4)
			Equal(VisitorRules.StarsFor(95, 4), 5)
			Equal(VisitorRules.StarsFor(100, 0), 5, "plafond : 5 étoiles")
			Equal(VisitorRules.StarsFor(10, 5), 5, "jamais moins que le palier atteint")
			local star4, star5 = objective("Star4"), objective("Star5")
			Equal(star4.reward, 20_000)
			Equal(star5.reward, 40_000)
			Equal(star4.threshold, 88)
			Equal(star5.threshold, 95)
			True(
				VisitorRules.ObjectiveMet(
					star4,
					{ reputation = 90, stars = 0, chocolatesServed = 0, skiersWelcomed = 0 }
				)
			)
			Equal(
				VisitorRules.ObjectiveMet(
					star5,
					{ reputation = 90, stars = 4, chocolatesServed = 0, skiersWelcomed = 0 }
				),
				false
			)
			True(
				VisitorRules.ObjectiveMet(
					star5,
					{ reputation = 50, stars = 5, chocolatesServed = 0, skiersWelcomed = 0 }
				),
				"étoile acquise, réputation redescendue"
			)
			for stars3 = 0, 3 do
				Equal(VisitorRules.StarArrivalFactor(stars3), 1, `{stars3} étoile(s) : aucun bonus`)
			end
			Near(VisitorRules.StarArrivalFactor(4), 1.01, 1e-9)
			Near(VisitorRules.StarArrivalFactor(5), 1.03, 1e-9)
			Near(VisitorRules.StarArrivalFactor(99), 1.03, 1e-9, "étoiles bornées")
			Equal(VisitorRules.StarArrivalFactor(-2), 1)
			Equal(VisitorRules.StarArrivalFactor(0 / 0), 1, "NaN -> 1")
			-- SchemaMaxStars (sauvegarde) couvre les 5 paliers, une seule fois (pas de champ de plus).
			True(Limits.SchemaMaxStars >= #stars)
		end
	)

	test("objectifs de visiteurs : réputation (ou étoile acquise), chocolats, skieurs accueillis", function()
		local star2 = objective("Star2")
		True(VisitorRules.ObjectiveMet(star2, { reputation = 65, stars = 0, chocolatesServed = 0, skiersWelcomed = 0 }))
		True(
			VisitorRules.ObjectiveMet(star2, { reputation = 60, stars = 2, chocolatesServed = 0, skiersWelcomed = 0 }),
			"étoile acquise, réputation redescendue"
		)
		Equal(
			VisitorRules.ObjectiveMet(star2, { reputation = 60, stars = 1, chocolatesServed = 0, skiersWelcomed = 0 }),
			false
		)
		local cocoas = objective("Serve50Chocolates")
		Equal(
			VisitorRules.ObjectiveMet(cocoas, { reputation = 0, stars = 0, chocolatesServed = 49, skiersWelcomed = 0 }),
			false
		)
		True(
			VisitorRules.ObjectiveMet(cocoas, { reputation = 0, stars = 0, chocolatesServed = 50, skiersWelcomed = 0 })
		)
		local skiers = objective("Welcome100Skiers")
		True(
			VisitorRules.ObjectiveMet(skiers, { reputation = 0, stars = 0, chocolatesServed = 0, skiersWelcomed = 100 })
		)
		Equal(
			VisitorRules.ObjectiveMet(
				objective("UpgradeLift"),
				{ reputation = 100, stars = 3, chocolatesServed = 999, skiersWelcomed = 999 }
			),
			false,
			"condition d'un autre service"
		)
	end)

	-- ===== Pas de simulation =====

	test("D11 : station fermée ou incomplète -> aucune arrivée, aucun revenu", function()
		for label, stationEnv in
			{
				fermee = env({ open = false }),
				sansTeleski = env({ liftLevel = 0, liftLengthMeters = 0 }),
				sansPiste = env({ slopeLengthMeters = 0 }),
			}
		do
			local state = VisitorRules.NewState(40, 0)
			local report = run(state, stationEnv, 600)
			Equal(report.earned, 0, label)
			Equal(report.arrivals, 0, label)
			Equal(#state.visitors, 0, label)
			Equal(state.tick, 600, label)
			Equal(VisitorRules.IncomePerMinute(state), 0, label)
		end
	end)

	test("première arrivée au pas 17 (réputation 40), premier forfait de 5 € au pas 36", function()
		local state = VisitorRules.NewState(40, 0)
		local stationEnv = env({ rentalLevel = 1, cafeLevel = 1 })
		Equal(run(state, stationEnv, 16).arrivals, 0)
		Equal(run(state, stationEnv, 1).arrivals, 1, "pas 17")
		Equal(state.visitors[1].needsRental, false, "le 1er arrive équipé")
		Equal(run(state, stationEnv, 18).earned, 0, "pas 18 à 35 : marche d'arrivée")
		local pass = run(state, stationEnv, 1)
		Equal(pass.earned, Economy.Prices.LiftPass, "pas 36 : forfait")
		Equal(pass.passes, 1)
		Equal(state.visitors[1].stage, S.LiftQueue)
	end)

	test("location : 2e visiteur loué au pas 63 (3 € + forfait 5 €), un seul guichet", function()
		local state = VisitorRules.NewState(40, 0)
		local stationEnv = env({ rentalLevel = 1, cafeLevel = 1 })
		local before = run(state, stationEnv, 62)
		Equal(before.rentals, 0)
		local rental = run(state, stationEnv, 1)
		Equal(rental.rentals, 1)
		Equal(rental.earned, Economy.Prices.Rental + Economy.Prices.LiftPass, "800 centimes")
	end)

	test("sans location : le visiteur sans matériel repart (satisfaction 30), réputation 39,5", function()
		local state = VisitorRules.NewState(40, 0)
		local report = run(state, env(), 53)
		Equal(report.lost, 1, "2e visiteur (arrivé au pas 34) reparti au pas 53")
		Equal(report.departures, 1)
		Equal(report.satisfactionSum, 30)
		Near(state.reputation, 39.5, 1e-9)
		local leaving = state.visitors[2]
		Equal(leaving.stage, S.LeaveLost, "reste visible 15 s")
		Equal(VisitorRules.BubbleOf(leaving, env()), B.NoRental)
		run(state, env(), 7)
		Equal(VisitorRules.IncomePerMinute(state), Economy.Prices.LiftPass, "60 pas : un seul forfait")
	end)

	test("location démolie pendant un service : le client repart sans payer (comme sans location)", function()
		local state = VisitorRules.NewState(40, 0)
		run(state, env({ rentalLevel = 1, cafeLevel = 1 }), 58)
		Equal(state.visitors[2].stage, S.Renting)
		local report = run(state, env({ rentalLevel = 0, cafeLevel = 1 }), 1)
		Equal(report.lost, 1)
		Equal(report.earned, 0, "location non payée")
		Equal(state.visitors[2].stage, S.LeaveLost)
		Equal(state.rentalBusy, 0)
	end)

	test("premier départ : chocolat au pas 270 (2 €), départ au pas 285, satisfaction 77", function()
		local state = VisitorRules.NewState(40, 0)
		local stationEnv = env({ rentalLevel = 1, cafeLevel = 1 })
		local before = run(state, stationEnv, 269)
		Equal(before.cocoas, 0)
		local cocoa = run(state, stationEnv, 1)
		Equal(cocoa.cocoas, 1)
		Equal(cocoa.cocoaCents, 200)
		local rest = run(state, stationEnv, 15)
		Equal(rest.departures, 1)
		Equal(rest.satisfactionSum, 77, "60 + piste 7 + chocolat 10")
		Near(state.reputation, 41.85, 1e-9)
	end)

	test("sans café : départ au pas 277, satisfaction 62 (bulle « J'ai froid »)", function()
		local state = VisitorRules.NewState(40, 0)
		local stationEnv = env({ rentalLevel = 1 })
		local report = run(state, stationEnv, 276)
		Equal(report.departures, 0)
		local first = state.visitors[1]
		Equal(first.stage, S.WalkOut)
		Equal(VisitorRules.BubbleOf(first, stationEnv), B.Cold)
		local last = run(state, stationEnv, 1)
		Equal(last.departures, 1)
		Equal(last.satisfactionSum, 62, "60 + 7 - 5")
	end)

	test("600 pas, location et café niv. 1 : 275 € encaissés, 1re étoile (chiffres de la procédure)", function()
		local state = VisitorRules.NewState(40, 0)
		local report = run(state, env({ rentalLevel = 1, cafeLevel = 1 }), 600)
		Equal(report.earned, 27_500)
		Equal(report.passes, 37)
		Equal(report.rentals, 18)
		Equal(report.cocoas, 18)
		Equal(report.cocoaCents, 3_600)
		Equal(report.arrivals, 38)
		Equal(report.departures, 17)
		Equal(report.lost, 0)
		Equal(report.starsGained, 1)
		Equal(state.stars, 1)
		Near(state.reputation, 61.3295, 1e-3)
		Equal(#state.visitors, 21)
		Equal(VisitorRules.IncomePerMinute(state), 3_700)
		Equal(
			report.earned,
			report.passes * Economy.Prices.LiftPass + report.rentals * Economy.Prices.Rental + report.cocoaCents,
			"recette = forfaits + locations + chocolats"
		)
	end)

	test("600 pas, téléski, location et café niv. 2 : 291,50 €, chocolat à 2,50 €", function()
		local state = VisitorRules.NewState(40, 0)
		local report = run(state, env({ liftLevel = 2, rentalLevel = 2, cafeLevel = 2 }), 600)
		Equal(report.earned, 29_150)
		Equal(report.cocoas, 21)
		Equal(report.cocoaCents, 21 * 250)
		Equal(report.starsGained, 2)
		Near(state.reputation, 67.6195, 1e-3)
	end)

	test("déterministe : deux simulations identiques donnent le même résultat", function()
		local a, b = VisitorRules.NewState(40, 0), VisitorRules.NewState(40, 0)
		local function stationEnv(): StationEnv
			return env({ rentalLevel = 1, cafeLevel = 1, stationBeauty = 50, cafeBeauty = 80, snow = { 100, 90, 80 } })
		end
		local ra, rb = run(a, stationEnv(), 900), run(b, stationEnv(), 900)
		for key, value in ra :: any do
			if typeof(value) == "table" then
				-- smallSales (B6) : table, comparée en profondeur (deux rapports n'ont jamais la même table).
				for inner, count in value do
					Equal((rb :: any)[key][inner], count, `{key}.{inner}`)
				end
				for inner in (rb :: any)[key] do
					True(value[inner] ~= nil, `{key}.{inner} en trop`)
				end
			else
				Equal((rb :: any)[key], value, key)
			end
		end
		Equal(a.reputation, b.reputation)
		Equal(#a.visitors, #b.visitors)
	end)

	test("plafond : au plus MaxSimulated (40) visiteurs simulés, même à réputation 100", function()
		local state = VisitorRules.NewState(100, 0)
		local stationEnv = env({ rentalLevel = 1, cafeLevel = 1 })
		local highest = 0
		for _ = 1, 3600 do
			run(state, stationEnv, 1)
			highest = math.max(highest, #state.visitors)
		end
		Equal(highest, Economy.Visitors.MaxSimulated)
	end)

	-- ===== Instantané et figurants =====

	test("instantané : codage aller-retour (13 + 6 octets par visiteur)", function()
		local state = VisitorRules.NewState(40, 0)
		local stationEnv = env({ rentalLevel = 1, cafeLevel = 1 })
		run(state, stationEnv, 300)
		local visitors = VisitorRules.SnapshotVisitors(state, stationEnv)
		True(#visitors > 0, "des visiteurs")
		local snapshot: VisitorTypes.Snapshot = {
			valley = 3,
			open = true,
			timeScale = 10,
			tick = 70_000,
			passes = 2,
			rentals = 1,
			cocoas = 1,
			cocoaPrice = 250,
			visitors = visitors,
		}
		local encoded = VisitorCodec.Encode(snapshot)
		Equal(buffer.len(encoded), VisitorCodec.HeaderBytes + VisitorCodec.VisitorBytes * #visitors)
		Equal(VisitorCodec.HeaderBytes, 13)
		Equal(VisitorCodec.VisitorBytes, 6)
		local decoded = VisitorCodec.Decode(encoded)
		assert(decoded, "décodable")
		Equal(decoded.valley, 3)
		Equal(decoded.open, true)
		Equal(decoded.timeScale, 10)
		Equal(decoded.tick, 70_000 % 65_536, "tick cyclique sur 2 octets")
		Equal(decoded.cocoaPrice, 250)
		Equal(#decoded.visitors, #visitors)
		for index, original in visitors do
			local copy = decoded.visitors[index]
			Equal(copy.id, original.id)
			Equal(copy.stage, original.stage)
			Equal(copy.progress, original.progress)
			Equal(copy.duration, original.duration)
			Equal(copy.needsRental, original.needsRental)
			Equal(copy.bubble, original.bubble)
		end
	end)

	test("E5-02 : taille maximale de l'instantané sous la limite d'un UnreliableRemoteEvent", function()
		Equal(VisitorCodec.MaxBytes, 900)
		Equal(VisitorCodec.MaxVisitors, 255)
		True(
			VisitorCodec.HeaderBytes + VisitorCodec.VisitorBytes * Economy.Visitors.MaxSimulated
				<= VisitorCodec.MaxBytes,
			"MaxSimulated de la Config : instantané <= MaxBytes"
		)
	end)

	test(
		"E5-01 : étoiles relues réalignées sur la réputation, écart compté (aucun cadeau au chargement)",
		function()
			local stars, realigned = VisitorRules.AlignLoadedStars(85, 0)
			Equal(stars, 3)
			Equal(realigned, 3, "écart signalé (anomalie starsRealigned), jamais récompensé")
			local same, none = VisitorRules.AlignLoadedStars(61.3, 1)
			Equal(same, 1)
			Equal(none, 0, "profil cohérent : aucun écart")
			local kept, zero = VisitorRules.AlignLoadedStars(30, 2)
			Equal(kept, 2, "étoiles jamais perdues")
			Equal(zero, 0)
			local start, startGap = VisitorRules.AlignLoadedStars(Economy.Reputation.Start, 0)
			Equal(start, 0)
			Equal(startGap, 0, "profil neuf")
		end
	)

	test("instantané : charge invalide refusée (type, taille, version, nombre de visiteurs)", function()
		Nil(VisitorCodec.Decode(nil))
		Nil(VisitorCodec.Decode("abc"))
		Nil(VisitorCodec.Decode({}))
		Nil(VisitorCodec.Decode(buffer.create(5)), "trop court")
		local valid = VisitorCodec.Encode({
			valley = 1,
			open = true,
			timeScale = 1,
			tick = 1,
			passes = 0,
			rentals = 0,
			cocoas = 0,
			cocoaPrice = 200,
			visitors = {
				{ id = 1, stage = S.LiftQueue, progress = 0, duration = 0, needsRental = false, bubble = B.TooLong },
			},
		})
		True(VisitorCodec.Decode(valid) ~= nil)
		local badVersion = buffer.create(buffer.len(valid))
		buffer.copy(badVersion, 0, valid)
		buffer.writeu8(badVersion, 0, 99)
		Nil(VisitorCodec.Decode(badVersion), "version inconnue")
		local badCount = buffer.create(buffer.len(valid))
		buffer.copy(badCount, 0, valid)
		buffer.writeu8(badCount, 12, 5)
		Nil(VisitorCodec.Decode(badCount), "nombre de visiteurs incohérent avec la taille")
	end)

	test("figurants : au plus N, file du téléski d'abord, puis location / café, puis piste", function()
		local function snap(id: number, stage: number, progress: number): SnapshotVisitor
			return { id = id, stage = stage, progress = progress, duration = 0, needsRental = false, bubble = B.None }
		end
		local list = {
			snap(1, S.Descent, 0),
			snap(2, S.WalkIn, 0),
			snap(3, S.Cafe, 0),
			snap(4, S.LiftQueue, 1),
			snap(5, S.LiftQueue, 0),
			snap(6, S.Lift, 0),
			snap(7, S.LeaveLost, 0),
		}
		local chosen = VisitorRules.SelectVisible(list, 4)
		Equal(#chosen, 4)
		Equal(chosen[1].id, 5, "tête de file d'abord")
		Equal(chosen[2].id, 4)
		Equal(chosen[3].id, 3, "café")
		Equal(chosen[4].id, 7, "reparti sans location (bulle visible)")
		local sticky = VisitorRules.SelectVisible(list, 5, { [6] = true })
		Equal(sticky[5].id, 6, "déjà affiché : gardé (pas de clignotement)")
		Equal(#VisitorRules.SelectVisible(list, 15), #list)
	end)
end
