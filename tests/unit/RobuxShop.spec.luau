--!strict
-- RobuxShop.spec : boutique Robux du lancement (DEC-101, DEC-107, DEC-118 ; COFFRES_V7 §17, §18) : reçus idempotents (doublé, avant chargement, écriture ratée, refus), état du pack dans la sauvegarde, fenêtre de 24 h réelles, versement, ×2 du pack dans le groupe des temporaires, pass ×2 acheté pendant le ×2 du pack (prorata en €), budget des multiplicateurs, raison "Pack", drapeau éteint. Propriétaire : lead-luau-developer.
-- Modules PURS seulement : Utilities/RobuxShopRules, Config/Monetization, Types/PlayerData, Utilities/EconomyRules,
-- Utilities/AnalyticsRules. Les services (MarketplaceService, SaveAsync réel, enseigne, prix GetProductInfo) se
-- vérifient en Play avec MET_Debug (RobuxShopOn, RobuxReceipt, RobuxPass, RobuxShop).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AnalyticsRules = require(ReplicatedStorage.Shared.Utilities.AnalyticsRules)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local EconomyRules = require(ReplicatedStorage.Shared.Utilities.EconomyRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local EconomyTypes = require(ReplicatedStorage.Shared.Types.Economy)
local Evenings = require(ReplicatedStorage.Shared.Config.Evenings)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RobuxShop = require(ReplicatedStorage.Shared.Types.RobuxShop)
local RobuxShopRules = require(ReplicatedStorage.Shared.Utilities.RobuxShopRules)
local SpendRules = require(ReplicatedStorage.Shared.Utilities.SpendRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local HOUR = 3600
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
		Equal(PACK.WindowHours, 24)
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

	test("Reçu avant le chargement du profil : NotProcessedYet, rien d'attribué", function()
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
		Equal(Monetization.ReceiptHistoryMax, 32)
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

	-- ===== Fenêtre de 24 h réelles =====

	test("Minuteur 24 h : caché avant la 1re proposition, proposé 24 h, puis expiré pour toujours", function()
		local hidden = RobuxShopRules.ReadPack({})
		Equal(RobuxShopRules.Status(hidden, NOW), "Hidden")
		local ok0, refusal0 = RobuxShopRules.CanBuyPack(hidden, NOW)
		Equal(ok0, false)
		Equal(refusal0, "Phase")
		local pack = offered(NOW)
		Equal(RobuxShopRules.OfferEndsAt(pack), NOW + 24 * HOUR)
		Equal(RobuxShopRules.Status(pack, NOW + 24 * HOUR - 1), "Offered")
		True((RobuxShopRules.CanBuyPack(pack, NOW + 24 * HOUR - 1)))
		Equal(RobuxShopRules.Status(pack, NOW + 24 * HOUR), "Expired")
		local ok1, refusal1 = RobuxShopRules.CanBuyPack(pack, NOW + 24 * HOUR)
		Equal(ok1, false)
		Equal(refusal1, "Unavailable")
		-- Une nouvelle proposition ne relance pas le minuteur.
		local again, changed = RobuxShopRules.StartOffer(pack, NOW + 30 * HOUR)
		Equal(changed, false)
		Equal(again.offeredAt, NOW)
		Equal(RobuxShopRules.Status(again, NOW + 30 * HOUR), "Expired", "ne revient jamais")
	end)

	test("Minuteur 24 h : date sauvegardée dans le futur ramenée à maintenant (jamais plus de 24 h)", function()
		local future = RobuxShopRules.ReadPack({ ["~pkOffer"] = NOW + 10 * HOUR })
		local fixed, changed = RobuxShopRules.StartOffer(future, NOW)
		True(changed)
		Equal(fixed.offeredAt, NOW)
	end)

	test("Achat : une seule fois ; un reçu arrivé après la fenêtre est quand même accordé", function()
		local pack = offered(NOW)
		local ok, bought = RobuxShopRules.MarkBought(pack, NOW + 24 * HOUR + 30)
		True(ok, "fenêtre d'achat ouverte à 23:59 : le joueur a payé")
		Equal(RobuxShopRules.Status(bought, NOW + 48 * HOUR), "Bought")
		Equal(bought.thermosOwed, PACK.Thermos)
		local again, _, refusal = RobuxShopRules.MarkBought(bought, NOW + 25 * HOUR)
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
end
