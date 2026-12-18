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
--   seulement au joueur dont le personnage se trouve dans la vallée (ValleyService.FindViewValleyAt : gabarit, replat
--   et rampe du grand chalet, SUM-02) : 13 octets + 6 par visiteur (<= 613 octets au pire depuis U0-A : 80 simulés + 20 marcheurs agrégés). Le client choisit au plus MaxVisible figurants (VisitorRules.SelectVisible).
-- - Studio seulement : SetTimeScale(n) (0..MAX_TIME_SCALE pas simulés par seconde réelle ; 0 = pause),
--   SetReputation, DebugReset, DebugStep (n pas immédiats : mesure exacte et déterministe).
-- - Chaque simulation tourne dans un pcall : une erreur sur une station n'arrête pas les autres.
-- - Phase 3, tranche A (GDD v1.3 §10.3, DEC-027) : l'environnement lit la beauté calculée par le SERVEUR
--   (BeautyService : station et café) et une COPIE de la neige de la piste des visiteurs (SlopeService.GetMainSlope).
--   Après les pas, l'usure (report.descents) est reportée sur la neige sauvegardée (SlopeService.ApplyWear) AVANT
--   le crédit. La 2e tasse (VisitorRules) est payée par le client dans la même recette « Customer » et comptée dans
--   stats.chocolatesServed. Notes de service et globale (NoteRules) publiées en attributs : affichage seulement,
--   aucun argent.
-- - Alpha, lot 2 (spec §3 A1, Utilities/DomainRules, interrupteur Config/Features.AlphaDomain) : domaine construit
--   chaque seconde à partir des objets VALIDES (SlopeService.GetValidSlopes, LiftService.Describe) ; lignes de ski
--   (DomainRules.Lines : téléski et sa piste, télésiège et sa piste) ; plafond 80 visiteurs, attractivité, forfait
--   domaine (5 € / 8 € selon les remontées en service). L'usure est reportée sur la piste de chaque ligne (descents -
--   chairDescents pour le téléski, chairDescents pour le télésiège ; même piste : total). Attributs LiftPassPrice,
--   Attractiveness, OperatingLifts (affichage). Accroche des objectifs du domaine (conditions SlopeCount, SlopeColors,
--   ChairOpen : DomainRules.ObjectiveMet ; AUCUN objectif de la Config ne les utilise encore). Sans ligne (ouverture
--   forcée en Studio sans liaison) : environnement du prototype (téléski du niveau le plus haut, piste la plus longue).
-- - Contenu V1, lot V1-2 : env.school = V1Service.GetSchoolEnv (élèves au tapis : ni téléski ni télésiège ; cours
--   payé au même encaissement, journal « Customer ») ; attributs SchoolStudents et ThirdSlopeGoal (affichage).
-- - Village de montagne (DEC-062, VILLAGE.md §5) : env.village = VillageService.GetEnv (arrivées × (1 + %), commerces
--   du village au même encaissement, poste de secours dans la patience du guichet). Aucun revenu par seconde (D11).
--
-- API publique (serveur seulement) :
--   VisitorService.GetDebugState(player): { [string]: any }?   -- état agrégé (MET_Debug "Visitors")
--   VisitorService.SetPlayerServeRate(player, n)               -- DEC-181 : clients/min encaissés par le joueur (CounterService)
--   VisitorService.SetTimeScale(n): (boolean, number)           -- Studio ; renvoie (accepté, valeur en cours)
--   VisitorService.GetTimeScale(): number
--   VisitorService.SetReputation(player, value): boolean        -- Studio (MET_Debug "Reputation")
--   VisitorService.RaiseReputation(player, target): boolean   -- grand chalet : soirée au salon (hausse seulement, bornée)
--   VisitorService.DebugReset(player): boolean                  -- Studio : état vide (MET_Debug "VisitorsReset")
--   VisitorService.DebugStep(player, n): StepReport?            -- Studio : n pas immédiats (MET_Debug "VisitorsStep")
--   VisitorService.ResetProfileForDebug(player): boolean        -- MET_Debug "ResetProfile" (Studio, store _DEV)
--   VisitorService.SetWelcomedForDebug(player, n): boolean      -- MET_Debug "Welcomed" (Studio, store _DEV ; QA m10)
--   VisitorService.GetAnomalies(): { [string]: number }        -- "creditRefused", "simError", "starsRealigned"
--   VisitorService.GetDomain(player): DomainState?              -- lot 2 : domaine de la dernière seconde (MET_Debug "Domain")
--   VisitorService.ServeTicket(player): number?                 -- refonte B2 : le joueur encaisse le 1er client (CounterService)
--   VisitorService.GetCounterView(player): CounterView?         -- refonte B2 : file du guichet (attributs du comptoir)
--   VisitorService.GetLiveVisitors(owner): ({ SnapshotVisitor }?, number, number) -- coffres v7 : visiteurs de la
--     station telle qu'envoyée aux clients (VisitorRules.SnapshotVisitors), accélération et secondes depuis le dernier
--     pas (VisitorHitService : boules qui touchent un visiteur). nil : station fermée ou absente.
--   VisitorService.GroupArrived : Signal<(Player, string)>  -- arbre v2 : groupe arrivé (véhicule animé, SkillVisualService)
--   VisitorService.LaunchWowShuttle(player, count, vehicle): number -- U1 (DEC-110 n° 6) : navette « waouh » de
--     EarlyMomentService (clients réels, tout ou rien) ; 0 = pas possible maintenant
--   VisitorService.SendPadSkiers(player, padId): number     -- ACCUEIL_10_MIN v1.4 : client(s) envoyé(s) par l'achat d'une
--     plaque pendant l'accueil (WelcomeRules.PadSkiers ; appelé par PadService après un achat VALIDÉ, une fois par
--     plaque et par session ; jamais au chargement). Ajoutés à la prochaine seconde ouverte. Renvoie le nombre retenu.
-- - Refonte B2 (DEC-042, DEC-046, DEC-047 ; §8 novodecies) : MODE GUICHET (env.counter) pour toutes les stations.
--   Le client paie au guichet (forfait + location éventuelle, × Fête) : encaissé par le JOUEUR (ServeTicket, crédit
--   "Customer" immédiat) ou par les employés (débit CrewRules.PostRate, dans le crédit de la seconde). Patience
--   infinie avant la 1re embauche (arrivées en pause au-delà de Patience.QueueVisibleMax), puis 60 s + Amabilité +
--   pastilles + arbre. Arrivées = UpgradeRules.ArrivalsPerMinute (pastilles « Faire venir du monde », arbre,
--   attractivité) ; téléski = UpgradeRules.LiftPerMinute. Au-delà du plafond simulé, clients AGRÉGÉS (ghost) :
--   ils paient, sont comptés présents, ne sont pas affichés. XP : ClientStaff par client servi par un employé
--   (ClientManual : CounterService), Star par étoile gagnée, paliers de recettes (ProgressService.Refresh).
-- - B6 (CONSTRUCTION_ENCADREE §5.5) : petits endroits construits (un par genre, bâtiments vivants hors quarantaine)
--   dans env.counter.smallSpots : part = base + ligne commune (installation fixe "SmallSpots", une seule progression
--   pour la station) + arbre SmallShare, bornée à SmallSpotShareMax ; prix × (1 + arbre SmallPrice). Les achats sont
--   ajoutés au paiement du client (VisitorRules.SmallSpotSales, même crédit « Customer », aucune XP en plus) et
--   annoncés au propriétaire (ProgressEvent "SmallSales" : « +x € » au-dessus du petit endroit, affichage seulement).
-- - Arbre v2, lot 1 (DEC-074, TechnicalArchitecture « Arbre v2, lot 1 ») : effets des compétences (treeEnv :
--   satisfaction, patience des files,
--   capacité du télésiège, usure et plancher de la neige, prix et service de la buvette, files partagées, ventes dans
--   les files ; counterEnv : navette par groupes, car du week-end, saisonnier, part de la buvette et pack, prix de la
--   location) ; gestes des signatures (SignatureService.Tick avant les pas : +20 % sur toutes les remontées pendant
--   l'Heure de pointe, × 1,20 la nuit avec la nocturne, car d'Émile REGROUPÉ via VisitorRules.AddGroup) ; groupes
--   annoncés (ProgressEvent "Group"). Aucune nouvelle source d'argent : seulement des skieurs qui paient (D11).
-- - DEC-087 (paliers de beauté, BEAUTE_QUI_RAPPORTE §2.2) : env.beautyTiers = BeautyService.GetTierPoints (calcul serveur) ;
--   achats « en plus » au même encaissement (VisitorRules.BeautyExtras, crédit « Customer », × Fête). Recette des
--   paliers sur 5 minutes publiée en attributs BeautyEarn<Lieu> (centimes/min, affichage seulement). Garde « earnRate »
--   inchangée (journalisation seule) : au plus +6 clients sur 100 par lieu. Relecture QA m5 / BEAUTE v0.2 : les niveaux
--   des commerces du village (part × prix qui remplace, × 1,157 sur la recette à 10 h) et les paliers de beauté
--   (× 1,042) sont comptés par tools/validation/economy_earnrate_guard_check.py (contrôles 8 et 9) : pire seuil /
--   recette = 1,55 (1,86 sans eux), toujours > 1 ; la dépense par skieur reste sous D(N).
-- - DEC-163 (nouveau début, NOUVEAU_DEBUT_ECONOMIE §13.1 ; NewStartRules.AutoShare : drapeau NewStart et valeur
--   valide, sinon rien ne change) : env.counter.autoShare = Config/EconomyNewStart.AutoShare (0,4). Le client verse sa
--   part en ARRIVANT au guichet (dans le crédit « Customer » de la seconde), l'encaissement (joueur ou Léa) verse le
--   reste ; avant la 1re embauche, env.counter.queueCap = Patience.QueueVisibleMax remplace la pause des arrivées
--   (pauseAt nil) : au-delà, le plus ancien part skier avec sa seule part. Même total par client servi qu'avant : la
--   garde « earnRate » ne voit pas plus d'argent par client.
-- - Retour sur sa station (demande du créateur, 2026-12-12) : un profil qui a déjà accueilli des skieurs
--   (VisitorRules.ShouldWarmStart) retrouve sa station PEUPLÉE à la 1re seconde ouverte de la session (dans les 120 s) :
--   VisitorRules.WarmStart (réchauffage de 360 pas, bilan jeté). AUCUN crédit, aucune statistique, réputation et étoiles
--   inchangées : les gains hors ligne (OfflineService) restent la seule compensation de l'absence ; les skieurs posés ont
--   déjà payé leur forfait (ils ne le repaient pas) et paient leurs dépenses à venir (café, bar). Guichet vide. Gains
--   par minute : régime du réchauffage (affichage) ; IncomePerMinute n'est pas publié avant (pas de « 0 » puis hausse
--   fêtée). Nouveau profil : vide, comme avant.
-- Attributs Player : Reputation, Stars, IncomePerMinute, VisitorCount, ServiceNote, ServiceDetail (4 critères), GlobalNote
-- (ClientContract.PlayerAttributes).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local AlphaTypes = require(Shared.Types.Alpha)
local AnalyticsRules = require(Shared.Utilities.AnalyticsRules)
local BeautyRules = require(Shared.Utilities.BeautyRules)
local DomainRules = require(Shared.Utilities.DomainRules)
local Economy = require(Shared.Config.Economy)
local EconomyRules = require(Shared.Utilities.EconomyRules)
local Format = require(Shared.Utilities.Format)
local Limits = require(Shared.Config.Limits)
local MultPrices = require(Shared.Utilities.MultPrices)
local MultRules = require(Shared.Utilities.MultRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local NoteRules = require(Shared.Utilities.NoteRules)
local PlayerDataTypes = require(Shared.Types.PlayerData)
local SnowRules = require(Shared.Utilities.SnowRules)
local VisitorCodec = require(Shared.Utilities.VisitorCodec)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartRules = require(Shared.Utilities.NewStartRules)
local PadRules = require(Shared.Utilities.PadRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)
local VisitorTypes = require(Shared.Types.Visitor)
local Signal = require(Shared.Utilities.Signal)

local CrewRules = require(Shared.Utilities.CrewRules)
local DayCycleRules = require(Shared.Utilities.DayCycleRules)
local EconomyNewStart = require(Shared.Config.EconomyNewStart)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local SkillTreeRules = require(Shared.Utilities.SkillTreeRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)

local BeautyService = require(script.Parent.BeautyService)
local BoostService = require(script.Parent.BoostService)
local CrewService = require(script.Parent.CrewService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local ProgressService = require(script.Parent.ProgressService)
local UpgradeService = require(script.Parent.UpgradeService)
local V1Service = require(script.Parent.V1Service)
local ConstructionService = require(script.Parent.ConstructionService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local GroomerService = require(script.Parent.GroomerService)
local GuideService = require(script.Parent.GuideService)
local LiftService = require(script.Parent.LiftService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SignatureService = require(script.Parent.SignatureService)
local SlopeService = require(script.Parent.SlopeService)
local StationService = require(script.Parent.StationService)
local TelemetryService = require(script.Parent.TelemetryService)
local ValleyService = require(script.Parent.ValleyService)
local VillageService = require(script.Parent.VillageService)
local WelcomeService = require(script.Parent.WelcomeService)

type SimState = VisitorTypes.SimState
type StationEnv = VisitorTypes.StationEnv
type StepReport = VisitorTypes.StepReport
type PlayerData = PlayerDataTypes.PlayerData
type DomainState = AlphaTypes.DomainState

-- Simulation d'UNE station (joueur propriétaire chargé).
type Sim = {
	player: Player,
	state: SimState,
	env: StationEnv,
	running: boolean,
	slopeId: number?, -- phase 3 : piste des visiteurs (usure de la neige)
	chairSlopeId: number?, -- lot 2 : piste de la ligne du télésiège
	domain: DomainState?, -- lot 2 : domaine de la dernière seconde (diagnostic, objectifs)
	-- Paiements depuis le dernier instantané (pièces affichées par le client).
	passes: number,
	rentals: number,
	cocoas: number,
	packet: buffer?, -- instantané codé de la seconde en cours (partagé entre les spectateurs)
	totals: StepReport, -- bilan cumulé depuis la création de l'état (diagnostic MET_Debug)
	arrivalsShown: number, -- refonte : dernier débit d'arrivées publié (événement « Nouveau : x skieurs/min »)
	arrivalsBaseShown: number, -- même débit sans la nocturne : seul lui déclenche le message (2026-12-09)
	leftAt: number, -- refonte : dernier événement « Trop d'attente ! » (au plus 1 par 5 s)
	groomLoss: GroomerRules.LossMeter, -- DEC-085 (§8.1) : recette perdue pendant un damage (MET_Debug seulement)
	beautyEarn: BeautyRules.EarnWindow, -- DEC-087 : recette des paliers de beauté des 5 dernières minutes, par lieu
	openingChecked: boolean?, -- U1 : clients de l'ouverture déjà examinés pour cette session (1re seconde ouverte)
	padSkiersSent: { [string]: boolean }, -- v1.4 : plaques dont les clients ont déjà été envoyés (cette session)
	padSkiersPending: { number }?, -- v1.4 : clients d'une plaque à ajouter à la prochaine seconde ouverte
	queueLongSince: number?, -- U1 (aide « + capacité ») : os.clock() du début de la file longue du téléski
	incomeShown: number?, -- DEC-181 : dernier IncomePerMinute publié (lissé, VisitorRules.SmoothedIncome)
	incomeShownAt: number?, -- os.clock() de cette publication
	startedAt: number, -- os.time() de la création de la simulation (début de session ; clients de l'ouverture, QA m2)
	-- Retour sur sa station (2026-12-12) : profil qui a déjà accueilli des skieurs, station pas encore peuplée
	-- (VisitorRules.WarmStart à la 1re seconde ouverte, dans VisitorRules.WarmStartWindow s) ; nil ensuite.
	warmPending: boolean?,
	warmPlaced: number?, -- skieurs simulés posés par le réchauffage (diagnostic MET_Debug)
}

export type CounterView = {
	queue: number,
	frontWait: number?, -- secondes depuis l'arrivée du 1er client au comptoir (nil = personne)
	frontPrice: number,
	frontWant: string,
	patience: number, -- 0 = infinie
	staffCount: number,
}

local PATTR = ClientContract.PlayerAttributes
local IS_STUDIO = RunService:IsStudio()
local STEP_SECONDS = 1
local MAX_TIME_SCALE = 20
local MAX_DEBUG_STEPS = 3600
local INT_MAX = 2 ^ 31 - 1
-- DEC-087 (BEAUTE_QUI_RAPPORTE §3) : « ≈ +x €/min » calculé sur les 5 dernières minutes (5 seaux de 60 s).
local BEAUTY_EARN_BUCKETS = 5
local BEAUTY_EARN_BUCKET_SECONDS = 60
local BEAUTY_EARN_ATTRIBUTES: { [string]: string } = table.freeze({
	Base = ClientContract.PlayerAttributes.BeautyEarnBase,
	Rental = ClientContract.PlayerAttributes.BeautyEarnRental,
	Cafe = ClientContract.PlayerAttributes.BeautyEarnCafe,
	Village = ClientContract.PlayerAttributes.BeautyEarnVillage,
})
-- Objectifs évalués ici (conditions de visiteurs).
local VISITOR_CONDITIONS: { [string]: boolean } =
	table.freeze({ Reputation = true, ChocolatesServed = true, SkiersWelcomed = true })

local VisitorService = {}

-- Arbre v2 : groupe arrivé (navette, car du week-end, car d'Émile) : affichage seulement (SkillVisualService).
VisitorService.GroupArrived = Signal.new() :: Signal.Signal<Player, string>

-- Refonte : prix de la location au niveau du bâtiment (effet « RentalPrice=n » de Upgrades.Rental.levels) + pastilles.
local function rentalPriceFor(rentalLevel: number, upgradeTotals: { [string]: number }): number
	local base = Economy.Prices.Rental
	local target = EconomyProgression.Upgrades.Rental
	for _, spec in if target then target.levels else {} do
		local value = tonumber(string.match(spec.effect, "RentalPrice=(%d+)"))
		if value and rentalLevel >= spec.level then
			base = value
		end
	end
	return base + math.floor(UpgradeRules.Effect(upgradeTotals, "RentalPrice"))
end

-- B6 (§5.5) : petits endroits construits (`kinds` : genres vivants, doublons ignorés), triés par genre (déterministe).
-- Part bornée à SmallSpotShareMax ; prix d'un achat × (1 + arbre SmallPrice), avant la Fête.
local function smallSpotsEnv(
	kinds: { [string]: boolean },
	upgrades: { [string]: number },
	tree: { [string]: number }
): { VisitorTypes.SmallSpotEnv }
	local list: { VisitorTypes.SmallSpotEnv } = {}
	local P = EconomyProgression
	for kind, spec in P.SmallSpots do
		if kinds[kind] then
			local share = spec.SharePoints + UpgradeRules.Effect(upgrades, "SmallShare") + (tree.SmallShare or 0)
			table.insert(list, {
				kind = kind,
				sharePoints = math.clamp(share, 0, P.SmallSpotShareMax),
				priceCents = math.floor(spec.PriceCents * (1 + (tree.SmallPrice or 0)) + 0.5),
			})
		end
	end
	table.sort(list, function(a, b)
		return a.kind < b.kind
	end)
	return list
end

-- DEC-181 : clients/min encaissés par le joueur derrière le guichet (CounterService.autoStep, 0 hors de la zone). Ils
-- s'ajoutent au débit de Léa pour plafonner les arrivées : farmer derrière le guichet reste payant (DEC-179).
local playerServeRate: { [Player]: number } = {}

-- Refonte : environnement du guichet (débits, patience, prix), lu à chaque seconde.
local function counterEnv(player: Player, env: StationEnv, smallKinds: { [string]: boolean }): VisitorTypes.CounterEnv
	local upgrades = UpgradeService.GetTotals(player)
	local tree = ProgressService.GetTreeTotals(player)
	local crew = CrewService.GetCrew(player) or {}
	local tickets = crew.Tickets
	-- U1 (ACCUEIL_10_MIN §3.5 point 5) : jusqu'à la fin de l'accueil, règles d'avant Léa (patience infinie, arrivées en
	-- pause à 12), même Léa embauchée ; le minuteur démarre à la fin de la cinématique de la grande réparation (10:00 au
	-- plus tard, Services/WelcomeService).
	local everHired = CrewRules.EverHired(crew) and WelcomeService.IsOver(player)
	local partyActive = BoostService.IsActive(player, "Party")
	local neverLeaves = ProgressService.HasRule(player, "NeverLeaves")
	-- Arbre v2 (DEC-074) : la part « Shuttle » des arrivées vient par groupes (navette), le reste au fil de l'eau.
	local skills = ProgressService.GetSkills(player)
	local flowTree, shuttleTree = SkillTreeRules.ArrivalsSplit(skills, tree)
	local upgradeArrivals = UpgradeRules.Effect(upgrades, "Arrivals")
	local flow = UpgradeRules.ArrivalsPerMinute(upgradeArrivals, flowTree, env.attract or 1)
	local all = UpgradeRules.ArrivalsPerMinute(upgradeArrivals, flowTree + shuttleTree, env.attract or 1)
	local staffPerMinute = CrewRules.PostRate(
		"Tickets",
		tickets,
		UpgradeRules.Effect(upgrades, "CounterSpeed"),
		tree.StaffSpeed or 0,
		nil,
		tree.CounterHelper -- ACC_06 : le saisonnier (0,30 caissier, seulement si le guichet est tenu)
	)
	-- DEC-181 (recalage du 15/12) : jamais plus d'arrivées que le guichet ne peut en servir (file géante, réputation qui baisse,
	-- €/s qui descendent après un achat). Seulement économie multiplicative allumée et guichet tenu (Léa en poste).
	if staffPerMinute > 0 and MultPrices.Enabled() then
		flow, all = VisitorRules.CapArrivalsToCounter(flow, all, staffPerMinute + (playerServeRate[player] or 0))
	end
	local vehicles: { string } = {}
	if SkillTreeRules.HasRule(skills, "ClubShuttle") then
		table.insert(vehicles, "ClubShuttle")
	end
	if SkillTreeRules.HasRule(skills, "TrainShuttle") then
		table.insert(vehicles, "TrainShuttle")
	end
	local cafePrice = if env.cafeLevel > 0
		then math.floor(VisitorRules.CafePrice(env.cafeLevel) * (1 + (tree.BarPrice or 0)) + 0.5)
		else 0
	local rentalSpec = EconomyProgression.Staff.Rental
	-- DEC-163 (NOUVEAU_DEBUT_ECONOMIE §13.1) : part automatique au guichet, drapeau NewStart allumé et valeur valide ;
	-- avant la 1re embauche, la file est plafonnée (queueCap) au lieu de mettre les arrivées en pause (pauseAt nil).
	-- Drapeau éteint ou valeur invalide : nil, comportement d'avant (pause à 12).
	local autoShare = NewStartRules.AutoShare(NewStartLayout.IsOn())
	local queueMax = EconomyProgression.Patience.QueueVisibleMax
	return {
		arrivalsPerMinute = flow,
		shuttlePerMinute = if all > flow then all - flow else nil,
		shuttleVehicles = if #vehicles > 0 then vehicles else nil,
		weekendBus = if SkillTreeRules.HasRule(skills, "WeekendBus") then true else nil,
		barExtra = if (tree.BarShare or 0) > 0 and cafePrice > 0
			then { kind = "_TreeBar", sharePoints = tree.BarShare, priceCents = cafePrice }
			else nil,
		packExtra = if (tree.RentalPackShare or 0) > 0
				and env.rentalLevel > 0
				and rentalSpec
				and rentalSpec.OfferPrice
			then { kind = "_TreePack", sharePoints = tree.RentalPackShare, priceCents = rentalSpec.OfferPrice }
			else nil,
		staffPerMinute = staffPerMinute,
		patienceSeconds = CrewRules.CounterPatience({
			everHired = everHired,
			neverLeaves = neverLeaves,
			kindness = if tickets then tickets.traits.Kindness or 0 else 0,
			upgradeSeconds = UpgradeRules.Effect(upgrades, "CounterPatience"),
			treeSeconds = SkillTreeRules.CounterPatienceBonus(tree, partyActive),
			-- Village (DEC-063) : poste de secours, +10 s sans dépasser 80 s à cause de lui (CrewRules.RescueBonus).
			villageSeconds = if env.village then env.village.counterPatienceSeconds else nil,
		}),
		pauseAt = if everHired or autoShare ~= nil then nil else queueMax,
		autoShare = autoShare,
		queueCap = if not everHired and autoShare ~= nil then queueMax else nil,
		spendMultiplier = BoostService.GetSpendMultiplier(player),
		-- Arbre v2 (SER_02) : prix de la location × (1 + RentalPrice), plafonné (§2.2).
		rentalPrice = math.floor(rentalPriceFor(env.rentalLevel, upgrades) * (1 + (tree.RentalPrice or 0)) + 0.5),
		liftPerMinute = if env.liftLevel > 0
			then UpgradeRules.LiftPerMinute(
				VisitorRules.LiftInterval(env.liftLevel),
				UpgradeRules.Effect(upgrades, "LiftCapacity"),
				tree.LiftCapacity or 0
			)
			else nil,
		ghostStaySeconds = nil,
		smallSpots = smallSpotsEnv(smallKinds, upgrades, tree),
	}
end

local sims: { [Player]: Sim } = {}
local anomalies: { [string]: number } = {}
local warned: { [string]: boolean } = {}
local timeScale = 1
local lastTickAt = os.clock() -- coffres v7 : heure du dernier pas (extrapolation des trajets, GetLiveVisitors)

local function countAnomaly(kind: string, player: Player, message: string)
	anomalies[kind] = (anomalies[kind] or 0) + 1
	local key = `{player.UserId}:{kind}`
	if not warned[key] then
		warned[key] = true
		warn(`[Visitor] Anomalie "{kind}" (joueur {player.UserId}) : {message}`)
	end
end

-- ===== Environnement de la station =====

-- Lot 2 : domaine (objets VALIDES seulement) et neige de chaque piste valide (copies).
local function domainOf(player: Player): (DomainState, { [number]: { number } })
	-- Listes du DOMAINE (copies), pas celles de la station (tests/integration/check_field_ownership.py).
	local domainSlopes: { AlphaTypes.DomainSlope } = {}
	local domainLifts: { AlphaTypes.DomainLift } = {}
	local snowById: { [number]: { number } } = {}
	for _, slope in SlopeService.GetValidSlopes(player) do
		table.insert(domainSlopes, {
			id = slope.id,
			points = slope.points,
			lengthMeters = slope.lengthMeters,
			difficulty = slope.difficulty,
		})
		snowById[slope.id] = slope.snow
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
	return { slopes = domainSlopes, lifts = domainLifts }, snowById
end

-- Arbre v2 (DEC-074, lot 1) : effets des compétences sur la station (nil = rien ne change). Les gestes des
-- signatures (levier, nocturne) sont ajoutés ensuite par applySignature.
local function treeEnv(player: Player, env: StationEnv)
	local tree = ProgressService.GetTreeTotals(player)
	local upgrades = UpgradeService.GetTotals(player)
	env.treeSatisfaction = if (tree.Satisfaction or 0) > 0 then tree.Satisfaction else nil
	-- Patience dans les files des remontées : arbre (REM) + Gare chauffée (pastille "LiftPatience" si elle existe).
	local liftPatience = (tree.LiftPatience or 0) + UpgradeRules.Effect(upgrades, "LiftPatience")
	env.liftPatience = if liftPatience > 0 then liftPatience else nil
	-- Capacité de TOUTES les remontées : le téléski l'a déjà dans liftPerMinute ; le télésiège ici.
	env.chairCapacityFactor = if (tree.LiftCapacity or 0) > 0 then 1 + tree.LiftCapacity else nil
	-- DEC-085 (spec §2.5) : usure = max(0,5 ; (1 − arbre) × (1 − largeur de la dameuse)) ; pastilles du joueur (clé
	-- "Groomer"), gardées même sans garage. nil = usure d'avant (aucun effet).
	local machine = GroomerRules.Machine(UpgradeService.GetLines(player, GroomerRules.UpgradeKey))
	local wearFactor = GroomerRules.WearFactor(tree.SnowWear, machine.wearCut)
	env.snowWearFactor = if wearFactor < 1 then wearFactor else nil
	env.snowFloor = if ProgressService.HasRule(player, "ArtificialSnow") then Economy.Snow.GroomedLabel else nil
	env.cafePriceFactor = if (tree.BarPrice or 0) > 0 then 1 + tree.BarPrice else nil
	env.sharedQueues = if ProgressService.HasRule(player, "SharedQueues") then true else nil
	if ProgressService.HasRule(player, "TerraceService") and env.cafeLevel > 0 then
		local terrace = EconomyProgression.Tree.SignatureRules.TerraceService
		env.cafeServeAtOnce = terrace.ServeAtOnce
		-- Chance de commander (2026-12-09) : base 45 + pastilles de la ligne Cafe/Terrace (buvette la plus ancienne,
		-- comme CrewService) + arbre BarShare, bornée à 100.
		local cafeId = UpgradeService.FirstOfKind(player, "Cafe")
		local cafeLines = if cafeId then UpgradeService.GetLines(player, UpgradeRules.KeyFor(cafeId)) else nil
		local cafeTarget = UpgradeRules.Target("Cafe")
		local terraceLine = if cafeTarget then UpgradeRules.Line(cafeTarget, "Terrace") else nil
		env.queueSales = {
			waitSeconds = terrace.QueueWaitSeconds,
			sharePoints = VisitorRules.TerraceSharePoints(
				terrace.BaseSharePoints,
				if cafeLines then cafeLines.Terrace or 0 else 0,
				if terraceLine then terraceLine.perStep else {},
				tree.BarShare or 0
			),
			priceCents = math.floor(VisitorRules.CafePrice(env.cafeLevel) * (1 + (tree.BarPrice or 0)) + 0.5),
			maxPerMinute = terrace.QueueSalesPerMinute,
		}
	end
end

-- Lu à chaque seconde réelle (quelques objets au plus) : aucun abonnement à maintenir, toujours à jour.
-- Valeurs suivantes : piste du téléski (nil sans piste valide), piste du télésiège (lot 2), domaine.
local function computeEnv(player: Player): (StationEnv, number?, number?, DomainState)
	local env = VisitorRules.EmptyEnv()
	env.open = StationService.IsOpen(player)
	-- 2026-12-08 : dameuse en route -> remontées à l'arrêt pendant le passage (VisitorRules, piste vidée).
	-- 2026-12-09 : sauf réglage Studio « remontées en marche » (MET_Debug GroomerNight, GroomerService.PausesLifts).
	env.liftsPaused = GroomerService.PausesLifts(player)
	local domain, snowById = domainOf(player)
	local slopeId: number? = nil
	local chairSlopeId: number? = nil
	local lines: AlphaTypes.DomainLines = if DomainRules.Enabled() then DomainRules.Lines(domain) else {}
	if lines.tbar or lines.chair then
		-- Lot 2 : une ligne par remontée en service, chacune avec SA piste (copie de sa neige).
		local tbar = lines.tbar
		if tbar then
			env.liftLevel = tbar.lift.level
			env.liftLengthMeters = tbar.lift.lengthMeters
			env.slopeLengthMeters = tbar.slope.lengthMeters
			env.snow = snowById[tbar.slope.id] or {}
			slopeId = tbar.slope.id
		end
		local chair = lines.chair
		if chair then
			chairSlopeId = chair.slope.id
			env.chair = {
				lengthMeters = chair.lift.lengthMeters,
				slopeLengthMeters = chair.slope.lengthMeters,
				-- Piste partagée avec le téléski : la même copie (une seule usure cumulée).
				snow = if chairSlopeId == slopeId then env.snow else snowById[chair.slope.id] or {},
			}
		end
	else
		-- Prototype (et ouverture forcée en Studio sans liaison) : téléski valide du niveau le plus haut.
		for _, lift in domain.lifts do
			if lift.kind == "TBar" and lift.level > env.liftLevel then
				env.liftLevel = lift.level
				env.liftLengthMeters = lift.lengthMeters
			end
		end
		-- Piste valide (prototype : une seule) ; plusieurs : la plus longue. Phase 3 : copie de sa neige.
		local mainId, slopeLength, snow = SlopeService.GetMainSlope(player)
		slopeId = mainId
		env.slopeLengthMeters = slopeLength
		env.snow = snow
	end
	if DomainRules.Enabled() then
		env.maxSimulated = DomainRules.MaxSimulated()
		-- Lot V1-G : + attractivité du Guide des Neiges (+0,05 par flocon de la note en cours au-delà de 2), « ajoutée à
		-- Attractiveness comme la 3e piste » (CONTENU_V1 §3.10) ; redescend si la note baisse.
		env.attract = DomainRules.Attractiveness(domain) + GuideService.GetAttractBonus(player)
		env.passPrice = DomainRules.PassPrice(DomainRules.OperatingLifts(domain))
	end
	-- DEC-064 : « Satisfaction+1 » des niveaux 3 et 4 du téléski (le niv. 2 garde la règle d'avant : rien ne change avant
	-- 25 min). Niveau du téléski de la ligne en service (ou du plus haut, au prototype).
	local tbarTarget = UpgradeRules.Target("TBar")
	env.liftSatisfaction = if tbarTarget and env.liftLevel >= 3
		then UpgradeRules.LevelBonus(tbarTarget, env.liftLevel, "Satisfaction", 3)
		else nil
	-- Phase 3 : beauté calculée par le serveur (BeautyService ; 0 pendant une quarantaine de reconstruction).
	env.stationBeauty = BeautyService.GetStation(player)
	env.cafeBeauty = BeautyService.GetPlace(player, "Cafe")
	-- DEC-087 : paliers de beauté par lieu (clients en plus sur 100, calculés par BeautyService ; nil : aucun palier).
	env.beautyTiers = BeautyService.GetTierPoints(player)
	-- Nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §6) : skieurs équipés tant que la station n'a pas de location.
	env.equippedBeforeRental = if NewStartLayout.IsOn() and EconomyNewStart.EquippedBeforeRental then true else nil
	-- Nouveau début, lot 4 (plan précis §4, NOUVEAU_DEBUT_ECONOMIE §1) : avant le téléski (accordé à la fin de la
	-- cinématique), la station ACCUEILLE déjà : arrivées, guichet, café ; les skieurs servis attendent à la gare aval et
	-- montent quand il tourne (VisitorRules, liftClosed). Réveil seulement, piste posée.
	if NewStartLayout.IsOn() and not env.open then
		local profile = PlayerDataService.GetProfile(player)
		local data = if profile then profile.Data :: any else nil
		if data and PadRules.IsActive(data.onboarding) and #data.station.slopes > 0 and #data.station.lifts == 0 then
			env.liftClosed = true
		end
	end
	-- Bâtiments : rien pendant une quarantaine de reconstruction (modèles absents).
	local smallKinds: { [string]: boolean } = {}
	if not ConstructionService.IsInMaintenance(player) then
		for _, record in ConstructionService.GetBuildings(player) or {} do
			if record.kind == "Rental" then
				env.rentalLevel = math.max(env.rentalLevel, record.level)
			elseif record.kind == "Cafe" then
				env.cafeLevel = math.max(env.cafeLevel, record.level)
			elseif (EconomyProgression.SmallSpots :: any)[record.kind] ~= nil then
				smallKinds[record.kind] = true -- B6 (§5.5) : un seul par genre (un doublon ne compte qu'une fois)
			end
		end
	end
	-- Refonte B2 : le client paie au guichet (mode guichet pour toutes les stations).
	-- Village de montagne (VillageService, DEC-062) : arrivées, commerces, poste de secours ; nil sans plaque.
	env.village = VillageService.GetEnv(player)
	-- Contenu V1, lot V1-2 : école de ski (élèves au tapis dès l'étape 1, cours à l'étape 3) ; nil sans école.
	env.school = V1Service.GetSchoolEnv(player)
	-- Lot V1-4 : hôtel ouvert (+ 4 % d'arrivées) ; nil sans hôtel.
	env.hotel = V1Service.GetHotelEnv(player)
	-- Lot V1-3 : bar d'altitude ouvert (achats au sommet du télésiège) ; nil sans bar.
	env.altBar = V1Service.GetAltBarEnv(player)
	env.counter = counterEnv(player, env, smallKinds)
	treeEnv(player, env)
	return env, slopeId, chairSlopeId, domain
end

-- Gestes des signatures de cette seconde (SignatureService.Tick) : +20 % sur toutes les remontées pendant l'Heure de
-- pointe, × 1,20 les arrivées pendant la nocturne.
local function applySignature(env: StationEnv, sig: SignatureService.TickResult)
	local counter = env.counter
	if sig.liftBonus > 0 then
		if counter and counter.liftPerMinute then
			counter.liftPerMinute *= 1 + sig.liftBonus
		end
		env.chairCapacityFactor = (env.chairCapacityFactor or 1) * (1 + sig.liftBonus)
	end
	if counter and sig.nightFactor > 1 then
		counter.arrivalFactor = sig.nightFactor
	end
end

-- ===== Profil : réputation, étoiles, objectifs =====

-- Courbe B (DEC-093, ARGENT §17 ; D11 : l'argent vient toujours des clients servis) : recette client × facteur de
-- recette du profil (renommée du palier × affluence × après-chalet : chaque skieur visible représente un groupe de
-- clients). Profil v17 : montant inchangé. Entier, arrondi en dessous, borné au plafond du solde.
-- Coffres v7 et soirs (DEC-101, DEC-105) : × CustomerSpend.Factor (radio, affiche, soir ; 1 drapeaux éteints). C'est
-- de la recette client (raison "Customer"), jamais une prime : BonusCap n'est pas touché, le taux d'arrivée non plus.
-- Accélération du 2026-12-12 soir (EconomyNewStart.SpendFactor, ×2) : le facteur est appliqué au CRÉDIT par
-- renownRevenue (CustomerSpend.Factor). Les montants AFFICHÉS qui sortent de la simulation (IncomePerMinute du HUD,
-- « +x € » du guichet, pièces des employés, petites ventes) sont multipliés par CE facteur seulement, comme l'était le
-- coup de pouce de l'ouverture (×2 dans counter.spendMultiplier) : l'affichage reste ce qu'il était avant ce soir
-- (radio, passes, affiche, soir et renommée n'y sont toujours pas, comme avant). Facteur 1 : montant inchangé.
local function shownCents(cents: number): number
	local factor = CustomerSpend.NewStartFactor()
	if factor == 1 or cents <= 0 then
		return cents
	end
	return math.floor(math.min(cents * factor, Limits.MaxCents))
end

-- DEC-172 / DEC-173 (lot 2) : × facteur des achats multiplicatifs (CustomerSpend.MultFactor ; 1 drapeau éteint : calcul
-- d'avant, MultRules.CustomerCredit). Les « +x € » affichés (shownCredit) le comptent aussi ; l'attribut IncomePerMinute
-- (HUD, référence de l'hôte VIP et du hors ligne, plafond Limits.MaxOfflineRefCents) reste AVANT lui (décision de
-- l'économie, EconomyMult.Items.IncomePerMinuteExcludesBonus) : l'interface le multiplie par l'attribut MultFactor.
local function renownRevenue(player: Player, cents: number): number
	return MultRules.CustomerCredit(
		cents,
		EconomyService.GetRenownFactor(player),
		CustomerSpend.Factor(player),
		CustomerSpend.MultFactor(player)
	)
end

-- « +x € » affichés au-dessus des comptoirs et des petits endroits : shownCents × achats multiplicatifs (lot 2).
local function shownCredit(player: Player, cents: number): number
	return MultRules.ApplyFactor(shownCents(cents), CustomerSpend.MultFactor(player))
end

local function publishAttributes(sim: Sim)
	local player = sim.player
	local state = sim.state
	player:SetAttribute(PATTR.Reputation, math.round(state.reputation * 10) / 10)
	player:SetAttribute(PATTR.Stars, state.stars)
	-- Retour sur sa station : pas de « 0 » avant le réchauffage (la 1re valeur lue par le HUD est le régime, affichée
	-- sans effet de hausse : UI/IncomeLineRules « First »).
	if not sim.warmPending then
		-- DEC-181 : la fenêtre glissante de 60 s tremble (±5 % d'un client à l'autre) : publiée lissée (monte tout de
		-- suite, ne redescend que lentement), pour qu'un achat ne semble jamais faire baisser les €/s.
		local now = os.clock()
		local raw = shownCents(VisitorRules.IncomePerMinute(state))
		local smoothed = VisitorRules.SmoothedIncome(sim.incomeShown, raw, now - (sim.incomeShownAt or now))
		sim.incomeShown, sim.incomeShownAt = smoothed, now
		player:SetAttribute(PATTR.IncomePerMinute, math.floor(smoothed))
	end
	player:SetAttribute(PATTR.VisitorCount, #state.visitors)
	-- Phase 3 : notes (affichage seulement, NoteRules ; aucun argent).
	local env = sim.env
	-- Lot 2 : sans ligne de téléski, la note lit la piste du télésiège.
	local chair = env.chair
	local noteChair = env.slopeLengthMeters <= 0 and chair ~= nil
	local input: NoteRules.NoteInput = {
		open = sim.running,
		slopeLengthMeters = if noteChair and chair then chair.slopeLengthMeters else env.slopeLengthMeters,
		snowQuality = SnowRules.Mean(if noteChair and chair then chair.snow else env.snow),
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
	-- Lot 2 : forfait domaine, attractivité, remontées en service (affichage seulement ; aucune autorité).
	local domain = sim.domain
	player:SetAttribute(PATTR.LiftPassPrice, env.passPrice or Economy.Prices.LiftPass)
	player:SetAttribute(PATTR.Attractiveness, math.round((env.attract or 1) * 100) / 100)
	player:SetAttribute(PATTR.OperatingLifts, if domain then DomainRules.OperatingLifts(domain) else 0)
	-- Refonte : débit d'arrivées et skieurs présents (affichage seulement).
	-- Arbre v2 : navette comprise (moyenne), × nocturne.
	local perMinute = if sim.running then VisitorRules.ArrivalsShown(env, state.stars, true) else 0
	-- Même débit SANS la nocturne : le message « Nouveau : x skieurs/min » ne suit que les vraies hausses.
	local baseline = if sim.running then VisitorRules.ArrivalsShown(env, state.stars, false) else 0
	player:SetAttribute(PATTR.ArrivalsPerMinute, perMinute)
	-- DEC-181 : les pièces « +x € » des skieurs (forfait, location, chocolat ; VisitorController) montrent la vraie somme,
	-- comme les « +x € » des comptoirs (shownCredit) : même facteur, affichage seulement.
	local coinFactor = CustomerSpend.NewStartFactor() * math.max(1, CustomerSpend.MultFactor(player))
	player:SetAttribute(PATTR.CoinFactor, math.floor(coinFactor * 1000 + 0.5) / 1000)
	-- DEC-181 : record de skieurs/min gardé dans la sauvegarde (Ma station ; pas pendant le réchauffage du retour).
	if sim.running and not sim.warmPending then
		local profile = PlayerDataService.GetProfile(player)
		local stats = if profile then profile.Data.stats else nil
		if stats then
			local tenths = math.floor(perMinute * 10 + 0.5)
			if tenths == tenths and tenths > (stats.bestArrivalsTenths or 0) and tenths < INT_MAX then
				stats.bestArrivalsTenths = tenths
			end
			player:SetAttribute(PATTR.SkiersPerMinuteBest, (stats.bestArrivalsTenths or 0) / 10)
		end
	end
	-- Garde « earnRate » d'EconomyService (§4 ter) : seuil du joueur à cette seconde, chaque facteur seulement s'il est
	-- vrai maintenant (Fête en cours, nocturne qui joue, Heure de pointe, car d'Émile acquis).
	local counter = env.counter
	-- Courbe B (profil v18 seulement) : seuil multiplié par le facteur de recette, boost jusqu'à ×5, R_ref transmis
	-- (largeCredit, borne MA5) ; nil pour un profil v17 : formule d'avant.
	local renownFactor = EconomyService.GetRenownFactor(player)
	local playerLevel = ProgressService.GetLevel(player) or 1
	-- Accélération du 12/12 soir : le facteur du nouveau début entre à part (newStartFactor), hors du budget des passes
	-- (permanentFactor, borné à Monetization.Budget.Permanent) ; R_ref le compte par CustomerSpend.Permanent.
	local permanentSpend = CustomerSpend.Permanent(player)
	-- DEC-172 / DEC-173 (lot 2) : facteur des achats dans la garde (nil drapeau éteint : formule d'avant) ; profil v17 :
	-- R_ref × achats transmis pour largeCredit (EconomyService, MultLargeCreditCents).
	local multFactor = CustomerSpend.MultFactor(player)
	local multInput = if multFactor > 1 then multFactor else nil
	local reference = if renownFactor
		then EconomyRules.RenownReferenceCents(playerLevel, renownFactor) * permanentSpend * (multInput or 1)
		elseif multInput then EconomyRules.MultReferenceCents(playerLevel, multInput) * permanentSpend
		else nil
	EconomyService.SetEarnRateThreshold(
		player,
		EconomyRules.EarnRateThresholdCents({
			level = playerLevel,
			treeShare = SkillTreeRules.PlayableShare(ProgressService.GetSkills(player)),
			spendMultiplier = BoostService.GetSpendMultiplier(player),
			night = counter ~= nil and (counter.arrivalFactor or 1) > 1,
			rush = SignatureService.IsLeverActive(player),
			bus = ProgressService.HasRule(player, "EmileBus"),
			renownFactor = renownFactor,
			permanentFactor = CustomerSpend.ShopPermanent(player),
			tempFactor = CustomerSpend.Temporary(player),
			newStartFactor = CustomerSpend.NewStartFactor(),
			multFactor = multInput,
		}),
		reference
	)
	player:SetAttribute(PATTR.SkiersPresent, if sim.running then VisitorRules.Present(state) else 0)
	-- DEC-087 : recette des paliers de beauté par lieu, centimes par minute (5 dernières minutes ; affichage seulement).
	local now = os.clock()
	for place, attribute in BEAUTY_EARN_ATTRIBUTES do
		local perMinute = BeautyRules.EarnPerMinute(sim.beautyEarn, place, now)
		if player:GetAttribute(attribute) ~= perMinute then
			player:SetAttribute(attribute, perMinute)
		end
	end
	-- V1-2 : élèves de la dernière minute (affichage des élèves au tapis, Controllers/SchoolController).
	player:SetAttribute(PATTR.SchoolStudents, if sim.running then VisitorRules.StudentsRecent(state) else 0)
	-- Arbre v2 (REM_SA) : attentes estimées des deux files (panneau « Télésiège 2 min · Téléski 5 min »).
	local waitTBar, waitChair = 0, 0
	if sim.running then
		waitTBar, waitChair = VisitorRules.QueueWaits(state, env)
	end
	player:SetAttribute(PATTR.LiftWaitTBar, waitTBar)
	player:SetAttribute(PATTR.LiftWaitChair, waitChair)
	-- U1 (DEC-108) : « file pleine » au téléski (aide « + capacité » du projecteur ; affichage seulement).
	local queueSince, queueFull = VisitorRules.QueueFullStep(
		sim.queueLongSince,
		-- Lot 4 : file d'avant l'ouverture du téléski : pas d'aide « + capacité ».
		if sim.running and env.liftClosed ~= true then #state.liftQueue else 0,
		now
	)
	sim.queueLongSince = queueSince
	if player:GetAttribute(PATTR.LiftQueueFull) ~= queueFull then
		player:SetAttribute(PATTR.LiftQueueFull, queueFull)
	end
	-- Correctif du 2026-12-09 : une hausse qui vient SEULEMENT de la nocturne (nuit qui tombe) n'est pas annoncée.
	if VisitorRules.ShouldAnnounceArrivals(sim.arrivalsBaseShown, baseline) then
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "Arrivals", perMinute = perMinute })
	end
	sim.arrivalsShown = perMinute
	sim.arrivalsBaseShown = baseline
end

-- Lot 2 : accroche des objectifs du domaine (conditions SlopeCount, SlopeColors, ChairOpen). Aucun objectif de la
-- Config ne les utilise encore : sans effet tant que le game-economy-designer n'en ajoute pas.
local function checkDomainObjectives(player: Player, domain: DomainState?)
	if domain == nil then
		return
	end
	-- V1-2 (CONTENU_V1 §3.1) : objectif « Trace une 3e piste depuis le télésiège » montré dès qu'un télésiège est posé
	-- (affichage seulement ; la prime passe par l'objectif "ThirdSlope", condition SlopeCount 3, ci-dessous).
	local chair = false
	for _, lift in domain.lifts do
		if lift.kind == "Chair" then
			chair = true
			break
		end
	end
	local goal = if ObjectiveService.IsCompleted(player, "ThirdSlope") then "Done" elseif chair then "Open" else ""
	if player:GetAttribute(PATTR.ThirdSlopeGoal) ~= goal then
		player:SetAttribute(PATTR.ThirdSlopeGoal, goal)
	end
	for _, spec in Economy.Objectives do
		if
			DomainRules.ObjectiveConditions[spec.condition]
			and not ObjectiveService.IsCompleted(player, spec.id)
			and DomainRules.ObjectiveMet(spec, domain)
		then
			ObjectiveService.Complete(player, spec.id)
		end
	end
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
	ProgressService.AwardFixed(player, "Star", gained)
	for _ = 1, gained * Economy.Reputation.GiftsPerStar do
		ConstructionService.GrantGift(player)
	end
	PlayerDataService.MarkDirty(player)
	print(`[Visitor] {player.UserId} atteint {stars} étoile(s)`)
end

-- ===== Pas de simulation =====

local function resetState(sim: Sim, data: PlayerData)
	-- QA M1 (2026-12-09) : les skieurs du car d'Émile encore à reprendre survivent à la remise à zéro.
	local debt = VisitorRules.ArrivalDebt(sim.state)
	sim.state = VisitorRules.NewState(data.reputation, data.stars)
	VisitorRules.SetArrivalDebt(sim.state, debt)
	sim.passes, sim.rentals, sim.cocoas = 0, 0, 0
	sim.totals = VisitorRules.NewReport()
end

local function accumulate(totals: StepReport, report: StepReport)
	for key, value in report :: any do
		if typeof(value) == "number" then
			(totals :: any)[key] += value
		end
	end
	-- B6 (§5.5) : ventes des petits endroits, par genre.
	for kind, count in report.smallSales do
		totals.smallSales[kind] = (totals.smallSales[kind] or 0) + count
	end
end

-- B6 (§5.5) : « +x € » au-dessus de chaque petit endroit qui a vendu (un message regroupé ; affichage seulement).
local function announceSmallSales(sim: Sim, report: StepReport)
	if next(report.smallSales) == nil then
		return
	end
	local sales: { [string]: number } = {}
	for kind, count in report.smallSales do
		sales[kind] = shownCredit(sim.player, count * VisitorRules.SmallSaleCents(sim.env, kind))
	end
	Net.FireClient(
		Network.Names.ProgressEvent,
		sim.player,
		{ kind = "SmallSales", sales = sales, cents = shownCredit(sim.player, report.smallCents) }
	)
end

-- Avance la station de `steps` pas simulés (timeScale en jeu ; MET_Debug "VisitorsStep" en Studio), puis écrit
-- le profil, crédite la recette en UNE fois, récompense paliers et objectifs. Renvoie le bilan (nil si arrêtée).
-- Joueurs dont la simulation est coupée par la nouvelle boucle du début (journal seulement ; clés faibles).
local handsOnCut: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function tickSim(sim: Sim, steps: number, realSecond: boolean?): StepReport?
	local player = sim.player
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local data = profile.Data
	local env, slopeId, chairSlopeId, domain = computeEnv(player)
	-- Arbre v2 : gestes des signatures (levier, cloche, nocturne) ; recharge suspendue station fermée.
	-- Nouvelle boucle du début, lot 2 (2026-12-17, Features.HandsOnStart éteint par défaut) : interrupteur allumé pour
	-- ce joueur, ses clients sont ceux du guichet à la main (Services/HandsOnService) ; la simulation de SA vallée est
	-- traitée comme une station fermée : état de SESSION vidé, aucune arrivée, aucune recette, aucune statistique.
	-- Rien de sauvegardé n'est touché (réputation, étoiles, compteurs restent tels quels) ; à l'extinction, la
	-- simulation repart d'une station vide, comme à une réouverture.
	local handsOn = FeatureGate.IsOn("HandsOnStart", player)
	if handsOnCut[player] ~= handsOn then
		handsOnCut[player] = handsOn
		if handsOn or sim.running then
			print(`[HandsOn] {player.UserId} : simulation des visiteurs {if handsOn then "coupée" else "rétablie"}`)
		end
	end
	local runnable = VisitorRules.CanRun(env) and not handsOn
	local sig = SignatureService.Tick(player, {
		open = runnable,
		maxQueue = VisitorRules.LongestLiftQueue(sim.state),
		debt = VisitorRules.ArrivalDebt(sim.state),
		groupRoom = VisitorRules.GroupRoom(sim.state),
	})
	-- QA m13 : dette de pire cas de la garde d'arrivée (changement de serveur rapide) : au moins le car entier.
	if sig.arrivalDebt > 0 then
		VisitorRules.SetArrivalDebt(sim.state, math.max(VisitorRules.ArrivalDebt(sim.state), sig.arrivalDebt))
	end
	applySignature(env, sig)
	sim.env = env
	sim.slopeId = slopeId
	sim.chairSlopeId = chairSlopeId
	sim.domain = domain
	checkDomainObjectives(player, domain)
	if not runnable then
		if sim.running or #sim.state.visitors > 0 then
			resetState(sim, data)
		end
		sim.running = false
		sim.padSkiersPending = nil -- v1.4 : station fermée, le client de la plaque ne vient pas (comme l'ouverture)
		-- Retour sur sa station : pas ouverte dans la fenêtre (reconstruction trop longue, station fermée) : rien.
		if sim.warmPending and not VisitorRules.ShouldWarmStart(1, os.time() - sim.startedAt) then
			sim.warmPending = nil
		end
		publishAttributes(sim)
		return nil
	end
	sim.running = true
	local state = sim.state
	-- Retour sur sa station (demande du créateur, 2026-12-12) : à la 1re seconde ouverte d'un profil qui revient, la
	-- station démarre peuplée comme en régime établi (VisitorRules.WarmStart : bilan jeté, AUCUN crédit ni statistique ;
	-- les gains hors ligne restent la seule compensation de l'absence). Une fois par session, avant tout le reste.
	if sim.warmPending then
		sim.warmPending = nil
		if VisitorRules.ShouldWarmStart(data.stats.skiersWelcomed, os.time() - sim.startedAt) then
			local started = os.clock()
			sim.warmPlaced = VisitorRules.WarmStart(state, env)
			print(
				`[Visitor] Retour de {player.UserId} : station peuplée ({sim.warmPlaced} skieurs simulés, `
					.. `{VisitorRules.Present(state)} présents, {Format.Money(VisitorRules.IncomePerMinute(state))}/min `
					.. `affichés, aucun crédit) en {math.floor((os.clock() - started) * 10000 + 0.5) / 10} ms`
			)
		end
	end
	local report: StepReport = VisitorRules.NewReport()
	-- U1 (ACCUEIL_10_MIN §3.5 point 2) : à l'ouverture (plaque OpenTBar achetée il y a moins d'une minute), 3 skieurs
	-- équipés déjà en route vers le guichet (6, 14 et 22 s). Une fois par session, à la 1re seconde ouverte.
	if not sim.openingChecked then
		local onboarding = (data :: any).onboarding
		-- Nouveau début (lot 1) : la navette de Welcome1 amène les skieurs de l'ouverture (Config/EconomyNewStart).
		-- Welcome1 peut venir après l'ouverture de la station : examiné à chaque seconde ouverte jusqu'à son achat.
		local newStart = NewStartLayout.IsOn()
		local boughtAt = if onboarding then onboarding.pads[WelcomeRules.OpeningPad(newStart)] else nil
		if not newStart or typeof(boughtAt) == "number" then
			sim.openingChecked = true
			-- QA m2 : achetée pendant CETTE session (création de la simulation) : pas rejoués à une reconnexion rapide.
			local fresh = WelcomeRules.OpeningFresh(
				if typeof(boughtAt) == "number" then boughtAt else nil,
				os.time(),
				sim.startedAt
			)
			if fresh then
				report.arrivals += VisitorRules.AddOpeningSkiers(state, WelcomeRules.OpeningSkiersFor(newStart))
			end
		end
	end
	-- ACCUEIL_10_MIN v1.4 (§14) : client(s) envoyé(s) par l'achat de Welcome3 (SendPadSkiers), équipés, hors du motif
	-- « 1 sur 2 sans matériel » ; une seule fois (la file est vidée ici).
	local padSkiers = sim.padSkiersPending
	if padSkiers ~= nil then
		sim.padSkiersPending = nil
		report.arrivals += VisitorRules.AddOpeningSkiers(state, padSkiers)
	end
	-- ACC_SB : le car d'Émile arrive (30 skieurs REGROUPÉS : repris sur les arrivées suivantes, 0 en moyenne).
	if sig.busSkiers > 0 then
		local accepted = VisitorRules.AddGroup(state, sig.busSkiers, "EmileBus", true)
		if accepted > 0 then
			table.insert(report.groups, { count = accepted, vehicle = "EmileBus" })
		end
	end
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	accumulate(sim.totals, report)
	-- 1. État du profil (réputation, paliers, statistiques), AVANT tout mouvement d'argent.
	data.reputation = state.reputation
	data.stars = math.max(data.stars, state.stars)
	local stats = data.stats
	stats.skiersWelcomed = math.min(INT_MAX, stats.skiersWelcomed + report.arrivals)
	if report.arrivals > 0 then
		player:SetAttribute(PATTR.SkiersWelcomed, stats.skiersWelcomed) -- DEC-181 : statistique de Ma station
	end
	stats.chocolatesServed = math.min(INT_MAX, stats.chocolatesServed + report.cocoas) -- 2es tasses comprises
	-- Lot G1 (DEC-089) : arrivées (de nuit, pendant une Fête), chocolats, locations, élèves, achats au village comptés
	-- pour les quêtes et les visiteurs légendaires (Services/PlayEvents ; aucune quête tant que le drapeau est éteint).
	PlayEvents.FromVisitorReport(player, report)
	-- Phase 3 : usure de la neige sauvegardée (une par descente terminée), avant tout mouvement d'argent.
	-- Lot 2 : descentes du télésiège sur SA piste ; même piste que le téléski : une seule usure cumulée.
	local tbarDescents = report.descents - report.chairDescents
	if chairSlopeId ~= nil and chairSlopeId == slopeId then
		tbarDescents = report.descents
	elseif chairSlopeId ~= nil and report.chairDescents > 0 then
		SlopeService.ApplyWear(player, chairSlopeId, report.chairDescents, env.snowWearFactor, env.snowFloor)
	end
	if tbarDescents > 0 and slopeId ~= nil then
		SlopeService.ApplyWear(player, slopeId, tbarDescents, env.snowWearFactor, env.snowFloor)
	end
	sim.passes += report.passes
	sim.rentals += report.rentals
	sim.cocoas += report.cocoas
	-- DEC-087 : recette des paliers de beauté (affichage « ≈ +x €/min », déjà comprise dans report.earned).
	BeautyRules.EarnAdd(sim.beautyEarn, report.beautyCents, os.clock())
	-- 2. Recettes des clients : un seul crédit pour la seconde (courbe B : × facteur de recette, renownRevenue).
	-- DEC-107 G : recettes par type de bâtiment (mesure seulement) : répartition annoncée AVANT le crédit, appliquée au
	-- montant réellement crédité (écrêtage au plafond compris ; relecture QA AN-02, m1).
	local earned = renownRevenue(player, report.earned)
	if
		earned > 0
		and not TelemetryService.WithCustomerNote(
			player,
			{ parts = AnalyticsRules.ReportParts(report :: any) },
			function()
				return EconomyService.Credit(player, earned, "Customer")
			end
		)
	then
		countAnomaly("creditRefused", player, `recette de {Format.Money(earned)} refusée (plafond ?)`)
	elseif earned > 0 then
		BoostService.NotePartyCredit(player, earned, CustomerSpend.PartyShare)
	end
	-- DEC-085 (spec §8.1, « mesurer d'abord ») : recette perdue pendant un damage (remontées arrêtées), mesure seule.
	if realSecond == true then
		local record = GroomerRules.LossTick(
			sim.groomLoss,
			env.liftsPaused == true,
			report.earned,
			report.lost + report.counterLeft,
			DayCycleRules.CycleSeconds()
		)
		if record then
			print(
				`[Groomer] Mesure §8.1 de {player.UserId} : {record.pausedSeconds} s de remontées arrêtées (fenêtre `
					.. `{record.seconds} s), recette {Format.Money(record.earned)} pour {Format.Money(record.expected)} `
					.. `attendus : perte {Format.Money(record.loss)}, {math.floor(record.share * 1000 + 0.5) / 10} % `
					.. `d'un cycle, {record.lost} client(s) reparti(s)`
			)
		end
	end
	-- Refonte : XP des clients servis par les employés, paliers de recettes, départs du guichet.
	if report.servedStaff > 0 then
		ProgressService.AwardFixed(player, "ClientStaff", report.servedStaff)
	end
	-- Pièce discrète depuis le comptoir (REFONTE_UI §6 bis) : un seul message regroupé par passage (≈ 1 par seconde).
	if report.staffCents > 0 then
		Net.FireClient(Network.Names.ProgressEvent, player, {
			kind = "Coin",
			post = "Tickets",
			cents = shownCredit(player, report.staffCents),
			count = report.servedStaff,
		})
	end
	if report.earned > 0 then
		ProgressService.Refresh(player)
	end
	announceSmallSales(sim, report)
	-- Arbre v2 : groupes arrivés (navette, cars) : « +6 skieurs ! » et véhicule (affichage seulement).
	for _, group in report.groups do
		Net.FireClient(
			Network.Names.ProgressEvent,
			player,
			{ kind = "Group", count = group.count, vehicle = group.vehicle }
		)
		VisitorService.GroupArrived:Fire(player, group.vehicle)
	end
	if report.counterLeft > 0 and os.clock() - sim.leftAt >= 5 then
		sim.leftAt = os.clock()
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "Left", post = "Tickets" })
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
		local index = ValleyService.FindViewValleyAt(root.Position) -- gabarit + replat et rampe du sommet (SUM-02)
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
	lastTickAt = os.clock()
	for player, sim in sims do
		local ok, err = pcall(tickSim, sim, timeScale, true)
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
		arrivalsShown = 0,
		arrivalsBaseShown = 0,
		startedAt = os.time(),
		-- Retour sur sa station : profil qui a déjà accueilli des skieurs (nouveau profil : vide, comme avant).
		warmPending = if VisitorRules.ShouldWarmStart(data.stats.skiersWelcomed, 0) then true else nil,
		padSkiersSent = {},
		leftAt = 0,
		groomLoss = GroomerRules.NewLossMeter(),
		beautyEarn = BeautyRules.NewEarnWindow(BEAUTY_EARN_BUCKETS, BEAUTY_EARN_BUCKET_SECONDS),
	}
	-- QA M1 : dette du car d'Émile gardée au départ (quitter et revenir ne l'efface plus).
	VisitorRules.SetArrivalDebt(sim.state, SignatureService.TakeCarriedDebt(player))
	sims[player] = sim
	player:SetAttribute(PATTR.SkiersWelcomed, data.stats.skiersWelcomed) -- DEC-181 : statistique de Ma station
	checkObjectives(player, data)
	publishAttributes(sim)
end

local function onPlayerRemoving(player: Player)
	playerServeRate[player] = nil
	sims[player] = nil
end

-- ===== API publique =====

-- DEC-162 (diagnostic) : plaques achetées pendant cette session -> secondes depuis la création de la simulation.
local function padSecondsOf(data: PlayerData, startedAt: number): { [string]: number }
	local out: { [string]: number } = {}
	local onboarding = (data :: any).onboarding
	local pads = if typeof(onboarding) == "table" then onboarding.pads else nil
	if typeof(pads) ~= "table" then
		return out
	end
	for id, boughtAt in pads do
		if typeof(id) == "string" and typeof(boughtAt) == "number" and boughtAt >= startedAt then
			out[id] = boughtAt - startedAt
		end
	end
	return out
end

-- DEC-181 : débit d'encaissement du joueur (clients/min) annoncé par CounterService ; nombre invalide ou <= 0 : efface.
function VisitorService.SetPlayerServeRate(player: Player, perMinute: number)
	playerServeRate[player] = if perMinute == perMinute
			and perMinute > 0
			and perMinute < math.huge
		then perMinute
		else nil
end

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
	local multInfo = EconomyService.GetMultInfo(player)
	return {
		running = sim.running,
		warmPlaced = sim.warmPlaced, -- retour sur sa station : skieurs simulés posés au réchauffage (nil : aucun)
		timeScale = timeScale,
		tick = state.tick,
		env = table.clone(sim.env),
		visitors = #state.visitors,
		stages = stages,
		liftQueue = #state.liftQueue,
		chairQueue = #state.chairQueue, -- lot 2
		slopeId = sim.slopeId,
		chairSlopeId = sim.chairSlopeId,
		attractiveness = sim.env.attract or 1,
		passPrice = sim.env.passPrice or Economy.Prices.LiftPass,
		maxSimulated = sim.env.maxSimulated or Economy.Visitors.MaxSimulated,
		rentalQueue = #state.rentalQueue,
		cafeQueue = #state.cafeQueue,
		arrivals = state.arrivals,
		reputation = math.round(state.reputation * 100) / 100,
		stars = state.stars,
		incomePerMinute = income,
		-- Accélération du 12/12 soir : facteur du nouveau début, facteur total de la recette client (crédit) et valeur
		-- publiée dans l'attribut IncomePerMinute (HUD, = incomePerMinute × spendFactor).
		spendFactor = CustomerSpend.NewStartFactor(),
		customerFactor = CustomerSpend.Factor(player),
		-- DEC-172 / DEC-173 (lot 2) : facteur des achats multiplicatifs (1 drapeau éteint), palier (nil éteint) ; le crédit
		-- client = recette × customerFactor × multFactor. incomeShown reste AVANT le bonus (attribut IncomePerMinute).
		multFactor = CustomerSpend.MultFactor(player),
		multTier = if multInfo then multInfo.tier else nil,
		multOwned = if multInfo then multInfo.owned else nil,
		incomeShown = shownCents(income),
		incomeText = `{Format.Money(income)}/min simulée`,
		skiersWelcomed = profile.Data.stats.skiersWelcomed,
		chocolatesServed = profile.Data.stats.chocolatesServed,
		giftsPending = profile.Data.giftsPending,
		cents = profile.Data.cents,
		totals = table.clone(sim.totals),
		groomLoss = VisitorService.GetGroomLoss(player), -- DEC-085 (§8.1)
		-- DEC-162 : coup de pouce de l'ouverture (facteur, niveau de l'arche, multiplicateur appliqué aux clients) et
		-- secondes entre la création de la simulation (début de session) et l'achat de chaque plaque de CETTE session.
		welcome = BoostService.GetWelcomeDebug(player),
		counterSpend = if sim.env.counter then sim.env.counter.spendMultiplier else 1,
		padSeconds = padSecondsOf(profile.Data, sim.startedAt),
		-- DEC-163 : part automatique (nil = éteinte), plafond de la file avant Léa, file du guichet, part déjà versée par
		-- le 1er client et reste qu'il versera au service (sans extras), totaux de la simulation (centimes, clients).
		auto = {
			share = if sim.env.counter then sim.env.counter.autoShare else nil,
			queueCap = if sim.env.counter then sim.env.counter.queueCap else nil,
			pauseAt = if sim.env.counter then sim.env.counter.pauseAt else nil,
			ticketQueue = #state.ticketQueue,
			frontAutoPaid = if state.ticketQueue[1] then state.ticketQueue[1].autoPaid or 0 else nil,
			frontRest = if state.ticketQueue[1]
				then math.max(
					0,
					VisitorRules.TicketPrice(sim.env, state.ticketQueue[1].needsRental)
						- (state.ticketQueue[1].autoPaid or 0)
				)
				else nil,
			autoCents = sim.totals.autoCents or 0,
			autoLeft = sim.totals.autoLeft or 0,
			servedStaff = sim.totals.servedStaff,
			counterLeft = sim.totals.counterLeft,
		},
	}
end

-- DEC-085 (spec §8.1) : mesure de la recette perdue pendant les damages de cette session (MET_Debug "Groomer" et
-- "Visitors") : dernière fenêtre terminée, fenêtre en cours, nombre de fenêtres et perte cumulée (centimes).
function VisitorService.GetGroomLoss(player: Player): { [string]: any }?
	local sim = sims[player]
	if sim == nil then
		return nil
	end
	local meter = sim.groomLoss
	return {
		last = if meter.last then table.clone(meter.last) else nil,
		active = if meter.active then table.clone(meter.active) else nil,
		count = meter.count,
		totalLoss = meter.totalLoss,
		baselineSeconds = meter.filled,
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

-- Grand chalet (SummitService, soirée au salon, DEC-059) : réputation portée à `target` (bornée 0..100) si c'est une
-- HAUSSE ; jamais de baisse. Les paliers atteints, cadeaux et objectifs suivent, comme une hausse de la simulation.
-- false si la simulation du joueur n'existe pas (profil non chargé ou vallée non occupée) ou si rien ne monte.
function VisitorService.RaiseReputation(player: Player, target: number): boolean
	local sim = sims[player]
	local profile = PlayerDataService.GetProfile(player)
	if sim == nil or profile == nil or typeof(target) ~= "number" or target ~= target then
		return false
	end
	local data = profile.Data
	local reputation = VisitorRules.ClampReputation(target)
	if reputation <= data.reputation then
		return false
	end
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

-- Relecture QA m10 : MET_Debug "Welcomed" (Studio ET store _DEV ou en mémoire : PlayerDataService.CanResetProfile) :
-- fixe stats.skiersWelcomed (entier 0..INT_MAX) pour tester les plaques « N-ième client » (niveaux du village, 15 000 à
-- 65 000) sans des heures de Play. Ce service reste le seul écrivain du champ ; aucun argent, aucune XP, aucun objectif
-- évalué ici (VillageService relit le compteur à la seconde suivante). Synchrone. false si refusé.
function VisitorService.SetWelcomedForDebug(player: Player, count: unknown): boolean
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or not IS_STUDIO or not PlayerDataService.CanResetProfile() then
		return false
	end
	if typeof(count) ~= "number" or count ~= count or count ~= math.floor(count) then
		return false
	end
	if count < 0 or count > INT_MAX then
		return false
	end
	profile.Data.stats.skiersWelcomed = count
	PlayerDataService.MarkDirty(player)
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
	player:SetAttribute(PATTR.SkiersWelcomed, 0)
	local sim = sims[player]
	if sim then
		resetState(sim, data)
		sim.running = false
		sim.env = VisitorRules.EmptyEnv()
		sim.packet = nil
		sim.padSkiersSent = {} -- v1.4 : profil remis à zéro (Studio) : Welcome3 rachetable, son client renvoyé
		sim.padSkiersPending = nil
		sim.incomeShown = nil -- DEC-181 : pas de lissage depuis l ancien profil
		sim.warmPending = nil -- profil remis à zéro : la station ne sera plus peuplée au réveil (nouveau profil)
		publishAttributes(sim)
	else
		player:SetAttribute(PATTR.Reputation, data.reputation)
		player:SetAttribute(PATTR.Stars, 0)
	end
	PlayerDataService.MarkDirty(player)
	return true
end

-- Lot 2 : domaine calculé à la dernière seconde (objets valides), nil avant la première seconde.
function VisitorService.GetDomain(player: Player): DomainState?
	local sim = sims[player]
	return if sim then sim.domain else nil
end

-- Refonte B2 : le JOUEUR encaisse le 1er client de la file du guichet (CounterService a vérifié la vallée et la
-- distance au tapis). Crédit "Customer" immédiat du prix calculé par le serveur (× Fête). nil si personne n'attend.
-- DEC-163 : avec la part automatique, seul le reste est versé ici (et renvoyé) ; la part l'a été à l'arrivée.
function VisitorService.ServeTicket(player: Player): number?
	local sim = sims[player]
	if sim == nil or not sim.running then
		return nil
	end
	local report = VisitorRules.NewReport()
	local paid = VisitorRules.ServeTicket(sim.state, sim.env, report)
	if paid == nil then
		return nil
	end
	accumulate(sim.totals, report)
	sim.passes += report.passes
	sim.rentals += report.rentals
	BeautyRules.EarnAdd(sim.beautyEarn, report.beautyCents, os.clock()) -- DEC-087 (affichage)
	local cashed = renownRevenue(player, paid)
	if
		cashed > 0
		and not TelemetryService.WithCustomerNote(player, { sku = "Customer:ServedByHand" }, function() -- DEC-107 G
			return EconomyService.Credit(player, cashed, "Customer")
		end)
	then
		countAnomaly("creditRefused", player, `encaissement de {Format.Money(cashed)} refusé (plafond ?)`)
	elseif cashed > 0 then
		BoostService.NotePartyCredit(player, cashed, CustomerSpend.PartyShare)
	end
	announceSmallSales(sim, report)
	publishAttributes(sim)
	return shownCredit(player, paid) -- « +x € » (CounterService) : × nouveau début (comme le HUD) × achats (lot 2)
end

-- ACCUEIL_10_MIN v1.4 (§14) : appelé par PadService APRÈS un achat validé par le serveur (aucune entrée client ici).
-- Accueil en cours seulement (WelcomeService ; l'achat d'une plaque du Réveil garantit déjà la phase « Réveil »), une
-- fois par plaque et par session (le profil refuse de toute façon un 2e achat : plaque « Owned »). Rien au chargement.
function VisitorService.SendPadSkiers(player: Player, padId: string): number
	local sim = sims[player]
	if sim == nil then
		return 0
	end
	local newStart = NewStartLayout.IsOn()
	local welcoming = not WelcomeService.IsOver(player)
	if newStart and not welcoming then
		-- Lot 4 : la cinématique (fin de l'accueil) arrive vers 2:08 ; Welcome3 (vers 2:40) envoie quand même son client
		-- pendant le Réveil (NOUVEAU_DEBUT_ECONOMIE §2, simulation).
		local profile = PlayerDataService.GetProfile(player)
		welcoming = profile ~= nil and PadRules.IsActive((profile.Data :: any).onboarding)
	end
	local seconds = WelcomeRules.PadSkiersFor(padId, welcoming, sim.padSkiersSent[padId] == true, newStart)
	if seconds == nil then
		return 0
	end
	sim.padSkiersSent[padId] = true
	local pending = if sim.padSkiersPending then table.clone(sim.padSkiersPending) else {}
	for _, value in seconds do
		table.insert(pending, value)
	end
	sim.padSkiersPending = pending
	return #seconds
end

-- U1 (DEC-110 n° 6) : navette « waouh », appelée par EarlyMomentService seulement (aucune entrée client). `count`
-- clients RÉELS (non empruntés : ils s'ajoutent aux arrivées et paient normalement, D11) mis en attente de groupe,
-- livrés au pas suivant ; véhicule animé par SkillVisualService (GroupArrived) s'il est posé. Tout ou rien : station
-- ouverte, guichet en mode employés (pauseAt et queueCap nil : Léa embauchée, accueil fini) et place pour le groupe ENTIER, sinon 0
-- (l'appelant réessaie plus tard). Pas d'événement « Group » : l'appelant envoie « ShuttleWow ». Renvoie le nombre accepté.
function VisitorService.LaunchWowShuttle(player: Player, count: number, vehicle: string): number
	local sim = sims[player]
	if sim == nil or not sim.running or typeof(count) ~= "number" or count ~= count or count < 1 then
		return 0
	end
	local counter = sim.env.counter
	if counter == nil or counter.pauseAt ~= nil or counter.queueCap ~= nil then
		return 0 -- DEC-163 : queueCap = avant Léa (part automatique), comme pauseAt
	end
	local wanted = math.floor(count)
	if VisitorRules.GroupRoom(sim.state) < wanted then
		return 0
	end
	local accepted = VisitorRules.AddGroup(sim.state, wanted, vehicle, false)
	if accepted > 0 then
		VisitorService.GroupArrived:Fire(player, vehicle)
	end
	return accepted
end

function VisitorService.GetCounterView(player: Player): CounterView?
	local sim = sims[player]
	local counter = if sim then sim.env.counter else nil
	if sim == nil or counter == nil then
		return nil
	end
	local queue = if sim.running then sim.state.ticketQueue else {}
	local front = queue[1]
	local crew = CrewService.GetCrew(player) or {}
	return {
		queue = #queue,
		frontWait = if front then front.counterWait or 0 else nil,
		-- DEC-163 : ce que le service rapporte encore (part automatique déjà versée à l'arrivée).
		frontPrice = if front
			then math.max(0, VisitorRules.TicketPrice(sim.env, front.needsRental) - (front.autoPaid or 0))
			else 0,
		frontWant = if front == nil then "" elseif front.needsRental then "Pack" else "Pass",
		patience = counter.patienceSeconds,
		staffCount = CrewRules.StaffCount(crew.Tickets),
	}
end

-- Coffres v7 (VisitorHitService) : visiteurs de la station de `owner` tels qu'envoyés aux clients, accélération et
-- secondes depuis le dernier pas. Lecture seule (liste neuve) ; nil si la station est fermée ou absente.
function VisitorService.GetLiveVisitors(owner: Player): ({ VisitorTypes.SnapshotVisitor }?, number, number)
	local sim = sims[owner]
	if sim == nil or not sim.running then
		return nil, 0, 0
	end
	return VisitorRules.SnapshotVisitors(sim.state, sim.env), timeScale, os.clock() - lastTickAt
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
