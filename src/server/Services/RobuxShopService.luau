--!strict
-- RobuxShopService : boutique Robux du lancement (pack « Pionnier », pass VIP, pass ×2 argent) : ProcessReceipt idempotent, fenêtres d'achat ouvertes par le serveur, offre du pack 24 h réelles depuis le carnet, versement, ×2 du pack, enseigne dorée, prix lus par GetProductInfo. Propriétaire : lead-luau-developer.
--
-- Décisions : DEC-101, DEC-107 (pack validé 18:26 UTC ; aucune chance ni coffre en Robux ; prix par GetProductInfo),
-- DEC-118 (boutique du lancement). Valeurs : Config/Monetization (COFFRES_V7 §17, §18). Règles pures et tests :
-- Utilities/RobuxShopRules, tests/unit/RobuxShop.spec. Contrat client : Types/RobuxShop.
--
-- Garanties (skills roblox-security-review §1-§2, roblox-data) :
-- - DRAPEAU Config/Features.RobuxShop (dérogation Studio MET_Debug « RobuxShopOn ») : éteint = Remote refusée
--   "Unavailable", ProcessReceipt renvoie NotProcessedYet (rien d'accordé, rien d'écrit : Roblox renverra le reçu),
--   aucun effet, aucun attribut.
-- - Le client n'envoie QUE l'intention RobuxShopBuy(offerId). Le serveur vérifie tout et ouvre lui-même la fenêtre
--   Roblox (PromptProductPurchase / PromptGamePassPurchase). Aucun prix, montant ni identifiant Roblox ne vient du client.
-- - ProcessReceipt défini UNE fois, ici (MarketplaceService.ProcessReceipt). Idempotent (RobuxShopRules.ProcessReceipt) :
--   PurchaseId inscrit dans profile.Data.processedPurchases dans le MÊME pas synchrone que l'attribution, puis
--   PlayerDataService.SaveAsync ; PurchaseGranted seulement après une écriture confirmée ; NotProcessedYet si le profil
--   n'est pas chargé, si le drapeau est éteint ou si l'écriture échoue. Jamais de double crédit, jamais de crédit perdu.
-- - Pack « Pionnier » : une seule fois par joueur (MarkBought) ; proposé à partir du carnet d'Émile, pendant 24 h
--   RÉELLES (os.time du serveur) depuis la 1re proposition, minuteur gardé dans la sauvegarde ; un reçu arrivé après la
--   fin de la fenêtre est quand même accordé (le joueur a payé). Argent et ×2 versés AU CARNET (achat avant : ils
--   attendent, événement PackDeferred) et seulement quand la possession du pass ×2 est connue (jamais ×2 du pack ET
--   compensation). Argent par le payeur RÉSERVÉ "Pack" (EconomyService.IssuePackPayer) : état « versé » écrit AVANT le
--   crédit, défait si le crédit est refusé. Contenu : motoneige « Pionnier » (inventaire ; le drapeau Snowmobile n'est
--   PAS touché), enseigne dorée sur le guichet (pièces serveur, vues de tout le serveur), 3 thermos (ItemsV7Service).
-- - ×2 du pack : groupe des temporaires (BoostService.GetSpendMultiplier), minuteur EN LIGNE seulement, qui ATTEND
--   pendant un temporaire plus fort ou égal (RobuxShopRules.TickBoost).
-- - Pass ×2 acquis pendant le ×2 du pack : les secondes restantes deviennent de la recette de base en € (prorata,
--   RobuxShopRules.ConvertBoost), ×2 du pack arrêté.
-- - Passes : Services/RobuxPasses (UserOwnsGamePassAsync sous pcall, cache, PromptGamePassPurchaseFinished SERVEUR).
-- - Prix : GetProductInfo sous pcall, relu toutes les Monetization.PriceRefreshSeconds ; inconnu = 0 (rien affiché).
--
-- API publique (serveur) :
--   RobuxShopService.Register(commands, resolvePlayer, noPlayer) / Help   -- MET_Debug (Studio)
-- Remotes : RobuxShopBuy (ToServer), RobuxShopEvent (ToClient). Attributs Player : ClientContract (RobuxShopOn…).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Features = require(Shared.Config.Features)
local Monetization = require(Shared.Config.Monetization)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownTier = require(Shared.Utilities.RenownTier)
local RobuxShop = require(Shared.Types.RobuxShop)
local RobuxShopRules = require(Shared.Utilities.RobuxShopRules)
local SpendRules = require(Shared.Utilities.SpendRules)

