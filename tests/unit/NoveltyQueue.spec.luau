--!strict
-- NoveltyQueue.spec : file d'attente unique des nouveautés du début (DEC-157 point 5, DEC-158 ; Utilities/NoveltyQueueRules, Config/NoveltyQueue) : une seule à l'écran, une nouveauté rythmée par minute au plus, calmes, blocage, absence, priorités, demandes périmées, places libérées, Peek, garde-fou du joueur rapide (télésiège au plus 1 min plus tard). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local NoveltyQueueConfig = require(Shared.Config.NoveltyQueue)
local NoveltyQueueRules = require(Shared.Utilities.NoveltyQueueRules)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local C = NoveltyQueueConfig
local R = NoveltyQueueRules

local function ctx(now: number, blocked: boolean?, absent: boolean?): NoveltyQueueRules.Context
	return { now = now, blocked = blocked == true, absent = absent == true }
end

-- Demande `id` à 5 Hz de `from` à `to` ; rend l'instant où elle passe (nil : jamais).
local function askUntil(state: NoveltyQueueRules.State, id: string, from: number, to: number): number?
	local now = from
	while now <= to + 1e-6 do
		if R.Ask(state, C, id, ctx(now)) then
			return now
		end
		now += 0.2
	end
	return nil
end

-- Scénario du joueur RAPIDE dans le nouveau début validé (DEC-158, 2026-12-11), pire cas : toutes les aides « juste à
-- temps » sont montrées (en vrai, il fait les gestes seul et elles ne viennent pas). Temps « sans file » (s).
-- Réparation 1:20 puis cinématique jusqu'à 2:08 ; calme de l'héritage 2:08-3:08 ; carnet vers 12:30 ; il pose le
-- télésiège à 13:00 (cible).
local function fastPlayer(): NoveltyQueueRules.SimScenario
	return {
		novelties = {
			{ id = "HintHire", at = 150, onScreen = 20 },
			{ id = "StartKitSecrets", at = 180, onScreen = 5 },
			{ id = "DailyGift", at = 200, stops = 6 },
			{ id = "HintUpgrade", at = 240, onScreen = 20 },
			{ id = "HintSkillOpen", at = 420, onScreen = 4, stops = 2 },
			{ id = "HintSkill", at = 424, onScreen = 4, stops = 2 },
			{ id = "Carousel", at = 555, stops = 10 },
			{ id = "MarcelChest", at = 630, stops = 12 },
			{ id = "Reveal:Build", at = 750, onScreen = 3 },
			{ id = "GuideBuild", at = 752, onScreen = 5, stops = 2 },
		},
		blocks = { { from = 80, to = 128 } },
		calms = { { at = 128, source = "Heritage" }, { at = 750, source = "Notebook" } },
		target = 780,
	}
end

