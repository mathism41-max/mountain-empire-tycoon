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
--   occupée, boost ni actif ni en attente ; seau de la Remote), état en MÉMOIRE du serveur (jamais sauvegardé). Il ne se
--   cumule pas avec la Fête : GetSpendMultiplier = max(Fête, Coup de feu), jamais ×3. OfflineService divise par ce
--   multiplicateur : le Coup de feu est neutralisé dans la référence hors ligne comme la Fête.
-- - SEC-02 (audit anti-triche du 2026-12-11) : quitter puis revenir ne recharge plus le Coup de feu. Au départ, l'état
--   est GARDÉ par UserId (RushRules.CarryUntil) et rendu au retour sur ce serveur ; à l'arrivée (une fois par session,
--   profil chargé), si le dernier instant de présence lu au chargement (OfflineService.GetArrivalDepartedAt, fourni par
--   SetArrivalProvider pour éviter la dépendance circulaire) date de moins de CooldownSeconds (600 s), le Coup de feu
--   est compté comme utilisé à cet instant (RushRules.ArrivalGuard), sauf état exact gardé ici sans jeu ailleurs depuis
--   (RushRules.CarriedStateExact). Tant que la garde n'a pas pu être examinée, BoostActivate("Rush") répond "NotLoaded".
--   Aucun champ de sauvegarde ajouté. Limite connue : un joueur honnête qui revient moins de 600 s après un départ
--   attend la fin de ces 600 s (pire cas supposé, comme la cloche et le levier).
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
--   BoostService.GetWelcomeBoost(player): number      -- DEC-162 : coup de pouce de l'ouverture (déjà compris dans les deux
--                                                     -- précédents par max, jamais multiplié ; 1 au carnet / drapeau éteint)
--   BoostService.GrantEarned(player, multiplier, count): number  -- v18 : boosts gagnés ajoutés à la réserve
--   BoostService.ActivateEarned(player, multiplier): (boolean, string?, number?)  -- v18 : lance un boost gagné
--   BoostService.IsActive(player, kind): boolean
--   BoostService.Grant(player, kind, count): (number, number)  -- (boosts donnés, dont ACTIVÉS tout de suite) ;
--                                                    donnés = rangés dans la réserve + activés (réserve pleine)
--   BoostService.GrantFree(player, kind, seconds): number?  -- activation OFFERTE hors réserve (chocolat d'Émile) : fin
--                                                   -- du boost (secondes UNIX) ou nil ; "Speed" seulement
--   BoostService.StartTimed(player, kind, seconds): number  -- cadeau du jour 1 : boost lancé hors réserve, durée exacte,
--                                                   -- bornée (reste max, plafond du jour) ; secondes données
--   BoostService.SetArrivalProvider(fn)             -- SEC-02 : OfflineService.GetArrivalDepartedAt (OfflineService.Init)
--   BoostService.RushCarriedCount(): number         -- SEC-02 : états gardés pour des joueurs partis (diagnostic)
--   BoostService.RushArrivalGuardCount(): number    -- SEC-02 : arrivées où la garde a posé une attente (diagnostic)
--   BoostService.HasParty(player): boolean          -- test PS5 14/12 : Fête en réserve ou en cours
--   BoostService.PartyShare(player): number         -- test PS5 14/12 : dépense avec la Fête / sans elle (>= 1)
-- Branchements (Start, test PS5 du 14/12) : EconomyService.SetPartyShareProvider (référence « €/s affichés sans la
-- Fête ») et StoryService.SetPartyHooks (une Fête offerte par mission à Fête si le joueur n'en a aucune).
-- Remote : BoostActivate. Attributs Player : BoostStock, PartyEndsAt, SpeedEndsAt, PartyLeftToday, RushEndsAt, RushReadyAt,
-- WelcomeBoost (DEC-163 : coup de pouce de l'ouverture, posé au chargement puis chaque seconde s'il change : achat
-- d'une plaque de l'arche, carnet ; badge « ×2 » de UI/IncomeLine, affichage seulement).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local BoostRules = require(Shared.Utilities.BoostRules)
local PartyMomentRules = require(Shared.Utilities.PartyMomentRules)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Net = require(Shared.Net)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local RenownRules = require(Shared.Utilities.RenownRules)
local RobuxShopRules = require(Shared.Utilities.RobuxShopRules)
local RushRules = require(Shared.Utilities.RushRules)

local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local RobuxPasses = require(script.Parent.RobuxPasses)
local StoryService = require(script.Parent.StoryService)
local ValleyService = require(script.Parent.ValleyService)

type BoostData = Refonte.BoostData

local PATTR = ClientContract.PlayerAttributes

local BoostService = {}

local lastActive: { [Player]: { [string]: boolean } } = {}
-- DEC-068 : état du Coup de feu au guichet par joueur présent (mémoire du serveur seulement).
local rushStates: { [Player]: RushRules.RushState } = {}
-- SEC-02 : garde d'arrivée examinée (profil chargé) et, si l'état vient de rushCarried, instant du départ d'ici.
local rushChecked: { [Player]: boolean } = {}
local rushCarriedLeftAt: { [Player]: number } = {}
-- SEC-02 : état d'un joueur parti, gardé par UserId jusqu'à `untilAt` (jamais sauvegardé).
type RushCarry = { state: RushRules.RushState, leftAt: number, untilAt: number }
local rushCarried: { [number]: RushCarry } = {}
local rushArrivalGuards = 0
local lastRushPurge = 0
-- SEC-02 : OfflineService.GetArrivalDepartedAt (OfflineService requiert déjà BoostService : pas de require ici).
local arrivalProvider: ((Player) -> number?)? = nil

local partyGains: { [Player]: number } = {} -- NotePartyCredit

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

-- SEC-02 : garde d'arrivée, examinée UNE fois par session dès que le profil est chargé (le fournisseur renvoie nil
-- avant). Renvoie true si elle a été examinée (Coup de feu activable selon ses règles), false sinon.
local function checkRushArrival(player: Player): boolean
	if rushChecked[player] then
		return true
	end
	if player.Parent == nil then
		return false
	end
	local provider = arrivalProvider
	if provider == nil then
		return false
	end
	local departedAt = provider(player)
	if departedAt == nil then
		return false -- profil pas encore chargé : nouvel essai au prochain appel
	end
	rushChecked[player] = true
	local now = os.time()
	local carry = rushCarried[player.UserId]
	local state: RushRules.RushState? = rushStates[player]
	if state == nil and carry and carry.untilAt > now then
		state = carry.state
		rushCarriedLeftAt[player] = carry.leftAt
	end
	rushCarried[player.UserId] = nil
	local leftAt = rushCarriedLeftAt[player]
	if leftAt ~= nil and RushRules.CarriedStateExact(leftAt, departedAt) then
		if state then
			rushStates[player] = state
		end
		return true -- état exact de ce serveur, aucun jeu ailleurs depuis : aucune supposition
	end
	local guarded, applied = RushRules.ArrivalGuard(state, departedAt, now)
	if guarded then
		rushStates[player] = guarded
	end
	if applied then
		rushArrivalGuards += 1
		print(
			`[Boost] {player.UserId} : arrivée {now - math.min(departedAt, now)} s après un départ, Coup de feu compté utilisé`
		)
	end
	return true
end

-- Départ : l'état (même jamais lancé) est gardé par UserId, pour qu'un retour rapide sur CE serveur reprenne l'état
-- exact au lieu de la garde. Session dont la garde n'a pas été examinée : l'état gardé d'avant (s'il existe) reste.
local function forgetRush(player: Player)
	local state = rushStates[player]
	local checked = rushChecked[player]
	rushStates[player] = nil
	rushChecked[player] = nil
	rushCarriedLeftAt[player] = nil
	if not checked then
		return
	end
	local now = os.time()
	rushCarried[player.UserId] = {
		state = state or RushRules.NewState(),
		leftAt = now,
		untilAt = RushRules.CarryUntil(state, now),
	}
