--!strict
-- DailyGiftService : cadeau du jour sur 7 jours (argent, boosts gratuits, décoration offerte) et revenu de référence (refonte B2, ARBRE §3.1 ; remplace la récompense de retour de DEC-029 point 6, DEC-047). Propriétaire : lead-luau-developer.
--
-- Garanties (D11, DEC-009 ; docs/TechnicalArchitecture.md §8 novodecies ; skill roblox-security-review) :
-- - SEUL écrivain du champ `daily` (table neuve). Horloge SERVEUR : prêt 20 h après la dernière ouverture
--   (DailyRules.ReadyAt) ; un jour manqué ne fait rien perdre ; rien ne s'achète (aucun « passer un jour »).
-- - DailyGiftOpen() : rien n'est accepté du client ; contenu et montant décidés ici. L'argent passe par un payeur
--   RÉSERVÉ (EconomyService.IssueDailyGiftPayer, raison "DailyGift"), jamais par Credit public.
-- - « État avant argent » : le nouvel état (jour suivant, lastAt) est écrit AVANT le crédit ; rétabli si le crédit
--   est refusé (plafond du solde) : le cadeau reste prêt.
-- - Revenu de référence : centimes payés par les clients (BalanceChanged, raison "Customer") pendant les
--   Daily.RefWindowSeconds dernières secondes de station OUVERTE hors Fête ; enregistré toutes les 30 s pendant la
--   session (le profil n'est plus lisible au départ). COFFRES_V7 §20.4 (m4) : hors de TOUT temporaire du groupe (Fête,
--   Coup de feu, boost gagné, ×2 du pack), affiche et soir divisés ; la prime du pack (raison "Pack") n'y entre jamais.
-- - Décoration offerte : ConstructionService.GrantGift (décoration gratuite en attente, mécanisme du jalon 5) ;
--   `decorsOwed` (liste des décors du calendrier) reste vide tant que l'économie n'a pas fixé la liste.
--
-- - U1 (ACCUEIL_10_MIN §6, DEC-110 A) : le TOUT 1er cadeau (cagnotte de Steve, 20 €) attend la fin de l'accueil
--   (WelcomeService) ou la 2e session (WelcomeRules.FirstGiftAllowed). En attendant, DailyReadyAt annonce au plus tard
--   la fin de l'accueil (10:00 de jeu) ; il passe à 0 (prêt, l'icône pulse) dès WelcomeService.Ended. Refus
--   « NotReady » si le client l'ouvre avant. Le bonnet de Steve n'est PAS encore donné (contradiction DEC-100 à
--   trancher : rapport U1 du Lead).
--
-- Remote : DailyGiftOpen. Attributs Player : DailyNextDay, DailyStreak, DailyReadyAt, DecorsOwed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local DailyRules = require(Shared.Utilities.DailyRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)

