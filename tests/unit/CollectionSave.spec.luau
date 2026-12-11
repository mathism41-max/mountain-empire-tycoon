--!strict
-- CollectionSave.spec : format compact de la collection v6 (Utilities/CollectionSave ; ECONOMIE_BOUTIQUE_V2 §17.12, DEC-065) : bits sur l'ordre figé, aller-retour complet (étoiles, givré, diamants et numéros, sac, équipement, lanterne, clé, boule, boussole, easter eggs, carnet), migration de l'ancienne liste `o`, décodage défensif et cohérence prudente, taille. Le pire cas du profil entier est mesuré par SaveV8.spec. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

local function roundTrip(data: PlayerData.PlayerData): (PlayerData.PlayerData, { [string]: number })
	local encoded = PlayerData.Encode(data)
	local reread, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
	Nil(err)
	assert(reread, "profil relu")
	local fixed: { [string]: number } = {}
	for _, correction in corrections do
		local field = string.match(correction.field, "^[^%.]+") or correction.field
		fixed[field] = (fixed[field] or 0) + 1
	end
	return reread, fixed
end

local function count(set: { [string]: any }): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end

-- Égalité profonde (formes disque : chaînes, nombres, listes).
local function same(a: unknown, b: unknown): boolean
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	local ta, tb = a :: { [any]: any }, b :: { [any]: any }
	for key, value in ta do
		if not same(value, tb[key]) then
			return false
		end
	end
	for key in tb do
		if ta[key] == nil then
			return false
		end
	end
	return true
end

-- Relecture QA bonus des coffres (2026-12-11) : collection où CHAQUE champ v6 (CollectionSave.Defaults) a une valeur
-- valide DIFFÉRENTE de son défaut. Un nouveau champ v6 doit être ajouté ici (le test « règle de relecture » le réclame).
local function fullCollection(): any
	local c = AlphaSave.DefaultCollection() :: any
	for _, id in Catalog.Order do
		c.owned[id] = true
	end
	local first = Catalog.Order[1]
	c.stars = { [first] = 2 }
	c.frost = { [first] = true }
	c.diamonds = { [first] = 7 }
	local bag = table.create(CollectionSave.BagSlotsMax, "")
	for _, id in Catalog.Order do
		local entry = Catalog.ById[id]
		if entry and Chest.BagCategories[entry.category] == true then
			bag[1] = id
			break
		end
	end
	c.bag = bag
	local equip: { [string]: string } = {}
	for _, slot in Chest.EquipSlotList do
		for _, id in Catalog.Order do
			local entry = Catalog.ById[id]
			if entry and CollectionSave.Fits(entry, slot) then
				equip[slot] = id
				break
			end
		end
		if next(equip) ~= nil then
			break
		end
	end
	c.equip = equip
	c.lantern = 5
	c.key = { week = 100, summit = 2, ice = 1 }
	c.friendWeek = 100
	c.globeNext = NOW
	c.compass = { week = 100, bits = 3 }
	c.eggs = 3
	c.notebook = 5
	c.history = {
		{
			at = NOW,
			kind = Chest.ChestKindList[1],
			item = first,
			variant = "Frost",
			serial = 0,
			duplicate = false,
			secret = false,
		},
	}
	c.auroraNext = NOW
	c.potions = { [CollectionSave.PotionIds[1]] = 3 }
	c.potionEnds = { cocoa1 = NOW, cocoa2 = NOW + 1, speed = NOW + 2, poster = NOW + 3 }
	c.tip = { start = NOW, count = 2 }
	c.purpleSeen = 4
	c.chestBonus = { day = 20_833, moneyTenths = 30, couponLeft = 600, aurora = 1 }
	c.snowSkin = "SnowmobChrome" -- `ms` (2026-12-11) : possédé (tout l'ordre figé l'est ici)
	return c
end