end

-- Purge des états gardés expirés (au plus une passe par minute).
local function purgeRushCarried(now: number)
	if now - lastRushPurge < 60 then
		return
	end
	lastRushPurge = now
	for userId, carry in rushCarried do
		if carry.untilAt <= now then
			rushCarried[userId] = nil
		end
	end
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
	local now = os.time()
	local before = data.boosts
	if boosts.partyEndsAt > now and (before == nil or before.partyEndsAt <= now) then
		partyGains[player] = 0
	end
	data.boosts = boosts
	PlayerDataService.MarkDirty(player)
	publish(player, boosts)
	MovementService.SetSpeedBoost(player, BoostRules.IsActive(boosts, "Speed", os.time()))
end

-- Ce que la Fête en cours a rapporté (mesure seulement, en mémoire) : différence entre la recette versée et ce qu'elle
-- aurait été sans la Fête. Une Fête reprise après une reconnexion n'est pas comptée (la somme serait incomplète).
function BoostService.NotePartyCredit(player: Player, cents: number, shareOf: (Player) -> number)
	local total = partyGains[player]
	if total ~= nil then
		partyGains[player] = total + PartyMomentRules.GainPart(cents, shareOf(player))
	end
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

-- DEC-162 (NOUVEAU_DEBUT_ECONOMIE §12.6) : coup de pouce de l'ouverture du profil (2,0 au départ, décroissant à
-- l'achat des plaques de l'arche, 1 au carnet, drapeau NewStart éteint ou profil absent). Lecture seule.
function BoostService.GetWelcomeBoost(player: Player): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return 1
	end
	return NewStartRules.WelcomeBoostOf(profile.Data, NewStartLayout.IsOn())
