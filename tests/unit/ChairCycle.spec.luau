--!strict
-- ChairCycle.spec : DEC-099 point 1 : boucle du câble du télésiège (montée à droite, demi-tours, descente), cycle déterministe des sièges, attribution d'un siège et d'une place à un joueur, garde-corps, poulies, forme publiée ChairPath, configuration ChairLift. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChairCycle = require(ReplicatedStorage.Shared.Utilities.ChairCycle)
local ChairLift = require(ReplicatedStorage.Shared.Config.ChairLift)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

-- Ligne droite de 400 studs vers -Z (comme la ligne EmileChair), 3 appuis, montée de 80 studs.
local SUPPORTS = { Vector3.new(0, 10, 0), Vector3.new(0, 50, -200), Vector3.new(0, 90, -400) }
local OFFSET, SPEED, SPACING = 5, 10, 40

local function build(): ChairCycle.Loop
	local loop = ChairCycle.Build(SUPPORTS, OFFSET, SPEED, SPACING, 0.5, 1)
	assert(loop, "boucle construite")
	return loop
end

return function(test: TestKit.TestFn)
	test("Build : longueur, branches, sièges, poulies", function()
		local loop = build()
		local span = (SUPPORTS[3] - SUPPORTS[1]).Magnitude
		Near(loop.upLength, span, 1e-3, "montée = longueur des appuis")
		Near(loop.topArcEnd - loop.upLength, math.pi * OFFSET, 1e-3, "demi-tour amont")
		Near(loop.downEnd - loop.topArcEnd, span, 1e-3, "descente")
		Near(loop.length, 2 * span + 2 * math.pi * OFFSET, 1e-3, "boucle complète")
		Equal(loop.seatCount, math.round(loop.length / SPACING))
		Near(loop.spacing * loop.seatCount, loop.length, 1e-6, "espacement réel")
		Equal(#loop.wheels, 2)
		Equal(loop.wheels[1].center, SUPPORTS[1])
		Equal(loop.wheels[2].center, SUPPORTS[3])
		Near(loop.direction.Z, -1, 1e-6, "monte vers -Z")
		Near(loop.right.X, 1, 1e-6, "droite = +X (Cable_R du kit)")
		Near(loop.boardS, 0.5, 1e-6)
		Near(loop.unloadS, loop.upLength + 1, 1e-6)
	end)

	test("Build : lignes refusées", function()
		Nil(ChairCycle.Build({ Vector3.zero }, OFFSET, SPEED, SPACING, 0, 0), "un seul appui")
		Nil(ChairCycle.Build({ Vector3.zero, Vector3.new(0, 50, -4) }, OFFSET, SPEED, SPACING, 0, 0), "trop court")
		Nil(ChairCycle.Build(SUPPORTS, 0, SPEED, SPACING, 0, 0), "écart nul")
		Nil(ChairCycle.Build(SUPPORTS, OFFSET, 0, SPACING, 0, 0), "vitesse nulle")
		Nil(ChairCycle.Build(SUPPORTS, OFFSET, 0 / 0, SPACING, 0, 0), "vitesse NaN")
		Nil(ChairCycle.Build({ Vector3.zero, Vector3.new(math.huge, 0, 0) }, OFFSET, SPEED, SPACING, 0, 0), "infini")
		local many = {}
		for index = 1, 65 do
			many[index] = Vector3.new(0, 0, -index * 10)
		end
		Nil(ChairCycle.Build(many, OFFSET, SPEED, SPACING, 0, 0), "plus de 64 appuis")
	end)

	test("PointAt : montée à droite, descente à gauche, boucle continue", function()
		local loop = build()
		local start, tangent = ChairCycle.PointAt(loop, 0)
		Near((start - (SUPPORTS[1] + Vector3.new(OFFSET, 0, 0))).Magnitude, 0, 1e-3, "départ : appui aval + droite")
		True(tangent.Z < 0 and tangent.Y > 0, "monte vers -Z")
		local top = ChairCycle.PointAt(loop, loop.upLength)
		Near((top - (SUPPORTS[3] + Vector3.new(OFFSET, 0, 0))).Magnitude, 0, 1e-3, "haut de la montée")
		local down, downTangent = ChairCycle.PointAt(loop, loop.topArcEnd + 1)
		Near(down.X, -OFFSET, 1e-3, "descente à gauche")
		True(downTangent.Z > 0, "descend vers +Z")
		local apex = ChairCycle.PointAt(loop, loop.upLength + math.pi * OFFSET / 2)
		Near(apex.Z, SUPPORTS[3].Z - OFFSET, 1e-3, "demi-tour amont côté amont")
		-- Continuité : petits pas tout autour de la boucle.
		local previous = ChairCycle.PointAt(loop, 0)
		local worst = 0
		for step = 1, 400 do
			local point = ChairCycle.PointAt(loop, loop.length * step / 400)
			worst = math.max(worst, (point - previous).Magnitude)
			previous = point
		end
		True(worst <= loop.length / 400 + 1e-3, `pas maximal {worst}`)
		Near((ChairCycle.PointAt(loop, loop.length) - start).Magnitude, 0, 1e-3, "boucle fermée")
		Near((ChairCycle.PointAt(loop, -1) - ChairCycle.PointAt(loop, loop.length - 1)).Magnitude, 0, 1e-3, "s < 0")
	end)

	test("SeatCFrame : siège sous le câble, horizontal, dans le sens de la marche", function()
		local loop = build()
		local cframe = ChairCycle.SeatCFrame(loop, 100, ChairLift.GripDrop)
		local cable = ChairCycle.PointAt(loop, 100)
		Near(cable.Y - cframe.Position.Y, ChairLift.GripDrop, 1e-3, "suspente")
		Near(cframe.LookVector.Y, 0, 1e-6, "siège horizontal")
		True(cframe.LookVector.Z < -0.99, "regarde vers l'amont")
	end)

	test("Cycle : déterministe, espacement constant, NextSeat, NearestSeat", function()
		local loop = build()
		local t = 1_800_000_123.25
		Equal(ChairCycle.SeatDistance(loop, 3, t), ChairCycle.SeatDistance(loop, 3, t), "même heure, même place")
		local gap = (ChairCycle.SeatDistance(loop, 1, t) - ChairCycle.SeatDistance(loop, 0, t)) % loop.length
		Near(gap, loop.spacing, 1e-3, "espacement")
		local advanced = ChairCycle.SeatDistance(loop, 0, t + 2) - ChairCycle.SeatDistance(loop, 0, t)
		Near(advanced % loop.length, 2 * SPEED, 1e-3, "vitesse")
		local seat, at = ChairCycle.NextSeat(loop, loop.boardS, t)
		True(at >= t and at - t <= loop.spacing / SPEED + 1e-6, "un siège passe au plus tard après un intervalle")
		Near(ChairCycle.SeatDistance(loop, seat, at), loop.boardS, 1e-3, "il est à l'embarquement")
		Equal(ChairCycle.NearestSeat(loop, ChairCycle.SeatDistance(loop, 5, t) + 3, t), 5, "le plus proche")
	end)

	test("Assign : place libre, siège suivant si plein, heure d'arrivée", function()
		local loop = build()
		local t = 1_800_000_000
		local order = ChairLift.PlayerPlaces
		local first = ChairCycle.Assign(loop, t, function()
			return {}
		end, order, 8)
		assert(first, "attribué")
		Equal(first.place, order[1], "première place de l'ordre")
		Near(first.arriveAt - first.boardAt, (loop.unloadS - loop.boardS) / SPEED, 1e-6, "durée de montée")
		local full = first.seat
		local second = ChairCycle.Assign(loop, t, function(seat: number)
			return if seat == full then { [1] = true, [2] = true, [3] = true, [4] = true } else {}
		end, order, 8)
		assert(second, "siège suivant")
		True(second.seat ~= full and second.boardAt > first.boardAt, "siège plein sauté")
		local partly = ChairCycle.Assign(loop, t, function()
			return { [order[1]] = true }
		end, order, 8)
		assert(partly)
		Equal(partly.place, order[2], "place suivante")
		Nil(
			ChairCycle.Assign(loop, t, function()
				return { [1] = true, [2] = true, [3] = true, [4] = true }
			end, order, 4),
			"tout plein"
		)
		Near(ChairCycle.RideDistance(loop, first.boardAt, first.boardAt - 5), loop.boardS, 1e-6, "avant : en gare")
		Near(ChairCycle.RideDistance(loop, first.boardAt, first.arriveAt + 5), loop.unloadS, 1e-6, "après : arrivé")
	end)

	test("BarOpen et WheelAngle", function()
		local loop = build()
		Equal(ChairCycle.BarOpen(loop, loop.boardS, 10, 8), 1, "ouvert à l'embarquement")
		Equal(ChairCycle.BarOpen(loop, loop.upLength + 2, 10, 8), 1, "ouvert dans le demi-tour")
		Equal(ChairCycle.BarOpen(loop, loop.upLength / 2, 10, 8), 0, "fermé sur la ligne")
		local ramp = ChairCycle.BarOpen(loop, 14, 10, 8)
		True(ramp > 0 and ramp < 1, "rampe")
		local wheel = loop.wheels[1]
		local a = ChairCycle.WheelAngle(loop, wheel, 100)
		local b = ChairCycle.WheelAngle(loop, wheel, 100.1)
		Near((b - a) % (2 * math.pi), 0.1 * SPEED / OFFSET, 1e-6, "la poulie suit le câble")
	end)

	test("EncodePath / DecodePath", function()
		local text = ChairCycle.EncodePath(SUPPORTS)
		local back = ChairCycle.DecodePath(text)
		assert(back, "relu")
		Equal(#back, 3)
		Near((back[2] - SUPPORTS[2]).Magnitude, 0, 0.01)
		Nil(ChairCycle.DecodePath(nil), "pas un texte")
		Nil(ChairCycle.DecodePath("1,2,3"), "un seul point")
		Nil(ChairCycle.DecodePath("1,2,3;a,b,c"), "mal formé")
		Nil(ChairCycle.DecodePath(string.rep("1,2,3;", 70)), "trop de points")
	end)

	test("Config ChairLift : 3 apparences, 4 places, paliers de détail", function()
		for look = 1, 3 do
			True(typeof(ChairLift.Seats[look]) == "string", `siège {look}`)
			True(typeof(ChairLift.StationsBottom[look]) == "string", `gare aval {look}`)
			True(typeof(ChairLift.StationsTop[look]) == "string", `gare amont {look}`)
			True(typeof(ChairLift.Pylons[look]) == "string", `pylône {look}`)
		end
		Equal(#ChairLift.SeatPlaces, 4)
		Equal(#ChairLift.PlayerPlaces, 4)
		True(ChairLift.NearStuds < ChairLift.FarStuds, "proche < loin")
		True(ChairLift.ShadowStuds <= ChairLift.NearStuds, "ombre seulement de près")
		True(ChairLift.SpeedRange.min < ChairLift.SpeedRange.max)
	end)
end
