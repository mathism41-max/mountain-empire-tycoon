--!strict
-- StationCodec : codage compact de la station pour la sauvegarde (demi-stud, entiers) et décodage défensif. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement). Format : Types/Station (Encoded*),
-- docs/TechnicalArchitecture.md §5.
--
-- Decode(raw) ne lève jamais d'erreur : la donnée lue sur disque est traitée comme hostile (corruption,
-- ancienne version). Toute entrée invalide est écartée et comptée ; l'appelant journalise le compte.
-- Contrôles : types, entiers, bornes (Config/Limits), identifiants uniques, catalogue, plafonds du FORMAT
-- (SchemaMax*). Les plafonds de JEU, les zones et les chevauchements sont revérifiés par les services.
-- Encode(station) quantifie puis repasse chaque entrée par les mêmes contrôles (une valeur NaN ou hors
-- bornes ne part jamais sur disque).

local Limits = require(script.Parent.Parent.Config.Limits)
local Station = require(script.Parent.Parent.Types.Station)

type StationData = Station.StationData
type EncodedStation = Station.EncodedStation

local COORD2_LIMIT = Limits.CoordinateLimit * 2
local WIDTH2_MIN = Limits.SlopeWidthMin * 2
local WIDTH2_MAX = Limits.SlopeWidthMax * 2
local SLOPE_HEADER = 2 -- id, width2
local MIN_SLOPE_POINTS = 2

local StationCodec = {}

