--!strict
-- CollectionSave : codage COMPACT de la collection v6 / v7 dans le champ `collection` de la sauvegarde (objets possédés en bits sur l'ordre figé du catalogue, étoiles, givré, diamants et numéros de série, sac, équipement, lanterne, clé de glace, boule à neige, boussole, easter eggs, carnet de nature) et décodage défensif. Propriétaire : lead-luau-developer.
-- Module PUR. Appelé par Utilities/AlphaSave (decodeCollection, Encode). Référence : ECONOMIE_BOUTIQUE_V2 §17.12,
-- DEC-065 (budget 24 576 octets au pire cas, mesuré par tests/unit/SaveV8.spec), DEC-097 point 22.
--
-- Format disque (sous-clés de `collection`, à côté de a / c / s / k du schéma v8) :
--   b  : objets possédés, 1 bit par place de Config/Catalog.Order (256 places : 43 caractères au plus)
--   o  : identifiants possédés HORS de l'ordre figé (liste triée, Limits.SchemaMaxCollectionOverflow au plus). C'est
--        l'ancienne liste `o` du schéma v8 : un profil d'avant la v6 est MIGRÉ à la lecture (ses identifiants de l'ordre
--        figé passent en bits à la sauvegarde suivante), sans changer la version du schéma.
--   st : étoiles, 2 bits par place ; fr : givré, 1 bit par place
--   dm : diamants, 6 caractères chacun (place sur 12 bits, numéro de série sur 24 bits ; 0 = « n° en attente »)
--   bg : sac, 2 caractères par place (place du catalogue sur 12 bits, 0 = vide), 6 places (v7 : 4 + pass + train)
--   eq : équipement, 2 caractères par emplacement de Types/Chest.EquipSlotList (0 = rien ; liste v7 depuis la v23)
--   ln : lanterne d'Émile (étape 0..3 sur 2 bits, 4 gravures sur 4 bits)
--   ky : clé de glace { semaine du dernier remplissage, coffres du sommet restants 0..4, coffre de glace restant 0..1 }
--   kf : semaine du dernier coffre d'ami reçu ; gb : prochaine charge de la boule à neige (os.time() du serveur)
--   bx : boussole { semaine, 3 bits des coffres cachés pris } ; ee : 5 easter eggs (bits) ; cn : carnet de nature (6 bits)
--   n  : schéma v19 (DEC-097 point 29, relecture QA M2) : longueur de Config/Catalog.Order du serveur qui a écrit. Un
--        serveur dont l'ordre est plus court REFUSE le profil (NewerVersion, Types/PlayerData.MigrateTo) au lieu de jeter
--        les places qu'il ne connaît pas.
--   hi : schéma v19 (DEC-097 point 28.2) : historique des 20 dernières ouvertures de coffres, 74 bits par entrée
--        (os.time() 32, genre 2, place 12, version 2, numéro de série 24, doublon 1, objet secret 1), la plus ancienne
--        d'abord
--   Schéma v23 / v24 (catalogue v7, COFFRES_V7 §4, §5.4, §8 ; SOIREES §6) : écrits à partir de la v23, absents avant =
--        défauts sans correction.
--   au : aurore boréale : os.time() du serveur où la charge du propriétaire revient (0 = prête), une charge au plus
--   pc : charges des potions, une par potion dans l'ordre figé (Catalog.Order, catégorie Potion), 0..PotionStackMax
--        (jusqu'à PotionChargesMax = 15 après un bonus de coffre, QA-B1 : ChestBonusRules.FitPotion)
--   pa : fins des effets actifs (os.time()) : { tasse 1, tasse 2, thermos, affiche } (0 = rien)
--   tp : pourboires : { début de la fenêtre de 60 min (os.time()), nombre dans la fenêtre } (SAUVEGARDÉ : un joueur qui
--        sort et revient ne remet pas son plafond à zéro, COFFRES_V7 §8)
--   vp : soirs violets vus (souvenir d'album « Vu 10 soirs violets », DEC-105 point 4), 0..1023
--   cb : DEC-136 point 2 (bonus des coffres, Types/ChestBonus.BonusState) : { jour UTC, dixièmes de minute d'argent donnés
--        ce jour-là, secondes de jeu restantes au bon de réduction, aurore offerte prête 0/1 }. Écrit SEULEMENT s'il
--        n'est pas à ses défauts (absent = défauts sans correction, aucune migration ni changement de schéma).
--   ms : 2026-12-11 (écran des habillages de la motoneige, Utilities/SnowmobileSkinRules) : habillage CHOISI. Absent =
--        automatique ("" en mémoire, le plus rare possédé) ; 0 = motoneige d'origine ("Origin") ; n >= 1 = place n de
--        l'ordre figé (habillage peint de Config/Snowmobile.Skins, POSSÉDÉ). Écrit SEULEMENT s'il n'est pas automatique
--        (aucune migration ni changement de schéma). Seul écrivain : SnowmobileService.
-- Chaînes de bits : alphabet base 64 sûr pour JSON (A-Z a-z 0-9 - _), 6 bits par caractère, bit de poids faible
-- d'abord, caractères nuls de fin retirés (un profil sans étoile écrit "").
-- Décodage (mêmes principes que AlphaSave) : champ absent = défaut sans correction ; caractère hors alphabet = champ
-- écarté et compté ; incohérences écartées prudemment (étoile, givré, diamant, sac ou équipement d'un objet non
-- possédé ; objet du sac qui n'est pas un objet à utiliser ; équipement dans le mauvais emplacement).
-- Un ordre figé plus court que les bits lus ne devrait plus arriver (refus par `n`, schéma v19) : les places inconnues
-- restent écartées et comptées (profil abîmé).
-- Codage et décodage ont les mêmes plafonds (relecture QA m7) : au-delà, le codage écarte et compte (EncodeDropped).

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local ChestBonus = require(script.Parent.Parent.Types.ChestBonus)
local Limits = require(script.Parent.Parent.Config.Limits)
local Snowmobile = require(script.Parent.Parent.Config.Snowmobile)

export type KeyState = { week: number, summit: number, ice: number }
export type HistoryEntry = Chest.HistoryEntry
export type CompassState = { week: number, bits: number }

-- Champs v6 de la collection (en mémoire), à côté de owned / applied / chests / shards / coopDay.
export type V6Fields = {
	stars: { [string]: number },
	frost: { [string]: boolean },
	diamonds: { [string]: number },
	bag: { string }, -- BagSlotsMax places, "" = vide
	equip: { [string]: string }, -- Types/Chest.EquipSlotList -> identifiant
	lantern: number,
	key: KeyState,
	friendWeek: number,
	globeNext: number,
	compass: CompassState,
	eggs: number,
	notebook: number,
	history: { HistoryEntry }, -- schéma v19 : 20 dernières ouvertures, la plus ancienne d'abord
	-- Schéma v23 / v24 (catalogue v7).
	auroraNext: number, -- `au` : os.time() du retour de la charge d'aurore (0 = prête)
	potions: { [string]: number }, -- `pc` : charges par potion (absent = 0)
	potionEnds: PotionEnds, -- `pa`
	tip: TipWindow, -- `tp`
	purpleSeen: number, -- `vp`
	chestBonus: ChestBonus.BonusState, -- `cb` (DEC-136 point 2 ; seul écrivain : ChestBonusService)
	snowSkin: string, -- `ms` (2026-12-11) : "" automatique, "Origin", ou habillage peint possédé (SnowmobileService)
}

-- Fins des effets de potion actifs (os.time() du serveur ; 0 = rien).
export type PotionEnds = { cocoa1: number, cocoa2: number, speed: number, poster: number }
-- Fenêtre des pourboires (COFFRES_V7 §8) : début (os.time(), 0 = aucune fenêtre ouverte) et nombre.
export type TipWindow = { start: number, count: number }

type Tally = { count: number }

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
local CHAR_VALUE: { [number]: number } = {}
for index = 1, #ALPHABET do
	CHAR_VALUE[string.byte(ALPHABET, index)] = index - 1
end
local INDEX_BITS = 12 -- place du catalogue (1..4095)
local SERIAL_BITS = 24
local DIAMOND_CHARS = (INDEX_BITS + SERIAL_BITS) // 6
local STAR_BITS = 2
local LANTERN_MAX = 63 -- 6 bits
local EGGS_MAX = 31 -- 5 bits
local NOTEBOOK_MAX = 63 -- 6 bits
local COMPASS_BITS_MAX = 7 -- 3 coffres cachés
local KEY_SUMMIT_MAX = 4
local KEY_ICE_MAX = 1
local TIME_MAX = 2 ^ 31 - 1
local HISTORY_MAX = 20
local HISTORY_TIME_BITS = 32
local HISTORY_KIND_BITS = 2
local HISTORY_VARIANT_BITS = 2
local HISTORY_BITS = HISTORY_TIME_BITS + HISTORY_KIND_BITS + INDEX_BITS + HISTORY_VARIANT_BITS + SERIAL_BITS + 2
local VARIANTS: { Chest.Variant } = { "Normal", "Frost", "DiamondFrost" }
local POTION_CHARGES_MAX = 15 -- borne du format (Config : PotionStackMax = 10)
local PURPLE_SEEN_MAX = 1_023
local TIP_COUNT_MAX = 255
-- `cb` (DEC-136 point 2) : bornes du format (Config : plafond 60 dixièmes, bon 1 800 s).
local BONUS_MONEY_MAX = 1_000
local BONUS_COUPON_MAX = 86_400

-- Potions dans l'ordre figé (champ `pc`).
local POTION_IDS: { string } = {}
for _, id in Catalog.Order do
	local entry = Catalog.ById[id]
	if entry and entry.category == "Potion" then
		table.insert(POTION_IDS, id)
	end
end
table.freeze(POTION_IDS)
local VARIANT_CODE: { [string]: number } = { Normal = 0, Frost = 1, DiamondFrost = 2 }

local CollectionSave = {}

-- v7 (COFFRES_V7 §9, §13) : 4 places, +1 avec le pass « Plus de place », +1 avec le train de luges équipé ; plafond 6.
CollectionSave.BagSlotsMax = 6
CollectionSave.BagSlotsBase = 4
CollectionSave.PotionIds = POTION_IDS
CollectionSave.SerialMax = 2 ^ SERIAL_BITS - 1
CollectionSave.HistoryMax = HISTORY_MAX

-- ===== Chaînes de bits =====

export type BitWriter = { chars: { string }, acc: number, count: number }

local function newWriter(): BitWriter
	return { chars = {}, acc = 0, count = 0 }
end

-- Écrit `value` (entier 0..2^width - 1) sur `width` bits, poids faible d'abord.
local function write(w: BitWriter, value: number, width: number)
	local v = value
	for _ = 1, width do
		if v % 2 == 1 then
			w.acc += 2 ^ w.count
		end
		v = v // 2
		w.count += 1
		if w.count == 6 then
			table.insert(w.chars, string.sub(ALPHABET, w.acc + 1, w.acc + 1))
			w.acc, w.count = 0, 0
		end
	end
end

-- Chaîne finale, caractères nuls ("A") de fin retirés.
local function finish(w: BitWriter): string
	if w.count > 0 then
		table.insert(w.chars, string.sub(ALPHABET, w.acc + 1, w.acc + 1))
	end
	local last = #w.chars
	while last > 0 and w.chars[last] == "A" do
		last -= 1
	end
	return table.concat(w.chars, "", 1, last)
end

export type BitReader = { values: { number }, pos: number }

-- Lecteur ; nil si la valeur n'est pas une chaîne de l'alphabet.
local function newReader(value: unknown): BitReader?
	if typeof(value) ~= "string" then
		return nil
	end
	local values: { number } = {}
	for index = 1, #value do
		local v = CHAR_VALUE[string.byte(value, index)]
		if v == nil then
			return nil
		end
		values[index] = v
	end
	return { values = values, pos = 0 }
end

-- Lit `width` bits (au-delà de la fin : 0).
local function read(r: BitReader, width: number): number
	local result = 0
	for bit = 0, width - 1 do
		local char = r.values[r.pos // 6 + 1]
		if char ~= nil and (char // 2 ^ (r.pos % 6)) % 2 == 1 then
			result += 2 ^ bit
		end
		r.pos += 1
	end
	return result
end

local function bitsLeft(r: BitReader): number
	return #r.values * 6 - r.pos
end

-- Exposé pour les tests (aller-retour du codage).
function CollectionSave.PackInts(values: { number }, width: number): string
	local w = newWriter()
	for _, value in values do
		write(w, value, width)
	end
	return finish(w)
end

function CollectionSave.UnpackInts(value: unknown, width: number, count: number): { number }?
	local r = newReader(value)
	if r == nil then
		return nil
	end
	local out: { number } = {}
	for index = 1, count do
		out[index] = read(r, width)
	end
	return out
end

-- ===== Défauts =====

function CollectionSave.Defaults(): V6Fields
	return {
		stars = {},
		frost = {},
		diamonds = {},
		bag = table.create(CollectionSave.BagSlotsMax, ""),
		equip = {},
		lantern = 0,
		key = { week = 0, summit = 0, ice = 0 },
		friendWeek = 0,
		globeNext = 0,
		compass = { week = 0, bits = 0 },
		eggs = 0,
		notebook = 0,
		history = {},
		auroraNext = 0,
		potions = {},
		potionEnds = { cocoa1 = 0, cocoa2 = 0, speed = 0, poster = 0 },
		tip = { start = 0, count = 0 },
		purpleSeen = 0,
		chestBonus = { day = 0, moneyTenths = 0, couponLeft = 0, aurora = 0 },
		snowSkin = "",
	}
end

-- Ajoute une ouverture à l'historique (COPIE) : la plus ancienne sort au-delà de HistoryMax.
function CollectionSave.PushHistory(history: { HistoryEntry }, entry: HistoryEntry): { HistoryEntry }
	local out = table.clone(history)
	table.insert(out, entry)
	while #out > HISTORY_MAX do
		table.remove(out, 1)
	end
	return out
end

-- Longueur de l'ordre figé lue dans une collection CODÉE (nil : absente ou illisible, profil d'avant la v19).
function CollectionSave.OrderLength(raw: unknown): number?
	if typeof(raw) ~= "table" then
		return nil
	end
	local n = (raw :: any).n
	if typeof(n) ~= "number" or n ~= n or n < 0 then
		return nil
	end
	return n
end

-- Relecture QA M2 : la collection codée a-t-elle été écrite par un serveur dont l'ordre figé est plus long que le
-- nôtre ? (Types/PlayerData.MigrateTo refuse alors le profil : NewerVersion, aucune écriture.)
function CollectionSave.IsNewerOrder(raw: unknown, orderLength: number?): boolean
	local n = CollectionSave.OrderLength(raw)
	return n ~= nil and n > (orderLength or #Catalog.Order)
end

-- ===== Codage =====

-- Encodage des sous-clés v6 (forme disque). `owned` et les champs v6 peuvent manquer (profil construit par un test
-- d'avant la v6) : valeurs par défaut.
function CollectionSave.Encode(collection: { [string]: any }): { [string]: any }
	local defaults = CollectionSave.Defaults()
	local owned: { [string]: boolean } = collection.owned or {}
	local stars: { [string]: number } = collection.stars or defaults.stars
	local frost: { [string]: boolean } = collection.frost or defaults.frost
	local diamonds: { [string]: number } = collection.diamonds or defaults.diamonds
	local bag: { string } = collection.bag or defaults.bag
	local equip: { [string]: string } = collection.equip or defaults.equip
	local key: KeyState = collection.key or defaults.key
	local compass: CompassState = collection.compass or defaults.compass
	local potions: { [string]: number } = collection.potions or defaults.potions
	local ends: PotionEnds = collection.potionEnds or defaults.potionEnds
	local tip: TipWindow = collection.tip or defaults.tip
	local bonus: ChestBonus.BonusState = collection.chestBonus or defaults.chestBonus
	local bonusDefault = bonus.day == 0 and bonus.moneyTenths == 0 and bonus.couponLeft == 0 and bonus.aurora == 0
	-- `ms` : choix de l'habillage de la motoneige (absent = automatique ; un identifiant hors du catalogue : absent).
	local snowSkin = collection.snowSkin
	local snowSkinCode: number? = nil
	if snowSkin == Snowmobile.OriginSkin then
		snowSkinCode = 0
	elseif typeof(snowSkin) == "string" and snowSkin ~= "" and Snowmobile.Skins[snowSkin] ~= nil then
		snowSkinCode = Catalog.Index[snowSkin]
	end
	local charges: { number } = {}
	for index, id in POTION_IDS do
		charges[index] = math.clamp(math.floor(potions[id] or 0), 0, POTION_CHARGES_MAX)
	end
	local order = Catalog.Order
	local ownedBits, starBits, frostBits = newWriter(), newWriter(), newWriter()
	for _, id in order do
		write(ownedBits, if owned[id] then 1 else 0, 1)
		write(starBits, math.clamp(stars[id] or 0, 0, 3), STAR_BITS)
		write(frostBits, if frost[id] then 1 else 0, 1)
	end
	local overflow: { string } = {}
	for id in owned do
		if Catalog.Index[id] == nil then
			table.insert(overflow, id)
		end
	end
	table.sort(overflow)
	-- m7 : mêmes plafonds que le décodage (le surplus serait perdu sans bruit au chargement suivant).
	while #overflow > Limits.SchemaMaxCollectionOverflow do
		table.remove(overflow)
	end
	-- Diamants dans l'ordre du catalogue (sauvegardes comparables), SchemaMaxDiamonds au plus.
	local diamondWriter = newWriter()
	local diamondCount = 0
	for position, id in order do
		local serial = diamonds[id]
		if serial ~= nil and diamondCount < Limits.SchemaMaxDiamonds then
			diamondCount += 1
			write(diamondWriter, position, INDEX_BITS)
			write(diamondWriter, math.clamp(serial, 0, CollectionSave.SerialMax), SERIAL_BITS)
		end
	end
	-- Historique des coffres (v19) : les HistoryMax plus récentes, entrées d'un objet inconnu écartées.
	local history: { HistoryEntry } = collection.history or {}
	local historyWriter = newWriter()
	local first = math.max(1, #history - HISTORY_MAX + 1)
	for index = first, #history do
		local entry = history[index]
		local position = Catalog.Index[entry.item]
		local kindIndex = table.find(Chest.ChestKindList, entry.kind)
		if position ~= nil and kindIndex ~= nil then
			write(historyWriter, math.clamp(math.floor(entry.at), 0, 2 ^ HISTORY_TIME_BITS - 1), HISTORY_TIME_BITS)
			write(historyWriter, kindIndex - 1, HISTORY_KIND_BITS)
			write(historyWriter, position, INDEX_BITS)
			write(historyWriter, VARIANT_CODE[entry.variant] or 0, HISTORY_VARIANT_BITS)
			write(historyWriter, math.clamp(entry.serial or 0, 0, CollectionSave.SerialMax), SERIAL_BITS)
			write(historyWriter, if entry.duplicate then 1 else 0, 1)
			write(historyWriter, if entry.secret then 1 else 0, 1)
		end
	end
	local bagWriter = newWriter()
	for slot = 1, CollectionSave.BagSlotsMax do
		write(bagWriter, Catalog.Index[bag[slot] or ""] or 0, INDEX_BITS)
	end
	local equipWriter = newWriter()
	for _, slot in Chest.EquipSlotList do
		write(equipWriter, Catalog.Index[equip[slot] or ""] or 0, INDEX_BITS)
	end
	return {
		b = finish(ownedBits),
		o = overflow,
		st = finish(starBits),
		fr = finish(frostBits),
		dm = finish(diamondWriter),
		bg = finish(bagWriter),
		eq = finish(equipWriter),
		ln = collection.lantern or 0,
		ky = { key.week, key.summit, key.ice },
		kf = collection.friendWeek or 0,
		gb = collection.globeNext or 0,
		bx = { compass.week, compass.bits },
		ee = collection.eggs or 0,
		cn = collection.notebook or 0,
		hi = finish(historyWriter),
		n = #order,
		au = collection.auroraNext or 0,
		pc = charges,
		pa = { ends.cocoa1, ends.cocoa2, ends.speed, ends.poster },
		tp = { tip.start, tip.count },
		vp = collection.purpleSeen or 0,
		cb = if bonusDefault
			then nil
			else {
				math.clamp(math.floor(bonus.day), 0, Limits.SchemaMaxDay),
				math.clamp(math.floor(bonus.moneyTenths), 0, BONUS_MONEY_MAX),
				math.clamp(math.floor(bonus.couponLeft), 0, BONUS_COUPON_MAX),
				if bonus.aurora == 1 then 1 else 0,
			},
		ms = snowSkinCode,
	}
end

-- Nombre d'entrées que Encode écarterait pour rester dans les plafonds du décodage (relecture QA m7 ; anomalie à
-- compter par l'appelant). 0 en fonctionnement normal.
function CollectionSave.EncodeDropped(collection: { [string]: any }): number
	local dropped = 0
	local overflow = 0
	for id in collection.owned or {} do
		if Catalog.Index[id] == nil then
			overflow += 1
		end
	end
	dropped += math.max(0, overflow - Limits.SchemaMaxCollectionOverflow)
	local diamonds = 0
	for id in collection.diamonds or {} do
		if Catalog.Index[id] ~= nil then
			diamonds += 1
		end
	end
	dropped += math.max(0, diamonds - Limits.SchemaMaxDiamonds)
	return dropped
end

-- ===== Décodage =====

local function clampInt(value: unknown, min: number, max: number, tally: Tally): number
	if value == nil then
		return min
	end
	if typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
		local result = math.clamp(math.floor(value), min, max)
		if result ~= value then
			tally.count += 1
		end
		return result
	end
	tally.count += 1
	return min
end

local function isCatalogId(value: unknown): boolean
	return typeof(value) == "string"
		and #value >= 1
		and #value <= Limits.CatalogIdMaxLength
		and string.match(value, "^%a[%w_]*$") ~= nil
end

-- Lecteur d'une sous-clé de bits ; valeur présente invalide : comptée, nil.
local function reader(value: unknown, tally: Tally): BitReader?
	if value == nil then
		return nil
	end
	local r = newReader(value)
	if r == nil then
		tally.count += 1
	end
	return r
end

-- Bits au-delà de l'ordre figé (profil écrit par une version plus récente) : comptés s'ils portent une valeur.
local function countTail(r: BitReader, width: number, tally: Tally)
	while bitsLeft(r) >= width do
		if read(r, width) ~= 0 then
			tally.count += 1
		end
	end
end

-- Objets possédés : bits `b` (ordre figé) + liste `o` (hors ordre, ou profil d'avant la v6 : migration).
function CollectionSave.DecodeOwned(raw: { [any]: any }, tally: Tally): { [string]: boolean }
	local owned: { [string]: boolean } = {}
	local count = 0
	local r = reader(raw.b, tally)
	if r then
		for _, id in Catalog.Order do
			if read(r, 1) == 1 then
				if count < Limits.SchemaMaxCosmetics then
					owned[id] = true
					count += 1
				else
					tally.count += 1
				end
			end
		end
		countTail(r, 1, tally)
	end
	local list = raw.o
	if list ~= nil and typeof(list) ~= "table" then
		tally.count += 1
		list = nil
	end
	local overflow = 0
	for _, id in ipairs(list or {}) do
		local inOrder = Catalog.Index[id] ~= nil
		if not isCatalogId(id) or owned[id] or count >= Limits.SchemaMaxCosmetics then
			tally.count += 1
		elseif inOrder then
			owned[id] = true -- migration : identifiant de l'ordre figé lu dans l'ancienne liste
			count += 1
		elseif overflow < Limits.SchemaMaxCollectionOverflow then
			owned[id] = true
			count += 1
			overflow += 1
		else
			tally.count += 1
		end
	end
	return owned
end

-- Champs v6 (étoiles, givré, diamants, sac, équipement, lanterne, clé, boule, boussole, easter eggs, carnet).
function CollectionSave.DecodeExtras(raw: { [any]: any }, owned: { [string]: boolean }, tally: Tally): V6Fields
	local fields = CollectionSave.Defaults()
	local order = Catalog.Order
	local stars = reader(raw.st, tally)
	if stars then
		for _, id in order do
			local value = read(stars, STAR_BITS)
			if value > 0 then
				if owned[id] then
					fields.stars[id] = value
				else
					tally.count += 1
				end
			end
		end
		countTail(stars, STAR_BITS, tally)
	end
	local frost = reader(raw.fr, tally)
	if frost then
		for _, id in order do
			if read(frost, 1) == 1 then
				if owned[id] then
					fields.frost[id] = true
				else
					tally.count += 1
				end
			end
		end
		countTail(frost, 1, tally)
	end
	local diamonds = reader(raw.dm, tally)
	if diamonds then
		local kept = 0
		while bitsLeft(diamonds) > 0 do
			local position = read(diamonds, INDEX_BITS)
			local serial = read(diamonds, SERIAL_BITS)
			local id = order[position]
			if position == 0 and serial == 0 then
				break -- fin (caractères nuls retirés au codage)
			elseif id == nil or not owned[id] or fields.diamonds[id] ~= nil or kept >= Limits.SchemaMaxDiamonds then
				tally.count += 1
			else
				fields.diamonds[id] = serial
				kept += 1
			end
		end
	end
	local function itemAt(position: number): string?
		local id = order[position]
		if id ~= nil and owned[id] then
			return id
		end
		return nil
	end
	local bag = reader(raw.bg, tally)
	if bag then
		local seen: { [string]: boolean } = {}
		for slot = 1, CollectionSave.BagSlotsMax do
			local position = read(bag, INDEX_BITS)
			if position ~= 0 then
				local id = itemAt(position)
				local entry = if id then Catalog.ById[id] else nil
				if id == nil or entry == nil or not Chest.BagCategories[entry.category] or seen[id] then
					tally.count += 1
				else
					fields.bag[slot] = id
					seen[id] = true
				end
			end
		end
		countTail(bag, INDEX_BITS, tally)
	end
	local equip = reader(raw.eq, tally)
	if equip then
		for _, slot in Chest.EquipSlotList do
			local position = read(equip, INDEX_BITS)
			if position ~= 0 then
				local id = itemAt(position)
				local entry = if id then Catalog.ById[id] else nil
				if id ~= nil and entry ~= nil and CollectionSave.Fits(entry, slot) then
					fields.equip[slot] = id
				else
					tally.count += 1
				end
			end
		end
		countTail(equip, INDEX_BITS, tally)
	end
	fields.lantern = clampInt(raw.ln, 0, LANTERN_MAX, tally)
	local key = raw.ky
	if typeof(key) == "table" then
		fields.key = {
			week = clampInt(key[1], 0, Limits.SchemaMaxDay, tally),
			summit = clampInt(key[2], 0, KEY_SUMMIT_MAX, tally),
			ice = clampInt(key[3], 0, KEY_ICE_MAX, tally),
		}
	elseif key ~= nil then
		tally.count += 1
	end
	fields.friendWeek = clampInt(raw.kf, 0, Limits.SchemaMaxDay, tally)
	fields.globeNext = clampInt(raw.gb, 0, TIME_MAX, tally)
	local compass = raw.bx
	if typeof(compass) == "table" then
		fields.compass = {
			week = clampInt(compass[1], 0, Limits.SchemaMaxDay, tally),
			bits = clampInt(compass[2], 0, COMPASS_BITS_MAX, tally),
		}
	elseif compass ~= nil then
		tally.count += 1
	end
	fields.eggs = clampInt(raw.ee, 0, EGGS_MAX, tally)
	fields.notebook = clampInt(raw.cn, 0, NOTEBOOK_MAX, tally)
	fields.history = CollectionSave.DecodeHistory(raw.hi, tally)
	-- v23 / v24 (catalogue v7).
	fields.auroraNext = clampInt(raw.au, 0, TIME_MAX, tally)
	local charges = raw.pc
	if typeof(charges) == "table" then
		for index, id in POTION_IDS do
			local n = clampInt((charges :: any)[index], 0, POTION_CHARGES_MAX, tally)
			if n > 0 then
				fields.potions[id] = n
			end
		end
	elseif charges ~= nil then
		tally.count += 1
	end
	local ends = raw.pa
	if typeof(ends) == "table" then
		local e = ends :: any
		fields.potionEnds = {
			cocoa1 = clampInt(e[1], 0, TIME_MAX, tally),
			cocoa2 = clampInt(e[2], 0, TIME_MAX, tally),
			speed = clampInt(e[3], 0, TIME_MAX, tally),
			poster = clampInt(e[4], 0, TIME_MAX, tally),
		}
	elseif ends ~= nil then
		tally.count += 1
	end
	local tip = raw.tp
	if typeof(tip) == "table" then
		fields.tip = {
			start = clampInt((tip :: any)[1], 0, TIME_MAX, tally),
			count = clampInt((tip :: any)[2], 0, TIP_COUNT_MAX, tally),
		}
	elseif tip ~= nil then
		tally.count += 1
	end
	fields.purpleSeen = clampInt(raw.vp, 0, PURPLE_SEEN_MAX, tally)
	local bonus = raw.cb
	if typeof(bonus) == "table" then
		local b = bonus :: any
		fields.chestBonus = {
			day = clampInt(b[1], 0, Limits.SchemaMaxDay, tally),
			moneyTenths = clampInt(b[2], 0, BONUS_MONEY_MAX, tally),
			couponLeft = clampInt(b[3], 0, BONUS_COUPON_MAX, tally),
			aurora = clampInt(b[4], 0, 1, tally),
		}
	elseif bonus ~= nil then
		tally.count += 1
	end
	-- `ms` (2026-12-11) : habillage choisi. Habillage inconnu, sans peinture ou non possédé : écarté et compté
	-- (automatique).
	local skinCode = raw.ms
	if skinCode ~= nil then
		local id: string? = nil
		if skinCode == 0 then
			id = Snowmobile.OriginSkin
		elseif typeof(skinCode) == "number" and skinCode == skinCode and math.floor(skinCode) == skinCode then
			local candidate = order[skinCode]
			if candidate ~= nil and owned[candidate] and Snowmobile.Skins[candidate] ~= nil then
				id = candidate
			end
		end
		if id ~= nil then
			fields.snowSkin = id
		else
			tally.count += 1
		end
	end
	return fields
end

-- Historique des coffres (v19) : entrées valides dans l'ordre, HistoryMax au plus ; entrée d'un genre, d'une place ou
-- d'une version inconnus : écartée et comptée. Fin : entrée entièrement nulle (caractères nuls retirés au codage).
function CollectionSave.DecodeHistory(value: unknown, tally: Tally): { HistoryEntry }
	local history: { HistoryEntry } = {}
	local r = reader(value, tally)
	if r == nil then
		return history
	end
	while bitsLeft(r) > 0 do
		local at = read(r, HISTORY_TIME_BITS)
		local kindIndex = read(r, HISTORY_KIND_BITS) + 1
		local position = read(r, INDEX_BITS)
		local variantCode = read(r, HISTORY_VARIANT_BITS)
		local serial = read(r, SERIAL_BITS)
		local duplicate = read(r, 1) == 1
		local secret = read(r, 1) == 1
		if at == 0 and position == 0 then
			break
		end
		local item = Catalog.Order[position]
		local kind = Chest.ChestKindList[kindIndex]
		local variant = VARIANTS[variantCode + 1]
		if item == nil or kind == nil or variant == nil or #history >= HISTORY_MAX then
			tally.count += 1
		else
			table.insert(history, {
				at = math.min(at, TIME_MAX),
				kind = kind,
				item = item,
				variant = variant,
				serial = serial,
				duplicate = duplicate,
				secret = secret,
			})
		end
	end
	return history
end

-- Un objet va-t-il dans cet emplacement d'équipement ? "Held" : objet à utiliser ; "Emote1".."Emote4" : émote ;
-- autres : même nom que la famille d'équipement de l'objet.
function CollectionSave.Fits(entry: Chest.CatalogItem, slot: string): boolean
	if slot == "Held" then
		return Chest.BagCategories[entry.category] == true
	end
	if string.match(slot, "^Emote%d$") ~= nil then
		return entry.equip == "Emote"
	end
	return entry.equip == slot
end

-- Nombre de places du sac (v7, COFFRES_V7 §9) : 4 ; +1 avec le pass « Plus de place » (`morePass`, U6, pas encore
-- vendu) ; +1 avec un objet équipé qui porte « BagSlot » (capacité ou avantage de glisse : train de luges ; deux ne se
-- cumulent pas). Plafond BagSlotsMax (6).
function CollectionSave.BagSize(equip: { [string]: string }, morePass: boolean?): number
	local extra = 0
	for _, id in equip do
		local entry = Catalog.ById[id]
		local capability = if entry then entry.capability else nil
		if capability and (capability.kind == "BagSlot" or table.find(capability.perks or {}, "BagSlot") ~= nil) then
			extra = 1
			break
		end
	end
	local size = CollectionSave.BagSlotsBase + extra + (if morePass == true then 1 else 0)
	return math.min(size, CollectionSave.BagSlotsMax)
end

CollectionSave.Limits = table.freeze({
	LanternMax = LANTERN_MAX,
	EggsMax = EGGS_MAX,
	NotebookMax = NOTEBOOK_MAX,
	CompassBitsMax = COMPASS_BITS_MAX,
	KeySummitMax = KEY_SUMMIT_MAX,
	KeyIceMax = KEY_ICE_MAX,
	DiamondChars = DIAMOND_CHARS,
	HistoryBits = HISTORY_BITS,
	HistoryKindBits = HISTORY_KIND_BITS, -- genres de coffre codables : 2 ^ HistoryKindBits (QA m7, testé)
	PotionChargesMax = POTION_CHARGES_MAX,
	PurpleSeenMax = PURPLE_SEEN_MAX,
	TipCountMax = TIP_COUNT_MAX,
	BonusMoneyMax = BONUS_MONEY_MAX,
	BonusCouponMax = BONUS_COUPON_MAX,
})

return table.freeze(CollectionSave)
