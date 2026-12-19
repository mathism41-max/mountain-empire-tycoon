--!strict
-- QuestService : quêtes du jour et de la semaine (lot G5, DEC-089, DEC-090, DEC-118 L) : tirage à minuit UTC et le lundi 00:00 UTC, progression par les événements du serveur (Services/PlayEvents), récupération (Remote QuestCollect) et récupération AUTOMATIQUE des quêtes finies au changement de période. ÉTEINT tant que Utilities/LiveChecks.Enabled("Quests") est faux. Propriétaire : lead-luau-developer.
--
-- Règles PURES : Utilities/QuestRules ; catalogue : Config/Quests ; récompenses : Config/EconomyShop.Quests ; contrats :
-- Types/Quest, Types/ClientContract (attributs Quests, QuestsResetAt, QuestsWeekResetAt ; ActionResult QuestCollect ;
-- Notice "QuestsCollected" ; ProgressEvent "QuestDone" / "QuestsDrawn"). Logique reprise de la version Gemini relue
-- (QueteService, docs/gemini/TOUS_LES_SCRIPTS_V2.txt fichier 5/7) avec les 7 adaptations de PLAN_INTEGRATION_V2 §5.
--
-- Garanties (skill roblox-security-review ; relecture QA du lot G1) :
-- - ÉTEINT (drapeau Config/Features.Quests faux, ou Config provisoire) : QuestCollect répond "Unavailable" sans lire ni
--   écrire le profil (TC-G1-01) ; aucun attribut, aucun tirage ; le champ `quests` garde ses valeurs (QA m3 : refus porté
--   par ce service depuis que QuestCollect n'est plus gardée par AlphaGateService). Studio + store de test seulement :
--   MET_Debug « QuestsOn » l'allume pour toute la session du serveur (jamais sur un place publié).
-- - SEUL écrivain du champ `quests` (table neuve à chaque écriture). Le serveur décide de tout : horloge (os.time, UTC),
--   tirage (Random du serveur), objectif fixé au tirage, progression (événements émis APRÈS une action validée et payée),
--   récompense (Config). Le client n'envoie que l'indice 1..6 de la quête à récupérer (LiveRequests : un entier).
-- - Récupération : quête marquée « récupérée » AVANT tout versement ; argent par le payeur RÉSERVÉ
--   (EconomyService.IssueQuestPayer, raison "Quest", prime), rogné par le plafond des primes (QA M2, QuestRules.QuestCents) ;
--   crédit refusé (solde au plafond) -> marque défaite, refus "Cap", rien d'autre n'est donné. Quêtes du jour : jamais
--   d'argent (DEC-090), sauf menu Objectifs allumé (Features.ObjectivesBook : Config/ObjectivesBook.DailyRewardMinutes). XP toujours (ProgressService.AwardShare) ; éclats et coffre par ChestService.GrantEarned si les
--   coffres sont allumés pour le joueur, sinon le boost de repli (BoostService.Grant, Config ChestFallback).
-- - Changement de période (à la connexion, chaque seconde en jeu, et avant chaque événement ou récupération) : les quêtes
--   finies non récupérées sont versées automatiquement (Notice "QuestsCollected"), puis le nouveau tirage est écrit.
--   L'état neuf est écrit AVANT les versements (une quête versée ne peut plus l'être une 2e fois).
-- - Achats remboursés (QA M1) : PlayEvents n'émet UpgradeBought / PadBought pour un achat remboursable que s'il a fait
--   monter un record ; DecorPlaced (QJ06) n'est jamais tirée (Config/Quests.Disabled).
-- - Reconnexion : la progression est dans le profil (sauvegardé) ; rien n'est gardé en mémoire de session hors du
--   profil, sauf l'état « tableau ouvert » recalculé.
--
-- API publique (serveur) :
--   QuestService.IsEnabled(): boolean
--   QuestService.GetDebugState(player): { [string]: any }
--   QuestService.RegisterDebug(commands, resolvePlayer, noPlayer)   -- DebugService (Studio) ; QuestService.Help
-- Remote : QuestCollect(index 1..6). Attributs Player : Quests, QuestsResetAt, QuestsWeekResetAt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Chest = require(Shared.Types.Chest)
local ClientContract = require(Shared.Types.ClientContract)
local GroomerKitRules = require(Shared.Utilities.GroomerKitRules)
local GroomerRules = require(Shared.Utilities.GroomerRules)
local LiveChecks = require(Shared.Utilities.LiveChecks)
local LiveRequests = require(Shared.Utilities.LiveRequests)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local ObjectivesBook = require(Shared.Config.ObjectivesBook)
local ObjectivesBookRules = require(Shared.Utilities.ObjectivesBookRules)
local Quest = require(Shared.Types.Quest)
local QuestRules = require(Shared.Utilities.QuestRules)
local RenownRules = require(Shared.Utilities.RenownRules)
local StoryRules = require(Shared.Utilities.StoryRules)
local SummitRules = require(Shared.Utilities.SummitRules)
local V1Rules = require(Shared.Utilities.V1Rules)
local VillageRules = require(Shared.Utilities.VillageRules)

