--!strict
-- BoostService : boosts GRATUITS de la refonte (Fête de la station ×2 sur la dépense des clients, Vitesse ×2 de l'avatar, DEC-061) : stock, activation, fin, plafond quotidien (refonte B2, ARBRE §3.2). Propriétaire : lead-luau-developer.
--
-- Garanties (D11, DEC-009, DEC-041 ; docs/TechnicalArchitecture.md §8 novodecies) :
-- - Aucun Robux, aucun achat : les boosts viennent du cadeau du jour (DailyGiftService) et de l'arbre.
-- - SEUL écrivain du champ `boosts` (table neuve). Horloge SERVEUR seulement (os.time ; jour réel = jour UTC).
-- - La Fête multiplie ce que paient les clients servis (VisitorService lit GetSpendMultiplier), jamais l'XP, jamais
--   plus que ×2 (BoostRules.SpendMultiplier). Elle ne crée aucun argent par elle-même.
-- - Boost offert quand la réserve est pleine : ACTIVÉ tout de suite (prolonge le boost en cours) dans les limites
--   MaxRemainingSeconds et, pour la Fête, du plafond quotidien ; seule la partie au-delà est perdue (règle de
--   l'économie, en-tête de Config/EconomyProgression).
-- - Vitesse : l'état du boost est transmis à MovementService (SetSpeedBoost), SEUL écrivain de Humanoid.WalkSpeed :
--   base (Config/Movement, 20) × Multiplier (borné 1..2) pendant le boost, sprint sans effet ; rétabli à la fin ; la
--   réapparition est gérée par MovementService (état du boost redonné à chaque seconde par tick).
-- - DEC-068 : « Coup de feu au guichet » (Utilities/RushRules), ×1,5 sur les achats des skieurs pendant 120 s puis 600 s
--   d'attente, gratuit (D11), activé par la MÊME Remote BoostActivate("Rush") (validée côté serveur : vallée du joueur
--   occupée, boost ni actif ni en attente ; seau de la Remote), état en MÉMOIRE de session (jamais sauvegardé). Il ne se
--   cumule pas avec la Fête : GetSpendMultiplier = max(Fête, Coup de feu), jamais ×3. OfflineService divise par ce
--   multiplicateur : le Coup de feu est neutralisé dans la référence hors ligne comme la Fête.
--
-- Courbe B (DEC-093 point 3, ARGENT §21 ; SEULEMENT pour un profil v18, `rn` présent) : boosts GAGNÉS en jeu ×3 / ×4 / ×5
-- (durées lues dans EconomyRenown.Boosts.Earned, jamais écrites en dur ; D11 : jamais vendus). Réserve et boost en cours
-- dans rn.boosts (BoostService seul écrivain) ; un seul boost gagné à la fois, au plus Boosts.DailyCapSeconds par jour UTC
-- en plus de la Fête. Multiplicateur appliqué = max(Fête, Coup de feu, boost gagné) <= Boosts.MaxMultiplier, JAMAIS leur
-- produit (relecture QA m2, RenownRules.AppliedMultiplier) ; OfflineService divise toujours par GetSpendMultiplier : la
-- référence hors ligne reste sans aucun boost. Aucune Remote encore (lot de la bascule, avec l'interface) : API serveur.
--
-- API publique (serveur) :
--   BoostService.GetSpendMultiplier(player): number   -- max(Fête 2, Coup de feu 1,5), 1 sinon ; v18 : avec le boost gagné ;
--                                                     -- boutique Robux : avec le ×2 du pack « Pionnier » (groupe)
--   BoostService.GetOtherMultiplier(player): number   -- le même SANS le ×2 du pack (RobuxShopService)
--   BoostService.GrantEarned(player, multiplier, count): number  -- v18 : boosts gagnés ajoutés à la réserve
--   BoostService.ActivateEarned(player, multiplier): (boolean, string?, number?)  -- v18 : lance un boost gagné
--   BoostService.IsActive(player, kind): boolean
--   BoostService.Grant(player, kind, count): (number, number)  -- (boosts donnés, dont ACTIVÉS tout de suite) ;
--                                                    donnés = rangés dans la réserve + activés (réserve pleine)
--   BoostService.GrantFree(player, kind, seconds): number?  -- activation OFFERTE hors réserve (chocolat d'Émile) : fin
--                                                   -- du boost (secondes UNIX) ou nil ; "Speed" seulement
--   BoostService.StartTimed(player, kind, seconds): number  -- cadeau du jour 1 : boost lancé hors réserve, durée exacte,
--                                                   -- bornée (reste max, plafond du jour) ; secondes données
-- Remote : BoostActivate. Attributs Player : BoostStock, PartyEndsAt, SpeedEndsAt, PartyLeftToday, RushEndsAt, RushReadyAt.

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
local RenownRules = require(Shared.Utilities.RenownRules)
local RobuxShopRules = require(Shared.Utilities.RobuxShopRules)
local RushRules = require(Shared.Utilities.RushRules)

local FeatureGate = require(script.Parent.FeatureGate)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local RobuxPasses = require(script.Parent.RobuxPasses)
local ValleyService = require(script.Parent.ValleyService)

type BoostData = Refonte.BoostData

local PATTR = ClientContract.PlayerAttributes

local BoostService = {}

local lastActive: { [Player]: { [string]: boolean } } = {}
-- DEC-068 : état du Coup de feu au guichet par joueur (mémoire de session seulement).
local rushStates: { [Player]: RushRules.RushState } = {}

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

local function publishRush(player: Player)
	local now = os.time()
	local state = rushStates[player]
	local endsAt = RushRules.EndsAtAttribute(state, now)
	local readyAt = RushRules.ReadyAtAttribute(state, now)
	if player:GetAttribute(PATTR.RushEndsAt) ~= endsAt then
		player:SetAttribute(PATTR.RushEndsAt, endsAt)
	end
	if player:GetAttribute(PATTR.RushReadyAt) ~= readyAt then
		player:SetAttribute(PATTR.RushReadyAt, readyAt)
	end
end

local function store(player: Player, data: any, boosts: BoostData)
	data.boosts = boosts
	PlayerDataService.MarkDirty(player)
	publish(player, boosts)
	MovementService.SetSpeedBoost(player, BoostRules.IsActive(boosts, "Speed", os.time()))
end

-- 2026-12-08 (menu admin du créateur, AdminService seulement) : lance une Fête tout de suite, sans réserve ni plafond
-- quotidien (tests de la mission « La grande nuit »). Renvoie la fin de la Fête, nil si le profil manque.
function BoostService.StartPartyForAdmin(player: Player): number?
	local boosts, data = boostsOf(player)
	if boosts == nil then
		return nil
	end
	local now = os.time()
	local totals = ProgressService.GetTreeTotals(player)
	local endsAt = math.max(now, boosts.partyEndsAt) + BoostRules.Duration("Party", totals)
	local out = table.clone(boosts)
	out.partyEndsAt = endsAt
	store(player, data, out)
	return endsAt
end

-- Multiplicateur des temporaires SANS le ×2 du pack « Pionnier » (Fête, Coup de feu, boost gagné). RobuxShopService le
-- lit pour savoir si le ×2 du pack s'applique ou attend (RobuxShopRules.BoostApplies).
function BoostService.GetOtherMultiplier(player: Player): number
	local boosts, data = boostsOf(player)
	local now = os.time()
	local party = if boosts then BoostRules.SpendMultiplier(boosts, now) else 1
	local applied = RushRules.SpendMultiplier(party, rushStates[player], now)
	local rn = if data then data.rn else nil
	if rn == nil then
		return applied
	end
	-- Courbe B (m2) : le plus fort des trois, jamais le produit, au plus MaxMultiplier.
	return RenownRules.AppliedMultiplier(applied, 1, RenownRules.ActiveEarned(rn.boosts, now))
end

-- Boutique Robux (COFFRES_V7 §17.1, §18) : le ×2 du pack entre dans le GROUPE des temporaires : max(autres, ×2 du pack
-- s'il est versé, qu'il reste des secondes et qu'aucun autre ne vaut autant), jamais le produit. Lu par VisitorService
-- (recette, garde earnRate : compté comme boost actif) et OfflineService (référence hors ligne sans aucun boost).
-- Drapeau RobuxShop éteint : sans effet.
function BoostService.GetSpendMultiplier(player: Player): number
	local other = BoostService.GetOtherMultiplier(player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not FeatureGate.IsOn("RobuxShop", player) then
		return other
	end
	-- Relecture QA m1 : ×2 du pack ignoré pour un propriétaire du pass ×2 (jamais ×4, même si la conversion a échoué).
	return RobuxShopRules.GroupMultiplier(
		RobuxShopRules.ReadPack(profile.Data.processedPurchases),
		other,
		RobuxPasses.Owns(player, "X2")
	)
end

-- Courbe B : attributs du boost gagné (réserve « n3,n4,n5 », multiplicateur en cours, fin).
local function publishEarned(player: Player, rn: any)
	local now = os.time()
	local active = RenownRules.ActiveEarned(rn.boosts, now)
	player:SetAttribute(PATTR.EarnedBoostStock, table.concat(rn.boosts.stock, ","))
	player:SetAttribute(PATTR.EarnedBoostActive, if active > 1 then active else 0)
	player:SetAttribute(PATTR.EarnedBoostEndsAt, if active > 1 then rn.boosts.endsAt else 0)
end

-- Courbe B : ajoute `count` boosts gagnés ×multiplier à la réserve (coffres, quêtes, piste gratuite du pass : services
-- des lots G3 à G5 ; MET_Debug). Renvoie le nombre réellement ajouté (réserve bornée). 0 pour un profil v17.
function BoostService.GrantEarned(player: Player, multiplier: number, count: number): number
	local _, data = boostsOf(player)
	local rn = if data then data.rn else nil
	if rn == nil then
		return 0
	end
	local out, added = RenownRules.GrantEarned(rn.boosts, multiplier, count)
	if added > 0 then
		rn.boosts = out
		PlayerDataService.MarkDirty(player)
		publishEarned(player, rn)
	end
	return added
end

-- Courbe B : lance un boost gagné de la réserve. Renvoie (lancé, refus, fin). Refus : "Unknown" | "Empty" | "Busy" |
-- "DailyCap" | "Legacy" (profil v17). Pas de Remote : l'interface du lot de la bascule passera par une intention validée.
function BoostService.ActivateEarned(player: Player, multiplier: number): (boolean, string?, number?)
	local _, data = boostsOf(player)
	local rn = if data then data.rn else nil
	if rn == nil then
		return false, "Legacy", nil
	end
	local ok, refusal, out, endsAt = RenownRules.ActivateEarned(rn.boosts, multiplier, os.time())
	if not ok then
		return false, refusal, nil
	end
	rn.boosts = out
	PlayerDataService.MarkDirty(player)
	publishEarned(player, rn)
	return true, nil, endsAt
end

-- DEC-068 : Coup de feu actif ? (affichage, tests de jeu)
function BoostService.IsRushActive(player: Player): boolean
	return RushRules.IsActive(rushStates[player], os.time())
end

function BoostService.IsActive(player: Player, kind: string): boolean
	local boosts = boostsOf(player)
	return boosts ~= nil and BoostRules.IsActive(boosts, kind, os.time())
end

-- Relecture QA 2, S3-12 (2026-12-10) : renvoie (donnés, activés) : `donnés` compte les boosts rangés dans la réserve
-- ET ceux activés tout de suite parce qu'elle était pleine ; `activés` ne compte que ces derniers (« Utiliser » inutile,
-- le boost tourne déjà). 0 donné = réserve pleine ET activation refusée (limites) : rien n'a été donné.
function BoostService.Grant(player: Player, kind: string, count: number): (number, number)
	local boosts, data = boostsOf(player)
	if boosts == nil or Refonte.BoostKinds[kind] ~= true or count ~= count or count < 1 then
		return 0, 0
	end
	local totals = ProgressService.GetTreeTotals(player)
	local out, added = BoostRules.Grant(boosts, kind, math.floor(count), totals)
	local given = added
	local activatedCount = 0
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
		activatedCount += 1
	end
	if given > 0 then
		store(player, data, out)
	end
	return given, activatedCount
end

-- Lot V1-3 bis (chocolat d'Émile) : active tout de suite `seconds` de Vitesse sans toucher à la réserve ni au plafond
-- quotidien de la Fête (la Vitesse n'en a pas). Prolonge le boost en cours, au plus MaxRemainingSeconds restantes (le
-- surplus est perdu). Aucune Fête, aucun argent, aucun Robux (D11). Renvoie la nouvelle fin, nil si refusé.
function BoostService.GrantFree(player: Player, kind: string, seconds: number): number?
	local boosts, data = boostsOf(player)
	if
		boosts == nil
		or kind ~= "Speed"
		or typeof(seconds) ~= "number"
		or seconds ~= seconds
		or seconds < 1
		or seconds > 3600
	then
		return nil
	end
	local now = os.time()
	local config = EconomyProgression.Boosts.Speed
	local from = math.max(now, BoostRules.EndsAt(boosts, "Speed"))
	local endsAt = math.min(from + math.floor(seconds), now + config.MaxRemainingSeconds)
	local out = table.clone(boosts)
	out.stock = table.clone(boosts.stock)
	out.speedEndsAt = math.max(endsAt, boosts.speedEndsAt)
	store(player, data, out)
	return out.speedEndsAt
end

-- CALENDRIER_CADEAUX §11 (cadeau du jour 1, option A ; DailyGiftService seulement) : lance tout de suite `seconds` de
-- boost hors réserve, durée EXACTE (sans arbre), bornée par MaxRemainingSeconds et le plafond quotidien de la Fête
-- (BoostRules.StartTimed). Aucun argent par lui-même (D11). Renvoie les secondes réellement données (0 = rien démarré).
function BoostService.StartTimed(player: Player, kind: string, seconds: number): number
	local boosts, data = boostsOf(player)
	if boosts == nil or Refonte.BoostKinds[kind] ~= true or typeof(seconds) ~= "number" or seconds ~= seconds then
		return 0
	end
	local out, _, given = BoostRules.StartTimed(boosts, kind, seconds, os.time(), ProgressService.GetTreeTotals(player))
	if given > 0 then
		store(player, data, out)
	end
	return given
end

-- DEC-068 : BoostActivate("Rush"). Refus : "NotLoaded" (profil), "NotOwner" (vallée pas la sienne), "Busy" (déjà actif),
-- "NotReady" (attente de 600 s). Aucun argent : le multiplicateur ne crée rien sans client qui paie.
local function onRushActivate(player: Player)
	local function reply(ok: boolean, refusal: string?, endsAt: number?)
		Net.FireClient(
			Network.Names.ActionResult,
			player,
			{
				action = "BoostActivate",
				ok = ok,
				error = refusal :: any,
				boost = "Rush",
				endsAt = endsAt,
			} :: ClientContract.ActionResult
		)
	end
	if boostsOf(player) == nil then
		reply(false, "NotLoaded", nil)
		return
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		reply(false, "NotOwner", nil)
		return
	end
	local ok, refusal, state, endsAt = RushRules.Activate(rushStates[player], os.time())
	if ok and state then
		rushStates[player] = state
		publishRush(player)
		PlayEvents.Emit(player, "RushStarted") -- lot G1 (QUETES_V2 QJ07)
	end
	reply(ok, refusal, endsAt)
end

local function onBoostActivate(player: Player, kindArg: unknown)
	if kindArg == "Rush" then
		onRushActivate(player)
		return
	end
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
		if kind == "Party" then
			PlayEvents.Emit(player, "PartyStarted") -- lot G1 (QUETES_V2 QH06)
		end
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
		local boosts, data = boostsOf(player)
		if boosts == nil then
			continue
		end
		-- Courbe B : fin du boost gagné (attribut remis à 0, sans écriture si rien ne change).
		local rn = if data then data.rn else nil
		if
			rn
			and (player:GetAttribute(PATTR.EarnedBoostActive) or 0) > 0
			and RenownRules.ActiveEarned(rn.boosts, now) <= 1
		then
			publishEarned(player, rn)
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
		-- Sans écriture si rien ne change (MovementService compare) ; couvre aussi la réapparition et le siège quitté.
		MovementService.SetSpeedBoost(player, BoostRules.IsActive(boosts, "Speed", now))
		publishRush(player)
	end
end

function BoostService.Init() end

function BoostService.Start()
	Net.OnServerEvent(Network.Names.BoostActivate, RefonteRequests.Validators.BoostActivate, onBoostActivate)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, profile: PlayerDataService.Profile)
		publish(player, profile.Data.boosts)
		if profile.Data.rn then
			publishEarned(player, profile.Data.rn)
		end
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.boosts)
			if profile.Data.rn then
				publishEarned(player, profile.Data.rn)
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lastActive[player] = nil
		rushStates[player] = nil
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
