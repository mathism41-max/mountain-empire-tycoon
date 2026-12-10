--!strict
-- PlayEvents : point d'entrée UNIQUE des 26 événements de jeu comptés par le serveur (quêtes, demandes des visiteurs légendaires), émis par les services qui valident déjà l'action (lot G1, DEC-089). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/gemini/PLAN_INTEGRATION_V2.md §5, docs/narrative/QUETES_V2.md §6 point 4) :
-- - Seul le SERVEUR émet : aucune Remote n'atteint ce module ; chaque émission suit une action déjà validée et payée
--   (arrivée comptée, vente, passage de dameuse, achat de plaque…). Montant : entier > 0, sinon ignoré.
-- - Tant que ni Config/Features.Quests ni Config/Features.Legends n'est EFFECTIF (Utilities/LiveChecks.Enabled :
--   drapeau allumé ET Config non provisoire), AUCUNE quête n'existe : les événements sont seulement comptés (diagnostic
--   MET_Debug "PlayEvents") et le signal Fired n'est jamais déclenché. Aucune donnée du profil n'est lue ni écrite,
--   sauf en lecture pour la nuit / la Fête / la neige (aucune écriture ici, jamais).
-- - Garde-fous de QUETES_V2 (« Ce que le serveur compte ») : décoration comptée seulement si elle est encore en place
--   Config/Quests.DecorHoldSeconds après sa pose (boucle poser / démolir sans effet) ; passage de dameuse compté
--   seulement s'il a fait monter la neige ; plaque comptée seulement si elle était payante ; argent "Customer" seulement.
-- - Aucune dépendance vers les services qui émettent (pas de cycle) : PlayerDataService, DayCycleService et
--   EconomyService seulement au chargement ; GuideService lu à l'exécution de Start.
--
-- API publique (serveur) :
--   PlayEvents.Fired : Signal<(Player, QuestEvent, number)>   -- seulement si IsActive() ; écouteurs : QuestService (G5),
--                                                              -- LegendService (visiteurs légendaires)
--   PlayEvents.IsActive(): boolean
--   PlayEvents.Emit(player, event, amount?)                    -- amount entier > 0 (défaut 1)
--   PlayEvents.FromVisitorReport(player, report)               -- VisitorService, une fois par pas de simulation
--   PlayEvents.GroomPass(player, slopeId)                      -- GroomerService : passage qui a fait monter la neige
--   PlayEvents.DecorPlaced(player, objectId)                   -- ConstructionService : décoration neuve posée
--   PlayEvents.PadBought(player, cost, counted)                -- PadService : plaque achetée par PadBuy
--   PlayEvents.UpgradeBought(player, groomer, counted)         -- UpgradeService : pastille, niveau, apparence
--   (lot G5, QA G1 M1 : `counted` = faux pour un achat REMBOURSABLE qui n'a fait monter aucun record : racheté après
--   une démolition remboursée, il ne compte pour aucune quête ; DecorPlaced : QJ06 écartée, Config/Quests.Disabled)
--   PlayEvents.GetCounts(): { [string]: number }               -- diagnostic (émissions depuis le démarrage)
--   PlayEvents.SetActiveForDebug(on): boolean                  -- Studio seulement (tests du lot G5)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local LiveChecks = require(Shared.Utilities.LiveChecks)
local Quest = require(Shared.Types.Quest)
local Quests = require(Shared.Config.Quests)
local Signal = require(Shared.Utilities.Signal)
local SnowRules = require(Shared.Utilities.SnowRules)
local VisitorTypes = require(Shared.Types.Visitor)

local DayCycleService = require(script.Parent.DayCycleService)
local EconomyService = require(script.Parent.EconomyService)
local PlayerDataService = require(script.Parent.PlayerDataService)

type QuestEvent = Quest.QuestEvent

local PlayEvents = {}

PlayEvents.Fired = Signal.new() :: Signal.Signal<Player, QuestEvent, number>

local active = false
local counts: { [string]: number } = {}

function PlayEvents.IsActive(): boolean
	return active
end

-- Émet `event` pour `player` (montant entier > 0, défaut 1). Synchrone, ne yield jamais, ne lève jamais d'erreur.
function PlayEvents.Emit(player: Player, event: QuestEvent, amount: number?)
	local n = if amount == nil then 1 else amount
	if
		Quest.Events[event] ~= true
		or typeof(n) ~= "number"
		or n ~= n
		or n < 1
		or n ~= math.floor(n)
		or n == math.huge
	then
		return
	end
	counts[event] = (counts[event] or 0) + n
	if active then
		PlayEvents.Fired:Fire(player, event, n)
	end
end

