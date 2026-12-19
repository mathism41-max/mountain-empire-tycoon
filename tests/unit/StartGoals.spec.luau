--!strict
-- StartGoals.spec : premières minutes de la boucle du début (Config/StartGoals, plan du créateur du 2026-12-19) : objectifs du chapitre 1 déduits de la partie, ouverture vers 3 min, boulon facultatif vers 4 min, vue qui attend au comptoir vide, solde qui monte en continu. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HandsOnCameraRules = require(Shared.Utilities.HandsOnCameraRules)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local StartGoals = require(Shared.Config.StartGoals)
local StartGoalsRules = require(Shared.Utilities.StartGoalsRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("objectifs : 4 paires, 20 clients, Léa ; Léa prouve les 20 clients", function()
		Nil(next(StartGoalsRules.Done({ carry4 = false, served = HandsOnStart.LeaUnlockServed - 1, lea = false })))
		True(StartGoalsRules.Done({ carry4 = true, served = 0, lea = false }).LoopCarry4)
		True(StartGoalsRules.Done({ carry4 = false, served = HandsOnStart.LeaUnlockServed, lea = false }).LoopServe20)
		local hired = StartGoalsRules.Done({ carry4 = false, served = 0, lea = true })
		True(hired.LoopLea and hired.LoopServe20)
		Nil(hired.LoopCarry4)
	end)

	test("attribut : aller-retour, lecture méfiante", function()
		local text = StartGoalsRules.Encode({ LoopLea = true, LoopCarry4 = true, Autre = true } :: any)
		Equal(text, "LoopCarry4,LoopLea")
		local parsed = StartGoalsRules.Parse(text)
		True(parsed.LoopLea and parsed.LoopCarry4)
		Nil(parsed.LoopServe20)
		Nil(next(StartGoalsRules.Parse("Autre,TraceSlope")))
		Nil(next(StartGoalsRules.Parse(nil)))
		Nil(next(StartGoalsRules.Parse(string.rep("LoopLea,", 50))), "texte trop long ignoré")
		Equal(StartGoalsRules.Encode({}), "", "menu ouvert, rien de fait")
	end)

	test("menu vers 3 min, boulon vers 4 min, jamais avant la piste, boulon une seule fois", function()
		Equal(StartGoalsRules.MenuReady(true, StartGoals.ObjectivesAfterSeconds - 1), false)
		Equal(StartGoalsRules.MenuReady(true, StartGoals.ObjectivesAfterSeconds), true)
		Equal(StartGoalsRules.MenuReady(false, 999), false)
		Equal(StartGoalsRules.MenuReady(true, 0 / 0), false)
		Equal(StartGoalsRules.BoltReady(true, StartGoals.BoltAfterSeconds - 1, false), false)
		Equal(StartGoalsRules.BoltReady(true, StartGoals.BoltAfterSeconds, false), true)
		Equal(StartGoalsRules.BoltReady(true, 9999, true), false, "déjà fait")
		True(string.match(StartGoalsRules.BoltMarker, "^%a[%w_]*$") ~= nil and #StartGoalsRules.BoltMarker <= 32)
	end)

	test("comptoir vide : la vue attend, s'ouvre au client, sort au plus tard après l'attente", function()
		local v = HandsOnStart.StampView
		local plan = HandsOnCameraRules.WaitPlan(100, 100.2)
		True(HandsOnCameraRules.IsWaiting(plan))
		Equal(plan.viewAt, 100.2)
		Equal(HandsOnCameraRules.ShouldEnd(100 + v.WaitMaxSeconds / 2, plan, true, true), false)
		Equal(HandsOnCameraRules.ShouldEnd(plan.limitAt, plan, true, true), true)
		Equal(HandsOnCameraRules.LeftCounter(plan, v.LeaveStuds + 1), true, "s'éloigner rend la vue")
		Equal(HandsOnCameraRules.IsWaiting(HandsOnCameraRules.Plan(100, 100, true, 2)), false, "lot en cours")
		Equal(HandsOnCameraRules.IsWaiting(nil), false)
	end)

	test("récompense du chapitre 1 : une minute de Léa, jamais 0, jamais au-dessus du plafond", function()
		Equal(StartGoalsRules.ChapterCents(1, 395, 10_000), 390)
		Equal(StartGoalsRules.ChapterCents(1, nil, 10_000), StartGoals.ChapterMinCents)
		Equal(StartGoalsRules.ChapterCents(1, 639, 600), 600)
		Equal(StartGoalsRules.ChapterCents(1, 639, 0), 0)
	end)

	test("solde en continu : seulement l'argent de Léa, à la vitesse des €/s", function()
		Equal(HandsOnRules.SteadySeconds(25, 300, "Lea"), 5)
		Equal(HandsOnRules.SteadySeconds(1, 300, "Lea"), 0.8)
		Equal(HandsOnRules.SteadySeconds(100_000, 300, "Lea"), HandsOnStart.ArrivalSeconds)
		Nil(HandsOnRules.SteadySeconds(25, 300, "Stamp"))
		Nil(HandsOnRules.SteadySeconds(25, nil, "Lea"))
		Nil(HandsOnRules.SteadySeconds(-25, 300, "Lea"))
	end)
end
