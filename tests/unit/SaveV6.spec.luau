--!strict
-- SaveV6.spec : tests du schéma de sauvegarde v6 (phase 3, tranche A) : migration v5 -> v6, neige par tronçon, couleurs (3 par objet), rotation au degré, repères offerts, décodage défensif. Propriétaire : lead-luau-developer.
-- Critère GDD v1.3 §10.8 n° 13 (partie sauvegarde de la tranche A ; le garage arrive avec la tranche B) et
-- critère 15 (couleur hors palette du format refusée au chargement). Format : Types/Station, StationCodec, PlayerData.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Profil v5 tel qu'écrit sur disque par la version précédente (station au format v2 : 8 éléments).
local function v5Record(): { [string]: any }
	return {
		schemaVersion = 5,
		cents = 45_600,
		startingBalanceGranted = true,
		station = {
			n = 4,
			b = { { 1, "Cafe", 20, -40, 3, 2, 20_000, 0 }, { 2, "Tree", 30, -40, 0, 1, 0, 1 } },
			s = { { 3, 32, 6_500, 0, 0, 40, -200, 80, -400 } },
			l = { { 4, "TBar", 80, -400, 0, 0, 1, 25_000 } },
		},
		stats = {
			totalEarned = 90_000,
			totalSpent = 50_000,
			playTimeSeconds = 1_200,
			sessionCount = 3,
			skiersWelcomed = 150,
			chocolatesServed = 60,
		},
		objectivesCompleted = { TraceSlope = NOW - 500, Serve50Chocolates = NOW - 100 },
		reputation = 66.5,
		stars = 2,
		giftsPending = 1,
		settings = SettingsRules.Encode(SettingsRules.Defaults()),
		cinematicsSeen = { Arrival = NOW - 900 },
		createdAt = NOW - 1_000,
		lastSavedAt = NOW - 10,
		lastLogoutAt = NOW - 10,
		processedPurchases = {},
	}
end

local function sampleStation(): Station.StationData
	return {
		nextId = 4,
		buildings = {
			{
				id = 1,
				kind = "Cafe",
				x = 10,
				z = -20,
				rot = 3,
				level = 2,
				paid = 20_000,
				gifted = false,
				colors = { 1, 5, Limits.SchemaMaxColor },
				fineRot = Limits.FineRotationMax,
			},
			{ id = 2, kind = "WelcomeArch", x = 40, z = -20, rot = 0, level = 1, paid = 0, gifted = true },
		},
		slopes = {
			{
				id = 3,
				width = 16,
				paid = 6_500,
				points = { Vector2.new(0, 0), Vector2.new(20, -100), Vector2.new(40, -200) },
				snow = { 100, 99.5, 37.5, 0, 60 },
			},
		},
		lifts = {
			{
				id = 4,
				kind = "TBar",
				bottom = Vector2.new(40, -200),
				top = Vector2.new(0, 0),
				level = 1,
				paid = 25_000,
				colors = { 2, 3, 4 },
			},
		},
	}
end

