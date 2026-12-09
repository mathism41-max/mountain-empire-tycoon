--!strict
-- SignatureService : gestes des signatures B du lot 1 de l'arbre v2 (DEC-074, DEC-080) : cloche du car d'Émile (ACC_SB), levier de l'Heure de pointe et Marcel (REM_SB), nocturne (PIS_SB). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3 bis ; docs/TechnicalArchitecture.md « Arbre v2, lot 1 ») :
-- - SERVEUR AUTORITAIRE : le client n'envoie qu'un geste (Remote SignatureUse("Bell" | "Lever"), schéma exact
--   RefonteRequests, seau de débit Network). Le serveur vérifie profil chargé ("NotLoaded"), vallée du joueur occupée
--   ("NotOwner"), compétence acquise ("Locked"), station ouverte ("Unavailable"), recharge ("NotReady"), geste en
--   cours ("Busy"), file des groupes pleine ("Full", cloche seulement, QA m9). Chaque refus est compté (GetRefusals,
--   diagnostic MET_Debug) en plus des rejets de Net.
-- - QA M4 (2026-12-09) : arrivée sans état gardé par ce serveur (« Jouer seul » / « Retour public », autre serveur) :
--   si le dernier instant de présence LU AU CHARGEMENT (OfflineService.GetArrivalDepartedAt, `away.departedAt` déjà
--   sauvegardé, horloge serveur) date de moins de 480 s, cloche et levier sont supposés utilisés à cet instant
--   (SignatureRules.ArrivalGuard). Rien de plus n'est sauvegardé ; jamais de TeleportData (falsifiable).
--   QA m12 : un état gardé par CE serveur n'est repris tel quel que si le joueur n'a joué nulle part depuis son départ
--   (SignatureRules.CarriedStateExact : départ lu au chargement <= départ d'ici + 2 s) ; sinon la garde s'y applique aussi.
--   QA m13 (décision du Studio Director) : quand la garde s'applique, dette de pire cas = taille du car
--   (SignatureRules.ArrivalGuardDebt, joueur qui a la cloche), rendue à VisitorService par TickResult.arrivalDebt.
--   m10 (revue QA du 2026-12-09) : la dette reste EN ATTENTE jusqu'à départ + CooldownSeconds et se pose dès que le
--   joueur a la cloche dans cette fenêtre (SignatureRules.GuardDebtWindow / ResolveGuardDebt, contrôlé à chaque Tick) :
--   « Rendre mes ❄ » avant de changer de serveur puis racheter la cloche ne l'efface plus. Une seule fois par session.
-- - AUCUN argent ni XP (D11) : la cloche REGROUPE des arrivées (le car est repris sur les arrivées suivantes,
--   VisitorRules.AddGroup « emprunté »), le levier donne +20 % de capacité aux remontées 60 s (Marcel : 40 s), la
--   nocturne × 1,20 les arrivées la nuit. Tout passe par des skieurs qui paient.
-- - États en MÉMOIRE de session (jamais sauvegardés) : rien n'est ajouté au profil (budget DEC-065 inchangé).
--   Relecture QA du 2026-12-09 : M1, au départ du joueur, cloche, levier et skieurs du car à reprendre sont GARDÉS en
--   mémoire du serveur par UserId (SignatureRules.CarryUntil, au moins 15 min) puis rendus à son retour (dette :
--   TakeCarriedDebt, lue par VisitorService) ; m1 rendre ses ❄ arrête l'Heure de pointe mais garde le repos ; m2 la
--   cloche et le levier suivent la même règle d'ouverture que Tick (VisitorRules.CanRun) ; m4 le car n'arrive que si
--   la file des groupes peut le recevoir (sinon il attend ; cloche refusée « Full », QA m9) ; m5 aucune session
--   recréée pour un joueur parti.
-- - Station fermée : la recharge attend (les instants à venir sont décalés chaque seconde) ; rien n'est perdu.
-- - « Rendre mes ❄ » retire l'effet en cours (le levier s'arrête) ; un car déjà en route arrive quand même.
-- - Pas de NightArrivalFactor d'EconomyAlpha (0,6) sur la refonte : la nuit ne change rien sans PIS_SB.
--
-- API publique (serveur) :
--   SignatureService.Tick(player, info): TickResult   -- appelé par VisitorService chaque seconde (avant les pas)
--   SignatureService.IsLeverActive(player): boolean   -- Heure de pointe en cours (gyrophares : SkillVisualService)
--   SignatureService.GetRefusals(): { [string]: number }   -- "<geste>:<refus>" -> nombre (diagnostic, MET_Debug)
--   SignatureService.TakeCarriedDebt(player): number   -- dette du car gardée au départ (une fois, VisitorService)
--   SignatureService.CarriedCount(): number   -- états gardés pour des joueurs partis (diagnostic)
--   SignatureService.ArrivalGuardCount(): number   -- QA M4 : arrivées où des recharges ont été posées (diagnostic)
--   SignatureService.ResetForDebug(player): boolean   -- MET_Debug "SignatureReset", Studio seulement
-- Remote : SignatureUse. Attributs Player (ClientContract.PlayerAttributes) : LeverEndsAt, LeverReadyAt, LeverBy,
-- BellReadyAt, BellArrivesAt, BellRegrouping, NightSkiing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local SignatureRules = require(Shared.Utilities.SignatureRules)

