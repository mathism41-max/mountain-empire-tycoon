--!strict
-- EconomyVillage (Config) : village de montagne construit plaque par plaque (DEC-043, DEC-048, DEC-060, DEC-062, DEC-063 ; docs/design/VILLAGE.md v1.1 §3.1, §5, §8) : les 25 plaques (ordre, bâtiment, étape, prix, effet), déblocage, offres, portée, XP, patience du poste de secours. Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
--
-- Unités : CENTIMES entiers, secondes, studs, points de pourcentage. Source unique des valeurs : table PLATES de
-- tools/validation/economy_village_sim.py (28 contrôles) : la relancer après TOUT changement de prix, d'effet ou
-- d'ordre. Contrôles de forme au chargement (ci-dessous, VILLAGE.md §8) : 25 plaques au plus (25 bits de `vg`), prix
-- entiers > 0, multiples de 50 € et strictement croissants, étapes dans l'ordre (1, 2, 3 d'un même bâtiment, au plus
-- 3), 5 bâtiments à 2 emplacements, décors payés en XP de pastille.
-- L'ORDRE de `Plates` est l'index SAUVEGARDÉ (bit n − 1 de `vg` = plaque n, Utilities/VillageRules) : ne jamais
-- réordonner, ne jamais retirer une plaque (on peut seulement en ajouter à la fin, dans la limite des 25 bits).
-- Positions et emprises : Config/ValleyTemplate.Village ; modèles, blocs de secours, train : Config/Village.

-- Commerce d'une étape (§5.2) : part en points (0..100) × prix d'un achat ; la dernière étape possédée d'un bâtiment
-- REMPLACE la part et le prix des précédentes (restaurant, patinoire).
export type VillageShop = { sharePoints: number, priceCents: number }

-- XP d'une plaque (§3.2 point 8) : "Build" = nouvel objet (15 % du niveau en cours) ; "Step" = décor de la place et de
-- la rue (5 %, comme une pastille). Le bit de la plaque est le record : payée une seule fois.
export type VillageXp = "Build" | "Step"

export type VillagePlateSpec = {
	id: string, -- identifiant stable (textes, modèles) ; la plaque au sol est « Village_<n>_<A|B> »
	building: string, -- bâtiment (Config/ValleyTemplate.Village.Buildings) ; ses étapes partagent l'emplacement
	step: number, -- étape 1..steps (DEC-060)
	steps: number,
	price: number, -- CENTIMES
	xp: VillageXp,
	arrivalsPct: number?, -- clients en plus, % du flux de la station (§5.1)
	shop: VillageShop?, -- commerce (§5.2)
	beauty: number?, -- beauté du village (§5.3 ; non branché au lot 1)
	satisfaction: number?, -- satisfaction par client (§5.3 ; non branché au lot 1)
	patienceSeconds: number?, -- poste de secours : patience au guichet (§5.4)
}

-- Lotissement (DEC-068, docs/design/VILLAGE_V2_ETOILES.md §3) : 6 maisons chacun, une seule plaque (place fixe),
-- achat après le village complet, un à la fois, dans l'ordre. Effet : clients seulement (facteur du taux d'arrivée).
export type VillageLotSpec = {
	id: string, -- "Lot1".."Lot6" (plaque « Village_<id> », sauvegarde `vl` : bit n - 1)
	name: string, -- nom commun (DEC-050) ; l'interface (ui-ux) peut le remplacer par Strings.Village.Lots.<id>
	price: number, -- CENTIMES
	arrivalsPct: number, -- clients en plus, % du flux de la station (peut être fractionnaire : 0,5)
}

