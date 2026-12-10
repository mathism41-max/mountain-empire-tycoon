--!strict
-- QuestRules : règles PURES des quêtes du jour et de la semaine (lot G5, DEC-089, DEC-090, DEC-118) : jour et semaine UTC, palier, objectif fixé au tirage, conditions de tirage, tirage 1 Facile / 1 Moyenne / 1 Difficile, avancement, récupération, récupération automatique au changement de période, récompense (repli sans coffres), prime rognée par le plafond des primes, assainissement. Propriétaire : lead-luau-developer.
--
-- Module PUR : aucun service, aucune Instance, aucune horloge (`now` est passé par l'appelant, Services/QuestService) et
-- aucun hasard caché (`roll` : () -> nombre dans [0 ; 1[, un Random du serveur en jeu, une suite fixe dans les tests).
-- Contrats : Types/Quest (QuestData, ActiveQuest) ; catalogue : Config/Quests ; récompenses : Config/EconomyShop.Quests.
--
-- Repris de la version Gemini relue (docs/gemini/TOUS_LES_SCRIPTS_V2.txt, fichier 5/7, QueteService) et adapté
-- (PLAN_INTEGRATION_V2 §5) : identifiant de jour = os.time() // 86 400 ; semaine depuis le lundi 00:00 UTC ; tirage d'une
-- quête par difficulté, sans doublon d'identifiant, en évitant deux fois le même événement (liste « stricte », sinon
-- « souple ») ; seuls les événements de la quête la font avancer, bornés à l'objectif ; récupération refusée si la quête
-- n'est pas finie ou déjà récupérée, marquée AVANT tout versement. Adaptations : (1) les quêtes finies non récupérées
-- sont rendues pour être versées au changement de période (Advance -> payouts) ; (2) on ne garde que l'identifiant,
-- l'objectif, la progression et le drapeau « récupérée » ; (4) aucun `assert` au tirage : une difficulté sans quête
-- possible est simplement sautée (la Config est vérifiée par Utilities/LiveChecks) ; (7) l'argent n'est versé que pour
-- les quêtes de la semaine (DEC-090), en centimes, rogné par le plafond des primes.
--
-- Relecture QA du lot G1 (docs/reports/qa-lot-g1-2026-12-09.md) :
-- - M2 : QuestCents applique StoryRules.BonusCap (35 %) comme les autres payeurs (TipService, StoryService) et renvoie le
--   montant RÉELLEMENT versé ; un plafond absolu vient de la Config (refMinutes <= 10, revenu de référence borné à
--   RefCapPerLevelCents × niveau).
-- - M3 : Sanitize écarte toute quête dont l'identifiant n'est pas au catalogue avec la bonne cadence, dont l'objectif
--   est < 1, en double ou en trop ; Collect refuse un objectif < 1. (Le décodage, Utilities/LiveSave, fait de même.)
-- - m2 : un jour (ou une semaine) enregistré dans le futur au-delà de +1 est périmé : nouveau tirage. Un écart de +1
--   (horloge d'un autre serveur un peu en avance) ne déclenche rien : une horloge qui recule ne remet jamais à zéro.
-- - m7 : un événement sans source (Types/Quest.Unsourced) n'est jamais tiré.

local Chest = require(script.Parent.Parent.Types.Chest)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Limits = require(script.Parent.Parent.Config.Limits)
local Quest = require(script.Parent.Parent.Types.Quest)
local Quests = require(script.Parent.Parent.Config.Quests)
local StoryRules = require(script.Parent.StoryRules)

type ActiveQuest = Quest.ActiveQuest
type QuestCadence = Quest.QuestCadence
type QuestData = Quest.QuestData
type QuestDef = Quest.QuestDef
type QuestDifficulty = Quest.QuestDifficulty

local DAY_SECONDS = 86_400

-- État de la station lu par le serveur au tirage (Services/QuestService.context). Toute grandeur inconnue = 0 / false :
-- une quête dont on ne sait pas dire qu'elle est faisable n'est JAMAIS tirée.
export type QuestContext = {
	tier: number, -- palier P1..P4 (TierOf sur stats.skiersWelcomed)
	refCentsPerMin: number, -- revenu de référence BORNÉ (RefCents)
	partyStock: number, -- Fêtes en réserve (boosts.stock.Party)
	slopes: number, -- pistes tracées
	garage: boolean, -- garage de la dameuse construit (passages de dameuse possibles)
	cafe: boolean, -- buvette ou café en service (chocolats servis)
	rental: boolean, -- location de skis en service (locations)
	padsLeft: number, -- plaques payantes visibles dans la station
	upgradesLeft: number, -- pastilles achetables maintenant (UpgradeService.StepOptions)
	treehouse: boolean, -- cabane finie
	groomerStepLeft: boolean, -- il reste une pastille de dameuse
	groomWidth: boolean, -- au moins une pastille « Largeur damée »
	school: boolean, -- école ouverte
	hotel: boolean, -- hôtel fini
	villageShop: boolean, -- village ouvert avec au moins un commerce
	villagePadsLeft: number, -- plaques du village restantes (village ouvert)
	summitBlocksLeft: number, -- blocs du grand chalet restants (site découvert)
	bigStepsLeft: number, -- étapes de grands bâtiments restantes (village + grand chalet, sous-estimé exprès)
	guide: boolean, -- Guide des Neiges en jeu
}

-- Entrée lue dans l'attribut Player « Quests » (ParseAttribute).
export type ParsedQuest = { id: string, target: number, progress: number, collected: boolean }

-- Quête finie non récupérée, à verser au changement de période (Advance) ; `slot` : indice 1..6 au moment du tirage.
export type Payout = { quest: ActiveQuest, cadence: QuestCadence, difficulty: QuestDifficulty, slot: number }

-- Récompense résolue pour un joueur (coffres allumés ou non). Aucun montant d'argent ici : QuestCents le calcule.
export type ResolvedReward = {
	refMinutes: number, -- 0 pour une quête du jour (DEC-090)
	xpShare: number,
	shards: number, -- coffres allumés seulement
	chest: Chest.ChestKind?, -- coffres allumés seulement
	boost: Quest.QuestBoostKind?, -- repli quand les coffres sont éteints
	boostCount: number,
}

local DEFS: { [string]: QuestDef } = {}
for _, def in Quests.Catalog do
	DEFS[def.id] = def
end

local QuestRules = {}

QuestRules.DaySeconds = DAY_SECONDS

-- ===== Temps (UTC, horloge du serveur) =====

function QuestRules.DayOf(now: number): number
	return math.floor(now / DAY_SECONDS)
end

-- Semaine qui contient le jour `day` (0 = semaine du lundi WeekAnchorDay, 1970-01-05).
function QuestRules.WeekOf(day: number): number
	return (day - Quests.WeekAnchorDay) // 7
end

-- Prochaine remise à zéro des quêtes du jour (minuit UTC suivant), en secondes UNIX.
function QuestRules.NextDayAt(now: number): number
	return (QuestRules.DayOf(now) + 1) * DAY_SECONDS
end

-- Prochaine remise à zéro des quêtes de la semaine (lundi 00:00 UTC suivant), en secondes UNIX.
function QuestRules.NextWeekAt(now: number): number
	local week = QuestRules.WeekOf(QuestRules.DayOf(now))
	return (Quests.WeekAnchorDay + (week + 1) * 7) * DAY_SECONDS
end

-- ===== Catalogue, palier, objectif =====

function QuestRules.Def(id: unknown): QuestDef?
	return if typeof(id) == "string" then DEFS[id] else nil
end

-- Indice 1..6 -> (cadence, rang dans sa liste) ; nil hors bornes.
function QuestRules.SlotOf(slot: unknown): (QuestCadence?, number?)
	if typeof(slot) ~= "number" or slot ~= slot or slot ~= math.floor(slot) or slot < 1 or slot > Quest.SlotCount then
		return nil, nil
	end
	if slot <= Quest.PerCadence then
		return "Daily", slot
	end
	return "Weekly", slot - Quest.PerCadence
end

function QuestRules.SlotFor(cadence: QuestCadence, index: number): number
	return if cadence == "Daily" then index else Quest.PerCadence + index
end

-- Palier P1..P4 d'après le nombre de clients accueillis (Config/Quests.TierSkiers).
function QuestRules.TierOf(skiers: number): number
	local tier = 1
	for index, threshold in Quests.TierSkiers do
		if typeof(skiers) == "number" and skiers >= threshold then
			tier = index + 1
		end
	end
	return math.clamp(tier, 1, Quest.TierCount)
end

-- Revenu de référence borné [RefFloorCents ; RefCapPerLevelCents × niveau] (centimes par minute, entier).
function QuestRules.RefCents(rawCentsPerMin: unknown, level: unknown): number
	local q = EconomyShop.Quests
	local lvl = if typeof(level) == "number" and level == level and level >= 1 then math.floor(level) else 1
	local raw = if typeof(rawCentsPerMin) == "number" and rawCentsPerMin == rawCentsPerMin then rawCentsPerMin else 0
	return math.floor(math.clamp(raw, q.RefFloorCents, math.max(q.RefFloorCents, q.RefCapPerLevelCents * lvl)))
end

-- Objectif tiré pour `def` au palier `tier` (0 = pas tirée à ce palier). Objectif d'argent : k minutes du revenu de
-- référence, arrondi à DynamicRoundCents (au moins une unité), borné au format.
function QuestRules.TargetFor(def: QuestDef, tier: number, refCentsPerMin: number): number
	if def.targets then
		local value = def.targets[math.clamp(tier, 1, Quest.TierCount)]
		if typeof(value) ~= "number" or value ~= value or value < 1 then
			return 0
		end
		return math.min(math.floor(value), Limits.SchemaMaxQuestCount)
	end
	local minutes = def.dynamicMinutes
	if minutes == nil or minutes <= 0 then
		return 0
	end
	local round = Quests.DynamicRoundCents
	local value = math.floor(minutes * math.max(0, refCentsPerMin) / round + 0.5) * round
	return math.min(math.max(round, value), Limits.SchemaMaxQuestCount)
end

-- ===== Conditions de tirage =====

-- Événement qui peut réellement se produire pour ce joueur au lancement (vérifié dans le code, lot G5).
local function eventPossible(event: Quest.QuestEvent, ctx: QuestContext): boolean
	if Quest.Unsourced[event] then
		return false
	elseif event == "GroomPassDone" or event == "PerfectGroom" then
		return ctx.garage and ctx.slopes >= 1 -- GroomerService : garage construit ET piste valide
	elseif event == "ChocolateServed" then
		return ctx.cafe
	elseif event == "RentalServed" then
		return ctx.rental
	end
	return true
end

-- La quête `def` (objectif `target`) peut-elle être tirée avec cet état de la station ?
function QuestRules.Eligible(def: QuestDef, target: number, ctx: QuestContext): boolean
	if target < 1 or Quests.Disabled[def.id] ~= nil or not eventPossible(def.event, ctx) then
		return false
	end
	local r = def.requires
	if r == "Base" then
		return true
	elseif r == "Treehouse" then
		return ctx.treehouse
	elseif r == "GroomerStepLeft" then
		return ctx.groomerStepLeft
	elseif r == "TwoSlopes" then
		return ctx.slopes >= 2
	elseif r == "PadsLeft" then
		return ctx.padsLeft >= target
	elseif r == "UpgradesLeft" then
		return ctx.upgradesLeft >= target
	elseif r == "PartyStock1" then
		return ctx.partyStock >= 1
	elseif r == "PartyStock2" then
		return ctx.partyStock >= 2
	elseif r == "PartyStock3" then
		return ctx.partyStock >= 3
	elseif r == "School" then
		return ctx.school
	elseif r == "VillageShop" then
		return ctx.villageShop
	elseif r == "VillagePadsLeft" then
		return ctx.villagePadsLeft >= target
	elseif r == "SummitBlockLeft" then
		return ctx.summitBlocksLeft >= math.max(1, target)
	elseif r == "BigStepsLeft" then
		return ctx.bigStepsLeft >= target
	elseif r == "GroomWidth" then
		return ctx.groomWidth
	elseif r == "Guide" then
		return ctx.guide
	elseif r == "Hotel" then
		return ctx.hotel
	end
	-- "Breakdowns", "Races", "Legends" : systèmes absents ou éteints au lancement (DEC-118 A) ; condition inconnue.
	return false
end

-- ===== Tirage =====

-- 3 quêtes au plus de la cadence (ordre Facile, Moyenne, Difficile), sans doublon d'identifiant ; on évite deux fois le
-- même événement tant que c'est possible. Une difficulté sans quête possible est sautée (aucune erreur).
function QuestRules.Draw(cadence: QuestCadence, ctx: QuestContext, roll: () -> number): { ActiveQuest }
	local result: { ActiveQuest } = {}
	local usedEvents: { [string]: boolean } = {}
	for _, difficulty in Quest.DifficultyList do
		local strict: { { def: QuestDef, target: number } } = {}
		local loose: { { def: QuestDef, target: number } } = {}
		for _, def in Quests.Catalog do
			if def.cadence == cadence and def.difficulty == difficulty then
				local target = QuestRules.TargetFor(def, ctx.tier, ctx.refCentsPerMin)
				if QuestRules.Eligible(def, target, ctx) then
					local entry = { def = def, target = target }
					table.insert(loose, entry)
					if not usedEvents[def.event] then
						table.insert(strict, entry)
					end
				end
			end
		end
		local pool = if #strict > 0 then strict else loose
		if #pool > 0 then
			local r = roll()
			if typeof(r) ~= "number" or r ~= r then
				r = 0
			end
			local picked = pool[math.clamp(math.floor(r * #pool) + 1, 1, #pool)]
			usedEvents[picked.def.event] = true
			table.insert(result, { id = picked.def.id, target = picked.target, progress = 0, collected = false })
		end
	end
	return result
end

-- ===== État =====

function QuestRules.Empty(): QuestData
	return { day = 0, week = 0, daily = {}, weekly = {}, flags = 0 }
end

function QuestRules.IsDone(quest: ActiveQuest): boolean
	return quest.target >= 1 and quest.progress >= quest.target
end

local function cloneList(list: { ActiveQuest }): { ActiveQuest }
	local out: { ActiveQuest } = {}
	for index, quest in list do
		out[index] = { id = quest.id, target = quest.target, progress = quest.progress, collected = quest.collected }
	end
	return out
end

local function cloneData(data: QuestData): QuestData
	return {
		day = data.day,
		week = data.week,
		daily = cloneList(data.daily),
		weekly = cloneList(data.weekly),
		flags = data.flags,
	}
end

local function cleanList(raw: unknown, cadence: QuestCadence): ({ ActiveQuest }, number)
	local out: { ActiveQuest } = {}
	local fixes = 0
	local seen: { [string]: boolean } = {}
	if typeof(raw) ~= "table" then
		return out, if raw == nil then 0 else 1
	end
	for _, entry in raw :: { any } do
		local def = if typeof(entry) == "table" then QuestRules.Def(entry.id) else nil
		local target = if typeof(entry) == "table" then entry.target else nil
		if
			def == nil
			or def.cadence ~= cadence
			or seen[def.id]
			or #out >= Quest.PerCadence
			or typeof(target) ~= "number"
			or target ~= target
			or target < 1
			or target > Limits.SchemaMaxQuestCount
		then
			fixes += 1
			continue
		end
		seen[def.id] = true
		local whole = math.floor(target)
		local progress = if typeof(entry.progress) == "number" and entry.progress == entry.progress
			then math.clamp(math.floor(entry.progress), 0, whole)
			else 0
		table.insert(out, { id = def.id, target = whole, progress = progress, collected = entry.collected ~= false })
	end
	return out, fixes
end

-- Assainissement au chargement (QA G1 M3) : identifiant du catalogue et de la bonne cadence, objectif >= 1, progression
-- bornée, pas de doublon, 3 par cadence au plus ; `collected` absent ou illisible -> récupérée (jamais une 2e fois).
-- Renvoie (copie propre, nombre de corrections).
function QuestRules.Sanitize(raw: unknown): (QuestData, number)
	if typeof(raw) ~= "table" then
		return QuestRules.Empty(), if raw == nil then 0 else 1
	end
	local r = raw :: any -- table venue d'une sauvegarde : chaque champ est vérifié ci-dessous
	local fixes = 0
	local function int(value: unknown): number
		if typeof(value) == "number" and value == value and value >= 0 and value <= Limits.SchemaMaxDay then
			return math.floor(value)
		end
		fixes += 1
		return 0
	end
	local daily, dailyFixes = cleanList(r.daily, "Daily")
	local weekly, weeklyFixes = cleanList(r.weekly, "Weekly")
	local flags = if typeof(r.flags) == "number" and r.flags == r.flags
		then math.clamp(math.floor(r.flags), 0, 65_535)
		else 0
	return {
		day = int(r.day),
		week = int(r.week),
		daily = daily,
		weekly = weekly,
		flags = flags,
	},
		fixes + dailyFixes + weeklyFixes
end

-- Période enregistrée périmée ? (QA G1 m2 : au-delà de +1 dans le futur = sauvegarde ou horloge faussée.)
local function stale(saved: number, current: number): boolean
	return saved < current or saved > current + 1
end

-- Changement de jour / de semaine à l'instant `now` : les quêtes FINIES et non récupérées de la période close sont
-- rendues dans `payouts` (à verser par le service, AUCUNE n'est perdue), puis un nouveau tirage remplace la liste.
-- Renvoie (nouvel état, payouts, nouveau tirage du jour, nouveau tirage de la semaine). `data` n'est jamais modifié.
function QuestRules.Advance(
	data: QuestData,
	now: number,
	ctx: QuestContext,
	roll: () -> number
): (QuestData, { Payout }, boolean, boolean)
	local today = QuestRules.DayOf(now)
	local week = QuestRules.WeekOf(today)
	local payouts: { Payout } = {}
	local out = cloneData(data)
	local function close(list: { ActiveQuest }, cadence: QuestCadence)
		for index, quest in list do
			local def = QuestRules.Def(quest.id)
			if def and def.cadence == cadence and not quest.collected and QuestRules.IsDone(quest) then
				table.insert(payouts, {
					quest = { id = quest.id, target = quest.target, progress = quest.progress, collected = true },
					cadence = cadence,
					difficulty = def.difficulty,
					slot = QuestRules.SlotFor(cadence, index),
				})
			end
		end
	end
	local newDay = stale(data.day, today)
	if newDay then
		close(data.daily, "Daily")
		out.daily = QuestRules.Draw("Daily", ctx, roll)
		out.day = today
	end
	local newWeek = stale(data.week, week)
	if newWeek then
		close(data.weekly, "Weekly")
		out.weekly = QuestRules.Draw("Weekly", ctx, roll)
		out.week = week
	end
	return out, payouts, newDay, newWeek
end

-- Événement `event` × `amount` (entier > 0) : chaque quête de cet événement, ni finie ni récupérée, avance (bornée à
-- l'objectif). Renvoie (nouvel état ou nil si rien n'a bougé, indices 1..6 des quêtes qui viennent de finir).
function QuestRules.Progress(data: QuestData, event: Quest.QuestEvent, amount: number): (QuestData?, { number })
	local finished: { number } = {}
	if typeof(amount) ~= "number" or amount ~= amount or amount < 1 or amount == math.huge then
		return nil, finished
	end
	local step = math.floor(amount)
	local out: QuestData? = nil
	local function walk(cadence: QuestCadence)
		local list = if cadence == "Daily" then data.daily else data.weekly
		for index, quest in list do
			local def = QuestRules.Def(quest.id)
			if
				def
				and def.event == event
				and not quest.collected
				and quest.target >= 1
				and quest.progress < quest.target
			then
				if out == nil then
					out = cloneData(data)
				end
				local target = out :: QuestData
				local copy = if cadence == "Daily" then target.daily[index] else target.weekly[index]
				copy.progress = math.min(quest.target, quest.progress + step)
				if copy.progress >= copy.target then
					table.insert(finished, QuestRules.SlotFor(cadence, index))
				end
			end
		end
	end
	walk("Daily")
	walk("Weekly")
	return out, finished
end

-- Récupération de l'indice `slot` (1..6) : vérifie et MARQUE (avant tout versement). Renvoie (ok, refus?, nouvel état,
-- quête, définition). Refus : "Invalid" (indice, quête absente, identifiant hors catalogue ou de la mauvaise cadence),
-- "Owned" (déjà récupérée), "NotReady" (pas finie, objectif < 1).
function QuestRules.Collect(
	data: QuestData,
	slot: unknown
): (boolean, Quest.QuestRefusal?, QuestData?, ActiveQuest?, QuestDef?)
	local cadence, index = QuestRules.SlotOf(slot)
	if cadence == nil or index == nil then
		return false, "Invalid", nil, nil, nil
	end
	local list = if cadence == "Daily" then data.daily else data.weekly
	local quest = list[index]
	local def = if quest then QuestRules.Def(quest.id) else nil
	if quest == nil or def == nil or def.cadence ~= cadence then
		return false, "Invalid", nil, nil, nil
	end
	if quest.collected then
		return false, "Owned", nil, quest, def
	end
	if not QuestRules.IsDone(quest) then
		return false, "NotReady", nil, quest, def
	end
	local out = cloneData(data)
	local marked = if cadence == "Daily" then out.daily[index] else out.weekly[index]
	marked.collected = true
	return true, nil, out, marked, def
end

-- Annule le marquage de `slot` (crédit refusé : la quête redevient récupérable, refus "Cap").
function QuestRules.Unmark(data: QuestData, slot: number): QuestData
	local cadence, index = QuestRules.SlotOf(slot)
	local out = cloneData(data)
	if cadence and index then
		local list = if cadence == "Daily" then out.daily else out.weekly
		if list[index] then
			list[index].collected = false
		end
	end
	return out
end

-- ===== Récompenses =====

-- Récompense de (cadence, difficulté). Coffres allumés : éclats et coffre de ECONOMIE_BOUTIQUE_V2 §4.1 ; éteints : le
-- même « objet » est remplacé par le boost de ChestFallback (jamais d'argent). L'XP est toujours donnée. Une quête du
-- jour ne verse jamais d'argent (DEC-090), même si la Config se trompait.
function QuestRules.RewardFor(cadence: QuestCadence, difficulty: QuestDifficulty, chestsOn: boolean): ResolvedReward
	local q = EconomyShop.Quests
	local spec = q.Rewards[cadence][difficulty]
	local reward: ResolvedReward = {
		refMinutes = if cadence == "Daily" then 0 else math.max(0, spec.refMinutes),
		xpShare = spec.xpShare,
		shards = 0,
		chest = nil,
		boost = nil,
		boostCount = 0,
	}
	local hasObject = spec.shards > 0 or spec.chest ~= nil
	if chestsOn then
		reward.shards = spec.shards
		reward.chest = spec.chest
	elseif hasObject then
		local fallback = q.ChestFallback[cadence][difficulty]
		reward.boost = fallback.boost
		reward.boostCount = fallback.count
	end
	return reward
end

-- QA G1 M2 : prime en CENTIMES = refMinutes × revenu de référence borné, arrondie en dessous à RoundDownCents, puis
-- rognée par StoryRules.BonusCap (part des primes <= 35 % de la recette des clients), arrondie aussi. Renvoie (centimes
-- versés, rognée ?). 0 si rien n'est dû ou si le plafond est atteint (la quête se récupère quand même : XP et objet).
function QuestRules.QuestCents(
	refMinutes: number,
	refCentsPerMin: number,
	customerEarned: number,
	bonusEarned: number
): (number, boolean)
	if typeof(refMinutes) ~= "number" or refMinutes ~= refMinutes or refMinutes <= 0 then
		return 0, false
	end
	local round = EconomyShop.Quests.RoundDownCents
	local base = math.floor(refMinutes * math.max(0, refCentsPerMin) / round) * round
	local cap = math.floor(StoryRules.BonusCap(customerEarned, bonusEarned) / round) * round
	if base > cap then
		return math.max(0, cap), true
	end
	return base, false
end

-- ===== Achats remboursables (QA G1 M1) =====

-- Un achat compte-t-il pour une quête ? Non remboursable (installation fixe, bouton du Réveil, village, grand chalet…) :
-- oui. Remboursable (pastille ou apparence d'un OBJET, remboursée à 100 % avec lui) : seulement s'il a fait monter un
-- record (compteur ProgressService.FreshCount avant / après l'achat). Racheté après une démolition : non.
function QuestRules.CountsPurchase(refundable: boolean, freshBefore: number, freshAfter: number): boolean
	return not refundable or freshAfter > freshBefore
end

-- ===== Tableau =====

-- Tableau ouvert : chapitre 1 fini (chapitre >= 2) ET Config/Quests.OpenAfterSeconds de station ouverte (QUETES_V2 §2).
function QuestRules.IsOpen(chapter: number, openSeconds: number): boolean
	return chapter >= 2 and typeof(openSeconds) == "number" and openSeconds >= Quests.OpenAfterSeconds
end

-- Attribut Player « Quests » (ClientContract) : « id:objectif:progression:récupérée(0|1) » séparés par « , », 3
-- quotidiennes puis 3 hebdomadaires. Nombres écrits sans notation exponentielle (QA G1 §5 point 5).
function QuestRules.Attribute(data: QuestData): string
	local parts: { string } = {}
	for _, list in { data.daily, data.weekly } do
		for _, quest in list do
			table.insert(
				parts,
				string.format(
					"%s:%.0f:%.0f:%d",
					quest.id,
					quest.target,
					quest.progress,
					if quest.collected then 1 else 0
				)
			)
		end
	end
	return table.concat(parts, ",")
end

-- Relecture QA achat de coffres m-B : coffres de quête non reçus (réserve pleine), lus dans un message du serveur
-- (ActionResult QuestCollect refusé "Full", ou Notice QuestsCollected avec chestsLost >= 1). nil pour tout autre
-- message. Client : Controllers/QuestController.ChestsRefused.
function QuestRules.ChestsRefusedFrom(message: unknown): Quest.ChestsRefused?
	if typeof(message) ~= "table" then
		return nil
	end
	local m = message :: { [string]: unknown }
	if m.action == "QuestCollect" and m.ok == false and m.error == "Full" then
		local id = if typeof(m.quest) == "string" then m.quest else nil
		local def = if id then QuestRules.Def(id) else nil
		local chest = if def then QuestRules.RewardFor(def.cadence, def.difficulty, true).chest else nil
		return { reason = "Full", quest = id, chest = chest, count = 1 }
	end
	if m.kind == "QuestsCollected" then
		local lost = m.chestsLost
		if typeof(lost) == "number" and lost == lost and lost >= 1 and lost < math.huge then
			return { reason = "Lost", quest = nil, chest = nil, count = math.floor(lost) }
		end
	end
	return nil
end

-- Lecture de l'attribut (client : Controllers/QuestController ; tests). Entrées illisibles ignorées.
function QuestRules.ParseAttribute(text: unknown): { ParsedQuest }
	local out: { ParsedQuest } = {}
	if typeof(text) ~= "string" then
		return out
	end
	for entry in string.gmatch(text, "[^,]+") do
		local id, target, progress, collected = string.match(entry, "^(Q[JH]%d%d):(%d+):(%d+):([01])$")
		if id and target and progress then
			table.insert(out, {
				id = id,
				target = tonumber(target) or 0,
				progress = tonumber(progress) or 0,
				collected = collected == "1",
			})
		end
	end
	return out
end

return table.freeze(QuestRules)