end

-- DEC-163 : attribut WelcomeBoost (badge « ×2 » du HUD), écrit seulement s'il change (chargement, achat d'une plaque
-- de l'arche, carnet : le facteur ne dépend que du profil, relu chaque seconde par tick).
local function publishWelcome(player: Player)
	local factor = BoostService.GetWelcomeBoost(player)
	if player:GetAttribute(PATTR.WelcomeBoost) ~= factor then
		player:SetAttribute(PATTR.WelcomeBoost, factor)
	end
end

-- DEC-162 : diagnostic du coup de pouce (MET_Debug « Visitors » : champ welcome). Lecture seule ; nil sans profil.
function BoostService.GetWelcomeDebug(player: Player): { [string]: any }?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data :: any
	local onboarding = data.onboarding
	return {
		factor = BoostService.GetWelcomeBoost(player),
		on = NewStartLayout.IsOn(),
		phase = if typeof(onboarding) == "table" then onboarding.phase else nil,
		archLevel = NewStartRules.ArchLevel(data),
		spendMultiplier = BoostService.GetSpendMultiplier(player), -- max(Fête, boosts, coup de pouce) (+ pack)
	}
end

-- Multiplicateur des temporaires SANS le ×2 du pack « Pionnier » (Fête, Coup de feu, boost gagné, coup de pouce de
-- l'ouverture DEC-162). RobuxShopService le lit pour savoir si le ×2 du pack s'applique ou attend
-- (RobuxShopRules.BoostApplies ; le pack n'est proposé qu'après le carnet, où le coup de pouce vaut 1).
-- `withoutParty` (test PS5 du 14/12) : même calcul, la Fête comptée à 1 (part de la Fête : PartyShare).
function BoostService.GetOtherMultiplier(player: Player, withoutParty: boolean?): number
	local boosts, data = boostsOf(player)
	local now = os.time()
	local party = if boosts and not withoutParty then BoostRules.SpendMultiplier(boosts, now) else 1
	-- DEC-162 : « le plus fort s'applique » (max avec la Fête et le Coup de feu, jamais le produit) : la garde earnRate
	-- le compte comme le boost actif, OfflineService et le cadeau du jour l'excluent de la référence comme la Fête.
	local applied =
		math.max(RushRules.SpendMultiplier(party, rushStates[player], now), BoostService.GetWelcomeBoost(player))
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
function BoostService.GetSpendMultiplier(player: Player, withoutParty: boolean?): number
	local other = BoostService.GetOtherMultiplier(player, withoutParty)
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

-- SEC-02 : fournisseur du dernier instant de présence lu au chargement (OfflineService.GetArrivalDepartedAt).
function BoostService.SetArrivalProvider(provider: (Player) -> number?)
	arrivalProvider = provider
end

function BoostService.RushCarriedCount(): number
	local count = 0
	for _ in rushCarried do
		count += 1
	end
	return count
end

function BoostService.RushArrivalGuardCount(): number
	return rushArrivalGuards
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
	if not checkRushArrival(player) then
		reply(false, "NotLoaded", nil) -- SEC-02 : garde d'arrivée pas encore examinée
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
				local gain = if kind == "Party" then partyGains[player] else nil
				if kind == "Party" then
					partyGains[player] = nil
				end
				Net.FireClient(Network.Names.ProgressEvent, player, {
					kind = "BoostEnded",
					boost = kind,
					cents = if gain and gain >= 1 then math.floor(gain) else nil,
				})
				publish(player, boosts)
			end
			seen[kind] = active
		end
		-- Sans écriture si rien ne change (MovementService compare) ; couvre aussi la réapparition et le siège quitté.
		MovementService.SetSpeedBoost(player, BoostRules.IsActive(boosts, "Speed", now))
		checkRushArrival(player)
		publishRush(player)
		publishWelcome(player)
	end
	purgeRushCarried(now)
end

-- Test PS5 du 14/12 : part de la Fête dans la dépense des clients (avec / sans elle, >= 1 ; 1 hors Fête).
function BoostService.PartyShare(player: Player): number
	local with = BoostService.GetSpendMultiplier(player)
	local without = BoostService.GetSpendMultiplier(player, true)
	if with ~= with or without ~= without or without <= 0 or with <= without then
		return 1
	end
	return with / without
end

-- Test PS5 du 14/12 : le joueur a-t-il une Fête (en réserve ou en cours) ? Faux sans profil.
function BoostService.HasParty(player: Player): boolean
	local boosts = boostsOf(player)
	if boosts == nil then
		return false
	end
	return (boosts.stock.Party or 0) > 0 or BoostRules.IsActive(boosts, "Party", os.time())
end

function BoostService.Init() end

function BoostService.Start()
	Net.OnServerEvent(Network.Names.BoostActivate, RefonteRequests.Validators.BoostActivate, onBoostActivate)
	-- Test PS5 du 14/12 : référence « €/s affichés sans la Fête » et Fête offerte par une mission à Fête.
	EconomyService.SetPartyShareProvider(BoostService.PartyShare)
	StoryService.SetPartyHooks(BoostService.HasParty, function(player: Player): boolean
		local given = BoostService.Grant(player, "Party", 1)
		return given > 0
	end)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, profile: PlayerDataService.Profile)
		publish(player, profile.Data.boosts)
		publishWelcome(player) -- DEC-163 : badge « ×2 » dès le chargement
		if profile.Data.rn then
			publishEarned(player, profile.Data.rn)
		end
		if player.Parent ~= nil and checkRushArrival(player) then
			publishRush(player) -- SEC-02 : attente posée par la garde visible tout de suite
		end
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.boosts)
			publishWelcome(player)
			if profile.Data.rn then
				publishEarned(player, profile.Data.rn)
			end
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lastActive[player] = nil
		partyGains[player] = nil
		forgetRush(player) -- SEC-02 : état gardé par UserId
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
