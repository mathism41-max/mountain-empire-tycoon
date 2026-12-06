--!strict
-- VisitorRules : règles PURES de la simulation des visiteurs (pas fixe de 1 s : arrivées, location, forfait, file et perches du téléski, descentes, café, départ, satisfaction, réputation, étoiles, bulles, sélection des figurants visibles). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance, aucun hasard : DÉTERMINISTE (mêmes entrées -> mêmes sorties), testé hors Studio par
-- tests/unit/Visitor.spec. Appliqué par VisitorService (serveur, autorité) ; le client n'utilise que
-- SelectVisible et les constantes d'étapes (affichage).
-- Modèle identique à tools/validation/economy_d3_sim.py (GDD v1.1 §5-§6), avec les longueurs RÉELLES du téléski
-- et de la piste (le script suppose téléski = piste). Écart assumé : un visiteur reparti faute de location reste
-- 15 s simulé (étape LeaveLost, pour que sa bulle soit visible) et compte donc dans MaxSimulated ; sa
-- satisfaction (30) et son effet sur la réputation sont appliqués dès sa décision, comme dans le script.
-- Phase 3, tranche A (GDD v1.3 §10.3, DEC-027 ; miroir de tools/validation/economy_phase3_sim.py) :
-- - le terme Beauté (BeautyRules.BeautyTerm(env.stationBeauty), 0..10) remplace le terme décorations ;
-- - terme Neige (SnowRules.SnowTerm(qualité moyenne de env.snow), 0..5) ;
-- - chaque descente terminée use tous les tronçons de env.snow (COPIE de travail ; report.descents permet au
--   service de reporter l'usure sur la neige sauvegardée) ;
-- - 2e tasse au café (compteur déterministe BeautyRules.SecondCupNext, beauté du lieu Café) : même prix, comptée
--   dans les chocolats servis, puis SecondCupLingerSeconds en terrasse (étape Terrace) avant le départ ;
-- - attentes au téléski des clients servis consignées (state.recentWaits) pour la note de service (NoteRules).
-- Montants en CENTIMES entiers (Config/Economy).

local BeautyRules = require(script.Parent.BeautyRules)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local SnowRules = require(script.Parent.SnowRules)
local VisitorTypes = require(script.Parent.Parent.Types.Visitor)

type VisitorRecord = VisitorTypes.VisitorRecord
type SimState = VisitorTypes.SimState
type StationEnv = VisitorTypes.StationEnv
type StepReport = VisitorTypes.StepReport
type SnapshotVisitor = VisitorTypes.SnapshotVisitor
type ObjectiveSpec = EconomyTypes.ObjectiveSpec

-- Progression utilisée par les objectifs de visiteurs (VisitorService : profil sauvegardé).
export type Progress = {
	reputation: number,
	stars: number,
	chocolatesServed: number,
	skiersWelcomed: number,
	snowQuality: number?, -- phase 3 : qualité moyenne de la neige de la piste (objectif SnowQuality)
	stationBeauty: number?, -- phase 3 : beauté de la station (objectif StationBeauty)
}

local S = VisitorTypes.Stages
local B = VisitorTypes.Bubbles
local V = Economy.Visitors
local SAT = Economy.Satisfaction
local REP = Economy.Reputation
local PRICES = Economy.Prices
local LIFT = Economy.Lift
local SLOPE = Economy.Slope

local INCOME_WINDOW = 60 -- pas (secondes simulées) du revenu « par minute »
local MAX_VISITOR_ID = 65535 -- identifiants sur 2 octets dans l'instantané
local EPSILON = 1e-9

local VisitorRules = {}

VisitorRules.IncomeWindow = INCOME_WINDOW

-- ===== Valeurs dérivées de la Config =====

local function clamp(value: number, min: number, max: number): number
	return math.max(min, math.min(max, value))
end

function VisitorRules.ClampReputation(value: number): number
	if value ~= value then
		return REP.Start
	end
	return clamp(value, REP.Min, REP.Max)
end

-- GDD : (2 + 0,04 x réputation) visiteurs par minute.
function VisitorRules.ArrivalsPerMinute(reputation: number): number
	return V.ArrivalBasePerMinute + V.ArrivalPerReputation * reputation
end

-- Motif déterministe « 1 visiteur sur 2 arrive sans matériel » (NoGearShare) : le n-ième arrivé a besoin d'une
-- location si floor(n x part) augmente (part 0,5 : les visiteurs 2, 4, 6…).
function VisitorRules.NeedsRental(arrivalNumber: number): boolean
	return math.floor(arrivalNumber * V.NoGearShare + EPSILON)
		> math.floor((arrivalNumber - 1) * V.NoGearShare + EPSILON)
end

function VisitorRules.LiftInterval(level: number): number
	return if level >= 2 then LIFT.Level2IntervalSeconds else LIFT.IntervalSeconds
end

function VisitorRules.LiftRideSeconds(lengthMeters: number): number
	return math.max(1, math.ceil(lengthMeters / LIFT.SpeedMps - EPSILON))
end

function VisitorRules.DescentSeconds(lengthMeters: number): number
	return math.max(1, math.ceil(lengthMeters / V.SkiSpeed - EPSILON))
end

function VisitorRules.RentalServiceSeconds(level: number): number
	return if level >= 2 then Economy.Rental.Level2ServiceSeconds else Economy.Rental.ServiceSeconds
end

function VisitorRules.CafeServiceSeconds(level: number): number
	return if level >= 2 then Economy.Cafe.Level2ServiceSeconds else Economy.Cafe.ServiceSeconds
end

function VisitorRules.CafePrice(level: number): number
	return if level >= 2 then PRICES.CafeLevel2 else PRICES.Cafe
end

-- Bonus de piste : de 0 (MinLength) à SlopeBonusMax (MaxLength), arrondi à l'entier le plus proche.
function VisitorRules.SlopeBonus(lengthMeters: number): number
	local span = SLOPE.MaxLength - SLOPE.MinLength
	if span <= 0 then
		return 0
	end
	local raw = SAT.SlopeBonusMax * (lengthMeters - SLOPE.MinLength) / span
	return clamp(math.floor(raw + 0.5), 0, SAT.SlopeBonusMax)
end

-- Attente au téléski : -1 par WaitStepSeconds au-delà de WaitFreeSeconds cumulées, au plus WaitMalusMax.
function VisitorRules.WaitMalus(waitSeconds: number): number
	if waitSeconds <= SAT.WaitFreeSeconds then
		return 0
	end
	return math.min(SAT.WaitMalusMax, math.floor((waitSeconds - SAT.WaitFreeSeconds) / SAT.WaitStepSeconds))
end

-- Phase 3 : terme Beauté (remplace le terme décorations de la v1.2) et terme Neige (bonus qui s'use).
function VisitorRules.BeautyBonus(env: StationEnv): number
	return BeautyRules.BeautyTerm(env.stationBeauty)
end

function VisitorRules.SnowBonus(env: StationEnv): number
	return SnowRules.SnowTerm(SnowRules.Mean(env.snow))
end

-- Satisfaction (0..100) d'un visiteur qui repart normalement (GDD §5, §10.3) :
-- Base + piste + Beauté + Neige - attente + bonus acquis (café, location niv. 2, pas de café).
function VisitorRules.Satisfaction(visitor: VisitorRecord, env: StationEnv): number
	local value = SAT.Base
		+ VisitorRules.SlopeBonus(env.slopeLengthMeters)
		+ VisitorRules.BeautyBonus(env)
		+ VisitorRules.SnowBonus(env)
		- VisitorRules.WaitMalus(visitor.wait)
		+ visitor.satExtra
	return clamp(value, 0, 100)
end

-- Réputation après un départ : réputation += (satisfaction - réputation) x Smoothing, bornée.
function VisitorRules.NextReputation(reputation: number, satisfaction: number): number
	return VisitorRules.ClampReputation(reputation + (satisfaction - reputation) * REP.Smoothing)
end

-- Paliers atteints : jamais moins que `current` (un palier récompense une fois et ne se perd pas).
function VisitorRules.StarsFor(reputation: number, current: number): number
	local stars = clamp(math.floor(current), 0, #REP.Stars)
	while stars < #REP.Stars and reputation >= REP.Stars[stars + 1] do
		stars += 1
	end
	return stars
end

-- Correctif QA E5-01 : étoiles d'un profil RELU. Renvoie (étoiles alignées sur la réputation, jamais moins que
-- celles sauvegardées ; nombre d'étoiles ajoutées par l'alignement). Au chargement, cet écart n'est PAS récompensé
-- (aucune décoration offerte) : en jeu, réputation et étoiles sont toujours écrites ensemble, un écart ne vient que
-- d'une sauvegarde corrompue ou éditée (VisitorService journalise l'anomalie "starsRealigned").
function VisitorRules.AlignLoadedStars(reputation: number, saved: number): (number, number)
	local stars = VisitorRules.StarsFor(reputation, saved)
	local savedClamped = clamp(math.floor(saved), 0, #REP.Stars)
	return stars, math.max(0, stars - savedClamped)
end

-- Objectif de visiteurs rempli ? (conditions Reputation, ChocolatesServed, SkiersWelcomed ; les autres
-- conditions sont évaluées par les services de construction et renvoient false ici). Une étoile atteinte vaut
-- condition remplie pour le palier correspondant, même si la réputation est redescendue depuis.
function VisitorRules.ObjectiveMet(spec: ObjectiveSpec, progress: Progress): boolean
	local threshold = spec.threshold or 0
	if spec.condition == "Reputation" then
		if progress.reputation >= threshold then
			return true
		end
		local stars = clamp(math.floor(progress.stars), 0, #REP.Stars)
		return stars > 0 and REP.Stars[stars] >= threshold
	elseif spec.condition == "ChocolatesServed" then
		return progress.chocolatesServed >= threshold
	elseif spec.condition == "SkiersWelcomed" then
		return progress.skiersWelcomed >= threshold
	elseif spec.condition == "SnowQuality" then
		return progress.snowQuality ~= nil and progress.snowQuality >= threshold
	elseif spec.condition == "StationBeauty" then
		return progress.stationBeauty ~= nil and progress.stationBeauty >= threshold
	end
	return false
end

-- ===== État =====

function VisitorRules.NewState(reputation: number, stars: number): SimState
	return {
		tick = 0,
		visitors = {},
		nextVisitorId = 1,
		arrivalAcc = 0,
		arrivals = 0,
		liftQueue = {},
		rentalQueue = {},
		cafeQueue = {},
		liftClock = 0,
		rentalBusy = 0,
		cafeBusy = 0,
		reputation = VisitorRules.ClampReputation(reputation),
		stars = clamp(math.floor(stars), 0, #REP.Stars),
		recentCents = table.create(INCOME_WINDOW, 0),
		recentIndex = 1,
		secondCupAcc = 0,
		recentWaits = {},
	}
end

function VisitorRules.NewReport(): StepReport
	return {
		steps = 0,
		earned = 0,
		passes = 0,
		rentals = 0,
		cocoas = 0,
		cocoaCents = 0,
		arrivals = 0,
		departures = 0,
		lost = 0,
		satisfactionSum = 0,
		starsGained = 0,
		secondCups = 0,
		descents = 0,
	}
end

function VisitorRules.EmptyEnv(): StationEnv
	return {
		open = false,
		liftLevel = 0,
		liftLengthMeters = 0,
		slopeLengthMeters = 0,
		rentalLevel = 0,
		cafeLevel = 0,
		stationBeauty = 0,
		cafeBeauty = 0,
		snow = {},
	}
end

-- La simulation tourne seulement station ouverte, avec un téléski et une piste mesurés (une ouverture forcée en
-- Studio sans piste ni téléski ne fait venir personne).
function VisitorRules.CanRun(env: StationEnv): boolean
	return env.open and env.liftLevel > 0 and env.liftLengthMeters > 0 and env.slopeLengthMeters > 0
end

-- Revenu clients (centimes) des IncomeWindow derniers pas : « €/min » affiché.
function VisitorRules.IncomePerMinute(state: SimState): number
	local total = 0
	for _, cents in state.recentCents do
		total += cents
	end
	return total
end

-- ===== Pas de simulation =====

local function setStage(visitor: VisitorRecord, stage: number, seconds: number)
	visitor.stage = stage
	visitor.timer = seconds
	visitor.duration = seconds
end

local function enterQueue(visitor: VisitorRecord, stage: number, queue: { VisitorRecord })
	setStage(visitor, stage, 0)
	table.insert(queue, visitor)
end

local function removeFrom(list: { VisitorRecord }, visitor: VisitorRecord)
	local position = table.find(list, visitor)
	if position then
		table.remove(list, position)
	end
end

-- Départ : la satisfaction met à jour la réputation et les paliers (même pas, avant tout mouvement d'argent).
local function depart(state: SimState, report: StepReport, satisfaction: number, lost: boolean)
	state.reputation = VisitorRules.NextReputation(state.reputation, satisfaction)
	report.departures += 1
	report.satisfactionSum += satisfaction
	if lost then
		report.lost += 1
	end
	local stars = VisitorRules.StarsFor(state.reputation, state.stars)
	if stars > state.stars then
		report.starsGained += stars - state.stars
		state.stars = stars
	end
end

-- Reparti faute de location : satisfaction LostVisitor, puis 15 s de marche (bulle « Pas de skis à louer ! »).
local function leaveLost(state: SimState, report: StepReport, visitor: VisitorRecord)
	depart(state, report, SAT.LostVisitor, true)
	setStage(visitor, S.LeaveLost, V.WalkOutSeconds)
end

local function skipCafe(visitor: VisitorRecord)
	visitor.satExtra += SAT.NoCafe
	visitor.noCafe = true
	setStage(visitor, S.WalkOut, V.WalkOutSeconds)
end

-- Vers la file du téléski ; forfait payé au premier passage à la gare aval. Renvoie les centimes encaissés.
local function goLift(state: SimState, report: StepReport, visitor: VisitorRecord, first: boolean): number
	enterQueue(visitor, S.LiftQueue, state.liftQueue)
	if first then
		report.passes += 1
		return PRICES.LiftPass
	end
	return 0
end

-- Location ou café démoli pendant que des visiteurs y attendent : la location perdue fait repartir ses clients
-- (comme sans location) ; le café perdu les fait repartir sans chocolat.
local function handleRemovedServices(state: SimState, env: StationEnv, report: StepReport)
	if env.rentalLevel <= 0 and (#state.rentalQueue > 0 or state.rentalBusy > 0) then
		for _, visitor in table.clone(state.visitors) do
			if visitor.stage == S.RentalQueue or visitor.stage == S.Renting then
				leaveLost(state, report, visitor)
			end
		end
		table.clear(state.rentalQueue)
		state.rentalBusy = 0
	end
	if env.cafeLevel <= 0 and (#state.cafeQueue > 0 or state.cafeBusy > 0) then
		for _, visitor in table.clone(state.visitors) do
			if visitor.stage == S.CafeQueue or visitor.stage == S.Cafe then
				skipCafe(visitor)
			end
		end
		table.clear(state.cafeQueue)
		state.cafeBusy = 0
	end
end

local function runStep(state: SimState, env: StationEnv, report: StepReport): number
	local earned = 0
	handleRemovedServices(state, env, report)

	-- 1. Arrivées (seulement si moins de MaxSimulated visiteurs simulés).
	state.arrivalAcc += VisitorRules.ArrivalsPerMinute(state.reputation) / 60
	while state.arrivalAcc >= 1 do
		state.arrivalAcc -= 1
		if #state.visitors < V.MaxSimulated then
			state.arrivals += 1
			local visitor: VisitorRecord = {
				id = state.nextVisitorId,
				stage = S.WalkIn,
				timer = V.WalkInSeconds,
				duration = V.WalkInSeconds,
				needsRental = VisitorRules.NeedsRental(state.arrivals),
				lapsLeft = V.Descents,
				wait = 0,
				satExtra = 0,
				noCafe = false,
			}
			state.nextVisitorId = state.nextVisitorId % MAX_VISITOR_ID + 1
			table.insert(state.visitors, visitor)
			report.arrivals += 1
		end
	end

	-- 2. Téléski : une perche toutes les LiftInterval(niveau) secondes, un skieur par perche.
	if state.liftClock > 0 then
		state.liftClock -= 1
	end
	if state.liftClock == 0 and #state.liftQueue > 0 then
		local visitor = table.remove(state.liftQueue, 1) :: VisitorRecord
		setStage(visitor, S.Lift, VisitorRules.LiftRideSeconds(env.liftLengthMeters))
		state.liftClock = VisitorRules.LiftInterval(env.liftLevel)
	end

	-- 3. Location et café : un guichet chacun, temps de service selon le niveau.
	state.rentalBusy = math.max(0, state.rentalBusy - 1)
	state.cafeBusy = math.max(0, state.cafeBusy - 1)
	if env.rentalLevel > 0 and state.rentalBusy == 0 and #state.rentalQueue > 0 then
		local visitor = table.remove(state.rentalQueue, 1) :: VisitorRecord
		local seconds = VisitorRules.RentalServiceSeconds(env.rentalLevel)
		setStage(visitor, S.Renting, seconds)
		state.rentalBusy = seconds
	end
	if env.cafeLevel > 0 and state.cafeBusy == 0 and #state.cafeQueue > 0 then
		local visitor = table.remove(state.cafeQueue, 1) :: VisitorRecord
		local seconds = VisitorRules.CafeServiceSeconds(env.cafeLevel)
		setStage(visitor, S.Cafe, seconds)
		state.cafeBusy = seconds
	end

	-- 4. Chaque visiteur, dans l'ordre d'arrivée.
	for _, visitor in table.clone(state.visitors) do
		local stage = visitor.stage
		if stage == S.LiftQueue then
			visitor.wait += 1
			continue
		elseif stage == S.RentalQueue or stage == S.CafeQueue then
			continue
		end
		visitor.timer -= 1
		if visitor.timer > 0 then
			continue
		end
		if stage == S.WalkIn then
			if visitor.needsRental and env.rentalLevel <= 0 then
				leaveLost(state, report, visitor)
			elseif visitor.needsRental then
				enterQueue(visitor, S.RentalQueue, state.rentalQueue)
			else
				earned += goLift(state, report, visitor, true)
			end
		elseif stage == S.Renting then
			earned += PRICES.Rental
			report.rentals += 1
			if env.rentalLevel >= 2 then
				visitor.satExtra += SAT.RentalLevel2Bonus
			end
			earned += goLift(state, report, visitor, true)
		elseif stage == S.Lift then
			setStage(visitor, S.Descent, VisitorRules.DescentSeconds(env.slopeLengthMeters))
		elseif stage == S.Descent then
			-- Phase 3 : chaque descente use la neige de tous les tronçons (copie de travail env.snow).
			SnowRules.WearInPlace(env.snow, 1)
			report.descents += 1
			visitor.lapsLeft -= 1
			if visitor.lapsLeft > 0 then
				goLift(state, report, visitor, false)
			elseif env.cafeLevel > 0 and #state.cafeQueue < Economy.Cafe.QueueSkip then
				enterQueue(visitor, S.CafeQueue, state.cafeQueue)
			else
				skipCafe(visitor)
			end
		elseif stage == S.Cafe then
			local price = VisitorRules.CafePrice(env.cafeLevel)
			earned += price
			report.cocoas += 1
			report.cocoaCents += price
			visitor.satExtra += if env.cafeLevel >= 2 then SAT.CafeServedLevel2 else SAT.CafeServed
			-- Phase 3 (DEC-027 point 2) : 2e tasse selon la beauté du café, même prix, comptée dans les chocolats.
			local second, accumulator = BeautyRules.SecondCupNext(state.secondCupAcc, env.cafeBeauty)
			state.secondCupAcc = accumulator
			if second then
				earned += price
				report.cocoas += 1
				report.cocoaCents += price
				report.secondCups += 1
				setStage(visitor, S.Terrace, Economy.Cafe.SecondCupLingerSeconds)
			else
				setStage(visitor, S.WalkOut, V.WalkOutSeconds)
			end
		elseif stage == S.Terrace then
			setStage(visitor, S.WalkOut, V.WalkOutSeconds)
		elseif stage == S.WalkOut then
			-- Attente au téléski d'un client servi (note de service : moyenne des Notes.WaitWindow derniers).
			table.insert(state.recentWaits, visitor.wait)
			if #state.recentWaits > Economy.Notes.WaitWindow then
				table.remove(state.recentWaits, 1)
			end
			depart(state, report, VisitorRules.Satisfaction(visitor, env), false)
			removeFrom(state.visitors, visitor)
		elseif stage == S.LeaveLost then
			removeFrom(state.visitors, visitor)
		end
	end
	return earned
end

-- Avance la simulation d'UNE seconde et cumule le bilan dans `report`. Station qui ne peut pas tourner
-- (CanRun faux) : aucun visiteur ne bouge, aucune arrivée, aucun revenu (D11) ; l'appelant vide l'état.
function VisitorRules.Step(state: SimState, env: StationEnv, report: StepReport)
	report.steps += 1
	state.tick += 1
	local earned = if VisitorRules.CanRun(env) then runStep(state, env, report) else 0
	report.earned += earned
	state.recentCents[state.recentIndex] = earned
	state.recentIndex = state.recentIndex % INCOME_WINDOW + 1
end

-- ===== Affichage =====

-- Bulle d'un visiteur (GDD §5), calculée par le serveur.
function VisitorRules.BubbleOf(visitor: VisitorRecord, env: StationEnv): number
	local stage = visitor.stage
	if stage == S.LeaveLost then
		return B.NoRental
	elseif stage == S.LiftQueue and visitor.wait > SAT.WaitFreeSeconds then
		return B.TooLong
	elseif stage == S.WalkOut and visitor.noCafe then
		return B.Cold
	elseif
		stage == S.Descent
		and visitor.lapsLeft <= 1
		and VisitorRules.Satisfaction(visitor, env) >= V.HappyBubbleSatisfaction
	then
		return B.GreatSlope
	end
	return B.None
end

local function queueRank(state: SimState, visitor: VisitorRecord): number
	local queue = if visitor.stage == S.LiftQueue
		then state.liftQueue
		elseif visitor.stage == S.RentalQueue then state.rentalQueue
		else state.cafeQueue
	return (table.find(queue, visitor) or 1) - 1
end

-- Visiteurs de l'instantané (ordre d'arrivée). progress : avancement 0..255 d'une étape minutée, rang dans
-- une file sinon ; duration : durée de l'étape minutée (0 pour une file).
function VisitorRules.SnapshotVisitors(state: SimState, env: StationEnv): { SnapshotVisitor }
	local list: { SnapshotVisitor } = {}
	for _, visitor in state.visitors do
		local stage = visitor.stage
		local queued = stage == S.LiftQueue or stage == S.RentalQueue or stage == S.CafeQueue
		local progress = 0
		if queued then
			progress = math.min(255, queueRank(state, visitor))
		elseif visitor.duration > 0 then
			progress = clamp(math.floor(255 * (visitor.duration - visitor.timer) / visitor.duration), 0, 255)
		end
		table.insert(list, {
			id = visitor.id,
			stage = stage,
			progress = progress,
			duration = if queued then 0 else clamp(visitor.duration, 0, 255),
			needsRental = visitor.needsRental,
			bubble = VisitorRules.BubbleOf(visitor, env),
		})
	end
	return list
end

-- Classe d'affichage (GDD §5 : file du téléski d'abord, puis location et café, puis piste ; marche en dernier).
-- Un visiteur reparti faute de location passe avec la location et le café : sa bulle doit se voir.
function VisitorRules.DisplayPriority(stage: number): number
	if stage == S.LiftQueue then
		return 1
	elseif
		stage == S.RentalQueue
		or stage == S.Renting
		or stage == S.CafeQueue
		or stage == S.Cafe
		or stage == S.Terrace
		or stage == S.LeaveLost
	then
		return 2
	elseif stage == S.Lift or stage == S.Descent then
		return 3
	end
	return 4
end

-- Choisit au plus `max` visiteurs à afficher : par classe (DisplayPriority), puis ceux déjà affichés (pas de
-- clignotement), puis le rang dans la file, puis l'identifiant. `shown` : identifiants affichés jusque-là.
function VisitorRules.SelectVisible(
	visitors: { SnapshotVisitor },
	max: number,
	shown: { [number]: boolean }?
): { SnapshotVisitor }
	local sorted = table.clone(visitors)
	table.sort(sorted, function(a: SnapshotVisitor, b: SnapshotVisitor): boolean
		local pa, pb = VisitorRules.DisplayPriority(a.stage), VisitorRules.DisplayPriority(b.stage)
		if pa ~= pb then
			return pa < pb
		end
		local sa = shown ~= nil and shown[a.id] == true
		local sb = shown ~= nil and shown[b.id] == true
		if sa ~= sb then
			return sa
		end
		if a.duration == 0 and b.duration == 0 and a.progress ~= b.progress then
			return a.progress < b.progress
		end
		return a.id < b.id
	end)
	local result: { SnapshotVisitor } = {}
	for index = 1, math.min(max, #sorted) do
		result[index] = sorted[index]
	end
	return result
end

return table.freeze(VisitorRules)
