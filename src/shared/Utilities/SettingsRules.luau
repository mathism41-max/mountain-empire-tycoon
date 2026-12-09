--!strict
-- SettingsRules : règles PURES des réglages du joueur (défauts, validation stricte, fusion, codage compact). Propriétaire : lead-luau-developer.
-- Contrat : Types/Settings.luau. Spécification : docs/ui/SETTINGS_SPEC.md §6. docs/TechnicalArchitecture.md §8 septies.
-- Aucun service ni Instance : utilisable par le serveur (SettingsService, PlayerData), le client
-- (SettingsController) et les tests unitaires.
--
-- Deux formes :
-- - LISIBLE (Types/Settings.Settings) : mémoire, charge de la Remote SettingsSave, API du client.
-- - COMPACTE (tableau d'entiers) : disque (profile.data.settings) et attribut Player "Settings" (entiers séparés
--   par des virgules). Ordre : FORMAT_VERSION, puis les champs de SCHEMA dans l'ordre ; booléen = 0 | 1 ;
--   DeviceValues = 3 entiers (Gamepad, KeyboardMouse, Touch). 41 entiers au format 4 (37, 38, 39 aux formats 1 à 3),
--   environ 100 octets en JSON.
-- Format 2 (2026-12-09, liste v5, DEC-097 point 10) : section `social` (snowballHits) ajoutée À LA FIN. Decode lit
-- toujours le format 1 (37 entiers) : les sections plus récentes prennent leurs défauts SANS correction (conversion,
-- pas une anomalie) ; l'écriture suivante enregistre le format 2. Validate (charge du client) n'accepte que le format
-- courant. Format 3 : section `chests` ; format 4 : section `assist` (screenHints, simplePress), même conversion.
-- Règle : ajouter un champ = l'ajouter À LA FIN (section avec `since` = nouvelle FORMAT_VERSION).
--
-- API :
--   SettingsRules.Defaults(): Settings
--   SettingsRules.Validate(raw: unknown): (boolean, Settings | string)
--       STRICT (charge venant du client) : table complète, aucun champ inconnu, types, bornes, énumérations ;
--       renvoie une copie neuve (aucune référence à `raw`) ou une raison courte ("NotTable", "Version",
--       "Unknown:<section>", "Missing:<champ>", "Invalid:<champ>", "TooLarge").
--   SettingsRules.Merge(current, patch): (boolean, Settings | string)  -- fusion profonde puis Validate
--   SettingsRules.Encode(settings): { number }                         -- forme compacte (disque, attribut)
--   SettingsRules.Decode(raw: unknown): (Settings, number)             -- TOLÉRANT (disque) : chaque valeur
--       invalide est remplacée (entier fini hors bornes : borné ; sinon défaut) ; 2e valeur = nombre de
--       corrections (0 si raw == nil : champ absent = défauts, pas une anomalie).
--   SettingsRules.ToAttribute(settings): string / SettingsRules.FromAttribute(text: unknown): (Settings, number)
--   SettingsRules.EncodedSize(encoded): number                         -- octets en JSON (tableau d'entiers)
--   SettingsRules.Equal(a, b): boolean
--   SettingsRules.PresetGraphics(preset, base): Graphics?              -- table du préréglage (SETTINGS_SPEC §2)

local SettingsTypes = require(script.Parent.Parent.Types.Settings)

export type Settings = SettingsTypes.Settings
export type Graphics = SettingsTypes.Graphics

type FieldKind = "int" | "bool" | "device"
type Field = {
	key: string,
	kind: FieldKind,
	min: number,
	max: number,
	allowed: { [number]: boolean }?, -- ensemble fermé (ex. intensité 25/50/75/100), en plus des bornes
	default: number | boolean,
}
-- since : FORMAT_VERSION où la section est apparue (nil = 1). Les sections sont rangées par `since` croissant.
type Section = { name: string, fields: { Field }, since: number? }

local Enums = SettingsTypes.Enums
local FAMILIES = SettingsTypes.DeviceFamilies
local FORMAT_VERSION = SettingsTypes.FORMAT_VERSION

-- Taille maximale de la forme compacte en JSON (SETTINGS_SPEC §6 : moins de 300 octets).
local MAX_ENCODED_BYTES = 300
-- Longueur maximale acceptée pour l'attribut "Settings" lu par le client (forme compacte + marge).
local MAX_ATTRIBUTE_LENGTH = 400

local function int(key: string, min: number, max: number, default: number): Field
	return { key = key, kind = "int", min = min, max = max, default = default }
end

local function bool(key: string, default: boolean): Field
	return { key = key, kind = "bool", min = 0, max = 1, default = default }
end

local function device(key: string, min: number, max: number, default: number): Field
	return { key = key, kind = "device", min = min, max = max, default = default }
end

-- Plus grande valeur d'une énumération (bornes = 0..max).
local function enumMax(enum: { [string]: number }): number
	local maxValue = 0
	for _, value in enum do
		maxValue = math.max(maxValue, value)
	end
	return maxValue
end

local function enumField(key: string, enum: { [string]: number }, default: number): Field
	return int(key, 0, enumMax(enum), default)
end

local intensities: { [number]: boolean } = {}
for _, value in SettingsTypes.VibrationIntensities do
	intensities[value] = true
end

-- Section "" = champs scalaires du premier niveau. ORDRE = ordre du codage compact : ne jamais réordonner ;
-- ajouter un champ = nouvelle FORMAT_VERSION + conversion dans Decode.
local SCHEMA: { Section } = {
	{
		name = "",
		fields = {
			enumField("preset", Enums.Preset, Enums.Preset.Proposed),
			bool("perf", false),
			enumField("cinematics", Enums.Cinematics, Enums.Cinematics.Full),
			enumField("geek", Enums.Geek, Enums.Geek.Off),
			int("perfDeclines", 0, 2, 0),
		},
	},
	{
		-- Défauts = préréglage Moyen (SETTINGS_SPEC §2), le préréglage proposé quand le niveau Roblox est « auto ».
		name = "graphics",
		fields = {
			enumField("shadows", Enums.Shadows, Enums.Shadows.Simple),
			enumField("post", Enums.Post, Enums.Post.Glow),
			int("snow", 0, 100, 50),
			enumField("distance", Enums.Distance, Enums.Distance.Medium),
			enumField("tracks", Enums.Tracks, Enums.Tracks.Short),
			int("visitors", 0, 15, 15),
			enumField("aurora", Enums.Detail, Enums.Detail.Simplified),
			enumField("materials", Enums.Detail, Enums.Detail.Simplified),
			int("fov", 60, 90, 70),
			int("brightness", -20, 20, 0),
		},
	},
	{
		name = "ui",
		fields = {
			device("scale", 0, enumMax(Enums.UiScale), Enums.UiScale.Auto),
			enumField("keyHints", Enums.KeyHints, Enums.KeyHints.Start),
			enumField("notifications", Enums.Notifications, Enums.Notifications.Top),
			enumField("colorblind", Enums.Colorblind, Enums.Colorblind.None),
		},
	},
	{
		name = "controls",
		fields = {
			bool("vibration", true),
			{ key = "vibrationIntensity", kind = "int", min = 25, max = 100, allowed = intensities, default = 100 },
			device("buildSensitivity", 1, 10, 5),
			bool("invertY", false),
		},
	},
	{
		name = "audio",
		fields = {
			int("music", 0, 100, 80),
			int("ambience", 0, 100, 80),
			int("effects", 0, 100, 100),
			int("interface", 0, 100, 100),
			bool("actionSounds", true),
			bool("visualAlerts", true),
		},
	},
	{
		name = "comfort",
		fields = {
			enumField("visualEffects", Enums.VisualEffects, Enums.VisualEffects.Full),
			bool("reduceShake", false),
			bool("reduceFlashes", false),
		},
	},
	{
		-- Format 2 (DEC-097 point 10, ECONOMIE_BOUTIQUE_V2 §16.5.6) : défaut « Amis seulement ».
		name = "social",
		since = 2,
		fields = {
			enumField("snowballHits", Enums.SnowballHits, Enums.SnowballHits.Friends),
		},
	},
	{
		-- Format 3 (collection v6, docs/ui/OUVERTURE_COFFRE.md §8) : « Ouverture rapide » des coffres, défaut Non.
		name = "chests",
		since = 3,
		fields = {
			bool("fastOpen", false),
		},
	},
	{
		-- Format 4 (nouveau début, DEC-108) : Paramètres > Aides. Lu par le client seulement.
		name = "assist",
		since = 4,
		fields = {
			bool("screenHints", true),
			bool("simplePress", false),
		},
	},
}

-- Clés connues du premier niveau : "v", champs scalaires, sections.
local TOP_KEYS: { [string]: boolean } = { v = true }
for _, section in SCHEMA do
	if section.name == "" then
		for _, field in section.fields do
			TOP_KEYS[field.key] = true
		end
	else
		TOP_KEYS[section.name] = true
	end
end

local FAMILY_KEYS: { [string]: boolean } = {}
for _, family in FAMILIES do
	FAMILY_KEYS[family] = true
end

local function sectionSince(section: Section): number
	return section.since or 1
end

-- Nombre d'entiers de la forme compacte (version comprise) d'un format donné : sections apparues jusqu'à ce format.
local LENGTH_BY_VERSION: { number } = {}
for version = 1, FORMAT_VERSION do
	local length = 1
	for _, section in SCHEMA do
		if sectionSince(section) <= version then
			for _, field in section.fields do
				length += if field.kind == "device" then #FAMILIES else 1
			end
		end
	end
	LENGTH_BY_VERSION[version] = length
end
local lastSince = 1
for _, section in SCHEMA do
	assert(sectionSince(section) >= lastSince, "[SettingsRules] sections non rangées par format")
	lastSince = sectionSince(section)
end
local ENCODED_LENGTH = LENGTH_BY_VERSION[FORMAT_VERSION]

-- QA m7 : formats plus récents acceptés par Decode (serveurs pas encore à jour) et longueur maximale lue.
local MAX_FUTURE_FORMATS = 8
local MAX_FUTURE_LENGTH = ENCODED_LENGTH + 40
-- Queue d'un format plus récent, par table de réglages issue de Decode (clés faibles : rien ne fuit). Une table neuve
-- (Validate, Merge, Defaults : réglages modifiés) n'en a pas et s'écrit au format courant.
local futureTails: { [any]: { version: number, tail: { number } } } = setmetatable({}, { __mode = "k" }) :: any

local function isInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and math.floor(value) == value
end

-- Valeur scalaire (non device) valide pour le champ.
local function scalarValid(field: Field, value: unknown): boolean
	if field.kind == "bool" then
		return typeof(value) == "boolean"
	end
	if not isInteger(value) then
		return false
	end
	local n = value :: number
	if n < field.min or n > field.max then
		return false
	end
	local allowed = field.allowed
	return allowed == nil or allowed[n] == true
end

-- Toutes les clés de `t` appartiennent à `known` (arrêt au premier intrus : une table énorme n'est pas parcourue).
local function onlyKnownKeys(t: { [any]: any }, known: { [string]: boolean }): boolean
	for key in t do
		if typeof(key) ~= "string" or known[key] ~= true then
			return false
		end
	end
	return true
end

local function sectionKeys(section: Section): { [string]: boolean }
	local keys: { [string]: boolean } = {}
	for _, field in section.fields do
		keys[field.key] = true
	end
	return keys
end

local SECTION_KEYS: { [string]: { [string]: boolean } } = {}
for _, section in SCHEMA do
	SECTION_KEYS[section.name] = sectionKeys(section)
end

local function defaultDevice(field: Field): { [string]: number }
	local values: { [string]: number } = {}
	for _, family in FAMILIES do
		values[family] = field.default :: number
	end
	return values
end

-- Table du niveau qui porte la section ("" = premier niveau).
local function sectionTable(settings: { [string]: any }, section: Section): { [string]: any }
	return if section.name == "" then settings else settings[section.name]
end

local SettingsRules = {}

SettingsRules.FORMAT_VERSION = FORMAT_VERSION
SettingsRules.MAX_ENCODED_BYTES = MAX_ENCODED_BYTES
SettingsRules.ENCODED_LENGTH = ENCODED_LENGTH
SettingsRules.LENGTH_BY_VERSION = table.freeze(LENGTH_BY_VERSION) -- 37 au format 1, 38 au format 2, 39 au format 3, 41 au format 4
SettingsRules.Enums = Enums

function SettingsRules.Defaults(): Settings
	local out: { [string]: any } = { v = FORMAT_VERSION }
	for _, section in SCHEMA do
		local target = out
		if section.name ~= "" then
			target = {}
			out[section.name] = target
		end
		for _, field in section.fields do
			target[field.key] = if field.kind == "device" then defaultDevice(field) else field.default
		end
	end
	return out :: any
end

function SettingsRules.Encode(settings: Settings): { number }
	local future = futureTails[settings :: any]
	local encoded: { number } = table.create(ENCODED_LENGTH)
	table.insert(encoded, if future then future.version else FORMAT_VERSION)
	for _, section in SCHEMA do
		local source = sectionTable(settings :: any, section)
		for _, field in section.fields do
			local value = source[field.key]
			if field.kind == "device" then
				for _, family in FAMILIES do
					table.insert(encoded, value[family])
				end
			elseif field.kind == "bool" then
				table.insert(encoded, if value then 1 else 0)
			else
				table.insert(encoded, value)
			end
		end
	end
	if future then
		-- QA m7 : queue d'un format plus récent relue telle quelle (réglages pas modifiés dans cette session).
		for _, value in future.tail do
			table.insert(encoded, value)
		end
	end
	return encoded
end

-- Taille JSON d'un tableau d'entiers : crochets + entiers séparés par des virgules.
function SettingsRules.EncodedSize(encoded: { number }): number
	local parts = table.create(#encoded)
	for index, value in encoded do
		parts[index] = string.format("%d", value)
	end
	return 2 + #table.concat(parts, ",")
end

function SettingsRules.Validate(raw: unknown): (boolean, Settings | string)
	if typeof(raw) ~= "table" then
		return false, "NotTable"
	end
	local root = raw :: { [any]: any }
	if not onlyKnownKeys(root, TOP_KEYS) then
		return false, "Unknown:root"
	end
	if root.v ~= FORMAT_VERSION then
		return false, "Version"
	end
	local out: { [string]: any } = { v = FORMAT_VERSION }
	for _, section in SCHEMA do
		local source: { [any]: any }
		local target: { [string]: any }
		if section.name == "" then
			source, target = root, out
		else
			local value = root[section.name]
			if value == nil then
				return false, `Missing:{section.name}`
			end
			if typeof(value) ~= "table" then
				return false, `Invalid:{section.name}`
			end
			source = value :: { [any]: any }
			if not onlyKnownKeys(source, SECTION_KEYS[section.name]) then
				return false, `Unknown:{section.name}`
			end
			target = {}
			out[section.name] = target
		end
		for _, field in section.fields do
			local path = if section.name == "" then field.key else `{section.name}.{field.key}`
			local value = source[field.key]
			if value == nil then
				return false, `Missing:{path}`
			end
			if field.kind == "device" then
				if typeof(value) ~= "table" or not onlyKnownKeys(value :: any, FAMILY_KEYS) then
					return false, `Invalid:{path}`
				end
				local copy: { [string]: number } = {}
				for _, family in FAMILIES do
					local item = (value :: any)[family]
					if not isInteger(item) or item < field.min or item > field.max then
						return false, `Invalid:{path}.{family}`
					end
					copy[family] = item
				end
				target[field.key] = copy
			elseif scalarValid(field, value) then
				target[field.key] = value
			else
				return false, `Invalid:{path}`
			end
		end
	end
	if SettingsRules.EncodedSize(SettingsRules.Encode(out :: any)) > MAX_ENCODED_BYTES then
		return false, "TooLarge"
	end
	return true, out :: any
end

-- Fusion profonde d'un patch partiel (ex. { controls = { vibration = false } }) dans une copie de `current`,
-- puis validation stricte du résultat (un champ inconnu du patch fait échouer la fusion).
function SettingsRules.Merge(current: Settings, patch: unknown): (boolean, Settings | string)
	if typeof(patch) ~= "table" then
		return false, "NotTable"
	end
	local merged: { [any]: any } = {}
	for key, value in current :: any do
		merged[key] = if typeof(value) == "table" then table.clone(value) else value
	end
	for _, section in SCHEMA do
		if section.name ~= "" then
			for key, value in merged[section.name] do
				if typeof(value) == "table" then
					merged[section.name][key] = table.clone(value)
				end
			end
		end
	end
	for key, value in patch :: { [any]: any } do
		local existing = merged[key]
		if typeof(value) == "table" and typeof(existing) == "table" then
			for subKey, subValue in value do
				local subExisting = existing[subKey]
				if typeof(subValue) == "table" and typeof(subExisting) == "table" then
					for leafKey, leafValue in subValue do
						subExisting[leafKey] = leafValue
					end
				else
					existing[subKey] = subValue
				end
			end
		else
			merged[key] = value
		end
	end
	return SettingsRules.Validate(merged)
end

-- Lecture tolérante d'un entier de la forme compacte : entier valide gardé ; nombre fini hors bornes ou non
-- entier borné (puis défaut s'il n'est pas dans l'ensemble fermé) ; sinon défaut.
local function decodeInt(field: Field, value: unknown, default: number): (number, boolean)
	if isInteger(value) and scalarValid(field, value) then
		return value :: number, false
	end
	if typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
		local clamped = math.clamp(math.floor(value), field.min, field.max)
		local allowed = field.allowed
		if allowed == nil or allowed[clamped] == true then
			return clamped, true
		end
	end
	return default, true
end

function SettingsRules.Decode(raw: unknown): (Settings, number)
	local settings = SettingsRules.Defaults()
	if raw == nil then
		return settings, 0
	end
	if typeof(raw) ~= "table" then
		return settings, 1
	end
	local list = raw :: { [any]: any }
	-- Format lu : 1..FORMAT_VERSION (un format plus ancien est converti : sections plus récentes = défauts).
	-- QA m7 : un format PLUS RÉCENT (FORMAT_VERSION + 1 .. + MAX_FUTURE_FORMATS, serveur pas encore à jour pendant une
	-- mise à jour Roblox) : ses ENCODED_LENGTH premiers entiers sont nos sections (toujours ajoutées à la fin) ; elles
	-- sont lues sans correction et la queue inconnue est GARDÉE pour la réécriture (Encode), tant que les réglages ne
	-- sont pas modifiés pendant la session.
	local version = list[1]
	local future = isInteger(version) and version > FORMAT_VERSION and version <= FORMAT_VERSION + MAX_FUTURE_FORMATS
	if typeof(version) ~= "number" or (LENGTH_BY_VERSION[version] == nil and not future) then
		return settings, 1
	end
	local expectedLength = if future then ENCODED_LENGTH else LENGTH_BY_VERSION[version]
	local maxLength = if future then MAX_FUTURE_LENGTH else expectedLength
	local corrections = 0
	local count = 0
	for _ in list do
		count += 1
		if count > maxLength then
			break
		end
	end
	local tail: { number }? = nil
	if future then
		if count < expectedLength or count > maxLength or #list ~= count then
			corrections += 1 -- format futur illisible : nos sections lues au mieux, queue abandonnée
		else
			local kept: { number } = {}
			for position = expectedLength + 1, count do
				local value = list[position]
				if not isInteger(value) then
					kept = nil :: any
					corrections += 1
					break
				end
				table.insert(kept, value)
			end
			tail = kept
		end
	elseif count ~= expectedLength or #list ~= expectedLength then
		corrections += 1 -- entrées en trop ou manquantes (les manquantes prennent leur défaut ci-dessous)
	end
	local index = 1
	for _, section in SCHEMA do
		if sectionSince(section) > version then
			break -- section absente de ce format (rangées par `since`) : défauts déjà posés, aucune correction
		end
		local target = sectionTable(settings :: any, section)
		for _, field in section.fields do
			if field.kind == "device" then
				for _, family in FAMILIES do
					index += 1
					local value, corrected = decodeInt(field, list[index], field.default :: number)
					target[field.key][family] = value
					if corrected then
						corrections += 1
					end
				end
			elseif field.kind == "bool" then
				index += 1
				local value = list[index]
				if value == 0 or value == 1 then
					target[field.key] = value == 1
				else
					target[field.key] = field.default
					corrections += 1
				end
			else
				index += 1
				local value, corrected = decodeInt(field, list[index], field.default :: number)
				target[field.key] = value
				if corrected then
					corrections += 1
				end
			end
		end
	end
	if future and tail ~= nil then
		futureTails[settings :: any] = { version = version :: number, tail = tail }
	end
	return settings, corrections
end

function SettingsRules.ToAttribute(settings: Settings): string
	local encoded = SettingsRules.Encode(settings)
	local parts = table.create(#encoded)
	for index, value in encoded do
		parts[index] = string.format("%d", value)
	end
	return table.concat(parts, ",")
end

function SettingsRules.FromAttribute(text: unknown): (Settings, number)
	if typeof(text) ~= "string" or #text > MAX_ATTRIBUTE_LENGTH then
		return SettingsRules.Decode(false)
	end
	local list: { number } = {}
	for _, part in string.split(text, ",") do
		local value = tonumber(part)
		if value == nil then
			return SettingsRules.Decode(false)
		end
		table.insert(list, value)
	end
	return SettingsRules.Decode(list)
end

function SettingsRules.Equal(a: Settings, b: Settings): boolean
	local left, right = SettingsRules.Encode(a), SettingsRules.Encode(b)
	if #left ~= #right then
		return false
	end
	for index, value in left do
		if right[index] ~= value then
			return false
		end
	end
	return true
end

-- Valeurs graphiques d'un préréglage (SETTINGS_SPEC §2) ; fov et luminosité repris de `base` (hors préréglages).
-- nil pour Proposed et Custom (rien à imposer).
local PRESET_GRAPHICS: { [number]: { number } } = {
	-- shadows, post, snow, distance, tracks, visitors, aurora, materials
	[Enums.Preset.Low] = { 0, 0, 25, 0, 0, 10, 0, 0 },
	[Enums.Preset.Medium] = { 1, 1, 50, 1, 1, 15, 0, 0 },
	[Enums.Preset.High] = { 2, 2, 100, 2, 2, 15, 1, 1 },
	[Enums.Preset.Ultra] = { 2, 3, 100, 3, 3, 15, 1, 1 },
}

function SettingsRules.PresetGraphics(preset: number, base: Graphics): Graphics?
	local values = PRESET_GRAPHICS[preset]
	if values == nil then
		return nil
	end
	return {
		shadows = values[1],
		post = values[2],
		snow = values[3],
		distance = values[4],
		tracks = values[5],
		visitors = values[6],
		aurora = values[7],
		materials = values[8],
		fov = base.fov,
		brightness = base.brightness,
	}
end

return table.freeze(SettingsRules)
