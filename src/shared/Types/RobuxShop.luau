--!strict
-- RobuxShop (types) : contrat de la boutique Robux du lancement (offres, vue-modèle du client, événements, état du pack dans la sauvegarde). Propriétaire : lead-luau-developer.
--
-- Décisions : DEC-101, DEC-107 (pack « Pionnier »), DEC-118 (boutique du lancement). Config : Config/Monetization.
-- Serveur : Services/RobuxShopService (+ Services/RobuxPasses) ; règles pures : Utilities/RobuxShopRules ;
-- client : Controllers/RobuxShopController (vue-modèle pour l'écran de l'ui-ux).
--
-- ===== Contrat client (Controllers/RobuxShopController) =====
--   RobuxShopController.GetView(): ShopView
--   RobuxShopController.onChanged : Signal<()>                -- relire GetView()
--   RobuxShopController.Buy(offerId: OfferId): boolean          -- envoie l'INTENTION « ouvrir l'achat de X » (false :
--                                                                -- offre absente, non disponible ou déjà possédée)
--   RobuxShopController.PackCelebration : Signal<PackCelebration> -- l'UI joue la mise en scène du pack (DEC-107)
--   RobuxShopController.Event : Signal<ShopEvent>              -- tous les événements (fenêtre fermée, prime en attente…)
-- Le client ne fournit JAMAIS de prix, de montant ni de résultat : il n'envoie que l'identifiant de l'offre ; le serveur
-- vérifie le drapeau, l'offre, la possession, la fenêtre du pack, puis ouvre lui-même la fenêtre d'achat Roblox.
--
-- ===== Réseau =====
--   RobuxShopBuy   (ToServer)  : (offerId: OfferId) ; réponse ActionResult { action = "RobuxShopBuy", ok, error }
--                                error : "Unavailable" (drapeau, offre masquée, pack expiré) | "NotLoaded" | "Owned" |
--                                "Phase" (pack pas encore proposé : avant le carnet) | "Busy" (fenêtre d'achat ouverte)
--   RobuxShopEvent (ToClient)  : (event: ShopEvent)
-- État : attributs Player (Types/ClientContract.PlayerAttributes, écrits par le serveur seulement) :
--   RobuxShopOn, RobuxVip, RobuxX2, PackState, PackEndsAt, PackX2Left, PackX2Active, PioneerSign, PioneerSled, et les
--   prix RobuxPricePack / RobuxPriceVip / RobuxPriceX2 (0 = inconnu).
-- Pass VIP au lancement (DEC-121) : titre doré au-dessus du joueur + tag « VIP » dans le chat ; belvédère en MaJ 1.
--   Source unique : l'attribut Player « RobuxVip » (true = pass possédé, nil = boutique éteinte pour ce joueur ou profil
--   non chargé), écrit par le SERVEUR seulement (RobuxShopService.publish, d'après RobuxPasses), RÉPLIQUÉ À TOUS les
--   clients (attribut de l'objet Player). Le client de CHAQUE joueur dessine le titre doré au-dessus des personnages
--   des joueurs dont `RobuxVip == true` (écouter GetAttributeChangedSignal("RobuxVip") et CharacterAdded) ; texte et
--   couleur : Config/Monetization.Vip (ChatTag, ChatTagColor). Aucune Remote, aucune valeur venant du client.

export type OfferId = "Pack" | "Vip" | "X2"
export type OfferKind = "Product" | "GamePass"

-- État du pack « Pionnier » pour le joueur (attribut PackState).
--   Hidden  : pas encore proposé (avant le carnet, drapeau éteint ou produit pas créé)
--   Offered : proposé, fenêtre de 7 jours réels en cours (PackEndsAt ; DEC-135)
--   Expired : fenêtre passée sans achat (ne revient jamais)
--   Bought  : acheté (une seule fois par joueur)
export type PackStatus = "Hidden" | "Offered" | "Expired" | "Bought"

-- Une offre de la vue-modèle.
export type OfferView = {
	id: OfferId,
	kind: OfferKind,
	owned: boolean, -- pass possédé, ou pack déjà acheté
	available: boolean, -- achetable maintenant (Buy acceptera l'intention)
	priceRobux: number?, -- prix lu par GetProductInfo (nil tant qu'il n'est pas connu : ne rien inventer)
	endsAt: number?, -- pack seulement : fin de la fenêtre (os.time() du SERVEUR ; comparer à GetServerTimeNow())
}

export type ShopView = {
	enabled: boolean, -- drapeau RobuxShop actif pour ce joueur (sinon offers est vide)
	offers: { OfferView }, -- offres visibles (identifiant Roblox non nul), dans l'ordre de Config/Monetization
	packStatus: PackStatus,
	packBoostLeft: number, -- secondes de ×2 du pack restantes (temps EN LIGNE)
	packBoostActive: boolean, -- le ×2 du pack s'applique en ce moment (false : il attend un temporaire plus fort)
}

-- Mise en scène du pack (DEC-107 : Steve accueille, pluie de pièces, confettis, la motoneige arrive, son de victoire).
-- Envoyée quand l'argent et le ×2 sont VERSÉS (à l'achat, ou au carnet si l'achat a eu lieu avant).
export type PackCelebration = {
	kind: "PackCelebration",
	cents: number, -- centimes versés (prime du pack, compensation du pass ×2 comprise)
	boostSeconds: number, -- secondes de ×2 données (0 pour un propriétaire du pass ×2 : converties en €)
	thermos: number, -- charges de thermos données maintenant
	sled: boolean, -- motoneige « Pionnier » dans l'inventaire
	sign: boolean, -- enseigne dorée du guichet
	deferred: boolean, -- true : l'achat avait eu lieu avant le carnet (« Steve te remet ta prime »)
}

export type ShopEvent =
	PackCelebration
	| { kind: "PackDeferred" } -- achat reçu avant le carnet : prime et ×2 attendent la fin de la visite
	| { kind: "X2Converted", cents: number, seconds: number } -- pass ×2 acheté pendant le ×2 du pack : reste en €
	| { kind: "PurchaseClosed", offer: OfferId, purchased: boolean } -- fenêtre d'achat Roblox fermée
	| { kind: "PassOwned", offer: OfferId } -- pass reconnu (achat ou première vérification)
	-- DEC-121 : 2e achat du pack (déjà possédé) : l'argent du pack est versé à la place (Roblox ne rembourse pas un
	-- produit non accordé). Texte proposé (ui-ux) : « Tu avais déjà le pack Pionnier : Steve te verse {cents} à la place. »
	| { kind: "PackDuplicateCredited", cents: number }

-- État du pack dans la sauvegarde (Utilities/RobuxShopRules.ReadPack / WritePack ; clés réservées « ~… » du champ
-- processedPurchases, voir docs/TechnicalArchitecture.md « Boutique Robux »). Horodatages : os.time() du serveur.
export type PackSave = {
	offeredAt: number, -- 1re proposition (début des 7 jours) ; 0 = jamais proposé
	boughtAt: number, -- achat (reçu accordé) ; 0 = pas acheté. > 0 : motoneige « Pionnier » et enseigne possédées
	deliveredAt: number, -- argent et ×2 versés ; 0 = pas encore (achat avant le carnet, ou pas acheté)
	boostLeft: number, -- secondes de ×2 du pack restantes (temps en ligne)
	thermosOwed: number, -- charges de thermos pas encore données (réserve de potions pleine)
}

export type ReceiptDecision = "Granted" | "NotProcessedYet"

local RobuxShop = {}

RobuxShop.OfferIds = table.freeze({ "Pack", "Vip", "X2" }) :: { OfferId }
RobuxShop.OfferSet = table.freeze({ Pack = true, Vip = true, X2 = true }) :: { [string]: boolean }

return table.freeze(RobuxShop)
