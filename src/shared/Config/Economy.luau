--!strict
-- Economy (Config) : valeurs chiffrées de l'économie du prototype D3 (GDD v1.1 §5-§6, D11). Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
-- Table gelée en profondeur. Lue par les services serveur (prix, primes) et par le client (affichage seulement :
-- le serveur ne lit jamais un prix envoyé par le client).
--
-- Conventions :
-- - MONTANTS en CENTIMES ENTIERS (5,00 € = 500). Affichage : Utilities/Format.Money.
-- - Distances en MÈTRES (conversion en studs : Config/World.MetersToStuds, jalon 4), durées en secondes.
-- - D11 / DEC-012 : aucun revenu continu sans clients (pas d'aide de la commune), primes ponctuelles seulement,
--   aucun bonus ni multiplicateur vendu en Robux. DEC-011 / DEC-013 : gains hors ligne à 0 jusqu'à l'alpha.
-- - Tous les blocs sont lus depuis le jalon 5 : Visitors, Satisfaction, Reputation, Prices et les temps de
--   service par Utilities/VisitorRules (simulation des visiteurs) ; Level2Cost par EconomyRules.UpgradeCost.
-- - Valeurs ajoutées au jalon 5 et validées par game-economy (GDD v1.2) : Visitors.HappyBubbleSatisfaction,
--   Reputation.GiftsPerStar.
-- - Règle E4-03 (GDD v1.2 §5) : RefundCeilings = plafond HISTORIQUE du prix payé par genre (ne peut que monter) ;
--   la borne de `paid` vaut max(plafond, prix actuel) (EconomyRules.MaxPaid). Vérifié au chargement : chaque
--   plafond >= prix complet actuel du genre (tous niveaux).
-- Cohérence vérifiée au chargement (assert) et par tests/unit/Economy.spec.

local ConfigChecks = require(script.Parent.Parent.Utilities.ConfigChecks)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local VisitorCodec = require(script.Parent.Parent.Utilities.VisitorCodec)

type ObjectiveSpec = EconomyTypes.ObjectiveSpec

export type SlopeConfig = {
	BaseCost: number, -- centimes
	CostPerMeter: number, -- centimes par mètre, longueur arrondie au mètre supérieur
	MinLength: number, -- m
	MaxLength: number, -- m
	MinPoints: number,
	MaxPoints: number,
	StationReach: number, -- m : départ/arrivée à au plus cette distance des gares
	-- Pente moyenne (fraction) à partir de laquelle la piste prend la couleur (verte en dessous de Blue).
	BlueGradient: number,
	RedGradient: number,
	BlackGradient: number,
}

export type LiftConfig = {
	Cost: number, -- centimes
	Level2Cost: number, -- centimes (amélioration)
	SpeedMps: number,
	IntervalSeconds: number, -- une perche toutes les N s (niv. 1)
	Level2IntervalSeconds: number,
	MinLength: number, -- m
	MaxLength: number, -- m
	PylonSpacing: number, -- m
}

export type ServiceBuildingConfig = {
	Cost: number, -- centimes
	Level2Cost: number, -- centimes (amélioration)
	ServiceSeconds: number,
	Level2ServiceSeconds: number,
}

export type CafeConfig = {
	Cost: number, -- centimes
	Level2Cost: number, -- centimes (amélioration)
	ServiceSeconds: number,
	Level2ServiceSeconds: number,
	QueueSkip: number, -- un visiteur saute le café si la file atteint cette longueur
}

export type DecorConfig = {
	Tree: number, -- centimes
	Bench: number,
	Lamp: number,
}

export type PricesConfig = {
	LiftPass: number, -- centimes, forfait débutant payé au 1er passage à la gare aval
	Rental: number,
	Cafe: number, -- chocolat chaud
	CafeLevel2: number, -- chocolat viennois
}

export type VisitorsConfig = {
	ArrivalBasePerMinute: number,
	ArrivalPerReputation: number,
	MaxSimulated: number,
	MaxVisible: number,
	Descents: number,
	NoGearShare: number, -- part des visiteurs qui arrivent sans matériel
	WalkInSeconds: number,
	WalkOutSeconds: number,
	SkiSpeed: number, -- m/s
	-- Jalon 5 (validé GDD v1.2) : satisfaction prévue à partir de laquelle un skieur affiche la bulle
	-- « Super piste ! » pendant sa dernière descente (cosmétique, aucun effet sur l'argent).
	HappyBubbleSatisfaction: number,
}

export type SatisfactionConfig = {
	Base: number,
	LostVisitor: number, -- satisfaction d'un visiteur reparti faute de location
	DecorEach: number,
	MaxDecor: number,
	SlopeBonusMax: number, -- de 0 (piste de MinLength) à SlopeBonusMax (piste de MaxLength)
	CafeServed: number,
	CafeServedLevel2: number,
	NoCafe: number, -- négatif : pas de café ou file trop longue
	RentalLevel2Bonus: number, -- GDD « Satisfaction.Level2Bonus » (location niv. 2)
	WaitFreeSeconds: number,
	WaitStepSeconds: number,
	WaitMalusMax: number,
}

export type ReputationConfig = {
	Start: number,
	Min: number,
	Max: number,
	Smoothing: number,
	Stars: { number }, -- paliers croissants (1, 2, 3 étoiles)
	-- Jalon 5 (validé GDD v1.2) : décorations offertes à chaque palier atteint (la prochaine décoration posée,
	-- au choix du joueur, est gratuite et marquée « offerte » : remboursement 0 €).
	GiftsPerStar: number,
}

-- Règle E4-03 : plafond historique du prix payé par genre (centimes). Valeurs qui ne peuvent QUE monter
-- (tests/unit/Economy.spec fige les minimums). Clés = genres du GDD (le téléski sauvegardé "TBar" -> Lift).
export type RefundCeilingsConfig = {
	Slope: number,
	Lift: number,
	Rental: number,
	Cafe: number,
	Tree: number,
	Bench: number,
	Lamp: number,
}

export type OfflineIncomeConfig = {
	Rate: number, -- fraction du revenu ; 0 jusqu'à l'alpha (DEC-013)
	MaxHours: number,
}

-- Garde-fous techniques (Lead Luau) : journalisés comme anomalies, jamais bloquants pour un crédit valide.
export type GuardsConfig = {
	LargeCreditCents: number, -- un crédit unique au-delà est journalisé ("largeCredit")
	EarnedPerMinuteWarnCents: number, -- gains Customer + Objective sur une fenêtre de 60 s au-delà : "earnRate"
}

export type EconomyConfig = {
	StartingBalance: number, -- centimes
	Slope: SlopeConfig,
	Lift: LiftConfig,
	Rental: ServiceBuildingConfig,
	Cafe: CafeConfig,
	Decor: DecorConfig,
	Prices: PricesConfig,
	Visitors: VisitorsConfig,
	Satisfaction: SatisfactionConfig,
	Reputation: ReputationConfig,
	Objectives: { ObjectiveSpec }, -- ordre = ordre d'affichage
	DemolishRefundPercent: number, -- % du prix payé (améliorations comprises)
	GiftedRefundPercent: number, -- objet offert (palier de réputation)
	RefundCeilings: RefundCeilingsConfig,
	OfflineIncome: OfflineIncomeConfig,
	Guards: GuardsConfig,
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local Economy: EconomyConfig = deepFreeze({
	StartingBalance = 18_000, -- 180,00 € = piste la plus longue (80 €) + téléski (100 €)

	Slope = {
		BaseCost = 4_000, -- 40,00 €
		CostPerMeter = 10, -- 0,10 €/m -> 55 à 80 € pour 150 à 400 m
		MinLength = 150,
		MaxLength = 400,
		MinPoints = 3,
		MaxPoints = 10,
		StationReach = 30,
		BlueGradient = 0.15,
		RedGradient = 0.25,
		BlackGradient = 0.40,
	},

	Lift = {
		Cost = 10_000, -- 100,00 €
		Level2Cost = 15_000, -- 150,00 €
		SpeedMps = 4,
		IntervalSeconds = 9,
		Level2IntervalSeconds = 5,
		MinLength = 150,
		MaxLength = 350,
		PylonSpacing = 40,
	},

	Rental = {
		Cost = 4_500, -- 45,00 €
		Level2Cost = 12_000, -- 120,00 €
		ServiceSeconds = 10,
		Level2ServiceSeconds = 6,
	},

	Cafe = {
		Cost = 10_000, -- 100,00 €
		Level2Cost = 10_000, -- 100,00 €
		ServiceSeconds = 8,
		Level2ServiceSeconds = 5,
		QueueSkip = 6,
	},

	Decor = {
		Tree = 300, -- 3,00 €
		Bench = 500, -- 5,00 €
		Lamp = 800, -- 8,00 €
	},

	Prices = {
		LiftPass = 500, -- 5,00 €
		Rental = 300, -- 3,00 €
		Cafe = 200, -- 2,00 €
		CafeLevel2 = 250, -- 2,50 €
	},

	Visitors = {
		ArrivalBasePerMinute = 2,
		ArrivalPerReputation = 0.04,
		MaxSimulated = 40,
		MaxVisible = 15,
		Descents = 2,
		NoGearShare = 0.5,
		WalkInSeconds = 20,
		WalkOutSeconds = 15,
		SkiSpeed = 8,
		HappyBubbleSatisfaction = 70, -- validé (GDD v1.2)
	},

	Satisfaction = {
		Base = 60,
		LostVisitor = 30,
		DecorEach = 1,
		MaxDecor = 10,
		SlopeBonusMax = 10,
		CafeServed = 10,
		CafeServedLevel2 = 15,
		NoCafe = -5,
		RentalLevel2Bonus = 5,
		WaitFreeSeconds = 30,
		WaitStepSeconds = 3,
		WaitMalusMax = 40,
	},

	Reputation = {
		Start = 40,
		Min = 0,
		Max = 100,
		Smoothing = 0.05,
		Stars = { 50, 65, 80 },
		GiftsPerStar = 1, -- validé (GDD v1.2) : 1 décoration au choix par palier
	},

	-- GDD §5 : une seule ligne affichée (le premier objectif non réussi), validation dans n'importe quel ordre,
	-- prime versée une seule fois par sauvegarde. Primes : 5, 10, 15, 30, 40, 40, 50, 60, 80, 90 €.
	Objectives = {
		{ id = "TraceSlope", text = "Trace ta piste", reward = 500, condition = "SlopePlaced" },
		{
			id = "OpenStation",
			text = "Installe le téléski et ouvre ta station",
			reward = 1_000,
			condition = "StationOpen",
		},
		{
			id = "BuildRental",
			text = "Plus personne ne repart : construis la location",
			reward = 1_500,
			condition = "RentalPlaced",
		},
		{
			id = "BuildCafe",
			text = "Réchauffe tes skieurs : construis le café",
			reward = 3_000,
			condition = "CafePlaced",
		},
		{
			id = "Star1",
			text = "Atteins 1 étoile de réputation",
			reward = 4_000,
			condition = "Reputation",
			threshold = 50,
		},
		{
			id = "UpgradeLift",
			text = "Fais fondre la file : améliore le téléski",
			reward = 4_000,
			condition = "LiftLevel",
			threshold = 2,
		},
		{
			id = "Serve50Chocolates",
			text = "Sers 50 chocolats chauds",
			reward = 5_000,
			condition = "ChocolatesServed",
			threshold = 50,
		},
		{
			id = "Star2",
			text = "Atteins 2 étoiles de réputation",
			reward = 6_000,
			condition = "Reputation",
			threshold = 65,
		},
		{
			id = "Star3",
			text = "Atteins 3 étoiles de réputation",
			reward = 8_000,
			condition = "Reputation",
			threshold = 80,
		},
		{
			id = "Welcome100Skiers",
			text = "Accueille 100 skieurs",
			reward = 9_000,
			condition = "SkiersWelcomed",
			threshold = 100,
		},
	},

	DemolishRefundPercent = 100,
	GiftedRefundPercent = 0,

	-- Règle E4-03 (GDD v1.2 §5, §6) : prix les plus hauts jamais publiés, tous niveaux compris. NE JAMAIS BAISSER.
	RefundCeilings = {
		Slope = 8_000, -- 80,00 € : 40 € + 0,10 €/m x 400 m
		Lift = 25_000, -- 250,00 € : 100 € + niv. 2 150 €
		Rental = 16_500, -- 165,00 € : 45 € + 120 €
		Cafe = 20_000, -- 200,00 € : 100 € + 100 €
		Tree = 300, -- 3,00 €
		Bench = 500, -- 5,00 €
		Lamp = 800, -- 8,00 €
	},

	OfflineIncome = {
		Rate = 0, -- DEC-013 : coupé jusqu'à l'alpha
		MaxHours = 0,
	},

	Guards = {
		LargeCreditCents = 30_000, -- 300,00 € : au-dessus du plus gros crédit légitime (remboursement téléski niv. 2 = 250 €)
		-- 600,00 €/min : au-dessus de « revenu clients max simulé (50 €/min) + les 10 primes dans la même minute (420 €) »
		EarnedPerMinuteWarnCents = 60_000,
	},
} :: EconomyConfig)

-- Cohérence minimale au chargement (un échec ici casse le require : erreur visible immédiatement).
local function isPositiveInteger(value: number): boolean
	return value == value and value > 0 and value ~= math.huge and math.floor(value) == value
end

do
	local seen: { [string]: boolean } = {}
	for index, objective in Economy.Objectives do
		assert(not seen[objective.id], `[Config.Economy] Objectif en double : {objective.id}`)
		seen[objective.id] = true
		assert(isPositiveInteger(objective.reward), `[Config.Economy] Prime invalide (objectif {index})`)
	end
	assert(isPositiveInteger(Economy.StartingBalance), "[Config.Economy] StartingBalance invalide")
	assert(Economy.OfflineIncome.Rate == 0, "[Config.Economy] Gains hors ligne interdits avant l'alpha (DEC-013)")
	-- Correctif QA E3-05 : pourcentages de remboursement dans [0, 100], offert <= payé.
	local refundProblem = ConfigChecks.RefundPercents(Economy.DemolishRefundPercent, Economy.GiftedRefundPercent)
	if refundProblem then
		error(refundProblem)
	end
	-- Jalon 4 : bornes de la piste et du téléski utilisables par SlopeRules / LiftRules.
	local slope, lift = Economy.Slope, Economy.Lift
	assert(
		slope.MinPoints >= 2 and slope.MaxPoints >= slope.MinPoints,
		"[Config.Economy] Slope.Min/MaxPoints invalides"
	)
	assert(slope.MinLength > 0 and slope.MaxLength >= slope.MinLength, "[Config.Economy] Slope.Min/MaxLength invalides")
	assert(lift.MinLength > 0 and lift.MaxLength >= lift.MinLength, "[Config.Economy] Lift.Min/MaxLength invalides")
	assert(slope.StationReach > 0 and lift.PylonSpacing > 0, "[Config.Economy] StationReach / PylonSpacing invalides")
	assert(
		isPositiveInteger(slope.BaseCost) and isPositiveInteger(lift.Cost),
		"[Config.Economy] prix piste / téléski"
	)
	assert(
		slope.CostPerMeter >= 0 and math.floor(slope.CostPerMeter) == slope.CostPerMeter,
		"[Config.Economy] CostPerMeter"
	)
	-- Jalon 5 : visiteurs, prix clients, améliorations, réputation (utilisés par VisitorRules).
	local visitors, reputation, prices = Economy.Visitors, Economy.Reputation, Economy.Prices
	assert(
		isPositiveInteger(visitors.MaxSimulated) and isPositiveInteger(visitors.MaxVisible),
		"[Config.Economy] Visitors.MaxSimulated / MaxVisible"
	)
	assert(
		visitors.MaxSimulated <= VisitorCodec.MaxVisitors,
		"[Config.Economy] Visitors.MaxSimulated > 255 (instantané sur 1 octet)"
	)
	-- Correctif QA E5-02 : l'instantané VisitorState doit tenir dans un UnreliableRemoteEvent (sinon jeté sans erreur).
	local snapshotProblem = ConfigChecks.SnapshotSize(
		visitors.MaxSimulated,
		VisitorCodec.HeaderBytes,
		VisitorCodec.VisitorBytes,
		VisitorCodec.MaxBytes
	)
	if snapshotProblem then
		error(snapshotProblem)
	end
	assert(visitors.NoGearShare >= 0 and visitors.NoGearShare <= 1, "[Config.Economy] Visitors.NoGearShare")
	assert(isPositiveInteger(visitors.Descents), "[Config.Economy] Visitors.Descents")
	assert(visitors.SkiSpeed > 0 and lift.SpeedMps > 0, "[Config.Economy] vitesses")
	for _, price in { prices.LiftPass, prices.Rental, prices.Cafe, prices.CafeLevel2 } do
		assert(isPositiveInteger(price), "[Config.Economy] Prices : centimes entiers > 0")
	end
	for _, cost in { lift.Level2Cost, Economy.Rental.Level2Cost, Economy.Cafe.Level2Cost } do
		assert(isPositiveInteger(cost), "[Config.Economy] Level2Cost : centimes entiers > 0")
	end
	assert(
		reputation.Min <= reputation.Start and reputation.Start <= reputation.Max,
		"[Config.Economy] Reputation.Start hors bornes"
	)
	assert(reputation.Smoothing > 0 and reputation.Smoothing <= 1, "[Config.Economy] Reputation.Smoothing")
	for index, threshold in reputation.Stars do
		assert(index == 1 or threshold > reputation.Stars[index - 1], "[Config.Economy] Reputation.Stars croissant")
	end
	assert(
		reputation.GiftsPerStar >= 0 and math.floor(reputation.GiftsPerStar) == reputation.GiftsPerStar,
		"[Config.Economy] Reputation.GiftsPerStar"
	)
	-- Règle E4-03 : chaque plafond historique >= prix complet actuel du genre (pose + améliorations).
	local ceilingProblem = ConfigChecks.RefundCeilings(Economy.RefundCeilings :: any, {
		Slope = slope.BaseCost + slope.CostPerMeter * math.ceil(slope.MaxLength),
		Lift = lift.Cost + lift.Level2Cost,
		Rental = Economy.Rental.Cost + Economy.Rental.Level2Cost,
		Cafe = Economy.Cafe.Cost + Economy.Cafe.Level2Cost,
		Tree = Economy.Decor.Tree,
		Bench = Economy.Decor.Bench,
		Lamp = Economy.Decor.Lamp,
	})
	if ceilingProblem then
		error(ceilingProblem)
	end
end

return Economy
