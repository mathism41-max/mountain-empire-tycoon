--!strict
-- SaveV8.spec : tests du schéma de sauvegarde v8 (alpha, lot 1) : migration v7 -> v8 sans perte (profil v7 réel type, profil vide), garde contre la re-migration, défauts, plafonds par champ, aller-retour, taille au pire cas < 16 Ko. Propriétaire : lead-luau-developer.
-- Références : DEC-035 (schéma v8), docs/design/PHASE4_ALPHA_SPEC.md §9 R7, docs/TechnicalArchitecture.md §8 quindecies.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AfterChaletRules = require(ReplicatedStorage.Shared.Utilities.AfterChaletRules)
local Alpha = require(ReplicatedStorage.Shared.Types.Alpha)
local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local HeritageTypes = require(ReplicatedStorage.Shared.Types.Heritage)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local LiveSave = require(ReplicatedStorage.Shared.Utilities.LiveSave)
local Monetization = require(ReplicatedStorage.Shared.Config.Monetization)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local RobuxShopRules = require(ReplicatedStorage.Shared.Utilities.RobuxShopRules)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local Snowmobile = require(ReplicatedStorage.Shared.Config.Snowmobile)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local StoryRules = require(ReplicatedStorage.Shared.Utilities.StoryRules)
local SummitRules = require(ReplicatedStorage.Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local UpgradeRules = require(ReplicatedStorage.Shared.Utilities.UpgradeRules)
local StationModelRules = require(ReplicatedStorage.Shared.Utilities.StationModelRules)
local SteveLegacy = require(ReplicatedStorage.Shared.Config.SteveLegacy)
local V1Save = require(ReplicatedStorage.Shared.Utilities.V1Save)
local VillageLevelRules = require(ReplicatedStorage.Shared.Utilities.VillageLevelRules)
local VillageRules = require(ReplicatedStorage.Shared.Utilities.VillageRules)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local BUDGET_BYTES = 24 * 1024 -- DEC-065

-- Égalité profonde (tables sans cycle) ; renvoie le chemin de la première différence.
local function diff(a: unknown, b: unknown, path: string): string?
	if typeof(a) ~= typeof(b) then
		return `{path} : type {typeof(a)} ~= {typeof(b)}`
	end
	if typeof(a) ~= "table" then
		return if a == b then nil else `{path} : {tostring(a)} ~= {tostring(b)}`
	end
	local ta, tb = a :: { [any]: any }, b :: { [any]: any }
	for key, value in ta do
		local found = diff(value, tb[key], `{path}.{tostring(key)}`)
		if found then
			return found
		end
	end
	for key in tb do
		if ta[key] == nil then
			return `{path}.{tostring(key)} : absent à gauche`
		end
	end
	return nil
end

local function SameDeep(a: unknown, b: unknown, label: string)
	local found = diff(a, b, label)
	if found then
		error(found, 2)
	end
end

-- Station d'un joueur avancé de la phase 3 : café réparé de la buvette, sapin coloré et tourné, piste avec neige,
-- téléski niv. 2 coloré.
local function v7Station(): Station.StationData
	return {
		nextId = 6,
		buildings = {
			{
				id = 1,
				kind = "Rental",
				x = -60,
				z = -150,
				rot = 2,
				level = 2,
				paid = 30_000,
				gifted = false,
				colors = { 1, 2, 3 },
				fineRot = 5,
			},
			{
				id = 2,
				kind = "Cafe",
				x = 150,
				z = -175,
				rot = 0,
				level = 1,
				paid = 10_000,
				gifted = false,
				colors = { 0, 0, 0 },
				fineRot = 0,
			},
			{
				id = 5,
				kind = "Tree",
				x = 10.5,
				z = -120,
				rot = 23,
				level = 1,
				paid = 0,
				gifted = true,
				colors = { 0, 0, 0 },
				fineRot = 14,
			},
		},
		slopes = {
			{
				id = 3,
				width = 40,
				paid = 7_160,
				points = { Vector2.new(45, 750), Vector2.new(60.5, 400), Vector2.new(45, 40) },
				snow = { 100, 99.5, 80, 60, 20.5, 0 },
			},
		},
		lifts = {
			{
				id = 4,
				kind = "TBar",
				bottom = Vector2.new(170, 40),
				top = Vector2.new(170, 750),
				level = 2,
				paid = 25_000,
				colors = { 4, 5, 6 },
			},
		},
	}
end

-- Profil v7 tel qu'écrit sur disque par la version de la phase 3 (vestiges et histoire).
local function v7Record(): { [string]: any }
	return {
		schemaVersion = 7,
		cents = 123_456,
		startingBalanceGranted = true,
		station = StationCodec.Encode(v7Station()),
		stats = {
			totalEarned = 250_000,
			totalSpent = 140_000,
			playTimeSeconds = 5_400,
			sessionCount = 6,
			skiersWelcomed = 420,
			chocolatesServed = 230,
			customerEarned = 210_000,
			bonusEarned = 40_000,
			openSeconds = 3_900,
		},
		objectivesCompleted = {
			TraceSlope = NOW - 5_000,
			OpenStation = NOW - 4_900,
			BuildRental = NOW - 4_800,
			BuildCafe = NOW - 4_700,
			Star1 = NOW - 4_000,
			UpgradeLift = NOW - 3_000,
			Welcome100Skiers = NOW - 100,
		},
		reputation = 88.25,
		stars = 3,
		giftsPending = 1,
		settings = SettingsRules.Encode(SettingsRules.Defaults()),
		cinematicsSeen = { Arrival = NOW - 5_000 },
		landmarkGifts = { WelcomeArch = NOW - 300 },
		heritage = { Fence = HeritageTypes.CLEARED, Buvette = 2 },
		story = StoryRules.Encode({
			done = { Ch01M1 = NOW - 4_000, Ch01M2 = NOW - 3_000 },
			finds = {
				Ch01M1 = { cents = 450, souvenir = 0, at = NOW - 4_000 },
				Ch01M2 = { cents = 0, souvenir = 1, at = NOW - 3_000 },
			},
			pity = 1,
			souvenirs = 1,
			gains = {},
			waits = {},
		}),
		createdAt = NOW - 10_000,
		lastSavedAt = NOW - 60,
		lastLogoutAt = NOW - 60,
		processedPurchases = {},
	}
end

local function assertAlphaDefaults(data: PlayerData.PlayerData)
	SameDeep(
		AlphaSave.Encode(data),
		AlphaSave.Encode(AlphaSave.Defaults()),
		"champs v8 = défauts (aucun gain rétroactif)"
	)
	Equal(data.away.departedAt, 0, "aucun gain hors ligne au premier chargement de l'alpha")
	Equal(data.returnReward.anchorAt, 0, "repère de retour posé au premier chargement (lot 4)")
	Equal(data.collection.chests, 0)
	Equal(data.chalet.ownedAt, 0)
	Equal(data.chalet.spawn, "Base")
	Equal(data.guide.best, 0)
end

-- Champs v8 remplis (valeurs valides) pour l'aller-retour.
local function richAlpha(data: PlayerData.PlayerData)
	data.domain = { nightLightsPaid = 30_000, lastDawnPaid = 1_500_000 }
	data.staff = { SnowGroomer = { grade = 3, hired = true }, Waiter = { grade = 2, hired = false } }
	data.away = { departedAt = NOW - 3_600, refCents = 12_345, roles = 2, wasOpen = true, teleport = false }
	data.returnReward = { anchorAt = NOW - 50_000, unseen = 2 }
	local collection = AlphaSave.DefaultCollection()
	collection.owned = { FirLights = true, BenchCarved = true, LampLantern = true }
	collection.applied = { { objectId = 5, variant = "FirLights" } }
	collection.chests = 4
	collection.shards = 135
	collection.coopDay = 20_833
	data.collection = collection
	data.chalet = {
		ownedAt = NOW - 2_000,
		paid = 240_000,
		spawn = "Chalet",
		nextId = 3,
		items = {
			{ id = 1, item = "Sofa", x = 1.5, y = 0, z = -2, rot = 6, paid = 12_000, variant = "" },
			{ id = 2, item = "Lantern", x = -3, y = 8.5, z = 4, rot = 0, paid = 5_000, variant = "LampLantern" },
		},
		stored = { { kind = "Bench", paid = 1_500, gifted = false, variant = "BenchCarved", colors = { 1, 0, 2 } } },
	}
	data.discoveries = { OldBell = NOW - 700, FrozenSled = NOW - 600 }
	data.guide = { flakes = 3, best = 4, nextVisitIn = 1_200, boostLeft = 900, boostPct = 10 }
	data.social = { likesReceived = 7, likesGiven = { u123456 = 20_833, u98765 = 20_832 } }
end

-- DEC-064 (REEQUILIBRAGE_AMELIORATIONS §3, « point à vérifier ») : champs de la refonte (schéma v9) remplis au pire
-- cas de JEU, lus dans la Config (ils suivent ses changements) : 43 boutons faits, 3 employés à toutes leurs pastilles,
-- toutes les lignes d'amélioration pleines (+ ligne « Look » à 2 sur chaque cible d'apparence), 128 compétences,
-- maîtrise des 8 branches, records (copies de chaque genre, pastilles au rang 1 : un seul téléski, télésiège, location
-- et buvette à la fois, niveaux, beauté, recettes), boosts et cadeau du jour au plafond. Identifiants d'objets à 6
-- chiffres comme le reste du pire cas (bâtiments 100 001+, remontées 300 001+).
local function fillRefonteWorst(data: PlayerData.PlayerData)
	local config = EconomyProgression
	local pads: { [string]: number } = {}
	for _, pad in config.Pads do
		pads[pad.id] = NOW
	end
	-- DEC-107 G : drapeau de l'entonnoir au maximum (clé `af`, ~10 octets) compris dans le pire cas.
	-- U1 : moments uniques au maximum (clé `mo`) compris aussi.
	data.onboarding = { phase = "FreeBuild", pads = pads, servedByHand = 2 ^ 31 - 1, funnel = 2 ^ 14 - 1, moments = 3 }
	local crew: { [string]: any } = {}
	local stepRecords: { [string]: number } = {}
	for post, spec in config.Staff do
		local paid = spec.HireCost
		local traitLists: { [string]: { number } } =
			{ Speed = spec.SpeedSteps, Kindness = spec.KindnessSteps, Extra = spec.ExtraSteps }
		for trait, list in traitLists do
			for _, price in list do
				paid += price
			end
			stepRecords[`Crew#{post}/{trait}`] = #list
		end
		crew[post] = {
			hired = true,
			paid = paid,
			traits = { Speed = #spec.SpeedSteps, Kindness = #spec.KindnessSteps, Extra = #spec.ExtraSteps },
		}
	end
	data.crew = crew
	local upgrades: { [string]: { [string]: number } } = {}
	local nextObject = 300_100
	local keyOfKind: { [string]: string } = {}
	local objectKeyOfKind: { [string]: string } = {}
	local function keyFor(kind: string): string
		local key = keyOfKind[kind]
		if key == nil then
			if UpgradeRules.FixtureIds[kind] ~= nil then
				key = kind
			else
				nextObject += 1
				key = `o{nextObject}`
			end
			keyOfKind[kind] = key
		end
		return key :: string
	end
	-- DEC-085 : un objet de station dont le genre est AUSSI une installation fixe (garage "Groomer" : apparence sous
	-- "o<id>", pastilles de la dameuse sous "Groomer") a sa propre clé d'objet : les deux clés existent au pire cas.
	local function objectKeyFor(kind: string): string
		if UpgradeRules.FixtureIds[kind] == nil then
			return keyFor(kind)
		end
		local key = objectKeyOfKind[kind]
		if key == nil then
			nextObject += 1
			key = `o{nextObject}`
			objectKeyOfKind[kind] = key
		end
		return key :: string
	end
	local levelRecords: { [string]: number } = {}
	for kind, target in config.Upgrades do
		local lines = upgrades[keyFor(kind)] or {}
		for _, line in target.lines do
			lines[line.id] = #line.steps
			stepRecords[`{kind}#1/{line.id}`] = #line.steps
		end
		upgrades[keyFor(kind)] = lines
		local top = 1
		for _, level in target.levels do
			top = math.max(top, level.level)
		end
		if top > 1 then
			levelRecords[`{kind}#1`] = top - 1
		end
	end
	for _, look in config.Looks.Targets do
		local kinds = look.kinds
		local key = if look.scope == "Genre"
			then look.id
			elseif look.scope == "Object" then objectKeyFor(if kinds then kinds[1] else look.id)
			else keyFor(if kinds then kinds[1] else look.id)
		local lines = upgrades[key] or {}
		lines.Look = #look.steps
		upgrades[key] = lines
		stepRecords[`{look.id}#1/Look`] = #look.steps
	end
	data.upgrades = upgrades
	local skills: { [string]: number } = {}
	for _, node in config.Tree.Nodes do
		skills[node.id] = 1
	end
	local mastery: { [string]: number } = {}
	for branch in config.Tree.BranchOpenLevel do
		mastery[branch] = 100
	end
	local copies: { [string]: number } = { Slope = 3, Summit = SummitRules.BlockCount, TBar = 1, Chair = 1 }
	for kind, spec in Buildings.Specs do
		if spec.category ~= "Decor" and spec.category ~= "Landmark" then
			copies[kind] = config.Xp.MaxCopiesPerType
		end
	end
	for post in config.Staff do
		copies[`Crew#{post}`] = 1
	end
	data.progress = {
		level = 150,
		xp = 99_999,
		xpTotal = 99_999_999,
		pointsBonus = 99,
		skills = skills,
		mastery = mastery,
		records = {
			copies = copies,
			steps = stepRecords,
			levels = levelRecords,
			beauty = { Base = 100, Rental = 100, Cafe = 100 },
			revenue = 200,
		},
		respecAt = NOW, -- DEC-136 point 3 : clé `ra` (pire cas : toujours posée)
	}
	data.boosts = {
		stock = { Party = 5, Speed = 5 },
		partyEndsAt = NOW,
		speedEndsAt = NOW,
		partyDay = 20_833,
		partyUsedToday = 1_800,
		freePartyDay = 20_833,
	}
	data.daily = {
		nextDay = 7,
		cycle = 999,
		streak = 999,
		lastAt = NOW,
		refCentsPerMin = Limits.MaxOfflineRefCents,
		decorsOwed = { "BollardLight", "BollardLight" },
		-- DEC-147 : pire cas de la famille « Héritage de Steve » : les 11 objets et un choix posé pour chaque objet.
		legacy = {
			owned = (function(): { [string]: boolean }
				local all: { [string]: boolean } = {}
				for _, entry in SteveLegacy.Items do
					all[entry.id] = true
				end
				return all
			end)(),
			worn = { SteveSkis = "SteveSkisLegendary", SteveTrail = "SteveTrailLegendary", SteveDog = "Off" },
		},
	}
end

local function fieldsOf(corrections: { PlayerData.Correction }): { [string]: number }
	local out: { [string]: number } = {}
	for _, correction in corrections do
		out[correction.field] = (out[correction.field] or 0) + 1
	end
	return out
end

return function(test: TestKit.TestFn)
	test("schéma v8 : version 8, profil neuf avec les champs de l'alpha à leurs défauts", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
		local data = PlayerData.Default(NOW)
		Equal(data.schemaVersion, 23)
		assertAlphaDefaults(data)
		Equal(#Alpha.V8Fields, 9)
	end)

	test("migration v7 -> v8 : profil v7 réel type chargé SANS PERTE, champs de l'alpha par défaut", function()
		local record = v7Record()
		local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 7)
		Equal(dropped, 0, "aucun objet de station écarté")
		Equal(#corrections, 0, "aucune correction")
		Equal(data.schemaVersion, 23)
		-- Tout ce que le v7 contenait repart identique sur disque.
		local encoded = PlayerData.Encode(data) :: any
		-- DEC-181 : stats.bestArrivalsTenths est AJOUTÉ (0) à un ancien profil : seul ajout permis, rien d'autre ne change.
		Equal(encoded.stats.bestArrivalsTenths, 0)
		encoded.stats.bestArrivalsTenths = nil
		for key, value in record do
			if key ~= "schemaVersion" then
				SameDeep(encoded[key], value, `v7.{key}`)
			end
		end
		Equal(data.cents, 123_456)
		Equal(data.reputation, 88.25)
		Equal(#data.station.buildings, 3)
		Equal(data.heritage.Buvette, 2, "buvette réparée conservée")
		Equal(data.story.finds.Ch01M1.cents, 450, "trouvaille conservée")
		assertAlphaDefaults(data)
		Equal(record.schemaVersion, 7, "table lue non modifiée")
		Nil(record.chalet)
	end)

	test("migration v7 -> v8 : profil vide (nil, v7 minimal) sans erreur", function()
		local fresh, freshErr = PlayerData.Migrate(nil, NOW)
		Nil(freshErr)
		assert(fresh, "profil neuf attendu")
		Equal(fresh.schemaVersion, 23)
		assertAlphaDefaults(fresh)
		local minimal, err, dropped, _, migratedFrom = PlayerData.Migrate({ schemaVersion = 7 }, NOW)
		Nil(err)
		assert(minimal, "profil attendu")
		Equal(migratedFrom, 7)
		Equal(dropped, 0)
		Equal(minimal.startingBalanceGranted, true, "E2-03 inchangé : absent = déjà versé")
		assertAlphaDefaults(minimal)
		-- v1 -> v8 en chaîne.
		local fromV1, errV1 = PlayerData.Migrate({ schemaVersion = 1, euros = 0 }, NOW)
		Nil(errV1)
		assert(fromV1, "profil attendu")
		Equal(fromV1.schemaVersion, 23)
		assertAlphaDefaults(fromV1)
	end)

	test(
		"garde contre la re-migration : un v8 réétiqueté v7 est REFUSÉ (cabane, coffres, Guide protégés)",
		function()
			local original = PlayerData.Default(NOW - 100)
			original.startingBalanceGranted = true
			richAlpha(original)
			local relabeled = PlayerData.Encode(original) :: any
			relabeled.schemaVersion = 7
			local data, err = PlayerData.Migrate(relabeled, NOW)
			Nil(data, "aucun profil : aucune écriture, Kick")
			Equal(err, "MigrationFailed")
			-- Un seul champ v8 suffit.
			for _, field in Alpha.V8Fields do
				local record = v7Record()
				record[field] = {}
				local _, fieldErr = PlayerData.Migrate(record, NOW)
				Equal(fieldErr, "MigrationFailed", `champ v8 {field} dans un v7`)
			end
			-- Un v8 relu n'est pas re-migré : identique à lui-même.
			local encoded = PlayerData.Encode(original)
			local again, againErr, _, corrections, migratedFrom = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
			Nil(againErr)
			assert(again, "profil attendu")
			Nil(migratedFrom, "aucune migration pour un v8")
			Equal(#corrections, 0)
			SameDeep(PlayerData.Encode(again), encoded, "v8 stable")
		end
	)

	test("aller-retour v8 : champs de l'alpha identiques après reconnexion", function()
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		richAlpha(original)
		local encoded = PlayerData.Encode(original)
		local data, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 0)
		Equal(data.staff.SnowGroomer.grade, 3)
		Equal(data.staff.SnowGroomer.hired, true)
		Equal(data.staff.Waiter.hired, false, "renvoyé, formation gardée")
		Equal(data.staff.Waiter.grade, 2)
		Nil(data.staff.Cashier)
		Equal(data.away.refCents, 12_345)
		Equal(data.away.wasOpen, true)
		Equal(data.chalet.spawn, "Chalet")
		Equal(#data.chalet.items, 2)
		Equal(data.chalet.items[2].y, 8.5)
		Equal(data.chalet.items[2].variant, "LampLantern")
		Equal(data.chalet.stored[1].colors[3], 2)
		Equal(data.collection.owned.BenchCarved, true)
		Equal(data.collection.applied[1].objectId, 5)
		Equal(data.collection.shards, 135)
		Equal(data.discoveries.OldBell, NOW - 700)
		Equal(data.guide.best, 4)
		Equal(data.social.likesGiven.u123456, 20_833)
		SameDeep(AlphaSave.Encode(data), AlphaSave.Encode(original), "champs v8")
	end)

	test("plafonds par champ : valeurs bornées, entrées écartées, cohérence prudente (jamais de gain)", function()
		local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		record.startingBalanceGranted = true
		local items = {}
		for i = 1, Limits.SchemaMaxChaletItems + 5 do
			table.insert(items, { i, "Chair", 0, 0, 0, 0, 5_000, "" })
		end
		table.insert(items, { 999, "Chair", 9_999, 0, 0, 0, 5_000, "" }) -- hors de la cabane
		record.chalet = { o = NOW - 10, p = 240_000, s = 1, n = 1, i = items, r = { { "Hotel", 100, 0, "", 0, 0, 0 } } }
		-- Ancienne liste `o` (profil d'avant la v6) : les identifiants de l'ordre figé sont MIGRÉS (bits à la prochaine
		-- sauvegarde), les autres gardés jusqu'à SchemaMaxCollectionOverflow.
		local owned = {}
		for _, orderId in Catalog.Order do
			table.insert(owned, orderId)
		end
		for i = 1, Limits.SchemaMaxCollectionOverflow + 3 do
			table.insert(owned, `Item{i}`)
		end
		table.insert(owned, "Item1") -- doublon
		table.insert(owned, "1bad") -- format invalide
		record.collection = {
			o = owned,
			a = { Item2 = { 7 }, Item3 = { 7 }, NotOwned = { 8 } },
			c = 500,
			s = 0 / 0,
			k = -4,
		}
		record.staff = { SnowGroomer = 2, Waiter = 9, Cashier = 0, Janitor = 1 }
		record.away = { t = NOW - 60, r = Limits.MaxCents, n = 7, o = 2, p = 1 }
		record.returnReward = { a = NOW, u = 9 }
		record.domain = { l = -5, d = 12.7 }
		record.guide = { f = 4, b = 2, v = 1e9, l = -1, p = 250 }
		local discoveries = {}
		for i = 1, Limits.SchemaMaxDiscoveries + 4 do
			discoveries[`Find{string.format("%02d", i)}`] = NOW
		end
		discoveries["bad key"] = NOW
		record.discoveries = discoveries
		local given = {}
		for i = 1, Limits.SchemaMaxLikesGiven + 8 do
			given[`u{1000 + i}`] = i
		end
		given["123"] = 5 -- sans préfixe
		record.social = { r = 3, g = given }
		local data, err, _, corrections = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		local fixed = fieldsOf(corrections)
		-- Cabane : au plus SchemaMaxChaletItems objets, objet hors de la cabane et genre rangé inconnu écartés.
		Equal(#data.chalet.items, Limits.SchemaMaxChaletItems)
		Equal(#data.chalet.stored, 0, "Hotel n'est pas une décoration du catalogue")
		Equal(data.chalet.nextId, Limits.SchemaMaxChaletItems + 1, "nextId réparé au-delà du plus grand identifiant")
		Equal(data.chalet.spawn, "Chalet")
		True((fixed.chalet or 0) > 0, "correction chalet")
		-- Collection.
		local ownedCount = 0
		for _ in data.collection.owned do
			ownedCount += 1
		end
		Equal(
			ownedCount,
			#Catalog.Order + Limits.SchemaMaxCollectionOverflow,
			"ordre figé migré + hors ordre au plafond"
		)
		Equal(#data.collection.applied, 1, "un seul objet 7, variante non possédée écartée")
		Equal(data.collection.applied[1].variant, "Item2")
		Equal(data.collection.chests, Limits.SchemaMaxChests, "coffres bornés")
		Equal(data.collection.shards, 0, "NaN -> 0")
		Equal(data.collection.coopDay, 0)
		True((fixed.collection or 0) > 0)
		-- Employés : rôle inconnu, grade 0 ou hors format écartés.
		Equal(data.staff.SnowGroomer.grade, 2)
		Nil(data.staff.Waiter)
		Nil(data.staff.Cashier)
		Nil((data.staff :: any).Janitor)
		-- Absence et retour bornés.
		-- Audit du 17/12 (point B) : plafond de relecture = celui du calcul (économie multiplicative), sinon l'ancien.
		Equal(
			data.away.refCents,
			if MultPrices.Enabled() then MultPrices.OfflineRefCap() else RenownRules.OfflineRefDecodeCap()
		)
		Equal(data.away.roles, #Alpha.StaffRoleList)
		Equal(data.away.wasOpen, false, "valeur inconnue -> station fermée (0 €)")
		Equal(data.away.teleport, true)
		Equal(data.returnReward.unseen, Limits.SchemaMaxReturnStack)
		Equal(data.domain.nightLightsPaid, 0)
		Equal(data.domain.lastDawnPaid, 12)
		-- Guide : meilleur niveau relevé au niveau actuel (déjà récompensé), secondes et % bornés.
		Equal(data.guide.flakes, 4)
		Equal(data.guide.best, 4)
		Equal(data.guide.nextVisitIn, Limits.SchemaMaxGuideSeconds)
		Equal(data.guide.boostLeft, 0)
		Equal(data.guide.boostPct, Limits.SchemaMaxBoostPct)
		-- Découvertes et « j'aime ».
		local found = 0
		for _ in data.discoveries do
			found += 1
		end
		Equal(found, Limits.SchemaMaxDiscoveries)
		local likes = 0
		for _ in data.social.likesGiven do
			likes += 1
		end
		Equal(likes, Limits.SchemaMaxLikesGiven)
		Equal(
			data.social.likesGiven[`u{1000 + Limits.SchemaMaxLikesGiven + 8}`],
			Limits.SchemaMaxLikesGiven + 8,
			"les plus récents gardés"
		)
		Nil(data.social.likesGiven["123"])
		for _, field in { "staff", "away", "returnReward", "domain", "guide", "discoveries", "social" } do
			True((fixed[field] or 0) > 0, `correction {field}`)
		end
	end)

	test("cohérence prudente : cabane non achetée -> objets écartés et apparition au front de neige", function()
		local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		record.startingBalanceGranted = true
		record.chalet = { o = 0, p = 0, s = 1, n = 1, i = { { 1, "Sofa", 0, 0, 0, 0, 100, "" } }, r = {} }
		local data = PlayerData.Migrate(record, NOW)
		assert(data, "profil attendu")
		Equal(data.chalet.spawn, "Base")
		Equal(#data.chalet.items, 0)
		-- Valeurs de forme inattendue : défauts, sans erreur.
		local broken = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		broken.startingBalanceGranted = true
		broken.chalet = "x"
		broken.collection = 5
		broken.guide = { f = "x" }
		local repaired, err = PlayerData.Migrate(broken, NOW)
		Nil(err)
		assert(repaired, "profil attendu")
		Equal(repaired.chalet.ownedAt, 0)
		Equal(repaired.collection.chests, 0)
		Equal(repaired.guide.flakes, 0)
	end)

	test("taille : profil au pire cas de l'alpha (plafonds de jeu, identifiants les plus longs) < 16 Ko", function()
		local data = PlayerData.Default(NOW)
		data.startingBalanceGranted = true
		data.cents = 1_000_000_000_000
		local buildings: { Station.BuildingRecord } = {}
		-- B6 (schéma v10) : un bâtiment posé sur un emplacement porte son identifiant (13e élément). Au plus un objet
		-- par emplacement et `maxCount` par famille : identifiants de longueur maximale (16) sur autant d'entrées.
		local spotted = 0
		for _, family in ValleyTemplate.EmplacementFamilies do
			spotted += family.maxCount
		end
		for i = 1, Limits.MaxBuildings do
			table.insert(buildings, {
				id = 100_000 + i,
				kind = "BollardLight",
				x = -1234.5,
				z = 2345.5,
				rot = 23,
				level = 2,
				paid = 150_000,
				gifted = false,
				colors = { 8, 8, 8 },
				fineRot = 14,
				spot = if i <= spotted then "Abcdefghijklmn_" .. string.char(64 + (i - 1) % 26 + 1) else nil,
			})
		end
		local slopes: { Station.SlopeRecord } = {}
		for k = 1, Limits.Alpha.MaxSlopes do
			local points = {}
			for _ = 1, 10 do
				table.insert(points, Vector2.new(-1234.5, 2345.5))
			end
			table.insert(
				slopes,
				{ id = 200_000 + k, width = 40, paid = 8_000, points = points, snow = table.create(20, 99.5) }
			)
		end
		local lifts: { Station.LiftRecord } = {}
		for k = 1, Limits.Alpha.MaxLifts do
			table.insert(lifts, {
				id = 300_000 + k,
				kind = "TBar",
				bottom = Vector2.new(-1234.5, 2345.5),
				top = Vector2.new(-1234.5, 2000.5),
				level = 2,
				paid = 150_000,
				colors = { 8, 8, 8 },
			})
		end
		data.station = { nextId = 400_000, buildings = buildings, slopes = slopes, lifts = lifts }
		-- 13 objectifs de la phase 3 + 13 de l'alpha + marge : 30 identifiants de 24 caractères.
		for i = 1, 30 do
			data.objectivesCompleted[string.format("Objective%015d", i)] = NOW
		end
		for i = 1, 20 do
			data.cinematicsSeen[string.format("Cinematic%011d", i)] = NOW
		end
		for _, id in Heritage.Order do
			data.heritage[id] = HeritageTypes.CLEARED
		end
		-- Histoire de l'alpha : chapitres 1 à 7 (D13 : 8 à 10 au lancement), 6 missions par chapitre au plus.
		-- U0-C (U0B-05) : identifiants de même longueur que les vrais (« Ch01M1 ») mais distincts des missions de la
		-- Config (lettre N), pour que les missions à compte et à attente ci-dessous restent NON réussies.
		for i = 1, 42 do
			local mission = string.format("Ch%02dN%d", (i - 1) // 6 + 1, (i - 1) % 6 + 1)
			data.story.done[mission] = NOW
			data.story.finds[mission] = { cents = 123_450, souvenir = 0, at = NOW }
		end
		-- U0-C (U0B-05) : comptes sauvegardés au pire (U0-A `g`, U0-B `w`) : une entrée par mission à compte de skieurs
		-- (point de départ 2^31 - 1, compteur très grand) et par mission à attente (au plafond waitSeconds).
		local storyGains, storyWaits = 0, 0
		for _, mission in Story.Order do
			local spec = Story.Missions[mission]
			if spec.gainSkiers ~= nil then
				data.story.gains[mission] = 2 ^ 31 - 1
				storyGains += 1
			end
			if spec.waitSeconds ~= nil then
				data.story.waits[mission] = spec.waitSeconds
				storyWaits += 1
			end
		end
		True(storyGains >= 1 and storyWaits >= 1, "pire cas : g et w remplis")
		-- Identifiant de longueur maximale (préfixe + chiffres, tous distincts).
		local function id(prefix: string, i: number): string
			local digits = Limits.CatalogIdMaxLength - #prefix
			return prefix .. string.format(`%0{digits}d`, i)
		end
		data.staff = {
			SnowGroomer = { grade = 3, hired = true },
			Waiter = { grade = 3, hired = true },
			Cashier = { grade = 3, hired = true },
		}
		data.domain = { nightLightsPaid = 30_000, lastDawnPaid = 1_500_000 }
		data.away =
			{ departedAt = NOW, refCents = Limits.MaxOfflineRefCents, roles = 3, wasOpen = true, teleport = false }
		data.returnReward = { anchorAt = NOW, unseen = 3 }
		-- Liste v6 : variantes = identifiants HORS de l'ordre figé (liste `o`, 16 au plus, 16 caractères : le plus cher).
		local variants = Limits.SchemaMaxCollectionOverflow
		local owned: { [string]: boolean } = {}
		for i = 1, variants do
			owned[id("Variant", i)] = true
		end
		local applied: { Alpha.AppliedVariant } = {}
		for i = 1, Limits.MaxBuildings do
			table.insert(applied, { objectId = 100_000 + i, variant = id("Variant", (i - 1) % variants + 1) })
		end
		local collection = AlphaSave.DefaultCollection()
		collection.owned = owned
		collection.applied = applied
		collection.chests = Limits.SchemaMaxChests
		collection.shards = 999_999
		collection.coopDay = 20_833
		data.collection = collection
		local items: { Alpha.ChaletItem } = {}
		for i = 1, Limits.Alpha.MaxChaletItems do
			table.insert(items, {
				id = 50_000 + i,
				item = id("Furniture", i),
				x = -127.5,
				y = 127.5,
				z = -127.5,
				rot = 23,
				paid = 50_000,
				variant = id("Variant", i % variants + 1),
			})
		end
		local stored: { Alpha.StoredDecor } = {}
		for i = 1, Limits.Alpha.MaxStoredDecor do
			table.insert(stored, {
				kind = "BollardLight",
				paid = 150_000,
				gifted = false,
				variant = id("Variant", (i - 1) % variants + 1),
				colors = { 8, 8, 8 },
			})
		end
		data.chalet =
			{ ownedAt = NOW, paid = 240_000, spawn = "Chalet", nextId = 60_000, items = items, stored = stored }
		for i = 1, 12 do
			data.discoveries[id("Discovery", i)] = NOW
		end
		data.guide = { flakes = 5, best = 5, nextVisitIn = 14_400, boostLeft = 14_400, boostPct = 50 }
		for i = 1, Limits.SchemaMaxLikesGiven do
			data.social.likesGiven[`u{9_000_000_000 + i}`] = 20_833
		end
		data.social.likesReceived = 1_000_000
		-- Grand chalet (v11, DEC-059) : 11 blocs, site B, découvert, soirée aujourd'hui (pire cas réaliste : 9 chiffres ;
		-- le plafond du format SummitRules.GcMax n'en a que 10, soit 1 octet de plus, vérifié ci-dessous).
		local gc =
			SummitRules.WithPartyDay(SummitRules.WithSite(SummitRules.WithDiscovered(0), 2), SummitRules.UtcDay(NOW))
		for index = 1, SummitRules.BlockCount do
			gc = SummitRules.WithBlock(gc, index)
		end
		data.gc = gc
		data.progress.records.copies.Summit = SummitRules.BlockCount
		-- Village (v12, DEC-062) : plafond du FORMAT (25 plaques, 5 sites B, ouvert : 10 chiffres).
		data.vg = VillageRules.VgMax
		-- Contenu de la V1 (v13, DEC-066, CONTENU_V1 §3.9) : plafond du FORMAT (14 plaques, sites, apparition, jour du
		-- chocolat d'Émile sur 16 bits : 12 chiffres, soit +5 octets ; lot V1-3 bis).
		-- La référence hors ligne (away.refCents) est déjà au garde-fou relevé (15 000 €/min) ci-dessus.
		-- Pire cas de JEU (emplacements 2 au plus, le 3 n'existe pas ; jour du chocolat au maximum) : 12 chiffres comme
		-- le plafond du format.
		local v1GameMax = V1Save.Encode({
			plates = 2 ^ V1Save.PlateCount - 1,
			schoolSiteB = true,
			hotelSiteB = true,
			barSite = 2,
			treehouseSite = 2,
			spawnTreehouse = true,
			chocolateDay = V1Save.ChocolateDayMax,
		})
		Equal(#tostring(v1GameMax), #tostring(V1Save.V1Max), "même nombre de chiffres que le plafond du format")
		data.v1 = v1GameMax
		-- Lotissements du village (v14, DEC-068) : 6 bits = plafond du FORMAT et pire cas de jeu (`,"vl":63`, 8 octets) ; les 25
		-- plaques sont possédées (vg = VgMax) : aucun lotissement orphelin, aucune correction.
		data.vl = VillageRules.VlMax
		-- Niveaux des commerces du village (v15, DEC-087) : 12 bits = plafond du FORMAT et pire cas de jeu (`,"vn":4095`,
		-- 10 octets) ; village complet : aucune plaque de niveau orpheline, aucune correction.
		data.vn = VillageLevelRules.VnMax
		-- Lot G1 (v16, DEC-089) : coffres, boutique, album, quêtes, courses, visiteurs légendaires au plafond du FORMAT
		-- (LiveSave). Collection v6 (Utilities/CollectionSave, ECONOMIE_BOUTIQUE_V2 §17.12) au plafond : tout l'ordre figé
		-- possédé, 3 étoiles et givré partout, 64 diamants (SchemaMaxDiamonds) au numéro de série maximal, sac de 6 objets (v7), chaque emplacement
		-- d'équipement rempli, lanterne, clé, boule, boussole, easter eggs et carnet au maximum. Les places 114 à 256 de
		-- l'ordre figé (pas encore attribuées) sont ajoutées à la mesure (catalogSlack).
		local diamondCount = 0
		for _, orderId in Catalog.Order do
			owned[orderId] = true
			collection.stars[orderId] = 3
			collection.frost[orderId] = true
			if diamondCount < Limits.SchemaMaxDiamonds then
				collection.diamonds[orderId] = CollectionSave.SerialMax
				diamondCount += 1
			end
		end
		Equal(diamondCount, Limits.SchemaMaxDiamonds, `{Limits.SchemaMaxDiamonds} diamants (plafond du format)`)
		local bagged = 0
		for _, orderId in Catalog.Order do
			local entry = Catalog.ById[orderId]
			-- QA m5 : BagCategories est un dictionnaire (table.find renvoyait toujours nil : sac jamais rempli).
			if Chest.BagCategories[entry.category] == true and bagged < CollectionSave.BagSlotsMax then
				bagged += 1
				collection.bag[bagged] = orderId
			end
		end
		Equal(bagged, CollectionSave.BagSlotsMax, "sac plein")
		local usedEquip: { [string]: boolean } = {}
		for _, slot in Chest.EquipSlotList do
			for index = #Catalog.Order, 1, -1 do -- places les plus hautes : 3 chiffres en base 64, le plus cher
				local orderId = Catalog.Order[index]
				if not usedEquip[orderId] and CollectionSave.Fits(Catalog.ById[orderId], slot) then
					collection.equip[slot] = orderId
					usedEquip[orderId] = true
					break
				end
			end
			True(collection.equip[slot] ~= nil, `emplacement {slot} rempli`)
		end
		local caps = CollectionSave.Limits
		collection.lantern = caps.LanternMax
		collection.key = { week = Limits.SchemaMaxDay, summit = caps.KeySummitMax, ice = caps.KeyIceMax }
		collection.friendWeek = Limits.SchemaMaxDay
		collection.globeNext = 2 ^ 31 - 1
		collection.compass = { week = Limits.SchemaMaxDay, bits = caps.CompassBitsMax }
		collection.eggs = caps.EggsMax
		collection.notebook = caps.NotebookMax
		-- Schéma v23 (catalogue v7, COFFRES_V7 §11.2) : aurore, charges de potions, fins des effets, pourboires et soirs
		-- violets au plafond du FORMAT (au, pc, pa, tp, vp).
		collection.auroraNext = 2 ^ 31 - 1
		local potions: { [string]: number } = {}
		for _, potionId in CollectionSave.PotionIds do
			potions[potionId] = caps.PotionChargesMax
		end
		collection.potions = potions
		collection.potionEnds = { cocoa1 = 2 ^ 31 - 1, cocoa2 = 2 ^ 31 - 1, speed = 2 ^ 31 - 1, poster = 2 ^ 31 - 1 }
		collection.tip = { start = 2 ^ 31 - 1, count = caps.TipCountMax }
		collection.purpleSeen = caps.PurpleSeenMax
		-- DEC-136 point 2 : état des bonus de coffre (`cb`) au plafond du FORMAT.
		collection.chestBonus = {
			day = Limits.SchemaMaxDay,
			moneyTenths = caps.BonusMoneyMax,
			couponLeft = caps.BonusCouponMax,
			aurora = 1,
		}
		-- 2026-12-11 (`ms`) : habillage de motoneige CHOISI, à la place la plus haute de l'ordre figé (le plus de chiffres).
		local skinPick, skinIndex = "", -1
		for _, skinId in Snowmobile.SkinCards do
			local index = Catalog.Index[skinId]
			if index ~= nil and index > skinIndex then
				skinPick, skinIndex = skinId, index
			end
		end
		True(skinIndex > 0 and collection.owned[skinPick] == true, "habillage choisi possédé")
		collection.snowSkin = skinPick
		-- Schéma v19 : historique des coffres plein (20 entrées, tous les bits à leur maximum : 74 bits par entrée).
		local history = {}
		for index = 1, CollectionSave.HistoryMax do
			table.insert(history, {
				at = 2 ^ 32 - 1,
				kind = "Glow",
				item = Catalog.Order[#Catalog.Order - (index % 4)],
				variant = "DiamondFrost",
				serial = CollectionSave.SerialMax,
				duplicate = true,
				secret = true,
			})
		end
		collection.history = history :: any
		data.chestPity = table.create(#LiveSave.Defaults().chestPity, Limits.SchemaMaxChestPity)
		data.chestStock = table.create(#LiveSave.Defaults().chestStock, Limits.SchemaMaxChests)
		data.shop = { day = Limits.SchemaMaxDay, bought = LiveSave.ShopBitsMax, album = LiveSave.AlbumBitsMax }
		local function fullQuests(prefix: string): { any }
			local list = {}
			for i = 1, 3 do
				local count = Limits.SchemaMaxQuestCount
				table.insert(list, { id = `{prefix}{20 + i}`, target = count, progress = count, collected = true })
			end
			return list
		end
		data.quests = {
			day = Limits.SchemaMaxDay,
			week = Limits.SchemaMaxDay,
			daily = fullQuests("QJ"),
			weekly = fullQuests("QH"),
			flags = 2 ^ 16 - 1,
		}
		local raceTracks = {}
		for i = 1, Limits.SchemaMaxRaceTracks do
			raceTracks[`Track_0{i}`] = { bestMs = Limits.SchemaMaxRaceMs, medal = 3 }
		end
		data.races = { tracks = raceTracks, finished = Limits.SchemaMaxRaceFinished }
		data.legends = LiveSave.LegendsMax
		-- Chalets 2 et 3 (v17, DEC-092) : pire cas de JEU = tous les morceaux, tous les styles payants possédés, style 3
		-- choisi partout (9 chiffres comme AcMax : `,"ac":358612991`, 15 octets) ; aucune correction à la relecture.
		local acGameMax = 0
		for chalet = 1, AfterChaletRules.ChaletCount do
			acGameMax = AfterChaletRules.WithPieces(acGameMax, chalet, AfterChaletRules.PieceCount(chalet))
			for side = 1, 2 do
				acGameMax = AfterChaletRules.WithStyleOwned(acGameMax, chalet, side, 2)
				acGameMax = AfterChaletRules.WithStyleOwned(acGameMax, chalet, side, 3)
				acGameMax = AfterChaletRules.WithSelected(acGameMax, chalet, side, 3)
			end
		end
		Equal(#tostring(acGameMax), #tostring(AfterChaletRules.AcMax), "chiffres du plafond du format")
		data.ac = acGameMax
		local encoded, droppedOnEncode = PlayerData.Encode(data)
		Equal(droppedOnEncode, 0)
		local record = {
			data = encoded,
			session = { jobId = string.rep("0", 36), sessionId = string.rep("0", 38), lockedAt = NOW },
		}
		local bytes = #HttpService:JSONEncode(record)
		True(bytes < BUDGET_BYTES, `profil au pire cas : {bytes} octets (budget {BUDGET_BYTES})`)
		True(bytes < Limits.MaxEncodedBytes, "sous le seuil d'anomalie")
		local gcSlack = #tostring(SummitRules.GcMax) - #tostring(gc)
		True(bytes + gcSlack < BUDGET_BYTES, "gc au plafond du format : toujours sous le budget")
		-- Liste v6 (§17.12) : objet tenu et glisse équipés sont DANS `eq` (les anciens champs prévus `gd` et `sm` ne
		-- sont plus nécessaires). Places 114 à 256 de l'ordre figé : bits `b` et `fr` (1 bit) et `st` (2 bits).
		local places = #Catalog.Order
		local function chars(bits: number): number
			return math.ceil(bits / 6)
		end
		local catalogSlack = 2 * (chars(Limits.SchemaMaxCatalog) - chars(places))
			+ (chars(2 * Limits.SchemaMaxCatalog) - chars(2 * places))
		local collectionBytes = #HttpService:JSONEncode((encoded :: any).collection)
		print(
			`[SaveV8] Pire cas : {bytes} octets ; collection v6 {collectionBytes} octets ; + places 114 à 256 `
				.. `({catalogSlack}) = {bytes + catalogSlack} / {BUDGET_BYTES}`
		)
		True(
			bytes + gcSlack + catalogSlack < BUDGET_BYTES,
			"ordre figé à 256 places compris : toujours sous le budget"
		)
		-- Le pire cas de jeu tient dans les plafonds du FORMAT : rien n'est écarté ni corrigé à la relecture.
		local reread, err, dropped, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(reread, "profil attendu")
		-- Collection v6 relue à l'identique.
		SameDeep(reread.collection.diamonds, collection.diamonds, "diamants et numéros relus")
		SameDeep(reread.collection.equip, collection.equip, "équipement relu")
		SameDeep(reread.collection.bag, collection.bag, "sac relu")
		SameDeep(reread.collection.stars, collection.stars, "étoiles relues")
		SameDeep(reread.collection.potions, collection.potions, "charges de potions relues (v23)")
		SameDeep(reread.collection.potionEnds, collection.potionEnds, "fins des potions relues (v23)")
		SameDeep(reread.collection.tip, collection.tip, "fenêtre des pourboires relue (v23)")
		Equal(reread.collection.auroraNext, collection.auroraNext, "aurore relue (v23)")
		Equal(reread.collection.purpleSeen, collection.purpleSeen, "soirs violets relus (v23)")
		SameDeep(reread.collection.chestBonus, collection.chestBonus, "bonus des coffres relus (cb, DEC-136)")
		Equal(reread.collection.snowSkin, collection.snowSkin, "habillage de motoneige choisi relu (ms, 2026-12-11)")
		local msBytes = #HttpService:JSONEncode({ ms = (encoded :: any).collection.ms }) - 2
		True(msBytes > 0 and msBytes <= 12, `sous-clé ms au pire cas : {msBytes} octets (compris dans le total)`)
		Equal(#reread.collection.history, CollectionSave.HistoryMax, "historique des coffres relu (v19)")
		Equal(reread.collection.history[1].serial, CollectionSave.SerialMax)
		Equal(dropped, 0)
		local fixed = fieldsOf(corrections)
		for _, field in Alpha.V8Fields do
			Nil(fixed[field], `aucune correction {field} au pire cas de jeu`)
		end
		Nil(fixed.gc, "aucune correction gc au pire cas de jeu")
		Equal(reread.gc, gc, "grand chalet relu à l'identique")
		Nil(fixed.story, "aucune correction story au pire cas de jeu (g et w compris)")
		SameDeep(reread.story.gains, data.story.gains, "g relu")
		SameDeep(reread.story.waits, data.story.waits, "w relu")
		local storyEncoded = (encoded :: any).story
		local gBytes = #HttpService:JSONEncode(storyEncoded.g)
		local wBytes = #HttpService:JSONEncode(storyEncoded.w)
		print(`[SaveV8] Histoire au pire cas : g {gBytes} octets, w {wBytes} octets`)
		Nil(fixed.vg, "aucune correction vg au pire cas de jeu")
		Equal(reread.vg, VillageRules.VgMax, "village relu à l'identique")
		Nil(fixed.v1, "aucune correction v1 au pire cas de jeu")
		Equal(reread.v1, v1GameMax, "V1 relue à l'identique")
		Nil(fixed.vl, "aucune correction vl au pire cas de jeu")
		Equal(reread.vl, VillageRules.VlMax, "lotissements relus à l'identique")
		Nil(fixed.vn, "aucune correction vn au pire cas de jeu")
		Equal(reread.vn, VillageLevelRules.VnMax, "niveaux du village relus à l'identique")
		for _, field in LiveSave.V16Fields do
			Nil(fixed[field], `aucune correction {field} au pire cas (v16)`)
		end
		SameDeep(reread.quests, data.quests, "quêtes relues à l'identique")
		SameDeep(reread.races, data.races, "courses relues à l'identique")
		Equal(reread.legends, LiveSave.LegendsMax, "album des légendes relu à l'identique")
		Nil(fixed.ac, "aucune correction ac au pire cas de jeu (v17)")
		Equal(reread.ac, acGameMax, "chalets 2 et 3 relus à l'identique")
		local v16Bytes = 0
		for _, field in LiveSave.V16Fields do
			v16Bytes += #HttpService:JSONEncode(field) + 1 + #HttpService:JSONEncode((encoded :: any)[field]) + 1
		end
		print(`[SaveV8] Champs v16 (lot G1) au plafond du format : {v16Bytes} octets`)
		Equal(
			reread.away.refCents,
			Limits.MaxOfflineRefCents,
			"référence hors ligne au garde-fou relue sans correction"
		)
		print(`[SaveV8] Profil au pire cas de l'alpha : {bytes} octets (budget {BUDGET_BYTES})`)
		-- SUM-03 (revue QA du 2026-12-07) : taille de chaque champ de premier niveau (`"clé":valeur,`), du plus gros au
		-- plus petit, pour savoir où compresser ; enveloppe (session, accolades) à part.
		local sizes: { { name: string, bytes: number } } = {}
		local fieldsTotal = 0
		for key, value in encoded :: any do
			local size = #HttpService:JSONEncode(tostring(key)) + 1 + #HttpService:JSONEncode(value) + 1
			fieldsTotal += size
			table.insert(sizes, { name = tostring(key), bytes = size })
		end
		table.sort(sizes, function(a, b)
			return a.bytes > b.bytes or (a.bytes == b.bytes and a.name < b.name)
		end)
		local parts: { string } = {}
		for _, entry in sizes do
			table.insert(parts, `{entry.name} {entry.bytes}`)
		end
		print(`[SaveV8] Taille par champ (octets) : {table.concat(parts, ", ")}`)
		print(`[SaveV8] Enveloppe (session, accolades) : {bytes - fieldsTotal} octets ; marge {BUDGET_BYTES - bytes}`)

		-- DEC-064 : VRAI pire cas = même profil + champs de la refonte remplis (fillRefonteWorst). MESURE : le budget de
		-- 16 Ko est comparé et imprimé (dépassement signalé, aucune compression inventée ici) ; seuil dur : rien n'est
		-- écarté ni corrigé à la relecture et le profil reste sous Limits.MaxEncodedBytes (seuil d'anomalie, 32 Ko).
		fillRefonteWorst(data)
		-- DEC-098 (schéma v21) : modèles de station au pire cas (271 rangs de décor, toutes les réserves à 99).
		data.models = StationModelRules.WorstCase()
		local fullEncoded, fullDropped = PlayerData.Encode(data)
		Equal(fullDropped, 0)
		local fullBytes = #HttpService:JSONEncode({ data = fullEncoded, session = record.session })
		True(fullBytes < Limits.MaxEncodedBytes, `pire cas avec la refonte : {fullBytes} octets < seuil d'anomalie`)
		local fullReread, fullErr, fullDroppedOnRead, fullCorrections =
			PlayerData.Migrate(PlayerData.DeepCopy(fullEncoded), NOW)
		Nil(fullErr)
		assert(fullReread, "profil attendu")
		Equal(fullDroppedOnRead, 0)
		local fullFixed = fieldsOf(fullCorrections)
		for _, field in { "onboarding", "crew", "upgrades", "progress", "boosts", "daily" } do
			Nil(fullFixed[field], `aucune correction {field} au pire cas de jeu (bornes du schéma v9)`)
			local size = #HttpService:JSONEncode((fullEncoded :: any)[field])
			print(`[SaveV8] Refonte, champ {field} : {size} octets`)
		end
		-- DEC-085 : dameuse améliorable au maximum (3 lignes pleines, clé "Groomer") comprise dans le pire cas, relue à
		-- l'identique ; sa taille est imprimée (aucune migration : champ `upgrades` existant).
		local groomerLines = (fullEncoded :: any).upgrades.Groomer
		assert(groomerLines, "clé Groomer au pire cas")
		local groomerTarget = (EconomyProgression.Upgrades :: any).Groomer
		for _, line in groomerTarget.lines do
			Equal(groomerLines[line.id], #line.steps, `Groomer.{line.id} plein`)
			Equal((fullReread :: any).upgrades.Groomer[line.id], #line.steps, `Groomer.{line.id} relu`)
		end
		local groomerBytes = #HttpService:JSONEncode({ Groomer = groomerLines })
		True(groomerBytes <= 48, `clé Groomer : {groomerBytes} octets`)
		print(`[SaveV8] Dameuse améliorable (DEC-085), clé Groomer : {groomerBytes} octets`)
		-- Lot V1-1 (DEC-065, DEC-066) : le VRAI pire cas (refonte + V1 + référence hors ligne relevée) tient dans le budget
		-- de 24 576 octets (simulation CONTENU_V1 : 19 965 octets).
		True(fullBytes < BUDGET_BYTES, `pire cas complet (refonte + V1) : {fullBytes} octets < budget {BUDGET_BYTES}`)
		local verdict = if fullBytes < BUDGET_BYTES
			then `sous le budget (marge {BUDGET_BYTES - fullBytes})`
			else `DÉPASSE le budget de {fullBytes - BUDGET_BYTES} octets (à arbitrer : Studio Director)`
		print(`[SaveV8] Pire cas AVEC la refonte (DEC-064) : {fullBytes} octets, budget {BUDGET_BYTES} : {verdict}`)
		if fullBytes >= BUDGET_BYTES then
			warn(
				`[SaveV8] Pire cas avec la refonte : {fullBytes} octets > budget {BUDGET_BYTES} (signalé, non corrigé)`
			)
		end
		-- Courbe B (DEC-093, schéma v18) : même pire cas, migré en v18 (version forcée : la bascule reste à false), puis
		-- chaque nombre de la courbe B au plus long : solde 8 999 999 999 999 999 (16 chiffres), cumuls et dépenses à
		-- 2^53 - 1, chaque prix payé de la station à 13 chiffres (au-delà du plus gros prix B, 8,28 Md€), champ `rn`
		-- plein (restes 99, palier 10, niveaux sans fin au maximum, réserve 99 de chaque boost, copie de sauvegarde aux
		-- plus longs entiers et facteur décimal). Budget inchangé (24 576 octets).
		local data18, err18 =
			PlayerData.MigrateTo(PlayerData.DeepCopy(fullEncoded), NOW, PlayerData.CATALOG_CURVE_B_SCHEMA_VERSION)
		Nil(err18)
		assert(data18, "profil v18 attendu")
		local encoded18 = PlayerData.Encode(data18) :: any
		Equal(encoded18.schemaVersion, PlayerData.CATALOG_CURVE_B_SCHEMA_VERSION)
		encoded18.cents = 8_999_999_999_999_999
		for field, value in encoded18.stats do
			if typeof(value) == "number" then
				encoded18.stats[field] = RenownRules.MaxSafe
			end
		end
		encoded18.station = RenownRules.MapStationPaid(encoded18.station, function(): number
			return 8_999_999_999_999
		end)
		local rnWorst = RenownRules.Defaults()
		rnWorst.migratedAt = NOW
		rnWorst.rest = { total = 99, customer = 99, bonus = 99 }
		rnWorst.tier = 10
		for line = 1, RenownRules.LineCount do
			rnWorst.endless[line] = RenownRules.MaxEndlessLevels()
		end
		for index in rnWorst.boosts.stock do
			rnWorst.boosts.stock[index] = RenownRules.MaxBoostStock
		end
		rnWorst.boosts.active = 5
		rnWorst.boosts.endsAt = NOW + 540
		rnWorst.boosts.day = NOW // 86_400
		rnWorst.boosts.used = 1800
		rnWorst.backup = {
			cents = 99_999_999_999_999,
			totalEarned = RenownRules.MaxSafe,
			customerEarned = RenownRules.MaxSafe,
			bonusEarned = RenownRules.MaxSafe,
			version = 17,
			factor = 1803993.4078123457,
		}
		encoded18.rn = RenownRules.Encode(rnWorst)
		local bytes18 = #HttpService:JSONEncode({ data = encoded18, session = record.session })
		local rnBytes = #HttpService:JSONEncode(encoded18.rn)
		print(
			`[SaveV8] Pire cas v18 (courbe B) : {bytes18} octets (v17 : {fullBytes}, +{bytes18 - fullBytes}), dont rn `
				.. `{rnBytes} octets ; budget {BUDGET_BYTES}, marge {BUDGET_BYTES - bytes18}`
		)
		True(bytes18 < BUDGET_BYTES, `pire cas v18 : {bytes18} octets < budget {BUDGET_BYTES}`)
		-- Liste v6 : même pire cas v18 avec l'ordre figé à 256 places (DEC-065 : <= 24 576 octets).
		print(`[SaveV8] Pire cas v18 + ordre figé à 256 places : {bytes18 + catalogSlack} octets / {BUDGET_BYTES}`)
		True(bytes18 + catalogSlack < BUDGET_BYTES, "pire cas v18 avec 256 places de collection sous le budget")
		-- Relecture QA M5 (2026-12-10) : boutique Robux au pire cas dans `processedPurchases` : ReceiptHistoryMax reçus
		-- (PurchaseId de 64 caractères, la longueur maximale acceptée par RobuxShopRules.IsValidPurchaseId) et les 5 clés
		-- réservées « ~pk* » remplies (horodatages à 10 chiffres, ×2 et thermos au maximum).
		local shopPurchases: { [string]: number } = {}
		RobuxShopRules.WritePack(shopPurchases, {
			offeredAt = NOW + 999_999,
			boughtAt = NOW + 999_999,
			deliveredAt = NOW + 999_999,
			boostLeft = RobuxShopRules.BoostSecondsMax(),
			thermosOwed = Monetization.Pack.Thermos,
		})
		for index = 1, Monetization.ReceiptHistoryMax + 3 do
			local purchaseId = string.rep(string.char(64 + index), 64)
			True(RobuxShopRules.IsValidPurchaseId(purchaseId), "PurchaseId de 64 caractères accepté")
			RobuxShopRules.AddReceipt(shopPurchases, purchaseId, NOW + 999_999 - index)
		end
		Equal(#RobuxShopRules.Receipts(shopPurchases), Monetization.ReceiptHistoryMax, "historique borné")
		local reservedKeys = 0
		for key in shopPurchases do
			if string.sub(key, 1, 1) == RobuxShopRules.ReservedPrefix then
				reservedKeys += 1
			end
		end
		Equal(reservedKeys, 5, "les 5 clés ~pk* remplies")
		local shopEncoded = table.clone(encoded18)
		shopEncoded.processedPurchases = shopPurchases
		local bytesShop = #HttpService:JSONEncode({ data = shopEncoded, session = record.session })
		print(
			`[SaveV8] Pire cas v18 + boutique Robux ({Monetization.ReceiptHistoryMax} reçus de 64 caractères, 5 clés ~pk*) : `
				.. `{bytesShop} octets (+{bytesShop - bytes18}) ; avec l'ordre figé à 256 places : `
				.. `{bytesShop + catalogSlack} octets / {BUDGET_BYTES}, marge {BUDGET_BYTES - bytesShop - catalogSlack}`
		)
		True(bytesShop + catalogSlack < BUDGET_BYTES, "pire cas avec la boutique Robux sous le budget DEC-065")
		True(bytes18 < Limits.MaxEncodedBytes, "pire cas v18 sous le seuil d'anomalie")
	end)
end
