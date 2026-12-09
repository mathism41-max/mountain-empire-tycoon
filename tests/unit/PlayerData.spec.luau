--!strict
-- PlayerData.spec : tests du schéma v5 (défauts, codage, migrations v1 -> v2 -> v3 -> v4 -> v5, assainissement, objectifs réussis, réputation et étoiles ; réglages v4 : Settings.spec ; cinématiques vues v5 : Cinematic.spec). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

-- Enregistrement v1 tel qu'écrit par le jalon 1 (PlayerData.Encode v1) : forme du profil de test réel de
-- MET_PlayerData_DEV (étape 3 du tutoriel, 0 €, station vide).
local function jalon1Record(): { [string]: any }
	return {
		schemaVersion = 1,
		euros = 0,
		station = { n = 1, b = {}, s = {}, l = {} },
		stats = { totalEarned = 0, totalSpent = 0, playTimeSeconds = 431, sessionCount = 4, visitorsServed = 0 },
		tutorial = { step = 3 },
		createdAt = NOW - 3_600,
		lastSavedAt = NOW - 600,
		lastLogoutAt = NOW - 600,
		processedPurchases = {},
	}
end

local function fieldsOf(corrections: { PlayerData.Correction }): { [string]: PlayerData.Correction }
	local byField: { [string]: PlayerData.Correction } = {}
	for _, correction in corrections do
		byField[correction.field] = correction
	end
	return byField
end

