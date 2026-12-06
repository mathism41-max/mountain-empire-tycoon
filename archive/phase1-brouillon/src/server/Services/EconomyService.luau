--!strict
-- EconomyService : revenu passif, revenus hors ligne, achats de niveaux d'éléments, réplication du solde. Propriétaire : lead-luau-developer.
--
-- Règles de calcul : docs/ECONOMY_DESIGN.md §2, implémentées dans Shared.Utilities.EconomyMath (pur, testé).
-- Achats : UNIQUEMENT via ProximityPrompt.Triggered côté serveur (PlotService.ElementPromptTriggered). Aucun
-- Remote d'achat : le client n'envoie aucun argument, le serveur connaît déjà le joueur, la parcelle et l'élément.
-- Validation d'un achat, dans l'ordre : rate limit (1/s) -> profil chargé -> propriétaire de la parcelle ->
-- élément connu -> distance -> niveau suivant existant -> fonds suffisants (coût lu dans Config côté serveur).
-- Réplication : attributs du Player (ClientContract.PlayerAttributes) + Remote ToClient "EconomyFeedback".
--
-- API publique :
--   EconomyService.GetIncomePerMinute(player): number   -- revenu exact (non arrondi), 0 si non chargé
--   EconomyService.GetRejections(): { [string]: number } -- compteurs de refus d'achat (diagnostic anti-abus)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local EconomyMath = require(Shared.Utilities.EconomyMath)
local Net = require(Shared.Net)
local RateLimiter = require(Shared.Utilities.RateLimiter)

local PlayerDataService = require(script.Parent.PlayerDataService)
local PlotService = require(script.Parent.PlotService)

local PURCHASE_RATE_CAPACITY = 1 -- 1 achat en rafale…
local PURCHASE_RATE_REFILL = 1 -- …puis 1 par seconde : deux déclenchements simultanés = un seul achat
local MAX_TICK_LAG_INTERVALS = 5 -- après un gel serveur, pas de rattrapage en rafale au-delà
local UNKNOWN_SECONDS_TO_AFFORD = -1 -- valeur envoyée au client quand l'estimation n'est pas finie (S1-08)

local PlayerAttributes = ClientContract.PlayerAttributes

local EconomyService = {}

local rates: { [Player]: number } = {} -- revenu exact €/min des joueurs chargés
local carries: { [Player]: number } = {} -- reste fractionnaire du versement (mémoire seulement, R2)
local purchaseLimiter: RateLimiter.RateLimiter
local rejections: { [string]: number } = {}

local function reject(player: Player, reason: string)
	rejections[reason] = (rejections[reason] or 0) + 1
	if rejections[reason] == 1 then
		warn(`[Economy] Premier refus d'achat "{reason}" (joueur {player.UserId})`)
	end
end

local function refreshIncome(player: Player, profile: PlayerDataService.Profile)
	local rate = EconomyMath.IncomePerMinute(Economy, profile.Data.stations.heritage.elements)
	rates[player] = rate
	player:SetAttribute(PlayerAttributes.IncomePerMinute, EconomyMath.DisplayIncomePerMinute(rate))
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	-- rates[player] déjà renseigné = profil déjà traité : ne jamais verser deux fois le gain hors ligne.
	if player.Parent ~= Players or rates[player] ~= nil then
		return
	end
	local data = profile.Data
	refreshIncome(player, profile)
	carries[player] = 0

	-- R5 : gain hors ligne au revenu du départ (niveaux sauvegardés), basé sur lastSavedAt. Versé une seule fois :
	-- le crédit et le nouveau lastSavedAt sont écrits dans le même enregistrement (sauvegarde ci-dessous).
	local gain, counted =
		EconomyMath.OfflineEarnings(rates[player], os.time() - data.lastSavedAt, Economy.OfflineIncome)
	if gain > 0 then
		PlayerDataService.AdjustEuros(player, gain, "Offline")
	end
	player:SetAttribute(PlayerAttributes.OfflineEarnings, gain)
	player:SetAttribute(PlayerAttributes.OfflineSeconds, math.floor(counted))
	player:SetAttribute(PlayerAttributes.TutorialStep, data.tutorial.step)
	player:SetAttribute(PlayerAttributes.Euros, data.euros)
	if gain > 0 then
		task.spawn(PlayerDataService.SaveAsync, player)
	end
end

