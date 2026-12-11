--!strict
-- EconomyAlpha (Config) : valeurs chiffrées de la phase 4 (alpha), spec docs/design/PHASE4_ALPHA_SPEC.md §4, validées par DEC-029. Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
-- Module séparé de Config/Economy (prototype, en jeu). Chaque lot branche ses valeurs quand il code sa fonctionnalité.
-- Lu en jeu : DayCycle, Chair, LiftPass, Attract (domaine), Offline (OfflineService, lot V1-1, DEC-066), Guide
-- (GuideService et Utilities/SnowGuideRules, lot V1-G, DEC-067). Section V1 :
-- valeurs de docs/design/CONTENU_V1.md (DEC-066), branchées par les lots V1-2 à V1-6.
--
-- Conventions (comme Config/Economy) : MONTANTS en CENTIMES ENTIERS, distances en MÈTRES, durées en SECONDES,
-- parts et multiplicateurs en fractions (0,25 = 25 %). Table gelée en profondeur, cohérence vérifiée au chargement
-- (assert) et par tests/unit/AlphaSocle.spec.
-- Valeurs marquées « à recaler » : dépendent du GDD v1.3 (usure, notes) et de la simulation alpha (lot 2 et lot 9).
-- Contradiction relevée (non tranchée) : l'objectif 14 de la spec (« Accueille 200 skieurs », 120 €) existe déjà en
-- phase 3 (Welcome200Skiers, 110 €, Config/Economy) : voir AlphaObjectives ci-dessous.

local ConfigChecks = require(script.Parent.Parent.Utilities.ConfigChecks)
local V1 = require(script.Parent.Parent.Types.V1)
local VisitorCodec = require(script.Parent.Parent.Utilities.VisitorCodec)

export type AlphaVisitorsConfig = {
	MaxSimulated: number, -- 80 visiteurs simulés par vallée (affichés : toujours 15, ou 10 sur tactile en qualité basse)
}

export type AttractConfig = {
	SecondSlopeOtherColor: number, -- +0,30 au multiplicateur d'arrivées (2 + 0,04 x réputation)
	SecondSlopeSameColor: number, -- +0,10
	ThirdSlope: number, -- +0,15
	Chairlift: number, -- +0,50
	-- V1-2 (CONTENU_V1 v0.2 §7 point 11) : School et SchoolLevel2 ne sont JAMAIS lus (DomainRules.Attractiveness ne
	-- les ajoute pas) ; l'école de la V1 agit par ses élèves (EconomyAlpha.V1.School, V1Rules.SchoolEnv), sans bonus
	-- d'attractivité en plus. Gardés pour l'historique (tests du socle) ; tests/unit/V1School.spec le vérifie.
	School: number, -- +0,15 (ancien, non lu)
	SchoolLevel2: number, -- +0,05 en plus (ancien, non lu)
	-- V1-4 (CONTENU_V1 §3.5) : Hotel n'est JAMAIS lu non plus (DomainRules.Attractiveness ne l'ajoute pas) ; l'hôtel de la
	-- V1 agit par ses nuits payées et ses +4 % d'arrivées (V1.Hotel, V1Rules.HotelEnv), sans attractivité en plus.
	Hotel: number, -- +0,20 (ancien, non lu)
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

-- Guide des Neiges, version simple (lot V1-G, DEC-066 point 5, DEC-067 ; CONTENU_V1 v0.2 §3.10). Lu par
-- Utilities/SnowGuideRules et Services/GuideService. Toutes les durées sont des secondes de station OUVERTE.
export type GuideWeightsConfig = {
	Snow: number, -- critère Pistes : 12 × qualité de la neige / 100
	PerExtraSlope: number, -- + 4 par piste valide au-delà de la 1re
	MaxExtraSlopes: number, -- au plus 2 pistes en plus (+8)
	Lifts: number, -- critère Remontées : 20 × critère Attente / 100
	Welcome: number, -- critère Accueil : 10 × critère Accueil / 100
	School: { number }, -- + école selon les étapes achetées (1, 2, 3) : 3, 7, 10
	Food: number, -- critère Restauration : 14 × critère Restauration / 100
	AltBar: number, -- + 6 si le bar d'altitude est ouvert
	Beauty: number, -- critère Beauté : 20 × beauté de la station / 100
	CriterionMax: number, -- chaque critère sur 20
}

