--!strict
-- Monetization (Config) : boutique Robux du lancement (pack « Pionnier », pass VIP, pass ×2 argent) : identifiants des produits et des passes, contenu du pack, budget des multiplicateurs. Propriétaire : lead-luau-developer (forme) ; valeurs : game-economy-designer.
--
-- Décisions : DEC-101 (VIP, ×2, pack de bienvenue), DEC-107 (pack « Pionnier » validé 18:26 UTC ; produits créés par le
-- Studio avec l'accord du créateur ; prix lus par GetProductInfo), DEC-118 (boutique du lancement : pack, VIP, ×2 ;
-- « Plus de place » et véhicules exclusifs plus tard), DEC-134 et DEC-135 (2026-12-11, remplacent « aucune chance ni
-- coffre dans un produit Robux » de DEC-107) : coffres du Sommet (49 R$, 199 les 5), de l'Aurore (129 R$, 499 les 5) et
-- clé de glace (249 R$) vendus en Robux, mêmes chances, même garantie et même arène qu'un coffre gagné ; au plus 5
-- coffres Robux par jour dont 2 clés ; pack Pionnier 99 R$ offert 7 jours RÉELS (WindowHours = 168, validé par le
-- créateur le 2026-12-11) ; VIP 199 R$ ; Argent ×2 399 R$. Les coffres, payés comme gagnés, contiennent aussi des
-- bonus (DEC-135 point 5 : plus « cosmétique seulement ») ; contenu proposé dans docs/design/BONUS_COFFRES.md, codé
-- seulement après l'accord du créateur. Aucun boost ×3 à ×5 vendu ; aucun nouveau multiplicateur permanent (budget plein).
-- Valeurs : docs/design/COFFRES_V7.md §13 (ligne « Pack Pionnier »), §17 et §18, simulées par
-- tools/validation/economy_robux_shop_sim.py (sections P et B).
--
-- Règles de lecture :
-- - Un identifiant à 0 = offre MASQUÉE (produit pas encore créé par le Studio) : aucun appel à MarketplaceService, aucune
--   proposition, le minuteur de 7 jours du pack ne démarre pas.
-- - AUCUN prix en Robux ici : le prix affiché vient de MarketplaceService:GetProductInfoAsync (DEC-107).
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
	-- DEC-120 : motoneige « Pionnier » en version Divine (Config/Catalog.Exclusives : habillage "SkinSnowmob", exclusif
	-- au pack, jamais en coffre ni en vitrine), donnée dans le MÊME pas que l'achat : conduisible tout de suite.
	SledItemId: string,
	OfferFrom: "CARNET", -- l'offre apparaît à la fin du Réveil (carnet d'Émile, RenownTier.OwnsOpener "CARNET")
	WindowHours: number, -- fenêtre de l'offre, en heures RÉELLES (os.time du serveur), depuis la 1re proposition
	RefDivisor: number, -- CAP_MARGIN : recette de base = R_ref (radio et quartiers compris) / RefDivisor
}

export type BudgetSpec = {
	Permanent: number, -- produit maximal des facteurs PERMANENTS (pass ×2 × radio × VIP)
	TempGroupCap: number, -- plus fort des temporaires du groupe (Fête, ×2 du pack, boost gagné)
	TempSpendCap: number, -- produit affiche × soir
}

-- DEC-121 : sort d'un 2e reçu du pack (pack déjà acheté ; Roblox ne rembourse JAMAIS un produit non accordé) :
--   "Compensate" : reçu accordé, l'argent du pack (max(MinCents, RefMinutes de base), raison "Pack") est versé, anomalie ;
--   "Refuse"     : NotProcessedYet (Roblox renvoie le reçu à chaque session, le joueur ne reçoit rien).
export type DuplicatePackPolicy = "Compensate" | "Refuse"

