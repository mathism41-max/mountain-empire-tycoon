--!strict
-- VisitorService : simulation agrégée des visiteurs de chaque station (pas fixe de 1 s), recettes clients, réputation, étoiles, statistiques et réplication légère. Propriétaire : lead-luau-developer.
--
-- Garanties (GDD v1.1 §5-§6, D11 / DEC-012, docs/TechnicalArchitecture.md §3 et §8 quinquies) :
-- - AUCUN objet par visiteur côté serveur : une petite table par visiteur (Utilities/VisitorRules, pur et
--   déterministe), au plus Economy.Visitors.MaxSimulated (40) par vallée.
-- - La simulation ne tourne que station OUVERTE (StationService.IsOpen : ouverture sur objets reconstruits et
--   valides, E4-01 / E4-02), avec un téléski et une piste mesurés. Station fermée ou incomplète : l'état est
--   vidé (les visiteurs disparaissent), aucune arrivée, aucun revenu. Gains hors ligne = 0 (DEC-013).
-- - Argent : UN SEUL crédit par seconde réelle et par joueur, EconomyService.Credit(raison "Customer"), égal à
--   la somme payée par les visiteurs simulés pendant les pas de cette seconde (forfait 5 €, location 3 €,
--   chocolat 2 € / 2,50 €). Aucune autre écriture d'argent ici (règle E2-05).
-- - Champs du profil écrits ICI seulement : reputation, stars, stats.skiersWelcomed, stats.chocolatesServed
--   (mutation synchrone). Les étoiles ne redescendent jamais (un palier récompense une fois). Sauvegarde
--   anticipée (MarkDirty) seulement au gain d'une étoile ; sinon autosauvegarde (120 s) ou départ.
-- - Paliers : chaque étoile gagnée donne Economy.Reputation.GiftsPerStar décoration(s) offerte(s)
--   (ConstructionService.GrantGift, seul propriétaire de giftsPending). Objectifs Star1/2/3,
--   Serve50Chocolates, Welcome100Skiers via ObjectiveService.Complete (idempotent).
-- - Correctif QA E5-01 : AU CHARGEMENT, les étoiles sont seulement réalignées sur la réputation relue
--   (VisitorRules.AlignLoadedStars), SANS décoration offerte : réputation et étoiles sont toujours écrites ensemble,
--   un écart ne vient que d'une sauvegarde corrompue ou éditée (anomalie "starsRealigned"). Les cadeaux ne sont
--   versés que sur un gain pendant la simulation, ou par SetReputation en Studio.
-- - Réplication : Remote ToClient VisitorState (UnreliableRemoteEvent), une fois par seconde réelle, envoyée
--   seulement au joueur dont le personnage se trouve dans la vallée (ValleyService.FindValleyAt) : 13 octets
--   + 6 par visiteur (<= 253 octets). Le client choisit au plus MaxVisible figurants (VisitorRules.SelectVisible).
-- - Studio seulement : SetTimeScale(n) (0..MAX_TIME_SCALE pas simulés par seconde réelle ; 0 = pause),
--   SetReputation, DebugReset, DebugStep (n pas immédiats : mesure exacte et déterministe).
-- - Chaque simulation tourne dans un pcall : une erreur sur une station n'arrête pas les autres.
-- - Phase 3, tranche A (GDD v1.3 §10.3, DEC-027) : l'environnement lit la beauté calculée par le SERVEUR
--   (BeautyService : station et café) et une COPIE de la neige de la piste des visiteurs (SlopeService.GetMainSlope).
--   Après les pas, l'usure (report.descents) est reportée sur la neige sauvegardée (SlopeService.ApplyWear) AVANT
--   le crédit. La 2e tasse (VisitorRules) est payée par le client dans la même recette « Customer » et comptée dans
--   stats.chocolatesServed. Notes de service et globale (NoteRules) publiées en attributs : affichage seulement,
--   aucun argent.
--
-- API publique (serveur seulement) :
--   VisitorService.GetDebugState(player): { [string]: any }?   -- état agrégé (MET_Debug "Visitors")
--   VisitorService.SetTimeScale(n): (boolean, number)           -- Studio ; renvoie (accepté, valeur en cours)
--   VisitorService.GetTimeScale(): number
--   VisitorService.SetReputation(player, value): boolean        -- Studio (MET_Debug "Reputation")
--   VisitorService.DebugReset(player): boolean                  -- Studio : état vide (MET_Debug "VisitorsReset")
--   VisitorService.DebugStep(player, n): StepReport?            -- Studio : n pas immédiats (MET_Debug "VisitorsStep")
--   VisitorService.ResetProfileForDebug(player): boolean        -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   VisitorService.GetAnomalies(): { [string]: number }        -- "creditRefused", "simError", "starsRealigned"
-- Attributs Player : Reputation, Stars, IncomePerMinute, VisitorCount, ServiceNote, ServiceDetail (4 critères), GlobalNote
-- (ClientContract.PlayerAttributes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local Economy = require(Shared.Config.Economy)
local Format = require(Shared.Utilities.Format)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NoteRules = require(Shared.Utilities.NoteRules)
local PlayerDataTypes = require(Shared.Types.PlayerData)
local SnowRules = require(Shared.Utilities.SnowRules)
local VisitorCodec = require(Shared.Utilities.VisitorCodec)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)

