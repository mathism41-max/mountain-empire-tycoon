--!strict
-- DayCycle.spec : tests du cycle jour / nuit de l'alpha (Utilities/DayCycleRules) avec une horloge injectée : phases, bornes, aube unique, heure affichable, facteur d'arrivées. Propriétaire : lead-luau-developer.
-- Références : docs/design/PHASE4_ALPHA_SPEC.md §3 A2 (DEC-029 point 4), Config/EconomyAlpha.DayCycle.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alpha = require(ReplicatedStorage.Shared.Types.Alpha)
local DayCycleRules = require(ReplicatedStorage.Shared.Utilities.DayCycleRules)
local EconomyAlpha = require(ReplicatedStorage.Shared.Config.EconomyAlpha)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("valeurs de la spec : 15 min de jour, 5 min de nuit, 20 min par jour de jeu, 60 % la nuit", function()
		local c = EconomyAlpha.DayCycle
		Equal(c.DaySeconds, 900)
		Equal(c.NightSeconds, 300)
		Equal(DayCycleRules.CycleSeconds(), 1_200)
		Equal(c.NightArrivalFactor, 0.6)
	end)

	test("phases aux bornes (horloge injectée) : aube, fin du jour, nuit, aube suivante", function()
		local dawn = DayCycleRules.State(0)
		Equal(dawn.dayIndex, 0)
		Equal(dawn.phase, "Day")
		Equal(dawn.secondsIntoPhase, 0)
		Equal(dawn.secondsLeft, 900)
		Equal(dawn.progress, 0)
		Near(dawn.clockTime, 7, 1e-9, "aube à 7 h")
		local lastDay = DayCycleRules.State(899)
		Equal(lastDay.phase, "Day")
		Equal(lastDay.secondsLeft, 1)
		local dusk = DayCycleRules.State(900)
		Equal(dusk.phase, "Night")
		Equal(dusk.secondsIntoPhase, 0)
		Equal(dusk.secondsLeft, 300)
		Near(dusk.clockTime, 19, 1e-9, "crépuscule à 19 h")
		local lastNight = DayCycleRules.State(1_199)
		Equal(lastNight.phase, "Night")
		Equal(lastNight.secondsLeft, 1)
		Equal(lastNight.dayIndex, 0)
		local following = DayCycleRules.State(1_200)
		Equal(following.phase, "Day")
		Equal(following.dayIndex, 1)
	end)

	test("heure affichable : midi au milieu du jour, 1 h au milieu de la nuit, toujours dans [0, 24[", function()
		Near(DayCycleRules.State(450).clockTime, 13, 1e-9)
		Near(DayCycleRules.State(1_050).clockTime, 1, 1e-9)
		for t = 0, 1_199, 7 do
			local clock = DayCycleRules.State(t).clockTime
			True(clock >= 0 and clock < 24, `heure hors bornes à t = {t} : {clock}`)
		end
	end)

	test("os.time() réel : jour et phase déterministes, repère commun à tous les serveurs", function()
		local now = 1_800_000_000 -- multiple de 1 200 : une aube
		local state = DayCycleRules.State(now)
		Equal(state.dayIndex, 1_500_000)
		Equal(state.phase, "Day")
		Equal(state.secondsIntoPhase, 0)
		-- Deux serveurs à la même heure voient le même état (fonction pure).
		local other = DayCycleRules.State(now + 0)
		Equal(other.dayIndex, state.dayIndex)
		Equal(other.phase, state.phase)
		-- Aube du jour et du suivant encadrent l'instant.
		for _, t in { now + 1, now + 899, now + 900, now + 1_199 } do
			local index = DayCycleRules.DayIndex(t)
			True(DayCycleRules.DawnAt(index) <= t and t < DayCycleRules.DawnAt(index + 1), `encadrement à {t}`)
		end
	end)

	test("horloge incohérente : avant le repère, NaN, infini -> jamais d'erreur", function()
		local before = DayCycleRules.State(-1)
		Equal(before.dayIndex, -1)
		Equal(before.phase, "Night")
		Equal(before.secondsLeft, 1)
		local nan = DayCycleRules.State(0 / 0)
		Equal(nan.dayIndex, 0)
		Equal(nan.phase, "Day")
		Equal(DayCycleRules.DayIndex(math.huge), 0)
		Equal(DayCycleRules.DayIndex(0 / 0), 0)
	end)

	test("configuration injectée : autres durées et autre repère", function()
		local config = {
			DaySeconds = 60,
			NightSeconds = 40,
			NightArrivalFactor = 0.5,
			AnchorOffset = 1_000,
			DawnClock = 6,
			DuskClock = 18,
		}
		Equal(DayCycleRules.CycleSeconds(config), 100)
		local s = DayCycleRules.State(1_000 + 160, config)
		Equal(s.dayIndex, 1)
		Equal(s.phase, "Night")
		Equal(s.secondsIntoPhase, 0)
		Equal(DayCycleRules.ArrivalFactor("Night", false, config), 0.5)
		Equal(DayCycleRules.DawnAt(2, config), 1_200)
	end)

	test("facteur d'arrivées : 60 % la nuit sans éclairage, 100 % avec éclairage ou de jour", function()
		Equal(DayCycleRules.ArrivalFactor("Night", false), 0.6)
		Equal(DayCycleRules.ArrivalFactor("Night", true), 1)
		Equal(DayCycleRules.ArrivalFactor("Day", false), 1)
		Equal(DayCycleRules.ArrivalFactor("Day", true), 1)
	end)

	test("boucle simulée à 1 Hz sur 2 jours : 4 changements de phase, 2 aubes, une seule aube par saut", function()
		local previous: Alpha.DayCycleState? = nil
		local phaseChanges, dawns = 0, 0
		for t = 100, 2_500 do
			local state = DayCycleRules.State(t)
			local changed, dawn = DayCycleRules.Transition(previous, state)
			if changed and previous ~= nil then
				phaseChanges += 1
			end
			if dawn then
				dawns += 1
			end
			previous = state
		end
		Equal(phaseChanges, 4, "nuit à 900, aube à 1 200, nuit à 2 100, aube à 2 400")
		Equal(dawns, 2)
		-- Premier état : publication sans aube.
		local first, firstDawn = DayCycleRules.Transition(nil, DayCycleRules.State(0))
		Equal(first, true)
		Equal(firstDawn, false)
		-- Saut d'horloge de 3 jours (serveur gelé) : une seule aube signalée (paiement par indice de jour).
		local _, jumpDawn = DayCycleRules.Transition(DayCycleRules.State(100), DayCycleRules.State(100 + 3 * 1_200))
		Equal(jumpDawn, true)
		-- Retour en arrière (décalage Studio) : changement de phase possible, jamais d'aube.
		local _, backDawn = DayCycleRules.Transition(DayCycleRules.State(1_300), DayCycleRules.State(1_000))
		Equal(backDawn, false)
	end)

	test("le cycle ne lit aucune donnée du joueur ni du client (fonctions pures)", function()
		Nil((DayCycleRules :: any).SetClock, "aucune horloge globale modifiable")
		Equal(table.isfrozen(DayCycleRules), true)
	end)
end
