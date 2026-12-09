--!strict
-- GuideService : Guide des Neiges, version simple (lot V1-G, DEC-066 point 5, DEC-067 ; CONTENU_V1 v0.2 §3.10) : horloge des visites en secondes de station ouverte, visite de 3 min, note sur 100 lue dans les grandeurs du serveur, flocons (±1 par visite), primes une fois par niveau, attractivité, rattrapage. Propriétaire : lead-luau-developer.
--
-- Règles PURES : Utilities/SnowGuideRules ; valeurs : Config/EconomyAlpha.Guide ; types et contrat ui-ux : Types/V1.
--
-- Garanties (skill roblox-security-review) :
-- - SEUL écrivain du champ v8 `guide` en jeu (PlayerData : défauts, migration et assainissement au chargement
--   seulement). boostLeft et boostPct remis à 0 (sans usage en V1). Aucun octet de plus dans la sauvegarde.
-- - AUCUNE Remote client -> serveur : rien ne déclenche une visite ni ne fixe une note depuis le client (Studio :
--   MET_Debug seulement, DebugService, refusé hors Studio). Le client reçoit la Remote "Notice" { kind = "GuideVisit" }
--   à la fin d'une visite et des attributs Player en lecture seule (ClientContract : Flakes, BestFlakes, GuideVisit*,
--   GuideScore, GuideCriteria, GuideLowest).
-- - Note calculée par le SERVEUR à la fin de la visite, sur l'état du serveur à cet instant : attributs SnowQuality
--   (SlopeService) et ServiceDetail (VisitorService), pistes valides reliées (SlopeService, LiftService,
--   DomainRules.CountedSlopes), `v1` (école, bar d'altitude), beauté (BeautyService). Rien ne vient du client.
-- - Argent : payeur RÉSERVÉ (EconomyService.IssueGuidePayer, raison "Guide", prime : jamais "Customer"). « État avant
--   argent » : `guide.best` relevé AVANT le crédit, dans le même pas synchrone ; une prime ne peut donc jamais être
--   versée deux fois (redescendre puis remonter ne repaie rien). Crédit refusé (plafond du solde) : prime perdue,
--   journalisée (jamais de second essai).
-- - Horloge : une boucle d'une seconde ; rien ne bouge station fermée ni hors ligne ; une visite interrompue
--   (départ) recommence entièrement à la session suivante (nextVisitIn = 1 dans le profil pendant la visite).
-- - Aucune dépendance à VisitorService (qui lit GetAttractBonus) : pas de require circulaire.
--
-- API publique (serveur) :
--   GuideService.GetAttractBonus(player): number          -- VisitorService, chaque seconde (+0,05 par flocon > 2)
--   GuideService.GetFlakes(player): (number?, number?)      -- note en cours, meilleur niveau (nil : profil absent)
--   GuideService.HasBest(player, flakes): boolean           -- StoryService (mission 4.2 « GuideFlakes2 »), hôtel
--   GuideService.HotelOccupancy(player): number             -- lot V1-4 : 0,75 / 0,80 / 0,85 selon la note
--   GuideService.SetMissionProbe(fn: (Player) -> boolean)   -- StoryService (chapitre 4) : mission 4.2 ouverte ?
--   GuideService.Noted : Signal<(Player, GuideOutcome, GuideScore)> -- fin de visite (ouverture du chapitre 4…)
--   GuideService.GetDebugState / PreviewScore / ForceVisitForDebug / EndVisitForDebug / SkipForDebug /
--     SetForDebug / SetMissionForDebug  -- Studio seulement (MET_Debug)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local AlphaTypes = require(Shared.Types.Alpha)
local ClientContract = require(Shared.Types.ClientContract)
local DomainRules = require(Shared.Utilities.DomainRules)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Signal = require(Shared.Utilities.Signal)
local SkillTreeRules = require(Shared.Utilities.SkillTreeRules)
local SnowGuideRules = require(Shared.Utilities.SnowGuideRules)
local V1 = require(Shared.Types.V1)
local V1Rules = require(Shared.Utilities.V1Rules)

local BeautyService = require(script.Parent.BeautyService)
local EconomyService = require(script.Parent.EconomyService)
local LiftService = require(script.Parent.LiftService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SlopeService = require(script.Parent.SlopeService)
local StationService = require(script.Parent.StationService)

type GuideClock = V1.GuideClock
type GuideInput = V1.GuideInput
type GuideOutcome = V1.GuideOutcome
type GuideScore = V1.GuideScore
type GuideTickContext = V1.GuideTickContext
type GuideTickEvent = V1.GuideTickEvent

local PATTR = ClientContract.PlayerAttributes
local IS_STUDIO = RunService:IsStudio()
local UNTIL_TOLERANCE = 1.5 -- s : GuideVisitUntil n'est recalé que s'il dérive (fermeture pendant la visite)

-- Mémoire de session (rien de sauvegardé ici).
type Session = {
	visitLeft: number, -- secondes ouvertes restantes de la visite en cours (0 : aucune)
	lastScore: GuideScore?, -- dernière note de la session (critères : mémoire de session seulement)
	lastOutcome: GuideOutcome?,
	lastEvent: GuideTickEvent,
	missionForced: boolean?, -- MET_Debug : mission 4.2 forcée ouverte (true) ou fermée (false)
}

local GuideService = {}

GuideService.Noted = Signal.new() :: Signal.Signal<Player, GuideOutcome, GuideScore>

local payGuide: ((Player, number) -> boolean)? = nil
local sessions: { [Player]: Session } = {}
local missionProbe: ((Player) -> boolean)? = nil
local random = Random.new()

local function draw(min: number, max: number): number
	return random:NextInteger(math.floor(min), math.floor(max))
end

local function guideOf(player: Player): AlphaTypes.GuideData?
	local profile = PlayerDataService.GetProfile(player)
	local guide = if profile then profile.Data.guide else nil
	return if typeof(guide) == "table" then guide else nil
end

local function setIfChanged(player: Player, name: string, value: any)
	if player:GetAttribute(name) ~= value then
		player:SetAttribute(name, value)
	end
end

local function publish(player: Player)
	local guide = guideOf(player)
	local session = sessions[player]
	if guide == nil or session == nil then
		return
	end
	setIfChanged(player, PATTR.Flakes, guide.flakes)
	setIfChanged(player, PATTR.BestFlakes, guide.best)
	local left = math.ceil(session.visitLeft)
	setIfChanged(player, PATTR.GuideVisitLeft, left)
	if left > 0 then
		local target = math.floor(Workspace:GetServerTimeNow() + left)
		local current = player:GetAttribute(PATTR.GuideVisitUntil)
		if typeof(current) ~= "number" or math.abs(current - target) > UNTIL_TOLERANCE then
			player:SetAttribute(PATTR.GuideVisitUntil, target)
		end
	else
		setIfChanged(player, PATTR.GuideVisitUntil, 0)
	end
	local score = session.lastScore
	setIfChanged(player, PATTR.GuideScore, if score then score.score else 0)
	setIfChanged(player, PATTR.GuideCriteria, if score then SnowGuideRules.CriteriaAttribute(score) else "")
	setIfChanged(player, PATTR.GuideLowest, if score then score.lowest else "")
end

-- Pistes valides reliées à au moins une remontée (même règle que l'attractivité : DomainRules.CountedSlopes). Copies
-- du domaine (jamais les listes de la station).
local function countedSlopes(player: Player): number
	local domainSlopes: { AlphaTypes.DomainSlope } = {}
	local domainLifts: { AlphaTypes.DomainLift } = {}
	for _, slope in SlopeService.GetValidSlopes(player) do
		table.insert(domainSlopes, {
			id = slope.id,
			points = slope.points,
			lengthMeters = slope.lengthMeters,
			difficulty = slope.difficulty,
		})
	end
	for _, lift in LiftService.Describe(player) or {} do
		local length = lift.lengthMeters
		if length ~= nil then
			table.insert(domainLifts, {
				id = lift.id,
				kind = lift.kind,
				bottom = lift.bottom,
				top = lift.top,
				level = lift.level,
				lengthMeters = length,
			})
		end
	end
	return #DomainRules.CountedSlopes({ slopes = domainSlopes, lifts = domainLifts })
end

-- Arbre v2 : points « note des pistes » des compétences acquises (plafonnés), 0 sans profil complet.
local function treeSlopeNote(data: any): number
	local progress = data.progress
	if typeof(progress) ~= "table" or typeof(progress.skills) ~= "table" then
		return 0
	end
	return SkillTreeRules.Totals(progress.skills).SlopeNote or 0
end

-- Grandeurs du serveur à cet instant (CONTENU_V1 §3.10, tableau des 5 critères).
local function inputOf(player: Player, data: any): GuideInput
	local wait, welcome, food = SnowGuideRules.ParseServiceDetail(player:GetAttribute(PATTR.ServiceDetail))
	local snow = player:GetAttribute(PATTR.SnowQuality)
	local v1 = if typeof(data.v1) == "number" then data.v1 else 0
	return {
		snowQuality = if typeof(snow) == "number" then snow else 0,
		slopes = countedSlopes(player),
		wait = wait,
		welcome = welcome,
		food = food,
		schoolSteps = V1Rules.StepsOwned(v1, "School"),
		altBarOpen = V1Rules.IsDone(v1, "AltBar"),
		beauty = BeautyService.GetStation(player),
		-- Arbre v2 (PIS) : note des pistes. Totaux recalculés depuis le profil (règles pures) : GuideService ne peut pas
		-- requérir ProgressService (cycle ProgressService -> StoryService -> GuideService).
		slopeNote = treeSlopeNote(data),
	}
end

local function missionOpen(player: Player, session: Session): boolean
	if session.missionForced ~= nil then
		return session.missionForced
	end
	local probe = missionProbe
	if probe == nil then
		return false -- chapitre 4 pas encore codé : seul le rattrapage (b) (6 000e client) peut jouer
	end
	local ok, value = pcall(probe, player)
	return ok and value == true
end

local function contextOf(player: Player, data: any, session: Session): GuideTickContext
	local welcomed = if typeof(data.stats) == "table" then data.stats.skiersWelcomed else 0
	return {
		open = StationService.IsOpen(player),
		skiersWelcomed = if typeof(welcomed) == "number" then welcomed else 0,
		missionOpen = missionOpen(player, session),
		draw = draw,
	}
end

local function clockOf(guide: AlphaTypes.GuideData, session: Session): GuideClock
	return { flakes = guide.flakes, best = guide.best, nextVisitIn = guide.nextVisitIn, visitLeft = session.visitLeft }
end

-- Recopie l'horloge dans le profil (bornes du schéma) et la session.
local function store(guide: AlphaTypes.GuideData, session: Session, clock: GuideClock)
	guide.flakes = math.clamp(clock.flakes, 0, Limits.SchemaMaxFlakes)
	guide.best = math.clamp(math.max(clock.best, guide.flakes), 0, Limits.SchemaMaxFlakes)
	guide.nextVisitIn = math.clamp(math.ceil(clock.nextVisitIn), 0, Limits.SchemaMaxGuideSeconds)
	guide.boostLeft = 0
	guide.boostPct = 0
	session.visitLeft = math.max(0, clock.visitLeft)
end

-- Fin de visite : note, flocons, meilleur niveau relevé AVANT la prime, prime, Notice, signal. Synchrone.
local function conclude(player: Player, data: any, guide: AlphaTypes.GuideData, session: Session, clock: GuideClock)
	local score = SnowGuideRules.Score(inputOf(player, data))
	local outcome = SnowGuideRules.Conclude(clock, score.computed, draw)
	store(guide, session, clock)
	session.lastScore = score
	session.lastOutcome = outcome
	PlayerDataService.MarkDirty(player)
	local paid = 0
	local pay = payGuide
	if outcome.rewardCents > 0 then
		if pay ~= nil and pay(player, outcome.rewardCents) then
			paid = outcome.rewardCents
		else
			warn(`[Guide] {player.UserId} : prime de {outcome.rewardCents} centimes refusée (plafond du solde ?)`)
		end
	end
	publish(player)
	local notice: V1.GuideVisitNotice = {
		kind = "GuideVisit",
		flakes = outcome.flakes,
		previous = outcome.previous,
		best = outcome.best,
		bestRaised = outcome.bestRaised,
		cents = paid,
		score = score.score,
		criteria = SnowGuideRules.CriteriaAttribute(score),
		lowest = score.lowest,
	}
	Net.FireClient(Network.Names.Notice, player, notice)
	print(
		`[Guide] {player.UserId} : note {score.score}/100 ({SnowGuideRules.CriteriaAttribute(score)}), calculée `
			.. `{score.computed}, flocons {outcome.previous} -> {outcome.flakes} (meilleur {outcome.best}), prime {paid}, `
			.. `suivante dans {outcome.nextVisitIn} s`
	)
	GuideService.Noted:Fire(player, outcome, score)
end

-- Avance l'horloge d'un joueur de `seconds` secondes (1 par tic ; davantage avec MET_Debug GuideSkip).
local function advance(player: Player, seconds: number): GuideTickEvent?
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	local guide = guideOf(player)
	if profile == nil or session == nil or guide == nil then
		return nil
	end
	local data = profile.Data
	local clock = clockOf(guide, session)
	local event = SnowGuideRules.Tick(clock, seconds, contextOf(player, data, session))
	store(guide, session, clock)
	session.lastEvent = event
	if event == "VisitDone" then
		conclude(player, data, guide, session, clock)
	elseif event == "Scheduled" or event == "CaughtUp" or event == "VisitStarted" then
		PlayerDataService.MarkDirty(player)
		if event == "VisitStarted" then
			print(`[Guide] {player.UserId} : visite du Guide des Neiges ({EconomyAlpha.Guide.VisitSeconds} s ouvertes)`)
		end
	end
	publish(player)
	return event
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	if sessions[player] == nil then
		sessions[player] = { visitLeft = 0, lastScore = nil, lastOutcome = nil, lastEvent = "None" }
	end
	local guide = guideOf(player)
	if guide and (guide.boostLeft ~= 0 or guide.boostPct ~= 0) then
		guide.boostLeft = 0 -- ancien multiplicateur de A5 : sans usage en V1
		guide.boostPct = 0
	end
	publish(player)
end

local function tick()
	for player in sessions do
		local ok, err = pcall(advance, player, 1)
		if not ok then
			warn(`[Guide] {err}`)
		end
	end
end

-- ===== API publique =====

function GuideService.GetAttractBonus(player: Player): number
	local guide = guideOf(player)
	return if guide then SnowGuideRules.AttractBonus(guide.flakes) else 0
end

function GuideService.GetFlakes(player: Player): (number?, number?)
	local guide = guideOf(player)
	if guide == nil then
		return nil, nil
	end
	return guide.flakes, guide.best
end

-- Meilleur niveau >= flakes (objectif « GuideFlakes2 » de la mission 4.2, condition de l'hôtel).
function GuideService.HasBest(player: Player, flakes: number): boolean
	local guide = guideOf(player)
	return guide ~= nil and typeof(flakes) == "number" and guide.best >= flakes
end

-- Lot V1-4 : occupation de l'hôtel à l'aube selon la note en cours.
function GuideService.HotelOccupancy(player: Player): number
	local guide = guideOf(player)
	return SnowGuideRules.HotelOccupancy(if guide then guide.flakes else 0)
end

-- StoryService (chapitre 4, à venir) : fonction « mission 4.2 ouverte ? » pour le rattrapage (a). Un seul appel.
function GuideService.SetMissionProbe(probe: (Player) -> boolean)
	assert(missionProbe == nil, "[Guide] SetMissionProbe déjà appelé")
	missionProbe = probe
end

-- ===== MET_Debug (Studio seulement) =====

function GuideService.GetDebugState(player: Player): { [string]: any }?
	local guide = guideOf(player)
	local session = sessions[player]
	local profile = PlayerDataService.GetProfile(player)
	if guide == nil or session == nil or profile == nil then
		return nil
	end
	local ctx = contextOf(player, profile.Data, session)
	local clock = clockOf(guide, session)
	return {
		guide = table.clone(guide),
		visitLeft = session.visitLeft,
		scheduled = SnowGuideRules.IsScheduled(clock),
		open = ctx.open,
		skiersWelcomed = ctx.skiersWelcomed,
		missionOpen = ctx.missionOpen,
		missionForced = session.missionForced,
		catchUpWanted = SnowGuideRules.CatchUpWanted(clock, ctx),
		attractBonus = SnowGuideRules.AttractBonus(guide.flakes),
		hotelOccupancy = SnowGuideRules.HotelOccupancy(guide.flakes),
		lastEvent = session.lastEvent,
		lastScore = if session.lastScore then table.clone(session.lastScore) else nil,
		lastOutcome = if session.lastOutcome then table.clone(session.lastOutcome) else nil,
	}
end

-- Note que donnerait l'état actuel (sans rien changer) : entrées et détail.
function GuideService.PreviewScore(player: Player): (GuideInput?, GuideScore?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil, nil
	end
	local input = inputOf(player, profile.Data)
	return input, SnowGuideRules.Score(input)
end

-- Commence une visite tout de suite (station ouverte ou non : le compte de la visite reste en pause si elle est fermée).
function GuideService.ForceVisitForDebug(player: Player): boolean
	local guide = guideOf(player)
	local session = sessions[player]
	if not IS_STUDIO or guide == nil or session == nil then
		return false
	end
	session.visitLeft = EconomyAlpha.Guide.VisitSeconds
	guide.nextVisitIn = 1
	PlayerDataService.MarkDirty(player)
	publish(player)
	return true
end

-- Termine la visite en cours tout de suite (note RÉELLE, prime RÉELLE par le vrai chemin) ; sans visite : en commence
-- une et la termine. ATTENTION : en Studio, le profil DEV est la sauvegarde PS5 du créateur ; la prime y reste.
function GuideService.EndVisitForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	local guide = guideOf(player)
	local session = sessions[player]
	if not IS_STUDIO or profile == nil or guide == nil or session == nil then
		return false
	end
	local clock = clockOf(guide, session)
	clock.visitLeft = 0
	conclude(player, profile.Data, guide, session, clock)
	session.lastEvent = "VisitDone"
	return true
end

-- Avance l'horloge de `seconds` secondes OUVERTES d'un coup (respecte la fermeture : rien si la station est fermée).
function GuideService.SkipForDebug(player: Player, seconds: number): GuideTickEvent?
	if not IS_STUDIO or typeof(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 then
		return nil
	end
	return advance(player, math.min(seconds, Limits.SchemaMaxGuideSeconds))
end

-- Fixe la note, le meilleur niveau et/ou le compte (nil : inchangé). Aucune prime versée ni reprise.
function GuideService.SetForDebug(player: Player, flakes: number?, best: number?, nextVisitIn: number?): boolean
	local guide = guideOf(player)
	local session = sessions[player]
	if not IS_STUDIO or guide == nil or session == nil then
		return false
	end
	local clock = clockOf(guide, session)
	if typeof(flakes) == "number" and flakes == flakes then
		clock.flakes = math.clamp(math.floor(flakes), 0, SnowGuideRules.MaxFlakes)
	end
	if typeof(best) == "number" and best == best then
		clock.best = math.clamp(math.floor(best), 0, SnowGuideRules.MaxFlakes)
	end
	if typeof(nextVisitIn) == "number" and nextVisitIn == nextVisitIn then
		clock.nextVisitIn = math.max(0, math.floor(nextVisitIn))
	end
	store(guide, session, clock)
	PlayerDataService.MarkDirty(player)
	publish(player)
	return true
end

-- Mission 4.2 forcée ouverte (true), fermée (false) ou rendue au chapitre 4 (nil).
function GuideService.SetMissionForDebug(player: Player, open: boolean?): boolean
	local session = sessions[player]
	if not IS_STUDIO or session == nil then
		return false
	end
	session.missionForced = open
	return true
end

-- ===== Cycle de vie =====

function GuideService.Init()
	payGuide = EconomyService.IssueGuidePayer()
end

function GuideService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	-- Rattrapage : profils chargés avant cette connexion (ordre des Start non garanti).
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil -- visite en cours abandonnée : `guide.nextVisitIn` = 1, elle recommencera
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			tick()
		end
	end)
end

return GuideService
