--!strict
-- CatalogRemap.spec : migration du catalogue v6 -> v7 (COFFRES_V7 §11.2, schéma v23 / v24) : table de correspondance, collection codée (b, st, fr, dm, bg, eq, hi), objets retirés convertis en éclats, masque du carnaval retiré sans éclats, décors posés (`dk`), album, chaînes 21 -> 23 et 22 -> 24, idempotence, profil v7 mal étiqueté jamais reconverti. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local CatalogRemap = require(ReplicatedStorage.Shared.Utilities.CatalogRemap)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local Renown = require(ReplicatedStorage.Shared.Types.Renown)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

local function json(value: any): any
	return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

local function oldIndex(id: string): number
	local index = table.find(CatalogRemap.V6Order, id)
	assert(index, `{id} dans l'ordre v6`)
	return index
end

local function fieldsOf(corrections: { any }?): { [string]: number }
	local out: { [string]: number } = {}
	for _, c in corrections or {} do
		out[c.field] = (out[c.field] or 0) + 1
	end
	return out
end

-- Collection codée dans l'ordre v6 (forme disque d'un profil v21 / v22).
-- Possédés : BenchCastIron (gardé, 2 étoiles, givré, diamant n° 42), PalStoat (gardé), PinFlake (retiré, Commun, givré,
-- diamant n° 7), CapeAurora (retiré, Divine), LtdCarnivalMask (Limited retiré). Sac : GadgetThermos, PackGuide (retiré).
-- Équipement : Companion = PalStoat, Head = BeaniePompom (emplacement retiré). Historique : BenchCastIron puis PinFlake.
local function v6Collection(): { [string]: any }
	local n = #CatalogRemap.V6Order
	local owned = table.create(n, 0)
	local stars = table.create(n * 2, 0)
	local frost = table.create(n, 0)
	for _, id in { "BenchCastIron", "PalStoat", "PinFlake", "CapeAurora", "LtdCarnivalMask", "GadgetThermos" } do
		owned[oldIndex(id)] = 1
	end
	stars[(oldIndex("BenchCastIron") - 1) * 2 + 2] = 1 -- valeur 2
	frost[oldIndex("BenchCastIron")] = 1
	frost[oldIndex("PinFlake")] = 1
	local diamonds = {
		oldIndex("BenchCastIron"),
		42,
		oldIndex("PinFlake"),
		7,
	}
	local diamondBits: { number } = {}
	for i = 1, #diamonds, 2 do
		for bit = 0, 11 do
			table.insert(diamondBits, (diamonds[i] // 2 ^ bit) % 2)
		end
		for bit = 0, 23 do
			table.insert(diamondBits, (diamonds[i + 1] // 2 ^ bit) % 2)
		end
	end
	local bag = { oldIndex("GadgetThermos"), oldIndex("PackGuide"), 0, 0, 0 }
	local equip = table.create(#CatalogRemap.V6EquipSlots, 0)
	equip[table.find(CatalogRemap.V6EquipSlots, "Companion") :: number] = oldIndex("PalStoat")
	equip[table.find(CatalogRemap.V6EquipSlots, "Head") :: number] = oldIndex("BeaniePompom")
	local function historyEntry(at: number, place: number): { number }
		local bits: { number } = {}
		local function push(value: number, width: number)
			for bit = 0, width - 1 do
				table.insert(bits, (value // 2 ^ bit) % 2)
			end
		end
		push(at, 32)
		push(0, 2)
		push(place, 12)
		push(1, 2)
		push(5, 24)
		push(0, 1)
		push(0, 1)
		return bits
	end
	local history: { number } = {}
	for _, bit in historyEntry(NOW - 50, oldIndex("BenchCastIron")) do
		table.insert(history, bit)
	end
	for _, bit in historyEntry(NOW - 40, oldIndex("PinFlake")) do
		table.insert(history, bit)
	end
	return {
		b = CollectionSave.PackInts(owned, 1),
		o = {},
		st = CollectionSave.PackInts(stars, 1),
		fr = CollectionSave.PackInts(frost, 1),
		dm = CollectionSave.PackInts(diamondBits, 1),
		bg = CollectionSave.PackInts(bag, 12),
		eq = CollectionSave.PackInts(equip, 12),
		hi = CollectionSave.PackInts(history, 1),
		s = 100,
		n = n,
	}
end

-- Profil v21 réel type (forme disque) avec la collection v6 et des décors posés de l'ordre v6.
local function record21(): { [string]: any }
	local data = PlayerData.Default(NOW - 100)
	data.startingBalanceGranted = true
	data.cents = 55_500
	local encoded = json(PlayerData.Encode(data))
	encoded.schemaVersion = 21
	encoded.collection = v6Collection()
	encoded.dk = {
		Bench = CollectionSave.PackInts({
			1 + 1 * 2 + oldIndex("BenchCastIron") * 8, -- épinglé, base 1
			0 + 2 * 2 + oldIndex("PinFlake") * 8, -- objet retiré, base 2
		}, 18),
	}
	encoded.shop = { 0, 5, 256 + 1 } -- album : page 1 et bit 8 (« Tenues »)
	return encoded
end

return function(test: TestKit.TestFn)
	test("table v6 -> v7 : 113 places, 90 gardées, 23 retirées (dont le Limited), ordre v7 de 124 places", function()
		Equal(#CatalogRemap.V6Order, 113)
		-- 122 + SpyglassBrass (DEC-107 C) + SnowmobPioneer (DEC-120) + 25 objets et 3 Limited du lancement (DEC-156).
		Equal(#Catalog.Order, 152)
		local kept, removed = 0, 0
		for index, id in CatalogRemap.V6Order do
			local newIndex = CatalogRemap.V6ToV7(index)
			if newIndex ~= nil then
				kept += 1
				Equal(Catalog.Order[newIndex], id, `{id} suit sa nouvelle place`)
				Nil(CatalogRemap.RemovedRarity[id], `{id} n'est pas retiré`)
			else
				removed += 1
				True(CatalogRemap.RemovedRarity[id] ~= nil, `{id} retiré avec sa rareté`)
				Nil(Catalog.ById[id], `{id} absent du catalogue v7`)
			end
		end
		Equal(kept, 90)
		Equal(removed, 23)
		Nil(CatalogRemap.V6ToV7(0))
		Nil(CatalogRemap.V6ToV7(114))
		Equal(#CatalogRemap.V6EquipSlots, 17)
	end)

	test("collection : gardés à leur nouvelle place, retirés en éclats, sac et équipement nettoyés", function()
		local raw = v6Collection()
		local out, report = CatalogRemap.Collection(raw)
		Equal(report.removed, 3, "PinFlake, CapeAurora, LtdCarnivalMask")
		True(report.removedLimited, "masque du carnaval signalé")
		local expected = EconomyShop.CraftShards.Common
			+ EconomyShop.DuplicateShards.Common
			+ EconomyShop.Surprises.DiamondOwnedShards
			+ EconomyShop.CraftShards.Divine
		Equal(report.shards, expected, "éclats : atelier + givré + diamant (Commun), atelier (Divine), Limited : 0")
		Equal(out.s, 100 + expected)
		Equal(out.n, #Catalog.Order)
		-- Entrée originale jamais modifiée (copie).
		Equal(raw.n, 113)
		Equal(raw.s, 100)
		local owned = CollectionSave.UnpackInts(out.b, 1, #Catalog.Order) :: { number }
		Equal(owned[Catalog.Index.BenchCastIron], 1)
		Equal(owned[Catalog.Index.PalStoat], 1)
		Equal(owned[Catalog.Index.GadgetThermos], 1)
		local count = 0
		for _, bit in owned do
			count += bit
		end
		Equal(count, 3, "seuls les objets gardés")
		local stars = CollectionSave.UnpackInts(out.st, 2, #Catalog.Order) :: { number }
		Equal(stars[Catalog.Index.BenchCastIron], 2)
		local frost = CollectionSave.UnpackInts(out.fr, 1, #Catalog.Order) :: { number }
		Equal(frost[Catalog.Index.BenchCastIron], 1)
		local dm = CollectionSave.UnpackInts(out.dm, 1, 72) :: { number }
		local place, serial = 0, 0
		for bit = 0, 11 do
			place += dm[1 + bit] * 2 ^ bit
		end
		for bit = 0, 23 do
			serial += dm[13 + bit] * 2 ^ bit
		end
		Equal(place, Catalog.Index.BenchCastIron)
		Equal(serial, 42)
		local bag = CollectionSave.UnpackInts(out.bg, 12, CollectionSave.BagSlotsMax) :: { number }
		Equal(bag[1], Catalog.Index.GadgetThermos)
		Equal(bag[2], 0, "PackGuide retiré : place vidée")
		local equipValues = CollectionSave.UnpackInts(out.eq, 12, 32) :: { number }
		local companionSlot = table.find(CatalogRemap.V6EquipSlots, "Companion") :: number
		Equal(equipValues[companionSlot], Catalog.Index.PalStoat, "Companion reste le 1er emplacement")
		True(report.dropped >= 3, "sac, emplacement Head, diamant et historique d'objets retirés écartés")
	end)

	test("QA CV7-01 : un seul diamant à petit numéro et une seule entrée d'historique sont relus", function()
		local function bitsOf(values: { { number } }): { number }
			local bits: { number } = {}
			for _, pair in values do
				for bit = 0, pair[2] - 1 do
					table.insert(bits, (pair[1] // 2 ^ bit) % 2)
				end
			end
			return bits
		end
		local bench = oldIndex("BenchCastIron")
		local raw = v6Collection()
		raw.dm = CollectionSave.PackInts(bitsOf({ { bench, 12 }, { 1, 24 } }), 1)
		raw.hi = CollectionSave.PackInts(
			bitsOf({ { NOW - 50, 32 }, { 0, 2 }, { bench, 12 }, { 0, 2 }, { 0, 24 }, { 0, 1 }, { 0, 1 } }),
			1
		)
		True(#raw.dm * 6 < 36, "chaîne raccourcie par l'encodeur (cas du bogue)")
		local out = CatalogRemap.Collection(raw)
		local dm = CollectionSave.UnpackInts(out.dm, 1, 36) :: { number }
		local place, serial = 0, 0
		for bit = 0, 11 do
			place += dm[1 + bit] * 2 ^ bit
		end
		for bit = 0, 23 do
			serial += dm[13 + bit] * 2 ^ bit
		end
		Equal(place, Catalog.Index.BenchCastIron, "diamant gardé à sa nouvelle place")
		Equal(serial, 1, "numéro gardé")
		True(typeof(out.hi) == "string", "historique réécrit")
		local hi = CollectionSave.UnpackInts(out.hi, 1, 74) :: { number }
		local at, histPlace = 0, 0
		for bit = 0, 31 do
			at += hi[1 + bit] * 2 ^ bit
		end
		for bit = 0, 11 do
			histPlace += hi[35 + bit] * 2 ^ bit
		end
		Equal(at, NOW - 50, "entrée d'historique gardée")
		Equal(histPlace, Catalog.Index.BenchCastIron)
	end)

	test("QA m7 : objet retiré dans la liste `o` converti une seule fois, entrée retirée de `o`", function()
		local _, baseReport = CatalogRemap.Collection(v6Collection())
		local raw = v6Collection()
		-- PinChamois : seulement dans `o` (converti) ; PinFlake : aussi possédé par son bit (pas deux fois) ; un id
		-- inconnu et un id gardé restent dans `o`.
		raw.o = { "PinChamois", "PinFlake", "PinChamois", "SomethingElse", "BenchCastIron" }
		local out, report = CatalogRemap.Collection(raw)
		Equal(report.shards, baseReport.shards + EconomyShop.CraftShards.Common, "PinChamois converti une fois")
		Equal(report.removed, baseReport.removed + 1)
		Equal(#out.o, 2)
		Equal(out.o[1], "SomethingElse")
		Equal(out.o[2], "BenchCastIron")
		Equal(#raw.o, 5, "entrée jamais modifiée")
	end)

	test("décors posés (`dk`) : objet gardé déplacé, objet retiré -> 0, la base et l'épingle restent", function()
		local dk, cleared = CatalogRemap.Decor(record21().dk)
		assert(dk, "dk converti")
		Equal(cleared, 1)
		local values = CollectionSave.UnpackInts(dk.Bench, 18, 2) :: { number }
		Equal(values[1], 1 + 1 * 2 + Catalog.Index.BenchCastIron * 8)
		Equal(values[2], 2 * 2, "base 2 gardée, objet vidé")
		local none, zero = CatalogRemap.Decor("x")
		Nil(none)
		Equal(zero, 0)
	end)

	test("album : bit 8 (« Tenues » -> « Impacts ») effacé, achats du jour remis à 0", function()
		local shop = CatalogRemap.Shop({ 3, 5, 256 + 1 }) :: { any }
		Equal(shop[1], 3)
		Equal(shop[2], 0)
		Equal(shop[3], 1)
		Nil(CatalogRemap.Shop(nil))
	end)

	test(
		"migration 21 -> 23 : collection, décors et album convertis ; anomalies journalisées ; idempotente",
		function()
			Equal(PlayerData.CATALOG_SCHEMA_VERSION, 23)
			Equal(PlayerData.CATALOG_CURVE_B_SCHEMA_VERSION, 24)
			True(Renown.IsCurveB(24) and not Renown.IsCurveB(23))
			local data, err, _, corrections, from = PlayerData.MigrateTo(record21(), NOW, 23)
			Nil(err)
			assert(data, "v21 -> v23")
			Equal(from, 21)
			Equal(data.schemaVersion, 23)
			Equal(data.cents, 55_500, "argent inchangé")
			local fields = fieldsOf(corrections)
			Equal(fields.catalogV7, 1, "anomalie catalogV7")
			Equal(fields.removedLimited, 1, "anomalie removedLimited")
			True(data.collection.owned.BenchCastIron == true)
			Nil(data.collection.owned.PinFlake, "objet retiré absent")
			Equal(data.collection.stars.BenchCastIron, 2)
			Equal(data.collection.diamonds.BenchCastIron, 42)
			Equal(data.collection.equip.Companion, "PalStoat")
			Equal(data.collection.bag[1], "GadgetThermos")
			Equal(#data.collection.bag, CollectionSave.BagSlotsMax)
			Equal(#data.collection.history, 1, "entrée d'un objet retiré écartée")
			Equal(data.collection.history[1].item, "BenchCastIron")
			Equal(data.shop.album, 1, "bit 8 effacé")
			Equal(data.collection.purpleSeen, 0, "nouveaux champs : défauts")
			Nil((data :: any)._catalogV7, "champ transitoire jamais gardé")
			-- Idempotence : relire le profil v23 ne reconvertit rien et ne signale rien.
			local encoded = json(PlayerData.Encode(data))
			Nil(encoded._catalogV7, "jamais écrit")
			local again, againErr, _, againCorrections = PlayerData.MigrateTo(PlayerData.DeepCopy(encoded), NOW, 23)
			Nil(againErr)
			assert(again)
			Nil(fieldsOf(againCorrections).catalogV7)
			Equal(again.collection.shards, data.collection.shards, "éclats donnés une seule fois")
		end
	)

	test("migration 22 -> 24 et 21 -> 23 -> 24 : courbe B, copie rn.b avec la version d'avant (23)", function()
		local curveB, err, _, corrections, from = PlayerData.MigrateTo(record21(), NOW, 24)
		Nil(err)
		assert(curveB and curveB.rn, "v21 -> v24")
		Equal(from, 21)
		Equal(curveB.schemaVersion, 24)
		Equal((curveB.rn :: any).backup.version, 23)
		Equal(fieldsOf(corrections).catalogV7, 1)
		True(curveB.collection.owned.BenchCastIron == true)
		-- Un vrai v22 (courbe B déjà appliquée) : catalogue converti, argent jamais reconverti.
		local v22 = PlayerData.MigrateTo(record21(), NOW, 22)
		assert(v22, "v21 -> v22 (ancienne paire)")
		local v22Record = json(PlayerData.Encode(v22))
		v22Record.collection = v6Collection()
		local v24, err24, _, _, from24 = PlayerData.MigrateTo(v22Record, NOW, 24)
		Nil(err24)
		assert(v24, "v22 -> v24")
		Equal(from24, 22)
		Equal(v24.cents, v22.cents, "solde v22 gardé")
		True(v24.collection.owned.BenchCastIron == true)
	end)

	test("profil v7 mal étiqueté v21 (ordre écrit n = 122) : jamais reconverti", function()
		local current = PlayerData.Default(NOW - 100)
		current.collection.owned = { BenchCastIron = true }
		local encoded = json(PlayerData.Encode(current))
		Equal(encoded.collection.n, #Catalog.Order)
		encoded.schemaVersion = 21
		local data, err, _, corrections = PlayerData.MigrateTo(encoded, NOW, 23)
		Nil(err)
		assert(data)
		Nil(fieldsOf(corrections).catalogV7)
		True(data.collection.owned.BenchCastIron == true)
		local count = 0
		for _ in data.collection.owned do
			count += 1
		end
		Equal(count, 1)
	end)

	test("refus : une cible 21 / 22 ne lit jamais un profil v23 / v24", function()
		local current = json(PlayerData.Encode(PlayerData.Migrate(nil, NOW) :: any))
		Equal(current.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		for _, older in { 21, 22 } do
			local data, err = PlayerData.MigrateTo(PlayerData.DeepCopy(current), NOW, older)
			Nil(data, `cible {older}`)
			Equal(err, "NewerVersion")
		end
	end)
end
