--!strict
-- HandsOnRules : règles pures de la « nouvelle boucle du début », lots 1 et 2 (des clients arrivent au guichet et font la file ; UN appui tamponne UN forfait, et quand tout le lot est tamponné ils demandent leurs skis ; le joueur prend des paires au râtelier, dans la limite de sa portée, et UN appui en donne une à chacun ; ils partent vers la piste). Aucune Instance, aucun service : appliquées par le SERVEUR (Services/HandsOnService). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - File : QueueMax clients au plus, chacun sa place (`slot`, 1..QueueMax), gardée de l'arrivée au départ. Phases d'un
--   client : "Arriving" (il marche vers sa place) -> "WaitStamp" (il attend SANS LIMITE le coup de tampon) ->
--   "Stamped" (tamponné et payé, il attend la fin de son lot ; voir plus bas) -> "WaitSkis" (il attend SANS LIMITE sa paire) -> "Leaving" (il part) -> retiré de la file.
-- - Cadence : une arrivée toutes les ArrivalSeconds, comptée d'arrivée en arrivée ; 1 client à la fois, puis
--   GroupSize à la fois à partir de GroupAfterSeconds de boucle. File pleine : l'arrivée attend qu'une place se libère.
-- - Traitement groupé (lot 2). Un appui = UNE seule chose, décidée par la file et par la place du joueur (le client
--   n'envoie ni montant ni action) :
--     au comptoir (point « tampon », derrière le plateau), "Stamp" : UN client, le plus ancien qui attend son tampon
--     (StampEach, crédité à CET appui ; décision du créateur du 18/12, remplace « un appui tamponne tout le monde ») ;
--     devant les clients qui attendent leurs skis (point « remise », devant le comptoir ; demande du créateur du
--     17/12 : face à face, jamais par-dessus le guichet), "Give" : une paire à chacun, les plus anciens d'abord, dans
--     la limite des paires portées (SkisCents chacun) ;
--     au râtelier, "Take" : autant de paires que de clients qui attendent leurs skis, moins celles déjà portées, dans
--     la limite de la portée (`carryMax`, CarryPairs au départ ; un achat l'augmentera plus tard).
-- - Lot de tampons (18/12) : les clients qui attendaient au 1er coup. Le plus ancien d'abord ; déjà tamponnés, ils
--   restent au guichet ("Stamped") et passent TOUS ENSEMBLE à "WaitSkis" au dernier coup. Un client arrivé entre-temps
--   est du lot suivant. Lot abandonné (aucun coup pendant StampLotIdleSeconds : joueur parti, mort, arrêté) : Tick
--   libère ceux qui sont tamponnés (événement "Release"), les autres attendent toujours leur tampon. Léa qui tamponne
--   les derniers du lot le finit aussi (LeaStamp). Total payé : le même qu'avant, client par client.
-- - Lot 3, ordre du créateur (17/12) : 1. le joueur RÉPARE le téléski (boulon) ; 2. l'ordinateur (PC) s'allume ;
--   3. il y pose la 1re piste verte, offerte ; 4. seulement alors les clients arrivent. Les trois étapes se DÉDUISENT
--   de l'état existant, lu par le serveur (`Context.repaired`, `Context.slopeOpen`) : rien n'est stocké ici, et un
--   profil qui revient reprend à la bonne étape (Stage).
--   Un appui au PC = "Buy" : son SEUL achat, la piste verte (SlopePriceCents, 0 = offerte), refusé s'il est éteint
--   ("PcOff"), si la piste est déjà ouverte ("Owned") ou sans assez d'argent ("Funds" : CanBuy, gardé pour les
--   achats payants à venir). Les règles ne débitent rien : le serveur passe par le chemin de la plaque (PadService),
--   qui inscrit l'achat avant l'argent. Aucune arrivée tant que la piste n'est pas ouverte (Tick, `arrivalsOpen`).
-- - Anti-répétition : deux appuis (skis, PC) sont séparés d'au moins PressMinSeconds. Le tampon n'a pas ce délai (des
--   clics rapides sont autant de forfaits) : son débit est limité par le seau de la Remote CounterServe
--   (Types/Network) et par le nombre de clients. Chaque client ne paie qu'UNE fois le
--   tampon et UNE fois les skis (sa phase avance avant le paiement : un appui en double trouve la phase suivante).
-- - Tout est état de SESSION (rien de sauvegardé).
-- Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnRules.New(now, carryMax?): State
--   HandsOnRules.Tick(state, now, arrivalsOpen?): (State, { Event }?)   -- nil et le MÊME état si rien ne change
--   HandsOnRules.OpenArrivals(state, now): State             -- la piste vient d'être posée : 1er client bientôt
--   HandsOnRules.Stage(repaired, slopeOpen): "Repair" | "Pc" | "Customers"
--   HandsOnRules.BoltPending(input): boolean                 -- réparation proposée (lu par HeritageCinematic)
--   HandsOnRules.CanBuy(price, balance, lit, item): (boolean, string?)
--   Lot 4, Léa : LeaState(served, hired), LeaLevel(steps), LeaStampSeconds(level), LeaTrainPrice(level),
--   CheckHire(input), CheckTrain(input), LeaStamp(state, now, level): (State, ids, cents, released)
--   Lot 5, prix du début (tout au PC, dans l'ordre de Config.ShopOrder, puis Léa, puis la verte C) :
--   ShopOffer(bought, leaLevel), ShopPrice(item), ShopKind(item), ChainDone(bought), Buy(state, item),
--   StampEach(bought, leaLevel), SkisEach(bought), Advised(mapOffer, teamSelling). Achats de SESSION (State.bought).
--   Restore(state, steps) : achats retrouvés à la reconnexion (champ `handsOn`, Utilities/HandsOnSave).
--   HandsOnRules.Spawn(state, now, count): (State, { Event }?) -- arrivée forcée (preuve MET_Debug), places libres seulement
--   HandsOnRules.Press(state, now, where, context?): (State, Outcome)
--   HandsOnRules.PcLit(repaired, slopeOpen): boolean / HandsOnRules.PcOffer(slopeOpen): string?
--   HandsOnRules.Count(state): Counts
--   HandsOnRules.LotLeft(state): number                     -- coups qui restent dans le lot en cours (0 : aucun lot)
--   HandsOnRules.StampPitch(step): number                   -- hauteur du « tac » du n-ième coup du lot
--   HandsOnRules.GroupSize(elapsed): number
--   HandsOnRules.Where(feet?, stamp, rack, pc?, rack2?, give?, line?): Where  -- place du joueur (studs) : tampon
--     derrière le comptoir, remise devant les clients (17/12), râtelier, PC ; une seule à la fois
--   HandsOnRules.Places(counter, mat, rental): Places        -- points des clients et du râtelier (mètres)
--   HandsOnRules.Prompt(view, where): PromptOffer?           -- invite à montrer (client, affichage seulement)
--   Passe de finition « servir un client » (RENDU seulement, aucune règle d'argent) : Places rend aussi `stamp` et
--   `give` (les deux points du service, Config StampPoint / GivePoint) ; Where accepte le point `give` ;
--   PopPlan(count), Kaching(price), LeaCard(served, lea, selling), Slate(served, lea), IncomeShown(handsOn, leaCashed, rate), LeaIncome(samples, since, now),
--   Impatient(phase, waited), CarryLook(count).

local HandsOnSave = require(script.Parent.HandsOnSave)
local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)
local HandsOnTrack = require(script.Parent.HandsOnTrack)
local World = require(script.Parent.Parent.Config.World)

local STUDS_PER_METER = World.StudsPerMeter

local HandsOnRules = {}

-- L'ordre des achats de la Config doit rester celui de la sauvegarde (Utilities/HandsOnSave.Order, FIGÉ) : la liste du
-- PC d'abord, la verte C en dernier. Changer l'ordre de la Config changerait le sens des parties déjà sauvegardées.
for index, id in HandsOnStart.ShopOrder do
	assert(HandsOnSave.Order[index] == id, `[HandsOnRules] ordre de {id} différent de celui de la sauvegarde`)
end
assert(
	HandsOnSave.Order[#HandsOnStart.ShopOrder + 1] == "GreenC" and HandsOnSave.MaxSteps == #HandsOnStart.ShopOrder + 1,
	"[HandsOnRules] la verte C doit être le dernier achat sauvegardé"
)

export type Phase = "Arriving" | "WaitStamp" | "Stamped" | "WaitSkis" | "Leaving"
export type Bought = { [string]: boolean }
-- "Release" : un client tamponné d'un lot abandonné va attendre ses skis (Tick).
export type EventKind = "Arrive" | "Ready" | "Gone" | "Release"
export type Event = { kind: EventKind, id: number, slot: number }

export type Customer = {
	id: number,
	slot: number, -- place dans la file, 1..QueueMax
	phase: Phase,
	phaseAt: number, -- heure d'entrée dans la phase
}

-- Lot de tampons en cours : existe seulement entre son 1er et son dernier coup. Jamais modifié en place.
export type Lot = {
	ids: { number }, -- les clients qui attendaient au 1er coup
	hits: number, -- coups du JOUEUR dans ce lot
	lastAt: number, -- heure de son dernier coup (délai d'abandon)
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
	served: number, -- clients servis en entier dans la session (diagnostic)
	bought: Bought, -- achats du PC faits dans la session (lot 5) ; jamais modifié en place
	lot: Lot?, -- lot de tampons commencé, pas fini
}

-- Ce que le serveur lit ailleurs au moment de l'appui : téléski réparé et piste ouverte (état existant), solde,
-- niveau du trait de Léa (champ `crew` existant ; absent = 0).
export type Context = { slopeOpen: boolean, balance: number, repaired: boolean?, leaLevel: number? }

export type Stage = "Repair" | "Pc" | "Customers"

-- `stamped` : tamponnés qui attendent la fin de leur lot (ni au tampon, ni aux skis).
export type Counts = { arriving: number, stamp: number, stamped: number, skis: number, leaving: number }

-- `atCounter` : au point « tampon » (derrière le comptoir) ; `atGive` : au point « remise des skis » (devant, près des
-- clients qui attendent leur paire). Une seule place à la fois.
export type Where = { atCounter: boolean, atRack: boolean, atPc: boolean?, atGive: boolean? }
-- Ligne du comptoir : `origin` = son centre, `axis` = du comptoir vers le côté employé (même repère que `feet`).
export type CounterLine = { origin: Vector2, axis: Vector2 }

export type OutcomeKind = "Stamp" | "Take" | "Give" | "Buy" | "None"
-- "Stamp" : toujours UN client ; `step` = rang du coup dans le lot (1, 2, 3…), `left` = coups qui restent dans ce lot,
-- `released` = clients qui partent maintenant attendre leurs skis (tout le lot, au dernier coup ; absent avant).
-- `count` : clients tamponnés, paires prises ou paires données par CET appui ; `ids` : clients concernés.
-- Refus (kind "None") : "TooSoon" (appui en double), "TooFar", "NoCustomer" (personne ou en marche), "NeedSkis"
-- (au guichet sans paire), "NotAsked" (au râtelier sans demande), "Carrying" (déjà assez de paires, ou portée pleine),
-- "PcOff", "Owned", "Funds" (au PC). "Buy" : `price` à débiter par le serveur et `item` acheté ; `cents` reste 0.
export type Outcome = {
	kind: OutcomeKind,
	cents: number,
	count: number,
	ids: { number },
	reason: string?,
	price: number?,
	item: string?,
	step: number?,
	left: number?,
	released: { number }?,
}

export type Places = {
	stand: Vector2, -- milieu du 1er rang, devant le guichet
	slots: { Vector2 }, -- place d'attente de chaque rang de la file (QueueMax places)
	arrivals: { Vector2 }, -- où apparaît le client de chaque place
	leaveSide: Vector2, -- 1er point du départ (ils contournent le guichet)
	leaveEnd: Vector2, -- 2e point du départ (vers la piste), où ils disparaissent
	rack: Vector2, -- râtelier, devant la location
	rack2: Vector2, -- 2e râtelier (achat du PC), à quelques pas du tapis
	pc: Vector2, -- ordinateur : l'écran, sur le bureau de la planque (Config PcRoom)
	room: Vector2, -- centre de la planque du PC (storyboard du 17/12)
	roomDoor: Vector2, -- unité : du centre de la planque vers sa porte (vers le tapis, aligné sur le guichet)
	lea: Vector2, -- où Léa attend une fois débloquée (de l'autre côté du tapis)
	stamp: Vector2, -- point « tampon » : où le joueur se tient, derrière le comptoir (Config StampPoint)
	give: Vector2, -- point « remise des skis » : centre des clients qui attendent leur paire (Config GivePoint)
	leaveGive: Vector2, -- départ d'un client servi : il contourne par ici, au large du râtelier
	giveStand: Vector2, -- place RÉSERVÉE du joueur pour la remise, face au 1er rang (aucun client n'y passe)
	giveSlots: { Vector2 }, -- où attend le client de chaque place de la file une fois tamponné (autour de `give`)
	axis: Vector2, -- unité : du comptoir vers le côté employé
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
		served = 0,
		bought = {},
		lot = nil,
	}
end

-- Objectif de l'ancien début validé sans prime quand l'interrupteur est allumé (Config.UnpaidObjectives ; test Studio
-- du 17/12 : ouvrir la piste au PC versait les 500 de TraceSlope). Lu par Services/ObjectiveService.
-- Solde de départ à verser au 1er chargement d'un profil (décision du créateur du 17/12 : « au tout début, on n'a
-- pas d'argent »). nil : déjà versé, on ne touche JAMAIS au solde d'un profil existant. Sinon : 0 quand la boucle
-- est le début de cette partie (`defaultOn` = drapeau de la Config ET marque du profil, PAS la dérogation de session
-- MET_Debug), la valeur actuelle de la Config (`configured`) sinon.
function HandsOnRules.StartingGrant(alreadyGranted: boolean, defaultOn: boolean, configured: number): number?
	if alreadyGranted then
		return nil
	end
	return if defaultOn then 0 else configured
end

function HandsOnRules.UnpaidObjective(id: unknown): boolean
	return typeof(id) == "string" and table.find(HandsOnStart.UnpaidObjectives, id) ~= nil
end

-- Étape du début, déduite de l'état existant : réparer le téléski, puis le PC (poser la piste), puis les clients.
-- Piste déjà ouverte : les clients, quoi qu'il en soit du téléski (profil d'avant).
function HandsOnRules.Stage(repaired: boolean, slopeOpen: boolean): Stage
	if slopeOpen then
		return "Customers"
	end
	return if repaired then "Pc" else "Repair"
end

-- Le PC est allumé dès que le téléski est réparé (et le reste ensuite).
function HandsOnRules.PcLit(repaired: boolean, slopeOpen: boolean): boolean
	return HandsOnRules.Stage(repaired, slopeOpen) ~= "Repair"
end

-- Réparation du téléski proposée tout de suite (sans attendre le café de l'ancien début) : Réveil en cours,
-- « L'héritage » pas encore marquée (c'est elle qui dit « réparé »), téléski pas encore accordé.
export type BoltInput = { awakening: boolean, heritageSeen: boolean, liftGranted: boolean }

function HandsOnRules.BoltPending(input: BoltInput): boolean
	return input.awakening and not input.heritageSeen and not input.liftGranted
end

-- Achat au PC permis ? Refus : "PcOff", "Owned" (rien à vendre), "Funds". Un prix de 0 (offert) passe toujours.
function HandsOnRules.CanBuy(price: number, balance: number, lit: boolean, item: string?): (boolean, string?)
	if not lit then
		return false, "PcOff"
	end
	if item == nil then
		return false, "Owned"
	end
	if not finite(price) or price < 0 or not finite(balance) or balance < price then
		return false, "Funds"
	end
	return true, nil
end

-- La piste vient d'être posée : le 1er client arrive AfterSlopeArrivalSeconds plus tard, et la cadence (clients par
-- 2 après GroupAfterSeconds) se compte à partir de maintenant.
function HandsOnRules.OpenArrivals(state: State, now: number): State
	local after = table.clone(state)
	after.startedAt = now
	after.nextArrivalAt = now + HandsOnStart.AfterSlopeArrivalSeconds
	return after
end

-- ===== Lot 5 : les prix du début =====
-- Tout s'achète au PC, UN achat proposé à la fois sur la Carte : la verte A (offerte), puis Config.ShopOrder dans
-- l'ordre (chaque achat débloque le suivant), puis, une fois Léa embauchée et son trait au niveau
-- GreenCAfterLeaLevel, la verte C. Les achats d'après la verte A sont un état de SESSION (State.bought).

local function levelOf(level: number?): number
	if level == nil or not finite(level) then
		return 0
	end
	return math.clamp(math.floor(level), 0, HandsOnStart.LeaLevels)
end

-- Arrondi à l'entier le plus proche, la moitié vers le haut (même règle que
-- tools/validation/economy_handson_start_sim.py). Le millionième protège la moitié exacte des erreurs de virgule
-- (35 × 1,4 × 1,5 doit donner 74, pas 73).
local function whole(value: number): number
	return math.floor(value + 0.5 + 1e-6)
end

local function slopeFactor(bought: Bought): number
	return (if bought.GreenB then HandsOnStart.GreenBFactor else 1)
		* (if bought.GreenC then HandsOnStart.GreenCFactor else 1)
end

-- Ce que paie UN client au tampon : (forfait + LeaForfaitStepCents par niveau de Léa) × pistes B et C.
function HandsOnRules.StampEach(bought: Bought, leaLevel: number?): number
	local base = HandsOnStart.StampCents + HandsOnStart.LeaForfaitStepCents * levelOf(leaLevel)
	return whole(base * slopeFactor(bought))
end

-- Ce que paie UN client à la remise des skis : location × skis neufs × pistes B et C.
function HandsOnRules.SkisEach(bought: Bought): number
	local base = HandsOnStart.SkisCents * (if bought.NewSkis then HandsOnStart.NewSkisFactor else 1)
	return whole(base * slopeFactor(bought))
end

-- Toute la liste d'avant Léa est achetée (Léa garde en plus sa condition des clients servis).
function HandsOnRules.ChainDone(bought: Bought): boolean
	for _, id in HandsOnStart.ShopOrder do
		if not bought[id] then
			return false
		end
	end
	return true
end

-- L'achat proposé sur la Carte une fois la verte A ouverte ; nil : rien pour l'instant.
function HandsOnRules.ShopOffer(bought: Bought, leaLevel: number?): string?
	for _, id in HandsOnStart.ShopOrder do
		if not bought[id] then
			return id
		end
	end
	if not bought.GreenC and levelOf(leaLevel) >= HandsOnStart.GreenCAfterLeaLevel then
		return "GreenC"
	end
	return nil
end

-- Prix d'un achat de la Carte (Config) ; nil : inconnu.
function HandsOnRules.ShopPrice(item: string?): number?
	if item == "GreenSlope" then
		return HandsOnStart.SlopePriceCents
	elseif item == "GreenC" then
		return HandsOnStart.GreenCCents
	elseif item ~= nil and table.find(HandsOnStart.ShopOrder, item) ~= nil then
		local price = (HandsOnStart :: any)[`{item}Cents`]
		return if typeof(price) == "number" then price else nil
	end
	return nil
end

-- Où l'achat se choisit sur la Carte : une piste (son tracé) ou la Location (sa fiche).
function HandsOnRules.ShopKind(item: string?): "Slope" | "Building" | nil
	if item == "GreenSlope" or item == "GreenB" or item == "GreenC" then
		return "Slope"
	end
	return if HandsOnRules.ShopPrice(item) ~= nil then "Building" else nil
end

-- L'achat est fait (état de session) : inscrit, et son effet immédiat (portée). Déjà fait : le MÊME état.
function HandsOnRules.Buy(state: State, item: string): State
	if state.bought[item] or HandsOnRules.ShopPrice(item) == nil or item == "GreenSlope" then
		return state
	end
	local after = table.clone(state)
	local bought = table.clone(state.bought)
	bought[item] = true
	after.bought = bought
	if item == "Carry4" then
		after.carryMax = math.max(state.carryMax, HandsOnStart.CarryPairsMax)
	end
	return after
end

-- L'achat « conseillé » (un seul) : celui de la Carte s'il y en a un, sinon celui de l'Équipe.
function HandsOnRules.Advised(mapOffer: string?, teamSelling: boolean): "Map" | "Team" | nil
	if mapOffer ~= nil then
		return "Map"
	end
	return if teamSelling then "Team" else nil
end

-- Achats retrouvés à la reconnexion (champ `handsOn` de la sauvegarde, Utilities/HandsOnSave) : les achats et leur
-- effet immédiat (portée) sont remis dans l'état, sans argent ni événement. Valeur illisible : rien acheté.
function HandsOnRules.Restore(state: State, steps: unknown): State
	local after = table.clone(state)
	local bought = HandsOnSave.Bought(steps)
	after.bought = bought
	after.carryMax = if bought.Carry4 then math.max(state.carryMax, HandsOnStart.CarryPairsMax) else state.carryMax
	return after
end

-- Achat proposé au PC : la verte A tant qu'elle n'est pas ouverte, puis la liste du lot 5. nil : rien à vendre.
function HandsOnRules.PcOffer(slopeOpen: boolean, bought: Bought?, leaLevel: number?): string?
	if not slopeOpen then
		return "GreenSlope"
	end
	return HandsOnRules.ShopOffer(bought or {}, leaLevel)
end

-- Clients par arrivée : 1, puis GroupSize à partir de GroupAfterSeconds de boucle ; Léa embauchée : LeaGroupSize.
function HandsOnRules.GroupSize(elapsed: number, leaHired: boolean?): number
	if leaHired then
		return HandsOnStart.LeaGroupSize
	end
	return if finite(elapsed) and elapsed >= HandsOnStart.GroupAfterSeconds then HandsOnStart.GroupSize else 1
end

-- ===== Lot 4 : Léa =====
-- Rien n'est stocké ici : `served` = compteur EXISTANT des clients servis par le joueur (onboarding.servedByHand),
-- `hired` et les pastilles du trait = champ `crew` existant (CrewService). Débloquer n'est pas embaucher.

export type LeaState = "Locked" | "Ready" | "Hired"

-- Décision du créateur du 17/12 : elle est achetable au 20e client servi, SEULE condition (la liste d'achats de la
-- Carte ne la retient plus : son frein est son prix).
function HandsOnRules.LeaState(served: number, hired: boolean): LeaState
	if hired then
		return "Hired"
	end
	return if finite(served) and served >= HandsOnStart.LeaUnlockServed then "Ready" else "Locked"
end

-- Niveau du trait (0..LeaLevels) à partir des pastilles de l'équipe existante (qui en compte plus : bornées).
function HandsOnRules.LeaLevel(steps: unknown): number
	if typeof(steps) ~= "number" or not finite(steps) then
		return 0
	end
	return math.clamp(math.floor(steps), 0, HandsOnStart.LeaLevels)
end

-- Délai entre l'arrivée d'un client à la fenêtre et le tampon de Léa. Lot 5 : le même à tous les niveaux (elle
-- tamponne déjà plus vite que les clients n'arrivent : son trait rend le forfait plus cher, StampEach).
function HandsOnRules.LeaStampSeconds(_level: number?): number
	return HandsOnStart.LeaStampSeconds
end

-- Prix du niveau SUIVANT (level = niveau actuel) : Config.LeaTrainPrices. nil au maximum.
function HandsOnRules.LeaTrainPrice(level: number): number?
	local current = HandsOnRules.LeaLevel(level)
	if current >= HandsOnStart.LeaLevels then
		return nil
	end
	return HandsOnStart.LeaTrainPrices[current + 1]
end

export type TeamInput = { lea: LeaState, level: number, balance: number, atPc: boolean, lit: boolean }

local function teamGate(input: TeamInput): string?
	if not input.atPc then
		return "TooFar"
	end
	return if input.lit then nil else "PcOff"
end

-- Embauche au PC : (accepté, refus, prix). Refus : "TooFar", "PcOff", "Locked" (pas débloquée), "Owned", "Funds".
function HandsOnRules.CheckHire(input: TeamInput): (boolean, string?, number?)
	local gate = teamGate(input)
	if gate then
		return false, gate, nil
	end
	if input.lea ~= "Ready" then
		return false, if input.lea == "Hired" then "Owned" else "Locked", nil
	end
	local price = HandsOnStart.LeaHireCents
	if not finite(input.balance) or input.balance < price then
		return false, "Funds", price
	end
	return true, nil, price
end

-- Amélioration du trait au PC : (accepté, refus, prix, niveau après). Refus : "TooFar", "PcOff", "Locked" (pas
-- embauchée), "Cap" (dernier niveau), "Funds".
function HandsOnRules.CheckTrain(input: TeamInput): (boolean, string?, number?, number?)
	local gate = teamGate(input)
	if gate then
		return false, gate, nil, nil
	end
	if input.lea ~= "Hired" then
		return false, "Locked", nil, nil
	end
	local level = HandsOnRules.LeaLevel(input.level)
	local price = HandsOnRules.LeaTrainPrice(level)
	if price == nil then
		return false, "Cap", nil, nil
	end
	if not finite(input.balance) or input.balance < price then
		return false, "Funds", price, nil
	end
	return true, nil, price, level + 1
end

-- ===== Lot de tampons (décision du créateur du 18/12 : 1 appui = 1 forfait) =====

-- Coups qui restent dans un lot : ses clients qui attendent encore leur tampon.
local function leftIn(customers: { Customer }, lot: Lot): number
	local left = 0
	for _, customer in customers do
		if customer.phase == "WaitStamp" and table.find(lot.ids, customer.id) then
			left += 1
		end
	end
	return left
end

function HandsOnRules.LotLeft(state: State): number
	return if state.lot then leftIn(state.customers, state.lot) else 0
end

-- Fin du lot : tous les tamponnés vont attendre leurs skis. `after` est déjà une copie. Rend leurs numéros.
local function closeLot(after: State, now: number): { number }
	local released: { number } = {}
	for i, customer in after.customers do
		if customer.phase == "Stamped" then
			local freed = table.clone(customer)
			freed.phase = "WaitSkis"
			freed.phaseAt = now
			after.customers[i] = freed
			table.insert(released, customer.id)
		end
	end
	after.lot = nil
	return released
end

-- Hauteur du « tac » du n-ième coup du lot : 1, puis un peu plus haut à chaque coup, plafonnée. Invalide : 1.
function HandsOnRules.StampPitch(step: unknown): number
	local rank = if finite(step) then math.max(math.floor(step :: number), 1) else 1
	return math.min(1 + (rank - 1) * HandsOnStart.StampPitchStep, HandsOnStart.StampPitchMax)
end

-- Léa tamponne : chaque client à la fenêtre depuis LeaStampSeconds(level) passe aux skis (StampCents chacun, sans
-- appui du joueur). Renvoie le MÊME état, aucune id et 0 si personne n'est prêt. Un client n'est payé qu'une fois
-- (sa phase avance ici, comme à l'appui : le joueur qui tamponne en même temps au 2e poste trouve la phase suivante).
-- Dernier résultat : les clients que le JOUEUR avait tamponnés et que Léa libère en finissant leur lot (déjà payés).
-- `kept` (pause café, LeaBreakRules.Kept) : clients qu'elle laisse au joueur ; ils attendent, sans limite.
function HandsOnRules.LeaStamp(
	state: State,
	now: number,
	level: number,
	kept: { [number]: boolean }?
): (State, { number }, number, { number })
	if not finite(now) then
		return state, {}, 0, {}
	end
	local delay = HandsOnRules.LeaStampSeconds(level)
	local after: State? = nil
	local ids: { number } = {}
	for i, customer in state.customers do
		local left = kept ~= nil and kept[customer.id] == true
		if customer.phase == "WaitStamp" and now - customer.phaseAt >= delay and not left then
			local current = after or copy(state)
			after = current
			local stamped = table.clone(customer)
			stamped.phase = "WaitSkis"
			stamped.phaseAt = now
			current.customers[i] = stamped
			table.insert(ids, customer.id)
		end
	end
	if after == nil then
		return state, ids, 0, {}
	end
	local cents = #ids * HandsOnRules.StampEach(state.bought, level)
	after.paidCents = state.paidCents + cents
	local released: { number } = {}
	if after.lot ~= nil and HandsOnRules.LotLeft(after) == 0 then
		released = closeLot(after, now)
	end
	return after, ids, cents, released
end

function HandsOnRules.Count(state: State): Counts
	local counts: Counts = { arriving = 0, stamp = 0, stamped = 0, skis = 0, leaving = 0 }
	for _, customer in state.customers do
		if customer.phase == "Arriving" then
			counts.arriving += 1
		elseif customer.phase == "WaitStamp" then
			counts.stamp += 1
		elseif customer.phase == "Stamped" then
			counts.stamped += 1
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

-- Fait avancer ce qui dépend du temps (marches, lot de tampons abandonné, arrivées). Renvoie le MÊME état (et nil) si rien ne change.
-- `arrivalsOpen` (faux : aucune arrivée, la piste n'est pas encore ouverte ; absent = vrai).
function HandsOnRules.Tick(state: State, now: number, arrivalsOpen: boolean?, leaHired: boolean?): (State, { Event }?)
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
	-- Lot abandonné : plus aucun coup depuis StampLotIdleSeconds. Les tamponnés partent, les autres attendent toujours.
	local lot = state.lot
	if lot ~= nil and now - lot.lastAt >= HandsOnStart.StampLotIdleSeconds then
		local current = edit()
		local freed = closeLot(current, now)
		for _, customer in current.customers do
			if table.find(freed, customer.id) then
				local event: Event = { kind = "Release", id = customer.id, slot = customer.slot }
				table.insert(events, event)
			end
		end
	end
	-- Arrivée due : seulement s'il reste une place (sinon elle attend, et part dès qu'une place se libère).
	if arrivalsOpen ~= false and now >= state.nextArrivalAt and freeSlot((after or state).customers) ~= nil then
		local current = edit()
		add(current, now, HandsOnRules.GroupSize(now - state.startedAt, leaHired), events)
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

-- Un coup de tampon : UN client, le plus ancien de son lot qui attend encore. Le 1er coup fixe le lot (tous ceux qui
-- attendent à cet instant) ; le dernier le libère en entier. `after` est déjà une copie.
local function stampOne(state: State, after: State, now: number, leaLevel: number?): (State, Outcome)
	local lot = state.lot
	if lot == nil or leftIn(state.customers, lot) == 0 then
		local ids: { number } = {}
		for _, customer in state.customers do
			if customer.phase == "WaitStamp" then
				table.insert(ids, customer.id)
			end
		end
		lot = { ids = ids, hits = 0, lastAt = now }
	end
	local current = lot :: Lot
	for i, customer in state.customers do
		if customer.phase == "WaitStamp" and table.find(current.ids, customer.id) then
			local stamped = table.clone(customer)
			stamped.phase = "Stamped"
			stamped.phaseAt = now
			after.customers[i] = stamped
			local cents = HandsOnRules.StampEach(state.bought, leaLevel)
			local step = current.hits + 1
			after.paidCents = state.paidCents + cents
			after.lot = { ids = current.ids, hits = step, lastAt = now }
			local left = HandsOnRules.LotLeft(after)
			local released: { number }? = if left == 0 then closeLot(after, now) else nil
			return after,
				{
					kind = "Stamp",
					cents = cents,
					count = 1,
					ids = { customer.id },
					step = step,
					left = left,
					released = released,
				}
		end
	end
	return none(after, if HandsOnRules.Count(state).skis > 0 then "NeedSkis" else "NoCustomer")
end

-- Un appui du joueur. `where` vient du SERVEUR (HandsOnRules.Where sur la position qu'il voit).
function HandsOnRules.Press(state: State, now: number, where: Where, context: Context?): (State, Outcome)
	if not finite(now) then
		return none(state, "TooSoon")
	end
	-- Le tampon n'attend pas : chaque clic rapide est un forfait de plus (débit limité par le seau de la Remote).
	local last = state.lastPressAt
	if not where.atCounter and last ~= nil and now - last < HandsOnStart.PressMinSeconds then
		return none(state, "TooSoon")
	end
	if not where.atCounter and not where.atRack and not where.atPc and where.atGive ~= true then
		return none(state, "TooFar")
	end
	local after = copy(state)
	after.lastPressAt = now
	local slopeOpen = context ~= nil and context.slopeOpen
	if where.atPc and not where.atCounter and not where.atRack and where.atGive ~= true then
		local lit = HandsOnRules.PcLit(context ~= nil and context.repaired == true, slopeOpen)
		local item = HandsOnRules.PcOffer(slopeOpen, state.bought, if context then context.leaLevel else nil)
		local price = HandsOnRules.ShopPrice(item) or 0
		local allowed, reason = HandsOnRules.CanBuy(price, if context then context.balance else 0, lit, item)
		if not allowed or item == nil then
			return none(after, reason or "Owned")
		end
		return after, { kind = "Buy", cents = 0, count = 1, ids = {}, price = price, item = item }
	end
	local counts = HandsOnRules.Count(state)
	if where.atRack and not where.atCounter and where.atGive ~= true then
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
	-- Au comptoir : tamponner UN client. Devant les clients qui attendent leurs skis : donner une paire à chacun, les plus
	-- anciens d'abord. Jamais l'un à la place de l'autre.
	if where.atGive ~= true then
		return stampOne(state, after, now, if context then context.leaLevel else nil)
	end
	if state.carrying <= 0 or counts.skis == 0 then
		return none(after, if counts.skis > 0 then "NeedSkis" else "NoCustomer")
	end
	local ids: { number } = {}
	for i, customer in state.customers do
		if #ids >= state.carrying then
			break
		end
		if customer.phase == "WaitSkis" then
			local served = table.clone(customer)
			served.phase = "Leaving"
			served.phaseAt = now
			after.customers[i] = served
			table.insert(ids, customer.id)
		end
	end
	local cents = #ids * HandsOnRules.SkisEach(state.bought)
	after.carrying = state.carrying - #ids
	after.served = state.served + #ids
	after.paidCents = state.paidCents + cents
	return after, { kind = "Give", cents = cents, count = #ids, ids = ids }
end

-- Places du joueur : `feet` = personnage dans le plan local (studs), nil = position inconnue ou pas fiable.
-- La place la plus proche à portée gagne (une seule à la fois).
-- `stamp` : point « tampon ». `rack2` : 2e râtelier s'il est acheté (même place « râtelier »).
-- `give` : point « remise des skis » (absent : aucune remise possible).
-- `line` : ligne du comptoir. Donnée, le tampon ne compte que DERRIÈRE le comptoir (on ne tamponne pas depuis la
-- file). La remise ne s'atteint pas de derrière le comptoir : sa portée est trop courte (Config).
function HandsOnRules.Where(
	feet: Vector2?,
	stamp: Vector2,
	rack: Vector2,
	pc: Vector2?,
	rack2: Vector2?,
	give: Vector2?,
	line: CounterLine?
): Where
	if feet == nil or not valid(feet) then
		return { atCounter = false, atRack = false, atPc = false, atGive = false }
	end
	local behind: boolean? = nil
	if line ~= nil and valid(line.origin) and valid(line.axis) then
		behind = (feet - line.origin):Dot(line.axis) > 0
	end
	local best: string? = nil
	local bestGap = math.huge
	local function try(name: string, at: Vector2?, reach: number)
		if at ~= nil and valid(at) then
			local gap = (feet - at).Magnitude
			if gap <= reach and gap < bestGap then
				best, bestGap = name, gap
			end
		end
	end
	if behind ~= false then
		try("Counter", stamp, HandsOnStart.CounterReachStuds)
	end
	-- Remise : près du 1er rang des clients, qui est devant le comptoir et après son bout ; la portée est trop courte
	-- pour l'atteindre de derrière le comptoir (test « vraie tâche »).
	try("Give", give, HandsOnStart.GiveReachStuds)
	try("Rack", rack, HandsOnStart.RackReachStuds)
	try("Rack", rack2, HandsOnStart.RackReachStuds)
	try("Pc", pc, HandsOnStart.PcReachStuds)
	return {
		atCounter = best == "Counter",
		atRack = best == "Rack",
		atPc = best == "Pc",
		atGive = best == "Give",
	}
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
	local function service(point: HandsOnStart.ServicePoint): Vector2
		return counter + side * point.sideMeters + axis * point.backMeters
	end
	-- Storyboard du 17/12 : le PC est sur le bureau de sa planque (Config PcRoom, même repère que les points du service),
	-- contre le mur du fond, à l'opposé de la porte (qui regarde le tapis). Remplace l'ancienne place près du tapis
	-- (PcSideMeters / PcBackMeters).
	local room = service({ sideMeters = HandsOnStart.PcRoom.sideMeters, backMeters = HandsOnStart.PcRoom.backMeters })
	local roomDoor = HandsOnTrack.RoomDoor(room, mat, axis)
	local pc = room - roomDoor * (HandsOnStart.PcRoom.ScreenBackStuds / STUDS_PER_METER)
	local give = service(HandsOnStart.GivePoint)
	-- Clients qui attendent leurs skis : en ligne devant le comptoir (1er rang centré sur le point de remise), tournés
	-- vers le joueur ; un 2e rang derrière si la ligne est pleine. Places données dans l'ordre d'arrivée (1 = la plus
	-- proche du comptoir), jamais deux clients à la même.
	local giveSlots: { Vector2 } = {}
	local gap = HandsOnStart.GiveSlotMeters
	local perRow = HandsOnStart.GiveColumns
	for slot = 1, HandsOnStart.QueueMax do
		local column = (slot - 1) % perRow
		local row = (slot - 1) // perRow
		giveSlots[slot] = give - side * ((column - (perRow - 1) / 2) * gap) - axis * (row * gap)
	end
	return {
		stamp = service(HandsOnStart.StampPoint),
		give = give,
		leaveGive = give - side * HandsOnStart.GiveLeaveSideMeters + axis * HandsOnStart.GiveLeaveBackMeters,
		giveStand = give + axis * HandsOnStart.GiveStandMeters,
		giveSlots = giveSlots,
		axis = axis,
		pc = pc,
		room = room,
		roomDoor = roomDoor,
		lea = mat + side * HandsOnStart.LeaWaitSideMeters,
		stand = stand,
		slots = slots,
		arrivals = arrivals,
		leaveSide = leaveSide,
		leaveEnd = leaveEnd,
		rack = rental + rackDir * HandsOnStart.RackFrontMeters,
		-- 2e râtelier : à quelques pas de la place de remise, derrière la ligne du comptoir, sur le chemin du joueur.
		rack2 = give - side * HandsOnStart.Rack2SideMeters - axis * HandsOnStart.Rack2BackMeters,
	}
end

-- Ce que le client connaît de la file (attributs posés par le serveur).
-- `pc` : le PC est allumé (absent = éteint).
export type PromptView = { stamp: number, skis: number, carry: number, carryMax: number, pc: boolean? }
export type PromptOffer = { action: "Stamp" | "Take" | "Give" | "Pc", ready: boolean }

-- Invite à montrer au joueur (affichage seulement : le serveur refait le même choix à l'appui, HandsOnRules.Press).
-- `ready` faux : l'invite est grisée (personne au comptoir, ou pas encore de paire à donner). nil : aucune invite.
function HandsOnRules.Prompt(view: PromptView, where: Where): PromptOffer?
	if where.atPc and not where.atCounter and not where.atRack and where.atGive ~= true then
		-- PC éteint : aucune invite (c'est un objet du décor). Allumé : un appui ouvre son écran (côté client).
		return if view.pc == true then { action = "Pc", ready = true } else nil
	end
	if where.atRack and not where.atCounter and where.atGive ~= true then
		if view.skis > view.carry and view.carry < view.carryMax then
			return { action = "Take", ready = true }
		end
		return nil
	end
	if where.atGive == true then
		-- Devant les clients : donner ; grisée tant qu'il n'a pas de paire ; personne n'attend : aucune invite.
		if view.skis <= 0 then
			return nil
		end
		return { action = "Give", ready = view.carry > 0 }
	end
	if not where.atCounter then
		return nil
	end
	return { action = "Stamp", ready = view.stamp > 0 }
end

-- ===== Passe de finition « servir un client » (2026-12-17) : règles de RENDU, aucun argent =====

-- Rafale de « pops » d'un paiement : un par client payé (PopMax au plus), décalés de PopGapSeconds, chacun un peu plus
-- aigu que le précédent. Toujours au moins un pop.
export type Pop = { delay: number, pitch: number }

function HandsOnRules.PopPlan(count: unknown): { Pop }
	local wanted = if finite(count) then math.floor(count :: number) else 1
	local plan: { Pop } = {}
	for index = 1, math.clamp(wanted, 1, HandsOnStart.PopMax) do
		plan[index] = {
			delay = (index - 1) * HandsOnStart.PopGapSeconds,
			pitch = 1 + (index - 1) * HandsOnStart.PopPitchStep,
		}
	end
	return plan
end

-- Durée (s) du défilement du solde pour que l'argent encaissé par Léa monte en continu, à la vitesse des €/s affichés
-- (`perMinute`). nil : ce gain ne vient pas d'elle, ou vitesse inconnue (défilement court d'ordinaire). Au plus le temps
-- entre deux arrivées de clients : le solde affiché n'a jamais plus d'un groupe de retard.
function HandsOnRules.SteadySeconds(gain: number, perMinute: unknown, kind: unknown): number?
	if kind ~= "Lea" or not finite(perMinute) or (perMinute :: number) <= 0 or not finite(gain) or gain <= 0 then
		return nil
	end
	return math.clamp(gain / ((perMinute :: number) / 60), 0.8, HandsOnStart.ArrivalSeconds)
end

-- Cran d'un paiement qui suit le précédent de `since` secondes (0 : premier, ou trop tard).
function HandsOnRules.PayCombo(combo: number, since: number): number
	local c = HandsOnStart.PayCombo
	return if since < c.gap then math.min(combo + 1, c.max) else 0
end

-- Hauteur du « bop » et volume de la caisse (0..1) à ce cran.
function HandsOnRules.PayComboSound(combo: number): (number, number)
	local c = HandsOnStart.PayCombo
	local k = math.clamp(combo, 0, c.max)
	return 2 ^ (k * c.semitones / 12), (1 - c.soften) ^ math.min(k, c.softenMax)
end

-- Variante du « bop » (1..variants), jamais deux fois la même de suite. `roll` : tirage 0..1.
function HandsOnRules.PayVariant(last: number, roll: number): number
	local n = HandsOnStart.PayCombo.variants
	if last < 1 or last > n then
		return math.min(math.floor(roll * n) + 1, n)
	end
	local pick = math.min(math.floor(roll * (n - 1)) + 1, n - 1)
	return if pick >= last then pick + 1 else pick
end

-- « Ka-ching » : seulement pour un achat du PC au moins aussi cher que l'embauche de Léa (elle comprise).
function HandsOnRules.Kaching(price: unknown): boolean
	return finite(price) and (price :: number) >= HandsOnStart.KachingMinCents
end

-- Carte de Léa dans l'onglet Équipe, visible DÈS LE DÉBUT (décision du créateur du 17/12) : « n / 20 clients servis »
-- et bouton « Embaucher » grisé tant qu'elle n'est pas achetable ; achetable ("Ready") : bouton actif et « Nouveau ! » ;
-- embauchée : son trait ("Train"), puis plus rien ("Top"). `selling` : le serveur publie un prix pour le bouton.
export type LeaButton = "Locked" | "Hire" | "Train" | "Top"
export type LeaCard = {
	served: number, -- 0..goal
	goal: number,
	counter: boolean, -- « n / goal » montré (plus après l'embauche)
	button: LeaButton,
	fresh: boolean, -- « Nouveau ! » sur la carte
}

local function servedOf(served: unknown): number
	local goal = HandsOnStart.LeaUnlockServed
	return if finite(served) then math.clamp(math.floor(served :: number), 0, goal) else 0
end

function HandsOnRules.LeaCard(served: unknown, lea: unknown, selling: boolean): LeaCard
	local goal = HandsOnStart.LeaUnlockServed
	local count = servedOf(served)
	local button: LeaButton = "Locked"
	if lea == "Hired" then
		button = if selling then "Train" else "Top"
	elseif lea == "Ready" then
		button = "Hire"
	end
	return {
		served = count,
		goal = goal,
		counter = lea ~= "Hired",
		button = button,
		fresh = lea == "Ready",
	}
end

-- Ardoise du guichet « Clients servis : n / 20 » : montrée jusqu'à l'embauche de Léa, elle brille à 20.
export type Slate = { shown: boolean, served: number, goal: number, glow: boolean }

function HandsOnRules.Slate(served: unknown, lea: unknown): Slate
	local goal = HandsOnStart.LeaUnlockServed
	local count = servedOf(served)
	return { shown = lea ~= "Hired", served = count, goal = goal, glow = count >= goal }
end

-- Compteur « €/s » du HUD : caché tant que la boucle est active ET que Léa n'a pas encore encaissé seule, ET tant
-- que la valeur à écrire (`rate`) n'est pas au-dessus de zéro : jamais de « 0 €/s » à l'embauche. Boucle éteinte :
-- toujours montré (HUD inchangé).
function HandsOnRules.IncomeShown(handsOn: unknown, leaCashed: unknown, rate: unknown): boolean
	if handsOn ~= true then
		return true
	end
	return leaCashed == true and finite(rate) and (rate :: number) > 0
end

-- « €/s » de la boucle : ce que Léa encaisse SEULE, en centimes par minute (entier), moyenne glissante. `samples` :
-- ses encaisses { at, cents } de la session, dans l'ordre ; `since` : heure de sa 1re encaisse. Seules celles des
-- LeaIncomeWindowSeconds dernières secondes comptent : leur somme, sauf la plus ancienne, divisée par le temps entre
-- la plus ancienne et la plus récente (LeaIncomeMinSeconds au moins ; une seule encaisse : divisée par cette durée).
-- La valeur ne change donc qu'à une encaisse (pas de clignotement). Affichage seulement : aucun crédit n'en dépend.
export type IncomeSample = { at: number, cents: number }

function HandsOnRules.LeaIncome(samples: { IncomeSample }, _since: unknown, now: unknown): number
	if not finite(now) then
		return 0
	end
	local window = HandsOnStart.LeaIncomeWindowSeconds
	local total, count = 0, 0
	local oldest, newest = math.huge, -math.huge
	local oldestCents = 0
	for _, sample in samples do
		local age = (now :: number) - sample.at
		if finite(sample.cents) and sample.cents > 0 and age >= 0 and age <= window then
			total += sample.cents
			count += 1
			newest = math.max(newest, sample.at)
			if sample.at < oldest then
				oldest, oldestCents = sample.at, sample.cents
			end
		end
	end
	if count == 0 then
		return 0
	end
	local floor = HandsOnStart.LeaIncomeMinSeconds
	if count == 1 then
		return math.floor(total / floor * 60)
	end
	-- N encaisses couvrent N - 1 intervalles : la plus ancienne ouvre la mesure, elle n'est pas comptée.
	return math.floor((total - oldestCents) / math.max(newest - oldest, floor) * 60 + 1e-6)
end

-- Un client qui attend (tampon ou skis) depuis plus de ImpatientSeconds tape du pied.
function HandsOnRules.Impatient(phase: unknown, waited: unknown): boolean
	if phase ~= "WaitStamp" and phase ~= "WaitSkis" then
		return false
	end
	return finite(waited) and (waited :: number) > HandsOnStart.ImpatientSeconds
end

-- Paires tenues : une seule, ou un fagot (2 et plus) ; toujours debout, le bras le long du corps.
export type CarryLook = "None" | "Pair" | "Bundle"

function HandsOnRules.CarryLook(count: unknown): CarryLook
	if not finite(count) or (count :: number) < 1 then
		return "None"
	end
	return if (count :: number) < 2 then "Pair" else "Bundle"
end

return table.freeze(HandsOnRules)
