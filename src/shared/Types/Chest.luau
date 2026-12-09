--!strict
-- Chest (types) : contrats des coffres de collection (achetés en euros du jeu ou gagnés), de la garantie (pitié) par genre de coffre, du stock par genre et de l'atelier d'éclats (DEC-089 à DEC-091, lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/EconomyShop (recopiées de docs/design/ECONOMIE_BOUTIQUE_V2.md §2 et §10). Règles :
-- Utilities/ChestRules (lot G3). Service prévu : Services/ChestService (lot G3, drapeau Config/Features.Chests).
-- Plan : docs/gemini/PLAN_INTEGRATION_V2.md §3.
--
-- Règles non négociables (rappel) :
-- - Objets de collection SANS effet de jeu : un objet de coffre est une apparence d'un objet gratuit et en garde
--   exactement les effets (beauté, plafond, satisfaction, vitesse des skis ; DEC-087, ECONOMIE_BOUTIQUE_V2 §2.1).
-- - Mêmes chances et même compteur de pitié pour un coffre gagné ou acheté du même genre.
-- - Tirage fait par le serveur AVANT l'animation ; le client ne reçoit que le résultat (Notice).
-- - Achat : « tout calculer sur une COPIE (pitié, objet), puis TryDebit("Chest"), puis écrire » sans yield ; filet :
--   EconomyService.IssuePurchaseRefundPayer("Chest") si l'écriture échoue après le débit.
-- - Stock de coffres gagnés : "Pine" dans `collection.chests` (v8, inchangé) ; "Alpine", "Summit", "Glow" dans le
--   champ v16 `chestStock` (Utilities/LiveSave). Ouverture d'un coffre du stock : Remote ChestOpenKind(kind).

local Alpha = require(script.Parent.Alpha)

export type CosmeticRarity = Alpha.CosmeticRarity

-- Genre de coffre (publié au client et clé de la Config : ne jamais renommer). "Glow" : coffre de l'aurore (DEC-091,
-- identifiant choisi par le créateur ; nom affiché « coffre de l'aurore »).
export type ChestKind = "Pine" | "Alpine" | "Summit" | "Glow"

-- Chances d'un coffre en dix-millièmes ENTIERS (somme = 10 000), par rareté. Une rareté absente = 0.
export type ChestOdds = { [CosmeticRarity]: number }

-- Garantie (pitié) : au `nth`-ième coffre de CE genre sans la rareté `floor` ou mieux, la rareté est tirée parmi les
-- raretés >= floor (chances relatives) ; le compteur repart à 0 dès que floor ou mieux sort (ECONOMIE_BOUTIQUE_V2 §2.4).
export type PityRule = { floor: CosmeticRarity, nth: number }

-- Mise en vente (le coffre peut être REÇU avant) : skiers = N-ième client (stats.skiersWelcomed) ; hotelDone = hôtel
-- fini (V1Rules). Les deux conditions sont cumulées (0 / false = sans condition).
export type ChestUnlock = { skiers: number, hotelDone: boolean }

-- Genre de coffre (Config/EconomyShop.Chests, ordre ChestKindList). price : CENTIMES entiers > 0.
export type ChestSpec = {
	kind: ChestKind,
	price: number,
	unlock: ChestUnlock,
	odds: ChestOdds,
	pity: { PityRule }, -- ordre croissant de nth et de floor ; 2 règles au plus
}

-- Champ v16 `chestPity` (propriétaire prévu : ChestService) : un compteur par règle de pitié, dans l'ordre des genres
-- (ChestKindList) puis des règles (7 compteurs au lancement). Entiers 0..Limits.SchemaMaxChestPity.
export type ChestPity = { number }

-- Champ v16 `chestStock` : coffres gagnés non ouverts des genres StockKinds ("Alpine", "Summit", "Glow"), même
-- ordre. Entiers 0..Limits.SchemaMaxChests. Les coffres en pin restent dans `collection.chests`.
export type ChestStock = { number }

-- Catégorie d'un objet (pages d'album par catégorie, ECONOMIE_BOUTIQUE_V2 §2.1, §3.3). Identifiants publiés.
export type CatalogCategory = "Decor" | "Facade" | "Outfit" | "Skis" | "Effect" | "Sign"

-- Objet du catalogue de collection (Config/EconomyShop.Items, fourni par l'Art). id : Utilities/AlphaSave.IsCatalogId
-- (<= 16 caractères, SAUVEGARDÉ dans collection.owned : ne jamais renommer). base : identifiant de l'objet GRATUIT
-- dont c'est l'apparence (même effet, DEC-087).
export type CatalogItem = {
	id: string,
	rarity: CosmeticRarity,
	category: CatalogCategory,
	base: string,
}

-- Résultat d'un tirage (ChestRules.Draw, lot G3) : calculé sur une COPIE de la pitié ; appliqué seulement après le
-- débit (achat) ou le retrait du stock (coffre gagné).
export type ChestDraw = {
	kind: ChestKind,
	rarity: CosmeticRarity,
	item: string,
	duplicate: boolean, -- objet déjà possédé : converti en éclats
	shards: number, -- éclats gagnés (0 si nouvel objet)
	pity: boolean, -- la garantie a choisi la rareté
	nextPity: ChestPity, -- compteurs après ce tirage (à écrire après le débit)
}

-- Refus (ActionResult.error) : "NotLoaded", "Unavailable" (drapeau éteint ou Config incomplète), "Invalid" (genre
-- inconnu), "Locked" (genre pas encore en vente : ChestUnlock), "NoStock" (aucun coffre de ce genre en stock),
-- "Funds", "Cap" (éclats ou stock au plafond du format).
export type ChestRefusal = "NotLoaded" | "Unavailable" | "Invalid" | "Locked" | "NoStock" | "Funds" | "Cap"

-- Atelier (ShardCraft) : refus "Owned" (déjà possédé), "Points" (éclats insuffisants), "Invalid" (objet inconnu ou
-- exclusif), "Unavailable".
export type CraftRefusal = "NotLoaded" | "Unavailable" | "Invalid" | "Owned" | "Points"

local CHEST_KINDS: { [string]: boolean } = table.freeze({ Pine = true, Alpine = true, Summit = true, Glow = true })
-- Ordre d'affichage (du moins cher au plus cher) et ordre de la Config.
local CHEST_KIND_LIST: { ChestKind } = table.freeze({ "Pine", "Alpine", "Summit", "Glow" } :: { ChestKind })
-- Genres rangés dans `chestStock` (le pin reste dans collection.chests).
local STOCK_KINDS: { ChestKind } = table.freeze({ "Alpine", "Summit", "Glow" } :: { ChestKind })
local CATEGORY_LIST: { CatalogCategory } =
	table.freeze({ "Decor", "Facade", "Outfit", "Skis", "Effect", "Sign" } :: { CatalogCategory })
local CATEGORIES: { [string]: boolean } = {}
for _, category in CATEGORY_LIST do
	CATEGORIES[category] = true
end
table.freeze(CATEGORIES)
local ODDS_TOTAL = 10_000
local MAX_PITY_RULES_PER_CHEST = 2

return table.freeze({
	ChestKinds = CHEST_KINDS,
	ChestKindList = CHEST_KIND_LIST,
	StockKinds = STOCK_KINDS,
	CategoryList = CATEGORY_LIST,
	Categories = CATEGORIES,
	OddsTotal = ODDS_TOTAL,
	MaxPityRulesPerChest = MAX_PITY_RULES_PER_CHEST,
})
