--!strict
-- AutoServe.spec : encaissement automatique derrière le guichet (DEC-179, test du 14/12 matin ; correction du créateur le même jour : 5 s au lieu de 2,5 s après 150 s sans bouger de 2 studs) : zone côté joueur, cadence, immobilité, créneaux, geste du bras (Utilities/AutoServeRules, appliquées par Services/CounterService). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AutoServeRules = require(Shared.Utilities.AutoServeRules)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local R = AutoServeRules
-- Guichet en (0 ; 10), tapis en (0 ; 0) : le côté joueur est vers -Z (direction guichet -> tapis).
local COUNTER = Vector2.new(0, 10)
local MAT = Vector2.new(0, 0)

return function(test: TestKit.TestFn)
	test("valeurs : 2,5 s, 5 s après 150 s, 2 studs ; zone du client gardée", function()
		Equal(R.Enabled, true, "DEC-179 : encaissement automatique allumé")
		Equal(R.Seconds, WelcomeRules.HandServeSeconds, "cadence normale = 2,5 s")
		Equal(R.Seconds, 2.5)
		Equal(R.IdleServeSeconds, 5, "gains divisés par 2")
		Equal(R.IdleSeconds, 150)
		Equal(R.IdleMoveStuds, 2)
		True(R.Catchup > R.Tick, "le créneau tolère le pas de la boucle")
		True(R.Catchup < R.Seconds, "jamais deux clients d'un coup")
	end)

	test("zone : côté joueur, disque de 8,5 studs, 10 pour en sortir", function()
		True(R.Inside(Vector2.new(0, -5), MAT, COUNTER, false), "derrière le guichet, à 5 studs")
		True(R.Inside(MAT, MAT, COUNTER, false), "sur le tapis")
		True(not R.Inside(Vector2.new(0, -9), MAT, COUNTER, false), "trop loin pour entrer (9 > 8,5)")
		True(R.Inside(Vector2.new(0, -9), MAT, COUNTER, true), "déjà dedans : sort au-delà de 10")
		True(not R.Inside(Vector2.new(0, -10.5), MAT, COUNTER, true), "sorti au-delà de 10")
		True(R.Inside(Vector2.new(0, 2), MAT, COUNTER, false), "vers le comptoir, dans la marge de 2,5")
		True(not R.Inside(Vector2.new(0, 6), MAT, COUNTER, false), "côté des clients : jamais")
		True(not R.Inside(Vector2.new(0 / 0, 0), MAT, COUNTER, false), "position invalide")
		True(R.Inside(Vector2.new(4, 4), MAT, MAT, false), "tapis confondu avec le guichet : disque entier")
		True(R.Inside(Vector2.new(4, 4), MAT, nil, false), "guichet inconnu : disque entier")
	end)

	test("cadence : un client toutes les 2,5 s, créneaux sans glissement", function()
		True(R.Due(nil, 100, R.Seconds), "1er client tout de suite")
		True(not R.Due(100, 102.4, R.Seconds), "trop tôt")
		True(R.Due(100, 102.5, R.Seconds), "à 2,5 s")
		Equal(R.Slot(nil, 100, R.Seconds), 100)
		Equal(R.Slot(100, 102.55, R.Seconds), 102.5, "retard de la boucle : créneau prévu gardé")
		Equal(R.Slot(100, 110, R.Seconds), 110, "longue pause : repart de maintenant")
		True(not R.Due(100, 0 / 0, R.Seconds), "horloge invalide : rien")
		-- Boucle du serveur au pas Tick pendant 60 s : 24 ou 25 clients (60 / 2,5), jamais plus.
		local lastAt: number? = nil
		local served = 0
		local gaps = math.huge
		local t = 0
		while t < 60 do
			if R.Due(lastAt, t, R.Seconds) then
				local slot = R.Slot(lastAt, t, R.Seconds)
				if lastAt then
					gaps = math.min(gaps, slot - lastAt)
				end
				lastAt = slot
				served += 1
			end
			t += R.Tick
		end
		True(served >= 24 and served <= 25, `clients en 60 s : {served}`)
		True(gaps >= R.Seconds - 1e-6, "jamais deux clients à moins de 2,5 s")
	end)

	test("immobilité : 5 s après 150 s sans bouger de 2 studs, retour dès qu'il bouge", function()
		local feet = Vector2.new(1, -3)
		local idle = R.Track(nil, feet, 0)
		Equal(R.Interval(idle, 0), R.Seconds, "entrée dans la zone : cadence normale")
		-- Petits mouvements (moins de 2 studs du repère) : toujours immobile.
		idle = R.Track(idle, feet + Vector2.new(1.5, 0), 100)
		Equal(idle.since, 0, "1,5 stud : même repère")
		Equal(R.Interval(idle, 150), R.Seconds, "150 s pile : pas encore")
		Equal(R.Interval(idle, 150.1), R.IdleServeSeconds, "plus de 150 s : 5 s")
		True(R.IsIdle(idle, 400), "toujours immobile")
		-- Il bouge de 2 studs : cadence normale tout de suite, nouveau repère.
		local moved = R.Track(idle, feet + Vector2.new(0, 2), 400)
		Equal(moved.since, 400, "nouveau repère")
		Equal(R.Interval(moved, 400), R.Seconds, "dès qu'il bouge : 2,5 s")
		Equal(R.Interval(moved, 551), R.IdleServeSeconds, "à nouveau immobile 150 s : 5 s")
		Equal(R.Interval(nil, 1000), R.Seconds, "hors zone : aucun repère")
		-- Boucle de 10 min immobile : 150 s à 2,5 s puis 450 s à 5 s.
		local lastAt: number? = nil
		local served = 0
		local still = R.Track(nil, feet, 0)
		local t = 0
		while t < 600 do
			still = R.Track(still, feet, t)
			local interval = R.Interval(still, t)
			if R.Due(lastAt, t, interval) then
				lastAt = R.Slot(lastAt, t, interval)
				served += 1
			end
			t += R.Tick
		end
		local expected = 150 / R.Seconds + 450 / R.IdleServeSeconds -- 60 + 90
		True(math.abs(served - expected) <= 2, `10 min immobile : {served} clients (≈ {expected})`)
	end)

	test("geste du bras : bref, borné, revenu au repos, plus petit avec « réduire les mouvements »", function()
		local a0, b0 = R.SwingAngles(0, false)
		Equal(a0, 0)
		Equal(b0, 0)
		local aEnd, bEnd = R.SwingAngles(R.SwingSeconds, false)
		Equal(aEnd, 0, "repos à la fin")
		Equal(bEnd, 0)
		local peak = 0
		local step = R.SwingSeconds / 50
		for i = 1, 49 do
			local a, b = R.SwingAngles(i * step, false)
			True(a >= -1e-9 and a <= R.SwingLift + 1e-9, "épaule bornée")
			True(math.abs(b) <= math.abs(R.SwingInward) + 1e-9, "rotation bornée")
			peak = math.max(peak, a)
			local reduced = R.SwingAngles(i * step, true)
			Near(reduced, a * R.ReducedScale, 1e-9, "réduit")
		end
		Near(peak, R.SwingLift, 0.05, "bras levé au sommet")
		True(R.SwingSeconds < R.Seconds, "le geste finit avant le client suivant")
	end)
end
