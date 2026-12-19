--!strict
-- LeaBreak.spec : pause café de Léa (Config/LeaBreak, Utilities/LeaBreakRules, HandsOnRules.LeaStamp). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Features = require(Shared.Config.Features)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local LeaBreak = require(Shared.Config.LeaBreak)
local LeaBreakRules = require(Shared.Utilities.LeaBreakRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil
local R = LeaBreakRules

local AT_COUNTER: HandsOnRules.Where = { atCounter = true, atRack = false }

-- Débuts et fins de pause sur `seconds` secondes, par pas de 0,5 s ; le temps de jeu avance avec l'horloge.
local function play(from: number, seconds: number): { { kind: string, at: number } }
	local state = R.New()
	local seen = {}
	for i = 0, seconds * 2 do
		local t = i / 2
		local event = R.Step(state, t, from + t, true)
		if event then
			table.insert(seen, { kind = event, at = t })
		end
	end
	return seen
end

local function waiting(count: number): (HandsOnRules.State, number, { number })
	local state = HandsOnRules.New(0)
	state.nextArrivalAt = 1e6
	state = HandsOnRules.Spawn(state, 0, count)
	state = HandsOnRules.Tick(state, HandsOnStart.WalkInSeconds)
	local ids = {}
	for _, customer in state.customers do
		table.insert(ids, customer.id)
	end
	return state, HandsOnStart.WalkInSeconds, ids
end

local function started(): LeaBreakRules.Break
	local state = R.New()
	R.Step(state, 0, LeaBreak.FirstPlaySeconds, true)
	Equal(R.Step(state, LeaBreak.EverySeconds, 0, true), "Start")
	return state
end

return function(test: (name: string, fn: () -> ()) -> ())
	test("pause de Léa : valeurs décidées ; jamais allumée sans le montant du bonus", function()
		Equal(LeaBreak.FirstPlaySeconds, 600)
		Equal(LeaBreak.EverySeconds, 300)
		Equal(LeaBreak.LastSeconds, 15)
		Equal(LeaBreak.ServeOneIn, 2)
		True(not Features.LeaBreak or LeaBreak.BonusCents > 0, "bonus à décider avant d'allumer la pause")
	end)

	test("pause de Léa : 1re à 10 min de jeu, puis toutes les 5 min, 15 s chacune", function()
		local seen = play(480, 460) -- embauchée à 8 min
		Equal(#seen, 4)
		Equal(seen[1].kind, "Start")
		Equal(seen[1].at, 120)
		Equal(seen[2].kind, "End")
		Equal(seen[2].at, 135)
		Equal(seen[3].at, 420, "5 min d'un début à l'autre")
		Equal(seen[4].at, 435)
	end)

	test("pause de Léa : joueur qui revient ou embauche tardive, un intervalle entier d'abord", function()
		local seen = play(5_000, 310)
		Equal(seen[1].at, 300)
		Equal(play(600, 310)[1].at, 300)
	end)

	test(
		"pause de Léa : rien sans temps de jeu connu, sans Léa ou heure invalide ; éteinte en route, elle revient",
		function()
			local state = R.New()
			Nil(R.Step(state, 1_000, nil, true))
			Nil(state.nextAt)
			Nil(R.Step(state, 1_000, 5_000, false))
			Nil(state.nextAt)
			Nil(R.Step(state, 0 / 0, 5_000, true))
			Nil(state.nextAt)
			local running = started()
			Equal(R.Step(running, LeaBreak.EverySeconds + 1, 0, false), "End")
			Nil(running.nextAt)
			Nil(R.Kept(running, { 1 }))
		end
	)

	test("pause de Léa : coffre ouvert, elle attend sa fermeture puis part 5 s après", function()
		local state = R.New()
		R.Step(state, 0, LeaBreak.FirstPlaySeconds, true)
		local due = LeaBreak.EverySeconds
		for t = due - 3, due + 20 do
			Nil(R.Step(state, t, 0, true, true), "jamais pendant le coffre")
		end
		local closed = due + 20
		Nil(R.Step(state, closed + LeaBreak.AfterChestSeconds - 1, 0, true, false))
		Equal(R.Step(state, closed + LeaBreak.AfterChestSeconds, 0, true, false), "Start")
		Equal(state.endsAt, closed + LeaBreak.AfterChestSeconds + LeaBreak.LastSeconds, "durée entière")
	end)

	test("pause de Léa : coffre loin de la pause, l'heure prévue ne bouge pas", function()
		local state = R.New()
		R.Step(state, 0, LeaBreak.FirstPlaySeconds, true)
		Nil(R.Step(state, 10, 0, true, true))
		Equal(state.nextAt, LeaBreak.EverySeconds)
	end)

	test("pause de Léa : coffre ouvert en pleine pause, annulée si rien tamponné, gardée sinon", function()
		local state = started()
		local at = LeaBreak.EverySeconds + 2
		Equal(R.Step(state, at, 0, true, true), "End")
		Equal(R.Bonus(state), 0)
		Equal(state.nextAt, at + LeaBreak.AfterChestSeconds)
		local helped = started()
		R.Served(helped)
		Nil(R.Step(helped, at, 0, true, true), "déjà aidée : elle finit sa pause")
		Equal(R.Step(helped, LeaBreak.EverySeconds + LeaBreak.LastSeconds, 0, true, true), "End")
		Equal(R.Bonus(helped), LeaBreak.BonusCents)
		Equal(helped.nextAt, 2 * LeaBreak.EverySeconds)
	end)

	test("pause de Léa : un client sur deux laissé au joueur, chacun réparti une seule fois", function()
		Nil(R.Kept(R.New(), { 1, 2 }), "elle travaille : aucun client laissé")
		local state = started()
		local kept = R.Kept(state, { 1, 2, 3, 4 }) :: { [number]: boolean }
		True(kept[1] and kept[3] and not kept[2] and not kept[4])
		local again = R.Kept(state, { 1, 3, 5, 6 }) :: { [number]: boolean }
		True(again[1] and again[3] and again[5] and not again[6], "même répartition au pas suivant")
	end)

	test("pause de Léa : jamais une perte, les clients laissés sont encaissés à son retour", function()
		local customers, now, ids = waiting(4)
		local state = started()
		local at = now + HandsOnStart.LeaStampSeconds
		local during, _, half = HandsOnRules.LeaStamp(customers, at, 0, R.Kept(state, ids))
		Equal(half, 2 * HandsOnStart.StampCents, "à moitié pendant la pause")
		local same, _, none = HandsOnRules.LeaStamp(during, at + 1, 0, R.Kept(state, ids))
		Equal(none, 0)
		True(same == during, "les clients laissés attendent")
		Equal(R.Step(state, LeaBreak.EverySeconds + LeaBreak.LastSeconds, 0, true), "End")
		local _, _, rest = HandsOnRules.LeaStamp(during, at + 2, 0, R.Kept(state, ids))
		Equal(half + rest, 4 * HandsOnStart.StampCents, "le total ne change pas")
	end)

	test("pause de Léa : le joueur tamponne, bonus une fois ; personne n'est payé deux fois", function()
		local customers, now, ids = waiting(2)
		local state = started()
		Equal(R.Bonus(state, 40), 0, "aucun geste, aucun bonus")
		local at = now + HandsOnStart.LeaStampSeconds
		local after, _, lea = HandsOnRules.LeaStamp(customers, at, 0, R.Kept(state, ids))
		local done, outcome = HandsOnRules.Press(after, at, AT_COUNTER)
		Equal(outcome.kind, "Stamp")
		R.Served(state)
		R.Step(state, LeaBreak.EverySeconds + LeaBreak.LastSeconds, 0, true)
		Equal(R.Bonus(state, 40), 40)
		local _, _, late = HandsOnRules.LeaStamp(done, at + 60, 0, R.Kept(state, ids))
		Equal(lea + outcome.cents + late, 2 * HandsOnStart.StampCents)
		R.Served(state)
		Equal(state.byHand, 1, "hors pause : pas compté")
		Equal(R.Step(state, 2 * LeaBreak.EverySeconds, 0, true), "Start")
		Equal(R.Bonus(state, 40), 0, "nouvelle pause : compteur à zéro")
	end)
end
