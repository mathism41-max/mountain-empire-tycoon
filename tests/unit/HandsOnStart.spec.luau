--!strict
-- HandsOnStart.spec : « nouvelle boucle du début », lot 1 (un client seul : arrivée toutes les 20 s, coup de tampon 25 €, paire de skis 35 €, départ) : interrupteur éteint par défaut, valeurs provisoires, phases, cadence, anti-répétition, places (Utilities/HandsOnRules, Config/HandsOnStart ; appliquées par Services/HandsOnService). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Features = require(Shared.Config.Features)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local R = HandsOnRules
local C = HandsOnStart

local AT_COUNTER: HandsOnRules.Where = { atCounter = true, atRack = false }
local AT_RACK: HandsOnRules.Where = { atCounter = false, atRack = true }
local NOWHERE: HandsOnRules.Where = { atCounter = false, atRack = false }

-- Fait avancer l'état jusqu'à `now` par pas de 0,1 s (comme la boucle du serveur) ; renvoie les événements vus.
local function run(state: HandsOnRules.State, from: number, now: number): (HandsOnRules.State, { string })
	local events: { string } = {}
	local t = from
	while t <= now + 1e-9 do
		local after, event = R.Tick(state, t)
		state = after
		if event then
			table.insert(events, event)
		end
		t += 0.1
	end
	return state, events
end

-- État « le client attend son tampon », à l'heure renvoyée (heures exactes : arrivée à FirstArrivalSeconds).
local function waiting(): (HandsOnRules.State, number)
	local arriving = R.Tick(R.New(0), C.FirstArrivalSeconds)
	local now = C.FirstArrivalSeconds + C.WalkInSeconds
	local state = R.Tick(arriving, now)
	return state, now
end

