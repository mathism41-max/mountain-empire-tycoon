--!strict
-- StoryRules : règles PURES de l'histoire (état des missions, réussites, repli de la mission 1.3, accusé de cinématique) et des trouvailles d'Émile (tirage, anti-malchance, plafonds D11), sauvegarde et attributs. Propriétaire : lead-luau-developer.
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
local Story = require(script.Parent.Parent.Config.Story)
local StoryTypes = require(script.Parent.Parent.Types.Story)

type MissionState = StoryTypes.MissionState
type StoryData = StoryTypes.StoryData
type EncodedStory = StoryTypes.EncodedStory
type FindRecord = StoryTypes.FindRecord
type FindDraw = StoryTypes.FindDraw

-- État lu par l'évaluation des missions (tables du profil, jamais modifiées ici).
export type EvalInput = {
	story: StoryData,
	objectives: { [string]: number }, -- objectivesCompleted (id -> os.time())
	heritage: HeritageTypes.SavedStates, -- profile.Data.heritage
	now: number, -- os.time() serveur
}

-- Entrée du tirage d'une trouvaille.
export type FindInput = {
	roll: number, -- [0, 1[ (Random:NextNumber() côté serveur)
	pity: number, -- missions de suite sans argent avant celle-ci
	revenueCents: number, -- revenu clients récent sur RevenueMinutes (RecentRevenue)
	openSeconds: number, -- secondes de station ouverte cumulées (stats.openSeconds)
	customerEarned: number, -- centimes gagnés à vie auprès des clients (stats.customerEarned)
	bonusEarned: number, -- centimes gagnés à vie en primes et trouvailles (stats.bonusEarned)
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
	return { done = {}, finds = {}, pity = 0, souvenirs = 0 }
end

-- DEC-052 / DEC-053 : chapitre en cours = le dernier de Config/Story.Chapters ouvert (bouton d'ouverture acheté ;
-- `pads` = onboarding.pads du profil). Le chapitre 1 est toujours ouvert.
function StoryRules.ChapterOf(pads: { [string]: number }?): number
	local current = 1
	for _, chapter in Story.Chapters do
		local pad = chapter.opensOnPad
		if pad == nil or (pads ~= nil and pads[pad] ~= nil) then
			current = math.max(current, chapter.number)
		end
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
	if allDone(input.story, spec.opensAfter) then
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

-- Condition de réussite remplie par l'état du jeu (objectifs, vestiges). Une mission à accusé (`ack`) n'est jamais
-- réussie ici : seulement par Acknowledge.
function StoryRules.ConditionsMet(input: EvalInput, id: string): boolean
	local spec = Story.Missions[id]
	if spec == nil or spec.ack ~= nil then
		return false
	end
	for _, objective in spec.objectives or {} do
		if input.objectives[objective] == nil then
			return false
		end
	end
	for _, vestige in spec.clearVestiges or {} do
		if input.heritage[vestige] ~= CLEARED then
			return false
		end
	end
	return true
end

-- Prochaine mission OUVERTE dont la condition est remplie (ordre de la Config), nil sinon. L'appelant la marque réussie
-- puis rappelle (une réussite peut en ouvrir une autre déjà remplie : 1.1 puis 1.S).
function StoryRules.NextCompletion(input: EvalInput): string?
	for _, id in Story.Order do
		if StoryRules.MissionState(input, id) == "Open" and StoryRules.ConditionsMet(input, id) then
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
function StoryRules.CatchUp(input: EvalInput): { string }
	local caught: { string } = {}
	for _ = 1, #Story.Order do
		local id = StoryRules.NextCompletion(input)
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
function StoryRules.BonusCap(customerEarned: number, bonusEarned: number): number
	local share = math.round(FINDS.MaxBonusShare * SHARE_SCALE)
	local numerator = share * (customerEarned + bonusEarned) - SHARE_SCALE * bonusEarned
	if numerator <= 0 then
		return 0
	end
	return math.floor(numerator / (SHARE_SCALE - share))
end

local function roundDown(cents: number): number
	return math.floor(cents / FINDS.RoundCents) * FINDS.RoundCents
end

-- Tirage d'une trouvaille (GDD §11.3). Pur et déterministe pour un `roll` donné.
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
	return data, invalid
end

function StoryRules.Encode(data: StoryData): EncodedStory
	local finds: { [string]: { number } } = {}
	for key, find in data.finds do
		finds[key] = { find.cents, find.souvenir, find.at }
	end
	return { d = table.clone(data.done), f = finds, p = data.pity, n = data.souvenirs }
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
