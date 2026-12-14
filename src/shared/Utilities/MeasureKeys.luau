--!strict
-- MeasureKeys : lecture PURE de la liste d'achats de MET_Debug « MeasureBase » (clés de Types/Mult, formes de l'inventaire du simulateur, actions hors échelle, texte CSV collé tel quel). Propriétaire : lead-luau-developer.
--
-- Aucun service ni Instance : testé par tests/unit/MeasureKeys.spec. Utilisé par Services/MeasureDebug (Studio seulement).
--
-- Clés reconnues (NormalizeKey) :
-- - clés de l'échelle (Types/Mult) : "CARNET", "UP:…", "LVL:…", "CREW:…", "BUILD:…", "V1:…", "GC:…", "AC:…", "VIL:…",
--   "VLV:…", "LOT:…" (préfixe en MAJUSCULES, reste tel quel) ;
-- - formes de l'inventaire du simulateur (tools/validation/economy_multiplicative_sim.py, mult_key) : "Lift/ChairPose",
--   "Counter/Level<n>", "TBar/Level<n>", "Staff/…", "Build/…", "V1/…", "GC/…", "AC/<chalet>/piece<n>", "Village/Lot<n>",
--   "Village/…", "VillageLevel/…", "<Genre>/<Ligne>#<n>" : converties comme mult_key ;
-- - actions hors échelle (préfixe sans casse) : "PADS:<bouton|n|Notebook>", "SLOPE:x1,z1,x2,z2,…" (points locaux, du
--   haut vers le bas), "OBJ:<objectif>", "STEP:<n>" (mesure seule, n pas de chauffe) ; "Slope2", "Build/Slope2" et
--   "BUILD:Slope2" deviennent "SLOPE2" (2e piste : tracé libre, voir MeasureDebug).
-- Tout le reste : nil (refusé, jamais deviné).
--
-- ParseList(input) : texte CSV (séparateur « , » ou « ; », guillemets, en-tête facultatif, lignes « # » ignorées), une
-- seule clé, ou table (chaînes, ou tables { key = …, planned = … } / { clé, base }). Colonne de la clé : en-tête "key",
-- "mult_key", "cle", "clé", "achat", "item" ; sinon le PREMIER champ reconnu de la ligne. Base prévue (facultative) :
-- colonne "base_prevue", "base_apres", "base_after", "base", sinon la première dont le nom contient "base" (nombre,
-- virgule décimale acceptée avec le séparateur « ; »).
--
-- API (pure) :
--   MeasureKeys.NormalizeKey(raw): string?
--   MeasureKeys.ParseList(input): ({ Entry }, { string })   -- entrées dans l'ordre, erreurs lisibles (lignes ignorées)
--   MeasureKeys.SplitCsv(line, sep): { string }

export type Entry = {
	key: string, -- clé normalisée
	raw: string, -- texte d'origine
	planned: number?, -- base prévue lue dans la liste (unité de la liste, €/s pour le simulateur)
	line: number, -- ligne (texte) ou rang (table) d'origine
}

local MeasureKeys = {}

local LADDER_PREFIXES: { [string]: boolean } = {
	UP = true,
	LVL = true,
	CREW = true,
	BUILD = true,
	V1 = true,
	GC = true,
	AC = true,
	VIL = true,
	VLV = true,
	LOT = true,
}

local ACTION_PREFIXES: { [string]: boolean } = { PADS = true, SLOPE = true, OBJ = true, STEP = true }

local KEY_COLUMNS: { [string]: boolean } = {
	key = true,
	mult_key = true,
	multkey = true,
	cle = true,
	["clé"] = true,
	achat = true,
	item = true,
}

local BASE_COLUMNS = { "base_prevue", "base_prévue", "base_apres", "base_après", "base_after", "base" }

local MAX_ENTRIES = 2000

local function trim(text: string): string
	return (string.gsub(text, "^%s*(.-)%s*$", "%1"))
end

local function unquote(text: string): string
	local value = trim(text)
	if #value >= 2 and string.sub(value, 1, 1) == '"' and string.sub(value, -1) == '"' then
		value = (string.gsub(string.sub(value, 2, -2), '""', '"'))
	end
	return trim(value)
end

-- Champs d'une ligne CSV ; un champ entre guillemets peut contenir le séparateur (« "" » = guillemet).
function MeasureKeys.SplitCsv(line: string, sep: string): { string }
	local fields: { string } = {}
	local current: { string } = {}
	local quoted = false
	local index = 1
	local length = #line
	while index <= length do
		local char = string.sub(line, index, index)
		if quoted then
			if char == '"' then
				if string.sub(line, index + 1, index + 1) == '"' then
					table.insert(current, '"')
					index += 1
				else
					quoted = false
				end
			else
				table.insert(current, char)
			end
		elseif char == '"' then
			quoted = true
		elseif char == sep then
			table.insert(fields, trim(table.concat(current)))
			current = {}
		else
			table.insert(current, char)
		end
		index += 1
	end
	table.insert(fields, trim(table.concat(current)))
	return fields
end

-- Forme de l'inventaire du simulateur -> clé de Types/Mult (même conversion que mult_key), nil sinon.
local function fromInventory(text: string): string?
	if text == "Lift/ChairPose" then
		return "LVL:Chair#1"
	end
	local counter = string.match(text, "^Counter/Level(%d+)$")
	if counter then
		return `UP:Counter/Level#{(tonumber(counter) :: number) - 1}`
	end
	local tbar = string.match(text, "^TBar/Level(%d+)$")
	if tbar then
		return `LVL:TBar#{tbar}`
	end
	local staff = string.match(text, "^Staff/(.+)$")
	if staff then
		return "CREW:" .. staff
	end
	local build = string.match(text, "^Build/(.+)$")
	if build then
		return "BUILD:" .. build
	end
	local v1 = string.match(text, "^V1/(.+)$")
	if v1 then
		return "V1:" .. v1
	end
	local gc = string.match(text, "^GC/(.+)$")
	if gc then
		return "GC:" .. gc
	end
	local chalet, piece = string.match(text, "^AC/(%a+)/piece(%d+)$")
	if chalet and piece then
		return `AC:{chalet}#{piece}`
	end
	local lot = string.match(text, "^Village/Lot(%d+)$")
	if lot then
		return "LOT:" .. lot
	end
	local level = string.match(text, "^VillageLevel/(.+)$")
	if level then
		return "VLV:" .. level
	end
	local village = string.match(text, "^Village/(.+)$")
	if village then
		return "VIL:" .. village
	end
	if string.match(text, "^%a%w*/%a%w*#%d+$") then
		return "UP:" .. text
	end
	return nil
end

-- Clé normalisée, nil si le texte n'est pas une clé reconnue.
function MeasureKeys.NormalizeKey(raw: unknown): string?
	if typeof(raw) ~= "string" then
		return nil
	end
	local text = unquote(raw)
	if text == "" or #text > 400 then
		return nil
	end
	local upper = string.upper(text)
	if upper == "CARNET" then
		return "CARNET"
	end
	if upper == "SLOPE2" or upper == "BUILD/SLOPE2" or upper == "BUILD:SLOPE2" then
		return "SLOPE2"
	end
	local prefix, rest = string.match(text, "^(%a+%d?):(.*)$")
	if prefix and rest then
		local upperPrefix = string.upper(prefix)
		if LADDER_PREFIXES[prefix] and trim(rest) ~= "" then
			return prefix .. ":" .. trim(rest)
		end
		if ACTION_PREFIXES[upperPrefix] then
			local body = trim(rest)
			if upperPrefix == "PADS" and body == "" then
				body = "Notebook"
			end
			if body == "" then
				return nil
			end
			return upperPrefix .. ":" .. body
		end
		return nil
	end
	return fromInventory(text)
end

local function toNumber(text: string?, decimalComma: boolean): number?
	if text == nil then
		return nil
	end
	local value = unquote(text)
	if decimalComma then
		value = (string.gsub(value, ",", "."))
	end
	value = (string.gsub(value, "[%s_]", ""))
	local number = tonumber(value)
	if number == nil or number ~= number or number == math.huge or number == -math.huge then
		return nil
	end
	return number
end

local function baseColumn(header: { string }): number?
	local lowered: { string } = {}
	for index, name in header do
		lowered[index] = string.lower(unquote(name))
	end
	for _, wanted in BASE_COLUMNS do
		for index, name in lowered do
			if name == wanted then
				return index
			end
		end
	end
	for index, name in lowered do
		if string.find(name, "base", 1, true) then
			return index
		end
	end
	return nil
end

local function parseText(text: string): ({ Entry }, { string })
	local entries: { Entry } = {}
	local errors: { string } = {}
	local lines: { string } = {}
	for line in string.gmatch(text .. "\n", "(.-)\r?\n") do
		table.insert(lines, line)
	end
	local sep: string? = nil
	local keyCol: number? = nil
	local planCol: number? = nil
	local headerSeen = false
	for number, rawLine in lines do
		local line = trim(rawLine)
		if line == "" or string.sub(line, 1, 1) == "#" then
			continue
		end
		if sep == nil then
			local _, commas = string.gsub(line, ",", "")
			local _, semis = string.gsub(line, ";", "")
			sep = if semis > commas then ";" else ","
		end
		local separator = sep :: string
		-- Une ligne sans séparateur est une clé seule (une clé SLOPE:x,z,… doit alors être entre guillemets).
		local fields = MeasureKeys.SplitCsv(line, separator)
		if not headerSeen then
			headerSeen = true
			local anyKey = false
			for _, field in fields do
				if MeasureKeys.NormalizeKey(field) ~= nil then
					anyKey = true
					break
				end
			end
			if not anyKey then
				for index, name in fields do
					if KEY_COLUMNS[string.lower(unquote(name))] then
						keyCol = index
						break
					end
				end
				planCol = baseColumn(fields)
				continue
			end
		end
		local key: string? = nil
		local raw = ""
		if keyCol ~= nil then
			raw = fields[keyCol] or ""
			key = MeasureKeys.NormalizeKey(raw)
		else
			for _, field in fields do
				local candidate = MeasureKeys.NormalizeKey(field)
				if candidate ~= nil then
					key, raw = candidate, field
					break
				end
			end
		end
		if key == nil then
			table.insert(errors, `ligne {number} : aucune clé reconnue (« {string.sub(line, 1, 80)} »)`)
			continue
		end
		if #entries >= MAX_ENTRIES then
			table.insert(errors, `plus de {MAX_ENTRIES} achats : la suite est ignorée`)
			break
		end
		table.insert(entries, {
			key = key,
			raw = unquote(raw),
			planned = if planCol then toNumber(fields[planCol], separator == ";") else nil,
			line = number,
		})
	end
	return entries, errors
end

-- Liste d'achats : texte (CSV ou une clé) ou table. Renvoie (entrées dans l'ordre, erreurs).
function MeasureKeys.ParseList(input: unknown): ({ Entry }, { string })
	if typeof(input) == "string" then
		return parseText(input)
	end
	local entries: { Entry } = {}
	local errors: { string } = {}
	if typeof(input) ~= "table" then
		table.insert(errors, "liste attendue : table de clés ou texte CSV")
		return entries, errors
	end
	for index, item in input :: { unknown } do
		if #entries >= MAX_ENTRIES then
			table.insert(errors, `plus de {MAX_ENTRIES} achats : la suite est ignorée`)
			break
		end
		local raw: unknown = item
		local planned: unknown = nil
		if typeof(item) == "table" then
			local row = item :: { [any]: unknown }
			raw = if row.key ~= nil then row.key else row[1]
			planned = if row.planned ~= nil then row.planned elseif row.base ~= nil then row.base else row[2]
		end
		local key = MeasureKeys.NormalizeKey(raw)
		if key == nil then
			table.insert(errors, `rang {index} : clé inconnue « {tostring(raw)} »`)
			continue
		end
		local plan: number? = nil
		if typeof(planned) == "number" and planned == planned and planned < math.huge and planned > -math.huge then
			plan = planned
		elseif typeof(planned) == "string" then
			plan = toNumber(planned, true)
		end
		table.insert(entries, { key = key, raw = unquote(raw :: string), planned = plan, line = index })
	end
	return entries, errors
end

return table.freeze(MeasureKeys)
