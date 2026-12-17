--!strict
-- HandsOnStart.spec : « nouvelle boucle du début », lots 1 et 2 (clients au guichet : arrivée toutes les 20 s, puis par 2 après 4 min ; file ; UN appui tamponne tous ceux qui attendent, 25 € chacun ; paires prises au râtelier dans la limite de la portée ; UN appui en donne une à chacun, 35 € chacun ; départ) : interrupteur éteint par défaut, valeurs provisoires, phases, cadence, traitement groupé, anti-répétition, places (Utilities/HandsOnRules, Config/HandsOnStart ; appliquées par Services/HandsOnService). Propriétaire : lead-luau-developer.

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
local AT_PC: HandsOnRules.Where = { atCounter = false, atRack = false, atPc = true }

-- Fait avancer l'état jusqu'à `now` par pas de 0,1 s (comme la boucle du serveur) ; renvoie les événements vus.
local function run(state: HandsOnRules.State, from: number, now: number): (HandsOnRules.State, { string })
	local seen: { string } = {}
	local t = from
	while t <= now + 1e-9 do
		local after, events = R.Tick(state, t)
		state = after
		for _, event in events or {} do
			table.insert(seen, event.kind)
		end
		t += 0.1
	end
	return state, seen
end

-- État « `count` clients attendent leur tampon », à l'heure renvoyée ; aucune arrivée naturelle avant longtemps.
local function waiting(count: number, carryMax: number?): (HandsOnRules.State, number)
	local state = R.New(0, carryMax)
	state.nextArrivalAt = 1e6
	state = R.Spawn(state, 0, count)
	local now = C.WalkInSeconds
	state = R.Tick(state, now)
	return state, now
end

local function phases(state: HandsOnRules.State): string
	local list: { string } = {}
	for _, customer in state.customers do
		table.insert(list, customer.phase)
	end
	return table.concat(list, ",")
end

