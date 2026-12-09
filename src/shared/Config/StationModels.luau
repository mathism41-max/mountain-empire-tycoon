--!strict
-- StationModels (Config) : les 10 « plans d'Émile » typés (DEC-098, docs/design/MODELES_STATION.md v1.2), construits à partir des plans de l'Art (Config/StationModelPlans, copies de assets/plans/station_models/*.luau), avec les déblocages (§2.1) et les points fixes de l'histoire (§2.3). Propriétaire : lead-luau-developer (forme) ; positions : art-blender-artist ; déblocages : game-economy-designer.
--
-- Mise à jour des plans : recopier les 10 fichiers `assets/plans/station_models/plan_*.luau` (générés par
-- tools/blender/station_plans.py, à ne pas éditer) dans `src/shared/Config/StationModelPlans/`, puis lancer
-- tests/unit/StationModels.spec (forme, totaux, chevauchements, points fixes de l'histoire).
--
-- API :
--   StationModels.List : { StationModelSpec }            -- par n° de plan (order 1..10)
--   StationModels.ById : { [id]: StationModelSpec }
--   StationModels.ByOrder : { [order]: StationModelSpec }
--   StationModels.StoryReserves : { StoryReserve }       -- points fixes de l'histoire (story_reserves.json)
--   StationModels.FirstModel : "Heritage"                 -- modèle du Réveil (critère 1)

local StationModelsTypes = require(script.Parent.Parent.Types.StationModels)

type StationModelSpec = StationModelsTypes.StationModelSpec
type DecorSlotSpec = StationModelsTypes.DecorSlotSpec
type QuarterSpec = StationModelsTypes.QuarterSpec
type UnlockCondition = StationModelsTypes.UnlockCondition

-- Point fixe de l'histoire (assets/plans/station_models/story_reserves.json, MODELES_STATION §2.3) : aucun
-- emplacement de décor, aucun bâtiment, aucune maison de quartier dans la marge. "seg" : segment a-b ; "disc" :
-- centre ; "rect" : x0, z0, x1, z1. Marge en mètres.
export type StoryReserve = {
	name: string,
	kind: "seg" | "disc" | "rect",
	a: Vector2,
	b: Vector2?,
	margin: number,
}

local PLAN_FILES = {
	"plan_01_Heritage",
	"plan_02_BuvetteStreet",
	"plan_03_OldStation",
	"plan_04_TwoBanks",
	"plan_05_FirHamlets",
	"plan_06_Perched",
	"plan_07_GrandRue",
	"plan_08_VillageSquare",
	"plan_09_Lights",
	"plan_10_WholeValley",
}

-- Déblocages (MODELES_STATION §2.1) : condition, puis repli sans l'histoire (D13).
local UNLOCKS: { [string]: { unlock: UnlockCondition, fallback: UnlockCondition? } } = {
	Heritage = { unlock = "Start" },
	BuvetteStreet = { unlock = "Notebook" },
	OldStation = { unlock = "Notebook" },
	TwoBanks = { unlock = "Clients1000" },
	FirHamlets = { unlock = "Tier3" },
	Perched = { unlock = "AltBar", fallback = "Tier4" },
	GrandRue = { unlock = "Village", fallback = "Tier5" },
	VillageSquare = { unlock = "Tier5" },
	Lights = { unlock = "Chapter7", fallback = "Tier6" },
	WholeValley = { unlock = "Tier8" },
}

local STYLES: { [string]: StationModelsTypes.ModelStyle } = {
	patrimoine = "Heritage",
	bois = "Wood",
	givre = "Frost",
	["lumière"] = "Light",
}

-- Emplacements fixes du Réveil (ValleyTemplate.Spots) par type : les 7 emplacements « reveil » des plans.
local REVEIL_SPOTS: { [string]: string } = {
	Fir = "Fir1",
	Bench = "Bench1",
	Lamp = "Lantern1",
	Garland = "Bunting1",
	SmallDecor = "Sled1",
	Flag = "FlagPole1",
	Deckchair = "Deckchair1",
}

local function stageOf(text: unknown): number
	local n = if typeof(text) == "string" then tonumber(string.match(text, "^E(%d)$")) else nil
	assert(n ~= nil and n >= 0 and n <= 8, `[Config.StationModels] étape invalide {tostring(text)}`)
	return n :: number
end

local function vec(pair: any): Vector2?
	if typeof(pair) ~= "table" then
		return nil
	end
	return Vector2.new(pair[1], pair[2])
end

local function buildSlot(row: any, modelId: string): DecorSlotSpec
	local slotType = row[2]
	assert(StationModelsTypes.DecorSlotTypes[slotType] == true, `[Config.StationModels] {modelId} : type {slotType}`)
	local host = row[8]
	local slot: DecorSlotSpec = {
		id = row[1],
		type = slotType,
		x = row[3],
		z = row[4],
		rot = row[5],
		stage = stageOf(row[6]),
		importance = row[7],
		host = host,
		place = row[9] or "",
		a = vec(row.a),
		b = vec(row.b),
		reveil = if host == "reveil" then REVEIL_SPOTS[slotType] else nil,
	}
	return table.freeze(slot)
end

local function buildQuarter(raw: any): QuarterSpec
	local houses = {}
	for _, h in raw.houses do
		table.insert(houses, table.freeze({ id = h[1], x = h[2], z = h[3], rot = h[4], variant = h[5] }))
	end
	return table.freeze({ tier = raw.tier, name = raw.name, houses = table.freeze(houses) })
end

local function buildModel(raw: any): StationModelSpec
	local id: string = raw.id
	local unlock = UNLOCKS[id]
	assert(unlock ~= nil, `[Config.StationModels] déblocage absent pour {id}`)
	local slots: { DecorSlotSpec } = {}
	for _, row in raw.slots do
		table.insert(slots, buildSlot(row, id))
	end
	table.sort(slots, function(p: DecorSlotSpec, q: DecorSlotSpec): boolean
		return p.importance < q.importance
	end)
	local byType: { [string]: { DecorSlotSpec } } = {}
	local byId: { [string]: DecorSlotSpec } = {}
	for _, slot in slots do
		local list = byType[slot.type]
		if list == nil then
			list = {}
			byType[slot.type] = list
		end
		table.insert(list, slot)
		assert(byId[slot.id] == nil, `[Config.StationModels] {id} : emplacement {slot.id} en double`)
		byId[slot.id] = slot
	end
	for slotType, list in byType do
		byType[slotType] = table.freeze(list) :: any
	end
	local quarters: { QuarterSpec } = {}
	for _, q in raw.quarters do
		table.insert(quarters, buildQuarter(q))
	end
	local slopes = {}
	for index = 1, 3 do
		slopes[index] = raw.slopes[index]
	end
	local style = STYLES[raw.style]
	assert(style ~= nil, `[Config.StationModels] {id} : style {tostring(raw.style)}`)
	local spec: StationModelSpec = {
		id = id,
		order = raw.order,
		name = raw.name,
		style = style,
		unlock = unlock.unlock,
		fallback = unlock.fallback,
		buildings = table.freeze(table.clone(raw.buildings)),
		villageSites = table.freeze(table.clone(raw.villageSites)),
		slopes = table.freeze(slopes),
		quarters = table.freeze(quarters),
		slots = table.freeze(slots),
		slotsByType = table.freeze(byType) :: any,
		slotById = table.freeze(byId),
	}
	return table.freeze(spec)
end

local Plans = script.Parent:WaitForChild("StationModelPlans")

local LIST: { StationModelSpec } = {}
local BY_ID: { [string]: StationModelSpec } = {}
local BY_ORDER: { [number]: StationModelSpec } = {}
for _, name in PLAN_FILES do
	local module = Plans:FindFirstChild(name)
	assert(module ~= nil and module:IsA("ModuleScript"), `[Config.StationModels] plan {name} absent`)
	local spec = buildModel(require(module) :: any)
	assert(BY_ORDER[spec.order] == nil, `[Config.StationModels] n° de plan {spec.order} en double`)
	table.insert(LIST, spec)
	BY_ID[spec.id] = spec
	BY_ORDER[spec.order] = spec
end
table.sort(LIST, function(p: StationModelSpec, q: StationModelSpec): boolean
	return p.order < q.order
end)

local function reserve(
	name: string,
	kind: "seg" | "disc" | "rect",
	a: Vector2,
	b: Vector2?,
	margin: number
): StoryReserve
	return table.freeze({ name = name, kind = kind, a = a, b = b, margin = margin })
end

-- Recopie de assets/plans/station_models/story_reserves.json (MODELES_STATION §2.3 ; narration, commit bceef38).
local STORY_RESERVES: { StoryReserve } = table.freeze({
	reserve("Footprints", "seg", Vector2.new(-170, 150), Vector2.new(-150, 230), 4),
	reserve("FootprintsStop", "disc", Vector2.new(-150, 230), nil, 6),
	reserve("Stone1", "disc", Vector2.new(-178, 120), nil, 4),
	reserve("Stone2", "disc", Vector2.new(-143, -6), nil, 4),
	reserve("Stone3", "disc", Vector2.new(-160, 327), nil, 4),
	reserve("Stone4", "disc", Vector2.new(0, 514), nil, 4),
	reserve("SummitArrival", "disc", Vector2.new(0, 504), nil, 4),
	reserve("Stone5", "disc", Vector2.new(15, 575), nil, 4),
	reserve("Stone6", "disc", Vector2.new(-40, 650), nil, 6),
	reserve("OldGroomerGarage", "rect", Vector2.new(-187, 39), Vector2.new(-173, 51), 3),
	reserve("LanternCarvings", "disc", Vector2.new(-158, -60), nil, 30),
})

return table.freeze({
	List = table.freeze(LIST),
	ById = table.freeze(BY_ID),
	ByOrder = table.freeze(BY_ORDER),
	StoryReserves = STORY_RESERVES,
	FirstModel = "Heritage",
})