local BoostService = require(script.Parent.BoostService)
local ChestService = require(script.Parent.ChestService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local SummitService = require(script.Parent.SummitService)
local UpgradeService = require(script.Parent.UpgradeService)
local V1Service = require(script.Parent.V1Service)
local ValleyService = require(script.Parent.ValleyService)
local VillageService = require(script.Parent.VillageService)

type QuestData = Quest.QuestData
type QuestCadence = Quest.QuestCadence
type QuestDifficulty = Quest.QuestDifficulty
type Reply = { [string]: any }

local PATTR = ClientContract.PlayerAttributes

-- Ce qui a été réellement donné pour une quête (ActionResult, Notice, journal).
type Granted = {
	cents: number,
	capped: boolean, -- prime rognée par le plafond des primes (QA M2)
	xp: number,
	chest: Chest.ChestKind?,
	chests: number,
	shards: number,
	boost: Quest.QuestBoostKind?,
	boosts: number,
	chestLost: boolean, -- QA m-5 : récupération AUTOMATIQUE avec la réserve du genre pleine (coffre non donné)
}

local QuestService = {}

local enabledByConfig = false
local debugOn = false -- MET_Debug « QuestsOn » (Studio + store de test)
local payQuest: ((Player, number) -> boolean)? = nil
local rng = Random.new()
local openPlayers: { [Player]: boolean } = {}
-- Premier tirage repoussé de READY_DELAY s après le chargement : la station (plaques, vallée) et les autres services
-- (XP, boosts) ont reçu le profil ; les événements de ces premières secondes sont ignorés.
local READY_DELAY = 5
local readyAt: { [Player]: number } = {}
local counters: { [string]: number } = {}

local function count(name: string)
	counters[name] = (counters[name] or 0) + 1
end

local function roll(): number
	return rng:NextNumber()
end

function QuestService.IsEnabled(): boolean
	return enabledByConfig or debugOn
end

local function reply(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

-- ===== Lecture de l'état de la station (conditions de tirage, vérifiées contre le code réel) =====

-- Plaques payantes visibles dans la station (Station/Pad_<id> : Réveil, apparences, village, grand chalet, V1, chalets 2
-- et 3 ; les aperçus « PadPreview_ » ne comptent pas).
local function padsVisible(player: Player): number
	local index = ValleyService.GetValleyIndex(player)
	local folder = if index then ValleyService.GetStationFolder(index) else nil
	if folder == nil then
		return 0
	end
	local n = 0
	for _, child in folder:GetChildren() do
		if string.sub(child.Name, 1, 4) == "Pad_" then
			n += 1
		end
	end
	return n
end

local function context(player: Player, data: any): QuestRules.QuestContext
	local level = ProgressService.GetLevel(player) or 1
	local kinds: { [string]: boolean } = {}
	for _, building in data.station.buildings do
		kinds[building.kind] = true
	end
	local stock = if typeof(data.boosts) == "table" and typeof(data.boosts.stock) == "table"
		then data.boosts.stock.Party
		else 0
	local groomerLines = data.upgrades[GroomerRules.UpgradeKey] or {}
	local garage = kinds.Groomer == true
	local groomerStepLeft = false
	for line, max in GroomerKitRules.MaxSteps do
		if (groomerLines[line] or 0) < max then
			groomerStepLeft = true
		end
	end
	local v1 = V1Service.GetState(player) or 0
	local vg = VillageService.GetState(player) or 0
	local villageOpen = VillageRules.IsOpen(vg)
	local villageEnv = VillageService.GetEnv(player)
	local villagePadsLeft = if villageOpen then math.max(0, VillageRules.PlateCount - VillageRules.Count(vg)) else 0
	local gc = SummitService.GetState(player) or 0
	local summitLeft = if SummitRules.IsDiscovered(gc)
		then math.max(0, SummitRules.BlockCount - SummitRules.Count(gc))
		else 0
	local stats = data.stats
	return {
		tier = QuestRules.TierOf(stats.skiersWelcomed),
		refCentsPerMin = QuestRules.RefCents(data.daily.refCentsPerMin, level),
		partyStock = if typeof(stock) == "number" then stock else 0,
		slopes = #data.station.slopes,
		garage = garage,
		cafe = kinds.Cafe == true or (stats.chocolatesServed or 0) > 0,
		rental = kinds.Rental == true,
		padsLeft = padsVisible(player),
		upgradesLeft = #UpgradeService.StepOptions(player),
		treehouse = V1Rules.IsDone(v1, "Treehouse"),
		groomerStepLeft = garage and groomerStepLeft,
		groomWidth = (groomerLines.Width or 0) >= 1,
		school = V1Service.GetSchoolEnv(player) ~= nil,
		hotel = V1Service.GetHotelEnv(player) ~= nil,
		villageShop = villageOpen and villageEnv ~= nil and #villageEnv.shops > 0,
		villagePadsLeft = villagePadsLeft,
		summitBlocksLeft = summitLeft,
		bigStepsLeft = villagePadsLeft + summitLeft,
		guide = typeof(data.guide) == "table",
	}
end

-- ===== Écriture et publication =====

local function publish(player: Player, data: QuestData?)
	if data == nil then
		player:SetAttribute(PATTR.Quests, nil)
		player:SetAttribute(PATTR.QuestsResetAt, nil)
		player:SetAttribute(PATTR.QuestsWeekResetAt, nil)
		return
	end
	local now = os.time()
	player:SetAttribute(PATTR.Quests, QuestRules.Attribute(data))
	player:SetAttribute(PATTR.QuestsResetAt, QuestRules.NextDayAt(now))
	player:SetAttribute(PATTR.QuestsWeekResetAt, QuestRules.NextWeekAt(now))
end

local function store(player: Player, data: any, quests: QuestData)
	data.quests = quests
	PlayerDataService.MarkDirty(player)
	publish(player, quests)
end

local function isOpen(data: any, player: Player): boolean
	-- Menu Objectifs en chapitres (Features.ObjectivesBook, 2026-12-17) : tableau ouvert après
	-- Config/ObjectivesBook.DailyOpenAfterSeconds de station ouverte, sans attendre le chapitre 2 de l'histoire.
	-- Boucle du début (2026-12-19) : ces quêtes parlent de lieux qui n'y existent pas encore ; règle d'avant.
	if FeatureGate.IsOn("ObjectivesBook", player) and not FeatureGate.IsOn("HandsOnStart", player) then
		local seconds = data.stats.openSeconds or 0
		return typeof(seconds) == "number" and seconds >= ObjectivesBook.DailyOpenAfterSeconds
	end
	local pads = if typeof(data.onboarding) == "table" then data.onboarding.pads else nil
	return QuestRules.IsOpen(StoryRules.ChapterOf(pads, nil, nil), data.stats.openSeconds or 0)
end

-- ===== Récompense =====

-- Verse la récompense de (cadence, difficulté) : argent d'abord, puis XP, objet ou boost. Crédit refusé (solde au
-- plafond Limits.MaxCents) : récupération à la main -> false, rien d'autre n'est donné (la quête redevient récupérable) ;
-- récupération automatique (`auto`) -> la prime est perdue mais l'XP et l'objet sont donnés (la quête est close).
-- Relecture QA m-5 (2026-12-10) : réserve du coffre gagné PLEINE (Limits.SchemaMaxChests) : récupération à la main ->
-- false, "Full", RIEN n'est donné (vérifié AVANT la prime ; la quête redevient récupérable, le joueur ouvre ses coffres) ;
-- récupération automatique -> tout le reste est donné, le coffre ne l'est pas (`chestLost`, journal, Notice).
-- Renvoie (versé ?, ce qui a été donné, refus : "Cap" | "Full").
local function grant(
	player: Player,
	data: any,
	cadence: QuestCadence,
	difficulty: QuestDifficulty,
	auto: boolean
): (boolean, Granted, string?)
	local chestsOn = FeatureGate.IsOn("Chests", player)
	local reward = QuestRules.RewardFor(cadence, difficulty, chestsOn)
	local granted: Granted =
		{ cents = 0, capped = false, xp = 0, chests = 0, shards = 0, boosts = 0, chestLost = false }
	local chestKind: Chest.ChestKind? = reward.chest
	local chestRoom = chestKind == nil or ChestService.HasRoom(player, chestKind, 1)
	if not chestRoom and not auto then
		count("ChestFull")
		return false, granted, "Full"
	end
	-- Menu Objectifs en chapitres (Features.ObjectivesBook, créateur 2026-12-17 : « argent + XP » sur les quêtes du jour,
	-- remplace DEC-090 pour ce menu) : minutes de recette EN DIRECT de Config/ObjectivesBook.DailyRewardMinutes, même
	-- arrondi et même plafond des primes. Éteint : DEC-090 (jamais d'argent au jour).
	local bookDaily = cadence == "Daily" and FeatureGate.IsOn("ObjectivesBook", player)
	if bookDaily then
		reward.refMinutes = ObjectivesBookRules.DailyMinutes(difficulty)
	end
	if reward.refMinutes > 0 then
		local pay = payQuest
		local cents, capped
		if bookDaily then
			local away = if typeof(data.away) == "table" then data.away.refCents else nil
			cents, capped = ObjectivesBookRules.LiveCents(
				reward.refMinutes,
				ObjectivesBookRules.LiveIncome(
					player:GetAttribute(PATTR.IncomePerMinute),
					player:GetAttribute(PATTR.MultFactor)
				),
				away,
				RenownRules.EarnedCents(data, "customerEarned"),
				RenownRules.EarnedCents(data, "bonusEarned")
			)
		else
			local level = ProgressService.GetLevel(player) or 1
			cents, capped = QuestRules.QuestCents(
				reward.refMinutes,
				QuestRules.RefCents(data.daily.refCentsPerMin, level),
				RenownRules.EarnedCents(data, "customerEarned"),
				RenownRules.EarnedCents(data, "bonusEarned")
			)
		end
		granted.capped = capped
		if capped then
			count("BonusCap")
		end
		if cents > 0 then
			if pay ~= nil and pay(player, cents) then
				granted.cents = cents
			else
				count("CreditRefused")
				if not auto then
					return false, granted, "Cap"
				end
			end
		end
	end
	granted.xp = ProgressService.AwardShare(player, reward.xpShare)
	if reward.chest ~= nil or reward.shards > 0 then
		-- Réserve pleine (récupération automatique seulement, voir plus haut) : les éclats sont donnés sans le coffre.
		local kind: Chest.ChestKind? = if chestRoom then chestKind else nil
		local chests, shards, refusal = ChestService.GrantEarned(player, kind, if kind then 1 else 0, reward.shards)
		if refusal == "Full" then
			-- La réserve s'est remplie entre HasRoom et ici (aucun yield : ne doit pas arriver) : éclats seuls.
			chests, shards = ChestService.GrantEarned(player, nil, 0, reward.shards)
			chestRoom = false
		end
		granted.chest = if chests > 0 then reward.chest else nil
		granted.chests = chests
		granted.shards = shards
		if not chestRoom and chestKind ~= nil then
			granted.chestLost = true
			count("ChestLost")
			warn(
				`[Quest] {player.UserId} : réserve {chestKind} pleine, coffre de quête non donné (récupération auto)`
			)
		end
	end
	if reward.boost ~= nil and reward.boostCount > 0 then
		granted.boost = reward.boost
		granted.boosts = BoostService.Grant(player, reward.boost, reward.boostCount)
		if granted.boosts <= 0 then
			-- Relecture QA S3-25 (2026-12-11) : réserve pleine ET activation refusée : rien n'a été donné. Journalisé et
			-- compté comme ChestLost (la réponse porte déjà boosts = 0 pour l'interface).
			count("BoostLost")
			warn(
				`[Quest] {player.UserId} : boost {reward.boost} x{reward.boostCount} de la quête non donné (réserve pleine, `
					.. "activation refusée)"
			)
		end
	end
	return true, granted
end

-- ===== Changement de période =====

-- Tableau ouvert ? Tirage du jour / de la semaine si la période a changé, puis versement des quêtes finies de la
-- période close (état neuf écrit AVANT). Renvoie l'état courant (nil : profil absent ou tableau fermé).
-- Note : `profile.Data :: any` dans ce module : champs v8 à v24 lus par nom (stats, station, daily, boosts, upgrades,
-- onboarding, quests), le type PlayerData complet n'apporte rien ici et les règles pures revérifient les valeurs.
local function refresh(player: Player): QuestData?
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	if (readyAt[player] or 0) > os.clock() then
		return nil
	end
	local data = profile.Data :: any
	if not isOpen(data, player) then
		if openPlayers[player] then
			openPlayers[player] = nil
			publish(player, nil)
		end
		return nil
	end
	local current: QuestData = data.quests
	local now = os.time()
	local today = QuestRules.DayOf(now)
	local week = QuestRules.WeekOf(today)
	local dayOk = current.day == today or current.day == today + 1
	local weekOk = current.week == week or current.week == week + 1
	if dayOk and weekOk then
		if not openPlayers[player] then
			openPlayers[player] = true
			publish(player, current)
		end
		return current
	end
	local nextData, payouts, newDay, newWeek = QuestRules.Advance(current, now, context(player, data), roll)
	store(player, data, nextData)
	openPlayers[player] = true
	local paidCount, paidCents, paidChests, lostChests = 0, 0, 0, 0
	for _, payout in payouts do
		local _, granted = grant(player, data, payout.cadence, payout.difficulty, true)
		paidCount += 1
		paidCents += granted.cents
		paidChests += granted.chests
		if granted.chestLost then
			lostChests += 1
		end
		count("AutoCollected")
	end
	if paidCount > 0 then
		Net.FireClient(Network.Names.Notice, player, {
			kind = "QuestsCollected",
			count = paidCount,
			cents = paidCents,
			chests = paidChests,
			chestsLost = if lostChests > 0 then lostChests else nil,
		})
	end
	if newDay or newWeek then
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "QuestsDrawn" })
		print(
			`[Quest] {player.UserId} : tirage{if newDay then " du jour" else ""}{if newWeek
				then " de la semaine"
				else ""} ({QuestRules.Attribute(nextData)}), {paidCount} quête(s) récupérée(s) pour lui`
		)
	end
	return nextData
end

-- ===== Événements et Remote =====

local function onEvent(player: Player, event: Quest.QuestEvent, amount: number)
	if not QuestService.IsEnabled() then
		return
	end
	local current = refresh(player)
	local profile = PlayerDataService.GetProfile(player)
	if current == nil or profile == nil then
		return
	end
	local nextData, finished = QuestRules.Progress(current, event, amount)
	if nextData == nil then
		return
	end
	store(player, profile.Data, nextData)
	for _, slot in finished do
		local cadence, index = QuestRules.SlotOf(slot)
		local list = if cadence == "Daily" then nextData.daily else nextData.weekly
		local quest = if index then list[index] else nil
		Net.FireClient(
			Network.Names.ProgressEvent,
			player,
			{ kind = "QuestDone", quest = if quest then quest.id else nil, count = slot }
		)
	end
end

local function onQuestCollect(player: Player, slotArg: unknown)
	if not QuestService.IsEnabled() then
		count("Unavailable")
		reply(player, { action = "QuestCollect", ok = false, error = "Unavailable" })
		return
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		reply(player, { action = "QuestCollect", ok = false, error = "NotLoaded" })
		return
	end
	local current = refresh(player)
	if current == nil then
		reply(player, { action = "QuestCollect", ok = false, error = "Unavailable" })
		return
	end
	local data = profile.Data :: any
	local slot = slotArg :: number -- schéma déjà vérifié par Net (LiveRequests : entier 1..6)
	local ok, refusal, marked, quest, def = QuestRules.Collect(current, slot)
	if not ok or marked == nil or quest == nil or def == nil then
		count(refusal or "Invalid")
		reply(player, { action = "QuestCollect", ok = false, error = refusal or "Invalid" })
		return
	end
	store(player, data, marked) -- marquée AVANT tout versement
	local paid, granted, grantRefusal = grant(player, data, def.cadence, def.difficulty, false)
	if not paid then
		if data.quests == marked then
			store(player, data, QuestRules.Unmark(marked, slot))
		end
		-- "Cap" : solde au plafond ; "Full" (QA m-5) : réserve du coffre pleine, « Ouvre tes coffres ».
		local err = if grantRefusal == "Full" then "Full" else "Cap"
		reply(player, { action = "QuestCollect", ok = false, error = err :: any, quest = quest.id })
		return
	end
	count("Collected")
	reply(player, {
		action = "QuestCollect",
		ok = true,
		quest = quest.id,
		cents = if granted.cents > 0 then granted.cents else nil,
		xp = granted.xp,
		chest = granted.chest,
		chests = if granted.chests > 0 then granted.chests else nil,
		shards = if granted.shards > 0 then granted.shards else nil,
		boost = granted.boost,
		boosts = if granted.boosts > 0 then granted.boosts else nil,
	})
end

-- ===== Cycle de vie =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if not QuestService.IsEnabled() then
		return
	end
	-- QA G1 M3 : catalogue, cadence, objectif >= 1 (le décodage LiveSave l'a déjà fait ; défense en profondeur).
	local data = profile.Data :: any
	local clean, fixes = QuestRules.Sanitize(data.quests)
	if fixes > 0 then
		warn(`[Quest] {player.UserId} : {fixes} quête(s) sauvegardée(s) corrigée(s) ou écartée(s) au chargement`)
		data.quests = clean
		PlayerDataService.MarkDirty(player)
	end
	readyAt[player] = os.clock() + READY_DELAY -- la boucle d'une seconde fera le premier tirage (tick)
end

local function tick()
	if not QuestService.IsEnabled() then
		return
	end
	for _, player in Players:GetPlayers() do
		local ok, err = pcall(refresh, player)
		if not ok then
			warn(`[Quest] {err}`)
		end
	end
end

-- ===== MET_Debug (Studio + store de test) =====

local function debugAllowed(): boolean
	return RunService:IsStudio() and PlayerDataService.CanResetProfile()
end

function QuestService.GetDebugState(player: Player): { [string]: any }
	local profile = PlayerDataService.GetProfile(player)
	local data = if profile then profile.Data :: any else nil
	local now = os.time()
	return {
		enabled = QuestService.IsEnabled(),
		enabledByConfig = enabledByConfig,
		problems = LiveChecks.Problems("Quests"),
		open = if data then isOpen(data, player) else false,
		quests = if data then QuestRules.Attribute(data.quests) else nil,
		day = if data then data.quests.day else nil,
		week = if data then data.quests.week else nil,
		today = QuestRules.DayOf(now),
		thisWeek = QuestRules.WeekOf(QuestRules.DayOf(now)),
		context = if data then context(player, data) else nil,
		counters = table.clone(counters),
	}
end

QuestService.Help = table.freeze({
	"QuestsOn [true|false]  (Studio + store de test : quêtes allumées pour la session du serveur)",
	"Quests [cible]  (état : tableau, quêtes, jour, semaine, conditions de tirage, compteurs)",
	"QuestsRewind [jours 1..14] [cible]  (store de test : simule minuit, réclamation automatique et nouveau tirage)",
	"QuestEvent <événement> [n] [cible]  (store de test : événement simulé, même chemin que PlayEvents)",
})

function QuestService.RegisterDebug(
	commands: { [string]: (...unknown) -> Reply },
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	-- Allume les quêtes pour la session du serveur (et les événements de PlayEvents), Studio + store de test seulement.
	commands.QuestsOn = function(on: unknown): Reply
		if not debugAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		debugOn = on ~= false
		PlayEvents.SetActiveForDebug(debugOn or enabledByConfig)
		for _, player in Players:GetPlayers() do
			if QuestService.IsEnabled() then
				refresh(player)
			else
				openPlayers[player] = nil
				publish(player, nil)
			end
		end
		return { ok = true, enabled = QuestService.IsEnabled() }
	end
	commands.Quests = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local state = QuestService.GetDebugState(player)
		state.ok = true
		return state
	end
	-- Recule le jour et la semaine enregistrés de `days` (1 par défaut) : le prochain pas simule minuit (réclamation
	-- automatique et nouveau tirage). Store de test seulement.
	commands.QuestsRewind = function(days: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		local profile = if player then PlayerDataService.GetProfile(player) else nil
		if player == nil or profile == nil then
			return noPlayer(target)
		end
		if not debugAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local n = if typeof(days) == "number" and days == days then math.clamp(math.floor(days), 1, 14) else 1
		local data = profile.Data :: any
		local quests = table.clone(data.quests)
		quests.day = math.max(0, quests.day - n)
		quests.week = math.max(0, quests.week - (if n >= 7 then n // 7 else 0))
		store(player, data, quests)
		refresh(player)
		return { ok = true, quests = QuestRules.Attribute(data.quests) }
	end
	-- Événement simulé (même chemin que PlayEvents) : vérifie la progression sans jouer. Store de test seulement.
	commands.QuestEvent = function(event: unknown, amount: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not debugAllowed() or typeof(event) ~= "string" or Quest.Events[event] ~= true then
			return { ok = false, error = "événement inconnu, ou hors Studio / store de test" }
		end
		local n = if typeof(amount) == "number" and amount == amount then math.max(1, math.floor(amount)) else 1
		onEvent(player, event :: Quest.QuestEvent, n)
		local profile = PlayerDataService.GetProfile(player)
		return { ok = true, quests = if profile then QuestRules.Attribute((profile.Data :: any).quests) else nil }
	end
end

function QuestService.Init()
	enabledByConfig = LiveChecks.Enabled("Quests")
	payQuest = EconomyService.IssueQuestPayer()
end

function QuestService.Start()
	Net.OnServerEvent(Network.Names.QuestCollect, LiveRequests.Validators.QuestCollect, onQuestCollect)
	PlayEvents.Fired:Connect(onEvent)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		openPlayers[player] = nil
		readyAt[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			tick()
		end
	end)
end

return QuestService
