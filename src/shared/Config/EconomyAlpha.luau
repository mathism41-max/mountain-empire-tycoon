--!strict
-- EconomyAlpha (Config) : valeurs chiffrées de la phase 4 (alpha), spec docs/design/PHASE4_ALPHA_SPEC.md §4, validées par DEC-029. Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
-- Module séparé de Config/Economy (prototype, en jeu) : RIEN ici ne change le jeu actuel. Chaque lot de l'alpha
-- (2 à 7) branche ses valeurs quand il code sa fonctionnalité ; d'ici là, aucun service ne lit ce module (sauf
-- DayCycle, lot 1, sans effet économique).
--
-- Conventions (comme Config/Economy) : MONTANTS en CENTIMES ENTIERS, distances en MÈTRES, durées en SECONDES,
-- parts et multiplicateurs en fractions (0,25 = 25 %). Table gelée en profondeur, cohérence vérifiée au chargement
-- (assert) et par tests/unit/AlphaSocle.spec.
-- Valeurs marquées « à recaler » : dépendent du GDD v1.3 (usure, notes) et de la simulation alpha (lot 2 et lot 9).
-- Contradiction relevée (non tranchée) : l'objectif 14 de la spec (« Accueille 200 skieurs », 120 €) existe déjà en
-- phase 3 (Welcome200Skiers, 110 €, Config/Economy) : voir AlphaObjectives ci-dessous.

local ConfigChecks = require(script.Parent.Parent.Utilities.ConfigChecks)
local VisitorCodec = require(script.Parent.Parent.Utilities.VisitorCodec)

export type AlphaVisitorsConfig = {
	MaxSimulated: number, -- 80 visiteurs simulés par vallée (affichés : toujours 15, ou 10 sur tactile en qualité basse)
}

export type AttractConfig = {
	SecondSlopeOtherColor: number, -- +0,30 au multiplicateur d'arrivées (2 + 0,04 x réputation)
	SecondSlopeSameColor: number, -- +0,10
	ThirdSlope: number, -- +0,15
	Chairlift: number, -- +0,50
	School: number, -- +0,15
	SchoolLevel2: number, -- +0,05 en plus
	Hotel: number, -- +0,20
	LengthFreeMeters: number, -- longueur sans bonus (150 m)
	LengthPer50m: number, -- +0,03 par tranche de 50 m au-delà
	LengthMaxPerSlope: number, -- au plus +0,15 par piste
}

export type ChairConfig = {
	Cost: number, -- centimes
	Capacity: number, -- places par siège
	IntervalSeconds: number, -- un siège toutes les n s
	SpeedMps: number,
	MinLength: number, -- m
	MaxLength: number, -- m
}

export type LiftPassConfig = { OneLift: number, TwoLifts: number } -- centimes

export type SchoolConfig = {
	Cost: number,
	Level2Cost: number,
	Level2AfterSkiers: number, -- skieurs accueillis pour débloquer le niv. 2
	Share: number, -- part des visiteurs qui prennent un cours
	ShareLevel2: number,
	LessonPrice: number, -- centimes
}

export type BarConfig = { Cost: number, Share: number, Price: number }

export type HotelConfig = {
	Cost: number,
	Level2Cost: number,
	UnlockFlakes: number, -- flocons du Guide pour construire
	Level2Flakes: number,
	Rooms: number,
	RoomsLevel2: number,
	NightPrice: number, -- centimes par chambre et par nuit
	NightPriceLevel2: number,
	OccupancyBase: number, -- occupation = min(OccupancyMax ; OccupancyBase + OccupancyPerFlake x flocons)
	OccupancyPerFlake: number,
	OccupancyMax: number,
}

export type NightLightsConfig = { Cost: number }

