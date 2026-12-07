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
-- Format v2 (schéma PlayerData 2) : niveau, prix payé (centimes) et indicateur « offerte ». La forme v1 est
-- convertie par la migration PlayerData v1 -> v2 AVANT le décodage : ce module ne lit que la forme v2.
-- Format v6 (schéma PlayerData 6, phase 3) : AJOUTS EN FIN D'ENTRÉE seulement (rien n'est réinterprété) :
-- bâtiment à 12 éléments (+ c1, c2, c3, fineRot), téléski à 11 éléments (+ c1, c2, c3), liste optionnelle `q`
-- (neige : { slopeId, h1..hn }, h = qualité x 2). Une entrée v2 (8 éléments) reste lue : couleurs 0, fineRot 0.
-- Encode écrit toujours la forme v6 complète.
-- Alpha, lot 2 (garde de publication) : une entrée de bâtiment ou de remontée BIEN FORMÉE mais d'un genre INCONNU de
-- ce code (ajouté par une version plus récente) n'est plus écartée : elle est gardée telle quelle dans
-- station.foreign (aucun service ne la lit), son identifiant reste réservé (nextId au-delà) et Encode la réécrit à
-- l'identique, dans la limite des plafonds du format (SchemaMax*, entrées connues d'abord). Bien formée : 8 à
-- FOREIGN_MAX_LENGTH éléments, identifiant valide et unique, genre = nom court (lettre puis lettres, chiffres ou _),
-- tous les autres éléments entiers dans [-MaxCents, MaxCents]. Limite : seul un serveur qui a CE code protège ainsi
-- les genres futurs ; un serveur plus ancien efface encore ce qu'il ne connaît pas (arrêter les anciens serveurs à la
-- publication, docs/TechnicalArchitecture.md).
-- Format v10 (schéma PlayerData 10, construction encadrée B6) : bâtiment posé sur un emplacement à 13 éléments
-- (+ spot, chaîne Types/Spots.IdPattern de 16 caractères au plus) ; un décor ou le café restent à 12. Une entrée
-- étrangère peut aussi finir par un identifiant d'emplacement (genre futur posé sur un emplacement).

local Limits = require(script.Parent.Parent.Config.Limits)
local Spots = require(script.Parent.Parent.Types.Spots)
local Station = require(script.Parent.Parent.Types.Station)

type StationData = Station.StationData
type EncodedStation = Station.EncodedStation

local COORD2_LIMIT = Limits.CoordinateLimit * 2
local WIDTH2_MIN = Limits.SlopeWidthMin * 2
local WIDTH2_MAX = Limits.SlopeWidthMax * 2
local SLOPE_HEADER = 3 -- id, width2, paid
local MIN_SLOPE_POINTS = 2
local BUILDING_BASE = 8 -- { id, kind, x2, z2, rot, level, paid, gifted }
local BUILDING_FULL = BUILDING_BASE + Limits.ColorSlots + 1 -- + c1, c2, c3, fineRot (v6)
local BUILDING_SPOT = BUILDING_FULL + 1 -- + spot (v10)
local LIFT_BASE = 8 -- { id, kind, bx2, bz2, tx2, tz2, level, paid }
local LIFT_FULL = LIFT_BASE + Limits.ColorSlots -- + c1, c2, c3 (v6)
local FOREIGN_MIN_LENGTH = 8 -- = BUILDING_BASE = LIFT_BASE
local FOREIGN_MAX_LENGTH = 32
local FOREIGN_KIND_MAX = 24

local StationCodec = {}

