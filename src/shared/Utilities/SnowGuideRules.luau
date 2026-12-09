--!strict
-- SnowGuideRules : règles PURES du Guide des Neiges, version simple (lot V1-G, DEC-066 point 5, DEC-067 ; CONTENU_V1 v0.2 §3.10) : note sur 100 en 5 critères, flocons, pas d'au plus 1 flocon par visite, primes une fois par niveau, attractivité, horloge des visites (pause station fermée, rattrapage), condition "GuideFlakes<n>", occupation de l'hôtel. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/V1Guide.spec. Appliqué par Services/GuideService (serveur,
-- autorité). Valeurs : Config/EconomyAlpha.Guide. Types : Types/V1 (GuideInput, GuideScore, GuideClock…).
-- (Le nom « GuideRules » est déjà pris par le guidage de prise en main.)
--
-- Règles :
-- - note = Pistes + Remontées + Accueil + Restauration + Beauté, chacun sur 20, arrondi au plus proche (demi vers
--   le haut) ; Pistes = 12 × neige / 100 + 4 par piste valide au-delà de la 1re (au plus +8) ; Remontées = 20 × Attente
--   / 100 ; Accueil = 10 × Accueil / 100 + école 3 / 7 / 10 (étapes 1 / 2 / 3) ; Restauration = 14 × Restauration
--   / 100 + 6 (bar d'altitude ouvert) ; Beauté = 20 × beauté / 100 ;
-- - flocons calculés : < 40 : 1 ; 40-59 : 2 ; 60-74 : 3 ; 75-89 : 4 ; >= 90 : 5 ;
-- - la 1re visite donne toujours 1 flocon ; ensuite la note bouge d'au plus 1 flocon par visite ;
-- - prime pour chaque niveau atteint pour la 1re fois (meilleur niveau `best`) ; redescendre puis remonter : rien ;
-- - attractivité + 0,05 × (flocons - 2) au-delà de 2 (note EN COURS : redescend si la note baisse) ;
-- - horloge en secondes de station OUVERTE (rien station fermée, rien hors ligne) : 1re visite 1 080 s après le 100e
--   client ; visite de 180 s ; suivante 25 min ± 5 après la fin ; rattrapage : (mission 4.2 ouverte et note < 2) ou
--   (6 000e client et meilleur niveau < 3) -> prochaine visite ramenée dans [300, 600] s si elle était plus loin
--   (n'avance jamais qu'une visite, ne change ni la note ni aucune somme).

local Config = script.Parent.Parent.Config
local EconomyAlpha = require(Config.EconomyAlpha)
local V1 = require(script.Parent.Parent.Types.V1)

type GuideInput = V1.GuideInput
type GuideScore = V1.GuideScore
type GuideClock = V1.GuideClock
type GuideTickContext = V1.GuideTickContext
type GuideTickEvent = V1.GuideTickEvent
type GuideOutcome = V1.GuideOutcome
type GuideCriterion = V1.GuideCriterion

local G = EconomyAlpha.Guide
local W = G.Weights
local MAX_FLAKES = #G.Rewards -- 5

local SnowGuideRules = {}

SnowGuideRules.MaxFlakes = MAX_FLAKES

-- ===== Outils =====

local function finite(value: unknown, fallback: number): number
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return value
end

local function percent(value: unknown): number
	return math.clamp(finite(value, 0), 0, 100)
end

-- Arrondi au plus proche, demi vers le haut (epsilon : 12 × 87,5 / 100 = 10,5 exactement malgré les flottants).
local function halfUp(value: number): number
	return math.floor(value + 0.5 + 1e-9)
end

local function criterion(value: number): number
	return math.clamp(halfUp(value), 0, W.CriterionMax)
end

-- ===== Lecture des grandeurs existantes =====

-- Attribut ServiceDetail (« attente,accueil,restauration,entretien », NoteRules.ServiceDetailAttribute) : (attente,
-- accueil, restauration) en 0..100 ; 0 pour une valeur absente ou illisible.
function SnowGuideRules.ParseServiceDetail(value: unknown): (number, number, number)
	local parts: { number } = {}
	if typeof(value) == "string" and #value <= 64 then
		for piece in string.gmatch(value, "[^,]+") do
			table.insert(parts, percent(tonumber(piece)))
			if #parts >= 3 then
				break
			end
		end
	end
	return parts[1] or 0, parts[2] or 0, parts[3] or 0
end

-- ===== Note =====

function SnowGuideRules.FlakesFor(score: number): number
	local value = finite(score, 0)
	local flakes = 1
	for _, threshold in G.FlakeThresholds do
		if value >= threshold then
			flakes += 1
		end
	end
	return math.clamp(flakes, 1, MAX_FLAKES)
end

-- Note détaillée (fonction pure : même état -> même note).
function SnowGuideRules.Score(input: GuideInput): GuideScore
	local slopesCount = math.max(0, math.floor(finite(input.slopes, 0)))
	local extra = math.clamp(slopesCount - 1, 0, W.MaxExtraSlopes)
	local steps = math.clamp(math.floor(finite(input.schoolSteps, 0)), 0, #W.School)
	-- Arbre v2 (PIS, « note des pistes ») : + slopeNote points (plafond de l'arbre 5) dans le critère, toujours <= 20.
	local slopeNote = math.clamp(finite(input.slopeNote, 0), 0, 5)
	local slopes = criterion(W.Snow * percent(input.snowQuality) / 100 + W.PerExtraSlope * extra + slopeNote)
	local lifts = criterion(W.Lifts * percent(input.wait) / 100)
	local welcome = criterion(W.Welcome * percent(input.welcome) / 100 + (if steps > 0 then W.School[steps] else 0))
	local food = criterion(W.Food * percent(input.food) / 100 + (if input.altBarOpen == true then W.AltBar else 0))
	local beauty = criterion(W.Beauty * percent(input.beauty) / 100)
	local values = { slopes, lifts, welcome, food, beauty }
	local lowest: GuideCriterion = V1.GuideCriteria[1]
	local lowestValue = values[1]
	for index, value in values do
		if value < lowestValue then
			lowestValue = value
			lowest = V1.GuideCriteria[index]
		end
	end
	local score = math.clamp(slopes + lifts + welcome + food + beauty, 0, 100)
	return {
		slopes = slopes,
		lifts = lifts,
		welcome = welcome,
		food = food,
		beauty = beauty,
		score = score,
		computed = SnowGuideRules.FlakesFor(score),
		lowest = lowest,
	}
end

-- Attribut GuideCriteria : « pistes,remontees,accueil,restauration,beaute » (entiers 0..20).
function SnowGuideRules.CriteriaAttribute(score: GuideScore): string
	return `{score.slopes},{score.lifts},{score.welcome},{score.food},{score.beauty}`
end

-- ===== Flocons, primes, effets =====

-- Nouvelle note : 1re visite (note 0) -> FirstVisitFlakes ; ensuite au plus ±MaxStepPerVisit vers la note calculée.
function SnowGuideRules.NextFlakes(current: number, computed: number): number
	local target = math.clamp(math.floor(finite(computed, 1)), 1, MAX_FLAKES)
	local now = math.clamp(math.floor(finite(current, 0)), 0, MAX_FLAKES)
	if now <= 0 then
		return G.FirstVisitFlakes
	end
	local step = math.clamp(target - now, -G.MaxStepPerVisit, G.MaxStepPerVisit)
	return math.clamp(now + step, 1, MAX_FLAKES)
end

-- Prime (centimes) des niveaux atteints pour la 1re fois en passant à `flakes` depuis le meilleur niveau `best`.
function SnowGuideRules.RewardFor(best: number, flakes: number): number
	local from = math.clamp(math.floor(finite(best, 0)), 0, MAX_FLAKES)
	local to = math.clamp(math.floor(finite(flakes, 0)), 0, MAX_FLAKES)
	local cents = 0
	for level = from + 1, to do
		cents += G.Rewards[level] or 0
	end
	return cents
end

-- Attractivité ajoutée par la note EN COURS (0 jusqu'à 2 flocons ; 3 -> +0,05 ; 5 -> +0,15).
function SnowGuideRules.AttractBonus(flakes: number): number
	local above = math.max(0, math.clamp(math.floor(finite(flakes, 0)), 0, MAX_FLAKES) - 2)
	return math.round(above * G.BoostPerFlakeAbove2 * 10_000) / 10_000
end

-- Condition "GuideFlakes<n>" (Config/EconomyAlpha.V1.*.Needs) : n, ou nil si ce n'est pas une condition du Guide.
function SnowGuideRules.FlakesNeed(need: unknown): number?
	if typeof(need) ~= "string" then
		return nil
	end
	local digits = string.match(need, "^GuideFlakes(%d)$")
	return if digits then tonumber(digits) else nil
end

-- Hôtel (lot V1-4) : occupation 0,75 à 1 flocon, + 0,05 par flocon, au plus 0,85 (3 flocons et plus).
function SnowGuideRules.HotelOccupancy(flakes: number): number
	local n = math.clamp(math.floor(finite(flakes, 0)), 0, MAX_FLAKES)
	local value = G.HotelOccupancyMin + G.HotelOccupancyPerFlake * math.max(0, n - 1)
	return math.clamp(math.round(value * 10_000) / 10_000, G.HotelOccupancyMin, G.HotelOccupancyMax)
end

-- Hôtel : recette d'une aube (centimes entiers) = chambres × occupation × prix d'une nuit.
function SnowGuideRules.HotelNightCents(rooms: number, nightCents: number, flakes: number): number
	local count = math.max(0, math.floor(finite(rooms, 0)))
	local price = math.max(0, math.floor(finite(nightCents, 0)))
	return math.round(count * SnowGuideRules.HotelOccupancy(flakes) * price)
end

-- ===== Horloge des visites =====

-- Délai de la visite suivante après une visite : 25 min ± 5 (tirage serveur, borné).
function SnowGuideRules.NextVisitDelay(draw: (number, number) -> number): number
	local low, high = G.PeriodSeconds - G.JitterSeconds, G.PeriodSeconds + G.JitterSeconds
	return math.clamp(math.floor(finite(draw(low, high), G.PeriodSeconds)), low, high)
end

-- Une visite est programmée (ou en cours) ; sinon la 1re attend le 100e client.
function SnowGuideRules.IsScheduled(clock: GuideClock): boolean
	return clock.flakes > 0 or clock.nextVisitIn > 0 or clock.visitLeft > 0
end

local function welcomed(ctx: GuideTickContext): number
	return finite(ctx.skiersWelcomed, 0)
end

-- Rattrapage voulu : (a) mission 4.2 ouverte et note < 2, ou (b) 6 000e client atteint et meilleur niveau < 3.
function SnowGuideRules.CatchUpWanted(clock: GuideClock, ctx: GuideTickContext): boolean
	local mission = ctx.missionOpen == true and clock.flakes < G.CatchUpMissionBelow
	local hotel = welcomed(ctx) >= G.CatchUpSkiers and clock.best < G.CatchUpBestBelow
	return mission or hotel
end

-- Rattrapage appliqué à la prochaine visite (n'avance que si elle est plus loin que CatchUpMaxSeconds) : true si
-- elle a été avancée.
function SnowGuideRules.ApplyCatchUp(clock: GuideClock, ctx: GuideTickContext): boolean
	if clock.visitLeft > 0 or not SnowGuideRules.IsScheduled(clock) then
		return false
	end
	if not SnowGuideRules.CatchUpWanted(clock, ctx) or clock.nextVisitIn <= G.CatchUpMaxSeconds then
		return false
	end
	local drawn = math.floor(finite(ctx.draw(G.CatchUpMinSeconds, G.CatchUpMaxSeconds), G.CatchUpMaxSeconds))
	clock.nextVisitIn = math.clamp(drawn, G.CatchUpMinSeconds, G.CatchUpMaxSeconds)
	return true
end

-- Avance l'horloge de `seconds` (MODIFIE `clock`). Station fermée : rien ne bouge (compte et visite en pause).
-- Événements : "Scheduled" (100e client : 1re visite programmée), "CaughtUp" (rattrapage), "VisitStarted" (le compte
-- est arrivé à 0 : visite de VisitSeconds ; nextVisitIn = 1 dans le profil pendant la visite), "VisitDone" (fin de la
-- visite : l'appelant calcule la note et appelle Conclude).
function SnowGuideRules.Tick(clock: GuideClock, seconds: number, ctx: GuideTickContext): GuideTickEvent
	if ctx.open ~= true or typeof(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 then
		return "None"
	end
	if clock.visitLeft > 0 then
		clock.visitLeft = math.max(0, clock.visitLeft - seconds)
		return if clock.visitLeft <= 0 then "VisitDone" else "None"
	end
	if not SnowGuideRules.IsScheduled(clock) then
		if welcomed(ctx) >= G.FirstVisitAfterSkiers then
			clock.nextVisitIn = G.FirstVisitAfterSeconds
			return "Scheduled"
		end
		return "None"
	end
	local event: GuideTickEvent = if SnowGuideRules.ApplyCatchUp(clock, ctx) then "CaughtUp" else "None"
	clock.nextVisitIn = math.max(0, clock.nextVisitIn - seconds)
	if clock.nextVisitIn <= 0 then
		clock.visitLeft = G.VisitSeconds
		clock.nextVisitIn = 1 -- sauvegardé pendant la visite : elle recommence entièrement à la session suivante
		return "VisitStarted"
	end
	return event
end

-- Fin de visite (MODIFIE `clock`) : nouvelle note (±1 au plus, 1re = 1), meilleur niveau relevé, prime due, visite
-- suivante tirée. L'appelant relève `best` AVANT de verser la prime (état avant argent).
function SnowGuideRules.Conclude(clock: GuideClock, computed: number, draw: (number, number) -> number): GuideOutcome
	local previous = math.clamp(math.floor(finite(clock.flakes, 0)), 0, MAX_FLAKES)
	local best = math.clamp(math.floor(finite(clock.best, 0)), previous, MAX_FLAKES)
	local flakes = SnowGuideRules.NextFlakes(previous, computed)
	local reward = SnowGuideRules.RewardFor(best, flakes)
	local newBest = math.max(best, flakes)
	clock.flakes = flakes
	clock.best = newBest
	clock.visitLeft = 0
	clock.nextVisitIn = SnowGuideRules.NextVisitDelay(draw)
	return {
		previous = previous,
		flakes = flakes,
		best = newBest,
		bestRaised = newBest > best,
		rewardCents = reward,
		nextVisitIn = clock.nextVisitIn,
	}
end

return table.freeze(SnowGuideRules)