local function isInt(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value >= min and value <= max and math.floor(value) == value
end

local function quantize(v: number): number
	return math.round(v * 2)
end

-- Identifiant valide et pas encore vu ; le marque comme vu.
local function claimId(id: unknown, seen: { [number]: boolean }): boolean
	if not isInt(id, 1, Limits.MaxId) or seen[id :: number] then
		return false
	end
	seen[id :: number] = true
	return true
end

-- ===== Contrôle d'une entrée codée (commun à Decode et Encode) =====

local function checkBuilding(entry: unknown, seen: { [number]: boolean }): boolean
	if typeof(entry) ~= "table" then
		return false
	end
	local e = entry :: { any }
	return typeof(e[2]) == "string"
		and Station.BuildingKinds[e[2]] == true
		and isInt(e[3], -COORD2_LIMIT, COORD2_LIMIT)
		and isInt(e[4], -COORD2_LIMIT, COORD2_LIMIT)
		and isInt(e[5], 0, Limits.RotationSteps - 1)
		and claimId(e[1], seen)
end

local function checkSlope(entry: unknown, seen: { [number]: boolean }): boolean
	if typeof(entry) ~= "table" then
		return false
	end
	local e = entry :: { any }
	local count = #e
	local coords = count - SLOPE_HEADER
	if coords < MIN_SLOPE_POINTS * 2 or coords % 2 ~= 0 or coords / 2 > Limits.MaxSlopePoints then
		return false
	end
	if not isInt(e[2], WIDTH2_MIN, WIDTH2_MAX) then
		return false
	end
	for i = SLOPE_HEADER + 1, count do
		if not isInt(e[i], -COORD2_LIMIT, COORD2_LIMIT) then
			return false
		end
	end
	return claimId(e[1], seen)
end

local function checkLift(entry: unknown, seen: { [number]: boolean }): boolean
	if typeof(entry) ~= "table" then
		return false
	end
	local e = entry :: { any }
	for i = 3, 6 do
		if not isInt(e[i], -COORD2_LIMIT, COORD2_LIMIT) then
			return false
		end
	end
	-- Gares confondues : téléski dégénéré.
	if e[3] == e[5] and e[4] == e[6] then
		return false
	end
	return typeof(e[2]) == "string" and Station.LiftKinds[e[2]] == true and claimId(e[1], seen)
end

-- ===== Décodage =====

-- Décode une station lue sur disque. Renvoie toujours une station valide et le nombre d'entrées écartées.
function StationCodec.Decode(raw: unknown): (StationData, number)
	local station = Station.Empty()
	if typeof(raw) ~= "table" then
		return station, if raw == nil then 0 else 1
	end
	local r = raw :: { [string]: any }
	local seen: { [number]: boolean } = {}
	local dropped = 0
	local maxId = 0

	local function list(value: unknown): { any }
		if typeof(value) == "table" then
			return value :: { any }
		end
		if value ~= nil then
			dropped += 1
		end
		return {}
	end

	for _, entry in ipairs(list(r.b)) do
		if #station.buildings < Limits.SchemaMaxBuildings and checkBuilding(entry, seen) then
			local e = entry :: { any }
			table.insert(station.buildings, { id = e[1], kind = e[2], x = e[3] / 2, z = e[4] / 2, rot = e[5] })
			maxId = math.max(maxId, e[1])
		else
			dropped += 1
		end
	end

	for _, entry in ipairs(list(r.s)) do
		if #station.slopes < Limits.SchemaMaxSlopes and checkSlope(entry, seen) then
			local e = entry :: { number }
			local points: { Vector2 } = {}
			for i = SLOPE_HEADER + 1, #e, 2 do
				table.insert(points, Vector2.new(e[i] / 2, e[i + 1] / 2))
			end
			table.insert(station.slopes, { id = e[1], width = e[2] / 2, points = points })
			maxId = math.max(maxId, e[1])
		else
			dropped += 1
		end
	end

	for _, entry in ipairs(list(r.l)) do
		if #station.lifts < Limits.SchemaMaxLifts and checkLift(entry, seen) then
			local e = entry :: { any }
			table.insert(station.lifts, {
				id = e[1],
				kind = e[2],
				bottom = Vector2.new(e[3] / 2, e[4] / 2),
				top = Vector2.new(e[5] / 2, e[6] / 2),
			})
			maxId = math.max(maxId, e[1])
		else
			dropped += 1
		end
	end

	-- nextId : valeur sauvegardée si valide, jamais inférieure au plus grand identifiant + 1.
	local savedNext = if isInt(r.n, 1, Limits.MaxId) then r.n :: number else 1
	station.nextId = math.max(savedNext, maxId + 1)
	return station, dropped
end

-- ===== Codage =====

-- Code une station en mémoire. Renvoie la forme codée et le nombre d'entrées écartées (invalides après
-- quantification, ou au-delà des plafonds du format) : 0 en fonctionnement normal.
function StationCodec.Encode(station: StationData): (EncodedStation, number)
	local seen: { [number]: boolean } = {}
	local dropped = 0
	local encoded: EncodedStation = { n = station.nextId, b = {}, s = {}, l = {} }

	for _, building in station.buildings do
		local e: Station.EncodedBuilding =
			{ building.id, building.kind, quantize(building.x), quantize(building.z), building.rot }
		if #encoded.b < Limits.SchemaMaxBuildings and checkBuilding(e, seen) then
			table.insert(encoded.b, e)
		else
			dropped += 1
		end
	end

	for _, slope in station.slopes do
		local e: { number } = { slope.id, quantize(slope.width) }
		for _, point in slope.points do
			table.insert(e, quantize(point.X))
			table.insert(e, quantize(point.Y))
		end
		if #encoded.s < Limits.SchemaMaxSlopes and checkSlope(e, seen) then
			table.insert(encoded.s, e)
		else
			dropped += 1
		end
	end

	for _, lift in station.lifts do
		local e: Station.EncodedLift = {
			lift.id,
			lift.kind,
			quantize(lift.bottom.X),
			quantize(lift.bottom.Y),
			quantize(lift.top.X),
			quantize(lift.top.Y),
		}
		if #encoded.l < Limits.SchemaMaxLifts and checkLift(e, seen) then
			table.insert(encoded.l, e)
		else
			dropped += 1
		end
	end

	if not isInt(encoded.n, 1, Limits.MaxId) then
		encoded.n = 1
	end
	return encoded, dropped
end

-- Arrondit une coordonnée au demi-stud (ce que la sauvegarde conservera). Utile aux services pour
-- stocker en mémoire exactement ce qui sera relu.
function StationCodec.Snap(v: number): number
	return quantize(v) / 2
end

return table.freeze(StationCodec)
