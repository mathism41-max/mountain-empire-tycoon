--!strict
-- ChestOpenRules : règles PURES d'une ouverture de 1 à 10 coffres gagnés (réserve, tirages enchaînés, objets du sac, historique, état du menu des coffres). Propriétaire : lead-luau-developer.
-- Collection v6 (DEC-097 points 23 et 28 ; docs/ui/OUVERTURE_COFFRE.md §7, §11, §12). Tirage d'un coffre :
-- Utilities/ChestRules (Draw puis Apply). Appelant : Services/ChestService (Remote ChestOpenKind), MET_Debug « ChestOpen ».
--
-- Garanties :
-- - Rien n'est modifié : Batch rend une COPIE de tout ce qui change (réserve, collection, éclats, pitié, historique,
--   sac). L'appelant écrit tout dans le même pas, sans yield.
-- - Chaque coffre est tiré sur l'état laissé par le précédent (doublons, étoiles, pitié enchaînés), avec LA table de
--   chances affichée (ChestRules.Odds).
-- - Plafond des éclats atteint ("Cap") : le lot s'arrête AVANT ce coffre, qui reste dans la réserve (rien perdu).
-- - Aucun effet sur l'argent, l'XP ni la réputation (D11) : ce module ne connaît que la collection.
-- - `rig` (MET_Debug « ChestRig », Studio seulement, vérifié par l'appelant) : tirages refaits (même table, même
--   hasard) jusqu'à la version demandée, RigMaxTries au plus, pour le 1er coffre du lot seulement ; jamais utilisé par la Remote.
--
-- API :
--   ChestOpenRules.MaxBatch                                   -- 10
--   ChestOpenRules.StockOf(chests, chestStock, kind): number  -- pin : collection.chests ; autres : chestStock
--   ChestOpenRules.WithStock(chests, chestStock, kind, n): (number, { number })
--   ChestOpenRules.PitySlice(pity, kind): { number }          -- compteurs de pitié du genre
--   ChestOpenRules.Batch(input, rng): BatchResult
--   ChestOpenRules.PickerState(input): Chest.PickerState      -- réserve, pitié, chances des surprises, historique
--   ChestOpenRules.WithSerial(history, itemId, serial): { HistoryEntry }? -- numéro arrivé (nil : rien à changer)

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local Limits = require(script.Parent.Parent.Config.Limits)
local BagRules = require(script.Parent.BagRules)
local ChestRules = require(script.Parent.ChestRules)
local CollectionSave = require(script.Parent.CollectionSave)

type ChestKind = Chest.ChestKind
type HistoryEntry = Chest.HistoryEntry
type OpenResult = Chest.OpenResult

export type Rig = "Frost" | "DiamondFrost"