export type GuideConfig = {
	PeriodSeconds: number, -- visite suivante 25 min après la fin de la précédente
	JitterSeconds: number, -- ± 5 min (tirage serveur)
	FirstVisitAfterSkiers: number, -- n-ième client accueilli qui lance le compte de la 1re visite (100e)
	FirstVisitAfterSeconds: number, -- 1re visite : 18 min de station ouverte après le 100e client
	VisitSeconds: number, -- durée d'une visite (3 min) ; la note tombe à la fin
	FirstVisitFlakes: number, -- la 1re visite donne toujours 1 flocon (« réputation de départ »)
	MaxStepPerVisit: number, -- la note bouge d'au plus 1 flocon par visite (DEC-067 point 1)
	FlakeThresholds: { number }, -- note sur 100 -> flocons : < [1] : 1 ; < [2] : 2 ; < [3] : 3 ; < [4] : 4 ; sinon 5
	Rewards: { number }, -- centimes, versés UNE fois par niveau atteint pour la 1re fois, indice = flocons (1 : 0)
	BoostPerFlakeAbove2: number, -- V1 : ATTRACTIVITÉ ajoutée (+0,05 par flocon de la note en cours au-delà de 2)
	BoostOpenSeconds: number, -- sans usage en V1 (plus de minuterie : l'effet dure jusqu'à la note suivante)
	CatchUpMinSeconds: number, -- rattrapage : prochaine visite ramenée entre 5 min…
	CatchUpMaxSeconds: number, -- … et 10 min (seulement si elle était plus loin)
	CatchUpMissionBelow: number, -- (a) mission 4.2 ouverte et note < 2
	CatchUpSkiers: number, -- (b) 6 000e client atteint…
	CatchUpBestBelow: number, -- … et meilleur niveau < 3
	Weights: GuideWeightsConfig,
	HotelOccupancyPerFlake: number, -- hôtel : 0,75 à 1 flocon, + 0,05 par flocon…
	HotelOccupancyMin: number,
	HotelOccupancyMax: number, -- … au plus 0,85 (3 flocons et plus, DEC-067 point 3)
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
	-- DEC-107 J (COFFRES_V7 §19, §13 ; tools/validation/economy_robux_shop_sim.py H1 à H5) : de 2 h à 8 h.
	FullRateSeconds: number, -- taux plein les 2 premières heures comptées
	NightRateDivisor: number, -- au-delà, « heures de nuit » : taux divisé par 5 (entier >= 1)
	FromTier: number, -- aucun gain avant ce palier de renommée (1 = fin du Réveil, carnet)
	NightWatch: { NightWatchLevel }, -- « Veilleur de nuit » : secondes d'absence en plus, par palier atteint
	AbsoluteMaxSeconds: number, -- borne dure de l'absence comptée (8 h), toutes sources comprises
	-- Plafond d'un crédit, index = palier + 1 (paliers 0 à 10), centimes de la COURBE B (25 % des recettes du palier du
	-- joueur central). Appliqué SEULEMENT à un profil de la courbe B (`rn` présent) ; × facteurs permanents du joueur.
	CreditCapCentsByTier: { number },
	CreditCapFactorMax: number, -- borne du facteur permanent appliqué au plafond (budget des multiplicateurs, §18)
}

