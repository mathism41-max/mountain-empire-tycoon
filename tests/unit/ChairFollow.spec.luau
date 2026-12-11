--!strict
-- ChairFollow.spec : SEC-A (QA du 2026-12-11) : suivi du siège du télésiège (Utilities/ChairFollowRules) : cible assise identique au client, écart toléré à la latence, client honnête jamais décroché (attente sur la ligne, montée, latence de 1,9 s, télésiège le plus rapide), tricheur décroché en 2 contrôles (téléportation, reste à pied en gare, part en courant), positions non finies, réglages ; après un décrochage, attente de 10 s avant de réembarquer (SEC-A2) et PivotTo refait si la racine n’est pas au point d’embarquement (SEC-A1). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChairCycle = require(ReplicatedStorage.Shared.Utilities.ChairCycle)
local ChairFollowRules = require(ReplicatedStorage.Shared.Utilities.ChairFollowRules)
local ChairLift = require(ReplicatedStorage.Shared.Config.ChairLift)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

-- Même ligne que ChairCycle.spec : 400 studs vers -Z, 3 appuis, montée de 80 studs.
local SUPPORTS = { Vector3.new(0, 10, 0), Vector3.new(0, 50, -200), Vector3.new(0, 90, -400) }
local OFFSET, SPACING = 5, 40
local NOW = 1_800_000_000

local function build(speed: number): ChairCycle.Loop
	local loop = ChairCycle.Build(SUPPORTS, OFFSET, speed, SPACING, ChairLift.BoardAlong, ChairLift.UnloadAlong)
	assert(loop, "boucle construite")
	return loop
end

-- Attribution comme ChairRideService.Board : demande à NOW, siège qui passe après BoardLead.
local function ride(loop: ChairCycle.Loop, place: number): ChairFollowRules.Ride
	local assignment = ChairCycle.Assign(loop, NOW + ChairLift.BoardLead, function()
		return {}
	end, { place }, 1)
	assert(assignment, "siège attribué")
	return { from = NOW, boardAt = assignment.boardAt, arriveAt = assignment.arriveAt, place = assignment.place }
end

-- Contrôles du serveur une fois par seconde de NOW à `untilT` ; `positionAt(t)` = position vue par le serveur.
-- Renvoie le 1er "Off" (heure) ou nil, et le nombre de ratés vus.
local function simulate(
	loop: ChairCycle.Loop,
	current: ChairFollowRules.Ride,
	untilT: number,
	positionAt: (number) -> Vector3
): (number?, number)
	local misses, seen = 0, 0
	local t = NOW
	while t <= untilT do
		local gap = ChairFollowRules.Gap(loop, current, positionAt(t), t)
		local verdict
		verdict, misses = ChairFollowRules.Step(misses, current, gap, t)
		if verdict == "Miss" then
			seen += 1
		elseif verdict == "Off" then
			return t, seen + 1
		end
		t += ChairLift.FollowCheckSeconds
	end
	return nil, seen
end

local function target(loop: ChairCycle.Loop, current: ChairFollowRules.Ride, t: number): Vector3
	return ChairFollowRules.RootTarget(loop, current.boardAt, current.place, t).Position
end

