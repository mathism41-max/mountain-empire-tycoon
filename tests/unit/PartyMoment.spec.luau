--!strict
-- PartyMoment.spec : moment Fête ×2 (docs/design/SCENARIO_FETE_X2.md) et scénarios Mythique et Divin (Utilities/PartyMomentRules, Utilities/ChestStoryRules). Règles pures. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ChestArenaRules = require(Shared.Utilities.ChestArenaRules)
local ChestStoryRules = require(Shared.Utilities.ChestStoryRules)
local PartyMomentRules = require(Shared.Utilities.PartyMomentRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near, Nil = TestKit.Equal, TestKit.True, TestKit.Near, TestKit.Nil
local P = PartyMomentRules
local S = ChestStoryRules

return function(test: TestKit.TestFn)
	test("Fête : version de 5 s, puis 2 s (2e Fête de la session ou plus de 20 s d'attente)", function()
		Equal(P.PlanFor(false, 0).endAt, 5)
		Equal(P.PlanFor(false, 20).endAt, 5)
		Equal(P.PlanFor(false, 21).endAt, 2)
		Equal(P.PlanFor(true, 0).endAt, 2)
	end)

	test("Fête : lancement, temps ajouté, reconnexion, fin", function()
		Equal(P.Change(0, 1300, 1000), "Launch")
		Equal(P.Change(900, 1300, 1000), "Launch", "ancienne Fête déjà finie")
		Equal(P.Change(1100, 1300, 1000), "Extend")
		Equal(P.Change(1300, 1300, 1000), "None")
		Equal(P.Change(nil, 1300, 1000), "Resume", "reconnexion : rien n'est rejoué")
		Equal(P.Change(1100, 0, 1000), "None")
		Equal(P.Change(0, 0 / 0, 1000), "None")
	end)

	test("Fête : la lumière baisse puis revient, jamais de flash", function()
		for _, plan in { P.Full, P.Short } do
			for _, soft in { false, true } do
				for step = 0, 120 do
					local dim = P.Dim(plan, step / 20, soft)
					True(dim <= 0 and dim >= -0.2, "jamais plus clair que la normale")
				end
				Near(P.Dim(plan, plan.boomAt + 0.7, soft), 0, 1e-9)
				Near(P.Warm(plan, plan.endAt, soft), 1, 1e-9)
			end
		end
	end)

	test("Fête : le titre rebondit une fois et se pose ; calme : pas de rebond", function()
		Equal(P.TitleScale(P.Full, 0.5, false), 0)
		True(P.TitleScale(P.Full, 0.96, false) > 1.1, "dépasse")
		Near(P.TitleScale(P.Full, 1.3, false), 1, 1e-6)
		Equal(P.TitleScale(P.Full, 0.8, true), 1)
	end)

	test("Fête : chaque skieur saute une fois au lancement, pas tous ensemble", function()
		local starts: { [number]: boolean } = {}
		for id = 1, 15 do
			local top, first = 0, nil :: number?
			for step = 0, 500 do
				local t = step / 100
				local height = P.LaunchHop(P.Full, id, t)
				if height > 0 and first == nil then
					first = t
				end
				top = math.max(top, height)
				if t < P.Full.hopFrom or t > P.Full.hopTo then
					Equal(height, 0, "dans la fenêtre seulement")
				end
			end
			True(top > P.HopStuds * 0.95 and top <= P.HopStuds, "un vrai saut")
			starts[math.floor((first or 0) * 10)] = true
		end
		local groups = 0
		for _ in starts do
			groups += 1
		end
		True(groups >= 4, `départs étalés : {groups}`)
	end)

	test("Fête : compte à rebours rouge des 10 dernières secondes", function()
		Nil(P.Countdown(1000, 989))
		Equal(P.Countdown(1000, 990), 10)
		Equal(P.Countdown(1000, 999.5), 1)
		Nil(P.Countdown(1000, 1000))
		Nil(P.Countdown(nil, 1000))
	end)

	test("Fête : ce qu'elle a rapporté = avec moins sans", function()
		Equal(P.GainPart(1000, 2), 500)
		Near(P.GainPart(240, 2.4 / 1.44), 96, 1e-6, "affiche et soir : 240 au lieu de 144")
		Equal(P.GainPart(1000, 1), 0)
		Equal(P.GainPart(1000, 0.5), 0)
		Equal(P.GainPart(-5, 2), 0)
		Equal(P.GainPart(0 / 0, 2), 0)
		Equal(P.GainPart(1000, math.huge), 0)
	end)

	test("Coffres : scénario seulement en version complète, drapeau allumé", function()
		local mythic = ChestArenaRules.Timeline("Mythic")
		local divine = ChestArenaRules.Timeline("Divine")
		Equal(S.Of(mythic, true), "Mythic")
		Equal(S.Of(divine, true), "Divine")
		Equal(S.Of(ChestArenaRules.Timeline("Limited"), true), "Divine", "en attendant la sienne")
		Equal(S.Of(ChestArenaRules.Timeline("Legendary"), true), "None")
		Equal(S.Of(mythic, false), "None")
		Equal(S.Of(ChestArenaRules.ChainTimeline("Mythic"), true), "None", "lots : inchangés")
		Equal(S.Of(ChestArenaRules.SkipTimeline("Divine"), true), "None", "« Passer » : inchangé")
	end)

	test("Mythique : noir et braise, puis fissures, éclats figés avant l'ouverture, coffre reposé", function()
		local tl = ChestArenaRules.Timeline("Mythic")
		local dark = tl.falseEndUntil - 0.1
		Equal(S.Ember(tl, tl.falseEnd), 0)
		Near(S.Ember(tl, dark), 1, 1e-6)
		Near(S.Blackout(tl, dark), 1, 1e-6)
		Equal(S.Blackout(tl, tl.falseEndUntil), 0)
		Equal(S.FloorCracks(tl, tl.falseEndUntil), 0)
		Near(S.FloorCracks(tl, tl.openAt), 1, 1e-6)
		Near(S.WallCracks(tl, tl.openAt), 1, 1e-6)
		Near(S.Gloom(tl, tl.openAt), 1, 1e-6)
		for index = 1, S.Shards do
			local a, floatA = S.Shard(tl, tl.openAt - 0.49, index, S.Shards)
			local b, floatB = S.Shard(tl, tl.openAt - 0.01, index, S.Shards)
			Near(a, b, 1e-9, "figé")
			Near(floatA, floatB, 1e-9, "figé")
		end
		Near(S.ChestLift(tl, tl.openAt - 0.1), S.ChestLiftStuds, 1e-6)
		Near(S.ChestLift(tl, tl.openAt + 0.3), 0, 1e-9)
		Equal(S.ChestLift(tl, tl.openAt - 0.1, true), 0, "mouvements réduits")
	end)

	test("Divin : compteur effacé, ombre entre deux, portes une par une, aurore à l'horizon", function()
		local tl = ChestArenaRules.Timeline("Divine")
		Equal(S.CounterAlpha(tl, tl.falseEndUntil), 1)
		Equal(S.CounterAlpha(tl, tl.summitAt), 0)
		Equal(S.CounterAlpha(tl, tl.riseEnd), 1)
		Nil(S.Shadow(tl, tl.summitAt))
		Near(S.Shadow(tl, tl.summitAt + 3.5) or 0, 0.5, 1e-9)
		Nil(S.Shadow(tl, tl.doorsAt))
		Near(S.Sunrise(tl, tl.doorsAt), 1, 1e-6)
		local at = tl.doorsAt + 0.4
		True(S.DoorRise(tl, at, 1, 1, false) > S.DoorRise(tl, at, 2, 1, false), "la 1re d'abord")
		Equal(S.DoorRise(tl, at, 3, 1, false), 0)
		Equal(S.DoorsReady(tl, at, 1, 3), false)
		Equal(S.DoorsReady(tl, tl.doorsAt + 1.6, 1, 3), true)
		Near(S.DoorRise(tl, tl.doorPick + 0.8, 1, 1, true), 0, 1e-9)
		Equal(S.Aurora(tl, tl.openAt), 0)
		Near(S.AuroraColumn(S.Aurora(tl, tl.openAt + 3), 1), 1, 1e-6)
	end)
end
