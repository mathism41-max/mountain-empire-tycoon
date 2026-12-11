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
--   CinematicSeen "Arrival", finie, passée ou désactivée : événements personnalisés distincts, gardés dans la session
--   et retentés au tour suivant si le budget les refuse, relecture QA m2), 3 et 4 : 1er et 5e
--   achat (toute dépense en €, hors Debug), 5 Léa embauchée (CrewService, poste Tickets), 6 1re remontée (le joueur
--   embarque sur un télésiège, ChairRideService).
-- - Départs : LogCustomEvent « LeftUnder60s » (0 à 60 s) ou « Left61To180s » (61 à 180 s), valeur = secondes,
--   CustomField01 = "FirstSession" | "Returning" | "NotLoaded". Rien pendant l'arrêt du serveur (BindToClose).
-- - Argent (LogEconomyEvent, monnaie unique « Euros ») : cumuls par joueur, flux, type de transaction et SKU, envoyés
--   toutes les Analytics.FlushSeconds s et au départ, au plus MaxEconomyEventsPerFlush par joueur (le reste en
--   « Other »). TOUT passe par EconomyService.BalanceChanged (montant RÉELLEMENT crédité, écrêtage au plafond compris).
--   Recettes « Customer » : l'appelant annonce la répartition avant le crédit (WithCustomerNote : parts d'un StepReport
--   ou SKU), découpée par AnalyticsRules.CustomerShares ; sans annonce : « Customer:Other » (relecture QA AN-02, m1).
--   CustomField01 = palier de renommée (« Tier n ») ; CustomField02 = unité de l'argent (DEC-126 : « Unit euro-v2 »,
--   AnalyticsRules.MoneyUnit ; montants en euros AFFICHÉS ; avant DEC-126 : champ absent, montants = 1/100 de
--   l'affichage actuel). Solde et palier : derniers connus gardés dans la session, pour
--   l'envoi du départ, quand le profil est déjà libéré (relecture QA AN-04).
-- - Boutique Robux (LogFunnelStepEvent, entonnoir répétable) : Remote ShopFunnel ("Open" | "View", produit de la liste
--   fermée) ; identifiant de visite tiré par le SERVEUR (GUID) ; quota PAR JOUEUR (AnalyticsRules.ShopAllow : une
--   nouvelle visite toutes les 30 s, 12 envois par minute ; le reste compté « shopQuota ») et priorité « Shop » avec
--   plancher (relecture QA AN-03) ; « achat lancé » et « achat crédité » (priorité « Funnel ») par
--   ShopPurchaseStarted / ShopPurchaseCredited (service de la boutique Robux, à venir : ProcessReceipt).
-- - Débit : seau à jetons du serveur (AnalyticsRules.Take), les entonnoirs et départs passent avant l'argent. Un envoi
--   refusé par le budget est retenté au tour suivant (entonnoir, argent, façon de finir la cinématique), sinon compté
--   (« budget »).
-- - Studio : RIEN n'est envoyé (Roblox ne reçoit pas les événements de Studio) ; tout est écrit dans le journal, et
--   chaque étape, départ ou pas de boutique est aussi imprimé dans la sortie (« [Analytics] »).
-- - Aucune dépendance vers les services qui l'appellent (pas de cycle) : PlayerDataService et EconomyService seulement.
--
-- API publique (serveur) :
--   TelemetryService.Milestone(player, "LeaHired" | "FirstLift")
--   TelemetryService.CinematicEnded(player, seenId, ending?)          -- CinematicService (accusé valide)
--   TelemetryService.HintEnded(player, notionId, ending?)             -- CinematicService (1er accusé d'une aide)
--       U1 (DEC-108, scénario §4) : LogCustomEvent « HintFinished » / « HintSkipped », valeur = secondes depuis
--       l'arrivée dans la session, CustomField01 = identifiant de la notion (liste fermée Utilities/SpotlightRules).
--       Priorité « Shop » (après l'entonnoir et les départs), sans nouvelle tentative : mesure de confort.
--   TelemetryService.WithCustomerNote(player, note, credit): boolean  -- annonce la répartition, puis crédite :
--       note = { parts = ReportParts(report) } (VisitorService) ou { sku = "Customer:..." } (encaissement à la main,
--       VIP du sommet, nuit d'hôtel) ; `credit` appelle EconomyService (synchrone) et renvoie son résultat.
--   TelemetryService.SetShopGate(gate?)                               -- boutique Robux : ouverte pour ce joueur ? (m6)
--   TelemetryService.ShopPurchaseStarted(player, product)             -- boutique Robux (à venir)
--   TelemetryService.ShopPurchaseCredited(player, product)            -- boutique Robux, après l'attribution sauvegardée
--   TelemetryService.Register(commands, resolvePlayer, noPlayer) / Help -- MET_Debug
--   TelemetryService.Gift(player, name, value, field?)                -- A8 (DEC-148) : événement des cadeaux et moments
--       de retour (LogCustomEvent), nom de la liste FERMÉE Config/Analytics.GiftEvents, drapeau Features.GiftAnalytics ;
--       priorité « Shop » (après l'entonnoir et les départs), sans nouvelle tentative. Valeur : entier >= 0 ; champ :
--       CustomField01 (texte court fixe, jamais un nom ni un texte du joueur).
-- A8 (DEC-148) : parcours d'achat sans visite ouverte par le client (bouton de la boutique pas encore branché sur
-- ShopFunnel) : ShopPurchaseStarted ouvre la visite CÔTÉ SERVEUR (étape 1) et compte le produit comme vu (étape 2)
-- avant l'étape 3 ; l'achat lancé n'est plus jamais perdu (« outOfVisit » avant).

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Analytics = require(Shared.Config.Analytics)
local AnalyticsRules = require(Shared.Utilities.AnalyticsRules)
local CinematicRules = require(Shared.Utilities.CinematicRules)
local FunnelRules = require(Shared.Utilities.FunnelRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RenownTier = require(Shared.Utilities.RenownTier)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)

local Features = require(Shared.Config.Features)

local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }
type FunnelState = FunnelRules.FunnelState
type Priority = AnalyticsRules.Priority
type CustomerNote = AnalyticsRules.CustomerNote

type PendingCustom = { name: string, value: number, ending: string, tries: number }
type Visit = { id: string, openedAt: number, lastAt: number, viewed: { [string]: boolean } }
type Session = {
	joinedAt: number,
	status: "FirstSession" | "Returning" | "NotLoaded",
	totals: { [string]: number },
	visit: Visit?,
	pending: { [string]: string }, -- produit -> identifiant de la visite où l'achat a été lancé
	shopQuota: AnalyticsRules.ShopQuota, -- quota de boutique du joueur (AN-03)
	customerNote: CustomerNote?, -- annonce du crédit « Customer » en cours (AN-02), effacée après le crédit
	lastBalance: number?, -- dernier solde connu (AN-04)
	lastTier: number?, -- dernier palier de renommée connu (AN-04)
	cinematic: PendingCustom?, -- façon de finir la cinématique, en attente d'envoi (m2)
}
type JournalLine = { [string]: any }

local IS_STUDIO = RunService:IsStudio()
local CF1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local CF2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name

local TelemetryService = {}

local sessions: { [Player]: Session } = {}
local bucket = AnalyticsRules.NewBucket(os.clock(), 0)
local journal: { JournalLine } = {}
local counters = {
	sent = 0,
	studio = 0,
	budget = 0,
	errors = 0,
	disabled = 0,
	outOfVisit = 0,
	shopQuota = 0,
	cinematicLost = 0,
	shopClosed = 0,
	giftRefused = 0, -- A8 : nom hors liste, drapeau éteint ou valeur illisible
	serverVisits = 0, -- A8 : visites ouvertes par le serveur à l'achat lancé
}
local GIFT_EVENTS: { [string]: boolean } = {}
for _, name in Analytics.GiftEvents do
	GIFT_EVENTS[name] = true
end
-- m6 (audit QA du 2026-12-10) : la boutique Robux dit si elle est ouverte pour ce joueur (SetShopGate). Sans porte
-- (boutique non branchée) ou porte fermée : les intentions ShopFunnel sont ignorées et comptées « shopClosed » ; en
-- Studio seulement, sans porte, elles restent acceptées (MET_Debug AnalyticsShop ; Studio n'envoie rien à Roblox).
local shopGate: ((Player) -> boolean)? = nil
-- Essais au plus pour la façon de finir la cinématique (un appel qui échoue toujours n'est pas retenté sans fin).
local CINEMATIC_TRIES = 5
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

-- Façon de finir la cinématique d'arrivée (relecture QA m2) : gardée dans la session tant qu'elle n'est pas partie ;
-- retentée à chaque flushFunnel (budget refusé ou appel en échec), au plus CINEMATIC_TRIES fois.
local function sendCinematic(player: Player, session: Session)
	local pending = session.cinematic
	if pending == nil then
		return
	end
	pending.tries += 1
	local line = { kind = "Custom", name = pending.name, value = pending.value, field = pending.ending }
	local ok = emit(player, "Funnel", line, function()
		AnalyticsService:LogCustomEvent(player, pending.name, pending.value, { [CF1] = pending.ending })
	end)
	if ok then
		session.cinematic = nil
	elseif pending.tries >= CINEMATIC_TRIES then
		session.cinematic = nil
		counters.cinematicLost += 1
	end
end

-- Envoie les étapes atteintes, dans l'ordre ; s'arrête au premier refus du budget (retenté au tour suivant).
local function flushFunnel(player: Player)
	local session = sessions[player]
	if session then
		sendCinematic(player, session)
	end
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
	if session then
		-- AN-04 : solde et palier connus dès le chargement (le départ peut arriver avant tout mouvement d'argent).
		session.lastBalance = data.cents
		session.lastTier = RenownTier.TierOf(data)
	end
	if not state.started then
		local pads = 0
		for _ in data.onboarding.pads do
			pads += 1
		end
		local fresh = FunnelRules.IsFreshProfile({
			arrivalSeen = CinematicRules.IsSeenValue(data.cinematicsSeen[Analytics.ArrivalCinematicId]),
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
	local session = sessions[player]
	if ending ~= nil and session ~= nil then
		-- m2 : mise en file dans la session, envoyée tout de suite par flushFunnel, retentée si le budget la refuse.
		session.cinematic = {
			name = Analytics.CinematicEvents[ending],
			value = math.floor(os.clock() - session.joinedAt),
			ending = ending,
			tries = 0,
		}
	end
	flushFunnel(player)
end

local HINT_EVENTS: { [string]: string } = { Finished = "HintFinished", Skipped = "HintSkipped" }

function TelemetryService.HintEnded(player: Player, notionId: string, ending: FunnelRules.CinematicEnding?)
	if not SpotlightRules.IsNotion(notionId) or ending == nil then
		return
	end
	local name = HINT_EVENTS[ending]
	local session = sessions[player]
	if name == nil or session == nil then
		return
	end
	local seconds = math.floor(os.clock() - session.joinedAt)
	emit(player, "Shop", { kind = "Custom", name = name, value = seconds, field = notionId }, function()
		AnalyticsService:LogCustomEvent(player, name, seconds, { [CF1] = notionId })
	end)
end

-- ===== Argent =====

-- AN-02 : annonce la répartition du crédit « Customer » que `credit` va faire (EconomyService, SYNCHRONE : Signal
-- appelle les écouteurs tout de suite), puis l'efface, que le crédit passe ou non. onBalanceChanged découpe le montant
-- RÉELLEMENT crédité (écrêtage au plafond compris) selon cette annonce. Renvoie le résultat de `credit`.
function TelemetryService.WithCustomerNote(player: Player, note: CustomerNote, credit: () -> boolean): boolean
	local session = sessions[player]
	if session then
		session.customerNote = note
	end
	local ok, result = pcall(credit)
	if session then
		session.customerNote = nil
	end
	if not ok then
		error(result, 0)
	end
	return result == true
end

local function onBalanceChanged(player: Player, newCents: number, delta: number, reason: string)
	local session = sessions[player]
	if session then
		session.lastBalance = newCents -- AN-04
	end
	if delta < 0 and reason ~= "Debug" then
		update(player, FunnelRules.AddPurchase)
	end
	if session == nil then
		return
	end
	if reason == "Customer" then
		-- AN-02 / m1 : `delta` est le montant crédité (après l'écrêtage) ; somme des parts = delta (CustomerShares).
		local note = session.customerNote
		session.customerNote = nil
		if delta > 0 then
			for sku, amount in AnalyticsRules.CustomerShares(note, delta) do
				AnalyticsRules.Add(session.totals, AnalyticsRules.Key("Source", "Gameplay", sku), amount)
			end
		end
		return
	end
	local flow, transaction, sku = AnalyticsRules.Classify(reason, delta)
	if flow and transaction and sku then
		AnalyticsRules.Add(session.totals, AnalyticsRules.Key(flow, transaction, sku), math.abs(delta))
	end
end

local function flushEconomy(player: Player, session: Session, final: boolean)
	if next(session.totals) == nil then
		return
	end
	local entries = AnalyticsRules.Collapse(session.totals, Analytics.MaxEconomyEventsPerFlush)
	table.clear(session.totals)
	-- AN-04 : au départ, PlayerDataService a déjà libéré le profil (state.removing) : derniers solde et palier connus.
	local profile = PlayerDataService.GetProfile(player)
	if profile then
		session.lastBalance = profile.Data.cents
		session.lastTier = RenownTier.TierOf(profile.Data)
	end
	local balance = session.lastBalance or 0
	local tier = session.lastTier or 0
	local fields = { [CF1] = `Tier {tier}`, [CF2] = `Unit {AnalyticsRules.MoneyUnit}` }
	for _, entry in entries do
		local euros = AnalyticsRules.Euros(entry.cents)
		local line = {
			kind = "Economy",
			name = entry.sku,
			flow = entry.flow,
			value = euros,
			type = entry.transaction,
			unit = AnalyticsRules.MoneyUnit,
		}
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

-- Étapes 1 et 2 (déclarées par le client) : priorité « Shop » (plancher, AN-03) ; 3 et 4 (serveur, achat réel) :
-- « Funnel ».
local function shopStep(player: Player, visitId: string, step: number, product: string?)
	local name = Analytics.ShopSteps[step]
	local fields = if product then { [CF1] = product } else nil
	local priority: Priority = if step <= 2 then "Shop" else "Funnel"
	emit(player, priority, { kind = "Shop", step = step, name = name, sku = product, visit = visitId }, function()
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

local function shopOpenFor(player: Player): boolean
	local gate = shopGate
	if gate == nil then
		return AnalyticsRules.ShopIntentOpen(nil, IS_STUDIO)
	end
	local ok, open = pcall(gate, player)
	return AnalyticsRules.ShopIntentOpen(ok and open == true, IS_STUDIO)
end

local function onShopIntent(player: Player, step: unknown, product: unknown)
	local session = sessions[player]
	if session == nil then
		return
	end
	if not shopOpenFor(player) then
		counters.shopClosed += 1
		return
	end
	local now = os.clock()
	local visit = activeVisit(session, now)
	if step == "Open" then
		if visit and now - visit.openedAt < Analytics.ShopQuota.NewVisitSeconds then
			visit.lastAt = now -- ouverture rapprochée : la visite en cours continue (AN-03)
			return
		end
		if not AnalyticsRules.ShopAllow(session.shopQuota, now, true) then
			counters.shopQuota += 1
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
		if not AnalyticsRules.ShopAllow(session.shopQuota, now, false) then
			counters.shopQuota += 1
			return
		end
		visit.viewed[product] = true
		shopStep(player, visit.id, 2, product)
	end
end

-- m6 : la boutique Robux (service à venir) branche sa porte : `gate(player)` vrai si la boutique est ouverte pour ce
-- joueur (drapeau allumé). Sans appel, les intentions ShopFunnel du client sont ignorées hors Studio.
function TelemetryService.SetShopGate(gate: ((Player) -> boolean)?)
	shopGate = gate
end

function TelemetryService.ShopPurchaseStarted(player: Player, product: string)
	local session = sessions[player]
	if session == nil or FunnelRules.ShopProductSet[product] ~= true then
		return
	end
	local now = os.clock()
	local visit = activeVisit(session, now)
	if visit == nil then
		-- A8 : aucune visite ouverte par le client : le serveur l'ouvre (étape 1), l'achat lancé compte toujours.
		local fresh: Visit = { id = HttpService:GenerateGUID(false), openedAt = now, lastAt = now, viewed = {} }
		session.visit = fresh
		visit = fresh
		counters.serverVisits += 1
		shopStep(player, fresh.id, 1, nil)
	end
	local current = visit :: Visit
	if not current.viewed[product] then
		current.viewed[product] = true
		shopStep(player, current.id, 2, product)
	end
	current.lastAt = now
	session.pending[product] = current.id
	shopStep(player, current.id, 3, product)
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

-- ===== A8 : cadeaux et moments de retour =====

function TelemetryService.Gift(player: Player, name: string, value: number, field: string?)
	if not Features.GiftAnalytics or GIFT_EVENTS[name] ~= true then
		counters.giftRefused += 1
		return
	end
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		counters.giftRefused += 1
		return
	end
	local amount = math.max(0, math.floor(value))
	local text = if typeof(field) == "string" and #field <= 50 then field else nil
	emit(player, "Shop", { kind = "Custom", name = name, value = amount, field = text }, function()
		if text ~= nil then
			AnalyticsService:LogCustomEvent(player, name, amount, { [CF1] = text })
		else
			AnalyticsService:LogCustomEvent(player, name, amount)
		end
	end)
end

-- ===== Arrivées, départs, arrêt =====

local function onPlayerAdded(player: Player)
	if sessions[player] ~= nil then
		return
	end
	local now = os.clock()
	sessions[player] = {
		joinedAt = now,
		status = "NotLoaded",
		totals = {},
		visit = nil,
		pending = {},
		shopQuota = AnalyticsRules.NewShopQuota(now),
		customerNote = nil,
		lastBalance = nil,
		lastTier = nil,
		cinematic = nil,
	}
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
		sendCinematic(player, session) -- m2 : dernier essai si la façon de finir attend encore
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
					lastBalance = session.lastBalance,
					lastTier = session.lastTier,
					cinematicPending = if session.cinematic then session.cinematic.name else nil,
					shopQuotaUsed = session.shopQuota.used,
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
