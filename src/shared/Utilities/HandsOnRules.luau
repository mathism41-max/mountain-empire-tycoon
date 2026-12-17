--!strict
-- HandsOnRules : règles pures de la « nouvelle boucle du début », lots 1 et 2 (des clients arrivent au guichet et font la file ; UN appui tamponne tous ceux qui attendent ; ils demandent leurs skis ; le joueur prend des paires au râtelier, dans la limite de sa portée, et UN appui en donne une à chacun ; ils partent vers la piste). Aucune Instance, aucun service : appliquées par le SERVEUR (Services/HandsOnService). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - File : QueueMax clients au plus, chacun sa place (`slot`, 1..QueueMax), gardée de l'arrivée au départ. Phases d'un
--   client : "Arriving" (il marche vers sa place) -> "WaitStamp" (il attend SANS LIMITE le coup de tampon) ->
--   "WaitSkis" (il attend SANS LIMITE sa paire) -> "Leaving" (il part) -> retiré de la file.
-- - Cadence : une arrivée toutes les ArrivalSeconds, comptée d'arrivée en arrivée ; 1 client à la fois, puis
--   GroupSize à la fois à partir de GroupAfterSeconds de boucle. File pleine : l'arrivée attend qu'une place se libère.
-- - Traitement groupé (lot 2). Un appui = UNE seule chose, décidée par la file et par la place du joueur (le client
--   n'envoie ni montant ni action) :
--     au guichet, "Give" d'abord s'il porte des paires et que des clients attendent leurs skis (une paire à chacun,
--     les plus anciens d'abord, dans la limite des paires portées ; SkisCents chacun) ; sinon "Stamp" : TOUS les
--     clients qui attendent le tampon (StampCents chacun) ;
--     au râtelier, "Take" : autant de paires que de clients qui attendent leurs skis, moins celles déjà portées, dans
--     la limite de la portée (`carryMax`, CarryPairs au départ ; un achat l'augmentera plus tard).
-- - Anti-répétition : deux appuis sont séparés d'au moins PressMinSeconds ; et chaque client ne paie qu'UNE fois le
--   tampon et UNE fois les skis (sa phase avance avant le paiement : un appui en double trouve la phase suivante).
-- - Tout est état de SESSION (rien de sauvegardé).
-- Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnRules.New(now, carryMax?): State
--   HandsOnRules.Tick(state, now): (State, { Event }?)      -- nil et le MÊME état si rien ne change
--   HandsOnRules.Spawn(state, now, count): (State, { Event }?) -- arrivée forcée (preuve MET_Debug), places libres seulement
--   HandsOnRules.Press(state, now, where): (State, Outcome)
--   HandsOnRules.Count(state): Counts
--   HandsOnRules.GroupSize(elapsed): number
--   HandsOnRules.Where(feet?, counterMat, rack): Where       -- places du joueur (studs, plan local de la vallée)
--   HandsOnRules.Places(counter, mat, rental): Places        -- points des clients et du râtelier (mètres)
--   HandsOnRules.Prompt(view, where): PromptOffer?           -- invite à montrer (client, affichage seulement)

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

local HandsOnRules = {}

export type Phase = "Arriving" | "WaitStamp" | "WaitSkis" | "Leaving"
export type EventKind = "Arrive" | "Ready" | "Gone"
export type Event = { kind: EventKind, id: number, slot: number }

export type Customer = {
	id: number,
	slot: number, -- place dans la file, 1..QueueMax
	phase: Phase,
	phaseAt: number, -- heure d'entrée dans la phase
}

export type State = {
	startedAt: number, -- début de la boucle (pour l'arrivée par groupes)
	customers: { Customer }, -- du plus ancien au plus récent
	nextArrivalAt: number, -- heure la plus tôt de la prochaine arrivée
	lastId: number, -- numéro du dernier client arrivé (0 avant le premier)
	carrying: number, -- paires de skis portées par le joueur
	carryMax: number, -- portée (paires)
	lastPressAt: number?, -- dernier appui pris en compte (anti-répétition)
	paidCents: number, -- total payé dans la session (diagnostic)
}

export type Counts = { arriving: number, stamp: number, skis: number, leaving: number }

export type Where = { atCounter: boolean, atRack: boolean }

export type OutcomeKind = "Stamp" | "Take" | "Give" | "None"
-- `count` : clients tamponnés, paires prises ou paires données par CET appui ; `ids` : clients concernés.
-- Refus (kind "None") : "TooSoon" (appui en double), "TooFar", "NoCustomer" (personne ou en marche), "NeedSkis"
-- (au guichet sans paire), "NotAsked" (au râtelier sans demande), "Carrying" (déjà assez de paires, ou portée pleine).
export type Outcome = { kind: OutcomeKind, cents: number, count: number, ids: { number }, reason: string? }

export type Places = {
	stand: Vector2, -- milieu du 1er rang, devant le guichet
	slots: { Vector2 }, -- place d'attente de chaque rang de la file (QueueMax places)
	arrivals: { Vector2 }, -- où apparaît le client de chaque place
	leaveSide: Vector2, -- 1er point du départ (ils contournent le guichet)
	leaveEnd: Vector2, -- 2e point du départ (vers la piste), où ils disparaissent
	rack: Vector2, -- râtelier, devant la location
}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function valid(v: Vector2?): boolean
	return v ~= nil and finite(v.X) and finite(v.Y)
end

-- Copie modifiable : l'état d'entrée n'est jamais touché (les clients changés sont clonés un par un).
local function copy(state: State): State
	local after = table.clone(state)
	after.customers = table.clone(state.customers)
	return after
end

function HandsOnRules.New(now: number, carryMax: number?): State
	local max = if carryMax ~= nil and finite(carryMax) then math.floor(carryMax) else HandsOnStart.CarryPairs
	return {
		startedAt = now,
		customers = {},
		nextArrivalAt = now + HandsOnStart.FirstArrivalSeconds,
		lastId = 0,
		carrying = 0,
		carryMax = math.max(1, max),
		lastPressAt = nil,
		paidCents = 0,
	}
end

-- Clients par arrivée : 1, puis GroupSize à partir de GroupAfterSeconds de boucle.
function HandsOnRules.GroupSize(elapsed: number): number
	return if finite(elapsed) and elapsed >= HandsOnStart.GroupAfterSeconds then HandsOnStart.GroupSize else 1
end

function HandsOnRules.Count(state: State): Counts
	local counts: Counts = { arriving = 0, stamp = 0, skis = 0, leaving = 0 }
	for _, customer in state.customers do
		if customer.phase == "Arriving" then
			counts.arriving += 1
		elseif customer.phase == "WaitStamp" then
			counts.stamp += 1
		elseif customer.phase == "WaitSkis" then
			counts.skis += 1
		else
			counts.leaving += 1
		end
	end
	return counts
end

-- Plus petite place libre, nil si la file est pleine.
local function freeSlot(customers: { Customer }): number?
	local taken: { [number]: boolean } = {}
	for _, customer in customers do
		taken[customer.slot] = true
	end
	for slot = 1, HandsOnStart.QueueMax do
		if not taken[slot] then
			return slot
		end
	end
	return nil
end

-- Ajoute jusqu'à `count` clients dans `after` (déjà copié), dans les places libres.
local function add(after: State, now: number, count: number, events: { Event })
	for _ = 1, count do
		local slot = freeSlot(after.customers)
		if slot == nil then
			break
		end
		after.lastId += 1
		local customer: Customer = { id = after.lastId, slot = slot, phase = "Arriving", phaseAt = now }
		table.insert(after.customers, customer)
		local event: Event = { kind = "Arrive", id = customer.id, slot = slot }
		table.insert(events, event)
	end
end

-- Fait avancer ce qui dépend du temps (marches, arrivées). Renvoie le MÊME état (et nil) si rien ne change.
function HandsOnRules.Tick(state: State, now: number): (State, { Event }?)
	if not finite(now) then
		return state, nil
	end
	local after: State? = nil
	local events: { Event } = {}
	local function edit(): State
		local current = after or copy(state)
		after = current
		return current
	end
	-- Marches finies (parcours à l'envers : un client parti est retiré de la liste).
	for i = #state.customers, 1, -1 do
		local customer = state.customers[i]
		if customer.phase == "Arriving" and now - customer.phaseAt >= HandsOnStart.WalkInSeconds then
			local ready = table.clone(customer)
			ready.phase = "WaitStamp"
			ready.phaseAt = now
			edit().customers[i] = ready
			local event: Event = { kind = "Ready", id = customer.id, slot = customer.slot }
			table.insert(events, 1, event)
		elseif customer.phase == "Leaving" and now - customer.phaseAt >= HandsOnStart.WalkOutSeconds then
			table.remove(edit().customers, i)
			local event: Event = { kind = "Gone", id = customer.id, slot = customer.slot }
			table.insert(events, 1, event)
		end
	end
	-- Arrivée due : seulement s'il reste une place (sinon elle attend, et part dès qu'une place se libère).
	if now >= state.nextArrivalAt and freeSlot((after or state).customers) ~= nil then
		local current = edit()
		add(current, now, HandsOnRules.GroupSize(now - state.startedAt), events)
		-- Cadence d'arrivée en arrivée : la suivante est due ArrivalSeconds après CELLE-CI.
		current.nextArrivalAt = now + HandsOnStart.ArrivalSeconds
	end
	if after == nil then
		return state, nil
	end
	return after, events
end

-- Arrivée forcée de `count` clients (preuve MET_Debug) : mêmes places, mêmes phases ; ne change pas la cadence.
function HandsOnRules.Spawn(state: State, now: number, count: number): (State, { Event }?)
	if not finite(now) or not finite(count) or count < 1 or freeSlot(state.customers) == nil then
		return state, nil
	end
	local after = copy(state)
	local events: { Event } = {}
	add(after, now, math.floor(count), events)
	return after, events
end

local function none(state: State, reason: string): (State, Outcome)
	return state, { kind = "None", cents = 0, count = 0, ids = {}, reason = reason }
end

-- Un appui du joueur. `where` vient du SERVEUR (HandsOnRules.Where sur la position qu'il voit).
function HandsOnRules.Press(state: State, now: number, where: Where): (State, Outcome)
	if not finite(now) then
		return none(state, "TooSoon")
	end
	local last = state.lastPressAt
	if last ~= nil and now - last < HandsOnStart.PressMinSeconds then
		return none(state, "TooSoon")
	end
	if not where.atCounter and not where.atRack then
		return none(state, "TooFar")
	end
	local after = copy(state)
	after.lastPressAt = now
	local counts = HandsOnRules.Count(state)
	if where.atRack and not where.atCounter then
		if counts.skis == 0 then
			return none(after, "NotAsked")
		end
		local take = math.min(counts.skis - state.carrying, state.carryMax - state.carrying)
		if take <= 0 then
			return none(after, "Carrying")
		end
		after.carrying = state.carrying + take
		return after, { kind = "Take", cents = 0, count = take, ids = {} }
	end
	-- Au guichet : donner d'abord (les plus anciens d'abord), sinon tamponner tout le monde.
	local giving = state.carrying > 0 and counts.skis > 0
	local wanted: Phase = if giving then "WaitSkis" else "WaitStamp"
	local limit = if giving then state.carrying else math.huge
	local ids: { number } = {}
	for i, customer in state.customers do
		if #ids >= limit then
			break
		end
		if customer.phase == wanted then
			local served = table.clone(customer)
			served.phase = if giving then "Leaving" else "WaitSkis"
			served.phaseAt = now
			after.customers[i] = served
			table.insert(ids, customer.id)
		end
	end
	if #ids == 0 then
		return none(after, if counts.skis > 0 then "NeedSkis" else "NoCustomer")
	end
	local cents = #ids * (if giving then HandsOnStart.SkisCents else HandsOnStart.StampCents)
	if giving then
		after.carrying = state.carrying - #ids
	end
	after.paidCents = state.paidCents + cents
	return after, { kind = if giving then "Give" else "Stamp", cents = cents, count = #ids, ids = ids }
end

-- Places du joueur : `feet` = personnage dans le plan local (studs), nil = position inconnue ou pas fiable.
function HandsOnRules.Where(feet: Vector2?, counterMat: Vector2, rack: Vector2): Where
	if feet == nil or not valid(feet) then
		return { atCounter = false, atRack = false }
	end
	local atCounter = valid(counterMat) and (feet - counterMat).Magnitude <= HandsOnStart.CounterReachStuds
	local atRack = valid(rack) and (feet - rack).Magnitude <= HandsOnStart.RackReachStuds
	if atCounter and atRack then
		-- Les deux à portée (places très proches) : la plus proche gagne, une seule action par appui.
		if (feet - counterMat).Magnitude <= (feet - rack).Magnitude then
			atRack = false
		else
			atCounter = false
		end
	end
	return { atCounter = atCounter, atRack = atRack }
end

-- Points de la boucle, en mètres du repère de la vallée, à partir des places DU MOMENT (ancien ou nouveau début) :
-- `counter` = centre du guichet, `mat` = tapis de service (côté joueur), `rental` = centre de la location.
-- File : rangs de QueueColumns places côte à côte, centrés sur l'axe du guichet, de plus en plus loin du comptoir.
function HandsOnRules.Places(counter: Vector2, mat: Vector2, rental: Vector2): Places
	local toPlayer = mat - counter
	local axis = if toPlayer.Magnitude > 0.01 then toPlayer.Unit else Vector2.new(0, 1) -- guichet -> joueur
	local side = Vector2.new(-axis.Y, axis.X)
	local stand = counter - axis * HandsOnStart.CustomerFrontMeters
	-- Ils contournent le guichet du côté OPPOSÉ à la location (ils ne coupent pas le chemin du joueur vers le râtelier).
	if (rental - counter):Dot(side) > 0 then
		side = -side
	end
	local columns = HandsOnStart.QueueColumns
	local slots: { Vector2 } = {}
	local arrivals: { Vector2 } = {}
	for slot = 1, HandsOnStart.QueueMax do
		local column = (slot - 1) % columns
		local row = (slot - 1) // columns
		local across = (column - (columns - 1) / 2) * HandsOnStart.QueueSideMeters
		local place = stand + side * across - axis * (row * HandsOnStart.QueueBackMeters)
		slots[slot] = place
		arrivals[slot] = place - axis * HandsOnStart.ArrivalBackMeters
	end
	local leaveSide = stand + side * HandsOnStart.LeaveSideMeters
	local leaveEnd = mat + side * HandsOnStart.LeaveSideMeters + axis * HandsOnStart.LeavePastMeters
	local toCounter = counter - rental
	local rackDir = if toCounter.Magnitude > 0.01 then toCounter.Unit else -axis
	return {
		stand = stand,
		slots = slots,
		arrivals = arrivals,
		leaveSide = leaveSide,
		leaveEnd = leaveEnd,
		rack = rental + rackDir * HandsOnStart.RackFrontMeters,
	}
end

-- Ce que le client connaît de la file (attributs posés par le serveur).
export type PromptView = { stamp: number, skis: number, carry: number, carryMax: number }
export type PromptOffer = { action: "Stamp" | "Take" | "Give", ready: boolean }

-- Invite à montrer au joueur (affichage seulement : le serveur refait le même choix à l'appui, HandsOnRules.Press).
-- `ready` faux : l'invite est grisée (personne au comptoir, ou pas encore de paire à donner). nil : aucune invite.
function HandsOnRules.Prompt(view: PromptView, where: Where): PromptOffer?
	if where.atRack and not where.atCounter then
		if view.skis > view.carry and view.carry < view.carryMax then
			return { action = "Take", ready = true }
		end
		return nil
	end
	if not where.atCounter then
		return nil
	end
	if view.carry > 0 and view.skis > 0 then
		return { action = "Give", ready = true }
	elseif view.stamp > 0 then
		return { action = "Stamp", ready = true }
	elseif view.skis > 0 then
		return { action = "Give", ready = false }
	end
	return { action = "Stamp", ready = false }
end

return table.freeze(HandsOnRules)
