--!strict
-- CatalogRemap : conversion PURE des sauvegardes de l'ordre figé v6 (113 places) vers l'ordre v7 (123 places depuis DEC-107 C, COFFRES_V7 §11 ; tableaux de #Catalog.Order places) : collection (b, st, fr, dm, bg, eq, hi, éclats), décors posés (`dk`) et album. Propriétaire : lead-luau-developer.
--
-- Appelé UNE fois par profil, par la migration v21 -> v23 / v22 -> v24 (Types/PlayerData). Un profil v23 / v24 est déjà
-- dans l'ordre v7 : ce module ne doit jamais lui être appliqué.
--
-- Règles (COFFRES_V7 §11.2) :
-- - Objet gardé : sa possession, ses étoiles, son givré, son diamant (numéro de série compris) et sa place dans le sac,
--   l'équipement, l'historique et les décors posés suivent sa NOUVELLE place.
-- - Objet retiré possédé (23 objets de DEC-100) : converti en éclats = coût de l'atelier de sa rareté (Commun 20,
--   Rare 100, Épique 240, Légendaire 600, Mythique 1 600, Divine 4 000) ; givré : + 1 doublon de sa rareté ; diamant :
--   + DiamondOwnedShards (1 000), numéro retiré ; étoiles : rien (leurs éclats ont déjà été donnés). Éclats bornés à
--   Limits.SchemaMaxShards. Masque du carnaval (Limited) : retiré SANS éclats, `removedLimited` signalé.
-- - Sac : un objet retiré est vidé ; le sac passe à 6 places. Équipement : emplacements de tenue retirés (Head, Neck,
--   Hands, Face, Back, Body, Feet). Historique : une entrée d'un objet retiré est écartée.
-- - `dk` : un objet retiré devient 0 (la BASE reste, l'emplacement n'est jamais vidé).
-- - Liste `o` (identifiants hors de l'ordre) : inchangée. Album : bit 8 (« Tenues » -> « Impacts ») effacé ; achats de la
--   vitrine du jour remis à 0 (composition des emplacements changée ; drapeau Shop éteint, aucun profil réel touché).
-- - Champ illisible : laissé tel quel (le décodage défensif de CollectionSave l'écartera et le comptera).
--
-- API :
--   CatalogRemap.V6Order: { string }                 -- ordre v6 figé (113 places), lecture seule
--   CatalogRemap.V6EquipSlots: { string }            -- emplacements d'équipement v6 (17), lecture seule
--   CatalogRemap.V6ToV7(oldIndex): number?           -- nouvelle place, nil si l'objet est retiré ou inconnu
--   CatalogRemap.Collection(raw): ({ [string]: any }, Report)  -- COPIE convertie du champ `collection` codé
--   CatalogRemap.Decor(dk): ({ [string]: any }?, number)        -- COPIE convertie de `dk`, objets retirés vidés
--   CatalogRemap.Shop(shop): { any }?                           -- COPIE de `shop` (bit 8 de l'album effacé)

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local CollectionSave = require(script.Parent.CollectionSave)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Limits = require(script.Parent.Parent.Config.Limits)

export type Report = {
	removed: number, -- objets retirés possédés, convertis
	shards: number, -- éclats ajoutés
	removedLimited: boolean, -- masque du carnaval trouvé (Limited, sans éclats)
	dropped: number, -- entrées écartées (sac, équipement, historique, diamants d'objets retirés)
}

-- ===== Ordre v6 (instantané de tests/unit/CatalogOrder.spec avant le 2026-12-09) =====
-- stylua: ignore
local V6_ORDER: { string } = table.freeze({
	"PalPtarmigan", "PalStoat", "BenchCastIron", "LampCrown",
	"PathLightLantern", "LightsGolden", "DeckchairPlaid", "ParasolStripe",
	"FlagGold", "ArchLantern", "SkiRackPainted", "FirRibbon",
	"RentalShutRed", "CafeAwnStripe", "RestoChalet", "InnGoldSign",
	"PinFlake", "PinChamois", "PinChairlift", "PinEdelweiss",
	"StickerPeak", "StickerGroomer", "StickerCocoa", "StickerHeart",
	"EmoteWave", "EmoteThumb", "EmoteRubHands", "TitleSunday",
	"TitleMarmot", "TitleCocoa", "PalMarmot", "PalMarmotBeanie",
	"RideSledWood", "RideSledRed", "BeaniePompom", "BeanieNordic",
	"BeanieEarflap", "ScarfStripe", "ScarfTartan", "MittensKnit",
	"MittensLeather", "GogglesRetro", "GogglesAmber", "TrailFlakes",
	"TrailBlueMist", "TrailStars", "DanceChamois", "DanceWaltz",
	"DanceJig", "GadgetThermos", "GadgetShovel", "SnowmanSkier",
	"SnowmanFamily", "BigFirWool", "PalOwlSnowy", "PalOwlLantern",
	"RideBoardPine", "RideBoardCarved", "HatFur", "PackGuide",
	"PackSnowshoe", "PackIceAxe", "SprayIce", "SprayStars",
	"EmoteCocoa", "EmoteSnowman", "GadgetCamera", "GadgetCowbell",
	"LauncherPine", "IglooLantern", "IglooForged", "BigFirLantern",
	"PalFoxGold", "SkisGoldLeaf", "SkisIvoryGold", "StatueChamois",
	"ClockAutomaton", "FirGoldStar", "Carousel", "CoatLoden",
	"HatTyrol", "FireGolden", "FireGoldComet", "EmoteGoldRain",
	"TitleKeeper", "GadgetSkyLantern", "HornGold", "LauncherGold",
	"PalChamoisEmber", "RideDogSled", "Montgolfiere", "BrazierSummit",
	"ForgeEmber", "SnowWheel", "CrownRockCrystal", "BootsEmber",
	"LandEmber", "GadgetTorch", "GadgetCompass", "LauncherEmber",
	"PalAuroraSpirit", "SnowmobileAurora", "AuroraSpire", "CapeAurora",
	"GadgetAuroraWand", "LauncherAurora", "LtdNoelLauncher", "LtdNoelSleigh",
	"LtdCarnivalMask", "LtdCarnivalFloat", "SecretLantern", "SecretSnowGlobe",
	"SecretIceKey",
})

-- Raretés des 23 objets retirés (ils ne sont plus dans Config/Catalog).
local REMOVED_RARITY: { [string]: string } = table.freeze({
	PinFlake = "Common",
	PinChamois = "Common",
	PinChairlift = "Common",
	PinEdelweiss = "Common",
	BeaniePompom = "Rare",
	BeanieNordic = "Rare",
	BeanieEarflap = "Rare",
	ScarfStripe = "Rare",
	ScarfTartan = "Rare",
	MittensKnit = "Rare",
	MittensLeather = "Rare",
	GogglesRetro = "Rare",
	GogglesAmber = "Rare",
	HatFur = "Epic",
	PackGuide = "Epic",
	PackSnowshoe = "Epic",
	PackIceAxe = "Epic",
	CoatLoden = "Legendary",
	HatTyrol = "Legendary",
	CrownRockCrystal = "Mythic",
	BootsEmber = "Mythic",
	CapeAurora = "Divine",
	LtdCarnivalMask = "Limited",
})

local V6_EQUIP_SLOTS: { string } = table.freeze({
	"Companion",
	"Ride",
	"Held",
	"Title",
	"Emote1",
	"Emote2",
	"Emote3",
	"Emote4",
	"Head",
	"Neck",
	"Hands",
	"Face",
	"Back",
	"Body",
	"Feet",
	"Effect",
	"Badge",
})

local V6_BAG_SLOTS = 5
local INDEX_BITS = 12
local SERIAL_BITS = 24
local STAR_BITS = 2
local HISTORY_BITS = 74
local DECOR_ENTRY_BITS = 18
local ALBUM_OUTFIT_BIT = 256 -- bit 8

-- Ancienne place -> nouvelle place (nil : retiré).
local MAP: { [number]: number } = {}
for oldIndex, id in V6_ORDER do
	local newIndex = Catalog.Index[id]
	if newIndex ~= nil then
		MAP[oldIndex] = newIndex
	end
end
table.freeze(MAP)

local CatalogRemap = {}

CatalogRemap.V6Order = V6_ORDER
CatalogRemap.V6EquipSlots = V6_EQUIP_SLOTS
CatalogRemap.RemovedRarity = REMOVED_RARITY

function CatalogRemap.V6ToV7(oldIndex: number): number?
	return MAP[oldIndex]
end

-- ===== Bits (forme disque de CollectionSave : alphabet base 64, poids faible d'abord) =====

-- Tous les bits d'une chaîne (nil si la valeur n'est pas une chaîne de l'alphabet).
local function bitsOf(value: unknown): { number }?
	if typeof(value) ~= "string" then
		return nil
	end
	return CollectionSave.UnpackInts(value, 1, #value * 6)
end

local function field(bits: { number }, start: number, width: number): number
	local result = 0
	for bit = 0, width - 1 do
		if bits[start + bit] == 1 then
			result += 2 ^ bit
		end
	end
	return result
end

local function push(out: { number }, value: number, width: number)
	local v = value
	for _ = 1, width do
		table.insert(out, v % 2)
		v = v // 2
	end
end

local function pack(bits: { number }): string
	return CollectionSave.PackInts(bits, 1)
end

local function rarityOf(id: string): string?
	local entry = Catalog.ById[id]
	return if entry then entry.rarity else REMOVED_RARITY[id]
end

-- ===== Collection =====

function CatalogRemap.Collection(raw: { [string]: any }): ({ [string]: any }, Report)
	local out = table.clone(raw)
	local report: Report = { removed = 0, shards = 0, removedLimited = false, dropped = 0 }
	local surprises = EconomyShop.Surprises
	-- Possédés, étoiles, givré (largeur 1, 2, 1 par place).
	local owned = bitsOf(raw.b)
	local stars = bitsOf(raw.st)
	local frost = bitsOf(raw.fr)
	local diamonds: { [number]: number } = {} -- ancienne place -> numéro de série
	local dm = bitsOf(raw.dm)
	if dm ~= nil then
		local pos = 1
		-- QA CV7-01 : CollectionSave retire les caractères nuls de fin ; une entrée de fin plus courte se lit avec des 0
		-- (field lit 0 au-delà de la fin), comme le décodeur. L'entrée toute nulle de fin arrête la boucle.
		while pos <= #dm do
			local place = field(dm, pos, INDEX_BITS)
			local serial = field(dm, pos + INDEX_BITS, SERIAL_BITS)
			pos += INDEX_BITS + SERIAL_BITS
			if place == 0 and serial == 0 then
				break
			end
			diamonds[place] = serial
		end
	end
	local newOwned: { number } = table.create(#Catalog.Order, 0)
	local newStars: { number } = table.create(#Catalog.Order * STAR_BITS, 0)
	local newFrost: { number } = table.create(#Catalog.Order, 0)
	local shards = 0
	for oldIndex, id in V6_ORDER do
		local has = owned ~= nil and owned[oldIndex] == 1
		local starValue = if stars then field(stars, (oldIndex - 1) * STAR_BITS + 1, STAR_BITS) else 0
		local isFrost = frost ~= nil and frost[oldIndex] == 1
		local newIndex = MAP[oldIndex]
		if newIndex ~= nil then
			if has then
				newOwned[newIndex] = 1
			end
			if starValue > 0 then
				newStars[(newIndex - 1) * STAR_BITS + 1] = starValue % 2
				newStars[(newIndex - 1) * STAR_BITS + 2] = starValue // 2
			end
			if isFrost then
				newFrost[newIndex] = 1
			end
		elseif has then
			local rarity = REMOVED_RARITY[id]
			report.removed += 1
			if rarity == "Limited" then
				report.removedLimited = true
			elseif rarity ~= nil then
				shards += (EconomyShop.CraftShards :: any)[rarity] or 0
				if isFrost then
					shards += (EconomyShop.DuplicateShards :: any)[rarity] or 0
				end
				if diamonds[oldIndex] ~= nil then
					shards += surprises.DiamondOwnedShards
				end
			end
		end
	end
	-- QA m7 : objet retiré présent dans la liste `o` (très vieux profil, hors ordre) : converti comme un objet retiré
	-- possédé (éclats de l'atelier, Limited sans éclats), une seule fois même s'il est aussi possédé par son bit ; retiré
	-- de `o`. Les autres entrées de `o` restent telles quelles (§11.2).
	if typeof(raw.o) == "table" then
		local kept: { any } = {}
		local seen: { [string]: boolean } = {}
		for _, id in ipairs(raw.o) do
			local rarity = if typeof(id) == "string" then REMOVED_RARITY[id] else nil
			if rarity == nil then
				table.insert(kept, id)
				continue
			end
			report.dropped += 1
			local oldIndex = table.find(V6_ORDER, id)
			local viaBit = oldIndex ~= nil and owned ~= nil and owned[oldIndex] == 1
			if viaBit or seen[id] then
				continue
			end
			seen[id] = true
			report.removed += 1
			if rarity == "Limited" then
				report.removedLimited = true
			else
				shards += (EconomyShop.CraftShards :: any)[rarity] or 0
			end
		end
		out.o = kept
	end
	if owned ~= nil then
		out.b = pack(newOwned)
	end
	if stars ~= nil then
		out.st = pack(newStars)
	end
	if frost ~= nil then
		out.fr = pack(newFrost)
	end
	-- Diamants : dans l'ordre v7 (sauvegardes comparables), objets retirés écartés.
	if dm ~= nil then
		local byNew: { [number]: number } = {}
		for oldIndex, serial in diamonds do
			local newIndex = MAP[oldIndex]
			if newIndex ~= nil then
				byNew[newIndex] = serial
			else
				report.dropped += 1
			end
		end
		local bits: { number } = {}
		for newIndex = 1, #Catalog.Order do
			local serial = byNew[newIndex]
			if serial ~= nil then
				push(bits, newIndex, INDEX_BITS)
				push(bits, serial, SERIAL_BITS)
			end
		end
		out.dm = pack(bits)
	end
	-- Sac : 5 places v6 -> 6 places v7.
	local bag = bitsOf(raw.bg)
	if bag ~= nil then
		local bits: { number } = {}
		for slot = 1, CollectionSave.BagSlotsMax do
			local place = if slot <= V6_BAG_SLOTS then field(bag, (slot - 1) * INDEX_BITS + 1, INDEX_BITS) else 0
			local newIndex = if place > 0 then MAP[place] else nil
			if place > 0 and newIndex == nil then
				report.dropped += 1
			end
			push(bits, newIndex or 0, INDEX_BITS)
		end
		out.bg = pack(bits)
	end
	-- Équipement : par NOM d'emplacement (liste v6 -> liste v7).
	local equip = bitsOf(raw.eq)
	if equip ~= nil then
		local byName: { [string]: number } = {}
		for slotIndex, name in V6_EQUIP_SLOTS do
			local place = field(equip, (slotIndex - 1) * INDEX_BITS + 1, INDEX_BITS)
			if place > 0 then
				local newIndex = MAP[place]
				if newIndex ~= nil and table.find(Chest.EquipSlotList, name) ~= nil then
					byName[name] = newIndex
				else
					report.dropped += 1
				end
			end
		end
		local bits: { number } = {}
		for _, name in Chest.EquipSlotList do
			push(bits, byName[name] or 0, INDEX_BITS)
		end
		out.eq = pack(bits)
	end
	-- Historique : place remappée, entrées d'objets retirés écartées.
	local history = bitsOf(raw.hi)
	if history ~= nil then
		local bits: { number } = {}
		local pos = 1
		-- QA CV7-01 : même règle que pour les diamants (dernière entrée raccourcie par CollectionSave).
		while pos <= #history do
			local at = field(history, pos, 32)
			local kind = field(history, pos + 32, 2)
			local place = field(history, pos + 34, INDEX_BITS)
			local variant = field(history, pos + 46, 2)
			local serial = field(history, pos + 48, SERIAL_BITS)
			local dup = field(history, pos + 72, 1)
			local secret = field(history, pos + 73, 1)
			pos += HISTORY_BITS
			if at == 0 and place == 0 then
				break
			end
			local newIndex = MAP[place]
			if newIndex == nil then
				report.dropped += 1
			else
				push(bits, at, 32)
				push(bits, kind, 2)
				push(bits, newIndex, INDEX_BITS)
				push(bits, variant, 2)
				push(bits, serial, SERIAL_BITS)
				push(bits, dup, 1)
				push(bits, secret, 1)
			end
		end
		out.hi = pack(bits)
	end
	-- Éclats (s) : bornés au format.
	if shards > 0 then
		local current = raw.s
		local base = if typeof(current) == "number"
				and current == current
				and current >= 0
			then math.floor(current)
			else 0
		local total = math.min(base + shards, Limits.SchemaMaxShards)
		report.shards = total - math.min(base, Limits.SchemaMaxShards)
		out.s = total
	end
	-- Longueur de l'ordre de ce serveur (le profil est maintenant dans l'ordre v7).
	out.n = #Catalog.Order
	return out, report
end

-- ===== Décors posés (`dk`, StationModelSave) : objet retiré -> 0, la base reste =====

function CatalogRemap.Decor(dk: unknown): ({ [string]: any }?, number)
	if typeof(dk) ~= "table" then
		return nil, 0
	end
	local out: { [string]: any } = {}
	local cleared = 0
	for key, text in dk :: { [any]: any } do
		if typeof(text) ~= "string" then
			out[key] = text
			continue
		end
		local count = math.ceil(#text * 6 / DECOR_ENTRY_BITS)
		local values = CollectionSave.UnpackInts(text, DECOR_ENTRY_BITS, count)
		if values == nil then
			out[key] = text -- illisible : le décodage l'écartera
			continue
		end
		local changed: { number } = {}
		for index, value in values do
			local object = value // 8
			local low = value % 8
			if object > 0 then
				local newIndex = MAP[object]
				if newIndex == nil then
					cleared += 1
				end
				changed[index] = low + (newIndex or 0) * 8
			else
				changed[index] = value
			end
		end
		out[key] = CollectionSave.PackInts(changed, DECOR_ENTRY_BITS)
	end
	return out, cleared
end

-- ===== Album et vitrine (`shop` = { jour, achats, album }) =====

function CatalogRemap.Shop(shop: unknown): { any }?
	if typeof(shop) ~= "table" then
		return nil
	end
	local out = table.clone(shop :: { any })
	local album = out[3]
	if typeof(album) == "number" and album == album and album >= 0 and album < 2 ^ 31 then
		out[3] = bit32.band(math.floor(album), bit32.bnot(ALBUM_OUTFIT_BIT))
	end
	if typeof(out[2]) == "number" then
		out[2] = 0
	end
	return out
end

-- Rareté d'un identifiant gardé ou retiré (diagnostic, tests).
CatalogRemap.RarityOf = rarityOf

return table.freeze(CatalogRemap)
