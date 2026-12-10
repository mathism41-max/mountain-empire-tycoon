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
-- - DEC-119 / DEC-120 (CALENDRIER_CADEAUX §10, §11 depuis le 2026-12-10 soir ; DailyRules.IceGift) : le cadeau OUVERT
--   n° 1 donne les 20 € de Steve + la Fête ×2 de 300 s lancée à l'ouverture (jour 1 du cycle, partyAtOpen), aucun
--   coffre de glace (celui de Marcel, Config/EarlyMoments, en tient lieu) ; le n° 2 un coffre de glace « Épique ou
--   mieux » SEUL, le n° 3 la clé de glace SEULE (ni Fête ni argent), le n° 14 une clé de glace EN PLUS du cycle.
--   Le coffre est ouvert TOUT DE SUITE (ChestService.OpenIce) dans le même pas que l'état du
--   cadeau : le numéro du cadeau (`streak`) ne revient jamais, aucun coffre de glace n'est redonné après une reconnexion
--   ou un changement de serveur. Coffres éteints pour le joueur (Features.Chests) : cadeau du cycle inchangé.
--   Ordre : état du cadeau -> coffre de glace (refus : état rétabli, cadeau toujours prêt) -> argent. Si l'argent est
--   refusé APRÈS le coffre (plafond du solde), le coffre reste donné et le cadeau consommé (argent 0, journalisé) : pas
--   de 2e coffre possible.
--
-- Remote : DailyGiftOpen. Attributs Player : DailyNextDay, DailyStreak, DailyReadyAt, DecorsOwed, DailyIce.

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
local ChestService = require(script.Parent.ChestService)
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
	-- Coffre de glace du prochain cadeau (genre de ChestOddsRequest, « Détails » avant l'ouverture).
	local floor = DailyRules.IceGift(daily.streak)
	local ice = if floor ~= nil and ChestService.IsOn(player)
		then (if floor == "Epic" then "IceEpic" else "IceKey")
		else ""
	player:SetAttribute(PATTR.DailyIce, ice)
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
	local ok, refusal, out, opened = DailyRules.Open(before, os.time())
	if not ok or out == nil or opened == nil then
		reply(player, { action = "DailyGiftOpen", ok = false, error = (refusal or "NotReady") :: any })
		return
	end
	local gift = opened
	-- DEC-119 / DEC-120 : coffre de glace de ce numéro de cadeau, seulement si les coffres sont allumés pour le joueur.
	local iceFloor, alone = DailyRules.IceGift(before.streak)
	if iceFloor ~= nil and ChestService.IsOn(player) then
		gift = DailyRules.WithIce(gift, iceFloor, alone)
	end
	store(player, data, out)
	if gift.ice ~= nil then
		local iceOk, iceErr = ChestService.OpenIce(player, gift.ice)
		if not iceOk and iceErr == "Cap" then
			-- Relecture QA m-6 : OpenIce écrête déjà les éclats (le coffre s'ouvre) ; filet : si un "Cap" revenait, le
			-- cadeau du cycle est donné SANS le coffre de glace (jamais tout le cadeau bloqué), journalisé.
			warn(
				`[DailyGift] {player.UserId} : coffre de glace {gift.ice} refusé (éclats au plafond), cadeau donné sans`
			)
			gift = opened -- contenu du cycle (argent, boosts, décor), sans le coffre
		elseif not iceOk then
			if data.daily == out then
				store(player, data, before)
			end
			reply(player, { action = "DailyGiftOpen", ok = false, error = (iceErr or "Unavailable") :: any })
			return
		end
	end
	if gift.cents > 0 and not pay(player, gift.cents) then
		if gift.ice ~= nil then
			-- Le coffre de glace est déjà donné : le cadeau reste consommé (jamais un 2e coffre), argent perdu.
			warn(`[DailyGift] {player.UserId} : argent du cadeau refusé (plafond) après le coffre de glace`)
			gift = table.clone(gift)
			gift.cents = 0
		else
			if data.daily == out then
				store(player, data, before)
			end
			reply(player, { action = "DailyGiftOpen", ok = false, error = "Cap" })
			return
		end
	end
	local partyNow = gift.partyNow
	local started, storedParty, storedSpeed = 0, 0, 0
	local activatedParty, activatedSpeed = 0, 0 -- QA 2, S3-12 : boosts activés tout de suite (réserve pleine)
	if gift.party > 0 and partyNow ~= nil then
		-- CALENDRIER_CADEAUX §11 (option A) : Fête lancée à l'ouverture, durée exacte ; si rien n'a pu démarrer
		-- (reste max ou plafond du jour atteints), elle va dans la réserve plutôt que d'être perdue.
		started = BoostService.StartTimed(player, "Party", partyNow)
		if started <= 0 then
			storedParty, activatedParty = BoostService.Grant(player, "Party", gift.party)
		elseif started < partyNow then
			print(`[DailyGift] {player.UserId} : Fête du cadeau bornée à {started} s sur {partyNow} (limites)`)
		end
	elseif gift.party > 0 then
		storedParty, activatedParty = BoostService.Grant(player, "Party", gift.party)
	end
	if gift.party > 0 and started <= 0 and storedParty <= 0 then
		-- Relecture QA S3-2 : réserve pleine ET plafond du jour atteint : rien n'a pu être donné (à trancher par
		-- l'économie : garder la Fête pour le lendemain ?). Journalisé pour ne plus passer inaperçu.
		warn(`[DailyGift] {player.UserId} : Fête du cadeau perdue (réserve pleine, plafond du jour atteint)`)
	end
	if gift.speed > 0 then
		storedSpeed, activatedSpeed = BoostService.Grant(player, "Speed", gift.speed)
		if storedSpeed <= 0 then
			-- QA 2, S3-12 : réserve pleine seule = Vitesse activée tout de suite (donnée) ; perdue seulement si
			-- l'activation est refusée aussi (limites du boost).
			warn(`[DailyGift] {player.UserId} : Vitesse du cadeau perdue (réserve pleine et activation refusée)`)
		end
	end
	-- Relecture QA S3-1 : la réponse annonce ce qui a vraiment été donné (durée réelle de la Fête, ou réserve).
	gift = DailyRules.BoostReply(gift, started, storedParty, storedSpeed, activatedParty, activatedSpeed)
	if gift.decor ~= nil then
		ConstructionService.GrantGift(player)
	end
	local iceNote = if gift.ice then " + coffre de glace " .. gift.ice else ""
	print(`[DailyGift] {player.UserId} ouvre le jour {gift.day} : {gift.cents} centimes{iceNote}`)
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
