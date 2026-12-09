--!strict
-- TelemetryService : envoi SERVEUR vers AnalyticsService (DEC-107 G) : entonnoir d'arrivée une fois par joueur (drapeau sauvegardé), fin de la cinématique, départs précoces, sources et dépenses d'argent regroupées par minute, entonnoir boutique répétable ; journal MET_Debug « Analytics ». Propriétaire : lead-luau-developer.
--
-- Garanties (DEC-107 G ; docs Roblox « Event types », « Funnel events », « Economy events », lues le 2026-12-09) :
-- - SERVEUR seulement. Aucune donnée personnelle : ni nom, ni pays, ni texte libre ; seuls l'objet Player (exigé par
--   l'API), des noms d'étapes fixes, des SKU de listes fermées et des montants. Le journal de debug garde l'UserId en
--   mémoire (Studio) et n'est jamais envoyé.
-- - Entonnoir d'arrivée (LogOnboardingFunnelStepEvent) : étapes de Config/Analytics.OnboardingSteps, chacune UNE fois
--   par joueur (drapeau onboarding.funnel, Utilities/FunnelRules), envoyées dans l'ordre. Profil d'avant l'entonnoir :
--   jamais suivi. Étapes : 1 arrivée (premier chargement d'un profil neuf), 2 fin de la cinématique (accusé
--   CinematicSeen "Arrival", finie, passée ou désactivée : événements personnalisés distincts), 3 et 4 : 1er et 5e
--   achat (toute dépense en €, hors Debug), 5 Léa embauchée (CrewService, poste Tickets), 6 1re remontée (le joueur
--   embarque sur un télésiège, ChairRideService).
-- - Départs : LogCustomEvent « LeftUnder60s » (0 à 60 s) ou « Left61To180s » (61 à 180 s), valeur = secondes,
--   CustomField01 = "FirstSession" | "Returning" | "NotLoaded". Rien pendant l'arrêt du serveur (BindToClose).
-- - Argent (LogEconomyEvent, monnaie unique « Euros ») : cumuls par joueur, flux, type de transaction et SKU, envoyés
--   toutes les Analytics.FlushSeconds s et au départ, au plus MaxEconomyEventsPerFlush par joueur (le reste en
--   « Other »). Recettes « Customer » par type de bâtiment (AnalyticsRules.ReportParts / Split) ; autres raisons par
--   EconomyService.BalanceChanged. CustomField01 = palier de renommée (« Tier n »).
-- - Boutique Robux (LogFunnelStepEvent, entonnoir répétable) : Remote ShopFunnel ("Open" | "View", produit de la liste
--   fermée) ; identifiant de visite tiré par le SERVEUR (GUID) ; « achat lancé » et « achat crédité » par
--   ShopPurchaseStarted / ShopPurchaseCredited (service de la boutique Robux, à venir : ProcessReceipt).
-- - Débit : seau à jetons du serveur (AnalyticsRules.Take), les entonnoirs et départs passent avant l'argent. Un envoi
--   refusé par le budget est retenté au tour suivant (entonnoir, argent), sinon compté (« budget »).
-- - Studio : RIEN n'est envoyé (Roblox ne reçoit pas les événements de Studio) ; tout est écrit dans le journal, et
--   chaque étape, départ ou pas de boutique est aussi imprimé dans la sortie (« [Analytics] »).
-- - Aucune dépendance vers les services qui l'appellent (pas de cycle) : PlayerDataService et EconomyService seulement.
--
-- API publique (serveur) :
--   TelemetryService.Milestone(player, "LeaHired" | "FirstLift")
--   TelemetryService.CinematicEnded(player, seenId, ending?)          -- CinematicService (accusé valide)
--   TelemetryService.CustomerIncome(player, parts, credited)          -- VisitorService (pas de simulation)
--   TelemetryService.CustomerIncomeSku(player, sku, credited)         -- encaissement à la main, VIP du sommet
--   TelemetryService.ShopPurchaseStarted(player, product)             -- boutique Robux (à venir)
--   TelemetryService.ShopPurchaseCredited(player, product)            -- boutique Robux, après l'attribution sauvegardée
--   TelemetryService.Register(commands, resolvePlayer, noPlayer) / Help -- MET_Debug

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Analytics = require(Shared.Config.Analytics)
local AnalyticsRules = require(Shared.Utilities.AnalyticsRules)
local FunnelRules = require(Shared.Utilities.FunnelRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownTier = require(Shared.Utilities.RenownTier)

local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }
type FunnelState = FunnelRules.FunnelState
type Priority = AnalyticsRules.Priority

