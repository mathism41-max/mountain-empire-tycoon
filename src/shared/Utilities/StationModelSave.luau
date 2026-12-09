--!strict
-- StationModelSave : codage des champs de sauvegarde des modèles de station (schéma v21 / v22, DEC-098, MODELES_STATION §7) : `md` (modèle adopté), `mu` (plans annoncés), `dk` (liste ordonnée des décors par type), `dr` (bases en réserve). Pur, sans service. Propriétaire : lead-luau-developer.
--
-- Forme sur disque (JSON du DataStore) :
--   md : entier 0..255 (StationModelSpec.order ; 0 = à choisir au 1er chargement drapeau allumé, migration §7 ;
--        inconnu -> modèle 1, « Autour du guichet »)
--   mu : entier 0..1023 (bit order - 1 : plan déjà annoncé, ModelUnlocked envoyé une fois par profil)
--   dk : { [type]: chaîne } : 3 caractères (18 bits, alphabet de CollectionSave) par rang ; valeur = épingle (bit 0)
--        + base × 2 (bits 1-2 : 0 = rang vide, 1..3) + objet × 8 (bits 3-17 : rang dans Config/Catalog.Order, 0 =
--        base sans coffre). Rangs vides de fin retirés. Types inconnus écartés (corrigés).
--   dr : { [type]: { n1, n2?, n3? } } : bases rangées, par base (1..3), entiers 0..MaxReservePerBase.
-- Taille au pire cas (contrôle S1 de l'économie) : 14 types, 271 entrées × 3 caractères + clés ≈ 937 octets ;
-- mesurée par tests/unit/SaveV21.spec.
--
-- API :
--   StationModelSave.Defaults(): ModelsData
--   StationModelSave.Encode(data): ({ md, mu, dk, dr })
--   StationModelSave.Decode(md, mu, dk, dr): (ModelsData, number fixes)
--   StationModelSave.PackEntry(entry): number / UnpackEntry(value): DecorEntry
--   StationModelSave.IsEmpty(entry): boolean

local CollectionSave = require(script.Parent.CollectionSave)
local Limits = require(script.Parent.Parent.Config.Limits)
local StationModels = require(script.Parent.Parent.Types.StationModels)

type ModelsData = StationModels.ModelsData
type DecorEntry = StationModels.DecorEntry

local ENTRY_BITS = 18
local MAX_SEEN = 2 ^ 10 - 1

local StationModelSave = {}

StationModelSave.EntryBits = ENTRY_BITS

function StationModelSave.Defaults(): ModelsData
	return { model = 1, seen = 0, decor = {}, reserve = {} }
end

function StationModelSave.IsEmpty(entry: DecorEntry?): boolean
	return entry == nil or entry.base == 0
end

function StationModelSave.PackEntry(entry: DecorEntry): number
	if entry.base == 0 then
		return 0
	end
	return (if entry.pinned then 1 else 0) + entry.base * 2 + entry.object * 8
end

function StationModelSave.UnpackEntry(value: number): DecorEntry
	local base = (value // 2) % 4
	if base == 0 then
		return { object = 0, base = 0, pinned = false }
	end
	return { object = value // 8, base = base, pinned = value % 2 == 1 }
end

local function isInt(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value % 1 == 0 and value >= min and value <= max
end

-- Liste sans les rangs vides de fin (forme canonique).
local function trimmed(list: { DecorEntry }): { DecorEntry }
	local last = #list
	while last > 0 and list[last].base == 0 do
		last -= 1
	end
	local out: { DecorEntry } = {}
	for index = 1, last do
		local e = list[index]
		out[index] = { object = e.object, base = e.base, pinned = e.pinned }
	end
	return out
end

function StationModelSave.Encode(data: ModelsData): { [string]: any }
	local dk: { [string]: string } = {}
	for _, slotType in StationModels.DecorSlotTypeList do
		local list = data.decor[slotType]
		if list ~= nil then
			local values: { number } = {}
			for index, entry in trimmed(list) do
				values[index] = StationModelSave.PackEntry(entry)
			end
			if #values > 0 then
				dk[slotType] = CollectionSave.PackInts(values, ENTRY_BITS)
			end
		end
	end
	local dr: { [string]: { number } } = {}
	for _, slotType in StationModels.DecorSlotTypeList do
		local counts = data.reserve[slotType]
		if counts ~= nil then
			local out: { number } = {}
			local any = false
			for index = 1, #StationModels.Bases[slotType] do
				local n = counts[index] or 0
				out[index] = n
				any = any or n > 0
			end
			if any then
				dr[slotType] = out
			end
		end
	end
	return { md = data.model, mu = data.seen, dk = dk, dr = dr }
end

-- Lecture tolérante : valeur invalide -> défaut ou bornée, comptée dans `fixes` (journalisée par l'appelant).
function StationModelSave.Decode(md: unknown, mu: unknown, dk: unknown, dr: unknown): (ModelsData, number)
	local fixes = 0
	local data = StationModelSave.Defaults()
	if md ~= nil then
		if isInt(md, 0, StationModels.MaxModels) then
			data.model = md :: number
		else
			fixes += 1
		end
	end
	if mu ~= nil then
		if isInt(mu, 0, MAX_SEEN) then
			data.seen = mu :: number
		else
			fixes += 1
		end
	end
	if typeof(dk) == "table" then
		for key, text in dk :: { [any]: any } do
			local bases = if typeof(key) == "string" then StationModels.Bases[key] else nil
			if bases == nil or typeof(text) ~= "string" then
				fixes += 1
				continue
			end
			local count = math.min(math.ceil(#text * 6 / ENTRY_BITS), StationModels.MaxEntriesPerType)
			local values = CollectionSave.UnpackInts(text, ENTRY_BITS, count)
			if values == nil then
				fixes += 1
				continue
			end
			local list: { DecorEntry } = {}
			local seenObjects: { [number]: boolean } = {}
			for index, value in values do
				local entry = StationModelSave.UnpackEntry(value)
				-- Base inconnue pour ce type, objet hors de l'ordre figé, ou objet en double : rang vidé.
				if
					entry.base > #bases
					or entry.object > Limits.SchemaMaxCatalog
					or (entry.object > 0 and seenObjects[entry.object])
				then
					fixes += 1
					entry = { object = 0, base = 0, pinned = false }
				end
				if entry.object > 0 then
					seenObjects[entry.object] = true
				end
				list[index] = entry
			end
			if #text * 6 / ENTRY_BITS > StationModels.MaxEntriesPerType then
				fixes += 1
			end
			data.decor[key :: string] = trimmed(list)
		end
	elseif dk ~= nil then
		fixes += 1
	end
	if typeof(dr) == "table" then
		for key, counts in dr :: { [any]: any } do
			local bases = if typeof(key) == "string" then StationModels.Bases[key] else nil
			if bases == nil or typeof(counts) ~= "table" then
				fixes += 1
				continue
			end
			local out: { number } = {}
			for index = 1, #bases do
				local n = (counts :: any)[index]
				if n == nil then
					out[index] = 0
				elseif isInt(n, 0, StationModels.MaxReservePerBase) then
					out[index] = n
				else
					fixes += 1
					out[index] = if typeof(n) == "number"
							and n == n
							and n > 0
						then math.min(math.floor(n), StationModels.MaxReservePerBase)
						else 0
				end
			end
			data.reserve[key :: string] = out
		end
	elseif dr ~= nil then
		fixes += 1
	end
	return data, fixes
end

return table.freeze(StationModelSave)
