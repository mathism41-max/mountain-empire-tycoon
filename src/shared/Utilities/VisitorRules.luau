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
-- Alpha, lot 2 (spec §3 A1, Utilities/DomainRules ; RIEN ne change si les champs alpha de l'environnement sont nil) :
-- - plafond env.maxSimulated (80), arrivées x env.attract (attractivité du domaine), forfait env.passPrice (5 € / 8 €) ;
-- - ligne du télésiège (env.chair) : file ChairQueue, un siège de Chair.Capacity places toutes les IntervalSeconds,
--   montée longueur / SpeedMps, descente de SA piste (ChairDescent, usure de env.chair.snow, report.chairDescents) ;
-- - à chaque passage en gare, le skieur prend la ligne à la plus courte attente estimée (ChooseLine, égalité : le
--   télésiège) ; une ligne qui disparaît renvoie ses skieurs vers l'autre ;
-- - bonus de piste de la satisfaction = longueur MOYENNE des pistes réellement descendues (identique au prototype
--   avec une seule piste).
-- Refonte B2 (DEC-042, DEC-046, mode « guichet » : env.counter présent ; RIEN ne change sans lui) :
-- - arrivées = env.counter.arrivalsPerMinute (calcul serveur : base × pastilles × arbre × attractivité), en pause
--   quand la file atteint env.counter.pauseAt (avant la 1re embauche : les clients attendent au parking) ;
-- - après la marche, file du GUICHET (TicketQueue) au lieu de la location et de la gare : le client paie forfait +
--   location (s'il en a besoin) en UNE fois quand il est encaissé, par un employé (env.counter.staffPerMinute,
--   crédit fractionnaire) ou par le joueur (ServeTicket, Remote CounterServe) ; × env.counter.spendMultiplier (Fête) ;
-- - patience env.counter.patienceSeconds (0 = infinie) : à zéro, le client repart SANS PAYER (bulle CounterLeft) ;
-- - au-delà du plafond simulé, les arrivées deviennent des clients AGRÉGÉS (ghost) : ils font la queue et paient
--   comme les autres, ne sont jamais répliqués ni simulés sur les pistes, et restent « présents »
--   ghostStaySeconds secondes (coût fixe : un anneau de compteurs) ; ils n'achètent pas de chocolat et ne changent
--   pas la réputation (limite assumée, à mesurer par le QA) ;
-- - U0-A (2026-12-09, test du créateur : « les skieurs de la Fête ne passent pas devant le guichet ») : station
--   pleine (plafond simulé atteint, cas courant en fin de partie), TOUTES les arrivées étaient des agrégés INVISIBLES
--   posés directement dans la file : plus aucun figurant ne marchait jusqu'au guichet. Désormais un agrégé est d'abord
--   un MARCHEUR visible (dans `visitors`, `ghost = true`) : il marche (WalkIn), fait la queue au guichet, paie, puis
--   devient agrégé ; au-delà de CounterWalkersMax marcheurs à la fois seulement, l'arrivée reste invisible (ancien
--   chemin, filet de sécurité réseau). Recettes et réputation identiques à l'agrégé (aucune nouvelle source d'argent,
--   D11) ; seul changement : le marcheur entre dans la file après sa marche, comme un client simulé ;
-- - téléski : capacité env.counter.liftPerMinute (pastilles « Téléski », cadence non entière : crédit de perches).
-- - B6 (CONSTRUCTION_ENCADREE §5.5) : petits endroits construits (env.counter.smallSpots) : achats déterministes à
--   l'encaissement (SmallSpotSales), ajoutés au paiement ; comptés par genre dans report.smallSales.
-- Village de montagne (DEC-062, docs/design/VILLAGE.md §5 ; RIEN ne change si env.village est nil) :
-- - taux d'arrivée (guichet et prototype) × (1 + env.village.arrivalsPct / 100) (VillageArrivalFactor) × le facteur des
--   étoiles 4 et 5 (StarArrivalFactor(state.stars), DEC-068 : 1,01 puis 1,03) ;
-- - commerces du village (env.village.shops) : même règle déterministe que les petits endroits, au même encaissement,
--   × Fête (VillageShopSales) ; comptés dans report.villageSales / villageCents ;
-- - satisfaction + env.village.satisfaction (VillageSatisfaction), plafond 0..100 inchangé. La beauté du village passe
--   par env.stationBeauty (BeautyService, BeautyRules.WithVillage).
-- Contenu V1, lot V1-2 (école de ski, DEC-066 point 1, CONTENU_V1 §3.2 ; RIEN ne change si env.school est nil) :
-- - à chaque client ENCAISSÉ (simulé ou agrégé), part env.school.share ajoutée à state.studentAcc ; dès 1, il devient
--   ÉLÈVE si le tapis a de la place : crédit de places (studentsPerMinute / 60 par pas, au plus 1) ET moins de
--   ⌊studentsPerMinute⌋ élèves sur les 60 derniers pas (anneau) : élèves = min(capacité, part × clients), jamais plus
--   que la capacité sur une minute. Sans place, la part n'est pas mise de côté (plafonnée à 1) ;
-- - l'élève paie comme les autres (forfait, location, petits endroits, village) + le cours env.school.lessonCents ×
--   Fête, puis va au terrain des débutants : ni téléski ni télésiège. Il reste présent comme un client agrégé
--   (ghostStaySeconds) et n'est plus simulé : aucun effet sur la réputation (limite assumée, comme les agrégés) ;
-- - report.students, report.lessonCents ; StudentsRecent (affichage du nombre d'élèves de la dernière minute).
-- Arbre v2, lot 1 (DEC-074, DEC-080 ; ARBRE_COMPETENCES_XP v2 §2.3, §2.3 bis ; champs nil = RIEN ne change) :
-- - navette (counter.shuttlePerMinute, portée "Shuttle") : groupes d'au moins Shuttle.MinGroup, au plus un passage par
--   Shuttle.IntervalSeconds ; car du week-end (counter.weekendBus) : WeekendBus.Skiers en plus par IntervalSeconds ;
--   car d'Émile (AddGroup « emprunté », service) : repris sur les arrivées suivantes (arrivalDebt, 0 en moyenne) ;
--   groupes annoncés dans report.groups ; nocturne : flux et navette × counter.arrivalFactor ;
-- - files partagées (env.sharedQueues), capacité du télésiège × env.chairCapacityFactor (crédit de places) ;
-- - café : prix × env.cafePriceFactor, env.cafeServeAtOnce clients à la fois ; serveur dans les files
--   (env.queueSales : une commande au plus par visite, au plus maxPerMinute sur 60 pas) ; à l'encaissement, part de la
--   buvette et pack de l'arbre (TreeExtras, même règle déterministe que les petits endroits) ;
-- - satisfaction + env.treeSatisfaction, attente sans malus + env.liftPatience ; usure × env.snowWearFactor, plancher
--   env.snowFloor (neige de culture). Aucune nouvelle source d'argent : tout passe par des clients qui paient (D11).
-- DEC-087 (paliers de beauté, BEAUTE_QUI_RAPPORTE §2.2 ; RIEN ne change si env.beautyTiers est nil) : à l'encaissement,
--   achats « en plus » par lieu (BeautyExtras : petits endroits, skis de test, chocolat, commerces du village à tour de
--   rôle), même règle déterministe que les petits endroits, × Fête ; comptés dans report.beautySales / beautyCents.
-- DEC-163 (part automatique au guichet, NOUVEAU_DEBUT_ECONOMIE §13.1 ; RIEN ne change si env.counter.autoShare est nil) :
-- - un client qui ARRIVE dans la file du guichet verse tout de suite AutoPaid = ⌊autoShare × TicketPrice + 0,5⌋
--   (recette du pas, donc crédit « Customer » et gains par minute) ; l'encaissement (joueur ou employé) verse
--   max(0, recette − AutoPaid), extras compris ; un client reparti sans être servi garde sa part (rien n'est décompté) ;
-- - avant la 1re embauche (env.counter.queueCap, pauseAt nil) : plus de pause des arrivées ; quand la file dépasse
--   queueCap, le plus ancien part skier comme un client servi (satisfaction normale, ni LostVisitor ni counterLeft),
--   sans verser de reste (report.autoLeft).
-- Retour sur sa station (demande du créateur, 2026-12-12 : « quand on revient, les skieurs retombent à 0 ») :
-- - ShouldWarmStart : seulement un profil qui a déjà accueilli des skieurs (stats.skiersWelcomed > 0), dans les
--   WarmStartWindow premières secondes de la session ; un nouveau profil démarre vide, comme avant ;
-- - WarmStart : la station déjà ouverte démarre PEUPLÉE comme en régime établi : WarmStartSteps pas de la VRAIE
--   simulation (mêmes règles, mêmes plafonds MaxSimulated et CounterWalkersMax) sur une copie de l'environnement
--   (neige copiée, remontées en marche, guichet tenu si personne n'est embauché), bilan JETÉ : aucun argent, aucune
--   statistique, réputation, étoiles, dette du car d'Émile et groupes en attente remis comme avant. Ne restent que
--   les clients qui ont DÉJÀ payé leur forfait (file des remontées, remontées, pistes, café, terrasse, sortie) et les
--   clients agrégés présents ; marcheurs, file du guichet, location et demi-tours sont retirés (le guichet démarre
--   vide). Les gains par minute (recentCents) gardent les 60 derniers pas du réchauffage : débit plausible tout de
--   suite, sans rien créditer (affichage seulement). Les dépenses à venir (café, bar, terrasse) sont payées
--   normalement ; le forfait, jamais une 2e fois.
-- Montants en CENTIMES entiers (Config/Economy).

local BeautyRules = require(script.Parent.BeautyRules)
local Economy = require(script.Parent.Parent.Config.Economy)
local EconomyAlpha = require(script.Parent.Parent.Config.EconomyAlpha)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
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
local CHAIR = EconomyAlpha.Chair

local INCOME_WINDOW = 60 -- pas (secondes simulées) du revenu « par minute »
local GHOST_RING = 600 -- secondes couvertes par l'anneau des clients agrégés (présence <= 599 s)
local DEFAULT_GHOST_STAY = 270 -- étude §4.3 c : « présents » = servis dans les 4,5 dernières minutes
local MAX_VISITOR_ID = 65535 -- identifiants sur 2 octets dans l'instantané
local EPSILON = 1e-9
-- U0-A : agrégés visibles (marche + file du guichet) en même temps au plus, au-delà du plafond simulé. Instantané au
-- pire cas : 13 + 6 × (80 + 20) = 613 octets < VisitorCodec.MaxBytes (900) ; testé par U0Guichet.spec.
local COUNTER_WALKERS_MAX = 20
-- Arbre v2 (DEC-074) : groupes (navette, cars) : au plus GROUP_MAX skieurs par groupe, GROUP_PENDING_MAX en attente
-- (arrivées en pause), GROUP_RELEASE_PER_STEP livrés par pas ; files partagées : SHARED_MOVES_MAX skieurs par pas.
local GROUP_MAX = 40
local GROUP_PENDING_MAX = 60
local GROUP_RELEASE_PER_STEP = 30
local SHARED_MOVES_MAX = 4
local SIGNATURE_RULES = EconomyProgression.Tree.SignatureRules
-- Retour sur sa station (2026-12-12) : pas de réchauffage (6 min : plus que la présence des agrégés, 270 s, et que le
-- séjour d'un skieur simulé sur une station courante), au plus WARM_START_MAX_STEPS ; fenêtre après l'arrivée du
-- joueur (reconstruction de la station au chargement) ; débit du guichet tenu pendant le réchauffage quand personne
-- n'est embauché (le joueur encaisse lui-même en jeu).
local WARM_START_STEPS = 360
local WARM_START_MAX_STEPS = 600
local WARM_START_WINDOW = 120
local WARM_STAFF_PER_MINUTE = 600

local VisitorRules = {}

VisitorRules.IncomeWindow = INCOME_WINDOW
VisitorRules.CounterWalkersMax = COUNTER_WALKERS_MAX
VisitorRules.WarmStartSteps = WARM_START_STEPS
VisitorRules.WarmStartWindow = WARM_START_WINDOW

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
-- DEC-181 (2026-12-15) : arrivées (`flow` au fil de l'eau, `all` = flow + navettes) ramenées au débit du guichet
-- `counterRate` (clients/min) : la part au-delà ne vient pas. Les navettes perdent leur part au prorata. Débit nul ou
-- invalide : rien ne change (guichet pas encore tenu). Renvoie (flow, all), jamais négatifs.
function VisitorRules.CapArrivalsToCounter(flow: number, all: number, counterRate: number): (number, number)
	if not (counterRate == counterRate and counterRate > 0 and counterRate < math.huge) then
		return flow, all
	end
	if all <= counterRate or all <= 0 then
		return flow, all
	end
	local scale = counterRate / all
	return math.max(0, flow * scale), counterRate
end

-- DEC-181 : revenu « par minute » AFFICHÉ, lissé. Une hausse passe tout de suite ; une baisse ne fait descendre
-- l'affichage que de SmoothDropPerSecond par seconde au plus (une vraie baisse durable passe en une minute ou deux, le
-- tremblement d'un client à l'autre ne se voit plus). `previous` nil ou invalide : `raw`. Jamais négatif.
VisitorRules.SmoothDropPerSecond = 0.005
function VisitorRules.SmoothedIncome(previous: number?, raw: number, dtSeconds: number): number
	local value = if raw == raw and raw > 0 then raw else 0
	if previous == nil or previous ~= previous or previous <= value or previous == math.huge then
		return value
	end
	local dt = if dtSeconds == dtSeconds and dtSeconds > 0 then math.min(dtSeconds, 3600) else 0
	return math.max(value, previous * (1 - VisitorRules.SmoothDropPerSecond) ^ dt)
end

function VisitorRules.ArrivalsPerMinute(reputation: number): number
	return V.ArrivalBasePerMinute + V.ArrivalPerReputation * reputation
end

-- Motif déterministe « 1 visiteur sur 2 arrive sans matériel » (NoGearShare) : le n-ième arrivé a besoin d'une
-- location si floor(n x part) augmente (part 0,5 : les visiteurs 2, 4, 6…).
function VisitorRules.NeedsRental(arrivalNumber: number): boolean
	return math.floor(arrivalNumber * V.NoGearShare + EPSILON)
		> math.floor((arrivalNumber - 1) * V.NoGearShare + EPSILON)
end

-- Nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §6) : sans location et avec `env.equippedBeforeRental`, le client arrive
-- équipé (forfait seul) ; sinon la règle « 1 sur 2 sans matériel » (NeedsRental) comme aujourd'hui.
function VisitorRules.NeedsRentalAt(arrivalNumber: number, env: StationEnv): boolean
	if env.equippedBeforeRental == true and env.rentalLevel <= 0 then
		return false
	end
	return VisitorRules.NeedsRental(arrivalNumber)
end

function VisitorRules.LiftInterval(level: number): number
	return if level >= 2 then LIFT.Level2IntervalSeconds else LIFT.IntervalSeconds
end

function VisitorRules.LiftRideSeconds(lengthMeters: number): number
	return math.max(1, math.ceil(lengthMeters / LIFT.SpeedMps - EPSILON))
end

-- Alpha, lot 2 : montée du télésiège (longueur / Chair.SpeedMps, arrondie à la seconde supérieure).
function VisitorRules.ChairRideSeconds(lengthMeters: number): number
	return math.max(1, math.ceil(lengthMeters / CHAIR.SpeedMps - EPSILON))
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

-- Longueur de piste de la satisfaction. Une seule ligne (prototype, ou alpha sans télésiège) : la piste du téléski,
-- comme avant. Avec le télésiège (lot 2) : moyenne des pistes descendues par ce skieur ; avant sa première descente,
-- la piste du téléski (ou, sans elle, celle du télésiège).
function VisitorRules.SkiedLength(visitor: VisitorRecord, env: StationEnv): number
	local chair = env.chair
	if chair == nil then
		return env.slopeLengthMeters
	end
	local runs = visitor.runs or 0
	if runs > 0 then
		return (visitor.skiedMeters or 0) / runs
	end
	return if env.slopeLengthMeters > 0 then env.slopeLengthMeters else chair.slopeLengthMeters
end

-- Satisfaction (0..100) d'un visiteur qui repart normalement (GDD §5, §10.3) :
-- Base + piste + Beauté + Neige - attente + bonus acquis (café, location niv. 2, pas de café).
-- Arbre v2 (DEC-074) : `env.liftPatience` secondes d'attente en plus sans malus (patience dans les files : arbre et Gare
-- chauffée), satisfaction de l'arbre `env.treeSatisfaction` (déjà plafonnée à 6 par SkillTreeRules).
function VisitorRules.Satisfaction(visitor: VisitorRecord, env: StationEnv): number
	local value = SAT.Base
		+ VisitorRules.SlopeBonus(VisitorRules.SkiedLength(visitor, env))
		+ VisitorRules.BeautyBonus(env)
		+ VisitorRules.SnowBonus(env)
		- VisitorRules.WaitMalus(math.max(0, visitor.wait - VisitorRules.Positive(env.liftPatience)))
		+ visitor.satExtra
		+ VisitorRules.VillageSatisfaction(env)
		+ VisitorRules.LiftLevelSatisfaction(env)
		+ VisitorRules.Positive(env.treeSatisfaction)
	return clamp(value, 0, 100)
end

-- Valeur optionnelle de l'environnement : nil, NaN ou négative -> 0.
function VisitorRules.Positive(value: number?): number
	if value == nil or value ~= value or value <= 0 or value == math.huge then
		return 0
	end
	return value
end

-- Facteur optionnel (multiplicateur) : nil, NaN, <= 0 ou infini -> 1.
local function factorOf(value: number?): number
	if value == nil or value ~= value or value <= 0 or value == math.huge then
		return 1
	end
	return value
end

-- DEC-064 : satisfaction en plus des niveaux 3 et 4 du téléski (env.liftSatisfaction, posé par VisitorService) ; 0 sinon.
function VisitorRules.LiftLevelSatisfaction(env: StationEnv): number
	local value = env.liftSatisfaction
	if value == nil or value ~= value or value <= 0 then
		return 0
	end
	return value
end

-- Village (§5.3) : satisfaction en plus (patinoire, kiosque, bar de glace : +4 au plus), dans le même plafond 0..100
-- que les autres sources ; 0 sans village.
function VisitorRules.VillageSatisfaction(env: StationEnv): number
	local village = env.village
	local value = if village then village.satisfaction else 0
	if value == nil or value ~= value or value <= 0 then
		return 0
	end
	return value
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
		chairQueue = {},
		chairClock = 0,
		ticketQueue = {},
		staffAcc = 0,
		liftCredit = 0,
		ghostRing = table.create(GHOST_RING, 0),
		ghostPresent = 0,
		smallCredit = {},
		studentAcc = 0,
		studentCredit = 0,
		studentRing = table.create(INCOME_WINDOW, 0),
		studentRecent = 0,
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
		chairDescents = 0,
		servedStaff = 0,
		staffCents = 0,
		counterLeft = 0,
		ghosts = 0,
		smallSales = {},
		smallCents = 0,
		villageSales = {},
		villageCents = 0,
		beautySales = {},
		beautyCents = {},
		students = 0,
		lessonCents = 0,
		barSales = 0,
		barCents = 0,
		groups = {},
		queueSales = 0,
		queueSaleCents = 0,
		packs = 0,
		packCents = 0,
		autoCents = 0,
		autoLeft = 0,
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

-- Ligne du téléski utilisable (téléski et sa piste mesurés) ; ligne du télésiège (lot 2).
local function tbarRunnable(env: StationEnv): boolean
	return env.liftLevel > 0 and env.liftLengthMeters > 0 and env.slopeLengthMeters > 0
end

local function chairRunnable(env: StationEnv): boolean
	local chair = env.chair
	return chair ~= nil and chair.lengthMeters > 0 and chair.slopeLengthMeters > 0
end

-- La simulation tourne seulement station ouverte, avec au moins une ligne (remontée et piste mesurées) : une
-- ouverture forcée en Studio sans piste ni remontée ne fait venir personne.
-- Nouveau début, lot 4 : `liftClosed` (téléski pas encore accordé) : la station accueille aussi (arrivées, guichet,
-- café), les skieurs servis attendent à la gare aval (ChooseLine, Step).
function VisitorRules.CanRun(env: StationEnv): boolean
	return (env.open and (tbarRunnable(env) or chairRunnable(env))) or env.liftClosed == true
end

-- Attentes estimées (secondes) avant de monter : file x intervalle, plus l'horloge en cours.
function VisitorRules.TBarWait(state: SimState, env: StationEnv): number
	return #state.liftQueue * VisitorRules.LiftInterval(env.liftLevel) + state.liftClock
end

function VisitorRules.ChairWait(state: SimState): number
	return math.floor(#state.chairQueue / CHAIR.Capacity) * CHAIR.IntervalSeconds + state.chairClock
end

-- Ligne choisie par un skieur en gare (déterministe) : la plus courte attente estimée, égalité au télésiège ; nil si
-- aucune ligne n'est utilisable.
function VisitorRules.ChooseLine(state: SimState, env: StationEnv): ("TBar" | "Chair")?
	local tbar, chair = tbarRunnable(env), chairRunnable(env)
	if env.liftClosed == true and not tbar and not chair then
		return "TBar" -- lot 4 : file à la gare aval du téléski qui va ouvrir
	end
	if tbar and chair then
		return if VisitorRules.ChairWait(state) <= VisitorRules.TBarWait(state, env) then "Chair" else "TBar"
	elseif chair then
		return "Chair"
	elseif tbar then
		return "TBar"
	end
	return nil
end

-- Gains de la station (centimes) des IncomeWindow derniers pas : « €/min » affiché. DEC-162 : au guichet, un client
-- compte dès son arrivée (argent en attente d'encaissement compris), une seule fois ; encaisser ne change rien.
-- DEC-163 (part automatique) : seul l'argent VERSÉ compte : la part à l'arrivée, puis le reste à l'encaissement.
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

-- U0-A : un agrégé repart sans payer (faute de location ou de patience) : aucun effet sur la réputation (comme
-- avant). Un marcheur visible fait demi-tour (LeaveLost, bulle) puis quitte `visitors` ; un invisible disparaît.
local function ghostLeaves(state: SimState, report: StepReport, visitor: VisitorRecord, leftCounter: boolean)
	if not leftCounter then
		report.lost += 1
	end
	if table.find(state.visitors, visitor) ~= nil then
		visitor.leftCounter = leftCounter
		setStage(visitor, S.LeaveLost, V.WalkOutSeconds)
	end
end

local function skipCafe(visitor: VisitorRecord)
	visitor.satExtra += SAT.NoCafe
	visitor.noCafe = true
	setStage(visitor, S.WalkOut, V.WalkOutSeconds)
end

-- Vers la file de la ligne choisie (téléski au prototype) ; forfait payé au premier passage en gare (forfait domaine
-- env.passPrice en alpha). Renvoie les centimes encaissés.
local function goLift(
	state: SimState,
	env: StationEnv,
	report: StepReport,
	visitor: VisitorRecord,
	first: boolean
): number
	if VisitorRules.ChooseLine(state, env) == "Chair" then
		enterQueue(visitor, S.ChairQueue, state.chairQueue)
	else
		enterQueue(visitor, S.LiftQueue, state.liftQueue)
	end
	if first and env.counter == nil then
		report.passes += 1
		return env.passPrice or PRICES.LiftPass
	end
	return 0
end

-- Lot 2 : une ligne disparue (remontée démolie, piste retirée) renvoie ses skieurs vers l'autre : file et montée
-- -> file de l'autre ligne (attente gardée), descente -> descente de l'autre piste (temps restant gardé).
local function hasStage(state: SimState, a: number, b: number, c: number): boolean
	for _, visitor in state.visitors do
		local stage = visitor.stage
		if stage == a or stage == b or stage == c then
			return true
		end
	end
	return false
end

local function rerouteLines(state: SimState, env: StationEnv, report: StepReport)
	if not chairRunnable(env) and hasStage(state, S.ChairQueue, S.Chair, S.ChairDescent) then
		for _, visitor in table.clone(state.visitors) do
			if visitor.stage == S.ChairQueue or visitor.stage == S.Chair then
				goLift(state, env, report, visitor, false)
			elseif visitor.stage == S.ChairDescent then
				visitor.stage = S.Descent
			end
		end
		table.clear(state.chairQueue)
		state.chairClock = 0
	end
	if not tbarRunnable(env) and chairRunnable(env) and hasStage(state, S.LiftQueue, S.Lift, S.Descent) then
		for _, visitor in table.clone(state.visitors) do
			if visitor.stage == S.LiftQueue or visitor.stage == S.Lift then
				removeFrom(state.liftQueue, visitor)
				goLift(state, env, report, visitor, false)
			elseif visitor.stage == S.Descent then
				visitor.stage = S.ChairDescent
			end
		end
		table.clear(state.liftQueue)
	end
end

-- ===== Gains par minute (DEC-162, 2026-12-12) =====
-- Au guichet, le client compte dans les gains dès qu'il y ARRIVE (forfait + location, × Fête : argent en attente
-- d'encaissement), qu'il soit encaissé à la main, par un employé, ou pas encore. À l'encaissement, seule la part pas
-- encore comptée (petits endroits, commerces, cours…) s'ajoute : jamais deux fois. Reparti sans payer : retiré, si
-- son comptage est encore dans la fenêtre. N'est appelé que pendant un pas (Step).
local function countAtCounter(state: SimState, env: StationEnv, visitor: VisitorRecord)
	local cents = VisitorRules.TicketPrice(env, visitor.needsRental)
	visitor.incomeCents = cents
	visitor.incomeTick = state.tick
	visitor.incomeSlot = state.recentIndex
	state.incomeShift = (state.incomeShift or 0) + cents
end

local function uncountAtCounter(state: SimState, visitor: VisitorRecord)
	local cents, at, slot = visitor.incomeCents, visitor.incomeTick, visitor.incomeSlot
	visitor.incomeCents = nil
	if cents == nil or at == nil or slot == nil or cents <= 0 then
		return
	end
	local age = state.tick - at
	if age == 0 then
		state.incomeShift = (state.incomeShift or 0) - cents
	elseif age > 0 and age < INCOME_WINDOW and state.recentCents[slot] ~= nil then
		state.recentCents[slot] = math.max(0, state.recentCents[slot] - cents)
	end
end

-- ===== DEC-163 : part automatique au guichet =====

-- Part automatique VALIDE de l'environnement (nombre dans [0, 1]) ; nil = comportement d'avant.
local function autoShareOf(env: StationEnv): number?
	local counter = env.counter
	local share = if counter then counter.autoShare else nil
	if typeof(share) ~= "number" or share ~= share or share < 0 or share > 1 then
		return nil
	end
	return share
end

-- Part automatique d'un client qui arrive au guichet (centimes) : ⌊autoShare × TicketPrice + 0,5⌋ (× coup de pouce et
-- Fête par spendMultiplier) ; 0 sans part automatique.
function VisitorRules.AutoPaid(env: StationEnv, needsRental: boolean): number
	local share = autoShareOf(env)
	if share == nil then
		return 0
	end
	return math.max(0, math.floor(share * VisitorRules.TicketPrice(env, needsRental) + 0.5))
end

-- Client qui quitte la file du guichet APRÈS avoir payé (encaissé, ou parti skier avec sa part automatique) : présence
-- agrégée (agrégé ou élève), sinon file de la ligne choisie ; sans ligne (remontée démolie), il repart sans skier.
local function leaveCounterPaid(
	state: SimState,
	env: StationEnv,
	report: StepReport,
	visitor: VisitorRecord,
	aggregated: boolean
)
	if aggregated then
		-- U0-A : un marcheur agrégé visible quitte aussi `visitors` ici (sans effet pour un agrégé invisible).
		removeFrom(state.visitors, visitor)
		local counter = env.counter
		local stay = math.clamp(
			math.floor(if counter and counter.ghostStaySeconds then counter.ghostStaySeconds else DEFAULT_GHOST_STAY),
			1,
			GHOST_RING - 1
		)
		local slot = (state.tick + stay) % GHOST_RING + 1
		state.ghostRing[slot] += 1
		state.ghostPresent += 1
	elseif VisitorRules.ChooseLine(state, env) ~= nil then
		goLift(state, env, report, visitor, false)
	else
		setStage(visitor, S.WalkOut, V.WalkOutSeconds)
	end
end

-- Avant la 1re embauche (queueCap) : tant que la file dépasse le plafond, le plus ancien part skier avec sa seule part
-- automatique, comme un client servi (aucun reste, ni LostVisitor ni counterLeft). Sans part automatique : rien.
local function capCounterQueue(state: SimState, env: StationEnv, report: StepReport)
	local counter = env.counter
	local cap = if counter then counter.queueCap else nil
	if cap == nil or cap ~= cap or autoShareOf(env) == nil then
		return
	end
	local limit = math.max(1, math.floor(cap))
	while #state.ticketQueue > limit do
		local visitor = table.remove(state.ticketQueue, 1) :: VisitorRecord
		uncountAtCounter(state, visitor) -- compté « en attente » (sans part) : il n'a rien versé, il ne compte plus
		visitor.autoPaid = nil
		report.autoLeft = (report.autoLeft or 0) + 1
		leaveCounterPaid(state, env, report, visitor, visitor.ghost == true)
	end
end

-- Client qui vient d'entrer dans la file du guichet (déjà inséré). Sans part automatique : compté dans les gains par
-- minute comme argent en attente (DEC-162). Avec : il verse sa part tout de suite (renvoyée : à ajouter à la recette du
-- pas, crédit « Customer »), puis la file est plafonnée (queueCap). N'est appelé que pendant un pas (Step).
local function enterCounter(state: SimState, env: StationEnv, report: StepReport, visitor: VisitorRecord): number
	if autoShareOf(env) == nil then
		countAtCounter(state, env, visitor)
		return 0
	end
	local auto = VisitorRules.AutoPaid(env, visitor.needsRental)
	visitor.autoPaid = auto
	report.autoCents = (report.autoCents or 0) + auto
	capCounterQueue(state, env, report)
	return auto
end

-- Location ou café démoli pendant que des visiteurs y attendent : la location perdue fait repartir ses clients
-- (comme sans location) ; le café perdu les fait repartir sans chocolat.
local function handleRemovedServices(state: SimState, env: StationEnv, report: StepReport)
	-- Refonte : location démolie pendant que des clients qui en ont besoin attendent au guichet : ils repartent.
	if env.rentalLevel <= 0 and #state.ticketQueue > 0 then
		for _, visitor in table.clone(state.ticketQueue) do
			if visitor.needsRental then
				removeFrom(state.ticketQueue, visitor)
				uncountAtCounter(state, visitor)
				if visitor.ghost then
					ghostLeaves(state, report, visitor, false)
				else
					leaveLost(state, report, visitor)
				end
			end
		end
	end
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

-- Fin d'une descente (téléski ou télésiège) : usure de la neige de la piste, mètres skiés, puis nouveau tour, café
-- ou départ.
local function finishDescent(
	state: SimState,
	env: StationEnv,
	report: StepReport,
	visitor: VisitorRecord,
	onChair: boolean
)
	local chair = env.chair
	-- Phase 3 : chaque descente use la neige de tous les tronçons (copie de travail de la piste descendue).
	-- Arbre v2 : usure × (1 − SnowWear), plancher de la neige de culture (PIS_SA).
	local wear = factorOf(env.snowWearFactor)
	if onChair and chair then
		SnowRules.WearInPlace(chair.snow, wear, env.snowFloor)
		report.chairDescents += 1
		visitor.skiedMeters = (visitor.skiedMeters or 0) + chair.slopeLengthMeters
	else
		SnowRules.WearInPlace(env.snow, wear, env.snowFloor)
		visitor.skiedMeters = (visitor.skiedMeters or 0) + env.slopeLengthMeters
	end
	visitor.runs = (visitor.runs or 0) + 1
	report.descents += 1
	visitor.lapsLeft -= 1
	if visitor.lapsLeft > 0 then
		goLift(state, env, report, visitor, false)
	elseif env.cafeLevel > 0 and #state.cafeQueue < Economy.Cafe.QueueSkip then
		enterQueue(visitor, S.CafeQueue, state.cafeQueue)
	else
		skipCafe(visitor)
	end
end

-- ===== Refonte B2 : guichet =====

-- Prix payé à l'encaissement : forfait (domaine en alpha) + location si le client en a besoin, × Fête.
function VisitorRules.TicketPrice(env: StationEnv, needsRental: boolean): number
	local counter = env.counter
	local pass = env.passPrice or PRICES.LiftPass
	local rental = if needsRental then (if counter then counter.rentalPrice else PRICES.Rental) else 0
	local multiplier = if counter then counter.spendMultiplier else 1
	return math.floor((pass + rental) * multiplier + 0.5)
end

-- Débit d'arrivées affiché (skieurs/min, au dixième) : flux + navette (moyenne) × village × étoiles, et × nocturne
-- (counter.arrivalFactor) si `withNight`. 0 sans guichet. Lu par VisitorService (attribut ArrivalsPerMinute).
function VisitorRules.ArrivalsShown(env: StationEnv, stars: number, withNight: boolean): number
	local counter = env.counter
	if counter == nil then
		return 0
	end
	local night = if withNight then factorOf(counter.arrivalFactor) else 1
	local raw = (VisitorRules.Positive(counter.arrivalsPerMinute) + VisitorRules.Positive(counter.shuttlePerMinute))
		* night
		* VisitorRules.VillageArrivalFactor(env)
		* VisitorRules.StarArrivalFactor(stars)
	if raw ~= raw or raw == math.huge then
		return 0
	end
	return math.round(raw * 10) / 10
end

-- Message « Nouveau : x skieurs/min » (correctif du 2026-12-09) : seulement si le débit SANS la nocturne monte (la nuit
-- qui tombe avec PIS_SB n'est pas une nouveauté ; le toast « Nocturne ! » s'en charge) et jamais au premier calcul.
function VisitorRules.ShouldAnnounceArrivals(previousBaseline: number, baseline: number): boolean
	return previousBaseline > 0 and baseline > previousBaseline + 1e-6
end

-- SER_SB « Service en terrasse » (2026-12-09, ARBRE §2.3 bis, « même chance qu'à la buvette ») : chance de commander
-- dans une file = part de base (Config TerraceService.BaseSharePoints : comptoir 40 + poêle 5) + pastilles de la SEULE
-- ligne Cafe/Terrace achetées (`steps` premières valeurs de `perStep`) + arbre BarShare, bornée à [0, 100].
function VisitorRules.TerraceSharePoints(base: number, steps: number, perStep: { number }, barShare: number): number
	local total = VisitorRules.Positive(base) + VisitorRules.Positive(barShare)
	local bought = math.clamp(math.floor(VisitorRules.Positive(steps)), 0, #perStep)
	for index = 1, bought do
		total += VisitorRules.Positive(perStep[index])
	end
	return math.clamp(total, 0, 100)
end

-- B6 (§5.5) : recette d'UN achat au petit endroit `kind` (prix × Fête, arrondi au centime) ; 0 s'il n'est pas construit.
function VisitorRules.SmallSaleCents(env: StationEnv, kind: string): number
	local counter = env.counter
	local spots = if counter then counter.smallSpots else nil
	if counter == nil or spots == nil then
		return 0
	end
	for _, spot in spots do
		if spot.kind == kind then
			return math.max(0, math.floor(spot.priceCents * counter.spendMultiplier + 0.5))
		end
	end
	return 0
end

-- B6 (CONSTRUCTION_ENCADREE §5.5) : achats aux petits endroits d'un client ENCAISSÉ (simulé ou agrégé). Chaque petit
-- endroit construit ajoute part / 100 à l'accumulateur de son genre ; dès 1, le client achète (accumulateur − 1) :
-- aucun hasard, exactement ⌊N × part⌋ achats sur N clients. Recette = prix × Fête, arrondie au centime. Un genre
-- présent deux fois (profil corrompu) ne compte qu'une fois. Renvoie les centimes à ajouter au paiement.
function VisitorRules.SmallSpotSales(state: SimState, env: StationEnv, report: StepReport): number
	local counter = env.counter
	local spots = if counter then counter.smallSpots else nil
	if counter == nil or spots == nil or #spots == 0 then
		return 0
	end
	local total = 0
	local seen: { [string]: boolean } = {}
	for _, spot in spots do
		local share = spot.sharePoints
		if not seen[spot.kind] and share == share then
			seen[spot.kind] = true
			local credit = (state.smallCredit[spot.kind] or 0) + clamp(share, 0, 100) / 100
			if credit >= 1 - EPSILON then
				credit -= 1
				local cents = VisitorRules.SmallSaleCents(env, spot.kind)
				total += cents
				report.smallSales[spot.kind] = (report.smallSales[spot.kind] or 0) + 1
			end
			state.smallCredit[spot.kind] = math.max(0, credit)
		end
	end
	report.smallCents += total
	return total
end

-- Village (§5.2) : achats aux commerces du village d'un client ENCAISSÉ, même règle que SmallSpotSales (accumulateur
-- par genre dans state.smallCredit, genres « Village<bâtiment> » jamais partagés avec un petit endroit ; exactement
-- ⌊N × part⌋ achats sur N clients) ; recette = prix × Fête (env.counter.spendMultiplier, 1 sans guichet), arrondie
-- au centime. Renvoie les centimes à ajouter au paiement.
function VisitorRules.VillageShopSales(state: SimState, env: StationEnv, report: StepReport): number
	local village = env.village
	local shops = if village then village.shops else nil
	if shops == nil or #shops == 0 then
		return 0
	end
	local counter = env.counter
	local multiplier = if counter then counter.spendMultiplier else 1
	local total = 0
	local seen: { [string]: boolean } = {}
	for _, shop in shops do
		local share = shop.sharePoints
		if not seen[shop.kind] and share == share then
			seen[shop.kind] = true
			local credit = (state.smallCredit[shop.kind] or 0) + clamp(share, 0, 100) / 100
			if credit >= 1 - EPSILON then
				credit -= 1
				total += math.max(0, math.floor(shop.priceCents * multiplier + 0.5))
				report.villageSales[shop.kind] = (report.villageSales[shop.kind] or 0) + 1
			end
			state.smallCredit[shop.kind] = math.max(0, credit)
		end
	end
	report.villageCents += total
	return total
end

-- Village (§5.1) : facteur du taux d'arrivée, 1 + arrivalsPct / 100 (1 sans village ; jamais moins de 1).
-- Lot V1-4 : × (1 + env.hotel.arrivalsPct / 100) en plus (+ 4 % avec l'hôtel ouvert), même garde-fou.
function VisitorRules.VillageArrivalFactor(env: StationEnv): number
	local village = env.village
	local pct = if village then village.arrivalsPct else 0
	local factor = if pct ~= pct or pct <= 0 then 1 else 1 + pct / 100
	local hotel = env.hotel
	local hotelPct = if hotel then hotel.arrivalsPct else 0
	if hotelPct ~= hotelPct or hotelPct <= 0 then
		return factor
	end
	return factor * (1 + hotelPct / 100)
end

-- DEC-068 (VILLAGE_V2_ETOILES §1.3) : facteur du taux d'arrivée dû aux étoiles, 1 + somme des Reputation.StarArrivalsPct
-- des étoiles atteintes / 100 (1,00 jusqu'à 3 étoiles, 1,01 à 4, 1,03 à 5 ; jamais moins de 1, étoiles bornées).
function VisitorRules.StarArrivalFactor(stars: number): number
	if stars ~= stars then
		return 1
	end
	local reached = clamp(math.floor(stars), 0, #REP.Stars)
	local pct = 0
	for index = 1, reached do
		pct += math.max(0, REP.StarArrivalsPct[index] or 0)
	end
	return 1 + pct / 100
end

-- Clients présents dans la station (simulés + agrégés) : affichage « skieurs présents ».
function VisitorRules.Present(state: SimState): number
	return #state.visitors + state.ghostPresent
end

-- Arbre v2 (REM_SA, panneau « Files partagées ») : attente estimée en secondes dans la file du téléski et dans celle
-- du télésiège (longueur × temps par skieur ; 0 sans file ou sans remontée). Affichage seulement.
function VisitorRules.QueueWaits(state: SimState, env: StationEnv): (number, number)
	local tbar = 0
	if #state.liftQueue > 0 and tbarRunnable(env) then
		local counter = env.counter
		local perMinute = if counter and counter.liftPerMinute
			then counter.liftPerMinute
			else 60 / math.max(1, VisitorRules.LiftInterval(env.liftLevel))
		tbar = if perMinute > 0 then math.round(#state.liftQueue * 60 / perMinute) else 0
	end
	local chair = 0
	if #state.chairQueue > 0 and chairRunnable(env) then
		local seats = CHAIR.Capacity * factorOf(env.chairCapacityFactor)
		chair = math.round(#state.chairQueue / math.max(1, seats) * CHAIR.IntervalSeconds)
	end
	return tbar, chair
end

-- U1 (DEC-108, aide « + capacité ») : la file du téléski est « pleine » quand au moins QueueFull.Skiers skieurs y
-- attendent SANS interruption depuis QueueFull.Seconds (ACCUEIL_10_MIN §10 point 2 : 3 skieurs, 10 s ; la file du
-- début ne dépasse presque jamais 1 skieur). `since` = début de la file longue (nil = file courte). Affichage seulement.
VisitorRules.QueueFull = table.freeze({ Skiers = 3, Seconds = 10 })

function VisitorRules.QueueFullStep(since: number?, length: number, now: number): (number?, boolean)
	if not (length >= VisitorRules.QueueFull.Skiers) or now ~= now then
		return nil, false
	end
	local start = if since ~= nil and since <= now then since else now
	return start, now - start >= VisitorRules.QueueFull.Seconds
end

-- Arbre v2 (Heure de pointe, Marcel) : longueur de la plus longue file de remontée.
function VisitorRules.LongestLiftQueue(state: SimState): number
	return math.max(#state.liftQueue, #state.chairQueue)
end

-- Les arrivées attendent-elles au parking (file du guichet pleine avant la 1re embauche) ? Les clients encore en
-- marche vers le guichet comptent déjà (en mode guichet, tout WalkIn finit dans la file) : la file ne dépasse jamais
-- `pauseAt`.
function VisitorRules.ArrivalsPaused(state: SimState, env: StationEnv): boolean
	local counter = env.counter
	local pauseAt = if counter then counter.pauseAt else nil
	if pauseAt == nil then
		return false
	end
	local waiting = #state.ticketQueue
	for _, visitor in state.visitors do
		if visitor.stage == S.WalkIn then
			waiting += 1
		end
	end
	return waiting >= pauseAt
end

-- Ajoute une recette hors pas (encaissement à la main, part pas encore comptée au guichet) à la seconde la plus
-- récente du revenu « par minute ».
local function addRecent(state: SimState, cents: number)
	local index = (state.recentIndex - 2) % INCOME_WINDOW + 1
	state.recentCents[index] += cents
end

-- ===== Contenu V1, lot V1-2 : école de ski =====

local function studentSlot(state: SimState): number
	return state.tick % INCOME_WINDOW + 1
end

-- Début d'un pas : la case de l'anneau qui revient est vidée (fenêtre glissante de 60 pas), le crédit de places du
-- tapis grandit de studentsPerMinute / 60 (au plus 1 : aucune réserve). Sans école : tout revient à 0.
local function stepSchool(state: SimState, env: StationEnv)
	local school = env.school
	local ring: { number } = state.studentRing or table.create(INCOME_WINDOW, 0)
	state.studentRing = ring
	local slot = studentSlot(state)
	state.studentRecent = math.max(0, (state.studentRecent or 0) - ring[slot])
	ring[slot] = 0
	if school == nil then
		state.studentAcc = 0
		state.studentCredit = 0
		return
	end
	local capacity = school.studentsPerMinute
	if capacity ~= capacity or capacity <= 0 then
		state.studentCredit = 0
		return
	end
	state.studentCredit = math.min(1, (state.studentCredit or 0) + capacity / 60)
end

-- Le client qu'on encaisse devient-il élève ? Renvoie le prix du cours (centimes, × Fête ; 0 avant l'étape 3) s'il
-- l'est, nil sinon. Déterministe (aucun hasard) : exactement min(capacité, ⌊N × part⌋) élèves sur N clients.
function VisitorRules.TakeStudent(state: SimState, env: StationEnv, report: StepReport): number?
	local school = env.school
	if school == nil then
		return nil
	end
	local share = school.share
	if share ~= share or share <= 0 then
		return nil
	end
	local acc = (state.studentAcc or 0) + clamp(share, 0, 1)
	local capacity = school.studentsPerMinute
	local credit = state.studentCredit or 0
	local recent = state.studentRecent or 0
	if acc < 1 - EPSILON then
		state.studentAcc = acc
		return nil
	end
	if capacity ~= capacity or credit < 1 - EPSILON or recent >= math.floor(capacity + EPSILON) then
		state.studentAcc = 1 -- tapis plein : la part n'est pas mise de côté
		return nil
	end
	state.studentAcc = math.max(0, acc - 1)
	state.studentCredit = math.max(0, credit - 1)
	local ring: { number } = state.studentRing or table.create(INCOME_WINDOW, 0)
	state.studentRing = ring
	local slot = studentSlot(state)
	ring[slot] += 1
	state.studentRecent = recent + 1
	local counter = env.counter
	local multiplier = if counter then counter.spendMultiplier else 1
	local lesson = math.max(0, math.floor(math.max(0, school.lessonCents) * multiplier + 0.5))
	report.students += 1
	report.lessonCents += lesson
	return lesson
end

-- ===== Contenu V1, lot V1-3 : bar d'altitude =====

-- Un skieur arrive en haut du télésiège : achète-t-il un vin chaud ou une soupe ? Même règle déterministe que les petits
-- endroits (accumulateur state.barCredit : exactement ⌊N × part⌋ achats sur N skieurs du télésiège, 25 sur 100 à 25 %).
-- Prix × Fête (env.counter.spendMultiplier), arrondi au centime. Renvoie les centimes à ajouter à la recette ; 0 sans bar
-- (rien ne change).
function VisitorRules.AltBarSale(state: SimState, env: StationEnv, report: StepReport): number
	local bar = env.altBar
	if bar == nil then
		state.barCredit = 0
		return 0
	end
	local share = bar.chairShare
	if share ~= share or share <= 0 then
		return 0
	end
	local credit = (state.barCredit or 0) + clamp(share, 0, 1)
	if credit < 1 - EPSILON then
		state.barCredit = credit
		return 0
	end
	state.barCredit = math.max(0, credit - 1)
	local counter = env.counter
	local multiplier = if counter then counter.spendMultiplier else 1
	local cents = math.max(0, math.floor(math.max(0, bar.priceCents) * multiplier + 0.5))
	report.barSales += 1
	report.barCents += cents
	return cents
end

-- Élèves passés au tapis sur les 60 derniers pas (affichage : attribut SchoolStudents).
function VisitorRules.StudentsRecent(state: SimState): number
	return state.studentRecent or 0
end

-- Arbre v2 (DEC-074) : achat déterministe « en plus » à l'encaissement (même règle que les petits endroits :
-- accumulateur state.smallCredit[key], exactement ⌊N × part⌋ achats sur N clients). Renvoie les centimes (× Fête).
local function extraSale(state: SimState, env: StationEnv, key: string, spot: VisitorTypes.SmallSpotEnv?): number
	if spot == nil then
		return 0
	end
	local share = spot.sharePoints
	if share ~= share or share <= 0 then
		return 0
	end
	local credit = (state.smallCredit[key] or 0) + clamp(share, 0, 100) / 100
	local cents = 0
	if credit >= 1 - EPSILON then
		credit -= 1
		local counter = env.counter
		local multiplier = if counter then counter.spendMultiplier else 1
		cents = math.max(0, math.floor(math.max(0, spot.priceCents) * multiplier + 0.5))
	end
	state.smallCredit[key] = math.max(0, credit)
	return cents
end

-- Arbre v2 : part de la buvette de l'arbre (SER, BarShare) et pack casque et bâtons (SER_08, parmi les clients qui
-- louent) ; comptés dans les chocolats servis (statistique) et les packs. Renvoie les centimes à ajouter au paiement.
function VisitorRules.TreeExtras(state: SimState, env: StationEnv, report: StepReport, needsRental: boolean): number
	local counter = env.counter
	if counter == nil then
		return 0
	end
	local total = 0
	if env.cafeLevel > 0 and counter.barExtra ~= nil then
		local cents = extraSale(state, env, "_TreeBar", counter.barExtra)
		if cents > 0 then
			report.cocoas += 1
			report.cocoaCents += cents
			total += cents
		end
	end
	if needsRental and env.rentalLevel > 0 and counter.packExtra ~= nil then
		local cents = extraSale(state, env, "_TreePack", counter.packExtra)
		if cents > 0 then
			report.packs += 1
			report.packCents += cents
			total += cents
		end
	end
	return total
end

-- DEC-087 (BEAUTE_QUI_RAPPORTE §2.2) : une vente « en plus » d'un palier de beauté (compteur déterministe
-- state.smallCredit[key] += points / 100 ; une vente dès 1, exactement ⌊N × points / 100⌋ sur N clients).
local function beautyCredit(state: SimState, key: string, points: number): boolean
	if points ~= points or points <= 0 then
		return false
	end
	local credit = (state.smallCredit[key] or 0) + clamp(points, 0, 100) / 100
	local sold = credit >= 1 - EPSILON
	if sold then
		credit -= 1
	end
	state.smallCredit[key] = math.max(0, credit)
	return sold
end

local function addBeauty(report: StepReport, place: string, cents: number)
	local sales = report.beautySales
	local money = report.beautyCents
	if sales then
		sales[place] = (sales[place] or 0) + 1
	end
	if money then
		money[place] = (money[place] or 0) + cents
	end
end

-- DEC-087 (BEAUTE_QUI_RAPPORTE §2.2, contrat Types/Beauty) : achats « en plus » des paliers de beauté d'un client
-- ENCAISSÉ (simulé ou agrégé), au même encaissement que les petits endroits ; env.beautyTiers = clients en plus sur 100
-- par lieu (BeautyService). Rien sans paliers ; station fermée : aucun encaissement, donc rien. × Fête (jamais × 3 :
-- spendMultiplier est borné par BoostService). Aucune XP en plus, aucun argent direct (D11) :
-- - "Base" : dans CHAQUE petit endroit construit, part + points (bornée à 100) au lieu de la part ; la vente en plus
--   suit un compteur à part (« _BeautyBase<genre> ») qui ajoute (min(100, part + points) − min(100, part)) / 100 ;
-- - "Rental" : un client DÉJÀ ÉQUIPÉ (needsRental faux) loue des skis de test au prix de la location (location
--   construite) ; les clients qui louent déjà ne comptent pas ;
-- - "Cafe" : un chocolat de plus au prix de la buvette (buvette construite), compté dans les chocolats servis ;
-- - "Village" : un achat de plus dans les commerces du village, à tour de rôle (state.beautyTurn), au prix du commerce.
-- Renvoie les centimes à ajouter au paiement.
function VisitorRules.BeautyExtras(state: SimState, env: StationEnv, report: StepReport, needsRental: boolean): number
	local tiers = env.beautyTiers
	if tiers == nil then
		return 0
	end
	local counter = env.counter
	local multiplier = if counter then counter.spendMultiplier else 1
	local function charge(cents: number): number
		return math.max(0, math.floor(math.max(0, cents) * multiplier + 0.5))
	end
	local total = 0
	-- Pied des pistes : petits endroits construits (un par genre).
	local basePoints = tiers.Base or 0
	local spots = if counter then counter.smallSpots else nil
	if basePoints > 0 and spots then
		local seen: { [string]: boolean } = {}
		for _, spot in spots do
			local share = spot.sharePoints
			if not seen[spot.kind] and share == share then
				seen[spot.kind] = true
				local base = clamp(share, 0, 100)
				local extra = clamp(base + basePoints, 0, 100) - base
				if beautyCredit(state, "_BeautyBase" .. spot.kind, extra) then
					local cents = charge(spot.priceCents)
					total += cents
					report.smallSales[spot.kind] = (report.smallSales[spot.kind] or 0) + 1
					report.smallCents += cents
					addBeauty(report, "Base", cents)
				end
			end
		end
	end
	-- Location : skis de test d'un client déjà équipé.
	local rentalPoints = tiers.Rental or 0
	if rentalPoints > 0 and not needsRental and env.rentalLevel > 0 then
		if beautyCredit(state, "_BeautyRental", rentalPoints) then
			local cents = charge(if counter then counter.rentalPrice else PRICES.Rental)
			total += cents
			addBeauty(report, "Rental", cents)
		end
	end
	-- Buvette : un chocolat de plus à l'encaissement.
	local cafePoints = tiers.Cafe or 0
	if cafePoints > 0 and env.cafeLevel > 0 then
		if beautyCredit(state, "_BeautyCafe", cafePoints) then
			-- Même prix que le chocolat servi au café (× BarPrice de l'arbre × Fête, un seul arrondi).
			local cents = charge(VisitorRules.CafePrice(env.cafeLevel) * factorOf(env.cafePriceFactor))
			total += cents
			report.cocoas += 1
			report.cocoaCents += cents
			addBeauty(report, "Cafe", cents)
		end
	end
	-- Village : un achat de plus, commerces à tour de rôle.
	local villagePoints = tiers.Village or 0
	local village = env.village
	local shops = if village then village.shops else nil
	if villagePoints > 0 and shops and #shops > 0 then
		if beautyCredit(state, "_BeautyVillage", villagePoints) then
			local turn = math.max(0, math.floor(state.beautyTurn or 0))
			local shop = shops[turn % #shops + 1]
			state.beautyTurn = (turn + 1) % #shops
			local cents = charge(shop.priceCents)
			total += cents
			report.villageSales[shop.kind] = (report.villageSales[shop.kind] or 0) + 1
			report.villageCents += cents
			addBeauty(report, "Village", cents)
		end
	end
	return total
end

-- Client encaissé (premier de la file) : paiement, puis téléski (simulé) ou présence agrégée (ghost). 1re valeur :
-- centimes À CRÉDITER maintenant (recette moins la part automatique déjà versée, DEC-163). 2e valeur : part de ce
-- montant DÉJÀ comptée dans les gains par minute à son arrivée au guichet (DEC-162 ; 0 sans comptage).
local function serveFront(state: SimState, env: StationEnv, report: StepReport): (number?, number)
	local visitor = table.remove(state.ticketQueue, 1)
	if visitor == nil then
		return nil, 0
	end
	-- B6 (§5.5) : achats aux petits endroits ajoutés au paiement (même crédit « Customer », aucune XP en plus).
	-- Village (§5.2) : commerces du village au même encaissement. Arbre v2 : buvette et pack de l'arbre.
	local paid = VisitorRules.TicketPrice(env, visitor.needsRental)
		+ VisitorRules.SmallSpotSales(state, env, report)
		+ VisitorRules.VillageShopSales(state, env, report)
		+ VisitorRules.TreeExtras(state, env, report, visitor.needsRental)
		+ VisitorRules.BeautyExtras(state, env, report, visitor.needsRental) -- DEC-087 : paliers de beauté
	-- V1-2 : élève de l'école ? (cours payé au même encaissement ; il ne prendra aucune remontée).
	local lesson = VisitorRules.TakeStudent(state, env, report)
	if lesson ~= nil then
		paid += lesson
	end
	report.passes += 1
	if visitor.needsRental then
		report.rentals += 1
		if env.rentalLevel >= 2 then
			visitor.satExtra += SAT.RentalLevel2Bonus
		end
	end
	-- Agrégé, ou élève (simulé : retiré des visiteurs, présent comme un agrégé pendant son cours) ; sinon remontée.
	leaveCounterPaid(state, env, report, visitor, visitor.ghost == true or lesson ~= nil)
	-- DEC-163 : la part automatique est déjà versée (à son arrivée) : l'encaissement verse le reste, jamais moins de 0.
	local due = math.max(0, paid - math.max(0, visitor.autoPaid or 0))
	visitor.autoPaid = nil
	local counted = math.clamp(visitor.incomeCents or 0, 0, due)
	visitor.incomeCents = nil
	return due, counted
end

-- Encaissement par le JOUEUR (Remote CounterServe, VisitorService) : sert le premier client de la file s'il existe.
-- Renvoie les centimes payés maintenant (à créditer par le service ; DEC-163 : sans la part automatique déjà versée)
-- ou nil si personne n'attend. Compte dans `report` (passes, locations) ; le revenu « par minute » ne reçoit que la
-- part pas encore comptée à l'arrivée au guichet (DEC-162 : jamais deux fois). N'avance pas la simulation.
function VisitorRules.ServeTicket(state: SimState, env: StationEnv, report: StepReport): number?
	if env.counter == nil or not VisitorRules.CanRun(env) then
		return nil
	end
	local paid, counted = serveFront(state, env, report)
	if paid ~= nil and paid > counted then
		addRecent(state, paid - counted)
	end
	return paid
end

-- Clients SIMULÉS (agrégés visibles exclus) : c'est eux que borne `maxSimulated`, exactement comme avant U0-A.
local function simulatedCount(state: SimState): number
	local count = 0
	for _, visitor in state.visitors do
		if not visitor.ghost then
			count += 1
		end
	end
	return count
end

-- U0-A : agrégés visibles en marche, dans la file du guichet ou en demi-tour (au plus CounterWalkersMax).
function VisitorRules.CounterWalkers(state: SimState): number
	local count = 0
	for _, visitor in state.visitors do
		if visitor.ghost then
			count += 1
		end
	end
	return count
end

-- Nouveau client (simulé si la place le permet, sinon agrégé en mode guichet : marcheur visible jusqu'au guichet
-- tant qu'il y a de la place, U0-A ; ignoré sans guichet). Renvoie la recette versée tout de suite (DEC-163 : part
-- automatique d'un agrégé invisible posé directement dans la file ; 0 sinon).
local function arrive(state: SimState, env: StationEnv, report: StepReport, maxSimulated: number): number
	local simulated = simulatedCount(state)
	if simulated >= maxSimulated and env.counter == nil then
		return 0
	end
	state.arrivals += 1
	report.arrivals += 1
	local needsRental = VisitorRules.NeedsRentalAt(state.arrivals, env)
	if simulated >= maxSimulated then
		report.ghosts += 1
		-- U0-A : il marche jusqu'au guichet comme un client simulé (la location se décide à la fin de sa marche).
		if #state.visitors - simulated < COUNTER_WALKERS_MAX then
			table.insert(state.visitors, {
				id = state.nextVisitorId,
				stage = S.WalkIn,
				timer = V.WalkInSeconds,
				duration = V.WalkInSeconds,
				needsRental = needsRental,
				lapsLeft = 0,
				wait = 0,
				satExtra = 0,
				noCafe = false,
				ghost = true,
			})
			state.nextVisitorId = state.nextVisitorId % MAX_VISITOR_ID + 1
			return 0
		end
		if needsRental and env.rentalLevel <= 0 then
			report.lost += 1 -- reparti faute de location (agrégé : aucun effet sur la réputation)
			return 0
		end
		local queued: VisitorRecord = {
			id = 0,
			stage = S.TicketQueue,
			timer = 0,
			duration = 0,
			needsRental = needsRental,
			lapsLeft = 0,
			wait = 0,
			satExtra = 0,
			noCafe = false,
			counterWait = 0,
			ghost = true,
		}
		table.insert(state.ticketQueue, queued)
		-- DEC-162 : argent en attente d'encaissement ; DEC-163 : part automatique versée, file plafonnée.
		return enterCounter(state, env, report, queued)
	end
	local visitor: VisitorRecord = {
		id = state.nextVisitorId,
		stage = S.WalkIn,
		timer = V.WalkInSeconds,
		duration = V.WalkInSeconds,
		needsRental = needsRental,
		lapsLeft = V.Descents,
		wait = 0,
		satExtra = 0,
		noCafe = false,
	}
	state.nextVisitorId = state.nextVisitorId % MAX_VISITOR_ID + 1
	table.insert(state.visitors, visitor)
	return 0
end

-- File du guichet pour une seconde : patience (départs sans payer), puis encaissements des employés.
local function runCounter(
	state: SimState,
	env: StationEnv,
	report: StepReport,
	counter: VisitorTypes.CounterEnv
): number
	local earned = 0
	local patience = counter.patienceSeconds
	for _, visitor in table.clone(state.ticketQueue) do
		local waited = (visitor.counterWait or 0) + 1
		visitor.counterWait = waited
		if patience > 0 and waited >= patience then
			removeFrom(state.ticketQueue, visitor)
			uncountAtCounter(state, visitor) -- DEC-162 : reparti sans payer, il ne compte plus dans les gains
			report.counterLeft += 1
			if visitor.ghost then
				ghostLeaves(state, report, visitor, true)
			else
				visitor.leftCounter = true
				depart(state, report, SAT.LostVisitor, true)
				setStage(visitor, S.LeaveLost, V.WalkOutSeconds)
			end
		end
	end
	state.staffAcc += math.max(0, counter.staffPerMinute) / 60
	while state.staffAcc >= 1 and #state.ticketQueue > 0 do
		state.staffAcc -= 1
		local paid, counted = serveFront(state, env, report) -- DEC-163 : `paid` = reste (part automatique déjà versée)
		if paid then
			earned += paid
			state.incomeShift = (state.incomeShift or 0) - counted -- DEC-162 : déjà compté à l'arrivée au guichet
			report.servedStaff += 1
			report.staffCents += paid
		end
	end
	if #state.ticketQueue == 0 then
		state.staffAcc = math.min(state.staffAcc, 1) -- pas de réserve d'encaissements pendant une file vide
	end
	return earned
end

-- ===== Arbre v2 (DEC-074, lot 1) : groupes d'arrivées, files partagées, service en terrasse =====

-- Groupe d'arrivées (navette, car du week-end, car d'Émile) : `count` skieurs mis en attente, livrés au pas suivant
-- (pendant une pause des arrivées, ils attendent). `borrowed` (car d'Émile) : autant de skieurs sont REPRIS sur les
-- arrivées suivantes (state.arrivalDebt) : le car regroupe, il n'ajoute rien en moyenne (ARBRE §2.3 bis). Renvoie le
-- nombre accepté (borné à GROUP_MAX ; file d'attente bornée à GROUP_PENDING_MAX).
function VisitorRules.AddGroup(state: SimState, count: number, vehicle: string, borrowed: boolean): number
	if count ~= count or count < 1 or count == math.huge then
		return 0
	end
	local pending = state.groupPending or 0
	local accepted = math.min(math.floor(count), GROUP_MAX, math.max(0, GROUP_PENDING_MAX - pending))
	if accepted <= 0 then
		return 0
	end
	state.groupPending = pending + accepted
	state.groupVehicle = vehicle
	if borrowed then
		state.arrivalDebt = (state.arrivalDebt or 0) + accepted
	end
	return accepted
end

-- U1 (ACCUEIL_10_MIN §3.5 point 2) : clients de l'ouverture : skieurs SIMULÉS déjà en route, ÉQUIPÉS (sans
-- location), à `seconds[i]` secondes du guichet. Hors du motif « 1 sur 2 sans matériel » (state.arrivals inchangé) ;
-- comptés dans report.arrivals par l'appelant s'il le souhaite. Renvoie le nombre ajouté (au plus 8, durées 1..120 s).
function VisitorRules.AddOpeningSkiers(state: SimState, seconds: { number }): number
	local added = 0
	for _, value in seconds do
		if added >= 8 then
			break
		end
		if typeof(value) == "number" and value == value and value >= 1 and value <= 120 then
			table.insert(state.visitors, {
				id = state.nextVisitorId,
				stage = S.WalkIn,
				timer = value,
				duration = value,
				needsRental = false,
				lapsLeft = V.Descents,
				wait = 0,
				satExtra = 0,
				noCafe = false,
			})
			state.nextVisitorId = state.nextVisitorId % MAX_VISITOR_ID + 1
			added += 1
		end
	end
	return added
end

-- ===== Retour sur sa station (demande du créateur, 2026-12-12) =====

-- Client qui n'a PAS encore payé son forfait (marche, guichet, location), qui repart (demi-tour), ou marcheur agrégé :
-- retiré après le réchauffage. Tous les autres l'ont payé pendant le réchauffage (bilan jeté).
local function beforePass(visitor: VisitorRecord): boolean
	local stage = visitor.stage
	return visitor.ghost == true
		or stage == S.WalkIn
		or stage == S.TicketQueue
		or stage == S.RentalQueue
		or stage == S.Renting
		or stage == S.LeaveLost
end

-- Station à peupler au retour : profil qui a déjà accueilli au moins un skieur (un nouveau profil démarre vide), et
-- seulement dans les WarmStartWindow premières secondes de la session (station reconstruite au chargement). Valeurs
-- invalides : non.
function VisitorRules.ShouldWarmStart(skiersWelcomed: unknown, sessionSeconds: unknown): boolean
	if typeof(skiersWelcomed) ~= "number" or skiersWelcomed ~= skiersWelcomed or skiersWelcomed < 1 then
		return false
	end
	if typeof(sessionSeconds) ~= "number" or sessionSeconds ~= sessionSeconds then
		return false
	end
	return sessionSeconds >= 0 and sessionSeconds <= WARM_START_WINDOW
end

-- Peuple une station OUVERTE encore vide comme en régime établi (voir l'en-tête) : `steps` pas de la vraie simulation
-- (défaut WarmStartSteps, au plus WARM_START_MAX_STEPS) sur une copie de l'environnement, bilan jeté. Renvoie le
-- nombre de skieurs simulés gardés (0 : rien fait : station fermée ou téléski pas encore accordé, état déjà peuplé).
-- AUCUN argent : rien n'est renvoyé ni crédité ; réputation, étoiles, dette du car d'Émile et groupes en attente sont
-- remis comme avant ; seule la fenêtre des gains par minute (affichage) garde le régime du réchauffage.
function VisitorRules.WarmStart(state: SimState, env: StationEnv, steps: number?): number
	if not env.open or env.liftClosed == true or not VisitorRules.CanRun(env) then
		return 0
	end
	if #state.visitors > 0 or #state.ticketQueue > 0 or state.ghostPresent > 0 then
		return 0 -- déjà peuplée : jamais deux fois
	end
	local wanted = if typeof(steps) == "number" and steps == steps then steps else WARM_START_STEPS
	local count = math.clamp(math.floor(wanted), 0, WARM_START_MAX_STEPS)
	if count <= 0 then
		return 0
	end
	-- Copie : la neige de travail de la seconde n'est pas usée ; remontées en marche (une dameuse en route arrêtera la
	-- file ensuite, comme en jeu) ; guichet sans employé tenu (en jeu, le joueur encaisse lui-même).
	local warm = table.clone(env)
	warm.liftsPaused = nil
	warm.snow = table.clone(env.snow)
	local chair = env.chair
	if chair then
		local chairCopy = table.clone(chair)
		chairCopy.snow = if chair.snow == env.snow then warm.snow else table.clone(chair.snow)
		warm.chair = chairCopy
	end
	local counter = env.counter
	if counter and not (counter.staffPerMinute > 0) then
		local held = table.clone(counter)
		held.staffPerMinute = WARM_STAFF_PER_MINUTE
		warm.counter = held
	end
	local reputation, stars = state.reputation, state.stars
	local debt, pending, vehicle = state.arrivalDebt, state.groupPending, state.groupVehicle
	state.arrivalDebt, state.groupPending = nil, nil -- le car d'Émile et les groupes arrivent ensuite, en vrai
	local report = VisitorRules.NewReport() -- jeté : ni argent, ni statistique, ni annonce
	for _ = 1, count do
		VisitorRules.Step(state, warm, report)
	end
	state.reputation, state.stars = reputation, stars
	state.arrivalDebt, state.groupPending, state.groupVehicle = debt, pending, vehicle
	-- Guichet vide au retour : ses clients (et leur argent « en attente » du compteur) disparaissent avec les marcheurs.
	for _, visitor in state.ticketQueue do
		uncountAtCounter(state, visitor)
		visitor.autoPaid = nil
	end
	table.clear(state.ticketQueue)
	table.clear(state.rentalQueue)
	state.rentalBusy = 0
	state.staffAcc = 0
	for index = #state.visitors, 1, -1 do
		if beforePass(state.visitors[index]) then
			table.remove(state.visitors, index)
		end
	end
	return #state.visitors
end

-- Skieurs du car d'Émile pas encore repris sur les arrivées (0 = la cloche peut resservir, SignatureRules.RingBell).
function VisitorRules.ArrivalDebt(state: SimState): number
	return state.arrivalDebt or 0
end

-- QA M1 (2026-12-09) : reprise d'une dette de car gardée par le serveur (départ et retour, simulation recréée). Valeur
-- assainie : entier >= 0, au plus GROUP_PENDING_MAX (un car d'avance au plus).
function VisitorRules.SetArrivalDebt(state: SimState, debt: number)
	if debt ~= debt or debt <= 0 then
		state.arrivalDebt = 0
		return
	end
	state.arrivalDebt = math.min(math.floor(debt), GROUP_PENDING_MAX)
end

-- QA m4 : places libres pour un nouveau groupe (borne d'AddGroup) : le car d'Émile n'arrive que s'il tient en entier.
function VisitorRules.GroupRoom(state: SimState): number
	return math.min(GROUP_MAX, math.max(0, GROUP_PENDING_MAX - (state.groupPending or 0)))
end

-- Horloges de la navette et du car du week-end (secondes de station OUVERTE : un pas = une seconde). La navette accumule
-- la part « Shuttle » des arrivées (× nuit, village, étoiles comme le flux) et passe au plus une fois par
-- Shuttle.IntervalSeconds, avec au moins Shuttle.MinGroup skieurs. Arrivées en pause : rien ne s'accumule.
local function stepGroups(state: SimState, env: StationEnv, report: StepReport, paused: boolean)
	local counter = env.counter
	if counter == nil then
		return
	end
	local rules = SIGNATURE_RULES
	local shuttle = VisitorRules.Positive(counter.shuttlePerMinute)
	if shuttle > 0 then
		if not paused then
			state.shuttleAcc = (state.shuttleAcc or 0)
				+ shuttle
					* factorOf(counter.arrivalFactor)
					* VisitorRules.VillageArrivalFactor(env)
					* VisitorRules.StarArrivalFactor(state.stars)
					/ 60
		end
		state.shuttleClock = (state.shuttleClock or 0) + 1
		local acc = state.shuttleAcc or 0
		if (state.shuttleClock or 0) >= rules.Shuttle.IntervalSeconds and acc >= rules.Shuttle.MinGroup - EPSILON then
			local count = math.floor(acc + EPSILON)
			local vehicles = counter.shuttleVehicles
			local turn = state.shuttleCount or 0
			local vehicle = if vehicles and #vehicles > 0 then vehicles[turn % #vehicles + 1] else "ClubShuttle"
			local accepted = VisitorRules.AddGroup(state, count, vehicle, false)
			-- QA m3 : accumulateur plafonné (au-delà d'un groupe plein, les arrivées en trop ne s'empilent pas sans fin).
			state.shuttleAcc = math.min(math.max(0, acc - accepted), GROUP_MAX)
			state.shuttleClock = 0
			state.shuttleCount = turn + 1
			if accepted > 0 then
				table.insert(report.groups, { count = accepted, vehicle = vehicle })
			end
		end
	else
		state.shuttleAcc = 0
		state.shuttleClock = 0
	end
	if counter.weekendBus == true then
		state.weekendClock = (state.weekendClock or 0) + 1
		if (state.weekendClock or 0) >= rules.WeekendBus.IntervalSeconds then
			state.weekendClock = 0
			local accepted = VisitorRules.AddGroup(state, rules.WeekendBus.Skiers, "WeekendBus", false)
			if accepted > 0 then
				table.insert(report.groups, { count = accepted, vehicle = "WeekendBus" })
			end
		end
	else
		state.weekendClock = 0
	end
end

-- REM_SA (files partagées) : quand une file est au moins 2 fois plus longue que l'autre (et la dépasse d'au moins 2),
-- ses DERNIERS skieurs passent dans l'autre (attente gardée), au plus SHARED_MOVES_MAX par pas. Jamais d'aller-retour :
-- un déplacement réduit l'écart de 2.
local function shareQueues(state: SimState)
	for _ = 1, SHARED_MOVES_MAX do
		local tbar, chair = state.liftQueue, state.chairQueue
		local long: { VisitorRecord }, short: { VisitorRecord }, stage: number
		if #tbar >= 2 * math.max(1, #chair) and #tbar - #chair >= 2 then
			long, short, stage = tbar, chair, S.ChairQueue
		elseif #chair >= 2 * math.max(1, #tbar) and #chair - #tbar >= 2 then
			long, short, stage = chair, tbar, S.LiftQueue
		else
			return
		end
		local visitor = table.remove(long) :: VisitorRecord
		visitor.stage = stage
		table.insert(short, visitor)
	end
end

-- SER_SB : début de pas de l'anneau des ventes dans les files (fenêtre glissante de 60 pas).
local function stepQueueSales(state: SimState)
	local ring = state.queueSaleRing
	if ring == nil then
		return
	end
	local slot = state.tick % INCOME_WINDOW + 1
	state.queueSaleRecent = math.max(0, (state.queueSaleRecent or 0) - ring[slot])
	ring[slot] = 0
end

-- SER_SB : un skieur d'une file de remontée atteint QueueWaitSeconds : il commande au serveur (une fois par visite,
-- chance = part de la buvette, déterministe ; au plus maxPerMinute ventes sur 60 pas). Renvoie les centimes (× Fête).
local function queueSale(state: SimState, env: StationEnv, report: StepReport, visitor: VisitorRecord): number
	local sales = env.queueSales
	if sales == nil or env.cafeLevel <= 0 or visitor.waiterServed or visitor.wait < sales.waitSeconds then
		return 0
	end
	visitor.waiterServed = true
	local acc = (state.queueSaleAcc or 0) + clamp(VisitorRules.Positive(sales.sharePoints), 0, 100) / 100
	if acc < 1 - EPSILON then
		state.queueSaleAcc = acc
		return 0
	end
	if (state.queueSaleRecent or 0) >= math.floor(sales.maxPerMinute + EPSILON) then
		state.queueSaleAcc = 1 -- serveur débordé : la part n'est pas mise de côté
		return 0
	end
	state.queueSaleAcc = math.max(0, acc - 1)
	local ring: { number } = state.queueSaleRing or table.create(INCOME_WINDOW, 0)
	state.queueSaleRing = ring
	local slot = state.tick % INCOME_WINDOW + 1
	ring[slot] += 1
	state.queueSaleRecent = (state.queueSaleRecent or 0) + 1
	local counter = env.counter
	local multiplier = if counter then counter.spendMultiplier else 1
	local cents = math.max(0, math.floor(math.max(0, sales.priceCents) * multiplier + 0.5))
	report.queueSales += 1
	report.queueSaleCents += cents
	report.cocoas += 1
	report.cocoaCents += cents
	return cents
end

-- Clients agrégés : départs de cette seconde.
local function releaseGhosts(state: SimState)
	local slot = state.tick % GHOST_RING + 1
	local leaving = state.ghostRing[slot]
	if leaving > 0 then
		state.ghostPresent = math.max(0, state.ghostPresent - leaving)
		state.ghostRing[slot] = 0
	end
end

local function runStep(state: SimState, env: StationEnv, report: StepReport): number
	local earned = 0
	local counter = env.counter
	handleRemovedServices(state, env, report)
	rerouteLines(state, env, report)

	-- 1. Arrivées (seulement si moins de MaxSimulated visiteurs simulés ; lot 2 : x attractivité, plafond alpha).
	-- Refonte : débit calculé par le serveur, en pause quand la file du guichet est pleine, agrégées au-delà du plafond.
	local maxSimulated = env.maxSimulated or V.MaxSimulated
	stepSchool(state, env)
	if counter then
		releaseGhosts(state)
		local paused = VisitorRules.ArrivalsPaused(state, env)
		-- Arbre v2 : navette et car du week-end (groupes mis en attente, livrés ci-dessous).
		stepGroups(state, env, report, paused)
		if paused then
			state.arrivalAcc = math.min(state.arrivalAcc, 1)
		else
			-- Arbre v2 : × nocturne (PIS_SB, counter.arrivalFactor) ; le car d'Émile est repris sur ce flux (arrivalDebt).
			state.arrivalAcc += math.max(0, counter.arrivalsPerMinute) * factorOf(counter.arrivalFactor) * VisitorRules.VillageArrivalFactor(
				env
			) * VisitorRules.StarArrivalFactor(state.stars) / 60
			while state.arrivalAcc >= 1 do
				state.arrivalAcc -= 1
				local debt = state.arrivalDebt or 0
				if debt > 0 then
					state.arrivalDebt = debt - 1 -- déjà arrivé avec le car d'Émile (regroupement)
				else
					earned += arrive(state, env, report, maxSimulated)
					if VisitorRules.ArrivalsPaused(state, env) then
						break
					end
				end
			end
			-- Groupes en attente (navette, cars) : livrés ensemble, dans la limite de la pause des arrivées.
			local released = 0
			while
				(state.groupPending or 0) > 0
				and released < GROUP_RELEASE_PER_STEP
				and not VisitorRules.ArrivalsPaused(state, env)
			do
				state.groupPending = (state.groupPending or 0) - 1
				released += 1
				earned += arrive(state, env, report, maxSimulated)
			end
		end
	else
		local factor = (env.attract or 1)
			* VisitorRules.VillageArrivalFactor(env)
			* VisitorRules.StarArrivalFactor(state.stars)
		state.arrivalAcc += VisitorRules.ArrivalsPerMinute(state.reputation) * factor / 60
	end
	while counter == nil and state.arrivalAcc >= 1 do
		state.arrivalAcc -= 1
		if #state.visitors < maxSimulated then
			state.arrivals += 1
			local visitor: VisitorRecord = {
				id = state.nextVisitorId,
				stage = S.WalkIn,
				timer = V.WalkInSeconds,
				duration = V.WalkInSeconds,
				needsRental = VisitorRules.NeedsRentalAt(state.arrivals, env),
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
	-- Refonte : capacité calculée par le serveur (skieurs/min, non entière) : crédit de perches.
	-- 2026-12-08 : dameuse en route (env.liftsPaused) : aucune remontée n'embarque (la file attend, la piste se vide).
	-- Lot 4 : téléski pas encore accordé (liftClosed) : personne n'embarque, la file attend l'ouverture.
	local liftsPaused = env.liftsPaused == true or env.liftClosed == true
	-- Arbre v2, REM_SA : files partagées entre les deux remontées en service (avant l'embarquement).
	if env.sharedQueues == true and tbarRunnable(env) and chairRunnable(env) then
		shareQueues(state)
	end
	stepQueueSales(state)
	local liftPerMinute = if counter then counter.liftPerMinute else nil
	if liftsPaused then
		state.liftClock = math.max(0, state.liftClock - 1)
	elseif liftPerMinute ~= nil then
		state.liftCredit = math.min(state.liftCredit + math.max(0, liftPerMinute) / 60, 1 + liftPerMinute / 60)
		while state.liftCredit >= 1 and #state.liftQueue > 0 do
			state.liftCredit -= 1
			local visitor = table.remove(state.liftQueue, 1) :: VisitorRecord
			setStage(visitor, S.Lift, VisitorRules.LiftRideSeconds(env.liftLengthMeters))
		end
		if #state.liftQueue == 0 then
			state.liftCredit = math.min(state.liftCredit, 1)
		end
	else
		if state.liftClock > 0 then
			state.liftClock -= 1
		end
		if state.liftClock == 0 and #state.liftQueue > 0 then
			local visitor = table.remove(state.liftQueue, 1) :: VisitorRecord
			setStage(visitor, S.Lift, VisitorRules.LiftRideSeconds(env.liftLengthMeters))
			state.liftClock = VisitorRules.LiftInterval(env.liftLevel)
		end
	end

	-- 2 bis. Télésiège (lot 2) : un siège de Chair.Capacity places toutes les Chair.IntervalSeconds secondes.
	state.chairClock = math.max(0, state.chairClock - 1)
	local chair = env.chair
	if chair and not liftsPaused and state.chairClock <= 0 and #state.chairQueue > 0 then
		local ride = VisitorRules.ChairRideSeconds(chair.lengthMeters)
		-- Arbre v2 : capacité × (1 + arbre) × (1 + levier) : une place en plus dès que la fraction cumulée atteint 1.
		local seats = CHAIR.Capacity * factorOf(env.chairCapacityFactor) + (state.chairSeatAcc or 0)
		local whole = math.floor(seats + EPSILON)
		state.chairSeatAcc = math.clamp(seats - whole, 0, 1)
		for _ = 1, math.min(whole, #state.chairQueue) do
			setStage(table.remove(state.chairQueue, 1) :: VisitorRecord, S.Chair, ride)
		end
		state.chairClock = CHAIR.IntervalSeconds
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
		local seconds = VisitorRules.CafeServiceSeconds(env.cafeLevel)
		-- Arbre v2, SER_SB : 2 clients servis à la fois (débit ×2).
		local atOnce = math.clamp(math.floor(factorOf(env.cafeServeAtOnce)), 1, 2)
		for _ = 1, math.min(atOnce, #state.cafeQueue) do
			setStage(table.remove(state.cafeQueue, 1) :: VisitorRecord, S.Cafe, seconds)
		end
		state.cafeBusy = seconds
	end

	-- 3 bis. Refonte : file du guichet (patience, encaissements des employés).
	if counter then
		earned += runCounter(state, env, report, counter)
	end

	-- 4. Chaque visiteur, dans l'ordre d'arrivée.
	for _, visitor in table.clone(state.visitors) do
		local stage = visitor.stage
		if stage == S.LiftQueue or stage == S.ChairQueue then
			-- Lot 4 : l'attente de l'ouverture du téléski ne compte pas (pas de malus d'attente ni de note).
			if env.liftClosed ~= true then
				visitor.wait += 1
			end
			-- Arbre v2, SER_SB : le serveur d'Émile passe dans la file (une commande au plus par visite).
			if env.queueSales ~= nil then
				earned += queueSale(state, env, report, visitor)
			end
			continue
		elseif stage == S.RentalQueue or stage == S.CafeQueue or stage == S.TicketQueue then
			continue
		end
		visitor.timer -= 1
		if visitor.timer > 0 then
			continue
		end
		if stage == S.WalkIn then
			if visitor.needsRental and env.rentalLevel <= 0 then
				if visitor.ghost then
					ghostLeaves(state, report, visitor, false) -- U0-A : agrégé, aucun effet sur la réputation
				else
					leaveLost(state, report, visitor)
				end
			elseif counter then
				-- Refonte : au guichet, encaissé par le joueur ou un employé (location comprise).
				visitor.counterWait = 0
				enterQueue(visitor, S.TicketQueue, state.ticketQueue)
				-- DEC-162 : argent en attente d'encaissement ; DEC-163 : part automatique versée, file plafonnée.
				earned += enterCounter(state, env, report, visitor)
			elseif visitor.ghost then
				-- U0-B (U0A-02, QA sécurité) : plus de guichet à la fin de sa marche (mode sans guichet) : l'agrégé repart
				-- sans payer ni devenir un skieur simulé (pas de facturation, pas de `depart`, plafond simulé respecté).
				ghostLeaves(state, report, visitor, false)
			elseif visitor.needsRental then
				enterQueue(visitor, S.RentalQueue, state.rentalQueue)
			else
				earned += goLift(state, env, report, visitor, true)
			end
		elseif stage == S.Renting then
			earned += PRICES.Rental
			report.rentals += 1
			if env.rentalLevel >= 2 then
				visitor.satExtra += SAT.RentalLevel2Bonus
			end
			earned += goLift(state, env, report, visitor, true)
		elseif stage == S.Lift then
			setStage(visitor, S.Descent, VisitorRules.DescentSeconds(env.slopeLengthMeters))
		elseif stage == S.Chair then
			-- V1-3 : pause au bar d'altitude à l'arrivée en haut (paiement au même encaissement ; rien sans bar).
			earned += VisitorRules.AltBarSale(state, env, report)
			setStage(visitor, S.ChairDescent, VisitorRules.DescentSeconds(if chair then chair.slopeLengthMeters else 0))
		elseif stage == S.Descent then
			finishDescent(state, env, report, visitor, false)
		elseif stage == S.ChairDescent then
			finishDescent(state, env, report, visitor, true)
		elseif stage == S.Cafe then
			-- Refonte : × Fête (dépense des clients seulement, jamais plus que ×2).
			-- Arbre v2 : × (1 + BarPrice) (env.cafePriceFactor).
			local price = math.floor(
				VisitorRules.CafePrice(env.cafeLevel)
						* factorOf(env.cafePriceFactor)
						* (if counter then counter.spendMultiplier else 1)
					+ 0.5
			)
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
	state.incomeShift = 0
	local earned = if VisitorRules.CanRun(env) then runStep(state, env, report) else 0
	report.earned += earned
	-- DEC-162 : gains de la seconde = recette créditée + clients arrivés au guichet − encaissements déjà comptés.
	state.recentCents[state.recentIndex] = math.max(0, earned + (state.incomeShift or 0))
	state.incomeShift = 0
	state.recentIndex = state.recentIndex % INCOME_WINDOW + 1
end

-- ===== Affichage =====

-- Bulle d'un visiteur (GDD §5), calculée par le serveur.
function VisitorRules.BubbleOf(visitor: VisitorRecord, env: StationEnv): number
	local stage = visitor.stage
	if stage == S.LeaveLost then
		return if visitor.leftCounter then B.CounterLeft else B.NoRental
	elseif (stage == S.LiftQueue or stage == S.ChairQueue) and visitor.wait > SAT.WaitFreeSeconds then
		return B.TooLong
	elseif stage == S.WalkOut and visitor.noCafe then
		return B.Cold
	elseif
		(stage == S.Descent or stage == S.ChairDescent)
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
		elseif visitor.stage == S.ChairQueue then state.chairQueue
		elseif visitor.stage == S.RentalQueue then state.rentalQueue
		elseif visitor.stage == S.TicketQueue then state.ticketQueue
		else state.cafeQueue
	return (table.find(queue, visitor) or 1) - 1
end

-- Visiteurs de l'instantané (ordre d'arrivée). progress : avancement 0..255 d'une étape minutée, rang dans
-- une file sinon ; duration : durée de l'étape minutée (0 pour une file).
function VisitorRules.SnapshotVisitors(state: SimState, env: StationEnv): { SnapshotVisitor }
	local list: { SnapshotVisitor } = {}
	for _, visitor in state.visitors do
		local stage = visitor.stage
		local queued = stage == S.LiftQueue
			or stage == S.ChairQueue
			or stage == S.RentalQueue
			or stage == S.CafeQueue
			or stage == S.TicketQueue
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
-- Un visiteur reparti faute de location passe avec la location et le café : sa bulle doit se voir. Lot 2 : la file
-- du télésiège passe avec la location (la file du téléski reste en tête, spec A1), sièges et descentes avec la piste.
function VisitorRules.DisplayPriority(stage: number): number
	if stage == S.LiftQueue or stage == S.TicketQueue then
		return 1
	elseif
		stage == S.RentalQueue
		or stage == S.ChairQueue
		or stage == S.Renting
		or stage == S.CafeQueue
		or stage == S.Cafe
		or stage == S.Terrace
		or stage == S.LeaveLost
	then
		return 2
	elseif stage == S.Lift or stage == S.Descent or stage == S.Chair or stage == S.ChairDescent then
		return 3
	end
	return 4
end

-- U0-A : places de figurants gardées au chemin du guichet (marche d'arrivée et file du guichet) dès 10 figurants :
-- une station pleine (files du téléski, pistes) ne cache plus les clients qui vont payer au guichet.
function VisitorRules.CounterSlots(max: number): number
	return if max >= 10 then max // 5 else 0
end

local function onCounterPath(stage: number): boolean
	return stage == S.WalkIn or stage == S.TicketQueue
end

-- Choisit au plus `max` visiteurs à afficher : par classe (DisplayPriority), puis ceux déjà affichés (pas de
-- clignotement), puis le rang dans la file, puis l'identifiant. `shown` : identifiants affichés jusque-là.
-- U0-A : d'abord jusqu'à CounterSlots(max) clients en route vers le guichet ou dans sa file (même ordre), puis les
-- autres dans l'ordre habituel ; résultat dans l'ordre de tri.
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
	local limit = math.min(max, #sorted)
	local picked: { boolean } = table.create(#sorted, false)
	local count = 0
	local reserved = VisitorRules.CounterSlots(max)
	for index, visitor in sorted do
		if count >= reserved or count >= limit then
			break
		end
		if onCounterPath(visitor.stage) then
			picked[index] = true
			count += 1
		end
	end
	for index = 1, #sorted do
		if count >= limit then
			break
		end
		if not picked[index] then
			picked[index] = true
			count += 1
		end
	end
	local result: { SnapshotVisitor } = {}
	for index, visitor in sorted do
		if picked[index] then
			table.insert(result, visitor)
		end
	end
	return result
end

return table.freeze(VisitorRules)
