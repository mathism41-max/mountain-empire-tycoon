--!strict
-- HandsOnStart.spec : « nouvelle boucle du début », lots 1 et 2 (clients au guichet : arrivée toutes les 20 s, puis par 2 après 4 min ; file ; 1 appui = 1 forfait tamponné, 25 € chacun, départ groupé au dernier coup du lot (18/12) ; paires prises au râtelier dans la limite de la portée ; UN appui en donne une à chacun, 35 € chacun ; départ) : interrupteur éteint par défaut, valeurs provisoires, phases, cadence, traitement groupé, anti-répétition, places (Utilities/HandsOnRules, Config/HandsOnStart ; appliquées par Services/HandsOnService). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Features = require(Shared.Config.Features)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnPoses = require(Shared.Utilities.HandsOnPoses)
local HandsOnCameraRules = require(Shared.Utilities.HandsOnCameraRules)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local R = HandsOnRules
local C = HandsOnStart

local AT_COUNTER: HandsOnRules.Where = { atCounter = true, atRack = false }
local AT_RACK: HandsOnRules.Where = { atCounter = false, atRack = true }
-- Devant les clients qui attendent leurs skis (17/12 : la remise ne se fait plus au comptoir).
local AT_GIVE: HandsOnRules.Where = { atCounter = false, atRack = false, atGive = true }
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