export type EconomyVillageConfig = {
	Plates: { VillagePlateSpec },
	Lots: { VillageLotSpec }, -- DEC-068 : 6 lotissements, ordre = bits du champ `vl` (jamais réordonner)
	LotHouses: number, -- maisons par lotissement
	LotHouseStaggerSeconds: number, -- écart entre deux maisons qui sortent de la neige à l'achat
	-- Bâtiments à 2 emplacements, dans l'ordre des bits de site B de `vg` (bits 25 à 29) et de VillageMove(building).
	TwoSiteBuildings: { string },
	UnlockClients: number, -- clients accueillis (stats.skiersWelcomed) qui ouvrent le village
	UnlockPollSeconds: number, -- contrôle du déblocage par le serveur (au plus 1 fois par seconde)
	OpenOffers: number, -- achats ouverts à la fois
	MaxPlates: number, -- plaques visibles au plus (une 1re étape à 2 emplacements en montre 2)
	PlateReachStuds: number, -- personnage -> plaque (3D, mesuré par le serveur)
	XpPct: number, -- part du niveau en cours d'une plaque "Build" (= EconomyProgression.Xp.Pct.Build, Village.spec)
	XpPctDecor: number, -- part d'une plaque "Step" (= EconomyProgression.Xp.Pct.Step)
	HousesPerPlates: number, -- maisons endormies réveillées = min(Houses, plaques ÷ HousesPerPlates)
	Houses: number,
	ShopShareMax: number, -- part maximale d'un commerce (points), arbre compris (§5.2)
	RescuePatienceSeconds: number, -- poste de secours : +10 s de patience au guichet…
	RescuePatienceCap: number, -- …sans jamais faire dépasser 80 s au total à cause du poste (§5.4, DEC-063)
	ShopKindPrefix: string, -- genre d'un commerce dans la simulation : préfixe + bâtiment (jamais un petit endroit)
}

local function plate(
	id: string,
	building: string,
	step: number,
	steps: number,
	price: number,
	xp: VillageXp,
	effect: { [string]: any }
): VillagePlateSpec
	return {
		id = id,
		building = building,
		step = step,
		steps = steps,
		price = price,
		xp = xp,
		arrivalsPct = effect.arrivalsPct,
		shop = effect.shop,
		beauty = effect.beauty,
		satisfaction = effect.satisfaction,
		patienceSeconds = effect.patienceSeconds,
	}
end

local function shop(sharePoints: number, priceCents: number): VillageShop
	return table.freeze({ sharePoints = sharePoints, priceCents = priceCents })
end

-- Poste de secours (DEC-063, §5.4) : UNE seule valeur, lue par la plaque 6 et par RescuePatienceSeconds (M8).
local RESCUE_PATIENCE_SECONDS = 10

-- VILLAGE.md §3.1 (= PLATES de economy_village_sim.py, 2026-12-08, v1.1). Total 59 450 €.
local PLATES: { VillagePlateSpec } = {
	plate("Gate", "Gate", 1, 1, 15_000, "Build", { arrivalsPct = 2 }), -- 1 Porte du village
	plate("Station1", "Station", 1, 3, 40_000, "Build", { arrivalsPct = 5 }), -- 2 Gare : quai et abri (A ou B)
	plate("Shop1", "Shop1", 1, 1, 50_000, "Build", { shop = shop(25, 200) }), -- 3 Boutique (souvenirs)
	plate("Lodge1", "Lodge1", 1, 1, 65_000, "Build", { arrivalsPct = 3 }), -- 4 Chalet d'hôtes 1
	plate("Cafe", "Cafe", 1, 1, 75_000, "Build", { shop = shop(25, 200) }), -- 5 Café du village
	plate("Rescue", "Rescue", 1, 1, 85_000, "Build", { patienceSeconds = RESCUE_PATIENCE_SECONDS }), -- 6 Poste de secours (DEC-063)
	plate("Fountain", "Fountain", 1, 1, 95_000, "Step", { beauty = 5 }), -- 7 Fontaine gelée
	plate("Station2", "Station", 2, 3, 110_000, "Build", { arrivalsPct = 3 }), -- 8 Gare : bâtiment voyageurs
	plate("Rink1", "Rink", 1, 2, 135_000, "Build", { shop = shop(10, 250), satisfaction = 1 }), -- 9 Patinoire (A ou B)
	plate("Lodge2", "Lodge2", 1, 1, 145_000, "Build", { arrivalsPct = 2 }), -- 10 Chalet d'hôtes 2
	plate("Shop2", "Shop2", 1, 1, 170_000, "Build", { shop = shop(20, 250) }), -- 11 Boutique (sport)
	plate("XmasTree", "Tree", 1, 1, 180_000, "Step", { beauty = 5 }), -- 12 Grand sapin illuminé
	plate("Resto1", "Resto", 1, 2, 210_000, "Build", { shop = shop(10, 400) }), -- 13 Restaurant (A ou B)
	plate("Station3", "Station", 3, 3, 255_000, "Build", { arrivalsPct = 4 }), -- 14 Gare : horloge, 3e voiture
	plate("Lodge3", "Lodge3", 1, 1, 270_000, "Build", { arrivalsPct = 2 }), -- 15 Chalet d'hôtes 3
	plate("Inn1", "Inn", 1, 3, 290_000, "Build", { arrivalsPct = 2 }), -- 16 Auberge : rez (A ou B)
	plate("Bandstand", "Bandstand", 1, 1, 305_000, "Step", { beauty = 5, satisfaction = 1 }), -- 17 Kiosque
	plate("Resto2", "Resto", 2, 2, 330_000, "Build", { shop = shop(20, 450) }), -- 18 Restaurant : terrasse
	plate("Shop3", "Shop3", 1, 1, 350_000, "Build", { shop = shop(20, 250) }), -- 19 Boutique (fromages)
	plate("Inn2", "Inn", 2, 3, 390_000, "Build", { arrivalsPct = 3 }), -- 20 Auberge : étage et balcons
	plate("Rink2", "Rink", 2, 2, 410_000, "Build", { shop = shop(20, 300), satisfaction = 1 }), -- 21 Chalet des patins
	plate("StreetLights", "Lights", 1, 1, 460_000, "Step", { beauty = 5 }), -- 22 Éclairage de la Grand-Rue
	plate("Igloo1", "Igloo", 1, 2, 485_000, "Build", { arrivalsPct = 3 }), -- 23 Igloos (A ou B)
	plate("Igloo2", "Igloo", 2, 2, 500_000, "Build", { beauty = 5, satisfaction = 1 }), -- 24 Bar de glace
	plate("Inn3", "Inn", 3, 3, 525_000, "Build", { arrivalsPct = 4 }), -- 25 Auberge : toit (« Le village renaît »)
}

