--!strict
-- ObjectivesBookRules : règles PURES du menu Objectifs en chapitres et des chiffres de Ma station (maquettes du
-- 2026-12-17, Config/ObjectivesBook). Propriétaire : lead-luau-developer. Tests : tests/unit/ObjectivesBook.spec.
--
-- Module PUR (serveur, client, tests) : aucune Instance, aucune horloge (`now` passé par l'appelant), aucun hasard.
--
-- Chapitres :
-- - Un objectif réussi est lu dans l'ensemble sauvegardé `objectivesCompleted` (id -> os.time()), écrit SEULEMENT par
--   Services/ObjectiveService. La récompense d'un chapitre réclamée y est notée par un REPÈRE « ObjBookChapter<n> »
--   (même place que NewStartEconomy.CafeMarkerId : aucun nouveau champ de sauvegarde, jamais compté comme objectif par
--   EconomyRules.CompletedCount / CompletedList qui ne lisent que la Config).
-- - Chapitre en cours = le premier chapitre dont la récompense n'est pas réclamée. On ne voit qu'un chapitre à la fois.
-- - Ligne d'un objectif : "Done" (réussi), "Now" (le premier non réussi et pas en attente), "Hidden" (« ? » gris :
--   objectif suivant, ou en attente d'un palier, Utilities/ObjectiveGate).
-- - Réclamation : chapitre connu, chapitre EN COURS, tous ses objectifs réussis, pas déjà réclamé. Le serveur pose le
--   repère AVANT de payer et l'enlève si l'argent est refusé (comme ObjectiveService.Complete, E2-01).
--
-- API :
--   ObjectivesBookRules.MaxChapters
--   ObjectivesBookRules.Count(): number
--   ObjectivesBookRules.Chapter(index): Config.Chapter?
--   ObjectivesBookRules.MarkerId(index): string
--   ObjectivesBookRules.Claimed(completed): { [number]: boolean }
--   ObjectivesBookRules.Current(completed): number?                        -- nil : tous réclamés
--   ObjectivesBookRules.Lines(index, done, deferred?): { Line }
--   ObjectivesBookRules.IsFinished(index, done): boolean
--   ObjectivesBookRules.CanClaim(completed, index): (boolean, ClaimRefusal?)
--   ObjectivesBookRules.ChapterCents(index, live, savedRef, customerEarned, bonusEarned): (number, boolean)
--   ObjectivesBookRules.DailyMinutes(difficulty): number
--   ObjectivesBookRules.LiveIncome(base, factor): number?
--   ObjectivesBookRules.LiveCents(minutes, live, savedRef, customerEarned, bonusEarned): (number, boolean)
--   ObjectivesBookRules.ClaimedAttribute(completed): string / ParseClaimed(text): { [number]: boolean }
--   ObjectivesBookRules.NudgeVisible(now, lastProgressAt): boolean
--   ObjectivesBookRules.StatsShown(skiersWelcomed): Stats
--   ObjectivesBookRules.Check(): { string }                                -- erreurs de Config (vide = OK)

local Config = script.Parent.Parent.Config
local Economy = require(Config.Economy)
local ObjectivesBook = require(Config.ObjectivesBook)
local ChestRules = require(script.Parent.ChestRules)
local QuestRules = require(script.Parent.QuestRules)
local StartGoalsRules = require(script.Parent.StartGoalsRules)

export type LineState = "Done" | "Now" | "Hidden"
export type Line = { id: string, state: LineState }
export type ClaimRefusal = "Unknown" | "NotCurrent" | "NotFinished" | "AlreadyClaimed"
export type Stats = { income: boolean, perMinute: boolean, total: boolean }

local MARKER_PREFIX = "ObjBookChapter"

local ObjectivesBookRules = {}

ObjectivesBookRules.MaxChapters = 8 -- borne du FORMAT (Remote ChapterCollect, attribut) ; la Config en a moins

function ObjectivesBookRules.Count(): number
	return math.min(#ObjectivesBook.Chapters, ObjectivesBookRules.MaxChapters)
end

local function validIndex(index: unknown): boolean
	return typeof(index) == "number"
		and index == index
		and index % 1 == 0
		and index >= 1
		and index <= ObjectivesBookRules.Count()
end

function ObjectivesBookRules.Chapter(index: unknown): ObjectivesBook.Chapter?
	if not validIndex(index) then
		return nil
	end
	return ObjectivesBook.Chapters[index :: number]
end

function ObjectivesBookRules.MarkerId(index: number): string
	return MARKER_PREFIX .. tostring(index)
end

function ObjectivesBookRules.Claimed(completed: { [string]: any }?): { [number]: boolean }
	local claimed: { [number]: boolean } = {}
	if typeof(completed) ~= "table" then
		return claimed
	end
	for index = 1, ObjectivesBookRules.Count() do
		if (completed :: any)[ObjectivesBookRules.MarkerId(index)] ~= nil then
			claimed[index] = true
		end
	end
	return claimed
end

-- Premier chapitre non réclamé (on ne voit jamais plus d'un chapitre). nil : tous réclamés.
function ObjectivesBookRules.Current(completed: { [string]: any }?): number?
	local claimed = ObjectivesBookRules.Claimed(completed)
	for index = 1, ObjectivesBookRules.Count() do
		if not claimed[index] then
			return index
		end
	end
	return nil
end

-- `done` : ensemble des objectifs réussis (clé -> valeur non nil : objectivesCompleted côté serveur, ou
-- EconomyRules.ParseCompletedList côté client). `deferred` : ObjectiveGate.Deferred (serveur) ou rien (client).
function ObjectivesBookRules.Lines(index: unknown, done: { [string]: any }, deferred: { [string]: boolean }?): { Line }
	local spec = ObjectivesBookRules.Chapter(index)
	local lines: { Line } = {}
	if spec == nil then
		return lines
	end
	local nowGiven = false
	for _, id in spec.objectives do
		local state: LineState
		if done[id] ~= nil then
			state = "Done"
		elseif not nowGiven and not (deferred ~= nil and deferred[id] == true) then
			state = "Now"
			nowGiven = true
		else
			state = "Hidden"
		end
		table.insert(lines, { id = id, state = state })
	end
	return lines
end

function ObjectivesBookRules.IsFinished(index: unknown, done: { [string]: any }): boolean
	local spec = ObjectivesBookRules.Chapter(index)
	if spec == nil then
		return false
	end
	for _, id in spec.objectives do
		if done[id] == nil then
			return false
		end
	end
	return true
end

function ObjectivesBookRules.CanClaim(completed: { [string]: any }, index: unknown): (boolean, ClaimRefusal?)
	if ObjectivesBookRules.Chapter(index) == nil then
		return false, "Unknown"
	end
	local n = index :: number
	if completed[ObjectivesBookRules.MarkerId(n)] ~= nil then
		return false, "AlreadyClaimed"
	end
	if ObjectivesBookRules.Current(completed) ~= n then
		return false, "NotCurrent"
	end
	if not ObjectivesBookRules.IsFinished(n, completed) then
		return false, "NotFinished"
	end
	return true, nil
end

-- Recette en direct en centimes par minute, lue dans les attributs posés par le SERVEUR (IncomePerMinute × MultFactor,
-- comme ChestService.currentIncome) ; nil si inconnue. Facteur absent ou < 1 : 1.
function ObjectivesBookRules.LiveIncome(base: unknown, factor: unknown): number?
	if typeof(base) ~= "number" or base ~= base or base <= 0 or base == math.huge then
		return nil
	end
	local f = if typeof(factor) == "number"
			and factor == factor
			and factor >= 1
			and factor < math.huge
		then factor :: number
		else 1
	return math.min((base :: number) * f, 2 ^ 53 - 1)
end

-- Argent en CENTIMES pour `minutes` de recette EN DIRECT (attribut IncomePerMinute × MultFactor, posés par le
-- serveur ; ou la référence du hors ligne si elle est plus grande, comme le prix des coffres, ChestRules.PriceIncome), arrondi en
-- dessous à 10 € et rogné par le plafond des primes (35 % de la recette des clients) : QuestRules.QuestCents. Renvoie
-- (centimes, rogné ?). 0 si aucune recette connue ou si le plafond est atteint.
function ObjectivesBookRules.LiveCents(
	minutes: number,
	live: unknown,
	savedRef: unknown,
	customerEarned: number,
	bonusEarned: number
): (number, boolean)
	local income = ChestRules.PriceIncome(live, savedRef) or 0
	return QuestRules.QuestCents(minutes, income, customerEarned, bonusEarned)
end

function ObjectivesBookRules.ChapterCents(
	index: unknown,
	live: unknown,
	savedRef: unknown,
	customerEarned: number,
	bonusEarned: number
): (number, boolean)
	local spec = ObjectivesBookRules.Chapter(index)
	if spec == nil then
		return 0, false
	end
	return ObjectivesBookRules.LiveCents(spec.rewardMinutes, live, savedRef, customerEarned, bonusEarned)
end

function ObjectivesBookRules.DailyMinutes(difficulty: unknown): number
	local value = (ObjectivesBook.DailyRewardMinutes :: any)[difficulty]
	if typeof(value) ~= "number" or value ~= value or value <= 0 then
		return 0
	end
	return math.min(value, 10) -- même plafond absolu que les quêtes (QA G1 M2 : refMinutes <= 10)
end

-- Attribut Player ChaptersClaimed : « 1,2 » (ordre croissant), "" si aucun.
function ObjectivesBookRules.ClaimedAttribute(completed: { [string]: any }?): string
	local claimed = ObjectivesBookRules.Claimed(completed)
	local parts: { string } = {}
	for index = 1, ObjectivesBookRules.Count() do
		if claimed[index] then
			table.insert(parts, tostring(index))
		end
	end
	return table.concat(parts, ",")
end

-- Lecture méfiante de l'attribut (client) : seuls les numéros de chapitre connus sont gardés.
function ObjectivesBookRules.ParseClaimed(text: unknown): { [number]: boolean }
	local claimed: { [number]: boolean } = {}
	if typeof(text) ~= "string" or #text > 64 then
		return claimed
	end
	for part in string.gmatch(text, "[^,]+") do
		local n = tonumber(part)
		if n ~= nil and validIndex(n) then
			claimed[n] = true
		end
	end
	return claimed
end

-- Chapitre en cours vu du client (attribut ChaptersClaimed déjà lu).
function ObjectivesBookRules.CurrentFromClaimed(claimed: { [number]: boolean }): number?
	for index = 1, ObjectivesBookRules.Count() do
		if not claimed[index] then
			return index
		end
	end
	return nil
end

-- « Y aller » : seulement après NudgeAfterSeconds sans aucun objectif réussi (`lastProgressAt` : dernier objectif
-- réussi ou ouverture de la partie, horloge choisie par l'appelant).
function ObjectivesBookRules.NudgeVisible(now: number, lastProgressAt: number): boolean
	if typeof(now) ~= "number" or typeof(lastProgressAt) ~= "number" then
		return false
	end
	return now - lastProgressAt >= ObjectivesBook.NudgeAfterSeconds
end

-- Ma station : chiffres visibles pour ce nombre de skieurs accueillis (€/s toujours).
function ObjectivesBookRules.StatsShown(skiersWelcomed: unknown): Stats
	local skiers = if typeof(skiersWelcomed) == "number" and skiersWelcomed == skiersWelcomed
		then skiersWelcomed :: number
		else 0
	return {
		income = true,
		perMinute = skiers >= ObjectivesBook.PerMinuteAfterSkiers,
		total = skiers >= ObjectivesBook.TotalAfterSkiers,
	}
end

-- Contrôle de la Config : identifiants connus de Config/Economy.Objectives, aucun doublon, 3 à 5 objectifs par
-- chapitre, minutes dans ]0 ; 10], coffres entiers >= 0, repères sauvegardables (longueur, format).
function ObjectivesBookRules.Check(): { string }
	local errors: { string } = {}
	local known: { [string]: boolean } = {}
	for _, objective in Economy.Objectives do
		known[objective.id] = true
	end
	for _, id in StartGoalsRules.Ids do
		known[id] = true -- objectifs de la boucle du début
	end
	if #ObjectivesBook.Chapters < 1 or #ObjectivesBook.Chapters > ObjectivesBookRules.MaxChapters then
		table.insert(
			errors,
			`nombre de chapitres {#ObjectivesBook.Chapters} hors de 1..{ObjectivesBookRules.MaxChapters}`
		)
	end
	local seen: { [string]: string } = {}
	for index, spec in ObjectivesBook.Chapters do
		if #spec.objectives < 3 or #spec.objectives > 5 then
			table.insert(errors, `{spec.key} : {#spec.objectives} objectifs (3 à 5 attendus)`)
		end
		for _, id in spec.objectives do
			if not known[id] then
				table.insert(errors, `{spec.key} : objectif inconnu {id}`)
			end
			if seen[id] ~= nil then
				table.insert(errors, `{spec.key} : {id} déjà dans {seen[id]}`)
			end
			seen[id] = spec.key
		end
		if not (spec.rewardMinutes > 0 and spec.rewardMinutes <= 10) then
			table.insert(errors, `{spec.key} : rewardMinutes {spec.rewardMinutes} hors de ]0 ; 10]`)
		end
		if spec.chests < 0 or spec.chests % 1 ~= 0 then
			table.insert(errors, `{spec.key} : chests {spec.chests} invalide`)
		end
		local marker = ObjectivesBookRules.MarkerId(index)
		if #marker > 32 or string.match(marker, "^%a[%w_]*$") == nil then
			table.insert(errors, `{spec.key} : repère {marker} non sauvegardable`)
		end
		if known[marker] then
			table.insert(errors, `{spec.key} : repère {marker} = un objectif`)
		end
	end
	return errors
end

return table.freeze(ObjectivesBookRules)