return function(test: TestKit.TestFn)
	test("interrupteur éteint par défaut, valeurs provisoires du lot 1", function()
		Equal((Features :: any).HandsOnStart, false, "Features.HandsOnStart éteint")
		Equal(C.Provisional, true, "valeurs à recaler sur l'économie du 15/12")
		Equal(C.StampCents, 25)
		Equal(C.SkisCents, 35)
		Equal(C.ArrivalSeconds, 20)
		True(C.StampCents == math.floor(C.StampCents) and C.SkisCents == math.floor(C.SkisCents), "unités entières")
		True(C.PressMinSeconds > 0 and C.PressMinSeconds < 1, "anti-répétition courte")
	end)

	test("arrivée : personne, puis un client qui marche, puis qui attend son tampon", function()
		local state = R.New(0)
		Equal(state.phase, "Empty")
		Equal(state.customer, 0)
		local same, event = R.Tick(state, C.FirstArrivalSeconds - 0.01)
		True(same == state, "rien ne change : même table")
		Nil(event)
		local arriving, arrive = R.Tick(state, C.FirstArrivalSeconds)
		Equal(arrive, "Arrive")
		Equal(arriving.phase, "Arriving")
		Equal(arriving.customer, 1)
		Equal(state.phase, "Empty", "l'état d'entrée n'est jamais modifié")
		local _, early = R.Tick(arriving, C.FirstArrivalSeconds + C.WalkInSeconds - 0.01)
		Nil(early)
		local ready, readyEvent = R.Tick(arriving, C.FirstArrivalSeconds + C.WalkInSeconds)
		Equal(readyEvent, "Ready")
		Equal(ready.phase, "WaitStamp")
	end)

	test("le client attend sans limite (tampon puis skis)", function()
		local state, now = waiting()
		local later, event = R.Tick(state, now + 100000)
		True(later == state, "WaitStamp : aucune sortie par le temps")
		Nil(event)
		local stamped = R.Press(state, now, AT_COUNTER)
		local stillThere, event2 = R.Tick(stamped, now + 100000)
		True(stillThere == stamped, "WaitSkis : aucune sortie par le temps")
		Nil(event2)
	end)

	test("boucle complète : tampon 25, prendre, donner 35, départ, total 60", function()
		local state, now = waiting()
		local s1, stamp = R.Press(state, now, AT_COUNTER)
		Equal(stamp.kind, "Stamp")
		Equal(stamp.cents, 25)
		Equal(stamp.customer, 1)
		Equal(s1.phase, "WaitSkis")
		local s2, take = R.Press(s1, now + 5, AT_RACK)
		Equal(take.kind, "Take")
		Equal(take.cents, 0, "prendre une paire ne paie rien")
		Equal(s2.carrying, true)
		local s3, give = R.Press(s2, now + 10, AT_COUNTER)
		Equal(give.kind, "Give")
		Equal(give.cents, 35)
		Equal(s3.phase, "Leaving")
		Equal(s3.carrying, false)
		Equal(s3.paidCents, 60)
		local _, tooEarly = R.Tick(s3, now + 10 + C.WalkOutSeconds - 0.01)
		Nil(tooEarly)
		local gone, goneEvent = R.Tick(s3, now + 10 + C.WalkOutSeconds)
		Equal(goneEvent, "Gone")
		Equal(gone.phase, "Empty")
	end)

	test("anti-répétition : un appui en double ne paie jamais deux fois", function()
		local state, now = waiting()
		local s1, first = R.Press(state, now, AT_COUNTER)
		Equal(first.kind, "Stamp")
		-- Même instant, puis juste avant la fin du délai : refusés, rien ne bouge.
		local s2, double = R.Press(s1, now, AT_COUNTER)
		Equal(double.kind, "None")
		Equal(double.reason, "TooSoon")
		Equal(double.cents, 0)
		True(s2 == s1, "état inchangé")
		local _, almost = R.Press(s1, now + C.PressMinSeconds - 0.01, AT_COUNTER)
		Equal(almost.reason, "TooSoon")
		-- Après le délai, sans paire : toujours rien à payer (le tampon de CE client est déjà pris).
		local s3, again = R.Press(s1, now + C.PressMinSeconds + 0.01, AT_COUNTER)
		Equal(again.kind, "None")
		Equal(again.reason, "NeedSkis")
		Equal(s3.paidCents, 25)
		-- Donner : une seule fois aussi.
		local s4 = R.Press(s3, now + 2, AT_RACK)
		local s5, give = R.Press(s4, now + 4, AT_COUNTER)
		Equal(give.kind, "Give")
		local s6, giveAgain = R.Press(s5, now + 6, AT_COUNTER)
		Equal(giveAgain.kind, "None")
		Equal(giveAgain.reason, "NoCustomer", "le client part déjà")
		Equal(s6.paidCents, 60)
	end)

	test("1000 appuis rapprochés sur un client : 60 au plus", function()
		local state, now = waiting()
		local total = 0
		for i = 1, 1000 do
			local where = if i % 2 == 0 then AT_RACK else AT_COUNTER
			local after, outcome = R.Press(state, now + i * 0.11, where)
			state = after
			total += outcome.cents
			True(outcome.cents == 0 or outcome.cents == 25 or outcome.cents == 35, "montants de la Config seulement")
		end
		Equal(total, 60)
		Equal(state.paidCents, 60)
	end)

	test("refus : trop loin, personne, en marche, pas demandé, déjà une paire", function()
		local empty = R.New(0)
		local _, far = R.Press(empty, 1, NOWHERE)
		Equal(far.reason, "TooFar")
		local _, nobody = R.Press(empty, 1, AT_COUNTER)
		Equal(nobody.reason, "NoCustomer")
		local _, notAsked = R.Press(empty, 1, AT_RACK)
		Equal(notAsked.reason, "NotAsked", "pas de paire prise d'avance")
		local arriving = R.Tick(empty, C.FirstArrivalSeconds)
		local _, walking = R.Press(arriving, C.FirstArrivalSeconds + 1, AT_COUNTER)
		Equal(walking.reason, "NoCustomer", "pas de tampon pendant la marche")
		local state, now = waiting()
		local _, beforeStamp = R.Press(state, now, AT_RACK)
		Equal(beforeStamp.reason, "NotAsked", "le tampon d'abord")
		local stamped = R.Press(state, now, AT_COUNTER)
		local carrying = R.Press(stamped, now + 1, AT_RACK)
		local _, twice = R.Press(carrying, now + 2, AT_RACK)
		Equal(twice.reason, "Carrying")
		local _, nan = R.Press(state, 0 / 0, AT_COUNTER)
		Equal(nan.kind, "None", "heure invalide")
	end)

	test("cadence : une arrivée toutes les 20 s, un seul client à la fois", function()
		local first = C.FirstArrivalSeconds
		-- Le joueur ne fait rien pendant 200 s : toujours le client n° 1.
		local idle, events = run(R.New(0), 0, 200)
		Equal(idle.customer, 1, "jamais deux clients")
		Equal(idle.phase, "WaitStamp")
		Equal(#events, 2, "Arrive puis Ready")
		-- Client servi vite : le suivant arrive 20 s après l'arrivée du premier.
		local state, now = waiting()
		state = R.Press(state, now, AT_COUNTER)
		state = R.Press(state, now + 1, AT_RACK)
		state = R.Press(state, now + 2, AT_COUNTER)
		local gone = R.Tick(state, now + 2 + C.WalkOutSeconds)
		Equal(gone.phase, "Empty")
		Near(gone.nextArrivalAt, first + C.ArrivalSeconds, 1e-6, "d'arrivée en arrivée")
		local waitMore, none = R.Tick(gone, first + C.ArrivalSeconds - 0.01)
		True(waitMore == gone)
		Nil(none)
		local second, arrive = R.Tick(gone, first + C.ArrivalSeconds)
		Equal(arrive, "Arrive")
		Equal(second.customer, 2)
		-- Client servi tard (après 100 s) : le suivant arrive dès que la place est libre, pas avant.
		local late, lateNow = waiting()
		late = R.Press(late, lateNow + 100, AT_COUNTER)
		late = R.Press(late, lateNow + 101, AT_RACK)
		late = R.Press(late, lateNow + 102, AT_COUNTER)
		local stillLeaving, noEvent = R.Tick(late, lateNow + 103)
		Equal(stillLeaving.phase, "Leaving", "le suivant n'arrive pas pendant le départ")
		Nil(noEvent)
		local free = R.Tick(late, lateNow + 102 + C.WalkOutSeconds)
		local third, arriveNow = R.Tick(free, lateNow + 102 + C.WalkOutSeconds)
		Equal(arriveNow, "Arrive")
		Equal(third.customer, 2)
	end)

	test("places du joueur : portées du serveur, une seule place à la fois", function()
		local mat, rack = Vector2.new(0, 0), Vector2.new(60, 0)
		local at = R.Where(Vector2.new(0, C.CounterReachStuds - 0.1), mat, rack)
		True(at.atCounter and not at.atRack, "au guichet")
		local out = R.Where(Vector2.new(0, C.CounterReachStuds + 0.1), mat, rack)
		True(not out.atCounter and not out.atRack, "hors de portée")
		local nearRack = R.Where(Vector2.new(60 - C.RackReachStuds + 0.1, 0), mat, rack)
		True(nearRack.atRack and not nearRack.atCounter, "au râtelier")
		local unknown = R.Where(nil, mat, rack)
		True(not unknown.atCounter and not unknown.atRack, "position inconnue : nulle part")
		local invalid = R.Where(Vector2.new(0 / 0, 0), mat, rack)
		True(not invalid.atCounter and not invalid.atRack, "position invalide")
		-- Places collées : la plus proche gagne.
		local both = R.Where(Vector2.new(1, 0), Vector2.new(0, 0), Vector2.new(5, 0))
		True(both.atCounter and not both.atRack)
		local both2 = R.Where(Vector2.new(4, 0), Vector2.new(0, 0), Vector2.new(5, 0))
		True(both2.atRack and not both2.atCounter)
	end)

	test("invite : même choix que l'appui du serveur, grisée quand rien n'est possible", function()
		local stamp = R.Prompt("WaitStamp", false, AT_COUNTER)
		True(stamp ~= nil and stamp.action == "Stamp" and stamp.ready, "tamponner")
		local nobody = R.Prompt("Empty", false, AT_COUNTER)
		True(nobody ~= nil and nobody.action == "Stamp" and not nobody.ready, "personne : grisée")
		local walking = R.Prompt("Arriving", false, AT_COUNTER)
		True(walking ~= nil and not walking.ready, "client en marche : grisée")
		local needSkis = R.Prompt("WaitSkis", false, AT_COUNTER)
		True(needSkis ~= nil and needSkis.action == "Give" and not needSkis.ready, "sans paire : grisée")
		local give = R.Prompt("WaitSkis", true, AT_COUNTER)
		True(give ~= nil and give.action == "Give" and give.ready, "donner")
		local take = R.Prompt("WaitSkis", false, AT_RACK)
		True(take ~= nil and take.action == "Take" and take.ready, "prendre")
		Nil(R.Prompt("WaitSkis", true, AT_RACK), "déjà une paire : rien au râtelier")
		Nil(R.Prompt("WaitStamp", false, AT_RACK), "pas demandé : rien au râtelier")
		Nil(R.Prompt("WaitStamp", false, NOWHERE), "loin : aucune invite")
		Nil(R.Prompt(nil, false, NOWHERE), "attribut absent")
		-- Une invite prête mène toujours à une action payée ou à une prise ; une invite grisée à un refus.
		local state, now = waiting()
		local _, outcome = R.Press(state, now, AT_COUNTER)
		Equal(outcome.kind, "Stamp")
	end)

	test("points du client et du râtelier (place du nouveau début)", function()
		-- Guichet (20 ; -38), tapis (20 ; -34), location (36 ; -36) : Config/NewStart.
		local counter, mat, rental = Vector2.new(20, -38), Vector2.new(20, -34), Vector2.new(36, -36)
		local p = R.Places(counter, mat, rental)
		Near(p.stand.X, 20, 1e-6)
		Near(p.stand.Y, -38 - C.CustomerFrontMeters, 1e-6, "devant le guichet, côté clients")
		Near(p.arrive.Y, p.stand.Y - C.ArrivalBackMeters, 1e-6)
		True(p.leaveSide.X < 20, "il contourne du côté opposé à la location")
		Near(p.leaveEnd.Y, -34 + C.LeavePastMeters, 1e-6, "vers la piste, au-delà du tapis")
		Near((p.rack - rental).Magnitude, C.RackFrontMeters, 1e-6)
		True((p.rack - counter).Magnitude < (rental - counter).Magnitude, "râtelier entre la location et le guichet")
		-- Portées en studs (2,5 studs par mètre) : le râtelier et le tapis ne se recouvrent pas.
		True((p.rack - mat).Magnitude * 2.5 > C.CounterReachStuds + C.RackReachStuds, "deux places distinctes")
		-- Ancien début : guichet (20 ; -60), tapis (20 ; -56), location (-5 ; -45).
		local old = R.Places(Vector2.new(20, -60), Vector2.new(20, -56), Vector2.new(-5, -45))
		True(old.leaveSide.X > 20, "location à gauche : il contourne à droite")
		True((old.rack - Vector2.new(20, -56)).Magnitude * 2.5 > C.CounterReachStuds + C.RackReachStuds)
		-- Guichet et tapis confondus : aucun NaN.
		local flat = R.Places(counter, counter, counter)
		True(flat.stand.X == flat.stand.X and flat.rack.X == flat.rack.X, "aucun NaN")
	end)
end
