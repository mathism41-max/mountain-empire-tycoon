--!strict
-- ArbreV2.spec : tests du lot 1 de l'arbre v2 (Accueil, Remontées, Services, Pistes ; DEC-074, DEC-080) : structure et paliers des 64 compétences, niveaux des signatures, partage des arrivées (navette), plafonds nouveaux, critères du §2.3 bis (car d'Émile, Heure de pointe et Marcel, service en terrasse, nocturne), files partagées, neige de culture, saisonnier, note des pistes, objets visibles. Propriétaire : lead-luau-developer.
-- Références : docs/design/ARBRE_COMPETENCES_XP.md v2 §2.2, §2.3, §2.3 bis, §3.7, §7.1 ; Config/EconomyProgression.Tree ;
-- Utilities/SignatureRules, SkillTreeRules, VisitorRules ; Config/SkillVisuals.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CrewRules = require(ReplicatedStorage.Shared.Utilities.CrewRules)
local EconomyAlpha = require(ReplicatedStorage.Shared.Config.EconomyAlpha)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local Refonte = require(ReplicatedStorage.Shared.Types.Refonte)
local SignatureRules = require(ReplicatedStorage.Shared.Utilities.SignatureRules)
local SkillTreeRules = require(ReplicatedStorage.Shared.Utilities.SkillTreeRules)
local SkillVisuals = require(ReplicatedStorage.Shared.Config.SkillVisuals)
local SnowGuideRules = require(ReplicatedStorage.Shared.Utilities.SnowGuideRules)
local SnowRules = require(ReplicatedStorage.Shared.Utilities.SnowRules)
local TestKit = require(script.Parent.TestKit)
local VisitorRules = require(ReplicatedStorage.Shared.Utilities.VisitorRules)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = VisitorTypes.Stages
local TREE = EconomyProgression.Tree
local SIG = TREE.SignatureRules
local LOT1 = { "ACC", "REM", "SER", "PIS" }

local function ownAll(branches: { string }?): { [string]: number }
	local owned: { [string]: number } = {}
	for _, node in TREE.Nodes do
		if branches == nil or table.find(branches, node.branch) ~= nil then
			owned[node.id] = 1
		end
	end
	return owned
end

