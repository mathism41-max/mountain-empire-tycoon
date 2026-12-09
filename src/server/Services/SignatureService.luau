--!strict
-- SignatureService : gestes des signatures B du lot 1 de l'arbre v2 (DEC-074, DEC-080) : cloche du car d'Émile (ACC_SB), levier de l'Heure de pointe et Marcel (REM_SB), nocturne (PIS_SB). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3 bis ; docs/TechnicalArchitecture.md « Arbre v2, lot 1 ») :
-- - SERVEUR AUTORITAIRE : le client n'envoie qu'un geste (Remote SignatureUse("Bell" | "Lever"), schéma exact
--   RefonteRequests, seau de débit Network). Le serveur vérifie profil chargé ("NotLoaded"), vallée du joueur occupée
--   ("NotOwner"), compétence acquise ("Locked"), station ouverte ("Unavailable"), recharge ("NotReady"), geste en
--   cours ("Busy"). Chaque refus est compté (GetRefusals, diagnostic MET_Debug) en plus des rejets de Net.
-- - AUCUN argent ni XP (D11) : la cloche REGROUPE des arrivées (le car est repris sur les arrivées suivantes,
--   VisitorRules.AddGroup « emprunté »), le levier donne +20 % de capacité aux remontées 60 s (Marcel : 40 s), la
--   nocturne × 1,20 les arrivées la nuit. Tout passe par des skieurs qui paient.
-- - États en MÉMOIRE de session (jamais sauvegardés) : rien n'est ajouté au profil (budget DEC-065 inchangé).
-- - Station fermée : la recharge attend (les instants à venir sont décalés chaque seconde) ; rien n'est perdu.
-- - « Rendre mes ❄ » retire l'effet en cours (le levier s'arrête) ; un car déjà en route arrive quand même.
-- - Pas de NightArrivalFactor d'EconomyAlpha (0,6) sur la refonte : la nuit ne change rien sans PIS_SB.
--
-- API publique (serveur) :
--   SignatureService.Tick(player, info): TickResult   -- appelé par VisitorService chaque seconde (avant les pas)
--   SignatureService.IsLeverActive(player): boolean   -- Heure de pointe en cours (gyrophares : SkillVisualService)
--   SignatureService.GetRefusals(): { [string]: number }   -- "<geste>:<refus>" -> nombre (diagnostic)
-- Remote : SignatureUse. Attributs Player (ClientContract.PlayerAttributes) : LeverEndsAt, LeverReadyAt, LeverBy,
-- BellReadyAt, BellArrivesAt, BellRegrouping, NightSkiing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local SignatureRules = require(Shared.Utilities.SignatureRules)

local DayCycleService = require(script.Parent.DayCycleService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type LeverState = Refonte.LeverState
type BellState = Refonte.BellState

-- Grandeurs de la station lues par VisitorService à cette seconde.
export type TickInfo = {
	open: boolean, -- station ouverte et simulation en marche
	maxQueue: number, -- plus longue file de remontée (VisitorRules.LongestLiftQueue)
	debt: number, -- skieurs du dernier car encore à reprendre (VisitorRules.ArrivalDebt)
}

export type TickResult = {
	liftBonus: number, -- + capacité de TOUTES les remontées (0 ou 0,20)
	nightFactor: number, -- × arrivées (1 ou 1,20)
	busSkiers: number, -- skieurs du car d'Émile qui arrive à cette seconde (0 sinon)
}

type Session = {
	lever: LeverState,
	bell: BellState,
	overSince: number?, -- file > AutoQueue depuis (Marcel)
	lastTick: number, -- os.time() du dernier Tick (décalage station fermée)
	debt: number, -- dernière dette connue du car (refus de la cloche)
}

local PATTR = ClientContract.PlayerAttributes
local USE_RULE: { [string]: Refonte.SkillRule } = table.freeze({ Bell = "EmileBus", Lever = "RushHour" })

local SignatureService = {}

local sessions: { [Player]: Session } = {}
local refusals: { [string]: number } = {}

local function sessionOf(player: Player): Session
	local session = sessions[player]
	if session == nil then
		session = {
			lever = SignatureRules.NewLever(),
			bell = SignatureRules.NewBell(),
			overSince = nil,
			lastTick = os.time(),
			debt = 0,
		}
		sessions[player] = session
	end
	return session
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
	local now = os.time()
	local session = sessionOf(player)
	local elapsed = math.max(0, now - session.lastTick)
	session.lastTick = now
	session.debt = if info.debt == info.debt then math.max(0, info.debt) else 0
	local result: TickResult = { liftBonus = 0, nightFactor = 1, busSkiers = 0 }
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
	local skiers, bell = SignatureRules.BellArrival(session.bell, now)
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
	elseif SignatureRules.LeverActive(session.lever, now) or session.lever.readyAt > now then
		-- Compétence rendue : l'effet en cours s'arrête (ARBRE §2.3 bis).
		session.lever = SignatureRules.NewLever()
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
	local open = StationService.IsOpen(player)
	local session = sessionOf(player)
	local now = os.time()
	if use == "Bell" then
		local ok, refusal, state = SignatureRules.RingBell(session.bell, now, open, session.debt)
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
		local session = sessionOf(player)
		publish(player, session, os.time())
		setIfChanged(player, PATTR.NightSkiing, false)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
	end)
end

return SignatureService