return function(test: TestKit.TestFn)
	test("NoveltyQueue : valeurs (DEC-158 : 1 par minute, calme de 60 à 90 s, absence 60 s)", function()
		Equal(C.MinGapSeconds, 60)
		Equal(C.AbsentSeconds, 60)
		for _, source in { "Heritage", "Chest", "Notebook" } do
			local seconds = C.Calm[source]
			True(typeof(seconds) == "number" and seconds >= 60 and seconds <= 90, `calme {source}`)
		end
		True(C.MaxHoldSeconds > 0 and C.StaleSeconds > 0 and C.SettleSeconds < C.StaleSeconds)
		-- Chaque aide du projecteur a son réglage (pas le défaut).
		for _, notion in SpotlightRules.Notions do
			True(C.Entries[notion.id] ~= nil, `{notion.id} réglé`)
		end
		Equal(R.EntryFor(C, "Marcel:M1"), C.Families.Marcel, "famille")
		Equal(R.EntryFor(C, "Reveal:Build"), C.Entries["Reveal:Build"], "identifiant exact avant la famille")
		Equal(R.EntryFor(C, "Inconnu"), C.Default)
		Equal(C.Entries.MarcelChest.calmAfter, "Chest")
	end)

	test("NoveltyQueue : une seule à l'écran, la plus prioritaire d'abord", function()
		local state = R.New()
		Equal(R.Ask(state, C, "HintServe", ctx(0)), false, "attend SettleSeconds")
		Equal(R.Ask(state, C, "HintHire", ctx(0.1)), false)
		Equal(R.Ask(state, C, "HintHire", ctx(0.6)), false, "HintServe (100) passe avant HintHire (50)")
		Equal(R.Ask(state, C, "HintServe", ctx(0.6)), true)
		Equal(state.current, "HintServe")
		Equal(R.Ask(state, C, "HintHire", ctx(1)), false, "une seule à l'écran")
		R.Finish(state, C, "HintServe", ctx(1.2).now)
		Nil(state.current)
		Equal(R.Ask(state, C, "HintHire", ctx(1.4)), true, "place libre, aucune nouveauté rythmée avant")
	end)

	test("NoveltyQueue : une nouveauté rythmée par minute au plus", function()
		local state = R.New()
		local first = askUntil(state, "HintHire", 0, 2)
		True(first ~= nil, "1re nouveauté")
		R.Finish(state, C, "HintHire", 5)
		local second = askUntil(state, "HintUpgrade", 5, 200)
		assert(first and second, "deux nouveautés")
		True(second - first >= C.MinGapSeconds - 1e-6, `écart {second - first}`)
		True(second - first < C.MinGapSeconds + 1, "pas plus qu'il ne faut")
		-- Un geste de base (non rythmé) n'attend pas la minute.
		R.Finish(state, C, "HintUpgrade", second + 1)
		local pad = askUntil(state, "HintPad", second + 1, second + 3)
		True(pad ~= nil, "HintPad passe tout de suite")
	end)

	test("NoveltyQueue : calmes (héritage, coffre, carnet) ; Construire passe après le carnet", function()
		local state = R.New()
		R.Calm(state, C, "Heritage", 100)
		True(R.InCalm(state, 120))
		Nil(askUntil(state, "HintPad", 100, 159), "même un geste de base attend la fin du calme")
		local after = askUntil(state, "HintPad", 159, 165)
		assert(after, "après le calme")
		True(after >= 160, "calme d'une minute")
		R.Finish(state, C, "HintPad", after + 1)
		-- Carnet : « Construire » et son bouton révélé n'attendent pas (calmExempt), le reste si.
		local s2 = R.New()
		R.Calm(s2, C, "Notebook", 0)
		True(askUntil(s2, "Reveal:Build", 0, 2) ~= nil, "bouton révélé pendant le calme du carnet")
		R.Tick(s2, C, 4) -- hold de 3 s : place libérée toute seule
		Nil(s2.current)
		True(askUntil(s2, "GuideBuild", 4, 6) ~= nil, "Construire pendant le calme du carnet")
		R.Finish(s2, C, "GuideBuild", 10)
		Nil(askUntil(s2, "HintUpgrade", 10, 50), "autre guide : calme puis minute")
		-- Coffre de Marcel : calme lancé à sa fin.
		local s3 = R.New()
		True(askUntil(s3, "MarcelChest", 0, 2) ~= nil)
		R.Finish(s3, C, "MarcelChest", 10)
		True(R.InCalm(s3, 30), "calme du coffre")
		Equal(R.InCalm(s3, 10 + C.Calm.Chest + 0.1), false)
	end)

	test("NoveltyQueue : rien pendant la réparation, la cinématique, ni joueur absent", function()
		local state = R.New()
		for t = 0, 5, 0.2 do
			Equal(R.Ask(state, C, "HintPad", ctx(t, true, false)), false, "bloqué")
		end
		for t = 5, 10, 0.2 do
			Equal(R.Ask(state, C, "HintPad", ctx(t, false, true)), false, "absent")
		end
		Equal(R.Ask(state, C, "HintPad", ctx(10.2)), true, "retour : la file repart")
		Equal(R.Peek(R.New(), C, "Marcel:Line", ctx(0, true)), false)
	end)

	test("NoveltyQueue : demande périmée oubliée, place jamais bloquée (MaxHold)", function()
		local state = R.New()
		R.Ask(state, C, "HintHire", ctx(0))
		R.Tick(state, C, C.StaleSeconds + 0.5)
		Nil(state.waiting.HintHire, "cible disparue : demande oubliée")
		True(askUntil(state, "HintUpgrade", 10, 12) ~= nil)
		R.Tick(state, C, 10 + C.MaxHoldSeconds + 1)
		Nil(state.current, "jamais une file bloquée par un Finish oublié")
		R.Withdraw(state, C, "Inconnu", 200)
	end)

	test("NoveltyQueue : Peek (répliques) cède aux demandes plus prioritaires ; Begin tient la place", function()
		local state = R.New()
		True(R.Peek(state, C, "Marcel:Line", ctx(0)))
		R.Ask(state, C, "HintServe", ctx(0))
		Equal(R.Peek(state, C, "Marcel:Line", ctx(0.1)), false, "un geste attend : Marcel se tait")
		R.Finish(state, C, "HintServe", 0.2)
		True(R.Peek(state, C, "Marcel:Line", ctx(0.3)))
		R.Begin(state, C, "Marcel:M1", 0.3)
		Equal(state.current, "Marcel:M1")
		Equal(R.Ask(state, C, "HintPad", ctx(1)), false, "réplique à l'écran")
		R.Tick(state, C, 0.3 + (C.Families.Marcel.hold :: number) + 0.1)
		Nil(state.current, "réplique partie toute seule")
		Equal(state.lastPacedAt, -math.huge, "une réplique ne compte pas dans la minute")
	end)

	test("NoveltyQueue : étape suivante (follows) et attente maximale (maxWait)", function()
		local config = table.clone(C) :: any
		config.Entries = table.clone(C.Entries) :: any
		config.Entries.Second = { priority = 50, paced = true, follows = "First" }
		config.Entries.First = { priority = 50, paced = true }
		local state = R.New()
		local at = 0
		while not R.Ask(state, config, "First", ctx(at)) do
			at += 0.2
		end
		R.Finish(state, config, "First", at + 2)
		local now = at + 2
		local granted = false
		while now < at + 5 do
			now += 0.2
			if R.Ask(state, config, "Second", ctx(now)) then
				granted = true
				break
			end
		end
		True(granted, "la 2e étape suit tout de suite la 1re")
		-- Cadeau ×2 : après maxWait s d'attente, la minute ne le retient plus (jamais le calme).
		local s2 = R.New()
		True(askUntil(s2, "HintHire", 0, 2) ~= nil)
		R.Finish(s2, C, "HintHire", 1)
		local gift = askUntil(s2, "DailyGift", 1, 100)
		assert(gift, "cadeau")
		True(gift >= C.MinGapSeconds, "attend la minute (maxWait plus long)")
	end)

	test("NoveltyQueue : garde-fou DEC-158, le joueur rapide pose le télésiège au plus 1 min plus tard", function()
		local scenario = fastPlayer()
		local without = R.Simulate(C, scenario, false)
		local withQueue = R.Simulate(C, scenario, true)
		True(without.arrival < math.huge and withQueue.arrival < math.huge, "télésiège atteint")
		local delay = withQueue.arrival - without.arrival
		print(
			`[NoveltyQueue.spec] joueur rapide : télésiège à {without.arrival} s sans file, {withQueue.arrival} s avec (+{delay} s)`
		)
		True(delay <= 60, `retard {delay} s`)
		True(withQueue.minPacedGap >= C.MinGapSeconds, `écart minimal {withQueue.minPacedGap}`)
		-- Rien pendant la réparation ni la cinématique (80-128), rien dans la minute de calme (128-188, temps réel égal
		-- au temps sans file jusque-là : aucun arrêt avant).
		for id, at in withQueue.shownAt do
			True(at < 80 or at >= 188, `{id} montré à {at}`)
		end
		local secrets = withQueue.shownAt.StartKitSecrets
		True(secrets ~= nil and secrets >= 180, "clé et secrets de Steve après 3:00")
		-- Contrôle de la mesure : une nouveauté qui RETIENDRAIT le joueur (interdit dans le jeu) se voit.
		local gated = fastPlayer()
		table.insert(gated.novelties, { id = "Probe", at = 130, gate = true })
		local gatedWithout = R.Simulate(C, gated, false)
		local gatedWith = R.Simulate(C, gated, true)
		True(
			gatedWith.arrival - gatedWithout.arrival >= 30,
			"une porte dans le calme coûte du temps : mesure non vide"
		)
	end)
end
