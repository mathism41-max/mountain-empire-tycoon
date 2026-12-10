--!strict
-- Monetization (Config) : boutique Robux du lancement (pack « Pionnier », pass VIP, pass ×2 argent) : identifiants des produits et des passes, contenu du pack, budget des multiplicateurs. Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.
--
-- Décisions : DEC-101 (VIP, ×2, pack de bienvenue 24 h réelles), DEC-107 (pack « Pionnier » validé 18:26 UTC ; produits
-- créés par le Studio avec l'accord du créateur ; prix lus par GetProductInfo ; aucune chance ni coffre dans un produit
-- Robux), DEC-118 (boutique du lancement : pack, VIP, ×2 ; « Plus de place » et véhicules exclusifs plus tard).
-- Valeurs : docs/design/COFFRES_V7.md §13 (ligne « Pack Pionnier »), §17 et §18, simulées par
-- tools/validation/economy_robux_shop_sim.py (sections P et B).
--
-- Règles de lecture :
-- - Un identifiant à 0 = offre MASQUÉE (produit pas encore créé par le Studio) : aucun appel à MarketplaceService, aucune
--   proposition, le minuteur de 24 h du pack ne démarre pas.
-- - AUCUN prix en Robux ici : le prix affiché vient de MarketplaceService:GetProductInfo (DEC-107).
-- - Drapeau : Config/Features.RobuxShop. Éteint = aucune offre, aucun effet (ni ×2, ni VIP, ni pack), aucune écriture.
-- Service : Services/RobuxShopService ; règles pures : Utilities/RobuxShopRules ; contrat client : Types/RobuxShop.

export type OfferKind = "Product" | "GamePass"

export type OfferSpec = {
	Kind: OfferKind, -- "Product" = produit de développeur (ProcessReceipt) ; "GamePass" = pass (UserOwnsGamePassAsync)
	Id: number, -- identifiant Roblox ; 0 = offre masquée
	Analytics: string, -- produit de l'entonnoir RobuxShop (Config/Analytics.ShopProducts)
	Order: number, -- ordre d'affichage (vue-modèle du client)
}

export type PackSpec = {
	RefMinutes: number, -- minutes de recette de BASE versées d'un coup
	MinCents: number, -- plancher du versement (centimes)
	BoostMult: number, -- ×2 argent du pack (groupe des TEMPORAIRES : le plus fort s'applique, les autres attendent)
	BoostPlayMinutes: number, -- durée du ×2, en minutes de jeu EN LIGNE (le minuteur ne tourne pas hors ligne)
	PassCompMinutes: number, -- propriétaire du pass ×2 : ces minutes de ×2 deviennent des minutes de recette en €
	Thermos: number, -- charges de thermos de vitesse (vitesse seulement, aucun effet d'argent)
	ThermosItemId: string, -- identifiant du catalogue (Config/Catalog) du thermos
	OfferFrom: "CARNET", -- l'offre apparaît à la fin du Réveil (carnet d'Émile, RenownTier.OwnsOpener "CARNET")
	WindowHours: number, -- fenêtre de l'offre, en heures RÉELLES (os.time du serveur), depuis la 1re proposition
	RefDivisor: number, -- CAP_MARGIN : recette de base = R_ref (radio et quartiers compris) / RefDivisor
}

export type BudgetSpec = {
	Permanent: number, -- produit maximal des facteurs PERMANENTS (pass ×2 × radio × VIP)
	TempGroupCap: number, -- plus fort des temporaires du groupe (Fête, ×2 du pack, boost gagné)
	TempSpendCap: number, -- produit affiche × soir
}

export type MonetizationConfig = {
	Provisional: boolean,
	Offers: { Pack: OfferSpec, Vip: OfferSpec, X2: OfferSpec },
	Pack: PackSpec,
	X2: { Multiplier: number },
	Vip: { MoneyFactor: number, ChatTag: string, ChatTagColor: Color3 },
	Budget: BudgetSpec,
	ReceiptHistoryMax: number, -- reçus gardés dans la sauvegarde (les plus anciens sortent d'abord)
	PromptTimeoutSeconds: number, -- une fenêtre d'achat sans réponse libère le joueur après ce délai
	PriceRefreshSeconds: number, -- prix relus par GetProductInfo au plus toutes les ... secondes
	OwnershipRetrySeconds: number, -- UserOwnsGamePassAsync en échec : nouvel essai après ce délai
	OwnershipMaxRetries: number,
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local Monetization: MonetizationConfig = deepFreeze({
	-- Identifiants à 0 tant que le Studio n'a pas créé les produits (accord du créateur pour chacun : nom, prix, image).
	Provisional = true,
	Offers = {
		Pack = { Kind = "Product" :: OfferKind, Id = 0, Analytics = "PackPioneer", Order = 1 },
		Vip = { Kind = "GamePass" :: OfferKind, Id = 0, Analytics = "Vip", Order = 2 },
		X2 = { Kind = "GamePass" :: OfferKind, Id = 0, Analytics = "Money2x", Order = 3 },
	},
	-- COFFRES_V7 §13 / §17.1 : Pack = { RefMinutes = 20, MinCents = 50_000, BoostMult = 2, BoostPlayMinutes = 30,
	-- PassCompMinutes = 30, Thermos = 3, OfferFrom = "CARNET", WindowHours = 24 } ; CAP_MARGIN = 1,5.
	Pack = {
		RefMinutes = 20,
		MinCents = 50_000,
		BoostMult = 2,
		BoostPlayMinutes = 30,
		PassCompMinutes = 30,
		Thermos = 3,
		ThermosItemId = "PotionSpeed",
		OfferFrom = "CARNET" :: "CARNET",
		WindowHours = 24,
		RefDivisor = 1.5,
	},
	-- DEC-107 D : ×2 argent permanent (facteur PERMANENT, dans R_ref).
	X2 = { Multiplier = 2 },
	-- DEC-101 : titre doré, tag de chat, belvédère ; AUCUN effet d'argent (facteur 1, COFFRES_V7 §18).
	Vip = { MoneyFactor = 1, ChatTag = "VIP", ChatTagColor = Color3.fromRGB(242, 193, 78) },
	-- COFFRES_V7 §18 : budget plein (2 × 1,10 × 1 = 2,20) ; groupe des temporaires ≤ MaxMultiplier (×5) ; dépense ≤ ×1,44.
	Budget = { Permanent = 2.20, TempGroupCap = 5, TempSpendCap = 1.44 },
	ReceiptHistoryMax = 32,
	PromptTimeoutSeconds = 90,
	PriceRefreshSeconds = 600,
	OwnershipRetrySeconds = 30,
	OwnershipMaxRetries = 10,
})

return Monetization
