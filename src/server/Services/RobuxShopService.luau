--!strict
-- RobuxShopService : boutique Robux du lancement (pack « Pionnier », pass VIP, pass ×2 argent) : ProcessReceipt idempotent, fenêtres d'achat ouvertes par le serveur, offre du pack 7 jours réels depuis le carnet (DEC-135), versement, ×2 du pack, enseigne dorée, prix lus par GetProductInfoAsync. Propriétaire : lead-luau-developer.
--
-- Décisions : DEC-101, DEC-107 (pack validé 18:26 UTC ; aucune chance ni coffre en Robux ; prix par GetProductInfoAsync),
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
--   PlayerDataService.SaveAsync ; PurchaseGranted seulement après une écriture confirmée ; NotProcessedYet si le drapeau
--   est éteint ou si l'écriture échoue. Jamais de double crédit, jamais de crédit perdu. Relecture QA SAV-01
--   (2026-12-11) : reçu présenté avant la fin du chargement -> attente du profil tant que le joueur est là, au plus
--   RobuxShopRules.ReceiptLoadWaitSeconds (60 s), puis NotProcessedYet ("NotLoaded" / "NoPlayer") sans rien écrire.
-- - Pack « Pionnier » : une seule fois par joueur (MarkBought) ; proposé à partir du carnet d'Émile, pendant 7 jours
--   RÉELS (DEC-135, WindowHours = 168 ; os.time du serveur) depuis la 1re proposition, minuteur gardé dans la
--   sauvegarde ; un reçu arrivé après la fin de la fenêtre est quand même accordé (le joueur a payé). Argent et ×2
--   versés AU CARNET (achat avant : ils attendent, événement PackDeferred) et seulement quand la possession du pass ×2 est connue (jamais ×2 du pack ET
--   compensation). Argent par le payeur RÉSERVÉ "Pack" (EconomyService.IssuePackPayer) : état « versé » écrit AVANT le
--   crédit, défait si le crédit est refusé. Contenu : motoneige « Pionnier » Divine (DEC-120 : objet du catalogue
--   Monetization.Pack.SledItemId inscrit dans la collection DANS LE MÊME PAS que le reçu, puis
--   SnowmobileService.RefreshReady ; le drapeau Snowmobile n'est PAS touché), enseigne dorée sur le guichet (pièces
--   serveur, vues de tout le serveur), 3 thermos (ItemsV7Service). Chemin pur et testé : RobuxShopRules.GrantPack.
-- - 2e reçu du pack (DEC-121, Monetization.DuplicatePackReceipt = "Compensate") : accordé, l'argent du pack est
--   versé (raison "Pack"), anomalie "packDuplicate" ; Roblox ne rembourse jamais un produit non accordé.
-- - Verrou du pack (relecture QA M2) : après « acheté » dans la fenêtre Roblox, aucune 2e fenêtre du pack tant que le
--   reçu n'est pas traité (au plus Monetization.PackReceiptWaitSeconds) ni tant qu'un reçu inscrit attend son écriture.
-- - Événements de fête (PackCelebration, PackDeferred, PackDuplicateCredited) d'un reçu : envoyés APRÈS l'écriture
--   confirmée (relecture QA m6) ; versement plus tard (carnet, tick) : envoyé tout de suite (MarkDirty).
-- - ×2 du pack : groupe des temporaires (BoostService.GetSpendMultiplier), minuteur EN LIGNE seulement, qui ATTEND
--   pendant un temporaire plus fort ou égal (RobuxShopRules.TickBoost).
-- - Pass ×2 acquis pendant le ×2 du pack : les secondes restantes deviennent de la recette de base en € (prorata,
--   RobuxShopRules.ConvertBoost), ×2 du pack arrêté.
-- - Passes : Services/RobuxPasses (UserOwnsGamePassAsync sous pcall, cache). Relecture QA SAV-03 : sur
--   PromptGamePassPurchaseFinished « acheté », le pass n'est accordé qu'après un « oui » de UserOwnsGamePassAsync
--   (RobuxPasses.ConfirmPurchase, toutes les 3 s pendant 60 s au plus).
-- - Prix : GetProductInfoAsync sous pcall (GetProductInfo est dépréciée), relu toutes les
--   Monetization.PriceRefreshSeconds ; inconnu = 0 (rien affiché).
-- - Entonnoir d'analyse (relecture QA M1) : TelemetryService.SetShopGate(isOn) branché au Start.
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
local SnowmobileService = require(script.Parent.SnowmobileService)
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
-- QA M2 : os.clock() de la fermeture de la fenêtre du pack sur « acheté », tant que son reçu n'est pas traité.
local packAwaiting: { [Player]: number } = {}
-- QA m6 : événements d'un reçu, envoyés après l'écriture confirmée (PurchaseGranted).
local pendingEvents: { [Player]: { ShopEvent } } = {}
local lastDeliverAttempt: { [Player]: number } = {}
local lastConvertAttempt: { [Player]: number } = {}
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
	setAttr(player, PATTR.PackX2Active, RobuxShopRules.BoostApplies(pack, other, RobuxPasses.Owns(player, "X2")))
	setAttr(player, PATTR.PioneerSign, pack.boughtAt > 0)
	setAttr(player, PATTR.PioneerSled, RobuxShopRules.OwnsSled((profile.Data :: any).collection))
	for offer, attr in PRICE_ATTRS do
		setAttr(player, attr, if visible(offer) then prices[offer] or 0 else 0)
	end
	refreshSign(player, pack.boughtAt > 0)