type Visit = { id: string, openedAt: number, lastAt: number, viewed: { [string]: boolean } }
type Session = {
	joinedAt: number,
	status: "FirstSession" | "Returning" | "NotLoaded",
	totals: { [string]: number },
	visit: Visit?,
	pending: { [string]: string }, -- produit -> identifiant de la visite où l'achat a été lancé
}
type JournalLine = { [string]: any }

local IS_STUDIO = RunService:IsStudio()
local CF1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name

local TelemetryService = {}

local sessions: { [Player]: Session } = {}
local bucket = AnalyticsRules.NewBucket(os.clock(), 0)
local journal: { JournalLine } = {}
local counters = { sent = 0, studio = 0, budget = 0, errors = 0, disabled = 0, outOfVisit = 0 }
local shuttingDown = false

-- Envoi réel permis ? (drapeau, hors Studio, store du jeu résolu : place de production ou de test)
local function liveSending(): boolean
	if not Analytics.Enabled then
		return false
	end
	if IS_STUDIO then
		return Analytics.SendInStudio
	end
	local kind = PlayerDataService.GetStoreKind()
	return kind == "Production" or kind == "Dev"
end

local function remember(line: JournalLine)
	line.at = os.time()
	table.insert(journal, line)
	if #journal > Analytics.JournalSize then
		table.remove(journal, 1)
	end
end

