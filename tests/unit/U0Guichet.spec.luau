--!strict
-- U0Guichet.spec : lot U0-A, tâche 1 (test du créateur, mission 7.3 : « les skieurs de la Fête ne passent pas devant le guichet »). Station pleine : les clients agrégés marchent jusqu'au guichet et font la queue (VisitorRules.CounterWalkers / CounterWalkersMax), paient comme avant, ne changent pas la réputation ; places de figurants gardées au chemin du guichet (SelectVisible / CounterSlots) ; instantané au pire cas sous la limite. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. Écrite le 2026-12-09, NON exécutée à la livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CounterFacingRules = require(Shared.Utilities.CounterFacingRules)
local Economy = require(Shared.Config.Economy)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local VisitorCodec = require(Shared.Utilities.VisitorCodec)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near, Nil = TestKit.Equal, TestKit.True, TestKit.Near, TestKit.Nil

local S = VisitorTypes.Stages
local B = VisitorTypes.Bubbles
local WALK_IN = Economy.Visitors.WalkInSeconds
local WALK_OUT = Economy.Visitors.WalkOutSeconds

type SimState = VisitorTypes.SimState
type StationEnv = VisitorTypes.StationEnv
type StepReport = VisitorTypes.StepReport
type SnapshotVisitor = VisitorTypes.SnapshotVisitor

local function counterEnv(overrides: { [string]: any }?): VisitorTypes.CounterEnv
	local value: { [string]: any } = {
		arrivalsPerMinute = 60,
		staffPerMinute = 0,
		patienceSeconds = 0,
		pauseAt = nil,
		spendMultiplier = 1,
		rentalPrice = 300,
	}
	for key, item in overrides or {} do
		value[key] = item
	end
	return value :: any
end

-- Station ouverte en mode guichet ; `maxSimulated` = 0 : toute arrivée est un client agrégé (station « pleine »).
local function stationEnv(maxSimulated: number, counter: VisitorTypes.CounterEnv): StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.maxSimulated = maxSimulated
	env.counter = counter
	return env
end

local function run(state: SimState, env: StationEnv, steps: number): StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	return report
end

local function countStage(state: SimState, stage: number, ghostOnly: boolean): number
	local count = 0
	for _, visitor in state.visitors do
		if visitor.stage == stage and (not ghostOnly or visitor.ghost == true) then
			count += 1
		end
	end
	return count
end

