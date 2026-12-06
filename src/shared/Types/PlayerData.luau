--!strict
-- PlayerData : schéma v1 des données joueur (prototype D3), valeurs par défaut, codage et migrations. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Vector2 seulement via StationCodec). Aucune valeur économique :
-- le solde de départ est 0 ici, le montant de départ sera versé par EconomyService (valeur Game & Economy).
-- Référence : docs/TechnicalArchitecture.md §5. Stockage : PlayerDataService (enveloppe StoredRecord).

local Limits = require(script.Parent.Parent.Config.Limits)
local Station = require(script.Parent.Station)
local StationCodec = require(script.Parent.Parent.Utilities.StationCodec)

-- Version courante du schéma. Toute modification de forme => +1 et une entrée dans MIGRATIONS (testée).
local CURRENT_SCHEMA_VERSION = 1

export type Stats = {
	totalEarned: number, -- euros gagnés, entier
	totalSpent: number, -- euros dépensés, entier
	playTimeSeconds: number, -- temps de jeu cumulé, entier
	sessionCount: number,
	visitorsServed: number,
}

-- Forme en mémoire (serveur).
export type PlayerData = {
	schemaVersion: number, -- CURRENT_SCHEMA_VERSION
	euros: number, -- entier, 0..Limits.MaxEuros
	station: Station.StationData,
	stats: Stats,
	-- 0 = tutoriel non commencé ; 1..Limits.MaxTutorialStep ; au-delà (jusqu'à SchemaMaxTutorialStep, après une
	-- baisse du nombre d'étapes) = tutoriel terminé.
	tutorial: { step: number },
	createdAt: number, -- os.time() serveur
	lastSavedAt: number, -- os.time() de la dernière sauvegarde réussie
	lastLogoutAt: number, -- os.time() de la dernière déconnexion propre, 0 si jamais
	processedPurchases: { [string]: number }, -- réservé à la boutique (hors prototype), vide
}

-- Forme sur disque : identique sauf la station, codée par StationCodec.
export type EncodedPlayerData = {
	schemaVersion: number,
	euros: number,
	station: Station.EncodedStation,
	stats: Stats,
	tutorial: { step: number },
	createdAt: number,
	lastSavedAt: number,
	lastLogoutAt: number,
	processedPurchases: { [string]: number },
}

-- Verrou de session posé par le serveur qui détient le profil.
export type SessionLock = {
	jobId: string,
	sessionId: string, -- GUID propre à un chargement (distingue deux sessions sur le même serveur)
	lockedAt: number, -- os.time() de pose ou de dernier rafraîchissement
}

-- Enveloppe réellement écrite dans le DataStore (clé "player_<UserId>").
export type StoredRecord = {
	data: EncodedPlayerData,
	session: SessionLock?,
}

-- Raison d'un mouvement de solde (PlayerDataService.AdjustEuros, appelé uniquement par EconomyService).
export type EurosReason = "Starting" | "Income" | "Offline" | "Spend" | "Refund"

export type MigrationError = "InvalidRecord" | "UnknownVersion" | "NewerVersion" | "MigrationFailed"

-- Champ corrigé à l'assainissement du chargement (J1-01) : l'appelant le journalise comme anomalie "sanitized".
-- `original` : valeur lue (quelconque) ; `corrected` : valeur retenue. Un champ ABSENT complété par sa valeur
-- par défaut n'est pas une correction (cas normal après une migration qui ajoute un champ).
export type Correction = { field: string, original: unknown, corrected: unknown }

-- Une migration transforme une table de version v en table de version v + 1 (pure, testée).
export type Migration = ({ [string]: any }) -> { [string]: any }

local PlayerData = {}

PlayerData.CURRENT_SCHEMA_VERSION = CURRENT_SCHEMA_VERSION

-- MIGRATIONS[v] : version v -> v + 1. Vide tant que seul le schéma 1 existe.
-- (Le schéma brouillon de la phase 1 vivait dans un autre store : aucune migration depuis lui.)
local MIGRATIONS: { [number]: Migration } = {}

local function isInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and math.floor(value) == value
end

local INT_MAX = 2 ^ 53

-- Nombre fini (ni NaN ni ±infini).
local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- J1-01 : un nombre fini est BORNÉ (partie entière puis clamp dans [min, max]) au lieu d'être remis à zéro ;
-- seule une valeur qui n'est pas un nombre fini prend la valeur de repli. Toute valeur présente et modifiée
-- est ajoutée à `corrections`.
local function sanitizeInteger(
	value: unknown,
	min: number,
	max: number,
	fallback: number,
	field: string,
	corrections: { Correction }
): number
	local result: number
	if isFinite(value) then
		result = math.clamp(math.floor(value :: number), min, max)
	else
		result = fallback
	end
	if value ~= nil and value ~= result then
		table.insert(corrections, { field = field, original = value, corrected = result })
	end
	return result
end

function PlayerData.Default(now: number): PlayerData
	return {
		schemaVersion = CURRENT_SCHEMA_VERSION,
		euros = 0,
		station = Station.Empty(),
		stats = { totalEarned = 0, totalSpent = 0, playTimeSeconds = 0, sessionCount = 0, visitorsServed = 0 },
		tutorial = { step = 0 },
		createdAt = now,
		lastSavedAt = now,
		lastLogoutAt = 0,
		processedPurchases = {},
	}
end

-- Applique les migrations chaînées de raw.schemaVersion jusqu'à targetVersion.
-- Exposé pour les tests (migrations factices) ; Migrate l'appelle avec MIGRATIONS et la version courante.
function PlayerData.RunMigrations(
	raw: { [string]: any },
	migrations: { [number]: Migration },
	targetVersion: number
): ({ [string]: any }?, MigrationError?)
	local data = raw
	local version = data.schemaVersion
	if not isInteger(version) or version < 1 then
		return nil, "UnknownVersion"
	end
	if version > targetVersion then
		return nil, "NewerVersion"
	end
	while data.schemaVersion < targetVersion do
		local fromVersion = data.schemaVersion
		local step = migrations[fromVersion]
		if step == nil then
			return nil, "MigrationFailed"
		end
		local ok, result = pcall(step, data)
		if not ok or typeof(result) ~= "table" or result.schemaVersion ~= fromVersion + 1 then
			return nil, "MigrationFailed"
		end
		data = result
	end
	return data, nil
end

-- Sous-table attendue : une valeur présente mais qui n'est pas une table est une correction (remplacée par {}).
local function subTable(value: unknown, field: string, corrections: { Correction }): { [any]: any }
	if typeof(value) == "table" then
		return value :: any
	end
	if value ~= nil then
		table.insert(corrections, { field = field, original = value, corrected = "{}" })
	end
	return {}
end

-- Complète et assainit une table au schéma courant (forme codée) et décode la station.
-- Renvoie aussi le nombre d'objets de station écartés et la liste des champs corrigés (à journaliser par
-- l'appelant).
local function reconcile(raw: { [string]: any }, now: number): (PlayerData, number, { Correction })
	local corrections: { Correction } = {}
	local rawStats = subTable(raw.stats, "stats", corrections)
	local rawTutorial = subTable(raw.tutorial, "tutorial", corrections)
	local rawPurchases = subTable(raw.processedPurchases, "processedPurchases", corrections)
	local purchases: { [string]: number } = {}
	local droppedPurchases = 0
	for key, value in rawPurchases do
		if typeof(key) == "string" and isInteger(value) then
			purchases[key] = value
		else
			droppedPurchases += 1
		end
	end
	if droppedPurchases > 0 then
		table.insert(corrections, {
			field = "processedPurchases",
			original = `{droppedPurchases} entrée(s) invalide(s)`,
			corrected = "écartées",
		})
	end
	local station, dropped = StationCodec.Decode(raw.station)
	local createdAt = sanitizeInteger(raw.createdAt, 0, INT_MAX, now, "createdAt", corrections)
	local data: PlayerData = {
		schemaVersion = CURRENT_SCHEMA_VERSION,
		euros = sanitizeInteger(raw.euros, 0, Limits.MaxEuros, 0, "euros", corrections),
		station = station,
		stats = {
			totalEarned = sanitizeInteger(rawStats.totalEarned, 0, INT_MAX, 0, "stats.totalEarned", corrections),
			totalSpent = sanitizeInteger(rawStats.totalSpent, 0, INT_MAX, 0, "stats.totalSpent", corrections),
			playTimeSeconds = sanitizeInteger(
				rawStats.playTimeSeconds,
				0,
				INT_MAX,
				0,
				"stats.playTimeSeconds",
				corrections
			),
			sessionCount = sanitizeInteger(rawStats.sessionCount, 0, INT_MAX, 0, "stats.sessionCount", corrections),
			visitorsServed = sanitizeInteger(
				rawStats.visitorsServed,
				0,
				INT_MAX,
				0,
				"stats.visitorsServed",
				corrections
			),
		},
		-- Borne de FORMAT (SchemaMaxTutorialStep), plus large que la borne de jeu : baisser MaxTutorialStep ne
		-- réécrit pas la progression ; une étape au-delà de MaxTutorialStep = tutoriel terminé.
		tutorial = {
			step = sanitizeInteger(rawTutorial.step, 0, Limits.SchemaMaxTutorialStep, 0, "tutorial.step", corrections),
		},
		createdAt = createdAt,
		-- Sans lastSavedAt fiable : createdAt (au pire, pas de gain hors ligne indu).
		lastSavedAt = sanitizeInteger(raw.lastSavedAt, 0, INT_MAX, createdAt, "lastSavedAt", corrections),
		lastLogoutAt = sanitizeInteger(raw.lastLogoutAt, 0, INT_MAX, 0, "lastLogoutAt", corrections),
		processedPurchases = purchases,
	}
	return data, dropped, corrections
end

-- Convertit la donnée brute lue dans le DataStore (EncodedPlayerData d'une version quelconque) en PlayerData
-- au schéma courant.
--   raw == nil (nouveau joueur)  -> (Default(now), nil, 0, {})
--   illisible / version inconnue / plus récente / migration en échec -> (nil, raison, 0, {}) :
--   l'appelant NE DOIT PAS écrire (Kick, aucune écriture).
--   Troisième valeur : nombre d'objets de station écartés à l'assainissement.
--   Quatrième valeur : champs corrigés à l'assainissement (J1-01), à journaliser comme anomalies.
function PlayerData.Migrate(raw: unknown, now: number): (PlayerData?, MigrationError?, number, { Correction })
	if raw == nil then
		return PlayerData.Default(now), nil, 0, {}
	end
	if typeof(raw) ~= "table" then
		return nil, "InvalidRecord", 0, {}
	end
	local migrated, migrationError = PlayerData.RunMigrations(raw :: any, MIGRATIONS, CURRENT_SCHEMA_VERSION)
	if migrated == nil then
		return nil, migrationError, 0, {}
	end
	local data, dropped, corrections = reconcile(migrated, now)
	return data, nil, dropped, corrections
end

-- Copie profonde (tables sans cycles ; Vector2 et autres valeurs immuables partagées) : instantané pour l'écriture.
function PlayerData.DeepCopy<T>(value: T): T
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value :: any do
		copy[key] = PlayerData.DeepCopy(item)
	end
	return copy :: any
end

-- Forme sur disque d'un profil en mémoire (copie indépendante). Deuxième valeur : objets de station écartés
-- au codage (0 en fonctionnement normal ; > 0 = anomalie à journaliser).
function PlayerData.Encode(data: PlayerData): (EncodedPlayerData, number)
	local station, dropped = StationCodec.Encode(data.station)
	return {
		schemaVersion = data.schemaVersion,
		euros = data.euros,
		station = station,
		stats = table.clone(data.stats),
		tutorial = { step = data.tutorial.step },
		createdAt = data.createdAt,
		lastSavedAt = data.lastSavedAt,
		lastLogoutAt = data.lastLogoutAt,
		processedPurchases = table.clone(data.processedPurchases),
	},
		dropped
end

-- Règle de TutorialAdvance : l'étape demandée doit être un entier valant exactement currentStep + 1 et ne pas
-- dépasser Limits.MaxTutorialStep (pas de saut, pas de retour, pas de rejeu).
function PlayerData.IsNextTutorialStep(currentStep: number, requested: unknown): boolean
	return isInteger(requested)
		and requested == currentStep + 1
		and (requested :: number) >= 1
		and (requested :: number) <= Limits.MaxTutorialStep
end

return table.freeze(PlayerData)