export type DayCycleConfig = {
	DaySeconds: number, -- 15 min de jour
	NightSeconds: number, -- 5 min de nuit
	NightArrivalFactor: number, -- arrivées la nuit sans éclairage (0,6) ; avec éclairage : 1
	AnchorOffset: number, -- décalage du repère (os.time()) : jour 0 = aube à os.time() = AnchorOffset
	DawnClock: number, -- heure affichée à l'aube (Lighting.ClockTime, point d'accroche client)
	DuskClock: number, -- heure affichée au crépuscule
}

export type StaffConfig = {
	Salary: { [string]: number }, -- centimes par minute de station ouverte, par rôle (grade 1)
	SalaryFactor: { number }, -- multiplicateur du salaire par grade (1 ; 1,25 ; 1,5)
	TrainCost: { number }, -- centimes : [2] = passage au grade 2, [3] = grade 3 ([1] = embauche, gratuite)
	GroomQuality: { number }, -- qualité d'un damage du dameur par grade (à recaler sur l'usure du GDD v1.3)
	ServiceTimeFactor: number, -- temps de service avec serveur ou guichetier (0,6 = -40 %)
}

export type GuideConfig = {
	PeriodSeconds: number, -- visite toutes les 25 min de station ouverte
	JitterSeconds: number, -- ± 5 min (tirage serveur)
	FirstVisitAfterSeconds: number, -- 10 min après l'objectif Welcome100Skiers
	VisitSeconds: number, -- durée de la visite (≈ 5 min)
	FlakeThresholds: { number }, -- note sur 100 -> flocons : < [1] : 1 ; < [2] : 2 ; < [3] : 3 ; < [4] : 4 ; sinon 5 (à recaler)
	Rewards: { number }, -- centimes par niveau atteint pour la 1re fois, indice = flocons (1 : 0)
	BoostPerFlakeAbove2: number, -- +10 % d'arrivées par flocon au-delà de 2
	BoostOpenSeconds: number, -- pendant 60 min de station ouverte
}

export type MultipliersConfig = {
	Cap: number, -- somme des multiplicateurs temporaires d'arrivées au plus +50 %
	Powder: number, -- +15 % le jour qui suit une chute de neige
	PowderSeconds: number, -- un jour de jeu (20 min)
	SnowfallEveryNights: number, -- une nuit sur trois
}

export type ChaletConfig = {
	Cost: number, -- 2 400 €
	UnlockStars: number,
	DecorMinCost: number, -- mobilier 50 € à 500 € (cosmétique)
	DecorMaxCost: number,
	NotebookRadiusMeters: number, -- carnet du gardien : découvertes non trouvées à moins de 150 m
}

export type OfflineConfig = {
	Rate: number, -- 15 % du revenu de référence
	PerRole: number, -- +5 % par rôle d'employé occupé
	MaxRate: number, -- au plus 25 %
	MaxSeconds: number, -- plafond d'absence comptée (2 h)
	MinAbsenceSeconds: number, -- rien sous 5 min
	RefWindowSeconds: number, -- revenu de référence : 10 dernières minutes de station ouverte
}

export type ReturnRewardConfig = {
	PeriodSeconds: number, -- une récompense par tranche de 20 h réelles
	MaxStack: number, -- cumul jusqu'à 3
	RevenueMinutes: number, -- 3 min du revenu de référence
	MinCents: number, -- au moins 15 €
	Chests: number, -- 1 coffre par récompense
}

export type ChestsConfig = {
	OddsPercent: { [string]: number }, -- chances par rareté, en points de pourcentage entiers (total 100)
	ItemsPerRarity: { [string]: number }, -- objets de collection en alpha (12 / 7 / 4 / 1 = 24)
	DuplicateShards: { [string]: number }, -- éclats pour un doublon
	CraftShards: { [string]: number }, -- éclats pour choisir un objet manquant à l'atelier
	OpenSeconds: number, -- animation d'ouverture (passable), résultat tiré AVANT
	CoopActionsForChest: number, -- bonus de coopération : 1 coffre par jour après 5 actions
}

