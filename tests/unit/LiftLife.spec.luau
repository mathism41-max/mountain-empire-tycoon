--!strict
-- LiftLife.spec : DEC-103 (petits détails du télésiège) : passages des sièges à l'embarquement et sur les poulies (bouffée de neige, grincement), gestes de la file (salut, mains frottées, rien), coupés par « réduire les mouvements ». Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChairCycle = require(ReplicatedStorage.Shared.Utilities.ChairCycle)
local TestKit = require(script.Parent.TestKit)
local VisitorMotion = require(ReplicatedStorage.Shared.Utilities.VisitorMotion)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local SUPPORTS = { Vector3.new(0, 10, 0), Vector3.new(0, 50, -200), Vector3.new(0, 90, -400) }

local function build(): ChairCycle.Loop
	local loop = ChairCycle.Build(SUPPORTS, 5, 10, 40, 0.5, 1)
	assert(loop, "boucle construite")
	return loop
end

return function(test: TestKit.TestFn)
	test("PassIndex : un passage toutes les spacing / speed secondes", function()
		local loop = build()
		local s = loop.boardS
		local period = loop.spacing / loop.speed
		local t0 = (s + 250 * loop.spacing) / loop.speed -- juste au passage d'un siège
		local first = ChairCycle.PassIndex(loop, s, t0 + 0.01)
		Equal(ChairCycle.PassIndex(loop, s, t0 + period * 0.5), first, "pas de passage entre deux sièges")
		Equal(ChairCycle.PassIndex(loop, s, t0 + period + 0.01), first + 1, "un siège de plus")
		Equal(ChairCycle.PassIndex(loop, s, t0 + 10 * period + 0.01), first + 10, "dix sièges")
		Equal(ChairCycle.PassIndex(loop, 0 / 0, t0), 0, "NaN")
		Equal(ChairCycle.PassIndex(loop, s, math.huge), 0, "infini")
	end)

	test("PassIndex : le passage tombe quand un siège est à l'abscisse", function()
		local loop = build()
		local s = loop.boardS
		local t = 500.123
		local previous = ChairCycle.PassIndex(loop, s, t)
		local stepStuds = loop.spacing / 50
		local changes = 0
		for step = 1, 100 do
			local now = t + step * stepStuds / loop.speed
			local index = ChairCycle.PassIndex(loop, s, now)
			if index ~= previous then
				changes += 1
				local k = ChairCycle.NearestSeat(loop, s, now)
				local gap = math.abs(ChairCycle.SeatDistance(loop, k, now) - s)
				local wrapped = math.min(gap, loop.length - gap)
				True(wrapped <= stepStuds + 1e-6, "un siège vient de passer l'abscisse")
			end
			previous = index
		end
		Equal(changes, 2, "deux passages sur deux espacements")
	end)

	test("WheelTurnS : milieu des demi-tours", function()
		local loop = build()
		local top = ChairCycle.WheelTurnS(loop, 2)
		local bottom = ChairCycle.WheelTurnS(loop, 1)
		True(top > loop.upLength and top < loop.topArcEnd, "demi-tour amont")
		True(bottom > loop.downEnd and bottom < loop.length, "demi-tour aval")
		local point = ChairCycle.PointAt(loop, top)
		Near(
			(Vector3.new(point.X, 0, point.Z) - Vector3.new(SUPPORTS[3].X, 0, SUPPORTS[3].Z)).Magnitude,
			5,
			1e-3,
			"sur la poulie"
		)
	end)

	test("Gestes de la file : un tiers salue, un tiers se frotte les mains, un tiers rien", function()
		local counts: { [string]: number } = { Wave = 0, Rub = 0, None = 0 }
		for id = 1, 300 do
			local kind = VisitorMotion.GestureKind(id)
			counts[kind] += 1
			Equal(VisitorMotion.GestureKind(id), kind, "stable")
		end
		Equal(counts.Wave, 100)
		Equal(counts.Rub, 100)
		Equal(counts.None, 100)
	end)

	test("QueueGesture : de temps en temps, jamais avec réduire les mouvements", function()
		local id = 3 -- salue
		Equal(VisitorMotion.GestureKind(id), "Wave")
		local active = 0
		local steps = 1100
		for step = 0, steps - 1 do
			local now = step * VisitorMotion.GesturePeriod / steps * 3
			local kind, progress = VisitorMotion.QueueGesture(now, id, false)
			if kind ~= "None" then
				active += 1
				True(progress >= 0 and progress <= 1, "avancement borné")
			end
			local calm = VisitorMotion.QueueGesture(now, id, true)
			Equal(calm, "None", "réduire les mouvements : aucun geste")
		end
		local share = active / steps
		Near(share, VisitorMotion.GestureSeconds / VisitorMotion.GesturePeriod, 0.03, "part du temps en geste")
		Equal(VisitorMotion.QueueGesture(1, 2, false), "None", "visiteur sans geste")
		Equal(VisitorMotion.QueueGesture(0 / 0, 3, false), "None", "NaN")
	end)

	test("Angles : enveloppe douce, bras levé au milieu, rien aux bords", function()
		Near(VisitorMotion.GestureEnvelope(0), 0, 1e-9)
		Near(VisitorMotion.GestureEnvelope(1), 0, 1e-9)
		Near(VisitorMotion.GestureEnvelope(0.5), 1, 1e-9)
		Near(VisitorMotion.WaveAngle(0, 12.3), 0, 1e-9, "bras baissé au début")
		local mid = VisitorMotion.WaveAngle(0.5, 0)
		Near(mid, VisitorMotion.WaveRaise, 1e-6, "bras levé")
		local pitch, jitter = VisitorMotion.RubAngles(0.5, 0.1)
		Near(pitch, VisitorMotion.RubPitch, 1e-6)
		True(math.abs(jitter) <= VisitorMotion.RubJitter + 1e-9)
		True(math.abs(VisitorMotion.Shiver(0.5, 0.37)) <= VisitorMotion.ShiverYaw + 1e-9, "frisson léger")
	end)
end