return function(test: TestKit.TestFn)
	test(
		"profil par défaut v8 (centimes, aucun objectif, solde de départ à verser, réputation de départ)",
		function()
			local data = PlayerData.Default(NOW)
			Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
			Equal(data.schemaVersion, 23)
			Nil(next(data.cinematicsSeen), "aucune cinématique vue : arrivée longue au premier lancement")
			Equal(data.reputation, Economy.Reputation.Start)
			Equal(data.stars, 0)
			Equal(data.giftsPending, 0)
			Equal(data.cents, 0, "le solde de départ est versé par EconomyService")
			Equal(data.startingBalanceGranted, false)
			Nil(next(data.objectivesCompleted))
			Equal(data.stats.skiersWelcomed, 0)
			Equal(data.stats.chocolatesServed, 0)
			Equal(data.stats.totalEarned, 0)
			Equal(data.createdAt, NOW)
			Equal(data.lastLogoutAt, 0)
			Equal(data.station.nextId, 1)
			Nil((data :: any).euros, "plus de champ euros")
			Nil((data :: any).tutorial, "plus de champ tutorial")
		end
	)

	test("nil (nouveau joueur) -> profil par défaut, pas de migration signalée", function()
		local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate(nil, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.createdAt, NOW)
		Equal(dropped, 0)
		Equal(#corrections, 0)
		Nil(migratedFrom)
	end)

	-- ===== Migration v1 -> v2 =====

	test("migration v1 -> v2 : profil de test du jalon 1 (étape 3, 0 €) sans erreur ni correction", function()
		local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate(jalon1Record(), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 1, "migration signalée")
		Equal(dropped, 0)
		Equal(#corrections, 0, "aucune anomalie 'sanitized' pour un profil v1 sain")
		Equal(
			data.schemaVersion,
			PlayerData.CURRENT_SCHEMA_VERSION,
			"v1 -> v2 -> v3 -> v4 -> v5 -> v6 -> v7 -> v8 -> v9 -> v10 -> v11 -> v12 -> v13 -> v14 -> v15 -> v16 -> v17 -> v19 -> v21 -> v23"
		)
		Equal(data.reputation, Economy.Reputation.Start)
		Equal(data.stars, 0)
		Equal(data.cents, 0)
		Equal(data.startingBalanceGranted, false, "le solde de départ sera versé au chargement")
		Nil(next(data.objectivesCompleted), "tutorial.step -> ensemble vide (aucun objectif réellement rempli)")
		Equal(data.stats.playTimeSeconds, 431)
		Equal(data.stats.sessionCount, 4)
		Equal(data.stats.skiersWelcomed, 0)
		Equal(data.stats.chocolatesServed, 0)
		Equal(data.createdAt, NOW - 3_600)
		Equal(data.lastSavedAt, NOW - 600)
		Equal(data.lastLogoutAt, NOW - 600)
		Nil((data :: any).tutorial)
		Nil((data :: any).euros)
	end)

	test("migration v1 -> v2 : euros -> centimes (x 100), visitorsServed -> skiersWelcomed", function()
		local record = jalon1Record()
		record.euros = 4_321
		record.stats.totalEarned = 9_999
		record.stats.totalSpent = 50
		record.stats.visitorsServed = 42
		record.tutorial = { step = 7 }
		record.processedPurchases = { abc = NOW - 50 }
		local data, err, _, corrections = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 0)
		Equal(data.cents, 432_100)
		Equal(data.stats.totalEarned, 999_900)
		Equal(data.stats.totalSpent, 5_000)
		Equal(data.stats.skiersWelcomed, 42)
		Equal(data.processedPurchases["abc"], NOW - 50)
		Nil(next(data.objectivesCompleted), "étape 7 -> ensemble vide aussi")
	end)

	test("migration v1 -> v2 : la migration ne modifie pas la table lue", function()
		local record = jalon1Record()
		PlayerData.Migrate(record, NOW)
		Equal(record.schemaVersion, 1)
		Equal(record.euros, 0)
		Equal(record.tutorial.step, 3)
		Equal(record.stats.visitorsServed, 0)
	end)

	test("migration v1 -> v2 : objets de station v1 -> niveau 1, prix payé de la Config, non offerts", function()
		local record = jalon1Record()
		record.station = {
			n = 5,
			b = { { 1, "Cafe", 25, -6, 6 }, { 4, "Hotel", 0, 0, 0 } },
			s = { { 3, 20, 0, 0, 10, -10 } },
			l = { { 2, "TBar", 0, -100, 0, 100 } },
		}
		local data, err, dropped = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(dropped, 1, "bâtiment hors catalogue écarté et compté")
		local cafe = data.station.buildings[1]
		Equal(cafe.kind, "Cafe")
		Equal(cafe.x, 12.5)
		Equal(cafe.level, 1)
		Equal(cafe.paid, Economy.Cafe.Cost)
		Equal(cafe.gifted, false)
		local slope = data.station.slopes[1]
		Equal(slope.width, 10)
		Equal(slope.paid, Economy.Slope.BaseCost + Economy.Slope.CostPerMeter * Economy.Slope.MinLength)
		Equal(#slope.points, 2)
		Equal(slope.points[2], Vector2.new(5, -5))
		local lift = data.station.lifts[1]
		Equal(lift.level, 1)
		Equal(lift.paid, Economy.Lift.Cost)
		Equal(lift.top, Vector2.new(0, 50))
		Equal(data.station.nextId, 5)
	end)

	test("migration v1 -> v2 : valeurs v1 corrompues assainies après conversion", function()
		local record = jalon1Record()
		record.euros = -50
		record.stats = "corrompu"
		local data, err, _, corrections = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.cents, 0, "-50 € -> -5000 c -> borné à 0")
		Equal(data.stats.sessionCount, 0)
		local byField = fieldsOf(corrections)
		Equal(byField["cents"].original, -5_000)
		True(byField["stats"] ~= nil, "sous-table stats invalide signalée")
		local fromString = PlayerData.Migrate({ schemaVersion = 1, euros = "abc" }, NOW)
		assert(fromString, "profil attendu")
		Equal(fromString.cents, 0, "chaîne -> repli 0")
	end)

	test("migration v1 -> v2 puis aller-retour v2 : stable, plus aucune migration", function()
		local data = PlayerData.Migrate(jalon1Record(), NOW)
		assert(data, "profil attendu")
		local again, err, dropped, corrections, migratedFrom = PlayerData.Migrate(PlayerData.Encode(data), NOW)
		Nil(err)
		assert(again, "profil attendu")
		Nil(migratedFrom, "déjà au schéma courant")
		Equal(dropped, 0)
		Equal(#corrections, 0)
		Equal(again.stats.sessionCount, 4)
	end)

	-- ===== Schéma v2 =====

	test("aller-retour Encode -> Migrate v2 à l'identique", function()
		local original = PlayerData.Default(NOW - 100)
		original.cents = 14_800
		original.startingBalanceGranted = true
		original.stats.totalEarned = 28_900
		original.stats.skiersWelcomed = 42
		original.stats.chocolatesServed = 7
		original.objectivesCompleted = { TraceSlope = NOW - 90, Star3 = NOW - 10 }
		original.processedPurchases["abc"] = NOW - 50
		original.station.nextId = 3
		original.station.buildings =
			{ { id = 1, kind = "Bench", x = 12.5, z = -3, rot = 6, level = 1, paid = 0, gifted = true } }
		original.station.lifts = {
			{ id = 2, kind = "TBar", bottom = Vector2.new(0, -50), top = Vector2.new(0, 50), level = 2, paid = 25_000 },
		}
		local encoded, droppedEncode = PlayerData.Encode(original)
		Equal(droppedEncode, 0)
		local data, err, dropped, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		Equal(dropped, 0)
		Equal(#corrections, 0)
		assert(data, "profil attendu")
		Equal(data.cents, 14_800)
		Equal(data.startingBalanceGranted, true)
		Equal(data.stats.totalEarned, 28_900)
		Equal(data.stats.skiersWelcomed, 42)
		Equal(data.stats.chocolatesServed, 7)
		Equal(data.objectivesCompleted.TraceSlope, NOW - 90)
		Equal(data.objectivesCompleted.Star3, NOW - 10)
		Equal(data.processedPurchases["abc"], NOW - 50)
		Equal(data.station.buildings[1].gifted, true)
		Equal(data.station.lifts[1].paid, 25_000)
	end)

	test("Encode produit une copie indépendante du profil vivant", function()
		local original = PlayerData.Default(NOW)
		local encoded = PlayerData.Encode(original)
		encoded.stats.playTimeSeconds = 500
		encoded.objectivesCompleted.TraceSlope = NOW
		Equal(original.stats.playTimeSeconds, 0)
		Nil(original.objectivesCompleted.TraceSlope)
	end)

	test("schéma plus récent -> échec NewerVersion (aucune écriture côté service)", function()
		local data, err = PlayerData.Migrate({ schemaVersion = PlayerData.CURRENT_SCHEMA_VERSION + 1 }, NOW)
		Nil(data)
		Equal(err, "NewerVersion")
	end)

	test("enregistrement invalide ou sans version -> échec", function()
		local _, errString = PlayerData.Migrate("corrompu", NOW)
		Equal(errString, "InvalidRecord")
		local _, errNoVersion = PlayerData.Migrate({ cents = 10 }, NOW)
		Equal(errNoVersion, "UnknownVersion")
		local _, errBadVersion = PlayerData.Migrate({ schemaVersion = 0.5 }, NOW)
		Equal(errBadVersion, "UnknownVersion")
	end)

	test("migrations chaînées 1 -> 2 -> 3 (migrations factices)", function()
		local migrations = {
			[1] = function(d: { [string]: any }): { [string]: any }
				d.schemaVersion = 2
				d.added = "v2"
				return d
			end,
			[2] = function(d: { [string]: any }): { [string]: any }
				d.schemaVersion = 3
				d.added ..= "+v3"
				return d
			end,
		}
		local result, err = PlayerData.RunMigrations({ schemaVersion = 1 }, migrations, 3)
		Nil(err)
		assert(result, "résultat attendu")
		Equal(result.schemaVersion, 3)
		Equal(result.added, "v2+v3")
	end)

	test("migration manquante, en erreur ou mal versionnée -> MigrationFailed", function()
		local _, errMissing = PlayerData.RunMigrations({ schemaVersion = 1 }, {}, 2)
		Equal(errMissing, "MigrationFailed")
		local _, errThrow = PlayerData.RunMigrations({ schemaVersion = 1 }, {
			[1] = function(_: { [string]: any }): { [string]: any }
				error("boum")
			end,
		}, 2)
		Equal(errThrow, "MigrationFailed")
		local _, errVersion = PlayerData.RunMigrations({ schemaVersion = 1 }, {
			[1] = function(d: { [string]: any }): { [string]: any }
				return d -- oublie d'incrémenter schemaVersion
			end,
		}, 2)
		Equal(errVersion, "MigrationFailed")
	end)

	test("J1-01 v2 : solde borné, booléen et compteurs assainis, corrections listées", function()
		local data, err, _, corrections = PlayerData.Migrate({
			schemaVersion = 2,
			cents = 1_250.7,
			startingBalanceGranted = "oui",
			stats = { totalEarned = 100, sessionCount = -3, playTimeSeconds = 0 / 0, chocolatesServed = 12 },
			createdAt = NOW - 10,
			lastSavedAt = "abc",
		}, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.cents, 1_250, "partie entière")
		Equal(data.startingBalanceGranted, true, "E2-03 : non booléen -> repli true (déjà versé)")
		Equal(data.stats.totalEarned, 100, "valeur valide inchangée")
		Equal(data.stats.sessionCount, 0, "négatif borné à 0")
		Equal(data.stats.playTimeSeconds, 0, "NaN -> repli 0")
		Equal(data.stats.chocolatesServed, 12)
		Equal(data.stats.skiersWelcomed, 0, "champ absent -> 0 sans correction")
		Equal(data.lastSavedAt, NOW - 10, "chaîne -> repli createdAt")
		local byField = fieldsOf(corrections)
		Equal(#corrections, 5, "cents, startingBalanceGranted, sessionCount, playTimeSeconds, lastSavedAt")
		Equal(byField["cents"].corrected, 1_250)
		Equal(byField["startingBalanceGranted"].original, "oui")
		Nil(byField["stats.skiersWelcomed"])
	end)

	test("solde : négatif -> 0, au-delà de MaxCents -> MaxCents (jamais de solde négatif chargé)", function()
		local negative = PlayerData.Migrate({ schemaVersion = 2, cents = -1 }, NOW)
		assert(negative, "profil attendu")
		Equal(negative.cents, 0)
		local huge = PlayerData.Migrate({ schemaVersion = 2, cents = Limits.MaxCents + 1 }, NOW)
		assert(huge, "profil attendu")
		Equal(huge.cents, Limits.MaxCents)
	end)

	test(
		"objectifs réussis : entrées invalides écartées, identifiant inconnu mais bien formé conservé",
		function()
			local data, _, _, corrections = PlayerData.Migrate({
				schemaVersion = 2,
				objectivesCompleted = {
					TraceSlope = NOW - 5,
					RetiredObjective = NOW - 9, -- retiré de la Config : conservé (jamais repayé)
					["1bad"] = NOW, -- ne commence pas par une lettre
					["has space"] = NOW,
					Star1 = -5, -- horodatage négatif
					Star2 = "x",
					[7] = NOW, -- clé non chaîne
					[string.rep("A", Limits.ObjectiveIdMaxLength + 1)] = NOW,
				},
			}, NOW)
			assert(data, "profil attendu")
			Equal(data.objectivesCompleted.TraceSlope, NOW - 5)
			Equal(data.objectivesCompleted.RetiredObjective, NOW - 9)
			Nil(data.objectivesCompleted.Star1)
			Nil(data.objectivesCompleted.Star2)
			local count = 0
			for _ in data.objectivesCompleted do
				count += 1
			end
			Equal(count, 2)
			local byField = fieldsOf(corrections)
			True(byField["objectivesCompleted"] ~= nil, "une correction globale")
			local notTable, _, _, notTableCorrections =
				PlayerData.Migrate({ schemaVersion = 2, startingBalanceGranted = true, objectivesCompleted = 5 }, NOW)
			assert(notTable, "profil attendu")
			Nil(next(notTable.objectivesCompleted))
			Equal(#notTableCorrections, 1)
		end
	)

	test("objectifs réussis : plafond SchemaMaxObjectives", function()
		local set = {}
		for i = 1, Limits.SchemaMaxObjectives + 6 do
			set[string.format("Obj%03d", i)] = NOW
		end
		local data, _, _, corrections =
			PlayerData.Migrate({ schemaVersion = 2, startingBalanceGranted = true, objectivesCompleted = set }, NOW)
		assert(data, "profil attendu")
		local count = 0
		for _ in data.objectivesCompleted do
			count += 1
		end
		Equal(count, Limits.SchemaMaxObjectives)
		Equal(data.objectivesCompleted.Obj001, NOW, "ordre alphabétique : les premiers sont gardés")
		Nil(data.objectivesCompleted[string.format("Obj%03d", Limits.SchemaMaxObjectives + 1)])
		Equal(#corrections, 1)
	end)

	test("profil sain (aller-retour Encode) -> aucune correction", function()
		local original = PlayerData.Default(NOW - 100)
		original.cents = 4_321
		original.objectivesCompleted = { OpenStation = NOW - 1 }
		local _, _, _, corrections = PlayerData.Migrate(PlayerData.Encode(original), NOW)
		Equal(#corrections, 0)
	end)

	test("copie profonde indépendante de l'original", function()
		local original = PlayerData.Default(NOW)
		local copy = PlayerData.DeepCopy(original)
		copy.stats.totalSpent = 100
		copy.objectivesCompleted.TraceSlope = NOW
		Equal(original.stats.totalSpent, 0)
		Nil(original.objectivesCompleted.TraceSlope)
		True(copy ~= original and copy.station ~= original.station)
	end)

	-- ===== Revue QA jalon 2 (docs/reports/security-jalon2.md) =====

	test(
		"E2-02 : enregistrement v2 réétiqueté schemaVersion = 1 -> MigrationFailed (aucune re-migration)",
		function()
			local original = PlayerData.Default(NOW - 100)
			original.cents = 69_500
			original.startingBalanceGranted = true
			original.objectivesCompleted = { BuildRental = NOW - 50 }
			local relabeled = PlayerData.Encode(original) :: any
			relabeled.schemaVersion = 1
			local data, err = PlayerData.Migrate(relabeled, NOW)
			Nil(data, "aucun profil : le service n'écrit rien et expulse")
			Equal(err, "MigrationFailed")
			-- Un seul champ v2 suffit à refuser, même avec un champ euros.
			local mixed = jalon1Record()
			mixed.cents = 100
			local _, errMixed = PlayerData.Migrate(mixed, NOW)
			Equal(errMixed, "MigrationFailed")
			-- Un vrai v1 (champ euros présent, même corrompu) migre toujours.
			local trueV1 = PlayerData.Migrate({ schemaVersion = 1, euros = "abc" }, NOW)
			True(trueV1 ~= nil, "v1 corrompu toujours accepté et assaini")
		end
	)

	-- ===== Jalon 5 : schéma v3 (réputation, étoiles, décorations offertes en attente) =====

	test("migration v2 -> v3 : réputation de départ, 0 étoile, 0 cadeau, sans correction", function()
		local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate({
			schemaVersion = 2,
			cents = 9_000,
			startingBalanceGranted = true,
			stats = { totalEarned = 500, skiersWelcomed = 3, chocolatesServed = 1 },
			objectivesCompleted = { TraceSlope = NOW - 20 },
			createdAt = NOW - 100,
		}, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 2)
		Equal(dropped, 0)
		Equal(#corrections, 0)
		Equal(
			data.schemaVersion,
			PlayerData.CURRENT_SCHEMA_VERSION,
			"v2 -> v3 -> v4 -> v5 -> v6 -> v7 -> v8 -> v9 -> v10 -> v11 -> v12 -> v13 -> v14 -> v15 -> v16 -> v17 -> v19 -> v21 -> v23"
		)
		Equal(data.reputation, Economy.Reputation.Start)
		Equal(data.stars, 0)
		Equal(data.giftsPending, 0)
		Equal(data.cents, 9_000)
		Equal(data.stats.skiersWelcomed, 3)
		Equal(data.objectivesCompleted.TraceSlope, NOW - 20)
	end)

	test("migration v2 -> v3 : un v3 réétiqueté v2 (champ v3 présent) -> MigrationFailed", function()
		for _, field in { "reputation", "stars", "giftsPending" } do
			local record: { [string]: any } = { schemaVersion = 2, startingBalanceGranted = true }
			record[field] = 1
			local data, err = PlayerData.Migrate(record, NOW)
			Nil(data, field)
			Equal(err, "MigrationFailed", field)
		end
	end)

	test("v3 : réputation, étoiles et cadeaux bornés, corrections listées", function()
		local data, err, _, corrections = PlayerData.Migrate({
			schemaVersion = 3,
			startingBalanceGranted = true,
			reputation = 150,
			stars = 99,
			giftsPending = -1,
		}, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.reputation, Economy.Reputation.Max)
		Equal(data.stars, Limits.SchemaMaxStars)
		Equal(data.giftsPending, 0)
		Equal(#corrections, 3)
		local nan = PlayerData.Migrate({ schemaVersion = 3, startingBalanceGranted = true, reputation = 0 / 0 }, NOW)
		assert(nan, "profil attendu")
		Equal(nan.reputation, Economy.Reputation.Start, "NaN -> réputation de départ")
		local fraction =
			PlayerData.Migrate({ schemaVersion = 3, startingBalanceGranted = true, reputation = 52.5 }, NOW)
		assert(fraction, "profil attendu")
		Equal(fraction.reputation, 52.5, "réputation non entière conservée")
		local absent, _, _, absentCorrections =
			PlayerData.Migrate({ schemaVersion = 3, startingBalanceGranted = true }, NOW)
		assert(absent, "profil attendu")
		Equal(absent.reputation, Economy.Reputation.Start)
		Equal(absent.stars, 0)
		Equal(#absentCorrections, 1, "champs absents : valeurs par défaut ; seul stars absent est journalisé (E5-01)")
		Equal(absentCorrections[1].field, "stars")
	end)

	test(
		"E5-01 : étoiles absentes ou corrompues -> paliers déjà atteints par la réputation, journalisé",
		function()
			local absent, err, _, corrections =
				PlayerData.Migrate({ schemaVersion = 3, startingBalanceGranted = true, reputation = 85 }, NOW)
			Nil(err)
			assert(absent, "profil attendu")
			Equal(absent.stars, 3, "réputation 85 : 3 étoiles déjà acquises (aucun cadeau reversé)")
			local byField = fieldsOf(corrections)
			True(byField["stars"] ~= nil, "champ absent journalisé")
			local corrupt = PlayerData.Migrate(
				{ schemaVersion = 3, startingBalanceGranted = true, reputation = 66, stars = "x" },
				NOW
			)
			assert(corrupt, "profil attendu")
			Equal(corrupt.stars, 2, "réputation 66 : 2 étoiles")
			local present = PlayerData.Migrate(
				{ schemaVersion = 3, startingBalanceGranted = true, reputation = 85, stars = 1 },
				NOW
			)
			assert(present, "profil attendu")
			Equal(present.stars, 1, "valeur présente gardée (VisitorService réaligne au chargement, sans cadeau)")
		end
	)

	test("v3 : aller-retour Encode -> Migrate (réputation, étoiles, cadeaux)", function()
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		original.reputation = 61.25
		original.stars = 1
		original.giftsPending = 1
		local data, err, _, corrections, migratedFrom = PlayerData.Migrate(PlayerData.Encode(original), NOW)
		Nil(err)
		Nil(migratedFrom)
		Equal(#corrections, 0)
		assert(data, "profil attendu")
		Equal(data.reputation, 61.25)
		Equal(data.stars, 1)
		Equal(data.giftsPending, 1)
	end)

	test("E2-03 : drapeau startingBalanceGranted absent ou corrompu dans un v2 -> true + correction", function()
		local absent, errAbsent, _, absentCorrections = PlayerData.Migrate({ schemaVersion = 2, cents = 500 }, NOW)
		Nil(errAbsent)
		assert(absent, "profil attendu")
		Equal(absent.startingBalanceGranted, true, "jamais un second versement des 180 €")
		local byField = fieldsOf(absentCorrections)
		True(byField["startingBalanceGranted"] ~= nil, "champ absent journalisé")
		Equal(#absentCorrections, 1)
		local corrupt = PlayerData.Migrate({ schemaVersion = 2, startingBalanceGranted = 0 }, NOW)
		assert(corrupt, "profil attendu")
		Equal(corrupt.startingBalanceGranted, true)
		-- v1 migré : false posé explicitement par la migration, sans correction.
		local migrated, _, _, migratedCorrections = PlayerData.Migrate(jalon1Record(), NOW)
		assert(migrated, "profil attendu")
		Equal(migrated.startingBalanceGranted, false)
		Equal(#migratedCorrections, 0)
	end)
end