export type NightWatchLevel = {
	tier: number, -- palier de renommée qui donne ce niveau
	seconds: number, -- absence comptée en plus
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

-- ===== Contenu de la V1 (DEC-066, docs/design/CONTENU_V1.md v0.1 §3.1 à §3.6) =====
-- Valeurs reprises TELLES QUELLES de la spec (lot V1-1) ; branchées par les lots V1-2 à V1-6. Elles REMPLACENT, pour la
-- V1, les anciennes valeurs School, Bar, Hotel et Chalet ci-dessus (calculées sur ≈ 390 €/min à 3 h, contradiction
-- n° 2 de CONTENU_V1 §7), gardées pour l'historique et les tests du socle : aucun service ne les lit.

-- Une étape = une plaque (DEC-060). Champs d'élèves : école seulement (DEC-066 point 1 : le tapis sert dès l'étape 1).
export type V1StepConfig = {
	Plate: string, -- Types/V1.V1PlateId (ordre = bits de `v1`)
	Price: number, -- centimes
	StudentsPerMin: number?, -- école : élèves par minute au plus (capacité du tapis)
	StudentShare: number?, -- école : part des arrivées (élèves = min(capacité, part x arrivées))
	LessonCents: number?, -- école : cours payé par chaque élève (0 = pas encore de cours)
}

export type V1BuildingConfig = {
	UnlockSkiers: number, -- n-ième client accueilli (stats.skiersWelcomed) ; 0 = pas de condition de clients
	Needs: string?, -- autre condition : "Chairlift" (télésiège posé), "SchoolOpen", "HotelOpen", "SchoolL2Done"
	Steps: { V1StepConfig },
	OpenBonusCents: number, -- prime d'ouverture (dernière étape, une seule fois) ; 0 = aucune
	-- Effets à la dernière étape (selon le bâtiment) :
	ChairSkierShare: number?, -- bar : part des skieurs du télésiège qui achètent
	PriceCents: number?, -- bar : vin chaud ou soupe
	ChocolateBoostSeconds: number?, -- cabane : boost Vitesse x2 offert une fois par jour réel (UTC)
	Rooms: number?, -- hôtel : chambres (niv. 2 : suites en plus)
	NightCents: number?, -- hôtel : prix d'une nuit, payé à chaque aube
	Occupancy: number?, -- hôtel : occupation
	ArrivalsBonus: number?, -- hôtel : arrivées en plus (0,04 = +4 %)
}

