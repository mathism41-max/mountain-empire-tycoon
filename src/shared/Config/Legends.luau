--!strict
-- Legends (Config) : casting des 15 visiteurs légendaires (V01 à V15), conditions d'arrivée, demandes et réglages de visite (lot G1). Propriétaire : lead-luau-developer (forme) ; quantités et mécanique : game-economy-designer.
--
-- Sources : docs/narrative/CLIENTS_VIP_V2.md §2 et §3 (identifiants, raretés, « Vient si », demandes, quantités des
-- fiches : 4 chocolats, palier ★★, 4 éclairages, neige 90 et 95, 2 et 5 min) ; mécanique et {n} manquants :
-- docs/design/ECONOMIE_BOUTIQUE_V2.md §6 (visite 5 min toutes les 25 ± 5 min de station ouverte dès le 1 000e client ;
-- V03 6, V04 35, V05 20, V06 2, V08 12 ; V03 « à mesurer en Play »). Primes et coffres : Config/EconomyShop.Vip.
-- L'ORDRE de List est SAUVEGARDÉ (bits de l'album) : ajouter à la fin seulement. CONTRAT : aucun service ne lit ce
-- module tant que Config/Features.Legends est éteint.

local Legend = require(script.Parent.Parent.Types.Legend)

export type LegendsConfig = {
	Provisional: boolean,
	NotBeforeOpenSeconds: number, -- jamais dans les 25 premières minutes de station ouverte (CLIENTS_VIP_V2 §2)
	MinSkiers: number, -- premier visiteur au N-ième client (stats.skiersWelcomed)
	VisitSeconds: number, -- durée d'une visite
	IntervalSeconds: number, -- attente moyenne entre deux visiteurs (secondes de station ouverte)
	IntervalJitterSeconds: number, -- écart tiré au hasard autour de la moyenne (±)
	AskSeconds: { [Legend.LegendAsk]: number }, -- durée « de suite » des demandes qui en ont une
	List: { Legend.LegendSpec },
}

local function v(
	id: string,
	rarity: Legend.LegendRarity,
	arrival: Legend.LegendArrival,
	ask: Legend.LegendAsk,
	askCount: number,
	arrivesAt: "Any" | "Evening" | "Dawn"
): Legend.LegendSpec
	return table.freeze({
		id = id,
		rarity = rarity,
		arrival = arrival,
		ask = ask,
		askCount = askCount,
		arrivesAt = arrivesAt,
	})
end

local Legends: LegendsConfig = {
	Provisional = false, -- ECONOMIE_BOUTIQUE_V2 §6 recopié le 2026-12-09
	NotBeforeOpenSeconds = 1_500,
	MinSkiers = 1_000,
	VisitSeconds = 300,
	IntervalSeconds = 1_500,
	IntervalJitterSeconds = 300,
	AskSeconds = { LiftQueue = 120, CalmCounter = 300 }, -- CLIENTS_VIP_V2 V03 (2 min) et V12 (5 min)
	List = {
		v("V01", "Remarkable", "VillageOpen", "Chocolates", 4, "Any"), -- Papi Gaston
		v("V02", "Remarkable", "VillageBeauty1", "Beauty", 2, "Any"), -- Nina Lafeuille (palier ★★)
		v("V03", "Remarkable", "VillageOpen", "LiftQueue", 6, "Any"), -- Odile Ferrand (à mesurer en Play)
		v("V04", "Remarkable", "VillageOpen", "Rentals", 35, "Any"), -- Marius Calès
		v("V05", "Remarkable", "VillageFood", "VillageSales", 20, "Any"), -- Bastien Roux
		v("V06", "Remarkable", "VillageOpen", "Decor", 2, "Any"), -- Rosalie Pelote (gardées 2 min)
		v("V07", "Rare", "GuideNoted", "NightLights", 4, "Evening"), -- Capucine Lenvol
		v("V08", "Rare", "School", "SchoolPupils", 12, "Any"), -- Madame Lamarre
		v("V09", "Rare", "PlazaDecor", "PlazaVisit", 1, "Any"), -- chorale des Sapins-Blancs
		v("V10", "Rare", "GuideNoted", "SmoothSnow", 90, "Any"), -- Rémi Godille
		v("V11", "Epic", "Hotel", "TopSnow", 95, "Any"), -- Aurore Delaroche
		v("V12", "Epic", "HotelAid", "CalmCounter", 1, "Any"), -- Docteure Saugeais
		v("V13", "Epic", "Hotel", "PartyOn", 1, "Evening"), -- le Grand Gustave
		v("V14", "Legendary", "Hotel2Stars5", "HotelVisit", 1, "Any"), -- famille de Hautebise
		v("V15", "Legendary", "SummitChalet", "BelvedereVisit", 1, "Dawn"), -- Mira Altaïr
	},
}

table.freeze(Legends.AskSeconds)
table.freeze(Legends.List)

return table.freeze(Legends)
