--!strict
-- EconomyMult (Config) : achats qui multiplient la recette (DEC-172 option 1, DEC-173 variante D cas (a) : plafonds actuels, contenu fini vers 1 h 25 ;
-- paliers 1 à 4 de DEC-171, puis 3 paliers de 12, 12 et 10 achats, un achat toutes les 30 s, remboursement visé 4,5 min ; renaissance et grande montagne plus tard).
-- DEC-181 (2026-12-15, Mathis) : GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_flux_sim.py --write` (le contrôle R5 d'economy_multiplicative_sim
-- compare à cette sortie). €/s = BASE (clients servis/min x dépense, plafonnée par le guichet, monte doucement) x MULTIPLICATEUR. Chaque achat
-- d'un palier porte le MÊME bonus garanti (Gain = Gains[clé]), indépendant du flux ; Jump = saut du plan D(a). Guichet (Léa, Rapidité #1-#4)
-- et téléski (Moteur #4) remontés aux paliers 1 à 3. Les lignes « Calage OBJET PAR OBJET » ci-dessous décrivent l'ancien calage (historique).
-- LU PAR PERSONNE pour l'instant (lot 1 : Utilities/MultRules, derrière Features.MultiplicativeBuys).
--
-- Modèle : recette client = base du jeu (arrivées x dépense) x produit des bonus. Un palier s'ouvre par son OUVREUR (clé Opener, saut Jump
-- sur toute la recette), puis chaque ACHAT (clé de Keys, prix de Prices au même rang) multiplie la recette par 1 + Gains[clé]. Gain = bonus pur
-- typique du palier (valeur de repli). RealGain = gain visible visé par achat, base comprise (information). Calage OBJET PAR OBJET (lot 0 bis) :
-- Gains[clé] = max(0, x / g - 1), g = croissance de la base du jeu apportée par cet objet (docs/design/INVENTAIRE_ACHATS_DEC173.md), x = le
-- multiplicateur réel du palier ; Jump de l'ouvreur = saut du plan / g de l'ouvreur. Prix : unités stockées du jeu (euros entiers, DEC-126),
-- 3 chiffres significatifs, croissants dans le palier. Les objets absents de Keys (portes de 15 k à 65 k clients, apparences, styles de
-- l'après-chalet, pistes, dameuse) gardent leur prix et ne portent aucun bonus.
-- DEC-178 (2026-12-14, option A, chemin réel du télésiège) : le palier 1 s'ouvre par CARNET (gratuit, OpenerPrice 0, fin du Réveil) ; la 2e piste
-- (~8 000, objectif Welcome100Skiers, construction libre : AUCUNE clé) fait monter la base et entre dans le Jump du palier 1 ; la pose du télésiège
-- est la clé LVL:Chair#1 (une remontée posée a level = 1 ; BUILD:Chair ne lit que les bâtiments), puis Chair/Sections#1 (achat du palier 1), #2 (ouvreur
-- du palier 2), #3 (ouvreur du palier 3).
-- Le palier 0 n'est PAS ici (EconomyNewStart) ; EconomyNewStart.SpendFactor RESTE à 2 (compris dans les
-- 544 €/s de base du carnet). Nuit d'hôtel et hôte VIP : le bonus entre dans ItemsFactor ; IncomePerMinute reste AVANT le bonus.

local EconomyMult = {
	Version = 2,
	Base = { Growth = 37, SaturationPurchases = 435 }, -- information : base du jeu du carnet à « tout acheter » (le Lead : x37, jamais plafonnée)
	MaxPrice = 25_000_000_000_000, -- plafond de contrôle (2,5e13 < LegacyMaxCents 1e14 / 2) ; MaxStepsPerLine = 64 (RefonteSave)
	Items = { NightAndVipUseBonus = true, IncomePerMinuteExcludesBonus = true },
	Tiers = {
		{
			Tier = 1,
			Jump = 2.08,
			Gain = 0.04517,
			RealGain = 0.1,
			Purchases = 24,
			OpenerPrice = 0,
			Opener = "CARNET",
			Prices = {
				15_600, 17_900, 19_100, 20_400, 23_200, 26_500,
				30_300, 32_300, 34_500, 39_400, 45_000, 51_300,
				58_500, 62_500, 66_800, 76_200, 86_900, 99_200,
				113_000, 129_000, 147_000, 168_000, 192_000, 219_000,
			},
			Keys = {
				"UP:WelcomeSign/Ads#5", "UP:WelcomeSign/Transport#5", "CREW:Tickets/Speed#1",
				"UP:WelcomeSign/Partners#3", "BUILD:MulledWineStand", "UP:WelcomeSign/Partners#4",
				"UP:WelcomeSign/Partners#5", "UP:TBar/Motor#4", "BUILD:SkiLockers",
				"BUILD:PhotoSpot", "UP:Rental/Gear#1", "UP:SmallSpots/Common#1",
				"BUILD:KidsSledRun", "CREW:Tickets/Speed#2", "UP:Rental/Gear#2",
				"UP:SmallSpots/Common#2", "UP:Rental/Gear#3", "UP:SmallSpots/Common#3",
				"UP:WelcomeSign/Ads#6", "LVL:Chair#1", "UP:Chair/Sections#1",
				"UP:Rental/Gear#4", "UP:SmallSpots/Common#4", "UP:WelcomeSign/Ads#7",
			},
			Gains = {
				["UP:WelcomeSign/Ads#5"] = 0.04517, ["UP:WelcomeSign/Transport#5"] = 0.04517, ["CREW:Tickets/Speed#1"] = 0.04517,
				["UP:WelcomeSign/Partners#3"] = 0.04517, ["BUILD:MulledWineStand"] = 0.04517, ["UP:WelcomeSign/Partners#4"] = 0.04517,
				["UP:WelcomeSign/Partners#5"] = 0.04517, ["UP:TBar/Motor#4"] = 0.04517, ["BUILD:SkiLockers"] = 0.04517,
				["BUILD:PhotoSpot"] = 0.04517, ["UP:Rental/Gear#1"] = 0.04517, ["UP:SmallSpots/Common#1"] = 0.04517,
				["BUILD:KidsSledRun"] = 0.04517, ["CREW:Tickets/Speed#2"] = 0.04517, ["UP:Rental/Gear#2"] = 0.04517,
				["UP:SmallSpots/Common#2"] = 0.04517, ["UP:Rental/Gear#3"] = 0.04517, ["UP:SmallSpots/Common#3"] = 0.04517,
				["UP:WelcomeSign/Ads#6"] = 0.04517, ["LVL:Chair#1"] = 0.04517, ["UP:Chair/Sections#1"] = 0.04517,
				["UP:Rental/Gear#4"] = 0.04517, ["UP:SmallSpots/Common#4"] = 0.04517, ["UP:WelcomeSign/Ads#7"] = 0.04517,
			},
		},
		{
			Tier = 2,
			Jump = 1.48,
			Gain = 0.07409,
			RealGain = 0.1,
			Purchases = 25,
			OpenerPrice = 665_000,
			Opener = "UP:Chair/Sections#2",
			Prices = {
				171_000, 191_000, 214_000, 239_000, 268_000, 300_000,
				335_000, 354_000, 375_000, 420_000, 469_000, 525_000,
				588_000, 658_000, 736_000, 823_000, 921_000, 1_030_000,
				1_150_000, 1_290_000, 1_440_000, 1_620_000, 1_810_000, 2_020_000,
				2_260_000,
			},
			Keys = {
				"UP:WelcomeSign/Transport#6", "UP:Rental/Gear#5", "UP:WelcomeSign/Ads#8",
				"UP:SmallSpots/Common#5", "UP:WelcomeSign/Transport#7", "UP:Rental/Gear#6",
				"UP:WelcomeSign/Ads#9", "CREW:Tickets/Speed#3", "UP:SmallSpots/Common#6",
				"UP:Rental/Gear#7", "UP:WelcomeSign/Transport#8", "UP:Rental/Gear#8",
				"UP:WelcomeSign/Ads#10", "UP:WelcomeSign/Transport#9", "UP:SmallSpots/Common#7",
				"UP:Rental/Gear#9", "UP:WelcomeSign/Ads#11", "UP:Rental/Gear#10",
				"UP:WelcomeSign/Transport#10", "UP:SmallSpots/Common#8", "UP:WelcomeSign/Partners#6",
				"UP:Rental/Gear#11", "UP:WelcomeSign/Ads#12", "UP:WelcomeSign/Transport#11",
				"UP:WelcomeSign/Partners#7",
			},
			Gains = {
				["UP:WelcomeSign/Transport#6"] = 0.07409, ["UP:Rental/Gear#5"] = 0.07409, ["UP:WelcomeSign/Ads#8"] = 0.07409,
				["UP:SmallSpots/Common#5"] = 0.07409, ["UP:WelcomeSign/Transport#7"] = 0.07409, ["UP:Rental/Gear#6"] = 0.07409,
				["UP:WelcomeSign/Ads#9"] = 0.07409, ["CREW:Tickets/Speed#3"] = 0.07409, ["UP:SmallSpots/Common#6"] = 0.07409,
				["UP:Rental/Gear#7"] = 0.07409, ["UP:WelcomeSign/Transport#8"] = 0.07409, ["UP:Rental/Gear#8"] = 0.07409,
				["UP:WelcomeSign/Ads#10"] = 0.07409, ["UP:WelcomeSign/Transport#9"] = 0.07409, ["UP:SmallSpots/Common#7"] = 0.07409,
				["UP:Rental/Gear#9"] = 0.07409, ["UP:WelcomeSign/Ads#11"] = 0.07409, ["UP:Rental/Gear#10"] = 0.07409,
				["UP:WelcomeSign/Transport#10"] = 0.07409, ["UP:SmallSpots/Common#8"] = 0.07409, ["UP:WelcomeSign/Partners#6"] = 0.07409,
				["UP:Rental/Gear#11"] = 0.07409, ["UP:WelcomeSign/Ads#12"] = 0.07409, ["UP:WelcomeSign/Transport#11"] = 0.07409,
				["UP:WelcomeSign/Partners#7"] = 0.07409,
			},
		},
		{
			Tier = 3,
			Jump = 2.0,
			Gain = 0.07447,
			RealGain = 0.08,
			Purchases = 41,
			OpenerPrice = 9_690_000,
			Opener = "UP:Chair/Sections#3",
			Prices = {
				2_850_000, 3_130_000, 3_440_000, 3_780_000, 4_160_000, 4_570_000,
				5_030_000, 5_530_000, 6_080_000, 6_680_000, 7_350_000, 7_710_000,
				8_080_000, 8_880_000, 9_760_000, 10_700_000, 11_800_000, 13_000_000,
				14_300_000, 15_700_000, 17_200_000, 18_900_000, 20_800_000, 22_900_000,
				25_200_000, 27_700_000, 30_400_000, 33_400_000, 36_800_000, 40_400_000,
				44_400_000, 48_900_000, 53_700_000, 59_000_000, 64_900_000, 71_400_000,
				78_400_000, 86_200_000, 94_800_000, 104_000_000, 115_000_000,
			},
			Keys = {
				"VIL:Gate", "VIL:Station1", "VIL:Shop1",
				"VIL:Lodge1", "VIL:Cafe", "VIL:Rescue",
				"VIL:Fountain", "UP:Rental/Gear#12", "GC:Found",
				"GC:Frame", "UP:SmallSpots/Common#9", "CREW:Tickets/Speed#4",
				"UP:WelcomeSign/Partners#8", "VIL:Station2", "UP:Rental/Gear#13",
				"UP:WelcomeSign/Transport#12", "UP:WelcomeSign/Ads#13", "UP:WelcomeSign/Partners#9",
				"VIL:Rink1", "UP:Rental/Gear#14", "UP:SmallSpots/Common#10",
				"VIL:Lodge2", "V1:School1", "UP:WelcomeSign/Transport#13",
				"UP:WelcomeSign/Partners#10", "UP:WelcomeSign/Ads#14", "UP:Rental/Gear#15",
				"VIL:Shop2", "VIL:XmasTree", "UP:SmallSpots/Common#11",
				"UP:WelcomeSign/Partners#11", "UP:Rental/Gear#16", "UP:WelcomeSign/Transport#14",
				"VIL:Resto1", "UP:WelcomeSign/Ads#15", "UP:WelcomeSign/Partners#12",
				"UP:Rental/Gear#17", "UP:SmallSpots/Common#12", "V1:School2",
				"VIL:Station3", "VIL:Lodge3",
			},
			Gains = {
				["VIL:Gate"] = 0.07447, ["VIL:Station1"] = 0.07447, ["VIL:Shop1"] = 0.07447,
				["VIL:Lodge1"] = 0.07447, ["VIL:Cafe"] = 0.07447, ["VIL:Rescue"] = 0.07447,
				["VIL:Fountain"] = 0.07447, ["UP:Rental/Gear#12"] = 0.07447, ["GC:Found"] = 0.07447,
				["GC:Frame"] = 0.07447, ["UP:SmallSpots/Common#9"] = 0.07447, ["CREW:Tickets/Speed#4"] = 0.07447,
				["UP:WelcomeSign/Partners#8"] = 0.07447, ["VIL:Station2"] = 0.07447, ["UP:Rental/Gear#13"] = 0.07447,
				["UP:WelcomeSign/Transport#12"] = 0.07447, ["UP:WelcomeSign/Ads#13"] = 0.07447, ["UP:WelcomeSign/Partners#9"] = 0.07447,
				["VIL:Rink1"] = 0.07447, ["UP:Rental/Gear#14"] = 0.07447, ["UP:SmallSpots/Common#10"] = 0.07447,
				["VIL:Lodge2"] = 0.07447, ["V1:School1"] = 0.07447, ["UP:WelcomeSign/Transport#13"] = 0.07447,
				["UP:WelcomeSign/Partners#10"] = 0.07447, ["UP:WelcomeSign/Ads#14"] = 0.07447, ["UP:Rental/Gear#15"] = 0.07447,
				["VIL:Shop2"] = 0.07447, ["VIL:XmasTree"] = 0.07447, ["UP:SmallSpots/Common#11"] = 0.07447,
				["UP:WelcomeSign/Partners#11"] = 0.07447, ["UP:Rental/Gear#16"] = 0.07447, ["UP:WelcomeSign/Transport#14"] = 0.07447,
				["VIL:Resto1"] = 0.07447, ["UP:WelcomeSign/Ads#15"] = 0.07447, ["UP:WelcomeSign/Partners#12"] = 0.07447,
				["UP:Rental/Gear#17"] = 0.07447, ["UP:SmallSpots/Common#12"] = 0.07447, ["V1:School2"] = 0.07447,
				["VIL:Station3"] = 0.07447, ["VIL:Lodge3"] = 0.07447,
			},
		},
		{
			Tier = 4,
			Jump = 1.67,
			Gain = 0.06062,
			RealGain = 0.06,
			Purchases = 99,
			OpenerPrice = 421_000_000,
			Opener = "GC:Ground",
			Prices = {
				84_700_000, 90_200_000, 96_100_000, 102_000_000, 109_000_000, 116_000_000,
				124_000_000, 132_000_000, 141_000_000, 150_000_000, 160_000_000, 170_000_000,
				181_000_000, 193_000_000, 206_000_000, 219_000_000, 234_000_000, 249_000_000,
				265_000_000, 283_000_000, 301_000_000, 321_000_000, 342_000_000, 364_000_000,
				388_000_000, 414_000_000, 441_000_000, 470_000_000, 500_000_000, 533_000_000,
				568_000_000, 605_000_000, 645_000_000, 687_000_000, 732_000_000, 780_000_000,
				831_000_000, 886_000_000, 944_000_000, 1_010_000_000, 1_070_000_000, 1_140_000_000,
				1_220_000_000, 1_300_000_000, 1_380_000_000, 1_470_000_000, 1_570_000_000, 1_670_000_000,
				1_780_000_000, 1_900_000_000, 2_020_000_000, 2_150_000_000, 2_290_000_000, 2_440_000_000,
				2_600_000_000, 2_770_000_000, 2_960_000_000, 3_150_000_000, 3_360_000_000, 3_580_000_000,
				3_810_000_000, 4_060_000_000, 4_330_000_000, 4_610_000_000, 4_910_000_000, 5_230_000_000,
				5_580_000_000, 5_940_000_000, 6_330_000_000, 6_750_000_000, 7_190_000_000, 7_660_000_000,
				8_160_000_000, 9_260_000_000, 9_870_000_000, 10_500_000_000, 11_200_000_000, 11_900_000_000,
				12_700_000_000, 13_600_000_000, 14_400_000_000, 15_400_000_000, 16_400_000_000, 17_500_000_000,
				18_600_000_000, 19_800_000_000, 21_100_000_000, 22_500_000_000, 24_000_000_000, 25_600_000_000,
				27_200_000_000, 29_000_000_000, 30_900_000_000, 33_000_000_000, 35_100_000_000, 37_400_000_000,
				39_900_000_000, 42_500_000_000, 45_300_000_000,
			},
			Keys = {
				"GC:Terrace", "GC:Floors", "UP:WelcomeSign/Partners#13",
				"UP:WelcomeSign/Transport#15", "UP:Rental/Gear#18", "VIL:Inn1",
				"UP:WelcomeSign/Ads#16", "VIL:Bandstand", "UP:SmallSpots/Common#13",
				"UP:WelcomeSign/Partners#14", "VIL:Resto2", "UP:Rental/Gear#19",
				"V1:School3", "V1:Treehouse1", "V1:Treehouse2",
				"VIL:Shop3", "UP:WelcomeSign/Transport#16", "VIL:Inn2",
				"UP:WelcomeSign/Partners#15", "UP:WelcomeSign/Ads#17", "VIL:Rink2",
				"UP:SmallSpots/Common#14", "UP:Rental/Gear#20", "VIL:StreetLights",
				"UP:WelcomeSign/Partners#16", "UP:WelcomeSign/Transport#17", "VIL:Igloo1",
				"UP:Rental/Gear#21", "VIL:Igloo2", "VIL:Inn3",
				"UP:SmallSpots/Common#15", "UP:WelcomeSign/Ads#18", "UP:WelcomeSign/Partners#17",
				"UP:Rental/Gear#22", "UP:WelcomeSign/Transport#18", "UP:WelcomeSign/Partners#18",
				"UP:SmallSpots/Common#16", "UP:Rental/Gear#23", "UP:WelcomeSign/Ads#19",
				"UP:WelcomeSign/Partners#19", "UP:WelcomeSign/Transport#19", "LOT:1",
				"UP:Rental/Gear#24", "UP:WelcomeSign/Partners#20", "UP:WelcomeSign/Ads#20",
				"UP:WelcomeSign/Transport#20", "LOT:2", "LOT:3",
				"LOT:4", "LOT:5", "LOT:6",
				"UP:Counter/QueueComfort#1", "CREW:Tickets/Kindness#1", "UP:TBar/HeatedStation#1",
				"CREW:Bar/Hire", "CREW:Bar/Kindness#1", "V1:AltBar1",
				"V1:AltBar2", "UP:Cafe/Terrace#1", "UP:Counter/QueueComfort#2",
				"CREW:Bar/Kindness#2", "CREW:Rental/Hire", "CREW:Rental/Kindness#1",
				"CREW:Tickets/Kindness#2", "UP:TBar/HeatedStation#2", "UP:Cafe/Terrace#2",
				"CREW:Bar/Speed#1", "CREW:Rental/Kindness#2", "UP:Counter/QueueComfort#3",
				"CREW:Bar/Kindness#3", "CREW:Rental/Speed#1", "CREW:Tickets/Kindness#3",
				"UP:TBar/HeatedStation#3", "UP:Cafe/Terrace#3", "CREW:Bar/Speed#2",
				"CREW:Bar/Extra#1", "CREW:Rental/Kindness#3", "UP:Chair/Seats#1",
				"CREW:Rental/Extra#1", "CREW:Rental/Speed#2", "UP:TBar/Cable#3",
				"UP:TBar/Poles#4", "CREW:Bar/Kindness#4", "CREW:Tickets/Kindness#4",
				"CREW:Bar/Speed#3", "UP:Cafe/Terrace#4", "UP:TBar/Motor#5",
				"UP:Counter/QueueComfort#4", "UP:TBar/HeatedStation#4", "UP:Counter/Level#1",
				"LVL:TBar#2", "UP:Chair/Seats#2", "CREW:Rental/Kindness#4",
				"CREW:Rental/Speed#3", "CREW:Bar/Speed#4", "UP:Cafe/Terrace#5",
				"UP:TBar/Cable#4", "CREW:Bar/Extra#2", "UP:TBar/Poles#5",
			},
			Gains = {
				["GC:Terrace"] = 0.06062, ["GC:Floors"] = 0.06062, ["UP:WelcomeSign/Partners#13"] = 0.06062,
				["UP:WelcomeSign/Transport#15"] = 0.06062, ["UP:Rental/Gear#18"] = 0.06062, ["VIL:Inn1"] = 0.06062,
				["UP:WelcomeSign/Ads#16"] = 0.06062, ["VIL:Bandstand"] = 0.06062, ["UP:SmallSpots/Common#13"] = 0.06062,
				["UP:WelcomeSign/Partners#14"] = 0.06062, ["VIL:Resto2"] = 0.06062, ["UP:Rental/Gear#19"] = 0.06062,
				["V1:School3"] = 0.06062, ["V1:Treehouse1"] = 0.06062, ["V1:Treehouse2"] = 0.06062,
				["VIL:Shop3"] = 0.06062, ["UP:WelcomeSign/Transport#16"] = 0.06062, ["VIL:Inn2"] = 0.06062,
				["UP:WelcomeSign/Partners#15"] = 0.06062, ["UP:WelcomeSign/Ads#17"] = 0.06062, ["VIL:Rink2"] = 0.06062,
				["UP:SmallSpots/Common#14"] = 0.06062, ["UP:Rental/Gear#20"] = 0.06062, ["VIL:StreetLights"] = 0.06062,
				["UP:WelcomeSign/Partners#16"] = 0.06062, ["UP:WelcomeSign/Transport#17"] = 0.06062, ["VIL:Igloo1"] = 0.06062,
				["UP:Rental/Gear#21"] = 0.06062, ["VIL:Igloo2"] = 0.06062, ["VIL:Inn3"] = 0.06062,
				["UP:SmallSpots/Common#15"] = 0.06062, ["UP:WelcomeSign/Ads#18"] = 0.06062, ["UP:WelcomeSign/Partners#17"] = 0.06062,
				["UP:Rental/Gear#22"] = 0.06062, ["UP:WelcomeSign/Transport#18"] = 0.06062, ["UP:WelcomeSign/Partners#18"] = 0.06062,
				["UP:SmallSpots/Common#16"] = 0.06062, ["UP:Rental/Gear#23"] = 0.06062, ["UP:WelcomeSign/Ads#19"] = 0.06062,
				["UP:WelcomeSign/Partners#19"] = 0.06062, ["UP:WelcomeSign/Transport#19"] = 0.06062, ["LOT:1"] = 0.06062,
				["UP:Rental/Gear#24"] = 0.06062, ["UP:WelcomeSign/Partners#20"] = 0.06062, ["UP:WelcomeSign/Ads#20"] = 0.06062,
				["UP:WelcomeSign/Transport#20"] = 0.06062, ["LOT:2"] = 0.06062, ["LOT:3"] = 0.06062,
				["LOT:4"] = 0.06062, ["LOT:5"] = 0.06062, ["LOT:6"] = 0.06062,
				["UP:Counter/QueueComfort#1"] = 0.06062, ["CREW:Tickets/Kindness#1"] = 0.06062, ["UP:TBar/HeatedStation#1"] = 0.06062,
				["CREW:Bar/Hire"] = 0.06062, ["CREW:Bar/Kindness#1"] = 0.06062, ["V1:AltBar1"] = 0.06062,
				["V1:AltBar2"] = 0.06062, ["UP:Cafe/Terrace#1"] = 0.06062, ["UP:Counter/QueueComfort#2"] = 0.06062,
				["CREW:Bar/Kindness#2"] = 0.06062, ["CREW:Rental/Hire"] = 0.06062, ["CREW:Rental/Kindness#1"] = 0.06062,
				["CREW:Tickets/Kindness#2"] = 0.06062, ["UP:TBar/HeatedStation#2"] = 0.06062, ["UP:Cafe/Terrace#2"] = 0.06062,
				["CREW:Bar/Speed#1"] = 0.06062, ["CREW:Rental/Kindness#2"] = 0.06062, ["UP:Counter/QueueComfort#3"] = 0.06062,
				["CREW:Bar/Kindness#3"] = 0.06062, ["CREW:Rental/Speed#1"] = 0.06062, ["CREW:Tickets/Kindness#3"] = 0.06062,
				["UP:TBar/HeatedStation#3"] = 0.06062, ["UP:Cafe/Terrace#3"] = 0.06062, ["CREW:Bar/Speed#2"] = 0.06062,
				["CREW:Bar/Extra#1"] = 0.06062, ["CREW:Rental/Kindness#3"] = 0.06062, ["UP:Chair/Seats#1"] = 0.06062,
				["CREW:Rental/Extra#1"] = 0.06062, ["CREW:Rental/Speed#2"] = 0.06062, ["UP:TBar/Cable#3"] = 0.06062,
				["UP:TBar/Poles#4"] = 0.06062, ["CREW:Bar/Kindness#4"] = 0.06062, ["CREW:Tickets/Kindness#4"] = 0.06062,
				["CREW:Bar/Speed#3"] = 0.06062, ["UP:Cafe/Terrace#4"] = 0.06062, ["UP:TBar/Motor#5"] = 0.06062,
				["UP:Counter/QueueComfort#4"] = 0.06062, ["UP:TBar/HeatedStation#4"] = 0.06062, ["UP:Counter/Level#1"] = 0.06062,
				["LVL:TBar#2"] = 0.06062, ["UP:Chair/Seats#2"] = 0.06062, ["CREW:Rental/Kindness#4"] = 0.06062,
				["CREW:Rental/Speed#3"] = 0.06062, ["CREW:Bar/Speed#4"] = 0.06062, ["UP:Cafe/Terrace#5"] = 0.06062,
				["UP:TBar/Cable#4"] = 0.06062, ["CREW:Bar/Extra#2"] = 0.06062, ["UP:TBar/Poles#5"] = 0.06062,
			},
		},
		{
			Tier = 5,
			Jump = 1.5,
			Gain = 0.13725,
			RealGain = 0.1111,
			Purchases = 8,
			OpenerPrice = 239_000_000_000,
			Opener = "GC:Roof",
			Prices = {
				97_400_000_000, 112_000_000_000, 172_000_000_000, 229_000_000_000, 264_000_000_000, 304_000_000_000,
				350_000_000_000, 466_000_000_000,
			},
			Keys = {
				"GC:Spa", "GC:Chimneys", "CREW:Tickets/Extra#2",
				"UP:Chair/Seats#3", "CREW:Bar/Kindness#5", "CREW:Tickets/Kindness#5",
				"UP:TBar/Motor#6", "UP:Counter/QueueComfort#5",
			},
			Gains = {
				["GC:Spa"] = 0.13725, ["GC:Chimneys"] = 0.13725, ["CREW:Tickets/Extra#2"] = 0.13725,
				["UP:Chair/Seats#3"] = 0.13725, ["CREW:Bar/Kindness#5"] = 0.13725, ["CREW:Tickets/Kindness#5"] = 0.13725,
				["UP:TBar/Motor#6"] = 0.13725, ["UP:Counter/QueueComfort#5"] = 0.13725,
			},
		},
		{
			Tier = 6,
			Jump = 1.5,
			Gain = 0.08588,
			RealGain = 0.1111,
			Purchases = 12,
			OpenerPrice = 1_270_000_000_000,
			Opener = "GC:Lounge",
			Prices = {
				517_000_000_000, 596_000_000_000, 688_000_000_000, 793_000_000_000, 914_000_000_000, 1_050_000_000_000,
				1_210_000_000_000, 1_400_000_000_000, 1_610_000_000_000, 1_860_000_000_000, 2_150_000_000_000, 2_470_000_000_000,
			},
			Keys = {
				"V1:Hotel1", "V1:Hotel2", "V1:Hotel3",
				"GC:Glass", "UP:TBar/HeatedStation#5", "CREW:Rental/Extra#2",
				"CREW:Tickets/Extra#3", "CREW:Rental/Speed#4", "CREW:Rental/Kindness#5",
				"UP:Chair/Seats#4", "UP:Cafe/Terrace#6", "CREW:Bar/Speed#5",
			},
			Gains = {
				["V1:Hotel1"] = 0.08588, ["V1:Hotel2"] = 0.08588, ["V1:Hotel3"] = 0.08588,
				["GC:Glass"] = 0.08588, ["UP:TBar/HeatedStation#5"] = 0.08588, ["CREW:Rental/Extra#2"] = 0.08588,
				["CREW:Tickets/Extra#3"] = 0.08588, ["CREW:Rental/Speed#4"] = 0.08588, ["CREW:Rental/Kindness#5"] = 0.08588,
				["UP:Chair/Seats#4"] = 0.08588, ["UP:Cafe/Terrace#6"] = 0.08588, ["CREW:Bar/Speed#5"] = 0.08588,
			},
		},
		{
			Tier = 7,
			Jump = 1.5,
			Gain = 0.1111,
			RealGain = 0.1111,
			Purchases = 10,
			OpenerPrice = 6_730_000_000_000,
			Opener = "GC:Suite",
			Prices = {
				2_750_000_000_000, 3_190_000_000_000, 3_710_000_000_000, 4_310_000_000_000, 5_010_000_000_000, 5_830_000_000_000,
				6_770_000_000_000, 7_870_000_000_000, 9_150_000_000_000, 10_600_000_000_000,
			},
			Keys = {
				"AC:Refuge#1", "AC:Refuge#2", "AC:Refuge#3",
				"AC:Refuge#4", "AC:Refuge#5", "AC:Refuge#6",
				"AC:Refuge#7", "AC:Lake#1", "AC:Lake#2",
				"AC:Lake#3",
			},
			Gains = {
				["AC:Refuge#1"] = 0.1111, ["AC:Refuge#2"] = 0.1111, ["AC:Refuge#3"] = 0.1111,
				["AC:Refuge#4"] = 0.1111, ["AC:Refuge#5"] = 0.1111, ["AC:Refuge#6"] = 0.1111,
				["AC:Refuge#7"] = 0.1111, ["AC:Lake#1"] = 0.1111, ["AC:Lake#2"] = 0.1111,
				["AC:Lake#3"] = 0.1111,
			},
		},
	},
}

-- Contrôles de forme au chargement (un échec casse le require).
local previousPrice = 0
local seenKeys: { [string]: boolean } = {}
for _, tier in EconomyMult.Tiers do
	assert(#tier.Prices == tier.Purchases and #tier.Keys == tier.Purchases, "[Config.EconomyMult] nombre de prix ou de clés")
	assert(tier.Jump > 1 and tier.Gain > 0, "[Config.EconomyMult] saut ou gain")
	assert(tier.OpenerPrice >= previousPrice, "[Config.EconomyMult] ouvreur décroissant")
	previousPrice = tier.OpenerPrice
	assert(not seenKeys[tier.Opener], "[Config.EconomyMult] clé en double (ouvreur)")
	seenKeys[tier.Opener] = true
	local last = 0
	for index, price in tier.Prices do
		assert(price >= last and price <= EconomyMult.MaxPrice and math.floor(price) == price, "[Config.EconomyMult] prix")
		last = price
		local key = tier.Keys[index]
		assert(not seenKeys[key], "[Config.EconomyMult] clé en double")
		seenKeys[key] = true
		assert(tier.Gains[key] ~= nil and tier.Gains[key] >= 0, "[Config.EconomyMult] gain de la clé")
	end
end

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

return deepFreeze(EconomyMult)
