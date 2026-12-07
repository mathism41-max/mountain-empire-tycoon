--!strict
-- BoostService : boosts GRATUITS de la refonte (Fête de la station ×2 sur la dépense des clients, Vitesse ×1,5 de l'avatar) : stock, activation, fin, plafond quotidien (refonte B2, ARBRE §3.2). Propriétaire : lead-luau-developer.
--
-- Garanties (D11, DEC-009, DEC-041 ; docs/TechnicalArchitecture.md §8 novodecies) :
-- - Aucun Robux, aucun achat : les boosts viennent du cadeau du jour (DailyGiftService) et de l'arbre.
-- - SEUL écrivain du champ `boosts` (table neuve). Horloge SERVEUR seulement (os.time ; jour réel = jour UTC).
-- - La Fête multiplie ce que paient les clients servis (VisitorService lit GetSpendMultiplier), jamais l'XP, jamais
--   plus que ×2 (BoostRules.SpendMultiplier). Elle ne crée aucun argent par elle-même.
-- - Boost offert quand la réserve est pleine : ACTIVÉ tout de suite (prolonge le boost en cours) dans les limites
--   MaxRemainingSeconds et, pour la Fête, du plafond quotidien ; seule la partie au-delà est perdue (règle de
--   l'économie, en-tête de Config/EconomyProgression).
-- - Vitesse : WalkSpeed de l'humanoïde × Multiplier pendant le boost, rétabli à la fin et à chaque réapparition.
--
-- API publique (serveur) :
--   BoostService.GetSpendMultiplier(player): number   -- 2 pendant une Fête, 1 sinon
--   BoostService.IsActive(player, kind): boolean
--   BoostService.Grant(player, kind, count): number   -- boosts réellement donnés (stock ou activation)
-- Remote : BoostActivate. Attributs Player : BoostStock, PartyEndsAt, SpeedEndsAt, PartyLeftToday.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoostRules = require(Shared.Utilities.BoostRules)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)

local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)

type BoostData = Refonte.BoostData

local PATTR = ClientContract.PlayerAttributes
local BASE_WALK_SPEED = 16

local BoostService = {}

local speedApplied: { [Player]: boolean } = {}
local lastActive: { [Player]: { [string]: boolean } } = {}

local function boostsOf(player: Player): (BoostData?, any)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil, nil
	end
	return profile.Data.boosts, profile.Data
end

local function publish(player: Player, boosts: BoostData)
	local now = os.time()
	player:SetAttribute(PATTR.BoostStock, BoostRules.StockAttribute(boosts.stock))
	player:SetAttribute(PATTR.PartyEndsAt, if boosts.partyEndsAt > now then boosts.partyEndsAt else 0)
	player:SetAttribute(PATTR.SpeedEndsAt, if boosts.speedEndsAt > now then boosts.speedEndsAt else 0)
	player:SetAttribute(
		PATTR.PartyLeftToday,
		BoostRules.PartyLeftToday(boosts, now, ProgressService.GetTreeTotals(player))
	)
end

local function applySpeed(player: Player, active: boolean)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil then
		return
	end
	local multiplier = EconomyProgression.Boosts.Speed.Multiplier
	humanoid.WalkSpeed = if active then BASE_WALK_SPEED * math.clamp(multiplier, 1, 2) else BASE_WALK_SPEED
	speedApplied[player] = active
end

local function store(player: Player, data: any, boosts: BoostData)
	data.boosts = boosts
	PlayerDataService.MarkDirty(player)
	publish(player, boosts)
	applySpeed(player, BoostRules.IsActive(boosts, "Speed", os.time()))
end

function BoostService.GetSpendMultiplier(player: Player): number
	local boosts = boostsOf(player)
	return if boosts then BoostRules.SpendMultiplier(boosts, os.time()) else 1
end

function BoostService.IsActive(player: Player, kind: string): boolean
	local boosts = boostsOf(player)
	return boosts ~= nil and BoostRules.IsActive(boosts, kind, os.time())
end

function BoostService.Grant(player: Player, kind: string, count: number): number
	local boosts, data = boostsOf(player)
	if boosts == nil or Refonte.BoostKinds[kind] ~= true or count ~= count or count < 1 then
		return 0
	end
	local totals = ProgressService.GetTreeTotals(player)
	local out, added = BoostRules.Grant(boosts, kind, math.floor(count), totals)
	local given = added
	-- Réserve pleine : activé tout de suite, dans les limites ; le reste est perdu.
	for _ = 1, math.floor(count) - added do
		local temp = table.clone(out)
		temp.stock = table.clone(out.stock)
		temp.stock[kind] = (temp.stock[kind] or 0) + 1
		local ok, _, activated = BoostRules.Activate(temp, kind, os.time(), totals)
		if not ok or activated == nil then
			break
		end
		out = activated
		given += 1
	end
	if given > 0 then
		store(player, data, out)
	end
	return given
end

local function onBoostActivate(player: Player, kindArg: unknown)
	local kind = kindArg :: Refonte.BoostKind -- schéma déjà vérifié par Net (RefonteRequests)
	local boosts, data = boostsOf(player)
	if boosts == nil then
		Net.FireClient(
			Network.Names.ActionResult,
			player,
			{ action = "BoostActivate", ok = false, error = "NotLoaded" }
		)
		return
	end
	local ok, refusal, out, endsAt = BoostRules.Activate(boosts, kind, os.time(), ProgressService.GetTreeTotals(player))
	if ok and out then
		store(player, data, out)
	end
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "BoostActivate",
			ok = ok,
			error = refusal :: any,
			boost = kind,
			endsAt = endsAt,
		} :: ClientContract.ActionResult
	)
end

-- Chaque seconde : fin des boosts (toast BoostEnded, vitesse rétablie), compteur du jour.
local function tick()
	local now = os.time()
	for _, player in Players:GetPlayers() do
		local boosts = boostsOf(player)
		if boosts == nil then
			continue
		end
		local seen = lastActive[player] or {}
		lastActive[player] = seen
		for kind in Refonte.BoostKinds do
			local active = BoostRules.IsActive(boosts, kind, now)
			if seen[kind] and not active then
				Net.FireClient(Network.Names.ProgressEvent, player, { kind = "BoostEnded", boost = kind })
				publish(player, boosts)
			end
			seen[kind] = active
		end
		local speed = BoostRules.IsActive(boosts, "Speed", now)
		if speedApplied[player] ~= speed then
			applySpeed(player, speed)
		end
	end
end

function BoostService.Init() end

function BoostService.Start()
	Net.OnServerEvent(Network.Names.BoostActivate, RefonteRequests.Validators.BoostActivate, onBoostActivate)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, profile: PlayerDataService.Profile)
		publish(player, profile.Data.boosts)
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.boosts)
		end
	end
	Players.PlayerAdded:Connect(function(player: Player)
		player.CharacterAdded:Connect(function()
			speedApplied[player] = nil
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(function()
			speedApplied[player] = nil
		end)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		speedApplied[player] = nil
		lastActive[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(tick)
			if not ok then
				warn(`[Boost] {err}`)
			end
		end
	end)
end

return BoostService
