--!strict
-- Economy (Config) : valeurs chiffrées de l'économie du prototype D3 (GDD v1.1 §5-§6, D11). Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
-- Table gelée en profondeur. Lue par les services serveur (prix, primes) et par le client (affichage seulement :
-- le serveur ne lit jamais un prix envoyé par le client).
--
-- Conventions :
-- - MONTANTS en UNITÉS ENTIÈRES (champs « ...Cents », nom historique). DEC-126 (2026-12-10) : 1 unité = 1 € à l'écran
--   (500 = « 500 € » ; avant : « 5,00 € ») ; réglage unique Config/MoneyDisplay.UnitsPerEuro. Les commentaires en
--   « € » de ce fichier sont d'avant DEC-126 : ×100 pour l'affichage actuel. Affichage : Utilities/Format.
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
-- - Phase 3, tranche A (GDD v1.3 §10.3, §10.5, §10.6 ; DEC-027) : Beauty, Snow, Groomer (valeurs seulement,
--   dameuse en tranche B), Notes, Cafe.SecondCup*, Satisfaction.BeautyMax / BeautyStep / SnowMax (remplacent
--   DecorEach / MaxDecor), décorations du kit (Decor), RefundCeilings du kit et de la dameuse, 13 objectifs
--   (conditions SnowQuality et StationBeauty, récompense en objet `gift`), Guards.EarnedPerMinuteWarnCents.
-- - GDD v1.4 §11.5 (DEC-030 à DEC-032) : Heritage (vieille buvette 100 €, dégager 0 €), StoryFinds (trouvailles
--   d'Émile), Story.Ch1GlowFallbackSeconds.
-- - B6 (2026-12-07, CONSTRUCTION_ENCADREE §5.5) : RefundCeilings des 4 petits endroits (PhotoSpot, SkiLockers,
--   KidsSledRun, MulledWineStand) et du télésiège (Chair).
-- Cohérence vérifiée au chargement (assert) et par tests/unit/Economy.spec, Beauty.spec et Story.spec.

local ConfigChecks = require(script.Parent.Parent.Utilities.ConfigChecks)
local EconomyAlpha = require(script.Parent.EconomyAlpha)
local EconomyProgression = require(script.Parent.EconomyProgression)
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
	-- Phase 3 (GDD v1.3 §10.3, DEC-027 point 2) : part des clients du café qui prennent une 2e tasse au même prix
	-- = SecondCupMax x beauté du café / 100 (compteur déterministe) ; ils restent SecondCupLingerSeconds en terrasse.
	SecondCupMax: number,
	SecondCupLingerSeconds: number,
}

-- Prix (centimes) des décorations VENDUES, par genre de bâtiment (Types/Station.BuildingKind). Phase 3 : kit de
-- l'Art (GDD v1.3 §10.6, tableau « Décorations du kit »). Le repère offert (WelcomeArch) n'a pas de prix.
export type DecorConfig = { [string]: number }