local BeautyService = require(script.Parent.BeautyService)
local ConstructionService = require(script.Parent.ConstructionService)
local EconomyService = require(script.Parent.EconomyService)
local LiftService = require(script.Parent.LiftService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SlopeService = require(script.Parent.SlopeService)
local StationService = require(script.Parent.StationService)
local ValleyService = require(script.Parent.ValleyService)

type SimState = VisitorTypes.SimState
type StationEnv = VisitorTypes.StationEnv
type StepReport = VisitorTypes.StepReport
type PlayerData = PlayerDataTypes.PlayerData

-- Simulation d'UNE station (joueur propriétaire chargé).
type Sim = {
	player: Player,
	state: SimState,
	env: StationEnv,
	running: boolean,
	slopeId: number?, -- phase 3 : piste des visiteurs (usure de la neige)
	-- Paiements depuis le dernier instantané (pièces affichées par le client).
	passes: number,
	rentals: number,
	cocoas: number,
	packet: buffer?, -- instantané codé de la seconde en cours (partagé entre les spectateurs)
	totals: StepReport, -- bilan cumulé depuis la création de l'état (diagnostic MET_Debug)
}

local PATTR = ClientContract.PlayerAttributes
local IS_STUDIO = RunService:IsStudio()
local STEP_SECONDS = 1
local MAX_TIME_SCALE = 20
local MAX_DEBUG_STEPS = 3600
local INT_MAX = 2 ^ 31 - 1
-- Objectifs évalués ici (conditions de visiteurs).
local VISITOR_CONDITIONS: { [string]: boolean } =
	table.freeze({ Reputation = true, ChocolatesServed = true, SkiersWelcomed = true })

local VisitorService = {}

local sims: { [Player]: Sim } = {}
local anomalies: { [string]: number } = {}
local warned: { [string]: boolean } = {}
local timeScale = 1

local function countAnomaly(kind: string, player: Player, message: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
	local key = `{player.UserId}:{kind}`
	if not warned[key] then
		warned[key] = true
		warn(`[Visitor] Anomalie "{kind}" (joueur {player.UserId}) : {message}`)
	end
end

-- ===== Environnement de la station =====

-- Lu à chaque seconde réelle (quelques objets au plus) : aucun abonnement à maintenir, toujours à jour.
-- Deuxième valeur : identifiant de la piste des visiteurs (nil sans piste valide).
local function computeEnv(player: Player): (StationEnv, number?)
	local env = VisitorRules.EmptyEnv()
	env.open = StationService.IsOpen(player)
	-- Téléski valide (mesuré à la reconstruction ou à la pose) : le premier, au niveau le plus haut.
	for _, lift in LiftService.Describe(player) or {} do
		if lift.lengthMeters ~= nil and lift.level > env.liftLevel then
			env.liftLevel = lift.level
			env.liftLengthMeters = lift.lengthMeters
		end
	end
	-- Piste valide (prototype : une seule) ; plusieurs : la plus longue. Phase 3 : copie de sa neige.
	local slopeId, slopeLength, snow = SlopeService.GetMainSlope(player)
	env.slopeLengthMeters = slopeLength
	env.snow = snow
	-- Phase 3 : beauté calculée par le serveur (BeautyService ; 0 pendant une quarantaine de reconstruction).
	env.stationBeauty = BeautyService.GetStation(player)
	env.cafeBeauty = BeautyService.GetPlace(player, "Cafe")
	-- Bâtiments : rien pendant une quarantaine de reconstruction (modèles absents).
	if not ConstructionService.IsInMaintenance(player) then
		for _, record in ConstructionService.GetBuildings(player) or {} do
			if record.kind == "Rental" then
				env.rentalLevel = math.max(env.rentalLevel, record.level)
			elseif record.kind == "Cafe" then
				env.cafeLevel = math.max(env.cafeLevel, record.level)
			end
		end
	end
	return env, slopeId
end

-- ===== Profil : réputation, étoiles, objectifs =====

local function publishAttributes(sim: Sim)
	local player = sim.player
	local state = sim.state
	player:SetAttribute(PATTR.Reputation, math.round(state.reputation * 10) / 10)
	player:SetAttribute(PATTR.Stars, state.stars)
	player:SetAttribute(PATTR.IncomePerMinute, VisitorRules.IncomePerMinute(state))
	player:SetAttribute(PATTR.VisitorCount, #state.visitors)
	-- Phase 3 : notes (affichage seulement, NoteRules ; aucun argent).
	local env = sim.env
	local input: NoteRules.NoteInput = {
		open = sim.running,
		slopeLengthMeters = env.slopeLengthMeters,
		snowQuality = SnowRules.Mean(env.snow),
		stationBeauty = env.stationBeauty,
		rentalLevel = env.rentalLevel,
		cafeLevel = env.cafeLevel,
		meanWait = NoteRules.MeanWait(state.recentWaits),
	}
	local detail = NoteRules.ServiceDetail(input)
	player:SetAttribute(PATTR.ServiceNote, detail.note)
	-- Phase 3 (panneau de la station) : critère Attente exact, sans nouvelle Remote (attribut répliqué, lecture seule).
	player:SetAttribute(PATTR.ServiceDetail, NoteRules.ServiceDetailAttribute(detail))
	player:SetAttribute(PATTR.GlobalNote, NoteRules.GlobalNote(input))
end

local function checkObjectives(player: Player, data: PlayerData)
	local progress: VisitorRules.Progress = {
		reputation = data.reputation,
		stars = data.stars,
		chocolatesServed = data.stats.chocolatesServed,
		skiersWelcomed = data.stats.skiersWelcomed,
	}
	for _, spec in Economy.Objectives do
		if
			VISITOR_CONDITIONS[spec.condition]
			and not ObjectiveService.IsCompleted(player, spec.id)
			and VisitorRules.ObjectiveMet(spec, progress)
		then
			ObjectiveService.Complete(player, spec.id)
		end
	end
end

-- Paliers franchis : décorations offertes (après l'écriture du palier), sauvegarde anticipée, message.
local function rewardStars(player: Player, gained: number, stars: number)
	if gained <= 0 then
		return
	end
	for _ = 1, gained * Economy.Reputation.GiftsPerStar do
		ConstructionService.GrantGift(player)
	end
	PlayerDataService.MarkDirty(player)
	print(`[Visitor] {player.UserId} atteint {stars} étoile(s)`)
end

-- ===== Pas de simulation =====

local function resetState(sim: Sim, data: PlayerData)
	sim.state = VisitorRules.NewState(data.reputation, data.stars)
	sim.passes, sim.rentals, sim.cocoas = 0, 0, 0
	sim.totals = VisitorRules.NewReport()
end

local function accumulate(totals: StepReport, report: StepReport)
	for key, value in report :: any do
		(totals :: any)[key] += value
	end
end

-- Avance la station de `steps` pas simulés (timeScale en jeu ; MET_Debug "VisitorsStep" en Studio), puis écrit
-- le profil, crédite la recette en UNE fois, récompense paliers et objectifs. Renvoie le bilan (nil si arrêtée).
local function tickSim(sim: Sim, steps: number): StepReport?
	local player = sim.player
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	local env, slopeId = computeEnv(player)
	sim.env = env
	sim.slopeId = slopeId
	if not VisitorRules.CanRun(env) then
		if sim.running or #sim.state.visitors > 0 then
			resetState(sim, data)
		end
		sim.running = false
		publishAttributes(sim)
		return nil
	end
	sim.running = true
	local state = sim.state
	local report: StepReport = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	accumulate(sim.totals, report)
	-- 1. État du profil (réputation, paliers, statistiques), AVANT tout mouvement d'argent.
	data.reputation = state.reputation
	data.stars = math.max(data.stars, state.stars)
	local stats = data.stats
	stats.skiersWelcomed = math.min(INT_MAX, stats.skiersWelcomed + report.arrivals)
	stats.chocolatesServed = math.min(INT_MAX, stats.chocolatesServed + report.cocoas) -- 2es tasses comprises
	-- Phase 3 : usure de la neige sauvegardée (une par descente terminée), avant tout mouvement d'argent.
	if report.descents > 0 and slopeId ~= nil then
		SlopeService.ApplyWear(player, slopeId, report.descents)
	end
	sim.passes += report.passes
	sim.rentals += report.rentals
	sim.cocoas += report.cocoas
	-- 2. Recettes des clients : un seul crédit pour la seconde.
	if report.earned > 0 and not EconomyService.Credit(player, report.earned, "Customer") then
		countAnomaly("creditRefused", player, `recette de {Format.Money(report.earned)} refusée (plafond ?)`)
	end
	-- 3. Récompenses des paliers et objectifs (primes versées par ObjectiveService).
	rewardStars(player, report.starsGained, data.stars)
	checkObjectives(player, data)
	publishAttributes(sim)
	return report
end

-- ===== Réplication =====

local function packetOf(index: number, sim: Sim): buffer
	local existing = sim.packet
	if existing then
		return existing
	end
	local env = sim.env
	local packet = VisitorCodec.Encode({
		valley = index,
		open = sim.running,
		timeScale = timeScale,
		tick = sim.state.tick,
		passes = sim.passes,
		rentals = sim.rentals,
		cocoas = sim.cocoas,
		cocoaPrice = VisitorRules.CafePrice(math.max(env.cafeLevel, 1)),
		visitors = if sim.running then VisitorRules.SnapshotVisitors(sim.state, env) else {},
	})
	sim.packet = packet
	return packet
end

-- Chaque joueur reçoit l'état de la vallée où se trouve son personnage (la sienne ou celle d'un voisin).
local function replicate()
	for _, viewer in Players:GetPlayers() do
		local character = viewer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root == nil or not root:IsA("BasePart") then
			continue
		end
		local index = ValleyService.FindValleyAt(root.Position)
		local owner = if index then ValleyService.GetOwner(index) else nil
		local sim = if owner then sims[owner] else nil
		if index and sim then
			Net.FireClient(Network.Names.VisitorState, viewer, packetOf(index, sim))
		end
	end
	-- Paiements de la seconde : affichés une seule fois (personne ne regarde : perdus, c'est de l'affichage).
	for _, sim in sims do
		sim.packet = nil
		sim.passes, sim.rentals, sim.cocoas = 0, 0, 0
	end
end

local function tickAll()
	for player, sim in sims do
		local ok, err = pcall(tickSim, sim, timeScale)
		if not ok then
			countAnomaly("simError", player, tostring(err))
		end
	end
	local ok, err = pcall(replicate)
	if not ok then
		warn(`[Visitor] Réplication impossible : {err}`)
	end
end

-- ===== Cycle de vie du joueur =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile or player.Parent ~= Players or sims[player] then
		return
	end
	local data = profile.Data
	-- Paliers cohérents avec la réputation relue (jamais moins que ceux déjà sauvegardés). E5-01 : aucun cadeau ici.
	local stars, realigned = VisitorRules.AlignLoadedStars(data.reputation, data.stars)
	if stars ~= data.stars then
		data.stars = stars
		PlayerDataService.MarkDirty(player)
	end
	if realigned > 0 then
		countAnomaly(
			"starsRealigned",
			player,
			`{realigned} étoile(s) réalignée(s) au chargement sans cadeau (réputation {data.reputation}, sauvegarde `
				.. "corrompue ou éditée ?)"
		)
	end
	local sim: Sim = {
		player = player,
		state = VisitorRules.NewState(data.reputation, data.stars),
		env = VisitorRules.EmptyEnv(),
		running = false,
		passes = 0,
		rentals = 0,
		cocoas = 0,
		packet = nil,
		totals = VisitorRules.NewReport(),
	}
	sims[player] = sim
	checkObjectives(player, data)
	publishAttributes(sim)
end

local function onPlayerRemoving(player: Player)
	sims[player] = nil
end

-- ===== API publique =====

function VisitorService.GetDebugState(player: Player): { [string]: any }?
	local sim = sims[player]
	local profile = PlayerDataService.GetProfile(player)
	if sim == nil or profile == nil then
		return nil
	end
	local state = sim.state
	local stages: { [string]: number } = {}
	for name, code in VisitorTypes.Stages do
		local count = 0
		for _, visitor in state.visitors do
			if visitor.stage == code then
				count += 1
			end
		end
		if count > 0 then
			stages[name] = count
		end
	end
	local income = VisitorRules.IncomePerMinute(state)
	return {
		running = sim.running,
		timeScale = timeScale,
		tick = state.tick,
		env = table.clone(sim.env),
		visitors = #state.visitors,
		stages = stages,
		liftQueue = #state.liftQueue,
		rentalQueue = #state.rentalQueue,
		cafeQueue = #state.cafeQueue,
		arrivals = state.arrivals,
		reputation = math.round(state.reputation * 100) / 100,
		stars = state.stars,
		incomePerMinute = income,
		incomeText = `{Format.Money(income)}/min simulée`,
		skiersWelcomed = profile.Data.stats.skiersWelcomed,
		chocolatesServed = profile.Data.stats.chocolatesServed,
		giftsPending = profile.Data.giftsPending,
		cents = profile.Data.cents,
		totals = table.clone(sim.totals),
	}
end

-- Studio seulement : repart d'un état vide (réputation et étoiles du profil conservées).
function VisitorService.DebugReset(player: Player): boolean
	local sim = sims[player]
	local profile = PlayerDataService.GetProfile(player)
	if not IS_STUDIO or sim == nil or profile == nil then
		return false
	end
	resetState(sim, profile.Data)
	publishAttributes(sim)
	return true
end

-- Studio seulement : avance immédiatement de n pas (1..MAX_DEBUG_STEPS), mêmes effets qu'en jeu (recette créditée
-- en une fois, profil, paliers, objectifs). Renvoie le bilan, nil si refusé ou station arrêtée.
function VisitorService.DebugStep(player: Player, steps: unknown): StepReport?
	local sim = sims[player]
	if not IS_STUDIO or sim == nil then
		return nil
	end
	if typeof(steps) ~= "number" or steps ~= steps or math.floor(steps) ~= steps then
		return nil
	end
	if steps < 1 or steps > MAX_DEBUG_STEPS then
		return nil
	end
	return tickSim(sim, steps)
end

function VisitorService.GetTimeScale(): number
	return timeScale
end

-- Studio seulement : n pas simulés par seconde réelle (entier 0..MAX_TIME_SCALE ; 0 = pause, pour une mesure
-- exacte avec DebugStep).
function VisitorService.SetTimeScale(value: unknown): (boolean, number)
	if not IS_STUDIO then
		warn("[Visitor] TimeScale refusé hors Studio")
		return false, timeScale
	end
	if typeof(value) ~= "number" or value ~= value or math.floor(value) ~= value then
		return false, timeScale
	end
	if value < 0 or value > MAX_TIME_SCALE then
		return false, timeScale
	end
	timeScale = value
	print(`[Visitor] Studio : {timeScale} pas simulé(s) par seconde`)
	return true, timeScale
end

-- Studio seulement : fixe la réputation (0..100) ; les paliers atteints, cadeaux et objectifs suivent.
function VisitorService.SetReputation(player: Player, value: unknown): boolean
	if not IS_STUDIO then
		warn(`[Visitor] Réputation forcée refusée hors Studio (joueur {player.UserId})`)
		return false
	end
	local sim = sims[player]
	local profile = PlayerDataService.GetProfile(player)
	if sim == nil or profile == nil or typeof(value) ~= "number" or value ~= value then
		return false
	end
	local data = profile.Data
	local reputation = VisitorRules.ClampReputation(value)
	local stars = VisitorRules.StarsFor(reputation, data.stars)
	local gained = stars - data.stars
	data.reputation = reputation
	data.stars = stars
	sim.state.reputation = reputation
	sim.state.stars = stars
	PlayerDataService.MarkDirty(player)
	rewardStars(player, gained, stars)
	checkObjectives(player, data)
	publishAttributes(sim)
	return true
end

-- MET_Debug "ResetProfile" (Studio, store _DEV ou en mémoire : PlayerDataService.CanResetProfile) : réputation de
-- départ (Economy.Reputation.Start), 0 étoile, statistiques de visiteurs à 0, simulation vidée (plus aucun
-- visiteur ni bilan). Aucun cadeau ni objectif évalué. Synchrone. false si refusé ou profil absent.
function VisitorService.ResetProfileForDebug(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not IS_STUDIO or not PlayerDataService.CanResetProfile() then
		return false
	end
	local data = profile.Data
	data.reputation = Economy.Reputation.Start
	data.stars = 0
	data.stats.skiersWelcomed = 0
	data.stats.chocolatesServed = 0
	local sim = sims[player]
	if sim then
		resetState(sim, data)
		sim.running = false
		sim.env = VisitorRules.EmptyEnv()
		sim.packet = nil
		publishAttributes(sim)
	else
		player:SetAttribute(PATTR.Reputation, data.reputation)
		player:SetAttribute(PATTR.Stars, 0)
	end
	PlayerDataService.MarkDirty(player)
	return true
end

function VisitorService.GetAnomalies(): { [string]: number }
	return table.clone(anomalies)
end

-- ===== Cycle de vie =====

function VisitorService.Init() end

function VisitorService.Start()
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	-- Pas fixe : une seconde réelle, rattrapage sans accumuler de retard (au plus un pas par itération).
	task.spawn(function()
		local nextTick = os.clock() + STEP_SECONDS
		while true do
			task.wait(math.max(0, nextTick - os.clock()))
			nextTick += STEP_SECONDS
			if os.clock() - nextTick > 5 * STEP_SECONDS then
				nextTick = os.clock() + STEP_SECONDS
			end
			tickAll()
		end
	end)
end

return VisitorService
