--!strict
-- EconomyMult (Config) : achats qui multiplient la recette (DEC-172 option 1, DEC-173 variante D cas (a) : plafonds actuels, contenu fini vers 1 h 25 ;
-- paliers 1 à 4 de DEC-171, puis 3 paliers de 12, 12 et 10 achats, un achat toutes les 30 s, remboursement visé 4,5 min ; renaissance et grande montagne plus tard).
-- DEC-181 / DEC-183 (2026-12-15, Mathis) : GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_flux_sim.py --write` (le contrôle R5
-- d'economy_multiplicative_sim compare à cette sortie). €/s = BASE (clients servis/min x dépense, plafonnée par le guichet) x MULTIPLICATEUR.
-- DEC-183 : le bonus garanti d'un achat (Gains[clé]) MONTE d'un achat à l'autre (+4,5 % au 1er, +8,8 % au dernier, jamais en baisse) ;
-- les paliers 4 à 7 n'ont plus d'ouvreur : ils s'ouvrent quand OpenShare de leurs achats hors chalet (clés GC: et AC: exclues) du palier
-- d'avant sont faits, et leur saut Jump est offert à l'ouverture. Les 4 étages du grand chalet (Chalet) multiplient la recette par
-- Multiplier chacun, vendus à partir de SaleTier ; ils ne bloquent plus rien.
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
			Jump = 2.018,
			Gain = 0.04649,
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
				["UP:WelcomeSign/Ads#5"] = 0.045, ["UP:WelcomeSign/Transport#5"] = 0.04513, ["CREW:Tickets/Speed#1"] = 0.04525,
				["UP:WelcomeSign/Partners#3"] = 0.04538, ["BUILD:MulledWineStand"] = 0.04551, ["UP:WelcomeSign/Partners#4"] = 0.04564,
				["UP:WelcomeSign/Partners#5"] = 0.04577, ["UP:TBar/Motor#4"] = 0.0459, ["BUILD:SkiLockers"] = 0.04603,
				["BUILD:PhotoSpot"] = 0.04616, ["UP:Rental/Gear#1"] = 0.04629, ["UP:SmallSpots/Common#1"] = 0.04642,
				["BUILD:KidsSledRun"] = 0.04655, ["CREW:Tickets/Speed#2"] = 0.04668, ["UP:Rental/Gear#2"] = 0.04681,
				["UP:SmallSpots/Common#2"] = 0.04694, ["UP:Rental/Gear#3"] = 0.04708, ["UP:SmallSpots/Common#3"] = 0.04721,
				["UP:WelcomeSign/Ads#6"] = 0.04734, ["LVL:Chair#1"] = 0.04748, ["UP:Chair/Sections#1"] = 0.04761,
				["UP:Rental/Gear#4"] = 0.04775, ["UP:SmallSpots/Common#4"] = 0.04788, ["UP:WelcomeSign/Ads#7"] = 0.04802,
			},
		},
		{
			Tier = 2,
			Jump = 1.747,
			Gain = 0.098,
			RealGain = 0.1,
			Purchases = 13,
			OpenerPrice = 665_000,
			Opener = "UP:Chair/Sections#2",
			Prices = {
				342_000, 382_000, 428_000, 478_000, 536_000, 600_000,
				670_000, 708_000, 750_000, 840_000, 938_000, 1_050_000,
				1_180_000,
			},
			Keys = {
				"UP:WelcomeSign/Transport#6", "UP:Rental/Gear#5", "UP:WelcomeSign/Ads#8",
				"UP:SmallSpots/Common#5", "UP:WelcomeSign/Transport#7", "UP:Rental/Gear#6",
				"UP:WelcomeSign/Ads#9", "CREW:Tickets/Speed#3", "UP:SmallSpots/Common#6",
				"UP:Rental/Gear#7", "UP:WelcomeSign/Transport#8", "UP:Rental/Gear#8",
				"UP:WelcomeSign/Ads#10",
			},
			Gains = {
				["UP:WelcomeSign/Transport#6"] = 0.09632, ["UP:Rental/Gear#5"] = 0.0966, ["UP:WelcomeSign/Ads#8"] = 0.09687,
				["UP:SmallSpots/Common#5"] = 0.09715, ["UP:WelcomeSign/Transport#7"] = 0.09744, ["UP:Rental/Gear#6"] = 0.09771,
				["UP:WelcomeSign/Ads#9"] = 0.09799, ["CREW:Tickets/Speed#3"] = 0.09828, ["UP:SmallSpots/Common#6"] = 0.09857,
				["UP:Rental/Gear#7"] = 0.09885, ["UP:WelcomeSign/Transport#8"] = 0.09914, ["UP:Rental/Gear#8"] = 0.09943,
				["UP:WelcomeSign/Ads#10"] = 0.09971,
			},
		},
		{
			Tier = 3,
			Jump = 2.106,
			Gain = 0.0547,
			RealGain = 0.08,
			Purchases = 53,
			OpenerPrice = 4_000_000,
			Opener = "UP:Chair/Sections#3",
			Prices = {
				1_880_000, 1_970_000, 2_070_000, 2_180_000, 2_290_000, 2_410_000,
				2_540_000, 2_670_000, 2_810_000, 2_850_000, 2_850_000, 2_850_000,
				2_850_000, 3_130_000, 3_440_000, 3_780_000, 4_160_000, 4_490_000,
				4_730_000, 5_000_000, 6_080_000, 6_680_000, 7_350_000, 7_710_000,
				8_080_000, 8_880_000, 9_760_000, 10_700_000, 11_800_000, 13_000_000,
				14_300_000, 15_700_000, 17_200_000, 18_500_000, 19_600_000, 20_700_000,
				21_900_000, 23_200_000, 24_600_000, 26_000_000, 27_500_000, 29_200_000,
				30_900_000, 32_700_000, 34_700_000, 36_700_000, 38_900_000, 41_200_000,
				43_700_000, 46_300_000, 49_100_000, 52_100_000, 55_300_000,
			},
			Keys = {
				"UP:WelcomeSign/Transport#9", "UP:SmallSpots/Common#7", "UP:Rental/Gear#9",
				"UP:WelcomeSign/Ads#11", "UP:Rental/Gear#10", "UP:WelcomeSign/Transport#10",
				"UP:SmallSpots/Common#8", "UP:WelcomeSign/Partners#6", "UP:Rental/Gear#11",
				"UP:WelcomeSign/Ads#12", "UP:WelcomeSign/Transport#11", "UP:WelcomeSign/Partners#7",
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
				["UP:WelcomeSign/Transport#9"] = 0.05167, ["UP:SmallSpots/Common#7"] = 0.05167, ["UP:Rental/Gear#9"] = 0.05167,
				["UP:WelcomeSign/Ads#11"] = 0.05167, ["UP:Rental/Gear#10"] = 0.05167, ["UP:WelcomeSign/Transport#10"] = 0.05167,
				["UP:SmallSpots/Common#8"] = 0.05167, ["UP:WelcomeSign/Partners#6"] = 0.05167, ["UP:Rental/Gear#11"] = 0.05167,
				["UP:WelcomeSign/Ads#12"] = 0.05167, ["UP:WelcomeSign/Transport#11"] = 0.05167, ["UP:WelcomeSign/Partners#7"] = 0.05167,
				["VIL:Gate"] = 0.05167, ["VIL:Station1"] = 0.05181, ["VIL:Shop1"] = 0.05196,
				["VIL:Lodge1"] = 0.05211, ["VIL:Cafe"] = 0.05225, ["VIL:Rescue"] = 0.0524,
				["VIL:Fountain"] = 0.05255, ["UP:Rental/Gear#12"] = 0.0527, ["GC:Found"] = 0.05285,
				["GC:Frame"] = 0.053, ["UP:SmallSpots/Common#9"] = 0.05315, ["CREW:Tickets/Speed#4"] = 0.0533,
				["UP:WelcomeSign/Partners#8"] = 0.05345, ["VIL:Station2"] = 0.0536, ["UP:Rental/Gear#13"] = 0.05375,
				["UP:WelcomeSign/Transport#12"] = 0.0539, ["UP:WelcomeSign/Ads#13"] = 0.05405, ["UP:WelcomeSign/Partners#9"] = 0.0542,
				["VIL:Rink1"] = 0.05436, ["UP:Rental/Gear#14"] = 0.05451, ["UP:SmallSpots/Common#10"] = 0.05467,
				["VIL:Lodge2"] = 0.05482, ["V1:School1"] = 0.05497, ["UP:WelcomeSign/Transport#13"] = 0.05513,
				["UP:WelcomeSign/Partners#10"] = 0.05529, ["UP:WelcomeSign/Ads#14"] = 0.05544, ["UP:Rental/Gear#15"] = 0.0556,
				["VIL:Shop2"] = 0.05575, ["VIL:XmasTree"] = 0.05591, ["UP:SmallSpots/Common#11"] = 0.05607,
				["UP:WelcomeSign/Partners#11"] = 0.05623, ["UP:Rental/Gear#16"] = 0.05639, ["UP:WelcomeSign/Transport#14"] = 0.05655,
				["VIL:Resto1"] = 0.05671, ["UP:WelcomeSign/Ads#15"] = 0.05687, ["UP:WelcomeSign/Partners#12"] = 0.05703,
				["UP:Rental/Gear#17"] = 0.05719, ["UP:SmallSpots/Common#12"] = 0.05735, ["V1:School2"] = 0.05751,
				["VIL:Station3"] = 0.05767, ["VIL:Lodge3"] = 0.05784,
			},
		},
		{
			Tier = 4,
			Jump = 1.078,
			Gain = 0.06729,
			RealGain = 0.06,
			Purchases = 90,
			OpenerPrice = 0,
			OpenShare = 0.8,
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
			},
			Gains = {
				["GC:Terrace"] = 0.058, ["GC:Floors"] = 0.05819, ["UP:WelcomeSign/Partners#13"] = 0.05838,
				["UP:WelcomeSign/Transport#15"] = 0.05857, ["UP:Rental/Gear#18"] = 0.05876, ["VIL:Inn1"] = 0.05895,
				["UP:WelcomeSign/Ads#16"] = 0.05914, ["VIL:Bandstand"] = 0.05934, ["UP:SmallSpots/Common#13"] = 0.05953,
				["UP:WelcomeSign/Partners#14"] = 0.05973, ["VIL:Resto2"] = 0.05992, ["UP:Rental/Gear#19"] = 0.06012,
				["V1:School3"] = 0.06031, ["V1:Treehouse1"] = 0.06051, ["V1:Treehouse2"] = 0.06071,
				["VIL:Shop3"] = 0.0609, ["UP:WelcomeSign/Transport#16"] = 0.0611, ["VIL:Inn2"] = 0.0613,
				["UP:WelcomeSign/Partners#15"] = 0.0615, ["UP:WelcomeSign/Ads#17"] = 0.0617, ["VIL:Rink2"] = 0.0619,
				["UP:SmallSpots/Common#14"] = 0.06211, ["UP:Rental/Gear#20"] = 0.06231, ["VIL:StreetLights"] = 0.06251,
				["UP:WelcomeSign/Partners#16"] = 0.06272, ["UP:WelcomeSign/Transport#17"] = 0.06292, ["VIL:Igloo1"] = 0.06313,
				["UP:Rental/Gear#21"] = 0.06333, ["VIL:Igloo2"] = 0.06354, ["VIL:Inn3"] = 0.06375,
				["UP:SmallSpots/Common#15"] = 0.06395, ["UP:WelcomeSign/Ads#18"] = 0.06416, ["UP:WelcomeSign/Partners#17"] = 0.06437,
				["UP:Rental/Gear#22"] = 0.06458, ["UP:WelcomeSign/Transport#18"] = 0.06479, ["UP:WelcomeSign/Partners#18"] = 0.065,
				["UP:SmallSpots/Common#16"] = 0.06522, ["UP:Rental/Gear#23"] = 0.06543, ["UP:WelcomeSign/Ads#19"] = 0.06564,
				["UP:WelcomeSign/Partners#19"] = 0.06586, ["UP:WelcomeSign/Transport#19"] = 0.06607, ["LOT:1"] = 0.06629,
				["UP:Rental/Gear#24"] = 0.0665, ["UP:WelcomeSign/Partners#20"] = 0.06672, ["UP:WelcomeSign/Ads#20"] = 0.06694,
				["UP:WelcomeSign/Transport#20"] = 0.06716, ["LOT:2"] = 0.06737, ["LOT:3"] = 0.06759,
				["LOT:4"] = 0.06781, ["LOT:5"] = 0.06804, ["LOT:6"] = 0.06826,
				["UP:Counter/QueueComfort#1"] = 0.06848, ["CREW:Tickets/Kindness#1"] = 0.0687, ["UP:TBar/HeatedStation#1"] = 0.06893,
				["CREW:Bar/Hire"] = 0.06915, ["CREW:Bar/Kindness#1"] = 0.06938, ["V1:AltBar1"] = 0.0696,
				["V1:AltBar2"] = 0.06983, ["UP:Cafe/Terrace#1"] = 0.07006, ["UP:Counter/QueueComfort#2"] = 0.07029,
				["CREW:Bar/Kindness#2"] = 0.07052, ["CREW:Rental/Hire"] = 0.07075, ["CREW:Rental/Kindness#1"] = 0.07098,
				["CREW:Tickets/Kindness#2"] = 0.07121, ["UP:TBar/HeatedStation#2"] = 0.07144, ["UP:Cafe/Terrace#2"] = 0.07168,
				["CREW:Bar/Speed#1"] = 0.07191, ["CREW:Rental/Kindness#2"] = 0.07214, ["UP:Counter/QueueComfort#3"] = 0.07238,
				["CREW:Bar/Kindness#3"] = 0.07262, ["CREW:Rental/Speed#1"] = 0.07285, ["CREW:Tickets/Kindness#3"] = 0.07309,
				["UP:TBar/HeatedStation#3"] = 0.07333, ["UP:Cafe/Terrace#3"] = 0.07357, ["CREW:Bar/Speed#2"] = 0.07381,
				["CREW:Bar/Extra#1"] = 0.07405, ["CREW:Rental/Kindness#3"] = 0.07429, ["UP:Chair/Seats#1"] = 0.07453,
				["CREW:Rental/Extra#1"] = 0.07478, ["CREW:Rental/Speed#2"] = 0.07502, ["UP:TBar/Cable#3"] = 0.07526,
				["UP:TBar/Poles#4"] = 0.07551, ["CREW:Bar/Kindness#4"] = 0.07576, ["CREW:Tickets/Kindness#4"] = 0.076,
				["CREW:Bar/Speed#3"] = 0.07625, ["UP:Cafe/Terrace#4"] = 0.0765, ["UP:TBar/Motor#5"] = 0.07675,
				["UP:Counter/QueueComfort#4"] = 0.077, ["UP:TBar/HeatedStation#4"] = 0.07725, ["UP:Counter/Level#1"] = 0.0775,
			},
		},
		{
			Tier = 5,
			Jump = 1.08,
			Gain = 0.07943,
			RealGain = 0.1111,
			Purchases = 14,
			OpenerPrice = 0,
			OpenShare = 0.8,
			Prices = {
				27_200_000_000, 29_000_000_000, 30_900_000_000, 33_000_000_000, 35_100_000_000, 37_400_000_000,
				39_900_000_000, 42_500_000_000, 45_300_000_000, 97_400_000_000, 112_000_000_000, 172_000_000_000,
				229_000_000_000, 264_000_000_000,
			},
			Keys = {
				"LVL:TBar#2", "UP:Chair/Seats#2", "CREW:Rental/Kindness#4",
				"CREW:Rental/Speed#3", "CREW:Bar/Speed#4", "UP:Cafe/Terrace#5",
				"UP:TBar/Cable#4", "CREW:Bar/Extra#2", "UP:TBar/Poles#5",
				"GC:Spa", "GC:Chimneys", "CREW:Tickets/Extra#2",
				"UP:Chair/Seats#3", "CREW:Bar/Kindness#5",
			},
			Gains = {
				["LVL:TBar#2"] = 0.07776, ["UP:Chair/Seats#2"] = 0.07801, ["CREW:Rental/Kindness#4"] = 0.07826,
				["CREW:Rental/Speed#3"] = 0.07852, ["CREW:Bar/Speed#4"] = 0.07878, ["UP:Cafe/Terrace#5"] = 0.07903,
				["UP:TBar/Cable#4"] = 0.07929, ["CREW:Bar/Extra#2"] = 0.07955, ["UP:TBar/Poles#5"] = 0.07981,
				["GC:Spa"] = 0.08007, ["GC:Chimneys"] = 0.08033, ["CREW:Tickets/Extra#2"] = 0.08059,
				["UP:Chair/Seats#3"] = 0.08085, ["CREW:Bar/Kindness#5"] = 0.08112,
			},
		},
		{
			Tier = 6,
			Jump = 1.08,
			Gain = 0.08327,
			RealGain = 0.1111,
			Purchases = 15,
			OpenerPrice = 0,
			OpenShare = 0.8,
			Prices = {
				304_000_000_000, 350_000_000_000, 466_000_000_000, 517_000_000_000, 596_000_000_000, 688_000_000_000,
				793_000_000_000, 914_000_000_000, 1_050_000_000_000, 1_210_000_000_000, 1_400_000_000_000, 1_610_000_000_000,
				1_860_000_000_000, 2_150_000_000_000, 2_470_000_000_000,
			},
			Keys = {
				"CREW:Tickets/Kindness#5", "UP:TBar/Motor#6", "UP:Counter/QueueComfort#5",
				"V1:Hotel1", "V1:Hotel2", "V1:Hotel3",
				"GC:Glass", "UP:TBar/HeatedStation#5", "CREW:Rental/Extra#2",
				"CREW:Tickets/Extra#3", "CREW:Rental/Speed#4", "CREW:Rental/Kindness#5",
				"UP:Chair/Seats#4", "UP:Cafe/Terrace#6", "CREW:Bar/Speed#5",
			},
			Gains = {
				["CREW:Tickets/Kindness#5"] = 0.08138, ["UP:TBar/Motor#6"] = 0.08165, ["UP:Counter/QueueComfort#5"] = 0.08192,
				["V1:Hotel1"] = 0.08218, ["V1:Hotel2"] = 0.08245, ["V1:Hotel3"] = 0.08272,
				["GC:Glass"] = 0.08299, ["UP:TBar/HeatedStation#5"] = 0.08326, ["CREW:Rental/Extra#2"] = 0.08353,
				["CREW:Tickets/Extra#3"] = 0.0838, ["CREW:Rental/Speed#4"] = 0.08408, ["CREW:Rental/Kindness#5"] = 0.08435,
				["UP:Chair/Seats#4"] = 0.08463, ["UP:Cafe/Terrace#6"] = 0.0849, ["CREW:Bar/Speed#5"] = 0.08518,
			},
		},
		{
			Tier = 7,
			Jump = 1.248,
			Gain = 0.08672,
			RealGain = 0.1111,
			Purchases = 10,
			OpenerPrice = 0,
			OpenShare = 0.8,
			Prices = {
				2_750_000_000_000, 3_190_000_000_000, 3_530_000_000_000, 3_850_000_000_000, 4_190_000_000_000, 4_570_000_000_000,
				6_770_000_000_000, 7_870_000_000_000, 8_890_000_000_000, 9_700_000_000_000,
			},
			Keys = {
				"AC:Refuge#1", "AC:Refuge#2", "AC:Refuge#3",
				"AC:Refuge#4", "AC:Refuge#5", "AC:Refuge#6",
				"AC:Refuge#7", "AC:Lake#1", "AC:Lake#2",
				"AC:Lake#3",
			},
			Gains = {
				["AC:Refuge#1"] = 0.08546, ["AC:Refuge#2"] = 0.08574, ["AC:Refuge#3"] = 0.08602,
				["AC:Refuge#4"] = 0.0863, ["AC:Refuge#5"] = 0.08658, ["AC:Refuge#6"] = 0.08686,
				["AC:Refuge#7"] = 0.08714, ["AC:Lake#1"] = 0.08743, ["AC:Lake#2"] = 0.08771,
				["AC:Lake#3"] = 0.088,
			},
		},
	},
	Chalet = { -- DEC-183 : étages du grand chalet (achats « de rêve », hors du chemin obligatoire)
		{ Key = "GC:Ground", Price = 74_900_000, Multiplier = 1.5, SaleTier = 3 },
		{ Key = "GC:Roof", Price = 1_940_000_000, Multiplier = 1.5, SaleTier = 4 },
		{ Key = "GC:Lounge", Price = 1_350_000_000_000, Multiplier = 1.5, SaleTier = 5 },
		{ Key = "GC:Suite", Price = 24_900_000_000_000, Multiplier = 1.5, SaleTier = 7 },
	},
}

-- Contrôles de forme au chargement (un échec casse le require).
local seenKeys: { [string]: boolean } = {}
local previousGain = 0
for _, tier in EconomyMult.Tiers do
	assert(#tier.Prices == tier.Purchases and #tier.Keys == tier.Purchases, "[Config.EconomyMult] nombre de prix ou de clés")
	assert(tier.Jump >= 1 and tier.Gain > 0, "[Config.EconomyMult] saut ou gain")
	if tier.Tier == 3 then
		previousGain = 0 -- DEC-186 : seule baisse permise, du palier 2 (~+10 %) au palier 3 (+5 %)
	end
	assert((tier.Opener ~= nil) ~= (tier.OpenShare ~= nil), "[Config.EconomyMult] ouvreur OU part d'achats")
	if tier.Opener then
		assert(not seenKeys[tier.Opener], "[Config.EconomyMult] clé en double (ouvreur)")
		seenKeys[tier.Opener] = true
	else
		assert(tier.OpenShare > 0 and tier.OpenShare <= 1, "[Config.EconomyMult] part d'ouverture")
	end
	local last = 0
	for index, price in tier.Prices do
		assert(price >= last and price <= EconomyMult.MaxPrice and math.floor(price) == price, "[Config.EconomyMult] prix")
		last = price
		local key = tier.Keys[index]
		assert(not seenKeys[key], "[Config.EconomyMult] clé en double")
		seenKeys[key] = true
		local gain = tier.Gains[key]
		assert(gain ~= nil and gain >= previousGain, "[Config.EconomyMult] gain de la clé (DEC-183 : jamais en baisse)")
		previousGain = gain
	end
end
for _, floor in EconomyMult.Chalet do
	assert(not seenKeys[floor.Key] and floor.Price > 0 and floor.Multiplier > 1, "[Config.EconomyMult] étage du chalet")
	seenKeys[floor.Key] = true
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
