--!strict
-- ChestBonusService : bonus des coffres (DEC-136 point 2, docs/design/BONUS_COFFRES.md) : 1 bonus par coffre ouvert, tiré par le serveur dans la table du coffre, donné dans le MÊME pas que l'objet ; liste affichée du joueur ; plafond d'argent du jour ; aurore offerte ; bon de réduction (éteint). Propriétaire : lead-luau-developer.
--
-- Garanties :
-- - Appelé par ChestService SEULEMENT (Open, Buy, OpenIce), juste APRÈS l'écriture de l'objet, sans yield : objet et
--   bonus sont écrits dans le même pas synchrone (aucune sauvegarde ne peut passer entre les deux).
-- - QA-B1 (2026-12-11) : le contexte (charges, aurore prête, réserve, plafond) est pris AVANT l'écriture de l'objet
--   (Snapshot), puis passé à Grant : l'objet tiré ne change jamais le bonus affiché (afficher = tirer). Charges d'une
--   potion que l'objet a déjà remplies : jusqu'à la borne du format (ChestBonusRules.FitPotion), sinon repli en éclats.
-- - Aucune Remote ne donne de bonus ; le client ne choisit rien. Coffre gagné, acheté en € ou en Robux : même table
--   (le chemin n'est pas un paramètre). Futur coffre en Robux : le reçu (PurchaseId) doit être inscrit dans ce même pas que l'ouverture
--   (objet + bonus), comme le pack dans RobuxShopRules.ProcessReceipt : un reçu rejoué ne redonne jamais le bonus.
-- - Tirage : Random du serveur ; résolution identique à la liste affichée (Utilities/ChestBonusRules.Resolve) : un bonus
--   qui ne peut pas servir devient ses éclats, et la liste le montrait déjà.
-- - Argent : AUCUN crédit. Fête et Grande Fête = boosts gratuits rangés dans la réserve (BoostService, ×2 sur ce que
--   paient les clients, plafond quotidien de la Fête inchangé) ; affiche = charge de potion (×1,2 sur la recette des
--   clients quand elle est lancée) ; bon = remise sur un prix. Plafond du jour : Config ChestBonus.DailyMoneyTenths.
-- - Seul écrivain de collection.chestBonus (`cb`). Écrit aussi collection.shards (éclats en plus, bornés au format) et
--   collection.potions (charges : la place est comptée sur PotionStackMax AVANT l'objet ; après l'objet, au plus
--   CollectionSave.Limits.PotionChargesMax ; la potion n'est PAS marquée possédée).
-- - Bon de −20 % : Config ChestBonus.CouponEnabled = false (DEC-136 question c : arrive à la 1re mise à jour). Éteint,
--   CouponBalance / CouponPrice rendent leurs entrées telles quelles et UseCoupon ne fait rien : aucun achat changé.
--
-- API (serveur) :
--   ChestBonusService.Snapshot(player): BonusContext?                   -- contexte pris AVANT l'objet (QA-B1)
--   ChestBonusService.Grant(player, viewKind, count, before?): { BonusResult }  -- bonus d'un lot (synchrone)
--   ChestBonusService.View(player, viewKind): BonusView?                -- liste affichée (ChestOdds.bonus)
--   ChestBonusService.ViewKey(player): string                           -- change quand la liste affichée change
--   ChestBonusService.HasAuroraGift(player): boolean
--   ChestBonusService.TakeAuroraGift(player): boolean                   -- ItemsV7Service (ConsumableUse "SkyAurora")
--   ChestBonusService.CouponBalance(player, cents): number              -- solde pour les contrôles « Funds » (prix plein)
--   ChestBonusService.CouponPrice(player, price): number                -- prix remisé si un bon est actif
--   ChestBonusService.UseCoupon(player, price, paid)                    -- bon consommé après un débit remisé réussi
--   ChestBonusService.GetDebugState(player): { [string]: any }
-- Attributs Player : ChestBonusMoneyLeft, ChestCoupon (bon allumé seulement), AuroraGift.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoostRules = require(Shared.Utilities.BoostRules)
local Chest = require(Shared.Types.Chest)
local ChestBonus = require(Shared.Types.ChestBonus)
local ChestBonusRules = require(Shared.Utilities.ChestBonusRules)
local ClientContract = require(Shared.Types.ClientContract)
local CollectionSave = require(Shared.Utilities.CollectionSave)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyShop = require(Shared.Config.EconomyShop)
local ItemCapabilities = require(Shared.Config.ItemCapabilities)
local Limits = require(Shared.Config.Limits)

local BoostService = require(script.Parent.BoostService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)

type BonusResult = ChestBonus.BonusResult
type BonusContext = ChestBonus.BonusContext

local PATTR = ClientContract.PlayerAttributes
local AURORA_ITEM = "SkyAurora"
local COUPON_SAVE_EVERY = 30 -- s de bon consommées entre deux demandes de sauvegarde

local ChestBonusService = {}

local rng = Random.new()
local stats = {
	draws = 0,
	converted = {} :: { [string]: number }, -- raison -> remplacements par des éclats
	given = {} :: { [string]: number }, -- bonus donné -> nombre
	anomalies = 0,
	couponsUsed = 0,
}
local couponTicks: { [Player]: number } = {}

local function dataOf(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data else nil
end

local function stateOf(data: any): ChestBonus.BonusState
	local collection = if data then data.collection else nil
	return ChestBonusRules.Sanitize(if typeof(collection) == "table" then collection.chestBonus else nil)
end

-- Contexte du joueur À CET INSTANT (Types/ChestBonus.BonusContext) ; nil si le profil manque.
local function contextOf(player: Player, data: any): BonusContext?
	if data == nil or typeof(data.collection) ~= "table" then
		return nil
	end
	local now = os.time()
	local collection = data.collection
	local totals = ProgressService.GetTreeTotals(player)
	local stock = if typeof(data.boosts) == "table" and typeof(data.boosts.stock) == "table"
		then data.boosts.stock
		else {}
	local boostRoom: { [string]: number } = {}
	for _, kind in { "Party", "Speed" } do
		boostRoom[kind] = math.max(0, BoostRules.StockMax(kind, totals) - (stock[kind] or 0))
	end
	local potions = if typeof(collection.potions) == "table" then collection.potions else {}
	local potionRoom: { [string]: number } = {}
	for _, id in CollectionSave.PotionIds do
		potionRoom[id] = math.max(0, EconomyShop.Surprises.PotionStackMax - (potions[id] or 0))
	end
	local owned = if typeof(collection.owned) == "table" then collection.owned else {}
	local auroraNext = if typeof(collection.auroraNext) == "number" then collection.auroraNext else 0
	return {
		now = now,
		state = stateOf(data),
		couponEnabled = EconomyShop.ChestBonus.CouponEnabled,
		itemsOn = FeatureGate.IsOn("ItemsV7", player),
		auroraOwnedReady = owned[AURORA_ITEM] == true and auroraNext <= now,
		boostRoom = boostRoom,
		potionRoom = potionRoom,
	}
end

local function setAttr(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function publish(player: Player, data: any)
	if player.Parent ~= Players then
		return
	end
	if data == nil or not FeatureGate.IsOn("Chests", player) then
		setAttr(player, PATTR.ChestBonusMoneyLeft, nil)
		setAttr(player, PATTR.ChestCoupon, nil)
		setAttr(player, PATTR.AuroraGift, nil)
		return
	end
	local state = stateOf(data)
	setAttr(player, PATTR.ChestBonusMoneyLeft, ChestBonusRules.MoneyLeft(state, os.time()))
	setAttr(player, PATTR.ChestCoupon, if EconomyShop.ChestBonus.CouponEnabled then state.couponLeft else nil)
	setAttr(player, PATTR.AuroraGift, state.aurora == 1)
end

local function count(map: { [string]: number }, key: string)
	map[key] = (map[key] or 0) + 1
end

-- Effet d'un bonus donné (synchrone). Argent, bon et aurore : dans l'état (`ctx.state`, écrit par l'appelant).
local function apply(player: Player, data: any, result: BonusResult)
	local spec = ChestBonusRules.Spec(result.give)
	if spec == nil then
		stats.anomalies += 1
		warn(`[ChestBonus] ANOMALIE bonus inconnu {result.give} (joueur {player.UserId})`)
		return
	end
	local collection = data.collection
	if spec.effect == "Shards" then
		local current = if typeof(collection.shards) == "number" then collection.shards else 0
		collection.shards = math.clamp(current + spec.amount, 0, Limits.SchemaMaxShards)
	elseif spec.effect == "Boost" then
		local given = BoostService.Grant(player, spec.target, spec.amount)
		if given < spec.amount then
			stats.anomalies += 1
			warn(
				`[ChestBonus] ANOMALIE {result.give} : {given}/{spec.amount} boost(s) donnés (joueur {player.UserId})`
			)
		end
	elseif spec.effect == "Potion" then
		-- QA-B1 : place vérifiée AVANT l'objet ; FitPotion a garanti que la borne du format tient ces charges.
		local potions = if typeof(collection.potions) == "table" then table.clone(collection.potions) else {}
		potions[spec.target] =
			math.min((potions[spec.target] or 0) + spec.amount, CollectionSave.Limits.PotionChargesMax)
		collection.potions = potions
	end
end

-- QA-B1 : contexte du joueur pris AVANT l'écriture de l'objet (ChestService), même pas synchrone que Grant.
function ChestBonusService.Snapshot(player: Player): BonusContext?
	return contextOf(player, dataOf(player))
end

-- Charges actuelles (après l'objet) d'une potion visée par `result` : bonus remplacé par son repli si la borne du
-- format ne les tient pas (ChestBonusRules.FitPotion).
local function fitPotion(data: any, result: BonusResult): BonusResult
	local potions = data.collection.potions
	local spec = ChestBonusRules.Spec(result.give)
	if spec == nil or spec.effect ~= "Potion" then
		return result
	end
	local current = if typeof(potions) == "table" then potions[spec.target] or 0 else 0
	local fitted = ChestBonusRules.FitPotion(result, current, CollectionSave.Limits.PotionChargesMax)
	if fitted ~= result then
		print(`[ChestBonus] {result.give} -> {fitted.give} : charges déjà au plafond du format après l'objet`)
	end
	return fitted
end

-- Bonus d'un lot de `count` coffres du genre affiché `viewKind` (Types/Chest.OddsViewKind), tirés un par un (le
-- contexte avance entre deux coffres : plafond du jour, réserve, aurore). Synchrone, sans yield. L'état est écrit
-- après CHAQUE coffre : une erreur au milieu ne laisse jamais un bonus d'argent sans son compte.
-- `before` (QA-B1) : contexte pris par Snapshot AVANT l'écriture de l'objet, dans le même pas ; absent : contexte
-- pris maintenant (repli, l'objet déjà écrit compte alors).
function ChestBonusService.Grant(
	player: Player,
	viewKind: string,
	amount: number,
	before: BonusContext?
): { BonusResult }
	local results: { BonusResult } = {}
	local data = dataOf(player)
	local ctx = before or contextOf(player, data)
	if data == nil or ctx == nil or typeof(amount) ~= "number" or amount ~= amount then
		return results
	end
	for _ = 1, math.clamp(math.floor(amount), 0, Chest.MaxOpenBatch) do -- QA m5 : constante unique
		local drawn = ChestBonusRules.Draw(viewKind, ctx, rng)
		if drawn == nil then
			break
		end
		local result = fitPotion(data, drawn)
		apply(player, data, result)
		ctx = ChestBonusRules.Advance(ctx, result)
		data.collection.chestBonus = ctx.state
		stats.draws += 1
		count(stats.given, result.give)
		if result.reason then
			count(stats.converted, result.reason)
		end
		table.insert(results, result)
	end
	if #results > 0 then
		PlayerDataService.MarkDirty(player)
		publish(player, data)
	end
	return results
end

function ChestBonusService.View(player: Player, viewKind: string): ChestBonus.BonusView?
	local ctx = contextOf(player, dataOf(player))
	if ctx == nil then
		return nil
	end
	return ChestBonusRules.View(viewKind, ctx)
end

-- Clé de ce qui change la liste affichée sans action du joueur (jour UTC, réserve, charges, aurore, ItemsV7, bon) :
-- ChestService renvoie les chances regardées quand elle change.
function ChestBonusService.ViewKey(player: Player): string
	local ctx = contextOf(player, dataOf(player))
	if ctx == nil then
		return ""
	end
	local rooms = {}
	for _, id in CollectionSave.PotionIds do
		table.insert(rooms, tostring(ctx.potionRoom[id] or 0))
	end
	return `{ChestBonusRules.MoneyLeft(ctx.state, ctx.now)}|{ctx.boostRoom.Party}|{ctx.boostRoom.Speed}|`
		.. `{table.concat(rooms, ",")}|{ctx.itemsOn}|{ctx.auroraOwnedReady}|{ctx.state.aurora}|{ctx.state.couponLeft > 0}`
end

-- ===== Aurore offerte (ItemsV7Service, Remote ConsumableUse "SkyAurora") =====

function ChestBonusService.HasAuroraGift(player: Player): boolean
	return stateOf(dataOf(player)).aurora == 1
end

-- Consomme l'aurore offerte (synchrone ; l'appelant a déjà vérifié le ciel). false : aucune aurore offerte.
function ChestBonusService.TakeAuroraGift(player: Player): boolean
	local data = dataOf(player)
	local state = stateOf(data)
	if data == nil or state.aurora ~= 1 then
		return false
	end
	state.aurora = 0
	data.collection.chestBonus = state
	PlayerDataService.MarkDirty(player)
	publish(player, data)
	return true
end

-- ===== Bon de réduction (V1Service, VillageService, SummitService) : sans effet tant qu'il est éteint =====

local function couponActive(player: Player): boolean
	local data = dataOf(player)
	return data ~= nil and FeatureGate.IsOn("Chests", player) and ChestBonusRules.CouponActive(stateOf(data))
end

function ChestBonusService.CouponBalance(player: Player, cents: number): number
	if not couponActive(player) or typeof(cents) ~= "number" or cents ~= cents then
		return cents
	end
	return ChestBonusRules.CouponBalance(cents)
end

function ChestBonusService.CouponPrice(player: Player, price: number): number
	if not couponActive(player) or typeof(price) ~= "number" or price ~= price or price <= 0 then
		return price
	end
	return ChestBonusRules.DiscountedPrice(price)
end

-- Après un débit réussi au prix remisé (`paid` < `price`) : le bon est consommé (synchrone, même pas que le débit).
function ChestBonusService.UseCoupon(player: Player, price: number, paid: number)
	if paid >= price or not couponActive(player) then
		return
	end
	local data = dataOf(player)
	local state = stateOf(data)
	state.couponLeft = 0
	data.collection.chestBonus = state
	stats.couponsUsed += 1
	PlayerDataService.MarkDirty(player)
	publish(player, data)
	print(`[ChestBonus] {player.UserId} : bon utilisé ({price} -> {paid} centimes)`)
end

function ChestBonusService.GetDebugState(player: Player): { [string]: any }
	local data = dataOf(player)
	return {
		state = stateOf(data),
		moneyLeft = ChestBonusRules.MoneyLeft(stateOf(data), os.time()),
		couponEnabled = EconomyShop.ChestBonus.CouponEnabled,
		draws = stats.draws,
		given = table.clone(stats.given),
		converted = table.clone(stats.converted),
		anomalies = stats.anomalies,
		couponsUsed = stats.couponsUsed,
	}
end

-- Chaque seconde : le bon s'use au jeu en ligne (bon allumé seulement) ; attributs à jour (jour UTC qui change).
local function tick()
	local enabled = EconomyShop.ChestBonus.CouponEnabled
	for _, player in Players:GetPlayers() do
		local data = dataOf(player)
		if data == nil then
			continue
		end
		if enabled and FeatureGate.IsOn("Chests", player) then
			local state = stateOf(data)
			if state.couponLeft > 0 then
				local nextState = ChestBonusRules.TickCoupon(state, 1)
				data.collection.chestBonus = nextState
				local ticks = (couponTicks[player] or 0) + 1
				couponTicks[player] = ticks
				if nextState.couponLeft == 0 or ticks >= COUPON_SAVE_EVERY then
					couponTicks[player] = 0
					PlayerDataService.MarkDirty(player)
				end
			end
		end
		publish(player, data)
	end
end

function ChestBonusService.Init()
	local problems =
		ChestBonusRules.Check(nil, EconomyProgression.Boosts.Party.Multiplier, ItemCapabilities.Potions.AffluencePct)
	for _, problem in problems do
		warn(`[ChestBonus] Config incohérente : {problem}`)
	end
end

function ChestBonusService.Start()
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player, dataOf(player))
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		couponTicks[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(tick)
			if not ok then
				warn(`[ChestBonus] {err}`)
			end
		end
	end)
end

return ChestBonusService
