--!strict
-- EconomyProgression (Config) : valeurs de la refonte des 10 premières minutes (XP, niveaux, ❄, arbre de 128 compétences, cadeau du jour, boosts, patience, employés ; boutons au sol et sous-améliorations à remplir). Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
--
-- ⚠ SQUELETTE : VALEURS DE L'ÉTUDE, À CONFIRMER PAR L'ÉCONOMIE. Recopiées par le Lead (étape B1, 2026-12-07) depuis
-- docs/design/ARBRE_COMPETENCES_XP.md §1.2, §1.4, §2.1 à §2.3, §3.1, §3.2, §3.5, §3.6, §3.7 (validé DEC-046), sans
-- aucun changement de chiffre. Le game-economy-designer relit et devient le seul à modifier les valeurs.
-- `Pads` (43 boutons, étude §4.3 a) et `Upgrades` (ARBRE §3.4) sont VIDES : à remplir par le game-economy-designer
-- (emplacements `spot` à fixer avec le Lead en B2). Aucun service ne lit ce module avant B2.
--
-- Conventions (comme Config/Economy) : MONTANTS en CENTIMES ENTIERS, durées en SECONDES, parts en fractions
-- (0,02 = +2 %), points de part ou de note en unités. Table gelée en profondeur. Contrôles : tests/unit/Refonte.spec.

local Refonte = require(script.Parent.Parent.Types.Refonte)

type SkillEffect = Refonte.SkillEffect
type SkillNodeSpec = Refonte.SkillNodeSpec
type SkillBranch = Refonte.SkillBranch
type SkillRule = Refonte.SkillRule
type SkillStat = Refonte.SkillStat

export type XpConfig = {
	ClientStaff: number, -- XP par client servi par un employé
	ClientManual: number, -- XP par client servi par le joueur
	Pct: { [string]: number }, -- Refonte.XpSource (sources « % ») -> part du niveau en cours
	RevenueFirstCents: number, -- 1er palier de recettes (100 €)
	RevenueSeries: { number }, -- 1, 2, 5 (× 10ᵏ)
	MaxCopiesPerType: number, -- 3
}

export type LevelConfig = { A: number, B: number, C: number, RoundTo: number } -- R(n) = arrondi à RoundTo de A n^B + C

export type PointsConfig = { PerLevel: number, BonusEvery: number, PerChapter: number }

