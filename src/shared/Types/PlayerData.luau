--!strict
-- PlayerData : schéma versionné des données joueur sauvegardées, valeurs par défaut et migration. Propriétaire : lead-luau-developer.
-- Module PUR : aucun service ni Instance Roblox ; la configuration est injectée (testable sans serveur).
-- Le seul require (Config.Economy) sert au typage de la configuration injectée.
-- Référence fonctionnelle : docs/design/PHASE1_SPEC.md §2. Stockage : voir PlayerDataService (enveloppe StoredRecord).

local Economy = require(script.Parent.Parent.Config.Economy)

-- Version courante du schéma. Toute modification de forme => +1 et une entrée dans MIGRATIONS.
local CURRENT_SCHEMA_VERSION = 1

export type ElementLevels = { [string]: number }

export type StationData = {
	elements: ElementLevels, -- elementId -> niveau 0..#Levels (0 = abandonné)
}

export type Stats = {
	totalEarned: number, -- euros gagnés (passif + hors ligne), entier
	totalSpent: number, -- euros dépensés, entier
	playTimeSeconds: number, -- temps de jeu cumulé, entier
	sessionCount: number,
}

export type PlayerData = {
	schemaVersion: number,
	euros: number, -- solde entier >= 0
	stations: { heritage: StationData }, -- H5 : une seule station en phase 1
	stats: Stats,
	createdAt: number, -- os.time() serveur (UTC, secondes)
	lastSavedAt: number, -- os.time() de la dernière sauvegarde réussie (base du calcul hors ligne)
	lastLogoutAt: number, -- os.time() de la dernière déconnexion propre, 0 si jamais
	tutorial: { step: number },
	-- PurchaseId (MarketplaceService) -> os.time() du traitement. Réservé : vide en phase 1 (aucun produit Robux).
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
	data: PlayerData,
	session: SessionLock?,
}

-- Configuration injectée (en jeu : Config.Economy ; en test : une table de même forme).
export type DataConfig = Economy.EconomyConfig

export type MigrationError = "InvalidRecord" | "UnknownVersion" | "NewerVersion" | "MigrationFailed"

local PlayerData = {}

PlayerData.CURRENT_SCHEMA_VERSION = CURRENT_SCHEMA_VERSION

-- Migrations chaînées : MIGRATIONS[v] transforme une table de version v en version v + 1.
-- Vide tant que seul le schéma 1 existe. Chaque migration doit être pure et testée (tests/unit/PlayerData.spec.luau).
local MIGRATIONS: { [number]: ({ [string]: any }) -> { [string]: any } } = {}

local function isInteger(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and math.floor(value) == value
end

-- Entier >= min, sinon valeur de repli.
local function sanitizeInteger(value: unknown, min: number, fallback: number): number
	if isInteger(value) and (value :: number) >= min then
		return value :: number
	end
	return fallback
end

function PlayerData.Default(config: DataConfig, now: number): PlayerData
	local elements: ElementLevels = {}
	for _, elementId in config.ElementOrder do
		elements[elementId] = 0
	end
	return {
		schemaVersion = CURRENT_SCHEMA_VERSION,
		euros = config.StartingBalance,
		stations = { heritage = { elements = elements } },
		stats = { totalEarned = 0, totalSpent = 0, playTimeSeconds = 0, sessionCount = 0 },
		createdAt = now,
		lastSavedAt = now,
		lastLogoutAt = 0,
		tutorial = { step = 0 },
		processedPurchases = {},
	}
end

-- Complète et assainit une table déjà au schéma courant : champs manquants -> défaut, niveaux bornés à
-- [0, #Levels], identifiants d'éléments inconnus conservés tels quels (non utilisés, pas de perte si réintroduits).
local function reconcile(raw: { [string]: any }, config: DataConfig, now: number): PlayerData
	local defaults = PlayerData.Default(config, now)

	local rawStations = if typeof(raw.stations) == "table" then raw.stations else {}
	local rawHeritage = if typeof(rawStations.heritage) == "table" then rawStations.heritage else {}
	local rawElements = if typeof(rawHeritage.elements) == "table" then rawHeritage.elements else {}
	local elements: ElementLevels = {}
	for key, value in rawElements do
		if typeof(key) == "string" and isInteger(value) then
			elements[key] = value
		end
	end
	for _, elementId in config.ElementOrder do
		local maxLevel = #config.Elements[elementId].Levels
		local level = sanitizeInteger(elements[elementId], 0, 0)
		elements[elementId] = math.min(level, maxLevel)
	end

	local rawStats = if typeof(raw.stats) == "table" then raw.stats else {}
	local rawTutorial = if typeof(raw.tutorial) == "table" then raw.tutorial else {}
	local purchases: { [string]: number } = {}
	if typeof(raw.processedPurchases) == "table" then
		for key, value in raw.processedPurchases do
			if typeof(key) == "string" and isInteger(value) then
				purchases[key] = value
			end
		end
	end

	local createdAt = sanitizeInteger(raw.createdAt, 0, defaults.createdAt)
	return {
		schemaVersion = CURRENT_SCHEMA_VERSION,
		euros = sanitizeInteger(raw.euros, 0, 0),
		stations = { heritage = { elements = elements } },
		stats = {
			totalEarned = sanitizeInteger(rawStats.totalEarned, 0, 0),
			totalSpent = sanitizeInteger(rawStats.totalSpent, 0, 0),
			playTimeSeconds = sanitizeInteger(rawStats.playTimeSeconds, 0, 0),
			sessionCount = sanitizeInteger(rawStats.sessionCount, 0, 0),
		},
		createdAt = createdAt,
		-- Sans lastSavedAt fiable : createdAt (au pire, pas de gain hors ligne indu).
		lastSavedAt = sanitizeInteger(raw.lastSavedAt, 0, createdAt),
		lastLogoutAt = sanitizeInteger(raw.lastLogoutAt, 0, 0),
		tutorial = { step = sanitizeInteger(rawTutorial.step, 0, 0) },
		processedPurchases = purchases,
	}
end

-- Convertit la donnée brute lue dans le DataStore en PlayerData au schéma courant.
-- raw == nil (nouveau joueur) -> (nil, nil) : l'appelant crée PlayerData.Default.
-- Échec -> (nil, raison) : l'appelant NE DOIT PAS écrire (spec §2 : schéma plus récent = échec de chargement).
function PlayerData.Migrate(raw: unknown, config: DataConfig, now: number): (PlayerData?, MigrationError?)
	if raw == nil then
		return nil, nil
	end
	if typeof(raw) ~= "table" then
		return nil, "InvalidRecord"
	end
	local data = raw :: { [string]: any }
	local version = data.schemaVersion
	if not isInteger(version) or version < 1 then
		return nil, "UnknownVersion"
	end
	if version > CURRENT_SCHEMA_VERSION then
		return nil, "NewerVersion"
	end
	while data.schemaVersion < CURRENT_SCHEMA_VERSION do
		local step = MIGRATIONS[data.schemaVersion]
		if step == nil then
			return nil, "MigrationFailed"
		end
		local fromVersion = data.schemaVersion
		local ok, result = pcall(step, data)
		if not ok or typeof(result) ~= "table" or result.schemaVersion ~= fromVersion + 1 then
			return nil, "MigrationFailed"
		end
		data = result
	end
	return reconcile(data, config, now), nil
end

-- Copie profonde (tables imbriquées sans cycles, clés/valeurs primitives) : instantané pour l'écriture.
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

return table.freeze(PlayerData)