export type MonetizationConfig = {
	Provisional: boolean,
	Offers: { Pack: OfferSpec, Vip: OfferSpec, X2: OfferSpec },
	Pack: PackSpec,
	X2: { Multiplier: number },
	Vip: { MoneyFactor: number, ChatTag: string, ChatTagColor: Color3 },
	Budget: BudgetSpec,
	ReceiptHistoryMax: number, -- reçus gardés dans la sauvegarde (les plus anciens sortent d'abord)
	DuplicatePackReceipt: DuplicatePackPolicy, -- DEC-121
	PromptTimeoutSeconds: number, -- une fenêtre d'achat sans réponse libère le joueur après ce délai
	-- Relecture QA M2 : après « acheté » dans la fenêtre Roblox, le pack reste VERROUILLÉ jusqu'au traitement de son reçu
	-- (au plus ce délai, filet si le reçu n'arrive pas dans cette session).
	PackReceiptWaitSeconds: number,
	PriceRefreshSeconds: number, -- prix relus par GetProductInfoAsync au plus toutes les ... secondes
	-- Relecture QA M4 : UserOwnsGamePassAsync en échec : nouvel essai après OwnershipRetrySeconds × 2^(n-1), au plus
	-- OwnershipRetryMaxSeconds, SANS fin tant que la possession est inconnue et que le joueur est là ; journal toutes
	-- les OwnershipWarnEvery tentatives ratées.
	OwnershipRetrySeconds: number,
	OwnershipRetryMaxSeconds: number,
	OwnershipWarnEvery: number,
	-- Relecture QA M3 : le règlement hors ligne attend que la possession du pass ×2 soit connue, au plus ce délai.
	OfflinePassWaitSeconds: number,
	-- Relecture QA m7 : ×2 du pack en cours : sauvegarde demandée (MarkDirty) toutes les ... secondes consommées.
	BoostSaveEverySeconds: number,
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
		-- DEC-161 point 3 et (suite) point 2 (SORTIE_ALLEGEE §2, §6 point 7) : à la sortie, s'ajoutent SEULEMENT Summit1
		-- (49 R$), Summit5 (199 R$) et IceKey1 (249 R$), quand les coffres Robux sont codés (avec ReceiptHistoryMax >= 20,
		-- ci-dessous). Jamais Glow1, Glow5 ni Season à la sortie (coffre de l'aurore en Robux : mise à jour 1 ; pass de
		-- saison : saison 1).
	},
	-- COFFRES_V7 §13 / §17.1 : Pack = { RefMinutes = 20, MinCents = 50_000, BoostMult = 2, BoostPlayMinutes = 30,
	-- PassCompMinutes = 30, Thermos = 3, OfferFrom = "CARNET", WindowHours = 24 } ; CAP_MARGIN = 1,5.
	-- DEC-135 (validé par le créateur le 2026-12-11) : fenêtre du pack 24 h -> 7 jours réels (WindowHours = 168).
	Pack = {
		RefMinutes = 20,
		MinCents = 50_000,
		BoostMult = 2,
		BoostPlayMinutes = 30,
		PassCompMinutes = 30,
		Thermos = 3,
		ThermosItemId = "PotionSpeed",
		SledItemId = "SnowmobPioneer",
		OfferFrom = "CARNET" :: "CARNET",
		WindowHours = 168,
		RefDivisor = 1.5,
	},
	-- DEC-107 D : ×2 argent permanent (facteur PERMANENT, dans R_ref).
	X2 = { Multiplier = 2 },
	-- DEC-101 : titre doré, tag de chat, belvédère ; AUCUN effet d'argent (facteur 1, COFFRES_V7 §18).
	Vip = { MoneyFactor = 1, ChatTag = "VIP", ChatTagColor = Color3.fromRGB(242, 193, 78) },
	-- COFFRES_V7 §18 : budget plein (2 × 1,10 × 1 = 2,20) ; groupe des temporaires ≤ MaxMultiplier (×5) ; dépense ≤ ×1,44.
	Budget = { Permanent = 2.20, TempGroupCap = 5, TempSpendCap = 1.44 },
	-- Relecture QA M5 : 4 reçus ; pire cas mesuré par SaveV8.spec. Relecture QA SAV-08 (2026-12-11) : Roblox RENVOIE un
	-- reçu accordé dont la réponse PurchaseGranted s'est perdue ; un reçu sorti de l'historique serait alors refusé par
	-- le pack (« Owned », jamais accordé deux fois). Suffisant pour un pack unique ; À PASSER À 20 OU PLUS avant tout
	-- produit achetable plusieurs fois (coffres en Robux, DEC-134), après mesure du pire cas de la sauvegarde.
	ReceiptHistoryMax = 4,
	DuplicatePackReceipt = "Compensate" :: DuplicatePackPolicy, -- validé par le créateur (DEC-121)
	PromptTimeoutSeconds = 90,
	PackReceiptWaitSeconds = 300,
	PriceRefreshSeconds = 600,
	OwnershipRetrySeconds = 30,
	OwnershipRetryMaxSeconds = 300,
	OwnershipWarnEvery = 10,
	OfflinePassWaitSeconds = 10,
	BoostSaveEverySeconds = 30,
})

return Monetization
