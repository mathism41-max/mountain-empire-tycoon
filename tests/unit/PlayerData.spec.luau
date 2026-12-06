--!strict
-- PlayerData.spec : tests du schéma v1 (défauts, codage, migrations, assainissement, règle du tutoriel). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

return function(test: TestKit.TestFn)
	test("profil par défaut v1 (aucune valeur économique)", function()
		local data = PlayerData.Default(NOW)
		Equal(data.schemaVersion, 1)
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 1)
		Equal(data.euros, 0)
		Equal(data.createdAt, NOW)
		Equal(data.lastSavedAt, NOW)
		Equal(data.lastLogoutAt, 0)
		Equal(data.tutorial.step, 0)
		Equal(data.stats.sessionCount, 0)
		Equal(data.stats.visitorsServed, 0)
		Equal(data.station.nextId, 1)
		Equal(#data.station.buildings + #data.station.slopes + #data.station.lifts, 0)
		Nil(next(data.processedPurchases))
	end)

	test("nil (nouveau joueur) -> profil par défaut, pas d'erreur", function()
		local data, err, dropped = PlayerData.Migrate(nil, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.createdAt, NOW)
		Equal(dropped, 0)
	end)

	test("aller-retour Encode -> Migrate à l'identique", function()
		local original = PlayerData.Default(NOW - 100)
		original.euros = 4321
		original.stats.totalEarned = 9999
		original.stats.visitorsServed = 42
		original.tutorial.step = 3
		original.processedPurchases["abc"] = NOW - 50
		original.station.nextId = 3
		original.station.buildings = { { id = 1, kind = "Cafe", x = 12.5, z = -3, rot = 6 } }
		original.station.lifts = { { id = 2, kind = "TBar", bottom = Vector2.new(0, -50), top = Vector2.new(0, 50) } }
		local encoded, droppedEncode = PlayerData.Encode(original)
		Equal(droppedEncode, 0)
		local data, err, dropped = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		Equal(dropped, 0)
		assert(data, "profil attendu")
		Equal(data.euros, 4321)
		Equal(data.stats.totalEarned, 9999)
		Equal(data.stats.visitorsServed, 42)
		Equal(data.tutorial.step, 3)
		Equal(data.createdAt, NOW - 100)
		Equal(data.lastSavedAt, NOW - 100)
		Equal(data.processedPurchases["abc"], NOW - 50)
		Equal(data.station.nextId, 3)
		Equal(data.station.buildings[1].x, 12.5)
		Equal(data.station.lifts[1].top, Vector2.new(0, 50))
	end)

	test("Encode produit une copie indépendante du profil vivant", function()
		local original = PlayerData.Default(NOW)
		local encoded = PlayerData.Encode(original)
		encoded.stats.playTimeSeconds = 500
		encoded.tutorial.step = 9
		Equal(original.stats.playTimeSeconds, 0)
		Equal(original.tutorial.step, 0)
	end)

	test("schéma plus récent -> échec NewerVersion (aucune écriture côté service)", function()
		local data, err = PlayerData.Migrate({ schemaVersion = PlayerData.CURRENT_SCHEMA_VERSION + 1 }, NOW)
		Nil(data)
		Equal(err, "NewerVersion")
	end)

	test("enregistrement invalide ou sans version -> échec", function()
		local _, errString = PlayerData.Migrate("corrompu", NOW)
		Equal(errString, "InvalidRecord")
		local _, errNoVersion = PlayerData.Migrate({ euros = 10 }, NOW)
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
		local same, errSame = PlayerData.RunMigrations({ schemaVersion = 3 }, migrations, 3)
		Nil(errSame)
		assert(same, "résultat attendu")
		Equal(same.schemaVersion, 3)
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

	test("champs manquants complétés, valeurs invalides assainies", function()
		local data, err, dropped = PlayerData.Migrate({
			schemaVersion = 1,
			euros = -50,
			stats = { totalEarned = 1.5, sessionCount = 4 },
			tutorial = { step = Limits.MaxTutorialStep + 1 },
			station = { n = 2, b = { { 1, "Cafe", 0, 0, 0 }, { 2, "Hotel", 0, 0, 0 } } },
			processedPurchases = { ok = 5, [3] = 7, bad = "x" },
			createdAt = NOW - 10,
		}, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.euros, 0, "solde négatif borné à 0")
		Equal(data.stats.totalEarned, 1, "non entier -> partie entière")
		Equal(data.stats.sessionCount, 4)
		Equal(data.stats.visitorsServed, 0, "champ manquant -> 0")
		Equal(data.tutorial.step, Limits.MaxTutorialStep + 1, "au-delà de la borne de jeu : gardé (borne de format)")
		Equal(#data.station.buildings, 1)
		Equal(dropped, 1, "bâtiment hors catalogue écarté et compté")
		Equal(data.processedPurchases.ok, 5)
		Nil(data.processedPurchases.bad)
		Equal(data.lastSavedAt, NOW - 10, "lastSavedAt manquant -> createdAt")
	end)

	test("solde au-delà de MaxEuros -> borné à MaxEuros (garde-fou)", function()
		local data = PlayerData.Migrate({ schemaVersion = 1, euros = Limits.MaxEuros + 1 }, NOW)
		assert(data, "profil attendu")
		Equal(data.euros, Limits.MaxEuros)
	end)

	-- J1-01 : bornage au lieu de remise à zéro, et chaque champ corrigé est renvoyé (journalisé par le service).
	test("J1-01 : valeurs hors bornes bornées, corrections listées", function()
		local data, err, _, corrections = PlayerData.Migrate({
			schemaVersion = 1,
			euros = 12.5,
			stats = { totalEarned = 100, sessionCount = -3, playTimeSeconds = 0 / 0 },
			tutorial = { step = 1000 },
			createdAt = NOW - 10,
			lastSavedAt = "abc",
		}, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(data.euros, 12, "12,5 -> 12")
		Equal(data.tutorial.step, Limits.SchemaMaxTutorialStep, "étape bornée à la borne de format")
		Equal(data.stats.totalEarned, 100, "valeur valide inchangée")
		Equal(data.stats.sessionCount, 0, "négatif borné à 0")
		Equal(data.stats.playTimeSeconds, 0, "NaN -> repli 0")
		Equal(data.lastSavedAt, NOW - 10, "chaîne -> repli createdAt")
		local byField: { [string]: PlayerData.Correction } = {}
		for _, correction in corrections do
			byField[correction.field] = correction
		end
		Equal(#corrections, 5, "euros, tutorial.step, stats.sessionCount, stats.playTimeSeconds, lastSavedAt")
		Equal(byField["euros"].original, 12.5)
		Equal(byField["euros"].corrected, 12)
		Equal(byField["tutorial.step"].original, 1000)
		Equal(byField["tutorial.step"].corrected, Limits.SchemaMaxTutorialStep)
		Equal(byField["stats.sessionCount"].corrected, 0)
		Equal(byField["lastSavedAt"].original, "abc")
		Equal(byField["lastSavedAt"].corrected, NOW - 10)
		Nil(byField["stats.totalEarned"], "valeur valide : pas de correction")
		Nil(byField["stats.visitorsServed"], "champ absent : complété sans correction")
	end)

	test("J1-01 : étape > MaxTutorialStep gardée, chaîne -> 0, sous-table invalide signalée", function()
		local kept, _, _, keptCorrections = PlayerData.Migrate({ schemaVersion = 1, tutorial = { step = 40 } }, NOW)
		assert(kept, "profil attendu")
		Equal(kept.tutorial.step, 40, "baisse future de MaxTutorialStep sans perte")
		Equal(#keptCorrections, 0)
		local fixed, _, _, fixedCorrections =
			PlayerData.Migrate({ schemaVersion = 1, tutorial = { step = "abc" }, stats = "corrompu" }, NOW)
		assert(fixed, "profil attendu")
		Equal(fixed.tutorial.step, 0, "chaîne -> repli 0")
		Equal(fixed.stats.sessionCount, 0)
		Equal(#fixedCorrections, 2, "tutorial.step et stats")
	end)

	test("J1-01 : profil sain (aller-retour Encode) -> aucune correction", function()
		local original = PlayerData.Default(NOW - 100)
		original.euros = 4321
		original.tutorial.step = 3
		local _, _, _, corrections = PlayerData.Migrate(PlayerData.Encode(original), NOW)
		Equal(#corrections, 0)
		local _, _, _, newPlayer = PlayerData.Migrate(nil, NOW)
		Equal(#newPlayer, 0)
	end)

	test("règle TutorialAdvance : exactement étape actuelle + 1", function()
		True(PlayerData.IsNextTutorialStep(0, 1))
		True(PlayerData.IsNextTutorialStep(4, 5))
		Equal(PlayerData.IsNextTutorialStep(0, 2), false, "saut")
		Equal(PlayerData.IsNextTutorialStep(3, 3), false, "rejeu")
		Equal(PlayerData.IsNextTutorialStep(3, 2), false, "retour")
		Equal(PlayerData.IsNextTutorialStep(0, 1.5), false, "non entier")
		Equal(PlayerData.IsNextTutorialStep(0, "1"), false, "chaîne")
		Equal(PlayerData.IsNextTutorialStep(0, 0 / 0), false, "NaN")
		Equal(
			PlayerData.IsNextTutorialStep(Limits.MaxTutorialStep, Limits.MaxTutorialStep + 1),
			false,
			"au-delà du max"
		)
	end)

	test("copie profonde indépendante de l'original", function()
		local original = PlayerData.Default(NOW)
		local copy = PlayerData.DeepCopy(original)
		copy.stats.totalSpent = 100
		copy.tutorial.step = 2
		Equal(original.stats.totalSpent, 0)
		Equal(original.tutorial.step, 0)
		True(copy ~= original and copy.station ~= original.station)
	end)
end
