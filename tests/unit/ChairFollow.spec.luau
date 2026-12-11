--!strict
-- ChairFollow.spec : SEC-A (QA du 2026-12-11) : suivi du siège du télésiège (Utilities/ChairFollowRules) : cible assise identique au client, écart toléré à la latence, client honnête jamais décroché (attente sur la ligne, montée, latence de 1,9 s, télésiège le plus rapide), tricheur décroché en 2 contrôles (téléportation, reste à pied en gare, part en courant), positions non finies, réglages ; après un décrochage, attente de 10 s avant de réembarquer (SEC-A2) et PivotTo refait si la racine n’est pas au point d’embarquement (SEC-A1) ; relecture QA du lot 161f876 : décrochage non compté pour un gel du réseau ou un client resté en gare (SEC-A4, SEC-A5, ChairFollowRules.Stall), saut à la reprise pardonné (SpeedGuardRules.Pardon), simulés avec le contrôle de vitesse (gels de 6 et 10 s, 3 gels en 5 min, boucle du tricheur jusqu’à l’expulsion). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChairCycle = require(ReplicatedStorage.Shared.Utilities.ChairCycle)
local ChairFollowRules = require(ReplicatedStorage.Shared.Utilities.ChairFollowRules)
local ChairLift = require(ReplicatedStorage.Shared.Config.ChairLift)
local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local SpeedGuardRules = require(ReplicatedStorage.Shared.Utilities.SpeedGuardRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True
local CHECK = Movement.SpeedCheck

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

-- ===== SEC-A4 / SEC-A5 (relecture QA du lot 161f876) : le serveur pendant un gel du réseau =====
-- Même enchaînement que ChairRideService (checkRiders, offSeat, watchLanding) et MovementService (checkPlayer, pullBack,
-- NoteForcedReturn, recordPull), sur les règles pures, au quart de seconde. Pire cas de SEC-A1 : un PivotTo envoyé
-- pendant le gel est perdu (à la reprise, le client se replace sur son siège) ; après la reprise, le client applique
-- un PivotTo `latency` s après son envoi et le serveur reçoit ses positions `latency` s après leur envoi. Le joueur
-- debout a la plus petite marge du contrôle de vitesse (marche, 20 studs/s) : pire cas pour le compte.
-- Ce que la simulation ne prouve pas : que la racine vue par le serveur reste immobile pendant un vrai gel (hypothèse
-- de la QA, test Play 2 du rapport qa-lot-161f876).

-- Ligne longue (1 000 studs) : un gel de 10 s tient dans la montée, même à 30 studs/s.
local LONG = { Vector3.new(0, 10, 0), Vector3.new(0, 110, -500), Vector3.new(0, 210, -1000) }
local TICK = 0.25
local WALK = 20

type Guard = SpeedGuardRules.Guard

type Account = {
	history: Guard, -- retours comptés (pulls), gardés d'un incident à l'autre comme pullHistory
	pardonUntil: number?,
	counted: number,
	pardoned: number,
	kickAt: number?,
	stalls: { string },
}

type Scenario = {
	loop: ChairCycle.Loop,
	ride: ChairFollowRules.Ride,
	standAt: Vector3, -- point où il a demandé à monter (retour du décrochage)
	client: (number) -> Vector3, -- position du client à t tant qu'aucun PivotTo envoyé hors gel n'est appliqué
	frozen: (number) -> boolean, -- liaison coupée dans les 2 sens à t
	latency: number,
	followPhase: number, -- 0..3 : décalage du suivi du siège (quarts de seconde)
	speedPhase: number, -- 0..1 : décalage du contrôle de vitesse
	seconds: number,
	fixed: boolean, -- false : comportement du lot 161f876 (ni Stall, ni pardon)
}

type Track = { at: number, position: Vector3, anchor: Vector3, guard: Guard }

local function longLine(speed: number): ChairCycle.Loop
	local loop = ChairCycle.Build(LONG, OFFSET, speed, SPACING, ChairLift.BoardAlong, ChairLift.UnloadAlong)
	assert(loop, "boucle longue construite")
	return loop
end

local function newAccount(): Account
	return { history = SpeedGuardRules.New(), pardonUntil = nil, counted = 0, pardoned = 0, kickAt = nil, stalls = {} }
end

-- recordPull de MovementService : historique du joueur, AfterPull, expulsion au KickAfterPulls-ième retour.
local function countPull(account: Account, guard: Guard, t: number): Guard
	local history = table.clone(guard)
	history.pulls = account.history.pulls
	local kick, nextGuard = SpeedGuardRules.AfterPull(history, t)
	account.history = nextGuard
	account.counted += 1
	if kick and account.kickAt == nil then
		account.kickAt = t
	end
	return nextGuard
end

-- Une attribution, du Board (ride.from) à ride.from + seconds. Renvoie la dernière position vue par le serveur.
local function serverRun(s: Scenario, account: Account): Vector3
	local current = s.ride
	local riding = true
	local misses = 0
	local lastMiss: Vector3? = nil
	local rideEnd = -math.huge
	local graceUntil = -math.huge
	local track: Track? = nil
	local applied: { { from: number, position: Vector3 } } = {}
	local watchTry = 0
	local watchAt: number? = nil
	local serverPos = s.client(current.from)

	local function clientAt(at: number): Vector3
		local position: Vector3? = nil
		for _, entry in applied do
			if entry.from <= at then
				position = entry.position
			end
		end
		return position or s.client(at)
	end
	-- PivotTo du serveur : vu tout de suite par le serveur, appliqué par le client `latency` s plus tard (perdu pendant
	-- un gel).
	local function pivot(t: number, position: Vector3)
		serverPos = position
		local deliver = t + s.latency
		if not s.frozen(t) and not s.frozen(deliver) then
			table.insert(applied, { from = deliver, position = position })
		end
	end
	local function noteTeleport(t: number)
		track = nil
		graceUntil = math.max(graceUntil, t + CHECK.TeleportGraceSeconds)
	end

	for i = 0, math.floor(s.seconds / TICK) do
		local t = current.from + i * TICK
		local sent = t - s.latency
		if not s.frozen(t) and not s.frozen(sent) then
			serverPos = clientAt(sent)
		end
		if riding and t >= current.arriveAt + ChairLift.RideGrace then
			riding = false
			rideEnd = t + CHECK.RideGraceSeconds
			track = nil
		end
		-- ChairRideService.checkRiders, une fois par seconde.
		if riding and i % 4 == s.followPhase then
			local gap = ChairFollowRules.Gap(s.loop, current, serverPos, t)
			local verdict
			verdict, misses = ChairFollowRules.Step(misses, current, gap, t)
			if verdict == "Off" then
				local stall = if s.fixed
					then ChairFollowRules.Stall(s.loop, current, serverPos, lastMiss, s.standAt, t)
					else nil
				table.insert(account.stalls, stall or "Counted")
				riding = false -- clear
				rideEnd = t + CHECK.RideGraceSeconds
				track = nil
				pivot(t, s.standAt) -- returnToBoard
				noteTeleport(t)
				watchTry, watchAt = 1, t + ChairLift.OffSeatRepivotDelay
				if s.fixed then
					account.pardonUntil = SpeedGuardRules.PardonUntil(t) -- NoteForcedReturn
				end
				if stall == nil then
					countPull(account, SpeedGuardRules.New(), t)
				end
			elseif verdict == "Miss" then
				lastMiss = serverPos
			else
				lastMiss = nil
			end
		end
		-- watchLanding (SEC-A1).
		local due = watchAt
		if due ~= nil and t >= due - 1e-9 then
			if ChairFollowRules.NeedsRepivot(serverPos, s.standAt) then
				pivot(t, s.standAt)
				noteTeleport(t)
				if watchTry < ChairLift.OffSeatRepivotTries then
					watchTry += 1
					watchAt = t + ChairLift.OffSeatRepivotDelay
				else
					watchAt = nil
				end
			else
				watchAt = nil
			end
		end
		-- MovementService.checkPlayer, toutes les WindowSeconds s.
		if i % 2 == s.speedPhase then
			local exempt = riding or t < rideEnd or t < graceUntil
			local tr = track
			if tr == nil or exempt then
				track = { at = t, position = serverPos, anchor = serverPos, guard = SpeedGuardRules.New() }
			else
				local delta = serverPos - tr.position
				local verdict, guard = SpeedGuardRules.Step(tr.guard, {
					horizontal = Vector3.new(delta.X, 0, delta.Z).Magnitude,
					rise = delta.Y,
					seconds = t - tr.at,
					allowedSpeed = WALK,
					now = t,
				})
				tr.guard = guard
				tr.at = t
				tr.position = serverPos
				if verdict == "Ok" then
					tr.anchor = serverPos
				elseif SpeedGuardRules.PullsBack(verdict) then
					pivot(t, tr.anchor) -- pullBack
					tr.position = tr.anchor
					if verdict ~= "Settle" then
						if s.fixed and SpeedGuardRules.IsPardoned(account.pardonUntil, t) then
							account.pardonUntil = nil
							account.pardoned += 1
							tr.guard = SpeedGuardRules.Pardon(tr.guard, t)
						else
							tr.guard = countPull(account, tr.guard, t)
						end
					end
				end
			end
		end
	end
	return serverPos
end

-- Attribution demandée à `at` (comme ride(), à une autre heure).
local function rideAt(loop: ChairCycle.Loop, place: number, at: number): ChairFollowRules.Ride
	local assignment = ChairCycle.Assign(loop, at + ChairLift.BoardLead, function()
		return {}
	end, { place }, 1)
	assert(assignment, "siège attribué")
	return { from = at, boardAt = assignment.boardAt, arriveAt = assignment.arriveAt, place = assignment.place }
end

-- Point où le joueur a demandé à monter : debout à côté de sa place en gare.
local function standOf(loop: ChairCycle.Loop, current: ChairFollowRules.Ride): Vector3
	return target(loop, current, current.from) + Vector3.new(3, -ChairLift.RootAboveSeat, 0)
end

-- Client honnête qui suit son siège, gelé `freeze` s à partir de boardAt + 3 s.
local function frozenRide(
	loop: ChairCycle.Loop,
	at: number,
	freeze: number,
	latency: number,
	followPhase: number,
	speedPhase: number,
	fixed: boolean
): Scenario
	local current = rideAt(loop, 2, at)
	local freezeAt = current.boardAt + 3
	return {
		loop = loop,
		ride = current,
		standAt = standOf(loop, current),
		client = function(t: number): Vector3
			return target(loop, current, t)
		end,
		frozen = function(t: number): boolean
			return t >= freezeAt and t < freezeAt + freeze
		end,
		latency = latency,
		followPhase = followPhase,
		speedPhase = speedPhase,
		seconds = (current.boardAt - at) + 3 + freeze + 15,
		fixed = fixed,
	}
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

	-- ===== Relecture QA du lot 161f876 : SEC-A4, SEC-A5, saut à la reprise =====

	test("Stall : resté en gare, gel sur la ligne, arrêt loin de la ligne, mouvement, valeurs non finies", function()
		local loop = build(12.5)
		local current = ride(loop, 2)
		local standAt = standOf(loop, current)
		local t = current.boardAt + 6
		local onLine = target(loop, current, current.boardAt + 2) -- position prise sur le siège 4 s plus tôt
		local far = onLine + Vector3.new(200, 0, 0)
		local stall = ChairFollowRules.Stall
		Equal(stall(loop, current, standAt, nil, standAt, t), "Station", "debout au point d'embarquement (SEC-A5)")
		Equal(
			stall(loop, current, standAt + Vector3.new(ChairLift.OffSeatStationStuds - 0.5, 0, 0), nil, standAt, t),
			"Station",
			"quelques pas autour"
		)
		Equal(stall(loop, current, onLine, onLine, standAt, t), "Frozen", "immobile sur une cible passée (gel)")
		Equal(
			stall(loop, current, onLine, onLine + Vector3.new(0, 0, ChairLift.OffSeatFrozenStuds * 0.5), standAt, t),
			"Frozen",
			"immobile à la tolérance près"
		)
		Nil(stall(loop, current, far, far, standAt, t), "tricheur arrêté loin de la ligne : compté")
		Nil(stall(loop, current, onLine, onLine + Vector3.new(0, 0, 5), standAt, t), "a bougé entre les 2 ratés")
		Nil(stall(loop, current, onLine, nil, standAt, t), "pas de raté précédent connu : compté")
		Nil(stall(loop, current, Vector3.new(0 / 0, 0, 0), onLine, standAt, t), "position NaN : compté")
		Nil(
			stall(loop, current, onLine, Vector3.new(math.huge, 0, 0), standAt, t),
			"raté précédent infini : compté"
		)
		Nil(stall(loop, current, onLine, onLine, standAt, 0 / 0), "heure NaN : compté")
		-- Immobile sur une cible plus ancienne que les cibles examinées : compté.
		local longLoop = longLine(12.5)
		local longRide = ride(longLoop, 2)
		local late = longRide.boardAt + ChairLift.OffSeatFrozenLookback + 10
		local old = target(longLoop, longRide, longRide.boardAt + 5)
		Nil(stall(longLoop, longRide, old, old, standOf(longLoop, longRide), late), "cible trop ancienne")
		local settings = ChairFollowRules.Settings()
		Equal(settings.stationStuds, ChairLift.OffSeatStationStuds)
		Equal(settings.frozenStuds, ChairLift.OffSeatFrozenStuds)
		Equal(settings.frozenLookback, ChairLift.OffSeatFrozenLookback)
	end)

	-- Relecture QA du lot 8a37d72 : la borne de OffSeatFrozenLookback ne dépend pas de la vitesse de la ligne. Un gel
	-- honnête est décroché entre 3 et 4 s (FollowLag + FollowMisses contrôles) après que son siège a quitté la portée de
	-- la position gelée ; l'ancien minimum de la Config (> FollowLagSeconds) laissait passer une valeur qui compte tout gel.
	test(
		"Stall : cibles passées suffisantes pour tout gel honnête, à toutes les vitesses (borne de la Config)",
		function()
			local need = ChairLift.FollowLagSeconds
				+ ChairLift.FollowMisses * ChairLift.FollowCheckSeconds
				+ ChairLift.FollowLagStep
			True(ChairLift.OffSeatFrozenLookback >= need, `OffSeatFrozenLookback >= {need} s`)
			-- Client honnête sur son siège, gelé à boardAt + 5 s (racine vue par le serveur immobile ensuite) ; contrôles une
			-- fois par seconde décalés de `phase` quarts de seconde. Renvoie le verdict de Stall au décrochage.
			local function frozenStall(speed: number, phase: number, lookback: number): ChairFollowRules.Stall?
				local loop = longLine(speed)
				local current = rideAt(loop, 2, NOW)
				local freezeAt = current.boardAt + 5
				local still = target(loop, current, freezeAt)
				local settings = ChairFollowRules.Settings()
				settings.frozenLookback = lookback
				local misses = 0
				local lastMiss: Vector3? = nil
				local t = NOW + phase * TICK
				while t < freezeAt + 30 do
					local position = if t < freezeAt then target(loop, current, t) else still
					local verdict
					verdict, misses =
						ChairFollowRules.Step(misses, current, ChairFollowRules.Gap(loop, current, position, t), t)
					if verdict == "Off" then
						return ChairFollowRules.Stall(
							loop,
							current,
							position,
							lastMiss,
							standOf(loop, current),
							t,
							settings
						)
					elseif verdict == "Miss" then
						lastMiss = position
					else
						lastMiss = nil
					end
					t += ChairLift.FollowCheckSeconds
				end
				error(`gel jamais décroché ({speed} studs/s, phase {phase})`)
			end
			local weak = ChairLift.FollowLagSeconds + ChairLift.FollowLagStep -- permis par l'ancienne assertion
			for _, speed in { ChairLift.SpeedRange.min, 12.5, ChairLift.SpeedRange.max } do
				for phase = 0, 3 do
					local label = `{speed} studs/s, phase {phase}`
					Equal(frozenStall(speed, phase, need), "Frozen", `{label} : borne minimale suffisante`)
					Equal(frozenStall(speed, phase, ChairLift.OffSeatFrozenLookback), "Frozen", `{label} : Config`)
					Nil(frozenStall(speed, phase, weak), `{label} : ancien minimum, le gel est compté`)
				end
			end
		end
	)

	test(
		"Simulation : sans les correctifs, un gel de 10 s sur la ligne la plus rapide compte 2 retours (QA)",
		function()
			local loop = longLine(ChairLift.SpeedRange.max)
			local worst = 0
			for followPhase = 0, 3 do
				for speedPhase = 0, 1 do
					local account = newAccount()
					serverRun(frozenRide(loop, NOW, 10, 0.1, followPhase, speedPhase, false), account)
					worst = math.max(worst, account.counted)
				end
			end
			Equal(worst, 2, "décrochage + saut à la reprise : le défaut SEC-A4 est reproduit")
		end
	)

	test("SEC-A4 : gel de 6 s puis de 10 s sur la ligne la plus rapide : décroché, rien de compté", function()
		local loop = longLine(ChairLift.SpeedRange.max)
		for _, freeze in { 6, 10 } do
			for _, latency in { 0.05, 0.3 } do
				for followPhase = 0, 3 do
					for speedPhase = 0, 1 do
						local label = `gel {freeze} s, latence {latency}, phases {followPhase}/{speedPhase}`
						local account = newAccount()
						local scenario = frozenRide(loop, NOW, freeze, latency, followPhase, speedPhase, true)
						local last = serverRun(scenario, account)
						Equal(#account.stalls, 1, `{label} : un décrochage`)
						Equal(account.stalls[1], "Frozen", `{label} : reconnu comme un gel`)
						Equal(account.counted, 0, `{label} : aucun retour compté`)
						True(account.pardoned <= 1, `{label} : au plus un saut pardonné`)
						if freeze == 10 then
							-- Reprise après le délai de NoteTeleport : saut ramené (pardonné), le joueur finit en gare.
							Equal(account.pardoned, 1, `{label} : saut à la reprise pardonné`)
							True(not ChairFollowRules.NeedsRepivot(last, scenario.standAt), `{label} : finit en gare`)
						end
					end
				end
			end
		end
	end)

	test("SEC-A4 : gels de 6 et 10 s sur les lignes à 12,5 et 4 studs/s : jamais rien de compté", function()
		for _, speed in { 12.5, ChairLift.SpeedRange.min } do
			local loop = longLine(speed)
			for _, freeze in { 6, 10 } do
				for followPhase = 0, 3 do
					for speedPhase = 0, 1 do
						local account = newAccount()
						serverRun(frozenRide(loop, NOW, freeze, 0.2, followPhase, speedPhase, true), account)
						Equal(account.counted, 0, `{speed} studs/s, gel {freeze} s, phases {followPhase}/{speedPhase}`)
						for _, kind in account.stalls do
							Equal(kind, "Frozen", "décrochage éventuel reconnu comme un gel")
						end
					end
				end
			end
		end
	end)

	test("SEC-A4 : 3 gels de 10 s en 5 min sur la ligne la plus rapide : jamais expulsé (5 non plus)", function()
		local loop = longLine(ChairLift.SpeedRange.max)
		for _, count in { 3, 5 } do
			for followPhase = 0, 3 do
				local account = newAccount()
				local spacing = (CHECK.KickWindowSeconds - 60) / count
				for k = 0, count - 1 do
					serverRun(frozenRide(loop, NOW + k * spacing, 10, 0.1, followPhase, k % 2, true), account)
				end
				Equal(#account.stalls, count, `{count} gels : {count} décrochages`)
				Equal(account.counted, 0, `{count} gels en moins de 5 min : rien de compté`)
				Nil(account.kickAt, `{count} gels : jamais expulsé`)
			end
		end
	end)

	test("SEC-A5 : client sans sa ligne (reste debout, redemande) pendant 5 min : ramené, jamais expulsé", function()
		local loop = build(12.5)
		for _, fixed in { true, false } do
			local account = newAccount()
			local at = NOW
			local stop = NOW + CHECK.KickWindowSeconds
			while at < stop do
				local current = rideAt(loop, 4, at)
				local standAt = standOf(loop, current)
				serverRun({
					loop = loop,
					ride = current,
					standAt = standAt,
					client = function(): Vector3
						return standAt
					end,
					frozen = function(): boolean
						return false
					end,
					latency = 0.1,
					followPhase = 0,
					speedPhase = 0,
					seconds = 12,
					fixed = fixed,
				}, account)
				-- Redemande toutes les 3 s (REQUEST_COOLDOWN du client), acceptée après OffSeatBoardCooldown.
				at += 12 + ChairLift.OffSeatBoardCooldown
			end
			True(#account.stalls >= CHECK.KickAfterPulls, "la boucle se répète bien")
			if fixed then
				for _, kind in account.stalls do
					Equal(kind, "Station", "reconnu : resté au point d'embarquement")
				end
				Equal(account.counted, 0, "rien de compté")
				Nil(account.kickAt, "jamais expulsé")
			else
				True(account.kickAt ~= nil, "lot 161f876 : expulsé (défaut SEC-A5 reproduit)")
			end
		end
	end)

	test(
		"Tricheur : embarque, file à 200 studs (en bougeant ou arrêté), recommence : expulsé en moins de 5 min",
		function()
			local loop = longLine(ChairLift.SpeedRange.max)
			for _, still in { false, true } do
				for followPhase = 0, 3 do
					local account = newAccount()
					local at = NOW
					local incidents = 0
					while account.kickAt == nil and incidents < 20 do
						incidents += 1
						local current = rideAt(loop, 1, at)
						local leaveAt = current.boardAt + 2
						local stopAt = target(loop, current, leaveAt) + Vector3.new(200, 0, 0)
						serverRun({
							loop = loop,
							ride = current,
							standAt = standOf(loop, current),
							client = function(t: number): Vector3
								if t < leaveAt then
									return target(loop, current, t)
								elseif still then
									return stopAt -- arrêté loin de la ligne avant les contrôles ratés
								end
								return target(loop, current, t) + Vector3.new(200, 0, 0)
							end,
							frozen = function(): boolean
								return false
							end,
							latency = 0.1,
							followPhase = followPhase,
							speedPhase = 1,
							seconds = 15,
							fixed = true,
						}, account)
						at += 15 + ChairLift.OffSeatBoardCooldown
					end
					local label = if still then "arrêté loin de la ligne" else "en mouvement"
					for _, kind in account.stalls do
						Equal(kind, "Counted", `{label} : chaque décrochage est compté`)
					end
					True(account.kickAt ~= nil, `{label} : expulsé`)
					True(
						incidents <= CHECK.KickAfterPulls,
						`{label} : au {CHECK.KickAfterPulls}e décrochage au plus tard`
					)
					True((account.kickAt or math.huge) - NOW < CHECK.KickWindowSeconds, `{label} : en moins de 5 min`)
				end
			end
		end
	)
end
