--!strict
-- EconomyShop (Config) : valeurs de la boutique V2 : raretés, coffres (prix, mise en vente, chances, pitié), éclats, coffres gagnés, boutique du jour, album, récompenses des quêtes, primes des visiteurs légendaires et des courses (DEC-089, DEC-090, lot G1). Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.
--
-- Source : docs/design/ECONOMIE_BOUTIQUE_V2.md §10 (valeurs simulées par tools/validation/economy_shop_v2_sim.py,
-- 7 raretés, contrôle K1 = recopie exacte) ; décisions du créateur DEC-090 (quêtes du jour SANS argent) et DEC-091
-- (7 raretés de Config/Rarities ; coffre de l'aurore = "Glow").
-- Remplace Config/EconomyAlpha.Chests (4 raretés de l'alpha, jamais branché ; retiré au lot G3 avec AlphaSocle.spec).
-- CONTRAT : aucun service ne lit ce module tant que les drapeaux Config/Features sont éteints. Utilities/LiveChecks
-- refuse de les allumer tant que le catalogue `Items` (liste v7 : 115 objets de coffre + 4 Limited, Config/Catalog,
-- docs/design/COFFRES_V7.md §13) est incohérent.
-- v7 (COFFRES_V7 §13, réponses du créateur du 2026-12-09 17:31 UTC) : ItemsPerRarity, vitrine (offre Légendaire ET
-- offre Mythique chaque jour), cadeau du jour 5 = coffre de l'aurore, aurore boréale, chocolat chaud, plafond ×2,25 des
-- variantes, radio (+10 % « Customer »), pourboire du visiteur touché, album à 24 pages.
-- Montants en CENTIMES entiers ; minutes de revenu de référence en nombres (0,5 autorisé). Gelée.

local Alpha = require(script.Parent.Parent.Types.Alpha)
local Catalog = require(script.Parent.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local ChestBonus = require(script.Parent.Parent.Types.ChestBonus)
local Legend = require(script.Parent.Parent.Types.Legend)
local Quest = require(script.Parent.Parent.Types.Quest)
local Shop = require(script.Parent.Parent.Types.Shop)

type CosmeticRarity = Alpha.CosmeticRarity
type ChestKind = Chest.ChestKind

export type RewardSpec = { refMinutes: number, chest: ChestKind? }

export type EconomyShopConfig = {
	Provisional: boolean,
	-- DEC-156 : objets TIRABLES par rareté (Utilities/LaunchPool : liste de lancement, sans les objets offerts) ; Limited :
	-- tous les Limited du catalogue (événements + coffre). Contrôlé par LiveChecks.Catalog.
	ItemsPerRarity: { [CosmeticRarity]: number },
	Items: { Chest.CatalogItem }, -- catalogue réel (Config/Catalog.Items, liste v7) ; vérifié par LiveChecks
	Chests: { Chest.ChestSpec }, -- ordre Types/Chest.ChestKindList
	-- DEC-188 / DEC-189 : UN SEUL coffre en vente (Kind, identifiant gardé pour ne rien casser), chances qui montent
	-- avec le palier de la vallée (interpolation linéaire de FirstOdds, palier 0, à LastOdds, palier LastTier ; sur
	-- 10 000). Les autres genres ne sont plus en vente (déjà gagnés : toujours ouvrables, réserve fusionnée à l'étape 2).
	SingleChest: {
		Kind: ChestKind,
		LastTier: number,
		FirstOdds: Chest.ChestOdds,
		LastOdds: Chest.ChestOdds,
	},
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
		-- v7 (COFFRES_V7 §4, §5.1) : chance de variantes (givré, diamant). Sources ADDITIONNÉES (en %), puis plafond :
		--   givré   = max(aurore, boule à neige) + chocolat + soir ; diamant = aurore + chocolat + soir ;
		--   multiplicateur = min(1 + somme / 100, VariantLuckCap). Les objets secrets ne sont jamais touchés.
		AuroraMinutes: number, -- aurore boréale : durée pour tout le serveur
		AuroraRechargeMinutes: number, -- recharge par propriétaire (une charge au plus, sauvegardée `au`)
		AuroraServerCalmMinutes: number, -- ciel calme après une aurore : aucune autre ne peut partir (charge gardée)
		AuroraFrostMult: number, -- givré ×2 pendant l'aurore (+100 %)
		AuroraDiamondMult: number, -- diamant ×2 pendant l'aurore (+100 %)
		GlobeFrostMult: number, -- neige de la boule à neige : givré ×2 (+100 %), ne se cumule pas avec l'aurore
		CocoaPct: number, -- chocolat chaud : +25 % par tasse active
		CocoaMinutes: number,
		CocoaMaxCups: number, -- tasses actives au plus (une 3e est refusée, sans être perdue)
		VariantLuckCap: number, -- plafond du multiplicateur de variantes (×2,25 : givré 4,5 %, diamant 1 sur 444)
		PotionStackMax: number, -- charges d'une potion ; au-delà, un doublon donne ses éclats
	},
	-- v7 (COFFRES_V7 §7, DEC-101, validé par le créateur le 2026-12-09 17:31 UTC) : radio de la station.
	Radio: {
		ItemId: string, -- objet du catalogue qui porte la capacité ClientSpend
		ClientPct: number, -- +10 % sur toute recette « Customer » dès qu'on la possède (posée ou non) ; compté dans R_ref
		-- DEC-107 C : la radio n'est plus tirée en coffre ; elle est DONNÉE à tous au palier de renommée GrantTier
		-- (Utilities/RenownTier.TierOf, calculé d'après les ouvreurs possédés, même courbe B éteinte). PROVISOIRE : palier 2
		-- (« Station du village », télésiège d'Émile réparé, ~26,6 min pour le joueur central) en attendant la simulation
		-- de l'économie (COFFRES_V7 §7.1 simulait le pire cas « radio dès 40 min »).
		GrantTier: number,
	},
	-- v7 (COFFRES_V7 §8) : pourboire du visiteur touché par une boule de neige (prime, raison "Tip", dans BonusCap).
	Tip: {
		RefSeconds: number, -- montant : RefSeconds secondes de revenu de référence (R_ref)
		RoundDownCents: number, -- arrondi vers le bas
		MinCents: number, -- au moins
		VisitorCooldownSeconds: number, -- 1 pourboire au plus par visiteur toutes les 5 min
		PerWindow: number, -- 12 par fenêtre de 60 min (SAUVEGARDÉE : `tp`)
		WindowSeconds: number,
		PerMinute: number, -- 6 par minute au plus (session)
	},
	-- Coffre de glace (clé de glace, variante B, DEC-097 point 22) : Légendaire ou mieux, chances relatives de l'aurore ;
	-- ne touche aucune pitié, sans objet secret.
	IceChestOdds: Chest.ChestOdds,
	-- DEC-119 (CALENDRIER_CADEAUX §10 ; 2e cadeau depuis le 2026-12-10 soir, §11) : coffre de glace « Épique ou mieux ».
	-- Même famille que la clé :
	-- chances du coffre de l'aurore sans les raretés sous le plancher (total 8 000) ; mêmes règles que IceChestOdds
	-- (aucune pitié, aucun objet secret). À brancher par le Lead (ChestRules.Odds, LiveChecks) : forme ajoutée par
	-- l'économie, valeurs seulement.
	IceChestEpicOdds: Chest.ChestOdds,
	-- DEC-119 : plancher du coffre de glace donné par le N-ième cadeau OUVERT (index = N), une seule fois dans la vie du
	-- profil (jamais dans le cycle des semaines suivantes) ; il REMPLACE le coffre du cycle de ce cadeau-là (pin) :
	-- { [2] = "Epic", [3] = "Legendary" } (2026-12-10 soir) = 2e cadeau : IceChestEpicOdds ; 3e cadeau : clé de glace
	-- (IceChestOdds) ; le 1er cadeau n'en donne plus (index 1 vide).
	FirstGiftIce: { CosmeticRarity },
	-- DEC-120 (créateur, 2026-12-10 03:04) : numéros de cadeau OUVERT qui donnent une clé de glace (IceChestOdds, Légendaire
	-- ou mieux) EN PLUS du cadeau du cycle de ce jour-là, une seule fois dans la vie du profil. Exception assumée à la
	-- règle « pas plus vite » (COFFRES_V7 §3.5) ; economy_daily_gifts_sim.py, contrôles W2 et I1f.
	IceKeyMilestones: { number },
	-- Limited de coffre numérotés (DEC-106, COFFRES_V7 §3.7 et §13 ; CHANCES_PAR_OBJET §2.1) : chance PAR OBJET non possédé,
	-- « 1 sur N » (lignes disjointes, un seul tirage uniforme ; Utilities/ChestRules). Coffres de glace : N du coffre de
	-- l'aurore. ChestLimitedIds : identifiants du catalogue (rareté "Limited") tirables en coffre (DEC-156 : 3 ;
	-- DEC-161 point 2 : AUCUN à la sortie, liste vide, retour en événement ; les 2 autres de DEC-106 plus tard aussi).
	ChestLimitedOneIn: { [ChestKind]: number },
	ChestLimitedIds: { string },
	-- DEC-156 (COLLECTION_LANCEMENT §7) : premiers coffres SANS DOUBLON (coffre de Marcel, Config/EarlyMoments.Chest, et
	-- coffres de glace des cadeaux de FirstGiftIce : 2e et 3e) : chaque rareté tire parmi ses objets non possédés.
	FirstChestsNoDuplicate: boolean,
	DuplicateShards: { [CosmeticRarity]: number }, -- éclats par doublon (§2.5)
	CraftShards: { [CosmeticRarity]: number }, -- coût de l'objet choisi à l'atelier (§2.5)
	DailyChests: { ChestKind }, -- coffre du cadeau du jour, jours 1 à 7 (§2.6) ; appliqué au lot G3 seulement
	ChestSources: { [string]: ChestKind }, -- autres coffres gagnés (§2.6)
	Shop: {
		SlotCount: number,
		-- v7 (COFFRES_V7 §6) : un emplacement « offer » porte SA rareté (une offre Légendaire et une offre Mythique chaque
		-- jour, à -OfferDiscountPercent) ; `MythicOfferWeekdays` et `SundayOfferRarity` sont retirés.
		Slots: { Shop.SlotSpec },
		Prices: { [CosmeticRarity]: number }, -- CENTIMES ; absent = jamais en vitrine
		OfferDiscountPercent: number,
		RotationMaxDays: number,
		OpensWith: ChestKind, -- la boutique s'ouvre avec ce coffre (1 000e client)
	},
	Album: { Shop.AlbumPage }, -- l'indice est SAUVEGARDÉ (bit) : ajouter à la fin seulement (<= 30 pages)
	Quests: {
		Rewards: { [Quest.QuestCadence]: { [Quest.QuestDifficulty]: Quest.QuestReward } },
		RefFloorCents: number, -- revenu de référence borné : au moins 20 €/min…
		RefCapPerLevelCents: number, -- …au plus 60 € × niveau par minute
		RoundDownCents: number, -- montant arrondi en dessous à 10 €
		-- Lot G5 : repli des éclats et coffres quand Features.Chests est éteint (boost gratuit à la place, jamais d'argent).
		ChestFallback: { [Quest.QuestCadence]: { [Quest.QuestDifficulty]: Quest.QuestFallback } },
		FallbackProvisional: boolean, -- valeurs proposées par le Lead, à valider par game-economy-designer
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
	-- DEC-136 point 2 (docs/design/BONUS_COFFRES.md, validé par le créateur le 2026-12-11) : 1 objet + 1 bonus par coffre
	-- (gagné, acheté en €, ou en Robux quand ces produits existeront), tiré par le serveur dans la table du coffre.
	-- Types : Types/ChestBonus ; règles : Utilities/ChestBonusRules ; service : Services/ChestBonusService.
	ChestBonus: {
		CouponEnabled: boolean, -- bon de −20 % (DEC-136 question c EN ATTENTE) : false = table SummitNoCoupon
		CouponPct: number, -- remise du bon (arrondi au centime en faveur du joueur)
		CouponPlaySeconds: number, -- durée du bon en secondes de jeu EN LIGNE
		DailyMoneyTenths: number, -- plafond du jour UTC des bonus d'argent (dixièmes de minute de recette en plus)
		MaxMultiplier: number, -- aucun bonus au-dessus de ×2 (pas de ×3 au lancement, DEC-136 question a)
		MaxPartyPoster: number, -- Fête × affiche au plus ×2,40 (créateur, DEC-136)
		Bonuses: { [string]: ChestBonus.BonusSpec },
		Tables: { [string]: { ChestBonus.BonusLine } }, -- genre affiché -> table (somme des poids = 1 000)
		CouponOffTable: { [string]: string }, -- bon éteint : table remplacée (Summit -> SummitNoCoupon)
		ViewTables: { [string]: string }, -- genre affiché (Types/Chest.OddsViewKind) -> clé de Tables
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

local function fallback(boost: Quest.QuestBoostKind, count: number): Quest.QuestFallback
	return table.freeze({ boost = boost, count = count })
end

-- DEC-136 point 2 : un bonus de coffre (Types/ChestBonus.BonusSpec).
local function bonus(
	effect: ChestBonus.BonusEffect,
	target: string,
	amount: number,
	moneyTenths: number,
	replacement: string?
): ChestBonus.BonusSpec
	return table.freeze({
		effect = effect,
		target = target,
		amount = amount,
		moneyTenths = moneyTenths,
		fallback = replacement,
	})
end

-- Une ligne de table de bonus : clé et poids sur 1 000.
local function line(key: string, weight: number): ChestBonus.BonusLine
	return table.freeze({ bonus = key, weight = weight })
end

local EconomyShop: EconomyShopConfig = {
	-- Valeurs DÉFINITIVES pour 7 raretés (re-simulées le 2026-12-09, economy_shop_v2_sim.py, contrôle K1 = cette Config).
	-- 2026-12-10 (DEC-118 : coffres au lancement ; DEC-119) : prix des coffres DÉFINITIFS (economy_chest_launch_sim.py,
	-- section C ; docs/design/COFFRES_V7.md §21). Les euros ci-dessous sont ceux du palier 0 (EconomyRenown.Enabled =
	-- false) ; avec la courbe B, prix = EconomyRenown.ShopMinutes × Tiers[palier].refStartCents (même ancrage que la
	-- vitrine : pin 0,83, alpin 2,5, sommet 7,4, aurore 20 min). Prérequis (1) fait (Config/Quests v2 : PartyStock3, QH02
	-- en Difficile). Prérequis (2), pour le Lead : tests/unit/LiveContracts.spec attend encore « Provisional » pour
	-- Chests, Shop, Quests et Legends (test « drapeaux du lot G1 ») : à mettre à jour (Races reste provisoire).
	Provisional = false,
	-- DEC-161 (créateur, 2026-12-11 ; SORTIE_ALLEGEE §1.1, §6 point 2) : 40 objets + exception motoneige (3 habillages,
	-- puis la braise Mythique le même jour) = 44 (Config/Catalog.LaunchPool ; economy_sortie_allegee_sim.py,
	-- economy_collection_launch_sim.py K1). Avant la braise : 7/8/9/9/5/5 = 43. Avant :
	-- DEC-156, 11/11/13/12/9/9 = 65 ; v7 : 28/18/25/21/15/8 (115 objets, toujours dans Items).
	ItemsPerRarity = table.freeze({
		Common = 7,
		Rare = 8,
		Epic = 9,
		Legendary = 9,
		Mythic = 6,
		Divine = 5,
		-- Tous les Limited du CATALOGUE (fiches gardées) : 4 d'événements (2 à Noël, 2 au carnaval) + 3 de coffre
		-- (DEC-156 point 4, non tirés à la sortie : ChestLimitedIds vide, DEC-161 point 2) ; hors raretés tirées.
		Limited = 7,
	}),
	Items = Catalog.Items, -- liste v7 (COFFRES_V7 §1.3) ; ordre figé de la sauvegarde : Config/Catalog.Order
	-- §2.2 à §2.4 : prix, mise en vente, chances sur 10 000, pitié (« garanti au plus tard au N-ième coffre »).
	Chests = table.freeze({
		chest(
			"Pine",
			50_000,
			1_000,
			false,
			-- DEC-189 : chances du palier 0 (affichées par ChestRules.Odds selon le palier, SingleChest ci-dessous) ;
			-- garantie Légendaire au 30e (même emplacement de pitié qu'avant : la sauvegarde ne change pas).
			{ Common = 7_000, Rare = 2_000, Epic = 700, Legendary = 240, Mythic = 50, Divine = 10 },
			{ { floor = "Legendary", nth = 30 } }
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
	-- DEC-189 (créateur, 2026-12-16) : docs/design/COFFRE_UNIQUE_proposition_2026-12-16.md §2.
	SingleChest = table.freeze({
		Kind = "Pine" :: ChestKind,
		LastTier = 10,
		FirstOdds = table.freeze({
			Common = 7_000,
			Rare = 2_000,
			Epic = 700,
			Legendary = 240,
			Mythic = 50,
			Divine = 10,
		}),
		LastOdds = table.freeze({
			Common = 4_500,
			Rare = 2_800,
			Epic = 1_600,
			Legendary = 750,
			Mythic = 280,
			Divine = 70,
		}),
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
		-- COFFRES_V7 §13 (economy_chest_v7_sim.py, contrôles W8 à W8d).
		AuroraMinutes = 10,
		AuroraRechargeMinutes = 240,
		AuroraServerCalmMinutes = 20,
		AuroraFrostMult = 2,
		AuroraDiamondMult = 2,
		GlobeFrostMult = 2, -- = FrostOneIn / FrostGlobeOneIn (boule à neige, liste v6)
		CocoaPct = 25,
		CocoaMinutes = 10,
		CocoaMaxCups = 2,
		VariantLuckCap = 2.25,
		PotionStackMax = 10,
	}),
	Radio = table.freeze({ ItemId = "RadioVintage", ClientPct = 10, GrantTier = 2 }),
	Tip = table.freeze({
		RefSeconds = 4,
		RoundDownCents = 10,
		MinCents = 10,
		VisitorCooldownSeconds = 300,
		PerWindow = 12,
		WindowSeconds = 3_600,
		PerMinute = 6,
	}),
	IceChestOdds = table.freeze({ Legendary = 2_600, Mythic = 1_100, Divine = 500 }),
	-- DEC-119 (economy_daily_gifts_sim.py, contrôles I1 à I4 et W1) : 47,5 % / 32,5 % / 13,75 % / 6,25 %.
	IceChestEpicOdds = table.freeze({ Epic = 3_800, Legendary = 2_600, Mythic = 1_100, Divine = 500 }),
	-- Créateur, 2026-12-10 soir (CALENDRIER_CADEAUX §11) : le 1er cadeau ne donne PLUS de coffre de glace (le coffre de
	-- bienvenue de Marcel, Config/EarlyMoments, est le même coffre Épique+ vers 10:00 : doublon) ; Épique+ au 2e cadeau,
	-- clé de glace (Légendaire+) au 3e. Table à trous : index 1 vide (lire FirstGiftIce[n], jamais # ni ipairs).
	FirstGiftIce = table.freeze({ [2] = "Epic", [3] = "Legendary" } :: { CosmeticRarity }),
	-- DEC-120 : la clé de glace du 14e cadeau est GARDÉE (CALENDRIER_CADEAUX §4, option 14 A).
	IceKeyMilestones = table.freeze({ 14 }),
	-- DEC-156 point 4 (créateur, 2026-12-11 10:27 UTC ; COLLECTION_LANCEMENT §6) : 3 Limited de coffre (remplacé par
	-- DEC-161 point 2 pour la sortie, ci-dessous), chances DOUBLÉES (COFFRES_V7 §13 : 50 000 / 25 000 / 12 000 / 6 000 ; economy_limited_sim.py, contrôles L).
	-- ChestLimitedOneIn GARDÉ tel quel pour le retour des Limited (événement, après la sortie).
	ChestLimitedOneIn = table.freeze({ Pine = 25_000, Alpine = 12_500, Summit = 6_000, Glow = 3_000 }),
	-- DEC-161 point 2 (créateur, 2026-12-11) : les 3 Limited de coffre (LtdCometIce, LtdBoardStar, LtdSkyStars) sortent
	-- plus tard, en événement : liste VIDE à la sortie (aucune ligne Limited tirée ni affichée ; fiches gardées au
	-- Catalog). Liste vide acceptée par LiveChecks.Shop, ChestRules.LimitedsLeft et ChestOddsRules (aucun groupe vide).
	ChestLimitedIds = table.freeze({} :: { string }),
	FirstChestsNoDuplicate = true,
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
	-- §2.6 : pin les jours 1 à 4 et 6, AURORE les jours 5 et 7. COFFRES_V7 §3.5 : jour 5 alpin -> aurore (sans lui, le
	-- régulier qui n'achète rien passe de 168 à 17 parties sur 200 complètes en un an ; aucun argent). Remplaceront les
	-- « decor » des jours 5 et 7 de Config/EconomyProgression.Daily au lot G3, quand les coffres s'ouvriront.
	DailyChests = table.freeze({ "Pine", "Pine", "Pine", "Pine", "Glow", "Pine", "Glow" } :: { ChestKind }),
	ChestSources = table.freeze({
		ChapterEnd = "Alpine", -- fin des chapitres 2 à 7 (+ objet exclusif du chapitre)
		GuideFirstNote = "Alpine", -- Guide des Neiges, 2 à 5 flocons, 1re fois
	} :: { [string]: ChestKind }),
	-- COFFRES_V7 §6 : 6 vitrines (2 Commun, 1 Rare, 1 Épique, 1 offre Légendaire et 1 offre Mythique à -25 % CHAQUE
	-- jour ; retour en 25 jours au plus), aucun compte à rebours. Divine et Limited jamais en vitrine.
	Shop = table.freeze({
		SlotCount = 6,
		Slots = table.freeze({
			table.freeze({ rarities = table.freeze({ "Common" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Common" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Rare" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Epic" }), offer = false }),
			table.freeze({ rarities = table.freeze({ "Legendary" }), offer = true }),
			table.freeze({ rarities = table.freeze({ "Mythic" }), offer = true }),
		} :: { Shop.SlotSpec }),
		Prices = table.freeze({
			Common = 50_000,
			Rare = 250_000,
			Epic = 750_000,
			Legendary = 2_000_000,
			Mythic = 5_000_000,
		}),
		OfferDiscountPercent = 25, -- Légendaire 15 000 €, Mythique 37 500 € (COFFRES_V7 §6, prix inchangés)
		RotationMaxDays = 28,
		OpensWith = "Pine",
	}),
	-- §3.3 : une page par rareté DES COFFRES (ordre de Config/Rarities) puis une page par catégorie, dans l'ordre FIGÉ des
	-- bits de Types/Shop.AlbumOrder ; JAMAIS d'argent. AUCUNE page Limited (un événement manqué ne doit bloquer aucune
	-- récompense) ; les pages de catégorie ne comptent que les objets de coffre.
	-- Liste v7 (COFFRES_V7 §1.4) : 6 pages de rareté + 18 pages de catégorie = 24 pages. Bit 8 (« Tenues ») réattribué à
	-- « Impacts » (aucun profil réel n'a de page : drapeau Shop éteint ; la migration v23 / v24 efface ce bit).
	-- Récompense des pages de catégorie : 1 coffre du sommet (simulation v7 : album non compté, prudent).
	Album = table.freeze({
		page("Common", nil, { Summit = 1 }, 0, false),
		page("Rare", nil, { Summit = 2 }, 0, false),
		page("Epic", nil, { Glow = 1 }, 0, false),
		page("Legendary", nil, { Glow = 2 }, 0, false),
		page("Mythic", nil, { Glow = 3 }, 0, false),
		page("Divine", nil, {}, 2_500, true), -- + cadre doré de l'album (cosmétique)
		page(nil, "Decor", { Summit = 1 }, 0, false),
		page(nil, "Facade", { Summit = 1 }, 0, false),
		page(nil, "Impact", { Summit = 1 }, 0, false), -- bit 8 (ancienne page « Tenues », jamais récupérée)
		page(nil, "Ride", { Summit = 1 }, 0, false), -- « Glisse » (ancienne page « Skis », bit 9 inchangé)
		page(nil, "Effect", { Summit = 1 }, 0, false),
		page(nil, "Companion", { Summit = 1 }, 0, false), -- bit 11 (ancienne page « Enseignes », jamais récupérée)
		page(nil, "Gadget", { Summit = 1 }, 0, false),
		page(nil, "Monument", { Summit = 1 }, 0, false),
		page(nil, "Emote", { Summit = 1 }, 0, false),
		page(nil, "Title", { Summit = 1 }, 0, false),
		page(nil, "Trinket", { Summit = 1 }, 0, false),
		page(nil, "Skin", { Summit = 1 }, 0, false), -- bits 17 à 23 : catégories v7
		page(nil, "Aura", { Summit = 1 }, 0, false),
		page(nil, "Frame", { Summit = 1 }, 0, false),
		page(nil, "RideSkin", { Summit = 1 }, 0, false),
		page(nil, "Potion", { Summit = 1 }, 0, false),
		page(nil, "Gear", { Summit = 1 }, 0, false),
		page(nil, "Equipment", { Summit = 1 }, 0, false),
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
		-- Lot G5 (PROPOSITION du Lead, 2026-12-10, à valider par l'économie) : repli quand les coffres sont éteints. Fête =
		-- ×2 sur la dépense des clients pendant 180 s, soit 3 min de revenu (EconomyProgression.Boosts.Party) ; Vitesse :
		-- déplacement seulement (aucune valeur d'argent). Quêtes du jour : 1 Vitesse / 1 Vitesse / 1 Fête ; de la semaine :
		-- 1 / 2 / 3 Fêtes. Au plus 7 + 6 = 13 Fêtes par semaine (≈ 39 min de revenu), sous le plafond quotidien de la Fête.
		ChestFallback = table.freeze({
			Daily = table.freeze({
				Easy = fallback("Speed", 1),
				Medium = fallback("Speed", 1),
				Hard = fallback("Party", 1),
			}),
			Weekly = table.freeze({
				Easy = fallback("Party", 1),
				Medium = fallback("Party", 2),
				Hard = fallback("Party", 3),
			}),
		}),
		FallbackProvisional = true,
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
	-- DEC-136 point 2 : tables de docs/design/BONUS_COFFRES.md §3 (economy_chest_bonus_sim.py ; contrôle K5 = recopie
	-- exacte de ce bloc). Argent en DIXIÈMES de minute de recette du joueur : Fête 3 min, Grande Fête 6 min (2 charges
	-- de Fête), affiche 3 min, bon 0,5 min ; plafond du jour 6 min (BONUS_COFFRES §4 règle 3).
	-- Replis (« un bonus qui ne peut pas servir devient des éclats », §4 règle 4) : argent -> 40 éclats et aurore -> 60
	-- éclats (document) ; chocolat -> 15, double chocolat -> 30, vitesse -> 5 (PROPOSITION du Lead, neutres en valeur au
	-- taux de l'atelier : 0,78 / 1,55 / 0,26 min contre 0,83 / 1,66 / 0,25 min ; contrôle B6 du simulateur).
	ChestBonus = table.freeze({
		CouponEnabled = false, -- DEC-136 question c en attente : bon codé, ÉTEINT
		CouponPct = 20,
		CouponPlaySeconds = 1_800,
		DailyMoneyTenths = 60,
		MaxMultiplier = 2,
		MaxPartyPoster = 2.4,
		Bonuses = table.freeze({
			Party = bonus("Boost", "Party", 1, 30, "Shards40"),
			BigParty = bonus("Boost", "Party", 2, 60, "Shards40"),
			Speed = bonus("Boost", "Speed", 1, 0, "Shards5"),
			Poster = bonus("Potion", "PosterAdvert", 1, 30, "Shards40"),
			Coupon = bonus("Coupon", "", 1, 5, "Shards40"),
			Cocoa = bonus("Potion", "PotionLuckCocoa", 1, 0, "Shards15"),
			Cocoa2 = bonus("Potion", "PotionLuckCocoa", 2, 0, "Shards30"),
			Aurora = bonus("Aurora", "", 1, 0, "Shards60"),
			Shards5 = bonus("Shards", "", 5, 0, nil),
			Shards10 = bonus("Shards", "", 10, 0, nil),
			Shards15 = bonus("Shards", "", 15, 0, nil),
			Shards30 = bonus("Shards", "", 30, 0, nil),
			Shards40 = bonus("Shards", "", 40, 0, nil),
			Shards60 = bonus("Shards", "", 60, 0, nil),
			Shards120 = bonus("Shards", "", 120, 0, nil),
			Shards250 = bonus("Shards", "", 250, 0, nil),
		} :: { [string]: ChestBonus.BonusSpec }),
		Tables = table.freeze({
			-- Pin et alpin (cadeau du jour, quêtes, achat en €) : pas de Fête dans le pin.
			Pine = table.freeze({ line("Speed", 700), line("Shards5", 200), line("Cocoa", 100) }),
			Alpine = table.freeze({ line("Cocoa", 350), line("Speed", 300), line("Shards10", 250), line("Party", 100) }),
			-- Sommet « le coup de main » (signature : bon −20 %).
			Summit = table.freeze({
				line("Party", 300),
				line("Coupon", 250),
				line("Speed", 250),
				line("Shards40", 200),
			}),
			-- Bon éteint (DEC-136 question c) : « une Fête de plus et des éclats à sa place » (BONUS_COFFRES §9 q. 3),
			-- poids du Lead : argent attendu 1,02 min (1,025 avec le bon : neutre), valeur 1,59 min (11,5 % de l'objet,
			-- dans 8-12 %) ; signature : la Vitesse (absente de l'aurore et de la clé). Contrôle R5 du simulateur.
			SummitNoCoupon = table.freeze({ line("Party", 340), line("Speed", 440), line("Shards40", 220) }),
			-- Aurore « la chance et le ciel » (signature : aurore boréale prête).
			Glow = table.freeze({
				line("Aurora", 300),
				line("Cocoa2", 300),
				line("Shards120", 250),
				line("Party", 150),
			}),
			-- Clé de glace « le grand coup » (signature : Grande Fête 6 min).
			IceKey = table.freeze({ line("Poster", 400), line("BigParty", 350), line("Shards250", 250) }),
		} :: { [string]: { ChestBonus.BonusLine } }),
		CouponOffTable = table.freeze({ Summit = "SummitNoCoupon" } :: { [string]: string }),
		-- Coffre de glace Épique+ du 2e cadeau (DEC-119, sans table dans le document) : table de l'aurore (même famille,
		-- chances de l'aurore sans les raretés du bas). Clé de glace : sa table.
		ViewTables = table.freeze({
			Pine = "Pine",
			Alpine = "Alpine",
			Summit = "Summit",
			Glow = "Glow",
			IceEpic = "Glow",
			IceKey = "IceKey",
		} :: { [string]: string }),
	}),
}

return table.freeze(EconomyShop)
