--!strict
-- GroomerFx.spec : DEC-102 (dameuse réaliste) : détail selon la distance, neige devant la lame (avance seulement, selon la vitesse), marche arrière, phares, gyrophares (réduire les mouvements), son du moteur, anneau et effacement des traces de damage, configuration GroomerFx. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GroomerFx = require(ReplicatedStorage.Shared.Config.GroomerFx)
local GroomerFxRules = require(ReplicatedStorage.Shared.Utilities.GroomerFxRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

return function(test: TestKit.TestFn)
	test("Detail : proche, moyen, rien au-delà", function()
		Equal(GroomerFxRules.Detail(0), "Near")
		Equal(GroomerFxRules.Detail(GroomerFx.NearStuds), "Near")
		Equal(GroomerFxRules.Detail(GroomerFx.NearStuds + 1), "Mid")
		Equal(GroomerFxRules.Detail(GroomerFx.FarStuds), "Mid")
		Equal(GroomerFxRules.Detail(GroomerFx.FarStuds + 1), "Off")
		Equal(GroomerFxRules.Detail(0 / 0), "Off", "NaN")
		Equal(GroomerFxRules.Detail(math.huge), "Off", "infini")
		Equal(GroomerFxRules.Detail(-5), "Off", "négatif")
	end)

	test("BladeRate : neige seulement en avançant, selon la vitesse", function()
		local max = GroomerFx.BladeMaxRate
		Equal(GroomerFxRules.BladeRate(0, max, "Particles", "Near"), 0, "à l'arrêt")
		Equal(GroomerFxRules.BladeRate(-5, max, "Particles", "Near"), 0, "marche arrière")
		Equal(GroomerFxRules.BladeRate(GroomerFx.BladeMinSpeed - 0.1, max, "Particles", "Near"), 0, "trop lent")
		local slow = GroomerFxRules.BladeRate(GroomerFx.BladeMinSpeed + 1, max, "Particles", "Near")
		local fast = GroomerFxRules.BladeRate(GroomerFx.BladeMaxSpeed, max, "Particles", "Near")
		True(slow > 0 and slow < fast, "l'intensité suit la vitesse")
		Near(fast, max, 1e-6, "débit plein à la vitesse max")
		Near(GroomerFxRules.BladeRate(GroomerFx.BladeMaxSpeed * 3, max, "Particles", "Near"), max, 1e-6, "plafonné")
		Equal(GroomerFxRules.BladeRate(20, max, "None", "Near"), 0, "effets coupés")
		Equal(GroomerFxRules.BladeRate(20, max, "Mesh", "Near"), 0, "mode performance")
		Equal(GroomerFxRules.BladeRate(20, max, "Particles", "Mid"), 0, "loin")
		Equal(GroomerFxRules.BladeRate(0 / 0, max, "Particles", "Near"), 0, "NaN")
		Near(
			GroomerFxRules.BladeRate(GroomerFx.BladeMaxSpeed, max, "Particles", "Near", true),
			max * GroomerFx.ReducedRateFactor,
			1e-6,
			"effets réduits"
		)
	end)

	test("Reversing : bip seulement en marche arrière nette", function()
		True(not GroomerFxRules.Reversing(5), "en avant")
		True(not GroomerFxRules.Reversing(0), "arrêt")
		True(not GroomerFxRules.Reversing(-GroomerFx.ReverseMinSpeed / 2), "petit recul du lissage")
		True(GroomerFxRules.Reversing(-GroomerFx.ReverseMinSpeed - 0.5), "marche arrière")
		True(not GroomerFxRules.Reversing(0 / 0), "NaN")
	end)

	test("Headlights : soir et nuit, mode bas sans SpotLight", function()
		local light, glass = GroomerFxRules.Headlights(true, "Near", false)
		True(light and glass, "nuit")
		light, glass = GroomerFxRules.Headlights(false, "Near", false)
		True(not light and not glass, "jour")
		light, glass = GroomerFxRules.Headlights(true, "Mid", true)
		True(not light and glass, "mode bas : verre seulement")
		light, glass = GroomerFxRules.Headlights(true, "Off", false)
		True(not light and not glass, "trop loin")
	end)

	test("Beacon : tourne en travaillant, fixe avec réduire les mouvements", function()
		Equal(GroomerFxRules.Beacon("Driving", "Near", false), "Spin")
		Equal(GroomerFxRules.Beacon("Driving", "Mid", false), "Spin")
		Equal(GroomerFxRules.Beacon("Driving", "Near", true), "Steady", "réduire les mouvements : pas de rotation")
		Equal(GroomerFxRules.Beacon("Boarding", "Near", false), "Off", "sortie du garage")
		Equal(GroomerFxRules.Beacon("Done", "Near", false), "Off", "fin")
		Equal(GroomerFxRules.Beacon("Driving", "Off", false), "Off", "trop loin")
		Equal(GroomerFxRules.Beacon(nil, "Near", false), "Off")
	end)

	test("BeaconAngle : tour complet, deux feux opposés", function()
		local period = 1 / GroomerFx.BeaconTurnsPerSecond
		Near(GroomerFxRules.BeaconAngle(0, 1), 0, 1e-6)
		local turn = GroomerFxRules.BeaconAngle(period, 1)
		True(math.min(turn, 2 * math.pi - turn) < 1e-4, "un tour")
		Near(GroomerFxRules.BeaconAngle(0, 2), math.pi, 1e-6, "opposition de phase")
		local angle = GroomerFxRules.BeaconAngle(12345.6, 1)
		True(angle >= 0 and angle < 2 * math.pi, "borné")
		Near(GroomerFxRules.BeaconAngle(0 / 0, 1), 0, 1e-6, "NaN")
	end)

	test("Engine : régime selon la vitesse, muet loin", function()
		local p0, v0 = GroomerFxRules.Engine(0, "Near")
		local p1, v1 = GroomerFxRules.Engine(GroomerFx.BladeMaxSpeed, "Near")
		Near(p0, GroomerFx.EnginePitchIdle, 1e-6)
		Near(v0, GroomerFx.EngineVolumeIdle, 1e-6)
		Near(p1, GroomerFx.EnginePitchFull, 1e-6)
		Near(v1, GroomerFx.EngineVolumeFull, 1e-6)
		local pBack = GroomerFxRules.Engine(-GroomerFx.BladeMaxSpeed, "Near")
		Near(pBack, GroomerFx.EnginePitchFull, 1e-6, "marche arrière : même régime")
		local _, vFar = GroomerFxRules.Engine(10, "Mid")
		Equal(vFar, 0, "loin : muet")
		True(GroomerFx.EngineVolumeFull <= 1, "volume <= 1 (skill roblox-audio)")
		True(GroomerFx.ReverseVolume <= 1)
	end)

	test("TrailSegments : budget par dameuse, longueur constante", function()
		for tracks = 0, 3 do
			local n = GroomerFxRules.TrailSegments(tracks, GroomerFx.TrailSegmentStuds)
			True(n >= 1 and n <= GroomerFx.TrailMaxSegments, `réglage {tracks}`)
		end
		True(GroomerFxRules.TrailSegments(0, 8) < GroomerFxRules.TrailSegments(3, 8), "Off plus court que Long")
		Equal(GroomerFxRules.TrailSegments(3, 16), math.ceil(GroomerFx.TrailSegments[3] / 2), "bandes de 16 studs")
		Equal(GroomerFxRules.TrailSegments(nil, 8), GroomerFx.TrailSegments[1], "défaut")
		Equal(GroomerFxRules.TrailSegments(99, 8), GroomerFx.TrailSegments[1], "valeur inconnue")
		True(GroomerFxRules.TrailSegments(3, 0.5) <= GroomerFx.TrailMaxSegments, "plafond")
	end)

	test("RingNext : anneau, le plus ancien est réutilisé", function()
		Equal(GroomerFxRules.RingNext(1, 3), 2)
		Equal(GroomerFxRules.RingNext(2, 3), 3)
		Equal(GroomerFxRules.RingNext(3, 3), 1)
		Equal(GroomerFxRules.RingNext(5, 0), 1)
		local seen: { [number]: boolean } = {}
		local index = 1
		for _ = 1, 40 do
			seen[index] = true
			index = GroomerFxRules.RingNext(index, 7)
			True(index >= 1 and index <= 7)
		end
		for slot = 1, 7 do
			True(seen[slot] == true, `case {slot} utilisée`)
		end
	end)

	test("TrailFade : tenue, effacement lent, usure de la neige", function()
		Equal(GroomerFxRules.TrailFade(0, nil, nil), 0)
		Equal(GroomerFxRules.TrailFade(GroomerFx.TrailHoldSeconds, nil, nil), 0, "encore pleine")
		Near(
			GroomerFxRules.TrailFade(GroomerFx.TrailHoldSeconds + GroomerFx.TrailFadeSeconds / 2, nil, nil),
			0.5,
			1e-6,
			"à mi-fondu"
		)
		Equal(GroomerFxRules.TrailFade(GroomerFx.TrailHoldSeconds + GroomerFx.TrailFadeSeconds + 1, nil, nil), 1)
		Near(GroomerFxRules.TrailFade(0, 90, 90 - GroomerFx.TrailWearSpan / 2), 0.5, 1e-6, "neige usée")
		Equal(GroomerFxRules.TrailFade(0, 90, 95), 0, "neige meilleure : rien")
		Equal(GroomerFxRules.TrailFade(0, 90, 0), 1, "neige ruinée : disparue")
		Equal(GroomerFxRules.TrailFade(0 / 0, 0 / 0, 50), 0, "NaN")
	end)

	test("TrailTransparency et RibOffsets", function()
		Near(GroomerFxRules.TrailTransparency(0.2, 0), 0.2, 1e-6)
		Near(GroomerFxRules.TrailTransparency(0.2, 1), 1, 1e-6)
		Near(GroomerFxRules.TrailTransparency(0, 0.5), 0.5, 1e-6)
		local ribs = GroomerFxRules.RibOffsets(10, 5)
		Equal(#ribs, 5)
		Near(ribs[1], -4, 1e-6)
		Near(ribs[3], 0, 1e-6, "strie centrale")
		Near(ribs[5], 4, 1e-6)
		Equal(#GroomerFxRules.RibOffsets(10, 0), 0, "qualité basse : aucune strie")
		Equal(#GroomerFxRules.RibOffsets(0 / 0, 5), 0)
	end)

	test("TrailOn : pendant le damage seulement", function()
		True(GroomerFxRules.TrailOn("Driving", "Near"))
		True(GroomerFxRules.TrailOn("Driving", "Mid"))
		True(not GroomerFxRules.TrailOn("Driving", "Off"))
		True(not GroomerFxRules.TrailOn("Boarding", "Near"))
		True(not GroomerFxRules.TrailOn("Done", "Near"))
	end)

	test("Config GroomerFx : budget PS5", function()
		True(table.isfrozen(GroomerFx), "gelée")
		True(GroomerFx.TrailMaxSegments <= 40, "quelques dizaines de segments au plus")
		True(GroomerFx.TrailRibs <= 6, "stries bornées")
		True(GroomerFx.BladeMaxRate <= 80 and GroomerFx.ChunkMaxRate <= 12, "particules bornées")
		True(GroomerFx.NearStuds < GroomerFx.FarStuds)
		True(typeof(GroomerFx.EngineSoundId) == "string" and typeof(GroomerFx.ReverseSoundId) == "string")
	end)
end
