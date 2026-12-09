--!strict
-- StationModelRules : règles PURES des modèles de station (DEC-098, MODELES_STATION §2 à §5) : déblocages, étape ouverte, rang d'un emplacement dans son type, pose et retrait d'un objet, « Décorer pour moi », modèle le plus proche (migration), instantané client. Aucun service ni Instance. Propriétaire : lead-luau-developer.
--
-- Règle de la liste ordonnée (§4.2) : pour chaque type, `decor[type][r]` est posé sur le r-ième emplacement de ce
-- type du modèle adopté (StationModelSpec.slotsByType, par importance) ; au-delà, ou si l'emplacement n'est pas encore
-- ouvert (étape), l'entrée est gardée (réserve) et revient au retour sur un modèle qui a ce rang. Revenir à un modèle
-- redonne exactement la même décoration (critère 5).
--
-- API :
--   StationModelRules.Unlocked(spec, facts): boolean / UnlockedIds(facts): { string }
--   StationModelRules.StageOf(facts): number                   -- 0..8 (E0..E8)
--   StationModelRules.Spec(order): StationModelSpec            -- modèle adopté (repli : modèle 1)
--   StationModelRules.RankOf(spec, slotId): (DecorSlotSpec?, number?)
--   StationModelRules.IsOpen(slot, stage): boolean
--   StationModelRules.Placed(data, spec, stage): { { slot, entry } }  -- emplacements ouverts remplis
--   StationModelRules.CheckSet(input, slotId, objectIndex, baseIndex): SetDecision
--   StationModelRules.ApplySet(data, decision) / ApplyClear(data, spec, slotId): boolean
--   StationModelRules.AutoPlan(input, scope): AutoPlan         -- §5.1, pur et déterministe
--   StationModelRules.ClosestModel(spots, unlocked): number    -- migration §7 point 1
--   StationModelRules.ObjectQueue(input, slotType): { number } -- ordre des objets d'un type (rareté, étoiles, ordre)

local Catalog = require(script.Parent.Parent.Config.Catalog)
local StationModelsConfig = require(script.Parent.Parent.Config.StationModels)
local StationModels = require(script.Parent.Parent.Types.StationModels)

type StationModelSpec = StationModels.StationModelSpec
type DecorSlotSpec = StationModels.DecorSlotSpec
type DecorEntry = StationModels.DecorEntry
type ModelsData = StationModels.ModelsData
type UnlockFacts = StationModels.UnlockFacts
type StageFacts = StationModels.StageFacts
type AutoPlan = StationModels.AutoPlan

-- Entrée d'un calcul de pose : données du SERVEUR seulement.
export type DecorInput = {
	data: ModelsData,
	spec: StationModelSpec,
	stage: number,
	owned: { [string]: boolean }, -- collection.owned
	stars: { [string]: number }?, -- collection.stars
	cents: number, -- solde disponible
	priceOf: (kind: string) -> number?, -- prix d'une base (centimes) ; nil : pas vendue
	-- Emplacements du Réveil déjà occupés par le décor de leur bouton (StationDecorRules.TakenReveil) : ni pose, ni
	-- « Décorer pour moi » (point 6.5). nil : aucun.
	taken: { [string]: string }?,
}

export type SetDecision = {
	ok: boolean,
	refusal: string?, -- "Invalid" | "Locked" | "NotOwned" | "WrongType" | "Funds" | "Current"
	slotType: string?,
	rank: number?,
	object: number,
	base: number,
	cost: number, -- centimes à débiter (0 : objet de coffre, ou base reprise en réserve)
	fromReserve: boolean,
}

local RARITY_RANK: { [string]: number } = table.freeze({
	Divine = 7,
	Mythic = 6,
	Limited = 5,
	Legendary = 4,
	Epic = 3,
	Rare = 2,
	Common = 1,
})

local StationModelRules = {}

-- ===== Déblocages et étape =====

local function conditionMet(condition: string?, facts: UnlockFacts): boolean
	if condition == nil then
		return false
	elseif condition == "Start" then
		return true
	elseif condition == "Notebook" then
		return facts.notebook
	elseif condition == "Clients1000" then
		return facts.villageOpen
	elseif condition == "AltBar" then
		return facts.altBar
	elseif condition == "Village" then
		return facts.villagePlates >= 25
	elseif condition == "Chapter7" then
		return facts.chapter >= 7
	end
	local tier = tonumber(string.match(condition, "^Tier(%d+)$"))
	return tier ~= nil and facts.tier >= tier
end