-- Bilan d'un pas de simulation (VisitorService, après l'écriture des statistiques) : arrivées (de nuit, pendant une
-- Fête), chocolats, locations, élèves, achats au village.
function PlayEvents.FromVisitorReport(player: Player, report: VisitorTypes.StepReport)
	if report.arrivals > 0 then
		PlayEvents.Emit(player, "SkierWelcomed", report.arrivals)
		if DayCycleService.IsNight() then
			PlayEvents.Emit(player, "NightSkierWelcomed", report.arrivals)
		end
		local profile = PlayerDataService.GetProfile(player)
		local partyEndsAt = if profile then profile.Data.boosts.partyEndsAt else 0
		if typeof(partyEndsAt) == "number" and partyEndsAt > os.time() then
			PlayEvents.Emit(player, "PartySkierWelcomed", report.arrivals)
		end
	end
	if report.cocoas > 0 then
		PlayEvents.Emit(player, "ChocolateServed", report.cocoas)
	end
	if report.rentals > 0 then
		PlayEvents.Emit(player, "RentalServed", report.rentals)
	end
	if (report.students or 0) > 0 then
		PlayEvents.Emit(player, "SchoolPupil", report.students)
	end
	local sales = 0
	for _, count in report.villageSales or {} do
		sales += count
	end
	if sales > 0 then
		PlayEvents.Emit(player, "VillageSale", sales)
	end
end

-- Passage de dameuse terminé qui a fait monter la neige de la piste `slopeId` (GroomerService) ; « à la perfection »
-- si la neige moyenne de la piste atteint Config/Quests.PerfectGroomSnow.
function PlayEvents.GroomPass(player: Player, slopeId: number)
	PlayEvents.Emit(player, "GroomPassDone")
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	for _, slope in profile.Data.station.slopes do
		if slope.id == slopeId then
			if slope.snow and SnowRules.Mean(slope.snow) >= Quests.PerfectGroomSnow then
				PlayEvents.Emit(player, "PerfectGroom")
			end
			return
		end
	end
end

-- Décoration NEUVE posée (ConstructionService ; jamais une décoration sortie du coffre de la cabane) : comptée si elle
-- est encore dans la station du joueur Config/Quests.DecorHoldSeconds plus tard.
function PlayEvents.DecorPlaced(player: Player, objectId: number)
	task.delay(Quests.DecorHoldSeconds, function()
		if player.Parent ~= Players then
			return
		end
		local profile = PlayerDataService.GetProfile(player)
		if profile == nil then
			return
		end
		for _, building in profile.Data.station.buildings do
			if building.id == objectId then
				PlayEvents.Emit(player, "DecorPlaced")
				return
			end
		end
	end)
end

-- Plaque achetée par PadBuy (PadService) : comptée seulement si elle était payante ET `counted` (QA G1 M1).
function PlayEvents.PadBought(player: Player, cost: number?, counted: boolean)
	if typeof(cost) == "number" and cost > 0 and counted == true then
		PlayEvents.Emit(player, "PadBought")
	end
end

-- Pastille, niveau ou apparence achetés (UpgradeService) ; `groomer` : pastille du garage (dameuse améliorable) ;
-- `counted` faux (QA G1 M1) : achat remboursable sans nouveau record, ignoré.
function PlayEvents.UpgradeBought(player: Player, groomer: boolean, counted: boolean)
	if counted ~= true then
		return
	end
	PlayEvents.Emit(player, "UpgradeBought")
	if groomer then
		PlayEvents.Emit(player, "GroomerUpgradeBought")
	end
end

function PlayEvents.GetCounts(): { [string]: number }
	return table.clone(counts)
end

-- Studio SEULEMENT : force l'état actif (tests du lot G5 avant que la Config soit définitive). Refusé ailleurs.
function PlayEvents.SetActiveForDebug(on: boolean): boolean
	if not RunService:IsStudio() then
		return false
	end
	active = on == true
	return true
end

function PlayEvents.Init()
	active = LiveChecks.Enabled("Quests") or LiveChecks.Enabled("Legends")
end

function PlayEvents.Start()
	-- Argent des clients (raison "Customer" seulement : ni prime, ni remboursement, ni debug).
	EconomyService.BalanceChanged:Connect(function(player: Player, _: number, delta: number, reason: string)
		if reason == "Customer" and delta > 0 then
			PlayEvents.Emit(player, "CustomerCents", delta)
		end
	end)
	-- Fin d'une visite du Guide des Neiges, quelle que soit la note (require à l'exécution : aucun cycle).
	local GuideService = require(script.Parent.GuideService) :: any
	GuideService.Noted:Connect(function(player: Player)
		PlayEvents.Emit(player, "GuideVisitDone")
	end)
end

return PlayEvents