return function(test: TestKit.TestFn)
	test("interrupteur éteint par défaut, valeurs provisoires", function()
		Equal((Features :: any).HandsOnStart, false, "Features.HandsOnStart éteint")
		Equal(C.Provisional, true, "valeurs à recaler sur l'économie du 15/12")
		Equal(C.StampCents, 25)
		Equal(C.SkisCents, 35)
		Equal(C.ArrivalSeconds, 20)
		Equal(C.GroupAfterSeconds, 240, "par 2 à partir de 4 min")
		Equal(C.GroupSize, 2)
		Equal(C.CarryPairs, 2, "portée du début")
		Equal(C.CarryPairsMax, 4, "portée après l'achat (plus tard)")
		True(C.StampCents == math.floor(C.StampCents) and C.SkisCents == math.floor(C.SkisCents), "unités entières")
		True(C.PressMinSeconds > 0 and C.PressMinSeconds < 1, "anti-répétition courte")
	end)

	test("arrivée : personne, puis un client qui marche, puis qui attend son tampon", function()
		local state = R.New(0)
		Equal(#state.customers, 0)
		Equal(state.carryMax, C.CarryPairs)
		local same, none = R.Tick(state, C.FirstArrivalSeconds - 0.01)
		True(same == state, "rien ne change : même table")
		Nil(none)
		local arriving, arrive = R.Tick(state, C.FirstArrivalSeconds)
		True(arrive ~= nil and #arrive == 1 and arrive[1].kind == "Arrive", "une arrivée")
		Equal(phases(arriving), "Arriving")
		Equal(arriving.customers[1].id, 1)
		Equal(arriving.customers[1].slot, 1)
		Equal(#state.customers, 0, "l'état d'entrée n'est jamais modifié")
		local _, early = R.Tick(arriving, C.FirstArrivalSeconds + C.WalkInSeconds - 0.01)
		Nil(early)
		local ready, readyEvents = R.Tick(arriving, C.FirstArrivalSeconds + C.WalkInSeconds)
		True(readyEvents ~= nil and readyEvents[1].kind == "Ready")
		Equal(phases(ready), "WaitStamp")
		Equal(arriving.customers[1].phase, "Arriving", "le client d'entrée n'est pas modifié")
	end)

	test("les clients attendent sans limite (tampon puis skis)", function()
		local state, now = waiting(1)
		local later, events = R.Tick(state, now + 100000)
		True(later == state, "WaitStamp : aucune sortie par le temps")
		Nil(events)
		local stamped = R.Press(state, now, AT_COUNTER)
		local stillThere, events2 = R.Tick(stamped, now + 100000)
		True(stillThere == stamped, "WaitSkis : aucune sortie par le temps")
		Nil(events2)
	end)

	test("un client : tampon 25, prendre, donner 35, départ, total 60", function()
		local state, now = waiting(1)
		local s1, stamp = R.Press(state, now, AT_COUNTER)
		Equal(stamp.kind, "Stamp")
		Equal(stamp.cents, 25)
		Equal(stamp.count, 1)
		Equal(stamp.ids[1], 1)
		Equal(phases(s1), "WaitSkis")
		local s2, take = R.Press(s1, now + 5, AT_RACK)
		Equal(take.kind, "Take")
		Equal(take.cents, 0, "prendre une paire ne paie rien")
		Equal(take.count, 1, "une paire par client qui attend, pas plus")
		Equal(s2.carrying, 1)
		local s3, give = R.Press(s2, now + 10, AT_COUNTER)
		Equal(give.kind, "Give")
		Equal(give.cents, 35)
		Equal(phases(s3), "Leaving")
		Equal(s3.carrying, 0)
		Equal(s3.paidCents, 60)
		local _, tooEarly = R.Tick(s3, now + 10 + C.WalkOutSeconds - 0.01)
		Nil(tooEarly)
		local gone, goneEvents = R.Tick(s3, now + 10 + C.WalkOutSeconds)
		True(goneEvents ~= nil and goneEvents[1].kind == "Gone" and goneEvents[1].id == 1)
		Equal(#gone.customers, 0)
	end)

	test("groupé : 2 clients, portée 2 : un appui chacun (50, 2 paires, 70)", function()
		local state, now = waiting(2)
		Equal(phases(state), "WaitStamp,WaitStamp")
		local s1, stamp = R.Press(state, now, AT_COUNTER)
		Equal(stamp.kind, "Stamp")
		Equal(stamp.count, 2, "UN appui tamponne tous ceux qui attendent")
		Equal(stamp.cents, 50)
		Equal(phases(s1), "WaitSkis,WaitSkis")
		local s2, take = R.Press(s1, now + 1, AT_RACK)
		Equal(take.count, 2, "UN passage : autant de paires que de clients")
		Equal(s2.carrying, 2)
		local _, again = R.Press(s2, now + 2, AT_RACK)
		Equal(again.reason, "Carrying", "pas de paire en trop")
		local s3, give = R.Press(s2, now + 2, AT_COUNTER)
		Equal(give.kind, "Give")
		Equal(give.count, 2, "UN appui donne une paire à chacun")
		Equal(give.cents, 70)
		Equal(s3.carrying, 0)
		Equal(phases(s3), "Leaving,Leaving")
		Equal(s3.paidCents, 120)
	end)

	test("groupé : 3 clients, portée 2 : il en reste un à servir", function()
		local state, now = waiting(3)
		local s1, stamp = R.Press(state, now, AT_COUNTER)
		Equal(stamp.count, 3)
		Equal(stamp.cents, 75)
		local s2, take = R.Press(s1, now + 1, AT_RACK)
		Equal(take.count, 2, "limite de la portée")
		local s3, give = R.Press(s2, now + 2, AT_COUNTER)
		Equal(give.count, 2)
		Equal(give.cents, 70)
		Equal(give.ids[1], 1, "les plus anciens d'abord")
		Equal(give.ids[2], 2)
		Equal(phases(s3), "Leaving,Leaving,WaitSkis")
		local _, need = R.Press(s3, now + 3, AT_COUNTER)
		Equal(need.reason, "NeedSkis", "le 3e attend encore sa paire")
		local s4, take2 = R.Press(s3, now + 3, AT_RACK)
		Equal(take2.count, 1)
		local s5, give2 = R.Press(s4, now + 4, AT_COUNTER)
		Equal(give2.count, 1)
		Equal(give2.ids[1], 3)
		Equal(s5.paidCents, 75 + 105)
		-- Portée 4 (achat futur) : les 3 d'un coup.
		local wide, wideNow = waiting(3, C.CarryPairsMax)
		wide = R.Press(wide, wideNow, AT_COUNTER)
		local _, takeAll = R.Press(wide, wideNow + 1, AT_RACK)
		Equal(takeAll.count, 3)
	end)

	test("groupé : donner d'abord, puis tamponner les nouveaux (un appui = une seule chose)", function()
		local state, now = waiting(1)
		state = R.Press(state, now, AT_COUNTER)
		state = R.Press(state, now + 1, AT_RACK)
		-- Un 2e client arrive et attend son tampon pendant que le joueur revient avec la paire.
		state = R.Spawn(state, now + 1, 1)
		state = R.Tick(state, now + 1 + C.WalkInSeconds)
		Equal(phases(state), "WaitSkis,WaitStamp")
		local s1, give = R.Press(state, now + 6, AT_COUNTER)
		Equal(give.kind, "Give")
		Equal(give.cents, 35)
		Equal(phases(s1), "Leaving,WaitStamp")
		local s2, stamp = R.Press(s1, now + 7, AT_COUNTER)
		Equal(stamp.kind, "Stamp")
		Equal(stamp.cents, 25)
		Equal(stamp.ids[1], 2)
		Equal(phases(s2), "Leaving,WaitSkis")
		-- Le râtelier ne compte que les clients qui attendent DÉJÀ leurs skis.
		local _, notYet = R.Press(s1, now + 7, AT_RACK)
		Equal(notYet.reason, "NotAsked")
	end)

	test("anti-répétition : un appui en double ne paie jamais deux fois", function()
		local state, now = waiting(2)
		local s1, first = R.Press(state, now, AT_COUNTER)
		Equal(first.cents, 50)
		-- Même instant, puis juste avant la fin du délai : refusés, rien ne bouge.
		local s2, double = R.Press(s1, now, AT_COUNTER)
		Equal(double.kind, "None")
		Equal(double.reason, "TooSoon")
		Equal(double.cents, 0)
		True(s2 == s1, "état inchangé")
		local _, almost = R.Press(s1, now + C.PressMinSeconds - 0.01, AT_COUNTER)
		Equal(almost.reason, "TooSoon")
		-- Après le délai, sans paire : toujours rien à payer (les tampons sont déjà pris).
		local s3, again = R.Press(s1, now + C.PressMinSeconds + 0.01, AT_COUNTER)
		Equal(again.kind, "None")
		Equal(again.reason, "NeedSkis")
		Equal(s3.paidCents, 50)
		-- Donner : une seule fois aussi.
		local s4 = R.Press(s3, now + 2, AT_RACK)
		local s5, give = R.Press(s4, now + 4, AT_COUNTER)
		Equal(give.cents, 70)
		local s6, giveAgain = R.Press(s5, now + 6, AT_COUNTER)
		Equal(giveAgain.kind, "None")
		Equal(giveAgain.reason, "NoCustomer", "les clients partent déjà")
		Equal(s6.paidCents, 120)
	end)

	test("1000 appuis rapprochés sur 3 clients : 180 au plus, jamais plus de paires que la portée", function()
		local state, now = waiting(3)
		local total = 0
		for i = 1, 1000 do
			local where = if i % 2 == 0 then AT_RACK else AT_COUNTER
			local after, outcome = R.Press(state, now + i * 0.11, where)
			state = after
			total += outcome.cents
			True(outcome.cents % 25 == 0 or outcome.cents % 35 == 0, "multiples des montants de la Config")
			True(state.carrying >= 0 and state.carrying <= state.carryMax, "portée respectée")
		end
		Equal(total, 180)
		Equal(state.paidCents, 180)
		Equal(state.carrying, 0, "aucune paire en trop")
	end)

	test("refus : trop loin, personne, en marche, pas demandé, heure invalide", function()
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
		local state, now = waiting(1)
		local _, beforeStamp = R.Press(state, now, AT_RACK)
		Equal(beforeStamp.reason, "NotAsked", "le tampon d'abord")
		local _, nan = R.Press(state, 0 / 0, AT_COUNTER)
		Equal(nan.kind, "None", "heure invalide")
	end)

	test("cadence : une arrivée toutes les 20 s, par 2 après 4 min, file de 6 au plus", function()
		Equal(R.GroupSize(0), 1)
		Equal(R.GroupSize(C.GroupAfterSeconds - 0.01), 1)
		Equal(R.GroupSize(C.GroupAfterSeconds), C.GroupSize)
		-- Le joueur ne fait rien : un client de plus toutes les 20 s, puis la file se remplit et s'arrête à QueueMax.
		local idle = run(R.New(0), 0, C.FirstArrivalSeconds + C.ArrivalSeconds * 2 + 5)
		Equal(#idle.customers, 3, "arrivées à 3 s, 23 s, 43 s")
		Equal(phases(idle), "WaitStamp,WaitStamp,WaitStamp")
		local full = run(R.New(0), 0, 1000)
		Equal(#full.customers, C.QueueMax, "file pleine : les arrivées attendent")
		local slots: { [number]: boolean } = {}
		for _, customer in full.customers do
			True(not slots[customer.slot], "chacun sa place")
			slots[customer.slot] = true
			True(customer.slot >= 1 and customer.slot <= C.QueueMax)
		end
		-- D'arrivée en arrivée.
		local first = R.Tick(R.New(0), C.FirstArrivalSeconds)
		Near(first.nextArrivalAt, C.FirstArrivalSeconds + C.ArrivalSeconds, 1e-6)
		-- Après 4 min de boucle : 2 à la fois.
		local late = R.New(0)
		late.nextArrivalAt = C.GroupAfterSeconds + 1
		local grouped, events = R.Tick(late, C.GroupAfterSeconds + 1)
		Equal(#grouped.customers, C.GroupSize)
		True(events ~= nil and #events == C.GroupSize, "deux arrivées en même temps")
		True(grouped.customers[1].slot ~= grouped.customers[2].slot, "deux places différentes")
		-- Une place se libère : l'arrivée en retard part tout de suite, dans la place libérée.
		local state = full
		local now = 1000
		state = R.Press(state, now + 1, AT_COUNTER)
		state = R.Press(state, now + 2, AT_RACK)
		state = R.Press(state, now + 3, AT_COUNTER)
		Equal(R.Count(state).leaving, 2)
		local freed, freedEvents = R.Tick(state, now + 3 + C.WalkOutSeconds)
		True(freedEvents ~= nil, "départs puis arrivée")
		Equal(#freed.customers, C.QueueMax - 2 + C.GroupSize, "le groupe suivant prend les places libres")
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

	test("invite : active seulement quand l'appui a un effet, même choix que le serveur", function()
		local function view(stamp: number, skis: number, carry: number): HandsOnRules.PromptView
			return { stamp = stamp, skis = skis, carry = carry, carryMax = C.CarryPairs }
		end
		local stamp = R.Prompt(view(2, 0, 0), AT_COUNTER)
		True(stamp ~= nil and stamp.action == "Stamp" and stamp.ready, "tamponner")
		local nobody = R.Prompt(view(0, 0, 0), AT_COUNTER)
		True(nobody ~= nil and nobody.action == "Stamp" and not nobody.ready, "personne : grisée")
		local needSkis = R.Prompt(view(0, 1, 0), AT_COUNTER)
		True(needSkis ~= nil and needSkis.action == "Give" and not needSkis.ready, "sans paire : grisée")
		local give = R.Prompt(view(1, 1, 1), AT_COUNTER)
		True(give ~= nil and give.action == "Give" and give.ready, "donner d'abord")
		local leftover = R.Prompt(view(1, 0, 1), AT_COUNTER)
		True(leftover ~= nil and leftover.action == "Stamp" and leftover.ready, "paire en main, personne à servir")
		local take = R.Prompt(view(0, 2, 0), AT_RACK)
		True(take ~= nil and take.action == "Take" and take.ready, "prendre")
		local more = R.Prompt(view(0, 2, 1), AT_RACK)
		True(more ~= nil and more.ready, "il manque une paire")
		Nil(R.Prompt(view(0, 3, 2), AT_RACK), "portée pleine : rien au râtelier")
		Nil(R.Prompt(view(0, 1, 1), AT_RACK), "assez de paires : rien au râtelier")
		Nil(R.Prompt(view(2, 0, 0), AT_RACK), "pas demandé : rien au râtelier")
		Nil(R.Prompt(view(2, 2, 2), NOWHERE), "loin : aucune invite")
		-- Même choix que le serveur sur un état réel.
		local state, now = waiting(2)
		local counts = R.Count(state)
		local offer = R.Prompt(view(counts.stamp, counts.skis, state.carrying), AT_COUNTER)
		local _, outcome = R.Press(state, now, AT_COUNTER)
		True(offer ~= nil and offer.ready and offer.action == outcome.kind, "invite prête = action faite")
	end)

	test("points des clients et du râtelier (place du nouveau début)", function()
		-- Guichet (20 ; -38), tapis (20 ; -34), location (36 ; -36) : Config/NewStart.
		local counter, mat, rental = Vector2.new(20, -38), Vector2.new(20, -34), Vector2.new(36, -36)
		local p = R.Places(counter, mat, rental)
		Near(p.stand.X, 20, 1e-6)
		Near(p.stand.Y, -38 - C.CustomerFrontMeters, 1e-6, "devant le guichet, côté clients")
		Equal(#p.slots, C.QueueMax)
		Equal(#p.arrivals, C.QueueMax)
		-- File : personne ne se chevauche (au moins 2 m entre deux places), 1er rang centré sur l'axe.
		for i = 1, #p.slots do
			for j = i + 1, #p.slots do
				True((p.slots[i] - p.slots[j]).Magnitude >= 2, `places {i} et {j} trop proches`)
			end
			True(p.slots[i].Y <= p.stand.Y + 1e-6, "toute la file du côté des clients")
			Near(p.arrivals[i].Y, p.slots[i].Y - C.ArrivalBackMeters, 1e-6)
		end
		Near((p.slots[1].X + p.slots[2].X) / 2, 20, 1e-6, "1er rang centré")
		True(p.leaveSide.X < 20, "ils contournent du côté opposé à la location")
		Near(p.leaveEnd.Y, -34 + C.LeavePastMeters, 1e-6, "vers la piste, au-delà du tapis")
		Near((p.rack - rental).Magnitude, C.RackFrontMeters, 1e-6)
		True((p.rack - counter).Magnitude < (rental - counter).Magnitude, "râtelier entre la location et le guichet")
		-- Portées en studs (2,5 studs par mètre) : le râtelier et le tapis ne se recouvrent pas.
		True((p.rack - mat).Magnitude * 2.5 > C.CounterReachStuds + C.RackReachStuds, "deux places distinctes")
		-- Ancien début : guichet (20 ; -60), tapis (20 ; -56), location (-5 ; -45).
		local old = R.Places(Vector2.new(20, -60), Vector2.new(20, -56), Vector2.new(-5, -45))
		True(old.leaveSide.X > 20, "location à gauche : ils contournent à droite")
		True((old.rack - Vector2.new(20, -56)).Magnitude * 2.5 > C.CounterReachStuds + C.RackReachStuds)
		-- Guichet et tapis confondus : aucun NaN.
		local flat = R.Places(counter, counter, counter)
		True(flat.stand.X == flat.stand.X and flat.rack.X == flat.rack.X, "aucun NaN")
		-- Lot 3 : le PC, près du tapis, du côté de la location ; trois places distinctes (studs).
		True(p.pc.X > 20 and p.pc.Y > -34, "côté location, en arrière du tapis")
		True((p.pc - mat).Magnitude * 2.5 > C.CounterReachStuds + C.PcReachStuds, "PC et tapis distincts")
		True((p.pc - p.rack).Magnitude * 2.5 > C.RackReachStuds + C.PcReachStuds, "PC et râtelier distincts")
		True(old.pc.X < 20, "ancien début : location à gauche, PC à gauche")
		True((old.pc - old.rack).Magnitude * 2.5 > C.RackReachStuds + C.PcReachStuds)
		local atPc = R.Where(p.pc * 2.5, mat * 2.5, p.rack * 2.5, p.pc * 2.5)
		True(atPc.atPc == true and not atPc.atCounter and not atPc.atRack, "au PC")
		local noPc = R.Where(p.pc * 2.5, mat * 2.5, p.rack * 2.5)
		True(noPc.atPc ~= true and not noPc.atCounter, "sans PC : nulle part")
	end)

	test("ordre du début : réparer le téléski, puis le PC, puis les clients", function()
		Equal(C.SlopePriceCents, 0, "1re piste verte offerte (Cadeau de Marcel)")
		Equal(C.SlopePad, "OpenSlope", "même chemin serveur que la 1re plaque du Réveil")
		Equal(R.Stage(false, false), "Repair")
		Equal(R.Stage(true, false), "Pc")
		Equal(R.Stage(true, true), "Customers")
		Equal(R.Stage(false, true), "Customers", "piste déjà ouverte (profil d'avant) : les clients")
		Equal(R.PcLit(false, false), false, "PC éteint avant la réparation")
		Equal(R.PcLit(true, false), true, "téléski réparé : il s'allume")
		Equal(R.PcLit(false, true), true, "piste déjà ouverte : allumé")
		-- Réparation proposée tout de suite, jusqu'à ce qu'elle soit faite ou le téléski accordé.
		Equal(R.BoltPending({ awakening = true, heritageSeen = false, liftGranted = false }), true)
		Equal(R.BoltPending({ awakening = true, heritageSeen = true, liftGranted = false }), false, "déjà réparé")
		Equal(R.BoltPending({ awakening = true, heritageSeen = false, liftGranted = true }), false, "déjà accordé")
		Equal(R.BoltPending({ awakening = false, heritageSeen = false, liftGranted = false }), false, "Réveil fini")
		-- Invite : rien tant qu'il est éteint, un appui pour ouvrir l'écran ensuite.
		local view: HandsOnRules.PromptView = { stamp = 0, skis = 0, carry = 0, carryMax = 2, pc = false }
		Nil(R.Prompt(view, AT_PC), "éteint : objet du décor")
		view.pc = true
		local offer = R.Prompt(view, AT_PC)
		True(offer ~= nil and offer.action == "Pc" and offer.ready, "allumé : ouvrir l'écran")
	end)

	test("aucun client avant la piste ; le 1er arrive peu après sa pose", function()
		local state = R.New(0)
		local closed, seen = state, {}
		for t = 0, 600 do
			local after, events = R.Tick(closed, t / 10, false)
			closed = after
			for _, event in events or {} do
				table.insert(seen, event.kind)
			end
		end
		Equal(#seen, 0, "60 s sans piste : personne")
		Equal(closed, state, "et le même état (rien ne change)")
		-- La piste est posée à t = 60 : 1er client AfterSlopeArrivalSeconds plus tard, pas avant.
		local open = R.OpenArrivals(closed, 60)
		Equal(open.startedAt, 60, "la cadence se compte à partir de la piste")
		local _, early = R.Tick(open, 60 + C.AfterSlopeArrivalSeconds - 0.1, true)
		Nil(early, "pas encore")
		local arrived, events = R.Tick(open, 60 + C.AfterSlopeArrivalSeconds, true)
		True(events ~= nil and events[1].kind == "Arrive", "le 1er client arrive")
		Equal(#arrived.customers, 1)
		True(C.AfterSlopeArrivalSeconds + C.WalkInSeconds < 60, "moins d'une minute jusqu'au 1er client")
	end)

	test("PC : la piste offerte ; un seul achat ; jamais deux fois", function()
		local state = R.New(0)
		local broke: HandsOnRules.Context = { slopeOpen = false, balance = 0, repaired = false }
		local _, off = R.Press(state, 10, AT_PC, broke)
		Equal(off.kind, "None")
		Equal(off.reason, "PcOff", "téléski pas réparé : PC éteint, rien à prendre")
		local _, noContext = R.Press(state, 10, AT_PC)
		Equal(noContext.reason, "PcOff", "sans état connu : éteint")
		Equal(R.PcOffer(false), "GreenSlope")
		Nil(R.PcOffer(true), "piste ouverte : plus rien à proposer")
		-- Réparé, 0 € en poche : la piste offerte se prend quand même.
		local bought, buy = R.Press(state, 10, AT_PC, { slopeOpen = false, balance = 0, repaired = true })
		Equal(buy.kind, "Buy")
		Equal(buy.price, 0, "offerte : prix de la Config, jamais du client")
		Equal(buy.item, "GreenSlope")
		Equal(buy.cents, 0, "un achat ne crédite rien")
		Equal(bought.paidCents, 0)
		-- Double appui : trop tôt ; puis, la piste ouverte (état existant relu par le serveur) : déjà prise.
		local _, double = R.Press(bought, 10, AT_PC, { slopeOpen = false, balance = 0, repaired = true })
		Equal(double.reason, "TooSoon")
		local _, owned = R.Press(bought, 11, AT_PC, { slopeOpen = true, balance = 0, repaired = true })
		Equal(owned.kind, "None")
		Equal(owned.reason, "Owned")
	end)

	test("achat payant au PC (gardé pour la 2e piste) : refus propres", function()
		local okFree = R.CanBuy(0, 0, true, "GreenSlope")
		True(okFree, "offert : toujours permis")
		local okPaid = R.CanBuy(150, 150, true, "Item")
		True(okPaid, "solde juste suffisant")
		local _, poor = R.CanBuy(150, 149, true, "Item")
		Equal(poor, "Funds", "pas assez d'argent")
		local _, nan = R.CanBuy(150, 0 / 0, true, "Item")
		Equal(nan, "Funds", "solde invalide : refus")
		local _, negative = R.CanBuy(-5, 1000, true, "Item")
		Equal(negative, "Funds", "prix invalide : refus")
		local _, off = R.CanBuy(150, 1000, false, "Item")
		Equal(off, "PcOff")
		local _, nothing = R.CanBuy(150, 1000, true, nil)
		Equal(nothing, "Owned")
	end)

	test("objectif de l'ancien début validé sans prime quand la boucle est allumée", function()
		Equal(R.UnpaidObjective("TraceSlope"), true, "ouvrir la piste au PC ne verse pas les 500 de TraceSlope")
		Equal(R.UnpaidObjective("OpenStation"), true, "ni les 1 000 de l'ouverture (téléski accordé)")
		Equal(R.UnpaidObjective("BuildCafe"), false, "les autres objectifs ne sont pas touchés")
		Equal(R.UnpaidObjective(nil), false)
		Equal(R.UnpaidObjective(12), false)
		-- La règle de validation : prime 0 = marqué réussi, `pay` jamais appelé, et plus jamais payable ensuite.
		local EconomyRules = require(Shared.Utilities.EconomyRules)
		local completed: { [string]: number } = {}
		local paid = 0
		local function pay(spec): boolean
			paid += spec.reward
			return true
		end
		local function unpaid(id: unknown)
			local spec = EconomyRules.GetObjective(id)
			if spec == nil then
				return nil
			end
			local copy = table.clone(spec)
			copy.reward = 0
			return copy
		end
		local ok = EconomyRules.CompleteObjective(completed, "TraceSlope", 100, pay, unpaid)
		True(ok, "validé")
		Equal(paid, 0, "aucune prime versée")
		True(completed.TraceSlope ~= nil, "marqué réussi")
		local again, refusal = EconomyRules.CompleteObjective(completed, "TraceSlope", 200, pay)
		Equal(again, false, "interrupteur éteint ensuite : jamais payé")
		Equal(refusal, "AlreadyCompleted")
		Equal(paid, 0)
	end)

	test("piste ouverte : un client rapporte 25 + 35, sans multiplicateur", function()
		local open: HandsOnRules.Context = { slopeOpen = true, balance = 0, repaired = true }
		local state, now = waiting(2)
		local s1, stamp = R.Press(state, now, AT_COUNTER, open)
		Equal(stamp.cents, 2 * C.StampCents)
		local s2 = R.Press(s1, now + 1, AT_RACK, open)
		local s3, give = R.Press(s2, now + 2, AT_COUNTER, open)
		Equal(give.cents, 2 * C.SkisCents)
		Equal(s3.paidCents, 2 * (C.StampCents + C.SkisCents))
		Equal(s3.paidCents, 120)
	end)

	test("solde de départ : 0 quand la boucle est le début par défaut ; profil existant jamais touché", function()
		Equal(R.StartingGrant(false, false, 1_000), 1_000, "drapeau éteint : la valeur actuelle")
		Equal(R.StartingGrant(false, true, 1_000), 0, "drapeau allumé : on démarre sans argent")
		Nil(R.StartingGrant(true, false, 1_000), "déjà versé : rien")
		Nil(R.StartingGrant(true, true, 1_000), "déjà versé, drapeau allumé : rien non plus")
	end)

	test("Léa : verrouillée, débloquée à 20 clients, embauchée ; débloquer n'est pas embaucher", function()
		Equal(C.LeaUnlockServed, 20)
		Equal(R.LeaState(0, false), "Locked")
		Equal(R.LeaState(19, false), "Locked")
		Equal(R.LeaState(20, false), "Ready")
		Equal(R.LeaState(500, false), "Ready", "débloquée, toujours pas embauchée")
		Equal(R.LeaState(0, true), "Hired", "embauchée : le compteur ne compte plus")
		Equal(R.LeaState(0 / 0, false), "Locked", "compteur invalide : verrouillée")
		Equal(R.UnpaidObjective("HireFirst"), true, "l'embauche ne verse pas la prime de l'ancien début")
	end)

	test("embauche au PC : refus propres, prix de la Config", function()
		local function input(lea: HandsOnRules.LeaState, balance: number): HandsOnRules.TeamInput
			return { lea = lea, level = 0, balance = balance, atPc = true, lit = true }
		end
		local ok, _, price = R.CheckHire(input("Ready", C.LeaHireCents))
		True(ok, "débloquée, solde juste suffisant")
		Equal(price, 1_800)
		local _, locked = R.CheckHire(input("Locked", 99_999))
		Equal(locked, "Locked", "pas débloquée : pas d'embauche, même riche")
		local _, owned = R.CheckHire(input("Hired", 99_999))
		Equal(owned, "Owned", "jamais deux fois")
		local _, funds, shown = R.CheckHire(input("Ready", C.LeaHireCents - 1))
		Equal(funds, "Funds")
		Equal(shown, C.LeaHireCents, "le prix reste dit au refus")
		local _, nan = R.CheckHire(input("Ready", 0 / 0))
		Equal(nan, "Funds")
		local far = input("Ready", 99_999)
		far.atPc = false
		local _, tooFar = R.CheckHire(far)
		Equal(tooFar, "TooFar", "loin du PC : rien")
		local off = input("Ready", 99_999)
		off.lit = false
		local _, pcOff = R.CheckHire(off)
		Equal(pcOff, "PcOff")
	end)

	test("un seul trait : 5 niveaux, x1,8 à chaque niveau, cadence plus courte", function()
		local prices = {}
		for level = 0, C.LeaLevels - 1 do
			table.insert(prices, R.LeaTrainPrice(level))
		end
		Equal(#prices, 5)
		Equal(prices[1], 2_500)
		Equal(prices[2], 4_500)
		Equal(prices[3], 8_100)
		Equal(prices[4], 14_580)
		Equal(prices[5], 26_244)
		Nil(R.LeaTrainPrice(C.LeaLevels), "dernier niveau : plus rien à vendre")
		Equal(R.LeaLevel(11), C.LeaLevels, "pastilles de l'ancienne équipe au-delà : bornées")
		Equal(R.LeaLevel(-3), 0)
		Equal(R.LeaLevel("x"), 0)
		Near(R.LeaStampSeconds(0), 2.5, 1e-9)
		Near(R.LeaStampSeconds(5), 1.0, 1e-9)
		True(R.LeaStampSeconds(1) < R.LeaStampSeconds(0), "chaque niveau raccourcit")
		local function input(lea: HandsOnRules.LeaState, level: number, balance: number): HandsOnRules.TeamInput
			return { lea = lea, level = level, balance = balance, atPc = true, lit = true }
		end
		local ok, _, price, after = R.CheckTrain(input("Hired", 0, 2_500))
		True(ok)
		Equal(price, 2_500)
		Equal(after, 1)
		local _, notHired = R.CheckTrain(input("Ready", 0, 99_999))
		Equal(notHired, "Locked", "pas embauchée : rien à améliorer")
		local _, cap = R.CheckTrain(input("Hired", 5, 99_999))
		Equal(cap, "Cap")
		local _, funds, shown = R.CheckTrain(input("Hired", 1, 4_499))
		Equal(funds, "Funds")
		Equal(shown, 4_500)
	end)

	test("Léa tamponne seule ; jamais deux fois ; 3 clients par arrivée", function()
		local state, now = waiting(2)
		-- Trop tôt : rien, le même état.
		local same, none, zero = R.LeaStamp(state, now + 1, 0)
		Equal(same, state)
		Equal(#none, 0)
		Equal(zero, 0)
		-- 2,5 s après leur arrivée à la fenêtre : les 2 sont tamponnés, 25 chacun, sans appui.
		local stamped, ids, cents = R.LeaStamp(state, now + C.LeaStampSeconds, 0)
		Equal(#ids, 2)
		Equal(cents, 2 * C.StampCents)
		Equal(R.Count(stamped).skis, 2, "ils attendent leurs skis : le joueur ne fait plus que ça")
		Equal(stamped.paidCents, state.paidCents + 2 * C.StampCents)
		local again, twice, paid = R.LeaStamp(stamped, now + 60, 0)
		Equal(again, stamped, "déjà tamponnés : rien")
		Equal(#twice, 0)
		Equal(paid, 0)
		-- Le joueur a tamponné avant elle (2e poste) : elle ne repaie pas.
		local byHand = R.Press(state, now, AT_COUNTER)
		local _, late = R.LeaStamp(byHand, now + 60, 0)
		Equal(#late, 0)
		-- Trait amélioré : plus vite.
		local _, fast = R.LeaStamp(state, now + R.LeaStampSeconds(5), 5)
		Equal(#fast, 2)
		local _, slow = R.LeaStamp(state, now + R.LeaStampSeconds(5), 0)
		Equal(#slow, 0)
		-- Arrivées : 3 à la fois avec Léa, cadence inchangée.
		Equal(R.GroupSize(0, true), C.LeaGroupSize)
		Equal(R.GroupSize(0, false), 1)
		Equal(C.LeaGroupSize, 3)
		local open = R.OpenArrivals(R.New(0), 0)
		local arrived, events = R.Tick(open, C.AfterSlopeArrivalSeconds, true, true)
		Equal(#arrived.customers, 3)
		True(events ~= nil and #events == 3)
	end)
end
