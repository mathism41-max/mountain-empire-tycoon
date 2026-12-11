--!strict
-- EconomyVillage (Config) : village de montagne construit plaque par plaque (DEC-043, DEC-048, DEC-060, DEC-062, DEC-063 ; docs/design/VILLAGE.md v1.1 §3.1, §5, §8) : les 25 plaques (ordre, bâtiment, étape, prix, effet), déblocage, offres, portée, XP, patience du poste de secours ; lotissements (DEC-068) ; niveaux 2 et 3 des commerces (DEC-087, `Levels`). Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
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

-- DEC-087 (docs/design/VILLAGE_NIVEAUX.md §1-§2 ; valeurs : game-economy-designer, recopiées de la spec et de PLAQUES de
-- tools/validation/economy_village_levels_sim.py) : niveaux 2 et 3 d'un commerce du village. Une plaque par niveau ; le
-- niveau 3 du café et du restaurant en 2 étapes. Ordre de `Levels` = index SAUVEGARDÉ (bit n − 1 du champ `vn`, schéma
-- v15) : ne jamais réordonner ni retirer.
export type VillageLevelSpec = {
	id: string, -- identifiant stable ; la plaque au sol est « Village_N<n> » (n = rang dans Levels)
	building: string, -- commerce (ValleyTemplate.Village.Buildings) : "Cafe" | "Shop1" | "Shop2" | "Shop3" | "Resto"
	level: number, -- 2 ou 3
	step: number, -- étape 1..steps du niveau (DEC-060)
	steps: number, -- 1 ou 2
	price: number, -- CENTIMES
	unlockClients: number, -- stats.skiersWelcomed à atteindre (en plus du niveau d'avant du même commerce)
	-- Part × prix À LA FIN du niveau (remplace ceux du niveau d'avant). La 1re étape d'un niveau en 2 étapes donne la
	-- MOITIÉ du gain (VILLAGE_NIVEAUX §1 règle 2) : calculée par Utilities/VillageLevelRules, pas écrite ici.
	shop: VillageShop,
	beauty: number, -- beauté du lieu « Village » ajoutée par la plaque (+5)
}

export type EconomyVillageConfig = {
	Plates: { VillagePlateSpec },
	Levels: { VillageLevelSpec }, -- DEC-087 : 12 plaques de niveau, ordre = bits du champ `vn` (jamais réordonner)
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
-- 2026-12-09 (relecture QA M2, BEAUTE_QUI_RAPPORTE v0.2 §2.6, tools/validation/economy_beauty_sim.py) : +5 de
-- beauté aussi sur Station3, Resto2, Inn2, Rink2 et Inn3 : 10 plaques à +5, 50 au plus ; avec les 12 niveaux (+60),
-- le village atteint 100 (Carte postale possible). Aucun autre effet changé.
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
	plate("Station3", "Station", 3, 3, 255_000, "Build", { arrivalsPct = 4, beauty = 5 }), -- 14 Gare : horloge, 3e voiture
	plate("Lodge3", "Lodge3", 1, 1, 270_000, "Build", { arrivalsPct = 2 }), -- 15 Chalet d'hôtes 3
	plate("Inn1", "Inn", 1, 3, 290_000, "Build", { arrivalsPct = 2 }), -- 16 Auberge : rez (A ou B)
	plate("Bandstand", "Bandstand", 1, 1, 305_000, "Step", { beauty = 5, satisfaction = 1 }), -- 17 Kiosque
	plate("Resto2", "Resto", 2, 2, 330_000, "Build", { shop = shop(20, 450), beauty = 5 }), -- 18 Restaurant : terrasse
	plate("Shop3", "Shop3", 1, 1, 350_000, "Build", { shop = shop(20, 250) }), -- 19 Boutique (fromages)
	plate("Inn2", "Inn", 2, 3, 390_000, "Build", { arrivalsPct = 3, beauty = 5 }), -- 20 Auberge : étage et balcons
	plate("Rink2", "Rink", 2, 2, 410_000, "Build", { shop = shop(20, 300), satisfaction = 1, beauty = 5 }), -- 21 Chalet des patins
	plate("StreetLights", "Lights", 1, 1, 460_000, "Step", { beauty = 5 }), -- 22 Éclairage de la Grand-Rue
	plate("Igloo1", "Igloo", 1, 2, 485_000, "Build", { arrivalsPct = 3 }), -- 23 Igloos (A ou B)
	plate("Igloo2", "Igloo", 2, 2, 500_000, "Build", { beauty = 5, satisfaction = 1 }), -- 24 Bar de glace
	plate("Inn3", "Inn", 3, 3, 525_000, "Build", { arrivalsPct = 4, beauty = 5 }), -- 25 Auberge : toit (« Le village renaît »)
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

-- DEC-087 (VILLAGE_NIVEAUX §2 = PLAQUES de economy_village_levels_sim.py, 2026-12-09) : 12 plaques, 46 000 € depuis le 2026-12-11 (53 500 € avant), +5 de
-- beauté chacune. Relancer le script après tout changement de prix, d'ouverture ou d'effet.
local function level(
	id: string,
	building: string,
	levelNumber: number,
	step: number,
	steps: number,
	price: number,
	unlockClients: number,
	sharePoints: number,
	priceCents: number
): VillageLevelSpec
	return {
		id = id,
		building = building,
		level = levelNumber,
		step = step,
		steps = steps,
		price = price,
		unlockClients = unlockClients,
		shop = shop(sharePoints, priceCents),
		beauty = 5,
	}
end

local LEVELS: { VillageLevelSpec } = {
	level("CafeL2", "Cafe", 2, 1, 1, 150_000, 15_000, 30, 250), -- 1 Café : terrasse chauffée
	-- 2026-12-11 (CARTE_6_HEURES, accord du créateur) : boutiques niv. 2 au 20 000e client (45 000e avant), effet et
	-- prix réduits (inflation et rentabilité ; economy_village_levels_sim.py, tous les contrôles passent).
	level("Shop1L2", "Shop1", 2, 1, 1, 150_000, 20_000, 25, 275), -- 2 Souvenirs : vitrine et auvent
	level("Shop2L2", "Shop2", 2, 1, 1, 100_000, 20_000, 20, 300), -- 3 Sport : vitrine et auvent
	level("Shop3L2", "Shop3", 2, 1, 1, 100_000, 20_000, 20, 300), -- 4 Fromages : vitrine et auvent
	level("RestoL2", "Resto", 2, 1, 1, 600_000, 50_000, 25, 600), -- 5 Restaurant : salle à l'étage
	level("CafeL3a", "Cafe", 3, 1, 2, 350_000, 55_000, 40, 350), -- 6 Café : véranda vitrée (moitié du gain)
	level("CafeL3b", "Cafe", 3, 2, 2, 500_000, 55_000, 40, 350), -- 7 Café : salon de thé et poêle
	level("Shop1L3", "Shop1", 3, 1, 1, 550_000, 60_000, 35, 350), -- 8 Souvenirs : étage et enseigne lumineuse
	level("Shop2L3", "Shop2", 3, 1, 1, 550_000, 60_000, 30, 400), -- 9 Sport : étage et atelier de fartage
	level("Shop3L3", "Shop3", 3, 1, 1, 550_000, 60_000, 30, 400), -- 10 Fromages : étage et cave d'affinage
	level("RestoL3a", "Resto", 3, 1, 2, 400_000, 65_000, 30, 700), -- 11 Restaurant : terrasse panoramique (moitié)
	level("RestoL3b", "Resto", 3, 2, 2, 600_000, 65_000, 30, 700), -- 12 Restaurant : cheminée et table du chef
}

local EconomyVillage: EconomyVillageConfig = {
	Plates = PLATES,
	Levels = LEVELS,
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
		`[Config.EconomyVillage] prix entier > 0, multiple de 5 000 € : {spec.id}`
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
		`[Config.EconomyVillage] prix de {spec.id} : entier, multiple de 5 000 €, croissant`
	)
	previousLotPrice = spec.price
	assert(spec.arrivalsPct >= 0 and spec.arrivalsPct <= 5, `[Config.EconomyVillage] clients de {spec.id} : 0 à 5 %`)
	assert(#spec.name > 0 and #spec.name <= 32, `[Config.EconomyVillage] nom de {spec.id}`)
	table.freeze(spec)
end

-- DEC-087 : niveaux des commerces (12 bits de `vn`) : commerces du village qui vendent (plaque `shop`), niveaux 2 puis
-- 3, étapes dans l'ordre (un niveau en 2 étapes : 2 plaques qui se suivent), prix entiers multiples de 50 €, part 1..100.
local MAX_LEVELS = 12 -- bits 0 à 11 de `vn`
assert(#LEVELS >= 1 and #LEVELS <= MAX_LEVELS, "[Config.EconomyVillage] 1 à 12 plaques de niveau (12 bits de vn)")
local shopBuildings: { [string]: boolean } = {}
for _, spec in PLATES do
	if spec.shop then
		shopBuildings[spec.building] = true
	end
end
local levelSeen: { [string]: boolean } = {}
local levelLast: { [string]: { level: number, step: number, steps: number } } = {}
for index, spec in LEVELS do
	assert(string.match(spec.id, "^%a%w*$") ~= nil and #spec.id <= 16, `[Config.EconomyVillage] niveau #{index}`)
	assert(
		not levelSeen[spec.id] and not seen[spec.id],
		`[Config.EconomyVillage] identifiant de niveau en double : {spec.id}`
	)
	levelSeen[spec.id] = true
	assert(shopBuildings[spec.building] == true, `[Config.EconomyVillage] {spec.id} : commerce du village inconnu`)
	assert(
		spec.price > 0 and spec.price == math.floor(spec.price) and spec.price % 5_000 == 0,
		`[Config.EconomyVillage] prix entier > 0, multiple de 5 000 € : {spec.id}`
	)
	assert(
		spec.unlockClients >= 1 and spec.unlockClients == math.floor(spec.unlockClients),
		`[EconomyVillage] {spec.id}`
	)
	assert(spec.steps == 1 or spec.steps == 2, `[Config.EconomyVillage] 1 ou 2 étapes par niveau : {spec.id}`)
	local previous = levelLast[spec.building]
	if spec.step == 1 then
		local expected = if previous then previous.level + 1 else 2
		assert(
			spec.level == expected and (previous == nil or previous.step == previous.steps),
			`[Config.EconomyVillage] niveaux dans l'ordre (2 puis 3, niveau d'avant fini) : {spec.id}`
		)
	else
		assert(
			previous ~= nil
				and previous.level == spec.level
				and previous.step == spec.step - 1
				and previous.steps == spec.steps
				and LEVELS[index - 1].building == spec.building,
			`[Config.EconomyVillage] étape 2 juste après l'étape 1 du même niveau : {spec.id}`
		)
	end
	assert(spec.level == 2 or spec.level == 3, `[Config.EconomyVillage] niveau 2 ou 3 : {spec.id}`)
	levelLast[spec.building] = { level = spec.level, step = spec.step, steps = spec.steps }
	assert(
		spec.shop.sharePoints > 0 and spec.shop.sharePoints <= EconomyVillage.ShopShareMax,
		`[Config.EconomyVillage] part 1..100 : {spec.id}`
	)
	assert(
		spec.shop.priceCents > 0 and spec.shop.priceCents == math.floor(spec.shop.priceCents),
		`[Config.EconomyVillage] prix de vente entier : {spec.id}`
	)
	assert(spec.beauty >= 0, `[Config.EconomyVillage] beauté : {spec.id}`)
	table.freeze(spec)
end
for building, last in levelLast do
	assert(last.step == last.steps, `[Config.EconomyVillage] {building} : toutes les étapes de son dernier niveau`)
end

table.freeze(PLATES)
table.freeze(LEVELS)
table.freeze(LOTS)
table.freeze(EconomyVillage.TwoSiteBuildings)
return table.freeze(EconomyVillage)