-- DEC-068 (VILLAGE_V2_ETOILES §3.2 = LOT_PRICES de economy_village_v2_sim.py) : prix = part de 30 % des recettes de
-- l'écart visé (12 à 32 min), arrondie à 500 €. Total 120 500 €, +6 % de clients. Relancer le script après tout changement.
local function lot(id: string, name: string, price: number, arrivalsPct: number): VillageLotSpec
	return { id = id, name = name, price = price, arrivalsPct = arrivalsPct }
end

local LOTS: { VillageLotSpec } = {
	lot("Lot1", "Les Mélèzes", 850_000, 0.5), -- 8 500 €
	lot("Lot2", "Les Chamois", 1_200_000, 0.5), -- 12 000 €
	lot("Lot3", "Les Gentianes", 1_650_000, 1), -- 16 500 €
	lot("Lot4", "Le Torrent", 2_150_000, 1), -- 21 500 €
	lot("Lot5", "Le Plateau", 2_750_000, 1.5), -- 27 500 €
	lot("Lot6", "La Combe", 3_450_000, 1.5), -- 34 500 €
}

local EconomyVillage: EconomyVillageConfig = {
	Plates = PLATES,
	Lots = LOTS,
	LotHouses = 6,
	LotHouseStaggerSeconds = 0.35,
	TwoSiteBuildings = { "Station", "Rink", "Resto", "Inn", "Igloo" },
	UnlockClients = 1_000,
	UnlockPollSeconds = 1,
	OpenOffers = 3,
	MaxPlates = 4,
	PlateReachStuds = 12,
	XpPct = 0.15,
	XpPctDecor = 0.05,
	HousesPerPlates = 2,
	Houses = 12,
	ShopShareMax = 100,
	RescuePatienceSeconds = RESCUE_PATIENCE_SECONDS,
	RescuePatienceCap = 80,
	ShopKindPrefix = "Village",
}

