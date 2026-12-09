--!strict
-- Shop (types) : contrats de la boutique du jour (vitrine identique sur tous les serveurs) et de l'album de collection (DEC-089, lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/EconomyShop.Shop et .Album (ECONOMIE_BOUTIQUE_V2 §3). Règles : Utilities/ShopRules
-- (lot G4). Service prévu : Services/ShopService (lot G4, drapeau Config/Features.Shop). Plan : PLAN_INTEGRATION_V2 §4.
--
-- Règles (rappel) :
-- - Vitrine calculée par le serveur une fois par jour UTC (rotation garantie : chaque objet revient en
--   Config/EconomyShop.Shop.RotationMaxDays jours au plus), publiée par la Remote ToClient ShopShowcase ; jamais
--   calculée ni proposée par le client. Aucun compte à rebours, aucun message pressant (ECONOMIE_BOUTIQUE_V2 §3.1).
-- - Achat : intention = indice d'emplacement 1..SlotCount (Remote ShopBuy) ; prix relu dans la vitrine du serveur ;
--   « vérifier -> TryDebit("Shop") -> écrire » sans yield.
-- - Album : intention = indice ENTIER d'une page d'une liste fermée (Remote AlbumCollect), jamais une clé texte ;
--   récompense = coffres en stock et éclats, JAMAIS d'argent (§3.3) ; page marquée AVANT de donner.

local Alpha = require(script.Parent.Alpha)
local Chest = require(script.Parent.Chest)

export type CosmeticRarity = Alpha.CosmeticRarity

-- Emplacement de la vitrine du jour (calcul serveur, ShopRules.Showcase). price : CENTIMES entiers > 0 (remise
-- comprise) ; basePrice : prix sans remise ; offer : offre du jour (remise affichée, aucun minuteur).
export type ShopSlot = {
	index: number, -- 1..Config/EconomyShop.Shop.SlotCount
	item: string, -- identifiant du catalogue (Config/EconomyShop.Items)
	rarity: CosmeticRarity,
	basePrice: number,
	price: number,
	discountPct: number, -- 0 ou Config/EconomyShop.Shop.OfferDiscountPercent
	offer: boolean,
}

-- Vitrine du jour (charge de la Remote ShopShowcase). day : jour UTC (os.time() // 86 400).
export type Showcase = {
	day: number,
	slots: { ShopSlot },
}

-- Composition d'un emplacement (Config/EconomyShop.Shop.Slots) : raretés possibles ; offer = offre du jour (rareté
-- OfferRarity, ou SundayOfferRarity les jours UTC de MythicOfferWeekdays : dimanche et mercredi, DEC-096).
export type SlotSpec = { rarities: { CosmeticRarity }, offer: boolean }

-- Page d'album (Config/EconomyShop.Album ; l'indice dans la liste est l'identifiant SAUVEGARDÉ : bit index - 1 du
-- masque `shop.album` ; ne jamais réordonner, ajouter à la fin). Complète quand tous les objets du catalogue de la
-- rareté (ou de la catégorie) sont possédés. Récompense : coffres ajoutés au stock, éclats, cadre doré (cosmétique).
export type AlbumPage = {
	rarity: CosmeticRarity?, -- page d'une rareté…
	category: Chest.CatalogCategory?, -- …ou d'une catégorie (exactement un des deux)
	chests: { [Chest.ChestKind]: number },
	shards: number,
	frame: boolean, -- cadre doré de l'album (page de la rareté la plus haute)
}

-- Champ v16 `shop` (propriétaire prévu : ShopService). day : jour UTC des achats `bought` (remis à 0 au changement de
-- jour) ; bought : bits des emplacements achetés ce jour (bit index - 1) ; album : bits des pages récupérées.
export type ShopData = {
	day: number,
	bought: number,
	album: number,
}

-- Refus (ActionResult.error) : "NotLoaded", "Unavailable" (drapeau éteint ou Config incomplète), "Locked" (boutique
-- pas encore ouverte), "Invalid" (indice hors vitrine ou hors album), "Owned" (emplacement déjà acheté, objet déjà
-- possédé, page déjà récupérée), "NotReady" (page incomplète), "Funds", "Cap" (stock ou éclats au plafond).
export type ShopRefusal = "NotLoaded" | "Unavailable" | "Locked" | "Invalid" | "Owned" | "NotReady" | "Funds" | "Cap"

return table.freeze({})
