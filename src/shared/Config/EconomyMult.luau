--!strict
-- EconomyMult (Config) : achats qui multiplient la recette (DEC-172, option 1 : début ultra rapide, contenu fini vers 3 h 30).
-- Propriétaire : game-economy-designer (valeurs). GÉNÉRÉ par `py -3 -I -X utf8 tools/validation/economy_multiplicative_sim.py --write`
-- (ne pas modifier à la main : le contrôle Config <-> simulation R5 exige que ce fichier soit exactement la sortie du simulateur).
-- LU PAR PERSONNE pour l'instant (lot 1 du plan de branchement : Utilities/MultRules, derrière Features.MultiplicativeBuys).
--
-- Modèle : la recette client = base du jeu (arrivées x dépense, plafond de 80 skieurs : environ x12 entre le carnet et le plateau)
-- x produit des bonus. Un palier s'ouvre par son OUVREUR (saut Jump sur toute la recette), puis chaque ACHAT du palier multiplie la
-- recette par 1 + Gain (le BONUS seul ; le gain réel visible par le joueur, base comprise, est RealGain : DEC-171). Prix en unités
-- stockées du jeu (euros entiers, DEC-126), arrondis à 3 chiffres significatifs, dans l'ordre d'achat du palier (croissants).
-- Le palier 0 (avant le carnet) n'est PAS ici : il garde EconomyNewStart. EconomyNewStart.SpendFactor RESTE à 2, en permanence :
-- la recette de départ (480 €/s au carnet) le contient déjà ; ne pas le retirer au carnet.
-- Nuit d'hôtel et hôte VIP du sommet : le bonus (produit des Jump et des 1 + Gain possédés) entre dans ItemsFactor ; l'attribut
-- IncomePerMinute (référence du VIP et du hors ligne, plafond Limits.MaxOfflineRefCents) reste AVANT le bonus.
-- Hypothèse de calage (à vérifier en Play) : Base.Growth x12, atteint après Base.SaturationPurchases achats d'après le carnet.

