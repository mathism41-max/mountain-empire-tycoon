--!strict
-- EconomyAfterChalet (Config) : prix et déblocages des chalets 2 et 3 de l'après-chalet (DEC-092) : morceaux, styles extérieurs et intérieurs, minutes d'absence en plus. Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
--
-- VALEURS PROVISOIRES (Provisional = true) : recopiées SANS CHANGEMENT de la liste v3 validée par le créateur (DEC-092,
-- docs/design/sources/apres-chalet-achats-v3.html, colonne « Prix », « aux prix d'aujourd'hui, avant la refonte de
-- l'économie », euros -> CENTIMES × 100). Le Lead n'a inventé aucun prix. La courbe B (Config/EconomyRenown, DEC-093)
-- a ses propres prix pour ces achats mais reste éteinte (Enabled = false) : elle n'est PAS branchée ici.
-- À faire par game-economy-designer : confirmer ou recaler ces valeurs (tools/validation/economy*.py), puis passer
-- Provisional à false.
--
-- Unités : CENTIMES entiers, secondes. Ordre des morceaux = ordre d'achat (Config/AfterChaletModels.pieces) = index
-- SAUVEGARDÉ (bits de `ac`, Utilities/AfterChaletRules) : ne jamais réordonner. Style 1 = gratuit (prix 0).

export type ChaletEconomy = {
	pieces: { number }, -- prix du morceau n (CENTIMES)
	exterior: { number }, -- prix des styles extérieurs 1..3 (1 = gratuit : 0)
	interior: { number }, -- prix des styles intérieurs 1..3 (1 = gratuit : 0)
	offlineExtraPiece: number, -- morceau qui ajoute OfflineExtraSeconds au plafond d'absence (0 : aucun)
}

export type EconomyAfterChaletConfig = {
	Provisional: boolean,
	Chalets: { [string]: ChaletEconomy },
	OfflineExtraSeconds: number, -- liste v3 : « hors ligne +15 min » par chalet ouvert
}

local EconomyAfterChalet: EconomyAfterChaletConfig = {
	Provisional = true,
	Chalets = {
		-- Liste v3 n° 17, 18, 20, 21, 23, 24, 27 (morceaux), 26 et 32 (extérieurs), 29 et 33 (intérieurs).
		Refuge = {
			pieces = { 5_000_000, 5_000_000, 6_000_000, 7_000_000, 7_000_000, 8_000_000, 10_000_000 },
			exterior = { 0, 9_000_000, 15_000_000 }, -- Rondins bruts, Cabane de trappeur, Grand lodge
			interior = { 0, 12_000_000, 15_000_000 }, -- Salle commune, Coin du poêle, Scandinave clair
			offlineExtraPiece = 4, -- salle commune : « hors ligne +15 min »
		},
		-- Liste v3 n° 35, 36, 38, 39, 41, 42 (morceaux), 43 et 48 (extérieurs), 45 et 49 (intérieurs).
		Lake = {
			pieces = { 15_000_000, 18_000_000, 18_000_000, 20_000_000, 22_000_000, 22_000_000 },
			exterior = { 0, 25_000_000, 35_000_000 }, -- Pêcheur, Maison de verre, Manoir du lac
			interior = { 0, 28_000_000, 35_000_000 }, -- Ponton, Salon panoramique, Grand salon des glaces
			offlineExtraPiece = 3, -- toit et grande verrière : « hors ligne +15 min »
		},
	},
	OfflineExtraSeconds = 15 * 60,
}

-- ===== Contrôles de forme (au chargement) =====
for id, chalet in EconomyAfterChalet.Chalets do
	assert(#chalet.pieces >= 1 and #chalet.pieces <= 7, `[Config.EconomyAfterChalet] 1 à 7 morceaux : {id}`)
	for index, price in chalet.pieces do
		assert(
			typeof(price) == "number" and price > 0 and price == math.floor(price),
			`[Config.EconomyAfterChalet] prix entier > 0 : {id} morceau {index}`
		)
	end
	for _, list in { chalet.exterior, chalet.interior } do
		assert(#list == 3, `[Config.EconomyAfterChalet] 3 styles : {id}`)
		assert(list[1] == 0, `[Config.EconomyAfterChalet] le 1er style est gratuit : {id}`)
		for k = 2, 3 do
			assert(list[k] > 0 and list[k] == math.floor(list[k]), `[Config.EconomyAfterChalet] prix de style : {id}`)
		end
		table.freeze(list)
	end
	assert(
		chalet.offlineExtraPiece >= 0 and chalet.offlineExtraPiece <= #chalet.pieces,
		`[Config.EconomyAfterChalet] offlineExtraPiece : {id}`
	)
	table.freeze(chalet.pieces)
	table.freeze(chalet)
end
assert(EconomyAfterChalet.OfflineExtraSeconds >= 0, "[Config.EconomyAfterChalet] OfflineExtraSeconds >= 0")
table.freeze(EconomyAfterChalet.Chalets)

return table.freeze(EconomyAfterChalet)