return function(test: TestKit.TestFn)
	test("bits : aller-retour d'entiers de 1, 2, 12 et 24 bits ; zéros de fin retirés", function()
		for _, width in { 1, 2, 12, 24 } do
			local values: { number } = {}
			for index = 1, 40 do
				values[index] = (index * 7919) % (2 ^ width)
			end
			local packed = CollectionSave.PackInts(values, width)
			True(string.match(packed, "^[%w%-_]*$") ~= nil, "alphabet sûr pour JSON")
			local back = CollectionSave.UnpackInts(packed, width, #values)
			assert(back)
			for index, value in values do
				Equal(back[index], value, `largeur {width}, entrée {index}`)
			end
		end
		Equal(CollectionSave.PackInts({ 0, 0, 0 }, 12), "", "que des zéros : chaîne vide")
		Nil(CollectionSave.UnpackInts("ab!", 6, 1), "caractère hors alphabet refusé")
	end)

	test("profil neuf : collection v6 vide, aucune correction, quelques octets", function()
		local data = PlayerData.Default(NOW)
		local reread, fixed = roundTrip(data)
		Nil(fixed.collection)
		Equal(count(reread.collection.owned), 0)
		Equal(#reread.collection.bag, CollectionSave.BagSlotsMax)
		Equal(reread.collection.bag[1], "")
		local bytes = #HttpService:JSONEncode((PlayerData.Encode(data) :: any).collection)
		-- v7 : les champs au, pc, pa, tp, vp sont écrits même vides (CollectionSave.Encode), d'où 208 octets mesurés le
		-- 2026-12-09 (160 avant). Ce test garde un ordre de grandeur ; le vrai budget est contrôlé par SaveV8 et SaveV21.
		True(bytes < 240, `collection vide : {bytes} octets`)
	end)

	test(
		"aller-retour complet : possédés, étoiles, givré, diamants (n° en attente compris), sac, équipement",
		function()
			local data = PlayerData.Default(NOW)
			local c = data.collection
			for _, id in { "PalStoat", "SkisGoldLeaf", "LauncherPine", "GadgetCompass", "RideSledTrain", "EmoteWave" } do
				c.owned[id] = true
			end
			c.owned.SecretSnowGlobe = true
			c.owned.Exclusive_01 = true -- hors de l'ordre figé (liste `o`)
			c.stars.PalStoat = 3
			c.stars.SkisGoldLeaf = 1
			c.frost.SkisGoldLeaf = true
			c.diamonds.SkisGoldLeaf = 12
			c.diamonds.GadgetCompass = 0 -- « n° en attente »
			c.bag = { "LauncherPine", "", "GadgetCompass", "", "SecretSnowGlobe" }
			c.equip.Companion = "PalStoat"
			c.equip.Ride = "SkisGoldLeaf"
			c.equip.Emote2 = "EmoteWave"
			c.equip.Held = "LauncherPine"
			c.lantern = 2 + 4 * 5 -- étape 2, gravures 1 et 3
			c.key = { week = 2_976, summit = 3, ice = 1 }
			c.friendWeek = 2_975
			c.globeNext = NOW + 7_200
			c.compass = { week = 2_976, bits = 5 }
			c.eggs = 19
			c.notebook = 42
			local reread, fixed = roundTrip(data)
			Nil(fixed.collection, "aucune correction")
			local r = reread.collection
			Equal(count(r.owned), 8)
			True(r.owned.Exclusive_01 == true, "identifiant hors ordre gardé")
			Equal(r.stars.PalStoat, 3)
			Equal(r.stars.SkisGoldLeaf, 1)
			True(r.frost.SkisGoldLeaf == true)
			Equal(r.diamonds.SkisGoldLeaf, 12)
			Equal(r.diamonds.GadgetCompass, 0, "n° en attente gardé")
			Equal(#r.bag, CollectionSave.BagSlotsMax)
			Equal(
				table.concat(r.bag, ","),
				"LauncherPine,,GadgetCompass,,SecretSnowGlobe" .. string.rep(",", CollectionSave.BagSlotsMax - 5),
				"5 places écrites, les suivantes (6e depuis COFFRES_V7 §9) vides"
			)
			Equal(r.equip.Companion, "PalStoat")
			Equal(r.equip.Ride, "SkisGoldLeaf")
			Equal(r.equip.Emote2, "EmoteWave")
			Equal(r.equip.Held, "LauncherPine")
			Equal(r.lantern, 22)
			Equal(r.key.week, 2_976)
			Equal(r.key.summit, 3)
			Equal(r.key.ice, 1)
			Equal(r.friendWeek, 2_975)
			Equal(r.globeNext, NOW + 7_200)
			Equal(r.compass.bits, 5)
			Equal(r.eggs, 19)
			Equal(r.notebook, 42)
			Equal(CollectionSave.BagSize(r.equip), 4, "sans le train de luges : 4 places (v7)")
			r.equip.Ride = "RideSledTrain"
			Equal(CollectionSave.BagSize(r.equip), 5, "train de luges équipé (avantage BagSlot) : 5 places")
			Equal(CollectionSave.BagSize(r.equip, true), 6, "avec le pass : 6 places (BagSlotsMax)")
			Equal(CollectionSave.BagSize(r.equip, true), CollectionSave.BagSlotsMax)
		end
	)

	test("migration : l'ancienne liste `o` (schéma v8) passe en bits ; identifiants hors ordre gardés", function()
		local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		record.collection = { o = { "LampCrown", "PalFoxGold", "OldExclusive" }, a = {}, c = 2, s = 40, k = 0 }
		local data, err, _, corrections = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data)
		Equal(#corrections, 0, "migration sans correction")
		True(
			data.collection.owned.LampCrown and data.collection.owned.PalFoxGold and data.collection.owned.OldExclusive
		)
		local encoded = (PlayerData.Encode(data) :: any).collection
		Equal(#encoded.o, 1, "seul l'identifiant hors ordre reste en liste")
		Equal(encoded.o[1], "OldExclusive")
		True(#encoded.b > 0, "les autres sont en bits")
		Equal(data.collection.shards, 40)
	end)

	test(
		"décodage défensif : caractères invalides, places inconnues, incohérences écartées et comptées",
		function()
			local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
			local owned = AlphaSave.DefaultCollection()
			owned.owned.PalStoat = true
			owned.owned.ParasolStripe = true
			owned.owned.GadgetThermos = true
			local good = CollectionSave.Encode(owned :: any)
			-- Étoiles et givré sur des objets NON possédés, sac avec un décor, équipement dans le mauvais emplacement.
			local fake = AlphaSave.DefaultCollection()
			for _, id in Catalog.Order do
				fake.stars[id] = 2
				fake.frost[id] = true
			end
			fake.bag = { "ParasolStripe", "GadgetThermos", "", "", "" }
			fake.equip.Ride = "PalStoat" -- un compagnon n'est pas une glisse
			fake.equip.Companion = "PalStoat"
			local bad = CollectionSave.Encode(fake :: any)
			record.collection = {
				o = {},
				a = {},
				c = 0,
				s = 0,
				k = 0,
				b = good.b,
				st = bad.st,
				fr = bad.fr,
				dm = "!!", -- hors alphabet
				bg = bad.bg,
				eq = bad.eq,
				ln = 999,
				ky = { -1, 9, 3 },
				gb = 0 / 0,
				ee = "x",
			}
			local data, err, _, corrections = PlayerData.Migrate(record, NOW)
			Nil(err)
			assert(data)
			local c = data.collection
			Equal(count(c.stars), 3, "étoiles des seuls objets possédés")
			Equal(count(c.frost), 3, "givré des seuls objets possédés")
			Equal(count(c.diamonds), 0, "diamants illisibles écartés")
			Equal(c.bag[1], "", "un décor ne va pas dans le sac")
			Equal(c.bag[2], "GadgetThermos")
			Nil(c.equip.Ride, "compagnon refusé comme glisse")
			Equal(c.equip.Companion, "PalStoat")
			Equal(c.lantern, CollectionSave.Limits.LanternMax, "borné")
			Equal(c.key.week, 0)
			Equal(c.key.summit, CollectionSave.Limits.KeySummitMax)
			Equal(c.key.ice, CollectionSave.Limits.KeyIceMax)
			Equal(c.globeNext, 0, "NaN -> 0")
			Equal(c.eggs, 0)
			local collectionFixes = 0
			for _, correction in corrections do
				if string.sub(correction.field, 1, 10) == "collection" then
					collectionFixes += 1
				end
			end
			True(collectionFixes > 0, "corrections journalisées")
		end
	)

	test("plafonds : 16 identifiants hors ordre, SchemaMaxDiamonds diamants, 256 possédés au plus", function()
		local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		local list = {}
		for i = 1, Limits.SchemaMaxCollectionOverflow + 5 do
			table.insert(list, `Extra{i}`)
		end
		local many = AlphaSave.DefaultCollection()
		for index, id in Catalog.Order do
			many.owned[id] = true
			if index <= Limits.SchemaMaxDiamonds + 5 then
				many.diamonds[id] = index
			end
		end
		local packed = CollectionSave.Encode(many :: any)
		record.collection = { o = list, a = {}, c = 0, s = 0, k = 0, b = packed.b, dm = packed.dm }
		local data = PlayerData.Migrate(record, NOW)
		assert(data)
		Equal(count(data.collection.owned), #Catalog.Order + Limits.SchemaMaxCollectionOverflow)
		Equal(count(data.collection.diamonds), Limits.SchemaMaxDiamonds, "SchemaMaxDiamonds diamants au plus")
		True(Limits.SchemaMaxDiamonds + 5 <= #Catalog.Order, "le surplus de 5 diamants est bien construit")
		Equal(Limits.SchemaMaxCosmetics, 256)
		True(#Catalog.Order + Limits.SchemaMaxCollectionOverflow <= Limits.SchemaMaxCosmetics)
	end)

	-- Relecture QA bonus des coffres (2026-12-11, défaut corrigé par 90fb503) : AlphaSave recopie À LA MAIN les sous-clés
	-- de CollectionSave.Encode (AlphaSave.Encode) et les champs de CollectionSave.DecodeExtras (decodeCollection,
	-- DefaultCollection). Une clé oubliée d'un côté n'arrive jamais sur le disque ou n'en revient jamais (cas réel : `cb`).
	test(
		"règle de relecture : chaque sous-clé de CollectionSave.Encode va sur le disque et en revient (AlphaSave)",
		function()
			local defaults = CollectionSave.Defaults() :: any
			local sample = fullCollection()
			local alphaDefaults = AlphaSave.DefaultCollection() :: any
			-- Garde : l'échantillon couvre CHAQUE champ v6 avec une valeur différente du défaut (sinon une sous-clé facultative,
			-- comme `cb`, ne serait pas écrite et échapperait au test).
			for key, value in defaults do
				True(
					sample[key] ~= nil and not same(sample[key], value),
					`fullCollection : donner une valeur non par défaut au champ v6 « {key} »`
				)
				True(alphaDefaults[key] ~= nil, `AlphaSave.DefaultCollection oublie le champ v6 « {key} »`)
			end
			local compact = CollectionSave.Encode(sample)
			local fields = AlphaSave.Defaults()
			fields.collection = sample
			local encoded = AlphaSave.Encode(fields) :: any
			local disk = encoded.collection
			-- Écriture : chaque sous-clé produite par CollectionSave.Encode est recopiée telle quelle par AlphaSave.Encode.
			for key, value in compact do
				True(same(disk[key], value), `AlphaSave.Encode oublie ou change la sous-clé « {key} »`)
			end
			-- Et AlphaSave n'écrit que ses propres sous-clés (a, c, s, k) en plus.
			local own = { a = true, c = true, s = true, k = true }
			for key in disk do
				True(compact[key] ~= nil or own[key] == true, `sous-clé « {key} » inconnue de CollectionSave.Encode`)
			end
			-- Lecture : décodé puis recodé, chaque sous-clé revient identique (decodeCollection recopie chaque champ v6).
			local decoded, fixes = AlphaSave.Decode(encoded)
			for _, fix in fixes do
				True(fix.field ~= "collection", `{fix.fixed} correction(s) de la collection : échantillon invalide`)
			end
			local collection = decoded.collection :: any
			for key in defaults do
				True(collection[key] ~= nil, `decodeCollection oublie le champ v6 « {key} »`)
			end
			local again = CollectionSave.Encode(collection)
			for key, value in compact do
				True(same(again[key], value), `AlphaSave.Decode perd ou change la sous-clé « {key} »`)
			end
			True(compact.cb ~= nil, "l'échantillon écrit bien la sous-clé facultative cb")
			True(compact.ms ~= nil, "l'échantillon écrit bien la sous-clé facultative ms (habillage choisi)")
		end
	)
end
