--!strict
-- PlayerData.spec : tests du schéma de données joueur (valeurs par défaut, migration, assainissement). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

return function(test: TestKit.TestFn)
	test("profil par défaut conforme à la spec §2", function()
		local data = PlayerData.Default(Economy, NOW)
		Equal(data.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		Equal(data.euros, 150)
		Equal(data.createdAt, NOW)
		Equal(data.lastSavedAt, NOW)
		Equal(data.lastLogoutAt, 0)
		Equal(data.tutorial.step, 0)
		Equal(data.stats.sessionCount, 0)
		for _, id in Economy.ElementOrder do
			Equal(data.stations.heritage.elements[id], 0, id)
		end
	end)

	test("nil (nouveau joueur) -> pas de données, pas d'erreur", function()
		local data, err = PlayerData.Migrate(nil, Economy, NOW)
		Nil(data)
		Nil(err)
	end)

	test("aller-retour : un profil courant est relu à l'identique", function()
		local original = PlayerData.Default(Economy, NOW - 100)
		original.euros = 4321
		original.stations.heritage.elements.snackBar = 2
		original.stats.totalEarned = 9999
		original.tutorial.step = 3
		original.processedPurchases["abc"] = NOW - 50
		local data, err = PlayerData.Migrate(PlayerData.DeepCopy(original), Economy, NOW)
		Nil(err)
		assert(data, "données attendues")
		Equal(data.euros, 4321)
		Equal(data.stations.heritage.elements.snackBar, 2)
		Equal(data.stats.totalEarned, 9999)
		Equal(data.tutorial.step, 3)
		Equal(data.createdAt, NOW - 100)
		Equal(data.lastSavedAt, NOW - 100)
		Equal(data.processedPurchases["abc"], NOW - 50)
	end)

	test("schéma plus récent -> échec NewerVersion (aucune écriture côté service)", function()
		local data, err = PlayerData.Migrate({ schemaVersion = PlayerData.CURRENT_SCHEMA_VERSION + 1 }, Economy, NOW)
		Nil(data)
		Equal(err, "NewerVersion")
	end)

	test("enregistrement invalide ou sans version -> échec", function()
		local _, errString = PlayerData.Migrate("corrompu", Economy, NOW)
		Equal(errString, "InvalidRecord")
		local _, errNoVersion = PlayerData.Migrate({ euros = 10 }, Economy, NOW)
		Equal(errNoVersion, "UnknownVersion")
		local _, errBadVersion = PlayerData.Migrate({ schemaVersion = 0.5 }, Economy, NOW)
		Equal(errBadVersion, "UnknownVersion")
	end)

	test("champs manquants complétés, valeurs invalides assainies", function()
		local data, err = PlayerData.Migrate({
			schemaVersion = 1,
			euros = -50,
			stations = { heritage = { elements = { ticketBooth = 9, snackBar = 1.5, oldThing = 2 } } },
			createdAt = NOW - 10,
		}, Economy, NOW)
		Nil(err)
		assert(data, "données attendues")
		Equal(data.euros, 0, "solde négatif -> 0")
		Equal(data.stations.heritage.elements.ticketBooth, 2, "niveau borné au max")
		Equal(data.stations.heritage.elements.snackBar, 0, "niveau non entier -> 0")
		Equal(data.stations.heritage.elements.entranceSign, 0, "élément manquant -> 0")
		Equal(data.stations.heritage.elements.oldThing, 2, "élément inconnu conservé")
		Equal(data.lastSavedAt, NOW - 10, "lastSavedAt manquant -> createdAt (pas de gain hors ligne indu)")
		Equal(data.tutorial.step, 0)
		Equal(data.stats.sessionCount, 0)
	end)

	test("copie profonde indépendante de l'original", function()
		local original = PlayerData.Default(Economy, NOW)
		local copy = PlayerData.DeepCopy(original)
		copy.stations.heritage.elements.ticketBooth = 1
		copy.stats.totalSpent = 100
		Equal(original.stations.heritage.elements.ticketBooth, 0)
		Equal(original.stats.totalSpent, 0)
		True(copy ~= original and copy.stations ~= original.stations)
	end)
end