local DayCycleService = require(script.Parent.DayCycleService)
local OfflineService = require(script.Parent.OfflineService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local ValleyService = require(script.Parent.ValleyService)

type LeverState = Refonte.LeverState
type BellState = Refonte.BellState

-- Grandeurs de la station lues par VisitorService à cette seconde.
export type TickInfo = {
	open: boolean, -- station ouverte et simulation en marche
	maxQueue: number, -- plus longue file de remontée (VisitorRules.LongestLiftQueue)
	debt: number, -- skieurs du dernier car encore à reprendre (VisitorRules.ArrivalDebt)
	groupRoom: number?, -- QA m4 : places libres dans la file des groupes (VisitorRules.GroupRoom) ; nil = sans limite
}

export type TickResult = {
	liftBonus: number, -- + capacité de TOUTES les remontées (0 ou 0,20)
	nightFactor: number, -- × arrivées (1 ou 1,20)
	busSkiers: number, -- skieurs du car d'Émile qui arrive à cette seconde (0 sinon)
	arrivalDebt: number, -- QA m13 : dette de pire cas posée par la garde d'arrivée (une seule fois ; 0 sinon)
}

type Session = {
	lever: LeverState,
	bell: BellState,
	overSince: number?, -- file > AutoQueue depuis (Marcel)
	lastTick: number, -- os.time() du dernier Tick (décalage station fermée)
	debt: number, -- dernière dette connue du car (refus de la cloche)
	open: boolean, -- QA m2 : la simulation tourne (VisitorRules.CanRun, lu au dernier Tick) : même règle que Tick
	groupRoom: number, -- QA m4 : places libres dans la file des groupes au dernier Tick
	arrivalChecked: boolean, -- QA M4 : garde d'arrivée examinée (profil chargé)
	carriedLeftAt: number?, -- QA m12 : état repris de la mémoire de ce serveur, gardé au départ à cet instant
	pendingDebt: number, -- QA m13 : dette de pire cas à rendre au prochain Tick (0 = rien)
	-- m10 (revue QA du 2026-12-09) : dette de pire cas en attente de la cloche (posée dès que le joueur a EmileBus avant
	-- `untilAt` = départ + CooldownSeconds ; une seule fois par session).
	guardDebt: SignatureRules.GuardDebt?,
}

-- QA M1 : état d'un joueur parti, gardé en mémoire du SERVEUR (par UserId, jamais sauvegardé) jusqu'à `untilAt`.
-- QA m12 : `leftAt` = os.time() du départ (comparé au départ lu au chargement suivant).
type Carry = { lever: LeverState, bell: BellState, debt: number, untilAt: number, leftAt: number }

local PATTR = ClientContract.PlayerAttributes
local USE_RULE: { [string]: Refonte.SkillRule } = table.freeze({ Bell = "EmileBus", Lever = "RushHour" })
-- QA M1 : durée minimale de garde après le départ (skieurs du car encore à reprendre).
local CARRY_KEEP_SECONDS = 900

local SignatureService = {}

local sessions: { [Player]: Session } = {}
local carried: { [number]: Carry } = {}
local refusals: { [string]: number } = {}
local arrivalGuards = 0 -- QA M4 : arrivées où la garde a posé des recharges (diagnostic)

local function newSession(): Session
	return {
		lever = SignatureRules.NewLever(),
		bell = SignatureRules.NewBell(),
		overSince = nil,
		lastTick = os.time(),
		debt = 0,
		open = false,
		groupRoom = math.huge,
		arrivalChecked = false,
		carriedLeftAt = nil,
		pendingDebt = 0,
		guardDebt = nil,
	}
end

-- m10 : pose la dette de pire cas en attente si le joueur a (ou vient d'obtenir) la cloche dans la fenêtre.
local function resolveGuardDebt(player: Player, session: Session, now: number)
	local pending = session.guardDebt
	if pending == nil then
		return
	end
	local debt, rest = SignatureRules.ResolveGuardDebt(pending, ProgressService.HasRule(player, "EmileBus"), now)
	session.guardDebt = rest
	if debt > 0 then
		session.pendingDebt = math.max(session.pendingDebt, debt)
	end
end

-- QA M4 : arrivée SANS état gardé en mémoire de ce serveur (changement de serveur, « Jouer seul » / « Retour public ») :
-- si le dernier instant de présence lu au chargement (OfflineService, `away.departedAt`, horloge serveur) date de moins
-- de la recharge de la cloche, cloche et levier sont supposés utilisés à cet instant (SignatureRules.ArrivalGuard).
-- QA m12 : aussi sur un état gardé par ce serveur si le joueur a joué ailleurs depuis (SignatureRules.CarriedStateExact).
-- QA m13 : dette de pire cas (SignatureRules.ArrivalGuardDebt) si le joueur a la cloche, rendue au prochain Tick.
-- Attend que le profil soit chargé (nil) ; examinée une seule fois par session.
local function applyArrivalGuard(player: Player, session: Session)
	if session.arrivalChecked then
		return
	end
	local departedAt = OfflineService.GetArrivalDepartedAt(player)
	if departedAt == nil then
		return -- profil pas encore chargé : nouvel essai au prochain appel
	end
	session.arrivalChecked = true
	local leftAt = session.carriedLeftAt
	if leftAt ~= nil and SignatureRules.CarriedStateExact(leftAt, departedAt) then
		return -- état exact de ce serveur, aucun jeu ailleurs depuis : aucune supposition
	end
	local now = os.time()
	local lever, bell = SignatureRules.ArrivalGuard(session.lever, session.bell, departedAt, now)
	if bell.readyAt ~= session.bell.readyAt or lever.readyAt ~= session.lever.readyAt then
		arrivalGuards += 1
		print(
			`[Signature] {player.UserId} : arrivée {now - math.min(departedAt, now)} s après un départ, recharges posées`
		)
	end
	session.lever = lever
	session.bell = bell
	-- m10 : dette en attente jusqu'à départ + CooldownSeconds, posée dès que le joueur a la cloche (tout de suite s'il
	-- l'a déjà ; sinon à chaque Tick : rachat après « Rendre mes ❄ » sur l'ancien serveur).
	session.guardDebt = SignatureRules.GuardDebtWindow(departedAt, now)
	resolveGuardDebt(player, session, now)
end

-- QA m5 : jamais de session pour un joueur déjà parti (Tick ou ProfileLoaded tardifs) : l'appelant vérifie
-- `player.Parent`. Une session neuve reprend l'état gardé au départ (QA M1), sauf la dette, reprise par VisitorService.
-- Garde d'arrivée (QA M4) sans état gardé, ou sur l'état gardé si le joueur a joué ailleurs depuis (QA m12).
local function sessionOf(player: Player): Session
	local session = sessions[player]
	if session == nil then
		session = newSession()
		local carry = carried[player.UserId]
		if carry and carry.untilAt > os.time() then
			session.carriedLeftAt = carry.leftAt -- QA m12 : exact seulement sans jeu ailleurs depuis (applyArrivalGuard)
			session.lever = carry.lever
			session.bell = carry.bell
			-- Repris une seule fois : seule la dette reste (TakeCarriedDebt).
			carried[player.UserId] = {
				lever = SignatureRules.NewLever(),
				bell = SignatureRules.NewBell(),
				debt = carry.debt,
				untilAt = carry.untilAt,
				leftAt = carry.leftAt,
			}
		end
		sessions[player] = session
	end
	applyArrivalGuard(player, session)
	return session
end

local function forget(player: Player)
	local session = sessions[player]
	sessions[player] = nil
	if session == nil then
		return
	end
	local now = os.time()
	local carry: Carry = {
		lever = session.lever,
		bell = session.bell,
		debt = session.debt,
		untilAt = SignatureRules.CarryUntil(session.lever, session.bell, now, CARRY_KEEP_SECONDS),
		leftAt = now,
	}
	carried[player.UserId] = carry
end

-- Purge des états gardés expirés (au plus une passe par minute).
local lastPurge = 0
local function purgeCarried(now: number)
	if now - lastPurge < 60 then
		return
	end
	lastPurge = now
	for userId, carry in carried do
		if carry.untilAt <= now then
			carried[userId] = nil
		end
	end
end

local function setIfChanged(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function publish(player: Player, session: Session, now: number)
	setIfChanged(player, PATTR.LeverEndsAt, SignatureRules.LeverEndsAtAttribute(session.lever, now))
	setIfChanged(player, PATTR.LeverReadyAt, SignatureRules.LeverReadyAtAttribute(session.lever, now))
	setIfChanged(player, PATTR.LeverBy, session.lever.by)
	setIfChanged(player, PATTR.BellReadyAt, SignatureRules.BellReadyAtAttribute(session.bell, now))
	setIfChanged(player, PATTR.BellArrivesAt, SignatureRules.BellArrivesAtAttribute(session.bell, now))
	setIfChanged(player, PATTR.BellRegrouping, math.max(0, math.floor(session.debt)))
end

-- Une seconde de station : recharge suspendue si fermée, car qui arrive, Marcel, bonus du levier, nocturne.
function SignatureService.Tick(player: Player, info: TickInfo): TickResult
	local result: TickResult = { liftBonus = 0, nightFactor = 1, busSkiers = 0, arrivalDebt = 0 }
	if player.Parent == nil then
		return result -- QA m5 : joueur parti, aucune session recréée
	end
	local now = os.time()
	purgeCarried(now)
	local session = sessionOf(player)
	resolveGuardDebt(player, session, now) -- m10 : cloche obtenue après l'arrivée, dans la fenêtre
	-- QA m13 : dette de pire cas de la garde d'arrivée, rendue une seule fois (VisitorService la pose).
	result.arrivalDebt = session.pendingDebt
	session.pendingDebt = 0
	local elapsed = math.max(0, now - session.lastTick)
	session.lastTick = now
	session.debt = if info.debt == info.debt then math.max(0, info.debt) else 0
	session.open = info.open
	session.groupRoom = if info.groupRoom ~= nil and info.groupRoom == info.groupRoom
		then math.max(0, info.groupRoom)
		else math.huge
	if not info.open then
		-- Station fermée : la recharge attend (rien n'est perdu), Marcel ne surveille pas.
		session.lever = SignatureRules.HoldLever(session.lever, now, elapsed) or session.lever
		session.bell = SignatureRules.HoldBell(session.bell, now, elapsed) or session.bell
		session.overSince = nil
		setIfChanged(player, PATTR.NightSkiing, false)
		publish(player, session, now)
		return result
	end
	-- Car d'Émile en route : il arrive même si la compétence a été rendue entre-temps.
	-- QA m4 : il n'arrive que si la file des groupes peut recevoir tous ses skieurs (sinon il attend une seconde).
	local skiers, bell = SignatureRules.BellArrival(session.bell, now, nil, session.groupRoom)
	session.bell = bell or session.bell
	result.busSkiers = skiers
	if ProgressService.HasRule(player, "RushHour") then
		session.overSince = SignatureRules.TrackQueue(session.overSince, session.lever, info.maxQueue, now)
		if SignatureRules.MarcelShouldPull(session.lever, session.overSince, now) then
			local ok, _, state = SignatureRules.PullLever(session.lever, now, "Marcel")
			if ok and state then
				session.lever = state
				session.overSince = nil
			end
		end
		result.liftBonus = SignatureRules.LeverBonus(session.lever, now)
	elseif SignatureRules.LeverActive(session.lever, now) then
		-- Compétence rendue : l'effet en cours s'arrête (ARBRE §2.3 bis) ; QA m1 : le repos (readyAt) est GARDÉ.
		session.lever = SignatureRules.StopLever(session.lever, now)
		session.overSince = nil
	else
		session.overSince = nil
	end
	local night = DayCycleService.IsNight()
	result.nightFactor = SignatureRules.NightArrivalFactor(ProgressService.HasRule(player, "NightSkiing"), night)
	setIfChanged(player, PATTR.NightSkiing, result.nightFactor > 1)
	publish(player, session, now)
	return result
end

function SignatureService.IsLeverActive(player: Player): boolean
	local session = sessions[player]
	return session ~= nil and SignatureRules.LeverActive(session.lever, os.time())
end

function SignatureService.GetRefusals(): { [string]: number }
	return table.clone(refusals)
end

-- QA M1 : skieurs du car d'Émile encore à reprendre, gardés au départ du joueur ; lus UNE fois par VisitorService à la
-- création de sa simulation (0 ensuite, ou si rien n'est gardé).
function SignatureService.TakeCarriedDebt(player: Player): number
	local carry = carried[player.UserId]
	if carry == nil or carry.untilAt <= os.time() then
		return 0
	end
	local debt = carry.debt
	carry.debt = 0
	return if debt == debt and debt > 0 then debt else 0
end

-- Diagnostic (QA M4) : nombre d'arrivées où la garde d'arrivée a posé des recharges depuis le démarrage du serveur.
function SignatureService.ArrivalGuardCount(): number
	return arrivalGuards
end

-- MET_Debug "SignatureReset" (Studio SEULEMENT) : cloche et levier prêts, aucun car en route, aucune Heure de pointe
-- (après une relance de Play, la garde d'arrivée QA M4 pose sinon jusqu'à 8 min de recharge). Rien n'est sauvegardé.
function SignatureService.ResetForDebug(player: Player): boolean
	if not RunService:IsStudio() or player.Parent == nil or PlayerDataService.GetProfile(player) == nil then
		return false
	end
	local session = sessionOf(player)
	session.lever = SignatureRules.NewLever()
	session.bell = SignatureRules.NewBell()
	session.overSince = nil
	session.guardDebt = nil -- m10 : plus de dette en attente après une remise à zéro de debug
	publish(player, session, os.time())
	return true
end

-- Diagnostic (MET_Debug) : nombre d'états gardés pour des joueurs partis.
function SignatureService.CarriedCount(): number
	local count = 0
	for _ in carried do
		count += 1
	end
	return count
end

local function onUse(player: Player, useArg: unknown)
	local use = useArg :: Refonte.SignatureUseKind
	local function reply(ok: boolean, refusal: string?, endsAt: number?)
		if not ok then
			local key = `{use}:{refusal or "?"}`
			refusals[key] = (refusals[key] or 0) + 1
		end
		Net.FireClient(
			Network.Names.ActionResult,
			player,
			{
				action = "SignatureUse",
				ok = ok,
				error = refusal :: any,
				use = use,
				endsAt = endsAt,
			} :: ClientContract.ActionResult
		)
	end
	if PlayerDataService.GetProfile(player) == nil then
		reply(false, "NotLoaded", nil)
		return
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		reply(false, "NotOwner", nil)
		return
	end
	local rule = USE_RULE[use]
	if rule == nil then
		reply(false, "Invalid", nil)
		return
	end
	if not ProgressService.HasRule(player, rule) then
		reply(false, "Locked", nil)
		return
	end
	if player.Parent == nil then
		return
	end
	-- QA m2 : même règle que Tick (la simulation tourne : VisitorRules.CanRun), pas StationService.IsOpen.
	local session = sessionOf(player)
	local open = session.open
	local now = os.time()
	if use == "Bell" then
		-- QA m9 : la place dans la file des groupes est testée par RingBell, EN DERNIER (cloche prête) : refus distinct
		-- "Full", aucune recharge consommée ; "Busy" ne veut plus dire que « un car est déjà en route ».
		local ok, refusal, state =
			SignatureRules.RingBell(session.bell, now, open, session.debt, nil, session.groupRoom)
		if ok and state then
			session.bell = state
			publish(player, session, now)
			reply(true, nil, state.arrivesAt)
		else
			reply(false, refusal, nil)
		end
		return
	end
	if not open then
		reply(false, "Unavailable", nil)
		return
	end
	local ok, refusal, state = SignatureRules.PullLever(session.lever, now, "Player")
	if ok and state then
		session.lever = state
		session.overSince = nil
		publish(player, session, now)
		reply(true, nil, state.endsAt)
	else
		reply(false, refusal, nil)
	end
end

function SignatureService.Init() end

function SignatureService.Start()
	Net.OnServerEvent(Network.Names.SignatureUse, RefonteRequests.Validators.SignatureUse, onUse)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		if player.Parent == nil then
			return -- QA m5
		end
		local session = sessionOf(player)
		publish(player, session, os.time())
		setIfChanged(player, PATTR.NightSkiing, false)
	end)
	Players.PlayerRemoving:Connect(forget)
end

return SignatureService
