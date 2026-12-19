--!strict
-- ObjectivesBookUiRules : règles PURES d'affichage du menu Objectifs en chapitres et de Ma station (maquettes « carnet
-- cartoon » validées par le créateur le 2026-12-17) : vue du chapitre en cours, « Nouveau ! » de la ligne arrivée, une
-- seule prochaine étape (« Y aller »), quêtes du jour, chiffres un par un, ligne « Objectif : … » du HUD, messages de la
-- réclamation, aides de touches, mise en page téléphone. Propriétaire : ui-ux. Tests : tests/unit/ObjectivesBookUi.spec.
--
-- Aucune Instance, aucun service, aucune horloge (le temps est passé par l'appelant). Le serveur décide de tout : ce
-- module ne calcule AUCUN montant (primes des objectifs lues dans Config/Economy.Objectives, récompense d'un chapitre
-- inconnue avant la réclamation : « Argent » + coffre). Règles de jeu : Utilities/ObjectivesBookRules (Lead Luau).
--
-- Règles d'écran (maquettes) :
-- - Un seul chapitre à la fois ; ligne faite = « FAIT », ligne en cours = contour bleu + prime, ligne future = « ? »
--   gris sans texte. « Nouveau ! » seulement sur la ligne arrivée pendant la partie, jusqu'à ce qu'elle soit vue.
-- - « Y aller » : seulement sur la ligne en cours, après NudgeAfterSeconds sans progrès ; une seule prochaine étape,
--   jamais « il te manque X € ». Bouton seulement si l'étape mène à un endroit (plaque au sol).
-- - Chiffres de Ma station : €/s toujours ; skieurs/min puis total selon SkiersWelcomed (ObjectivesBookRules.StatsShown).
--
-- API :
--   R.Active(attribute): boolean
--   R.ObjectiveText(id) / R.RewardText(id) / R.NextText(id): string?
--   R.GoPads(id): { string }                                -- plaques au sol visées par « Y aller » (vide : texte seul)
--   R.Chapter(claimed, done, options): ChapterView
--   R.HudText(view): string?
--   R.Arrived(unseen, previous, current, ready): { [string]: boolean }
--   R.Daily(vm): DailyView
--   R.Stats(values, unseen): { StatRow } ; R.StatsArrived(before, after, unseen): { [string]: boolean }
--   R.ClaimMessage(result): (string, "Success" | "Error")
--   R.Hints(tab, canClaim, canGo): { Hint }
--   R.Compact(device, viewport): boolean
--   R.NextTab(current, direction): Tab
--   R.Decimal(value): string
--   R.GaugeLit(share, count): number                       -- traits couverts d'une jauge segmentée (planche du 17-12)
--   R.ClaimLook(view, pending): ClaimLook                   -- bouton de la récompense : Hidden | Locked | Ready | Pending

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Utilities = Shared:WaitForChild("Utilities")
local Config = Shared:WaitForChild("Config")
local EconomyRules = require(Utilities:WaitForChild("EconomyRules"))
local Format = require(Utilities:WaitForChild("Format"))
local ObjectivesBook = require(Config:WaitForChild("ObjectivesBook"))
local ObjectivesBookRules = require(Utilities:WaitForChild("ObjectivesBookRules"))

local DailyQuestsRules = require(script.Parent:WaitForChild("DailyQuestsRules"))
local IncomeLineRules = require(script.Parent:WaitForChild("IncomeLineRules"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local StartGoalsRules = require(Utilities:WaitForChild("StartGoalsRules"))

local OB = Strings.ObjectivesBook

local R = {}

export type Tab = "Objectives" | "Station"
export type LineState = "Done" | "Now" | "Hidden"
export type LineView = {
	id: string,
	state: LineState,
	text: string, -- "" pour une ligne cachée (« ? » gris, aucun texte)
	reward: string, -- prime de l'objectif (« 500 € »), "" si aucune ou ligne cachée
	isNew: boolean,
	nextText: string?, -- « Prochaine étape : … » (ligne en cours, après le délai) ; nil sinon
	canGo: boolean, -- bouton « Y aller »
}
export type ChapterView = {
	index: number?, -- nil : tous les chapitres réclamés
	over: string, -- « Chapitre 1 · L'héritage »
	title: string,
	lines: { LineView },
	finished: boolean,
	claimable: boolean,
	teaser: string?, -- « Chapitre 2 · ? — Il s'ouvrira quand tu auras réclamé »
	allDone: boolean,
}
export type ChapterOptions = {
	nudge: boolean?, -- délai sans progrès écoulé (ObjectivesBookRules.NudgeVisible)
	unseen: { [string]: boolean }?, -- lignes arrivées pendant la partie et pas encore vues
}
export type DailyRow = {
	id: string,
	title: string,
	count: string, -- « 12 / 20 »
	reward: string, -- « Argent + XP » (+ coffre)
	state: "Progress" | "Ready" | "Claimed",
	share: number, -- 0..1
}
export type DailyView = { open: boolean, rows: { DailyRow }, emptyText: string? }
export type StatKey = "Income" | "PerMinute" | "Total"
export type StatRow = {
	key: StatKey,
	icon: string,
	label: string,
	help: string,
	value: string,
	shown: boolean,
	isNew: boolean,
}
export type StatValues = {
	skiersWelcomed: any,
	incomePerMinute: any,
	multFactor: any,
	arrivalsPerMinute: any,
	loop: boolean?, -- boucle du début : €/s montrés seulement quand Léa encaisse seule
}
export type Hint = { pads: { string }, keys: { string }, text: string }

R.Tabs = table.freeze({ "Objectives", "Station" } :: { Tab })
R.StatOrder = table.freeze({ "Income", "PerMinute", "Total" } :: { StatKey })
R.CompactSide = 600 -- px : plus petit côté de l'écran sous lequel le téléphone montre une page à la fois
R.ClaimTimeout = 8 -- s : « Patiente… » au plus ce temps sans réponse du serveur

-- Plaques au sol visées par « Y aller » (ordre de préférence ; noms : Strings.Refonte.Pads.Names). Les objectifs sans
-- endroit (étoiles, nombre de skieurs, chocolats) n'ont qu'un texte.
local GO_PADS: { [string]: { string } } = {
	TraceSlope = { "OpenSlope" },
	OpenStation = { "OpenTBar" },
	BuildRental = { "RentalCabin" },
	BuildCafe = { "CafeCounter", "CafeCrepes", "CafeStove" },
	UpgradeLift = { "TBar1", "TBar2", "TBar3", "TBar4", "TBar5" },
	GroomSlope = { "Garage", "GroomerRestart" },
}

local function fill(template: string, values: { [string]: any }): string
	return Strings.Fill(template, values :: any)
end

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function R.Active(attribute: unknown): boolean
	return attribute == true
end

-- Boucle du début : le menu attend que le serveur ouvre le chapitre 1 (attribut StartGoalsRules.LoopAttribute).
function R.Waiting(player: Player): boolean
	return player:GetAttribute("HandsOn") == true
		and player:GetAttribute("ObjectivesBook") == true
		and player:GetAttribute(StartGoalsRules.LoopAttribute) == nil
end

-- ===== Objectifs =====

function R.ObjectiveText(id: string): string
	local short = (OB.Lines :: any)[id]
	if typeof(short) == "string" then
		return short
	end
	local spec = EconomyRules.GetObjective(id)
	return if spec and typeof(spec.text) == "string" then spec.text else ""
end

-- Prime de l'objectif (Config, montant décidé par le serveur ; lu ici pour l'affichage seulement). Objet offert sans
-- argent : « Cadeau ». Rien : "".
function R.RewardText(id: string): string
	local spec: any = EconomyRules.GetObjective(id)
	if spec == nil then
		return ""
	end
	if finite(spec.reward) and spec.reward > 0 then
		return Format.Money(spec.reward)
	end
	return if spec.gift ~= nil then OB.Gift else ""
end

function R.NextText(id: string): string?
	local step = (OB.Next :: any)[id]
	if typeof(step) ~= "string" or step == "" then
		return nil
	end
	return fill(OB.NextPrefix, { step = step })
end

function R.GoPads(id: string): { string }
	return GO_PADS[id] or {}
end

local function chapterStrings(index: number): (string, string, string)
	local spec = ObjectivesBookRules.Chapter(index)
	local entry = if spec then (OB.Chapters :: any)[spec.key] else nil
	local fallback = fill(OB.ChapterFallback, { n = index })
	if typeof(entry) ~= "table" then
		return fallback, fallback, fallback
	end
	local over = if typeof(entry.Name) == "string"
		then fill(OB.ChapterOver, { n = index, name = entry.Name })
		else fallback
	return over, entry.Title or fallback, entry.Done or entry.Title or fallback
end

-- Vue du chapitre en cours : `claimed` = ObjectivesBookRules.ParseClaimed(attribut ChaptersClaimed), `done` =
-- EconomyRules.ParseCompletedList(attribut ObjectivesDone).
function R.Chapter(claimed: { [number]: boolean }, done: { [string]: any }, options: ChapterOptions?): ChapterView
	local opts: ChapterOptions = options or {}
	local unseen = opts.unseen or {}
	local index = ObjectivesBookRules.CurrentFromClaimed(claimed)
	if index == nil then
		return {
			index = nil,
			over = "",
			title = OB.AllDone,
			lines = {},
			finished = true,
			claimable = false,
			teaser = nil,
			allDone = true,
		}
	end
	local over, title, doneTitle = chapterStrings(index)
	local finished = ObjectivesBookRules.IsFinished(index, done)
	local lines: { LineView } = {}
	for _, line in ObjectivesBookRules.Lines(index, done) do
		local state = line.state :: LineState
		local isNow = state == "Now"
		local nextText = if isNow and opts.nudge == true then R.NextText(line.id) else nil
		table.insert(lines, {
			id = line.id,
			state = state,
			text = if state == "Hidden" then "" else R.ObjectiveText(line.id),
			reward = if state == "Hidden" then "" else R.RewardText(line.id),
			isNew = isNow and unseen[line.id] == true,
			nextText = nextText,
			canGo = nextText ~= nil and #R.GoPads(line.id) > 0,
		})
	end
	return {
		index = index,
		over = over,
		title = if finished then doneTitle else title,
		lines = lines,
		finished = finished,
		claimable = finished,
		teaser = if finished and index < ObjectivesBookRules.Count() then fill(OB.Teaser, { n = index + 1 }) else nil,
		allDone = false,
	}
end

-- Boucle du début, chapitre 1 réclamé : la suite n'existe pas encore dans cette partie ; rien d'impossible n'est montré.
function R.Soon(): ChapterView
	return {
		index = nil,
		over = "",
		title = OB.Soon,
		lines = {},
		finished = true,
		claimable = false,
		teaser = nil,
		allDone = true,
	}
end

-- Ligne du HUD sous l'argent : l'objectif en cours du carnet (le même que la ligne bleue), ou « réclame ta
-- récompense » quand le chapitre est fini ; nil quand il n'y a rien à dire.
function R.HudText(view: ChapterView): string?
	if view.allDone then
		return nil
	end
	if view.finished then
		return OB.Hud.ClaimChapter
	end
	for _, line in view.lines do
		if line.state == "Now" and line.text ~= "" then
			return fill(OB.Hud.Line, { text = line.text })
		end
	end
	return nil
end

-- « Nouveau ! » : l'objectif en cours vient de changer pendant la partie (`ready` : profil chargé et première lecture
-- faite ; la ligne en cours au chargement n'est pas « nouvelle »). Renvoie un NOUVEL ensemble.
function R.Arrived(
	unseen: { [string]: boolean },
	previous: string?,
	current: string?,
	ready: boolean
): { [string]: boolean }
	local result = table.clone(unseen)
	if ready and previous ~= nil and current ~= nil and current ~= previous then
		result[current] = true
	end
	return result
end

-- Ligne en cours d'une vue (nil : aucune).
function R.NowId(view: ChapterView): string?
	for _, line in view.lines do
		if line.state == "Now" then
			return line.id
		end
	end
	return nil
end

-- ===== Quêtes du jour =====

local function rewardOf(row: any): string
	local reward = if typeof(row) == "table" then row.reward else nil
	if typeof(reward) == "table" and typeof(reward.chest) == "string" then
		return OB.Daily.RewardChest
	end
	return OB.Daily.Reward
end

-- Page de droite depuis QuestController.GetViewModel() (quêtes du JOUR seulement). Aucun montant : le serveur ajoute
-- l'argent à la réclamation (réponse `cents`).
function R.Daily(vm: any, loop: boolean?): DailyView
	local minutes = math.max(1, math.floor((ObjectivesBook.DailyOpenAfterSeconds or 300) / 60 + 0.5))
	local locked = if loop then OB.Daily.LockedLoop else fill(OB.Daily.Locked, { n = minutes })
	local model = DailyQuestsRules.FromViewModel(vm, Strings.QuestBook.Rewards :: any, {}, locked)
	local rows: { DailyRow } = {}
	local quests = DailyQuestsRules.Sanitize(model.daily)
	local raw = if typeof(vm) == "table" and typeof(vm.daily) == "table" then vm.daily else {}
	for _, quest in quests do
		local source: any = nil
		for _, entry in raw do
			if typeof(entry) == "table" and entry.id == quest.id then
				source = entry
				break
			end
		end
		local isMoney = DailyQuestsRules.IsMoney(quest.titleKey)
		local count, goal = DailyQuestsRules.Count(quest)
		local function amount(value: number): string
			return if isMoney then Format.MoneyShort(value) else DailyQuestsRules.Group(value)
		end
		table.insert(rows, {
			id = quest.id,
			title = Strings.QuestTitle(
				quest.titleKey,
				if isMoney then Format.Money(goal) else DailyQuestsRules.Group(goal)
			),
			count = fill(Strings.DailyQuests.Count, { n = amount(count), goal = amount(goal) }),
			reward = rewardOf(source),
			state = DailyQuestsRules.State(quest),
			share = DailyQuestsRules.Share(quest),
		})
	end
	local open = typeof(vm) == "table" and vm.open == true
	local emptyText: string? = nil
	if not open then
		emptyText = locked
	elseif #rows == 0 then
		emptyText = OB.Daily.Empty
	elseif DailyQuestsRules.AllClaimed(quests) then
		emptyText = OB.Daily.AllDone
	end
	return { open = open, rows = rows, emptyText = emptyText }
end

-- ===== Ma station : chiffres =====

-- « 3,5 » (une décimale, virgule ; « ,0 » retiré).
function R.Decimal(value: any): string
	if not finite(value) or value <= 0 then
		return "0"
	end
	local tenths = math.floor(value * 10 + 0.5)
	local whole, rest = tenths // 10, tenths % 10
	local head = DailyQuestsRules.Group(whole)
	return if rest == 0 then head else `{head},{rest}`
end

local function shownSet(skiers: any): { [string]: boolean }
	local shown = ObjectivesBookRules.StatsShown(skiers)
	return { Income = shown.income, PerMinute = shown.perMinute, Total = shown.total }
end

function R.Stats(values: StatValues, unseen: { [string]: boolean }?): { StatRow }
	local shown = shownSet(values.skiersWelcomed)
	if values.loop and not (finite(values.incomePerMinute) and values.incomePerMinute > 0) then
		shown.Income = false
	end
	local seen = unseen or {}
	local perSecond =
		IncomeLineRules.PerMinuteAmount(MultDisplayRules.Scaled(values.incomePerMinute, values.multFactor))
	local total = if finite(values.skiersWelcomed) then math.max(0, values.skiersWelcomed) else 0
	local texts: { [string]: string } = {
		Income = fill(OB.Station.PerSecond, { amount = if perSecond ~= "" then perSecond else "0 €" }),
		PerMinute = R.Decimal(values.arrivalsPerMinute),
		Total = DailyQuestsRules.Group(total),
	}
	local rows: { StatRow } = {}
	for _, key in R.StatOrder do
		local words = (OB.Station :: any)[key]
		local isShown = shown[key] == true
		table.insert(rows, {
			key = key,
			icon = words.Icon,
			label = words.Label,
			help = words.Help,
			value = if isShown then texts[key] else OB.Station.Hidden,
			shown = isShown,
			isNew = isShown and seen[key] == true,
		})
	end
	return rows
end

-- Chiffres révélés entre deux lectures de SkiersWelcomed (`ready` géré par l'appelant : `before` nil = première lecture,
-- rien n'est « nouveau »). Renvoie un NOUVEL ensemble.
function R.StatsArrived(before: any, after: any, unseen: { [string]: boolean }): { [string]: boolean }
	local result = table.clone(unseen)
	if before == nil then
		return result
	end
	local old, new = shownSet(before), shownSet(after)
	for _, key in R.StatOrder do
		if new[key] and not old[key] then
			result[key] = true
		end
	end
	return result
end

-- ===== Réclamation du chapitre =====

-- Message d'une réponse ActionResult « ChapterCollect » (montant et coffres venus du SERVEUR).
function R.ClaimMessage(result: any): (string, "Success" | "Error")
	if typeof(result) ~= "table" then
		return OB.ClaimErrors.Default, "Error"
	end
	local n = if finite(result.chapter) then math.floor(result.chapter) else 0
	if result.ok == true then
		local cents = if finite(result.cents) and result.cents > 0 then result.cents else 0
		local chests = if finite(result.chests) and result.chests > 0 then math.floor(result.chests) else 0
		if chests == 0 and typeof(result.chest) == "string" then
			chests = 1
		end
		if chests > 0 and cents <= 0 then
			-- Prime rognée à 0 par le plafond des primes : jamais « +0 € ».
			return fill(OB.ClaimedChestsOnly, {
				n = n,
				chests = if chests == 1 then OB.ChestOne else fill(OB.ChestMany, { n = chests }),
			}),
				"Success"
		end
		if chests > 0 then
			return fill(OB.Claimed, {
				n = n,
				money = Format.Money(cents),
				chests = if chests == 1 then OB.ChestOne else fill(OB.ChestMany, { n = chests }),
			}),
				"Success"
		end
		return fill(OB.ClaimedMoneyOnly, { n = n, money = Format.Money(cents) }), "Success"
	end
	local code = if typeof(result.error) == "string" then result.error else ""
	local text = (OB.ClaimErrors :: any)[code]
	return if typeof(text) == "string" then text else OB.ClaimErrors.Default, "Error"
end

-- ===== Aides, onglets, téléphone =====

function R.Hints(tab: Tab, canClaim: boolean, canGo: boolean): { Hint }
	local W = OB.Hints
	local hints: { Hint } = {
		{ pads = { "ButtonL1", "ButtonR1" }, keys = { "Left", "Right" }, text = W.Tabs },
	}
	if tab == "Objectives" then
		if canClaim then
			table.insert(hints, { pads = { "ButtonA" }, keys = { Strings.DailyQuests.Hints.Click }, text = W.Claim })
		elseif canGo then
			table.insert(hints, { pads = { "ButtonA" }, keys = { Strings.DailyQuests.Hints.Click }, text = W.Go })
		end
	end
	-- Clavier : aucune touche (le bouton « ? » se clique) ; manette : Triangle.
	table.insert(hints, { pads = { "ButtonY" }, keys = {} :: { string }, text = W.Help })
	table.insert(hints, { pads = { "ButtonB" }, keys = { "Backspace" }, text = W.Close })
	return hints
end

-- Une page à la fois : écran tactile dont le plus petit côté est sous CompactSide pixels (téléphone).
function R.Compact(device: string?, viewport: Vector2?): boolean
	if device ~= "Touch" or typeof(viewport) ~= "Vector2" then
		return false
	end
	local side = math.min(viewport.X, viewport.Y)
	return side > 0 and side < R.CompactSide
end

function R.NextTab(current: Tab, direction: number): Tab
	local index = table.find(R.Tabs, current) or 1
	local count = #R.Tabs
	local target = ((index - 1 + (if direction < 0 then -1 else 1)) % count) + 1
	return R.Tabs[target]
end

-- ===== Style « UI Style Sheet » (planche validée par le créateur le 2026-12-17) =====

-- Jauge segmentée (XP du niveau, progression des quêtes) : `count` cases, donc `count - 1` traits de séparation. Nombre
-- de traits couverts par le remplissage (les autres restent cachés : la partie vide de la jauge reste lisse).
function R.GaugeLit(share: any, count: number): number
	if not finite(share) or count < 2 then
		return 0
	end
	return math.clamp(math.floor(share * count + 1e-9), 0, count - 1)
end

-- Bouton de la récompense du chapitre : caché (tout est fini), gris à cadenas (chapitre pas fini), vert (« RÉCLAMER »),
-- ou vert en attente (« Patiente… », réponse du serveur attendue).
export type ClaimLook = "Hidden" | "Locked" | "Ready" | "Pending"

function R.ClaimLook(view: ChapterView?, pending: boolean): ClaimLook
	if view == nil or view.allDone or view.index == nil then
		return "Hidden"
	end
	if not view.claimable then
		return "Locked"
	end
	return if pending then "Pending" else "Ready"
end

return table.freeze(R)
