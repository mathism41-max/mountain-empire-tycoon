--!strict
-- DailyQuestsRules : règles PURES de la page « Du jour » du carnet de Steve (quêtes du jour, DEC-089, DEC-090, DEC-113 A, DEC-118 L) : modèle assaini, état d'une quête, quête mise en avant, compte, temps avant la remise à zéro, aides de touches. Propriétaire : ui-ux.
-- Aucune Instance, aucun service : lisible par les tests (tests/unit/LaunchShopUi.spec.luau). Vue : UI/DailyQuestsView.
-- Règles :
-- - Le serveur décide : « Réclamer » n'apparaît que si `done` est vrai (jamais déduit du compte affiché) et que la
--   quête n'est pas déjà réclamée.
-- - L'ordre reçu est gardé (jamais de ligne qui saute sous le curseur après une réclamation).
-- - Mise en avant (passe anti-IA, MENUS_V2 §9 : une seule chose en grand) : la ligne choisie, sinon la 1re quête à
--   réclamer, sinon la quête en cours la plus avancée, sinon la 1re.

local DailyQuestsRules = {}

export type Quest = {
	id: string,
	titleKey: string,
	progress: number,
	goal: number,
	rewardText: string?,
	done: boolean,
	claimed: boolean,
}
export type QuestState = "Progress" | "Ready" | "Claimed"
export type Hint = { pads: { string }, keys: { string }, text: string }

DailyQuestsRules.MaxShown = 6 -- 3 à 5 prévues ; au-delà, la page ne tient plus à 2-3 m
-- Quêtes dont l'objectif est un montant en CENTIMES (QUETES_V2 §3 : « Gagne {n} € auprès de tes clients »).
DailyQuestsRules.MoneyKeys = table.freeze({ QJ20 = true, QH08 = true, QH11 = true } :: { [string]: boolean })
-- Une réclamation reste « en cours » au plus ce temps sans réponse (le bouton redevient actif).
DailyQuestsRules.ClaimTimeout = 6

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Liste assainie : entrées bien formées seulement (id et titleKey chaînes, nombres finis), une par id, ordre gardé,
-- au plus MaxShown. Les compteurs négatifs valent 0 ; un objectif nul ou absent vaut 1.
function DailyQuestsRules.Sanitize(list: any): { Quest }
	local result: { Quest } = {}
	if typeof(list) ~= "table" then
		return result
	end
	local seen: { [string]: boolean } = {}
	for _, entry in list do
		if #result >= DailyQuestsRules.MaxShown then
			break
		end
		if
			typeof(entry) == "table"
			and typeof(entry.id) == "string"
			and entry.id ~= ""
			and typeof(entry.titleKey) == "string"
			and not seen[entry.id]
		then
			seen[entry.id] = true
			local goal = if finite(entry.goal) and entry.goal >= 1 then math.floor(entry.goal) else 1
			local progress = if finite(entry.progress) then math.max(0, math.floor(entry.progress)) else 0
			table.insert(result, {
				id = entry.id,
				titleKey = entry.titleKey,
				progress = progress,
				goal = goal,
				rewardText = if typeof(entry.rewardText) == "string" and entry.rewardText ~= ""
					then entry.rewardText
					else nil,
				done = entry.done == true,
				claimed = entry.claimed == true,
			})
		end
	end
	return result
end

function DailyQuestsRules.State(quest: Quest): QuestState
	if quest.claimed then
		return "Claimed"
	elseif quest.done then
		return "Ready"
	end
	return "Progress"
end

-- Compte affiché (progression bornée à l'objectif ; une quête faite affiche l'objectif atteint).
function DailyQuestsRules.Count(quest: Quest): (number, number)
	if quest.done or quest.claimed then
		return quest.goal, quest.goal
	end
	return math.clamp(quest.progress, 0, quest.goal), quest.goal
end

-- Part faite 0..1.
function DailyQuestsRules.Share(quest: Quest): number
	local count, goal = DailyQuestsRules.Count(quest)
	return if goal > 0 then math.clamp(count / goal, 0, 1) else 1
end

