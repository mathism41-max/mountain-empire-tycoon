--!strict
-- SaveV7.spec : tests du schéma de sauvegarde v7 (vestiges d'Émile et histoire) : migration v6 -> v7 (vestiges recouverts dégagés sans argent, aucune trouvaille ni prime rétroactive), nouveaux compteurs, aller-retour, décodage défensif. Propriétaire : lead-luau-developer.
-- Références : DEC-030 (migration), GDD v1.4 §11, docs/TechnicalArchitecture.md §8 terdecies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local HeritageRules = require(ReplicatedStorage.Shared.Utilities.HeritageRules)
local HeritageTypes = require(ReplicatedStorage.Shared.Types.Heritage)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local CLEARED = HeritageTypes.CLEARED

-- Station d'avant l'histoire : un sapin posé sur la clôture d'Émile, un café ailleurs, une piste, un téléski.
local function legacyStation(): Station.StationData
	local fence = HeritageRules.Center(Heritage.Specs.Fence)
	return {
		nextId = 5,
		buildings = {
			{
				id = 1,
				kind = "Tree",
				x = fence.X,
				z = fence.Y,
				rot = 0,
				level = 1,
				paid = 300,
				gifted = false,
				colors = table.create(Limits.ColorSlots, 0),
				fineRot = 0,
			},
			{
				id = 2,
				kind = "Cafe",
				x = 0,
				z = -150,
				rot = 0,
				level = 1,
				paid = 10_000,
				gifted = false,
				colors = table.create(Limits.ColorSlots, 0),
				fineRot = 0,
			},
		},
		slopes = {
			{ id = 3, width = 40, paid = 6_500, points = { Vector2.new(45, 750), Vector2.new(45, 40) } },
		},
		lifts = {
			{
				id = 4,
				kind = "TBar",
				bottom = Vector2.new(170, 40),
				top = Vector2.new(170, 750),
				level = 1,
				paid = 25_000,
				colors = table.create(Limits.ColorSlots, 0),
			},
		},
	}
end

-- Profil v6 tel qu'écrit sur disque par la version précédente.
local function v6Record(): { [string]: any }
	local encoded = StationCodec.Encode(legacyStation())
	return {
		schemaVersion = 6,
		cents = 45_600,
		startingBalanceGranted = true,
		station = encoded,
		stats = {
			totalEarned = 90_000,
			totalSpent = 50_000,
			playTimeSeconds = 1_200,
			sessionCount = 3,
			skiersWelcomed = 150,
			chocolatesServed = 60,
		},
		objectivesCompleted = {
			TraceSlope = NOW - 900,
			OpenStation = NOW - 800,
			BuildRental = NOW - 700,
			BuildCafe = NOW - 600,
		},
		reputation = 66.5,
		stars = 1,
		giftsPending = 0,
		landmarkGifts = {},
		settings = SettingsRules.Encode(SettingsRules.Defaults()),
		cinematicsSeen = { Arrival = NOW - 900 },
		createdAt = NOW - 1_000,
		lastSavedAt = NOW - 10,
		lastLogoutAt = NOW - 10,
		processedPurchases = {},
	}
end

return function(test: TestKit.TestFn)
	test("schéma v7 : profil neuf, vestiges en ruine, histoire vide, compteurs à 0", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 15)
		local data = PlayerData.Default(NOW)
		Equal(data.schemaVersion, 15)
		Nil(next(data.heritage), "tous les vestiges en ruine")
		Nil(next(data.story.done))
		Nil(next(data.story.finds))
		Equal(data.story.pity, 0)
		Equal(data.story.souvenirs, 0)
		Equal(data.stats.customerEarned, 0)
		Equal(data.stats.bonusEarned, 0)
		Equal(data.stats.openSeconds, 0)
	end)

	test("migration v6 -> v7 (DEC-030) : vestige recouvert dégagé sans argent, rien de rétroactif", function()
		local record = v6Record()
		local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 6)
		Equal(dropped, 0)
		Equal(#corrections, 0, "aucune correction")
		Equal(data.schemaVersion, 15)
		Equal(data.heritage.Fence, CLEARED, "le sapin posé sur la clôture l'a dégagée")
		Nil(data.heritage.Buvette, "buvette libre : en ruine (réparable)")
		Nil(data.heritage.OldChairlift, "téléski dans son couloir : vieux télésiège intact")
		Nil(data.heritage.OldSignGreen)
		Equal(data.cents, 45_600, "aucun argent versé ni repris")
		Equal(data.stats.totalEarned, 90_000)
		Nil(next(data.story.done), "missions cochées plus tard, en silence, par StoryService")
		Nil(next(data.story.finds), "aucune trouvaille rétroactive")
		Equal(data.stats.customerEarned, 0, "pas de recettes rétroactives")
		Equal(data.stats.bonusEarned, 0)
		Equal(data.stats.openSeconds, 0)
		Equal(#data.station.buildings, 2, "aucun objet retiré")
		Equal(data.objectivesCompleted.BuildCafe, NOW - 600, "objectifs conservés, jamais repayés")
		Equal(record.schemaVersion, 6, "table lue non modifiée")
		Nil(record.heritage)
	end)

	test("migration v6 -> v7 : station vide ou absente -> tout en ruine", function()
		local record = v6Record()
		record.station = nil
		local data = PlayerData.Migrate(record, NOW)
		assert(data, "profil attendu")
		Nil(next(data.heritage))
	end)

	test("v1 -> v7 en chaîne", function()
		local data, err = PlayerData.Migrate({ schemaVersion = 1, euros = 0 }, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.schemaVersion, 15)
		Nil(next(data.heritage))
		Nil(next(data.story.done))
	end)

	test("aller-retour v7 : vestiges, histoire, compteurs identiques après reconnexion", function()
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		original.heritage = { Fence = CLEARED, Buvette = 7, OldSignGreen = CLEARED }
		original.story.done = { Ch01M1 = NOW - 50, Ch01MS = NOW - 40 }
		original.story.finds = {
			Ch01M1 = { cents = 450, souvenir = 0, at = NOW - 50 },
			Ch01MS = { cents = 0, souvenir = 1, at = NOW - 40 },
		}
		original.story.pity = 1
		original.story.souvenirs = 1
		original.stats.customerEarned = 123_400
		original.stats.bonusEarned = 9_450
		original.stats.openSeconds = 4_321
		local encoded = PlayerData.Encode(original)
		local data, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 0)
		Equal(data.heritage.Fence, CLEARED)
		Equal(data.heritage.Buvette, 7)
		Equal(data.heritage.OldSignGreen, CLEARED)
		Nil(data.heritage.OldSignRed)
		Equal(data.story.done.Ch01M1, NOW - 50)
		Equal(data.story.finds.Ch01M1.cents, 450)
		Equal(data.story.finds.Ch01MS.souvenir, 1)
		Equal(data.story.pity, 1)
		Equal(data.story.souvenirs, 1)
		Equal(data.stats.customerEarned, 123_400)
		Equal(data.stats.bonusEarned, 9_450)
		Equal(data.stats.openSeconds, 4_321)
	end)

	test("décodage défensif v7 : vestiges et histoire corrompus écartés et signalés", function()
		local record = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		record.heritage = { Fence = "x", Bogus = -1, Buvette = -1 }
		record.story = { d = { Ch01M1 = -5 }, f = { Ch01M1 = { 1, 2, 3 } }, p = "x", n = 2 }
		record.stats.openSeconds = -3
		local data, err, _, corrections = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Nil(data.heritage.Fence)
		Equal(data.heritage.Buvette, CLEARED)
		Nil(next(data.story.done))
		Nil(next(data.story.finds))
		Equal(data.story.pity, 0)
		Equal(data.story.souvenirs, 2)
		True(data.stats.openSeconds >= 0)
		local fields: { [string]: boolean } = {}
		for _, correction in corrections do
			fields[correction.field] = true
		end
		True(fields.heritage == true, "correction heritage")
		True(fields.story == true, "correction story")
	end)
end
