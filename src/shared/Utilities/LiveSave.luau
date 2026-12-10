--!strict
-- LiveSave : défauts, codage compact et décodage défensif des champs du schéma v16 (intégration Gemini V2 : garantie des coffres, boutique du jour et album, quêtes, courses, Album des légendes). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Appelé par Types/PlayerData (migration v15 -> v16, assainissement, Encode).
-- Contrats : Types/Chest, Types/Shop, Types/Quest, Types/Race, Types/Legend. Plafonds du FORMAT : Config/Limits
-- (SchemaMax*, plus larges que ceux du jeu : une baisse de plafond de jeu ne détruit jamais une sauvegarde).
-- Propriétaires prévus des champs : chestPity, chestStock -> ChestService (G3) ; shop -> ShopService (G4) ; quests -> QuestService
-- (G5) ; races -> RaceService (G7) ; legends -> LegendService. Tant que leur drapeau est éteint, AUCUN service ne les
-- écrit (valeurs par défaut gardées telles quelles).
--
-- Formes sur disque (clés courtes, listes positionnelles, aucune clé numérique creuse) :
--   chestPity : { n1, …, nk }                     k = règles de pitié de Config/EconomyShop.Chests (7), dans l'ordre
--                                                 des genres puis des règles ; entiers 0..SchemaMaxChestPity
--   chestStock: { alpin, sommet, aurore }         coffres gagnés en stock (Types/Chest.StockKinds), 0..SchemaMaxChests
--   shop      : { day, bought, album }            jour UTC, bits des emplacements achetés, bits des pages récupérées
--   quests    : { d = jour, w = semaine, f = drapeaux, j = { quête… }, h = { quête… } }
--               quête = { id, objectif, progression, récupérée 0|1 } (texte JAMAIS sauvegardé, QUETES_V2 §6 point 1)
--   races     : { t = { [piste] = { meilleurMs, médaille } }, n = descentes valides }
--   legends   : entier 0..2^30 - 1 (bit i - 1 = venu, bit 15 + i - 1 = exaucé ; CLIENTS_VIP_V2 §5)
--
-- Règles de décodage (mêmes principes que AlphaSave, J1-01) : champ ABSENT -> défaut sans correction ; nombre hors
-- bornes -> BORNÉ ; valeur illisible -> défaut ; entrée invalide -> écartée ; chaque champ corrigé est compté (`Fix`)
-- et journalisé par PlayerDataService (anomalie "sanitized"). Cohérence prudente, jamais de gain : progression >
-- objectif -> bornée ; demande exaucée sans « venu » -> « venu » ajouté (aucun argent attaché à l'album).

local Chest = require(script.Parent.Parent.Types.Chest)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Legend = require(script.Parent.Parent.Types.Legend)
local Limits = require(script.Parent.Parent.Config.Limits)
local Quest = require(script.Parent.Parent.Types.Quest)
local Race = require(script.Parent.Parent.Types.Race)
local Shop = require(script.Parent.Parent.Types.Shop)

export type LiveFields = {
	chestPity: { number },
	chestStock: { number },
	shop: Shop.ShopData,
	quests: Quest.QuestData,
	races: Race.RaceData,
	legends: number,
}

export type EncodedQuest = { number | string }
export type EncodedLiveFields = {
	chestPity: { number },
	chestStock: { number },
	shop: { number },
	quests: { d: number, w: number, f: number, j: { EncodedQuest }, h: { EncodedQuest } },
	races: { t: { [string]: { number } }, n: number },
	legends: number,
}

-- Champ corrigé : `fixed` valeurs bornées ou entrées écartées.
export type Fix = { field: string, fixed: number }

type Tally = { count: number }

local SHOP_BITS_MAX = 2 ^ 8 - 1 -- 8 emplacements au plus (LiveChecks : SlotCount <= 8)
local ALBUM_BITS_MAX = 2 ^ 30 - 1 -- 30 pages au plus
local LEGEND_HALF = 2 ^ Legend.MaxLegends -- 2^15
local LEGENDS_MAX = LEGEND_HALF * LEGEND_HALF - 1 -- 2^30 - 1
local QUEST_FLAGS_MAX = 2 ^ 16 - 1
local QUEST_ID_PATTERN = "^Q[JH]%d%d$"
local RACE_ID_PATTERN = "^%a[%w_]*$"
local RACE_ID_MAX = 8

-- Champs ajoutés par le schéma v16 (garde contre la re-migration : PlayerData.migrateV15ToV16 ; tests).
local V16_FIELDS: { string } = table.freeze({ "chestPity", "chestStock", "shop", "quests", "races", "legends" })

-- Compteurs de pitié : un par règle, dans l'ordre des genres puis des règles (Config/EconomyShop.Chests).
local PITY_COUNT = 0
for _, spec in EconomyShop.Chests do
	PITY_COUNT += #spec.pity
end
local STOCK_COUNT = #Chest.StockKinds

local LiveSave = {}

LiveSave.V16Fields = V16_FIELDS
LiveSave.LegendsMax = LEGENDS_MAX
LiveSave.AlbumBitsMax = ALBUM_BITS_MAX
LiveSave.ShopBitsMax = SHOP_BITS_MAX

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Entier borné : fini -> clamp(floor) ; sinon défaut. Compte si la valeur PRÉSENTE change.
local function clampInt(value: unknown, min: number, max: number, fallback: number, tally: Tally): number
	local result = if isFinite(value) then math.clamp(math.floor(value :: number), min, max) else fallback
	if value ~= nil and value ~= result then
		tally.count += 1
	end
	return result
end

local function asTable(value: unknown, tally: Tally): { [any]: any }
	if typeof(value) == "table" then
		return value :: any
	end
	if value ~= nil then
		tally.count += 1
	end
	return {}
end

-- Liste attendue (clés 1..n) ; clés hors 1..n comptées comme écartées.
local function asList(value: unknown, tally: Tally): { any }
	local t = asTable(value, tally)
	local list = {}
	for _, entry in ipairs(t) do
		table.insert(list, entry)
	end
	local total = 0
	for _ in t do
		total += 1
	end
	if total > #list then
		tally.count += total - #list
	end
	return list
end

-- ===== Défauts =====

function LiveSave.Defaults(): LiveFields
	return {
		chestPity = table.create(PITY_COUNT, 0),
		chestStock = table.create(STOCK_COUNT, 0),
		shop = { day = 0, bought = 0, album = 0 },
		quests = { day = 0, week = 0, daily = {}, weekly = {}, flags = 0 },
		races = { tracks = {}, finished = 0 },
		legends = 0,
	}
end

-- Vrai si l'enregistrement porte au moins un champ v16 (garde de la migration v15 -> v16).
function LiveSave.HasAnyField(raw: { [string]: any }): boolean
	for _, field in V16_FIELDS do
		if raw[field] ~= nil then
			return true
		end
	end
	return false
end

-- ===== Décodage =====

local function decodePity(raw: unknown, tally: Tally): { number }
	local result = table.create(PITY_COUNT, 0)
	for index, value in asList(raw, tally) do
		if index <= PITY_COUNT then
			result[index] = clampInt(value, 0, Limits.SchemaMaxChestPity, 0, tally)
		else
			tally.count += 1 -- règle retirée de la Config : compteur écarté
		end
	end
	return result
end

local function decodeStock(raw: unknown, tally: Tally): { number }
	local result = table.create(STOCK_COUNT, 0)
	for index, value in asList(raw, tally) do
		if index <= STOCK_COUNT then
			result[index] = clampInt(value, 0, Limits.SchemaMaxChests, 0, tally)
		else
			tally.count += 1
		end
	end
	return result
end

local function decodeShop(raw: unknown, tally: Tally): Shop.ShopData
	local list = asList(raw, tally)
	if #list > 3 then
		tally.count += #list - 3
	end
	return {
		day = clampInt(list[1], 0, Limits.SchemaMaxDay, 0, tally),
		bought = clampInt(list[2], 0, SHOP_BITS_MAX, 0, tally),
		album = clampInt(list[3], 0, ALBUM_BITS_MAX, 0, tally),
	}
end

local function decodeQuestList(raw: unknown, prefix: string, tally: Tally): { Quest.ActiveQuest }
	local result: { Quest.ActiveQuest } = {}
	local seen: { [string]: boolean } = {}
	for _, entry in asList(raw, tally) do
		local id = if typeof(entry) == "table" then entry[1] else nil
		if
			typeof(id) ~= "string"
			or string.match(id, QUEST_ID_PATTERN) == nil
			or string.sub(id, 1, 2) ~= prefix
			or seen[id]
			or #result >= Quest.PerCadence
		then
			tally.count += 1
			continue
		end
		-- QA G1 M3 : un objectif < 1 (0, absent, illisible) rendrait la quête « finie » sans rien faire : quête écartée.
		local target = clampInt(entry[2], 0, Limits.SchemaMaxQuestCount, 0, tally)
		if target < 1 then
			tally.count += 1
			continue
		end
		seen[id] = true
		local progress = clampInt(entry[3], 0, target, 0, tally)
		-- QA G1 M3 : toute valeur autre que 0 (ou absente) compte comme « déjà récupérée » : jamais une 2e récompense.
		local collected = entry[4] ~= nil and entry[4] ~= 0
		if entry[4] ~= nil and entry[4] ~= 0 and entry[4] ~= 1 then
			tally.count += 1
		end
		table.insert(result, { id = id, target = target, progress = progress, collected = collected })
	end
	return result
end

local function decodeQuests(raw: unknown, tally: Tally): Quest.QuestData
	local r = asTable(raw, tally)
	return {
		day = clampInt(r.d, 0, Limits.SchemaMaxDay, 0, tally),
		week = clampInt(r.w, 0, Limits.SchemaMaxDay, 0, tally),
		daily = decodeQuestList(r.j, "QJ", tally),
		weekly = decodeQuestList(r.h, "QH", tally),
		flags = clampInt(r.f, 0, QUEST_FLAGS_MAX, 0, tally),
	}
end

local function decodeRaces(raw: unknown, tally: Tally): Race.RaceData
	local r = asTable(raw, tally)
	local entries = asTable(r.t, tally)
	local ids: { string } = {}
	for id, record in entries do
		if
			typeof(id) == "string"
			and #id <= RACE_ID_MAX
			and string.match(id, RACE_ID_PATTERN) ~= nil
			and typeof(record) == "table"
		then
			table.insert(ids, id)
		else
			tally.count += 1
		end
	end
	table.sort(ids)
	local tracks: { [string]: Race.RaceRecord } = {}
	for index, id in ids do
		if index > Limits.SchemaMaxRaceTracks then
			tally.count += 1
			continue
		end
		local record = entries[id]
		tracks[id] = {
			bestMs = clampInt(record[1], 0, Limits.SchemaMaxRaceMs, 0, tally),
			medal = clampInt(record[2], 0, Race.MaxMedal, 0, tally),
		}
	end
	return { tracks = tracks, finished = clampInt(r.n, 0, Limits.SchemaMaxRaceFinished, 0, tally) }
end

local function decodeLegends(raw: unknown, tally: Tally): number
	local value = clampInt(raw, 0, LEGENDS_MAX, 0, tally)
	-- Exaucé sans « venu » : « venu » ajouté (aucun argent attaché ; le tampon est gardé).
	local met = value % LEGEND_HALF
	local satisfied = value // LEGEND_HALF
	local repaired = bit32.bor(met, satisfied)
	if repaired ~= met then
		tally.count += 1
	end
	return satisfied * LEGEND_HALF + repaired
end

-- Décode les champs v16 d'un enregistrement (forme disque, champs au premier niveau). Ne lève jamais d'erreur.
function LiveSave.Decode(raw: { [string]: any }): (LiveFields, { Fix })
	local fixes: { Fix } = {}
	local function run<T>(field: string, decode: (Tally) -> T): T
		local tally: Tally = { count = 0 }
		local value = decode(tally)
		if tally.count > 0 then
			table.insert(fixes, { field = field, fixed = tally.count })
		end
		return value
	end
	local fields: LiveFields = {
		chestPity = run("chestPity", function(t)
			return decodePity(raw.chestPity, t)
		end),
		chestStock = run("chestStock", function(t)
			return decodeStock(raw.chestStock, t)
		end),
		shop = run("shop", function(t)
			return decodeShop(raw.shop, t)
		end),
		quests = run("quests", function(t)
			return decodeQuests(raw.quests, t)
		end),
		races = run("races", function(t)
			return decodeRaces(raw.races, t)
		end),
		legends = run("legends", function(t)
			return decodeLegends(raw.legends, t)
		end),
	}
	return fields, fixes
end

-- ===== Codage =====

local function encodeQuestList(list: { Quest.ActiveQuest }): { EncodedQuest }
	local out: { EncodedQuest } = {}
	for _, quest in list do
		table.insert(out, { quest.id, quest.target, quest.progress, if quest.collected then 1 else 0 })
	end
	return out
end

-- Forme disque (copie indépendante). Les valeurs hors bornes sont écrites telles quelles : le décodage suivant les
-- bornera et les comptera.
function LiveSave.Encode(fields: LiveFields): EncodedLiveFields
	local tracks: { [string]: { number } } = {}
	for id, record in fields.races.tracks do
		tracks[id] = { record.bestMs, record.medal }
	end
	local quests = fields.quests
	return {
		chestPity = table.clone(fields.chestPity),
		chestStock = table.clone(fields.chestStock),
		shop = { fields.shop.day, fields.shop.bought, fields.shop.album },
		quests = {
			d = quests.day,
			w = quests.week,
			f = quests.flags,
			j = encodeQuestList(quests.daily),
			h = encodeQuestList(quests.weekly),
		},
		races = { t = tracks, n = fields.races.finished },
		legends = fields.legends,
	}
end

-- Album des légendes : bit du visiteur `index` (1..15).
function LiveSave.LegendMet(album: number, index: number): boolean
	return bit32.btest(album % LEGEND_HALF, bit32.lshift(1, index - 1))
end

function LiveSave.LegendSatisfied(album: number, index: number): boolean
	return bit32.btest(album // LEGEND_HALF, bit32.lshift(1, index - 1))
end

-- Album avec le visiteur `index` venu (et exaucé si `satisfied`). Pur : renvoie un nouvel entier.
function LiveSave.WithLegend(album: number, index: number, satisfied: boolean): number
	local bit = bit32.lshift(1, index - 1)
	local met = bit32.bor(album % LEGEND_HALF, bit)
	local done = album // LEGEND_HALF
	if satisfied then
		done = bit32.bor(done, bit)
	end
	return done * LEGEND_HALF + met
end

return table.freeze(LiveSave)