-- Phase 3 (GDD v1.3 §10.3, DEC-027 point 1) : note de beauté. Lieux : Base = pied des pistes (gare aval du
-- téléski), Rental = location, Cafe = café. Distances en MÈTRES.
export type BeautyConfig = {
	Places: { string }, -- ordre fixe (départage à distance égale, affichage)
	PlaceRadius: number, -- m : une décoration compte pour le lieu le plus proche à au plus cette distance
	Points: { [string]: number }, -- points par genre de décoration (vendue ou offerte)
	Families: { [string]: string }, -- famille par genre (bonus de variété)
	FamilyNames: { string }, -- familles connues
	FamilyPoints: number, -- par famille différente présente dans le lieu
	CustomColorPoints: number, -- bâtiment du lieu personnalisé (tranche B)
	PlaceCap: number, -- beauté maximale d'un lieu
	-- GDD v1.4 §10.3 : point d'où se mesure le pied des pistes. "BuildingZoneNearest" = point de la zone des
	-- bâtiments le plus proche de la gare aval (BeautyRules.BaseAnchorPoint) ; "LiftBottom" = la gare elle-même (v1.3).
	BaseAnchor: "BuildingZoneNearest" | "LiftBottom",
	-- DEC-087 (docs/design/BEAUTE_QUI_RAPPORTE.md §2.1, §2.4 ; valeurs : game-economy-designer, recopiées de la spec et de
	-- tools/validation/economy_beauty_sim.py) : paliers de beauté par lieu (Coquet, Charmant, Superbe, Carte postale).
	-- Chaque palier fait acheter plus dans le lieu (clients en plus sur 100, même règle déterministe que les petits
	-- endroits : Utilities/VisitorRules.BeautyExtras) ; aucun argent direct, aucun multiplicateur (D11).
	TierPlaces: { string }, -- lieux à paliers : les 3 lieux de Places, puis "Village" (ordre d'affichage)
	Tiers: { number }, -- seuils de beauté du lieu, croissants (palier n atteint dès Tiers[n])
	TierPoints: { number }, -- clients en plus sur 100 gagnés à chaque palier (cumulés : 1, 2, 4, 6)
	-- Version d'un bâtiment du lieu demandée par chaque palier (0 = aucune) ; lieu « Village » : niveau d'un commerce.
	TierVersion: { number },
	TierCap: number, -- clients en plus sur 100 au plus par lieu
	-- BEAUTE_QUI_RAPPORTE v0.2 §2.3 (relecture QA M3) : apport du village à la beauté de la STATION borné à cette valeur
	-- (la beauté complète du lieu « Village » sert à ses paliers). > 0 et <= PlaceCap.
	VillageStationCap: number,
	-- v0.2 §2.1 (relecture QA M5) : bâtiments ATTITRÉS (clé = identifiant d'une cible Looks d'EconomyProgression,
	-- valeur = lieu de TierPlaces) : leur version compte pour Superbe / Carte postale de LEUR lieu, où qu'ils soient
	-- (aucune distance), jamais pour un autre. Les points de beauté (+4 par version) suivent la règle des décors.
	TierBuildings: { [string]: string },
}

-- Phase 3 (GDD v1.3 §10.2) : neige de la piste, par tronçons.
export type SnowConfig = {
	SectionLength: number, -- m
	WearPerDescent: number, -- qualité perdue par tronçon à chaque descente d'un skieur
	Start: number, -- qualité d'une piste neuve ou retracée (neige naturelle)
	Groomed: number, -- qualité après le passage de la dameuse
	GroomedLabel: number, -- affichage « Damée » à partir de cette qualité
	TrackedLabel: number, -- affichage « Tracée » en dessous (« Marquée » entre les deux)
	-- v7 (COFFRES_V7 §5.5) : canon à neige doré posé au départ d'une piste : usure de CETTE piste -40 % ; toutes les
	-- réductions d'usure cumulées (arbre, largeur damée, canon) ne dépassent jamais -60 %. Effet non simulé (à mesurer).
	SnowCannonWearPct: number,
	WearCutMaxPct: number,
}

-- Phase 3 (GDD v1.3 §10.2) : dameuse. Achat du garage (Config/Buildings "Groomer"), conduite (GroomerRules,
-- GroomerService) : tranche B.
export type GroomerConfig = {
	Cost: number, -- centimes, garage compris
	UnlockStars: number,
	SpeedMps: number,
	BoardSeconds: number,
	PassCost: number, -- centimes par passage (0 en phase 3)
	MaxPerValley: number,
}

-- Phase 3 (GDD v1.3 §10.3) : note de service et note globale (affichage seulement, aucun effet propre).
export type NotesConfig = {
	WaitWindow: number, -- clients servis pris en compte pour l'attente moyenne
	WaitPointsPerMalus: number, -- critère Attente = 100 - WaitPointsPerMalus x malus de l'attente moyenne
	AccueilWithRental: number,
	AccueilWithoutRental: number,
	Restauration: { None: number, Level1: number, Level2: number },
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
	-- Phase 3 (DEC-027 point 1) : terme Beauté = arrondi(beauté de la station / BeautyStep), 0..BeautyMax. Remplace
	-- « +1 par décoration, plafond +10 » (anciennes clés DecorEach / MaxDecor retirées : même plafond).
	BeautyMax: number,
	BeautyStep: number,
	-- Phase 3 : terme Neige = arrondi(qualité moyenne x SnowMax / 100), 0..SnowMax (bonus qui s'use, jamais un malus).
	SnowMax: number,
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
	Stars: { number }, -- paliers croissants (1 à 5 étoiles ; DEC-068 : 50, 65, 80, 88, 95)
	-- DEC-068 (VILLAGE_V2_ETOILES §1.3) : clients en plus par étoile, en % (cumulés : 1 puis 3 % à la 5e). Une valeur par
	-- palier de Stars (0 = aucun effet). Facteur du taux d'arrivée : VisitorRules.StarArrivalFactor (jamais < 1).
	StarArrivalsPct: { number },
	-- Jalon 5 (validé GDD v1.2) : décorations offertes à chaque palier atteint (la prochaine décoration posée,
	-- au choix du joueur, est gratuite et marquée « offerte » : remboursement 0 €).
	GiftsPerStar: number,
}

-- Règle E4-03 : plafond historique du prix payé par genre (centimes). Valeurs qui ne peuvent QUE monter
-- (tests/unit/Economy.spec fige les minimums). Clés = genres du GDD (le téléski sauvegardé "TBar" -> Lift ;
-- Slope, Lift, Rental, Cafe, chaque décoration vendue ; phase 3 : Groomer). Le repère offert n'a pas de plafond
-- (prix 0 : borne 0, aucun remboursement possible).
export type RefundCeilingsConfig = { [string]: number }

export type OfflineIncomeConfig = {
	Rate: number, -- prototype (DEC-013) ; PLUS LU depuis DEC-066 : valeurs réelles dans Config/EconomyAlpha.Offline
	MaxHours: number,
}

-- Garde-fous techniques (Lead Luau) : journalisés comme anomalies, jamais bloquants pour un crédit valide.
export type GuardsConfig = {
	LargeCreditCents: number, -- un crédit unique au-delà est journalisé ("largeCredit")
	EarnedPerMinuteWarnCents: number, -- gains Customer + Objective + StoryFind sur une fenêtre de 60 s au-delà : "earnRate"
	-- (c'est aussi le PLANCHER de la garde proportionnelle : jamais plus stricte qu'avant)
	EarnRate: EarnRateGuardConfig, -- garde « earnRate » proportionnelle au niveau (ARBRE §4 ter, Utilities/EconomyRules)
}

-- Garde « earnRate » proportionnelle (docs/design/ARBRE_COMPETENCES_XP.md §4 ter ; relecture QA m10 du 2026-12-09 :
-- déplacée d'Utilities/EconomyRules sans changer une valeur). Seuil par fenêtre de 60 s, N = niveau du joueur :
--   max(EarnedPerMinuteWarnCents, Margin × [PerLevelCents × N × A × F × Nu × H + BusSkiers × D(N) × A × F] + PrimesCents)
--   D(N) = SpendBaseCents + SpendPerLevelCents × N ; A = 1 + TreeMaxGain × part de l'arbre ; F borné à [1, SpendMax].
export type EarnRateGuardConfig = {
	PerLevelCents: number, -- R(N) = 60 € × N
	SpendBaseCents: number, -- D(N) = 15 € + 0,20 € × N
	SpendPerLevelCents: number,
	TreeMaxGain: number, -- A au plus 1 + TreeMaxGain
	SpendMax: number, -- F : Fête, jamais × 3
	NightFactor: number, -- Nu (nocturne en cours)
	RushFactor: number, -- H (Heure de pointe en cours)
	BusSkiers: number, -- skieurs du car d'Émile (terme compté seulement avec la signature)
	PrimesCents: number, -- toutes les primes en argent dans la même minute
	Margin: number,
}

-- GDD v1.4 §11.1 et §11.5 (DEC-030, DEC-031) : vestiges d'Émile. Réparer la vieille buvette = poser le café niv. 1 à
-- sa place fixe (prix du neuf, genre Cafe, niv. 2 = Cafe.Level2Cost). Dégager un vestige : gratuit, remboursé 0 €.
export type HeritageEconomyConfig = {
	BuvetteRepairCost: number, -- centimes
	ClearCost: number, -- centimes (0 : jamais de débit)
	ClearRefund: number, -- centimes (0 : dégager ne rapporte jamais rien)
}

-- GDD v1.4 §11.3 et §11.5 (DEC-031 point 2, DEC-032) : trouvailles d'Émile, tirées par le serveur à la fin de chaque
-- mission de l'histoire (Utilities/StoryRules.DrawFind).
export type StoryFindsConfig = {
	Chance: number, -- chance d'argent (0..1)
	PityAfterMisses: number, -- après N missions de suite sans argent, la suivante en donne à coup sûr
	RevenueMinutes: number, -- montant = N minutes du revenu clients récent
	RevenueWindowSeconds: number, -- fenêtre du revenu récent (secondes de station ouverte)
	RoundCents: number, -- arrondi vers le bas (centimes)
	MinCents: number, -- en dessous : pas d'argent (souvenir, compté « sans argent »)
	EarlyOpenSeconds: number, -- avant N secondes de station ouverte cumulées :
	EarlyCapCents: number, -- ... au plus N centimes par trouvaille
	MaxBonusShare: number, -- plafond D11 : primes (objectifs + trouvailles) / argent gagné à vie, trouvaille comprise
	-- Test PS5 du 14/12 (créateur, économie multiplicative allumée seulement) : trouvaille d'argent = au moins N secondes
	-- des €/s affichés SANS la Fête (EconomyRules.IncomePerSecondRef) ; l'ancien montant reste le plancher.
	DisplayedIncomeSeconds: number,
}

-- GDD v1.4 §11.4 (E3) : rythme de l'histoire.
export type StoryConfig = {
	Ch1GlowFallbackSeconds: number, -- mission 1.3 ouverte N s après « 1 étoile » si le téléski n'est pas amélioré
}

export type EconomyConfig = {
	StartingBalance: number, -- centimes
	Slope: SlopeConfig,
	Lift: LiftConfig,
	Rental: ServiceBuildingConfig,
	Cafe: CafeConfig,
	Decor: DecorConfig,
	Beauty: BeautyConfig, -- phase 3
	Snow: SnowConfig, -- phase 3
	Groomer: GroomerConfig, -- phase 3 (tranche B)
	Notes: NotesConfig, -- phase 3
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
	Heritage: HeritageEconomyConfig, -- GDD v1.4 §11 (vestiges d'Émile)
	StoryFinds: StoryFindsConfig, -- GDD v1.4 §11.3 (trouvailles d'Émile)
	Story: StoryConfig, -- GDD v1.4 §11.4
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
	StartingBalance = 1_000, -- 10,00 € : DEC-108 / DEC-110, plaques 1 et 2 « Offert » (cadeau de Steve) ; ACCUEIL_10_MIN §3.4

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
		SecondCupMax = 0.40, -- phase 3 : au plus 40 % des clients (café de beauté 100)
		SecondCupLingerSeconds = 10, -- phase 3 : 10 s de plus en terrasse
	},

	Decor = {
		Tree = 300, -- 3,00 €
		Bench = 500, -- 5,00 €
		Lamp = 800, -- 8,00 €
		-- Phase 3 : kit de l'Art (GDD v1.4 §10.6), 3,5 à 5,5 points de beauté par euro.
		FirSmall = 200, -- 2,00 € (MET_Tree_Fir_S)
		FirLarge = 500, -- 5,00 € (MET_Tree_Fir_L)
		FirSnow = 400, -- 4,00 € (MET_Tree_FirSnow_A)
		Deckchair = 400, -- 4,00 €
		Parasol = 600, -- 6,00 €
		SkiRack = 600, -- 6,00 €
		BollardLight = 300, -- 3,00 €
		Snowman = 400, -- 4,00 €
		SledWood = 300, -- 3,00 €
		Woodpile = 500, -- 5,00 €
		FlagPole = 1_000, -- 10,00 €
	},

	-- Phase 3 (GDD v1.3 §10.3 et §10.6, DEC-027 point 1).
	Beauty = {
		Places = { "Base", "Rental", "Cafe" }, -- pied des pistes (gare aval), location, café
		PlaceRadius = 30,
		Points = {
			Tree = 16,
			Bench = 22,
			Lamp = 30,
			FirSmall = 11,
			FirLarge = 24,
			FirSnow = 20,
			Deckchair = 18,
			Parasol = 24,
			SkiRack = 24,
			BollardLight = 13,
			Snowman = 20,
			SledWood = 14,
			Woodpile = 20,
			FlagPole = 35, -- GDD v1.4 : 3,5 points par euro (34 sortait de la règle)
			WelcomeArch = 40, -- offerte (objectif PostcardStation), 1 par vallée
		},
		Families = {
			Tree = "Vegetation",
			Bench = "Furniture",
			Lamp = "Lighting",
			FirSmall = "Vegetation",
			FirLarge = "Vegetation",
			FirSnow = "Vegetation",
			Deckchair = "Furniture",
			Parasol = "Furniture",
			SkiRack = "Furniture",
			BollardLight = "Lighting",
			Snowman = "Whimsy",
			SledWood = "Whimsy",
			Woodpile = "Whimsy",
			FlagPole = "Landmark",
			WelcomeArch = "Landmark",
		},
		FamilyNames = { "Vegetation", "Furniture", "Lighting", "Whimsy", "Landmark" },
		FamilyPoints = 8,
		CustomColorPoints = 10,
		PlaceCap = 100,
		BaseAnchor = "BuildingZoneNearest", -- GDD v1.4 §10.3 (écart d de la tranche A)
		-- DEC-087 (BEAUTE_QUI_RAPPORTE §2.1, §2.4 = THRESHOLDS, POINTS, GATE_VERSION, POINTS_CAP de economy_beauty_sim.py).
		TierPlaces = { "Base", "Rental", "Cafe", "Village" },
		Tiers = { 25, 50, 75, 100 }, -- Coquet, Charmant, Superbe, Carte postale
		TierPoints = { 1, 1, 2, 2 }, -- +1, +1, +2, +2 clients sur 100 (total 6 à Carte postale)
		TierVersion = { 0, 0, 2, 3 }, -- Superbe : un bâtiment du lieu en version 2 ; Carte postale : en version 3
		TierCap = 6,
		-- BEAUTE_QUI_RAPPORTE v0.2 (relecture QA, valeurs : game-economy-designer).
		VillageStationCap = 25, -- M3 : le village compte pour 25 au plus dans la beauté de la station
		TierBuildings = { Counter = "Rental", TBar = "Base", Chair = "Base", Cafe = "Cafe" }, -- M5 : guichet -> location
	},

	-- Phase 3 (GDD v1.3 §10.2) : neige par tronçons de 20 m.
	-- 2026-12-08 (test PS5 du créateur : « la jauge descend trop vite, un damage par jour stp ») : usure 0,5 -> 1/16
	-- par descente (÷ 8). Jour de jeu (20 min) au trafic maximal estimé (≈ 720 descentes sur une piste : téléski
	-- amélioré + télésiège, 80 visiteurs) : -45 points, une piste damée la nuit reste au-dessus de « Marquée » jusqu'à
	-- la nuit suivante ; trafic de début (≈ 120 descentes par jour) : -7,5. 1/16 reste EXACT en virgule flottante.
	-- Valeur minimale du Lead, à recaler par l'économie (tools/validation/economy_phase3_sim.py garde 0,5).
	Snow = {
		SectionLength = 20,
		WearPerDescent = 0.0625,
		Start = 0,
		Groomed = 100,
		GroomedLabel = 60,
		TrackedLabel = 20,
		SnowCannonWearPct = 40,
		WearCutMaxPct = 60,
	},

	-- Phase 3 (GDD v1.3 §10.2) : garage "Groomer" (Config/Buildings) et conduite (GroomerRules), tranche B.
	Groomer = {
		Cost = 12_000, -- 120,00 €, garage compris
		UnlockStars = 2,
		SpeedMps = 6,
		BoardSeconds = 10,
		PassCost = 0,
		MaxPerValley = 1,
	},

	-- Phase 3 (GDD v1.3 §10.3) : notes affichées (lecture seule, aucun argent).
	Notes = {
		WaitWindow = 20,
		WaitPointsPerMalus = 2.5,
		AccueilWithRental = 100,
		AccueilWithoutRental = 50,
		Restauration = { None = 0, Level1 = 70, Level2 = 100 },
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
		BeautyMax = 10, -- phase 3 : remplace DecorEach / MaxDecor (même plafond +10)
		BeautyStep = 10,
		SnowMax = 5, -- phase 3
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
		Stars = { 50, 65, 80, 88, 95 }, -- DEC-068 : 4e et 5e étoiles
		StarArrivalsPct = { 0, 0, 0, 1, 2 }, -- DEC-068 : +1 % (4e) puis +2 % (5e) de clients, cumulés (+3 %)
		GiftsPerStar = 1, -- validé (GDD v1.2) : 1 décoration au choix par palier
	},

	-- GDD §5 : une seule ligne affichée (le premier objectif non réussi), validation dans n'importe quel ordre,
	-- prime versée une seule fois par sauvegarde. Primes : 5, 10, 15, 30, 40, 40, 50, 60, 80, 90 €.
	-- Phase 3 (GDD v1.3 §10.5, DEC-027) : 13 objectifs. Ajouts : GroomSlope (50 €), PostcardStation (AUCUN argent :
	-- l'arche d'accueil offerte), Welcome200Skiers (110 €). Total des primes : 580 €.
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
			reward = 500, -- DEC-108 : 15 -> 5 € (ACCUEIL_10_MIN §3.4)
			condition = "RentalPlaced",
		},
		{
			id = "BuildCafe",
			text = "Réchauffe tes skieurs : construis le café",
			reward = 4_000, -- DEC-108 : 30 -> 40 € (total 580 € inchangé)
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
			id = "GroomSlope",
			text = "Dame ta piste : achète la dameuse",
			reward = 5_000,
			condition = "SnowQuality",
			threshold = 90,
		},
		{
			id = "Star3",
			text = "Atteins 3 étoiles de réputation",
			reward = 8_000,
			condition = "Reputation",
			threshold = 80,
		},
		{
			id = "PostcardStation",
			-- DEC-187 (Q6, 16/12, idée B) : la beauté est retirée (DEC-185) ; l'arche est offerte au 5 000e skieur accueilli.
			text = "Station de carte postale : accueille 5 000 skieurs",
			reward = 0, -- DEC-027 point 3 : récompense en objet, aucun argent
			condition = "SkiersWelcomed",
			threshold = 5_000,
			gift = "WelcomeArch",
		},
		{
			id = "Welcome100Skiers",
			text = "Accueille 100 skieurs",
			reward = 9_000,
			condition = "SkiersWelcomed",
			threshold = 100,
		},
		{
			id = "Welcome200Skiers",
			text = "Accueille 200 skieurs",
			reward = 11_000,
			condition = "SkiersWelcomed",
			threshold = 200,
		},
		-- Contenu V1, lot V1-2 (DEC-066, CONTENU_V1 §3.1 et §3.2) : primes reprises de Config/EconomyAlpha.V1 (aucune
		-- nouvelle valeur ici). 3e piste : validée par VisitorService (DomainRules, 3 pistes reliées ; la 3e n'est
		-- permise qu'avec le télésiège). École : validée par V1Service à l'achat de la 3e étape (condition SchoolOpen).
		{
			id = "ThirdSlope",
			text = "Trace une 3e piste depuis le télésiège",
			reward = EconomyAlpha.V1.ThirdSlopeBonusCents, -- 800 €
			condition = "SlopeCount",
			threshold = 3,
		},
		{
			id = "OpenSkiSchool",
			text = "Ouvre ton école de ski",
			reward = EconomyAlpha.V1.School.OpenBonusCents, -- 2 500 €
			condition = "SchoolOpen",
		},
		-- Lot V1-3 (CONTENU_V1 §3.3) : « Ouvre le bar d'altitude » 1 400 €, versé par V1Service à l'achat de AltBar2 (une
		-- seule fois par sauvegarde). Remplace l'ancien objectif BuildAltitudeBar de l'alpha (200 €, jamais branché).
		{
			id = "OpenAltBar",
			text = "Ouvre le bar d'altitude",
			reward = EconomyAlpha.V1.AltBar.OpenBonusCents, -- 1 400 €
			condition = "AltBarOpen",
		},
		-- Lot V1-4 (CONTENU_V1 §3.5) : « Ouvre ton hôtel » 6 000 €, versé par V1Service à l'achat de Hotel3 (une seule
		-- fois par sauvegarde). Remplace l'ancien objectif BuildHotel de l'alpha (45 000 €, jamais branché).
		{
			id = "OpenHotel",
			text = "Ouvre ton hôtel",
			reward = EconomyAlpha.V1.Hotel.OpenBonusCents, -- 6 000 €
			condition = "HotelOpen",
		},
		-- DEC-068 (VILLAGE_V2_ETOILES §1.3) : primes des 4e et 5e étoiles (D11 : uniques, aucun revenu continu). Ajoutées
		-- À LA FIN : l'ordre est libre, l'objectif affiché reste le premier non réussi.
		{
			id = "Star4",
			text = "Atteins 4 étoiles de réputation",
			reward = 20_000, -- 200 €
			condition = "Reputation",
			threshold = 88,
		},
		{
			id = "Star5",
			text = "Atteins 5 étoiles de réputation",
			reward = 40_000, -- 400 €
			condition = "Reputation",
			threshold = 95,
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
		-- Phase 3 : kit de l'Art (prix de la première publication) et dameuse (garage compris).
		FirSmall = 200,
		FirLarge = 500,
		FirSnow = 400,
		Deckchair = 400,
		Parasol = 600,
		SkiRack = 600,
		BollardLight = 300,
		Snowman = 400,
		SledWood = 300,
		Woodpile = 500,
		FlagPole = 1_000,
		Groomer = 12_000, -- 120,00 € (tranche B)
		-- B6 (2026-12-07) : petits endroits construits sur un emplacement (1 seul niveau ; EconomyProgression.SmallSpots).
		-- Les pastilles Common ne sont pas un prix payé de l'objet (jamais remboursées) : plafond = prix de construction.
		PhotoSpot = 6_000, -- 60,00 €
		SkiLockers = 4_000, -- 40,00 €
		KidsSledRun = 8_000, -- 80,00 €
		MulledWineStand = 30_000, -- 300,00 €
		-- Alpha, lot 2 : télésiège (EconomyAlpha.Chair.Cost, 1 seul niveau ; branché dans EconomyRules depuis S6-02).
		Chair = 120_000, -- 1 200,00 €
	},

	OfflineIncome = {
		Rate = 0, -- DEC-013 : coupé jusqu'à l'alpha
		MaxHours = 0,
	},

	Guards = {
		LargeCreditCents = 30_000, -- 300,00 € : au-dessus du plus gros crédit légitime (remboursement téléski niv. 2 = 250 €)
		-- Phase 3 (GDD v1.3 §10.6) : 700,00 €/min, au-dessus de « toutes les primes en argent dans la même minute
		-- (12 primes, 580 €) + 55 €/min de clients » (avant : 600,00 € pour 10 primes, 420 €).
		-- GDD v1.4 §11.5 : les trouvailles d'Émile sont comptées avec les primes dans cette garde (valeur inchangée, à
		-- revoir en alpha).
		EarnedPerMinuteWarnCents = 70_000,
		-- ARBRE §4 ter (game-economy-designer, tools/validation/economy_earnrate_guard_check.py) : valeurs reprises
		-- telles quelles d'Utilities/EconomyRules.EarnRateGuard (relecture QA m10, 2026-12-09 : structure seulement).
		EarnRate = {
			PerLevelCents = 6_000,
			SpendBaseCents = 1_500,
			SpendPerLevelCents = 20,
			TreeMaxGain = 0.45,
			SpendMax = 2,
			NightFactor = 1.20,
			RushFactor = 1.20,
			BusSkiers = 30,
			PrimesCents = 58_000,
			Margin = 1.25,
		},
	},

	-- GDD v1.4 §11.5 (validé : DEC-030, DEC-031, DEC-032).
	Heritage = {
		BuvetteRepairCost = 10_000, -- 100,00 € = café neuf (une réparation moins chère serait dominante, §11.2)
		ClearCost = 0,
		ClearRefund = 0,
	},

	StoryFinds = {
		Chance = 0.5, -- 1 chance sur 2
		PityAfterMisses = 1, -- jamais deux missions de suite sans argent
		RevenueMinutes = 2,
		RevenueWindowSeconds = 300, -- moyenne des 5 dernières minutes de station ouverte
		RoundCents = 50, -- arrondi à 0,50 € en dessous
		MinCents = 100, -- sous 1 € : souvenir
		EarlyOpenSeconds = 1_500, -- 25 min de station ouverte cumulée
		EarlyCapCents = 500, -- au plus 5 € par trouvaille avant
		MaxBonusShare = 0.35, -- plafond D11
		DisplayedIncomeSeconds = 30, -- test PS5 du 14/12 : « +500 » à 4 k €/s (plafond des 25 premières minutes)
	},

	Story = {
		Ch1GlowFallbackSeconds = 300, -- E3 : 5 min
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
		-- Prime entière > 0, ou 0 avec un repère offert (DEC-027 point 3 : récompense en objet, aucun argent).
		local gift = objective.gift
		if gift ~= nil then
			assert(objective.reward == 0, `[Config.Economy] Objectif {objective.id} : objet offert ET prime`)
			assert(
				Economy.Beauty.Points[gift] ~= nil and Economy.Decor[gift] == nil,
				`[Config.Economy] Objectif {objective.id} : cadeau {gift} inconnu ou vendu`
			)
		else
			assert(isPositiveInteger(objective.reward), `[Config.Economy] Prime invalide (objectif {index})`)
		end
		if
			objective.condition == "Reputation"
			or objective.condition == "LiftLevel"
			or objective.condition == "ChocolatesServed"
			or objective.condition == "SkiersWelcomed"
			or objective.condition == "SnowQuality"
			or objective.condition == "StationBeauty"
			or objective.condition == "SlopeCount" -- alpha, lot 2 (accroche, aucun objectif encore)
			or objective.condition == "SlopeColors"
		then
			assert(isPositiveInteger(objective.threshold or 0), `[Config.Economy] Seuil absent : {objective.id}`)
		end
	end
	-- Phase 3 : beauté (GDD v1.3 §10.3, §10.6).
	local beauty = Economy.Beauty
	assert(#beauty.Places == 3, "[Config.Economy] Beauty.Places : 3 lieux (Base, Rental, Cafe)")
	assert(beauty.PlaceRadius > 0 and beauty.PlaceCap > 0, "[Config.Economy] Beauty.PlaceRadius / PlaceCap")
	assert(
		beauty.BaseAnchor == "BuildingZoneNearest" or beauty.BaseAnchor == "LiftBottom",
		"[Config.Economy] Beauty.BaseAnchor"
	)
	assert(beauty.FamilyPoints >= 0 and beauty.CustomColorPoints >= 0, "[Config.Economy] Beauty.FamilyPoints")
	-- DEC-087 : paliers (seuils croissants dans 1..PlaceCap, autant de points et de versions que de seuils, cumul <= cap).
	assert(
		#beauty.Tiers >= 1 and #beauty.TierPoints == #beauty.Tiers and #beauty.TierVersion == #beauty.Tiers,
		"[Config.Economy] Beauty.Tiers / TierPoints / TierVersion : même longueur"
	)
	local tierSum, lastTier = 0, 0
	for index, threshold in beauty.Tiers do
		assert(
			isPositiveInteger(threshold) and threshold > lastTier and threshold <= beauty.PlaceCap,
			`[Config.Economy] Beauty.Tiers[{index}] croissant dans 1..PlaceCap`
		)
		lastTier = threshold
		assert(isPositiveInteger(beauty.TierPoints[index]), `[Config.Economy] Beauty.TierPoints[{index}]`)
		local version = beauty.TierVersion[index]
		assert(version == 0 or version == 2 or version == 3, `[Config.Economy] Beauty.TierVersion[{index}] : 0, 2 ou 3`)
		tierSum += beauty.TierPoints[index]
	end
	assert(tierSum <= beauty.TierCap and beauty.TierCap <= 100, "[Config.Economy] Beauty.TierCap")
	for index, place in beauty.Places do
		assert(beauty.TierPlaces[index] == place, "[Config.Economy] Beauty.TierPlaces commence par Beauty.Places")
	end
	assert(
		#beauty.TierPlaces == #beauty.Places + 1 and beauty.TierPlaces[#beauty.TierPlaces] == "Village",
		"[Config.Economy] Beauty.TierPlaces : les 3 lieux puis Village"
	)
	-- v0.2 (QA M3, M5) : borne du village dans la station ; bâtiments attitrés à un des 3 lieux (jamais « Village »).
	assert(
		beauty.VillageStationCap > 0 and beauty.VillageStationCap <= beauty.PlaceCap,
		"[Config.Economy] Beauty.VillageStationCap dans ]0, PlaceCap]"
	)
	for target, place in beauty.TierBuildings do
		assert(
			typeof(target) == "string" and table.find(beauty.Places, place) ~= nil,
			`[Config.Economy] Beauty.TierBuildings.{target} : lieu de Beauty.Places`
		)
	end
	local families: { [string]: boolean } = {}
	for _, name in beauty.FamilyNames do
		families[name] = true
	end
	for kind, points in beauty.Points do
		assert(isPositiveInteger(points), `[Config.Economy] Beauty.Points.{kind}`)
		assert(families[beauty.Families[kind] or ""], `[Config.Economy] Beauty.Families.{kind} inconnue`)
	end
	for kind, price in Economy.Decor do
		assert(isPositiveInteger(price), `[Config.Economy] Decor.{kind} : centimes entiers > 0`)
		local points = beauty.Points[kind]
		assert(points ~= nil, `[Config.Economy] Decor.{kind} sans points de beauté`)
		-- GDD v1.4 §10.6 : 3,5 à 5,5 points par euro « pour qu'aucun objet ne domine » (mât : 35 points pour 10 €).
		local perEuro = points / (price / 100)
		assert(
			perEuro >= 3.5 - 1e-9 and perEuro <= 5.5 + 1e-9,
			`[Config.Economy] Decor.{kind} : {perEuro} points par euro`
		)
	end
	assert(
		Economy.Satisfaction.BeautyMax > 0 and Economy.Satisfaction.BeautyStep > 0,
		"[Config.Economy] Satisfaction.BeautyMax / BeautyStep"
	)
	assert(Economy.Satisfaction.SnowMax >= 0, "[Config.Economy] Satisfaction.SnowMax")
	local cafe = Economy.Cafe
	assert(cafe.SecondCupMax >= 0 and cafe.SecondCupMax <= 1, "[Config.Economy] Cafe.SecondCupMax dans [0, 1]")
	assert(
		math.abs(cafe.SecondCupMax * 10_000 - math.round(cafe.SecondCupMax * 10_000)) < 1e-6,
		"[Config.Economy] Cafe.SecondCupMax : au plus 4 décimales (compteur entier exact)"
	)
	assert(cafe.SecondCupLingerSeconds >= 0, "[Config.Economy] Cafe.SecondCupLingerSeconds")
	-- Phase 3 : neige (qualité par pas de 1/16 en mémoire, exacte en virgule flottante ; sauvegarde en demi-points).
	local snow = Economy.Snow
	assert(snow.SectionLength > 0, "[Config.Economy] Snow.SectionLength")
	assert(
		snow.WearPerDescent >= 0 and snow.WearPerDescent * 16 == math.floor(snow.WearPerDescent * 16),
		"[Config.Economy] Snow.WearPerDescent : multiple de 1/16"
	)
	assert(snow.Start >= 0 and snow.Start <= 100 and snow.Groomed <= 100, "[Config.Economy] Snow.Start / Groomed")
	assert(snow.TrackedLabel <= snow.GroomedLabel, "[Config.Economy] Snow.TrackedLabel <= GroomedLabel")
	assert(Economy.Notes.WaitWindow >= 1, "[Config.Economy] Notes.WaitWindow")
	assert(isPositiveInteger(Economy.StartingBalance), "[Config.Economy] StartingBalance invalide")
	-- DEC-066 (lot V1-1) : l'assert « OfflineIncome.Rate == 0 » de DEC-013 est retiré. Les gains hors ligne lisent
	-- Config/EconomyAlpha.Offline (OfflineService) ; OfflineIncome ci-dessus (prototype) n'est plus lu.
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
		#reputation.StarArrivalsPct == #reputation.Stars,
		"[Config.Economy] Reputation.StarArrivalsPct : une valeur par étoile"
	)
	for _, pct in reputation.StarArrivalsPct do
		assert(pct >= 0 and pct <= 10, "[Config.Economy] Reputation.StarArrivalsPct : 0 à 10 %")
	end
	assert(
		reputation.GiftsPerStar >= 0 and math.floor(reputation.GiftsPerStar) == reputation.GiftsPerStar,
		"[Config.Economy] Reputation.GiftsPerStar"
	)
	-- Règle E4-03 : chaque plafond historique >= prix complet actuel du genre (pose + améliorations).
	local fullPrices: { [string]: number } = {
		Slope = slope.BaseCost + slope.CostPerMeter * math.ceil(slope.MaxLength),
		Lift = lift.Cost + lift.Level2Cost,
		Rental = Economy.Rental.Cost + Economy.Rental.Level2Cost,
		Cafe = Economy.Cafe.Cost + Economy.Cafe.Level2Cost,
		Groomer = Economy.Groomer.Cost, -- phase 3
	}
	for kind, price in Economy.Decor do -- chaque décoration vendue (prototype et kit de la phase 3)
		fullPrices[kind] = price
	end
	-- B6 (CONSTRUCTION_ENCADREE §5.5) : petits endroits, un seul niveau (EconomyProgression.SmallSpots, source unique).
	for kind, spot in EconomyProgression.SmallSpots do
		fullPrices[kind] = spot.Cost
	end
	fullPrices.Chair = EconomyAlpha.Chair.Cost -- alpha, lot 2 : télésiège, un seul niveau
	local ceilingProblem = ConfigChecks.RefundCeilings(Economy.RefundCeilings :: any, fullPrices)
	if ceilingProblem then
		error(ceilingProblem)
	end
	-- GDD v1.4 §11 : vestiges et trouvailles d'Émile.
	local heritage, finds = Economy.Heritage, Economy.StoryFinds
	assert(isPositiveInteger(heritage.BuvetteRepairCost), "[Config.Economy] Heritage.BuvetteRepairCost")
	-- La buvette réparée est un café : son prix payé reste sous le plafond de remboursement du café (règle E4-03).
	assert(
		heritage.BuvetteRepairCost <= Economy.RefundCeilings.Cafe,
		"[Config.Economy] Heritage.BuvetteRepairCost > RefundCeilings.Cafe"
	)
	assert(
		heritage.ClearCost == 0 and heritage.ClearRefund == 0,
		"[Config.Economy] dégager : 0 € dans les deux sens"
	)
	assert(finds.Chance >= 0 and finds.Chance <= 1, "[Config.Economy] StoryFinds.Chance dans [0, 1]")
	assert(
		finds.PityAfterMisses >= 1 and math.floor(finds.PityAfterMisses) == finds.PityAfterMisses,
		"[Config.Economy] StoryFinds.PityAfterMisses"
	)
	assert(finds.RevenueMinutes > 0 and finds.RevenueWindowSeconds >= 1, "[Config.Economy] StoryFinds.Revenue*")
	assert(
		isPositiveInteger(finds.RoundCents) and isPositiveInteger(finds.MinCents),
		"[Config.Economy] StoryFinds.RoundCents / MinCents"
	)
	assert(
		finds.EarlyOpenSeconds >= 0 and finds.EarlyCapCents >= 0 and finds.EarlyCapCents % finds.RoundCents == 0,
		"[Config.Economy] StoryFinds.EarlyCapCents : multiple de RoundCents"
	)
	assert(finds.MaxBonusShare > 0 and finds.MaxBonusShare < 1, "[Config.Economy] StoryFinds.MaxBonusShare dans ]0, 1[")
	assert(Economy.Story.Ch1GlowFallbackSeconds > 0, "[Config.Economy] Story.Ch1GlowFallbackSeconds")
end

return Economy