-- Un envoi : budget, puis appel protégé (ou journal seul en Studio). Renvoie true si l'événement compte comme parti
-- (envoyé, ou noté en Studio) ; false si le budget l'a refusé (à retenter) ou si l'appel a échoué.
local function emit(player: Player, priority: Priority, line: JournalLine, call: () -> ()): boolean
	line.userId = player.UserId
	if not Analytics.Enabled then
		counters.disabled += 1
		line.status = "disabled"
		remember(line)
		return true
	end
	if not AnalyticsRules.Take(bucket, os.clock(), #Players:GetPlayers(), priority) then
		counters.budget += 1
		line.status = "budget"
		remember(line)
		return false
	end
	if not liveSending() then
		counters.studio += 1
		line.status = "studio"
		remember(line)
		if line.kind ~= "Economy" then
			print(
				`[Analytics] (Studio, non envoyé) {line.kind} {line.name or ""} {line.step or ""} {line.value or ""} `
					.. `(joueur {player.UserId})`
			)
		end
		return true
	end
	local ok, err = pcall(call)
	if not ok then
		counters.errors += 1
		line.status = "error"
		line.error = tostring(err)
		remember(line)
		return false
	end
	counters.sent += 1
	line.status = "sent"
	remember(line)
	return true
end

-- ===== Entonnoir d'arrivée =====

local function funnelOf(player: Player): (any, FunnelState?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil, nil
	end
	return profile, FunnelRules.Decode((profile.Data :: any).onboarding.funnel)
end

local function store(profile: any, state: FunnelState)
	profile.Data.onboarding.funnel = FunnelRules.Encode(state)
end

-- Envoie les étapes atteintes, dans l'ordre ; s'arrête au premier refus du budget (retenté au tour suivant).
local function flushFunnel(player: Player)
	local profile, state = funnelOf(player)
	if profile == nil or state == nil then
		return
	end
	local current: FunnelState = state
	for _, step in FunnelRules.Pending(current) do
		local name = Analytics.OnboardingSteps[step]
		local ok = emit(player, "Funnel", { kind = "Onboarding", step = step, name = name }, function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
		end)
		if not ok then
			break
		end
		current = FunnelRules.MarkSent(current, step)
	end
	store(profile, current)
end

local function update(player: Player, change: (FunnelState) -> FunnelState)
	local profile, state = funnelOf(player)
	if profile == nil or state == nil then
		return
	end
	local after = change(state)
	if after ~= state then
		store(profile, after)
		flushFunnel(player)
	end
end

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile then
		return
	end
	local data = profile.Data :: any
	local state = FunnelRules.Decode(data.onboarding.funnel)
	local session = sessions[player]
	if not state.started then
		local pads = 0
		for _ in data.onboarding.pads do
			pads += 1
		end
		local fresh = FunnelRules.IsFreshProfile({
			arrivalSeen = data.cinematicsSeen[Analytics.ArrivalCinematicId] ~= nil,
			padsBought = pads,
			awakening = data.onboarding.phase == "Awakening",
		})
		state = FunnelRules.Start(state, fresh)
		store(profile, state)
		if session then
			session.status = if fresh then "FirstSession" else "Returning"
		end
	elseif session then
		session.status = "Returning"
	end
	flushFunnel(player)
end

function TelemetryService.Milestone(player: Player, milestone: "LeaHired" | "FirstLift")
	local step = FunnelRules.Steps[milestone]
	if step == nil then
		return
	end
	update(player, function(state)
		return (FunnelRules.Achieve(state, step))
	end)
end

function TelemetryService.CinematicEnded(player: Player, seenId: string, ending: FunnelRules.CinematicEnding?)
	if seenId ~= Analytics.ArrivalCinematicId then
		return
	end
	local profile, state = funnelOf(player)
	if profile == nil or state == nil then
		return
	end
	local after, fresh = FunnelRules.Achieve(state, FunnelRules.Steps.Cinematic)
	if not fresh then
		return
	end
	store(profile, after)
	if ending ~= nil then
		local session = sessions[player]
		local seconds = if session then math.floor(os.clock() - session.joinedAt) else 0
		local name = Analytics.CinematicEvents[ending]
		emit(player, "Funnel", { kind = "Custom", name = name, value = seconds }, function()
			AnalyticsService:LogCustomEvent(player, name, seconds, { [CF1] = ending })
		end)
	end
	flushFunnel(player)
end

-- ===== Argent =====

local function addTotal(player: Player, flow: "Source" | "Sink", transaction: string, sku: string, amount: number)
	local session = sessions[player]
	if session == nil then
		return
	end
	AnalyticsRules.Add(session.totals, AnalyticsRules.Key(flow, transaction, sku), amount)
end

function TelemetryService.CustomerIncome(player: Player, parts: { [string]: number }, credited: number)
	local session = sessions[player]
	if session == nil then
		return
	end
	for sku, amount in AnalyticsRules.Split(parts, credited) do
		AnalyticsRules.Add(session.totals, AnalyticsRules.Key("Source", "Gameplay", sku), amount)
	end
end

function TelemetryService.CustomerIncomeSku(player: Player, sku: AnalyticsRules.IncomeSku, credited: number)
	addTotal(player, "Source", "Gameplay", sku, credited)
end

local function onBalanceChanged(player: Player, _newCents: number, delta: number, reason: string)
	if delta < 0 and reason ~= "Debug" then
		update(player, FunnelRules.AddPurchase)
	end
	local flow, transaction, sku = AnalyticsRules.Classify(reason, delta)
	if flow and transaction and sku then
		addTotal(player, flow, transaction, sku, math.abs(delta))
	end
end

local function flushEconomy(player: Player, session: Session, final: boolean)
	if next(session.totals) == nil then
		return
	end
	local entries = AnalyticsRules.Collapse(session.totals, Analytics.MaxEconomyEventsPerFlush)
	table.clear(session.totals)
	local balance = EconomyService.GetBalance(player) or 0
	local profile = PlayerDataService.GetProfile(player)
	local tier = if profile then RenownTier.TierOf(profile.Data) else 0
	local fields = { [CF1] = `Tier {tier}` }
	for _, entry in entries do
		local euros = AnalyticsRules.Euros(entry.cents)
		local line = { kind = "Economy", name = entry.sku, flow = entry.flow, value = euros, type = entry.transaction }
		local flowType = if entry.flow == "Source"
			then Enum.AnalyticsEconomyFlowType.Source
			else Enum.AnalyticsEconomyFlowType.Sink
		local ok = emit(player, "Economy", line, function()
			AnalyticsService:LogEconomyEvent(
				player,
				flowType,
				Analytics.Currency,
				euros,
				AnalyticsRules.Euros(balance),
				entry.transaction,
				entry.sku,
				fields
			)
		end)
		if not ok and not final then
			-- Budget ou échec : gardé pour le tour suivant (jamais perdu tant que le joueur est là).
			AnalyticsRules.Add(session.totals, entry.key, entry.cents)
		end
	end
end

-- ===== Boutique Robux (entonnoir répétable) =====

local function shopStep(player: Player, visitId: string, step: number, product: string?)
	local name = Analytics.ShopSteps[step]
	local fields = if product then { [CF1] = product } else nil
	emit(player, "Funnel", { kind = "Shop", step = step, name = name, sku = product, visit = visitId }, function()
		AnalyticsService:LogFunnelStepEvent(player, Analytics.ShopFunnelName, visitId, step, name, fields)
	end)
end

local function activeVisit(session: Session, now: number): Visit?
	local visit = session.visit
	if visit and now - visit.lastAt > Analytics.ShopVisitSeconds then
		session.visit = nil
		return nil
	end
	return visit
end

local function onShopIntent(player: Player, step: unknown, product: unknown)
	local session = sessions[player]
	if session == nil then
		return
	end
	local now = os.clock()
	local visit = activeVisit(session, now)
	if step == "Open" then
		if visit and now - visit.openedAt < Analytics.ShopReopenSeconds then
			return
		end
		local fresh: Visit = { id = HttpService:GenerateGUID(false), openedAt = now, lastAt = now, viewed = {} }
		session.visit = fresh
		shopStep(player, fresh.id, 1, nil)
	elseif step == "View" and typeof(product) == "string" then
		if visit == nil then
			counters.outOfVisit += 1
			return
		end
		visit.lastAt = now
		if visit.viewed[product] then
			return
		end
		visit.viewed[product] = true
		shopStep(player, visit.id, 2, product)
	end
end

function TelemetryService.ShopPurchaseStarted(player: Player, product: string)
	local session = sessions[player]
	if session == nil or FunnelRules.ShopProductSet[product] ~= true then
		return
	end
	local visit = activeVisit(session, os.clock())
	if visit == nil then
		counters.outOfVisit += 1
		return
	end
	visit.lastAt = os.clock()
	session.pending[product] = visit.id
	shopStep(player, visit.id, 3, product)
end

function TelemetryService.ShopPurchaseCredited(player: Player, product: string)
	local session = sessions[player]
	if session == nil or FunnelRules.ShopProductSet[product] ~= true then
		return
	end
	local visitId = session.pending[product]
	if visitId == nil then
		counters.outOfVisit += 1
		return
	end
	session.pending[product] = nil
	shopStep(player, visitId, 4, product)
end

-- ===== Arrivées, départs, arrêt =====

local function onPlayerAdded(player: Player)
	if sessions[player] ~= nil then
		return
	end
	sessions[player] = { joinedAt = os.clock(), status = "NotLoaded", totals = {}, visit = nil, pending = {} }
end

local function onPlayerRemoving(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	flushEconomy(player, session, true)
	if not shuttingDown then
		local seconds = math.floor(os.clock() - session.joinedAt)
		local name = FunnelRules.DepartureEvent(seconds)
		if name then
			local status = session.status
			emit(player, "Funnel", { kind = "Custom", name = name, value = seconds, field = status }, function()
				AnalyticsService:LogCustomEvent(player, name, seconds, { [CF1] = status })
			end)
		end
	end
	sessions[player] = nil
end

-- ===== MET_Debug =====

local function decodeFor(player: Player): Reply?
	local _, state = funnelOf(player)
	if state == nil then
		return nil
	end
	local reached: { string } = {}
	for step, done in state.achieved do
		if done then
			table.insert(reached, `{step} {Analytics.OnboardingSteps[step]}`)
		end
	end
	return { reached = reached, sent = state.sent, purchases = state.purchases, legacy = state.legacy }
end

function TelemetryService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	-- Analytics(joueur?, n?) : journal (n dernières lignes, 30 par défaut), compteurs, budget, entonnoir du joueur.
	commands.Analytics = function(target: unknown, n: unknown): Reply
		local player = resolvePlayer(target)
		local count = if typeof(n) == "number" then math.clamp(math.floor(n), 1, Analytics.JournalSize) else 30
		local lines: { JournalLine } = {}
		for index = math.max(1, #journal - count + 1), #journal do
			table.insert(lines, journal[index])
		end
		local session = if player then sessions[player] else nil
		return {
			ok = true,
			live = liveSending(),
			counters = table.clone(counters),
			bucket = { tokens = math.floor(bucket.tokens), capacity = AnalyticsRules.Capacity(#Players:GetPlayers()) },
			funnel = if player then decodeFor(player) else nil,
			session = if session
				then {
					seconds = math.floor(os.clock() - session.joinedAt),
					status = session.status,
					pendingEconomy = table.clone(session.totals),
					visit = if session.visit then session.visit.id else nil,
				}
				else nil,
			journal = lines,
		}
	end
	-- AnalyticsFlush() : envoie tout de suite les cumuls d'argent de tous les joueurs.
	commands.AnalyticsFlush = function(): Reply
		for player, session in sessions do
			flushEconomy(player, session, false)
		end
		return { ok = true, counters = table.clone(counters) }
	end
	-- AnalyticsFunnelReset(joueur?) : Studio + store de test : rejoue l'entonnoir comme un profil neuf (étape 1 renvoyée).
	commands.AnalyticsFunnelReset = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not IS_STUDIO or not PlayerDataService.CanResetProfile() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			return { ok = false, error = "profil non chargé" }
		end
		store(profile, FunnelRules.Start(FunnelRules.New(), true))
		local session = sessions[player]
		if session then
			session.status = "FirstSession"
		end
		flushFunnel(player)
		return { ok = true, funnel = decodeFor(player) }
	end
	-- AnalyticsShop("Open" | "View", produit?, joueur?) : rejoue une intention ShopFunnel sur la chaîne réelle (Net).
	commands.AnalyticsShop = function(step: unknown, product: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local ok, reason
		if product == nil then
			ok, reason = Net.DebugDispatch(Network.Names.ShopFunnel, player, step)
		else
			ok, reason = Net.DebugDispatch(Network.Names.ShopFunnel, player, step, product)
		end
		return { ok = ok, reason = reason, products = Analytics.ShopProducts }
	end
	-- AnalyticsPurchase("Started" | "Credited", produit, joueur?) : Studio : simule le service de la boutique Robux.
	commands.AnalyticsPurchase = function(stage: unknown, product: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not IS_STUDIO or typeof(product) ~= "string" then
			return { ok = false, error = "Studio seulement ; produit de Config/Analytics.ShopProducts" }
		end
		if stage == "Started" then
			TelemetryService.ShopPurchaseStarted(player, product)
		elseif stage == "Credited" then
			TelemetryService.ShopPurchaseCredited(player, product)
		else
			return { ok = false, error = 'stage : "Started" ou "Credited"' }
		end
		return { ok = true, counters = table.clone(counters) }
	end
end

TelemetryService.Help = table.freeze({
	"Analytics(joueur?, n?) : journal des événements (Studio : non envoyés), compteurs, budget, entonnoir du joueur",
	"AnalyticsFlush() : envoie tout de suite les cumuls d'argent (sources et dépenses par minute)",
	"AnalyticsFunnelReset(joueur?) : Studio + store de test : rejoue l'entonnoir d'arrivée comme un profil neuf",
	'AnalyticsShop("Open" | "View", produit?, joueur?) : intention ShopFunnel rejouée sur la chaîne réelle',
	'AnalyticsPurchase("Started" | "Credited", produit, joueur?) : Studio : achat Robux lancé / crédité simulé',
})

function TelemetryService.Init() end

function TelemetryService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	EconomyService.BalanceChanged:Connect(onBalanceChanged)
	Net.OnServerEvent(Network.Names.ShopFunnel, FunnelRules.ValidShopIntent, onShopIntent)
	game:BindToClose(function()
		shuttingDown = true
		for player, session in sessions do
			flushEconomy(player, session, true)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Analytics.FlushSeconds)
			for player, session in sessions do
				if player.Parent == Players then
					flushFunnel(player)
					flushEconomy(player, session, false)
				end
			end
		end
	end)
end

return TelemetryService