local function isInt(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value >= min and value <= max and math.floor(value) == value
end

local function quantize(v: number): number
	return math.round(v * 2)
end

-- Identifiant d'emplacement bien formé (v10) ; l'existence dans le gabarit est vérifiée par SpotRules.Reconcile.
local function isSpotId(value: unknown): boolean
	return typeof(value) == "string" and #value <= Spots.IdMaxLength and string.match(value, Spots.IdPattern) ~= nil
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

-- Niveau et prix payé (centimes), communs aux bâtiments et téléskis.
local function isLevel(value: unknown): boolean
	return isInt(value, 1, Limits.SchemaMaxLevel)
end

local function isPaid(value: unknown): boolean
	return isInt(value, 0, Limits.MaxCents)
end

-- Couleurs v6 : ColorSlots entiers 0..SchemaMaxColor à partir de l'indice `first`.
local function checkColors(e: { any }, first: number): boolean
	for i = first, first + Limits.ColorSlots - 1 do
		if not isInt(e[i], 0, Limits.SchemaMaxColor) then
			return false
		end
	end
	return true
end

-- Couleurs d'une entrée (zéros pour une entrée v2 sans couleurs).
local function readColors(e: { any }, count: number, base: number): { number }
	local colors = table.create(Limits.ColorSlots, 0)
	if count > base then
		for slot = 1, Limits.ColorSlots do
			colors[slot] = e[base + slot]
		end
	end
	return colors
end

-- Couleurs en mémoire -> 3 entiers (0 si absentes ; une valeur invalide fera écarter l'entrée par check*).
local function writeColors(e: { any }, colors: { number }?)
	for slot = 1, Limits.ColorSlots do
		table.insert(e, if colors then colors[slot] or 0 else 0)
	end
end

-- { id, kind, x2, z2, rot, level, paid, gifted (0 | 1) [, c1, c2, c3, fineRot [, spot]] }
local function checkBuilding(entry: unknown, seen: { [number]: boolean }): boolean
	if typeof(entry) ~= "table" then
		return false
	end
	local e = entry :: { any }
	local count = #e
	if count ~= BUILDING_BASE and count ~= BUILDING_FULL and count ~= BUILDING_SPOT then
		return false
	end
	if count == BUILDING_SPOT and not isSpotId(e[BUILDING_SPOT]) then
		return false
	end
	if count >= BUILDING_FULL then
		if not checkColors(e, BUILDING_BASE + 1) or not isInt(e[BUILDING_FULL], 0, Limits.FineRotationMax) then
			return false
		end
	end
	return typeof(e[2]) == "string"
		and Station.BuildingKinds[e[2]] == true
		and isInt(e[3], -COORD2_LIMIT, COORD2_LIMIT)
		and isInt(e[4], -COORD2_LIMIT, COORD2_LIMIT)
		and isInt(e[5], 0, Limits.RotationSteps - 1)
		and isLevel(e[6])
		and isPaid(e[7])
		and (e[8] == 0 or e[8] == 1)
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
	if not isInt(e[2], WIDTH2_MIN, WIDTH2_MAX) or not isPaid(e[3]) then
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
	local count = #e
	if count ~= LIFT_BASE and count ~= LIFT_FULL then
		return false
	end
	if count == LIFT_FULL and not checkColors(e, LIFT_BASE + 1) then
		return false
	end
	for i = 3, 6 do
		if not isInt(e[i], -COORD2_LIMIT, COORD2_LIMIT) then
			return false
		end
	end
	-- Gares confondues : téléski dégénéré.
	if e[3] == e[5] and e[4] == e[6] then
		return false
	end
	return typeof(e[2]) == "string"
		and Station.LiftKinds[e[2]] == true
		and isLevel(e[7])
		and isPaid(e[8])
		and claimId(e[1], seen)
end

-- Lot 2 : entrée bien formée d'un genre ABSENT de `catalog` (genre ajouté par une version plus récente du jeu).
-- Marque l'identifiant comme vu si elle est acceptée.
local function checkForeign(entry: unknown, catalog: { [string]: boolean }, seen: { [number]: boolean }): boolean
	if typeof(entry) ~= "table" then
		return false
	end
	local e = entry :: { any }
	local count = #e
	if count < FOREIGN_MIN_LENGTH or count > FOREIGN_MAX_LENGTH then
		return false
	end
	local kind = e[2]
	if
		typeof(kind) ~= "string"
		or #kind > FOREIGN_KIND_MAX
		or string.match(kind, "^%a[%w_]*$") == nil
		or catalog[kind] == true
	then
		return false
	end
	for i = 3, count do
		local spotTail = i == count and i > FOREIGN_MIN_LENGTH and isSpotId(e[i])
		if not spotTail and not isInt(e[i], -Limits.MaxCents, Limits.MaxCents) then
			return false
		end
	end
	return claimId(e[1], seen)
end

-- Neige v6 : { slopeId, h1..hn }, piste connue et pas encore pourvue, 1..SchemaMaxSnowSections valeurs 0..200.
local function checkSnow(entry: unknown, slopesById: { [number]: Station.SlopeRecord }): boolean
	if typeof(entry) ~= "table" then
		return false
	end
	local e = entry :: { any }
	local count = #e
	if count < 2 or count - 1 > Limits.SchemaMaxSnowSections then
		return false
	end
	if not isInt(e[1], 1, Limits.MaxId) then
		return false
	end
	local slope = slopesById[e[1]]
	if slope == nil or slope.snow ~= nil then
		return false
	end
	for i = 2, count do
		if not isInt(e[i], 0, 200) then
			return false
		end
	end
	return true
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
	local foreignBuildings: { { any } } = {}
	local foreignLifts: { { any } } = {}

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
		if #station.buildings + #foreignBuildings >= Limits.SchemaMaxBuildings then
			dropped += 1
		elseif checkForeign(entry, Station.BuildingKinds, seen) then
			local e = entry :: { any }
			table.insert(foreignBuildings, table.clone(e))
			maxId = math.max(maxId, e[1])
		elseif checkBuilding(entry, seen) then
			local e = entry :: { any }
			table.insert(station.buildings, {
				id = e[1],
				kind = e[2],
				x = e[3] / 2,
				z = e[4] / 2,
				rot = e[5],
				level = e[6],
				paid = e[7],
				gifted = e[8] == 1,
				colors = readColors(e, #e, BUILDING_BASE),
				fineRot = if #e >= BUILDING_FULL then e[BUILDING_FULL] else 0,
				spot = if #e == BUILDING_SPOT then e[BUILDING_SPOT] else nil,
			})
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
			table.insert(station.slopes, { id = e[1], width = e[2] / 2, paid = e[3], points = points })
			maxId = math.max(maxId, e[1])
		else
			dropped += 1
		end
	end

	for _, entry in ipairs(list(r.l)) do
		if #station.lifts + #foreignLifts >= Limits.SchemaMaxLifts then
			dropped += 1
		elseif checkForeign(entry, Station.LiftKinds, seen) then
			local e = entry :: { any }
			table.insert(foreignLifts, table.clone(e))
			maxId = math.max(maxId, e[1])
		elseif checkLift(entry, seen) then
			local e = entry :: { any }
			table.insert(station.lifts, {
				id = e[1],
				kind = e[2],
				bottom = Vector2.new(e[3] / 2, e[4] / 2),
				top = Vector2.new(e[5] / 2, e[6] / 2),
				level = e[7],
				paid = e[8],
				colors = readColors(e, #e, LIFT_BASE),
			})
			maxId = math.max(maxId, e[1])
		else
			dropped += 1
		end
	end

	-- Neige (v6) : rattachée à une piste décodée, au plus une liste par piste ; liste invalide écartée (la piste
	-- garde alors une neige neuve, recalée par SlopeService.rebuild).
	local slopesById: { [number]: Station.SlopeRecord } = {}
	for _, slope in station.slopes do
		slopesById[slope.id] = slope
	end
	if r.q ~= nil then
		for _, entry in ipairs(list(r.q)) do
			if checkSnow(entry, slopesById) then
				local e = entry :: { number }
				local sections = table.create(#e - 1, 0)
				for i = 2, #e do
					sections[i - 1] = e[i] / 2
				end
				slopesById[e[1]].snow = sections
			else
				dropped += 1
			end
		end
	end

	if #foreignBuildings > 0 or #foreignLifts > 0 then
		station.foreign = { buildings = foreignBuildings, lifts = foreignLifts }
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
	local encoded: EncodedStation = { n = station.nextId, b = {}, s = {}, l = {}, q = {} }
	local snow: { Station.EncodedSnow } = {}

	for _, building in station.buildings do
		local e: Station.EncodedBuilding = {
			building.id,
			building.kind,
			quantize(building.x),
			quantize(building.z),
			building.rot,
			building.level,
			building.paid,
			if building.gifted == true then 1 else 0,
		}
		writeColors(e, building.colors)
		table.insert(e, building.fineRot or 0)
		if building.spot ~= nil then
			table.insert(e, building.spot)
		end
		if #encoded.b < Limits.SchemaMaxBuildings and checkBuilding(e, seen) then
			table.insert(encoded.b, e)
		else
			dropped += 1
		end
	end

	for _, slope in station.slopes do
		local e: { number } = { slope.id, quantize(slope.width), slope.paid }
		for _, point in slope.points do
			table.insert(e, quantize(point.X))
			table.insert(e, quantize(point.Y))
		end
		if #encoded.s < Limits.SchemaMaxSlopes and checkSlope(e, seen) then
			table.insert(encoded.s, e)
			if slope.snow ~= nil and #slope.snow > 0 then
				local q: Station.EncodedSnow = { slope.id }
				for _, quality in slope.snow do
					table.insert(
						q,
						if typeof(quality) == "number" and quality == quality
							then math.clamp(math.round(quality * 2), 0, 200)
							else 0
					)
				end
				if #q - 1 <= Limits.SchemaMaxSnowSections then
					table.insert(snow, q)
				else
					dropped += 1
				end
			end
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
			lift.level,
			lift.paid,
		}
		writeColors(e, lift.colors)
		if #encoded.l < Limits.SchemaMaxLifts and checkLift(e, seen) then
			table.insert(encoded.l, e)
		else
			dropped += 1
		end
	end

	-- Lot 2 : entrées de genre inconnu relues, réécrites à l'identique après les entrées connues (même contrôle qu'à
	-- la lecture : un identifiant repris entre-temps par un objet connu fait écarter l'entrée étrangère).
	local foreign = station.foreign
	if foreign ~= nil then
		for _, entry in foreign.buildings do
			if #encoded.b < Limits.SchemaMaxBuildings and checkForeign(entry, Station.BuildingKinds, seen) then
				table.insert(encoded.b, table.clone(entry))
			else
				dropped += 1
			end
		end
		for _, entry in foreign.lifts do
			if #encoded.l < Limits.SchemaMaxLifts and checkForeign(entry, Station.LiftKinds, seen) then
				table.insert(encoded.l, table.clone(entry))
			else
				dropped += 1
			end
		end
	end

	if not isInt(encoded.n, 1, Limits.MaxId) then
		encoded.n = 1
	end
	encoded.q = snow
	return encoded, dropped
end

-- Arrondit une coordonnée au demi-stud (ce que la sauvegarde conservera). Utile aux services pour
-- stocker en mémoire exactement ce qui sera relu.
function StationCodec.Snap(v: number): number
	return quantize(v) / 2
end

return table.freeze(StationCodec)
