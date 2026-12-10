--!strict
-- RobuxPasses : possession des passes Robux (VIP, ×2 argent) par joueur : cache serveur, UserOwnsGamePassAsync sous pcall avec nouveaux essais sans fin à recul exponentiel borné, achat confirmé par PromptGamePassPurchaseFinished. Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review §2 ; DEC-101, DEC-107 D, DEC-118) :
-- - Le client ne déclare JAMAIS une possession : seul ce service écrit le cache, d'après Roblox (UserOwnsGamePassAsync)
--   ou l'événement SERVEUR PromptGamePassPurchaseFinished (relayé par RobuxShopService.MarkOwned).
-- - Trois états par pass : inconnu (nil, requête en cours ou en échec), possédé (true), non possédé (false). Les effets
--   (×2 argent, VIP, compensation du pack) ne lisent que Owns = true ; le versement du pack attend IsKnown("X2") pour
--   ne jamais donner ×2 du pack ET compensation (COFFRES_V7 §17.1, contrôle P6).
-- - Identifiant de pass à 0 (Config/Monetization) : connu « non possédé » tout de suite, aucun appel réseau.
-- - Module sans dépendance vers les autres services du jeu (lu par CustomerSpend, BoostService, OfflineService et
--   RobuxShopService) : aucun cycle. Aucune Remote.
--
-- API publique (serveur) :
--   RobuxPasses.Owns(player, offer: "Vip" | "X2"): boolean
--   RobuxPasses.IsKnown(player, offer): boolean
--   RobuxPasses.Changed : Signal<(Player, offer, owned)>   -- possession apprise ou changée
--   RobuxPasses.Refresh(player)                            -- lance (sans yield) la vérification des deux passes
--   RobuxPasses.SetOwned(player, offer)                    -- achat confirmé par le serveur (PromptGamePassPurchaseFinished)

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Monetization = require(Shared.Config.Monetization)
local RobuxShopRules = require(Shared.Utilities.RobuxShopRules)
local Signal = require(Shared.Utilities.Signal)

export type PassOffer = "Vip" | "X2"

local PASSES: { PassOffer } = { "Vip", "X2" }

local RobuxPasses = {}

RobuxPasses.Changed = Signal.new() :: Signal.Signal<Player, PassOffer, boolean>

local owned: { [Player]: { [string]: boolean } } = {}
local querying: { [Player]: { [string]: boolean } } = {}
local stats = { queries = 0, failures = 0, unknownWarnings = 0 }

local function idOf(offer: PassOffer): number
	return Monetization.Offers[offer].Id
end

local function setState(player: Player, offer: PassOffer, value: boolean)
	local entry = owned[player]
	if entry == nil then
		if player.Parent ~= Players then
			return
		end
		entry = {}
		owned[player] = entry
	end
	-- Un pass possédé ne se perd pas pendant la session (une réponse « false » tardive ne l'efface pas).
	if entry[offer] == true and value == false then
		return
	end
	if entry[offer] == value then
		return
	end
	entry[offer] = value
	RobuxPasses.Changed:Fire(player, offer, value)
end

function RobuxPasses.Owns(player: Player, offer: PassOffer): boolean
	local entry = owned[player]
	return entry ~= nil and entry[offer] == true
end

function RobuxPasses.IsKnown(player: Player, offer: PassOffer): boolean
	if not RobuxShopRules.OfferVisible(idOf(offer)) then
		return true
	end
	local entry = owned[player]
	return entry ~= nil and entry[offer] ~= nil
end

local function query(player: Player, offer: PassOffer)
	local id = idOf(offer)
	if not RobuxShopRules.OfferVisible(id) then
		setState(player, offer, false)
		return
	end
	local busy = querying[player]
	if busy == nil then
		busy = {}
		querying[player] = busy
	end
	if busy[offer] then
		return
	end
	busy[offer] = true
	task.spawn(function()
		-- Relecture QA M4 : on ne renonce JAMAIS tant que la possession est inconnue et que le joueur est là (un pass
		-- inconnu = ni ×2 pour un acheteur, ni prime du pack) ; recul exponentiel borné (RobuxShopRules.OwnershipRetryDelay).
		local attempt = 0
		while player.Parent == Players do
			local entry = owned[player]
			if attempt > 0 and entry ~= nil and entry[offer] == true then
				break -- achat confirmé entre-temps (SetOwned)
			end
			attempt += 1
			stats.queries += 1
			local ok, result = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
			end)
			if ok and typeof(result) == "boolean" then
				setState(player, offer, result)
				break
			end
			stats.failures += 1
			if attempt == 1 or attempt % math.max(1, Monetization.OwnershipWarnEvery) == 0 then
				stats.unknownWarnings += 1
				warn(
					`[RobuxPasses] Anomalie : UserOwnsGamePassAsync({offer}) en échec pour {player.UserId} `
						.. `({attempt} essai(s), possession toujours inconnue) : {result}`
				)
			end
			task.wait(RobuxShopRules.OwnershipRetryDelay(attempt))
		end
		local current = querying[player]
		if current then
			current[offer] = nil
		end
	end)
end

function RobuxPasses.Refresh(player: Player)
	for _, offer in PASSES do
		local entry = owned[player]
		if entry == nil or entry[offer] ~= true then
			query(player, offer)
		end
	end
end

-- Achat confirmé par l'événement SERVEUR PromptGamePassPurchaseFinished (RobuxShopService) : possédé tout de suite.
function RobuxPasses.SetOwned(player: Player, offer: PassOffer)
	setState(player, offer, true)
end

-- Diagnostic (MET_Debug « RobuxShop »).
function RobuxPasses.Describe(player: Player): { [string]: any }
	local entry = owned[player] or {}
	return {
		Vip = entry.Vip,
		X2 = entry.X2,
		queries = stats.queries,
		failures = stats.failures,
		unknownWarnings = stats.unknownWarnings,
	}
end

function RobuxPasses.Init() end

function RobuxPasses.Start()
	Players.PlayerRemoving:Connect(function(player: Player)
		owned[player] = nil
		querying[player] = nil
	end)
end

return RobuxPasses