end

-- ===== Contenu du pack =====

-- Effets du serveur pour RobuxShopRules.GrantPack / DeliverPack / GiveOwedThermos (tous synchrones).
local function grantContext(player: Player, data: any, now: number): RobuxShopRules.PackGrantContext
	return {
		purchases = data.processedPurchases,
		collection = data.collection,
		now = now,
		carnet = carnetReached(data),
		x2Known = RobuxPasses.IsKnown(player, "X2"),
		ownsX2 = RobuxPasses.Owns(player, "X2"),
		baseCentsPerMinute = baseCentsPerMinute(player),
		pay = function(cents: number): boolean
			local pay = payPack
			return pay ~= nil and pay(player, cents)
		end,
		giveThermos = function(charges: number): number
			return ItemsV7Service.AddCharges(player, Monetization.Pack.ThermosItemId, charges)
		end,
	}
end

local function celebration(player: Player, cents: number, boost: number, boughtAt: number, now: number): ShopEvent
	print(`[RobuxShop] {player.UserId} : pack versé ({cents} centimes, ×2 {boost} s)`)
	return {
		kind = "PackCelebration",
		cents = cents,
		boostSeconds = boost,
		thermos = Monetization.Pack.Thermos,
		sled = true,
		sign = true,
		deferred = now - boughtAt > DEFERRED_AFTER_SECONDS,
	}
end

local function creditRefused(player: Player, now: number)
	lastDeliverAttempt[player] = now
	recordAnomaly("packCredit", `prime du pack refusée (joueur {player.UserId}) : nouvel essai`)
end