-- Débloqué : condition remplie, ou (histoire coupée, D13) repli rempli. Aucun déblocage n'exige un autre joueur,
-- des Robux ni un coffre (contrôle M4).
function StationModelRules.Unlocked(spec: StationModelSpec, facts: UnlockFacts): boolean
	if conditionMet(spec.unlock, facts) then
		return true
	end
	return not facts.storyOn and spec.fallback ~= nil and conditionMet(spec.fallback, facts)
end

function StationModelRules.UnlockedIds(facts: UnlockFacts): { string }
	local ids: { string } = {}
	for _, spec in StationModelsConfig.List do
		if StationModelRules.Unlocked(spec, facts) then
			table.insert(ids, spec.id)
		end
	end
	return ids
end

-- Étape ouverte (§3.2) : E0 Réveil, E1 carnet, E2 village, E3 palier 3, E4 palier 4 (hôtel), E5 palier 5, E6 palier 6,
-- E7 palier 7, E8 palier 9 (chalet du lac, quartiers du bas). Lecture du joueur central ; aucune valeur du client.
function StationModelRules.StageOf(facts: StageFacts): number
	if not facts.notebook then
		return 0
	end
	local stage = 1
	if facts.villageOpen then
		stage = 2
	end
	local byTier = if facts.tier >= 9
		then 8
		elseif facts.tier >= 7 then 7
		elseif facts.tier >= 6 then 6
		elseif facts.tier >= 5 then 5
		elseif facts.tier >= 4 then 4
		elseif facts.tier >= 3 then 3
		else 1
	return math.max(stage, byTier)
end

function StationModelRules.Spec(order: number): StationModelSpec
	return StationModelsConfig.ByOrder[order] or StationModelsConfig.ByOrder[1]
end

function StationModelRules.IsOpen(slot: DecorSlotSpec, stage: number): boolean
	return slot.stage <= stage
end

-- Emplacement `slotId` du modèle et son rang dans son type (1 = le plus important).
function StationModelRules.RankOf(spec: StationModelSpec, slotId: unknown): (DecorSlotSpec?, number?)
	if typeof(slotId) ~= "string" then
		return nil, nil
	end
	local slot = spec.slotById[slotId]
	if slot == nil then
		return nil, nil
	end
	local list = spec.slotsByType[slot.type]
	return slot, table.find(list, slot)
end

local function entryAt(data: ModelsData, slotType: string, rank: number): DecorEntry?
	local list = data.decor[slotType]
	local entry = if list then list[rank] else nil
	return if entry and entry.base > 0 then entry else nil
end
StationModelRules.EntryAt = entryAt

export type PlacedPair = { slot: DecorSlotSpec, entry: DecorEntry }

-- Emplacements OUVERTS du modèle qui portent un objet (dans l'ordre d'importance).
function StationModelRules.Placed(data: ModelsData, spec: StationModelSpec, stage: number): { PlacedPair }
	local out: { PlacedPair } = {}
	for _, slot in spec.slots do
		if slot.stage <= stage then
			local _, rank = StationModelRules.RankOf(spec, slot.id)
			local entry = if rank then entryAt(data, slot.type, rank) else nil
			if entry then
				table.insert(out, { slot = slot, entry = entry })
			end
		end
	end
	return out
end

-- Genre de bâtiment de la base `baseIndex` du type (nil : base à créer ou non vendue).
function StationModelRules.BaseKind(slotType: string, baseIndex: number): string?
	local bases = StationModels.Bases[slotType]
	local base = if bases then bases[baseIndex] else nil
	return if base then base.kind else nil
end

-- Genre de base qui donne la beauté d'une entrée (objet de coffre : la 1re base vendue de son type, voie B).
function StationModelRules.BeautyKind(slotType: string, entry: DecorEntry): string?
	local kind = StationModelRules.BaseKind(slotType, entry.base)
	if kind ~= nil then
		return kind
	end
	for index = 1, #(StationModels.Bases[slotType] or {}) do
		local other = StationModelRules.BaseKind(slotType, index)
		if other ~= nil then
			return other
		end
	end
	return nil
end

-- ===== Poser, retirer =====

local function catalogEntry(objectIndex: number): any
	local id = Catalog.Order[objectIndex]
	return if id then Catalog.ById[id] else nil
end
StationModelRules.CatalogEntry = catalogEntry

