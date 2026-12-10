--!strict
-- MoneyDisplay (Config) : unité d'AFFICHAGE de l'argent (DEC-126, docs/design/PRIX_REALISTES.md). Propriétaire : lead-luau-developer.
-- Le jeu stocke l'argent en ENTIERS (champs « ...Cents » de la Config, du solde, des sauvegardes, des achats). Ce réglage
-- dit seulement combien d'unités stockées font 1 € À L'ÉCRAN. Aucune valeur de Config, aucun calcul serveur, aucune
-- sauvegarde ni aucun achat Robux ne dépend de ce module : seuls l'affichage (Utilities/Format et ceux qui l'appellent)
-- et l'unité envoyée aux analytics le lisent.
--
--   UnitsPerEuro = 1   (DEC-126, 2026-12-10) : 7 000 stockés = « 7 000 € » ; plus jamais de centimes à l'écran.
--   UnitsPerEuro = 100 (avant DEC-126)       : 7 000 stockés = « 70,00 € ». RETOUR EN ARRIÈRE = remettre 100 ici.
--
-- Effet de DEC-126 : tous les prix et tous les gains AFFICHÉS sont multipliés par 100, sans changer le rythme (même
-- nombre stocké, mêmes minutes de recette par achat ; simulateur tools/validation/economy_price_scale_sim.py).
-- Les noms de champs « ...Cents » restent (renommage sans urgence) : lire « unités d'argent ».

export type MoneyDisplayConfig = {
	UnitsPerEuro: number, -- unités stockées par euro affiché : 1 ou une puissance de 10 (10, 100)
	Decimals: number, -- chiffres après la virgule quand UnitsPerEuro > 1 (déduit : 100 -> 2 ; 1 -> 0)
	-- Fêtes « 1er million » / « 1er milliard » (D12, DEC-126 : au montant AFFICHÉ) : seuils en unités STOCKÉES.
	FirstMillionUnits: number, -- 1 000 000 € affichés
	FirstBillionUnits: number, -- 1 000 000 000 € affichés
	-- Marqueur des événements d'argent des analytics (TelemetryService) : distingue les montants d'avant DEC-126
	-- (événements sans marqueur, valeur = unités / 100) de ceux d'après (valeur = euros affichés).
	AnalyticsUnit: string,
}

local UNITS_PER_EURO = 1

local function decimalsOf(units: number): number
	local decimals = 0
	local rest = units
	while rest > 1 do
		rest //= 10
		decimals += 1
	end
	return decimals
end

-- 1 ou une puissance de 10 entière (un autre réglage casserait l'écriture « euros,centimes »).
assert(
	UNITS_PER_EURO >= 1
		and UNITS_PER_EURO == math.floor(UNITS_PER_EURO)
		and 10 ^ decimalsOf(UNITS_PER_EURO) == UNITS_PER_EURO,
	"[Config.MoneyDisplay] UnitsPerEuro : 1 ou une puissance de 10"
)

local MoneyDisplay: MoneyDisplayConfig = table.freeze({
	UnitsPerEuro = UNITS_PER_EURO,
	Decimals = decimalsOf(UNITS_PER_EURO),
	FirstMillionUnits = 1_000_000 * UNITS_PER_EURO,
	FirstBillionUnits = 1_000_000_000 * UNITS_PER_EURO,
	AnalyticsUnit = if UNITS_PER_EURO == 1 then "euro-v2" else "cents-v1",
})

return MoneyDisplay