return function(test: TestKit.TestFn)
	test("schéma v6 et suivants : profil neuf sans repère offert", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 15)
		local data = PlayerData.Default(NOW)
		Equal(data.schemaVersion, 15)
		Nil(next(data.landmarkGifts))
	end)

	test(
		"migration v5 -> v6 : station relue telle quelle (couleurs 0, degré 0, neige à recaler), rien corrigé",
		function()
			local record = v5Record()
			local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate(record, NOW)
			Nil(err)
			assert(data, "profil attendu")
			Equal(migratedFrom, 5)
			Equal(dropped, 0, "aucune entrée v5 écartée")
			Equal(#corrections, 0, "aucune correction")
			Equal(data.schemaVersion, 15)
			Nil(next(data.landmarkGifts), "aucun repère offert")
			Equal(#data.station.buildings, 2)
			local cafe = data.station.buildings[1]
			Equal(cafe.kind, "Cafe")
			Equal(cafe.paid, 20_000)
			Equal(cafe.rot, 3)
			Equal(cafe.fineRot, 0, "aucun degré en plus")
			Equal(#(cafe.colors :: { number }), Limits.ColorSlots)
			Equal((cafe.colors :: { number })[1], 0, "couleur d'origine")
			Equal(data.station.buildings[2].gifted, true)
			Nil(data.station.slopes[1].snow, "neige absente : SlopeService pose une neige neuve à la reconstruction")
			Equal(data.station.lifts[1].paid, 25_000)
			Equal(data.reputation, 66.5)
			Equal(data.stars, 2)
			Equal(data.giftsPending, 1)
			Equal(data.stats.chocolatesServed, 60)
			Equal(data.objectivesCompleted.Serve50Chocolates, NOW - 100)
			Equal(data.cinematicsSeen.Arrival, NOW - 900)
			Equal(record.schemaVersion, 5, "table lue non modifiée")
			Nil(record.landmarkGifts)
		end
	)

	test("migration v5 -> v6 : objectifs 11 à 13 déjà réussis conservés (jamais repayés)", function()
		local record = v5Record()
		record.objectivesCompleted =
			{ PostcardStation = NOW - 30, GroomSlope = NOW - 20, Welcome200Skiers = NOW - 10, Retired = 5 }
		local data = PlayerData.Migrate(record, NOW)
		assert(data, "profil attendu")
		Equal(data.objectivesCompleted.PostcardStation, NOW - 30)
		Equal(data.objectivesCompleted.GroomSlope, NOW - 20)
		Equal(data.objectivesCompleted.Welcome200Skiers, NOW - 10)
		Equal(data.objectivesCompleted.Retired, 5, "identifiant inconnu conservé")
	end)

	test("v1 -> v7 en chaîne (par v6)", function()
		local data, err = PlayerData.Migrate({ schemaVersion = 1, euros = 0 }, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.schemaVersion, 15)
		Nil(next(data.landmarkGifts))
	end)

	test(
		"critère 13 : neige de chaque tronçon, couleurs (3 par objet) et rotation au degré identiques après reconnexion",
		function()
			local original = PlayerData.Default(NOW - 100)
			original.startingBalanceGranted = true
			original.station = sampleStation()
			original.landmarkGifts.WelcomeArch = NOW - 50
			local encoded, dropped = PlayerData.Encode(original)
			Equal(dropped, 0, "rien écarté au codage")
			local data, err, droppedDecode, corrections = PlayerData.Migrate(encoded, NOW)
			Nil(err)
			assert(data, "profil attendu")
			Equal(droppedDecode, 0)
			Equal(#corrections, 0)
			local snow = data.station.slopes[1].snow :: { number }
			local expected = { 100, 99.5, 37.5, 0, 60 }
			Equal(#snow, #expected)
			for index, quality in expected do
				True(math.abs(snow[index] - quality) <= 1, `tronçon {index} à 1 près`)
				Equal(snow[index], quality, `tronçon {index} exact au demi-point`)
			end
			local cafe = data.station.buildings[1]
			Equal((cafe.colors :: { number })[1], 1)
			Equal((cafe.colors :: { number })[2], 5)
			Equal((cafe.colors :: { number })[3], Limits.SchemaMaxColor)
			Equal(cafe.fineRot, Limits.FineRotationMax)
			Equal(cafe.rot * 15 + (cafe.fineRot :: number), 3 * 15 + 14, "orientation au degré : 59°")
			Equal(data.station.buildings[2].kind, "WelcomeArch")
			Equal(data.station.buildings[2].gifted, true)
			Equal(data.station.buildings[2].paid, 0)
			Equal((data.station.lifts[1].colors :: { number })[3], 4)
			Equal(data.landmarkGifts.WelcomeArch, NOW - 50, "droit de repère conservé")
		end
	)

	test("forme codée v6 : bâtiment 12 éléments, téléski 11, neige { id, demi-points... }", function()
		local encoded, dropped = StationCodec.Encode(sampleStation())
		Equal(dropped, 0)
		Equal(#encoded.b[1], 12)
		Equal(encoded.b[1][9], 1, "c1")
		Equal(encoded.b[1][12], Limits.FineRotationMax, "fineRot")
		Equal(#encoded.b[2], 12, "couleurs absentes : zéros")
		Equal(encoded.b[2][9], 0)
		Equal(#encoded.l[1], 11)
		local q = (encoded.q :: { { number } })[1]
		Equal(q[1], 3, "identifiant de la piste")
		Equal(q[2], 200)
		Equal(q[3], 199)
		Equal(q[4], 75)
		Equal(#q, 6)
	end)

	test(
		"décodage défensif v6 : couleur hors format, degré hors bornes, longueur inattendue, neige invalide",
		function()
			local decoded, dropped = StationCodec.Decode({
				n = 10,
				b = {
					{ 1, "Cafe", 0, 0, 0, 1, 0, 0, 1, 2, 3, 4 }, -- valide (12)
					{ 2, "Tree", 20, 0, 0, 1, 0, 0, 1, 2, Limits.SchemaMaxColor + 1, 0 }, -- couleur hors format
					{ 3, "Tree", 40, 0, 0, 1, 0, 0, 0, 0, 0, Limits.FineRotationMax + 1 }, -- degré hors bornes
					{ 4, "Tree", 60, 0, 0, 1, 0, 0, 0 }, -- 9 éléments
					{ 5, "Tree", 80, 0, 0, 1, 0, 0, 0, 0, 1.5, 0 }, -- couleur non entière
				},
				s = { { 6, 32, 0, 0, 0, 40, -200 }, { 7, 32, 0, 100, 0, 140, -200 } },
				l = {
					{ 8, "TBar", 0, 0, 40, 40, 1, 0, 1, 2, 3 }, -- valide (11)
					{ 9, "TBar", 0, 0, 80, 80, 1, 0, 1, 2 }, -- 10 éléments
				},
				q = {
					{ 6, 200, 100, 0 }, -- valide
					{ 6, 10 }, -- 2e neige pour la même piste
					{ 99, 10 }, -- piste inconnue
					{ 7, 201 }, -- au-delà de 100
					{ 7 }, -- aucun tronçon
					"pas une table",
				},
			})
			Equal(#decoded.buildings, 1)
			Equal((decoded.buildings[1].colors :: { number })[3], 3)
			Equal(decoded.buildings[1].fineRot, 4)
			Equal(#decoded.lifts, 1)
			Equal(#decoded.slopes, 2)
			local snow = decoded.slopes[1].snow :: { number }
			Equal(#snow, 3)
			Equal(snow[1], 100)
			Equal(snow[2], 50)
			Nil(decoded.slopes[2].snow, "neige invalide écartée : piste gardée, neige neuve")
			Equal(dropped, 4 + 1 + 5, "4 bâtiments, 1 téléski, 5 neiges écartés")
			local tooLong = { 6 }
			for _ = 1, Limits.SchemaMaxSnowSections + 1 do
				table.insert(tooLong, 100)
			end
			local _, droppedLong = StationCodec.Decode({ n = 7, s = { { 6, 32, 0, 0, 0, 40, -200 } }, q = { tooLong } })
			Equal(droppedLong, 1, "plus de SchemaMaxSnowSections tronçons")
			local _, droppedType = StationCodec.Decode({ n = 1, q = 5 })
			Equal(droppedType, 1, "liste de neige non table")
		end
	)

	test("critère 15 : Encode écarte une couleur hors format (rien d'invalide sur disque)", function()
		local station = Station.Empty()
		station.nextId = 3
		station.buildings = {
			{
				id = 1,
				kind = "Bench",
				x = 0,
				z = 0,
				rot = 0,
				level = 1,
				paid = 500,
				gifted = false,
				colors = { 99, 0, 0 },
			},
			{ id = 2, kind = "Bench", x = 9, z = 0, rot = 0, level = 1, paid = 500, gifted = false, fineRot = 30 },
		}
		local encoded, dropped = StationCodec.Encode(station)
		Equal(#encoded.b, 0)
		Equal(dropped, 2)
	end)

	test("repères offerts : genre du catalogue et horodatage entier, sinon écarté (une correction)", function()
		local encoded = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		encoded.startingBalanceGranted = true
		encoded.landmarkGifts = { WelcomeArch = NOW, Hotel = 1, Tree = -1, Lamp = 2.5 }
		local data, err, _, corrections = PlayerData.Migrate(encoded, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.landmarkGifts.WelcomeArch, NOW)
		Nil(data.landmarkGifts.Hotel)
		Nil(data.landmarkGifts.Tree)
		Equal(#corrections, 1)
		Equal(corrections[1].field, "landmarkGifts")
		encoded.landmarkGifts = "x"
		local fallback, _, _, fallbackCorrections = PlayerData.Migrate(encoded, NOW)
		assert(fallback, "profil attendu")
		Nil(next(fallback.landmarkGifts))
		Equal(#fallbackCorrections, 1)
	end)
end
