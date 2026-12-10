--!strict
-- LoadingVeil.spec : voile de chargement plein écran du démarrage (Utilities/LoadingVeilRules, demande du créateur du
-- 2026-12-10) : quand le lever, délai maximum (jamais bloqué), attente de l'écran de démarrage, fondu, animation douce
-- et « réduire les mouvements », ligne de diagnostic. Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LoadingVeilRules = require(ReplicatedStorage.Shared.Utilities.LoadingVeilRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local R = LoadingVeilRules

local function ready(elapsed: number): LoadingVeilRules.Input
	return {
		elapsed = elapsed,
		gameLoaded = true,
		worldReady = true,
		nearbyPreloaded = true,
		bootReady = true,
	}
end

return function(test: TestKit.TestFn)
	test("Decide : tout prêt après le minimum -> Lift", function()
		Equal(R.Decide(ready(R.MinSeconds)), "Lift")
		Equal(R.Decide(ready(5)), "Lift")
	end)

	test("Decide : jamais levé avant le minimum (pas de clignement)", function()
		Equal(R.Decide(ready(0)), "Wait")
		Equal(R.Decide(ready(R.MinSeconds - 0.01)), "Wait")
	end)

	test("Decide : chaque condition manquante garde le voile", function()
		for _, key in { "gameLoaded", "worldReady", "nearbyPreloaded", "bootReady" } do
			local input = ready(3) :: any
			input[key] = false
			Equal(R.Decide(input), "Wait", key)
		end
	end)

	test("Decide : délai max -> Timeout même si rien n'est prêt (jamais bloqué, < 60 s)", function()
		True(R.MaxSeconds > R.MinSeconds and R.MaxSeconds < 60)
		local nothing: LoadingVeilRules.Input = {
			elapsed = R.MaxSeconds,
			gameLoaded = false,
			worldReady = false,
			nearbyPreloaded = false,
			bootReady = false,
		}
		Equal(R.Decide(nothing), "Timeout")
		nothing.elapsed = R.MaxSeconds - 0.01
		Equal(R.Decide(nothing), "Wait")
		Equal(R.Decide(ready(R.MaxSeconds + 1)), "Timeout")
	end)

	test("Decide : temps invalide (NaN, infini) -> Timeout", function()
		Equal(R.Decide(ready(0 / 0)), "Timeout")
		Equal(R.Decide(ready(math.huge)), "Timeout")
		Equal(R.Decide(ready(-math.huge)), "Timeout")
	end)

	test("BootMayProceed : l'avertissement attend le voile, pas au-delà du garde-fou", function()
		True(R.BootMayProceed(nil, 0), "pas de voile (place de test, aperçu)")
		True(R.BootMayProceed("Done", 0))
		True(R.BootMayProceed("Inconnu", 0), "valeur inconnue : on continue")
		Equal(R.BootMayProceed("Up", 0), false)
		Equal(R.BootMayProceed("Lifting", 5), false, "pendant le fondu")
		Equal(R.BootMayProceed("Up", R.MaxSeconds + R.BootGrace - 0.01), false)
		True(R.BootMayProceed("Up", R.MaxSeconds + R.BootGrace), "voile en échec : plus attendu")
		True(R.BootMayProceed("Up", 0 / 0))
	end)

	test("FadeSeconds : fondu court si « réduire les mouvements »", function()
		Equal(R.FadeSeconds(false), R.FadeNormal)
		Equal(R.FadeSeconds(true), R.FadeReduced)
		True(R.FadeReduced < R.FadeNormal and R.FadeReduced > 0)
	end)

	test("Dots : 1, 2, 3 puis 1 ; valeurs invalides -> 1", function()
		local p = R.DotsPeriod
		Equal(R.Dots(0), 1)
		Equal(R.Dots(p * 1.01), 2)
		Equal(R.Dots(p * 2.01), 3)
		Equal(R.Dots(p * 3.01), 1)
		Equal(R.Dots(-1), 1)
		Equal(R.Dots(0 / 0), 1)
	end)

	test("Breath et DotAlpha : animation douce, figée si « réduire les mouvements »", function()
		for _, t in { 0, 0.4, 1.3, 2.7, 10 } do
			local scale = R.Breath(t, false)
			True(math.abs(scale - 1) <= R.BreathAmplitude + 1e-9, `respiration {t}`)
			Equal(R.Breath(t, true), 1)
			for index = 1, R.FlakeCount do
				local alpha = R.DotAlpha(t, index, false)
				True(alpha >= 0.35 - 1e-9 and alpha <= 1 + 1e-9, `flocon {index} à {t}`)
				Equal(R.DotAlpha(t, index, true), 1)
			end
		end
		-- Le flocon du milieu de son tiers est le plus allumé.
		Near(R.DotAlpha(R.FlakePeriod * 0.5 / R.FlakeCount, 1, false), 1, 1e-6)
		Equal(R.Breath(0 / 0, false), 1)
	end)

	test("Summary : ligne [LoadingVeil] lisible", function()
		local line = R.Summary("Lift", 3.456, ready(3.456))
		True(string.find(line, "[LoadingVeil] levé après 3.46 s (prêt)", 1, true) ~= nil, line)
		local late: LoadingVeilRules.Input = ready(20)
		late.worldReady = false
		local timeout = R.Summary("Timeout", 20, late)
		True(string.find(timeout, "(délai max)", 1, true) ~= nil, timeout)
		True(string.find(timeout, "monde non", 1, true) ~= nil, timeout)
	end)

	test("Attributs locaux : noms attendus (recopiés dans ReplicatedFirst/MET_LoadingVeil)", function()
		Equal(R.Attributes.State, "MET_LoadingVeil")
		Equal(R.Attributes.WorldReady, "MET_VeilWorldReady")
		Equal(R.Attributes.BootReady, "MET_VeilBootReady")
	end)
end