-- Quête mise en avant (voir l'en-tête). `selectedId` : ligne survolée, touchée ou choisie.
function DailyQuestsRules.Focus(list: { Quest }, selectedId: string?): string?
	if selectedId then
		for _, quest in list do
			if quest.id == selectedId then
				return quest.id
			end
		end
	end
	for _, quest in list do
		if DailyQuestsRules.State(quest) == "Ready" then
			return quest.id
		end
	end
	local best: Quest? = nil
	for _, quest in list do
		if DailyQuestsRules.State(quest) == "Progress" then
			if best == nil or DailyQuestsRules.Share(quest) > DailyQuestsRules.Share(best :: Quest) then
				best = quest
			end
		end
	end
	if best then
		return best.id
	end
	return if list[1] then list[1].id else nil
end

-- Ligne sélectionnée à l'ouverture (manette) : la 1re à réclamer, sinon la 1re de la liste.
function DailyQuestsRules.FirstChoice(list: { Quest }): string?
	for _, quest in list do
		if DailyQuestsRules.State(quest) == "Ready" then
			return quest.id
		end
	end
	return if list[1] then list[1].id else nil
end

function DailyQuestsRules.ReadyCount(list: { Quest }): number
	local count = 0
	for _, quest in list do
		if DailyQuestsRules.State(quest) == "Ready" then
			count += 1
		end
	end
	return count
end

-- Toutes les quêtes réclamées (et au moins une quête) : page « Tout est fait ».
function DailyQuestsRules.AllClaimed(list: { Quest }): boolean
	if #list == 0 then
		return false
	end
	for _, quest in list do
		if not quest.claimed then
			return false
		end
	end
	return true
end

-- Quêtes passées à « réclamée » entre deux modèles (tampon qui s'imprime, son de récompense).
function DailyQuestsRules.NewlyClaimed(before: { [string]: boolean }, list: { Quest }): { string }
	local result: { string } = {}
	for _, quest in list do
		if quest.claimed and before[quest.id] == false then
			table.insert(result, quest.id)
		end
	end
	return result
end

-- État « réclamée » de chaque quête (pour NewlyClaimed au modèle suivant).
function DailyQuestsRules.ClaimedSet(list: { Quest }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, quest in list do
		set[quest.id] = quest.claimed
	end
	return set
end

-- Secondes réelles avant la remise à zéro (0 si passée ou inconnue).
function DailyQuestsRules.Remaining(resetsAt: any, now: number): number
	if not finite(resetsAt) or not finite(now) then
		return 0
	end
	return math.max(0, math.floor(resetsAt - now))
end

-- Durée en heures et minutes entières (minutes arrondies au-dessus : « 1 min » jusqu'à la dernière seconde ; 0 =
-- moins d'une seconde restante).
function DailyQuestsRules.Split(seconds: number): (number, number)
	local total = if finite(seconds) then math.max(0, seconds) else 0
	local minutes = math.ceil(total / 60)
	return minutes // 60, minutes % 60
end

-- Chiffres groupés par 3 avec une espace fine insécable (« 1 000 »).
function DailyQuestsRules.Group(value: number): string
	-- Groupes de 3 chiffres séparés par une espace fine insécable (U+202F, 3 octets), découpés de gauche à droite :
	-- string.reverse inverserait aussi les octets du séparateur (corrigé le 2026-12-10, LaunchShopUi.spec).
	local digits = string.format("%d", math.max(0, math.floor(value)))
	local head = #digits % 3
	local parts = {}
	if head > 0 then
		table.insert(parts, string.sub(digits, 1, head))
	end
	for i = head + 1, #digits, 3 do
		table.insert(parts, string.sub(digits, i, i + 2))
	end
	return table.concat(parts, "\u{202F}")
end

function DailyQuestsRules.IsMoney(titleKey: string): boolean
	return DailyQuestsRules.MoneyKeys[titleKey] == true
end

-- Aides de touches : Croix réclame (si la ligne choisie est prête), croix haut / bas change de ligne, L1 / R1 vers
-- l'Histoire (si l'onglet existe), Rond / Retour arrière ferme. `words` : Claim, Choose, Tabs, Close, Click.
function DailyQuestsRules.Hints(canClaim: boolean, hasStory: boolean, words: { [string]: string }): { Hint }
	local hints: { Hint } = {}
	if hasStory then
		table.insert(hints, { pads = { "ButtonL1", "ButtonR1" }, keys = { "Left", "Right" }, text = words.Tabs })
	end
	table.insert(hints, { pads = { "DPadUp", "DPadDown" }, keys = {}, text = words.Choose })
	if canClaim then
		table.insert(hints, { pads = { "ButtonA" }, keys = { words.Click }, text = words.Claim })
	end
	table.insert(hints, { pads = { "ButtonB" }, keys = { "Backspace" }, text = words.Close })
	return hints
end

-- ===== Branchement sur Controllers/QuestController (ui-ux, 2026-12-11 ; UI/DailyQuestsBook) =====

export type RewardWords = {
	Shards: string,
	Xp: string,
	Minutes: string,
	Boosts: { [string]: string },
	BoostMany: string,
	Sep: string,
}
export type BookModel = { daily: { Quest }, resetsAt: number?, emptyText: string? }

local function fill(template: string, values: { [string]: any }): string
	return (
		string.gsub(template, "{(%w+)}", function(key: string): string?
			local value = values[key]
			return if value ~= nil then tostring(value) else nil
		end)
	)
end

local function positive(value: any): boolean
	return finite(value) and value > 0
end

-- Texte de la récompense d'une quête (QuestController.QuestReward : minutes, xpShare, shards, chest, boost,
-- boostCount) : coffre, éclats, boost de repli, minutes de recettes, part d'XP, dans cet ordre, séparés par `words.Sep`.
-- `chestNames` : nom par genre de coffre (Strings.Chest.Kinds). nil si la quête ne donne rien de lisible.
function DailyQuestsRules.RewardText(reward: any, words: RewardWords, chestNames: { [string]: string }): string?
	if typeof(reward) ~= "table" then
		return nil
	end
	local parts: { string } = {}
	if typeof(reward.chest) == "string" and typeof(chestNames[reward.chest]) == "string" then
		table.insert(parts, chestNames[reward.chest])
	end
	if positive(reward.shards) then
		table.insert(parts, fill(words.Shards, { n = math.floor(reward.shards) }))
	end
	if typeof(reward.boost) == "string" and typeof(words.Boosts[reward.boost]) == "string" then
		local name = words.Boosts[reward.boost]
		local count = if positive(reward.boostCount) then math.floor(reward.boostCount) else 1
		table.insert(parts, if count > 1 then fill(words.BoostMany, { name = name, n = count }) else name)
	end
	if positive(reward.minutes) then
		table.insert(parts, fill(words.Minutes, { n = math.floor(reward.minutes) }))
	end
	if positive(reward.xpShare) then
		table.insert(parts, fill(words.Xp, { n = math.max(1, math.floor(reward.xpShare * 100 + 0.5)) }))
	end
	if #parts == 0 then
		return nil
	end
	return table.concat(parts, words.Sep)
end

-- Clé de titre (Strings.Quests) : « Quests.QJ01 » -> « QJ01 » ; une clé déjà courte est gardée.
function DailyQuestsRules.TitleKey(titleKey: any, id: string): string
	if typeof(titleKey) == "string" and titleKey ~= "" then
		local short = string.match(titleKey, "^Quests%.(.+)$")
		return short or titleKey
	end
	return id
end

-- Modèle de la page « Du jour » depuis QuestController.GetViewModel() : quêtes du JOUR seulement (la semaine a son
-- propre écran, carnet de Marcel), titre court, récompense écrite. Tableau pas encore ouvert par le serveur
-- (`open` faux) : liste vide et `lockedText` (la page dit quand les quêtes arrivent, jamais un écran muet).
function DailyQuestsRules.FromViewModel(
	vm: any,
	words: RewardWords,
	chestNames: { [string]: string },
	lockedText: string
): BookModel
	if typeof(vm) ~= "table" or vm.open ~= true then
		return { daily = {}, resetsAt = nil, emptyText = lockedText }
	end
	local daily: { Quest } = {}
	if typeof(vm.daily) == "table" then
		for _, row in vm.daily do
			if typeof(row) == "table" and typeof(row.id) == "string" then
				table.insert(daily, {
					id = row.id,
					titleKey = DailyQuestsRules.TitleKey(row.titleKey, row.id),
					progress = if finite(row.progress) then row.progress else 0,
					goal = if finite(row.goal) then row.goal else 1,
					rewardText = DailyQuestsRules.RewardText(row.reward, words, chestNames),
					done = row.done == true,
					claimed = row.claimed == true,
				})
			end
		end
	end
	return { daily = daily, resetsAt = if finite(vm.resetsAt) then vm.resetsAt else nil, emptyText = nil }
end

-- Intercalaires du journal (UI/StoryJournal) : `pages` pages du journal, plus « Du jour » en dernier si `hasDaily`.
-- Renvoie l'onglet visé (1..total) en tournant aux deux bouts, et vrai si c'est « Du jour ».
function DailyQuestsRules.JournalTab(index: number, pages: number, hasDaily: boolean): (number, boolean)
	local total = pages + (if hasDaily then 1 else 0)
	if total <= 0 then
		return 1, false
	end
	local target = ((math.floor(index) - 1) % total) + 1
	return target, hasDaily and target == total
end

-- Retour de « Du jour » vers le journal : L1 / flèche gauche -> dernière page, R1 / flèche droite -> 1re page.
function DailyQuestsRules.BackTab(direction: number?, pages: number): number
	if typeof(direction) == "number" and direction < 0 then
		return math.max(1, pages)
	end
	return 1
end

return table.freeze(DailyQuestsRules)
