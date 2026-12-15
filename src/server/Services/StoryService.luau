--!strict
-- StoryService : progression de l'histoire (missions des chapitres 1 à 7) et trouvailles d'Émile, côté serveur, sans interface. Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.4 §11.3 à §11.6, DEC-031, DEC-032, docs/TechnicalArchitecture.md §8 terdecies) :
-- - Seul service qui modifie profile.Data.story et profile.Data.stats.openSeconds.
-- - Missions évaluées par le serveur seulement (StoryRules) : objectifs réussis (ObjectiveService), vestiges dégagés
--   (HeritageService), temps (repli de la 1.3 : Economy.Story.Ch1GlowFallbackSeconds après Star1 sans UpgradeLift),
--   accusé « FirstGlow » (CinematicService.SeenReceived) pris en compte SEULEMENT si la 1.3 est ouverte
--   (StoryRules.AckTarget : un accusé forgé ou en avance est sans effet). Aucune Remote ne réclame une mission ni une
--   trouvaille.
-- - Mission réussie EN JEU : marquée réussie (done) AVANT le tirage et le crédit, dans le même pas synchrone ; une
--   trouvaille par mission, tirée ici (Random serveur, StoryRules.DrawFind : anti-malchance, plafond des 25 premières
--   minutes, plafond D11 de 35 %, arrondi à 0,50 €) ; argent versé par la fonction réservée
--   EconomyService.IssueStoryFindPayer (raison "StoryFind" : comptée dans la garde de gains par minute) ; crédit
--   refusé (plafond du solde) -> souvenir. Mission, trouvaille et argent partent dans la même sauvegarde (MarkDirty).
-- - Chargement : missions déjà remplies cochées EN SILENCE (StoryRules.CatchUp : aucune trouvaille, DEC-030), au
--   ProfileLoaded puis une seconde fois après les reconstructions de la vallée (objectifs validés au chargement).
--   Jamais une mission passagère, à attente ou à compte de skieurs (U0-C, U0B-01 : StoryRules.IsInGameOnly).
-- - Revenu clients récent : fenêtre glissante de Economy.StoryFinds.RevenueWindowSeconds secondes de station ouverte
--   (recettes "Customer" de EconomyService.BalanceChanged), EN MÉMOIRE (non sauvegardée : après une reconnexion, la
--   fenêtre repart vide ; une mission réussie aussitôt donne un souvenir). stats.openSeconds : +1 par seconde de station
--   ouverte (sauvegardé avec l'autosauvegarde).
-- - Chapitre en cours (DEC-052, DEC-053) : StoryRules.ChapterOf(onboarding.pads) : le chapitre 2 s'ouvre à l'achat du
--   carnet d'Émile (bouton « Notebook »), lu à chaque évaluation (au plus 1 s plus tard) ; StoryEvent "ChapterOpened"
--   une fois, en jeu seulement (pas au chargement d'un profil où il est déjà ouvert).
-- - Chapitres 3 à 7 (docs/design/STORY_CH2_7_INTEGRATION.md) : conditions sur les grandeurs du PROFIL
--   (Utilities/StoryFacts.Of : télésiège d'Émile, Guide, sommet, cabane, hôtel, décors, pistes, nuit, Fête, skieurs,
--   neige, garage), relues à chaque évaluation (au plus 1 s plus tard) ; attentes (`waitSeconds`) : U0-B, secondes
--   attendues SAUVEGARDÉES (story.waits, StoryRules.TickWaits à chaque pas d'une seconde, autosauvegarde) : une
--   reconnexion reprend l'attente où elle en était ; la réussite exige toujours l'ouverture vue dans la session. U0-A
--   (2026-12-09) : skieurs depuis l'ouverture (`gainSkiers`) comptés depuis un point de départ SAUVEGARDÉ
--   (story.gains, StoryRules.SyncGains, MarkDirty) : le compte ne repart plus de zéro à la reconnexion ; la mission
--   se réussit toujours EN JEU (instant d'ouverture vu dans la session, donc avec sa trouvaille). Mission 4.2 : sonde
--   GuideService.SetMissionProbe (rattrapage de la visite du Guide tant qu'elle est ouverte).
-- - Lecture : attributs Player StoryChapter, StoryMissions, StoryFinds, StorySouvenirs (posés au ProfileLoaded, avant
--   DataState = "Loaded", puis à chaque changement) ; Remote StoryEvent (affichage seulement).
--
-- API publique (serveur) :
--   StoryService.MissionCompleted : Signal<(Player, string missionId, FindRecord?)>
--   StoryService.GetStates(player): { [string]: MissionState }?
--   StoryService.GetSnapshot(player): { [string]: any }?            -- MET_Debug
--   StoryService.CompleteForDebug(player, missionId): (boolean, string?) -- Studio : réussit la mission (trouvaille tirée)
--   StoryService.ResetProfileForDebug(player): boolean               -- Studio : histoire et secondes ouvertes à zéro
--   StoryService.SetPartyHooks(has, grant)                           -- BoostService (Start) : Fête du joueur
--
-- Test PS5 du 14/12 (créateur) :
-- - Trouvaille d'argent (économie multiplicative allumée) : au moins Economy.StoryFinds.DisplayedIncomeSeconds des €/s
--   affichés sans la Fête (EconomyService.IncomePerSecondRef) ; l'ancien montant reste le plancher, plafond D11 gardé.
-- - Mission à Fête (fait « Party », 6.2c et 7.3) ouverte, ou retrouvée ouverte après une reconnexion, sans aucune Fête
--   (ni en réserve ni en cours) : une Fête offerte, une seule par mission (story.parties, sauvegardé).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Utilities.Format)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local ObjectiveGate = require(Shared.Utilities.ObjectiveGate)
local MultPrices = require(Shared.Utilities.MultPrices)
local Signal = require(Shared.Utilities.Signal)
local Story = require(Shared.Config.Story)
local StoryFacts = require(Shared.Utilities.StoryFacts)
local StoryRules = require(Shared.Utilities.StoryRules)
local RenownRules = require(Shared.Utilities.RenownRules)
local StoryTypes = require(Shared.Types.Story)

local CinematicService = require(script.Parent.CinematicService)
local DayCycleService = require(script.Parent.DayCycleService)
local EconomyService = require(script.Parent.EconomyService)
local GuideService = require(script.Parent.GuideService)
local HeritageService = require(script.Parent.HeritageService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type MissionState = StoryTypes.MissionState
type FindRecord = StoryTypes.FindRecord
type StoryEvent = StoryTypes.StoryEvent
type OpenSnapshot = StoryTypes.OpenSnapshot

-- Fenêtre de revenu : un seau par seconde de station ouverte (anneau).
type Session = {
	buckets: { number },
	cursor: number,
	filled: number, -- secondes de station ouverte dans la fenêtre (<= taille)
	sum: number,
	pending: number, -- recettes "Customer" de la seconde en cours
	ready: boolean, -- false jusqu'à la fin des reconstructions : réussites cochées en silence
	states: { [string]: MissionState }, -- derniers états publiés
	chapter: number, -- dernier chapitre publié (0 avant la 1re publication)
	opened: { [string]: OpenSnapshot }, -- missions vues « en cours » dans cette session (attentes, skieurs)
}

local ATTR = ClientContract.PlayerAttributes
local FINDS = Economy.StoryFinds
local WINDOW = FINDS.RevenueWindowSeconds
local STEP_SECONDS = 1
local IS_STUDIO = RunService:IsStudio()

local StoryService = {}

StoryService.MissionCompleted = Signal.new() :: Signal.Signal<Player, string, FindRecord?>

local sessions: { [Player]: Session } = {}
local random = Random.new()
local payStoryFind: ((Player, number) -> boolean)? = nil
-- Test PS5 du 14/12 : Fête du joueur (BoostService.HasParty, BoostService.Grant), branchée par BoostService.Start.
local partyHas: ((Player) -> boolean)? = nil
local partyGrant: ((Player) -> boolean)? = nil

local function newSession(): Session
	return {
		buckets = table.create(WINDOW, 0),
		cursor = 1,
		filled = 0,
		sum = 0,
		pending = 0,
		ready = false,
		states = {},
		chapter = 0,
		opened = {},
	}
end

-- Entrée des règles : tables du profil (lues seulement) et grandeurs relues maintenant (StoryFacts, serveur seul).
local function inputOf(profile: PlayerDataService.Profile, session: Session?): StoryRules.EvalInput
	local data = profile.Data
	local now = os.time()
	return {
		story = data.story,
		objectives = data.objectivesCompleted,
		heritage = data.heritage,
		now = now,
		pads = data.onboarding.pads,
		-- U0-B (P1) : nuit lue sur l'horloge du cycle (décalage admin / DayCycleSkip compris), comme le ciel.
		facts = StoryFacts.Of(data, now, now + DayCycleService.GetOffset()),
		opened = if session then session.opened else {},
		deferred = ObjectiveGate.Deferred(data),
	}
end

local function chapterOf(input: StoryRules.EvalInput): number
	return StoryRules.ChapterOf(input.pads, input.story, input.facts)
end

local function publish(player: Player, profile: PlayerDataService.Profile, states: { [string]: MissionState })
	local story = profile.Data.story
	player:SetAttribute(ATTR.StoryChapter, chapterOf(inputOf(profile)))
	player:SetAttribute(ATTR.StoryMissions, StoryRules.MissionsAttribute(states))
	player:SetAttribute(ATTR.StoryFinds, StoryRules.FindsAttribute(story))
	player:SetAttribute(ATTR.StorySouvenirs, story.souvenirs)
end

local function sendEvent(player: Player, event: StoryEvent)
	Net.FireClient(Network.Names.StoryEvent, player, event)
end

-- Réussite EN JEU (mission ouverte et condition remplie, ou accusé, ou debug) : marquée, trouvaille tirée et versée.
local function complete(player: Player, profile: PlayerDataService.Profile, session: Session, id: string)
	local data = profile.Data
	local story = data.story
	if story.done[id] ~= nil then
		return
	end
	local now = os.time()
	-- Marquée AVANT le crédit : un écouteur réentrant voit la mission réussie (une seule trouvaille).
	story.done[id] = now
	local draw = StoryRules.DrawFind({
		roll = random:NextNumber(),
		pity = story.pity,
		revenueCents = StoryRules.RecentRevenue(session.sum, session.filled),
		openSeconds = data.stats.openSeconds,
		customerEarned = RenownRules.EarnedCents(data, "customerEarned"),
		bonusEarned = RenownRules.EarnedCents(data, "bonusEarned"),
		-- Test PS5 du 14/12 : 30 s des €/s affichés sans la Fête au moins (économie multiplicative allumée seulement).
		incomePerSecond = if MultPrices.Enabled() then EconomyService.IncomePerSecondRef(player) else nil,
	})
	local paid = false
	if draw.money then
		local pay = payStoryFind
		paid = pay ~= nil and pay(player, draw.cents)
		if not paid then
			warn(
				`[Story] Trouvaille de {Format.Money(draw.cents)} refusée pour {player.UserId} : souvenir à la place`
			)
		end
	end
	local record: FindRecord
	if paid then
		record = { cents = draw.cents, souvenir = 0, at = now }
		story.pity = 0
	else
		story.souvenirs = math.min(story.souvenirs + 1, Limits.SchemaMaxSouvenirs)
		record = { cents = 0, souvenir = story.souvenirs, at = now }
		story.pity = math.min(story.pity + 1, Limits.SchemaMaxPity)
	end
	story.finds[id] = record
	PlayerDataService.MarkDirty(player)
	local spec = Story.Missions[id]
	print(
		`[Story] Mission {id} réussie par {player.UserId} : `
			.. (if paid then `trouvaille {Format.Money(record.cents)}` else `souvenir n° {record.souvenir}`)
			.. (if draw.capped then ` ({draw.capped})` else "")
	)
	sendEvent(player, {
		kind = "MissionCompleted",
		mission = id,
		chapter = if spec then spec.chapter else Story.CurrentChapter,
		find = if paid
			then { kind = "Money", cents = record.cents }
			else { kind = "Souvenir", souvenir = record.souvenir },
	})
	StoryService.MissionCompleted:Fire(player, id, record)
end

local onValleyOccupied: (Player, number) -> ()

-- Évalue les missions : réussites (en jeu, ou en silence avant `ready`), nouvelles missions ouvertes, attributs.
local function evaluate(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	if profile == nil or session == nil then
		return
	end
	local input = inputOf(profile, session)
	if not session.ready then
		if #StoryRules.CatchUp(input) > 0 then
			PlayerDataService.MarkDirty(player)
		end
	else
		for _ = 1, #Story.Order do
			local id = StoryRules.NextCompletion(input)
			if id == nil then
				break
			end
			complete(player, profile, session, id)
			input.now = os.time()
		end
	end
	local states = StoryRules.States(input)
	local changed = false
	for _, id in Story.Order do
		local previous = session.states[id]
		if previous ~= states[id] then
			changed = true
			if session.ready and previous ~= nil and states[id] == "Open" then
				local spec = Story.Missions[id]
				sendEvent(player, { kind = "MissionOpened", mission = id, chapter = spec.chapter })
			end
		end
	end
	session.states = states
	-- Instant d'ouverture vu dans la session (attentes et skieurs) ; oublié dès que la mission n'est plus en cours.
	local skiers = if input.facts then input.facts.Skiers or 0 else 0
	-- U0-A : point de départ SAUVEGARDÉ des comptes « accueille N skieurs » (survit aux reconnexions). U0-B (U0A-06) :
	-- valeur brute du profil (une valeur invalide ne rabaisse plus le départ à 0).
	if StoryRules.SyncGains(profile.Data.story, states, profile.Data.stats.skiersWelcomed) then
		PlayerDataService.MarkDirty(player)
	end
	-- U0-C (U0B-02) : attente d'une mission réussie dans ce passage retirée tout de suite (pas au battement suivant).
	StoryRules.PruneWaits(profile.Data.story)
	-- Test PS5 du 14/12 : mission à Fête ouverte (ou retrouvée ouverte à la reconnexion) sans aucune Fête : une offerte,
	-- une seule par mission. Notée AVANT le don (un don réentrant ne repasse pas), retirée si le don est refusé.
	local has, grant = partyHas, partyGrant
	if session.ready and has and grant then
		local due = StoryRules.PartyGrantDue(profile.Data.story, states, has(player))
		if due ~= nil then
			StoryRules.MarkPartyGiven(profile.Data.story, due, input.now)
			local ok, result = pcall(grant, player)
			if not (ok and result == true) then
				local parties = profile.Data.story.parties
				if parties then
					parties[due] = nil
				end
				local why = if ok then "refusée" else tostring(result)
				warn(`[Story] Fête de la mission {due} non donnée à {player.UserId} : {why}`)
			end
			PlayerDataService.MarkDirty(player)
		end
	end
	for _, id in Story.Order do
		if states[id] == "Open" then
			if session.opened[id] == nil then
				session.opened[id] = { at = input.now, skiers = skiers }
			end
		else
			session.opened[id] = nil
		end
	end
	-- Chapitre ouvert (bannière une fois, en jeu seulement) : 2 à la fin du carnet (DEC-052 / DEC-053), puis en chaîne.
	local chapter = chapterOf(input)
	if chapter ~= session.chapter then
		if session.ready and session.chapter > 0 and chapter > session.chapter then
			sendEvent(player, { kind = "ChapterOpened", mission = "", chapter = chapter })
		end
		session.chapter = chapter
		changed = true
	end
	if changed then
		publish(player, profile, states)
	end
end

-- ===== Écouteurs =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile or sessions[player] ~= nil then
		return
	end
	local session = newSession()
	sessions[player] = session
	evaluate(player)
	publish(player, profile, session.states)
	-- Vallée déjà occupée (ordre des écouteurs de ProfileLoaded non garanti) : passage en jeu normal différé.
	local index = ValleyService.GetValleyIndex(player)
	if index and ValleyService.IsOccupiedBy(player) then
		onValleyOccupied(player, index)
	end
end

-- Après les reconstructions (écouteurs synchrones du même signal) : second rattrapage silencieux, puis jeu normal.
function onValleyOccupied(player: Player, _index: number)
	task.defer(function()
		local session = sessions[player]
		if session == nil or session.ready then
			return
		end
		evaluate(player)
		session.ready = true
		evaluate(player)
	end)
end

local function onSeen(player: Player, seenId: string)
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	if profile == nil or session == nil or not session.ready then
		return
	end
	local target = StoryRules.AckTarget(inputOf(profile, session), seenId)
	if target == nil then
		return -- accusé sans mission ouverte qui l'attend : sans effet
	end
	complete(player, profile, session, target)
	evaluate(player)
end

local function onBalanceChanged(player: Player, _cents: number, delta: number, reason: string)
	local session = sessions[player]
	if session and reason == "Customer" and delta > 0 then
		session.pending += delta
	end
end

local function tickPlayer(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	if profile == nil or session == nil then
		return
	end
	if StationService.IsOpen(player) then
		local stats = profile.Data.stats
		stats.openSeconds += 1
		local slot = session.cursor
		session.sum += session.pending - session.buckets[slot]
		session.buckets[slot] = session.pending
		session.cursor = slot % WINDOW + 1
		session.filled = math.min(session.filled + 1, WINDOW)
	end
	session.pending = 0
	if session.ready then
		-- U0-B : secondes attendues des missions `waitSeconds` ouvertes, sauvegardées (reprises après une reconnexion).
		StoryRules.TickWaits(profile.Data.story, session.states, STEP_SECONDS)
		evaluate(player) -- repli de la 1.3 (temps)
	end
end

-- ===== API publique =====

-- Test PS5 du 14/12 : branchement de BoostService (Start) : `has` = Fête en réserve ou en cours ; `grant` = une Fête
-- ajoutée (vrai si donnée).
function StoryService.SetPartyHooks(has: (Player) -> boolean, grant: (Player) -> boolean)
	partyHas, partyGrant = has, grant
end

function StoryService.GetStates(player: Player): { [string]: MissionState }?
	local session = sessions[player]
	return if session then table.clone(session.states) else nil
end

function StoryService.GetSnapshot(player: Player): { [string]: any }?
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	if profile == nil or session == nil then
		return nil
	end
	local data = profile.Data
	local stats = data.stats
	local revenue = StoryRules.RecentRevenue(session.sum, session.filled)
	local customerEarned = RenownRules.EarnedCents(data, "customerEarned")
	local bonusEarned = RenownRules.EarnedCents(data, "bonusEarned")
	local input = inputOf(profile, session)
	local facts = input.facts or {}
	local skiers = facts.Skiers or 0
	local opened: { string } = {}
	for _, id in Story.Order do
		local since = session.opened[id]
		if since then
			local gained = skiers - (StoryRules.GainBaseline(data.story, id) or since.skiers)
			table.insert(opened, `{id} depuis {input.now - since.at} s, +{gained} skieurs`)
		end
	end
	return {
		chapter = chapterOf(input),
		facts = StoryFacts.Text(facts),
		opened = opened,
		ready = session.ready,
		missions = StoryRules.MissionsAttribute(session.states),
		finds = StoryRules.FindsAttribute(data.story),
		pity = data.story.pity,
		souvenirs = data.story.souvenirs,
		openSeconds = stats.openSeconds,
		windowSeconds = session.filled,
		windowCents = session.sum,
		recentRevenue = revenue,
		recentRevenueText = Format.Money(revenue),
		customerEarned = customerEarned,
		bonusEarned = bonusEarned,
		bonusCap = StoryRules.BonusCap(customerEarned, bonusEarned),
	}
end

-- MET_Debug (Studio) : réussit une mission non réussie (même verrouillée), comme en jeu (trouvaille tirée et versée).
function StoryService.CompleteForDebug(player: Player, missionId: unknown): (boolean, string?)
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	if not IS_STUDIO then
		return false, "studioOnly"
	end
	if profile == nil or session == nil then
		return false, "notLoaded"
	end
	local spec = StoryRules.GetMission(missionId)
	if spec == nil then
		return false, "unknownMission"
	end
	if profile.Data.story.done[spec.id] ~= nil then
		return false, "alreadyDone"
	end
	complete(player, profile, session, spec.id)
	evaluate(player)
	return true, nil
end

-- 2026-12-08 (menu admin du créateur, AdminService seulement) : réussit la première mission ouverte (trouvaille versée).
function StoryService.CompleteOpenForAdmin(player: Player): string?
	local profile = PlayerDataService.GetProfile(player)
	local session = sessions[player]
	if profile == nil or session == nil then
		return nil
	end
	for _, id in Story.Order do
		if session.states[id] == "Open" and profile.Data.story.done[id] == nil then
			complete(player, profile, session, id)
			evaluate(player)
			return id
		end
	end
	return nil
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire) : histoire vide, secondes ouvertes et fenêtre à zéro.
function StoryService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not IS_STUDIO or not PlayerDataService.CanResetProfile() then
		return false
	end
	local story = profile.Data.story
	table.clear(story.done)
	table.clear(story.finds)
	table.clear(story.gains)
	table.clear(story.waits)
	story.pity = 0
	story.souvenirs = 0
	profile.Data.stats.openSeconds = 0
	local session = sessions[player]
	if session then
		local ready = session.ready
		local fresh = newSession()
		fresh.ready = ready
		sessions[player] = fresh
	end
	PlayerDataService.MarkDirty(player)
	evaluate(player)
	local current = sessions[player]
	publish(player, profile, if current then current.states else {})
	return true
end

-- ===== Cycle de vie =====

function StoryService.Init()
	payStoryFind = EconomyService.IssueStoryFindPayer()
	-- Mission 4.2 « Deux flocons » ouverte : le Guide avance sa prochaine visite (SnowGuideRules, rattrapage a).
	GuideService.SetMissionProbe(function(player: Player): boolean
		local session = sessions[player]
		return session ~= nil and session.states.Ch04M2 == "Open"
	end)
end

function StoryService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	ValleyService.ValleyOccupied:Connect(onValleyOccupied)
	ObjectiveService.ObjectiveCompleted:Connect(function(player: Player)
		evaluate(player)
	end)
	HeritageService.StatesChanged:Connect(evaluate)
	CinematicService.SeenReceived:Connect(onSeen)
	EconomyService.BalanceChanged:Connect(onBalanceChanged)
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	-- Pas fixe d'une seconde réelle, sans accumuler de retard (comme VisitorService).
	task.spawn(function()
		local nextTick = os.clock() + STEP_SECONDS
		while true do
			task.wait(math.max(0, nextTick - os.clock()))
			nextTick += STEP_SECONDS
			if os.clock() - nextTick > 5 * STEP_SECONDS then
				nextTick = os.clock() + STEP_SECONDS
			end
			for player in sessions do
				tickPlayer(player)
			end
		end
	end)
end

return StoryService
