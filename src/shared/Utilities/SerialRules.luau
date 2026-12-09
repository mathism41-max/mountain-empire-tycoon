--!strict
-- SerialRules : compteur global des numéros de série des objets en diamant givré (une clé par objet du catalogue), transformation PURE passée à UpdateAsync par Services/SerialService. Propriétaire : lead-luau-developer.
-- Référence : ECONOMIE_BOUTIQUE_V2 §17 (diamant givré, « n° 37 »), consigne collection v6 point 4.
--
-- Garanties :
-- - JAMAIS EN DOUBLE : le numéro est pris dans UpdateAsync (atomique par clé) ; un compteur illisible n'est JAMAIS
--   remis à zéro : la transformation annule l'écriture (le diamant reste « n° en attente », alerte dans la sortie).
-- - JAMAIS PERDU, idempotent : la clé garde la réservation de chaque joueur ({ [userId] = numéro }). Un joueur n'a
--   qu'un diamant par objet (un 2e devient des éclats, Utilities/ChestRules) : s'il redemande (serveur arrêté entre la
--   réservation et sa sauvegarde, reconnexion), il reçoit le MÊME numéro. Les réservations les plus anciennes sont
--   oubliées au-delà de MaxClaims (taille de la clé bornée) : au pire un numéro sauté, jamais un doublon.
-- Forme stockée : { n = dernier numéro attribué, c = { [userId] = numéro }, q = { userId, ... } (ordre d'arrivée) }.

local CollectionSave = require(script.Parent.CollectionSave)

export type CounterRecord = { n: number, c: { [string]: number }, q: { string } }

local SerialRules = {}

SerialRules.MaxClaims = 2_000 -- ≈ 70 Ko par clé au plus, mesuré par le QA (limite DataStore : 4 Mo)
SerialRules.SerialMax = CollectionSave.SerialMax
SerialRules.KeyPrefix = "serial_"

local function isSerial(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value >= 1
		and value <= SerialRules.SerialMax
		and math.floor(value) == value
end

-- Clé du compteur d'un objet.
function SerialRules.Key(itemId: string): string
	return SerialRules.KeyPrefix .. itemId
end

-- Lecture défensive. Absent : compteur neuf. Illisible (n invalide, réservations incohérentes) : nil, l'appelant
-- n'écrit PAS (un compteur remis à zéro créerait des doublons).
function SerialRules.Read(raw: unknown): CounterRecord?
	if raw == nil then
		return { n = 0, c = {}, q = {} }
	end
	if typeof(raw) ~= "table" then
		return nil
	end
	local record = raw :: { [string]: any }
	local n = record.n
	if not (n == 0 or isSerial(n)) then
		return nil
	end
	local claims: { [string]: number } = {}
	local queue: { string } = {}
	local rawClaims = if typeof(record.c) == "table" then record.c else {}
	local rawQueue = if typeof(record.q) == "table" then record.q else {}
	for _, userKey in ipairs(rawQueue) do
		local serial = rawClaims[userKey]
		if typeof(userKey) == "string" and claims[userKey] == nil and isSerial(serial) then
			if serial > n then
				return nil -- réservation au-delà du compteur : compteur incohérent, aucune écriture
			end
			claims[userKey] = serial
			table.insert(queue, userKey)
		end
	end
	return { n = n, c = claims, q = queue }
end

-- Réserve le numéro de `userId` sur ce compteur. Renvoie (enregistrement à écrire, numéro) ; (nil, numéro) si le
-- joueur a déjà son numéro (aucune écriture nécessaire) ; (nil, 0) si le compteur est illisible ou épuisé.
function SerialRules.Claim(raw: unknown, userId: number): (CounterRecord?, number)
	local record = SerialRules.Read(raw)
	if record == nil then
		return nil, 0
	end
	local userKey = tostring(userId)
	local existing = record.c[userKey]
	if existing ~= nil then
		return nil, existing
	end
	if record.n >= SerialRules.SerialMax then
		return nil, 0
	end
	record.n += 1
	record.c[userKey] = record.n
	table.insert(record.q, userKey)
	while #record.q > SerialRules.MaxClaims do
		local oldest = table.remove(record.q, 1) :: string
		record.c[oldest] = nil
	end
	return record, record.n
end

-- Diamants « n° en attente » d'une collection (numéro 0), dans l'ordre alphabétique (traitement déterministe).
function SerialRules.Pending(diamonds: { [string]: number }): { string }
	local pending: { string } = {}
	for itemId, serial in diamonds do
		if serial == 0 then
			table.insert(pending, itemId)
		end
	end
	table.sort(pending)
	return pending
end

return table.freeze(SerialRules)