local EconomyMult = {
	Version = 1,
	Base = { Growth = 12, SaturationPurchases = 85 },
	MaxPrice = 25_000_000_000_000, -- plafond de contrôle (2,5e13 < LegacyMaxCents 1e14 / 2) ; MaxStepsPerLine = 64 (RefonteSave)
	Items = { NightAndVipUseBonus = true, IncomePerMinuteExcludesBonus = true },
	Tiers = {
		{
			Tier = 1,
			Jump = 2.08,
			Gain = 0.06831,
			RealGain = 0.1,
			Purchases = 21,
			OpenerPrice = 43_200,
			Prices = {
				13_200, 15_000, 17_100, 19_500, 22_300, 25_400,
				29_000, 33_100, 37_800, 43_100, 49_200, 56_100,
				64_100, 73_100, 83_400, 95_200, 109_000, 124_000,
				141_000, 161_000, 184_000,
			},
		},
		{
			Tier = 2,
			Jump = 1.48,
			Gain = 0.06831,
			RealGain = 0.1,
			Purchases = 24,
			OpenerPrice = 665_000,
			Prices = {
				171_000, 191_000, 214_000, 239_000, 268_000, 300_000,
				335_000, 375_000, 420_000, 469_000, 525_000, 588_000,
				658_000, 736_000, 823_000, 921_000, 1_030_000, 1_150_000,
				1_290_000, 1_440_000, 1_620_000, 1_810_000, 2_020_000, 2_260_000,
			},
		},
		{
			Tier = 3,
			Jump = 2.0,
			Gain = 0.04888,
			RealGain = 0.08,
			Purchases = 40,
			OpenerPrice = 9_690_000,
			Prices = {
				2_850_000, 3_130_000, 3_440_000, 3_780_000, 4_160_000, 4_570_000,
				5_030_000, 5_530_000, 6_080_000, 6_680_000, 7_350_000, 8_080_000,
				8_880_000, 9_760_000, 10_700_000, 11_800_000, 13_000_000, 14_300_000,
				15_700_000, 17_200_000, 18_900_000, 20_800_000, 22_900_000, 25_200_000,
				27_700_000, 30_400_000, 33_400_000, 36_800_000, 40_400_000, 44_400_000,
				48_800_000, 53_700_000, 59_000_000, 64_900_000, 71_400_000, 78_400_000,
				86_200_000, 94_800_000, 104_000_000, 115_000_000,
			},
		},
		{
			Tier = 4,
			Jump = 1.67,
			Gain = 0.06,
			RealGain = 0.06,
			Purchases = 100,
			OpenerPrice = 421_000_000,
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
				8_160_000_000, 8_690_000_000, 9_260_000_000, 9_870_000_000, 10_500_000_000, 11_200_000_000,
				11_900_000_000, 12_700_000_000, 13_600_000_000, 14_400_000_000, 15_400_000_000, 16_400_000_000,
				17_500_000_000, 18_600_000_000, 19_800_000_000, 21_100_000_000, 22_500_000_000, 24_000_000_000,
				25_600_000_000, 27_200_000_000, 29_000_000_000, 30_900_000_000, 33_000_000_000, 35_100_000_000,
				37_400_000_000, 39_900_000_000, 42_500_000_000, 45_300_000_000,
			},
		},
		{
			Tier = 5,
			Jump = 1.6,
			Gain = 0.035,
			RealGain = 0.035,
			Purchases = 14,
			OpenerPrice = 398_000_000_000,
			Prices = {
				402_000_000_000, 432_000_000_000, 463_000_000_000, 497_000_000_000, 534_000_000_000, 573_000_000_000,
				615_000_000_000, 660_000_000_000, 708_000_000_000, 759_000_000_000, 815_000_000_000, 875_000_000_000,
				939_000_000_000, 1_010_000_000_000,
			},
		},
		{
			Tier = 6,
			Jump = 1.6,
			Gain = 0.03,
			RealGain = 0.03,
			Purchases = 14,
			OpenerPrice = 1_030_000_000_000,
			Prices = {
				1_040_000_000_000, 1_110_000_000_000, 1_190_000_000_000, 1_270_000_000_000, 1_360_000_000_000, 1_450_000_000_000,
				1_550_000_000_000, 1_650_000_000_000, 1_760_000_000_000, 1_880_000_000_000, 2_010_000_000_000, 2_150_000_000_000,
				2_290_000_000_000, 2_450_000_000_000,
			},
		},
		{
			Tier = 7,
			Jump = 1.6,
			Gain = 0.025,
			RealGain = 0.025,
			Purchases = 14,
			OpenerPrice = 2_490_000_000_000,
			Prices = {
				2_420_000_000_000, 2_570_000_000_000, 2_730_000_000_000, 2_900_000_000_000, 3_080_000_000_000, 3_280_000_000_000,
				3_480_000_000_000, 3_700_000_000_000, 3_930_000_000_000, 4_180_000_000_000, 4_440_000_000_000, 4_720_000_000_000,
				5_020_000_000_000, 5_330_000_000_000,
			},
		},
		{
			Tier = 8,
			Jump = 1.7,
			Gain = 0.02,
			RealGain = 0.02,
			Purchases = 14,
			OpenerPrice = 5_640_000_000_000,
			Prices = {
				5_390_000_000_000, 5_730_000_000_000, 6_080_000_000_000, 6_460_000_000_000, 6_870_000_000_000, 7_300_000_000_000,
				7_750_000_000_000, 8_240_000_000_000, 8_750_000_000_000, 9_300_000_000_000, 9_880_000_000_000, 10_500_000_000_000,
				11_200_000_000_000, 11_900_000_000_000,
			},
		},
		{
			Tier = 9,
			Jump = 1.7,
			Gain = 0.015,
			RealGain = 0.015,
			Purchases = 14,
			OpenerPrice = 12_600_000_000_000,
			Prices = {
				12_100_000_000_000, 12_800_000_000_000, 13_500_000_000_000, 14_300_000_000_000, 15_100_000_000_000, 16_000_000_000_000,
				16_900_000_000_000, 17_900_000_000_000, 18_900_000_000_000, 20_000_000_000_000, 21_100_000_000_000, 22_300_000_000_000,
				23_600_000_000_000, 24_900_000_000_000,
			},
		},
	},
}

-- Contrôles de forme au chargement (un échec casse le require).
local previousPrice = 0
for _, tier in EconomyMult.Tiers do
	assert(#tier.Prices == tier.Purchases, "[Config.EconomyMult] nombre de prix")
	assert(tier.Jump > 1 and tier.Gain > 0, "[Config.EconomyMult] saut ou gain")
	assert(tier.OpenerPrice >= previousPrice, "[Config.EconomyMult] ouvreur décroissant")
	previousPrice = tier.OpenerPrice
	local last = 0
	for _, price in tier.Prices do
		assert(price >= last and price <= EconomyMult.MaxPrice and math.floor(price) == price, "[Config.EconomyMult] prix")
		last = price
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
