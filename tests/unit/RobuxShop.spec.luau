--!strict
-- RobuxShop.spec : boutique Robux du lancement (DEC-101, DEC-107, DEC-118 ; COFFRES_V7 §17, §18) : reçus idempotents (doublé, avant chargement, écriture ratée, refus), état du pack dans la sauvegarde, fenêtre de 7 jours réels (DEC-135), versement, ×2 du pack dans le groupe des temporaires, pass ×2 acheté pendant le ×2 du pack (prorata en €), budget des multiplicateurs, raison "Pack", drapeau éteint. Propriétaire : lead-luau-developer.
-- Modules PURS seulement : Utilities/RobuxShopRules, Config/Monetization, Types/PlayerData, Utilities/EconomyRules,
-- Utilities/AnalyticsRules. Les services (MarketplaceService, SaveAsync réel, enseigne, prix GetProductInfo) se
-- vérifient en Play avec MET_Debug (RobuxShopOn, RobuxReceipt, RobuxPass, RobuxShop).
-- Relecture QA du 2026-12-10 : l'attribution du pack passe par RobuxShopRules.GrantPack, la MÊME fonction que la
-- `grant` de RobuxShopService (effets injectés : payeur "Pack", réserve de thermos, disque) : motoneige « Pionnier »
-- (B1), versement réel et refus défait, 2e reçu (M2, DEC-121), verrou, attente du pass hors ligne (M3), recul des
-- essais (M4), historique de 4 reçus (M5), pass ×2 sans ×2 du pack (m1), points de sauvegarde du ×2 (m7).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsRules = require(ReplicatedStorage.Shared.Utilities.AnalyticsRules)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local EconomyTypes = require(ReplicatedStorage.Shared.Types.Economy)
local Evenings = require(ReplicatedStorage.Shared.Config.Evenings)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local LiveChecks = require(ReplicatedStorage.Shared.Utilities.LiveChecks)
local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local OfflineRules = require(ReplicatedStorage.Shared.Utilities.OfflineRules)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RobuxShop = require(ReplicatedStorage.Shared.Types.RobuxShop)
local RobuxShopRules = require(ReplicatedStorage.Shared.Utilities.RobuxShopRules)
local Snowmobile = require(ReplicatedStorage.Shared.Config.Snowmobile)
local SnowmobileRules = require(ReplicatedStorage.Shared.Utilities.SnowmobileRules)
local SpendRules = require(ReplicatedStorage.Shared.Utilities.SpendRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local HOUR = 3600
local WEEK = 168 * HOUR -- DEC-135 : fenêtre du pack, 7 jours réels
local PACK = Monetization.Pack

-- Banc d'essai d'un reçu : un « profil » (table processedPurchases + solde), une attribution qui crédite le pack et un
-- disque simulé (copie de ce qui a été écrit). `saveOk` décide du sort de chaque écriture.
type Bench = {
	purchases: { [string]: number },
	cents: number,
	grants: number,
	disk: { purchases: { [string]: number }, cents: number }?,
	saveOk: boolean,
	saves: number,
	pending: { [string]: boolean },
}

local function bench(): Bench
	return { purchases = {}, cents = 0, grants = 0, disk = nil, saveOk = true, saves = 0, pending = {} }
end

local function receipt(b: Bench, purchaseId: unknown, loaded: boolean?): (string, string)
	return RobuxShopRules.ProcessReceipt({
		purchases = if loaded == false then nil else b.purchases,
		purchaseId = purchaseId,
		now = NOW,
		pending = b.pending,
		grant = function(): (boolean, string?)
			local ok, out, refusal = RobuxShopRules.MarkBought(RobuxShopRules.ReadPack(b.purchases), NOW)
			if not ok then
				return false, refusal
			end
			RobuxShopRules.WritePack(b.purchases, out)
			b.cents += 50_000
			b.grants += 1
			return true, nil
		end,
		save = function(): boolean
			b.saves += 1
			if b.saveOk then
				-- Instantané : crédit et reçu partent dans la MÊME écriture.
				b.disk = { purchases = table.clone(b.purchases), cents = b.cents }
			end
			return b.saveOk
		end,
	})
end

-- Banc d'essai du CHEMIN RÉEL du service (relecture QA 2026-12-10) : ProcessReceipt -> RobuxShopRules.GrantPack
-- (fonction `grant` de RobuxShopService) -> DeliverPack -> payeur. Seuls les effets du serveur sont simulés : payeur
-- "Pack" (solde), réserve de thermos, disque.
type Shop = {
	purchases: { [string]: number },
	collection: { owned: { [string]: boolean } },
	cents: number,
	pays: { number },
	payOk: boolean,
	payErrors: boolean,
	thermosRoom: number,
	thermosGiven: number,
	carnet: boolean,
	x2Known: boolean,
	ownsX2: boolean,
	base: number,
	disk: { purchases: { [string]: number }, owned: { [string]: boolean }, cents: number }?,
	saveOk: boolean,
	pending: { [string]: boolean },
}

local function shop(): Shop
	return {
		purchases = {},
		collection = { owned = { PalPtarmigan = true } },
		cents = 0,
		pays = {},
		payOk = true,
		payErrors = false,
		thermosRoom = 99,
		thermosGiven = 0,
		carnet = true,
		x2Known = true,
		ownsX2 = false,
		base = 40_000,
		disk = nil,
		saveOk = true,
		pending = {},
	}
end

local function shopCtx(s: Shop, duplicate: Monetization.DuplicatePackPolicy?): RobuxShopRules.PackGrantContext
	return {
		purchases = s.purchases,
		collection = s.collection,
		now = NOW,
		carnet = s.carnet,
		x2Known = s.x2Known,
		ownsX2 = s.ownsX2,
		baseCentsPerMinute = s.base,
		pay = function(cents: number): boolean
			if s.payErrors then
				error("payeur en panne")
			end
			if not s.payOk then
				return false
			end
			s.cents += cents
			table.insert(s.pays, cents)
			return true
		end,
		giveThermos = function(charges: number): number
			local given = math.min(charges, s.thermosRoom)
			s.thermosRoom -= given
			s.thermosGiven += given
			return given
		end,
		duplicate = duplicate,
	}
end

local function buyPack(
	s: Shop,
	purchaseId: string,
	duplicate: Monetization.DuplicatePackPolicy?
): (string, string, RobuxShopRules.PackGrantResult?)
	local last: RobuxShopRules.PackGrantResult? = nil
	local decision, detail = RobuxShopRules.ProcessReceipt({
		purchases = s.purchases,
		purchaseId = purchaseId,
		now = NOW,
		pending = s.pending,
		grant = function(): (boolean, string?)
			local ok, refusal, result = RobuxShopRules.GrantPack(shopCtx(s, duplicate))
			last = result
			return ok, refusal
		end,
		save = function(): boolean
			if s.saveOk then
				-- Instantané : reçu, achat, motoneige et argent partent dans la MÊME écriture.
				s.disk =
					{ purchases = table.clone(s.purchases), owned = table.clone(s.collection.owned), cents = s.cents }
			end
			return s.saveOk
		end,
	})
	return decision, detail, last
end

local function offered(at: number): RobuxShop.PackSave
	local pack, changed = RobuxShopRules.StartOffer(RobuxShopRules.ReadPack({}), at)
	assert(changed, "offre posée")
	return pack
end

return function(test: TestKit.TestFn)
	-- ===== Config et drapeau =====

	test("Config : drapeau éteint, identifiants à 0 (offres masquées), valeurs de COFFRES_V7 §13", function()
		Equal(Features.RobuxShop, false, "Features.RobuxShop éteint par défaut")
		for _, id in RobuxShop.OfferIds do
			Equal(Monetization.Offers[id].Id, 0, `{id} : identifiant à 0 tant que le Studio ne l'a pas créé`)
			Equal(RobuxShopRules.OfferVisible(Monetization.Offers[id].Id), false, `{id} masqué`)
		end
		Equal(Monetization.Offers.Pack.Kind, "Product")
		Equal(Monetization.Offers.Vip.Kind, "GamePass")
		Equal(Monetization.Offers.X2.Kind, "GamePass")
		Equal(PACK.RefMinutes, 20)
		Equal(PACK.MinCents, 50_000)
		Equal(PACK.BoostMult, 2)
		Equal(PACK.BoostPlayMinutes, 30)
		Equal(PACK.PassCompMinutes, 30)
		Equal(PACK.Thermos, 3)
		Equal(PACK.OfferFrom, "CARNET")
		Equal(PACK.WindowHours, 168, "DEC-135 : 7 jours réels")
		Equal(PACK.RefDivisor, 1.5)
		Equal(PACK.ThermosItemId, "PotionSpeed")
		True(RobuxShopRules.OfferVisible(123) and not RobuxShopRules.OfferVisible(0 / 0))
		True(Network.Remotes.RobuxShopBuy.direction == "ToServer" and Network.Remotes.RobuxShopBuy.rateLimit ~= nil)
		Equal(Network.Remotes.RobuxShopEvent.direction, "ToClient")
	end)

	test(
		"Config : aucune chance, aucun coffre dans un produit Robux (DEC-107) ; pack = produits d'analyse connus",
		function()
			for key in Monetization.Pack :: any do
				True(
					string.find(string.lower(key), "luck") == nil and string.find(string.lower(key), "chest") == nil,
					key
				)
			end
			Equal(Monetization.Offers.Pack.Analytics, "PackPioneer")
			Equal(Monetization.Offers.Vip.Analytics, "Vip")
			Equal(Monetization.Offers.X2.Analytics, "Money2x")
		end
	)

	-- ===== Reçus idempotents =====

	test("Reçu doublé : une seule attribution, le 2e appel est accordé sans rien recréditer", function()
		local b = bench()
		local decision, detail = receipt(b, "P-1")
		Equal(decision, "Granted")
		Equal(detail, "Saved")
		local again, againDetail = receipt(b, "P-1")
		Equal(again, "Granted")
		Equal(againDetail, "Duplicate")
		Equal(b.grants, 1, "une seule attribution")
		Equal(b.cents, 50_000, "un seul crédit")
		True(RobuxShopRules.HasReceipt(b.purchases, "P-1"))
		Equal(b.saves, 1, "le doublon déjà confirmé n'écrit plus")
	end)

	test("ProcessReceipt sans profil (filet après l'attente) : NotProcessedYet, rien d'attribué", function()
		local b = bench()
		local decision, detail = receipt(b, "P-2", false)
		Equal(decision, "NotProcessedYet")
		Equal(detail, "NotLoaded")
		Equal(b.grants, 0)
		Equal(b.saves, 0)
		Nil(b.purchases["P-2"])
		-- Une fois chargé, Roblox renvoie le reçu : attribué une fois.
		Equal((receipt(b, "P-2")), "Granted")
		Equal(b.grants, 1)
	end)

	-- ===== Relecture QA SAV-01 (2026-12-11) : reçu présenté avant la fin du chargement =====

	-- Chemin du service (handleReceipt) : AwaitProfile, puis ProcessReceipt sur le profil chargé. `loadAt` : instant
	-- (horloge simulée) où le profil devient chargé (nil = jamais) ; `leaveAt` : instant du départ (nil = reste).
	local function receiptOnArrival(
		b: Bench,
		purchaseId: string,
		loadAt: number?,
		leaveAt: number?
	): (string, string, number)
		local clock = 0
		local loaded, detail = RobuxShopRules.AwaitProfile({
			loaded = function(): boolean
				return loadAt ~= nil and clock >= loadAt and (leaveAt == nil or clock < leaveAt)
			end,
			present = function(): boolean
				return leaveAt == nil or clock < leaveAt
			end,
			clock = function(): number
				return clock
			end,
			sleep = function(seconds: number)
				clock += seconds
			end,
		})
		if not loaded then
			return "NotProcessedYet", detail, clock
		end
		local decision, receiptDetail = receipt(b, purchaseId)
		return decision, receiptDetail, clock
	end

	test("SAV-01 : profil chargé pendant l'attente -> reçu accordé une fois, sans attendre un 2e envoi", function()
		local b = bench()
		local decision, detail, waited = receiptOnArrival(b, "P-20", 3)
		Equal(decision, "Granted")
		Equal(detail, "Saved")
		Equal(b.grants, 1)
		Equal(b.cents, 50_000)
		True(waited >= 3 and waited < 3 + RobuxShopRules.ReceiptLoadPollSeconds + 1e-9, "attente jusqu'au chargement")
		-- Roblox renvoie le même reçu plus tard (réponse perdue) : jamais recrédité.
		Equal((receiptOnArrival(b, "P-20", 0)), "Granted")
		Equal(b.grants, 1)
	end)

	test("SAV-01 : profil déjà chargé -> aucune attente", function()
		local b = bench()
		local decision, _, waited = receiptOnArrival(b, "P-21", 0)
		Equal(decision, "Granted")
		Equal(waited, 0)
	end)

	test("SAV-01 : joueur parti pendant l'attente -> NotProcessedYet, rien attribué ni écrit", function()
		local b = bench()
		local decision, detail = receiptOnArrival(b, "P-22", nil, 10)
		Equal(decision, "NotProcessedYet")
		Equal(detail, "NoPlayer")
		Equal(b.grants, 0)
		Equal(b.saves, 0)
		Nil(b.purchases["P-22"])
	end)

	test(
		"SAV-01 : profil jamais chargé -> NotProcessedYet après ReceiptLoadWaitSeconds (60 s), rien écrit",
		function()
			Equal(RobuxShopRules.ReceiptLoadWaitSeconds, 60)
			local b = bench()
			local decision, detail, waited = receiptOnArrival(b, "P-23", nil)
			Equal(decision, "NotProcessedYet")
			Equal(detail, "NotLoaded")
			True(waited >= 60 and waited <= 60 + RobuxShopRules.ReceiptLoadPollSeconds, "borne de 60 s")
			Equal(b.grants, 0)
			Equal(b.saves, 0)
		end
	)

	-- ===== Relecture QA SAV-03 (2026-12-11) : pass accordé seulement sur un « oui » de Roblox =====

	-- `answers` : réponses successives de UserOwnsGamePassAsync (true / false / "err" = appel en échec) ; la dernière
	-- se répète. `leaveAt` : départ du joueur (horloge simulée).
	local function confirm(answers: { any }, leaveAt: number?): (boolean, string, number, number)
		local clock, calls = 0, 0
		local granted, detail = RobuxShopRules.ConfirmPass({
			owns = function(): boolean?
				calls += 1
				local answer = answers[math.min(calls, #answers)]
				return if answer == "err" then nil else answer
			end,
			present = function(): boolean
				return leaveAt == nil or clock < leaveAt
			end,
			clock = function(): number
				return clock
			end,
			sleep = function(seconds: number)
				clock += seconds
			end,
		})
		return granted, detail, calls, clock
	end

	test("SAV-03 : « acheté » annoncé mais Roblox répond « non » -> pass NON accordé (60 s au plus)", function()
		local granted, detail, calls, waited = confirm({ false })
		Equal(granted, false)
		Equal(detail, "NotOwned")
		True(waited >= RobuxShopRules.PassConfirmSeconds, "interrogé jusqu'à l'échéance")
		True(waited <= RobuxShopRules.PassConfirmSeconds + RobuxShopRules.PassConfirmEverySeconds, "borné")
		True(calls >= 2, "plusieurs essais")
	end)

	test("SAV-03 : vrai acheteur : « non » (cache), puis « oui » -> accordé au premier « oui »", function()
		local granted, detail, calls, waited = confirm({ false, "err", true })
		Equal(granted, true)
		Equal(detail, "Owned")
		Equal(calls, 3)
		Equal(waited, 2 * RobuxShopRules.PassConfirmEverySeconds)
	end)

	test("SAV-03 : appels en échec jusqu'au bout -> non accordé (Unknown) ; joueur parti -> NoPlayer", function()
		local granted, detail = confirm({ "err" })
		Equal(granted, false)
		Equal(detail, "Unknown")
		local left, why = confirm({ false }, 4)
		Equal(left, false)
		Equal(why, "NoPlayer")
	end)

	test("Écriture ratée : NotProcessedYet ; reçu renvoyé : écriture refaite, jamais de 2e crédit", function()
		local b = bench()
		b.saveOk = false
		local decision, detail = receipt(b, "P-3")
		Equal(decision, "NotProcessedYet")
		Equal(detail, "SaveFailed")
		Equal(b.grants, 1, "attribution en mémoire")
		True(b.pending["P-3"] == true, "reçu en attente de confirmation")
		Nil(b.disk, "rien sur le disque")
		-- Roblox renvoie le même reçu, le disque est encore en panne : toujours pas accordé, pas de 2e crédit.
		Equal((receipt(b, "P-3")), "NotProcessedYet")
		Equal(b.grants, 1)
		-- Le disque revient : accordé, toujours un seul crédit ; crédit et reçu dans la même écriture.
		b.saveOk = true
		local ok, okDetail = receipt(b, "P-3")
		Equal(ok, "Granted")
		Equal(okDetail, "Saved")
		Equal(b.grants, 1)
		Nil(b.pending["P-3"])
		local disk = b.disk :: any
		Equal(disk.cents, 50_000)
		True(disk.purchases["P-3"] ~= nil, "reçu écrit avec le crédit")
		True(RobuxShopRules.ReadPack(disk.purchases).boughtAt > 0, "achat écrit avec le crédit")
	end)

	test(
		"Écriture ratée puis serveur perdu : rien de persisté, le reçu renvoyé ailleurs est attribué une fois",
		function()
			local b = bench()
			b.saveOk = false
			receipt(b, "P-4")
			-- Nouveau serveur : profil relu depuis le disque (vide), table d'attente neuve.
			local fresh = bench()
			Equal((receipt(fresh, "P-4")), "Granted")
			Equal(fresh.grants, 1, "jamais perdu")
			Equal(fresh.cents, 50_000, "un seul crédit sur le disque")
		end
	)

	test("Attribution refusée (pack déjà acheté) : NotProcessedYet, reçu NON inscrit, aucun crédit", function()
		local b = bench()
		receipt(b, "P-5")
		local decision, detail = receipt(b, "P-6")
		Equal(decision, "NotProcessedYet")
		Equal(detail, "Refused:Owned")
		Nil(b.purchases["P-6"])
		Equal(b.cents, 50_000)
		Equal(b.grants, 1, "le pack ne s'achète jamais deux fois")
	end)

	test("Reçu : identifiant invalide ou réservé refusé ; erreur d'attribution -> NotProcessedYet", function()
		local b = bench()
		Equal((receipt(b, nil)), "NotProcessedYet")
		Equal((receipt(b, "")), "NotProcessedYet")
		Equal((receipt(b, "~pkBuy")), "NotProcessedYet")
		Equal((receipt(b, string.rep("a", 65))), "NotProcessedYet")
		Equal(b.grants, 0)
		local decision, detail = RobuxShopRules.ProcessReceipt({
			purchases = {},
			purchaseId = "P-7",
			now = NOW,
			pending = {},
			grant = function(): (boolean, string?)
				error("boum")
			end,
			save = function(): boolean
				return true
			end,
		})
		Equal(decision, "NotProcessedYet")
		Equal(detail, "GrantError")
	end)

	test("Historique : au plus ReceiptHistoryMax reçus, les plus anciens sortent, l'état du pack reste", function()
		local purchases: { [string]: number } = {}
		RobuxShopRules.WritePack(purchases, offered(NOW))
		for i = 1, 40 do
			RobuxShopRules.AddReceipt(purchases, `R{i}`, NOW + i, 32)
		end
		Equal(#RobuxShopRules.Receipts(purchases), 32)
		Nil(purchases.R1, "le plus ancien est sorti")
		True(purchases.R40 ~= nil, "le plus récent est gardé")
		Equal(RobuxShopRules.ReadPack(purchases).offeredAt, NOW, "clé réservée jamais retirée")
		-- Relecture QA M5 : 4 reçus gardés par défaut (budget de sauvegarde DEC-065, pire cas mesuré par SaveV8.spec).
		Equal(Monetization.ReceiptHistoryMax, 4)
		local defaults: { [string]: number } = {}
		RobuxShopRules.WritePack(defaults, offered(NOW))
		for i = 1, 40 do
			RobuxShopRules.AddReceipt(defaults, `D{i}`, NOW + i)
		end
		Equal(#RobuxShopRules.Receipts(defaults), 4, "au plus 4 reçus par défaut")
		True(defaults.D40 ~= nil and defaults.D37 ~= nil and defaults.D36 == nil, "les 4 plus récents")
		Equal(RobuxShopRules.ReadPack(defaults).offeredAt, NOW, "état du pack gardé")
	end)

	test("m-2 : un reçu pas encore écrit (pending) n'est jamais évincé de l'historique", function()
		local purchases: { [string]: number } = {}
		local pending: { [string]: boolean } = { P1 = true, P2 = true }
		RobuxShopRules.AddReceipt(purchases, "P1", NOW + 1, 4, pending)
		RobuxShopRules.AddReceipt(purchases, "P2", NOW + 2, 4, pending)
		for i = 3, 10 do
			RobuxShopRules.AddReceipt(purchases, `R{i}`, NOW + i, 4, pending)
		end
		True(purchases.P1 ~= nil and purchases.P2 ~= nil, "les reçus en vol restent")
		Equal(#RobuxShopRules.Receipts(purchases), 4, "les autres sortent toujours (2 en vol + 2 plus récents)")
		True(purchases.R10 ~= nil and purchases.R9 ~= nil and purchases.R8 == nil)
		-- Tous en vol : l'historique dépasse la borne plutôt que d'évincer (passager).
		local all: { [string]: number } = {}
		local inFlight: { [string]: boolean } = {}
		for i = 1, 6 do
			inFlight[`F{i}`] = true
			RobuxShopRules.AddReceipt(all, `F{i}`, NOW + i, 4, inFlight)
		end
		Equal(#RobuxShopRules.Receipts(all), 6, "aucun reçu en vol évincé")
		-- Écritures confirmées : le reçu suivant ramène l'historique à la borne.
		table.clear(inFlight)
		RobuxShopRules.AddReceipt(all, "F7", NOW + 7, 4, inFlight)
		Equal(#RobuxShopRules.Receipts(all), 4)
		-- ProcessReceipt passe bien ses reçus en vol à AddReceipt.
		local history: { [string]: number } = {}
		local inMemory: { [string]: boolean } = {}
		for i = 1, 5 do
			RobuxShopRules.ProcessReceipt({
				purchases = history,
				purchaseId = `Q{i}`,
				now = NOW + i,
				pending = inMemory,
				grant = function(): (boolean, string?)
					return true, nil
				end,
				save = function(): boolean
					return false -- écriture ratée : le reçu reste en vol
				end,
				max = 4,
			})
		end
		True(history.Q1 ~= nil, "Q1 en vol : jamais évincé par Q5")
		Equal(#RobuxShopRules.Receipts(history), 5)
	end)

	-- ===== Sauvegarde =====

	test(
		"Sauvegarde : état du pack dans processedPurchases, gardé par la migration et le codage (aucune version)",
		function()
			local data = PlayerData.Default(NOW)
			local pack: RobuxShop.PackSave =
				{ offeredAt = NOW - 10, boughtAt = NOW - 5, deliveredAt = NOW - 4, boostLeft = 1234, thermosOwed = 2 }
			RobuxShopRules.WritePack(data.processedPurchases, pack)
			RobuxShopRules.AddReceipt(data.processedPurchases, "ABCDEF0123", NOW - 5)
			local encoded = PlayerData.Encode(data)
			local back, err = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
			Nil(err)
			local read = RobuxShopRules.ReadPack((back :: any).processedPurchases)
			Equal(read.offeredAt, pack.offeredAt)
			Equal(read.boughtAt, pack.boughtAt)
			Equal(read.deliveredAt, pack.deliveredAt)
			Equal(read.boostLeft, 1234)
			Equal(read.thermosOwed, 2)
			True((back :: any).processedPurchases.ABCDEF0123 ~= nil, "reçu gardé")
			Equal((back :: any).schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION, "aucune nouvelle version du schéma")
		end
	)

	test("Sauvegarde : lecture défensive (négatif, décimal, texte, ×2 et thermos au-delà de la Config)", function()
		local read = RobuxShopRules.ReadPack({
			["~pkOffer"] = -5,
			["~pkBuy"] = 12.5,
			["~pkX2"] = 999_999,
			["~pkTh"] = 50,
		} :: any)
		Equal(read.offeredAt, 0)
		Equal(read.boughtAt, 0)
		Equal(read.boostLeft, PACK.BoostPlayMinutes * 60)
		Equal(read.thermosOwed, PACK.Thermos)
		local purchases: { [string]: number } = { ["~pkX2"] = 10 }
		RobuxShopRules.WritePack(purchases, RobuxShopRules.ReadPack({}))
		Nil(purchases["~pkX2"], "valeur nulle : clé retirée")
	end)

	-- ===== Fenêtre de 7 jours réels (DEC-135, WindowHours = 168) =====

	test("Minuteur 7 jours : caché avant la 1re proposition, proposé 168 h, puis expiré pour toujours", function()
		local hidden = RobuxShopRules.ReadPack({})
		Equal(RobuxShopRules.Status(hidden, NOW), "Hidden")
		local ok0, refusal0 = RobuxShopRules.CanBuyPack(hidden, NOW)
		Equal(ok0, false)
		Equal(refusal0, "Phase")
		local pack = offered(NOW)
		Equal(RobuxShopRules.OfferEndsAt(pack), NOW + WEEK)
		Equal(RobuxShopRules.Status(pack, NOW + 24 * HOUR), "Offered", "encore proposé après 24 h")
		Equal(RobuxShopRules.Status(pack, NOW + WEEK - 1), "Offered")
		True((RobuxShopRules.CanBuyPack(pack, NOW + WEEK - 1)))
		Equal(RobuxShopRules.Status(pack, NOW + WEEK), "Expired")
		local ok1, refusal1 = RobuxShopRules.CanBuyPack(pack, NOW + WEEK)
		Equal(ok1, false)
		Equal(refusal1, "Unavailable")
		-- Une nouvelle proposition ne relance pas le minuteur.
		local again, changed = RobuxShopRules.StartOffer(pack, NOW + WEEK + 6 * HOUR)
		Equal(changed, false)
		Equal(again.offeredAt, NOW)
		Equal(RobuxShopRules.Status(again, NOW + WEEK + 6 * HOUR), "Expired", "ne revient jamais")
	end)

	test(
		"Minuteur 7 jours : date sauvegardée dans le futur ramenée à maintenant (jamais plus de 7 jours)",
		function()
			local future = RobuxShopRules.ReadPack({ ["~pkOffer"] = NOW + 10 * HOUR })
			local fixed, changed = RobuxShopRules.StartOffer(future, NOW)
			True(changed)
			Equal(fixed.offeredAt, NOW)
		end
	)

	test("Achat : une seule fois ; un reçu arrivé après la fenêtre est quand même accordé", function()
		local pack = offered(NOW)
		local ok, bought = RobuxShopRules.MarkBought(pack, NOW + WEEK + 30)
		True(ok, "fenêtre d'achat ouverte à la dernière minute : le joueur a payé")
		Equal(RobuxShopRules.Status(bought, NOW + WEEK + 24 * HOUR), "Bought")
		Equal(bought.thermosOwed, PACK.Thermos)
		local again, _, refusal = RobuxShopRules.MarkBought(bought, NOW + WEEK + HOUR)
		Equal(again, false)
		Equal(refusal, "Owned")
		local okBuy, refusalBuy = RobuxShopRules.CanBuyPack(bought, NOW + HOUR)
		Equal(okBuy, false)
		Equal(refusalBuy, "Owned")
	end)

	-- ===== Versement =====

	test("Versement : max(500 €, 20 min de base) ; base = R_ref / 1,5 ; une seule fois", function()
		Equal(RobuxShopRules.BaseCentsPerMinute(60_000), 40_000)
		Equal(RobuxShopRules.BaseCentsPerMinute(0 / 0), 0)
		Equal(RobuxShopRules.PackCents(0, false), PACK.MinCents, "plancher de 500 €")
		Equal(RobuxShopRules.PackCents(1_000, false), PACK.MinCents, "20 × 10 € < 500 €")
		Equal(RobuxShopRules.PackCents(40_000, false), 800_000, "20 min de 400 €")
		local _, bought = RobuxShopRules.MarkBought(offered(NOW), NOW)
		local ok, out, cents, boost = RobuxShopRules.Deliver(bought, NOW + 5, 40_000, false)
		True(ok)
		Equal(cents, 800_000)
		Equal(boost, 30 * 60)
		Equal(out.boostLeft, 30 * 60)
		local again = RobuxShopRules.Deliver(out, NOW + 6, 40_000, false)
		Equal(again, false, "jamais versé deux fois")
		local notBought = RobuxShopRules.Deliver(offered(NOW), NOW, 40_000, false)
		Equal(notBought, false)
	end)

	test("Versement : propriétaire du pass ×2 = 50 min de base en €, aucun ×2 du pack (jamais ×4)", function()
		local _, bought = RobuxShopRules.MarkBought(offered(NOW), NOW)
		local ok, out, cents, boost = RobuxShopRules.Deliver(bought, NOW, 40_000, true)
		True(ok)
		Equal(cents, (20 + 30) * 40_000)
		Equal(boost, 0)
		Equal(out.boostLeft, 0)
		Equal(RobuxShopRules.GroupMultiplier(out, 1), 1, "aucun ×2 du pack pour le propriétaire du pass")
	end)

	-- ===== ×2 du pack dans le groupe des temporaires =====

	test("×2 du pack : le plus fort s'applique, le ×2 attend sans perdre de secondes, jamais de produit", function()
		local _, bought = RobuxShopRules.MarkBought(offered(NOW), NOW)
		local _, pack = RobuxShopRules.Deliver(bought, NOW, 40_000, false)
		Equal(RobuxShopRules.GroupMultiplier(pack, 1), 2, "seul : ×2")
		Equal(RobuxShopRules.GroupMultiplier(pack, 1.5), 2, "Coup de feu ×1,5 : ×2 du pack (jamais ×3)")
		Equal(RobuxShopRules.GroupMultiplier(pack, 2), 2, "Fête ×2 : ×2 (jamais ×4)")
		Equal(RobuxShopRules.GroupMultiplier(pack, 5), 5, "boost gagné ×5 : ×5")
		Equal(RobuxShopRules.TickBoost(pack, 5, 60).boostLeft, 30 * 60, "×5 actif : le ×2 attend")
		Equal(RobuxShopRules.TickBoost(pack, 2, 60).boostLeft, 30 * 60, "Fête ×2 : le ×2 attend")
		Equal(RobuxShopRules.TickBoost(pack, 1, 60).boostLeft, 29 * 60, "seul : il s'use")
		local undelivered = RobuxShopRules.ReadPack({ ["~pkBuy"] = NOW, ["~pkX2"] = 600 })
		Equal(RobuxShopRules.GroupMultiplier(undelivered, 1), 1, "rien avant le versement (carnet)")
		True(RobuxShopRules.GroupMultiplier(pack, 1e9) <= Monetization.Budget.TempGroupCap)
	end)

	test("Pass ×2 acheté après 18 min de ×2 du pack : 12 min de base en €, ×2 du pack arrêté", function()
		local _, bought = RobuxShopRules.MarkBought(offered(NOW), NOW)
		local _, pack = RobuxShopRules.Deliver(bought, NOW, 40_000, false)
		for _ = 1, 18 * 60 do
			pack = RobuxShopRules.TickBoost(pack, 1, 1)
		end
		Equal(pack.boostLeft, 12 * 60)
		local out, cents, seconds = RobuxShopRules.ConvertBoost(pack, 40_000)
		Equal(seconds, 12 * 60)
		Equal(cents, 12 * 40_000, "prorata : 12 min restantes = 12 min de recette de base")
		Equal(out.boostLeft, 0)
		Equal(RobuxShopRules.GroupMultiplier(out, 1), 1)
		local again, cents2 = RobuxShopRules.ConvertBoost(out, 40_000)
		Equal(cents2, 0, "idempotent")
		Equal(again.boostLeft, 0)
		-- Valeurs simulées (COFFRES_V7 §17.1) : 29, 24, 12, 1 min restantes -> autant de minutes de base.
		for _, minutes in { 29, 24, 12, 1 } do
			local state = table.clone(pack)
			state.boostLeft = minutes * 60
			local _, c = RobuxShopRules.ConvertBoost(state, 40_000)
			Equal(c, minutes * 40_000, `{minutes} min`)
		end
	end)

	-- ===== Budget des multiplicateurs (COFFRES_V7 §18) =====

	test("Budget : pass ×2 × radio × VIP <= 2,20 ; VIP sans argent ; garde earnRate bornée au budget", function()
		local radio = SpendRules.Permanent(true)
		Near(radio, 1.10, 1e-9)
		True(Monetization.X2.Multiplier * radio * Monetization.Vip.MoneyFactor <= Monetization.Budget.Permanent + 1e-9)
		Equal(Monetization.Vip.MoneyFactor, 1, "VIP : aucun effet d'argent")
		Near(RobuxShopRules.PassFactor(true, true, radio) * radio, 2.20, 1e-9)
		Equal(RobuxShopRules.PassFactor(true, false, 1), 2)
		Equal(RobuxShopRules.PassFactor(false, true, 1), 1)
		Equal(RobuxShopRules.PassFactor(false, false, radio), 1)
		True(RobuxShopRules.PassFactor(true, true, 1.5) * 1.5 <= Monetization.Budget.Permanent + 1e-9, "borné")
		Near(
			EconomyRules.PermanentSpendFactor({
				level = 1,
				treeShare = 0,
				spendMultiplier = 1,
				night = false,
				rush = false,
				bus = false,
				permanentFactor = 5,
			}),
			Monetization.Budget.Permanent,
			1e-9
		)
	end)

	test("Budget : groupe des temporaires <= ×5 (MaxMultiplier) ; affiche × soir violet <= ×1,44", function()
		Equal(Monetization.Budget.TempGroupCap, EconomyRenown.Boosts.MaxMultiplier)
		True(PACK.BoostMult <= Monetization.Budget.TempGroupCap)
		local spend = (1 + ItemCapabilities.Potions.AffluencePct / 100) * (1 + Evenings.Purple.SpendPct / 100)
		True(spend <= Monetization.Budget.TempSpendCap + 1e-9, `affiche × soir = {spend}`)
		True(SpendRules.MaxFactor <= 2, "borne de SpendRules inchangée (radio × affiche × soir)")
		True(EconomyShop.Surprises.PotionStackMax >= PACK.Thermos, "3 thermos tiennent dans une réserve vide")
	end)

	-- ===== Argent =====

	test('Raison "Pack" : connue, ni recette ni prime (hors BonusCap), ni publique ; analyse IAP', function()
		True(EconomyTypes.CreditReasons.Pack == true)
		Equal(EconomyRules.CountsAsEarned("Pack"), false)
		Equal(EconomyRules.CountsAsBonus("Pack"), false)
		Equal(EconomyRules.IsPublicCreditReason("Pack"), false, "jamais par Credit public")
		local flow, kind = AnalyticsRules.Classify("Pack", 50_000)
		Equal(flow, "Source")
		Equal(kind, "IAP")
	end)

	-- ===== Relecture QA du 2026-12-10 (docs/reports/qa-boutique-quetes-horsligne-2026-12-10.md) =====

	test(
		"B1 / DEC-120 : motoneige « Pionnier » Divine au catalogue, exclusive au pack (ni coffre ni vitrine)",
		function()
			local id = PACK.SledItemId
			Equal(id, "SnowmobPioneer")
			local entry = Catalog.ById[id]
			assert(entry, "objet du catalogue")
			Equal(entry.rarity, "Divine", "version Divine (DEC-120)")
			Equal(entry.equip, "SkinSnowmob", "habillage de la motoneige")
			True(table.find(Snowmobile.Unlock.ItemEquips, "SkinSnowmob") ~= nil, "l'habillage débloque la motoneige")
			True(Catalog.ExclusiveIds[id] == true, "objet exclusif")
			Equal(Catalog.Index[id], 124, "rang neuf 124 (à la fin de l'ordre figé à sa création)")
			for _, item in EconomyShop.Items do
				True(item.id ~= id, "jamais tirée en coffre ni vendue en vitrine (Items)")
			end
			True(
				entry.capability ~= nil and not Chest.MoneyKinds[(entry.capability :: any).kind],
				"aucune capacité d'argent"
			)
			Equal(#LiveChecks.Catalog(), 0, table.concat(LiveChecks.Catalog(), " ; "))
		end
	)

	test(
		"B1 : reçu du pack par GrantPack au palier 1 : motoneige conduisible tout de suite, même écriture",
		function()
			local s = shop()
			Equal(SnowmobileRules.IsUnlockedFor(1, s.collection), false, "palier 1 sans pack : verrouillée")
			local decision, detail, result = buyPack(s, "PK-1")
			Equal(decision, "Granted")
			Equal(detail, "Saved")
			assert(result, "résultat de l'attribution")
			Equal(result.kind, "Bought")
			True(result.sled, "motoneige donnée dans le même pas")
			True(s.collection.owned[PACK.SledItemId] == true)
			True(s.collection.owned.PalPtarmigan == true, "le reste de la collection est gardé")
			Equal(SnowmobileRules.IsUnlockedFor(1, s.collection), true, "palier 1 : conduisible tout de suite")
			local disk = s.disk :: any
			True(
				disk.owned[PACK.SledItemId] == true and disk.purchases["PK-1"] ~= nil,
				"motoneige et reçu : même écriture"
			)
			True(RobuxShopRules.OwnsSled(s.collection))
			-- Écriture ratée : tout reste en mémoire avec le reçu, le renvoi n'attribue pas une 2e fois.
			local f = shop()
			f.saveOk = false
			Equal((buyPack(f, "PK-2")), "NotProcessedYet")
			True(f.collection.owned[PACK.SledItemId] == true and f.pending["PK-2"] == true)
			f.saveOk = true
			local again, againDetail = buyPack(f, "PK-2")
			Equal(again, "Granted")
			Equal(againDetail, "Saved")
			Equal(#f.pays, 1, "un seul versement")
			True((f.disk :: any).owned[PACK.SledItemId] == true)
		end
	)

	test(
		"Versement réel (GrantPack -> DeliverPack -> payeur « Pack ») : montant, ×2, thermos, refus défait",
		function()
			local s = shop()
			local _, _, result = buyPack(s, "PK-3")
			assert(result, "résultat")
			True(result.delivered, "carnet atteint, pass ×2 connu : versé à l'achat")
			Equal(result.cents, 800_000, "max(500 €, 20 min de 400 €)")
			Equal(result.boostSeconds, 30 * 60)
			Equal(s.pays[1], 800_000)
			Equal(#s.pays, 1)
			Equal(s.thermosGiven, PACK.Thermos)
			local pack = RobuxShopRules.ReadPack(s.purchases)
			True(pack.deliveredAt > 0 and pack.boostLeft == 30 * 60 and pack.thermosOwed == 0)
			Equal((RobuxShopRules.DeliverPack(shopCtx(s))), false, "jamais versé deux fois")
			Equal(#s.pays, 1)
			-- Petite recette : plancher de 500 €.
			local small = shop()
			small.base = 1_000
			local _, _, smallResult = buyPack(small, "PK-4")
			Equal((smallResult :: any).cents, PACK.MinCents)
			-- Payeur refusé : état « versé » défait, achat et motoneige gardés ; nouvel essai : versé une fois.
			local r = shop()
			r.payOk = false
			local _, _, refused = buyPack(r, "PK-5")
			assert(refused, "résultat")
			True(refused.creditRefused and not refused.delivered and refused.sled)
			local rp = RobuxShopRules.ReadPack(r.purchases)
			True(rp.boughtAt > 0 and rp.deliveredAt == 0 and rp.boostLeft == 0, "état versé défait")
			r.payOk = true
			local delivered, cents = RobuxShopRules.DeliverPack(shopCtx(r))
			True(delivered)
			Equal(cents, 800_000)
			Equal(#r.pays, 1)
			-- Payeur en erreur : traité comme un refus (jamais « versé » sans crédit).
			local e = shop()
			e.payErrors = true
			local _, _, errored = buyPack(e, "PK-6")
			True((errored :: any).creditRefused)
			Equal(RobuxShopRules.ReadPack(e.purchases).deliveredAt, 0)
			-- Avant le carnet ou pass ×2 inconnu : rien versé ; propriétaire du pass : 50 min en €, aucun ×2.
			local early = shop()
			early.carnet = false
			local _, _, deferred = buyPack(early, "PK-7")
			True(not (deferred :: any).delivered and #early.pays == 0, "achat avant le carnet : prime en attente")
			True((deferred :: any).sled, "motoneige donnée quand même (DEC-120)")
			early.carnet = true
			early.x2Known = false
			Equal((RobuxShopRules.DeliverPack(shopCtx(early))), false, "pass ×2 inconnu : attend")
			early.x2Known = true
			early.ownsX2 = true
			local ok2, cents2, boost2 = RobuxShopRules.DeliverPack(shopCtx(early))
			True(ok2)
			Equal(cents2, 50 * 40_000)
			Equal(boost2, 0)
			-- Réserve de thermos presque pleine : 1 donné, 2 en attente, donnés plus tard.
			local t = shop()
			t.thermosRoom = 1
			buyPack(t, "PK-8")
			Equal(RobuxShopRules.ReadPack(t.purchases).thermosOwed, PACK.Thermos - 1)
			t.thermosRoom = 99
			Equal(RobuxShopRules.GiveOwedThermos(shopCtx(t)), PACK.Thermos - 1)
			Equal(RobuxShopRules.ReadPack(t.purchases).thermosOwed, 0)
		end
	)

	test(
		"M2 / DEC-121 : 2e reçu du pack accordé, argent du pack versé (« Compensate ») ; « Refuse » garde le refus",
		function()
			Equal(Monetization.DuplicatePackReceipt, "Compensate", "validé par le créateur (DEC-121)")
			local s = shop()
			buyPack(s, "PK-A")
			local decision, detail, result = buyPack(s, "PK-B")
			Equal(decision, "Granted", "jamais NotProcessedYet pour toujours (Roblox ne rembourse pas)")
			Equal(detail, "Saved")
			assert(result, "résultat")
			Equal(result.kind, "Compensated")
			Equal(result.cents, RobuxShopRules.PackCents(40_000, false), "max(500 €, 20 min de base)")
			Equal(s.cents, 800_000 * 2, "prime du 1er achat + argent du pack du 2e")
			True(s.purchases["PK-B"] ~= nil, "2e reçu inscrit")
			Equal((buyPack(s, "PK-B")), "Granted", "renvoi : Duplicate")
			Equal(#s.pays, 2, "jamais recrédité")
			-- Propriétaire du pass ×2 : argent du pack seulement (pas la compensation de 30 min).
			local x2 = shop()
			x2.ownsX2 = true
			buyPack(x2, "PK-C")
			local _, _, comp = buyPack(x2, "PK-D")
			Equal((comp :: any).cents, 20 * 40_000)
			-- Payeur refusé : NotProcessedYet, reçu NON inscrit (Roblox le renverra), puis accordé une fois.
			local f = shop()
			buyPack(f, "PK-E")
			f.payOk = false
			local refusedDecision, refusedDetail = buyPack(f, "PK-F")
			Equal(refusedDecision, "NotProcessedYet")
			Equal(refusedDetail, "Refused:CompensateFailed")
			Nil(f.purchases["PK-F"])
			f.payOk = true
			Equal((buyPack(f, "PK-F")), "Granted")
			Equal(#f.pays, 2)
			-- « Refuse » : comportement d'avant (rien versé, reçu non inscrit).
			local r = shop()
			buyPack(r, "PK-G", "Refuse")
			local refuseDecision, refuseDetail = buyPack(r, "PK-H", "Refuse")
			Equal(refuseDecision, "NotProcessedYet")
			Equal(refuseDetail, "Refused:Owned")
			Nil(r.purchases["PK-H"])
			Equal(#r.pays, 1)
		end
	)

	test("M2 : verrou du pack jusqu'au traitement du reçu (aucune 2e fenêtre d'achat)", function()
		local pack = offered(NOW)
		True((RobuxShopRules.CanBuyPack(pack, NOW + 10)), "proposé : achetable")
		local ok, refusal = RobuxShopRules.CanBuyPack(pack, NOW + 10, true)
		Equal(ok, false)
		Equal(refusal, "Busy", "reçu attendu : refus")
		local _, bought = RobuxShopRules.MarkBought(pack, NOW + 20)
		local _, boughtRefusal = RobuxShopRules.CanBuyPack(bought, NOW + 30, true)
		Equal(boughtRefusal, "Owned", "reçu traité : déjà acheté")
		Equal(RobuxShopRules.ReceiptAwaited(nil, 100), false, "rien d'attendu")
		Equal(RobuxShopRules.ReceiptAwaited(100, 100), true)
		Equal(RobuxShopRules.ReceiptAwaited(100, 100 + Monetization.PackReceiptWaitSeconds - 1), true)
		Equal(RobuxShopRules.ReceiptAwaited(100, 100 + Monetization.PackReceiptWaitSeconds), false, "filet borné")
		Equal(RobuxShopRules.ReceiptAwaited(0 / 0, 100), false)
		True(Monetization.PackReceiptWaitSeconds >= Monetization.PromptTimeoutSeconds)
	end)

	test("M3 : le hors ligne attend la possession du pass ×2 (10 s au plus) ; le pass double le plafond", function()
		Equal(Monetization.OfflinePassWaitSeconds, 10)
		Equal(OfflineRules.PassWaitOver(true, 0), true, "possession connue : règlement tout de suite")
		Equal(OfflineRules.PassWaitOver(false, 0), false, "inconnue : attendre")
		Equal(OfflineRules.PassWaitOver(false, 9.9), false)
		Equal(OfflineRules.PassWaitOver(false, 10), true, "délai borné")
		Equal(OfflineRules.PassWaitOver(false, 0 / 0), true, "temps invalide : ne jamais bloquer")
		Equal(OfflineRules.PassWaitOver(false, 3, 2), true)
		True(OfflineRules.CreditCap(5, 2) > OfflineRules.CreditCap(5, 1), "plafond plus haut avec le pass ×2")
	end)

	test("M4 : possession inconnue réessayée sans fin, recul exponentiel borné", function()
		Equal(RobuxShopRules.OwnershipRetryDelay(1), Monetization.OwnershipRetrySeconds)
		Equal(RobuxShopRules.OwnershipRetryDelay(2), 2 * Monetization.OwnershipRetrySeconds)
		Equal(RobuxShopRules.OwnershipRetryDelay(3), 4 * Monetization.OwnershipRetrySeconds)
		local previous = 0
		for attempt = 1, 200 do
			local delay = RobuxShopRules.OwnershipRetryDelay(attempt)
			True(delay >= previous and delay <= Monetization.OwnershipRetryMaxSeconds, `essai {attempt} : {delay} s`)
			previous = delay
		end
		Equal(RobuxShopRules.OwnershipRetryDelay(10), Monetization.OwnershipRetryMaxSeconds, "plafond atteint")
		Equal(RobuxShopRules.OwnershipRetryDelay(0 / 0), Monetization.OwnershipRetrySeconds)
		Nil((Monetization :: any).OwnershipMaxRetries, "plus de nombre maximal d'essais")
	end)

	test(
		"m1 : ×2 du pack ignoré pour un propriétaire du pass ×2 (jamais ×4, même conversion refusée)",
		function()
			local _, bought = RobuxShopRules.MarkBought(offered(NOW), NOW)
			local _, pack = RobuxShopRules.Deliver(bought, NOW, 40_000, false)
			Equal(RobuxShopRules.GroupMultiplier(pack, 1, false), 2)
			Equal(RobuxShopRules.GroupMultiplier(pack, 1, true), 1, "pass ×2 : le ×2 du pack ne s'applique pas")
			Equal(RobuxShopRules.BoostApplies(pack, 1, true), false)
			Equal(RobuxShopRules.TickBoost(pack, 1, 60, true).boostLeft, 30 * 60, "ses secondes restent (conversion)")
			Equal(RobuxShopRules.GroupMultiplier(pack, 1), 2, "sans le 3e argument : inchangé")
		end
	)

	test("m7 : ×2 du pack : sauvegarde demandée toutes les 30 s consommées et à la fin", function()
		Equal(Monetization.BoostSaveEverySeconds, 30)
		local checkpoints = 0
		local left = RobuxShopRules.BoostSecondsMax()
		while left > 0 do
			if RobuxShopRules.BoostCheckpoint(left, left - 1) then
				checkpoints += 1
			end
			left -= 1
		end
		Equal(checkpoints, RobuxShopRules.BoostSecondsMax() // 30, "une demande par tranche de 30 s")
		Equal(RobuxShopRules.BoostCheckpoint(1, 0), true, "fin du ×2")
		Equal(RobuxShopRules.BoostCheckpoint(0, 0), false)
		Equal(RobuxShopRules.BoostCheckpoint(1800, 1799), false)
		Equal(RobuxShopRules.BoostCheckpoint(1771, 1770), true)
	end)
end