-- Décision de DecorSet(slotId, objectIndex, baseIndex). objectIndex > 0 : objet de coffre (possédé, du bon type) ;
-- 0 : base `baseIndex` (réserve d'abord, sinon achetée au prix du décor). Pure : rien n'est écrit.
function StationModelRules.CheckSet(
	input: DecorInput,
	slotId: unknown,
	objectIndex: unknown,
	baseIndex: unknown
): SetDecision
	local refused: SetDecision = { ok = false, object = 0, base = 0, cost = 0, fromReserve = false }
	local slot, rank = StationModelRules.RankOf(input.spec, slotId)
	if slot == nil or rank == nil then
		refused.refusal = "Invalid"
		return refused
	end
	refused.slotType, refused.rank = slot.type, rank
	if not StationModelRules.IsOpen(slot, input.stage) then
		refused.refusal = "Locked"
		return refused
	end
	if input.taken and input.taken[slot.id] ~= nil then
		refused.refusal = "Busy" -- le décor du bouton du Réveil occupe déjà cette place
		return refused
	end
	if typeof(objectIndex) ~= "number" or objectIndex ~= objectIndex or objectIndex % 1 ~= 0 then
		refused.refusal = "Invalid"
		return refused
	end
	local current = entryAt(input.data, slot.type, rank)
	if objectIndex > 0 then
		local item = catalogEntry(objectIndex)
		if item == nil or input.owned[item.id] ~= true then
			refused.refusal = "NotOwned"
			return refused
		end
		if item.slot ~= slot.type then
			refused.refusal = "WrongType"
			return refused
		end
		if current and current.object == objectIndex then
			refused.refusal = "Current"
			return refused
		end
		return {
			ok = true,
			slotType = slot.type,
			rank = rank,
			object = objectIndex,
			base = 1,
			cost = 0,
			fromReserve = false,
		}
	end
	if objectIndex ~= 0 then
		refused.refusal = "Invalid"
		return refused
	end
	local bases = StationModels.Bases[slot.type]
	if typeof(baseIndex) ~= "number" or baseIndex % 1 ~= 0 or baseIndex < 1 or baseIndex > #bases then
		refused.refusal = "Invalid"
		return refused
	end
	if current and current.object == 0 and current.base == baseIndex then
		refused.refusal = "Current"
		return refused
	end
	local reserve = input.data.reserve[slot.type]
	if reserve and (reserve[baseIndex] or 0) > 0 then
		return {
			ok = true,
			slotType = slot.type,
			rank = rank,
			object = 0,
			base = baseIndex,
			cost = 0,
			fromReserve = true,
		}
	end
	local kind = bases[baseIndex].kind
	local price = if kind then input.priceOf(kind) else nil
	if price == nil then
		refused.refusal = "Locked" -- base pas encore vendue (igloo, sculpture, fanions, arche offerte)
		return refused
	end
	if input.cents < price then
		refused.refusal = "Funds"
		refused.cost = price
		return refused
	end
	return {
		ok = true,
		slotType = slot.type,
		rank = rank,
		object = 0,
		base = baseIndex,
		cost = price,
		fromReserve = false,
	}
end

local function listOf(data: ModelsData, slotType: string): { DecorEntry }
	local list = data.decor[slotType]
	if list == nil then
		list = {}
		data.decor[slotType] = list
	end
	return list
end

local function addReserve(data: ModelsData, slotType: string, baseIndex: number, delta: number)
	local counts = data.reserve[slotType]
	if counts == nil then
		counts = {}
		data.reserve[slotType] = counts
	end
	local bases = StationModels.Bases[slotType]
	for index = 1, #bases do
		counts[index] = counts[index] or 0
	end
	counts[baseIndex] = math.clamp((counts[baseIndex] or 0) + delta, 0, StationModels.MaxReservePerBase)
end

-- Ce qui occupe le rang quitte l'emplacement : une base retourne en réserve, un objet de coffre reste dans la
-- Collection (il n'a jamais été consommé).
local function vacate(data: ModelsData, slotType: string, rank: number)
	local list = listOf(data, slotType)
	local entry = list[rank]
	if entry and entry.base > 0 and entry.object == 0 then
		addReserve(data, slotType, entry.base, 1)
	end
	if rank <= #list then
		list[rank] = { object = 0, base = 0, pinned = false }
	end
end

-- Écrit une décision acceptée (APRÈS le débit éventuel). Synchrone. Un objet de coffre déjà posé ailleurs (même
-- type) quitte son ancien rang : il n'est jamais posé deux fois.
function StationModelRules.ApplySet(data: ModelsData, decision: SetDecision)
	assert(decision.ok and decision.slotType and decision.rank, "[StationModelRules] décision refusée")
	local slotType, rank = decision.slotType :: string, decision.rank :: number
	local list = listOf(data, slotType)
	if decision.object > 0 then
		for index, entry in list do
			if entry.object == decision.object and index ~= rank then
				list[index] = { object = 0, base = 0, pinned = false }
			end
		end
	end
	vacate(data, slotType, rank)
	for index = #list + 1, rank - 1 do
		list[index] = { object = 0, base = 0, pinned = false }
	end
	list[rank] = { object = decision.object, base = decision.base, pinned = true }
	if decision.fromReserve then
		addReserve(data, slotType, decision.base, -1)
	end
end

-- Retire l'objet d'un emplacement (« Ranger », gratuit). false : emplacement inconnu ou déjà vide.
function StationModelRules.ApplyClear(data: ModelsData, spec: StationModelSpec, slotId: unknown): boolean
	local slot, rank = StationModelRules.RankOf(spec, slotId)
	if slot == nil or rank == nil or entryAt(data, slot.type, rank) == nil then
		return false
	end
	vacate(data, slot.type, rank)
	return true
end

-- ===== « Décorer pour moi » (§5.1) =====

-- Objets de coffre possédés d'un type, du plus beau au moins beau : rareté décroissante, étoiles, puis ordre de la
-- collection. (Le style du modèle n'est pas encore porté par le catalogue : critère sauté, sans effet sur l'ordre.)
function StationModelRules.ObjectQueue(input: DecorInput, slotType: string): { number }
	local queue: { number } = {}
	for index, id in Catalog.Order do
		local item = Catalog.ById[id]
		if item and item.slot == slotType and input.owned[id] == true then
			table.insert(queue, index)
		end
	end
	local stars = input.stars or {}
	table.sort(queue, function(p: number, q: number): boolean
		local a, b = Catalog.ById[Catalog.Order[p]], Catalog.ById[Catalog.Order[q]]
		local ra, rb = RARITY_RANK[a.rarity] or 0, RARITY_RANK[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		local sa, sb = stars[a.id] or 0, stars[b.id] or 0
		if sa ~= sb then
			return sa > sb
		end
		return p < q
	end)
	return queue
end

local function copyData(data: ModelsData): ModelsData
	local decor: { [string]: { DecorEntry } } = {}
	for slotType, list in data.decor do
		local out: { DecorEntry } = {}
		for index, e in list do
			out[index] = { object = e.object, base = e.base, pinned = e.pinned }
		end
		decor[slotType] = out
	end
	local reserve: { [string]: { number } } = {}
	for slotType, counts in data.reserve do
		reserve[slotType] = table.clone(counts)
	end
	return { model = data.model, seen = data.seen, decor = decor, reserve = reserve }
end
StationModelRules.Copy = copyData

-- Plan de « Décorer pour moi ». Fill : emplacements ouverts non épinglés ; Redo : tous les emplacements ouverts
-- (épingles retirées). Les objets posés sur un rang non concerné (épinglé, pas encore ouvert, au-delà du modèle)
-- restent en place et ne sont jamais posés deux fois. Bases : réserve d'abord (gratuite), sinon la 1re base vendue
-- du type, achetée tant que l'argent suffit (jamais de solde négatif) ; le reste reste vide et est compté.
function StationModelRules.AutoPlan(input: DecorInput, scope: string): AutoPlan
	local before = input.data
	local work = copyData(before)
	local redo = scope == "Redo"
	local spec, stage = input.spec, input.stage
	local cost, placed, empty = 0, 0, 0
	for _, slotType in StationModels.DecorSlotTypeList do
		local slots = spec.slotsByType[slotType]
		if slots == nil then
			continue
		end
		local list = listOf(work, slotType)
		-- Rangs concernés : ouverts, et non épinglés (Fill).
		local targets: { number } = {}
		for rank, slot in slots do
			if StationModelRules.IsOpen(slot, stage) and not (input.taken and input.taken[slot.id] ~= nil) then
				local entry = list[rank]
				if redo or entry == nil or not entry.pinned then
					table.insert(targets, rank)
				end
			end
		end
		-- Libère les rangs concernés (bases -> réserve) ; les objets des autres rangs restent pris.
		for _, rank in targets do
			vacate(work, slotType, rank)
		end
		local taken: { [number]: boolean } = {}
		for _, entry in list do
			if entry.object > 0 then
				taken[entry.object] = true
			end
		end
		local queue: { number } = {}
		for _, objectIndex in StationModelRules.ObjectQueue(input, slotType) do
			if not taken[objectIndex] then
				table.insert(queue, objectIndex)
			end
		end
		local nextObject = 1
		local sold: number? = nil
		for index = 1, #(StationModels.Bases[slotType] or {}) do
			local kind = StationModelRules.BaseKind(slotType, index)
			if kind and input.priceOf(kind) ~= nil then
				sold = index
				break
			end
		end
		for _, rank in targets do
			local entry: DecorEntry? = nil
			if nextObject <= #queue then
				entry = { object = queue[nextObject], base = 1, pinned = false }
				nextObject += 1
			else
				local counts = work.reserve[slotType]
				local fromReserve: number? = nil
				if counts then
					for baseIndex, n in counts do
						if n > 0 then
							fromReserve = baseIndex
							break
						end
					end
				end
				if fromReserve then
					addReserve(work, slotType, fromReserve, -1)
					entry = { object = 0, base = fromReserve, pinned = false }
				elseif sold then
					local price = input.priceOf(StationModelRules.BaseKind(slotType, sold) :: string) :: number
					if cost + price <= input.cents then
						cost += price
						entry = { object = 0, base = sold, pinned = false }
					end
				end
			end
			for index = #list + 1, rank - 1 do
				list[index] = { object = 0, base = 0, pinned = false }
			end
			if entry then
				list[rank] = entry
				local old = entryAt(before, slotType, rank)
				if old == nil or old.object ~= entry.object or old.base ~= entry.base then
					placed += 1
				end
			else
				list[rank] = { object = 0, base = 0, pinned = false }
				empty += 1
			end
		end
	end
	return { decor = work.decor, reserve = work.reserve, cost = cost, placed = placed, empty = empty }
end

-- ===== Migration (§7 point 1) =====

-- Modèle le plus proche d'un profil : pour chaque modèle débloqué, nombre de bâtiments déjà sur l'emplacement que ce
-- modèle leur donne ; le plus grand gagne, à égalité le plus petit numéro. `spots` : famille du modèle -> identifiant
-- d'emplacement occupé aujourd'hui (Rental -> "Rental_B"…). Aucun bâtiment : modèle 1.
function StationModelRules.ClosestModel(spots: { [string]: string }, unlocked: { [string]: boolean }?): number
	local best, bestScore = 1, -1
	for _, spec in StationModelsConfig.List do
		if unlocked == nil or unlocked[spec.id] or spec.order == 1 then
			local score = 0
			for family, spotId in spots do
				if (spec.buildings :: any)[family] == spotId then
					score += 1
				end
			end
			if score > bestScore then
				best, bestScore = spec.order, score
			end
		end
	end
	return best
end

-- Pire cas de sauvegarde (contrôle S1, MODELES_STATION §7) : pour chaque type, le plus grand nombre d'emplacements
-- des 10 modèles, plus `reserveEntries` rangs de réserve (60 par défaut, répartis sur les types), chaque rang rempli
-- d'un objet épinglé distinct (rangs 193 à 256 de l'ordre figé) ; toutes les bases en réserve à 99 ; 10 plans annoncés, modèle 10.
function StationModelRules.WorstCase(reserveEntries: number?): ModelsData
	local extra = reserveEntries or 60
	local data: ModelsData =
		{ model = StationModels.ModelCount, seen = 2 ^ StationModels.ModelCount - 1, decor = {}, reserve = {} }
	local types = StationModels.DecorSlotTypeList
	for index, slotType in types do
		local most = 0
		for _, spec in StationModelsConfig.List do
			most = math.max(most, #(spec.slotsByType[slotType] or {}))
		end
		local share = extra // #types + (if index <= extra % #types then 1 else 0)
		local count = math.min(most + share, StationModels.MaxEntriesPerType)
		local list: { DecorEntry } = {}
		for rank = 1, count do
			list[rank] = { object = 192 + rank, base = #StationModels.Bases[slotType], pinned = true } -- distincts
		end
		data.decor[slotType] = list
		local counts: { number } = {}
		for baseIndex = 1, #StationModels.Bases[slotType] do
			counts[baseIndex] = StationModels.MaxReservePerBase
		end
		data.reserve[slotType] = counts
	end
	return data
end

-- Bits `mu` : plan annoncé ?
function StationModelRules.IsSeen(seen: number, order: number): boolean
	return (seen // 2 ^ (order - 1)) % 2 == 1
end

function StationModelRules.WithSeen(seen: number, order: number): number
	if StationModelRules.IsSeen(seen, order) then
		return seen
	end
	return seen + 2 ^ (order - 1)
end

return table.freeze(StationModelRules)
