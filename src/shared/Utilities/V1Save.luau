--!strict
-- V1Save : codage et assainissement PURS de l'entier `v1` du profil (contenu de la V1, DEC-066 ; CONTENU_V1 §3.9). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/V1Offline.spec. Appelé par Types/PlayerData (migration v12 -> v13,
-- assainissement). Contrats : Types/V1.
--
-- Disposition (un seul entier, 12 chiffres au plus en JSON ; 7 avant le chocolat d'Émile) :
--   bits 0 à 13  : plaques (bit n-1 = Types/V1.Plates[n])
--   bit 14       : école sur School_B          bit 15 : hôtel sur Hotel_B
--   bits 16-17   : emplacement du bar (0 = A, 1 = B, 2 = C)
--   bits 18-19   : emplacement de la cabane (0 = A, 1 = B, 2 = C)
--   bit 20       : apparition à la cabane
--   bits 21-36   : jour UTC (os.time() // 86 400, 0 = jamais) du dernier chocolat d'Émile reçu à la cabane (lot V1-3 bis :
--                  boost Vitesse offert une fois par jour réel ; +5 octets au pire cas, aucun autre champ de profil).
--   Au plus 2^37 - 1 = 137 438 953 471.
-- Assainissement (Sanitize, même esprit que VillageRules) : absent -> 0 SANS correction (profil d'avant la V1) ;
-- valeur illisible (non-nombre, NaN, négative, non entière, >= 2^53) -> 0 ("type") ; entier au-delà du format : bits
-- 37 et plus écartés ("bits") ; emplacement 3 (inexistant) -> A ("site") ; apparition à la cabane sans la cabane
-- achevée -> retirée ("spawn"). Une plaque sans l'étape précédente est GARDÉE (on ne retire jamais un achat) et
-- signalée ("orphan"). Jamais de remboursement.

local V1 = require(script.Parent.Parent.Types.V1)

type V1State = V1.V1State
type V1PlateId = V1.V1PlateId

export type SanitizeIssue = "type" | "bits" | "site" | "spawn" | "orphan"

local PLATE_COUNT = #V1.Plates
local PLATE_LIMIT = 2 ^ PLATE_COUNT -- 2^14
local SCHOOL_B = 2 ^ 14
local HOTEL_B = 2 ^ 15
local BAR_UNIT = 2 ^ 16
local TREEHOUSE_UNIT = 2 ^ 18
local SPAWN_BIT = 2 ^ 20
local CHOCOLATE_UNIT = 2 ^ 21
local CHOCOLATE_DAY_MAX = 2 ^ 16 - 1
local V1_MAX = 2 ^ 37 - 1

local INDEX_OF: { [string]: number } = {}
for index, id in V1.Plates do
	INDEX_OF[id] = index
end

local V1Save = {}

V1Save.V1Max = V1_MAX
V1Save.PlateCount = PLATE_COUNT
V1Save.ChocolateDayMax = CHOCOLATE_DAY_MAX

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value == math.floor(value) and value >= min and value <= max
end

local function hasBit(mask: number, index: number): boolean
	return (mask // 2 ^ (index - 1)) % 2 == 1
end

function V1Save.Decode(v1: number): V1State
	local value = if isInteger(v1, 0, V1_MAX) then v1 else 0
	return {
		plates = value % PLATE_LIMIT,
		schoolSiteB = (value // SCHOOL_B) % 2 == 1,
		hotelSiteB = (value // HOTEL_B) % 2 == 1,
		barSite = (value // BAR_UNIT) % 4,
		treehouseSite = (value // TREEHOUSE_UNIT) % 4,
		spawnTreehouse = (value // SPAWN_BIT) % 2 == 1,
		chocolateDay = (value // CHOCOLATE_UNIT) % 65536,
	}
end

-- Codage (champs hors bornes ramenés dans le format : jamais d'erreur).
function V1Save.Encode(state: V1State): number
	local plates = if isInteger(state.plates, 0, PLATE_LIMIT - 1) then state.plates else 0
	local bar = if isInteger(state.barSite, 0, 2) then state.barSite else 0
	local treehouse = if isInteger(state.treehouseSite, 0, 2) then state.treehouseSite else 0
	local day = if isInteger(state.chocolateDay, 0, CHOCOLATE_DAY_MAX) then state.chocolateDay else 0
	return plates
		+ (if state.schoolSiteB then SCHOOL_B else 0)
		+ (if state.hotelSiteB then HOTEL_B else 0)
		+ bar * BAR_UNIT
		+ treehouse * TREEHOUSE_UNIT
		+ (if state.spawnTreehouse then SPAWN_BIT else 0)
		+ day * CHOCOLATE_UNIT
end

function V1Save.HasPlate(v1: number, id: V1PlateId): boolean
	local index = INDEX_OF[id]
	return index ~= nil and hasBit(V1Save.Decode(v1).plates, index)
end

-- Ajoute une plaque (idempotent). Identifiant inconnu : valeur inchangée.
function V1Save.WithPlate(v1: number, id: V1PlateId): number
	local index = INDEX_OF[id]
	if index == nil then
		return v1
	end
	local state = V1Save.Decode(v1)
	if not hasBit(state.plates, index) then
		state.plates += 2 ^ (index - 1)
	end
	return V1Save.Encode(state)
end

-- Plaque dont l'étape précédente du même bâtiment manque.
local function hasOrphan(plates: number): boolean
	for index, id in V1.Plates do
		local step = V1.PlateStep[id]
		if hasBit(plates, index) and step > 1 and not hasBit(plates, index - 1) then
			return true
		end
	end
	return false
end

-- Assainissement du chargement : (valeur retenue, problèmes). Absent : 0 sans problème.
function V1Save.Sanitize(raw: unknown): (number, { SanitizeIssue })
	local issues: { SanitizeIssue } = {}
	if raw == nil then
		return 0, issues
	end
	if not isInteger(raw, 0, 2 ^ 53 - 1) then
		table.insert(issues, "type")
		return 0, issues
	end
	local value = raw :: number
	if value > V1_MAX then
		value = value % (V1_MAX + 1)
		table.insert(issues, "bits")
	end
	local state = V1Save.Decode(value)
	if state.barSite > 2 then
		state.barSite = 0
		table.insert(issues, "site")
	end
	if state.treehouseSite > 2 then
		state.treehouseSite = 0
		if table.find(issues, "site") == nil then
			table.insert(issues, "site")
		end
	end
	if state.spawnTreehouse and not hasBit(state.plates, INDEX_OF.Treehouse2) then
		state.spawnTreehouse = false
		table.insert(issues, "spawn")
	end
	if hasOrphan(state.plates) then
		table.insert(issues, "orphan")
	end
	return V1Save.Encode(state), issues
end

return table.freeze(V1Save)