return function(test: TestKit.TestFn)
	test("Réglages : lus dans Config/ChairLift, écart plus large que la zone d'attente du client", function()
		local settings = ChairFollowRules.Settings()
		Equal(settings.reach, ChairLift.FollowReach)
		Equal(settings.misses, ChairLift.FollowMisses)
		Equal(settings.lag, ChairLift.FollowLagSeconds)
		True(settings.reach > ChairLift.BoardRadius * 2, "le client renonce à 8 studs : jamais décroché avant")
		True(settings.misses >= 2, "un écart isolé ne décroche personne")
	end)

	test("RootTarget : même cible que l'AlignPosition du client (siège, place, racine)", function()
		local loop = build(10)
		local current = ride(loop, 4)
		for _, dt in { -3, 0, 2.5, 10, 30 } do
			local t = current.boardAt + dt
			local s = ChairCycle.RideDistance(loop, current.boardAt, t)
			local expected = ChairCycle.SeatCFrame(loop, s, ChairLift.GripDrop)
				* CFrame.new(ChairLift.SeatPlaces[4])
				* CFrame.new(0, ChairLift.RootAboveSeat, 0)
			Near((target(loop, current, t) - expected.Position).Magnitude, 0, 1e-4, `t = boardAt + {dt}`)
		end
		-- Avant le passage : la place en gare ; après l'arrivée : la place au débarquement.
		Near((target(loop, current, current.boardAt - 5) - target(loop, current, current.boardAt)).Magnitude, 0, 1e-4)
		Near((target(loop, current, current.arriveAt + 5) - target(loop, current, current.arriveAt)).Magnitude, 0, 1e-4)
		-- Place hors bornes ou NaN : ramenée à une place valide (pas d'erreur).
		True(ChairFollowRules.RootTarget(loop, current.boardAt, 9, NOW) ~= nil)
		True(ChairFollowRules.RootTarget(loop, current.boardAt, 0 / 0, NOW) ~= nil)
	end)

	test("Gap : latence couverte jusqu'à FollowLagSeconds, au-delà l'écart grandit avec la vitesse", function()
		local loop = build(10)
		local current = ride(loop, 3)
		local t = current.boardAt + 12
		Near(ChairFollowRules.Gap(loop, current, target(loop, current, t), t), 0, 1e-4, "sur le siège")
		Near(ChairFollowRules.Gap(loop, current, target(loop, current, t - 1.5), t), 0, 1e-3, "1,5 s de retard")
		True(ChairFollowRules.Gap(loop, current, target(loop, current, t - 1.6), t) < 2, "1,6 s : entre deux cibles")
		local late = ChairFollowRules.Gap(loop, current, target(loop, current, t - 4), t)
		Near(late, 10 * (4 - ChairLift.FollowLagSeconds), 0.5, "4 s de retard : 2 s de trop × 10 studs/s")
		Equal(ChairFollowRules.Gap(loop, current, Vector3.new(0 / 0, 0, 0), t), math.huge, "NaN")
		Equal(ChairFollowRules.Gap(loop, current, Vector3.new(math.huge, 0, 0), t), math.huge, "infini")
	end)

	test("Step : hors période, écart correct, ratés de suite, remise à zéro", function()
		local loop = build(10)
		local current = ride(loop, 4)
		local far = ChairLift.FollowReach + 1
		Equal((ChairFollowRules.Step(0, current, far, NOW + ChairLift.FollowStartSeconds - 0.01)), "Skip", "trop tôt")
		Equal((ChairFollowRules.Step(1, current, far, current.arriveAt + 0.01)), "Skip", "arrivé : descente libre")
		local verdict, misses = ChairFollowRules.Step(0, current, far, current.boardAt + 3)
		Equal(verdict, "Miss")
		Equal(misses, 1)
		verdict, misses = ChairFollowRules.Step(misses, current, ChairLift.FollowReach, current.boardAt + 4)
		Equal(verdict, "Ok", "écart égal à la limite : correct")
		Equal(misses, 0, "un écart correct remet à zéro")
		verdict, misses = ChairFollowRules.Step(1, current, far, current.boardAt + 5)
		Equal(verdict, "Off", "2e raté de suite")
		Equal(misses, 2)
		Equal((ChairFollowRules.Step(1, current, 0 / 0, current.boardAt + 5)), "Off", "écart NaN = raté")
		Equal((ChairFollowRules.Step(0 / 0, current, far, current.boardAt + 5)), "Miss", "compteur NaN repart de 0")
	end)

	test("Honnête : attend sur la ligne à 8 studs de sa place, puis monte assis : jamais décroché", function()
		local loop = build(10)
		local current = ride(loop, 4)
		local place = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop) * CFrame.new(ChairLift.SeatPlaces[4])
		local stand = place.Position - Vector3.new(0, ChairLift.SeatPlaces[4].Y, 0)
		local waiting = stand + Vector3.new(ChairLift.BoardRadius * 2, 3, 0) -- au bord de la zone d'attente du client
		local off, seen = simulate(loop, current, current.arriveAt + 5, function(t: number): Vector3
			if t < current.boardAt then
				return waiting
			end
			return target(loop, current, t)
		end)
		Equal(off, nil)
		Equal(seen, 0, "aucun raté")
	end)

	test("Honnête : latence de 1,9 s sur le télésiège le plus rapide (30 studs/s) : jamais décroché", function()
		local loop = build(ChairLift.SpeedRange.max)
		local current = ride(loop, 2)
		local off, seen = simulate(loop, current, current.arriveAt + 5, function(t: number): Vector3
			return target(loop, current, t - 1.9)
		end)
		Equal(off, nil)
		Equal(seen, 0)
	end)

	test("Honnête : un à-coup réseau isolé (1 contrôle à 40 studs) ne décroche personne", function()
		local loop = build(10)
		local current = ride(loop, 1)
		local glitch = current.boardAt + 6
		local off, seen = simulate(loop, current, current.arriveAt, function(t: number): Vector3
			local at = target(loop, current, t)
			if math.abs(t - glitch) < 0.5 then
				return at + Vector3.new(40, 0, 0)
			end
			return at
		end)
		Equal(off, nil)
		True(seen <= 1, "au plus un raté")
	end)

	test("Tricheur : embarque puis se téléporte à 200 studs : décroché au 2e contrôle", function()
		local loop = build(10)
		local current = ride(loop, 4)
		local jumpAt = current.boardAt + 4
		local off = simulate(loop, current, current.arriveAt, function(t: number): Vector3
			if t >= jumpAt then
				return target(loop, current, t) + Vector3.new(200, 0, 0)
			end
			return target(loop, current, t)
		end)
		True(off ~= nil, "décroché")
		True((off :: number) <= jumpAt + 2 * ChairLift.FollowCheckSeconds, "en 2 contrôles au plus")
		True((off :: number) < current.arriveAt - 20, "bien avant l'arrivée")
	end)

	test("Tricheur : reste à pied en gare (exemption sans s'asseoir) : décroché peu après le passage", function()
		local loop = build(10)
		local current = ride(loop, 4)
		local stay = target(loop, current, current.boardAt) - Vector3.new(0, 1.5, 0)
		local off = simulate(loop, current, current.arriveAt, function(): Vector3
			return stay
		end)
		True(off ~= nil, "décroché")
		-- Le siège s'éloigne à 10 studs/s : hors d'atteinte après FollowLagSeconds + FollowReach / 10 s, puis 2 ratés.
		local bound = current.boardAt
			+ ChairLift.FollowLagSeconds
			+ ChairLift.FollowReach / 10
			+ (ChairLift.FollowMisses + 1) * ChairLift.FollowCheckSeconds
		True((off :: number) <= bound, `décroché avant boardAt + {math.round(bound - current.boardAt)} s`)
	end)

	test("Tricheur : part en courant à 100 studs/s dès l'attribution : décroché en 2 contrôles", function()
		local loop = build(4) -- télésiège lent : longue attente possible
		local current = ride(loop, 4)
		local start = target(loop, current, NOW)
		local off = simulate(loop, current, current.arriveAt, function(t: number): Vector3
			return start + Vector3.new(100 * (t - NOW), 0, 0)
		end)
		True(off ~= nil, "décroché")
		True(
			(off :: number)
				<= NOW + ChairLift.FollowStartSeconds + ChairLift.FollowMisses * ChairLift.FollowCheckSeconds
		)
	end)

	test("SEC-A2 : réembarquement refusé 10 s après un décrochage, jamais plus", function()
		local cooldown = ChairLift.OffSeatBoardCooldown
		Equal(cooldown, 10, "10 s (relecture QA du 2026-12-11)")
		Equal(ChairFollowRules.BoardWait(nil, 100), 0, "jamais décroché : permis")
		Equal(ChairFollowRules.BoardWait(100, 100), cooldown, "tout de suite : 10 s")
		Near(ChairFollowRules.BoardWait(100, 103.5), cooldown - 3.5, 1e-9, "3,5 s plus tard")
		Equal(ChairFollowRules.BoardWait(100, 100 + cooldown), 0, "pile 10 s : permis")
		Equal(ChairFollowRules.BoardWait(100, 500), 0, "bien plus tard : permis")
		Equal(ChairFollowRules.BoardWait(200, 100), cooldown, "instant dans le futur : 10 s au plus")
		Equal(ChairFollowRules.BoardWait(0 / 0, 100), 0, "instant NaN : jamais décroché")
		Equal(ChairFollowRules.BoardWait(100, 0 / 0), cooldown, "now NaN : attente complète (prudent)")
		Equal(ChairFollowRules.BoardWait(100, 101, 0), 0, "attente nulle injectée : permis")
		-- Boucle du tricheur (test Play 9) : 1 décrochage au plus toutes les 10 s + la montée, donc 5 retours forcés
		-- (MovementService.KickAfterPulls) tiennent dans la fenêtre de 5 min de l'expulsion.
		-- QA lot 161f876 : FollowMisses est un nombre de contrôles (x FollowCheckSeconds), et la fenêtre vient de la
		-- Config (plus de 300 en dur).
		True(
			Movement.SpeedCheck.KickAfterPulls
					* (cooldown + ChairLift.FollowStartSeconds + ChairLift.FollowMisses * ChairLift.FollowCheckSeconds)
				< Movement.SpeedCheck.KickWindowSeconds,
			"boucle -> expulsion"
		)
	end)

	test("SEC-A1 : après un décrochage, PivotTo refait si la racine n'est pas au point d'embarquement", function()
		local standAt = Vector3.new(10, 5, -20)
		local reach = ChairLift.OffSeatRepivotStuds
		Equal(ChairFollowRules.NeedsRepivot(standAt, standAt), false, "posé au point : rien à refaire")
		Equal(ChairFollowRules.NeedsRepivot(standAt + Vector3.new(0, 1.5, 2), standAt), false, "à côté, debout")
		Equal(ChairFollowRules.NeedsRepivot(standAt + Vector3.new(0, reach + 1, 0), standAt), true, "en l'air")
		local loop = build(12.5)
		local current = ride(loop, 2)
		local boardStand = target(loop, current, NOW) -- à sa place en gare, avant le passage
		local onSeat = target(loop, current, current.boardAt + 4)
		Equal(
			ChairFollowRules.NeedsRepivot(onSeat, boardStand),
			true,
			"encore sur le siège 4 s après (client replacé)"
		)
		Equal(ChairFollowRules.NeedsRepivot(Vector3.new(0 / 0, 0, 0), standAt), true, "position non finie")
		Equal(ChairFollowRules.NeedsRepivot(standAt + Vector3.new(3, 0, 0), standAt, 2), true, "tolérance injectée")
		True(
			ChairLift.OffSeatRepivotDelay * ChairLift.OffSeatRepivotTries <= ChairLift.OffSeatBoardCooldown,
			"les contrôles finissent avant qu'il puisse remonter"
		)
	end)
end
