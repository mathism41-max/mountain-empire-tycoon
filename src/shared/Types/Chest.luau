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

-- Catégorie d'un objet (pages d'album par catégorie, ECONOMIE_BOUTIQUE_V2 §2.1, §3.3, §16.6.2). Identifiants publiés.
-- Contrats génériques (2026-12-09 ; la liste v5 des objets a été refusée par le créateur, seules les catégories restent) :
-- - "Ride" (« Glisse ») remplace "Skis" : apparences des skis et de la motoneige du joueur (présente au lancement,
--   décision du créateur du 2026-12-09), quelle que soit leur rareté. Renommage SANS risque pour la sauvegarde : le nom de catégorie n'est jamais sauvegardé (l'album garde
--   l'INDICE de sa page, bit index - 1 de `shop.album` ; la page « Glisse » reste la 10e, à la place de « Skis » ;
--   collection.owned garde des identifiants d'objets). Vérifié le 2026-12-09 : aucun profil, aucun attribut, aucune
--   Remote ne porte "Skis" comme catégorie (Config/EconomyShop.Items est vide, drapeaux Chests et Shop éteints).
-- - "Gadget" (« Objets à utiliser », nouvelle) : objets qu'on utilise (ex. lance-boules de neige, §16.5.6).
--   Page d'album n° 13, ajoutée À LA FIN (Types/Shop.AlbumOrder).
export type CatalogCategory = "Decor" | "Facade" | "Outfit" | "Ride" | "Effect" | "Sign" | "Gadget"

-- Objet du catalogue de collection (Config/EconomyShop.Items, fourni par l'Art). id : Utilities/AlphaSave.IsCatalogId
-- (<= 16 caractères, SAUVEGARDÉ dans collection.owned : ne jamais renommer). base : identifiant de l'objet GRATUIT
-- dont c'est l'apparence (même effet, DEC-087).
export type CatalogItem = {
	id: string,
	rarity: CosmeticRarity,
	category: CatalogCategory,
	base: string,
}

-- Base GRATUITE d'un objet de collection (DEC-087 : aucun objet de coffre sans équivalent gratuit). CONTRAT seulement :
-- aucune donnée tant que la liste des objets n'est pas refaite (liste v5 refusée le 2026-12-09). Le prix et les points de beauté d'une base de décor
-- sont des valeurs de l'économie (Config/Economy*, à simuler) : absents ici tant qu'ils ne sont pas fixés.
-- kind : "Decor" (posé dans la station, emprise et famille de beauté), "Action" (objet à utiliser : boule à la main,
-- cloche), "Effect" (effet du joueur : gerbe, réception), "Vehicle" (véhicule du joueur).
-- available = false : base pas encore jouable (un objet de coffre ne devrait pas reposer dessus).
export type BaseKind = "Decor" | "Action" | "Effect" | "Vehicle"
export type CollectionBase = {
	id: string, -- <= 16 caractères (Utilities/AlphaSave.IsCatalogId) ; une base posée peut devenir un genre sauvegardé
	kind: BaseKind,
	available: boolean,
	family: string?, -- "Decor" : famille de beauté (Config/Economy.Beauty.FamilyNames)
	footprint: Vector2?, -- "Decor" : emprise en studs (X, Z) ; un objet de coffre garde l'emprise de sa base (DEC-087)
	fallbackHeight: number?, -- "Decor" : hauteur de la boîte de repli (studs)
	model: string?, -- "<Dossier>/<Nom>" sous ReplicatedStorage.MET_Assets, si un modèle de l'Art existe déjà
	source: string, -- référence du document qui la décrit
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
-- Ordre des pages de catégorie de l'album (Types/Shop.AlbumOrder) : ne jamais réordonner, ajouter à la fin.
local CATEGORY_LIST: { CatalogCategory } =
	table.freeze({ "Decor", "Facade", "Outfit", "Ride", "Effect", "Sign", "Gadget" } :: { CatalogCategory })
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