local function onEurosChanged(
	player: Player,
	newBalance: number,
	_delta: number,
	_reason: PlayerDataService.EurosReason
)
	if player.Parent == Players then
		player:SetAttribute(PlayerAttributes.Euros, newBalance)
	end
end

local function onPromptTriggered(player: Player, plotIndex: number, elementId: string)
	if not purchaseLimiter:Consume(player, "Purchase") then
		reject(player, "rate")
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		reject(player, "notLoaded")
		return
	end
	if PlotService.GetPlotIndex(player) ~= plotIndex then
		reject(player, "notOwner")
		return
	end
	if Economy.Elements[elementId] == nil then
		reject(player, "unknownElement")
		return
	end
	if not PlotService.IsNearElement(player, plotIndex, elementId) then
		reject(player, "tooFar")
		return
	end

	-- À partir d'ici et jusqu'à l'écriture du niveau : aucun yield (atomicité dans le modèle Luau).
	local data = profile.Data
	local levels = data.stations.heritage.elements
	local evaluation = EconomyMath.EvaluatePurchase(Economy, levels, data.euros, elementId)
	if evaluation.status == "InsufficientFunds" then
		-- S1-08 : jamais de nombre non fini sur le réseau ; -1 = durée inconnue (revenu nul).
		local seconds = EconomyMath.SecondsToAfford(evaluation.cost, data.euros, rates[player] or 0)
		if seconds ~= seconds or seconds == math.huge or seconds == -math.huge then
			seconds = UNKNOWN_SECONDS_TO_AFFORD
		end
		local feedback: ClientContract.InsufficientFundsFeedback = {
			kind = "InsufficientFunds",
			elementId = elementId,
			cost = evaluation.cost,
			missing = evaluation.missing,
			secondsToAfford = seconds,
		}
		Net.FireClient(ClientContract.FeedbackRemote, player, feedback)
		return
	elseif evaluation.status ~= "Ok" then
		reject(player, evaluation.status)
		return
	end

	local spent = PlayerDataService.AdjustEuros(player, -evaluation.cost, "Purchase")
	if not spent then
		reject(player, "spendRefused")
		return
	end
	levels[elementId] = evaluation.nextLevel
	refreshIncome(player, profile)
	PlotService.SetElementLevel(player, elementId, evaluation.nextLevel)

	local feedback: ClientContract.PurchasedFeedback = {
		kind = "Purchased",
		elementId = elementId,
		level = evaluation.nextLevel,
		cost = evaluation.cost,
	}
	Net.FireClient(ClientContract.FeedbackRemote, player, feedback)
	-- Spec §2 : sauvegarde à chaque achat (les demandes rapprochées sont regroupées par PlayerDataService).
	task.spawn(PlayerDataService.SaveAsync, player)
end

local function payIncome()
	for player, rate in rates do
		if PlayerDataService.GetProfile(player) then
			local credit, carry = EconomyMath.Payout(rate, Economy.IncomeIntervalSeconds, carries[player] or 0)
			carries[player] = carry
			if credit > 0 then
				PlayerDataService.AdjustEuros(player, credit, "Income")
			end
		end
	end
end

local function onPlayerRemoving(player: Player)
	rates[player] = nil
	carries[player] = nil
	purchaseLimiter:Clear(player)
end

-- ===== API publique =====

function EconomyService.GetIncomePerMinute(player: Player): number
	return rates[player] or 0
end

function EconomyService.GetRejections(): { [string]: number }
	return table.clone(rejections)
end

-- ===== Cycle de vie =====

function EconomyService.Init()
	purchaseLimiter = RateLimiter.new(PURCHASE_RATE_CAPACITY, PURCHASE_RATE_REFILL)
end

function EconomyService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	PlayerDataService.EurosChanged:Connect(onEurosChanged)
	PlotService.ElementPromptTriggered:Connect(onPromptTriggered)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile and rates[player] == nil then
			onProfileLoaded(player, profile)
		end
	end

	-- Versement à cadence fixe (horloge cumulée : pas de dérive due à task.wait).
	local interval = Economy.IncomeIntervalSeconds
	local nextTick = os.clock() + interval
	while true do
		task.wait(math.max(0, nextTick - os.clock()))
		nextTick += interval
		if os.clock() - nextTick > interval * MAX_TICK_LAG_INTERVALS then
			nextTick = os.clock() + interval
		end
		payIncome()
	end
end

return EconomyService