local BoostService = require(script.Parent.BoostService)
local ConstructionService = require(script.Parent.ConstructionService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local WelcomeService = require(script.Parent.WelcomeService)

type DailyData = Refonte.DailyData

local PATTR = ClientContract.PlayerAttributes
local SAVE_EVERY = 30

-- Fenêtre glissante par seconde de station ouverte hors Fête : centimes de chaque seconde.
type Window = { cents: { number }, pending: number }

local DailyGiftService = {}

local payDailyGift: ((Player, number) -> boolean)? = nil
local windows: { [Player]: Window } = {}

-- U1 : le tout 1er cadeau est-il retenu par l'accueil ?
local function heldByWelcome(player: Player, daily: DailyData): boolean
	local profile = PlayerDataService.GetProfile(player)
	local firstEver = daily.lastAt <= 0 and daily.streak <= 0
	local sessions = if profile then profile.Data.stats.sessionCount else 1
	return not WelcomeRules.FirstGiftAllowed(firstEver, WelcomeService.IsOver(player), sessions)
end

local function readyAtFor(player: Player, daily: DailyData): number
	if heldByWelcome(player, daily) then
		local played = PlayerDataService.GetPlayTime(player) or 0
		return os.time() + math.max(1, WelcomeRules.MaxPlaySeconds - played)
	end
	return DailyRules.ReadyAt(daily)
end

local function publish(player: Player, daily: DailyData)
	player:SetAttribute(PATTR.DailyNextDay, daily.nextDay)
	player:SetAttribute(PATTR.DailyStreak, daily.streak)
	player:SetAttribute(PATTR.DailyReadyAt, readyAtFor(player, daily))
	player:SetAttribute(PATTR.DecorsOwed, table.concat(daily.decorsOwed, ","))
end

local function store(player: Player, data: any, daily: DailyData)
	data.daily = daily
	PlayerDataService.MarkDirty(player)
	publish(player, daily)
end

local function reply(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function onDailyGiftOpen(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local pay = payDailyGift
	if profile == nil or pay == nil then
		reply(player, { action = "DailyGiftOpen", ok = false, error = "NotLoaded" })
		return
	end
	local data = profile.Data
	local before: DailyData = data.daily
	if heldByWelcome(player, before) then
		reply(player, { action = "DailyGiftOpen", ok = false, error = "NotReady" })
		return
	end
	local ok, refusal, out, gift = DailyRules.Open(before, os.time())
	if not ok or out == nil or gift == nil then
		reply(player, { action = "DailyGiftOpen", ok = false, error = (refusal or "NotReady") :: any })
		return
	end
	store(player, data, out)
	if gift.cents > 0 and not pay(player, gift.cents) then
		if data.daily == out then
			store(player, data, before)
		end
		reply(player, { action = "DailyGiftOpen", ok = false, error = "Cap" })
		return
	end
	if gift.party > 0 then
		BoostService.Grant(player, "Party", gift.party)
	end
	if gift.speed > 0 then
		BoostService.Grant(player, "Speed", gift.speed)
	end
	if gift.decor ~= nil then
		ConstructionService.GrantGift(player)
	end
	print(`[DailyGift] {player.UserId} ouvre le jour {gift.day} : {gift.cents} centimes`)
	reply(player, { action = "DailyGiftOpen", ok = true, gift = gift, cost = nil })
end

local function onBalanceChanged(player: Player, _balance: number, delta: number, reason: string)
	local window = windows[player]
	if window and reason == "Customer" and delta > 0 then
		window.pending += delta
	end
end

-- Chaque seconde : la seconde écoulée entre dans la fenêtre (station ouverte, hors Fête) ; toutes les 30 s, le
-- revenu de référence est enregistré dans le profil.
local function tick(count: number)
	local size = math.max(60, EconomyProgression.Daily.RefWindowSeconds)
	for player, window in windows do
		-- COFFRES_V7 §20.4 (m4) : aucun facteur temporaire dans la référence. Les secondes sous un temporaire du GROUPE
		-- (Fête, Coup de feu, boost gagné, ×2 du pack « Pionnier ») ne comptent pas (règle « hors Fête » étendue) ; la
		-- recette sous affiche ou soir est divisée par leur facteur (CustomerSpend.Temporary, 1 drapeaux éteints).
		local counted = StationService.IsOpen(player) and BoostService.GetSpendMultiplier(player) <= 1
		if counted then
			local temporary = CustomerSpend.Temporary(player)
			local cents = if temporary > 1 then math.floor(window.pending / temporary) else window.pending
			table.insert(window.cents, cents)
			if #window.cents > size then
				table.remove(window.cents, 1)
			end
		end
		window.pending = 0
		if count % SAVE_EVERY == 0 then
			local total = 0
			for _, cents in window.cents do
				total += cents
			end
			local ref = DailyRules.RefFromWindow(total, #window.cents)
			local profile = PlayerDataService.GetProfile(player)
			if ref ~= nil and profile and ref ~= profile.Data.daily.refCentsPerMin then
				local daily = table.clone(profile.Data.daily)
				daily.refCentsPerMin = ref
				store(player, profile.Data, daily)
			end
		end
	end
end

function DailyGiftService.Init()
	payDailyGift = EconomyService.IssueDailyGiftPayer()
end

function DailyGiftService.Start()
	Net.OnServerEvent(Network.Names.DailyGiftOpen, RefonteRequests.Validators.DailyGiftOpen, onDailyGiftOpen)
	EconomyService.BalanceChanged:Connect(onBalanceChanged)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, profile: PlayerDataService.Profile)
		windows[player] = { cents = {}, pending = 0 }
		publish(player, profile.Data.daily)
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			windows[player] = { cents = {}, pending = 0 }
			publish(player, profile.Data.daily)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		windows[player] = nil
	end)
	-- U1 : fin de l'accueil : le 1er cadeau devient prêt (l'icône pulse).
	WelcomeService.Ended:Connect(function(player: Player)
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.daily)
		end
	end)
	task.spawn(function()
		local count = 0
		while true do
			task.wait(1)
			count += 1
			local ok, err = pcall(tick, count)
			if not ok then
				warn(`[DailyGift] {err}`)
			end
		end
	end)
end

return DailyGiftService
