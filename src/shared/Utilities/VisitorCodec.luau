--!strict
-- VisitorCodec : codage PUR de l'instantané des visiteurs d'une vallée en `buffer` compact (serveur -> client, UnreliableRemoteEvent VisitorState). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance ; testé par tests/unit/Visitor.spec. Taille : 13 octets d'en-tête + 6 par visiteur
-- (40 visiteurs simulés au plus : 253 octets, sous la limite d'environ 900 octets d'un UnreliableRemoteEvent).
-- Le client DÉCODE avec méfiance (forme, version, longueur, bornes) : un instantané invalide est ignoré. Il ne
-- contient AUCUN montant décidé par le client ; c'est de l'affichage (pièces, figurants, bulles).
--
-- En-tête (petit-boutiste) : [0] u8 version, [1] u8 vallée, [2] u8 drapeaux (bit 0 : ouverte), [3] u8 accélération,
-- [4] u16 pas (cyclique), [6] u8 forfaits, [7] u8 locations, [8] u8 chocolats (depuis l'instantané précédent),
-- [9] u16 prix d'un chocolat (centimes), [11] u8 réservé, [12] u8 nombre de visiteurs.
-- Visiteur : [0] u16 id, [2] u8 étape, [3] u8 progression, [4] u8 durée (s), [5] u8 bit 0 sans matériel, bits 1-3 bulle.

local VisitorTypes = require(script.Parent.Parent.Types.Visitor)

type Snapshot = VisitorTypes.Snapshot
type SnapshotVisitor = VisitorTypes.SnapshotVisitor

local HEADER_BYTES = 13
local VISITOR_BYTES = 6
local MAX_VISITORS = 255
-- Correctif QA E5-02 : charge utile maximale d'un UnreliableRemoteEvent (environ 900 octets selon la documentation
-- Roblox, à confirmer par une mesure ; au-delà, l'événement est jeté sans erreur). Config/Economy vérifie au
-- chargement que HEADER_BYTES + VISITOR_BYTES x Visitors.MaxSimulated <= MaxBytes (ConfigChecks.SnapshotSize).
local MAX_BYTES = 900
local MAX_STAGE = VisitorTypes.Stages.ChairDescent -- alpha, lot 2 : dernière étape (descente du télésiège)
local MAX_BUBBLE = VisitorTypes.Bubbles.GreatSlope

local VisitorCodec = {}

VisitorCodec.HeaderBytes = HEADER_BYTES
VisitorCodec.VisitorBytes = VISITOR_BYTES
VisitorCodec.MaxVisitors = MAX_VISITORS
VisitorCodec.MaxBytes = MAX_BYTES

local function u8(value: number): number
	return math.clamp(math.floor(value), 0, 255)
end

function VisitorCodec.Encode(snapshot: Snapshot): buffer
	local count = math.min(#snapshot.visitors, MAX_VISITORS)
	local data = buffer.create(HEADER_BYTES + VISITOR_BYTES * count)
	buffer.writeu8(data, 0, VisitorTypes.SnapshotVersion)
	buffer.writeu8(data, 1, u8(snapshot.valley))
	buffer.writeu8(data, 2, if snapshot.open then 1 else 0)
	buffer.writeu8(data, 3, u8(snapshot.timeScale))
	buffer.writeu16(data, 4, math.floor(snapshot.tick) % 65536)
	buffer.writeu8(data, 6, u8(snapshot.passes))
	buffer.writeu8(data, 7, u8(snapshot.rentals))
	buffer.writeu8(data, 8, u8(snapshot.cocoas))
	buffer.writeu16(data, 9, math.clamp(math.floor(snapshot.cocoaPrice), 0, 65535))
	buffer.writeu8(data, 11, 0)
	buffer.writeu8(data, 12, count)
	for index = 1, count do
		local visitor = snapshot.visitors[index]
		local offset = HEADER_BYTES + VISITOR_BYTES * (index - 1)
		buffer.writeu16(data, offset, math.clamp(math.floor(visitor.id), 0, 65535))
		buffer.writeu8(data, offset + 2, u8(visitor.stage))
		buffer.writeu8(data, offset + 3, u8(visitor.progress))
		buffer.writeu8(data, offset + 4, u8(visitor.duration))
		local flags = (if visitor.needsRental then 1 else 0) + math.clamp(math.floor(visitor.bubble), 0, 7) * 2
		buffer.writeu8(data, offset + 5, flags)
	end
	return data
end

-- Décode une charge reçue (type inconnu). nil si ce n'est pas un instantané valide de cette version.
-- Un visiteur d'étape inconnue est écarté ; une bulle inconnue devient « aucune ».
function VisitorCodec.Decode(value: unknown): Snapshot?
	if typeof(value) ~= "buffer" then
		return nil
	end
	local data = value :: buffer
	local length = buffer.len(data)
	if length < HEADER_BYTES or length > HEADER_BYTES + VISITOR_BYTES * MAX_VISITORS then
		return nil
	end
	if buffer.readu8(data, 0) ~= VisitorTypes.SnapshotVersion then
		return nil
	end
	local count = buffer.readu8(data, 12)
	if length ~= HEADER_BYTES + VISITOR_BYTES * count then
		return nil
	end
	local valley = buffer.readu8(data, 1)
	if valley < 1 then
		return nil
	end
	local visitors: { SnapshotVisitor } = {}
	for index = 1, count do
		local offset = HEADER_BYTES + VISITOR_BYTES * (index - 1)
		local stage = buffer.readu8(data, offset + 2)
		local flags = buffer.readu8(data, offset + 5)
		local bubble = bit32.rshift(flags, 1)
		if stage >= 1 and stage <= MAX_STAGE then
			table.insert(visitors, {
				id = buffer.readu16(data, offset),
				stage = stage,
				progress = buffer.readu8(data, offset + 3),
				duration = buffer.readu8(data, offset + 4),
				needsRental = bit32.band(flags, 1) == 1,
				bubble = if bubble <= MAX_BUBBLE then bubble else VisitorTypes.Bubbles.None,
			})
		end
	end
	return {
		valley = valley,
		open = bit32.band(buffer.readu8(data, 2), 1) == 1,
		timeScale = buffer.readu8(data, 3), -- 0 = simulation en pause (Studio)
		tick = buffer.readu16(data, 4),
		passes = buffer.readu8(data, 6),
		rentals = buffer.readu8(data, 7),
		cocoas = buffer.readu8(data, 8),
		cocoaPrice = buffer.readu16(data, 9),
		visitors = visitors,
	}
end

return table.freeze(VisitorCodec)