export type TreeConfig = {
	OpenLevel: number, -- l'arbre s'ouvre au niveau 3 (et après le carnet d'Émile)
	BranchOpenLevel: { [string]: number }, -- SkillBranch -> niveau ; VIL : 0 = avec le village (VillageAvailable)
	VillageAvailable: boolean, -- faux tant que le village n'existe pas (DEC-043)
	StageLevel: { [string]: number }, -- "II" -> 10, "III" -> 30 (étage I : ouverture de la branche)
	SignatureLevel: { [string]: { number } }, -- SkillBranch -> { niveau SA, niveau SB }
	Cost: { Stage: number, Signature: number, Mastery: number },
	RespecFree: boolean,
	Caps: { [string]: number }, -- SkillStat -> plafond (ARBRE §2.2)
	Nodes: { SkillNodeSpec }, -- 128 compétences, ordre : branche (BranchOrder) puis index
}

export type DailyConfig = {
	Days: { Refonte.DailyDaySpec },
	FirstEverDay1Cents: number, -- le tout 1er jour 1 : 20 € (cagnotte d'Émile)
	CooldownSeconds: number, -- 20 h après la dernière récupération
	ResetOnMiss: boolean, -- faux : un jour manqué ne fait rien perdre
	RefWindowSeconds: number, -- fenêtre du revenu de référence (5 dernières minutes, hors Fête)
	RoundDownCents: number, -- arrondi à 0,50 € en dessous
}

export type ProgressionConfig = {
	Xp: XpConfig,
	Level: LevelConfig,
	Points: PointsConfig,
	Tree: TreeConfig,
	Daily: DailyConfig,
	Boosts: { [string]: Refonte.BoostConfig }, -- BoostKind -> réglages
	Patience: Refonte.PatienceConfig,
	Staff: { [string]: Refonte.StaffPostConfig }, -- StaffPost -> poste
	StaffLevelMax: number, -- niveau affiché maximal d'un employé (7)
	Pads: { Refonte.PadSpec }, -- À REMPLIR (game-economy-designer)
	Upgrades: { [string]: Refonte.UpgradeTargetSpec }, -- UpgradeTargetKind -> lignes ; À REMPLIR (game-economy-designer)
}

local function e(stat: SkillStat, amount: number, scope: string?): SkillEffect
	return { stat = stat, amount = amount, scope = scope }
end

-- Une entrée de branche : effets chiffrés (plafonnés) et règle qualitative éventuelle.
type Entry = { effects: { SkillEffect }, rule: SkillRule? }
local function k(effects: { SkillEffect }, rule: SkillRule?): Entry
	return { effects = effects, rule = rule }
end

-- Construit les 16 nœuds d'une branche à partir de 16 entrées dans l'ordre : 1..6, SA, 7..14, SB.
local function branch(code: SkillBranch, entries: { Entry }): { SkillNodeSpec }
	assert(#entries == 16, `[Config.EconomyProgression] branche {code} : 16 entrées attendues`)
	local nodes: { SkillNodeSpec } = {}
	local chain = 0
	for position, entry in entries do
		local stage: Refonte.SkillStage
		local index: number
		local id: string
		if position == 7 then
			stage, index, id = "SA", 6.5, `{code}_SA`
		elseif position == 16 then
			stage, index, id = "SB", 14.5, `{code}_SB`
		else
			chain += 1
			stage = if chain <= 6 then "I" elseif chain <= 11 then "II" else "III"
			index, id = chain, string.format("%s_%02d", code, chain)
		end
		table.insert(
			nodes,
			{ id = id, branch = code, stage = stage, index = index, effects = entry.effects, rule = entry.rule }
		)
	end
	return nodes
end

local NODES: { SkillNodeSpec } = {}
local function add(nodes: { SkillNodeSpec })
	for _, node in nodes do
		table.insert(NODES, node)
	end
end

-- Accueil et guichet (ARBRE §2.3). Effets « encaissement » : guichet seulement (scope "Tickets").
add(branch("ACC", {
	k({ e("Arrivals", 0.02) }), -- 01 Bouche-à-oreille
	k({ e("CounterPatience", 10) }), -- 02 Accueil chaleureux
	k({ e("Arrivals", 0.03) }), -- 03 Navette du ski-club
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 04 Monnaie préparée
	k({ e("Arrivals", 0.02) }), -- 05 Affiches au col
	k({ e("CounterPatience", 5) }), -- 06 Banc de la file
	k({}, "WeekendBus"), -- SA Car du week-end (niv. 15)
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 07 Forfaits à la journée
	k({ e("Arrivals", 0.02) }), -- 08 Panneaux sur la route
	k({ e("CounterPatience", 10) }), -- 09 Thé offert dans la file
	k({ e("Arrivals", 0.03) }), -- 10 Office du tourisme
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 11 Deuxième file
	k({ e("Arrivals", 0.03) }), -- 12 Navette de la gare
	k({ e("Arrivals", 0.03) }), -- 13 Accueil en plusieurs langues
	k({ e("StaffSpeed", 0.04, "Tickets") }), -- 14 Bornes de forfaits
	k({}, "NeverLeaves"), -- SB La file d'Émile (niv. 60)
}))

-- Remontées.
add(branch("REM", {
	k({ e("LiftCapacity", 0.02) }), -- 01 Perches bien réglées
	k({ e("LiftPatience", 10) }), -- 02 Musique au départ
	k({ e("LiftUpgradeDiscount", 0.03) }), -- 03 Graissage régulier
	k({ e("LiftCapacity", 0.03) }), -- 04 Pisteur au départ
	k({ e("LiftPatience", 10) }), -- 05 Abri de file
	k({ e("LiftCapacity", 0.02) }), -- 06 Câbles contrôlés
	k({}, "SharedQueues"), -- SA Files partagées (niv. 20)
	k({ e("LiftCapacity", 0.03) }), -- 07 Moteurs révisés
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 08 Plans d'Émile
	k({ e("LiftPatience", 10) }), -- 09 Gare chauffée d'Émile
	k({ e("Satisfaction", 1) }), -- 10 Sièges rembourrés
	k({ e("LiftCapacity", 0.04) }), -- 11 Commande électronique
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 12 Achats en gros
	k({ e("LiftCapacity", 0.04) }), -- 13 Équipe de maintenance
	k({ e("LiftUpgradeDiscount", 0.04) }), -- 14 Pièces d'avance
	k({}, "RushHour"), -- SB Heure de pointe (niv. 70) : +20 % temporaire
}))

-- Restauration et petits endroits.
add(branch("SER", {
	k({ e("BarShare", 2) }), -- 01 Chocolat bien chaud
	k({ e("RentalPrice", 0.02) }), -- 02 Skis bien fartés
	k({ e("SmallShare", 2) }), -- 03 Casiers bien rangés
	k({ e("BarPrice", 0.02) }), -- 04 Crêpes au sucre
	k({ e("BarShare", 2) }), -- 05 Terrasse au soleil
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 06 Fournisseurs de la vallée
	k({ e("BarShare", 5) }, "DishOfTheDay"), -- SA Plat du jour (niv. 30)
	k({ e("SmallShare", 2) }), -- 07 Photo souvenir
	k({ e("RentalPackShare", 3) }), -- 08 Pack casque et bâtons
	k({ e("BarPrice", 0.03) }), -- 09 Vin chaud maison
	k({ e("BarShare", 2) }), -- 10 Banc chauffant
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 11 Remises fournisseurs
	k({ e("SmallShare", 3) }), -- 12 Luge du soir
	k({ e("SmallPrice", 0.03) }), -- 13 Recettes d'Émile
	k({ e("ServiceUpgradeDiscount", 0.05) }), -- 14 Achats groupés
	k({}, "TerraceService"), -- SB Service en terrasse (niv. 90)
}))

-- Pistes et neige. PIS_SB : repli +3 % d'arrivées sans cycle jour-nuit (scope "NoDayCycle", compté dans le plafond).
add(branch("PIS", {
	k({ e("SlopeNote", 1) }), -- 01 Balisage soigné
	k({ e("SnowWear", 0.05) }), -- 02 Neige tassée
	k({ e("GroomerSpeed", 0.05) }), -- 03 Dameuse rodée
	k({ e("Arrivals", 0.02) }), -- 04 Pistes damées
	k({ e("SlopeNote", 1) }), -- 05 Filets et matelas
	k({ e("SnowWear", 0.05) }), -- 06 Neige du matin
	k({}, "ArtificialSnow"), -- SA Neige de culture (niv. 25)
	k({ e("GroomerSpeed", 0.05) }), -- 07 Dameuse chauffée
	k({ e("SlopeNote", 1) }), -- 08 Pistes élargies
	k({ e("SnowWear", 0.05) }), -- 09 Canons d'appoint
	k({ e("Arrivals", 0.02) }), -- 10 Panorama noté
	k({ e("SlopeNote", 1) }), -- 11 Bosses sculptées
	k({ e("GroomerSpeed", 0.10) }), -- 12 Dameuse à treuil
	k({ e("SnowWear", 0.10) }), -- 13 Neige d'altitude
	k({ e("SnowWear", 0.05) }), -- 14 Canons sur les crêtes
	k({ e("Arrivals", 0.03, "NoDayCycle") }, "NightSkiing"), -- SB Ski de nuit (niv. 80)
}))

-- Équipe. « Patience à tous les postes » : scope "AllPosts".
add(branch("EQU", {
	k({ e("StaffSpeed", 0.02) }), -- 01 Tablier neuf
	k({ e("StaffUpgradeDiscount", 0.03) }), -- 02 Formation express
	k({ e("StaffSpeed", 0.03) }), -- 03 Pause chocolat
	k({ e("CounterPatience", 5, "AllPosts") }), -- 04 Badge du personnel
	k({ e("StaffSpeed", 0.02) }), -- 05 Rotation des postes
	k({ e("Satisfaction", 1) }), -- 06 Uniformes d'Émile
	k({}, "ServeTogether"), -- SA Encaisser à deux (niv. 35) : +25 % hors plafond
	k({ e("StaffSpeed", 0.03) }), -- 07 Caisse rapide
	k({ e("HireDiscount", 0.10) }), -- 08 Recrutement au village
	k({ e("StaffUpgradeDiscount", 0.04) }), -- 09 Tutorat
	k({ e("StaffSpeed", 0.02) }), -- 10 Repas du personnel
	k({ e("CounterPatience", 5, "AllPosts") }), -- 11 Esprit d'équipe
	k({ e("StaffSpeed", 0.03) }), -- 12 Logement du personnel
	k({ e("StaffUpgradeDiscount", 0.04) }), -- 13 Plans de formation
	k({ e("StaffSpeed", 0.03) }), -- 14 Maîtres du métier
	k({}, "Versatility"), -- SB Polyvalence (niv. 100)
}))

-- Événements et Fête.
add(branch("EVE", {
	k({ e("PartyDuration", 15) }), -- 01 Fanions de fête
	k({ e("SpeedDuration", 30) }), -- 02 Chaussures légères
	k({ e("PartyDuration", 15) }), -- 03 Clochettes
	k({}, "PartyShuttle"), -- 04 Annonce au micro
	k({ e("SpeedDuration", 30) }), -- 05 Lampions
	k({ e("PartySatisfaction", 2) }), -- 06 Musique d'ambiance
	k({ e("FreePartiesPerDay", 1), e("PartyDailyCap", 300) }, "SaturdayParty"), -- SA Fête du samedi (niv. 40)
	k({ e("PartyDuration", 15) }), -- 07 Feux de Bengale
	k({}, "PartyEveryThirdObjective"), -- 08 Carnet des fêtes
	k({ e("PartyDuration", 15) }), -- 09 Grand bal
	k({ e("BoostStock", 2) }), -- 10 Calendrier des fêtes
	k({ e("PartyCounterPatience", 10) }), -- 11 Moniteurs déguisés (dans le plafond de 40 s)
	k({ e("SpeedDuration", 60) }), -- 12 Feu de camp
	k({}, "TorchDescent"), -- 13 Retraite aux flambeaux
	k({}, "StarParty"), -- 14 Festival d'hiver
	k({ e("PartyDailyCap", 300) }, "GrandParty"), -- SB Grande Fête (niv. 110)
}))

-- Réputation et Guide des Neiges.
add(branch("REP", {
	k({ e("ReputationSpeed", 0.04) }), -- 01 Livre d'or
	k({ e("Satisfaction", 1) }), -- 02 Sourire de Marcel
	k({}, "ClearBubbles"), -- 03 Bulles claires
	k({ e("Satisfaction", 1) }), -- 04 Toilettes propres
	k({ e("ReputationSpeed", 0.04) }), -- 05 Avis des habitués
	k({ e("Satisfaction", 1) }), -- 06 Plan des pistes
	k({}, "GuideNotebook"), -- SA Carnet du Guide (niv. 45)
	k({ e("ReputationSpeed", 0.04) }), -- 07 Panneau des records
	k({ e("Arrivals", 0.02) }), -- 08 Photographe
	k({ e("Satisfaction", 1) }), -- 09 Accueil des familles
	k({ e("ReputationSpeed", 0.04) }), -- 10 Réponses aux avis
	k({ e("Beauty", 0.05) }), -- 11 Station photogénique
	k({ e("Arrivals", 0.02) }), -- 12 Label « Station familiale »
	k({ e("Beauty", 0.05) }), -- 13 Vitrine d'Émile
	k({ e("ReputationSpeed", 0.04) }), -- 14 Critiques élogieuses
	k({}, "Ambassadors"), -- SB Ambassadeurs (niv. 120) : temporaire, hors plafond permanent
}))

-- Village de montagne (PROVISOIRE, verrouillé ; à revoir quand le village sera conçu).
add(branch("VIL", {
	k({ e("VillageArrivals", 0.03) }), -- 01 Chambres chez l'habitant
	k({ e("VillageShopShare", 2) }), -- 02 Boulangerie
	k({ e("VillageWalk", 0.05) }), -- 03 Sentier éclairé
	k({ e("VillageArrivals", 0.03) }), -- 04 Gîte de la vallée
	k({ e("VillageShopShare", 2) }), -- 05 Marché d'hiver
	k({ e("VillageSatisfaction", 1) }), -- 06 Patinoire en bois
	k({}, "MountainTrain"), -- SA Petit train de montagne (niv. 50)
	k({ e("VillageArrivals", 0.04) }), -- 07 Hôtel des cimes
	k({ e("VillageWalk", 0.05) }), -- 08 Navette village-pistes
	k({ e("VillageShopShare", 3) }), -- 09 Restaurants du village
	k({ e("VillageBeauty", 0.05) }), -- 10 Fontaine gelée
	k({ e("VillageArrivals", 0.04) }), -- 11 Gare restaurée
	k({ e("VillageShopShare", 3) }), -- 12 Boutiques de souvenirs
	k({ e("VillagePartySatisfaction", 2) }), -- 13 Rues illuminées
	k({ e("VillageArrivals", 0.05) }), -- 14 Grand hôtel
	k({ e("VillageArrivals", 0.05) }), -- SB Station-village (niv. 130)
}))

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, child in value :: any do
			deepFreeze(child)
		end
		table.freeze(value :: any)
	end
	return value
end

local EconomyProgression: ProgressionConfig = {
	-- ARBRE §1.2, §3.7.
	Xp = {
		ClientStaff = 1,
		ClientManual = 3,
		Pct = {
			SmallPad = 0.02,
			Step = 0.05,
			Build = 0.15,
			BuildingLevel = 0.30,
			BeautyPoint = 0.01,
			Objective = 0.20,
			Star = 0.50,
			Mission = 0.30,
			Chapter = 0.50,
			RevenueMilestone = 0.25,
		},
		RevenueFirstCents = 10000,
		RevenueSeries = { 1, 2, 5 },
		MaxCopiesPerType = 3,
	},
	-- ARBRE §1.4 : R(n) = arrondi à 5 de (36 × n^0,8 + 44).
	Level = { A = 36, B = 0.8, C = 44, RoundTo = 5 },
	Points = { PerLevel = 1, BonusEvery = 10, PerChapter = 1 },
	-- ARBRE §2.1, §2.2, §3.7.
	Tree = {
		OpenLevel = 3,
		BranchOpenLevel = { ACC = 3, REM = 5, SER = 7, PIS = 10, EQU = 13, EVE = 16, REP = 20, VIL = 0 },
		VillageAvailable = false,
		StageLevel = { II = 10, III = 30 },
		SignatureLevel = {
			ACC = { 15, 60 },
			REM = { 20, 70 },
			PIS = { 25, 80 },
			SER = { 30, 90 },
			EQU = { 35, 100 },
			EVE = { 40, 110 },
			REP = { 45, 120 },
			VIL = { 50, 130 },
		},
		Cost = { Stage = 1, Signature = 2, Mastery = 1 },
		RespecFree = true,
		Caps = {
			Arrivals = 0.30,
			StaffSpeed = 0.35,
			CounterPatience = 40, -- PartyCounterPatience (EVE_11) compte DANS ce plafond pendant une Fête
			PartyCounterPatience = 40,
			LiftCapacity = 0.25,
			LiftPatience = 40,
			LiftUpgradeDiscount = 0.15,
			ServiceUpgradeDiscount = 0.15,
			StaffUpgradeDiscount = 0.15,
			HireDiscount = 0.10,
			BarShare = 12,
			SmallShare = 12,
			RentalPackShare = 12,
			BarPrice = 0.10,
			RentalPrice = 0.10,
			SmallPrice = 0.10,
			SnowWear = 0.30,
			GroomerSpeed = 0.25,
			SlopeNote = 5,
			Satisfaction = 6,
			PartySatisfaction = 2,
			ReputationSpeed = 0.20,
			Beauty = 0.10,
			PartyDuration = 60,
			SpeedDuration = 120,
			BoostStock = 2,
			FreePartiesPerDay = 1,
			PartyDailyCap = 600,
			VillageArrivals = 0.25,
			-- Village : l'ARBRE §2.2 ne donne pas de plafond pour ces chiffres provisoires ; plafond = total actuel,
			-- à fixer par le game-economy-designer quand le village sera conçu.
			VillageShopShare = 10,
			VillageWalk = 0.10,
			VillageSatisfaction = 1,
			VillagePartySatisfaction = 2,
			VillageBeauty = 0.05,
		},
		Nodes = NODES,
	},
	-- ARBRE §3.1.
	Daily = {
		Days = {
			{ day = 1, moneyMinutes = 3, moneyMinCents = 2000 },
			{ day = 2, partySeconds = 180 },
			{ day = 3, moneyMinutes = 5, moneyMinCents = 3000 },
			{ day = 4, speedSeconds = 300 },
			{ day = 5, decor = "Common" },
			{ day = 6, moneyMinutes = 5, moneyMinCents = 3000, partySeconds = 180 },
			{ day = 7, moneyMinutes = 10, moneyMinCents = 6000, decor = "Rare" },
		},
		FirstEverDay1Cents = 2000,
		CooldownSeconds = 20 * 3600,
		ResetOnMiss = false,
		RefWindowSeconds = 300,
		RoundDownCents = 50,
	},
	-- ARBRE §3.2 : toujours gratuits, aucune version Robux (D11, DEC-041).
	Boosts = {
		Party = {
			Multiplier = 2,
			DurationSeconds = 180,
			MaxRemainingSeconds = 540,
			DailyCapSeconds = 1800,
			StockMax = 5,
		},
		Speed = { Multiplier = 1.5, DurationSeconds = 300, MaxRemainingSeconds = 900, StockMax = 5 },
	},
	-- ARBRE §3.6 (DEC-046 point 1).
	Patience = { QueueVisibleMax = 12, AfterHireSeconds = 60, OfferSeconds = 15, GuideToCounterSeconds = 10 },
	-- ARBRE §3.5 (prix arrondis à l'euro).
	Staff = {
		Tickets = {
			HireCost = 3000,
			BaseRatePerMinute = 7.5,
			SpeedSteps = { 8000, 11200, 15700, 22000, 30700 },
			KindnessSteps = { 4000, 6000, 9000, 13500, 20300 },
			ExtraSteps = { 6000, 15000, 24000 },
			SpeedPerStep = 0.15,
			KindnessPatiencePerStep = 10,
			KindnessNotePerStep = 1,
		},
		Rental = {
			HireCost = 6000,
			BaseRatePerMinute = 6,
			OfferPrice = 200,
			OfferAcceptance = 0.5,
			SpeedSteps = { 9000, 12600, 17600, 24700, 34600 },
			KindnessSteps = { 5000, 7500, 11300, 16900, 25300 },
			ExtraSteps = { 12000, 24000, 40000 },
			SpeedPerStep = 0.15,
			KindnessAcceptPerStep = 0.04,
			Unlock = "RentalLevel2",
		},
		Bar = {
			HireCost = 4500,
			BaseRatePerMinute = 6,
			OfferPrice = 150,
			OfferAcceptance = 0.5,
			SpeedSteps = { 7000, 9800, 13700, 19200, 26900 },
			KindnessSteps = { 4000, 6000, 9000, 13500, 20300 },
			ExtraSteps = { 10000, 20000, 35000 },
			SpeedPerStep = 0.15,
			KindnessAcceptPerStep = 0.04,
			Unlock = "CafeCounter",
		},
	},
	StaffLevelMax = 7,
	Pads = {}, -- À REMPLIR : étude §4.3 a (43 boutons, ordre et prix) + ARBRE §3.3 (fanions, lanterne, luge, transat)
	Upgrades = {}, -- À REMPLIR : ARBRE §3.4 (téléski, panneau d'accueil, guichet, location, buvette, petits endroits, télésiège)
}

-- Contrôles au chargement (structure ; les plafonds de l'arbre sont vérifiés par tests/unit/Refonte.spec).
do
	local function isPositiveInteger(value: number): boolean
		return value == value and value > 0 and value == math.floor(value)
	end
	local p = EconomyProgression
	assert(#p.Tree.Nodes == 128, "[Config.EconomyProgression] 128 compétences attendues")
	local seen: { [string]: boolean } = {}
	for _, node in p.Tree.Nodes do
		assert(not seen[node.id], `[Config.EconomyProgression] compétence en double : {node.id}`)
		seen[node.id] = true
		assert(string.match(node.id, "^%a[%w_]*$") ~= nil and #node.id <= 16, "[Config.EconomyProgression] id")
		for _, effect in node.effects do
			assert(p.Tree.Caps[effect.stat] ~= nil, `[Config.EconomyProgression] {node.id} : chiffre sans plafond`)
			assert(effect.amount > 0 and effect.amount == effect.amount, `[Config.EconomyProgression] {node.id} effet`)
		end
	end
	assert(#p.Daily.Days == 7, "[Config.EconomyProgression] cadeau du jour : 7 jours")
	for index, day in p.Daily.Days do
		assert(day.day == index, "[Config.EconomyProgression] Daily.Days dans l'ordre")
		assert(day.moneyMinCents == nil or isPositiveInteger(day.moneyMinCents), "[Config.EconomyProgression] plancher")
	end
	for post, staff in p.Staff do
		assert(isPositiveInteger(staff.HireCost), `[Config.EconomyProgression] Staff.{post}.HireCost`)
		for _, list in { staff.SpeedSteps, staff.KindnessSteps, staff.ExtraSteps } do
			for _, price in list do
				assert(isPositiveInteger(price), `[Config.EconomyProgression] Staff.{post} : centimes entiers > 0`)
			end
		end
		assert(#staff.SpeedSteps == 5 and #staff.KindnessSteps == 5 and #staff.ExtraSteps == 3, "pastilles 5/5/3")
	end
	for kind, boost in p.Boosts do
		assert(
			boost.DurationSeconds > 0 and boost.MaxRemainingSeconds >= boost.DurationSeconds,
			`[Config.EconomyProgression] Boosts.{kind}`
		)
	end
	-- D11 / DEC-041 : la Fête double, jamais plus.
	assert(p.Boosts.Party.Multiplier == 2, "[Config.EconomyProgression] Fête : ×2, jamais ×3")
end

return deepFreeze(EconomyProgression)