export type BatchInput = {
	kind: ChestKind,
	count: number, -- demandé (1..MaxBatch), borné par la réserve
	stock: number, -- réserve du genre avant l'ouverture
	state: Chest.DrawState, -- owned, stars, frost, diamonds
	shards: number,
	pity: { number }, -- champ chestPity complet
	history: { HistoryEntry },
	bag: { string },
	equip: { [string]: string },
	now: number, -- os.time() du serveur
	globe: boolean, -- neige de la boule à neige en cours (givré x2)
	luck: Chest.LuckInput?, -- v7 : aurore, chocolat, soir (lu par le serveur à l'heure du tirage)
	rig: Rig?,
	-- DEC-119 : coffre de glace du cadeau du jour (plancher "Epic" | "Legendary") ; kind = "Glow", stock = 1, aucune pitié.
	iceFloor: string?,
	-- Relecture QA m-6 : éclats au-delà du plafond PERDUS (BatchResult.shardsLost) au lieu d'arrêter le lot ("Cap").
	-- Seulement pour le coffre de glace du cadeau du jour (OpenIce) : un coffre ACHETÉ ou gagné reste refusé "Cap".
	clipShards: boolean?,
	-- DEC-156 (premiers coffres sans doublon, COLLECTION_LANCEMENT §7) : coffre de Marcel et coffres de glace des 2e et
	-- 3e cadeaux : chaque rareté tire parmi ses objets NON possédés (ChestRules.Odds, même table que l'écran).
	noDuplicate: boolean?,
	tier: number?, -- DEC-189 : palier de la vallée (chances du coffre unique) ; absent = palier 0
}

export type BatchResult = {
	opened: number, -- coffres réellement ouverts (0 : rien à écrire)
	stopped: string?, -- "Empty" (réserve vide), "Cap" (plafond des éclats), "Invalid" (genre ou tirage impossible)
	results: { OpenResult },
	state: Chest.DrawState,
	shards: number,
	pity: { number },
	history: { HistoryEntry },
	bag: { string },
	newDiamonds: { string }, -- diamants « n° en attente » à demander à SerialService
	best: string?, -- meilleure rareté du lot (rayon de lumière)
	bestDiamond: boolean, -- le lot contient un diamant givré
	anomalies: { string }, -- garde-fou ChestRules.Apply (« LimitedOwned:<id> ») : à journaliser par l'appelant
	shardsLost: number, -- éclats perdus au plafond (clipShards seulement, QA m-6) : à journaliser par l'appelant
}

local ChestOpenRules = {}

ChestOpenRules.MaxBatch = Chest.MaxOpenBatch
-- QA m1 : tirages refaits au plus pour UN coffre (le 1er du lot), pour ne jamais figer le serveur de Studio.
ChestOpenRules.RigMaxTries = 20_000

local function stockIndex(kind: string): number?
	for index, stockKind in Chest.StockKinds do
		if stockKind == kind then
			return index
		end
	end
	return nil
end

function ChestOpenRules.StockOf(chests: number, chestStock: { number }, kind: string): number
	if kind == "Pine" then
		return chests
	end
	local index = stockIndex(kind)
	return if index then chestStock[index] or 0 else 0
end

-- Réserve modifiée (copies) : (collection.chests, chestStock).
-- Relecture QA m-5 (2026-12-10) : la réserve d'un genre peut-elle recevoir `count` coffres GAGNÉS sans dépasser le
-- format (Limits.SchemaMaxChests) ? Jamais de coffre jeté en silence : sinon l'appelant refuse ("Full").
function ChestOpenRules.CanStore(stock: unknown, count: unknown): boolean
	if typeof(stock) ~= "number" or typeof(count) ~= "number" or stock ~= stock or count ~= count then
		return false
	end
	if count < 1 or count ~= math.floor(count) or stock < 0 then
		return false
	end
	return stock + count <= Limits.SchemaMaxChests
end

function ChestOpenRules.WithStock(chests: number, chestStock: { number }, kind: string, n: number): (number, { number })
	local stock = table.clone(chestStock)
	if kind == "Pine" then
		return n, stock
	end
	local index = stockIndex(kind)
	if index then
		for slot = 1, #Chest.StockKinds do
			stock[slot] = stock[slot] or 0
		end
		stock[index] = n
	end
	return chests, stock
end

function ChestOpenRules.PitySlice(pity: { number }, kind: ChestKind): { number }
	local start, count = ChestRules.PityRange(kind)
	local out: { number } = {}
	for index = 1, count do
		out[index] = pity[start + index - 1] or 0
	end
	return out
end

local function firstFree(bag: { string }, size: number): number?
	for slot = 1, size do
		if (bag[slot] or "") == "" then
			return slot
		end
	end
	return nil
end

-- Objet à utiliser gagné pour la première fois : rangé dans la première place libre du sac. false : sac plein.
local function autoBag(bag: { string }, equip: { [string]: string }, itemId: string): ({ string }, boolean)
	if not BagRules.IsBaggable(itemId) then
		return bag, false
	end
	for _, id in bag do
		if id == itemId then
			return bag, false
		end
	end
	local slot = firstFree(bag, CollectionSave.BagSize(equip))
	if slot == nil then
		return bag, true
	end
	local out = table.clone(bag)
	for index = 1, BagRules.MaxSlots do
		out[index] = out[index] or ""
	end
	out[slot] = itemId
	return out, false
end

local function draw(
	input: BatchInput,
	state: Chest.DrawState,
	pity: { number },
	rng: Random,
	rigged: boolean
): Chest.ChestDraw?
	local context: ChestRules.OddsContext = {
		pity = pity,
		globe = input.globe,
		secretsOwned = state.owned,
		luck = input.luck,
		iceFloor = input.iceFloor,
		noDuplicate = input.noDuplicate,
		tier = input.tier,
	}
	local result = ChestRules.Draw(input.kind, state, context, rng)
	local rig = if rigged then input.rig else nil
	if rig == nil or result == nil then
		return result
	end
	for _ = 1, ChestOpenRules.RigMaxTries do
		if result == nil or result.variant == rig then
			break
		end
		result = ChestRules.Draw(input.kind, state, context, rng)
	end
	return result
end

-- DEC-188 : chances de l'ouverture AVANT le tirage (même table que Draw : garantie, palier, glace) ; renvoie une
-- fonction rareté -> « 1 sur N » d'UN objet de cette rareté (nil si inconnue).
local function itemOneIn(input: BatchInput, state: Chest.DrawState, pity: { number }): (rarity: string) -> number?
	local odds = ChestRules.Odds(input.kind, {
		pity = pity,
		globe = input.globe,
		secretsOwned = state.owned,
		luck = input.luck,
		iceFloor = input.iceFloor,
		noDuplicate = input.noDuplicate,
		tier = input.tier,
	})
	return function(rarity: string): number?
		if odds == nil or odds.total <= 0 then
			return nil
		end
		if rarity == "Limited" then
			return if odds.limitedOneIn > 0 then odds.limitedOneIn else nil
		end
		for _, line in odds.rarities do
			if line.rarity == rarity and line.weight > 0 then
				local pool = ChestRules.PoolFor(odds, rarity)
				local n = if pool then math.max(#pool, 1) else 1
				return math.max(1, math.floor(odds.total * n / line.weight + 0.5))
			end
		end
		return nil
	end
end

local RANK_OF: { [string]: number } = {}

local function rankOf(rarity: string): number
	local cached = RANK_OF[rarity]
	if cached == nil then
		cached = ChestRules.Rank(rarity)
		RANK_OF[rarity] = cached
	end
	return cached
end

function ChestOpenRules.Batch(input: BatchInput, rng: Random): BatchResult
	local state: Chest.DrawState = input.state
	local shards = input.shards
	local pity = input.pity
	local history = input.history
	local bag = input.bag
	local out: BatchResult = {
		opened = 0,
		stopped = nil,
		results = {},
		state = state,
		shards = shards,
		pity = pity,
		history = history,
		bag = bag,
		newDiamonds = {},
		best = nil,
		bestDiamond = false,
		anomalies = {},
		shardsLost = 0,
	}
	if ChestRules.Spec(input.kind) == nil then
		out.stopped = "Invalid"
		return out
	end
	local wanted = math.clamp(math.floor(input.count), 1, ChestOpenRules.MaxBatch)
	local count = math.min(wanted, input.stock)
	if count <= 0 then
		out.stopped = "Empty"
		return out
	end
	for position = 1, count do
		-- Relecture QA S3-18 (2026-12-11) : plafond des éclats décidé AVANT le tirage (ChestRules.ShardCapBlocks) : aucun
		-- tirage n'est fait, donc ni « relance gratuite » ni pitié avancée ; le coffre reste en réserve (ou n'est pas
		-- acheté). Le coffre de glace (`clipShards`) s'ouvre toujours, les éclats en trop sont perdus (journal).
		if input.clipShards ~= true and ChestRules.ShardCapBlocks(shards) then
			out.stopped = "Cap"
			break
		end
		-- QA m1 : le forçage ne vaut que pour le 1er coffre du lot.
		local oneIn = itemOneIn(input, state, pity)
		local drawn = draw(input, state, pity, rng, position == 1)
		if drawn == nil then
			out.stopped = "Invalid"
			break
		end
		local applied, err = ChestRules.Apply(state, shards, drawn, input.clipShards == true)
		if applied == nil then
			out.stopped = err or "Cap"
			break
		end
		state = {
			owned = applied.owned,
			stars = applied.stars,
			frost = applied.frost,
			diamonds = applied.diamonds,
			charges = applied.charges,
		}
		shards = applied.shards
		out.shardsLost += applied.lost
		pity = drawn.nextPity
		if applied.anomaly ~= nil then
			table.insert(out.anomalies, `{applied.anomaly}:{drawn.item}`)
		end
		local bagFull = false
		if not drawn.duplicate and applied.anomaly == nil then
			bag, bagFull = autoBag(bag, input.equip, drawn.item)
		end
		local secret = drawn.secret
		if secret ~= nil then
			bag = autoBag(bag, input.equip, secret)
		end
		local diamond = drawn.variant == "DiamondFrost"
		local serial = if diamond then state.diamonds[drawn.item] or 0 else nil
		if drawn.diamondNew then
			table.insert(out.newDiamonds, drawn.item)
		end
		local entry = Catalog.ById[drawn.item]
		table.insert(out.results, {
			id = drawn.item,
			rarity = drawn.rarity,
			category = if entry then entry.category else "",
			duplicate = drawn.duplicate or applied.anomaly ~= nil,
			shards = drawn.shards + applied.guardShards,
			stars = drawn.stars,
			starAdded = drawn.starAdded,
			pity = drawn.pity,
			variant = drawn.variant,
			serial = serial,
			secret = secret,
			bagFull = bagFull,
			charges = if ChestRules.IsPotion(drawn.item) then (state.charges or {})[drawn.item] or 0 else nil,
			oneIn = oneIn(drawn.rarity), -- DEC-188 : vraie chance de CET objet, « 1 sur N » (compteur de l'arène)
		})
		history = CollectionSave.PushHistory(history, {
			at = input.now,
			kind = input.kind,
			item = drawn.item,
			variant = drawn.variant,
			serial = serial or 0,
			duplicate = drawn.duplicate,
			secret = false,
		})
		if secret ~= nil then
			history = CollectionSave.PushHistory(history, {
				at = input.now,
				kind = input.kind,
				item = secret,
				variant = "Normal",
				serial = 0,
				duplicate = false,
				secret = true,
			})
		end
		if out.best == nil or rankOf(drawn.rarity) > rankOf(out.best :: string) then
			out.best = drawn.rarity
		end
		out.bestDiamond = out.bestDiamond or diamond
		out.opened += 1
	end
	out.state = state
	out.shards = shards
	out.pity = pity
	out.history = history
	out.bag = bag
	return out
end

export type PickerInput = {
	chests: number,
	chestStock: { number },
	pity: { number },
	owned: { [string]: boolean },
	history: { HistoryEntry },
	globe: boolean,
	luck: Chest.LuckInput?, -- v7
	tier: number?, -- DEC-189 : palier de la vallée (chances du coffre unique)
}

-- État du menu des coffres (Remote ChestState) : chances lues dans LA table de ChestRules.Odds.
function ChestOpenRules.PickerState(input: PickerInput): Chest.PickerState
	local stock: { [string]: number } = {}
	local pity: { [string]: { number } } = {}
	local secretOneIn: { [string]: number } = {}
	local frost, diamond = 0, 0
	for _, kind in Chest.ChestKindList do
		stock[kind] = ChestOpenRules.StockOf(input.chests, input.chestStock, kind)
		pity[kind] = ChestOpenRules.PitySlice(input.pity, kind)
		local odds = ChestRules.Odds(
			kind,
			{ pity = input.pity, globe = input.globe, secretsOwned = input.owned, luck = input.luck, tier = input.tier }
		)
		if odds ~= nil then
			secretOneIn[kind] = odds.secretOneIn
			-- v7 : chances EXACTES du tirage (millionièmes), chance de variantes comprise.
			frost = odds.frostPpm / 1_000_000
			diamond = odds.diamondPpm / 1_000_000
		end
	end
	return {
		stock = stock,
		pity = pity,
		frost = frost,
		diamond = diamond,
		secretOneIn = secretOneIn,
		history = table.clone(input.history),
	}
end

-- Numéro de série arrivé : les entrées « n° en attente » de ce diamant le reçoivent. nil : aucune entrée à changer.
function ChestOpenRules.WithSerial(history: { HistoryEntry }, itemId: string, serial: number): { HistoryEntry }?
	local out: { HistoryEntry }? = nil
	for index, entry in history do
		if entry.item == itemId and entry.variant == "DiamondFrost" and entry.serial == 0 and not entry.secret then
			if out == nil then
				out = table.clone(history)
			end
			local copy: HistoryEntry = table.clone(entry)
			copy.serial = serial
			local target = out :: { HistoryEntry }
			target[index] = copy
		end
	end
	return out
end

return table.freeze(ChestOpenRules)