-- Tamponne tout le lot, un appui par client, au même instant (clics rapides) ; rend le total et le nombre d'appuis.
local function stampAll(
	state: HandsOnRules.State,
	now: number,
	context: HandsOnRules.Context?
): (HandsOnRules.State, number, number)
	local cents, presses = 0, 0
	while R.Count(state).stamp > 0 and presses < 50 do
		local after, outcome = R.Press(state, now, AT_COUNTER, context)
		Equal(outcome.kind, "Stamp")
		Equal(outcome.count, 1, "1 appui = 1 forfait")
		state = after
		cents += outcome.cents
		presses += 1
	end
	return state, cents, presses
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
		Equal((Features :: any).HandsOnStart, true, "allumé, pour les parties neuves seulement (FeatureGate)")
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
		local s3, give = R.Press(s2, now + 10, AT_GIVE)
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

	test("groupé : 2 clients, portée 2 : 2 coups de tampon (50), 2 paires, 70", function()
		local state, now = waiting(2)
		Equal(phases(state), "WaitStamp,WaitStamp")
		local half, first = R.Press(state, now, AT_COUNTER)
		Equal(first.kind, "Stamp")
		Equal(first.count, 1, "1 appui = 1 forfait")
		Equal(first.cents, 25)
		Equal(first.ids[1], 1, "le plus ancien d'abord")
		Equal(phases(half), "Stamped,WaitStamp", "le 1er reste au guichet jusqu'au dernier coup")
		local s1, second = R.Press(half, now, AT_COUNTER)
		Equal(second.ids[1], 2)
		Equal(first.cents + second.cents, 50, "total inchangé")
		Equal(phases(s1), "WaitSkis,WaitSkis")
		local s2, take = R.Press(s1, now + 1, AT_RACK)
		Equal(take.count, 2, "UN passage : autant de paires que de clients")
		Equal(s2.carrying, 2)
		local _, again = R.Press(s2, now + 2, AT_RACK)
		Equal(again.reason, "Carrying", "pas de paire en trop")
		local s3, give = R.Press(s2, now + 2, AT_GIVE)
		Equal(give.kind, "Give")
		Equal(give.count, 2, "UN appui donne une paire à chacun")
		Equal(give.cents, 70)
		Equal(s3.carrying, 0)
		Equal(phases(s3), "Leaving,Leaving")
		Equal(s3.paidCents, 120)
	end)

	test("groupé : 3 clients, portée 2 : il en reste un à servir", function()
		local state, now = waiting(3)
		local s1, cents, presses = stampAll(state, now)
		Equal(presses, 3)
		Equal(cents, 75)
		local s2, take = R.Press(s1, now + 1, AT_RACK)
		Equal(take.count, 2, "limite de la portée")
		local s3, give = R.Press(s2, now + 2, AT_GIVE)
		Equal(give.count, 2)
		Equal(give.cents, 70)
		Equal(give.ids[1], 1, "les plus anciens d'abord")
		Equal(give.ids[2], 2)
		Equal(phases(s3), "Leaving,Leaving,WaitSkis")
		local _, need = R.Press(s3, now + 3, AT_COUNTER)
		Equal(need.reason, "NeedSkis", "le 3e attend encore sa paire")
		local s4, take2 = R.Press(s3, now + 3, AT_RACK)
		Equal(take2.count, 1)
		local s5, give2 = R.Press(s4, now + 4, AT_GIVE)
		Equal(give2.count, 1)
		Equal(give2.ids[1], 3)
		Equal(s5.paidCents, 75 + 105)
		-- Portée 4 (achat futur) : les 3 d'un coup.
		local wide, wideNow = waiting(3, C.CarryPairsMax)
		wide = stampAll(wide, wideNow)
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
		local s1, give = R.Press(state, now + 6, AT_GIVE)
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
		local s1, first = stampAll(state, now)
		Equal(first, 50)
		-- Même instant, puis plus tard, sans paire : rien à payer (les tampons sont déjà pris).
		for _, wait in { 0, C.PressMinSeconds - 0.01, C.PressMinSeconds + 0.01 } do
			local s2, again = R.Press(s1, now + wait, AT_COUNTER)
			Equal(again.kind, "None")
			Equal(again.reason, "NeedSkis")
			Equal(again.cents, 0)
			Equal(s2.paidCents, 50)
			Equal(phases(s2), phases(s1))
		end
		local s3 = s1
		-- Skis : même instant, puis juste avant la fin du délai : refusés, rien ne bouge.
		local s4, take = R.Press(s3, now + 2, AT_RACK)
		Equal(take.count, 2)
		local same, double = R.Press(s4, now + 2, AT_GIVE)
		Equal(double.kind, "None")
		Equal(double.reason, "TooSoon")
		Equal(double.cents, 0)
		True(same == s4, "état inchangé")
		local _, almost = R.Press(s4, now + 2 + C.PressMinSeconds - 0.01, AT_GIVE)
		Equal(almost.reason, "TooSoon")
		-- Donner : une seule fois aussi.
		local s5, give = R.Press(s4, now + 4, AT_GIVE)
		Equal(give.cents, 70)
		local s6, giveAgain = R.Press(s5, now + 6, AT_GIVE)
		Equal(giveAgain.kind, "None")
		Equal(giveAgain.reason, "NoCustomer", "les clients partent déjà")
		Equal(s6.paidCents, 120)
	end)

	test("lot : 3 clients = 3 appuis, même total, départ ensemble, le 4e ne paie rien", function()
		local state, now = waiting(3)
		Equal(R.LotLeft(state), 0, "aucun lot avant le 1er coup")
		local expected = { "Stamped,WaitStamp,WaitStamp", "Stamped,Stamped,WaitStamp", "WaitSkis,WaitSkis,WaitSkis" }
		local total = 0
		for hit = 1, 3 do
			-- Clics rapides (0,05 s) : aucun n'est avalé.
			local after, outcome = R.Press(state, now + hit * 0.05, AT_COUNTER)
			Equal(outcome.kind, "Stamp")
			Equal(outcome.count, 1)
			Equal(outcome.cents, C.StampCents, "sa part, tout de suite")
			Equal(outcome.ids[1], hit, "le plus ancien d'abord")
			Equal(outcome.step, hit)
			Equal(outcome.left, 3 - hit)
			Equal(phases(after), expected[hit])
			Equal(R.Count(after).stamp, 3 - hit, "le nombre de l'invite descend à chaque coup")
			Equal(R.Count(after).stamped, if hit < 3 then hit else 0)
			Equal(R.Count(after).leaving, 0, "tamponné : pas encore parti")
			Equal(R.LotLeft(after), 3 - hit)
			if hit < 3 then
				Nil(outcome.released, "personne ne part avant le dernier coup")
				local _, noPair = R.Press(after, now + 5, AT_RACK)
				Equal(noPair.reason, "NotAsked", "pas de skis avant la fin du lot")
			else
				local released = outcome.released
				assert(released, "le dernier coup libère le lot")
				Equal(table.concat(released, ","), "1,2,3")
			end
			total += outcome.cents
			state = after
		end
		Equal(total, 3 * C.StampCents)
		Equal(state.paidCents, 75, "même total que l'ancien appui unique")
		Nil(state.lot)
		local after, fourth = R.Press(state, now + 0.2, AT_COUNTER)
		Equal(fourth.kind, "None")
		Equal(fourth.cents, 0)
		Equal(after.paidCents, 75, "le 4e appui ne paie rien")
	end)

	test("lot : un client arrivé en plein lot est du lot suivant", function()
		local state, now = waiting(2)
		state = R.Press(state, now, AT_COUNTER)
		state = R.Spawn(state, now, 1)
		-- Il arrive à la fenêtre ; le joueur a continué à temps (le lot n'est pas abandonné).
		local lot = state.lot
		assert(lot, "lot en cours")
		state.lot = { ids = lot.ids, hits = lot.hits, lastAt = now + C.WalkInSeconds }
		state = R.Tick(state, now + C.WalkInSeconds)
		Equal(phases(state), "Stamped,WaitStamp,WaitStamp")
		Equal(R.LotLeft(state), 1, "le nouveau ne rallonge pas le lot")
		local s2, last = R.Press(state, now + C.WalkInSeconds + 0.1, AT_COUNTER)
		Equal(last.ids[1], 2)
		Equal(last.left, 0)
		Equal(phases(s2), "WaitSkis,WaitSkis,WaitStamp", "le lot part sans attendre le nouveau")
		local s3, newLot = R.Press(s2, now + C.WalkInSeconds + 0.2, AT_COUNTER)
		Equal(newLot.ids[1], 3)
		Equal(newLot.step, 1, "lot suivant : le son repart de 1")
		Equal(phases(s3), "WaitSkis,WaitSkis,WaitSkis")
		Equal(s3.paidCents, 75)
	end)

	test("lot abandonné : les tamponnés sont libérés, les autres attendent, rien n'est repayé", function()
		local state, now = waiting(3)
		state = R.Press(state, now, AT_COUNTER)
		state = R.Press(state, now + 1, AT_COUNTER)
		local lastAt = now + 1
		local same, none = R.Tick(state, lastAt + C.StampLotIdleSeconds - 0.01)
		True(same == state, "encore un peu de temps depuis le DERNIER coup")
		Nil(none)
		local freed, events = R.Tick(state, lastAt + C.StampLotIdleSeconds)
		Equal(phases(freed), "WaitSkis,WaitSkis,WaitStamp")
		Equal(phases(state), "Stamped,Stamped,WaitStamp", "l'état d'entrée n'est jamais modifié")
		Nil(freed.lot)
		assert(events, "événements attendus")
		Equal(#events, 2)
		Equal(events[1].kind, "Release")
		Equal(events[1].id, 1)
		Equal(events[2].id, 2)
		Equal(freed.paidCents, 50, "déjà payés : rien de plus")
		local still, noMore = R.Tick(freed, now + 100000)
		True(still == freed, "le 3e attend sans limite")
		Nil(noMore)
		-- Le joueur revient : un nouveau lot, d'un seul client.
		local done, outcome = R.Press(freed, now + 50, AT_COUNTER)
		Equal(outcome.ids[1], 3)
		Equal(outcome.step, 1)
		Equal(done.paidCents, 75)
	end)

	test("lot : Léa tamponne le reste ; elle le finit, personne n'est payé deux fois", function()
		local state, now = waiting(3)
		local started = R.Press(state, now, AT_COUNTER)
		local early, _, _, nobody = R.LeaStamp(started, now + 1, 0)
		Equal(early, started)
		Equal(#nobody, 0)
		local done, ids, cents, released = R.LeaStamp(started, now + C.LeaStampSeconds, 0)
		Equal(table.concat(ids, ","), "2,3", "elle ne tamponne que ceux qui attendent")
		Equal(cents, 2 * C.StampCents)
		Equal(table.concat(released, ","), "1", "celui du joueur part aussi, sans être repayé")
		Equal(phases(done), "WaitSkis,WaitSkis,WaitSkis")
		Equal(done.paidCents, 75)
		Nil(done.lot)
	end)

	test("lot : le tac monte d'un coup à l'autre, plafonné, repart de 1", function()
		Equal(R.StampPitch(1), 1)
		Near(R.StampPitch(2), 1.08, 1e-9)
		Near(R.StampPitch(3), 1.16, 1e-9)
		for step = 1, C.QueueMax do
			True(R.StampPitch(step + 1) >= R.StampPitch(step))
		end
		Equal(R.StampPitch(1000), C.StampPitchMax)
		Equal(R.StampPitch(0), 1)
		Equal(R.StampPitch(nil), 1)
		Equal(R.StampPitch(0 / 0), 1)
	end)

	test("1000 appuis rapprochés sur 3 clients : 180 au plus, jamais plus de paires que la portée", function()
		local state, now = waiting(3)
		local total = 0
		for i = 1, 1000 do
			-- Skis : un appui sur trois passe l'anti-double-appui (0,11 s d'écart), la place change tous les TROIS appuis.
			local turn = (i // 3) % 3
			local where = if turn == 0 then AT_COUNTER elseif turn == 1 then AT_RACK else AT_GIVE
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
		local _, presses
		state, _, presses = stampAll(state, now + 1)
		Equal(presses, C.QueueMax, "file pleine : un appui par client")
		state = R.Press(state, now + 2, AT_RACK)
		state = R.Press(state, now + 3, AT_GIVE)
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
		local needSkis = R.Prompt(view(0, 1, 0), AT_GIVE)
		True(needSkis ~= nil and needSkis.action == "Give" and not needSkis.ready, "sans paire : grisée")
		local give = R.Prompt(view(1, 1, 1), AT_GIVE)
		True(give ~= nil and give.action == "Give" and give.ready, "devant les clients : donner")
		Nil(R.Prompt(view(2, 0, 1), AT_GIVE), "personne n'attend ses skis : aucune invite devant")
		local leftover = R.Prompt(view(1, 0, 1), AT_COUNTER)
		True(leftover ~= nil and leftover.action == "Stamp" and leftover.ready, "paire en main, personne à servir")
		-- Au comptoir : toujours le tampon, jamais la remise (même avec des paires en main).
		local atDesk = R.Prompt(view(1, 1, 1), AT_COUNTER)
		True(atDesk ~= nil and atDesk.action == "Stamp" and atDesk.ready, "au comptoir : tamponner")
		local deskIdle = R.Prompt(view(0, 1, 1), AT_COUNTER)
		True(deskIdle ~= nil and deskIdle.action == "Stamp" and not deskIdle.ready, "au comptoir, rien à tamponner")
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
		Near(p.stand.X, 20, 1e-3)
		Near(p.stand.Y, -38 - C.CustomerFrontMeters, 1e-3, "devant le guichet, côté clients")
		Equal(#p.slots, C.QueueMax)
		Equal(#p.arrivals, C.QueueMax)
		-- File : personne ne se chevauche (au moins 2 m entre deux places), 1er rang centré sur l'axe.
		for i = 1, #p.slots do
			for j = i + 1, #p.slots do
				True((p.slots[i] - p.slots[j]).Magnitude >= 2, `places {i} et {j} trop proches`)
			end
			True(p.slots[i].Y <= p.stand.Y + 1e-3, "toute la file du côté des clients")
			Near(p.arrivals[i].Y, p.slots[i].Y - C.ArrivalBackMeters, 1e-3)
		end
		Near((p.slots[1].X + p.slots[2].X) / 2, 20, 1e-3, "1er rang centré")
		True(p.leaveSide.X < 20, "ils contournent du côté opposé à la location")
		Near(p.leaveEnd.Y, -34 + C.LeavePastMeters, 1e-3, "vers la piste, au-delà du tapis")
		Near((p.rack - rental).Magnitude, C.RackFrontMeters, 1e-3)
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
		-- Lot 3, puis storyboard du 17/12 : le PC est dans sa planque, du côté OPPOSÉ à la location (à l'écart du chemin
		-- des clients servis), derrière le comptoir ; trois places distinctes (studs).
		True(p.pc.X < 20 and p.pc.Y > -34, "côté opposé à la location, en arrière du tapis")
		True((p.pc - mat).Magnitude * 2.5 > C.CounterReachStuds + C.PcReachStuds, "PC et tapis distincts")
		True((p.pc - p.rack).Magnitude * 2.5 > C.RackReachStuds + C.PcReachStuds, "PC et râtelier distincts")
		True(old.pc.X > 20, "ancien début : location à gauche, planque du PC à droite")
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
		Equal(R.PcOffer(true), "GreenB", "piste ouverte : le 1er achat payant du lot 5")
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
		Equal(owned.reason, "Funds", "la verte A n'est plus proposée ; l'achat suivant est payant")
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
		local s1, cents = stampAll(state, now, open)
		Equal(cents, 2 * C.StampCents)
		local s2 = R.Press(s1, now + 1, AT_RACK, open)
		local s3, give = R.Press(s2, now + 2, AT_GIVE, open)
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
		Equal(price, 2_200)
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

	test("un seul trait : 5 niveaux, prix de la Config, +10 par forfait, cadence inchangée", function()
		local prices = {}
		for level = 0, C.LeaLevels - 1 do
			table.insert(prices, R.LeaTrainPrice(level))
		end
		Equal(#prices, 5)
		Equal(prices[1], 920)
		Equal(prices[2], 1_500)
		Equal(prices[3], 1_900)
		Equal(prices[4], 2_100)
		Equal(prices[5], 2_400)
		Nil(R.LeaTrainPrice(C.LeaLevels), "dernier niveau : plus rien à vendre")
		Equal(R.LeaLevel(11), C.LeaLevels, "pastilles de l'ancienne équipe au-delà : bornées")
		Equal(R.LeaLevel(-3), 0)
		Equal(R.LeaLevel("x"), 0)
		Near(R.LeaStampSeconds(0), 2.5, 1e-9)
		Near(R.LeaStampSeconds(5), 2.5, 1e-9, "la vitesse ne change plus : le trait rend le forfait plus cher")
		for level = 0, C.LeaLevels do
			Equal(R.StampEach({}, level), C.StampCents + 10 * level, "+10 par forfait et par niveau")
		end
		local function input(lea: HandsOnRules.LeaState, level: number, balance: number): HandsOnRules.TeamInput
			return { lea = lea, level = level, balance = balance, atPc = true, lit = true }
		end
		local ok, _, price, after = R.CheckTrain(input("Hired", 0, 920))
		True(ok)
		Equal(price, 920)
		Equal(after, 1)
		local _, notHired = R.CheckTrain(input("Ready", 0, 99_999))
		Equal(notHired, "Locked", "pas embauchée : rien à améliorer")
		local _, cap = R.CheckTrain(input("Hired", 5, 99_999))
		Equal(cap, "Cap")
		local _, funds, shown = R.CheckTrain(input("Hired", 1, 1_499))
		Equal(funds, "Funds")
		Equal(shown, 1_500)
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
		local byHand = stampAll(state, now)
		local _, late = R.LeaStamp(byHand, now + 60, 0)
		Equal(#late, 0)
		-- Trait amélioré : même délai, forfait plus cher (+10 par niveau).
		local _, level3, cents3 = R.LeaStamp(state, now + C.LeaStampSeconds, 3)
		Equal(#level3, 2)
		Equal(cents3, 2 * (C.StampCents + 30))
		-- Arrivées : 3 à la fois avec Léa, cadence inchangée.
		Equal(R.GroupSize(0, true), C.LeaGroupSize)
		Equal(R.GroupSize(0, false), 1)
		Equal(C.LeaGroupSize, 3)
		local open = R.OpenArrivals(R.New(0), 0)
		local arrived, events = R.Tick(open, C.AfterSlopeArrivalSeconds, true, true)
		Equal(#arrived.customers, 3)
		True(events ~= nil and #events == 3)
	end)

	-- ===== Lot 5 : les prix du début =====

	test("lot 5 : prix de la Config, ordre de déblocage, un seul achat proposé à la fois", function()
		Equal(R.ShopPrice("GreenSlope"), 0)
		Equal(R.ShopPrice("GreenB"), 180)
		Equal(R.ShopPrice("Carry4"), 250)
		Equal(R.ShopPrice("NewSkis"), 290)
		Equal(R.ShopPrice("Rack2"), 360)
		Equal(R.ShopPrice("GreenC"), 1_200)
		Nil(R.ShopPrice("Autre"), "achat inconnu : pas de prix")
		Nil(R.ShopPrice(nil))
		Equal(C.LeaHireCents, 2_200)
		Equal(R.ShopKind("GreenB"), "Slope")
		Equal(R.ShopKind("GreenC"), "Slope")
		Equal(R.ShopKind("Carry4"), "Building")
		Equal(R.ShopKind("NewSkis"), "Building")
		Equal(R.ShopKind("Rack2"), "Building")
		Nil(R.ShopKind("Autre"))
		-- Chaque achat débloque le suivant.
		local bought: HandsOnRules.Bought = {}
		local seen: { string } = {}
		for _ = 1, 4 do
			local offer = R.ShopOffer(bought, 5) :: string
			table.insert(seen, offer)
			bought[offer] = true
		end
		Equal(table.concat(seen, ","), "GreenB,Carry4,NewSkis,Rack2")
		True(R.ChainDone(bought))
		Equal(R.ChainDone({ GreenB = true, Carry4 = true, NewSkis = true }), false)
		-- La verte C : seulement après le niveau 1 de Léa, et après toute la liste.
		Nil(R.ShopOffer(bought, 0), "liste finie, Léa au niveau 0 : rien sur la Carte")
		Nil(R.ShopOffer(bought, nil))
		Equal(R.ShopOffer(bought, 1), "GreenC")
		Equal(R.ShopOffer({ GreenB = true }, 5), "Carry4", "la liste d'abord, même avec Léa au maximum")
		bought.GreenC = true
		Nil(R.ShopOffer(bought, 5), "tout est acheté")
		-- Léa : achetable au 20e client servi, que la liste soit finie ou non (décision du créateur du 17/12).
		Equal(R.LeaState(20, false), "Ready", "20 clients : achetable, même liste pas finie")
		Equal(R.LeaState(19, false), "Locked", "19 clients")
		Equal(R.LeaState(0, true), "Hired", "déjà embauchée : elle le reste")
		-- Un seul « conseillé » : la Carte d'abord, sinon l'Équipe.
		Equal(R.Advised("GreenB", true), "Map")
		Equal(R.Advised(nil, true), "Team")
		Nil(R.Advised(nil, false))
	end)

	test("lot 5 : ce que paie un client (mêmes nombres que le simulateur)", function()
		Equal(R.StampEach({}, 0), 25)
		Equal(R.SkisEach({}), 35)
		local b: HandsOnRules.Bought = { GreenB = true }
		Equal(R.StampEach(b, 0), 38, "25 x 1,5 = 37,5 arrondi à 38")
		Equal(R.SkisEach(b), 53, "35 x 1,5 = 52,5 arrondi à 53")
		b.NewSkis = true
		Equal(R.StampEach(b, 0), 38, "les skis neufs ne changent pas le forfait")
		Equal(R.SkisEach(b), 74, "35 x 1,4 x 1,5 = 73,5 arrondi à 74")
		Equal(R.StampEach(b, 1), 53, "(25 + 10) x 1,5 = 52,5 arrondi à 53")
		b.GreenC = true
		Equal(R.StampEach(b, 1), 71, "35 x 1,5 x 1,35")
		Equal(R.SkisEach(b), 99)
		Equal(R.StampEach(b, 5), 152)
		Equal(R.StampEach({ Carry4 = true, Rack2 = true }, 0), 25, "portée et 2e râtelier : aucun effet sur le prix")
		Equal(R.StampEach({}, 99), 25 + 10 * C.LeaLevels, "niveau borné")
		Equal(R.StampEach({}, 0 / 0), 25)
	end)

	test("lot 5 : achat au PC par l'appui, refus sans fonds, jamais deux fois, effet sur le prix payé", function()
		local function context(balance: number, level: number?): HandsOnRules.Context
			return { slopeOpen = true, balance = balance, repaired = true, leaLevel = level }
		end
		local state, now = waiting(1)
		-- Pas assez d'argent : refus, rien n'est acheté.
		local poor, refused = R.Press(state, now, AT_PC, context(179))
		Equal(refused.kind, "None")
		Equal(refused.reason, "Funds")
		Nil(poor.bought.GreenB)
		-- Solde juste suffisant : l'appui propose l'achat (le serveur débite), prix de la Config.
		local _, buy = R.Press(state, now, AT_PC, context(180))
		Equal(buy.kind, "Buy")
		Equal(buy.item, "GreenB")
		Equal(buy.price, 180)
		Equal(buy.cents, 0, "un achat ne crédite rien")
		-- L'achat inscrit : état neuf, l'ancien n'est pas touché ; une 2e fois : le MÊME état.
		local owned = R.Buy(state, "GreenB")
		True(owned ~= state)
		Nil(state.bought.GreenB, "l'état d'entrée n'est jamais modifié")
		Equal(owned.bought.GreenB, true)
		Equal(R.Buy(owned, "GreenB"), owned, "jamais deux fois")
		Equal(R.Buy(owned, "Autre"), owned, "achat inconnu : rien")
		Equal(R.Buy(owned, "GreenSlope"), owned, "la verte A passe par la plaque, pas par ici")
		-- L'appui suivant propose l'achat SUIVANT, jamais le même.
		local _, nextBuy = R.Press(owned, now + 1, AT_PC, context(10_000))
		Equal(nextBuy.item, "Carry4")
		Equal(nextBuy.price, 250)
		-- Effet sur le prix payé par client : x1,5 au tampon et aux skis.
		local s1, stamp = R.Press(owned, now + 1, AT_COUNTER, context(0))
		Equal(stamp.cents, 38)
		local s2 = R.Press(s1, now + 2, AT_RACK, context(0))
		local _, give = R.Press(s2, now + 3, AT_GIVE, context(0))
		Equal(give.cents, 53)
		-- Porter 4 paires : la portée passe à 4, et un seul passage au râtelier suffit pour 4 clients.
		Equal(owned.carryMax, C.CarryPairs)
		local carry = R.Buy(owned, "Carry4")
		Equal(carry.carryMax, C.CarryPairsMax)
		Equal(C.CarryPairsMax, 4)
		local four, at = waiting(4)
		four = R.Buy(four, "Carry4")
		local stamped, fourCents = stampAll(four, at, context(0))
		Equal(fourCents, 4 * C.StampCents)
		local loaded, take = R.Press(stamped, at + 1, AT_RACK, context(0))
		Equal(take.count, 4)
		Equal(loaded.carrying, 4)
		-- Léa au niveau 2 : son tampon et celui du joueur rapportent le même forfait.
		local lea, _, cents = R.LeaStamp(R.Buy(state, "GreenB"), now + C.LeaStampSeconds, 2)
		Equal(cents, R.StampEach({ GreenB = true }, 2))
		Equal(lea.paidCents, cents)
		-- Sans piste ouverte, rien de tout cela : la verte A d'abord.
		local _, first = R.Press(owned, now + 5, AT_PC, { slopeOpen = false, balance = 10_000, repaired = true })
		Equal(first.item, "GreenSlope")
	end)

	test("lot 5 : le 2e râtelier compte comme un râtelier ; sa place est près du tapis", function()
		local mat, rack, pc, rack2 = Vector2.new(0, 0), Vector2.new(100, 0), Vector2.new(-30, 20), Vector2.new(-14, 5)
		local far = R.Where(Vector2.new(-14, 6), mat, rack, pc)
		Equal(far.atRack, false, "pas acheté : pas de râtelier ici")
		local near = R.Where(Vector2.new(-14, 6), mat, rack, pc, rack2)
		Equal(near.atRack, true)
		Equal(near.atCounter, false)
		local counter = R.Where(Vector2.new(-1, 0), mat, rack, pc, rack2)
		Equal(counter.atCounter, true, "au tapis : le guichet, une seule place à la fois")
		local places = R.Places(Vector2.new(20, -38), Vector2.new(20, -34), Vector2.new(36, -36))
		local gap = (places.rack2 - places.give).Magnitude
		True(gap > 2 and gap < 6, "à quelques pas des clients qui attendent leurs skis")
		True((places.rack2 - places.pc).Magnitude > 3, "pas sur le PC")
		True((places.rack2 - places.lea).Magnitude > 5, "pas sur Léa")
	end)

	-- ===== Passe de finition « servir un client » (2026-12-17) : règles de rendu =====

	test("vraie tâche : tampon derrière le comptoir, remise devant les clients, jamais l'un pour l'autre", function()
		-- Guichet (20 ; -38), tapis (20 ; -34) : l'employé est du côté +Y, les clients du côté -Y ; location à +X.
		local counter, mat, rental = Vector2.new(20, -38), Vector2.new(20, -34), Vector2.new(36, -36)
		local p = R.Places(counter, mat, rental)
		Near(p.axis.X, 0, 1e-9)
		Near(p.axis.Y, 1, 1e-9)
		True(p.stamp.Y > counter.Y and p.stamp.Y - counter.Y < 1, "tampon : contre le comptoir, côté employé")
		True(p.give.Y < counter.Y, "remise : devant le comptoir, côté clients")
		True(p.give.X > counter.X + C.CounterHalfWidthMeters, "remise : après le bout du comptoir, côté râtelier")
		local front = (counter.Y - p.give.Y) * 2.5
		True(front >= 3 and front <= 4, "1er rang à 3 ou 4 studs devant le comptoir")
		Equal(#p.giveSlots, C.QueueMax)
		for i = 1, #p.giveSlots do
			True(p.giveSlots[i].Y <= p.give.Y + 1e-3, "ils attendent devant le comptoir")
			True(p.giveSlots[i].X > counter.X + C.CounterHalfWidthMeters, "après le bout du comptoir")
			for j = i + 1, #p.giveSlots do
				-- 4 studs au moins : à 2,5 studs les bras des clients se touchaient (Play du studio du 17/12).
				True((p.giveSlots[i] - p.giveSlots[j]).Magnitude * 2.5 >= 4 - 1e-3, `attente {i} et {j} trop proches`)
			end
			for _, slot in p.slots do
				True((p.giveSlots[i] - slot).Magnitude * 2.5 >= 2.5, "hors de la file du tampon")
			end
			True((p.giveSlots[i] - p.rack).Magnitude >= 2, "pas sur le râtelier")
			True((p.giveSlots[i] - p.rack2).Magnitude >= 2, "pas sur le 2e râtelier")
			-- Place réservée du joueur : aucun client dessus, ni en attente ni en y allant ni en partant.
			True((p.giveSlots[i] - p.giveStand).Magnitude * 2.5 >= 2.5, "pas sur la place du joueur")
			-- Départ : un demi-rang en arrière, le long du rang vers la location, puis derrière la ligne du comptoir.
			local out = p.giveSlots[i] - p.axis * C.GiveOutMeters
			local lane = Vector2.new(p.leaveGive.X, out.Y)
			True(lane.X > p.giveSlots[C.GiveColumns].X + 1, "il sort au-delà du bout du rang")
			local paths =
				{ { p.slots[i], p.giveSlots[i] }, { p.giveSlots[i], out }, { out, lane }, { lane, p.leaveGive } }
			for _, path in paths do
				local a, b = path[1], path[2]
				local along = math.clamp((p.giveStand - a):Dot(b - a) / (b - a):Dot(b - a), 0, 1)
				local gap = (a + (b - a) * along - p.giveStand).Magnitude * 2.5
				True(gap >= 2.5, `client {i} : son chemin passe à {gap} studs de la place du joueur`)
			end
		end
		for i = 1, C.GiveColumns do
			Near(p.giveSlots[i].Y, p.give.Y, 1e-3, "1er rang : une ligne le long du comptoir")
		end
		True(p.giveStand.Y > p.give.Y and p.giveStand.Y < counter.Y + 0.5, "le joueur est entre eux et le comptoir")
		True((p.giveStand - p.give).Magnitude * 2.5 < C.GiveReachStuds, "sa place est à portée de la remise")
		True((p.giveStand - p.rack2).Magnitude > 2 and (p.giveStand - p.rack).Magnitude > 2, "pas sur un râtelier")
		True((p.slots[1] - counter).Magnitude < 2.5, "1er rang de la file : au comptoir")
		-- En studs (2,5 par mètre), avec la ligne du comptoir.
		local function studs(v: Vector2): Vector2
			return v * 2.5
		end
		local line = { origin = studs(counter), axis = p.axis }
		local function where(feet: Vector2): HandsOnRules.Where
			return R.Where(feet, studs(p.stamp), studs(p.rack), studs(p.pc), nil, studs(p.give), line)
		end
		local atStamp = where(studs(p.stamp))
		True(atStamp.atCounter and not atStamp.atGive, "au comptoir : tampon")
		local atGive = where(studs(p.give))
		True(atGive.atGive == true and not atGive.atCounter, "devant les clients : remise")
		-- Même tout près du point de tampon, de l'autre côté du plateau : pas de tampon.
		local acrossTray = where(studs(p.stamp) - p.axis * 4)
		Equal(acrossTray.atCounter, false, "devant le comptoir : pas de tampon")
		-- Derrière le comptoir (sur toute sa largeur, à toute profondeur) : jamais à portée de la remise.
		for _, x in { -C.CounterHalfWidthMeters, 0, C.CounterHalfWidthMeters } do
			for _, back in { 0.01, 0.4, 1, 3 } do
				local behind = where(studs(counter + Vector2.new(x, back)))
				Equal(behind.atGive, false, "derrière le comptoir : pas de remise")
			end
		end
		local atStand = where(studs(p.giveStand))
		True(atStand.atGive == true and not atStand.atCounter, "à sa place de remise : remise")
		-- Les règles d'appui : tampon au comptoir seulement, remise devant seulement.
		local state, now = waiting(1)
		local _, wrong = R.Press(state, now, AT_GIVE)
		Equal(wrong.kind, "None", "tamponner devant les clients : rien")
		Equal(wrong.reason, "NoCustomer")
		local s1 = R.Press(state, now, AT_COUNTER)
		local s2 = R.Press(s1, now + 1, AT_RACK)
		Equal(s2.carrying, 1)
		local s3, overDesk = R.Press(s2, now + 2, AT_COUNTER)
		Equal(overDesk.kind, "None", "skis en main au comptoir : aucune remise")
		Equal(overDesk.reason, "NeedSkis")
		Equal(s3.carrying, 1, "la paire reste en main")
		local s4, give = R.Press(s3, now + 3, AT_GIVE)
		Equal(give.kind, "Give")
		Equal(give.cents, C.SkisCents)
		Equal(s4.carrying, 0)
		local _, empty = R.Press(s1, now + 1, AT_GIVE)
		Equal(empty.reason, "NeedSkis", "devant le client sans paire")
	end)

	test("finition : un pop par client payé, en rafale décalée, de plus en plus aigu", function()
		local one = R.PopPlan(1)
		Equal(#one, 1)
		Equal(one[1].delay, 0)
		Equal(one[1].pitch, 1)
		local three = R.PopPlan(3)
		Equal(#three, 3)
		Near(three[2].delay, C.PopGapSeconds, 1e-9)
		Near(three[3].delay, 2 * C.PopGapSeconds, 1e-9)
		True(three[3].pitch > three[2].pitch and three[2].pitch > 1, "la hauteur monte")
		Equal(#R.PopPlan(50), C.PopMax, "plafonné")
		Equal(#R.PopPlan(0), 1, "toujours au moins un pop")
		Equal(#R.PopPlan(0 / 0), 1)
		Equal(#R.PopPlan("3"), 1)
		True(C.PopGapSeconds >= 0.15 and C.PopGapSeconds <= 0.25, "rafale : chaque pop a le temps d'être entendu")
	end)

	test("paiements enchaînés : le bop monte, puis repart ; variantes jamais répétées (2026-12-18)", function()
		local c = C.PayCombo
		Equal(R.PayCombo(4, c.gap), 0, "trop tard : on repart de zéro")
		Equal(R.PayCombo(0, math.huge), 0, "premier paiement")
		local combo, before = 0, 0
		for _ = 1, 20 do
			combo = R.PayCombo(combo, 0.4)
			local pitch, soft = R.PayComboSound(combo)
			True(pitch >= before and pitch <= 2, "la hauteur monte, jamais au-delà d'une octave")
			True(soft > 0.4 and soft < 1, "caisse en retrait, encore audible")
			before = pitch
		end
		Equal(combo, c.max, "plafonné")
		local first, full = R.PayComboSound(0)
		Equal(first, 1)
		Equal(full, 1)
		for last = 0, c.variants do
			for _, roll in { 0, 0.3, 0.6, 0.999, 1 } do
				local pick = R.PayVariant(last, roll)
				True(pick >= 1 and pick <= c.variants and pick % 1 == 0, "variante valide")
				True(pick ~= last, "jamais deux fois de suite")
			end
		end
	end)

	test("finition : ka-ching seulement à partir du prix de Léa", function()
		Equal(C.KachingMinCents, C.LeaHireCents)
		Equal(R.Kaching(C.LeaHireCents), true, "l'embauche de Léa")
		Equal(R.Kaching(C.LeaHireCents - 1), false)
		Equal(R.Kaching(C.GreenBCents), false, "petit achat de la Carte")
		Equal(R.Kaching(C.LeaTrainPrices[5]), true)
		Equal(R.Kaching(C.LeaTrainPrices[1]), false)
		Equal(R.Kaching(nil), false)
		Equal(R.Kaching(0 / 0), false)
	end)

	test("finition : carte de Léa visible dès le début, n / 20, puis achetable, puis son trait", function()
		local start = R.LeaCard(0, "Locked", false)
		Equal(start.served, 0)
		Equal(start.goal, C.LeaUnlockServed)
		Equal(start.counter, true)
		Equal(start.button, "Locked")
		Equal(start.fresh, false)
		local mid = R.LeaCard(12.7, "Locked", false)
		Equal(mid.served, 12)
		Equal(mid.button, "Locked")
		Equal(R.LeaCard(25, "Ready", true).served, 20, "jamais plus que le but")
		local ready = R.LeaCard(20, "Ready", true)
		Equal(ready.button, "Hire")
		Equal(ready.fresh, true, "« Nouveau ! »")
		local hired = R.LeaCard(20, "Hired", true)
		Equal(hired.button, "Train")
		Equal(hired.counter, false)
		Equal(hired.fresh, false)
		Equal(R.LeaCard(20, "Hired", false).button, "Top")
		Equal(R.LeaCard(nil, nil, false).served, 0)
		Equal(R.LeaCard(-3, "Locked", false).served, 0)
	end)

	test("finition : ardoise n / 20, brille à 20, retirée après l'embauche", function()
		local slate = R.Slate(7, "Locked")
		Equal(slate.shown, true)
		Equal(slate.served, 7)
		Equal(slate.goal, 20)
		Equal(slate.glow, false)
		Equal(R.Slate(20, "Ready").glow, true)
		Equal(R.Slate(31, "Ready").served, 20)
		Equal(R.Slate(20, "Hired").shown, false)
	end)

	test("finition : €/s caché jusqu'à la 1re encaisse de Léa ; boucle éteinte : toujours là", function()
		Equal(R.IncomeShown(nil, nil, nil), true, "interrupteur éteint : HUD inchangé")
		Equal(R.IncomeShown(false, false, 0), true)
		Equal(R.IncomeShown(true, nil, 500), false)
		Equal(R.IncomeShown(true, false, 500), false, "embauchée, pas encore d'encaissement : caché")
		Equal(R.IncomeShown(true, true, 0), false, "jamais de « 0 €/s »")
		Equal(R.IncomeShown(true, true, nil), false)
		Equal(R.IncomeShown(true, true, 0 / 0), false)
		Equal(R.IncomeShown(true, true, 1), true, "1er encaissement de Léa, valeur au-dessus de zéro")
	end)

	test("finition : impatience après 8 s d'attente, port des skis", function()
		Equal(R.Impatient("WaitStamp", C.ImpatientSeconds + 0.1), true)
		Equal(R.Impatient("WaitSkis", C.ImpatientSeconds + 0.1), true)
		Equal(R.Impatient("WaitStamp", C.ImpatientSeconds), false)
		Equal(R.Impatient("Arriving", 60), false)
		Equal(R.Impatient("Leaving", 60), false)
		Equal(R.Impatient("WaitStamp", 0 / 0), false)
		Equal(C.ImpatientSeconds, 8)
		Equal(R.CarryLook(0), "None")
		Equal(R.CarryLook(1), "Pair")
		Equal(R.CarryLook(2), "Bundle")
		Equal(R.CarryLook(4), "Bundle")
		Equal(R.CarryLook(nil), "None")
	end)

	test("finition : gestes joués par le code, au repos au début et à la fin, jamais de NaN", function()
		local P = HandsOnPoses
		local function still(pose: HandsOnPoses.Pose): boolean
			for _, value in pose :: any do
				if value ~= 0 then
					return false
				end
			end
			return true
		end
		True(still(P.Stamp(0)) and still(P.Stamp(P.StampSeconds)) and still(P.Stamp(0 / 0)), "tampon : repos")
		True(still(P.Give(0)) and still(P.Give(P.GiveSeconds + 1)), "remise : repos")
		True(still(P.Happy(-1)) and still(P.Happy(P.HappySeconds)), "joie : repos")
		True(still(P.Point(P.PointSeconds, 1)), "il montre : repos")
		-- Tampon MAIN DROITE (version de l'Art) : plus haute avant la frappe qu'à la frappe ; la gauche tient le forfait.
		local before, hit = P.Stamp(P.StampSeconds * 0.3), P.Stamp(P.StampImpact)
		True(before.rShoulder > hit.rShoulder and hit.rShoulder > 0, "le tampon descend, main droite")
		True(hit.lShoulder > 0.5, "forfait tenu de la main gauche")
		-- Main guidée vers le forfait posé : levée, contact pile à la frappe et tenu, bras rendu au début et à la fin.
		local hLift, wLift = P.StampHand(P.StampSeconds * 0.28)
		True(hLift > 0.9 and wLift > 0.9, "tampon levé, main guidée")
		local hHit, wHit = P.StampHand(P.StampImpact)
		Near(hHit, 0, 1e-6, "il touche le forfait à la frappe")
		Near(wHit, 1, 1e-6)
		Near((P.StampHand(P.StampSeconds * 0.5)), 0, 1e-6, "tenu une fraction de seconde")
		local hEnd, wEnd = P.StampHand(P.StampSeconds)
		Equal(wEnd, 0, "bras rendu")
		Equal(hEnd, 1)
		Equal(select(2, P.StampHand(0 / 0)), 0)
		-- Écrasement : 1 avant la frappe, nettement moins juste après, puis retour à 1.
		Equal(P.Squash(P.StampSeconds * 0.2), 1)
		True(P.Squash(P.StampSeconds * 0.47) < 0.7, "écrasé")
		Near(P.Squash(P.StampSeconds * 0.9), 1, 1e-6)
		Equal(P.Squash(nil), 1)
		-- Port (rendu revu après le Play du studio du 17/12) : bras le long du corps, jamais plié (les paires sont
		-- soudées debout à la main) ; un peu plus écarté pour le fagot.
		Equal(P.Carry("Pair").rElbow, 0, "bras le long du corps")
		Equal(P.Carry("Pair").rShoulder, 0)
		True(P.Carry("Pair").rOut > 0, "à peine écarté")
		True(P.Carry("Bundle").rOut > P.Carry("Pair").rOut, "bras écarté pour le fagot")
		True(still(P.Carry("None")))
		-- Joie : pouce haut et saut ; mouvements réduits : aucun saut, geste deux fois plus petit.
		local joy = P.Happy(P.HappySeconds * 0.22)
		True(joy.rShoulder > 2 and joy.hop > 0, "pouce levé, petit saut")
		local calm = P.Happy(P.HappySeconds * 0.22, true)
		Equal(calm.hop, 0)
		Near(calm.rShoulder, joy.rShoulder * P.ReducedScale, 1e-9)
		-- Il montre le râtelier : le buste tourne vers lui, borné à 60°.
		local point = P.Point(P.PointSeconds * 0.5, 3)
		Near(point.waist, math.rad(60), 1e-6)
		True(P.Point(P.PointSeconds * 0.5, -0.4).waist < 0)
		-- Pied qui tape : boucle, deux coups ; jamais négatif.
		Near(P.TapFoot(0.2).foot, P.TapFoot(0.2 + P.TapSeconds).foot, 1e-9)
		True(P.TapFoot(P.TapSeconds * 0.14).foot > 0.2, "pointe levée")
		Equal(P.TapFoot(P.TapSeconds * 0.4).foot, 0)
		-- Miroir : le bras gauche s'écarte dans l'autre sens.
		local t = P.Transforms(P.Carry("Bundle"))
		True(t.RightShoulder ~= CFrame.identity and t.LeftShoulder == CFrame.identity)
		Equal(P.StampSeconds, C.StampSeconds)
	end)

	test("HandsOnCameraRules : un seul propriétaire de caméra, vue du comptoir, instants, sortie", function()
		local K = HandsOnCameraRules
		-- Mode : vue du comptoir par défaut ; les essais seulement s'ils sont demandés.
		Equal(K.Mode(nil), "View")
		Equal(K.Mode("n'importe quoi"), "View")
		Equal(K.Mode(12), "View")
		Equal(K.Mode("Fov"), "Free")
		Equal(K.Mode("Off"), "Off")
		Equal(K.Mode("Plongee"), "Plongee")
		Equal(K.Mode("C"), "C")
		Equal(K.Mode("A"), "A")
		-- Prendre : caméra libre, celle du joueur, aucune cinématique.
		Equal(K.CanTake(nil, true, false), true)
		Equal(K.CanTake("Pc", true, false), false, "le PC la tient : pas de vue du tampon")
		Equal(K.CanTake("Stamp", true, false), false, "le tampon la tient : le PC attend")
		Equal(K.CanTake(nil, false, false), false, "caméra déjà scriptée par un autre")
		Equal(K.CanTake(nil, true, true), false, "cinématique")
		Equal(K.CanTake(nil, nil, nil), false)
		-- Rendre : seulement celui qui la tient ; le type n'est remis que si personne ne l'a reprise.
		local let, restore = K.CanRelease("Stamp", "Stamp", true, false)
		Equal(let, true)
		Equal(restore, true)
		let, restore = K.CanRelease("Pc", "Stamp", true, false)
		Equal(let, false, "on ne rend pas la caméra d'un autre")
		Equal(restore, false)
		let, restore = K.CanRelease(nil, "Stamp", true, false)
		Equal(let, false)
		let, restore = K.CanRelease("Stamp", "Stamp", true, true)
		Equal(let, true)
		Equal(restore, false, "une cinématique l'a reprise : elle la rendra")
		let, restore = K.CanRelease("Stamp", "Stamp", false, false)
		Equal(restore, false, "déjà rendue au joueur")

		-- Vue : d'après le comptoir seulement. Plateau à 2,85 studs, client vers +Z.
		local tray = Vector3.new(10, 2.85, 5)
		local eye, target = K.View(tray, Vector3.new(0, 0, 1), 0)
		assert(eye and target, "vue attendue")
		local v = C.StampView
		Near(eye.Y, v.EyeHeightStuds, 1e-6, "hauteur d'yeux au-dessus du sol")
		Near(eye.X, 10 - v.SideStuds, 1e-6)
		Near(eye.Z, tray.Z - v.BackStuds, 1e-6, "derrière l'ancre du plateau, côté employé")
		local look = (target - eye).Unit
		Near(math.deg(math.asin(-look.Y)), v.PitchDegrees, 1e-4, "plongée demandée")
		Near(look.X, 0, 1e-6, "droit vers le client")
		True(look.Z > 0)
		True(v.PitchDegrees >= 15 and v.PitchDegrees <= 35, "plongée légère")
		-- Le forfait (sur le plateau) est dans le champ vertical (FOV 70 : 35° de part et d'autre du regard).
		local toPass = (tray + Vector3.new(0, 0, C.StampProps.PassFrontStuds) - eye).Unit
		local below = math.deg(math.acos(math.clamp(toPass:Dot(look), -1, 1)))
		True(below < v.Fov / 2 - 2, `forfait à {below}° du regard : dans le cadre`)
		-- La tête du client (à 4 studs devant le plateau, 5 studs de haut) aussi.
		local toHead = (Vector3.new(10, 5, tray.Z + 5) - eye).Unit
		True(math.deg(math.acos(math.clamp(toHead:Dot(look), -1, 1))) < v.Fov / 2 - 2, "client dans le cadre")
		-- Indépendant de l'inclinaison donnée ; invalide : rien.
		local eye2 = K.View(tray, Vector3.new(0, 5, 1), 0)
		assert(eye2, "vue attendue")
		Near((eye2 - eye).Magnitude, 0, 1e-6, "seule la direction à plat compte")
		Nil(K.View(tray, Vector3.new(0, 1, 0), 0))
		Nil(K.View(tray, Vector3.new(0, 0, 1), 0 / 0))
		-- Réglages d'essai (MET_Debug HandsOnView) : la Config par défaut, un nombre fini la remplace, bornes.
		local tuned = K.View(
			tray,
			Vector3.new(0, 0, 1),
			0,
			{ EyeHeightStuds = 6, BackStuds = 0, SideStuds = 2, PitchDegrees = 0 }
		)
		assert(tuned, "vue attendue")
		Near(tuned.Y, 6, 1e-6)
		Near(tuned.Z, tray.Z, 1e-6)
		Near(math.abs(tuned.X - 10), 2, 1e-6)
		for _, key in K.TuneKeys do
			True(K.Default(key) ~= nil, `réglage {key} absent de la Config`)
			Equal(K.Value(key, nil), K.Default(key))
			Equal(K.Value(key, 0 / 0), K.Default(key))
			Equal(K.Value(key, "x"), K.Default(key))
		end
		Equal(K.Value("BackStuds", 2.5), 2.5)
		Equal(K.Value("Fov", 500), 110)
		Equal(K.Value("PassWidthStuds", 0), 0.2, "jamais de taille nulle")
		True(C.StampProps.PassWidthStuds <= 2, "forfait lisible, sans remplir le plateau (réglé à l'œil : 1,8)")
		-- Valeurs réglées à l'œil par le studio (17/12) : toute retouche se voit ici.
		Equal(v.EyeHeightStuds, 5.2)
		Equal(v.BackStuds, 2.2)
		Equal(v.Fov, 56)
		Equal(C.StampProps.PassFrontStuds, 0.8)
		Equal(C.StampProps.ToolOutStuds, 1.15)
		-- Jamais le plateau lui-même dans les pièces cachées (il est dans la pièce « BlockLight » du guichet).
		for _, ending in v.HideParts do
			True(ending ~= "Counter_L1_BlockLight" and ending ~= "BlockLight", "le plateau reste visible")
		end
		Equal(K.Value("EyeHeightStuds", 1e9), 20)
		Nil(K.Default("MaxSeconds"), "seuls les réglages de cadre se règlent")
		Equal(K.Value("Inconnu", 3), 0)
		Equal(K.TuneAttribute("Fov"), "HandsOnTune_Fov")
		Equal(K.Value("FaceTurns", 5), 1, "quarts de tour : entier, de 0 à 3")
		Equal(K.Value("FaceTurns", -1), 3)
		Equal(K.Value("MarkScale", 9), 3)
		-- Le forfait est frappé SUR le plateau (profond de 1,5 stud, ancre à TrayInsetStuds du bord côté employé) ; il
		-- arrive de la main du client, au plus 0,6 stud au-delà du bord ; tampon levé de 0,75 au plus.
		local edge = 1.5 - C.TrayInsetStuds
		True(C.StampProps.PassFrontStuds > -C.TrayInsetStuds and C.StampProps.PassFrontStuds < edge)
		True(C.StampProps.LiftStuds <= 0.75)
		True(C.StampProps.PassFrontStuds + C.StampProps.PassSlideStuds <= edge + 0.6 + 1e-6, "arrive du client")

		-- Instants : jamais de vue pendant le déplacement du joueur ; attente bornée.
		local plan = K.Plan(100, 100.25, true)
		-- Mort à CHAQUE phase (Play du studio, 17/12 : caméra restée figée après une mort pendant le fondu d'entrée) :
		-- la tâche s'arrête toujours ; le noir est levé dès le fondu ; caméra et cabane rendues dès que la vue est posée.
		local fadeIn, fadeOut = C.StampView.InSeconds / 2, C.StampView.OutSeconds / 2
		local at = {
			Wait = plan.viewAt - 0.05,
			FadeIn = plan.viewAt + fadeIn / 2,
			View = (plan.viewAt + fadeIn + plan.backAt) / 2,
			FadeOut = plan.backAt + fadeOut / 2,
			Done = plan.backAt + fadeOut + 0.01,
		}
		for phase, when in at do
			Equal(K.Phase(when, plan, fadeIn, fadeOut), phase, `phase à {when}`)
			local undo = K.Abort(K.Phase(when, plan, fadeIn, fadeOut))
			Equal(undo.cancel, phase ~= "Done", `{phase} : la tâche s'arrête`)
			Equal(undo.unfade, phase ~= "Wait" and phase ~= "Done", `{phase} : noir levé`)
			Equal(undo.restore, phase == "View" or phase == "FadeOut", `{phase} : caméra et cabane rendues`)
			if phase == "View" or phase == "FadeOut" then
				True(K.ShouldEnd(when, plan, false, true), `{phase} : mort, la vue finit dans l'image`)
			end
		end
		Equal(K.Phase(100.5, K.Plan(100, 100.25, false), fadeIn, fadeOut), "Done", "sans vue : rien à défaire")
		Equal(K.Phase(0 / 0, plan, fadeIn, fadeOut), "Done")
		-- Filet de sécurité après réapparition : scriptée, immobile, sans propriétaire ni cinématique.
		True(K.Rescue(true, nil, false, K.RescueStillSeconds))
		Equal(K.Rescue(true, "Pc", false, 5), false, "l'écran du PC la tient")
		Equal(K.Rescue(true, nil, true, 5), false, "une cinématique la tient")
		Equal(K.Rescue(false, nil, false, 5), false, "déjà au joueur")
		Equal(K.Rescue(true, nil, false, 0.2), false, "elle bouge encore : quelqu'un s'en sert")
		Equal(K.Rescue(true, nil, false, 0 / 0), false)
		Near(plan.viewAt, 100.25, 1e-9, "la vue part quand le joueur est en place")
		Near(plan.sceneAt, plan.viewAt + v.InSeconds, 1e-9)
		True(v.InSeconds <= 0.2 + 1e-9 and v.OutSeconds <= 0.3)
		True(plan.impactAt > plan.sceneAt and plan.impactAt < plan.backAt)
		Near(plan.backAt - plan.sceneAt, C.StampSceneSeconds, 1e-9)
		Near(plan.endAt, plan.backAt + v.OutSeconds, 1e-9)
		True(plan.endAt < plan.limitAt, "le délai de sécurité est après la fin normale")
		Near(K.Plan(100, 250, true).viewAt, 100 + v.SettleMaxSeconds, 1e-9, "attente bornée")
		Near(K.Plan(100, 3, true).viewAt, 100, 1e-9, "déjà en place")
		Near(K.Plan(100, nil, true).viewAt, 100, 1e-9)
		Near(K.Plan(100, 0 / 0, true).viewAt, 100, 1e-9)
		True(K.Plan(100, 250, true).endAt < K.Plan(100, 250, true).limitAt, "même au pire")
		local free = K.Plan(100, 100.25, false)
		Equal(free.view, false)
		Near(free.sceneAt, 100.25, 1e-9, "sans vue : la scène part dès que le joueur est en place")
		Near(free.endAt, free.backAt, 1e-9)

		-- Lot (18/12) : la vue reste ouverte jusqu'au dernier coup ; chaque appui ajoute UNE frappe, sans bouger les autres.
		Equal(plan.open, false, "un client seul : rien à attendre")
		local lot = K.Plan(100, 100.25, true, 2)
		Equal(lot.open, true)
		Nil(lot.leaveAt, "les forfaits restent sur le comptoir")
		Near(lot.impactAt, plan.impactAt, 1e-9, "même 1re frappe que seul")
		True(lot.backAt > 100 + C.StampLotIdleSeconds, "la vue attend au moins autant que le serveur")
		-- Deux clics pendant l'entrée de la vue : deux frappes de plus, espacées, aucune perdue.
		local two = K.Hit(lot, 100.1, 1, 1)
		local three = K.Hit(two, 100.15, 1, 0)
		Equal(#lot.hits, 1, "le plan d'entrée n'est jamais modifié")
		Equal(#two.hits, 2)
		Equal(#three.hits, 3)
		Near(three.hits[1], lot.hits[1], 1e-9)
		Near(three.hits[2] - three.hits[1], C.StampHitGapSeconds, 1e-9)
		Near(three.hits[3] - three.hits[2], C.StampHitGapSeconds, 1e-9)
		Equal(two.open, true)
		Equal(three.open, false, "dernier coup : la vue va se fermer")
		Equal(three.viewAt, lot.viewAt, "aucun aller-retour de la vue")
		local leaveAt = three.leaveAt
		assert(leaveAt, "départ attendu")
		True(leaveAt > three.impactAt and three.backAt > leaveAt)
		Near(three.backAt - three.impactAt, plan.backAt - plan.impactAt, 1e-9, "même fin qu'un client seul")
		True(three.endAt < three.limitAt)
		-- Clic tranquille : la frappe suit l'appui de près.
		Near(K.Hit(lot, 102, 1, 1).impactAt, 102 + C.StampHitLeadSeconds, 1e-9)
		-- Deux appuis dans la même image.
		Equal(#K.Hit(lot, 102, 2, 0).hits, 3)
		-- Lot fini sans nouveau coup (abandonné, Léa) : la vue se ferme, sans attendre.
		local closed = K.Close(two, 104)
		Equal(closed.open, false)
		Near(closed.leaveAt :: number, 104, 1e-9)
		True(closed.backAt < 105)
		Equal(K.Close(closed, 105), closed, "déjà fini : rien")
		-- Six clics lents : le délai de sécurité suit, la vue n'est jamais coupée en plein lot.
		local long = K.Plan(100, 100, true, 5)
		for hit = 2, 6 do
			local when = 100 + (hit - 1) * 2
			Equal(K.ShouldEnd(when, long, true, true), false)
			True(when < long.backAt)
			long = K.Hit(long, when, 1, 6 - hit)
		end
		-- Un lot en suit un autre dans la vue déjà posée : aucune entrée.
		Near(K.Plan(100, 100.5, true, 0, true).sceneAt, 100, 1e-9)
		-- Le joueur s'éloigne en plein lot : la vue est rendue ; au dernier coup, elle finit d'elle-même.
		Equal(K.LeftCounter(lot, v.LeaveStuds + 0.1), true)
		Equal(K.LeftCounter(lot, v.LeaveStuds - 0.1), false)
		Equal(K.LeftCounter(lot, nil), false)
		Equal(K.LeftCounter(plan, 50), false)

		-- Sortie immédiate : mort, boucle éteinte, délai de sécurité.
		Equal(K.ShouldEnd(100.5, plan, true, true), false)
		Equal(K.ShouldEnd(100.5, plan, false, true), true, "mort ou sans personnage")
		Equal(K.ShouldEnd(100.5, plan, nil, true), true)
		Equal(K.ShouldEnd(100.5, plan, true, nil), true, "boucle éteinte")
		Equal(K.ShouldEnd(plan.limitAt, plan, true, true), true, "délai de sécurité")
		Equal(K.ShouldEnd(0 / 0, plan, true, true), true)
	end)

	test("HandsOnPoses.StampScene : le forfait glisse, le tampon posé frappe, tout revient", function()
		local P = HandsOnPoses
		local total, impact = P.StampSceneSeconds, P.StampSceneImpact
		Equal(total, C.StampSceneSeconds)
		local before = P.StampScene(0)
		Equal(before.slide, 0)
		Equal(before.hit, false)
		Equal(before.ink, 0)
		-- Avant la frappe : forfait arrivé, tampon levé au-dessus de lui.
		local raised = P.StampScene(impact - total * 0.08)
		Near(raised.slide, 1, 1e-6, "forfait au milieu du plateau")
		True(raised.lift > 0.8 and raised.reach > 0.95, "tampon levé au-dessus du forfait")
		Equal(raised.hit, false)
		Equal(raised.ink, 0, "pas d'encre avant la frappe")
		-- À la frappe : tampon posé, écrasé, choc ; l'encre arrive juste après.
		local hit = P.StampScene(impact + 1e-4)
		Equal(hit.hit, true)
		True(hit.lift < 0.01, "tampon sur le forfait")
		True(hit.squash < 0.75, "écrasé")
		True(hit.shake > 0.95, "choc")
		True(P.StampScene(impact + total * 0.12).ink > 0.99, "trace d'encre nette")
		Equal(P.StampScene(impact + total * 0.12).leave, 0, "le forfait ne part pas avant l'encre")
		-- Fin : tampon revenu sur son encreur, forfait reparti.
		local late = P.StampScene(total - 1e-4)
		True(late.reach < 0.01 and late.lift < 0.01, "tampon reposé")
		True(late.leave > 0.99, "forfait reparti")
		Near(late.squash, 1, 1e-6)
		Near(late.shake, 0, 1e-6)
		local after = P.StampScene(total + 1)
		Equal(after.leave, 1)
		Equal(after.reach, 0)
		-- Jamais hors bornes, quelle que soit l'entrée.
		for i = 0, 60 do
			local s = P.StampScene(total * i / 60)
			True(s.slide >= 0 and s.slide <= 1 and s.reach >= 0 and s.reach <= 1 + 1e-9)
			True(s.lift >= 0 and s.lift <= 1 + 1e-9 and s.squash > 0.6 and s.squash <= 1)
			True(s.ink >= 0 and s.ink <= 1 and s.shake >= 0 and s.shake <= 1 and s.leave >= 0 and s.leave <= 1)
		end
		Equal(P.StampScene(nil).slide, 0)
		Equal(P.StampScene(0 / 0).hit, false)
		Equal(P.StampScene(-3).slide, 0)
	end)

	test("HandsOnPoses.StampLot : un forfait par coup, la pile reste, puis tout part ensemble", function()
		local P = HandsOnPoses
		local total, impact = P.StampSceneSeconds, P.StampSceneImpact
		-- Un seul client : exactement la scène d'avant.
		for i = 0, 60 do
			local t = total * (i + 0.5) / 61 -- jamais à l'instant exact de la frappe
			local one = P.StampLot(50 + t, 50, { 50 + impact }, 50 + impact + P.StampLeaveDelay)
			local old = P.StampScene(t)
			Near(one.reach, old.reach, 1e-6)
			Near(one.lift, old.lift, 1e-6)
			Near(one.squash, old.squash, 1e-6)
			Near(one.shake, old.shake, 1e-6)
			Near(one.leave, old.leave, 1e-6)
			Near(one.passes[1].slide, old.slide, 1e-6)
			Near(one.passes[1].ink, old.ink, 1e-3)
		end
		-- Trois coups rapides.
		local gap = C.StampHitGapSeconds
		local hits = { 50 + impact, 50 + impact + gap, 50 + impact + 2 * gap }
		local leaveAt = hits[3] + P.StampLeaveDelay
		for index, at in hits do
			local scene = P.StampLot(at + 1e-4, 50, hits, leaveAt)
			Equal(scene.struck, index, "chaque coup est montré")
			Equal(scene.aim, index, "sur SON forfait")
			True(scene.lift < 0.01 and scene.reach > 0.99, "tampon posé dessus")
			Near(scene.passes[index].slide, 1, 1e-6, "forfait en place avant sa frappe")
			Equal(scene.leave, 0, "personne ne part avant la fin")
			if index < 3 then
				Equal(scene.passes[index + 1].ink, 0, "le suivant n'est pas encore tamponné")
			end
		end
		True(P.StampLot(hits[1] + gap / 2, 50, hits, leaveAt).lift > 0.3, "le tampon se relève entre deux coups")
		-- Lot pas fini : la pile reste aussi longtemps qu'il faut.
		local held = P.StampLot(60, 50, { hits[1], hits[2] }, nil)
		Equal(held.leave, 0)
		Near(held.passes[2].ink, 1, 1e-6)
		Near(held.reach, 0, 1e-6, "tampon reposé en attendant")
		-- Fin : tous repartent.
		Near(P.StampLot(leaveAt + P.StampLeaveSeconds, 50, hits, leaveAt).leave, 1, 1e-6)
		for i = 0, 200 do
			local s = P.StampLot(50 + i * 0.01, 50, hits, leaveAt)
			True(s.reach >= 0 and s.reach <= 1 + 1e-9 and s.lift >= 0 and s.lift <= 1 + 1e-9)
			True(s.squash > 0.6 and s.squash <= 1 + 1e-9 and s.leave >= 0 and s.leave <= 1)
			True(s.aim >= 1 and s.aim <= 3)
		end
	end)

	test("HandsOnRules.LeaIncome : le « €/s » compte ce que Léa encaisse seule", function()
		local window, floor = C.LeaIncomeWindowSeconds, C.LeaIncomeMinSeconds
		Equal(R.LeaIncome({}, nil, 100), 0, "aucune encaisse : rien")
		Equal(R.LeaIncome({}, 100, 100), 0)
		-- 1re encaisse : valeur au-dessus de zéro tout de suite, sans chiffre énorme (durée plancher).
		local first = R.LeaIncome({ { at = 100, cents = 50 } }, 100, 100)
		True(first > 0, "la ligne apparaît avec une valeur")
		Equal(first, math.floor(50 / floor * 60))
		-- Régime : 50 centimes toutes les 20 s = 150 centimes par minute.
		local samples = {}
		for i = 0, 8 do
			table.insert(samples, { at = 100 + 20 * i, cents = 50 })
		end
		local steady = R.LeaIncome(samples, 100, 100 + 20 * 8)
		True(math.abs(steady - 150) <= 2, `régime : {steady} centimes par minute pour 150 attendus`)
		-- 2e encaisse, 20 s après la 1re : le vrai rythme, pas le double ; et rien ne bouge entre deux encaisses.
		local two = { { at = 100, cents = 50 }, { at = 120, cents = 50 } }
		True(math.abs(R.LeaIncome(two, 100, 120) - 150) <= 2, "2e encaisse : 150, pas 300")
		Equal(R.LeaIncome(two, 100, 139.9), R.LeaIncome(two, 100, 120), "stable entre deux encaisses")
		Equal(steady, math.floor(steady), "centimes entiers")
		-- Les encaisses plus vieilles que la fenêtre ne comptent plus ; Léa arrêtée : retour à zéro.
		Equal(R.LeaIncome(samples, 100, 100 + 20 * 8 + window + 1), 0)
		-- Entrées invalides : jamais d'erreur, jamais de NaN.
		Equal(R.LeaIncome({ { at = 100, cents = 0 / 0 }, { at = 100, cents = -5 } }, 100, 110), 0)
		Equal(R.LeaIncome(samples, 100, 0 / 0), 0)
		Equal(R.LeaIncome({ { at = 500, cents = 50 } }, 100, 110), 0, "encaisse du futur ignorée")
		-- La ligne du HUD : visible seulement avec cette valeur au-dessus de zéro.
		Equal(R.IncomeShown(true, true, first), true)
		Equal(R.IncomeShown(true, true, R.LeaIncome({}, 100, 100)), false)
	end)
end
