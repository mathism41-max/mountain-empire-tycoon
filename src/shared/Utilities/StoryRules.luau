--!strict
-- StoryRules : règles PURES de l'histoire (chapitres ouverts, état des missions, réussites, repli de la mission 1.3, accusé de cinématique, grandeurs des chapitres 2 à 7) et des trouvailles d'Émile (tirage, anti-malchance, plafonds D11), sauvegarde et attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance ; le hasard est INJECTÉ (`roll` dans [0, 1[) : le serveur tire avec Random, les tests avec une
-- graine. Testé par tests/unit/Story.spec. Montants en CENTIMES ENTIERS.
-- Références : GDD v1.4 §11.3 à §11.6, DEC-031 point 2, DEC-032, docs/narrative/CHAPITRE_01_HERITAGE.md §3, §5, §8.
--
-- Trouvaille (GDD §11.3) :
--   1. argent voulu si le compteur anti-malchance >= PityAfterMisses (après une mission sans argent) OU roll < Chance ;
--   2. montant = RevenueMinutes du revenu clients récent (moyenne des RevenueWindowSeconds dernières secondes de station
--      ouverte, mesurée par le serveur), arrondi à RoundCents en dessous ;
--   3. plafonds : EarlyCapCents tant que la station a été ouverte moins de EarlyOpenSeconds (cumul) ; plafond D11 : les
--      primes (objectifs + trouvailles, stats.bonusEarned) ne dépassent jamais MaxBonusShare de l'argent gagné à vie
--      (clients + primes), trouvaille comprise ;
--   4. sous MinCents : pas d'argent, c'est un souvenir, compté « sans argent » pour l'anti-malchance.

local Economy = require(script.Parent.Parent.Config.Economy)
local HeritageTypes = require(script.Parent.Parent.Types.Heritage)
local Limits = require(script.Parent.Parent.Config.Limits)
local RenownRules = require(script.Parent.RenownRules)
local Story = require(script.Parent.Parent.Config.Story)
local StoryTypes = require(script.Parent.Parent.Types.Story)

type MissionState = StoryTypes.MissionState
type StoryData = StoryTypes.StoryData
type EncodedStory = StoryTypes.EncodedStory
type FindRecord = StoryTypes.FindRecord
type FindDraw = StoryTypes.FindDraw
type Facts = StoryTypes.Facts
type Condition = StoryTypes.Condition
type OpenSnapshot = StoryTypes.OpenSnapshot

-- État lu par l'évaluation des missions (tables du profil, jamais modifiées ici).
export type EvalInput = {
	story: StoryData,
	objectives: { [string]: number }, -- objectivesCompleted (id -> os.time())
	heritage: HeritageTypes.SavedStates, -- profile.Data.heritage
	now: number, -- os.time() serveur
	-- Chapitres 2 à 7 (absents : chapitre 1 seulement, comme avant) :
	pads: { [string]: number }?, -- onboarding.pads (ouverture du chapitre 2)
	facts: Facts?, -- grandeurs du profil (Utilities/StoryFacts.Of)
	opened: { [string]: OpenSnapshot }?, -- missions vues « en cours » dans la session (attentes, skieurs)
	-- Objectifs en attente (achat encore caché, Utilities/ObjectiveGate.Deferred) : ne bloquent pas une mission qui a
	-- d'autres étapes ; une mission faite seulement d'objectifs en attente attend. Absent : comme avant.
	deferred: { [string]: boolean }?,
}

-- Entrée du tirage d'une trouvaille.
export type FindInput = {
	roll: number, -- [0, 1[ (Random:NextNumber() côté serveur)
	pity: number, -- missions de suite sans argent avant celle-ci
	revenueCents: number, -- revenu clients récent sur RevenueMinutes (RecentRevenue)
	openSeconds: number, -- secondes de station ouverte cumulées (stats.openSeconds)
	customerEarned: number, -- centimes gagnés à vie auprès des clients (stats.customerEarned)
	bonusEarned: number, -- centimes gagnés à vie en primes et trouvailles (stats.bonusEarned)
	-- Test PS5 du 14/12 : €/s affichés sans la Fête (centimes / s, EconomyRules.IncomePerSecondRef) ; nil : économie
	-- multiplicative éteinte, montant d'avant.
	incomePerSecond: number?,
}

local FINDS = Economy.StoryFinds
local CLEARED = HeritageTypes.CLEARED
local INT_MAX = 2 ^ 53
local SHARE_SCALE = 10_000

local StoryRules = {}

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and math.floor(value) == value and value >= min and value <= max
end

-- Identifiant sauvegardable (même format que les objectifs) : lettre puis lettres/chiffres/_, 1..32 caractères.
local function isKey(value: unknown): boolean
	return typeof(value) == "string"
		and #value >= 1
		and #value <= Limits.ObjectiveIdMaxLength
		and string.match(value, "^%a[%w_]*$") ~= nil
end

function StoryRules.Empty(): StoryData
	return { done = {}, finds = {}, pity = 0, souvenirs = 0, gains = {}, waits = {} }
end

-- Toutes les conditions remplies (liste vide ou absente : vrai ; grandeurs absentes : 0).
function StoryRules.FactsMet(facts: Facts?, conditions: { Condition }?): boolean
	for _, condition in conditions or {} do
		local value = if facts then facts[condition.fact] else nil
		if (value or 0) < condition.atLeast then
			return false
		end
	end
	return true
end

-- Chapitre en cours = le dernier ouvert de Config/Story.Chapters, dans l'ordre (chacun exige le précédent). Chapitre 1
-- toujours ouvert ; 2 : bouton « Notebook » acheté (`pads` = onboarding.pads, DEC-052 / DEC-053) ; 3 et suivants :
-- palier `opensWhen` atteint ET `afterMission` réussie, ou `orWhen` atteint (`story`, `facts` ; absents : fermés).
function StoryRules.ChapterOf(pads: { [string]: number }?, story: StoryData?, facts: Facts?): number
	local current = 1
	for _, chapter in Story.Chapters do
		if chapter.number > 1 then
			local open: boolean
			local pad = chapter.opensOnPad
			if pad ~= nil then
				open = pads ~= nil and pads[pad] ~= nil
			elseif story == nil or facts == nil then
				open = false
			else
				local last = chapter.afterMission
				local chained = chapter.opensWhen ~= nil
					and StoryRules.FactsMet(facts, chapter.opensWhen)
					and (last == nil or story.done[last] ~= nil)
				open = chained or (chapter.orWhen ~= nil and StoryRules.FactsMet(facts, chapter.orWhen))
			end
			if not open then
				break
			end
		end
		current = chapter.number
	end
	return current
end

function StoryRules.GetMission(id: unknown): Story.MissionSpec?
	if typeof(id) ~= "string" then
		return nil
	end
	return Story.Missions[id]
end

-- ===== Missions =====

local function allDone(story: StoryData, ids: { string }): boolean
	for _, id in ids do
		if story.done[id] == nil then
			return false
		end
	end
	return true
end

-- État d'une mission : Done (réussie), Open (prérequis réussis, ou repli), Locked.
function StoryRules.MissionState(input: EvalInput, id: string): MissionState
	local spec = Story.Missions[id]
	if spec == nil then
		return "Locked"
	end
	if input.story.done[id] ~= nil then
		return "Done"
	end
	-- Une mission ne s'ouvre jamais avant son chapitre (chapitre 1 : toujours ouvert).
	if spec.chapter > 1 and StoryRules.ChapterOf(input.pads, input.story, input.facts) < spec.chapter then
		return "Locked"
	end
	if allDone(input.story, spec.opensAfter) then
		return "Open"
	end
	if spec.orOpensWhen ~= nil and StoryRules.FactsMet(input.facts, spec.orOpensWhen) then
		return "Open"
	end
	local fallback = spec.fallback
	if fallback and allDone(input.story, fallback.requires) then
		local since = input.objectives[fallback.afterObjective]
		if
			since ~= nil
			and input.objectives[fallback.unlessObjective] == nil
			and input.now - since >= fallback.seconds
		then
			return "Open"
		end
	end
	return "Locked"
end

function StoryRules.States(input: EvalInput): { [string]: MissionState }
	local out: { [string]: MissionState } = {}
	for _, id in Story.Order do
		out[id] = StoryRules.MissionState(input, id)
	end
	return out
end

-- Grandeurs PASSAGÈRES (l'instant, pas un acquis du profil) : jamais rattrapées en silence au chargement.
local TRANSIENT_FACTS: { [string]: boolean } = table.freeze({ Night = true, Party = true, CabinToday = true })

-- La mission a une condition de réussite passagère.
function StoryRules.IsTransient(id: string): boolean
	local spec = Story.Missions[id]
	for _, condition in (if spec then spec.facts else nil) or {} do
		if TRANSIENT_FACTS[condition.fact] then
			return true
		end
	end
	return false
end

-- U0-C (U0B-01, QA sécurité 2026-12-09) : la mission se réussit EN JEU seulement (jamais rattrapée en silence au
-- chargement) : condition passagère, attente (`waitSeconds`) ou compte de skieurs (`gainSkiers`). Avant, le 2e
-- rattrapage du service (ouverture déjà vue, compte sauvegardé w / g) pouvait cocher une attente ou un compte sans
-- trouvaille, si une durée ou un compte de la Config baissait.
function StoryRules.IsInGameOnly(id: string): boolean
	local spec = Story.Missions[id]
	if spec ~= nil and (spec.waitSeconds ~= nil or spec.gainSkiers ~= nil) then
		return true
	end
	return StoryRules.IsTransient(id)
end

-- Condition de réussite remplie par l'état du jeu (objectifs, vestiges, grandeurs, attente et skieurs depuis
-- l'ouverture vue dans la session). Une mission à accusé (`ack`) n'est jamais réussie ici : seulement par AckTarget.
-- Attente ou skieurs sans instant d'ouverture (`opened`, rattrapage du chargement) : non remplie (la mission se
-- réussit en jeu, avec sa trouvaille). U0-A : skieurs comptés depuis le point de départ SAUVEGARDÉ
-- (`story.gains[id]`, posé par SyncGains) s'il existe, sinon depuis l'ouverture vue dans la session.
function StoryRules.ConditionsMet(input: EvalInput, id: string): boolean
	local spec = Story.Missions[id]
	if spec == nil or spec.ack ~= nil then
		return false
	end
	local objectives = spec.objectives or {}
	local waiting = 0
	for _, objective in objectives do
		if input.objectives[objective] == nil then
			if input.deferred ~= nil and input.deferred[objective] == true then
				waiting += 1
			else
				return false
			end
		end
	end
	if #objectives > 0 and waiting == #objectives then
		return false
	end
	for _, vestige in spec.clearVestiges or {} do
		if input.heritage[vestige] ~= CLEARED then
			return false
		end
	end
	if not StoryRules.FactsMet(input.facts, spec.facts) then
		return false
	end
	if spec.waitSeconds ~= nil or spec.gainSkiers ~= nil then
		local since = if input.opened then input.opened[id] else nil
		if since == nil then
			return false
		end
		if spec.waitSeconds ~= nil and StoryRules.WaitedSeconds(input, id) < spec.waitSeconds then
			return false
		end
		local skiers = if input.facts then input.facts.Skiers or 0 else 0
		local baseline = StoryRules.GainBaseline(input.story, id) or since.skiers
		if spec.gainSkiers ~= nil and skiers - baseline < spec.gainSkiers then
			return false
		end
	end
	return true
end

-- ===== U0-B : attentes `waitSeconds` sauvegardées =====

-- Secondes déjà attendues pour la mission `id` : le plus grand de la durée depuis l'ouverture vue dans CETTE session
-- et du compte SAUVEGARDÉ (story.waits, +1 par seconde de jeu, StoryRules.TickWaits). 0 sans l'un ni l'autre.
function StoryRules.WaitedSeconds(input: EvalInput, id: string): number
	local since = if input.opened then input.opened[id] else nil
	local live = if since then math.max(0, input.now - since.at) else 0
	local waits = input.story.waits
	local saved = if waits then waits[id] or 0 else 0
	return math.max(live, saved)
end

-- Retire de `story.waits` les entrées des missions réussies, inconnues ou sans attente (table de travail du service).
-- U0-C (U0B-02) : appelée aussi par StoryService.evaluate juste après les réussites (comme SyncGains pour `g`) :
-- l'entrée d'une mission réussie ne reste plus jusqu'au battement suivant. Renvoie true si quelque chose a changé.
-- ===== Fête offerte par une mission (test PS5 du 14/12) =====

local function needsParty(id: string): boolean
	local spec = Story.Missions[id]
	for _, condition in (if spec then spec.facts else nil) or {} do
		if condition.fact == "Party" then
			return true
		end
	end
	return false
end

-- Mission à Fête EN COURS (fait « Party ») pour laquelle le joueur doit recevoir une Fête maintenant : il n'en a
-- aucune (`hasParty` faux : ni en réserve ni en cours) et cette mission ne lui en a pas encore donné. nil sinon.
-- Lu à l'ouverture de la mission et à chaque évaluation (reconnexion comprise) : la mission ne bloque jamais faute
-- de Fête ; une seule Fête offerte par mission.
function StoryRules.PartyGrantDue(story: StoryData, states: { [string]: MissionState }, hasParty: boolean): string?
	if hasParty then
		return nil
	end
	local given = story.parties or {}
	for _, id in Story.Order do
		if states[id] == "Open" and story.done[id] == nil and given[id] == nil and needsParty(id) then
			return id
		end
	end
	return nil
end

-- Note la Fête offerte par `id` (table de travail du service).
function StoryRules.MarkPartyGiven(story: StoryData, id: string, now: number)
	local given = story.parties or {}
	given[id] = math.max(0, math.floor(now))
	story.parties = given
end

function StoryRules.PruneWaits(story: StoryData): boolean
	local waits = story.waits
	local changed = false
	for id in table.clone(waits) do
		local spec = Story.Missions[id]
		if spec == nil or spec.waitSeconds == nil or story.done[id] ~= nil then
			waits[id] = nil
			changed = true
		end
	end
	return changed
end

-- Tient `story.waits` à jour, une fois par seconde de jeu (table de travail du service, modifiée ici) : chaque
-- mission à attente OUVERTE gagne `seconds` (entier, borné à son waitSeconds) ; mission réussie, inconnue ou sans
-- attente -> retirée ; mission verrouillée -> gardée telle quelle (aucune perte si un état passe un instant à Locked).
-- Renvoie true si quelque chose a changé. Aucune sauvegarde forcée : l'autosauvegarde et le départ du joueur
-- l'emportent (comme stats.openSeconds).
function StoryRules.TickWaits(story: StoryData, states: { [string]: MissionState }, seconds: number): boolean
	local waits = story.waits
	local changed = StoryRules.PruneWaits(story)
	local step = if seconds == seconds and seconds > 0 and seconds < math.huge then math.floor(seconds) else 0
	for _, id in Story.Order do
		local wait = Story.Missions[id].waitSeconds
		if wait ~= nil and states[id] == "Open" and story.done[id] == nil then
			local before = waits[id]
			local after = math.min((before or 0) + step, wait)
			if after ~= before then
				waits[id] = after
				changed = true
			end
		end
	end
	return changed
end

-- ===== U0-A : compte « accueille N skieurs » sauvegardé =====

-- Point de départ sauvegardé du compte de skieurs de la mission `id` (nil : aucun).
function StoryRules.GainBaseline(story: StoryData, id: string): number?
	local gains = story.gains
	return if gains then gains[id] else nil
end

-- Skieurs déjà comptés pour une mission `gainSkiers` (0..gainSkiers), nil sans point de départ ni ouverture vue.
function StoryRules.GainProgress(input: EvalInput, id: string): number?
	local spec = Story.Missions[id]
	if spec == nil or spec.gainSkiers == nil then
		return nil
	end
	local since = if input.opened then input.opened[id] else nil
	local baseline = StoryRules.GainBaseline(input.story, id) or (if since then since.skiers else nil)
	if baseline == nil then
		return nil
	end
	local skiers = if input.facts then input.facts.Skiers or 0 else 0
	return math.clamp(skiers - baseline, 0, spec.gainSkiers)
end

-- Tient `story.gains` à jour (table de travail du service, modifiée ici) : mission `gainSkiers` ouverte sans point de
-- départ -> `skiers` (stats.skiersWelcomed de maintenant) ; mission réussie ou inconnue -> retiré. Une mission
-- verrouillée garde son point de départ (aucune perte si un état passe un instant à Locked). Renvoie true si
-- quelque chose a changé (l'appelant marque le profil à sauvegarder).
-- U0-B (U0A-06, QA sécurité) : `skiers` est la valeur BRUTE du profil (stats.skiersWelcomed). Une valeur invalide
-- (NaN, négative, infinie, absente) ne pose ni ne rabaisse aucun point de départ : avant, elle valait 0 (StoryFacts) et
-- rabaissait le départ à 0 pour de bon (mission réussie d'un coup au retour d'un compteur valide). Une vraie baisse
-- (remise à zéro MET_Debug, futur reset de partie) rabaisse toujours le départ : le compte repart de là.
function StoryRules.SyncGains(story: StoryData, states: { [string]: MissionState }, skiers: number?): boolean
	local gains = story.gains
	local changed = false
	for id in table.clone(gains) do
		local spec = Story.Missions[id]
		if spec == nil or spec.gainSkiers == nil or story.done[id] ~= nil then
			gains[id] = nil
			changed = true
		end
	end
	if typeof(skiers) ~= "number" or skiers ~= skiers or skiers < 0 or skiers >= math.huge then
		return changed -- compteur invalide : aucun départ posé ni rabaissé
	end
	local start = math.clamp(math.floor(skiers :: number), 0, INT_MAX)
	for _, id in Story.Order do
		local baseline = gains[id]
		if Story.Missions[id].gainSkiers ~= nil and states[id] == "Open" and baseline == nil then
			gains[id] = start
			changed = true
		elseif baseline ~= nil and baseline > start then
			gains[id] = start -- compteur de skieurs remis à zéro (MET_Debug) : le compte repart d'ici
			changed = true
		end
	end
	return changed
end

-- Prochaine mission OUVERTE dont la condition est remplie (ordre de la Config), nil sinon. L'appelant la marque réussie
-- puis rappelle (une réussite peut en ouvrir une autre déjà remplie : 1.1 puis 1.S).
-- `durableOnly` (rattrapage) : ignore les missions à réussir en jeu (StoryRules.IsInGameOnly : condition passagère,
-- attente, compte de skieurs).
function StoryRules.NextCompletion(input: EvalInput, durableOnly: boolean?): string?
	for _, id in Story.Order do
		if
			not (durableOnly and StoryRules.IsInGameOnly(id))
			and StoryRules.MissionState(input, id) == "Open"
			and StoryRules.ConditionsMet(input, id)
		then
			return id
		end
	end
	return nil
end

-- Mission ouverte qui attend l'accusé `ackId` (cinématique jouée, passée ou désactivée), nil sinon. Un accusé reçu
-- alors qu'aucune mission ne l'attend est sans effet (requête prématurée ou forgée).
function StoryRules.AckTarget(input: EvalInput, ackId: unknown): string?
	if typeof(ackId) ~= "string" then
		return nil
	end
	for _, id in Story.Order do
		local spec = Story.Missions[id]
		if spec.ack == ackId and StoryRules.MissionState(input, id) == "Open" then
			return id
		end
	end
	return nil
end

-- Rattrapage au chargement (profil d'avant l'histoire, DEC-030) : marque réussies EN SILENCE (aucune trouvaille) les
-- missions déjà remplies. Modifie `input.story.done` (table de travail du service). Renvoie les missions cochées.
-- Jamais une mission à condition passagère (nuit, Fête, cabane du jour), à attente ou à compte de skieurs (U0-C,
-- U0B-01), même si `input.opened` est déjà rempli : elle se joue en jeu, avec sa trouvaille.
function StoryRules.CatchUp(input: EvalInput): { string }
	local caught: { string } = {}
	for _ = 1, #Story.Order do
		local id = StoryRules.NextCompletion(input, true)
		if id == nil then
			break
		end
		input.story.done[id] = input.now
		table.insert(caught, id)
	end
	return caught
end

-- ===== Trouvailles =====

-- Revenu clients récent ramené à RevenueMinutes : somme et nombre de secondes de station ouverte de la fenêtre.
function StoryRules.RecentRevenue(windowSum: number, windowSeconds: number): number
	if windowSeconds <= 0 or windowSum <= 0 then
		return 0
	end
	return math.floor(windowSum * FINDS.RevenueMinutes * 60 / windowSeconds)
end

-- Plafond D11 (centimes) : plus grand montant a tel que (bonus + a) / (clients + bonus + a) <= MaxBonusShare.
-- Arithmétique entière (part ramenée à 1/10 000) : aucun arrondi flottant ne fait dépasser le plafond.
-- m1 (courbe B, relecture QA) : share × (c + b) - S × b = share × c - (S - share) × b, donc
-- floor(numérateur / (S - share)) = floor(share × c / (S - share)) - b (b entier) : même résultat, calculé par
-- RenownRules.MulDivFloor sans le produit 3 500 × (c + b) qui dépassait 2^53 avec les montants de la courbe B.
function StoryRules.BonusCap(customerEarned: number, bonusEarned: number): number
	local share = math.round(FINDS.MaxBonusShare * SHARE_SCALE)
	local customer = math.max(0, math.floor(customerEarned))
	local bonus = math.max(0, math.floor(bonusEarned))
	return math.max(0, RenownRules.MulDivFloor(customer, share, SHARE_SCALE - share) - bonus)
end

local function roundDown(cents: number): number
	return math.floor(cents / FINDS.RoundCents) * FINDS.RoundCents
end

-- Tirage d'une trouvaille (GDD §11.3). Pur et déterministe pour un `roll` donné.
-- Test PS5 du 14/12 (créateur ; économie multiplicative allumée) : montant d'une trouvaille d'argent = au moins
-- DisplayedIncomeSeconds des €/s affichés sans la Fête (`incomePerSecond`, centimes / s, EconomyRules.IncomePerSecondRef),
-- arrondi en dessous ; l'ancien montant (`oldCents`, plafonds compris) reste le plancher. nil / invalide : ancien montant.
function StoryRules.DisplayedFloor(oldCents: number, incomePerSecond: number?): number
	if incomePerSecond == nil or incomePerSecond ~= incomePerSecond or incomePerSecond <= 0 then
		return oldCents
	end
	local shown = roundDown(math.min(incomePerSecond * FINDS.DisplayedIncomeSeconds, Limits.MaxCents))
	return math.max(oldCents, shown)
end

function StoryRules.DrawFind(input: FindInput): FindDraw
	local pity = math.max(0, math.floor(input.pity))
	local function souvenir(reason: string): FindDraw
		return { money = false, cents = 0, pityAfter = math.min(pity + 1, Limits.SchemaMaxPity), capped = reason }
	end
	local wantsMoney = pity >= FINDS.PityAfterMisses or input.roll < FINDS.Chance
	if not wantsMoney then
		return souvenir("roll")
	end
	local amount = roundDown(math.max(0, input.revenueCents))
	local capped: string? = nil
	if input.openSeconds < FINDS.EarlyOpenSeconds and amount > FINDS.EarlyCapCents then
		amount = FINDS.EarlyCapCents
		capped = "early"
	end
	-- Test PS5 du 14/12 : 30 s des €/s affichés au moins (plancher : le montant d'avant, plafond D11 ci-dessous gardé).
	local floored = StoryRules.DisplayedFloor(amount, input.incomePerSecond)
	if floored > amount then
		amount = floored
		capped = nil
	end
	local cap = roundDown(StoryRules.BonusCap(input.customerEarned, input.bonusEarned))
	if amount > cap then
		amount = cap
		capped = "share"
	end
	if amount < FINDS.MinCents then
		return souvenir(capped or "min")
	end
	return { money = true, cents = amount, pityAfter = 0, capped = capped }
end

-- Identifiant du souvenir de rang `index` (1 = premier), nil au-delà de la liste (souvenir générique).
function StoryRules.SouvenirId(index: number): string?
	return Story.Souvenirs[index]
end

-- ===== Sauvegarde =====

-- Assainissement (schéma v7). Renvoie (données, entrées écartées). Les missions inconnues de la Config mais au format
-- d'identifiant sont CONSERVÉES (chapitres retirés : jamais retirées ni rejouées), au plus SchemaMaxMissions.
function StoryRules.Sanitize(raw: unknown): (StoryData, number)
	local data = StoryRules.Empty()
	if raw == nil then
		return data, 0
	end
	if typeof(raw) ~= "table" then
		return data, 1
	end
	local source = raw :: { [string]: any }
	local invalid = 0
	local done = if typeof(source.d) == "table" then source.d else {}
	if source.d ~= nil and typeof(source.d) ~= "table" then
		invalid += 1
	end
	local keys: { string } = {}
	for key, at in done :: { [any]: any } do
		if isKey(key) and isInteger(at, 0, INT_MAX) then
			table.insert(keys, key)
		else
			invalid += 1
		end
	end
	table.sort(keys)
	for index, key in keys do
		if index <= Limits.SchemaMaxMissions then
			data.done[key] = done[key]
		else
			invalid += 1
		end
	end
	local finds = if typeof(source.f) == "table" then source.f else {}
	if source.f ~= nil and typeof(source.f) ~= "table" then
		invalid += 1
	end
	local count = 0
	for key, entry in finds :: { [any]: any } do
		local valid = isKey(key)
			and data.done[key] ~= nil -- une trouvaille sans mission réussie n'a pas de sens
			and typeof(entry) == "table"
			and isInteger(entry[1], 0, Limits.MaxCents)
			and isInteger(entry[2], 0, Limits.SchemaMaxSouvenirs)
			and isInteger(entry[3], 0, INT_MAX)
			and count < Limits.SchemaMaxMissions
		if valid then
			count += 1
			data.finds[key] = { cents = entry[1], souvenir = entry[2], at = entry[3] }
		else
			invalid += 1
		end
	end
	if isInteger(source.p, 0, Limits.SchemaMaxPity) then
		data.pity = source.p
	elseif source.p ~= nil then
		invalid += 1
		data.pity = if typeof(source.p) == "number" and source.p == source.p
			then math.clamp(math.floor(source.p), 0, Limits.SchemaMaxPity)
			else 0
	end
	if isInteger(source.n, 0, Limits.SchemaMaxSouvenirs) then
		data.souvenirs = source.n
	elseif source.n ~= nil then
		invalid += 1
		data.souvenirs = if typeof(source.n) == "number" and source.n == source.n
			then math.clamp(math.floor(source.n), 0, Limits.SchemaMaxSouvenirs)
			else 0
	end
	-- U0-A : points de départ des comptes de skieurs (champ facultatif). Seulement les missions `gainSkiers` connues et
	-- pas encore réussies (au plus une entrée par mission de la Config : taille bornée).
	if source.g ~= nil and typeof(source.g) ~= "table" then
		invalid += 1
	end
	for key, value in (if typeof(source.g) == "table" then source.g else {}) :: { [any]: any } do
		local spec = if typeof(key) == "string" then Story.Missions[key] else nil
		if spec ~= nil and spec.gainSkiers ~= nil and data.done[key] == nil and isInteger(value, 0, INT_MAX) then
			data.gains[key] = value
		else
			invalid += 1
		end
	end
	-- U0-B : secondes déjà attendues (champ facultatif). Seulement les missions à attente connues et pas encore
	-- réussies, entiers >= 0 ramenés à waitSeconds (attente raccourcie dans la Config : la mission est prête, sans
	-- correction) ; au plus une entrée par mission de la Config : taille bornée.
	if source.w ~= nil and typeof(source.w) ~= "table" then
		invalid += 1
	end
	for key, value in (if typeof(source.w) == "table" then source.w else {}) :: { [any]: any } do
		local spec = if typeof(key) == "string" then Story.Missions[key] else nil
		local wait = if spec then spec.waitSeconds else nil
		if wait ~= nil and data.done[key] == nil and isInteger(value, 0, INT_MAX) then
			data.waits[key] = math.min(value, wait)
		else
			invalid += 1
		end
	end
	-- Test PS5 du 14/12 : Fêtes offertes (champ facultatif) : missions à Fête connues et pas encore réussies.
	if source.pa ~= nil and typeof(source.pa) ~= "table" then
		invalid += 1
	end
	for key, value in (if typeof(source.pa) == "table" then source.pa else {}) :: { [any]: any } do
		if typeof(key) == "string" and needsParty(key) and data.done[key] == nil and isInteger(value, 0, INT_MAX) then
			local given = data.parties or {}
			given[key] = value
			data.parties = given
		else
			invalid += 1
		end
	end
	return data, invalid
end

function StoryRules.Encode(data: StoryData): EncodedStory
	local finds: { [string]: { number } } = {}
	for key, find in data.finds do
		finds[key] = { find.cents, find.souvenir, find.at }
	end
	local encoded: EncodedStory = { d = table.clone(data.done), f = finds, p = data.pity, n = data.souvenirs }
	-- U0-C (U0B-02) : jamais d'entrée g / w d'une mission déjà réussie sur le disque (Sanitize la compterait comme
	-- une correction au chargement suivant), même si l'entrée n'a pas encore été retirée en mémoire.
	local function pending(source: { [string]: number }?): { [string]: number }?
		if source == nil then
			return nil
		end
		local out: { [string]: number } = {}
		local kept = false
		for id, value in source do
			if data.done[id] == nil then
				out[id] = value
				kept = true
			end
		end
		return if kept then out else nil
	end
	encoded.g = pending(data.gains)
	encoded.w = pending(data.waits)
	encoded.pa = pending(data.parties)
	return encoded
end

-- ===== Attributs (lecture par l'interface, aucune autorité) =====

-- Attribut Player "StoryMissions" : « Mission=État » dans l'ordre de la Config, séparés par des virgules.
function StoryRules.MissionsAttribute(states: { [string]: MissionState }): string
	local parts: { string } = {}
	for _, id in Story.Order do
		table.insert(parts, `{id}={states[id] or "Locked"}`)
	end
	return table.concat(parts, ",")
end

function StoryRules.ParseMissionsAttribute(text: unknown): { [string]: MissionState }
	local out: { [string]: MissionState } = {}
	for _, id in Story.Order do
		out[id] = "Locked"
	end
	if typeof(text) ~= "string" or #text > 1_024 then
		return out
	end
	for id, state in string.gmatch(text, "([%w_]+)=([%a]+)") do
		if Story.Missions[id] ~= nil and StoryTypes.MissionStates[state] == true then
			out[id] = (state :: any) :: MissionState
		end
	end
	return out
end

-- Attribut Player "StoryFinds" : « Mission=m<centimes> » (argent) ou « Mission=s<rang> » (souvenir), ordre de la Config.
function StoryRules.FindsAttribute(data: StoryData): string
	local parts: { string } = {}
	for _, id in Story.Order do
		local find = data.finds[id]
		if find then
			table.insert(parts, if find.cents > 0 then `{id}=m{find.cents}` else `{id}=s{find.souvenir}`)
		end
	end
	return table.concat(parts, ",")
end

return table.freeze(StoryRules)