return function(test: TestKit.TestFn)
	test("station pleine : l'agrégé marche jusqu'au guichet puis fait la queue (figurant visible)", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(0, counterEnv())
		local report = run(state, env, 1)
		Equal(report.arrivals, 1)
		Equal(report.ghosts, 1, "compté comme agrégé (comme avant)")
		Equal(#state.visitors, 1, "mais présent dans l'instantané")
		local walker = state.visitors[1]
		True(walker.ghost == true)
		Equal(walker.stage, S.WalkIn, "il marche depuis l'entrée")
		Equal(#state.ticketQueue, 0, "pas posé directement dans la file")
		run(state, env, WALK_IN)
		Equal(walker.stage, S.TicketQueue, "au bout de sa marche : file du guichet")
		True(table.find(state.ticketQueue, walker) ~= nil)
		local snapshot = VisitorRules.SnapshotVisitors(state, env)
		local seen = false
		for _, visitor in snapshot do
			seen = seen or (visitor.id == walker.id and visitor.stage == S.TicketQueue)
		end
		True(seen, "répliqué au client dans la file du guichet")
	end)

	test("au plus CounterWalkersMax marcheurs ; au-delà, l'ancien agrégé invisible (filet réseau)", function()
		local max = VisitorRules.CounterWalkersMax
		True(max > 0)
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(0, counterEnv({ arrivalsPerMinute = 600 }))
		local report = run(state, env, 30)
		Equal(VisitorRules.CounterWalkers(state), max)
		Equal(#state.visitors, max)
		Equal(report.arrivals, 300)
		Equal(report.ghosts, 300, "tous agrégés, visibles ou non")
		True(#state.ticketQueue > max, "les autres attendent quand même dans la file")
	end)

	test("le plafond simulé ne compte pas les marcheurs (même décision qu'avant U0-A)", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(3, counterEnv())
		run(state, env, 3)
		Equal(VisitorRules.CounterWalkers(state), 0, "3 clients simulés")
		run(state, env, 2)
		Equal(#state.visitors, 5)
		Equal(VisitorRules.CounterWalkers(state), 2, "4e et 5e : agrégés marcheurs")
	end)

	test("encaissement d'un marcheur : prix du serveur, quitte l'instantané, présent comme agrégé", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(0, counterEnv({ arrivalsPerMinute = 60 }))
		run(state, env, 1)
		local walker = state.visitors[1]
		run(state, env, WALK_IN)
		Equal(state.ticketQueue[1], walker)
		local before = state.ghostPresent
		local report = VisitorRules.NewReport()
		local paid = VisitorRules.ServeTicket(state, env, report)
		Equal(paid, VisitorRules.TicketPrice(env, walker.needsRental), "même prix qu'un client simulé")
		Equal(table.find(state.visitors, walker), nil, "plus simulé après le guichet")
		Equal(state.ghostPresent, before + 1, "présent comme agrégé")
		Equal(report.passes, 1)
		Equal(state.reputation, 50, "aucun effet sur la réputation")
	end)

	test("patience épuisée : demi-tour visible (bulle), sans effet sur la réputation, puis retiré", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(0, counterEnv({ arrivalsPerMinute = 0, patienceSeconds = 5 }))
		state.arrivalAcc = 1 -- une seule arrivée
		local first = run(state, env, 1)
		Equal(first.arrivals, 1)
		local walker = state.visitors[1]
		local report = run(state, env, WALK_IN + 5)
		Equal(report.counterLeft, 1)
		Equal(report.lost, 0, "parti du guichet : compté dans counterLeft seulement (comme avant)")
		Equal(walker.stage, S.LeaveLost)
		True(walker.leftCounter == true)
		Equal(VisitorRules.BubbleOf(walker, env), B.CounterLeft, "bulle « Trop d'attente ! »")
		Equal(state.reputation, 50, "agrégé : réputation inchangée")
		run(state, env, WALK_OUT)
		Equal(#state.visitors, 0, "retiré après son demi-tour")
	end)

	test(
		"sans location : le marcheur qui en a besoin repart à la fin de sa marche (lost, réputation inchangée)",
		function()
			local state = VisitorRules.NewState(50, 0)
			local arriving = stationEnv(0, counterEnv({ arrivalsPerMinute = 120 }))
			arriving.rentalLevel = 0
			run(state, arriving, 2) -- 4 arrivées ; NeedsRental : la 2e et la 4e
			local needing = 0
			for _, visitor in state.visitors do
				if visitor.needsRental then
					needing += 1
				end
			end
			Equal(needing, 2, "clients sans matériel parmi les 4 premiers")
			local env = stationEnv(0, counterEnv({ arrivalsPerMinute = 0 }))
			env.rentalLevel = 0
			local report = run(state, env, WALK_IN)
			Equal(report.lost, needing, "repartis faute de location")
			Equal(countStage(state, S.TicketQueue, true) + countStage(state, S.LeaveLost, true), #state.visitors)
			Equal(state.reputation, 50)
		end
	)

	test("U0A-02 : guichet retiré pendant la marche, l'agrégé repart (ni facturé, ni skieur simulé)", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(0, counterEnv({ arrivalsPerMinute = 0 }))
		state.arrivalAcc = 1 -- une seule arrivée
		run(state, env, 1)
		local walker = state.visitors[1]
		True(walker ~= nil and walker.ghost == true, "marcheur agrégé")
		env.counter = nil -- mode sans guichet (retour futur) : plus de file à rejoindre
		local report = run(state, env, WALK_IN)
		Equal(walker.stage, S.LeaveLost, "demi-tour à la fin de sa marche")
		Equal(report.lost, 1)
		Equal(report.earned, 0, "rien encaissé")
		Equal(report.passes, 0, "aucun forfait")
		Equal(#state.rentalQueue, 0, "pas dans la file de la location")
		Equal(state.reputation, 50, "aucun effet sur la réputation (pas de depart)")
		run(state, env, WALK_OUT)
		Equal(#state.visitors, 0, "retiré : le plafond simulé n'est jamais dépassé")
	end)

	test("location démolie pendant que des marcheurs sont dans la file du guichet : ils repartent", function()
		local state = VisitorRules.NewState(50, 0)
		local env = stationEnv(0, counterEnv({ arrivalsPerMinute = 120 }))
		run(state, env, 2) -- 4 marcheurs agrégés ; NeedsRental : la 2e et la 4e arrivée
		env.counter = counterEnv({ arrivalsPerMinute = 0 })
		run(state, env, WALK_IN)
		Equal(countStage(state, S.TicketQueue, true), 4, "tous dans la file du guichet")
		env.rentalLevel = 0 -- location démolie
		local report = run(state, env, 1)
		Equal(report.lost, 2, "les deux clients sans matériel repartent")
		Equal(countStage(state, S.LeaveLost, true), 2)
		Equal(countStage(state, S.TicketQueue, true), 2, "les autres restent dans la file")
		Equal(state.reputation, 50, "agrégés : réputation inchangée")
		run(state, env, WALK_OUT)
		Equal(#state.visitors, 2, "demi-tours retirés")
	end)

	test("station non pleine : rien ne change (aucun marcheur agrégé)", function()
		local state = VisitorRules.NewState(50, 0)
		local env =
			stationEnv(EconomyAlpha.Visitors.MaxSimulated, counterEnv({ staffPerMinute = 60, arrivalsPerMinute = 6 }))
		local report = run(state, env, 300) -- 30 arrivées, sous le plafond de 80
		Equal(report.ghosts, 0)
		Equal(VisitorRules.CounterWalkers(state), 0)
		True(report.passes > 0)
	end)

	test("instantané au pire cas (80 simulés + marcheurs) sous la limite d'un UnreliableRemoteEvent", function()
		local worst = EconomyAlpha.Visitors.MaxSimulated + VisitorRules.CounterWalkersMax
		True(worst <= VisitorCodec.MaxVisitors)
		True(VisitorCodec.HeaderBytes + VisitorCodec.VisitorBytes * worst <= VisitorCodec.MaxBytes)
	end)

	test("figurants : places gardées au chemin du guichet dès 10 figurants", function()
		Equal(VisitorRules.CounterSlots(15), 3)
		Equal(VisitorRules.CounterSlots(10), 2)
		Equal(VisitorRules.CounterSlots(9), 0, "petits nombres : règle d'avant")
		local list: { SnapshotVisitor } = {}
		local function add(id: number, stage: number, progress: number, duration: number)
			table.insert(list, {
				id = id,
				stage = stage,
				progress = progress,
				duration = duration,
				needsRental = false,
				bubble = B.None,
			})
		end
		for rank = 0, 19 do
			add(100 + rank, S.LiftQueue, rank, 0) -- longue file du téléski (classe 1)
		end
		add(1, S.WalkIn, 10, 20)
		add(2, S.WalkIn, 200, 20)
		add(3, S.TicketQueue, 15, 0) -- rang 15 : sans réserve, derrière les 15 premiers de la file du téléski
		local chosen = VisitorRules.SelectVisible(list, 15)
		Equal(#chosen, 15)
		local ids: { [number]: boolean } = {}
		for _, visitor in chosen do
			ids[visitor.id] = true
		end
		True(ids[3] == true, "client dans la file du guichet affiché")
		True(ids[1] == true and ids[2] == true, "clients en route vers le guichet affichés")
		True(ids[100] == true, "tête de la file du téléski toujours affichée")
		Equal(ids[119], nil, "fin de la file du téléski laissée de côté")
		local small = VisitorRules.SelectVisible(list, 4)
		Equal(small[1].id, 100, "4 figurants : ordre d'avant")
		Equal(#VisitorRules.SelectVisible(list, 50), #list)
	end)
	test(
		"tapis du guichet (Play du 2026-12-10) : le joueur se tourne vers le comptoir et la file, main rendue",
		function()
			local R = CounterFacingRules
			-- Cap : 0 = regard vers -Z ; le tapis est DERRIÈRE le comptoir (Spots), le joueur regarde donc le comptoir.
			Near(R.Yaw(Vector3.new(0, 0, -1)) :: number, 0, 1e-9)
			Near(R.Yaw(Vector3.new(-1, 0, 0)) :: number, math.pi / 2, 1e-9)
			Nil(R.Yaw(Vector3.new(0, 1, 0)), "vecteur vertical : aucun cap")
			Nil(R.Yaw(Vector3.new(0 / 0, 0, 1)))
			local spots = ValleyTemplate.Spots
			local mat = Vector3.new(spots.CounterMat.x, 0, spots.CounterMat.z)
			local counter = Vector3.new(spots.Counter.x, 0, spots.Counter.z)
			local yaw = R.TargetYaw(mat, counter) :: number
			local look = CFrame.Angles(0, yaw, 0).LookVector
			True(look:Dot((counter - mat).Unit) > 0.999, "face au comptoir (et à la file, de l'autre côté)")
			Nil(R.TargetYaw(mat, mat), "comptoir confondu avec le tapis : rien")
			-- Sur le tapis, avec hystérésis (relief ignoré).
			Equal(R.OnMat(mat + Vector3.new(R.ENTER_RADIUS, 40, 0), mat, false), true)
			Equal(R.OnMat(mat + Vector3.new(R.ENTER_RADIUS + 0.5, 0, 0), mat, false), false, "pas encore dessus")
			Equal(
				R.OnMat(mat + Vector3.new(R.ENTER_RADIUS + 0.5, 0, 0), mat, true),
				true,
				"pas de clignotement au bord"
			)
			Equal(R.OnMat(mat + Vector3.new(R.LEAVE_RADIUS + 0.1, 0, 0), mat, true), false)
			-- Angle ramené dans [-pi ; pi] : le plus court chemin (demi-tour par la gauche ou la droite, jamais 1,5 tour).
			Near(R.Wrap(3 * math.pi / 2), -math.pi / 2, 1e-9)
			Near(R.Wrap(-3 * math.pi / 2), math.pi / 2, 1e-9)
			Equal(R.Wrap(0 / 0), 0)
			-- Rotation douce : un demi-tour finit en moins d'une seconde à 60 images/s, toujours dans le même sens.
			local current, done, frames = math.pi - 0.01, false, 0
			local previousGap = math.abs(R.Wrap(0 - current))
			while not done and frames < 120 do
				current, done = R.Step(current, 0, 1 / 60, false)
				frames += 1
				local gap = math.abs(R.Wrap(0 - current))
				True(gap <= previousGap + 1e-9, "se rapproche à chaque image")
				previousGap = gap
			end
			True(done, "rotation finie")
			True(frames <= 60, `demi-tour en {frames} images`)
			Equal(current, 0)
			-- « Réduire les mouvements » : d'un coup.
			local snapped, snapDone = R.Step(2, 0.5, 1 / 60, true)
			Equal(snapped, 0.5)
			Equal(snapDone, true)
			-- dt illisible ou énorme (image gelée) : pas de saut au-delà du cap.
			local held = R.Step(1, 0, 0 / 0, false)
			Equal(held, 1)
			local big = R.Step(1, 0, 10, false)
			True(big > 0 and big < 1)
			-- Reprise en main : caméra tournée par le joueur entre deux images.
			Equal(R.TookOver(0.3, 0.3 + math.rad(1)), false)
			Equal(R.TookOver(0.3, 0.3 + math.rad(10)), true)
			Equal(R.TookOver(math.pi - 0.001, -math.pi + 0.001), false, "passage de pi à -pi : pas une reprise")
		end
	)
end