export type V1Config = {
	ThirdSlopeBonusCents: number, -- objectif « Trace une 3e piste depuis le télésiège »
	School: V1BuildingConfig,
	AltBar: V1BuildingConfig,
	Treehouse: V1BuildingConfig,
	Hotel: V1BuildingConfig,
	SchoolL2: V1BuildingConfig,
	HotelL2: V1BuildingConfig,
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
	V1: V1Config,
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

	-- Lot V1-G : valeurs de CONTENU_V1 v0.2 §3.10 (simulation economy_v1_content_sim.py 24/24, contrôles G1 à G5),
	-- reportées en même temps que tests/unit/AlphaSocle.spec (anciennes : 1re visite 600 s, visite 300 s, seuils
	-- 30/50/70/85, primes 100/250/500/900 €, +10 % d'arrivées pendant 60 min).
	Guide = {
		PeriodSeconds = 25 * 60,
		JitterSeconds = 5 * 60,
		FirstVisitAfterSkiers = 100,
		FirstVisitAfterSeconds = 18 * 60, -- 1 080 s
		VisitSeconds = 3 * 60, -- 180 s
		FirstVisitFlakes = 1,
		MaxStepPerVisit = 1,
		FlakeThresholds = { 40, 60, 75, 90 },
		Rewards = { 0, 150_000, 200_000, 300_000, 450_000 }, -- 1 500 / 2 000 / 3 000 / 4 500 € (total 11 000 €)
		BoostPerFlakeAbove2 = 0.05,
		BoostOpenSeconds = 60 * 60, -- sans usage en V1
		CatchUpMinSeconds = 5 * 60,
		CatchUpMaxSeconds = 10 * 60,
		CatchUpMissionBelow = 2,
		CatchUpSkiers = 6_000,
		CatchUpBestBelow = 3,
		Weights = {
			Snow = 12,
			PerExtraSlope = 4,
			MaxExtraSlopes = 2,
			Lifts = 20,
			Welcome = 10,
			School = { 3, 7, 10 },
			Food = 14,
			AltBar = 6,
			Beauty = 20,
			CriterionMax = 20,
		},
		HotelOccupancyPerFlake = 0.05,
		HotelOccupancyMin = 0.75,
		HotelOccupancyMax = 0.85,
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

	-- Lu par OfflineService (lot V1-1). DEC-066 point 8 : DEC-029 point 5 repris sans écart (CONTENU_V1 §3.7) ; un
	-- « rôle » = un poste embauché de la refonte (Guichet, Location, Buvette). Plafond + 30 min avec le grand chalet
	-- achevé : EconomySummit.OfflineExtraSeconds. Garde-fou de la référence : Limits.MaxOfflineRefCents.
	Offline = {
		Rate = 0.15,
		PerRole = 0.05,
		MaxRate = 0.25,
		MaxSeconds = 2 * 3600,
		MinAbsenceSeconds = 5 * 60,
		RefWindowSeconds = 10 * 60,
		-- DEC-107 J, valeurs simulées par game-economy-designer (COFFRES_V7 §19 et §13 ; economy_robux_shop_sim.py,
		-- « TOUS LES CONTRÔLES PASSENT (25/25) »). Chemin vers 8 h : 2 h + Veilleur de nuit (5 h, paliers 2 à 7) + grand
		-- chalet achevé (30 min, EconomySummit) + chalets 2 et 3 (15 min chacun, EconomyAfterChalet).
		-- ÉCART AVEC LA SPEC (Lead, 2026-12-10, à valider par le Studio Director) : les niveaux du Veilleur sont DONNÉS
		-- par le palier atteint au lieu d'être achetés (prix §19.2 : 3 min de recette au début du palier). Un achat
		-- demande un champ de sauvegarde, une Remote, un écran et un modèle : impossible avant le gel sans toucher au
		-- schéma. Le simulateur modélise déjà la durée par palier (offline_max) : H1 à H5 ne changent pas.
		FullRateSeconds = 2 * 3600,
		NightRateDivisor = 5,
		FromTier = 1,
		NightWatch = {
			{ tier = 2, seconds = 30 * 60 },
			{ tier = 3, seconds = 30 * 60 },
			{ tier = 4, seconds = 60 * 60 },
			{ tier = 5, seconds = 60 * 60 },
			{ tier = 6, seconds = 60 * 60 },
			{ tier = 7, seconds = 60 * 60 },
		},
		AbsoluteMaxSeconds = 8 * 3600,
		-- §13 : 25 % des recettes du palier (central), 3 chiffres significatifs (simulateur : 448 047, 5 592 013,
		-- 90 844 411, 1 118 402 845… ; arrondi au plus 0,2 % au-dessus).
		CreditCapCentsByTier = {
			0,
			448_000,
			5_590_000,
			90_800_000,
			1_120_000_000,
			7_300_000_000,
			64_900_000_000,
			671_000_000_000,
			12_600_000_000_000,
			57_300_000_000_000,
			312_000_000_000_000,
		},
		CreditCapFactorMax = 2.2,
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
	-- V1-2 (CONTENU_V1 v0.2 §7 point 11) : liste de DONNÉES jamais branchée (aucun service ne la lit ; seule
	-- Welcome200Skiers, objectif de la phase 3, est dans Config/Economy.Objectives) : BuildSchool, OpenThirdSlope,
	-- BuildAltitudeBar, BuyTreehouse (V1-3), BuildHotel (V1-4) et leurs `unlocks` ne paient rien. Les seules primes
	-- sont celles de la V1 : objectifs "OpenSkiSchool" (2 500 €), "ThirdSlope" (800 €), "OpenAltBar" (1 400 €) et
	-- "OpenHotel" (6 000 €) de Config/Economy.Objectives (la cabane n'a pas de prime, D9).
	-- tests/unit/V1School.spec, V1BarCabin.spec et V1Hotel.spec le vérifient.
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

	-- CONTENU_V1 v0.2 (DEC-066), simulation economy_v1_content_sim.py 24/24 du 2026-12-08. Joueur central entre crochets.
	V1 = {
		ThirdSlopeBonusCents = 80_000, -- §3.1 : 800 €
		-- §3.2 École de ski : 1 500e client [51:37], ouverte [1 h 29] ; 7 500 € ; élèves hors téléski et télésiège.
		School = {
			UnlockSkiers = 1_500,
			Steps = {
				{ Plate = "School1", Price = 150_000, StudentsPerMin = 8, StudentShare = 0.10, LessonCents = 0 },
				{ Plate = "School2", Price = 250_000, StudentsPerMin = 14, StudentShare = 0.15, LessonCents = 0 },
				{ Plate = "School3", Price = 350_000, StudentsPerMin = 18, StudentShare = 0.20, LessonCents = 650 },
			},
			OpenBonusCents = 250_000, -- « Ouvre ton école de ski »
		},
		-- §3.3 Bar d'altitude : 4 000e client [1 h 34] et télésiège d'Émile réparé ; 3 000 €.
		AltBar = {
			UnlockSkiers = 4_000,
			Needs = "Chairlift",
			Steps = {
				{ Plate = "AltBar1", Price = 120_000 },
				{ Plate = "AltBar2", Price = 180_000 },
			},
			OpenBonusCents = 140_000, -- « Ouvre le bar d'altitude »
			ChairSkierShare = 0.25,
			PriceCents = 450,
		},
		-- §3.4 Cabane dans les arbres (D9) : école ouverte ; 5 000 € ; aucun revenu, aucune prime.
		Treehouse = {
			UnlockSkiers = 0,
			Needs = "SchoolOpen",
			Steps = {
				{ Plate = "Treehouse1", Price = 200_000 },
				{ Plate = "Treehouse2", Price = 300_000 },
			},
			OpenBonusCents = 0,
			ChocolateBoostSeconds = 5 * 60, -- chocolat d'Émile : Vitesse x2 de 5 min, une fois par jour réel
		},
		-- §3.5 Hôtel : 6 000e client [2 h 01] ET 3 flocons du Guide (meilleure note, §3.10, v0.2 : [1 h 19]), ouvert
		-- [2 h 42] ; 15 500 € ; 24 x 0,85 x 135 € = 2 754 € par aube (occupation 0,85 à 3 flocons et plus, §3.10).
		-- Needs = "GuideFlakes3" : meilleur niveau du Guide >= 3 (V1Rules, depuis le lot V1-G ; plaque grise sinon).
		Hotel = {
			UnlockSkiers = 6_000,
			Needs = "GuideFlakes3",
			Steps = {
				{ Plate = "Hotel1", Price = 350_000 },
				{ Plate = "Hotel2", Price = 500_000 },
				{ Plate = "Hotel3", Price = 700_000 },
			},
			OpenBonusCents = 600_000, -- « Ouvre ton hôtel »
			Rooms = 24,
			NightCents = 13_500,
			Occupancy = 0.85,
			ArrivalsBonus = 0.04,
		},
		-- §3.6 École niv. 2 : 30 000e client [5 h 29] et hôtel ouvert ; l'étape 1 sert tout de suite.
		-- 2026-12-09 (CONTENU_V1 v0.3) : élèves 27 -> 20 et 36 -> 22 par minute, cours de l'étape 2 12 -> 12,50 €.
		-- Depuis Léa x2 (a3084b0), le guichet ne bride plus les élèves : l'école niv. 2 rapportait +655 €/min au lieu
		-- de +262 (1,24 x la courbe à 6 h 17). economy_v1_content_sim.py 22/24 -> 24/24 (max 1,149 à 6 h 04) ;
		-- economy_village_levels_sim.py : 10 h >= 0,95 tenu grâce aux 12,50 € (à 12 € : échec).
		-- 2026-12-11 (CARTE_6_HEURES, accord du créateur) : 30 000e -> 20 000e client [4 h 16 au lieu de 5 h 29], pour
		-- combler le creux de 4 h à 6 h. Effet réduit pour ne pas s'emballer (1,163 sinon) : élèves 20 -> 19 et 22 -> 20,
		-- parts 0,22 -> 0,21 et 0,25 -> 0,23, cours de l'étape 1 10 -> 9 €. economy_v1_content_sim.py 24/24 (max 1,146).
		SchoolL2 = {
			UnlockSkiers = 20_000,
			Needs = "HotelOpen",
			Steps = {
				{
					Plate = "SchoolL2_1",
					Price = 1_000_000,
					StudentsPerMin = 19,
					StudentShare = 0.21,
					LessonCents = 900,
				},
				{
					Plate = "SchoolL2_2",
					Price = 1_400_000,
					StudentsPerMin = 20,
					StudentShare = 0.23,
					LessonCents = 1_250,
				},
			},
			OpenBonusCents = 0,
		},
		-- §3.6 Hôtel niv. 2 : 40 000e client [6 h 34] et école niv. 2 finie ; +20 suites à 540 € (85 %) = +9 180 € par aube.
		-- 2026-12-11 : 450 -> 540 € la nuit, pour tenir « 10 h >= 0,95 » (economy_village_levels_sim) avec l'école niv. 2
		-- réduite ci-dessus ; n'agit qu'après 6 h 30 (pic de 5 h 12 inchangé).
		HotelL2 = {
			UnlockSkiers = 40_000,
			Needs = "SchoolL2Done",
			Steps = {
				{ Plate = "HotelL2_1", Price = 2_400_000 },
				{ Plate = "HotelL2_2", Price = 3_200_000 },
			},
			OpenBonusCents = 0,
			Rooms = 20,
			NightCents = 54_000,
			Occupancy = 0.85,
			ArrivalsBonus = 0.03,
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
	-- DEC-107 J : heures de nuit, Veilleur de nuit, plafond par palier.
	do
		local o = a.Offline
		assert(
			isPositiveInteger(o.FullRateSeconds) and isPositiveInteger(o.NightRateDivisor),
			"[Config.EconomyAlpha] Offline.FullRateSeconds / NightRateDivisor entiers > 0"
		)
		assert(o.FromTier >= 0 and math.floor(o.FromTier) == o.FromTier, "[Config.EconomyAlpha] Offline.FromTier")
		local watch = 0
		for _, level in o.NightWatch do
			assert(isPositiveInteger(level.seconds) and level.tier >= 0, "[Config.EconomyAlpha] Offline.NightWatch")
			watch += level.seconds
		end
		assert(
			isPositiveInteger(o.AbsoluteMaxSeconds) and o.AbsoluteMaxSeconds >= o.MaxSeconds + watch,
			"[Config.EconomyAlpha] Offline.AbsoluteMaxSeconds >= 2 h + Veilleur"
		)
		local previous = -1
		for _, cap in o.CreditCapCentsByTier do
			assert(cap >= 0 and math.floor(cap) == cap and cap > previous, "[Config.EconomyAlpha] plafonds croissants")
			previous = cap
		end
		assert(#o.CreditCapCentsByTier == 11, "[Config.EconomyAlpha] Offline.CreditCapCentsByTier : paliers 0 à 10")
		assert(o.CreditCapFactorMax >= 1, "[Config.EconomyAlpha] Offline.CreditCapFactorMax >= 1")
	end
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
	-- Guide V1 (lot V1-G) : durées entières > 0, rattrapage dans [min, max] et plus court que la période, 5 critères
	-- sur 20 au plus (somme des maxima = 100), occupation de l'hôtel dans [0, 1].
	local g = a.Guide
	for _, seconds in
		{
			g.PeriodSeconds,
			g.FirstVisitAfterSeconds,
			g.VisitSeconds,
			g.CatchUpMinSeconds,
			g.CatchUpMaxSeconds,
		}
	do
		assert(isPositiveInteger(seconds), "[Config.EconomyAlpha] Guide durées : entiers > 0")
	end
	assert(g.JitterSeconds >= 0 and g.JitterSeconds < g.PeriodSeconds, "[Config.EconomyAlpha] Guide.JitterSeconds")
	assert(
		g.CatchUpMinSeconds <= g.CatchUpMaxSeconds and g.CatchUpMaxSeconds < g.PeriodSeconds - g.JitterSeconds,
		"[Config.EconomyAlpha] Guide rattrapage : min <= max < période - écart"
	)
	assert(
		g.FirstVisitFlakes >= 1 and g.FirstVisitFlakes <= 5 and isPositiveInteger(g.MaxStepPerVisit),
		"[Config.EconomyAlpha] Guide pas"
	)
	assert(g.FirstVisitAfterSkiers >= 0 and g.CatchUpSkiers >= 0, "[Config.EconomyAlpha] Guide clients")
	local w = g.Weights
	assert(#w.School == 3, "[Config.EconomyAlpha] Guide.Weights.School : 3 étapes")
	assert(
		w.Snow + w.PerExtraSlope * w.MaxExtraSlopes <= w.CriterionMax
			and w.Lifts <= w.CriterionMax
			and w.Welcome + w.School[3] <= w.CriterionMax
			and w.Food + w.AltBar <= w.CriterionMax
			and w.Beauty <= w.CriterionMax
			and w.CriterionMax * 5 == 100,
		"[Config.EconomyAlpha] Guide.Weights : chaque critère sur 20, note sur 100"
	)
	for _, share in { g.BoostPerFlakeAbove2, g.HotelOccupancyPerFlake, g.HotelOccupancyMin, g.HotelOccupancyMax } do
		assert(isFraction(share), "[Config.EconomyAlpha] Guide part hors de [0, 1]")
	end
	assert(g.HotelOccupancyMin <= g.HotelOccupancyMax, "[Config.EconomyAlpha] Guide occupation min <= max")
	-- V1 (DEC-066) : 14 étapes dans l'ordre des bits de `v1` (Types/V1.Plates), prix entiers > 0, parts dans [0, 1],
	-- primes entières >= 0, élèves croissants d'une étape à l'autre.
	local plates: { string } = {}
	for _, key in { "School", "AltBar", "Treehouse", "Hotel", "SchoolL2", "HotelL2" } do
		local building = (a.V1 :: any)[key] :: V1BuildingConfig
		assert(
			building.UnlockSkiers >= 0 and math.floor(building.UnlockSkiers) == building.UnlockSkiers,
			`[Config.EconomyAlpha] V1.{key}.UnlockSkiers`
		)
		assert(
			building.OpenBonusCents >= 0 and math.floor(building.OpenBonusCents) == building.OpenBonusCents,
			`[Config.EconomyAlpha] V1.{key}.OpenBonusCents`
		)
		local students = 0
		for _, step in building.Steps do
			table.insert(plates, step.Plate)
			assert(isPositiveInteger(step.Price), `[Config.EconomyAlpha] V1 prix {step.Plate}`)
			if step.StudentsPerMin ~= nil then
				assert(step.StudentsPerMin > students, `[Config.EconomyAlpha] V1 élèves croissants {step.Plate}`)
				students = step.StudentsPerMin
				assert(isFraction(step.StudentShare or -1), `[Config.EconomyAlpha] V1 part d'élèves {step.Plate}`)
				assert((step.LessonCents or -1) >= 0, `[Config.EconomyAlpha] V1 cours {step.Plate}`)
			end
		end
		for _, share in { building.ChairSkierShare, building.Occupancy, building.ArrivalsBonus } do
			assert(share == nil or isFraction(share), `[Config.EconomyAlpha] V1.{key} part hors de [0, 1]`)
		end
	end
	assert(#plates == #V1.Plates, "[Config.EconomyAlpha] V1 : 14 étapes")
	for index, plate in plates do
		assert(plate == V1.Plates[index], `[Config.EconomyAlpha] V1 : étape {index} = {V1.Plates[index]}`)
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