-- ===== Contrôles de forme au chargement (VILLAGE.md §8) =====
local MAX_PLATES = 25 -- bits 0 à 24 de `vg`
assert(#PLATES >= 1 and #PLATES <= MAX_PLATES, "[Config.EconomyVillage] 1 à 25 plaques (25 bits de vg)")
local seen: { [string]: boolean } = {}
local lastStep: { [string]: number } = {}
local stepsOf: { [string]: number } = {}
local previousPrice = 0
for index, spec in PLATES do
	assert(string.match(spec.id, "^%a%w*$") ~= nil and #spec.id <= 16, `[Config.EconomyVillage] id #{index}`)
	assert(not seen[spec.id], `[Config.EconomyVillage] id en double : {spec.id}`)
	seen[spec.id] = true
	assert(string.match(spec.building, "^%a%w*$") ~= nil, `[Config.EconomyVillage] bâtiment de {spec.id}`)
	assert(
		spec.price > 0 and spec.price == math.floor(spec.price) and spec.price % 5_000 == 0,
		`[Config.EconomyVillage] prix entier > 0, multiple de 50 € : {spec.id}`
	)
	assert(spec.price > previousPrice, `[Config.EconomyVillage] prix croissants dans l'ordre : {spec.id}`)
	previousPrice = spec.price
	assert(spec.steps >= 1 and spec.steps <= 3, `[Config.EconomyVillage] 1 à 3 étapes (DEC-060) : {spec.id}`)
	assert(
		spec.step == (lastStep[spec.building] or 0) + 1,
		`[Config.EconomyVillage] étapes dans l'ordre : {spec.id} (étape {spec.step})`
	)
	assert(
		stepsOf[spec.building] == nil or stepsOf[spec.building] == spec.steps,
		`[Config.EconomyVillage] même nombre d'étapes pour {spec.building}`
	)
	lastStep[spec.building] = spec.step
	stepsOf[spec.building] = spec.steps
	local s = spec.shop
	if s then
		assert(
			s.sharePoints > 0 and s.sharePoints <= EconomyVillage.ShopShareMax,
			`[Config.EconomyVillage] part 1..100 : {spec.id}`
		)
		assert(
			s.priceCents > 0 and s.priceCents == math.floor(s.priceCents),
			`[Config.EconomyVillage] prix de vente entier : {spec.id}`
		)
	end
	table.freeze(spec)
end
for building, step in lastStep do
	assert(step == stepsOf[building], `[Config.EconomyVillage] {building} : toutes ses étapes sont listées`)
end
assert(#EconomyVillage.TwoSiteBuildings == 5, "[Config.EconomyVillage] 5 bâtiments à 2 emplacements (bits 25 à 29)")
for _, building in EconomyVillage.TwoSiteBuildings do
	assert(lastStep[building] ~= nil, `[Config.EconomyVillage] bâtiment à 2 emplacements inconnu : {building}`)
end
assert(
	EconomyVillage.OpenOffers >= 1 and EconomyVillage.MaxPlates >= 2,
	"[Config.EconomyVillage] au moins 1 offre, 2 plaques (une 1re étape à 2 emplacements)"
)
assert(
	EconomyVillage.UnlockClients >= 1 and EconomyVillage.UnlockPollSeconds >= 1,
	"[Config.EconomyVillage] déblocage"
)
assert(
	EconomyVillage.RescuePatienceSeconds > 0 and EconomyVillage.RescuePatienceCap > 0,
	"[Config.EconomyVillage] poste de secours : secondes et plafond > 0"
)
assert(EconomyVillage.HousesPerPlates >= 1 and EconomyVillage.Houses >= 0, "[Config.EconomyVillage] maisons")

-- DEC-068 : lotissements (6 bits du champ `vl`), prix entiers multiples de 50 €, croissants et au-dessus de la dernière
-- plaque du village (achats de fin de partie), effet de clients seul.
assert(#LOTS >= 1 and #LOTS <= 6, "[Config.EconomyVillage] 1 à 6 lotissements (6 bits de vl)")
assert(EconomyVillage.LotHouses >= 1 and EconomyVillage.LotHouseStaggerSeconds >= 0, "[Config.EconomyVillage] maisons")
local previousLotPrice = previousPrice
for index, spec in LOTS do
	assert(spec.id == `Lot{index}`, `[Config.EconomyVillage] identifiant de lotissement #{index}`)
	assert(
		spec.price == math.floor(spec.price) and spec.price % 5_000 == 0 and spec.price > previousLotPrice,
		`[Config.EconomyVillage] prix de {spec.id} : entier, multiple de 50 €, croissant`
	)
	previousLotPrice = spec.price
	assert(spec.arrivalsPct >= 0 and spec.arrivalsPct <= 5, `[Config.EconomyVillage] clients de {spec.id} : 0 à 5 %`)
	assert(#spec.name > 0 and #spec.name <= 32, `[Config.EconomyVillage] nom de {spec.id}`)
	table.freeze(spec)
end

table.freeze(PLATES)
table.freeze(LOTS)
table.freeze(EconomyVillage.TwoSiteBuildings)
return table.freeze(EconomyVillage)