export type CollaboratorConfig = {
	SpendShare: number, -- 10 % du solde du propriétaire au moment de l'accord
	SpendCapCents: number, -- au plus 5 000 € par session
}

-- Objectif de l'alpha (données seulement ; branché dans Config/Economy.Objectives par les lots 2 et 3).
-- existing : identifiant DÉJÀ présent en phase 3 (aucun nouvel objectif créé, prime inchangée : voir contradiction).
export type AlphaObjective = {
	rank: number, -- numéro dans la spec (11..23)
	id: string,
	text: string,
	reward: number, -- centimes (0 : coffre ou prime du Guide)
	unlocks: string?,
	existing: boolean?,
}

export type EconomyAlphaConfig = {
	Visitors: AlphaVisitorsConfig,
	Attract: AttractConfig,
	Chair: ChairConfig,
	LiftPass: LiftPassConfig,
	School: SchoolConfig,
	Bar: BarConfig,
	Hotel: HotelConfig,
	NightLights: NightLightsConfig,
	DayCycle: DayCycleConfig,
	Staff: StaffConfig,
	Guide: GuideConfig,
	Multipliers: MultipliersConfig,
	Chalet: ChaletConfig,
	Offline: OfflineConfig,
	ReturnReward: ReturnRewardConfig,
	Chests: ChestsConfig,
	Collaborator: CollaboratorConfig,
	Objectives: { AlphaObjective },
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in value :: any do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

local EconomyAlpha: EconomyAlphaConfig = deepFreeze({
	Visitors = {
		MaxSimulated = 80, -- à mesurer (risque R1, VisitorService <= 1 ms par tic pour 6 vallées)
	},

	Attract = {
		SecondSlopeOtherColor = 0.30,
		SecondSlopeSameColor = 0.10,
		ThirdSlope = 0.15,
		Chairlift = 0.50,
		School = 0.15,
		SchoolLevel2 = 0.05,
		Hotel = 0.20,
		LengthFreeMeters = 150,
		LengthPer50m = 0.03,
		LengthMaxPerSlope = 0.15,
	},

	Chair = {
		Cost = 120_000, -- 1 200,00 €
		Capacity = 4,
		IntervalSeconds = 8, -- 7,5 sièges par minute = 30 places, soit 15 skieurs/min pour 2 descentes
		SpeedMps = 5,
		MinLength = 150,
		MaxLength = 400,
	},

	LiftPass = {
		OneLift = 500, -- 5,00 € (= Config/Economy.Prices.LiftPass)
		TwoLifts = 800, -- 8,00 €
	},

	School = {
		Cost = 50_000,
		Level2Cost = 60_000,
		Level2AfterSkiers = 1_000,
		Share = 0.25,
		ShareLevel2 = 0.35,
		LessonPrice = 1_200,
	},

	Bar = {
		Cost = 50_000,
		Share = 0.5,
		Price = 400, -- vin chaud ou soupe
	},

	Hotel = {
		Cost = 140_000,
		Level2Cost = 125_000,
		UnlockFlakes = 3,
		Level2Flakes = 5,
		Rooms = 16,
		RoomsLevel2 = 24,
		NightPrice = 4_500,
		NightPriceLevel2 = 7_000,
		OccupancyBase = 0.4,
		OccupancyPerFlake = 0.1,
		OccupancyMax = 0.9,
	},

	NightLights = {
		Cost = 30_000,
	},

	DayCycle = {
		DaySeconds = 15 * 60,
		NightSeconds = 5 * 60,
		NightArrivalFactor = 0.6,
		AnchorOffset = 0,
		DawnClock = 7, -- 7 h
		DuskClock = 19, -- 19 h
	},

	Staff = {
		Salary = { SnowGroomer = 300, Waiter = 200, Cashier = 200 },
		SalaryFactor = { 1, 1.25, 1.5 },
		TrainCost = { 0, 25_000, 75_000 },
		GroomQuality = { 0.7, 0.8, 0.9 }, -- à recaler (GDD v1.3, usure)
		ServiceTimeFactor = 0.6,
	},

	Guide = {
		PeriodSeconds = 25 * 60,
		JitterSeconds = 5 * 60,
		FirstVisitAfterSeconds = 10 * 60,
		VisitSeconds = 5 * 60,
		FlakeThresholds = { 30, 50, 70, 85 }, -- à recaler (notes v1.3)
		Rewards = { 0, 10_000, 25_000, 50_000, 90_000 },
		BoostPerFlakeAbove2 = 0.10,
		BoostOpenSeconds = 60 * 60,
	},

	Multipliers = {
		Cap = 0.5,
		Powder = 0.15,
		PowderSeconds = 20 * 60,
		SnowfallEveryNights = 3,
	},

	Chalet = {
		Cost = 240_000,
		UnlockStars = 1,
		DecorMinCost = 5_000,
		DecorMaxCost = 50_000,
		NotebookRadiusMeters = 150,
	},

	Offline = {
		Rate = 0.15,
		PerRole = 0.05,
		MaxRate = 0.25,
		MaxSeconds = 2 * 3600,
		MinAbsenceSeconds = 5 * 60,
		RefWindowSeconds = 10 * 60,
	},

	ReturnReward = {
		PeriodSeconds = 20 * 3600,
		MaxStack = 3,
		RevenueMinutes = 3,
		MinCents = 1_500,
		Chests = 1,
	},

	Chests = {
		OddsPercent = { Common = 70, Rare = 22, Epic = 7, Legendary = 1 },
		ItemsPerRarity = { Common = 12, Rare = 7, Epic = 4, Legendary = 1 },
		DuplicateShards = { Common = 5, Rare = 15, Epic = 40, Legendary = 120 },
		CraftShards = { Common = 20, Rare = 60, Epic = 160, Legendary = 480 },
		OpenSeconds = 3,
		CoopActionsForChest = 5,
	},

	Collaborator = {
		SpendShare = 0.10,
		SpendCapCents = 500_000,
	},

	-- Spec §3 A4. Identifiants proposés (nouveaux) ; l'objectif 14 réutilise Welcome200Skiers (phase 3).
	Objectives = {
		{
			rank = 11,
			id = "SecondSlopeColor",
			text = "Ouvre une 2e piste d'une autre couleur",
			reward = 10_000,
			unlocks = "Chair",
		},
		{ rank = 12, id = "HireStaff", text = "Embauche ton premier employé", reward = 5_000 },
		{
			rank = 13,
			id = "OpenChairlift",
			text = "Ouvre le télésiège",
			reward = 20_000,
			unlocks = "ThirdSlope,NightLights",
		},
		{
			rank = 14,
			id = "Welcome200Skiers",
			text = "Accueille 200 skieurs",
			reward = 12_000,
			unlocks = "School",
			existing = true,
		},
		{ rank = 15, id = "BuildSchool", text = "Construis l'école de ski", reward = 12_000 },
		{
			rank = 16,
			id = "Serve200Chocolates",
			text = "Sers 200 chocolats",
			reward = 15_000,
			unlocks = "AltitudeBar",
		},
		{ rank = 17, id = "BuildAltitudeBar", text = "Construis le bar d'altitude", reward = 20_000 },
		{ rank = 18, id = "BuyTreehouse", text = "Achète ta cabane dans les arbres", reward = 0 },
		{ rank = 19, id = "GuideFlakes2", text = "Obtiens 2 flocons du Guide des Neiges", reward = 0 },
		{ rank = 20, id = "GuideFlakes3", text = "Obtiens 3 flocons", reward = 0, unlocks = "Hotel" },
		{ rank = 21, id = "BuildHotel", text = "Construis ton premier hôtel", reward = 45_000 },
		{ rank = 22, id = "OpenThirdSlope", text = "Ouvre une 3e piste", reward = 40_000 },
		{
			rank = 23,
			id = "Welcome1000Skiers",
			text = "Accueille 1 000 skieurs",
			reward = 50_000,
			unlocks = "SchoolLevel2",
		},
	},
} :: EconomyAlphaConfig)

-- ===== Cohérence au chargement (un échec casse le require : erreur visible immédiatement) =====

local function isPositiveInteger(value: number): boolean
	return value == value and value > 0 and value ~= math.huge and math.floor(value) == value
end

local function isFraction(value: number): boolean
	return value == value and value >= 0 and value <= 1
end

do
	local a = EconomyAlpha
	-- 80 visiteurs : entier, instantané VisitorState sur 1 octet de compte et sous la limite d'un
	-- UnreliableRemoteEvent (13 + 6 x 80 = 493 octets <= 900, ConfigChecks.SnapshotSize, correctif QA E5-02).
	assert(a.Visitors.MaxSimulated <= VisitorCodec.MaxVisitors, "[Config.EconomyAlpha] Visitors.MaxSimulated > 255")
	local snapshotProblem = ConfigChecks.SnapshotSize(
		a.Visitors.MaxSimulated,
		VisitorCodec.HeaderBytes,
		VisitorCodec.VisitorBytes,
		VisitorCodec.MaxBytes
	)
	if snapshotProblem then
		error(snapshotProblem)
	end
	for _, price in
		{
			a.Chair.Cost,
			a.LiftPass.OneLift,
			a.LiftPass.TwoLifts,
			a.School.Cost,
			a.School.Level2Cost,
			a.School.LessonPrice,
			a.Bar.Cost,
			a.Bar.Price,
			a.Hotel.Cost,
			a.Hotel.Level2Cost,
			a.Hotel.NightPrice,
			a.Hotel.NightPriceLevel2,
			a.NightLights.Cost,
			a.Chalet.Cost,
			a.Chalet.DecorMinCost,
			a.Chalet.DecorMaxCost,
			a.ReturnReward.MinCents,
			a.Collaborator.SpendCapCents,
		}
	do
		assert(isPositiveInteger(price), "[Config.EconomyAlpha] montant : centimes entiers > 0")
	end
	for _, share in
		{
			a.School.Share,
			a.School.ShareLevel2,
			a.Bar.Share,
			a.Hotel.OccupancyBase,
			a.Hotel.OccupancyPerFlake,
			a.Hotel.OccupancyMax,
			a.DayCycle.NightArrivalFactor,
			a.Staff.ServiceTimeFactor,
			a.Offline.Rate,
			a.Offline.PerRole,
			a.Offline.MaxRate,
			a.Multipliers.Cap,
			a.Multipliers.Powder,
			a.Collaborator.SpendShare,
		}
	do
		assert(isFraction(share), "[Config.EconomyAlpha] part hors de [0, 1]")
	end
	assert(a.Chair.MinLength > 0 and a.Chair.MaxLength >= a.Chair.MinLength, "[Config.EconomyAlpha] Chair longueurs")
	assert(
		isPositiveInteger(a.Chair.Capacity) and a.Chair.IntervalSeconds > 0 and a.Chair.SpeedMps > 0,
		"[Config.EconomyAlpha] Chair débit"
	)
	assert(a.LiftPass.TwoLifts >= a.LiftPass.OneLift, "[Config.EconomyAlpha] forfait 2 remontées >= 1 remontée")
	-- Jour et nuit : durées entières > 0 (horloge os.time() à la seconde).
	assert(
		isPositiveInteger(a.DayCycle.DaySeconds) and isPositiveInteger(a.DayCycle.NightSeconds),
		"[Config.EconomyAlpha] DayCycle durées"
	)
	assert(
		a.DayCycle.AnchorOffset == math.floor(a.DayCycle.AnchorOffset),
		"[Config.EconomyAlpha] DayCycle.AnchorOffset entier"
	)
	assert(
		a.DayCycle.DawnClock >= 0 and a.DayCycle.DuskClock > a.DayCycle.DawnClock and a.DayCycle.DuskClock < 24,
		"[Config.EconomyAlpha] DayCycle horloge"
	)
	-- Employés : 3 rôles, 3 grades.
	for _, role in { "SnowGroomer", "Waiter", "Cashier" } do
		assert(isPositiveInteger(a.Staff.Salary[role] or 0), `[Config.EconomyAlpha] Staff.Salary.{role}`)
	end
	assert(
		#a.Staff.SalaryFactor == 3 and #a.Staff.TrainCost == 3 and #a.Staff.GroomQuality == 3,
		"[Config.EconomyAlpha] Staff grades"
	)
	-- Gains hors ligne (D11 : plafonnés) : taux maximal >= taux de base, absence comptée bornée.
	assert(a.Offline.MaxRate >= a.Offline.Rate, "[Config.EconomyAlpha] Offline.MaxRate")
	assert(
		isPositiveInteger(a.Offline.MaxSeconds) and a.Offline.MinAbsenceSeconds < a.Offline.MaxSeconds,
		"[Config.EconomyAlpha] Offline durées"
	)
	assert(
		isPositiveInteger(a.ReturnReward.PeriodSeconds) and isPositiveInteger(a.ReturnReward.MaxStack),
		"[Config.EconomyAlpha] ReturnReward"
	)
	-- Coffres : chances entières, total exactement 100 ; 24 objets ; doublon et atelier croissants par rareté.
	local total, items = 0, 0
	for _, rarity in { "Common", "Rare", "Epic", "Legendary" } do
		local odds = a.Chests.OddsPercent[rarity]
		assert(odds ~= nil and odds >= 0 and math.floor(odds) == odds, `[Config.EconomyAlpha] Chests.Odds {rarity}`)
		total += odds
		items += a.Chests.ItemsPerRarity[rarity] or 0
		assert(
			isPositiveInteger(a.Chests.DuplicateShards[rarity] or 0)
				and (a.Chests.CraftShards[rarity] or 0) > (a.Chests.DuplicateShards[rarity] or 0),
			`[Config.EconomyAlpha] Chests éclats {rarity}`
		)
	end
	assert(total == 100, "[Config.EconomyAlpha] Chests.OddsPercent : total 100")
	assert(items == 24, "[Config.EconomyAlpha] Chests.ItemsPerRarity : 24 objets")
	-- Guide : seuils croissants dans 0..100, primes croissantes, 5 niveaux.
	local thresholds = a.Guide.FlakeThresholds
	assert(#thresholds == 4 and #a.Guide.Rewards == 5, "[Config.EconomyAlpha] Guide niveaux")
	for index, threshold in thresholds do
		assert(threshold > 0 and threshold <= 100, "[Config.EconomyAlpha] Guide seuil")
		assert(index == 1 or threshold > thresholds[index - 1], "[Config.EconomyAlpha] Guide seuils croissants")
	end
	for index, reward in a.Guide.Rewards do
		assert(reward >= 0 and math.floor(reward) == reward, "[Config.EconomyAlpha] Guide prime")
		assert(index == 1 or reward >= a.Guide.Rewards[index - 1], "[Config.EconomyAlpha] Guide primes croissantes")
	end
	-- Objectifs : identifiants uniques au format sauvegardé, primes entières >= 0.
	local seen: { [string]: boolean } = {}
	for _, objective in a.Objectives do
		assert(not seen[objective.id], `[Config.EconomyAlpha] objectif en double : {objective.id}`)
		seen[objective.id] = true
		assert(#objective.id <= 32 and string.match(objective.id, "^%a[%w_]*$") ~= nil, "[Config.EconomyAlpha] id")
		assert(
			objective.reward >= 0 and math.floor(objective.reward) == objective.reward,
			"[Config.EconomyAlpha] prime"
		)
	end
end

return EconomyAlpha
