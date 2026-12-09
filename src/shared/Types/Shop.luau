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

-- Composition d'un emplacement (Config/EconomyShop.Shop.Slots) : raretés possibles ; offer = offre du jour à
-- -OfferDiscountPercent (v7, COFFRES_V7 §6 : une offre Légendaire ET une offre Mythique chaque jour, rareté de l'emplacement).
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

-- Clé d'une page d'album : "r:<rareté>" (page de rareté) ou "c:<catégorie>" (page de catégorie).
export type AlbumPageKey = string

-- ORDRE FIGÉ des pages d'album (N pages, AJOUT À LA FIN seulement ; catégories du 2026-12-09) : la position est
-- l'identifiant SAUVEGARDÉ (bit position - 1 de `shop.album`). Les 12 premières pages sont celles du lot G1 (DEC-089) ;
-- la 10e s'appelait « Skis » et devient « Glisse » ("Ride") SANS changer de bit ; la 13e (« Objets à utiliser ») est
-- ajoutée à la fin ; liste v6 : 17 pages (bit 11 remappé, §17.13) ; liste v7 : 24 pages (bit 8 remappé, COFFRES_V7 §1.4). Config/EconomyShop.Album suit cet ordre (CollectionV6.spec) ; la récompense de
-- chaque page reste une valeur de l'économie. Ajouter une page = l'ajouter À LA FIN ici et dans la Config.
local ALBUM_ORDER: { AlbumPageKey } = table.freeze({
	"r:Common", -- bit 0
	"r:Rare", -- bit 1
	"r:Epic", -- bit 2
	"r:Legendary", -- bit 3
	"r:Mythic", -- bit 4
	"r:Divine", -- bit 5
	"c:Decor", -- bit 6
	"c:Facade", -- bit 7
	"c:Impact", -- bit 8 (v7 : ancienne page « Tenues », jamais récupérée ; bit effacé par la migration v23 / v24)
	"c:Ride", -- bit 9 (ancienne page « Skis », même bit)
	"c:Effect", -- bit 10
	"c:Companion", -- bit 11 (liste v6 ; ancienne page « Enseignes », jamais récupérée : drapeau Shop éteint)
	"c:Gadget", -- bit 12 (« Objets à utiliser »)
	"c:Monument", -- bit 13 (liste v6)
	"c:Emote", -- bit 14
	"c:Title", -- bit 15
	"c:Trinket", -- bit 16 (« Petits plaisirs »)
	"c:Skin", -- bit 17 (v7 : habillages d'installations)
	"c:Aura", -- bit 18
	"c:Frame", -- bit 19 (cadres de nom)
	"c:RideSkin", -- bit 20 (habillages de glisse)
	"c:Potion", -- bit 21
	"c:Gear", -- bit 22
	"c:Equipment", -- bit 23 (matériel de station)
	-- Pages suivantes : ici, bits 24 à 29 (LiveSave.AlbumBitsMax = 30 pages).
})

-- Clé d'une page de la Config (nil si la page n'a ni rareté ni catégorie).
local function albumPageKey(page: AlbumPage): AlbumPageKey?
	if page.rarity ~= nil then
		return `r:{page.rarity}`
	elseif page.category ~= nil then
		return `c:{page.category}`
	end
	return nil
end

return table.freeze({
	AlbumOrder = ALBUM_ORDER,
	AlbumPageCount = #ALBUM_ORDER, -- 24 (liste v7)
	AlbumPageKey = albumPageKey,
})
