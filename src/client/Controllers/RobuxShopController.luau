--!strict
-- RobuxShopController : côté client de la boutique Robux du lancement (vue-modèle des offres pour l'écran de l'ui-ux, intention d'achat, événements dont la mise en scène du pack, tag de chat VIP) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Contrat (Types/RobuxShop, à lire avec lui) :
--   RobuxShopController.GetView(): RobuxShop.ShopView
--       { enabled, offers = { { id: "Pack"|"Vip"|"X2", kind: "Product"|"GamePass", owned: boolean, available: boolean,
--         priceRobux: number?, endsAt: number? } }, packStatus, packBoostLeft, packBoostActive }
--       - offers : seulement les offres dont l'identifiant Roblox existe (Config/Monetization, 0 = masquée), dans
--         l'ordre de la Config ; vide si la boutique est éteinte pour ce joueur.
--       - priceRobux : prix lu par le SERVEUR avec GetProductInfo ; nil tant qu'il n'est pas connu (ne rien inventer).
--       - endsAt (pack) : fin de la fenêtre de 7 jours (DEC-135) en temps SERVEUR (os.time) : compte à rebours =
--         endsAt - Workspace:GetServerTimeNow() (temps réel, jamais un temps de jeu : DEC-101).
--   RobuxShopController.onChanged : Signal<()>  -- relire GetView() (regroupé : au plus un signal par image)
--   RobuxShopController.Buy(offerId): boolean   -- INTENTION « ouvre-moi l'achat de X » ; false si l'offre n'est pas
--       disponible d'après la vue (le serveur revérifie tout et ouvre lui-même la fenêtre Roblox ; réponse
--       ActionResult action = "RobuxShopBuy")
--   RobuxShopController.PackCelebration : Signal<RobuxShop.PackCelebration>  -- l'UI joue la mise en scène du pack
--       (DEC-107 : Steve accueille, pluie de pièces sur le solde, confettis, la motoneige arrive, son de victoire ;
--       respecter « réduire les mouvements »). Émis quand l'argent et le ×2 sont VERSÉS.
--   RobuxShopController.Event : Signal<RobuxShop.ShopEvent>  -- tous les événements (PackDeferred, X2Converted,
--       PurchaseClosed, PassOwned, PackCelebration)
-- L'écran lui-même (cartes, minuteur, textes) est fait par l'ui-ux (src/client/UI) ; ce contrôleur n'affiche rien,
-- sauf le tag « VIP » doré devant les messages de chat des joueurs VIP (TextChatService, attribut RobuxVip répliqué).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Monetization = require(Config:WaitForChild("Monetization"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local RobuxShop = require(Types:WaitForChild("RobuxShop"))
local Signal = require(Utilities:WaitForChild("Signal"))

type OfferId = RobuxShop.OfferId
type OfferView = RobuxShop.OfferView
type ShopView = RobuxShop.ShopView

local ATTR = ClientContract.PlayerAttributes
local PRICE_ATTRS: { [OfferId]: string } = {
	Pack = ATTR.RobuxPricePack,
	Vip = ATTR.RobuxPriceVip,
	X2 = ATTR.RobuxPriceX2,
}
local WATCHED = {
	ATTR.RobuxShopOn,
	ATTR.RobuxVip,
	ATTR.RobuxX2,
	ATTR.PackState,
	ATTR.PackEndsAt,
	ATTR.PackX2Left,
	ATTR.PackX2Active,
	ATTR.RobuxPricePack,
	ATTR.RobuxPriceVip,
	ATTR.RobuxPriceX2,
}

local RobuxShopController = {}

RobuxShopController.onChanged = Signal.new() :: Signal.Signal<>
RobuxShopController.PackCelebration = Signal.new() :: Signal.Signal<RobuxShop.PackCelebration>
RobuxShopController.Event = Signal.new() :: Signal.Signal<RobuxShop.ShopEvent>

local localPlayer = Players.LocalPlayer
local changeQueued = false

local function attr(name: string): any
	return localPlayer:GetAttribute(name)
end

local function queueChanged()
	if changeQueued then
		return
	end
	changeQueued = true
	task.defer(function()
		changeQueued = false
		RobuxShopController.onChanged:Fire()
	end)
end

local function packStatus(): RobuxShop.PackStatus
	local value = attr(ATTR.PackState)
	if value == "Offered" or value == "Expired" or value == "Bought" then
		return value
	end
	return "Hidden"
end

function RobuxShopController.GetView(): ShopView
	local enabled = attr(ATTR.RobuxShopOn) == true
	local offers: { OfferView } = {}
	local status = packStatus()
	if enabled then
		for _, id in RobuxShop.OfferIds do
			local spec = Monetization.Offers[id]
			if spec.Id > 0 then
				local price = attr(PRICE_ATTRS[id])
				local owned: boolean
				local available: boolean
				local endsAt: number? = nil
				if id == "Pack" then
					owned = status == "Bought"
					available = status == "Offered"
					local ends = attr(ATTR.PackEndsAt)
					endsAt = if typeof(ends) == "number" and ends > 0 then ends else nil
				else
					owned = attr(if id == "Vip" then ATTR.RobuxVip else ATTR.RobuxX2) == true
					available = not owned
				end
				-- Le pack n'apparaît que proposé ou acheté (jamais avant le carnet, jamais après sa fenêtre).
				if id ~= "Pack" or status == "Offered" or status == "Bought" then
					table.insert(offers, {
						id = id,
						kind = spec.Kind,
						owned = owned,
						available = available,
						priceRobux = if typeof(price) == "number" and price > 0 then price else nil,
						endsAt = endsAt,
					})
				end
			end
		end
		table.sort(offers, function(a, b)
			return Monetization.Offers[a.id].Order < Monetization.Offers[b.id].Order
		end)
	end
	local left = attr(ATTR.PackX2Left)
	return {
		enabled = enabled,
		offers = offers,
		packStatus = status,
		packBoostLeft = if typeof(left) == "number" then left else 0,
		packBoostActive = attr(ATTR.PackX2Active) == true,
	}
end

function RobuxShopController.Buy(offerId: OfferId): boolean
	if RobuxShop.OfferSet[offerId] ~= true then
		return false
	end
	for _, offer in RobuxShopController.GetView().offers do
		if offer.id == offerId and offer.available then
			Net.FireServer(Network.Names.RobuxShopBuy, offerId)
			return true
		end
	end
	return false
end

-- Tag « VIP » doré devant les messages des joueurs VIP (DEC-101). Seulement avec le chat TextChatService ; ce rappel est
-- le seul OnIncomingMessage du jeu (aucun autre module ne le pose, vérifié le 2026-12-10).
local function installChatTag()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	local color = Monetization.Vip.ChatTagColor:ToHex()
	local tag = Monetization.Vip.ChatTag
	TextChatService.OnIncomingMessage = function(message: TextChatMessage): TextChatMessageProperties?
		local source = message.TextSource
		if source == nil then
			return nil
		end
		local speaker = Players:GetPlayerByUserId(source.UserId)
		if speaker == nil or speaker:GetAttribute(ATTR.RobuxVip) ~= true then
			return nil
		end
		local properties = Instance.new("TextChatMessageProperties")
		properties.PrefixText = `<font color="#{color}">[{tag}]</font> {message.PrefixText}`
		return properties
	end
end

function RobuxShopController.Init() end

function RobuxShopController.Start()
	for _, name in WATCHED do
		localPlayer:GetAttributeChangedSignal(name):Connect(queueChanged)
	end
	Net.OnClientEvent(Network.Names.RobuxShopEvent, function(event: unknown)
		if typeof(event) ~= "table" or typeof((event :: any).kind) ~= "string" then
			return
		end
		local shopEvent = event :: RobuxShop.ShopEvent
		RobuxShopController.Event:Fire(shopEvent)
		if (event :: any).kind == "PackCelebration" then
			RobuxShopController.PackCelebration:Fire(event :: any)
		end
		queueChanged()
	end)
	local ok, err = pcall(installChatTag)
	if not ok then
		warn(`[RobuxShop] Tag de chat VIP non installé : {err}`)
	end
	queueChanged()
end

return RobuxShopController