-- Thermos en attente (réserve de potions pleine : ils arrivent dès qu'il y a de la place). Synchrone.
local function giveThermos(player: Player, data: any)
	if RobuxShopRules.GiveOwedThermos(grantContext(player, data, os.time())) > 0 then
		PlayerDataService.MarkDirty(player)
	end
end

-- Versement plus tard (achat avant le carnet, possession du pass ×2 inconnue, crédit refusé plus tôt) : boucle 1 s.
-- Fête envoyée tout de suite (MarkDirty : écrite à la prochaine sauvegarde). Synchrone.
local function deliver(player: Player, data: any, now: number): boolean
	local boughtAt = readPack(data).boughtAt
	local delivered, cents, boost, refused = RobuxShopRules.DeliverPack(grantContext(player, data, now))
	if refused then
		creditRefused(player, now)
	end
	if not delivered then
		return false
	end
	PlayerDataService.MarkDirty(player)
	fire(player, celebration(player, cents, boost, boughtAt, now))
	return true
end

local function queueEvent(player: Player, event: ShopEvent)
	local list = pendingEvents[player]
	if list == nil then
		list = {}
		pendingEvents[player] = list
	end
	table.insert(list, event)
end

-- QA m6 : événements d'un reçu envoyés après l'écriture confirmée.
local function flushEvents(player: Player)
	local list = pendingEvents[player]
	pendingEvents[player] = nil
	if list == nil or not isOn(player) then
		return
	end
	for _, event in list do
		fire(player, event)
	end
end

-- Attribution d'un reçu du pack (appelée par RobuxShopRules.ProcessReceipt : SYNCHRONE, aucun yield) : chemin pur
-- RobuxShopRules.GrantPack (achat, motoneige « Pionnier » DEC-120, thermos, versement) ; 2e reçu : DEC-121.
local function grantPack(player: Player, data: any): (boolean, string?)
	local now = os.time()
	local ok, refusal, result = RobuxShopRules.GrantPack(grantContext(player, data, now))
	if not ok or result == nil then
		recordAnomaly(
			"packDuplicate",
			`reçu du pack refusé ({refusal or "?"}) pour le joueur {player.UserId} (DuplicatePackReceipt = `
				.. `{Monetization.DuplicatePackReceipt})`
		)
		return false, refusal
	end
	PlayerDataService.MarkDirty(player)
	if result.kind == "Compensated" then
		recordAnomaly(
			"packDuplicate",
			`2e reçu du pack accordé pour le joueur {player.UserId} : {result.cents} centimes versés (DEC-121)`
		)
		queueEvent(player, { kind = "PackDuplicateCredited", cents = result.cents })
		return true, nil
	end
	if result.creditRefused then
		creditRefused(player, now)
	end
	if result.delivered then
		queueEvent(player, celebration(player, result.cents, result.boostSeconds, now, now))
	elseif not carnetReached(data) then
		queueEvent(player, { kind = "PackDeferred" })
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
	local paid = true
	if cents > 0 then
		local okPay, result = pcall(pay, player, cents)
		paid = okPay and result == true
	end
	if not paid then
		-- Refusée : le ×2 du pack reste ignoré pour le propriétaire du pass (jamais ×4, QA m1), nouvel essai par la boucle.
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

-- TP-4 (MET_Debug « RobuxReceiptBeforeLoad », Studio ET store de test) : profil vu « non chargé » jusqu'à cette heure
-- (os.clock) pour CE joueur, le temps de rejouer un reçu présenté avant la fin du chargement.
local debugHideProfileUntil: { [Player]: number } = {}
local debugJoinReceipt: string? = nil -- TP-4 : reçu armé par MET_Debug « RobuxReceiptOnJoin »

local function profileOf(player: Player): PlayerDataService.Profile?
	local hidden = debugHideProfileUntil[player]
	if hidden ~= nil then
		if os.clock() < hidden then
			return nil
		end
		debugHideProfileUntil[player] = nil
	end
	return PlayerDataService.GetProfile(player)
end

-- Reçu d'un produit de développeur. `info` : ReceiptInfo de Roblox (PlayerId, ProductId, PurchaseId…).
-- `forcedOffer` : MET_Debug seulement (Studio ET store de test : produit pas encore créé, identifiant à 0).
local function handleReceipt(info: { [string]: any }, forcedOffer: OfferId?): (Enum.ProductPurchaseDecision, string)
	local offer = if forcedOffer ~= nil and FeatureGate.OverridesAllowed()
		then forcedOffer
		elseif typeof(info.ProductId) == "number" then offerOfId("Product", info.ProductId)
		else nil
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
	-- Relecture QA SAV-01 : reçu présenté à l'arrivée, avant la fin du chargement : on ATTEND le profil tant que le
	-- joueur est là (RobuxShopRules.ReceiptLoadWaitSeconds au plus) au lieu d'un NotProcessedYet immédiat.
	local who = player
	local loaded, waitDetail = RobuxShopRules.AwaitProfile({
		loaded = function(): boolean
			return profileOf(who) ~= nil
		end,
		present = function(): boolean
			return who.Parent == Players
		end,
		clock = os.clock,
		sleep = function(seconds: number)
			task.wait(seconds)
		end,
	})
	if not loaded then
		print(
			`[RobuxShop] Reçu {tostring(info.PurchaseId)} ({offer}) de {player.UserId} : attente du profil {waitDetail}`
		)
		return Enum.ProductPurchaseDecision.NotProcessedYet, waitDetail
	end
	if waitDetail == "Waited" then
		print(
			`[RobuxShop] Reçu {tostring(info.PurchaseId)} ({offer}) de {player.UserId} : profil chargé pendant l'attente`
		)
	end
	local profile = profileOf(player)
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
		-- QA M2 : reçu du pack traité, le verrou tombe (le pack est « Bought » : CanBuyPack répond "Owned").
		packAwaiting[player] = nil
		-- QA m6 : fête et annonces seulement après l'écriture confirmée.
		flushEvents(player)
		-- DEC-120 : motoneige « Pionnier » conduisible tout de suite.
		SnowmobileService.RefreshReady(player)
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
	local offer = offerArg :: OfferId -- schéma déjà vérifié par Net (RobuxShopRules.IsValidBuy)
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
		-- QA M2 : pas de 2e fenêtre du pack tant qu'un reçu du pack est attendu ou inscrit sans écriture confirmée.
		local awaiting = RobuxShopRules.ReceiptAwaited(packAwaiting[player], os.clock())
			or next(pendingOf(player)) ~= nil
		local ok, refusal = RobuxShopRules.CanBuyPack(readPack(profile.Data), os.time(), awaiting)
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

local function closePrompt(player: Player, offer: OfferId, purchased: boolean)
	local prompt = prompts[player]
	if prompt and prompt.offer == offer then
		prompts[player] = nil
	end
	-- QA M2 : « acheté » mais reçu pas encore traité (ProcessReceipt peut arriver APRÈS) : le pack reste verrouillé.
	if offer == "Pack" and purchased then
		local profile = PlayerDataService.GetProfile(player)
		if profile ~= nil and readPack(profile.Data).boughtAt <= 0 then
			packAwaiting[player] = os.clock()
		end
	end
	if isOn(player) then
		fire(player, { kind = "PurchaseClosed", offer = offer, purchased = purchased })
	end
end

-- ===== Prix (GetProductInfoAsync ; GetProductInfo est dépréciée, relecture QA m8) =====

local function fetchPrices(): boolean
	local complete = true
	for _, offer in RobuxShop.OfferIds do
		local spec = Monetization.Offers[offer]
		if RobuxShopRules.OfferVisible(spec.Id) then
			local infoType = if spec.Kind == "GamePass" then Enum.InfoType.GamePass else Enum.InfoType.Product
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfoAsync(spec.Id, infoType)
			end)
			local price = if ok and typeof(info) == "table" then (info :: any).PriceInRobux else nil
			if typeof(price) == "number" and price == price and price >= 0 then
				prices[offer] = math.floor(price)
			else
				complete = false
				recordAnomaly("price", `GetProductInfoAsync({offer}) : {if ok then "prix absent" else tostring(info)}`)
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
	-- 1re proposition : drapeau, produit créé, carnet atteint (OfferFrom = "CARNET") ; minuteur de 7 jours réels (Monetization.Pack.WindowHours).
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
	-- DEC-120 : motoneige « Pionnier » toujours dans la collection d'un acheteur (filet : collection relue sans elle).
	if pack.boughtAt > 0 and RobuxShopRules.GiveSled((data :: any).collection) then
		PlayerDataService.MarkDirty(player)
		recordAnomaly("sledRestored", `motoneige « Pionnier » remise dans la collection (joueur {player.UserId})`)
		SnowmobileService.RefreshReady(player)
	end
	-- ×2 du pack : une seconde de jeu en ligne, seulement s'il s'applique (sinon il attend). QA m1 : jamais pour un
	-- propriétaire du pass ×2 (conversion refusée plus tôt : nouvel essai toutes les DELIVER_RETRY_SECONDS).
	local current = readPack(data)
	local other = BoostService.GetOtherMultiplier(player)
	local ownsX2 = RobuxPasses.Owns(player, "X2")
	if ownsX2 and current.deliveredAt > 0 and current.boostLeft > 0 then
		local last = lastConvertAttempt[player]
		if last == nil or now - last >= DELIVER_RETRY_SECONDS then
			lastConvertAttempt[player] = now
			convertBoost(player)
		end
	elseif RobuxShopRules.BoostApplies(current, other, ownsX2) then
		local out = RobuxShopRules.TickBoost(current, other, 1, ownsX2)
		RobuxShopRules.WritePack(data.processedPurchases, out)
		-- QA m7 : sauvegarde demandée à chaque tranche de BoostSaveEverySeconds consommée (et à la fin).
		if RobuxShopRules.BoostCheckpoint(current.boostLeft, out.boostLeft) then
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
	"RobuxReceiptBeforeLoad(secondes?, purchaseId?, joueur?) : Studio : reçu du pack présenté alors que le profil est vu "
		.. "« non chargé » pendant N s (5 par défaut, 0 à 90 ; SAV-01, TP-4) ; produit à 0 accepté (Studio seulement)",
	"RobuxReceiptOnJoin(purchaseId?) : Studio : reçu du pack présenté à la PROCHAINE arrivée d'un joueur, avant son "
		.. "chargement (boutique allumée pour lui ; SAV-01, TP-4)",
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
			sled = if profile then RobuxShopRules.OwnsSled((profile.Data :: any).collection) else nil,
			awaitingReceipt = RobuxShopRules.ReceiptAwaited(packAwaiting[player], os.clock()),
			pendingReceipts = if pendingReceipts[player] then next(pendingReceipts[player]) ~= nil else false,
			duplicatePolicy = Monetization.DuplicatePackReceipt,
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
		-- Motoneige « Pionnier » retirée aussi (rejouer TC-RS-04 depuis zéro ; Studio, store _DEV seulement).
		local collection = (profile.Data :: any).collection
		if RobuxShopRules.OwnsSled(collection) then
			local copy = table.clone(collection.owned)
			copy[Monetization.Pack.SledItemId] = nil
			collection.owned = copy
		end
		lastDeliverAttempt[player] = nil
		lastConvertAttempt[player] = nil
		packAwaiting[player] = nil
		pendingEvents[player] = nil
		SnowmobileService.RefreshReady(player)
		publish(player)
		return { ok = true }
	end
	-- TP-4 (relecture QA SAV-01) : reçu présenté pendant que le profil est vu « non chargé » (chemin réel de
	-- handleReceipt, attente comprise). Réponse tout de suite ; le résultat du reçu est imprimé ([RobuxShop] Reçu …).
	commands.RobuxReceiptBeforeLoad = function(seconds: unknown, purchaseId: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not studioOnly() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local hide = if typeof(seconds) == "number" and seconds == seconds then math.clamp(seconds, 0, 90) else 5
		local id = if typeof(purchaseId) == "string" then purchaseId else `debug-{os.time()}-{math.random(1, 1e6)}`
		debugHideProfileUntil[player] = os.clock() + hide
		task.spawn(function()
			local ok, decision, detail = pcall(handleReceipt, {
				PlayerId = player.UserId,
				ProductId = Monetization.Offers.Pack.Id,
				PurchaseId = id,
			}, "Pack")
			print(
				`[RobuxShop] MET_Debug RobuxReceiptBeforeLoad {id} : `
					.. (if ok then `{(decision :: any).Name} ({detail})` else `erreur {decision}`)
			)
		end)
		return { ok = true, purchaseId = id, hiddenSeconds = hide, waitMax = RobuxShopRules.ReceiptLoadWaitSeconds }
	end
	commands.RobuxReceiptOnJoin = function(purchaseId: unknown): Reply
		if not studioOnly() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		debugJoinReceipt = if typeof(purchaseId) == "string" then purchaseId else `debug-join-{os.time()}`
		return { ok = true, purchaseId = debugJoinReceipt, note = "présenté à la prochaine arrivée d'un joueur" }
	end
end

-- TP-4 : reçu armé par RobuxReceiptOnJoin, présenté dès l'arrivée (avant la fin du chargement). Studio ET store de test.
local function onDebugJoin(player: Player)
	local id = debugJoinReceipt
	if id == nil or not FeatureGate.OverridesAllowed() then
		return
	end
	debugJoinReceipt = nil
	FeatureGate.SetOverride(FEATURE, player, true)
	local ok, decision, detail = pcall(handleReceipt, {
		PlayerId = player.UserId,
		ProductId = Monetization.Offers.Pack.Id,
		PurchaseId = id,
	}, "Pack")
	print(
		`[RobuxShop] MET_Debug RobuxReceiptOnJoin {id} : `
			.. (if ok then `{(decision :: any).Name} ({detail})` else `erreur {decision}`)
	)
end

-- ===== Cycle de vie =====

function RobuxShopService.Init()
	payPack = EconomyService.IssuePackPayer()
end

function RobuxShopService.Start()
	-- Défini UNE seule fois dans tout le jeu (skill roblox-security-review §2).
	MarketplaceService.ProcessReceipt = processReceipt
	-- SEC-04 (audit anti-triche du 2026-12-11) : offre connue, nombre EXACT d'arguments.
	Net.OnServerEvent(Network.Names.RobuxShopBuy, RobuxShopRules.IsValidBuy, onBuy)
	-- QA M1 : l'entonnoir d'analyse ShopFunnel n'accepte les intentions du client que si la boutique est ouverte pour
	-- ce joueur (même drapeau effectif que le reste du service).
	TelemetryService.SetShopGate(isOn)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			local offer = offerOfId("GamePass", passId)
			if offer == nil then
				return
			end
			closePrompt(player, offer, purchased)
			if purchased and isOn(player) then
				-- Relecture QA SAV-03 : « acheté » ne suffit pas (événement peut-être falsifiable) : le pass n'est accordé
				-- qu'après un « oui » de UserOwnsGamePassAsync (RobuxPasses.ConfirmPurchase, 60 s au plus).
				local alreadyOwned = RobuxPasses.Owns(player, offer :: any)
				task.spawn(function()
					if RobuxPasses.ConfirmPurchase(player, offer :: any) and not alreadyOwned then
						TelemetryService.ShopPurchaseCredited(player, Monetization.Offers[offer].Analytics)
					end
				end)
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
	-- TP-4 (MET_Debug « RobuxReceiptOnJoin », Studio ET store de test seulement ; sans effet sinon).
	Players.PlayerAdded:Connect(function(player: Player)
		if debugJoinReceipt ~= nil then
			task.spawn(onDebugJoin, player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		debugHideProfileUntil[player] = nil
		pendingReceipts[player] = nil
		prompts[player] = nil
		packAwaiting[player] = nil
		pendingEvents[player] = nil
		lastDeliverAttempt[player] = nil
		lastConvertAttempt[player] = nil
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
