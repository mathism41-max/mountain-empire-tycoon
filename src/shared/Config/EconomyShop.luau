--!strict
-- EconomyShop (Config) : valeurs de la boutique V2 : raretés, coffres (prix, mise en vente, chances, pitié), éclats, coffres gagnés, boutique du jour, album, récompenses des quêtes, primes des visiteurs légendaires et des courses (DEC-089, DEC-090, lot G1). Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.
--
-- Source : docs/design/ECONOMIE_BOUTIQUE_V2.md §10 (valeurs simulées par tools/validation/economy_shop_v2_sim.py,
-- 7 raretés, contrôle K1 = recopie exacte) ; décisions du créateur DEC-090 (quêtes du jour SANS argent) et DEC-091
-- (7 raretés de Config/Rarities ; coffre de l'aurore = "Glow").
-- Remplace Config/EconomyAlpha.Chests (4 raretés de l'alpha, jamais branché ; retiré au lot G3 avec AlphaSocle.spec).
-- CONTRAT : aucun service ne lit ce module tant que les drapeaux Config/Features sont éteints. Utilities/LiveChecks
-- refuse de les allumer tant que le catalogue `Items` (liste v6 : 106 objets de coffre + 4 Limited, Config/Catalog,
-- DEC-097 points 21 et 22) est incohérent.
-- Montants en CENTIMES entiers ; minutes de revenu de référence en nombres (0,5 autorisé). Gelée.

local Alpha = require(script.Parent.Parent.Types.Alpha)
local Catalog = require(script.Parent.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local Legend = require(script.Parent.Parent.Types.Legend)
local Quest = require(script.Parent.Parent.Types.Quest)
local Shop = require(script.Parent.Parent.Types.Shop)

type CosmeticRarity = Alpha.CosmeticRarity
type ChestKind = Chest.ChestKind

export type RewardSpec = { refMinutes: number, chest: ChestKind? }

export type EconomyShopConfig = {
	Provisional: boolean,
	ItemsPerRarity: { [CosmeticRarity]: number }, -- catalogue visé (§17.2 : 106 objets de coffre + 4 Limited, liste v6)
	Items: { Chest.CatalogItem }, -- catalogue réel (Config/Catalog.Items, liste v6) ; vérifié par LiveChecks
	Chests: { Chest.ChestSpec }, -- ordre Types/Chest.ChestKindList
	-- Surprises de chaque ouverture (§17.6, liste v6, DEC-097 point 22) : « 1 sur N », entiers (tirage exact,
	-- affichage = même table, Utilities/ChestRules.Odds).
	Surprises: {
		FrostOneIn: number, -- givré : 1 sur 50 (2 %), toutes raretés, tous coffres
		FrostGlobeOneIn: number, -- pendant la neige de la boule à neige du propriétaire : 1 sur 25 (4 %)
		DiamondOneIn: number, -- diamant givré : 1 sur 1 000 des objets de rang >= DiamondMinRarity
		DiamondMinRarity: CosmeticRarity,
		DiamondOwnedShards: number, -- diamant déjà possédé sur cet objet : éclats à la place (jamais « rien »)
		SecretOneIn: { [ChestKind]: number }, -- objet secret par ouverture (même chance par minute de revenu payée)
		StarMax: number, -- étoiles des doublons (§17.7) ; au-delà, les éclats seulement
	},
	-- Coffre de glace (clé de glace, variante B, DEC-097 point 22) : Légendaire ou mieux, chances relatives de l'aurore ;
	-- ne touche aucune pitié, sans objet secret.
	IceChestOdds: Chest.ChestOdds,
	DuplicateShards: { [CosmeticRarity]: number }, -- éclats par doublon (§2.5)
	CraftShards: { [CosmeticRarity]: number }, -- coût de l'objet choisi à l'atelier (§2.5)
	DailyChests: { ChestKind }, -- coffre du cadeau du jour, jours 1 à 7 (§2.6) ; appliqué au lot G3 seulement
	ChestSources: { [string]: ChestKind }, -- autres coffres gagnés (§2.6)
	Shop: {
		SlotCount: number,
		Slots: { Shop.SlotSpec },
		Prices: { [CosmeticRarity]: number }, -- CENTIMES ; absent = jamais en vitrine
		OfferDiscountPercent: number,
		OfferRarity: CosmeticRarity,
		SundayOfferRarity: CosmeticRarity, -- rareté de l'offre les jours de MythicOfferWeekdays
		-- DEC-096 (boutique v3 §3.1) : jours UTC (0 = dimanche ... 6 = samedi, os.date("!*t").wday - 1) où l'offre du jour
		-- prend la rareté SundayOfferRarity ; lu par la rotation (lot G3).
		MythicOfferWeekdays: { number },
		RotationMaxDays: number,
		OpensWith: ChestKind, -- la boutique s'ouvre avec ce coffre (1 000e client)
	},
	Album: { Shop.AlbumPage }, -- l'indice est SAUVEGARDÉ (bit) : ajouter à la fin seulement (<= 30 pages)
	Quests: {
		Rewards: { [Quest.QuestCadence]: { [Quest.QuestDifficulty]: Quest.QuestReward } },
		RefFloorCents: number, -- revenu de référence borné : au moins 20 €/min…
		RefCapPerLevelCents: number, -- …au plus 60 € × niveau par minute
		RoundDownCents: number, -- montant arrondi en dessous à 10 €
	},
	Vip: {
		Rewards: { [Legend.LegendRarity]: RewardSpec }, -- 1re demande exaucée de chaque visiteur (§6)
		SpendAsCustomers: number, -- le visiteur dépense comme N clients (recette "Customer", pas une prime)
	},
	Races: {
		MedalMinutes: { number }, -- bronze, argent, or : prime de la 1re médaille de chaque niveau par piste (§7)
		MedalFactors: { number }, -- bronze, argent, or : temps de référence × facteur
		GoldChest: ChestKind, -- 1re médaille d'or d'une piste (+ trophée exclusif)
	},
}

local function chest(
	kind: ChestKind,
	price: number,
	skiers: number,
	hotelDone: boolean,
	odds: Chest.ChestOdds,
	pity: { Chest.PityRule }
): Chest.ChestSpec
	for _, rule in pity do
		table.freeze(rule)
	end
	return table.freeze({
		kind = kind,
		price = price,
		unlock = table.freeze({ skiers = skiers, hotelDone = hotelDone }),
		odds = table.freeze(odds),
		pity = table.freeze(pity),
	})
end

local function page(
	rarity: CosmeticRarity?,
	category: Chest.CatalogCategory?,
	chests: { [ChestKind]: number },
	shards: number,
	frame: boolean
): Shop.AlbumPage
	return table.freeze({
		rarity = rarity,
		category = category,
		chests = table.freeze(chests),
		shards = shards,
		frame = frame,
	})
end

local function reward(refMinutes: number, xpShare: number, shards: number, chestKind: ChestKind?): Quest.QuestReward
	return table.freeze({ refMinutes = refMinutes, xpShare = xpShare, shards = shards, chest = chestKind })
end

local EconomyShop: EconomyShopConfig = {
	-- Valeurs DÉFINITIVES pour 7 raretés (re-simulées le 2026-12-09, economy_shop_v2_sim.py, contrôle K1 = cette Config).
	-- Provisional reste à true : refonte de l'économie à l'étude chez le créateur (Studio Director, 2026-12-09 ; prix
	-- définis en minutes de revenu dans §2.2, euros à recalculer si la courbe change). Avant de passer à false, le Lead
	-- doit aussi : (1) condition « au moins 3 Fêtes en stock » pour QH06 / QH12 et QH02 en Difficile (Config/Quests,
	-- §4.3) ; (2) mettre à jour tests/unit/LiveContracts.spec (il attend « Provisional » pour chaque système).
	Provisional = true,
	ItemsPerRarity = table.freeze({
		Common = 30, -- §17.2 (liste v6, DEC-097 point 22) : 106 objets de coffre ; avant 30/24/18/12/8/4 (DEC-096)
		Rare = 24,
		Epic = 18,
		Legendary = 16,
		Mythic = 12,
		Divine = 6,
		Limited = 4, -- objets d'événements seulement : 2 à Noël, 2 au carnaval (1re année) ; hors coffres et hors vitrine
	}),
	Items = Catalog.Items, -- liste v6 (§17.4) ; ordre figé de la sauvegarde : Config/Catalog.Order
	-- §2.2 à §2.4 : prix, mise en vente, chances sur 10 000, pitié (« garanti au plus tard au N-ième coffre »).
	Chests = table.freeze({
		chest(
			"Pine",
			50_000,
			1_000,
			false,
			{ Common = 8_600, Rare = 1_100, Epic = 250, Legendary = 45, Mythic = 5 },
			{ { floor = "Epic", nth = 50 } }
		),
		chest(
			"Alpine",
			150_000,
			4_000,
			false,
			{ Common = 5_500, Rare = 3_000, Epic = 1_100, Legendary = 330, Mythic = 60, Divine = 10 },
			{ { floor = "Epic", nth = 10 }, { floor = "Legendary", nth = 40 } }
		),
		chest(
			"Summit",
			450_000,
			0,
			true,
			{ Common = 1_500, Rare = 4_000, Epic = 3_000, Legendary = 1_100, Mythic = 320, Divine = 80 },
			{ { floor = "Legendary", nth = 10 }, { floor = "Mythic", nth = 40 } }
		),
		chest(
			"Glow",
			1_200_000,
			30_000,
			false,
			{ Rare = 2_000, Epic = 3_800, Legendary = 2_600, Mythic = 1_100, Divine = 500 },
			{ { floor = "Mythic", nth = 10 }, { floor = "Divine", nth = 30 } }
		),
	}),
	-- §17.6 et §17.7 (liste v6, DEC-097 point 22 ; simulation economy_chest_v6_sim.py V6, V7).
	Surprises = table.freeze({
		FrostOneIn = 50,
		FrostGlobeOneIn = 25,
		DiamondOneIn = 1_000,
		DiamondMinRarity = "Legendary",
		DiamondOwnedShards = 1_000,
		SecretOneIn = table.freeze({ Pine = 13_000, Alpine = 9_300, Summit = 5_100, Glow = 3_600 }),
		StarMax = 3,
	}),
	IceChestOdds = table.freeze({ Legendary = 2_600, Mythic = 1_100, Divine = 500 }),
	-- §2.5 : « 4 doublons d'une rareté = l'objet de ton choix dans cette rareté » ; éclats communs à toutes les raretés.
	-- L'atelier ne propose que les raretés des coffres (Config/Rarities.inChests) : Limited n'y est jamais.
	DuplicateShards = table.freeze({
		Common = 5,
		Rare = 25,
		Epic = 60,
		Legendary = 150,
		Mythic = 400,
		Divine = 1_000,
	}),
	CraftShards = table.freeze({
		Common = 20,
		Rare = 100,
		Epic = 240,
		Legendary = 600,
		Mythic = 1_600,
		Divine = 4_000,
	}),
	-- §2.6 : pin les jours 1 à 4 et 6, alpin le jour 5, AURORE le jour 7 (DEC-096 : avant sommet ; sans ce changement, le
	-- joueur qui n'achète rien n'a que 94 % des 96 objets en un an, médiane) (remplaceront les « decor » des jours 5 et 7
	-- de Config/EconomyProgression.Daily au lot G3, quand les coffres s'ouvriront : rien n'est retiré avant).
	DailyChests = table.freeze({ "Pine", "Pine", "Pine", "Pine", "Alpine", "Pine", "Glow" } :: { ChestKind }),
	ChestSources = table.freeze({
		ChapterEnd = "Alpine", -- fin des chapitres 2 à 7 (+ objet exclusif du chapitre)
		GuideFirstNote = "Alpine", -- Guide des Neiges, 2 à 5 flocons, 1re fois
	} :: { [string]: ChestKind }),
	-- §3.1 : 6 vitrines (2 Commun, 2 Rare, 1 Épique, 1 offre à -25 %), aucun compte à rebours.
	Shop = table.freeze({
		SlotCount = 6,
		Slots = table.freeze({
			table.freeze({ rarities = table.freeze({ "Common" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Common" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Rare" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Rare" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Epic" }), offer = false }),
			table.freeze({ rarities = table.freeze({}), offer = true }),
		} :: { Shop.SlotSpec }),
		Prices = table.freeze({
			Common = 50_000,
			Rare = 250_000,
			Epic = 750_000,
			Legendary = 2_000_000,
			Mythic = 5_000_000,
		}),
		OfferDiscountPercent = 25, -- Légendaire 15 000 € ; Mythique 37 500 € les jours de MythicOfferWeekdays (§3.1)
		OfferRarity = "Legendary",
		SundayOfferRarity = "Mythic",
		-- §17.13 (liste v6, DEC-097 point 22) : dimanche, mercredi et samedi (UTC) ; 12 Mythiques reviennent en 28 jours.
		MythicOfferWeekdays = table.freeze({ 0, 3, 6 }),
		RotationMaxDays = 28,
		OpensWith = "Pine",
	}),
	-- §3.3 : une page par rareté DES COFFRES (ordre de Config/Rarities) puis une page par catégorie (Types/Chest.CategoryList) ;
	-- JAMAIS d'argent. AUCUNE page Limited (un événement manqué ne doit bloquer aucune récompense) ; les pages de catégorie
	-- ne comptent que les objets de coffre. Indice SAUVEGARDÉ (bit) : ordre de Types/Shop.AlbumOrder.
	-- Liste v6 (§17.13, DEC-097 point 22) : 6 pages de rareté + 11 pages de catégorie = 17 pages. Récompense des pages
	-- de catégorie : 1 coffre du sommet, comme les 6 du lot G1 (simulation v6 : album non compté, prudent).
	Album = table.freeze({
		page("Common", nil, { Summit = 1 }, 0, false),
		page("Rare", nil, { Summit = 2 }, 0, false),
		page("Epic", nil, { Glow = 1 }, 0, false),
		page("Legendary", nil, { Glow = 2 }, 0, false),
		page("Mythic", nil, { Glow = 3 }, 0, false),
		page("Divine", nil, {}, 2_500, true), -- + cadre doré de l'album (cosmétique)
		page(nil, "Decor", { Summit = 1 }, 0, false),
		page(nil, "Facade", { Summit = 1 }, 0, false),
		page(nil, "Outfit", { Summit = 1 }, 0, false),
		page(nil, "Ride", { Summit = 1 }, 0, false), -- « Glisse » (ancienne page « Skis », bit 9 inchangé)
		page(nil, "Effect", { Summit = 1 }, 0, false),
		page(nil, "Companion", { Summit = 1 }, 0, false), -- bit 11 (ancienne page « Enseignes », jamais récupérée)
		page(nil, "Gadget", { Summit = 1 }, 0, false),
		page(nil, "Monument", { Summit = 1 }, 0, false),
		page(nil, "Emote", { Summit = 1 }, 0, false),
		page(nil, "Title", { Summit = 1 }, 0, false),
		page(nil, "Trinket", { Summit = 1 }, 0, false),
	}),
	-- §4.1 : quêtes du jour SANS argent (DEC-090) ; quêtes de la semaine 2 / 3 / 5 min de revenu de référence.
	Quests = table.freeze({
		Rewards = table.freeze({
			Daily = table.freeze({
				Easy = reward(0, 0.10, 10, nil),
				Medium = reward(0, 0.20, 25, nil),
				Hard = reward(0, 0.30, 0, "Pine"),
			}),
			Weekly = table.freeze({
				Easy = reward(2, 0.30, 0, "Pine"),
				-- §17.2 (liste v6, DEC-097 point 22) : Moyenne -> coffre du sommet, Difficile -> coffre de l'aurore.
				Medium = reward(3, 0.50, 0, "Summit"),
				Hard = reward(5, 0.80, 0, "Glow"),
			}),
		}),
		RefFloorCents = 2_000,
		RefCapPerLevelCents = 6_000,
		RoundDownCents = 1_000,
	}),
	-- §6 : prime et coffre à la 1re demande exaucée seulement.
	Vip = table.freeze({
		Rewards = table.freeze({
			Remarkable = table.freeze({ refMinutes = 1, chest = "Pine" }),
			Rare = table.freeze({ refMinutes = 1, chest = "Alpine" }),
			Epic = table.freeze({ refMinutes = 1.5, chest = "Summit" }),
			Legendary = table.freeze({ refMinutes = 2, chest = "Glow" }),
		} :: { [Legend.LegendRarity]: RewardSpec }),
		SpendAsCustomers = 5,
	}),
	-- §7 : seulement la 1re médaille de chaque niveau par piste ; aucune prime de participation.
	Races = table.freeze({
		MedalMinutes = table.freeze({ 0.5, 1, 2 }),
		MedalFactors = table.freeze({ 1.45, 1.25, 1.10 }),
		GoldChest = "Summit",
	}),
}

return table.freeze(EconomyShop)
