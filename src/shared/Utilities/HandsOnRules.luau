--!strict
-- HandsOnRules : règles pures de la « nouvelle boucle du début », lot 1 (un client seul : il arrive au guichet, coup de tampon, il demande ses skis, le joueur prend une paire au râtelier et la lui donne, il part vers la piste). Aucune Instance, aucun service : appliquées par le SERVEUR (Services/HandsOnService). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - Un seul client à la fois. Phases : "Empty" (personne) -> "Arriving" (il marche vers le guichet) -> "WaitStamp" (il
--   attend SANS LIMITE le coup de tampon) -> "WaitSkis" (il attend SANS LIMITE sa paire) -> "Leaving" (il part) -> "Empty".
-- - Cadence : une arrivée toutes les ArrivalSeconds, comptée d'arrivée en arrivée ; si le client précédent est encore
--   là, le suivant arrive dès que la place est libre (jamais deux clients).
-- - Un appui = une seule chose, décidée par la phase et par la place du joueur (le client n'envoie ni montant ni
--   action) : au guichet, "Stamp" (paie StampCents) puis, paire portée, "Give" (paie SkisCents) ; au râtelier, "Take"
--   (une paire, seulement quand le client l'a demandée et que les mains sont libres).
-- - Anti-répétition : deux appuis sont séparés d'au moins PressMinSeconds ; et chaque client ne paie qu'UNE fois le
--   tampon et UNE fois les skis (la phase avance avant le paiement : un appui en double trouve la phase suivante).
-- - Tout est état de SESSION (rien de sauvegardé dans ce lot).
-- Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnRules.New(now): State
--   HandsOnRules.Tick(state, now): (State, Event?)        -- "Arrive" | "Ready" | "Gone" quand la phase change
--   HandsOnRules.Press(state, now, where): (State, Outcome)
--   HandsOnRules.Where(feet?, counterMat, rack): Where     -- places du joueur (studs, plan local de la vallée)
--   HandsOnRules.Places(counter, mat, rental): Places      -- points du client et du râtelier (mètres)
--   HandsOnRules.Prompt(phase, carrying, where): PromptOffer?  -- invite à montrer (client, affichage seulement)

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

local HandsOnRules = {}

export type Phase = "Empty" | "Arriving" | "WaitStamp" | "WaitSkis" | "Leaving"
export type Event = "Arrive" | "Ready" | "Gone"

export type State = {
	phase: Phase,
	phaseAt: number, -- heure d'entrée dans la phase
	nextArrivalAt: number, -- heure la plus tôt du prochain client (lue en phase "Empty")
	customer: number, -- numéro du client en cours (0 avant le premier)
	carrying: boolean, -- le joueur porte une paire de skis
	lastPressAt: number?, -- dernier appui pris en compte (anti-répétition)
	paidCents: number, -- total payé dans la session (diagnostic)
}

export type Where = { atCounter: boolean, atRack: boolean }

export type OutcomeKind = "Stamp" | "Take" | "Give" | "None"
-- Refus (kind "None") : "TooSoon" (appui en double), "TooFar", "NoCustomer" (personne ou en marche), "NeedSkis"
-- (au guichet sans paire), "NotAsked" (au râtelier sans demande), "Carrying" (déjà une paire).
export type Outcome = { kind: OutcomeKind, cents: number, customer: number, reason: string? }

export type Places = {
	stand: Vector2, -- où le client attend, devant le guichet
	arrive: Vector2, -- où il apparaît
	leaveSide: Vector2, -- 1er point du départ (il contourne le guichet)
	leaveEnd: Vector2, -- 2e point du départ (vers la piste), où il disparaît
	rack: Vector2, -- râtelier, devant la location
}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function valid(v: Vector2?): boolean
	return v ~= nil and finite(v.X) and finite(v.Y)
end

function HandsOnRules.New(now: number): State
	return {
		phase = "Empty",
		phaseAt = now,
		nextArrivalAt = now + HandsOnStart.FirstArrivalSeconds,
		customer = 0,
		carrying = false,
		lastPressAt = nil,
		paidCents = 0,
	}
end

-- Fait avancer les phases qui dépendent du temps. Renvoie le MÊME état (et nil) si rien ne change ; au plus un
-- changement par appel (la boucle du serveur rappelle au pas suivant).
function HandsOnRules.Tick(state: State, now: number): (State, Event?)
	if not finite(now) then
		return state, nil
	end
	if state.phase == "Empty" then
		if now < state.nextArrivalAt then
			return state, nil
		end
		local after = table.clone(state)
		after.phase = "Arriving"
		after.phaseAt = now
		after.customer = state.customer + 1
		-- Cadence d'arrivée en arrivée : le suivant est dû ArrivalSeconds après CETTE arrivée.
		after.nextArrivalAt = now + HandsOnStart.ArrivalSeconds
		return after, "Arrive"
	elseif state.phase == "Arriving" then
		if now - state.phaseAt < HandsOnStart.WalkInSeconds then
			return state, nil
		end
		local after = table.clone(state)
		after.phase = "WaitStamp"
		after.phaseAt = now
		return after, "Ready"
	elseif state.phase == "Leaving" then
		if now - state.phaseAt < HandsOnStart.WalkOutSeconds then
			return state, nil
		end
		local after = table.clone(state)
		after.phase = "Empty"
		after.phaseAt = now
		-- Place libre : le suivant arrive à son heure, ou tout de suite s'il est déjà en retard.
		after.nextArrivalAt = math.max(now, state.nextArrivalAt)
		return after, "Gone"
	end
	return state, nil -- WaitStamp, WaitSkis : le client attend sans limite
end

local function none(state: State, reason: string): (State, Outcome)
	return state, { kind = "None", cents = 0, customer = state.customer, reason = reason }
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
	local after = table.clone(state)
	after.lastPressAt = now
	if where.atRack and not where.atCounter then
		if state.carrying then
			return none(after, "Carrying")
		end
		if state.phase ~= "WaitSkis" then
			return none(after, "NotAsked")
		end
		after.carrying = true
		return after, { kind = "Take", cents = 0, customer = state.customer }
	end
	-- Au guichet.
	if state.phase == "WaitStamp" then
		after.phase = "WaitSkis"
		after.phaseAt = now
		after.paidCents = state.paidCents + HandsOnStart.StampCents
		return after, { kind = "Stamp", cents = HandsOnStart.StampCents, customer = state.customer }
	elseif state.phase == "WaitSkis" then
		if not state.carrying then
			return none(after, "NeedSkis")
		end
		after.phase = "Leaving"
		after.phaseAt = now
		after.carrying = false
		after.paidCents = state.paidCents + HandsOnStart.SkisCents
		return after, { kind = "Give", cents = HandsOnStart.SkisCents, customer = state.customer }
	end
	return none(after, "NoCustomer")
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

-- Points du lot 1, en mètres du repère de la vallée, à partir des places DU MOMENT (ancien ou nouveau début) :
-- `counter` = centre du guichet, `mat` = tapis de service (côté joueur), `rental` = centre de la location.
function HandsOnRules.Places(counter: Vector2, mat: Vector2, rental: Vector2): Places
	local toPlayer = mat - counter
	local axis = if toPlayer.Magnitude > 0.01 then toPlayer.Unit else Vector2.new(0, 1) -- guichet -> joueur
	local side = Vector2.new(-axis.Y, axis.X)
	local stand = counter - axis * HandsOnStart.CustomerFrontMeters
	-- Il contourne le guichet du côté OPPOSÉ à la location (il ne coupe pas le chemin du joueur vers le râtelier).
	if (rental - counter):Dot(side) > 0 then
		side = -side
	end
	local leaveSide = stand + side * HandsOnStart.LeaveSideMeters
	local leaveEnd = mat + side * HandsOnStart.LeaveSideMeters + axis * HandsOnStart.LeavePastMeters
	local toCounter = counter - rental
	local rackDir = if toCounter.Magnitude > 0.01 then toCounter.Unit else -axis
	return {
		stand = stand,
		arrive = stand - axis * HandsOnStart.ArrivalBackMeters,
		leaveSide = leaveSide,
		leaveEnd = leaveEnd,
		rack = rental + rackDir * HandsOnStart.RackFrontMeters,
	}
end

export type PromptOffer = { action: "Stamp" | "Take" | "Give", ready: boolean }

-- Invite à montrer au joueur (affichage seulement : le serveur refait le même choix à l'appui, HandsOnRules.Press).
-- `ready` faux : l'invite est grisée (personne au comptoir, ou pas encore de paire à donner). nil : aucune invite.
function HandsOnRules.Prompt(phase: unknown, carrying: boolean, where: Where): PromptOffer?
	if where.atRack and not where.atCounter then
		if phase == "WaitSkis" and not carrying then
			return { action = "Take", ready = true }
		end
		return nil
	end
	if not where.atCounter then
		return nil
	end
	if phase == "WaitSkis" then
		return { action = "Give", ready = carrying }
	end
	return { action = "Stamp", ready = phase == "WaitStamp" }
end

return table.freeze(HandsOnRules)