local function counterEnv(overrides: { [string]: any }?): VisitorTypes.CounterEnv
	local value: { [string]: any } = {
		arrivalsPerMinute = 0,
		staffPerMinute = 600,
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

local function stationEnv(counter: VisitorTypes.CounterEnv?, overrides: { [string]: any }?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = counter
	for key, item in overrides or {} do
		(env :: any)[key] = item
	end
	return env
end

local function run(state: VisitorTypes.SimState, env: VisitorTypes.StationEnv, steps: number): VisitorTypes.StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	return report
end

local nextId = 0
local function queued(stage: number, wait: number): VisitorTypes.VisitorRecord
	nextId += 1
	return {
		id = nextId,
		stage = stage,
		timer = 0,
		duration = 0,
		needsRental = false,
		lapsLeft = 2,
		wait = wait,
		satExtra = 0,
		noCafe = false,
	}
end

local function fill(
	state: VisitorTypes.SimState,
	queue: { VisitorTypes.VisitorRecord },
	stage: number,
	n: number,
	wait: number
)
	for _ = 1, n do
		local visitor = queued(stage, wait)
		table.insert(state.visitors, visitor)
		table.insert(queue, visitor)
	end
end

return function(test: TestKit.TestFn)
	-- ===== Config : structure, paliers, signatures =====

	test("lot 1 : 4 branches de 16 compétences, paliers ◆ aux maillons 3, 6, 9, 12, règles du §2.3", function()
		local count = 0
		for _, node in TREE.Nodes do
			if table.find(LOT1, node.branch) ~= nil then
				count += 1
				local index = tonumber(string.match(node.id, "_(%d+)$"))
				if index then
					Equal(node.milestone == true, index % 3 == 0, `{node.id} : palier ◆`)
				end
				for _, effect in node.effects do
					True(effect.scope ~= "NoDayCycle", `{node.id} : repli « sans cycle jour-nuit » retiré`)
				end
			end
		end
		Equal(count, 64, "64 compétences dans le lot 1")
		local function rulesOf(id: string): { string }
			local node = SkillTreeRules.GetNode(id) :: any
			local list: { string } = {}
			if node.rule then
				table.insert(list, node.rule)
			end
			for _, rule in node.rules or {} do
				table.insert(list, rule)
			end
			return list
		end
		local expected: { [string]: { string } } = {
			ACC_03 = { "ClubShuttle" },
			ACC_12 = { "TrainShuttle" },
			ACC_SA = { "WeekendBus" },
			ACC_SB = { "EmileBus", "NeverLeaves" },
			REM_SA = { "SharedQueues" },
			REM_SB = { "RushHour" },
			SER_SA = { "DishOfTheDay" },
			SER_SB = { "TerraceService" },
			PIS_SA = { "ArtificialSnow" },
			PIS_SB = { "NightSkiing" },
		}
		for id, rules in expected do
			local actual = rulesOf(id)
			Equal(#actual, #rules, `{id} : nombre de règles`)
			for _, rule in rules do
				True(table.find(actual, rule) ~= nil, `{id} : règle {rule}`)
			end
		end
		Equal(#(SkillTreeRules.GetNode("PIS_SB") :: any).effects, 0, "ski de nuit : aucun chiffre, seulement la règle")
		True(SkillTreeRules.IsHighlight(SkillTreeRules.GetNode("ACC_06") :: any), "saisonnier : palier")
		True(SkillTreeRules.IsHighlight(SkillTreeRules.GetNode("REM_SB") :: any), "signature : mise en avant")
		True(not SkillTreeRules.IsHighlight(SkillTreeRules.GetNode("ACC_01") :: any))
	end)

	test("signatures v2 : niveaux du §2.1 ; la B demande les 14 maillons, le niveau et 2 ❄", function()
		local levels: { [string]: { number } } = {
			ACC = { 10, 40 },
			REM = { 14, 50 },
			SER = { 14, 70 },
			PIS = { 16, 50 },
			EQU = { 18, 60 },
			EVE = { 22, 60 },
			REP = { 26, 70 },
			VIL = { 50, 130 },
		}
		for branch, pair in levels do
			Equal(SkillTreeRules.MinLevel(SkillTreeRules.GetNode(`{branch}_SA`) :: any), pair[1], `{branch}_SA`)
			Equal(SkillTreeRules.MinLevel(SkillTreeRules.GetNode(`{branch}_SB`) :: any), pair[2], `{branch}_SB`)
		end
		local chain = ownAll({ "ACC" })
		chain.ACC_SB = nil
		local function refusal(level: number, points: number, owned: { [string]: number }): string?
			local ok, why = SkillTreeRules.CanUnlock(
				"ACC_SB",
				{
					level = level,
					points = points,
					owned = owned,
					phase = "FreeBuild",
				} :: any
			)
			return if ok then nil else why
		end
		local missing = table.clone(chain)
		missing.ACC_14 = nil
		Equal(refusal(80, 10, missing), "Previous", "14 maillons d'abord")
		Equal(refusal(39, 10, chain), "Level", "niveau 40")
		Equal(refusal(40, 1, chain), "Points", "2 ❄")
		Nil(refusal(40, 2, chain))
	end)

	test("plafonds nouveaux et chiffres prêts à lire : saisonnier 0,30, pannes -50 %", function()
		Equal(TREE.Caps.CounterHelper, 0.30)
		Equal(TREE.Caps.LiftRepairSpeed, 0.50)
		local totals = SkillTreeRules.Totals(ownAll(LOT1))
		Near(totals.CounterHelper, 0.30, 1e-9)
		Near(SkillTreeRules.RepairDurationFactor(totals), 0.5, 1e-9, "REM_12 : pannes réparées 2 fois plus vite")
		Near(SkillTreeRules.RepairDurationFactor({}), 1, 1e-9, "sans compétence : durée normale")
		Near(SkillTreeRules.RepairDurationFactor({ LiftRepairSpeed = 5 }), 0.5, 1e-9, "plafond")
		-- Saisonnier : 0,30 caissier EN PLUS, seulement si le guichet est tenu.
		local lea: Refonte.CrewRecord = { hired = true, paid = 0, traits = { Speed = 0, Kindness = 0, Extra = 0 } }
		local base = CrewRules.PostRate("Tickets", lea, 1, 0)
		Near(CrewRules.PostRate("Tickets", lea, 1, 0, nil, 0.30), base * 1.30, 1e-9)
		Near(CrewRules.PostRate("Tickets", lea, 1, 0, nil, 5), base * 1.30, 1e-9, "borné à 0,30")
		Equal(CrewRules.PostRate("Tickets", nil, 1, 0, nil, 0.30), 0, "personne au guichet : rien")
	end)

	test(
		"navette : arrivées « Shuttle » séparées, par groupes d'au moins 3, au plus une toutes les 2 min",
		function()
			local owned = ownAll({ "ACC" })
			local totals = SkillTreeRules.Totals(owned)
			local flow, shuttle = SkillTreeRules.ArrivalsSplit(owned, totals)
			Near(shuttle, 0.14, 1e-9, "ACC_03 6 % + ACC_09 4 % + ACC_12 4 %")
			Near(flow + shuttle, totals.Arrivals, 1e-9, "aucune arrivée créée ni perdue")
			local state = VisitorRules.NewState(50, 0)
			local env =
				stationEnv(counterEnv({ shuttlePerMinute = 3, shuttleVehicles = { "ClubShuttle", "TrainShuttle" } }))
			local report = run(state, env, 600)
			Equal(#report.groups, 5, "5 passages en 10 min")
			local total = 0
			for index, group in report.groups do
				True(group.count >= SIG.Shuttle.MinGroup, "groupe d'au moins 3")
				Equal(
					group.vehicle,
					if index % 2 == 1 then "ClubShuttle" else "TrainShuttle",
					"véhicules en alternance"
				)
				total += group.count
			end
			Equal(total, 30, "3 skieurs/min en moyenne")
			Equal(report.arrivals, 30)
		end
	)

	test(
		"navette au début (2026-12-10) : petite part, passages espacés par MinGroup, mêmes skieurs par heure",
		function()
			local state = VisitorRules.NewState(50, 0)
			local env = stationEnv(counterEnv({ shuttlePerMinute = 0.5, shuttleVehicles = { "ClubShuttle" } }))
			local report = run(state, env, 3600)
			local total = 0
			for _, group in report.groups do
				Equal(group.count, SIG.Shuttle.MinGroup, "petits groupes")
				total += group.count
			end
			True(total >= 28 and total <= 30, `0,5 skieur/min sur 1 h : {total}`)
			Equal(#report.groups, math.floor(total / SIG.Shuttle.MinGroup), "un passage par groupe")
		end
	)

	test("car du week-end : 10 skieurs toutes les 10 min de station ouverte, en plus", function()
		local state = VisitorRules.NewState(50, 0)
		local report = run(state, stationEnv(counterEnv({ weekendBus = true })), 1200)
		Equal(#report.groups, 2)
		Equal(report.arrivals, 20)
		Equal(report.groups[1].vehicle, "WeekendBus")
		Equal(SIG.WeekendBus.Skiers, 10)
		Equal(SIG.WeekendBus.IntervalSeconds, 600)
	end)

	-- ===== §2.3 bis : car d'Émile =====

	test(
		"car d'Émile : 30 skieurs 15 s après la cloche, recharge 8 min, refus Busy / NotReady / Unavailable",
		function()
			local ok, refusal, bell = SignatureRules.RingBell(nil, 1000, true, 0)
			True(ok)
			Nil(refusal)
			local state = bell :: Refonte.BellState
			Equal(state.arrivesAt, 1015)
			Equal(state.readyAt, 1480)
			Equal(select(2, SignatureRules.RingBell(state, 1005, true, 0)), "Busy", "car déjà en route")
			Equal((SignatureRules.BellArrival(state, 1014)), 0)
			local skiers, after = SignatureRules.BellArrival(state, 1015)
			Equal(skiers, 30)
			Equal((after :: Refonte.BellState).arrivesAt, 0)
			Equal(select(2, SignatureRules.RingBell(after, 1479, true, 0)), "NotReady", "recharge de 8 min")
			Equal(
				select(2, SignatureRules.RingBell(after, 1480, true, 3)),
				"NotReady",
				"car précédent pas encore rendu"
			)
			Equal(select(2, SignatureRules.RingBell(after, 1480, false, 0)), "Unavailable", "station fermée")
			True((SignatureRules.RingBell(after, 1480, true, 0)))
			-- Station fermée : la recharge attend.
			local held = SignatureRules.HoldBell(after, 1100, 60) :: Refonte.BellState
			Equal(held.readyAt, 1540)
			Equal(SignatureRules.BellReadyAtAttribute(after, 1480), 0, "prête : 0")
			Equal(SignatureRules.BellArrivesAtAttribute(state, 1010), 1015)
		end
	)

	test(
		"car d'Émile : sur 30 min avec la cloche à chaque recharge, autant d'arrivées qu'en ne la touchant pas (± 1 car)",
		function()
			local function simulate(ring: boolean): (number, number)
				local state = VisitorRules.NewState(50, 0)
				local env = stationEnv(counterEnv({ arrivalsPerMinute = 10 }))
				local report = VisitorRules.NewReport()
				local bell: Refonte.BellState? = nil
				local rings = 0
				for t = 1, 1800 do
					if ring then
						local ok, _, next = SignatureRules.RingBell(bell, t, true, VisitorRules.ArrivalDebt(state))
						if ok then
							bell = next
							rings += 1
						end
						local skiers, arrived = SignatureRules.BellArrival(bell, t)
						bell = arrived
						if skiers > 0 then
							VisitorRules.AddGroup(state, skiers, "EmileBus", true)
						end
					end
					VisitorRules.Step(state, env, report)
				end
				return report.arrivals, rings
			end
			local plain = simulate(false)
			local rung, rings = simulate(true)
			True(rings >= 3, `la cloche a servi ({rings} fois)`)
			True(math.abs(rung - plain) <= SIG.EmileBus.Skiers, `{rung} contre {plain} : ± 1 car`)
			-- La file d'Émile : plus personne ne quitte le guichet (règle v1 gardée avec le car).
			True(SkillTreeRules.HasRule({ ACC_SB = 1 }, "NeverLeaves"))
			True(SkillTreeRules.HasRule({ ACC_SB = 1 }, "EmileBus"))
		end
	)

	-- ===== §2.3 bis : Heure de pointe =====

	test(
		"levier : +20 % pendant 60 s, 240 s de repos, jamais deux Heures de pointe ; Marcel 40 s après 30 s > 12",
		function()
			local ok, _, lever = SignatureRules.PullLever(nil, 0, "Player")
			True(ok)
			local state = lever :: Refonte.LeverState
			Equal(state.endsAt, 60)
			Equal(state.readyAt, 300)
			Near(SignatureRules.LeverBonus(state, 30), 0.20, 1e-9)
			Equal(SignatureRules.LeverBonus(state, 60), 0, "fin après 60 s")
			Equal(select(2, SignatureRules.PullLever(state, 30, "Player")), "Busy", "jamais deux en même temps")
			Equal(select(2, SignatureRules.PullLever(state, 299, "Player")), "NotReady", "repos de 240 s")
			True((SignatureRules.PullLever(state, 300, "Player")))
			-- Marcel : file > 12 pendant 30 s, levier prêt.
			Nil(SignatureRules.TrackQueue(nil, state, 13, 100), "levier au repos : pas de suivi")
			Nil(SignatureRules.TrackQueue(nil, state, 12, 300), "12 : ne dépasse pas")
			local since = SignatureRules.TrackQueue(nil, state, 13, 300)
			Equal(since, 300)
			since = SignatureRules.TrackQueue(since, state, 14, 329)
			True(not SignatureRules.MarcelShouldPull(state, since, 329))
			True(SignatureRules.MarcelShouldPull(state, since, 330))
			local _, _, marcel = SignatureRules.PullLever(state, 330, "Marcel")
			Equal((marcel :: Refonte.LeverState).endsAt, 370, "Marcel : 40 s seulement")
			Equal((marcel :: Refonte.LeverState).by, "Marcel")
			True(not SignatureRules.MarcelShouldPull(marcel, since, 340), "pendant l'Heure de pointe : rien")
			Equal(SignatureRules.LeverEndsAtAttribute(marcel, 340), 370)
			Equal(SignatureRules.LeverReadyAtAttribute(marcel, 340), 610)
			local held = SignatureRules.HoldLever(marcel, 340, 10) :: Refonte.LeverState
			Equal(held.endsAt, 380, "station fermée : le chrono attend")
			True(SIG.RushHour.Bonus <= 0.20 + 1e-9, "plafond temporaire")
		end
	)

	test("capacité : le télésiège prend aussi la capacité de l'arbre et du levier (attente estimée)", function()
		local state = VisitorRules.NewState(50, 0)
		local chair = { lengthMeters = 400, slopeLengthMeters = 500, snow = {} }
		for _ = 1, 12 do
			table.insert(state.chairQueue, queued(S.ChairQueue, 0))
		end
		local plain = stationEnv(counterEnv(), { chair = chair })
		local boosted = stationEnv(counterEnv(), { chair = chair, chairCapacityFactor = 1.12 * 1.20 })
		local _, waitPlain = VisitorRules.QueueWaits(state, plain)
		local _, waitBoosted = VisitorRules.QueueWaits(state, boosted)
		Equal(waitPlain, math.round(12 / EconomyAlpha.Chair.Capacity * EconomyAlpha.Chair.IntervalSeconds))
		True(waitBoosted < waitPlain, "file plus courte")
	end)

	test("files partagées : la file 2 fois plus longue passe vers l'autre remontée", function()
		local state = VisitorRules.NewState(50, 0)
		fill(state, state.liftQueue, S.LiftQueue, 6, 0)
		local chair = { lengthMeters = 400, slopeLengthMeters = 500, snow = {} }
		local env = stationEnv(counterEnv(), { chair = chair, sharedQueues = true, liftsPaused = true })
		run(state, env, 1)
		Equal(#state.liftQueue, 3)
		Equal(#state.chairQueue, 3)
		for _, visitor in state.chairQueue do
			Equal(visitor.stage, S.ChairQueue)
		end
		local other = VisitorRules.NewState(50, 0)
		fill(other, other.liftQueue, S.LiftQueue, 6, 0)
		run(other, stationEnv(counterEnv(), { chair = chair, liftsPaused = true }), 1)
		Equal(#other.liftQueue, 6, "sans la compétence : rien ne bouge")
	end)

	-- ===== §2.3 bis : service en terrasse =====

	test("terrasse : 2 clients servis à la fois à la buvette", function()
		local function served(atOnce: number?): number
			local state = VisitorRules.NewState(50, 0)
			fill(state, state.cafeQueue, S.CafeQueue, 3, 0)
			local env = stationEnv(counterEnv(), { cafeLevel = 1, cafeServeAtOnce = atOnce })
			run(state, env, 1)
			local n = 0
			for _, visitor in state.visitors do
				if visitor.stage == S.Cafe then
					n += 1
				end
			end
			return n
		end
		Equal(served(nil), 1)
		Equal(served(2), 2)
		Equal(served(5), 2, "jamais plus de 2")
	end)

	test("terrasse : au plus 12 ventes par minute dans les files, une seule par skieur et par visite", function()
		local state = VisitorRules.NewState(50, 0)
		fill(state, state.liftQueue, S.LiftQueue, 30, SIG.TerraceService.QueueWaitSeconds - 1)
		local env = stationEnv(counterEnv(), {
			cafeLevel = 1,
			liftsPaused = true,
			queueSales = { waitSeconds = 20, sharePoints = 100, priceCents = 200, maxPerMinute = 12 },
		})
		local first = run(state, env, 1)
		Equal(first.queueSales, 12, "plafond de 12 par minute")
		Equal(first.queueSaleCents, 12 * 200)
		Equal(first.earned, 12 * 200, "argent payé par des skieurs, rien d'autre")
		local later = run(state, env, 120)
		Equal(later.queueSales, 0, "chaque skieur n'achète qu'une fois par visite")
		-- Nouvelle minute : de nouveaux skieurs peuvent acheter.
		fill(state, state.liftQueue, S.LiftQueue, 5, 19)
		Equal(run(state, env, 1).queueSales, 5)
		-- Sans buvette : rien.
		local empty = VisitorRules.NewState(50, 0)
		fill(empty, empty.liftQueue, S.LiftQueue, 5, 19)
		local noCafe = stationEnv(counterEnv(), {
			cafeLevel = 0,
			liftsPaused = true,
			queueSales = { waitSeconds = 20, sharePoints = 100, priceCents = 200, maxPerMinute = 12 },
		})
		Equal(run(empty, noCafe, 1).queueSales, 0)
		Equal(SIG.TerraceService.QueueSalesPerMinute, 12)
	end)

	-- ===== §2.3 bis : nocturne =====

	test("nocturne : × 1,20 les arrivées la nuit, aucun changement le jour ni sans la compétence", function()
		Near(SignatureRules.NightArrivalFactor(true, true), 1.20, 1e-9)
		Equal(SignatureRules.NightArrivalFactor(true, false), 1)
		Equal(SignatureRules.NightArrivalFactor(false, true), 1, "pas de NightArrivalFactor d'EconomyAlpha")
		local function arrivals(factor: number?): number
			local state = VisitorRules.NewState(50, 0)
			return run(state, stationEnv(counterEnv({ arrivalsPerMinute = 10, arrivalFactor = factor })), 600).arrivals
		end
		local day = arrivals(nil)
		local night = arrivals(1.20)
		Near(day, 100, 1)
		Near(night, 120, 1)
	end)

	-- ===== Neige, note des pistes, satisfaction =====

	test("neige de culture : jamais sous 60 après une descente ; usure × (1 − SnowWear)", function()
		local snow = { 100, 61, 70 }
		SnowRules.WearInPlace(snow, 100, 60) -- 100 descentes : -6,25 par tronçon
		True(snow[1] >= 60 and snow[2] == 60 and snow[3] >= 60)
		Equal(TREE.Caps.SnowWear, 0.30)
		local a, b = { 100 }, { 100 }
		SnowRules.WearInPlace(a, 10)
		SnowRules.WearInPlace(b, 10 * 0.70)
		True(b[1] > a[1], "usure réduite de 30 %")
		local function slopes(note: number?): number
			return SnowGuideRules.Score({
				snowQuality = 50,
				slopes = 1,
				wait = 0,
				welcome = 0,
				food = 0,
				schoolSteps = 0,
				altBarOpen = false,
				beauty = 0,
				slopeNote = note,
			}).slopes
		end
		Equal(slopes(5) - slopes(nil), 5, "note des pistes +5")
		Equal(slopes(50) - slopes(nil), 5, "bornée à 5")
	end)

	test("satisfaction : bonus de l'arbre et patience des files avant le malus d'attente", function()
		local visitor = queued(S.WalkOut, 120)
		local base = stationEnv(counterEnv())
		local plain = VisitorRules.Satisfaction(visitor, base)
		local patient = VisitorRules.Satisfaction(visitor, stationEnv(counterEnv(), { liftPatience = 30 }))
		True(patient >= plain, "30 s d'attente sans malus")
		local bonus = VisitorRules.Satisfaction(visitor, stationEnv(counterEnv(), { treeSatisfaction = 2 }))
		True(bonus >= plain and bonus <= math.min(100, plain + 2) + 1e-9)
	end)

	-- ===== D11 et objets visibles =====

	test("D11 : aucune signature ne donne d'argent ni d'XP ; la Fête reste ×2", function()
		Equal(EconomyProgression.Boosts.Party.Multiplier, 2)
		for name in SIG :: any do
			for _, word in { "Money", "Cents", "Xp", "Multiplier", "Credit" } do
				True(string.find(name, word, 1, true) == nil, `réglage interdit : {name}`)
			end
		end
		-- Le car d'Émile ne crée aucun skieur en moyenne (repris sur les arrivées suivantes).
		local state = VisitorRules.NewState(50, 0)
		Equal(VisitorRules.AddGroup(state, 30, "EmileBus", true), 30)
		Equal(VisitorRules.ArrivalDebt(state), 30)
		Equal(VisitorRules.AddGroup(state, 0 / 0, "EmileBus", true), 0, "NaN refusé")
	end)

	test("objets visibles : un emplacement par compétence du lot 1, noms de modèles valides", function()
		local seen = 0
		for _, node in TREE.Nodes do
			if table.find(LOT1, node.branch) ~= nil then
				local list = SkillVisuals.Visuals[node.id]
				assert(list, `{node.id} sans objet visible`)
				True(#list >= 1)
				for _, visual in list do
					True(string.match(visual.model, "^MET_Skill_[%w_]+$") ~= nil, `{node.id} : nom {visual.model}`)
				end
				seen += 1
			end
		end
		Equal(seen, 64)
		for id in SkillVisuals.Visuals do
			True(SkillTreeRules.GetNode(id) ~= nil, `{id} : compétence inconnue`)
		end
	end)
end