local BoostService = require(script.Parent.BoostService)
local CounterService = require(script.Parent.CounterService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local ItemsV7Service = require(script.Parent.ItemsV7Service)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local RobuxPasses = require(script.Parent.RobuxPasses)
local TelemetryService = require(script.Parent.TelemetryService)

type OfferId = RobuxShop.OfferId
type PackSave = RobuxShop.PackSave
type ShopEvent = RobuxShop.ShopEvent
type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local PATTR = ClientContract.PlayerAttributes
local FEATURE: FeatureGate.Feature = "RobuxShop"
local SIGN_NAME = "PioneerSign"
local DELIVER_RETRY_SECONDS = 60
-- Versement plus de 30 s après l'achat : l'achat avait eu lieu avant le carnet (« Steve te remet ta prime »).
local DEFERRED_AFTER_SECONDS = 30
local PRICE_RETRY_SECONDS = 30

local PRICE_ATTRS: { [OfferId]: string } = {
	Pack = PATTR.RobuxPricePack,
	Vip = PATTR.RobuxPriceVip,
	X2 = PATTR.RobuxPriceX2,
}
local ALL_ATTRS = {
	PATTR.RobuxShopOn,
	PATTR.RobuxVip,
	PATTR.RobuxX2,
	PATTR.PackState,
	PATTR.PackEndsAt,
	PATTR.PackX2Left,
	PATTR.PackX2Active,
	PATTR.PioneerSign,
	PATTR.PioneerSled,
	PATTR.RobuxPricePack,
	PATTR.RobuxPriceVip,
	PATTR.RobuxPriceX2,
}

local RobuxShopService = {}

local payPack: ((Player, number) -> boolean)? = nil
-- Reçus inscrits en mémoire mais pas encore confirmés sur disque (par joueur, pour la session).
local pendingReceipts: { [Player]: { [string]: boolean } } = {}
local prompts: { [Player]: { offer: OfferId, at: number } } = {}
local lastDeliverAttempt: { [Player]: number } = {}
local prices: { [string]: number } = {}
local anomalies: { [string]: number } = {}
local warned: { [string]: boolean } = {}

local function recordAnomaly(kind: string, message: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
	if not warned[kind] then
		warned[kind] = true
		warn(`[RobuxShop] Anomalie "{kind}" : {message}`)
	end
end

local function isOn(player: Player): boolean
	return FeatureGate.IsOn(FEATURE, player)
end

local function anyOn(): boolean
	return Features.RobuxShop or FeatureGate.AnyOverride(FEATURE)
end

local function setAttr(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function fire(player: Player, event: ShopEvent)
	Net.FireClient(Network.Names.RobuxShopEvent, player, event)
end

local function visible(offer: OfferId): boolean
	return RobuxShopRules.OfferVisible(Monetization.Offers[offer].Id)
end

local function offerOfId(kind: RobuxShop.OfferKind, id: number): OfferId?
	if not RobuxShopRules.OfferVisible(id) then
		return nil
	end
	for _, offer in RobuxShop.OfferIds do
		local spec = Monetization.Offers[offer]
		if spec.Kind == kind and spec.Id == id then
			return offer
		end
	end
	return nil
end

local function carnetReached(data: any): boolean
	return RenownTier.OwnsOpener(data, Monetization.Pack.OfferFrom)
end

local function readPack(data: any): PackSave
	return RobuxShopRules.ReadPack(data.processedPurchases)
end

local function writePack(player: Player, data: any, pack: PackSave)
	RobuxShopRules.WritePack(data.processedPurchases, pack)
	PlayerDataService.MarkDirty(player)
end

-- Recette de BASE par minute (centimes) : R_ref du joueur (même référence que la garde earnRate et les pourboires) ×
-- radio seulement (jamais le pass ×2, le VIP, le soir, l'affiche ni un boost), divisée par RefDivisor (COFFRES_V7 §17.1).
local function baseCentsPerMinute(player: Player): number
	local level = ProgressService.GetLevel(player) or 1
	local renownFactor = EconomyService.GetRenownFactor(player)
	local ref = if renownFactor
		then EconomyRules.RenownReferenceCents(level, renownFactor)
		else Economy.Guards.EarnRate.PerLevelCents * level
	return RobuxShopRules.BaseCentsPerMinute(ref * SpendRules.Permanent(CustomerSpend.OwnsRadio(player)))
end

-- ===== Enseigne dorée du guichet (pack ; pièces serveur, vues de tout le serveur) =====

local function buildSign(model: Model)
	local cf, size = model:GetBoundingBox()
	local folder = Instance.new("Model")
	folder.Name = SIGN_NAME
	folder:SetAttribute("Pioneer", true)
	-- Planche dorée posée au-dessus du guichet, liseré lumineux (Neon) : aucune PointLight (quota de lumières de la
	-- vallée, LightQuota) ni particule (réglage « réduire les mouvements »). Le modèle de l'Art pourra la remplacer.
	local plank = Instance.new("Part")
	plank.Name = "Plank"
	plank.Size = Vector3.new(math.clamp(size.X * 0.6, 3, 8), 1.2, 0.3)
	plank.CFrame = cf * CFrame.new(0, size.Y / 2 + 0.9, 0)
	plank.Color = Color3.fromRGB(214, 170, 72)
	plank.Material = Enum.Material.Metal
	local trim = Instance.new("Part")
	trim.Name = "Trim"
	trim.Size = plank.Size + Vector3.new(0.3, 0.3, -0.1)
	trim.CFrame = plank.CFrame
	trim.Color = Color3.fromRGB(255, 214, 120)
	trim.Material = Enum.Material.Neon
	trim.Transparency = 0.35
	for _, part in { plank, trim } do
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = folder
	end
	folder.PrimaryPart = plank
	folder.Parent = model
end

local function refreshSign(player: Player, owned: boolean)
	local model = CounterService.GetModel(player)
	if model == nil then
		return
	end
	local current = model:FindFirstChild(SIGN_NAME)
	if owned and current == nil then
		local ok, err = pcall(buildSign, model)
		if not ok then
			recordAnomaly("signBuild", tostring(err))
		end
	elseif not owned and current ~= nil then
		current:Destroy()
	end
end

-- ===== Publication (attributs) =====

local function publish(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not isOn(player) then
		for _, name in ALL_ATTRS do
			setAttr(player, name, nil)
		end
		refreshSign(player, false)
		return
	end
	local now = os.time()
	local pack = readPack(profile.Data)
	local status = RobuxShopRules.Status(pack, now)
	if status ~= "Bought" and not visible("Pack") then
		status = "Hidden"
	end
	local other = BoostService.GetOtherMultiplier(player)
	setAttr(player, PATTR.RobuxShopOn, true)
	setAttr(player, PATTR.RobuxVip, RobuxPasses.Owns(player, "Vip"))
	setAttr(player, PATTR.RobuxX2, RobuxPasses.Owns(player, "X2"))
	setAttr(player, PATTR.PackState, status)
	setAttr(player, PATTR.PackEndsAt, if status == "Offered" then RobuxShopRules.OfferEndsAt(pack) or 0 else 0)
	setAttr(player, PATTR.PackX2Left, pack.boostLeft)
	setAttr(player, PATTR.PackX2Active, RobuxShopRules.BoostApplies(pack, other))
	setAttr(player, PATTR.PioneerSign, pack.boughtAt > 0)
	setAttr(player, PATTR.PioneerSled, pack.boughtAt > 0)
	for offer, attr in PRICE_ATTRS do
		setAttr(player, attr, if visible(offer) then prices[offer] or 0 else 0)
	end
	refreshSign(player, pack.boughtAt > 0)
end

-- ===== Contenu du pack =====

-- Thermos en attente (réserve de potions pleine : ils arrivent dès qu'il y a de la place). Synchrone.
local function giveThermos(player: Player, data: any)
	local pack = readPack(data)
	if pack.thermosOwed <= 0 then
		return
	end
	local added = ItemsV7Service.AddCharges(player, Monetization.Pack.ThermosItemId, pack.thermosOwed)
	if added > 0 then
		local out = table.clone(pack)
		out.thermosOwed -= added
		writePack(player, data, out)
	end
end

-- Versement de l'argent et du ×2 (une seule fois). Conditions : acheté, pas versé, carnet atteint, possession du pass
-- ×2 connue. État « versé » écrit AVANT le crédit ; défait si le crédit est refusé (nouvel essai plus tard). Synchrone.
local function deliver(player: Player, data: any, now: number): boolean
	local pay = payPack
	local pack = readPack(data)
	if pay == nil or pack.boughtAt <= 0 or pack.deliveredAt > 0 then
		return false
	end
	if not carnetReached(data) or not RobuxPasses.IsKnown(player, "X2") then
		return false
	end
	local ownsX2 = RobuxPasses.Owns(player, "X2")
	local ok, out, cents, boost = RobuxShopRules.Deliver(pack, now, baseCentsPerMinute(player), ownsX2)
	if not ok then
		return false
	end
	writePack(player, data, out)
	if not pay(player, cents) then
		if readPack(data).deliveredAt == out.deliveredAt then
			writePack(player, data, pack)
		end
		lastDeliverAttempt[player] = now
		recordAnomaly(
			"packCredit",
			`prime du pack de {cents} centimes refusée (joueur {player.UserId}) : nouvel essai`
		)
		return false
	end
	print(`[RobuxShop] {player.UserId} : pack versé ({cents} centimes, ×2 {boost} s, pass ×2 {ownsX2})`)
	fire(player, {
		kind = "PackCelebration",
		cents = cents,
		boostSeconds = boost,
		thermos = Monetization.Pack.Thermos,
		sled = true,
		sign = true,
		deferred = now - pack.boughtAt > DEFERRED_AFTER_SECONDS,
	})
	return true
end

-- Attribution d'un reçu du pack (appelée par RobuxShopRules.ProcessReceipt : SYNCHRONE, aucun yield). Refus "Owned"
-- (déjà acheté : rien n'est modifié).
local function grantPack(player: Player, data: any): (boolean, string?)
	local now = os.time()
	local ok, out, refusal = RobuxShopRules.MarkBought(readPack(data), now)
	if not ok then
		recordAnomaly("packDuplicate", `reçu du pack pour un joueur qui l'a déjà (joueur {player.UserId})`)
		return false, refusal
	end
	writePack(player, data, out)
	giveThermos(player, data)
	if not deliver(player, data, now) and not carnetReached(data) then
		fire(player, { kind = "PackDeferred" })
	end
	return true, nil
end

-- Pass ×2 acquis pendant le ×2 du pack : reste converti en € (prorata), ×2 du pack arrêté. Synchrone, idempotent.
local function convertBoost(player: Player)
	local pay = payPack
	local profile = PlayerDataService.GetProfile(player)
	if pay == nil or profile == nil or not isOn(player) then
		return
	end
	local data = profile.Data
	local pack = readPack(data)
	local out, cents, seconds = RobuxShopRules.ConvertBoost(pack, baseCentsPerMinute(player))
	if seconds <= 0 then
		return
	end
	writePack(player, data, out)
	if cents > 0 and not pay(player, cents) then
		if readPack(data).boostLeft == 0 then
			writePack(player, data, pack)
		end
		recordAnomaly("x2Convert", `conversion du ×2 du pack refusée (joueur {player.UserId})`)
		return
	end
	print(`[RobuxShop] {player.UserId} : pass ×2 pendant le ×2 du pack, {seconds} s -> {cents} centimes`)
	fire(player, { kind = "X2Converted", cents = cents, seconds = seconds })
end

-- ===== ProcessReceipt =====

local function pendingOf(player: Player): { [string]: boolean }
	local pending = pendingReceipts[player]
	if pending == nil then
		pending = {}
		pendingReceipts[player] = pending
	end
	return pending
end

-- Reçu d'un produit de développeur. `info` : ReceiptInfo de Roblox (PlayerId, ProductId, PurchaseId…).
local function handleReceipt(info: { [string]: any }): (Enum.ProductPurchaseDecision, string)
	local offer = if typeof(info.ProductId) == "number" then offerOfId("Product", info.ProductId) else nil
	if offer == nil then
		recordAnomaly("unknownProduct", `produit inconnu {tostring(info.ProductId)}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet, "UnknownProduct"
	end
	local player = if typeof(info.PlayerId) == "number" then Players:GetPlayerByUserId(info.PlayerId) else nil
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet, "NoPlayer"
	end
	if not isOn(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet, "Disabled"
	end
	local profile = PlayerDataService.GetProfile(player)
	local decision, detail = RobuxShopRules.ProcessReceipt({
		purchases = if profile then profile.Data.processedPurchases else nil,
		purchaseId = info.PurchaseId,
		now = os.time(),
		pending = pendingOf(player),
		grant = function(): (boolean, string?)
			if profile == nil or PlayerDataService.GetProfile(player) ~= profile then
				return false, "NotLoaded"
			end
			if offer == "Pack" then
				return grantPack(player, profile.Data)
			end
			return false, "NotAProduct"
		end,
		save = function(): boolean
			return PlayerDataService.SaveAsync(player)
		end,
	})
	print(`[RobuxShop] Reçu {tostring(info.PurchaseId)} ({offer}) de {player.UserId} : {decision} ({detail})`)
	if decision == "Granted" then
		if detail == "Saved" then
			TelemetryService.ShopPurchaseCredited(player, Monetization.Offers[offer].Analytics)
		end
		publish(player)
		return Enum.ProductPurchaseDecision.PurchaseGranted, detail
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet, detail
end

local function processReceipt(info: { [string]: any }): Enum.ProductPurchaseDecision
	local ok, decision = pcall(handleReceipt, info)
	if not ok then
		recordAnomaly("receiptError", tostring(decision))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return decision
end

-- ===== Intention d'achat (Remote RobuxShopBuy) =====

local function reply(player: Player, ok: boolean, refusal: string?)
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{ action = "RobuxShopBuy", ok = ok, error = refusal :: any } :: ClientContract.ActionResult
	)
end

local function promptOpen(player: Player): boolean
	local prompt = prompts[player]
	return prompt ~= nil and os.clock() - prompt.at < Monetization.PromptTimeoutSeconds
end

local function onBuy(player: Player, offerArg: unknown)
	local offer = offerArg :: OfferId -- schéma déjà vérifié par Net (validateBuy)
	if not isOn(player) then
		reply(player, false, "Unavailable")
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		reply(player, false, "NotLoaded")
		return
	end
	local spec = Monetization.Offers[offer]
	if not visible(offer) then
		reply(player, false, "Unavailable")
		return
	end
	if promptOpen(player) then
		reply(player, false, "Busy")
		return
	end
	if spec.Kind == "GamePass" then
		if RobuxPasses.Owns(player, offer :: any) then
			reply(player, false, "Owned")
			return
		end
	else
		local ok, refusal = RobuxShopRules.CanBuyPack(readPack(profile.Data), os.time())
		if not ok then
			reply(player, false, refusal)
			return
		end
	end
	prompts[player] = { offer = offer, at = os.clock() }
	TelemetryService.ShopPurchaseStarted(player, spec.Analytics)
	local ok, err = pcall(function()
		if spec.Kind == "GamePass" then
			MarketplaceService:PromptGamePassPurchase(player, spec.Id)
		else
			MarketplaceService:PromptProductPurchase(player, spec.Id)
		end
	end)
	if not ok then
		prompts[player] = nil
		recordAnomaly("prompt", tostring(err))
		reply(player, false, "Unavailable")
		return
	end
	reply(player, true, nil)
end

local function validateBuy(offerId: unknown): boolean
	return typeof(offerId) == "string" and RobuxShop.OfferSet[offerId] == true
end

local function closePrompt(player: Player, offer: OfferId, purchased: boolean)
	local prompt = prompts[player]
	if prompt and prompt.offer == offer then
		prompts[player] = nil
	end
	if isOn(player) then
		fire(player, { kind = "PurchaseClosed", offer = offer, purchased = purchased })
	end
end

-- ===== Prix (GetProductInfo) =====

local function fetchPrices(): boolean
	local complete = true
	for _, offer in RobuxShop.OfferIds do
		local spec = Monetization.Offers[offer]
		if RobuxShopRules.OfferVisible(spec.Id) then
			local infoType = if spec.Kind == "GamePass" then Enum.InfoType.GamePass else Enum.InfoType.Product
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(spec.Id, infoType)
			end)
			local price = if ok and typeof(info) == "table" then (info :: any).PriceInRobux else nil
			if typeof(price) == "number" and price == price and price >= 0 then
				prices[offer] = math.floor(price)
			else
				complete = false
				recordAnomaly("price", `GetProductInfo({offer}) : {if ok then "prix absent" else tostring(info)}`)
			end
		end
	end
	return complete
end

-- ===== Boucle (1 s) =====

local function tickPlayer(player: Player, now: number)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	if not isOn(player) then
		if player:GetAttribute(PATTR.RobuxShopOn) ~= nil then
			publish(player)
		end
		return
	end
	local data = profile.Data
	local pack = readPack(data)
	-- 1re proposition : drapeau, produit créé, carnet atteint (OfferFrom = "CARNET") ; minuteur de 24 h réelles.
	if pack.boughtAt <= 0 and visible("Pack") and carnetReached(data) then
		local out, changed = RobuxShopRules.StartOffer(pack, now)
		if changed then
			writePack(player, data, out)
			print(
				`[RobuxShop] {player.UserId} : pack « Pionnier » proposé jusqu'à {out.offeredAt + RobuxShopRules.WindowSeconds()}`
			)
		end
	end
	-- Versement en attente (achat avant le carnet, possession du pass ×2 inconnue, crédit refusé plus tôt).
	if pack.boughtAt > 0 and pack.deliveredAt <= 0 then
		local last = lastDeliverAttempt[player]
		if last == nil or now - last >= DELIVER_RETRY_SECONDS then
			deliver(player, data, now)
		end
	end
	if pack.thermosOwed > 0 then
		giveThermos(player, data)
	end
	-- ×2 du pack : une seconde de jeu en ligne, seulement s'il s'applique (sinon il attend).
	local current = readPack(data)
	local other = BoostService.GetOtherMultiplier(player)
	if RobuxShopRules.BoostApplies(current, other) then
		local out = RobuxShopRules.TickBoost(current, other, 1)
		RobuxShopRules.WritePack(data.processedPurchases, out)
		if out.boostLeft <= 0 then
			PlayerDataService.MarkDirty(player)
		end
	end
	publish(player)
end

-- ===== MET_Debug (Studio, store _DEV ou en mémoire seulement) =====

RobuxShopService.Help = {
	"RobuxShopOn(true|false, joueur?) : Studio : boutique Robux pour ce joueur (Config/Features.RobuxShop éteint)",
	"RobuxShop(joueur?) : état de la boutique (pack, passes, prix, reçus, anomalies)",
	"RobuxReceipt(purchaseId?, joueur?) : Studio : rejoue un reçu du pack (ProcessReceipt réel, même PurchaseId = doublon)",
	'RobuxPass("Vip"|"X2", joueur?) : Studio : pass reconnu comme acheté pour la session',
	"RobuxPackReset(joueur?) : Studio : efface l'état du pack (offre, achat, versement, ×2)",
}

function RobuxShopService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	local function studioOnly(): boolean
		return FeatureGate.OverridesAllowed()
	end
	commands.RobuxShopOn = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
		if done and isOn(player) then
			RobuxPasses.Refresh(player)
		end
		publish(player)
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = isOn(player),
		}
	end
	commands.RobuxShop = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local profile = PlayerDataService.GetProfile(player)
		local pack = if profile then readPack(profile.Data) else nil
		return {
			ok = true,
			on = isOn(player),
			pack = pack,
			status = if pack then RobuxShopRules.Status(pack, os.time()) else nil,
			carnet = if profile then carnetReached(profile.Data) else nil,
			baseCentsPerMinute = baseCentsPerMinute(player),
			receipts = if profile then #RobuxShopRules.Receipts(profile.Data.processedPurchases) else nil,
			passes = RobuxPasses.Describe(player),
			prices = table.clone(prices),
			spendMultiplier = BoostService.GetSpendMultiplier(player),
			passFactor = CustomerSpend.PassFactor(player),
			anomalies = table.clone(anomalies),
		}
	end
	commands.RobuxReceipt = function(purchaseId: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not studioOnly() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local id = if typeof(purchaseId) == "string" then purchaseId else `debug-{os.time()}-{math.random(1, 1e6)}`
		local productId = Monetization.Offers.Pack.Id
		if not RobuxShopRules.OfferVisible(productId) then
			return { ok = false, error = "Monetization.Offers.Pack.Id = 0 : produit pas encore créé" }
		end
		local decision, detail = handleReceipt({ PlayerId = player.UserId, ProductId = productId, PurchaseId = id })
		return { ok = true, purchaseId = id, decision = decision.Name, detail = detail }
	end
	commands.RobuxPass = function(offer: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not studioOnly() or (offer ~= "Vip" and offer ~= "X2") then
			return { ok = false, error = 'Studio + store _DEV ; "Vip" ou "X2"' }
		end
		RobuxPasses.SetOwned(player, offer :: any)
		return { ok = true, owned = RobuxPasses.Owns(player, offer :: any) }
	end
	commands.RobuxPackReset = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local profile = PlayerDataService.GetProfile(player)
		if not studioOnly() or not PlayerDataService.CanResetProfile() or profile == nil then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		writePack(player, profile.Data, RobuxShopRules.ReadPack({}))
		lastDeliverAttempt[player] = nil
		publish(player)
		return { ok = true }
	end
end

-- ===== Cycle de vie =====

function RobuxShopService.Init()
	payPack = EconomyService.IssuePackPayer()
end

function RobuxShopService.Start()
	-- Défini UNE seule fois dans tout le jeu (skill roblox-security-review §2).
	MarketplaceService.ProcessReceipt = processReceipt
	Net.OnServerEvent(Network.Names.RobuxShopBuy, validateBuy, onBuy)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			local offer = offerOfId("GamePass", passId)
			if offer == nil then
				return
			end
			closePrompt(player, offer, purchased)
			if purchased and isOn(player) then
				RobuxPasses.SetOwned(player, offer :: any)
				TelemetryService.ShopPurchaseCredited(player, Monetization.Offers[offer].Analytics)
			end
		end
	)
	MarketplaceService.PromptProductPurchaseFinished:Connect(
		function(userId: number, productId: number, purchased: boolean)
			local player = Players:GetPlayerByUserId(userId)
			local offer = offerOfId("Product", productId)
			if player and offer then
				closePrompt(player, offer, purchased)
			end
		end
	)
	RobuxPasses.Changed:Connect(function(player: Player, offer: string, owned: boolean)
		if not owned or not isOn(player) then
			publish(player)
			return
		end
		if offer == "X2" then
			convertBoost(player)
		end
		fire(player, { kind = "PassOwned", offer = offer :: OfferId })
		publish(player)
	end)

	local function onLoaded(player: Player)
		if isOn(player) then
			RobuxPasses.Refresh(player)
		end
		publish(player)
	end
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		onLoaded(player)
	end)
	for _, player in Players:GetPlayers() do
		if PlayerDataService.GetProfile(player) then
			onLoaded(player)
		end
	end
	FeatureGate.Changed:Connect(function(feature: string, player: Player)
		if feature == FEATURE then
			onLoaded(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		pendingReceipts[player] = nil
		prompts[player] = nil
		lastDeliverAttempt[player] = nil
	end)

	-- Prix : relus toutes les PriceRefreshSeconds (plus souvent tant qu'un prix manque), seulement boutique active.
	task.spawn(function()
		while true do
			local wait = Monetization.PriceRefreshSeconds
			if anyOn() then
				if not fetchPrices() then
					wait = PRICE_RETRY_SECONDS
				end
			else
				wait = PRICE_RETRY_SECONDS
			end
			task.wait(wait)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			if anyOn() then
				local now = os.time()
				for _, player in Players:GetPlayers() do
					local ok, err = pcall(tickPlayer, player, now)
					if not ok then
						recordAnomaly("tick", tostring(err))
					end
				end
			end
		end
	end)
end

return RobuxShopService
